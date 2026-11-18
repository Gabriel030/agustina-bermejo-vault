# Inventario de operaciones con riesgo de concurrencia e idempotencia (25.B1)

Parte de [[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]]. Fecha: 3-nov-2026. Solo lectura del código.

## Alcance y método

- Código leído en `origin/develop` (dc3028ef), no en el worktree: el worktree de trabajo está desactualizado y no tiene `lockAllByIdOrdered` ni `docs/api/error-catalog.md`.
- 69 controllers con escritura. Protección verificada leyendo: servicios, repositorios (`findByIdForUpdate`, `@Lock`), entidades (`@Version`, 31), migraciones Flyway (índices únicos / exclusión) y ITs de concurrencia (20 archivos).
- Política de reintentos del front (Épica 24.2, decisión del 3-nov): GET/PUT/DELETE reintentables; **POST solo con `Idempotency-Key`**; máx. 3 intentos solo ante red/502/503/504. Solo 8 POST aceptan la clave (1 obligatoria, 7 opcionales: `error-catalog.md` L469-486). Los demás POST **no se reintentan** según el front, pero el usuario puede igual hacer doble clic o abrir dos pestañas, y el refresh concurrente de tokens lo dispara el propio cliente.
- Los errores `DataIntegrityViolationException` y `ObjectOptimisticLockingFailureException` salen como 409 (`GlobalExceptionHandler.java:139-150`): una carrera perdida contra un índice único o un `@Version` es un 409 limpio, no un 500.

## Panorama de protecciones

| Mecanismo | Dónde está |
|---|---|
| Lock pesimista `findByIdForUpdate` | Student (`StudentRepository:20`), secciones de programa y curso (`SubjectSectionRepository:30`, `CourseSubjectSectionRepository:30`), Course, ProgramEnrollment/CourseEnrollment, cuenta corriente, factura, precio, descuentos, solicitud de pago anual, item de corrida, standing de pago, plantilla de facturación |
| Lock ordenado de aulas | `ClassroomRepository.lockAllByIdOrdered` en `SectionModificationApprover.java:65` y `CreateCycleSectionService.java:64` |
| `@Version` | 31 entidades (asistencia, solicitudes de aprobación, inscripciones, notas, mesas, pagos, descuentos, anuncios) |
| Único / exclusión en BD | email (`V2`, `V79`), documento (`V101`), refresh/reset token hash (`V8`, `V9`), asistencia por inscripción+fecha (`V19`), sesión de clase por sección+fecha (`V38`), inscripción a mesa (`V19`), número de factura/nota de crédito (secuencias `V91`, `V103`), pago por clave de idempotencia (`V104`), recargos por mora con exclusión por rango (`V110`), corridas de facturación por período/fecha (`V152`, `V157`, `V159`), solicitud de egreso activa (`V21`), ciclo activo por programa+período (`V63`), período activo (`V168`) |
| `Idempotency-Key` | tabla `IdempotencyRecord` con lock (`IdempotencyRecordRepository:18`), solo billing/pagos + provisión del primer director (`V170`) |
| `ProcessedEffectGuard` | listeners de notificación y billing (~30), `IdentityEmailDispatcher` |
| ShedLock | jobs programados (único `@Scheduled` sin `@SchedulerLock`: `LoginRateLimiter.java:69`, limpia memoria local, correcto que no lo tenga) |

Billing de pagos/facturas/notas/descuentos/precios es la zona mejor protegida: 14 ITs de concurrencia propios (`CreditNoteConcurrencyIT`, `PaymentReversalConcurrencyIT`, `InvoiceIssuingConcurrencyIT`, `CurrentAccountAllocationConcurrencyIT`, etc.). Lo marco **bajo** salvo lo indicado. No leí cada operación de billing una por una (ver "No verificado").

## Tabla ordenada por riesgo

| # | Operación | Recurso | Protección actual | Test de concurrencia | Riesgo | Propuesta | Paquete sugerido |
|---|---|---|---|---|---|---|---|
| 1 | `POST /auth/refresh` · `RefreshTokenService.refresh` (`RefreshTokenService.java:26-37`) | Refresh token (rotación) | Ninguna: lee, filtra `!revoked`, marca revocado y guarda. Sin `@Version` ni lock en `RefreshToken`. El único en `token_hash` no frena porque el token viejo no se inserta de nuevo | No | **Alto** | `SELECT ... FOR UPDATE` sobre el token (`findByTokenHash` con `@Lock`) o `UPDATE refresh_token SET revoked=true WHERE id=? AND revoked=false` y exigir 1 fila afectada. Con eso solo uno gana; el otro recibe 401 y el front (24.2) debe serializar el refresh (un solo vuelo) | 25.B2-a (auth) |
| 2 | `POST /me/section-enrollments` y `/program-enrollments/{id}/section-enrollments` · `SubjectSectionEnrollmentService.enroll` (`:85-125`) | Cupo + unicidad alumno/materia | El chequeo de duplicado (`:98-103`, `:105-108`) ocurre **antes** del lock de sección (`:245`, dentro de `calculateStatusByCapacity`). Lock sobre sección serializa solo el cálculo de cupo. Sin índice único (alumno, sección) ni (inscripción de programa, materia) | `EnrollmentConcurrencyTest` solo cubre cupo=1 con dos alumnos (`:126`), no el doble envío del mismo alumno | **Alto** | Tomar `lockProgramSection` y `studentFinder.requireByIdForUpdate` **al principio**, antes de validar; más índice único parcial `(program_enrollment_id, subject_section_id) WHERE status NOT IN ('WITHDRAWN')` | 25.B2-b (inscripciones) |
| 3 | `POST /section-enrollments/{id}/change-section` y `/me/section-enrollments/{id}/change-section` (`:157-205`) | Cupo de la sección destino y origen | Lock de destino recién en `calculateStatusByCapacity` (`:245`); no se bloquea el origen ni se relee el estado de la inscripción bajo lock; `@Version` en la entidad evita pisar la inscripción pero no sobre-ocupar el destino de otra persona | No | **Alto** | Bloquear ambas secciones en orden de id (patrón `lockAllByIdOrdered`) antes de validar | 25.B2-b |
| 4 | `POST .../withdraw` + promoción de lista de espera (`:144-153`, `:234-242`) | Cupo liberado / primer en espera | `promoteNextFromWaitlist` bloquea la sección **después** de guardar la baja; la promoción no revalida capacidad. Dos bajas simultáneas pueden promover a la misma persona o dejar de promover | No | **Medio** | Bloquear sección antes de la baja; promover mientras haya cupo (bucle `while hay cupo y hay en espera`) | 25.B2-b |
| 5 | `POST /course-sections/{id}/attendance`, `/program-sections/{id}/attendance` · `SectionAttendanceRecorder.java:24-35`, `ClassSessionUpserter.java:36-44` | Asistencia por inscripción+fecha; sesión de clase | Buscar-o-crear + `@Version` en `Attendance`/`ClassSession` + únicos `uk_attendance_*_date` y `uk_class_session_*_date` (`V19`, `V38`). La carrera de dos creaciones pierde contra el índice y devuelve 409 | No | **Medio** (dato valioso, pero la BD ya impide el duplicado; el costo es un 409 que el docente ve como error) | Capturar `DataIntegrityViolation` en el upsert y releer; o `INSERT ... ON CONFLICT DO UPDATE` | 25.B2-c (asistencia) |
| 6 | `POST /course-section-enrollments/{id}/grade-items`, `/section-enrollments/{id}/grade-items` · `GradeItemService.java:77-103` | Nota / ítem de evaluación; condición del alumno (regular/libre) | Upsert por `(inscripción, tipo, número)` (lectura `:91-93`); `@Version` en `GradeItem`. **No hay índice único** sobre esa clave (no aparece en ninguna migración). Dos cargas simultáneas crean dos filas y la siguiente lectura `findBy...` falla por resultado no único. `applyProgramEnrollmentCondition` recalcula sin lock sobre la inscripción | No | **Alto** (una nota duplicada rompe la carga y el cálculo de condición) | Índice único `(enrollment_id, type, sequence_number)` por tipo de inscripción + lock `FOR UPDATE` sobre la inscripción antes del recálculo de condición | 25.B2-c |
| 7 | `POST /exam-boards/{id}/registrations`, `/me/exam-board-registrations` (`ExamBoardRegistrationService.java:79-141`) | Inscripción a mesa, intentos máximos, un solo final regular | Único `(mesa, inscripción)` (`V19`); conteo de intentos `countBy...StatusNot(WITHDRAWN)` (`:119`) sin lock → dos mesas distintas simultáneas pueden superar el tope de intentos | No | **Medio** | Lock sobre la inscripción de sección (`FOR UPDATE`) antes de contar intentos | 25.B2-c |
| 8 | `POST /classrooms/{id}/deactivate` · `ClassroomDeactivator.java:33-47` | Aula (baja) vs. altas/ediciones de horarios | `findById` sin lock; consulta slots activos y desactiva. `CreateCycleSectionService`/`SectionModificationApprover` toman lock de las aulas, pero el deactivator no entra en ese orden | No | **Medio** | Usar `lockAllByIdOrdered(List.of(id))` también aquí | 25.B2-d (aulas) |
| 9 | Aprobación/rechazo de solicitudes (`DirectorApprovalRequest`, `AttendanceChangeRequest`, `GraduationRequest`, `BankTransferReceipt`, `AuthorizationRequest`, ciclo) | Solicitud de aprobación | `@Version` en solicitudes de enrolamiento, asistencia, egreso; IT para modificaciones de sección (`SectionModificationConcurrencyIT:137,156`) y recibos (`BankTransferReceiptConcurrencyIT`, `PaymentReceiptReviewConcurrencyIT`). `AcademicOfferingCycle`, `Classroom`, `Term` **sin `@Version`** (aprobar/rechazar un ciclo dos veces concurrente: último gana) | Solo las listadas | **Medio** (ciclo/aulas/períodos) / **Bajo** (resto) | `@Version` en `AcademicOfferingCycle` y `Term`; test de dos hilos aprobar/rechazar ciclo | 25.B2-d |
| 10 | `POST /auth/reset-password` (`ResetPasswordService.java:36-52`) | Token de reset | Sin lock: dos usos simultáneos del mismo token cambian la clave dos veces (el último gana); el token se anula al final | No | **Medio** | `@Lock` o `UPDATE ... WHERE exchange_token_hash=? ` con una fila afectada | 25.B2-a |
| 11 | `POST /auth/register`, alta de staff, onboarding de alumno | Email / documento únicos | Únicos en BD (`V2`, `V79`, `V101`) y `catch DataIntegrityViolationException` en `RegisterService.java:68`, `StudentOnboarding.java:107`, `CreateStaffService.java:68` | No | **Bajo** | Ninguna; agregar IT de dos hilos por completitud | 25.B2-a |
| 12 | `POST /graduation-requests` (`GraduationRequestRegistrar.java:42-58`) | Solicitud de egreso activa | Índice único parcial `uk_graduation_request_active` (`V21`) + catch | No | **Bajo** | — | — |
| 13 | `POST /course-enrollments`/`/me/course-enrollments` (último cupo) | Cupo de curso, unicidad | Locks de alumno (`CourseEnrollmentService.java:88`), curso (`:182`, `:239`) y sección (`:193`, `:249`); `Idempotency-Key` opcional | `CourseEnrollmentLastSeatConcurrencyIT:89` | **Bajo** | Sin clave el doble clic crea 409/duplicado según el caso; hacer la clave obligatoria en el front | — |
| 14 | Aulas: alta de sección de ciclo y aprobación de modificación | Aula/horario | `lockAllByIdOrdered` | `CreateCycleSectionConcurrencyIT:108`, `SectionModificationConcurrencyIT:137-196` (dobles reservas, orden opuesto, sin deadlock) | **Bajo** | — | — |
| 15 | Billing: pagos, cobro en efectivo, recibos, notas de crédito, cancelaciones, reversos, reembolsos, cuenta corriente, mora, precios, promociones/descuentos, corridas mensuales/nocturnas, facturas ad hoc | Saldo, cuota, pago, factura, correlativos | Locks de cuenta/factura/precio/descuento, secuencias, únicos (`V102`-`V159`), `Idempotency-Key` (efectivo, recibos, ad hoc), `IdempotencyRecord` | 14 ITs de concurrencia (lista arriba) | **Bajo**, con 2 excepciones a revisar abajo | — | — |
| 15a | `POST /course-enrollments/{id}/student-discounts`, `/program-enrollments/{id}/student-discounts` | Descuento por alumno | Locks en consumo/revocación; **POST sin clave** | `StudentDiscountIssuingConcurrencyIT` | **Bajo** (cubierto por IT, mismo patrón) | — | — |
| 15b | `POST /payments/mp-webhook` (`MpWebhookController`) | Pago externo | Único por `(gateway, gateway_payment_id)` (`V104`) | No encontrado (no verificado) | **Medio** (webhook reenviado por la pasarela) | Verificar que el handler captura la violación y responde 200 idempotente | 25.B2-e |
| 16 | Anuncios: crear/editar/borrar + despachador programado | Destinatarios del anuncio | `@Version` en `Announcement`, único `(announcement_id, student_id)` (`V67`), ShedLock en el job, `ProcessedEffectGuard` en listener | No | **Bajo** | — | — |
| 17 | `POST /prospects`, `/prospects/{id}/confirm`, `/documents` | Prospecto / documento de identidad | Único de documento y email; confirmación **no verificada** | No | **Medio** (no verificado) | Leer `ProspectService` y agregar lock/único | 25.B2-a |

## No verificado (no pude confirmarlo leyendo)

- Cada operación de billing individual: me apoyé en que existe IT de concurrencia y en los índices; no leí línea por línea `ProgramEnrollmentService.withdraw`, `StudentWithdrawalGuard`, `AdvanceBillingYear`, `PaymentGatewayConfig`, `ProgramYearBillingTemplate`.
- `MpWebhookController`: no vi cómo trata el duplicado de `gateway_payment_id`.
- `ProspectService`, `ProgramEnrollmentApplication*`, `CertificateService` (numeración de certificados: no encontré secuencia ni único, no pude confirmar si existe un número correlativo), `UploadAvatarService`, `PlatformFeatureChanger`, `FirstDirectorProvisioner` (la clave `V170` sí es única).
- `RefreshToken`: confirmé que no hay `@Version` en la entidad ni lock en el servicio; no verifiqué si `AuthTokenIssuer` aplica algún tope de sesiones simultáneas.
- No ejecuté ningún test ni la aplicación.

## Casos borde de dominio hallados

Zona horaria: la app define `app.timezone` (America/Argentina/Buenos_Aires por defecto, `ApplicationTimeZone.java:8`) y un `Clock` (`ClockConfig.java:22`), con `ApplicationTime` para código estático. Sobrevive uso de reloj local sin `Clock`:

- `LocalDateTime.now()` sin `Clock` (usa la zona del servidor, no `app.timezone`): `TermResponse.java:20`, `CourseResponse.java:50` (ventana de inscripción mostrada al front), `CourseSectionService.java:75`, `SubjectSectionService.java:76`, `CreateCycleSectionService.java:79,95`, `CreateAcademicOfferingCycleService.java:54`, `ApproveCycleService.java:72`, `RejectCycleService.java:27`, `CreateAnnouncementService.java:50`, `UpdateAnnouncementService.java:60`, `ScheduledAnnouncementDispatchJob.java:49,98` (el despacho de anuncios programados compara contra hora de servidor).
- `Instant.now()` en `JwtService.java:42` (correcto en sí, pero los tests no pueden fijar el reloj).
- `ZoneId.systemDefault()` en `StoredPaymentFactsQuery.java:43`: convierte instantes a hora local del servidor, no de `app.timezone`.
- `ApplicationTime` inicializa `Clock.systemDefaultZone()` (`ApplicationTime.java:11`) hasta que alguien llame `useClock`; si el arranque no lo hace, usa la zona del proceso.
- Fin de año lectivo: la unicidad de período activo es por `(year_number, type)` (`V168`); no vi regla que impida abrir inscripción o facturar en un período cerrado más allá de la ventana (no verificado).
- Feriados: `Holiday` se consulta en la carga de asistencia (`AttendanceSectionAccess.java:3,23`, `ClassOnHolidayException`); no hay equivalente en el alta/modificación de horarios de sección ni en cancelación de clase (no verificado).
- Bajas con deuda: `WithdrawStudentWithEnrollmentGuardService` y `StudentWithdrawalGuard.java:29` bloquean la baja con inscripciones activas, pero la baja de inscripción con facturas abiertas depende de listeners (`LateFeeCorrectionOnWithdrawalListener`); no verifiqué el orden respecto de la lista de espera.
- Cambio de comisión: `changeSection` (`SubjectSectionEnrollmentService.java:157-205`) reactiva una inscripción WITHDRAWN existente en la comisión destino (`:193`) y calcula la condición por cupo sin repetir validaciones de ventana ni correlatividades (a confirmar).
- Lista de espera de cursos: `CourseEnrollmentWaitlistExpiryJob` corre a las 8:00 (`@Scheduled` con `zone`), protegido por ShedLock.

## Orden sugerido

1. 25.B2-a: refresh token y reset de clave (filas 1, 10, 11, 17). Depende de que el front serialice el refresh (Épica 24.2).
2. 25.B2-b: inscripciones a comisiones (filas 2, 3, 4).
3. 25.B2-c: notas, mesas y asistencia (filas 5, 6, 7).
4. 25.B2-d: aulas, ciclos, períodos (filas 8, 9).
5. 25.B2-e: webhook y revisión línea por línea de billing.

Cada paquete incluye el test de dos hilos con sabotaje (quitar el lock y ver el test fallar), como los de `SectionModificationConcurrencyIT`.
