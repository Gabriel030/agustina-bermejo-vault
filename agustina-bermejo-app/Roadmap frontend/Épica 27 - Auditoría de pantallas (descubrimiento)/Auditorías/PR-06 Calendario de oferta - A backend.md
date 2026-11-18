# PR-06 Calendario de oferta (Disponibilidad de aulas) - A backend

Base: `origin/develop`. Ruta: `/preceptor/oferta-academica/calendario?termId=` (`frontend/src/features/academic-structure/routes.jsx:37`, solo rol `preceptor`). Pantalla: `frontend/src/features/academic-structure/pages/PreceptorCalendario.jsx`. Aunque se llame "Calendario", hoy es una grilla de disponibilidad de aulas (título "Disponibilidad de aulas", `PreceptorCalendario.jsx:109`) por período, día y franja.

## Lo que la pantalla usa hoy
- `GET /terms/{id}/classrooms/availability?dayOfWeek&startTime&endTime` (`ClassroomController.java:66-75`, hook `useClassrooms.js:11-19`) y `GET /terms` (`useTerminos`).
- Franjas fijas en el front (Mañana 08-12, Tarde 13-18, Noche 18-22, `PreceptorCalendario.jsx:22-26`) y días Lun-Sáb (`:13-20`); una consulta HTTP por combinación (día, franja), sin ver el resto de la semana.
- La respuesta solo trae `id, name, capacity, available` (`ClassroomAvailabilityResponse.java:5-10`).

## Ítems (backend ofrece y la pantalla no usa)

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Ver QUIÉN ocupa un aula ocupada (comisión, materia, docente) en vez de solo "Ocupada". Los datos existen en `GET /academic-offering-cycles/{id}/sections` (slots con `classroomId`/`classroomName`, instructores, `CycleSectionResponse.java:13-26`, controller `AcademicOfferingCycleController.java:126`) y el front ya los usa en otras pantallas (`PreceptorNuevoCiclo.jsx:497,576`) | `PreceptorCalendario.jsx:28-41` (pastilla sin detalle) | Muy alto: resolver un choque exige saber con quién | Parcial: hay que cruzar slots de los ciclos del período en el front; `availability` no devuelve la comisión ocupante (`ClassroomAvailabilityReader.java:28-34` solo arma el set de IDs). Ideal: sumar `occupiedBy` al DTO | S (cruce en front) / M (con campo nuevo en back) | Bajo; lectura | Ninguna |
| 2 | Vista semanal completa (grilla aula x día/hora) armada con los slots de los ciclos, en vez de 1 consulta por día y franja | `PreceptorCalendario.jsx:44-68`, `useClassrooms.js:14-17` | Alto: hoy hay que clicar 18 combinaciones para ver una semana | Parcial: no hay endpoint "horario por aula"; se arma con `/academic-offering-cycles/{id}/sections` (`:126`) | M | Bajo; N+1 si se hace con muchas consultas | Ítem 1 |
| 3 | Mostrar los FERIADOS del período en el calendario (hoy la pantalla no los muestra) | `HolidayController.java:19-22`; ya consumido solo por evaluación (`useEvaluationConfig.js:108`) | Alto: evita planificar clases en feriado (`ClassOnHolidayException` bloquea al docente después) | Listo (`GET /holidays`, sin filtro por rango ni paginación; `HolidayRepository.findByDateBetween` existe pero no está expuesto) | S | Bajo | Ninguna |
| 4 | Franja horaria libre (hora desde/hasta elegida por el usuario) en vez de 3 franjas fijas | `PreceptorCalendario.jsx:22-26` | Medio-alto: las cursadas reales no calzan con 08-12 / 13-18 / 18-22 (hay slots 12-13 que ninguna franja cubre) | Listo: el endpoint ya acepta cualquier `startTime`/`endTime` (`ClassroomController.java:70-72`) | S | Bajo | Ninguna |
| 5 | Mostrar la FECHA de vigencia del período elegido (inicio/fin) y que el solapamiento considera ese rango | `ClassroomAvailabilityReader.java:29`, `SectionScheduleSlotRepository.java:28-30` | Medio: el usuario no sabe sobre qué fechas se calcula "Libre" | Listo (`GET /terms/{id}` ya devuelve fechas; `TermController.java:95`) | S | Bajo | Ninguna |
| 6 | Alta y baja de aulas desde la UI. `POST /classrooms` y `POST /classrooms/{id}/deactivate` existen para PRECEPTOR y ADMINISTRATIVO y no hay ninguna pantalla que los use | `ClassroomController.java:46-64`; ningún `useMutation` sobre `/classrooms` en el front (solo `useClassrooms.js:4-9` lectura) | Alto: hoy crear/desactivar un aula requiere API o base | Listo | M | Medio: desactivar falla con `ClassroomInUseException` (409) que lista las comisiones afectadas (`ClassroomDeactivator.java:38-44`); la UI debe mostrar ese listado | Ninguna |
| 7 | Mostrar los motivos de conflicto/errores específicos del dominio (`SectionScheduleConflictException`, `SectionCapacityExceedsClassroomException`) como mensajes claros al reservar | `PreceptorNuevoCiclo.jsx:60` ya mapea uno; la pantalla de calendario no reserva | Medio | Listo | S | Bajo | Ítem 9 |
| 8 | Filtrar por capacidad mínima ("aulas para 40 personas") y ordenar libres primero | `PreceptorCalendario.jsx:52-54` filtra solo por nombre | Medio | Listo (el DTO trae `capacity`; es filtro en el front) | S | Bajo | Ninguna |
| 9 | Pasar de "consultar" a "reservar": acción "Asignar a una comisión" desde un aula libre, hacia el flujo de ciclo (`/academic-offering-cycles/{id}/sections`, `AcademicOfferingCycleController.java:98`; modificaciones `:132`) | `PreceptorDetalleCarrera.jsx:107` (único enlace de entrada) | Medio-alto | Listo (flujo ya existe; hay aprobación del director) | M | Medio: toca el flujo de aprobación | Ítems 1, 2 |
| 10 | Acceso al calendario desde cualquier lado de la oferta y para ADMINISTRATIVO: el backend permite a ADMINISTRATIVO crear aulas y ciclos, pero la ruta solo existe para `preceptor` | `routes.jsx:37` vs `ClassroomController.java:48` | Medio | Listo | S | Bajo | Decisión de Gabriel sobre qué ve administrativo |

## Notas
- Modalidad de cursada: aulas y slots solo aplican a cursada presencial/híbrida; no encontré campo de modalidad en academic-structure (`git grep` solo da `Subject.java:86`, que es modalidad de calificación). Si se agrega modalidad virtual, el calendario debería excluir esas comisiones o mostrar "virtual".
- Facturación: no depende.
- `GET /classrooms` ya está en la línea base de contrato (`frontend/src/test/contract/contract-baseline.json:89`).
- `availability` devuelve solo aulas ACTIVE (`ClassroomAvailabilityReader.java:30`); las desactivadas no se pueden ver ni reactivar (no existe endpoint de reactivación: hueco).
- El cálculo de "ocupada" incluye comisiones de ciclos en DRAFT y PENDING_APPROVAL además de las activas (`SectionScheduleSlotRepository.java:32-41`); la pantalla no distingue "ocupada confirmada" de "reservada en borrador", lo que sí aporta valor (variante del ítem 1).
- Tests existentes: 2 (`PreceptorCalendario.test.jsx:42,52`), cubren solo carga y selección de período.

## Top 3 por valor
1. Ítem 1: mostrar quién ocupa cada aula ocupada (comisión, materia, docente).
2. Ítem 2 + 3: vista semanal por aula con feriados superpuestos.
3. Ítem 6: alta/baja de aulas desde la UI (backend listo, sin pantalla).

## Huecos de backend
- `availability` sin datos del ocupante (comisión/docente/estado del ciclo).
- Sin endpoint de horario por aula o semanal.
- `GET /holidays` sin filtro por rango (el repositorio tiene `findByDateBetween`) y sin alta/baja de feriados (solo seed en `V36__holiday_seed_2026.sql`; solo 2026).
- Sin reactivación de aulas ni edición (nombre/capacidad).

## No verificado
No corrí la app ni los tests. No leí `useTerminos` ni el resto de PreceptorNuevoCiclo más allá de las líneas citadas; no verifiqué comportamiento visual en mobile.
