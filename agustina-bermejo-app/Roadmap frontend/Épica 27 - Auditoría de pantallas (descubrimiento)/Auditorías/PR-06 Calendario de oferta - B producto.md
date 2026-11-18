# PR-06 Calendario de oferta - B producto

Base: `origin/develop` (leído con `git show`). Ángulo B: de la necesidad del preceptor hacia el backend. Fecha: 4-nov-2026.

## Qué es hoy la pantalla
La ruta se llama "calendario" pero la página es una grilla de **disponibilidad de aulas**: elegís período, día (lunes a sábado) y una de tres franjas fijas, y ves una pastilla Libre/Ocupada por aula, con filtro por nombre (`frontend/src/features/academic-structure/pages/PreceptorCalendario.jsx:13-26`, `:44-68`, `:90-175`). Cada cambio de día o franja dispara un GET (`frontend/src/features/academic-structure/hooks/useClassrooms.js:10-18`). No muestra qué comisión ocupa el aula, ni feriados, ni fechas.

## Qué necesita el preceptor (pregunta del rol)
"Cuando armo o modifico un ciclo, ¿qué aulas y horarios tengo libres, qué choca, y qué días no hay clase?" Hoy responde solo la primera parte y a ciegas: sabe que un aula está ocupada pero no por quién.

## Ítems priorizados

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Ver **quién ocupa** un aula ocupada (comisión, materia, docente) y poder ir al detalle | Front: `PreceptorCalendario.jsx:28-42` (la pastilla solo muestra `available`). Back: `ClassroomAvailabilityResponse.java:5-10` (id, name, capacity, available); `SectionConflictChecker.java:46-50` ya tiene los slots que ocupan y los descarta | Muy alto: sin esto el preceptor no puede resolver un choque, solo verlo | Parcial: falta devolver ocupante por slot (o endpoint nuevo de slots por período) | M | Bajo; cambio aditivo en DTO, hay que respetar visibilidad por rol | Ninguna |
| 2 | **Vista semanal tipo calendario** (aulas en filas o columnas, día x hora) en lugar de 18 consultas separadas por día y franja | Front: `PreceptorCalendario.jsx:94-95,118-149` (una consulta por día/franja). Back: `SectionScheduleSlotRepository` `:43` (`findOccupyingSlots`) ya trae todo con período | Alto: visión global de ocupación en una sola pantalla; es lo que el nombre de la ruta promete | Falta: endpoint que devuelva todos los slots de un período (`GET /terms/{id}/schedule`); hoy solo existen lecturas por sección (`CycleSectionResponse.SlotInfo`, `CycleSectionResponse.java:23`) | L | Medio; mucha UI nueva, requiere pasar por `ux-advisor` | Ítem 1 (comparten el DTO de ocupante) |
| 3 | **Feriados y días sin clase** sobre el calendario | Back: `HolidayController.java:19-22` (`GET /holidays`, `findAll`); `HolidayBusinessDayCalendar`; la pantalla no los consume (solo `useEvaluationConfig.js:109`) | Alto: el preceptor planifica clases y hoy no ve qué días están bloqueados (la asistencia ya rechaza clases en feriado, `ClassOnHolidayException`) | Listo para lectura. Falta: ABM (`POST/DELETE /holidays`), no hay controller de escritura (`HolidayController.java` tiene un solo GET) y el seed solo cubre 2026 (`V36__holiday_seed_2026.sql`) | S lectura, M con ABM | Datos: sin ABM los feriados 2027 requieren migración; hoy nadie puede cargarlos desde la app | Decisión de Gabriel: quién administra feriados (¿preceptor, dirección, plataforma?) |
| 4 | Selector de período con **default inteligente** (período vigente) y recordar día/franja en la URL | Front: `PreceptorCalendario.jsx:93-96,113-116,161-170` (arranca vacío con EmptyState; día y franja solo en `useState`) | Medio: ahorra un paso en cada visita y permite compartir un enlace a una vista | Listo (`useTerminos`) | S | Bajo | Ninguna |
| 5 | **Franja horaria libre** (desde-hasta a elección) en lugar de tres franjas fijas | Front: `PreceptorCalendario.jsx:22-26` (hardcode 08-12, 13-18, 18-22). Back: `ClassroomController.java:66-75` ya acepta `startTime` y `endTime` arbitrarios | Medio: los slots reales de una comisión pueden ser 10-12 o 19-21; con franjas fijas "Ocupada" puede significar "ocupada en parte de la franja" | Listo | S | Bajo | Ninguna |
| 6 | **Alta/baja de aulas** desde la app (nombre, capacidad, desactivar) | Back: `ClassroomController.java:46-64` (POST `/classrooms`, POST `/classrooms/{id}/deactivate`, roles preceptor/administrativo). Front: ningún componente los llama (solo `useClassrooms.js:4-8` hace GET) | Medio: sin esto el catálogo de aulas se carga por base de datos | Listo | M | Medio: desactivar con comisiones activas lo frena `ClassroomInUseException`, hay que mostrar el error con claridad | Probablemente fuera de esta pantalla: ficha propia "Aulas" |
| 7 | Mostrar **capacidad vs inscriptos** de la comisión que ocupa el aula (aula chica para comisión grande) | Back: `SectionCapacityExceedsClassroomException` ya valida al cargar; el dato no se ve en la pantalla (`PildoraAula` muestra solo la capacidad del aula, `:39`) | Bajo a medio | Parcial: depende del ítem 1 | S sobre ítem 1 | Bajo | Ítem 1 |
| 8 | Vista de **ocupación por docente** (choques de docente entre comisiones) | `SectionConflictChecker.java:24-55`: solo valida aula, no docente | Medio: es un reclamo típico de gestión de horarios | Falta: no hay validación ni consulta de choque de docente | L | Medio: nueva regla de negocio que puede bloquear altas existentes | Decisión de producto de Gabriel |

## Modalidad de cursada
`TeachingMode` es `IN_PERSON | ONLINE | HYBRID` (`academicstructure/entity/TeachingMode.java`) y vive en `Course` y `Program`, no en el slot. La pantalla no la considera: una comisión 100% online no debería ocupar aula ni aparecer como ocupante, pero hoy un slot siempre exige `classroom` (`SectionScheduleSlot.java:28-30`, `optional = false`). Para ítems 1 y 2 hay que decidir cómo se representan los tramos online/híbridos en el calendario (probablemente fuera de la grilla de aulas). Ver nota "Modalidad de cursada" en la Épica 4.

## Facturación
No depende de facturación (pausada). Solo usa `academic-structure`.

## Top 3 por valor
1. Ocupante visible en cada aula ocupada (ítem 1): hoy "Ocupada" no permite actuar.
2. Vista semanal real con feriados (ítems 2 y 3): cumple lo que promete el nombre "Calendario".
3. Default de período + franja libre (ítems 4 y 5): quick wins S, backend listo.

## Huecos de backend
- DTO de disponibilidad sin datos del ocupante (`ClassroomAvailabilityResponse.java:5-10`).
- No hay endpoint de slots por período (`GET /terms/{id}/schedule`).
- No hay ABM de feriados; seed solo 2026 (`V36__holiday_seed_2026.sql`).
- No hay validación de choque de docente (`SectionConflictChecker.java`).
- `GET /holidays` sin `@PreAuthorize` explícito (`HolidayController.java:19`) y sin filtro por rango/año.

## Decisiones para Gabriel
- ¿Quién mantiene los feriados (rol) y se carga 2027 por migración o por ABM?
- ¿Las comisiones online/híbridas aparecen en el calendario? ¿Con slot sin aula?
- ¿Se agrega choque de docente como regla bloqueante o solo advertencia?
- ¿Se renombra la ruta/título ("Disponibilidad de aulas" vs "Calendario")?

## No verificado
No se corrió la app ni la UI, ni tests. No se leyó la query de `findOccupyingSlots` línea por línea (solo su firma), ni se verificó el comportamiento real con datos de varios períodos. No se contrastó contra el resto de las notas de L3 (PR-04/PR-05) para deduplicar contra la tabla de la Épica 28; queda pendiente.
