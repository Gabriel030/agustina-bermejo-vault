# DO-02 Detalle de comisión - A backend (backend hacia la pantalla)

Base: `origin/develop`. Pantalla: `frontend/src/features/announcements/pages/DocenteComisionDetalle.jsx` (`/docente/mis-comisiones/:sectionId`). Solo lectura; no se corrió la app.

## Qué usa hoy la pantalla
Tres pestañas: Evaluación (solo PROGRAM, `DocenteComisionDetalle.jsx:117`), Avisos (`:118`, `TablaAvisos`) y Notas (`:119`, `TeacherGradeGrid`). Consume avisos (listar, crear, editar, eliminar, destinatarios, preview, segmentos), `grade-grid`, `grade-items`, `section-evaluation-configs` y `/me/teaching-sections`. La inscripción "alumnos" del inventario no existe como pestaña: la lista de alumnos solo aparece dentro de la grilla de notas y en el roster de un aviso.

## Modalidad y facturación
- Modalidad de cursada: la pantalla ya distingue PROGRAM/COURSE (`:20-24`), pero no muestra aula, horario ni modalidad (presencial/virtual/híbrida) de la comisión; `TeachingSectionResponse` (`academicstructure/dto/TeachingSectionResponse.java`) tampoco los expone: ver hueco 1.
- Facturación (pausada): no interviene. Ninguno de los ítems depende de ella.

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Pestaña "Alumnos" con roster de la comisión: nombre, DNI, faltas, % de asistencia y marca de riesgo de libre | Backend: `attendance/controller/AttendanceController.java:199` y `:206` (`GET /program-sections/{id}/roster`, `/course-sections/{id}/roster`), `RosterEntryResponse` (enrollmentId, studentId, studentName, dni, absenceCount, attendancePercent, atRisk). Front: solo lo usa `attendance/hooks/useDocenteAsistencia.js:15` (otra pantalla, DO-03) | Muy alto: hoy el docente no ve quién está en riesgo de libre desde el detalle de la comisión | Listo | S | Bajo; solo lectura, ya filtrado por rol DOCENTE | Reutiliza el hook de DO-03 |
| 2 | Atajo "Tomar asistencia" desde el detalle (hoy son rutas desconectadas) con la comisión preseleccionada | Front: `attendance/routes.jsx:8` (`tomar-asistencia`) sin enlace desde `DocenteComisionDetalle.jsx` | Alto: evita volver a elegir comisión | Listo | S | Bajo | DO-03 debe aceptar `sectionId`/`type` por query |
| 3 | Resumen de asistencia de la comisión: histórico por fecha y % por alumno, y reporte de ausentismo | Backend: `AttendanceController.java:243` y `:257` (`/attendance/history`, `/attendance/absence-report`), `AttendanceHistoryResponse` (classDates, rows con cellsByDate y attendancePercent). Front: hooks `useDocenteAsistencia.js:55,63`, solo en DO-03 | Alto: vista panorámica del cuatrimestre | Listo | M | Bajo | Ítem 1 (misma pestaña) |
| 4 | Exportar asistencia (descarga) desde el detalle | Backend: `AttendanceController.java:273,281` (`/attendance/export`). Front: `useDocenteAsistencia.js:82`, solo en DO-03 | Medio | Listo | S | Bajo | Ítem 3 |
| 5 | Seguimiento de aviso: mostrar cantidad de destinatarios y estado de entrega en la fila, sin abrir el roster | Backend: `GET /announcements/{id}/recipients` (`AnnouncementController.java:118`), consumido en `announcements/hooks/useAvisos.js:19`; `AnnouncementResponse` no trae `recipientCount` ni lecturas | Medio: hoy hace falta clic por aviso | Parcial: contar en cliente con recipients, o agregar `recipientCount` al DTO | S | Bajo | Ninguna |
| 6 | Previsualización de la audiencia en la grilla de notas: mostrar `evaluationSchemeName`, notas mínimas de regularidad, aprobación y promoción como leyenda | Backend: `TeacherGradeGridResponse` (minRegularGrade, minApprovalGrade, promotionMinGrade). Front: `evaluation/components/TeacherGradeGrid.jsx:148` usa solo `evaluationSchemeName`; no usa los tres umbrales | Medio: el docente ve cuánto necesita cada alumno | Listo (campos ya en la respuesta) | S | Bajo | Ninguna |
| 7 | Mostrar la fecha de cada instancia (columna) en la grilla | Backend: `GradeGridColumnResponse.date`. Front: `GradeGridTable.jsx` no la usa (solo tipo y número) | Bajo-medio | Listo | S | Bajo | Ninguna |
| 8 | Mesas de examen de la materia desde la comisión: ver inscriptos | Backend: `ExamBoardController.java` (`GET /exam-boards`, `/exam-boards/{id}`, `/exam-boards/{id}/registrations`, abiertos a DOCENTE). Front: sin consumo docente (`TabMesasDeExamen` solo lo usa `workspace/pages/AlumnoMisCarreras.jsx:177`) | Medio: el docente no ve mesas en las que es tribunal | Listo (lectura) | M | Medio: confirmar que el filtro por docente en backend devuelve solo sus mesas (regla de negocio acordada) | Decisión de producto sobre dónde vive |
| 9 | Solicitudes de modificación de asistencia propias: estado de pedidos de cambio | Backend: `AttendanceChangeRequestController.java:71` (`GET /me/attendance-change-requests`). Front: `useSolicitarModificacion` (`useDocenteAsistencia.js:69`) crea pero no hay listado | Medio | Listo | S | Bajo | DO-03 |
| 10 | Cancelar/consultar clase (class session: estado, tema, observaciones) | Backend: `AttendanceController.java:213,229` (`class-sessions/{date}` y `/cancel`), `ClassSessionResponse(status, topic, observations)`. Front: `useDocenteAsistencia.js:35,46` solo en DO-03 | Bajo desde esta pantalla | Listo | S | Bajo | DO-03 |
| 11 | Mostrar el `createdBy` de cada aviso cuando hay varios instructores | Backend: `AnnouncementResponse.createdBy`. Front: `FilaAviso.jsx` no lo renderiza | Bajo-medio (comisiones con varios instructores, `:97-107`) | Listo | S | Bajo | Ninguna |

## Huecos de backend (nada en el DTO)
1. `TeachingSectionResponse` y la config de evaluación no exponen aula, horario ni modalidad: la pantalla no puede mostrar "cuándo y dónde" (Épica 4, Modalidad de cursada, fase 4 menciona horarios de docente).
2. No hay conteo de lecturas/entregas de un aviso (solo `AnnouncementStatus` SCHEDULED/SENT); tampoco "visto por".
3. No existe un endpoint de ficha del alumno para el docente (contacto, historial) desde el roster.

## Top 3 por valor
1. Pestaña Alumnos con roster y alumnos en riesgo (ítem 1, S, backend listo).
2. Resumen de asistencia + atajo a tomar asistencia (ítems 2-3).
3. Leyenda de umbrales y fecha de instancias en la grilla de notas (ítems 6-7, S, sin backend nuevo).

## No verificado
No se corrió la UI ni los tests ni la API; no se leyeron las reglas de autorización por docente dentro de los use cases (solo `@PreAuthorize`). Los números de línea del backend provienen de `grep` sobre `origin/develop`; los de `contracts/openapi.json` no se revisaron. El estado de una comisión cerrada (`comisionCerrada`, `:70`) se leyó, pero no se contrastó con la regla del backend.
