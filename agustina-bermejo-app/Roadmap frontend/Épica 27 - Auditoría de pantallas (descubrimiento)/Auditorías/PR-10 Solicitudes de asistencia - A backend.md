# PR-10 Solicitudes de asistencia - A backend (backend hacia la pantalla)

Base: `origin/develop`. Ángulo A de la [[Épica 27 - Auditoría de pantallas (descubrimiento)]]. Solo lectura; no se corrió la app.

## Hallazgos de contexto
- La fila del inventario dice `attendance/pages/AdministrativoSolicitudesAsistencia.jsx`, pero ese archivo no existe: la pantalla es `frontend/src/features/attendance/pages/SolicitudesAsistencia.jsx`, compartida por preceptor y administrativo (`features/attendance/routes.jsx:9`, `roleConfig.js:19,23`). Corregir la fila.
- La pantalla une dos flujos: correcciones pedidas por docentes (`AttendanceChangeRequestController.java`) y justificaciones de alumnos (`AttendanceJustificationController.java` + `AttendanceController.java:163-172`). Solo ve PENDING de ambos (`useSolicitudesAsistencia.js:7`, `useJustificacionesAsistencia.js:9`).
- Modalidad de cursada: el backend ya resuelve ambas (`AttendanceChangeRequestController.java:95-105`, matrícula de programa vs. de curso); la pantalla muestra materia/comisión sin distinguir. Facturación: no depende.
- Cobertura de DIRECTOR: los endpoints son `PRECEPTOR or ADMINISTRATIVO` (`AttendanceChangeRequestController.java:65,79,85`); la nota del inventario 4.7 lista PR-01 a PR-03 para director pero no PR-10, no verificado si la jerarquía de roles lo habilita.

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Historial de decisiones: pestañas/filtro "Aprobadas / Rechazadas" (hoy solo se ve lo pendiente, lo resuelto desaparece sin rastro) | `GET /attendance/change-requests?status=` acepta cualquier `AttendanceChangeRequestStatus` (`AttendanceChangeRequestController.java:66-67`); `GET /attendance/justifications?status=` igual (`AttendanceJustificationController.java:33`); front fija `PENDING` (`useSolicitudesAsistencia.js:7`, `useJustificacionesAsistencia.js:9`) | Alto: el preceptor puede revisar "qué aprobé ayer" y atender reclamos del docente/alumno | Listo (lista sin paginar en correcciones; justificaciones paginadas) | M | Bajo; correcciones sin paginación crecen con el historial (`findByStatus` sin Pageable, `AttendanceChangeRequestRepository`) | Ítem 5 |
| 2 | Mostrar quién decidió y cuándo (correcciones) y motivo del rechazo/fecha de decisión (justificaciones) en el historial | Entidad guarda `approvedBy`/`approvedAt` (`AttendanceChangeRequest.java:48-53`) pero `AttendanceChangeRequestResponse` no los expone; justificaciones sí traen `rejectionReason` y `decidedAt` (`AttendanceJustificationResponse`), la UI no los usa | Medio-alto: trazabilidad | Parcial: correcciones requieren agregar `decidedByName` y `decidedAt` al DTO; justificaciones listo | S (justificaciones) / M (correcciones, back + front) | Bajo | Ítem 1 |
| 3 | Rechazar una corrección con motivo (el docente hoy solo se entera de que fue rechazada, sin porqué) | `reject` no recibe body (`AttendanceChangeRequestController.java:84-88`); justificaciones sí exigen motivo 10-500 (`RejectAttendanceJustificationRequest.java`); front lo omite a propósito para correcciones (`SolicitudesAsistencia.jsx:219-222`, `minLength` 0) | Alto: asimetría entre los dos flujos; el docente no sabe qué corregir | Falta: campo `rejectionReason` en entidad + migración + body en `/reject` + incluirlo en la notificación (`AttendanceChangeRequestRejectedEvent`) | M | Migración Flyway (mirar último número en develop y master); cambia contrato del endpoint | Decisión: ¿motivo obligatorio también acá? |
| 4 | Mostrar "hace cuánto" se pidió (antigüedad) y ordenar por más antiguo | `createdAt` viene en la respuesta (`AttendanceChangeRequestResponse.java`, campo final) pero `toRequestItem` no lo usa (`SolicitudesAsistencia.jsx:47-63`); `findByStatus` no ordena (sin `OrderBy`) y las justificaciones no devuelven fecha de solicitud (`AttendanceJustificationResponse` sin `createdAt`) | Medio-alto: priorizar lo que lleva días sin resolverse | Parcial: correcciones listo (ordenar en front); justificaciones falta `requestedAt` | S (correcciones) / M (ambas) | Bajo | - |
| 5 | Filtros y búsqueda por materia/comisión, docente, alumno y fecha de clase | Ningún endpoint de ambos flujos acepta filtros salvo `status` (`AttendanceChangeRequestController.java:66`, `AttendanceJustificationController.java:32-34`); la UI solo tiene tabs por tipo (`SolicitudesAsistencia.jsx:23-27`) | Medio: con muchas comisiones la cola mezcla todo | Parcial: se puede filtrar en el cliente sobre `size=100` (`useJustificacionesAsistencia.js:9`); filtro de servidor falta | S (cliente) / M (servidor) | El tope `size=100` oculta justificaciones si hay más (`totalElements` llega pero no se usa) | Ítem 1 |
| 6 | Avisar cuando hay más de 100 justificaciones pendientes y paginar | `page=0&size=100` fijo (`useJustificacionesAsistencia.js:9`); `AttendanceJustificationPage.totalElements` no se lee (`SolicitudesAsistencia.jsx:141`) | Medio: hoy es corte silencioso | Listo | S | Bajo | - |
| 7 | Contexto de la asistencia del alumno antes de decidir (cuántas faltas lleva en esa materia, si queda en riesgo) | El backend tiene riesgo y conteo por matrícula (`AttendanceStatusChangedEvent` recalcula; `AttendanceChangeRequestAndRiskCharacterizationTest`), pero ningún DTO de solicitud lo incluye | Alto: decidir justificar la falta número 5 no es igual que la 1 | Falta: campo en el DTO o endpoint de resumen por matrícula (se podría reutilizar el de asistencia del alumno, no verificado cuál) | M | Bajo | - |
| 8 | Deshacer/mensaje claro cuando la solicitud ya fue resuelta por otro preceptor (concurrencia) | `requirePending` lanza `InvalidAttendanceChangeRequestStateException` (`AttendanceChangeRequestFinder.java:18-22`), entidad con `@Version` (`AttendanceChangeRequest.java:21`); el front muestra `error.message` crudo (`SolicitudesAsistencia.jsx:162-163`) y no refresca la lista | Medio: dos preceptores en simultáneo es el caso normal | Listo (código de error, no verificado mapeo en `contracts/openapi.json`) | S | Bajo | - |
| 9 | Invalidar también la cola de justificaciones/correcciones cruzada tras aprobar (una corrección aprobada cambia la asistencia sobre la que puede haber una justificación pendiente) | `onSuccess` invalida solo su propia query (`useSolicitudesAsistencia.js:15,23`); la aprobación llama `applyApprovedChange` y publica evento (`ApproveAttendanceChangeRequestService.java:45-48`) | Bajo-medio | Listo | S | Que ambos flujos sobre el mismo `attendanceId` coexistan no está verificado | - |
| 10 | Aprobar/rechazar en lote (seleccionar varias y resolver) | Cada decisión es un POST individual (`SolicitudesAsistencia.jsx:156-177`); no hay endpoint batch | Medio-alto en períodos de carga masiva | Falta: endpoint batch o N llamadas en el cliente | M | Errores parciales; auditoría | Ítems 1 y 2 |
| 11 | Notificación al preceptor cuando entra una solicitud nueva (hoy hay que abrir la pantalla) | Existen listeners solo para aprobada/rechazada hacia el docente (`AttendanceChangeRequestNotificationListener.java:27-39`); al crear no se publica evento (`RequestAttendanceChangeService.java:30-50`); el contador de la bandeja/badge en menú no existe en `PreceptorLayout.jsx:9` | Alto: la cola se vuelve un buzón al que nadie mira | Falta: evento `AttendanceChangeRequestCreatedEvent` + listener, o endpoint de conteo para el badge del menú | M | Spam de notificaciones; preferencias (ver hallazgo de AL-04 ítem 6) | Épica de notificaciones |
| 12 | Descarga/vista previa del adjunto con estado de carga y soporte de varios tipos | `openJustificationAttachment` abre pestaña vacía y navega al blob (`SolicitudesAsistencia.jsx:31-45`); el endpoint devuelve `Content-Disposition: inline` y content type (`AttendanceJustificationController.java:38-47`) | Bajo-medio | Listo | S | `window.open` bloqueado en celular (cae a `location.assign` que saca al usuario de la pantalla) | - |

## Cosas del backend sin equivalente (no son ítem: no existen)
- Auditoría general: no encontré un registro de auditoría de decisiones más allá de `approvedBy`/`approvedAt` en la solicitud (búsqueda de `audit` en `backend/src/main` sin resultados útiles; no se leyó todo).
- Filtros de servidor por materia, comisión, docente, alumno o rango de fechas en ambos flujos.
- Resolución de justificaciones con nota interna (comentario del preceptor visible solo para staff).

## Top 3 por valor
1. Ítem 3 + 2: rechazo de correcciones con motivo y trazabilidad de quién/cuándo decidió (hoy el flujo de correcciones es opaco para el docente).
2. Ítem 1: historial Aprobadas/Rechazadas (backend listo, solo falta la UI; M).
3. Ítem 11 (aviso de solicitudes nuevas) o ítem 7 (contexto de faltas del alumno), según cuánto pese la operación diaria del preceptor frente a la calidad de la decisión.

## Huecos de backend
- `rejectionReason`, `decidedBy`, `decidedAt` en `AttendanceChangeRequest` y su DTO.
- `requestedAt` en `AttendanceJustificationResponse`.
- Evento de creación de solicitud y conteo de pendientes para badge.
- Contexto de asistencia acumulada en el DTO de solicitud.
- Endpoint batch y filtros de servidor (opcionales).

## Decisiones para Gabriel
- ¿El rechazo de correcciones exige motivo como en justificaciones?
- ¿DIRECTOR debe ver/resolver esta cola (hoy la ruta es solo preceptor y administrativo)?
- Corregir la fila PR-10 del inventario (nombre real del archivo).

## No verificado
- No se corrió la app ni los tests; no se leyó `contracts/openapi.json` en detalle más que los paths (existen los 5 endpoints de correcciones, `/attendance/change-requests` solo con `status`).
- Jerarquía de roles (DIRECTOR) y mapeo HTTP de `InvalidAttendanceChangeRequestStateException`.
- Diferencia de listado entre preceptor y administrativo: el backend no filtra por institución/comisión asignada (`findByStatus` global).
