---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada, con preguntas abiertas
---

> [!warning] Archivada (7-oct-2026): reemplazada por el Motor de facturación v2 (18.13a mergeada, 18.13b descartada; las decisiones Q1–Q12 están en el Registro). Vigente: [[Propuesta - Motor de facturación v2]], [[Fase V2-00 - Registro de decisiones y validaciones de configuración]]

# Fase 18.13 — Blindaje estructural del motor de facturación

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones compartidas".
Fuente: [[Auditoría - Blindaje del motor de facturación]] (38 reglas, 15 en ROJO), **re-verificada
contra `origin/develop` en `7e48c2b`** (merge de #152). Pedido de Gabriel del 4 de octubre de 2026:
"nuestro módulo de facturación es CORE, tiene que ser súper sólido; no quiero simples if o
validaciones sueltas en el código".

Es la primera de tres fases de blindaje. Esta construye la **estructura**: un único punto de
emisión, todos los caminos de matrícula y cuota pasando por un planificador, la máquina de estados
de `Invoice`, la base del sistema de políticas y las validaciones de configuración que no pueden
esperar. La configuración versionada con aprobación va en [[Fase 18.14 - Configuración de facturación versionada]]
y la descomposición del planificador en políticas, el estado de cobranza y los tests de propiedad
en [[Fase 18.15 - Políticas de cargos y estado de cobranza]].

Tiene **dos entregas con PR propio** (mismo criterio que 18.12a/b):

| Entrega | Qué es | Estimación |
|---|---|---|
| **18.13a** Emisión única | Base de políticas (`Policy`, `PolicyVerdict`, `PolicySet`), `ChargeIssuer`, `CourseChargePlanner`, rutas de admisión, ingreso, UPFRONT y cursos, reglas ArchUnit de emisión | ~300k tokens (Sonnet medio) |
| **18.13b** Estados y congelamiento | Máquina de estados de `Invoice` sin setters, historial de estados, `ConfigurationFreezePolicy`, coherencia de año lectivo y de `CollectionsPolicy`, reglas ArchUnit de mutación | ~280k tokens (Sonnet medio) |

## Depende de

- [[Fase 18.11 - Matrícula como requisito de inscripción]] mergeada (#152, `7e48c2b`): planificador
  `MonthlyChargePlanner`, `ChargePlanExecutor`, `ChargePlanningContextLoader`, plantillas con
  matrículas por slot.
- [[Fase 18.12 - Simulación temporal del motor de cuotas]] **18.12a** mergeada (#151): `Clock`
  inyectado, `MutableClock` (`backend/src/test/java/com/red_escuela/backend/shared/time/MutableClock.java`).
  **No depende de 18.12b** (el harness todavía no existe): los tests temporales de esta fase extienden
  `AbstractChargeSequenceTest` (`backend/src/test/java/.../billing/service/AbstractChargeSequenceTest.java:54`,
  ya tiene `today(...)`, `runEveryMonth(...)` y `assertInvariants(...)`). Cuando 18.12b exista, sus
  invariantes I1–I16 cubren también lo de esta fase.
- [[Fase 18.9 - Reglas de arquitectura]] mergeada (#153): `ArchitectureRules`, `ArchitectureTest`,
  almacén congelado en `src/test/resources/archunit-frozen/`.
- **Bloquean la implementación** las preguntas Q1, Q2, Q3 (UPFRONT) y Q4 (cancelar con pagos) del
  final. El resto tiene recomendación y puede implementarse con ella si Gabriel la confirma.

Queda **sin resolver** al terminar 18.13 (lo retoman las fases siguientes):
- `ProgramYearBillingTemplate` y `CollectionsPolicy` siguen editándose en el lugar (con freeze y
  coherencia, pero sin versión, sin vigencia y sin aprobación): **18.14**.
- `Invoice` no guarda la versión de configuración (no existe todavía): **18.14**.
- `MonthlyChargePlanner` sigue siendo una cadena de `if` y quedan copias de reglas en el gate de
  matrícula y en `RecurringFeeWindowService` para cursos: **18.15**.
- `ProgramEnrollment.setBillingStanding` sigue público (con lista blanca ArchUnit): **18.15**.

## Estado actual verificado (`origin/develop` `7e48c2b`)

Rutas bajo `backend/src/main/java/com/red_escuela/backend/`.

| Hecho | Dónde |
|---|---|
| `Invoice` tiene `@Getter @Setter` a nivel de clase; `status`, `baseAmount`, `dueDate`, `period`, `templateId`, `enrollmentFeeSlot` se pueden cambiar desde cualquier lado | `billing/entity/Invoice.java:23-24` |
| `registerPayment` no valida estado ni saldo; solo moneda | `Invoice.java:145-158` |
| Las guardas de pago (estado `CANCELLED`/`WAIVED`, monto > 0, no pagar de más) viven en el use case | `billing/usecase/payment/RegisterPaymentService.java:93-105` |
| `cancel` no mira pagos aplicados; usa `IllegalStateException` (409 genérico) | `Invoice.java:169-177` |
| `applyAdjustment` no tiene guarda de estado (el use case manual sí: `ApplyInvoiceAdjustmentService.java:26`); `getAmountDue` recorta negativos a cero en silencio | `Invoice.java:179-199`, `:127` |
| `new Invoice()` solo en `InvoiceFactory` (5 lugares) pero con 10 métodos públicos de creación y ninguna regla que lo imponga | `billing/service/InvoiceFactory.java:65,123,178,190,206`; `ArchitectureRules.java` no tiene reglas de billing |
| Mutaciones post-emisión: adopción de la matrícula de admisión por setters; vínculo del curso por setter | `billing/service/ProgramEnrollmentBillingScheduler.java:74,81-82`; `billing/usecase/paymentreceipt/ApprovePaymentReceiptService.java:89` |
| Matrícula de ingreso fuera del planificador, con `createForProgramAtomic` (no traduce el duplicado) y descuento por `if` | `ProgramEnrollmentBillingScheduler.java:46-70`, llamado desde `billing/usecase/paymentplan/SelectPaymentPlanForProgramService.java:89` |
| **UPFRONT de carrera nunca se emite en producción.** El planificador devuelve `PLAN_NOT_MONTHLY` y no emite cuota; el único que emite UPFRONT es `generateByFrequency`, alcanzable solo desde `generateNextInstallmentForProgram`, que **no tiene llamadores en `main`** (solo tests: `MultiYearProgramBillingTest`, `ProgramCohortBillingTest`, `PromotionServiceTest`, `InvoiceGenerationCompletedPlanTest`, `InvoiceGenerationSuspensionTest`). `ChargePlannerCorrectionsTest` lo confirma: un UPFRONT de 2026 no tiene cuotas hasta que vence el alcance | `billing/planning/MonthlyChargePlanner.java:131-133`; `billing/service/InvoiceGenerationService.java:68-79,122-133`; `src/test/.../ChargePlannerCorrectionsTest.java:231-240` |
| Cuotas de curso fuera del planificador; precio a la fecha de **vencimiento** (no de emisión) | `billing/service/MonthlyInstallmentRowProcessor.java:84` → `InvoiceGenerationService.java:58-65,135-145` → `InvoiceFactory.java:64` |
| Admisión de carrera y de curso: ad hoc, sin inscripción ni plantilla ni slot, vence hoy | `enrollment/usecase/programenrollmentapplication/RequestProgramEnrollmentApplicationService.java:69`; `enrollment/service/CourseEnrollmentApplicationService.java:71` |
| Vencimiento de cuotas de curso y UPFRONT sale de `@Value("${app.billing.recurring-fee-due-days:10}")`, que **no está** en `application.properties` (segunda fuente de configuración, default escondido) | `InvoiceGenerationService.java:44` |
| Configuración del año: el applier valida meses contra el `Term` pero **se saltea si el `Term` no tiene fechas**; no consulta lo emitido | `billing/service/YearBillingConfigurationApplier.java:52-69` |
| `UpdateTermService` cambia fechas sin mirar plantillas ni facturas | `academicstructure/usecase/term/UpdateTermService.java` |
| `CollectionsPolicy`: solo `@NotNull`; `effectiveFrom` acepta cualquier fecha (incluso pasada); `@Setter`; único CHECK es el del recargo | `billing/dto/CreateCollectionsPolicyRequest.java:8-15`; `billing/usecase/collectionspolicy/CreateCollectionsPolicyService.java:30-36`; `V81__money_currency_billing.sql:75` |
| `MonthlyChargePlanner` está anotado `@Component` (el paquete `planning` no es puro de Spring) | `MonthlyChargePlanner.java:12` |
| No hay `findByIdForUpdate` en `ProgramEnrollmentRepository` ni en `CourseEnrollmentRepository` | grep sin resultados |
| Tests que usan setters de `Invoice` o `new Invoice()`: 159 líneas en 23 archivos | grep en `backend/src/test` |
| Última migración en `develop`: V86. `master`: V70. Único PR abierto (#117) no trae migraciones de billing | `db/migration/`, `gh pr list` |

## Hallazgos de la auditoría que ya no aplican tras el merge de 18.11

La auditoría se hizo en `67c347d`; el merge agregó `1ffea69` y `04e3a50`.

- **R23 (cuotas que nacen vencidas): resuelto para el planificador.** `MonthlyChargePlanner.java:157`
  ahora vence a `today + recurringFeeDueDays` (columna nueva `recurring_fee_due_days`, CHECK 1..60 en
  `V86:6,26`). `generateByFrequency` también (`InvoiceGenerationService.java:124,130`). **Sigue
  abierto** solo en la admisión (vence hoy, es por diseño: se paga con el comprobante en el acto).
- **R23 bis:** el job ya no usa `month.atDay(1)` como "hoy" (`MonthlyInstallmentRowProcessor.java:52,62`).
- **`app.billing.irregular-term-types`:** default vacío (`ChargePlanningContextLoader.java:48`), como decidió Gabriel.
- **Baja del suspendido al cierre del cuatrimestre:** configurable por año (`withdraw_suspended_at_term_end`,
  `SuspendedEnrollmentClosureService.java:101-113`). La regla R28 sigue siendo ROJA en forma (`if` + setter).
- Números de línea de la auditoría corridos en `SuspendedEnrollmentClosureService` (el `WAIVE_DEBT` está en `:94`, el setter en `:89`).
- **InvoiceFactory** tiene 10 métodos públicos de creación, no 11.
- Todo lo demás de la auditoría se re-verificó y sigue igual (tabla de arriba).

## Flujos (spec funcional)

### F1. Toda factura nace en un solo lugar

Cualquier factura (cuota, matrícula, admisión, cargo ad hoc) se emite con `ChargeIssuer.issue(ChargeRequest)`.
El pedido dice **por qué** se emite (`IssueReason`) y el emisor:

1. bloquea la inscripción destinataria (`SELECT ... FOR UPDATE`) para serializar emisiones concurrentes;
2. evalúa el `IssuancePolicySet` (abajo); si alguna política rechaza, no emite y devuelve el veredicto;
3. resuelve el precio vigente **a la fecha de emisión** (salvo cargo ad hoc con monto explícito) y guarda el `PriceRevision` usado;
4. crea la factura con `Invoice.issue(...)` (estado `PENDING`, fila de historial `ISSUED`);
5. aplica los ajustes que correspondan por política (descuento de ingreso, beca, promoción);
6. persiste y loguea pedido, veredictos y resultado.

Resultado: `Issued(invoice)`, `AlreadyIssued(invoiceId)` o `Rejected(evaluation)`. Un duplicado nunca
es un 500: en una transacción propia (`REQUIRES_NEW`, jobs) el 23505 se traduce a `AlreadyIssued`;
en la transacción del llamador (selección de plan, gate de matrícula) el bloqueo más
`NotAlreadyIssuedPolicy` lo evitan antes de insertar y, si igual llega un 23505, es un bug y se
propaga `DuplicateChargeException` (409).

Criterios:
- Dado cualquier camino de emisión del sistema, cuando se emite una factura, entonces se creó vía `ChargeIssuer` (lo garantiza ArchUnit, no la revisión de código).
- Dado un pedido de emisión con vencimiento anterior a hoy, entonces se rechaza con `DUE_DATE_BEFORE_ISSUE_DATE` y no se crea nada.
- Dado un pedido de matrícula de carrera sin plantilla o sin slot, entonces se rechaza con `ENROLLMENT_FEE_SLOT_REQUIRED`.
- Dado un pedido `AD_HOC` de `RECURRING_FEE`, `ENROLLMENT_FEE` o `SUBSCRIPTION_FEE`, entonces se rechaza con `FEE_TYPE_NOT_ALLOWED_FOR_REASON`.
- Dado dos selecciones de plan concurrentes para la misma inscripción, entonces queda una sola matrícula de ingreso y ninguna respuesta es 500.
- Dado un cambio de precio a mitad de mes, cuando se emite una cuota después del cambio, entonces lleva el precio nuevo y su `price_revision_id`; las ya emitidas conservan el suyo.

### F2. Matrícula de ingreso por el planificador

Hoy la emite `ProgramEnrollmentBillingScheduler.generateEnrollmentFee` con un `if` para el descuento.
Pasa a ser un cargo del planificador con `entry = true`:

- El planificador identifica como **matrícula de ingreso** el slot del ciclo del cohorte que cubre
  `entryMonth` (`YearCycle.slotOf(entryMonth)`), sin importar qué camino dispare la emisión
  (selección de plan, job, gate a demanda). Así el descuento no depende "de pasar por este servicio" (R12).
- Período: `entryMonth` (comportamiento actual, Q9). Vencimiento: `cursadaStart` si es hoy o futuro;
  si ya pasó, `hoy + lateEnrollmentFeeDueDays` (`EntryFeeDueDateStrategy`, igual que hoy `ProgramEnrollmentBillingScheduler.java:61`).
- Descuento: `EntryFeeDiscountPolicy` decide aplicar `cohort.entryFeeDiscount` si es matrícula de
  ingreso **y no viene de la admisión** (decisión de Gabriel del 4 de octubre: la de admisión no lleva descuento).
- `SelectPaymentPlanForProgramService` deja de llamar al scheduler: pide el plan del mes con
  `IssueReason.PLAN_SELECTION` (hoy ya llama a `generateChargesForProgram` en `:90`). `ProgramEnrollmentBillingScheduler.generateEnrollmentFee` se elimina.

Criterios:
- Dado un ingresante FIRST que elige plan mensual el 15-feb-2027, entonces tiene una sola matrícula `ENROLLMENT_FEE` período 2027-03, `issue_reason = PLAN_SELECTION`, sin descuento (cohorte FIRST con 0%).
- Dado un ingresante SECOND con descuento 50%, cuando la matrícula la emite el job (no la selección de plan), entonces igual lleva el ajuste `DISCOUNT` de 50%.
- Dado un ingresante que ya pagó la matrícula en la admisión, cuando elige plan, entonces no se emite otra (`ALREADY_ISSUED`) y la de admisión no tiene descuento.

### F3. Matrícula de admisión sin adopción por setters

- Al solicitar la admisión (`RequestProgramEnrollmentApplicationService:69`), se emite con
  `IssueReason.ADMISSION` y destinatario `AdmissionApplicant(program, cohort)`: ya nace con
  `templateId` y `slot` (del cohorte elegido, que hoy ya llega en `command.cohortId()`), período
  `entryMonth` y vencimiento hoy (se paga con el comprobante en el acto).
- Al aprobar, `Invoice.attachToEnrollment(programEnrollment)` reemplaza a `adoptAdmissionFee`: solo
  vale si la factura es de origen `ADMISSION`, todavía no tiene inscripción y la carrera coincide;
  si no, `InvoiceAlreadyAttachedException` (409) o `InvoiceAttachmentMismatchException` (409). Queda
  en el historial como evento `ATTACHED`. No cambia monto, período, plantilla, slot ni estado.
- Curso: igual, `IssueReason.COURSE_ADMISSION`; `ApprovePaymentReceiptService:89` usa `attachToEnrollment(courseEnrollment)`.
- Rechazo de la admisión: `invoice.cancel(actor, reason)` (ya existe en `RejectProgramEnrollmentApplicationService.java:37`), ahora con la guarda de 18.13b.

Criterios:
- Dado una solicitud de admisión, entonces la factura nace con plantilla y slot y queda cubierta por `uk_invoice_enrollment_fee_slot` en cuanto se vincula.
- Dado una factura ya vinculada, cuando se intenta vincular de nuevo, entonces 409 y no cambia nada.
- Dado una factura que no es de admisión, cuando se intenta vincular, entonces 409.

### F4. UPFRONT de carrera (hoy no se emite)

Bloqueado por Q1–Q3. Diseño con la recomendación (N facturas mensuales al elegir el plan, como
hacía `generateByFrequency`):

- El planificador, para un mes en el que la selección vigente es `UPFRONT` y todavía no emitió
  sus cuotas, planifica `scopeMonths` cargos `RECURRING_FEE` (uno por mes desde `effectiveFrom`),
  cada uno sujeto a rango y tope del año lectivo (las mismas reglas que la cuota mensual), con
  vencimiento `hoy + recurringFeeDueDays` y precio a hoy. `IssueReason.UPFRONT`.
- Se emite en la selección del plan y, si algo falló, el job del 1 al 5 lo completa (idempotente por período).
- Si Q2 se confirma: `UpfrontDiscountPolicy` aplica `PaymentPlanOption.upfrontDiscount` como `DISCOUNT` a cada una.
- Al vencer el alcance vuelve a mensual (ya existe en `ChargePlanningContextLoader.java:77-82`; 18.15 lo mueve a política).
- Se borran `generateNextInstallmentForProgram` y `generateByFrequency` para carreras.

Criterios:
- Dado un alumno que elige UPFRONT con alcance 10 el 2-mar-2027, entonces tiene 10 `RECURRING_FEE` (2027-03 a 2027-12), todas `PENDING`, con vencimiento 12-mar-2027 y precio vigente al 2-mar.
- Dado el job corriendo del 1 al 5 de abril, entonces no emite ninguna cuota nueva a ese alumno.
- Dado un alcance que excede las cuotas restantes del año, entonces la selección se rechaza (ya existe: `PaymentPlanSelectionGuard.validateScope`).
- Dado enero de 2028 sin plan nuevo, cuando abre el año lectivo 2028, entonces vuelve a mensual (decisión del 4 de octubre).

### F5. Cuotas de curso por su propio planificador

`CourseChargePlanner` (puro, misma interfaz `ChargePlanner` que el de carreras) reemplaza a
`generateNextInstallmentForCourse`: elegible si `ENROLLED` y no suspendido/dado de baja; mensual:
la cuota del mes si está dentro de la ventana y bajo el tope (hechos que hoy calcula
`RecurringFeeWindowService.canBeBilled`, `:41-48`, pasan a cargarse en un `CourseChargeContextLoader`);
UPFRONT: igual que F4. Vencimiento `hoy + N`, precio a la fecha de emisión (hoy usa la de
vencimiento: `InvoiceFactory.java:64`; la decisión de Gabriel es "precio vigente al emitir").
`IssueReason.COURSE_MONTHLY`.

Criterio: dado un curso con aumento el día 3, cuando el job emite el día 1, entonces usa el precio anterior; el día 4 (alta tardía) usa el nuevo.

### F6. Cargos ad hoc

`CreateAdHocInvoiceFor*Service:41` pasan por `ChargeIssuer` con `IssueReason.AD_HOC` y monto
explícito (no hay `PriceRevision`). `ReasonFeeTypePolicy` limita `AD_HOC` a `EXAM_RIGHT`,
`RETAKEN_SUBJECT_FEE`, `DEGREE_ISSUANCE`, `ADMINISTRATIVE_FEE`.

### F7. Máquina de estados de la factura (18.13b)

Estados: `PENDING`, `OVERDUE`, `PAID`, `WAIVED`, `CANCELLED` (sin cambios en el enum ni en el CHECK
`chk_invoice_status`, V51). El pago parcial **no es un estado**: es `remainingBalance` entre 0 y
`amountDue`. Toda transición es un método del agregado; una transición fuera de la tabla lanza
`IllegalInvoiceTransitionException` (409, código `ILLEGAL_INVOICE_TRANSITION`) con estado y evento.

| Desde | Evento (método) | Hacia | Guardas en el agregado | Efectos |
|---|---|---|---|---|
| — | `issue` (solo `ChargeIssuer`) | PENDING | `dueDate ≥ issuedOn`; monto ≥ 0; moneda del precio = moneda de la oferta | historial `ISSUED` |
| PENDING, OVERDUE | `registerPayment(monto, pago)` parcial | igual | monto > 0; misma moneda; monto ≤ saldo | `PaymentAllocation` |
| PENDING, OVERDUE | `registerPayment` que salda | PAID | ídem; saldo resultante = 0 | historial `PAID` |
| PENDING | `markOverdue(recargo, motivo, hoy, gracia)` | OVERDUE | `hoy > dueDate + gracia`; saldo > 0; sin `SURCHARGE` previo | un `SURCHARGE` sobre el saldo; historial |
| PENDING, OVERDUE | `applyAdjustment(tipo, valor, motivo, actor)` | igual, o WAIVED/PAID si el saldo llega a 0 (Q6) | resultado según Q5 (nunca se recorta en silencio) | `InvoiceAdjustment` |
| PENDING, OVERDUE | `waive(motivo, actor)` | WAIVED | motivo no vacío; saldo > 0 | `WAIVE_DEBT` por el saldo; historial con actor (o `SYSTEM`) |
| PENDING, OVERDUE | `cancel(actor, motivo)` | CANCELLED | motivo no vacío; **sin pagos aplicados** (Q4) | `cancelledBy/At/Reason`; historial |
| — (sin inscripción) | `attachToEnrollment` | igual | origen `ADMISSION`/`COURSE_ADMISSION`; no vinculada; misma oferta | historial `ATTACHED` |
| PAID | `cancel`, `waive`, `markOverdue`, `applyAdjustment`, `registerPayment` | — | **inválido** (se corrige con nota de crédito, Q8) | excepción |
| WAIVED, CANCELLED | cualquiera | — | **inválido**: terminales | excepción |
| PAID | `reversePayment` (contracargo, comprobante revertido) | — | **reservado, no implementado** (Q7) | excepción |

- `markOverdue` deja de devolver `boolean`: el barrido pregunta `isOverdueOn(hoy, gracia)` y solo
  llama a la transición si corresponde; si la factura cambió entre la consulta y el lock (pago
  concurrente), la transición lanza y el row processor la cuenta como omitida, no como fallo.
- Pagos concurrentes: `findByIdForUpdate` (ya existe) + `@Version` + guarda de saldo **dentro** del agregado.
- `RegisterPaymentService.java:93-105` pierde sus `if`: delega en `registerPayment`. Las excepciones
  `InvoiceNotPayableException` y `PaymentExceedsInvoiceBalanceException` se conservan (mismo `code`, contrato HTTP).
- Los cuatro usos de `applyAdjustment(WAIVE_DEBT, ...)` para condonar (`SuspendedEnrollmentClosureService.java:94`,
  `StudentDebtResolutionService.java:67`) pasan a `waive`.

Criterios: uno por fila de la tabla (feliz e inválido), más:
- Dado una factura con un pago parcial, cuando se intenta cancelar, entonces 409 `INVOICE_HAS_PAYMENTS` (o el flujo que defina Q4).
- Dado el barrido de mora corriendo dos veces el mismo día, entonces la factura tiene un solo `SURCHARGE`.
- Dado dos pagos concurrentes que juntos superan el saldo, entonces uno se registra y el otro recibe 409 sin dejar `PaymentAllocation` huérfana.

### F8. Congelamiento y coherencia de la configuración del año lectivo (18.13b)

Mientras 18.14 no versione la configuración, la edición en el lugar queda protegida por políticas
evaluadas **todas** (no corta en la primera) y devueltas juntas:

| Política | Rechaza con | Cuándo |
|---|---|---|
| `TermHasDatesPolicy` | `TERM_WITHOUT_DATES` | el `Term` de la plantilla no tiene inicio o fin (hoy se saltea en silencio) |
| `FirstFeeNotAfterTermStartPolicy` | `FIRST_FEE_AFTER_TERM_START` | hoy en el applier `:60-62` |
| `SecondFeeWithinTermPolicy` | `SECOND_FEE_OUTSIDE_TERM` | hoy en el applier `:63-67` |
| `InstallmentCountWithinTermSpanPolicy` | `INSTALLMENT_COUNT_EXCEEDS_TERM` | hoy en `@PrePersist/@PreUpdate` de la plantilla |
| `EnrollmentFeeCountFrozenPolicy` | `FEE_COUNT_FROZEN` | cambia la cantidad de matrículas y hay alguna emitida de la plantilla |
| `EnrollmentFeeMonthFrozenPolicy` | `FEE_MONTH_FROZEN` | cambia el mes de un slot que ya tiene matrícula emitida |
| `IssuedInstallmentsWithinRangePolicy` | `INSTALLMENTS_OUTSIDE_NEW_RANGE` | nuevas fechas del `Term` dejan afuera una cuota ya emitida |
| `InstallmentCountNotBelowIssuedPolicy` | `INSTALLMENT_COUNT_BELOW_ISSUED` | el nuevo span o cantidad queda por debajo de las cuotas ya emitidas a algún alumno en ese ciclo |

Se evalúan en `UpdateYearBillingConfigurationService`, en `CreateProgramYearBillingTemplateService`
(solo coherencia) y en `UpdateTermService` (todas, por cada plantilla del `Term`). Para no hacer
depender `academicstructure` de `billing`, `academicstructure` declara el puerto
`TermScheduleChangeValidator` y `billing` lo implementa. Respuesta: 409
`{ "code": "BILLING_CONFIGURATION_FROZEN" }` o 400 `{ "code": "INVALID_YEAR_BILLING_CONFIGURATION" }`
(el `code` de la primera violación no alcanza: ver "Contrato de violaciones" abajo).

Lo libre a mitad de año (anticipación, días de vencimiento, pausa, bloqueos, solo finales, descuento
de ingreso) sigue libre y solo afecta lo que se emita después. Lo emitido no se toca.

Criterios:
- Dado un año con la matrícula 1 emitida a un alumno, cuando el director pasa de 2 a 1 matrículas, entonces 409 y la plantilla no cambia.
- Dado el mismo año, cuando cambia el mes del slot 2 (no emitido), entonces se guarda.
- Dado un alumno con cuota de noviembre emitida, cuando se acorta el `Term` a octubre, entonces 409.
- Dado un `Term` sin fechas, cuando se configura su año, entonces 400 `TERM_WITHOUT_DATES`.
- Dado un cambio de `recurringFeeDueDays` a mitad de año (con `MutableClock`), entonces las cuotas ya emitidas conservan su vencimiento y las del mes siguiente usan el nuevo.

### F9. Coherencia de la política de mora (18.13b)

`CollectionsPolicyTerms` (record de dominio) se construye solo a través de `CollectionsPolicyTerms.of(...)`,
que evalúa `CollectionsPolicyCoherencePolicySet` (todas) y lanza `InvalidCollectionsPolicyException`
(400) con las violaciones:

| Política | Código |
|---|---|
| gracia ≥ 0 | `NEGATIVE_GRACE_PERIOD` |
| gracia ≤ días de suspensión < días de baja (Q10) | `SUSPENSION_DAYS_INCOHERENT` |
| 1 ≤ facturas para suspender ≤ facturas para baja | `INVOICE_COUNT_INCOHERENT` |
| vigencia ≥ hoy (Q11) | `RETROACTIVE_EFFECTIVE_DATE` |

`CreateCollectionsPolicyService` construye la entidad desde el VO; la entidad pierde `@Setter`.

Criterios: un caso por fila (inválido → 400 con el código, nada persistido) y uno válido → 201.

### Contrato de violaciones

Un rechazo de configuración puede tener varias causas a la vez. El contrato `{ "code" }` no se
cambia (regla del repo): el `code` es el de la excepción (`INVALID_YEAR_BILLING_CONFIGURATION`,
`BILLING_CONFIGURATION_FROZEN`, `INVALID_COLLECTIONS_POLICY`) y las violaciones viajan en un campo
**nuevo y opcional** `violations: [{ code, message }]`. **Requiere confirmación de Gabriel (Q12)**
porque agrega body a un 400/409 existente; alternativa sin cambiar contrato: un `code` por política y
devolver solo la primera.

## Patrón de diseño usado

- **Specification / Policy + Composite + Chain of Responsibility** (nuevo, en `shared.domain.policy`):
  cada regla es una clase pura `Policy<C>` que devuelve un `PolicyVerdict` con código y motivo;
  `PolicySet<C>` las compone en orden, con dos modos: `firstDenial` (corta, para emitir) y `all`
  (junta todas, para validar configuración). Se eligió sobre `if` en servicios porque cada regla queda
  nombrada, testeable aislada y con el mismo código para log, excepción y front. Los `PolicySet` se
  arman en clases de configuración explícitas (`BillingPolicyConfiguration`), no por autodescubrimiento
  de Spring, para que el orden esté en un solo lugar y aparezca en el diff.
- **Factory con punto único** (`ChargeIssuer`) más **fábrica estática del agregado** (`Invoice.issue`):
  reemplaza a los 10 métodos públicos de `InvoiceFactory`; la unicidad la impone ArchUnit.
- **Strategy**: `ChargePlanner` con dos implementaciones (`MonthlyChargePlanner` para carreras,
  `CourseChargePlanner` para cursos); `DueDateStrategy` por tipo de cargo (cuota, matrícula regular,
  matrícula de ingreso, admisión, ad hoc).
- **State (tabla de transiciones en el agregado)**: `InvoiceTransition` enum de eventos con los
  estados de origen permitidos; los métodos del agregado consultan la tabla antes de mutar.
  Alternativa descartada: una clase por estado (`PendingInvoiceState`...), que con JPA obliga a
  mapear el estado como objeto y no agrega nada a una tabla de 9 filas.
- **Puerto (inversión de dependencia)**: `TermScheduleChangeValidator` en `academicstructure`,
  implementado en `billing`.
- **Reutiliza tal cual**: Template Method por fila de los jobs (`*RowProcessor`, 18.8/18.10),
  `PlanDecision` como motivo auditable del plan (18.11), `Money`/`Percentage` (18.1).

## Diseño técnico

### Paquetes nuevos

```
shared/domain/policy/        Policy, PolicyVerdict, PolicyEvaluation, PolicySet, Policies (allOf/anyOf/not)
billing/issuing/             ChargeIssuer, ChargeRequest, ChargeTarget (sealed), IssueReason, IssueResult (sealed),
                             IssuanceContext, IssuanceContextLoader, DueDateStrategy (+4 impl), BillingPolicyConfiguration
billing/issuing/policy/      DueDateNotBeforeIssueDatePolicy, EnrollmentFeeSlotRequiredPolicy, ReasonFeeTypePolicy,
                             NotAlreadyIssuedPolicy, OfferingCurrencyPolicy, EntryFeeDiscountPolicy,
                             ScholarshipAppliesPolicy, PromotionBenefitCapPolicy, UpfrontDiscountPolicy (si Q2)
billing/planning/            ChargePlanner (interfaz), CourseChargePlanner, CourseChargeFacts; MonthlyChargePlanner sin @Component
billing/configuration/policy/ (18.13b) políticas de F8 y F9, YearBillingConfigurationChange (contexto), CollectionsPolicyTerms
```

### Base de políticas (`shared.domain.policy`)

```java
public interface Policy<C> {
    String name();
    PolicyVerdict evaluate(C context);
}

public record PolicyVerdict(String policy, boolean allowed, String code, String reason) {
    public static PolicyVerdict allow(String policy) { ... }
    public static PolicyVerdict deny(String policy, String code, String reason) { ... }
}

public record PolicyEvaluation(List<PolicyVerdict> verdicts) {
    public boolean allowed() { ... }
    public Optional<PolicyVerdict> firstDenial() { ... }
    public List<PolicyVerdict> denials() { ... }
}

public final class PolicySet<C> {
    public static <C> PolicySet<C> of(List<Policy<C>> ordered) { ... }
    public PolicyEvaluation evaluateUntilFirstDenial(C context) { ... }
    public PolicyEvaluation evaluateAll(C context) { ... }
}
```

`code` en `SCREAMING_SNAKE_CASE`, estable (se usa en logs, excepciones y front). `reason` en castellano, para el log y la UI.

### `ChargeIssuer`

```java
public sealed interface ChargeTarget {
    record Program(ProgramEnrollment enrollment) implements ChargeTarget {}
    record Course(CourseEnrollment enrollment) implements ChargeTarget {}
    record ProgramApplicant(Program program, ProgramCohort cohort) implements ChargeTarget {}
    record CourseApplicant(Course course) implements ChargeTarget {}
}

public enum IssueReason {
    MONTHLY_JOB, CATCH_UP, PLAN_SELECTION, REACTIVATION, ENROLLMENT_FEE_ON_DEMAND, CONFIGURATION_CHANGE,
    UPFRONT, ADMISSION, COURSE_MONTHLY, COURSE_ADMISSION, AD_HOC, LEGACY
}

public record ChargeRequest(ChargeTarget target, FeeType feeType, YearMonth period, LocalDate dueDate,
                            IssueReason reason, PaymentPlanSelection selection, Long templateId, Integer slot,
                            boolean entry, Money explicitAmount, String description, Subject subject,
                            ExamBoardRegistration examBoardRegistration) {}

public sealed interface IssueResult {
    record Issued(Invoice invoice) implements IssueResult {}
    record AlreadyIssued(Long invoiceId) implements IssueResult {}
    record Rejected(PolicyEvaluation evaluation) implements IssueResult {}
}

@Service
public class ChargeIssuer {
    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public IssueResult issueInOwnTransaction(ChargeRequest request) { ... }
    @Transactional(propagation = Propagation.MANDATORY)
    public IssueResult issueInCurrentTransaction(ChargeRequest request) { ... }
}
```

`LEGACY` no es elegible para pedidos nuevos (`ReasonFeeTypePolicy` lo rechaza siempre): solo existe
para las filas viejas de la migración. `ChargePlanExecutor` traduce cada `PlannedCharge` a un
`ChargeRequest` (con `IssueReason` según quién lo invocó) y llama al emisor; `InvoiceFactory` se borra.

### `Invoice` (agregado)

Fragmento que cambia (18.13a agrega la creación; 18.13b quita los setters):

```java
@Getter
@Entity
@Table(name = "invoice")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Invoice {
    @Enumerated(EnumType.STRING) @Column(name = "issue_reason", nullable = false)
    private IssueReason issueReason;

    @ManyToOne(fetch = FetchType.LAZY) @JoinColumn(name = "price_revision_id")
    private PriceRevision priceRevision;

    @OneToMany(mappedBy = "invoice", cascade = CascadeType.PERSIST)
    private List<InvoiceStatusChange> statusHistory = new ArrayList<>();

    public static Invoice issue(InvoiceDraft draft, LocalDate issuedOn) { ... }
    public PaymentAllocation registerPayment(Money amount, Payment payment) { ... }
    public boolean isOverdueOn(LocalDate today, int graceDays) { ... }
    public void markOverdue(MonetaryAdjustment surcharge, String reason) { ... }
    public void applyAdjustment(InvoiceAdjustmentType type, MonetaryAdjustment value, String reason, Person actor, PromotionBenefit benefit) { ... }
    public void waive(String reason, Person actor) { ... }
    public void cancel(Person actor, String reason) { ... }
    public void attachToEnrollment(ProgramEnrollment enrollment) { ... }
    public void attachToEnrollment(CourseEnrollment enrollment) { ... }
}
```

`InvoiceDraft` es un record en `billing.entity` con todos los campos de emisión. `InvoiceStatusChange`
(entidad append-only, sin setters, tabla `invoice_status_history`): `invoice`, `fromStatus` (nulo en
`ISSUED`), `toStatus`, `event`, `reason`, `actor` (nulo = sistema), `occurredAt` (de `ApplicationTime`).

En 18.13a la clase conserva `@Setter` (para no mezclar dos cambios grandes) pero ArchUnit ya prohíbe
llamar setters de `Invoice` fuera de `billing.entity` y `billing.issuing`. En 18.13b se elimina `@Setter`.

### Repositorios

- `ProgramEnrollmentRepository.findByIdForUpdate(Long)` y `CourseEnrollmentRepository.findByIdForUpdate(Long)` (`@Lock(PESSIMISTIC_WRITE)`), nuevos.
- `InvoiceRepository`: `existsByProgramEnrollmentIdAndFeeTypeAndPeriod`, `existsByCourseEnrollmentIdAndFeeTypeAndPeriod` (este último ya existe), y los conteos que necesitan las políticas de F8: matrículas emitidas por `(templateId, slot)` y máximo de cuotas emitidas por inscripción dentro de un rango de períodos.
- `PriceRevisionService.resolveRevisionForProgram/ForCourse(id, feeType, date)` devuelven la entidad (hoy devuelven `Money`).

### Excepciones nuevas (sobre las bases de 18.2)

`ChargeRejectedException` (409, para los llamadores HTTP que reciben un `Rejected`),
`DuplicateChargeException` (409), `IllegalInvoiceTransitionException` (409), `InvoiceHasPaymentsException` (409),
`InvoiceAlreadyAttachedException` (409), `InvoiceAttachmentMismatchException` (409),
`InvalidYearBillingConfigurationException` (400), `BillingConfigurationFrozenException` (409),
`InvalidCollectionsPolicyException` (400). Ninguna extiende `RuntimeException` directo.
`Invoice.cancel` deja de lanzar `IllegalStateException`.

### Reglas ArchUnit (en `ArchitectureRules`, ejecutadas en `ArchitectureTest`, **no congeladas**)

1. `invoicesAreIssuedOnlyByChargeIssuer`: ninguna clase fuera de `..billing.issuing..` llama a `Invoice.issue(..)`; ninguna fuera de `..billing.entity..` llama a un constructor de `Invoice`.
2. `invoiceHasNoSetters` (18.13b): `Invoice` no declara métodos públicos `set*`. En 18.13a, en su lugar: nadie fuera de `..billing.entity..` y `..billing.issuing..` llama a `Invoice.set*`.
3. `policiesArePure`: clases en `..policy..` y `..billing.planning..` no dependen de `org.springframework..`, `jakarta.persistence..` ni `..repository..`. Exige sacar `@Component` de `MonthlyChargePlanner` y registrarlo con `@Bean`.
4. `yearTemplateIsMutatedOnlyByConfiguration` (temporal hasta 18.14): `ProgramYearBillingTemplate.set*` solo desde `YearBillingConfigurationApplier` y `CreateProgramYearBillingTemplateService`.
5. `billingStandingAllowlist` (temporal hasta 18.15): `setBillingStanding` solo desde `EnrollmentBillingComplianceRowProcessor`, `SuspendedEnrollmentClosureService` y `BillableEnrollment.settleArrears`.

Cada regla nueva lleva su test de fixture que demuestra que detecta la violación (patrón de
`primitiveMoneyRuleDetectsViolations`, `ArchitectureTest.java:22-31`).

### Observabilidad

- `ChargeIssuer`: `info` por emisión (`factura, inscripcion, tipo, periodo, vencimiento, motivo, priceRevision`),
  `info` por `AlreadyIssued`, `warn` por `Rejected` con todos los `code`. Contador Micrometer
  `billing_charge_issued_total{reason,feeType}` y `billing_charge_rejected_total{reason,code}`.
- Transiciones inválidas: `warn` (lo hace el handler de 409).
- `invoice_status_history` responde "quién, cuándo y por qué cambió esta factura" sin leer logs.

## Migración

Números al abrir cada PR (hoy el siguiente libre en `develop` es **V87**).

**18.13a**

```sql
alter table invoice add column issue_reason varchar(30);
update invoice set issue_reason = 'LEGACY';
alter table invoice alter column issue_reason set not null;
alter table invoice add constraint ck_invoice_issue_reason check (issue_reason in
    ('MONTHLY_JOB','CATCH_UP','PLAN_SELECTION','REACTIVATION','ENROLLMENT_FEE_ON_DEMAND','CONFIGURATION_CHANGE',
     'UPFRONT','ADMISSION','COURSE_MONTHLY','COURSE_ADMISSION','AD_HOC','LEGACY'));
alter table invoice add column price_revision_id bigint references price_revision (id);
alter table invoice add constraint ck_invoice_priced_charges_have_revision check (
    issue_reason in ('LEGACY','AD_HOC') or price_revision_id is not null);
alter table invoice add constraint ck_invoice_enrollment_fee_has_slot check (
    fee_type <> 'ENROLLMENT_FEE' or issue_reason = 'LEGACY' or course_enrollment_id is not null
    or (template_id is not null and enrollment_fee_slot is not null));
create index ix_invoice_price_revision on invoice (price_revision_id);
```

**18.13b**

```sql
create table invoice_status_history (
    id bigint generated by default as identity primary key,
    invoice_id bigint not null references invoice (id),
    from_status varchar(20),
    to_status varchar(20) not null,
    event varchar(30) not null,
    reason varchar(500),
    actor_id bigint references person (id),
    occurred_at timestamp(6) not null
);
create index ix_invoice_status_history_invoice on invoice_status_history (invoice_id, occurred_at);
alter table invoice add constraint ck_invoice_cancelled_has_reason check (
    status <> 'CANCELLED' or (cancelled_at is not null and cancelled_reason is not null));
alter table collections_policy add constraint ck_collections_policy_coherent check (
    grace_period_days >= 0 and suspension_after_days >= grace_period_days
    and withdrawal_after_days > suspension_after_days
    and suspension_after_invoice_count >= 1 and withdrawal_after_invoice_count >= suspension_after_invoice_count);
alter table program_year_billing_template add constraint ck_template_recurring_count_positive check (recurring_fee_invoices_count > 0);
```

**Antes de escribir 18.13b**, correr en la base de producción y de demo (si una da filas, se
frena y se consulta a Gabriel; no se "arreglan" datos en la migración sin su decisión):

```sql
select count(*) from invoice where status = 'CANCELLED' and (cancelled_at is null or cancelled_reason is null);
select * from collections_policy where not (grace_period_days >= 0 and suspension_after_days >= grace_period_days
    and withdrawal_after_days > suspension_after_days and suspension_after_invoice_count >= 1
    and withdrawal_after_invoice_count >= suspension_after_invoice_count);
select count(*) from program_year_billing_template where recurring_fee_invoices_count <= 0;
```

Y para Q3 (antes de 18.13a):

```sql
select s.id, s.program_enrollment_id, s.effective_from, s.scope_months,
       (select count(*) from invoice i where i.payment_plan_selection_id = s.id and i.fee_type = 'RECURRING_FEE') as issued
from payment_plan_selection s join payment_plan_option o on o.id = s.payment_plan_option_id
where o.cadence = 'UPFRONT' and s.program_enrollment_id is not null;
```

## Tests

### Unitarios puros (sin Spring)

- `PolicySet`: orden, corte en el primer rechazo, `evaluateAll` junta todos, combinadores `allOf/anyOf/not`.
- Una clase de test por política de emisión, de F8 y de F9, con tabla de casos (permitido, rechazado con su código, borde exacto: vencimiento = hoy, gracia = suspensión, cantidad = 1).
- `InvoiceStateMachineTest`: **producto completo estados × eventos** (5 × 8 = 40 pares) parametrizado: cada par fuera de la tabla lanza `IllegalInvoiceTransitionException`; cada par dentro cambia al estado esperado y escribe una fila de historial; pago exacto, pago de un centavo de más, ajuste que deja saldo 0 con y sin pagos previos (Q6), segundo recargo.
- `MonthlyChargePlannerTest` (existe): casos nuevos de matrícula de ingreso (`entry = true` en el slot que cubre `entryMonth` cuando la emite el job) y de UPFRONT (N cargos, tope, rango, ya emitidos).
- `CourseChargePlannerTest`: elegibilidad, tope, ventana, UPFRONT.

### Integración (Testcontainers, `MutableClock` vía `AbstractChargeSequenceTest`, sin `@Transactional` donde haya `REQUIRES_NEW`)

Matriz explícita. Fixture: carrera ARS, cuota 48.000,00, matrícula 60.000,00, plantilla 2027 de 10
cuotas marzo-diciembre con 1 matrícula en febrero, cohortes FIRST (1-mar) y SECOND (1-ago, 50%),
política de mora gracia 5 / suspensión 30 / baja 90.

| # | Tipo | Línea de tiempo | Esperado |
|---|---|---|---|
| T01 | feliz | FIRST elige mensual el 15-feb-2027 | 1 `ENROLLMENT_FEE` 2027-03 vence 1-mar, `PLAN_SELECTION`, sin ajuste; historial `ISSUED` |
| T02 | feliz | SECOND elige mensual el 20-jul-2027 | matrícula 2027-08 con `DISCOUNT` 50% = 30.000,00 |
| T03 | borde | SECOND con plan, la matrícula la emite el job del 1-ago (se simula fallo de la emisión en la selección con `@MockitoSpyBean`) | igual lleva 50% |
| T04 | feliz | admisión 10-dic-2026 → aprobación 15-dic → plan 20-dic | factura `ADMISSION` con plantilla y slot; vinculada; sin descuento; la selección no emite otra |
| T05 | infeliz | admisión rechazada | `CANCELLED` con motivo; historial con actor |
| T06 | infeliz | vincular dos veces la misma factura de admisión | 409, sin cambios |
| T07 | concurrencia | dos selecciones de plan simultáneas (dos hilos, `CountDownLatch`) | 1 matrícula, ninguna respuesta 500 |
| T08 | feliz (Q1–Q2) | UPFRONT alcance 10 el 2-mar-2027 | 10 `RECURRING_FEE` 03..12, vencen 12-mar, precio al 2-mar, (descuento si Q2) |
| T09 | borde | mismo alumno, job del 1 al 5 de abril y de diciembre | ninguna emisión nueva |
| T10 | borde | UPFRONT con aumento de precio el 15-mar | las 10 conservan el precio del 2-mar |
| T11 | borde | UPFRONT, ene-2028 sin plan nuevo, avance a mar-2028 | vuelve a mensual: matrícula 2028-02 y cuotas mensuales |
| T12 | feliz | curso mensual, aumento el día 3, job el 1 y alta tardía el 4 | precio viejo el 1, nuevo el 4; vencimiento hoy+10 |
| T13 | infeliz | cargo `AD_HOC` de `RECURRING_FEE` | `Rejected` con `FEE_TYPE_NOT_ALLOWED_FOR_REASON` |
| T14 | feliz | pago parcial y luego total | `PENDING` → `PAID`; historial 2 filas |
| T15 | infeliz | pago de un centavo de más | 409 `PAYMENT_EXCEEDS_INVOICE_BALANCE`, nada persistido |
| T16 | infeliz | pagar `CANCELLED` y `WAIVED` | 409 `INVOICE_NOT_PAYABLE` |
| T17 | borde | vencimiento 12-mar, gracia 5: barrido 17-mar y 18-mar, dos veces el 18 | sigue `PENDING` el 17; `OVERDUE` con un solo recargo el 18 |
| T18 | concurrencia | dos pagos simultáneos que juntos exceden el saldo | uno OK, otro 409; `Σ allocations ≤ amountDue` |
| T19 | infeliz (Q4) | baja voluntaria con factura parcialmente paga | según Q4 (recomendado: nota de crédito por lo pagado y luego `CANCELLED`) |
| T20 | feliz | suspendido no regulariza, cierre del cuatrimestre | facturas `WAIVED` por `waive`, actor sistema, motivo de cierre |
| T21 | infeliz | 2→1 matrículas con la 1 emitida | 409 `FEE_COUNT_FROZEN` |
| T22 | feliz | cambia mes del slot 2 no emitido | 200 |
| T23 | infeliz | acortar el `Term` con cuota de noviembre emitida | 409 `INSTALLMENTS_OUTSIDE_NEW_RANGE` desde `PUT` del `Term` |
| T24 | infeliz | `Term` sin fechas | 400 `TERM_WITHOUT_DATES` |
| T25 | borde | cambio de `recurringFeeDueDays` 10→15 el 10-abr | cuota de abril conserva vencimiento; mayo vence día 16 |
| T26 | infeliz | política de mora gracia −1, suspensión 100 / baja 90, cantidades 0 | 400 con las tres violaciones |
| T27 | regresión | todos los tests de `ChargeSequenceTest`, `ChargePlannerClosingTest`, `ChargePlannerCorrectionsTest` | sin cambio de resultado |

### Migración de tests existentes

- Los 23 archivos con setters de `Invoice` o `new Invoice()` pasan a un helper de test
  `InvoiceTestFactory` (en `src/test/.../billing/entity`) que crea con `Invoice.issue` y lleva el
  estado con transiciones reales (`registerPayment`, `markOverdue`, `cancel`, `waive`).
  `AbstractChargeSequenceTest.markInvoices` (`:239`) y `markAllEnrollmentFees` (`:245`) se reescriben así.
- Los 5 archivos que llaman `generateNextInstallmentForProgram` pasan a disparar
  `MonthlyInstallmentRowProcessor.issueForProgramEnrollment` con el `MutableClock` en el mes.
- ArchUnit importa solo `main` (`RawNowRule.importMainClasses()`), así que los helpers de test no violan las reglas.

## Verificación

- `./mvnw clean verify` en verde en cada entrega (incluye ArchUnit y `SchedulerLockCoverageTest`).
- `grep -rn "new Invoice()" backend/src/main` → solo `Invoice.issue`. `grep -rn "invoiceFactory" backend/src/main` → 0.
- `grep -rn "generateNextInstallmentForProgram\|generateByFrequency\|adoptAdmissionFee\|generateEnrollmentFee(" backend/src/main` → 0.
- En la base demo: ingresante SECOND con plan → matrícula con 50%; UPFRONT → 10 cuotas; admisión → aprobar → elegir plan → una sola matrícula; consultar `invoice_status_history` de una factura pagada.
- Reporte de QA endpoint por endpoint (pagos, ajustes, admisión, configuración del año, `Term`, política de mora) antes de mergear.

## Preguntas para Gabriel

Numeradas Q1–Q12 (las de 18.14 y 18.15 siguen la numeración en sus documentos). Las marcadas
**(bloquea)** hay que cerrarlas antes de lanzar 18.13a.

1. **Q1 (bloquea) — Forma del UPFRONT.** (a) N facturas mensuales emitidas juntas al elegir el plan, como hacía `generateByFrequency`; (b) una sola factura por el total del alcance. **Recomiendo (a):** conserva la idempotencia por período, el tope de cuotas y la nota de crédito por baja anticipada, que ya trabaja por período pagado futuro (`EnrollmentWithdrawalCreditService.java:71-73`).
2. **Q2 (bloquea) — Descuento por pago anual.** `PaymentPlanOption.upfrontDiscount` se configura y nadie lo aplica. (a) Aplicarlo como `DISCOUNT` a cada factura del UPFRONT; (b) borrar el campo; (c) dejarlo sin efecto. **Recomiendo (a)**; (c) es exactamente el "default silencioso" que no queremos.
3. **Q3 (bloquea) — Alumnos UPFRONT ya existentes sin facturas.** Correr la consulta de la sección Migración. Si hay filas: (a) emitir al desplegar con precio vigente al día de emisión y vencimiento a 10 días; (b) emitir con el precio vigente al inicio del plan; (c) no emitir y que administración lo resuelva a mano. **Recomiendo (a)**, que respeta "precio vigente al emitir", con aviso al alumno.
4. **Q4 (bloquea) — Cancelar una factura con pagos parciales** (baja voluntaria `EnrollmentWithdrawalCreditService.java:80`, rechazo de admisión). (a) Prohibirlo; (b) nota de crédito automática por lo pagado y luego cancelar; (c) condonar el saldo (`WAIVED`) en vez de cancelar. **Recomiendo (b)**: el dinero no queda "colgado" en una factura cancelada.
5. **Q5 — Ajuste que supera el monto** (beca 100% + promoción). (a) Rechazar; (b) recortarlo explícitamente al saldo y registrar el monto efectivo en el ajuste; (c) permitir negativo y generar saldo a favor. **Recomiendo (b) en la emisión y (a) en los ajustes manuales.**
6. **Q6 — Saldo 0 por ajuste después de un pago parcial.** Hoy queda `WAIVED`. (a) `PAID` si hubo algún pago, `WAIVED` si no; (b) siempre `WAIVED`. **Recomiendo (a).**
7. **Q7 — Reversión de un pago** (contracargo de Mercado Pago, comprobante aprobado por error). (a) Implementar `PAID → PENDING/OVERDUE` ahora; (b) dejar la transición reservada y registrar el gap en "Deuda técnica y gaps de QA". **Recomiendo (b)**: hoy no hay ningún flujo que revierta un pago.
8. **Q8 — ¿Se puede anular una factura `PAID`?** (a) Nunca: se corrige con nota de crédito; (b) el director puede, generando nota de crédito. **Recomiendo (a).**
9. **Q9 — Período de la matrícula de ingreso.** (a) El mes de inicio de cursada (comportamiento actual, lo usan los escenarios de 18.12b); (b) el mes de matrícula del slot (`slotPeriod`). **Recomiendo (a).**
10. **Q10 — Coherencia de la política de mora.** (a) gracia ≤ suspensión < baja (días) y 1 ≤ facturas para suspender ≤ facturas para baja; (b) permitir suspensión = baja (la suspensión nunca ocurre). **Recomiendo (a).**
11. **Q11 — Vigencia retroactiva de la política de mora.** Hoy se acepta cualquier fecha. (a) Solo hoy o futura; (b) permitir pasada. **Recomiendo (a)**, igual que la configuración versionada de 18.14.
12. **Q12 — Contrato de error con varias violaciones.** (a) Agregar `violations: [{code, message}]` opcional a los 400/409 de configuración; (b) devolver solo la primera violación con su propio `code`. **Recomiendo (a)**: el director ve todo lo que tiene que corregir de una vez.

### Respuestas de Gabriel (2026-10-04)

- **Q1 → (a)** N facturas mensuales emitidas juntas al elegir el plan.
- **Q2 → (a)** `upfrontDiscount` se aplica como `DISCOUNT` en cada factura del UPFRONT.
- **Q3 → (a)** Emitir al desplegar con precio vigente y vencimiento a 10 días. Antes de ejecutarlo en prod, correr en modo simulación (dry-run) y mostrarle el listado a Gabriel.
- **Q4 → (b)** Nota de crédito automática por lo pagado y después cancelar.
- **Q5 → (b) en emisión, (a) en ajustes manuales.** Se recorta al saldo y se registra el monto efectivo; un ajuste manual que supera el saldo se rechaza.
- **Q6 → (a)** `PAID` si hubo algún pago, `WAIVED` si no.
- **Q7 → (b)** Transición de reversión reservada; gap registrado en "Deuda técnica y gaps de QA".
- **Q8 → (a)** Una `PAID` nunca se anula; se corrige con nota de crédito.
- **Q9 → (a)** Período = mes de inicio de cursada.
- **Q10 → (a)** gracia ≤ suspensión < baja (días); 1 ≤ facturas para suspender ≤ facturas para baja.
- **Q11 → (a)** Vigencia de la política de mora solo hoy o futura.
- **Q12 → (a)** `violations: [{code, message}]` opcional en los 400/409 de configuración.
