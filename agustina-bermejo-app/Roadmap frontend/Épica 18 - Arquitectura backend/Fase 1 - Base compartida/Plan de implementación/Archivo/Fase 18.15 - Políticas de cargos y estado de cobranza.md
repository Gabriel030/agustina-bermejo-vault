---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada, con preguntas abiertas
---

> [!warning] Archivada (7-oct-2026): reemplazada por V2-09/V2-10 (mora y planificador como policies); sus preguntas Q23–Q25 están en el Registro. Vigente: [[Propuesta - Motor de facturación v2]], [[Registro de decisiones de facturación]]

# Fase 18.15 — Políticas de cargos y estado de cobranza

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones compartidas".
Tercera fase del blindaje del motor de facturación ([[Auditoría - Blindaje del motor de facturación]]
§4.1 segunda parte, §4.2, §4.6). Pedido de Gabriel: "nada de `if` o validaciones sueltas: sistema de
Policies". Esta fase **no cambia reglas de negocio**: reemplaza la cadena de `if` del planificador y
del gate de matrícula por conjuntos de políticas, elimina las copias de reglas, pasa el estado de
cobranza a máquina de estados y agrega tests de propiedad. Un PR. Estimación: **~400k tokens**
(Sonnet medio).

## Depende de

- [[Fase 18.13 - Blindaje estructural del motor de facturación]]: base `shared.domain.policy`,
  `ChargeIssuer`, `ChargePlanner` (carreras y cursos), máquina de estados de `Invoice`, regla ArchUnit
  temporal `billingStandingAllowlist` (esta fase la reemplaza por una definitiva).
- [[Fase 18.14 - Configuración de facturación versionada]]: las políticas reciben
  `EffectiveConfiguration` (versión vigente a la fecha) y `CollectionsPolicyVersion`, no la plantilla.
- Opcional: si [[Fase 18.12 - Simulación temporal del motor de cuotas]] 18.12b ya está mergeada, sus
  42 escenarios son la regresión principal; si no, la regresión son `ChargeSequenceTest`,
  `ChargePlannerClosingTest`, `ChargePlannerCorrectionsTest` y la matriz de 18.13.
- Preguntas Q23–Q25.

Al terminar no queda nada abierto del plan de la auditoría salvo "unificar el estado de cobranza de
cursos" si Q25 lo deja afuera.

## Estado actual verificado (`origin/develop` `7e48c2b`)

| Hecho | Dónde |
|---|---|
| Planificador: una sola clase con 7 grupos de decisiones encadenadas por `if` | `billing/planning/MonthlyChargePlanner.java:19-161` |
| Elegibilidad duplicada (activo, suspendido, plan completo, solo finales) | `MonthlyChargePlanner.java:24-39`; `InvoiceGenerationService.java:105-120` (queda solo para cursos tras 18.13); filtros del job |
| Vuelta a mensual al vencer el UPFRONT decidida en el cargador de datos | `billing/service/ChargePlanningContextLoader.java:77-82` |
| Solo finales con dos lugares de decisión | `MonthlyChargePlanner.java:79,149`; `billing/service/EnrollmentFeeRequirementService.java:140` |
| Gate de matrícula como servicio con `if` encadenados | `EnrollmentFeeRequirementService.java:67-108` |
| Estado de cobranza: tres escritores con `if/else` y setter público | `billing/service/EnrollmentBillingComplianceRowProcessor.java:80-120`; `enrollment/entity/BillableEnrollment.java:18-27` (`settleArrears`, llamado desde `RegisterPaymentService` `restoreStanding`); `billing/service/SuspendedEnrollmentClosureService.java:89` |
| `EnrollmentBillingStanding`: `UP_TO_DATE, OVERDUE, SUSPENDED, WITHDRAWN_FOR_NONPAYMENT` | `billing/entity/EnrollmentBillingStanding.java` |
| jqwik **no** está en el `pom.xml` (solo ArchUnit 1.4.2 en test) | `backend/pom.xml:156-159` |

## Flujos (spec funcional)

No hay flujos nuevos para el usuario. El comportamiento observable es el mismo; lo que cambia:

- Cada decisión del plan (emitir o no, y por qué) sale de una política con nombre y `code` estable,
  el mismo que hoy está en `PlanDecision` (`NOT_ACTIVE`, `SUSPENDED_OR_WITHDRAWN`, `PLAN_COMPLETED`,
  `NO_PAYMENT_PLAN`, `YEAR_NOT_CONFIGURED`, `BETWEEN_YEARS`, `PAUSED_NOT_BILLED`, `ONLY_FINAL_EXAMS`,
  `ALREADY_ISSUED`, `FEE_CANCELLED`, `BEFORE_ENTRY`, `PLAN_NOT_MONTHLY`, `OUTSIDE_TERM`,
  `INSTALLMENT_CAP_REACHED`). **Los códigos no cambian**: aparecen en logs que soporte ya usa.
- El estado de cobranza solo cambia por transiciones válidas; cada cambio queda en un historial
  (quién/qué proceso, cuándo, por qué, con qué política de mora).

Criterios:
- Dado cualquier escenario existente de cargos, entonces el plan emite exactamente lo mismo y con los mismos códigos de decisión que antes.
- Dado una inscripción `WITHDRAWN_FOR_NONPAYMENT`, cuando cualquier proceso intenta cambiar su estado de cobranza, entonces `IllegalBillingStandingTransitionException` (es terminal).
- Dado una inscripción `SUSPENDED` que paga todo lo vencido, entonces pasa a `UP_TO_DATE`, queda una fila de historial y se publica `SuspensionLiftedEvent` una sola vez.
- Dado una inscripción `SUSPENDED` cuyo atraso baja por debajo del umbral sin pagar todo, entonces sigue `SUSPENDED` (comportamiento actual, `EnrollmentBillingComplianceRowProcessor.java:101-103`).

## Patrón de diseño usado

- **Specification / Policy + Composite + Chain of Responsibility** (reutiliza la base de 18.13 tal cual):
  `MonthlyChargePlanner` pasa a ser un **orquestador** de tres `PolicySet` en `billing/planning/policy`:

| `PolicySet` | Contexto | Políticas (en orden) |
|---|---|---|
| `EligibilityPolicies` | `ChargeContext` | `AcademicallyActivePolicy`, `NotSuspendedOrWithdrawnPolicy`, `StudyPlanNotCompletedPolicy`, `HasPaymentPlanPolicy` |
| `EnrollmentFeePolicies` | `EnrollmentFeeSlotContext` (ciclo + slot) | `EnrollmentFeeDuePolicy` (ventana, anticipación, catch-up), `NotBeforeEntryPolicy`, `PausedBillingPolicy`, `FinalExamsOnlyPolicy`, `NotAlreadyIssuedPolicy` |
| `RecurringFeePolicies` | `ChargeContext` | `NotBeforeEntryPolicy`, `MonthlyCadencePolicy` (con `UpfrontScopeExpiredPolicy` adentro: saca el `if` del cargador), `InstallmentInRangePolicy`, `PausedBillingPolicy`, `InstallmentCapPolicy`, `FinalExamsOnlyPolicy`, `NotAlreadyIssuedPolicy` |

  El orden replica el actual (el tope antes de solo finales, como `MonthlyChargePlanner.java:144-152`)
  para que los códigos coincidan. `FinalExamsOnlyPolicy` es **una** clase parametrizada por tipo de
  cargo y por alcance (planificador, gate de inscripción, mesas, certificados): reemplaza las dos
  copias. El gate (`EnrollmentFeeRequirementService`) pasa a `EnrollmentFeeGatePolicies`
  (`GateBlockingPolicy`, `ExemptionPolicy`, `EnrollmentFeeCoveragePolicy`, `SettledFeePolicy`) — la
  Specification `EnrollmentFeeCoverage` que 18.11 prometió y no existe.
- **State** para `BillingStanding`: tabla de transiciones con guardas que son los umbrales de la
  política de mora vigente.

| Desde | Evento | Hacia | Guarda |
|---|---|---|---|
| UP_TO_DATE | `recalculate` | OVERDUE | atraso > gracia |
| UP_TO_DATE, OVERDUE | `recalculate` | SUSPENDED | atraso > días de suspensión o vencidas ≥ cantidad |
| UP_TO_DATE, OVERDUE, SUSPENDED | `recalculate` | WITHDRAWN_FOR_NONPAYMENT | atraso > días de baja o vencidas ≥ cantidad |
| OVERDUE | `recalculate` / `paymentRegistered` | UP_TO_DATE | 0 vencidas |
| SUSPENDED | `paymentRegistered` / `recalculate` | UP_TO_DATE | 0 vencidas (pagó lo que debía al suspenderse; mientras está suspendido no se emite nada nuevo) |
| SUSPENDED | `closeAtTermEnd` | WITHDRAWN_FOR_NONPAYMENT | terminó el cuatrimestre (o el año, según configuración) en que se suspendió |
| WITHDRAWN_FOR_NONPAYMENT | cualquiera | — | **terminal** |

  `setBillingStanding` deja de ser público (`BillableEnrollment` expone solo `applyStandingTransition`
  llamado por `BillingStandingMachine`). Los tres escritores actuales llaman a la máquina.
- **Property-based testing** con jqwik (Q23): generadores de configuraciones válidas (builder de
  `YearBillingTerms`), cohortes, eventos y meses; el oráculo es `assertInvariants` de
  `AbstractChargeSequenceTest` (`:287`) más los invariantes de la máquina de estados.

## Diseño técnico

```
billing/planning/policy/   ChargeContext, EnrollmentFeeSlotContext, las políticas de la tabla, ChargePlanningPolicyConfiguration
billing/standing/          BillingStandingMachine, StandingTransition (enum de eventos), StandingFacts, BillingStandingChange (historial)
billing/gate/policy/       EnrollmentFeeGatePolicies y sus políticas
```

- `ChargePlan` se arma con los `PolicyVerdict` (cada veredicto se convierte en `PlanDecision` con el
  mismo número de paso y `code`).
- `ChargePlanningContextLoader` solo carga hechos (deja de decidir la vuelta a mensual).
- `RecurringFeeWindowService.canBeBilled` y `InvoiceGenerationService.isBillableProgramEnrollment` se borran;
  `CourseChargePlanner` (18.13) usa las mismas políticas con su contexto.
- Excepción nueva: `IllegalBillingStandingTransitionException` (409).
- ArchUnit: se reemplaza `billingStandingAllowlist` por `billingStandingChangesOnlyThroughMachine`
  (nadie fuera de `..billing.standing..` llama a `applyStandingTransition`) y se agrega
  `plannerDependsOnlyOnPolicies` (`MonthlyChargePlanner` y `CourseChargePlanner` solo dependen de
  `..policy..`, `..planning..` y `shared.domain`). ArchUnit no puede contar `if`: la garantía de
  "sin reglas sueltas" es esa dependencia más la revisión del PR.
- Observabilidad: el log del plan ya incluye las decisiones; se agrega el nombre de la política
  (`policy=InstallmentCapPolicy code=INSTALLMENT_CAP_REACHED`). Historial de estado de cobranza
  consultable por inscripción (`GET /program-enrollments/{id}/billing-standing-history`, ADMINISTRATIVO y DIRECTOR).

## Migración (número al abrir el PR)

```sql
create table billing_standing_history (
    id bigint generated by default as identity primary key,
    program_enrollment_id bigint references program_enrollment (id),
    course_enrollment_id bigint references course_enrollment (id),
    from_standing varchar(30) not null,
    to_standing varchar(30) not null,
    event varchar(30) not null,
    collections_policy_version_id bigint,
    reason varchar(500),
    occurred_at timestamp(6) not null,
    constraint ck_billing_standing_history_owner check ((program_enrollment_id is null) <> (course_enrollment_id is null))
);
create index ix_billing_standing_history_program on billing_standing_history (program_enrollment_id, occurred_at);
create index ix_billing_standing_history_course on billing_standing_history (course_enrollment_id, occurred_at);
```

`pom.xml`: `net.jqwik:jqwik` en scope `test` (versión estable vigente al implementar), si Q23 = sí.

## Tests

- **Unitarios por política** (tabla de casos con el borde exacto: tope = cuotas emitidas, mes de
  ingreso = mes del plan, ventana que cierra hoy, catch-up el día 5).
- **Equivalencia del planificador**: un test parametrizado que corre el planificador viejo (copiado
  al test como `LegacyMonthlyChargePlanner` solo durante el PR, se borra antes de mergear) y el nuevo
  sobre los mismos `ChargePlanningFacts` de todos los casos de `MonthlyChargePlannerTest` y exige
  cargos y decisiones idénticos. Es la red para "no cambia reglas".
- **Máquina de estado de cobranza**: producto estados × eventos (4 × 4), transiciones válidas e inválidas, terminal.
- **Integración con `MutableClock`**: gracia 5 / suspensión 30 / baja 90; factura vencida el 10-mar:
  15-mar `UP_TO_DATE`, 16-mar `OVERDUE`, 10-abr `SUSPENDED`, pago → `UP_TO_DATE` + evento una vez;
  sin pago y fin del cuatrimestre → `WITHDRAWN` + deuda condonada (`waive` de 18.13); intento de
  cambio posterior → 409. Mismo esquema con cantidades de facturas.
- **Propiedades (jqwik, Q23)**, semilla impresa, 200 casos por propiedad en CI, 2000 en el nocturno:
  P1 nunca más cuotas que el tope por año lectivo; P2 nunca dos matrículas por slot; P3 nunca
  `dueDate < fecha de emisión`; P4 nunca monedas mezcladas; P5 re-ejecutar el plan del mismo mes no
  emite nada; P6 ninguna versión de configuración aprobada cambia facturas ya emitidas; P7 secuencias
  aleatorias de eventos de factura nunca salen de la tabla de 18.13 y `Σ allocations ≤ amountDue`;
  P8 secuencias aleatorias de atraso y pagos nunca producen una transición de cobranza fuera de la tabla.
  P1–P6 corren contra el planificador puro (sin base), P7–P8 contra los agregados puros.

## Verificación

- `./mvnw clean verify` en verde; el test de equivalencia en verde antes de borrar el planificador viejo.
- `grep -rn "setBillingStanding" backend/src/main` → solo dentro de `billing/standing`.
- Comparar el log del plan de un mes en la base demo antes y después: mismos `code`.
- Reporte de QA.

## Preguntas para Gabriel

23. **Q23 — Dependencia jqwik.** (a) Agregarla (solo test); (b) generador casero con semilla como 18.12b S41/S42. **Recomiendo (a)**: reduce casos fallidos al mínimo (shrinking) y es estándar en JUnit 5.
24. **Q24 — Historial de estado de cobranza visible.** (a) Endpoint y sección en el legajo del alumno (pasa por `ux-advisor`); (b) solo en base y logs. **Recomiendo (a)** solo el endpoint en esta fase y la pantalla cuando se rediseñe el legajo.
25. **Q25 — Cursos.** El estado de cobranza de cursos usa los mismos umbrales. (a) La misma máquina para cursos y carreras; (b) solo carreras. **Recomiendo (a)**: `BillableEnrollment` ya es común a los dos.
