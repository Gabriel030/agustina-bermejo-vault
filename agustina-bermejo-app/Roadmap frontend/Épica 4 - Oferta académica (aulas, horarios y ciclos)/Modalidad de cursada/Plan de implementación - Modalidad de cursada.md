---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: spec escrita (4-nov-2026); decisiones de Gabriel registradas el 4-nov (Q2, Q4, Q6, Q8 y D-MOD-8 a 16)
epica: "[[Épica 4 - Oferta académica (aulas, horarios y ciclos)]]"
---

# Plan de implementación — Modalidad (presencial / online / híbrida) y requisitos de aula y horarios

## Método

Feature grande (cambia el modelo de franjas, 4 flujos de validación, 6+ pantallas, seed y suites de contrato). Se parte en **4 fases autocontenidas**: un agente implementa leyendo solo su fase + este plan (convenciones y decisiones). Ordenadas por dependencia real.

## Qué resuelve (resumen funcional)

La modalidad se define en la **carrera/curso** (`Program.teachingMode`, `Course.teachingMode`) y la comisión la **hereda**. Qué exige cada modalidad:

| Modalidad | Franjas (días y horarios) | Aula | Cupo vs capacidad del aula | Enlace de clase |
|---|---|---|---|---|
| IN_PERSON | obligatorias (≥1) | obligatoria en cada franja | se valida | no admite |
| ONLINE | obligatorias (≥1; hay clases en vivo) | nunca | nunca se valida | opcional |
| HYBRID | obligatorias (≥1); cada franja es presencial u online | solo las presenciales; ≥1 presencial | solo ADVIERTE (D-MOD-13); en IN_PERSON bloquea | opcional |

Sin franjas completas no se crea ni se activa la comisión.

## Tabla de fases

| # | Fase | Contenido | Tamaño est. |
|---|---|---|---|
| 1 | [[Fase 1 - Modelo de datos, migración y modalidad obligatoria]] | Migración Flyway, `SlotDelivery`, enlace, snapshot en ciclo, `teachingMode` obligatorio, backfill | 1 PR, ~70k |
| 2 | [[Fase 2 - Reglas de validación en servicio]] | Política por modalidad, creación, aprobación de ciclo, pedido de cambio (carrera), PUT con cupo vs aula, pedido de cambio para CURSO | 2 PR (2a ~90k, 2b ~70k) |
| 3 | [[Fase 3 - Frontend de modalidad]] | Mockups + formularios carrera/curso, paso 3, editar comisión, bandeja y detalle | 3 PR (mockups aparte) |
| 4 | [[Fase 4 - Horarios de alumno y docente, asistencia, seed y suites]] | Horarios derivados de franjas, clase online en asistencia, seed/demo/Karate/Bruno | 2 PR |
| 5 | [[Fase 5 - Turno, identificador y horarios por módulos]] | Turno estructurado, identificador de comisión, grilla de módulos híbrida, endpoints y UI de disponibilidad | 4 PR (5a ya en curso) |

Orden de PRs: 1 → 2a → 2b → (mockups ux-advisor en paralelo desde ya) → 3a (formularios carrera/curso) → 3b (paso 3 + editar comisión) → 4a (lectura alumno/docente + asistencia) → 4b (seed/suites si no se absorbió antes). Fase 5 (ver su nota): 5a (en curso, independiente) → 5c tras Fase 1 → 5b tras resolver quién configura la grilla → 5d tras mockup de disponibilidad aprobado; 5d precede o se fusiona con 3b en lo que toca selección de aula/horario. Total estimado: 13-14 PR, ~1.05-1.15M tokens con revisiones (Fase 5 suma ~350k). Fase 1 y 2a son las críticas para el contrato.

**Regla de corte**: cada PR deja la suite en verde por sí mismo. Como `teachingMode` pasa a `@NotNull`, **los fixtures de Karate/Bruno/tests que crean carreras o cursos se actualizan en el mismo PR de Fase 1** (son ~6 archivos Java con `new Create…Request`, ~20 features Karate y ~48 archivos Bruno que tocan `/programs` o `/courses`).

## Convenciones compartidas

- Identificadores en inglés, sin comentarios, nombres de test en inglés (CLAUDE.md del repo). Mensajes al usuario en castellano.
- Rama base `develop`; PR con `--base develop`. Migración: **mirar `origin/develop` y `origin/master`** antes de numerar. Verificado el 4-nov: último en `origin/develop` = `V174__term_enrollment_window_not_null.sql`; `origin/master` termina en `V110` (rezagada; Flyway exige crecientes, así que el siguiente es **V175** si nadie más migra antes: reconfirmar al empezar).
- Validación **en servicio y DTO autovalidante** (`SelfValidatingRequest`, ver `UpdateSectionRequest`); no se agregan anotaciones que cambien el esquema OpenAPI más allá de lo listado en "Contrato".
- Códigos de error estables en `SCREAMING_SNAKE_CASE`, registrados en `docs/api/error-catalog.md` (hay test que lo exige) y con entrada en el catálogo de errores del front.
- Locks: se respeta el orden `classroomRepository.lockAllByIdOrdered(...)`; los ids se filtran de nulos (franjas online no tienen aula).
- Autorización: sin cambios en `authorization-matrix.csv` salvo Fase 2b (endpoints nuevos de curso).

## Decisiones de diseño (D-MOD)

| ID | Decisión | Motivo |
|---|---|---|
| D-MOD-1 | Modalidad vive en Program/Course, **obligatoria** (`NOT NULL`) | Decisión de Gabriel 4-nov |
| D-MOD-2 | La comisión **no guarda** su modalidad; el ciclo guarda un **snapshot inmutable** (`academic_offering_cycle.teaching_mode`) copiado de la carrera/curso al crear el ciclo | Cambiar la modalidad de la carrera no reescribe la historia de ciclos ya armados/aprobados; las reglas siempre se evalúan contra el snapshot |
| D-MOD-3 | Cada franja tiene `delivery` (`IN_PERSON`/`ONLINE`); `classroom_id` pasa a nullable con CHECK por delivery | Una sola tabla, sin duplicar la lógica de conflictos por aula (las online no ocupan aula) |
| D-MOD-4 | Enlace de clase **por comisión** (`meeting_url`), no por franja | Una comisión online suele usar una sala fija; por franja es sobre-diseño (ver Q3) |
| D-MOD-5 | Cambiar el enlace NO pasa por aprobación del director (no es aula ni horario); se edita en el PUT de la comisión | El flujo de aprobación existente protege el uso de aulas |
| D-MOD-6 | Patrón Strategy: una regla por modalidad (`ScheduleRuleByMode`) detrás de una política `SectionSchedulePolicy` usada por crear, aprobar, pedido de cambio y PUT | Hoy la lógica de aula vive duplicada en 3 sitios (`CreateCycleSectionService`, `SectionModificationRequester`, `SectionModificationApprover`); se centraliza |
| D-MOD-7 | Backfill de `teachingMode` NULL → `IN_PERSON` | Ver Fase 1 |
| D-MOD-8 | Turno estructurado `MORNING/AFTERNOON/EVENING` por comisión, rango por instituto (defaults 08:00–12:30, 13:30–18:00, 18:30–22:30), configurable por el DIRECTOR, sin solapes; una comisión = un turno, independiente de las franjas, que deben caer dentro del rango; nunca dentro del identificador | Decisión de Gabriel 4-nov |
| D-MOD-9 | Identificador `<código materia>-<período>-<correlativo>` generado, solo lectura, único por instituto (restricción en base + concurrencia); `name` se conserva sin cambio de contrato | Decisión de Gabriel 4-nov |
| D-MOD-10 | Horarios híbridos: el dato sigue siendo inicio/fin (V62 y `findOccupyingSlots` intactos); carreras = grilla de módulos como regla de validación (40 min configurable, recreos configurables, materia mín. 2 h, franja = módulos contiguos); cursos = paso de 15 min sin mínimo; horarios existentes se validan y se listan los que no encajan, sin reescribir | Decisión de Gabriel 4-nov |
| D-MOD-11 | Endpoints: ampliar `GET /terms/{id}/classrooms/availability` (capacidad, ocupante, solape) + endpoint nuevo de ocupación por aula/día (comisión, código, tipo, fechas del período) | Decisión de Gabriel 4-nov |
| D-MOD-12 | UI de selección: buscador de aula como base + línea de tiempo del día en escritorio | Decisión de Gabriel 4-nov |
| D-MOD-13 | Q4 resuelta: cupo vs aula **bloquea en presencial y solo advierte en híbrida** | Decisión de Gabriel 4-nov |
| D-MOD-15 | Q2 resuelta: comisiones existentes sin franjas (o presenciales sin aula) se marcan **incompletas**; se bloquea su reactivación y la aprobación del ciclo hasta completarlas; se listan para el preceptor/director | Decisión de Gabriel 4-nov |
| D-MOD-16 | Q6 resuelta: el alta de comisión fuera de ciclo (`CreateSectionRequest`) recibe la **misma política** que los demás caminos (una sola regla; el seed demo se adapta) | Decisión de Gabriel 4-nov |
| D-MOD-14 | Q8 resuelta: la etiqueta `contract-break-approved` por nulabilidad de `classroomId` **NO está autorizada**; se pide por PR solo si la verificación de contrato lo exige | Decisión de Gabriel 4-nov |

## Contrato OpenAPI (qué cambia)

Aditivo (no requiere `contract-break-approved`):
- `ScheduleSlotRequest`: nuevo campo opcional `delivery` (default `IN_PERSON` si falta, para clientes viejos).
- `CreateCycleSectionRequest`, `UpdateSectionRequest`: nuevo campo opcional `meetingUrl`.
- Respuestas de comisión y de ciclo: nuevos campos `delivery` (por franja) y `meetingUrl`, `teachingMode` (en el ciclo).
- Respuestas de horario de alumno/docente: nuevo array `slots` (Fase 4); `schedule` (texto legado) se mantiene.

**Potencialmente breaking (decidir con Gabriel, pregunta Q8):**
- `ScheduleSlotRequest.classroomId` pasa de requerido a opcional (aflojar un request es compatible).
- En respuestas, `classroomId`/`classroomName` de una franja pasan a poder ser `null`. Esto es un cambio de nulabilidad de respuesta: probablemente lo marque la verificación de contrato y requiera `contract-break-approved`. Alternativa sin ruptura: devolver `classroomName: null` solo cuando `delivery=ONLINE` y documentarlo (los clientes actuales nunca ven franjas online porque hoy no existen). **Decidido 4-nov (D-MOD-14): la etiqueta NO está autorizada.** Se implementa por defecto la alternativa sin ruptura; si la verificación de contrato igual la exige, se pide por PR a Gabriel.
- `CreateProgramRequest.teachingMode` / `CreateCourseRequest.teachingMode` pasan a `@NotNull`. Verificado en `contracts/openapi.json` (~l.2591 y ~l.3056): el esquema **ya declara `teachingMode` requerido** en los requests de crear carrera/curso, así que el contrato publicado no cambia; cambia el comportamiento real (hoy aceptan null). Los `Update*` siguen aceptándolo ausente (no cambiar) pero **rechazan limpiarlo** (`null` explícito → 400).

## Códigos de error nuevos (resumen; detalle en Fase 2)

`SECTION_SLOTS_REQUIRED`, `SLOT_CLASSROOM_REQUIRED`, `SLOT_CLASSROOM_NOT_ALLOWED`, `SLOT_DELIVERY_NOT_ALLOWED_FOR_MODE`, `HYBRID_REQUIRES_IN_PERSON_SLOT`, `SECTION_SLOTS_OVERLAP`, `MEETING_URL_NOT_ALLOWED_FOR_MODE`, `MEETING_URL_INVALID`, `CYCLE_HAS_INCOMPLETE_SECTIONS`, `TEACHING_MODE_REQUIRED`. Existentes que se reutilizan: `SECTION_CAPACITY_EXCEEDS_CLASSROOM`, `SECTION_SCHEDULE_CONFLICT`, `SECTION_MODIFICATION_ALREADY_PENDING`.

## Diagrama cross-fase (datos)

```
Program / Course ──teaching_mode NOT NULL──┐
                                           ▼ (snapshot al crear)
AcademicOfferingCycle.teaching_mode NOT NULL
        │ 1..n
        ▼
SubjectSection / CourseSubjectSection ── meeting_url (null)
        │ 1..n
        ▼
SectionScheduleSlot(delivery, classroom_id null si ONLINE, día, inicio, fin)
        ▲ espejo
ProposedSlot (pedido de cambio) ── delivery, classroom null
```

## Riesgos (transversales)

1. **Romper suites por `@NotNull`** → mitigado con el corte del PR 1 (fixtures en el mismo PR).
2. **Camino de alta de comisión fuera de ciclo**: existe `CreateSectionRequest` (`SubjectSectionService`, `schedule` texto, sin franjas) usado por el seed demo y probablemente por Karate. Esas comisiones nunca pasan por la política. Pregunta Q6.
3. **Comisiones activas sin franjas** (hoy permitido: `slots: []` en Karate y activación sin chequeo): no se las puede validar retroactivamente sin afectar a inscriptos. Pregunta Q2.
4. **Nulos en locks/consultas por aula**: `lockAllByIdOrdered` y `findOccupyingSlots` con `classroom_id` null. Test de concurrencia obligatorio (Fase 2a).
5. **`ONLINE` ya se usa en facturación/inscripción**: `findIdsOfOnlineOnlyEnrollments` en `CourseEnrollmentRepository.java:42` y `ProgramEnrollmentRepository.java:20` filtran por `teachingMode = ONLINE`. El backfill a IN_PERSON solo toca valores NULL, así que no cambia el comportamiento de esas consultas; **pero** un HYBRID no cuenta como "solo online" (comportamiento actual, a confirmar con Gabriel, Q9).
6. **Cambio de modalidad de una carrera con ciclos vivos** → resuelto por snapshot (D-MOD-2); el front debe avisar "solo afecta ciclos nuevos".
7. **PR #448**: el pedido dice "pedidos de cambio de aula/horario (#448)"; verificado que #448 en git es `feat/h5-me-course-section-enrollments-backend` (inscripciones del alumno), no el pedido de cambio. El flujo real es `POST /subject-sections/{id}/modification-request` (`SectionModificationRequester`, `SectionModificationApprover`). Se trabajó sobre el código, no sobre el número.

## Preguntas abiertas para Gabriel

Ver también la lista al pie de cada fase. Consolidadas:

- **Q1** Clase online sin enlace: ¿se puede activar la comisión sin `meetingUrl`? (Recomendado: sí, es opcional por decisión; el alumno ve "Enlace a confirmar" y el docente un aviso; se evalúa recordatorio al docente antes de la primera clase.)
- **Q2** (**DECIDIDA D-MOD-15**: marcarlas incompletas, bloquear su reactivación y la aprobación del ciclo hasta completarlas, y listarlas) Comisiones existentes sin franjas (o presenciales sin aula): ¿se marcan "incompletas" y se bloquea volver a activarlas/aprobar su ciclo (recomendado), o se les concede excepción permanente?
- **Q3** Enlace por comisión (recomendado) o por franja.
- **Q4** (**DECIDIDA D-MOD-13**: bloquea en presencial, advierte en híbrida) Híbrida: ¿el cupo se valida contra el aula (recomendado, conservador) o no?
- **Q5** Modalidad de comisiones ya iniciadas / ciclos aprobados: el snapshot las congela (recomendado). ¿Se permite además cambiar la modalidad de un ciclo aún en borrador? (Recomendado: sí, re-snapshot al volver a editar en BORRADOR.)
- **Q6** (**DECIDIDA D-MOD-16**: misma política para todo camino de alta; el seed se adapta) Alta de comisión fuera de ciclo (`CreateSectionRequest`): ¿se prohíbe (todo pasa por ciclo) o se le aplica la misma política?
- **Q7** Comisiones de CURSO: ¿alcanza con crear `modification-request` espejo (Fase 2b) o se permite al preceptor editar franjas directo sin aprobación en cursos?
- **Q8** (**DECIDIDA D-MOD-14**: NO autorizada, se pide por PR si hace falta) ¿Se aprueba `contract-break-approved` por la nulabilidad de `classroomId/classroomName` en respuestas?
- **Q9** Híbrida en facturación/inscripción: ¿los alumnos de una carrera híbrida se tratan como presenciales (hoy sí, porque solo ONLINE se filtra)?
- **Q10** ¿Conflicto de docente (mismo docente en dos comisiones solapadas, también online)? Hoy no existe validación; fuera de alcance salvo que se pida.
- **Q11** Asistencia online: ¿manual por el docente (recomendado, igual que hoy) o se espera integración con la plataforma de videollamada (fuera de alcance)?

## Definition of Ready (resumen; detalle en cada fase)

Cruzado contra el código real el 4-nov (ver "Contexto verificado" por fase). No se encontró contradicción con las D-xxx de facturación (la feature no toca billing salvo Q9). Estado al 4-nov: **decididas** Q2, Q4, Q6 y Q8; **abiertas** Q1, Q3, Q5, Q7, Q9, Q10, Q11 y las de la Fase 5 (rangos de turno por instituto, quién configura la grilla de módulos).

### Qué queda desbloqueado
- **Desbloqueados**: Fase 1 (sin Q pendiente que la frene; fixtures en el mismo PR, sin etiqueta de contrato), 5a (en curso), 5c (tras Fase 1).
- **2a**: desbloqueada (Q2, Q4, Q6 decididas): política única en todo camino de alta, bloqueo de reactivación/aprobación para comisiones incompletas y listado de incompletas; el seed se adapta.
- **2b**: espera Q7. **5b**: espera quién configura la grilla de módulos.
- **Dependen de mockup aprobado**: 3a/3b (editar comisión v2 ya aprobado; selección de aula/horario espera "Disponibilidad de aula y horario", en rehacer) y 5d.

## Fase 5 (resumen)
Turno, identificador, horarios híbridos y UI de disponibilidad: detalle en [[Fase 5 - Turno, identificador y horarios por módulos]]. Los validadores de Fase 2 suman la regla "franja dentro del turno" y, con 5b, la grilla; el modelo de datos suma `shift` y `code` en ambas comisiones (D-MOD-8/9).
