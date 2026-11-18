---
proyecto: agustina-bermejo-app
tipo: spec de implementación
epica: 28
alcance: D-L3-01 a D-L3-14 y D-L3-18
fecha: 2026-11-05
estado: borrador para implementar
---

# 28-B D-L3 personas y períodos — spec de implementación

Decisiones: se respetan tal cual las D-L3-01 a 14 y 18 de la Épica 28 (sin reabrir). Lo no decidido está en "Preguntas abiertas" con default recomendado; los pasos usan ese default.
Reglas de código: identificadores en inglés, cero comentarios/javadoc, tests en inglés, ADR 0002 (no agregar líneas a `ModularityTest` baseline ni al frozen store de ArchUnit: toda llamada entre módulos va por `api`, evento o `*Port`; `@Transactional` solo en especialistas/`api`, **no** en casos de uso nuevos).
Comandos base (desde la raíz del repo): `./mvnw -f backend/pom.xml test -Dtest=<Clase>` · `./mvnw -f backend/pom.xml test -Dtest=ModularityTest,ArchitectureRulesTest` (verificar nombre real del test de ArchUnit con `grep -rl FreezingArchRule backend/src/test`) · front: `cd frontend && npx vitest run <ruta>` y `npm run lint` (`frontend/package.json:9,11`).
Migraciones: último en `origin/develop` = **V179** (`V179__section_shift_and_code.sql`); `origin/master` = V110. Este documento usa **V180** (personas) y **V181** (períodos/ciclos). Antes de crear cada archivo repetir `git fetch && git ls-tree -r origin/develop --name-only | grep db/migration | sed 's/.*V\([0-9]*\)__.*/\1/' | sort -n | tail -1`; si otro spec 28-x tomó el número, renumerar.

## Estado real verificado en código (para no rehacer)

| Hecho | Evidencia |
|---|---|
| `POST /students/{id}/withdraw` (ADMINISTRATIVO, DIRECTOR) deja `Person.status = DELETED` y guarda motivo/detalle; revoca sesiones | `identity/controller/StudentController.java:60-65`, `identity/usecase/student/WithdrawStudentService.java:24-32` |
| El guard de baja exige que no haya inscripciones activas (decorador) | `WithdrawStudentWithEnrollmentGuardService.java` |
| No existe reactivar alumno; sí para personal (`ReactivateStaffService`, usa `INACTIVE`) | `identity/usecase/staff/ReactivateStaffService.java:41` |
| `Student` no tiene fecha de alta ni de baja | `identity/entity/Student.java:19-52` |
| `Person` no tiene fecha de nacimiento; `changeDocument(type, number)` valida y normaliza | `identity/entity/Person.java:115-125` |
| `StudentResponse`/`StudentRecordResponse` ya traen `emailVerified` (lista) y `motivoBaja` (legajo, para todos los roles hoy) | `identity/dto/StudentResponse.java:6-25`, `StudentRecordResponse.java:7-46` |
| `GET /students` devuelve `List` sin paginar | `StudentController.java:44-52` (PAD-01 es otro spec) |
| No existe `PUT /students/{id}`; sí `ContactChangeRecorder.recordChange(personId, actorPersonId, ContactChangeType, old, new)` y enum `EMAIL_CHANGE_REQUESTED, EMAIL_CHANGE_CONFIRMED, DOCUMENT_CHANGED` | `identity/service/ContactChangeRecorder.java`, `identity/entity/ContactChangeType.java`, tabla `identity_contact_change_log` (`V173`) |
| El alumno usa `username = dni` al confirmar | `identity/api/StudentOnboarding.java:81` |
| `POST /prospects` es `permitAll` (autoinscripción) y sin `@PreAuthorize`; el resto de `/prospects/**` es PRECEPTOR/ADMINISTRATIVO, **sin DIRECTOR** | `config/SecurityConfig.java:91`, `enrollment/controller/ProspectController.java:37-77` |
| Límite de pedidos existente: `/prospects` por IP (`app.rate-limit.prospects.*`) y límite global por usuario | `config/RequestRateLimitFilter.java:50-71,100-122` |
| **No existe `GET /prospects`**, pero el front lo llama (`useProspectosList`) | `frontend/src/features/identity/hooks/useProspectos.js:4-9` |
| El front excluye al Director del alta | `frontend/src/features/identity/routes.jsx:24-25` |
| `/terms` ya permite PRECEPTOR, ADMINISTRATIVO y DIRECTOR (escritura) y las rutas `periodos*` ya incluyen los 3 roles; **falta el ítem de menú** en administrativo y director | `academicstructure/controller/TermController.java:63-116`, `academic-structure/routes.jsx` (rutas `periodos`), `frontend/src/routes/roleConfig.js:19,23,27` |
| `Term` solo tiene `StatusType` (ACTIVE/INACTIVE/DELETED); sin cierre | `academicstructure/entity/Term.java`, `shared/domain/StatusType.java:4-6` |
| Ciclos: `approve`/`reject` solo DIRECTOR; `AcademicOfferingCycleReviewer` (especialista) ejecuta aprobar/rechazar; el ciclo guarda `createdBy`, `decidedBy`, `rejectionReason` | `AcademicOfferingCycleController.java:75-123`, `academicstructure/service/AcademicOfferingCycleReviewer.java`, `entity/AcademicOfferingCycle.java:35-53` |
| Patrón evento -> notificación: evento en `academicstructure.events` + listener `@ApplicationModuleListener` en `notification` + `NotificationType` + `UserPreferenceEventResolver` | `academicstructure/events/HolidaysMissingForNextYearEvent.java`, `notification/HolidaysMissingNotificationListener.java`, `notification/SectionEvaluationConfigRejectedNotification.java`, `notification/NotificationTopic.java` (`DIRECTOR_APPROVALS`) |
| `CycleSectionResponse` no trae inscriptos; `academicstructure` está por debajo de `enrollment`, así que no puede contarlos | `academicstructure/dto/CycleSectionResponse.java:6-19`, orden de capas en `docs/context/modules.md` |
| Detalle de carrera/curso del preceptor: 215 y 180 líneas, rutas separadas | `frontend/src/features/academic-structure/pages/PreceptorDetalleCarrera.jsx`, `PreceptorDetalleCurso.jsx`, `routes.jsx` |

## Mapa de paquetes (cada uno ≤100k tokens)

| Paq. | Contenido | Depende de | Toca (conflicto si corre en paralelo) |
|---|---|---|---|
| **P1** BE | V180 + fechas de alta/baja + historial de estado + señales en DTO | - | `Student.java`, `StudentResponse`, `StudentRecordResponse`, `WithdrawStudentService`, `StudentOnboarding`, `NewProspect`, migración |
| **P2** BE | Reactivar alumno (D-L3-01) | P1 | `StudentController`, matriz CSV, error-catalog |
| **P3** BE | Editar alumno con confirmación y auditoría (D-L3-03) | P1 | `StudentController`, `ContactChangeType`, matriz CSV |
| **P4a** BE | Menores/tutor + datos del alta (D-L3-05) | P1 | `ConfirmProspectRequest`, `ConfirmedProspect`, `StudentOnboarding`, `ProspectService` |
| **P4b** BE | Director en el alta (D-L3-08), endpoint de personal + límite + auditoría (D-L3-09), `GET /prospects` (D-L3-04) | P1, P4a | `ProspectController`, `ProspectService`, `RequestRateLimitFilter`, `SecurityConfig` (sin cambio), matriz CSV |
| **P5** FE | Pantallas de personas (reactivar, señales, editar, alta, atajo, Director) | P2, P3, P4a, P4b | `features/identity/**`, `routes.jsx` |
| **P6** BE | Alerta de oferta sin ciclo (D-L3-10) + avisos de ciclos (D-L3-11) | - | `academicstructure` (cycle/service/events), `notification`, `NotificationType`, `NotificationEvent` |
| **P7** BE | Ocupación y solicitudes para el preceptor (D-L3-12) | - | `enrollment` (nuevo usecase+controller), `academicstructure/api/SectionFinder` |
| **P8** BE | Cierre de período/ciclo y borrado de período (D-L3-13) + V181 | P6 (comparte `AcademicOfferingCycleReviewer`/`NotificationType`: correr después) | `Term`, `TermController`, `AcademicOfferingCycle`, `TermEnrollmentWindowFinder`, evaluación |
| **P9** FE | Períodos: menú de Administrativo/Director, alerta, cierre, borrado (D-L3-18, 10, 13) | P6, P8 | `roleConfig.js`, `PreceptorPeriodos.jsx`, `PreceptorOfertaAcademica.jsx` |
| **P10** FE | Detalle unificado carrera/curso con ocupación y solicitudes (D-L3-14, 12) | P7 (+ mockup aprobado) | `features/academic-structure/pages/*Detalle*`, `routes.jsx` de academic-structure |

Paralelismo: {P1} -> {P2, P3, P4a en serie por conflicto en `StudentController`/`StudentOnboarding`; P2 y P3 pueden ir en paralelo si el segundo rebasa} -> P4b -> P5. {P6, P7} independientes entre sí y de P1-P5. P8 tras P6. P9 tras P8. P10 tras P7. Un bloque (P1-P5) y otro (P6-P10) corren en paralelo sin tocar los mismos archivos salvo `authorization-matrix.csv` y `docs/api/error-catalog.md` (resolver conflictos al rebasar; el catálogo se regenera, no se edita a mano).

---

# P1 — Fechas de alta/baja, historial de estado y señales (D-L3-04, D-L3-02)

**1. Objetivo / terminado.** El alumno guarda cuándo se dio de alta, quién lo dio de alta, cuándo se lo dio de baja y cada baja/reactivación queda en un historial. `GET /students` y `GET /students/{id}` devuelven las señales por rol. Terminado = migración aplicada con Flyway en limpio, tests de abajo en verde, `ModularityTest` sin diferencias.
**2. Prerrequisitos.** Ninguno. Migración: **V180**.
**3. Pasos.**

1. Crear `backend/src/main/resources/db/migration/V180__student_lifecycle_and_minor_data.sql`:
```sql
alter table person add column birth_date date;

alter table student
    add column registered_at timestamp,
    add column registered_by_person_id bigint references person(id),
    add column withdrawn_at timestamp,
    add column guardian_full_name varchar(200),
    add column guardian_relationship varchar(60),
    add column guardian_phone varchar(40),
    add column guardian_email varchar(255),
    add column emergency_contact_name varchar(200),
    add column emergency_contact_phone varchar(40);

create table student_status_change (
    id bigserial primary key,
    student_id bigint not null references student(id),
    change_type varchar(20) not null,
    reason varchar(500),
    actor_person_id bigint not null references person(id),
    occurred_at timestamp not null
);
create index idx_student_status_change_student on student_status_change(student_id, occurred_at desc);
```
Sin backfill (hallazgo: no hay datos productivos, `registered_at` nulo = "sin dato"; el front muestra "-").
2. Crear `identity/entity/StudentStatusChangeType.java`: `public enum StudentStatusChangeType { WITHDRAWN, REACTIVATED }`.
3. Crear `identity/entity/StudentStatusChange.java` (mismo estilo que `ContactChangeLog.java`: `@Getter @Entity @NoArgsConstructor(access = AccessLevel.PROTECTED) @Table(name = "student_status_change")`, campos `Long id`, `Long studentId`, `@Enumerated(EnumType.STRING) StudentStatusChangeType changeType`, `String reason`, `Long actorPersonId`, `LocalDateTime occurredAt`; constructor público `(Long studentId, StudentStatusChangeType changeType, String reason, Long actorPersonId, LocalDateTime occurredAt)`).
4. Crear `identity/repository/StudentStatusChangeRepository.java`: `interface StudentStatusChangeRepository extends JpaRepository<StudentStatusChange, Long> { List<StudentStatusChange> findByStudentIdOrderByOccurredAtDesc(Long studentId); }`.
5. Crear `identity/service/StudentStatusChangeRecorder.java` (`@Service`): método `void record(Long studentId, StudentStatusChangeType type, String reason, Long actorPersonId)` que guarda con la hora de `ApplicationTime.now()` (copiar el import de `ContactChangeRecorder.java`).
6. Modificar `identity/entity/Person.java`: agregar `@Column(name = "birth_date") private LocalDate birthDate;` (import `java.time.LocalDate`).
7. Modificar `identity/entity/Student.java`: agregar `@Column(name="registered_at") LocalDateTime registeredAt; @Column(name="registered_by_person_id") Long registeredByPersonId; @Column(name="withdrawn_at") LocalDateTime withdrawnAt;` y los 6 campos `guardianFullName, guardianRelationship, guardianPhone, guardianEmail, emergencyContactName, emergencyContactPhone` (`String`, columnas de V180).
8. Modificar `identity/api/NewProspect.java` a `public record NewProspect(String firstName, String lastName, String email, String phoneNumber, Long institutionId, Long registeredByPersonId) {}` y en `identity/api/StudentOnboarding.registerProspect` (línea 36) agregar `student.setRegisteredAt(ApplicationTime.now()); student.setRegisteredByPersonId(prospect.registeredByPersonId());` (nulo en autoinscripción). Actualizar el único llamador, `enrollment/service/ProspectService.java:59-60`, pasando `null` por ahora (P4b lo completa).
9. Modificar `WithdrawStudentService.withdraw` (`WithdrawStudentService.java:24`): inyectar `StudentStatusChangeRecorder` y `CurrentActorFinder` (`identity.api`), agregar tras `setWithdrawalDetail`: `student.setWithdrawnAt(ApplicationTime.now());` y `statusChangeRecorder.record(student.getId(), StudentStatusChangeType.WITHDRAWN, command.request().detail(), currentActorFinder.currentPerson().getId());`. Verificar con `grep -n "currentPerson" identity/api/CurrentActorFinder.java` la firma real.
10. Modificar `identity/dto/StudentResponse.java` -> `record StudentResponse(Long id, Long personId, String nombre, String apellido, String dni, String username, String email, StudentOnboardingStatus onboardingStatus, String status, Boolean emailVerified, LocalDateTime registeredAt, LocalDateTime withdrawnAt, String withdrawalReason, boolean hasAvatar)` con `from(Student student, boolean includeWithdrawalReason)`: `withdrawalReason = includeWithdrawalReason && student.getWithdrawalReason()!=null ? name : null`; `hasAvatar = person.getAvatarPath() != null`. Mantener `from(Student)` delegando con `false` solo si hay otros usos (`grep -rn "StudentResponse.from" backend/src`).
11. Modificar `StudentController.list` (`StudentController.java:46`): agregar parámetro `Authentication authentication` y `boolean director = authentication.getAuthorities().stream().anyMatch(a -> a.getAuthority().equals("ROLE_DIRECTOR"));` -> `.map(s -> StudentResponse.from(s, director))` (D-L3-02: solo el Director ve el motivo de baja; ver Preguntas abiertas P-1).
   Decidido (5-nov): B1, el booleano pasa a `director || administrativo` (roles `ROLE_DIRECTOR` y `ROLE_ADMINISTRATIVO`); ya no es solo Director.
12. Modificar `StudentRecordResponse` (`:7-46`): agregar al final `boolean emailVerified, LocalDate birthDate, LocalDateTime registeredAt, LocalDateTime withdrawnAt` y `from(Student student, boolean includeWithdrawalReason)` (el `motivoBaja`/`detalleBaja` pasan a nulos si `!includeWithdrawalReason`; `GetStudentRecordService` no cambia, el controller decide como en el paso 11). Los campos de menor/tutor los agrega P4a.

**Contrato JSON `GET /students` (item):**
```json
{"id":1,"personId":2,"nombre":"Ana","apellido":"Paz","dni":"30111222","username":"30111222","email":"ana@x.com","onboardingStatus":"CONFIRMADO","status":"ACTIVE","emailVerified":false,"registeredAt":"2026-11-05T10:00:00","withdrawnAt":null,"withdrawalReason":null,"hasAvatar":false}
```
Sin cambios de matriz ni de catálogo de errores en P1 (mismos endpoints y roles).

**4. Tests (JUnit, patrón `WithdrawStudentServiceTest`, `AbstractIntegrationTest`).**
- `identity/usecase/student/WithdrawStudentServiceTest.withdrawRecordsWithdrawnAtAndStatusChangeHistory`: arrange alumno CONFIRMADO sin inscripciones y actor ADMINISTRATIVO; act `withdraw`; assert `withdrawnAt != null` y una fila `WITHDRAWN` con el actor.
- `identity/api/StudentOnboardingRegisterProspectTest.registerProspectStoresRegisteredAtAndActor` y `...selfRegistrationLeavesActorNull`.
- `identity/controller/StudentControllerListTest.directorSeesWithdrawalReasonAndOthersDoNot`: MockMvc con rol DIRECTOR y luego ADMINISTRATIVO, comparar `withdrawalReason`.
- `identity/dto/StudentResponseTest.hasAvatarReflectsAvatarPath`.
**5. Verificar.** `./mvnw -f backend/pom.xml test -Dtest='WithdrawStudentServiceTest,StudentOnboardingRegisterProspectTest,StudentControllerListTest,StudentResponseTest,ModularityTest,AuthorizationMatrixTest'` (nombre real del test de matriz: `grep -rl AuthorizationMatrixFile backend/src/test`).
**6. Archivos que toca.** Los de los pasos 1-12 + tests; `ProspectService.java:59` (una línea).
**7. Trampas.** `Student`/`Person` son `@NamedInterface("model")`: agregar campos no rompe Modulith. `NewProspect` es record público de `identity.api`: cambiar su firma obliga a actualizar tests existentes (`grep -rn "new NewProspect" backend/src`). `Person.file` es `insertable=false`. No poner `@Transactional` en casos de uso nuevos (ADR 0002); `WithdrawStudentService` ya lo tiene congelado, no tocarlo. Sin comentarios.

---

# P2 — Reactivar alumno (D-L3-01)

**1.** `POST /students/{id}/reactivate` con motivo obligatorio; vuelve a `ACTIVE` sin inscripciones previas (la baja ya exige cero inscripciones activas) y sin deuda (facturación sin cambios). Terminado = endpoint, matriz, catálogo y tests.
**2.** Depende de P1. Sin migración.
**3. Pasos.**

1. Crear `identity/dto/ReactivateStudentRequest.java`: `public record ReactivateStudentRequest(@NotBlank @Size(max = 500) String reason) {}`.
2. Crear `identity/exception/StudentNotWithdrawnException.java`: `public class StudentNotWithdrawnException extends ConflictException { public StudentNotWithdrawnException(Long studentId) { super("El alumno " + studentId + " no está dado de baja"); } }` (`shared/exception/ConflictException`; mirar el constructor real con `sed -n 1,20p`).
3. Crear `identity/usecase/student/ReactivateStudentCommand.java`: `public record ReactivateStudentCommand(Long studentId, String reason) {}`.
4. Crear `identity/usecase/student/ReactivateStudentUseCase.java`: `void reactivate(ReactivateStudentCommand command);`
5. Crear `identity/usecase/student/ReactivateStudentService.java` (`@UseCase`, **sin** `@Transactional`; ADR 0002). Para respetar la regla "la transacción vive en el especialista", crear el especialista `identity/service/StudentReactivator.java` (`@Service`) con `@Transactional public void reactivate(Long studentId, String reason, Long actorPersonId)`:
   - `Student s = studentRepository.findById(id).orElseThrow(() -> new StudentNotFoundException(id));`
   - `if (s.getPerson().getStatus() != StatusType.DELETED) throw new StudentNotWithdrawnException(id);`
   - `s.getPerson().setStatus(StatusType.ACTIVE); s.setWithdrawalReason(null); s.setWithdrawalDetail(null); s.setWithdrawnAt(null); studentRepository.save(s);`
   - `statusChangeRecorder.record(id, StudentStatusChangeType.REACTIVATED, reason, actorPersonId);`
   - No restaura sesiones ni contraseña; el alumno entra con la que tenía o usa "olvidé mi contraseña".
   `ReactivateStudentService.reactivate` resuelve `currentActorFinder.currentPerson().getId()` y delega.
6. Modificar `StudentController.java`: inyectar `ReactivateStudentUseCase` en el constructor (líneas 36-42) y agregar:
```java
@PostMapping("/{id}/reactivate")
@ResponseStatus(HttpStatus.NO_CONTENT)
@PreAuthorize("hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public void reactivate(@PathVariable Long id, @Valid @RequestBody ReactivateStudentRequest request) {
    reactivateStudentUseCase.reactivate(new ReactivateStudentCommand(id, request.reason()));
}
```
7. Fila en `backend/src/test/resources/security/authorization-matrix.csv` (después de la línea de `/students/{id}/withdraw`, columnas `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,PLATFORM_ADMIN,ownership,body`):
`POST,/students/{id}/reactivate,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,`
(si el CSV exige cuerpo, copiar el formato de la fila de `withdraw`, línea 358).
8. Regenerar catálogo: `./mvnw -f backend/pom.xml test -Dtest=ErrorCatalogTest -Derror-catalog.write=true` (agrega `STUDENT_NOT_WITHDRAWN` 409 no reintentable; confirmar el código generado en `docs/api/error-catalog.md`).

**Contrato.** Request `{"reason":"Volvió a retomar estudios"}` -> `204`. Errores: `404 STUDENT_NOT_FOUND`, `409 STUDENT_NOT_WITHDRAWN`, `400` validación (motivo vacío), `403` para PRECEPTOR/DOCENTE/ALUMNO.

**4. Tests.**
- `ReactivateStudentServiceTest.reactivateRestoresActiveStatusAndClearsWithdrawalData` (alumno dado de baja -> status ACTIVE, `withdrawnAt` y motivo nulos, fila `REACTIVATED` con motivo y actor).
- `...reactivateDoesNotCreateEnrollments` (conteo de inscripciones antes/después igual a 0).
- `...reactivateActiveStudentThrowsStudentNotWithdrawn`.
- `...reactivateUnknownStudentThrowsStudentNotFound`.
- `StudentControllerReactivateTest.preceptorGetsForbiddenAndDirectorGetsNoContent` y `...blankReasonReturnsBadRequest`.
**5. Verificar.** `./mvnw -f backend/pom.xml test -Dtest='ReactivateStudentServiceTest,StudentControllerReactivateTest,AuthorizationMatrixTest,ErrorCatalogTest,ModularityTest'`.
**6. Toca.** `StudentController`, matriz, `error-catalog.md`, archivos nuevos de identity.
**7. Trampas.** El alumno dado de baja tiene `DELETED`, no `INACTIVE` (distinto del personal). `StudentWithdrawalGuard` solo aplica a baja. Si `Person.lockedUntil`/`failedLoginAttempts` quedaron seteados, no tocarlos. Un prospecto dado de baja también cabe: no filtrar por `onboardingStatus`.

---

# P3 — Editar datos del alumno (D-L3-03)

**1.** `PUT /students/{id}` para ADMINISTRATIVO y DIRECTOR; email y DNI exigen `confirmSensitiveChange=true` y quedan auditados; al cambiar email se marca no verificado y se reenvía verificación. Terminado = endpoint, auditoría y tests.
**2.** Depende de P1 (campo `birthDate`). Sin migración.
**3. Pasos.**

1. Crear `identity/dto/UpdateStudentRequest.java`:
```java
public record UpdateStudentRequest(
    @NotBlank @Size(max = 120) String name,
    @NotBlank @Size(max = 120) String lastname,
    @Size(max = 20) String sex,
    @Size(max = 80) String nationality,
    @Size(max = 40) String phoneNumber,
    @Past LocalDate birthDate,
    @NotNull DocumentType documentType,
    @NotBlank String dni,
    @NotBlank @Email String email,
    @Valid AddressRequest address,
    boolean confirmSensitiveChange) {}
```
`DocumentType` = `com.red_escuela.backend.shared.domain.DocumentType` (el de `Person`). `AddressRequest`: reutilizar el record de dirección que ya use `UpdateStaffRequest.java`/`UpdateOwnProfileRequest.java` (leerlos primero; si no existe uno reutilizable, crear `identity/dto/AddressRequest(String street,String number,String floor,String city,String state,String postalCode,String country)`).
2. Crear `identity/exception/SensitiveChangeNotConfirmedException.java` extendiendo `BadRequestException`: `super("Cambiar email o documento requiere confirmación explícita")`.
3. Agregar a `ContactChangeType` el valor `EMAIL_CORRECTED_BY_STAFF` (cabe en `varchar(40)`; no hay `check` en `V173`, verificar con `cat backend/src/main/resources/db/migration/V173__identity_contact_change_log.sql`).
4. Crear especialista `identity/service/StudentProfileEditor.java` (`@Service`, `@Transactional`) con `public Student edit(Long studentId, UpdateStudentRequest request, Long actorPersonId)`:
   - cargar `Student` (o `StudentNotFoundException`), `Person p`.
   - `boolean emailChanged = !Objects.equals(p.emailValue(), request.email()); boolean documentChanged = p.getDocumentType() != request.documentType() || !Objects.equals(p.getDni(), request.dni());` (comparar con el valor normalizado: construir `DocumentNumber.of(type, dni).value()` antes de comparar).
   - `if ((emailChanged || documentChanged) && !request.confirmSensitiveChange()) throw new SensitiveChangeNotConfirmedException();`
   - email: validar unicidad igual que el flujo propio (`EmailChangeRequester`/`PendingEmailChangeConfirmer`: leerlos y reutilizar el chequeo que lanza `EmailAlreadyExistsException`), `p.setEmail(request.email()); p.setEmailVerified(false); contactChangeRecorder.recordChange(p.getId(), actorPersonId, ContactChangeType.EMAIL_CORRECTED_BY_STAFF, oldEmail, newEmail);` y encolar verificación con `SendEmailVerificationUseCase` — como es un caso de uso, **no** se llama desde el especialista: lo llama `UpdateStudentService` después (paso 6).
   - documento: `p.changeDocument(type, dni); if (student.getOnboardingStatus()==CONFIRMADO) p.setUsername(p.getDni());` (el username del alumno es el DNI, ver `StudentOnboarding.java:81`) y `contactChangeRecorder.recordChange(..., ContactChangeType.DOCUMENT_CHANGED, oldDocument, newDocument)`; en `DataIntegrityViolationException` lanzar `DniAlreadyExistsException(type, dni)` (patrón de `StudentOnboarding.flushRejectingDuplicateDocument`, `:104-111`). Si cambió el documento, revocar sesiones (el username cambia): ver paso 6.
   - resto: `setName, setLastname, setSex, setNationality, setPhoneNumber, setBirthDate` y la dirección sobre `p.getAddress()`.
5. Crear `identity/usecase/student/UpdateStudentCommand.java`: `record UpdateStudentCommand(Long studentId, UpdateStudentRequest request) {}` y `UpdateStudentUseCase { StudentUpdateResult update(UpdateStudentCommand command); }` con `record StudentUpdateResult(Student student, boolean emailChanged, boolean documentChanged)` en el mismo paquete.
6. Crear `UpdateStudentService` (`@UseCase`, sin `@Transactional`): llama `studentProfileEditor.edit(...)`; si `emailChanged` -> `sendEmailVerificationUseCase.sendVerification(studentId)` (mismo caso de uso que usa `enrollment/service/ProspectService.java:65`, es de otro subdominio `emailverification`: **verificar R1/R2 de ArchUnit**: un caso de uso no llama a otro `*UseCase`. Si falla la regla, mover el envío al especialista llamando al colaborador que usa `SendEmailVerificationService` internamente: `grep -n "class\|private final" identity/usecase/emailverification/SendEmailVerificationService.java` y usar ese especialista); si `documentChanged` -> revocar sesiones con el mismo colaborador que usa `RevokeAllSessionsService`. Devolver el `Student` actualizado.
7. Modificar `StudentController`: agregar
```java
@PutMapping("/{id}")
@PreAuthorize("hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public StudentRecordResponse update(@PathVariable Long id, @Valid @RequestBody UpdateStudentRequest request, Authentication authentication) {
    return StudentRecordResponse.from(updateStudentUseCase.update(new UpdateStudentCommand(id, request)).student(), isDirector(authentication));
}
```
8. Matriz: `PUT,/students/{id},DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,` (ver si el CSV pide `body`, copiar de otro `PUT`). Catálogo: regenerar (agrega `SENSITIVE_CHANGE_NOT_CONFIRMED` 400).

**Contrato.** Request: ver DTO (ejemplo `{"name":"Ana","lastname":"Paz","sex":"F","nationality":"Argentina","phoneNumber":"+54...","birthDate":"2001-04-02","documentType":"DNI","dni":"30111222","email":"nuevo@x.com","address":{"street":"Mitre","number":"10","city":"Rosario"},"confirmSensitiveChange":true}`). Response `200` = `StudentRecordResponse`. Errores: `400 SENSITIVE_CHANGE_NOT_CONFIRMED`, `404 STUDENT_NOT_FOUND`, `409 EMAIL_ALREADY_EXISTS`, `409 DNI_ALREADY_EXISTS`, `403`.
**4. Tests.** `UpdateStudentServiceTest.` `updateWithoutConfirmationRejectsEmailChange`, `updateEmailMarksUnverifiedRecordsAuditAndSendsVerification`, `updateDocumentChangesUsernameRecordsAuditAndRevokesSessions`, `updateDuplicateEmailThrowsEmailAlreadyExists`, `updateDuplicateDocumentThrowsDniAlreadyExists`, `updatePhoneOnlyDoesNotRequireConfirmation`; `StudentControllerUpdateTest.preceptorGetsForbidden`.
**5. Verificar.** `./mvnw -f backend/pom.xml test -Dtest='UpdateStudentServiceTest,StudentControllerUpdateTest,AuthorizationMatrixTest,ErrorCatalogTest,ModularityTest,<test ArchUnit>'`.
**6. Toca.** `StudentController`, `ContactChangeType`, DTO/excepciones/servicios nuevos, matriz, catálogo.
**7. Trampas.** Alumnos Google (`authProvider=GOOGLE`, D-L1-03 sin decidir) : si `p.getAuthProvider() != LOCAL` y cambia el email, **no** permitir (lanzar `BadRequestException` con mensaje "cuenta vinculada a Google") hasta que se decida (Pregunta P-4). `EmailAddress` valida formato: capturar `IllegalArgumentException` como 400. La verificación por email no debe enviarse si la transacción hace rollback (usar el evento existente `EmailVerificationIssuedEvent` vía el colaborador, no enviar directo).

---

# P4a — Menores, tutor y datos del alta (D-L3-05)

**1.** El alta captura fecha de nacimiento, sexo y nacionalidad; si el alumno es menor de 18 al confirmar, tutor y contacto de emergencia son obligatorios (400 si faltan). Terminado = DTO, validación de dominio, legajo devuelve los datos.
**2.** Depende de P1 (columnas). Sin migración.
**3. Pasos.**

1. Crear `identity/domain/LegalAge.java`: `public final class LegalAge { public static final int ADULT_YEARS = 18; private LegalAge() {} public static boolean isMinor(LocalDate birthDate, LocalDate today) { return birthDate.plusYears(ADULT_YEARS).isAfter(today); } }`.
2. Crear en `identity/api/`: `GuardianContact(String fullName, String relationship, String phone, String email)` y `EmergencyContact(String name, String phone)` (records).
3. Modificar `identity/api/ConfirmedProspect.java` -> agregar al final `LocalDate birthDate, String sex, String nationality, GuardianContact guardian, EmergencyContact emergencyContact` (leer el record actual y conservar el orden previo).
4. Crear `identity/exception/BirthDateRequiredException.java` y `identity/exception/GuardianRequiredForMinorException.java` (ambas `extends BadRequestException`; mensajes "La fecha de nacimiento es obligatoria" / "Un menor de edad requiere tutor y contacto de emergencia").
5. Modificar `StudentOnboarding.confirmProspect` (`StudentOnboarding.java:73`): tras cargar `person`, `if (confirmation.birthDate()==null) throw new BirthDateRequiredException(); person.setBirthDate(...); person.setSex(...); person.setNationality(...);` y
```java
if (LegalAge.isMinor(confirmation.birthDate(), ApplicationTime.today())) {
    if (guardianIncomplete(confirmation.guardian()) || emergencyIncomplete(confirmation.emergencyContact())) throw new GuardianRequiredForMinorException();
}
```
copiando guardian/emergency al `Student` en ambos casos (aunque sea mayor, si vienen). `guardianIncomplete` = nulo o `fullName`/`relationship`/`phone` en blanco; `emergencyIncomplete` = nulo o `name`/`phone` en blanco. Si `ApplicationTime` no tiene `today()`, usar `LocalDate.now(clock)` inyectando `Clock` (como `ProspectService`).
6. Modificar `enrollment/dto/ConfirmProspectRequest.java` agregando: `@NotNull @Past LocalDate birthDate, String sex, String nationality, @Valid GuardianRequest guardian, @Valid EmergencyContactRequest emergencyContact` + records `enrollment/dto/GuardianRequest(@NotBlank String fullName, @NotBlank String relationship, @NotBlank String phone, @Email String email)` y `EmergencyContactRequest(@NotBlank String name, @NotBlank String phone)`. Modificar `SaveProspectDraftRequest.java` con los mismos campos opcionales (sin `@NotNull`), `ProspectDraft.java` y `StudentOnboarding.saveProspectDraft` (`:51-70`, setear solo si no nulos, igual que la dirección). Actualizar `ProspectService.confirm` (`:109-117`) y `saveDraft` (`:71-75`) al construir los records.
7. Modificar `StudentRecordResponse.java` agregando `boolean minor, GuardianResponse guardian, EmergencyContactResponse emergencyContact` (records anidados con los campos de V180; nulos si no cargados). `minor` = `birthDate != null && LegalAge.isMinor(...)`.

**Contrato confirm (nuevo `POST /prospects/{id}/confirm`):**
```json
{"dni":"50111222","documentType":"DNI","street":"Mitre","number":"10","city":"Rosario","birthDate":"2012-03-01","sex":"F","nationality":"Argentina",
 "guardian":{"fullName":"Luis Paz","relationship":"Padre","phone":"+5493410000","email":"luis@x.com"},
 "emergencyContact":{"name":"Marta Paz","phone":"+5493411111"}}
```
Errores nuevos: `400 BIRTH_DATE_REQUIRED`, `400 GUARDIAN_REQUIRED_FOR_MINOR` (regenerar catálogo).
**4. Tests.** `StudentOnboardingConfirmProspectTest.` `confirmAdultWithoutGuardianSucceeds`, `confirmMinorWithoutGuardianThrowsGuardianRequiredForMinor`, `confirmMinorWithoutEmergencyContactThrows...`, `confirmMinorWithFullDataStoresGuardianAndEmergencyContact`, `confirmWithoutBirthDateThrowsBirthDateRequired`, `confirmOnExactEighteenthBirthdayIsAdult`; `LegalAgeTest.isMinorBoundaryDay`; `ProspectServiceTest` y `ProspectControllerTest` existentes: **actualizar** los `new ConfirmProspectRequest(...)`/`new ConfirmedProspect(...)` (`grep -rn "ConfirmProspectRequest(\|ConfirmedProspect(" backend/src/test`).
**5. Verificar.** `./mvnw -f backend/pom.xml test -Dtest='StudentOnboardingConfirmProspectTest,LegalAgeTest,ProspectServiceTest,ProspectControllerTest,ModularityTest,ErrorCatalogTest'`.
**6. Toca.** `ConfirmProspectRequest`, `SaveProspectDraftRequest`, `ConfirmedProspect`, `ProspectDraft`, `StudentOnboarding`, `ProspectService`, `StudentRecordResponse`.
**7. Trampas.** `birthDate` `@NotNull` rompe todos los tests/fixtures que confirman (`docs/context/test-users.md` y seeds `LocalSeedRunner`/`DemoLearnerAccountsSeeder`: si crean alumnos vía `confirmProspect`, agregar fecha). V-28 (validar los 3 documentos en el servidor) es otro ítem, **no** hacerlo aquí. El front no debe enviar `guardian: {}` vacío: enviar `null`.

---

# P4b — Director en el alta, endpoint de personal con límite y auditoría, listado de prospectos (D-L3-08, D-L3-09, D-L3-04)

**1.** El Director puede operar todo `/prospects/**`; existe `POST /prospects/by-staff` autenticado, con límite por usuario y que guarda quién dio de alta; existe `GET /prospects` (lo que el front ya espera). Terminado = tests y matriz.
**2.** Depende de P1 y P4a. Sin migración.
**3. Pasos.**

1. `enrollment/controller/ProspectController.java`: cambiar a `hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')` en `addDocument` (`:45`), `listDocuments` (`:54`), `saveDraft` (`:60`), `confirm` (`:67`), `sendVerification` (`:73`).
2. Agregar en el mismo controller:
```java
@PostMapping("/by-staff")
@ResponseStatus(HttpStatus.CREATED)
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public ProspectResponse createProspectByStaff(@Valid @RequestBody CreateProspectRequest request) {
    return ProspectResponse.from(prospectService.createProspectByStaff(request));
}

@GetMapping
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public List<ProspectListItemResponse> list() {
    return prospectService.listProspects();
}
```
Inyectar `CurrentActorFinder` (`identity.api`) en `ProspectService` (constructor `:41-55`).
3. `ProspectService`: `public StudentOnboardingSummary createProspectByStaff(CreateProspectRequest r)` con `@Transactional`: `studentOnboarding.registerProspect(new NewProspect(r.nombre(), r.apellido(), r.email(), r.telefono(), r.institutionId(), currentActorFinder.currentPerson().getId()))` y **no** enviar verificación (igual que hoy para autenticados, `:62-66`). Mantener `createProspect` público: pasar `null` como `registeredByPersonId`; **eliminar** el `instanceof AnonymousAuthenticationToken` (ya no hay rama autenticada en la ruta pública) y enviar siempre verificación. `public List<ProspectListItemResponse> listProspects()`: usar un nuevo método `StudentFinder.listProspects(): List<StudentOnboardingSummary>` (`identity/api/StudentFinder.java`: `studentRepository.findAll(StudentSpecifications.withOnboardingStatus(PROSPECTO)... , Sort registeredAt desc)`; extender `StudentOnboardingSummary` con `LocalDateTime registeredAt, String phoneNumber` y su `of(...)`) y, por prospecto, `studentDocumentRepository.findByStudentId(id)` -> `missingDocuments` = `DocumentType` (enrollment) requeridos (los 3 de V-28: leer `enrollment/entity/DocumentType.java`) que no aparecen.
4. Crear `enrollment/dto/ProspectListItemResponse.java`: `record ProspectListItemResponse(Long id, Long personId, String nombre, String apellido, String email, String telefono, Boolean emailVerified, LocalDateTime registeredAt, List<DocumentType> missingDocuments) {}`.
5. Límite de pedidos de personal: en `config/RequestRateLimitFilter.java` agregar propiedades `@Value("${app.rate-limit.staff-prospects.capacity:30}") int staffProspectsCapacity` y `...refill-per-minute:30`; campo `private final KeyedRateLimiter staffProspectsLimiter` (clave = usuario, igual que `userWriteLimiter`) incluido en `allLimiters()` (`:100-104`); en `decide` (`:106-124`) antes de elegir `limiter` por método: `if (POST.equals(method) && path.equals("/prospects/by-staff")) { limiter = staffProspectsLimiter; }` (con `user != null`). Actualizar ambos constructores (`:48-72`) y `RequestRateLimitFilterTest` (constructor package-private con la lista de capacidades). Agregar las claves a `application.yml`/`application-*.yml` junto a `app.rate-limit.prospects` (`grep -rn "rate-limit" backend/src/main/resources`).
6. Matriz (`authorization-matrix.csv`): cambiar columna DIRECTOR a `ALLOW` en las filas de `/prospects/{id}/confirm` (321), `/prospects/{id}/documents` POST (323) y GET si existe, `/prospects/{id}/send-verification` (324), `PUT /prospects/{id}`; agregar
`POST,/prospects/by-staff,DENY,DENY,DENY,ALLOW,ALLOW,ALLOW,DENY,,` y `GET,/prospects,DENY,DENY,DENY,ALLOW,ALLOW,ALLOW,DENY,,`.
   `SecurityConfig.java:91` (`permitAll` solo `POST /prospects`) queda igual: `/prospects/by-staff` no coincide con el matcher exacto.

**Contratos.** `POST /prospects/by-staff` request = `CreateProspectRequest` actual `{"nombre","apellido","email","telefono","institutionId"}` -> `201 ProspectResponse`; `429` con `Retry-After` al exceder 30/min por usuario; `409 EMAIL_ALREADY_EXISTS`. `GET /prospects` -> `200 [ {"id":5,"personId":9,"nombre":"Ana","apellido":"Paz","email":"a@x.com","telefono":null,"emailVerified":false,"registeredAt":"2026-11-05T10:00:00","missingDocuments":["ANALITICO"]} ]`.
**4. Tests.** `ProspectServiceTest.` `createProspectByStaffStoresActorAndDoesNotSendVerification`, `createProspectPublicSendsVerificationAndLeavesActorNull`, `listProspectsReturnsMissingDocuments`; `ProspectControllerTest.` `directorCanConfirmProspect`, `byStaffEndpointRejectsAnonymousAndAlumno`, `listProspectsForbiddenForDocente`; `RequestRateLimitFilterTest.staffProspectsLimiterBlocksAfterCapacityPerUser`, `...doesNotShareBucketBetweenUsers`.
**5. Verificar.** `./mvnw -f backend/pom.xml test -Dtest='ProspectServiceTest,ProspectControllerTest,RequestRateLimitFilterTest,AuthorizationMatrixTest,ModularityTest'`.
**6. Toca.** `ProspectController`, `ProspectService`, `RequestRateLimitFilter`, `StudentFinder`, `StudentOnboardingSummary`, matriz, `application*.yml`, tests.
**7. Trampas.** `RequestRateLimitFilter` tiene constructor público con `@Value` y otro package-private para tests: ambos deben actualizarse. `enrollment` -> `identity.api` es dirección permitida (capas); no importar `identity.repository`. `GET /prospects` y `POST /prospects` comparten ruta: el `permitAll` es solo para POST (`SecurityConfig.java:91`). No loguear el email. El campo `institutionId` sigue tomándose de `/institutions[0]` en el front (ALT-06, fuera de alcance).

---

# P5 — Front de personas (PAD-07, PAD-03, LEG-03, ALT-06, ALT-03, D-L3-08)

**Prerrequisito de proceso.** `PadronAlumnos` (señales) y el paso "Datos" del alta cambian composición: mockup con `ux-advisor` aprobado antes de codificar (Épica 28 marca Mockup "No" para PAD-07/LEG-03/ALT-03 y "Sí (liviano)" solo en señales). Leer antes `docs/context/frontend.md` y `components.md`. Tablas sin `font-mono` en montos; textos en castellano.
**1.** Reactivar, editar, señales en el padrón, alta con menores, atajo de inscripción y botón para Director. Terminado = tests de Vitest + lint verdes.
**2.** Depende de P2, P3, P4a y P4b.
**3. Pasos (archivos en `frontend/src/features/identity/`).**

1. `hooks/useAccionesLegajo.js` (hoy 24 líneas): agregar
```js
export function useReactivateStudent(studentId) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: ({ reason }) => apiFetch(`/students/${studentId}/reactivate`, { method: 'POST', body: JSON.stringify({ reason }) }),
    onSuccess: () => { queryClient.invalidateQueries({ queryKey: ['alumno', studentId] }); queryClient.invalidateQueries({ queryKey: ['alumnos'] }); },
  });
}
export function useUpdateStudent(studentId) { /* PUT /students/${studentId}, mismo onSuccess */ }
```
2. Crear `components/ReactivarAlumnoModal.jsx` (props `{ open, onClose, nombre, onConfirmar(reason), isPending, error }`): copiar la estructura de `components/ReactivarPersonalModal.jsx`, agregar `Textarea` de motivo obligatorio (botón deshabilitado si vacío o >500) y texto "Vuelve como alumno activo, sin inscripciones previas ni deuda".
3. Crear `components/EditarAlumnoModal.jsx` (props `{ open, onClose, legajo, onGuardar(datos), isPending }`): formulario con react-hook-form como `EditarPersonalModal.jsx`; si cambian `email` o `dni`/`documentType`, mostrar `ChangeDiffTable` (existente) y checkbox "Confirmo el cambio" que setea `confirmSensitiveChange`; sin tildar, el botón queda deshabilitado.
   Decidido (5-nov): editar alumno es una página propia, no un modal (mockup del padrón aprobado). Este paso se implementa como página con ruta propia en lugar de `EditarAlumnoModal`; el resto (diff y checkbox de confirmación) no cambia.
4. `pages/tabs/DatosPersonalesTab.jsx`: nuevas props `puedeReactivar`, `puedeEditar`, `onReactivar`, `onEditar`; en el bloque Acciones (`:124-157`) agregar fila "Reactivar alumno" visible si `isWithdrawn && puedeReactivar`, ocultar "Dar de baja" si `isWithdrawn`, y reemplazar el texto de `:143` ("Esta acción no se puede deshacer") por "Se puede revertir reactivando al alumno"; botón "Editar datos" si `puedeEditar && !isWithdrawn`; mostrar `registeredAt`/`withdrawnAt` y, si viene `motivoBaja`, el motivo (solo llega al Director).
   Decidido (5-nov): B1, el motivo de baja lo ven Director y Administrativo (no solo el Director).
5. `pages/LegajoAlumno.jsx`: calcular `esAdminODirector = usuario.roles.some(r => ['ADMINISTRATIVO','DIRECTOR'].includes(r))` (resuelve de paso V-33: `LegajoAlumno.jsx:49` toma `roles[0]`), abrir los dos modales y pasar las props.
6. `pages/PadronAlumnos.jsx` (157 líneas): columnas/ícono "Email sin verificar" (`emailVerified === false`), fecha de alta ("hace N días" con `date-fns` si ya es dependencia: `grep date-fns frontend/package.json`), en tab Bajas: fecha de baja y `withdrawalReason` (traducido: ABANDONO -> "Abandono", CAMBIO_CARRERA -> "Cambio de carrera", OTRO -> "Otro"; solo aparece si la API lo envía). Avatar con `hasAvatar` (iniciales si no). **No** mostrar deuda al preceptor (D-L3-02); la deuda queda pendiente de facturación (módulo pausado).
   Decidido (5-nov): B4, "alumno en riesgo" queda diferido a LEG-01; no se construye en este paquete.
7. Tab Prospectos: reemplazar el filtro por `useProspectosList` corregido: `hooks/useProspectos.js:4-9` cambiar `queryKey: ['prospects']` y mantener `apiFetch('/prospects')`; mostrar columnas antigüedad (`registeredAt`) y "Falta: Analítico, ..." (`missingDocuments` traducidos), botón "Retomar alta" que navega a `/${rol}/alumnos/nuevo?prospecto=${id}` (la reanudación completa es ALT-01, otro paquete: aquí solo el enlace si ALT-01 ya existe; si no, omitir el botón).
8. `hooks/useProspectos.js`: `useCrearProspecto` (`:11-21`) debe llamar `POST /prospects/by-staff` en lugar de `/prospects`; `useConfirmarAlta` invalida también `['prospects']`.
9. `routes.jsx:24-25`: reemplazar las dos líneas de `alumnos/nuevo` por `{ roles: ['preceptor', 'administrativo', 'director'], path: 'alumnos/nuevo', element: <NuevoAlumno /> }` y borrar el `Navigate`. `PadronAlumnos.jsx:117`: mostrar "Nuevo alumno" también al Director (usar la lista de roles, no `roles[0]`, `:95`).
   Decidido (5-nov): "Nuevo alumno" visible para el Director (mockup del padrón aprobado en la segunda tanda).
10. `steps/DatosConfirmacionStep.jsx` + `pages/NuevoAlumno.jsx` (`CAMPOS_POR_PASO` y el submit `:135-165`): agregar `birthDate` (obligatorio), `sex` (select), `nationality`; con `useWatch` calcular edad y, si `< 18`, renderizar bloque "Tutor" (`guardian.fullName`, `guardian.relationship`, `guardian.phone`, `guardian.email`) y "Contacto de emergencia" (`emergencyContact.name`, `.phone`), todos obligatorios; enviar `guardian: null`/`emergencyContact: null` si es mayor. Mapear errores `BIRTH_DATE_REQUIRED` y `GUARDIAN_REQUIRED_FOR_MINOR` (por `code` de `ErrorCodeResponse`) a mensajes.
11. `steps/ResumenStep.jsx`: agregar botón "Inscribir a una carrera ahora" (D-L3-07, separado del alta): abre el selector que ya existe (`components/EnrollmentPicker.jsx` y `hooks/useMatriculaAlumno.js`; leer cómo lo usa `LegajoAlumno`/`AcademicoTab` con `grep -rn EnrollmentPicker src`) con el `studentId` recién creado; y "Ir al legajo" / "Dar de alta a otro alumno". Si el selector depende de LEG-05 aún no hecho, el botón navega a `/${rol}/alumnos/${studentId}` y deja el selector para ese ítem (anotarlo en el PR).

**4. Tests (Vitest + Testing Library, estilo de `DatosPersonalesTab.test.jsx`, `NuevoAlumno.test.jsx`).**
- `DatosPersonalesTab.test.jsx`: `showsReactivateButtonOnlyForWithdrawnStudentAndAuthorizedRole`, `hidesWithdrawButtonForWithdrawnStudent`.
- `ReactivarAlumnoModal.test.jsx`: `confirmButtonDisabledUntilReasonTyped`.
- `EditarAlumnoModal.test.jsx`: `emailChangeRequiresConfirmationCheckbox`, `phoneChangeDoesNotRequireConfirmation`.
- `PadronAlumnos.test.jsx` (crear si no existe): `showsUnverifiedEmailIndicator`, `showsWithdrawalReasonOnlyWhenProvided`, `showsNewStudentButtonForDirector`.
- `NuevoAlumno.test.jsx`: `showsGuardianFieldsWhenBirthDateIsUnderEighteen`, `requiresBirthDate`, `sendsStaffProspectEndpoint`, `showsEnrollNowShortcutOnSummary`.
- `routeTable.test.jsx` (`frontend/src/routes/`): `directorCanOpenNewStudentRoute`.
**5. Verificar.** `cd frontend && npx vitest run src/features/identity src/routes && npm run lint`.
**6. Toca.** Los archivos de `features/identity/**` listados y `routes.jsx`.
**7. Trampas.** `roles[0]` en `LegajoAlumno.jsx:49` y `PadronAlumnos.jsx:95`: usar `some`. Los enums van traducidos en castellano. `apiFetch` ya parsea `ErrorCodeResponse.code` (no depender del mensaje). No agregar comentarios. Componentes de shadcn nuevos: `npx shadcn add textarea` si faltara (no escribir a mano `ui/`).

---

# P6 — Oferta sin ciclo (D-L3-10) y avisos de ciclos (D-L3-11)

**1.** `GET /offering-gaps` devuelve, para el período siguiente al vigente y para el de inscripción próxima, las ofertas activas sin ciclo DRAFT/PENDING_APPROVAL/APPROVED. Enviar/aprobar/rechazar un ciclo emite eventos; el Director recibe notificación al enviar; el creador, al aprobar/rechazar (rechazo además con email). Terminado = endpoint, tres eventos, listeners, tests.
**2.** Sin dependencias. Sin migración.
**3. Pasos.**

*A. Alerta (academicstructure).*
1. Reglas (default, ver P-2): `vigente` = `Term` con `status=ACTIVE` y `startDate <= now <= endDate`. `siguiente` = el `ACTIVE` con menor `startDate > now` (si hay vigente: el primero con `startDate > vigente.endDate`). `inscripcionProxima` = el `ACTIVE` con menor `enrollmentStart` tal que `now < enrollmentEnd` y `startDate > now`. Se devuelve la unión sin duplicados con `reasons`.
2. `academicstructure/repository/TermRepository.java`: agregar `List<Term> findByStatusAndEndDateAfterOrderByStartDateAsc(StatusType status, LocalDateTime after);` (verificar nombres existentes con `grep -n "find" TermRepository.java` y reutilizar si ya hay algo equivalente).
3. `academicstructure/repository/AcademicOfferingCycleRepository.java`: `@Query("select c.program.id from AcademicOfferingCycle c where c.term.id = :termId and c.program is not null and c.status in :statuses") List<Long> findProgramIdsByTermAndStatusIn(Long termId, Collection<AcademicOfferingCycleStatus> statuses);` y el análogo `findCourseIdsByTermAndStatusIn`.
4. Crear `academicstructure/dto/OfferingGapsResponse.java`:
```java
public record OfferingGapsResponse(List<TermGaps> terms) {
  public record TermGaps(Long termId, Integer year, String description, List<String> reasons, List<MissingOffering> missing) {}
  public record MissingOffering(String kind, Long offeringId, String name) {}
}
```
(`kind` = `PROGRAM` | `COURSE`; `reasons` = `NEXT_AFTER_CURRENT`, `UPCOMING_ENROLLMENT`).
5. Crear especialista `academicstructure/service/OfferingGapFinder.java` (`@Service`, `@Transactional(readOnly = true)`) con `public OfferingGapsResponse findGaps(LocalDateTime now)`: arma la lista de períodos objetivo, y para cada uno resta de los programas/cursos con `status=ACTIVE` (`ProgramRepository`/`CourseRepository`: ver método existente que lista activos con `grep -n "ACTIVE\|findByStatus" ...`) los ids con ciclo en estados `DRAFT, PENDING_APPROVAL, APPROVED`.
6. Crear `usecase/cycle/ListOfferingGapsUseCase.java` (`OfferingGapsResponse listGaps();`) y `ListOfferingGapsService` (`@UseCase`, `Clock` inyectado -> `offeringGapFinder.findGaps(LocalDateTime.now(clock))`).
7. Controller: en `AcademicOfferingCycleController.java` agregar `@GetMapping("/offering-gaps") @PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')") public OfferingGapsResponse offeringGaps()`. Matriz: `GET,/offering-gaps,DENY,DENY,DENY,ALLOW,ALLOW,ALLOW,DENY,,`.

*B. Eventos y notificaciones.*
8. Crear en `academicstructure/events/` (mismo molde que `HolidaysMissingForNextYearEvent.java`, implementa `DeduplicableDomainEvent`, `eventId` determinista con `UUID.nameUUIDFromBytes`): `CycleSubmittedForApprovalEvent(UUID eventId, String correlationId, Instant occurredAt, Long cycleId, String offeringName, String termLabel)`, `CycleApprovedEvent(... , Long cycleId, String offeringName, String termLabel, Long createdByPersonId)`, `CycleRejectedEvent(... , Long cycleId, String offeringName, String termLabel, Long createdByPersonId, String reason)`; fábricas estáticas `of(...)`.
9. Publicar desde el especialista, no desde el caso de uso: en `academicstructure/service/AcademicOfferingCycleReviewer.java` inyectar `ApplicationEventPublisher` y publicar `CycleApprovedEvent`/`CycleRejectedEvent` al final de `approve`/`reject`; para el envío, ubicar el especialista que usa `SubmitCycleForApprovalService` (`grep -n "private final" academicstructure/usecase/cycle/SubmitCycleForApprovalService.java`) y publicar allí (si el caso de uso llama directo al repositorio, mover el cambio de estado + evento a un especialista nuevo `AcademicOfferingCycleSubmitter` con `@Transactional`).
10. Notification: crear `notification/CycleReviewNotificationListener.java` (`@Component`, `@ApplicationModuleListener`, `ProcessedEffectGuard.runEffectOnce(event, HANDLER, ...)`, igual que `HolidaysMissingNotificationListener.java`):
   - `CycleSubmittedForApprovalEvent` -> `BillingOperationNotification(NotificationType.CYCLE_SUBMITTED, "Hay un ciclo para aprobar: " + offeringName + " (" + termLabel + ")", List.of(NotificationTopic.DIRECTOR_APPROVALS), "AcademicOfferingCycle", cycleId)`.
   - Aprobado/Rechazado: seguir el molde de `SectionEvaluationConfigRejectedNotification.java` (record `DomainNotificationEvent` con `PersonRecipient(person)`): crear `CycleApprovedNotification` y `CycleRejectedNotification` (mensaje "Tu ciclo ... fue rechazado — motivo: ..."). Para obtener la `Person` desde `createdByPersonId` usar `PersonRecipientFinder` (`identity.api`; mirar cómo lo usa `SectionEvaluationConfigNotificationListener.java`).
11. `notification/entity/NotificationType.java`: agregar `CYCLE_SUBMITTED, CYCLE_APPROVED, CYCLE_REJECTED` (al final del enum; chequear `NotificationTypeColumnLengthTest`). `notification/UserPreferenceEventResolver.java:15-21` (switch exhaustivo): `case CYCLE_SUBMITTED, CYCLE_APPROVED -> Optional.empty()`; `case CYCLE_REJECTED -> Optional.of(NotificationEvent.CYCLE_REJECTED)`.
12. `identity/entity/NotificationEvent.java`: agregar `CYCLE_REJECTED(NotificationChannel.APP, NotificationChannel.EMAIL)` (canal obligatorio APP+EMAIL, mismo patrón que `ACCOUNT_CREATED`). Verificar con `grep -rn "NotificationEvent\." backend/src/main frontend/src` y con las migraciones de `notification_preference` si hay `check`/semilla por evento; si el front lista los eventos (`NotificationMatrix.jsx`), agregar la etiqueta "Ciclo rechazado". El email efectivo sale por el despachador existente de preferencias (no escribir envío directo): confirmar leyendo `UserPreferenceEventResolver` y el dispatcher que lo consume.

**Contrato `GET /offering-gaps`:**
```json
{"terms":[{"termId":7,"year":2027,"description":"Primer cuatrimestre","reasons":["NEXT_AFTER_CURRENT","UPCOMING_ENROLLMENT"],"missing":[{"kind":"PROGRAM","offeringId":3,"name":"Tecnicatura X"}]}]}
```
**4. Tests.**
- `OfferingGapFinderTest.` `reportsProgramWithoutCycleInNextTerm`, `ignoresOfferingWithDraftCycle`, `mergesNextAndUpcomingEnrollmentIntoOneTermWithBothReasons`, `returnsEmptyWhenNoFutureTerms`, `ignoresInactiveOfferings`.
- `AcademicOfferingCycleControllerTest.offeringGapsForbiddenForDocente`.
- `AcademicOfferingCycleReviewerTest.approvePublishesCycleApprovedEvent`, `rejectPublishesEventWithReason`; `SubmitCycleForApprovalServiceTest.submitPublishesCycleSubmittedEvent`.
- `CycleReviewNotificationListenerTest.submittedEventNotifiesDirectorTopic`, `approvedEventNotifiesCreatorOnly`, `rejectedEventNotifiesCreatorWithReason`; `CycleRejectedEmailTest.rejectedCycleIsDeliveredByEmailAndApp` (molde `InAppNotificationPreferencesTest`), `approvedCycleIsNotEmailed`.
- `NotificationTypeColumnLengthTest` (existente) en verde.
**5. Verificar.** `./mvnw -f backend/pom.xml test -Dtest='OfferingGapFinderTest,AcademicOfferingCycleControllerTest,AcademicOfferingCycleReviewerTest,SubmitCycleForApprovalServiceTest,CycleReviewNotificationListenerTest,NotificationTypeColumnLengthTest,InAppNotificationPreferencesTest,AuthorizationMatrixTest,ModularityTest,<ArchUnit>'`.
**6. Toca.** `AcademicOfferingCycleController`, `AcademicOfferingCycleReviewer`, repos de ciclo/período, `NotificationType`, `NotificationEvent`, `UserPreferenceEventResolver`, matriz.
**7. Trampas.** `academicstructure.events` ya tiene `@NamedInterface("events")` (`events/package-info.java`): no publicar entidades, solo ids y strings. Los casos de uso no declaran `@Transactional` (ADR 0002). `notification` -> `academicstructure.events` ya existe (listener de feriados): no agrega líneas al baseline. Si `UserPreferenceEventResolver` devuelve `Optional.empty()` pero algún test exige mapeo para todo tipo, mapear a `INSTITUTIONAL_NOTICE` solo si ese test lo fuerza (anotar en el PR).

---

# P7 — Ocupación y solicitudes para el preceptor (D-L3-12)

**1.** `GET /academic-offering-cycles/{id}/occupancy` devuelve inscriptos/cupo por comisión; el preceptor lo ve (el precio no). Terminado = endpoint en `enrollment` (porque cuenta inscripciones) + tests.
**2.** Sin dependencias. Sin migración.
**3. Pasos.**

1. `academicstructure/api/SectionFinder.java` (`:17`): agregar `public List<CycleSectionRef> listSectionsOfCycle(Long cycleId)` con `record CycleSectionRef(SectionKind kind, Long id, String name, Integer capacity)` en `academicstructure/api/CycleSectionRef.java`, usando `SubjectSectionRepository.findByAcademicOfferingCycleId` y `CourseSubjectSectionRepository.findByAcademicOfferingCycleId` (ya usados en `ApproveCycleService.java`). Lanzar `CycleNotFoundException` si el ciclo no existe (o verificar con el repositorio de ciclos).
2. `enrollment/repository/SubjectSectionEnrollmentRepository.java` y `CourseSubjectSectionEnrollmentRepository.java`: agregar `long countBySubjectSectionIdAndStatusIn(Long sectionId, Collection<EnrollmentStatus> statuses);` / `long countByCourseSubjectSectionIdAndStatusIn(...)`. Las constantes de estados activos están en `SectionEnrollmentFinder` (`ACTIVE_STATUSES`, `enrollment/api/SectionEnrollmentFinder.java:~30`); exponerlas con un especialista nuevo en vez de duplicar: crear `enrollment/service/SectionOccupancyCounter.java` (`@Service`, `@Transactional(readOnly = true)`) con `public long countActive(SectionKind kind, Long sectionId)` y `public long countWaitlisted(SectionKind kind, Long sectionId)` (solo cursos; si no existe estado `WAITLISTED` para comisiones de carrera devolver 0; confirmar con `grep -rn "WAITLISTED" backend/src/main`).
3. Crear `enrollment/dto/CycleOccupancyResponse.java`: `record CycleOccupancyResponse(Long cycleId, List<SectionOccupancy> sections) { public record SectionOccupancy(Long sectionId, String kind, String name, Integer capacity, long enrolled, long waitlisted) {} }`.
4. Crear `enrollment/usecase/occupancy/GetCycleOccupancyUseCase.java` (`CycleOccupancyResponse getOccupancy(Long cycleId);`) y `GetCycleOccupancyService` (`@UseCase`): `sectionFinder.listSectionsOfCycle(cycleId)` + `sectionOccupancyCounter`.
5. Crear `enrollment/controller/CycleOccupancyController.java`: `@GetMapping("/academic-offering-cycles/{id}/occupancy")` con `@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")`. Matriz: `GET,/academic-offering-cycles/{id}/occupancy,DENY,DENY,DENY,ALLOW,ALLOW,ALLOW,DENY,,`.
6. Solicitudes pendientes: **sin backend nuevo**; el front usa `GET /program-enrollment-applications` con `status=PENDING` y toma `totalElements` (verificar parámetro real con `grep -n "RequestParam" backend/src/main/java/com/red_escuela/backend/enrollment/controller/ProgramEnrollmentApplicationController.java`). Si el preceptor recibe `403`, agregar `PRECEPTOR` a ese `GET` y a la matriz.
7. Precio: revisar `ProgramResponse`/`CourseResponse`/`CycleSectionResponse` que consume la pantalla del preceptor (`grep -n "price\|precio\|Money" academicstructure/dto/*.java`); si el endpoint que lee el preceptor devuelve precio, la **UI no lo muestra** (D-L3-12: el precio no) y no se filtra en backend (fuera de alcance salvo que Gabriel pida ocultarlo en API: Pregunta P-5).

**Contrato.** `GET /academic-offering-cycles/12/occupancy` -> `{"cycleId":12,"sections":[{"sectionId":5,"kind":"PROGRAM","name":"Comisión A","capacity":30,"enrolled":28,"waitlisted":0}]}`; `404 CYCLE_NOT_FOUND`.
**4. Tests.** `GetCycleOccupancyServiceTest.` `countsOnlyActiveEnrollmentsPerSection`, `returnsZeroForEmptySection`, `includesCourseSectionsWithWaitlistCount`, `unknownCycleThrowsCycleNotFound`; `CycleOccupancyControllerTest.docenteIsForbiddenAndPreceptorAllowed`; `SectionFinderTest.listSectionsOfCycleReturnsProgramAndCourseSections`.
**5. Verificar.** `./mvnw -f backend/pom.xml test -Dtest='GetCycleOccupancyServiceTest,CycleOccupancyControllerTest,SectionFinderTest,AuthorizationMatrixTest,ModularityTest,<ArchUnit>'`.
**6. Toca.** `SectionFinder`, repositorios de enrollment de comisión, archivos nuevos en `enrollment`, matriz.
**7. Trampas.** `academicstructure` no puede importar `enrollment` (capas): por eso el endpoint vive en `enrollment`. `enrollment.controller` solo debe llamar casos de uso de su módulo (R4). `SectionKind` está en `academicstructure.domain`: confirmar que es público/`api`; si no, usar `String kind`.

---

# P8 — Cierre de período y de ciclo; borrado de período (D-L3-13)

**1.** El Director cierra un período (queda `closedAt`, se cierra la inscripción, se cierran los ciclos aprobados del período, se congelan altas y cambios de comisión; las notas siguen editables 30 días). Un período sin comisiones se puede borrar. Terminado = endpoints, guardas, tests.
**2.** Depende de P6 (orden de merge por conflictos en `AcademicOfferingCycle*`). Migración **V181**.
**3. Pasos.**

1. Crear `V181__term_and_cycle_closure.sql`:
```sql
alter table term add column closed_at timestamp, add column closed_by_person_id bigint references person(id);
alter table academic_offering_cycle add column closed_at timestamp, add column closed_by_person_id bigint references person(id);
```
Verificar nombres de tabla reales con `grep -n "@Table" academicstructure/entity/Term.java academicstructure/entity/AcademicOfferingCycle.java`. Si `AcademicOfferingCycleStatus` está respaldado por `check` en BD, ampliarlo con `CLOSED` (`grep -rn "academic_offering_cycle" backend/src/main/resources/db/migration | grep -i check`).
2. `Term.java`: `@Column(name="closed_at") LocalDateTime closedAt; @Column(name="closed_by_person_id") Long closedByPersonId;` y `public boolean isClosed() { return closedAt != null; }`. `AcademicOfferingCycleStatus`: agregar `CLOSED`. `AcademicOfferingCycle.java`: `closedAt`, `closedByPersonId` y `public void close(Person actor, LocalDateTime now)` que exige `APPROVED` (si no, `CycleNotApprovedException`: crear extendiendo `ConflictException`).
3. `TermResponse.java` (`academicstructure/dto/TermResponse.java`): agregar `boolean closed, LocalDateTime closedAt` y en `from` (`term.isClosed()`, `term.getClosedAt()`); ajustar los constructores en tests (`grep -rn "new TermResponse" backend/src`).
4. Crear en `academicstructure/api/`: `TermClosureChecker` (`@Component`) con `public void requireOpen(Long termId)` (lanza `TermClosedException`) y `public boolean isGradingWindowOpen(Long termId, LocalDateTime now)` = no cerrado o `now <= closedAt + 30 días` (constante `GRADING_WINDOW_DAYS = 30` en el mismo archivo). Excepción `academicstructure/exception/TermClosedException.java` (`extends ConflictException`, código `TERM_CLOSED`).
5. Casos de uso en `academicstructure/usecase/term/`: `CloseTermUseCase { void close(Long termId); }` + `CloseTermService` (`@UseCase`) que delega a un especialista `academicstructure/service/TermCloser.java` (`@Service`, `@Transactional`): valida `!term.isClosed()` (409 `TermAlreadyClosedException`), exige `status == ACTIVE`, `term.setClosedAt(now); setClosedByPersonId(actor); term.setEnrollmentOverride(TermEnrollmentOverride.CLOSED)` (el valor existente de `TermEnrollmentOverride`: leer el enum y usar el que significa "cerrada"), cierra los ciclos `APPROVED` del período con `cycle.close(actor, now)`. Y `DeleteTermUseCase { void delete(Long termId); }` + `DeleteTermService` -> especialista `TermDeleter`: si el período tiene comisiones (ciclos con secciones: `subjectSectionRepository`/`courseSectionRepository` por `academicOfferingCycle.term.id`, agregar `existsByAcademicOfferingCycleTermId`) lanza `TermHasSectionsException` (409); si no, `status = DELETED`. También `CloseCycleUseCase`/`CloseCycleService` (DIRECTOR) para cierre individual.
6. `TermController.java`: agregar
```java
@PostMapping("/{id}/close")
@PreAuthorize("hasRole('DIRECTOR')")
@ResponseStatus(HttpStatus.NO_CONTENT)
public void close(@PathVariable Long id) { closeTermUseCase.close(id); }

@DeleteMapping("/{id}")
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
@ResponseStatus(HttpStatus.NO_CONTENT)
public void delete(@PathVariable Long id) { deleteTermUseCase.delete(id); }
```
y en `AcademicOfferingCycleController`: `POST /academic-offering-cycles/{id}/close` (`hasRole('DIRECTOR')`, 204).
7. Congelamiento (altas y cambio de comisión):
   - `TermEnrollmentWindowFinder` (`academicstructure/api/`) es el lugar donde ya se consulta la ventana de inscripción: leerlo y hacer que devuelva "cerrada" cuando `term.isClosed()` (así las altas existentes fallan sin tocar el módulo enrollment). Verificar con `grep -rn "TermEnrollmentWindowFinder" backend/src/main | cut -c1-140` que todos los caminos de alta pasan por él; los que no (cambio de comisión, `SectionEnrollmentOutcomeRecorder`/mover alumno) llaman `termClosureChecker.requireOpen(termId)`.
   - Cambios de comisión en `academicstructure`: `CreateCycleSectionService`, `RequestSectionModificationService`, `ApproveSectionModificationService` -> `termClosureChecker.requireOpen(cycle.getTerm().getId())` (vía especialista, no desde el caso de uso: poner la llamada dentro de un especialista existente que ellos usan, p. ej. `SectionConflictChecker`, o crear `CycleMutationGuard` en `service/`).
   - Notas: en `evaluation`, localizar el caso de uso que guarda notas (`grep -rln "setGrade\|GradeItemScore" backend/src/main/java/com/red_escuela/backend/evaluation/usecase | head`) y en su especialista llamar `termClosureChecker.isGradingWindowOpen(termId, now)`; si es falso lanzar `GradingWindowClosedException` (409, en `evaluation.exception`). `evaluation` -> `academicstructure.api` es dirección permitida.
8. Matriz: `POST,/terms/{id}/close,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,` · `DELETE,/terms/{id},DENY,DENY,DENY,ALLOW,ALLOW,ALLOW,DENY,,` · `POST,/academic-offering-cycles/{id}/close,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,`. Catálogo: regenerar (`TERM_CLOSED`, `TERM_ALREADY_CLOSED`, `TERM_HAS_SECTIONS`, `CYCLE_NOT_APPROVED`, `GRADING_WINDOW_CLOSED`, todos 409).

**Contrato.** `POST /terms/7/close` -> `204`; `409 TERM_ALREADY_CLOSED` / `403` si no es Director. `DELETE /terms/7` -> `204` o `409 TERM_HAS_SECTIONS`. `TermResponse` ahora incluye `"closed":true,"closedAt":"2027-07-20T09:00:00"`.
**4. Tests.** `TermCloserTest.` `closeSetsClosedAtClosesEnrollmentAndApprovedCycles`, `closeTwiceThrowsTermAlreadyClosed`, `closeInactiveTermIsRejected`; `TermDeleterTest.` `deleteTermWithoutSectionsMarksDeleted`, `deleteTermWithSectionsThrowsTermHasSections`; `TermClosureCheckerTest.` `requireOpenThrowsWhenClosed`, `gradingWindowOpenUntilThirtyDaysAfterClosure`, `gradingWindowClosedOnDayThirtyOne`; `TermEnrollmentWindowFinderTest.closedTermReportsEnrollmentClosed`; `EnrollInClosedTermTest.enrollmentInClosedTermIsRejected`; `GradeEntryClosedTermTest.gradeSavedWithinThirtyDaysAfterCloseSucceeds` y `...afterThirtyDaysThrowsGradingWindowClosed`; `TermControllerTest.preceptorCannotCloseTerm`.
**5. Verificar.** `./mvnw -f backend/pom.xml test -Dtest='TermCloserTest,TermDeleterTest,TermClosureCheckerTest,TermEnrollmentWindowFinderTest,EnrollInClosedTermTest,GradeEntryClosedTermTest,TermControllerTest,AuthorizationMatrixTest,ErrorCatalogTest,ModularityTest,<ArchUnit>'`.
**6. Toca.** `Term`, `TermResponse`, `TermController`, `AcademicOfferingCycle*`, `TermEnrollmentWindowFinder`, specialists de comisión, un especialista de `evaluation`, V181, matriz, catálogo.
**7. Trampas.** `TermResponse` es record: cambio de firma rompe tests/seeds. `BillingTermScheduleChangeValidator` y facturación pausada: cerrar un período no debe disparar facturación (no tocar billing). El cierre cascada sobre ciclos usa `cycle.close` dentro de una sola transacción del especialista. No olvidar `Term` en `@NamedInterface("model")` (ya lo está): solo agregar campos.

---

# P9 — Front de períodos (D-L3-18, D-L3-10, D-L3-13)

**1.** Administrativo y Director ven "Períodos" en el menú; la pantalla muestra la alerta de oferta sin ciclo, el estado "Cerrado", el botón "Cerrar período" (solo Director) y "Eliminar" (período sin comisiones). Terminado = tests + lint.
**2.** Depende de P6 y P8 (para alerta/cierre); el ítem de menú puede ir primero y solo.
**3. Pasos (`frontend/src/`).**

1. `routes/roleConfig.js`: agregar `'periodos'` a `pages` de `administrativo` (`:23`) y `director` (`:27`). Las rutas ya existen para los tres roles (`features/academic-structure/routes.jsx`, rutas `periodos`, `periodos/nuevo`, `periodos/:termId/editar`).
2. Crear `features/academic-structure/hooks/useOfferingGaps.js` (`useQuery(['offering-gaps'], () => apiFetch('/offering-gaps'))`, `staleTime: 60_000`) y `useCloseTerm`, `useDeleteTerm` (mutaciones a `POST /terms/${id}/close` y `DELETE /terms/${id}`, invalidan `['terms']`: confirmar la key real en el hook de períodos con `grep -rn "queryKey" features/academic-structure/hooks | grep -i term`).
3. Crear `features/academic-structure/components/OfferingGapsAlert.jsx` (props `{ gaps }`): una tarjeta por período con "Faltan ciclos en {descripción} {año}: N ofertas" y enlace `/${rol}/oferta-academica/nuevo-ciclo?programId=..` (el enlace solo para preceptor/administrativo; el Director ve el conteo). Texto corto, ícono, detalle en tooltip (feedback de UI con poco texto).
4. `pages/PreceptorPeriodos.jsx` (150 líneas): mostrar `OfferingGapsAlert` arriba; badge "Cerrado" si `term.closed`; en la fila: "Cerrar período" (Director, con confirmación que lista el efecto: "Cierra inscripción y ciclos, congela altas y cambios de comisión; notas editables 30 días"), "Eliminar" (todos los roles con acceso, error `TERM_HAS_SECTIONS` mostrado como "Tiene comisiones: no se puede eliminar"); deshabilitar editar fechas cuando está cerrado.
5. `pages/PreceptorOfertaAcademica.jsx`: mostrar la misma alerta (solo preceptor).
6. Mapear errores por `code`: `TERM_CLOSED`, `TERM_ALREADY_CLOSED`, `TERM_HAS_SECTIONS`.

**4. Tests.** `roleConfig.test.js` (o `routeTable.test.jsx`): `administrativoAndDirectorSeePeriodosInMenu`; `PreceptorPeriodos.test.jsx`: `directorSeesCloseButtonAndOthersDoNot`, `showsClosedBadgeAndDisablesEdit`, `deleteShowsHasSectionsMessage`, `showsOfferingGapsAlert`; `OfferingGapsAlert.test.jsx`: `rendersOneCardPerTermWithCount`, `hidesCreateLinkForDirector`.
**5. Verificar.** `cd frontend && npx vitest run src/features/academic-structure src/routes && npm run lint`.
**6. Toca.** `roleConfig.js`, `PreceptorPeriodos.jsx`, `PreceptorOfertaAcademica.jsx`, hooks/components nuevos.
**7. Trampas.** `nuevo-ciclo` hoy no recibe `programId`/`courseId` (OFB-02): si ese ítem no está hecho, el enlace lleva a `nuevo-ciclo` sin preselección. Mockup ya definido por la Épica 28 para OFB-03 ("No").

---

# P10 — Detalle unificado de carrera y curso, con ocupación y solicitudes (D-L3-14, D-L3-12)

**Prerrequisito.** Mockup con `ux-advisor` aprobado (DCC-01/DCC-04 marcan "Sí/Sí liviano") antes de codificar. Orden de implementación: pantalla unificada sin datos nuevos, después ocupación.
**1.** Una sola pantalla `OfertaDetalle` con secciones según tipo; muestra todas las comisiones, todos los horarios y todos los docentes (corrige V-25), ocupación por comisión y solicitudes pendientes; sin precio. Las rutas viejas redirigen. Terminado = pantalla, redirects, tests, y borrar las dos pantallas viejas.
**2.** Depende de P7. Sin backend.
**3. Pasos (`frontend/src/features/academic-structure/`).**

1. Leer `pages/PreceptorDetalleCarrera.jsx` (215 líneas) y `PreceptorDetalleCurso.jsx` (180) y listar lo común (~80 %) antes de crear nada.
2. Crear `pages/PreceptorOfertaDetalle.jsx` (props por ruta: `tipo` = `carreras`|`cursos`, `id`). Secciones: `OfferingHeader` (nombre, estado, modalidad, nivel, créditos, ventana de inscripción; **sin precio**), `OfferingCyclesSection` (ciclos vigentes agrupados por período, con motivo de rechazo), `OfferingSectionsTable` (todas las comisiones; por comisión: todas las franjas, todos los docentes con su rol, cupo y `OccupancyBar`), `OfferingRequestsCard` (solicitudes de inscripción pendientes con enlace a la bandeja filtrada), y solo si `tipo === 'carreras'`: `CurriculumSection` (plan de estudio en lectura, `GET /programs/{id}/subjects`).
3. Crear componentes en `components/`: `OccupancyBar.jsx` (`{ enrolled, capacity }`: barra, color por umbral: >=100 % "Llena", <=20 % "Casi vacía"; accesible con texto `28 / 30`), `OfferingSectionsTable.jsx`, `OfferingRequestsCard.jsx`, `OfferingHeader.jsx`.
4. Crear hook `hooks/useCycleOccupancy.js` (`useQuery(['cycle-occupancy', cycleId], () => apiFetch(`/academic-offering-cycles/${cycleId}/occupancy`))`) y `hooks/usePendingApplications.js` (`GET /program-enrollment-applications?status=PENDING`, tomar `totalElements`; confirmar parámetros leyendo `ProgramEnrollmentApplicationController`).
5. `routes.jsx` (academic-structure): reemplazar las dos rutas de preceptor (`oferta-academica/carreras/:programaId`, `oferta-academica/cursos/:cursoId`) por `{ roles: ['preceptor'], path: 'oferta-academica/:tipo/:id', element: <PreceptorOfertaDetalle /> }` y conservar las URLs viejas como `<Navigate>` a la nueva (para enlaces ya enviados). Actualizar los `navigate(...)` de `PreceptorOfertaAcademica.jsx` y de la bandeja (`grep -rn "oferta-academica/carreras\|oferta-academica/cursos" src`).
6. Borrar `PreceptorDetalleCarrera.jsx`, `PreceptorDetalleCurso.jsx` y sus tests cuando los casos estén portados; no dejar código muerto.

**4. Tests.** `PreceptorOfertaDetalle.test.jsx`: `showsAllSectionsSlotsAndInstructorsNotJustFirst`, `showsCurriculumOnlyForPrograms`, `neverShowsPrice`, `showsPendingApplicationsCount`; `OccupancyBar.test.jsx`: `marksFullAtCapacity`, `marksAlmostEmptyAtTwentyPercent`, `handlesNullCapacity`; `featureRoutes.test.jsx`: `legacyDetailUrlsRedirectToUnifiedRoute`.
**5. Verificar.** `cd frontend && npx vitest run src/features/academic-structure src/routes && npm run lint`.
**6. Toca.** `routes.jsx` (academic-structure), páginas de detalle (se borran), `PreceptorOfertaAcademica.jsx`, nuevos componentes/hooks.
**7. Trampas.** `slots[0]`/`secciones?.[0]`/solo docente LEAD en las pantallas viejas (`PreceptorDetalleCurso.jsx:40,71-98,138`, `PreceptorDetalleCarrera.jsx:42,60-64`) son el bug que no hay que portar. Rutas con parámetros de nombre distinto (`programaId`/`cursoId` -> `id`): revisar los `useParams`. Usar tokens de la dirección B (Épica 26) y no `font-mono` en montos.

---

# Preguntas abiertas (con recomendación; los pasos usan el default)

| # | Pregunta | Recomendación (default usado) |
|---|---|---|
| P-1 | D-L3-02: "el director ve el motivo de baja". ¿El Administrativo (que da la baja) también lo ve en lista y legajo? | Default: **solo Director** (literal). Si Gabriel quiere ambos, cambiar el booleano `director` por `director || administrativo` en P1 paso 11. **Decidido (5-nov): B1, lo ven Director y Administrativo (`director || administrativo`).** |
| P-2 | D-L3-10: definición de "inscripción próxima" y del "vigente". | Default: vigente = ACTIVE con `startDate <= hoy <= endDate`; próxima = ACTIVE con `enrollmentStart` más cercano cuya inscripción aún no cerró y cuya cursada no empezó. Confirmar con un ejemplo real de calendario. |
| P-3 | D-L3-13: ¿se puede cerrar un período antes de su `endDate`? ¿Quién borra un período? | Default: el Director puede cerrar en cualquier momento (con confirmación que lista efectos); borrar lo pueden hacer los 3 roles que editan períodos. Alternativa: exigir `now >= endDate` y borrado solo Director. |
| P-4 | D-L3-03 con cuentas Google (D-L1-03 sin decidir): ¿puede staff cambiar el email de un alumno con `authProvider=GOOGLE`? | Default: **no** (400) hasta decidir D-L1-03. |
| P-5 | D-L3-12: "el precio no" para el preceptor, ¿alcanza con no mostrarlo en la UI o hay que filtrarlo en la API? | Default: solo UI (los DTO son compartidos con Administrativo/Director). Filtrar en API implica DTOs por rol (otro paquete). |
| P-6 | D-L3-02 "alumno en riesgo" (asistencia cerca del máximo): requiere calcular por alumno con `AttendanceRiskReader` (N consultas) y vive por encima de identity. | Diferir a LEG-01 con su propio endpoint agregador en `academicrecord`; este spec solo entrega señales de fila (email, alta, baja, motivo). **Decidido (5-nov): B4, alumno en riesgo diferido a LEG-01.** |
| P-7 | Adulto = 18 años (Argentina). ¿Instituto con otra mayoría de edad? | Default: constante `LegalAge.ADULT_YEARS = 18`. |
| P-8 | Numeración V180/V181 compartida con otros specs 28-x que corren en paralelo. | Reservar V180-V181 para este documento y avisar al orquestador; renumerar si hay choque al hacer rebase. |
| P-9 | Evento `NotificationEvent.CYCLE_REJECTED` nuevo implica que aparece en la matriz de preferencias del usuario como obligatorio APP+EMAIL (no desactivable). | Default: obligatorio (D-L3-11 pide email al rechazar). |
