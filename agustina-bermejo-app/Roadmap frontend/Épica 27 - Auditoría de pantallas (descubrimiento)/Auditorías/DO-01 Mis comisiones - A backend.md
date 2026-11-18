# DO-01 Mis comisiones - A backend

Pantalla `/docente/mis-comisiones` (`frontend/src/features/workspace/pages/DocenteMisComisiones.jsx`). Base `origin/develop` (af82b3c6). Ángulo A: lo que el backend ofrece al docente y la pantalla no usa. No se corrió la app.

## Qué consume hoy la pantalla
- `GET /me/section-evaluation-configs` (`MeSectionEvaluationConfigController.java:53`, solo materias de carrera) vía `useMisComisiones`.
- `GET /me/teaching-sections` (`MeTeachingSectionController.java:24`; `TeachingSectionResponse.java:8`: id, type, subjectName, sectionName, termStart/End) vía `useComisionesDictadas` (`useTeachingSections.js:4`).
- Merge en el cliente (`DocenteMisComisiones.jsx:66`), agrupado en bandeja / en curso / cerradas (`lib/comisiones.js:20`). De la config solo se usan status, instructores, fechas de cursada y nombre.
- Cada fila muestra: nombre, tipo, fecha de inicio, pill de estado (solo carreras) y co-dictantes. Tres StatCards (`:139-149`).

## Hallazgos

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Mostrar el motivo del rechazo en la fila "Rechazada": hoy el docente ve el pill rojo y debe entrar a la comisión para saber por qué | Back: `SectionEvaluationConfigResponse.java:19` (`rejectionReason`, `reviewedByName`, `reviewedAt`). Front: `DocenteMisComisiones.jsx:16` solo usa `status` | Alto: es la única acción que desbloquea al docente | Listo (ya llega en la respuesta de la lista) | S | Bajo | - |
| 2 | Acción rápida "Enviar a aprobación" desde la fila cuando `canSubmit` es true (y deshabilitar con razón cuando no) | Back: `SectionEvaluationConfigResponse.java:24` (`canEdit`, `canSubmit`), `POST /me/section-evaluation-configs/{sectionId}/submit` `MeSectionEvaluationConfigController.java:78`. Front: no se leen `canEdit/canSubmit` | Alto: ahorra navegación en la tarea principal de la pantalla | Listo | S | Medio: enviar sin revisar el detalle; pedir confirmación | Ítem 1 |
| 3 | Mostrar el próximo evento de la configuración (próximo TP, parcial o final) por fila | Back: `SectionEvaluationConfigResponse.java:15-18` (tp1-3DueDate, exam1-4Date, finalCall1-2Date). Front: no usado | Alto: convierte la lista en una agenda de lo que viene | Listo (solo carreras) | S | Bajo | - |
| 4 | Corregir/reemplazar la tarjeta "Días para el vencimiento más próximo": hoy calcula días hasta el **inicio** de cursada de las comisiones en borrador, no un vencimiento real | Front: `lib/comisiones.js:48-56` (filtra DRAFT y usa `termStartDate`). Back: `canSubmit` usa `ApplicationTime.now()` (`MeSectionEvaluationConfigController.java:52`), el plazo real vive en backend y no se expone como fecha | Alto: el dato puede inducir a error | Parcial: falta exponer la fecha límite de envío (campo nuevo, p. ej. `submitDeadline`) | M | Medio: regla de negocio de plazo | Decisión de producto: qué es el vencimiento |
| 5 | Nivel de riesgo por comisión: cantidad de alumnos en riesgo de asistencia y total de inscriptos | Back: `RosterEntryResponse.java` (`atRisk`, `attendancePercent`, `absenceCount`) en `GET /program-sections/{id}/roster` `AttendanceController.java:199` y `/course-sections/{id}/roster` `:206`; `GET .../attendance/absence-report` `:257/:265` | Alto: alerta temprana sin entrar a cada comisión | Parcial: hay datos por alumno pero un request por comisión (N+1); falta agregado en `/me/teaching-sections` (`enrolledCount`, `atRiskCount`) | M | Medio: performance si se llama N veces desde el front | Ítem 6 |
| 6 | Enriquecer `TeachingSectionResponse` con status, instructores y rol propio para eliminar el merge cliente y que los cursos tengan estado | Back: `TeachingSectionResponse.java:8`, `TeachingSectionService.java:24-35` (solo filtra `isOfferingApproved`). Front: `DocenteMisComisiones.jsx:61-81` mergea dos endpoints | Medio: simplifica y destraba que los cursos muestren datos (hoy sin pill, `:16`) | Falta (campos nuevos en el DTO) | M | Medio: cambio de contrato, hay que regenerar `contracts/openapi.json` y tests | - |
| 7 | Estado de clase de hoy / próxima clase por comisión (dictada, cancelada, programada) y atajo a "Tomar asistencia" | Back: `GET /program-sections/{id}/class-sessions/{date}` `AttendanceController.java:213`, `ClassSessionResponse.java` (status, topic, observations). Front: la lista no enlaza a asistencia | Alto: es la tarea diaria del docente | Parcial: no existe "mis clases de hoy" agregada; hay que combinar con franjas horarias (`SectionScheduleSlot`) | M | Medio | Ítem 8 |
| 8 | Horario de la comisión (días, hora, aula) en cada fila | Back: `SectionScheduleSlot.java:14` y `CycleSectionResponse.java:30` (slots) pero solo expuesto en endpoints de PRECEPTOR/ADMINISTRATIVO (`SubjectSectionController.java:37`, `ClassroomController.java:48`); `TeachingSectionResponse` no trae horario. En openapi no hay ningún endpoint de horario de docente | Alto: dato básico que el docente no puede ver | Falta (endpoint docente o campo `slots` en `TeachingSectionResponse`) | M | Medio | Épica 4 Modalidad de cursada, Fase 4 (`slots`) |
| 9 | Avisos publicados por comisión (cantidad, último) | Back: `AnnouncementController.java:77/83` (`GET /subject-sections/{id}/announcements`, `/course-sections/{id}/announcements`). Front: solo se ve en el detalle (`DocenteComisionDetalle.jsx`) | Medio: contexto rápido, no urgente | Parcial: no hay conteo agregado | M | Bajo | - |
| 10 | Mesas de examen próximas donde el docente integra el tribunal | Back: `GET /exam-boards` `ExamBoardController.java:59` (status, examDate, classroom, tribunal) con acceso DOCENTE (`:60`); front de docente no la usa en esta pantalla | Medio-alto: hoy el subtítulo promete "mesas" (`DocenteMisComisiones.jsx:135`) pero no se muestran | Parcial: el listado general no filtra "solo donde soy tribunal" (verificar filtro antes de usar) | M | Medio: confirmar que no expone mesas ajenas (regla: el docente solo ve sus mesas) | Verificar |
| 11 | Pedidos de cambio de asistencia pendientes (aprobados/rechazados) como badge en la fila | Back: `GET /me/attendance-change-requests` `AttendanceChangeRequestController.java:71`. Front: no usado en esta pantalla | Medio: cierra el ciclo de solicitudes del docente | Listo (sin agrupar por comisión; se agrupa en cliente) | S | Bajo | - |
| 12 | Resumen de notas pendientes de cargar por comisión | Back: `GET /program-sections/{id}/grade-grid` `TeacherGradeGridController.java:29` (columnas y alumnos) | Medio | Parcial: hay que calcular "celdas vacías" en cliente por cada comisión; mejor agregado | L | Medio: N+1 | Ítem 6 |
| 13 | Distinguir "cerradas" por ciclo/año y no mezclar históricas indefinidamente (hoy no hay filtro ni paginación) | Back: `TeachingSectionService.java:24` devuelve toda la historia sin paginar ni filtrar; `/me/section-evaluation-configs` idem. Front: `agruparComisionesPorFase` (`lib/comisiones.js:20`) | Medio: crece con los años | Falta (filtros `termId`/`year` y paginación) | M | Bajo | - |

## Modalidad de cursada
La nota de Épica 4 (Modalidad de cursada) define `slots` y enlace de clase online (`meetingUrl`, Fase 4, Q1). En `origin/develop` no hay ninguna referencia a `modality`/`meetingUrl` en `backend/src/main`, por lo que la pantalla hoy no cambia por modalidad. Cuando se implemente, la fila debería mostrar el horario/aula o el enlace, con aviso al docente si falta (Q1).

## Facturación
Sin dependencia: ningún dato de esta pantalla viene del módulo de facturación (pausado).

## Top 3 por valor
1. #1 y #2: motivo de rechazo y envío a aprobación desde la fila (backend ya lo entrega, S).
2. #5 y #7: riesgo de asistencia y atajo a la clase de hoy por comisión (requiere agregado en backend).
3. #4: arreglar la tarjeta de "vencimiento" que hoy mide el inicio de cursada, no un plazo (decisión de producto).

## Huecos de backend
- Horario/aula del docente (#8) y campos de modalidad.
- Agregados por comisión en `/me/teaching-sections`: inscriptos, en riesgo (#5, #6), status, instructores.
- Fecha límite de envío de configuración expuesta (#4).
- Filtro por ciclo y paginación (#13).
- Verificar el filtro "solo mis mesas" en `/exam-boards` (#10).

## No verificado
No se corrió la app ni los tests. El contenido de `DocenteComisionDetalle.jsx` (DO-02) no se leyó; algunos ítems (#9, #11) podrían ya vivir allí. No se verificó el filtro por tribunal de `GET /exam-boards` ni cómo `ApplicationTime` define el plazo de envío.
