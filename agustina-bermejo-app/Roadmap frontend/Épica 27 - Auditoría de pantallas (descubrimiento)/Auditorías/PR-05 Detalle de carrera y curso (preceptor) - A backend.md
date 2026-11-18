# PR-05 Detalle de carrera / curso (preceptor) - A backend

Ángulo A (backend hacia pantalla). Base: `origin/develop` (leído con `git show`). Pantallas: `PreceptorDetalleCarrera.jsx` y `PreceptorDetalleCurso.jsx` en `frontend/src/features/academic-structure/pages/`.

## Qué consume hoy la pantalla
- `GET /programs/{id}` o `/courses/{id}` (`useCatalogo.js:29-35`) pero solo pinta `name` y `totalYears` (Carrera.jsx:168-175) o `name` y `durationMonths` (Curso.jsx:160-165).
- `GET /academic-offering-cycles?programId|courseId` (`useCiclos.js:4-15`), sin `status`; el filtro Actuales/Anteriores es en cliente (Carrera.jsx:140-146).
- `GET /academic-offering-cycles/{id}/sections` por ciclo (`useCiclos.js:25-31`): N+1, una llamada por panel.
- La pantalla de curso toma solo `secciones?.[0]` (Curso.jsx:40) y `slots[0]` (Curso.jsx:78-87): descarta el resto.

## Modalidad y facturación
- Modalidad: `ProgramResponse.teachingMode` y `CourseResponse.teachingMode` existen (ProgramResponse.java:21, CourseResponse.java:22) y la pantalla NO los muestra; la pantalla cambia con la modalidad (ver ítem 5). No verificado el efecto sobre aulas/slots en ciclos virtuales.
- Facturación (pausada): `GET /programs/{id}/pricing` y `/courses/{id}/pricing` existen pero no se usan ni se deben usar acá (el preceptor no gestiona precios). Sin dependencia de facturación.

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Mostrar la modificación de comisión pendiente de aprobación con su detalle (horarios propuestos, si reemplaza el horario, fecha de pedido), en vez de solo el pill "Modificación pendiente" | Back: `CycleSectionResponse.java:22,28` (`pendingModification`: `replacesSchedule`, `requestedAt`, `slots`). Front: solo usa el booleano `pendingApproval` (Carrera.jsx:51-55, Curso.jsx:107-113); `pendingModification` no se lee en ningún componente (solo aparece en un test de workspace) | Alto: el preceptor ve qué pidió y el director qué debe aprobar | Listo (campo ya viene en `GET /academic-offering-cycles/{id}/sections`) | S | Bajo; solo vale para comisiones de carrera (`fromCourseSection` devuelve null, CycleSectionResponse.java ~76-77) | Ninguna |
| 2 | Mostrar el motivo del rechazo de una modificación de comisión (`lastRejectionReason`) | Back: `CycleSectionResponse.java:23`. Front: no se usa; `RejectionReasonNotice.jsx:1-5` solo cubre rechazo de ciclo | Alto: hoy el preceptor ve que su modificación volvió sin saber por qué | Listo (solo carreras) | S | Bajo | Ítem 1 (mismo bloque visual) |
| 3 | Pedir modificación de una comisión (horario/cupo) desde la fila de comisión | Back: `POST /subject-sections/{id}/modification-request` (AcademicOfferingCycleController.java:132-137, PRECEPTOR o ADMINISTRATIVO), `PUT /program-sections/{id}` y `/course-sections/{id}` (SubjectSectionController.java:42, CourseSectionController.java:42). Front: ningún `modification-request` en `frontend/src` fuera de tests; la fila solo tiene botón "Inscriptos" (Carrera.jsx:74-81) | Alto: el preceptor no puede corregir una comisión ya enviada sin pasar por otro flujo | Listo | M (formulario de slots reutilizando el del wizard `PreceptorNuevoCiclo`) | Medio: reglas de aula/solapamiento y de aprobación | Ítem 1 para ver estado |
| 4 | Asignar/quitar docente de una comisión desde el detalle | Back: `POST/GET/DELETE /program-sections/{id}/instructors[/{assignmentId}]` (SubjectSectionController.java:72-87) y `/course-sections/{id}/instructors` (CourseSectionController.java:72-87). Front: `useAsignarInstructorSeccion` existe (`useCiclos.js:54-66`) pero esta pantalla solo muestra el titular (Carrera.jsx:41,57-59; Curso.jsx:93-98) y no lista docentes no titulares (`role` distinto de LEAD) | Medio-alto | Listo | M | Bajo-medio | Ninguna |
| 5 | Mostrar modalidad (presencial/virtual/etc.), nivel, carga horaria y créditos en el encabezado de carrera; modalidad, horario, cupo y ventana de inscripción en curso | Back: `ProgramResponse.java:18-23` (`totalCreditsRequired`, `totalHoursRequired`, `teachingMode`, `level`, `graduationProfile`), `CourseResponse.java:16-26` (`schedule`, `capacity`, `teachingMode`, `registrationStart/End`, `registrationOpen`, `full`). Front: Carrera.jsx:173-175 y Curso.jsx:165 solo duración | Medio: contexto que el preceptor necesita al armar ciclos | Listo | S | Bajo. Nota: `full` solo viene poblado con `from(course, occupiedSeats)` (CourseResponse.java:29); verificar qué variante usa `GET /courses/{id}` | Modalidad de cursada |
| 6 | Mostrar quién aprobó/rechazó el ciclo y cuándo (`decidedByName`, `decidedAt`) y la fecha de creación | Back: `AcademicOfferingCycleResponse.java:18-20`. Front: solo `createdByName` (Carrera.jsx:100, Curso.jsx:50) | Medio: trazabilidad de la decisión en ciclos APPROVED/REJECTED | Listo | S | Bajo | Ninguna |
| 7 | Filtro de estado en servidor y vista de historial de ciclos (anteriores) paginada | Back: `GET /academic-offering-cycles?status=` (AcademicOfferingCycleController.java:82-90); no tiene paginación. Front: trae todos los ciclos y filtra en cliente (Carrera.jsx:140-146) | Bajo hoy; sube cuando haya años de historial | Parcial (filtro listo; paginación falta) | S | Bajo | Ninguna |
| 8 | Plan de estudio / temario de la carrera o curso en la misma pantalla (materias por año/cuatrimestre, horas, créditos, correlativas) | Back: `GET /programs/{id}/subjects` (ProgramSubjectController.java:49; `ProgramSubjectResponse`: `curricularYear`, `curricularTerm`, `weeklyHours`, `credits`, `category`), `GET /courses/{id}/subjects` (CourseSubjectController.java:44), prerrequisitos (ProgramSubjectController.java:80,99). Front: los hooks `useProgramaPlanDeEstudio`/`useCursoTemario` existen (`useCatalogo.js:54-60`) y se usan en el wizard y el catálogo del alumno, no en PR-05 | Medio-alto: el preceptor arma ciclos sin ver la estructura de la carrera desde su detalle | Listo | M | Bajo | Reutilizar `TabPlanDeEstudio.jsx` (workspace) |
| 9 | Cohortes/ingresos de la carrera con fechas de admisión y cursada | Back: `GET /programs/{id}/cohorts` (ProgramYearBillingTemplateController.java:119-122, `isAuthenticated()`; `ProgramCohortResponse`: `intake`, `admissionStart/End`, `cursadaStart`). Front: solo hay `useOpenProgramCohorts` filtrado a admisión abierta (`useCatalogo.js:44-52`) | Medio | Listo, pero el controller vive en `billing` | S | Medio: módulo de facturación pausado, mostrar solo fechas académicas | Decisión de Gabriel: ¿el preceptor ve cohortes? |
| 10 | Navegar a calendario/período del ciclo con contexto (ventana de inscripción del período) | Back: `TermResponse` (`enrollmentStart/End`, `enrollmentOpen`, `startDate/endDate`) vía `GET /terms/{id}` (TermController.java:95); abrir/cerrar inscripción por PRECEPTOR (TermController.java:100-116). Front: solo botón "Calendario" con `termId` (Carrera.jsx:104-111); Curso.jsx no lo tiene | Medio: saber si la inscripción está abierta sin salir de la pantalla | Listo | S | Bajo | PR-04/PR-06 (calendario y períodos) |
| 11 | Cupo ocupado vs. capacidad por comisión (alumnos inscriptos / cupo) | Front muestra solo `capacity` (Carrera.jsx:67-70, Curso.jsx:63-70). Back: `CycleSectionResponse` no trae inscriptos; el roster (`/program-sections/{id}/roster`, AttendanceController.java:199-211) es solo DOCENTE | Alto: dato clave para decidir abrir otra comisión | Falta (campo `enrolledCount` en `CycleSectionResponse`, o endpoint staff de roster resumido) | M | Medio: consulta agregada y N+1 | Backend nuevo |
| 12 | Corregir bug: la pantalla de curso muestra solo la primera comisión y el primer horario | Curso.jsx:40, 78-87 (`secciones?.[0]`, `slots[0]`); Carrera.jsx:42,60-64 igual con el primer slot | Medio: un curso o comisión con varios días parece incompleto | Listo (la API devuelve todas) | S | Bajo | Ninguna |
| 13 | Ciclos con múltiples estados visibles a la vez: botón "Iniciar alta de ciclo" no pasa programId/courseId | Carrera.jsx:169, Curso.jsx:161 navegan a `nuevo-ciclo` sin preseleccionar la carrera/curso | Medio: obliga a elegir de nuevo lo que ya se eligió | Listo (front) | S | Bajo | Ninguna |

## Top 3 por valor
1. Pedir y seguir modificaciones de comisión (ítems 1, 2 y 3): hoy el preceptor no ve el detalle ni el motivo de rechazo y no puede iniciar la modificación desde el detalle.
2. Cupo ocupado por comisión (ítem 11): único dato decisivo que falta en backend.
3. Corregir la vista de curso con varias comisiones/horarios y preseleccionar la oferta al iniciar ciclo (ítems 12 y 13, de bajo costo).

## Huecos de backend
- `enrolledCount` (o equivalente) en `CycleSectionResponse` para staff (ítem 11).
- Paginación del listado de ciclos (ítem 7).
- Endpoint de cohortes fuera de `billing` si se quiere mostrar sin acoplarse al módulo pausado (ítem 9).

## Otros hallazgos
- La acción "Inscriptos" apunta a `StaffSectionRoster` (`frontend/src/features/workspace/routes.jsx:12`), cuyo backend de roster visible es DOCENTE-only en `AttendanceController`; no verifiqué qué endpoint alimenta esa pantalla (queda para la auditoría de esa ruta).

## No verificado
No se corrió la app ni los tests. No se confirmó si `GET /courses/{id}` devuelve `full` poblado, ni el endpoint que usa `StaffSectionRoster`. Las líneas del backend citadas con `~` son aproximadas dentro del archivo; el resto verificado por lectura en `origin/develop`.
