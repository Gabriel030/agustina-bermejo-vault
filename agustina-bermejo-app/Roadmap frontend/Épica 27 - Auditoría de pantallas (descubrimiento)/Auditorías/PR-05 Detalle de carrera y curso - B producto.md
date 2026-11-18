---
proyecto: agustina-bermejo-app
tipo: auditoria
pantalla: PR-05
angulo: B producto
base: origin/develop
---

# PR-05 Detalle de carrera / curso (preceptor) - B producto

Pantallas: `PreceptorDetalleCarrera.jsx` y `PreceptorDetalleCurso.jsx` (`frontend/src/features/academic-structure/pages/`). Rutas `.../carreras/:programaId` y `.../cursos/:cursoId`.

**Qué hacen hoy.** Carrera: nombre, años, tabs Actuales/Anteriores de ciclos (`PreceptorDetalleCarrera.jsx:140-146,178-193`), cada ciclo con estado, creador, botón de reanudar, enlace al calendario y lista de comisiones (materia, titular, primer horario, cupo, estado, enlace a "Inscriptos", `:38-84`). Curso: igual pero solo el primer ciclo activo y solo la primera comisión (`PreceptorDetalleCurso.jsx:40,136-138`). El único dato del curso/carrera que se muestra es nombre y duración (`:168-175` / `:165`).

**Pregunta del rol:** "Para esta carrera/curso, ¿cómo está la oferta y qué tengo que hacer hoy?" (¿hay ciclo abierto?, ¿cuánta gente hay?, ¿qué está trabado?, ¿qué comisión está llena o vacía?).

## Ítems (ordenados por valor)

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Ocupación por comisión: "inscriptos / cupo" con barra y alerta de llena o casi vacía (hoy solo se ve el cupo) | Front `PreceptorDetalleCarrera.jsx:67-70`, `PreceptorDetalleCurso.jsx:65-68`; DTO `CycleSectionResponse.java` (solo `capacity`, sin conteo) | Muy alto: decide abrir otra comisión o cerrar inscripción | Falta: campo `enrolledCount` (y `waitlistCount`) en `CycleSectionResponse`; el dato existe vía inscripciones (`CourseCatalogFinder.hasCapacityFor`, `CourseResponse.full` ya lo calcula para cursos) | M | N+1 si se calcula por comisión: usar una query agrupada | Ninguna |
| 2 | Cabecera con ficha y estado de la oferta: estado activa/inactiva, visible en catálogo, modalidad, nivel, precio, fechas de inscripción abierta/cerrada (curso) | Front `PreceptorDetalleCarrera.jsx:168-175`, `PreceptorDetalleCurso.jsx:160-165`; DTO `ProgramResponse.java`, `CourseResponse.java` ya traen `status`, `visibleInCatalog`, `teachingMode`, `level`, `registrationStart/End`, `registrationOpen` | Alto: hoy el preceptor no sabe si la oferta está publicada ni si la inscripción está abierta sin salir de la pantalla | Listo (precio es del administrativo: ocultarlo o mostrarlo solo lectura) | S | Facturación pausada: no mostrar precios si el módulo está apagado | Decisión: ¿preceptor ve precio? |
| 3 | Cursos: ver todas las comisiones de todos los ciclos activos, no solo la primera (`secciones?.[0]` oculta el resto) | `PreceptorDetalleCurso.jsx:40,138` | Alto: pérdida de información silenciosa si un curso tiene 2+ comisiones o ciclos | Listo (`GET /academic-offering-cycles/{id}/sections` devuelve lista) | S | Regresión en tests de la pantalla | Reusar `FilaSeccion` de carrera |
| 4 | Acción "próximo paso" por ciclo: DRAFT sin comisiones -> "agregar comisión", sin docente -> "asignar docente", rechazado -> ver motivo y corregir. Semáforo de faltantes (sin docente, sin horario, sin aula) | `ResumeCycleButton`, `RejectionReasonNotice` (ya usados `:103,115`); `CycleSectionResponse.instructors/slots` permiten detectar faltantes | Alto: el preceptor arma ciclos; hoy debe abrir cada comisión para descubrir qué falta | Listo (los datos ya vienen; checklist se calcula en front) | S-M | Ninguno | Épica 4 Fase 3/4 |
| 5 | Mostrar todos los horarios de una comisión (hoy solo `slots[0]`) y todos los docentes (hoy solo el LEAD) | `PreceptorDetalleCarrera.jsx:42,60-64`, `PreceptorDetalleCurso.jsx:71-98` | Medio-alto: comisiones con 2 franjas semanales se ven incompletas | Listo | S | Ninguno | Ninguna |
| 6 | Avisar modificaciones pendientes con detalle (qué horario propone, desde cuándo) y motivo de rechazo previo, no solo la pastilla "Modificación pendiente" | `PreceptorDetalleCarrera.jsx:51-55`; `CycleSectionResponse.pendingModification`, `lastRejectionReason` sin usar | Medio: sigue el flujo de aprobación con el director | Listo | S | Ninguno | Ninguna |
| 7 | Solicitudes de inscripción pendientes de esta carrera/curso (contador y enlace a la bandeja filtrada) | No existe en la pantalla; backend `GET /program-enrollment-applications` (`ProgramEnrollmentApplicationController.java:121`) y cursos | Alto para administrativo, medio para preceptor | Parcial: hay listado, falta confirmar filtro por `programId`/`courseId` y rol permitido | M | Permisos: la aprobación es de otro rol | Decidir si el preceptor ve solicitudes |
| 8 | Lista de espera del curso (cantidad y fecha límite) | `Course.java:75` (`waitlistDeadlineOffsetDays`), `CourseCatalogFinder.java:70`; no hay endpoint de lectura para staff | Medio | Falta: endpoint o campo `waitlistCount` | M | Reembolso por vencimiento de waitlist está diferido (memoria: gaps de facturación) | Ítem 1, facturación |
| 9 | Cohortes abiertas de la carrera (años de ingreso con admisión abierta) | `GET /programs/{id}/cohorts` (`ProgramYearBillingTemplateController.java:119`), hook `useOpenProgramCohorts` solo se usa en el flujo alumno | Medio | Listo, pero la cohorte nace de plantillas de facturación | S | Depende de facturación (pausada) | Facturación |
| 10 | Plan de estudios / temario en lectura (materias, correlativas) para consultar sin ir al CRUD | Hooks `useProgramaPlanDeEstudio`, `useCursoTemario` (`useCatalogo.js:54-60`); `GET /programs/{id}/subjects`, `/program-subjects/{id}/prerequisites` | Medio: el preceptor responde dudas de alumnos | Listo | S-M | Ninguno | Ninguna |
| 11 | Cerrar ciclo / archivar desde el detalle y ver quién aprobó y cuándo (`decidedByName`, `decidedAt`) | `AcademicOfferingCycleResponse` ya los trae; pantalla solo muestra "Creado por" (`:100`) | Bajo-medio: trazabilidad | Listo para lectura; cierre de ciclo: no verifiqué endpoint (no figura en `AcademicOfferingCycleController`) -> Falta | S (lectura) / M (cierre) | Ninguno | Decisión de producto |
| 12 | Resumen del ciclo con alertas: asistencia promedio y riesgo de deserción por comisión | Backend `GET /section-enrollments/{id}/attendance/risk` (`AttendanceController.java:187`) es por alumno, solo docente/alumno | Alto (25.D: tablero de deserción) pero fuera del alcance de esta pantalla | Falta: agregado por comisión para staff | L | Permisos nuevos | Épica 25.D |

## Modalidad de cursada
Sí cambia la pantalla. La spec "Modalidad de cursada" (Épica 4) agrega a `CycleSectionResponse` los campos `delivery`, `meetingUrl` y `teachingMode` del ciclo congelado. En `origin/develop` esos campos NO están en `CycleSectionResponse.java` (verificado: solo `instructors`, `slots` con `classroomName`). Hoy `classroomName` se muestra siempre (`PreceptorDetalleCarrera.jsx:62`, `PreceptorDetalleCurso.jsx:78`); con franjas online habrá que mostrar "Online" + enlace y la modalidad en la cabecera. `ProgramResponse/CourseResponse.teachingMode` ya existen (ítem 2).

## Facturación
La pantalla no depende de facturación hoy. Solo los ítems 2 (precio), 8 y 9 la tocan; mantenerlos tras el interruptor de módulo.

## Top 3 por valor
1. Ítem 1: ocupación inscriptos/cupo por comisión (requiere un campo nuevo en backend).
2. Ítem 3 + 5: dejar de ocultar comisiones, horarios y docentes (todo listo en backend, esfuerzo S).
3. Ítem 2 + 4: cabecera de estado de la oferta y semáforo de "qué falta" por ciclo (backend listo).

## Huecos de backend
- `enrolledCount` y `waitlistCount` en `CycleSectionResponse` (ítems 1, 8).
- Endpoint de cierre de ciclo (no figura en `AcademicOfferingCycleController`; ítem 11).
- Agregado de asistencia/riesgo por comisión para staff (ítem 12).
- Campos de modalidad (`delivery`, `meetingUrl`) en la respuesta de comisiones: spec escrita, no mergeada.

## Decisiones para Gabriel
- ¿El preceptor debe ver precio y solicitudes de inscripción, o es solo del administrativo?
- ¿Quién cierra un ciclo y cuándo (hoy no hay endpoint)?
- ¿Se unifican las dos pantallas (comparten el 80 % del código: `CICLO_STATUS_CONFIG`, `PanelCiclo`/`SeccionDetalle`)?

## No verificado
No corrí la app ni los tests; no abrí la UI. No verifiqué filtros del listado de solicitudes (ítem 7) ni la existencia de un endpoint de cierre de ciclo fuera de `AcademicOfferingCycleController`. Todo se leyó en `origin/develop`.
