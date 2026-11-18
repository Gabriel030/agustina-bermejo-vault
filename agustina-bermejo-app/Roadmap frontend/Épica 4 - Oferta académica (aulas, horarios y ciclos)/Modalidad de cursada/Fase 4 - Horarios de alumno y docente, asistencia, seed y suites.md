---
proyecto: agustina-bermejo-app
tipo: fase
estado: spec escrita
plan: "[[Plan de implementación - Modalidad de cursada]]"
---

# Fase 4 — Horarios de alumno y docente, asistencia, seed y suites

## 1. Depende de
Fases 1 y 2a (datos y reglas). Puede ir en paralelo a la Fase 3. Cierra: el hecho de que alumno y docente hoy ven el **texto legado** `schedule`, no las franjas.

## 2. Contexto verificado
- `SectionEnrollmentResponse.java:45` y `CourseSectionEnrollmentView` exponen `getSchedule()` (String legado). `SectionScheduleFinder.findProgramSectionSlots` (api del módulo) devuelve `SectionSlotView(dayOfWeek, start, end, classroomName)` y solo lo usa `SectionFinalCallCreator` (mesas de examen).
- `ClassSession` ya tiene `classroom` (String), `start_time`, `end_time`, y **ningún código lo escribe** (grep de `setClassroom` solo encuentra slots y `ExamBoard`). La asistencia es por clase/fecha (`class_date`), manual por el docente.
- `DemoEducationalSeedRunner.java:168-179,251` crea comisiones con `schedule` texto, sin franjas ni aula, y cursos sin pasar por ciclo.
- Karate: `estructura-academica/ciclos.feature` usa `slots: []` y aula (l.36-190); ~20 features crean `/programs` o `/courses`. Bruno: ~48 archivos tocan `/programs` o `/courses`.

## 3. Flujos y criterios
- El alumno ve en "Mi materia"/"Mis inscripciones" sus franjas como "Lun 18:00-20:00 · Aula 3" o "Lun 18:00-20:00 · En línea" (+ botón "Unirse" si hay `meetingUrl` y la modalidad no es presencial); sin enlace: "Enlace a confirmar" (Q1).
- El docente ve lo mismo en "Mis comisiones" y puede copiar el enlace.
- Asistencia: al abrir/crear una `ClassSession` el sistema completa `delivery` y `classroom` desde la franja del día (por día de semana de `classDate`); una clase online queda sin aula. Dado una clase online, entonces no se exige aula ni se bloquea tomar asistencia; Dado una clase presencial de comisión híbrida, entonces muestra el aula. Si no hay franja ese día (clase extra), `delivery` queda null y se muestra sin aula.
- Compatibilidad: `schedule` legado se mantiene en las respuestas; se agrega `slots[]` (aditivo). El front prefiere `slots` y cae al texto si está vacío.

## 4. Patrón de diseño
**Read model / Query Object** en el módulo dueño de las franjas: `SectionScheduleFinder` (ya existe, `api` de academicstructure) se amplía con `findCourseSectionSlots` y devuelve `SectionSlotView` + `delivery` y `meetingUrl`; los módulos `enrollment` y `attendance` lo consumen vía la interfaz nombrada `api` (regla ADR 0002), sin tocar el repositorio de franjas. Reutiliza tal cual el patrón de `SectionFinalCallCreator`.

## 5. Diseño técnico
- `SectionSlotView(dayOfWeek, startTime, endTime, classroomName)` pasa a incluir `SlotDelivery delivery` y `classroomName` nullable (constructor viejo conservado para `SectionFinalCallCreator`). Las mesas de examen (`SectionFinalCallCreator.slotFor`) deben ignorar franjas online al elegir aula; test dedicado.
- DTOs de lectura del alumno y docente: `+ List<SlotView> slots`, `+ String meetingUrl`.
- `ClassSession`: `+ delivery` (nullable) con migración `V177` (reconfirmar número); `ClassSessionUpserter.newProgramSession/newCourseSession` completan desde la franja (fuera de `@Transactional` extra: misma transacción).
- Observabilidad: log INFO al crear sesión sin franja para su fecha ("clase fuera de horario"); log WARN en aprobación de ciclo con comisiones incompletas (ids). Soporte puede diagnosticar con el código `CYCLE_HAS_INCOMPLETE_SECTIONS` y el log; no se agregan métricas nuevas.

## 6. Seed / demo / suites (archivos)
- `DemoEducationalSeedRunner.java`: carreras/cursos con `teachingMode` (una de cada modalidad: Karate presencial, una online, una híbrida), comisiones por el camino de ciclo con franjas y aula según modalidad; conservar `schedule` legado solo si Q6 lo mantiene.
- Karate: `ciclos.feature` + nuevos escenarios (online sin aula crea y activa; híbrida sin presencial falla; presencial sin aula falla; aprobar ciclo con comisión incompleta falla; cupo gigante online OK); los ~20 features que crean carrera/curso agregan `teachingMode`; `solicitar-alta-carrera.feature` y `catalogo/carreras.feature` ya lo mencionan (revisar).
- Bruno (`qa/bruno`): ~48 requests de `/programs`/`/courses` con `teachingMode`; carpeta nueva de colección "Modalidad".
- Tests Java: `CycleTestFixtures` (builders por modalidad), los 6 con `new Create*Request`, `SectionScheduleFinderTest`, `ClassroomDeactivatorTest` (¿desactivar un aula usada solo por franjas online? no aplica; test de que franjas online no cuentan como uso), `SectionFinalCallCreatorTest`, `CashPaymentRegistrationIT` (usa TeachingMode).
- `docs/api/error-catalog.md`, `contracts/openapi.json`, `authorization-matrix.csv` (2b).
- Frontend: tests de `AlumnoMateriaDetalle`, `AcademicoTab` si muestran `schedule`.

## 7. Tests (casos concretos)
Finder devuelve franja online con `classroomName` null; `SectionFinalCallCreator` con comisión mixta elige solo franja presencial; ClassSession online sin aula; clase fuera de horario sin delivery; respuesta de alumno incluye `slots` y mantiene `schedule`; seed demo arranca y respeta la política (IT de arranque del runner si existe).

## 8. Verificación
Tests focalizados + guardarraíles (carpetas `architecture/`, `billing/catalog/`, `billing/invoice/domain/`); correr el seed demo local y revisar a mano las tres modalidades en las pantallas de alumno y docente.

## 9. Corte de PRs
4a lectura alumno/docente + ClassSession (~80k); 4b seed + Karate + Bruno (~60k; el grueso de fixtures de carrera/curso ya se absorbe en el PR de Fase 1).

Preguntas abiertas: Q1, Q6, Q10, Q11.
