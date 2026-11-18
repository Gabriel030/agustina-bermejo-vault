# AL-03 Detalle de materia - B producto

Pantalla: `/alumno/mis-carreras/materias/:id`, `frontend/src/features/workspace/pages/AlumnoMateriaDetalle.jsx` (base `origin/develop`). Rol: ALUMNO, usa sobre todo el celular. Ángulo B: qué necesita el alumno y qué soporta el backend.

## Qué resuelve hoy
Cabecera con nombre y estado (`:75-92`), grilla profesor/adjunto/horario (`:94-107`), contenido de objetivos/temario/cronograma **mockeado** (`:113`, `MateriaContenidoMock.jsx:5-10` lo declara), asistencia (calendario, torta, riesgo, justificar; `SeccionAsistencia.jsx`), notas en 9 columnas fijas (`:117-150`, `lib/notas.js:15-25`) y baja (`:152-174`).

## Pregunta del alumno
"¿Cómo voy en esta materia, qué me falta, cuándo es lo próximo y qué hago si me complico?". Hoy responde "qué tengo cargado" pero no "cómo voy" ni "qué sigue".

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Cronograma real: fechas de parciales, TPs y llamados a final en vez del mock | Front `AlumnoMateriaDetalle.jsx:113`, `MateriaContenidoMock.jsx:5-30`. Back: datos en `SectionEvaluationConfigResponse` (exam1Date..exam4Date, tp1..3DueDate, finalCall1/2Date; openapi) pero solo expuestos en `MeSectionEvaluationConfigController.java:53-61` con `@PreAuthorize("hasRole('DOCENTE')")` | Muy alto: hoy el alumno ve fechas inventadas ("15 de abril"), puede planificar mal | Falta: endpoint alumno `GET /me/section-enrollments/{id}/evaluation-schedule` solo con la config APROBADA (sin rejectionReason ni borradores) | M | Datos: no exponer configs en borrador; mostrar "a confirmar" si la config no está aprobada | Épica 3 (config docente), ver 6 |
| 2 | "Cómo voy": promedio/estado proyectado y qué nota necesita para regularizar, promocionar o aprobar | Umbrales en `EvaluationSchemeResponse` (minRegularGrade, minApprovalGrade, promotionMinGrade, finalWeight, aggregationMethod; openapi); front `AlumnoMateriaDetalle.jsx:65` solo mapea notas | Muy alto: es la pregunta central; reduce consultas a preceptoría | Parcial: umbrales existen pero ningún endpoint alumno los da; el cálculo vive en backend y no hay "nota proyectada". Falta `GET /me/section-enrollments/{id}/grade-summary` (promedio actual, umbrales, nota mínima necesaria) | M-L | Regla de negocio duplicada si se calcula en front; calcularlo en backend. Mostrar mal una proyección genera reclamos | Ítem 1 (mismo contrato) |
| 3 | Resultado final visible: nota final, vía (promoción/final) e intento | `SectionEnrollmentResponse` trae finalScore, finalGradeType, attemptNumber (openapi; `SectionEnrollmentResponse.java:36-45`); la pantalla no los muestra (solo `lib/notas.js:30` define `FINAL_GRADE_TYPE_LABEL`, sin uso en este archivo) | Alto: una materia aprobada o desaprobada no muestra el resultado | Listo | S | Bajo | - |
| 4 | Próximo paso según estado: REGULAR -> "Inscribite a la mesa de final" con ventana de inscripción; FAILED -> "volver a cursar" | Mesas: `useStudentExams.js:5-21` (`/me/exam-boards?subjectId`, inscripción/baja); la pantalla no enlaza ni muestra mesas | Alto: el alumno regular no sabe qué sigue | Listo (`ExamBoardResponse`: examDate, registrationStart/End, classroom, tribunal) | S-M (card "Mesas de esta materia" reutilizando hooks) | Bajo | Depende de la reubicación de mesas del alumno |
| 5 | Aviso proactivo de riesgo de libre y de inasistencias (push/mail) antes de perder la regularidad | Front muestra riesgo solo si entra a la pantalla (`SeccionAsistencia.jsx:~157`). Back: `NotificationType` solo cubre justificación y cambios de asistencia (`NotificationType.java:8-11`), nada de "estás cerca del límite" | Alto: previene deserción y libres; es lo que hacen los campus modernos (25.D1: riesgo de deserción) | Falta: evento/notificación al cruzar umbral (p. ej. 80% del `maxAbsenceRate`, `SubjectSection.java:61`) | M | Spam si no hay deduplicación; ruido en notificaciones | Outbox ya decidido (infra) |
| 6 | Aula y modalidad del cursado (presencial/virtual/híbrido, aula, enlace) | Hoy solo `schedule` como string libre (`SubjectSection.java:46-47`, `SectionEnrollmentResponse.java:45`); en `origin/develop` `grep modality` en `SubjectSection` no devuelve campo | Alto: "dónde y cómo" es lo primero que consulta un alumno | Falta / Parcial: la Épica 4 (Modalidad de cursada, Fases 1-4) define aula y horario estructurado; no verificado qué parte está mergeada en develop | M | Depende del merge de Épica 4; cambia la pantalla según modalidad (virtual: link, sin aula) | Épica 4 Fases 1 y 4 |
| 7 | Permitir cambio de comisión desde la pantalla | Backend listo: `MeEnrollmentController.java:153` `POST /me/section-enrollments/{id}/change-section`; el front no lo usa (grep en `frontend/src` sin resultados) | Medio-alto: alternativa a darse de baja cuando hay choque de horario | Listo | M (selector de comisiones con cupo + choque) | Reglas de cupo/horario; validar mensajes de error por código | Catálogo de comisiones |
| 8 | Avisos de la materia/comisión (cambios de aula, parcial reprogramado) | `/me/announcements` existe (`MeAnnouncementController.java:19`) pero devuelve lista global del alumno, sin filtro por comisión | Medio: reduce ruido y consultas | Parcial: falta filtro `sectionId`/audiencia por comisión en el listado | S-M | Bajo | Segmentación (Épica 13) |
| 9 | Contenido real de la materia: programa/temario y objetivos | `MateriaContenidoMock.jsx:5-10`: "no existe backend real todavía para syllabus"; `SubjectResponse` tiene solo `description`, `weeklyHours`, `weeklyHoursLab` (openapi) | Medio: hoy el mock muestra temarios de ejemplo a todos | Falta: modelo de programa (syllabus) editable por docente/dirección | L | Contenido inventado visible en producción; decisión de Gabriel: ocultar el mock hasta tener datos | Ítem 10 |
| 10 | Retirar el mock del renderizado productivo (mostrar "Programa no cargado" o no mostrar la card) | `AlumnoMateriaDetalle.jsx:113` | Alto (honestidad de datos), esfuerzo mínimo | Listo | S | Bajo | Decisión de Gabriel |
| 11 | Notas con contexto: peso, fecha, comentario/devolución del docente y evolución | `GradeItemResponse`: date, score, sequenceNumber, type, examBoardId (openapi); la tabla (`:123-141`) solo muestra score; `date` y `examBoardId` no se usan | Medio-alto: fecha de cada nota y vínculo al acta | Parcial: fecha y score listos; peso y comentario/feedback Falta (campo en `GradeItem`) | S (fecha) / M (feedback) | Bajo | - |
| 12 | Descargas: constancia de materia regular/aprobada desde el detalle | Backend: `/me/program-enrollments/{id}/certificates/regular` y `approved-subjects` (openapi) por carrera, no por materia | Medio | Parcial (nivel carrera) | S (enlace) | Bajo | Épica 23 |
| 13 | Calendario/exportación a agenda (iCal) de clases, parciales y mesas | No existe en front; datos de ítems 1 y 6 | Medio: expectativa estándar | Falta: endpoint `.ics` | M | Depende de ítems 1 y 6 | 1, 6 |
| 14 | Experiencia móvil: la tabla de notas fuerza scroll horizontal (`min-w-[480px]`, `:124`) con 9 columnas, 5-6 vacías | `AlumnoMateriaDetalle.jsx:123-141` | Medio: el alumno entra desde el celular | Listo | S (mostrar solo notas cargadas o lista vertical) | Bajo | - |
| 15 | Detalle por id eficiente: la pantalla baja todas las inscripciones y filtra | `useStudentEnrollment.js:49-53` (`useMiInscripcion` filtra `/me/section-enrollments`); no hay `GET /me/section-enrollments/{id}` (sí existe para cursos: `/me/course-section-enrollments/{id}`) | Bajo para el usuario, Medio técnico | Falta (endpoint) | S | Bajo | - |

## Modalidad de cursada y facturación
- Modalidad: la pantalla **debería cambiar** con la modalidad (aula vs. enlace virtual, asistencia presencial vs. virtual). No verificado qué quedó en develop (ítem 6).
- Facturación (pausada): no depende. Un aviso de mora que bloquee el acceso a notas quedaría fuera hasta reactivarla.

## Top 3 por valor
1. Ítem 1 + 10: cronograma real de evaluaciones y retirar el mock con fechas inventadas.
2. Ítem 2: "cómo voy" con umbrales de regular/promoción/aprobado y nota necesaria (cálculo en backend).
3. Ítems 3 + 4: resultado final visible y próximo paso (mesas de final) según estado.

## Huecos de backend
- Endpoint alumno de cronograma de evaluación aprobado (hoy solo DOCENTE, `MeSectionEvaluationConfigController.java:53`).
- `grade-summary` con umbrales y proyección.
- Notificación proactiva de riesgo de libre.
- Syllabus por materia; feedback/peso en `GradeItem`.
- Filtro por comisión en avisos; `.ics`; `GET /me/section-enrollments/{id}`.
- Modalidad/aula estructurada (depende de Épica 4).

## Decisiones para Gabriel
- Ocultar el mock de contenido ya (ítem 10) o dejarlo hasta tener syllabus.
- Si "cómo voy" muestra proyección o solo estado actual (riesgo de reclamos).
- Si el alumno ve las fechas de evaluación solo con config aprobada.

## No verificado
No se corrió la app ni los tests. No se confirmó qué partes de la Épica 4 (modalidad, aula estructurada) están en `origin/develop`; no se leyó la lógica de cálculo de regularidad/promoción en backend ni `ChangeSectionRequest`/sus validaciones. Los campos se leyeron de `contracts/openapi.json` y de los controllers/DTOs citados.
