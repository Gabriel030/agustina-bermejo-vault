---
proyecto: agustina-bermejo-app
tipo: spec (funcional + técnica en una nota)
estado: borrador para revisión de Gabriel (14-nov-2026)
fecha: 2026-11-14
esfuerzo: M
prioridad: P2
---

# Calendario académico unificado del alumno

Índice: [[Indice]]. Relacionadas: [[Spec - Inicio del Director y del personal]], [[Spec - Notificaciones push de la PWA]].

## Paso previo obligatorio

`ux-advisor` revisa el diseño, Gabriel aprueba el mockup (Artifact, dirección B) y recién después se codifica. Esta spec define datos y contrato, no el diseño visual.

---

# Parte A — Funcional

## 1. Problema

El alumno tiene un horario semanal (texto) y no una vista con fechas: no ve de un vistazo las clases del mes, los feriados que las mueven, las clases canceladas, sus mesas de examen ni los vencimientos. El inventario del 14-nov lo lista como ausente ("hay horario semanal, no un calendario con fechas de exámenes y feriados"). La app responde "cuándo cursa" pero no "qué me toca esta semana".

## 2. Usuarios

Alumno (principal). Docente y preceptor ya tienen su calendario de oferta (`PreceptorCalendario.jsx`); no cambia. Fase posterior: el mismo contrato puede dar un calendario del docente.

## 3. Flujo

1. El alumno entra a Calendario (nueva entrada de menú o bloque en su Inicio).
2. Ve el mes (y la semana en celular) con eventos de cuatro tipos: clase, feriado, mesa de examen, vencimiento. Cada tipo con color y forma distintos (no solo color, por accesibilidad).
3. Filtra por tipo o por materia.
4. Toca un evento y ve el detalle (aula, horario, estado: por ejemplo "clase cancelada" o "inscripto a la mesa").
5. Si el evento es una mesa y puede anotarse, el detalle enlaza a la pantalla actual de mesas de examen.
6. Opcional: exportar el calendario a su agenda (archivo ICS o enlace de suscripción).

## 4. Alcance mínimo vs completo

- **Mínimo:** clases (derivadas del horario estructurado), feriados, clases canceladas y mesas de examen. Rango de fechas por consulta.
- **Completo:** vencimientos de cuotas (solo con facturación ON), fechas de cierre de inscripción de períodos, fechas de entrega de trabajos prácticos y parciales (hay `GradeItem.date`), exportación ICS, suscripción por enlace firmado.

## 5. Criterios de aceptación

- Dado un alumno inscripto a una comisión con horario lunes 18:00 a 20:00, cuando mira un mes, entonces ve una clase cada lunes del período, salvo feriados.
- Dado un feriado que cae un lunes, entonces ese lunes se muestra como feriado y no como clase.
- Dado que el docente canceló la clase del 17-nov, entonces aparece como "Clase cancelada" con su motivo si existe.
- Dado que el alumno está anotado a una mesa de examen el 10-dic, entonces aparece con el estado de su inscripción; las mesas canceladas o reprogramadas se reflejan.
- Dado un alumno sin inscripciones activas, entonces ve solo feriados y un mensaje claro, no una pantalla vacía.
- Dado que facturación está OFF, entonces no aparece ningún vencimiento.
- Un alumno nunca ve eventos de comisiones en las que no está inscripto.

## 6. Fuera de alcance

Edición de eventos por el alumno, recordatorios push (otra spec), calendario compartido con otros alumnos, sincronización bidireccional con Google Calendar.

---

# Parte B — Técnica

## 7. Contexto verificado (`origin/develop` 536254ea0)

- **Horario del alumno hoy:** `academicrecord/controller/MeAcademicRecordController.java:50` `GET /me/schedule` devuelve `MyScheduleResponse(generatedAt, items)` y cada ítem trae `schedule` como **texto libre** (`MyScheduleItemResponse`, campo `String schedule`). No sirve para armar fechas.
- **Horario estructurado existe:** tabla `section_schedule_slot` (`V62__classroom_and_structured_schedule.sql`): `subject_section_id` o `course_section_id`, `classroom_id`, `day_of_week`, `start_time`, `end_time`, con índice `(classroom_id, day_of_week)`. Falta un índice por sección (no verificado si otra migración lo agregó).
- **Feriados:** `academicstructure/controller/HolidayController.java:40` `GET /holidays`; `HolidayResponse(id, date, name, type, description)`. El front de asistencia ya bloquea feriados.
- **Clases canceladas:** `attendance/entity/ClassSession.java` (hay `ClassSessionAlreadyCanceledException`); la cancelación se hace desde la toma de asistencia del docente.
- **Mesas de examen:** `evaluation/controller/MeExamBoardRegistrationController.java:48` `GET /exam-boards`, `:55` `GET /exam-board-registrations`; `ExamBoardResponse` trae `examDate`, `registrationStart/End`, `classroom` (texto), `status`, `canceledAt`, `rescheduledFrom`.
- **Parciales y entregas:** `GradeItem` tiene `date` (según la spec de importación del 13-nov); la lectura del alumno es `GET /me/section-enrollments/{id}/grade-items`.
- **Vencimientos:** viven en facturación (apagada); no se verificó qué endpoint del alumno expone la fecha de vencimiento de cada cuota. Queda para la fase completa.
- **Períodos:** `Term` con `year`, `type`, fechas de inicio y fin; las clases se generan dentro de ese rango.

## 8. Decisiones

| # | Decisión | Motivo |
|---|---|---|
| C1 | El calendario se calcula **en el servidor**: `GET /me/calendar?from=&to=` | El front no debe reimplementar la regla "horario semanal menos feriados menos cancelaciones"; una sola fuente de verdad |
| C2 | Las clases se expanden en consulta (de `section_schedule_slot` × rango × feriados × `ClassSession` canceladas), sin tabla materializada | Los datos cambian poco y el rango es corto (un mes); evita sincronizar |
| C3 | Módulo de composición, el mismo `academicrecord` (ya compone horario y asistencia del alumno), con un caso de uso `ListMyCalendarEventsUseCase` | Ya depende de las `api` necesarias; no hace falta un módulo nuevo |
| C4 | Cada módulo aporta su fuente por `api`: horario y feriados (`academicstructure`), cancelaciones (`attendance`), mesas (`evaluation`) | Respeta Modulith |
| C5 | Rango máximo por consulta: 62 días | Acota costo y respuesta |
| C6 | Exportación ICS en fase completa con enlace firmado y revocable | Evita exponer el endpoint autenticado a una app externa |

**Patrón:** *Composite de fuentes* con un `CalendarEventSource` por tipo de evento (clase, feriado, mesa, vencimiento) en el módulo compositor, cada una concreta. Motivo: agregar un tipo nuevo (por ejemplo entregas) no toca el resto. Sin patrón adicional.

## 9. Modelo de datos y endpoints

Sin tablas nuevas en el mínimo.

```
GET /me/calendar?from=2026-11-01&to=2026-11-30
200 { "generatedAt": "...", "events": [
  { "type": "CLASS|HOLIDAY|EXAM_BOARD|DUE_DATE|ASSIGNMENT",
    "date": "2026-11-17", "startTime": "18:00", "endTime": "20:00",
    "title": "Programación I", "place": "Aula 3",
    "status": "SCHEDULED|CANCELED|REGISTERED|OPEN_FOR_REGISTRATION",
    "reason": null, "link": "/alumno/mesas-de-examen" } ] }
```

Reglas: el alumno sale del JWT (`CurrentStudentService`, no de la URL). Para cursos (`course_section`) y carreras (`subject_section`) se usan las dos ramas del check `chk_schedule_slot_exactly_one_section`. Migración sugerida solo si el plan de consulta lo pide: índice `section_schedule_slot (subject_section_id)` y `(course_section_id)` (verificar último Flyway en develop y master antes de numerar; hoy V246).

Frontend: `features/workspace/pages/AlumnoCalendario.jsx`, hook `useMyCalendar(from, to)`; reutilizar componentes de calendario de oferta si `components.md` los lista (a confirmar al armar el mockup; si no, componente nuevo justificado).

## 10. Seguridad y privacidad

Solo eventos propios. El ICS usa token de un solo propósito, revocable, no el access token. Los datos de otros alumnos nunca viajan. No incluir notas en el calendario.

## 11. Rendimiento

Presupuesto: p95 menor a 250 ms para un mes con 8 comisiones. Una consulta por fuente con filtros por rango; expansión de slots en memoria (decenas de filas). Mesas filtradas por `examDate` en el rango. Cache HTTP privado corto (`Cache-Control: private, max-age=60`); sin caché de servidor.

## 12. Cómo se prueba

- `classAppearsEveryWeekdayInTermRange`, `holidayRemovesClassOnThatDate`, `canceledSessionShownAsCanceledWithReason`, `examBoardShownWithRegistrationStatus`, `rescheduledBoardShowsNewDate`, `studentWithoutEnrollmentsSeesOnlyHolidays`, `otherStudentsSectionsNeverReturned`, `rangeOverLimitRejected`, `dueDatesHiddenWhenBillingOff`.
- Cubrir comisiones de curso y de carrera, y una comisión con dos slots el mismo día.
- Front: render de un mes, filtro por tipo, estado vacío, error de carga.

## 13. Esfuerzo, prioridad y preguntas abiertas

**Esfuerzo: M** (backend S-M, front M por la grilla mensual y la vista de celular). **Prioridad P2:** mejora diaria para el alumno y reutiliza datos existentes, pero no bloquea la operación ni diferencia frente al mercado (el informe lo trata como esperado-secundario); conviene después del Inicio del personal y del analítico.

| Pregunta | Recomendación |
|---|---|
| ¿Mostrar clases futuras más allá del período activo? | No; limitar al período vigente y al próximo si ya está publicado |
| ¿Vencimientos en el mínimo? | No, solo en el completo y con facturación ON |
| ¿ICS en el mínimo? | No; primero medir uso |
| ¿Las mesas muestran aula? | Sí, pero `ExamBoard.classroom` es texto libre (no clave a `classroom`); se muestra tal cual |
