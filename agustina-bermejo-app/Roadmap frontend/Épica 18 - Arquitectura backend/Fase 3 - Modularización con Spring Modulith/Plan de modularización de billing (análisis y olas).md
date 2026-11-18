# Plan de modularización de billing (análisis y olas)

Fecha: 2026-10-31. Autor: analista (solo lectura). Base medida: `origin/develop` @ 24c0a045 (`git grep` sobre imports; no se corrió Maven). Reglas: ADR 0002 y `docs/context/modules.md`.

## 0. Cómo leer los números (honestidad de la medición)

- Medido: imports `com.red_escuela.backend.<modulo>.*` en `backend/src/main/java/.../billing` (1.992 archivos) que NO caen en `<modulo>.api`. Es un conteo de líneas `import`, no de aristas Modulith.
- No medido (requiere Maven/ModularityTest, marcado "estimado"): los `COUNT` de `billing.txt` (academicstructure 81, enrollment 143, evaluation 7, identity 10) son techos del baseline; no coinciden con los imports (academicstructure: 28 imports vs. 81, que ya está obsoleto porque ModularityTest mide ~37; identity: 70 imports vs. COUNT 10). Modulith cuenta aristas por tipo usado (llamadas, parámetros, campos), no por import. Por eso la ganancia por ola se expresa en imports eliminados (medido) y en COUNT (estimado, proporcional).
- Billing está POR ENCIMA de enrollment/academicstructure/identity/evaluation: billing → ellos es dirección permitida, pero solo vía `<modulo>.api` concreta (sin interfaz). Las violaciones son uso de repositorios, entidades, servicios y excepciones internas.
- Al revés (enrollment/evaluation/academicstructure → billing) es hacia arriba: solo evento o `*Port`. graduation/announcement → billing es hacia abajo: `billing.api` concreta (ya existe con 20 tipos).

## 1. Violaciones billing → módulos de abajo, por tipo destino

Imports fuera de `api`: enrollment 120, academicstructure 28, identity 69, evaluation 3 (total 220).

### 1.1 enrollment (120 imports)
| Tipo destino | Imports | Dónde (capa/archivos principales) |
|---|---|---|
| `entity.ProgramEnrollment` | 22 | service (RecurringFeeWindow, InvoicePlanningContextLoader, SuspendedEnrollmentClosure, MonthlyInstallmentRowProcessor, InvoiceQuery), usecase (paymentplan, invoice), dto (4), entity.PaymentPlanSelection (@ManyToOne), events.SuspensionLiftedEvent, operation.CohortPromotionAcquirer, invoice.service (InvoiceViewLoader, InvoiceIssuingRequestFactory, InvoiceView) |
| `entity.CourseEnrollment` | 18 | mismo patrón (par simétrico) |
| `repository.ProgramEnrollmentRepository` | 14 | service, usecase (paymentplan, invoice, dashboard), controller.MeInvoiceController, collections.EnrollmentPaymentStandingService, invoice.InvoiceViewLoader, YearBillingConfiguredListener, ProgramEnrollmentBillingSetup |
| `repository.CourseEnrollmentRepository` | 11 | idem |
| `exception.ProgramEnrollmentNotFoundException` / `CourseEnrollmentNotFoundException` | 8 / 7 | casi todos acompañan a un `findById` del repo |
| `entity.ProgramEnrollmentStatus` / `EnrollmentStatus` | 8 / 4 | repository.PaymentPlanSelectionRepository, run.MonthlyInvoiceCandidateFinder, dashboard.GetFinancialDashboardService, services de cierre |
| `service.ProgramEnrollmentService` | 2 | InvoicePlanningContextLoader, SuspendedEnrollmentClosureService |
| Otros (1 cada uno) | 6 | `usecase.OnlineOnlyEnrollmentLookup` (invoice), `usecase.EnrollmentLifecycleQuery` (collections), `repository.EnrollmentFeeExemptionRepository` + `exception.EnrollmentFeeNotPaidForTermException` + `InvalidWindowConfigurationException` (EnrollmentFeeRequirementService / PaymentPlanOptionBuilder), `events.CourseEnrollmentConfirmedByAdmissionPaymentEvent` (invoice) |

Por capa de billing: service 62 imports (todos los destinos), usecase 57, invoice 16, entity 14, dto 10, payment 9, authorization 6, controller 5, operation 4, events 4, repository 3, collections 3, run 2, note 2, discount 2, configuration/annualupfront/account 1.

### 1.2 academicstructure (28 imports)
`entity.Program` 7, `entity.Term` 5, `entity.Course` 4, `repository.TermRepository` 3, `repository.ProgramRepository` 3, `exception.ProgramNotFoundException` 2, y 1 de cada: `SubjectRepository`, `CourseRepository`, `Subject`, `TermNotFound/SubjectNotFound/CourseNotFound`.
Origen: `usecase/cohort/CreateProgramYearBillingTemplateService` (8), `usecase/paymentplan/CreatePaymentPlanOptionFor{Program,Course}Service` (3+3), `service/EnrollmentFeeRequirementService`, `service/InvoicePlanningContextLoader`, `service/SuspendedEnrollmentClosureService`, `service/AdHocInvoiceRequestResolver` (Subject), `service/BillingConfigurationAlertService`, `invoice/service/InvoiceIssuingRequestFactory`, y 3 entidades con @ManyToOne: `ProgramYearBillingTemplate` (Program, Term), `PaymentPlanOption` (Course, Program), `BillingConfigurationAlert` (Program).

### 1.3 identity (69 imports)
`entity.Person` 38 (de ellos 17 son `@ManyToOne` `createdBy/updatedBy/reviewedBy/requestedBy/decidedBy`, auditoría en: BankTransferReceipt, BillingPeriod, PaymentGatewayConfig, PaymentGatewayConfigChange, PaymentPlanOption, PaymentPlanSelection, ProgramCohort, ProgramYearBillingTemplate, AuthorizationRequest; el resto en usecase 12, authorization 4, payment 3, dto 2, events 2, operation 2), `service.CurrentPersonService` 16 (usecase 6, authorization, controller 2, payment, discount, note, account, configuration), `service.CurrentStudentService` 10 (payment 5, controller, discount, note, annualupfront), `repository.StudentRepository` 2 (PaymentReceiptPersister, GetStudentBillingOverviewService), `exception.StudentNotFoundException` 2, `entity.Student` 1 (ListDebtorsService).

### 1.4 evaluation (3 imports)
Solo `service/AdHocInvoiceRequestResolver` (ExamBoardRegistration + Repository + NotFoundException).

## 2. Qué cubre hoy cada api y qué método mínimo falta

### 2.1 Finders existentes (develop)
- enrollment.api: `SectionEnrollmentFinder` (sección, inscripciones activas), `ProgramEnrollmentFinder` (find por id, por studentId, allById), `BillingEnrollmentFactsFinder` (ref de plantilla de billing, fechas de término del curso), `EnrollmentNameFinder` (nombres por ids programa/curso), `EnrollmentReminderTargetFinder`, `WithdrawalFactsFinder`, `EnrollmentWithdrawalBillingPort`, `CourseEnrollmentApplicationCancellationPort`, `AdmissionApplicationExpiryPort`, `ProgramEnrollmentGraduationRecorder`, `ProgramProgressReader`, `SectionEnrollmentOutcomeRecorder`, `LateExamApprovalChecker`.
- academicstructure.api: `AcademicReferenceFinder`, `CourseCatalogFinder`, `ProgramCurriculumFinder`, `SectionFinder`, `TermEnrollmentWindowFinder`, `OfferingCurrencyFinder`, `BusinessDayCalendar`, `HolidayFinder`, etc. No hay finder que devuelva Program/Term/Course/Subject para existencia o para referencia JPA.
- identity.api: `StudentFinder` (devuelve entidad Student, con y sin lock), `PersonNameFinder`, `PersonContactFinder`, `StudentExistenceChecker`, `StudentEnrollmentActivityPort`, `StudentEnrollmentEligibility`, `PersonRoleNamesFinder`. NO hay acceso al "actor actual" (CurrentPerson/CurrentStudent).
- evaluation.api: `EnrollmentGradeScoresFinder`, `GradeItemFinder`, `SectionEvaluationSchemeFinder`. Nada de mesas/ExamBoardRegistration.

### 2.2 Faltantes por grupo (nombres propuestos, firmas solo con ids/valores/records de api)
| Grupo | Resuelve | Método/especialista propuesto | Cobertura |
|---|---|---|---|
| E1 lecturas de inscripción por id | 8+7 NotFound, 14+11 repos (los `findById`), ~25 usos service/usecase | `ProgramEnrollmentFinder.requireById(id)` y `CourseEnrollmentFinder.requireById(id)` (nuevo, simétrico; lanza excepción de api) devolviendo record `EnrollmentBillingView(id, studentId, status, programId/courseId, termId, cohortId, templateId, withdrawal...)` | Alta |
| E2 consultas agregadas por estado | `GetFinancialDashboardService`, `MonthlyInvoiceCandidateFinder`, `PaymentPlanSelectionRepository` (enum Status) | `EnrollmentStatusReader.countByStatus(...)`, `listIdsByStatus(Set<EnrollmentStatus>)`; exponer `EnrollmentStatus` / `ProgramEnrollmentStatus` como enums en api (`EnrollmentLifecycleStatus`) | Media: los enums hoy son entity |
| E3 consultas de estudiante | `GetStudentBillingOverviewService`, `MeInvoiceController`, `EnrollmentPaymentStandingService`, `YearBillingConfiguredListener` | `ProgramEnrollmentFinder.findIdsByStudentId`, `CourseEnrollmentFinder.findIdsByStudentId`, `findActiveByProgramAndYear(programId, termId)` | Media |
| E4 gate de matrícula | `EnrollmentFeeExemptionRepository`, `EnrollmentFeeNotPaidForTermException`, `InvalidWindowConfigurationException` | `EnrollmentFeeExemptionFinder.isExempt(programEnrollmentId, termId)`; las excepciones tienen que pasar a ser propias de billing o a `api` | Baja: las excepciones nacen en enrollment pero las lanza billing |
| E5 `ProgramEnrollmentService` | 2 usos | revisar qué métodos se llaman (probablemente `suspend/reactivate`): puerto `EnrollmentSuspensionPort` en api | No medido el método exacto |
| E6 `OnlineOnlyEnrollmentLookup`, `EnrollmentLifecycleQuery` | 2 usecases de enrollment usados desde billing | promover a especialista api (ya definido por ADR 0002: "los usecases no se exponen") | Bajo, mecánico |
| A1 referencias académicas | 28 imports | `AcademicReferenceFinder.programExists/termById/courseById/subjectById` devolviendo `ProgramRef/TermRef/CourseRef/SubjectRef` (records de api con id, nombre, moneda, fechas de término) | Alta salvo @ManyToOne |
| I1 actor actual | 26 imports (`CurrentPersonService` 16 + `CurrentStudentService` 10) | `CurrentActorFinder.currentPersonId()` / `currentStudentId()` en identity.api. Es la mayor palanca de identity y no toca plata | Alta |
| I2 estudiante | 4 imports | `StudentFinder` ya existe; falta `existsById` (cubierto por `StudentExistenceChecker`) y `StudentSummary(id, personId, name)` para `ListDebtorsService` y `PaymentReceiptPersister` | Alta |
| V1 evaluación | 3 imports | `ExamBoardRegistrationFinder.requireById(id)` en evaluation.api (subjectId, studentId, term) | Alta |

### 2.3 Lecturas de entidades ligadas por @ManyToOne (deuda declarada, no se cambia el modelo)
No se arreglan con finders; son un campo `private X x` en una entidad de billing. Se registran como excepciones en el baseline (o `allowedDependencies`) y se documentan en la deuda técnica: Person (9 entidades: `createdBy`, etc.), `Program`/`Term`/`Course` (`ProgramYearBillingTemplate`, `PaymentPlanOption`, `BillingConfigurationAlert`), `ProgramEnrollment`/`CourseEnrollment` (`PaymentPlanSelection`). Total medido: 18 campos @ManyToOne / 14 imports en `billing/entity`, más `authorization.domain.AuthorizationRequest`, `payment.domain.PaymentGatewayConfigChange`, `dto.*Response`. La salida limpia (reemplazar por `Long id`) cambia el modelo y la migración; no entra en este plan. Estimado: estas aristas fijan un piso de ~20 en COUNT y mantienen billing<->identity/enrollment/academicstructure como ciclo hasta que se cambie el modelo (a decidir con Gabriel).

## 3. Dependencias hacia billing desde módulos de abajo

Medido (imports fuera de `billing.api`/`billing.events`): enrollment 65 COUNT (≈ 48 imports), graduation 21 COUNT (7 imports), announcement 8 (3 imports), evaluation 2 (2 imports), academicstructure 2 (2 imports).

| Origen | Tipo billing usado | Cantidad | Ya hay puerto/evento | Falta (nombre propuesto) |
|---|---|---|---|---|
| enrollment | `invoice.domain.Invoice` (+ `InvoiceRepository`, `InvoiceIssuingService`, `InvoiceIssuingRequestFactory`, `InvoiceIssuingResult`, `FeeType`, `ProgramAdmissionInvoiceIssuer`) en CourseEnrollmentApplication/ApproveProgramEnrollmentApplication | ~12 | Parcial: `AdmissionInvoicePaidEvent`, `CourseEnrollmentApplicationCancellationPort`, `AdmissionApplicationExpiryPort` | `AdmissionInvoiceIssuerPort` (hacia arriba: puerto en enrollment.api que implementa billing; `issueCourseAdmission(applicationId)`, `issueProgramAdmission(...)`) y `AdmissionInvoiceStatusPort.findByApplication(id)` (lectura) |
| enrollment | `entity.ProgramYearBillingTemplate` + Repository + 2 excepciones, `ProgramCohort` + Repository + 2 excepciones + `ProgramCohortService` | ~19 | No | `BillingTemplateCatalogPort` (templateExistsForProgramAndTerm, requireTemplateRef) y `ProgramCohortPort` (requireCohort, resolveForApplication). Son datos de billing que enrollment guarda como @ManyToOne (`ProgramEnrollment`, `EnrollmentFeeExemption`, `ProgramEnrollmentApplication`): deuda declarada |
| enrollment | `service.EnrollmentFeeRequirementService` (3) + `EnrollmentFeeObligationResponse` | 3 | `EnrollmentPaymentEligibilityPort` / `EnrollmentDebtGuard` (D-185: el segundo ya está en `billing.api`) cubre la deuda, no el gate de matrícula | `EnrollmentFeeGatePort.requireFeePaid(studentId, programId, termId)` |
| enrollment | `service.ProgramEnrollmentBillingSetup` (listener de admisión) | 1 | evento `AdmissionInvoicePaidEvent` | cambiar la llamada directa por escucha del evento |
| enrollment | `payment.usecase.SubmitCourseAdmissionReceiptUseCase`, `entity.BankTransferReceipt(Status)` | 4 | `billing.api.AdmissionReceiptLookup` / `BankTransferAdmissionReceiptLookup` (parcial) | extender `AdmissionReceiptLookup.statusOf(applicationId)` y puerto `AdmissionReceiptSubmissionPort` |
| enrollment | `dto.InvoiceResponse`, `CreateAdHocInvoiceRequest`, `AdvanceBillingYearRequest`, `usecase.invoice.CreateAdHocInvoiceFor*UseCase` (controllers de enrollment) | 7 | No | mover los endpoints `.../ad-hoc-invoice` y `advance-billing-year` al controller de billing (los usecases son de billing); el controller de enrollment se queda sin la ruta |
| enrollment | `entity.EnrollmentPaymentStatus` (EnrollmentReminderTargetFinder) | 1 | `billing.api.EnrollmentPaymentStandingQuery/View` | usar `EnrollmentPaymentStandingView` |
| graduation | `service.InvoiceQueryService` (3), `PendingDebtException` (2), `EnrollmentFeeRequirementService` (1) + `EnrollmentFeeRequirementScope` (1) | 7 | `billing.api.EnrollmentDebtGuard` | extender `EnrollmentDebtGuard` con `assertNoPendingDebt(studentId)` y exponer `PendingDebtException` en api; `EnrollmentFeeGate` para certificado |
| announcement | `BatchExecutionLog`/`Repository`/`Status` (ScheduledAnnouncementDispatchJob) | 3 | No | extraer a `shared` (`BatchExecutionLog` no es dominio de billing: log genérico de jobs) |
| evaluation | `EnrollmentFeeRequirementService`, `EnrollmentFeeRequirementScope` (ExamBoardRegistrationService) | 2 | No | `EnrollmentFeeGatePort` (mismo que enrollment) |
| academicstructure | `ProgramPricingResponse`, `CoursePricingResponse` (controllers) | 2 | No | mover el campo de precios a un endpoint de billing o componer en el controller superior (`billing`) |

Puertos ya existentes (verificado en develop): `billing.api.EnrollmentDebtGuard` (implementado por `InvoiceDebtEnrollmentGuard`; es la forma del D-185 en uso), `billing.api.EnrollmentPaymentStandingQuery`, `VersionedYearEnrollmentFeeTermsLookup`, `WithdrawalCorrectsLateFeesPort`, `AdmissionReceiptLookup`, y eventos `billing.events.*` (`PaymentReceiptApprovedEvent`, `EnrollmentWithdrawnForBillingEvent`, etc.). Los nombres `EnrollmentPaymentEligibilityPort`/`OutstandingDebtPort` no existen como tipos en develop (grep): en el código solo está `EnrollmentDebtGuard`. Dato a confirmar con el doc D-185.

## 4. Olas propuestas (≤120k plataforma c/u)

Principio: primero lo que no toca archivos que el motor cambia (finders nuevos en los módulos de abajo, aditivos); después cambios en billing en lotes por subpaquete, cada uno bajo compuerta por PR abierto de Épica 22.

Archivos que hoy tocan los agentes del motor (medido por `git status` de sus worktrees; no hay PR abiertos, solo #117 de otra épica):
- 11b-4b1 (`v2-11b-4b1-approver`): `billing/invoice/{operation,repository,service,exception}`, `billing/run/{repository,service}` (InvoiceIssuingOperation, InvoiceRepository, EnrollmentBackedInvoiceIssuingContextLoader, DraftInvoiceLineRepository, MonthlyInvoiceRunRepository + nuevos DraftInvoiceBatchApprover, StudentSnapshotFinder, MonthlyRunDraftReviewer).
- D-510 (`d510`): `billing/collections/{repository,service,operation}`, `billing/configuration/{domain,service}`, `academicstructure/api/BusinessDayCalendar`, migración V164.
- Pago anual 08c-b / 08d / 08e / 08f: `billing/annualupfront/**` (controller, domain, dto, exception), más `billing/invoice` y planificador de cuotas (08d "planificador que saltea meses reservados", "bloqueo de cambio de plan") => `billing/planning`, `billing/usecase/paymentplan`. 08e/08f aún no tienen rama.

| Ola | Contenido | Subpaquetes de billing que toca | Conflicto con motor | Imports -> | Tamaño |
|---|---|---|---|---|---|
| B0 | APIs nuevas en los módulos de abajo, solo aditivas: `CurrentActorFinder` (I1), `StudentSummary`/`StudentFinder` (I2), `AcademicReferenceFinder` ampliado (A1), `ExamBoardRegistrationFinder` (V1), `ProgramEnrollmentFinder/CourseEnrollmentFinder.requireById` + `EnrollmentBillingView` (E1), `findIdsByStudentId` (E3), enums de estado en api (E2). No se modifica billing. | ninguno | Nulo. D-510 toca `academicstructure/api/BusinessDayCalendar` (distinto archivo) | 0 | 1 paquete ≈ 90k |
| B1 | Migrar `CurrentPersonService/CurrentStudentService` y `Person` (donde no sea @ManyToOne) a `CurrentActorFinder` / ids. | usecase/{cohort,billingperiod,paymentreceipt,paymentgateway,...}, controller, authorization, account, note, discount, payment | BAJO-MEDIO: son líneas de import/constructor; 11b-4b1 y D-510 no tocan estos usecase. 08c-b/08d tocan `annualupfront` (1 línea CurrentStudentService) | -26 a -35 | 1 paquete ≈ 100k |
| B2 | Reemplazo academicstructure y evaluation: Program/Term/Course/Subject/ExamBoard por `*Ref` y finders (excepto @ManyToOne). | usecase/{cohort,paymentplan}, service (EnrollmentFeeRequirement, BillingConfigurationAlert, AdHocInvoiceRequestResolver) | MEDIO: `EnrollmentFeeRequirementService` y `InvoicePlanningContextLoader` (planning) los pueden tocar 08d/08e | -22 acad, -3 eval | 1 paquete ≈ 80k |
| B3 | enrollment lecturas SIN plata: dashboard (`GetFinancialDashboardService`), `ListDebtors`, `GetStudentBillingOverview`, `MeInvoiceController`, dtos de status, `EnrollmentPaymentStandingService`, `YearBillingConfiguredListener`. | usecase/{dashboard,invoice}, controller, dto, collections/service | MEDIO: `collections/service` lo toca D-510 | -35 enrollment | ≈ 110k |
| B4 | enrollment lecturas que alimentan emisión/cobro: `InvoicePlanningContextLoader`, `CourseInvoicePlanningContextLoader`, `RecurringFeeWindowService`, `MonthlyInstallmentRowProcessor`, `SuspendedEnrollmentClosureService`, `InvoiceViewLoader`, `InvoiceIssuingRequestFactory`, `CohortPromotionAcquirer`, usecases `CreateAdHoc*`, `Select/GetOwn*` | service, invoice/service, operation, usecase/{invoice,paymentplan}, run | ALTO: 11b-4b1 toca `invoice/service`, `invoice/operation` y `run/repository`; 08d/08e/08f tocan planning y paymentplan | -50 enrollment | 2 paquetes ≈ 110k c/u |
| B5 | Puertos hacia arriba (3): `EnrollmentFeeGatePort`, `AdmissionInvoiceIssuerPort`, `BillingTemplateCatalogPort`/`ProgramCohortPort`; mover endpoints ad-hoc a billing; `AdmissionReceiptLookup` ampliado; `BatchExecutionLog` a `shared`; graduation y announcement a `billing.api`. | enrollment/graduation/evaluation/announcement + billing/{usecase/invoice,payment,api} | MEDIO-ALTO: `invoice` y `payment` lo toca 11b-4b1; las migraciones de módulos de arriba no. | enrollment -45 COUNT, graduation -21, announcement -8, evaluation -2, academicstructure -2 | 2 paquetes |
| B6 | Excepciones y enum de estado propios: reemplazar `ProgramEnrollmentNotFoundException`, `InvalidWindowConfigurationException`, `EnrollmentFeeNotPaidForTermException` por excepciones de api; actualizar baseline y `cycles.txt`; registrar los @ManyToOne como deuda. | exception + tests | BAJO | -15 | 1 paquete ≈ 60k |

Orden: B0 -> B1 -> B2 -> B3 -> B5 (módulos de arriba, sin tocar el flujo de plata) -> B4 -> B6. B4 es lo último porque es lo que más choca con el motor.

## 5. Riesgos de plata

- No pueden ir en paralelo con el motor (compuerta por PR abierto, no por rama): B4 completo (emisión, cuotas, cierres de suspendidos, ventana de cuota recurrente y planificador) mientras haya PR/worktree sobre `billing/invoice/{operation,service,repository}`, `billing/run`, `billing/planning` o `billing/usecase/paymentplan` (11b-4b1, 08d, 08e/08f). Razón: cambia el origen de datos de montos, fechas de cuota y estados que alimentan la emisión; un merge mal resuelto cambia importes o fechas sin romper compilación. Respetar el Registro de decisiones D-xxx (nunca contradecir).
- B5 parte "gate de matrícula" y "admisión": cambia la consistencia síncrona (el módulo de abajo llama al puerto que implementa billing). Todo lo que mueve plata o estado de inscripción debe quedar síncrono (modules.md). Se prohíbe resolverlo con evento asincrónico.
- B1/B2/B3 son de bajo riesgo de plata: leen ids y metadatos. Test requerido: ITs existentes de billing (EnrollmentPaymentStandingIT, MonthlyRunDraftReviewIT, etc.) más escenarios de tiempo del motor; no se corrió ninguno aquí.
- D-510 y 11b-4b1 hoy están sin commit en sus worktrees (cambios locales, ahead=0): cualquier ola que toque sus archivos debe esperar su PR; marcar la compuerta con `gh pr list` + `git worktree list` al lanzar cada ola.
- Reglas de mocking: no hay riesgo en migraciones SQL (ninguna ola agrega migración; V164 es de D-510).

## 6. Ganancia estimada por ola y ciclos

Las cifras de COUNT son estimadas (proporcionales a imports eliminados; Modulith cuenta distinto).

| Ola | billing→enrollment | →academicstructure | →identity | →evaluation | hacia billing | Ciclos que rompe |
|---|---|---|---|---|---|---|
| B0 | 0 | 0 | 0 | 0 | 0 | 0 |
| B1 | 0 | 0 | -6 a -8 de 10 (el piso son los @ManyToOne Person) | 0 | 0 | 0 |
| B2 | 0 | -20 de 37 real | 0 | -7 (todo) | 0 | 0 |
| B3 | -45 de 143 | 0 | 0 | 0 | 0 | 0 |
| B5 | 0 | 0 | 0 | 0 | enrollment -45 de 65, graduation -21, announcement -8, evaluation -2, academicstructure -2 | billing<->graduation (el último), evaluation->billing |
| B4 | -70 de 143 | -5 | 0 | 0 | 0 | ninguno aislado |
| B6 | -15 | 0 | 0 | 0 | 0 | 0 |

Piso esperado tras todas las olas, estimado: ~20 aristas @ManyToOne (Person, Program/Term/Course, ProgramEnrollment/CourseEnrollment) + el resto de enrollment->billing de @ManyToOne (ProgramYearBillingTemplate, ProgramCohort: ~12). Con ese piso `cycles.txt` conserva billing<->enrollment, billing<->identity, billing<->academicstructure (3 de las 7 líneas con billing). Rompe de forma real: billing<->graduation, billing<->evaluation, billing<->attendance y billing<->shared (4 de 7). Para eliminar los 3 restantes hay que quitar los @ManyToOne (decisión de modelo, fuera de este plan). Estimado, no medido con Maven.

## 7. Qué no se pudo medir sin Maven

- COUNT real de `ModularityTest` por módulo destino (los números del baseline son techos).
- Si la `CurrentPersonService` está o no cubierta por una regla de `shared`.
- El método exacto que billing llama de `ProgramEnrollmentService` (E5).
- Estado final de los PRs 08e/08f (no hay rama todavía) y de 11b-4b2.
