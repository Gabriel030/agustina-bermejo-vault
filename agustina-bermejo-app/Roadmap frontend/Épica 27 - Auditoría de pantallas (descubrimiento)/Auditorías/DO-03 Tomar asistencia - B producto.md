# DO-03 Tomar asistencia - Ángulo B (producto hacia backend)

Base: `origin/develop`. Auditoría de solo lectura por lectura de código; **no se corrió la app ni los tests**. Ruta `/docente/tomar-asistencia`, página `frontend/src/features/attendance/pages/DocenteTomarAsistencia.jsx`.

## Pregunta del rol
"Entro al aula, quiero pasar lista en 30 segundos desde el celular, ver quién está en riesgo de quedar libre, corregir un error sin burocracia y no perder lo que cargué."

## Estado actual (verificado)
- Selector de comisión (`DocenteTomarAsistencia.jsx:813-874`) y 4 pestañas: Asistencia, Historial, Reporte, Exportar. Sin comisión preseleccionada: siempre hay que elegir.
- Pasar lista: chips Presente/Tarde/Ausente por alumno (`:28-30`, `FilaAlumno :62-90`), "Marcar todos presentes" con confirmación (`:245,295`), buscador por nombre/DNI (`:141`), temario y observaciones (`:102-103`), cancelar clase (`:174,308`), alerta "en riesgo de libre" por alumno (`:70`).
- Lo ya guardado queda bloqueado (`deshabilitada={... estadosGuardados != null}`, `:266`); para cambiarlo hay que pedir modificación al preceptor/administrativo (`ModalSolicitarModificacion :324`, `useDocenteAsistencia.js:72`). Backend: `Attendance.record` lanza `AttendanceAlreadyRecordedException` si el estado cambia (`attendance/entity/Attendance.java:93-99`).
- Fecha de clase: por defecto hoy (`localIsoDate()` `:98`), sin saber si hoy corresponde clase.

## Modalidad de cursada
Cambia la pantalla. La nota `Épica 4 .../Modalidad de cursada/Fase 4` prevé que al abrir una `ClassSession` se completen modalidad (`delivery`) y aula desde la franja del día, y marca "clase online" en asistencia; hoy `ClassSession` tiene `classroom/startTime/endTime` (`attendance/entity/ClassSession.java:52-58`) y nadie los escribe, y no existe campo de modalidad. Pregunta abierta Q11 (asistencia online manual vs. integración con videollamada) sin resolver. La pantalla tampoco distingue hoy comisión presencial/virtual/híbrida.

## Facturación
No depende de facturación (pausada). Único cruce: un alumno moroso igual figura en el roster; no hay regla pedida de ocultarlo, y no conviene mostrar mora al docente (privacidad).

## Ítems priorizados

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | "Mis clases de hoy": al entrar, el docente ve sus comisiones del día con horario y aula, y un toque lo lleva a pasar lista (con indicador "falta tomar" / "tomada"). Hoy hay que elegir comisión a mano y no se sabe si hoy hay clase. | Front `DocenteTomarAsistencia.jsx:813-874`; `GET /me/teaching-sections` devuelve solo `id,type,subjectName,sectionName,termStart/End` (`academicstructure/dto/TeachingSectionResponse.java`); franjas en `academicstructure/entity/SectionScheduleSlot.java:30-40` y `api/SectionScheduleFinder.java:19`, sin endpoint | Muy alto: es el punto de entrada diario; reemplaza el Inicio placeholder del docente (ver Dashboard B) | Parcial: franjas existen, falta endpoint "agenda de hoy" (comisión, franja, aula, estado de asistencia del día) | M (backend S/M + front M) | Bajo; solo lectura, filtrado por docente | Épica 4 Fase 4 (horarios del docente); DO-01 Inicio |
| 2 | Modo "pasar lista rápido" pensado para celular: un alumno por vez o lista con swipe, todo en una pantalla sin tabs, guardado con un solo botón fijo. Los chips actuales ocupan varias líneas por alumno en pantallas chicas. | `FilaAlumno :62-90` (flex-wrap con 3 chips + contador) | Alto: uso real es en el aula, de pie, con el teléfono | Listo (mismo `POST .../attendance`) | M | Bajo; requiere mockup con `ux-advisor` | Ninguna |
| 3 | No perder la carga: borrador local de la lista si se cae la señal o se cierra la pestaña, y reintento al volver la conexión. Hoy los estados viven en `useState` (`:101`) y el error de guardado dice "los cambios siguen acá" (`:170`) pero se pierden al recargar. | `DocenteTomarAsistencia.jsx:101,165-170` | Alto: el aula suele tener mala señal; perder 30 alumnos tildados es frustrante | Listo (el POST es por fecha; verificar idempotencia: reenviar el mismo estado no falla, solo cambiar uno ya guardado falla, `Attendance.java:93-99`) | M | Medio: datos de alumnos en almacenamiento local (caducar, no persistir tras logout); ligado a PWA 25.E | Épica 25.E (cola offline), Épica 24 (reintentos) |
| 4 | Corregir un error de carga el mismo día sin pedir autorización: ventana de edición (p. ej. hasta fin del día o 24 h) en la que el docente cambia su propio registro. Hoy cualquier cambio exige solicitud al preceptor. | Bloqueo front `:266`; backend `Attendance.record` `entity/Attendance.java:93-99`, `ModalSolicitarModificacion :324` | Alto: un toque equivocado genera trabajo al preceptor y al docente | Falta: regla de ventana (parámetro por instituto) en `record` / `SectionAttendanceRecorder` y evento de auditoría | M | Medio: integridad del registro de asistencia (legal); decisión de producto | Decisión de Gabriel: ventana y si queda auditado quién/cuándo cambió |
| 5 | Aviso de feriado y de clase cancelada antes de cargar: al elegir la fecha, la pantalla avisa "feriado" y bloquea, en vez de dejar tildar todo y fallar al guardar. | Backend rechaza con `ClassOnHolidayException` (`usecase/attendance/LoadProgramSectionAttendanceService.java:48-49`); front solo muestra el mensaje genérico en `setError` (`:129,164-170`) | Medio: evita fricción; hoy el error llega tarde | Parcial: `HolidayFinder.isHoliday` es interno; falta exponerlo (campo `holiday: true` en `GET .../class-sessions/{date}` o endpoint de feriados) | S | Bajo | Ninguna |
| 6 | Alumnos en riesgo con contexto: además de "en riesgo de libre", mostrar cuántas faltas le quedan y el límite (ej. "3 de 5 permitidas"). Hoy es un booleano. | `RosterEntryResponse` (`absenceCount, attendancePercent, atRisk`); front `:70` | Medio-alto: ayuda a decidir si justificar/avisar | Parcial: `AttendanceRiskResponse` ya devuelve `absencePercent` y `maxAbsencePercent` (`attendance/service/AttendanceRiskCalculator.java`) pero el roster no los trae; agregar `maxAbsencePercent`/faltas restantes al roster | S | Bajo | Ninguna |
| 7 | Reporte de ausentismo accionable: del reporte pasar a avisar a los alumnos ausentes reiterados (mensaje/aviso al preceptor) con un botón. Hoy el reporte es solo lectura y exportación. | `TabReporteDeAsistencia :692`, `useReporteAusencias`; existe `announcement/service/audience/AttendanceResolver.java` (audiencia por asistencia) | Medio-alto: cierra el ciclo "detectar riesgo -> actuar" (tablero de deserción, 25.D1) | Parcial: hay resolver de audiencia por asistencia y eventos, falta flujo "aviso a ausentes" desde el rol docente (el comunicado hoy lo gestiona staff, no verificado el permiso docente) | M | Medio: comunicación a alumnos; permisos del docente | Épica de comunicados/notificaciones; decisión de producto |
| 8 | Asistencia por QR o autoservicio (el alumno marca presente con código de la clase). Referencia de mercado (25.D1). | No existe en front ni en backend | Medio: reduce tiempo en cursos grandes, pero abre fraude (marcar desde afuera) | Falta (código por sesión, endpoint alumno, validación de ventana/ubicación) | L | Alto: integridad del registro | Decisión de producto; add-on por instituto |
| 9 | Clase online: marcar la sesión como virtual/híbrida y registrar el enlace, y que la lista lo refleje. | `ClassSession.java:52-58` sin campo de modalidad | Medio: depende de cuántas comisiones sean virtuales | Falta (campo `delivery` + escritura al abrir sesión, plan Fase 4 modalidad) | M | Bajo | Épica 4 Fase 4; Q11 |
| 10 | Justificar desde el aula: el docente recibe aviso de una justificación presentada y la ve en el roster (estado `JUSTIFICATION_PENDING`/`JUSTIFIED`), sin poder aprobarla. | Estados ya renderizados `:32-34`; justificar/aprobar son de preceptor (`attendance/controller/AttendanceJustificationController.java:30-39`); `POST /attendance/{id}/justify` admite DOCENTE (`AttendanceController.java:155-157`) y el front no lo usa | Bajo-medio | Listo (visibilidad); el endpoint `justify` para docente existe pero su uso en UI es decisión de producto | S | Medio: quién puede justificar | Decisión: ¿el docente justifica o solo el preceptor? |

## Top 3 por valor
1. **#1 "Mis clases de hoy"** como entrada (y base del Inicio del docente): agenda del día con estado de asistencia.
2. **#3 Borrador/reintento de carga** (con #2 vista móvil rápida): que pasar lista nunca se pierda ni se trabe.
3. **#4 Ventana de corrección el mismo día** (requiere decisión de producto) junto con #6 (faltas restantes) para que el docente actúe sobre el riesgo.

## Huecos de backend (lo que no existe)
- Endpoint "agenda de hoy" del docente con franja, aula y estado de la asistencia del día.
- Regla de ventana de edición del propio registro con auditoría (hoy cualquier cambio exige `AttendanceChangeRequest`).
- Exponer feriado en `class-sessions/{date}` (o lista de feriados) y faltas restantes/límite en el roster.
- Campo de modalidad/enlace en `ClassSession` (nadie escribe `classroom/start/end`, ver Fase 4 de modalidad).
- QR/autoservicio de asistencia (si se decide).

## Decisiones para Gabriel
- Ventana de corrección del docente (#4): ¿mismo día, 24 h, o siempre con aprobación como hoy?
- ¿El docente puede justificar (#10) o solo el preceptor?
- Q11 de modalidad: asistencia online manual (recomendado) vs. integración con videollamada.
- ¿QR de asistencia (#8) entra como add-on por instituto o se descarta?

## No verificado
No se corrió la app ni la UI (ni a ancho móvil), no se ejecutaron tests, no se contrastó `contracts/openapi.json`, no se midió el tiempo real de carga por comisión, y no se revisó si el permiso de comunicados admite al rol docente (#7). Los números de línea del front y backend se leyeron de `origin/develop`.
