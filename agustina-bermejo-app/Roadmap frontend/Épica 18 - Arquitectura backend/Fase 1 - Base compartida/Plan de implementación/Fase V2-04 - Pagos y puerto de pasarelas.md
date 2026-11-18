---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-04 — Pagos y puerto de pasarelas

Fase del [[Propuesta - Motor de facturación v2]] (§14, §4.4, §6.3, §8.3–8.5, §8.14). Reemplaza el pago que "nace confirmado y nunca cambia" por un `Payment` con máquina de estados e historial, detrás de un puerto `PaymentGateway` con capacidades declaradas. Esta fase construye el puerto, el registro y el adaptador **manual** (efectivo y transferencia con comprobante); Mercado Pago es V2-05.

Obligatorios: [[Arquitectura y patrones - Motor de facturación v2]] y [[Estrategia de pruebas - Motor de facturación v2]]; convenciones de [[Plan de implementación - Base compartida]]. Código citado: `origin/develop` `fcbbfe0`, rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

## Entregas

Propuesta ~450k → ×1,4 ≈ 630k: tres PR. Con las respuestas del 2026-10-07 (vista previa del efectivo, D-207; reparto de la devolución, D-209) sube a ~660k.

| Entrega | Qué es | Migración | Depende de | Estimación base → ×1,4 |
|---|---|---|---|---|
| **V2-04a** Pago, máquina y puerto | `Payment` v2 + `PaymentStatusChange` + `PaymentStatusStateMachine`, `PaymentGateway` + `PaymentGatewayCapabilities` + `PaymentGatewayRegistry`, `ManualPaymentGateway`, `PaymentGatewayCapabilityPolicy`, `Idempotency-Key` (`idempotency_record`), registro de **efectivo** (`RegisterCashPaymentUseCase`), regla ArchUnit 13, fin del puente de cobro de V2-02d para efectivo, vista previa de lo que cubre el efectivo (D-207) | sí | V2-03a | ~230k → ~320k |
| **V2-04b** Transferencia con comprobante | `BankTransferReceipt` con monto, fecha y número de operación; `SubmitBankTransferReceiptUseCase` (pago `PENDING` + `PAYMENT_UNDER_REVIEW` de las facturas elegidas en orden), aprobar con monto verificado, rechazar, revocar aprobación errónea (solo director, D-206); facturas no cubiertas por el monto verificado pierden la protección (D-208); sobrepago y dinero insuficiente a cuenta | sí | V2-04a | ~200k → ~280k |
| **V2-04c** Reversiones y devoluciones | `Chargeback` (registrar y revertir), `Refund` (pedido del alumno → aprobación del director por `AuthorizationRequest` → completado; el director la registra directo, D-216), reparto automático del pago más nuevo al más viejo con cada parte por su medio (D-209), reversión de imputaciones de la más nueva a la más vieja, `PaymentChargedBackEvent` | sí | V2-04b, V2-03b | ~185k → ~260k |

## Depende de

- **V2-03a/b** mergeadas: `CurrentAccountAllocationService.allocateAccountCreditToOldestInvoices` y `reverseNewestAllocationsUntilCreditCovers`; `DirectorAuthorizationHandler`; `PaymentAllocation` v2 sin `payment_id`.
- **V2-01b**: `StudentCurrentAccountService.recordPaymentReceivedCredit(lockedAccount, paymentId, amount, paidOn, concept)`, `recordPaymentReversalDebit`, `recordRefundPaidDebit`; `current_account_entry.payment_id`/`refund_id` sin FK (`V91__billing_v2_invoice_and_current_account.sql:245-247`) y `uk_current_account_entry_payment_credit` (`:280-281`).
- **V2-01a**: `Invoice.markPaymentUnderReview` (`invoice/domain/Invoice.java:249`) y `releasePaymentReview` (`:256`); celdas `PAYMENT_UNDER_REVIEW × DUE_DATE_PASSED` y `OVERDUE × BANK_TRANSFER_RECEIPT_SUBMITTED_ON_TIME` en ✗ (D-153, D-154).
- **V2-02a**: `PaymentReceipt` ya renombrado a `BankTransferReceipt` (`/bank-transfer-receipts`), solo nombre.
- **V2-00c2** (en PR): pipeline y `AuthorizationRequest`, mismo contrato asumido en [[Fase V2-03 - Imputación, notas y baja]] "Depende de".
- **Estado actual reemplazado** (verificado): `billing/entity/PaymentStatus.java` (`PENDING_GATEWAY_CONFIRMATION`, `CONFIRMED`, `REJECTED`), `billing/entity/PaymentMethod.java` (`CASH`, `TRANSFER`, `CARD`, `MERCADO_PAGO`, `CREDIT_BALANCE`), `billing/entity/Payment.java:18-73` (sin estado crudo, sin `paid_on` separado de `registered_at`, sin idempotencia), `billing/entity/PaymentReceipt.java:17-57` (comprobante **sin monto, fecha ni número de operación**, viola P7), `billing/usecase/payment/RegisterPaymentService.java:81-128` (imputa por factura elegida y permite montos parciales; D-136 `violada`), `POST /payments` (`billing/controller/PaymentController.java:25-27`), `/payment-receipts/{id}/approve|reject` (`billing/controller/PaymentReceiptController.java:63-70`), `POST /me/invoices/{id}/payment-receipts` (`billing/controller/MeInvoiceController.java:80`). No existe ningún mecanismo de idempotencia (`git grep -i idempotency` → 0).
- **Mockups primero** (propuesta §14 "Front primero"): la revisión de transferencias y el "Pagar" del alumno se diseñan antes de V2-04 (V2-14/V2-15 los implementan); los contratos de esta fase se ajustan a esos mockups si ya existen.

**Lo que completa:** D-153/D-154 (V2-01 dejó la parte del modelo), D-094 (V2-03 dejó la reversión de imputaciones sin disparador), las FK de `current_account_entry.payment_id`/`refund_id`, la devolución de D-159.

**Queda sin resolver** (y quién lo retoma): adaptador de Mercado Pago, webhook genérico, checkout de varias facturas por el total exacto (D-138 del lado del checkout), consulta de pendientes: **V2-05**. Anulación de recargos por fecha de pago (P17) y recargo de la factura liberada de revisión con fecha original: **V2-09** (esta fase publica `PaymentApprovedEvent` con `paidOn` y `BankTransferReceiptRejectedEvent`). Pago iniciado del pago anual (D-155): **V2-08** (el pago guarda `startedAt`). Paso `PAYMENT_GATEWAY_SYNC`: **V2-11a**. Pantallas: **V2-14/V2-15**. dLocal: **V2-17**.

## Decisiones que implementa

| ID | Qué hace esta fase | Implementación al mergear |
|---|---|---|
| D-082 | Puerto `PaymentGateway`, adaptador manual, estados propios + estado crudo | `parcial (V2-05)` |
| D-136 | Ningún flujo de cobro imputa en parte; el pago acredita la cuenta y la imputación es de facturas completas | `implementada` |
| D-139 | Comprobante verificado por menos: se acredita, la factura sigue impaga | `implementada` |
| D-134 | Sobrepago a favor e imputado a la más vencida | `implementada` |
| D-138 | Lado comprobante: facturas elegidas en orden desde la más vencida; checkout en línea en V2-05 | `parcial (V2-05)` |
| D-153 | Solo la o las facturas elegidas, en orden, quedan en revisión | `implementada` |
| D-154 | Subido hasta el vencimiento inclusive y transferencia con fecha ≤ vencimiento → no vence aunque se apruebe después | `parcial (V2-09)` (el recargo) |
| D-186 | Con deuda vencida se puede subir comprobante; no protege y el recargo corre | `parcial (V2-14)` (aviso en pantalla) |
| D-094 | Contracargo, devolución y revocación revierten imputaciones de la más nueva a la más vieja; el pago no se borra | `implementada` |
| D-159 | Devolución solo a pedido del alumno, aprobada por el director, por el mismo medio de pago; débito `REFUND_PAID` | `implementada` |
| D-169 | El pago guarda y expone `paidOn` y `registeredAt` | `parcial (V2-15)` |
| D-079 | Cuotas y tipo de tarjeta solo de la pasarela; el registro manual no los pide | `implementada` |
| D-081 | Comprobante ↔ pago (`bank_transfer_receipt.payment_id`) | `implementada` (suma cobertura) |
| D-086 | Pagos manuales registrados por el instituto | `implementada` (suma cobertura) |
| D-097, D-098 | Pago en la moneda de la cuenta, `Money` con moneda explícita; capacidad `supportedCurrencies` | `implementada` / D-098 `violada (V2-05)` sin cambio |
| D-144 | Pago aprobado = un crédito `PAYMENT_RECEIVED`; reversión = débito compensatorio | `implementada` |
| D-183, D-184 | Cobro, imputación y reversión síncronos; avisos después del commit | `implementada` |
| D-206 | Revocar una aprobación errónea: solo el director; contracargo: la pasarela (V2-05) o el administrativo a mano | `implementada` (webhook, `parcial (V2-05)`) |
| D-207 | Efectivo: el administrativo no elige facturas; imputación automática a la más vencida; vista previa de lo que cubrirá | `implementada` (pantalla, `parcial (V2-15)`) |
| D-208 | Verificado por menos: las facturas no cubiertas pierden la protección (vencimiento original, recargo); el dinero va a la cuenta | `implementada` (recargo, `parcial (V2-09)`) |
| D-209 | Devolución de saldo de varios pagos: reparto del más nuevo al más viejo, cada parte por su medio | `implementada` |
| D-216 | Devoluciones: el director las registra directo; las del administrativo van a Aprobaciones | `implementada` (pantalla, `parcial (V2-15)`) |
| D-155 | `startedAt` del pago (insumo del plazo del anual) | `parcial (V2-08)` |

---

## Flujos (spec funcional)

### F1. Efectivo en ventanilla (V2-04a; D-086, D-136, D-134)

1. El administrativo registra monto, fecha del cobro (hoy por defecto, nunca futura), número de recibo y `Idempotency-Key` (la pone el front).
2. Pago `APPROVED` directo (`registerApprovedCashPayment`), crédito en la cuenta, imputación de facturas completas, más vencida primero (V2-03). **No se eligen facturas** (D-207).
3. **Antes de confirmar**, `POST /students/{id}/cash-payments/preview` (sin persistir, misma `OldestOverdueFirstAllocationStrategy` de V2-03) devuelve qué facturas va a cubrir completas y cuánto queda sin imputar o a favor; la pantalla (V2-15) lo muestra en el paso de confirmación.

- Dado cuota 80.000,00 vencida, cuando se cobran 80.000,00, entonces `PAID`, un crédito y una imputación.
- Dado marzo vencida y abril pendiente (80.000,00 cada una), cuando se pide la vista previa de 100.000,00, entonces responde "cubre marzo; 20.000,00 sin imputar" y no crea pago ni movimiento; al confirmar, el resultado coincide con la vista previa (D-207).
- Dado cuota 80.000,00, cuando se cobran 30.000,00, entonces crédito sin imputar 30.000,00 y la cuota sigue impaga (D-139).
- Dado la misma `Idempotency-Key` dos veces con los mismos datos, entonces un solo pago y la misma respuesta; con datos distintos, 409 `IDEMPOTENCY_KEY_CONFLICT`.

### F2. Transferencia con comprobante (V2-04b; D-153, D-154, D-186, D-139)

1. El alumno elige facturas (solo en orden, desde la más vencida impaga), sube archivo + monto + fecha de la transferencia + número de operación.
2. Se crea un `Payment` `PENDING` (pasarela `MANUAL`, medio `BANK_TRANSFER`) y su `BankTransferReceipt`. La cuenta no cambia.
3. De las facturas elegidas, pasan a `PAYMENT_UNDER_REVIEW` las `PENDING` cuyo comprobante se subió **hasta su vencimiento inclusive** con fecha de transferencia ≤ vencimiento, y que el monto declarado cubre completas en orden. Las `OVERDUE` no se protegen (D-186: se permite subir, el recargo corre).
4. El administrativo o director **aprueba con el monto y la fecha verificados en el banco** → `APPROVED`, crédito por el monto verificado con `paid_on` = fecha verificada, imputación (V2-03). Las facturas en revisión que el monto verificado **no cubre pierden la protección** (D-208): `releasePaymentReview` las devuelve a `PENDING` si no vencieron o a `OVERDUE` **con su vencimiento original** si vencieron, y el recargo corre (V2-09) como si el comprobante se hubiera rechazado para ellas. El dinero verificado queda acreditado en la cuenta.
5. **Rechaza** con motivo → `REJECTED`, sin movimiento; `releasePaymentReview` de las facturas: `PENDING` si no venció, `OVERDUE` con la fecha original si venció.
6. **Revoca** una aprobación errónea: **solo el director**, con motivo (D-206) → `REJECTED`, débito compensatorio y reversión de imputaciones (F4).

Criterios:
- Flujo 8.14: cuota vence 10/3; comprobante subido el 9/3 por 80.000,00 → `PAYMENT_UNDER_REVIEW`; el 15/3 no vence; aprobado el 18/3 → `PAID` con `effective_date` 9/3; rechazado el 18/3 → `OVERDUE` con vencimiento 10/3.
- Subido el 11/3 con transferencia del 9/3 → la cuota no pasa a revisión y vence el 10/3 (D-154).
- Subido el 10/3 a las 23:59 Buenos Aires con `TZ=UTC` → protege (borde inclusive).
- Con febrero `OVERDUE`, eligiendo solo marzo → 409 `RECEIPT_MUST_COVER_OLDEST_INVOICES_FIRST`; eligiendo febrero y marzo → marzo en revisión, febrero no (D-153).
- Sin monto, sin número o con fecha futura → 400 `BANK_TRANSFER_DETAILS_REQUIRED`; mismo número + fecha + monto que otro pago → 409 `POSSIBLE_DUPLICATE_BANK_TRANSFER`.
- Declarado 80.000,00, verificado 30.000,00 → `APPROVED` por 30.000,00, crédito sin imputar 30.000,00, cuota impaga (D-139).
- Verificado 85.000,00 sobre una cuota de 80.000,00 → `PAID` y +5.000,00 a favor (D-134).
- Comprobante de 160.000,00 subido a tiempo por marzo y abril (las dos en revisión), verificado por 100.000,00 después del vencimiento de abril → marzo `PAID`, abril `OVERDUE` con su vencimiento original, 20.000,00 sin imputar (D-208).
- Un administrativo que intenta revocar una aprobación → 403; el director → `REJECTED` y reversión (D-206).

### F3. Contracargo (V2-04c; D-094)

Lo registra el adaptador de la pasarela (V2-05) o el administrativo a mano (D-206; `RegisterChargebackUseCase`, administrativo o director, con monto, fecha y referencia). `APPROVED → CHARGED_BACK`, fila `Chargeback`, débito `PAYMENT_REVERSED` que compensa el crédito, reversión de imputaciones de la más nueva a la más vieja hasta que el crédito sin imputar vuelva a ser ≥ 0; aviso a administración. Si la pasarela informa que se recuperó: `reverseChargeback` → `APPROVED`, crédito nuevo y reimputación.

- Ejemplo 8.16: pago de 1.100.000,00 que pagó cuota, ND y matrícula → contracargo → débito de 1.100.000,00, se revierten matrícula, ND y cuota (en ese orden), saldo −1.100.000,00.

### F4. Devolución (V2-04c; D-159)

1. El alumno pide devolver su saldo a favor (monto ≤ saldo a favor), **sin elegir pago de origen** (D-209). También lo puede cargar el personal en su nombre (pedido en Secretaría).
2. `NewestPaymentFirstRefundSplitter` reparte el monto **del pago aprobado más nuevo al más viejo** (hasta `amount − refunded` de cada uno) y crea un `Refund` por cada parte, todos bajo **un solo** `AuthorizationRequest` al director. Si lo carga el director, se aprueba directo (D-216).
3. Director aprueba → `APPROVED` (todas las partes juntas). El medio de **cada parte** es **el de su pago de origen** (`RefundSameMethodAsOriginalPolicy`): por pasarela solo si su capacidad lo permite; si no (o si es manual), el personal registra la devolución hecha (transferencia o efectivo) → `COMPLETED`, débito `REFUND_PAID`, `refunded_amount` del pago crece (`REFUNDED` si llega al total).
4. Rechazo del director → `REJECTED`; falla de la pasarela → `FAILED` (sin movimiento).

- Dado saldo a favor 560.000,00 por una baja, cuando el alumno pide 560.000,00 y el director aprueba y administración registra la transferencia, entonces débito de 560.000,00 y saldo 0.
- Dado saldo a favor de 300.000,00 de una transferencia de 200.000,00 (1/3) y un pago de Mercado Pago de 250.000,00 (1/4), cuando se aprueba devolver 300.000,00, entonces dos `Refund`: 250.000,00 por Mercado Pago y 50.000,00 por transferencia (D-209).
- Pedido mayor al saldo a favor → 409 `INSUFFICIENT_ACCOUNT_CREDIT`; completar una parte por otro medio → 409 `REFUND_METHOD_MISMATCH`.

---

## Patrón de diseño usado

- **Adapter (puerto `PaymentGateway`) + Registry/Strategy (`PaymentGatewayRegistry.findGatewayByCode`)** — cada proveedor traduce su API al dominio; el motor solo ve `Payment`. Elegido sobre `if (method == MERCADO_PAGO)` repartidos (hoy `CreateMpPreferenceService`, `ProcessMpWebhookService`, `SdkMercadoPagoPaymentFetcher`) porque una pasarela nueva es un adaptador + alta en el registro (C2, D-082). El manual implementa el puerto con capacidades mínimas (sin checkout ni webhook: `UnsupportedGatewayOperationException` si se llamara, prevenido por `PaymentGatewayCapabilityPolicy`).
- **Value Object de capacidades** — `PaymentGatewayCapabilities` record inmutable: la regla "solo se ofrece lo declarado" la evalúa una Policy, no el adaptador.
- **Aggregate + State con tabla declarativa** — `Payment` con `PaymentStatusStateMachine` sobre `StateTransitionTable` de V2-01 (reutilizada tal cual) e historial `PaymentStatusChange` con el estado crudo del proveedor.
- **Sealed interface tipada** — `PaymentMethodDetails` (`CashPaymentDetails`, `BankTransferPaymentDetails`, `CardPaymentDetails`, `WalletPaymentDetails`) persistida como `jsonb`: cada medio con sus campos, sin columnas nulas.
- **Idempotency Key (patrón de Stripe)** — `IdempotencyRecord` guarda clave + hash del pedido + respuesta; implementado como `PreProcessingHandler` de enriquecimiento genérico del pipeline (`IdempotencyKeyHandler`), así cualquier operación posterior (checkout de V2-05, pago anual de V2-08) lo reutiliza registrándolo.
- **Pipeline + Chain of Responsibility** — reutiliza `BillingOperationPipeline` (V2-00c2) y `DirectorAuthorizationHandler` (V2-03b) para `ISSUE_REFUND`.
- **Specification / Policy** — momentos `PAYMENT_REGISTRATION`, `PAYMENT_REVIEW`, `PAYMENT_REVERSAL`, `REFUND`.
- **Registro de solo agregado** — `Chargeback` y `Refund` son filas nuevas; nunca se edita el monto de un `APPROVED` (Kill Bill, §4.4).

## Diseño técnico

### Paquetes

`billing/payment/{domain,policy,operation,usecase,service,repository,controller,dto,exception}` y `billing/payment/gateway/{PaymentGateway, PaymentGatewayCapabilities, PaymentGatewayRegistry, manual/ManualPaymentGateway, …}`. `V2_BILLING_PACKAGES` suma `billing.payment..`. Se borran `billing/entity/Payment*`, `PaymentReceipt*`, `PaymentAllocation` vieja, `RegisterPaymentService`, `ApprovePaymentReceiptService`, `RejectPaymentReceiptService`, `UploadPaymentReceiptService`, `PaymentReceiptPersister` (lo de Mercado Pago queda en el puente hasta V2-05, adaptado a crear `Payment` v2 `APPROVED` por el adaptador mínimo; ver "Convivencia").

### Enums

- `PaymentStatus`: `PENDING`, `AUTHORIZED`, `APPROVED`, `REJECTED`, `REFUNDED`, `CHARGED_BACK`, `CANCELLED` (D-082).
- `PaymentGatewayCode`: `MANUAL`, `MERCADO_PAGO`, `DLOCAL`.
- `PaymentMethodType`: `CASH`, `BANK_TRANSFER`, `CARD`, `WALLET`.
- `PaymentEvent`: `CASH_PAYMENT_REGISTERED`, `PENDING_ONLINE_PAYMENT_CREATED`, `PENDING_BANK_TRANSFER_CREATED`, `PAYMENT_HOLD_AUTHORIZED`, `PAYMENT_APPROVED`, `PAYMENT_REJECTED`, `PENDING_PAYMENT_CANCELLED`, `PARTIAL_REFUND_REGISTERED`, `FULL_REFUND_REGISTERED`, `CHARGEBACK_REGISTERED`, `CHARGEBACK_REVERSED`, `BANK_TRANSFER_APPROVAL_REVOKED`.
- `RefundStatus`: `REQUESTED`, `APPROVED`, `COMPLETED`, `FAILED`, `REJECTED`.

### Máquina `PaymentStatusStateMachine` (tabla completa en el test exhaustivo)

| Desde | Evento | Hacia |
|---|---|---|
| ∅ | `CASH_PAYMENT_REGISTERED` | APPROVED |
| ∅ | `PENDING_ONLINE_PAYMENT_CREATED`, `PENDING_BANK_TRANSFER_CREATED` | PENDING |
| PENDING | `PAYMENT_HOLD_AUTHORIZED` | AUTHORIZED |
| PENDING, AUTHORIZED | `PAYMENT_APPROVED` | APPROVED |
| PENDING | `PAYMENT_REJECTED` | REJECTED |
| PENDING, AUTHORIZED | `PENDING_PAYMENT_CANCELLED` | CANCELLED |
| APPROVED | `PARTIAL_REFUND_REGISTERED` | APPROVED |
| APPROVED | `FULL_REFUND_REGISTERED` | REFUNDED |
| APPROVED | `CHARGEBACK_REGISTERED` | CHARGED_BACK |
| CHARGED_BACK | `CHARGEBACK_REVERSED` | APPROVED |
| APPROVED | `BANK_TRANSFER_APPROVAL_REVOKED` (solo `MANUAL` + `BANK_TRANSFER`) | REJECTED |

Todo otro par: `IllegalPaymentStatusTransitionException` (409, `ILLEGAL_PAYMENT_STATUS_TRANSITION`). `REJECTED`, `CANCELLED`, `REFUNDED` terminales. Disputa = atributo `disputeOpenedAt/ClosedAt` (N7), no estado.

### `Payment` (tabla `payment`)

| Campo | Regla |
|---|---|
| `studentCurrentAccountId`, `currency` | FK compuesta `(id, student_current_account_id)` para `current_account_entry` |
| `amount` (`NonNegativeMoney`) | > 0; declarado en `PENDING`; fijado al aprobar (`approvedAmount`, el verificado); no cambia desde `APPROVED` |
| `status`, `gateway`, `methodType` | |
| `gatewayPaymentId`, `gatewayRawStatus`, `gatewayRawStatusDetail` | lo que dijo el proveedor (manual: nulo) |
| `paidOn` (`LocalDate`), `registeredAt`, `startedAt` | `paidOn` cuenta para la mora (D-154); `startedAt` = creación (D-155) |
| `methodDetails` (`PaymentMethodDetails`, jsonb) | efectivo: `receiptNumber`; transferencia: `bankName`, `originAccount` (CBU/alias), `operationNumber`, `holderName`, `transferDate` |
| `refundedAmount` | ≤ `amount` |
| `disputeOpenedAt`, `disputeClosedAt` | |
| `registeredBy`, `reviewedBy`, `reviewNote`, `rejectionReason` | |
| `idempotencyKey` | único (nulo permitido para los creados por webhook, V2-05) |
| `statusChanges` (`PaymentStatusChange`, append-only) | evento, desde, hacia, actor, motivo, estado crudo |

```java
static Payment registerApprovedCashPayment(StudentCurrentAccount account, NonNegativeMoney amount, LocalDate paidOn, CashPaymentDetails details, String idempotencyKey, StatusChangeActor actor)
static Payment createPendingBankTransferPayment(StudentCurrentAccount account, NonNegativeMoney declaredAmount, BankTransferPaymentDetails details, String idempotencyKey, StatusChangeActor actor)
void approvePayment(NonNegativeMoney verifiedAmount, LocalDate paidOn, StatusChangeActor reviewer, String reviewNote)
void rejectPayment(String reason, StatusChangeActor reviewer)
void cancelPendingPayment(String reason, StatusChangeActor actor)
void revokeBankTransferApproval(String reason, StatusChangeActor reviewer)
void registerChargeback(Chargeback chargeback, StatusChangeActor actor)
void reverseChargeback(StatusChangeActor actor)
void registerCompletedRefund(Refund refund, StatusChangeActor actor)
List<Object> pullRecordedDomainEvents()
```

`PaymentCheckoutItem` (factura elegida, en orden) nace acá para el comprobante y la usa V2-05 para el checkout en línea: `payment_id`, `invoice_id`, `position`, `outstanding_at_selection`.

### `BankTransferReceipt`

Agrega a la tabla renombrada en V2-02a: `payment_id` obligatorio (D-081), `declared_amount`, `transfer_date`, `operation_number`, `uploaded_at`, `file_path`; quita `invoice_id` (las facturas están en `PaymentCheckoutItem`) y el estado propio (lo dice el `Payment`).

### `Chargeback` y `Refund`

- `Chargeback`: `payment_id`, `amount`, `chargedBackOn`, `gatewayReference`, `reversedOn` (nulo hasta `reverseChargeback`), `registeredBy`.
- `Refund`: una fila por parte del reparto (D-209), `refund_request_id` (agrupa las partes de un pedido), `payment_id` de origen, `student_current_account_id`, `amount`, `status`, `methodType` (= del pago), `requestedBy` (alumno), `authorizationRequestId`, `completedOn`, `completionReference`, `failureReason`. Tabla de transiciones propia (`REQUESTED → APPROVED → COMPLETED | FAILED`, `REQUESTED → REJECTED`).

### Puerto

```java
public interface PaymentGateway {
    PaymentGatewayCode gatewayCode();
    PaymentGatewayCapabilities describeCapabilities();
    OnlineCheckoutSession createOnlineCheckout(OnlineCheckoutRequest request);
    GatewayNotification parseAndVerifyWebhookNotification(WebhookHttpRequest request);
    GatewayPaymentSnapshot fetchPaymentFromGateway(String gatewayPaymentId);
    GatewayRefundResult requestRefundToGateway(String gatewayPaymentId, NonNegativeMoney amount);
}

public record PaymentGatewayCapabilities(boolean supportsOnlineCheckout, boolean supportsFullRefund, boolean supportsPartialRefund,
        boolean notifiesChargebacks, boolean supportsCardInstallments, Set<Currency> supportedCurrencies,
        boolean supportsAutomaticDebit, boolean supportsMultiItemCheckout, boolean supportsAuthorizationHold) {}
```

`ManualPaymentGateway`: `MANUAL`, todas las capacidades en `false` salvo `supportedCurrencies = {ARS, USD}` (D-097); los cuatro métodos de proveedor lanzan `UnsupportedGatewayOperationException` (500: inalcanzable si la Policy corre). `PaymentGatewayRegistry` recibe `List<PaymentGateway>` de Spring y falla al arrancar si dos declaran el mismo código. `PaymentGatewayConfig` existente (`billing/entity/PaymentGatewayConfig.java:13-40`, alias/CBU/QR y `mpEnabled`) se conserva como datos de cobro mostrados al alumno; el registro consulta `mpEnabled` para saber si `MERCADO_PAGO` está activo (V2-05).

### Operaciones (pipeline)

| Operación | Momento | Pre | Procesamiento | Eventos |
|---|---|---|---|---|
| `REGISTER_PAYMENT` (efectivo) | `PAYMENT_REGISTRATION` | `IdempotencyKeyHandler` | `Payment` APPROVED + `recordPaymentReceivedCredit` + imputación | `PaymentApprovedEvent(paymentId, accountId, paidOn, amount)` |
| `SUBMIT_BANK_TRANSFER_RECEIPT` | `PAYMENT_REGISTRATION` | `IdempotencyKeyHandler` | `Payment` PENDING + comprobante + ítems + `markPaymentUnderReview` | `BankTransferReceiptSubmittedEvent` (aviso a administración) |
| `APPROVE_BANK_TRANSFER_PAYMENT` | `PAYMENT_REVIEW` | — | aprobar + crédito + imputación + liberar las no cubiertas | `PaymentApprovedEvent` |
| `REJECT_BANK_TRANSFER_PAYMENT` | `PAYMENT_REVIEW` | — | rechazar + `releasePaymentReview` | `BankTransferReceiptRejectedEvent` (aviso; insumo de V2-09) |
| `REVOKE_BANK_TRANSFER_APPROVAL`, `REVERSE_PAYMENT` (contracargo) | `PAYMENT_REVERSAL` | — | transición + `recordPaymentReversalDebit` precedido de `reverseNewestAllocationsUntilCreditCovers` | `PaymentChargedBackEvent` / `BankTransferApprovalRevokedEvent` |
| `REVERSE_CHARGEBACK` | `PAYMENT_REVERSAL` | — | `APPROVED` + crédito nuevo + imputación | `ChargebackReversedEvent` |
| `ISSUE_REFUND` | `REFUND` | `DirectorAuthorizationHandler` | `Refund` APPROVED (si pasarela con capacidad: `requestRefundToGateway`) | `RefundApprovedEvent` |
| `COMPLETE_REFUND` | `REFUND` | — | `COMPLETED` + `recordRefundPaidDebit` + `refundedAmount` del pago | `RefundCompletedEvent` |

Orden de la reversión: primero se revierten imputaciones hasta que `unallocated ≥ monto`, después el débito compensatorio (V2-01b exige crédito suficiente, `InsufficientAccountCreditException`).

### Policies

| Policy | Momento | Regla | Violación | D |
|---|---|---|---|---|
| `PaymentGatewayCapabilityPolicy` | registro, devolución | la pasarela declara lo usado (moneda, devolución, checkout múltiple) | `PAYMENT_GATEWAY_CAPABILITY_NOT_SUPPORTED` | D-082, D-097 |
| `BankTransferReceiptDetailsRequiredPolicy` | registro | monto > 0, fecha ≤ hoy, número no vacío, archivo | `BANK_TRANSFER_DETAILS_REQUIRED` | P7 |
| `DuplicateBankTransferPolicy` | registro | sin otro pago no rechazado con mismo número + fecha + monto | `POSSIBLE_DUPLICATE_BANK_TRANSFER` | — |
| `ReceiptCoversOldestInvoicesFirstPolicy` | registro | facturas elegidas = prefijo de la lista ordenada más vencida primero | `RECEIPT_MUST_COVER_OLDEST_INVOICES_FIRST` | D-153 |
| `ReceiptUploadedByDueDatePolicy` | registro (decide) | subido ≤ `dueDate` (fecha local) y `transferDate ≤ dueDate` | — | D-154, D-186 |
| `SelectedInvoicesBelongToAccountPolicy` | registro | facturas emitidas impagas de la cuenta | `PAYMENT_ALLOCATION_ACCOUNT_MISMATCH` | D-097 |
| `CashPaymentDateNotInFuturePolicy` / `VerifiedPaymentDatePolicy` | registro, revisión | `paidOn ≤ hoy` | `PAYMENT_DATE_IN_FUTURE` | D-169 |
| `PaymentReviewerRolePolicy` | revisión, contracargo manual | administrativo o director | 403 | D-110 |
| `PaymentApprovalRevocationByDirectorPolicy` | revocación | solo director | 403 | D-206 |
| `PaymentRejectionReasonRequiredPolicy` | revisión, reversión | motivo no vacío | `PAYMENT_REJECTION_REASON_REQUIRED` | — |
| `RefundNotGreaterThanAvailablePolicy` | devolución | ≤ saldo a favor y ≤ `amount − refunded` del pago | `INSUFFICIENT_ACCOUNT_CREDIT`, `REFUND_EXCEEDS_AVAILABLE_AMOUNT` | D-159 |
| `RefundSameMethodAsOriginalPolicy` | devolución | medio de cada parte = el de su pago de origen | `REFUND_METHOD_MISMATCH` | D-159, D-209 |
| `RefundRequestedByStudentPolicy` | devolución | lo pide el alumno dueño de la cuenta, o el personal en su nombre | 403 | D-159, D-216 |

### Endpoints

| Método y ruta | Rol | Notas |
|---|---|---|
| `POST /students/{id}/cash-payments` (`Idempotency-Key`) | ADMINISTRATIVO, DIRECTOR | reemplaza `POST /payments` |
| `POST /students/{id}/cash-payments/preview` `{ amount }` | ADMINISTRATIVO, DIRECTOR | 200 con facturas que cubre y resto; no persiste (D-207) |
| `POST /me/bank-transfer-receipts` (multipart: archivo + `invoiceIds[]`, `declaredAmount`, `transferDate`, `operationNumber`, `Idempotency-Key`) | ALUMNO | reemplaza `POST /me/invoices/{id}/payment-receipts` |
| `POST /students/{id}/bank-transfer-receipts` | ADMINISTRATIVO | carga en nombre del alumno (mismas reglas) |
| `GET /bank-transfer-receipts?status=PENDING` | ADMINISTRATIVO, DIRECTOR | bandeja |
| `POST /payments/{id}/approval` `{ verifiedAmount, transferDate, reviewNote }` | ADMINISTRATIVO, DIRECTOR | |
| `POST /payments/{id}/rejection` `{ reason }` | ADMINISTRATIVO, DIRECTOR | |
| `POST /payments/{id}/approval-revocation` `{ reason }` | DIRECTOR | D-206 |
| `POST /payments/{id}/chargebacks` / `POST /chargebacks/{id}/reversal` | ADMINISTRATIVO, DIRECTOR | manual; V2-05 lo hace por webhook |
| `POST /me/refund-requests` `{ amount }` | ALUMNO | 202 con `authorizationRequestId` y las partes del reparto (D-209) |
| `POST /students/{id}/refund-requests` `{ amount }` | ADMINISTRATIVO (202), DIRECTOR (201, directo) | pedido cargado en nombre del alumno (D-216) |
| `POST /refunds/{id}/completion` `{ completedOn, reference }` / `.../failure` | ADMINISTRATIVO, DIRECTOR | |
| `GET /students/{id}/payments`, `GET /me/payments` | | `PaymentResponse` con `paidOn` y `registeredAt` (D-169), estado traducido en el front |

`Idempotency-Key`: cabecera obligatoria en los `POST` de cobro y de comprobante; misma clave + mismo hash → la respuesta guardada (200); misma clave + otro hash → 409; retención 7 días (`IdempotencyRecordCleanupJob` con ShedLock).

### Convivencia hasta V2-05

`ProcessMpWebhookService`/`CreateMpPreferenceService` (`billing/usecase/paymentgateway/`) siguen con el puente de V2-02d pero pasan a crear un `Payment` v2 (`MERCADO_PAGO`, `APPROVED`, estado crudo guardado) y a acreditar la cuenta + imputar por las operaciones de esta fase; el adaptador completo es V2-05. Ningún flujo vuelve a imputar por factura elegida.

### Observabilidad

`info` en cada transición de pago (`pago, cuenta, evento, desde, hacia, monto, paidOn, actor`), `warn` en rechazos, revocaciones, contracargos y en `POSSIBLE_DUPLICATE_BANK_TRANSFER`; métricas `billing.payments{gateway,method,status}`, `billing.bank_transfer_receipts.pending` (gauge, antigüedad máxima), `billing.chargebacks`, `billing.refunds{status}`, `billing.idempotency.replays`. Soporte ve el historial del pago (`payment_status_change` con estado crudo) y el extracto.

## Migración

Siguiente número libre al abrir cada PR. Base de facturación vacía (P20): sin migración de datos.

V2-04a: `drop table payment` vieja (después de mover/borrar `legacy_payment_allocation` y las FK de `payment_receipt`/`bank_transfer_receipt`), `create table payment (...)` con `CHECK amount > 0`, `CHECK refunded_amount <= amount`, `unique (idempotency_key)`, `unique (gateway, gateway_payment_id) where gateway_payment_id is not null`, `unique (id, student_current_account_id)`; `payment_status_change` append-only (trigger de V91); `idempotency_record (key varchar(100) primary key, operation_type, request_hash, response_status, response_body jsonb, created_at)`; `payment_checkout_item`; `alter table current_account_entry add constraint fk_current_account_entry_payment foreign key (payment_id, student_current_account_id) references payment (id, student_current_account_id)`.

V2-04b: `bank_transfer_receipt` gana `payment_id not null`, `declared_amount check > 0`, `transfer_date`, `operation_number`; pierde `invoice_id` y `status`; índice `ix_payment_bank_transfer_duplicate` sobre `(method_details->>'operationNumber', method_details->>'transferDate', amount)`.

V2-04c: `chargeback`, `refund` (con FK a `authorization_request`), FK `current_account_entry.refund_id → refund`; `unique (payment_id) where reversed_on is null` en `chargeback`.

## Tests

Categorías: **Máquinas de estado** (pago y devolución, exhaustivas), **Duplicados** (Idempotency-Key, comprobante duplicado, aprobación doble concurrente), **Cuenta corriente** (sobrepago, insuficiente, reversión), **Vencidas** (protección del comprobante), **Tiempo** y **Casos borde** (vencimiento inclusive, `TZ=UTC`, USD y ARS).

| # | Clase#caso | Tipo | Esperado | Tags |
|---|---|---|---|---|
| T-01 | `PaymentStatusTransitionTest` exhaustivo (7 estados + ∅ × 12 eventos) con tabla literal; cada válido escribe historial con estado crudo | unitario | — | D-082, D-094 |
| T-02 | `RefundStatusTransitionTest` exhaustivo | unitario | — | D-159 |
| T-03 | `PaymentMethodDetailsJsonTest` (ida y vuelta de cada variante) y `PaymentGatewayCapabilitiesTest` | unitario | — | D-082 |
| T-04 | `PaymentGatewayRegistryTest`: código duplicado falla al arrancar; código inexistente → `PAYMENT_GATEWAY_NOT_FOUND` | unitario | — | D-082 |
| T-05 | `PaymentGatewayCapabilityPolicyTest`: devolución por pasarela sin capacidad, moneda no soportada | unitario | — | D-082, D-097 |
| T-06 | `CashPaymentIT` (F1 los tres criterios) | integración | — | D-086, D-136, D-139 |
| T-07 | `IdempotencyKeyConcurrencyIT`: 2 hilos misma clave → un pago, misma respuesta; clave con otro cuerpo → 409; nunca 500 | concurrencia real | — | D-136 |
| T-08 | `BankTransferReceiptOnTimeIT` flujo 8.14 completo con `MutableClock` (aprobado y rechazado) | integración temporal | — | D-153, D-154 |
| T-09 | `#uploadedAfterDueDateDoesNotProtect` y `#overdueInvoiceCanReceiveAReceiptButStaysOverdue` | integración | — | D-154, D-186 |
| T-10 | `#dueDateIsInclusiveInBuenosAiresTime` (`-Duser.timezone=UTC`, 23:59 del 10/3 local) | integración | — | D-154 |
| T-11 | `#mustChooseOldestFirst` | integración | — | D-153 |
| T-12 | `#detailsRequired`, `#futureTransferDateRejected`, `#duplicateTransferRejected` (y con la Policy desactivada, el índice) | integración | — | — |
| T-13 | `#verifiedLessThanDeclaredLeavesCredit`, `#verifiedMoreGoesInFavor`, `#uncoveredInvoicesLoseProtectionAndKeepTheirOriginalDueDate` | integración temporal | caso de D-208 | D-139, D-134, D-208 |
| T-14 | `BankTransferReviewConcurrencyIT#approveAndRejectAtTheSameTime` (2 hilos) → uno gana, el otro 409 | concurrencia real | — | D-082 |
| T-15 | `RevokeBankTransferApprovalIT`: débito compensatorio, imputaciones revertidas, factura `OVERDUE` si venció; administrativo → 403 | integración | caso de D-206 | D-094, D-206 |
| T-16 | `ChargebackIT` (ejemplo 8.16: revierte matrícula, ND, cuota en ese orden; saldo −1.100.000,00) y `#chargebackReversedReallocates` | integración | caso de D-144 | D-094, D-144 |
| T-17 | `RefundFlowIT` (F4 completo con `AuthorizationRequest`; rechazo; falla; método distinto 409; mayor al saldo 409; cargado por el director → directo) | integración | — | D-159, D-216 |
| T-17b | `NewestPaymentFirstRefundSplitterTest` (tabla: un pago, dos pagos, pago ya devuelto en parte, monto exacto) + `#refundFromTwoPaymentsGoesNewestFirstEachByItsMethod` | unitario + integración | caso de D-209 | D-209 |
| T-21 | `CashPaymentPreviewIT`: la vista previa no persiste y coincide con el resultado real | integración | caso de D-207 | D-207 |
| T-18 | `PaymentOperationProperties` (jqwik: secuencias de efectivo, comprobante, aprobación, rechazo, revocación, contracargo, devolución) con I-01..I-04, I-09, I-10 después de cada paso | propiedad | I-10 activado | D-144, D-153 |
| T-19 | ArchUnit regla 13 `gatewaySpecificCodeStaysInItsAdapter` + fixture | unitario | — | D-082 |
| T-20 | Karate `payments.feature` y `bank-transfer-receipts.feature` (roles, 403, flujo feliz) | E2E API | — | D-086, D-153 |

Escenarios temporales del PR: (1) comprobante el día del vencimiento, rechazo una semana después (vence con la fecha original); (2) aprobación con fecha verificada del mes anterior a fin de mes 31→30; (3) contracargo dos meses después de un pago que cubrió tres documentos; (4) devolución de saldo de una baja en otro año lectivo; (5) alumno con cuentas ARS y USD paga en USD (solo imputa su cuenta USD). Invariantes después de cada paso: I-01..I-10, I-12, I-13, I-17, I-19.

## Verificación

- `./mvnw clean verify` (y `TZ=UTC`), PIT ≥ 90 % en `billing.payment.domain`, `billing.payment.policy`, `billing.payment.gateway` (sin I/O).
- `git grep -n "PaymentStatus.CONFIRMED\|PENDING_GATEWAY_CONFIRMATION\|CREDIT_BALANCE\|registerPayment(" -- backend/src/main frontend/src` → 0.
- Registro de decisiones actualizado; catálogo regenerado (momentos, operaciones, máquina del pago).
- QA endpoint por endpoint: cada endpoint de la tabla con caso feliz, cada violación, roles.
- Demo: subir comprobante como alumno antes del vencimiento, avanzar el reloj, aprobar como administrativo; repetir con rechazo.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Mercado Pago queda en un puente hasta V2-05 y D-190 impide promover a `master` | coherente con D-190; el puente ya crea `Payment` v2 |
| Fecha "subido hasta el vencimiento" depende de la zona horaria | `uploaded_at` con `ApplicationTime.now()` en `America/Argentina/Buenos_Aires`; T-10 |
| Contracargo mayor que el crédito disponible tras revertir todo (por una devolución previa) | `reverseNewestAllocationsUntilCreditCovers` revierte todo y, si igual no alcanza, el débito deja saldo negativo pero `unallocated` en 0: se registra el débito por el monto completo y el faltante queda como deuda en el saldo (alerta `warn`). Verificar con V2-01b que el agregado lo admite; si no, ajuste mínimo del agregado en V2-04c |
| Front de pagos actual se rompe | el front de comprobante y registro de efectivo se adapta en el mismo PR, sin rediseño (V2-14/V2-15) |

## Preguntas para Gabriel

**Todas respondidas por Gabriel el 2026-10-07** (registro D-206 a D-209; bitácora B-211 a B-214). Se conserva el texto de cada pregunta.

- **P1 — Respondida → D-206:** (a). Pregunta original: **Quién revierte (Deuda §41, abierta en el registro).** (a) Revocar una aprobación de transferencia errónea: solo el director; el contracargo: lo registra la pasarela (V2-05) o el administrativo a mano; (b) administrativo y director para todo. **Recomiendo (a)**: revocar baja lo que el propio personal aprobó y reabre deuda, conviene que lo decida quien aprueba las NC. Pendiente aparte: el tratamiento fiscal del contracargo con el contador (no bloquea).
- **P2 — Respondida → D-207:** (a), con la pantalla mostrando qué cubrirá antes de confirmar. Pregunta original: **Efectivo: ¿el administrativo elige facturas?** (a) No: registra el monto y la imputación es automática a la más vencida (coherente con D-089/D-128); (b) elige facturas como hoy, pero solo en orden desde la más vencida (como D-153). **Recomiendo (a)**, con la pantalla mostrando qué facturas va a cubrir antes de confirmar.
- **P3 — Respondida → D-208:** (a); el dinero va a la cuenta. Pregunta original: **Comprobante verificado por menos de lo declarado.** Las facturas que quedaron en revisión y el monto verificado no cubre: (a) se liberan como si el comprobante se hubiera rechazado para ellas (vencen con la fecha original y corre el recargo); (b) siguen protegidas hasta que el alumno complete. **Recomiendo (a)**: la protección de D-154 es para un pago a tiempo que las cubre; (b) permitiría frenar la mora con un comprobante por un peso.
- **P4 — Respondida → D-209:** (b), cada parte por su medio. Pregunta original: **Pedido de devolución sin pago de origen** (saldo a favor que viene de una NC de baja sobre un pago anual con dos pagos, o de varios pagos). (a) El alumno elige el pago de origen y el monto se limita a lo disponible de ese pago; (b) se reparte automáticamente del pago más nuevo al más viejo. **Recomiendo (b)**, con el mismo medio de cada pago (D-159).

---

## Definition of Ready (9-oct-2026)

Revisión de la spec contra `origin/develop` `5c9ea40d`, la rama de V2-03a en curso (`refactor/fase-v2-03a-allocation` `fe04090d`, worktree `fase-v2-03a`) y los registros de decisiones (repo y Obsidian, hasta D-234). Rutas relativas a `backend/src/main/java/com/red_escuela/backend/`; "dev" = `origin/develop`, "03a" = rama de V2-03a. Preguntas de negocio abiertas: `scratchpad/orquestacion/DOR-V2-04.md` (19 preguntas + contradicciones). Las filas marcadas **(Qn)** quedaban bloqueadas hasta la respuesta de Gabriel. **Respondidas el 9-oct**: ver "Respuestas de Gabriel (9-oct)" abajo; ya no quedan filas bloqueadas.

**Qué cambia por D-226 (pasarela desactivada).** La spec asume que Mercado Pago sigue activo en "Convivencia hasta V2-05". Con V2-05 y V2-17 pausadas: (1) el registro de pasarelas tiene que devolver `PAYMENT_GATEWAY_UNAVAILABLE` (código ya implementado en `billing/usecase/paymentgateway/CreateMpPreferenceService.java:77-83`, dev) para `MERCADO_PAGO` y `DLOCAL` mientras no haya adaptador habilitado, y `PaymentGatewayCapabilityPolicy` es el único lugar que lo decide; (2) el webhook de MP hoy procesa aunque `mpEnabled=false` (`ProcessMpWebhookService.java:49-86`, dev; sin chequeo): un pago que entra igual se acredita y se avisa a administración (D-256); (3) no conviene adaptar el puente de MP a `Payment` v2 "para que dure hasta V2-05": lo mínimo es que un pago de MP registrado por el puente sea un `Payment` v2 `APPROVED` (para no romper la FK de `current_account_entry.payment_id`) o que el puente se apague (resuelto: queda como `Payment` v2 `APPROVED`, D-256); (4) las devoluciones de una parte cuyo pago de origen fue por MP no se pueden pedir a la pasarela (se devuelven por transferencia con motivo, D-257); (5) "Queda sin resolver… V2-05" (checkout de varias facturas, webhook genérico, D-138 lado checkout, consulta de pendientes) pasa a "sin fecha"; (6) D-082 queda `parcial` sin fase que lo cierre; (7) los cursos online (D-085, solo medios digitales) quedan sin medio de pago (se pagan por transferencia, D-254); (8) D-190 bloquea promover a `master` "hasta que V2-05 cierre el ciclo" (Q2).

### Respuestas de Gabriel (9-oct)

Gabriel respondió las 19 preguntas y las 11 contradicciones de `DOR-V2-04.md` el 9-oct-2026 (consolidado `DECISIONES-DOR-2026-10-09.md`). Quedaron en el [[Registro de decisiones de facturación]] como D-242, D-244 y D-254 a D-271 (bitácora B-242 a B-252). Ninguna fila queda bloqueada: las marcas **(Qn)** de la tabla se reemplazaron por la decisión que las resuelve.

| Pregunta | Opción elegida | Decisión |
|---|---|---|
| Q1 — Cursos online sin pasarela | (a), pero la nota de la contradicción 3 manda: **solo medios digitales, hoy transferencia**; el efectivo no paga facturas de cursos online | D-254 (qué hace el efectivo con esas facturas, a confirmar) |
| Q2 — ¿Cuándo se promueve a `master`? | (a) Con V2-04 (cobro manual) y V2-09 (mora) mergeadas | D-255 (reemplaza esa parte de D-190) |
| Q3 — Pago de Mercado Pago con link viejo | (a) Se acredita y se avisa a administración | D-256 |
| Q4 — Devolver una parte pagada por Mercado Pago | (a) Por transferencia, con motivo "pasarela no disponible" | D-257 |
| Q5 — Curso pagado con comprobante | (a) Se mantiene pagar al pedir; verificado por menos no inscribe hasta quedar pagada. Rechazado: **la factura se anula y la solicitud se cancela** (nota de la contradicción 9) | D-258, D-242 |
| Q6 — ¿Facturas elegidas o la más vencida? | (a) con nota: el alumno solo selecciona en orden desde la más vencida; al aprobar se paga la más vencida | D-153 y D-235 (confirmadas, sin D nueva) |
| Q7 — Fecha verificada contra declarada | (a) Manda la verificada | D-259 |
| Q8 — Dos comprobantes pendientes | (a) Sí, salteando las facturas en revisión; una factura no puede estar en dos | D-260 |
| Q9 — Efectivo o saldo a favor con factura en revisión | **(b)** Se saltean las facturas en revisión (no la recomendada) | D-261 |
| Q10 — Revertir un pago ya devuelto | **(b)** Se rechaza; el contracargo siempre por el total (no la recomendada) | D-262 |
| Q11 — Revertir el pago que generó una inscripción | (a) La inscripción queda | D-263 |
| Q12 — Qué se puede devolver | **(c)** El crédito sin aplicar, solo si no hay deuda vencida (no la recomendada) | D-264 |
| Q13 — Saldo reservado durante el pedido | (a) Sí | D-265 |
| Q14 — Fecha del efectivo hacia atrás | (a) Administrativo hasta 5 días; más, el director con motivo | D-266 |
| Q15 — Datos bancarios | **(b)** CBU o alias y titular obligatorios en el comprobante; la devolución va siempre a esa cuenta (no la recomendada) | D-267 |
| Q16 — Plazo de revisión | (a) Sin plazo, alerta al director a los 3 días hábiles | D-268 |
| Q17 — Comprobante repetido | **(b)** Se bloquea siempre (no la recomendada) | D-269 |
| Q18 — Contracargo sin tratamiento fiscal | (a) con nota: solo movimientos de la cuenta corriente, sin documento fiscal; todo hecho económico queda en la cuenta | D-244 |
| Q19 — Roles de cobro y revisión | (a) Director y administrativo pueden todo, auditado | D-270 |
| Contradicción 1 (pasarela apagada) | De acuerdo, con nota: el pago del alumno es **una sola pantalla con stepper** que cambia según el método | D-271 (V2-14, pasa por ux-advisor) |
| Contradicciones 2–4, 6–8, 10 | De acuerdo con resolverlas con sus preguntas | D-255, D-254, D-257, D-262, D-264, D-269, D-270 |
| Contradicción 5 (estados del pago revertido) | De acuerdo: anotado en D-094 que el estado lo fijan D-082 y D-206; lo fiscal, D-244 | D-094 (nota) |
| Contradicción 9 (curso pagado al pedir) | De acuerdo, con nota: rechazado = factura anulada y solicitud cancelada; el alumno la hace de nuevo | D-242 |
| Contradicción 11 (registro del repo) | Interna, la corrige el orquestador | — |

**Otras decisiones del 9-oct que tocan esta fase.** **D-243:** para la mora cuenta la **fecha de subida del comprobante** (no existe pedido de pago sin comprobante); V2-04b1 la guarda en el pago y V2-09c la usa para anular los recargos posteriores. **D-242:** al rechazar el comprobante de un curso pedido, la factura se anula (libera el cargo; ver B-34 de V2-03) y la solicitud se cancela.

**Qué cambia en "Qué cambia por D-226".** (2)/(3) el pago que entra igual por Mercado Pago se acredita y avisa (D-256): el puente queda vivo como `Payment` v2 `APPROVED`; (4) devolución por transferencia con motivo (D-257); (7) los cursos online se pagan por transferencia (D-254); (8) se promueve a `master` con V2-04 y V2-09 (D-255).

**Filas de la tabla de tests que cambian o se agregan.**

| Fila | Qué pasa | Por |
|---|---|---|
| **a12** | Resuelta: límite de 5 días para el administrativo; más atrás, director con motivo | D-266 |
| **a22** | Resuelta: el efectivo no paga la factura del curso online | D-254 |
| **a26** | Nueva: pago de Mercado Pago que entra con la pasarela apagada | D-256 |
| **b10** | Resuelta: el segundo comprobante saltea las facturas en revisión; una factura no puede estar en dos | D-260 |
| **b11** | Cambia: suma CBU o alias y titular como obligatorios | D-267 |
| **b12** | Resuelta: se bloquea siempre (también de otro alumno) | D-269 |
| **b17** | Resuelta: manda la fecha verificada | D-259 |
| **b18** | Resuelta: paga la más vencida | D-235, D-089 |
| **b19** | Resuelta: el efectivo saltea la factura en revisión | D-261 |
| **b22** | Resuelta: director y administrativo cargan y aprueban, incluso lo propio | D-270 |
| **b26** | Resuelta: verificado por menos no inscribe; rechazado anula la factura y cancela la solicitud | D-258, D-242 |
| **b29** | Resuelta: alerta al director a los 3 días hábiles, la factura sigue protegida | D-268 |
| **b31** | Nueva: la fecha de subida queda como fecha del pago para la mora | D-243 |
| **c06** | Resuelta: se rechaza; el agregado no necesita admitir saldo negativo | D-262 |
| **c07** | Resuelta: la inscripción queda | D-263 |
| **c11** | Resuelta: devolvible = crédito sin aplicar si no hay deuda vencida | D-264 |
| **c15** | Resuelta: el saldo pedido queda reservado | D-265 |
| **c16** | Resuelta: por transferencia con motivo "pasarela no disponible" | D-257 |
| **c22, c23** | Nuevas: la devolución va a la cuenta del comprobante; el contracargo parcial se rechaza y no genera documento fiscal | D-267, D-262, D-244 |

**Efecto en la partición.** P5 se simplifica (no hace falta el saldo deudor por reversión: riesgo R2 desaparece) y P4 suma la alerta de revisión y el salteo de facturas en revisión en la imputación. No se re-estimó. Ningún paquete espera respuestas.

**Duda abierta (no inventada).** D-267 dice que la devolución va siempre a la cuenta del comprobante, pero una parte pagada por Mercado Pago (D-257) no tiene comprobante: falta definir a qué cuenta se transfiere.

### 1. Tabla de tests (Dado / Cuando / Entonces)

Herramientas según `docs/context/testing.md` (Paso 1 + Paso 2): todo lo que mueve plata lleva `BillingInvariantChecker` (I-01..I-10, I-12, I-13, I-17, I-19) construido antes, `@Tag("D-xxx")` y revisión independiente; lo que depende de fechas, `MutableClock` con avance de tiempo y bordes; lo que puede correr dos veces, hilos reales contra Postgres + idempotencia; lo asíncrono, Awaitility por el propio id de evento; los roles, matriz rol × endpoint; el dominio puro, PIT ≥ 90 % con su fila en `docs/testing/local-test-log.md`.

#### V2-04a — Pago, máquina, puerto, idempotencia y efectivo

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| a01 | D-082 | la máquina del pago (∅ + 7 estados × 12 eventos) | se aplica cada par | los pares de la tabla de la spec cambian el estado y escriben `PaymentStatusChange` con estado crudo; todo otro par → `ILLEGAL_PAYMENT_STATUS_TRANSITION`; `REJECTED`, `CANCELLED`, `REFUNDED` no aceptan ningún evento | JUnit parametrizado exhaustivo con tabla literal + PIT |
| a02 | D-082, D-206 | un pago `APPROVED` `MANUAL`+`CASH` y otro `MERCADO_PAGO` | se aplica `BANK_TRANSFER_APPROVAL_REVOKED` | 409 en los dos (solo `MANUAL`+`BANK_TRANSFER`) | JUnit |
| a03 | D-082, D-097 | `ManualPaymentGateway` (`{ARS, USD}`, todo lo demás `false`) | la Policy evalúa devolución por pasarela, checkout múltiple y moneda CLP | `PAYMENT_GATEWAY_CAPABILITY_NOT_SUPPORTED` en cada caso; ARS y USD pasan | JUnit + PIT |
| a04 | D-082 | dos beans `PaymentGateway` con el mismo código | arranca el contexto | falla al arrancar; un código inexistente → `PAYMENT_GATEWAY_NOT_FOUND` | JUnit |
| a05 | D-226 | `MERCADO_PAGO` sin adaptador habilitado (`mpEnabled=false`) | se pide un checkout en línea o se resuelve esa pasarela para un cobro nuevo | 409 `PAYMENT_GATEWAY_UNAVAILABLE` (mismo código que hoy), sin `Payment` creado | JUnit + MockMvc |
| a06 | D-082 | una clase fuera de `billing.payment.gateway.<proveedor>` que usa el SDK de MP (fixture) | corre la regla 13 | la regla falla con el fixture y pasa con el código real | ArchUnit |
| a07 | D-079, D-082 | cada variante de `PaymentMethodDetails` | se guarda y se lee de `jsonb` | ida y vuelta idéntica; el efectivo no tiene cuotas ni tipo de tarjeta | JUnit + Testcontainers |
| a08 | D-086, D-136, D-144 | cuota 80.000,00 vencida | el administrativo cobra 80.000,00 en efectivo | `APPROVED`, un crédito `PAYMENT_RECEIVED`, una imputación, cuota `PAID`; invariantes en verde | Testcontainers + invariantes |
| a09 | D-139 | cuota 80.000,00 | se cobran 30.000,00 | 30.000,00 sin imputar, cuota impaga, ninguna imputación | Testcontainers + invariantes |
| a10 | D-207, D-089, D-134 | marzo vencida y abril pendiente, 80.000,00 c/u | se cobran 100.000,00 sin elegir facturas | marzo `PAID`, abril pendiente, 20.000,00 sin imputar; el contrato no acepta `invoiceIds` | Testcontainers |
| a11 | D-207 | el mismo caso | `POST …/cash-payments/preview` y después el cobro real | la vista previa dice "cubre marzo; 20.000,00 sin imputar", no agrega filas a `payment`, `current_account_entry` ni `payment_allocation`; el cobro real da exactamente lo mismo | Testcontainers |
| a12 | D-169, D-266 | hoy 15/3 (`MutableClock`) | efectivo con `paidOn` 16/3; después con 14/3 | 400 `PAYMENT_DATE_IN_FUTURE`; con 14/3, `paidOn` 14/3 y `registeredAt` 15/3 en `PaymentResponse` ; el administrativo con fecha de 5 días atrás pasa y con 6 da 400; el director con 6 días y motivo pasa, sin motivo 400 (D-266) | MutableClock + MockMvc |
| a13 | D-136 | la misma `Idempotency-Key` y el mismo cuerpo | dos `POST` seguidos | un pago, la misma respuesta (replay), `billing.idempotency.replays` +1 | Testcontainers |
| a14 | D-136 | la misma clave | dos hilos simultáneos | un pago y un crédito; el otro recibe la respuesta guardada o 409 "en curso", nunca 500 | hilos reales contra Postgres |
| a15 | — | la misma clave con otro monto | `POST` | 409 `IDEMPOTENCY_KEY_CONFLICT`, sin efectos | MockMvc + Testcontainers |
| a16 | — | registros de idempotencia de hace 8 y de hace 6 días | corre la limpieza (dos instancias) | se borran solo los de más de 7 días; corre una sola instancia (ShedLock) | MutableClock + Testcontainers |
| a17 | D-097, D-098 | alumno con cuenta ARS y cuenta USD, deuda en las dos | efectivo de USD 100; después un pedido sin moneda | solo cambia la cuenta USD; sin moneda → 400, nunca ARS por defecto | Testcontainers + MockMvc |
| a18 | D-231, D-183 | matrícula de ingreso aprobada e impaga | se cobra en efectivo por el total | `AdmissionInvoicePaidEvent` una sola vez después del commit y la inscripción aparece; si el listener falla, el pago queda | Awaitility por id de evento + Testcontainers |
| a19 | D-183 | alumno suspendido con una sola factura vencida | el efectivo la cubre | la suspensión se levanta en la misma transacción | Testcontainers |
| a20 | D-144 | dos cobros en efectivo simultáneos en la misma cuenta y una emisión de factura | en paralelo | saldo = Σ movimientos, ninguna factura imputada dos veces, sin deadlock | hilos reales + invariantes |
| a21 | D-110 | ALUMNO, PRECEPTOR, DOCENTE | `POST` de cobro y de vista previa | 403 cada uno; ADMINISTRATIVO y DIRECTOR 201/200 (hoy `POST /payments` es solo ADMINISTRATIVO, `billing/controller/PaymentController.java:27`) | MockMvc matriz rol × endpoint + Karate `payments.feature` |
| a22 | D-085, D-254 | curso online con cuota impaga | el administrativo cobra en efectivo | el efectivo no paga esa factura (la saltea); el curso online solo se paga por transferencia | Testcontainers |
| a23 | D-136 | cierre de V2-04a | `git grep "PaymentStatus.CONFIRMED\|PENDING_GATEWAY_CONFIRMATION\|CREDIT_BALANCE\|registerPayment("` | 0 en `backend/src/main` y `frontend/src`; no existen `legacy_payment_allocation` ni la tabla de pago vieja | verificación del PR + Testcontainers |
| a24 | D-144 | `current_account_entry` con `payment_id` escritos por el puente de V2-03a | corre la migración que agrega la FK compuesta | la FK se crea; si hay filas huérfanas la migración falla explícito (no las borra en silencio) | Testcontainers con datos de forma vieja |
| a25 | D-207 | pantalla de cobro en efectivo | el backend responde vista previa / 400 / 409 / cargando | muestra qué cubrirá; errores traducidos; sin selector de facturas | Vitest + RTL + MSW |
| a26 | D-256 | pasarela desactivada y un aviso de Mercado Pago de un pago aprobado con un link viejo | llega el aviso | `Payment` v2 `APPROVED`, crédito en la cuenta, imputación a la más vencida y aviso a administración; un segundo aviso igual no duplica | Testcontainers + Awaitility |

#### V2-04b — Transferencia con comprobante

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| b01 | D-153, D-154 | cuota que vence el 10/3, reloj en 9/3 | el alumno sube comprobante de 80.000,00 con transferencia del 9/3 | `Payment` `PENDING` (`MANUAL`, `BANK_TRANSFER`), cuota `PAYMENT_UNDER_REVIEW`, cuenta sin movimientos; el 15/3 el barrido de vencidas no la toca | MutableClock + Testcontainers (8.14) |
| b02 | D-154, D-169 | el mismo caso | se aprueba el 18/3 con 80.000,00 y fecha 9/3 | `PAID`, `effective_date` 9/3, `paidOn` 9/3, `registeredAt` 18/3 | MutableClock + invariantes |
| b03 | D-154 | el mismo caso | se rechaza el 18/3 | `OVERDUE` con vencimiento 10/3; `BankTransferReceiptRejectedEvent` con la fecha original | MutableClock |
| b04 | D-154 | comprobante subido el 11/3 con transferencia del 9/3 | se sube | no pasa a revisión y vence el 10/3 | MutableClock |
| b05 | D-154 | 10/3 23:59 hora de Buenos Aires, JVM en UTC; y 11/3 00:00 | se sube | protege a las 23:59; no protege a las 00:00 | MutableClock + `-Duser.timezone=UTC` |
| b06 | D-154 | transferencia del 11/3 subida el 10/3 | se sube | no protege (fecha de transferencia posterior al vencimiento) | JUnit (Policy) + integración |
| b07 | D-186 | febrero `OVERDUE` | se sube comprobante por febrero | se acepta, febrero sigue `OVERDUE` y corre el recargo | Testcontainers |
| b08 | D-153 | febrero `OVERDUE`, marzo `PENDING` | se elige solo marzo; después febrero y marzo | 409 `RECEIPT_MUST_COVER_OLDEST_INVOICES_FIRST`; con las dos, marzo en revisión y febrero no | JUnit (Policy) + Testcontainers |
| b09 | D-153 | facturas elegidas por 160.000,00 y declarado 100.000,00 | se sube | solo las que el declarado cubre completas, en orden, pasan a revisión | JUnit + Testcontainers |
| b10 | D-153, D-260 | marzo en revisión por un comprobante pendiente | el alumno sube otro comprobante | se acepta si elige abril (el orden saltea marzo, que está en revisión); si incluye marzo, 409: una factura no puede estar en dos comprobantes pendientes | Testcontainers |
| b11 | D-139 (P7), D-267 | sin monto / sin número / fecha futura / sin archivo / sin CBU o alias / sin titular | se sube | 400 `BANK_TRANSFER_DETAILS_REQUIRED`, un caso por campo | MockMvc |
| b12 | D-269 | otro pago no rechazado con el mismo número, fecha y monto | se sube | 409 `POSSIBLE_DUPLICATE_BANK_TRANSFER` siempre, sea del mismo alumno o de otro; con la Policy desactivada, el índice | Testcontainers |
| b13 | D-097 | factura de otra cuenta o de otra moneda | se sube | `PAYMENT_ALLOCATION_ACCOUNT_MISMATCH` | Testcontainers |
| b14 | D-139, D-208 | declarado 80.000,00, verificado 30.000,00 | se aprueba | `APPROVED` por 30.000,00, 30.000,00 sin imputar, la cuota impaga pierde la protección | Testcontainers + invariantes |
| b15 | D-134 | verificado 85.000,00 sobre una cuota de 80.000,00 | se aprueba | `PAID` y +5.000,00 a favor | Testcontainers + invariantes |
| b16 | D-208 | comprobante de 160.000,00 a tiempo por marzo y abril | verificado 100.000,00 después del vencimiento de abril | marzo `PAID`, abril `OVERDUE` con su vencimiento original, 20.000,00 sin imputar | MutableClock + invariantes |
| b17 | D-154, D-259 | declarada 9/3, verificada 12/3, vencimiento 10/3 | se aprueba | manda la fecha verificada: la factura vence el 10/3 y corre el recargo aunque el pago se apruebe | MutableClock |
| b18 | D-089, D-235 | comprobante por abril; antes de aprobarse aparece una factura más vencida impaga | se aprueba | paga la más vencida del momento; la del comprobante sigue pendiente y el comprobante queda "aplicado a deuda anterior" | Testcontainers |
| b19 | D-207, D-261 | marzo en revisión por un comprobante | el administrativo cobra efectivo que cubre marzo | el efectivo saltea marzo (en revisión) y paga la siguiente más vencida o queda a favor; si el comprobante se rechaza, marzo vuelve a recibir pagos | Testcontainers |
| b20 | D-082 | comprobante pendiente | aprobar y rechazar en dos hilos; aprobar dos veces en dos hilos | uno gana, el otro 409; un solo crédito | hilos reales |
| b21 | D-154 | subida a las 23:59:59 y barrido de vencidas a las 00:00 sobre la misma factura | en paralelo | estado coherente (revisión o vencida según qué confirma primero), sin 500 (el barrido usa `@Version`, `billing/service/InvoiceOverdueRowProcessor.java:25-27`, 03a) | hilos reales |
| b22 | D-110, D-206, D-270 | ALUMNO aprueba o rechaza; alumno sube por factura ajena; personal carga en nombre del alumno | cada uno | 403 / 404; la carga del personal sigue las mismas reglas (director y administrativo cargan y aprueban, incluso un comprobante cargado por ellos mismos, auditado, D-270) | MockMvc matriz + Karate `bank-transfer-receipts.feature` |
| b23 | — | rechazo sin motivo | se rechaza | `PAYMENT_REJECTION_REASON_REQUIRED` | MockMvc |
| b24 | D-081 | cualquier comprobante | se sube | `bank_transfer_receipt.payment_id` poblado desde la subida (no al aprobar) | Testcontainers |
| b25 | D-227 (PR #185) | solicitud de carrera aprobada con comprobante pendiente | se pide la pantalla de admisiones | el resumen del comprobante sale del estado del `Payment` (hoy lee `invoice_id` y `status` del comprobante, que la spec borra) | Testcontainers + Vitest |
| b26 | D-258, D-242 | solicitud de curso con comprobante | se aprueba por el total / por menos / se rechaza | por el total: inscripción después del commit (como D-231); por menos: sin inscripción, la factura sigue impaga y el dinero queda en la cuenta; rechazado: factura anulada (libera el cargo) y solicitud cancelada | Testcontainers + Awaitility |
| b27 | D-183, D-184 | listener de aviso a administración que falla | se sube / se aprueba | la operación queda confirmada y el aviso se reintenta | Awaitility |
| b28 | D-153, D-144 | secuencias aleatorias de subir, aprobar (verificado aleatorio), rechazar y cobrar efectivo | después de cada paso | I-01..I-04, I-09, I-10 y "ninguna factura en revisión sin un pago `PENDING` que la incluya" | jqwik |
| b29 | D-154, D-268 | comprobante pendiente subido un lunes | pasa el tiempo | el jueves (3 días hábiles) el director recibe una alerta; la factura sigue protegida; la bandeja muestra la antigüedad | MutableClock |
| b30 | P7, D-086 | formulario del alumno con monto, fecha, número y archivo | respuestas 201 / 400 / 409 / cargando | errores por campo traducidos | Vitest + RTL + MSW |
| b31 | D-243 | vencimiento 12/3; comprobante subido el 10/4 con transferencia del 10/4 | se sube y se aprueba el 20/4 | el pago guarda la fecha de subida 10/4 como fecha para la mora (insumo de V2-09c, que anula los recargos emitidos después) | Testcontainers + MutableClock |

#### V2-04c — Revocación, contracargo y devoluciones

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| c01 | D-206 | transferencia aprobada por error que pagó marzo (vencida al revocar) | la revoca un ADMINISTRATIVO | 403 | MockMvc |
| c02 | D-206, D-094, D-144 | el mismo caso | la revoca el DIRECTOR con motivo | `REJECTED`, débito `PAYMENT_REVERSED` por el total, imputación revertida con fila de reversión, marzo `OVERDUE` con su vencimiento original; sin NC | Testcontainers + invariantes |
| c03 | D-094, D-144 | pago de 1.100.000,00 que cubrió cuota, ND y matrícula (8.16) | contracargo manual dos meses después | débito de 1.100.000,00, se revierten matrícula, ND y cuota en ese orden, saldo −1.100.000,00, `CHARGED_BACK`, fila `Chargeback` | MutableClock + invariantes |
| c04 | D-094 | pago `CHARGED_BACK` | se revierte el contracargo | `APPROVED`, crédito nuevo, reimputación más vencida primero | Testcontainers + invariantes |
| c05 | D-206 | el mismo pago | dos contracargos en paralelo | uno solo (`unique (payment_id) where reversed_on is null`) | hilos reales |
| c06 | D-094, D-262 | pago cuyo crédito ya se devolvió en parte | contracargo o revocación | se rechaza (409) y nada cambia; el agregado no necesita admitir saldo negativo por reversión; un contracargo por menos que el total también se rechaza | Testcontainers |
| c07 | D-231, D-263 | la matrícula de ingreso pagada que generó la inscripción | se revoca o se contracarga el pago | la inscripción queda; la matrícula vuelve a vencida con su vencimiento original y sigue el circuito de mora | Testcontainers + Awaitility |
| c08 | D-159, D-203 | saldo a favor de 560.000,00 por una baja (NC `WITHDRAWAL`, V2-03b) | el alumno pide 560.000,00, el director aprueba y administración registra la transferencia | `REQUESTED → APPROVED → COMPLETED`, débito `REFUND_PAID` de 560.000,00, saldo 0 | Testcontainers + invariantes |
| c09 | D-209 | transferencia de 200.000,00 (1/3) y pago de 250.000,00 (1/4) | se piden 300.000,00 | dos `Refund`: 250.000,00 del más nuevo y 50.000,00 del más viejo, cada uno con el medio de su pago, un solo `AuthorizationRequest` | JUnit (tabla del splitter) + Testcontainers |
| c10 | D-209 | pago ya devuelto en parte | se reparte | respeta `amount − refunded`; `REFUNDED` al llegar al total | JUnit |
| c11 | D-159, D-264 | pedido mayor a lo devolvible | se pide | 409 `INSUFFICIENT_ACCOUNT_CREDIT`; devolvible = crédito sin aplicar, solo si no hay deuda vencida (con una cuota vencida, rechazo) | MockMvc + Testcontainers |
| c12 | D-159 | parte de transferencia | se completa como efectivo | 409 `REFUND_METHOD_MISMATCH` | MockMvc |
| c13 | D-216 | pedido cargado por el DIRECTOR / por el ADMINISTRATIVO | `POST /students/{id}/refund-requests` | director: 201, aprobado directo y auditado; administrativo: 202 con `authorizationRequestId` en Aprobaciones (D-221) | MockMvc + Testcontainers |
| c14 | D-159 | pedido pendiente | el director rechaza / la devolución falla | `REJECTED` / `FAILED`, sin movimientos | Testcontainers |
| c15 | D-134, D-265 | pedido de devolución pendiente | se emite una factura nueva que tomaría el saldo a favor | el monto pedido queda reservado y no paga la factura nueva; si el director rechaza, se libera y la paga | MutableClock + Testcontainers |
| c16 | D-159, D-226, D-257 | parte cuyo pago de origen fue por Mercado Pago | se aprueba con la pasarela desactivada | se completa por transferencia con motivo "pasarela no disponible" | Testcontainers |
| c17 | D-159 | la máquina de la devolución | cada par estado × evento | válidos e inválidos (incluida la expiración del `AuthorizationRequest`) | JUnit exhaustivo + PIT |
| c18 | D-144, D-153 | secuencias de efectivo, comprobante, aprobación, rechazo, revocación, contracargo y devolución | después de cada paso | I-01..I-10 | jqwik (T-18) |
| c19 | D-159 | saldo de una baja en otro año lectivo; aprobación con fecha verificada del mes anterior un 31 → mes de 30 | el tiempo avanza | invariantes y fechas correctas | MutableClock |
| c20 | D-183 | listeners de `PaymentChargedBackEvent` y `RefundCompletedEvent` que fallan | se registra | la operación queda; el aviso se reintenta | Awaitility |
| c21 | D-159, D-110 | alumno que pide devolución de una cuenta ajena; PRECEPTOR que registra un contracargo | cada uno | 403 | MockMvc matriz |
| c22 | D-267 | parte de una devolución pagada por transferencia | se completa | el destino es el CBU o alias y titular del comprobante y no se puede cambiar | Testcontainers |
| c23 | D-262, D-244 | contracargo por menos que el total / por el total | se registra | 409 / débito en la cuenta corriente y ningún documento fiscal nuevo | Testcontainers + Inv. |

### 2. Partición en paquetes (estimación × 1,5; tope 200k)

La estimación de la spec (~660k con ×1,4) sube con lo que encontró esta revisión: comprobante de solicitud de curso y resumen de admisión (PR #185) que dependen de columnas que la spec borra, mover el seguimiento de la factura pagada que hoy vive en `RegisterPaymentService`, borrar el puente legado y los cambios por D-226. Base ≈ 530k → ×1,5 ≈ **795k**, más ~150k de revisión independiente por cada paquete que mueve plata (todos menos P1).

| Orden | Paquete | Contenido | Base → ×1,5 | Depende de |
|---|---|---|---|---|
| 1 | **V2-04a1** Modelo y puerto | `Payment` v2 + `PaymentStatusChange` + máquina (a01–a02), `PaymentMethodDetails`, puerto + capacidades + registro + `ManualPaymentGateway` + `PaymentGatewayCapabilityPolicy` con el corte de D-226 (a03–a07), regla ArchUnit 13, `idempotency_record` + `IdempotencyKeyHandler` + limpieza (a13–a16, probado con una operación de prueba). Migración: renombrar la tabla vieja a `legacy_payment` (mismo truco que V100 de 03a) y crear las nuevas | 90k → ~135k | V2-03a mergeada |
| 2 | **V2-04a2** Efectivo y corte | `RegisterCashPaymentUseCase` + vista previa (D-207), `PaymentApprovedEvent`, mover el seguimiento de la factura pagada (admisión D-231, levantar suspensión), `GET /students/{id}/payments` y `/me/payments`, puente de MP según D-256, borrar `RegisterPaymentService`/`legacy_payment_allocation`/`legacy_payment`/`CREDIT_BALANCE`, FK de `current_account_entry.payment_id`, front del cobro en efectivo sin rediseño (a08–a25) | 95k → ~145k | P1 |
| 3 | **V2-04b1** Subida del comprobante | migración de `bank_transfer_receipt` y `payment_checkout_item`, `SubmitBankTransferReceiptUseCase` (alumno y personal), las cinco Policies de registro, `markPaymentUnderReview`, multipart + idempotencia, adaptar el resumen de admisión y la solicitud de curso a la subida nueva, formulario del alumno (b01, b04–b13, b21, b24–b25, b30) | 85k → ~130k | P2 |
| 4 | **V2-04b2** Revisión | aprobar con monto y fecha verificados (D-139, D-134, D-208), rechazar, bandeja, inscripción derivada de la solicitud de curso según D-258 y D-242, alerta de revisión (D-268), salteo de facturas en revisión (D-261), concurrencia de revisión, temporales 8.14, jqwik b28, front del revisor (b02–b03, b14–b20, b22–b23, b26–b29) | 80k → ~120k | P3 |
| 5 | **V2-04c1** Reversiones | revocar (D-206), contracargo manual y su reversión, `Chargeback` + migración, rechazo si la plata ya se devolvió y contracargo solo total (D-262), la inscripción queda (D-263) (c01–c07, c20 parcial) | 75k → ~115k | P4 |
| 6 | **V2-04c2** Devoluciones | `Refund` + máquina + `NewestPaymentFirstRefundSplitter`, `AuthorizationRequest` y D-216, reserva (D-265), solo sin deuda vencida (D-264), destino del comprobante (D-267), parte por MP por transferencia (D-257), FK `refund_id`, jqwik T-18 de punta a punta (c08–c19, c21) | 105k → ~160k | P4 (P5 en paralelo si coordinan el número de migración y `Payment`); V2-03b mergeada (NC de baja) |

P1 no depende de ninguna pregunta y puede arrancar apenas se mergee V2-03a. Todas las preguntas quedaron respondidas el 9-oct: ningún paquete espera respuestas. Q2 (D-255) no bloquea código: se promueve a `master` con V2-04 y V2-09 mergeadas.

### 3. Riesgos técnicos

| # | Riesgo | Dónde | Mitigación |
|---|---|---|---|
| R1 | **Orden de locks.** En dev `register()` bloquea facturas (orden por id) y después la cuenta; 03a lo cambia a cuenta primero, pero la reversión bloquea cuenta y después cada factura en orden "más nueva primero", y la subida de comprobante bloquea solo la factura. Si V2-04 mezcla "factura → cuenta" (subir comprobante y marcar en revisión) con "cuenta → factura" (aprobar/revocar) hay deadlock | dev `billing/usecase/payment/RegisterPaymentService.java:109-112` y `:167`; 03a `RegisterPaymentService.java:117-122` y `:220-225`; 03a `account/service/CurrentAccountAllocationService.java:110-136` (lock de factura en `:131`); `billing/service/PaymentReceiptPersister.java:33` | regla única para todo V2-04: **cuenta primero, después facturas por id ascendente**, incluida la subida del comprobante; test de concurrencia cruzada (subir + aprobar + revocar sobre la misma cuenta) con timeout de lock corto |
| R2 | **El agregado no admite saldo negativo por reversión.** `recordPaymentReversalDebit` exige crédito sin imputar ≥ crédito original completo y no admite reversión parcial; `recordRefundPaidDebit` igual. La mitigación de la spec ("el débito deja saldo negativo") no funciona hoy | dev `billing/account/domain/StudentCurrentAccount.java:129-145` (`:139`), `:151-157` (`:154`), `:212-215` | resuelto por D-262 (se rechaza): no hace falta saldo negativo; solo test del rechazo en P5 con test que vea fallar el caso |
| R3 | **La spec borra `bank_transfer_receipt.invoice_id` y `status`, pero hay código nuevo que los usa**: resumen de admisión de PR #185, respuesta de la solicitud de curso, búsqueda de solicitud pendiente y la FK `payment_receipt_id NOT NULL` de la solicitud de curso | `billing/api/BankTransferAdmissionReceiptLookup.java:27-28`; `enrollment/dto/CourseEnrollmentApplicationResponse.java:20-21`; `enrollment/repository/CourseEnrollmentApplicationRepository.java:12,16`; `enrollment/entity/CourseEnrollmentApplication.java:36`; `enrollment/service/CourseEnrollmentApplicationService.java:73-90` | P3 cambia esas lecturas al estado del `Payment` y sus ítems; Modulith: `enrollment` no puede leer internos de `billing` (exponer por `billing.api`) |
| R4 | **La aprobación actual inscribe al curso dentro de la misma transacción del cobro** y cobra el saldo de la factura sin monto verificado: un error al inscribir deshace el cobro (contra el espíritu de D-231) | `billing/usecase/paymentreceipt/ApprovePaymentReceiptService.java:63-70`, `:78-87` | D-258: se mantiene la inscripción derivada; va, después del commit con listener idempotente como D-231 |
| R5 | **El puente legado sigue escribiendo `legacy_payment_allocation`** (y el pago con `CREDIT_BALANCE` consume NC viejas) | 03a `billing/entity/PaymentAllocation.java:15`; 03a `RegisterPaymentService.java:227-251` y `:266-273`; migración 03a `V100__billing_v2_payment_allocation.sql:1-2` | P2 borra entidad, repositorio `legacyPaymentAllocationRepository`, tabla y el camino `CREDIT_BALANCE`; si V2-03b no terminó de llevar las NC viejas a la cuenta, P2 depende de V2-03b |
| R6 | **D-231 cuelga de `RegisterPaymentService`**: la publicación de `AdmissionInvoicePaidEvent` y el levantamiento de suspensión viven en un `@EventListener` de esa clase, que la spec borra | 03a `RegisterPaymentService.java:328-337` (dev `:260-273`) | P2 mueve el listener a `billing.payment` (o a `account`) antes de borrar la clase; a18 y a19 lo cubren |
| R7 | **El webhook de MP procesa con la pasarela apagada** y la spec lo adapta en vez de decidir qué hacer | dev `billing/usecase/paymentgateway/ProcessMpWebhookService.java:49-86`; gate solo en `CreateMpPreferenceService.java:77-83`; 03a agrega lock por referencia en `ProcessMpWebhookService.java:57` | D-256 (se acredita y avisa); el idempotente de 03a se conserva si el puente sigue |
| R8 | **Idempotencia con archivo**: el comprobante se guarda en disco antes de la transacción; un replay o un 409 deja archivos huérfanos, y dos hilos con la misma clave pueden chocar en el `unique` de `idempotency_record` → 500 | `billing/usecase/paymentreceipt/UploadPaymentReceiptService.java:21-22` | resolver la clave antes de guardar el archivo; mapear la violación del `unique` a replay/409 (a14) |
| R9 | **Factura en revisión cuenta como abierta para imputar**: un efectivo o un saldo a favor puede pagar una factura que espera una transferencia | 03a `billing/invoice/repository/InvoiceRepository.java:43-51` (incluye `PAYMENT_UNDER_REVIEW`); dev `invoice/domain/Invoice.java:536` | D-261: la imputación automática (efectivo y saldo a favor) saltea las facturas en revisión |
| R10 | **Referencias vencidas en la spec**: base `fcbbfe0`; `markPaymentUnderReview`/`releasePaymentReview` están en `Invoice.java:297` y `:304` (no `:249`/`:256`); `PaymentReceipt.java` ya es `BankTransferReceipt.java`; la subida del alumno es `POST /me/invoices/{id}/bank-transfer-receipts` (`MeInvoiceController.java:84`); `releasePaymentReview` y `reversePaymentAllocation` piden `gracePeriodDays` (`Invoice.java:304`, `:325`) y la spec no dice de dónde sale | dev | el agente arranca leyendo dev, no la spec; `gracePeriodDays` de la configuración vigente de mora (V2-06) |
| R11 | **Registro del repo incompleto**: `docs/billing/decision-registry.md` (dev) no tiene D-206, D-207, D-208, D-209 ni D-216 (solo Obsidian); el texto de D-226 difiere ("Próximamente" en el repo, "todavía no disponible" en Obsidian) | dev `docs/billing/decision-registry.md` | P1 agrega las filas; `BillingDecisionCoverageTest` las exige con su `@Tag` |
| R12 | **PIT no mide el camino del dinero** (V2-00d pendiente) y los paquetes nuevos (`billing.payment.domain/policy/gateway`) no están en `targetClasses` | perfil `mutation` del `backend/pom.xml`; tablero V2-00d | P1 suma los paquetes a `targetClasses` y al patrón del job `local-tests-log` |
| R13 | **Migraciones**: dev llega a V98, 03a toma V100; tres paquetes con migración seguidos y P5/P6 en paralelo | `backend/src/main/resources/db/migration/` | número al abrir cada PR, mirando `origin/develop` y `origin/master` |
| R14 | **Expiración del pedido de devolución**: `AuthorizationRequest` vence por job, pero `RefundStatus` no tiene estado para eso | `billing/authorization/service/ExpireAuthorizationRequestsJob.java`; spec "Enums" | P6 define el mapeo (vencido = `REJECTED` con motivo automático) y lo cubre en c17 |

## Criterio de terminado adicional para 04a2, 04b1, 04b2, 04c1 y 04c2 (9-oct, por V2-00d)
Las decisiones de cobro (validaciones por renglón, reparto pago → imputaciones, crédito que queda a favor, seguimiento de la factura pagada: admisión D-231 y levantar suspensión) viven en `billing.payment.domain` / `billing.payment.policy` o `billing.account.domain`, con PIT ≥90%. El use case solo orquesta (bloquear → decidir con el dominio → persistir → publicar). Motivo: PIT no ejecuta los ITs de Testcontainers; lo que quede en el servicio no se mide (ver V2-00d en el Tablero).

## Corte de V2-04a2 en 04a2a / 04a2b (15-oct-2026)
- **04a2a (PR #232)**: cobro en efectivo aditivo. `POST /students/{id}/cash-payments` y `/preview`, `GET /students/{id}/payments` y `GET /me/payments`, `RegisterCashPaymentOperation` (idempotencia; ventana de fecha D-169/D-266 evaluada dentro de la operación para que un replay no revalide la fecha; vista previa vencida D-319 con `previewFingerprint` que incluye el monto; locks de la cuenta y luego de las facturas abiertas por id ascendente), salto de ofertas 100 % online (D-254, D-317), migración V114 (`legacy_payment` toma ids de `payment_id_seq`). `POST /payments` y `PaymentController` siguen vivos hasta el paquete 04a2a2 (cambio de contrato con OK de Gabriel).
- **04a2b**: puente de MP (D-256) y de la aprobación de comprobante a `Payment` v2, mover el seguimiento de la factura pagada (QualityRulesTest lo impide en 04a2a), borrar `RegisterPaymentService`, `entity/Payment`, `PaymentAllocation`, `PaymentMethod` con `CREDIT_BALANCE`, tablas legacy, FK compuesta, tests a23, a24, a26.
- **D-316, decisión de Gabriel (segunda pasada)**: dentro de la misma operación, primero el crédito (saldo previo más el efectivo) se imputa a las facturas NO online (más vencida primero); después, con el saldo que sobra, corre una segunda imputación sin exclusión (D-134) que puede pagar facturas online. La vista previa y el `previewFingerprint` reflejan las dos pasadas (`coveredInvoices` y `coveredByRemainingCredit`); la respuesta del cobro informa `allocatedInvoices` y `allocatedFromRemainingCredit`. Consecuencia: el ejemplo de D-254 («esa factura no se paga con ese efectivo») se cumple en la pasada del efectivo, pero con D-316 el saldo que queda, aunque venga del mismo efectivo, paga la online en la misma respuesta si alcanza.

## V2-04a2b0 - Trazabilidad pago → imputación (D-376, 15-oct-2026)

Requisito de Gabriel: ante un reclamo hay que poder investigar con qué pago se pagó cada factura. La tabla nueva `payment_allocation` (V102) no tiene `payment_id`, pero `current_account_entry` sí tiene `payment_id` y `credit_note_id`, y `AllocationSchedule`/`CreditContributions` ya recorren el crédito del más antiguo al más nuevo para fijar la fecha efectiva. Se persiste ese recorrido.

**Alcance (≈60-80k tokens; va ANTES del resto de 04a2b):**
1. Migración V117: `payment_allocation_source` (id, `payment_allocation_id` FK, `credit_entry_id` FK compuesta con la cuenta, `payment_id` null, `credit_note_id` null con CHECK de exactamente uno, `amount` > 0, moneda, `reverses_source_id` para la reversión). Trigger de coherencia: la suma de las fuentes vigentes de una imputación = monto de la imputación. Backfill en la propia migración desde `legacy_payment_allocation` (WARNING si no se puede trazar).
2. `CurrentAccountAllocationService.allocateAccountCredit`: junto con cada `ScheduledAllocation`, calcular las fuentes con el mismo recorrido FIFO (`CreditContributions`) y guardarlas en la misma transacción. Reversión (`reverseAllocation`) revierte las fuentes.
3. Invariante nuevo en `BillingInvariantChecker` (I-20; I-12 ya existía): cada imputación vigente tiene fuentes cuya suma es igual a su monto, y la suma de lo tomado de cada entrada de crédito no supera el monto de la entrada.
4. Lectura: `InvoiceQueryService.priceBreakdown` y el detalle de factura leen los pagos desde las fuentes (pago, medio, fecha de pago, monto tomado) en lugar de `legacy_payment_allocation`; si la fuente es una nota de crédito se muestra como "Nota de crédito N".
5. Registro: D-376 con `@Tag("D-376")`.

**Tests:** dos pagos que financian una factura (2 fuentes); un pago que financia dos facturas (2 imputaciones con fuente del mismo pago, suma ≤ pago); nota de crédito + pago; reversión de la imputación revierte fuentes; jqwik: suma de fuentes = imputación para planes aleatorios; sabotaje: alterar el recorrido (más nuevo primero) rompe la coherencia con la fecha efectiva; I-12 rojo si falta una fuente; el detalle de factura muestra el medio correcto.
**Después:** 04a2b (puente MP/comprobante, borrar legado, FK compuesta) se apoya en esto.

---

## V2-04b1 — Partición y DoR (21-oct)

Revisión previa (regla 7) de **V2-04b1 «Subida del comprobante»** contra `origin/develop` `f74f6f49` (PRs hasta #254; #255 en revisión, #249 abierto), el registro de Obsidian (hasta D-408) y el registro del repo (`docs/billing/decision-registry.md`, 327 filas). Rutas relativas a `backend/src/main/java/com/red_escuela/backend/`. Solo lectura: no se tocó código.

### Qué dejaron #250 y #251 (verificado)

- **#250 (04a2b2b3, V123)**: borró `legacy_payment`, `legacy_payment_allocation`, `RegisterPaymentService`, `entity/Payment*`, `PaymentMethod` con `CREDIT_BALANCE`; agregó la FK compuesta `fk_current_account_entry_payment` (`V123__billing_v2_drop_legacy_payment.sql:29-30`) con guardas que abortan si hay asientos o fuentes huérfanas (`:6-19`). `payment_allocation_source` (V117) queda como única traza pago → factura.
- **#251 (04a2c)**: NC como fuente en la vista de factura (`creditNotes` aditivo en las tres respuestas). D-376 `implementada`.
- **El comprobante sigue siendo el legado de una factura y un archivo**: `billing/entity/BankTransferReceipt.java:28-57` (un `invoice_id`, `status` propio, `payment_id` suelto **sin FK**: V120 la quitó, `V120__…:1`, y V123 no la repuso). La subida (`billing/usecase/paymentreceipt/UploadPaymentReceiptService.java:20-23` → `billing/service/PaymentReceiptPersister.java:31-49`) no pide monto, fecha, número, CBU ni titular, **no crea `Payment`** y **no marca la factura en revisión**: `Invoice.markPaymentUnderReview` (`billing/invoice/domain/Invoice.java:305`) y `releasePaymentReview` (`:312`) no tienen ningún llamador en `main`.
- La aprobación actual (puente de 04a2b1) crea el `Payment` recién al aprobar, por el saldo de la factura (`billing/payment/operation/ApproveBankTransferReceiptOperation.java:76-83`), y exige factura pagable (`:77`; `BankTransferReceipt.java:76`). `Invoice.isPayable()` **excluye** `PAYMENT_UNDER_REVIEW` (`Invoice.java:202-204`). El rechazo (`billing/usecase/paymentreceipt/RejectPaymentReceiptService.java:30-37`) solo cambia el estado del comprobante.
- Ya existen y se reutilizan: `Payment.createPendingBankTransferPayment` (`billing/payment/domain/Payment.java:200-205`), `approvePayment` (`:216`), `rejectPayment` (`:234`), `BankTransferPaymentDetails(bankName, originAccount, operationNumber, holderName, transferDate)` (`billing/payment/domain/BankTransferPaymentDetails.java:8`), `IdempotencyKeyHandler` (`billing/payment/operation/IdempotencyKeyHandler.java:26`, registrado solo para `REGISTER_PAYMENT` en `PaymentOperationHandlersConfiguration.java:19`), `idempotency_record` (`V104__…:89-100`). **No existen** `payment_checkout_item`, `SUBMIT_BANK_TRANSFER_RECEIPT` (en `billing/operation/BillingOperationType.java` solo está `APPROVE_BANK_TRANSFER_RECEIPT_PAYMENT`, `:20`) ni ninguna de las cinco Policies de registro.

### Contradicciones spec ↔ registro ↔ código

| # | Dónde | Qué | Cómo se resuelve |
|---|---|---|---|
| X1 | Spec P3 (04b1) vs código | 04b1 «solo subida» no es posible: en cuanto la subida crea el `Payment` `PENDING` y marca `PAYMENT_UNDER_REVIEW`, el puente de aprobación crea **un segundo pago** y falla por `requirePayable` (`ApproveBankTransferReceiptOperation.java:77`), y el rechazo deja la factura **en revisión para siempre** (nadie llama a `releasePaymentReview`). | El corte tiene que incluir un puente mínimo de aprobación/rechazo sobre el pago pendiente (04b1b). La aprobación con monto/fecha verificados sigue en 04b2. |
| X2 | Spec «`BankTransferReceipt` quita `invoice_id` y `status`» vs consumidores | Leen `invoice_id`/`status` del comprobante: `BankTransferReceiptResponse.java` (forma de una factura: `invoiceId`, `invoicePeriod`, `invoiceFeeType`), `billing/api/BankTransferAdmissionReceiptLookup.java:27-28`, `billing/service/EnrollmentFeeRequirementService.java:176`, `enrollment/repository/CourseEnrollmentApplicationRepository.java:20`, `enrollment/service/CourseEnrollmentApplicationService.java:75-77`, `billing/reporting/service/ReceiptsMetricQuery.java:57-63`, `billing/service/InvoiceDetailLoader.java:45`, el índice `uk_bank_transfer_receipt_pending` (`V46__…:40`). | Pregunta **Q2**. Recomendado: no se borran en 04b1; `invoice_id` = factura más vieja elegida. |
| X3 | b04 de la spec vs D-320 | b04 («subido 11/3, transferencia 9/3 → no protege, vence») está alcanzada por D-320 (fechas distintas → el comprobante se rechaza) según la nota de estado de D-154. D-320 habla del revisor, no dice qué hace la subida. | Pregunta **Q1**. |
| X4 | b17 vs D-320 | b17 aplica D-259 («manda la fecha verificada»), que D-320 reemplazó parcialmente: hoy una fecha verificada distinta de la de subida **rechaza**. | Va en 04b2 (no en 04b1); anotar al hacer el DoR de 04b2. |
| X5 | D-321 dice «no implementada (V2-04b1)»; la spec pone la alerta de D-268 en 04b2 (b29) | La alerta en días hábiles necesita revisión pendiente y bandeja. | Queda en 04b2; corregir la columna de D-321 cuando se implemente. |
| X6 | Registro del repo | Faltan **D-259, D-260, D-267, D-269, D-320** (y D-258, D-268 para 04b2). | 04b1a las copia **textuales** de Obsidian y recuenta (`grep -c "^| D-[0-9]"`; 327 hoy; #255 suma filas → recontar al traer develop). |
| X7 | Spec R10 vs código | Rutas viejas: la subida es `POST /me/invoices/{id}/bank-transfer-receipts` en `billing/controller/MeInvoiceController.java:73-78`; la solicitud de curso sube por `POST /me/course-enrollments` (`enrollment/controller/MeEnrollmentController.java:64-74`) que llama a `UploadPaymentReceiptUseCase` (`CourseEnrollmentApplicationService.java:96-100`). | El agente arranca de develop, no de la spec. |
| X8 | `LateFeeContextLoader.java:31,49` trata `PAYMENT_UNDER_REVIEW` como `OVERDUE` para el cálculo del recargo | Hoy es inalcanzable (nadie marca revisión). Al activarse, una factura **protegida a tiempo** (D-154) podría acumular recargo mientras espera revisión. `LateFeeChargeRepository.java:58` sí la excluye en otra consulta. | Test temporal obligatorio en 04b1b (`protectedInvoiceAccruesNoLateFeeWhileUnderReview`); si falla, se frena y se pregunta (no se arregla por cuenta propia: es V2-09). |
| X9 | D-346 (frenar avisos con comprobante en revisión) | El código de avisos no mira `PAYMENT_UNDER_REVIEW` ni comprobantes. Una `PENDING` en revisión sale sola de la cadencia; una `OVERDUE` con comprobante (D-186) sigue recibiendo avisos. | Fuera de 04b1: hallazgo para el frente de avisos (V2-18). |
| X10 | Imputación (`billing/invoice/repository/InvoiceRepository.java:45-54`) incluye `PAYMENT_UNDER_REVIEW` | Hasta D-261 (04b2) el efectivo o el saldo a favor pueden pagar una factura en revisión. | Aceptado como transitorio: develop no se promueve a `master` hasta V2-04 + V2-09 (D-255). 04b1b hace el rechazo y la aprobación **tolerantes** (saltean ítems que ya no están en revisión) y lo prueba. |

### Decisiones que se resuelven con el registro (sin preguntar)

- **D-153 + D-260**: elegir en orden desde la más vencida impaga, **salteando las facturas que están en revisión por otro comprobante pendiente**; una factura en revisión no puede entrar en un segundo comprobante pendiente (409). La restricción es sobre las facturas **en revisión** (texto literal de D-260): una `OVERDUE` incluida en un comprobante pendiente (que no queda en revisión, D-186) puede entrar en otro.
- **Ítems del comprobante**: todas las facturas elegidas son `payment_checkout_item` (orden y `outstanding_at_selection`); pasan a revisión solo las `PENDING` que el monto declarado cubre completas en orden, subidas hasta el vencimiento inclusive y con transferencia ≤ vencimiento (D-153, D-154, b09). Las demás no se protegen (D-186, D-139: el dinero se acredita al aprobar).
- **D-243**: la fecha que cuenta para la mora es la de subida. No hace falta columna nueva: `payment.started_at` y `bank_transfer_receipt.uploaded_at` (ambos `ApplicationTime.now()`), y la fecha de negocio se toma en `America/Argentina/Buenos_Aires` (b05). 04b1b usa esa fecha como `paidOn` en el puente de aprobación (coherente con D-320: si se aprueba, cuenta la de subida).
- **D-267**: CBU o alias y titular obligatorios; `bankName` opcional. **D-269**: duplicado (mismo número + fecha + monto) bloqueado siempre, de cualquier alumno, contra pagos no `REJECTED`/`CANCELLED`; se respalda con **índice único parcial** (no solo la Policy) y la violación se mapea a 409, nunca 500.
- **D-081**: `bank_transfer_receipt.payment_id` poblado desde la subida (b24), con FK a `payment`. Los históricos sin pago quedan sin backfill (D-081 «sin backfill»): el `NOT NULL` va como `CHECK … NOT VALID` recién cuando muere el camino viejo (04b1c).
- **D-097**: todas las facturas de la misma cuenta y moneda; el monto declarado en la moneda de esa cuenta; nunca ARS por defecto.
- **D-270**: alumno (lo propio), administrativo y director (en nombre del alumno, mismas reglas, auditado); preceptor y docente 403.
- **D-254/D-317**: las ofertas 100 % online sí aceptan transferencia: ninguna exclusión en la subida.
- **D-376**: al aprobar (04b1b), la fuente de la imputación muestra el pago real con su número de operación (`billing/payment/service/AllocationSourceInvoicePaymentShareSource.java:109`; hoy el puente guarda detalles nulos, `ApproveBankTransferReceiptOperation.java:79`).
- **Orden de locks (R1)**: cuenta primero, después facturas por id ascendente, también en la subida (hoy `PaymentReceiptPersister.java:33` bloquea solo la factura).
- **R8**: la clave de idempotencia se reclama antes de guardar el archivo; el hash incluye el SHA-256 del contenido del archivo (no los bytes); un replay no guarda un segundo archivo.
- Siguen para **04b2**: verificado ≠ declarado (D-139, D-134, D-208 completo), D-320 en la revisión, D-235 con aviso, D-258/D-242 (curso), D-261/D-318 (salteo en la imputación), D-268/D-321 (alerta), bandeja nueva, b02-b03, b14-b20, b22-b23, b26-b29.

### Partición (estimación base → ×1,5)

La estimación de la spec (85k → ~130k) no contaba X1, X2, el camino de la solicitud de curso ni el corte del contrato. Total ≈ **165k → ~245k**, en tres subpaquetes en serie:

| Orden | Subpaquete | Base → ×1,5 | Depende de | Migración (tentativa) |
|---|---|---|---|---|
| 1 | **04b1a** Modelo, Policies y operación de subida (sin HTTP) | 60k → ~90k | develop actual | **V130** |
| 2 | **04b1b** Endpoints nuevos, puente de aprobación/rechazo sobre el pago pendiente, consumidores | 55k → ~85k | 04b1a; Q2 | ninguna |
| 3 | **04b1c** Front, solicitud de curso y corte del contrato viejo | 50k → ~75k | 04b1b; Q4, Q5 | **V131** |

**Migraciones:** V128 la reserva 07b2b4 (drop de `Scholarship`) y V129 la reclamó 03c2b2 (snapshot 16-oct). Por eso 04b1a usa V130 y 04b1c V131, como números tentativos. Al abrir cada PR se toma el siguiente libre por encima del mayor de `origin/develop` y `origin/master`. **Decide el orden de merge**: Flyway corre sin out-of-order, así que si se mergea antes otro PR con un número mayor, este PR se renumera (caso #252/#253). No se reaprovecha V125 (hueco permanente).

#### 04b1a — Modelo, Policies y operación de subida

**Alcance**
- Migración V130: `payment_checkout_item` (`id`, `payment_id` FK + `student_current_account_id` con FK compuesta a `payment (id, student_current_account_id)`, `invoice_id` FK, `position` ≥ 1, `outstanding_at_selection` > 0 + moneda, `marked_under_review` boolean, `unique (payment_id, position)`, `unique (payment_id, invoice_id)`); `bank_transfer_receipt` gana `declared_amount` (> 0) + `declared_amount_currency`, `transfer_date`, `operation_number` y `origin_account`/`holder_name` (largos fijados y espejados en la Policy, lección C), todos nulos para los históricos; FK `bank_transfer_receipt.payment_id → payment` con guarda explícita al estilo V123 (aborta si hay `payment_id` huérfano; sin datos productivos, la demo se regenera); índice único parcial de duplicado sobre `payment ((method_details->>'operationNumber'), (method_details->>'transferDate'), amount) where method_type = 'BANK_TRANSFER' and status not in ('REJECTED','CANCELLED')`. **No** se tocan `invoice_id`, `status` ni `uk_bank_transfer_receipt_pending` (Q2).
- Dominio en `billing.payment.domain` (PIT ≥ 90 %, criterio de terminado 9-oct): `PaymentCheckoutItem` y `BankTransferReceiptSelectionPlanner` (prefijo más vencido primero salteando lo que está en revisión por otro comprobante; qué ítems quedan cubiertos por el declarado; cuáles se protegen por fecha). Las fechas se comparan en `LocalDate` de Buenos Aires.
- Policies en `billing.payment.policy`, momento `PAYMENT_REGISTRATION`: `BankTransferReceiptDetailsRequiredPolicy` (monto > 0, número, CBU/alias, titular, archivo, `transferDate ≤ hoy` y, según Q1, `= hoy`), `DuplicateBankTransferPolicy` (D-269), `ReceiptCoversOldestInvoicesFirstPolicy` (D-153/D-260), `SelectedInvoicesBelongToAccountPolicy` (D-097; emitidas, impagas, misma cuenta), `ReceiptUploadedByDueDatePolicy` (decide, no rechaza; D-154/D-186).
- `SubmitBankTransferReceiptOperation` + `SubmitBankTransferReceiptCommand` (`IdempotencyKeyed`) + `BillingOperationType.SUBMIT_BANK_TRANSFER_RECEIPT` + registro del `IdempotencyKeyHandler` en `PaymentOperationHandlersConfiguration`: bloquea la cuenta y después las facturas por id ascendente, crea el `Payment` `PENDING` (`createPendingBankTransferPayment` con los detalles reales), el comprobante (con `payment_id`; `invoice_id` = la más vieja elegida), los ítems y `markPaymentUnderReview` de las protegidas; **la cuenta no cambia**; evento `BankTransferReceiptSubmittedEvent` (solo el evento; el listener de aviso va con la bandeja en 04b2). El archivo se guarda **después** de reclamar la clave.
- Registro del repo: filas textuales D-259, D-260, D-267, D-269, D-320 + `@Tag`. Regenerar `docs/billing/policy-catalog.md` (lección J).

**Tests obligatorios** (todos con `@Tag("D-xxx")`; invariantes tomados **antes** del escenario):

| Id | Test | Herramienta |
|---|---|---|
| b1a-01 | `BankTransferReceiptDetailsRequiredPolicyTest#rejectsEachMissingFieldWithItsOwnViolation` (monto, número, CBU/alias, titular, archivo), `#rejectsFutureTransferDate`, `#acceptsMaximumColumnLengths` y `#rejectsOneCharacterOverTheColumnLength` | JUnit parametrizado + PIT |
| b1a-02 | `ReceiptCoversOldestInvoicesFirstPolicyTest#mustChooseOldestFirst`, `#skipsInvoicesUnderReviewByAnotherPendingReceipt`, `#rejectsAnInvoiceAlreadyUnderReviewByAnotherReceipt`, `#allowsAnOverdueInvoiceAlreadyIncludedInAnotherPendingReceipt` | JUnit + PIT |
| b1a-03 | `BankTransferReceiptSelectionPlannerTest` (tabla literal): protege la `PENDING` subida el día del vencimiento, no protege después, no protege la `OVERDUE`, no protege si la transferencia es posterior al vencimiento, solo las cubiertas completas en orden (160.000 elegidas / 100.000 declaradas) | JUnit + PIT |
| b1a-04 | `SelectedInvoicesBelongToAccountPolicyTest#rejectsInvoiceOfAnotherAccount`, `#rejectsInvoiceOfAnotherCurrency`, `#rejectsPaidCancelledOrDraftInvoice` | JUnit |
| b1a-05 | `SubmitBankTransferReceiptOperationIT#createsPendingPaymentAndProtectsInvoiceWithoutAccountMovements` (8.14: vence 10/3, subida 9/3; el 15/3 corre el barrido de vencidas y no la toca) | MutableClock + Testcontainers + invariantes I-01..I-10, I-12, I-20 |
| b1a-06 | `#dueDateIsInclusiveInBuenosAiresTime` (23:59 del 10/3 protege, 00:00 del 11/3 no, JVM `-Duser.timezone=UTC`) | MutableClock |
| b1a-07 | `#uploadedAfterDueDateDoesNotProtect` (resultado según Q1: no protege, o 400 si la fecha de transferencia difiere de la de subida) y `#overdueInvoiceAcceptsReceiptButStaysOverdue` (D-186) | MutableClock + Testcontainers |
| b1a-08 | `#receiptIsLinkedToItsPaymentFromUpload` (D-081) y `#uploadDateIsKeptAsLateFeeReferenceDate` (D-243, b31) | Testcontainers |
| b1a-09 | `DuplicateBankTransferIT#sameNumberDateAndAmountFromAnotherStudentIsRejected`, `#rejectedPaymentDoesNotBlockTheSameTransfer`, `#uniqueIndexRejectsDuplicateWhenPolicyIsBypassed` (respuesta 409, nunca 500) | Testcontainers |
| b1a-10 | `SubmitBankTransferReceiptIdempotencyIT#sameKeySameBodyReplaysWithoutSecondPaymentOrFile`, `#sameKeyDifferentFileHashConflicts`, `#twoThreadsSameKeyCreateOnePayment` | hilos reales contra Postgres |
| b1a-11 | `BankTransferReceiptConcurrencyIT#twoReceiptsForTheSameInvoiceAtOnceProtectItOnlyOnce` (D-260) y `#uploadAtMidnightVersusOverdueSweepStaysCoherent` (b21) | hilos reales |
| b1a-12 | `BankTransferReceiptPaymentLinkMigrationTest#migrationAbortsExplicitlyOnOrphanPaymentId` | Testcontainers con datos de forma vieja |
| b1a-13 | `BankTransferReceiptOperationProperties` (jqwik: subidas aleatorias con declarado aleatorio): ninguna factura en revisión sin un `Payment` `PENDING` que la incluya; ninguna factura en revisión en dos pagos pendientes; la cuenta no cambia | jqwik |

Sabotajes que tienen que poner algún test en rojo: invertir el orden del prefijo, `≤` → `<` en el vencimiento, quitar el salteo de D-260, quitar el lock de la cuenta, comparar fechas en UTC, quitar el índice único.

**Consumidores a correr (lecciones H, I, J):** toda la carpeta `architecture/` (operaciones obligatorias, `QualityRulesTest`, `TestSuiteRulesTest`, `SurefireDiscoversEveryTestClassTest`, `StateTransitionCoverageTest`) con `allowStoreUpdate=false`; `billing/catalog/` (`PolicyCatalogTest`); `billing/invoice/domain/` (`IssuedInvoiceImmutabilityTest`: no agregar métodos públicos a `Invoice`); sembradores de `bank_transfer_receipt` y `payment`: `billing/support/BillingTestFixtures.java` (`seedApprovedPaymentRow`), `billing/service/PaymentReceiptServiceTest.java`, `billing/service/InvoiceDetailOverviewTest.java`, `billing/service/MonthlyInvoicePlannerClosingTest.java`, `billing/reporting/service/MonthlyBillingMetricsIT.java` y `AbstractMonthlyMetricsIT.java`, `enrollment/service/CourseEnrollmentAdmissionPaymentIT.java`, `CourseAdmissionChargeReleaseIT.java`, `CourseEnrollmentApplicationServiceTest.java`, `enrollment/usecase/programenrollmentapplication/ProgramEnrollmentAdmissionPaymentIT.java`, `ProgramEnrollmentApplicationUseCaseTest.java`, `controller/RegistrationFlowTest.java`. Si un archivo nuevo de `billing.payment` choca con el ciclo congelado `c50ef057-…`, se frena (nunca se regenera el almacén).

**Endpoints / OpenAPI:** ninguno. `contracts/openapi.json` no cambia.

#### 04b1b — Endpoints, puente de revisión y consumidores

**Alcance**
- `POST /me/bank-transfer-receipts` (ALUMNO) y `POST /students/{id}/bank-transfer-receipts` (ADMINISTRATIVO, DIRECTOR; D-270): multipart (`file`, `invoiceIds[]`, `declaredAmount`, `transferDate`, `operationNumber`, `originAccount`, `holderName`, `bankName?`) + cabecera `Idempotency-Key` obligatoria. Respuesta 201 con el comprobante, el pago `PENDING` y por ítem si quedó protegido. Los errores van por campo (`BANK_TRANSFER_DETAILS_REQUIRED` con `field`), 409 `POSSIBLE_DUPLICATE_BANK_TRANSFER`, 409 `RECEIPT_MUST_COVER_OLDEST_INVOICES_FIRST`, 404 si la factura es ajena.
- **Puente de revisión** (en `ApprovePaymentReceiptService`/`RejectPaymentReceiptService` o en operaciones nuevas, sin endpoint nuevo): si el comprobante tiene un `Payment` `PENDING`, aprobar **ese** pago con `approvePayment(declarado, fecha de subida)` (sin crear otro; el monto verificado llega con 04b2), acreditar, imputar (V2-03, más vencida primero) y `releasePaymentReview` de los ítems que siguen en revisión sin cubrir (D-208 por D-235). Rechazar = `rejectPayment` + `releasePaymentReview` de los ítems que **siguen** en revisión (`gracePeriodDays` de la configuración vigente de mora). Un comprobante viejo sin pago sigue por el puente actual. `BankTransferReceipt.approve` (`:74-80`) deja de exigir factura pagable para los comprobantes con pago.
- `BankTransferAdmissionReceiptLookup` y `EnrollmentFeeRequirementService.invoiceFactsOf` (`:174-177`) también reconocen las facturas que son ítems de un pago pendiente (b25 backend).
- `BankTransferReceiptResponse` gana el campo **aditivo** `invoiceIds` (según Q2).
- Karate nuevo `procesos-administrativos/bank-transfer-receipts.feature`: el alumno sube, el administrativo carga por el alumno, el preceptor recibe 403, flujo feliz hasta la aprobación.

**Tests obligatorios**

| Id | Test | Herramienta |
|---|---|---|
| b1b-01 | `BankTransferReceiptSubmissionEndpointIT#studentSubmitsMultipartReceipt`, `#eachMissingFieldReturns400WithItsField` (b11), `#duplicateReturns409` (b12), `#foreignInvoiceReturns404`, `#replayDoesNotStoreASecondFile` | MockMvc + Testcontainers |
| b1b-02 | `BankTransferReceiptSubmissionAuthorizationTest`: matriz rol × endpoint (ALUMNO solo `/me`; ADMINISTRATIVO y DIRECTOR `/students/{id}`; PRECEPTOR y DOCENTE 403) | MockMvc |
| b1b-03 | `PendingTransferApprovalBridgeIT#approvesThePendingPaymentWithoutCreatingAnother`, `#paysUnderReviewInvoiceAndReleasesUncoveredItems`, `#allocationSourceShowsTheTransferOperationNumber` (D-376), `#legacyReceiptWithoutPaymentStillApprovesThroughOldBridge` | Testcontainers + invariantes |
| b1b-04 | `PendingTransferRejectionBridgeIT#rejectionReleasesReviewToPendingBeforeDueDate`, `#rejectionAfterDueDateReturnsToOverdueWithOriginalDueDate` (temporal: subida 9/3, rechazo 18/3), `#rejectionSkipsItemsNoLongerUnderReview` (efectivo pagó en el medio, hasta D-261) | MutableClock + invariantes |
| b1b-05 | `ProtectedInvoiceLateFeeIT#protectedInvoiceAccruesNoLateFeeWhileUnderReview` (X8: pasa vencimiento + gracia + cierre de mes, corre el job de recargos) | MutableClock + Testcontainers |
| b1b-06 | `AdmissionReceiptLookupIT#admissionSummaryRecognizesReceiptThroughCheckoutItems` y `EnrollmentFeeRequirementServiceTest#pendingTransferItemCountsAsReceiptUnderReview` | Testcontainers |
| b1b-07 | Karate `bank-transfer-receipts.feature` | E2E API |

Sabotajes: aprobar creando un pago nuevo; no liberar en el rechazo; liberar ítems ya pagados (tiene que fallar `rejectionSkipsItemsNoLongerUnderReview`).

**Consumidores:** los de 04b1a, más `ApprovePaymentReceiptService`/`RejectPaymentReceiptService` y sus tests, `notification/PaymentReceiptAppliedToOlderDebtNotificationListener.java`, `inscribirse-a-un-curso.feature` y `documentos-y-decision-de-alta.feature` (no tienen que cambiar), `OpenApiSnapshotTest`.

**OpenAPI:** **aditivo** (2 endpoints + `invoiceIds`). Sin rotura y sin etiqueta. `POST /me/invoices/{id}/bank-transfer-receipts` sigue vivo.

#### 04b1c — Front, solicitud de curso y corte del contrato viejo

> Mockup (28-oct, en revisión): [[Alumno · Pago por transferencia]].
> Mockup de la carga por secretaría (D-270, 28-oct, en revisión): [[Administrativo · Carga de comprobante por el alumno]].

**Alcance**
- Front (textos en castellano, pasa por `ux-advisor`, Q5): `frontend/src/pages/AlumnoPagarTransferencia.jsx` y `frontend/src/hooks/useBilling.js:42-54` (`useSubirComprobante`) pasan al endpoint nuevo con monto, fecha, número, CBU o alias, titular y archivo, y selección de facturas solo en orden desde la más vencida. `frontend/src/features/enrollment/components/InscripcionWizard.jsx:128-270` pide los mismos datos para el curso. Mensajes por campo traducidos.
- `POST /me/course-enrollments` (`MeEnrollmentController.java:64-74`) recibe los datos de la transferencia y `CourseEnrollmentApplicationService.requestWithPayment` (`:96-100`) usa la operación de 04b1a.
- Se borran `POST /me/invoices/{id}/bank-transfer-receipts` (`MeInvoiceController.java:73-78`), `UploadPaymentReceiptService`/`UseCase` y `PaymentReceiptPersister`. Se actualizan `billing-legacy-classes.txt` y el almacén `c50ef057-…`, que **solo puede achicarse**, con el permiso de Gabriel o por patch como en #250.
- Migración V131: `alter table bank_transfer_receipt add constraint ck_bank_transfer_receipt_payment_required check (payment_id is not null) not valid` (los históricos quedan sin validar, D-081).

**Tests obligatorios**

| Id | Test | Herramienta |
|---|---|---|
| b1c-01 | `BankTransferReceiptForm.test.jsx`: error por campo traducido (400), duplicado (409), cargando, no deja elegir una factura salteando una más vieja (b30) | Vitest + RTL + MSW |
| b1c-02 | `InscripcionWizard.test.jsx#courseRequestSendsTransferDetails` | Vitest |
| b1c-03 | `CourseEnrollmentWithTransferReceiptIT#courseRequestCreatesPendingPaymentAndProtectsTheAdmissionInvoice`, `#courseRequestWithoutTransferDetailsReturns400` | Testcontainers |
| b1c-04 | `BankTransferReceiptPaymentRequiredMigrationTest#newReceiptWithoutPaymentIsRejectedByTheDatabase` y `#historicalReceiptsWithoutPaymentSurvive` | Testcontainers |
| b1c-05 | Karate `inscribirse-a-un-curso.feature` (líneas 52-130) con los campos nuevos | E2E API |
| b1c-06 | Verificación: `git grep "UploadPaymentReceipt\|PaymentReceiptPersister\|invoices/\${invoiceId}/bank-transfer-receipts"` → 0 en `backend/src/main` y `frontend/src` | verificación del PR |

**Consumidores y sembradores:** los tests que crean comprobantes por el camino viejo (`PaymentReceiptServiceTest`, `CourseEnrollmentApplicationServiceTest`, `CourseEnrollmentAdmissionPaymentIT`, `ProgramEnrollmentAdmissionPaymentIT`, `RegistrationFlowTest`, `InvoiceDetailOverviewTest`, `MonthlyBillingMetricsIT`) pasan a crear el comprobante con pago, porque el CHECK nuevo los rompe (lección H). Hay que correr además el front completo (lint, build, test) y probar en el navegador la subida y la inscripción a un curso.

**OpenAPI: ROTURA.** Desaparece `POST /me/invoices/{id}/bank-transfer-receipts` y `POST /me/course-enrollments` pasa a exigir partes nuevas. La etiqueta `contract-break-approved` **no** está autorizada para este paquete: es la decisión **Q4** de Gabriel.

### Preguntas abiertas para Gabriel

(Q3, sobre si las facturas que el monto declarado no cubre bloquean un segundo comprobante, quedó resuelta con el texto literal de D-260: ver «Decisiones que se resuelven con el registro».)

- **Q1 — D-320 en la subida (bloquea 04b1a: b1a-01 y b1a-07).** D-320 dice que la fecha de la transferencia tiene que coincidir con el día de subida y que, si no, el revisor rechaza. Hay un efecto que D-320 no resuelve: una transferencia de ayer **nunca** se puede aprobar, ni con un comprobante nuevo ni cargada por Secretaría, y esa plata queda sin camino.
  - (a) Aplicar D-320 ya en la subida: 400 si la fecha declarada no es hoy, y el alumno se entera en el momento. La transferencia de días anteriores sigue sin camino.
  - (b) Aplicarla solo en la revisión (D-320 literal): la subida acepta cualquier fecha ≤ hoy y el revisor rechaza después.
  - (c) Precisar D-320: se acepta una transferencia de hasta N días antes (por ejemplo 5, como D-266), para la mora cuenta igual la fecha de subida (D-243), así que el alumno no gana nada, y el revisor rechaza solo si la fecha verificada difiere de la declarada.
  - **Recomiendo (c):** con D-243 la fecha de subida ya decide la mora, así que una transferencia anterior no puede usarse para esquivar recargos, y no deja plata sin camino. Si no hay respuesta, se implementa (a), que es D-320 sin cambios.
- **Q2 — Forma del comprobante con varias facturas (bloquea 04b1b; 04b1a sigue el default).**
  - (a) Mantener `invoice_id` = factura más vieja elegida y `status` hasta 04b2, y agregar `invoiceIds` aditivo: ningún consumidor cambia de forma.
  - (b) Borrar `invoice_id`/`status` ya, como dice la spec: rompe `GET /bank-transfer-receipts` y `GET /me/bank-transfer-receipts` y el front de la bandeja.
  - (c) Un comprobante = una factura hasta V2-14: contradice D-153/D-208 con varias facturas.
  - **Recomiendo (a).**
- **Q4 — Rotura de contrato en 04b1c.**
  - (a) Autorizar `contract-break-approved` para 04b1c: se borra la subida por factura y `POST /me/course-enrollments` exige los datos de la transferencia, con el front en el mismo PR.
  - (b) Dejar la subida vieja exigiendo los campos nuevos: igual es una rotura y quedan dos rutas.
  - (c) Dejar la subida vieja sin datos hasta V2-14: viola D-267/D-081 y conserva dos caminos de cobro.
  - **Recomiendo (a).**
- **Q5 — Pantallas (proceso, no producto).** El formulario del alumno y el paso de pago del wizard ganan cinco campos. La spec dice «sin rediseño», pero la regla del repo dice que todo diseño pasa por `ux-advisor`.
  - **Recomiendo** una revisión corta de `ux-advisor` sobre los campos y los mensajes antes de lanzar 04b1c, sin mockup completo: el stepper es V2-14 (D-271).

### ¿Se puede lanzar ya?

**04b1a: sí, apenas Gabriel conteste Q1**, porque Q1 cambia una Policy y dos tests. Q2 no la bloquea: 04b1a no toca `invoice_id`/`status` y deja `invoice_id` en la factura más vieja, que sirve para cualquier respuesta de Q2. No comparte archivos de producción con #255 (descuentos) ni con #249 (baja): el único choque esperable es el conteo del registro del repo, que se recuenta al traer develop. 04b1b espera a 04b1a y Q2; 04b1c espera a 04b1b, Q4 y Q5.
