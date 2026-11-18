---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-01 — Factura, líneas, estados y cuenta corriente

Fase del [[Propuesta - Motor de facturación v2]] (§14). Construye el **modelo** del motor nuevo: la factura con renglones y descuentos, sus dos máquinas de estado persistidas con historial, y la cuenta corriente del alumno con movimientos inmutables y lock por cuenta. **No** emite, cobra ni imputa nada desde un flujo de usuario: eso lo hacen V2-02 (emisión), V2-03 (imputación y notas), V2-04 (pagos) y V2-09 (mora) llamando a los métodos que esta fase deja.

Obligatorios: [[Arquitectura y patrones - Motor de facturación v2]] (cuatro lugares de validación, paquetes con el subdominio primero, pipeline de cuatro etapas, ArchUnit) y [[Estrategia de pruebas - Motor de facturación v2]] (matriz por categoría, invariantes, PIT 90 %, jqwik, `@Tag("D-xxx")`, catálogo vivo). Esta fase los cita; no los repite.

Código citado: `origin/develop` `b4fbe2d`, rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo que digan otra cosa.

## Entregas

Se corta en dos PR porque la estimación completa (~530k) supera el límite de ~450k por agente. El corte sigue la dependencia real: el esquema completo y la factura primero; la cuenta corriente, que referencia facturas emitidas, después.

| Entrega | Qué es | Migración | Depende de | Estimación (sin medir) |
|---|---|---|---|---|
| **V2-01a** Esquema v2, factura y máquinas de estado | Migración completa del modelo (seis tablas nuevas + la tabla vieja renombrada a `legacy_invoice`), `Invoice` + `InvoiceLine` + `InvoiceDiscount` + `InvoiceAmounts` + `InvoiceStatusChange`, `StateTransitionTable` genérica, las dos máquinas, `InvoiceFactory`, `charge_key`, entidad `StudentCurrentAccount` sin movimientos (solo apertura), convivencia con el código viejo, reglas ArchUnit 9 y 10, `StateTransitionCoverageTest`, sección 3 del catálogo | V91 | V2-00a mergeada | ~300k |
| **V2-01b** Cuenta corriente | `CurrentAccountEntry`, `CurrentAccountBalance`, métodos `record…` del agregado, `StudentCurrentAccountService` (puerto del subdominio con lock pesimista), invariantes I-01, I-02 e I-19 en `BillingInvariantChecker`, propiedades jqwik sobre secuencias de operaciones, tests de concurrencia reales del lock, reglas ArchUnit 11 y 12 | ninguna (si hace falta un ajuste de DDL, siguiente libre) | V2-01a y V2-00c mergeadas | ~230k |

## Depende de

- **V2-00a** (registro en el repo y `BillingDecisionCoverageTest`, `NonNegativeMoney` en `shared/domain/`, jqwik, perfil PIT `mutation` con umbral 90 %, `@PolicyRule`, `ArchitectureRules` con `V2_BILLING_PACKAGES` y las reglas 1 a 9 de V2-00a, `BillingInvariantChecker`, `PolicyCatalogTest`). En la rama `refactor/fase-v2-00a-quality-infrastructure` (`07cee8c`, todavía sin merge) `NonNegativeMoney` es `@Embeddable record NonNegativeMoney(@Embedded Money value)`: el mapeo de columnas de esta fase usa `@AttributeOverride(name = "value.amount", …)` y `"value.currency"` sobre esa forma; si al mergear V2-00a la forma cambió, se ajusta el mapeo, no el esquema.
- **V2-00c** (solo V2-01b): la interfaz `BillingOperation<C, R>` (la usan las reglas ArchUnit 12a y 12c) y el contrato `domainEventsOf(context, result)` por el que las operaciones de V2-02 en adelante publican los eventos que esta fase deja registrados en el agregado. Si V2-00c cambia el transporte de eventos (Outbox propio o el registro de publicaciones de Spring Modulith, que está en revisión en el tablero), V2-01 no cambia: el agregado solo acumula eventos y los entrega con `pullRecordedDomainEvents()`.
- **18.13a** mergeada (#154): `ChargeIssuer` y el modelo viejo, que siguen vivos durante esta fase (ver "Convivencia").
- **18.12a**: `MutableClock` (`backend/src/test/java/com/red_escuela/backend/shared/time/MutableClock.java`) y `ApplicationTime` (`shared/time/ApplicationTime.java:10-23`, reloj reemplazable).

**Lo que esta fase completa de fases anteriores:**
- La máquina de estados de la factura que 18.13b declaró sobre el enum de cinco valores y nunca implementó (D-051 queda `parcial (V2-01)` desde V2-00a, "falta la máquina de estados"). Se implementa sobre el modelo nuevo; la de 18.13b se descarta (propuesta §10).
- `StateTransitionTable` y la sección 3 del catálogo vivo, que V2-00 dejó explícitamente para V2-01.
- Los `CHECK (>= 0)` de V88 cubren hoy las columnas viejas; las entidades nuevas nacen con `NonNegativeMoney` y sus `CHECK` (D-171).

**Queda sin resolver al terminar V2-01** (y quién lo retoma):
- Nadie emite facturas del modelo nuevo: el emisor (`ChargeIssuer`), los planificadores, las lecturas y los DTO siguen sobre `legacy_invoice`. **V2-02** pasa la emisión al modelo nuevo, aplica los renombres de §3.3 y migra los tests que usan la `Invoice` vieja.
- `PaymentAllocation`, imputación a la más vencida, `CreditNote`, cancelación por nota total y eliminación de `WAIVED` y de la condonación del código viejo: **V2-03**. Esta fase deja las transiciones y los movimientos que esas operaciones usan.
- `Payment`, comprobante (`BankTransferReceipt`), contracargo y devolución: **V2-04**. Las columnas `payment_id`, `credit_note_id` y `refund_id` de `current_account_entry` nacen sin FK; cada fase agrega la suya al crear su tabla.
- `invoice_discount.student_discount_id` nace **nullable y sin FK** porque `student_discount` no existe hasta **V2-07**, que agrega la FK y el `NOT NULL` (ver "Preguntas abiertas", Q5).
- Las Policies del momento `INVOICE_ISSUING` (`InvoiceTotalNotNegativePolicy`, `DiscountNotGreaterThanLineAmountPolicy`, `ChargeKeyNotAlreadyUsedPolicy`, `ZeroTotalInvoiceIsPaidPolicy` como regla con nombre) entran con la operación `ISSUE_INVOICE` en **V2-02**. En V2-01 la misma regla vive como invariante del agregado y `CHECK` de la base (lugares (a) y (d) de Arquitectura §2), que son la última barrera.
- Re-emitir un cargo después de cancelar su factura por error de facturación: la propuesta (§4.3) dice que una factura emitida **nunca** libera su `charge_key`, así que la factura corregida necesita otra clave (o una regla de liberación al cancelar). Lo define **V2-03**, que implementa la cancelación; V2-01 no libera claves al pasar a `CANCELLED`.
- El paso nocturno `CONSISTENCY_CHECK` de producción es **V2-11a**; esta fase deja sus consultas como invariantes de test en `BillingInvariantChecker`.
- La factura de admisión que se emite antes de que exista la inscripción y se "engancha" después (`Invoice.attachToEnrollment`, `billing/entity/Invoice.java:140-161`, usado en `billing/service/ProgramEnrollmentBillingSetup.java:30` y `billing/usecase/paymentreceipt/ApprovePaymentReceiptService.java:89`) no tiene equivalente en el modelo nuevo: un renglón emitido es inmutable. **V2-02** decide cómo se referencia la inscripción de un ingresante (la cuenta corriente sí existe desde la solicitud: el alumno está en el comando, `enrollment/usecase/programenrollmentapplication/RequestProgramEnrollmentApplicationService.java:60`).

## Decisiones que implementa

Columna Implementación = valor que el PR deja en `docs/billing/decision-registry.md` (D-170). Cada una tiene al menos un test con su `@Tag` (sección Tests).

| ID | Qué hace esta fase | Implementación al mergear |
|---|---|---|
| D-144 | Cuenta corriente por moneda; movimientos inmutables débito/crédito con monto positivo; saldo = Σ créditos − Σ débitos guardado como monto ≥ 0 + lado; saldo corrido por movimiento; lock por cuenta; reversión como débito que compensa | `parcial (V2-03)`: falta la imputación (`PaymentAllocation`) y su efecto en `unallocated_credit_amount` |
| D-145 | Una cuenta por alumno y moneda (`unique (student_id, currency)`), que consolida carrera, cursos y cargos sueltos | `parcial (V2-14)`: el extracto filtrable por inscripción es de V2-14/V2-15 |
| D-136 | Sin pago parcial: no existe `PARTIALLY_PAID`; `CHECK paid_amount = 0 or outstanding_amount = 0`; `allocateFullInvoicePayment` rechaza un monto distinto del saldo | `parcial (V2-04)`: el código viejo todavía imputa parcial (`billing/usecase/payment/RegisterPaymentService.java:90-106`) hasta que V2-04 lo reemplaza |
| D-139 | El dinero que no cubre una factura completa acredita la cuenta (sube el crédito sin imputar) y la factura no cambia | `parcial (V2-03)` |
| D-165 | Estado de cobro sin `WAIVED` (`PENDING`, `PAYMENT_UNDER_REVIEW`, `PAID`, `OVERDUE`, `CANCELLED`); ningún evento de condonación en la máquina | `parcial (V2-03)`: `WAIVED` sigue en `billing/entity/InvoiceStatus.java:4` y en la condonación vieja hasta V2-03 |
| D-127 | `CANCELLED` solo por una nota de crédito de cancelación por el total impago; no hay método `cancel` | `parcial (V2-03)` |
| D-091 | Una factura `PAID` no se cancela; lo emitido no se ajusta | `parcial (V2-03)` |
| D-150 | Factura emitida con total 0 → `PAID` automática, sin imputaciones | `parcial (V2-07)`: la beca del 100 % que produce el total 0 llega con los descuentos |
| D-167 | Nota de crédito que deja una factura impaga en 0 sin ser de cancelación → `PAID` | `parcial (V2-03)` |
| D-153 | `PAYMENT_UNDER_REVIEW` no admite el evento de vencimiento | `parcial (V2-04)`: el comprobante con fecha y la elección en orden llegan con los pagos |
| D-154 | Comprobante rechazado: la factura vuelve a `PENDING` o pasa a `OVERDUE` según el vencimiento **original** | `parcial (V2-04)` |
| D-094 | Reversión de una imputación: la factura vuelve a `PENDING`/`OVERDUE` según el vencimiento original; el movimiento de reversión compensa al crédito y nunca lo edita | `parcial (V2-04)` |
| D-142 | La máquina de cobro no tiene ningún evento de baja: una baja no puede cambiar el estado de cobro | `parcial (V2-03)` (el código viejo condona en la baja) |
| D-075 | Renglones positivos, descuento como objeto con base, monto positivo y "cuota N de M", total = Σ renglones − Σ descuentos ≥ 0 | `parcial (V2-07)` |
| D-099 | Total de la factura = suma de renglones y descuentos ya redondeados a 2 decimales | `implementada` (suma cobertura) |
| D-171 | Toda entidad nueva persiste montos con `NonNegativeMoney` y cada columna lleva `CHECK (>= 0)` | `implementada` (V2-00a; suma cobertura) |
| D-097, D-098 | Factura, renglones, descuentos y movimientos en la moneda de la cuenta, forzado por FK compuestas `(id, currency)` | `implementada` (suma cobertura) |
| D-084 | Una factura por inscripción y concepto: un renglón por factura salvo la de pago anual, todos de la misma inscripción | `parcial (V2-02)` |
| D-009, D-021 | Idempotencia por `charge_key` con índice único parcial (solo claves no liberadas) | `implementada` en el modelo nuevo; la emisión la usa desde V2-02 |
| D-036 | Desde `ISSUED` no hay método que cambie número, fechas, renglones, descuentos ni datos del alumno; columnas de renglones `updatable = false` | `implementada` (suma cobertura) |
| D-057 | `due_date >= issue_date` en el agregado y en un `CHECK` | `implementada` (suma cobertura) |
| D-060, D-140 | Nota de débito = `Invoice` con `document_type = DEBIT_NOTE`, `invoice_type = LATE_FEE` y factura de origen obligatoria de la misma cuenta; se paga completa con la misma máquina | `parcial (V2-09)` |
| D-159 | El crédito libre de una nota de crédito queda a favor en la cuenta (sube el crédito sin imputar) | `parcial (V2-03)` |
| D-051 | Máquina de estados declarativa sin setters, reglas ArchUnit 9 a 12, catálogo con la sección de máquinas | `parcial (V2-02)`: "toda factura sale de un único emisor" sigue sobre `ChargeIssuer` hasta V2-02 |
| D-173 | `billing.invoice` y `billing.account` nacen con el subdominio primero | `parcial (V2-02)` (sin cambio) |
| D-056 | Tablas de facturación recreadas sin columnas por historia (sin `LEGACY`); el seed se regenera en V2-13 | `no aplica` (sin test; ver Convivencia) |

Decisiones que esta fase **no** toca aunque nombren la factura: D-128/D-089/D-134/D-138 (orden de imputación, V2-03), D-133 (reemplazada por D-153 y D-154), D-137 y D-064 (reemplazadas; se testea D-165), D-143 (reemplazada por D-165), D-146 (mora por facturas vencidas, V2-09).

---

## Flujos (spec funcional)

Esta fase no agrega pantallas ni endpoints. Sus "usuarios" son las operaciones de las fases siguientes; los flujos describen el comportamiento del negocio que el modelo garantiza, con criterios verificables a nivel de agregado y de base.

### F1. La cuenta corriente explica cada peso (D-144, D-145, D-139, D-159)

Cada alumno tiene una cuenta por moneda. Cada hecho económico agrega un movimiento que nunca se edita ni se borra; el saldo y el saldo corrido salen de los movimientos.

- **Dado** la cuenta ARS de un alumno en 0, **cuando** se registra el débito de una factura emitida de 550.000,00, **entonces** el saldo es 550.000,00 `OWES` (−550.000 con signo) y el movimiento 1 tiene saldo corrido 550.000,00 `OWES`.
- **Cuando** se registra el débito de una nota de débito de 50.000,00 y el de una matrícula de 500.000,00, **entonces** el saldo es 1.100.000,00 `OWES` y los saldos corridos son 600.000,00 y 1.100.000,00 `OWES`.
- **Cuando** se registra un crédito de pago de 1.200.000,00, **entonces** el saldo es 100.000,00 `IN_FAVOR` y el crédito sin imputar es 1.200.000,00 (la imputación que lo baja es de V2-03).
- **Cuando** se revierte ese pago, **entonces** se agrega un débito de 1.200.000,00 con `compensates_entry_id` = el crédito, el crédito original no cambia, el saldo vuelve a 1.100.000,00 `OWES` y el crédito sin imputar a 0. Un segundo intento de revertir el mismo crédito se rechaza (único `compensates_entry_id`).
- **Dado** un alumno con una carrera y un curso en ARS y un curso en USD, **entonces** tiene exactamente dos cuentas (ARS y USD); las facturas de la carrera y del curso ARS debitan la misma cuenta ARS.
- **Dado** una cuota de 80.000,00 emitida y un pago de 30.000,00, **cuando** se registra el crédito, **entonces** el crédito sin imputar es 30.000,00, el saldo es 50.000,00 `OWES` y la factura sigue `PENDING` con saldo 80.000,00 (D-136, D-139).
- **Dado** una nota de crédito de 40.000,00 con 0 aplicado a la factura y 40.000,00 de crédito libre, **cuando** se registra, **entonces** el crédito sin imputar sube 40.000,00 y el saldo baja la deuda en 40.000,00 (D-159).

### F2. Ciclo de vida del documento (§6.1 de la propuesta, D-036, D-057)

Una factura nace borrador, se emite o se descarta. Un borrador se puede rearmar; un documento emitido no cambia nunca.

- **Dado** un borrador de cuota mensual con un renglón de 80.000,00, **cuando** se emite el 3 de marzo con vencimiento el 13, **entonces** queda `ISSUED`, con número, fecha de emisión, vencimiento y datos del alumno congelados, estado de cobro `PENDING` y dos filas de historial (documento `DRAFT → ISSUED`, cobro `∅ → PENDING`).
- **Cuando** se intenta agregar un renglón o un descuento a la factura emitida, **entonces** 409 `ISSUED_INVOICE_CANNOT_BE_MODIFIED` y no cambia nada.
- **Dado** un borrador, **cuando** se pide emitirlo con vencimiento anterior a la emisión, **entonces** 409 `DUE_DATE_BEFORE_ISSUE_DATE` (D-057) y sigue `DRAFT`.
- **Dado** un borrador descartado, **entonces** queda `DISCARDED` con motivo, sus `charge_key` quedan liberadas y otro borrador puede usar la misma clave; un documento emitido nunca libera la suya.

### F3. Ciclo de cobro sin pagos parciales ni condonación (§6.2 de la propuesta)

El estado de cobro solo existe desde la emisión, se guarda, y solo lo cambia la máquina ante un evento con nombre. Cada cambio deja historial.

- **Dado** una cuota de 80.000,00 `PENDING`, **cuando** se imputa 30.000,00, **entonces** 409 `PARTIAL_PAYMENT_NOT_ALLOWED` y nada cambia (D-136); **cuando** se imputa 80.000,00, **entonces** `PAID`, pagado 80.000,00, pendiente 0.
- **Dado** una cuota `PAYMENT_UNDER_REVIEW`, **cuando** llega el evento de vencimiento, **entonces** 409 `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` y sigue en revisión (D-153).
- **Dado** una cuota en revisión que vence el 10 de marzo con gracia 0, **cuando** se rechaza el comprobante el 10 de marzo, **entonces** `PENDING`; **cuando** se rechaza el 11, **entonces** `OVERDUE` (D-154).
- **Dado** una cuota `PAID` por imputación que vencía el 10 de marzo, **cuando** se revierte la imputación el 20, **entonces** `OVERDUE` con pagado 0 y pendiente 80.000,00 (D-094).
- **Dado** una cuota `PENDING` de 80.000,00 sin pagos, **cuando** se aplica una nota de cancelación por 80.000,00, **entonces** `CANCELLED`, acreditado 80.000,00, renglones y total intactos; **cuando** la nota de cancelación es por 30.000,00, **entonces** 409 `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` (D-127).
- **Dado** la misma cuota, **cuando** se aplica una nota de reducción de deuda (beca retroactiva) por 80.000,00, **entonces** `PAID` sin imputaciones (D-167); por 30.000,00, **entonces** sigue `PENDING` con pendiente 50.000,00.
- **Dado** una cuota `PAID`, **cuando** se intenta una nota de cancelación, **entonces** 409 (D-091).
- **Dado** un borrador con un renglón de 80.000,00 y un descuento de 80.000,00, **cuando** se emite, **entonces** total 0 y estado de cobro `PAID` directo, sin imputaciones (D-150).
- No existe ningún evento que lleve a `WAIVED` ni a `PARTIALLY_PAID`, ni ningún evento de baja (D-165, D-136, D-142).

### F4. Un cargo, una factura (D-009, D-021, D-084)

- **Dado** un renglón no liberado con `charge_key = PE:123:MONTHLY_INSTALLMENT:2027-03`, **cuando** dos transacciones simultáneas guardan borradores con la misma clave, **entonces** queda uno y la otra recibe `DataIntegrityViolationException` (409 por el handler existente), nunca 500.
- **Dado** una factura de cuota mensual, **cuando** se intenta agregar un segundo renglón o un renglón de otra inscripción, **entonces** 409 (`INVOICE_LINE_NOT_ALLOWED_FOR_INVOICE_TYPE` / `INVOICE_LINES_ENROLLMENT_MISMATCH`).

---

## Patrón de diseño usado

- **Aggregate Root con método de fábrica** (`Invoice`, `StudentCurrentAccount`), DDD táctico. Todo cambio entra por un método con nombre de acción + objeto (D-163); no hay setters públicos (regla ArchUnit 4 de V2-00a). La factura y la cuenta son **agregados distintos**: la factura no conoce la cuenta (solo guarda `studentCurrentAccountId` y `currency`) y la cuenta recibe la factura emitida para registrar su débito. Así no hay ciclo de paquetes `billing.invoice ↔ billing.account` (lo exige la modularización de la Fase 3) y una transacción de dinero bloquea **una** fila (la cuenta), no N facturas.
- **State con tabla de transiciones declarativa** (`StateTransitionTable<S, E>`, nueva en `shared/domain/statemachine/`), elegido en Arquitectura §3 sobre "una clase por estado". La tabla es una función pura `(estado, evento) → estado`; los **destinos que dependen de una fecha** (comprobante rechazado, reversión) no se resuelven dentro de la tabla: el agregado traduce los hechos a un **evento ya resuelto** (`…_BEFORE_DUE_DATE_PASSED` / `…_AFTER_DUE_DATE_PASSED`). Por eso el test exhaustivo estado × evento sigue siendo una tabla literal sin condiciones, y `StateTransitionCoverageTest` puede verificarla contra los enums.
- **Value Objects**: `InvoiceAmounts` (los seis importes y sus fórmulas), `CurrentAccountBalance` (monto ≥ 0 + lado), `InvoiceNumber`, `StudentSnapshot`, `StatusChangeActor`, `InvoiceCreditNoteApplication`. Reutiliza `NonNegativeMoney` (V2-00a) para todo monto persistido y `Money` para restas intermedias.
- **Factory** (`InvoiceFactory`, un método por `InvoiceType`): el único lugar que crea borradores (regla ArchUnit 9). En V2-01 recibe cargos ya calculados; V2-02 la alimenta desde los planificadores.
- **Registro de solo agregado** para la cuenta corriente (Arquitectura §3): `CurrentAccountEntry` es `@Immutable`, su repositorio no expone `delete` ni `@Modifying`, y la base lo impide con un trigger. Se evita la palabra "ledger".
- **Puerto del subdominio** (`StudentCurrentAccountService`): otro subdominio nunca usa los repositorios de `billing.account` (regla ArchUnit 3); va por este servicio, que además verifica que la cuenta esté bloqueada en la transacción.
- **Domain Events** registrados en el agregado y entregados por `pullRecordedDomainEvents()`; los publica el pipeline de V2-00c cuando una operación los devuelve en `domainEventsOf`. Se descarta `AbstractAggregateRoot` de Spring Data porque publica en el `save`, por fuera del pipeline.
- Alternativa descartada para la convivencia: tablas nuevas con nombre provisorio (`invoice_v2`) y renombrarlas en V2-02. Obligaría a dos migraciones y a cambiar el mapeo del modelo nuevo; se prefiere que el modelo nuevo nazca con sus nombres finales y que lo viejo cargue el prefijo `legacy_` hasta morir.

---

## Diseño técnico

### Paquetes (D-173)

```
shared/domain/statemachine/   StateTransitionTable, StateTransitionRow, StatusChangeActor
billing/invoice/
  domain/       Invoice, InvoiceLine, InvoiceDiscount, InvoiceAmounts, InvoiceStatusChange, InvoiceFactory,
                InvoiceNumber, StudentSnapshot, InvoiceCreditNoteApplication, InvoiceLineCredit,
                InvoiceDraftHeader, InvoiceLineDraft, InvoiceDiscountDraft,
                InvoiceDocumentType, InvoiceType, FeeType, InvoiceIssuingReason, DiscountType,
                InvoiceDocumentStatus, InvoicePaymentStatus, InvoiceDocumentEvent, InvoicePaymentEvent,
                InvoiceStatusKind, CreditNoteApplicationKind,
                InvoiceDocumentStatusStateMachine, InvoicePaymentStatusStateMachine
  domain/event/ InvoiceIssuedEvent, InvoicePaidEvent, InvoiceMarkedAsOverdueEvent,
                InvoicePaymentReversedEvent, InvoiceCancelledEvent, InvoiceDiscardedEvent
  repository/   InvoiceRepository
  service/      InvoiceNumberGenerator
  exception/    ver "Excepciones"
billing/account/
  domain/       StudentCurrentAccount, CurrentAccountEntry, CurrentAccountBalance,
                CurrentAccountEntryDirection, CurrentAccountEntryType, CurrentAccountBalanceSide
  repository/   StudentCurrentAccountRepository, CurrentAccountEntryRepository
  service/      StudentCurrentAccountService
  exception/    ver "Excepciones"
```

`FeeType` del paquete nuevo es un enum **distinto** del viejo `billing/entity/FeeType.java:4-5` (`RECURRING_FEE`, `EXAM_RIGHT`, `DEGREE_ISSUANCE`, `SUBSCRIPTION_FEE`…): nace con los nombres del glosario. Conviven dos enums con el mismo nombre simple en paquetes distintos hasta V2-02, que borra el viejo; la regla ArchUnit 14 (abajo) impide que el código nuevo importe el viejo por error.

### Enums

| Enum | Valores | Nota |
|---|---|---|
| `InvoiceDocumentType` | `INVOICE`, `DEBIT_NOTE` | glosario "clase de documento" |
| `InvoiceType` | `MONTHLY_INSTALLMENT`, `ANNUAL_UPFRONT`, `ENROLLMENT_FEE`, `EXAM_FEE`, `RETAKEN_SUBJECT_FEE`, `DEGREE_ISSUANCE_FEE`, `ADMINISTRATIVE_FEE`, `LATE_FEE` | glosario §3.2 |
| `FeeType` (tipo de cargo del renglón) | `MONTHLY_INSTALLMENT`, `ENROLLMENT_FEE`, `EXAM_FEE`, `RETAKEN_SUBJECT_FEE`, `DEGREE_ISSUANCE_FEE`, `ADMINISTRATIVE_FEE`, `LATE_FEE` | `SUBSCRIPTION_FEE` del enum viejo no tiene término en el glosario y no se traslada; V2-02 confirma que nadie la emite (hoy solo aparece en conjuntos de tipos: `billing/issuing/IssuanceContextLoader.java:21`, `billing/issuing/policy/ReasonFeeTypePolicy.java:13`) |
| `InvoiceIssuingReason` | `MONTHLY_JOB`, `CATCH_UP`, `PLAN_SELECTION`, `REACTIVATION`, `ENROLLMENT_FEE_ON_DEMAND`, `CONFIGURATION_CHANGE`, `ANNUAL_UPFRONT_PAYMENT`, `ADMISSION`, `COURSE_MONTHLY`, `COURSE_ADMISSION`, `AD_HOC`, `LATE_FEE` | los de `billing/entity/IssueReason.java:4-5` sin `LEGACY` (P20/D-056), `UPFRONT` con el nombre de §6.1 y `LATE_FEE` para la nota de débito. V2-02 puede renombrar valores en el mismo PR que cambia el `CHECK` (la tabla sigue vacía hasta entonces) |
| `DiscountType` | `SCHOLARSHIP`, `PROMOTION`, `ANNUAL_UPFRONT`, `COHORT_ENTRY`, `MANUAL` | tipos de `DiscountDefinition` (§4.1); se copia en el descuento aplicado para el extracto |
| `InvoiceDocumentStatus` | `DRAFT`, `AWAITING_PAYMENT`, `ISSUED`, `DISCARDED` | |
| `InvoicePaymentStatus` | `PENDING`, `PAYMENT_UNDER_REVIEW`, `PAID`, `OVERDUE`, `CANCELLED` | sin `PARTIALLY_PAID` (D-136) ni `WAIVED` (D-165) |
| `InvoiceStatusKind` | `DOCUMENT`, `PAYMENT` | columna `status_kind` del historial |
| `CreditNoteApplicationKind` | `CANCELLATION`, `DEBT_REDUCTION` | V2-03 traduce `CreditNoteReason`: `CANCELLATION`, `BILLING_ERROR`, `LATE_FEE_ANNULMENT` por el total impago → `CANCELLATION`; el resto (y cualquier nota parcial) → `DEBT_REDUCTION` |
| `CurrentAccountEntryDirection` | `DEBIT`, `CREDIT` | |
| `CurrentAccountEntryType` | `INVOICE_ISSUED`, `DEBIT_NOTE_ISSUED`, `PAYMENT_RECEIVED`, `CREDIT_NOTE_ISSUED`, `PAYMENT_REVERSED`, `REFUND_PAID` | dirección fija por tipo: los dos `…_ISSUED` de factura, `PAYMENT_REVERSED` y `REFUND_PAID` son `DEBIT`; `PAYMENT_RECEIVED` y `CREDIT_NOTE_ISSUED`, `CREDIT` |
| `CurrentAccountBalanceSide` | `OWES`, `ZERO`, `IN_FAVOR` | |

### `StateTransitionTable` (shared)

```java
public final class StateTransitionTable<S extends Enum<S>, E extends Enum<E>> {
    public static <S extends Enum<S>, E extends Enum<E>> Builder<S, E> forStatesAndEvents(Class<S> states, Class<E> events) { ... }
    public Optional<S> findTargetStateFor(S fromState, E event) { ... }
    public Set<StateTransitionRow<S, E>> listAllowedTransitions() { ... }
    public Class<S> stateType() { ... }
    public Class<E> eventType() { ... }

    public static final class Builder<S extends Enum<S>, E extends Enum<E>> {
        public Builder<S, E> allowInitialTransition(E event, S toState) { ... }
        public Builder<S, E> allowTransition(S fromState, E event, S toState) { ... }
        public StateTransitionTable<S, E> buildTransitionTable() { ... }
    }
}

public record StateTransitionRow<S, E>(S fromState, E event, S toState) { }

public record StatusChangeActor(Long personId, String processName) {
    public static StatusChangeActor ofPerson(Long personId) { ... }
    public static StatusChangeActor ofProcess(String processName) { ... }
}
```

- `fromState = null` representa "antes de existir" (estado inicial). `findTargetStateFor(null, e)` solo encuentra las filas de `allowInitialTransition`.
- `buildTransitionTable` rechaza (`IllegalStateException`, error de programación) dos filas con el mismo `(from, event)`.
- `StatusChangeActor`: exactamente uno de los dos no nulo (constructor); `processName` no vacío, ≤ 80 caracteres. Lo reutilizarán `Payment` (V2-04) y `EnrollmentPaymentStatus` (V2-09).
- Paquete puro: sin Spring ni JPA (lo cubre `policiesArePure` extendida y PIT).

### Máquina del documento: `InvoiceDocumentStatusStateMachine`

Eventos (`InvoiceDocumentEvent`): `DRAFT_CREATED` (inicial), `DRAFT_CONTENT_CHANGED`, `DRAFT_SUBMITTED_FOR_PAYMENT`, `INVOICE_ISSUED`, `DRAFT_DISCARDED`.

Tabla completa (∅ = sin estado, la factura todavía no existe). Celda = estado destino o excepción; ninguna celda inválida cambia algo.

| Desde \ Evento | `DRAFT_CREATED` | `DRAFT_CONTENT_CHANGED` | `DRAFT_SUBMITTED_FOR_PAYMENT` | `INVOICE_ISSUED` | `DRAFT_DISCARDED` |
|---|---|---|---|---|---|
| ∅ | **DRAFT** | 409 ILLEGAL_DOC | 409 ILLEGAL_DOC | 409 ILLEGAL_DOC | 409 ILLEGAL_DOC |
| `DRAFT` | 409 ILLEGAL_DOC | **DRAFT** (sin historial) | **AWAITING_PAYMENT** | **ISSUED** | **DISCARDED** |
| `AWAITING_PAYMENT` | 409 ILLEGAL_DOC | 409 ILLEGAL_DOC (Q4) | 409 ILLEGAL_DOC | **ISSUED** | **DISCARDED** |
| `ISSUED` | 409 ILLEGAL_DOC | 409 `ISSUED_INVOICE_CANNOT_BE_MODIFIED` | 409 ILLEGAL_DOC | 409 ILLEGAL_DOC | 409 ILLEGAL_DOC |
| `DISCARDED` | 409 ILLEGAL_DOC | 409 ILLEGAL_DOC | 409 ILLEGAL_DOC | 409 ILLEGAL_DOC | 409 ILLEGAL_DOC |

ILLEGAL_DOC = `IllegalInvoiceDocumentStatusTransitionException` (409, `ILLEGAL_INVOICE_DOCUMENT_STATUS_TRANSITION`). 7 transiciones válidas de 25 pares. La celda `ISSUED × DRAFT_CONTENT_CHANGED` es la única con excepción propia: la tabla no tiene fila y el agregado elige `IssuedInvoiceCannotBeModifiedException` por estado. `DRAFT_CONTENT_CHANGED` es la única transición válida que **no** escribe historial (no cambia el estado; el borrador se rearma).

Guardas que **no** son de la tabla (y dónde viven): `submitDraftForPayment` solo para `invoice_type = ANNUAL_UPFRONT` (agregado, 409 ILLEGAL_DOC) y plazo posterior a ahora (`AnnualUpfrontPaymentDeadlinePolicy`, V2-08); emitir desde `AWAITING_PAYMENT` exige pago iniciado en plazo (V2-08); vencimiento ≥ emisión (agregado + `CHECK`, D-057); total ≥ 0 (imposible por construcción: cada descuento ≤ su renglón; `CHECK` como respaldo).

### Máquina del cobro: `InvoicePaymentStatusStateMachine`

Eventos (`InvoicePaymentEvent`):

| # | Evento | Lo produce |
|---|---|---|
| E0a | `ISSUED_WITH_AMOUNT_DUE` | `issueInvoice` con total > 0 |
| E0b | `ISSUED_WITH_ZERO_TOTAL` | `issueInvoice` con total = 0 (D-150) |
| E1 | `BANK_TRANSFER_RECEIPT_SUBMITTED_ON_TIME` | `markPaymentUnderReview` |
| E2 | `BANK_TRANSFER_RECEIPT_REJECTED_BEFORE_DUE_DATE_PASSED` | `releasePaymentReview` con `businessDate ≤ dueDate + gracia` |
| E3 | `BANK_TRANSFER_RECEIPT_REJECTED_AFTER_DUE_DATE_PASSED` | `releasePaymentReview` con `businessDate > dueDate + gracia` |
| E4 | `FULL_PAYMENT_ALLOCATED` | `allocateFullInvoicePayment` |
| E5 | `PAYMENT_ALLOCATION_REVERSED_BEFORE_DUE_DATE_PASSED` | `reversePaymentAllocation` con `businessDate ≤ dueDate + gracia` |
| E6 | `PAYMENT_ALLOCATION_REVERSED_AFTER_DUE_DATE_PASSED` | `reversePaymentAllocation` con `businessDate > dueDate + gracia` |
| E7 | `DUE_DATE_PASSED` | `markInvoiceAsOverdue` |
| E8 | `CANCELLATION_CREDIT_NOTE_APPLIED` | `applyCreditNote` con `CANCELLATION` que cubre todo el pendiente ("FullCreditNoteApplied" de la propuesta) |
| E9 | `DEBT_REDUCTION_CREDIT_NOTE_SETTLED_INVOICE` | `applyCreditNote` con `DEBT_REDUCTION` que deja el pendiente en 0 (D-167) |
| E10 | `PARTIAL_DEBT_REDUCTION_CREDIT_NOTE_APPLIED` | `applyCreditNote` con `DEBT_REDUCTION` que deja pendiente > 0 |
| E11 | `CREDIT_NOTE_APPLIED_TO_PAID_INVOICE` | `applyCreditNote` sobre una `PAID` (todo crédito libre) |

Tabla completa (6 orígenes × 13 eventos = 78 pares; 18 válidas). ✗ = `IllegalInvoicePaymentStatusTransitionException` (409, `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION`), sin cambios.

| Desde \ Evento | E0a | E0b | E1 | E2 | E3 | E4 | E5 | E6 | E7 | E8 | E9 | E10 | E11 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ∅ (no emitida) | **PENDING** | **PAID** | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ |
| `PENDING` | ✗ | ✗ | **PAYMENT_UNDER_REVIEW** | ✗ | ✗ | **PAID** | ✗ | ✗ | **OVERDUE** | **CANCELLED** | **PAID** | **PENDING** | ✗ |
| `PAYMENT_UNDER_REVIEW` | ✗ | ✗ | ✗ | **PENDING** | **OVERDUE** | **PAID** | ✗ | ✗ | ✗ (D-153) | ✗ | ✗ | ✗ | ✗ |
| `PAID` | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | **PENDING** | **OVERDUE** | ✗ | ✗ (D-091) | ✗ | ✗ | **PAID** |
| `OVERDUE` | ✗ | ✗ | ✗ (D-154) | ✗ | ✗ | **PAID** | ✗ | ✗ | ✗ | **CANCELLED** | **PAID** | **OVERDUE** | ✗ |
| `CANCELLED` | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ |

Por qué algunas celdas son ✗:
- `PAYMENT_UNDER_REVIEW × E7`: un comprobante presentado a tiempo protege del vencimiento (D-153, G7).
- `PAYMENT_UNDER_REVIEW × E8–E10`: una factura con comprobante en revisión no se acredita hasta resolverlo (§4.6). V2-03 agrega `NoPendingPaymentOnInvoicePolicy` con el código amigable `PENDING_BANK_TRANSFER_ON_INVOICE`; la tabla es la barrera de fondo.
- `OVERDUE × E1`: un comprobante subido después del vencimiento no protege (D-154).
- `PAID × E4`: no se imputa dos veces. `PAID × E8`: una pagada no se cancela (D-091).
- `PENDING × E11`, `OVERDUE × E11`: sobre una impaga la nota va como `DEBT_REDUCTION`.
- `CANCELLED`: terminal.

Todas las transiciones válidas de cobro escriben historial, incluso las que no cambian el estado (E10, E11): cambian importes y el historial lleva el motivo de la nota (§6.2: "historial con el motivo de la nota").

Efectos sobre los importes (cada uno lo valida `InvoiceAmounts` en su constructor, ver abajo):

| Evento | Importes | Evento de dominio |
|---|---|---|
| E0a | `outstanding = total` | `InvoiceIssuedEvent` |
| E0b | `outstanding = 0` | `InvoiceIssuedEvent`, `InvoicePaidEvent` |
| E1 | — | — |
| E2 | — | — |
| E3 | — | `InvoiceMarkedAsOverdueEvent` con el `dueDate` original (D-154) |
| E4 | exige `0 < monto = outstanding`, si no `PartialPaymentNotAllowedException`; `paid += monto`, `outstanding = 0` | `InvoicePaidEvent` |
| E5/E6 | exige `paid > 0` (si no, ✗: una pagada en 0 por beca o por nota no tiene imputación); `paid = 0`, `outstanding = total − credited` | `InvoicePaymentReversedEvent` (+ `InvoiceMarkedAsOverdueEvent` en E6) |
| E7 | — | `InvoiceMarkedAsOverdueEvent` |
| E8 | exige `paid = 0` y `offset = outstanding`; `credited += offset`, `outstanding = 0` | `InvoiceCancelledEvent` |
| E9 | `credited += offset`, `outstanding = 0` | `InvoicePaidEvent` |
| E10 | `0 < offset < outstanding`; `credited += offset` | — |
| E11 | `offset = 0`; solo baja `credited_amount` de los renglones (crédito libre) | — |

### Entidades

#### `Invoice` (agregado, tabla `invoice`)

| Campo | Tipo | Columna | Regla |
|---|---|---|---|
| `id`, `version` | `Long` | `id`, `version` | `@Version` |
| `studentCurrentAccountId` | `Long` | `student_current_account_id` | no nulo; FK compuesta con `currency` |
| `currency` | `Currency` | `currency` | igual a la de cada importe, renglón y descuento |
| `documentType` | `InvoiceDocumentType` | `document_type` | |
| `invoiceType` | `InvoiceType` | `invoice_type` | `DEBIT_NOTE` ⇔ `LATE_FEE` |
| `issuingReason` | `InvoiceIssuingReason` | `issuing_reason` | |
| `documentStatus` | `InvoiceDocumentStatus` | `document_status` | solo lo escribe `changeDocumentStatus` (regla 10) |
| `paymentStatus` | `InvoicePaymentStatus` | `payment_status` | nulo ⇔ no `ISSUED`; solo lo escribe `changePaymentStatus` (regla 10) |
| `invoiceNumber` | `InvoiceNumber` | `invoice_number` | único; ⇔ `ISSUED` |
| `issueDate`, `dueDate` | `LocalDate` | `issue_date`, `due_date` | ⇔ `ISSUED`; `dueDate ≥ issueDate` |
| `paymentDeadline` | `LocalDateTime` | `payment_deadline` | solo `ANNUAL_UPFRONT`; obligatorio en `AWAITING_PAYMENT` |
| `originInvoiceId` | `Long` | `origin_invoice_id` | ⇔ `DEBIT_NOTE`; misma cuenta (FK compuesta) |
| `studentSnapshot` | `StudentSnapshot` | `student_snapshot` (jsonb) | ⇔ `ISSUED` |
| `amounts` | `InvoiceAmounts` | 6 pares monto/moneda | ver VO |
| `discardedReason` | `String` | `discarded_reason` | ⇔ `DISCARDED` |
| `lines` | `List<InvoiceLine>` | `invoice_line` | `@OneToMany(cascade = ALL, orphanRemoval = true)`, `@OrderBy("lineNumber")` |
| `statusChanges` | `List<InvoiceStatusChange>` | `invoice_status_change` | `@OneToMany(cascade = PERSIST)`, sin `orphanRemoval` |
| `recordedDomainEvents` | `List<Object>` | — | `@Transient` |
| `createdAt`, `updatedAt` | `LocalDateTime` | | `@PrePersist`/`@PreUpdate` con `ApplicationTime.now()` (patrón de `billing/entity/Invoice.java:163-175`) |

Métodos de dominio (nombres de la propuesta §4.3; las firmas reciben tipos que ya existen en V2-01 en lugar de `PaymentAllocation`, `BankTransferReceipt` o `CreditNote`, que nacen en V2-03/V2-04):

```java
static Invoice createDraftInvoice(InvoiceDraftHeader header, StatusChangeActor actor)
InvoiceLine addChargeLineToDraft(InvoiceLineDraft lineDraft)
void addDiscountToDraftLine(int lineNumber, InvoiceDiscountDraft discountDraft)
void submitDraftForPayment(LocalDateTime paymentDeadline, StatusChangeActor actor)
void issueInvoice(InvoiceNumber invoiceNumber, LocalDate issueDate, LocalDate dueDate, StudentSnapshot studentSnapshot, StatusChangeActor actor)
void discardDraftInvoice(String reason, StatusChangeActor actor)
void markPaymentUnderReview(LocalDate businessDate, StatusChangeActor actor, String reason)
void releasePaymentReview(LocalDate businessDate, int gracePeriodDays, StatusChangeActor actor, String reason)
void allocateFullInvoicePayment(NonNegativeMoney allocatedAmount, LocalDate businessDate, StatusChangeActor actor)
void reversePaymentAllocation(LocalDate businessDate, int gracePeriodDays, StatusChangeActor actor, String reason)
void applyCreditNote(InvoiceCreditNoteApplication application, LocalDate businessDate, StatusChangeActor actor)
void markInvoiceAsOverdue(LocalDate businessDate, StatusChangeActor actor)
List<Object> pullRecordedDomainEvents()
```

Comportamiento:
- `createDraftInvoice` es package-private: solo la llama `InvoiceFactory` (regla 9). Deja `DRAFT`, importes en 0, historial `∅ → DRAFT` (`DRAFT_CREATED`).
- `addChargeLineToDraft` / `addDiscountToDraftLine`: consultan la tabla con `DRAFT_CONTENT_CHANGED`; recalculan `InvoiceAmounts`. Reglas del agregado (lugar (a), con excepción propia): el `FeeType` del renglón es el del `InvoiceType` (o `MONTHLY_INSTALLMENT` en `ANNUAL_UPFRONT`) → si no, `InvoiceLineNotAllowedForInvoiceTypeException`; un solo renglón salvo `ANNUAL_UPFRONT` (1 a 10 renglones, D-131) → misma excepción; todos los renglones con la misma inscripción → `InvoiceLinesEnrollmentMismatchException` (D-084); a lo sumo un descuento por renglón (P11, D-073) y `0 < descuento ≤ base ≤ monto del renglón` → `DiscountExceedsLineAmountException`; moneda del renglón y del descuento = la de la factura → `StudentCurrentAccountCurrencyMismatchException`.
- `issueInvoice`: tabla `INVOICE_ISSUED`; exige al menos un renglón (si no, ILLEGAL_DOC); `dueDate ≥ issueDate` → si no, `DueDateBeforeIssueDateException` (409, `DUE_DATE_BEFORE_ISSUE_DATE`, mismo código que 18.13a); fija número, fechas y snapshot; luego resuelve E0a/E0b y lo pasa por la máquina de cobro. **El vencimiento entra al emitir** y no al crear el borrador, porque D-057 lo cuenta desde la fecha real de emisión (en modo `REVIEW` la aprobación puede ser días después del borrador). Es la única diferencia de firma con la propuesta (`issueInvoice(String, LocalDate)`).
- `discardDraftInvoice`: tabla `DRAFT_DISCARDED`; motivo obligatorio no vacío; marca `chargeKeyReleasedAt` en cada renglón con `ApplicationTime.now()`; `InvoiceDiscardedEvent` (lo necesita V2-08 para volver al plan mensual).
- `releasePaymentReview` / `reversePaymentAllocation`: `gracePeriodDays ≥ 0`; el agregado elige E2/E3 o E5/E6 comparando `businessDate` con `dueDate.plusDays(gracePeriodDays)`. La gracia viene de `LatePaymentSettings` (la pasa la operación).
- `allocateFullInvoicePayment`: exige moneda de la factura y `allocatedAmount = outstanding` (D-136); el chequeo de orden "más vencida primero" es de V2-03.
- `applyCreditNote`: resuelve E8–E11 según estado, `kind` y `offset` vs. `outstanding`. Si `kind = CANCELLATION` y el `offset` no cubre todo el pendiente, o hay `paid > 0`, ✗ (es la guarda de `CancellationByFullCreditNotePolicy` de §12, con su mismo código). Distribuye `lineCredits` sobre los renglones (`InvoiceLine.recordCreditedAmount`).
- `markInvoiceAsOverdue`: tabla E7. La condición de fecha y gracia es `InvoiceIsPastDueDatePolicy` (V2-09); el agregado no la duplica.
- Después de cada transición, `changePaymentStatus` verifica la coherencia estado × importes (mismo predicado que los `CHECK`) y, si no se cumple, lanza `InvoiceStatusInconsistentWithAmountsException` (error de programación, 500): nunca se llega a la base con una combinación que el `CHECK` rechazaría.

#### `InvoiceAmounts` (VO `@Embeddable`)

`linesTotal`, `discountsTotal`, `total`, `paidAmount`, `creditedAmount`, `outstandingAmount`, todos `NonNegativeMoney` de la misma moneda. Constructor:
- misma moneda en los seis (`CurrencyMismatchException`);
- `total = linesTotal − discountsTotal` y `outstanding = total − paid − credited` (`InvalidInvoiceAmountsException`, 500: los arma el agregado, nunca un usuario);
- `paid = 0 o outstanding = 0` (D-136).

Métodos: `static InvoiceAmounts calculateDraftAmounts(List<InvoiceLine>)`, `withFullPaymentAllocated(NonNegativeMoney)`, `withPaymentAllocationReversed()`, `withCreditNoteOffset(NonNegativeMoney)`. Los montos de renglones y descuentos ya vienen con 2 decimales (HALF_UP por renglón al calcularlos, D-099, lo hace quien arma el borrador); el total es la suma de esos montos, nunca un redondeo del total.

#### `InvoiceLine` (tabla `invoice_line`)

Campos: `lineNumber` (1..n), `feeType`, `concept` (texto del renglón, ≤ 200), `period` (`YearMonth`, mismo convertidor que `billing/entity/Invoice.java:64-65`), `programEnrollment` / `courseEnrollment` (a lo sumo uno), `subject` y `examBoardRegistration` (cargos sueltos, como hoy `Invoice.java:49-55`), `priceRevision` (obligatoria en `MONTHLY_INSTALLMENT` y `ENROLLMENT_FEE`, D-035; hoy todo lo que no es `AD_HOC` sale de `PriceRevision`, `billing/issuing/IssuanceContextLoader.java:37-38`), `chargeKey`, `chargeKeyReleasedAt`, `amount` (> 0), `discountAmount` (copia del descuento, 0 si no hay), `creditedAmount`, `discount` (`@OneToOne(mappedBy, cascade = ALL, orphanRemoval = true)`).

Todas las columnas salvo `credited_amount` y `charge_key_released_at` se mapean `updatable = false`: un renglón se inserta en el borrador y nunca se actualiza (en borrador se reemplaza entero). No se usa `@Immutable` de Hibernate (que propone §4.3) porque `credited_amount` acumula las notas de crédito de V2-03.

Métodos: `calculateNetAmount()` (= `amount − discountAmount`), `calculateCreditableAmount()` (= neto − acreditado), `recordCreditedAmount(NonNegativeMoney)` (package-private; excede lo acreditable → `CreditNoteExceedsCreditableAmountException`).

`charge_key` (formato de §4.3): `PE:<programEnrollmentId>:<FeeType>:<yyyy-MM>`, `CE:<courseEnrollmentId>:<FeeType>:<yyyy-MM>`, `PE:<id>:ENROLLMENT_FEE:T<templateId>:S<slot>` (D-009), `LATE_FEE:<originInvoiceId>:<yyyy-MM>`, `ADHOC:<Idempotency-Key>`. La arma quien crea el borrador (V2-02 en adelante); V2-01 la valida no vacía y ≤ 120 caracteres.

#### `InvoiceDiscount` (tabla `invoice_discount`, `@Immutable`)

`discountType`, `concept` (por ejemplo "Beca 50 %"), `studentDiscountId` (`Long`, nullable hasta V2-07), `baseAmount`, `discountAmount` (> 0 y ≤ base), `installmentNumber` y `installmentsTotal` (nulo = sin límite; ambos nulos para un descuento manual). Método `describeInstallmentProgress()` → "2 de 3" (D-075).

#### `InvoiceStatusChange` (tabla `invoice_status_change`, `@Immutable`)

`statusKind`, `fromStatus` (nulo en la inicial), `toStatus`, `event` (nombre del enum), `reason`, `actorPersonId` / `actorProcess` (de `StatusChangeActor`), `businessDate`, `occurredAt` (`ApplicationTime.now()`).

#### VOs de la factura

- `InvoiceNumber(String value)`: `F-` + 8 dígitos para `INVOICE`, `ND-` + 8 dígitos para `DEBIT_NOTE` (Q1); `static InvoiceNumber formatInvoiceNumber(InvoiceDocumentType, long sequenceValue)`.
- `StudentSnapshot(String fullName, String documentNumber, String address)`: tomado de `Person` (`name`, `lastname`, `dni`, `address`) al emitir; nombre y documento no vacíos. Condición fiscal y responsable de pago (D-102) llegan con la Épica 20. Persistido como `jsonb` con el patrón de `billing/entity/InvoiceAdjustment.java:33-34`.
- `InvoiceCreditNoteApplication(CreditNoteApplicationKind kind, NonNegativeMoney offsetAmount, NonNegativeMoney freeCreditAmount, List<InvoiceLineCredit> lineCredits)` con `InvoiceLineCredit(int lineNumber, NonNegativeMoney amount)`: Σ `lineCredits` = `offset + free` > 0, sin renglones repetidos.
- `InvoiceDraftHeader(Long studentCurrentAccountId, Currency currency, InvoiceDocumentType documentType, InvoiceType invoiceType, InvoiceIssuingReason issuingReason, Long originInvoiceId)`, `InvoiceLineDraft(...)` y `InvoiceDiscountDraft(...)`: los datos de entrada de la fábrica.

#### `InvoiceFactory` (dominio puro)

```java
public final class InvoiceFactory {
    public static Invoice createMonthlyInstallmentInvoiceDraft(InvoiceDraftHeader header, InvoiceLineDraft line, Optional<InvoiceDiscountDraft> discount, StatusChangeActor actor)
    public static Invoice createAnnualUpfrontInvoiceDraft(InvoiceDraftHeader header, List<InvoiceLineDraft> monthlyLines, List<InvoiceDiscountDraft> discounts, StatusChangeActor actor)
    public static Invoice createEnrollmentFeeInvoiceDraft(InvoiceDraftHeader header, InvoiceLineDraft line, Optional<InvoiceDiscountDraft> discount, StatusChangeActor actor)
    public static Invoice createExamFeeInvoiceDraft(InvoiceDraftHeader header, InvoiceLineDraft line, StatusChangeActor actor)
    public static Invoice createRetakenSubjectFeeInvoiceDraft(InvoiceDraftHeader header, InvoiceLineDraft line, StatusChangeActor actor)
    public static Invoice createDegreeIssuanceFeeInvoiceDraft(InvoiceDraftHeader header, InvoiceLineDraft line, StatusChangeActor actor)
    public static Invoice createAdministrativeFeeInvoiceDraft(InvoiceDraftHeader header, InvoiceLineDraft line, StatusChangeActor actor)
    public static Invoice createLateFeeDebitNoteDraft(InvoiceDraftHeader header, InvoiceLineDraft line, StatusChangeActor actor)
}
```

Cada método exige que `header.invoiceType()` sea el suyo (y `DEBIT_NOTE` + origen en el último); si no, `InvoiceLineNotAllowedForInvoiceTypeException`. Un método por `InvoiceType`: agregar un tipo es un valor del enum + un método (Arquitectura §3).

#### `StudentCurrentAccount` (agregado, tabla `student_current_account`)

| Campo | Columna | Regla |
|---|---|---|
| `id`, `version` | | `@Version` además del lock pesimista |
| `studentId` | `student_id` | FK `student` (`identity/entity/Student.java`) |
| `currency` | `currency` | `unique (student_id, currency)` (D-145) |
| `balance` (`CurrentAccountBalance`) | `balance_amount`, `balance_amount_currency`, `balance_side` | |
| `unallocatedCreditAmount` (`NonNegativeMoney`) | `unallocated_credit_amount`, `…_currency` | ≥ 0 |
| `lastEntrySequence` | `last_entry_sequence` | ≥ 0 |
| `openedAt` | `opened_at` | |

V2-01a: `static StudentCurrentAccount openStudentCurrentAccount(Long studentId, Currency currency)` (saldo 0 `ZERO`, crédito sin imputar 0, secuencia 0).

V2-01b agrega (todos devuelven el movimiento nuevo, que persiste `StudentCurrentAccountService`):

```java
Optional<CurrentAccountEntry> recordInvoiceIssuedDebit(Invoice issuedInvoice, LocalDate effectiveDate)
Optional<CurrentAccountEntry> recordDebitNoteIssuedDebit(Invoice issuedDebitNote, LocalDate effectiveDate)
CurrentAccountEntry recordPaymentReceivedCredit(Long paymentId, NonNegativeMoney amount, LocalDate paidOn, String concept)
CurrentAccountEntry recordCreditNoteIssuedCredit(Long creditNoteId, NonNegativeMoney offsetAmount, NonNegativeMoney freeCreditAmount, LocalDate effectiveDate, String concept)
CurrentAccountEntry recordPaymentReversalDebit(CurrentAccountEntry originalPaymentCredit, LocalDate effectiveDate, String reason)
CurrentAccountEntry recordRefundPaidDebit(Long refundId, NonNegativeMoney amount, LocalDate effectiveDate, String concept)
Money calculateSignedBalance()
```

- Factura/nota de débito: exige `documentStatus = ISSUED`, `documentType` acorde al método, misma cuenta y moneda (si no, `CurrentAccountEntrySourceMismatchException` o `StudentCurrentAccountCurrencyMismatchException`); importe = `total`. Con total 0 devuelve `Optional.empty()`: un movimiento siempre es > 0 (D-144) y la factura de $0 no mueve la cuenta (Q2).
- Pago: crédito por `amount` (> 0); sube `unallocatedCreditAmount`. Los ids de pago, nota y devolución entran como `Long` para no depender de entidades de fases posteriores; cada fase agrega la FK.
- Nota de crédito: crédito por `offset + free` (> 0); sube `unallocatedCreditAmount` **solo** en `free` (el `offset` ya bajó el pendiente de la factura), así se mantiene I-19.
- Reversión: `original` tiene que ser `PAYMENT_RECEIVED` de esta cuenta y no compensado antes (la unicidad de `compensates_entry_id` es el respaldo); débito por el mismo monto; exige `unallocatedCreditAmount ≥ monto` (si no, `InsufficientAccountCreditException`: V2-03/V2-04 revierten imputaciones primero, `reverseNewestAllocationsUntilCreditCovers`) y lo baja.
- Devolución: exige y baja `unallocatedCreditAmount` (una devolución sale del saldo a favor, D-159).
- Cada `record…` hace `lastEntrySequence + 1`, aplica el movimiento a `balance` y copia el resultado como saldo corrido del movimiento.

#### `CurrentAccountEntry` (tabla `current_account_entry`, `@Immutable`)

`studentCurrentAccountId`, `currency`, `sequenceNumber`, `direction`, `entryType`, `amount` (> 0), `runningBalance` (`CurrentAccountBalance`), `effectiveDate`, `recordedAt`, `concept` (≤ 200, texto del extracto en castellano, por ejemplo "Factura F-00000123 · Cuota marzo 2027"), `invoiceId`, `paymentId`, `creditNoteId`, `refundId`, `compensatesEntryId`. Constructor package-private: solo lo crea `StudentCurrentAccount`. Sin setters ni métodos de mutación (regla 11).

#### `CurrentAccountBalance` (VO `@Embeddable`)

`NonNegativeMoney amount` + `CurrentAccountBalanceSide side`; `side = ZERO ⇔ amount = 0`. `static CurrentAccountBalance fromSignedAmount(Money)`, `Money toSignedAmount()`, `CurrentAccountBalance applyEntry(CurrentAccountEntryDirection, NonNegativeMoney)` (crédito suma, débito resta, sobre el valor con signo).

### Repositorios

```java
public interface InvoiceRepository extends Repository<Invoice, Long> {
    Invoice save(Invoice invoice);
    Optional<Invoice> findById(Long id);
    @Query("select distinct i from Invoice i left join fetch i.lines where i.id = :id")
    Optional<Invoice> findInvoiceWithLinesById(@Param("id") Long id);
}

public interface StudentCurrentAccountRepository extends Repository<StudentCurrentAccount, Long> {
    StudentCurrentAccount save(StudentCurrentAccount account);
    Optional<StudentCurrentAccount> findByStudentIdAndCurrency(Long studentId, Currency currency);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select a from StudentCurrentAccount a where a.id = :id")
    Optional<StudentCurrentAccount> findByIdForUpdate(@Param("id") Long id);
    @Modifying
    @Query(value = """
            insert into student_current_account (student_id, currency, balance_amount, balance_amount_currency, balance_side,
                unallocated_credit_amount, unallocated_credit_amount_currency, last_entry_sequence, opened_at, version)
            values (:studentId, :currency, 0, :currency, 'ZERO', 0, :currency, 0, :openedAt, 0)
            on conflict (student_id, currency) do nothing
            """, nativeQuery = true)
    int insertStudentCurrentAccountIfAbsent(@Param("studentId") Long studentId, @Param("currency") String currency, @Param("openedAt") LocalDateTime openedAt);
}

public interface CurrentAccountEntryRepository extends Repository<CurrentAccountEntry, Long> {
    CurrentAccountEntry save(CurrentAccountEntry entry);
    Optional<CurrentAccountEntry> findById(Long id);
    List<CurrentAccountEntry> findByStudentCurrentAccountIdOrderBySequenceNumberAsc(Long studentCurrentAccountId);
}
```

Se extiende `Repository` y no `JpaRepository` para que **no exista** `delete*`/`deleteAll` en la interfaz (append-only por compilación). Lock: mismo patrón que `academicstructure/repository/CourseRepository.java:16-18`. `insertStudentCurrentAccountIfAbsent` es la única escritura `@Modifying` de `billing.account` y es un `insert … on conflict do nothing`; la regla 11 la permite por nombre.

### `StudentCurrentAccountService` (puerto de `billing.account`, V2-01b)

```java
@Service
public class StudentCurrentAccountService {
    @Transactional(propagation = Propagation.MANDATORY)
    public StudentCurrentAccount findOrOpenAndLockStudentCurrentAccount(Long studentId, Currency currency) { ... }
    @Transactional(propagation = Propagation.MANDATORY)
    public StudentCurrentAccount lockStudentCurrentAccount(Long studentCurrentAccountId) { ... }
    @Transactional(propagation = Propagation.MANDATORY)
    public Optional<CurrentAccountEntry> recordInvoiceIssuedDebit(StudentCurrentAccount lockedAccount, Invoice issuedInvoice, LocalDate effectiveDate) { ... }
}
```

Más un método por cada `record…` del agregado (`recordDebitNoteIssuedDebit`, `recordPaymentReceivedCredit`, `recordCreditNoteIssuedCredit`, `recordPaymentReversalDebit`, `recordRefundPaidDebit`), con la misma firma precedida por la cuenta bloqueada.

- `findOrOpenAndLockStudentCurrentAccount`: `insertStudentCurrentAccountIfAbsent` → `findByStudentIdAndCurrency` → `findByIdForUpdate`. Dos aperturas simultáneas producen una sola fila.
- Cada `record…`: verifica que la cuenta esté bloqueada en esta transacción (`entityManager.getLockMode(account) == PESSIMISTIC_WRITE`; si no, `IllegalStateException`: error de programación, no de negocio), llama al agregado y guarda el movimiento y la cuenta.
- `MANDATORY`: nunca abre su propia transacción; el lock vive en la de la operación (Arquitectura §4, etapa 3).

### `InvoiceNumberGenerator` (V2-01a)

`@Service` en `billing.invoice.service`; `InvoiceNumber nextInvoiceNumber(InvoiceDocumentType)` con `select nextval('invoice_number_seq')` o `debit_note_number_seq`. Los números pueden tener huecos si una transacción se revierte: es numeración interna, no la fiscal de AFIP (Épica 20, que tendrá su propio campo).

### Eventos de dominio

Records en `billing/invoice/domain/event/`: `InvoiceIssuedEvent(Long invoiceId, Long studentCurrentAccountId, InvoiceDocumentType documentType, InvoiceType invoiceType, NonNegativeMoney total, LocalDate issueDate, LocalDate dueDate)`, `InvoicePaidEvent(Long invoiceId, Long studentCurrentAccountId, InvoicePaymentEvent cause, LocalDate businessDate)`, `InvoiceMarkedAsOverdueEvent(Long invoiceId, LocalDate originalDueDate, LocalDate businessDate)`, `InvoicePaymentReversedEvent(Long invoiceId, InvoicePaymentStatus resultingStatus)`, `InvoiceCancelledEvent(Long invoiceId, LocalDate businessDate)`, `InvoiceDiscardedEvent(Long invoiceId, String reason)`. Ninguno se publica en V2-01 (no hay operaciones); V2-02 en adelante los entregan por el pipeline.

### Excepciones

Sobre las bases de 18.2 (`shared/exception/BadRequestException.java`, `ConflictException.java`); todas se lanzan desde `..domain..` (regla ArchUnit 1).

| Código | Excepción | HTTP | Paquete | Cuándo |
|---|---|---|---|---|
| `ILLEGAL_INVOICE_DOCUMENT_STATUS_TRANSITION` | `IllegalInvoiceDocumentStatusTransitionException` | 409 | invoice | celda inválida de la tabla del documento |
| `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` | `IllegalInvoicePaymentStatusTransitionException` | 409 | invoice | celda inválida de la tabla de cobro; cancelación que no cubre el pendiente |
| `ISSUED_INVOICE_CANNOT_BE_MODIFIED` | `IssuedInvoiceCannotBeModifiedException` | 409 | invoice | renglón o descuento sobre una `ISSUED` |
| `DUE_DATE_BEFORE_ISSUE_DATE` | `DueDateBeforeIssueDateException` | 409 | invoice | `issueInvoice` con vencimiento anterior |
| `PARTIAL_PAYMENT_NOT_ALLOWED` | `PartialPaymentNotAllowedException` | 409 | invoice | imputación ≠ pendiente (D-136) |
| `DISCOUNT_EXCEEDS_LINE_AMOUNT` | `DiscountExceedsLineAmountException` | 409 | invoice | descuento > base o base > renglón, o segundo descuento en un renglón |
| `INVOICE_LINE_NOT_ALLOWED_FOR_INVOICE_TYPE` | `InvoiceLineNotAllowedForInvoiceTypeException` | 409 | invoice | tipo de cargo o cantidad de renglones que no corresponde al tipo de factura |
| `INVOICE_LINES_ENROLLMENT_MISMATCH` | `InvoiceLinesEnrollmentMismatchException` | 409 | invoice | renglones de inscripciones distintas (D-084) |
| `CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT` | `CreditNoteExceedsCreditableAmountException` | 409 | invoice | crédito de un renglón > neto − acreditado |
| `STUDENT_CURRENT_ACCOUNT_CURRENCY_MISMATCH` | `StudentCurrentAccountCurrencyMismatchException` | 400 | account | moneda distinta de la de la cuenta o de la factura |
| `CURRENT_ACCOUNT_ENTRY_SOURCE_MISMATCH` | `CurrentAccountEntrySourceMismatchException` | 409 | account | débito de una factura no emitida, de otra cuenta, o del tipo de documento equivocado; reversión de algo que no es un crédito de pago de esta cuenta |
| `INSUFFICIENT_ACCOUNT_CREDIT` | `InsufficientAccountCreditException` | 409 | account | reversión o devolución mayor al crédito sin imputar |
| — | `InvoiceStatusInconsistentWithAmountsException`, `InvalidInvoiceAmountsException` | 500 | invoice | error de programación (estado × importes incoherentes) |

Los códigos nuevos (sin código de la propuesta: `INVOICE_LINE_NOT_ALLOWED_FOR_INVOICE_TYPE`, `INVOICE_LINES_ENROLLMENT_MISMATCH`, `CURRENT_ACCOUNT_ENTRY_SOURCE_MISMATCH`) se agregan a la tabla de errores de la propuesta en el PR (mensajes: "Este concepto no corresponde a este tipo de factura.", "Los conceptos de una factura deben ser de la misma inscripción.", "El movimiento no corresponde a esta cuenta corriente.").

### Reglas ArchUnit (en `ArchitectureRules`, no congeladas)

`V2_BILLING_PACKAGES` suma `"..billing.invoice.."` y `"..billing.account.."` (con eso les aplican las reglas 1 a 9 de V2-00a, incluida 4b `persistedBillingAmountsAreNonNegative`). Nuevas:

| # | Regla | Entrega |
|---|---|---|
| 9 | `invoicesAreCreatedOnlyByInvoiceFactory`: `Invoice.createDraftInvoice` y el constructor de `billing.invoice.domain.Invoice` solo se llaman desde `InvoiceFactory`. **Convive** con `invoicesAreIssuedOnlyByChargeIssuer` (`ArchitectureRules.java:89` en develop), que sigue cubriendo la clase vieja hasta que V2-02 la borre | V2-01a |
| 10 | `statusChangesOnlyThroughTransitionTables`: los campos `documentStatus` y `paymentStatus` de `Invoice` solo se escriben dentro de `Invoice.changeDocumentStatus` / `Invoice.changePaymentStatus`, y esos métodos llaman a la máquina correspondiente | V2-01a |
| 11 | `currentAccountEntriesAreAppendOnly`: `CurrentAccountEntry` sin métodos públicos de mutación; `CurrentAccountEntryRepository` no declara `delete*` ni `@Modifying`; en `StudentCurrentAccountRepository` el único `@Modifying` es `insertStudentCurrentAccountIfAbsent` | V2-01b |
| 12a | `economicStateIsPersistedOnlyByOperations`: `InvoiceRepository.save` solo desde clases que implementan `BillingOperation` (en V2-01 no hay ninguna: la regla pasa vacía y su fixture prueba que detecta) | V2-01b |
| 12b | `currentAccountIsWrittenOnlyThroughItsService`: `save` de `StudentCurrentAccountRepository` y `CurrentAccountEntryRepository` solo desde `StudentCurrentAccountService` | V2-01b |
| 12c | `currentAccountServiceIsCalledOnlyByOperations`: los `record…` de `StudentCurrentAccountService` solo desde implementaciones de `BillingOperation` | V2-01b |
| 14 | `billingV2DoesNotDependOnLegacyBilling`: `..billing.invoice..` y `..billing.account..` no dependen de `..billing.entity..`, `..billing.repository..`, `..billing.service..`, `..billing.issuing..`, `..billing.usecase..` | V2-01a |

La regla 12 de Arquitectura §6 se precisa así (12a/12b/12c) porque la cuenta corriente se escribe por su puerto (regla 3) y no directamente desde la operación; la regla 13 sigue siendo de V2-04. Cada regla con su test de fixture (patrón de `backend/src/test/java/com/red_escuela/backend/architecture/ArchitectureTest.java:22-31`).

### Catálogo vivo, PIT y puertas

- `PolicyCatalogTest` agrega la **sección 3** ("Máquinas de estado"): por cada `StateTransitionTable` registrada, la tabla estado × evento → destino generada desde `listAllowedTransitions()`, más la lista de pares inválidos. Se regenera y commitea `docs/billing/policy-catalog.md`.
- `StateTransitionCoverageTest` (puerta de la Estrategia §3, nace acá): cada test exhaustivo lleva `@ExhaustiveTransitionExpectations(machine = …)` y expone `static List<TransitionExpectation> expectedTransitions()`; la puerta verifica que (1) cada clase de `main` que declara una `StateTransitionTable` tiene su test exhaustivo, (2) las expectativas cubren **todo** el producto `(estados ∪ {∅}) × eventos`, y (3) los pares válidos de las expectativas son exactamente `listAllowedTransitions()`.
- PIT: `targetClasses` suma `shared.domain.statemachine..`, `billing.invoice.domain..`, `billing.account.domain..`; umbral 90 % (D-172). `StudentCurrentAccountService` e `InvoiceNumberGenerator` no entran (usan base).
- `BillingDecisionCoverageTest`: las filas de la tabla "Decisiones que implementa" cambian su columna Implementación en el mismo PR.

---

## Convivencia con el código viejo (develop compila y la CI queda verde entre fases)

P20/D-056: las tablas de facturación se recrean porque no hay datos reales. Pero V2-01 no reemplaza todavía a ningún consumidor del modelo viejo (59 archivos de `main` y 38 de `test` usan `Invoice` hoy: `git grep -l -w Invoice origin/develop`), y la tabla `invoice` está referenciada por FK desde `payment` (`V21__billing_certificates_graduation.sql:22`), `payment_receipt` (`V23__pricing_mora_becas.sql:100`, `V43__billing_nucleo_facturacion.sql:183`), `invoice_adjustment` (`V43…:157`), `payment_allocation` (`V43…:168`), `scholarship_installment` (`V50__becas_y_deuda_global.sql:28`) y `credit_note_source_invoice`/`credit_application` (`V54__notas_de_credito.sql:22,34`). Por eso:

1. **La tabla vieja se renombra a `legacy_invoice`** (V91). En Postgres las FK siguen a la tabla renombrada (referencian por OID), así que todo el modelo viejo sigue funcionando sin tocar sus FK. Se renombran también su secuencia de identidad (`invoice_id_seq`, nace de `id bigint generated by default as identity` en `V43…:109`), su índice de clave primaria (`invoice_pkey`) y sus índices con prefijo `invoice`, porque los nombres de índice son únicos por esquema y la tabla nueva los necesita libres.
2. **La entidad vieja cambia solo su mapeo**: `billing/entity/Invoice.java:25-26` pasa a `@Entity(name = "LegacyInvoice")` y `@Table(name = "legacy_invoice")`. La clase conserva su nombre y paquete: ningún import cambia. Dos `@Entity` con nombre simple `Invoice` sin `name` explícito hacen fallar el arranque de Hibernate (nombre de entidad duplicado).
3. **JPQL que nombra la entidad vieja** (`from Invoice` → `from LegacyInvoice`): `billing/repository/InvoiceRepository.java:35, 39, 50, 61, 68, 72, 87, 104, 115, 123, 126, 130, 140` y `billing/repository/PaymentPlanSelectionRepository.java:93`. **SQL nativo** (`invoice i` → `legacy_invoice i`): `InvoiceRepository.java:158, 180, 198`. Las expresiones de camino (`pa.invoice`) no cambian.
4. **Nombre del bean del repositorio viejo**: `billing/repository/InvoiceRepository.java:20` no tiene `@Repository`; el nuevo `billing.invoice.repository.InvoiceRepository` generaría el mismo bean `invoiceRepository`. Se anota el viejo con `@Repository("legacyInvoiceRepository")`. Si Spring Data no respetara el nombre (se verifica con el test L-01), el plan B es renombrar la interfaz vieja a `LegacyInvoiceRepository` en sus puntos de inyección.
5. **Infraestructura de test de V2-00a** que consulta la tabla vieja por SQL: `BillingInvariantChecker` (`select coalesce(max(id), 0) from invoice` y los invariantes de 18.13a) y `NonNegativeAmountConstraintTest` (T-A11, inserta en `invoice`) pasan a `legacy_invoice`. Los invariantes viejos quedan con sufijo `…OnLegacyInvoices` y se borran en la fase que borre la tabla.
6. **Nada más del código viejo cambia.** `ChargeIssuer`, planificadores, pagos, notas, barridos y sus tests siguen escribiendo y leyendo `legacy_invoice` como hoy. El seed demo (`demo/seed-data`, no se mergea) inserta en `invoice` por SQL: queda roto desde V2-01 y se regenera en V2-13 (P20 ya lo prevé; se avisa en el PR).
7. **Contrato para las fases siguientes**: cada fase que reemplaza un consumidor de `legacy_invoice` lo borra junto con sus tests; la tabla `legacy_invoice` y las que la referencian se dropean en la migración de la fase que elimina el **último** consumidor (lo define la spec de V2-02 y siguientes). Recomendación para V2-02: entre V2-02 y V2-04 develop queda con facturas nuevas que el cobro viejo no ve (Q3).

---

## Migración

### Numeración

V2-00a usa V88, V2-00b V89 y V2-00c V90 (reservados en [[Fase V2-00 - Registro de decisiones y validaciones de configuración]]; V88 ya existe en `refactor/fase-v2-00a-quality-infrastructure`). **V2-01a usa V91.** Regla de renumeración: el número definitivo es **el siguiente al último de `develop`, `master` y los PR abiertos al momento de mergear**, no al de abrir el PR. Si V2-01a se mergea antes que V2-00b o V2-00c, toma el siguiente libre de `develop` (por ejemplo V89) con `git mv` y la fase atrasada toma el siguiente después de ella. Nunca se mergea un número menor al último aplicado en `develop`: Flyway corre con `outOfOrder` desactivado (`backend/src/main/resources/application.properties:24-25` no lo habilita), así que una versión menor que llega después rompe la validación de las bases locales. El orquestador serializa los números (mismo criterio que el riesgo "V88 a V90 chocan con V2-01 en paralelo" de V2-00).

### `V91__billing_v2_invoice_and_current_account.sql`

```sql
alter table invoice rename to legacy_invoice;
alter sequence invoice_id_seq rename to legacy_invoice_id_seq;
alter index invoice_pkey rename to legacy_invoice_pkey;
alter index if exists ix_invoice_course_enrollment rename to ix_legacy_invoice_course_enrollment;
alter index if exists ix_invoice_program_enrollment rename to ix_legacy_invoice_program_enrollment;
alter index if exists ix_invoice_payment_plan_selection rename to ix_legacy_invoice_payment_plan_selection;
alter index if exists ix_invoice_subject rename to ix_legacy_invoice_subject;
alter index if exists ix_invoice_exam_board_registration rename to ix_legacy_invoice_exam_board_registration;
alter index if exists ix_invoice_status_due_date rename to ix_legacy_invoice_status_due_date;
alter index if exists ix_invoice_price_revision rename to ix_legacy_invoice_price_revision;
alter index if exists uk_invoice_billable_period rename to uk_legacy_invoice_billable_period;
alter index if exists uk_invoice_enrollment_fee_slot rename to uk_legacy_invoice_enrollment_fee_slot;
alter index if exists uk_invoice_program_enrollment_installment rename to uk_legacy_invoice_program_enrollment_installment;
alter index if exists uk_invoice_course_enrollment_installment rename to uk_legacy_invoice_course_enrollment_installment;

create table student_current_account (
    id bigint generated by default as identity primary key,
    version bigint not null default 0,
    student_id bigint not null references student,
    currency varchar(3) not null check (currency in ('ARS', 'USD')),
    balance_amount numeric(12, 2) not null check (balance_amount >= 0),
    balance_amount_currency varchar(3) not null,
    balance_side varchar(10) not null check (balance_side in ('OWES', 'ZERO', 'IN_FAVOR')),
    unallocated_credit_amount numeric(12, 2) not null check (unallocated_credit_amount >= 0),
    unallocated_credit_amount_currency varchar(3) not null,
    last_entry_sequence bigint not null default 0 check (last_entry_sequence >= 0),
    opened_at timestamp(6) not null,
    constraint uk_student_current_account_student_currency unique (student_id, currency),
    constraint uk_student_current_account_id_currency unique (id, currency),
    constraint ck_student_current_account_balance_currency check (balance_amount_currency = currency),
    constraint ck_student_current_account_unallocated_currency check (unallocated_credit_amount_currency = currency),
    constraint ck_student_current_account_zero_side check ((balance_side = 'ZERO') = (balance_amount = 0))
);

create sequence invoice_number_seq;
create sequence debit_note_number_seq;

create table invoice (
    id bigint generated by default as identity primary key,
    version bigint not null default 0,
    student_current_account_id bigint not null,
    currency varchar(3) not null check (currency in ('ARS', 'USD')),
    document_type varchar(20) not null check (document_type in ('INVOICE', 'DEBIT_NOTE')),
    invoice_type varchar(30) not null check (invoice_type in ('MONTHLY_INSTALLMENT', 'ANNUAL_UPFRONT', 'ENROLLMENT_FEE',
        'EXAM_FEE', 'RETAKEN_SUBJECT_FEE', 'DEGREE_ISSUANCE_FEE', 'ADMINISTRATIVE_FEE', 'LATE_FEE')),
    issuing_reason varchar(40) not null check (issuing_reason in ('MONTHLY_JOB', 'CATCH_UP', 'PLAN_SELECTION', 'REACTIVATION',
        'ENROLLMENT_FEE_ON_DEMAND', 'CONFIGURATION_CHANGE', 'ANNUAL_UPFRONT_PAYMENT', 'ADMISSION', 'COURSE_MONTHLY',
        'COURSE_ADMISSION', 'AD_HOC', 'LATE_FEE')),
    document_status varchar(20) not null check (document_status in ('DRAFT', 'AWAITING_PAYMENT', 'ISSUED', 'DISCARDED')),
    payment_status varchar(25) check (payment_status in ('PENDING', 'PAYMENT_UNDER_REVIEW', 'PAID', 'OVERDUE', 'CANCELLED')),
    invoice_number varchar(20),
    issue_date date,
    due_date date,
    payment_deadline timestamp(6),
    origin_invoice_id bigint,
    student_snapshot jsonb,
    discarded_reason varchar(500),
    lines_total numeric(12, 2) not null check (lines_total >= 0),
    lines_total_currency varchar(3) not null,
    discounts_total numeric(12, 2) not null check (discounts_total >= 0),
    discounts_total_currency varchar(3) not null,
    total numeric(12, 2) not null check (total >= 0),
    total_currency varchar(3) not null,
    paid_amount numeric(12, 2) not null check (paid_amount >= 0),
    paid_amount_currency varchar(3) not null,
    credited_amount numeric(12, 2) not null check (credited_amount >= 0),
    credited_amount_currency varchar(3) not null,
    outstanding_amount numeric(12, 2) not null check (outstanding_amount >= 0),
    outstanding_amount_currency varchar(3) not null,
    created_at timestamp(6) not null,
    updated_at timestamp(6) not null,
    constraint fk_invoice_student_current_account foreign key (student_current_account_id, currency)
        references student_current_account (id, currency),
    constraint uk_invoice_id_account unique (id, student_current_account_id),
    constraint uk_invoice_id_currency unique (id, currency),
    constraint uk_invoice_number unique (invoice_number),
    constraint ck_invoice_amount_currencies check (lines_total_currency = currency and discounts_total_currency = currency
        and total_currency = currency and paid_amount_currency = currency and credited_amount_currency = currency
        and outstanding_amount_currency = currency),
    constraint ck_invoice_total_formula check (total = lines_total - discounts_total),
    constraint ck_invoice_outstanding_formula check (outstanding_amount = total - paid_amount - credited_amount),
    constraint ck_invoice_no_partial_payment check (paid_amount = 0 or outstanding_amount = 0),
    constraint ck_invoice_payment_status_only_when_issued check ((document_status = 'ISSUED') = (payment_status is not null)),
    constraint ck_invoice_issued_fields_present check (document_status <> 'ISSUED'
        or (invoice_number is not null and issue_date is not null and due_date is not null and student_snapshot is not null)),
    constraint ck_invoice_issued_fields_absent check (document_status = 'ISSUED'
        or num_nonnulls(invoice_number, issue_date, due_date, student_snapshot) = 0),
    constraint ck_invoice_due_date_not_before_issue_date check (due_date >= issue_date),
    constraint ck_invoice_payment_deadline_only_annual check (payment_deadline is null or invoice_type = 'ANNUAL_UPFRONT'),
    constraint ck_invoice_awaiting_payment_has_deadline check (document_status <> 'AWAITING_PAYMENT' or payment_deadline is not null),
    constraint ck_invoice_no_money_before_issue check (document_status = 'ISSUED' or (paid_amount = 0 and credited_amount = 0)),
    constraint ck_invoice_open_status_amounts check (payment_status not in ('PENDING', 'PAYMENT_UNDER_REVIEW', 'OVERDUE')
        or (paid_amount = 0 and outstanding_amount > 0)),
    constraint ck_invoice_paid_status_amounts check (payment_status <> 'PAID' or outstanding_amount = 0),
    constraint ck_invoice_cancelled_status_amounts check (payment_status <> 'CANCELLED'
        or (paid_amount = 0 and outstanding_amount = 0 and credited_amount = total)),
    constraint ck_invoice_zero_total_is_paid check (total > 0 or payment_status is null or payment_status = 'PAID'),
    constraint ck_invoice_debit_note_is_late_fee check ((document_type = 'DEBIT_NOTE') = (invoice_type = 'LATE_FEE')),
    constraint ck_invoice_debit_note_has_origin check ((document_type = 'DEBIT_NOTE') = (origin_invoice_id is not null)),
    constraint ck_invoice_origin_not_itself check (origin_invoice_id <> id),
    constraint ck_invoice_discarded_reason check ((document_status = 'DISCARDED') = (discarded_reason is not null))
);

alter table invoice add constraint fk_invoice_origin foreign key (origin_invoice_id, student_current_account_id)
    references invoice (id, student_current_account_id);

create index ix_invoice_account_open_by_due_date on invoice (student_current_account_id, due_date)
    where payment_status in ('PENDING', 'PAYMENT_UNDER_REVIEW', 'OVERDUE');
create index ix_invoice_payment_status_due_date on invoice (payment_status, due_date)
    where payment_status in ('PENDING', 'PAYMENT_UNDER_REVIEW');
create index ix_invoice_origin on invoice (origin_invoice_id) where origin_invoice_id is not null;
create index ix_invoice_account_document_status on invoice (student_current_account_id, document_status);

create table invoice_line (
    id bigint generated by default as identity primary key,
    invoice_id bigint not null,
    currency varchar(3) not null,
    line_number integer not null check (line_number >= 1),
    fee_type varchar(30) not null check (fee_type in ('MONTHLY_INSTALLMENT', 'ENROLLMENT_FEE', 'EXAM_FEE',
        'RETAKEN_SUBJECT_FEE', 'DEGREE_ISSUANCE_FEE', 'ADMINISTRATIVE_FEE', 'LATE_FEE')),
    concept varchar(200) not null,
    period date not null,
    program_enrollment_id bigint references program_enrollment,
    course_enrollment_id bigint references course_enrollment,
    subject_id bigint references subject,
    exam_board_registration_id bigint references exam_board_registration,
    price_revision_id bigint references price_revision,
    charge_key varchar(120) not null check (length(charge_key) > 0),
    charge_key_released_at timestamp(6),
    amount numeric(12, 2) not null check (amount > 0),
    amount_currency varchar(3) not null,
    discount_amount numeric(12, 2) not null check (discount_amount >= 0),
    discount_amount_currency varchar(3) not null,
    credited_amount numeric(12, 2) not null check (credited_amount >= 0),
    credited_amount_currency varchar(3) not null,
    constraint fk_invoice_line_invoice foreign key (invoice_id, currency) references invoice (id, currency),
    constraint uk_invoice_line_number unique (invoice_id, line_number),
    constraint ck_invoice_line_currencies check (amount_currency = currency and discount_amount_currency = currency
        and credited_amount_currency = currency),
    constraint ck_invoice_line_discount_within_amount check (discount_amount <= amount),
    constraint ck_invoice_line_credited_within_net check (credited_amount <= amount - discount_amount),
    constraint ck_invoice_line_single_enrollment check (num_nonnulls(program_enrollment_id, course_enrollment_id) <= 1),
    constraint ck_invoice_line_priced_fees_have_price_revision check (fee_type not in ('MONTHLY_INSTALLMENT', 'ENROLLMENT_FEE')
        or price_revision_id is not null)
);

create unique index uk_invoice_line_charge_key on invoice_line (charge_key) where charge_key_released_at is null;
create index ix_invoice_line_program_enrollment on invoice_line (program_enrollment_id) where program_enrollment_id is not null;
create index ix_invoice_line_course_enrollment on invoice_line (course_enrollment_id) where course_enrollment_id is not null;

create table invoice_discount (
    id bigint generated by default as identity primary key,
    invoice_line_id bigint not null references invoice_line,
    student_discount_id bigint,
    discount_type varchar(20) not null check (discount_type in ('SCHOLARSHIP', 'PROMOTION', 'ANNUAL_UPFRONT', 'COHORT_ENTRY', 'MANUAL')),
    concept varchar(200) not null,
    currency varchar(3) not null check (currency in ('ARS', 'USD')),
    base_amount numeric(12, 2) not null,
    base_amount_currency varchar(3) not null,
    discount_amount numeric(12, 2) not null,
    discount_amount_currency varchar(3) not null,
    installment_number integer,
    installments_total integer,
    constraint uk_invoice_discount_line unique (invoice_line_id),
    constraint ck_invoice_discount_currencies check (base_amount_currency = currency and discount_amount_currency = currency),
    constraint ck_invoice_discount_positive_within_base check (discount_amount > 0 and discount_amount <= base_amount),
    constraint ck_invoice_discount_installments check ((installment_number is null and installments_total is null)
        or (installment_number >= 1 and (installments_total is null or installment_number <= installments_total)))
);

create table invoice_status_change (
    id bigint generated by default as identity primary key,
    invoice_id bigint not null references invoice,
    status_kind varchar(10) not null check (status_kind in ('DOCUMENT', 'PAYMENT')),
    from_status varchar(25),
    to_status varchar(25) not null,
    event varchar(60) not null,
    reason varchar(500),
    actor_person_id bigint references person,
    actor_process varchar(80),
    business_date date,
    occurred_at timestamp(6) not null,
    constraint ck_invoice_status_change_one_actor check (num_nonnulls(actor_person_id, actor_process) = 1),
    constraint ck_invoice_status_change_values check (
        (status_kind = 'DOCUMENT' and to_status in ('DRAFT', 'AWAITING_PAYMENT', 'ISSUED', 'DISCARDED')
            and (from_status is null or from_status in ('DRAFT', 'AWAITING_PAYMENT', 'ISSUED', 'DISCARDED')))
        or (status_kind = 'PAYMENT' and to_status in ('PENDING', 'PAYMENT_UNDER_REVIEW', 'PAID', 'OVERDUE', 'CANCELLED')
            and (from_status is null or from_status in ('PENDING', 'PAYMENT_UNDER_REVIEW', 'PAID', 'OVERDUE', 'CANCELLED'))))
);

create index ix_invoice_status_change_invoice on invoice_status_change (invoice_id, occurred_at);

create table current_account_entry (
    id bigint generated by default as identity primary key,
    student_current_account_id bigint not null,
    currency varchar(3) not null,
    sequence_number bigint not null check (sequence_number >= 1),
    direction varchar(6) not null check (direction in ('DEBIT', 'CREDIT')),
    entry_type varchar(25) not null check (entry_type in ('INVOICE_ISSUED', 'DEBIT_NOTE_ISSUED', 'PAYMENT_RECEIVED',
        'CREDIT_NOTE_ISSUED', 'PAYMENT_REVERSED', 'REFUND_PAID')),
    amount numeric(12, 2) not null check (amount > 0),
    amount_currency varchar(3) not null,
    running_balance_amount numeric(12, 2) not null check (running_balance_amount >= 0),
    running_balance_amount_currency varchar(3) not null,
    running_balance_side varchar(10) not null check (running_balance_side in ('OWES', 'ZERO', 'IN_FAVOR')),
    effective_date date not null,
    recorded_at timestamp(6) not null,
    concept varchar(200) not null,
    invoice_id bigint,
    payment_id bigint,
    credit_note_id bigint,
    refund_id bigint,
    compensates_entry_id bigint,
    constraint fk_current_account_entry_account foreign key (student_current_account_id, currency)
        references student_current_account (id, currency),
    constraint fk_current_account_entry_invoice foreign key (invoice_id, student_current_account_id)
        references invoice (id, student_current_account_id),
    constraint uk_current_account_entry_id_account unique (id, student_current_account_id),
    constraint uk_current_account_entry_sequence unique (student_current_account_id, sequence_number),
    constraint uk_current_account_entry_compensates unique (compensates_entry_id),
    constraint ck_current_account_entry_currencies check (amount_currency = currency and running_balance_amount_currency = currency),
    constraint ck_current_account_entry_zero_side check ((running_balance_side = 'ZERO') = (running_balance_amount = 0)),
    constraint ck_current_account_entry_direction_by_type check (
        (entry_type in ('INVOICE_ISSUED', 'DEBIT_NOTE_ISSUED', 'PAYMENT_REVERSED', 'REFUND_PAID') and direction = 'DEBIT')
        or (entry_type in ('PAYMENT_RECEIVED', 'CREDIT_NOTE_ISSUED') and direction = 'CREDIT')),
    constraint ck_current_account_entry_source_by_type check (
        (entry_type in ('INVOICE_ISSUED', 'DEBIT_NOTE_ISSUED') and invoice_id is not null
            and num_nonnulls(payment_id, credit_note_id, refund_id, compensates_entry_id) = 0)
        or (entry_type = 'PAYMENT_RECEIVED' and payment_id is not null
            and num_nonnulls(invoice_id, credit_note_id, refund_id, compensates_entry_id) = 0)
        or (entry_type = 'PAYMENT_REVERSED' and payment_id is not null and compensates_entry_id is not null
            and num_nonnulls(invoice_id, credit_note_id, refund_id) = 0)
        or (entry_type = 'CREDIT_NOTE_ISSUED' and credit_note_id is not null
            and num_nonnulls(invoice_id, payment_id, refund_id, compensates_entry_id) = 0)
        or (entry_type = 'REFUND_PAID' and refund_id is not null
            and num_nonnulls(invoice_id, payment_id, credit_note_id, compensates_entry_id) = 0))
);

alter table current_account_entry add constraint fk_current_account_entry_compensates
    foreign key (compensates_entry_id, student_current_account_id)
    references current_account_entry (id, student_current_account_id);

create unique index uk_current_account_entry_invoice_debit on current_account_entry (invoice_id)
    where entry_type in ('INVOICE_ISSUED', 'DEBIT_NOTE_ISSUED');
create unique index uk_current_account_entry_payment_credit on current_account_entry (payment_id)
    where entry_type = 'PAYMENT_RECEIVED';
create unique index uk_current_account_entry_credit_note_credit on current_account_entry (credit_note_id)
    where entry_type = 'CREDIT_NOTE_ISSUED';
create unique index uk_current_account_entry_refund_debit on current_account_entry (refund_id)
    where entry_type = 'REFUND_PAID';
create index ix_current_account_entry_account_effective_date on current_account_entry (student_current_account_id, effective_date);

create function forbid_append_only_row_change() returns trigger language plpgsql as $$
begin
    raise exception 'append-only table %: % is not allowed', tg_table_name, tg_op using errcode = 'integrity_constraint_violation';
end;
$$;

create trigger trg_current_account_entry_append_only before update or delete on current_account_entry
    for each row execute function forbid_append_only_row_change();
create trigger trg_invoice_status_change_append_only before update or delete on invoice_status_change
    for each row execute function forbid_append_only_row_change();
```

Notas:
- `numeric(12, 2)` es la precisión de `Money` (`shared/domain/Money.java:14`); monedas con `CHECK` como `V81__money_currency_billing.sql:4`. Cada importe lleva su columna `_currency` (patrón de V81) igualada por `CHECK` a la moneda de la fila, y la moneda de la fila queda atada a la de la cuenta por las FK compuestas `(id, currency)`: la base hace imposible mezclar monedas (D-097, I-13) o cuentas (FK `(…, student_current_account_id)`).
- El trigger lanza `SQLSTATE 23000`: Spring lo traduce a `DataIntegrityViolationException` (409 por el handler existente). `invoice_line` no lleva trigger: un borrador reemplaza sus renglones con `delete`/`insert`; la inmutabilidad de un renglón emitido la dan el agregado y `updatable = false`.
- Ningún test borra filas de `current_account_entry` ni de `invoice_status_change` (el trigger lo impediría): cada test crea su alumno. Hoy ningún test de `backend/src/test/java` trunca tablas (`git grep -n -i truncate` sobre `origin/develop` no encuentra limpiezas de base).
- Sin columnas por historia (P20): `configuration_version_id` del renglón (§4.1) entra con su tabla en V2-06; las FK de `payment_id`, `credit_note_id`, `refund_id` y `student_discount_id`, en V2-04, V2-03 y V2-07.

---

## Tests

Reglas de [[Estrategia de pruebas - Motor de facturación v2]] §0: `@Tag` con cada decisión; montos con 2 decimales en `NonNegativeMoney`/`Money`; reloj `MutableClock` (vía `ApplicationTime.useClock`); integración contra Postgres real (`backend/src/test/java/com/red_escuela/backend/config/AbstractIntegrationTest.java`), **sin** `@Transactional` en tests de lock y concurrencia; hilos reales (`ExecutorService` + `CountDownLatch`). Tests de infraestructura sin decisión de negocio: `@Tag("D-051")`.

Categorías de la Estrategia §1 que toca esta fase: **Value Objects**, **Máquinas de estado**, **Emisión de facturas** (a nivel de agregado y fábrica), **Duplicados** (`charge_key`), **Cuenta corriente**, **Vencidas y atraso** (solo la parte del modelo: destino por vencimiento original), **Casos borde** (fechas, monedas). **Tiempo**: sin jobs en esta fase; la matriz temporal de abajo cubre lo que el modelo decide por fecha.

### V2-01a

| # | Clase#caso | Tipo | Dado / Cuando / Entonces | Tags |
|---|---|---|---|---|
| T-01 | `StateTransitionTableTest` (`findTargetStateFor` con fila y sin fila, inicial desde `null`, fila duplicada rechazada al construir, `listAllowedTransitions` completo) | unitario | cada caso con su resultado literal | D-051 |
| T-02 | `StatusChangeActorTest`: persona sola ok, proceso solo ok, ambos o ninguno rechazado, proceso de 81 caracteres rechazado | unitario | — | D-051 |
| T-03 | `InvoiceDocumentStatusTransitionTest` `@ExhaustiveTransitionExpectations`: los **25 pares** de la tabla del documento con su resultado literal; cada válido con cambio escribe una fila de historial `DOCUMENT` con actor y motivo; `DRAFT_CONTENT_CHANGED` no escribe; cada inválido lanza la excepción de la celda y no cambia estado, importes ni historial | unitario parametrizado | tabla de "Máquina del documento" | D-036, D-051 |
| T-04 | `InvoicePaymentStatusTransitionTest` `@ExhaustiveTransitionExpectations`: los **78 pares** con resultado literal; cada válido escribe una fila `PAYMENT`; cada inválido 409 `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` sin cambios | unitario parametrizado | tabla de "Máquina del cobro" | D-136, D-165, D-153, D-154, D-091, D-127, D-167, D-150, D-094 |
| T-05 | `InvoicePaymentStatusShapeTest#theEnumsHaveNoPartialPaymentNoWaiverAndNoWithdrawalEvent`: `InvoicePaymentStatus` no tiene `PARTIALLY_PAID` ni `WAIVED`; `InvoicePaymentEvent` no tiene ningún valor de baja, condonación ni cancelación directa | unitario | I-12 | D-136, D-165, D-142 |
| T-06 | `StateTransitionCoverageTest` (puerta) + fixture: una máquina con un evento sin expectativa hace fallar la puerta | unitario | — | D-051 |
| T-07 | `InvoiceAmountsTest`: fórmulas; monedas mezcladas → `CurrencyMismatchException`; `paid > 0` con `outstanding > 0` → `InvalidInvoiceAmountsException`; `withFullPaymentAllocated` con monto ≠ pendiente → `PartialPaymentNotAllowedException` | unitario | 80.000,00 − 40.000,00 = 40.000,00 | D-099, D-136 |
| T-08 | `InvoiceAmountsProperties` (jqwik, ≥ 1000 intentos, semilla fija): para renglones y descuentos aleatorios con 2 decimales (descuento ≤ renglón), `total = Σ renglones − Σ descuentos ≥ 0`; ninguna secuencia de `with…` válida deja `paid > 0 ∧ outstanding > 0` ni un importe negativo | propiedad | I-06, I-07 | D-099, D-075, D-136, D-171 |
| T-09 | `InvoicePaymentStatusProperties` (jqwik): secuencias aleatorias de eventos desde una factura emitida; cada paso o transiciona como dice un **modelo literal de la tabla** con importes coherentes con el predicado de los `CHECK`, o lanza excepción sin cambiar nada | propiedad | I-08 (parte de importes), I-12 | D-136, D-165 |
| T-10 | `InvoiceFactoryTest`, **un caso por `InvoiceType`** (8): borrador con sus renglones, tipo de cargo correcto, total al centavo; `ANNUAL_UPFRONT` con 10 renglones de marzo a diciembre (D-131) y con 11 rechazado; tipo de cargo ajeno → `INVOICE_LINE_NOT_ALLOWED_FOR_INVOICE_TYPE`; segundo renglón en una cuota → idem; renglones de dos inscripciones → `INVOICE_LINES_ENROLLMENT_MISMATCH`; nota de débito sin origen → rechazada | unitario | — | D-084, D-131, D-060, D-140 |
| T-11 | `InvoiceDraftDiscountTest`: renglón 80.000,00 + beca 50 % "2 de 3" → descuento 40.000,00 con `describeInstallmentProgress() = "2 de 3"`, total 40.000,00; descuento 80.000,01 → `DISCOUNT_EXCEEDS_LINE_AMOUNT`; segundo descuento en el mismo renglón → idem; descuento en otra moneda → `STUDENT_CURRENT_ACCOUNT_CURRENCY_MISMATCH` | unitario | caso de D-075 | D-075, D-073, D-097 |
| T-12 | `InvoiceIssuingTest`: emitida el 2027-03-03 con vencimiento 2027-03-13 → `ISSUED`/`PENDING`, número `F-…`, snapshot, dos filas de historial, `InvoiceIssuedEvent` en `pullRecordedDomainEvents()` (y la lista queda vacía después); vencimiento 2027-03-02 → `DUE_DATE_BEFORE_ISSUE_DATE` y sigue `DRAFT`; vencimiento igual a la emisión → ok; sin renglones → ILLEGAL_DOC | unitario | casos de D-057 | D-057 |
| T-13 | `ZeroTotalInvoiceTest`: renglón 80.000,00 + descuento 80.000,00 → total 0, `PAID` directo (historial `∅ → PAID` con `ISSUED_WITH_ZERO_TOTAL`), sin `InvoiceMarkedAsOverdue` posible (E7 ✗), `InvoicePaidEvent` registrado | unitario | caso literal de D-150 | D-150 |
| T-14 | `IssuedInvoiceImmutabilityTest`: sobre una `ISSUED`, agregar renglón o descuento → `ISSUED_INVOICE_CANNOT_BE_MODIFIED`; no existe ningún método público que cambie número, fechas, renglones, descuentos o snapshot (reflexión sobre la API pública de `Invoice`, `InvoiceLine`, `InvoiceDiscount`) | unitario | caso de D-036 | D-036, D-091 |
| T-15 | `InvoiceCreditNoteApplicationTest`: cuota 80.000,00 `PENDING`: cancelación por 80.000,00 → `CANCELLED`, acreditado 80.000,00, renglones y total intactos, historial `PENDING → CANCELLED` con `CANCELLATION_CREDIT_NOTE_APPLIED`; cancelación por 30.000,00 → 409 `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION`; reducción por 80.000,00 → `PAID` sin imputación; reducción por 30.000,00 → `PENDING` pendiente 50.000,00; sobre `PAID`: cancelación → 409, crédito libre 80.000,00 → `PAID` y `credited_amount` del renglón 80.000,00, crédito libre 80.000,01 → `CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT`; en `PAYMENT_UNDER_REVIEW` → 409 | unitario | casos de D-127, D-167, D-091 | D-127, D-167, D-091, D-165 |
| T-16 | `InvoiceDueDateBoundaryTest` (bordes de fecha, también corrido con `-Duser.timezone=UTC`): vencimiento 2028-02-29 (bisiesto), gracia 0: rechazo del comprobante el 02-29 → `PENDING`, el 03-01 → `OVERDUE` con `InvoiceMarkedAsOverdueEvent(originalDueDate = 2028-02-29)`; vencimiento 2027-03-31, gracia 3: reversión el 04-03 → `PENDING`, el 04-04 → `OVERDUE`; vencimiento 2027-03-10: reversión de una `PAID` el 03-20 → `OVERDUE` pagado 0 pendiente 80.000,00 | unitario | casos de D-154 y D-094 | D-154, D-094 |
| T-17 | `PaymentUnderReviewTest`: `PENDING` → `markPaymentUnderReview` → `PAYMENT_UNDER_REVIEW`; `markInvoiceAsOverdue` → 409 y sigue en revisión; imputación por el total → `PAID`; `OVERDUE` → `markPaymentUnderReview` → 409 | unitario | caso de D-153 (parte del modelo) | D-153, D-154 |
| T-18 | `DiscardDraftInvoiceTest`: descarte de `DRAFT` y de `AWAITING_PAYMENT` → `DISCARDED`, motivo, claves liberadas, `InvoiceDiscardedEvent`; motivo vacío → rechazado; descarte de `ISSUED` → ILLEGAL_DOC; `submitDraftForPayment` de una cuota mensual → ILLEGAL_DOC | unitario | — | D-051 |
| T-19 | `InvoiceNumberTest` + `InvoiceNumberGeneratorIT`: formato `F-00000001`/`ND-00000001`; dos llamadas concurrentes nunca devuelven el mismo número | unitario + integración | — | D-051 |
| T-20 | `InvoicePersistenceIT`: ida y vuelta de una factura emitida con 1 renglón, 1 descuento, historial y snapshot `jsonb`; los `NonNegativeMoney` vuelven con su moneda; la cuenta se abre con `openStudentCurrentAccount` | integración | — | D-171, D-097 |
| T-21 | `InvoiceSchemaConstraintIT`: **un caso por `CHECK` y FK de V91** (≈ 40), insertando por SQL una fila que viola solo esa restricción → `DataIntegrityViolationException` con el nombre de la restricción; incluye `-0,01` en cada columna de monto (I-06), `paid > 0 ∧ outstanding > 0`, `CANCELLED` con `credited ≠ total`, factura de otra cuenta como origen, renglón en USD de una factura ARS, descuento > base | integración | I-06, I-07 (parte de la fila), I-13 | D-171, D-136, D-165, D-057, D-097, D-075, D-060 |
| T-22 | `AppendOnlyHistoryIT`: `update` y `delete` sobre `invoice_status_change` → `DataIntegrityViolationException` | integración | I-17 | D-051 |
| T-23 | `ChargeKeyDuplicateConcurrencyIT`: 2 hilos guardan, sin ninguna Policy, borradores con `charge_key = PE:<id>:MONTHLY_INSTALLMENT:2027-03` → una fila; el otro hilo `DataIntegrityViolationException` (409), ninguno 500; descartar el ganador y repetir → el nuevo entra; una clave de una `ISSUED` nunca se libera | concurrencia real | caso de D-021 con la última barrera | D-009, D-021 |
| T-24 | `LegacyInvoiceCoexistenceIT` (L-01): el contexto levanta con las dos entidades `Invoice` y los dos repositorios (`legacyInvoiceRepository` e `invoiceRepository`); `ChargeIssuer` emite sobre `legacy_invoice` y la consulta nativa `sumAllocatedByPeriod` corre; la FK `payment_allocation → legacy_invoice` sigue activa | integración | — | D-051 |
| T-25 | `V91MigrationOnLegacyDataIT` (L-02): base migrada hasta V90 con una factura vieja, su ajuste y su imputación → `migrate` → las filas siguen en `legacy_invoice` con sus FK; `invoice` existe vacía | integración (Flyway `target`) | — | D-056 |
| T-26 | `ArchitectureTest` + fixture para reglas 9, 10 y 14 | unitario | — | D-051 |
| T-27 | `PolicyCatalogTest` con la sección 3 regenerada | integración | — | D-051 |
| T-28 | Toda la suite existente verde sin cambios de aserciones (solo los nombres de tabla en `BillingInvariantChecker` y `NonNegativeAmountConstraintTest`) | — | — | — |

### V2-01b

| # | Clase#caso | Tipo | Dado / Cuando / Entonces | Tags |
|---|---|---|---|---|
| T-30 | `CurrentAccountBalanceTest`: `fromSignedAmount(-550000.00) = 550.000,00 OWES`, `0 = ZERO`, `+100000.00 = IN_FAVOR`; `applyEntry` de débito y crédito cruzando el cero en los dos sentidos; `ZERO` con monto ≠ 0 rechazado | unitario | — | D-144 |
| T-31 | `CurrentAccountBalanceProperties` (jqwik): para toda secuencia de (dirección, monto > 0), `toSignedAmount` = Σ créditos − Σ débitos y `side = ZERO ⇔ amount = 0` | propiedad | I-01 en memoria | D-144 |
| T-32 | `StudentCurrentAccountGabrielExampleTest`: **caso literal de D-144**: factura 550.000,00 → saldo −550.000; recargo 50.000,00 → −600.000; matrícula 500.000,00 → −1.100.000; pago 1.100.000,00 → 0 (`ZERO`); variante con 1.200.000,00 → +100.000 `IN_FAVOR`; contracargo de ese pago → débito de 1.200.000,00 con `compensates_entry_id`, crédito original intacto, saldo −1.100.000; segunda reversión del mismo crédito → `CURRENT_ACCOUNT_ENTRY_SOURCE_MISMATCH` (y en base, el único) | unitario + integración | caso de D-144 (la parte "las tres facturas quedan PAID" es de V2-03, `@Tag("D-144")` igual con esa línea afuera) | D-144, D-094 |
| T-33 | `StudentCurrentAccountRecordingTest`: débito de factura no emitida, de otra cuenta, de un `DEBIT_NOTE` por el método de factura (y al revés) → `CURRENT_ACCOUNT_ENTRY_SOURCE_MISMATCH`; factura USD en cuenta ARS → `STUDENT_CURRENT_ACCOUNT_CURRENCY_MISMATCH`; factura de total 0 → `Optional.empty()` y la secuencia no avanza; reversión o devolución mayor al crédito sin imputar → `INSUFFICIENT_ACCOUNT_CREDIT` sin cambios | unitario | — | D-144, D-097, D-150 |
| T-34 | `InsufficientMoneyStaysAsCreditTest`: cuota 80.000,00 emitida + pago 30.000,00 → crédito sin imputar 30.000,00, saldo 50.000,00 `OWES`, la factura sigue `PENDING` con pendiente 80.000,00 | integración | caso literal de D-136 (primera mitad) | D-136, D-139 |
| T-35 | `CreditNoteCreditTest`: nota con `offset` 0 y libre 40.000,00 → crédito sin imputar +40.000,00 (D-159); nota de cancelación con `offset` 80.000,00 sobre la factura → saldo 0 y crédito sin imputar sin cambio (I-19) | integración | — | D-159, D-127, D-144 |
| T-36 | `TwoCurrenciesSamePersonIT`: alumno con carrera ARS, curso ARS y curso USD → exactamente dos cuentas; facturas de carrera y curso ARS en la misma cuenta; saldo ARS = suma de las dos | integración | caso de D-145 (sin el filtro del extracto) | D-145, D-097 |
| T-37 | `StudentCurrentAccountOperationProperties` (jqwik, generador `Arbitrary<List<BillingOperationCommand>>` de la Estrategia §5 con comandos `IssueInvoiceDebit`, `IssueDebitNoteDebit`, `ReceivePaymentCredit`, `IssueCreditNoteCredit`, `ReversePaymentCredit`, `PayRefund`): después de **cada** comando, en memoria: I-01, I-02, secuencias contiguas 1..n, `unallocated ≥ 0`, cada crédito compensado a lo sumo una vez; los comandos inválidos lanzan la excepción esperada y no cambian nada | propiedad | I-01, I-02, I-19 | D-144, D-159, D-136 |
| T-38 | `StudentCurrentAccountOperationIT`: la misma secuencia de T-37 con 3 semillas fijas, persistida con `StudentCurrentAccountService` en transacciones reales, y `BillingInvariantChecker.assertAllBillingInvariantsHold` después de cada paso | integración | I-01, I-02, I-05, I-06, I-07, I-13, I-17, I-19 | D-144 |
| T-39 | `CurrentAccountLockConcurrencyIT#twoConcurrentDebitsAreSerializedByTheAccountLock`: 2 hilos (latch de largada) bloquean la misma cuenta y registran un débito cada uno → secuencias 1 y 2, saldo corrido del 2 = del 1 + su monto, ninguna excepción | concurrencia real | — | D-144 |
| T-40 | `CurrentAccountLockConcurrencyIT#theSecondTransactionWaitsWhileTheFirstHoldsTheLock`: el hilo A bloquea y espera un latch; el hilo B intenta bloquear: a los 500 ms B no terminó; A confirma; B termina y ve `last_entry_sequence` de A | concurrencia real | — | D-144 |
| T-41 | `CurrentAccountLockConcurrencyIT#eightMixedOperationsKeepTheRunningBalanceConsistent`: 8 hilos con débitos y créditos mezclados → 8 movimientos, secuencias 1..8, I-01 e I-02 verdes, ninguna respuesta 500 | concurrencia real | — | D-144 |
| T-42 | `CurrentAccountLockConcurrencyIT#withoutTheLockTheSequenceUniqueIsTheLastBarrier`: los dos hilos cargan la cuenta con `findById` (sin lock, ruta solo de test) y registran → uno confirma, el otro `DataIntegrityViolationException` por `uk_current_account_entry_sequence`; la base queda con un movimiento | concurrencia real | — | D-144 |
| T-43 | `CurrentAccountLockConcurrencyIT#twoConcurrentOpeningsCreateOneAccount`: 2 hilos `findOrOpenAndLockStudentCurrentAccount` del mismo alumno y moneda → una fila, mismo id | concurrencia real | — | D-145 |
| T-44 | `CurrentAccountLockConcurrencyIT#theSameInvoiceIsDebitedOnlyOnce`: 2 hilos registran el débito de la misma factura → un movimiento; el otro falla por `uk_current_account_entry_invoice_debit` (409), nunca 500 | concurrencia real | — | D-144 |
| T-45 | `StudentCurrentAccountServiceTest#recordingOnAnUnlockedAccountFails`: cuenta cargada sin lock → `IllegalStateException` y nada persistido; llamado sin transacción → `IllegalTransactionStateException` (`MANDATORY`) | integración | — | D-144 |
| T-46 | `AppendOnlyAccountIT`: `update` y `delete` sobre `current_account_entry` → `DataIntegrityViolationException` | integración | — | D-144 |
| T-47 | `CurrentAccountEffectiveDateIT` (con `-Duser.timezone=UTC`; `MutableClock` en `America/Argentina/Buenos_Aires`, zona por defecto de `config/ApplicationTimeZone.java:8`, y `ApplicationTime.today()` = `LocalDate.now(clock)`, `shared/time/ApplicationTime.java:23-25`): reloj en 2027-03-11T03:30Z (00:30 en Buenos Aires) → el movimiento registrado con `ApplicationTime.today()` tiene `effective_date = 2027-03-11`; a las 02:30Z → 2027-03-10 | integración | borde de zona horaria | D-144 |
| T-48 | `ArchitectureTest` + fixture para reglas 11, 12a, 12b y 12c | unitario | — | D-051 |

### Invariantes que activa (`BillingInvariantChecker`, SQL sobre las tablas nuevas)

| # | Invariante | Entrega |
|---|---|---|
| I-05 | a lo sumo una factura no `DISCARDED`/`CANCELLED` por `charge_key` no liberada | V2-01a |
| I-06 | ningún monto negativo en las columnas de V91 | V2-01a |
| I-07 | `lines_total = Σ amount` y `discounts_total = Σ discount_amount` de sus renglones, `discount_amount` del renglón = `discount_amount` de su descuento, `total = lines_total − discounts_total ≥ 0` | V2-01a |
| I-08 (parte de importes) | estado de cobro coherente con importes (mismo predicado que los `CHECK`); la parte de fechas y comprobantes la completan V2-04 y V2-09 | V2-01a |
| I-12 | ningún `WAIVED` ni `PARTIALLY_PAID` en `invoice.payment_status` ni en `invoice_status_change` | V2-01a |
| I-13 | renglones, descuentos y movimientos en la moneda de su factura o cuenta | V2-01a |
| I-17 | el último cambio de cada clase de estado en `invoice_status_change` tiene `to_status` = estado actual; toda factura tiene su fila inicial `∅ → DRAFT` | V2-01a |
| I-01 | saldo de cada cuenta (con signo) = Σ créditos − Σ débitos | V2-01b |
| I-02 | saldo corrido de cada movimiento = el del anterior ± su monto, por `sequence_number`; `last_entry_sequence` = máximo | V2-01b |
| I-19 (**nueva**, chequeo (2) de §4.2 de la propuesta) | saldo con signo = `unallocated_credit_amount` − Σ `outstanding_amount` de las facturas `ISSUED` de la cuenta; y cada factura emitida con total > 0 tiene exactamente un débito | V2-01b |

I-19 no está en la lista de la Estrategia §2 (que llega a I-18): se agrega ahí en el PR de V2-01b.

### Matriz de escenarios temporales del PR

| # | Línea de tiempo | Jobs | Resultado esperado |
|---|---|---|---|
| E-01 | emisión 2027-01-31, vencimiento 2027-02-10; reversión el 02-10 y el 02-11 (gracia 0) | ninguno | `PENDING` / `OVERDUE` |
| E-02 | vencimiento 2028-02-29 (bisiesto); rechazo de comprobante el 02-29 y el 03-01 | ninguno | `PENDING` / `OVERDUE` con vencimiento original |
| E-03 | vencimiento 2027-03-31, gracia 3; reversión el 04-03 y el 04-04 | ninguno | `PENDING` / `OVERDUE` |
| E-04 | movimiento a las 00:30 de Buenos Aires con la JVM en UTC | ninguno | `effective_date` del día de Buenos Aires |
| E-05 | cuenta con 12 meses de débitos y créditos (secuencia de T-38), reloj avanzando un día por paso | ninguno | invariantes verdes en cada paso |

---

## Verificación

- [ ] `./mvnw clean verify` verde, también con `-Duser.timezone=UTC`; CI local en primer plano y `pgrep` vacío al terminar (lección del tablero).
- [ ] Perfil `mutation`: ≥ 90 % en `shared.domain.statemachine`, `billing.invoice.domain`, `billing.account.domain`; lista de exclusiones vacía o justificada mutante por mutante.
- [ ] `StateTransitionCoverageTest`, `PolicyCatalogTest` (sección 3 commiteada), `BillingDecisionCoverageTest` y `ArchitectureTest` verdes.
- [ ] Test por cada `CHECK`, FK, índice único y trigger de V91 (T-21, T-22, T-23, T-42, T-44, T-46).
- [ ] `flyway migrate` sobre una base con datos viejos (T-25) y sobre una vacía; `\d legacy_invoice` muestra las FK entrantes intactas.
- [ ] La suite vieja verde sin cambiar aserciones; diff del código viejo limitado a los puntos 2 a 5 de "Convivencia".
- [ ] `docs/billing/decision-registry.md` con la columna Implementación de cada D-xxx de esta fase; I-19 agregada a la Estrategia §2; códigos nuevos agregados a la tabla de errores de la propuesta.
- [ ] Descripción del PR con los nueve puntos de la Estrategia §4 (matriz D-xxx → test, categorías, matriz temporal E-01 a E-05, invariantes, PIT, catálogo, concurrencia, `verify`, gaps a "Deuda técnica y gaps de QA").
- [ ] Aviso en el PR: el seed de `demo/seed-data` deja de aplicar desde V91 (P20).

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Dos entidades y dos repositorios con nombre simple `Invoice`/`InvoiceRepository` confunden imports o chocan en Spring | `@Entity(name = "LegacyInvoice")`, `@Repository("legacyInvoiceRepository")`, regla ArchUnit 14 y T-24; plan B: renombrar la interfaz vieja |
| Hibernate no acepta el mapeo anidado de `NonNegativeMoney` con `@AttributeOverride("value.amount")` | T-20 lo prueba primero; si falla, se ajusta el mapeo a la forma final de V2-00a (las columnas no cambian) |
| Un `CHECK` de V91 rechaza una combinación válida que no se previó | T-09 (propiedades) usa el mismo predicado que los `CHECK`; T-21 prueba cada `CHECK` por separado con su caso válido y su caso inválido |
| Lock pesimista sin timeout deja hilos esperando si una operación se cuelga | Igual que el resto del repo (`CourseRepository.java:16-18` no fija timeout); las operaciones de V2-02 en adelante son cortas y bloquean una sola fila. Si aparece en carga, se agrega `jakarta.persistence.lock.timeout` con medición (decisión de infraestructura: optimizar solo con medición) |
| V91 choca con V89/V90 si las fases se mergean en otro orden | Regla de numeración de esta spec; el orquestador la asigna al mergear |

## Preguntas para Gabriel (respondidas 2026-10-07)

Todas respondidas el 2026-10-07: Q1 → D-192 (B-202), Q2 → D-193 (B-203), Q3 → D-190 (B-200), Q4 → D-198 y Q5 → D-199 (decisiones técnicas del orquestador, no preguntadas, B-204).

| # | Pregunta | Recomendación | Mientras tanto |
|---|---|---|---|
| Q1 | ¿Cómo se ve el número interno de factura? | `F-00000001` para facturas y `ND-00000001` para notas de débito, una secuencia por clase, puede tener huecos; es interno y distinto del número fiscal de AFIP (Épica 20) | la spec usa la recomendación |
| Q2 | La factura de $0 (beca del 100 %) ¿aparece como movimiento en la cuenta corriente? | No: un movimiento siempre tiene monto positivo (D-144) y la factura en $0 no cambia el saldo; el extracto la muestra igual en "facturas" con su estado `PAID` | la spec usa la recomendación |
| Q3 | Entre el merge de V2-02 (facturas nuevas) y el de V2-04/V2-05 (pagos nuevos), `develop` no podrá cobrar facturas nuevas con el flujo de pago viejo. ¿Se acepta? | Sí, sin datos reales (P20) y con la demo regenerada en V2-13; no promover `develop` a `master` hasta V2-05 | no bloquea V2-01 (en V2-01 no se rompe ningún flujo) |
| Q4 | Un documento de pago anual `AWAITING_PAYMENT` ¿puede cambiar sus renglones? | No: el alumno paga el total exacto (D-138) y cambiar renglones después de iniciar el pago rompería esa regla; si hay que cambiarlo, se descarta y se pide de nuevo | la spec usa la recomendación (celda `AWAITING_PAYMENT × DRAFT_CONTENT_CHANGED` = 409) |
| Q5 | (para la spec de V2-02) Mientras no exista `StudentDiscount` (V2-07), ¿los descuentos que V2-02 emite desde becas y promociones viejas pueden quedar sin `student_discount_id`? | Sí, nullable hasta V2-07, que agrega la FK y el `NOT NULL`; sin datos reales no hay nada que migrar | `invoice_discount.student_discount_id` nullable sin FK |
