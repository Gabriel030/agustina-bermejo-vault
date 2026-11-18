---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada (Definition of Ready pendiente)
---

# Fase V2-03c1b — NC por recargo posterior a la baja

Mini-spec (funcional + técnica) del paquete que implementa **D-375**: cuando la baja se registra con fecha retroactiva (D-249) y ya hay notas de débito (ND) de recargo por mora emitidas que cubren días **posteriores** a la fecha de baja informada, se emite una **nota de crédito (NC) asociada a cada ND** por la parte del recargo de esos días. No es una devolución ni un crédito por baja (D-296): es la **corrección de un cargo que no correspondía**.

Lee además: [[Registro de decisiones de facturación]] (manda sobre esta nota), [[Resumen de facturación]], [[Fase V2-03 - Imputación, notas y baja]] (03b1/03b2: NC v2, `CreditNoteReason`, aprobación, cancelación de sistema), [[Fase V2-09b2 - Recargo por mora con tasa diaria]] (`LateFeeCharge`, planner, congelamiento, I-11), [[Investigación - Tratamiento fiscal de facturación (Argentina)]] §1 y §4. Código citado: `origin/develop` `325fd3ef` (merge de V2-03c1, #233), rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo indicación.

## Decisiones que implementa o respeta

| ID | Qué toma este paquete |
|---|---|
| **D-375** | NC por los días de recargo posteriores a la fecha de baja informada; asociada a la ND; reduce deuda o, si la ND estaba paga, deja saldo a favor; motivo propio; plazo de 15 días a confirmar |
| D-249 | la fecha de baja informada puede ir desde el primer día del mes anterior hasta hoy: es lo que crea el caso |
| D-293, D-148 | el congelamiento ya corta las ND **futuras** (implementado, V2-09b2a); este paquete corrige solo las **ya emitidas** |
| D-360 | la regla de congelar que manda es la vigente el día del fin de la inscripción (el código ya lo hace: `billing/collections/service/LateFeeContextLoader.java:76-78`) |
| D-330, D-332, D-099 | monto diario = `base × tasa diaria`, redondeo HALF_UP una vez por documento |
| D-244 | NC referencia el documento que ajusta, mismo receptor, fecha del hecho |
| D-127, D-202 | NC por el total impago = cancelación (`CANCELLED`); anular una ND no libera su clave (B-19 de V2-03b) |
| D-136 | no hay pagos parciales: la ND está paga entera o impaga |
| D-153 | no se emite NC sobre una factura `PAYMENT_UNDER_REVIEW` |
| D-134, D-264 | el crédito libre se imputa a la deuda más vencida; devolverlo solo a pedido (V2-04c2) |
| D-296, D-236 | la baja no acredita mensualidades: por eso el motivo no es `WITHDRAWAL` |
| D-290, D-300, D-229 | precedentes de NC automática de sistema sin director (argumento de la propuesta de autorización) |
| D-325 | precedente: documento fuera de la ventana de 15 días se emite igual con su fecha real y se avisa a Secretaría |

## Situación actual en `develop`

- La baja llama al puerto `enrollment.api.EnrollmentWithdrawalBillingPort` dentro de su transacción: `enrollment/service/ProgramEnrollmentService.java:164-177` (llamada en `:175`), `enrollment/service/CourseEnrollmentService.java:216-231` (llamada en `:226`) y, para el egreso, `enrollment/service/GraduationBillingNotifier.java:21` (`@EventListener` síncrono). Los hechos que viajan: `enrollment/api/WithdrawnEnrollmentFacts.java:7` (`studentId`, una de las dos inscripciones, `effectiveDate`, `cause`). **No viaja la fecha de registro.**
- La única implementación es no-op: `billing/api/WithdrawalLeavesBillingUntouchedPort.java:11`. Por eso la fila D-375 del registro del repo (`docs/billing/decision-registry.md:320`) dice `violada (V2-03c1): billing/api/WithdrawalLeavesBillingUntouchedPort.java:11`.
- `backend/src/test/java/.../billing/collections/service/EnrollmentWithdrawalLateFeeFreezeIT.java` tiene `@Tag("contradicts-D-375")` en `aWithdrawalInformedForAprilTwentyEighthStillLeavesTheLateFeeAfterTheInformedDateUncredited`: cuota que vence el 11/4, ND de abril 12–30/4 (19 días, 3.800,00, 200,00 por día), baja registrada el 3/5 con fecha 28/4 → 0 NC y el checker falla **solo** con `I-11c charged days differ…` e `I-11e late fee charged for days frozen…`.
- I-11c e I-11e (`backend/src/test/java/.../billing/invariant/BillingInvariantChecker.java:330-357`) comparan `late_fee_charge.charged_days` con los días no congelados. `late_fee_charge` es inmutable (`billing/collections/domain/LateFeeCharge.java`, todas las columnas `updatable = false`; `V110__billing_v2_daily_late_fee.sql:38-44`). **Consecuencia: una NC sola no puede poner verdes I-11c/e tal como están escritos**; hay que registrar la corrección por días y redefinir los invariantes netos de correcciones (ver "Invariantes").
- La NC v2 existe: `billing/note/service/IssueCreditNoteOperation.java:89-110` (bloquea cuenta → factura, emite, aplica, asienta `CREDIT_NOTE_ISSUED`, imputa el crédito libre). Pero: el actor es siempre una persona (`:95`), `CreditNoteReasonAllowedPolicy.java:19` solo admite `BILLING_ERROR` y `LATE_FEE_ANNULMENT` "pedidas por el usuario", el pre-handler es `DirectorAuthorizationHandler` (`CreditNoteOperationHandlersConfiguration`), y una NC que cubre todo el impago tira `IllegalStateException` en `CreditNote.toInvoiceCreditNoteApplication` (`note/domain/CreditNote.java:181-186`): eso va por `toInvoiceCancellationApplication(releasesChargeKeys)` (`:188-190`).
- La cancelación de sistema existe: `CancelInvoiceCommand.bySystem` (`note/domain/CancelInvoiceCommand.java:24`) + `SystemCancellationOrigin` + `SystemInitiatedCancellationPolicy` (actor de proceso, sin director). Ojo: `releasesChargeKeys()` (`CancelInvoiceCommand.java:40`) devuelve `true` para todo origen de sistema; una ND no debe liberar su clave (D-202).
- `credit_note.reason` tiene un `CHECK` sin nombre explícito (`V103__billing_v2_credit_note.sql:65`): agregar un motivo requiere migración.
- Hermano ya detectado: `billing/collections/service/LateFeeOverchargeRecorder.java:36` registra (solo `warn` + métrica) los días cobrados de más por un pago con fecha anterior a días ya facturados; su NC quedó para V2-09c (decisión técnica 9 de V2-09b2). `LateFeeAccrualPeriod.daysAfter(day)` (`collections/domain/LateFeeAccrualPeriod.java:25-32`) ya cuenta "días del período posteriores a una fecha".
- Último número de migración: `origin/develop` V115, `origin/master` V110 → este paquete toma **V116** (re-verificar al abrir el PR).

## Alcance

**Entra:**
1. Cálculo de los días a corregir **por ND y por día** y del monto, con la foto de la ND (`late_fee_charge.base_amount`, `daily_rate`), nunca con la configuración de hoy.
2. Registro inmutable de la corrección (`late_fee_charge_correction`) y NC con motivo nuevo `LATE_FEE_CORRECTION`, asociada a la ND, mismo receptor.
3. Operación de sistema `ISSUE_LATE_FEE_CORRECTION_CREDIT_NOTE`, sin pedido de aprobación (propuesta, P1).
4. Disparo después del commit de la baja + conciliación de respaldo en el barrido nocturno (propuesta, P2), idempotente.
5. Casos: ND impaga parcial (reducción), ND impaga cubierta entera (cancelación sin liberar clave), ND paga (crédito libre + imputación), ND en revisión (diferida), varias ND por origen y varios orígenes por inscripción, ND de cierre de mes y ND final de pago (`SETTLEMENT`).
6. Redefinición de I-11c/I-11e netos de correcciones e invariante nuevo I-11i; `EnrollmentWithdrawalLateFeeFreezeIT` pasa a verde sin el tag; fila D-375 → `implementada`.
7. Aviso a Secretaría si la NC cae fuera de la ventana de 15 días según la regla que confirme el contador (patrón D-325).

**No entra:**
- Días posteriores todavía no facturados: ya los corta el congelamiento (D-293, V2-09b2a; lo prueba `aWithdrawalRegisteredWithoutInformedDateFreezesTheLateFeeFromTheRegistrationDay`).
- Cancelación de cuotas de meses posteriores a la baja y matrícula siguiente (D-204, D-237, D-300, D-311: V2-03c2). Si una cuota de un mes posterior tiene ND, este paquete corrige su ND igual; la cuota sigue su propio circuito.
- Exceso por pago con fecha anterior (D-290, D-308, `LateFeeOverchargeRecorder`): V2-09c. Este paquete deja el modelo listo para reusarlo (P12).
- Devolución del saldo a favor (V2-04c2), comprobante electrónico/CAE e IVA explícito (Épica 20), pantalla del motivo en el front (V2-15), panel de mora del tablero (P11).

## Flujo funcional

**F1. Baja retroactiva con ND impaga (caso de D-375).** Cuota vence 11/4; el 30/4 se emite la ND 12–30/4 (19 días × 200,00 = 3.800,00). El 3/5 el administrativo registra la baja con fecha 28/4. Entonces, sin pedido de aprobación, se emite una NC `LATE_FEE_CORRECTION` de **400,00** (29 y 30/4) asociada a la ND; la ND sigue emitida por 3.800,00 con pendiente 3.400,00; la cuenta registra un crédito de 400,00; no se emiten más ND de esa cuota (congelamiento). El alumno recibe el aviso de la NC.

**F2. ND ya paga.** Mismo caso con la ND pagada el 2/5: NC de 400,00 como **crédito libre**; la ND sigue `PAID`; el crédito se imputa en el acto a la deuda más vencida de la cuenta (D-134), por ejemplo la cuota de abril; si no hay deuda, queda a favor y solo se devuelve a pedido (D-264).

**F3. ND cubierta entera.** Si **todos** los días cobrados de una ND son posteriores a la fecha informada (por ejemplo, baja registrada el 31/5 con fecha 1/4: la ND de abril 12–30/4 de la cuota de abril queda entera fuera), la NC cubre todo: si estaba impaga, la ND pasa a `CANCELLED` (D-127) **sin liberar su clave** (D-202); si estaba paga, crédito libre por el total y sigue `PAID`.

**F4. Varias ND.** Con la baja del 31/5 fechada 1/4: cuota de marzo → ND marzo 12–31/3 intacta, ND abril 1–30/4 corrige 2–30/4 (29 días); cuota de abril → ND abril 12–30/4 entera (F3); ND de mayo, si el cierre ya corrió, entera. Una NC por ND (la NC se asocia a un solo documento, D-244).

**F5. ND en revisión.** Si la ND tiene un comprobante `PAYMENT_UNDER_REVIEW` (D-153), su corrección se difiere: cuando el comprobante se aprueba, sale como crédito libre (F2); cuando se rechaza, como reducción (F1). Las otras ND de la misma baja no esperan.

**F6. Sin corrección.** No hay NC si: la fecha informada es hoy o posterior al último día facturado; la versión de mora vigente el día del fin no congela (D-148 configurable, D-360); la ND ya está anulada; la baja no tiene días posteriores con cobro habilitado.

## Diseño técnico

### Patrones

- **Domain Service puro** `LateFeeWithdrawalCorrectionCalculator` (`billing.collections.domain`, PIT): una sola regla de "qué días se corrigen y cuánto", usada por la operación, el reconciliador y el oráculo jqwik.
- **Value Object** `PlannedLateFeeCorrection(LateFeeAccrualPeriod correctedRange, int correctedDays, NonNegativeMoney creditAmount)`.
- **Operation del pipeline** (V2-00c2) con su `PolicySet`, igual que `LateFeeDebitNoteIssuingOperation`; sin pre-handlers.
- **Idempotent Receiver**: la corrección se recalcula contra lo ya corregido (resultado 0 → no hace nada) y la base lo garantiza con una exclusión de rangos.
- **Observer después del commit** + **conciliación de respaldo** en el barrido nocturno (mismo esquema que `LateFeeOnInvoiceSettledListener` + recuperación de 09b2, decisión técnica 7).

### Cálculo por ND y por día

Para cada `LateFeeCharge` vivo cuyo origen pertenece a la inscripción terminada (misma regla que el invariante: primer renglón del origen → inscripción, `BillingInvariantChecker.java:293-298`):

1. `end` = fecha de fin de la inscripción (`EnrollmentLifecycleQuery.find…EndDate`, ya usada por `LateFeeContextLoader.java:86-91`). Si la versión de mora vigente en `end` no congela → nada.
2. Días candidatos: `d ∈ [max(period_start, end + 1), period_end]` con **cobro habilitado** según la línea de tiempo de versiones de ese día (el mismo predicado con el que se emitió; un día deshabilitado nunca se cobró y no se acredita) y **no cubiertos** por una corrección previa de esa ND.
3. `correctedDays` = cantidad de candidatos; `correctedRange` = primer y último candidato (son contiguos, porque los días posteriores a `end` forman un tramo final del período).
4. Monto por **complemento**: `credit = HALF_UP(base × rate × chargedNetBefore, 2) − HALF_UP(base × rate × (chargedNetBefore − correctedDays), 2)`, con `chargedNetBefore = charged_days − Σ días ya corregidos`. Así lo que queda de la ND es exactamente lo que se habría emitido por los días que sí correspondían (I-11f sigue valiendo sobre el neto). Ejemplo donde difiere del producto directo: base 80.333,33, tasa 0,17 %, 19 días cobrados, 2 a corregir → 2.594,77 − 2.321,63 = **273,14** (el producto directo daría 273,13). P7.
5. Reutiliza `LateFeeAccrualPeriod.daysAfter` para el conteo bruto y extrae de `LateFeeContextLoader` el armado de `frozenOn`/`chargingEnabledOn` a un componente compartido (`LatePaymentTimeline` ya existe) para no duplicar la regla.

```java
public final class LateFeeWithdrawalCorrectionCalculator {
    public Optional<PlannedLateFeeCorrection> planCorrectionOfDebitNote(LateFeeChargeSnapshot charge, List<LateFeeAccrualPeriod> alreadyCorrected,
                                                                       LocalDate enrollmentEndDate, boolean frozenByRuleOfTheEndDate,
                                                                       Predicate<LocalDate> chargingEnabledOn)
}
```

### Registro de la corrección (`late_fee_charge_correction`, `@Immutable`)

| Columna | Regla |
|---|---|
| `id` | |
| `late_fee_charge_id` | FK a `late_fee_charge` |
| `debit_note_id`, `student_current_account_id` | FK compuesta a `invoice` (como `late_fee_charge`) |
| `credit_note_id` | FK a `credit_note`, **única** |
| `first_corrected_day`, `last_corrected_day` | mismo mes, dentro del período de la ND (verificado en dominio e I-11i) |
| `corrected_days` | `1 … last − first + 1` |
| `cause` | `BACKDATED_WITHDRAWAL` (CHECK; P12: V2-09c sumaría `BACKDATED_PAYMENT`) |
| `enrollment_end_date` | la fecha informada que causó la corrección (auditoría) |
| `created_at` | |

Restricciones: `exclude using gist (late_fee_charge_id with =, daterange(first_corrected_day, last_corrected_day, '[]') with &&)` (ningún día se acredita dos veces aunque falle la verificación previa); trigger append-only (`forbid_append_only_row_change`, como `credit_note`, `V103…sql:117-118`).

### NC y operación

- `CreditNoteReason` suma `LATE_FEE_CORRECTION` (`note/domain/CreditNoteReason.java`). `CreditNoteReasonAllowedPolicy` y `CancellationReasonPolicy` **lo siguen rechazando** en los endpoints de usuario (`INVALID_CREDIT_NOTE_REASON`): solo lo usa la operación de sistema.
- `BillingOperationType.ISSUE_LATE_FEE_CORRECTION_CREDIT_NOTE` (sin CHECK en base). Operación `LateFeeCorrectionCreditNoteOperation` en `billing.note.service` (ubicación final según ArchUnit de `V2_BILLING_PACKAGES`), comando `IssueLateFeeCorrectionCommand(Long lateFeeChargeId, Long debitNoteId, PlannedLateFeeCorrection correction, LocalDate enrollmentEndDate, LocalDate factDate)`.
- `processOperation`: bloquea **cuenta → ND** (orden de siempre), recalcula bajo lock (si da 0, devuelve vacío), y según el estado de la ND bajo lock:
  - impaga y `credit < outstanding` → `CreditNote.issueCreditNoteForInvoice(…)` + `toInvoiceCreditNoteApplication` (reducción);
  - impaga y `credit = outstanding` → `toInvoiceCancellationApplication(false)` → `CANCELLED`, **clave no liberada**;
  - `PAID` → crédito libre por `credit`;
  - `PAYMENT_UNDER_REVIEW` → no emite (lo retoma F5).
  Después: `late_fee_charge_correction`, `recordCreditNoteIssuedCredit`, `allocateAccountCreditToOldestInvoices` (como `IssueCreditNoteOperation.java:103`), `CreditNoteIssuedEvent` (motivo `LATE_FEE_CORRECTION`) y, si correspondía, `InvoicePaidDomainEvent`/`InvoiceCancelledEvent`.
- Actor: proceso `LateFeeWithdrawalCorrection` (`issued_by_process`; `ck_credit_note_actor` exige persona **o** proceso). Quién registró la baja queda en `withdrawn_by_person_id` (V115) y la corrección lo enlaza por la inscripción.
- Justificación (castellano, ≤ 1000): "Corrección del recargo por mora: N días posteriores a la baja informada del dd/mm/aaaa (ND-…)". `issue_date` = día de emisión; `fact_date` = **fecha de registro de la baja** (propuesta, P5/P6); receptor = `recipient_snapshot` de la ND (que ya copió el de la cuota, `DebitNoteSameRecipientAsOriginPolicy`).
- `PolicySet` `LATE_FEE_CORRECTION_ISSUING`: ND emitida de tipo `DEBIT_NOTE`/`LATE_FEE` (`CREDIT_NOTE_INVOICE_REFERENCE_REQUIRED`); no en revisión (`PENDING_BANK_TRANSFER_ON_INVOICE`); monto ≤ acreditable del renglón (`CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT`, P13); actor de proceso (`CREDIT_NOTE_DIRECTOR_APPROVAL_REQUIRED` si llega con persona).

### Disparo (propuesta P2)

1. La implementación nueva del puerto, `WithdrawalCorrectsLateFeesPort` (reemplaza a `WithdrawalLeavesBillingUntouchedPort`), **no escribe nada sobre facturas** en la transacción de la baja: publica `EnrollmentWithdrawnForBillingEvent(studentId, programEnrollmentId, courseEnrollmentId, effectiveDate, registeredOn, cause)`. El registro de publicaciones de Modulith lo persiste en la misma transacción (outbox).
2. `LateFeeCorrectionOnWithdrawalListener` (`@ApplicationModuleListener`) corre después del commit: `LateFeeWithdrawalCorrectionService.correctLateFeesOfEnrollment(...)` bloquea las cuentas del alumno en orden ascendente de id y ejecuta la operación por cada ND con días a corregir, una transacción por ND (`REQUIRES_NEW`, como `LateFeeIssuer`), para que una ND en revisión no frene a las demás.
3. Respaldo: `LateFeeAccrualStep` (barrido de las 03:00) suma un paso `LateFeeWithdrawalCorrectionStep` que busca ND con días cobrados posteriores a un fin congelado y no corregidos (la misma consulta que I-11e, paginada por id) y los corrige. Cubre listener caído, ND que salió de revisión (F5) y la carrera con el cierre de mes.
4. Además, al decidirse un comprobante de una ND (`InvoicePaidDomainEvent` o rechazo), se reintenta la corrección de esa ND (F5) sin esperar al barrido.

**Por qué no en la misma transacción de la baja:** (a) un rechazo de Policy (ND en revisión) o cualquier error de billing haría fallar la baja entera; (b) la baja toma la fila de la inscripción antes que la cuenta, y otros caminos toman cuenta → inscripción: V2-09b2 ya eligió listeners después del commit para no invertir el orden de locks (patrón "Event-driven trigger" de 09b2); (c) el outbox + barrido da reintento sin código propio. Costo: entre el commit de la baja y el del listener (milisegundos) I-11c/e están rojos; los tests corren el checker con las publicaciones drenadas, como ya hace I-11h.

**Carrera con el cierre de mes:** si el barrido emite la ND de abril mientras se registra la baja, o la ND se emite antes (y el listener la ve y la corrige) o después (y el congelamiento ya la recorta, porque `LateFeeIssuer` lee el fin de la inscripción después de bloquear la cuenta). Lo cubre 1B-17.

### Idempotencia

- Baja reintentada (doble clic): la segunda da `CannotWithdrawException` (`ProgramEnrollmentService.java:168`, `CourseEnrollmentService.java:219`), no hay segundo evento.
- Evento republicado, listener + barrido a la vez, o barrido repetido: el cálculo descuenta los días ya corregidos → 0 → no emite; si dos hilos pasan la verificación, la exclusión de rangos y el lock de cuenta dejan una sola NC (la violación se traduce a "ya corregido", sin 500, como `LateFeeIssuer.violatesLateFeeUniqueness`).
- Ya acreditado por otra vía (anulada por `LATE_FEE_ANNULMENT` en el futuro, o cancelada a mano): ND `CANCELLED` → no se corrige.

## Autorización (propuesta P1: operación de sistema, sin director)

| | A. Sistema, sin aprobación (**recomendada**) | B. Según quién registra (D-216) | C. Siempre el director |
|---|---|---|---|
| Qué pasa | NC automática, auditada como proceso | director → directa; administrativo → `AuthorizationRequest` | pedido siempre |
| A favor | el monto no tiene discrecionalidad: es aritmética sobre la fecha de baja, que ya validó D-249 y registró un rol habilitado por D-250; precedentes D-290 (anulación de recargo por pago verificado), D-300 y D-229 (NC automáticas consecuencia de un hecho); evita una deuda que "no correspondía" esperando en bandeja y que D-314 haría bloquear la vuelta | literal de D-216 | máximo control |
| En contra | D-165 dice "toda reducción aprobada por el director" (pero ya está precisada por D-229/D-300/D-290) | el mismo cálculo saldría distinto según el rol; con el pedido pendiente I-11c/e quedan rojos indefinidamente (D-253: no vencen) | ídem B, más carga al director |

Cómo resolvieron 03b1/03b2: la NC de usuario pasa por `DirectorAuthorizationHandler`; la cancelación de sistema usa `CancelInvoiceCommand.bySystem` + `SystemInitiatedCancellationPolicy` (actor de proceso con origen autorizado, sin director). La propuesta sigue el segundo camino con un tipo de operación propio (como el `ISSUE_WITHDRAWAL_CREDIT_NOTE` "sin la regla de aprobación" que tenía la spec de V2-03) para no meter un flag en `IssueCreditNoteCommand` ni pelear con el registro de un único juego de pre-handlers por tipo (riesgo R4 de V2-03).

## Fiscalidad

- NC **asociada a la ND** (RG 4540 art. 3: asociada a un comprobante emitido o al período que ajusta), no a la factura de la cuota; mismo receptor (snapshot de la ND); mismo tratamiento de IVA que la ND, que sigue al servicio (investigación §1: exento si la cuota es de enseñanza oficial, 21 % si el curso es gravado, D-366). Hoy no hay IVA modelado ni CAE (Épica 20): el paquete deja la NC lista para que la Épica 20 la informe con su comprobante asociado.
- Plazo de 15 días corridos (RG 4540 art. 3) — **a confirmar con el contador (D-375)**. La propuesta (P5): el hecho que hace nacer la corrección es el **registro** de la baja (antes de eso el recargo era correcto con la información disponible), así que `fact_date` = fecha de registro y la NC sale ese mismo día. Si el contador dice que cuenta desde la fecha informada, una baja fechada hasta ~60 días atrás puede caer fuera: igual se emite (no se descarta) y se avisa a Secretaría, como D-325. La regla queda en un solo lugar (`LateFeeCorrectionFiscalWindow`) para cambiarla sin tocar el cálculo.
- Sumar el ítem a "Confirmar con contador" de la investigación: "NC por corrección de recargo tras baja retroactiva: ¿desde qué hecho se cuentan los 15 días?".

## Invariantes

| | Regla | Cambio |
|---|---|---|
| I-11c | `charged_days − Σ corrected_days` = días del período con cobro habilitado y no congelados | **redefinido** neto de correcciones (`BillingInvariantChecker.java:330-336`) |
| I-11e | `charged_days − Σ corrected_days` ≤ días no congelados | **redefinido** (`:351-357`) |
| I-11f | total de la ND = `HALF_UP(base × rate × charged_days)` | sin cambio: la ND no se edita |
| I-11i (nuevo) | cada corrección: rango dentro del período de su ND, días > fin de la inscripción, sin solapes; su NC tiene motivo `LATE_FEE_CORRECTION`, `invoice_id` = ND, receptor = el de la ND y total = complemento del paso 4 | nuevo |
| I-11a, b, d, g, h | — | sin cambio (h ya excluye días congelados) |
| I-01, I-02, I-19 | la NC asienta un `CREDIT_NOTE_ISSUED` y el saldo = crédito sin imputar − pendientes | se verifican, sin cambio |
| I-03, I-04, I-09 | la reducción sube `credited_amount` de la ND; el crédito libre va al renglón (`free_credited_amount`) y no toca `credited_amount` de la factura, así que una ND `PAID` sigue cumpliendo I-03/I-04 | se verifican, sin cambio |

Se actualizan también la tabla I-11 de [[Estrategia de pruebas - Motor de facturación v2]] y la fila I-11 del [[Resumen de facturación]].

## Cambios en el modelo y migración V116

1. `credit_note`: reemplazar el `CHECK` anónimo de `reason` (`V103…sql:65`, nombre generado por Postgres; el agente lo confirma con `pg_constraint`) por `ck_credit_note_reason check (reason in ('BILLING_ERROR','CANCELLATION','LATE_FEE_ANNULMENT','WITHDRAWAL','LATE_FEE_CORRECTION'))`.
2. `create table late_fee_charge_correction` con FK, CHECK, exclusión gist (la extensión `btree_gist` ya está desde V110) y trigger append-only.
3. Si se acepta P6: `program_enrollment` y `course_enrollment` suman `withdrawal_registered_on date` (CHECK solo con `WITHDRAWN`, como V115), seteada por `markWithdrawn`; backfill con `withdrawal_effective_date` (sin datos productivos).
4. Sin cambios en `late_fee_charge` ni en `invoice`.

## Impacto en el registro y en el test que hoy contradice

- `EnrollmentWithdrawalLateFeeFreezeIT`: el test pierde `@Tag("contradicts-D-375")` (si no, `DecisionCoverageRules` R3 falla al pasar D-375 a `implementada`), gana `@Tag("D-375")`, se renombra a `aWithdrawalInformedForAprilTwentyEighthCreditsTheLateFeeOfTheTwentyNinthAndThirtieth` y afirma: una NC `LATE_FEE_CORRECTION` de 400,00 con `offset_amount` 400,00 sobre la ND; ND con total 3.800,00 y pendiente 3.400,00, sigue emitida; `summaryOf(origin)` igual; una corrección 29–30/4 de 2 días; saldo de la cuenta +400,00; `assertAllBillingInvariantsHold()` **verde**.
- `docs/billing/decision-registry.md:320` (D-375): Implementación `violada (V2-03c1): …` → `implementada`; R1 exige al menos un test con `@Tag("D-375")`.
- Obsidian: fila D-375 → `implementada (V2-03c1b #…)`; D-299 según P10.

## Tests

Herramientas según `docs/context/testing.md`. "Inv." = `assertAllBillingInvariantsHold()` con publicaciones drenadas. Defaults: base 100.000,00, tasa 0,20 % (200,00 por día), gracia 0, congelar sí, cuota que vence el 11/4. Todos llevan `@Tag("D-375")` además de los indicados.

| # | Escenario | Entonces | @Tag extra | Herramienta |
|---|---|---|---|---|
| 1B-01 | calculadora: ND 12–30/4 (19 d), fin 28/4 / 30/4 / 11/4 / 1/5; con un día deshabilitado en 29/4; con corrección previa 30/4 | 2 / 0 / 19 / 0 días; 1 día; 1 día | D-330, D-360 | JUnit tabla + PIT ≥ 90 % |
| 1B-02 | complemento: base 80.333,33, tasa 0,17 %, 19 d, corregir 2 | 273,14 (no 273,13); neto = monto de 17 días | D-099 | JUnit |
| 1B-03 | propiedad: base, tasa, días y fin aleatorios | `Σ correcciones + neto = total`; neto = `HALF_UP(base×tasa×díasNetos)`; nunca negativo | D-099 | jqwik |
| 1B-04 | caso D-375 (el IT de hoy, re-etiquetado) | ver sección anterior | D-249, D-293 | Testcontainers + MutableClock + Inv. |
| 1B-05 | ND paga el 2/5 antes de registrar la baja, sin otra deuda | crédito libre 400,00, ND `PAID`, saldo a favor 400,00, 0 `Refund` | D-264 | TC + MutableClock + Inv. |
| 1B-06 | ND paga + cuota de abril impaga | el crédito libre se imputa a la cuota en la misma transacción (si alcanza; si no, queda a favor) | D-134, D-136 | TC + Inv. |
| 1B-07 | baja el 31/5 fechada 1/4 (límite inferior de D-249): ND marzo, ND abril de marzo, ND abril de abril, ND mayo | marzo intacta; 29 días; abril de abril `CANCELLED` por NC total con clave **no** liberada; mayo idem; una NC por ND | D-127, D-202 | TC + MutableClock + Inv. |
| 1B-08 | ND entera posterior y paga | crédito libre por el total, sigue `PAID` | D-127 | TC + Inv. |
| 1B-09 | ND final `SETTLEMENT` 1–2/5 (pago el 2/5), baja fechada 28/4 registrada el 3/5 | ND de pago entera corregida | D-332 | TC + MutableClock |
| 1B-10 | fecha informada = hoy (sin días posteriores facturados) | 0 NC, 0 correcciones | D-249 | TC |
| 1B-11 | versión vigente el día del fin con congelar = no (y otra posterior que congela) | 0 NC | D-148, D-360 | TC + MutableClock |
| 1B-12 | ND en `PAYMENT_UNDER_REVIEW` al registrar | sin NC en esa ND; las otras ND sí; al aprobar → libre; al rechazar → reducción; si nadie decide, el barrido no la toca | D-153 | TC + MutableClock |
| 1B-13 | alumno con carrera y curso; baja solo del curso | solo se corrigen ND de orígenes del curso | D-293 | TC |
| 1B-14 | matrícula (`ENROLLMENT_FEE`) con ND | se corrige igual que la cuota | D-293 | TC |
| 1B-15 | egreso y baja por mora con fin anterior a días facturados (si aplica P9) | misma corrección | D-293 | TC + MutableClock |
| 1B-16 | listener caído (publicación incompleta) | el barrido de las 03:00 corrige; el listener republicado después no duplica | — | TC + MutableClock + Awaitility |
| 1B-17 | baja y cierre de mes de la misma cuota a la vez | o la ND se emite y se corrige, o se emite recortada; nunca días posteriores sin corregir; nunca 500 | D-293 | hilos reales contra Postgres, sin `@Transactional` + Inv. |
| 1B-18 | listener y barrido corrigen la misma ND a la vez | una NC, una corrección; el otro "ya corregido" | — | hilos reales + Inv. |
| 1B-19 | corrección y pago de la ND a la vez | o reducción y el pago de 3.400,00, o pago de 3.800,00 y crédito libre; I-03/I-04 verdes | D-136 | hilos reales + Inv. |
| 1B-20 | `INSERT` solapado o `UPDATE`/`DELETE` en `late_fee_charge_correction` | exclusión `23P01` / trigger append-only | — | TC |
| 1B-21 | motivo `LATE_FEE_CORRECTION` en `POST /invoices/{id}/credit-notes` y en `…/cancellations` | 400 `INVALID_CREDIT_NOTE_REASON` | D-165, D-127 | JUnit (Policies) + MockMvc |
| 1B-22 | baja registrada por el administrativo | 0 `AuthorizationRequest`; NC con `issued_by_process`; (si P1 = B, el caso cambia) | D-216, D-250 | TC |
| 1B-23 | valores máximos: ND con total en el tope de `numeric(12,2)` y 31 días, corregir 31 / 30 | NC total (cancelación) / complemento sin desborde; columnas `corrected_days` 1..31 | — | TC |
| 1B-24 | registro a las 00:30 de Buenos Aires con `TZ=UTC` | `fact_date`/`issue_date` en fecha local | D-244 | MutableClock + `TZ=UTC` |
| 1B-25 | NC fuera de la ventana según la regla de P5 | se emite igual y Secretaría recibe un aviso; dentro de la ventana, sin aviso | D-325 | TC + Awaitility |
| 1B-26 | checker: inserciones por SQL de corrección fuera del período, con días ≤ fin, monto distinto del complemento, NC con otro receptor | una violación I-11i por caso; escenario limpio verde | — | TC (extiende 9B2-20) |
| 1B-27 | secuencias aleatorias: avanzar días, barrido, pagar cuota o ND, comprobante en revisión, reversión, baja con fecha informada aleatoria dentro de D-249 | después de cada paso (publicaciones drenadas): I-11 redefinido + I-01…I-19; ningún día posterior al fin queda cobrado neto | D-293, D-249 | jqwik + TC (extiende 9B2-21) |
| 1B-28 | código de producción | `enrollment..` no llama a nada de `billing.note`; la baja no escribe facturas en su transacción; solo Policies/dominio lanzan excepciones | — | ArchUnit + Modulith |

## Partición

Estimación ~90k (cálculo + tabla + operación ~35k, disparo y barrido ~20k, invariantes ~10k, tests ~25k): **un solo paquete** si P1, P2 y P4 se aceptan como se recomiendan. Si P4 pide algo distinto de "diferir", o P6/P12 suman modelo, partir en:

| Paquete | Qué | Est. |
|---|---|---|
| V2-03c1b1 | calculadora, tabla, migración, operación, listener, I-11 redefinido, 1B-01…1B-11, 1B-13, 1B-14, 1B-20…1B-24, 1B-26, 1B-28; D-375 → `implementada` | ~70k |
| V2-03c1b2 | revisión diferida, barrido de respaldo, aviso a Secretaría, 1B-12, 1B-15…1B-19, 1B-25, 1B-27 | ~35k |

Depende de V2-03c1 (#233, mergeado). No pisa V2-03c2 salvo `WithdrawnEnrollmentFacts` (si P6 suma `registeredOn`): coordinar el orden con el orquestador.

## Riesgos

| # | Riesgo | Mitigación |
|---|---|---|
| R1 | I-11c/e no pueden ponerse verdes sin redefinirse (tabla inmutable) | P8; corrección por días + I-11i |
| R2 | `CancelInvoiceCommand.releasesChargeKeys()` libera la clave para todo origen de sistema | la operación nueva llama `toInvoiceCancellationApplication(false)`; 1B-07 lo afirma |
| R3 | lock cuenta ↔ inscripción en la transacción de la baja | todo efecto de billing después del commit (P2) |
| R4 | duplicar la regla de congelamiento/habilitación | extraer el predicado de `LateFeeContextLoader.java:76-78` a un componente que usen emisión, corrección y oráculo |
| R5 | `LateFeesMetricQuery` (panel de mora, V2-19) cuenta como anuladas solo `LATE_FEE_ANNULMENT` | P11 |

## Contradicciones o dudas con decisiones existentes

1. **D-299 vs D-249/D-375.** En Obsidian D-299 sigue `vigente` ("¿Se puede fechar una baja hacia atrás? No… Reemplaza el 'hasta el mes anterior' de D-249"), pero D-249 se precisó el 15-oct (borde confirmado por Gabriel) con la fecha retroactiva, V2-03c1 la implementó y D-375 parte de esa premisa. En el registro del repo D-299 no existe. Hay que marcar D-299 como reemplazada (P10).
2. **D-375 "la ND original no se anula" vs D-127.** Cuando todos los días cobrados de una ND impaga son posteriores a la fecha informada (F3, 1B-07), la NC cubre todo el impago y D-127 dice que eso es una cancelación (`CANCELLED`). El código lo fuerza (`CreditNote.java:181-186`). Propuesta: aplicar D-127 en ese caso (P3).
3. **Circuito de aprobación.** D-375 dice "con aprobación según corresponda (D-204/D-237 definen el circuito)": D-204 manda a pedido del director y D-237/D-300 a NC automática. D-165 ("toda reducción aprobada por el director") está precisada por D-229/D-290/D-300. No hay una regla única: P1.
4. **"Los invariantes I-11c e I-11e se cumplen sobre esa ND" (caso de test de D-375).** Literalmente es imposible sin editar `late_fee_charge` (D-036: nada se edita). La lectura propuesta: se cumplen netos de correcciones (P8).
5. **D-264 / D-134 vs "saldo a favor que no se devuelve".** D-375 dice que el crédito de una ND paga queda a favor; la operación de NC v2 lo imputa en el acto a la deuda más vencida (D-134). No se contradicen, pero si el alumno tiene deuda el saldo a favor se consume enseguida y no llega a "verse": P14.
6. **Fecha del hecho de la NC.** D-244 pide guardar la fecha del hecho; hoy `IssueCreditNoteOperation` usa la fecha de negocio para emisión y hecho, y la fecha de registro de la baja no se guarda en ningún lado (`WithdrawnEnrollmentFacts` y V115 solo tienen la fecha informada): P5 y P6.

## Preguntas abiertas

1. **¿La NC de corrección necesita aprobación del director?** (a) **Recomendada: no, operación de sistema** auditada como proceso, por los argumentos de la sección Autorización; (b) según D-216 (directa si registra el director, pedido si registra el administrativo); (c) siempre pedido al director.
2. **¿Cuándo se dispara?** (a) **Recomendada: después del commit de la baja** (evento de billing con outbox de Modulith) + conciliación en el barrido nocturno; (b) dentro de la misma transacción de la baja (atómico, pero un error de billing tira la baja y hay riesgo de orden de locks).
3. **ND impaga cuyos días cobrados son todos posteriores:** (a) **Recomendada: `CANCELLED` por NC total (D-127), sin liberar la clave**; (b) NC por el total dejándola emitida con pendiente 0 (exige una excepción a D-127).
4. **ND con un comprobante en revisión al registrar la baja:** (a) **Recomendada: diferir esa ND** hasta que se decida el comprobante (como D-311/D-153) y corregirla entonces; (b) acreditar igual (choca con D-153 y con D-136: el comprobante dejaría de coincidir con el pendiente).
5. **Plazo de 15 días (contador) y fecha del hecho:** (a) **Recomendada: el hecho es el registro de la baja**; `fact_date` = fecha de registro; si el contador dice "desde la fecha informada", emitir igual y avisar a Secretaría (patrón D-325); (b) el hecho es la fecha informada desde ya.
6. **¿Dónde queda la fecha de registro de la baja?** (a) **Recomendada: columna `withdrawal_registered_on` en las dos tablas de inscripción** (auditoría junto a V115) y en `WithdrawnEnrollmentFacts`; (b) solo en el evento (el barrido de respaldo no la tendría y usaría la fecha en que corre).
7. **Redondeo de la parte acreditada:** (a) **Recomendada: complemento** (lo que queda de la ND = lo que se habría emitido por los días que sí correspondían; ejemplo 273,14); (b) producto directo `HALF_UP(base × tasa × días a corregir)` (puede diferir 0,01 y el neto no coincide con ninguna emisión posible).
8. **¿Se acepta redefinir I-11c/I-11e netos de correcciones** (y sumar I-11i), en vez de la lectura literal del caso de test de D-375? (a) **Recomendada: sí**; (b) otra forma de cumplirlos (no hay ninguna sin editar documentos).
9. **¿A qué fines de inscripción aplica?** (a) **Recomendada: a todos los que congelan (baja voluntaria, baja por mora, egreso)**, porque la regla es "días posteriores a un fin congelado" (D-293); en la práctica solo la baja voluntaria tiene fecha retroactiva; (b) solo la baja voluntaria con fecha informada.
10. **D-299:** (a) **Recomendada: marcarla "reemplazada por D-249 (precisión del 15-oct)"** en Obsidian, con su entrada en la Bitácora; (b) otra lectura (D-299 seguiría prohibiendo la retroactividad y D-375 no tendría caso).
11. **Panel de mora del tablero (V2-19, `LateFeesMetricQuery.java:55-58`):** (a) **Recomendada: fuera de este paquete**; anotar en V2-19 una serie "corregidos por baja" separada de "anulados" (para no mezclar con D-290); (b) contarlas ya como anuladas.
12. **Reuso para V2-09c (exceso por pago con fecha anterior, `LateFeeOverchargeRecorder`):** (a) **Recomendada: tabla `late_fee_charge_correction` con columna `cause`** (hoy un solo valor) para que 09c sume `BACKDATED_PAYMENT` con `LATE_FEE_ANNULMENT` sin otra migración de modelo; (b) tabla específica de la baja.
13. **ND que ya tiene una NC manual (`BILLING_ERROR`) y no admite acreditar el complemento entero:** (a) **Recomendada: acreditar hasta lo acreditable, registrar la corrección por los días que cubre y `warn` + métrica** para revisión; (b) no corregir y avisar; (c) fallar.
14. **Crédito libre de una ND paga:** (a) **Recomendada: imputarlo en el acto a la deuda más vencida** (D-134, como toda NC v2), y solo si sobra queda a favor (devolución por V2-04c2, D-264); (b) dejarlo a favor sin imputar hasta que el alumno decida (contradice D-134).
15. **Aviso al alumno:** (a) **Recomendada: sí, el aviso existente de NC** con texto propio ("Corregimos el recargo de la ND-… por N días posteriores a tu baja"); (b) sin aviso.
