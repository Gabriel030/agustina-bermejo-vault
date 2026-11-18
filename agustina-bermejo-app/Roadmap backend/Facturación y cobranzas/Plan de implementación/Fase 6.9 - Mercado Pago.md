---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.9
estado: para implementar
---

# Fase 6.9 — Mercado Pago

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

Depende de [[Fase 6.2 - Pagos y allocations]] (`PaymentStatus.PENDING_GATEWAY_CONFIRMATION`
ya declarado desde ahí, sin uso real hasta esta fase). Agrega el checkout de
Mercado Pago, el webhook que confirma el pago de forma asincrónica, el log de
eventos crudos para manejar notificaciones fuera de orden, y el job de
reconciliación para cuando el webhook nunca llega.

**Mercado Pago es asincrónico — no encaja en el flujo síncrono de
`PaymentService.registrarPago`** (Fase 6.2): cuando el medio es
`MERCADO_PAGO` e inicia el propio Alumno desde el checkout, la confirmación
real no llega en la misma request HTTP que crea el intento de pago — llega
después, por webhook. El `Payment` nace en `PENDING_GATEWAY_CONFIRMATION`
(sin `PaymentAllocation` todavía, sin afectar ninguna `Invoice`); el webhook
lo transiciona a `CONFIRMED` (recién ahí se crean las `PaymentAllocation` y
se recalcula el estado de la `Invoice`, mismo bloque que el flujo síncrono) o
a `REJECTED`.

### Criterios de aceptación (Dado/Cuando/Entonces, spec funcional)

- Alumno paga con Mercado Pago, todavía no llegó la confirmación → la cuota
  sigue figurando como pendiente hasta que se confirme, nunca se da por
  pagada de antemano.
- Confirmación de Mercado Pago que nunca llega (el alumno cerró la
  pantalla) → pasado un tiempo razonable, el sistema lo detecta y resuelve
  solo, sin dejarlo colgado ni requerir que alguien lo note a mano
  (`MercadoPagoReconciliationJob`).

**Patrón de diseño usado**: Outbox + reintento — mismo patrón ya elegido en
el proyecto para consistencia eventual con sistemas externos (ver [[Fase 6.8
- Facturación electrónica ARCA]] y "Consistencia y manejo de fallos" en la
spec técnica), aplicado acá al `Payment PENDING_GATEWAY_CONFIRMATION` en vez
de a `FiscalInvoice`. `IncomingWebhookLog` es la pieza que además resuelve
idempotencia/orden de eventos, un problema que ARCA (por ser síncrono desde
nuestro lado) no tiene.

## `IncomingWebhookLog` (tabla `incoming_webhook_log`)

```java
@Entity @Table(name = "incoming_webhook_log")
public class IncomingWebhookLog {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    // El ID del EVENTO puntual que asigna el proveedor — distinto de externalReference, que identifica
    // al Payment. Mercado Pago puede mandar varios eventos con IDs propios ("created", "approved",
    // "refunded"...) para el mismo Payment; sin este campo, dos eventos DISTINTOS con el mismo
    // externalReference no se podían distinguir a nivel de idempotencia de EVENTO, solo de Payment.
    @Column(name = "provider_event_id", nullable = false) private String providerEventId;
    @Column(name = "provider", nullable = false, length = 30) private String provider;   // "MERCADO_PAGO" — catálogo abierto a futuros gateways
    @Column(name = "external_reference", nullable = false) private String externalReference;
    @Column(name = "gateway_event_type", nullable = false) private String gatewayEventType;   // "payment.approved", "payment.rejected", etc.
    @Column(name = "gateway_timestamp", nullable = false) private LocalDateTime gatewayTimestamp;   // el que asigna Mercado Pago al evento, no el de recepción
    @Column(name = "received_at", nullable = false) private LocalDateTime receivedAt;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private WebhookProcessingStatus status;
    @Column(name = "raw_payload", columnDefinition = "jsonb") private String rawPayload;   // diagnóstico manual — ver nota de retención/masking en Fase 6.11 (Observabilidad)
}
```

Unique constraint `(provider, provider_event_id)` — reemplaza la
deduplicación que antes dependía solo de `external_reference` +
`gateway_timestamp`.

**Regla de procesamiento**: un evento entrante solo se aplica (`PROCESSED`)
si `gatewayTimestamp` es más nuevo que el último evento `PROCESSED` para esa
`externalReference`; si es más viejo, se guarda igual (para auditoría) pero
con `status=IGNORED_OUT_OF_ORDER` y no toca ningún `Payment`/`Invoice`. Un
duplicado exacto (mismo `externalReference` + mismo `gatewayEventType` +
mismo `gatewayTimestamp`) también se ignora — no alcanza con el índice único
de `payment.external_reference` porque ese protege solo la fila de
`Payment`, no la secuencia de eventos que le llegan. No alcanza con el índice
único de `external_reference` solo (eso evita duplicados exactos) — cada
evento entrante se registra con el timestamp que le asigna la pasarela.

## Toggle operativo — decisión 70

- `billing.mercadopago.enabled` (`application.properties`, `false` por
  default) — si es `false`, `PaymentMethod.MERCADO_PAGO` no se ofrece en el
  checkout y `MercadoPagoReconciliationJob` no corre.

## Servicios de dominio

**`MercadoPagoWebhookService`** (corrige el manejo de eventos fuera de orden
que la auditoría señaló):
```
función procesarWebhook(payload):
    log := new IncomingWebhookLog(externalReference, gatewayEventType, gatewayTimestamp, receivedAt = now(), status = PENDING, rawPayload)
    intentar: incomingWebhookLogRepository.saveAndFlush(log)
    capturar DataIntegrityViolationException:
        metrics.increment("billing_webhook_ignored_total", tag: reason=DUPLICATE)
        salir   // duplicado exacto, no-op
    último := incomingWebhookLogRepository.findLastProcessedByExternalReference(externalReference)
    si último existe y último.gatewayTimestamp >= log.gatewayTimestamp:
        metrics.increment("billing_webhook_ignored_total", tag: reason=OUT_OF_ORDER)
        log.status = IGNORED_OUT_OF_ORDER; guardar; salir   // nunca revierte un estado más reciente
    payment := paymentRepository.findByExternalReference(externalReference)
    si evento == APPROVED: paymentService.confirmarPagoDeGateway(payment, montoNetoEsperado = suma de allocations previstas)   // nunca el bruto del gateway
    si evento == REJECTED: payment.status = REJECTED
    log.status = PROCESSED; guardar
```

**El monto registrado es siempre el neto esperado por la institución, nunca
el bruto que Mercado Pago le cobra al alumno cuando financia con interés** —
el interés que Mercado Pago le cobra al alumno por fraccionar es un acuerdo
entre el alumno y Mercado Pago; a la institución le llega el valor de la
cuota, ni un peso más. Ver también [[Fase 6.2 - Pagos y allocations]],
`Payment.cardInstallments` — dato informativo, nunca dispara lógica de
facturación.

**`MercadoPagoCheckoutService`**:
```
función crearPreferencia(invoice):
    expiración := min(invoice.dueDate + política.gracePeriodDays, límiteMáximoDeMercadoPago)
    preferencia := mercadoPagoClient.crear(monto = invoice.getSaldoPendiente(), expirationDateTo = expiración, externalReference = uuid nuevo)
    devolver preferencia.checkoutUrl
    // Si el alumno vuelve a esta pantalla después de que la preferencia expiró (ej. la cuota ya entró en
    // mora), se regenera una preferencia nueva con el monto actualizado (incluyendo el recargo) — nunca se
    // reutiliza el link viejo con el monto desactualizado.
```

La preferencia se crea con una fecha de expiración igual al vencimiento
vigente de la `Invoice` (incluida la ventana de gracia), y se regenera si
expira — evita que un alumno pague, con un link viejo, el monto original de
una cuota que mientras tanto ya entró en mora y debería incluir el recargo.

**`MercadoPagoReconciliationJob`** (`@Scheduled(fixedDelay = ...)`, corre
cada pocos minutos):
```
función correr():
    si !billing.mercadopago.enabled: salir sin hacer nada   // toggle, decisión 70
    pendientesColgados := paymentRepository.findByStatusAndCreatedAtBefore(PENDING_GATEWAY_CONFIRMATION, now() - 30.minutos)
    para cada payment en pendientesColgados:
        estadoReal := mercadoPagoClient.consultarPorExternalReference(payment.externalReference)
        si estadoReal == APPROVED: paymentService.confirmarPagoDeGateway(payment, ...)
        si estadoReal == REJECTED: payment.status = REJECTED
        guardar payment
    batchExecutionLogRepository.save(new BatchExecutionLog("MercadoPagoReconciliationJob", ...))
```

Un `Payment PENDING_GATEWAY_CONFIRMATION` de más de 30 minutos es tomado por
este job, que consulta el estado real contra la API de Mercado Pago por
`externalReference` y lo resuelve — no se lo deja colgado para siempre. 30
minutos y no horas: un checkout de Mercado Pago se resuelve en minutos en el
99% de los casos reales, no tiene sentido dejar a un alumno con la cuota
"pendiente" media jornada por un webhook que se perdió. Este job es
justamente el patrón de reintento/reconciliación que reemplaza a un SAGA acá.

**Dos casos borde reales**:
- **Webhook duplicado** (Mercado Pago puede reintentar la notificación): se
  deduplica por `externalReference` a nivel de `Payment` (unique constraint
  en `payment.external_reference` cuando no es nulo, Fase 6.2) y a nivel de
  evento crudo en `incoming_webhook_log` (esta fase) — un duplicado exacto es
  no-op idempotente, no error.
- **Webhook que nunca llega**: resuelto por `MercadoPagoReconciliationJob`
  arriba.

## Repositorios

- `IncomingWebhookLogRepository`: `findLastProcessedByExternalReference(externalReference)`.
- `PaymentRepository` (agregado): `findByExternalReference`, `findByStatusAndCreatedAtBefore`.

## DTOs

No hay DTOs de request/response nuevos específicos de esta fase más allá del
payload crudo de Mercado Pago (webhook) y `preferencia.checkoutUrl` (string
simple, no un record) — reutiliza `PaymentResponse` (Fase 6.2) para exponer
el resultado una vez confirmado.

## Endpoints y autorización

```
POST   /webhooks/mercado-pago                       (payload de Mercado Pago)      -> 200  sin rol, validado por firma del gateway, no por JWT
```

> [!warning] Requisito de despliegue: `MP_WEBHOOK_SECRET` (QA ronda 3, PR #129, bug B3)
> Configurar la variable de entorno `MP_WEBHOOK_SECRET` (property `mercadopago.webhook-secret`) en **todo entorno que no sea `local`**, antes de la próxima release a producción.
> - Desde #129, el webhook valida siempre la firma `x-signature` de Mercado Pago, con comparación de tiempo constante (`MessageDigest.isEqual`). Si la variable falta o está vacía fuera del perfil `local`, **todos** los webhooks responden **401** y no se registra ningún pago online. Antes, sin secreto, el webhook aceptaba cualquier notificación sin validar (fallaba abierto).
> - En `local` (incluido `local,demo`) se puede dejar vacía.
> - Monto registrado: desde #129 es el `transaction_amount` que informa Mercado Pago, es decir el valor de la preferencia, sin el interés de financiación que Mercado Pago le cobra al alumno. Coincide con el "neto esperado" de esta fase. Si supera el saldo de la cuota, se rechaza con 409 por la regla de sobrepago y Mercado Pago reintenta.

(El endpoint de inicio de checkout — `POST .../checkout` o similar, que
llama a `MercadoPagoCheckoutService.crearPreferencia` — no está nombrado
explícito en la spec técnica original; agregar siguiendo el mismo patrón que
`POST /payments`, devolviendo `{checkoutUrl}`.)

## Migración (fragmento de `V23` para esta fase)

```sql
create table incoming_webhook_log (
    id bigint generated by default as identity,
    provider_event_id varchar(255) not null, provider varchar(30) not null,
    external_reference varchar(255) not null, gateway_event_type varchar(50) not null,
    gateway_timestamp timestamp(6) not null, received_at timestamp(6) not null,
    status varchar(30) not null, raw_payload jsonb,
    primary key (id),
    constraint uk_incoming_webhook_log_event unique (provider, provider_event_id)
);
create index ix_incoming_webhook_log_reference on incoming_webhook_log (external_reference, gateway_timestamp desc);
```

## Observabilidad

`billing_webhook_ignored_total` (counter, tag `reason` =
`OUT_OF_ORDER`|`DUPLICATE`, incrementado en `MercadoPagoWebhookService`) —
distingue de un vistazo "esto se ignoró a propósito" de un error real.

`incoming_webhook_log.rawPayload` sin política de retención/masking de PII
definida — ver Fase 6.11 (Observabilidad) para la nota completa.

## Máquina de estados (`Payment`, transición relevante a esta fase)

| Desde | Hacia | Disparador |
|---|---|---|
| — | `PENDING_GATEWAY_CONFIRMATION` | Checkout Mercado Pago iniciado |
| `PENDING_GATEWAY_CONFIRMATION` | `CONFIRMED` | Webhook `APPROVED` o `MercadoPagoReconciliationJob` resuelve `APPROVED` |
| `PENDING_GATEWAY_CONFIRMATION` | `REJECTED` | Webhook `REJECTED` o `MercadoPagoReconciliationJob` resuelve `REJECTED` |

## Tests

62. `pagoConMercadoPagoNaceEnEsperaYNoAfectaLaCuotaHastaElWebhook` — iniciar un pago `MERCADO_PAGO` → `Payment PENDING_GATEWAY_CONFIRMATION`, cero `PaymentAllocation`, `Invoice` sigue `PENDING`. Webhook confirma → recién ahí se crean las allocations y, si corresponde, `Invoice` pasa a `PAID`.
63. `webhookDeRechazoDeMercadoPagoDejaElPagoRechazado` — el webhook informa un rechazo → `Payment` pasa a `REJECTED`, mismo comportamiento que un rechazo manual.
64. `webhookDuplicadoPorReintentoDeMercadoPagoEsNoOp` — mismo `externalReference` recibido dos veces → segunda vez no-op (`uk_payment_external_reference`).
65. `jobDeReconciliaciónResuelveUnPagoQueNuncaRecibióWebhook` — `Payment PENDING_GATEWAY_CONFIRMATION` de más de 30 minutos, sin webhook recibido → el job consulta (mock de la API en el test) y transiciona a `CONFIRMED` o `REJECTED` según la respuesta simulada.
12 (parcial, completa aquí). `alumnoPagaCuotasConDistintosMediosDePago` — la porción `MERCADO_PAGO` con `externalReference` real (webhook simulado).

Test nuevo a agregar en esta fase (se desprende directo de la decisión 70):
`conBillingMercadopagoEnabledFalseNoSeOfreceComoMedioDePagoYElJobNoCorre` —
con el flag apagado, `MERCADO_PAGO` no aparece entre los métodos de pago
disponibles del checkout y `MercadoPagoReconciliationJob` no procesa nada.

## Verificación

- [ ] Migración corre limpia después de `V23` (fragmentos 6.1-6.8).
- [ ] `MercadoPagoWebhookService` nunca revierte un estado más reciente ante
      un evento fuera de orden — test 64/65 en verde.
- [ ] Con `billing.mercadopago.enabled=false`, el checkout no ofrece
      `MERCADO_PAGO` y el job de reconciliación no corre.
- [ ] Tests 62, 63, 64, 65 en verde.
