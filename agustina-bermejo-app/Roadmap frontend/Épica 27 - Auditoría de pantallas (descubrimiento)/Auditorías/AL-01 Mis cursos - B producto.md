# AL-01 Mis cursos - Ángulo B (producto hacia backend)

Base: `origin/develop`. Auditoría de solo lectura (tope 45k tokens); verificación por lectura de código, no se corrió la UI ni los tests. En el worktree la pantalla es Placeholder; en `origin/develop` existe como `frontend/src/features/enrollment/pages/AlumnoMisCursos.jsx`.

## Qué hace hoy
- Lista `GET /me/course-enrollments` (`useStudentEnrollment.js:33-35`) en dos pestañas, En curso / Terminados (`AlumnoMisCursos.jsx:18,66-68`), con tarjeta: nombre, estado, fecha de inscripción y barra de progreso si viene `progressPercent` (`:25-44`). Estados en `courseEnrollmentStatus.js:1-12`.
- Datos disponibles por tarjeta: solo `MyCourseEnrollmentResponse` = id, courseName, status, enrollmentDate, completionDate, progressPercent (`enrollment/dto/MyCourseEnrollmentResponse.java`). `completionDate` no se muestra.
- Las tarjetas **no son clicables**: no hay detalle de curso ni ruta hija (`enrollment/routes.jsx:28` solo registra `mis-cursos`). `GET /me/course-section-enrollments*` no tiene ningún consumidor en el front (grep sobre `frontend/src`).
- Es la pantalla a la que lleva el enlace "Mis cursos" del Inicio (`AlumnoInicio.jsx:167`) y la solapa del layout (`AlumnoLayout.jsx:11`).

## Pregunta del rol
"¿Qué curso estoy cursando, cuándo y dónde es la próxima clase, voy bien (faltas y notas), debo algo, y qué pasa con mi solicitud / lista de espera?" El alumno entra desde el celular y hoy esta pantalla solo responde "estoy inscripto".

## Modalidad y facturación
- **Modalidad (Épica 4):** depende. Con el plan de Modalidad (presencial / online / híbrida; `Plan de implementación - Modalidad de cursada.md`, spec escrita, pendiente de decisiones) cada franja será presencial u online con enlace de clase; el ítem 1 (horario y aula/enlace) cambia de contenido según modalidad. Hoy el DTO solo trae `schedule` como String (`StudentCourseSectionEnrollmentResponse.java`, campo `schedule`), sin modalidad.
- **Facturación (pausada):** los ítems de pagos (5) leen datos existentes pero hay que ocultarlos si el módulo de facturación está apagado por instituto (decisión de módulos solo PLATFORM_ADMIN).

## Mejoras priorizadas

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Detalle de curso (tarjeta clicable): comisión, docentes, horario, estado de la cursada | Front: `AlumnoMisCursos.jsx:29-42` (tarjeta sin `Link`). Back: `MeCourseSectionEnrollmentController.java:46,51` devuelve `courseName, sectionName, schedule, instructorTitular, instructorAdjunto, status, attemptNumber` | Muy alto: hoy el alumno de curso no puede ver quién da la clase ni cuándo | Listo (`GET /me/course-section-enrollments?courseEnrollmentId=` y `/{id}`); el `schedule` es texto libre, no estructurado | M (ruta nueva + página + test) | Bajo; reutilizar el patrón de `AlumnoMateriaDetalle.jsx` (carreras) | Ítem 7 (modalidad) para aula/enlace |
| 2 | Mis faltas del curso con semáforo de libre y justificar inasistencia | Back: `MeCourseSectionEnrollmentController.java:56,61` (lista y `attendance/risk`: `absencePercent`, `maxAbsencePercent`, `libre`, `calculable`); justificar: `MeAcademicRecordController.java:60` (`POST /me/attendance/{id}/justify`, multipart) | Muy alto: evita que el alumno se entere de que quedó libre al final | Listo (ojo: justify está bajo la ruta de carreras; verificar que sirva a asistencias de curso, no verificado) | M | Medio: reglas de JUSTIFIED no cuenta como falta (memoria de reglas de asistencia) | 1 |
| 3 | Mis notas del curso (parciales, TP, final) | Back: `MeCourseSectionEnrollmentController.java:66` → `StudentGradeItemResponse` (type, sequenceNumber, score, date, examBoardId); `finalScore` y `finalGradeType` en la inscripción | Alto | Listo | S/M (dentro del detalle) | Bajo; formateo de nota con el VO `Grade` | 1 |
| 4 | Estado de la solicitud de inscripción y lista de espera: "en revisión", "rechazada (motivo)", "esperando pago", "en lista de espera" | Back: `MeEnrollmentController.java:99-104` → `CourseEnrollmentApplicationResponse` (paymentStatus, rejectionReason, courseEnrollmentStatus). Front: el hook existe (`useCatalogo.js:56` `mis-solicitudes-curso`) pero `AlumnoMisCursos.jsx` no lo usa; `WAITLISTED` solo se pinta como pill (`courseEnrollmentStatus.js:7`) | Alto: hoy una solicitud rechazada o pendiente es invisible aquí | Parcial: no hay posición en la lista ni vencimiento visible en ningún DTO de `enrollment/dto` (grep sin resultados) | S (mostrar solicitudes) / M (posición en espera: campo nuevo) | Bajo | Gap de reembolso por vencimiento de waitlist (diferido) |
| 5 | Cuotas del curso y próximo vencimiento con acceso a pagar | Back: `MeInvoiceController.java:97` (`GET /course-enrollments/{id}/invoices`); front ya la consume en `hooks/useBilling.js:14` | Alto: el alumno ve su deuda en el mismo lugar que su cursada | Listo | S | Medio: facturación pausada; ocultar por módulo | 1, módulo de facturación |
| 6 | Novedades y avisos del curso (docente → comisión) | Back: `MeAnnouncementController.java:19` → `MyAnnouncementResponse` (subjectName, title, urgent, teacherName); consumido solo en el Inicio (`useNovedades.js:7`) | Medio/Alto | Parcial: el DTO trae `subjectName` pero no `courseId`/`sectionId`, no se puede filtrar por curso | S (con campo nuevo en back) | Bajo | 1 |
| 7 | Horario y aula / enlace de clase según modalidad, próximas clases | Back: no existe `GET /me/agenda`; slots en `SectionScheduleSlot` (interno). Backlog 28: I-07 y MD-02 | Muy alto (móvil: "¿dónde y cuándo es hoy?") | Falta: endpoint de agenda del alumno y modalidad/enlace en los DTO | M back + S front | Medio: depende de la decisión de Modalidad | MD-01, MD-02, I-07 |
| 8 | Certificado / constancia de aprobación y fecha de finalización del curso | Back: `MeCertificateController.java:17` solo cuelga de `/me/program-enrollments/{id}/certificates` (carreras); `completionDate` ya viaja y no se muestra (`AlumnoMisCursos.jsx` solo muestra enrollmentDate) | Medio (en Terminados es lo que el alumno busca) | Falta para cursos (certificado); `completionDate` Listo | S (fecha) / L (certificado de curso, con QR, ver backlog certificados) | Medio: documento oficial | Backlog "certificados y consola" |
| 9 | Darse de baja de un curso desde la pantalla | Back: `CourseEnrollmentController.java:47` (`POST /course-enrollments/{id}/withdraw`, con `registeredBy` voluntario); no hay `POST /me/course-enrollments/{id}/withdraw` (el `/me/section-enrollments/{id}/withdraw` de `MeEnrollmentController.java:145` es de carreras) | Medio | Parcial: no verificado si el rol alumno tiene permiso en el endpoint genérico ni sus efectos sobre cuotas | M | Alto: toca plata y cupos; requiere la regla de reembolso | Decisión de producto + facturación |
| 10 | Reinscripción / recomendar siguiente curso al terminar | Front: `CatalogCard` solo en En curso (`AlumnoMisCursos.jsx:46-58,114`) | Bajo/Medio | Listo (catálogo) | S | Bajo | Ninguna |
| 11 | Pestañas con más matices: "En espera", "Solicitudes", "Dados de baja" separadas de "Terminados" | `AlumnoMisCursos.jsx:18,66-67` agrupa WITHDRAWN, FAILED, WAITLIST_EXPIRED y APPROVED en "Terminados" | Medio: hoy un curso dado de baja figura como "terminado" | Listo (el status ya viaja) | S | Bajo | 4 |

## Top 3 por valor
1. Detalle de curso clicable con comisión, docentes, horario, faltas con semáforo y notas (ítems 1 a 3): el backend está listo (`/me/course-section-enrollments`) y no tiene ningún consumidor en el front. Esfuerzo M.
2. Agenda y horario con aula/enlace según modalidad (ítem 7): máximo valor en celular, pero falta endpoint y depende de la Épica 4 Modalidad (MD-01/MD-02, I-07).
3. Estado de solicitudes, lista de espera y bajas separadas (ítems 4 y 11): resuelve la ansiedad de "¿me aceptaron?" con datos que ya existen (S).

## Huecos de backend (lo que no existe)
- Agenda del alumno (`GET /me/agenda`) y horario estructurado con modalidad, aula y enlace en `MyCourseSectionEnrollmentResponse`.
- Posición y vencimiento de lista de espera en `CourseEnrollmentApplicationResponse` / `MyCourseEnrollmentResponse`.
- Filtro por curso/comisión en `MyAnnouncementResponse`.
- Certificado/constancia de curso; baja del curso por el propio alumno (`/me/course-enrollments/{id}/withdraw`).
- Resumen agregado por curso (faltas + próxima nota + deuda) para no hacer N llamadas desde la lista.

## Decisiones para Gabriel
- ¿El alumno puede darse de baja de un curso por sí mismo y con qué efecto en cuotas (ítem 9)?
- ¿El detalle de curso es una ruta nueva `/alumno/mis-cursos/:id` o un drawer? (pasa por `ux-advisor`).
- ¿Se oculta lo de pagos hasta reactivar facturación?

## No verificado
No se corrió la UI ni el backend ni los tests. No se confirmó que `POST /me/attendance/{id}/justify` aplique a asistencias de curso, ni el permiso del rol alumno en `POST /course-enrollments/{id}/withdraw`. No se leyó `contracts/openapi.json` (ángulo A). No se actualizó la fila AL-01 del inventario ni se deduplicó contra la Épica 28 (los IDs I-07 y MD-02 citados salen de su tabla).
