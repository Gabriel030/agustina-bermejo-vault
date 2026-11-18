---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-03 — Imputación, notas y baja

Fase del [[Propuesta - Motor de facturación v2]] (§14). Hace que la plata de la cuenta corriente **pague facturas** (imputación de facturas completas, más vencida primero), que la deuda solo baje por **nota de crédito aprobada por el director** (incluida la cancelación por NC total → `CANCELLED`), y que la **baja** (voluntaria o por mora) no cancele ni condone nada. Es el primer consumidor real de `AuthorizationRequest`.

Obligatorios: [[Arquitectura y patrones - Motor de facturación v2]] (cuatro lugares de validación, subdominio primero, pipeline de 4 etapas, ArchUnit) y [[Estrategia de pruebas - Motor de facturación v2]] (matriz, invariantes, PIT 90 %, jqwik, `@Tag`). Se citan, no se repiten. Convenciones: [[Plan de implementación - Base compartida]].

Código citado: `origin/develop` `fcbbfe0`, rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo indicación. Lo que V2-02 renombra se nombra con el nombre nuevo y se cita el archivo de hoy.

## Entregas

Estimación de la propuesta: ~450k. Con el factor medido de las fases anteriores (×1,4) serían ~630k: no entra en un agente. Tres PR en orden de dependencia real:

| Entrega | Qué es | Migración | Depende de | Estimación base → ×1,4 |
|---|---|---|---|---|
| **V2-03a** Imputación y saldo a favor | `PaymentAllocation` v2 (fila inmutable, reversión como fila nueva), `OldestOverdueFirstAllocationStrategy`, `CurrentAccountAllocationService` (imputar y revertir), operación `ALLOCATE_ACCOUNT_CREDIT`, imputación al emitir si hay saldo a favor (D-134), reemplazo de la imputación del puente de V2-02d, invariantes I-03, I-04, I-09 | sí | V2-02d, V2-01b, V2-00c2 | ~180k → ~250k |
| **V2-03b** Notas de crédito y cancelación | `CreditNote` + `CreditNoteLine` v2 (offset / crédito libre), operaciones `ISSUE_CREDIT_NOTE` y `CANCEL_INVOICE` con `DirectorAuthorizationHandler` (primer handler real de `AuthorizationRequest`), cancelación por NC total → `CANCELLED`, re-emisión del cargo corregido, corrección del tope de crédito libre por renglón, fin de `ApplyInvoiceAdjustment`, `CreditNoteService` y `CreditApplication` viejos | sí | V2-03a | ~220k → ~310k |
| **V2-03c** Baja con deuda viva | `IssueWithdrawalCreditNoteService` + `FuturePaidMonthsWithdrawalCreditCalculator` (baja voluntaria y egreso), baja por mora sin condonar, `OutstandingDebtBlocksReenrollmentPolicy`, fin de `StudentDebtResolutionService.waive*` y de `ReinstatementDecision.WAIVE`, pedido de cancelación de las cuotas de meses posteriores a la baja (D-204) | no (salvo ajuste) | V2-03b | ~165k → ~230k (+15k por D-204, 2026-10-07) |

Total ~790k medido con el factor (contra 450k de la propuesta). V2-03c puede trabajarse en paralelo con la segunda mitad de V2-03b si el orquestador lo prefiere: solo comparte la operación `ISSUE_CREDIT_NOTE` (la baja la usa con motivo `WITHDRAWAL`).

## Depende de

- **V2-02 completa (a–d)** mergeada: el modelo viejo (`billing/entity/Invoice.java`, `InvoiceStatus`, `InvoiceAdjustment*`) ya no existe; los consumidores de cobro operan con el **puente** de V2-02d F6 (pago solo por el saldo completo, crédito en la cuenta, fila vieja de `payment_allocation` apuntando a la factura nueva). Esta fase reemplaza ese puente en lo que toca a imputación, notas y baja.
- **V2-01b** mergeada: `CurrentAccountEntry`, `StudentCurrentAccountService` (`findOrOpenAndLockStudentCurrentAccount`, `lockStudentCurrentAccount`, `recordPaymentReceivedCredit`, `recordCreditNoteIssuedCredit`, `recordPaymentReversalDebit`), `InsufficientAccountCreditException`. Hoy en `develop` solo existen `account/domain/StudentCurrentAccount.java`, `CurrentAccountBalance.java` y `CurrentAccountBalanceSide.java`; la tabla `current_account_entry` ya está en V91 (`V91__billing_v2_invoice_and_current_account.sql:228-286`) con las columnas `payment_id`, `credit_note_id` y `refund_id` **sin FK**.
- **V2-01a** mergeada (verificado en `fcbbfe0`): `Invoice.allocateFullInvoicePayment` (`invoice/domain/Invoice.java:268`), `reversePaymentAllocation` (`:277`), `applyCreditNote` (`:294`), `InvoiceCreditNoteApplication` con `CreditNoteApplicationKind` = `CANCELLATION` | `DEBT_REDUCTION` (`invoice/domain/CreditNoteApplicationKind.java`), y por renglón `credited_amount` (offset) y `free_credited_amount` (crédito libre) (`V91…sql:134-146`, `invoice/domain/InvoiceLine.java:139-162`).
- **V2-00c2 (en PR, todavía sin rama en `origin`)**: se asume el contrato de [[Fase V2-00 - Registro de decisiones y validaciones de configuración]] §"Pipeline y registro de eventos" más la entidad `AuthorizationRequest` (V92), según lo indicado por el orquestador:
  - `BillingOperation<C, R>` (`type()`, `validationPolicies()`, `processOperation(C)`, `domainEventsOf(C, R)`), `BillingOperationPipeline.runOperation`, `BillingOperationOutcome.Processed | AwaitingAuthorization(authorizationRequestId)`, `PreProcessingHandler<C>.handleBeforeProcessing`, `OperationHandlerRegistry` con handlers declarados por subdominio en `<Subdominio>OperationHandlersConfiguration`.
  - `AuthorizationRequest` (tabla en V92) con `operationType`, `operationPayload` (jsonb), `requiredRole`, `status` `PENDING | APPROVED | REJECTED | WITHDRAWN` con tabla de transiciones e historial, auditoría (`requestedBy/At`, `decidedBy/At`, `decisionReason`), y `ApproveAuthorizationRequestUseCase` / `RejectAuthorizationRequestUseCase` / `WithdrawAuthorizationRequestUseCase` que **re-ejecutan la operación** con la aprobación adjunta (la validación corre de nuevo, Arquitectura §4.1).
  - **Si V2-00c2 se mergea sin la entidad `AuthorizationRequest`** (solo con el contrato de la etapa), V2-03b la absorbe completa: +~90k base (~125k con el factor) y V2-03b pasa a ~435k; en ese caso conviene partirla en V2-03b1 (`AuthorizationRequest` + NC de reducción) y V2-03b2 (cancelación y limpieza).
- **Lo que esta fase completa de fases anteriores:** las transiciones de cobro E4–E11 que V2-01 dejó sin operación que las use; la regla de liberación de `charge_key` al cancelar que V2-01 dejó abierta ("Queda sin resolver"); el handler de autorización que V2-00c dejó como contrato; D-142/D-165, hoy `violada`/`parcial (V2-03)` en el registro.

**Queda sin resolver al terminar V2-03** (y quién lo retoma):
- `Payment` v2, comprobante con monto/fecha/número, contracargo, devolución (`Refund`, que necesita "el mismo medio de pago" del crédito original, D-159) e `Idempotency-Key`: **V2-04**. Hasta V2-04 los pagos siguen entrando por el puente de V2-02d, pero ya no imputan ellos: acreditan la cuenta y llaman a `ALLOCATE_ACCOUNT_CREDIT`.
- Reversión de imputaciones **disparada por un pago** (contracargo, revocación): el método `reverseNewestAllocationsUntilCreditCovers` nace acá y lo usa **V2-04**.
- Nota de débito del recargo y anulación de recargos por fecha de pago (`LATE_FEE_ANNULMENT`, P17): **V2-09**. El motivo existe desde esta fase.
- Beca retroactiva calculada con `InvoiceDiscountCalculator` (D-078): **V2-07**; el motivo `RETROACTIVE_SCHOLARSHIP` y la operación existen desde acá.
- Paso nocturno `ACCOUNT_CREDIT_ALLOCATION`: **V2-11a** (llama a la misma operación).
- Pantallas (notas, bandeja del director, extracto): **V2-15**.
- Baja por mora de cursos al terminar el curso (D-123) y máquina de `EnrollmentPaymentStatus`: **V2-09**. Esta fase solo garantiza que ninguna baja toque la deuda.

## Decisiones que implementa

Columna Implementación = valor que el PR deja en `docs/billing/decision-registry.md` (D-170). Cada una con al menos un test con su `@Tag`.

| ID | Qué hace esta fase | Implementación al mergear |
|---|---|---|
| D-089, D-128 | Imputación siempre a la más vencida, también si el alumno quiere pagar la matrícula para inscribirse | `implementada` |
| D-138 | Lado imputación: la imputación ignora qué facturas eligió el alumno; el checkout por el total exacto es V2-04/V2-05 | `parcial (V2-04)` |
| D-139 | Crédito que no cubre la siguiente factura completa queda sin imputar; la imputación se detiene en la primera que no alcanza | `implementada` |
| D-140 | Orden documento por documento, factura de origen antes que sus notas de débito | `parcial (V2-09)` (la ND nace en V2-09; el orden ya se testea con una ND creada por fábrica) |
| D-134 | Saldo a favor: a la más vencida; sin deuda, a la próxima factura emitida (corre al emitir) | `implementada` (el flag configurable llega en V2-06) |
| D-136 | Imputación solo por el pendiente completo (`FullInvoicePaymentOnlyPolicy`); sin pagos parciales | `parcial (V2-04)` (el registro de pago v2) |
| D-144 | Imputación y reversión mueven `unallocated_credit_amount`; la plata vive en la cuenta | `implementada` |
| D-094 | Reversión de imputación como fila nueva, factura a `PENDING`/`OVERDUE` según vencimiento original | `parcial (V2-04)` (el disparador es el pago) |
| D-127 | Cancelar = NC por el total impago → `CANCELLED`, sin editar la factura; único camino | `implementada` |
| D-091 | Una `PAID` no se cancela; lo emitido no se ajusta (se elimina el endpoint de ajustes si V2-02d no lo hizo) | `implementada` |
| D-165 | Sin condonación: toda reducción de deuda es NC con motivo aprobada por el director | `implementada` |
| D-166 | Matrícula emitida que se quiere bajar → NC aprobada por el director | `implementada` |
| D-167 | NC no de cancelación que deja una impaga en 0 → `PAID` | `implementada` |
| D-150 | I-04 acepta `PAID` sin imputación solo con total 0 o cubierta por NC | `parcial (V2-07)` (sin cambio) |
| D-159 | Crédito libre de una NC (baja, factura pagada) queda a favor en la cuenta | `parcial (V2-04)` (la devolución) |
| D-141 | Baja voluntaria: mes en curso no se acredita; NC `WITHDRAWAL` solo por renglones de meses posteriores ya pagados | `implementada` |
| D-046 | Egreso con pago anual: NC por meses no usados con el mismo cálculo | `implementada` |
| D-142 | Ninguna baja cancela ni condona; reinscripción, reactivación y alta bloqueadas con deuda de una inscripción dada de baja | `implementada` |
| D-147 | Baja por mora solo al cierre del cuatrimestre, sin cancelar deuda (`SuspendedEnrollmentClosureService` sin `WAIVE_DEBT`) | `implementada` |
| D-078 | NC `RETROACTIVE_SCHOLARSHIP` sobre factura emitida (offset si impaga, libre si pagada) | `parcial (V2-07)` |
| D-183 | Imputación y NC síncronas dentro de la operación; solo avisos por listener | `parcial (V2-04)` |
| D-184 | Avisos de NC, cancelación y pedido de autorización después del commit | `parcial (V2-04)` |
| D-202 | Corrección de una cuota mal emitida: cancelación por NC `BILLING_ERROR`/`CANCELLATION` libera la `charge_key` y el cargo se reemite por el circuito normal; si el error es solo monto de más, NC parcial | `implementada` |
| D-203 | NC `WITHDRAWAL` de la baja automática, sin aprobación; la devolución en dinero la aprueba el director | `implementada` (la devolución, `parcial (V2-04)`) |
| D-204 | Baja con cuotas de meses posteriores emitidas e impagas: pedido de NC `CANCELLATION` por esas cuotas, aprobado por el director; la deuda de meses cursados sigue viva | `implementada` |
| D-205 | Egreso con saldo a favor: mismo circuito que la baja | `implementada` (la devolución, `parcial (V2-04)`) |
| D-216 | NC y cancelaciones: las del director se emiten directo, las del administrativo van a Aprobaciones | `implementada` (pantalla, V2-15) |
| D-036, D-097, D-171, D-145 | Suman cobertura (NC en la moneda de la cuenta, montos `NonNegativeMoney`, la factura no se edita) | sin cambio |

Decisiones que esta fase no toca aunque nombren la baja o la NC: D-148 (recargo congelado, V2-09), D-123 (cursos, V2-09), D-153/D-154 (comprobante, V2-04). D-125 quedó **resuelta por D-134** (2026-10-07): el pago sin facturas abiertas queda a favor y cubre la próxima; no agrega código, lo cubre F1 (T-A07).

---

## Flujos (spec funcional)

### F1. La plata de la cuenta paga facturas completas, más vencida primero (V2-03a; D-089, D-128, D-139, D-140, D-134)

Quién: el sistema, cada vez que entra crédito a la cuenta (pago aprobado, NC con crédito libre) o se emite una factura con saldo a favor; el personal puede forzarla desde el legajo.

1. Con la cuenta bloqueada, se listan las facturas emitidas impagas (`PENDING`, `OVERDUE`; las `PAYMENT_UNDER_REVIEW` también, porque el comprobante no es plata todavía) ordenadas por `due_date` ascendente; empate: factura antes que sus notas de débito (`origin_invoice_id`), después `issue_date`, después `id`.
2. Mientras el crédito sin imputar alcance el `outstanding` **completo** de la siguiente, se imputa entera (`PaymentAllocation` por ese total, la factura pasa a `PAID`).
3. Se detiene en la primera que no alcanza: **no saltea** a una más nueva y barata.
4. Lo que sobra queda como crédito sin imputar (saldo a favor si no hay deuda).

Criterios:
- Dado cuota marzo 80.000,00 (`OVERDUE`) + ND recargo marzo 4.000,00 + cuota abril 80.000,00, cuando entra un crédito de 82.000,00, entonces marzo `PAID`, la ND y abril siguen impagas, crédito sin imputar 2.000,00 (caso literal D-140).
- Dado cuota 80.000,00 y crédito 30.000,00, entonces ninguna imputación y la cuota sigue impaga con pendiente 80.000,00; con otros 50.000,00, se imputa completa (D-139).
- Dado cuota vencida de febrero 80.000,00 y matrícula 50.000,00 que el alumno quiere pagar para inscribirse, cuando entran 50.000,00, entonces nada se imputa (la de febrero va primero y no alcanza) (D-128).
- Dado saldo a favor 100.000,00 y ninguna deuda, cuando se emite la cuota de abril 80.000,00, entonces queda `PAID` en la misma operación de emisión y el saldo a favor baja a 20.000,00 (D-134).
- Dado crédito sin imputar 85.000,00 con una cuota de 80.000,00, entonces `PAID` y 5.000,00 a favor (sobrepago, flujo 8.5.2).

### F2. Reversión de imputaciones (V2-03a; D-094)

Cuando la cuenta pierde crédito (un débito compensatorio que deja `unallocated` < 0 si se aplicara), se revierten imputaciones **de la más nueva a la más vieja** hasta que el crédito alcance; cada factura revertida vuelve a `PENDING` u `OVERDUE` según su vencimiento original y gracia. En esta fase lo dispara un test y queda listo para V2-04.

- Dado cuota marzo (vence 10/3) y abril (vence 10/4) pagadas por un crédito de 160.000,00, cuando el 20/4 se revierte el crédito completo, entonces se revierte primero abril y luego marzo, las dos `OVERDUE`, dos filas de reversión, y ninguna imputación se revierte dos veces.

### F3. Nota de crédito aprobada por el director (V2-03b; D-165, D-167, D-166, D-078, D-159)

Quién: administrativo o director, desde el legajo, sobre una factura emitida. Motivos (`CreditNoteReason`): `RETROACTIVE_SCHOLARSHIP`, `BILLING_ERROR`, `CANCELLATION`, `LATE_FEE_ANNULMENT`, `WITHDRAWAL`.

1. El usuario indica factura, motivo, texto de justificación (obligatorio) y monto por renglón.
2. Validación (`CREDIT_NOTE_ISSUING`): renglones de la factura, monto ≤ acreditable del renglón, distribución coherente, factura no en `PAYMENT_UNDER_REVIEW`, motivo permitido.
3. Si lo pide un **administrativo** (D-216): se crea un `AuthorizationRequest` `PENDING` (rol requerido `DIRECTOR`), respuesta 202 con su id; nada cambia en la factura ni en la cuenta; aviso a directores. Si lo pide el **director**: se procesa directo (la aprobación es la suya, auditada como tal; mismo criterio que D-095 "el director modifica directo").
4. Al aprobar, se valida **de nuevo** (si la factura se pagó entre medio, la distribución cambia y se rechaza al reanudar).
5. Procesamiento: número `NC-00000001` (D-192), renglones, movimiento `CREDIT_NOTE_ISSUED` en la cuenta (crédito por offset + libre), `Invoice.applyCreditNote`. Destino: factura impaga → todo a `offset`; factura `PAID` → todo crédito libre (sube el saldo a favor y corre la imputación, F1).

Criterios:
- Dado un administrativo que pide una NC `BILLING_ERROR` de 30.000,00 sobre una cuota impaga de 80.000,00, entonces 202, `AuthorizationRequest` `PENDING`, la factura sigue con pendiente 80.000,00 y la cuenta no tiene movimiento nuevo; cuando el director aprueba, entonces NC emitida, pendiente 50.000,00, estado sin cambio, aviso al administrativo y al alumno (D-165).
- Dado una NC `RETROACTIVE_SCHOLARSHIP` de 80.000,00 sobre una impaga de 80.000,00, entonces `PAID` sin imputación (D-167).
- Dado una NC `RETROACTIVE_SCHOLARSHIP` de 40.000,00 sobre una cuota `PAID`, entonces la factura sigue `PAID` y la cuenta gana 40.000,00 a favor (D-078, D-159).
- Dado una matrícula emitida impaga de 50.000,00 que dirección quiere bajar, cuando el director emite NC `BILLING_ERROR` por el total, entonces `CANCELLED`; un administrativo no puede hacerlo sin aprobación (D-166).
- Dado una factura `PAYMENT_UNDER_REVIEW`, cuando se pide una NC, entonces 409 `PENDING_BANK_TRANSFER_ON_INVOICE`.
- Dado un preceptor o un alumno, entonces 403.
- Dado un pedido aprobado cuya factura se pagó entre el pedido y la aprobación (NC `BILLING_ERROR` con offset), entonces la operación se rechaza al reanudar con `CREDIT_NOTE_DISTRIBUTION_MISMATCH`, el pedido queda `APPROVED` con resultado "rechazado al reanudar" y no hay NC.

### F4. Cancelar una factura emitida (V2-03b; D-127, D-091)

1. "Anular factura" sobre una `PENDING` u `OVERDUE` sin pagos: motivo `CANCELLATION`, `BILLING_ERROR` o `LATE_FEE_ANNULMENT` y justificación.
2. Mismo circuito de autorización que F3 (administrativo → director).
3. Se emite una NC por el **total impago**, todo `offset`; la factura pasa a `CANCELLED` por el evento `CANCELLATION_CREDIT_NOTE_APPLIED`; renglones, total y fechas no cambian.
4. Si el motivo es `BILLING_ERROR` o `CANCELLATION` y el renglón es un cargo programado (cuota, matrícula), se **libera su `charge_key`** y el cargo corregido se reemite por el circuito normal (D-202). Si el error es solo un monto de más, no se cancela: alcanza una NC parcial `BILLING_ERROR` (F3).

Criterios:
- Dado la cuota 102 de 80.000,00 `OVERDUE`, cuando el director la cancela por `BILLING_ERROR`, entonces NC de 80.000,00, `CANCELLED`, historial `OVERDUE → CANCELLED`, saldo de la cuenta sube 80.000,00, y la emisión siguiente del mismo período puede volver a emitir esa cuota (flujo 8.13).
- Dado una `PAID`, cuando se intenta cancelar, entonces 409 `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` (D-091).
- Dado una NC `CANCELLATION` por 30.000,00 sobre una de 80.000,00, entonces 409 y nada cambia.
- Dado una cuota emitida con 90.000,00 en vez de 80.000,00, cuando se corrige con NC parcial `BILLING_ERROR` de 10.000,00, entonces la factura sigue emitida con pendiente 80.000,00, su `charge_key` no se libera y no se reemite nada (D-202).
- Dado `POST /invoices/{id}/adjustments`, entonces 404 (no existe).

### F5. Baja voluntaria y egreso (V2-03c; D-141, D-142, D-046, D-159)

1. Al dar de baja una inscripción (voluntaria) o aprobar un egreso, se calcula el crédito: solo renglones `MONTHLY_INSTALLMENT` de **períodos posteriores al mes de la baja** de facturas `PAID`; el mes en curso nunca; lo impago nunca.
2. Si hay crédito: NC `WITHDRAWAL` (todo crédito libre) **automática, sin aprobación del director** (no reduce deuda: no hay `offset`; D-203) y el crédito queda a favor en la cuenta (D-159). Si hay deuda en la cuenta, F1 imputa ese crédito a la más vencida.
3. Las facturas impagas de **meses cursados** (hasta el mes de la baja inclusive) quedan `PENDING`/`OVERDUE`: ninguna se cancela (D-142).
4. Las cuotas **de períodos posteriores al mes de la baja ya emitidas e impagas** (pago único de curso, D-039; emisiones adelantadas) no se cancelan solas: la baja genera **un pedido de cancelación por NC `CANCELLATION`** de esas cuotas (`CANCEL_INVOICE` por cada una, agrupadas en el mismo `AuthorizationRequest`), que aprueba el director; si la baja la registra el director, se emite directo (D-204, D-216). No es condonación: es un cargo por un servicio que no se presta. Los borradores no emitidos de esos períodos se descartan sin NC.
5. El crédito a favor de la baja o del egreso se devuelve solo a pedido del alumno, con aprobación del director (D-159, D-205; V2-04c).

Criterios:
- Caso A (flujo 8.6): baja el 15/5/2027, mensual, mayo emitida e impaga → sin NC, mayo sigue impaga y es deuda.
- Caso B: baja el 15/5/2027 con factura anual `PAID` (10 renglones de 80.000,00) → NC `WITHDRAWAL` de 560.000,00 (junio a diciembre), mayo no se acredita, factura anual sigue `PAID`, saldo +560.000,00 a favor.
- Caso C: baja el 15/5 con mayo `PAID` y junio `PAID` (pagado por adelantado como cuota mensual) → NC por junio solamente.
- Egreso aprobado en octubre con factura anual pagada → NC por noviembre y diciembre (D-046), crédito a favor, sin devolución hasta que se pida (D-205).
- Caso D (D-204): curso con mayo, junio y julio emitidas e impagas, baja el 15/5 por el administrativo → pedido `PENDING` por junio y julio, mayo sigue impaga; el director aprueba → junio y julio `CANCELLED`, mayo sigue como deuda. Si el director rechaza, las tres siguen impagas.

### F6. Baja por mora sin condonar y deuda que bloquea la vuelta (V2-03c; D-142, D-147, D-165)

1. Al cierre del cuatrimestre en que se suspendió, la inscripción pasa a `WITHDRAWN_FOR_NONPAYMENT`; sus facturas siguen `OVERDUE`. No se emite ninguna nota.
2. Reinscripción, reactivación o alta nueva del alumno: `OutstandingDebtBlocksReenrollmentPolicy` rechaza con 409 `OUTSTANDING_DEBT_BLOCKS_REENROLLMENT` si tiene facturas emitidas `PENDING`, `PAYMENT_UNDER_REVIEW` u `OVERDUE` de **cualquier** inscripción dada de baja (voluntaria o por mora), de cualquier año y cualquier oferta.
3. La reinscripción solo admite saldar: desaparece la decisión `WAIVE`.

Criterios:
- Flujo 8.15: suspendido en abril de 2027, baja al cierre, cuotas `OVERDUE`, cuenta en −160.000,00; en febrero de 2028 pide reinscribirse → 409; paga 160.000,00 → imputación de las dos, saldo 0 → la reinscripción pasa.
- Dado un alumno que se dio de baja voluntaria de un curso con una cuota impaga, cuando se inscribe a una carrera, entonces 409 (la deuda de un curso dado de baja bloquea, §4.11).
- Dado `POST /students/{id}/reinstatement/program/{programId}` con `decision = WAIVE`, entonces 400 (valor inexistente).

---

## Patrón de diseño usado

- **Strategy** — `OldestOverdueFirstAllocationStrategy` (implementa `AccountCreditAllocationStrategy.planFullInvoiceAllocations(NonNegativeMoney unallocatedCredit, List<OpenInvoiceView> openInvoices)`): el orden de imputación es una política de negocio que podría variar por instituto (hoy una sola, P19). Se elige sobre un método privado del servicio porque queda pura (sin Spring ni repositorios), testeable con tablas literales y PIT, y porque el servicio solo orquesta (Arquitectura §2). Alternativa descartada: un `ORDER BY` en el repositorio que decide solo, porque esconde la regla "se detiene en la primera que no alcanza".
- **Aggregate + registro de solo agregado** — `PaymentAllocation` es inmutable; revertir es otra fila con `reverses_allocation_id` (único). Reutiliza el criterio de `CurrentAccountEntry` de V2-01b (D-144).
- **State con tabla declarativa** — se **reutiliza tal cual** `InvoicePaymentStatusStateMachine` de V2-01a (eventos E4–E11). Esta fase no agrega estados ni eventos a la factura. Agrega la máquina de `CreditNote` solo si hace falta (no: la NC nace emitida y es inmutable; no tiene estados).
- **Pipeline / Template Method + Chain of Responsibility** — reutiliza `BillingOperationPipeline` de V2-00c2. Operaciones nuevas: `AccountCreditAllocationOperation`, `CreditNoteIssuingOperation`, `InvoiceCancellationOperation`, `WithdrawalCreditNoteIssuingOperation`.
- **Chain of Responsibility (pre-procesamiento): `DirectorAuthorizationHandler`** — primer handler real de autorización: si el actor no es `DIRECTOR` y el contexto no trae aprobación, crea el `AuthorizationRequest` y corta. Registrado en `NoteOperationHandlersConfiguration` para `ISSUE_CREDIT_NOTE` y `CANCEL_INVOICE`. Agregar otro ámbito con aprobación (devolución en V2-04, configuración en V2-06) es registrar el mismo handler, sin tocar casos de uso.
- **Specification / Policy + Composite** — momentos nuevos `PAYMENT_ALLOCATION`, `CREDIT_NOTE_ISSUING`, `INVOICE_CANCELLATION`, `ENROLLMENT_ELIGIBILITY` (este último lo usa enrollment por la API pública de billing, D-185).
- **Calculator (Strategy pura)** — `FuturePaidMonthsWithdrawalCreditCalculator.calculateWithdrawalCredit(List<InvoiceLineView>, YearMonth withdrawalMonth)`: puro, mismas razones que el resto de calculadoras (PIT 90 %).
- **Puerto (inversión de dependencia)** — `EnrollmentDebtGuard` (interfaz pública de billing, implementada en `billing.account.service`) que `enrollment` llama antes de inscribir, reactivar o reinscribir: enrollment no depende de repositorios de billing (regla ArchUnit 3, D-185).
- **Domain Events + registro de Spring Modulith** — eventos nuevos en `billing.events`: `CreditNoteIssuedEvent`, `InvoiceCancelledEvent` (ya existe en `invoice/domain/event/`, se publica por la operación), `AccountCreditAllocatedEvent`, `AuthorizationRequestedEvent` (de V2-00c2). Listeners de aviso `@ApplicationModuleListener` idempotentes (D-183, D-184).

## Decisiones de diseño (técnicas, con su motivo)

1. **La imputación no mira el pago.** `PaymentAllocation` v2 no tiene `payment_id`: dice qué factura quedó pagada, con qué monto (= su pendiente) y con qué `effective_date` (el `effective_date` del movimiento de crédito que completó la cobertura, FIFO sobre créditos). Motivo: G14 (la plata vive en la cuenta) y N10; evita el "pago parcial encubierto" de imputar un pago a varias facturas en partes.
2. **`effective_date` de la imputación** = fecha del crédito (FIFO) que hizo alcanzar el crédito sin imputar al pendiente. Se calcula en el servicio recorriendo los movimientos de crédito no consumidos; lo usa V2-09 para P17. Se guarda también `allocated_on` (fecha de negocio de la operación).
3. **Liberación de `charge_key` al cancelar** (pregunta que V2-01 dejó para acá, P1): por defecto técnico, la NC `CANCELLATION`/`BILLING_ERROR` total marca `charge_key_released_at` en los renglones de la factura cancelada (`InvoiceLine.releaseChargeKey`, `invoice/domain/InvoiceLine.java:135`, hoy solo usado al descartar borradores). Una `LATE_FEE_ANNULMENT` no libera (un recargo anulado no se re-emite). **Confirmado por Gabriel (D-202, 2026-10-07)**; precisa la propuesta §4.3 ("una emitida nunca libera su clave").
4. **Corrección del tope de crédito libre por renglón (gap encontrado en V2-01a).** Hoy `InvoiceLine.calculateFreeCreditableAmount()` = neto − `freeCreditedAmount` (`invoice/domain/InvoiceLine.java:160-162`) y el `CHECK` es `free_credited_amount <= amount - discount_amount` (`V91…sql:144`), independiente del offset. Permite acreditar dos veces: cuota 80.000,00 con NC de reducción de 40.000,00 (offset) que después se paga (40.000,00) admite una NC libre de 80.000,00 → 120.000,00 acreditados sobre un neto de 80.000,00. Contradice la propuesta §4.6 ("por renglón, Σ acreditado ≤ neto"; "crédito libre ≤ paid"). V2-03b cambia a acreditable libre = neto − `credited` − `free_credited`, agrega `CHECK (credited_amount + free_credited_amount <= amount - discount_amount)` y la Policy `CreditNoteDistributionPolicy` valida `crédito libre ≤ paid_amount` de la factura.
5. **El director no se pide autorización a sí mismo.** `DirectorAuthorizationHandler` deja pasar si el actor tiene rol `DIRECTOR` y registra `approvedByRequester = true` en la NC (auditoría). Coherente con D-095/D-110.
6. **NC de baja sin aprobación.** `WITHDRAWAL` nunca tiene offset (no reduce deuda, solo devuelve meses pagados no usados, D-141), así que `CreditNoteApprovedByDirectorPolicy` no aplica (I1 habla de reducción de deuda). **Confirmado por Gabriel (D-203, 2026-10-07).**
7. **Cancelación de meses posteriores a la baja (D-204).** La baja no llama a `applyCreditNote`: crea un `AuthorizationRequest` de la operación `CANCEL_INVOICE` (una por factura, mismo pedido) con motivo `CANCELLATION` y justificación generada ("Baja del dd/mm: período posterior a la baja"). Así la cancelación sigue el único camino de D-127 y la aprobación de D-165, y la baja en sí nunca toca una factura impaga (I-09).

## Diseño técnico

### Paquetes

```
billing/account/        (existe) + domain/PaymentAllocation, service/CurrentAccountAllocationService,
                        service/OldestOverdueFirstAllocationStrategy, service/EnrollmentDebtGuardService,
                        operation/AccountCreditAllocationOperation, policy/..., repository/PaymentAllocationRepository
billing/note/           domain/CreditNote, CreditNoteLine, CreditNoteReason, CreditNoteNumber;
                        operation/CreditNoteIssuingOperation, InvoiceCancellationOperation, WithdrawalCreditNoteIssuingOperation;
                        policy/...; usecase/...; service/FuturePaidMonthsWithdrawalCreditCalculator;
                        controller/CreditNoteController; dto/...; NoteOperationHandlersConfiguration; NotePolicySetsConfiguration
billing/authorization/  (de V2-00c2) + service/DirectorAuthorizationHandler
billing/events/         CreditNoteIssuedEvent, AccountCreditAllocatedEvent, InvoiceCancelledEvent (movido o reexpuesto)
```

`V2_BILLING_PACKAGES` (ArchUnit) suma `billing.note..` y `billing.authorization..`.

### `PaymentAllocation` (tabla `payment_allocation`, `@Immutable`)

La tabla vieja `payment_allocation` (`billing/entity/PaymentAllocation.java:14-37`, con `payment_id`) la conserva el puente de V2-02d. V2-03a la **renombra** a `legacy_payment_allocation` si V2-02d no la borró, y crea la nueva:

| Campo | Columna | Regla |
|---|---|---|
| `id` | `id` | |
| `studentCurrentAccountId` | `student_current_account_id` | FK compuesta `(invoice_id, student_current_account_id)` → `invoice` |
| `invoiceId` | `invoice_id` | |
| `amount` (`NonNegativeMoney`) | `amount`, `amount_currency` | > 0; = pendiente de la factura al imputar |
| `effectiveDate` | `effective_date` | fecha de pago aplicable (P17) |
| `allocatedOn` | `allocated_on` | fecha de negocio |
| `reversesAllocationId` | `reverses_allocation_id` | nulo en una imputación; único; misma factura |
| `reason` | `reason` | obligatorio en una reversión |
| `actorPersonId` / `actorProcess` | | `StatusChangeActor` |
| `recordedAt` | `recorded_at` | |

```java
static PaymentAllocation recordFullInvoiceAllocation(Invoice invoice, NonNegativeMoney amount, LocalDate effectiveDate, LocalDate allocatedOn, StatusChangeActor actor)
PaymentAllocation recordAllocationReversal(LocalDate reversedOn, String reason, StatusChangeActor actor)
boolean isReversal()
```

### `StudentCurrentAccount` (agregado de V2-01b): métodos nuevos

```java
void consumeUnallocatedCreditForAllocation(NonNegativeMoney amount)
void restoreUnallocatedCreditFromReversedAllocation(NonNegativeMoney amount)
```

Exigen moneda de la cuenta; el primero exige `unallocated ≥ amount` (`InsufficientAccountCreditException`). No crean movimientos: la imputación no es un hecho económico (el crédito ya entró), solo reparte el crédito (§4.2).

### `CreditNote` y `CreditNoteLine` (tablas `credit_note` y `credit_note_line`)

La tabla `credit_note` vieja (`billing/entity/CreditNote.java:18-68`, saldo a favor "consumible", `CreditNoteStatus` `AVAILABLE/PARTIALLY_CONSUMED/CONSUMED`) y `credit_application` se borran en V2-03b (la base de facturación está vacía, P20/D-056).

| `CreditNote` | Columna | Regla |
|---|---|---|
| `id`, `version` | | |
| `creditNoteNumber` | `credit_note_number` | `NC-` + 8 dígitos (D-192), secuencia `credit_note_number_seq`, único |
| `studentCurrentAccountId`, `currency` | | FK compuesta con la factura |
| `invoiceId` | `invoice_id` | obligatoria, factura `ISSUED` de la misma cuenta |
| `reason` | `reason` (`CreditNoteReason`) | `CANCELLATION`, `BILLING_ERROR`, `LATE_FEE_ANNULMENT`, `RETROACTIVE_SCHOLARSHIP`, `WITHDRAWAL` |
| `justification` | `justification` | no vacía, ≤ 1000 |
| `offsetAmount`, `freeCreditAmount`, `totalAmount` | 3 pares monto/moneda | `total = offset + free > 0` |
| `issueDate` | `issue_date` | |
| `authorizationRequestId` | `authorization_request_id` | FK a `authorization_request`; nulo si la emitió el director o es `WITHDRAWAL` |
| `issuedByPersonId`, `issuedByProcess` | | |

`CreditNoteLine`: `invoiceLineNumber`, `amount` (> 0), `offsetPart`, `freePart`. `@Immutable` las dos.

```java
static CreditNote issueCreditNoteForInvoice(Invoice invoice, CreditNoteReason reason, String justification,
        List<CreditNoteLineRequest> lines, CreditNoteNumber number, LocalDate issueDate, Long authorizationRequestId, StatusChangeActor actor)
InvoiceCreditNoteApplication toInvoiceCreditNoteApplication()
```

El destino se deriva del estado de la factura (impaga → todo offset; `PAID` → todo libre); el usuario no lo elige. `kind` = `CANCELLATION` si el motivo es de cancelación **y** cubre todo el pendiente; si no, `DEBT_REDUCTION` (o crédito libre).

### Operaciones (pipeline de V2-00c2)

| Operación | Momento | Pre | Procesamiento | Eventos |
|---|---|---|---|---|
| `ALLOCATE_ACCOUNT_CREDIT` | `PAYMENT_ALLOCATION` | — | `CurrentAccountAllocationService.allocateAccountCreditToOldestInvoices(lockedAccount, businessDate, actor)` | `InvoicePaidEvent` por factura, `AccountCreditAllocatedEvent` |
| `ISSUE_CREDIT_NOTE` | `CREDIT_NOTE_ISSUING` | `DirectorAuthorizationHandler` | NC + `recordCreditNoteIssuedCredit` + `applyCreditNote` + imputación si hubo crédito libre | `CreditNoteIssuedEvent` (+ `InvoicePaidEvent` si quedó en 0) |
| `CANCEL_INVOICE` | `INVOICE_CANCELLATION` | `DirectorAuthorizationHandler` | NC total + `CANCELLED` + liberar clave | `CreditNoteIssuedEvent`, `InvoiceCancelledEvent` |
| `ISSUE_WITHDRAWAL_CREDIT_NOTE` | `CREDIT_NOTE_ISSUING` (sin la regla de aprobación) | — | NC `WITHDRAWAL` libre + imputación | `CreditNoteIssuedEvent` |

`ALLOCATE_ACCOUNT_CREDIT` se invoca **dentro** de la transacción de otra operación (pago del puente, NC, emisión) con la cuenta ya bloqueada: se expone como `CurrentAccountAllocationService` (puerto del subdominio, `MANDATORY`) y la operación standalone sirve al botón del legajo y al paso nocturno.

### Servicios de dominio

```java
@Service
public class CurrentAccountAllocationService {
    @Transactional(propagation = MANDATORY)
    public List<PaymentAllocation> allocateAccountCreditToOldestInvoices(StudentCurrentAccount lockedAccount, LocalDate businessDate, StatusChangeActor actor)
    @Transactional(propagation = MANDATORY)
    public List<PaymentAllocation> reverseNewestAllocationsUntilCreditCovers(StudentCurrentAccount lockedAccount, NonNegativeMoney creditToRemove,
            LocalDate businessDate, int gracePeriodDays, String reason, StatusChangeActor actor)
}

public final class OldestOverdueFirstAllocationStrategy implements AccountCreditAllocationStrategy {
    public List<PlannedInvoiceAllocation> planFullInvoiceAllocations(NonNegativeMoney unallocatedCredit, List<OpenInvoiceView> openInvoices)
}

public final class FuturePaidMonthsWithdrawalCreditCalculator {
    public List<CreditNoteLineRequest> calculateWithdrawalCredit(List<PaidInstallmentLineView> paidLines, YearMonth withdrawalMonth)
}

public interface EnrollmentDebtGuard {
    void verifyNoOutstandingDebtFromWithdrawnEnrollments(Long studentId);
    void verifyNoOverdueDebtForNewEnrollment(Long studentId);
}
```

`reverseNewestAllocationsUntilCreditCovers`: mientras `unallocated < creditToRemove`, toma la imputación vigente más nueva (`allocated_on` desc, `id` desc), registra la reversión, `Invoice.reversePaymentAllocation(businessDate, grace, actor, reason)` y `restoreUnallocatedCreditFromReversedAllocation`. La gracia viene de `LatePaymentSettings` vigente.

`EnrollmentDebtGuard` reemplaza `StudentDebtResolutionService.verifyNoDebt` (`billing/service/StudentDebtResolutionService.java:36-40`, hoy solo mira `OVERDUE` de cualquier inscripción). Usos: `enrollment/service/ProgramEnrollmentService.java:102`, `enrollment/service/CourseEnrollmentService.java:93` y la reinscripción. `verifyNoOverdueDebtForNewEnrollment` conserva el comportamiento actual (P2, configurable en V2-09/V2-06 con `blockNewEnrollmentsWhenOverdue`); `verifyNoOutstandingDebtFromWithdrawnEnrollments` es la regla nueva G12.

### Policies (lugar (b))

| Policy | Momento | Regla | Violación | Decisiones |
|---|---|---|---|---|
| `PaymentAllocationSameAccountPolicy` | `PAYMENT_ALLOCATION` | factura de la cuenta y moneda (respaldo FK) | `PAYMENT_ALLOCATION_ACCOUNT_MISMATCH` | D-097 |
| `FullInvoicePaymentOnlyPolicy` | `PAYMENT_ALLOCATION` | monto = pendiente | `PARTIAL_PAYMENT_NOT_ALLOWED` | D-136 |
| `OldestOverdueFirstAllocationOrderPolicy` | `PAYMENT_ALLOCATION` | el plan respeta el orden y se detiene en la primera que no alcanza | `ALLOCATION_ORDER_VIOLATED` (500 si ocurre: error de programación) | D-089, D-128, D-139, D-140 |
| `PaymentAllocationReversedOnlyOncePolicy` | reversión | no revertida antes | `PAYMENT_ALLOCATION_ALREADY_REVERSED` | D-094 |
| `CreditNoteLineWithinCreditableAmountPolicy` | `CREDIT_NOTE_ISSUING` | renglón ≤ neto − offset − libre ya acreditado | `CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT` | D-165 |
| `CreditNoteDistributionPolicy` | `CREDIT_NOTE_ISSUING` | offset ≤ pendiente, libre ≤ pagado | `CREDIT_NOTE_DISTRIBUTION_MISMATCH`, `CREDIT_NOTE_REFUND_EXCEEDS_PAID_AMOUNT` | D-165 |
| `NoPendingPaymentOnInvoicePolicy` | `CREDIT_NOTE_ISSUING`, `INVOICE_CANCELLATION` | factura no `PAYMENT_UNDER_REVIEW` | `PENDING_BANK_TRANSFER_ON_INVOICE` | D-153 |
| `CreditNoteJustificationRequiredPolicy` | ídem | justificación no vacía | `CREDIT_NOTE_JUSTIFICATION_REQUIRED` | D-165 |
| `CreditNoteApprovedByDirectorPolicy` | ídem (verifica que el contexto llegue con aprobación o actor director; el handler es quien crea el pedido) | — | `CREDIT_NOTE_DIRECTOR_APPROVAL_REQUIRED` | D-165 |
| `CancellationByFullCreditNotePolicy` | `INVOICE_CANCELLATION` | cubre todo el pendiente y `paid = 0` | `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` | D-127, D-091 |
| `CancellationReasonPolicy` | `INVOICE_CANCELLATION` | motivo ∈ {`CANCELLATION`, `BILLING_ERROR`, `LATE_FEE_ANNULMENT`} | `INVALID_CREDIT_NOTE_REASON` | D-127 |
| `FuturePaidMonthsWithdrawalCreditPolicy` | baja | solo renglones de meses posteriores pagados | — (calcula) | D-141 |
| `WithdrawalKeepsOutstandingDebtPolicy` | baja | la baja no emite NC con offset ni toca impagas | — | D-142 |
| `OutstandingDebtBlocksReenrollmentPolicy` | `ENROLLMENT_ELIGIBILITY` | sin impagas de inscripciones dadas de baja | `OUTSTANDING_DEBT_BLOCKS_REENROLLMENT` | D-142 |

### Endpoints

| Método y ruta | Rol | Respuesta |
|---|---|---|
| `POST /invoices/{id}/credit-notes` `{ reason, justification, lines: [{ lineNumber, amount }] }` | ADMINISTRATIVO, DIRECTOR | 201 `CreditNoteResponse` (director) / 202 `{ authorizationRequestId }` (administrativo) |
| `POST /invoices/{id}/cancellations` `{ reason, justification }` | ADMINISTRATIVO, DIRECTOR | 201 / 202 |
| `GET /students/{id}/credit-notes` | ADMINISTRATIVO, DIRECTOR | lista (reemplaza `identity/controller/StudentController.java:113`) |
| `GET /me/credit-notes` | ALUMNO | ídem del alumno (hoy `billing/controller/MeInvoiceController.java:67`) |
| `POST /students/{id}/current-account/allocations` | ADMINISTRATIVO, DIRECTOR | 200 con las imputaciones hechas |
| aprobar/rechazar/retirar | de V2-00c2 (`/authorization-requests/{id}/approve` …) | — |

Se eliminan: `POST /students/{id}/credit-notes` (`identity/controller/StudentController.java:119`, `CreateManualCreditNoteService`: NC "manual" sin factura ni aprobación, viola D-165), `POST /invoices/{id}/adjustments` si sigue (`billing/controller/InvoiceController.java:43-45`), `ReinstatementDecision.WAIVE` (`enrollment/entity/ReinstatementDecision.java:4`) y su rama en `enrollment/controller/ReenrollmentController.java:34-36,45-47`.

DTO: `CreateCreditNoteRequest(String reason, String justification, List<CreditNoteLineAmountRequest> lines)`, `CancelInvoiceRequest(String reason, String justification)`, `CreditNoteResponse(Long id, String creditNoteNumber, Long invoiceId, String invoiceNumber, String reason, String justification, Money offsetAmount, Money freeCreditAmount, Money totalAmount, LocalDate issueDate, Long authorizationRequestId, List<CreditNoteLineResponse> lines)`. Textos al usuario en castellano; `reason` se traduce en el front (V2-15).

### Código viejo que se reemplaza (violaciones actuales del registro)

| Hoy | Problema | En esta fase |
|---|---|---|
| `billing/service/SuspendedEnrollmentClosureService.java:36,93-96` (`WAIVE_DEBT` sobre `PENDING`/`OVERDUE` al cierre) | viola D-142/D-165 (registro: `violada (V2-03)`) | V2-02d F6 ya la deja "sin condonar" con el puente. V2-03c **verifica** que no quede ninguna escritura sobre facturas en la baja por mora, quita `CLOSURE_REASON` ("deuda del cohorte cancelada"), agrega `WithdrawalKeepsOutstandingDebtPolicy` y los tests con `@Tag("D-142")`. Si V2-02d no lo hizo, lo hace acá |
| `billing/service/EnrollmentWithdrawalCreditService.java:80` (`invoice.cancel` de todas las `PENDING` en la baja voluntaria) y `:72` (filtra por período de la factura, no por renglón) | viola D-142, D-127 | se reemplaza por `IssueWithdrawalCreditNoteService` (+`UseCase`) y la calculadora por renglón; se llama desde `ProgramEnrollmentService.java:141`, `CourseEnrollmentService.java:219` y `graduation/usecase/graduationrequest/ApproveGraduationRequestService.java:73` |
| `billing/service/StudentDebtResolutionService.java:43-70` (`waiveDebtForProgram/Course`) | viola D-165 | se borra con la clase; `verifyNoDebt` → `EnrollmentDebtGuard` |
| `billing/service/CreditNoteService.java:50` (`consumeForInvoice`, saldo a favor como NC consumible) y `PaymentMethod.CREDIT_BALANCE` (`billing/entity/PaymentMethod.java`) | saldo a favor fuera de la cuenta | se borran; el saldo a favor es `unallocated_credit_amount` y se imputa con F1 |
| `CreateManualCreditNoteService` | NC sin factura ni aprobación | se borra |

### Repositorios y excepciones

```java
public interface PaymentAllocationRepository extends Repository<PaymentAllocation, Long> {
    PaymentAllocation save(PaymentAllocation allocation);
    List<PaymentAllocation> findCurrentAllocationsByAccountNewestFirst(Long studentCurrentAccountId);
    Optional<PaymentAllocation> findCurrentAllocationByInvoiceId(Long invoiceId);
}
public interface CreditNoteRepository extends Repository<CreditNote, Long> { ... }
```

`InvoiceRepository` gana `findOpenIssuedInvoicesByAccountOrderedForAllocation(Long accountId)` (usa `ix_invoice_account_open_by_due_date`, `V91…sql:107`) y `existsUnpaidInvoiceOfWithdrawnEnrollmentByStudentId(Long studentId)`.

Excepciones nuevas (lanzadas solo por Policies o el dominio, regla ArchUnit 1): `PaymentAllocationAccountMismatchException` (409), `PaymentAllocationAlreadyReversedException` (409), `CreditNoteDistributionMismatchException` (400), `CreditNoteRefundExceedsPaidAmountException` (409), `PendingBankTransferOnInvoiceException` (409), `CreditNoteDirectorApprovalRequiredException` (409), `CreditNoteJustificationRequiredException` (400), `OutstandingDebtBlocksReenrollmentException` (409). Reutiliza `CreditNoteExceedsCreditableAmountException` e `IllegalInvoicePaymentStatusTransitionException` de V2-01a. Se borran `InsufficientCreditBalanceException`, `CreditNoteNotFoundException` vieja, `InvalidCreditNoteReasonException` vieja (reemplazada), `StudentInDebtException` (→ `OutstandingDebtBlocksEnrollmentException` con el mismo código que hoy si el front lo usa).

### Observabilidad

- `info` por imputación (`cuenta, factura, monto, effectiveDate, creditoSinImputarRestante`) y por reversión (`motivo`); `info` por NC (`numero, factura, motivo, offset, libre, authorizationRequestId`); `warn` cuando una NC aprobada se rechaza al reanudar (`authorizationRequestId`, violaciones).
- Métricas Micrometer: `billing.allocations.created`, `billing.allocations.reversed`, `billing.credit_notes.issued{reason}`, `billing.authorization_requests.pending{operation}` (gauge).
- Soporte diagnostica con: extracto (`current_account_entry`), `payment_allocation` vigente por factura e `invoice_status_change`; el catálogo (`docs/billing/policy-catalog.md`) lista las Policies y el handler por operación.

## Migración

Número: siguiente libre al abrir cada PR (V92 = V2-00c2; V2-02a/V2-02d toman los suyos).

V2-03a:

```sql
alter table payment_allocation rename to legacy_payment_allocation;
create table payment_allocation (
    id bigint generated by default as identity primary key,
    student_current_account_id bigint not null,
    invoice_id bigint not null,
    amount numeric(12, 2) not null check (amount > 0),
    amount_currency varchar(3) not null,
    effective_date date not null,
    allocated_on date not null,
    reverses_allocation_id bigint unique references payment_allocation (id),
    reason varchar(500),
    actor_person_id bigint references person (id),
    actor_process varchar(80),
    recorded_at timestamp(6) not null,
    constraint fk_payment_allocation_invoice_account foreign key (invoice_id, student_current_account_id)
        references invoice (id, student_current_account_id),
    constraint ck_payment_allocation_reversal_reason check (reverses_allocation_id is null or reason is not null),
    constraint ck_payment_allocation_actor check (num_nonnulls(actor_person_id, actor_process) = 1)
);
```

"Una imputación vigente por factura" no se puede expresar con un índice parcial (depende de otra fila: la reversión), y una columna `reversed_by_allocation_id` rompería la inmutabilidad. Se implementa con un **trigger** `forbid_second_current_allocation` (antes de insertar una imputación, falla si existe otra imputación de la misma factura sin reversión), (con la cuenta ya bloqueada por la operación, así que no hay carrera entre dos inserciones), más el `unique (reverses_allocation_id)` y el trigger append-only existente `forbid_append_only_row_change` (`V91…sql:288-292`) sobre la tabla. Si la FK compuesta `(id, student_current_account_id)` no existe en `invoice`, se agrega el `unique` que la soporte (V91 ya lo hace para `current_account_entry`, verificar al implementar). Si V2-02d ya borró la tabla vieja, se omite el `rename`.

V2-03b:

```sql
drop table if exists credit_application;
drop table if exists credit_note_source_invoice;
drop table if exists credit_note;
create sequence credit_note_number_seq;
create table credit_note (... columnas de la tabla de arriba ...,
    constraint ck_credit_note_total check (total_amount = offset_amount + free_credit_amount and total_amount > 0),
    constraint fk_credit_note_invoice_account foreign key (invoice_id, student_current_account_id) references invoice (id, student_current_account_id));
create table credit_note_line (id ..., credit_note_id bigint not null references credit_note (id), invoice_line_number integer not null,
    amount numeric(12,2) not null check (amount > 0), offset_part numeric(12,2) not null check (offset_part >= 0),
    free_part numeric(12,2) not null check (free_part >= 0), ..._currency varchar(3) not null,
    constraint ck_credit_note_line_parts check (amount = offset_part + free_part),
    constraint uk_credit_note_line unique (credit_note_id, invoice_line_number));
alter table current_account_entry add constraint fk_current_account_entry_credit_note
    foreign key (credit_note_id) references credit_note (id);
alter table invoice_line drop constraint ck_invoice_line_free_credited_within_net;
alter table invoice_line add constraint ck_invoice_line_total_credited_within_net
    check (credited_amount + free_credited_amount <= amount - discount_amount);
create trigger trg_credit_note_append_only before update or delete on credit_note
    for each row execute function forbid_append_only_row_change();
create trigger trg_credit_note_line_append_only before update or delete on credit_note_line
    for each row execute function forbid_append_only_row_change();
```

(Los nombres exactos de las tablas viejas de NC se verifican con `\d` al implementar; la base de facturación está vacía, P20.)

V2-03c: sin DDL salvo que `ReinstatementDecision` esté persistido como texto con `CHECK` (verificar); en ese caso, recrear el `CHECK` sin `WAIVE`.

## Tests

Reglas de la Estrategia §0 (`@Tag` por decisión, montos con 2 decimales, `MutableClock`, Testcontainers sin `@Transactional` en lock y concurrencia, hilos reales). Categorías que toca: **Máquinas de estado** (uso de E4–E11 desde operaciones, `AuthorizationRequest` en su primer ámbito real), **Cuenta corriente: saldo a favor y en contra**, **Duplicados**, **Tiempo**, **Casos borde**, **Vencidas** (vuelta a `OVERDUE` por reversión).

### V2-03a

| # | Clase#caso | Tipo | Dado / Cuando / Entonces | Tags |
|---|---|---|---|---|
| T-A01 | `OldestOverdueFirstAllocationStrategyTest` (tabla literal): orden por vencimiento; empate factura antes que su ND; se detiene en la primera que no alcanza; crédito 0 → plan vacío; crédito exacto | unitario | caso literal D-140 (82.000,00) | D-089, D-139, D-140 |
| T-A02 | `OldestOverdueFirstAllocationStrategyProperties` (jqwik ≥ 1000): Σ planificado ≤ crédito; cada ítem = pendiente completo; nunca hay una factura sin imputar anterior a una imputada | propiedad | I-03 | D-136, D-139 |
| T-A03 | `CurrentAccountAllocationServiceIT#creditAllocatesFullInvoicesOldestFirst` | integración | F1 criterio 1 | D-089, D-140, D-144 |
| T-A04 | `#insufficientCreditLeavesInvoiceUnpaid` y `#secondCreditCompletesTheInvoice` | integración | F1 criterio 2 | D-139, D-136 |
| T-A05 | `#enrollmentFeeDoesNotJumpTheQueue` | integración | F1 criterio 3 | D-128 |
| T-A06 | `#creditInFavorPaysTheNextIssuedInvoice` (emisión por `InvoiceIssuingOperation` con saldo +100.000,00) | integración | F1 criterio 4 | D-134 |
| T-A07 | `#overpaymentStaysInFavor` | integración | 85.000,00 sobre 80.000,00 → +5.000,00 | D-134, D-144 |
| T-A08 | `#reversalGoesNewestFirstAndBackToOverdue` (`MutableClock` 20/4) | integración | F2 | D-094 |
| T-A09 | `#allocationIsNeverReversedTwice` + respaldo `unique(reverses_allocation_id)` con la Policy desactivada | integración | 409, nunca 500 | D-094 |
| T-A10 | `PaymentAllocationConcurrencyIT#twoCreditsAtTheSameTimeAllocateEachInvoiceOnce` (2 hilos acreditan 80.000,00 c/u con dos cuotas) | concurrencia real | dos imputaciones, una por factura, I-01..I-04 | D-136, D-144 |
| T-A11 | `#secondCurrentAllocationForTheSameInvoiceIsRejectedByTheDatabase` (trigger) | integración | `DataIntegrityViolationException` | D-136 |
| T-A12 | `AllocationEffectiveDateTest`: créditos del 5/3 (30.000,00) y del 12/3 (50.000,00) → imputación de 80.000,00 con `effective_date` 12/3 | integración | P17 (insumo de V2-09) | D-139 |
| T-A13 | `BridgePaymentNowCreditsAndAllocatesIT`: el pago del puente de V2-02d (efectivo por 80.000,00) acredita y la imputación la hace `CurrentAccountAllocationService`; `legacy_payment_allocation` sin filas nuevas | integración | — | D-089, D-144 |
| T-A14 | `BillingInvariantChecker` activa I-03, I-04, I-09 + `CurrentAccountAllocationProperties` (jqwik, generador de V2-01b + comandos `AllocateCredit`, `ReverseCredit`) con invariantes después de cada comando | propiedad + integración | I-01..I-04, I-09, I-19 | D-144, D-136 |
| T-A15 | ArchUnit: `PaymentAllocation` y su repositorio append-only (regla 11 ampliada) | unitario | — | D-051 |

### V2-03b

| # | Clase#caso | Tipo | Dado / Cuando / Entonces | Tags |
|---|---|---|---|---|
| T-B01 | Un test unitario por Policy de la tabla (tabla de casos y bordes, p. ej. renglón 80.000,00 con 40.000,00 offset: libre de 40.000,00 ok, 40.000,01 rechazado) | unitario | — | D-165, D-127, D-153 |
| T-B02 | `CreditNoteFreeCreditCapTest`: el caso del gap (reducción 40.000,00 + pago + NC libre 80.000,00) → 409 `CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT`; por SQL, `credited + free_credited > neto` → violación del `CHECK` nuevo | unitario + integración | Decisión de diseño 4 | D-165 |
| T-B03 | `DirectorAuthorizationHandlerTest`: administrativo sin aprobación → `AwaitingAuthorization`; director → pasa con `approvedByRequester`; contexto con aprobación → pasa | unitario | — | D-165 |
| T-B04 | `CreditNoteAuthorizationFlowIT` (F3 criterio 1): 202, `AuthorizationRequest` `PENDING`, 0 movimientos, 0 filas de NC, una publicación de `AuthorizationRequestedEvent`; aprobar → NC, movimiento, pendiente 50.000,00; aviso al administrativo y al alumno después del commit (Awaitility) | integración | caso de D-165 | D-165, D-184 |
| T-B05 | `#approvalRevalidatesAndRejectsWhenInvoiceWasPaidMeanwhile` | integración | F3 último criterio | D-165 |
| T-B06 | `#rejectedRequestLeavesNoTrace` y `#withdrawnRequestLeavesNoTrace` | integración | — | D-165 |
| T-B07 | `RetroactiveScholarshipCreditNoteIT`: impaga 80.000,00 + NC 80.000,00 → `PAID` sin imputación (I-04 lo acepta); pagada + NC 40.000,00 → libre, +40.000,00 a favor y, si hay deuda, imputada a la más vencida | integración | D-167, D-078 | D-167, D-078, D-159 |
| T-B08 | `InvoiceCancellationIT` (flujo 8.13): `OVERDUE` → `CANCELLED`, NC 80.000,00, historial, saldo +80.000,00, `InvoiceCancelledEvent`; renglones y total iguales al centavo antes y después | integración | caso de D-127 | D-127, D-036 |
| T-B09 | `#paidInvoiceCannotBeCancelled`, `#partialCancellationIsRejected`, `#underReviewCannotBeCancelled` | integración | 409 y nada cambia | D-091, D-127, D-153 |
| T-B10 | `#cancelledByBillingErrorReleasesChargeKeyAndTheChargeCanBeReissued` (emisión del mismo período después) / `#lateFeeAnnulmentDoesNotReleaseTheKey` | integración | D-202 (Decisión 3) | D-127, D-009, D-202 |
| T-B10b | `#partialBillingErrorCreditNoteDoesNotReleaseTheKey` | integración | F4 criterio de NC parcial | D-202 |
| T-B16 | `#directorCreditNoteIsIssuedDirectlyAndAdministrativeOneWaits` (201 vs 202) | integración | F3 paso 3 | D-216 |
| T-B11 | `EnrollmentFeeCancelledByDirectorIT` | integración | F3 criterio 4 | D-166 |
| T-B12 | `CreditNoteConcurrencyIT#twoCreditNotesOnTheSameLineNeverExceedItsNet` (2 hilos, director, 50.000,00 c/u sobre 80.000,00) | concurrencia real | una entra, la otra 409; nunca 500 | D-165 |
| T-B13 | `CreditNoteNumberIT`: `NC-00000001` correlativo; dos concurrentes nunca repiten | integración | — | D-192 |
| T-B14 | `LegacyAdjustmentAndManualCreditNoteEndpointsRemovedIT`: `POST /invoices/{id}/adjustments` y `POST /students/{id}/credit-notes` → 404/405 | integración | — | D-091, D-165 |
| T-B15 | Karate: `credit-notes.feature` (administrativo pide, director aprueba, alumno ve la NC en `GET /me/credit-notes`), con roles 403 | E2E API | — | D-165 |

### V2-03c

| # | Clase#caso | Tipo | Dado / Cuando / Entonces | Tags |
|---|---|---|---|---|
| T-C01 | `FuturePaidMonthsWithdrawalCreditCalculatorTest` (tabla): casos A, B y C de F5; baja el día 1 y el último día del mes; baja en diciembre (sin meses posteriores); renglones impagos nunca; matrícula nunca | unitario | caso de D-141 | D-141 |
| T-C02 | `VoluntaryWithdrawalIT` casos A y B (flujo 8.6) con `MutableClock` 15/5/2027 | integración | F5 | D-141, D-142, D-159 |
| T-C03 | `#withdrawalCreditPaysOldestDebtFirst` (anual pagado + ND/cuota de curso vencida en la misma cuenta) | integración | — | D-134, D-159 |
| T-C04 | `GraduationCreditNoteIT` (egreso en octubre) | integración | F5 último criterio | D-046 |
| T-C05 | `SuspendedEnrollmentTermEndWithdrawalIT`: al cierre, `WITHDRAWN_FOR_NONPAYMENT`, facturas siguen `OVERDUE`, 0 NC, 0 movimientos nuevos, I-09 verde | integración | caso de D-142 | D-142, D-147, D-165 |
| T-C06 | `ReenrollmentBlockedByDebtIT` (flujo 8.15 completo, `MutableClock` abril 2027 → febrero 2028) | integración temporal | F6 | D-142 |
| T-C07 | `#courseDebtBlocksNewProgramEnrollment`, `#reactivationIsBlocked`, `#paymentUnderReviewStillBlocks` | integración | F6 | D-142 |
| T-C08 | `#waiveDecisionNoLongerExists` (400) | integración | — | D-165 |
| T-C09 | `WithdrawalNeverTouchesUnpaidInvoicesProperties` (jqwik: secuencias de emisión, pago y baja) | propiedad | I-09 | D-142 |
| T-C10 | ArchUnit: ninguna clase de `..enrollment..` ni de baja llama a `applyCreditNote` con `CANCELLATION` (fixture que falla); la baja solo crea el pedido de `CANCEL_INVOICE` | unitario | — | D-142, D-204 |
| T-C11 | `WithdrawalCancelsFutureIssuedInstallmentsOnlyWithDirectorApprovalIT` (caso D de F5): administrativo → pedido `PENDING` por junio y julio; aprobado → `CANCELLED`; rechazado → siguen impagas; mayo siempre impaga; director → directo | integración temporal | caso de D-204 | D-204, D-142, D-216 |
| T-C12 | `#withdrawalCreditNoteNeedsNoAuthorization` (0 `AuthorizationRequest` al emitir la NC `WITHDRAWAL`) | integración | caso de D-203 | D-203 |
| T-C13 | `#graduationCreditStaysInFavorUntilRequested` | integración | caso de D-205 | D-205, D-159 |

### Matriz de escenarios temporales del PR (Estrategia §4)

| # | Línea de tiempo | Jobs | Resultado |
|---|---|---|---|
| E1 | marzo–mayo 2027: cuota marzo vence 10/3, gracia 5; pago 82.000,00 el 20/4 con ND de marzo creada por fábrica | barrido de vencidas del puente | marzo `PAID`, ND impaga, 2.000,00 a favor |
| E2 | 31/3 → 30/4 (fin de mes) y 29/2/2028 (bisiesto): reversión el día del vencimiento + gracia y el siguiente | — | `PENDING` / `OVERDUE` en el borde exacto |
| E3 | baja el 15/5/2027 con anual pagado; reinscripción en febrero 2028 con una cuota de curso impaga | cierre de ciclo del puente | NC junio–diciembre, 409 hasta pagar |
| E4 | corrida a las 00:30 Buenos Aires con `TZ=UTC` | — | `effective_date` y `allocated_on` en fecha local |

Invariantes activos después de cada paso: I-01..I-09, I-12, I-13, I-17, I-19.

## Verificación

- `./mvnw clean verify` (también con `TZ=UTC`), `./mvnw -P mutation verify` ≥ 90 % en `billing.account.domain`, `billing.account.service` (estrategia), `billing.note.domain`, `billing.note.policy`, `billing.note.service` (calculadora).
- `git grep -n "WAIVE\|waive\|consumeForInvoice\|CREDIT_BALANCE\|CreateManualCreditNote" -- backend/src/main frontend/src` → 0.
- `git grep -n "\.cancel(" -- backend/src/main/java/com/red_escuela/backend/billing` → 0.
- `docs/billing/decision-registry.md` con las columnas de la tabla de decisiones; `BillingDecisionCoverageTest` verde; catálogo regenerado (momentos y operaciones nuevos, handler de autorización).
- Reporte de QA endpoint por endpoint (`docs/context/testing.md`): `POST /invoices/{id}/credit-notes` (administrativo, director, preceptor, cada violación), `POST /invoices/{id}/cancellations`, aprobar/rechazar el pedido, `POST /students/{id}/current-account/allocations`, reinscripción con y sin deuda.
- Checklist de "hecho" de la Estrategia §4 con la matriz D-xxx → test.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| V2-00c2 llega sin `AuthorizationRequest` | absorberlo en V2-03b (ver "Depende de") con el corte b1/b2 |
| El índice "una imputación vigente por factura" no se puede expresar como índice parcial | trigger + test T-A11 con la Policy desactivada |
| Liberar `charge_key` al cancelar contradice §4.3 | resuelto: D-202 lo confirma y precisa §4.3; T-B10 y T-B10b fijan los dos lados |
| Front roto por endpoints eliminados (NC manual, ajustes, `WAIVE`) | el front de esas pantallas se adapta en el mismo PR (ocultar acciones) hasta V2-15; `git grep` del front en Verificación |
| Concurrencia NC + imputación sobre la misma factura | todo bajo el lock de la cuenta (V2-01b); T-A10, T-B12 |

## Preguntas para Gabriel

**Todas respondidas por Gabriel el 2026-10-07** (registro D-202 a D-205 y D-125 → D-134; bitácora B-206 a B-210). Se conserva el texto de cada pregunta.

- **P1 — Respondida → D-202:** (a) la cancelación por error de facturación libera la clave y se reemite por el circuito normal; si el error es solo monto de más, NC parcial (c). Pregunta original: **Re-emitir un cargo cancelado por error de facturación.** Si se cancela la cuota de marzo porque el monto estaba mal, ¿cómo se emite la correcta? (a) la cancelación por `BILLING_ERROR`/`CANCELLATION` libera la clave del cargo y se vuelve a emitir por el circuito normal; (b) la cancelación nunca libera la clave y la corrección es una factura nueva de cargo suelto (sin "cuota N" ni período); (c) no se re-emite: si el monto estaba de más, se usa una NC parcial de `BILLING_ERROR` en vez de cancelar. **Recomiendo (a)**, con (c) como práctica preferida cuando el error es solo de monto.
- **P2 — Respondida → D-125 resuelta por D-134:** (a). Pregunta original: **D-125, pago adelantado de cuotas que todavía no existen.** Con la cuenta corriente, lo que entra sin factura queda a favor y se aplica a la próxima emitida (D-134). ¿Se da D-125 por resuelta con D-134? (a) sí; (b) no: rechazar pagos sin facturas abiertas. **Recomiendo (a).**
- **P3 — Respondida → D-203:** (a) automática; devolver dinero sí lo aprueba el director. Pregunta original: **NC de la baja sin aprobación del director.** La NC `WITHDRAWAL` no reduce deuda (devuelve meses ya pagados), así que la recomendación es emitirla automáticamente al dar la baja. ¿(a) automática; (b) también la aprueba el director? **Recomiendo (a)**; la devolución en dinero sí la aprueba el director (D-159, V2-04).
- **P4 — Respondida → D-204:** (b) NC aprobada por el director, solo meses posteriores a la baja; no es condonación y la deuda de meses cursados sigue viva. Pregunta original: **Cuotas de meses futuros emitidas de antemano e impagas al darse de baja** (hoy el pago único de curso emite N cuotas juntas, D-039, y el modo `REVIEW` puede dejar borradores). D-142 dice que la deuda no se cancela por la baja; pero esas cuotas cobran meses que el alumno no va a cursar. (a) quedan como deuda viva (lectura literal de D-142); (b) se cancelan con NC `CANCELLATION` aprobada por el director, solo las de períodos posteriores al mes de la baja; (c) se cancelan automáticamente por la baja. **Recomiendo (b)**: no es condonación de un servicio prestado sino corrección de un cargo por un servicio que no se presta, y queda con aprobación del director (D-165). Los borradores no emitidos se descartan sin NC (no son deuda).
- **P5 — Respondida → D-205:** (a) mismo circuito que la baja. Pregunta original: **Egreso con saldo a favor (D-046).** D-159 dice que la NC de la **baja** queda a favor y se devuelve a pedido. ¿Vale igual para el **egreso**? (a) sí, mismo circuito; (b) al egresar se devuelve siempre. **Recomiendo (a)**.

---

## Definition of Ready (9-oct-2026)

Revisión previa a programar V2-03b y V2-03c (Protocolo de agentes, "Reglas agregadas 9-oct-2026"). Contrastada contra `origin/develop` `5c9ea40d`, la rama `refactor/fase-v2-03a-allocation` (`fe04090d`, V100), el registro del repo (`docs/billing/decision-registry.md`) y el de Obsidian (hasta D-234). Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo indicación. Las preguntas de negocio abiertas están en el archivo de orquestación `DOR-V2-03bc.md` (Q1…Q11). **Respondidas el 9-oct**: ver "Respuestas de Gabriel (9-oct)" abajo; ya no quedan filas bloqueadas.

### Respuestas de Gabriel (9-oct)

Gabriel respondió las 11 preguntas y las 4 contradicciones de `DOR-V2-03bc.md` el 9-oct-2026 (consolidado `DECISIONES-DOR-2026-10-09.md`). Quedaron en el [[Registro de decisiones de facturación]] como D-236, D-237 y D-245 a D-253 (bitácora B-240 y B-241). Ninguna fila de esta DoR queda bloqueada por una pregunta: las marcas "(Qn)" de las tablas se reemplazaron por la decisión que las resuelve.

| Pregunta | Opción elegida | Decisión |
|---|---|---|
| Q1 — ¿Qué cancelaciones se reemiten solas? | (a) El motivo decide: error de facturación se reemite corregida; cancelación no se reemite (salvo que la inscripción ya no facture); la matrícula que baja dirección va con cancelación | D-245 |
| Q2 — Baja por mora: meses posteriores | (a) Mismo tratamiento que la baja voluntaria (con el año pagado, nada: D-236) | D-246 |
| Q3 — Pagos sobre cuotas con pedido de cancelación pendiente | (a) Quedan fuera de la aplicación automática hasta que el director decida | D-247 |
| Q4 — Pago anual emitido e impago en la baja | (a) NC de reducción por los renglones de los meses posteriores, con aprobación del director (mismo pedido de D-204) | D-248 |
| Q5 — Descuento anual en la NC de la baja | (a) con nota, **cambiada por chat**: **con el año pagado por adelantado no se devuelve ni se acredita nada**, ni en la baja ni en el egreso; el alumno acepta esa condición antes de pagar el año | **D-236** (reemplaza D-046 y, para el anual, D-141, D-203 y D-205) |
| Q6 — Matrícula del año siguiente | (a) con nota, **precisada por chat**: pagada **no se devuelve**; emitida e impaga, si el año no empezó, se anula (pedido de cancelación); la del año en curso no se toca | **D-237** |
| Q7 — Fecha de la baja | (b) La informa quien registra, hacia atrás dentro de un límite (sugerido: el mes anterior), auditada | D-249 (el borde exacto del límite, a confirmar) |
| Q8 — Quién registra la baja y baja del legajo | (a) Administrativo y director (el preceptor no); la baja del legajo se rechaza con inscripciones activas | D-250 |
| Q9 — Reactivar | (a) No existe: volver es una inscripción nueva; se borra el endpoint vacío | D-251 |
| Q10 — Pago cerca del cierre de la admisión | (a) Manda la fecha del pago o de subida del comprobante, hasta el cierre inclusive | D-252 |
| Q11 — ¿Vencen los pedidos de NC o cancelación? | (a) No vencen; se revalidan al aprobar | D-253 |
| Contradicciones 1–4 | De acuerdo con las propuestas. La 2 queda anotada en el registro: D-229 precisa D-165 (la NC automática por vencimiento de la admisión no pasa por el director) | D-165 (nota), D-245, D-246, D-250, D-251 |

**Otras decisiones del 9-oct que tocan esta fase.**
- **D-238 (becas sin retroactivo):** no existe más la NC de beca retroactiva. Sale de V2-03b el motivo `RETROACTIVE_SCHOLARSHIP` y la emisión de NC desde `ScholarshipGrantSupport`; si hay que compensar algo ya emitido, es una NC por error de facturación aprobada por el director (B-11 reescrito).
- **D-242 (comprobante de curso rechazado):** la factura se anula y la anulación libera el cargo; esto cierra la deuda conocida de V2-03a ("pedir de nuevo un curso tras comprobante rechazado tira `DuplicateChargeException`"), que ya estaba asignada a V2-03b2. Test nuevo B-34.
- **D-244 (documentación fiscal):** toda NC referencia la factura que ajusta, guarda la fecha del hecho y va al mismo receptor. Test nuevo B-35 en V2-03b1.

**Filas de la tabla de tests que cambian o se eliminan.**

| Fila | Qué pasa | Por |
|---|---|---|
| **B-10** | **Se elimina**: no hay NC de beca retroactiva; D-167 queda sin escenario en esta fase | D-238 |
| **B-11** | **Cambia**: el mismo escenario (NC libre sobre una factura pagada que paga otra vencida) con una NC por error de facturación por un cobro de más, no de beca | D-238, D-202 |
| **B-12** | **Cambia**: otorgar una beca con la cuota del mes ya pagada no genera ninguna NC; se borra esa emisión de `ScholarshipGrantSupport` | D-238 |
| **B-15** | **Cambia**: `RETROACTIVE_SCHOLARSHIP` deja de existir como motivo; el rechazo se prueba con `WITHDRAWAL` | D-238 |
| **B-16, B-17, B-20** | **Resueltas**: error de facturación se reemite (también la matrícula); cancelación no | D-245 |
| **B-33** | **Resuelta**: el pedido no vence | D-253 |
| **B-34, B-35** | **Nuevas** (V2-03b2 y V2-03b1) | D-242, D-244 |
| **C-02** | **Cambia**: la anual no se acredita nunca y la matrícula siguiente pagada tampoco; solo se acredita el neto de cuotas mensuales posteriores ya pagadas | D-236, D-237 |
| **C-03** | **Cambia**: baja con el año pagado → ninguna NC, saldo sin cambio (antes NC de 560.000,00) | D-236 |
| **C-06, C-07** | **Cambian**: se prueban con junio pagada como cuota mensual (C-05), no con la anual | D-236 |
| **C-08** | **Cambia**: egreso con el año pagado → ningún crédito | D-236 |
| **C-11, C-25, C-31** | **Resueltas**: el director puede dar de baja; la baja del legajo con inscripciones activas da 409; el preceptor no registra bajas | D-250 |
| **C-12** | **Resuelta**: las cuotas con pedido pendiente se saltean | D-247 |
| **C-13** | **Resuelta**: NC de reducción por los meses posteriores | D-248 |
| **C-15** | **Resuelta**: pedido de cancelación de los meses posteriores; con el año pagado, sin NC | D-246, D-236 |
| **C-18** | **Resuelta**: la reactivación no existe (404) | D-251 |
| **C-24** | **Resuelta**: manda la fecha informada dentro del límite | D-249 |
| **C-29** | **Resuelta**: hasta el día del cierre inclusive se inscribe | D-252 |
| **C-32** | **Cambia**: el Karate de baja con el año pagado no espera NC | D-236 |
| **C-34** | **Nueva**: matrícula del año siguiente emitida e impaga en la baja | D-237 |

**Efecto en la partición.** V2-03c1 se achica un poco (la calculadora ya no acredita la factura anual ni la matrícula siguiente pagada; suma la fecha informada y los roles) y V2-03b1 también (sin motivo de beca retroactiva). No se re-estimó: las cifras de la tabla de partición quedan como techo.

**Duda abierta (no inventada).** Las cuotas **mensuales** de meses posteriores ya pagadas (no el pago anual) siguen acreditándose por D-141: el consolidado solo habla del pago anual. Confirmar con Gabriel si quiere el mismo criterio de D-236 también para ese caso.

### Qué cambió desde que se escribió la spec (afecta alcance y estimación)

- **V2-00c2 llegó completa**: `AuthorizationRequest` (con `expires_on` y `resume_outcome`), `AuthorizationRequestDecider.approveAndResume` (aprobación y reanudación en transacciones separadas, `REJECTED_ON_RESUME` ante 400/409) y **`DirectorAuthorizationHandler` ya existe** (`billing/authorization/service/DirectorAuthorizationHandler.java`, sobre `DirectorApprovable`). V2-03b no lo crea: lo registra para `ISSUE_CREDIT_NOTE` y `CANCEL_INVOICE`. El "corte b1/b2 por si falta `AuthorizationRequest`" de "Depende de" ya no aplica.
- **V2-02d ya borró** `ApplyInvoiceAdjustment*` y `POST /invoices/{id}/adjustments`, `ReinstatementDecision.WAIVE` (`enrollment/entity/ReinstatementDecision.java` hoy solo `SETTLE`), `StudentDebtResolutionService.waive*` y la cancelación de `PENDING` en la baja voluntaria. La tabla "Código viejo que se reemplaza" quedó desactualizada: lo que queda vivo es `CreditNoteService`, `CreditApplication`, `entity/CreditNote`, `PaymentMethod.CREDIT_BALANCE`, `CreateManualCreditNoteService`, `EnrollmentWithdrawalCreditService`, `StudentDebtResolutionService.verifyNoDebt` y **`ScholarshipGrantSupport`** (no figura en la spec).
- **D-229** (8-oct) cae en esta fase y la spec no la menciona: vencimiento de la solicitud aprobada e impaga al cerrar la admisión de la cohorte y NC automática por el total, sin director. Se suma a V2-03c2.
- El registro del repo **no tiene** D-202, D-203, D-204, D-205 ni D-216 (están solo en Obsidian). El primer PR que las implemente tiene que agregarlas o `BillingDecisionCoverageTest` no las exige.

### Tabla de tests — V2-03b (notas de crédito y cancelación)

Herramientas según `docs/context/testing.md` (Paso 1 + Paso 2). "Inv." = `BillingInvariantChecker` (I-01..I-09, I-19) verde después del paso. Montos con dos decimales.

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| B-01 | D-165 | renglón neto 80.000,00 con 40.000,00 ya en offset | se valida un renglón de NC de 40.000,00 / 40.000,01 / 0,00 | pasa / `CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT` / rechazo por monto no positivo | JUnit (tabla de casos por Policy de `CREDIT_NOTE_ISSUING`) + PIT 90 % |
| B-02 | D-165 | cuota 80.000,00 con NC de reducción 40.000,00 y luego pagada (40.000,00) | se pide NC libre de 80.000,00 / 40.000,00 / 40.000,01 | 409 `CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT` / aceptada / rechazada; por SQL `credited + free_credited > neto` viola el `CHECK` nuevo | JUnit (`InvoiceLine`) + Testcontainers (CHECK) |
| B-03 | D-165 | factura `PAID` por 40.000,00 (neto 80.000,00, 40.000,00 por NC) | NC libre de 40.000,01 | `CREDIT_NOTE_REFUND_EXCEEDS_PAID_AMOUNT`; con 40.000,00 pasa | JUnit (`CreditNoteDistributionPolicy`) |
| B-04 | D-165, D-216 | administrativo, cuota impaga 80.000,00 | `POST /invoices/{id}/credit-notes` `BILLING_ERROR` 30.000,00 | 202 con `authorizationRequestId`; 0 filas en `credit_note`, 0 movimientos, pendiente 80.000,00; una publicación del evento de pedido | Testcontainers + MockMvc + Inv. |
| B-05 | D-165, D-184 | el pedido de B-04 | el director lo aprueba | NC `NC-00000001` emitida, movimiento `CREDIT_NOTE_ISSUED` 30.000,00, pendiente 50.000,00, estado sin cambio; avisos al administrativo y al alumno después del commit | Testcontainers + Awaitility por id de evento + Inv. |
| B-06 | D-216 | director, misma cuota | mismo pedido | 201 con `CreditNoteResponse`, `authorizationRequestId = null`, auditada como del director | Testcontainers + MockMvc |
| B-07 | D-165 | pedido `PENDING` de NC con offset; la factura se paga antes de decidir | el director aprueba | pedido `APPROVED` con `resume_outcome = REJECTED_ON_RESUME`, 0 NC, saldo sin cambio, aviso de rechazo al reanudar, respuesta 409 `CREDIT_NOTE_DISTRIBUTION_MISMATCH` | Testcontainers (sin `@Transactional`: dos transacciones reales) + Inv. |
| B-08 | D-165 | pedido `PENDING` | el director lo rechaza / el administrativo lo retira / otro administrativo intenta retirarlo | sin rastro en factura ni cuenta; el tercero 403 | Testcontainers + MockMvc |
| B-09 | D-165, D-110 | preceptor, alumno, docente | `POST …/credit-notes`, `POST …/cancellations`, aprobar | 403 en cada combinación rol × endpoint | MockMvc (matriz de roles) + Karate |
| B-10 | ~~D-167, D-150~~ | ~~cuota impaga 80.000,00~~ | ~~NC `RETROACTIVE_SCHOLARSHIP` 80.000,00 (director)~~ | **Se elimina (D-238: no existe la NC de beca retroactiva).** ~~`PAID` sin imputación; I-04 la acepta; `InvoicePaidEvent`~~ | Testcontainers + Inv. |
| B-11 | D-202, D-159, D-134 (cambia por D-238) | cuota `PAID` cobrada 10.000,00 de más + otra cuota vencida de 10.000,00 en la misma cuenta | NC `BILLING_ERROR` libre de 10.000,00 sobre la pagada | sigue `PAID`, crédito libre 10.000,00, la imputación (03a) paga la vencida en la misma transacción, saldo final 0 | Testcontainers + Inv. |
| B-12 | D-238 (antes D-078) | beca otorgada por el director con la cuota del mes ya pagada (`ScholarshipGrantSupport.java:53`) | se otorga la beca | **ninguna NC** ni crédito; la beca rige desde la próxima cuota a emitir; se borra la emisión de NC de `ScholarshipGrantSupport`; 0 filas en la tabla vieja | Testcontainers (reemplaza `ScholarshipServiceTest#grantingAScholarship…RetroactiveCreditNote`) |
| B-13 | D-127, D-036 | cuota 102 `OVERDUE` 80.000,00 (MutableClock en el día de vencimiento + gracia + 1) | el director la cancela `BILLING_ERROR` | NC 80.000,00, `CANCELLED`, historial `OVERDUE → CANCELLED` con el evento de NC total, renglones/total/fechas iguales al centavo, saldo +80.000,00, `InvoiceCancelledEvent` | Testcontainers + MutableClock + Inv. |
| B-14 | D-091, D-127, D-153 | factura `PAID` / `PAYMENT_UNDER_REVIEW` / NC `CANCELLATION` parcial 30.000,00 de 80.000,00 | se pide cancelar | 409 `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` / 409 `PENDING_BANK_TRANSFER_ON_INVOICE` / 409; nada cambia | Testcontainers + MockMvc |
| B-15 | D-127, D-238 | motivo `WITHDRAWAL` (`RETROACTIVE_SCHOLARSHIP` deja de existir, D-238) | `POST …/cancellations` | 400 `INVALID_CREDIT_NOTE_REASON` | JUnit (`CancellationReasonPolicy`) + MockMvc |
| B-16 | D-202, D-245 | cuota de abril cancelada por `BILLING_ERROR`; otra cancelada por `CANCELLATION` | corre la emisión del mismo período (MutableClock) | la de error de facturación se reemite con clave nueva; la de cancelación no; el planificador no trata como emitida la clave liberada (`InvoiceRepository.java:88-111` hoy no filtra claves liberadas) | Testcontainers + MutableClock |
| B-17 | D-202, D-009, D-245 | matrícula cancelada por error de facturación; otra por `CANCELLATION` | corre el planificador de matrículas | la de error de facturación se reemite (hoy `EnrollmentFeeSlotNotAlreadyIssuedPolicy.java:17` deniega con `FEE_CANCELLED`: se corrige); la de cancelación no | JUnit (Policy) + Testcontainers |
| B-18 | D-202 | cuota con 90.000,00 en vez de 80.000,00 | NC parcial `BILLING_ERROR` 10.000,00 | sigue emitida con pendiente 80.000,00, `charge_key_released_at` nulo, nada se reemite | Testcontainers |
| B-19 | D-202 | ND de recargo | se cancela por `LATE_FEE_ANNULMENT` | `CANCELLED`, clave no liberada | Testcontainers (ND por fábrica) |
| B-20 | D-166, D-245 | matrícula emitida impaga 50.000,00 | director la "baja" por NC total con motivo `CANCELLATION` / administrativo lo pide | `CANCELLED` / 202 y la matrícula sigue igual; la próxima corrida no la reemite | Testcontainers |
| B-21 | D-165 | dos hilos (director) piden NC de 50.000,00 sobre el mismo renglón de 80.000,00 | a la vez | una 201, la otra 409; nunca 500; Σ acreditado ≤ neto | Hilos reales contra Postgres + Inv. |
| B-22 | D-165 | NC de cancelación y pago (puente de 03a) sobre la misma factura | a la vez | o `CANCELLED` sin imputación, o `PAID` y la NC rechazada; nunca las dos | Hilos reales + Inv. |
| B-23 | D-192 | dos NC concurrentes en cuentas distintas | a la vez | `NC-00000001` y `NC-00000002`, sin repetidos | Hilos reales contra Postgres |
| B-24 | D-165 | mismo pedido aprobado dos veces (doble clic o reintento) | segunda aprobación | 409 por transición ilegal del pedido; una sola NC | Testcontainers (idempotencia) |
| B-25 | D-165 | NC creada | se intenta `UPDATE`/`DELETE` sobre `credit_note` o `credit_note_line` | el trigger append-only lo rechaza | Testcontainers |
| B-26 | D-144 | cuenta con NC v2 y movimientos | jqwik con comandos `IssueCreditNote`, `CancelInvoice`, `Pay`, `Allocate` sobre el generador de 03a | I-01..I-09 y Σ acreditado por renglón ≤ neto después de cada comando | jqwik + Testcontainers |
| B-27 | D-144, D-165 | código de producción | `git grep` y ArchUnit | 0 usos de `CreditNoteService`, `CreditApplication`, `CREDIT_BALANCE`, `CreateManualCreditNote`; solo Policies/dominio lanzan las excepciones nuevas; `billing.note..` en `V2_BILLING_PACKAGES` | ArchUnit + Modulith |
| B-28 | D-091, D-165 | — | `POST /students/{id}/credit-notes` | 404/405 (borrado); `GET /students/{id}/credit-notes` y `GET /me/credit-notes` devuelven NC v2 | MockMvc + Karate |
| B-29 | D-165, D-216 | administrativo pide, director aprueba, alumno consulta | flujo de punta a punta | 202 → aprobado → la NC aparece en `GET /me/credit-notes`; roles ajenos 403 | Karate (`credit-notes.feature`) |
| B-30 | D-184 | el listener de aviso falla | se emite una NC | NC confirmada; el aviso se reintenta y se crea una sola vez | Awaitility por id de evento (idempotencia del listener) |
| B-31 | D-127 (TZ) | cancelación a las 00:30 de Buenos Aires con `TZ=UTC` | se cancela | `issue_date` de la NC y fecha del historial en fecha local | Testcontainers + MutableClock + `TZ=UTC` |
| B-32 | — | cada Policy y la calculadora de destino | PIT | ≥ 90 % en `billing.note.domain` y `billing.note.policy`; fila en `docs/testing/local-test-log.md` | PIT local |
| B-33 | D-253 | pedido de NC sin decidir hace 90 días | pasa el tiempo (MutableClock) y después el director lo aprueba con la factura ya pagada | sigue `PENDING` (no vence); al aprobar, `REJECTED_ON_RESUME` | Testcontainers + MutableClock |
| B-34 | D-242 | curso pedido con comprobante rechazado (V2-04b2 anula la factura y cancela la solicitud) | el alumno pide el mismo curso otra vez | se emite una factura nueva sin `DuplicateChargeException`: la anulación liberó la clave del cargo | Testcontainers |
| B-35 | D-244 | pedido de NC sin factura de referencia / con un receptor distinto del de la factura / NC emitida | se valida / se consulta | rechazo / rechazo / la NC guarda la factura que ajusta, el receptor y la fecha del hecho | JUnit (Policy) + Testcontainers |

### Tabla de tests — V2-03c (baja voluntaria, egreso, baja por mora, vuelta con deuda y D-229)

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| C-01 | D-141 | renglones literales | `FuturePaidMonthsWithdrawalCreditCalculator` con baja el 1/5, 15/5, 31/5; baja en diciembre; baja el 31/12 | solo renglones `MONTHLY_INSTALLMENT` pagados de períodos > mes de la baja; el mes en curso nunca; impagos nunca | JUnit tabla + PIT 90 % |
| C-02 | D-141, D-236, D-237 | renglón mensual de un mes posterior pagado con descuento / factura anual pagada / matrícula del ciclo siguiente pagada | calculadora | acredita el neto del renglón mensual; la anual nunca (D-236); la matrícula pagada nunca (D-237) | JUnit |
| C-03 | D-236 (antes D-141) | factura anual `PAID` de 10 renglones | baja el 15/5/2027 (MutableClock) | **ninguna NC** (antes: NC `WITHDRAWAL` 560.000,00), anual sigue `PAID`, saldo sin cambio, sin pedido de devolución | Testcontainers + MutableClock + Inv. |
| C-04 | D-141, D-142 | mensual, mayo emitida impaga | baja el 15/5 | sin NC; mayo sigue `PENDING`/`OVERDUE`; 0 escrituras sobre facturas impagas | Testcontainers + Inv. |
| C-05 | D-141 | mayo y junio pagadas como cuotas mensuales | baja el 15/5 | NC solo por junio | Testcontainers |
| C-06 | D-203 | caso C-05 (junio pagada como cuota mensual) registrado por el administrativo | se registra la baja | 0 `AuthorizationRequest`, NC de junio emitida en la misma transacción | Testcontainers |
| C-07 | D-159, D-134 | junio pagada como cuota mensual (80.000,00) + cuota de curso vencida 80.000,00 en la misma cuenta | baja de la carrera el 15/5 | la NC libre de junio paga la cuota de curso (más vencida primero), saldo a favor 0 | Testcontainers + Inv. |
| C-08 | D-236 (antes D-046, D-205) | egreso aprobado el 20/10 con anual pagado | se aprueba el egreso | **ninguna NC**, ningún crédito, ningún `Refund` ni pedido de devolución | Testcontainers + MutableClock |
| C-09 | D-204, D-216 | curso con mayo, junio y julio emitidas impagas | el administrativo registra la baja el 15/5 | un pedido `PENDING` que agrupa junio y julio; mayo intacta | Testcontainers |
| C-10 | D-204 | pedido de C-09 | el director aprueba / rechaza | junio y julio `CANCELLED` con su NC `CANCELLATION`, mayo sigue deuda / las tres impagas | Testcontainers + Inv. |
| C-11 | D-204, D-250 | mismo caso con baja registrada por el director (D-250 lo habilita; hoy `ProgramEnrollmentController.java:44` no lo deja) | se registra la baja | NC de junio y julio directas, sin pedido | Testcontainers + MockMvc |
| C-12 | D-204, D-247 | pedido `PENDING` por junio y julio; entra un pago de 160.000,00 | se imputa (03a) | junio y julio se saltean; el pago va a otra deuda o queda a favor; si el director rechaza el pedido, vuelven a recibir pagos | Testcontainers + Inv. |
| C-13 | D-204, D-248 | pago anual emitido e impago | baja el 15/5 y el director aprueba el pedido | NC de reducción por los renglones de junio a diciembre; la anual queda debiendo marzo a mayo con su descuento; si rechaza, sigue entera | Testcontainers + Inv. |
| C-14 | D-204 | borradores del modo `REVIEW` de junio y julio | baja | se descartan sin NC y liberan su clave | Testcontainers |
| C-15 | D-142, D-147, D-246 | suspendido en abril de 2027 | MutableClock al día siguiente del cierre del cuatrimestre (y el día del cierre) | `WITHDRAWN_FOR_NONPAYMENT` solo al día siguiente; facturas siguen `OVERDUE`; 0 NC de offset; meses posteriores: pedido de cancelación de los emitidos impagos (D-204); con el año pagado, sin NC (D-236) | Testcontainers + MutableClock (borde de cierre) + Inv. |
| C-16 | D-142 | flujo 8.15: cuenta −160.000,00 por una inscripción dada de baja | en febrero de 2028 pide reinscribirse / alta a carrera / alta a curso | 409 `OUTSTANDING_DEBT_BLOCKS_REENROLLMENT`; paga 160.000,00 → imputación y la alta pasa | Testcontainers + MutableClock (abril 2027 → febrero 2028) |
| C-17 | D-142 | deuda `PENDING` (no vencida) o `PAYMENT_UNDER_REVIEW` de una inscripción dada de baja | alta nueva | 409 igual (hoy `StudentDebtResolutionService.java:36` solo mira `OVERDUE`) | Testcontainers |
| C-18 | D-142, D-251 | inscripción dada de baja con deuda | reactivación (`POST /students/{id}/reenrollment/...`, hoy cuerpo vacío en `ReenrollmentController.java:21,28`) | 404: la reactivación no existe y se borra el endpoint; la vuelta es una inscripción nueva (C-16) | MockMvc + Testcontainers |
| C-19 | D-142, D-251 | — | `decision = WAIVE` | 404: el endpoint de reinscripción no existe (D-251) y la deuda sigue intacta | MockMvc |
| C-20 | D-142 | secuencias aleatorias de emisión, pago, baja voluntaria y baja por mora | jqwik | ninguna baja escribe sobre una factura impaga salvo la NC aprobada de D-204; I-09 verde | jqwik + Testcontainers |
| C-21 | D-142, D-204 | — | ArchUnit | nada en `..enrollment..` ni en la baja llama a `applyCreditNote`; la baja solo crea el pedido de `CANCEL_INVOICE`; enrollment usa `EnrollmentDebtGuard` (API pública) y no repositorios de billing | ArchUnit + Modulith |
| C-22 | D-141 | dos bajas concurrentes de la misma inscripción (doble clic) | a la vez | una baja, una NC; la segunda 409 | Hilos reales contra Postgres + Inv. |
| C-23 | D-141 | baja registrada el 1/6 a las 00:30 de Buenos Aires con `TZ=UTC` | se calcula el mes de la baja | mes = junio (fecha local), no mayo | MutableClock + `TZ=UTC` |
| C-24 | D-141, D-249 | alumno que avisó el 28/4; baja registrada el 3/5 con fecha informada 28/4; otra con una fecha anterior al límite | se registra | el mes de la baja es abril y mayo no se cobra; la fecha fuera del límite da 400; fecha informada y usuario auditados | Testcontainers + MutableClock |
| C-25 | D-142, D-250 | baja del legajo (`POST /students/{id}/withdraw`, hoy `WithdrawStudentService.java:27` solo marca la persona) con inscripciones activas | se da de baja al alumno | 409: primero hay que dar de baja cada inscripción; nada cambia | Testcontainers + MockMvc |
| C-26 | D-229 | solicitud aprobada, matrícula de ingreso vencida, admisión abierta (`ProgramCohort.admissionEnd`) | paga | inscripto (regresión de #180) | Testcontainers + MutableClock |
| C-27 | D-229 | solicitud aprobada e impaga | MutableClock pasa `admissionEnd` (el día del cierre y el siguiente) | solo al día siguiente: solicitud `EXPIRED`, NC automática por el total sin `AuthorizationRequest`, factura `CANCELLED`, saldo de la cuenta 0 | Testcontainers + MutableClock (borde) + Inv. |
| C-28 | D-229 | el proceso de vencimiento corre dos veces (reintento) | segunda corrida | una sola NC y un solo cambio de estado | Testcontainers (idempotencia) |
| C-29 | D-229, D-252 | pago o comprobante subido el día del cierre / al día siguiente | corre el vencimiento y el comprobante se aprueba después | el del día del cierre se inscribe; el posterior: solicitud vencida, factura anulada y el pago a favor | Testcontainers + MutableClock |
| C-30 | D-203, D-204 | listeners de aviso de baja y pedido | falla el aviso | la baja y la NC quedan; el aviso se reintenta una vez | Awaitility por id de evento |
| C-31 | D-142, D-110, D-250 | preceptor, alumno; administrativo, director | registrar baja con efectos de facturación / aprobar pedido | preceptor y alumno 403 al registrar; administrativo y director pueden; 403 en aprobar para todo rol que no sea director | MockMvc (matriz de roles) |
| C-32 | D-141, D-204, D-236 | — | Karate `withdrawal.feature`: baja con anual pagado (sin NC) y cuotas futuras de curso, aprobación del director | 200 / 202 / la NC de cancelación visible en `GET /me/credit-notes`; ninguna NC por la anual | Karate |
| C-33 | — | calculadora y Policies de baja | PIT | ≥ 90 % en `billing.note.service` (calculadora) y policies de baja | PIT local |
| C-34 | D-237, D-300, D-312 | matrícula 2028 emitida e impaga y matrícula 2027 impaga | baja el 20/11/2027 (y borde: el día de inicio del ciclo 2028, inclusive, ya empezó) | la 2028 se anula sola con NC automática (sin pedido al director) y queda `CANCELLED` sin deuda; la 2027 sigue como deuda (misma prueba); el día anterior al inicio (29/2/2028) también se anula; el día de inicio la 2028 queda como deuda | Testcontainers + MutableClock |
| B2-40 | D-236, D-248 | factura anual PAGADA y un lote del director con reducción de renglones (V2-03c2a) | se procesa el lote | rechazado por `WithdrawalReductionInvoiceUnpaidPolicy` (`WITHDRAWAL_REDUCTION_INVOICE_NOT_REDUCIBLE`): ninguna NC, nunca se devuelve el pago anual | Testcontainers |
| B2-41 | D-253 | pedido del lote con reducción de la anual; el director emite una NC parcial sobre un renglón antes de aprobar | se aprueba | 409 `WITHDRAWAL_REDUCTION_INVOICE_CHANGED`, `REJECTED_ON_RESUME`, ninguna NC del pedido, todas las facturas siguen impagas | Testcontainers |
| B2-42 | D-253, D-311 | pedido del lote con la anual que pasó a `PAYMENT_UNDER_REVIEW` antes de aprobar | se aprueba | 409 `WITHDRAWAL_REDUCTION_INVOICE_NOT_REDUCIBLE`, ninguna NC del pedido | Testcontainers |
| B3-01 | D-247, D-253 | pedido del lote por junio y julio y saldo a favor de la cuenta | se aprueba | ambas `CANCELLED` y el saldo sigue a favor (la imputación corre una sola vez, al final) | Testcontainers + Inv. |
| B2-43 | D-247 | planificación de la baja con cuentas y facturas | se planifica | las cuentas se bloquean (por id) antes de leer las facturas; el pedido se abre antes de las anulaciones automáticas | JUnit con mocks (`InOrder`) |
| B2-44 | D-248 | reducción de la anual con monto distinto de lo acreditable, renglón inexistente, repetido o los 10 renglones | se evalúa | `WITHDRAWAL_REDUCTION_INVOICE_CHANGED` / `WITHDRAWAL_REDUCTION_WOULD_CLEAR_DEBT` | JUnit (policies) |

### Partición en paquetes (estimación de la spec × 1,5; tope 150–200k)

Base de la spec: 03b ~220k, 03c ~180k (con D-204). Ajustes de esta revisión: −20k en 03b (el handler y los borrados de ajustes ya están), +20k en 03b (`ScholarshipGrantSupport`, `CREDIT_BALANCE` del puente de 03a, front de saldo a favor y NC manual), −15k en 03c (WAIVE y la cancelación en la baja ya no existen), +40k en 03c (D-229, no estaba en la spec). Total ≈ 220k + 205k = 425k base → **~640k con ×1,5**, más ~150k de revisión independiente por paquete que mueve plata (los cuatro).

| Paquete | Qué entra | Estimado (×1,5) | Depende de |
|---|---|---|---|
| **V2-03b1** NC v2 y emisión con aprobación | migración (`credit_note`, `credit_note_line`, secuencia `NC-`, `CHECK` nuevo de acreditado por renglón, FK `current_account_entry.credit_note_id`, borrado de `credit_note`/`credit_application`/`credit_note_source_invoice` viejas), `CreditNote` + `CreditNoteLine` + `CreditNoteReason`, corrección del tope libre (`InvoiceLine.java:183-184`), Policies de `CREDIT_NOTE_ISSUING`, operación `ISSUE_CREDIT_NOTE` con `DirectorAuthorizationHandler` (ya existe), `POST /invoices/{id}/credit-notes`, `GET` de listados, borrado de `CreditNoteService`/`CreditApplication`/`CREDIT_BALANCE`/NC manual, `ScholarshipGrantSupport` sobre la operación nueva, cierre de D-144 parcial. Tests B-01…B-12, B-21, B-23…B-28, B-30, B-32, B-35 | ~185k | V2-03a mergeada |
| **V2-03b2** Cancelación | Policies de `INVOICE_CANCELLATION`, operación `CANCEL_INVOICE` (con variante de sistema sin director para D-229 y D-204 del director), liberación de clave y reemisión según D-245 (planificadores: `InvoiceRepository.java:88-111`, `EnrollmentFeeSlotNotAlreadyIssuedPolicy.java:17`), `POST /invoices/{id}/cancellations`, Karate, pedidos sin vencimiento (D-253), liberación de la clave del curso rechazado (D-242). Tests B-13…B-20, B-22, B-29, B-31, B-33, B-34 | ~150k | 03b1 |
| **V2-03c1** Baja voluntaria y egreso (**alcance corregido 15-oct, Gabriel: D-296 y D-236 mandan**) | **Sin calculadora ni `ISSUE_WITHDRAWAL_CREDIT_NOTE`** (la baja no acredita nada, D-296/D-236; la spec estaba desactualizada y `EnrollmentWithdrawalCreditService` ya no existe). Entra: fecha de baja informada y auditada con límite "mes anterior hasta hoy" (D-249, migración con `withdrawal_effective_date` y `withdrawn_by`), roles administrativo/director y preceptor 403 (D-250), baja del legajo 409 con inscripciones activas (C-25), puerto `billing.api` invocado por las bajas (voluntaria, por mora, egreso) que garantiza cero escrituras sobre facturas, cero NC, cero movimientos (D-142/D-147/D-296/D-236) y deja el enlace para 03c2, verificación del cierre por mora (R8). D-237, D-311 y los pedidos de cancelación quedan íntegros en 03c2. Tests "no se emite NC" con `MutableClock` (C-03, C-04, C-08, C-15, C-23), C-20 (jqwik), C-21 (parcial), C-22, C-24, C-25, C-31 | ~60k | 03b1 (puede ir en paralelo con 03b2) |
| **V2-03c2** Pedido de cancelación de meses posteriores, vuelta con deuda y D-229 | D-204 (pedido agrupado, ver riesgo R3), D-247 y D-248, `EnrollmentDebtGuard` + `OutstandingDebtBlocksReenrollmentPolicy` reemplazando `verifyNoDebt` (`ProgramEnrollmentService.java:100`, `CourseEnrollmentService.java:93`, `ApproveProgramEnrollmentApplicationService.java:52`), sin reactivación (D-251), D-229 (estado `EXPIRED` de `ProgramEnrollmentApplicationStatus`, proceso al cerrar la admisión, NC automática, D-252). Tests C-09…C-14, C-16…C-21, C-26…C-29, C-31, C-32, C-34 | ~175k | 03b2 y 03c1 |

Orden: 03a → 03b1 → (03b2 ∥ 03c1) → 03c2. Migraciones: `origin/develop` llega a V98, 06a2 toma V99 y 03a V100; 03b1 toma la siguiente libre al abrir (verificar `origin/develop` y `origin/master` en ese momento).

### Riesgos técnicos

| # | Riesgo | Dónde | Mitigación |
|---|---|---|---|
| R1 | La reemisión de D-202 no funciona hoy: el planificador de cuotas considera emitida una cuota aunque su clave esté liberada, y el de matrículas deniega explícitamente una matrícula cancelada (`FEE_CANCELLED`) | `billing/invoice/repository/InvoiceRepository.java:88-111` (busca por inscripción + período sin mirar `chargeKeyReleasedAt` ni `CANCELLED`); `billing/planning/policy/EnrollmentFeeSlotNotAlreadyIssuedPolicy.java:17` | D-245 define qué se reemite; B-16/B-17 con MutableClock contra el planificador real |
| R2 | `Invoice.applyCreditNote` no libera claves ni valida `libre ≤ pagado`; el tope libre por renglón ignora el offset (doble acreditación) | `billing/invoice/domain/Invoice.java:342-370`; `billing/invoice/domain/InvoiceLine.java:162-166,183-184`; `V91…sql:144` | cambio en el dominio + `CHECK` nuevo + B-02/B-03 + PIT |
| R3 | D-204 pide "un solo pedido con varias facturas", pero `AuthorizationRequest` tiene un único `operation_type` y un `operation_payload` y la reanudación re-ejecuta una sola operación | `billing/authorization/domain/AuthorizationRequest.java:45-49`; `billing/authorization/service/AuthorizedOperationResumer.java` | operación nueva de lote (`CANCEL_INVOICES_AFTER_WITHDRAWAL`, todo o nada al reanudar) en vez de N pedidos; decisión técnica del orquestador antes de 03c2 |
| R4 | La NC automática de D-229 (con offset) y la del director en D-204 tienen que saltar `DirectorAuthorizationHandler`, que hoy solo deja pasar por `requestedByDirector()` o aprobación previa; el registro admite un único juego de pre-handlers por tipo | `billing/authorization/service/DirectorAuthorizationHandler.java`; `billing/operation/OperationHandlerRegistry.java:13` (`putIfAbsent` por tipo) | contexto con actor de proceso explícito (`systemInitiated`) validado por una Policy que lo restringe a los motivos de D-229/D-204, o un tipo de operación propio; nunca un flag libre en el endpoint |
| R5 | La migración que agrega la FK `current_account_entry.credit_note_id → credit_note` falla si hay movimientos que apuntan a NC viejas: el puente de 03a asienta NC legacy en el libro | 03a: `billing/usecase/payment/RegisterPaymentService.java:158,244,276-288`; `V91…sql:246,268-269,282` | la migración borra o migra esos movimientos antes de la FK (base de facturación sin datos reales, D-056) y un test de migración con datos de forma vieja (Paso 1, migraciones) |
| R6 | El cálculo actual de la baja filtra por período de la factura y acredita el total de la factura: la anual nunca se acredita y una cuota con descuento se acredita bruta. D-141 figura "parcial: el cálculo coincide" en el registro y D-046 "implementada", con tests que pasan por el modelo viejo | `billing/service/EnrollmentWithdrawalCreditService.java:68-82` | calculadora por renglón y neto; re-etiquetar los tests de D-046/D-141 sobre el modelo nuevo |
| R7 | La baja usa la fecha de hoy y no hay fecha efectiva; el director no puede dar de baja una inscripción; la baja del legajo no toca inscripciones ni facturación; la reactivación es un endpoint vacío | `billing/service/EnrollmentWithdrawalCreditService.java:68`; `enrollment/controller/ProgramEnrollmentController.java:44`; `enrollment/controller/CourseEnrollmentController.java:40-44`; `identity/usecase/student/WithdrawStudentService.java:27`; `enrollment/controller/ReenrollmentController.java:21,28` | resueltos por D-249, D-250 y D-251 |
| R8 | El cierre de la baja por mora llama a `programEnrollmentService.withdraw`, que dispara el circuito de baja voluntaria (hoy se saltea por el estado de cobranza seteado justo antes); con la operación nueva el orden importa | `billing/service/SuspendedEnrollmentClosureService.java:87-88`; `enrollment/service/ProgramEnrollmentService.java:154-165` | D-246 fija el tratamiento; test C-15 que fija el orden |
| R9 | Concurrencia NC + imputación + pago puente sobre la misma factura: el lock de cuenta lo da 03a (orden "cuenta primero"), pero la reanudación de un pedido corre en `REQUIRES_NEW` | `billing/authorization/service/AuthorizationRequestDecider.java:43,48-55`; 03a `RegisterPaymentService.lockAccountsOfInvoicesInAscendingOrder` | la operación toma el lock de cuenta dentro de `processOperation`; B-21/B-22 con hilos reales y sin `@Transactional` |
| R10 | El registro del repo no tiene D-202…D-205 ni D-216 y la spec cita líneas de `fcbbfe0` que se movieron (p. ej. `applyCreditNote` :294 → :342, tope libre :160 → :183) | `docs/billing/decision-registry.md` | 03b1 agrega las filas faltantes; el agente re-ubica las citas al empezar |
