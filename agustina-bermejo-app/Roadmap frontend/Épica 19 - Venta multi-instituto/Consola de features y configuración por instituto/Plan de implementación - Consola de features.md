---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: diseñada, con preguntas abiertas (28-oct-2026)
---

# Plan de implementación — Consola de features y configuración por instituto

Concreta y extiende [[Épica 19 - Venta multi-instituto]] (tabla `module_entitlement`, rol `PLATFORM_ADMIN`, `@RequiresModule`, `GET /me/modules`, puertos con modo apagado). Pedido de Gabriel del 28-oct-2026. Reglas: identificadores y tests en inglés, cero comentarios, UI en castellano; manda [[Registro de decisiones de facturación]] (no se edita desde acá: las filas nuevas están en "Decisiones propuestas"). Código citado: worktree sobre `origin/develop` `12d97adf`, rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

**Método.** Cada fase de abajo es autocontenida: un agente implementa leyendo solo su documento + este plan (convenciones, inventario, matriz). Orden por dependencia real.

## Fases y paquetes

| Fase | Contenido | Paquetes (tamaño estimado) | Documento |
|---|---|---|---|
| 19C-1 | Núcleo: catálogo, snapshot en memoria, auditoría, rol, guardia, `GET /me/modules`, API `/platform` | C1a (~70k), C1b (~65k) | [[Fase 19C-1 - Núcleo de features y habilitaciones]] |
| 19C-2 | Medios de pago por instituto (rechazo en backend) | C2a (~80k) | [[Fase 19C-2 - Medios de pago por instituto]] |
| 19C-3 | Modo de facturación: jobs, endpoints, listeners, puertos, notificaciones | C3a (~85k), C3b1 (~90k), C3b2 (~90k), C3c (~55k) | [[Fase 19C-3 - Modo de facturación]] |
| 19C-4 | Pantallas: consola de plataforma (solo `PLATFORM_ADMIN` prende/apaga módulos) + ocultar menús por `GET /me/modules` + sección del director solo para configuración interna de un módulo ya habilitado | C4a (~70k), C4b (~60k, ajustar tamaño: el alcance del director cambió) | [[Fase 19C-4 - Pantallas de la consola]] |
| 19C-5 | Espejo, importación externa y paso a completo | C5a (~90k), C5b (~85k), C5c (~100k), C5d BLOQUEADO | [[Fase 19C-5 - Espejo, importación y paso a completo]] |

**Actualizado 31-oct-2026:** los tres modos (`OFF`, `MIRROR`, `FULL`) entran en esta épica (decisión de Gabriel). El costo total del apagado sube por MIRROR: 19C-5 (C5a+C5b+C5c) suma ~275k, y C5d sigue BLOQUEADO hasta definir el formato del proveedor. Ver [[Decisiones del apagado de billing (31-oct)]].

Dependencias: C1a → C1b → {C2a, C3a, C3c}; C3a → C3b1 → C3b2; C1b+C2a+C3a → C4a; C4a → C4b; C3a+C3b2 → C5a → C5b; C5a+C5b → C5c; C5d espera el formato del proveedor. Tope duro 100k por paquete: si uno se pasa, se corta antes y se reporta.

## Modelo en una página

Activación de módulos: un solo nivel, `PLATFORM_ADMIN`. Solo él prende y apaga módulos y plugins del instituto. El director no activa ni desactiva módulos; configura dentro de un módulo ya habilitado (configuración interna del módulo, no activación).

| Nivel | Quién | Qué decide | Dónde vive |
|---|---|---|---|
| Plataforma (activación) | `PLATFORM_ADMIN` (Gabriel) | Qué plugins tiene el instituto: modo de facturación (`OFF`/`MIRROR`/`FULL`), qué medios de pago existen, si las notificaciones de facturación existen, si la importación externa existe | `platform_feature` (extiende `module_entitlement` de la épica) |
| Configuración interna del módulo (no activación) | `DIRECTOR` | Dentro de un módulo ya habilitado: qué medio de pago está prendido y si las notificaciones de facturación están prendidas | `institute_setting` (+ `payment_gateway_config` para datos bancarios) |

`efectivo = plataforma.habilitado AND configuración_interna.prendida`. Lo que el director configura solo tiene efecto si el plugin está habilitado; si la plataforma lo apaga, el switch del director queda guardado pero inoperante y se muestra deshabilitado.

Confirmado por Gabriel 31-oct-2026: el director configura dentro del módulo habilitado; solo PLATFORM_ADMIN prende/apaga módulos.

### Matriz de control

| Setting | PLATFORM_ADMIN | DIRECTOR | ADMINISTRATIVO | Resto |
|---|---|---|---|---|
| Modo de facturación | escribe | lee | no ve | solo `GET /me/modules` |
| Plugins de medios de pago (existe/no existe) | escribe | lee | lee | lee lo disponible |
| Medio de pago prendido/apagado (configuración interna del módulo, no activación) | lee | **escribe** (dentro del plugin habilitado) | lee | alumno ve lo disponible |
| Notificaciones de facturación (plugin, activación) | escribe | lee | no | no |
| Notificaciones de facturación (switch, configuración interna del módulo, no activación) | lee | **escribe** (dentro del plugin habilitado) | no | no |
| Fuente externa e importación | escribe | lee estado | lee estado | alumno ve datos |
| Paso a `FULL` (corte + saldos) | prepara y ejecuta | no participa (Q3 resuelta: confirma solo el `PLATFORM_ADMIN`) | no | no |
| Auditoría | lee todo | lee la de su nivel | no | no |
| Datos de alumnos (cuotas, pagos, personas) | **sin acceso** (D-484) | según rol | según rol | según rol |

## Contexto verificado (hallazgos)

1. `payment_gateway_config` (V60) solo tiene `mp_enabled`; no hay switch de efectivo ni de transferencia. Lo lee `PaymentGatewayRegistry.isEnabledByConfiguration` con una consulta por llamada (`billing/payment/gateway/PaymentGatewayRegistry.java:59-60`) y lo evalúa `PaymentGatewayAvailabilityPolicy` (D-226; `billing/payment/policy/PaymentGatewayAvailabilityPolicy.java`) sobre `PaymentGatewayAvailabilityContext(requested, adapterRegistered, enabledByConfiguration)`.
2. **Hallazgo de seguridad:** `PUT /payment-config` admite `ADMINISTRATIVO` (`billing/controller/PaymentGatewayConfigController.java:46-49`) y `mpEnabled` viaja en `UpdatePaymentGatewayConfigRequest` aplicado en `billing/usecase/paymentgateway/UpdatePaymentGatewayConfigService.java:40-41`: hoy un administrativo prende Mercado Pago sin auditoría. C2a lo corrige (D-480).
3. Efectivo: `POST /students/{id}/cash-payments` (`billing/payment/controller/StudentPaymentController.java:42-44`, ADMINISTRATIVO/DIRECTOR). Transferencia: `POST /me/bank-transfer-receipts` (`BankTransferReceiptSubmissionController.java:42-44`, ALUMNO) y `POST /students/{id}/bank-transfer-receipts` (`:65-67`, staff, recién mergeado). MP: `POST /me/invoices/{id}/mp-preference` y webhook `POST /payments/mp-webhook` (`billing/controller/MpWebhookController.java:18`).
4. `PLATFORM_ADMIN`, `module_entitlement` y `@RequiresModule` **no existen todavía** (grep sobre `src/main`: 0 resultados). Tampoco hay caché (`pom.xml` sin `caffeine` ni `spring-boot-starter-cache`) ni auditoría genérica; sí hay `shedlock` (`pom.xml:36`), así que puede haber más de una réplica por instituto.
5. La matriz de seguridad (`backend/src/test/resources/security/authorization-matrix.csv`, 377 líneas) tiene columnas `anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,ownership,body`: hay que sumar la columna `PLATFORM_ADMIN` (C1a).
6. Última decisión del registro: D-476. Última migración: la que haya en `origin/develop`/`master` al implementar (mirar antes, regla de Flyway).
7. Pedidos de cambio con autorización (V2-14a): `billing/authorization/*` y `billing/configuration/domain/ConfigurationScope.java` (12 ámbitos versionados con vigencia: `YEAR_TERMS … COURSE_REMINDER_SCHEDULE`). Solo el DIRECTOR decide y nadie decide su propio pedido (D-428).
8. El concepto literal "hechos al corte" **no aparece** en [[Fase V2-09 - Mora]]. Lo más cercano verificado: la apertura del estado `STANDING_OPENED` y la fila de historial `MIGRATED` (criterio d10 de 09d, `EnrollmentPaymentStanding` con `statusChanges` append-only) y el corte de evaluación a las 23:59 del último día del mes (D-473). C5c se apoya en eso y lo declara.

## Inventario: qué condicionar (evidencia)

### Jobs `@Scheduled` (17 en `src/main`)

| Job (archivo:línea) | Familia | Con `OFF` | Con `MIRROR` | Con `FULL` |
|---|---|---|---|---|
| `billing/service/MonthlyInstallmentIssuanceJob.java:72` | motor | no corre | no corre | corre |
| `billing/service/InvoiceOverdueSweepService.java:49` | motor (mora) | no | no | corre |
| `billing/service/EnrollmentBillingComplianceSweepService.java:64` | motor (suspensión) | no | no | corre |
| `billing/collections/operation/CollectionReminderPlanningJob.java:37` | avisos | no | no | corre |
| `billing/note/service/AdmissionApplicationExpiryJob.java:28` | motor | no | no | corre |
| `billing/configuration/service/ActivateDueConfigurationVersionsJob.java:15` | motor | no | no | corre |
| `billing/pricing/service/ActivateDuePriceVersionsJob.java:15` | motor | no | no | corre |
| `billing/authorization/service/ExpireAuthorizationRequestsJob.java:15` | motor | no | no | corre |
| `billing/payment/service/OverdueReceiptReviewAlertJob.java:15` | aviso | no | no | corre |
| `billing/payment/service/IdempotencyRecordCleanupJob.java:15` | limpieza | no | corre | corre |
| `enrollment/service/AdmissionEnrollmentStalledJob.java:15` (espera el pago de admisión) | académico con dependencia | no pide pago: no corre el aviso de pago | igual | corre |
| `enrollment/service/CourseEnrollmentWaitlistExpiryJob.java:28` | académico | corre (sin reembolso) | corre | corre |
| `notification/delivery/service/EmailDeliveryDispatchJob.java:46` | genérico | corre | corre | corre (lo billing se suprime en origen, C3c) |
| `identity/.../LoginRateLimiter.java:69`, `shared/event/EventPublicationResubmissionJob.java:29`, `evaluation/.../SectionEvaluationConfigReminderJob.java:44`, `announcement/.../ScheduledAnnouncementDispatchJob.java:46` | núcleo | corren | corren | corren |

Además los jobs nuevos de V2-11 (`billing/run/job/*`, ver [[Fase V2-11 - Pipeline nocturno y emisión mensual]] §Paquetes): la rama actual (`refactor/fase-v2-11a-2-nightly-steps`) todavía no tiene `billing/run` en este árbol, así que la guardia se pone **una sola vez en `NightlyBillingRunner`/`MonthlyInvoiceRunOpener`** cuando aterricen, y por job mientras tanto. Patrón: `BillingModeGate.requireMode(FULL)` al principio del job; si no cumple, loguea `INFO billing_job_skipped job=… mode=…` y devuelve (no es error). El paso de pasarelas ya registra `NOT_APPLICABLE / GATEWAY_DISABLED` (D-447): se agrega `BILLING_MODE_NOT_FULL` por el mismo camino.

### Controllers

Billing (34 controllers, `grep @RestController billing`): se reparten en tres clases en C3b-0 (primera tarea de C3a): **lectura** (accesible en `MIRROR`: `MeInvoiceController`, `StudentPaymentController` GET, `StudentCreditBalanceController`, `FinancialDashboardController`, `BillingMetricsController`, `OverdueContactListController`), **escritura/cobro** (solo `FULL`: todo `POST/PUT/DELETE`, `BankTransferReceiptController` approve/reject, `RefundController`, `PaymentReversalController`, `InvoiceController`, notas de crédito, descuentos, `AuthorizationRequestController`, configuración versionada, precios) y **excepción** (`MpWebhookController`, D-485). Fuera de billing pero con endpoints de billing: `enrollment/controller/CourseEnrollmentController.java:3-5` y `ProgramEnrollmentController.java:3-6` (facturas ad hoc, avance de año), `identity/controller/StudentController.java:3-4` (`GetStudentBillingOverviewUseCase`). Mecanismo: anotación `@RequiresModule(module=BILLING, minMode=…)` por clase o método; apagado responde 404 (decisión de la épica); en `MIRROR` un `POST` de cobro responde 404 igual (el recurso "no existe" en ese modo).

### Listeners de eventos

`@EventListener`/`@TransactionalEventListener`/`@ApplicationModuleListener` en billing que reaccionan a eventos académicos: `YearBillingConfiguredListener`, `ChargesOnReactivationListener`, `CourseAdmissionInvoiceEnrollmentLinker`, `DiscountConsumptionService`, `InvoicePaidFollowUp`, y los de mora (`LateFeeOn*Listener`, `LateFeeCorrectionOn*Listener`, `LeftOutInvoiceCancellationOnReceiptRejectionListener`) → envoltorio `BillingModeGate.runIfFull(...)`. Del otro lado, escuchan eventos de billing: `enrollment/service/{CourseEnrollmentAdmissionPaymentListener,ProgramEnrollmentAdmissionPaymentListener,AdmissionEnrollmentStalledNotifier,GraduationBillingNotifier}`, `evaluation/service/CourseworkConditionRecalculator`: no necesitan guardia (sin emisor no hay evento), pero C3b2 lo verifica con un test.

### Puertos enrollment/graduation → billing (Épica 19 "modo apagado")

Hay ~40 imports directos de billing en enrollment/graduation/identity (lista completa con `grep "^import com.red_escuela.backend.billing" enrollment graduation identity`). Puertos que **ya existen**: `billing/api/EnrollmentDebtGuard` (usado en `enrollment/service/CourseEnrollmentService.java:45` y `ProgramEnrollmentService.java:52`), `enrollment/api/EnrollmentWithdrawalBillingPort` (implementado por `billing/api/WithdrawalCorrectsLateFeesPort`), `billing/api/AdmissionReceiptLookup`. Acoplamientos **sin puerto** que bloquean el modo apagado: `graduation/usecase/graduationrequest/VerifyGraduationRequestDebtService.java:4-5` y `ApproveGraduationRequestService.java:4` (`PendingDebtException`, `InvoiceQueryService`), `graduation/service/CertificateService.java:33-34`, `enrollment/service/SubjectSectionEnrollmentService.java:7,37` y `usecase/enrollmentfee/*` (`EnrollmentFeeRequirementService`), `enrollment/service/CourseEnrollmentApplicationService.java:9-36` y `usecase/programenrollmentapplication/ApproveProgramEnrollmentApplicationService.java:3-4` (emisión de factura de admisión, comprobante), y las entidades de enrollment que importan tipos de billing (`entity/CourseEnrollment.java:15`, `ProgramEnrollment.java:16-18`, `BillableEnrollment.java:6`, `ProgramEnrollmentApplication.java:12-13`). **Riesgo R1:** `ProgramCohort`/`ProgramYearBillingTemplate` viven en `billing.entity` pero enrollment las usa para ventanas de admisión (`ProgramEnrollmentService.java:20-44`); con billing apagado las cohortes siguen haciendo falta. C3b2 decide con Q7 si se mueven al lado académico o si el modo apagado conserva ese subconjunto. Modulith: billing declara `allowedDependencies` hacia enrollment, no al revés (`billing/package-info.java`): los puertos nuevos se declaran en `enrollment.api`/`graduation.api` y billing los implementa (inversión de dependencia).

### Notificaciones (`NotificationType`, 37 valores; `DeliveryCategory`, 1 valor)

`family()` nuevo en `NotificationType` (`ACADEMIC` | `BILLING`). Clasificación (verificada por productor/listener):

| Familia | Tipos |
|---|---|
| ACADEMIC (siguen siempre) | `SECTION_EVAL_CONFIG_PROPOSED/APPROVED/REJECTED/REMINDER`, `ATTENDANCE_CHANGE_REQUEST_APPROVED/REJECTED`, `GRADUATION_REQUEST_APPROVED/REJECTED`, `DIRECTOR_APPROVAL_REQUEST_APPROVED/REJECTED` (los emite `enrollment/service/DirectorApprovalRequestDecisionRecorder.java:38`), `COURSE_WAITLIST_EXPIRED` (`enrollment/service/CourseWaitlistExpiration.java:31`), `ANNOUNCEMENT_PUBLISHED/UPDATED`, `PROGRAM_APPLICATION_APPROVED` (sin el párrafo de pago cuando billing no está en `FULL`) |
| BILLING (se suprimen) | `SUSPENSION_LIFTED` (emitido solo desde billing: `InvoicePaidFollowUp.java:70`, `EnrollmentBillingComplianceRowProcessor.java:106`), `PAYMENT_RECEIPT_APPROVED/REJECTED`, `ENROLLMENT_FEE_EXEMPTION_GRANTED/REVOKED` (emite enrollment pero es de matrícula: `GrantEnrollmentFeeExemptionService.java:91`), `LATE_PAYMENT_SETTINGS_CREATED`, `AUTHORIZATION_REQUESTED`, `AUTHORIZATION_REQUEST_EXPIRED`, `CONFIGURATION_CHANGE_APPROVED/REJECTED`, `CONFIGURATION_VERSION_CANCELLED`, `PROGRAM_ENROLLMENT_STALLED` (espera pago de admisión), `PAYMENT_LEFT_AS_ACCOUNT_CREDIT`, `GATEWAY_PAYMENT_WITH_GATEWAY_OFF`, `PAYMENT_RECEIPT_APPLIED_TO_OLDER_DEBT`, `PAYMENT_CHARGED_BACK`, `CREDIT_NOTE_ISSUED`, `LATE_FEE_ISSUED`, `LATE_FEE_ISSUED_AFTER_FISCAL_WINDOW`, `LATE_FEE_CORRECTION_AFTER_FISCAL_WINDOW`, `COLLECTION_REMINDER`, `OVERDUE_CONTACT_LIST_UPDATED`, `DISCOUNT_QUOTA_EXHAUSTED`, `PAYMENT_RECEIPT_REVIEW_OVERDUE` |

`DeliveryCategory.COLLECTION_REMINDER` (`notification/delivery/domain/DeliveryCategory.java:4`) → `BILLING` (único valor; lo usan `CollectionReminderNotificationListener.java:68` y `PostWithdrawalSummaryNotificationListener.java:42`); también gana `family()` para que las categorías futuras declaren la suya. Punto de corte: in-app en `NotificationDispatcher.onDomainNotificationEvent` (`notification/NotificationDispatcher.java:22`), mail en el armado del `DeliveryEnvelope` (los dos listeners de arriba) y en el `EmailDispatchPlanningService` (`:131`, cuenta por categoría). Se suprime en origen con un contador `notification_suppressed_total{family,type}` y log `INFO`; no se encola para "más tarde" (si se vuelve a prender, no hay avalancha).

## Decisiones de diseño

1. **Una tabla de plataforma y una de instituto**, no columnas sueltas: `platform_feature(code PK, enabled, mode null, updated_at, updated_by)` (la tabla `module_entitlement` de la épica, con `mode` para billing) e `institute_setting(code PK, enabled, updated_at, updated_by_id)`. Los datos bancarios (alias, CBU, titular, QR) siguen en `payment_gateway_config`; `mp_enabled` se **migra** a `institute_setting` y la columna se deja de leer (se borra en una migración posterior, no en la misma).
2. **Lectura barata:** `FeatureSnapshot` inmutable en un `AtomicReference`, cargado al arrancar, reemplazado **después del commit** de cada cambio (`TransactionSynchronization.afterCommit`) y refrescado con TTL de 30 s como red de seguridad ante réplicas (ShedLock presente). Las consultas (`BillingModeGate`, `PaymentMethodAvailability`, `NotificationFamilyGate`) leen el snapshot, sin base. Métrica `feature_snapshot_age_seconds`.
3. **Auditoría:** tabla append-only `feature_change_log(id, level PLATFORM|INSTITUTE, code, before_json, after_json, actor_person_id, actor_kind HUMAN|SERVICE, reason, changed_at)`; se escribe en la misma transacción del cambio. Todo cambio exige `reason` (texto, 5–500 caracteres).
4. **Switches no pasan por pedidos de cambio (V2-14a):** son operativos con efecto inmediato, no versionados con vigencia (`ConfigurationScope` es configuración versionada que "impacta lo emitido desde entonces", D-095); el único aprobador sería el director (D-428: nadie decide su pedido), así que el circuito no agregaría control; y los de plataforma están por encima de billing. Control sustituto: preflight con 409 + auditoría + confirmación explícita en la UI (tabla Hoy/Nuevo/Diferencia, regla de pantallas de cambio). Propuesta D-483, ver Q2.
5. **API pensada para una consola central:** `/platform/**` es la misma API que consume la pantalla local; sin estado de sesión, idempotente (`Idempotency-Key`), contrato OpenAPI aditivo con tag `platform`. Autenticación entre servicios propuesta (no implementada en este plan): JWT firmado con clave asimétrica de la consola, `aud` = id del instituto, vida ≤ 5 min, clave pública fijada por instituto en el aprovisionamiento; se mapea a `actor_kind=SERVICE`. Justificación: la infra está separada por instituto (decisión 1 de la épica), por lo que no se comparte secreto simétrico entre institutos y comprometer uno no compromete al resto. Respondida Q1: JWT asimétrico, OK.
6. **Patrones:** Strategy/Policy ya vigente (`PolicySet`) para disponibilidad de medios; Port & Adapter con implementación "módulo apagado" (Null Object) para los puertos académicos; Snapshot inmutable (Value Object) para la lectura; State Machine (`BillingModeStateMachine`: `OFF↔MIRROR`, `MIRROR→FULL` solo con corte, `FULL→MIRROR/OFF` con preflight) siguiendo `PaymentStatusStateMachine`.

## Contrato OpenAPI (aditivo)

| Método y ruta | Rol | Notas |
|---|---|---|
| `GET /me/modules` | cualquier autenticado | `{billing:{mode}, fiscalInvoicing:{enabled}, analytics:{enabled}, paymentMethods:[{code,available}], billingNotifications:{enabled}, externalBilling:{enabled}}` (efectivo, ya combinado) |
| `GET /platform/features`, `PUT /platform/features/{code}` | PLATFORM_ADMIN | `reason` obligatorio, `If-Match` con versión |
| `POST /platform/billing-mode/changes` | PLATFORM_ADMIN | preflight + aplicación; 409 con la lista de bloqueos |
| `GET /platform/audit` | PLATFORM_ADMIN | paginado |
| `GET /institute-settings`, `PUT /institute-settings/payment-methods/{code}`, `PUT /institute-settings/billing-notifications`, `GET /institute-settings/audit` | lectura DIRECTOR/ADMINISTRATIVO; escritura DIRECTOR | `PUT /payment-config` deja de aceptar `mpEnabled` (campo deprecado, ignorado) |
| `GET /me/payment-methods` | autenticado | medios disponibles para pagar (alumno) o registrar (staff) |
| `GET /me/external-billing`, `GET /students/{id}/external-billing` | ALUMNO propio / ADMINISTRATIVO, DIRECTOR | solo `MIRROR`/`FULL` con fuente |
| `POST /platform/external-billing/previews`, `POST /platform/external-billing/applications` | PLATFORM_ADMIN | idempotentes |
| `POST /platform/billing-cutover/previews`, `POST /platform/billing-cutover` | PLATFORM_ADMIN (sin confirmación del director, Q3) | |

Filas para `authorization-matrix.csv` (columna nueva `PLATFORM_ADMIN` al final de los roles; **todas las filas existentes quedan `DENY` para `PLATFORM_ADMIN`**, D-484): `GET /me/modules` ALLOW para los 7; `GET /me/payment-methods` ALLOW los 7 menos anonymous; `GET /platform/features`, `PUT /platform/features/{code}`, `POST /platform/billing-mode/changes`, `GET /platform/audit`, `POST /platform/external-billing/previews`, `POST /platform/external-billing/applications`, `POST /platform/billing-cutover/previews`, `POST /platform/billing-cutover`: solo `PLATFORM_ADMIN` ALLOW; `GET /institute-settings` ALLOW ADMINISTRATIVO, DIRECTOR, PLATFORM_ADMIN; `PUT /institute-settings/payment-methods/{code}`, `PUT /institute-settings/billing-notifications`, `GET /institute-settings/audit`: solo DIRECTOR; `GET /me/external-billing`: ALUMNO (`ownership` = propio); `GET /students/{id}/external-billing`: ADMINISTRATIVO, DIRECTOR. El test de la matriz recorre todos los controllers: tiene que seguir en verde.

## Mockups necesarios (se hacen después con `vidrio-liquido-mockup` + `ux-advisor`; no ahora)

M1 Consola de plataforma (features del instituto, modo, auditoría) · M2 Asistente "Pasar a facturación completa" (corte, saldos de apertura, vista previa, confirmación Hoy/Nuevo/Diferencia) · M3 Sección del director "Medios de pago y avisos" (switches con estado deshabilitado por plataforma) · M4 Estado de cuenta del alumno en modo espejo (cuotas y pagos importados, sin botón de pagar, leyenda de origen y fecha de importación) · M5 Ficha del alumno para staff en modo espejo · M6 Importación: vista previa y resultado · M7 Estados "medio no disponible" en el paso de pago. Pantalla con poco texto y explicaciones en tooltip (UI con poco texto).

## Impacto en el front

`GET /me/modules` se carga una vez tras el login y se invalida al volver a la pestaña; menús y rutas de billing, factura electrónica, analytics se esconden por `billing.mode` y flags; las rutas ocultas redirigen al inicio. En `MIRROR`: "Pagos" del alumno muestra la vista espejo sin acciones. Los botones de pago se arman desde `paymentMethods`; **el backend rechaza igual** (la UI no es el control). Sin la sección de plataforma para quien no sea `PLATFORM_ADMIN` (no se renderiza, y el backend responde 403/404).

## Decisiones propuestas para el registro (D-477 en adelante; no escritas en el registro)

| ID | Tema | Decisión propuesta |
|---|---|---|
| D-477 | Features | Activación de módulos solo por `PLATFORM_ADMIN`. El director configura dentro de un módulo ya habilitado (configuración interna del módulo, no activación). Valor efectivo = plataforma habilitó Y la configuración interna está prendida. Confirmado por Gabriel 31-oct-2026. |
| D-478 | Modo de facturación | Tres valores: `OFF`, `MIRROR` (solo visualización de datos importados o ya existentes; el motor no emite, no recarga, no suspende, no avisa), `FULL`. Precisa la épica 19 y D-104 (factura electrónica exige `FULL`). |
| D-479 | Paso a completo | Solo con fecha de corte y saldo de apertura por alumno; historial importado congelado; **no** se prende el motor y se compensa. Volver a `FULL` desde `OFF`/`MIRROR` exige un corte nuevo aunque haya sido `FULL` antes. Precisa D-165 (no hay condonación). Corte: supuesto día 1 del mes, a confirmar (Q12). |
| D-480 | Medios de pago | Un medio apagado se **rechaza en backend** (efectivo, transferencia, pasarela). Los pagos y comprobantes ya en curso se terminan de procesar (espíritu de D-256). `mpEnabled` sale de `PUT /payment-config`. Precisa D-226. |
| D-481 | Medios de pago | No se puede apagar el último medio digital mientras haya oferta 100 % online (D-254, D-317) o facturas online abiertas. |
| D-482 | Avisos | Las notificaciones se clasifican en `ACADEMIC` y `BILLING`; apagar las de facturación las suprime en origen (sin cola diferida); las académicas no se tocan; en `MIRROR` y `OFF` las de facturación están apagadas. |
| D-483 | Autorización | Los switches de plataforma e instituto no pasan por pedidos de cambio con autorización (V2-14a); llevan preflight, motivo obligatorio y auditoría. Precisa D-095 y D-428. |
| D-484 | Roles | `PLATFORM_ADMIN` no accede a datos de alumnos ni a pagos; solo a configuración de features, importación y corte. No es asignable desde la app. Sin MFA por ahora (Q11); una sola cuenta: supuesto a confirmar. |
| D-485 | Webhook | Con billing en `OFF`/`MIRROR` o con el medio apagado, el webhook de pasarela responde 200, guarda el evento crudo y avisa a administración; nunca 404. Precisa D-256. Respuesta tentativa de Gabriel (Q10). |
| D-486 | Datos externos | Lo importado vive en tablas propias de solo lectura con id externo único; nunca se borra ni se mezcla con `Invoice`; al pasar a `FULL` queda congelado como historia. |
| D-487 | Auditoría | Todo cambio de feature o setting guarda quién, cuándo, antes/después y motivo. |
| D-488 | Suspensiones | Al pasar a `MIRROR`/`OFF` el estado de cobranza se congela (no se levanta ni se da de baja) y se muestra "al <fecha>". Confirmado por Gabriel (Q6): se conservan (se congelan), no se levantan. |

Ninguna contradice una decisión vigente: D-226 (MP apagado por defecto se mantiene), D-254/D-317 (se protegen con D-481), D-256 (D-485 la extiende), D-185 (el estado sigue en `billing.collections`), D-428 (D-483 la respeta).

## Observabilidad

Logs `INFO` en cada cambio (`feature_changed code=… before=… after=… actor=…`), en cada job saltado y cada notificación suprimida; gauges `feature_snapshot_age_seconds`, contadores `billing_job_skipped_total{job,mode}`, `notification_suppressed_total{family,type}`, `payment_method_rejected_total{method}`. Soporte diagnostica "¿por qué no se cobra/avisa?" mirando `GET /platform/audit` y `GET /me/modules` sin leer código.

## Tests (resumen; el detalle está en cada fase)

Por paquete con nombres en inglés (`billingOffReturns404OnInvoiceEndpoints`, `cashPaymentIsRejectedWhenCashMethodIsDisabled`, …). Se agrega a `ModularityTest` + ArchUnit: ningún módulo académico importa tipos de billing salvo por `*.api`. Escenarios temporales (estrategia de pruebas de billing): corrida nocturna en `MIRROR` no emite nada; en `FULL` después del corte emite desde el mes siguiente al corte.

## Fuera de alcance

Consola central (solo se deja la API y la decisión de autenticación), adaptador concreto del proveedor externo (C5d bloqueado), módulos de horas y sueldos, factura electrónica (Épica 20, solo se fija que exige `FULL`), cambio de proveedor de pasarela.

## Preguntas para Gabriel

1. **Autenticación entre servicios (consola central).** ¿Te sirve JWT firmado asimétrico con clave pública fijada por instituto, `aud` = instituto, ≤ 5 min? Alternativa: mTLS. Recomendación: JWT asimétrico, se implementa recién cuando exista la consola central; hoy basta el login de `PLATFORM_ADMIN`. **Respuesta de Gabriel (28-oct-2026):** JWT asimétrico, OK.
2. **¿Confirmás que los switches no pasan por V2-14a** (D-483)? Alternativa: que los cambios de plataforma sí necesiten la confirmación de otro `PLATFORM_ADMIN` (no aplica con una sola persona).
3. **Paso a `FULL`: ¿el director confirma?** Afecta su plata y sus alumnos. Recomendación: el `PLATFORM_ADMIN` prepara y ejecuta, el director debe confirmar con el mismo asistente (dos firmas). **Respuesta de Gabriel (28-oct-2026):** lo confirma Gabriel como `PLATFORM_ADMIN`; no hace falta la firma del director.
4. **Hoy el director "no permite transferencia, solo efectivo y MP".** En el código no existe switch de transferencia (hallazgo 1). ¿Querés decir que hoy la pantalla del director solo muestra efectivo y MP y falta el de transferencia? Asumí eso.
5. **Defaults al desplegar:** efectivo y transferencia prendidos (comportamiento actual), MP apagado (D-226). ¿Correcto? **Respuesta de Gabriel (28-oct-2026):** correcto: efectivo y transferencia prendidos y Mercado Pago apagado.
6. **Suspensiones vigentes al pasar a `MIRROR`/`OFF`** (D-488): ¿se congelan, o se levantan todas? ¿Un alumno suspendido pierde acceso a algo en el instituto? (No lo verifiqué en el código.) **Respuesta de Gabriel (28-oct-2026):** las suspensiones vigentes se conservan (se congelan), no se levantan.
7. **Cohortes y plantillas de facturación (R1):** ¿`ProgramCohort` y ventanas de admisión son académicas (se mueven fuera de billing) o con billing apagado no hay cohortes?
8. **`MIRROR` sin fuente externa:** si un instituto estuvo en `FULL` y pasa a `MIRROR`, ¿se ve su historia interna en modo lectura? Recomendación: sí, lectura de lo existente + lo importado.
9. **Último medio digital (D-481):** ¿bloqueo duro o solo advertencia con confirmación?
10. **Webhook en `OFF`/`MIRROR` (D-485):** ¿aceptás guardar el evento crudo y avisar, en vez de 404? **Respuesta tentativa de Gabriel (28-oct-2026):** sí, guardar el evento y avisar en vez de 404 (dijo "supongo que sí").
11. **Cuenta única de `PLATFORM_ADMIN`:** ¿una sola persona (vos) o varias? ¿MFA obligatorio? Recomendación: MFA obligatorio. **Respuesta de Gabriel (28-oct-2026):** sin doble factor (MFA) por ahora. La parte "una sola cuenta" no fue respondida explícitamente: supuesto: una sola cuenta (la de Gabriel), a confirmar.
12. **Fecha de corte (C5c):** ¿siempre primer día de mes (alinea con la emisión mensual y D-473) o libre? **Respuesta de Gabriel (28-oct-2026):** ambigua (contestó "sí" a "¿siempre el día 1 del mes o libre?"). Registrada como supuesto: día 1 del mes, a confirmar.
13. **Formato del proveedor externo** (bloquea C5d): ¿API REST, exportación CSV/XLSX, base compartida? ¿Qué id estable trae cada cuota y cada pago? ¿Trae moneda, anulaciones, notas de crédito, medio de pago? **ABIERTA (28-oct-2026):** Gabriel contestó "ok" a una lista, pero ya había dicho que el formato del proveedor no está definido; sigue abierta. C5d sigue BLOQUEADO.

Actualizado 31-oct-2026: solo PLATFORM_ADMIN activa módulos (decisión de Gabriel)
