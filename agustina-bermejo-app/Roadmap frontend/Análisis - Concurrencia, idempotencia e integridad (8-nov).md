# Análisis - Concurrencia, idempotencia e integridad transaccional (8-nov)

Alcance: solo lectura sobre `origin/develop` @ `013400594` (extraído con `git archive`; no se corrió Maven ni tests, no se reprodujo ninguna carrera). Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo que diga `frontend/`.

## 0. Lo que ya está bien (no tocar)

- Cupos de materias: `SubjectSectionEnrollmentService.enroll/withdraw/changeSection` toman lock de matrícula de carrera y luego de comisión, con orden ascendente para dos comisiones (`:303-306`). Sin ciclo entre ellos.
- Notas: `GradeItemRecorder.loadProgramEnrollmentGrade:85-118` bloquea la matrícula (`lockProgramEnrollment`) y hay índice único por slot (V172). Publicación: único en V188.
- Asistencia: único `(enrollment, class_date)` (V19) y `ClassSession` único por fecha (V38). `Attendance.record()` no pisa un estado ya cargado distinto (`:99-107`).
- Idempotencia de plata: `IdempotencyKeyHandler` con hash canónico del pedido, claim con lock pesimista (`IdempotencyRecordRepository:18`), replay. El front manda la key en comprobante, efectivo, reembolsos, notas de crédito, anual por adelantado y aprobación de borradores.
- Refresh token: rotación por UPDATE condicional (`RefreshTokenRotator:41-60`) con gracia y revocación total ante reuso.
- Jobs: 24 de los 26 `@Scheduled` tienen `@SchedulerLock` (JDBC, hora de DB, `SchedulerLockConfig`); los 2 restantes son limpiezas en memoria. Zona horaria explícita `${app.timezone}`.
- Eventos: `@ApplicationModuleListener` (81) con outbox `event_publication`, reenvío cada 5 min y dead-letter (`EventPublicationResubmissionJob`). El listener que muestreé (`ProgramEnrollmentAdmissionPaymentListener`) es idempotente (lock + `exists`).
- Front: reintentos solo para métodos replayables o con Idempotency-Key (`api/retryPolicy.js`), borrador de asistencia en localStorage (`attendanceDraft.js`), estado por celda en la grilla de notas, botones con `isPending`.

## 1. Hallazgos priorizados

### C-1 (alta) Asistencia: `enrollmentId` del body no se valida contra la comisión
- Evidencia: `attendance/specialist/SectionAttendanceLoader.java:30-52` valida solo que el docente dicta `sectionId`; luego `statusByEnrollment(request)` pasa cada `entry.enrollmentId()` a `SectionAttendanceRecorder.recordProgramAttendance:33-41`, que hace `findProgramEnrollment(enrollmentId)` sin comprobar que pertenezca a esa comisión ni que esté activa.
- Escenario: un docente de la comisión A (o un cliente con un id viejo) envía un `enrollmentId` de la comisión B o de una matrícula `WITHDRAWN`. Se crea una asistencia (y falta) en una comisión que no dicta, se publica `AttendanceStatusChangedEvent` y se recalcula la condición del alumno ajeno (puede quedar LIBRE).
- Arreglo: en el Loader, cargar los ids válidos de la comisión (ENROLLED/IN_PROGRESS/REGULAR) y rechazar con 422 cualquier id fuera del conjunto. Test: id de otra comisión, id retirado, id duplicado.

### C-2 (alta) Se puede tomar asistencia sobre una clase cancelada y la cancelación no neutraliza faltas
- Evidencia: `ClassSessionUpserter.applyClassData:46-48` mantiene `CANCELED` pero igual se guardan asistencias (`SectionAttendanceLoader` no consulta el estado); `ClassSessionCanceller.cancel:46-52` solo cambia el estado, no toca asistencias existentes. Los conteos de ausencias que vi (`AttendanceRepository:33,43`) suman `ABSENT` por fila sin mirar la sesión.
- Escenario: el docente toma asistencia en una pestaña; desde otra (o un co-docente) cancela la clase por feriado imprevisto. Las ausencias ya cargadas siguen contando para el límite de faltas.
- Arreglo: rechazar la carga si la sesión está `CANCELED` y, al cancelar, o bien borrar/marcar las asistencias del día o excluirlas en los conteos (`join class_session ... status <> 'CANCELED'`). Decidir con el dueño cuál (ver pendientes).

### C-3 (alta) Lock order invertido en cursos: riesgo de deadlock y 500 genérico
- Evidencia: `enrollment/service/CourseEnrollmentService.enroll` (`:90-120`) toma `lockCourse` (`calculateStatusByCourseCapacity:191-195`) y después `lockCourseSection` por cada módulo (`:200-207`). `withdraw` (`:218-237`) hace al revés: `cancelModuleEnrollments` -> `promoteNextFromWaitlist` -> `lockCourseSection`, y recién después `promoteNextFromCourseWaitlist` -> `lockCourse`. Además `CourseWaitlistExpiration.expire` cancela módulos sin lock de curso y las secciones se recorren en el orden de `findByCourseEnrollmentId` (no determinista).
- Escenario: Tx1 (alumno se inscribe al curso C) tiene el lock de C y espera la sección S; Tx2 (baja de otro alumno del mismo curso) tiene S y espera C. Postgres aborta una con 40P01; `GlobalExceptionHandler` no mapea `DeadlockLoserDataAccessException`/`PessimisticLockingFailureException`, cae en `handleUnexpected` -> 500 `INTERNAL_ERROR` sin `retryable`.
- Arreglo: orden canónico único: curso primero, luego secciones por id ascendente, en enroll, withdraw, promoción y expiración. Mapear deadlock/lock timeout a 409 con `retryable=true` (el front ya lee `retryable`, `api/client.js:53`). Test de dos hilos con `CountDownLatch` (patrón ya usado para cupos).

### C-4 (alta) Lista de espera con huecos funcionales
Cuatro puntos, todos por lectura de código:
1. No se puede salir de la lista: `SubjectSectionEnrollmentService.withdraw:156` y `CourseSectionEnrollmentService.withdraw:36` solo aceptan ENROLLED/IN_PROGRESS. Un alumno en `WAITLISTED` queda atrapado y puede ser promovido más tarde a un cupo que ya no quiere (y generar cobro).
2. `changeSection` baja el origen antes de saber el estado en destino (`:196-199`, luego `calculateStatusByCapacity(destino)` `:205/:214`): si el destino está lleno el alumno pierde el cupo y queda en espera del destino. Debería rechazar (o conservar el origen) si destino no tiene lugar.
3. Reactivación conserva `enrolledAt` viejo (`:122-125` y `CourseEnrollmentService.createOrReactivateSubEnrollment:181-188`), y la cola ordena por `enrolledAt` (`findFirst...OrderByEnrolledAtAsc`): quien se había dado de baja y vuelve a entrar a la espera se cuela adelante de los demás.
4. Promoción de cursos sin chequeo de capacidad: `CourseSectionEnrollmentService.promoteNextFromWaitlist:50-58` y `CourseEnrollmentService.promoteNextFromWaitlist:262-269` promueven siempre al primero, a diferencia de la versión de carreras (`SubjectSectionEnrollmentService:272-284`, que verifica `occupied >= capacity`). Si la capacidad se bajó o hubo sobrecupo, cada baja sigue sumando gente por encima del cupo.
- Además `findFirst...OrderByEnrolledAtAsc` no desempata por id (mismo timestamp -> orden indefinido).
- Arreglo: permitir `WAITLISTED -> WITHDRAWN` sin promoción, actualizar `enrolledAt` al reactivar, extraer un `WaitlistPromoter` único con chequeo de capacidad y desempate `(enrolledAt, id)`, y validar capacidad destino en `changeSection`.

### C-5 (media-alta) Comprobantes de justificación: archivo huérfano si falla la transacción
- Evidencia: `attendance/specialist/TeacherAttendanceProofRecorder.java:38` y `academicrecord/specialist/AcademicRecordAttendanceProofRecorder.java:32` guardan el archivo antes de `submitProof` y no registran limpieza. El resto de los puntos de subida sí usan `TransactionBoundFileCleanup.deleteIfRolledBack` (avatar, documentos de postulación, QR) o `catch` con `delete` (`UploadPaymentReceiptService:21-28`).
- Escenario: el docente sube PDF de 5 MB, `submitProof` lanza (ya justificada, fuera de plazo) o el commit falla por `@Version` de `Attendance`: queda el PDF en disco sin fila que lo referencie, con datos personales del alumno.
- Arreglo: `fileCleanup.deleteIfRolledBack(relativePath)` justo después de `store`. Un job de barrido de huérfanos es opcional (ver backlog).

### C-6 (media-alta) Grilla de notas: N POST en paralelo sin tope contra el rate limit de escritura
- Evidencia: `frontend/src/features/evaluation/hooks/useTeacherGradeGrid.js:21-35` hace `Promise.allSettled(jobs.map(POST /grade-items))` sin límite de concurrencia. `config/RequestRateLimitFilter.java` tiene `user-write` capacidad 120 / 120 por minuto por usuario (defaults `:56-57`); POST no se reintenta (`retryPolicy.isReplayable`).
- Escenario: comisión de 60 alumnos x 3 parciales cargados de una vez = 180 POST: ~60 reciben 429, quedan marcadas en error (el diseño por celda lo tolera) pero el docente debe reintentar a mano y a la vez cada POST toma una conexión de Hikari (pool 20, `application.properties:142`) y un lock de matrícula, compitiendo con el resto de los usuarios.
- Arreglo corto: cola con 4-6 en vuelo y respeto de `Retry-After` en el front. Arreglo de fondo: endpoint transaccional por comisión que reciba el lote (una transacción, locks de matrícula en orden de id).

### C-7 (media) No hay `lock_timeout` ni `statement_timeout`
- Evidencia: solo `connection-timeout=10s` y `socketTimeout=300s` (`application.properties:144-149`); no hay `lock_timeout`. Las rutas con `PESSIMISTIC_WRITE` esperan indefinidamente (hasta 5 min por el socket).
- Escenario: una transacción larga (corrida de facturación mensual, reenvío de eventos) retiene un lock de estudiante o comisión; las inscripciones y bajas se encolan, agotan los 20 hilos/conexiones y la app parece caída para todos.
- Arreglo: `options=-c lock_timeout=8000 -c statement_timeout=60000` en la URL/data-source-properties (excluir jobs largos con su propio `SET LOCAL`), y mapear `CannotAcquireLockException`/`PessimisticLockingFailureException` a 409/503 `retryable`.

### C-8 (media) Una colisión de versión aborta toda la carga de asistencia
- Evidencia: `LoadProgramSectionAttendanceService.load` (`@Transactional`) procesa todas las filas y el listener síncrono `CourseworkConditionRecalculator` (`@EventListener`, mismo hilo y transacción) llama `recalculate...EnrollmentCondition` (`GradeItemRecorder:120-135`) que escribe la matrícula (`@Version`) sin tomar `lockProgramEnrollment`, a diferencia de la carga de notas (`:88`).
- Escenario: el docente guarda la asistencia de 40 alumnos mientras otro proceso carga una nota de uno de ellos (o dos pestañas guardan a la vez): `ObjectOptimisticLockingFailureException` -> 409 `CONCURRENT_MODIFICATION` para las 40 filas; el front conserva el borrador pero el usuario no sabe qué falló.
- Arreglo: lock de matrícula en `recalculate*` (orden ascendente de id en el lote) o un reintento acotado del caso de uso ante `ObjectOptimisticLockingFailureException`.

### C-9 (media) Edición concurrente de configuración sin versión visible: último gana en silencio
- Evidencia: de las entidades de `academicstructure` solo `SubjectSection` y `CourseSubjectSection` tienen `@Version`; `Course`, `Program`, `Subject`, `Term`, `Classroom`, `Holiday`, `ProgramSubject`, `ElectiveGroup` no. Y donde hay `@Version` (p. ej. `SectionEvaluationConfig`, `InstituteSetting`) la versión no viaja en los DTO ni se recibe en el PUT: el `@Version` solo protege dentro de una misma transacción, no "leí en pantalla / guardé 5 min después". La excepción es `PlatformFeatureController:74` con `If-Match` (CORS ya lo permite, `SecurityConfig:76`).
- Escenario: dos directores abren la edición de una materia/comisión/período; el segundo guardado pisa los cambios del primero sin aviso.
- Arreglo: definir contrato `version` en responses + `If-Match` (o campo `version` en el request) para las pantallas de edición compartida (comisiones, esquema/config de evaluación, períodos, ajustes del instituto); 409 `CONCURRENT_MODIFICATION` ya mapeado (`GlobalExceptionHandler:178-185`). Requiere spec (cambio de contrato) y ola con migración si se agrega `version` a tablas.

### C-10 (media) Eventos: entrega al menos una vez, con reentregas por diseño
- Evidencia: `republish-outstanding-events-on-restart=true` (`application.properties:201`) más reenvío cada 5 min de lo incompleto con edad mínima 5 min (`EventPublicationResubmissionJob:42,MINIMUM_AGE`). Un listener lento (>5 min) o un deploy rodante se reejecuta mientras el primero sigue. Executor con `CallerRunsPolicy` (`AsyncEventListenerConfiguration:30`): con cola llena (200) el listener corre en el hilo del request.
- Escenario: un listener que crea notificaciones/cargos y no es idempotente duplica. Hay 81; solo muestreé 3 (idempotentes).
- Arreglo: test de contrato "entregar el evento dos veces" para cada listener que escribe (generar con un parametrizado por reflexión sobre las clases con `@ApplicationModuleListener`); dejar el reenvío con antigüedad mayor al peor tiempo del listener.

### C-11 (baja-media) Publicación de notas: carrera con la carga de una nota
- Evidencia: `SectionGradeItemPublisher.publish:67-90` no toma ningún lock: cuenta, guarda la publicación y calcula destinatarios; `GradeItemPublicationLockChecker` consulta `exists` bajo READ COMMITTED.
- Escenario: el docente carga una nota justo mientras otro (o el mismo, en otra pestaña) publica: la nota queda posterior al conteo (no se notifica al alumno ni entra en el resumen) pero ya no puede editarse sin corrección auditada.
- Arreglo: `lockProgramSection`/`lockCourseSection` en el publicador y `FOR SHARE` sobre la publicación en el checker; doble clic de publicar ya está cubierto por el único (V188) pero devuelve 409 genérico `DATA_INTEGRITY` en vez de un mensaje claro.

### C-12 (baja-media) Vencimiento de listas de espera sin lock de curso
- Evidencia: `CourseWaitlistExpiration.expire:24-32` itera `WAITLISTED` sin `lockCourse`; compite con `promoteNextFromCourseWaitlist`. El job atrapa por curso (`CourseEnrollmentWaitlistExpiryJob:36-44`) y registra `failed`, sin reintento hasta mañana a las 8.
- Escenario: una baja promueve a un anotado a ENROLLED a la vez que el job lo vence: choque de `@Version`, ese curso no vence hoy.
- Arreglo: `lockCourse` al inicio de `expire`, mismo orden canónico de C-3.

### C-13 (baja) Idempotency-Key opcional en endpoints de plata
- Evidencia: `required=false` en recibos (`BankTransferReceiptSubmissionController:51,76`), efectivo (`StudentPaymentController:53`), notas de crédito (`CreditNoteController:52`), reembolsos (`RefundController:57,72`), inscripciones (`MeEnrollmentController:81`, `ProgramEnrollmentController:91`, `CourseEnrollmentController:77`). Si el cliente no la manda no hay deduplicación (el handler hace `skip` con key nula, `IdempotencyKeyHandler.isSkipped`).
- Hoy el front las manda en todos los flujos de plata. Riesgo: otro cliente o un cambio futuro. Arreglo: `required=true` en los de plata (como ya hacen anual por adelantado y aprobación de borradores) o rechazar key nula en pagos/reembolsos.

## 2. No verificado (a propósito, no tomar como afirmado)

- No ejecuté nada: ni tests de concurrencia, ni Postgres. C-3 (deadlock) y C-11/C-12 están razonados desde el orden de locks leído, no reproducidos.
- Núcleo de facturación leído solo en superficie: motor de corrida mensual, locks de `Invoice`/`StudentCurrentAccount`/`Payment`, cuotas por mora, webhook de Mercado Pago (`MpWebhookController` registra el evento crudo y procesa; no revisé la deduplicación por `data.id`) y los `REQUIRES_NEW` de `BillingRunRecorder`/`ReleasedRefundCreditAllocator`.
- Los 81 listeners: muestreé 3. No sé cuántos son idempotentes.
- Si `AttendanceRepository` tiene otras consultas de conteo que sí excluyen sesiones canceladas (vi solo las líneas 33, 43, 96-100).
- Si el front muestra algo útil ante 409 `CONCURRENT_MODIFICATION` en la asistencia (C-8); solo vi que el borrador no se pierde.
- Doble envío en otros formularios (alta de usuario/staff, inscripción manual desde dirección): el back cubre con únicos + `catch DataIntegrityViolation` (`CreateStaffService:68`, `RegisterService:69`), pero no revisé cada botón del front (muestra: asistencia y grilla de notas tienen guarda `isPending`).
- Multi-instancia: ShedLock y el outbox lo contemplan, pero el rate limiter y los limitadores de login son en memoria (`RequestRateLimitFilter`, `LoginRateLimiter`); por la decisión "infra separada por instituto" asumí una sola instancia.
- La primera extracción de `git archive` salió incompleta (errores "File exists"); descarté ese árbol y trabajé con una segunda, verificada con 4230 archivos Java.

## 3. Backlog (paquetes de hasta 100k tokens, cada uno entrega algo observable)

| Paquete | Alcance | Hallazgos | Resultado observable | Prioridad |
|---|---|---|---|---|
| CC-1 Asistencia íntegra | Validar pertenencia/estado de matrículas en la carga; rechazar carga en clase cancelada; decidir y aplicar tratamiento de faltas al cancelar; tests | C-1, C-2 | La API rechaza ids ajenos y cargas en clases canceladas | 1 |
| CC-2 Orden de locks y errores de lock | Orden canónico curso -> secciones asc.; `lockCourse` en expiración; mapeo deadlock/lock timeout a 409 `retryable`; `lock_timeout`/`statement_timeout`; test de dos hilos inscribir vs dar de baja | C-3, C-7, C-12 | Sin 500 por deadlock; el front reintenta | 1 |
| CC-3 Lista de espera correcta | Salir de la lista, `changeSection` seguro, `enrolledAt` al reactivar, `WaitlistPromoter` único con capacidad y desempate, tests de integración | C-4 | Alumno puede abandonar la espera; no pierde cupo al cambiar de comisión | 1 |
| CC-4 Archivos sin huérfanos | `deleteIfRolledBack` en comprobantes de asistencia; (opcional) barrido de archivos sin fila | C-5 | Sin PDFs huérfanos tras fallo | 2 |
| CC-5 Grilla de notas robusta | Cola con 4-6 en vuelo y respeto de 429/`Retry-After` en el front; evaluar endpoint de lote transaccional (spec previa) | C-6 | Guardar 180 celdas sin 429 | 2 |
| CC-6 Colisiones de versión en asistencia | Lock de matrícula en recálculo o reintento acotado; mensaje claro en el front ante `CONCURRENT_MODIFICATION` | C-8 | La asistencia de un curso no falla por una nota ajena | 2 |
| CC-7 Contrato de versión (spec primero) | `version` en responses + `If-Match`/campo en PUT de pantallas de edición compartida; 409 con diff mínimo en el front | C-9 | Aviso "alguien modificó esto" en vez de pisar | 3 (requiere spec y posible migración) |
| CC-8 Auditoría de listeners | Test parametrizado "entregar dos veces" sobre los 81 listeners; ajustar antigüedad de reenvío; revisar `CallerRunsPolicy` | C-10 | Lista de listeners no idempotentes corregidos | 3 |
| CC-9 Pulido de publicación y llaves | Lock de comisión al publicar, 409 con mensaje propio en doble publicación; `Idempotency-Key` obligatoria en plata | C-11, C-13 | Sin notas "colgadas" de una publicación; plata sin camino sin key | 3 |

Orden sugerido: CC-1 y CC-2 primero (integridad y caídas visibles), CC-3 en paralelo (no comparte archivos con CC-2 salvo `CourseEnrollmentService`; hacer CC-2 antes si coincide el mismo agente), luego CC-4/CC-5/CC-6. CC-7 necesita decisión de producto y spec.

## 4. Decisiones que necesito del dueño

1. Clase cancelada con asistencias ya cargadas (C-2): ¿se borran, se marcan como anuladas o se excluyen del conteo?
2. `changeSection` a una comisión llena (C-4.2): ¿rechazar, o permitir anotarse en la espera del destino conservando el cupo de origen hasta que haya lugar?
3. Alcance de CC-7: ¿qué pantallas de edición compartida importan primero (comisiones, esquema de evaluación, ajustes del instituto)?
