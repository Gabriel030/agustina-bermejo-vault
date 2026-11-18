---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.2
estado: implementado (verificado contra código 2026-09-04)
---

# Fase 6.2 — Pagos y allocations

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

> **Reconciliación 2026-09-04**: implementado en [PR #36](https://github.com/Gabriel030/agustina-bermejo-app/pull/36),
> apilado sobre Fase 6.1 (luego rebaseado contra `develop` tras el merge de esa
> fase). La migración real quedó como `V46` (no `V23` — la numeración corrida
> por el resto de fases intermedias del roadmap), sin cambiar nada del
> contenido descripto acá. Los tests 18 y 83 (concurrencia real con hilos)
> viven en `PaymentConcurrencyTest`, separado de `PaymentServiceTest` (que
> cubre la misma validación de forma secuencial). De paso se corrigió
> `PaymentExceedsInvoiceBalanceException`, que estaba mapeada a 400 en vez de
> 409 en `GlobalExceptionHandler` — la spec pedía 409 para ambos tests de
> concurrencia y semánticamente es un conflicto de estado, no un request mal
> formado.
>
> **Auditoría 2026-09-04 (segunda pasada, agente dedicado) — hallazgos corregidos**:
> - `PaymentReceipt` no tenía `@Version` — `aprobar()`/`reject()` concurrentes
>   sobre el mismo comprobante podían dejarlo en `REJECTED` mientras ya existía
>   un `Payment CONFIRMED` real y la `Invoice` en `PAID` detrás. Se agregó lock
>   optimista (migración `V48`) + mapeo de `ObjectOptimisticLockingFailureException`
>   a 409, con test de concurrencia real (`PaymentReceiptServiceTest`).
> - `PaymentAllocationRequest.amountApplied` no validaba signo — un monto
>   negativo pasaba el chequeo de saldo (nunca lo "supera") y corrompía el
>   saldo en silencio. Se agregó `@DecimalMin` en el DTO + chequeo defensivo en
>   `PaymentService.registerPayment` (cubre también llamadas internas, no solo
>   el camino HTTP).
> - `PaymentService.validateOwnershipIfStudent` lanzaba `NotOwnEnrollmentException`
>   (403) en vez de `InvoiceNotFoundException` (404) — inconsistente con el
>   criterio "404-no-403" que ya sigue `PaymentReceiptService` para el mismo
>   tipo de chequeo (ownership Invoice-scoped). Alineado a 404.
> - `NoActiveCollectionsPolicyException` no estaba mapeada en
>   `GlobalExceptionHandler` (500 genérico en vez de 404). Mapeada.
> - `PriceBreakdownResponse` no incluía la descripción del `PriceRevision`
>   vigente — rompía parcialmente el objetivo de "transparencia de precio"
>   (Flujo 16). Se agregó (`InvoiceQueryService.resolvePriceBreakdownDescription`,
>   best-effort ya que `Invoice` no guarda FK al `PriceRevision` que la generó).
> - `Invoice.setStatus(PAID)` se llamaba directo desde `PaymentService`, violando
>   la invariante de Aggregate Root que la cabecera de `Invoice.java` ya
>   declaraba. Se agregó `Invoice.registerPayment(...)` (el método que esa
>   cabecera prometía) y se migró el único caller.
> - Gap de test cerrado: `priceBreakdown`/`ownPriceBreakdown` no tenían ningún
>   test en todo el proyecto — `InvoiceQueryServiceTest` nuevo.

Depende de [[Fase 6.1 - Núcleo de facturación]] (`Invoice` ya existe y sabe
`getAmountDue()`/`getSaldoPendiente()`/`aplicarAjuste(...)`). Agrega la
capacidad de cobrar: un `Payment` puede saldar una o varias `Invoice` a la
vez, con el patrón contable estándar `PaymentAllocation`, y define la
política de mora (`CollectionsPolicy`) que usará el sweep de la Fase 6.3.

**No incluye** todavía: mora/suspensión/baja automática (Fase 6.3), becas
(Fase 6.4), notas de crédito reales (Fase 6.6 — acá solo se deja el punto de
extensión `CREDIT_BALANCE`), Mercado Pago real (Fase 6.9 — acá el `PaymentStatus`
ya soporta `PENDING_GATEWAY_CONFIRMATION` pero no hay integración).

> **Aviso 2026-09-04** (auditoría código vs. spec, antes de arrancar esta fase):
> `PaymentReceipt`/`PaymentAllocation`/`PaymentReceiptService` **ya existen en
> el código**, pero son un puente temporal de Épica 7 Fase 3 (autoservicio de
> inscripción con pago) — no una implementación parcial de esta fase. El
> `PaymentAllocation` actual es un stub sin FK a `Payment` (solo tiene
> `invoice_id` + `amount_applied`), y `PaymentReceiptService.aprobar()` hace
> `invoice.setStatus(PAID)` directo, sin `Payment` real. **Esta fase reemplaza
> por completo esas dos entidades y ese service** (no las extiende): al
> implementar, ajustar `PaymentAllocation` para que tenga la FK a `Payment` que
> describe este documento (hoy no la tiene) y reescribir
> `PaymentReceiptService.aprobar()`/agregar `rechazar()` para que llamen a
> `PaymentService.registrarPago` real, como pide la sección de más abajo.

## Flujos de usuario (spec funcional)

**Flujo 6 — Registrar un pago**: el Administrativo (o el propio Alumno vía
autoservicio) registra un pago contra una o varias cuotas a la vez — ej. un
pago que cubre matrícula + 5 cuotas juntas. Medio de pago: efectivo,
transferencia, tarjeta, Mercado Pago. Si el alumno fracciona con interés
desde el checkout de Mercado Pago, es una decisión suya y de Mercado Pago —
a la institución le llega igual como un pago único.

**Flujo 7 — Pago rechazado**: si un pago no se concreta (ej. tarjeta
rechazada), el Administrativo lo registra igual como rechazado, con el
motivo — queda guardado para auditoría, pero la cuota sigue pendiente.

**Flujo 16 — Transparencia de cómo se armó el precio**: el Administrativo y
el Director tienen que poder ver el desglose completo de una cuota (precio
de lista, cada beca/promoción/descuento con su nombre y quién/qué lo
generó, el recargo si corresponde, y el total final) en lenguaje entendible,
no códigos internos. El alumno ve el mismo desglose de sus propias cuotas.

### Reglas de negocio citadas en esta fase

- Un pago rechazado no cuenta como pago a ningún efecto (ni salda una cuota,
  ni cambia el estado de mora) pero queda registrado.
- Una cuota no puede quedar con saldo negativo — la suma de becas y
  descuentos nunca puede superar su monto original.
- Solo Administrativo y Director operan sobre facturación; el Alumno es
  siempre autoservicio de lectura y de pago sobre lo propio.

### Criterios de aceptación (Dado/Cuando/Entonces, spec funcional)

- Alumno paga distintas cuotas con distintos medios → cada pago refleja el
  medio real usado.
- Pago rechazado → la cuota sigue pendiente/vencida, el rechazo queda
  visible en el historial con su motivo.
- Alumno paga matrícula + 5 meses en un solo pago → las 6 cuotas quedan cada
  una individualmente en estado pagado.
- Beca 70% + descuento manual que juntos superarían el 100% → el resultado
  nunca es negativo, como máximo la cuota queda en cero.
- Dos Administrativos otorgando un descuento a la misma cuota al mismo
  tiempo → nunca se duplica el efecto ni queda un estado contradictorio.

## Entidades

### `Payment` + `PaymentAllocation` (tablas `payment`, `payment_allocation`)

```java
@Entity @Table(name = "payment")
public class Payment {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Version private Long version;
    @Column(name = "amount", nullable = false) private BigDecimal amount;
    @Enumerated(EnumType.STRING) @Column(name = "method", nullable = false) private PaymentMethod method;
    @ManyToOne(optional = false) @JoinColumn(name = "registered_by_id", nullable = false) private Person registeredBy;
    @Column(name = "paid_at", nullable = false) private LocalDateTime paidAt;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private PaymentStatus status;
    @Column(name = "rejection_reason", length = 500) private String rejectionReason;
    @Column(name = "external_reference") private String externalReference;   // id de transacción de Mercado Pago — se completa recién en Fase 6.9
    @Column(name = "card_installments") private Integer cardInstallments;   // informativo, nunca dispara lógica de facturación — decisión 66: la cantidad de cuotas de tarjeta que eligió el alumno con Mercado Pago no tiene relación con Invoice ni PaymentPlanSelection, el merchant cobra el total igual
    @Column(name = "notes", length = 500) private String notes;
    // paidAt sigue siendo "cuándo se completó el pago" (puede ser horas después de creado, si es
    // Mercado Pago esperando webhook) — createdAt/updatedAt son el rastro genérico de auditoría.
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;

    @OneToMany(mappedBy = "payment", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<PaymentAllocation> allocations;
}

@Entity @Table(name = "payment_allocation")
public class PaymentAllocation {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "payment_id", nullable = false) private Payment payment;
    @ManyToOne(optional = false) @JoinColumn(name = "invoice_id", nullable = false) private Invoice invoice;
    @Column(name = "amount_applied", nullable = false) private BigDecimal amountApplied;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // append-only, sin updatedAt
}
```

Unique `(payment_id, invoice_id)` — un pago no puede tener dos allocations
contra la misma cuota (se corrige editando el monto, no duplicando la fila).

Enum `PaymentStatus { PENDING_GATEWAY_CONFIRMATION, CONFIRMED, REJECTED }` —
el primer valor solo se usa para pagos iniciados por Mercado Pago (Fase 6.9);
en esta fase, todo pago manual (`CASH`/`TRANSFER`/`CARD`) nace directo en
`CONFIRMED` o `REJECTED`.

**Patrón de diseño usado**: un `Payment` puede saldar varias `Invoice` a la
vez mediante la tabla de asociación `PaymentAllocation` — patrón contable
estándar para "un pago cubre varios comprobantes", no inventado para este
proyecto. Resuelve, sin necesitar una `Invoice` de grano grueso, el caso
"alumno paga matrícula + 5 cuotas en un solo pago": se generan las 6 `Invoice`
reales, 1 `Payment` por el total, 6 `PaymentAllocation` que reparten ese
pago — cada `Invoice` pasa a `PAID` individualmente en cuanto sus allocations
cubren su `getAmountDue()`.

### `CollectionsPolicy` (tabla `collections_policy`)

```java
@Entity @Table(name = "collections_policy")
public class CollectionsPolicy {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "grace_period_days", nullable = false) private Integer gracePeriodDays;        // default 10
    @Column(name = "surcharge_percentage", nullable = false) private BigDecimal surchargePercentage;
    @Column(name = "suspension_after_days", nullable = false) private Integer suspensionAfterDays; // default 30 — antigüedad de la cuota OVERDUE más vieja
    @Column(name = "suspension_after_invoice_count", nullable = false) private Integer suspensionAfterInvoiceCount; // default 2 — cantidad de cuotas OVERDUE simultáneas
    @Column(name = "withdrawal_after_days", nullable = false) private Integer withdrawalAfterDays;  // default 60
    @Column(name = "withdrawal_after_invoice_count", nullable = false) private Integer withdrawalAfterInvoiceCount; // default 3
    @Column(name = "effective_from", nullable = false) private LocalDate effectiveFrom;   // desde cuándo RIGE — puede ser una fecha futura
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // cuándo se CARGÓ, distinto de effectiveFrom
}
```

**Criterio doble para suspensión/baja** (decisión del dueño del producto,
2026-09-03, revisando el estándar real de instituciones/servicios
recurrentes — colegios privados, gimnasios: "1 mes de atraso → restricción
parcial, 2 meses → corte real"): `SUSPENDED`/`WITHDRAWN_FOR_NONPAYMENT` se
disparan por **cualquiera** de dos condiciones, la que se cumpla primero —
antigüedad en días de la cuota `OVERDUE` más vieja, **o** cantidad de cuotas
`OVERDUE` simultáneas. Una sola cuota muy vieja y varias cuotas nuevas
acumuladas son dos señales distintas del mismo problema (mora real y
sostenida) y cualquiera de las dos alcanza — no hace falta que se cumplan
las dos a la vez. El detalle completo del sweep que aplica este criterio
está en [[Fase 6.3 - Mora, suspensión y baja automática]].

Resolución de vigente: mismo patrón que `PriceRevision`
(`findTopByEffectiveFromLessThanEqualOrderByEffectiveFromDesc`). Se crea y se
resuelve en esta fase; el sweep que la consume para aplicar mora real
(`gracePeriodDays`/`surchargePercentage`) es Fase 6.3, y suspensión/baja
(los 4 campos de arriba) también.

**Patrón de diseño usado**: Value Object con vigencia temporal — tercer caso
de este idioma en el dominio (junto a `PriceRevision` y `PaymentPlanSelection`,
Fase 6.1). El recargo es un % simple aplicado una sola vez al entrar en mora,
sin componer (decisión explícita del dueño del producto: "recargo porcentual
por ahora").

## Servicio de dominio

**`PaymentService`** (`@Transactional`):
```
función registrarPago(request: RegistrarPagoRequest con lista de {invoiceId, montoAplicado}, method, status, rejectionReason?, externalReference?):
    si status == REJECTED:
        payment := new Payment(amount = suma de montos, method, status = REJECTED, rejectionReason, registeredBy = actual)
        guardar sin crear ninguna PaymentAllocation, sin tocar ninguna Invoice   // pago rechazado no afecta saldo
        devolver payment
    // Lock pesimista, no solo @Version — mismo patrón que ya usa el proyecto en
    // CourseSubjectSectionRepository.findByIdForUpdate (chequeo de cupo de comisión). Sin esto,
    // dos pagos PARCIALES concurrentes podrían leer el mismo saldo "viejo" y las dos pasar la
    // validación antes de que ninguna commitee — @Version solo protege el caso de saldo completo.
    para cada {invoiceId, montoAplicado} de la request, en un orden estable (ej. por id ascendente, para evitar deadlocks entre dos requests que lockean el mismo par de invoices en orden distinto):
        invoice := invoiceRepository.findByIdForUpdate(invoiceId)   // SELECT ... FOR UPDATE
        si invoice.status in (CANCELLED, WAIVED): lanzar InvoiceNotPayableException
        si method == CREDIT_BALANCE: ver Fase 6.6 — punto de extensión, no implementado en esta fase
        si montoAplicado > invoice.getSaldoPendiente(): lanzar PaymentExceedsInvoiceBalanceException
    payment := new Payment(amount = suma, method, status = CONFIRMED, registeredBy = actual, externalReference)
    para cada {invoiceId, montoAplicado}:
        crear PaymentAllocation(payment, invoice, montoAplicado)
        si invoice.getSaldoPendiente() == 0: invoice.status = PAID; publicar InvoicePaidEvent(invoice)   // sin listener todavía — se engancha en Fase 6.8 (ARCA)
    devolver payment
```

`InvoiceAdjustment` manual (descuento puntual cargado a mano, tipo
`DISCOUNT`/`WAIVE_DEBT`) usa el mismo lock pesimista antes de llamar a
`Invoice.aplicarAjuste(...)` — dos Administrativos otorgando un descuento a la
misma cuota tienen el mismo riesgo de carrera que dos pagos parciales
simultáneos, resuelto con la misma herramienta.

**Patrón de diseño usado**: el lock pesimista explícito (`SELECT ... FOR
UPDATE` vía `findByIdForUpdate`) reemplaza la confianza exclusiva en
`@Version` — `@Version` protege el caso de dos pagos que cubren el saldo
*completo* en paralelo, pero no dos pagos *parciales* simultáneos que
individualmente no superan el saldo pero sumados sí.

## `PaymentReceipt` — comprobante subido por el Alumno (decisión 2026-09-03)

Tercer camino de confirmación de un pago, junto al registro directo por
Administrativo (arriba) y a Mercado Pago (Fase 6.9) — la diferencia es que
acá la confirmación la da una **persona** (Administración revisa), no un
webhook. El Alumno ve una `Invoice` propia con botón "Pagar", que le muestra
un alias/CBU para transferir (o, más adelante, un QR) y le permite subir un
comprobante — la cuota queda `PENDING_REVIEW`, Administración lo aprueba o
rechaza, y al aprobar se genera el `Payment` real con el mismo mecanismo de
siempre (`InvoicePaidEvent` → `FiscalInvoice`, Fase 6.8, sin cambios).

```java
public enum PaymentReceiptStatus { PENDING_REVIEW, APPROVED, REJECTED }

@Entity @Table(name = "payment_receipt")
public class PaymentReceipt {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "invoice_id", nullable = false) private Invoice invoice;   // una Invoice puntual — el Alumno paga cuota por cuota, no un grupo (a diferencia de POST /payments de Administrativo)
    @Column(name = "file_path", nullable = false) private String filePath;
    @Column(name = "uploaded_at", nullable = false) private LocalDateTime uploadedAt;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private PaymentReceiptStatus status;
    @Column(name = "rejection_reason", length = 500) private String rejectionReason;   // obligatorio al rechazar — motivo de rechazo mudo es la causa más citada de reclamos en cobro manual
    @ManyToOne @JoinColumn(name = "reviewed_by_id") private Person reviewedBy;   // null mientras PENDING_REVIEW
    @Column(name = "reviewed_at") private LocalDateTime reviewedAt;
    @ManyToOne(optional = false) @JoinColumn(name = "uploaded_by_id", nullable = false) private Person uploadedBy;   // el propio Alumno, vía CurrentStudentService — nunca un id de la URL
}
```

**`PaymentReceiptService`**:
```
función subir(invoiceId, filePath):
    invoice := invoiceRepository.findByIdForUpdate(invoiceId)   // mismo lock pesimista — evita que dos comprobantes se suban en paralelo sobre la misma cuota
    validar que invoice pertenece al alumno actual (CurrentStudentService) — 404 si no, mismo criterio 404-no-403 del resto del proyecto
    si invoice.status not in (PENDING, OVERDUE): lanzar InvoiceNotPayableException   // no se puede pagar una ya pagada, cancelada, o ya en revisión
    si paymentReceiptRepository.existsByInvoiceIdAndStatus(invoiceId, PENDING_REVIEW): lanzar PaymentReceiptAlreadyPendingException   // evita duplicados: una cuota en revisión no admite un segundo comprobante
    receipt := new PaymentReceipt(invoice, filePath, uploadedAt = now(), status = PENDING_REVIEW, uploadedBy = actual)
    devolver paymentReceiptRepository.save(receipt)

función aprobar(receiptId):
    receipt := paymentReceiptRepository.findByIdOrThrow(receiptId)
    si receipt.status != PENDING_REVIEW: lanzar InvalidPaymentReceiptStateException
    receipt.status = APPROVED; receipt.reviewedBy = actual; receipt.reviewedAt = now()
    // Reusa PaymentService.registrarPago tal cual — mismo camino que un pago cargado a mano por Administrativo,
    // method = TRANSFER (el comprobante no distingue efectivo/transferencia, siempre es "subí un archivo").
    paymentService.registrarPago(allocations = [{receipt.invoice.id, receipt.invoice.getSaldoPendiente()}], method = TRANSFER, status = CONFIRMED)

función rechazar(receiptId, motivo):
    receipt := paymentReceiptRepository.findByIdOrThrow(receiptId)
    si receipt.status != PENDING_REVIEW: lanzar InvalidPaymentReceiptStateException
    receipt.status = REJECTED; receipt.rejectionReason = motivo; receipt.reviewedBy = actual; receipt.reviewedAt = now()
    // La Invoice vuelve a estar disponible para un comprobante nuevo — reintentos ilimitados, el
    // Alumno ve el motivo y puede volver a intentar (no queda trabada en revisión para siempre).
```

**Patrón de diseño usado**: no es un patrón GoF/DDD nuevo — reutiliza
`PaymentService.registrarPago` (Aggregate Root `Invoice`/`Payment` ya
establecido) al aprobar, en vez de construir un segundo camino paralelo de
"aplicar un pago" — mismo criterio que ya usa `CREDIT_BALANCE` (Fase 6.6)
para reusar el mismo service con una fuente de "plata" distinta.

## Repositorios (agregado a lo de Fase 6.1)

- `InvoiceRepository`: se agrega `findByIdForUpdate` (`@Lock(LockModeType.PESSIMISTIC_WRITE)`).
- `InvoiceAdjustmentRepository`, `PaymentRepository`, `PaymentAllocationRepository`.
- `CollectionsPolicyRepository`: `findTopByEffectiveFromLessThanEqualOrderByEffectiveFromDesc`.
- `PaymentReceiptRepository`: `existsByInvoiceIdAndStatus`, `findByStatus(PENDING_REVIEW)` (bandeja de revisión de Administración), `findByInvoiceStudentId` (autoservicio del alumno).

## Excepciones nuevas

| Excepción | HTTP | Cuándo |
|---|---|---|
| `InvoiceNotPayableException` | 409 | se intenta pagar/ajustar una `Invoice` `CANCELLED`/`WAIVED`, o subir un comprobante sobre una que no admite pago |
| `PaymentExceedsInvoiceBalanceException` | 400 | la suma aplicada a una cuota supera su saldo pendiente |
| `AdjustmentExceedsBaseAmountException` | 400 | validación defensiva (el truncado en 0 de `getAmountDue()` ya lo cubre, pero se avisa si el ajuste intentado es absurdo, ej. descuento > 100% sin ningún otro ajuste) |
| `PaymentReceiptAlreadyPendingException` | 409 | se intenta subir un segundo comprobante sobre una `Invoice` que ya tiene uno `PENDING_REVIEW` |
| `PaymentReceiptNotFoundException` | 404 | id de comprobante inexistente |
| `InvalidPaymentReceiptStateException` | 409 | se intenta aprobar/rechazar un `PaymentReceipt` que ya no está `PENDING_REVIEW` |

## DTOs

```java
public record CreateCollectionsPolicyRequest(
        @NotNull Integer gracePeriodDays, @NotNull BigDecimal surchargePercentage,
        @NotNull Integer suspensionAfterDays, @NotNull Integer suspensionAfterInvoiceCount,
        @NotNull Integer withdrawalAfterDays, @NotNull Integer withdrawalAfterInvoiceCount) {}
public record RegistrarPagoRequest(
        @NotEmpty List<PaymentAllocationRequest> allocations, @NotNull PaymentMethod method,
        boolean rejected, String rejectionReason, String externalReference, Integer cardInstallments, String notes) {}
public record PaymentAllocationRequest(@NotNull Long invoiceId, @NotNull BigDecimal amountApplied) {}
public record PaymentResponse(
        Long id, BigDecimal amount, String method, String status, String rejectionReason,
        String registeredByName, Integer cardInstallments, LocalDateTime paidAt,
        LocalDateTime createdAt, LocalDateTime updatedAt, List<PaymentAllocationResponse> allocations) {}
public record PaymentAllocationResponse(Long invoiceId, BigDecimal amountApplied) {}
public record UploadPaymentReceiptRequest(@NotNull Long invoiceId) {}   // el archivo viaja como multipart, no en el JSON — mismo patrón que documentación de alta de alumno (DNI)
public record RejectPaymentReceiptRequest(@NotBlank String rejectionReason) {}   // obligatorio, nunca un rechazo mudo
public record PaymentReceiptResponse(
        Long id, Long invoiceId, String filePath, LocalDateTime uploadedAt, String status,
        String rejectionReason, String reviewedByName, LocalDateTime reviewedAt) {}
```

`CreateInvoiceAdjustmentRequest` (endpoint `POST /invoices/{id}/adjustments`,
ver abajo): **no está definido explícito como record en la spec técnica
original** — inferido del mismo patrón que el resto de los DTOs de ajuste:
`record CreateInvoiceAdjustmentRequest(@NotNull InvoiceAdjustmentType type,
@NotNull MonetaryAdjustmentValueRequest value, @NotBlank String reason) {}`.
Confirmar esta forma exacta con el equipo antes de implementar — es la única
inferencia de este documento que no viene de un bloque de código ya escrito
en la spec original.

## Endpoints y autorización

```
# Configuración — política de mora es una decisión del Director (decisión 2026-09-03, Épica 8 reconciliada)
POST   /collections-policy                          CreateCollectionsPolicyRequest -> 201  DIRECTOR
GET    /collections-policy/current                                                 -> 200  ADMINISTRATIVO|DIRECTOR (lectura sí, alta no)

# Pagos y ajustes
POST   /payments                                    RegistrarPagoRequest          -> 201  ADMINISTRATIVO|autoservicio alumno (solo sobre invoices propias)
POST   /invoices/{id}/adjustments               CreateInvoiceAdjustmentRequest -> 201  DIRECTOR (decisión 2026-09-03: solo el Director otorga becas/descuentos/condonaciones — Administrativo ya no puede cargar un DISCOUNT/WAIVE_DEBT directo, solo registrar pagos y emitir dentro de las reglas que el Director definió). La Invoice se lockea con findByIdForUpdate antes de aplicarAjuste, mismo criterio que un pago.
GET    /invoices/{id}/price-breakdown                                         -> 200  ADMINISTRATIVO|DIRECTOR (ver "Transparencia de precio", debajo)
GET    /me/invoices/{id}/price-breakdown                                      -> 200  autoservicio alumno

# Comprobante subido por el Alumno (decisión 2026-09-03)
POST   /me/invoices/{id}/payment-receipts           UploadPaymentReceiptRequest (multipart) -> 201  autoservicio alumno (solo sobre invoices propias)
GET    /payment-receipts?status=PENDING_REVIEW                                -> 200  ADMINISTRATIVO|DIRECTOR (bandeja de revisión)
POST   /payment-receipts/{id}/approve                                        -> 200  ADMINISTRATIVO|DIRECTOR
POST   /payment-receipts/{id}/reject                RejectPaymentReceiptRequest -> 200  ADMINISTRATIVO|DIRECTOR
```

### Transparencia de precio (`GET .../price-breakdown`)

**Pedido explícito**: todo lo que rodea la construcción de un precio tiene
que ser explicable de forma intuitiva — poder discriminar, para una cuota
puntual, exactamente cómo se llegó al monto final. No es un cálculo nuevo: es
un DTO de presentación que ordena y le pone nombre humano-legible a datos que
ya existen (`baseAmount`, cada `InvoiceAdjustment` con su
`type`/`value`/`reason`/`appliedBy`, cada `PaymentAllocation`).

```java
public record PriceBreakdownResponse(
        Long invoiceId, String feeType, String period, String priceRevisionDescription, BigDecimal baseAmount,
        List<PriceBreakdownLineResponse> adjustments,   // en el orden del pipeline: SCHOLARSHIP, PROMOTION, DISCOUNT, SURCHARGE
        BigDecimal amountDue, List<PriceBreakdownPaymentResponse> paymentsApplied, BigDecimal saldoPendiente, String status) {}
public record PriceBreakdownLineResponse(
        String type, BigDecimal amount, String humanLabel,   // ej. "Beca Juan Pérez — 30%", "Promoción: Semana del alumno", "Recargo automático"
        String source, LocalDateTime appliedAt) {}            // source: "Scholarship #42" / "Promotion #7 vía plan #12" / "Administrativo: Ana Gómez" / "Sistema (mora automática)"
public record PriceBreakdownPaymentResponse(Long paymentId, BigDecimal amount, String method, LocalDateTime paidAt) {}
```

`humanLabel`/`source` se arman en el service (no en el frontend). En esta
fase, sin becas ni promociones todavía, solo se ejercitan las líneas
`DISCOUNT` (manual, `appliedBy`/`reason` siempre presentes) y `SURCHARGE`
("Sistema (mora automática)", sin `appliedBy` humano) — las líneas
`SCHOLARSHIP`/`PROMOTION` se completan en fases 6.4/6.5 sin cambiar este DTO.

## Migración (fragmento de `V23` para esta fase)

```sql
create table payment (...);   -- incluye status con el valor PENDING_GATEWAY_CONFIRMATION, y CREDIT_BALANCE como method (el uso real de ambos es de fases posteriores, pero el enum ya nace completo)
create table payment_allocation (
    ...,
    constraint uk_payment_allocation unique (payment_id, invoice_id)
);
create unique index uk_payment_external_reference on payment (external_reference) where external_reference is not null;  -- idempotencia del webhook de Mercado Pago (se ejercita recién en Fase 6.9)
create table collections_policy (
    ...,
    suspension_after_invoice_count int not null, withdrawal_after_invoice_count int not null
);
create table payment_receipt (
    id bigint generated by default as identity,
    invoice_id bigint not null, file_path varchar(500) not null, uploaded_at timestamp(6) not null,
    status varchar(20) not null, rejection_reason varchar(500),
    reviewed_by_id bigint, reviewed_at timestamp(6), uploaded_by_id bigint not null,
    primary key (id),
    constraint fk_payment_receipt_invoice foreign key (invoice_id) references invoice,
    constraint fk_payment_receipt_reviewed_by foreign key (reviewed_by_id) references person,
    constraint fk_payment_receipt_uploaded_by foreign key (uploaded_by_id) references person
);
create unique index uk_payment_receipt_pending on payment_receipt (invoice_id) where status = 'PENDING_REVIEW';   -- una sola en revisión por Invoice a la vez

-- Timestamps y auditoría:
alter table payment add column card_installments int, add column created_at timestamp(6) not null, add column updated_at timestamp(6) not null;
alter table payment_allocation add column created_at timestamp(6) not null;
alter table collections_policy add column created_at timestamp(6) not null;

-- Seed: sin esto, el primer arranque no tiene ninguna CollectionsPolicy vigente.
-- Valores default confirmados 2026-09-03 (30/60 días O 2/3 cuotas OVERDUE simultáneas, lo que se cumpla primero).
insert into collections_policy (grace_period_days, surcharge_percentage, suspension_after_days, suspension_after_invoice_count, withdrawal_after_days, withdrawal_after_invoice_count, effective_from, created_by_id)
    values (10, 0.10, 30, 2, 60, 3, current_date, (select id from person order by id limit 1));
```

## Impacto en código existente

- **`V23__billing_and_collections.sql` inserta una `CollectionsPolicy`
  inicial** (ver seed arriba) — sin esto, `InvoiceOverdueSweepService`/
  `EnrollmentBillingComplianceSweepService` (Fase 6.3) no tendrían de dónde
  resolver `resolverVigente(hoy)` desde el primer arranque.

## Máquina de estados (`Payment`)

```mermaid
stateDiagram-v2
    [*] --> CONFIRMED: pago síncrono
    [*] --> PENDING_GATEWAY_CONFIRMATION: checkout Mercado Pago
    [*] --> REJECTED: rechazo síncrono
    PENDING_GATEWAY_CONFIRMATION --> CONFIRMED: webhook/reconciliación approved
    PENDING_GATEWAY_CONFIRMATION --> REJECTED: webhook/reconciliación rejected
    CONFIRMED --> [*]
    REJECTED --> [*]
```

| Desde | Hacia | Disparador |
|---|---|---|
| — | `CONFIRMED` | Pago síncrono (efectivo/transferencia/tarjeta/crédito) registrado directo |
| — | `PENDING_GATEWAY_CONFIRMATION` | Checkout de Mercado Pago iniciado, esperando webhook (Fase 6.9) |
| — | `REJECTED` | Pago rechazado desde el inicio (síncrono) o por webhook |
| `PENDING_GATEWAY_CONFIRMATION` | `CONFIRMED` | Webhook `approved` (o reconciliación, Fase 6.9) |
| `PENDING_GATEWAY_CONFIRMATION` | `REJECTED` | Webhook `rejected` (o reconciliación, Fase 6.9) |
| `CONFIRMED`, `REJECTED` | — | **Terminales.** Un `Payment CONFIRMED` nunca se edita para simular una devolución — eso es el `REFUND` sin diseñar todavía (pregunta abierta funcional 5), nunca una mutación de esta fila. |

## Tests

10. Transiciones de `Invoice.status`: `PENDING -> PAID` al saldar completo; intentar pagar una `Invoice CANCELLED` → 409 `InvoiceNotPayableException`; intentar pagar una `Invoice WAIVED` → 409.
12 (parcial). `alumnoPagaCuotasConDistintosMediosDePago` — 3 `Invoice`, pagadas con `CASH`, `TRANSFER` y `MERCADO_PAGO` (con `externalReference`, sin validar todavía el webhook real — eso es Fase 6.9) respectivamente. Verificar que cada `Payment` refleja el método correcto.
13. `pagoRechazadoNoAfectaElSaldoYQuedaRegistradoParaAuditoría` — `RegistrarPagoRequest(rejected=true, rejectionReason="Tarjeta rechazada")`. Verificar: `Invoice` sigue `PENDING`, `Payment.status=REJECTED` existe y aparece en el historial, ninguna `PaymentAllocation` fue creada.
14. `alumnoPagaMatrículaMásCincoMesesDeUnaGeneraSeisInvoicesUnPaymentSeisAllocations` — verificar exactamente 6 `Invoice` en `PAID`, 1 `Payment`, 6 `PaymentAllocation`, cada `Invoice.getSaldoPendiente() == 0`.
18. `dosAdministrativosRegistrandoPagoSobreLaMismaCuotaEnParaleloNoDuplicaElSaldo` — mismo patrón que `EnrollmentConcurrencyTest` ya existente (`@Version` en `Invoice`/`Payment`): dos transacciones concurrentes intentando pagar el saldo completo de la misma `Invoice` — una gana, la otra falla por optimistic locking (409) en vez de sobre-pagar.
19. `ajusteQueSuperaElCienPorCientoDelMontoNuncaDejaSaldoNegativo` — un `InvoiceAdjustment(DISCOUNT)` puntual que por sí solo (o combinado con otro) supere el 100% del `baseAmount`. Verificar `getAmountDue() == 0`, nunca negativo.
70. `políticaDeCobranzaConVigenciaFuturaNoAfectaElPresente` — cargar una `CollectionsPolicy` con `effectiveFrom` = dentro de un mes → el sweep de hoy (Fase 6.3) sigue usando la política actual sin cambios; el test de esta fase se limita a `CollectionsPolicyRepository.resolverVigente` devolviendo la correcta.
83. `dosPagosParcialesConcurrentesNoSobrepasanElSaldo` — `Invoice` con saldo $1.000; dos transacciones concurrentes intentan aplicar $600 cada una (ninguna supera el saldo individualmente) → con `findByIdForUpdate`, la segunda transacción espera a que la primera libere el lock, relee el saldo actualizado ($400 restante) y rechaza con `PaymentExceedsInvoiceBalanceException` en vez de dejar el saldo en -$200.

**`PaymentReceipt` (decisión 2026-09-03, nuevos)**:
140. `alumnoSubeComprobanteYLaCuotaQuedaPendienteDeRevisión` — Alumno sube un `PaymentReceipt` sobre una `Invoice PENDING` propia → `status=PENDING_REVIEW`, la `Invoice` sigue `PENDING` (no se da por pagada hasta la aprobación).
141. `alumnoNoPuedeSubirUnSegundoComprobanteMientrasElPrimeroEstáEnRevisión` — con un `PaymentReceipt PENDING_REVIEW` ya existente sobre una `Invoice` → subir uno nuevo sobre la misma → 409 `PaymentReceiptAlreadyPendingException`.
142. `administraciónApruebaElComprobanteYGeneraElPagoReal` — `POST /payment-receipts/{id}/approve` sobre uno `PENDING_REVIEW` → `PaymentReceipt.status=APPROVED`, se crea un `Payment(method=TRANSFER, status=CONFIRMED)` real vía `PaymentService.registrarPago`, la `Invoice` pasa a `PAID` (o `PARTIALLY_PAID` si el saldo no se cubría entero), se dispara `InvoicePaidEvent` igual que cualquier otro pago.
143. `administraciónRechazaElComprobanteConMotivoYElAlumnoPuedeReintentar` — `POST /payment-receipts/{id}/reject` con motivo → `PaymentReceipt.status=REJECTED`, `rejectionReason` visible; el Alumno puede subir un `PaymentReceipt` nuevo sobre la misma `Invoice` sin límite de reintentos (la que rechazó ya no está `PENDING_REVIEW`, no bloquea el índice único).
144. `unAlumnoSoloVeYSubeComprobantesDeSusPropiasInvoices` — intentar `POST /me/invoices/{id}/payment-receipts` sobre una `Invoice` de otro alumno → 404 (mismo criterio 404-no-403 del resto del proyecto).
145. `subirComprobanteSobreUnaInvoiceYaPagadaOCanceladaSeRechaza` — `Invoice PAID`/`CANCELLED`/`WAIVED` → 409 `InvoiceNotPayableException` al intentar subir un comprobante.

Los tests de mora/suspensión (6-9), becas (11), promociones, suscripción
(17), curso-vía-suscripción (22), comprobante fiscal (23), y el resto de la
concurrencia con lock pesimista (puntos 14 en adelante de la auditoría) se
migran a sus fases correspondientes.

## Verificación

- [x] Migración corre limpia (`V46`, ver reconciliación arriba).
- [x] `PaymentService.registerPayment` usa lock pesimista (`findByIdForUpdate`),
      no solo `@Version` — tests 18 y 83 en verde bajo carga concurrente real
      con hilos (`PaymentConcurrencyTest`), no solo secuencial.
- [x] Un pago que cubre exactamente el saldo pendiente deja la `Invoice` en
      `PAID`; uno parcial la deja `PENDING` con `getRemainingBalance()` actualizado.
- [x] `price-breakdown` refleja `DISCOUNT`/`SURCHARGE` correctamente (las
      líneas `SCHOLARSHIP`/`PROMOTION` quedan vacías hasta fases 6.4/6.5).
- [x] `PaymentReceipt` aprobado genera un `Payment` real por el mismo camino
      que el registro manual — sin lógica duplicada.
- [x] Solo puede existir un `PaymentReceipt PENDING_REVIEW` por `Invoice` a
      la vez (constraint de DB + excepción de dominio).
- [x] Tests 140-145 en verde.
