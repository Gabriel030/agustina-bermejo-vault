---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada, con preguntas abiertas
---

> [!warning] Archivada (7-oct-2026): parte a (reloj inyectable) mergeada; parte b (simulación temporal) absorbida por V2-12; las preguntas Q1–Q15 están en el Registro. Vigente: [[Propuesta - Motor de facturación v2]], [[Estrategia de pruebas - Motor de facturación v2]]

# Fase 18.12 — Simulación temporal del motor de cuotas

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones compartidas".
Pedido de Gabriel del 3 de octubre de 2026: "el motor de cuotas tiene que ser súper consistente;
tenemos que usar muchos tests de integración que prueben todos los casos borde, analizando el
pasaje del tiempo y cómo van cambiando los estados o creándose cuotas en diferentes momentos
del año."

No cambia reglas de negocio. Tiene **dos entregas** con PR propio:

| Entrega | Qué es | Riesgo |
|---|---|---|
| **18.12a** Reloj inyectable | `java.time.Clock` por constructor en billing, enrollment, graduation y los jobs. Cero cambio de comportamiento | Mecánico, ancho (~80 llamadas) |
| **18.12b** Harness y escenarios | Clase base de simulación, DSL, invariantes, ~42 escenarios, perfil Maven y job de CI | Nuevo código de test, no toca `main` salvo por los hallazgos |

## Decisiones de Gabriel (3 de octubre de 2026)

- **Q14 resuelta (versión final):** el job corre del día 1 al 5 (el 1 emite, del 2 al 5 completa faltantes, fuera de la ventana no emite) y el alta tardía y la reactivación emiten en la misma operación (implementado en 18.11). Se descartó el job diario por riesgo.

## Depende de

- [[Fase 18.10 - Emisión mensual de cuotas]] mergeada (PR #148). Todo lo que sigue se leyó en
  `origin/refactor/fase-18.10-monthly-installments` en el commit `8ee8ce8`. **Esa rama no
  contiene todavía la segunda matrícula opcional** (`grep secondEnrollmentFee` no encuentra nada),
  así que hay que revalidar todo contra el tip real del PR antes de empezar.
- [[Fase 18.11 - Matrícula como requisito de inscripción]] cambia la emisión de `ENROLLMENT_FEE`
  (corrige el bloqueo de una sola factura por año). Los escenarios de matrícula (S04, S05, S06)
  se escriben contra lo que quede de 18.11. 18.12a no depende de 18.11 y puede ir antes.
- [[Fase 18.8 - Operación de jobs, logs e índices]] (ShedLock) y [[Fase 18.9 - Reglas de arquitectura]]
  (ArchUnit): la regla "sin `now()` suelto" de 18.12a se escribe con el marco de 18.9.

## Problema verificado

Sin reloj controlable no se puede simular el paso del tiempo. Verificado en `8ee8ce8`:

- No existe ningún `Clock` en `backend/src/main` (`git grep -w Clock` da cero).
- Hay **81 llamadas** a `now()` sin reloj en los módulos que tocan el motor de cuotas (billing 54,
  enrollment 21, graduation 6) , 6 en las mesas de examen de evaluation, y 26 más en academicstructure, attendance, evaluation (resto) y announcement.
- Los jobs ya aceptan la fecha por parámetro (`MonthlyInstallmentIssuanceJob.run(YearMonth)`,
  `InvoiceOverdueSweepService.run(LocalDate)`, `EnrollmentBillingComplianceSweepService.run(LocalDate)`),
  pero eso **no alcanza**: ese parámetro cubre solo la fecha de negocio. Las marcas de tiempo que
  escriben las entidades y los servicios (`createdAt`, `paidAt`, `billingStandingUpdatedAt`,
  `YearMonth.now()` al elegir plan o egresar) siguen leyendo el reloj real. Ejemplo concreto:
  `EnrollmentBillingComplianceRowProcessor.java:111` guarda `billingStandingUpdatedAt = LocalDateTime.now()`
  mientras que `today` llega por parámetro; después, `RegisterPaymentService.java:150` y
  `EnrollmentBillingComplianceRowProcessor` calculan `suspendedSince` desde esa marca. En una
  simulación que pase `today = 2028-05-01` con el reloj real en 2026, el período de suspensión
  sale incoherente. Es el tipo de bug que la simulación tiene que encontrar, y hoy no puede.
- `TimeZoneConfig` fija la zona por defecto de la JVM (`TimeZone.setDefault`), por eso hoy
  `now()` ya sigue `app.timezone`. Con `Clock` eso se vuelve explícito y deja de depender de un
  estado global de la JVM.

## 18.12a — Reloj inyectable

### Diseño

1. **Bean de producción** `shared/time/ClockConfig` (`@Profile("!test")`):
   `Clock.system(ZoneId.of(appTimezone))`, con la misma propiedad `app.timezone` que ya usan
   `TimeZoneConfig` y los `@Scheduled(zone = ...)`.
2. **Bean de test** `src/test/java/.../config/TestClockConfiguration` (`@Configuration @Profile("test")`,
   se levanta por component scan porque está bajo el paquete raíz; no hace falta `@Import` y no
   depende de cómo herede la configuración `AbstractIntegrationTest`): expone un único
   `MutableClock` como `Clock`. Se descartó `@ConditionalOnMissingBean` en `main`, porque su
   resultado depende del orden en que se procesan las configuraciones.
3. **`MutableClock`** (en `src/test`): extiende `Clock`, con zona de `app.timezone`, dos modos:
   - `SYSTEM` (por defecto): delega en `Instant.now()`. Es lo que hace que las 122 clases de
     test existentes, que comparan contra `LocalDateTime.now()`, **sigan pasando sin tocarlos**.
   - `FIXED`: devuelve un `Instant` controlado. API: `setInstant(Instant)`, `setDate(LocalDate)`
     (00:00 en la zona de la app), `setDateTime(LocalDateTime)`, `advance(Duration)`, `reset()`
     (vuelve a `SYSTEM`).
   - Es **un singleton estático de la JVM**, compartido por todos los contextos de Spring que
     cachea la suite (hay contextos distintos por `@TestPropertySource`, por ejemplo
     `RateLimitingTest`). `AbstractIntegrationTest` hace `reset()` en `@AfterEach`.
4. **Entidades JPA** (`@PrePersist`, `@PreUpdate` y métodos de dominio): no se les puede inyectar
   por constructor. Hay 26 llamadas en `billing/entity`, 3 en `enrollment/entity`. Se usa un
   puente estático mínimo `shared/time/ApplicationTime.now()` / `today()` / `currentMonth()` que lee
   el mismo `Clock` (lo inicializa `ClockConfig` y el de test). **Es la única excepción a "Clock por
   constructor"**, y queda cubierta por la regla de ArchUnit. Alternativa descartada: pasar
   `LocalDateTime now` a cada método de dominio (`Invoice.cancel`, `Invoice.applyAdjustment`,
   `markOverdue`, etc.); cambia las firmas de ~15 métodos llamados desde decenas de lugares y es
   trabajo de la Épica 18 Fase 2 ("Dominio rico"), no de esta.
5. **DTOs con `now()` en un factory estático** (`ProgramCohortCatalogResponse.java:29`,
   `CourseResponse.java:50`, `TermResponse.java:27`): el factory recibe `today`/`now` por
   parámetro y lo pasa el servicio que lo llama, que sí tiene el `Clock`.
6. **Duraciones**: `System.currentTimeMillis()` para medir `duracion` en los jobs no es tiempo de
   negocio; se reemplaza por `System.nanoTime()` o se deja. Lo que **sí** se reemplaza es el
   `LocalDateTime.now()` que va al `BatchExecutionLog`.
7. **Los jobs**: `run()` pasa a ser `run(YearMonth.now(clock))` / `run(LocalDate.now(clock))`. Las
   sobrecargas con parámetro se mantienen: las usa el soporte para reprocesar un mes.
   Además, `EnrollmentBillingComplianceRowProcessor` deja de recibir `today` y de leer
   `LocalDateTime.now()` por separado: las dos cosas salen del mismo `Clock`.

### Archivos y llamadas (rama `8ee8ce8`, ruta bajo `backend/src/main/java/com/red_escuela/backend/`)

**billing (54)**

| Grupo | Archivo:línea |
|---|---|
| Jobs y barridos | `service/MonthlyInstallmentIssuanceJob.java:54` (`YearMonth.now()`), `:82` (log de lote); `service/InvoiceOverdueSweepService.java:53`, `:100`; `service/EnrollmentBillingComplianceSweepService.java:60`, `:125`; `service/EnrollmentBillingComplianceRowProcessor.java:111` |
| Servicios | `service/EnrollmentWithdrawalCreditService.java:66` (`YearMonth.now()`: período de la baja), `service/InvoiceQueryService.java:166`, `service/PaymentPlanSelectionGuard.java:36`, `service/PriceRevisionService.java:32` y `:44` (`effectiveFrom`), `service/ScholarshipGrantSupport.java:48` |
| Use cases | `usecase/payment/RegisterPaymentService.java:69`, `:109` (`paidAt`), `:150`, `:151` (rehabilitación); `usecase/paymentplan/SelectPaymentPlanForProgramService.java:64`, `:71`; `usecase/paymentplan/SelectPaymentPlanForCourseService.java:64`; `usecase/dashboard/GetFinancialDashboardService.java:51`; `usecase/dashboard/ListDebtorsService.java:83`; `usecase/collectionspolicy/CreateCollectionsPolicyService.java:33` y `FindCurrentCollectionsPolicyService.java:21`; `usecase/billingperiod/GetCurrentBillingPeriodService.java:20`; `usecase/paymentgateway/UpdatePaymentGatewayConfigService.java:40`, `UploadQrImageService.java:42` |
| Entidades (puente estático) | `entity/Invoice.java:104,113,169,185`; `Payment.java:72,81`; `CreditNote.java:71,80`; `PaymentAllocation.java:41`; `CreditApplication.java:45`; `PaymentPlanOption.java:67,76`; `PaymentPlanSelection.java:58`; `PaymentReceipt.java:57,95`; `PriceRevision.java:59`; `ProgramCohort.java:63`; `ProgramYearBillingTemplate.java:45`; `Promotion.java:80,93`; `PromotionRedemption.java:43`; `Scholarship.java:76`; `ScholarshipInstallment.java:54,60`; `BillingPeriod.java:40`; `CollectionsPolicy.java:56` |
| DTO | `dto/ProgramCohortCatalogResponse.java:29` |

**enrollment (21)**: `service/CourseEnrollmentWaitlistExpiryJob.java:28` (job de lista de espera),
`service/CourseEnrollmentService.java:94,125,224`, `service/CourseEnrollmentApplicationService.java:68`
(`YearMonth.now()` al emitir la cuota ad-hoc de curso), `service/ProgramEnrollmentService.java:110,259`
(`cohort.isAdmissionOpenOn(LocalDate.now())`: **decide si una inscripción es válida**),
`service/SubjectSectionEnrollmentService.java:119,146,178,299`, `service/CourseSectionEnrollmentService.java:40`,
`service/DirectorApprovalRequestDecisionRecorder.java:30`, `service/ProspectService.java:142`,
`usecase/programenrollmentapplication/RequestProgramEnrollmentApplicationService.java:65,73`,
`usecase/programenrollmentapplication/AddProgramEnrollmentApplicationDocumentService.java:49`,
`usecase/directorapproval/RequestDirectorApprovalService.java:58`; entidades (puente):
`entity/BillableEnrollment.java:24`, `entity/ProgramEnrollmentApplication.java:66,73`.

**graduation (6)**: `usecase/graduationrequest/RequestGraduationService.java:52`,
`VerifyGraduationRequestDebtService.java:49`, `ApproveGraduationRequestService.java:66`,
`RejectGraduationRequestService.java:44`, `service/CertificateService.java:106,142`.

**evaluation, solo lo que toca los finales y la regularidad** (se incluyen porque la baja de
cuota por "solo debe finales" y el derecho de examen dependen de la mesa):
`service/ExamBoardRegistrationService.java:111,119,170,178,224`, `service/ExamBoardService.java:128`.

**Fuera de alcance de 18.12a (26 llamadas)**: academicstructure (9), attendance (7),
evaluation fuera de las mesas (5: `SectionEvaluationConfigReminderJob:47`, 3 use cases,
`MeSectionEvaluationConfigController:91`), announcement (5, incluye `ScheduledAnnouncementDispatchJob:49,98`)
e identity. Quedan en la **línea base congelada** de ArchUnit (18.9) y se migran cuando alguien
toque ese módulo. `TimeZoneConfig.java:36` usa `ZonedDateTime.now(zone)` con zona explícita
y se queda.

### `TimeZoneContextTest`

Hoy (`backend/src/test/java/.../config/TimeZoneContextTest.java`) tiene tres tests que **siguen
siendo válidos sin cambios** porque `TimeZoneConfig` sigue fijando la zona de la JVM: la zona
cargada, `LocalDateTime.now()` dentro de 5 segundos de la zona configurada, y "todo `@Scheduled`
declara zona". Se agregan cuatro:

1. `clockBeanUsesTheApplicationZone`: el bean de `ClockConfig` de producción (instanciado a mano,
   sin el perfil `test`) tiene `getZone()` igual a `timeZoneConfig.getConfiguredZoneId()`.
2. `clockAndSchedulerAgreeOnTheZone`: cada `@Scheduled(zone=...)` resuelve a la misma `ZoneId` que
   el `Clock`.
3. `monthlyJobUsesTheClockNotTheJvmZone`: con el `MutableClock` en `2027-03-01T02:30:00Z`
   (23:30 del 28 de febrero en Buenos Aires) y la JVM en UTC, `run()` emite febrero, no marzo.
   Con `2027-03-01T07:00:00Z` (04:00 local) emite marzo.
4. `noRawNowInBilling`: regla ArchUnit (no un test de contexto): ningún método de `billing`,
   `enrollment` ni `graduation` llama a `LocalDate.now()`, `LocalDateTime.now()`, `YearMonth.now()`,
   `Instant.now()` sin argumento ni `Clock.systemDefaultZone()`. Línea base congelada para el resto.

Además, la suite de humo corre una vez con `-Duser.timezone=UTC` y otra con `-Duser.timezone=Asia/Tokyo`
en el job de CI de simulación, para probar que el resultado no depende del `TZ` del host. (El CI
de GitHub es UTC; la máquina de Gabriel es `America/Argentina/Buenos_Aires`, ver §20 de la deuda
técnica.)

### Cómo hacerlo sin romper nada

1. Un PR por módulo, en este orden: `shared/time` + bean (sin tocar nada más) → billing (jobs primero)
   → enrollment → graduation/evaluation-mesas → ArchUnit. Cada paso con `./mvnw clean verify` en verde.
2. Como el reloj de test arranca en modo `SYSTEM`, **ningún test existente debe cambiar**. Si uno
   cambia de resultado, es una regresión de la migración.
3. Constructores: agregar `Clock clock` como último parámetro. Los tests que instancian a mano
   (`new InvoiceGenerationService(...)`, hay pocos; los demás usan `@Autowired`) se ajustan.
4. Los `@Scheduled` y `@SchedulerLock` no se tocan. `SchedulerLockCoverageTest` y
   `TimeZoneContextTest` los cubren solos.
5. Riesgo: precisión de `Instant`. `Clock.system` en Linux devuelve nanosegundos y Postgres guarda
   microsegundos (deuda §28). El `MutableClock` en modo `FIXED` trunca a micros para que los tests
   de comparación no dependan de la plataforma.

## 18.12b — Harness de simulación

### Arquitectura

```
backend/src/test/java/com/red_escuela/backend/simulation/
  SimulationTest.java            // @interface compuesta: @SpringBootTest @ActiveProfiles("test") @Tag("simulation")
  AbstractSimulationTest.java    // extiende AbstractIntegrationTest; NO @Transactional
  Timeline.java                  // el reloj + el planificador de jobs
  Scenario.java                  // DSL: enrollStudent, advanceTo, pay, withdraw...
  Ledger.java                    // vista de lectura de facturas/pagos/notas de crédito por alumno
  BillingInvariants.java         // invariantes I1..I16
  Fixtures.java                  // programa, cohorte, plantilla, precios, política de cobranzas, cursos
  DatabaseCleaner.java           // truncate entre escenarios
```

**No es `@Transactional`.** Los jobs usan `REQUIRES_NEW` por fila y el paso del tiempo exige commits
reales; un test transaccional da falsos positivos (es lo que dice `docs/context/testing.md` sobre
Épica 7 Fase 2). El aislamiento es `DatabaseCleaner`: `TRUNCATE ... RESTART IDENTITY CASCADE` de todas
las tablas menos `flyway_schema_history`, `shedlock` y las tablas de referencia que dejan las
migraciones (la lista se calcula una vez al arrancar: tablas con filas justo después de Flyway).
**A verificar al implementar**: qué tablas tienen datos de migración.

### Reloj y jobs: `Timeline` dispara los jobs como en producción

`Timeline.advanceTo(date)` **no** invoca los jobs por nombre ni a mano. Lee las anotaciones
`@Scheduled(cron, zone)` de los beans reales (reflexión, igual que `TimeZoneContextTest`), arma un
`CronExpression` por cada uno y recorre el tiempo así:

1. Calcula todas las firmas futuras `≤ target` de todos los jobs con `CronExpression.next(...)`.
2. Las ordena por instante (empate: orden por hora y luego por nombre, como las pone el scheduler).
3. Por cada una: `clock.setInstant(fire)`, invoca el método **sin argumentos** del bean (el mismo
   que invoca Spring, pasando por el proxy de ShedLock), corre `BillingInvariants.assertAll(...)`.
4. Al final `clock.setDate(target)`.

Consecuencias buenas: si alguien cambia el cron del job mensual al día 2, la simulación lo sigue y
los escenarios cambian de resultado; si alguien le quita la anotación, el escenario falla.
Jobs que dispara: `MonthlyInstallmentIssuanceJob` (día 1, 04:00), `InvoiceOverdueSweepService` (03:00),
`EnrollmentBillingComplianceSweepService` (03:01), `CourseEnrollmentWaitlistExpiryJob` (08:00).
No dispara los jobs de avisos ni el limpiador del rate limiter (no son del motor).

Dos modos de granularidad, porque 365 días × 3 años × 3 jobs diarios es caro:

| Modo | Qué hace | Para qué |
|---|---|---|
| `DAILY` | Todas las firmas de todos los días | Los tres escenarios insignia (S01, S02, S41) y las ventanas de borde |
| `SPARSE` (por defecto) | El job mensual en todas sus firmas; los diarios solo los días 1, 2, 6, 11, 16, 21, 28 y el último de cada mes, más los días que pida `.alsoOn(date)` | El resto |

Los bordes de mora (día N de gracia, día N de suspensión, día N de baja) se prueban con
`advanceDayByDay(from, to)` sobre la ventana de ±3 días, no con el modo ralo.

### DSL

```java
class ProgramMonthlyLifecycleSimulationTest extends AbstractSimulationTest {

    @Test
    void firstIntakeStudentIsBilledMonthByMonthForThreeYears() {
        Scenario s = scenario()
                .startingAt("2027-02-01")
                .program("Tecnicatura").currency(ARS)
                .recurringFee("48000.00").enrollmentFee("60000.00")
                .cohort(FIRST).cursadaStart("2027-03-01").enrollmentFeeMonth(2)
                .template(2027, recurringInstallments(10))
                .collectionsPolicy(grace(5), suspendAfter(30), withdrawAfter(90));

        Student ana = s.enrollStudent("ana").inCohort(FIRST).monthly();

        s.advanceTo("2027-03-01");
        s.thenLedgerOf(ana).hasExactly(
                invoice(ENROLLMENT_FEE, "2027-03", "60000.00", PENDING),
                invoice(RECURRING_FEE, "2027-03", "48000.00", PENDING));

        s.pay(ana).everythingDue();
        s.advanceTo("2027-04-01");
        s.thenLedgerOf(ana).newInvoicesSinceLastCheck(invoice(RECURRING_FEE, "2027-04", "48000.00", PENDING));
        ...
    }
}
```

Verbos: `enrollStudent`, `enrollInCourse`, `advanceTo`, `advanceDayByDay`, `advanceMonths`,
`pay(...).everythingDue()` / `.amount(...)` / `.invoices(...)` / `.inAdvance(n)`, `payLate`,
`selectPlan(MONTHLY|UPFRONT)`, `withdraw(...)`, `suspend` (vía mora, nunca seteando el estado a mano),
`graduate(...)`, `completeAllSubjectsExceptFinals(...)`, `registerPriceRevision(...)`,
`grantScholarship(...)`, `redeemPromotion(...)`, `crashJobOn(date)` / `failRowOf(student)` (inyecta una excepción
en el row processor con un `@MockitoSpyBean` para S36), `restartServerBetween(a, b)` (no dispara las
firmas entre a y b). Todo lo que cambia de estado va por **los use cases reales**
(`RegisterPaymentUseCase`, `WithdrawProgramEnrollmentUseCase`, `RequestGraduationUseCase`, etc.), nunca
por repositorios, salvo el armado inicial del catálogo.

Después de **cada** verbo y de cada firma de job se llama a `BillingInvariants.assertAll()`, y el
mensaje de falla incluye el reloj: `[2027-09-01T04:00-03:00 después de MonthlyInstallmentIssuanceJob.run]`
más el `Ledger` del alumno afectado impreso como tabla. Cada escenario escribe además su línea de
tiempo (cuándo corrió qué job y qué emitió) en el reporte de surefire, para poder leer un fallo sin
reproducir.

### Invariantes (se chequean después de cada paso)

Son consultas SQL/repositorio sobre **todo** el estado, no solo el alumno del escenario.

| # | Invariante |
|---|---|
| I1 | Nunca dos facturas del mismo `(inscripción, feeType, período)` para `RECURRING_FEE`, `ENROLLMENT_FEE` y `SUBSCRIPTION_FEE` (lo garantiza el índice `uk_invoice_billable_period`, V45; el invariante detecta además que **no se esté tragando la violación** en `saveIdempotently` más veces de las esperadas). Las facturas `CANCELLED` cuentan |
| I2 | Por inscripción y por ciclo, `RECURRING_FEE` emitidas ≤ `recurringFeeInvoicesCount` de la plantilla (carrera) o ≤ meses del curso (curso) |
| I3 | `ENROLLMENT_FEE` por inscripción y año calendario: 1, o 2 si el cohorte tiene `second_enrollment_fee_month`; el pago anual incluye una |
| I4 | Ninguna cuota nueva (`RECURRING_FEE`/`ENROLLMENT_FEE`) con `createdAt` posterior al momento en que la inscripción pasó a `UPFRONT`, `SUSPENDED`, `WITHDRAWN_FOR_NONPAYMENT`, baja voluntaria, egresada o solo-finales (se compara contra el historial del escenario) |
| I5 | Un período emitido por el job mensual nunca es posterior al mes del reloj (el job no adelanta), ni anterior al mes del reloj cuando la fila se creó en esa corrida |
| I6 | Para toda factura: `pagado + saldo = importe` y `saldo ≥ 0`; `PAID ⇔ saldo = 0`; `PENDING` y `OVERDUE` ⇒ `saldo > 0` |
| I7 | Para toda factura: `getAmountDue()` = `baseAmount` + suma de ajustes con signo, `≥ 0`; cada ajuste tiene `resolvedBase` y moneda coherentes |
| I8 | Para todo pago: suma de `PaymentAllocation` ≤ monto del pago, y `paidAt ≤ reloj` |
| I9 | Para toda nota de crédito: monto ≤ suma pagada de sus `sourceInvoices`; el saldo a favor del alumno `= Σ notas − Σ aplicaciones ≥ 0` por moneda |
| I10 | Moneda: toda factura, pago, nota y aplicación de una inscripción tiene la moneda de la carrera o curso. Ninguna `CreditApplication` cruza monedas |
| I11 | Redondeo `HALF_UP` a 2 decimales por línea: `amountDue` de cada factura es la suma de líneas ya redondeadas (se recalcula en el test con `BigDecimal` independiente del código de producción) |
| I12 | Recargo de mora: a lo sumo un `SURCHARGE` por factura y nunca sobre una `PAID`/`CANCELLED`/`WAIVED` |
| I13 | Máquina de estados de `billingStanding`: solo transiciones `UP_TO_DATE→OVERDUE→SUSPENDED→WITHDRAWN_FOR_NONPAYMENT` y vueltas a `UP_TO_DATE` desde `OVERDUE`/`SUSPENDED`; `WITHDRAWN_FOR_NONPAYMENT` es terminal. Una factura `PAID` no vuelve nunca a otro estado |
| I14 | Consistencia estado↔facturas: `UP_TO_DATE` ⇒ 0 facturas `OVERDUE`; `SUSPENDED` o `OVERDUE` ⇒ ≥ 1 `OVERDUE`; la baja por mora implica `ProgramEnrollmentStatus` o `EnrollmentStatus` de baja |
| I15 | Ningún `createdAt`/`updatedAt`/`paidAt` en el futuro respecto del reloj; todos los timestamps monótonos por entidad |
| I16 | El `BatchExecutionLog` de cada firma existe, con `candidatas = procesadas + fallidas` y `status` coherente con las fallidas |

Un invariante nuevo se agrega en un solo lugar y los 42 escenarios lo heredan.

### Esperados explícitos, además de los invariantes

Los invariantes dicen que nada está roto; no dicen que la cuota **sea la correcta**. Por eso cada
escenario también afirma `thenLedgerOf(x).hasExactly(...)` en cada hito (monto, tipo, período,
vencimiento y estado), con los números calculados a mano en la propia nota (columna "Esperado") y
no recalculados con el código de producción.

### Prueba generativa (S41 y S42)

Un generador con semilla fija sortea durante 3 años una secuencia de eventos (pago, pago parcial,
retraso, baja, reinscripción, cambio de plan, beca, revisión de precio, caída del job) sobre 12 alumnos
con cohortes y monedas mezcladas, y solo chequea invariantes. La semilla se imprime siempre. El CI de
cada PR corre 1 semilla fija; el nocturno corre 20. Si falla, la semilla pasa a ser un escenario
regresivo con nombre.

## Catálogo de escenarios

Fixture común, salvo que el escenario diga otra cosa: carrera de 3 años en ARS, `RECURRING_FEE`
$ 48.000,00, `ENROLLMENT_FEE` $ 60.000,00, plantilla de 10 cuotas por año (marzo a diciembre) con un
`PriceRevision` inicial, cohorte FIRST (cursada desde el 1 de marzo, admisión hasta el 28 de febrero)
y SECOND (cursada desde el 1 de agosto), mes de reinscripción febrero, política de cobranzas con gracia
5 días, suspensión a los 30 y baja a los 90 (valores del fixture, **no** los de producción), línea
de tiempo 2027-2029 (incluye el 29 de febrero de 2028). Los montos de la matrícula son ilustrativos
(el monto real es una decisión abierta, §39 de la deuda técnica).

Columna **Estado**: ✅ la regla está definida en [[Fase 18.10 - Emisión mensual de cuotas]] o es lo
que hace hoy el código y es razonable; ⚠ leído en el código, **probablemente falla o hace algo
distinto de lo especificado**; ❓ **no hay regla**, el escenario se escribe como test de
caracterización (`@Disabled("Q#")` hasta que Gabriel defina) y se pregunta abajo.

### A. Ciclo de vida base

| # | Escenario y línea de tiempo | Esperado | Estado |
|---|---|---|---|
| S01 | **FIRST, mensual, 3 años, `DAILY`.** Se inscribe el 15-feb-2027 (admisión abierta), paga todo en término | 2027-03: `ENROLLMENT_FEE` (ingreso, 2027-03) + `RECURRING_FEE` 03; abr a dic: una `RECURRING_FEE` por mes (10 en total); ene-2028: nada; feb-2028: `ENROLLMENT_FEE` de reinscripción (período 2028-02); mar-2028 a dic-2028: 10 cuotas; ídem 2029. Total 3 años: 30 `RECURRING_FEE` y 3 `ENROLLMENT_FEE`. Cuota emitida el día 1 a las 04:00, nunca antes | ✅ salvo la reinscripción de 2028 (ver S04) |
| S02 | **SECOND, mensual, 3 años, `DAILY`.** Ingresa el 20-jul-2027 al cohorte de agosto | 2027-08: `ENROLLMENT_FEE` con 50% de descuento ($ 30.000,00) + `RECURRING_FEE` 08; sep a dic: 4 cuotas más (5 en 2027); feb-2028: `ENROLLMENT_FEE` completa; mar a dic 2028: 10 cuotas; ídem 2029 hasta egresar. **Cuántas cuotas de plantilla le tocan en el año de ingreso (5 de 10) y a cuántas llega al final de los 3 años** | ⚠ la plantilla es por año (`program_id`, `term_id`) y `RecurringFeeWindowService.canBeBilled` cuenta contra `currentBillingTemplate` o la del cohorte: **hay que ver qué plantilla usa en 2028** y si el contador de 2027 le arrastra. Caracterizar primero |
| S03 | **FIRST y SECOND a la vez** (3 alumnos de cada uno) a lo largo de 2027-2029. Un solo job mensual | Cada alumno recibe lo que le toca; ninguna fila de uno afecta a otro; `candidatas` del log crece en agosto-2027 al entrar SECOND | ✅ |
| S04 | **Reinscripción en febrero** (mes por defecto del cohorte) | feb de cada año: `ENROLLMENT_FEE` y **ninguna** `RECURRING_FEE` de febrero si febrero está fuera de la plantilla. Si el cohorte se configura con `enrollmentFeeMonth = 3` (marzo) debe emitir `ENROLLMENT_FEE` **y** `RECURRING_FEE` de marzo, como dice 18.10 ("también se emite la cuota mensual si corresponde") | ⚠ `MonthlyInstallmentRowProcessor.java:37-47` elige **un solo** tipo: en el mes de matrícula emite `ENROLLMENT_FEE` y no llama a la cuota mensual. Con mes = marzo se pierde la cuota. Además `InvoiceGenerationService.java:69-74` corta si ya hay una `ENROLLMENT_FEE` en el año (`issuedThisYear > 0`), lo que corrige 18.11 |
| S05 | **Segunda matrícula configurada** (`second_enrollment_fee_month = 7`, julio) | feb y jul: una `ENROLLMENT_FEE` cada una (2 por año); sin segunda: 1 por año. I3 | ⚠ no se pudo leer en `8ee8ce8` (no está en esa rama); el corte `issuedThisYear > 0` la impediría. Revalidar con el tip del PR |
| S06 | **Pago anual (UPFRONT) con reinscripción en años 2 y 3.** Elige UPFRONT en 2027, paga | 2027: una `ENROLLMENT_FEE` (ingreso) + 10 `RECURRING_FEE` emitidas juntas al elegir; el job no emite nada. 2028 y 2029: ¿matrícula de reinscripción y 10 cuotas? | ❓ **Q2**; hoy `generateByFrequency` solo emite en el mes `effectiveFrom` y no hay job para UPFRONT (§39) |

### B. Cambio de plan y pagos

| # | Escenario | Esperado | Estado |
|---|---|---|---|
| S07 | **Mensual → anual a mitad de año** (en jun-2027) | `SelectPaymentPlanForProgramService` cierra el anterior en may (`effectiveTo = mes-1`), abre UPFRONT desde jun. Las cuotas de mar-may ya emitidas se mantienen. Las 7 cuotas restantes (jun-dic) se emiten juntas; no se emiten dos cuotas de junio; el job de julio no emite nada | ❓ **Q4**: precio de la cuota restante, descuento anual, qué pasa con lo ya pago, y si UPFRONT desde `effectiveFrom` ≠ marzo excede la ventana de la plantilla |
| S08 | **Anual → mensual a mitad de año** (en jun-2027, tras pagar el año) | Las cuotas jun-dic ya emitidas y pagas se quedan. ¿Se reembolsa/compensa? El job no duplica jun-dic | ❓ **Q4** |
| S09 | **Pago parcial**: factura de $ 48.000,00, paga $ 20.000,00 | `PENDING`, saldo $ 28.000,00 (I6). Si vence y el barrido la marca `OVERDUE`: recargo calculado **sobre el saldo** ($ 28.000,00 × tasa), no sobre el total | ✅ (comportamiento actual de `Invoice.applyAdjustment`, tipo `SURCHARGE`, base = saldo). **Q6** pregunta si es lo deseado |
| S10 | **Pago tardío con recargo de mora**: no paga en marzo; gracia 5 días; barrido el 7-mar; paga el 20-mar | 6-mar 03:00: aún `PENDING` (fecha de corte = hoy − gracia, `dueDate < corte`); 7-mar 03:00: `OVERDUE` + un `SURCHARGE`; 20-mar: paga base + recargo, `PAID`, standing `UP_TO_DATE`. Pagar solo la base deja saldo = recargo y `OVERDUE` | ✅ bordes de gracia exactos con `advanceDayByDay` |
| S11 | **Pago adelantado de varias cuotas** (en mar-2027 paga abr, may y jun, que aún no existen) | ❓ No hay forma de pagar una cuota que no existe: o se rechaza (`PaymentExceedsInvoiceBalance` por no tener factura) o se genera saldo a favor. Esperado propuesto: queda como saldo a favor (nota de crédito) y se aplica a las cuotas cuando el job las emite | ❓ **Q5** |
| S12 | **Un pago cubre varias facturas** (marzo `OVERDUE` y abril `PENDING`, un pago de $ 100.000,00) | Se aplica en orden (la más vieja primero); sobrante rechazado o saldo a favor según Q5; I6, I8 | ✅ el orden y el rechazo por exceso ya existen |
| S13 | **Pago con saldo a favor** (`CREDIT_BALANCE`) tras una nota de crédito | `consumeForInvoice` descuenta; saldo nunca negativo (I9) | ✅ |
| S14 | **Pago de un mes ya vencido que estaba `SUSPENDED`** | Ver S16 | ver S16 |

### C. Estado de la inscripción

| # | Escenario | Esperado | Estado |
|---|---|---|---|
| S15 | **Mora escalonada completa**: no paga desde marzo-2027 | 6-mar `OVERDUE`; 5-abr: 2 facturas `OVERDUE` y 35 días → `SUSPENDED` (30 días de la más vieja); sin cuota en abr si ya estaba suspendido al correr el job de ese día; 1-jun: 91 días → `WITHDRAWN_FOR_NONPAYMENT`; el barrido y el job son consistentes en el orden de la madrugada: 03:00 mora, 03:01 cumplimiento, 04:00 emisión del día 1 | ✅ umbrales exactos con `advanceDayByDay`. Verificar el orden en el día 1: la emisión de las 04:00 ve el estado que dejó el cumplimiento de las 03:01 |
| S16 | **Suspensión y reactivación**: se suspende en abril, paga todo en mayo | Al pagar la última `OVERDUE`, vuelve a `UP_TO_DATE` y `SuspensionLiftedEvent` se publica. Durante la suspensión no se emitieron cuotas (I4); desde junio vuelve a emitirse. **Los meses que estuvo suspendido (abr, may)** ¿se cobran? | ❓ **Q3**: `SuspensionLiftedEvent` lo publican `RegisterPaymentService.java:151` y `EnrollmentBillingComplianceRowProcessor` y **no existe ningún `@EventListener` en `main`** (verificado con `git grep`): hoy esos meses se pierden. También: ¿se publica dos veces el evento (pago y barrido)? |
| S17 | **Baja voluntaria con nota de crédito** el 14-jun-2027, con jun ya pagada y jul-dic aún no emitidas (mensual) | Se cancelan las `PENDING`; las pagas de **períodos posteriores** al mes de la baja generan nota de crédito (`EnrollmentWithdrawalCreditService.java:66-70`). Con mensual no hay cuotas futuras pagas, entonces no hay nota. Con UPFRONT pago: nota por jul-dic. El job no emite más desde la baja | ✅ el cálculo; ❓ **Q9**: la cuota del mes de la baja, ya paga, no se devuelve (el corte es `period > mes de la baja`) |
| S18 | **Baja voluntaria con deuda vencida** | Las `OVERDUE` **no se cancelan** (solo cancela `PENDING`) y siguen siendo deuda; sin nuevas cuotas | ❓ **Q9** |
| S19 | **Baja por mora** (continuación de S15) | `WITHDRAWN_FOR_NONPAYMENT` es terminal (I13); `EnrollmentWithdrawalCreditService` no hace nada (`isNonPaymentWithdrawal`); no se emiten cuotas. Las `PENDING` del mes ¿se cancelan? Si paga la deuda después, ¿reactiva? | ❓ **Q8** |
| S20 | **Egreso temprano con pago anual**: UPFRONT 2029, egresa en octubre | `handleProgramEnrollmentGraduation`: nota de crédito por las pagas de nov y dic (`period > mes del egreso`), con el mismo cálculo que la baja; el saldo a favor queda por moneda | ✅ por decisión b de 18.10 |
| S21 | **Egreso con cuota mensual pendiente** (egresa con la cuota del mes sin pagar) | `VerifyGraduationRequestDebtService` bloquea el egreso mientras haya facturas impagas, incluso no vencidas (decisión de Gabriel); tras pagar, egresa; no se emite nada más | ✅ |
| S22 | **Pasa a "solo debe finales" a mitad de año** (en jun-2027 aprueba la última cursada) | Última cuota: junio (la del mes en que pasa); desde julio: ninguna `RECURRING_FEE`, tampoco `ENROLLMENT_FEE` de reinscripción en feb (porque `isBillableProgramEnrollment` incluye el corte de solo-finales). `EXAM_RIGHT` al inscribirse a la mesa | ⚠ **`EXAM_RIGHT` no se emite en ningún lado** (§39): el escenario falla en esa aserción. ❓ **Q11**: ¿paga matrícula de reinscripción quien solo debe finales? |
| S23 | **Vuelve a cursar tras ser solo-finales** (desaprueba/se anota a una materia nueva) | `hasOnlyFinalExamsLeft` pasa a false; desde el mes siguiente se vuelven a emitir cuotas; los meses intermedios no se recuperan | ❓ **Q1** (mismo problema que el alta tardía) |
| S24 | **Pausa académica** (`PAUSED`) | El job candidato incluye `PAUSED`: se sigue emitiendo cuota. ¿Es lo querido? | ❓ **Q10** |

### D. Dinero: becas, promociones, precios y monedas

| # | Escenario | Esperado | Estado |
|---|---|---|---|
| S25 | **Beca que empieza en jun-2027** | Aplica a las facturas emitidas desde ese momento; las ya emitidas (jun incluida, si ya corrió el job) no se reajustan. `consumeOne` cuenta cuotas, no meses | ❓ **Q12** |
| S26 | **Beca que vence a mitad de año** (3 cuotas) | Se aplica a las 3 siguientes emitidas y la 4.ª sale a precio completo. Si la beca es del 100% y cubre la matrícula, la factura queda `WAIVED` (`applyAdjustment` con saldo 0) | ⚠ `InvoiceFactory.applyActiveScholarshipIfPresent` **no filtra por `feeType`**: una beca de cuotas también consume una cuota y descuenta la `ENROLLMENT_FEE`. ❓ **Q12** |
| S27 | **Promoción que empieza y vence a mitad de año** (descuento 20% en las próximas 4 `RECURRING_FEE`) | Solo los `benefit.feeType` coincidentes; `invoiceScopeCount` limita a 4; redondeo HALF_UP por línea (I11) | ✅ |
| S28 | **Cambio de precio (`PriceRevision`) a mitad de año** el 15-jun-2027 | Junio ya emitida a $ 48.000,00; julio en adelante al precio nuevo (se resuelve con `dueDate = día 1`). Una revisión registrada el 1-jun a las 03:30 aplica a junio; a las 04:30, a julio. `registerFor*` solo permite `effectiveFrom = hoy` | ✅ el comportamiento; ❓ **Q13**: no se puede cargar un aumento a futuro |
| S29 | **Curso en USD** (precio USD 120,00 por 6 cuotas) con alumno que además tiene la carrera en ARS | Todas las facturas del curso en USD; ninguna mezcla (I10); un pago ARS contra factura USD es rechazado (`CurrencyMismatchException`); el saldo a favor se lleva por moneda; `GetFinancialDashboardService` no suma ARS con USD | ✅ salvo el dashboard: **a verificar si suma monedas distintas** (hallazgo posible) |
| S30 | **Redondeo**: precio $ 33.333,33 con promoción 15% y recargo 4,5% sobre saldo parcial | Cada línea redondeada HALF_UP a 2 decimales, el total es la suma de las líneas (I11) | ✅ |

### E. Cursos

| # | Escenario | Esperado | Estado |
|---|---|---|---|
| S31 | **Curso de 6 meses en cuotas** (mar-ago-2027), alumno que se inscribe el 10-mar | Cuotas de mar a ago, una por mes (6), nunca una matrícula; la de marzo, ¿sale si se inscribe después del 1? | ❓ **Q1** (alta tardía): hoy no sale |
| S32 | **Curso de 10 meses con UPFRONT financiado con tarjeta** (6 cuotas de tarjeta) | Una sola factura de pago único / `UPFRONT`; el job no emite; `Payment.cardInstallments = 6` no genera facturas | ✅ por decisión d de 18.10 |
| S33 | **Curso que cruza el fin de año** (nov-2027 a abr-2028) y **lista de espera** | Cuotas nov, dic, ene, feb, mar, abr con período del año correcto; `CourseEnrollmentWaitlistExpiryJob` vence la reserva a las 08:00 y libera cupo sin dejar cuota emitida | ⚠ a verificar: `Course.canGenerateInvoice` con ventana que cruza año |

### F. Robustez de los jobs y del tiempo

| # | Escenario | Esperado | Estado |
|---|---|---|---|
| S34 | **Inscripción después del día 1** (se inscribe el 15-mar, tras correr el job) | Recibe `ENROLLMENT_FEE` de ingreso al inscribirse; **la cuota de marzo no se emite** y el job de abril emite abril | ❓ **Q1** (§39 "Alta tardía") |
| S35 | **Re-ejecución del job el mismo mes** (manual el 1-mar a las 10:00 y de nuevo el 2-mar) | `skipped = candidatas`, `issued = 0`; sin duplicados (I1) | ✅ |
| S36 | **Job que falla a mitad**: la fila de `ana` lanza excepción, las demás siguen | `PARTIAL_FAILURE`, `fallidas = 1`, el log guarda el id; una nueva corrida el mismo día emite solo la de `ana`; mientras tanto el resto no se duplica | ✅ el aislamiento por fila. ❓ **Q15**: quién la vuelve a correr en producción |
| S37 | **Servidor caído el día 1** (`restartServerBetween(1-jun 00:00, 3-jun 12:00)`) | Spring no recupera firmas perdidas: junio no se emite y el job de julio emite julio. Esperado propuesto: el escenario documenta el hueco; con la regla de recupero que decida Gabriel, junio aparece el 3-jun | ❓ **Q14** (misma raíz que Q1 y Q3) |
| S38 | **Mes salteado y siguiente corrida** (job apagado en mayo y junio, 3 de julio manual con `run(2027-07)`) | El job emite julio; mayo y junio quedan sin emitir. `run(YearMonth)` de mayo emite lo que falta sin tocar julio | ✅ la mecánica; ❓ **Q14** la regla |
| S39 | **Cambio de año calendario** (dic-2027 → ene-2028) con el reloj en 31-dic 23:59:59 y 01-ene 00:00:00 (hora Buenos Aires) | Ninguna cuota de ene-2028 si la plantilla no la incluye; el barrido de mora no mezcla períodos de año; `ENROLLMENT_FEE` cuenta "por año" con el año del período (`countBy...PeriodBetween(YearMonth.of(y,1), YearMonth.of(y,12))`) | ✅ |
| S40 | **Borde de medianoche y zona horaria**: reloj en `2027-03-01T02:59:59Z` (23:59:59 del 28-feb en Buenos Aires) y `2027-03-01T03:00:00Z` (00:00); mismo test con la JVM en `UTC` y en `Asia/Tokyo` | El período y las fechas de negocio salen de la zona de la app, no de la JVM; el cron de las 04:00 local cae a las 07:00Z; el resultado es idéntico en las tres zonas del host | ✅ (es lo que justifica 18.12a) |
| S40b | **Año bisiesto**: gracia de 5 días con vencimiento 1-feb-2028 y barrido el 29-feb; mora a 30 y 90 días cruzando el 29-feb | Días de mora contados con `ChronoUnit.DAYS` sobre fechas, no sobre meses; el 29-feb existe y el 1-mar-2028 está 1 día después | ✅ |
| S41 | **Generativo, semilla fija, 12 alumnos, 3 años, `DAILY`** | Solo invariantes I1-I16 | ✅ |
| S42 | **Generativo nocturno, 20 semillas** | Idem; sin tope de tiempo de CI | ✅ |

**Total: 43 escenarios** (S01-S42 + S40b), más ~10 tests unitarios del reloj, del `Timeline` y
de las invariantes (probar las invariantes con datos construidos a mano **que las violan**, para que
un invariante que nunca falla no pase desapercibido).

## Preguntas para Gabriel (reglas sin definir; no se inventó ninguna)

Cada una bloquea los escenarios marcados; mientras tanto se escriben como test de caracterización
`@Disabled("Q#")` con el comportamiento actual documentado.

1. **Q1 — Alta tardía y vuelta a cursar** (S23, S31, S34). Si el alumno se inscribe, o vuelve a cursar,
   después del día 1, ¿recibe la cuota de ese mes (completa, prorrateada, o desde el mes siguiente)?
   Hoy: no, y no hay recupero (§39).
2. **Q2 — Pago anual en los años siguientes** (S06). ¿Se emite la matrícula de reinscripción y las
   cuotas del año siguiente a quien eligió UPFRONT? Hoy: nadie las emite (§39).
3. **Q3 — Meses de una suspensión** (S16). Al reactivarse, ¿se cobran retroactivamente los meses en
   que estuvo suspendido? Hoy: el evento se publica y nadie lo escucha, así que no se emiten.
4. **Q4 — Cambio de plan a mitad de año** (S07, S08). ¿Qué precio y qué descuento tiene el resto del
   año al pasar a anual, y qué pasa con lo ya pagado al volver a mensual?
5. **Q5 — Pago adelantado de cuotas que aún no existen** (S11). ¿Se rechaza o queda saldo a favor?
6. **Q6 — Recargo de mora** (S09). Hoy es un único recargo, calculado sobre el saldo al momento del
   barrido. ¿Es lo querido (frente a recargo sobre el total, o recargo que crece por mes)?
7. **Q7 — Matrícula y cuota en el mismo mes** (S04). 18.10 dice que ambas se emiten; el código emite
   solo una. Confirmar la regla de 18.10 antes de corregirlo.
8. **Q8 — Baja por mora** (S19). ¿Se cancelan las facturas `PENDING` no vencidas del mes? Si el
   alumno paga después, ¿puede reinscribirse? ¿Debe saldar la deuda?
9. **Q9 — Baja voluntaria** (S17, S18). La cuota del mes de la baja, si ya estaba paga, ¿se devuelve?
   Las vencidas (`OVERDUE`) ¿se cancelan o quedan como deuda?
10. **Q10 — Pausa académica** (S24). ¿Paga cuota mientras está `PAUSED`? Hoy el job la incluye.
11. **Q11 — Solo debe finales** (S22). ¿Paga la matrícula de reinscripción? ¿Y qué pasa con cuotas
    anuales ya pagas al pasar a solo-finales a mitad de año? (`EXAM_RIGHT` no se emite: §39.)
12. **Q12 — Becas** (S25, S26). ¿Una beca de cuotas cubre también la matrícula? Hoy se aplica a
    cualquier tipo de cargo y consume una cuota. ¿Aplica a las facturas ya emitidas del mes en que
    se otorga? ¿Vence por cantidad de cuotas o por fecha?
13. **Q13 — Aumentos futuros** (S28). `PriceRevision` solo se puede registrar con vigencia "hoy". ¿Hace
    falta cargar un aumento programado para septiembre?
14. **Q14 — Recuperación tras caída del servidor** (S37, S38). ¿El job mensual debe pasar a correr
    todos los días y emitir "la cuota del mes corriente si falta" (idempotente)? Con eso se resuelven
    de una vez la caída del día 1, el alta tardía (Q1), la reactivación (Q3) y el job que falló a medias
    (Q15). **Es una propuesta de diseño, no una decisión.**
15. **Q15 — Reintento de un job fallado** (S36). ¿Alguien puede disparar la corrida de nuevo (endpoint
    de administración)? **No se verificó** si existe; se verifica al empezar la fase.

## Hallazgos que la fase probablemente expone (todos a confirmar al correr el escenario)

- S04/Q7: `MonthlyInstallmentRowProcessor.java:37-47` elige un solo `feeType` por mes.
- S22: `EXAM_RIGHT` sin emisión (§39).
- S16/Q3: `SuspensionLiftedEvent` sin listener.
- S26/Q12: becas sin filtro de `feeType` en `InvoiceFactory`.
- S29: posible suma de monedas distintas en el dashboard.
- S02: plantilla por año y alumno de agosto.
- Inconsistencia entre `today` por parámetro y `LocalDateTime.now()` dentro de
  `EnrollmentBillingComplianceRowProcessor` (resuelta por 18.12a).

Cada hallazgo confirmado va también a "Deuda técnica y gaps de QA" §39 (regla de Gabriel: los gaps
de QA van al roadmap).

## Organización y costo

### Cantidad y duración (estimación, **sin medir**)

- Escenarios: 43. Tests unitarios: ~10.
- Costos que dominan: el arranque del contexto de Spring + Postgres (una vez, ~10-15 s, compartido
  con el resto de la suite si se reutiliza el contexto), las firmas de jobs diarios y las
  consultas de invariantes (~8 consultas por chequeo, 20-40 ms).
- Estimación por escenario: `DAILY` de 3 años ≈ 1.100 días × 3 jobs ≈ 3.300 corridas ≈ 40-70 s;
  `SPARSE` de 3 años ≈ 10-20 s; corto (1 año o menos) ≈ 3-6 s.
- 3 escenarios `DAILY` (S01, S02, S41) ≈ 3 min; ~12 de 3 años `SPARSE` ≈ 3 min; ~27 cortos ≈ 2 min.
  **Total estimado: 8 a 10 minutos**, más 1-2 minutos por semilla extra en el nocturno.
- **No se midió el tiempo actual de `./mvnw clean verify`.** El primer paso de 18.12b es leerlo de
  los logs de GitHub Actions para decir cuánto agrega y decidir los umbrales de abajo.
- Palancas si se pasa del presupuesto: `SPARSE` por defecto, `DatabaseCleaner` en vez de recrear el
  contenedor, un solo contexto de Spring, reducir alumnos por escenario, y paralelizar clases de
  simulación con una base por clase solo si hace falta (hoy no).

### Perfil de Maven y CI

- `@Tag("simulation")` en todos los tests nuevos (anotación compuesta `@SimulationTest`) y
  `@Tag("simulation-smoke")` en 3 de ellos (S01 corto de 1 año, S40, S35).
- En `backend/pom.xml`: surefire con `<excludedGroups>simulation</excludedGroups>` por defecto
  (propiedad `${excluded.groups}`), y un perfil `-Psimulation` que lo invierte
  (`<groups>simulation</groups>`). Un `./mvnw clean verify` sin perfil **sigue corriendo todo lo de
  hoy más el humo** (~1 min); no hace falta que nadie cambie su comando.
- En `.github/workflows/ci.yml`: un job nuevo `backend-simulation` **en paralelo** al job `backend`,
  `./mvnw verify -Psimulation`; no alarga el tiempo de pared del PR. Tradeoff: GitHub no
  deja requerir un check que se saltea por filtro de paths (queda en "pendiente" y bloquea),
  así que el job corre siempre y su primer paso decide si hay algo que simular con
  `dorny/paths-filter` (`billing/**`, `enrollment/**`, `graduation/**`, `shared/time/**`,
  `db/migration/**`, `simulation/**`): si no hay, sale en verde en segundos.
- **Nocturno** (`schedule` en `develop`): perfil `simulation` completo con 20 semillas del generativo
  y la matriz `-Duser.timezone` ∈ {UTC, America/Argentina/Buenos_Aires, Asia/Tokyo}. Falla ⇒ issue
  automático con la semilla.
- **Antes de mergear a `master`** (release): el job completo es requisito.
- Convención de PR (workflow-git): antes de abrir un PR de billing, corrida local de
  `./mvnw verify -Psimulation` (8-10 min); el humo ya corre en `verify` normal.

### Orden de trabajo

1. **18.12a** (reloj), 4 commits por módulo, suite existente verde sin tocar tests. Se puede
   hacer ya, sin esperar preguntas.
2. **18.12b-1**: `MutableClock`, `Timeline`, `DatabaseCleaner`, `Ledger`, `BillingInvariants` con
   sus tests unitarios y S35 + S01 corto como primer vertical.
3. **18.12b-2**: escenarios ✅ (los que no dependen de decisiones). Cada fallo inesperado es un
   hallazgo: se documenta, no se arregla en esta fase.
4. **18.12b-3**: escenarios ⚠ y ❓ como caracterización, perfil Maven y CI.
5. Con las respuestas de Gabriel, los `@Disabled` se habilitan fase por fase (cada decisión tiene su
   propia fase de implementación, y su escenario ya escrito la valida).

## Verificación

- 18.12a: `./mvnw clean verify` en verde sin modificar ningún test existente, y `TimeZoneContextTest`
  con los cuatro tests nuevos. Regla ArchUnit en verde con la línea base congelada.
- 18.12b: `./mvnw verify -Psimulation` en verde (con los `@Disabled` documentados), con un
  invariante roto a propósito para ver que el escenario falla con el reloj y la tabla del
  alumno en el mensaje, y una corrida con `-Duser.timezone=Asia/Tokyo` para confirmar que no
  depende del host.
