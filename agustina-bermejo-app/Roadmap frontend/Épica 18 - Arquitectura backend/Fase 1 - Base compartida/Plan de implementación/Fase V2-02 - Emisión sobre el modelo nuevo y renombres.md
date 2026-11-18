---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada
---

# Fase V2-02 — Emisión sobre el modelo nuevo y renombres

Parte de [[Plan de implementación - Base compartida]] (leer sus "Convenciones compartidas") y tercera fase del plan de la [[Propuesta - Motor de facturación v2]] (§14). **Lectura obligatoria antes de implementar:** [[Arquitectura y patrones - Motor de facturación v2]] y [[Estrategia de pruebas - Motor de facturación v2]]; esta fase no los repite, declara qué parte usa.

Fuentes: Propuesta §3.3 (tabla de renombres), §4.3 (factura con renglones), §4.9 (pago anual a demanda: qué revertir de 18.13a), §8.7, §8.8, §8.11, §9.4, §10 y §14; [[Registro de decisiones de facturación]]. Código verificado contra `origin/develop` `b4fbe2d` (merge del PR #154, 18.13a). Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo que se indique otra cosa.

## Entregas

La propuesta estimó ~400k para toda la fase. Medido contra el código, el alcance real no entra en un PR: hay **31 clases de `main`** y **50 clases de test (~13.800 líneas)** que dependen de `Invoice`, `InvoiceStatus`, `FeeType`, `IssueReason` o los planificadores (`git grep -l` sobre `origin/develop`, ver "Migración de los tests"), y el corte al modelo nuevo tiene que ser atómico (no puede haber dos `Invoice` escribiendo a la vez). Se parte en cuatro PR, en este orden:

| Entrega | Qué es | Comportamiento | Migración | Estimación (sin medir) |
|---|---|---|---|---|
| **V2-02a** Renombres | Renombres puros de §3.3 que no dependen del modelo nuevo, paquetes con el subdominio primero (D-173), `backend.md` (N9) | **sin cambio** (salvo nombres de endpoints, códigos de error y valores de enum en la API, ver F1) | sí (renombre de tablas, columnas y valores) | ~200k |
| **V2-02b** Reversión UPFRONT y costura de tests | Se revierte la rama UPFRONT de 18.13a (planificador, regularización, completitud en el job); los 50 tests pasan a usar un fixture y aserciones de dominio (`BillingTestFixtures`, `InvoiceAssertions`) implementados todavía sobre el modelo viejo | cambia solo UPFRONT | no | ~230k |
| **V2-02c** Emisión sobre el modelo nuevo | `InvoiceIssuingOperation` (pipeline de V2-00c), borrador con renglones por `InvoiceFactory`, `InvoiceDiscountCalculator` con "solo el mayor" por tipo de factura, débito en la cuenta corriente, planificadores que devuelven `PlannedInvoice`; **construido y testeado contra las tablas nuevas pero sin cablear** a los disparadores | sin cambio observable (no está cableado) | no (usa las tablas de V2-01) | ~260k |
| **V2-02d** Corte | Los 8 disparadores de emisión pasan al camino nuevo; consumidores de lectura y de cobro sobre el agregado nuevo (puente mínimo hasta V2-03/V2-04/V2-09); DTO y front; se borran `billing/entity/Invoice*`, `InvoiceStatus`, `InvoiceAdjustment*` y sus tablas; los fixtures de V2-02b se reimplementan sobre el modelo nuevo | sí (ver F5 y F6) | sí (drop del modelo viejo) | ~420k |

**Total ~1,1M** (contra ~400k de la propuesta, ver pregunta 1). V2-02b y V2-02c se pueden trabajar en paralelo después de V2-02a (tocan archivos distintos); V2-02d necesita las tres.

## Depende de

- **V2-00 (a, b, c)** mergeada: `@PolicyRule`, `PolicySet.named`, ArchUnit de V2 (reglas 1–8), `UseCaseBranchingTest`, `BillingDecisionCoverageTest`, `BillingInvariantChecker`, PIT, `NonNegativeMoney` (D-171), `BillingOperationPipeline` + `OperationHandlerRegistry` + `outbox_event` (V2-00c).
- **V2-01** mergeada. La spec de V2-01 no existía al escribir esta (6 de octubre de 2026). **Contratos de V2-01 que esta fase asume** (a reconciliar con su documento; si alguno difiere, gana V2-01 y se ajusta esta spec antes de implementar):

| # | Supuesto sobre V2-01 | Lo usa |
|---|---|---|
| S1 | **Convivencia:** el agregado nuevo vive en `billing.invoice` y `billing.account` con tablas propias recreadas desde cero (P20), **sin cablear**; `billing/entity/Invoice.java`, su tabla `invoice` y todos sus consumidores siguen operando hasta V2-02d. Las reglas ArchUnit 4, 9–12 aplican solo a `V2_BILLING_PACKAGES`. **Si V2-01 hace el corte ella misma**, V2-02c y V2-02d se reducen a emisión, lecturas y tests (~-250k) | V2-02c, V2-02d |
| S2 | `InvoiceFactory` con un método por tipo (`createMonthlyInstallmentInvoice`, `createEnrollmentFeeInvoice`, `createAdHocInvoice(InvoiceType, …)`) que devuelve un `Invoice` en `DRAFT` con sus renglones; métodos del agregado `addDiscountToDraftLine`, `issueInvoice(InvoiceNumber, LocalDate issueDate, LocalDate dueDate)`, `discardDraftInvoice` | V2-02c |
| S3 | VO `ChargeKey` con fábricas `forProgramEnrollmentMonthlyInstallment(id, YearMonth)`, `forProgramEnrollmentEnrollmentFee(id, templateId, slot)`, `forCourseEnrollmentMonthlyInstallment(id, YearMonth)`, `forAdHocCharge(String idempotencyKey)`; índice único parcial `where charge_key_released_at is null` | V2-02c |
| S4 | `InvoicePaymentStatusStateMachine` lleva a `PAID` una factura emitida con total 0 (evento de emisión con total 0, D-150) y existe el evento "pago completo imputado" desde `PENDING`/`OVERDUE` | V2-02c, V2-02d |
| S5 | `StudentCurrentAccountService` con `lockStudentCurrentAccount(personId, Currency)` (crea la cuenta si no existe), `recordInvoiceIssuedDebit(Invoice)` y `recordPaymentReceivedCredit(Payment)`; un débito de monto 0 no se registra | V2-02c, V2-02d |
| S6 | El encabezado guarda el destinatario: persona (`Student`) obligatoria + inscripción a carrera o a curso **opcional** (la factura de admisión nace sin inscripción y se asigna después con `assignInvoiceToEnrollment`, reemplazo de `Invoice.attachToEnrollment`, `billing/entity/Invoice.java:140-160`) | V2-02c |
| S7 | Cada renglón guarda `price_revision_id`, `period`, `fee_type`, `template_id`, `enrollment_fee_slot`; el encabezado guarda `issuing_reason` (`InvoiceIssuingReason`) y `pricing_date` | V2-02c |
| S8 | `InvoiceNumber` y su secuencia; `InvoiceType` y `InvoiceDocumentType` como en la propuesta §3.2 | V2-02c |

- **Lo que esta fase completa de fases anteriores:** la mitad "lo existente se mueve" de D-173 (V2-00 dejó D-173 `parcial (V2-02)`); la actualización del ejemplo de `backend.md` para el método del caso de uso (N9, propuesta §15.1); y D-073/D-074 ("solo el mayor", sin consumo del descuento que no gana), que hoy están violadas porque `ChargeAdjustmentApplier` acumula beca, promoción, descuento de ingreso y descuento anual en la misma factura (`billing/issuing/ChargeAdjustmentApplier.java:35-50`).

**Queda sin resolver al terminar V2-02** (y quién lo retoma):

- Imputación como entidad nueva (`PaymentAllocation` de V2), saldo a favor en la cuenta, notas de crédito y cancelación por NC total, baja con NC por meses posteriores: **V2-03**. Hasta entonces el cobro usa el puente de V2-02d (F6).
- `Payment` con máquina de estados, pasarelas, comprobante con monto: **V2-04/V2-05**.
- Modo `REVIEW` con aprobación en lote (D-052): **V2-06** (configuración del modo) y **V2-11b** (aprobación). En V2-02 la emisión es `DIRECT` fija (pregunta 2).
- Descuentos como `DiscountDefinition`/`StudentDiscount` con `applicableInvoiceType` (D-129) y migración de becas (D-157): **V2-07**. V2-02c deja el `InvoiceDiscountCalculator` con estrategias sobre las fuentes actuales (beca, promoción, descuento de ingreso del cohorte).
- Pago anual a demanda (`ANNUAL_UPFRONT`, D-131/D-132): **V2-08**. Entre V2-02b y V2-08 el plan anual de carrera no se puede elegir (pregunta 3).
- Recargo por mora como nota de débito (D-060/D-061): **V2-09**. Entre V2-02d y V2-09 una factura vencida no genera recargo (F6, pregunta 1).
- Planificador como `PolicySet` y requisito de matrícula como reglas: **V2-10**.
- Renombres de §3.3 que reemplazan un concepto (no lo renombran): en la fase que construye el reemplazo (tabla de renombres, columna "Cuándo").

## Decisiones que implementa

| ID | Qué hace esta fase | Implementación al mergear |
|---|---|---|
| D-163 | Nombres del glosario §3.3 para lo existente (V2-02a) | `implementada` para lo renombrado acá; el resto, en su fase |
| D-173 | Paquetes de billing con el subdominio primero: lo existente se mueve (V2-02a) | `implementada` |
| D-041, D-042, D-043 | Ya reemplazadas por D-044 → D-131/D-132: se borra el código que las implementaba (rama UPFRONT, regularización) | sin cambio (siguen `reemplazada`); sus tests se borran |
| D-131 | Se revierte "N facturas juntas al elegir el plan" (V2-02b); la factura anual solo con cuotas llega en V2-08 | `parcial (V2-08)` |
| D-040 | Se mantiene "si no elige plan al reinscribirse, vuelve a mensual" sin la rama UPFRONT | `implementada` (regresión) |
| D-039 | El pago único de curso se sigue emitiendo al elegir el plan, ahora sobre el modelo nuevo (pregunta 3b) | `implementada` (regresión) |
| D-073, D-074, D-129 | Un descuento por renglón: el mayor entre los candidatos del mismo tipo de factura; el que no gana no consume cuotas (V2-02c) | `implementada` sobre las fuentes actuales; `DiscountDefinition` en V2-07 |
| D-075, D-076, D-171 | Renglones y descuentos positivos, descuento ≤ base, total ≥ 0 (V2-02c) | `implementada` |
| D-157 | La estrategia de beca solo ofrece candidatos a renglones `MONTHLY_INSTALLMENT` | `implementada` (la migración de becas de matrícula a descuento de matrícula es V2-07) |
| D-018, D-019 | Descuento de ingreso del cohorte como descuento sobre el renglón `ENROLLMENT_FEE` de ingreso; la matrícula de la solicitud de admisión no lo lleva | `implementada` (regresión) |
| D-150 | Beca 100 % → factura $0 con renglón y descuento, `PAID` automática (hoy violada: `billing/entity/Invoice.java:249-252` pasa a `WAIVED`) | `implementada` |
| D-009, D-021 | Unicidad por `charge_key` del renglón (generaliza `uk_invoice_billable_period` y `uk_invoice_enrollment_fee_slot`); matrícula de ingreso con período = mes de inicio de cursada por cualquier camino | `implementada` (regresión con la red nueva) |
| D-017, D-035, D-036 | Precio vigente a la fecha de emisión, `price_revision_id` por renglón; lo emitido no se recalcula | `implementada` (regresión) |
| D-054, D-161 | `InvoiceIssuingRequest.pricingDate` explícito (hoy siempre "hoy"); las corridas lo fijan en V2-11b | `parcial (V2-11b)` |
| D-057 | Vencimiento ≥ emisión (`DueDateNotBeforeIssueDatePolicy`) | `implementada` (regresión) |
| D-033, D-034, D-049, D-050 | Matrícula y cuota en el mismo mes como dos facturas; tope de cuotas; alta tardía en la misma operación; un único planificador con motivo | `implementada` (regresión) |
| D-001, D-002, D-006, D-010, D-022, D-024, D-025, D-026, D-031, D-032, D-037, D-038, D-066 | Reglas de año lectivo, matrícula y emisión de 18.10/18.11 que el planificador ya cumple: no cambian, se verifican de nuevo sobre el modelo nuevo | sin cambio (`implementada`) |
| D-097 | Moneda de la oferta en el encabezado, una cuenta corriente por persona y moneda | `implementada` (regresión) |
| D-136 | Puente de cobro de V2-02d: solo se registra un pago por el saldo completo de la factura | `parcial (V2-03/V2-04)` |
| D-165, D-166 | Desaparecen `WAIVED`, la condonación de `StudentDebtResolutionService` y del cierre de suspendidos (el enum nuevo no la tiene); la matrícula cumplida es `PAID` o habilitación vigente | `parcial (V2-03)` (las notas de crédito del director llegan en V2-03) |
| D-142 | El cierre de suspendidos deja de condonar (consecuencia de D-165) | `parcial (V2-03)` |
| D-052 | Modo `REVIEW` por defecto | **no se implementa acá**: `DIRECT` fijo hasta V2-06/V2-11b (pregunta 2) |
| D-047 | Ventana 1 a 5 del job | sin cambio: la reemplaza V2-11b (D-160) |

## Flujos (spec funcional)

### F1. Renombres sin cambio de comportamiento (V2-02a)

Nada cambia para el usuario salvo lo que se ve en la API: endpoints, valores de enum y códigos de error renombrados (tabla "Renombres", filas con impacto en la API). El front se actualiza en el mismo PR (pregunta 4).

- Dado cualquier test existente, cuando corre después de los renombres (con los nombres nuevos), entonces pasa sin cambiar sus datos ni sus expectativas.
- Dado `GET /late-payment-settings/current` (antes `/collections-policy/current`), entonces devuelve lo mismo que antes.
- Dado un plan de pago anual, entonces la API devuelve `cadence = "ANNUAL_UPFRONT"` (antes `"UPFRONT"`); dado una cuota, `feeType = "MONTHLY_INSTALLMENT"` (antes `"RECURRING_FEE"`).

### F2. El plan anual de carrera ya no emite por job (V2-02b, D-131, P13)

Hoy, al elegir `UPFRONT` se emiten juntas todas las cuotas del alcance más la matrícula (`billing/planning/MonthlyChargePlanner.java:142-145, 182-211`), el job las completa por la segunda pasada sobre inscripciones sin plan mensual (`billing/service/MonthlyInstallmentIssuanceJob.java:94-97`) y la dirección puede regularizar a mano (`POST /billing/upfront-regularization`, `billing/controller/UpfrontRegularizationController.java:19-23`; `billing/service/UpfrontRegularizationService.java:52-66`). Todo eso se borra.

- Dado un alumno de carrera que intenta elegir el plan anual, cuando lo pide, entonces se rechaza con 409 `ANNUAL_UPFRONT_NOT_AVAILABLE` hasta V2-08 (`AnnualUpfrontAvailableForProgramPolicy`, pregunta 3a) y no se emite nada.
- Dado un alumno que eligió el plan anual antes de V2-02 (solo base demo, P20), cuando corre el job del mes, entonces el planificador decide `PLAN_NOT_MONTHLY` y no emite nada.
- Dado un alumno que no elige plan al reinscribirse (D-040), cuando corre el job del primer mes del año nuevo, entonces recibe la matrícula y la cuota mensual.
- Dado un curso con pago único (D-039), cuando el alumno lo elige, entonces se emiten en el acto las cuotas del alcance dentro del dictado, como hoy (pregunta 3b).
- Dado `POST /billing/upfront-regularization`, entonces 404 (el endpoint ya no existe).

### F3. Emisión de una cuota con renglón y descuento ganador (V2-02c, D-073, D-129, D-157)

Cuota de marzo de 80.000,00 de la carrera #12, beca del 50 % por 3 cuotas (0 de 3 consumidas) y promoción del 30 % de la selección de plan sobre cuotas (2 cuotas).

1. El disparador arma un `InvoiceIssuingRequest` (`MONTHLY_INSTALLMENT`, período 2027-03, `pricingDate` 1-mar-2027, motivo `MONTHLY_RUN`).
2. `InvoiceIssuingService` corre la operación `ISSUE_INVOICE` en el pipeline: validación (`PolicySet` `INVOICE_ISSUING`), pre-procesamiento (enriquecimiento: precio vigente, candidatos de descuento y ganador), procesamiento (borrador, renglón, descuento, emisión, débito en la cuenta, consumo de la cuota de la beca) y post (`InvoiceIssuedEvent` en el Outbox).
3. Resultado: factura `MONTHLY_INSTALLMENT` con un renglón `PE:12:MONTHLY_INSTALLMENT:2027-03` de 80.000,00 y un descuento "Beca 50 %" base 80.000,00, monto 40.000,00, cuota 1 de 3. Total 40.000,00, `ISSUED`, `PENDING`, vence a 10 días. La promoción sigue en 0 de 2. Un débito de 40.000,00 en la cuenta ARS del alumno.

Criterios:
- Dado beca 50 % y promoción 30 % sobre la misma cuota, entonces se aplica solo la beca (D-073) y la promoción no consume (D-074).
- Dado beca 100 % y promoción 30 %, entonces renglón 80.000,00, descuento 80.000,00, total 0,00, `PAID` sin imputaciones, sin movimiento en la cuenta y con fila de historial de la emisión (D-150).
- Dado una beca y una matrícula (`ENROLLMENT_FEE`), entonces la matrícula sale sin descuento de beca (D-157).
- Dado un ingresante de agosto con descuento de ingreso del 50 % y matrícula de 50.000,00, entonces renglón 50.000,00 y descuento "Ingreso" 25.000,00 (D-018); dado la matrícula de la solicitud de admisión, entonces sin descuento (D-019).
- Dado dos promociones sobre cuotas de 30 % y 20 %, entonces gana la de 30 %; dado un empate de montos, gana la de menor id (orden determinístico, documentado en la Policy).
- Dado un precio con vigencia desde el 3-mar y una emisión con `pricingDate` 1-mar, entonces el renglón lleva el precio anterior y su `price_revision_id` (D-035, D-161).
- Dado un vencimiento anterior a la fecha de emisión, entonces `InvoiceIssuingRejected` con `DUE_DATE_BEFORE_ISSUE_DATE` y nada persistido (D-057).

### F4. Matrícula y cuota en el mismo mes, carrera y curso (V2-02c, D-033, P1)

Propuesta §8.8: en marzo, la matrícula de reinscripción (`PE:12:ENROLLMENT_FEE:T45:S1`), la cuota de carrera (`PE:12:MONTHLY_INSTALLMENT:2027-03`) y la cuota del curso (`CE:7:MONTHLY_INSTALLMENT:2027-03`) son **tres facturas** de la misma cuenta corriente, cada una un débito.

- Dado ese mes, cuando corre el job, entonces hay 3 facturas, 3 débitos, y el saldo de la cuenta es −(suma de los tres totales) (I-01, I-02).
- Dado la misma cuota pedida dos veces (job y selección de plan, D-021), entonces una sola factura; el segundo intento devuelve `InvoiceAlreadyIssued` con el id existente.
- Dado dos hilos que emiten la misma cuota a la vez, entonces una sola fila y el perdedor recibe `InvoiceAlreadyIssued` (nunca 500), también con `ChargeKeyNotAlreadyUsedPolicy` desactivada (el índice único es la última barrera).

### F5. Corte: los disparadores emiten por el camino nuevo (V2-02d)

Los ocho disparadores actuales pasan a `InvoiceIssuingService`/`PlannedInvoiceIssuingService` sin cambiar cuándo emiten:

| Disparador | Hoy | Motivo nuevo (`InvoiceIssuingReason`) |
|---|---|---|
| Job mensual (días 1-5) | `MonthlyInstallmentRowProcessor.java:53-60` | `MONTHLY_RUN` |
| Reactivación / catch-up | `MonthlyInstallmentRowProcessor.java:63-70` | `REACTIVATION` |
| Configuración del año con ventana abierta | `MonthlyInstallmentRowProcessor.java:73-79` | `YEAR_CONFIGURATION_CHANGE` |
| Curso, job mensual | `MonthlyInstallmentRowProcessor.java:82-86` | `COURSE_MONTHLY_RUN` |
| Selección del primer plan | `InvoiceGenerationService.java:27-31` | `PAYMENT_PLAN_SELECTION` |
| Matrícula a demanda (gate) | `EnrollmentFeeRequirementService.java:160-171` | `ENROLLMENT_FEE_ON_DEMAND` |
| Cargo suelto (carrera / curso) | `CreateAdHocInvoiceFor{Program,Course}EnrollmentService.java:50` | `AD_HOC_CHARGE` |
| Solicitud de admisión (carrera / curso) | `RequestProgramEnrollmentApplicationService.java:72-76`; `CourseEnrollmentApplicationService.java:74` | `PROGRAM_ADMISSION` / `COURSE_ADMISSION` |

`IssueReason.UPFRONT` y `LEGACY` desaparecen; `CATCH_UP` no tiene uso en `main` y se elimina (verificar con `git grep -n "CATCH_UP" -- backend/src/main` al implementar).

- Dado cada disparador, cuando se ejecuta en el escenario de su test actual, entonces emite las mismas facturas (tipo, período, monto, vencimiento, motivo) que antes, ahora con renglones.
- Dado un cargo suelto con la misma `Idempotency-Key` dos veces (doble clic), entonces una sola factura (`ADHOC:<key>`, propuesta §4.3).

### F6. Puente de cobro hasta V2-03/V2-04/V2-09 (V2-02d)

Los consumidores de cobro dejan de ver `billing/entity/Invoice` y operan sobre el agregado nuevo con la semántica **ya decidida** para v2, sin construir todavía las piezas de las fases siguientes. Es el único modo de borrar el modelo viejo con la CI verde. Cada fila se reemplaza en la fase indicada; ninguna agrega una regla que contradiga el registro.

| Consumidor (hoy) | En V2-02d | Lo reemplaza |
|---|---|---|
| `RegisterPaymentService`, `ApprovePaymentReceiptService`, `ProcessMpWebhookService`, `CreateMpPreferenceService`, `PaymentReceiptPersister` | solo por el saldo completo de cada factura (D-136, `FullOutstandingAmountPaymentPolicy` → 409 `PARTIAL_PAYMENT_NOT_ALLOWED`); la factura pasa a `PAID` por la máquina; crédito en la cuenta (S5); la fila de `payment_allocation` actual se conserva apuntando a la factura nueva | V2-03 (imputación), V2-04, V2-05 |
| `InvoiceOverdueSweepService` / `InvoiceOverdueRowProcessor` | `markInvoiceAsOverdue(businessDate)` **sin recargo** (el recargo como ajuste viola D-060; la nota de débito llega en V2-09) | V2-09, V2-11a |
| `EnrollmentBillingComplianceRowProcessor` | lee facturas `OVERDUE` del modelo nuevo; misma lógica | V2-09 |
| `SuspendedEnrollmentClosureService` (`:89`, `WAIVE_DEBT`) | da de baja sin condonar: la deuda queda viva (D-142, D-165) | V2-03 |
| `StudentDebtResolutionService.waiveDebt*`, `ReenrollmentController` con `WAIVE` | se eliminan (D-165); la reinscripción solo admite saldar | V2-03 (política de reinscripción) |
| `ApplyInvoiceAdjustmentService` (`POST` de ajustes manuales) | se elimina: un ajuste sobre lo emitido viola D-036/D-075; la corrección es NC (V2-03) o ND (V2-09) | V2-03, V2-09 |
| `CreditNoteService`, `EnrollmentWithdrawalCreditService` | la NC actual referencia la factura nueva; la baja **deja de cancelar** facturas `PENDING` (no existe cancelación directa, G1) | V2-03 |
| `GrantScholarshipFor*Service`, `FindLostPromotionBenefitsService` | leen renglones y descuentos en vez de ajustes | V2-07 |
| `GetFinancialDashboardService`, `ListDebtorsService`, `InvoiceQueryService`, `InvoiceDetailLoader`, `EnrollmentFeeRequirementService.describe` | consultas sobre las tablas nuevas; estado de matrícula sin `PARTIAL` ni `WAIVED` (D-136, D-166) | V2-10 (requisito), V2-15 (pantallas) |
| `SubjectSectionEnrollmentService`, `ProgramEnrollment` (relación con facturas), graduación y certificados | leen el estado de cobro nuevo | — |

Criterios:
- Dado una cuota de 80.000,00 `PENDING`, cuando se registra un pago de 80.000,00, entonces `PAID`, una fila de historial y un crédito de 80.000,00 en la cuenta (saldo 0, I-01).
- Dado la misma cuota, cuando se registra un pago de 50.000,00, entonces 409 `PARTIAL_PAYMENT_NOT_ALLOWED` y nada cambia (D-136).
- Dado una cuota vencida, cuando corre el barrido de vencidas, entonces `OVERDUE` y **ningún** cambio de total ni documento nuevo.
- Dado un alumno suspendido al cierre del ciclo, cuando corre el cierre, entonces queda dado de baja y sus facturas siguen `OVERDUE` (D-142).
- Dado `POST /invoices/{id}/adjustments` o el `WAIVE` de reinscripción, entonces 404/400 según corresponda (endpoint o valor eliminado).

### F7. Lecturas y DTO (V2-02d)

`InvoiceResponse`, `AdminInvoiceResponse` y `MeInvoiceResponse` (`billing/dto/InvoiceResponse.java`, `AdminInvoiceResponse.java`, `MeInvoiceResponse.java`) cambian de forma: la factura se muestra con renglones y descuentos, dos estados y montos persistidos. El front se adapta en el mismo PR, con los valores traducidos al castellano (`feedback_sin_comentarios_y_traducir_estados`).

- Dado una factura con beca, cuando el alumno la consulta en `GET /me/invoices`, entonces ve el renglón, el descuento "Beca 50 % (cuota 1 de 3)", el total y el saldo pendiente; ya no ve "ajustes".
- Dado el detalle de administración, entonces muestra `documentStatus` y `paymentStatus` traducidos ("Emitida", "Pendiente", "Vencida", "Pagada", "Anulada").

## Patrón de diseño usado

- **Factory** (`InvoiceFactory`, de V2-01, reutilizado tal cual): la factura nace válida en un único lugar; el emisor no construye renglones a mano. ArchUnit regla 9 (`invoicesAreCreatedOnlyByInvoiceFactory`) reemplaza `invoicesAreIssuedOnlyByChargeIssuer` (`backend/src/test/java/com/red_escuela/backend/architecture/ArchitectureRules.java:89`).
- **Pipeline / Template Method + Chain of Responsibility** (`BillingOperationPipeline`, de V2-00c, reutilizado): `ISSUE_INVOICE` es la primera operación de la factura (Arquitectura §4.3). Validación = `PolicySet` `INVOICE_ISSUING`; pre = handlers de enriquecimiento (`InvoicePriceEnrichmentHandler`, `InvoiceDiscountEnrichmentHandler`); procesamiento = `InvoiceIssuingOperation.processOperation`; post = `InvoiceIssuedEvent` por Outbox. Se elige sobre seguir con `ChargeIssuer.doIssue` (`billing/issuing/ChargeIssuer.java:80-103`) porque ahí validación, enriquecimiento, persistencia y métricas están mezclados en un método y el `if` de `ALREADY_ISSUED` (`:86`) decide negocio en un servicio.
- **Specification / Policy + Composite** (`PolicySet`, reutilizado de 18.13a/V2-00): las cinco Policies del momento se conservan renombradas (`InvoicePolicySetsConfiguration`); se agregan `ChargeKeyNotAlreadyUsedPolicy` (reemplaza `NotAlreadyIssuedPolicy`) y, en V2-02b, `AnnualUpfrontAvailableForProgramPolicy`.
- **Strategy** (`InvoiceDiscountCalculator` con `InvoiceDiscountCandidateStrategy` por fuente: `ScholarshipDiscountCandidateStrategy`, `PromotionDiscountCandidateStrategy`, `CohortEntryDiscountCandidateStrategy`): cada fuente propone candidatos con su monto; la elección del ganador es una regla aparte (`BestDiscountPerInvoiceTypePolicy`, D-073/D-129) sobre los resultados. Reemplaza `ChargeAdjustmentApplier`, que aplica todo acumulado y con `if` por fuente (`billing/issuing/ChargeAdjustmentApplier.java:35-83`). Alternativa descartada: un `switch` por tipo. Cómo escala: V2-07 reemplaza las tres estrategias por una por `DiscountType` sobre `StudentDiscount`, sin tocar el calculador ni la regla del ganador.
- **Branch by Abstraction** para el corte: V2-02b mete una costura en los tests (`BillingTestFixtures`, `InvoiceAssertions`) y V2-02c construye el camino nuevo sin cablear; V2-02d cambia la implementación detrás de la costura en un solo PR. Se elige sobre "big bang" porque 50 clases de test cambian de forma mecánica en V2-02b, revisables por separado, y el PR del corte queda acotado a lógica.
- **Test Data Builder / Object Mother** (`BillingTestFixtures`): los tests piden "una cuota emitida de 80.000 vencida el 10-mar" en vez de armar entidades con setters; la factura de test nace por `InvoiceFactory` + operación, nunca por `new Invoice()` (hoy 29 construcciones en 22 tests, más `karate/KarateFixtures.java:213-230`).
- **Value Objects** reutilizados (`Money`, `NonNegativeMoney`, `Percentage`, `ChargeKey`, `InvoiceNumber`).
- Detalle y alternativas de cada patrón: [[Arquitectura y patrones - Motor de facturación v2]] §3.

## Diseño técnico

### Renombres (§3.3 de la propuesta) y cuándo se aplica cada uno

Convenciones: **[UC]** caso de uso `VerbNounUseCase`/`Service`; **[SVC]** colaborador `XxxService`; **[ENUM]** `XxxStatus`/`XxxType`; **[REQ]** `XxxRequest`/`XxxResponse`; **[PAT]** sufijo de patrón; **[GLO]** término del glosario; **[ACT]** método acción + objeto; **[PKG]** subdominio primero (D-173). Cuándo: **a** = V2-02a renombre puro; **c** = nace con el nombre nuevo en V2-02c y el viejo se borra en V2-02d; **D(fase)** = no es un renombre sino un reemplazo, se hace en la fase que construye el reemplazo (renombrarlo antes es tocar dos veces lo mismo).

| Hoy (`develop`) | Nuevo | Convención | Cuándo |
|---|---|---|---|
| `Policy.name()` / `evaluate(C)` (`shared/domain/policy/Policy.java:3-7`) | `ruleName()` / `evaluateRule(C context)` | [ACT] | a |
| `PolicySet.evaluateUntilFirstDenial` / `evaluateAll` (`PolicySet.java:17-31`) | `evaluateRulesUntilFirstViolation` / `evaluateAllRules` | [ACT] | a |
| `PolicyEvaluation` | `PolicyEvaluationResult` | [GLO] | a |
| `billing/issuing/*` | `billing/invoice/{service,policy,domain}` | [PKG] | a |
| `billing/planning/*` | `billing/planning/{domain,service}` | [PKG] | a |
| `ChargeIssuer` | `InvoiceIssuingService` | [SVC] [GLO] | a (V2-02c lo reescribe por dentro) |
| `issueInOwnTransaction` / `issueInCurrentTransaction` | `issueInvoiceInNewTransaction` / `issueInvoiceInCallerTransaction` | [ACT] | a |
| `ChargeRequest` | `InvoiceIssuingRequest` | [REQ] [GLO] | a |
| `ChargeRequests` | `InvoiceIssuingRequestFactory` (`createProgramAdmissionRequest`, `createCourseAdmissionRequest`) | [PAT] [ACT] | a |
| `ChargeTarget` (`ProgramStudent`, `CourseStudent`, `ProgramApplicant`, `CourseApplicant`) | `InvoiceRecipient` (`ProgramEnrollmentRecipient`, `CourseEnrollmentRecipient`, `ProgramApplicantRecipient`, `CourseApplicantRecipient`) | [GLO] | a |
| `IssueResult` (`Issued`, `AlreadyIssued`, `Rejected`) | `InvoiceIssuingResult` (`InvoiceIssued`, `InvoiceAlreadyIssued`, `InvoiceIssuingRejected`) | [GLO] [ACT] | a |
| `IssueReason` | `InvoiceIssuingReason` (valores de F5) | [ENUM] [GLO] | a (nombres); valores nuevos en a |
| `IssuanceContext` / `IssuanceContextLoader` | `InvoiceIssuingContext` / `InvoiceIssuingContextLoader` | [GLO] | a |
| `BillingPolicyConfiguration` | `InvoicePolicySetsConfiguration` | `<Subdominio>PolicySetsConfiguration` (Arquitectura §1, precedente `ConfigurationPolicySetsConfiguration` de V2-00). **Difiere de §3.3** (`InvoiceIssuingPolicyConfiguration`): gana Arquitectura, que es posterior y la usa V2-00 | a |
| `NotAlreadyIssuedPolicy` | `ChargeKeyNotAlreadyUsedPolicy` | [GLO]; propuesta §9.4 | c |
| `ChargeAdjustmentApplier` | se elimina → `InvoiceDiscountCalculator` | [PAT] Calculator | c |
| `EntryFeeDiscountPolicy`, `ScholarshipAppliesPolicy`, `PromotionBenefitCapPolicy` | `CohortEntryDiscountAppliesPolicy`, `ScholarshipDiscountAppliesPolicy`, `PromotionDiscountInstallmentCapPolicy` | [GLO] dominio explícito | c |
| `UpfrontDiscountPolicy` | se elimina (el descuento anual vuelve en V2-08 como `StudentDiscount`) | — | b |
| `ChargePlanner` | `MonthlyInvoicePlanner<F>` | [GLO] [PAT] | a |
| `MonthlyChargePlanner` / `CourseChargePlanner` | `ProgramMonthlyInvoicePlanner` / `CourseMonthlyInvoicePlanner` | [GLO] | a |
| `plan(...)` | `planInvoicesForMonth(...)` | [ACT] | a |
| `PlannedCharge` / `ChargePlan` / `PlanDecision` | `PlannedInvoice` / `MonthlyInvoicePlan` / `InvoicePlanningDecision` | [GLO] | a |
| `ChargePlanningFacts` / `CourseChargeFacts` | `ProgramInvoicePlanningFacts` / `CourseInvoicePlanningFacts` | [GLO] (no está en §3.3) | a |
| `ChargeKind` | se elimina → `FeeType` (duplicaba dos valores) | [GLO] | a |
| `ChargeScope` (`ALL`, `RECURRING_ONLY`, `ENROLLMENT_FEE_ONLY`) | `InvoicePlanningScope` (`ALL`, `MONTHLY_INSTALLMENT_ONLY`, `ENROLLMENT_FEE_ONLY`) | [ENUM] [GLO] (no está en §3.3) | a |
| `ChargePlanExecutor` (`execute`, `issue`, `executeForCourse`) | `PlannedInvoiceIssuingService` (`issuePlannedProgramInvoices`, `issuePlannedProgramInvoice`, `issuePlannedCourseInvoices`) | [SVC] [GLO] [ACT] | a |
| `ChargePlanningContextLoader` / `CourseChargeContextLoader` | `InvoicePlanningContextLoader` / `CourseInvoicePlanningContextLoader` | [GLO] | a |
| `InvoiceGenerationService.generateChargesForProgram` | `PaymentPlanSelectionInvoiceIssuingService.issueInvoicesForNewPaymentPlan` | [SVC] [ACT] (no está en §3.3) | a |
| `FeeType.RECURRING_FEE` | `MONTHLY_INSTALLMENT` | [GLO] | a |
| `FeeType.EXAM_RIGHT` / `DEGREE_ISSUANCE` | `EXAM_FEE` / `DEGREE_ISSUANCE_FEE` | [GLO]: mismo identificador que `InvoiceType` (§3.2), que "coincide con el tipo de cargo de sus renglones" (§4.3). No está en §3.3 | a |
| `FeeType.SUBSCRIPTION_FEE` | se elimina | sin uso fuera de `FeeType.java:4`, `IssuanceContextLoader.java:21` y `ReasonFeeTypePolicy.java:13` | a |
| `PaymentPlanCadence.UPFRONT` | `ANNUAL_UPFRONT` | [GLO] | a |
| `EnrollmentBillingStanding` (+ `BillingStandingResponse`, columna `billing_standing`) | `EnrollmentPaymentStatus` (+ `EnrollmentPaymentStatusResponse`, `payment_status`) | [ENUM] [GLO]: "standing" es jerga. La máquina llega en V2-09 | a |
| `CollectionsPolicy` (+ tabla, `/collections-policy`, `CreateCollectionsPolicyService`, `INVALID_COLLECTIONS_POLICY`…) | `LatePaymentSettings` (+ `late_payment_settings`, `/late-payment-settings`, `CreateLatePaymentSettingsService`) | [GLO]; `Policy` reservado a reglas (V2-00 lo dejó para esta fase) | a |
| `PaymentReceipt` (entidad, repositorio, DTO, `/payment-receipts`) | `BankTransferReceipt` (`/bank-transfer-receipts`) | [GLO] N10 | a (los casos de uso `ApproveBankTransferPaymentService` llegan en V2-04) |
| `Invoice.issue`, `registerPayment`, `markOverdue`, `applyAdjustment`, `cancel`; `InvoiceStatus`; `InvoiceAdjustment`, `InvoiceAdjustmentType` | métodos del agregado de V2-01; `InvoicePaymentStatus` + `InvoiceDocumentStatus` | [ACT] [ENUM] | c/d (se borran en d) |
| `MonthlyInstallmentIssuanceJob`, `MonthlyInstallmentRowProcessor`, `BatchExecutionLog` de billing | `MonthlyInvoiceIssuanceJob`, `MonthlyInvoiceRunItemProcessor`, `MonthlyInvoiceRun` | [GLO] | D(V2-11b) |
| Barridos (`InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`, `SuspendedEnrollmentClosureService`) | pasos de `NightlyBillingJob` | [PAT] | D(V2-11a) |
| `ApprovePaymentReceiptService`, `RegisterPaymentService`, `ProcessMpWebhookService`, `MpWebhookController`, `SdkMercadoPagoPaymentFetcher`, `CreateMpPreferenceService` | §3.3 | [UC] [PAT] | D(V2-04/V2-05) |
| `CreditNoteService.consumeForInvoice`, `CreditApplication`, `EnrollmentWithdrawalCreditService`, `StudentDebtResolutionService.verifyNoDebt` | §3.3 | [SVC] [UC] [PAT] | D(V2-03) |
| `Scholarship`, `Promotion`, `PromotionBenefit`, `upfrontDiscount`, `entryFeeDiscount`, `GrantScholarshipFor*Service` | `DiscountDefinition` + `StudentDiscount`, `GrantScholarshipTo*EnrollmentService` | [GLO] [UC] | D(V2-07) |
| `EnrollmentFeeRequirementService` | reglas del requisito de matrícula | [PAT] | D(V2-10) |

`docs/context/backend.md`: el ejemplo del método del caso de uso pasa de `login`/`withdraw`/`create` a "igual que la interfaz sin el sufijo" (`ApproveBankTransferPaymentUseCase.approveBankTransferPayment(command)`, N9). Los casos de uso existentes no se renombran (N9).

### Pedido y resultado de emisión (V2-02c)

```java
public record InvoiceIssuingRequest(InvoiceRecipient recipient, InvoiceType invoiceType, FeeType feeType, YearMonth period,
        LocalDate dueDate, LocalDate pricingDate, InvoiceIssuingReason issuingReason, PaymentPlanSelection paymentPlanSelection,
        Long templateId, Integer enrollmentFeeSlot, boolean entryEnrollmentFee, NonNegativeMoney explicitAmount,
        String description, Subject subject, ExamBoardRegistration examBoardRegistration, String idempotencyKey) {
}

public sealed interface InvoiceIssuingResult {
    record InvoiceIssued(Invoice invoice) implements InvoiceIssuingResult {}
    record InvoiceAlreadyIssued(Long invoiceId) implements InvoiceIssuingResult {}
    record InvoiceIssuingRejected(PolicyEvaluationResult evaluationResult) implements InvoiceIssuingResult {}
}

public record PlannedInvoice(FeeType feeType, YearMonth period, LocalDate dueDate, LocalDate pricingDate,
        Long templateId, Integer enrollmentFeeSlot, String lineDescription, boolean entryEnrollmentFee) {
}
```

`PlannedInvoice` pierde `upfront` (V2-02b). `pricingDate` reemplaza `priceDate` (`billing/planning/PlannedCharge.java:6`) y viaja hasta el renglón (D-161).

### Servicios (V2-02c)

```java
@Service
public class InvoiceIssuingService {
    public InvoiceIssuingResult issueInvoiceInNewTransaction(InvoiceIssuingRequest request) { }
    @Transactional(propagation = Propagation.MANDATORY)
    public InvoiceIssuingResult issueInvoiceInCallerTransaction(InvoiceIssuingRequest request) { }
}

@Component
public class InvoiceIssuingOperation implements BillingOperation<InvoiceIssuingContext, InvoiceIssuingResult> {
    public InvoiceIssuingResult processOperation(InvoiceIssuingContext context) { }
}

@Component
public class InvoiceDiscountCalculator {
    public Optional<InvoiceDiscountCandidate> selectBestDiscountForInvoiceLine(InvoiceLine draftLine, InvoiceType invoiceType,
            List<InvoiceDiscountCandidate> candidates) { }
}

public interface InvoiceDiscountCandidateStrategy {
    List<InvoiceDiscountCandidate> findDiscountCandidatesForInvoiceLine(InvoiceIssuingContext context, InvoiceLine draftLine);
}

public record InvoiceDiscountCandidate(InvoiceDiscountSource source, Long sourceId, String discountName, InvoiceType applicableInvoiceType,
        NonNegativeMoney baseAmount, NonNegativeMoney discountAmount, Integer installmentNumber, Integer installmentsTotal) {
}
```

Orden de `processOperation` (sin `if` de negocio, regla 8 de ArchUnit):
1. Lock de la inscripción (`findByIdForUpdate`, como hoy `ChargeIssuer.java:113-121`) y de la cuenta corriente (S5).
2. `InvoiceFactory.create<Tipo>Invoice(...)` → `DRAFT` con un renglón (`charge_key` de S3, precio del enriquecimiento, `price_revision_id`).
3. Si hay ganador: `addDiscountToDraftLine` y consumo de la cuota del descuento ganador (`Scholarship.consumeOne`, `billing/issuing/ChargeAdjustmentApplier.java:63`, o redención de promoción). Los perdedores no se tocan (D-074).
4. `issueInvoice(number, issueDate, dueDate)` (modo `DIRECT` fijo, pregunta 2); la máquina lleva a `PAID` si el total es 0 (S4).
5. `recordInvoiceIssuedDebit` (S5); `InvoiceIssuedEvent` al Outbox (el pipeline).
6. Métricas `billing_invoice_issued_total{reason, invoiceType}` y `billing_invoice_rejected_total{reason, code}` (renombre de `billing_charge_*`, `ChargeIssuer.java:91, 101`).

Duplicado: `ChargeKeyNotAlreadyUsedPolicy` en validación → `InvoiceAlreadyIssued(existingInvoiceId)`; el `DataIntegrityViolationException` con SQLState 23505 sobre el índice de `charge_key` (`ChargeIssuer.java:128-138`) también → `InvoiceAlreadyIssued` en `NewTransaction` y `DuplicateInvoiceChargeException` (409) en `CallerTransaction`, como hoy.

`InvoicePolicySetsConfiguration` declara `INVOICE_ISSUING` en orden: `InvoiceIssuingReasonMatchesFeeTypePolicy` (renombre de `ReasonFeeTypePolicy`), `DueDateNotBeforeIssueDatePolicy`, `EnrollmentFeeSlotRequiredPolicy`, `OfferingCurrencyPolicy`, `ChargeKeyNotAlreadyUsedPolicy`; y el conjunto de selección del descuento: `DiscountMatchesInvoiceTypePolicy` (filtra candidatos de otro tipo, D-129), `ScholarshipDiscountAppliesPolicy` (solo `MONTHLY_INSTALLMENT`, D-157), `PromotionDiscountInstallmentCapPolicy`, `CohortEntryDiscountAppliesPolicy`, y la regla de ganador `BestDiscountPerInvoiceTypePolicy` (mayor `discountAmount`; empate → menor `sourceId`).

### Planificadores (V2-02b y V2-02c)

- V2-02b borra `planUpfront` (`MonthlyChargePlanner.java:182-211`) y la rama `cadenceAtMonth() == UPFRONT` (`:142-145`): con cadencia `ANNUAL_UPFRONT` la decisión es `PLAN_NOT_MONTHLY` (rama existente `:150-153`). Borra `UpfrontRegularizationService`, `UpfrontRegularizationController`, `PaymentPlanSelectionRepository.findUpfrontProgramSelectionsWithoutInstallments` (`:97`) y la pasada `ProgramEnrollmentWithoutMonthlyPlan` del job (`MonthlyInstallmentIssuanceJob.java:94-97`), que solo existía para completar UPFRONT. **Se conserva** la vuelta a mensual al vencer el alcance (`ChargePlanningContextLoader.java:77-82`, D-040); V2-10 la pasa a una Policy.
- `CourseMonthlyInvoicePlanner` conserva el pago único de curso (`CourseChargePlanner.java:31-38`, D-039) salvo que Gabriel decida otra cosa (pregunta 3b).
- `SelectPaymentPlanForProgramService.java:81-84` (alcance UPFRONT) queda detrás de `AnnualUpfrontAvailableForProgramPolicy` (pregunta 3a).
- V2-02c: los planificadores devuelven `PlannedInvoice`; `PlannedInvoiceIssuingService` traduce cada uno a `InvoiceIssuingRequest`. Lo que cobran y cuándo no cambia (lo verifica la regresión de F5).

### DTO y endpoints (V2-02d)

```java
public record InvoiceResponse(Long id, String invoiceNumber, String invoiceType, String documentType, String documentStatus,
        String paymentStatus, LocalDate issueDate, LocalDate dueDate, String currency, Money linesTotalAmount,
        Money discountsTotalAmount, Money totalAmount, Money paidAmount, Money creditedAmount, Money outstandingAmount,
        List<InvoiceLineResponse> lines, String issuingReason, Long studentId, String studentDni, ProductRef productRef,
        String description, Long subjectId, Long examBoardRegistrationId, LocalDateTime paymentDate, String paymentMethod) {
}

public record InvoiceLineResponse(int lineNumber, String feeType, String period, String description, Money amount,
        InvoiceLineDiscountResponse discount) {
}

public record InvoiceLineDiscountResponse(String discountName, String discountSource, Money baseAmount, Money discountAmount,
        Integer installmentNumber, Integer installmentsTotal) {
}
```

Se van: `feeType` del encabezado (→ `invoiceType`), `baseAmount`, `amountDue` (→ `totalAmount`), `remainingBalance` (→ `outstandingAmount`), `status` (→ `paymentStatus` + `documentStatus`), `adjustments`, `cancelledBy*`. `AdminInvoiceResponse` y `MeInvoiceResponse` extienden igual. Endpoints eliminados: `POST /invoices/{id}/adjustments`, `POST /billing/upfront-regularization` (V2-02b), la variante `WAIVE` de reinscripción. Front: 17 archivos de `frontend/src` mencionan facturas y 12 usan `WAIVED`/`RECURRING_FEE`/`UPFRONT`/`baseAmount`/`amountDue`/`feeType` (`git grep` sobre `origin/develop`); se actualizan tipos, etiquetas en castellano y vistas, sin rediseño (las pantallas nuevas son V2-14/V2-15).

### Repositorios y excepciones

- `InvoiceRepository` (nuevo, en `billing/invoice/repository`, de V2-01) gana las consultas que hoy usan los planificadores y lecturas: `findLinesByProgramEnrollmentIdOrderByPeriod`, `findIssuedInvoiceIdByChargeKey`, `countDiscountedLinesByPaymentPlanSelectionAndPromotionBenefit` (reemplaza `countByPaymentPlanSelectionAndFeeTypeAndPromotionBenefit`, `ChargeAdjustmentApplier.java:76`).
- Excepciones nuevas: `AnnualUpfrontNotAvailableException` (409, `ANNUAL_UPFRONT_NOT_AVAILABLE`, V2-02b), `PartialPaymentNotAllowedException` (409, V2-02d), `DuplicateInvoiceChargeException` (409, renombre de `DuplicateChargeException`), `InvoiceIssuingRejectedException` (renombre de `ChargeRejectedException`). Todas lanzadas por `PolicyEvaluationResult.throwIfViolated` o por la guarda de la máquina (regla 1 de ArchUnit).
- Regla ArchUnit `V2_BILLING_PACKAGES` se amplía con `billing.invoice..` (emisión) y `billing.planning..`.

## Migración

Número al abrir cada PR (siguiente libre en `develop`, `master` y PR abiertos; V88–V90 son de V2-00, V2-01 toma los suyos).

V2-02a (renombres; el modelo viejo sigue vivo):

```sql
alter table collections_policy rename to late_payment_settings;
alter table program_enrollment rename column billing_standing to payment_status;
alter table course_enrollment rename column billing_standing to payment_status;
alter table payment_receipt rename to bank_transfer_receipt;
update payment_plan_option set cadence = 'ANNUAL_UPFRONT' where cadence = 'UPFRONT';
update invoice set fee_type = 'MONTHLY_INSTALLMENT' where fee_type = 'RECURRING_FEE';
update invoice set fee_type = 'EXAM_FEE' where fee_type = 'EXAM_RIGHT';
update invoice set fee_type = 'DEGREE_ISSUANCE_FEE' where fee_type = 'DEGREE_ISSUANCE';
update price_revision set fee_type = 'MONTHLY_INSTALLMENT' where fee_type = 'RECURRING_FEE';
update price_revision set fee_type = 'EXAM_FEE' where fee_type = 'EXAM_RIGHT';
update price_revision set fee_type = 'DEGREE_ISSUANCE_FEE' where fee_type = 'DEGREE_ISSUANCE';
update promotion_benefit set fee_type = 'MONTHLY_INSTALLMENT' where fee_type = 'RECURRING_FEE';
update invoice set issue_reason = 'MONTHLY_RUN' where issue_reason = 'MONTHLY_JOB';
update invoice set issue_reason = 'PAYMENT_PLAN_SELECTION' where issue_reason = 'PLAN_SELECTION';
update invoice set issue_reason = 'YEAR_CONFIGURATION_CHANGE' where issue_reason = 'CONFIGURATION_CHANGE';
update invoice set issue_reason = 'COURSE_MONTHLY_RUN' where issue_reason = 'COURSE_MONTHLY';
update invoice set issue_reason = 'PROGRAM_ADMISSION' where issue_reason = 'ADMISSION';
update invoice set issue_reason = 'AD_HOC_CHARGE' where issue_reason = 'AD_HOC';
```

Las filas con `issue_reason` `UPFRONT`, `CATCH_UP` o `LEGACY` solo existen en la base demo (P20) y desaparecen con el drop de V2-02d; hasta entonces `InvoiceIssuingReason` conserva esos tres valores marcados para borrar en V2-02d.

Más: renombre de las restricciones e índices que llevan los nombres viejos (`uk_invoice_billable_period` usa `fee_type in ('RECURRING_FEE', 'ENROLLMENT_FEE', 'SUBSCRIPTION_FEE')`, `V45__rename_tuition_to_recurring_fee.sql:15`: se recrea con los valores nuevos), los `CHECK` de enums si existen y las FK que apuntan a `payment_receipt`. `fee_type` vive en `price_revision`, `invoice` (`V43__billing_nucleo_facturacion.sql:9, 114`) y `promotion_benefit` (`V52__promociones.sql:24`).

V2-02d (drop del modelo viejo): `drop table invoice_adjustment`, `drop table invoice` (después de mover `payment_allocation.invoice_id`, `bank_transfer_receipt.invoice_id`, las referencias de notas de crédito y de `program_enrollment_application` a la tabla nueva de V2-01). Base vacía de facturación (P20): sin migración de datos; el seed demo se regenera en V2-13.

## Tests

Categorías de la [[Estrategia de pruebas - Motor de facturación v2]] §1 que toca: **Emisión de facturas**, **Duplicados**, **Cuenta corriente** (débito de emisión y crédito del puente), **Casos borde** (fin de mes, cambio de precio el día de emisión, carrera + curso + cargo suelto en la misma cuenta, ARS y USD en la misma persona), **Tiempo** (regresión de la matriz existente). Invariantes que corren después de cada paso de sus escenarios: I-01, I-02, I-05, I-06, I-07, I-08, I-12, I-13, I-14, I-15, I-16, I-17. Todo test lleva `@Tag("D-xxx")`.

### Migración de los tests que usan `Invoice` (estrategia y estimación)

Inventario (`git grep -l` sobre `origin/develop`, `backend/src/test`): **50 clases, ~13.800 líneas**. Usos: `InvoiceStatus.` 167 en 32 clases; `invoiceRepository.` 146 en 31; `getStatus()` 188 en 41; `FeeType.RECURRING_FEE` 152 en 36; `new Invoice()` + setters 29 en 22 (más `KarateFixtures.createPendingInvoice`); `getBaseAmount()` 21 en 8; `getAmountDue()` 11 en 7; `applyAdjustment` 6 en 5; `IssueReason.` 37 en 3; `PaymentPlanCadence.UPFRONT` 18 en 10.

Estrategia en tres pasos, uno por PR:

1. **V2-02a, mecánico:** renombres con el IDE o `sed` acotado; los tests no cambian de forma. Estimación ~40k de los ~200k.
2. **V2-02b, costura:** `BillingTestFixtures` (`backend/src/test/java/com/red_escuela/backend/billing/support/`) con métodos de dominio (`issueProgramMonthlyInstallment(enrollment, YearMonth, amount)`, `issueEnrollmentFee(...)`, `markInvoiceAsOverdueOn(...)`, `payInvoiceInFull(...)`) e `InvoiceAssertions` (`assertThatInvoice(id).isPaid()`, `.hasTotalAmount("40000.00")`, `.hasSingleLine(MONTHLY_INSTALLMENT, "2027-03")`). Los 50 tests pasan a usarlos; nadie más arma `Invoice` con setters ni compara `InvoiceStatus` a mano. Implementación todavía sobre el modelo viejo: la CI prueba que la costura no cambia nada. Estimación ~170k de los ~230k.
3. **V2-02d, corte:** se reimplementan `BillingTestFixtures` e `InvoiceAssertions` sobre `InvoiceFactory` + `InvoiceIssuingService` y los estados nuevos. Cada test cae en una de tres clases:
   - **Se conserva** (planificador, emisión, matrícula, gate, suspensión, plan completo, cohortes, USD, concurrencia, karate): pasa sin tocar su cuerpo.
   - **Se reescribe la expectativa a la decisión vigente** (afirma algo que una decisión ya reemplazó): pago parcial (D-136), `WAIVED` (D-165), recargo como ajuste (D-060), cancelación de `PENDING` en la baja (D-142), acumulación de beca + promoción (D-073). Cada uno se reemplaza por el test de la decisión vigente si V2-02 la implementa; si la implementa una fase posterior (D-060 en V2-09), el test se borra y la decisión queda `pendiente (V2-09)` en el registro, sin `@Disabled`.
   - **Se borra** (prueba código que ya no existe): `ChargeIssuingTest#t08t09t10UpfrontIssuesEveryInstallmentOfTheScopeTogetherAndTheJobNeverRepeatsThem` (`:129`), `#q3UpfrontRegularizationDryRunListsWithoutIssuingAndTheRealRunIssuesWithTenDaysDue` (`:316`), `MonthlyChargePlannerTest#upfrontStudentsReceiveTheEnrollmentFeeAndEveryInstallmentOfTheirScopeTogether` (`:152`), `ChargeSequenceTest#upfrontStudentsAreChargedTheEnrollmentFeeAndTheInstallmentsOfTheirScopeUpFront` (`:319`), `MonthlyInstallmentIssuanceJobTest#issuesAllTheInstallmentsOfTheScopeToUpfrontEnrollmentsOnceAndNeverRepeatsThem` (`:358`), `PaymentPlanSelectionServiceTest#runningTheSameMonthTwiceOverAnUpfrontBlockDoesNotDuplicate` (`:310`), `ProgramCohortBillingTest#oneFullUpfrontYearAndTheNextMonthlyWithoutCarryover` (`:362`) y `#switchingFromMonthlyToUpfrontMidYearAlsoWorks` (`:409`), `ApplyInvoiceAdjustmentServiceTest`, la parte `WAIVE` de `StudentDebtResolutionServiceTest` y `ReenrollmentControllerTest`. Los de UPFRONT se borran en V2-02b; el resto en V2-02d. `ChargePlannerCorrectionsTest#upfrontStudentWithoutANewChoiceFallsBackToMonthlyChargesInTheNextYear` (`:227`, D-040) **se conserva** con la selección anual armada por fixture.
   Estimación ~150k de los ~420k.

### V2-02a

| # | Test | Decisión |
|---|---|---|
| T-A01 | Toda la suite existente en verde con los nombres nuevos, sin cambiar datos ni expectativas | D-163, D-173 |
| T-A02 | Integración: `GET /late-payment-settings/current` y `POST /late-payment-settings` responden igual que antes; `/collections-policy` → 404 | D-163 |
| T-A03 | Migración: después de aplicarla, `select count(*) from payment_plan_option where cadence = 'UPFRONT'` = 0 y no queda ningún `fee_type` viejo en las tres tablas | D-163 |
| T-A04 | ArchUnit: ninguna clase de billing fuera de `billing/<subdominio>/{domain,policy,operation,usecase,service,repository,controller,dto,exception}` (regla nueva `billingClassesLiveInTheirSubdomainFolders`, con fixture que la viola) | D-173 |

### V2-02b

| # | Test | Decisión |
|---|---|---|
| T-B01 | Unitario `AnnualUpfrontAvailableForProgramPolicy`: opción `ANNUAL_UPFRONT` de carrera → violación `ANNUAL_UPFRONT_NOT_AVAILABLE`; `MONTHLY` → permitido; curso → permitido | D-131 |
| T-B02 | Integración: elegir el plan anual de carrera → 409 y cero facturas | D-131 |
| T-B03 | Planificador: selección `ANNUAL_UPFRONT` vigente → plan vacío con `PLAN_NOT_MONTHLY`, sin matrícula adelantada del alcance | D-131 |
| T-B04 | Job del 1 al 5 con una inscripción `ANNUAL_UPFRONT`: no emite nada y no la recorre en una segunda pasada | D-131 |
| T-B05 | `POST /billing/upfront-regularization` → 404 | D-043 → D-131 |
| T-B06 | D-040: alcance anual vencido y sin selección nueva → en marzo del año siguiente recibe matrícula y cuota mensual | D-040 |
| T-B07 | Curso con pago único: se emiten las cuotas del alcance dentro del dictado al elegirlo, y el job no las repite | D-039 |
| T-B08 | La costura no cambia nada: los 50 tests en verde con `BillingTestFixtures`/`InvoiceAssertions` y `git grep -n "new Invoice()" -- backend/src/test` = 0 fuera de los fixtures | — |

### V2-02c (contra las tablas nuevas, sin cablear)

| # | Test | Decisión |
|---|---|---|
| T-C01 | Unitario por Policy de `INVOICE_ISSUING` con tabla de casos y borde (vencimiento = hoy permitido, ayer rechazado; slot faltante; moneda distinta; `charge_key` usada) | D-057, D-097, D-009 |
| T-C02 | Test del `PolicySet` `INVOICE_ISSUING`: orden y conjunto completo | D-051 |
| T-C03 | `InvoiceDiscountCalculator`: beca 50 % vs promoción 30 % → beca; promoción 30 % vs 20 % → 30 %; empate → menor id; candidato de otro tipo de factura descartado | D-073, D-129 |
| T-C04 | Beca 100 % + promoción: total 0, `PAID`, sin movimiento, historial con la emisión | D-150, D-076 |
| T-C05 | La promoción que no gana sigue "0 de 2"; la beca que gana pasa a "1 de 3"; al terminar la beca, la promoción empieza a contar | D-074 |
| T-C06 | Beca sobre matrícula → sin descuento | D-157 |
| T-C07 | Descuento de ingreso sobre la matrícula de ingreso; la de admisión sin descuento | D-018, D-019 |
| T-C08 | Un test de integración por `InvoiceType` emitible hoy (`MONTHLY_INSTALLMENT`, `ENROLLMENT_FEE`, `EXAM_FEE`, `RETAKEN_SUBJECT_FEE`, `DEGREE_ISSUANCE_FEE`, `ADMINISTRATIVE_FEE`): renglón, `charge_key`, total al centavo, débito en la cuenta, `InvoiceIssuedEvent` en el Outbox | D-075, D-099, D-144 |
| T-C09 | Cambio de precio vigente el 3-mar, `pricingDate` 1-mar → precio anterior y su `price_revision_id` en el renglón | D-035, D-161 |
| T-C10 | Duplicados con hilos reales: misma cuota desde dos hilos → una fila, el otro `InvoiceAlreadyIssued`; repetido con `ChargeKeyNotAlreadyUsedPolicy` desactivada → igual (índice único) | D-009, D-021 |
| T-C11 | Rechazo por Policy → 0 filas en `invoice`, `invoice_line`, `current_account_entry` y `outbox_event` (atomicidad del pipeline) | D-051 |
| T-C12 | Cargo suelto con la misma `Idempotency-Key` dos veces → una factura | D-009 |
| T-C13 | Propiedad jqwik (≥ 1000 intentos, semilla fija): para cualquier combinación de precio y candidatos, `0 ≤ descuento ≤ base`, a lo sumo un descuento por renglón, total = renglón − descuento ≥ 0 | D-075, D-171, D-099 |
| T-C14 | Matrícula + cuota de carrera + cuota de curso en el mismo mes → tres facturas, tres débitos, saldo corrido correcto (I-01, I-02) | D-033, D-145 |
| T-C15 | ARS y USD en la misma persona: dos cuentas, nunca se suman | D-097 |

### V2-02d

| # | Test | Decisión |
|---|---|---|
| T-D01 | Regresión por disparador (tabla de F5): mismas facturas que antes (tipo, período, monto, vencimiento, motivo) | D-021, D-026, D-049 |
| T-D02 | Toda la matriz existente de cargos (`ChargeSequenceTest`, `ChargePlannerClosingTest`, `ChargePlannerCorrectionsTest`, `MultiYearProgramBillingTest`, `ProgramCohortBillingTest`, `EnrollmentFeeGateTest`, `MonthlyInstallmentIssuanceJobTest`) en verde con invariantes después de cada paso | D-001…D-038 listadas arriba |
| T-D03 | Pago completo → `PAID` + crédito; pago parcial → 409 `PARTIAL_PAYMENT_NOT_ALLOWED` sin cambios | D-136 |
| T-D04 | Barrido de vencidas → `OVERDUE` sin documento nuevo ni cambio de total | D-060 |
| T-D05 | Cierre de suspendidos: baja sin condonar; facturas siguen `OVERDUE` | D-142, D-165 |
| T-D06 | No existe `WAIVED` ni `PARTIALLY_PAID` en enums ni en base (I-12) | D-136, D-165 |
| T-D07 | Estado de la matrícula en `GET /program-enrollments/{id}/enrollment-fee-status`: sin `PARTIAL` ni `WAIVED`; cumplida = `PAID` o habilitación | D-166 |
| T-D08 | DTO: `GET /me/invoices` y detalle de administración con renglones, descuento y los dos estados; contrato cubierto por un test de controlador | — |
| T-D09 | ArchUnit regla 9 activa sobre todo `main` (ya no hay excepción para el modelo viejo); `git grep -n "billing.entity.Invoice\b"` = 0 | D-051 |
| T-D10 | Karate: los escenarios de facturación existentes en verde con `KarateFixtures` reimplementado | — |

## Verificación

- `./mvnw clean verify` en verde en cada entrega, también con `TZ=UTC` (incluye ArchUnit, `UseCaseBranchingTest`, `BillingDecisionCoverageTest`, `PolicyCatalogTest`, Karate).
- `./mvnw -P mutation verify` ≥ 90 % en `billing.invoice.policy..`, `billing.invoice.domain..`, `InvoiceDiscountCalculator` y estrategias (V2-02c).
- `cd frontend && npm run lint && npm run build` en V2-02a (renombres de API) y V2-02d (DTO).
- Al terminar V2-02d: `git grep -n -E "ChargeIssuer|ChargeRequest|IssueResult|IssueReason|MonthlyChargePlanner|CourseChargePlanner|ChargePlanExecutor|PaymentPlanCadence.UPFRONT|RECURRING_FEE|InvoiceStatus|InvoiceAdjustment|WAIVED|UpfrontRegularization|CollectionsPolicy|EnrollmentBillingStanding" -- backend/src frontend/src` → 0.
- Catálogo `docs/billing/policy-catalog.md` regenerado (momento `INVOICE_ISSUING`, operación `ISSUE_INVOICE`).
- `docs/billing/decision-registry.md` con la columna Implementación actualizada según "Decisiones que implementa".
- Reporte de QA endpoint por endpoint antes de mergear V2-02a y V2-02d: emisión por cada disparador de F5, `GET /invoices`, `GET /invoices/{id}`, `GET /me/invoices`, pago completo y parcial, endpoints renombrados.
- Aviso en el PR de V2-02d de lo que queda sin funcionar hasta su fase (recargo, ajuste manual, condonación), según F6.
- Checklist de "hecho" de la Estrategia de pruebas §4 adjunto a cada PR.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| V2-01 no deja convivir los dos modelos (S1) y su corte choca con V2-02c/d | Reconciliar los supuestos S1–S8 antes de lanzar V2-02c; si V2-01 hace el corte, V2-02c/d se reducen y esta spec se actualiza |
| El corte de V2-02d deja sin recargo, sin ajuste manual y sin condonación a `develop` hasta V2-03/V2-09 | Es coherente con P20 (la demo de facturación queda rota hasta V2-13) y con D-165/D-060; se avisa en el PR (pregunta 1) |
| Renombres de API rompen el front | Mismo PR con el front, lint y build; QA endpoint por endpoint |
| Renombrar enums persistidos deja filas con valores viejos | Migración con `update` y T-A03 |
| 50 tests cambiados en un PR esconden un cambio de expectativa | V2-02b cambia solo la forma (costura) con la CI demostrando equivalencia; V2-02d lista cada test reescrito o borrado con su decisión |
| El "solo el mayor" cambia montos de facturas de la demo | Esperado: hoy viola D-073; T-C03 a T-C05 |
| V2-02 en paralelo con V2-06 o V2-10 | V2-06 y V2-10 dependen de V2-02 completa (tablero); el orquestador serializa migraciones |

## Preguntas para Gabriel (respondidas 2026-10-07)

Respuestas: 1 → cuatro PR con puente de cobro, D-190 (B-200); 2 → `DIRECT` fijo, D-194; 3a → no disponible, D-191 (B-201); 3b → D-039 queda y se decide en V2-08, D-191; 4 → renombres en V2-02a con el front, D-195. D-194 y D-195 son decisiones técnicas del orquestador, no preguntadas (B-204).

1. **Tamaño y corte.** La fase mide ~1,1M (no ~400k) porque el corte al modelo nuevo arrastra a todos los consumidores de `Invoice` (pagos, vencimiento, notas, condonación, tableros) y 50 clases de test. Opciones: (a) cuatro PR como arriba, con el puente de cobro de F6 (entre V2-02d y V2-03/V2-09 no hay recargo, ajuste manual ni condonación en `develop`); (b) mover el puente de cobro a V2-03 y dejar `develop` sin cobro entre V2-02 y V2-03; (c) que V2-01 haga el corte. **Recomiendo (a)**: la CI queda verde en cada PR, el puente usa solo semántica ya decidida (D-136, D-165, D-060) y la demo ya estaba aceptada como rota hasta V2-13 (P20).
2. **Modo de emisión hasta V2-11b.** (a) `DIRECT` fijo; (b) `REVIEW` desde ya. **Recomiendo (a)**: `REVIEW` sin la aprobación en lote (V2-11b) deja todo en borrador y nadie puede pagar; D-052 queda `pendiente (V2-06/V2-11b)`.
3. **Plan anual entre V2-02 y V2-08.** (a) Carrera: rechazar la elección con 409 `ANNUAL_UPFRONT_NOT_AVAILABLE` (y ocultar la opción en el front) hasta V2-08; alternativa: dejarla elegible sin emitir nada. **Recomiendo rechazarla**: un plan elegido que no cobra es peor que uno no ofrecido. (b) Curso con pago único (D-039): ¿sigue emitiendo las N cuotas juntas al elegirlo (comportamiento actual, otra cosa que P13) o pasa también a una factura única a demanda en V2-08? **Recomiendo mantenerlo en V2-02 y decidirlo al escribir V2-08**: P13 habla del año lectivo de carrera.
4. **Renombres en la API.** Endpoints (`/collections-policy` → `/late-payment-settings`, `/payment-receipts` → `/bank-transfer-receipts`), valores de enum y códigos de error derivados de excepciones renombradas cambian el contrato con el front. **Recomiendo renombrarlos en V2-02a con el front en el mismo PR** (no hay clientes externos; la regla 1 del glosario pide el mismo identificador en endpoints).
