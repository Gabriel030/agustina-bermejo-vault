---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada
---

# Fase V2-10 — Planificador como policies

Parte de [[Plan de implementación - Base compartida]] (leer sus "Convenciones compartidas") y fase V2-10 del plan de la [[Propuesta - Motor de facturación v2]] (§14: "parte de 18.15: elegibilidad, matrícula y cuota como conjuntos de reglas, matrícula que habilita como reglas, test de equivalencia"). **Lectura obligatoria antes de implementar:** [[Arquitectura y patrones - Motor de facturación v2]] y [[Estrategia de pruebas - Motor de facturación v2]].

Fuentes: [[Fase 18.15 - Políticas de cargos y estado de cobranza]] (archivada; esta fase toma su mitad "planificador y gate de matrícula"; la máquina del estado de cobranza pasa a V2-09), propuesta §10 ("se conservan con nombres nuevos") y [[Registro de decisiones de facturación]]. Código verificado contra `origin/develop` `b4fbe2d`; **los nombres de clase son los que deja [[Fase V2-02 - Emisión sobre el modelo nuevo y renombres]]** y, entre paréntesis, el archivo y las líneas de hoy. Rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

**Esta fase no cambia reglas de negocio**: reemplaza las cadenas de `if` de los planificadores y del requisito de matrícula por `PolicySet` con nombre, y lo demuestra con un test de equivalencia. Un PR, ~330k (sin medir; la propuesta estimó ~300k: se suma el requisito de matrícula y el archivo de referencia permanente del test de equivalencia).

## Depende de

- **V2-02 completa** (a–d): planificadores renombrados (`ProgramMonthlyInvoicePlanner`, `CourseMonthlyInvoicePlanner`), sin la rama UPFRONT, devolviendo `PlannedInvoice` y `InvoicePlanningDecision`; `InvoicePlanningContextLoader`; `PolicySet.evaluateRulesUntilFirstViolation` y `Policy.ruleName()`/`evaluateRule(...)`; facturas sobre el modelo nuevo (el planificador lee `charge_key` y estados de cobro nuevos).
- **V2-00a**: `@PolicyRule`, `PolicySet.named`, reglas ArchUnit 5 y 6 (`everyPolicyDeclaresItsRule`, `policiesArePure`), `UseCaseBranchingTest`, `PolicyCatalogTest`, jqwik (D-174), PIT (D-172).
- **No depende de V2-06** (configuración versionada). Los contextos reciben los valores de configuración en un record (`LectiveYearBillingTerms`) que hoy arma el cargador desde `ProgramYearBillingTemplate`; si V2-06 se mergea antes o después, solo cambia el cargador (`InvoicePlanningContextLoader`), no las Policies. Si se trabajan en paralelo, el orquestador ordena los merges (las dos tocan el cargador).
- **No depende de V2-09.** La máquina del estado de pago de la inscripción (18.15, tabla de transiciones `BillingStanding`) y las preguntas Q24 (historial visible) y Q25 (cursos y carreras con la misma máquina) son de V2-09: no hay ninguna pregunta de las Q13–Q25 (P22, D-162) que pertenezca a esta fase; Q23 ya está resuelta (D-174).

**Lo que esta fase completa de fases anteriores:**
- 18.15 (reemplazada): la mitad "políticas del planificador y gate de matrícula", con las tablas de Policies que 18.15 diseñó, adaptadas a los nombres de V2-02 y sin la rama UPFRONT.
- 18.11: la Specification `EnrollmentFeeCoverage` del gate que 18.11 prometió y nunca existió (18.15 lo verificó); acá se llama `EnrollmentFeeSettledPolicy` dentro del momento `ENROLLMENT_FEE_REQUIREMENT`.
- La vuelta a mensual al vencer el alcance del plan anual, hoy decidida en el cargador de datos (`InvoicePlanningContextLoader`, hoy `billing/service/ChargePlanningContextLoader.java:77-82`), pasa a una regla (D-040).

**Queda sin resolver al terminar V2-10** (y quién lo retoma):
- La decisión `ANNUAL_UPFRONT_AWAITING_PAYMENT` (meses tomados por una factura anual en espera, propuesta §4.9 punto 4): **V2-08** la agrega como una Policy más de `MONTHLY_INSTALLMENT_PLANNING`, con esta misma estructura.
- La lectura de configuración versionada en los contextos: **V2-06** (solo el cargador).
- Que el código de decisión del plan quede en `MonthlyInvoiceRunItem.decision_code`: **V2-11b** (consume `MonthlyInvoicePlan.decisions()` sin cambios).
- Estado de pago de la inscripción como máquina de estados: **V2-09**.

## Decisiones que implementa

Ninguna decisión cambia de comportamiento. Todas las de la tabla pasan a tener **una Policy con nombre** que la implementa (`@PolicyRule(decisions = …)`) y su test unitario con `@Tag`.

| ID | Policy que la implementa | Implementación al mergear |
|---|---|---|
| D-050 | Planificador único que responde en orden las 7 preguntas con motivo: el orden vive en `PlanningPolicySetsConfiguration` | `implementada` (precisada: cada decisión sale de una Policy con nombre) |
| D-051 | "Sin `if` ni validaciones sueltas": planificadores y requisito de matrícula sin `if`/`switch`/ternario (`PlannerBranchingTest`) | `implementada` |
| D-066, D-053 | `NotSuspendedOrWithdrawnForNonPaymentPolicy` (se emite con deuda hasta la suspensión; suspendido congela) | `implementada` (regresión) |
| D-038 | `StudyPlanNotCompletedPolicy` | `implementada` (regresión) |
| D-001, D-006, D-008 | `LectiveYearCycleResolver` (año no configurado, entre años, tipos irregulares) e `InstallmentWithinLectiveYearRangePolicy` | `implementada` (regresión) |
| D-003, D-007 | El contexto usa el año lectivo vigente de la carrera, también sin cohorte (cargador) | `implementada` (regresión) |
| D-010, D-011, D-020, D-021, D-032 | Candidatos de matrícula por slot y ciclo (`EnrollmentFeeSlotCandidateSelector`), período de la matrícula de ingreso | `implementada` (regresión) |
| D-022, D-024, D-025, D-026 | `EnrollmentFeeSlotDueThisMonthSpecification` (mes anterior a la ventana, catch-up) y `EnrollmentFeeDueDateStrategy` (vence al cierre de la ventana o a los N días si es tarde) | `implementada` (regresión) |
| D-009 | `EnrollmentFeeSlotNotAlreadyIssuedPolicy` (`ALREADY_ISSUED` / `FEE_CANCELLED`) | `implementada` (regresión) |
| D-016, D-037 | `FinalExamsOnlyExemptionPolicy` (una sola clase parametrizada por tipo de cargo y alcance: planificador de matrícula, de cuota, requisito para mesas y certificados) | `implementada` (hoy dos lugares: `MonthlyChargePlanner.java:83-86, 168-171` y `EnrollmentFeeRequirementService.java:139-143`) |
| D-034, D-039 | `InstallmentCapPolicy` (carrera: tope del año lectivo; curso: duración) | `implementada` (regresión) |
| D-040 | `MonthlyCadencePolicy` con la vuelta a mensual al vencer el alcance anual | `implementada` (sale del cargador) |
| D-049 | El catch-up (alta tardía, reactivación) usa los mismos `PolicySet` con `catchUp = true` | `implementada` (regresión) |
| D-057 | `MonthlyInstallmentDueDateCalculator`: vencimiento = hoy + días de la plantilla, nunca antes de la emisión | `implementada` (regresión) |
| D-013, D-014, D-015 | `EnrollmentFeeBlocksScopePolicy`, ciclo de referencia por alcance, `CertificateEnrollmentFeeExemptionPolicy` | `implementada` (regresión) |
| D-027 | `EnrollmentFeeExemptionGrantedPolicy` (habilitación vigente) | `implementada` (regresión) |
| D-166 | `EnrollmentFeeSettledPolicy`: cumplida = `PAID` o habilitación vigente | `implementada` (V2-02d ya sacó `WAIVED`; acá queda como regla) |
| D-174, D-172 | Propiedades jqwik del planificador y PIT ≥ 90 % en `billing.planning.policy..` y `billing.planning.domain..` | `implementada` (suma cobertura) |

## Flujos (spec funcional)

No hay flujos nuevos para el usuario. Lo observable no cambia: mismas facturas, mismos vencimientos, mismos 409 del requisito de matrícula y **mismos códigos de decisión** en el log del plan (`NOT_ACTIVE`, `SUSPENDED_OR_WITHDRAWN`, `PLAN_COMPLETED`, `NO_PAYMENT_PLAN`, `ELIGIBLE`, `YEAR_NOT_CONFIGURED`, `BETWEEN_YEARS`, `CYCLE`, `PAUSED_NOT_BILLED`, `ONLY_FINAL_EXAMS`, `ALREADY_ISSUED`, `FEE_CANCELLED`, `ISSUE_ENROLLMENT_FEE`, `BEFORE_ENTRY`, `PLAN_NOT_MONTHLY`, `OUTSIDE_TERM`, `INSTALLMENT_CAP_REACHED`, `ISSUE_INSTALLMENT`; hoy en `MonthlyChargePlanner.java:28-179` y `CourseChargePlanner.java:16-57`). Soporte ya usa esos códigos; no cambian. Lo que cambia es para quien lee o modifica el código y el log:

- Cada decisión del plan sale de una Policy con nombre, y el log la nombra: `policy=InstallmentCapPolicy code=INSTALLMENT_CAP_REACHED`.
- El catálogo `docs/billing/policy-catalog.md` muestra, por momento, el orden de las reglas del planificador y del requisito de matrícula: "dónde se decide si a un alumno se le cobra la cuota" se lee en un solo archivo.

Criterios:
- Dado cualquier escenario de la matriz de equivalencia, cuando se planifica con el planificador nuevo, entonces el plan es **idéntico** al de referencia: mismas `PlannedInvoice` en el mismo orden y mismas decisiones (pregunta, código y detalle) en el mismo orden.
- Dado cualquier escenario del requisito de matrícula, entonces el mismo resultado: no requerida (con el mismo motivo), cumplida, o 409 `ENROLLMENT_FEE_NOT_PAID_FOR_TERM` con o sin emisión a demanda; y el mismo estado por slot en `GET /program-enrollments/{id}/enrollment-fee-status`.
- Dado una inscripción suspendida, cuando se planifica el mes, entonces plan vacío con `SUSPENDED_OR_WITHDRAWN` y el log dice `policy=NotSuspendedOrWithdrawnForNonPaymentPolicy` (D-050, caso de test del registro).
- Dado un alumno con plan anual cuyo alcance terminó en diciembre y sin selección nueva, cuando se planifica marzo, entonces la cuota mensual se planifica (`MonthlyCadencePolicy`, D-040) y el cargador ya no decide la cadencia.

## Patrón de diseño usado

- **Specification / Policy + Composite (`PolicySet` por momento)**, reutilizado tal cual de 18.13a/V2-00 (`shared/domain/policy/`). Cada pregunta del motor (D-050) es una Policy pura con `@PolicyRule(violationCodes, decisions)`; los `PolicySet` de cada momento se declaran **en orden** en `PlanningPolicySetsConfiguration`, que replica el orden actual para que los códigos coincidan (por ejemplo, el tope antes de "solo finales", `MonthlyChargePlanner.java:163-171`). Se evalúan con `evaluateRulesUntilFirstViolation`: es una decisión del motor con un único motivo auditable (Arquitectura §2). Alternativa descartada: Chain of Responsibility puro, que mezcla decidir con pasar al siguiente y no deja el orden en un solo lugar.
- **Specification como filtro de candidatos**: qué slots de matrícula se consideran este mes (`EnrollmentFeeSlotDueThisMonthSpecification`, `EnrollmentFeeSlotNotBeforeEntrySpecification`) no es una decisión con motivo sino un filtro silencioso: hoy esos `continue` no dejan decisión (`MonthlyChargePlanner.java:73-78`). Separarlo de los `PolicySet` es lo que permite que el log siga idéntico. Se componen con `and` en `EnrollmentFeeSlotCandidateSelector`.
- **Strategy** para el vencimiento de la matrícula (`EntryEnrollmentFeeDueDateStrategy` y `ReenrollmentFeeDueDateStrategy`, hoy un `if` en `MonthlyChargePlanner.java:103-118`): la de ingreso vence al inicio de cursada o a los N días si ya empezó (D-025); la de reinscripción, al cierre de la ventana o a los N días (D-024). Se elige por el tipo de slot, que el selector ya conoce.
- **Interpreter liviano del resultado** (`InvoicePlanningVerdictMapper`): convierte cada `PolicyVerdict` en `InvoicePlanningDecision` con la pregunta del motor que declara la Policy (`InvoicePlanningPolicy.plannerQuestionNumber()`), sin `if` en el planificador.
- **Resolver puro** para la pregunta 2 (`LectiveYearCycleResolver`, resultado sellado `Configured`/`NotConfigured`/`BetweenYears`): la pregunta 2 es informativa y no corta el plan (`MonthlyChargePlanner.java:45-55`), así que no es una Policy.
- **Golden master / Characterization test** para la equivalencia: el planificador de antes, copiado al test durante el PR, genera el archivo de referencia versionado; antes de mergear se borra la copia y el archivo queda como regresión permanente.
- **Planificador como orquestador puro**: `ProgramMonthlyInvoicePlanner` y `CourseMonthlyInvoicePlanner` solo dependen de `..planning.policy..`, `..planning.domain..` y `shared.domain` (ArchUnit) y no tienen `if`, `switch` ni ternario (escaneo de fuentes, extensión de la regla 8).

## Diseño técnico

### Paquetes

```
billing/planning/domain/   ProgramInvoicePlanningFacts, CourseInvoicePlanningFacts, MonthlyInvoicePlan, PlannedInvoice,
                           InvoicePlanningDecision, YearCycle, YearCycles, SlotWindow, IssuedEnrollmentFee,
                           LectiveYearBillingTerms, LectiveYearCycleResolution, EnrollmentFeeObligation
billing/planning/policy/   contextos, Policies, Specifications, PlanningPolicySetsConfiguration
billing/planning/service/  ProgramMonthlyInvoicePlanner, CourseMonthlyInvoicePlanner, LectiveYearCycleResolver,
                           EnrollmentFeeSlotCandidateSelector, EnrollmentFeeDueDateStrategy (+2), MonthlyInstallmentDueDateCalculator,
                           InvoicePlanningVerdictMapper, InvoicePlanningContextLoader, CourseInvoicePlanningContextLoader,
                           EnrollmentFeeRequirementService, EnrollmentFeeObligationStatusClassifier
```

El requisito de matrícula queda en `billing.planning` porque usa los mismos hechos, ciclos y Policies que el planificador (no se crea un subdominio nuevo).

### Contextos

```java
public record EligibilityPlanningContext(boolean academicallyActive, boolean suspendedOrWithdrawnForNonPayment,
        boolean studyPlanCompleted, boolean paymentPlanChosen, PaymentPlanCadence effectiveCadence) {
}

public record EnrollmentFeeSlotPlanningContext(ProgramInvoicePlanningFacts facts, YearCycle cycle, int slot,
        LectiveYearBillingTerms terms, String slotLabel, boolean catchUp) {
}

public record MonthlyInstallmentPlanningContext(ProgramInvoicePlanningFacts facts, LectiveYearCycleResolution cycleResolution,
        LectiveYearBillingTerms terms, long installmentsIssuedInLectiveYear) {
}

public record CourseInstallmentPlanningContext(CourseInvoicePlanningFacts facts, YearMonth period, long installmentsIssued) {
}

public record EnrollmentFeeRequirementContext(EnrollmentFeeRequirementScope scope, ProgramInvoicePlanningFacts facts,
        YearCycle cycle, int slot, LectiveYearBillingTerms terms, boolean exemptionGranted, Optional<IssuedEnrollmentFee> issuedFee) {
}

public record LectiveYearBillingTerms(boolean paysWhilePaused, boolean requireEnrollmentFeeForFinalExamOnlyStudents,
        int monthlyInstallmentsCount, int monthlyInstallmentDueDays, int lateEnrollmentFeeDueDays, int enrollmentFeeLeadMonths,
        boolean blocksSubjectEnrollment, boolean blocksExamRegistration, boolean blocksCertificates) {
}
```

`LectiveYearBillingTerms` lo arma el cargador desde `ProgramYearBillingTemplate` (`isPaysWhilePaused`, `getRecurringFeeInvoicesCount`, `getRecurringFeeDueDays`, `getLateEnrollmentFeeDueDays`, `getEnrollmentFeeLeadMonths`, `isBlocks*`, usados hoy en `MonthlyChargePlanner.java:79, 83, 107, 115, 125, 164, 176` y `EnrollmentFeeRequirementService.java:131-135`). V2-06 lo arma desde la versión vigente sin tocar las Policies.

`effectiveCadence` reemplaza el `if` del cargador (`ChargePlanningContextLoader.java:77-82`): el cargador entrega la selección vigente y su alcance tal cual, y `PaymentPlanSelectionFacts.effectiveCadenceForMonth(YearMonth)` (método puro de `domain/`) devuelve `MONTHLY` si el alcance anual ya venció. `MonthlyCadencePolicy` consulta ese valor.

### Policies por momento (orden = orden de evaluación)

Momentos nuevos, agregados a la lista de Arquitectura §2 en este PR: `PROGRAM_INVOICE_PLANNING_ELIGIBILITY`, `COURSE_INVOICE_PLANNING_ELIGIBILITY`, `ENROLLMENT_FEE_PLANNING`, `MONTHLY_INSTALLMENT_PLANNING`, `COURSE_MONTHLY_INSTALLMENT_PLANNING`, `ENROLLMENT_FEE_REQUIREMENT_APPLICABILITY`, `ENROLLMENT_FEE_REQUIREMENT`.

| Momento | # | Policy | Código (pregunta) | Hoy | Decisión |
|---|---|---|---|---|---|
| `PROGRAM_INVOICE_PLANNING_ELIGIBILITY` | 1 | `AcademicallyActiveEnrollmentPolicy` | `NOT_ACTIVE` (1) | `MonthlyChargePlanner.java:27-30` | D-050 |
| | 2 | `NotSuspendedOrWithdrawnForNonPaymentPolicy` | `SUSPENDED_OR_WITHDRAWN` (1) | `:31-34` | D-066, D-053 |
| | 3 | `StudyPlanNotCompletedPolicy` | `PLAN_COMPLETED` (1) | `:35-38` | D-038 |
| | 4 | `PaymentPlanChosenPolicy` | `NO_PAYMENT_PLAN` (1) | `:39-42` | D-050 |
| `COURSE_INVOICE_PLANNING_ELIGIBILITY` | 1–3 | `AcademicallyActiveEnrollmentPolicy`, `NotSuspendedOrWithdrawnForNonPaymentPolicy`, `PaymentPlanChosenPolicy` | mismos | `CourseChargePlanner.java:15-26` | D-039 |
| `ENROLLMENT_FEE_PLANNING` (por slot candidato) | 1 | `BillingWhilePausedPolicy` | `PAUSED_NOT_BILLED` (1) | `MonthlyChargePlanner.java:79-82` | D-050 |
| | 2 | `FinalExamsOnlyExemptionPolicy(ENROLLMENT_FEE, PLANNING)` | `ONLY_FINAL_EXAMS` (6) | `:83-86` | D-016 |
| | 3 | `EnrollmentFeeSlotNotAlreadyIssuedPolicy` | `ALREADY_ISSUED` / `FEE_CANCELLED` (7) | `:87-91` | D-009 |
| `MONTHLY_INSTALLMENT_PLANNING` | 1 | `NotBeforeEntryMonthPolicy` | `BEFORE_ENTRY` (2) | `:146-149` | D-049 |
| | 2 | `MonthlyCadencePolicy` | `PLAN_NOT_MONTHLY` (5) | `:150-153` + cargador `:77-82` | D-040 |
| | 3 | `InstallmentWithinLectiveYearRangePolicy` | `OUTSIDE_TERM` / `YEAR_NOT_CONFIGURED` (5) | `:154-157` | D-001, D-006 |
| | 4 | `BillingWhilePausedPolicy` | `PAUSED_NOT_BILLED` (1) | `:159-162` | D-050 |
| | 5 | `InstallmentCapPolicy` | `INSTALLMENT_CAP_REACHED` (5) | `:163-167` | D-034 |
| | 6 | `FinalExamsOnlyExemptionPolicy(MONTHLY_INSTALLMENT, PLANNING)` | `ONLY_FINAL_EXAMS` (6) | `:168-171` | D-037 |
| | 7 | `MonthlyInstallmentNotAlreadyIssuedPolicy` | `ALREADY_ISSUED` (7) | `:172-175` | D-009 |
| `COURSE_MONTHLY_INSTALLMENT_PLANNING` (por período) | 1 | `MonthlyInstallmentNotAlreadyIssuedPolicy` | `ALREADY_ISSUED` (7) | `CourseChargePlanner.java:43-46` | D-039 |
| | 2 | `CourseInstallmentWithinTermPolicy` | `OUTSIDE_TERM` (5) | `:47-50` | D-039 |
| | 3 | `InstallmentCapPolicy` | `INSTALLMENT_CAP_REACHED` (5) | `:51-54` | D-039 |
| `ENROLLMENT_FEE_REQUIREMENT_APPLICABILITY` (una violación = "no se exige", con motivo) | 1 | `CertificateEnrollmentFeeExemptionPolicy` | `NOT_REQUIRED_FOR_INACTIVE_OR_COMPLETED` | `EnrollmentFeeRequirementService.java:89-91` | D-015 |
| | 2 | `EnrollmentFeeBlocksScopePolicy` | `NOT_REQUIRED_SCOPE_NOT_BLOCKED` | `:131-138` | D-013 |
| | 3 | `FinalExamsOnlyExemptionPolicy(ENROLLMENT_FEE, EXAM_REGISTRATION/CERTIFICATE)` | `NOT_REQUIRED_ONLY_FINAL_EXAMS` | `:139-143` | D-016, D-014 |
| | 4 | `EnrollmentFeeSlotNotBeforeEntryPolicy` | `NOT_REQUIRED_BEFORE_ENTRY` | `:144-146` | D-020 |
| | 5 | `EnrollmentFeeExemptionGrantedPolicy` | `NOT_REQUIRED_EXEMPTION_GRANTED` | `:147-149` | D-027 |
| `ENROLLMENT_FEE_REQUIREMENT` | 1 | `EnrollmentFeeSettledPolicy` | `ENROLLMENT_FEE_NOT_ISSUED` / `ENROLLMENT_FEE_NOT_PAID_FOR_TERM` | `:150-157` | D-166, D-010 |

Notas:
- `FinalExamsOnlyExemptionPolicy` es **una** clase parametrizada por `FeeType` y `EnrollmentFeeRequirementScope` (como pidió 18.15): reemplaza las dos copias de hoy.
- `ENROLLMENT_FEE_REQUIREMENT_APPLICABILITY` invierte el sentido: cada Policy "permite" cuando el requisito **sí** aplica y "viola" con el motivo por el que no se exige. Así se evalúa con el mismo `evaluateRulesUntilFirstViolation` y el motivo de la exención queda auditable (hoy es un `return` mudo).
- `PlanningPolicySetsConfiguration` declara los siete `PolicySet` con `PolicySet.named(...)`; el orden aparece en el diff de cualquier cambio.

### Contratos de Policy y del planificador

```java
public interface InvoicePlanningPolicy<C> extends Policy<C> {
    int plannerQuestionNumber();
}

public final class ProgramMonthlyInvoicePlanner implements MonthlyInvoicePlanner<ProgramInvoicePlanningFacts> {
    public MonthlyInvoicePlan planInvoicesForMonth(ProgramInvoicePlanningFacts facts) { }
    public MonthlyInvoicePlan planInvoicesForMonth(ProgramInvoicePlanningFacts facts, InvoicePlanningScope scope, boolean catchUp) { }
}

public final class CourseMonthlyInvoicePlanner implements MonthlyInvoicePlanner<CourseInvoicePlanningFacts> {
    public MonthlyInvoicePlan planInvoicesForMonth(CourseInvoicePlanningFacts facts) { }
}

public final class InvoicePlanningVerdictMapper {
    public InvoicePlanningDecision mapViolationToPlanningDecision(InvoicePlanningPolicy<?> policy, PolicyVerdict verdict) { }
}

@Service
public class EnrollmentFeeRequirementService {
    public void requireEnrollmentFeeForTerm(ProgramEnrollment enrollment, Term term, EnrollmentFeeRequirementScope scope) { }
    public void requireEnrollmentFeeForCurrentPeriod(ProgramEnrollment enrollment, EnrollmentFeeRequirementScope scope) { }
    public List<EnrollmentFeeObligation> listEnrollmentFeeObligations(ProgramEnrollment enrollment) { }
}
```

Esqueleto del planificador de carrera (sin `if`): evaluar elegibilidad → si hay violación, plan con esa decisión (el `PolicyEvaluationResult` expone `firstViolation()`; el armado del plan vacío es un método del record `MonthlyInvoicePlan.stoppedByEligibility(...)`); registrar la decisión `ELIGIBLE`; resolver el ciclo (pregunta 2); por cada slot candidato del selector, evaluar `ENROLLMENT_FEE_PLANNING` y mapear a decisión o a `PlannedInvoice` con la estrategia de vencimiento; evaluar `MONTHLY_INSTALLMENT_PLANNING` y mapear igual. El alcance (`InvoicePlanningScope`) elige qué secciones corren con un `EnumSet`, no con `if` (`MonthlyChargePlanner.java:57-62`).

`EnrollmentFeeRequirementService` (no es `@UseCase`, pero se le aplica el mismo escaneo): carga hechos, resuelve el slot de referencia (`EnrollmentFeeReferenceSlotResolver`, hoy `:72-82` y `:85-106`), evalúa aplicabilidad y requisito, y entrega el resultado a un `EnrollmentFeeRequirementOutcome` sellado (`NotRequired`, `Settled`, `IssueOnDemandAndBlock`, `Block`) cuyo método `resolveEnrollmentFeeRequirement(EnrollmentFeeOnDemandIssuer)` emite a demanda (con `PlannedInvoiceIssuingService`, motivo `ENROLLMENT_FEE_ON_DEMAND`, hoy `:160-171`) y lanza `EnrollmentFeeNotPaidForTermException` vía `PolicyEvaluationResult.throwIfViolated` (regla 1 de ArchUnit). `ENROLLMENT_FEE_NOT_ISSUED` sin cargo planificable para el slot equivale hoy a "no se exige" (`:154-156`) y se conserva.

`EnrollmentFeeObligationStatusClassifier` reemplaza la cadena de `if` de `describe` (`EnrollmentFeeRequirementService.java:173-199`) por una lista ordenada de pares (Specification → estado), con la misma precedencia que hoy: sin factura (exenta / no emitida), `PAID`, exenta, `CANCELLED`, comprobante en revisión, pendiente. (`WAIVED` y `PARTIAL` ya no existen desde V2-02d.)

### Repositorios y excepciones

Sin repositorios nuevos (las consultas son las del cargador de V2-02). Sin excepciones nuevas: se conservan `EnrollmentFeeNotPaidForTermException` y su código. Los códigos `NOT_REQUIRED_*` y `ENROLLMENT_FEE_NOT_ISSUED` son internos (log y catálogo), no salen en ninguna respuesta.

### ArchUnit y escaneo de fuentes

- `monthlyInvoicePlannersDependOnlyOnPlanningPoliciesAndDomain`: `ProgramMonthlyInvoicePlanner` y `CourseMonthlyInvoicePlanner` solo dependen de `..billing.planning.policy..`, `..billing.planning.domain..`, `..shared.domain..` y `java..` (con fixture que la viola).
- `PlannerBranchingTest` (extensión de `UseCaseBranchingTest`, regla 8): sin `if (`, `switch` ni `? :` en los dos planificadores, `EnrollmentFeeRequirementService`, `InvoicePlanningContextLoader` y `CourseInvoicePlanningContextLoader`.
- `V2_BILLING_PACKAGES` ya incluye `billing.planning..` desde V2-02; las reglas 5 y 6 (`@PolicyRule`, Policies puras) cubren las Policies nuevas.

### Observabilidad

El log del plan (`PlannedInvoiceIssuingService`, hoy `ChargePlanExecutor.java:34-35`) pasa a `[P5 INSTALLMENT_CAP_REACHED policy=InstallmentCapPolicy: 10 de 10]`. Las exenciones del requisito de matrícula se loguean en `INFO` con su código (hoy no dejan rastro).

## Migración

Ninguna. Es un refactor sin cambio de esquema.

## Tests

Categorías de la [[Estrategia de pruebas - Motor de facturación v2]] §1 que toca: **Emisión de facturas** (las Policies del momento de planificación, con su borde), **Tiempo** (la matriz de cargos existente como regresión, con invariantes I-05, I-14, I-15, I-16 después de cada paso), **Casos borde** (fin de mes, enero y febrero sin cuota, ventana que cierra hoy, catch-up, 2028 bisiesto). PIT ≥ 90 % en `billing.planning.policy..`, `billing.planning.domain..` y las estrategias y selectores de `billing.planning.service..` (los cargadores quedan fuera: usan base).

### Test de equivalencia (la red de "no cambia reglas")

**Etapa 1 — durante el PR.** Se copian a `backend/src/test/java/com/red_escuela/backend/billing/planning/equivalence/` los planificadores y el requisito de matrícula **tal como los deja V2-02** (`LegacyProgramMonthlyInvoicePlanner`, `LegacyCourseMonthlyInvoicePlanner`, `LegacyEnrollmentFeeRequirementEvaluator`, este último solo la parte pura de `check`/`describe` sobre hechos). Tres fuentes de escenarios:

1. **Todos los hechos de los tests existentes**: cada `ProgramInvoicePlanningFacts`/`CourseInvoicePlanningFacts` que arman `ProgramMonthlyInvoicePlannerTest` (21 casos), `CourseMonthlyInvoicePlannerTest` (5), `ChargePlannerClosingTest` (12), `ChargePlannerCorrectionsTest` (10) y `EnrollmentFeeGateTest` (15) (conteos de `@Test` sobre `origin/develop`, nombres de V2-02), extraídos a `PlanningEquivalenceScenarios`.
2. **Matriz explícita por dimensión** (`PlanningEquivalenceMatrix`, ~400 filas armadas por cobertura de a pares de las dimensiones de abajo, más los bordes listados):

| Dimensión | Valores |
|---|---|
| Estado académico | `ENROLLED`, `PAUSED`, otro |
| Estado de pago de la inscripción | `UP_TO_DATE`, `OVERDUE`, `SUSPENDED`, `WITHDRAWN_FOR_NONPAYMENT` |
| Plan de estudios | completo / incompleto; solo finales sí / no |
| Plan de pago | ninguno, `MONTHLY`, `ANNUAL_UPFRONT` vigente, `ANNUAL_UPFRONT` con alcance vencido |
| Mes | anterior al ingreso, mes de ingreso, mitad de año, diciembre, enero, febrero, posterior al último año configurado, entre dos años configurados |
| Matrículas por año | 1, 2 (con slot de ingreso y sin cohorte) |
| Matrícula del slot | sin emitir, `PENDING`, `PAID`, `CANCELLED`, habilitación vigente |
| Cuotas emitidas en el año | 0, tope − 1, tope |
| Plantilla | cobra en pausa sí / no; exige matrícula a solo finales sí / no; bloqueos por alcance sí / no; anticipación 0 y 1 mes |
| Ventana de inscripción | sin ventana, abre el mes que viene, abierta, cierra hoy, cerrada |
| Modo | `ALL`, `MONTHLY_INSTALLMENT_ONLY`, `ENROLLMENT_FEE_ONLY`; catch-up sí / no |
| Requisito de matrícula | `SUBJECT_ENROLLMENT`, `EXAM_REGISTRATION`, `CERTIFICATE` |
| Curso | dentro / fuera del dictado; duración alcanzada; pago único (si V2-02 lo conserva) |

   Bordes obligatorios: emisión el 31 con vencimiento a 10 días; febrero de 2028 (bisiesto); ventana que cierra el mismo día de la corrida; ingresante de agosto con 2 matrículas; repitente con cuotas del año ya cerrado; alumno sin cohorte.
3. **Propiedad jqwik** (`@Property(tries = 5000, seed = …)` fija en CI): generador de hechos coherentes (`ProgramInvoicePlanningFactsArbitraries`) y `nuevo.planInvoicesForMonth(f, scope, catchUp) == legacy.plan(f, scope, catchUp)`.

Comparación **estricta**: igualdad de records de `MonthlyInvoicePlan` (lista de `PlannedInvoice` en orden, lista de `InvoicePlanningDecision` con pregunta, código y detalle en orden, `notConfigured`); para el requisito de matrícula, igualdad del resultado (no requerida con motivo / cumplida / emitir y bloquear / bloquear) y de la lista de `EnrollmentFeeObligation`.

**Etapa 2 — antes de mergear.** Se ejecuta el legado sobre las fuentes 1 y 2 y se escribe `backend/src/test/resources/billing/planning/planning-equivalence-golden.json` (versionado, generado por `./mvnw test -Dtest=PlanningEquivalenceGoldenTest -Dplanning-golden.write=true`, mismo mecanismo que `PolicyCatalogTest`). Se **borran** las clases `Legacy*`. `PlanningEquivalenceGoldenTest` queda para siempre comparando el planificador contra el archivo: un cambio de regla futuro tiene que regenerarlo a propósito y el diff del JSON muestra qué decisiones cambian. La propiedad jqwik de la etapa 1 se reemplaza por las propiedades de invariantes (abajo), que no necesitan el legado.

### Unitarios y propiedades

| # | Test | Decisión |
|---|---|---|
| T01 | Una clase de test por Policy de la tabla, con tabla de casos y el borde exacto (tope = cuotas emitidas; mes de ingreso = mes del plan; ventana que cierra hoy; alcance anual que vence en diciembre y marzo siguiente) | la de cada fila |
| T02 | `PolicySet` de cada momento: orden y conjunto completo contra una lista literal | D-050 |
| T03 | `FinalExamsOnlyExemptionPolicy` parametrizada: las 4 combinaciones de tipo de cargo y alcance contra el comportamiento de las dos copias de hoy | D-016, D-037 |
| T04 | `EnrollmentFeeDueDateStrategy`: ingreso antes y después del inicio de cursada; reinscripción con ventana, sin ventana, con cierre ya pasado | D-024, D-025, D-021 |
| T05 | `PaymentPlanSelectionFacts.effectiveCadenceForMonth`: anual vigente, anual vencido, mensual, sin selección | D-040 |
| T06 | `LectiveYearCycleResolver`: año configurado, no configurado, entre años, tipo de período irregular excluido | D-001, D-006, D-008 |
| T07 | `InvoicePlanningVerdictMapper`: cada Policy produce su pregunta del motor y su código | D-050 |
| T08 | `EnrollmentFeeObligationStatusClassifier`: precedencia completa de estados | D-166, D-027 |
| T09 | `PlanningEquivalenceTest` (etapa 1) y `PlanningEquivalenceGoldenTest` (etapa 2) | D-050, D-051 |
| T10 | Propiedades jqwik sobre el planificador puro (≥ 1000 intentos, semilla fija): P1 nunca más cuotas que el tope por año lectivo; P2 nunca dos matrículas planificadas para el mismo slot; P3 vencimiento ≥ fecha de emisión; P4 re-planificar el mismo mes con lo planificado ya emitido no planifica nada; P5 una inscripción suspendida o inactiva nunca recibe cargos (de 18.15, sin P6–P8, que son de V2-06 y V2-09) | D-034, D-009, D-057, D-021, D-066 |
| T11 | ArchUnit `monthlyInvoicePlannersDependOnlyOnPlanningPoliciesAndDomain` con fixture que la viola | D-051 |
| T12 | `PlannerBranchingTest` con fixture que tiene un `if` | D-051 |
| T13 | Log del plan: un caso de integración verifica `policy=InstallmentCapPolicy code=INSTALLMENT_CAP_REACHED` | D-050 |

### Integración (regresión)

Toda la matriz de cargos que dejó V2-02 corre sin cambios y con invariantes después de cada paso: `ChargeSequenceTest`, `ChargePlannerClosingTest`, `ChargePlannerCorrectionsTest`, `MultiYearProgramBillingTest`, `ProgramCohortBillingTest`, `InvoiceGenerationCompletedPlanTest`, `InvoiceGenerationSuspensionTest`, `EnrollmentFeeGateTest`, `MonthlyInstallmentIssuanceJobTest`, `SubjectSectionEnrollmentServiceTest`, `CertificateServiceTest` y los escenarios Karate de matrícula. Ninguno cambia su expectativa; si alguno tiene que cambiar, el refactor cambió una regla y el PR no se mergea.

## Verificación

- `./mvnw clean verify` en verde (también con `TZ=UTC`); `PlanningEquivalenceTest` en verde **antes** de generar el archivo de referencia y borrar el legado; `PlanningEquivalenceGoldenTest` en verde después.
- `./mvnw -P mutation verify` ≥ 90 % en los paquetes listados; diff de la lista de exclusiones con motivo.
- `git grep -n -E "if \(|switch|\? " -- backend/src/main/java/com/red_escuela/backend/billing/planning/service/ProgramMonthlyInvoicePlanner.java backend/src/main/java/com/red_escuela/backend/billing/planning/service/CourseMonthlyInvoicePlanner.java backend/src/main/java/com/red_escuela/backend/billing/planning/service/EnrollmentFeeRequirementService.java` → 0 (lo verifica `PlannerBranchingTest`).
- `git grep -n "Legacy" -- backend/src/test/java/com/red_escuela/backend/billing/planning` → 0 al mergear.
- Comparar el log del plan de un mes en la base demo antes y después: mismos códigos y detalles (más el nombre de la Policy).
- `docs/billing/policy-catalog.md` regenerado con los siete momentos nuevos; `docs/billing/decision-registry.md` con la columna Implementación según "Decisiones que implementa".
- Reporte de QA: `GET /program-enrollments/{id}/enrollment-fee-status`, `GET /me/program-enrollments/{id}/enrollment-fee-status` (`enrollment/controller/EnrollmentFeeController.java:68, 74`), inscripción a materia y a mesa con matrícula impaga (409) y con habilitación (200), selección de plan con emisión.
- Checklist de "hecho" de la Estrategia de pruebas §4 adjunto al PR.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| El refactor cambia una regla sin que nadie lo note | Equivalencia estricta en tres fuentes (tests existentes, matriz, jqwik) contra el legado, y archivo de referencia permanente |
| Los `continue` silenciosos de hoy aparecen como decisiones nuevas y cambian el log | Se modelan como Specifications de candidatos, no como Policies; la equivalencia compara la lista de decisiones completa |
| El orden de las Policies difiere del actual y cambia el código reportado | El orden se copia de las líneas citadas; T02 lo fija contra una lista literal |
| Choque con V2-06 en el cargador | `LectiveYearBillingTerms` aísla la configuración; el orquestador ordena los merges |
| El archivo de referencia se regenera para "hacer pasar" un cambio | Regenerarlo exige la propiedad `-Dplanning-golden.write=true`; el diff del JSON va en la descripción del PR con la decisión que lo justifica |
| El pago único de curso cambia en V2-08 (pregunta 3b de V2-02) | Si se elimina, se borran sus filas del archivo de referencia en ese PR, con la decisión |

## Preguntas para Gabriel

1. **Equivalencia permanente.** 18.15 proponía borrar el planificador viejo y quedarse solo con los tests existentes. (a) Archivo de referencia versionado que queda como regresión; (b) solo durante el PR. **Recomiendo (a)**: cuesta un archivo JSON y cualquier cambio futuro de regla del planificador muestra en el diff exactamente qué decisiones cambian.
2. **Exenciones del requisito de matrícula en el log.** Hoy "no se exige" (alcance que no bloquea, solo finales, slot anterior al ingreso, habilitación) no deja rastro. (a) Loguearlas en `INFO` con su código; (b) dejarlas mudas. **Recomiendo (a)**: es la misma auditabilidad que ya tienen las decisiones del planificador (D-050) y no cambia ninguna respuesta.
