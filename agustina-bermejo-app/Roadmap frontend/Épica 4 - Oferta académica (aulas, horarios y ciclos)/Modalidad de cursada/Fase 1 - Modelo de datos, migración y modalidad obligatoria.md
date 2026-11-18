---
proyecto: agustina-bermejo-app
tipo: fase
estado: spec escrita
plan: "[[Plan de implementación - Modalidad de cursada]]"
---

# Fase 1 — Modelo de datos, migración y modalidad obligatoria

## 1. Depende de
Nada previo. Deja sin resolver: las reglas por modalidad (Fase 2), toda la UI (Fase 3), horarios de alumno/docente (Fase 4). Tras esta fase la base permite franjas online pero **el servicio todavía exige aula** (la política llega en 2a): por eso el DDL se mergea junto con el cambio mínimo de servicio indicado en 4.

## 2. Flujos (funcional)
- Dirección/administrativo crea o edita una carrera/curso: **la modalidad es obligatoria**; sin ella, error claro.
- Al abrir un ciclo, el ciclo queda "congelado" con la modalidad que tenía la carrera/curso ese día.
- Los datos existentes sin modalidad pasan a Presencial.

Criterios de aceptación:
- Dado un POST de carrera/curso sin `teachingMode`, entonces 400 con código `TEACHING_MODE_REQUIRED` (campo `teachingMode`).
- Dado un PUT de carrera con `teachingMode: null` explícito, entonces 400 `TEACHING_MODE_REQUIRED`; con el campo ausente, no cambia.
- Dado un ciclo nuevo de una carrera HYBRID, entonces `cycle.teachingMode = HYBRID`; si luego la carrera pasa a ONLINE, el ciclo sigue HYBRID.
- Dada la base con carreras/cursos `teaching_mode` NULL, tras migrar todos son `IN_PERSON` y la columna es `NOT NULL`.
- Dadas franjas existentes, tras migrar todas tienen `delivery = IN_PERSON` y su aula intacta.

## 3. Patrón de diseño
- **Value Object enum** `SlotDelivery` (IN_PERSON, ONLINE) en `academicstructure/entity`, junto a `TeachingMode`. No hay patrón GoF acá: es modelado de datos directo; el Strategy llega en la Fase 2.
- **Snapshot** (copia inmutable de un valor de otra entidad al crear) para `academic_offering_cycle.teaching_mode`: evita que cambiar la carrera reescriba ciclos existentes.

## 4. Entidades / DTOs
- `SectionScheduleSlot`: `+ @Enumerated(STRING) @Column(name="delivery", nullable=false) SlotDelivery delivery = IN_PERSON`; `classroom` pasa a `optional = true`, `@JoinColumn(nullable = true)`. `ProposedSlot` (`@Embeddable`, `ProposedSlot.java:24`) igual: `delivery` + aula nullable.
- `SubjectSection` y `CourseSubjectSection`: `+ @Column(name="meeting_url", length=500) String meetingUrl`.
- `AcademicOfferingCycle`: `+ teachingMode` (`@Column(nullable=false, updatable=false)`), asignado en `CreateAcademicOfferingCycleService` desde `program`/`course`.
- `CreateProgramRequest`, `CreateCourseRequest`: `@NotNull TeachingMode teachingMode` (y se ajustan los constructores de conveniencia). `UpdateProgramRequest` (`Optional<TeachingMode>`) y `UpdateCourseRequest`: rechazar presente-con-null. Error `TeachingModeRequiredException` → `TEACHING_MODE_REQUIRED` (400), mismo estilo que otras excepciones de academicstructure.
- Respuestas: `CycleSectionResponse` y detalle de ciclo agregan `delivery`, `meetingUrl`, `teachingMode`. `ScheduleSlotRequest` agrega `SlotDelivery delivery` **opcional** (null ⇒ IN_PERSON) y `classroomId` deja de ser `@NotNull` (la exigencia pasa al servicio, Fase 2). Así el DTO sigue deserializando clientes viejos.

## 5. Servicios
Cambio mínimo en este PR: `CreateCycleSectionService.saveSubjectSlots/saveCourseSlots` copian `delivery` y toleran `classroom` nulo **solo si** delivery=ONLINE (hasta que la política de 2a lo reemplace); `CreateAcademicOfferingCycleService` hace el snapshot. `lockRequestedClassrooms` filtra nulos (`CreateCycleSectionService.java:~58`).

## 6. Repositorios / excepciones
- `SectionScheduleSlotRepository.findOccupyingSlots`: agregar `classroom is not null` (franjas online no ocupan aula). Verificar con test.
- Nueva `TeachingModeRequiredException`.

## 7. Migración — `V175__teaching_mode_required_and_slot_delivery.sql` (reconfirmar número contra `origin/develop` y `origin/master`)
```sql
update program set teaching_mode = 'IN_PERSON' where teaching_mode is null;
update course  set teaching_mode = 'IN_PERSON' where teaching_mode is null;
alter table program alter column teaching_mode set not null;
alter table course  alter column teaching_mode set not null;

alter table section_schedule_slot add column delivery varchar(10) not null default 'IN_PERSON';
alter table section_schedule_slot alter column classroom_id drop not null;
alter table section_schedule_slot add constraint chk_slot_delivery_classroom check (
  (delivery = 'IN_PERSON' and classroom_id is not null) or
  (delivery = 'ONLINE'    and classroom_id is null));
alter table subject_section add column meeting_url varchar(500);
alter table course_section  add column meeting_url varchar(500);

alter table academic_offering_cycle add column teaching_mode varchar(20);
update academic_offering_cycle c set teaching_mode =
  coalesce((select p.teaching_mode from program p where p.id = c.program_id),
           (select co.teaching_mode from course co where co.id = c.course_id));
alter table academic_offering_cycle alter column teaching_mode set not null;
-- tabla de ProposedSlot (@ElementCollection de SectionModificationProposal): agregar delivery y classroom_id nullable + mismo CHECK (verificar nombre de tabla en la migración que la creó)
```
(Nombres de tablas `program`, `course`, `academic_offering_cycle`: confirmar con `\d` antes de escribir; `V62` y `V64` son las migraciones de origen.)

**Backfill → IN_PERSON, justificación:** (a) hoy toda franja existente exige aula (`classroom_id not null` en V62) y toda comisión se piensa con aula: el sistema se modeló presencial; (b) el valor NULL no activa ninguna rama online (las consultas de `enrollment` solo filtran `= ONLINE`), así que elegir IN_PERSON preserva el comportamiento actual byte a byte; (c) elegir ONLINE o HYBRID cambiaría el filtro de "solo online" de facturación sin dato que lo respalde; (d) memoria del proyecto: no hay datos productivos (todo local/demo), el riesgo real es nulo. Alternativa descartada: dejar NULL y exigirlo solo al crear (deja datos sin regla).

## 8. Tests
- Unit/MockMvc: crear carrera y curso sin modalidad → 400 `TEACHING_MODE_REQUIRED`; PUT con null → 400; PUT sin campo → sin cambios. Test que **falla sin el cambio**: crear sin modalidad hoy devuelve 201.
- IT (Testcontainers, migración): cargar filas con NULL previas a V175 vía `flyway.target(174)` y validar backfill, NOT NULL y CHECK (insertar IN_PERSON sin aula debe fallar; ONLINE con aula debe fallar).
- IT: snapshot del ciclo; cambiar la carrera después no cambia el ciclo.
- IT/unit: `findOccupyingSlots` ignora franjas online.
- Contrato: regenerar `contracts/openapi.json`; diff esperado = solo los campos aditivos del plan; si aparece nulabilidad de respuesta, ver Q8.
- Fixtures: actualizar los 6 archivos Java con `new Create*Request`, los ~20 features Karate y los Bruno de `/programs` y `/courses` (agregar `teachingMode`); `CycleTestFixtures`.
- Guardarraíles: `architecture/`, `billing/catalog/`, `billing/invoice/domain/` con `-Darchunit.freeze.store.default.allowStoreUpdate=false` (lecciones H-J). `ModularityTest`: el enum nuevo queda en `academicstructure`; `enrollment` no lo importa nuevo.

## 9. Verificación
Compilar; tests focalizados + ArchitectureTest/QualityRulesTest/ModularityTest; `git diff contracts/openapi.json`; levantar con perfil local y verificar que Flyway migra la base demo.

Preguntas abiertas que tocan esta fase: Q5 (re-snapshot de ciclo en borrador), Q8.
