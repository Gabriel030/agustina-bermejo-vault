---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada, con preguntas abiertas
---

# Fase V2-12 — Simulación temporal (harness + escenarios) y propiedades jqwik

Parte de [[Plan de implementación - Base compartida]] (leer sus "Convenciones compartidas") y fase V2-12 de la [[Propuesta - Motor de facturación v2]] (tabla de fases). **Lectura obligatoria antes de implementar:** [[Estrategia de pruebas - Motor de facturación v2]] (§1 filas "Tiempo" y "Casos borde", §2 invariantes, §4 definición de hecho, §5 jqwik) y [[Fase V2-11 - Pipeline nocturno y emisión mensual]] (los jobs que esta fase dispara). Reemplaza y absorbe la parte b de la fase archivada [[Fase 18.12 - Simulación temporal del motor de cuotas]] (el catálogo S1–S42 y el diseño del harness se rescatan de ahí, reescritos sobre el modelo v2; sus I1–I16 se reemplazan por I-01…I-18). Decisiones: [[Registro de decisiones de facturación]] (las D-xxx de cada escenario van en las tablas de abajo). **Nunca se contradicen.**

Pedido de Gabriel (3-oct-2026, motor de cuotas "súper consistente"): tests de integración que simulan el paso del tiempo, más propiedades sobre invariantes. Esta fase **no cambia código de producción** salvo lo que un escenario exponga como bug (ver "Hallazgos" y Q12-6).

Código verificado en el worktree `da927a` (rama `feat/v2-04b1c-2b-receipt-front`, a 28-oct-2026) y contra la spec V2-11 (`origin/develop` `50f5bdc6`). Rutas de test relativas a `backend/src/test/java/com/red_escuela/backend/`.

**Valor que entrega:** cada vez que alguien toca emisión, cobro o mora, un escenario que recorre meses (y un generador de secuencias aleatorias) le dice en qué día y con qué cuenta se rompió una invariante, antes de que llegue a un alumno.

## Entregas

7 paquetes (≤100k cada uno). La suma (~615k) **supera los ~450k del Tablero** (la fila se escribió antes de partir y sin medir; ver Q12-1). Cada paquete entrega algo observable: un conjunto de escenarios en verde que se corre con un comando.

| # | Paquete | Qué se ve al mergear | ~tokens |
|---|---|---|---|
| 1 | **12-1** Harness: `Timeline`, `Scenario`, `Ledger`, invariantes por paso | Un escenario humo (alumno al día, 3 meses, jobs reales por su cron) pasa con los invariantes chequeados después de cada firma; reporte con la línea de tiempo | 90k |
| 2 | **12-2** Año lectivo base y calendario | Año completo marzo–diciembre sin atrasos, y los bordes de calendario (31→30, febrero 28/29, `TZ=UTC`, enero/febrero) | 75k |
| 3 | **12-3** Mora, suspensión y pagos tardíos | Alumno que paga tarde, se suspende, paga y sigue; recargos por día; comprobante en revisión; bordes exactos de fecha | 100k |
| 4 | **12-4** Bajas, cierre de ciclo y pago anual | Baja en mayo con deuda viva, baja al cierre de ciclo, reinscripción bloqueada, pago anual (pedido, pago, vencimiento, baja) | 90k |
| 5 | **12-5** Descuentos, becas, precios y configuración versionada | Beca desde la próxima cuota, promoción vs beca, cambio de precio el día de la emisión, dos años con cambio de configuración | 80k |
| 6 | **12-6** Robustez de los jobs: fallos, reintentos, servidor caído, modo REVIEW | Caída de la noche, falla de un alumno, reintento con backoff, doble nodo, borradores aprobados tarde | 85k |
| 7 | **12-7** Propiedades jqwik del motor y generador de secuencias | Propiedades de saldo, no-negativos e idempotencia de la noche sobre secuencias aleatorias; semilla impresa y reproducible | 95k |

## Depende de

| Paquete | Necesita | Estado al 28-oct |
|---|---|---|
| Todos | V2-11b (Tablero §1) con los jobs reales: `NightlyBillingJob`, `MonthlyInvoiceIssuanceJob`, `FailedInvoiceRetryJob` (nombres de la spec V2-11; hoy **no existen**: en develop están `InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService` y `MonthlyInstallmentIssuanceJob`) | Pendiente |
| 12-1 | Infra existente (ver "Contexto verificado"); V2-11a-2 para que la noche sea una sola | Infra ✅ |
| 12-2 | 12-1; V2-06 (plantilla del año, `IssuanceSettings`) ✅ | |
| 12-3 | 12-1; V2-09a/b/b2/c/d/e (vencimiento, recargo diario, pago tardío, estado, baja por mora) | 09a ✅, 09b2 ✅ (ver [[Fase V2-09b2 - Recargo por mora con tasa diaria]]), c/d/e pendientes |
| 12-4 | 12-1; V2-03 ✅, V2-08 (pago anual a demanda, 08a–08f), 11a-6b/6c | V2-08 pendiente |
| 12-5 | 12-1; V2-06 ✅, V2-07 (descuentos y becas, a–c2) | V2-07 pendiente en el Tablero |
| 12-6 | 12-1; 11b-2 (reintentos), 11b-4b (REVIEW rige, D-455), 11b-6 (vigía) | |
| 12-7 | 12-1; reutiliza generadores de V2-00a/V2-01 | |

**Orden:** 12-1 → (12-2 ∥ 12-3 ∥ 12-4 ∥ 12-5 ∥ 12-6) → 12-7. Los cinco del medio son independientes entre sí (cada uno toca sus clases de `simulation/`); se lanzan en cuanto mergea su dependencia de producción, con tope de 3 slots de Maven. 12-7 va último porque agrega al `BillingInvariantChecker` lo que los escenarios hayan mostrado que faltaba.

**Lo que esta fase completa:** la fila "Tiempo" de la Estrategia de pruebas (§1: "harness completo en V2-12"); el requisito de Gabriel del 3-oct (feedback "Motor de cuotas con tests temporales"); I-18 (eventos publicados) sobre recorridos largos; la nota de V2-11 "Queda sin resolver: V2-12 (línea de tiempo que dispara los jobs reales)".

**Queda sin resolver al terminar:** el seed demo (V2-13, reusa el `Fixtures` de 12-1), el escenario con pasarela real (V2-05 pausada, D-226), el harness sobre la UI (fuera de alcance).

## Contexto verificado

- **Reloj:** `shared/time/MutableClock.java` (singleton `INSTANCE`, `setInstant`/`setDate`/`setDateTime`/`advance`/`reset`, zona `ApplicationTimeZone.resolve()`); `shared/time/TestClockConfiguration.java` (perfil `test`, registra el bean `Clock`); `config/AbstractIntegrationTest.java:63-69` (`@AfterEach` resetea el reloj). 435 clases ya lo usan; `RawNowRule` prohíbe `now()` crudo.
- **Aislamiento de base:** `config/TestDatabaseIsolation.java` (extensión `AfterAllCallback`; snapshot de tablas sembradas en el esquema `test_baseline` y restauración; **ya cubre lo que la 18.12 archivada llamaba `DatabaseCleaner`**: no se escribe otro). Testcontainers `postgres:16-alpine` en `AbstractIntegrationTest`.
- **Invariantes:** `billing/invariant/BillingInvariantChecker.java` ya implementa, consultando SQL: I-01/I-02 (`accountBalanceEqualsCreditsMinusDebits`, `runningBalancesFollowTheEntrySequence`, líneas 257 y 267), saldo vs deuda (`:287`), I-03/I-04/I-09 (`invoicesAreNeverPartiallyAllocated :310`, `paidInvoicesAreCoveredByAllocationsOrCreditNotes :318`, `noDebtDisappearsWithoutADocument :353`), I-05/I-06/I-07/I-08/I-12/I-13/I-14/I-15/I-16/I-17 (líneas 51-197), I-11 (`lateFeesRespectTheRedefinedI11 :429`, `lateFeesCoverEveryChargeableDayAt :559`), reembolsos (`:221-249`), avisos (`:600-613`) y el agregador `assertAllBillingInvariantsHold` (`:647`). **No hay I-10** (comprobante en revisión nunca vencido) **ni I-18** (publicaciones de eventos pendientes) ni invariantes de la corrida nocturna/mensual (se agregan en 12-1 y 12-6).
- **Propiedades jqwik existentes** (puras, sin base): `shared/domain/MoneyProperties`, `NonNegativeMoneyProperties`, `PercentageProperties`, `MonetaryAdjustmentProperties`, `PropertySettings` (semilla fija `20261006`); `billing/account/domain/CurrentAccountBalanceProperties`, `StudentCurrentAccountOperationProperties`, `AllocationDomainProperties`, `AllocationSourcesProperties`, `OldestOverdueFirstAllocationStrategyProperties`; `billing/collections/domain/LateFeeAccrualProperties`, `LateFeeSettlementProperties`, `LateFeeWithdrawalCorrectionProperties`; `billing/payment/domain/NewestPaymentFirstRefundSplitterProperties`; `billing/invoice/domain/InvoiceAmountsProperties`, `InvoicePaymentStatusProperties`; `billing/invoice/operation/DiscountCandidateRankingProperties`. Generador de secuencias: `billing/account/domain/BillingOperationCommand.java` (`Kind`: emisión de factura, de ND, pago, NC, reversión, devolución; `sequences(maxSize)`). jqwik `1.9.3` en `pom.xml:37`, `tries` por defecto 200 (`junit-platform.properties`, propiedad `test.jqwik.tries`), 1000 en el perfil `exploration-nightly` (`pom.xml:333-343`).
- **Exploración con base (no jqwik):** `testsupport/ExplorationTier.java` (`PR`/`NIGHTLY`, `sequences(pr, nightly)`, `seed(owner, fixed)` que imprime la semilla en nightly) y `testsupport/SlowTest.java` (`@Tag("slow")` con motivo); ejemplo `billing/note/service/CancellationPropertiesIT.java` (secuencias aleatorias de emisiones, pagos, NC y cancelaciones contra Postgres con `BillingInvariantChecker`; `Random` con semilla). **No hay jqwik ejecutándose contra Spring/Postgres hoy** (no hay `jqwik-spring` en `pom.xml`): ver Q12-3.
- **Escenarios temporales existentes** (se reusan como fixtures de lectura, no se duplican): `billing/note/service/InvoiceCancellationIT`, `CreditNoteIssuingFlowIT`, `LateFeeUnderReviewOnWithdrawalCancellationIT`, `billing/reporting/service/CollectionsDailySnapshotIT`, `billing/operation/BillingOperationPipelineIntegrationTest` (usa `MutableClock.INSTANCE.setDate(...)` a 2031), `enrollment/service/EnrollmentWithdrawalSequencesIT`. Ninguno corre los jobs por su cron ni encadena meses: por eso no existe aún un test "año completo".
- **Jobs con `@Scheduled` en develop hoy** (candidatos de la línea de tiempo): `billing/service/InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`, `MonthlyInstallmentIssuanceJob`; `billing/configuration/service/ActivateDueConfigurationVersionsJob`; `billing/authorization/service/ExpireAuthorizationRequestsJob`; `billing/note/service/AdmissionApplicationExpiryJob`; `billing/payment/service/OverdueReceiptReviewAlertJob`, `IdempotencyRecordCleanupJob`; `billing/collections/operation/CollectionReminderPlanningJob`; `enrollment/service/CourseEnrollmentWaitlistExpiryJob`, `AdmissionEnrollmentStalledJob`; `shared/event/EventPublicationResubmissionJob`. Al mergear V2-11 los tres primeros pasan a `NightlyBillingJob`, `MonthlyInvoiceIssuanceJob` y `FailedInvoiceRetryJob` (D-449).
- **No existe** ningún directorio `simulation/`, ni `Timeline`, ni `Scenario`, ni `Ledger`.

## Decisiones propias de esta spec

Pendientes de confirmar por Gabriel solo las marcadas con Q; el resto son derivables de la Estrategia de pruebas y de V2-11.

| ID | Decisión | Motivo |
|---|---|---|
| DT-12-1 | `Timeline` **lee los `@Scheduled(cron, zone)` de los beans reales** (reflexión), calcula las firmas con `CronExpression.next` (zona `America/Argentina/Buenos_Aires`), pone el reloj en cada firma e invoca el método **sin argumentos del bean por su proxy** (el de ShedLock). No llama jobs por nombre ni pasa fechas a mano | Si alguien cambia el cron, quita la anotación o el ShedLock rompe la segunda ejecución, el escenario lo ve (V2-11 "Relojes": el cron no se prueba ejecutándolo sino parseándolo; acá se hace ambas cosas) |
| DT-12-2 | Los escenarios **no son `@Transactional`** y extienden `AbstractIntegrationTest` (aislamiento por `TestDatabaseIsolation`) | Los jobs usan `REQUIRES_NEW` y locks; un test transaccional da falsos positivos (`docs/context/testing.md`, Estrategia §0) |
| DT-12-3 | Todo cambio de estado en un escenario va por **los casos de uso reales** (registrar pago, baja, pedido de pago anual…), nunca por repositorios, salvo el alta del catálogo (fixture) | Un escenario que escribe tablas a mano no prueba el motor |
| DT-12-4 | Después de **cada verbo y de cada firma de job** corre `BillingInvariantChecker.assertAllBillingInvariantsHold()` (más los invariantes nuevos de esta fase). El mensaje de falla trae el reloj (`[2027-09-01T04:00-03:00 después de MonthlyInvoiceIssuanceJob.run]`) y el `Ledger` del alumno como tabla | Estrategia §2: "chequeo de invariantes después de cada paso" |
| DT-12-5 | Cada escenario afirma además **esperados explícitos** (`ledger.hasExactly(...)`: monto, tipo, período, vencimiento, estado) con números **calculados a mano en el PR**, nunca recalculados con el código de producción | Los invariantes dicen que nada está roto, no que la cuota sea la correcta |
| DT-12-6 | Dos granularidades de línea de tiempo: `DAILY` (todas las firmas de todos los días; insignia y ventanas de borde) y `SPARSE` (cron mensual y de emisión siempre; la noche solo los días 1, 2, 6, 11, 16, 21, 28 y el último de cada mes, más `alsoOn(date)`) | 365 días × 3 años × la noche es caro; los bordes de mora se prueban con `advanceDayByDay(from, to)` en ventanas de ±3 días |
| DT-12-7 | Cada test lleva `@Tag("D-xxx")` por cada decisión que verifica (Estrategia §0, lo exige `BillingDecisionCoverageTest`) y `@SlowTest(reason=…)`. Dónde corren en el CI: Q12-2 | Reglas generales vigentes |
| DT-12-8 | Las propiedades puras (sin base) van en jqwik con generadores compartidos; las que necesitan Postgres siguen el patrón de `CancellationPropertiesIT` (`ExplorationTier`, semilla impresa) **salvo que el spike de 12-1 demuestre que jqwik corre bien sobre el contexto de Spring** (Q12-3) | No hay jqwik+Spring hoy; no se agrega una dependencia sin decidirlo |
| DT-12-9 | Un escenario que **expone un bug** de producción se corrige en el mismo paquete si cabe en ≤20k tokens; si no, se deja `@Disabled("Q<n>/DT-…")` con el caso mínimo, se registra en "Deuda técnica y gaps de QA" y se avisa al orquestador (Q12-6) | Evita que un paquete de tests se convierta en un refactor de producción |

## Patrón de diseño usado

- **Harness (12-1): Builder fluido + Test Data Builder.** `Scenario` es un DSL que arma el catálogo (carrera, plantilla, cohortes, política de mora) y encadena verbos; `Fixtures` expone constructores con valores por defecto (carrera ARS, cuota 48.000,00, matrícula 60.000,00, 10 cuotas marzo–diciembre, tasa diaria 0,17 % = 81,60 por día sobre 48.000,00, D-330; **valores del fixture, no de producción**). Motivo: cada escenario declara solo lo que lo distingue.
- **`Timeline`: Template Method de la firma del job + Registry de jobs.** El registro se arma por reflexión sobre `@Scheduled`; el orden de empate entre jobs es el del scheduler (hora, luego nombre). Reutiliza `MutableClock` como único reloj (no se agrega otro).
- **`Ledger`: Read Model (CQRS de prueba).** Vista de solo lectura sobre SQL (facturas, líneas, notas, pagos, movimientos de cuenta) para afirmar sin pasar por las entidades; mismo criterio que `BillingInvariantChecker` ("por SQL, no por las entidades, para no heredar sus errores").
- **Invariantes: Specification por método**, ya vigente en `BillingInvariantChecker`; se **reutiliza tal cual** y solo se agregan métodos nuevos (I-10, I-18, invariantes de corrida). Un invariante nuevo se agrega en un solo lugar y todos los escenarios lo heredan.
- **Propiedades (12-7): Model-Based Testing.** Un modelo en memoria (saldo esperado, facturas por cargo) corre en paralelo con el sistema real y se comparan después de cada comando; los comandos se generan con `Arbitrary<List<…Command>>` y se extienden desde `BillingOperationCommand`. Motivo: el modelo es el oráculo independiente de la implementación.
- **Idempotencia de la noche:** propiedad "ejecutar dos veces = ejecutar una" (idempotencia como propiedad algebraica), no un patrón GoF.

## Diseño técnico

### Estructura nueva (`simulation/`, solo test)

```
simulation/
  SimulationTest.java            // meta-anotación: @SpringBootTest @ActiveProfiles("test") @Tag("simulation") @SlowTest
  AbstractSimulationTest.java    // extiende AbstractIntegrationTest; NO @Transactional
  Timeline.java                  // reloj + planificador de firmas (DT-12-1, DT-12-6)
  Scenario.java                  // DSL de verbos
  Ledger.java                    // read model por SQL
  Fixtures.java                  // catálogo por defecto
  SimulationInvariants.java      // BillingInvariantChecker + los nuevos, con el mensaje de falla enriquecido
  properties/                    // 12-7: modelo, comandos y propiedades
```

### Verbos del DSL (los que usan los paquetes)

`enrollStudent`, `enrollInCourse`, `advanceTo`, `advanceDayByDay(from, to)`, `advanceMonths`, `pay(...).everythingDue()` / `.amount(...)` / `.invoices(...)`, `payLate`, `uploadReceipt` / `approveReceipt` / `rejectReceipt`, `requestAnnualPayment` / `payAnnual`, `withdraw`, `reenroll`, `grantScholarship`, `redeemPromotion`, `registerPriceChange`, `changeConfigurationEffective(date)`, `approveDrafts(group)` / `discardDrafts`, y los de falla: `crashJobOn(date)`, `failRowOf(student)` (excepción inyectada con `@MockitoSpyBean` en el procesador de fila), `restartServerBetween(a, b)` (no dispara firmas entre `a` y `b`), `secondNodeFires(job)` (segundo hilo que dispara el mismo job). La suspensión **nunca se setea a mano**: se llega por mora.

### Invariantes que se agregan al checker (12-1 y 12-6)

| # | Invariante | Decisión | Paquete |
|---|---|---|---|
| I-10 | una factura `PAYMENT_UNDER_REVIEW` nunca está `OVERDUE` ni recibe recargo mientras siga en revisión | D-153, D-154 | 12-1 (el enunciado ya está en la Estrategia §2; falta el método) |
| I-18 | al terminar un escenario sin fallos inyectados, `IncompleteEventPublications` está vacío | D-178 | 12-1 |
| I-N1 | una sola `nightly_billing_run` por `business_date`; por corrida, candidatos = procesados + omitidos + fallidos | D-449, D-451 | 12-6 |
| I-N2 | a lo sumo una `monthly_invoice_run` real por período; cada ítem único por (corrida, tipo, inscripción); ninguna factura emitida por la corrida que no esté en un ítem `ISSUED` | D-160, D-449 | 12-6 |
| I-N3 | `attempts ≤ maxRetryAttempts` en todo ítem y `next_retry_at` dentro de la ventana configurada | D-160 | 12-6 |
| I-N4 | ninguna lectura de corridas toca `batch_execution_log` (ya es test de V2-11 a10; acá solo se confirma que sigue) | D-356 | 12-6 |

(Nombres y columnas de I-N* según las tablas de V2-11, "Tablas (migraciones M-1…M-4)"; se ajustan al implementar.)

### Reporte

Cada escenario escribe su línea de tiempo (cuándo corrió qué job, qué emitió, contadores) en el reporte de surefire, y `Scenario` imprime el `Ledger` del alumno afectado al fallar.

## Hallazgos que la fase probablemente expone (a confirmar al correr, ninguno es afirmación)

- Momento de las bajas al mover `closeFinishedCycles()` a la noche (DT-11-6, D-450): escenario 12-4.
- Interacción emisión del día 1 con la noche del mismo día si la noche falló (D-448): 12-6.
- Recargo y vencimiento cuando el día 31 emite y el mes siguiente tiene 30/28/29 días: 12-2.
- Cualquier invariante que hoy solo se verifica en pruebas aisladas (I-11 completitud) y no en recorridos largos: 12-3.

## Tests (Definition of Ready: casos concretos por paquete)

Niveles: U = unitario, P = propiedad jqwik, IT = integración con Postgres, C = concurrencia con hilos reales, S = simulación (IT con `Timeline`). Todo reloj con `MutableClock`. Los esperados numéricos se calculan **a mano en el PR** (DT-12-5); acá se da la forma. Todos se corren también con `TZ=UTC` los de fecha (Estrategia §1, "Casos borde").

Fixture común, salvo que el escenario diga otra cosa: Fixtures de 12-1 (ver Patrón de diseño). Cuatrimestres del fixture: marzo–julio y agosto–diciembre (**supuesto de fixture, ajustable al implementar**; no es una regla de negocio).

### 12-1 Harness
| # | Test (nombre en inglés) | Escenario | Esperado | D-xxx | Nivel |
|---|---|---|---|---|---|
| a1 | `timelineReadsCronFromRealJobBeans` | `Timeline` sobre los beans reales | las firmas calculadas coinciden con las anotaciones; si se cambia el cron de un job de prueba, cambia la firma | D-160, D-449 | U/IT |
| a2 | `timelineOrdersTiesByHourThenName` | dos jobs a la misma hora | orden estable (hora, nombre) | D-449 | U |
| a3 | `timelineSkipsNoSignatureBetweenRestartBounds` | `restartServerBetween` | ninguna firma entre `a` y `b`; la siguiente corre | D-055 | U |
| a4 | `sparseModeRunsMonthlyJobEveryTimeAndDailyJobOnListedDays` | `SPARSE` marzo–abril | firmas esperadas literales | — | U |
| a5 | `invariantFailureMessageCarriesClockAndLedger` | invariante forzada a fallar | el mensaje trae reloj y tabla del `Ledger` | — | U |
| a6 | `smokeThreeMonthsOnTimeStudentKeepsAllInvariants` | alumno al día, 1/3 → 1/6, paga cada cuota el día 5 | 3 cuotas + matrícula; ledger exacto; invariantes verdes tras cada firma | D-001, D-021, D-099 | S |
| a7 | `scenarioChangesStateOnlyThroughUseCases` | ArchUnit sobre `simulation/` | `Scenario` no depende de repositorios fuera de `Fixtures` | — | U |
| a8 | `invariantI10DetectsOverdueInvoiceUnderReview` | dato corrupto sembrado | falla I-10 con la factura | D-153, D-154 | IT |
| a9 | `invariantI18DetectsPendingEventPublication` | publicación pendiente | falla I-18 | D-178 | IT |
| a10 | `databaseIsRestoredBetweenScenarios` | dos escenarios seguidos | el segundo no ve filas del primero ni del reloj | — | IT |
| a11 | `spikeJqwikOverSpringContext` | spike del Q12-3 | decisión documentada (viable / no); sin código de producción | — | IT |

### 12-2 Año lectivo base y calendario
| # | Test | Escenario | Esperado | D-xxx | Nivel |
|---|---|---|---|---|---|
| b1 | `fullSchoolYearOnTimeEmitsTenInstallmentsAndNoneInJanuaryOrFebruary` | alumno al día, 1/2/2027 → 31/1/2028, `DAILY` en marzo y diciembre, `SPARSE` el resto | 10 cuotas (2027-03…2027-12), 1 matrícula del año siguiente en febrero 2028 solo si el fixture la emite; cero cuotas en ene/feb | D-001, D-034, D-009 | S |
| b2 | `installmentCountNeverExceedsTemplateWhenJobFiresRepeatedly` | el cron del día 1 disparado dos veces cada mes | una factura por cargo | D-021, D-034, D-009 | S |
| b3 | `issuanceOnThe31stDueDateIsIssueDatePlusConfiguredDays` | emisión el 31/3 (fixture con día de emisión configurable si V2-11 lo permite; si no, se prueba el cálculo de vencimiento con emisión de recuperación el 31) | vencimiento = emisión real + N días, nunca anterior | D-057, D-025 | S |
| b4 | `februaryOf2028HasTwentyNineDaysInDueDateAndLateFeeCounting` | factura con vencimiento en febrero bisiesto, impaga | días de recargo contados con 29 días | D-330, D-332 | S |
| b5 | `februaryOf2027HasTwentyEightDays` | idem 2027 | 28 días | D-330, D-332 | S |
| b6 | `nightRunAt0030LocalWithJvmInUtcUsesLocalBusinessDate` | `TZ=UTC`, corrida a las 03:00 local | `business_date` = día local, no UTC | D-449 | S |
| b7 | `enrollmentFeeInReenrollmentMonthBelongsToTheStartingSchoolYear` | febrero antes del año lectivo | matrícula del año que empieza | D-001, D-009 | S |
| b8 | `tuitionAndEnrollmentFeeOfTheSameMonthAreBothIssued` | mes de ingreso | ambas facturas, una por cargo | D-021 | S |
| b9 | `studentWithCareerCourseAndLooseChargeKeepsOneAccountBalance` | carrera + curso + cargo suelto, misma persona y moneda | una cuenta; saldo = Σ créditos − Σ débitos | D-144, D-145, D-242 | S |
| b10 | `usdAndArsInTheSamePersonKeepSeparateAccounts` | cuota en ARS y curso en USD | dos cuentas; ninguna imputación cruza moneda | D-097 (Estrategia §1), D-144 | S |
| b11 | `secondYearUsesItsOwnTemplate` | 2027 con 10 cuotas, 2028 con 9 | cada año su cantidad | D-002 | S |
| b12 | `latePayerOfAnAcademicYearAlreadyClosedKeepsItsDebt` | repitente con cuotas del año anterior impagas | la deuda sigue; no se emiten cuotas del año cerrado (**regla a confirmar, Q12-4b**) | D-142 | S |

### 12-3 Mora, suspensión y pagos tardíos
| # | Test | Escenario | Esperado | D-xxx | Nivel |
|---|---|---|---|---|---|
| c1 | `installmentBecomesOverdueTheDayAfterDueDatePlusRuleOfTheDay` | cuota 1/3 con vencimiento 11/3, `advanceDayByDay` ±3 días del borde | `PENDING` hasta el borde exacto de V2-09a y `OVERDUE` el día siguiente | D-146, D-288 | S |
| c2 | `lateFeeIsDailyFromOriginalDueDateWhenPaidAfterGrace` | paga pasada la gracia | ND final por los días desde el vencimiento original × tasa × precio final (calculado a mano) | D-330, D-331, D-297 | S |
| c3 | `noLateFeeWhenPaidInsideGrace` | paga dentro de la gracia | cero ND | D-331 | S |
| c4 | `monthEndClosingEmitsOneDebitNotePerOriginAndMonth` | cuota impaga que cruza fin de mes | una ND por origen y mes; I-11 verde | D-332 | S |
| c5 | `latePaymentAfterClosingNoteEmitsFinalNoteForRemainingDays` | paga el 3 del mes siguiente | ND del cierre + ND final por los días hasta el pago | D-332, D-379 | S |
| c6 | `lateFeeIsNeverChargedOnDebitNotesNorLooseCharges` | ND impaga y cargo suelto | sin recargo sobre ellas | D-289, D-149, D-242 | S |
| c7 | `unpaidLateFeeDoesNotSuspend` | solo el recargo impago | inscripción sigue activa | D-061, D-241 | S |
| c8 | `unpaidInstallmentAtMonthEndSuspendsByDefaultThreshold` | cuota impaga al fin de mes | `SUSPENDED` en el día que define V2-09d; ninguna factura nueva en la suspensión | D-241, D-306, D-066, D-147 | S |
| c9 | `payingWhatWasDueAtSuspensionLiftsIt` | paga lo vencido (incluye ND) | suspensión levantada; vuelve a recibir cuotas desde el mes siguiente; meses suspendidos no se emiten | D-066, D-241, D-292 | S |
| c10 | `receiptUploadedUntilDueDateKeepsInvoiceUnderReviewAndNotOverdue` | comprobante subido el día del vencimiento, aprobado a los 3 días | I-10 verde todos los días; sin recargo; pago a tiempo | D-153, D-154, D-243, D-320 | S |
| c11 | `receiptUploadedAfterDueDateDoesNotCountAsOnTime` | subido un día tarde | recargo corre igual | D-186, D-243 | S |
| c12 | `rejectedReceiptReturnsInvoiceToOverdueWithOriginalDueDate` | comprobante rechazado | vuelve a vencida con su vencimiento original y su recargo | D-263 | S |
| c13 | `approvedLateReceiptCancelsLateFeesIssuedAfterUploadDate` | recargos emitidos antes de aprobar | anulados con NC los emitidos después de la subida; los anteriores quedan | D-290, D-291, D-243 | S |
| c14 | `overpaymentBecomesCreditAndPaysOldestOverdueFirst` | paga de más | saldo a favor imputado a la más vencida; sin deuda, espera a la próxima factura | D-134, D-139, D-089 | S |
| c15 | `insufficientPaymentStaysAsUnallocatedCredit` | paga menos que la más vencida | factura sigue impaga; el crédito queda sin imputar; no hay parciales | D-139, D-136 | S |
| c16 | `latePayerSuspendedPaysAndContinuesForTheWholeYear` | insignia: marzo–diciembre, atrasa en abril, se suspende, paga en mayo, sigue | ledger exacto mes por mes; todas las invariantes | D-066, D-241, D-330, D-332 | S |
| c17 | `nightRunTwiceOnTheSameDayDoesNotDuplicateLateFees` | dos disparos el mismo día | I-11 verde; una ND por origen/mes | D-332, D-449 | S/C |

### 12-4 Bajas, cierre de ciclo y pago anual
| # | Test | Escenario | Esperado | D-xxx | Nivel |
|---|---|---|---|---|---|
| d1 | `voluntaryWithdrawalInMayKeepsIssuedDebtAndStopsNewInstallments` | baja registrada el 12/5 con la cuota de mayo emitida | la deuda emitida queda viva; no se emiten junio en adelante; sin acreditaciones | D-310, D-142, D-296 | S |
| d2 | `withdrawalCancelsLaterIssuedUnpaidInstallmentsWithDirectorApprovedCreditNote` | cuotas posteriores ya emitidas e impagas | pedido de NC; al aprobar se cancelan solo las posteriores | D-204, D-165 | S |
| d3 | `lateFeeFreezesOnWithdrawalDate` | baja con cuota vencida | sin recargos con fecha posterior a la baja | D-148, D-293 | S |
| d4 | `suspendedEnrollmentIsWithdrawnAtTermEndWithLiveDebt` | suspendida en abril, cierre del cuatrimestre | baja por mora al cierre; deuda viva | D-147, D-450, D-142 | S |
| d5 | `termEndWithdrawalRunsEveryNightAndIsIdempotent` | noche del cierre ejecutada dos veces | una sola baja | D-450 | S |
| d6 | `reenrollmentIsBlockedWhileWithdrawnEnrollmentHasLiveDebt` | reinscripción con deuda | bloqueada; con deuda de un pedido pendiente también | D-142, D-251, D-314 | S |
| d7 | `nextYearUnpaidEnrollmentFeeIsCancelledAutomaticallyOnWithdrawalBeforeCycleStart` | baja antes del inicio del ciclo | NC automática | D-300, D-312 | S |
| d8 | `annualPaymentOfferedOnlyBeforeLimitDateAndWithoutOverdueDebtOrScholarship` | consulta antes/después de la fecha límite; con vencida; con beca | solo antes, sin deuda ni beca | D-156, D-152, D-130, D-302 | S |
| d9 | `annualRequestPaidInTimeIssuesOneAnnualInvoiceAndStopsMonthlyInstallments` | pedido y pago dentro del plazo | una factura anual; la noche/emisión no emite cuotas mensuales | D-168, D-158 | S |
| d10 | `annualRequestWithExpiredDeadlineNeverCreatesDebt` | plazo vencido sin pago | el pedido vence; ninguna deuda; sigue mensual | D-155, D-131 (V2-08) | S |
| d11 | `annualPaidStudentWithdrawsInMayGetsNothingBack` | pago anual, baja en mayo | sin devolución ni crédito | D-236, D-296 | S |
| d12 | `annualWithdrawalWithCreditNoteForRemainingMonthsWhenInvoiceUnpaid` | anual emitida e impaga, baja | NC por los renglones de los meses no cursados, con aprobación | D-248 | S |
| d13 | `annualPaymentExpiryStepRunsInTheNight` | paso de vencimiento del pago anual (11a-6c) | el pedido vencido se cierra en la noche del día siguiente al plazo | D-155, D-449 | S |
| d14 | `annualInvoiceUnderReviewReceiptDoesNotBlockWithdrawalOtherInvoices` | comprobante anual en revisión + baja | queda fuera de la baja hasta decidir | D-311 | S |
| d15 | `scholarshipHolderIsNotOfferedAnnualAndAnnualHolderIsNotGrantedScholarship` | ambos órdenes | espejo | D-130, D-158, D-302 | S |

(D-155 está `vigente` en el Registro. D-044 está `reemplazada por D-131 y D-132`, por eso se usa D-131, que la spec V2-08 cita en el pedido del año pero que no verifiqué fila por fila: confirmar contra el Registro antes de poner el `@Tag`.)

### 12-5 Descuentos, becas, precios y configuración versionada
| # | Test | Escenario | Esperado | D-xxx | Nivel |
|---|---|---|---|---|---|
| e1 | `scholarshipAppliesOnlyFromNextInstallmentToIssue` | beca otorgada el 15/4 | abril intacta; mayo con beca; sin NC retroactiva | D-238, D-284 | S |
| e2 | `hundredPercentScholarshipEmitsZeroInvoicePaidAutomatically` | beca 100 % | factura $0 `PAID`; línea informativa en el extracto | D-150, D-193 | S |
| e3 | `scholarshipRangeLosingMonthIsLostWithoutShifting` | beca por rango y una promoción mejor en un mes | ese mes se pierde, no se corre | D-282 | S |
| e4 | `mostFavorableDiscountWinsPerLine` | beca vs. promoción por renglón | gana la de menor precio final; empate por reglas | D-295, D-301, D-323 | S |
| e5 | `discountOnlyAppliesToItsInvoiceType` | descuento de cuota no baja la matrícula | sin cruce | D-129 | S |
| e6 | `lateFeeIsComputedOnFinalPriceNotOnListPrice` | cuota con descuento, impaga | recargo sobre precio final | D-297, D-151 | S |
| e7 | `priceIncreaseOnDayThreeDoesNotChangeInstallmentsAlreadyIssuedOnDayOne` | aumento el 3/10 | octubre con precio del 1/10; noviembre con el nuevo | D-035, D-161, D-054 | S |
| e8 | `priceChangeOnTheSameDayOfIssuanceFollowsTheRuleOfTheDay` | cambio de precio el 1/10 antes y después de la corrida | según D-161 (precio del día 1) | D-161, D-035 | S |
| e9 | `twoYearsWithConfigurationChangeKeepEachDueInvoiceOnItsVersion` | cambio de tasa de mora vigente desde junio 2027, mora que cruza junio | cada cuota atrasada sigue con la regla que tenía al vencer | D-182, D-288 | S |
| e10 | `configurationVersionBecomesEffectiveAtItsDateViaJob` | `ActivateDueConfigurationVersionsJob` | versión `SCHEDULED` → `EFFECTIVE` en la firma; nunca con fecha pasada | D-111, D-180 | S |
| e11 | `paidDiscountedInstallmentCancelledByCreditNoteReturnsDiscountConsumption` | cancelación de cuota con promoción de cupo | el consumo vuelve; reemitida con el mismo descuento | D-286, D-304 | S |
| e12 | `scholarshipRevokedOnlyForwardFromNextInstallment` | revocación | solo hacia adelante | D-284 | S |

### 12-6 Robustez de los jobs: fallos, reintentos, servidor caído, REVIEW
| # | Test | Escenario | Esperado | D-xxx | Nivel |
|---|---|---|---|---|---|
| f1 | `studentRowFailureOnFirstOfMonthDoesNotStopOthersAndRetriesAtSixAm` | `failRowOf(x)` el 1/10 | 49 emitidas, 1 fallida; a las 06:00 se emite sin duplicar; precio del 1/10 | D-160, D-054, D-161 | S |
| f2 | `retryBackoffFollowsConfiguredHoursAndExhaustsAfterMaxAttempts` | falla permanente | intentos con backoff; al tope `RETRIES_EXHAUSTED` y el job no lo toma | D-160 | S |
| f3 | `retryAfterPriceIncreaseUsesFirstDayPriceAndDueDateFromRealIssueDate` | aumento el 3/10, reintento el 4/10 | precio del 1/10; vence el 14/10 | D-054, D-057, D-181 | S |
| f4 | `serverDownAtThreeAmOnTheFirstStillIssuesOnceNightRunsOrFailsClearly` | `crashJobOn(1/10)` | la emisión no corre sin noche completa; vigía alerta al director; emisión manual con simulación | D-055, D-448 | S |
| f5 | `nightWithFailedStepStillLetsMonthlyIssuanceRunAndMarksAffectedStudentsPreviousStepFailed` | un paso falla el día 1 | los demás se emiten; el afectado queda reintentable | D-448 | S |
| f6 | `twoNodesFiringTheNightlyJobProduceOneRun` | `secondNodeFires` | una `nightly_billing_run`; sin datos duplicados | D-449 | C |
| f7 | `twoNodesFiringMonthlyIssuanceProduceOneRealRunAndNoDuplicateInvoices` | idem mensual | una corrida real; cero facturas duplicadas | D-160, D-449 | C |
| f8 | `retryAndOnDemandIssuanceOfTheSameChargeProduceOneInvoice` | reintento vs. emisión manual | una factura; perdedor `ALREADY_ISSUED` | D-021, D-009 | C |
| f9 | `issuanceOnDayTwoDoesNotEmitFromTheCron` | cron el 2/10 | no emite (sin ventana 1–5) | D-160 | S |
| f10 | `lateEnrolledStudentGetsAlreadyIssuedItemNotDuplicate` | alta tardía el 5/10 | `ALREADY_ISSUED` o emisión única según regla | D-021 | S |
| f11 | `reviewModeLeavesDraftsAndApprovalIssuesWithFirstOfMonthPrice` | modo REVIEW, aprobación el 8/10 con aumento el 3/10 | precio del 1/10; vence 8/10 + N | D-052, D-181, D-222, D-455 | S |
| f12 | `discardedDraftReturnsDiscountConsumptionAndAllowsReissue` | descarte con motivo | consumo devuelto | D-222, D-286 | S |
| f13 | `unapprovedDraftsAreNeverIssuedByAnyJob` | 30 días sin aprobar | siguen borradores; alerta día 5 y luego días hábiles | D-452 | S |
| f14 | `eventListenerFailureIsRetriedByResubmissionJobAndI18HoldsAtTheEnd` | listener falla una vez | `EventPublicationResubmissionJob` reintenta; sin duplicar notificaciones | D-178, D-183 | S |
| f15 | `nightRunStaysInsideLockOrderUnderConcurrentPayment` | pago y noche de la misma inscripción a la vez, 30 ejecuciones | sin deadlock ni 500 | DT-11-4 (V2-11) | C |
| f16 | `nightlyAndMonthlyInvariantsHold` | I-N1…I-N4 en todos los escenarios de este paquete | verdes | D-356, D-451 | S |

### 12-7 Propiedades jqwik
Todas con `@Tag("D-xxx")`; PR: `tries` bajo + semilla fija; nocturno: `tries` alto + semilla aleatoria impresa (`ExplorationTier` / perfil `exploration-nightly`). Si falla, el contraejemplo mínimo se convierte en escenario regresivo con nombre en `simulation/`.

| # | Test | Propiedad | D-xxx | Nivel |
|---|---|---|---|---|
| p1 | `accountBalanceEqualsCreditsMinusDebitsAfterAnyTimedSequence` | para cualquier secuencia de {emitir, pagar, pagar de más, NC, reversión, devolución, avanzar N días, correr la noche, correr la emisión}, saldo de cada cuenta = Σ créditos − Σ débitos y el saldo corrido sigue la secuencia | D-144 | P/IT |
| p2 | `noMoneyAmountIsEverNegativeAfterAnySequence` | ningún monto persistido < 0 (renglones, descuentos, movimientos, pagos, notas) | D-075, D-171 | P/IT |
| p3 | `nightlyRunIsIdempotentForAnyStateAndDate` | correr la noche dos veces seguidas el mismo día deja la base igual (mismas filas de facturas, notas, movimientos y estados; `nightly_billing_run` sin duplicar) | D-449, D-332, D-451 | P/IT |
| p4 | `monthlyIssuanceIsIdempotentForAnyStateAndMonth` | dos disparos = uno; a lo sumo una factura viva por `charge_key` | D-160, D-021, D-009 | P/IT |
| p5 | `everyPaidInvoiceIsCoveredByAllocationsOrCreditNotesAndNoDebtDisappears` | I-03, I-04, I-09 tras cada comando | D-136, D-142, D-165 | P/IT |
| p6 | `paymentStatusStoredEqualsRecomputedAfterAnySequence` | I-08 | D-165 | P/IT |
| p7 | `lateFeesNeverDuplicateDaysNorExceedFreezeDate` | I-11 con retrasos y bajas aleatorias | D-330, D-332, D-148, D-380 | P/IT |
| p8 | `invoiceTotalEqualsLinesMinusDiscountsRoundedPerLine` | I-07 con precios y descuentos aleatorios (parte pura, sin base) | D-099, D-295 | P |
| p9 | `suspendedEnrollmentReceivesNoNewInvoicesWhateverTheSequence` | I-16 | D-066 | P/IT |
| p10 | `generativeThreeYearSimulationKeepsAllInvariants` | 12 alumnos (carrera/curso, ARS/USD), 3 años, eventos aleatorios (pago, pago tarde, baja, reinscripción, beca, cambio de precio, caída de job); solo chequea invariantes | D-144, D-142, D-160 | P/IT |
| p11 | `shrunkCounterexampleReplaysFromSeed` | el contraejemplo se reproduce con la semilla impresa | — | U |

## Observabilidad

Es infraestructura de prueba: no agrega logs de producción. Lo que sí deja: (1) línea de tiempo por escenario en el reporte de surefire; (2) mensaje de falla con reloj + `Ledger`; (3) semilla impresa en cada propiedad y en el generador (nunca se pierde un contraejemplo); (4) `TestDatabaseIsolation` ya imprime el tiempo de restauración.

## Fuera de alcance

Pasarela real (V2-05 pausada, D-226); AFIP/CAE; UI y Playwright; migrar los ITs existentes a `Timeline` (se reusan como están); seed demo (V2-13); rendimiento (k6); PIT sobre `simulation/` (no entra a PIT: son pruebas, no dominio puro).

## Partición en paquetes y orden

12-1 primero (un solo agente; define la API del DSL que usan los demás). Luego 12-2…12-6 en paralelo con hasta 3 slots de Maven; 12-7 al final. **Sin migraciones** (solo test). **Mismo agente** para correcciones del PR de cada paquete. Cada paquete: PR contra `develop` desde rama propia, CI local completa antes de abrir.

## Verificación

1. `./mvnw clean verify` (con y sin `TZ=UTC`) y, para el paquete, los escenarios con `-Dtest=…Simulation*`; ver cuánto tardan y registrarlo en el PR.
2. Cada escenario: probar que **falla** si se rompe a propósito la regla que verifica (mutación manual de 1 línea de producción en una copia) y que el mensaje dice día y alumno.
3. `BillingDecisionCoverageTest` verde; las D-xxx de cada tabla con su `@Tag`.
4. 12-7: correr una vez en nocturno (`-Dtest.exploration=nightly`, `-P exploration-nightly`) y adjuntar semilla y cantidad de ejecuciones.
5. Reporte de QA y gaps a "Deuda técnica y gaps de QA" (regla de fase).

## Definición de hecho (además de §4 de la Estrategia de pruebas)

- Tabla de tests del paquete implementada, incluidos los C con hilos reales.
- Esperados numéricos calculados a mano y comentados **en la descripción del PR**, no en el código (regla: cero comentarios en código nuevo).
- Los invariantes corren después de cada verbo y firma en todos los escenarios del paquete.
- Sin comentarios ni javadoc; identificadores y nombres de test en inglés; sin `LocalDate.now()` sin reloj.
- Bugs expuestos: resueltos o registrados según DT-12-9.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Tiempo de ejecución de los escenarios | `SPARSE` por defecto, `DAILY` solo en insignia y ventanas de borde; mediciones reales en 12-1 (Q12-2) |
| Escenarios frágiles por datos del fixture que cambian | `Fixtures` único y versionado; el esperado se define por regla, no por dato incidental |
| Nombres de jobs de V2-11 no definitivos | `Timeline` descubre por anotación; los paquetes que los nombran se ajustan al mergear 11b |
| jqwik sobre Postgres lento o inviable | spike en 12-1 (a11); respaldo: patrón `ExplorationTier` con `Random` (DT-12-8) |
| Un escenario expone una regla sin definir | no se inventa: `@Disabled("Q<n>")` + pregunta (Q12-4) |
| V2-07 / V2-08 no mergean antes | 12-4 y 12-5 esperan; el resto avanza |

## Preguntas para Gabriel

1. **Q12-1 Presupuesto.** El Tablero dice ~450k para V2-12; esta partición suma ~615k (7 paquetes), misma deriva que V2-11 (×1,5 sobre el esqueleto). ¿Actualizo el Tablero a ~615k o recorto (por ejemplo, 12-5 y la mitad de 12-3 a una segunda ronda)? *No decidí por vos; si recortás, el orden de corte natural es 12-5, luego 12-4.*
2. **Q12-2 Dónde corren en el CI.** Los escenarios `DAILY` y las propiedades con base son lentos. Opciones: (a) todo en `mvn verify` local y en CI de PR; (b) en PR solo el escenario insignia de cada paquete y 1 semilla fija, y el resto en el nocturno/local; (c) todo solo nocturno. Hoy GitHub no arranca jobs (memoria del 9-oct) y la CI local es el filtro. *Recomendación: (b); lo confirmo con la medición de 12-1.*
3. **Q12-3 jqwik contra Postgres.** No hay `jqwik-spring` en el `pom.xml` y los tests con base existentes usan `Random` + `ExplorationTier`. Opciones: (a) jqwik para generar y reducir (shrinking) secuencias, ejecutando contra el contexto de Spring (hay que agregar una dependencia o un titular estático; spike en 12-1); (b) mantener `Random` + `ExplorationTier` para lo que toca base y jqwik solo para lo puro. *Recomendación: intentar (a) en el spike por el shrinking, con (b) como respaldo; ¿OK agregar una dependencia de test si hace falta?*
4. **Q12-4 Reglas que no pude derivar del Registro.** No inventé respuesta; los escenarios correspondientes quedan `@Disabled("Q12-4x")` hasta que decidas: (a) alta a mitad de año: ¿se emite la cuota del mes en curso y desde qué día (hay regla para la matrícula, D-021, no encontré una para cuotas)? (b) repitente con cuotas de un año ya cerrado (12-2 b12): ¿se emiten, se anulan, o se mantiene solo la deuda? (c) reinscripción en el mismo año tras baja voluntaria sin deuda: ¿permitida de inmediato? (D-251 dice que volver es una inscripción nueva; no vi ventana mínima). (d) emisión un día 31: ¿el vencimiento "N días" cuenta días corridos o hábiles? (D-057 dice días; D-321 usa hábiles solo para comprobantes).
5. **Q12-5 Valores del fixture.** ¿Los uso tal cual (cuota 48.000,00; matrícula 60.000,00 ilustrativa; tasa diaria 0,17 %; gracia 5 días; vencimiento a 10 días; cuatrimestres marzo–julio y agosto–diciembre) o querés otros? La matrícula del archivo anterior se marcó "ilustrativa" y el monto real era decisión abierta.
6. **Q12-6 Qué hacer cuando un escenario encuentra un bug.** DT-12-9 propone: arreglarlo en el mismo PR si cabe en ≤20k tokens y, si no, `@Disabled` + Deuda técnica + aviso. Alternativa: un paquete aparte de correcciones. *Recomendación: la de DT-12-9 (valor por PR, sin paquetes de solo corrección).*
7. **Q12-7 D-xxx a verificar.** Para el pago anual (12-4) verifiqué D-155 (vigente) y descarté D-044 (reemplazada por D-131/D-132); D-131 y D-132 no las leí completas. Las D-xxx de las tablas salen de filas del Registro leídas con grep acotado (no todas completas): el implementador confirma cada `@Tag` contra la fila real. ¿Querés una pasada de verificación mía de todas antes de dar la spec por cerrada?
8. **Q12-8 Alcance de "pago anual" en la simulación.** Con la pasarela apagada (D-226) el pago anual se simula con transferencia + comprobante aprobado (D-254). ¿Alcanza, o querés además un escenario con pago "iniciado" por pasarela con respuesta simulada (puerto de V2-04)?
