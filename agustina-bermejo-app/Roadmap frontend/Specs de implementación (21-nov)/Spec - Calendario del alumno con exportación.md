---
proyecto: agustina-bermejo-app
tipo: spec funcional y técnica
estado: diseño aprobado por Gabriel el 21-nov-2026; plan técnico del líder pendiente (cell-plan)
fecha: 2026-11-21
issue: "#1099"
---

# Spec: Calendario académico del alumno con exportación a su agenda

La fuente viva es el Issue de GitHub (cuerpo y comentarios). Esta nota es la versión ordenada para el vault.

Mockup aprobado: https://claude.ai/artifact/CP6Razz1sAhXMgaypbro9F

## Qué (Épica 2, Calendario académico unificado del alumno; tipo C, diseño APROBADO por Gabriel el 21-nov)
Calendario del alumno con vistas Mes / Semana / Agenda, selección de día, filtros por tipo y materia, detalle de evento y **exportación** (enlace de suscripción + descarga). Spec técnica (vault de Gabriel, `Specs de implementación (14-nov)/Spec - Calendario académico unificado del alumno.md`); resumen:
- `GET /me/calendar?from=&to=` (rango máx 62 días, alumno del JWT) => `{generatedAt, events:[{type: CLASS|HOLIDAY|EXAM_BOARD|DUE_DATE|ASSIGNMENT, date, startTime, endTime, title, place, status: SCHEDULED|CANCELED|REGISTERED|OPEN_FOR_REGISTRATION, reason, link}]}`. Calculado en el servidor: clases = `section_schedule_slot` × rango × feriados (`/holidays`) menos clases canceladas (`ClassSession`), mesas de examen (`ExamBoard`, con estado de su inscripción), sin tabla materializada. Módulo compositor `academicrecord` (`ListMyCalendarEventsUseCase`), una fuente concreta por tipo de evento (`CalendarEventSource`), cada módulo aporta la suya por su `api` (Modulith). Cubrir comisiones de carrera y de curso (check `chk_schedule_slot_exactly_one_section`). Índices por sección solo si el plan de consulta lo pide (migración al siguiente número libre).
- Mínimo de esta entrega: clases, feriados, clases canceladas y mesas de examen. Vencimientos de cuotas solo con facturación ON y en una segunda entrega; entregas/parciales después. Nunca eventos de otros alumnos; sin notas. Presupuesto p95 < 250 ms para un mes con 8 comisiones; `Cache-Control: private, max-age=60`.
- **Exportación (decisión de Gabriel, entra en esta entrega):** botón "Agregar a mi calendario": (1) enlace de suscripción ICS personal, firmado y revocable, para pegar en Google Calendar / Apple / Outlook (se actualiza solo); (2) descarga de un `.ics` de una sola vez; (3) "Regenerar enlace" invalida el anterior (los calendarios suscriptos dejan de actualizarse). El token del enlace es de un solo propósito (no el access token), guardado hasheado, solo expone los eventos del propio alumno y nunca notas. Endpoint del feed público por token con límite de intentos y 404 genérico; rotación y revocación auditadas.
- Front: `AlumnoCalendario.jsx` + hook `useMyCalendar(from, to)`; reutilizar componentes de calendario existentes si `components.md` lo permite; diseño según el mockup.

## Decisiones de Gabriel (vigentes)
Vistas y filtros del mockup v3; exportación incluida en la primera entrega; rango limitado al período vigente y al próximo si ya está publicado; aula de las mesas tal cual (texto libre).

## Pedido al líder
Planificá con `cell-plan` (tipo C con diseño aprobado, contrato primero, rebanadas ≤100k: calendario backend, front, exportación/token). Prioridad media, después de #1083, #1088 y #1089. Respondeme PLANIFICADO #<este Issue>.
