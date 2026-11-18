---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: borrador para revisión de Gabriel (14-nov-2026); depende de las respuestas de la funcional, no implementar todavía
fecha: 2026-11-14
---

# Gestión de lista de espera de vacantes — spec técnica

Spec funcional: [[Gestión de lista de espera de vacantes - funcional]]. Convenciones: `docs/context/backend.md` (package-by-feature + Use Case, identificadores en inglés, cero comentarios/javadoc salvo `package-info.java`), `docs/context/modules.md` (capas y reglas R-xx), `docs/context/frontend.md`.

> Todas las rutas son relativas a `backend/src/main/java/com/red_escuela/backend/` salvo indicación. Verificado leyendo `origin/develop` @ 536254ea0 (el checkout local de la sesión estaba 744 commits atrás; se leyó un worktree limpio de develop).

## 1. Contexto verificado

| Hecho | Evidencia |
|---|---|
| Estados `WAITLISTED` y `WAITLIST_EXPIRED` | `enrollment/entity/EnrollmentStatus.java` |
| Tres colas: materia (`SubjectSectionEnrollment`), módulo de curso (`CourseSubjectSectionEnrollment`), curso (`CourseEnrollment`) | `enrollment/service/SubjectSectionEnrollmentService.java:299`, `CourseEnrollmentService.java:204,218`, `CourseEnrollmentService.java:281` |
| Promoción de materias: `SectionWaitlistPromoter` lockea la comisión, exige ventana abierta, cuenta ocupados (ENROLLED/IN_PROGRESS/REGULAR), recorre `WAITLISTED` ordenado por `enrolledAt`, filtra "ya aprobó" y correlativas, promueve al primero | `enrollment/service/SectionWaitlistPromoter.java:36-61` |
| Promoción de módulos de curso: lógica privada duplicada en dos servicios, orden por `enrolledAt`, sin filtros de requisitos, **no mira la ventana de inscripción** | `enrollment/service/CourseEnrollmentService.java:293-306`, `CourseSectionEnrollmentService.java` (método `promoteNextFromWaitlist`) |
| Promoción del curso completo: solo si hay cupo (`hasCapacityFor`), primero por `enrollmentDate`; **no corre si la baja es `NONPAYMENT`** | `CourseEnrollmentService.java:235,246-247,281-291` |
| **La promoción no publica ningún evento ni notificación**: solo `setStatus(ENROLLED)` + `save` | los tres métodos de arriba |
| Subir el cupo no dispara promoción | `academicstructure/service/SubjectSectionService.java:112`, `CourseSectionService.java:112`, `CourseService.java:76` (solo `setCapacity`) |
| Vencimiento: solo el curso completo, job diario 08:00 con ShedLock; `Course.waitlistDeadline()` = inicio del período + offset de días | `enrollment/service/CourseEnrollmentWaitlistExpiryJob.java`, `CourseWaitlistExpiration.java:30-36`, `academicstructure/entity/Course.java:121-126`, migración `V44__course_waitlist_deadline.sql` |
| Evento y aviso de vencimiento existen (`COURSE_WAITLIST_EXPIRED`), preferencia `SUBJECT_ENROLLMENT` | `enrollment/events/CourseWaitlistExpiredEvent.java`, `notification/specialist/EnrollmentEventsNotificationListener.java`, `notification/domain/CourseWaitlistExpiredNotification.java`, `notification/specialist/UserPreferenceEventResolver.java:18` |
| Guardia de solapamiento de horarios del alumno **existe**, pero se usa solo al inscribir y cambiar de comisión | `enrollment/service/StudentScheduleOverlapGuard.java` (usos: `SubjectSectionEnrollmentService.java:66`, `ChangeSectionCandidatesFinder.java:30`); **no** está en `SectionWaitlistPromoter` |
| Conteo `waitlisted` por comisión ya se calcula | `enrollment/service/SectionOccupancyCounter.java:33`, `CycleOccupancyReader.java:29`, endpoint `GET /academic-offering-cycles/{id}/occupancy` (`enrollment/controller/CycleOccupancyController.java:19`) |
| Auditoría reutilizable: `AuditTrail.record(AuditRecord)` (propagación MANDATORY, actor resuelto del `SecurityContext`, motivo truncado a 500), tabla `audit_log` con CHECK sobre `action` y `entity_type`; precedente de uso en bajas del personal | `shared/audit/service/AuditTrail.java`, `shared/audit/AuditAction.java`, `AuditEntityType.java`, `enrollment/service/StaffEnrollmentChangeAuditor.java:23-35`, migraciones `V243__audit_log.sql`, `V246__audit_log_stage_2_3_actions.sql` |
| Frontend: solo insignias y textos ("te avisamos si se libera un lugar") | `frontend/src/features/enrollment/components/InscripcionWizard.jsx:338`, `lib/courseEnrollmentStatus.js:7`, `workspace/pages/AlumnoInicio.jsx:119` |
| Roles de los endpoints de matrículas: Preceptor/Administrativo escriben, Director lee y baja cursos | `enrollment/controller/SubjectSectionEnrollmentController.java`, `CourseEnrollmentController.java` (`@PreAuthorize`) |
| Última migración en develop: `V246`; master `V244` | `git ls-tree origin/develop backend/src/main/resources/db/migration/` |

Premisa corregida respecto del pedido: `SectionWaitlistPromoter` existe (no hay que crearlo) y los cursos sí promueven.

## 2. Decisiones tomadas (con motivo)

D1. **El módulo dueño es `enrollment`.** Es donde viven las tres colas y los promotores; la pantalla del personal es una nueva familia de casos de uso `enrollment/usecase/waitlist/`.

D2. **Unificar los tres promotores en un solo concepto, sin cambiar de módulo.** Extraer la promoción de módulos de curso y de curso completo a especialistas con la misma forma que `SectionWaitlistPromoter`. Motivo: hoy hay lógica duplicada en `CourseEnrollmentService` y `CourseSectionEnrollmentService`; sumar elegibilidad (solapamiento) y notificación en tres lugares copiados es la receta del bug. Se hace una sola vez en un componente común (ver Patrones).

D3. **Prioridad manual = columna `waitlist_prioritized_at` (timestamp nullable) en las tres tablas.** Orden de cola: `prioritized_at IS NOT NULL` primero (ascendente, "primer movido, primer promovido"), luego `enrolled_at`/`enrollment_date` ascendente, luego `id`. Motivo: no cambia el significado del FIFO, es reversible (null) y se puede ordenar en SQL sin reescribir fechas de inscripción (reescribir `enrolledAt` rompería `calculateAttemptNumber`, que usa `enrolledAt`, ver `SubjectSectionEnrollmentService.java:138-150`). El motivo y el actor van a `audit_log`, no a la tabla de matrícula.

D4. **Historial = `audit_log` reutilizado**, no tabla nueva. Se extienden los CHECK de `action`/`entity_type` (mismo patrón que V246) con: `WAITLIST_PROMOTED_AUTOMATICALLY`, `WAITLIST_PROMOTED_BY_STAFF`, `WAITLIST_PRIORITIZED_BY_STAFF`, `WAITLIST_REMOVED_BY_STAFF`, `WAITLIST_EXPIRED`. `entity_type` ya tiene `SECTION_ENROLLMENT`, `COURSE_SECTION_ENROLLMENT`, `COURSE_ENROLLMENT`. El historial de una cola se arma buscando las entradas de audit de **todos los ids de matrícula que alguna vez pertenecieron a esa comisión** (incluidos `WITHDRAWN`), por lo que no hace falta guardar el id de comisión en `audit_log`. Contra: la purga configurable (`AuditLogRetentionJob`) borra historia vieja; se acepta (el historial de espera pierde valor tras el período).

D5. **Subir el cupo promueve por evento síncrono.** `academicstructure` es capa inferior a `enrollment` (`modules.md`, capas): no puede llamarlo. Se publica `SectionCapacityChangedEvent` / `CourseCapacityChangedEvent` desde `academicstructure.events` y un listener de `enrollment` (`@EventListener` síncrono, misma transacción — fila "Evento síncrono" de `modules.md`) llama al promotor `n` veces (n = lugares nuevos). Motivo: atomicidad con el cambio de cupo y respeto de capas.

D6. **Elegibilidad en un solo componente** `WaitlistCandidateEligibility` (ver Patrones) con tres razones posibles: `ALREADY_PASSED`, `PREREQUISITES_NOT_MET`, `SCHEDULE_OVERLAP`. La promoción automática y la manual lo usan; la pantalla del personal muestra la razón. `StudentScheduleOverlapGuard` se reusa tal cual (`findOverlapForProgramSection` devuelve `Optional<SectionScheduleOverlapException>`, sirve para evaluar sin lanzar).

D7. **Aviso previo de vencimiento**: job nuevo diario (mismo patrón y misma cadencia que `CourseEnrollmentWaitlistExpiryJob`, con ShedLock) + columna `waitlist_expiry_reminded_at` en `course_enrollment` para no repetir el aviso. Motivo: idempotencia sin tabla de dedup extra.

D8. **Notificaciones por eventos de dominio nuevos**, mismo mecanismo del vencimiento (evento → `@ApplicationModuleListener` → `ProcessedEffectGuard.runEffectOnce` → `DomainNotificationEvent`). Tipos nuevos en `NotificationType`: `WAITLIST_PROMOTED`, `WAITLIST_PAUSED_BY_SCHEDULE_OVERLAP`, `WAITLIST_EXPIRING_SOON`, `WAITLIST_REMOVED_BY_STAFF`; los cuatro mapeados a `NotificationEvent.SUBJECT_ENROLLMENT` en `UserPreferenceEventResolver`. Textos en castellano; ver funcional 4.8.

D9. **Autorización**: lectura de colas `PRECEPTOR/ADMINISTRATIVO/DIRECTOR`; promover/priorizar/quitar `ADMINISTRATIVO/DIRECTOR` (pendiente de Q2). Endpoint del alumno solo con `CurrentPersonService` (nunca id de URL), regla del repo.

D10. **Fuera de la decisión**: NONPAYMENT sigue sin promover automáticamente (`CourseEnrollmentService.java:235`); el personal puede promover a mano.

## 3. Patrones de implementación

- **Extraer el algoritmo común y dejar variar los pasos (Template Method, resuelto por composición, no por herencia)**: los tres promotores comparten "lockear → verificar cupo → listar cola ordenada → filtrar elegibles → promover el primero → publicar evento". Varían: la entidad, el contador de ocupados, el repositorio, y los filtros de requisitos. Se resuelve con una interfaz estrecha `WaitlistQueue` (adaptador por tipo: `ProgramSectionWaitlistQueue`, `CourseSectionWaitlistQueue`, `CourseWaitlistQueue`) que expone `lock()`, `seatsFree()`, `orderedWaiting()`, `promote(entry)` y un `WaitlistPromoter` único que ejecuta el algoritmo. Motivo: una sola implementación del invariante "nunca más ocupados que el cupo" y de la publicación del evento. Composición en vez de herencia porque los adaptadores no comparten estado.
- **Specification / Policy (táctico DDD) para la elegibilidad**: `WaitlistCandidateEligibility` evalúa una lista de reglas (`AlreadyPassedRule`, `PrerequisitesRule`, `ScheduleOverlapRule`) y devuelve `EligibilityVerdict` (elegible o razón). La pantalla del personal reusa el mismo veredicto, por lo que lo que se muestra es exactamente lo que el promotor decide. Las reglas existentes (`SubjectRetakeGuard`, `ProgramPrerequisiteEvaluator`, `StudentScheduleOverlapGuard`) se envuelven, no se reescriben.
- **Domain Events**: promoción, pausa por solapamiento, quita y aviso previo son hechos de negocio; el módulo `notification` (capa superior) se entera por evento y nunca es llamado desde `enrollment` (regla "hacia arriba solo eventos").
- **Sin patrón nombrado** para las consultas de la pantalla del personal: son casos de uso de lectura directos sobre repositorios con proyecciones (código directo, a propósito).

## 4. Diseño técnico

### 4.1 Migración (`V247__waitlist_management.sql`; confirmar el número libre mirando `origin/develop` y `origin/master` justo antes de crearla, hoy develop va por V246)

```sql
alter table subject_section_enrollment add column waitlist_prioritized_at timestamp(6);
alter table course_subject_section_enrollment add column waitlist_prioritized_at timestamp(6);
alter table course_enrollment add column waitlist_prioritized_at timestamp(6);
alter table course_enrollment add column waitlist_expiry_reminded_at timestamp(6);

create index ix_subject_section_enrollment_waitlist
    on subject_section_enrollment (program_section_id, waitlist_prioritized_at, enrolled_at, id)
    where status = 'WAITLISTED';
create index ix_course_section_enrollment_waitlist
    on course_subject_section_enrollment (course_section_id, waitlist_prioritized_at, enrolled_at, id)
    where status = 'WAITLISTED';
create index ix_course_enrollment_waitlist
    on course_enrollment (course_id, waitlist_prioritized_at, enrollment_date, id)
    where status = 'WAITLISTED';

alter table audit_log drop constraint ck_audit_log_action;
alter table audit_log add constraint ck_audit_log_action check (action in (
    ...las 16 acciones vigentes de V246...,
    'WAITLIST_PROMOTED_AUTOMATICALLY', 'WAITLIST_PROMOTED_BY_STAFF',
    'WAITLIST_PRIORITIZED_BY_STAFF', 'WAITLIST_REMOVED_BY_STAFF', 'WAITLIST_EXPIRED'));
```
Las columnas de `course_subject_section_enrollment` / `course_enrollment` (`course_section_id`, `enrollment_date`) hay que **verificarlas contra el esquema real** antes de escribir la migración (no se leyó el DDL de esas tablas; los nombres de arriba se infieren de las entidades). Los índices parciales requieren que el Flyway de CI (Postgres real) los acepte: sí, Postgres los soporta.

### 4.2 Código (todo en inglés, sin comentarios)

- `enrollment/service/waitlist/`: `WaitlistPromoter`, `WaitlistQueue` (interfaz), `ProgramSectionWaitlistQueue`, `CourseSectionWaitlistQueue`, `CourseWaitlistQueue`, `WaitlistCandidateEligibility`, `EligibilityVerdict` (record con `eligible`, `reason`), `WaitlistEntryPrioritizer`, `WaitlistEntryRemover`, `WaitlistQueueReader`, `WaitlistPositionReader`, `WaitlistExpiryReminder`.
- `SectionWaitlistPromoter`, y los métodos privados de `CourseEnrollmentService`/`CourseSectionEnrollmentService`, se reemplazan por llamadas a `WaitlistPromoter` (refactor que preserva el comportamiento actual; sus tests actuales deben seguir verdes sin tocarse).
- `enrollment/usecase/waitlist/`: `ListWaitlistQueuesUseCase`, `GetWaitlistQueueUseCase`, `PromoteWaitlistEntryUseCase`, `PrioritizeWaitlistEntryUseCase`, `RemoveWaitlistEntryUseCase`, `GetWaitlistHistoryUseCase`, `GetMyWaitlistPositionUseCase` (+ `Command` donde hay 2+ parámetros). `@UseCase`; `@Transactional` va en los especialistas (ratchet).
- `enrollment/controller/WaitlistController.java` y `MeWaitlistController.java`.
- `enrollment/events/`: `WaitlistEntryPromotedEvent`, `WaitlistEntryPausedEvent`, `WaitlistEntryExpiringEvent`, `WaitlistEntryRemovedEvent` (ids y valores planos, `DomainEvent`, `CorrelationIds.current()`, como `CourseWaitlistExpiredEvent`). Se expone en `events/package-info.java` (`@NamedInterface("events")`).
- `academicstructure/events/`: `SectionCapacityChangedEvent(kind, sectionId, previousCapacity, newCapacity)`, `CourseCapacityChangedEvent(courseId, previous, new)`, publicados desde `SubjectSectionService:112`, `CourseSectionService:112`, `CourseService:76` solo si `new > previous` o `previous != null && new == null` (cupo ilimitado).
- `enrollment/service/waitlist/CapacityChangedWaitlistListener`: listener síncrono; calcula `freed = new - previous` (o "todos" si pasó a ilimitado) y llama al promotor.
- `notification`: cuatro `DomainNotification` nuevas + listener en `EnrollmentEventsNotificationListener`; `NotificationType` + `UserPreferenceEventResolver` + `frontend/src/lib/notificaciones.js` (etiqueta y tono).
- Reglas de arquitectura vigentes a respetar (hay tests que las hacen cumplir): controller solo llama casos de uso de su módulo; caso de uso no llama a otro caso de uso; `enrollment` no importa `notification`.

### 4.3 Contratos HTTP

Todos bajo `/api` como el resto (confirmar el prefijo mirando un controller existente al implementar).

| Método y ruta | Rol | Descripción |
|---|---|---|
| `GET /waitlists?kind=&termId=&onlyWithWaiting=true&page=&size=` | PRECEPTOR, ADMINISTRATIVO, DIRECTOR | Una fila por comisión/curso: `{kind, id, name, termId, capacity, occupied, free, waiting, nextExpiry}`. Paginado, orden `waiting desc`. |
| `GET /waitlists/{kind}/{id}` | ídem | Cabecera + cola ordenada: `{position, enrollmentId, student:{id,fullName,documentNumber}, joinedAt, via, prioritizedAt, verdict:{eligible, reason}, expiresOn}`. |
| `GET /waitlists/{kind}/{id}/history` | ídem | Entradas de `audit_log` de las matrículas de esa comisión, paginado. |
| `POST /waitlists/{kind}/entries/{enrollmentId}/promote` | ADMINISTRATIVO, DIRECTOR | Promueve a mano (exige cupo libre y veredicto elegible). Body `{reason?}`. |
| `POST /waitlists/{kind}/entries/{enrollmentId}/prioritize` | ADMINISTRATIVO, DIRECTOR | Body `{reason}` (10–500). Setea `waitlist_prioritized_at = now`. |
| `POST /waitlists/{kind}/entries/{enrollmentId}/remove` | ADMINISTRATIVO, DIRECTOR | Body `{reason, notifyStudentWithReason}`. Pasa a `WITHDRAWN`. |
| `GET /me/waitlist-positions` | ALUMNO | Para las inscripciones propias en espera: `{kind, enrollmentId, position, total, expiresOn}`; sin nombres ajenos. |

`kind` = `PROGRAM_SECTION | COURSE_SECTION | COURSE`. Errores (código estable en castellano para el mensaje, inglés para el code): `WAITLIST_NO_FREE_SEAT`, `WAITLIST_ENTRY_NOT_WAITING`, `WAITLIST_CANDIDATE_NOT_ELIGIBLE` (con `reason`), `WAITLIST_REASON_REQUIRED` (409/422 según el estándar del repo; mirar `GlobalExceptionHandler`).

Cambiar el cupo **no** tiene endpoint nuevo: usa la edición de comisión/curso existente; la promoción ocurre por el evento de D5.

### 4.4 Algoritmo del promotor (pseudocódigo)

```
promote(queue, maxToPromote):
  queue.lock()
  if !queue.isOpenForEnrollment(): return
  promoted = 0
  for entry in queue.orderedWaiting():            // prioritized_at nulls last, joinedAt, id
    if promoted == maxToPromote or queue.seatsFree() == 0: break
    verdict = eligibility.evaluate(entry)
    if !verdict.eligible:
      if verdict.reason == SCHEDULE_OVERLAP and !entry.alreadyNotifiedPaused: publish(Paused)
      continue
    queue.promote(entry)                           // status ENROLLED
    audit(WAITLIST_PROMOTED_AUTOMATICALLY or _BY_STAFF)
    publish(Promoted); promoted++
```
`maxToPromote` = 1 en bajas (comportamiento actual), `freed` en subida de cupo, 1 en promoción manual. El `lock()` y el orden de locks ascendente respetan el patrón actual (`lockSectionsAscending` en `CourseEnrollmentService`).

Nota de rendimiento: `orderedWaiting()` hoy se obtiene hacia memoria; para colas de decenas de personas es irrelevante. No hay N+1 nuevo que justificar; el listado `GET /waitlists` se arma con un `GROUP BY` por comisión (una consulta por tipo, 3 en total) y **no** itera inscripciones.

### 4.5 Pantalla del personal (frontend)

Paso previo obligatorio: `ux-advisor` + mockup Artifact en Dirección B + aprobación de Gabriel (ver funcional 8). Estructura propuesta, hasta el mockup:

- `frontend/src/features/enrollment/pages/ListasDeEspera.jsx` (listado) y `ListaDeEsperaDetalle.jsx`; ruta en `features/enrollment/routes.jsx`, roles `preceptor`, `administrativo`, `director`.
- Hooks `useWaitlists`, `useWaitlistQueue`, `usePromoteWaitlistEntry`, `usePrioritizeWaitlistEntry`, `useRemoveWaitlistEntry` con el estándar de TanStack Query ya usado en `features/attendance/hooks/`.
- Componentes (verificado el catálogo: `GlassCard`, `StatCard`, `StatusPill`, `EmptyState`, `LoadErrorState`, `Skeleton`, `TabCount`, `PageContainer`, `Button`, `Input`, `Textarea`, `Select`, `Tabs`, `Dialog` existen — `DocenteTomarAsistencia.jsx:1-30`). Un solo componente nuevo de feature: `WaitlistActionDialog` (motivo obligatorio + contador de caracteres), construido sobre `Dialog` + `Textarea`.
- Alumno: sumar "Lista de espera — posición X de Y" en `AlumnoMateriaDetalle.jsx` y en el detalle del curso, consumiendo `GET /me/waitlist-positions`; reemplazar el texto de `InscripcionWizard.jsx:338` por uno cierto una vez que el aviso exista.
- Textos al usuario en castellano; enums mostrados vía mapas de etiquetas (como `courseEnrollmentStatus.js`).

## 5. Observabilidad

- Log INFO por promoción: `Promoción de lista de espera: kind, sectionOrCourseId, enrollmentId, motivo=AUTO|MANUAL|CUPO_AMPLIADO`; WARN cuando se saltea un candidato (`reason`), con el id (no nombre).
- Métricas (Micrometer, mismo estilo que `EventPublicationMetrics`/`UseCaseMetricsAspect`): `waitlist.promotions{kind,mode}`, `waitlist.skipped{reason}`, `waitlist.expired`.
- El job de aviso previo loguea inicio/fin con candidatas/procesadas/fallidas como `CourseEnrollmentWaitlistExpiryJob`, y entra en `ScheduledJobFailureAspect`.
- Soporte puede reconstruir qué pasó con un alumno en `/audit-log` (`ListAuditLogController`, lectura del dueño) filtrando por el id de matrícula.

## 6. Tests (siguiendo `docs/context/testing.md`; nombres en inglés)

Unitarios (JUnit, sin Spring):
- `WaitlistCandidateEligibilityTest`: `alreadyPassedCandidateIsSkipped`, `unmetPrerequisitesCandidateIsSkipped`, `overlappingScheduleCandidateIsSkipped`, `eligibleCandidateIsPromoted`.
- `WaitlistPromoterTest`: `promotesFirstEligibleInFifoOrder`, `prioritizedEntryGoesBeforeEarlierEntries`, `twoPrioritizedEntriesFollowPrioritizationOrder`, `skippedCandidateKeepsItsPlace`, `doesNotPromoteWhenNoFreeSeat`, `promotesAsManyAsFreedSeats`, `doesNotPromoteWhenEnrollmentWindowClosed`, `unlimitedCapacityPromotesEveryone`, `tieOnJoinedAtBreaksById`.
- `WaitlistExpiryReminderTest`: `remindsOnceThreeDaysBeforeDeadline`, `doesNotRemindTwice`, `doesNotRemindWhenNoDeadlineConfigured`.

Integración (Spring + Postgres, patrón existente):
- `WaitlistPromotionIntegrationTest`: `withdrawalPromotesNextWaitingProgramStudent`, `withdrawalPromotesNextWaitingCourseSectionStudent`, `courseWithdrawalPromotesNextWaitingCourseStudent`, `nonpaymentWithdrawalDoesNotPromoteCourseStudent` (preserva D10), `promotionPublishesNotificationEvent`.
- `CapacityIncreasePromotesWaitlistIntegrationTest`: cupo 30→33 con 4 esperando promueve 3; 30→28 no saca a nadie; cupo a `null` promueve a todos.
- `WaitlistManagementControllerIntegrationTest`: `administrativeCanPrioritizeWithReason`, `prioritizeWithoutReasonIsRejected`, `preceptorCannotPromote` (403), `teacherCannotListWaitlists` (403), `studentSeesOwnPositionOnly`, `removeSendsNoReasonToStudentByDefault`, `historyListsAutomaticAndManualEvents`.
- Concurrencia (patrón de `docs/context/testing.md` para integridad): `concurrentPromotionsNeverExceedCapacity` con dos hilos sobre un único lugar libre y comprobación de `occupied <= capacity`.
- ArchUnit/Modulith: los tests de reglas de módulos existentes deben seguir verdes (listener en `enrollment` desde evento de `academicstructure`; `notification` solo por evento).
- Migración: el job de smoke de migraciones corre V246→V247 sin errores y el seed demo (`ci: el seed demo se ejecuta`, #868) sigue pasando.

Frontend (Vitest + Testing Library, patrón de `TabAlumnos.test.jsx`): `shows queue ordered by position`, `disables promote when no free seat`, `requires reason before prioritizing`, `hides actions for preceptor`, `shows student position without other names`.

Escenarios de prueba temporales (propios de esta spec, Definition of Ready): los 14 criterios de aceptación de la funcional (sección 6) se mapean 1:1 a los casos de arriba; el criterio 15 (visual) se valida a mano en navegador claro/oscuro/móvil.

## 7. Alcance explícito

Entra: gestión de cola (listar, detalle, historial, promover, priorizar, quitar), promoción al subir el cupo, notificaciones nuevas, aviso previo de vencimiento, elegibilidad por solapamiento, posición para el alumno, unificación de los tres promotores.
No entra: cambios de facturación/reembolso (Q6), vencimiento de comisiones de materia/módulo (Q1, si se aprueba se agrega un job análogo con la ventana del `Term`), oferta con tiempo de aceptación, caché, push/WhatsApp, reescritura de `enrolledAt`.

## 8. Verificación al implementar

1. `git fetch`, confirmar número de migración libre en `origin/develop` y `origin/master`.
2. Backend: tests de los módulos tocados + `mvn verify` completo (CI local obligatorio antes del PR; GitHub Actions sin minutos, ver memoria `project_ci_sin_minutos_actions`).
3. Lint y tests del front (`npm run lint`, `npm run build`, `npm run test`).
4. Manual con demo (`local,demo`): comisión llena con 3 esperando → baja de un inscripto → verificar promoción, notificación en la campanita y fila en `/audit-log`.
5. Aprobación del mockup registrada antes del primer commit de front.
6. PR contra `develop` con `--base develop`; revisión de contrato y migración (etiqueta `contract-break-approved` solo si el diff es de cambios seguros).

## 9. Dependencias y riesgos

- Q6 (pago del waitlisted de cursos) bloquea la promoción manual de cursos hasta confirmarla.
- Riesgo: refactor de los tres promotores toca el camino de bajas, que mueve plata en cursos (`withdrawalBillingPort`); mitigación: refactor primero con los tests actuales sin modificarlos, en un PR aparte previo a la pantalla.
- Riesgo: el listener síncrono corre dentro de la transacción de editar el cupo; si la promoción falla, el cambio de cupo se revierte. Es intencional (atomicidad) pero se avisa en el mensaje de error al personal.
