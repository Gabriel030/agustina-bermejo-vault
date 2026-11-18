---
proyecto: agustina-bermejo-app
tipo: fase
estado: spec escrita
plan: "[[Plan de implementación - Modalidad de cursada]]"
---

# Fase 2 — Reglas de validación en servicio

## 1. Depende de
[[Fase 1 - Modelo de datos, migración y modalidad obligatoria]] (columnas, snapshot de ciclo). Completa lo que Fase 1 dejó provisorio (aula nullable solo para ONLINE). Deja sin resolver: UI (Fase 3) y lecturas de alumno/docente (Fase 4).

Se divide en **2a** (crear, aprobar, pedido de cambio de carrera, PUT) y **2b** (pedido de cambio para CURSOS).

## 2. Flujos (funcional)
- **Crear comisión (paso 3 de Nuevo ciclo)**: el sistema aplica las reglas de la modalidad del ciclo. Presencial: al menos una franja, todas con aula, cupo ≤ capacidad del aula. Online: al menos una franja, ninguna con aula, sin chequeo de cupo, enlace opcional. Híbrida: al menos una franja; cada una marcada presencial/online; presenciales con aula, online sin; al menos una presencial.
- **Aprobar ciclo (Director)**: antes de activar se re-validan todas las comisiones (conflictos de aula solo de franjas presenciales; completitud). Si alguna está incompleta, no se aprueba y se informa cuáles.
- **Pedido de cambio de aula/horario**: las franjas propuestas pasan por las mismas reglas; la aprobación las revalida.
- **Editar comisión (PUT)**: cambiar el cupo se valida contra el aula más chica de sus franjas presenciales (si la modalidad lo exige); cambiar el enlace es inmediato.

Criterios (Dado/Cuando/Entonces), por modalidad M y operación:
1. IN_PERSON, franja sin aula → 400 `SLOT_CLASSROOM_REQUIRED`.
2. IN_PERSON, franja `delivery=ONLINE` → 400 `SLOT_DELIVERY_NOT_ALLOWED_FOR_MODE`.
3. ONLINE, franja con `classroomId` → 400 `SLOT_CLASSROOM_NOT_ALLOWED`; franja `IN_PERSON` → `SLOT_DELIVERY_NOT_ALLOWED_FOR_MODE`; cupo 10.000 sin aula → OK (nunca se compara con capacidad).
4. HYBRID sin ninguna franja presencial → 400 `HYBRID_REQUIRES_IN_PERSON_SLOT`; presencial sin aula → `SLOT_CLASSROOM_REQUIRED`; online con aula → `SLOT_CLASSROOM_NOT_ALLOWED`.
5. Cualquier modalidad sin franjas (`slots` null o vacío) → 400 `SECTION_SLOTS_REQUIRED` al crear y al pedir cambio con `slots` presente pero vacío.
6. `meetingUrl` con modalidad IN_PERSON → 400 `MEETING_URL_NOT_ALLOWED_FOR_MODE`; URL no `https` o >500 → `MEETING_URL_INVALID`.
7. Dos franjas de la misma comisión que se solapan en el mismo día (misma aula, o ambas online) → 409 `SECTION_SLOTS_OVERLAP` (hoy `ensureNoOverlapWith` solo mira la misma aula; las online comparten "ninguna aula").
8. Aula ocupada en esa franja presencial → 409 `SECTION_SCHEDULE_CONFLICT` (sin cambios); una franja online nunca genera conflicto de aula.
9. Aprobar ciclo con una comisión sin franjas o presencial sin aula → 409 `CYCLE_HAS_INCOMPLETE_SECTIONS` con la lista de ids; nada se activa (atómico).
10. PUT de cupo 50 en comisión presencial cuya aula tiene 30 → 400 `SECTION_CAPACITY_EXCEEDS_CLASSROOM`; en ONLINE, 200.
11. DIRECTOR no puede `PUT`/`modification-request` (ya lo deniega la matriz; test de regresión).
12. Híbrida: cupo vs capacidad según respuesta a Q4 (por defecto se valida contra las aulas de sus franjas presenciales).

## 3. Patrón de diseño
- **Strategy**: interfaz `ScheduleRuleByMode { void validate(SectionScheduleDraft draft); }` con tres implementaciones `InPersonScheduleRule`, `OnlineScheduleRule`, `HybridScheduleRule`, resueltas por `Map<TeachingMode, ScheduleRuleByMode>` dentro de `SectionSchedulePolicy`. Resuelve que hoy la validación de aula está copiada en `CreateCycleSectionService.availableClassroom`, `SectionModificationRequester` y `SectionModificationApprover`; una regla nueva por modalidad se agrega sin tocar a los tres.
- **Value Object** `SectionScheduleDraft(TeachingMode mode, Integer capacity, List<SlotDraft> slots, String meetingUrl)` inmutable, construido por cada caso de uso (el mismo objeto para crear/pedir/aprobar/PUT).
- Los errores son excepciones de dominio (patrón existente de academicstructure/exception), no `IllegalArgumentException`.
- Naming (memoria del repo): clase de dominio explícito (`SectionSchedulePolicy`, no `Validator`); métodos `requireValidFor…`.

## 4. Contrato
Ver Plan. Request/response ya agregados en Fase 1; esta fase añade solo errores y, en 2b, endpoints nuevos:
`POST /course-sections/{id}/modification-request`, `.../approve`, `.../reject` (espejo de los de `subject-sections`; matriz `authorization-matrix.csv`: PRECEPTOR+ADMINISTRATIVO piden, DIRECTOR aprueba/rechaza, exactamente como `authorization-matrix.csv:367-369`). `SectionModificationProposal` hoy referencia solo `subject_section`; se agrega `course_section_id` con CHECK "exactamente una" (patrón de `chk_schedule_slot_exactly_one_section`, V62).

## 5. Servicios
```java
// SectionSchedulePolicy
void requireValid(SectionScheduleDraft draft)  // delega en la regla del modo; luego solapamiento interno y meetingUrl
Set<Long> physicalClassroomIds(draft)           // para locks y chequeo de conflictos

// CreateCycleSectionService.createSection
cycle = ...; draft = draftFrom(cycle.getTeachingMode(), request)
lockAllByIdOrdered(draft.physicalClassroomIds())     // nulos filtrados, orden estable
policy.requireValid(draft)
for slot in draft.slots where slot.inPerson: classroom.ensureCanHost(capacity) [según modo]; conflictChecker.check...
persist

// ApproveCycleService.approve
incomplete = sections.filter(s -> !policy.isComplete(cycle.mode, slots(s)))
if (!incomplete.isEmpty()) throw CycleHasIncompleteSectionsException(ids)
// luego el chequeo de conflicto existente, solo para slots con aula

// UpdateSection (SubjectSectionService / CourseSubjectSectionService)
si cambia capacity y modo exige aula: min(capacity de aulas presenciales de sus franjas) >= nueva capacidad
si cambia meetingUrl: policy.requireValidMeetingUrl(mode, url)
```
Concurrencia: se mantiene el protocolo vigente (locks de aula ordenados por id antes de leer ocupación). Franjas online no toman lock. La re-validación de aprobación y del approver de modificaciones sigue dentro de la misma transacción (`SectionModificationApprover.replaceSchedule`).

## 6. Repositorios / excepciones
Nuevas (todas en `academicstructure/exception`, 400 salvo indicado): `SectionSlotsRequiredException`, `SlotClassroomRequiredException`, `SlotClassroomNotAllowedException`, `SlotDeliveryNotAllowedForModeException`, `HybridRequiresInPersonSlotException`, `MeetingUrlNotAllowedForModeException`, `MeetingUrlInvalidException`; 409: `SectionSlotsOverlapException`, `CycleHasIncompleteSectionsException`. Registrar en `docs/api/error-catalog.md` y en el catálogo de errores del front (`PreceptorNuevoCiclo.jsx:60` tiene el mapa hoy).
Repo: `SectionModificationProposalRepository.findFirstByCourseSectionIdAndStatus` (2b).

## 7. Migración
2a: ninguna (todo en Fase 1). 2b: `V176__course_section_modification_proposal.sql` — `alter table section_modification_proposal add column course_section_id bigint references course_section(id)`, `subject_section_id` a nullable, CHECK exactamente una. Reconfirmar número al empezar.

## 8. Tests
Unit (`SectionSchedulePolicyTest`): una tabla parametrizada modo × franjas cubriendo cada criterio 1-8 y 12; incluir bordes: franja que termina exactamente cuando empieza otra (no solapa), `slots` null vs vacío, `meetingUrl` `http://`, URL en blanco (se trata como ausente).
Unit por servicio: `CreateCycleSectionServiceTest` (actualizar existentes + casos por modo), `CycleSubmissionAndApprovalServicesTest` (criterio 9, atomicidad: ninguna comisión queda ACTIVE si una falla), `SectionModificationSpecialistsTest` (pedido y aprobación por modo; el approver revalida aunque el pedido fue válido cuando se pidió: caso "el cupo cambió entre pedido y aprobación").
IT concurrencia: `CreateCycleSectionConcurrencyIT` y `SectionModificationConcurrencyIT` ampliados con franjas online mezcladas (sin deadlock, sin NPE en lock, dos comisiones híbridas disputando la misma aula presencial). Test que falla sin el cambio: comisión ONLINE de cupo 500 con aula de 20 hoy devuelve 400.
MockMvc: códigos y status de cada error; DIRECTOR 403 en PUT/pedido; `authorization-matrix.csv` para 2b (test de matriz existente debe pasar).
Karate: `ciclos.feature` — escenarios por modalidad (ver Fase 4).
PIT corre en GitHub; los tests de `SectionSchedulePolicy` deben matar mutantes de límites (`>` vs `>=` en cupo, `isEmpty`).

## 9. Verificación
Compilación + tests focalizados + `architecture/`, `billing/catalog/`, `billing/invoice/domain/` con freeze store en `allowStoreUpdate=false`. Revisar que `docs/api/error-catalog.md` quedó actualizado (hay test). Probar a mano con curl los 3 modos y la aprobación con una comisión incompleta.

Preguntas abiertas: Q1, Q2, Q4, Q6, Q7.
