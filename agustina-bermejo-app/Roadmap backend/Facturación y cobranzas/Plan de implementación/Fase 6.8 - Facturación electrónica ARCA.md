---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.8
estado: para implementar
---

# Fase 6.8 — Facturación electrónica ARCA

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

Depende de [[Fase 6.2 - Pagos y allocations]] (`InvoicePaidEvent`, publicado
al confirmar un pago). Agrega la emisión de comprobante fiscal: cuando una
`Invoice` llega a `PAID`, nace automáticamente una `FiscalInvoice` en
`EMISSION_PENDING` — la integración real con ARCA (WSFEv1) queda como un
**stub** que no llama a ningún servicio externo todavía, para no bloquear al
Administrativo mientras esa integración no está conectada.

**No incluye**: la implementación real del cliente WSFEv1 — ver el checklist
de salida a producción fiscal en la spec técnica original, sección "Alcance
explícito", para lo que falta confirmar con el contable antes de ir a
producción real.

## Flujo de usuario (spec funcional)

**Flujo 13 — Factura electrónica (ARCA)**: cuando una cuota se termina de
pagar, el sistema queda preparado para emitir el comprobante fiscal
correspondiente y guardar una copia — tanto para la institución (visible en
la vista 360° del alumno, Fase 6.11) como para el propio alumno, que puede
descargar su comprobante desde su autoservicio igual que ya puede descargar
sus constancias. La integración real con ARCA queda como un adaptador
separado, a activar cuando el contable confirme el criterio exacto de
facturación (por cuota o agrupado).

### Criterios de aceptación (Dado/Cuando/Entonces, spec funcional)

- Cuota pagada, se emite su comprobante fiscal → tanto el Administrativo
  (desde la vista del alumno) como el propio Alumno (desde su autoservicio)
  pueden ver/descargar esa copia.
- Cuota recién pagada, se intenta emitir su comprobante fiscal → el pago ya
  quedó registrado de todas formas, sin importar si la emisión fiscal
  todavía está pendiente.

## `FiscalInvoice` (tabla `fiscal_invoice`)

```java
@Entity @Table(name = "fiscal_invoice")
public class FiscalInvoice {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @OneToOne(optional = false) @JoinColumn(name = "invoice_id", nullable = false, unique = true) private Invoice invoice;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private FiscalInvoiceStatus status;
    @Column(name = "invoice_type", length = 5) private String invoiceType;    // "A"|"B"|"C", null mientras EMISSION_PENDING
    @Column(name = "cae") private String cae;
    @Column(name = "number") private String number;
    @Column(name = "issued_at") private LocalDateTime issuedAt;
    @Column(name = "copy_storage_ref") private String copyStorageRef;
    // Campos de reintento — reemplaza una FiscalOutbox separada: como FiscalInvoice ya es 1:1 con
    // Invoice, una tabla outbox también 1:1 sería la misma relación duplicada en dos tablas.
    @Column(name = "retry_count", nullable = false) private int retryCount;
    @Column(name = "last_error_message", length = 1000) private String lastErrorMessage;
    @Column(name = "next_retry_at") private LocalDateTime nextRetryAt;
    // Snapshot del receptor al emitir — nunca se recalcula si el DNI de la Person cambia después,
    // mismo criterio que el resto de esta spec (nunca se recalcula retroactivamente un documento ya emitido).
    @Column(name = "receptor_identifier") private String receptorIdentifier;   // DNI o CUIT según se confirme
    @Column(name = "receptor_identifier_type", length = 10) private String receptorIdentifierType;   // "DNI"|"CUIT"
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // cuándo nació en EMISSION_PENDING, distinto de issuedAt
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;   // cada reintento la toca
}
```

`FiscalInvoice` se asocia 1:1 con `Invoice` (no con `Payment`), se emite
cuando esa `Invoice` puntual llega a `PAID`, sin importar si el pago que la
saldó fue individual o agrupado con otras. Si el contable confirma que ARCA
permite agrupar varios comprobantes en un único envío a WSFE, es un detalle
del adapter de integración, no un cambio de modelo.

## Toggle operativo — decisión 70

Pedido explícito: el sistema se va a empezar a usar sin tener ARCA activo
todavía (cobro 100% manual). Se agrega un flag de configuración
(`application.properties`, `false` por default):

- `billing.arca.enabled` — si es `false`, `ArcaSyncJob` no corre en
  absoluto (ni siquiera intenta, no genera ruido de reintentos fallidos
  contra un cliente que no existe todavía). Las `FiscalInvoice` quedan en
  `EMISSION_PENDING` indefinidamente, sin efecto sobre el resto del
  sistema — un `Invoice PAID` sigue `PAID` sin importar este flag.

Prenderlo más adelante es cambiar un valor de configuración, no tocar código
ni redeployar con cambios de esquema.

## Servicios de dominio

**`ArcaInvoiceEmitter`** (interfaz + `@EventListener(InvoicePaidEvent)`):
```java
public interface ArcaInvoiceEmitter {
    FiscalInvoice emitir(Invoice invoice);
}

@Component
public class StubArcaInvoiceEmitter implements ArcaInvoiceEmitter {
    // No llama a ningún servicio externo todavía — deja la FiscalInvoice en EMISSION_PENDING para
    // cuando se confirme con el contable el criterio de agrupación y se conecte el cliente real de WSFE.
    public FiscalInvoice emitir(Invoice invoice) {
        return fiscalInvoiceRepository.save(new FiscalInvoice(invoice, status = EMISSION_PENDING));
    }
}
```

**Jerarquía de excepciones ARCA** (distingue "reintentar solo" de "necesita a
un humano"):
```java
public abstract class ArcaIntegrationException extends RuntimeException { ... }
public class ArcaNetworkException extends ArcaIntegrationException { ... }        // timeout, servicio caído — reintentable
public class ArcaFiscalValidationException extends ArcaIntegrationException { ... } // CUIT inválido, dato rechazado por ARCA — no reintentable
```

**`ArcaSyncJob`** (`@Scheduled`, backoff con reintento formalizado):
```
función correr():
    si !billing.arca.enabled: salir sin hacer nada   // toggle, decisión 70 — ni siquiera consulta la tabla
    pendientes := fiscalInvoiceRepository.findByStatusAndNextRetryAtBefore(EMISSION_PENDING, now())
    para cada fiscalInvoice en pendientes:
        intentar:
            respuesta := arcaClientAdapter.emitirComprobante(construir request desde fiscalInvoice.invoice)
            fiscalInvoice.status = EMITTED; fiscalInvoice.cae = respuesta.cae; fiscalInvoice.number = respuesta.number; fiscalInvoice.issuedAt = now()
        capturar ArcaNetworkException:
            fiscalInvoice.retryCount++; fiscalInvoice.lastErrorMessage = ...; fiscalInvoice.nextRetryAt = now() + backoff(fiscalInvoice.retryCount)   // backoff exponencial, tope razonable
        capturar ArcaFiscalValidationException:
            fiscalInvoice.status = VALIDATION_FAILED; fiscalInvoice.lastErrorMessage = ...   // no se reintenta solo, queda visible para que el Administrativo lo corrija (ej. CUIT mal cargado) y lo reintente a mano
        guardar fiscalInvoice
```

`ArcaClientAdapter` (interfaz, parte de `ArcaInvoiceEmitter`) es la que en el
futuro hablará de verdad con WSFEv1 — hoy no tiene implementación real, solo
el contrato.

**Patrón de diseño usado**: Adapter — `ArcaInvoiceEmitter`/`ArcaClientAdapter`
traducen el dominio de cobranzas al formato que exige ARCA, manteniendo el
dominio ignorante de los detalles de WSFE/RG 5824. Domain Event
(`InvoicePaidEvent`, publicado desde Fase 6.2) desacopla el cobro de su
efecto secundario (emisión fiscal) sin que `PaymentService` conozca a sus
consumidores.

## Snapshot del receptor — decisión 73

`receptorIdentifier`/`receptorIdentifierType` se completan al emitir, como
snapshot — no se resuelven on-demand desde `Person` cada vez que se consulta
la `FiscalInvoice`, mismo criterio que el resto de esta spec (nunca se
recalcula retroactivamente un documento ya emitido). El tipo exacto (`DNI`
vs. `CUIT`) queda a confirmar con el contable antes de producción — ver
checklist de salida a producción fiscal en la spec técnica original.

## Repositorios

- `FiscalInvoiceRepository`: `findByStatusAndNextRetryAtBefore`.

## Excepciones nuevas

| Excepción | HTTP | Cuándo |
|---|---|---|
| `ArcaNetworkException` | — | no HTTP directo — interna del `ArcaSyncJob`, dispara reintento |
| `ArcaFiscalValidationException` | — | no HTTP directo — interna del `ArcaSyncJob`, dispara `VALIDATION_FAILED` |

## DTOs

```java
public record FiscalInvoiceResponse(
        Long invoiceId, String status, String invoiceType, String cae, String number,
        LocalDateTime issuedAt, String copyStorageRef, LocalDateTime createdAt, LocalDateTime updatedAt) {}
```

## Endpoints y autorización

```
GET    /invoices/{id}/fiscal-invoice                                          -> 200  ADMINISTRATIVO|DIRECTOR (vista institucional — pedido funcional: "guardar copia para nosotros y para el alumno")
GET    /me/invoices/{id}/fiscal-invoice                                       -> 200  autoservicio alumno (comprobante propio, 404 si esa Invoice no es del alumno autenticado)
```

## Migración (fragmento de `V23` para esta fase)

```sql
create table fiscal_invoice (
    ...,
    retry_count int not null default 0, last_error_message varchar(1000), next_retry_at timestamp(6),
    receptor_identifier varchar(255), receptor_identifier_type varchar(10),
    constraint uk_fiscal_invoice_invoice unique (invoice_id)
);
alter table fiscal_invoice add column created_at timestamp(6) not null, add column updated_at timestamp(6) not null;
```

## Observabilidad

`ArcaInvoiceEmitter` (stub) loguea en `INFO` cada vez que deja una
`FiscalInvoice` en `EMISSION_PENDING` — así, cuando se conecte el cliente
real, es fácil ver cuántas quedaron pendientes de la etapa stub.

## Máquina de estados (`FiscalInvoice`)

| Desde | Hacia | Disparador |
|---|---|---|
| — | `EMISSION_PENDING` | `Invoice` pasa a `PAID` → `ArcaInvoiceEmitter.emitir` |
| `EMISSION_PENDING` | `EMITTED` | `ArcaSyncJob` — `ArcaClientAdapter.emitirComprobante` devuelve CAE |
| `EMISSION_PENDING` | `EMISSION_PENDING` (mismo estado, `retryCount++`) | `ArcaSyncJob` captura `ArcaNetworkException` |
| `EMISSION_PENDING` | `VALIDATION_FAILED` | `ArcaSyncJob` captura `ArcaFiscalValidationException` |
| `VALIDATION_FAILED` | `EMISSION_PENDING` | Corrección manual del Administrativo (dato fiscal corregido) reencola para reintento — no automático |
| `EMITTED` | — | **Terminal.** |

## Checklist de salida a producción fiscal (antes de activar el cliente ARCA real)

Antes de activar `ArcaClientAdapter` real (reemplazar el stub), todo esto
tiene que estar confirmado con el responsable contable/fiscal — no es una
lista técnica, es una lista de decisiones que no puede tomar un desarrollador
solo. **Sin esto cerrado, `ArcaClientAdapter` se queda como interfaz sin
implementación real** — el resto del sistema (registro de pagos, cuotas,
reportes) funciona igual sin este punto resuelto, no es bloqueante para el
resto de esta fase.

- [ ] Tipo de comprobante por operación (A/B/C) y regla para elegir cuál según el receptor.
- [ ] Punto de venta y numeración a usar.
- [ ] Un comprobante por `Invoice` o agrupado por `Payment` (pregunta abierta 1 de la spec funcional — la RG 5824/2026 no lo aclara sin ambigüedad).
- [ ] Concepto/período que exige ARCA en cada comprobante y cómo se completa desde `Invoice.period`.
- [ ] Redondeos/decimales en el comprobante fiscal (ARS, `scale=2`) vs. lo que ARCA espera en su formato.
- [ ] Vencimiento del CAE y qué pasa si un comprobante emitido pierde vigencia antes de entregarse al alumno.
- [ ] Dónde se guarda la copia (`copyStorageRef`) y por cuánto tiempo (retención legal).
- [ ] Procedimiento de conciliación manual entre lo que dice `FiscalInvoice` localmente y lo que ARCA tiene registrado.

## Tests

60. `invoicePagaGeneraFiscalInvoiceEnEmissionPending` — `Invoice` pasa a `PAID` → se crea `FiscalInvoice(status=EMISSION_PENDING)` automáticamente vía `InvoicePaidEvent`, sin llamar a nada externo (stub).
61. `reintentarEmitirUnaFiscalInvoiceYaEmitidaEsNoOp` — forzar una segunda invocación de `ArcaInvoiceEmitter.emitir` sobre una `FiscalInvoice` ya `EMITTED` → no crea una segunda fila, no lanza error.
86. `fallaDeRedEnArcaIncrementaRetryCountYProgramaElPróximoIntento` — `ArcaClientAdapter` mockeado para lanzar `ArcaNetworkException` → `FiscalInvoice` sigue `EMISSION_PENDING`, `retryCount` sube en 1, `nextRetryAt` queda seteado a futuro.
87. `errorDeValidaciónFiscalNoSeReintentaSolo` — `ArcaClientAdapter` mockeado para lanzar `ArcaFiscalValidationException` → `FiscalInvoice.status=VALIDATION_FAILED`, `ArcaSyncJob` no la vuelve a tomar en corridas siguientes.
23. `alumnoDescargaSuPropioComprobanteFiscalYElAdministrativoVeLaMismaCopia` — `FiscalInvoice EMITTED` de una `Invoice` de un alumno. `GET /me/invoices/{id}/fiscal-invoice` autenticado como ese alumno → 200 con los mismos datos que `GET /invoices/{id}/fiscal-invoice` autenticado como `ADMINISTRATIVO`. Autenticado como otro alumno → 404.

Test nuevo a agregar en esta fase (no en la spec original, se desprende
directo de la decisión 70): `conBillingArcaEnabledFalseArcaSyncJobNoProcesaNadaYNoConsultaLaTabla`
— con el flag apagado, correr el job y verificar que ninguna `FiscalInvoice`
cambia de estado y que no se ejecuta ningún intento de conexión externa.

## Verificación

- [ ] Migración corre limpia después de `V23` (fragmentos 6.1-6.7).
- [ ] Con `billing.arca.enabled=false`, `ArcaSyncJob` no hace nada — cero
      llamadas a `arcaClientAdapter`.
- [ ] Tests 23, 60, 61, 86, 87 en verde.
