---
proyecto: agustina-bermejo-app
tipo: auditoría de pantalla (descubrimiento, solo lectura)
pantalla: PR-10 Solicitudes de asistencia (`/{preceptor|administrativo}/solicitudes-de-asistencia`)
angulo: B (usuario/producto hacia backend)
fecha: 2026-11-04
base: origin/develop
---

# PR-10 Solicitudes de asistencia - B producto

Parte de [[Épica 27 - Auditoría de pantallas (descubrimiento)]]. Insumos: 25.D de [[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]] (asistencia, riesgo de deserción, comunicación con familias) y [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]] (I-02, I-08).

## 0. Hallazgos previos
- El inventario apunta a `attendance/pages/AdministrativoSolicitudesAsistencia.jsx`; ese archivo **no existe** en develop. La página real es `frontend/src/features/attendance/pages/SolicitudesAsistencia.jsx`, registrada para `preceptor` y `administrativo` en `frontend/src/features/attendance/routes.jsx:9`. Corregir la fila del inventario.
- Hoy la pantalla es una cola de **pendientes** únicamente: dos listas fusionadas (correcciones pedidas por docentes, `useSolicitudesAsistencia.js:6-8`, y justificaciones de alumnos, `useJustificacionesAsistencia.js:6-9`) con tabs Todas / Correcciones / Justificaciones (`SolicitudesAsistencia.jsx:23-27`) y acciones Aprobar / Rechazar por tarjeta (`:121-125`). Sin historial, búsqueda, filtros, orden, aprobación en lote ni contexto del alumno.
- Un solo dato de entrada hacia esta pantalla: el menú lateral (`PreceptorLayout.jsx:9`, `AdministrativoLayout.jsx:15`). No hay contador/badge ni tarjeta en el Inicio (I-02 de Épica 28 lo cubre en parte).

## 1. Qué necesita el rol
"Resuelvo la cola del día rápido y con criterio: veo cuántas hay y cuáles son más viejas, decido con el contexto del alumno (¿cuántas faltas lleva, ya justificó antes, el comprobante es legible?), aprobo varias de una, dejo registro de qué decidí y por qué, y puedo corregir un error mío." El preceptor la usa desde la sala de preceptoría, mucho en escritorio, también en celular.

## 2. Ítems priorizados

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | **Contexto del alumno en la tarjeta para decidir**: faltas acumuladas en la materia vs. límite (semáforo de riesgo), cantidad de justificaciones previas y fecha de la clase vs. fecha de la solicitud | Front: `SolicitudesAsistencia.jsx:47-80` (solo muestra alumno, clase, motivo). Backend: `AttendanceChangeRequestResponse.java:8-11` y `AttendanceJustificationResponse.java:8-11` no traen `studentId`, enrollment ni conteo; existe riesgo de asistencia por alumno en `/me/.../attendance/risk` (I-05) y `GET /section-enrollments/{id}/attendance` (`AttendanceController.java:175-179`) | Muy alto: hoy se aprueba a ciegas; el dato que justifica la decisión no está en pantalla | Parcial: agregar `studentId`/`enrollmentId`, `absencesCount` y `absenceLimit` a ambos DTOs, o un endpoint de contexto por solicitud; la lógica de riesgo ya existe | M | Dato personal ya accesible al rol; N+1 en el listado si no se calcula en lote | Ítem 2 |
| 2 | **Historial / pestañas Pendientes · Resueltas** con quién decidió, cuándo y el motivo de rechazo | Backend: `GET /attendance/change-requests?status=` acepta `APPROVED/REJECTED` (`AttendanceChangeRequestController.java:64-69`) y `GET /attendance/justifications?status=` también (`AttendanceJustificationController.java:30-36`, `AttendanceJustificationLister.java:31-35`); el front solo pide `PENDING` (`useSolicitudesAsistencia.js:7`, `useJustificacionesAsistencia.js:8`) | Alto: poder ver qué se resolvió y responder "¿por qué me rechazaron la falta?" | Parcial: el listado de justificaciones ya trae `status`, `rejectionReason`, `decidedAt`; el de correcciones **no expone** `approvedBy`/`approvedAt` aunque la entidad los guarda (`AttendanceChangeRequest.java:48-53`) ni motivo de rechazo (no existe columna: el rechazo de correcciones no pide motivo, `RejectAttendanceChangeRequestService.java:35-46`); justificaciones: `decidedBy` no se expone | M | Bajo; correcciones sin paginar (ver ítem 4) | Ítem 3 |
| 3 | **Motivo obligatorio al rechazar una corrección** (hoy el docente recibe un rechazo sin explicación) y notificar el motivo | Front: `SolicitudesAsistencia.jsx:222` (`minLength` 0 para correcciones); backend: `AttendanceChangeRequestController.java:84-88` (sin body), `RejectAttendanceChangeRequestService.java:35-46`; `AttendanceChangeRequestRejectedEvent`/`AttendanceChangeRequestRejectedNotification` sin campo de motivo | Alto: asimetría con justificaciones (que sí exigen 10 caracteres, `:22`) y el docente no puede corregir su pedido | **Falta**: columna `rejection_reason` (migración Flyway: mirar último número en develop y master), body en `reject`, campo en el evento y la notificación | M | Cambio de contrato del endpoint (compat. del front y e2e `AttendanceRequestsPage.js`) | Ítem 2 |
| 4 | **Aprobación/rechazo en lote** y atajos (seleccionar varias, "aprobar las N con adjunto") | Front: acciones solo por tarjeta (`SolicitudesAsistencia.jsx:121-125`, `busy` global `:153-154`); backend: sin endpoint masivo | Alto en días con muchas justificaciones (fin de semana largo, parciales) | Falta: `POST /attendance/justifications/bulk-approve` (o N llamadas desde el front con control de errores parciales) | M | Aprobar sin leer; auditar quién aprobó cuántas; fallos parciales | Ítem 1 (decidir informado) |
| 5 | **Orden, antigüedad y filtros**: más viejas primero con "hace N días", filtro por materia/comisión/alumno y búsqueda por nombre; paginación real | Front: sin filtros ni orden, tope `size=100` fijo (`useJustificacionesAsistencia.js:8`); `toJustificationItem` descarta `totalElements` (`SolicitudesAsistencia.jsx:141`); correcciones sin paginar (`AttendanceChangeRequestController.java:68`, `findByStatus` devuelve `List`); backend ordena por `classDate` asc (`AttendanceJustificationLister.java:30`) y el listado de correcciones no ordena | Alto: si hay más de 100 justificaciones pendientes el rol no ve el resto sin saberlo (pérdida silenciosa) | Parcial: justificaciones paginadas pero sin filtros; correcciones sin paginar ni filtro ni `createdAt` en `Justification` response | M | Truncamiento silencioso hoy (riesgo real de datos no atendidos) | Ninguna |
| 6 | **Plazo para justificar y alerta de solicitudes envejecidas** (p. ej. "vence en 2 días", "pendiente hace 7 días") | No existe regla de plazo (`JustifyAttendanceService`, sin días límite; `AttendanceJustificationResponse.java` sin `submittedAt`); `AttendanceChangeRequestResponse.java:11` sí trae `createdAt` pero el front no lo usa | Medio: las instituciones suelen tener plazo reglamentario | Falta: `justification_submitted_at` y regla de plazo configurable por instituto | M | Decisión reglamentaria (¿quién fija el plazo?) | Decisión de Gabriel |
| 7 | **Revisar decisión tomada por error** (revertir una aprobación/rechazo dentro de una ventana, con registro) | No existe; `finder.requirePending` bloquea cualquier re-decisión (`AttendanceChangeRequestFinder.java:24-28`; `ApproveAttendanceJustificationService.java:40`) | Medio: hoy un clic equivocado solo se corrige a mano en base | Falta: use case de reversión + auditoría | M | Datos de asistencia y riesgo derivado se recalculan; usa el evento `AttendanceStatusChangedEvent` | Ítem 2 |
| 8 | **Validar al aprobar una corrección** que el estado actual de la asistencia siga siendo el `previousStatus` pedido, y evitar dos solicitudes pendientes sobre la misma asistencia | `ApproveAttendanceChangeRequestService.java:45-48` aplica `requestedStatus` sin comparar con `previousStatus`; `RequestAttendanceChangeService.java:45-48` no impide duplicados (verificado por lectura, no ejecutado); una justificación aprobada y una corrección pendiente sobre la misma falta pueden pisarse | Medio-alto (integridad): la tarjeta muestra "Presente → Ausente" pero puede aplicarse sobre un estado ya cambiado | Falta: chequeo de estado y de duplicado (y mensaje claro en la pantalla) | S | Regresión en flujos del docente; cubrir con test de integración | Ninguna |
| 9 | **Comprobante visible inline** (vista previa/zoom/descarga) en lugar de abrir pestaña vacía; tipo y tamaño del archivo | `SolicitudesAsistencia.jsx:31-45` (`window.open('', '_blank')` y blob); backend `GET /attendance/{id}/justification-attachment` devuelve `contentType` y `fileName` (`AttendanceJustificationController.java:38-47`) | Medio: la validación del comprobante es el paso más lento de la tarea | Listo (el endpoint ya entrega nombre y tipo; el listado solo da `attachmentUrl`, sin tipo/tamaño) | S | Bloqueo de pop-ups en celular; sanitizar tipos mostrados | Ninguna |
| 10 | **Contacto con el alumno/docente desde la tarjeta** (pedir más información antes de decidir: "falta el certificado médico") | No existe canal; la notificación solo sale al decidir (`AttendanceChangeRequestNotificationListener.java:27-37`, `AttendanceJustificationNotificationListener`) | Medio-alto (25.D: comunicación con familias/alumnos) | Falta: estado intermedio `INFO_REQUESTED` o mensajería | L | Nuevo estado de dominio y notificación; depende de comunicación (Épica 25.D) | Decisión de producto; no antes de la mensajería |
| 11 | **Aviso a la cola**: contador de pendientes en el menú/Inicio y push/email al preceptor cuando llega una solicitud nueva o vence una | Sin badge (`PreceptorLayout.jsx:9`); sin evento hacia staff al crear (`NotificationEvent` solo notifica al decidir) | Alto | Parcial: conteos ya salen de los dos listados (`totalElements` de justificaciones); falta un agregador y notificación al staff | S (badge con conteos existentes) / M (aviso) | Ruido de notificaciones; push depende de PWA 25.E | I-02 de Épica 28 |
| 12 | **Exportar** solicitudes resueltas (CSV/PDF) para actas y reuniones de seguimiento | No existe | Bajo-medio | Falta | S-M | Ninguno relevante | Ítem 2 |

## 3. Modalidad de cursada y facturación
- **Modalidad (Épica 4):** cambia la regla de fondo. En cursadas a distancia/híbridas la asistencia puede venir de conexión o actividad en clase online (MD-02 de Épica 28), no de pase de lista presencial; entonces las "correcciones" del docente y el motivo de la falta cambian de significado (p. ej. caída de conexión). No cambia la pantalla hoy, pero el contexto del ítem 1 y el plazo del ítem 6 deben contemplar la modalidad.
- **Facturación:** no depende (pausada). Indirecta: mora no bloquea justificar.

## 4. Top 3 por valor
1. **Ítem 1 + 2** Contexto del alumno (faltas vs. límite) e historial de lo resuelto: convierte la cola de "aprobar a ciegas" a "decidir informado" y deja trazabilidad (casi todo el backend existe).
2. **Ítem 5** Paginación y orden reales: hoy un tope silencioso de 100 puede esconder solicitudes (riesgo de pérdida de atención).
3. **Ítem 3 + 8** Motivo al rechazar una corrección y validación de integridad al aprobarla.

## 5. Huecos de backend (no existe)
- `rejection_reason` en `attendance_change_request` y su propagación al evento y a la notificación.
- Exponer `approvedBy`/`approvedAt` en `AttendanceChangeRequestResponse`; `decidedBy` y `submittedAt` en la respuesta de justificaciones.
- Contexto de riesgo (`studentId`, faltas, límite) en los DTOs de ambas listas.
- Paginación y filtros (materia, alumno, rango de fechas) en `GET /attendance/change-requests`; filtros en `GET /attendance/justifications`.
- Aprobación en lote; reversión de decisión; validación de `previousStatus` y de duplicados al pedir/aprobar correcciones.
- Plazo de justificación configurable; estado "se pidió información"; aviso al staff por solicitud nueva.

## 6. Decisiones para Gabriel
- ¿Existe un plazo reglamentario para justificar (ítem 6) y quién lo configura (instituto o plataforma)?
- ¿El rechazo de una corrección debe llevar motivo obligatorio como el de las justificaciones (ítem 3)?
- ¿Se permite revertir una decisión y en qué ventana (ítem 7)?
- ¿El preceptor ve solo las solicitudes de sus comisiones o todas? Hoy todas las ven los dos roles (`AttendanceChangeRequestController.java:64-69`: sin filtro por asignación).

## 7. No verificado
- No se corrió la app ni los tests; todo por lectura de `origin/develop`.
- No se midió el comportamiento con más de 100 justificaciones ni el rendimiento del listado de correcciones.
- Que `RequestAttendanceChangeService` permita duplicados se infiere de no hallar un chequeo en una lectura parcial (grep), no de ejecutarlo.
- No se revisó el contenido de `AttendanceJustificationNotificationListener` ni los tests de e2e.
- No se actualizó el inventario ni la tabla de la Épica 28 (consigna: solo la nota).
