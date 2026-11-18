---
proyecto: agustina-bermejo-app
tipo: spec de implementación
epica: "[[Épica 28 - Mejoras de flujos (implementación de hallazgos)]]"
estado: borrador para aprobación (5-nov-2026); verificada contra origin/develop @ 7711e138
---

# 28-C Calendario, modalidad, configuración y notificaciones

Alcance: D-L3-17 (calendario de horarios de todas las comisiones), Q1/Q3/Q5/Q7/Q9 (modalidad), CFG, NOT. Extiende y **corrige** [[Plan de implementación - Modalidad de cursada]] (Fases 1, 2a, 2b) con el código real de `origin/develop`.

## 0. Hechos verificados (no reabrir)

| Hecho | Evidencia |
|---|---|
| Último Flyway en develop: `V179__section_shift_and_code.sql`. **No existe V175** (salto V174→V176). Siguiente = **V180**. master termina en V110. Ninguna rama remota usa V175/V18x | `git ls-tree origin/develop .../db/migration` |
| Turno, código y descripción de comisión y rangos de turno (5a) ya mergeados (#524): `ShiftRangeController` `GET/PUT /shift-ranges` (PUT solo DIRECTOR), `SectionShiftSlotGuard`, `SLOT_OUTSIDE_SHIFT`, `INVALID_SHIFT_RANGES`. **Sin pantalla de front** para rangos | `ShiftRangeController.java:27-36`, `authorization-matrix.csv:427-428` |
| `section_schedule_slot.classroom_id` es `NOT NULL` (V62) y la entidad lo exige | `V62__classroom_and_structured_schedule.sql:14`, `SectionScheduleSlot.java:28-30` |
| `Program.teachingMode` y `Course.teachingMode` son nullable; no hay snapshot en el ciclo; `AcademicOfferingCycle` no tiene `teachingMode` | `Program.java:63-65`, `Course.java:81-83`, `AcademicOfferingCycle.java:16-53` |
| Choque de docente ya implementado y BLOQUEANTE (#533): `InstructorScheduleConflictException` (`INSTRUCTOR_SCHEDULE_CONFLICT`), `SectionConflictChecker.checkInstructorAvailability`, `SectionScheduleSlotRepository.findInstructorOccupyingSlots` (no filtra por aula: sirve para franjas online) | `SectionConflictChecker.java:38-81`, `SectionScheduleSlotRepository.java:52-96` |
| Ocupación de aula por semana ya existe (#525/#526): `GET /classrooms/{id}/occupancy`; **no trae docentes ni comisiones sin aula** | `ClassroomController.java:84-93`, `ClassroomSlotOccupancyResponse.java` |
| Pedido de modificación existe **solo para comisiones de carrera**: `POST /subject-sections/{id}/modification-request[/approve|/reject]`; `SectionModificationProposal.subjectSection` es `optional=false`; el front **no lo usa** | `AcademicOfferingCycleController.java:132-150`, `SectionModificationProposal.java:33-35`, `git grep modification-request frontend` = 0 |
| #530 (mergeado): el front oculta 4 eventos sin emisor: `ACCOUNT_CREATED, GRADE_POSTED, INVOICE_GENERATED, EXAM_BOARD_REGISTERED` (la decisión NOT dice "tres"; en el código son **cuatro**). El backend los **sigue listando** en `GET/PUT /me/notification-preferences` | `NotificationMatrix.jsx:31`, `GetNotificationPreferencesService.java:40`, `UserPreferenceEventResolver.java:15-18` |
| Front: constantes de módulos fijas (`MODULE_MINUTES=40`, recreo 15 min cada 3 módulos, mínimo 3 módulos) y turnos con id `NIGHT` (el backend usa `EVENING`) | `classroomModules.js:1-11` |
| Ramas en curso con cambios sin commitear sobre `ApproveCycleService` y `CreateAcademicOfferingCycleService` (rama local `refactor/cycle-identity-api`) | `git status` del repo principal |

## 1. Decisiones aplicadas y correcciones al plan de Modalidad

| Decisión | Aplicación en esta spec |
|---|---|
| D-L3-17 | Calendario de **todas** las comisiones (carrera y curso), con o sin aula, por período (P5/P6). Choque de docente bloqueante: ya está (#533); P2/P4 lo extienden a franjas online y a cursos |
| Q1/Q3 | **Se elimina `meetingUrl` del alcance.** Fase 1 y 2 del plan lo incluían (`meeting_url`, `MEETING_URL_NOT_ALLOWED_FOR_MODE`, `MEETING_URL_INVALID`): **no se implementan**. Acceso a Moodle/plataforma: **A DEFINIR, no diseñado** (ver sección 9) |
| Q5 | P3: re-snapshot de la modalidad del ciclo al volver a editarlo en BORRADOR/RECHAZADO (el plan decía `updatable=false`; **se invierte**: la columna es actualizable solo por `refreshTeachingMode()`) |
| Q7 | P4: pedido de modificación para comisiones de curso, igual que carreras (PRECEPTOR/ADMINISTRATIVO piden, DIRECTOR aprueba/rechaza) |
| Q9 | Híbrida = presencial para facturación e inscripción. Hoy `findIdsOfOnlineOnlyEnrollments` solo filtra `= ONLINE`: **no se cambia código**; se agrega test de regresión (P2, paso 2.12) |
| D-MOD-13 | Híbrida: cupo > capacidad del aula **solo advierte**; presencial **bloquea** |
| CFG | P8: el DIRECTOR configura turnos (ya existe BE), grilla de módulos (Decidido (5-nov): C3, sin recreos), con valores por defecto sembrados |
| NOT | P9: ocultar hasta que exista el emisor; falta cerrar el lado backend (#530 solo tocó el front) |

## 2. Paquetes, dependencias y paralelismo

| Pkg | Contenido | Tipo | Est. | Depende de | Migración | Archivos clave (conflictos) |
|---|---|---|---|---|---|---|
| **P1** | Modelo: `delivery`, aula nullable, snapshot de modalidad, `teachingMode` obligatorio | BE | ~80k | rama `refactor/cycle-identity-api` mergeada (toca los mismos servicios) | **V180** | `SectionScheduleSlot`, `ProposedSlot`, `AcademicOfferingCycle`, `CycleSectionResponse`, `SectionScheduleSlotRepository`, DTOs de carrera/curso |
| **P2** | Política por modalidad (Strategy), crear/aprobar/pedir/PUT | BE | ~90k | P1 | no | `CreateCycleSectionService`, `ApproveCycleService`, `SectionModificationRequester/Approver`, `SubjectSectionService`, `CourseSectionService` |
| **P3** | Q5: re-snapshot en borrador + endpoint | BE | ~45k | P2 | no | `AcademicOfferingCycle`, `AcademicOfferingCycleController`, `SubmitCycleForApprovalService` |
| **P4** | Q7: pedido de modificación de cursos | BE | ~85k | P2 | **V181** | `SectionModificationProposal`, `CourseSectionController`, `SectionConflictChecker` |
| **P5** | Lectura del calendario de horarios | BE | ~60k | P1 | no | clases nuevas + `SectionScheduleSlotRepository` |
| **P6** | Front: calendario de horarios + consumo de modalidad en Nuevo ciclo | FE | ~90k | P1, P2, P5; **mockup aprobado** | no | `routes.jsx`, `PreceptorNuevoCiclo.jsx`, `useCiclos.js` |
| **P7** | Front: Q5 y Q7 | FE | ~60k | P3, P4, P6 | no | `PreceptorDetalleCarrera/Curso`, `useCiclos.js` |
| **P8** | CFG: grilla (BE; Decidido (5-nov): C3, sin recreos) + pantalla del Director (turnos, grilla) | BE+FE | ~95k | ninguna (BE); FE tras mockup | **V182** | clases nuevas, `classroomModules.js` |
| **P9** | NOT: cerrar backend y blindar con test | BE+FE | ~35k | ninguna | no | `GetNotificationPreferencesService`, `UpdateNotificationPreferencesService`, `NotificationEvent` |

Paralelo: **P9 y P8-BE** corren desde ya, solos. **P1** primero en el eje modalidad. Luego **P5 || P2** (no comparten archivos salvo el repositorio de franjas: P1 ya dejó las queries listas). **P3 y P4** después de P2 y en serie entre sí (ambos tocan `AcademicOfferingCycleController`/entidades de comisión; si se quiere paralelo, P4 usa solo `CourseSectionController`). P6 espera P5 + mockup. P7 al final. Orden de merges: P9, P8-BE, P1, P2, P5, P3, P4, P6, P8-FE, P7.

Mockups obligatorios (regla del repo, `ux-advisor` + aprobación de Gabriel, como Artifact `vidrio-liquido-mockup`) antes de P6 (calendario) y P8-FE (configuración). P7 y P9-FE reutilizan componentes (sin mockup).

Convenciones de todos los paquetes: identificadores y tests en inglés, **cero comentarios**, rama propia desde `develop`, PR con `--base develop`, no tocar `backend/src/test/resources/archunit-frozen/` (ADR 0002). Comandos de verificación comunes (desde `backend/`):

```
./mvnw -q test -Dtest='<Clases>' 
./mvnw -q test -Dtest='ArchitectureTest,QualityRulesTest,ModularityTest' -Darchunit.freeze.store.default.allowStoreUpdate=false
./mvnw -q test -Dtest=ErrorCatalogTest -Derror-catalog.write=true      # solo si se agregaron excepciones; commitear docs/api/error-catalog.md
git diff --stat contracts/openapi.json docs/api/error-catalog.md
```
Front (desde `frontend/`): `npx vitest run <ruta> --maxWorkers=2` y `npm run lint`.

---

## P1 — Modelo de modalidad (BE)

**1. Objetivo / terminado.** La franja puede ser ONLINE (sin aula), `teachingMode` es obligatorio en carrera/curso y el ciclo guarda un snapshot. Terminado = migración aplicada sobre la base demo, ninguna consulta revienta con `classroom` nulo, y todo el comportamiento presencial actual queda idéntico (suite en verde).

**2. Prerrequisitos.** Rama `refactor/cycle-identity-api` mergeada (modifica `ApproveCycleService`, `CreateAcademicOfferingCycleService`). Migración: **V180** (reconfirmar con `git ls-tree origin/develop` y `origin/master` antes de numerar).

**3. Checklist**

1.1 Crear `backend/src/main/java/com/red_escuela/backend/academicstructure/entity/SlotDelivery.java`
```java
package com.red_escuela.backend.academicstructure.entity;

public enum SlotDelivery {
    IN_PERSON,
    ONLINE
}
```
1.2 Crear `backend/src/main/resources/db/migration/V180__slot_delivery_and_cycle_teaching_mode.sql`
```sql
update program set teaching_mode = 'IN_PERSON' where teaching_mode is null;
update course  set teaching_mode = 'IN_PERSON' where teaching_mode is null;
alter table program alter column teaching_mode set not null;
alter table course  alter column teaching_mode set not null;

alter table section_schedule_slot add column delivery varchar(10) not null default 'IN_PERSON';
alter table section_schedule_slot alter column classroom_id drop not null;
alter table section_schedule_slot add constraint ck_schedule_slot_delivery check (delivery in ('IN_PERSON', 'ONLINE'));
alter table section_schedule_slot add constraint ck_schedule_slot_delivery_classroom check (
    (delivery = 'IN_PERSON' and classroom_id is not null) or
    (delivery = 'ONLINE' and classroom_id is null));

alter table section_modification_proposal_slot add column delivery varchar(10) not null default 'IN_PERSON';
alter table section_modification_proposal_slot alter column classroom_id drop not null;
alter table section_modification_proposal_slot add constraint ck_proposal_slot_delivery check (delivery in ('IN_PERSON', 'ONLINE'));
alter table section_modification_proposal_slot add constraint ck_proposal_slot_delivery_classroom check (
    (delivery = 'IN_PERSON' and classroom_id is not null) or
    (delivery = 'ONLINE' and classroom_id is null));

alter table academic_offering_cycle add column teaching_mode varchar(20);
update academic_offering_cycle c set teaching_mode = coalesce(
    (select p.teaching_mode from program p where p.id = c.program_id),
    (select co.teaching_mode from course co where co.id = c.course_id));
alter table academic_offering_cycle alter column teaching_mode set not null;
alter table academic_offering_cycle add constraint ck_cycle_teaching_mode check (teaching_mode in ('IN_PERSON', 'ONLINE', 'HYBRID'));
```
(El backfill a `IN_PERSON` conserva el comportamiento: hoy toda franja exige aula; ver Fase 1 §7 para la justificación.)

1.3 Modificar `entity/SectionScheduleSlot.java:28-30` y agregar campo:
```java
@ManyToOne(fetch = FetchType.LAZY)
@JoinColumn(name = "classroom_id")
private Classroom classroom;

@Enumerated(EnumType.STRING)
@Column(name = "delivery", nullable = false)
private SlotDelivery delivery = SlotDelivery.IN_PERSON;
```
1.4 Modificar `entity/ProposedSlot.java` (`@AllArgsConstructor` cambia el orden; actualizar la única llamada, `SectionModificationRequester.java:76`):
```java
@ManyToOne(fetch = FetchType.LAZY)
@JoinColumn(name = "classroom_id")
private Classroom classroom;

@Enumerated(EnumType.STRING)
@Column(name = "delivery", nullable = false)
private SlotDelivery delivery;
```
Orden final de campos: `classroom, delivery, dayOfWeek, startTime, endTime`.

1.5 Modificar `entity/AcademicOfferingCycle.java` (agregar campo y método; actualizable, ver Q5):
```java
@Enumerated(EnumType.STRING)
@Column(name = "teaching_mode", nullable = false)
private TeachingMode teachingMode;

public void refreshTeachingMode() {
    ensureEditable();
    this.teachingMode = program != null ? program.getTeachingMode() : course.getTeachingMode();
}
```
1.6 Modificar `usecase/cycle/CreateAcademicOfferingCycleService.java:65` y `:75`: tras `cycle.setProgram(program)` / `cycle.setCourse(course)` llamar `cycle.setTeachingMode(program.getTeachingMode())` / `cycle.setTeachingMode(course.getTeachingMode())`.

1.7 Modificar `dto/ScheduleSlotRequest.java` (clientes viejos siguen funcionando: constructor de 4 args y `delivery` opcional):
```java
public record ScheduleSlotRequest(
        @Schema(nullable = true, requiredMode = Schema.RequiredMode.NOT_REQUIRED) Long classroomId,
        @NotNull DayOfWeek dayOfWeek,
        @NotNull LocalTime startTime,
        @NotNull LocalTime endTime,
        @Schema(nullable = true, requiredMode = Schema.RequiredMode.NOT_REQUIRED) SlotDelivery delivery
) {
    public ScheduleSlotRequest(Long classroomId, DayOfWeek dayOfWeek, LocalTime startTime, LocalTime endTime) {
        this(classroomId, dayOfWeek, startTime, endTime, null);
    }
}
```
(`@NotNull` sobre `classroomId` se **quita**; la exigencia pasa a la política de P2. Los 13 `new ScheduleSlotRequest(` de tests siguen compilando.)

1.8 Modificar `dto/CreateProgramRequest.java` y `dto/CreateCourseRequest.java`: `@NotNull TeachingMode teachingMode` (el OpenAPI ya lo declara requerido: `contracts/openapi.json` ~l.2591/3056). Crear `exception/TeachingModeRequiredException.java`:
```java
public class TeachingModeRequiredException extends BadRequestException {
    public TeachingModeRequiredException() {
        super("La modalidad es obligatoria");
    }
}
```
En `UpdateProgramRequest`/`UpdateCourseRequest` y sus servicios (`ProgramService`, `CourseService`): si el campo viene presente con valor null (`Optional.empty` explícito) → `throw new TeachingModeRequiredException()`; ausente → sin cambio. **Leer ambos Update antes**: usan `Optional`, ver `feedback_builders_en_entidades`.

1.9 Modificar `dto/CycleSectionResponse.java:30` y los 3 mapeos (`:45-46`, `:75-76`, `:103-104`):
```java
public record SlotInfo(String dayOfWeek, String startTime, String endTime,
        @Nullable Long classroomId, @Nullable String classroomName, String delivery) {}
```
con `sl.getClassroom() == null ? null : sl.getClassroom().getId()` (idem name) y `sl.getDelivery().name()`. Agregar al record `String teachingMode` (nuevo componente al final, desde `cycle.getTeachingMode()`); `AcademicOfferingCycleResponse` agrega `TeachingMode teachingMode`.

1.10 Modificar los otros lectores de `getClassroom()`:
- `api/SectionScheduleFinder.java:22` y `dto/StaffAssignmentSlotResponse.java:12`: `classroomName` nulo-seguro; `api/SectionSlotView` (leer) agrega `String delivery`.
- `service/ClassroomAvailabilityReader.java:68`: ya recibe solo slots con aula por el `join fetch` inner de `findOccupantSlotsInWindow`; no tocar, cubrir con test.
- `service/SectionConflictChecker.java:90,99,107`: filtrar `slot.getClassroom() != null` antes de comparar.
- `SectionScheduleSlotRepository`: en `findOccupyingSlots` agregar `and s.classroom is not null`; en `findWithClassroomBySubjectSectionIdIn` / `...CourseSectionIdIn` cambiar `join fetch s.classroom` por `left join fetch s.classroom`. `findInstructorOccupyingSlots` **no se toca** (las franjas online bloquean al docente).
- `usecase/cycle/ApproveCycleService.java:56,65` y `service/SectionModificationApprover.java:66-84`: ramificar por `delivery` (ver P2; en P1 solo `if (slot.getClassroom() != null)` para no romper).
- `usecase/cycle/CreateCycleSectionService.java:75-80`: `lockRequestedClassrooms` con `.map(ScheduleSlotRequest::classroomId).filter(Objects::nonNull)`.
- `saveSubjectSlots/saveCourseSlots:127-155`: copiar `delivery`; si `delivery==ONLINE` no llamar `availableClassroom` (en P1 provisorio; P2 lo reemplaza por la política).

1.11 Actualizar fixtures que construyen carreras/cursos sin modalidad: `CycleTestFixtures.java`, los `new CreateProgramRequest(`/`new CreateCourseRequest(` de `backend/src/test` (buscar con `grep -rn "new Create\(Program\|Course\)Request(" backend/src/test`), features Karate y colecciones Bruno que hagan POST a `/programs` y `/courses` (agregar `"teachingMode": "IN_PERSON"`), y el seed demo.

**4. Tests**
- `TeachingModeMigrationTest` (`@Tag("migration")`, patrón `SectionShiftAndCodeMigrationTest`: `MigrationTestDatabase.migratedTo("179")`): arrange carrera, curso y ciclo con `teaching_mode` null y una franja; act `Flyway...migrate()`; assert backfill `IN_PERSON`, `delivery='IN_PERSON'`, ciclo con modalidad de su carrera. Casos: `onlineSlotWithClassroomIsRejectedByCheck`, `inPersonSlotWithoutClassroomIsRejectedByCheck`, `programTeachingModeBecomesNotNull`.
- `CreateProgramServiceTest.rejectsMissingTeachingMode`, `UpdateProgramServiceTest.rejectsExplicitNullTeachingMode`, `UpdateProgramServiceTest.keepsTeachingModeWhenFieldAbsent` (+ equivalentes de curso). Falla hoy: crear sin modalidad devuelve 201.
- `CreateAcademicOfferingCycleServiceTest.snapshotsProgramTeachingModeOnCreation` y `cycleKeepsSnapshotWhenProgramModeChangesLater`.
- `SectionConflictCheckerTest.ignoresSlotsWithoutClassroomWhenCheckingClassroomAvailability`.
- `SectionScheduleSlotRepositoryIT.findOccupyingSlotsSkipsOnlineSlots` y `findInstructorOccupyingSlotsIncludesOnlineSlots`.
- `CycleSectionResponseTest.mapsOnlineSlotWithNullClassroom`.

**5. Verificación.** Comandos comunes + `./mvnw -q test -Dtest='*Migration*,CreateProgram*,UpdateProgram*,SectionConflictCheckerTest,CycleSectionResponseTest'`; `./mvnw -q test -Dtest='*IT' -Dgroups=...` según `docs/context/testing.md`; levantar con perfil `local` y confirmar que Flyway migra la base demo; `git diff contracts/openapi.json` (esperado: solo campos aditivos y `classroomId` de franja opcional en request; si la verificación de contrato marca nulabilidad de respuesta, **no** usar `contract-break-approved` (D-MOD-14): pedirlo a Gabriel por PR).

**6. Archivos que toca.** Listados en 1.1-1.11 (más tests/fixtures).

**7. Trampas.** (a) `ProposedSlot` es `@AllArgsConstructor`: cambiar el orden de campos rompe `SectionModificationRequester.java:76` en silencio si coinciden los tipos; (b) `SectionScheduleSlot` fetch `join fetch s.classroom` inner en 4 queries: las de lista de comisiones deben ser `left`; (c) hay modificaciones sin commitear en el repo principal sobre `ApproveCycleService`/`CreateAcademicOfferingCycleService`: rebasar antes de empezar; (d) el seed `demo/seed-data` crea carreras sin modalidad (rama aparte, no se mergea); (e) `ErrorCatalogTest` falla si no se regenera `error-catalog.md`.

---

## P2 — Política de horario por modalidad (BE)

**1. Objetivo / terminado.** Todo camino de alta/edición de franjas (crear comisión de ciclo, aprobar ciclo, pedir y aprobar modificación, PUT de cupo) pasa por una única `SectionSchedulePolicy`. Terminado = criterios 1-10 y 12 de Fase 2 en verde, sin `meetingUrl`.

**2. Prerrequisitos.** P1 mergeado. Sin migración.

**3. Checklist**

2.1 Crear en `academicstructure/service/`:
```java
public record SlotDraft(SlotDelivery delivery, Long classroomId, DayOfWeek dayOfWeek, LocalTime startTime, LocalTime endTime) {
    public boolean inPerson() { return delivery == SlotDelivery.IN_PERSON; }
}
```
```java
public record SectionScheduleDraft(TeachingMode mode, Integer capacity, List<SlotDraft> slots) {
    public static SectionScheduleDraft of(TeachingMode mode, Integer capacity, List<ScheduleSlotRequest> requests) {
        List<SlotDraft> slots = requests == null ? List.of() : requests.stream().map(r -> new SlotDraft(
                resolveDelivery(mode, r), r.classroomId(), r.dayOfWeek(), r.startTime(), r.endTime())).toList();
        return new SectionScheduleDraft(mode, capacity, slots);
    }
    private static SlotDelivery resolveDelivery(TeachingMode mode, ScheduleSlotRequest r) {
        if (r.delivery() != null) return r.delivery();
        return switch (mode) {
            case IN_PERSON -> SlotDelivery.IN_PERSON;
            case ONLINE -> SlotDelivery.ONLINE;
            case HYBRID -> r.classroomId() != null ? SlotDelivery.IN_PERSON : SlotDelivery.ONLINE;
        };
    }
    public Set<Long> physicalClassroomIds() {
        return slots.stream().map(SlotDraft::classroomId).filter(Objects::nonNull).collect(Collectors.toCollection(TreeSet::new));
    }
}
```
2.2 Crear `service/ScheduleRuleByMode.java` (`void validate(SectionScheduleDraft draft);`) e implementaciones `InPersonScheduleRule`, `OnlineScheduleRule`, `HybridScheduleRule` (`@Component`), y `SectionSchedulePolicy`:
```java
@Component
public class SectionSchedulePolicy {
    public SectionSchedulePolicy(InPersonScheduleRule inPerson, OnlineScheduleRule online, HybridScheduleRule hybrid) { ... Map<TeachingMode, ScheduleRuleByMode> ... }
    public void requireValid(SectionScheduleDraft draft)
    public boolean isComplete(TeachingMode mode, List<SectionScheduleSlot> persisted)
    public boolean exceedsClassroomCapacity(SectionScheduleDraft draft, Collection<Classroom> classrooms)
}
```
Reglas (todas lanzan excepción de dominio):
- cualquier modo: `slots` vacío → `SectionSlotsRequiredException`; solape interno en el mismo día (misma aula o ambas ONLINE) → `SectionSlotsOverlapException` (409).
- IN_PERSON: franja ONLINE → `SlotDeliveryNotAllowedForModeException`; sin aula → `SlotClassroomRequiredException`.
- ONLINE: franja IN_PERSON → `SlotDeliveryNotAllowedForModeException`; con aula → `SlotClassroomNotAllowedException`.
- HYBRID: presencial sin aula → `SlotClassroomRequiredException`; online con aula → `SlotClassroomNotAllowedException`; ninguna presencial → `HybridRequiresInPersonSlotException`.
- Cupo vs aula: IN_PERSON bloquea (`classroom.ensureCanHost(capacity)` existente → `SectionCapacityExceedsClassroomException`); HYBRID solo advierte (`exceedsClassroomCapacity`); ONLINE nunca compara.

2.3 Crear excepciones en `academicstructure/exception/` (400 = `BadRequestException`, 409 = `ConflictException`, mismo estilo que `SlotOutsideShiftException`): `SectionSlotsRequiredException`, `SlotClassroomRequiredException`, `SlotClassroomNotAllowedException`, `SlotDeliveryNotAllowedForModeException`, `HybridRequiresInPersonSlotException` (400); `SectionSlotsOverlapException`, `CycleHasIncompleteSectionsException(List<Long> sectionIds)` (409). Códigos resultantes: `SECTION_SLOTS_REQUIRED, SLOT_CLASSROOM_REQUIRED, SLOT_CLASSROOM_NOT_ALLOWED, SLOT_DELIVERY_NOT_ALLOWED_FOR_MODE, HYBRID_REQUIRES_IN_PERSON_SLOT, SECTION_SLOTS_OVERLAP, CYCLE_HAS_INCOMPLETE_SECTIONS`. Regenerar `docs/api/error-catalog.md` (comando común).

2.4 Reemplazar la lógica de `CreateCycleSectionService`:
```java
@Override
@Transactional
public Long createSection(Long cycleId, CreateCycleSectionRequest request) {
    var cycle = cycleRepository.findById(cycleId).orElseThrow(() -> new CycleNotFoundException(cycleId));
    cycle.ensureEditable();
    identityAssigner.requireShift(request.shift());
    var draft = SectionScheduleDraft.of(cycle.getTeachingMode(), request.capacity(), request.slots());
    classroomRepository.lockAllByIdOrdered(draft.physicalClassroomIds());
    policy.requireValid(draft);
    ...
}
```
y en `saveSubjectSlots/saveCourseSlots` (extraer un único `persistSlots(Consumer<SectionScheduleSlot> owner, ...)`): por cada `SlotDraft` ejecutar `shiftSlotGuard.ensureInsideShift(...)`; si `inPerson()`: `classroom = findById`, `if (mode == IN_PERSON) classroom.ensureCanHost(capacity)`, `conflictChecker.checkClassroomAvailability(...)`; guardar `slot.setDelivery(...)`, `slot.setClassroom(classroom|null)`. Inyectar `SectionSchedulePolicy policy`.

2.5 `usecase/cycle/ApproveCycleService.approve`: antes del bucle de conflictos:
```java
var incomplete = Stream.concat(
        subjectSections.stream().filter(s -> !policy.isComplete(cycle.getTeachingMode(), slotRepository.findBySubjectSectionId(s.getId()))).map(SubjectSection::getId),
        courseSections.stream().filter(s -> !policy.isComplete(cycle.getTeachingMode(), slotRepository.findByCourseSectionId(s.getId()))).map(CourseSubjectSection::getId)).toList();
if (!incomplete.isEmpty()) throw new CycleHasIncompleteSectionsException(incomplete);
```
y en los bucles: `if (slot.getClassroom() != null) conflictChecker.checkClassroomAvailability(...)`; el chequeo de docente corre siempre (franjas online incluidas).

2.6 `SectionModificationRequester.requestModification` y `SectionModificationApprover.replaceSchedule`: construir `SectionScheduleDraft.of(section.getAcademicOfferingCycle().getTeachingMode(), section.getCapacity(), request.slots())`, `policy.requireValid`, bloqueo de aulas con `physicalClassroomIds()`; `ProposedSlot` ahora `(classroom|null, delivery, day, start, end)`; `ensureNoOverlapWith` se elimina (lo cubre la política, incluye franjas online). El approver copia `delivery` al `SectionScheduleSlot` y omite chequeo de aula para ONLINE.

2.7 PUT de cupo: `service/SubjectSectionService.update` y `service/CourseSectionService.update` (leer): si `capacity` cambia y el modo del ciclo es IN_PERSON → `min(capacity de aulas de sus franjas) >= nueva` (`SectionCapacityExceedsClassroomException`); HYBRID no bloquea; ONLINE no compara.

2.8 `dto/CycleSectionResponse`: agregar `List<String> warnings` (valor `SECTION_CAPACITY_EXCEEDS_CLASSROOM` cuando `policy.exceedsClassroomCapacity`), siempre vacío en IN_PERSON/ONLINE. **Recomendación** (ver Preguntas abiertas #2); si Gabriel prefiere no mostrar advertencia, omitir 2.8 y su test.

2.9 Alta fuera de ciclo (`CreateSectionRequest`, `SubjectSectionService`, D-MOD-16): la política se aplica con el modo de la carrera/curso; adaptar el seed demo.

2.10 Mensajes de front: ver P6 (mapa de errores).

2.11 Autorización: sin filas nuevas en la matriz.

2.12 Q9: no hay cambio de código. Agregar test de regresión.

**4. Tests** (unitarios parametrizados en `SectionSchedulePolicyTest`, uno por criterio; bordes: franja que termina cuando empieza otra no solapa, `slots` null y vacío, dos ONLINE solapadas)
- `inPersonSectionWithoutClassroomIsRejected`, `inPersonSectionWithOnlineSlotIsRejected`, `onlineSectionWithClassroomIsRejected`, `onlineSectionIgnoresCapacityAgainstAnyClassroom`, `hybridWithoutInPersonSlotIsRejected`, `hybridInPersonSlotWithoutClassroomIsRejected`, `hybridOnlineSlotWithClassroomIsRejected`, `hybridCapacityAboveClassroomOnlyWarns`, `inPersonCapacityAboveClassroomBlocks`, `emptySlotsAreRejectedForEveryMode`, `overlappingSlotsOfSameSectionAreRejected`, `adjacentSlotsDoNotOverlap`.
- `CreateCycleSectionServiceTest.hybridSectionPersistsOnlineSlotWithoutClassroomLock`, `createSectionFiltersNullClassroomIdsBeforeLocking`.
- `CycleSubmissionAndApprovalServicesTest.approveFailsWithIncompleteSectionsAndActivatesNone` (atomicidad), `approveChecksInstructorConflictForOnlineSlots`.
- `SectionModificationSpecialistsTest.requestRejectsOnlineSlotInInPersonCycle`, `approverRevalidatesCapacityChangedAfterRequest`.
- `CreateCycleSectionConcurrencyIT.hybridSectionsRacingForSameClassroomDoNotDeadlock` (IT existente ampliado).
- `EnrollmentModeBillingRegressionTest.hybridProgramEnrollmentIsNotOnlineOnly` (Q9; ver `CourseEnrollmentRepository.java:42`, `ProgramEnrollmentRepository.java:20`).
- MockMvc: status+`code` de cada error; DIRECTOR 403 en `modification-request`.

**5. Verificación.** Comandos comunes; `./mvnw -q test -Dtest='SectionSchedulePolicyTest,CreateCycleSectionServiceTest,CycleSubmissionAndApprovalServicesTest,SectionModificationSpecialistsTest,*Concurrency*'`; curl manual de los 3 modos y de la aprobación con una comisión incompleta.

**6. Archivos que toca.** `CreateCycleSectionService`, `ApproveCycleService`, `SectionModificationRequester`, `SectionModificationApprover`, `SubjectSectionService`, `CourseSectionService`, `CycleSectionResponse`, clases nuevas de `service/` y `exception/`, `docs/api/error-catalog.md`, seed demo.

**7. Trampas.** (a) Orden de locks: `lockAllByIdOrdered` recibe un `Set`; mantener `TreeSet` para orden estable; (b) la política va **antes** de persistir y de consultar ocupación; (c) `findOccupyingSlots` ya ignora online (P1), pero `findInstructorOccupyingSlots` no: es lo deseado; (d) no convertir `SECTION_SLOTS_REQUIRED` en regresión del wizard: `PreceptorNuevoCiclo.jsx:326` ya manda una franja; (e) ArchUnit: las nuevas clases quedan dentro de `academicstructure`, ninguna importa `enrollment`/`billing`.

---

## P3 — Q5: recalcular la modalidad del ciclo en borrador (BE)

**1. Objetivo / terminado.** Al volver a editar un ciclo DRAFT/REJECTED se re-copia la modalidad de la carrera/curso y se informan las comisiones que dejaron de cumplir. Terminado = endpoint + envío a aprobación que re-sincroniza y falla si hay incumplimientos.

**2. Prerrequisitos.** P2. Sin migración.

**3. Checklist**

3.1 Crear `dto/CycleTeachingModeRefreshResponse.java`
```java
public record CycleTeachingModeRefreshResponse(Long cycleId, TeachingMode previousMode, TeachingMode currentMode, List<Long> nonCompliantSectionIds) {}
```
3.2 Crear `usecase/cycle/RefreshCycleTeachingModeUseCase.java` (`CycleTeachingModeRefreshResponse refresh(Long cycleId);`) y `RefreshCycleTeachingModeService` (`@UseCase`, `@Transactional`):
```java
var cycle = cycleRepository.findById(cycleId).orElseThrow(() -> new CycleNotFoundException(cycleId));
var previous = cycle.getTeachingMode();
cycle.refreshTeachingMode();
cycleRepository.save(cycle);
var nonCompliant = <ids de comisiones del ciclo cuya lista de franjas no cumple policy.isComplete(cycle.getTeachingMode(), slots)>;
return new CycleTeachingModeRefreshResponse(cycleId, previous, cycle.getTeachingMode(), nonCompliant);
```
(`refreshTeachingMode` ya valida `ensureEditable` → 409 `CYCLE_NOT_EDITABLE`.)

3.3 Modificar `AcademicOfferingCycleController` (junto a `submit`, `:105`):
```java
@PostMapping("/academic-offering-cycles/{id}/teaching-mode/refresh")
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")
public CycleTeachingModeRefreshResponse refreshTeachingMode(@PathVariable Long id) { return refreshCycleTeachingMode.refresh(id); }
```
3.4 Modificar `SubmitCycleForApprovalService` (**leer antes**): al inicio llamar el mismo refresh; si `nonCompliantSectionIds` no está vacío → `throw new CycleHasIncompleteSectionsException(ids)` (409, mismo código de P2).

3.5 `authorization-matrix.csv` (agregar al final del bloque de `/academic-offering-cycles`, orden alfabético por path):
```
POST,/academic-offering-cycles/{id}/teaching-mode/refresh,DENY,DENY,DENY,ALLOW,ALLOW,DENY,DENY,,
```
Respuesta JSON:
```json
{"cycleId":41,"previousMode":"IN_PERSON","currentMode":"HYBRID","nonCompliantSectionIds":[88,90]}
```

**4. Tests.** `RefreshCycleTeachingModeServiceTest.copiesNewProgramModeIntoDraftCycle`, `reportsSectionsThatNoLongerComply`, `rejectsApprovedCycleWithCycleNotEditable`, `doesNotDeleteExistingSections`; `SubmitCycleForApprovalServiceTest.submitResyncsModeAndFailsWhenSectionsDoNotComply`; `AcademicOfferingCycleControllerTest.refreshIsForbiddenForDirector`; test de matriz (existente) verde.

**5. Verificación.** Comandos comunes + `-Dtest='RefreshCycleTeachingModeServiceTest,SubmitCycleForApprovalServiceTest,AcademicOfferingCycleControllerTest,AuthorizationMatrix*'`.

**6. Archivos.** `AcademicOfferingCycleController`, `SubmitCycleForApprovalService`, nuevos use case/DTO, `authorization-matrix.csv`.

**7. Trampas.** Los ciclos APROBADOS quedan congelados (no re-snapshot); el cambio de modalidad de la carrera se avisa en el front como "solo afecta ciclos nuevos o en borrador"; no borrar comisiones automáticamente.

---

## P4 — Q7: pedido de modificación para comisiones de curso (BE)

**1. Objetivo / terminado.** Cursos tienen el mismo flujo pedir/aprobar/rechazar que carreras. Terminado = tres endpoints, validación por política, choque de aula y de docente en la aprobación.

**2. Prerrequisitos.** P2. Migración **V181** (reconfirmar).

**3. Checklist**

4.1 Crear `V181__course_section_modification_proposal.sql`
```sql
alter table section_modification_proposal alter column subject_section_id drop not null;
alter table section_modification_proposal add column course_section_id bigint references course_section (id);
alter table section_modification_proposal add constraint ck_proposal_exactly_one_section check (
    (subject_section_id is not null and course_section_id is null) or
    (subject_section_id is null and course_section_id is not null));
create unique index uq_section_modification_proposal_pending_course
    on section_modification_proposal (course_section_id) where status = 'PENDING';
create index idx_section_modification_proposal_course_section
    on section_modification_proposal (course_section_id, id desc);
```
4.2 Modificar `entity/SectionModificationProposal.java:33-35` (`subjectSection` pasa a `nullable = true`, sin `optional=false`), agregar:
```java
@ManyToOne(fetch = FetchType.LAZY)
@JoinColumn(name = "course_section_id")
private CourseSubjectSection courseSection;

public static SectionModificationProposal pendingForCourse(
        CourseSubjectSection section, boolean replacesSchedule, List<ProposedSlot> slots, LocalDateTime requestedAt)
```
4.3 `repository/SectionModificationProposalRepository`: agregar `Optional<SectionModificationProposal> findFirstByCourseSectionIdAndStatus(Long courseSectionId, SectionModificationStatus status)` y `findFirstByCourseSectionIdOrderByIdDesc(Long)` (leer cómo `GetCycleSectionsService`/`CycleSectionResponse.fromCourseSection` obtienen `latestProposal` y alimentarlo igual para cursos).

4.4 Modificar `service/SectionConflictChecker.java:64`: `checkCourseSectionInstructorsAvailability` pasa de `private` a `public`.

4.5 Crear en `service/` `CourseSectionModificationRequester`, `CourseSectionModificationApprover`, `CourseSectionModificationRejecter` (`@Component`, mismas firmas que los de carrera pero sobre `CourseSubjectSectionRepository`, `findByCourseSectionId`, `SectionModificationProposal.pendingForCourse`, `section.getAcademicOfferingCycle().getTeachingMode()` + `SectionSchedulePolicy`, `conflictChecker.checkCourseSectionInstructorsAvailability`, `shiftSlotGuard`). No parametrizar los existentes con `if (course)`. Errores reutilizados: `SECTION_NOT_FOUND` (404), `SECTION_MODIFICATION_ALREADY_PENDING` (409), `SECTION_MODIFICATION_NOT_PENDING` (409), `SECTION_SCHEDULE_CONFLICT` (409), `INSTRUCTOR_SCHEDULE_CONFLICT` (409).

4.6 Crear use cases en `usecase/cycle/`: `RequestCourseSectionModificationUseCase/Service` (`void requestModification(Long sectionId, ModifySectionRequest request)`), `ApproveCourseSectionModificationUseCase/Service` (`void approveModification(Long sectionId)`), `RejectCourseSectionModificationUseCase/Service` (`void rejectModification(Long sectionId, String reason)`), cada uno delegando en su `@Component` (patrón de `RequestSectionModificationService`).

4.7 Modificar `controller/CourseSectionController.java` (agregar los tres, mismo estilo que `AcademicOfferingCycleController.java:132-150`):
```java
@PostMapping("/course-sections/{id}/modification-request")
@ResponseStatus(HttpStatus.NO_CONTENT)
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")
public void requestModification(@PathVariable Long id, @Valid @RequestBody ModifySectionRequest request)

@PostMapping("/course-sections/{id}/modification-request/approve")   // DIRECTOR
@PostMapping("/course-sections/{id}/modification-request/reject")    // DIRECTOR, body RejectCycleRequest
```
Request/response (solo estado 204):
```json
{"slots":[{"dayOfWeek":"TUESDAY","startTime":"18:30:00","endTime":"20:00:00","delivery":"IN_PERSON","classroomId":4}]}
```
4.8 `authorization-matrix.csv` (insertar junto a las filas de `/course-sections/...`):
```
POST,/course-sections/{id}/modification-request,DENY,DENY,DENY,ALLOW,ALLOW,DENY,DENY,,"{""slots"":[{""dayOfWeek"":""TUESDAY"",""startTime"":""18:30:00"",""endTime"":""20:00:00"",""classroomId"":4}]}"
POST,/course-sections/{id}/modification-request/approve,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,
POST,/course-sections/{id}/modification-request/reject,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,"{""reason"":""Aula ocupada""}"
```
(Copiar el formato exacto de body de las filas `subject-sections` `:372-374`, leerlas antes.)

**4. Tests.** `CourseSectionModificationSpecialistsTest`: `requestStoresProposalAndMarksCourseSectionPending`, `secondRequestWhilePendingFails`, `approveReplacesSlotsAndClearsPending`, `approveFailsOnClassroomConflict`, `approveFailsOnInstructorConflictWithOnlineSlot`, `rejectKeepsOriginalSlots`, `onlineCourseRejectsClassroom`; `SectionModificationProposalMigrationTest.eitherSectionColumnMustBeSet` (`migratedTo("180")`); `CourseSectionControllerTest.directorCannotRequestModification`, `preceptorCannotApprove`; matriz verde; `CycleSectionResponseTest.courseSectionExposesPendingModification`.

**5. Verificación.** Comandos comunes + `-Dtest='CourseSectionModificationSpecialistsTest,SectionModificationProposalMigrationTest,CourseSectionControllerTest,AuthorizationMatrix*'`; regenerar OpenAPI (`contracts/openapi.json`) según `docs/context/workflow.md`.

**6. Archivos.** `SectionModificationProposal`, su repo, `SectionConflictChecker`, `CourseSectionController`, clases nuevas, matriz, V181.

**7. Trampas.** (a) Constraint "exactamente una" de la migración V167 backfillea con `subject_section_id`; no romper ese insert; (b) `pending_approval` de `course_section` ya existe (V63:32); (c) las notificaciones al Director/preceptor por estos pedidos **no** están en este paquete (hoy tampoco existen para carreras; ver OFB-05/D-L3-11, otro frente); (d) edición directa de franjas de curso sigue sin existir: el único camino es este pedido.

---

## P5 — Lectura del calendario de horarios (BE)

**1. Objetivo / terminado.** Un endpoint devuelve todas las franjas de un período (carreras y cursos, con o sin aula, online incluidas) con comisión, turno y docentes. Terminado = respuesta correcta para los 3 modos y rol DIRECTOR/PRECEPTOR/ADMINISTRATIVO.

**2. Prerrequisitos.** P1 (franjas sin aula). Sin migración.

**3. Checklist**

5.1 Crear `dto/SectionScheduleCalendarResponse.java`
```java
public record SectionScheduleCalendarResponse(Long termId, List<CalendarSlot> slots) {
    public record CalendarSlot(DayOfWeek dayOfWeek, LocalTime startTime, LocalTime endTime, SlotDelivery delivery,
            @Nullable CalendarClassroom classroom, CalendarSection section, List<CalendarInstructor> instructors) {}
    public record CalendarClassroom(Long id, String name) {}
    public record CalendarSection(Long id, @Nullable String code, String name, String sectionName, SectionKind kind,
            @Nullable SectionShift shift, String status, String cycleStatus) {}
    public record CalendarInstructor(Long id, String name, String role) {}
}
```
(`SectionKind` es el enum anidado de `ClassroomSlotOccupancyResponse`.)

5.2 `SectionScheduleSlotRepository`: agregar
```java
@Query("""
        select s from SectionScheduleSlot s
        left join fetch s.classroom
        left join fetch s.subjectSection ss
        left join fetch ss.subject
        left join ss.academicOfferingCycle ssc
        left join fetch s.courseSection cs
        left join fetch cs.courseSubject ccs
        left join fetch ccs.course
        left join cs.academicOfferingCycle csc
        where (ss.term.id = :termId or cs.term.id = :termId)
        and (ss.status = com.red_escuela.backend.shared.domain.StatusType.ACTIVE
             or cs.status = com.red_escuela.backend.shared.domain.StatusType.ACTIVE
             or ssc.status in (com.red_escuela.backend.academicstructure.entity.AcademicOfferingCycleStatus.DRAFT,
                               com.red_escuela.backend.academicstructure.entity.AcademicOfferingCycleStatus.PENDING_APPROVAL)
             or csc.status in (com.red_escuela.backend.academicstructure.entity.AcademicOfferingCycleStatus.DRAFT,
                               com.red_escuela.backend.academicstructure.entity.AcademicOfferingCycleStatus.PENDING_APPROVAL))
        """)
List<SectionScheduleSlot> findCalendarSlotsOfTerm(@Param("termId") Long termId);
```
(mismo criterio de "qué cuenta como ocupante" que las demás consultas del repo, líneas 32-41.)

5.3 Instructores: agregar a `SubjectSectionInstructorRepository` y `CourseSubjectSectionInstructorRepository`: `@Query("select i from SubjectSectionInstructor i join fetch i.instructor ins join fetch ins.person where i.section.id in :ids") List<SubjectSectionInstructor> findBySectionIdIn(@Param("ids") Collection<Long> ids);` (idem curso). Nombre completo = `person.getName() + " " + person.getLastname()` (patrón de `CycleSectionResponse.java:35-37`).

5.4 Crear `service/SectionScheduleCalendarReader.java` (`@Component`, `@Transactional(readOnly = true)`, `SectionScheduleCalendarResponse read(Long termId)`; usa `TermFinder.findOrThrow(termId)`, el repo, los dos repos de instructores en una consulta por tipo y ensambla; orden `dayOfWeek, startTime, section.name`). Crear `usecase/cycle/GetSectionScheduleCalendarUseCase.java` + `GetSectionScheduleCalendarService` (`@UseCase`, delega al reader).

5.5 Crear `controller/SectionScheduleCalendarController.java`:
```java
@GetMapping("/terms/{id}/section-schedule")
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public SectionScheduleCalendarResponse sectionSchedule(@PathVariable Long id)
```
Error: período inexistente → `TermNotFoundException` (404, `TERM_NOT_FOUND`).

5.6 `authorization-matrix.csv` (cerca de `:395-396`):
```
GET,/terms/{id}/section-schedule,DENY,DENY,DENY,ALLOW,ALLOW,ALLOW,DENY,,
```
5.7 Response de ejemplo:
```json
{"termId":7,"slots":[{"dayOfWeek":"MONDAY","startTime":"09:00:00","endTime":"11:00:00","delivery":"ONLINE","classroom":null,
 "section":{"id":12,"code":"MAT1-2026C1-01","name":"Matemática 1","sectionName":"Comisión A","kind":"PROGRAM","shift":"MORNING","status":"INACTIVE","cycleStatus":"DRAFT"},
 "instructors":[{"id":5,"name":"Ana Pérez","role":"LEAD"}]}]}
```
**4. Tests.** `SectionScheduleCalendarReaderIT`: `includesOnlineSlotsWithoutClassroom`, `includesCourseAndProgramSections`, `excludesInactiveSectionsOfApprovedCycles`... (usar el mismo criterio de estado: ACTIVE o ciclo DRAFT/PENDING) `excludesSectionsOfOtherTerms`, `loadsInstructorsWithoutNPlusOne` (contar queries con el helper de testing existente, ver `docs/context/testing.md`); `SectionScheduleCalendarControllerTest.alumnoAndDocenteAreForbidden`, `unknownTermReturns404WithTermNotFound`; matriz verde; `OpenApiContractTest` (regenerar `contracts/openapi.json`).

**5. Verificación.** Comandos comunes + `-Dtest='SectionScheduleCalendar*,AuthorizationMatrix*'`.

**6. Archivos.** Repos de franjas e instructores, clases nuevas, matriz, `contracts/openapi.json`.

**7. Trampas.** `ss.term.id` en JPQL con `left join` produce inner join implícito: usar `left join ss.term sst` y comparar `sst.id` como en `:15-31`; los cursos tienen `schedule` texto legado: ignorar; no paginar (un período tiene cientos de franjas, no miles); no cachear sin medición.

---

## P6 — Front: calendario de horarios y modalidad en Nuevo ciclo

**1. Objetivo / terminado.** Pantalla de calendario semanal de todas las comisiones del período, con choques de docente y aula marcados, y el paso 3 de Nuevo ciclo respeta la modalidad. Terminado = tests de vitest verdes y mockup aprobado cumplido.

**2. Prerrequisitos.** P5 y P2 mergeados. **Mockup** `Preceptor · Calendario de horarios` (ux-advisor + Gabriel; nombre de la pantalla: **a confirmar**, propuesta "Horarios del período"; el nombre "Disponibilidad de aula y horario" queda para la pantalla existente).
Decidido (5-nov): C1, la pantalla se llama "Calendario de horarios" (nombre confirmado).

**3. Checklist**

6.1 Crear `frontend/src/features/academic-structure/hooks/useSectionSchedule.js`
```js
export function useSectionSchedule({ termId }) {
  return useQuery({
    queryKey: ['section-schedule', termId],
    queryFn: () => apiFetch(`/terms/${termId}/section-schedule`),
    enabled: !!termId,
  });
}
```
6.2 Crear `lib/scheduleConflicts.js` (puro, testeable):
```js
export function findInstructorClashes(slots) // devuelve Map<slotKey, [{instructorId, otherSectionId}]>
export function findClassroomClashes(slots)  // solo delivery === 'IN_PERSON'
export function slotKey(slot) // `${section.id}-${dayOfWeek}-${startTime}`
```
Criterio de solape: `toMinutes(a.start) < toMinutes(b.end) && toMinutes(a.end) > toMinutes(b.start)` (usar `toMinutes` de `lib/classroomModules.js:14`).

6.3 Crear `components/SectionScheduleGrid.jsx` (props `{ slots, view: 'week'|'day', filters }`), `components/SectionScheduleFilters.jsx` (filtros por docente, aula, tipo carrera/curso, modalidad, turno) y `pages/PreceptorHorarios.jsx` (`PageContainer`, `GlassCard`, `PeriodSelect` reutilizado de `PreceptorCalendario.jsx:38-56` extrayéndolo a `components/PeriodSelect.jsx`). Estado en URL: `?termId=&day=&instructorId=`. Franja sin aula muestra `StatusPill` "En línea" (tono neutral); choque muestra `StatusPill tone="warning"`. Vista móvil: lista por día (como `ClassroomWeekOccupancy.jsx:49-69`).

6.4 Modificar `routes.jsx` (`:34-39`): 
```jsx
{ roles: ['preceptor', 'administrativo', 'director'], path: 'oferta-academica/horarios', element: <PreceptorHorarios /> },
```
y actualizar el snapshot `frontend/src/routes/__snapshots__/routeTable.test.jsx.snap` (`npx vitest run src/routes -u`). Agregar enlace de navegación en el menú de oferta académica (buscar con `grep -rn "oferta-academica/calendario" frontend/src`) y un botón "Ver horarios del período" en `PreceptorOfertaAcademica.jsx`.

6.5 Modificar `pages/PreceptorNuevoCiclo.jsx`: `:326` el payload de franja pasa a `{ delivery, classroomId, dayOfWeek, startTime, endTime }` según `cycle.teachingMode`: IN_PERSON → `delivery:'IN_PERSON'` + aula; ONLINE → `delivery:'ONLINE'` sin selector de aula; HYBRID → selector "Presencial/En línea" por franja. Mapa `SECTION_ERROR_MESSAGES` (`:57`) agrega:
```js
SECTION_SLOTS_REQUIRED: 'Cargá al menos un día y horario.',
SLOT_CLASSROOM_REQUIRED: 'Las clases presenciales necesitan aula.',
SLOT_CLASSROOM_NOT_ALLOWED: 'Las clases en línea no llevan aula.',
SLOT_DELIVERY_NOT_ALLOWED_FOR_MODE: 'Este ciclo no admite esa modalidad de clase.',
HYBRID_REQUIRES_IN_PERSON_SLOT: 'Una comisión híbrida necesita al menos una clase presencial.',
SECTION_SLOTS_OVERLAP: 'Dos horarios de la comisión se superponen.',
INSTRUCTOR_SCHEDULE_CONFLICT: 'El docente ya tiene otra comisión en ese horario.',
```
y `SUBMIT_ERROR_MESSAGES` (`:64`): `CYCLE_HAS_INCOMPLETE_SECTIONS: 'Hay comisiones incompletas. Completalas antes de enviar.'`. Las franjas con `classroomName` nulo se muestran como "En línea" en `:496` y `:574`. Mostrar `warnings` (P2.8) como `StatusPill tone="warning"`.

**4. Tests (vitest + msw, como `PreceptorCalendario.test.jsx`).**
`scheduleConflicts.test.js`: `flagsTwoSectionsSharingAnInstructorAtTheSameTime`, `ignoresAdjacentSlots`, `ignoresOnlineSlotsForClassroomClashes`. `PreceptorHorarios.test.jsx`: `showsSectionsWithoutClassroomAsOnline`, `filtersByInstructor`, `keepsTermAndDayInTheUrl`, `showsEmptyStateWithoutTerm`. `PreceptorNuevoCiclo.test.jsx`: `hidesClassroomSelectorForOnlineCycle`, `asksDeliveryPerSlotForHybridCycle`, `showsReadableMessageForSlotClassroomRequired`. `routeTable.test.jsx` actualizado.

**5. Verificación.** `cd frontend && npx vitest run src/features/academic-structure src/routes --maxWorkers=2 && npm run lint`; abrir en el navegador con perfil local y los usuarios de `docs/context/test-users.md`.

**6. Archivos.** `routes.jsx`, `PreceptorNuevoCiclo.jsx`, `PreceptorCalendario.jsx` (extraer `PeriodSelect`), `PreceptorOfertaAcademica.jsx`, nuevos hooks/lib/components/pages, snapshot de rutas.

**7. Trampas.** Textos al usuario en castellano; montos/estilos de dirección B (tokens, no Vidrio Líquido); `describeOccupant` (`lib/classroomAvailability.js`) asume aula: no reutilizarlo para franjas online; el id `NIGHT` del front no existe en backend (`EVENING`): normalizar al leer turnos de `/shift-ranges` (ver P8).

---

## P7 — Front: Q5 y Q7

**1. Objetivo / terminado.** El preceptor puede re-sincronizar la modalidad de un borrador y pedir/aprobar cambios de horario de comisiones de curso.

**2. Prerrequisitos.** P3, P4 y P6. Sin mockup (reutiliza diálogos).

**3. Checklist**

7.1 `hooks/useCiclos.js`: agregar
```js
export function useRefreshCycleTeachingMode(cycleId)   // POST /academic-offering-cycles/${cycleId}/teaching-mode/refresh; invalida ['ciclo', cycleId] y ['ciclo-secciones', cycleId]
export function useRequestSectionModification(kind)     // kind 'programa'|'curso' -> 'subject-sections'|'course-sections'; POST /${path}/${sectionId}/modification-request
export function useResolveSectionModification(kind)     // approve | reject (DIRECTOR)
```
7.2 `pages/PreceptorNuevoCiclo.jsx`: botón "Actualizar modalidad" visible si `cycle.status` es DRAFT/REJECTED y la carrera/curso cambió (comparar `cycle.teachingMode` con el de la oferta); al volver con `nonCompliantSectionIds` no vacío, resaltar esas comisiones con `StatusPill tone="warning"` "Revisar horarios" y bloquear "Enviar". Aviso fijo: "El cambio solo afecta ciclos nuevos o en borrador."
7.3 `PreceptorDetalleCurso.jsx` / `PreceptorDetalleCarrera.jsx`: acción por comisión "Pedir cambio de horario" (PRECEPTOR/ADMINISTRATIVO), estado "Cambio pendiente" desde `pendingApproval`/`pendingModification` de `CycleSectionResponse`, y para el DIRECTOR botones Aprobar/Rechazar (motivo obligatorio, `RejectionReasonNotice` existente).
7.4 Mapa de errores: `SECTION_MODIFICATION_ALREADY_PENDING: 'Ya hay un cambio pendiente de aprobación.'`, `SECTION_SCHEDULE_CONFLICT`, `INSTRUCTOR_SCHEDULE_CONFLICT`, `CYCLE_HAS_INCOMPLETE_SECTIONS`.

**4. Tests.** `useCiclos.test.jsx`: `refreshCallsEndpointAndInvalidatesCycleQueries`; `PreceptorNuevoCiclo.test.jsx`: `blocksSubmitWhenSectionsDoNotComplyAfterRefresh`; `PreceptorDetalleCurso.test.jsx`: `preceptorRequestsScheduleChangeForCourseSection`, `directorApprovesPendingChange`, `preceptorSeesNoApproveButtons`.

**5. Verificación.** `npx vitest run src/features/academic-structure --maxWorkers=2 && npm run lint`.

**6. Archivos.** `useCiclos.js`, `PreceptorNuevoCiclo.jsx`, `PreceptorDetalleCurso.jsx`, `PreceptorDetalleCarrera.jsx`.

**7. Trampas.** El hook existente `useAsignarInstructorSeccion` usa `program-sections` (`useCiclos.js:58`) mientras el controller expone `subject-sections`: verificar el path real antes de copiar el patrón (`grep -n "program-sections" backend/.../controller`).

---

## P8 — CFG: Director configura turnos, grilla de módulos y recreos

Decidido (5-nov): C3, no se configuran recreos; no hay que construirlos. En este paquete se omiten `recess_minutes`, `modules_per_recess` (migración, entidad, DTO, request, matriz) y el campo de recreo del formulario y de la vista previa; la grilla queda solo con módulo, mínimo de módulos de carrera y paso de curso. Donde el texto de P8 mencione recreo, no se implementa.

**1. Objetivo / terminado.** El Director edita rangos de turno (BE existente), duración de módulo, recreo, mínimo de módulos de carrera y paso de curso, con valores por defecto ya cargados; el front deja de usar constantes fijas. Terminado = pantalla guarda y el selector de módulos usa la config.

**2. Prerrequisitos.** BE: ninguno. FE: mockup "Director · Configuración de horarios" aprobado. Migración **V182** (reconfirmar).

**3. Checklist**

8.1 Crear `V182__schedule_grid_config.sql`
```sql
create table schedule_grid_config (
    id                       smallint primary key,
    module_minutes           integer not null,
    recess_minutes           integer not null,
    modules_per_recess       integer not null,
    program_minimum_modules  integer not null,
    course_step_minutes      integer not null,
    constraint ck_schedule_grid_singleton check (id = 1),
    constraint ck_schedule_grid_module check (module_minutes between 15 and 120),
    constraint ck_schedule_grid_recess check (recess_minutes between 0 and 60),
    constraint ck_schedule_grid_per_recess check (modules_per_recess between 1 and 10),
    constraint ck_schedule_grid_minimum check (program_minimum_modules between 1 and 12),
    constraint ck_schedule_grid_step check (course_step_minutes in (5, 10, 15, 20, 30))
);
insert into schedule_grid_config values (1, 40, 15, 3, 3, 15);
```
(defaults = constantes actuales de `classroomModules.js:1-4`.)
8.2 Crear `entity/ScheduleGridConfig.java` (`@Entity @Table(name="schedule_grid_config")`, `@Id Short id`, campos `moduleMinutes, recessMinutes, modulesPerRecess, programMinimumModules, courseStepMinutes` como `int`, `@Getter @Setter @NoArgsConstructor`), `repository/ScheduleGridConfigRepository extends JpaRepository<ScheduleGridConfig, Short>`.
8.3 DTOs:
```java
public record ScheduleGridResponse(int moduleMinutes, int recessMinutes, int modulesPerRecess, int programMinimumModules, int courseStepMinutes) {}
public record UpdateScheduleGridRequest(
        @Min(15) @Max(120) int moduleMinutes, @Min(0) @Max(60) int recessMinutes, @Min(1) @Max(10) int modulesPerRecess,
        @Min(1) @Max(12) int programMinimumModules, @Min(5) @Max(30) int courseStepMinutes) {}
```
8.4 `usecase/schedulegrid/GetScheduleGridUseCase|Service` y `UpdateScheduleGridUseCase|Service` (`@UseCase`, `@Transactional` en update; update lanza `InvalidScheduleGridException` 400 `INVALID_SCHEDULE_GRID` si `courseStepMinutes` no es 5/10/15/20/30), `controller/ScheduleGridController`:
```java
@GetMapping("/schedule-grid")  @PreAuthorize("isAuthenticated()")
@PutMapping("/schedule-grid")  @PreAuthorize("hasRole('DIRECTOR')")
```
Matriz (formato de `:427-428`):
```
GET,/schedule-grid,DENY,ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,DENY,,
PUT,/schedule-grid,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,"{""moduleMinutes"":40,""recessMinutes"":15,""modulesPerRecess"":3,""programMinimumModules"":3,""courseStepMinutes"":15}"
```
8.5 (Validador de grilla, **condicionado a la pregunta abierta #4**) `service/SectionGridGuard.ensureOnGrid(ProgramOrCourse kind, SectionShift shift, LocalTime start, LocalTime end)` invocado junto a `shiftSlotGuard.ensureInsideShift` en P2.4 y en el requester: carreras → inicio/fin en bordes de módulo y duración ≥ `programMinimumModules × moduleMinutes`; cursos → múltiplos de `courseStepMinutes`. Errores `SLOT_OFF_GRID` y `SLOT_BELOW_MINIMUM_DURATION` (400). Horarios existentes no se reescriben (D-MOD-10); reporte de solo lectura `GET /schedule-grid/misfits` queda **fuera** de este paquete.
   Decidido (5-nov): C2, la validación de grilla es opcional por instituto (se activa o no; apagada no rechaza nada). C3: la validación no considera recreos.
8.6 Front: crear `hooks/useScheduleGrid.js` (`GET/PUT /schedule-grid`) y `hooks/useShiftRanges.js` (`GET/PUT /shift-ranges`; mapear `EVENING`), `pages/DirectorConfiguracionHorarios.jsx` (formulario con 3 rangos de turno + parámetros de grilla + vista previa de módulos), ruta `{ roles: ['director'], path: 'configuracion/horarios', element: <DirectorConfiguracionHorarios /> }`, actualizar snapshot de rutas. Modificar `lib/classroomModules.js`: `buildModules(shift, grid)` recibe la config en vez de las constantes; `SHIFTS` se deriva de `/shift-ranges` (id `EVENING`, no `NIGHT`); `PreceptorCalendario.jsx:16,63,69` y `ClassroomModuleSelector.jsx` leen de los hooks (fallback a defaults mientras carga).

**4. Tests.** BE: `ScheduleGridMigrationTest.seedsDefaultsAndRejectsSecondRow`; `UpdateScheduleGridServiceTest.persistsNewValues`, `rejectsUnsupportedCourseStep`; `ScheduleGridControllerTest.onlyDirectorCanUpdate`, `anyAuthenticatedUserCanRead`; si 8.5: `SectionGridGuardTest.rejectsProgramSlotNotAlignedToModuleBorders`, `rejectsProgramSlotBelowMinimumDuration`, `acceptsCourseSlotOnStepMultiples`, `rejectsCourseSlotOffStep`. FE: `classroomModules.test.js` ampliado (`buildModulesUsesConfiguredModuleMinutes`, `buildModulesInsertsRecessAfterConfiguredCount`), `DirectorConfiguracionHorarios.test.jsx` (`savesShiftRangesAndGrid`, `showsServerErrorForOverlappingShifts` con `INVALID_SHIFT_RANGES`), `PreceptorCalendario.test.jsx` adaptado.

**5. Verificación.** Comandos comunes + `-Dtest='ScheduleGrid*,UpdateScheduleGrid*,AuthorizationMatrix*'`; front `npx vitest run src/features/academic-structure --maxWorkers=2`.

**6. Archivos.** Clases nuevas BE; `classroomModules.js`, `PreceptorCalendario.jsx`, `ClassroomModuleSelector.jsx`, `routes.jsx`, snapshot.

**7. Trampas.** `SectionShift` del backend es `MORNING/AFTERNOON/EVENING`; el front usa `NIGHT`. Si 8.5 se activa, rompe fixtures de Karate/seed con horarios arbitrarios (actualizarlos en el mismo PR). La config es **por instalación** (infra separada por instituto, memoria `project_venta_por_instituto`): no agregar `institute_id`.

---

## P9 — NOT: ocultar eventos de notificación sin emisor

**1. Objetivo / terminado.** El backend deja de exponer eventos sin emisor y un test impide que reaparezcan sin emisor. Terminado = `GET /me/notification-preferences` no devuelve los 4 eventos, el front deja de depender de una lista fija.

**2. Prerrequisitos.** Ninguno (#530 ya mergeado). Sin migración.

**3. Checklist**

9.1 Crear `backend/.../identity/domain/EmittedNotificationEvents.java`:
```java
public final class EmittedNotificationEvents {
    private static final Set<NotificationEvent> UNEMITTED = EnumSet.of(
            NotificationEvent.ACCOUNT_CREATED, NotificationEvent.GRADE_POSTED,
            NotificationEvent.INVOICE_GENERATED, NotificationEvent.EXAM_BOARD_REGISTERED);
    private EmittedNotificationEvents() {}
    public static List<NotificationEvent> visible() {
        return Arrays.stream(NotificationEvent.values()).filter(e -> !UNEMITTED.contains(e)).toList();
    }
}
```
9.2 Modificar `GetNotificationPreferencesService.java:40`, `UpdateNotificationPreferencesService.java:36` y `MandatoryNotificationChannels.java:22`: iterar `EmittedNotificationEvents.visible()` en vez de `NotificationEvent.values()`. **No** borrar valores del enum ni filas de `notification_preference` (la tabla guarda `event` como texto; borrar rompería datos existentes). `ACCOUNT_CREATED` es obligatorio en APP+EMAIL (`NotificationEvent.java:9`): al ocultarlo no cambia lo que se envía, solo lo que se lista.
9.3 Front `NotificationMatrix.jsx:31`: dejar `UNEMITTED_EVENTS` como segunda defensa **o** eliminarlo si el BE ya no los envía (recomendado: mantenerlo hasta que P9 esté desplegado; luego quitar y dejar el test `does not list notifications that no process emits`).
9.4 Cuando exista un emisor, el cambio es: sacar el evento de `UNEMITTED`, mapearlo en `UserPreferenceEventResolver.resolve(...)` (`:14-30`) desde su `NotificationType`, y agregar su etiqueta en `EVENT_LABELS` (`NotificationMatrix.jsx:20-29`). Documentar en la nota de Notificaciones de Obsidian.

**4. Tests.** `EmittedNotificationEventsTest.hidesEventsWithoutEmitter`; `NotificationEventsEmitterGuardTest.everyVisibleEventIsResolvedByANotificationType` (recorre `NotificationType.values()` con `UserPreferenceEventResolver.resolve` y exige que cada evento de `visible()` aparezca; **falla si alguien agrega un evento sin emisor**); `GetNotificationPreferencesServiceTest.doesNotReturnUnemittedEvents`; `UpdateNotificationPreferencesServiceTest.ignoresIncomingValuesForUnemittedEvents`; el existente `NotificationPreferencesServicesTest` se adapta; front: `NotificationMatrix.test.jsx` sigue verde.

**5. Verificación.** `./mvnw -q test -Dtest='Notification*,EmittedNotificationEventsTest,InAppNotificationPreferencesTest'`; comandos comunes (ArchUnit); `npx vitest run src/features/identity --maxWorkers=2`.

**6. Archivos.** `identity/domain/` (nueva), 3 servicios de identity, `NotificationMatrix.jsx`.

**7. Trampas.** `PAYMENT_DUE_SOON` y `HOLIDAY_CALENDAR_REMINDER` sí tienen emisor. `identity` no puede importar de `notification`: el test de guardia que cruza ambos módulos va en `notification/` (puede importar `identity.entity` por `@NamedInterface("model")`). No agregar líneas al frozen store de ArchUnit.

---

## 9. Integración con Moodle (Q1/Q3): A DEFINIR

Sin diseño en esta spec. Hechos: las clases online "llevan a un Moodle aparte"; no se modela enlace en la plataforma; hará falta "algún tipo de acceso a la plataforma o Moodle desde la comisión". Consecuencias en el diseño actual: (a) ninguna columna `meeting_url` (ni DTO ni error); (b) la UI de alumno/docente muestra la franja ONLINE como "En línea" sin enlace; (c) el punto de extensión natural, cuando se defina, es un campo/estructura **por comisión** (criterio D-MOD-4, abierto).
Decidido (5-nov): C5, Moodle diferido, sin links por ahora (se mantiene sin `meeting_url` ni enlace en la UI).

## 10. Preguntas abiertas (con recomendación)

| # | Pregunta | Recomendación |
|---|---|---|
| 1 | La decisión NOT dice "tres eventos" pero #530 oculta **cuatro** (`ACCOUNT_CREATED, GRADE_POSTED, INVOICE_GENERATED, EXAM_BOARD_REGISTERED`). ¿Confirmás los cuatro? | Sí: ninguno tiene emisor (`UserPreferenceEventResolver.java:15-18`). |
| 2 | Híbrida con cupo > aula: ¿cómo se muestra la advertencia (D-MOD-13)? | `warnings` en `CycleSectionResponse` (P2.8) y pill amarillo en el paso 3; sin bloqueo. |
| 3 | Disparador de Q5: ¿botón explícito + re-sincronizar al enviar (P3), o automático al abrir el borrador? | Botón explícito + re-sync al enviar: evita cambios silenciosos de comisiones ya cargadas. |
| 4 | CFG: ¿se activa ya la validación de grilla (P8.5), que rechaza horarios "sueltos" en altas y ediciones? | Activarla en un PR aparte tras P8 y tras actualizar fixtures; hoy el selector del front ya la induce. **Decidido (5-nov): C2, validación opcional por instituto.** |
| 5 | Recreos por defecto: propuesta actual = 15 min cada 3 módulos (constantes del front). ¿Quedan o los fija el instituto por turno con horario? | Quedar como default global; si hace falta por turno, ampliar `schedule_grid_config` en otra iteración. **Decidido (5-nov): C3, no hay recreos; pregunta cerrada.** |
| 6 | Nombre del calendario (D-L3-17 "a confirmar"): ¿"Horarios del período" (nuevo) y "Disponibilidad de aula y horario" (existente)? | Sí, dos pantallas con nombres distintos y enlace cruzado. **Decidido (5-nov): C1, "Calendario de horarios".** |
| 7 | ¿El Administrativo también ve P5/P6? (CAL-05 pide ruta para Administrativo) | Sí, como en la matriz de P5. |
| 8 | Notificar al Director/preceptor cuando se pide o resuelve un cambio de horario (carreras y cursos) | Fuera de este alcance; cubrir con OFB-05/D-L3-11. |
| 9 | Franjas online de HYBRID: ¿cuentan para "turno" y grilla igual que las presenciales? | Sí: `SectionShiftSlotGuard` ya corre para todas las franjas. |
