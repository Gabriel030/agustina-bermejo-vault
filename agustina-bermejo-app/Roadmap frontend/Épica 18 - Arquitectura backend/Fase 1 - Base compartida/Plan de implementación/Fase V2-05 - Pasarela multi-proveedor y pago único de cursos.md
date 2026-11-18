---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-05 — Pasarela multi-proveedor y pago único de cursos con cuotas

Fase del [[Propuesta - Motor de facturación v2]] **rediseñada el 12-oct-2026** por D-361…D-364. Reemplaza a la V2-05 original ("Adaptador Mercado Pago", ~300k, pausada por D-226 el 8-oct). Cobra online por **varios proveedores a la vez y reemplazables** (tarjeta propia con formulario del procesador, Mercado Pago, MODO) detrás del puerto `PaymentGateway` de V2-04a1, y convierte el curso de pago único en **una sola factura por el total** que el alumno puede pagar en cuotas de su tarjeta, con el costo de financiación a cargo del instituto.

Obligatorios: [[Resumen de facturación]] (lectura obligatoria de billing), [[Arquitectura y patrones - Motor de facturación v2]], [[Estrategia de pruebas - Motor de facturación v2]], convenciones de [[Plan de implementación - Base compartida]] y [[Fase V2-04 - Pagos y puerto de pasarelas]] (puerto, `Payment`, idempotencia). Código citado: `origin/develop` `d8663021`, rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

## Qué queda de la V2-05 original

| Alcance original (propuesta §14, fila V2-05) | En esta fase |
|---|---|
| `MercadoPagoPaymentGateway` | **Se mantiene** como uno de tres adaptadores (05e), con Checkout Pro y cuotas |
| Webhook genérico | **Se mantiene y se generaliza**: `POST /api/payment-webhooks/{gatewayCode}` para todos los proveedores (05d) |
| Eventos únicos | **Se mantiene**: `ProcessedEffectGuard` + `uk_payment_gateway_payment_id` (ya en V104) |
| Checkout de varias facturas por el total exacto (D-138) | **Se mantiene** (05d) |
| Consulta de pendientes | **Se mantiene**: job de reconciliación de pagos `PENDING` (05d) |
| — | **Nuevo**: tarjeta propia (05f), MODO (05g), registro de proveedores habilitados con configuración versionada (05b), modalidad del curso y factura única (05a), cuota mostrada y neto (05c, 05i), front (05h) |

V2-17 (dLocal) sigue pausada; con este diseño pasa a ser **un adaptador más** (sin cambios en facturación).

## Entregas (resumen)

Once paquetes de ≤100k (estimación ×1,5 incluida). Total ≈ **870k** (la original era ~300k solo para MP). Detalle y dependencias en "Partición en paquetes".

## Depende de

- **V2-04a1 ✅ (#194)**: `payment/gateway/PaymentGateway` (6 métodos), `PaymentGatewayCapabilities`, `PaymentGatewayRegistry` (`findGatewayByCode`, `findGatewayDeclaring`), `PaymentGatewayCode {MANUAL, MERCADO_PAGO, DLOCAL}`, `Payment.createPendingGatewayPayment`, `approvePayment`, `rejectPayment`, `cancelPendingPayment`, `CardPaymentDetails(cardType, installments, lastFourDigits)`, `WalletPaymentDetails`, `IdempotencyKeyHandler`, `PaymentGatewayAvailabilityPolicy` (D-226), índice `uk_payment_gateway_payment_id` (`V104__billing_v2_payment_model.sql:62`).
- **V2-04a2**: `PaymentApprovedEvent`, seguimiento de la factura pagada (inscripción por admisión, D-231/D-235), puente de MP según D-256. **V2-04b1**: `payment_checkout_item` (facturas elegidas de un pago). **V2-04c1**: operación `REVERSE_PAYMENT` (contracargo). **V2-04c2**: `Refund` con `requestRefundToGateway`.
- **V2-06a ✅**: circuito de configuración versionada (`ConfigurationScope`, `ConfigurationScopeHandler`, `BillingConfigurationReader`). **V2-06b1 ✅ (#191)**: precio versionado del curso (`PriceReader`).
- **V2-07a/b**: `InvoiceDiscount` con tipo propio para el descuento por pago único (D-363); si V2-07 no está, 05a agrega solo el tipo `SINGLE_PAYMENT` a `DiscountType`.
- **V2-19a ✅ (#205)**: tablero mensual, para el panel de neto (05i).
- **Mockups primero** (D-271, regla de frontend): 05h0 mockups con ux-advisor antes de 05h1/05h2.

**Estado actual que se reemplaza (verificado en `origin/develop`):**

- `PaymentGatewayRegistry.isEnabledByConfiguration` solo conoce MP y lee `PaymentGatewayConfig.mpEnabled` (`billing/payment/gateway/PaymentGatewayRegistry.java`, último método; `billing/entity/PaymentGatewayConfig.java`, tabla `payment_gateway_config` que además guarda alias/CBU/QR de transferencia).
- Legado de MP: `billing/usecase/paymentgateway/CreateMpPreferenceService`, `ProcessMpWebhookService` (idempotencia por `existsByExternalReference`, `:58`), `billing/infrastructure/SdkMercadoPagoPaymentFetcher` (solo lee `status`, `currency_id`, `external_reference`, `transaction_amount`, `installments`, `payment_type_id`), `MpWebhookSignatureVerifier` (HMAC correcto pero **sin tolerancia de `ts`**: no frena reenvíos viejos), `controller/MpWebhookController`.
- `OnlineCheckoutRequest(studentCurrentAccountId, amount, invoiceIds, idempotencyKey)` y `GatewayPaymentSnapshot(gatewayPaymentId, status, rawStatus, amount, paidOn)`: no llevan cuotas, costos ni neto.
- Curso de pago único hoy: lo **elige el alumno** (`usecase/paymentplan/SelectPaymentPlanForCourseService.java:52-75`, `PaymentPlanOption` con `cadence`, `upfrontDiscount` y ventana) y emite **todas las cuotas juntas** como facturas separadas (`planning/service/CourseInstallmentMode.UPFRONT`, `CoursePlanningPeriods.java:17`). `CourseTerms` (`configuration/domain/CourseTerms.java`) solo tiene `monthlyInstallmentDueDays`.

**Queda sin resolver al terminar:** pasarela en USD (D-088, contradicciones 11 y 13; los proveedores declaran solo ARS), débito automático, dLocal (V2-17), conciliación contra el archivo de liquidación del proveedor (solo se concilia por API, ver F7).

## Decisiones que implementa

| ID | Qué | Paquete |
|---|---|---|
| D-361 | Modalidad por curso (pago único o mensual), la elige la institución; pago único = una factura por el total | 05a |
| D-362 | Cuotas del medio de pago, costo absorbido por el instituto hasta N configurable; ficha "hasta N cuotas sin interés de $X"; costos por proveedor y cuotas para el neto | 05b, 05c, 05h2, 05i |
| D-363 | Descuento por pago único por curso, apagado por defecto | 05a, 05d |
| D-364 | Varios proveedores habilitables por separado: tarjeta propia (PCI), Mercado Pago, MODO | 05b, 05d–05g |
| D-082 | Adaptador por proveedor, capacidades declaradas, estados propios + crudos | todos |
| D-079 | Tipo de tarjeta y cuotas se toman de la respuesta del proveedor | 05d |
| D-138 | Pago online por el total exacto, más vencida primero | 05d |
| D-136 | Factura completa o nada | 05d |
| D-094, D-262 | Contracargo informado por el proveedor revierte el pago (total) | 05d (dispara V2-04c1) |
| D-154, D-169 | Fecha del pago = aprobación del proveedor | 05d |
| D-226 | Pasarela apagada: **se generaliza** a "cada proveedor apagado por defecto"; sigue vigente mientras ningún proveedor esté habilitado | 05b |
| D-256 | Pago aprobado con proveedor apagado: se acredita y se avisa | 05d |
| D-309 | Curso de pago único: acepta en pantalla que en la baja pierde lo pagado | 05a, 05h2 |
| D-085, D-254 | Cursos online solo por medios digitales | 05d |

## Flujos (spec funcional)

### F1. La institución configura el curso (05a, 05h1; D-361, D-363, D-362)

Configuración de facturación → tema **"Condiciones del curso"** (`COURSE_TERMS`, ya existe por curso). Campos nuevos: **Modalidad** (Pago único | Mensual; default Pago único para cursos nuevos, ver P1), **Descuento por pago en 1 cuota** (apagado | % ), **Cuotas sin interés hasta** (1…24, default 1 = sin cuotas). Mismo circuito: el administrativo propone, el director aprueba o publica directo (D-095, D-114); pantalla de cambio en 2 pasos Hoy/Nuevo/Diferencia. La versión que rige es la vigente **el día en que se emite la factura del curso** (el alumno no ve cambios a mitad de su compra).

### F2. La institución configura los proveedores (05b, 05h1; D-364, D-362)

Tema nuevo **"Medios de pago online"** (`ONLINE_PAYMENT_PROVIDERS`, global). Por proveedor (Tarjeta, Mercado Pago, MODO): **Habilitado** sí/no; **comisión por cobro** (%); **tabla de cuotas**: para cada cantidad ofrecida (1, 3, 6, 9, 12, 18…) el **costo de financiación** (%) que cobra el proveedor por absorber las cuotas; **días hasta disponer del dinero**. Las tasas **no se precargan** (no hay fuente oficial estable, ver Investigación): el instituto copia las de su panel ("Tu negocio > Costos" en MP, autogestión de Payway para tarjeta y MODO). Las **credenciales** (claves, secretos de webhook) **no van en esta configuración**: viven en variables de entorno/secretos del servidor, y la pantalla solo muestra "credenciales cargadas: sí/no".

Regla: un proveedor solo puede habilitarse si su adaptador está desplegado y sus credenciales cargadas (`PaymentGatewayAvailabilityPolicy`, se generaliza). La cantidad de cuotas sin interés configurada en el panel del proveedor **la tiene que poner el instituto igual** en el panel del proveedor (MP y Payway las configuran en su cuenta); el sistema además las acota por pago (F4).

### F3. Ficha del curso: "hasta N cuotas sin interés de $X" (05c, 05h2; D-362, D-363)

- `N = min(cuotas sin interés del curso, máx. cuotas configuradas entre los proveedores habilitados que declaran cuotas)`. Si `N = 1` o no hay proveedor habilitado, no se muestra la leyenda.
- `X = precio final del curso / N`, **redondeado hacia arriba al peso** (ver P3; con 405.860 y 12 → 33.821,67 → "$33.822", ejemplo de D-362).
- Con descuento por pago único prendido (D-363): además "o 1 pago de $Y" con `Y = precio final × (1 − descuento)`, HALF_UP a centavos.
- El precio final es el de `PriceReader` a la fecha de hoy (precio base − marketing, D-240). Es **informativo**: lo que se cobra es la factura.

### F4. El alumno paga el curso de pago único (05a, 05d–05g, 05h2; D-361, D-364, D-138, D-309)

1. Pide el curso → se emite **una factura** `COURSE_SINGLE_PAYMENT` (ver P2) por el total, con un renglón por mes del curso (mismo `charge_key` por período que hoy, para que la idempotencia y los reportes por mes sigan funcionando, y para que la baja aplique D-309 por renglón). Nace `AWAITING_PAYMENT` si el curso tiene descuento por pago único (el descuento se fija al elegir la forma, ver paso 3), si no `PENDING`.
2. Pantalla de pago (una sola, con stepper, D-189/D-271): resumen + **medios habilitados** (Tarjeta, Mercado Pago, MODO, Transferencia). Cada medio online muestra "hasta N cuotas sin interés". Un medio apagado no aparece; si ninguno está habilitado, la opción online se ve deshabilitada con "todavía no disponible" (D-226).
3. Si el curso tiene descuento por pago único: elige **"1 pago con X % off"** o **"en cuotas"**. "1 pago" agrega el descuento a la factura y limita el checkout a 1 cuota; transferencia cuenta como 1 pago.
4. Acepta "en la baja perdés lo pagado" (D-309). Sin aceptar, el botón no se habilita y el servidor rechaza (409 `SINGLE_PAYMENT_FORFEIT_NOT_ACCEPTED`).
5. Según el medio:
   - **Mercado Pago / MODO (redirección)**: el servidor crea el `Payment` `PENDING`, crea la preferencia/intención con el monto **calculado en el servidor** y el máximo de cuotas, y devuelve la URL; el alumno elige cuotas en la pantalla del proveedor.
   - **Tarjeta propia (formulario embebido)**: el front monta el formulario del procesador (campos seguros), que devuelve un **token** y las cuotas elegidas; el front manda token + cuotas + `Idempotency-Key`; el servidor valida cuotas ≤ N y crea el cobro con su clave secreta.
6. Vuelve a "Pago en proceso" (pantalla de retorno). **La verdad la da el webhook** (o la reconciliación), nunca la URL de retorno.
7. Webhook → se consulta el pago al proveedor → `APPROVED`: crédito en la cuenta, imputación (más vencida primero, D-089/D-235), factura `PAID`, `InvoicePaidEvent` → inscripción al curso (circuito de V2-04a2). Se guardan proveedor, cuotas, tipo de tarjeta, costo financiero, comisión y neto.

Si el alumno tiene deuda **más vencida**, el checkout la incluye (D-138): no puede pagar solo el curso.

### F5. Curso mensual (sin cambios de fondo)

Cuotas mensuales del instituto como hoy (D-039, job de emisión). Cada cuota se puede pagar online en **1 cuota** (no se ofrecen cuotas de tarjeta sobre una cuota mensual, ver P5) o por transferencia.

### F6. Fallos (05d; D-136, D-094, D-256)

| Caso | Qué pasa |
|---|---|
| Proveedor caído al crear el checkout | `Payment` → `CANCELLED` con motivo; 503 `PAYMENT_PROVIDER_UNAVAILABLE`; el alumno puede elegir otro medio |
| Pago pendiente (p. ej. MP `in_process`/`pending`) | `Payment` sigue `PENDING`, la factura no cambia; "Pago en proceso"; la reconciliación lo consulta cada hora |
| Rechazado | `Payment` → `REJECTED` con el detalle crudo; el alumno reintenta con una clave nueva (otro `Payment`) |
| Abandonado (nunca vuelve) | El checkout vence a las 24 h (`expiration_date_to` en MP); la reconciliación lo pasa a `CANCELLED` |
| Webhook repetido o fuera de orden | Idempotente: misma transición dos veces no hace nada (`ProcessedEffectGuard` + estado actual); una transición inválida se registra y se ignora |
| Monto informado ≠ monto del `Payment` | Se aprueba por el monto informado (la plata entró, D-256), se imputa por D-136 (si no cubre, queda a cuenta) y se avisa a administración |
| Dos pagos aprobados por las mismas facturas (dos pestañas) | El segundo queda como **saldo a favor** + aviso a administración; devolución por V2-04c2 |
| Pago aprobado con el proveedor apagado (link viejo) | Se acredita y se avisa (D-256) |
| Contracargo informado | `REVERSE_PAYMENT` (V2-04c1), total (D-262), la factura vuelve a `PENDING`/`OVERDUE` |
| Firma inválida o `ts` fuera de tolerancia | 401, no se procesa, se loguea con `x-request-id` |
| Moneda no soportada por el proveedor | `PaymentGatewayCapabilityPolicy` lo rechaza antes de crear nada (D-086) |

### F7. Conciliación y neto (05d, 05i)

- Cada pago aprobado guarda: `installments`, `cardType`, `grossAmount`, `providerFeeAmount`, `financingCostAmount`, `netAmount`, `moneyReleaseDate`, origen del neto (`REPORTED` si el proveedor lo informa — MP `transaction_details.net_received_amount` — o `ESTIMATED` con la configuración vigente al aprobar).
- Tablero (05i): panel "Cobrado online" por proveedor: bruto, costo financiero, comisión, neto, y diferencia estimado vs. informado.
- Job diario de reconciliación: pagos `PENDING` con más de 1 h → `fetchPaymentFromGateway`; pagos `APPROVED` del día anterior sin neto informado → reintenta leerlo.

### F8. Convivencia con transferencia

Transferencia sigue igual (V2-04b): es un medio más en la misma pantalla, cuenta como "1 pago" para el descuento de D-363, y una factura en revisión (`PAYMENT_UNDER_REVIEW`) **no** se puede pagar online a la vez (409 `INVOICE_UNDER_REVIEW`, D-261). Alias/CBU/QR de transferencia salen de `payment_gateway_config` a la configuración de transferencia sin cambio de contrato (solo se quita `mp_enabled`).

## Investigación de proveedores (12-oct-2026)

| Tema | Mercado Pago | MODO | Tarjeta propia |
|---|---|---|---|
| Integración | Checkout Pro (redirección; preferencia con `payment_methods.installments` y `default_installments`, `external_reference`, `notification_url`, `back_urls`, `expiration_date_to`) [5] o Checkout API / Card Payment Brick (embebido) [3] | En e-commerce se integra **sobre Payway**: el botón de MODO pide API key pública/privada e ID site de Payway [7]; vía agregador, el pago queda `PENDING` hasta que el alumno confirma en la página/QR de MODO y el resultado llega por webhook [6] | Payway (ex Decidir): token generado en el front con su SDK y cobro desde el backend con la clave privada [8]; o **Card Payment Brick de MP**, cuyos campos cumplen PCI y devuelven token, emisor y cuotas disponibles [3] |
| Cuotas sin interés | Las absorbe el vendedor; se configuran en la cuenta ("Costos y Cuotas") y el vendedor recibe el total menos financiación y comisión [9] | Se configuran en el panel de Payway y se informan a MODO por formulario [7] | Plan de cuotas del procesador/adquirente (Payway autogestión) [7] |
| Tasas | **No hay tabla oficial accesible**: terceros publican cifras distintas según el año (p. ej. 3/6/12 cuotas ≈ 10,49 / 18,69 / 32,29 % [9]; comisión 6,49 % + IVA al instante, menor con más días [10]). **Se dejan como configuración** | Sin fuente pública | Sin fuente pública |
| Datos del pago | `GET /v1/payments/{id}`: `status`, `status_detail`, `installments`, `payment_type_id`, `payment_method_id`, `external_reference`, `money_release_date`, `transaction_details.{net_received_amount, total_paid_amount, installment_amount}` [2] | Estado final por webhook (agregador) [6]; contrato directo a confirmar con MODO | Respuesta del cobro de Payway (estado, cuotas); timeout 6 s, hasta 20–30 s en picos: transacciones "Autorizadas" sin respuesta se anulan a mano [8] |
| Webhooks | Tópicos `payment`, `topic_chargebacks_wh`, `topic_merchant_order_wh`; responder 200/201 en ≤22 s; reintento cada 15 min; firma `x-signature` (`ts`, `v1`) HMAC con clave secreta por aplicación [1] | Webhook configurado por el comercio; firma no documentada públicamente [6] | No documentado públicamente [8]: se reconcilia consultando |
| Idempotencia | `X-Idempotency-Key` **obligatorio** en pagos y reembolsos desde 2023 [4] | — | — |

Fuentes: [1] [MP Webhooks](https://www.mercadopago.com.ar/developers/es/docs/your-integrations/notifications/webhooks) · [2] [MP Obtener pago](https://www.mercadopago.com.ar/developers/es/reference/online-payments/checkout-api-payments/get-payment/get) · [3] [MP Card Payment Brick](https://www.mercadopago.com/developers/en/docs/checkout-bricks/card-payment-brick/introduction) · [4] [MP Idempotency key obligatoria](https://www.mercadopago.com.ar/developers/en/news/2023/01/04/Idempotency-key-usage-will-be-mandatory) · [5] [MP Preferencias](https://www.mercadopago.com/developers/en/reference/preferences/_checkout_preferences/post) · [6] [Bamboo – MODO](https://docs.bamboopayment.com/docs/modo) · [7] [Tiendanube – MODO](https://ayuda.tiendanube.com/es_AR/modo/preguntas-frecuentes-sobre-modo) · [8] [SDK Payway venta online](https://packagist.org/packages/payway-ar/php-sdk-venta-online) · [9] [Tiendanube – cuotas MP](https://ayuda.tiendanube.com/122921-mercado-pago/preguntas-frecuentes-sobre-mercado-pago) · [10] [Ámbito – comisiones MP](https://www.ambito.com/informacion-general/una-una-todas-las-comisiones-que-se-lleva-mercado-pago-cada-venta-n5766651).

**Conclusiones para el diseño:** (1) hay **dos estilos de checkout** (redirección y formulario embebido con token) y el puerto tiene que soportar ambos; (2) las cuotas sin interés se activan en el panel de cada proveedor, el sistema solo **acota** (máximo por pago) y **registra** lo que el proveedor informa; (3) el neto informado existe en MP, en los demás se estima con la configuración; (4) MODO directo y webhooks de Payway no tienen documentación pública: **05g y la parte de webhook de 05f esperan la documentación del contrato comercial** (P7).

## Patrón de diseño usado

- **Adapter + Strategy por proveedor detrás del puerto `PaymentGateway`** (ya existe): cada proveedor traduce su API a `Payment`. Se elige sobre un `switch (gatewayCode)` porque agregar o quitar un proveedor por precio (D-364) debe ser **solo** un adaptador nuevo + una fila de configuración.
- **Registry de proveedores habilitados**: `PaymentGatewayRegistry` deja de preguntar por MP y lee la configuración versionada `ONLINE_PAYMENT_PROVIDERS` (`OnlinePaymentProviderSettings`) para decidir qué está habilitado; `listEnabledGatewaysFor(currency, requiredCapabilities)` alimenta la pantalla del alumno.
- **Variante de checkout como tipo sellado**: `OnlineCheckoutSession` pasa a `sealed interface` con `RedirectCheckoutSession(checkoutUrl, expiresAt)` y `EmbeddedCardFormSession(publicKey, amount, maxInstallments)`; el puerto suma `confirmEmbeddedCardPayment(EmbeddedCardPaymentRequest)` (token, cuotas, método, emisor). Un adaptador de redirección lo declara no soportado por capacidad (`checkoutStyles`), no con `if`.
- **Value Object `InstallmentOffer`** (`installments`, `installmentAmount`, `interestFree`) y **Policy `InstallmentOfferCalculator`** (pura) para F3: misma lógica para la ficha, la pantalla de pago y la validación del servidor.
- **Value Object `GatewaySettlement`** (`grossAmount`, `providerFee`, `financingCost`, `netAmount`, `moneyReleaseDate`, `source REPORTED|ESTIMATED`) y **Strategy `SettlementEstimator`** para el neto cuando el proveedor no lo informa.
- **Pipeline** (`BillingOperationPipeline`): `START_ONLINE_CHECKOUT`, `CONFIRM_EMBEDDED_CARD_PAYMENT`, `RECONCILE_GATEWAY_PAYMENT` son `BillingOperation` (ArchUnit `economicStateIsPersistedOnlyByOperations`).
- **Anti-Corruption Layer** por proveedor: los DTOs del SDK no salen de `payment/gateway/<proveedor>/`; regla ArchUnit nueva `providerSdkTypesStayInTheirAdapter`.
- **Configuración versionada** (V2-06a): dos ámbitos con su `ConfigurationScopeHandler`, sin circuito nuevo.

## Diseño técnico

### Paquetes

- `billing/payment/gateway/` — puerto ampliado, registro, `InstallmentOfferCalculator`, `SettlementEstimator`.
- `billing/payment/gateway/mercadopago/` — `MercadoPagoPaymentGateway`, `MercadoPagoWebhookVerifier` (sale de `infrastructure/MpWebhookSignatureVerifier`, con tolerancia de `ts`), mapeos.
- `billing/payment/gateway/card/` — `CardProcessorPaymentGateway` (código `CARD_PROCESSOR`; implementación inicial según P4).
- `billing/payment/gateway/modo/` — `ModoPaymentGateway`.
- `billing/payment/{operation,usecase,controller,dto}` — checkout, confirmación, webhook, reconciliación.
- `billing/configuration/domain/` — `OnlinePaymentProviderSettings`, `CourseTerms` ampliado.
- Se borran: `usecase/paymentgateway/{CreateMpPreference*,ProcessMpWebhook*}`, `infrastructure/{SdkMercadoPagoPaymentFetcher,MercadoPagoPaymentFetcher,MercadoPagoApprovedPayment,MpWebhookSignatureVerifier}`, `controller/MpWebhookController`, `dto/MpPreferenceResponse`, `exception/InvalidMpWebhookSignatureException` (reemplazada por `InvalidGatewayWebhookSignatureException`).

### Puerto (delta sobre V2-04a1)

```java
public interface PaymentGateway {
    PaymentGatewayCode gatewayCode();
    PaymentGatewayCapabilities describeCapabilities();
    OnlineCheckoutSession createOnlineCheckout(OnlineCheckoutRequest request);
    GatewayPaymentSnapshot confirmEmbeddedCardPayment(EmbeddedCardPaymentRequest request);
    GatewayNotification parseAndVerifyWebhookNotification(WebhookHttpRequest request);
    GatewayPaymentSnapshot fetchPaymentFromGateway(String gatewayPaymentId);
    GatewayChargebackSnapshot fetchChargebackFromGateway(String gatewayChargebackId);
    GatewayRefundResult requestRefundToGateway(String gatewayPaymentId, NonNegativeMoney amount);
}

public record OnlineCheckoutRequest(Long paymentId, Long studentCurrentAccountId, NonNegativeMoney amount, List<Long> invoiceIds,
        int maxInstallments, String description, CheckoutReturnUrls returnUrls, Instant expiresAt, String idempotencyKey) {}

public record GatewayNotification(GatewayNotificationKind kind, String gatewayResourceId, String requestId) {}

public record GatewayPaymentSnapshot(String gatewayPaymentId, String externalReference, PaymentStatus status, GatewayRawStatus rawStatus,
        NonNegativeMoney amount, LocalDate paidOn, PaymentMethodDetails methodDetails, Optional<GatewaySettlement> reportedSettlement) {}
```

- `PaymentGatewayCode` suma `CARD_PROCESSOR`, `MODO` (online). `PaymentGatewayCapabilities` suma `Set<CheckoutStyle> checkoutStyles` (`REDIRECT`, `EMBEDDED_CARD_FORM`) y `int maxSupportedInstallments`.
- `GatewayNotificationKind`: `PAYMENT`, `CHARGEBACK`, `IGNORED` (p. ej. `merchant_order`).
- `external_reference` = **`Payment.id` propio** (hoy MP usa el id de factura): el `Payment` `PENDING` se crea **antes** de llamar al proveedor, así el webhook siempre encuentra su pago.
- Idempotencia hacia el proveedor: `X-Idempotency-Key` = `payment-<id>-<intento>` (MP lo exige, [4]).

### Configuración versionada

```java
public record CourseTerms(int monthlyInstallmentDueDays, CoursePaymentMode paymentMode,
        Optional<Percentage> singlePaymentDiscount, int maxInterestFreeInstallments) implements ConfigurationValues {}

public record OnlinePaymentProviderSettings(Map<PaymentGatewayCode, ProviderSettings> providers) implements ConfigurationValues {}
public record ProviderSettings(boolean enabled, Percentage processingFeeRate, int settlementDays,
        List<InstallmentPlanCost> installmentPlans) {}
public record InstallmentPlanCost(int installments, Percentage financingCostRate) {}
```

- `CourseTerms.initial()` = `(10, SINGLE_PAYMENT, empty, 1)`; los cursos con `PaymentPlanOption` mensual existente se migran a `MONTHLY` (P1). `ConfigurationValues` sigue con `@JsonSubTypes`; nuevo `ConfigurationScope.ONLINE_PAYMENT_PROVIDERS` + `ConfigurationTopic.ofOnlinePaymentProviders()` + `PlainScopeHandler`.
- Policies de configuración (momento `ONLINE_PAYMENT_PROVIDER_SETTINGS`, nuevo): `InstallmentPlansAreDistinctAndAscendingPolicy`, `ProviderEnabledOnlyWithAdapterAndCredentialsPolicy` (D-226/D-364), `MaxInterestFreeInstallmentsWithinProviderPlansPolicy` (aviso, no bloqueo: el curso puede pedir 12 aunque hoy ningún proveedor llegue).
- `PaymentGatewayAvailabilityPolicy` se generaliza: `enabledByConfiguration` sale de la versión vigente, no de `payment_gateway_config.mp_enabled` (se migra el valor actual como versión inicial).

### Cálculos

- **Cuota mostrada** (`InstallmentOfferCalculator`, pura): entrada precio final, `CourseTerms`, proveedores habilitados con su máximo; salida `List<InstallmentOffer>` y `bestInterestFreeOffer`. `installmentAmount = ceil(price / N)` a peso entero (P3). Monto cobrado: siempre el total de la factura.
- **Neto estimado** (`SettlementEstimator`): `providerFee = gross × processingFeeRate`; `financingCost = gross × rate(installments)` del plan vigente **el día de la aprobación**; `net = gross − providerFee − financingCost`, HALF_UP por término, `NonNegativeMoney`. Si `installments` no figura en la tabla: `financingCost` desconocido → `net` vacío + alerta `INSTALLMENT_PLAN_COST_MISSING` (no se inventa).
- **Neto informado**: MP `transaction_details.net_received_amount` → `REPORTED`; se guarda también el estimado para el panel de diferencias.

### Modelo y migración

- `payment` suma: `installments int null`, `provider_fee_amount`, `financing_cost_amount`, `net_amount` (`numeric(14,2)` con `CHECK >= 0`), `settlement_source varchar(16)`, `money_release_date date`, `checkout_style varchar(24)`, `checkout_expires_at timestamptz`. Índice `ix_payment_pending_online (status, gateway) where status = 'PENDING' and gateway <> 'MANUAL'` para la reconciliación.
- `invoice`: `InvoiceType.COURSE_SINGLE_PAYMENT` (P2) con hasta N renglones (como `ANNUAL_UPFRONT`, `Invoice.java:451`), `InvoiceIssuingReason.COURSE_ADMISSION`; `DiscountType.SINGLE_PAYMENT`.
- `invoice_single_payment_acceptance (invoice_id, accepted_by_person_id, accepted_at, text_version)` para D-309.
- `payment_gateway_config.mp_enabled` → versión inicial de `ONLINE_PAYMENT_PROVIDERS`; columna borrada en el mismo paquete (05b).
- `PaymentPlanOption`/`PaymentPlanSelection` de curso: se migran a `CourseTerms.paymentMode` y se dejan de leer para cursos (05a); el borrado físico queda para cuando V2-08 resuelva el pago anual de carrera (mismas tablas).
- **Número de migración**: mirar el último en `origin/develop` y `origin/master` al crear (hoy V109 en develop); un número por paquete con migración (05a, 05b, 05d).

### Operaciones

| Operación | Momento | Pre | Procesamiento | Eventos |
|---|---|---|---|---|
| `START_ONLINE_CHECKOUT` | `PAYMENT_REGISTRATION` | `IdempotencyKeyHandler` | Policies; si corresponde aplica el descuento de 1 pago y emite la factura (`AWAITING_PAYMENT` → `ISSUED`); `Payment.createPendingGatewayPayment` + `payment_checkout_item`; **fuera de la transacción** llama `createOnlineCheckout`; si falla, `cancelPendingPayment` | `OnlineCheckoutStartedEvent` (auditoría) |
| `CONFIRM_EMBEDDED_CARD_PAYMENT` | `PAYMENT_REGISTRATION` | `IdempotencyKeyHandler` | valida cuotas ≤ N; `confirmEmbeddedCardPayment`; aplica el snapshot como `RECONCILE` | según resultado |
| `RECONCILE_GATEWAY_PAYMENT` | `GATEWAY_RECONCILIATION` (nuevo) | — | lock cuenta → facturas (orden §3.6); transición por el snapshot; `APPROVED`: `approvePayment` + `recordPaymentReceivedCredit` + imputación + liquidación | `PaymentApprovedEvent`, `PaymentRejectedEvent`, `GatewayPaymentAnomalyDetectedEvent` (aviso a administración) |
| Contracargo | — | — | `RECONCILE` con `CHARGEBACK` delega en `REVERSE_PAYMENT` de V2-04c1 | `PaymentChargedBackEvent` |

Lo que mueve plata es **síncrono** (regla `asyncListenersInBillingOnlyForPostProcessing`); el webhook responde 200 después del commit (MP da 22 s, [1]); si la consulta al proveedor falla, responde 500 y el proveedor reintenta.

### Policies (momento `PAYMENT_REGISTRATION` salvo indicación)

`OnlinePaymentAmountMatchesSelectedInvoicesPolicy` (D-138: total exacto, calculado en el servidor; el cliente nunca manda monto), `OldestOverdueInvoicesIncludedPolicy` (D-138), `RequestedInstallmentsWithinOfferPolicy` (D-362), `SinglePaymentDiscountOnlyWithOneInstallmentPolicy` (D-363), `SinglePaymentForfeitAcceptedPolicy` (D-309), `InvoiceNotUnderReviewPolicy` (D-261), `OnlineCourseDigitalMethodsOnlyPolicy` (D-085, ya cubierta en V2-04, se reutiliza), `PaymentGatewayCapabilityPolicy` (moneda, estilo, cuotas). Momento `GATEWAY_RECONCILIATION`: `ReportedAmountMatchesPaymentPolicy` (no deniega: marca anomalía), `ReportedInstallmentsWithinOfferPolicy` (ídem, para MP donde el alumno elige afuera).

### Endpoints

| Método | Ruta | Rol | Notas |
|---|---|---|---|
| GET | `/api/courses/{id}/installment-offer` | público (ficha) | `{ maxInterestFreeInstallments, installmentAmount, singlePaymentAmount? }` |
| GET | `/api/me/online-payment-methods?invoiceIds=` | alumno | medios habilitados con su oferta de cuotas |
| POST | `/api/me/online-checkouts` | alumno | `Idempotency-Key`; body `{ gatewayCode, invoiceIds, paymentForm: SINGLE|INSTALLMENTS, forfeitAccepted }` → `RedirectCheckoutSession` o `EmbeddedCardFormSession` |
| POST | `/api/me/online-checkouts/{paymentId}/card-confirmation` | alumno | `Idempotency-Key`; `{ token, installments, paymentMethodId, issuerId }` (nunca número de tarjeta) |
| GET | `/api/me/payments/{paymentId}` | alumno | estado para la pantalla de retorno (polling cada 3 s, máx. 60 s) |
| POST | `/api/payment-webhooks/{gatewayCode}` | público, firmado | reemplaza `/api/mp/webhook` (alias 1 release, P8) |
| GET/POST | configuración | admin propone / director aprueba | por el circuito de V2-06a |

### Seguridad

- **PCI**: el instituto nunca recibe número, vencimiento ni CVV; solo token del formulario del procesador (SAQ A, [3]). El DTO de confirmación no tiene campos de tarjeta; test ArchUnit/JSON que falla si aparece `cardNumber|pan|cvv|securityCode` en un DTO. Logs: filtro que enmascara `token`.
- **CSP** del front: solo los dominios de los SDK habilitados (`sdk.mercadopago.com`, el de Payway) en `script-src`/`frame-src`.
- **Webhooks**: firma por proveedor dentro del adaptador (MP: HMAC-SHA256 de `id:<data.id>;request-id:<x-request-id>;ts:<ts>;`, comparación en tiempo constante, **tolerancia de `ts` ±5 min**); sin secreto → se rechaza salvo perfil `local` (hoy igual); para proveedores sin firma documentada, el webhook **solo dispara la consulta** a la API con credenciales propias (nunca se confía en el cuerpo).
- **Montos**: siempre calculados en el servidor desde las facturas; el snapshot del proveedor se compara contra el `Payment`; `external_reference` debe ser un `Payment` del mismo proveedor.
- Credenciales por variables de entorno (`PAYMENTS_MP_ACCESS_TOKEN`, `PAYMENTS_MP_WEBHOOK_SECRET`, `PAYMENTS_CARD_*`, `PAYMENTS_MODO_*`), nunca en la base ni en la configuración versionada.
- Rate limit al webhook y a la creación de checkouts por alumno (10/min).

### Observabilidad

Log estructurado por pago (`paymentId`, `gateway`, `gatewayPaymentId`, `x-request-id`, transición). Métricas: checkouts creados/aprobados/rechazados/abandonados por proveedor, latencia del proveedor, anomalías. Alerta a administración por `GatewayPaymentAnomalyDetectedEvent`.

## Tests

Herramientas: JUnit puro para Policies y calculadoras, Testcontainers + MockMvc para flujos, **WireMock** para las APIs de los proveedores (nunca sandbox real en CI), jqwik donde se indica. Cada test lleva `@Tag("D-xxx")`.

### 05a — Modalidad del curso y factura única

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| a01 | D-361 | curso de 6 meses `SINGLE_PAYMENT`, precio 405.860 | el alumno pide el curso | una sola factura `COURSE_SINGLE_PAYMENT` de 405.860 con 6 renglones por período; ninguna cuota mensual | Testcontainers |
| a02 | D-361 | curso `MONTHLY` | corre el job de marzo | emite la cuota de marzo como hoy | Testcontainers |
| a03 | D-361 | el alumno manda un `paymentPlanOptionId` para un curso | `select` | 409 `COURSE_PAYMENT_MODE_SET_BY_INSTITUTION` | MockMvc |
| a04 | D-363 | descuento por pago único apagado | se emite la factura | sin descuento; nace `PENDING` | JUnit |
| a05 | D-363 | descuento 10 % prendido | se emite la factura | nace `AWAITING_PAYMENT`, sin descuento aplicado todavía | Testcontainers |
| a06 | D-361 | cambio de modalidad aprobado el 3/3 | factura emitida el 2/3 y otra el 4/3 | la primera con la versión vieja, la segunda con la nueva | Testcontainers |
| a07 | D-021 | dos pedidos simultáneos del mismo curso | emitir | una sola factura (`uk_invoice_line_charge_key`), el otro `ALREADY_ISSUED` | concurrencia 2 hilos |
| a08 | D-309 | baja del curso de pago único pagado | baja el 15/5 | ninguna NC ni crédito; los 6 renglones siguen en la factura `PAID` | Testcontainers |
| a09 | — | cursos con `PaymentPlanOption` mensual existentes | migración | `CourseTerms.paymentMode = MONTHLY`; los demás `SINGLE_PAYMENT` | Flyway test |
| a10 | D-363 | descuento fuera de 0..100 | proponer configuración | 400 por el VO `Percentage` | JUnit |

### 05b — Configuración de proveedores y registro

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| b01 | D-364 | MP y tarjeta habilitados, MODO no | `listEnabledGatewaysFor(ARS)` | MP y tarjeta | JUnit |
| b02 | D-226 | ningún proveedor habilitado | `findGatewayByCode(MERCADO_PAGO)` | `PAYMENT_GATEWAY_UNAVAILABLE` | JUnit |
| b03 | D-364 | habilitar MODO sin credenciales cargadas | proponer | 400 `PROVIDER_CREDENTIALS_MISSING` | MockMvc |
| b04 | D-364 | habilitar un proveedor sin adaptador desplegado | proponer | 400 `PROVIDER_ADAPTER_NOT_DEPLOYED` | JUnit |
| b05 | D-362 | tabla de cuotas con 6 repetido o desordenada | proponer | 400 `INSTALLMENT_PLANS_INVALID` | JUnit |
| b06 | D-095 | administrativo propone, director aprueba | flujo de configuración | versión `EFFECTIVE` al día siguiente; historial | Testcontainers |
| b07 | D-226 | `mp_enabled = true` en `payment_gateway_config` | migración | versión inicial con MP habilitado; columna borrada | Flyway test |
| b08 | — | dos adaptadores con el mismo código | arranque | falla al arrancar (ya existe, regresión) | JUnit |

### 05c — Cuota mostrada y neto estimado

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| c01 | D-362 | 405.860, curso hasta 12, MP hasta 12 | oferta | "12 cuotas de $33.822" | JUnit |
| c02 | D-362 | curso hasta 12, proveedores hasta 6 | oferta | N = 6 | JUnit |
| c03 | D-362 | curso hasta 1 o ningún proveedor | oferta | sin leyenda | JUnit |
| c04 | D-363 | descuento 10 % | oferta | "o 1 pago de $365.274,00" | JUnit |
| c05 | D-362 | jqwik: precio y N cualesquiera | oferta | `installmentAmount × N ≥ precio` y `< precio + N` | jqwik |
| c06 | D-362 | 405.860 en 12 cuotas, comisión 6 %, financiación 30 % (valores de prueba) | estimar neto | fee 24.351,60, financiación 121.758,00, neto 259.750,40 | JUnit |
| c07 | D-362 | 9 cuotas sin fila en la tabla | estimar | neto vacío + `INSTALLMENT_PLAN_COST_MISSING` | JUnit |
| c08 | D-097 | precio en USD | oferta | sin oferta online (ningún proveedor declara USD) | JUnit |
| c09 | D-362 | `GET /courses/{id}/installment-offer` | anónimo | 200 con la oferta | MockMvc |

### 05d — Checkout y webhook genéricos

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| d01 | D-138 | marzo vencida 50.000 y el curso 405.860 | checkout solo del curso | 409 `OLDER_OVERDUE_INVOICE_NOT_INCLUDED` | MockMvc |
| d02 | D-138 | marzo + curso | checkout | `Payment PENDING` 455.860 con 2 ítems; monto no viene del cliente | Testcontainers + gateway falso |
| d03 | D-362 | checkout con N = 6 | `createOnlineCheckout` | `maxInstallments = 6` | JUnit |
| d04 | D-363 | descuento 10 %, forma `SINGLE` | checkout | factura `ISSUED` por 365.274 con descuento `SINGLE_PAYMENT`; `maxInstallments = 1` | Testcontainers |
| d05 | D-309 | sin `forfeitAccepted` | checkout de curso de pago único | 409 `SINGLE_PAYMENT_FORFEIT_NOT_ACCEPTED` | MockMvc |
| d06 | — | misma `Idempotency-Key` dos veces | checkout | mismo `Payment` y misma sesión | Testcontainers |
| d07 | — | proveedor responde 503 | checkout | `Payment CANCELLED`, 503 `PAYMENT_PROVIDER_UNAVAILABLE`, factura intacta | Testcontainers |
| d08 | D-364, D-079 | snapshot aprobado con 12 cuotas crédito | webhook | `APPROVED`, factura `PAID`, `installments=12`, `cardType=CREDIT`, liquidación guardada, `InvoicePaidEvent` | Testcontainers |
| d09 | — | el mismo webhook 2 veces en paralelo | procesar | un solo crédito en la cuenta | concurrencia 2 hilos |
| d10 | — | snapshot `pending` y luego `approved` | dos webhooks | `PENDING` → `APPROVED`; uno `approved` y después `pending` viejo: queda `APPROVED` | Testcontainers |
| d11 | — | snapshot rechazado | webhook | `REJECTED`, factura sin cambios | Testcontainers |
| d12 | D-256 | monto informado 400.000 ≠ 405.860 | webhook | aprobado por 400.000, a cuenta (D-136), anomalía y aviso | Testcontainers |
| d13 | — | dos pagos aprobados por las mismas facturas | segundo webhook | saldo a favor + anomalía | Testcontainers |
| d14 | D-094, D-262 | contracargo informado de un pago aprobado | webhook `CHARGEBACK` | `REVERSE_PAYMENT`: `CHARGED_BACK`, factura `OVERDUE` si venció | Testcontainers |
| d15 | — | `PENDING` de hace 25 h | reconciliación | consulta; sin pago → `CANCELLED` | Testcontainers + reloj fijo |
| d16 | D-154 | aprobado el 9/3 notificado el 12/3 | webhook | `paidOn = 9/3` | Testcontainers |
| d17 | D-261 | factura en revisión de transferencia | checkout | 409 `INVOICE_UNDER_REVIEW` | MockMvc |
| d18 | — | `external_reference` de otro proveedor o inexistente | webhook | se ignora con log, 200 | MockMvc |
| d19 | — | DTO de confirmación | escaneo | ningún campo de tarjeta (`cardNumber`, `cvv`…) | ArchUnit/JUnit |

### 05e — Adaptador Mercado Pago

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| e01 | D-362 | checkout de 405.860 hasta 12 cuotas | crear preferencia | body con `external_reference=<paymentId>`, `payment_methods.installments=12`, `notification_url`, `expiration_date_to` +24 h, `X-Idempotency-Key` | WireMock |
| e02 | — | firma válida | `parseAndVerify` | `PAYMENT` con `data.id` | JUnit |
| e03 | — | `ts` de hace 10 min | `parseAndVerify` | `InvalidGatewayWebhookSignatureException` (401) | JUnit |
| e04 | — | `v1` alterado | `parseAndVerify` | 401 | JUnit |
| e05 | D-079 | `GET /v1/payments/{id}` aprobado, `installments=12`, `credit_card`, `net_received_amount` | `fetchPaymentFromGateway` | snapshot con cuotas, crédito y liquidación `REPORTED` | WireMock |
| e06 | — | `status=in_process` | fetch | `PENDING` con crudo guardado | WireMock |
| e07 | D-094 | tópico `topic_chargebacks_wh` | parse + fetch | `CHARGEBACK` del pago | WireMock |
| e08 | — | tópico `topic_merchant_order_wh` | parse | `IGNORED`, 200 | JUnit |
| e09 | — | regla nueva | ArchUnit | ningún tipo `com.mercadopago..` fuera de `gateway/mercadopago` | ArchUnit |
| e10 | D-256 | link viejo con MP apagado | webhook | aprobado y aviso (regresión del puente de V2-04a2 sobre el adaptador nuevo) | Testcontainers |

### 05f — Tarjeta propia (formulario embebido)

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| f01 | D-364 | tarjeta habilitada | checkout | `EmbeddedCardFormSession` con clave pública, monto y máx. cuotas | MockMvc |
| f02 | D-362 | confirmación con 18 cuotas y N = 12 | confirmar | 409 `INSTALLMENTS_NOT_OFFERED`; no se llama al procesador | MockMvc |
| f03 | D-364 | token válido, 6 cuotas | confirmar | cobro con `X-Idempotency-Key`, aprobado, factura `PAID` | WireMock + Testcontainers |
| f04 | — | timeout del procesador | confirmar | `PENDING`; la reconciliación lo resuelve; nunca un segundo cobro con otra clave | WireMock |
| f05 | — | misma confirmación dos veces | confirmar | un solo cobro | Testcontainers |
| f06 | — | logs del request | confirmar | el token aparece enmascarado | JUnit (appender) |

### 05g — MODO

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| g01 | D-364 | MODO habilitado | checkout | `RedirectCheckoutSession` (link/QR) | WireMock |
| g02 | D-364 | notificación de MODO | webhook | consulta a la API y aplica el estado | WireMock + Testcontainers |
| g03 | D-079 | pago en 3 cuotas | fetch | `CardPaymentDetails(CREDIT, 3, …)` | WireMock |

### 05h1/05h2 — Front

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| h01 | D-361, D-363 | director en Condiciones del curso | cambia a pago único + 10 % | paso 2 con Hoy/Nuevo/Diferencia | Vitest + RTL |
| h02 | D-364, D-362 | administrativo en Medios de pago online | carga tabla de cuotas de MP | propuesta enviada; ve "credenciales cargadas: sí/no" | Vitest + RTL |
| h03 | D-362 | ficha de curso con oferta | render | "Hasta 12 cuotas sin interés de $33.822" | Vitest + RTL |
| h04 | D-364 | MP y tarjeta habilitados | pantalla de pago | dos medios online + transferencia | Vitest + RTL |
| h05 | D-226 | ninguno habilitado | pantalla de pago | online deshabilitado con "todavía no disponible" | Vitest + RTL |
| h06 | D-309 | sin tildar la aceptación | pantalla de pago | botón deshabilitado | Vitest + RTL |
| h07 | — | retorno con pago `PENDING` → `APPROVED` | polling | "Pago en proceso" → "Pago aprobado" | Vitest + RTL (fake timers) |
| h08 | D-363 | descuento prendido | elige "1 pago" | monto con descuento y "1 cuota" | Vitest + RTL |

### 05i — Neto en el tablero

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| i01 | D-362 | 3 pagos MP y 2 de tarjeta en marzo | panel "Cobrado online" | bruto, financiación, comisión y neto por proveedor | Testcontainers + MockMvc |
| i02 | D-362 | pago con neto informado y estimado distintos | panel | diferencia visible por proveedor | Testcontainers |
| i03 | D-097 | sin `currency` | panel | 400 `CURRENCY_REQUIRED` | MockMvc |

## Partición en paquetes

Estimación base ×1,5, tope 100k por paquete.

| Orden | Paquete | Contenido | Tests | Depende de | Base → ×1,5 |
|---|---|---|---|---|---|
| 1 | **V2-05a** Modalidad del curso y factura única | `CourseTerms` ampliado, `COURSE_SINGLE_PAYMENT`, `DiscountType.SINGLE_PAYMENT`, aceptación D-309, fin de la elección del alumno para cursos, migración | a01–a10 | V2-04a2, V2-06b1 ✅ | 65k → **~95k** |
| 2 | **V2-05b** Proveedores habilitados | ámbito `ONLINE_PAYMENT_PROVIDERS`, policies, registro generalizado, `PaymentGatewayCode` + capacidades, migración de `mp_enabled` | b01–b08 | V2-04a1 ✅, V2-06a ✅ | 55k → **~85k** |
| 3 | **V2-05c** Cuota mostrada y neto | `InstallmentOfferCalculator`, `SettlementEstimator`, endpoint de la ficha | c01–c09 | 05a, 05b | 40k → **~60k** |
| 4 | **V2-05d** Checkout y webhook genéricos | puerto ampliado, operaciones, policies, endpoints, reconciliación, migración de `payment`, gateway falso de test | d01–d19 | 05c, V2-04b1, V2-04c1 | 65k → **~100k** |
| 5 | **V2-05e** Adaptador Mercado Pago | adaptador Checkout Pro, verificador con tolerancia, contracargos, borrado del legado MP | e01–e10 | 05d | 60k → **~90k** |
| 6 | **V2-05f** Tarjeta propia | adaptador según P4, formulario embebido (backend + componente), CSP | f01–f06 | 05d (05e si P4 = Card Payment Brick de MP) | 60k → **~90k** |
| 7 | **V2-05g** MODO | adaptador | g01–g03 | 05d + documentación/credenciales de MODO (P7) | 45k → **~70k** |
| 8 | **V2-05h0** Mockups | ficha, pantalla de pago con medios, retorno, configuración de proveedores y del curso (skill `vidrio-liquido-mockup` + ux-advisor) | — | — (puede arrancar ya) | 40k → **~60k** |
| 9 | **V2-05h1** Front de configuración | Condiciones del curso + Medios de pago online | h01–h02 | 05h0 aprobado, 05a, 05b | 50k → **~75k** |
| 10 | **V2-05h2** Front del alumno | ficha, pantalla de pago, formulario embebido, retorno | h03–h08 | 05h0, 05c, 05d (+05e/05f para probar con datos) | 65k → **~95k** |
| 11 | **V2-05i** Neto en el tablero | panel "Cobrado online" | i01–i03 | 05d, V2-19a ✅ | 35k → **~50k** |

Total ≈ **870k**. Paralelos: 05a ∥ 05b ∥ 05h0; 05e ∥ 05f ∥ 05g tras 05d; 05i tras 05d. Camino crítico: V2-04a2 → 05a → 05c → 05d → 05e → 05h2.

## Verificación

CI local completa (backend `./mvnw verify` con PIT del camino del dinero, front `npm run lint && npm test && npm run build`); por paquete de adaptador, una prueba manual documentada contra el **sandbox** del proveedor (credenciales de prueba del instituto, nunca en CI): pagar 405.860 en 12 cuotas y ver la factura `PAID` con cuotas y neto.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| El alumno elige en MP más cuotas que las configuradas (Checkout Pro manda el panel) | `payment_methods.installments` en la preferencia + `ReportedInstallmentsWithinOfferPolicy` marca anomalía; el instituto alinea el panel |
| Tasas desactualizadas → neto estimado erróneo | Se guarda el neto informado cuando existe y el panel muestra la diferencia |
| MODO/Payway sin documentación pública | 05g bloqueado hasta tener contrato; el diseño no depende de él |
| Doble cobro por reintento con timeout | `X-Idempotency-Key` determinista por `Payment` e intento; reconciliación antes de reintentar |
| Webhook antes de que termine el checkout | `Payment` se crea y comitea antes de llamar al proveedor |
| Cambiar de proveedor por precio | solo configuración; ArchUnit garantiza que el SDK no se filtra |

## Preguntas para Gabriel

| # | Pregunta | Opción recomendada |
|---|---|---|
| P1 | Cursos existentes que hoy ofrecen las dos opciones al alumno: ¿qué modalidad toman? ¿Default para cursos nuevos? | **Recomendado:** los que tienen opción mensual quedan `MONTHLY` hasta que la institución cambie; los nuevos nacen `SINGLE_PAYMENT` (prioridad de D-361) |
| P2 | Pago único = una factura por el total. ¿Un renglón por mes (mismo detalle que hoy) o un renglón único "Curso X"? | **Recomendado:** un renglón por mes dentro de una sola factura: conserva la idempotencia por período, los reportes por mes y D-309 sin cambios |
| P3 | La cuota mostrada "$X": ¿redondeo hacia arriba al peso o a centavos? | **Recomendado:** hacia arriba al peso ($33.822): nunca se promete una cuota menor que la real |
| P4 | Tarjeta propia: ¿procesador directo (Payway) o el formulario de tarjeta de Mercado Pago (Card Payment Brick)? | **Recomendado:** empezar con Card Payment Brick (misma cuenta, misma conciliación, PCI resuelto) y dejar Payway como adaptador siguiente si su costo es menor; si se elige Payway, hace falta su documentación y contrato |
| P5 | Cuotas de tarjeta en cursos **mensuales** o cuotas de carrera: ¿se ofrecen? | **Recomendado:** no; solo 1 cuota (el costo de financiar una cuota mensual no compensa) |
| P6 | Costo financiero: ¿las tasas se cargan con IVA incluido? | **Recomendado:** sí, tasa total final (lo que se descuenta del cobro), para que el neto sea directo |
| P7 | MODO: ¿hay contrato/credenciales? MODO en e-commerce va sobre Payway | **Recomendado:** dejar 05g en espera hasta tener la documentación; MP + tarjeta cubren el lanzamiento |
| P8 | Ruta vieja `/api/mp/webhook`: ¿se mantiene un tiempo? | **Recomendado:** alias por una versión (links viejos, D-256) y se borra en la siguiente |
| P9 | ¿D-226 se levanta con esta fase? | **Recomendado:** D-226 pasa a "cada proveedor apagado por defecto"; se prende desde la configuración cuando el instituto cargue credenciales y tasas (registrar como precisión de D-226) |
| P10 | Pago con descuento de 1 pago por transferencia: ¿aplica el descuento? | **Recomendado:** sí, transferencia cuenta como 1 pago |

## Preguntas resueltas (2026-10-12)
Gabriel aprobó P1 a P10 con la opción recomendada.

**P2 tiene un requisito agregado:** el cobro único de un curso tiene que quedar identificado como dinero que corresponde a los N meses del curso, por curso y por cohorte. Así se pueden imputar a ese curso los costos mensuales, como el pago al docente, y controlar que cada curso sea autosuficiente. El cómo, es decir, el devengamiento, el centro de costos y el impacto contable, está en investigación. Ver "Investigación - Costeo por curso".
