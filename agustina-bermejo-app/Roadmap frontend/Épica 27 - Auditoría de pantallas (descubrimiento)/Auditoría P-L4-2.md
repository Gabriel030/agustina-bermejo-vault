# Auditoría P-L4-2 - DI-02 Excepciones (lista + detalle)

Base: `origin/develop` (tras `git fetch`). Solo lectura, no se corrió la app ni los tests. Paquete de [[27-A Lotes L4-L6]]. Prefijo propuesto para Épica 28 §3.11: `L4B-xx`.

## Alcance leído
- `frontend/src/features/enrollment/pages/DirectorAprobacionesExcepciones.jsx` (58 líneas) y `DirectorExcepcionDetalle.jsx` (130), más sus tests.
- Compartidos: `components/director/BandejaTramites.jsx` (156), `features/enrollment/hooks/useExceptionApprovals.js` (49), `lib/aprobaciones.js` (28), `components/ModalMotivo.jsx` (66), `components/director/UnavailableRequestState.jsx`.
- Backend: `enrollment/controller/DirectorApprovalRequestController.java` y `dto/DirectorApprovalRequestResponse.java`.
- Rutas: `features/enrollment/routes.jsx:32-33` (solo `director`); entrada desde `workspace/pages/DirectorAprobaciones.jsx:145`.

## Lo que está bien (verificado)
Los textos están en castellano; no hay edición inline; hay estado de carga (Skeleton), de error de lista (`BandejaTramites.jsx:140`), vacío distinto según haya o no filtros (`:144`), 404 de detalle (`UnavailableRequestState.jsx:8`), conflicto de doble decisión (`DirectorExcepcionDetalle.jsx:46-51`, `aprobaciones.js:19-28`) y fecha en día local (test `DirectorAprobacionesExcepciones.test.jsx:38`). Hay paginación cliente de 8 y buscador normalizado sin tildes.

## Hallazgos

| ID | Sev. | Evidencia | Hallazgo y cambio concreto | Mockup |
|---|---|---|---|---|
| L4B-01 | Alta | `DirectorExcepcionDetalle.jsx:115`, `:55` | "Aprobar excepción" ejecuta la decisión con un solo clic, sin confirmación ni nota. Una aprobación dispara efectos (evento `DirectorApprovalRequestApprovedEvent`, notificación) y no se puede deshacer. Proponer diálogo de confirmación que resuma "Examen fuera de término · Alumno · Materia" y permita nota opcional (el hook ya envía `notas`, `useExceptionApprovals.js:38`, y el backend la acepta, `DecideDirectorApprovalRequestRequest` `@Size(max=500)`). | Sí (chico) |
| L4B-02 | Alta | `DirectorExcepcionDetalle.jsx:121-127`, `ModalMotivo.jsx:14,48` | El rechazo usa `requerido={false}` y el modal por defecto dice "Rechazar trámite" / "Podés agregar una nota (opcional)": el solicitante (preceptor/administrativo) puede enterarse del rechazo sin motivo. Decisión de producto: pedir motivo obligatorio (`requerido`, `minLength`), igual que justificaciones; pasar `titulo="Rechazar excepción"`. Cruza con la pregunta equivalente de PR-10 ítem 3. | No |
| L4B-03 | Media | `DirectorExcepcionDetalle.jsx:96-110`, `DirectorApprovalRequestResponse.java:9-11` | El detalle no muestra quién pidió la excepción ni quién decidió: la entidad guarda `requestedBy` (`DirectorApprovalRequest.java:46-48`) pero el DTO no lo expone. Tampoco hay enlace al legajo del alumno ni a la materia/matrícula (`programEnrollmentId` y `subjectId` llegan y no se usan). Agregar `requestedByName` (y `decidedByName`) al DTO y un enlace "Ver legajo" para decidir con contexto (estado académico, deuda). Requiere backend. | Sí |
| L4B-04 | Media | `DirectorExcepcionDetalle.jsx:93,43` | La pill de estado solo aparece si ya está decidida; una excepción pendiente no muestra estado en el detalle (sí en la lista, `DirectorAprobacionesExcepciones.jsx:32`). Mostrar siempre la pill ("Pendiente de revisión") y usar `ESTADO_TRAMITE_LABEL` con `REQUESTED` (hoy el mapa solo tiene APPROVED/REJECTED, `aprobaciones.js:1-4`, y el fallback usa tono `warning` por casualidad). | No |
| L4B-05 | Media | `useExceptionApprovals.js:11-25`, `DirectorApprovalRequestController.java:58` | El historial hace 2 requests completos (APPROVED y REJECTED) y los une/ordena en cliente; el listado backend no pagina ni filtra por fecha (`findByStatus`). Con el tiempo crece sin tope. Proponer paginación y filtros de servidor (`page`, `size`, `from`, `to`, `q`) o, al menos, un solo `status in (…)`. También: si falla una de las dos queries, `isError` oculta ambas (`:24`). Cruza con la auditoría de P-L4-1 (conteos en cliente, I-01). | No |
| L4B-06 | Media | `BandejaTramites.jsx:103,49`; `DirectorAprobacionesExcepciones.jsx:48` | El placeholder dice "Buscar por nombre…" pero busca también por carrera y materia. Cambiar a "Buscar por alumno, carrera o materia…". No hay filtro por tipo de excepción (`LATE_EXAM` / `PREREQUISITE_WAIVER`) ni por carrera; hay que agregarlo como filtro estilo Excel (regla del repo para listados) en lugar de depender solo de texto libre. | Sí (chico) |
| L4B-07 | Media | `BandejaTramites.jsx:95-100,31-36` | Las pestañas no muestran conteo (el director no ve cuántas pendientes hay sin entrar) y el estado (tab, búsqueda, fechas, página) no vive en la URL: al volver del detalle (`DirectorExcepcionDetalle.jsx:57,68` navega a la bandeja) se pierde tab y filtros. Guardar tab y filtros en query params y mostrar "Pendientes (n)". Componente compartido: impacta DI-03 y DI-04. | Sí |
| L4B-08 | Media | `DirectorAprobacionesExcepciones.jsx:16-36` | La fila no incluye la justificación (primeras palabras) ni antigüedad; el director debe abrir cada una. Agregar extracto de justificación y marcador "hace N días" en pendientes, ordenado por antigüedad por defecto (hoy `recientes` primero, `BandejaTramites.jsx:33`, lo opuesto a priorizar lo más viejo). | Sí (chico) |
| L4B-09 | Baja | `DirectorExcepcionDetalle.jsx:78-84`, `UnavailableRequestState.jsx:8` | Accesibilidad: el skeleton de carga (`:33-39`) no anuncia estado (`aria-busy`/`role="status"`); `UnavailableRequestState` trata 400 como "no existe" (`:8`), puede esconder errores de validación. Las filas `Link` no tienen texto accesible resumido (todo en un solo nodo, ver `:20-26`), aceptable. El botón "← Excepciones" duplica el de `BandejaTramites` y podría ser un `Link`. | No |
| L4B-10 | Baja | `DirectorExcepcionDetalle.test.jsx` (4 tests: 404, notas aprobada, conflicto, error de rechazo); `DirectorAprobacionesExcepciones.test.jsx` (2 tests) | Tests faltantes: aprobar con éxito (toast + navegación), rechazar con éxito, estado solo-lectura de rechazada, que los botones se deshabilitan mientras decide, filtro por texto/orden/paginación de `BandejaTramites` (no hay test propio visible en este paquete), historial con una de las dos queries fallando. Los nombres existentes están en inglés (correcto). | No |
| L4B-11 | Baja | `DirectorExcepcionDetalle.jsx:101-109` | Presentación del detalle: la justificación y las notas van entre comillas tipográficas en una GlassCard de texto plano; "Notas:" no dice quién ni cuándo. Con L4B-03 pasar a bloque con etiqueta "Decidido por X el …". Respetar Dirección B (Épica 26): sin cambios visuales propios aquí. | Con L4B-03 |

## Cruce con Épica 28
- I-01 (Inicio del Director, `Épica 28` línea 48) cubre la bandeja "Requiere tu aprobación" y sus conteos, no esta pantalla: L4B-05 y L4B-07 se coordinan con P-L4-1 (L4A-xx) y no se duplican.
- No hay ítems previos de Épica 28 sobre excepciones (búsqueda de "excepci", "DI-02", "L4B-"): todos los IDs son nuevos.
- PR-10 ítem 3 (motivo en rechazo de correcciones) y L4B-02 son la misma decisión de producto: consolidar en una `D-L4-xx`.

## Decisiones para Gabriel (propuestas D-L4-xx)
1. ¿Motivo de rechazo obligatorio en excepciones (y en todo el hub de aprobaciones)?
2. ¿La aprobación pide confirmación + nota opcional?
3. ¿El historial se pagina/filtra en servidor ahora o se deja cliente hasta tener volumen?

## Huecos de backend
`requestedByName`, `decidedByName` (y `decidedAt` ya existe) en `DirectorApprovalRequestResponse`; filtros y paginación en `GET /director-approval-requests`.

## No verificado
No se corrió la app ni Vitest; no se leyó `BandejaTramites` con su test propio (existencia no confirmada); no se verificó si el selector de fechas debería ser un componente de `components.md` en lugar de `<input type="date">` nativo (`BandejaTramites.jsx:114,123`); mapeo HTTP de `InvalidDirectorApprovalRequestStateException` a 409 asumido por `aprobaciones.js:19`.
