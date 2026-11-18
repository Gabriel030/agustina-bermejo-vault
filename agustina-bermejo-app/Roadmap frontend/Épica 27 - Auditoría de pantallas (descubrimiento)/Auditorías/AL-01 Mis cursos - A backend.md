# AL-01 Mis cursos - A backend (backend hacia pantalla)

Base: `origin/develop`. Pantalla: `/alumno/mis-cursos` → `frontend/src/features/enrollment/pages/AlumnoMisCursos.jsx` (el inventario decía "Placeholder en este worktree": en develop la página existe, ruta en `frontend/src/features/enrollment/routes.jsx:28`). Hook único: `useMisCursos` → `GET /me/course-enrollments` (`frontend/src/features/enrollment/hooks/useStudentEnrollment.js:33-35`).

## Qué usa hoy la pantalla
Solo 5 campos de `MyCourseEnrollmentResponse` (`backend/src/main/java/com/red_escuela/backend/enrollment/dto/MyCourseEnrollmentResponse.java:9-11`): `id`, `courseName`, `status`, `enrollmentDate`, `progressPercent` (`AlumnoMisCursos.jsx:26-41`). Dos pestañas (En curso / Terminados) por filtro local de estado (`lib/courseEnrollmentStatus.js:1,14`). La card no es clickeable: no hay pantalla de detalle de curso.
No usa: `courseId`, `studentId`, `completionDate`.

## Hallazgo central
La familia `/me/course-section-enrollments` (5 endpoints, `backend/src/main/java/com/red_escuela/backend/academicrecord/controller/MeCourseSectionEnrollmentController.java:22,46-69`) está en `contracts/openapi.json` y **no tiene ningún consumidor en el front** (grep de `me/course-section` en `frontend/src`: 0 resultados). Equivalente de carreras (`/me/section-enrollments/...`) sí se usa (`features/attendance/hooks/useStudentAttendance.js:5-17`, `AlumnoMateriaDetalle`). El alumno de cursos no puede ver asistencia, notas, comisión ni docentes de su curso.

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Detalle de curso (card clickeable) con sus módulos/comisiones: comisión, horario, docente titular y adjunto, estado, intento, fecha de alta/baja | Back: `MeCourseSectionEnrollmentController.java:46-54` (`GET /me/course-section-enrollments?courseEnrollmentId=` y `/{id}`); DTO `academicrecord/dto/StudentCourseSectionEnrollmentResponse.java:10-14` (`sectionName`, `courseSubjectName`, `schedule`, `instructorTitular`, `instructorAdjunto`, `status`, `attemptNumber`, `enrolledAt`, `droppedAt`). Front: sin consumidor; card en `AlumnoMisCursos.jsx:25-43` | Muy alto: hoy "Mis cursos" no responde dónde/cuándo/con quién cursa | Listo | M (ruta nueva `/alumno/mis-cursos/:id` + hook; copiar patrón de `AlumnoMateriaDetalle.jsx`) | Bajo: solo lectura, scope por `CurrentStudentService` (`:24,48`) | Ítem 2-4 cuelgan de este detalle |
| 2 | Asistencia del curso por módulo: lista de clases con estado | Back: `MeCourseSectionEnrollmentController.java:56-59` (`/{id}/attendance`); DTO `StudentAttendanceResponse.java:10-13` (`classDate`, `status`, `justificationReason`, `justificationAttachmentUrl`, `justifiedAt`, `justificationRejectionReason`) | Alto: es lo que el alumno consulta más | Listo | M (reusar `SeccionAsistencia.jsx` de `features/attendance/components`, hoy atada a `/me/section-enrollments`) | Bajo | Ítem 1 |
| 3 | Aviso de riesgo de quedar libre (% de inasistencia vs. máximo) | Back: `MeCourseSectionEnrollmentController.java:61-64`; DTO `StudentAttendanceRiskResponse.java:8-9` (`calculable`, `libre`, `absencePercent`, `maxAbsencePercent`). Front análogo para carreras: `useStudentAttendance.js:11-17` | Alto: prevención accionable, evita sorpresas | Listo | S (hook nuevo + badge en la card; reusa componente de carreras) | Bajo | Ítem 1 (S si se pone solo en la card) |
| 4 | Notas del curso (parciales, finales) por módulo | Back: `MeCourseSectionEnrollmentController.java:66-69` (`/{id}/grade-items`); DTO `StudentGradeItemResponse.java:10-12` (`type`, `sequenceNumber`, `score`, `date`, `examBoardId`); nota final: `finalScore`, `finalGradeType` en `StudentCourseSectionEnrollmentResponse.java:11-12` | Alto: el alumno de curso hoy no ve ninguna nota | Listo | M | Bajo; `Grade` es VO compartido (formatear con el helper de notas existente) | Ítem 1 |
| 5 | Justificar inasistencia de curso con comprobante | Back: `POST /me/attendance/{id}/justify` (openapi); front lo usa solo en carreras: `useStudentAttendance.js:21-30`, `SeccionAsistencia.jsx:98`. Hay que verificar que el backend acepte ids de asistencia de curso | Medio-alto | Parcial: endpoint existe; falta confirmar cobertura de asistencias de curso (no verificado) | S si ítem 2 ya existe | Medio: archivos subidos | Ítem 2 |
| 6 | Mesas de examen del curso (inscribirse/desinscribirse, ver mis inscripciones) | Back: `evaluation/controller/MeExamBoardRegistrationController.java:48,55,64,73` (`GET /me/exam-boards?subjectId=`, `GET/POST /me/exam-board-registrations`, `POST .../{id}/withdraw`). Front: `features/evaluation/hooks/useStudentExams.js:13-29`, ya en uso para carreras | Medio: depende de si los cursos tienen mesas (no verificado) | Parcial | M | Medio | Confirmar con Gabriel si los cursos rinden mesa |
| 7 | Mostrar fecha de finalización en la pestaña Terminados | Back: `completionDate` en `MyCourseEnrollmentResponse.java:11`; front solo muestra `enrollmentDate` (`AlumnoMisCursos.jsx:39`) | Medio: da sentido a "Terminados" | Listo | S | Bajo | Ninguna |
| 8 | Mostrar módulos pendientes ("te faltan 2 módulos: X, Y") junto a la barra de progreso | Back: `CourseEnrollmentService.calculateProgress` (`enrollment/service/CourseEnrollmentService.java:266-280`) devuelve `modulosPendientes`; expuesto en `GET /course-enrollments/{id}/progress` (consumido por staff en `features/identity/hooks/useStudentAcademicRecord.js:33`) pero **no hay versión `/me`** | Medio | Falta (endpoint `/me/course-enrollments/{id}/progress`); alternativa: derivarlo del ítem 1 | M (back S + front S) | Bajo | Ítem 1 (si se deriva, no hace falta backend) |
| 9 | Distinguir en la card la espera: "En lista de espera" con fecha límite | Back: `Course.waitlistDeadline()` (`academicstructure/entity/Course.java:76,130-132`); no está en `MyCourseEnrollmentResponse`. Front hoy solo rotula `WAITLISTED` (`courseEnrollmentStatus.js:7`) | Medio: sin dato el alumno no sabe cuánto esperar | Falta (campo `waitlistDeadline` en la respuesta, y posición en la lista si se quiere) | M | Bajo | Gap de reembolso por vencimiento de waitlist ya diferido (memoria de facturación) |
| 10 | Datos propios del curso en la card: horario, modalidad (presencial/online/híbrida), duración | Back: `Course.schedule`, `teachingMode`, `durationMonths` (`Course.java:49,73,83`); `MyCourseEnrollmentResponse` solo trae `courseId`/`courseName` | Medio: la modalidad cambia lo que el alumno debe hacer (ir al aula o conectarse) | Falta en esta respuesta (ya existen en catálogo público: ver `useCatalogo.js`); se puede resolver en front con `courseId` + catálogo, o ampliando el DTO | S-M | Bajo | Épica 4 "Modalidad de cursada" Fase 4 |
| 11 | Darse de baja del curso desde la pantalla | Back: `POST /course-enrollments/{id}/withdraw` existe pero es solo ADMINISTRATIVO/DIRECTOR (`enrollment/controller/CourseEnrollmentController.java:47-48`); para carreras sí hay baja del alumno (`MeEnrollmentController.java:145`) | Medio | Falta (endpoint `/me/course-enrollments/{id}/withdraw`) y regla de negocio | M | Alto: tiene impacto en facturación (pausada) y reembolsos | Decisión de Gabriel + módulo billing |
| 12 | Ver facturas/estado de pago del curso desde la card | Back: `GET /me/course-enrollments/{id}/invoices` (openapi), consumido en `frontend/src/hooks/useBilling.js:13-14` pero no linkeado desde esta pantalla | Medio | Listo | S (link a `/alumno/pagos/curso/:id`) | Módulo billing pausado: el enlace puede mostrar poco | Facturación fuera del MVP; ocultar si el módulo está apagado |

## Modalidad de cursada
La pantalla hoy ignora la modalidad. `Course.teachingMode` existe en el backend (`Course.java:83`, enum IN_PERSON/ONLINE/HYBRID) y la Fase 4 de la Épica 4 prevé horarios derivados de franjas (`slots`) y "clase online" en asistencia para alumno. Cuando exista, el detalle (ítems 1-2 y 10) tiene que mostrar el enlace/aula según modalidad. Hoy `schedule` es texto legado.

## Dependencia de facturación
Ítems 1-8 no dependen de facturación. 11 y 12 sí (módulo pausado). El filtrado de "Terminados" por estado incluye `WITHDRAWN`/`WAITLIST_EXPIRED`/`FAILED` mezclados con `APPROVED` (`courseEnrollmentStatus.js:1`): un alumno dado de baja o con espera vencida aparece en "Terminados" junto a los aprobados (hallazgo de UX, sin cambio de backend).

## Top 3 por valor
1. Ítem 1: detalle de curso con comisión, horario y docentes (backend listo, sin consumidor).
2. Ítems 2 + 3: asistencia y riesgo de quedar libre del curso.
3. Ítem 4: notas del curso.

## Huecos de backend (lo que no existe)
- `/me/course-enrollments/{id}/progress` con módulos pendientes (ítem 8).
- `waitlistDeadline` / posición en espera en `MyCourseEnrollmentResponse` (ítem 9).
- Modalidad/horario en `MyCourseEnrollmentResponse` (ítem 10), o resolverlo con el catálogo.
- Baja de curso iniciada por el alumno (ítem 11).

## Decisiones para Gabriel
- ¿Los cursos rinden mesas de examen (ítem 6) o la nota final sale del último módulo?
- ¿El alumno puede darse de baja solo de un curso (ítem 11) y con qué efecto en cuotas?
- ¿"Terminados" debe separar Aprobado de Dado de baja / Espera vencida?

## No verificado
No se corrió la app ni los tests. No se verificó que `POST /me/attendance/{id}/justify` acepte asistencias de curso (ítem 5), ni si los cursos usan mesas (ítem 6). Las líneas de `contracts/openapi.json` se confirmaron por la lista de paths, no por esquema completo. Pendiente: fusionar en la tabla de la Épica 28 y marcar la fila AL-01 como "hecha" (no hecho en esta nota, solo lectura).
