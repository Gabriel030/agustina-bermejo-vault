---
proyecto: agustina-bermejo-app
tipo: auditoría y plan
estado: análisis (31-oct-2026), sin código; preguntas de la sección 5 respondidas el 31-oct-2026 (ver [[Decisiones del apagado de billing (31-oct)]])
---

# Auditoría del apagado de billing y plan de la consola (31-oct-2026)

Pedido de Gabriel: **garantizar** que billing (no entra en el MVP) pueda estar apagado y que pantallas, rutas, endpoints, jobs, listeners y notificaciones queden apagados; lo activa el administrador de plataforma (Gabriel), por ahora **no** el director. Diseño previo: [[Épica 19 - Venta multi-instituto]] y [[Plan de implementación - Consola de features]] (28-oct).

**Método y límites.** Todo medido con `git grep`/`git show` sobre `origin/develop` `f054bf20` (31-oct). Los conteos de controllers y endpoints salen de un script que lee `@RestController` + `@RequestMapping` de clase + `@Get/Post/Put/Delete/PatchMapping` (no ejecuta Spring: no ve rutas generadas dinámicamente; para eso está el test T1 de la sección 3, que usa el `MappedEndpointCatalog` que ya existe en `backend/src/test/java/com/red_escuela/backend/security/`). No corrí Maven ni la app. Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo que diga otra cosa.

## 1. Inventario medido

### Resumen

| Superficie | Cantidad | Dónde |
|---|---|---|
| Controllers de billing | **42** (de 94 en toda la app) | `billing/**/controller` |
| Endpoints de billing | **142** (73 GET, 69 escritura) en 31 raíces de ruta | idem |
| Endpoints de facturación **fuera** de `billing` | **11** (8 en enrollment, 1 en graduation, 2 en notification) | ver 1a |
| `@Scheduled` en toda la app | 19 | |
| `@Scheduled` de billing | **12** (+ 10 pasos del pipeline nocturno, que cuelgan de `NightlyBillingJob`) | 1b |
| Métodos listener (`@ApplicationModuleListener`/`@EventListener`) | 73 en total: billing 16 (14 clases), notification 50 (23 clases), enrollment 3, identity 2, evaluation 1, shared 1 | 1c |
| Tipos de evento publicados por billing | 50 archivos en `billing/events` | |
| `NotificationType` | 47 valores; **33 de facturación**, 14 académicos | 1d |
| `NotificationTopic` | 7; 4 son de billing (`BILLING_CONFIGURATION_SUPERVISION`, `DISCOUNT_SUPERVISION`, `PAYMENT_REVERSAL_SUPERVISION`, `BILLING_RUN_SUPERVISION`) y 1 mixto (`ENROLLMENT_SECRETARIAT`) | |
| `DeliveryCategory` | 1 valor (`COLLECTION_REMINDER`), de billing | |
| Rutas de frontend de billing | **26** (8 alumno, 18 staff), 121 de 411 archivos de `frontend/src` están en `features/billing` | 1e |
| Bloques de billing dentro de pantallas de otros módulos | **11 archivos** del front | 1e |
| Violaciones módulo núcleo → billing en la línea base de Modulith | **98**: enrollment 65, graduation 21, announcement 8, academicstructure 2, evaluation 2 | 1f |
| Entidades JPA de billing | 54 (53 tablas), de 129 tablas creadas en 148 migraciones (última `V163`) | 1g |

### 1a. Endpoints y controllers

Billing, por controller (cantidad de endpoints; ruta base cuando el controller tiene `@RequestMapping` de clase):

| Paquete | Controllers (endpoints) |
|---|---|
| `billing/controller` (12) | `MeInvoice` 7 (`/me`), `ProgramYearBillingTemplate` 7, `PaymentGatewayConfig` 4 (`/payment-config`), `BankTransferReceipt` 4 (`/bank-transfer-receipts`), `Invoice` 3, `FinancialDashboard` 2, `LatePaymentSettings` 2, `BillingPeriod` 2, `PaymentPlanOption` 2, `PaymentPlanSelection` 2, `BillingConfigurationAlert` 1, `MpWebhook` 1 (`POST /payments/mp-webhook`, **público**, `config/SecurityConfig.java:65`) |
| `billing/payment/controller` (9) | `Refund` 8, `RefundPreview` 4, `StudentPayment` 4, `PaymentReversal` 3, `PaymentReversalPreview` 3, `BankTransferReceiptSubmission` 2, `StudentCreditBalance` 2 |
| `billing/discount/controller` (3) | `StudentDiscount` 10, `DiscountDefinition` 5, `Promotion` 5 |
| `billing/run/controller` (5) | `MonthlyInvoiceRun` 5, `BillingRun` 4, `BillingRunAlert` 1, `ManualMonthlyInvoiceIssuance` 1, `MonthlyInvoiceSimulation` 1 |
| `billing/annualupfront/controller` (3) | `AnnualUpfrontRequestView` 6, `AnnualUpfrontQuote` 2, `AnnualUpfrontRequest` 2 |
| `billing/configuration/controller` (2) | `CollectionReminderSchedule` 8, `CollectionReminderSettings` 3 |
| `billing/collections/controller` (3) | `EnrollmentPaymentStanding` 4, `CollectionReminderImpact` 1, `OverdueContactList` 1 |
| `billing/note/controller` (2) | `CreditNote` 3, `InvoiceCancellation` 2 |
| `billing/pricing`, `authorization`, `account`, `reporting` (5) | `Price` 6, `AuthorizationRequest` 5, `CurrentAccountAllocation` 1, `BillingMetrics` 2, `StudentBillingOverview` 1 |

Raíces de ruta con más endpoints (útil para el chequeo por prefijo): `/me` 23, `/students` 14, `/billing-configuration` 11, `/program-enrollments` 9, `/course-enrollments` 7, `/monthly-invoice-runs` 7, `/authorization-requests` 5, `/payments` 5, `/programs` 5, `/discount-definitions` 5, `/prices` 5, `/bank-transfer-receipts` 4, `/invoices` 4, `/payment-config` 4, `/billing-runs` 4.

**Endpoints de facturación que viven fuera de `billing` (11).** Estos no los captura ningún `@RequiresModule` puesto "en los controllers de billing":
- `enrollment/controller/EnrollmentFeeController` (5): `POST /program-enrollments/{id}/enrollment-fee-exemptions`, `POST /enrollment-fee-exemptions/{id}/revoke`, `GET /program-enrollments/{id}/enrollment-fee-exemptions`, `GET /program-enrollments/{id}/enrollment-fee-status`, `GET /me/program-enrollments/{id}/enrollment-fee-status`.
- `enrollment/controller/CourseEnrollmentController` `POST /course-enrollments/{id}/invoices/ad-hoc`, `ProgramEnrollmentController` `POST /program-enrollments/{id}/invoices/ad-hoc` y `POST /program-enrollments/{id}/advance-billing-year`.
- `graduation/controller/GraduationRequestController` `POST /graduation-requests/{id}/verify-debt`.
- `notification/controller` `GET /notification-metrics/collection-reminders` y `GET /notification-deliveries/simulated` (mails simulados de recordatorios).

**Endpoints de billing que en realidad son académicos o de catálogo (no se pueden apagar a ciegas).** `ProgramYearBillingTemplateController` expone `GET /programs/{id}/cohorts` y `PATCH /cohorts/{id}/entry-fee-discount`: las **cohortes** son necesarias para inscribirse a una carrera (`ProgramEnrollmentService` importa `ProgramCohort` y `ProgramCohortRepository` de billing). Si se pone `@RequiresModule` a todo el controller, con billing apagado no se pueden listar cohortes. Es la pregunta R1/Q7 del plan, todavía abierta. Además `CourseController` y `ProgramController` (academicstructure) devuelven `CoursePricingResponse`/`ProgramPricingResponse` de billing (precios en el catálogo público), y `ProgramEnrollmentApplicationResponse` embebe `Invoice` y `AdmissionReceiptSummary`.

**Orden de filtros.** El plan dice que `@RequiresModule` responde 404. Un anónimo o un rol sin permiso hoy recibe 401/403 antes que un 404; el test T1 (sección 3) tiene que fijar qué se espera con y sin autenticación para que el apagado no sea distinguible de "ruta inexistente".

### 1b. Jobs y pipeline nocturno

`@Scheduled` de billing (12), todos con `zone = "${app.timezone}"`; ShedLock presente:

| Job | Cron | Qué hace |
|---|---|---|
| `billing/run/operation/NightlyBillingJob` | `NightlyBillingSchedule.NIGHTLY_CRON` | llama `NightlyBillingRunner.runNightlyBillingSteps(fecha, SCHEDULED)` |
| `…/MonthlyInvoiceIssuanceJob` | const `CRON` | emisión mensual |
| `…/MonthlyInvoiceSimulationJob` | const `CRON` | simulación previa |
| `…/FailedInvoiceRetryJob` | const `CRON` | reintentos |
| `…/MissedBillingRunAlertJob`, `MissedMonthlyInvoiceRunAlertJob` | const `CRON` | vigías (publican eventos de alerta) |
| `billing/authorization/service/ExpireAuthorizationRequestsJob` | `0 15 0 * * *` | vence pedidos de autorización |
| `billing/configuration/service/ActivateDueConfigurationVersionsJob` | `0 5 0 * * *` | activa versiones de configuración |
| `billing/pricing/service/ActivateDuePriceVersionsJob` | `0 5 0 * * *` | activa versiones de precio |
| `billing/note/service/AdmissionApplicationExpiryJob` | `0 20 0 * * *` | vence solicitudes de admisión sin pago |
| `billing/payment/service/IdempotencyRecordCleanupJob` | `0 30 3 * * *` | limpieza |
| `billing/payment/service/OverdueReceiptReviewAlertJob` | `0 0 9 * * *` | alerta de comprobantes sin revisar |

**Pipeline nocturno:** `BillingRunStepSequence` ordena los `AbstractBillingRunStep` por `step()`. Pasos (10): `OverdueDetection`, `LateFeeAccrual`, `LateFeeWithdrawalCorrection`, `TermEndWithdrawal`, `EnrollmentBillingCompliance` (suspensión), `AccountCreditAllocation`, `AccountConsistency`, `GatewaySync`, `CollectionsSnapshot`, `CollectionReminderPlanning`. Un único punto de guardia (`NightlyBillingRunner`) cubre los 10; hay que verificar que `MonthlyInvoiceIssuanceJob` y `FailedInvoiceRetryJob` no entren por otro camino.

Jobs del núcleo que **dependen de billing** aunque no estén en su paquete: `enrollment/service/AdmissionEnrollmentStalledJob` (cada 10 min; avisa inscripciones de carrera trabadas esperando el pago de admisión) y `enrollment/service/CourseEnrollmentWaitlistExpiryJob` (diario 08:00; vence lista de espera, el plan registra "reembolso real diferido"). Corren siempre; el primero no tiene sentido sin billing.

Jobs del núcleo que **no** se tocan: `announcement/ScheduledAnnouncementDispatchJob`, `evaluation/SectionEvaluationConfigReminderJob`, `identity/LoginRateLimiter`, `notification/delivery/EmailDeliveryDispatchJob`, `shared/event/EventPublicationResubmissionJob`.

**Acoplamiento escondido:** `BatchExecutionLog` y su repositorio (tabla `batch_execution_log`) viven en `billing/entity` y `billing/repository` pero los usa `announcement/service/ScheduledAnnouncementDispatchJob` (y `PriceVersionActivator`, `EnrollmentBillingComplianceSweepService`, `InvoiceOverdueSweepService`). Es infraestructura genérica en el paquete equivocado: con billing apagado el job de anuncios sigue necesitando esa tabla. Hay que moverla a `shared` (mecánico) antes de poder afirmar que el núcleo no depende de billing.

Otros arranques: `SdkMercadoPagoPaymentFetcher` y `CreateMpPreferenceService` tienen `@PostConstruct` (inicializan el SDK de Mercado Pago, `mercadopago.access-token` en `application.properties:98`): con billing apagado no deberían inicializar el SDK ni exigir credenciales.

### 1c. Listeners

- **En billing que reaccionan a eventos académicos o internos (16 métodos, 14 clases):** `EnrollmentPaymentStandingOnEnrollmentClosedListener`, `EnrollmentPaymentStandingOnInvoicePaidListener` (2), `LateFeeCorrectionOnPaymentReviewDecidedListener` (2), `LateFeeCorrectionOnWithdrawalListener`, `LateFeeOnInvoiceSettledListener`, `LateFeeOnOverdueInvoiceListener`, `LateFeeOnPaymentAllocationReversedListener` (todos en `billing/collections/service`), `DiscountConsumptionService` (2), `CourseAdmissionInvoiceEnrollmentLinker`, `LeftOutInvoiceCancellationOnReceiptRejectionListener`, `InvoicePaidFollowUp`, `ChargesOnReactivationListener`, `YearBillingConfiguredListener`.
- **En el núcleo que reaccionan a eventos de billing o lo notifican (3 clases):** `enrollment/service/CourseEnrollmentAdmissionPaymentListener` y `ProgramEnrollmentAdmissionPaymentListener` (escuchan `AdmissionInvoicePaidEvent`), `enrollment/service/GraduationBillingNotifier` (escucha `ProgramEnrollmentGraduatedEvent` y registra el egreso para billing).
- **En `notification` (50 métodos en 23 clases):** 34 métodos son de facturación (17 clases: `BillingEvents`, `BillingOperation` (7), `CollectionReminder`, `CreditNote` (2), `GatewayPaymentArrivedWithGatewayDisabled`, `InconsistentAccount`, `LateFeeCorrection` (2), `LateFee` (2), `MonthlyInvoiceRunAlert` (2), `NightlyBillingRunAlert` (3), `OverdueContactList`, `PaymentChargedBack`, `PaymentLeftAsAccountCredit` (2), `PaymentReceiptAppliedToOlderDebt`, `PaymentReceiptReviewOverdue`, `PostWithdrawalSummary`, más 2 de `EnrollmentEvents` por exenciones de matrícula y 1 de `ProgramApplicationApproved` por inscripción trabada); 16 son académicos.
- Con el módulo apagado: los listeners de billing no tienen quién publique (el núcleo publica sus eventos sin saber si hay oyentes: es el comportamiento por defecto de Spring Modulith, falta un test que lo pruebe); los de `notification` que escuchan eventos de billing nunca se disparan porque billing no publica. El riesgo real es el inverso: **eventos del núcleo que billing escucha y que producen escritura** (cargos al reactivar, cuota de año configurado, estado de cobranza al cerrar inscripción, ajuste de mora al retirarse) tienen que ser no-op. Riesgo secundario: eventos que ya se publicaron y quedaron pendientes en `event_publication` cuando se apaga (se reenvían con `EventPublicationResubmissionJob`).

### 1d. Notificaciones

- 33 tipos de facturación: `SUSPENSION_LIFTED`, `PAYMENT_RECEIPT_APPROVED/REJECTED`, `ENROLLMENT_FEE_EXEMPTION_GRANTED/REVOKED`, `LATE_PAYMENT_SETTINGS_CREATED`, `AUTHORIZATION_REQUESTED`, `AUTHORIZATION_REQUEST_EXPIRED`, `CONFIGURATION_CHANGE_APPROVED/REJECTED`, `CONFIGURATION_VERSION_CANCELLED`, `PRICE_CHANGE_APPROVED/REJECTED`, `PROGRAM_ENROLLMENT_STALLED`, `PAYMENT_LEFT_AS_ACCOUNT_CREDIT`, `GATEWAY_PAYMENT_WITH_GATEWAY_OFF`, `PAYMENT_RECEIPT_APPLIED_TO_OLDER_DEBT`, `PAYMENT_CHARGED_BACK`, `CREDIT_NOTE_ISSUED`, `LATE_FEE_ISSUED`, `LATE_FEE_ISSUED_AFTER_FISCAL_WINDOW`, `LATE_FEE_CORRECTION_AFTER_FISCAL_WINDOW`, `COLLECTION_REMINDER`, `OVERDUE_CONTACT_LIST_UPDATED`, `DISCOUNT_QUOTA_EXHAUSTED`, `PAYMENT_RECEIPT_REVIEW_OVERDUE`, `INCONSISTENT_ACCOUNT_DETECTED`, `NIGHTLY_RUN_FAILED/MISSED/COMPLETED_WITH_ERRORS`, `MONTHLY_INVOICE_RUN_MISSED`, `MONTHLY_INVOICE_ITEM_RETRIES_EXHAUSTED`.
- 14 académicos: `SECTION_EVAL_CONFIG_*` (4), `ATTENDANCE_CHANGE_REQUEST_*` (2), `GRADUATION_REQUEST_*` (2), `DIRECTOR_APPROVAL_REQUEST_*` (2), `COURSE_WAITLIST_EXPIRED`, `ANNOUNCEMENT_PUBLISHED/UPDATED`, `PROGRAM_APPLICATION_APPROVED` (hoy lleva un párrafo de pago).
- Cambió desde el plan: el plan decía 37 valores; hoy hay 47 (se sumaron `PRICE_CHANGE_*`, `NIGHTLY_*`, `MONTHLY_INVOICE_*`, `INCONSISTENT_ACCOUNT_DETECTED`, `PAYMENT_RECEIPT_REVIEW_OVERDUE`, etc.). Ese crecimiento en 3 días es el argumento para el test "todo tipo declara su familia" (T5).
- Punto de corte: in-app en `notification/NotificationDispatcher.onDomainNotificationEvent`; mail en `notification/delivery` (dos armadores de `DeliveryEnvelope`: `CollectionReminderNotificationListener` y `PostWithdrawalSummaryNotificationListener`) y en `EmailDispatchPlanningService`.
- **Preferencias del usuario:** `frontend/src/features/identity/components/NotificationMatrix.jsx` muestra eventos de factura/recordatorio/mora para configurar (Opciones del alumno); con billing apagado hay que ocultarlos.

### 1e. Frontend

Menús (los `Layout` definen los ítems; `routes/roleConfig.js` define `pages`, que además rellena con `Placeholder` cualquier página sin ruta real):

| Rol | Ítems de menú de facturación | Archivo |
|---|---|---|
| Alumno | Pagos | `layouts/AlumnoLayout.jsx` |
| Administrativo | Facturación, Descuentos, Recordatorios de pago, Emisión mensual, Aprobaciones (**es solo la bandeja de autorizaciones de billing**), Financiero | `layouts/AdministrativoLayout.jsx` |
| Director | Facturación, Descuentos, Recordatorios de pago, Emisión mensual, Financiero (y Aprobaciones, que es mixta) | `layouts/DirectorLayout.jsx` |
| Preceptor, Docente | ninguno | |

Rutas (`features/billing/routes.jsx`, 26): alumno 8 (`pagos`, `pagos/estado`, `pagos/notas-de-credito`, `pagos/curso/:enrollmentId`, `pagos/carrera/:enrollmentId`, `pagos/:invoiceId/seleccion|transferencia|online`); administrativo+director 13 (`facturacion`, `facturacion/alumnos/:studentId/cargar-comprobante`, `facturacion/cuotas/:invoiceId/nota-de-credito`, `alumnos/:id/reembolsos/nuevo`, `alumnos/:id/descuentos/nuevo`, `descuentos`, `descuentos/nuevo`, `descuentos/promociones/nueva`, `descuentos/:id`, `corridas-de-facturacion` (sin ítem de menú: solo por URL), `emision-mensual`, `recordatorios-de-pago`, `recordatorios-de-pago/mails-simulados`); director 2 (`aprobaciones/facturacion[/:id]`); administrativo 2 (`aprobaciones[/:id]`); administrativo+director 1 (`financiero`). Las páginas viven en `features/billing` y en `pages/` (`Alumno{Pagos,PagoEstado,PagoDetalle,PagarSeleccion,PagarTransferencia,PagarOnline}`, `AdministrativoFacturacion`, `AdministrativoCargarComprobante`).

**Trampa en el ruteo:** `routes/AppRouter.jsx` `renderRoleRoutes` agrega un `Placeholder` por cada elemento de `ROLE_CONFIG[rol].pages` sin ruta real. Si solo se filtran las rutas de `features/billing/routes.jsx` y el menú, `/administrativo/facturacion` seguiría renderizando un Placeholder (no un redirect). Hay que filtrar también `pages` en `roleConfig.js` (18 entradas de billing entre `alumno`, `administrativo` y `director`).

Bloques de billing dentro de pantallas de otros módulos (11 archivos):

| Archivo | Qué muestra de facturación |
|---|---|
| `features/identity/pages/tabs/FinancieroTab.jsx` (ficha del alumno) | `RefundsSection`, `StudentDiscountsSection`, matrícula y exenciones (`hooks/useMatriculaAlumno.js` → `enrollment-fee-status`, `enrollment-fee-exemptions`) |
| `features/workspace/pages/AlumnoInicio.jsx` | `usePaymentStanding`, `AdmissionInvoicePendingCard`, `useAdmissionInvoicesPending` (estado de cobranza y matrícula pendiente) |
| `features/workspace/pages/DirectorAprobaciones.jsx` | `useAuthorizationRequests` (bandeja de autorizaciones) |
| `features/graduation/pages/DirectorEgresoDetalle.jsx` | `useEstadoDePago` (deuda del egresante) |
| `features/enrollment/components/InscripcionMaterias.jsx` + `AvisoMatricula.jsx` + `lib/matricula.js` | aviso "matrícula impaga" y botón pagar (`/me/program-enrollments/{id}/enrollment-fee-status`) |
| `features/enrollment/components/InscripcionWizard.jsx` | carga de comprobante de transferencia en la solicitud (`components/billing/BankTransferReceiptFields`) |
| `features/enrollment/pages/DetalleSolicitud.jsx`, `TabMisSolicitudes.jsx` | estado de pago de la solicitud, "volver a tu solicitud" desde el pago |
| `features/enrollment/pages/DetalleCarrera.jsx`, `DetalleCurso.jsx` (catálogo) | precios: matrícula, cuota mensual, cantidad de cuotas |
| `components/catalogo/BankAccountDetails.jsx` | datos bancarios (`/payment-config`) |
| `features/academic-structure/components/AniosLectivosSection.jsx`, `NuevaCohortDialog.jsx`, `hooks/useCohorts.js` | alertas de configuración de billing y plantilla de año/cuotas al crear cohorte |
| `features/identity/components/NotificationMatrix.jsx` | preferencias de avisos de facturación |

### 1f. Dependencias núcleo → billing y qué hacer apagado

Línea base `backend/src/test/resources/modulith-baseline/*.txt`: `enrollment→billing` 65, `graduation→billing` 21, `announcement→billing` 8, `academicstructure→billing` 2, `evaluation→billing` 2 (total 98; `identity` y `attendance` 0). En sentido inverso `billing→enrollment` 143, `billing→academicstructure` 81, `billing→identity` 10, `billing→evaluation` 7 (esas son hacia abajo y no bloquean el apagado). Contando líneas de `import ...billing...` en el núcleo: 72 (enrollment ~50, graduation 5, evaluation 2, announcement 3, academicstructure 2); `notification` aparte (eventos de billing, ver 1c).

| Acoplamiento (archivo) | Qué hace hoy | Con billing apagado, qué tiene que pasar |
|---|---|---|
| `graduation/usecase/.../VerifyGraduationRequestDebtService`, `ApproveGraduationRequestService`, `CertificateService` → `InvoiceQueryService`, `PendingDebtException`, `EnrollmentFeeRequirementService` (21) | bloquea el egreso/certificado si hay deuda o matrícula impaga | **sin facturación = sin deuda**: puerto `GraduationDebtQuery` en `graduation.api`, adaptador de billing y no-op "sin deuda" |
| `enrollment/service/CourseEnrollmentService`, `ProgramEnrollmentService` → `EnrollmentDebtGuard` (puerto que ya existe, **declarado en `billing.api`**) | exige no tener deuda para inscribirse | no-op; y mover la interfaz a `enrollment.api` (ADR 0002 manda que el puerto lo declare el módulo que lo necesita) |
| `enrollment/.../SubjectSectionEnrollmentService`, `GetEnrollmentFeeStatusService`, `EnrollmentFeeReader`, `EnrollmentFeeObligationResponse`, `evaluation/.../ExamBoardRegistrationService` → `EnrollmentFeeRequirementService` | exige la matrícula paga para inscribirse a comisión y a mesas de examen | no-op "sin obligación"; `GET .../enrollment-fee-status` devuelve vacío o 404 según el criterio de endpoints |
| `enrollment/.../ApproveProgramEnrollmentApplicationService`, `CourseEnrollmentApplicationService` → `ProgramAdmissionInvoiceIssuer`, `InvoiceIssuingService`, `InvoiceRepository`, `SubmitCourseAdmissionReceiptUseCase`, `BankTransferReceipt` | **emiten la factura de admisión y reciben el comprobante al inscribirse** | puerto `AdmissionChargePort` con no-op: la solicitud avanza sin cobro (esto es lo más delicado: sin el puerto, con billing "apagado" igual se generarían facturas) |
| `enrollment/.../ProgramEnrollment`, `ProgramEnrollmentApplication`, `RequestProgramEnrollmentApplicationService`, `ProgramEnrollmentService` → `ProgramCohort`, `ProgramYearBillingTemplate`, `ProgramCohortRepository`, `ProgramYearBillingTemplateRepository` | las cohortes y la plantilla anual del año están en billing | decisión R1: mover cohortes al lado académico (pregunta 4) |
| `enrollment/.../AdmissionInvoiceReceiptFinder`, `BillingEnrollmentFactsFinder`, `EnrollmentReminderTargetFinder`, `AdmissionEnrollmentStalledNotifier` | lectura de estado de cobranza/recibos de admisión | no-op de lectura |
| `announcement/service/ScheduledAnnouncementDispatchJob` → `BatchExecutionLog`+repo (8) | bitácora de ejecución de jobs | **mover a `shared`**; no es lógica de billing |
| `academicstructure/controller/CourseController`, `ProgramController` → `CoursePricingResponse`, `ProgramPricingResponse` (2) | precios en el catálogo | decidir si el catálogo esconde precios (pregunta 7) |
| `enrollment/service/GraduationBillingNotifier` (billing escucha el egreso) | registra egreso para facturación | no-op con billing apagado |

La respuesta a "¿sin facturación = sin deuda?": **sí, hay que implementarlo en cada uno de esos puntos y hoy no existe**: de los puertos que menciona el plan solo existen `EnrollmentDebtGuard` (en el paquete equivocado), `AdmissionReceiptLookup`, `WithdrawalCorrectsLateFeesPort` y `EnrollmentWithdrawalBillingPort`; ninguno tiene implementación "apagado". Mientras no estén, `@RequiresModule` en los controllers de billing **no apaga nada del núcleo**: el alumno que se inscribe sigue generando una factura.

### 1g. Datos

53 tablas de billing (54 entidades), repartidas en: cuenta corriente (`student_current_account`, `current_account_entry`, `payment_allocation`, `payment_allocation_source`), facturas (`invoice`, `invoice_line`, `invoice_discount`, `invoice_status_change`, `credit_note`, `credit_note_line`), pagos (`payment`, `payment_status_change`, `payment_checkout_item`, `bank_transfer_receipt`, `chargeback`, `refund`, `refund_status_change`, `idempotency_record`, `payment_gateway_config`, `payment_gateway_config_change`), descuentos (`discount_definition*`, `student_discount*`), precios y configuración (`price`, `price_version*`, `configuration_version*`, `billing_period`, `billing_configuration_alert`, `payment_plan_option`, `payment_plan_selection`, `program_year_billing_template`), cobranza (`enrollment_payment_standing`, `enrollment_payment_status_change`, `late_fee_charge*`, `collection_reminder`), corridas (`nightly_billing_run`, `billing_run`, `billing_run_item`, `monthly_invoice_run*`, `monthly_invoice_simulation_*`), autorizaciones (`authorization_request*`), pago anual (`annual_upfront_request`). No son de billing aunque estén ahí: `program_cohort`, `batch_execution_log`.

Las migraciones corren siempre en todos los institutos (decisión de la épica): las tablas existen vacías con billing apagado, no hay nada que condicionar en Flyway. Estado de migraciones: `V163` en `origin/develop`; mirar también `origin/master` antes de crear una. Propiedades de entorno: `billing.receipt-review.alert-after-business-days`, `mercadopago.access-token`, `mercadopago.webhook-secret`.

## 2. Comparación con el diseño existente (19C-1 a 19C-5)

### 2.1 Qué cubre bien

El modelo (snapshot en memoria + auditoría + `@RequiresModule` + `GET /me/modules` + puertos con modo apagado + rol `PLATFORM_ADMIN` sin acceso a datos de alumnos, D-484) responde al pedido. Los criterios de 19C-1 y 19C-3 (404 en endpoints, jobs que no hacen nada, notificaciones suprimidas en origen) son los correctos y están pensados como tests.

### 2.2 Qué cambió desde el 28-oct

| Cambio | Efecto en el plan |
|---|---|
| V2-11 aterrizó: existe `billing/run` con pipeline de 10 pasos y 5 controllers | los jobs que el plan nombra (`MonthlyInstallmentIssuanceJob`, `InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`, `CollectionReminderPlanningJob`) **ya no existen como jobs**; hoy son 12 `@Scheduled` + pasos. "10 jobs" del paquete C3a pasa a 12 + pipeline |
| Controllers 34 → **42** (142 endpoints) | C3a decía "34 controllers"; el test paramétrico debe leerlos del contexto, no de una cuenta |
| `NotificationType` 37 → **47** | C3c |
| `payment-config` ahora solo DIRECTOR con auditoría (#371, V156) | el "hallazgo de seguridad 2" del plan ya está resuelto; C2a cambia de alcance |
| Matriz de seguridad 377 → **404** líneas (`authorization-matrix.csv`) | C1a agrega la columna `PLATFORM_ADMIN` sobre 404 filas |
| ADR 0002 (30-oct): coordinador → caso de uso → especialista; los puertos hacia arriba y hacia billing/notification los **declara el módulo núcleo en su `api`** con sufijo `Port` y los implementa el otro | el plan pone los puertos en `billing.api` (`EnrollmentDebtGuard`) y adaptadores/no-op "en billing": hay que invertir el sentido para que el no-op viva en el núcleo y exista aunque billing no esté. Coincide con R7 de ADR 0002 |
| Modularización: línea base de violaciones actualizada (`enrollment→billing` 65; `graduation→billing` 21; `announcement→billing` 8) | el objetivo de C3b ("ningún paquete académico importa billing salvo `billing.api`") es exactamente llevar esas 98 a cero |
| Lista de pendientes de la reanudación del 30-oct: `09d2b-1` (listener de cobranza a `@ApplicationModuleListener`), `09d2a-2` (migración catch-up y borrado de columnas), `11b-4a/4b`, `11b-6` (vigía y emisión manual: ya mergeado a juzgar por los jobs `MissedMonthlyInvoiceRunAlertJob`/`ManualMonthlyInvoiceIssuanceController` en develop) | seguirán agregando listeners, jobs y endpoints a billing: sin una regla automática que los obligue a llevar la guardia, el inventario se queda viejo en días (ya pasó) |

### 2.3 Huecos del diseño frente al pedido de "garantizar"

1. **El apagado del núcleo no se resuelve con `@RequiresModule`.** La garantía depende de los puertos (C3b1/C3b2, ~180k) y hoy el plan los presenta como una parte más de un modo OFF/MIRROR/FULL; para el pedido actual son lo central.
2. **Sin inventario de endpoints fuera de billing** (11, sección 1a) ni de endpoints académicos dentro de billing (cohortes).
3. **Ningún test garantiza completitud.** `billingOffMakesEveryBillingEndpointReturn404` recorre los controllers del paquete `billing`; no ve los 11 de afuera, ni los `@Scheduled`/listeners nuevos. Falta la regla de arquitectura que obliga a anotar (sección 3).
4. **Frontend:** el plan solo habla de menús y rutas por `billing.mode`. Faltan: el `Placeholder` por `pages` (1e), los 11 archivos con bloques embebidos, las preferencias de notificación, el catálogo público y la llamada previa al login (`GET /me/modules` exige autenticación y el catálogo es público: decidir qué se ve sin sesión).
5. **`@PostConstruct` de Mercado Pago, `BatchExecutionLog`, `program_cohort`** (1b, 1e) no figuran.
6. **Reactivación.** El plan define el paso a `FULL` con corte y saldo de apertura (D-479, 19C-5c, ~100k), pero no qué pasa con lo que se inscribió mientras billing estaba apagado ni con los eventos que no llegaron. Para este pedido alcanza una regla simple ("al prender por primera vez se factura hacia adelante, sin retroactivo"), que necesita confirmación (pregunta 3).
7. **Webhook (D-485):** con billing apagado el plan dice 200 + guardar evento + avisar, es decir código de billing corriendo. Contradice "todo apagado". Con billing apagado nunca se generó una preferencia de pago, así que no debería llegar ningún webhook legítimo (pregunta 6).

### 2.4 Dónde el diseño contradice "solo el administrador de plataforma, no el director"

Revisión posterior (31-oct-2026): Gabriel confirmó que el director sí configura dentro de un módulo ya habilitado (medios de pago, avisos de facturación). Las filas de esta tabla que le quitan esa configuración quedan superadas; lo que se mantiene es que solo PLATFORM_ADMIN prende y apaga módulos.

Actualizado 31-oct-2026: solo PLATFORM_ADMIN activa módulos (decisión de Gabriel)

Lo que hay que sacar del alcance (todo queda diseñado pero **sin construir** y sin el rol DIRECTOR como escritor):

| Dónde | Qué dice hoy | Ajuste |
|---|---|---|
| Plan, "Modelo en una página" | dos niveles: plataforma habilita y el director prende; `efectivo = plataforma AND instituto` | un solo nivel por ahora: `efectivo = plataforma` |
| Plan, "Matriz de control" | filas "Medio de pago prendido/apagado" y "Notificaciones de facturación (switch)": DIRECTOR **escribe** | DIRECTOR no escribe nada; solo lee (o ni eso) |
| Plan, "Decisiones de diseño" 1 | tabla `institute_setting` + migrar `mp_enabled` a ella | no crear `institute_setting` en esta entrega (YAGNI); `mp_enabled` queda como está |
| Plan, "Contrato OpenAPI" | `PUT /institute-settings/payment-methods/{code}`, `PUT /institute-settings/billing-notifications`, `GET /institute-settings/audit` | fuera de esta entrega; `GET /institute-settings` solo lectura si hace falta |
| D-477 | "dos niveles; el director solo configura lo habilitado" | reescribir: un nivel (plataforma); el director queda para después |
| D-480 y D-481 | rechazo en backend de un medio "apagado" por el director; no apagar el último medio digital | no aplican hasta que exista el switch del director |
| 19C-1 | tabla `institute_setting`, `InstituteSettingCode` | sacar |
| **19C-2 completa** (C2a, ~80k) | medios de pago por instituto y rechazo en backend | **diferir entera**; hoy no hace falta para apagar billing |
| 19C-3, paquete C3c | "switch del director `PUT /institute-settings/billing-notifications`" | dejar solo la supresión por familia (depende del módulo, no del director) |
| **19C-4, C4b completo** (~60k) | "sección del director", criterio 3 ("el director abre Medios de pago y avisos…"), estados M3 y M7 | **diferir** (mockups M3 y M7 no hacen falta ahora) |
| 19C-4, C4a | consola de plataforma + `useModules` + ocultar menús | **se conserva**, es lo que pidió Gabriel; solo cambia que no hay interacción con el director |
| 19C-5 (C5a-C5d) | espejo, importación, paso a completo | fuera de esta entrega; `MIRROR` no se necesita para el pedido (pregunta 1) |
| Decisiones D-478 (3 modos), D-479, D-485, D-486, D-488 | | quedan, pero solo `OFF` y `FULL` se construyen ahora |

Lo que **no** contradice y se mantiene: rol `PLATFORM_ADMIN` sin acceso a datos de alumnos (D-484), auditoría con motivo (D-483, D-487), switches sin pasar por pedidos de cambio, `GET /me/modules`, JWT asimétrico (respondida Q1).

## 3. La garantía: tests automáticos propuestos

Idea central: **un único mecanismo de guardia (`@RequiresModule(BILLING)`) y tres tests que prueban que (a) nada de billing queda sin guardia, (b) cada pieza guardada realmente se apaga, (c) el núcleo funciona sin billing.** Con eso la afirmación "billing apagado = nada de billing corre" se deriva de reglas ejecutables, no de un inventario manual que envejece (en 3 días el inventario del 28-oct ya quedó corto).

**Mecanismo.** `@RequiresModule(BILLING)` sirve para los tres tipos de entrada: controllers (interceptor → 404 indistinguible de una ruta inexistente), `@Scheduled` y listeners (aspecto Spring AOP `ModuleGuardAspect` → no ejecuta, loguea `INFO billing_skipped component=…` y cuenta una métrica). Se puede poner a nivel de clase o de método.

- **T1. `BillingOffEndpointsIT`** (`@SpringBootTest`, snapshot en `OFF`). Toma todos los endpoints con `MappedEndpointCatalog.listApplicationEndpoints(handlerMapping)` (ya existe) cuya clase handler está bajo `..billing..` o lleva `@RequiresModule`. Con cada rol (incluido director y administrativo) llama al endpoint y espera **404 con el mismo cuerpo** que una ruta inexistente. Segunda parte: lista explícita y verificada de los 11 endpoints de fuera de billing (1a), mismo chequeo. Tercera parte: el test falla si aparece un endpoint cuyo handler está bajo `..billing..` y no está cubierto (ni anotado ni en una allow-list con motivo; allow-list inicial = los de cohortes si la pregunta 4 se resuelve dejándolos). Contraprueba en `FULL`: los mismos endpoints no responden 404 por guardia (responden 200/400/401/403 según el caso).
- **T2. Reglas ArchUnit (en `ArchitectureRules`, congeladas con `FreezingArchRule`, con su test negativo, como indica ADR 0002):**
  - R-G1: toda clase `@RestController` en `..billing..` tiene `@RequiresModule` en la clase o en cada método. **Excepción explícita (decisión 31-oct-2026, Q6):** `MpWebhook` (`POST /payments/mp-webhook`) responde 200 y guarda el evento aunque billing esté apagado; la excepción se acota a persistir el evento crudo, nada más.
  - R-G2: todo método `@Scheduled` en `..billing..` tiene `@RequiresModule`; idem `@ApplicationModuleListener`/`@EventListener`/`@TransactionalEventListener` en `..billing..`.
  - R-G3: ninguna clase fuera de `..billing..`, `..notification..` (listeners por evento) importa `billing.*` salvo `billing.api`/`billing.events`. Es la línea base de Modulith (98) llevada a cero; el congelado impide que suba.
  - R-G4: toda interfaz `*Port` declarada en la `api` de un módulo núcleo para billing tiene exactamente una implementación en billing y un no-op (`@ConditionalOnMissingBean` o `@Primary` según el estado del snapshot); test de contexto que levanta con billing apagado y verifica el cableado.
  - R-G5: ningún tipo de `..billing..` anotado `@Entity` es referenciado por entidades núcleo (cohorte y plantilla hoy rompen esto: ver pregunta 4).
  Con R-G1/R-G2 congeladas **desde la primera ola**, los trabajos de billing en curso (09d2b-1, 09d2a-2, 11b-*) no pueden agregar un controller, job o listener sin guardia.
- **T3. `BillingOffJobsIT`.** Por reflexión recorre todos los `@Scheduled` del contexto, y para los de billing: con `OFF` los invoca y verifica **cero escrituras en las 53 tablas de billing** (conteo de filas antes/después, o `Statistics.getEntityInsertCount()==0` de Hibernate) y cero eventos publicados. `NightlyBillingJob`: además verifica que ninguno de los 10 pasos se ejecutó. Para los jobs del núcleo que dependen de billing (`AdmissionEnrollmentStalledJob`): no publica `AdmissionEnrollmentStalledEvent`. **Excepción declarada (decisión 31-oct-2026, Q6):** el webhook de Mercado Pago (`MpWebhook`) escribe con billing apagado (persiste el evento crudo); el test lo declara en su allow-list y no cuenta como incumplimiento de la garantía. Riesgo aceptado: billing sigue escribiendo datos con el módulo apagado, solo para ese evento.
- **T4. `CoreFlowsWithBillingOffIT`.** Con `OFF`, recorre los flujos que hoy tocan billing: alta de alumno, solicitud y aprobación de inscripción a carrera y a curso, inscripción a comisión, inscripción a mesa de examen, retiro, pedido de egreso, `verify-debt`, certificado. Afirma que no se lanzan excepciones, que **las 53 tablas de billing quedan sin filas nuevas**, y que no se creó ninguna notificación de familia BILLING. Es el test que de verdad cubre "sin facturación = sin deuda".
- **T4b. `CoreEventsWithoutListenersIT`.** Publica cada evento del núcleo que billing escucha (`EnrollmentClosed…`, `EnrollmentSuspensionLifted`, `YearBillingConfigured`, `EnrollmentWithdrawn`, `CourseEnrollmentConfirmed`, etc., obtenidos por reflexión sobre los parámetros de los listeners de billing) con `OFF` y verifica: sin excepción, sin filas, y que las publicaciones no queden pendientes en `event_publication`.
- **T5. `NotificationFamilyTest`.** `everyNotificationTypeDeclaresAFamily` (47 hoy), `everyNotificationTopicDeclaresAFamily`, `everyDeliveryCategoryDeclaresAFamily`; test parametrizado sobre los 33 tipos BILLING con billing apagado: ni in-app ni mail se crean; con los 14 académicos todo sigue igual.
- **T6. Seguridad.** `authorization-matrix.csv` con columna `PLATFORM_ADMIN`: `DENY` en las 404 filas existentes (D-484) y `ALLOW` solo en `/platform/**` y `/me/modules`; el test existente de cobertura de la matriz hace que un endpoint nuevo sin fila falle.
- **T7. Frontend (Vitest + Testing Library).**
  - `hidesEveryBillingMenuItemForEachRole`: para cada rol renderiza el layout con `modules.billing = OFF` y verifica que ningún ítem de menú apunta a una ruta de `FEATURE_ROUTES.billing.role` (la fuente de verdad son las rutas, no una lista paralela). Se corre también con `ON` para asegurar que el test detecta (la contraprueba).
  - `redirectsEveryBillingRouteWhenOff`: recorre las 26 rutas de billing (de `routes.jsx`) y verifica redirección al inicio del rol, **sin `Placeholder`**, y que `apiFetch` no se llama con ningún endpoint de la lista de 142 (se exporta de un archivo generado desde el OpenAPI, ver T8).
  - `embeddedBillingBlocksAreHiddenWhenOff`: los 11 archivos de 1e, renderizados con `OFF`, no pintan ni piden datos de facturación (mock de `apiFetch` que falla ante cualquier endpoint de billing).
  - Regla ESLint `no-restricted-imports` sobre `@/features/billing` y `@/components/billing` con allow-list de los archivos conocidos: un bloque nuevo de billing en otro módulo rompe el lint hasta que se declare y se guarde con `useModule`.
  - `publicCatalogHidesPricesWhenOff` (según pregunta 7).
- **T8. Contrato.** Etiquetar en OpenAPI los endpoints de billing con `x-module: billing` (a partir de `@RequiresModule`); un test del contrato (`frontend/src/test/contract`) compara la lista de rutas de billing que consume el front con la del backend: si el front llama a un endpoint no etiquetado, falla.

Qué **no** prueba esto: comportamiento correcto al volver a prender el módulo (eso es 19C-5c) ni procesos externos al backend (por ejemplo el webhook que Mercado Pago siga enviando a una URL registrada).

## 4. Plan revisado en olas

Reglas: paquetes de hasta ~120k de plataforma; cada ola entrega algo observable y se cierra con CI local completo (Modulith + ArchUnit incluidos). Estimaciones en tokens de plataforma, a partir de los tamaños del plan de 28-oct (ver margen de ±30%).

| Ola | Contenido | Estimación | Depende de |
|---|---|---|---|
| **0** | Respuestas a las 8 preguntas, actualizar el plan (un nivel, `OFF`/`FULL`), registrar decisiones nuevas | ~15k (sin código) | Gabriel |
| **1A** | Módulo `platform`: `platform_feature(code, enabled, version…)`, `feature_change_log`, `FeatureSnapshot`/`FeatureSnapshotHolder` (commit + TTL 30 s), rol `PLATFORM_ADMIN` + aprovisionamiento, migración (confirmar número contra `origin/develop` y `master`) | ~65k | nada; no toca billing |
| **1B** | `@RequiresModule` + interceptor 404 + `ModuleGuardAspect`, `GET /me/modules`, `PUT /platform/features/BILLING` (`reason` obligatorio, preflight), columna `PLATFORM_ADMIN` en la matriz (404 filas `DENY`), **reglas R-G1/R-G2 congeladas con todo lo existente en la excepción** | ~65k | 1A |
| **2A** | `@RequiresModule` en los 42 controllers + 11 endpoints de afuera (según criterio de cohortes); T1 y R-G1 sin excepciones; webhook según pregunta 6 | ~90k | 1B |
| **2B** | Guardia en los 12 jobs y en `NightlyBillingRunner`, 14 clases de listeners de billing, `@PostConstruct` de MP; T3, R-G2 sin excepciones | ~80k | 1B |
| **2C** | Familias de notificación: `NotificationType.family()` (47), `DeliveryCategory.family()`, `NotificationTopic`, gate en `NotificationDispatcher` y armadores de mail; T5 | ~55k | 1B |
| **3A** | Puertos de egreso y matrícula: `GraduationDebtQuery`, `EnrollmentFeeRequirementQuery`, `EnrollmentDebtGuard` movido a `enrollment.api`, no-op y adaptadores (21 de graduation, 2 de evaluation, ~15 de enrollment) | ~110k | 1B |
| **3B** | Puerto de admisión (`AdmissionChargePort`: factura y comprobante al inscribirse), retiro/egreso hacia billing, listeners `Admission*PaymentListener` y `GraduationBillingNotifier`, lecturas de cobranza (~35 de enrollment) | ~120k | 3A |
| **3C** | Mover `BatchExecutionLog` a `shared` (announcement 8), cohortes/plantilla (según pregunta 4), precios del catálogo (academicstructure 2); T4, T4b, R-G3 en cero | ~100k | 3B |
| **4A** | `ModulesProvider`/`useModule`, ruteo con campo `module`, filtro de menús y de `pages` (sin `Placeholder`), regla ESLint, T7 (menús y rutas) | ~70k | 1B (`/me/modules`) |
| **4B** | Los 11 bloques embebidos, catálogo público, preferencias de notificación; T7 restante y T8 | ~70k | 4A, 3A (para saber qué endpoints quedan) |
| **5** | Pantalla "Plataforma" (M1 reducido): interruptor de billing con tabla Hoy/Nuevo/Diferencia, motivo, auditoría; mockup por `ux-advisor` antes | ~60k + mockup | 1B, 4A |
| *(después)* | `MIRROR`, medios de pago por instituto, sección del director, importación y paso a completo (19C-2, C4b, 19C-5) | ~500k | todo lo anterior |

Total para el apagado garantizado (olas 1 a 5): **~885k de plataforma, 13 paquetes**; el primer hito verificable ("billing responde 404, no corre nada propio y no aparece en ningún front") llega con las olas 1, 2 y 4A (~430k). **La garantía completa de que el núcleo no genera datos de billing necesita la ola 3 (~330k)**: no hay forma de afirmar "apagado" antes.

Orden y coordinación con el motor v2 y la modularización:
- **1A y 1B pueden empezar ya**: no tocan archivos de billing (módulo nuevo `platform`, interceptor, matriz). R-G1/R-G2 congeladas se incluyen en 1B para frenar el crecimiento de lo no guardado.
- **2A, 2B, 3A, 3B tocan los mismos archivos que los PRs de billing y enrollment en vuelo** (`09d2b-1`, `09d2a-2`, `11b-4`, `11b-F1`, `V2-12`, pago anual `08d/e/f`, modularización de enrollment): conviene que 2A/2B esperen a que cierre esa ronda o que se coordinen por archivo. El costo de pelearse es alto (143 dependencias de billing a enrollment).
- **Ola 3 antes que 2C y que cualquier cambio de enrollment** que agregue más imports de billing: cada paquete de la ola 3 baja los números de la línea base y es compatible con la regla ADR 0002 de dependencias hacia billing.
- Las olas 4A/4B son independientes del backend desde 1B (`/me/modules`), pueden ir en paralelo con 2/3 con otro agente.
- Coordinar con la **modularización de billing** (motor "pausado" según ADR 0002): las clases que se muevan de lugar durante ese trabajo cambian de paquete; las anotaciones y reglas R-G1/R-G2 no dependen del paquete exacto si se escriben por `..billing..` y por anotación.

## 5. Preguntas para Gabriel

1. **¿Alcanza con "billing prendido/apagado" (2 estados) en esta entrega, o necesitás `MIRROR` ya?** *Qué es:* el diseño de 28-oct tiene tres modos: `OFF`, `MIRROR` (solo muestra datos importados de otro sistema, sin emitir ni cobrar) y `FULL`. *Por qué importa:* `MIRROR` arrastra la importación externa y el espejo en pantallas (19C-5, ~275k más) y el formato del proveedor sigue sin definirse. *Opciones:* (a) solo `OFF`/`FULL` ahora y `MIRROR` después (la tabla `platform_feature` ya tiene la columna `mode`, no hay que rehacer nada); (b) los tres. *Recomendación:* (a): es lo que pediste (apagar billing) y se agrega después sin migración nueva.

Decisión de Gabriel 31-oct-2026: (b) los tres modos ya (OFF, MIRROR y FULL). Consecuencia: MIRROR arrastra la importación externa y las pantallas de espejo (19C-5, ~275k más), y el formato del proveedor (C5d) sigue sin definirse y bloqueado. Diverge de la recomendación (a).

2. **¿El apagado lo cambia el administrador de plataforma en una pantalla (se guarda en la base y se aplica al instante), o se fija al desplegar cada instituto con una variable de entorno?** *Qué es:* hoy el diseño es "pantalla + base de datos + guardia en cada pieza", con el código de billing siempre cargado y la garantía dada por los tests de la sección 3. *Qué cambia:* con variable de entorno, Spring ni siquiera crearía los componentes de billing (garantía más fuerte y simple de explicar), pero activar un módulo exige reiniciar ese instituto, y no hay auditoría ni pantalla; con pantalla, vender "activá billing" es un clic tuyo con registro de quién y cuándo. *Recomendación:* pantalla (como ya decidiste en la Épica 19) y, si querés, **además** una variable que fije "billing no disponible en este despliegue" como cinturón de seguridad (se puede sumar luego sin cambiar nada).

Decisión de Gabriel 31-oct-2026: se aplica desde la pantalla de Plataforma y la base de datos; el cambio es instantáneo, con motivo obligatorio y auditoría. La variable de entorno de cinturón de seguridad no fue elegida: queda fuera salvo pedido posterior.

3. **Cuando prendas billing en un instituto que lo tuvo apagado, ¿se factura solo hacia adelante?** *Qué es:* con billing apagado los alumnos se inscriben sin factura de admisión ni obligación de matrícula; al prenderlo, esas inscripciones existen pero no tienen cargos. *Opciones:* (a) solo hacia adelante desde la fecha de activación (lo ya inscripto queda sin deuda; si querés cobrarlo se hace con descuentos/cargos manuales); (b) backfill automático de matrículas y cuotas, que requiere un asistente de corte (es 19C-5c, ~100k). *Recomendación:* (a) para esta entrega; (b) cuando haya un instituto real que lo necesite.

Decisión de Gabriel 31-oct-2026: al prender billing se factura solo hacia adelante desde la fecha de activación; lo ya inscripto queda sin deuda. Coincide con la recomendación (a).

4. **Cohortes y plantillas de año: ¿son académicas o de billing?** *Qué es:* para inscribirse a una carrera hace falta una cohorte, y hoy `ProgramCohort` y `ProgramYearBillingTemplate` (con los endpoints `GET /programs/{id}/cohorts`, `PATCH /cohorts/{id}/entry-fee-discount`) están en el paquete de billing. *Por qué importa:* si se apaga todo billing, sin cohortes no se puede inscribir a nadie. *Opciones:* (a) mover las cohortes (y el endpoint de listar/crear) al lado académico y dejar en billing solo la plantilla de cuotas (~un paquete dentro de la ola 3C); (b) dejar cohortes en billing y exceptuarlas del apagado (queda una pieza de billing viva; la regla R-G5 la ve como excepción permanente). *Recomendación:* (a): cohorte es un concepto académico; la plantilla de año con cuotas sí es de billing.

Decisión de Gabriel 31-oct-2026: las cohortes (ProgramCohort) pasan al lado académico, fuera de billing; en billing queda la plantilla de cuotas (ProgramYearBillingTemplate). Se hace en un paquete dentro de la ola 3C. Coincide con la recomendación (a).

5. **¿Confirmás que el director queda sin ningún switch de billing por ahora y que se difieren 19C-2 (medios de pago por instituto) y el paquete C4b (sección del director)?** *Qué cambia:* ver sección 2.4; se evita construir `institute_setting`, `PUT /institute-settings/*`, los mockups M3 y M7 y ~140k. *Detalle:* `PUT /payment-config` (datos bancarios, ya solo DIRECTOR por #371) queda como está mientras billing esté prendido y pasa a 404 con billing apagado. *Recomendación:* sí, diferir; el director solo ve lo que el administrador de plataforma habilitó.

Decisión de Gabriel 31-oct-2026: el director NO prende ni apaga módulos, pero SÍ configura dentro del módulo habilitado. Se MANTIENEN en el plan 19C-2 (medios de pago por instituto) y C4b (sección del director), que se construyen después del primer hito de apagado (después de la ola 5). Queda anulado solo el switch del director para activar módulos (C3c). Diverge de la recomendación (diferir ambos).

6. **Webhook de Mercado Pago con billing apagado: ¿404 o "200 y guardar el evento"?** *Qué es:* la decisión D-485 (28-oct, tentativa) dice 200 + guardar + avisar, para no perder un pago que ya estaba en vuelo cuando se apagó. *Por qué importa:* guardar el evento es código de billing que sigue corriendo, contradice "todo apagado". Con billing apagado nunca se generó una preferencia de pago, así que solo llegaría un webhook si se apaga un instituto que ya cobraba. *Opciones:* (a) 404 siempre; (b) 200 + guardar (excepción explícita al apagado); (c) impedir apagar billing si hay pagos o facturas abiertas (preflight con la lista de bloqueos). *Recomendación:* (c) más (a): se puede apagar un instituto sin uso o sin pendientes, y si hay datos el preflight te lista qué falta resolver; evita ambos riesgos.

Decisión de Gabriel 31-oct-2026: webhook de Mercado Pago con billing apagado responde 200 y guarda el evento, como EXCEPCIÓN EXPLÍCITA a la garantía de apagado, acotada a persistir el evento y nada más (documentada en R-G1 y declarada en T3). NO es la opción recomendada por la auditoría (que sugería preflight + 404). Riesgo: billing sigue escribiendo datos con el módulo apagado. Pendiente de conciliar con D-485 en el Registro de decisiones de facturación (no se edita desde acá).

7. **Catálogo público y avisos: ¿se ocultan precios y datos bancarios con billing apagado?** *Qué es:* `Catalogo`, `DetalleCurso` y `DetalleCarrera` muestran matrícula, cuota mensual y cantidad de cuotas; `BankAccountDetails` muestra el CBU; Opciones del alumno muestra preferencias de avisos de cuotas/mora. *Opciones:* (a) ocultarlo todo (el catálogo muestra la oferta sin precios); (b) mostrar precios informativos aunque no se cobre. *Recomendación:* (a), coherente con "billing apagado = no existe". Como el catálogo es público y `GET /me/modules` exige sesión, hace falta un endpoint público `GET /public/modules` solo con los flags (sin datos sensibles).

Decisión de Gabriel 31-oct-2026: con billing apagado se oculta todo (precios, CBU y avisos de cuotas/mora). El endpoint público GET /public/modules expone solo los flags. Coincide con la recomendación (a).

8. **¿Podemos arrancar las olas 1A/1B ahora y esperar el cierre de los PRs de billing en vuelo para las olas 2 y 3?** *Qué es:* 1A/1B crean el módulo `platform`, la guardia y las reglas de arquitectura sin tocar billing, así que no chocan con el trabajo de motor v2 pendiente (09d2b-1, 09d2a-2, 11b-*). Las olas 2 y 3 modifican los mismos archivos que ellos. *Recomendación:* sí a las 1A/1B ya, con R-G1/R-G2 congeladas, y que 2A/2B/3A/3B empiecen cuando se cierre esa ronda de billing; las olas 4A/4B pueden ir en paralelo en el front.

Decisión de Gabriel 31-oct-2026: se arrancan ya las olas 1A y 1B. Las olas 2 y 3 esperan el cierre de los PRs de billing en vuelo. Las olas 4A y 4B pueden ir en paralelo. Coincide con la recomendación.

Pendiente de definir también (sin pregunta aparte): cuenta única de `PLATFORM_ADMIN` (supuesto: sí, la tuya, sin MFA según tu respuesta del 28-oct) y numeración de migración (mirar `origin/develop` y `origin/master`).
