---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 19C-3 — Modo de facturación (OFF / MIRROR / FULL)

Inventario con evidencia: [[Plan de implementación - Consola de features]] §Inventario. Decisiones D-478, D-482, D-485, D-488.

## Depende de
[[Fase 19C-1 - Núcleo de features y habilitaciones]]. Se coordina con [[Fase V2-11 - Pipeline nocturno y emisión mensual]] (rama `refactor/fase-v2-11a-2-nightly-steps` en curso): la guardia va en el orquestador de V2-11 cuando exista. Sigue abierto: R1 (cohortes y plantillas) y Q6 (suspensiones).

## Flujos y criterios
- Dado `OFF`, cuando se llama a cualquier endpoint de billing, entonces 404; cuando corre cualquier job de billing, entonces no hace nada y loguea `billing_job_skipped`.
- Dado `MIRROR`, cuando corre la noche, entonces no se emite, no se recarga, no se suspende ni se avisa; los endpoints de lectura responden y los de cobro dan 404.
- Dado `OFF`, cuando un alumno se inscribe, entonces no se le pide pago, no hay factura de admisión y no se crea obligación de matrícula; cuando pide el egreso, entonces no se verifica deuda (`NoBillingGraduationDebtQuery` devuelve "sin deuda").
- Dado `FULL`, todo se comporta exactamente como hoy (suite de billing existente en verde sin cambios).
- Dado `OFF`/`MIRROR`, cuando el director apaga las notificaciones de facturación o la plataforma las deshabilita, entonces no se crean notificaciones `BILLING` (in-app ni mail) y las `ACADEMIC` siguen intactas.
- Dado cualquier modo, cuando llega el webhook de pasarela, entonces 200 + registro + aviso.

## Paquetes
**C3a (~85k): jobs, listeners y controllers de billing.** `BillingModeGate` (en `platform.api`), guardia en los 10 jobs de billing de la tabla, envoltorio `runIfFull` en los listeners de billing, `@RequiresModule` en los 34 controllers según la clasificación lectura/cobro/excepción, `NOT_APPLICABLE / BILLING_MODE_NOT_FULL` en el pipeline de V2-11 si ya existe.
**C3b1 (~90k): puertos de egreso, matrícula y deuda.** `graduation.api.GraduationDebtQuery` + `BillingGraduationDebtAdapter` + `NoBillingGraduationDebtQuery` (reemplaza `PendingDebtException`/`InvoiceQueryService` directos en `VerifyGraduationRequestDebtService`, `ApproveGraduationRequestService`, `CertificateService`); `enrollment.api.EnrollmentFeeRequirementQuery` + adaptador/no-op (reemplaza `EnrollmentFeeRequirementService` en `SubjectSectionEnrollmentService`, `GetEnrollmentFeeStatusService`, `EnrollmentFeeObligationResponse`); `EnrollmentDebtGuard` gana implementación no-op.
**C3b2 (~90k): admisión, baja y entidades.** Puerto `AdmissionChargePort` (emisión de factura de admisión y comprobante: `ApproveProgramEnrollmentApplicationService`, `CourseEnrollmentApplicationService`), no-op para `EnrollmentWithdrawalBillingPort`, endpoints de factura ad hoc de `CourseEnrollmentController`/`ProgramEnrollmentController`/`StudentController` detrás de `@RequiresModule`, resolución de R1 según Q7, tipos de billing que quedan en entidades de enrollment (`EnrollmentPaymentStatus`, `ProgramCohort`). Test Modulith/ArchUnit: ningún paquete académico importa billing salvo `billing.api`.
**C3c (~55k): notificaciones por familia.** `NotificationFamily`, `NotificationType.family()`, `DeliveryCategory.family()`, `NotificationFamilyGate` en `NotificationDispatcher.onDomainNotificationEvent` y en los dos armadores de `DeliveryEnvelope`; switch del director `PUT /institute-settings/billing-notifications`; `PROGRAM_APPLICATION_APPROVED` sin párrafo de pago fuera de `FULL`.

## Patrón de diseño usado
Port & Adapter con Null Object ("módulo apagado", exigido por la Épica 19 y por la modularización de la Épica 18 Fase 3); Template Method ya vigente en `AbstractBillingRunStep` (V2-11) para centralizar la guardia; Decorator (`runIfFull`) para listeners.

## Tests
C3a: `billingOffMakesEveryBillingEndpointReturn404` (parametrizado sobre todos los controllers de `billing`, falla si aparece uno sin clasificar), `everyScheduledBillingJobSkipsWhenModeIsNotFull` (reflexión sobre `@Scheduled` en `billing`), `mirrorNightlyRunEmitsNothing` (temporal), `fullModeBehaviorIsUnchanged`. C3b1/C3b2: `graduationWithoutBillingReportsNoDebt`, `enrollmentWithoutBillingDoesNotRequireFee`, `admissionApprovalWithoutBillingIssuesNoInvoice`, `modularityTestRejectsAcademicToBillingInternalImports`. C3c: `billingNotificationIsSuppressedWhenFamilyIsOff`, `academicNotificationStillDeliveredWhenBillingFamilyIsOff`, `everyNotificationTypeDeclaresAFamily`, `everyDeliveryCategoryDeclaresAFamily`, `suppressionIncrementsCounter`.

## Verificación
Suite completa de billing sin cambios en `FULL`; recorrer manualmente alta de alumno y egreso con `OFF`; CI local completo (Modulith incluido).
