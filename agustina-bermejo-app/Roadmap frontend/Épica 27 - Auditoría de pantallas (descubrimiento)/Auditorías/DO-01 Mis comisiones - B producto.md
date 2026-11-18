# DO-01 Mis comisiones - Ángulo B (producto → backend)

Base verificada: `origin/develop`. Pantalla: `frontend/src/features/workspace/pages/DocenteMisComisiones.jsx` (ruta `/docente/mis-comisiones`, menú en `layouts/DocenteLayout.jsx:6`). No se corrió la app.

## Qué hay hoy
- La pantalla une dos fuentes (`DocenteMisComisiones.jsx:66-81`): `/me/section-evaluation-configs` (solo materias de carrera: estado de la configuración, fechas de TP/parciales, co-dictantes; `SectionEvaluationConfigResponse.java:13-24`) y `/me/teaching-sections` (carrera y curso, pero solo `id, type, subjectName, sectionName, termStartDate, termEndDate`; `TeachingSectionResponse.java:8-9`, `MeTeachingSectionController.java:24-29`).
- Muestra 3 tarjetas (`:138-150`): total vigentes, pendientes de completar/aprobar y "días para el vencimiento más próximo". Ese número usa solo `termStartDate` de configs en DRAFT (`lib/comisiones.js:48-56`). No es un vencimiento real de nada del docente.
- Lista agrupada Bandeja / En curso / Cerradas (`lib/comisiones.js:20-40`). Cada fila: materia, comisión, año, "Co-dictada con", Curso/Carrera, fecha de inicio, estado, flecha al detalle (`:14-43`).
- Cursos sueltos no tienen estado ni co-dictantes (vienen solo de teaching-sections).
- Roles: solo DOCENTE. Filtra por `isOfferingApproved()` (`TeachingSectionService.java:28,32`).

## Qué necesita el docente al entrar
"¿Qué tengo que hacer hoy y esta semana?" Hoy la pantalla responde "¿en qué estado está la configuración de mis materias?", que es una tarea de inicio de ciclo, no de uso diario. Referencias de mercado (campus tipo Moodle/Classroom, portales de docentes): agenda del día con aula/enlace, tomar asistencia en un toque, pendientes de corrección, avisos, alumnos en riesgo. Ninguna se tomó de una fuente pública específica.

## Lista priorizada
| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | "Hoy": clases del día y de la semana (hora, aula o enlace, comisión) con atajo "Tomar asistencia" y aviso de clase sin asistencia cargada | Front: no existe (`DocenteMisComisiones.jsx`). Backend: franjas solo en `CycleSectionResponse.java:21` (endpoint de staff); `ClassSession.java:22` y `GET /program-sections/{id}/class-sessions/{date}` (`AttendanceController.java:213`) existen por sección y fecha | Muy alto: es la razón de entrar | Falta: `GET /me/teaching-schedule?from&to` (franjas + `ClassSession` + si hay asistencia tomada). Es la Fase 4 de Modalidad de cursada ("horarios de docente"), spec escrita; no hay `meetingUrl` en ningún DTO de develop | L (backend M + front M) | Medio: ver solo mis secciones (reusar `CurrentInstructorService`) | Épica 4 Modalidad Fase 1 y 4 |
| 2 | Unificar la fuente: un solo endpoint `GET /me/teaching-sections` que traiga estado de config, co-dictantes, cantidad de alumnos y rol del docente, también para cursos; eliminar el merge del front | `DocenteMisComisiones.jsx:66-81`; `TeachingSectionResponse.java:8` | Medio-alto: hoy los cursos no muestran estado ni co-dictantes, y son dos requests | Parcial: faltan campos en `TeachingSectionResponse`; los cursos no tienen `SectionEvaluationConfig` (verificar si aplica) | M | Bajo (cambio de contrato: actualizar `contract-baseline.json`) | Ninguna |
| 3 | Reemplazar "Días para el vencimiento" por alertas reales: configuración sin completar con fecha límite, mesa de examen en la que soy tribunal, actas por cerrar | `lib/comisiones.js:48-56` (usa inicio de ciclo, no un plazo); `ExamBoardController.java:59` ya permite DOCENTE | Alto: la métrica actual confunde; no hay plazo de entrega definido | Parcial: no existe "fecha límite de configuración"; hay que definirla (decisión de producto). Mesas: listo (`GET /exam-boards`) | M | Bajo | Decisión de Gabriel: plazo de carga de config |
| 4 | Resumen por comisión en la fila: alumnos inscriptos, asistencia promedio, alumnos en riesgo, próximo parcial/TP (de `exam1Date`, `tp1DueDate`) | Fechas ya llegan en configs (`SectionEvaluationConfigResponse.java:16-18`) y el front no las usa; roster `AttendanceController.java:199`; riesgo solo para staff (`:187-194`, sin DOCENTE) | Alto: da contexto sin abrir cada comisión | Parcial: próximas fechas listo; conteo y asistencia agregada falta (hay que construir o sumar `roster` + `absence-report`, `:257`); riesgo no accesible a DOCENTE | M | Medio: abrir riesgo de asistencia al docente es decisión de privacidad | #2 |
| 5 | Pendientes de corrección / notas sin cargar por comisión (grilla de notas) | Backend: `TeacherGradeGridController.java:28` (grade-grid por sección); front de notas del docente no aparece en el menú | Alto | Parcial: la grilla existe; falta un contador "pendientes" agregado. No verifiqué si el front de la grilla tiene pantalla (no está en 4.4 del inventario) | M | Bajo | Confirmar si hay pantalla de notas del docente |
| 6 | Buscador y filtros: por ciclo/año, carrera vs curso, estado; recordar el filtro. Con muchos años de historial, "Cerradas" crece sin límite | `DocenteMisComisiones.jsx:157-161` (sin filtros ni paginación) | Medio: un docente con años de historia | Listo para filtrar en cliente; paginación falta si la lista crece | S | Bajo | Ninguna |
| 7 | Modalidad de cursada visible: etiqueta Presencial / Híbrida / Online y botón "Unirme" con `meetingUrl` en clases online | Backend no lo expone al docente (`TeachingSectionResponse.java:8`; `meetingUrl` solo en spec Modalidad Fase 1 §4) | Alto en carreras online, nulo en presencial | Falta: `teachingMode` y `meetingUrl` en la respuesta | S front + S backend (tras Fase 1) | Bajo | Épica 4 Modalidad Fase 1, 4 |
| 8 | Acciones rápidas por fila: tomar asistencia, nuevo aviso, ver alumnos (hoy hay que entrar al detalle) | Rutas existen: `/docente/tomar-asistencia`, `.../avisos/nuevo` (inventario 4.4) | Medio-alto | Listo | S | Bajo | Ninguna |
| 9 | Avisos sin leer / consultas de alumnos por comisión (mensajería docente-alumno) | `AnnouncementController.java:63-123` solo envía avisos; no hay respuestas ni mensajes | Medio (25.D: mensajería) | Falta | L | Medio (moderación, privacidad) | Decisión: ¿módulo add-on? |
| 10 | Estados vacíos y de error por tipo: "Dirección todavía no aprobó tu comisión" vs "no tenés asignaciones" (hoy el filtro `isOfferingApproved` oculta comisiones pendientes sin explicar) | `TeachingSectionService.java:28,32`; vacío en `:152-155` | Medio: docente nuevo ve pantalla vacía y no sabe por qué | Parcial: devolver también secciones no aprobadas con flag `offeringApproved` | S-M | Bajo | Ninguna |
| 11 | Accesibilidad y móvil: filas con `Link` sin nombre accesible completo, tarjetas sin `aria`, foco visible; la pantalla se usa desde el celular entre clases | `DocenteMisComisiones.jsx:23-26` | Medio | No | S | Ninguno | Épica 25.E |

## Modalidad de cursada
Sí cambia la pantalla: ítems 1 y 7 (aula vs enlace, etiqueta). Hoy no hay ningún dato de modalidad que llegue al docente en develop.

## Facturación
No depende (pausada). Solo si se agregara "comisiones sin cuotas al día" (no recomendado para el docente).

## Top 3 por valor
1. Agenda "Hoy / esta semana" con atajo a asistencia (#1).
2. Reemplazar el KPI de "días de vencimiento" por pendientes reales y resumen por comisión (#3 y #4).
3. Unificar fuente de datos para que cursos y carreras se vean igual, con estados explicados (#2 y #10).

## Huecos de backend
- `GET /me/teaching-schedule` (franjas del docente + sesiones de clase + asistencia tomada).
- `teachingMode`, `meetingUrl`, aula, cantidad de alumnos y estado en `TeachingSectionResponse`.
- Plazo definido de carga de configuración de evaluación.
- Resumen agregado por sección (alumnos, asistencia, pendientes de nota); riesgo de asistencia accesible a DOCENTE.

## Decisiones para Gabriel
- Plazo límite de entrega de la configuración de evaluación (da sentido al KPI de vencimiento).
- ¿El docente puede ver el riesgo de deserción/asistencia de sus alumnos?

## No verificado
No corrí la app ni los tests. No confirmé si hay pantalla de notas para el docente (#5) ni si los cursos tienen configuración de evaluación (#2). El estado de implementación de Modalidad Fase 4 se infirió de que ningún DTO de develop expone `meetingUrl` ni horarios al docente.
