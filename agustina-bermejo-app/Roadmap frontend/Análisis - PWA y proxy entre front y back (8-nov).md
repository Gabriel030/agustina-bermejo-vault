---
proyecto: agustina-bermejo-app
tipo: análisis (solo lectura; no se tocó el repo)
fecha: 2026-11-08
base: origin/develop @ 8f1136f0 (8-nov 14:02). El worktree/rama local (refactor/cycle-identity-api) NO tiene PWA; todo lo de la Parte A se leyó con `git show origin/develop:...`
estado: borrador para decisión de Gabriel
---

# Análisis: PWA y proxy entre front y back (8-nov)

Convenciones: **[V]** verificado leyendo código o ejecutando algo en esta sesión; **[M]** medido; **[I]** inferido (razonamiento, no ejecutado); **[G]** conocimiento general de la tecnología, no verificado contra la documentación en esta sesión. Rutas `front/` = `frontend/`, `back/` = `backend/src/main/java/com/red_escuela/backend/`, siempre sobre `origin/develop`.

Qué se ejecutó: `npm ci` + `vite build` de `origin/develop` en un directorio temporal (fuera del repo), `vite preview` y Lighthouse 12 (Chrome headless) contra `/login`. Limitación: la máquina tenía load average 27-37 (`uptime`), así que los tiempos de Lighthouse son solo indicativos; los tamaños de bundle no dependen de la carga.

---

## Resumen ejecutivo

**Prioridad (ampliación del 8-nov): Parte C, más datos locales cifrados y fluidez.** Lo central:
- El cifrado ya existe (AES-GCM, clave no extraíble, borrado criptográfico). Cifrar casi no cuesta (13-16 ms por MB medidos); lo caro es el `base64` del persister (~200 ms por MB en el hilo principal) y que reescribe el cache entero: hay que rediseñarlo **antes** de sumar datos (FL-03).
- Ninguna variante de manejo de clave frena un XSS; la defensa real es CSP estricta. Para equipos compartidos la mejora real es C4 (frase o passkey).
- La lentitud percibida viene más de **refetch y cascadas** que de la falta de caché: `staleTime` 0 en casi todo (11 de 197 `useQuery` lo definen), 182 `invalidateQueries` contra 2 `setQueryData`, `invalidateQueries(['me'])` que refresca todo el perfil, arranque en 4-5 viajes en serie (`/auth/refresh` → `/me` → `/me/modules` → chunk → datos) y `lazyPage.preload` sin ningún uso.
- Backlog FL-01 a FL-15 en C.7. Decisiones tuyas: estado de cuenta offline (contradice la regla del 7-nov), rosters de docentes (datos de terceros) y cola de escrituras offline.
- La Parte B (proxy) sigue vigente con menor prioridad; el proxy ayuda a FL-11 (compresión).

1. **La PWA existe solo en develop** (manifest, SW con Workbox `injectManifest`, banner de actualización, cache offline cifrado con whitelist de 4 hooks). Push no existe en absoluto (ni front ni back). Está razonablemente bien pensada en privacidad: el SW nunca cachea la API y no se persiste facturación, notas ni egreso (hay un test guard que lo impide).
2. **Hallazgo concreto (medido):** la CSP del `index.html` bloquea el script de Google Sign-In. Lighthouse en el build de producción registró: `Loading the script 'https://accounts.google.com/gsi/client' violates ... "script-src 'self' 'unsafe-inline'"`. El login con Google (`front/src/features/identity/pages/Login.jsx:187`) muy probablemente no funciona en producción hoy [M para el bloqueo, I para el efecto final en pantalla].
3. **El mayor riesgo de seguridad del front sigue siendo** el refresh token (7 días) en `localStorage` en claro (`front/src/api/client.js:150,161`, `AuthContext.jsx:26,33,48,60`). El access token (15 min) vive solo en memoria. La corrección no requiere BFF.
4. **Hoy no hay artefacto de despliegue en develop** (sin Dockerfile, nginx, Caddy; `docker-compose.yml` solo trae Postgres). La URL de la API se hornea en el build (`VITE_API_BASE_URL`), lo que choca con "un solo código" por instituto. La pregunta "¿proxy?" es en realidad "¿quién sirve los estáticos y con qué cabeceras?", y eso hay que resolverlo igual.
5. **Recomendación (detalle en Parte B.6):** reverse proxy de mismo origen (Caddy o nginx, un contenedor por instituto) sirviendo estáticos + `/api`, más endurecer Spring, y después mover solo el refresh token a cookie `HttpOnly`. **No hacer BFF.** Cloudflare/WAF queda como capa opcional posterior, disparada por un incidente o por la cantidad de institutos, no como base.

---

# PARTE C — PRIORIDAD (ampliación pedida el 8-nov): más datos locales cifrados y fluidez percibida

Pedido de Gabriel: permitir más datos en la PWA/offline **cifrándolos**, para mejorar experiencia y fluidez. Esta parte va primero porque es la prioridad; las Partes A (estado PWA) y B (proxy) siguen más abajo y la B pasa a menor prioridad.

Qué se midió extra: `vite build` de `origin/develop` en copia temporal fuera del repo con `rollup-plugin-visualizer` (composición por paquete y por chunk), un micro-benchmark de AES-GCM/base64/JSON con WebCrypto de Node (el mismo código de `offlineCrypto.js`), y conteos con `grep` sobre `frontend/src` (sin tests). Los tiempos del benchmark son de Node en una máquina con load average 12-25: sirven para comparar partes entre sí, no como valor absoluto en un celular (esperar un múltiplo, [I] 3-4x).

## C.0 Punto de partida (ya existe en develop, no hay que empezar de cero)

- Persistencia con `PersistQueryClientProvider` + persister async sobre IndexedDB, **cifrada** con AES-GCM 256, clave no extraíble por usuario, AAD con usuario y versión, falla cerrada y borrado criptográfico (`front/src/api/offlinePersistence.js`, `offlineCrypto.js`, `offlineKeyVault.js`). Es la fase C1 del plan `Épica 25/Cifrado del cache offline`, ya implementada.
- Marcado por hook con `offlineQuery(nivel, ...)` y whitelist cerrada por test: `useNotifications` (N0), `useNovedades` (N0), `useMySchedule` (N1), `useStudentAttendance` (N2) (`offlinePersistence.guard.test.js`). Es decir, C2 y parte de C3 también están.
- Pendientes del plan: sello "Actualizado hace X" en todos los bloques, C4 (bloqueo con frase o passkey), N3 notas y N4 progreso (condicionados a CSP y pentest), y la regla escrita **"Facturación: nunca, ni cifrada"** (plan §3).
- Conclusión: lo que falta no es "cifrar", es (1) **decidir qué más entra** y (2) hacer que el mecanismo **escale** (hoy serializa y reescribe el cache entero, ver C.3) y (3) **cortar los refetch innecesarios** que hoy hacen que cada pantalla vuelva a pedir todo (C.4-C.5).

## C.1 Qué conviene persistir por rol

Reglas que propongo y que respetan tu lista de "NUNCA":
- Solo datos **propios** del usuario o **catálogos institucionales no personales**.
- Datos de **otras personas** (rosters, padrón, legajos): solo en memoria, o proyección mínima si el caso de uso lo justifica (decisión tuya, ver docente).
- Nunca blobs/archivos, nunca texto libre sensible (motivos de justificación), nunca nada que permita *accionar* con plata con un dato viejo.
- Todo bloque persistido lleva sello de antigüedad y TTL (hoy 24 h global, `OFFLINE_MAX_AGE_MS`); propongo TTL por nivel (N0-N2 24 h, N3 12 h).

| Rol | Persistir (propuesto) | Nivel | Endpoint (medición A0 de tamaño) | Condición / riesgo |
|---|---|---|---|---|
| Todos | Catálogos no personales: períodos, carreras, materias, feriados, esquemas de evaluación, aulas, **módulos activos del instituto** (`/me/modules`) | N0c (nuevo) | `/terms` 1,1 KB, `/programs` 0,6 KB, `/holidays`, `/me/modules` | Sin riesgo de privacidad; es el mayor beneficio por KB (los usa casi toda pantalla). Hoy `/me/modules` bloquea el render (C.5) |
| Alumno | Horario y comisiones (ya), notificaciones y novedades (ya), asistencia agregada (ya) | N0-N2 | `/me/schedule`, `/me/announcements`, `/me/notifications`, `/me/section-enrollments/{id}/attendance` | Ya están |
| Alumno | **Notas publicadas** y progreso de carrera | N3 | `/me/section-enrollments/{id}/grade-items` 0,7 KB, `/me/program-enrollments/{id}/progress` 0,2 KB | Plan §3: esperar CSP real + pentest 24.6a sin XSS/sesión abiertos. Datos chicos y de alto valor percibido. TTL 12 h, proyección sin `finalScore` crudo si no se publicó |
| Alumno | **Estado de cuenta** | **Decisión tuya** | `/me/program-enrollments/{id}/invoices` 10 KB | Contradice la regla escrita el 7-nov ("facturación nunca"): un saldo viejo puede inducir a pagar o no pagar y el estado "regular" depende de pagos al día. Si lo querés: solo **resumen de solo lectura** (cuotas, vencimientos, estado) con sello grande, botones de pago deshabilitados sin red, sin medios de pago ni comprobantes. Recomiendo **dejarlo para el final**: la facturación ya es una pantalla de uso en línea y el beneficio de fluidez es bajo frente al riesgo |
| Docente | Mis comisiones (lista) y horarios propios | N1d | lista de comisiones del docente | Propios; sin riesgo especial |
| Docente | **Roster** de la comisión (nombre, apellido, legajo) | N2d | `/program-sections/{id}/roster` 4,8 KB | Son datos de **terceros** (alumnos): por tu regla serían "nunca". Propongo solo proyección mínima (sin contacto, sin documento, sin notas), TTL corto y limpieza al logout; si preferís cumplir la regla al pie de la letra, queda en memoria con `staleTime` alto (da casi la misma fluidez dentro de la sesión) |
| Docente | Grilla de notas (`grade-grid` 24 KB) y asistencia a tomar | **No** persistir | | Datos de terceros y se edita: conflictos. Mejor fluidez vía `setQueryData` (C.5) y, a futuro, cola de escrituras (FL-13) |
| Staff (preceptor, administrativo, director) | Catálogos (arriba) y **estructura académica** (ciclos, aulas, ofertas) | N0c | `/academic-offering-cycles`, `/terms/{id}/classrooms/availability` | No personales |
| Staff | Listados frecuentes con personas: padrón (`/students` **137 KB**, 650 alumnos), `/staff`, legajos, deudores | **No** persistir | | Datos masivos de terceros (incluye DNI/contacto): no al disco. En memoria con `staleTime` 30-60 s y paginación server-side (C.5) |
| Todos | Comprobantes, medios de pago, documentos personales, certificados, avatar, perfil completo (DNI, dirección), listado de sesiones, motivos de justificación | **NUNCA** | | Ya prohibido por el guard test para billing/evaluation/graduation; extenderlo a `identity` sensible |

El guard test se ajusta por **nivel** y no solo por archivo (hoy es una lista de 4 archivos): un test que falle si un hook de nivel N3+ aparece sin el gate de CSP/aprobación, y que prohíba por regex rutas `/students`, `/staff`, `/documents`, `/invoices` fuera de la excepción explícita.

## C.2 Cifrado: qué protege cada diseño de clave y qué no

Las 4 formas de proteger la clave, contra amenazas reales (el plan C1 ya tiene la tabla larga; esta es la comparación por diseño):

| Amenaza | Hoy: clave no extraíble en IDB | Clave derivada del access token en memoria | Clave derivada del refresh token | Clave entregada por el servidor al abrir sesión | Passkey PRF / frase (C4) |
|---|---|---|---|---|---|
| Alguien mira IndexedDB con DevTools o ve un volcado parcial | Protege | Protege | Protege | Protege | Protege |
| Logout / cambio de usuario (borrado criptográfico) | Protege (se borra la clave primero) | Protege | Protege | Protege | Protege |
| Copia del perfil del navegador / disco sin cifrar | **No** (clave y blob en el mismo perfil) | Protege (la clave no está en reposo) | **No** hoy (el refresh está en `localStorage`) | Protege si la clave no se guarda en reposo | Protege (sin la frase/passkey) |
| Equipo compartido **sin** logout | **No** (la app se abre sola) | Protege tras cerrar la pestaña, pero... | No | Parcial | Protege |
| XSS en la app | **No** | **No** | **No** | **No** | **No** mientras esté desbloqueado |
| Extensión de navegador con acceso al sitio | **No** | **No** | **No** | **No** | **No** mientras esté desbloqueado |
| Arranque en frío **sin red** | Funciona | **No funciona**: el access token vive en memoria y se pierde al recargar | Funciona | **No funciona** (necesita red para pedir la clave) | Funciona tras desbloquear |
| Costo de fricción | Cero | Cero | Cero | Cero | Pedir frase/passkey por arranque |

Lectura honesta, sin vender de más:
- **Ninguna variante frena un XSS**: el script del origen usa la `CryptoKey` (o la clave en memoria) igual que la app. "Clave en memoria" no mejora esto. La defensa real contra XSS es CSP estricta como header, sin `unsafe-inline`, y sanitización (Etapa 3 de la Parte B y backlog A.5 ítem 1).
- Derivar la clave del **access token** (15 min, solo en memoria) rompe el objetivo (arranque offline) y además el token rota cada 15 min, forzando re-cifrar todo; descartado.
- Derivar del **refresh token** hoy no suma (está en el mismo `localStorage`) y **choca con mover el refresh a cookie HttpOnly** (el JS no podría derivar nada); descartado.
- Clave **servida por el backend**: sirve contra copia de perfil, pero obliga a conexión para abrir el cache: para una PWA offline-first es contradictorio; solo tendría sentido para N3+ con ventana corta.
- Lo que sí da más protección real en equipo compartido es **C4 (frase o passkey con PRF)**, opt-in, para los niveles N3 en adelante; para N0-N2 alcanza con la clave actual + logout + TTL.
- Qué sí garantiza el cifrado actual (y vale mantenerlo): borrado criptográfico instantáneo, atado a usuario y versión (AAD), nada legible a simple vista, falla cerrada.

## C.3 Costo de performance del cifrado (medido)

Benchmark con el mismo esquema que `offlineCrypto.js` (JSON → AES-GCM → base64 → JSON del sobre), Node con WebCrypto, dos corridas, máquina con carga:

| Tamaño del cache | `JSON.stringify` | AES-GCM cifrar | **base64 + sobre** | **Total escritura** | Leer: descifrar + base64 inverso + parse | Tamaño en IDB |
|---|---|---|---|---|---|---|
| 50 KB | 0,2 ms | 1-2 ms | 5 ms | ~8 ms | ~8 ms | 67 KB |
| 250 KB | 2 ms | 1 ms | 33 ms | ~37 ms | ~5 ms | 336 KB |
| 1 MB | 9-24 ms | 13-16 ms | **190-208 ms** | **~230 ms** | ~22 ms | 1,3 MB |
| 5 MB | 34-110 ms | 24-35 ms | **680-934 ms** | **0,74-1,08 s** | 180-300 ms | 6,7 MB |

Lo que dice el dato:
1. **AES-GCM casi no cuesta** (13-16 ms por MB, con aceleración por hardware). Cifrar no es el problema.
2. El costo dominante es `toBase64` (`offlineCrypto.js:6-12`): un bucle byte a byte que concatena strings. 1 MB cuesta ~200 ms **en el hilo principal**; 5 MB, casi 1 s.
3. El persister **reescribe el cache entero** cada vez que cambia algo, con throttle de 1 s (`throttleTime = 1e3` en `@tanstack/query-async-storage-persister`) y `shouldDehydrateQuery` por query. Con polling de notificaciones cada 15 s (`useNotifications.js:11`), novedades 60 s y horario 5 min, hay escrituras completas periódicas.
4. Hoy el blob es chico (4 hooks, pocos KB) y no se nota. **Al sumar notas, catálogos y rosters, el costo crece de forma lineal en cada escritura**. Es el motivo para rediseñar antes de ampliar.
5. Leer al arrancar (hidratar todo antes de poder usar el cache): 5-25 ms hasta 1 MB. Aceptable.

Diseño recomendado del persister (paquete FL-03):
- Guardar el texto cifrado como `ArrayBuffer` en IndexedDB (soporta binarios por clonado estructurado) en vez de base64: elimina la parte dominante y el 33 % de sobrepeso.
- Persistir **por query** (una clave de IndexedDB por `queryKey`, cada una cifrada con su IV) y escribir solo la que cambió, en lugar de un único blob global.
- Presupuesto total (p. ej. 2 MB) con descarte LRU por antigüedad y por nivel; métrica del tamaño en consola de depuración.
- Si algún caso supera 1 MB: cifrar en un Web Worker (la `CryptoKey` se puede transferir por clonado estructurado).
- No persistir si el dato no cambió (comparar con `structuralSharing` antes de dehydratar).

## C.4 Estrategia de caché de datos (TanStack Query)

Lo que hay hoy (conteo en `frontend/src`, sin tests): **197** `useQuery`, **8** `useQueries`, **147** `useMutation`, **11** `staleTime` explícitos, **0** `useInfiniteQuery`, **0** `prefetchQuery`, **2** `setQueryData`, **1** `onMutate`, **182** `invalidateQueries`, **56** `.refetch()` manuales, **29** usos de `placeholderData/keepPreviousData` (bien), **0** ETag. Defaults globales en `queryClient.js:7`: `retry:false`, `refetchOnWindowFocus:false`, `networkMode:'offlineFirst'`, `gcTime` 24 h, y `staleTime` por omisión = 0.

Consecuencia directa de `staleTime = 0`: la app ya muestra el dato cacheado al instante (stale-while-revalidate implícito por el `gcTime` de 24 h) **pero vuelve a pedirlo al servidor cada vez que se monta un componente**, aunque haya cambiado hace 2 segundos. Solo 11 hooks lo evitan. Eso es tráfico y spinners evitables, no cacheo faltante.

Propuesta (política por tipo de dato):

| Tipo | `staleTime` | `gcTime` | Persiste | Refresco | Ejemplos |
|---|---|---|---|---|---|
| Catálogo institucional | 10-30 min | 24 h | Sí (N0c) | Al montar si venció | `/terms`, `/programs`, `/holidays`, `/me/modules` (hoy 60 s) |
| Horario / comisiones del alumno | 5 min | 24 h | Sí (N1) | Poll cada 5 min ya existe | `/me/schedule` (hoy 60 s) |
| Notificaciones y novedades | 15-60 s | 24 h | Sí (N0) | Poll con pausa en segundo plano | `useNotifications.js:11` |
| Asistencia / notas propias | 1-5 min | 12-24 h | Sí (N2-N3) | Invalidación puntual por mutación | `useStudentAttendance.js:37` |
| Roster / listas de terceros | 1-5 min | 30 min | No | Al montar si venció | `/program-sections/{id}/roster` |
| Grillas en edición (notas) | 0-15 s | 5 min | No | `setQueryData` desde la respuesta | `grade-grid` |
| Dashboards financieros / deuda | 30-60 s | 5 min | **Nunca** | Manual + intervalo | `financial-dashboard`, `debtors` |
| Perfil propio | 5 min | 24 h | Solo nombre y roles (ya) | `setQueryData` tras `PUT /me` | `['me']` |

Convenciones concretas:
- **Un default global** `staleTime: 30_000` y sobrescrituras por dominio mediante *fábricas de keys* (`meKeys.schedule()`, `attendanceKeys.roster(type, id)`): elimina los strings sueltos (hoy hay claves tipo `['me', ...]`, `['alumno', id]`, `['alumnos']` repartidas en 30+ hooks).
- **Jerarquía de keys sin colisiones**: hoy `usePerfilPropio` usa `['me']` (`useMiPerfil.js:5`) como raíz y también cuelgan de `['me', ...]` horario, módulos, novedades, sesiones, notificaciones. Invalidar `['me']` toca todo (ver C.5). Mover el perfil a `['me','profile']`.
- **Invalidación puntual**: `invalidateQueries({ queryKey, exact: true })` o `refetchType: 'none'` (marca vencido sin pedir ya) para lo que no está en pantalla.
- **Optimistic updates** (`onMutate` + `setQueryData` + rollback) para acciones de un clic: marcar leído (ya está), marcar asistencia por fila, justificar, preferencias de notificación, aprobar/rechazar en bandejas.
- **Prefetch de rutas probables**: `lazyPage` ya expone `.preload()` (`routes/lazyPage.jsx:14`) pero **nadie lo llama** (0 usos fuera de la definición). Sumar: `onPointerEnter/onFocus` del menú → `preload()` y `prefetchQuery` del dato principal de esa pantalla; tras el login, precargar el chunk de la pantalla de inicio del rol mientras corre `/me`.
- **ETag / `If-None-Match`**: el backend no usa ETags (sin `ShallowEtagHeaderFilter` ni lógica de `If-None-Match`; `If-Match` solo aparece en la lista de headers CORS). Además `NoStoreResponseFilter` marca `no-store` justo las rutas `/me/**` (`NoStoreResponseFilter.java:36-41`), por lo que el navegador **no** guardaría ni revalidaría esas respuestas: un ETag exigiría cambiar a `private, no-cache` en las rutas calientes y evaluar el riesgo de caché compartido. Beneficio medio y complejidad media: primero compresión y `staleTime`; ETag solo para `/me/notifications`, `/me/announcements`, `/me/schedule`.
- **Compresión**: `application.properties` no define `server.compression.*` [V] (por defecto Spring la deja apagada [G]); `/students` pesa 137 KB sin comprimir y `debtors` 128 KB (medición A0). Con el proxy de la Parte B se comprime ahí; sin proxy, habilitar `server.compression.enabled=true` es de una línea.
- **Paginación**: el `DataTable` pagina **en el cliente** cuando recibe `pageSize` (`components/table/DataTable.jsx:271,302,310`): el servidor igual manda todo. Solo 3 hooks usan `apiFetchWithTotal` (paginación real con `X-Total-Count`). 27 pantallas usan `DataTable` y al menos 20 archivos no pasan `pageSize`, así que renderizan todas las filas. No hay `useInfiniteQuery` ni virtualización.

## C.5 Dónde se refresca de más (actualización de componentes puntuales)

Proporción general: **182** `invalidateQueries` frente a **2** `setQueryData`. Casi toda mutación termina pidiendo de nuevo lo que ya conoce.

| # | Dónde (archivo:línea, develop) | Qué hace hoy | Qué podría ser puntual |
|---|---|---|---|
| 1 | `identity/hooks/useMiPerfil.js:12` (`useActualizarPerfil`) y `:76-77` (`useSubirAvatar`) | `invalidateQueries({queryKey:['me']})`. Como `['me']` es prefijo de `['me','schedule']`, `['me','modules']`, `['me','announcements']`, `['me','notifications']`, `['me','section-enrollments']`, `['me','sessions']`..., un cambio de teléfono o de foto **refresca todas las pantallas activas de `me`** | `setQueryData(['me','profile'], respuestaDelPUT)` y, para el avatar, solo `['me','avatar']` |
| 2 | `enrollment/hooks/useCatalogo.js:85-86` (inscripción a curso) | Invalida `['mis-solicitudes-curso']` y `['me']` (otra vez toda la familia) | Invalidar exactamente `['me','profile']` y las solicitudes; los roles nuevos se leen una vez |
| 3 | `attendance/hooks/useDocenteAsistencia.js:25-28` (`useGuardarAsistencia`); también `:46-48` y `:95-97` | Un solo "guardar asistencia" dispara **4 refetch** (roster, historial, reporte de ausencias, clase del día) | `setQueryData` de `roster` y `class-session` con la respuesta; marcar historial y reporte como vencidos con `refetchType:'none'` (se piden cuando se abren) |
| 4 | `evaluation/hooks/useTeacherGradeGrid.js:36` (`saveGradeCells`) | Guarda N celdas, informa el resultado por celda (`onCellResult`) y después `invalidateQueries(gridKey)`: **vuelve a bajar la grilla completa** (24 KB con 16 alumnos en A0; crece con la comisión) | Aplicar con `setQueryData` las celdas guardadas; refetch solo si falló alguna |
| 5 | `announcements/hooks/useMarcarAvisoLeido.js:15-26` | Ya hace optimistic update (buen patrón), pero `onSuccess` invalida `['me','notifications']` | Decrementar el contador local con `setQueryData`; refrescar con el poll normal |
| 6 | `identity/hooks/useAccionesLegajo.js:13-14` | Cada acción sobre un legajo invalida `['alumno', id]` y la lista completa `['alumnos']` (la lista que trae 137 KB) | Invalidar la lista solo si el cambio altera campos que se muestran en ella; si no, `refetchType:'none'` |
| 7 | `identity/hooks/useProspectos.js:69-71` | Una conversión invalida `students`, `alumnos` y `prospects` | Quitar el prospecto de la caché con `setQueryData` y marcar las otras como vencidas |
| 8 | `enrollment/hooks/useStaffEnrollment.js:90` y `identity/pages/tabs/AcademicoTab.jsx:164-165` | `allQueries.forEach(q => q.refetch())` / `progress.refetch(); sections.refetch()` al terminar una acción | Un solo `invalidateQueries` por prefijo con `refetchType:'active'`, o `setQueryData` del resultado |
| 9 | `context/AuthContext.jsx:87` | `queryClient.invalidateQueries()` **sin filtro** al restablecer la sesión | Aceptable una vez por reconexión; limitar a las queries marcadas `offline` |
| 10 | `notifications/hooks/useNotifications.js:11`, `useNovedades.js`, `useMySchedule.js:25` | 3 intervalos distintos (15 s, 60 s, 5 min), cada uno con su request, y cada actualización reescribe el blob cifrado completo | Un solo `GET /me/summary` (contadores) o ETag/`304`; refetch del detalle solo si cambió |

Regla práctica para el equipo: *toda mutación declara qué `queryKey` exacta cambia y cómo (`setQueryData`) o qué queda vencido (`refetchType:'none'`)*; `invalidateQueries` con prefijo ancho solo con justificación. Un test que cuente los refetch tras una mutación (MSW) vuelve esto verificable.

## C.6 Qué entorpece la carga de pantallas (medido y verificado)

**Composición del bundle** (visualizer sobre el build de develop; "renderizado" ≈ tamaño antes del minificado final, útil para comparar):

| Paquete / feature | Renderizado | gzip | Dónde cae |
|---|---|---|---|
| `features/billing` (todo) | 861 KB | 246 KB | Repartido en chunks lazy por página (`AdministrativoFacturacion` 101 KB / 32 KB gzip) |
| `recharts` | 673 KB | 212 KB | Chunk propio de 383 KB (111 KB gzip), solo pantallas con gráficos |
| `react-dom` | 548 KB | 96 KB | `react-vendor`, ruta crítica |
| `features/academic-structure` | 519 KB | 128 KB | lazy |
| `motion-dom` + `framer-motion` | 284 + 98 KB | 93 + 33 KB | Chunk `motion` **en la ruta crítica** (41,6 KB gzip) |
| `zod` | 216 KB | 55 KB | `forms`, no crítico |
| `@tanstack/query-core` + `table-core` | 148 + 119 KB | 42 + 21 KB | Chunk `query` **en la ruta crítica**; `table-core` va ahí porque `manualChunks` agrupa todo `@tanstack` (`vite.config.js:57`) |
| `radix` (select, menu, tooltip, floating-ui) | 373 KB (chunk) | 44,5 KB | **en la ruta crítica** |
| `sonner` | 67 KB | 14 KB | dentro de la entrada |

Hallazgos:
1. **La ruta crítica del login (263 KB gzip de JS) incluye cosas que el login no usa**: `table-core` (no hay tablas en login), los componentes de `radix` select/menu/tooltip, `sonner` y el motor de `motion` completo. `motion` se importa en `Login.jsx`, `ForgotPassword.jsx`, `VerificacionEmail.jsx`, `Registrarse.jsx` y `layouts/RoleShell.jsx` (transición de página con `AnimatePresence`). Con `LazyMotion` + componentes `m` + `domAnimation` el motor se carga bajo demanda y la parte inicial baja bastante [G; medir antes de prometer números].
2. **Cascada de arranque (waterfall) verificada en código**: HTML → entrada y modulepreloads → `POST /auth/refresh` y luego `GET /me` **en serie** (`AuthContext.jsx:25-35`) con `CargaInicial` bloqueando (`AppRouter.jsx:65`) → render de la ruta → `ModuleGate` pide `GET /me/modules` y muestra spinner hasta que llega (`ModuleGate.jsx:11-20`; devuelve `children` recién entonces) → **recién ahí** se descarga el chunk lazy de la página → las queries de la página. Son 4-5 viajes en serie antes de ver contenido real. Con la red simulada de Lighthouse móvil (RTT 150 ms) eso son más de 600 ms solo de espera de red, antes de cualquier trabajo de CPU [I]. Y `['me','modules']` **no se persiste**, así que tampoco ayuda en el arranque offline.
3. **Listas sin virtualización ni paginación de servidor**: 0 librerías de virtualización; `DataTable` renderiza todas las filas salvo que reciba `pageSize` (y entonces pagina en el cliente igual, después de bajar todo). Con 650 alumnos `/students` son 137 KB y 658 queries en el servidor (A0); `debtors` tarda p95 4 s con 2.607 queries. Para listas mayores a ~200 filas: paginación server-side + `keepPreviousData` (ya hay 29 usos) y, en tablas largas de scroll, `@tanstack/react-virtual`.
4. **Refetch por montaje** con `staleTime = 0` (C.4): cada navegación vuelve a pedir lo que se vio hace segundos.
5. **JSON sin comprimir** desde Tomcat (C.4).
6. **Trabajo en el hilo principal**: el cifrado/base64 del cache (C.3); `AnimatePresence` en cada cambio de ruta; tablas completas; la nota de Lighthouse sobre `mainthread-work-breakdown` no sirve por la carga de la máquina. Ya está activo el React Compiler (`vite.config.js`), que reduce re-renders, pero no hay medición de renders con Profiler: **medir antes de optimizar** en grilla de notas, toma de asistencia y padrón.
7. **Precache de 3,3 MiB en la primera visita** (A.1): descarga las pantallas de todos los roles; compite con la carga inicial en móviles.
8. **Imágenes y fuentes**: no son un problema (sin imágenes de contenido; 2 woff2 `latin` en login, ~59 KB, `font-display: swap`).
9. **Sin presupuesto en CI**: el CI corre `npm run build`, no `build:check` (`ci.yml:602`), y no hay Lighthouse CI ni medición real de usuarios.

## C.7 Backlog priorizado por fluidez percibida (paquetes ≤100k tokens)

Orden = impacto en lo que la persona *siente* (tiempo hasta ver contenido, ausencia de spinners y de recargas), con las dependencias respetadas. "Gate" = requiere una decisión o un requisito de seguridad antes.

| # | Paquete | Qué entrega (observable) | Tokens | Depende / gate | Riesgo principal |
|---|---|---|---|---|---|
| FL-01 | **Arranque sin cascada** | Al abrir la app instalada se ve el shell y la última pantalla al instante: render optimista con el perfil mínimo ya guardado, `/me/modules` persistido y sin spinner bloqueante, `preload()` del chunk del rol en paralelo a `/auth/refresh`, y revalidación en segundo plano | ~60k | Ninguna (reusa `readOfflineProfile`, `lazyPage.preload`) | Mostrar un shell de un usuario cuya sesión resulta inválida: manejar 401 vaciando todo (ya existe `limpiarSesion`) |
| FL-02 | **Política de caché por dominio** | Las pantallas dejan de reabrirse con spinner: `staleTime` por tipo (C.4), fábricas de `queryKey` para `me`, `attendance`, `alumno`, `billing`, y perfil movido a `['me','profile']` | ~80k | Ninguna | Datos "viejos" donde antes eran siempre frescos: definir tiempos por dominio y tests con reloj simulado |
| FL-03 | **Persister que escala** | Permite sumar datos sin trabar el hilo: ciphertext binario sin base64, persistencia por query, presupuesto y descarte LRU, medición | ~70k | Ninguna; **prerrequisito de FL-04, 05, 07** | Migrar el blob existente (se descarta y regenera por `buster`, aceptable) |
| FL-04 | **Catálogos y módulos offline (N0c)** | Menús, períodos, carreras, feriados y módulos disponibles al instante y sin red | ~50k | FL-03 | Bajo (datos no personales); actualizar guard test |
| FL-05 | **Actualizaciones puntuales** | Guardar asistencia, notas, perfil y marcar leído no recarga la pantalla: ítems 1-8 de C.5 con `setQueryData`/`refetchType:'none'` y tests que cuentan requests | ~80k | FL-02 | Estado local divergente del servidor: siempre revalidar en segundo plano |
| FL-06 | **Alumno: notas publicadas y progreso (N3) con sello** | El alumno ve sus notas y avance sin red, con "Actualizado hace X" | ~90k | FL-03; **gate**: CSP como header sin `unsafe-inline` + pentest 24.6a (plan §3) + tu aprobación | Dato viejo visto como actual (sello y TTL 12 h); XSS (CSP) |
| FL-07 | **Prefetch por intención** | Navegar a la sección siguiente es instantáneo: `preload` + `prefetchQuery` al pasar el cursor/foco por el menú y al abrir la pantalla previa de un flujo | ~50k | FL-02 | Pedidos de más en datos de terceros: acotar a pantallas frecuentes |
| FL-08 | **Bundle de la ruta crítica** | Login y shell cargan menos JS: `LazyMotion`, sacar `table-core` y radix pesado del chunk crítico (`manualChunks`), `sonner` diferido, precache por rol, `build:check` y Lighthouse CI en el flujo | ~70k | Medición base previa | Romper animaciones o regresiones visuales: revisar con `ux-advisor` |
| FL-09 | **Listas grandes: paginación de servidor + virtualización** | Padrón, rosters y tablas de facturación abren rápido y scrollean fluido; búsquedas con `keepPreviousData` | ~100k (cortar en 2: backend pagina `/students` y front `DataTable`) | Cambios aditivos de contrato (ADR/oasdiff) | Contrato `/students`: hoy devuelve todo; mantener compatibilidad |
| FL-10 | **Docente: comisiones y roster** | La comisión y la lista de alumnos abren al instante (roster con proyección mínima, o solo en memoria según tu decisión) | ~70k | FL-03; **gate**: tu decisión sobre datos de terceros | Datos personales de alumnos en el dispositivo del docente |
| FL-11 | **Compresión y 304 en endpoints calientes** | Menos bytes en red móvil: `server.compression` (o proxy) y ETag/`304` en `/me/notifications`, `/me/announcements`, `/me/schedule` | ~50k | Parte B (proxy) o una línea de propiedades | `no-store` vs revalidación: definir `Cache-Control` por ruta |
| FL-12 | **Un solo poll liviano** | Menos batería y escrituras al cache: `GET /me/summary` con contadores, pausa en segundo plano, detalle solo si cambió | ~40k | FL-11 | Nuevo endpoint (matriz de autorización y openapi) |
| FL-13 | **Asistencia docente sin conexión (cola de escrituras)** | Tomar asistencia en aula con mala señal: se guarda local y sincroniza después con `Idempotency-Key` | ~100k | FL-03; **gate**: hoy la spec 25-B decidió *no* tener cola de escrituras | Conflictos y duplicados; es la funcionalidad offline de más valor para el docente, pero la más riesgosa |
| FL-14 | **Alumno: resumen de estado de cuenta (solo lectura)** | Ver cuotas y vencimientos sin red con sello | ~60k | **Gate**: revertir la regla "facturación nunca"; yo lo dejaría último | Decisiones de pago con dato viejo |
| FL-15 | **Bloqueo con frase o passkey (C4)** | Quien comparte equipo puede proteger notas y datos con desbloqueo opcional | ~85k | FL-06; compatibilidad PRF en iOS no verificada | Fricción de uso |

Medición mínima que conviene incluir en FL-01/FL-08 (sin paquete propio): `web-vitals` hacia un log o endpoint, Lighthouse CI sobre `/login` y presupuesto de JS crítico, y el conteo de requests por mutación en los tests.

---

# PARTE A — PWA

## A.1 Estado actual (develop)

| Pieza | Estado | Evidencia |
|---|---|---|
| Manifest | Sí. `display: standalone`, `orientation: portrait`, íconos 192/512/maskable, `lang es-AR`, `theme_color/background_color #0f172a`. Sin `id`, `shortcuts`, `screenshots`, `categories` | `front/pwa.manifest.js`; `dist/manifest.webmanifest` generado [M] |
| Plugin | `vite-plugin-pwa` 1.3.0, `strategies: 'injectManifest'`, `registerType: 'prompt'`, `injectRegister: false`, `devOptions.enabled: false` | `front/vite.config.js:28-40` |
| Service worker | `src/sw.js`: `cleanupOutdatedCaches`, `precacheAndRoute(self.__WB_MANIFEST)`, `NavigationRoute` hacia `/index.html` con denylist `/api/`, `/__`, y rutas con extensión; `skipWaiting` solo por mensaje del usuario; `clients.claim()` al activar | `front/src/sw.js`, `front/src/pwa/swMessages.js` |
| Estrategia de caché | **Solo precache** del build (js, css, html, svg, png, woff2). **No hay ninguna ruta de runtime**: la API (otro origen hoy) pasa directo a la red | `sw.js` (sin `registerRoute` salvo la navegación) [V] |
| Precache real | 237 entradas, **3.305 KiB** (build propio) incluye los 222 chunks JS: un alumno descarga también las pantallas de administrativo/director al instalar el SW | `vite build` output [M] |
| Registro | Solo en PROD, en `window.load`. No hay `registration.update()` ni sondeo: depende del chequeo nativo del navegador (navegación y ~24 h) | `front/src/main.jsx:13`, `front/src/pwa/registerServiceWorker.js` [V] |
| Actualización de versión | Banner "Hay una versión nueva" con botón `Actualizar` → `postMessage SKIP_WAITING` → `controllerchange` → recarga | `front/src/pwa/SystemBar.jsx`, `registerServiceWorker.js` |
| Instalación | `InstallPrompt` + `installPromptStore` (captura `beforeinstallprompt`) | `front/src/pwa/` |
| Offline | Lectura primero. `QueryClient` con `networkMode: 'offlineFirst'`, `gcTime` 24 h; mutaciones `networkMode: 'always'` (fallan rápido). Estado "Sin conexión" en `SystemBar` y `OfflineState` | `front/src/api/queryClient.js:7-8` |
| Sesión offline | Si el refresh falla por red (no 401/403), la app entra en `offlineSessionMode`: toma el perfil mínimo (nombre, apellido, roles) cifrado del IndexedDB, bloquea cualquier llamada a la API salvo `/auth/*` y reintenta con backoff 2/5/15/30/60 s, evento `online` y `visibilitychange` | `front/src/context/AuthContext.jsx:66-100`, `client.js:174` |
| Push | **Apagado = inexistente.** Cero coincidencias de `pushManager`, `VAPID`, `push` en `front/src` y `back/src/main` (git grep). Spec 25-B lo deja para después (Q3) | [V] |
| Fuentes | Autoalojadas (`@fontsource-variable` Sora y Manrope, 4 woff2, ~89 KB). Ya no hay Google Fonts (el `index.html` viejo del worktree sí los tenía) | `front/src/theme/fonts.css`, `dist/assets/*.woff2` [M] |
| E2E / medición PWA | Playwright existe en `e2e/` pero "no hay job de E2E en el workflow" y no hay Lighthouse en CI. El presupuesto de bundle (`scripts/check-bundle-size.mjs`) solo corre con `npm run build:check`; el CI ejecuta `npm run build` (`.github/workflows/ci.yml:602`) | `e2e/README.md:20`, `front/package.json:9` [V] |

## A.2 Qué datos quedan en el navegador

| Almacén | Contenido | Cifrado | Persiste tras logout | Persiste en equipo compartido sin logout |
|---|---|---|---|---|
| Cache Storage (SW) | Solo estáticos del build. Nada de API ni de usuario | n/a | Sí, pero no es dato personal | Sí (inocuo) |
| `localStorage` | `refreshToken` (**en claro, 7 días**), `tema` | **No** | `refreshToken` se borra en `limpiarSesion` (`AuthContext.jsx:48`) | **Sí: quien abra el navegador queda logueado hasta 7 días** |
| IndexedDB (`idb-keyval`) | `offline-query-cache` (queries marcadas `offline`), `offline-session-profile` (nombre, apellido, roles), `offline-query-cache-owner` (id de usuario **en claro**), claves `offline-key:<userId>` y `offline-key:<userId>:profile` | AES-GCM 256, `CryptoKey` **no extraíble**, IV por escritura, AAD = usuario + versión (`offlineCrypto.js`, `offlineKeyVault.js`) | Se borra: primero las claves, después blobs y dueño (`clearOfflineCache`, `offlinePersistence.js:57-65`) | Sí, 24 h de `maxAge` (`OFFLINE_MAX_AGE_MS`, `offlinePersistence.js:9`) |
| Memoria de la pestaña | Access token (15 min) y toda la caché de TanStack Query (billing incluido) | n/a | `queryClient.clear()` en `purgeOfflineData` (bloque `finally`) | Hasta cerrar la pestaña |

Qué se persiste de verdad (whitelist cerrada por test, `front/src/api/offlinePersistence.guard.test.js`): notificaciones (N0), novedades (N0), horario (N1, endpoint sin notas ni plata), resumen de asistencia (N2, sin motivos de justificación). El guard prohíbe marcar offline cualquier cosa de `billing`, `evaluation`, `graduation` y persistir `/me/section-enrollments`. Es un diseño sólido: la lista de qué cacheamos es corta y está bloqueada por test.

### Lo que pasa al cerrar sesión (flujo `logout`, `AuthContext.jsx`)
1. Marca `loggedOut`, llama `limpiarSesion`: limpia access token, borra `refreshToken`, `usuario`, perfil offline, y dispara `purgeOfflineData` (**sin `await`**, `AuthContext.jsx:52`).
2. `clearOfflineCache` borra las claves primero: aunque la pestaña se cierre justo después, el blob queda ilegible.
3. Recién después llama `POST /auth/logout` con el refresh token; si falla (red) el `catch` lo ignora → **el token queda vivo en el servidor hasta 7 días** (ya fue borrado del dispositivo; solo importa si se lo copiaron antes).
4. `beginSession` (login) también hace `purgeOfflineData` antes de empezar, y `claimOfflineCache` borra todo si cambia el dueño: otro usuario en el mismo equipo no hereda caché.

### Brechas de privacidad/seguridad del almacenamiento
- **B1. Refresh token en claro en `localStorage`.** Cualquier XSS lo exfiltra y sirve desde otra máquina por hasta 7 días (hay rotación y detección de reuso, pero el atacante puede usarlo primero). Hallazgo H13 / E1 de la Épica 24.
- **B2. El cifrado del caché offline protege contra copia del disco o del perfil, NO contra XSS.** La `CryptoKey` es no extraíble pero está en el mismo IndexedDB y cualquier script del origen puede pedirle que descifre [I; coincide con la lógica del propio plan C1]. Es una mitigación válida para equipo compartido/robado, no un límite de confianza.
- **B3. `offline-query-cache-owner` guarda el id del usuario sin cifrar.** Bajo impacto (un id numérico), pero indica "quién usó este equipo".
- **B4. Equipo compartido sin logout:** el refresh token de 7 días mantiene la sesión; el blob offline se descifra con la clave que está al lado. Mitigación de producto pendiente: la fase C4 (bloqueo con passkey o frase) está documentada y no implementada.
- **B5. `Clear-Site-Data` no se usa** en logout. Podría ayudar a garantizar limpieza completa [G].
- **B6. CSP débil:** `script-src 'self' 'unsafe-inline'` (necesario hoy por el script inline anti-flash de tema en `index.html`) neutraliza buena parte de la protección anti-XSS. Es una `<meta>`: no soporta `frame-ancestors`, `report-to` ni `sandbox` [G], y solo existe en el HTML, no en un header. El backend sí manda `frame-ancestors 'none'` pero solo en respuestas de la API (`SecurityConfig.java:93`), que nadie navega.
- **B7. (medido) La CSP rompe el login con Google**, ver resumen. Para Google Identity Services hacen falta como mínimo `script-src`, `frame-src`, `connect-src` y `style-src` hacia `accounts.google.com/gsi/` [G; verificar con el navegador real al corregirlo]. Nota: `connect-src` solo permite `'self'`, la API y `api.mercadopago.com`.

## A.3 Scope y seguridad del Service Worker
- Scope `/` del mismo origen que la app; se sirve desde la raíz (`/sw.js`), sin `Service-Worker-Allowed` especial. Sin ruta de runtime, el SW no puede filtrar la API por error (**decisión 2 del spec 25-B cumplida**).
- `NAVIGATION_DENYLIST` ya incluye `/^\/api\//`: pensado para un esquema de mismo origen. Con la API en otro origen no hace nada (cross-origin no pasa por `NavigationRoute`).
- Falta definir **quién sirve `sw.js`**: debe ir con `Cache-Control: no-cache` (si un CDN o hosting lo cachea largo, la app queda trabada en una versión vieja) [G]. Como no hay hosting decidido (Q-H abierta), hoy no está garantizado.
- `VITE_APP_VERSION` = `GITHUB_SHA` o `Date.now()` (`vite.config.js:13`) y se usa como `buster` del caché persistido: cada deploy invalida el caché offline (conservador y correcto).
- Dependencias `workbox-expiration`, `workbox-strategies`, `workbox-cacheable-response` están instaladas pero el SW no las usa [V].

## A.4 Rendimiento (build de develop, medido)

| Medida | Valor |
|---|---|
| Chunks JS | 222 archivos; el budget `check-bundle-size.mjs` pasa (entry 450 KB, chunk 600 KB) |
| Entrada (`index-*.js`) | 183,7 KB (55,8 KB gzip) |
| Ruta crítica del login (entry + 6 modulepreload) | gzip: 55,8 + 74,3 (react) + 27,2 (query) + 41,6 (motion) + 10,1 + 9,7 (iconos) + 44,5 (radix) = **~263 KB JS** + 21,7 KB CSS |
| Chunk mayor | `recharts` 383 KB (111 KB gzip), cargado bajo demanda (no está en el modulepreload) |
| Lazy loading | Sí: `lazyPage` (`front/src/routes/lazyPage.jsx`) con `Suspense` y `preload` |
| Imágenes | No hay imágenes de contenido; solo íconos del manifest |
| Fuentes | woff2 autoalojadas, `font-display: swap`; en el login se bajan 2 (Sora latin 34 KB + Manrope latin 25 KB) |
| Lighthouse `/login`, móvil con throttling simulado (carga alta de la máquina, indicativo) | Performance 45 (FCP 2,3 s, LCP 4,0 s; TBT 9,4 s y Speed Index 30 s **no confiables** por load 27-37), Accesibilidad 100, Best Practices 93, SEO 82 (falta `meta description`), CLS 0, peso total de red 341 KiB, JS no usado ~156 KiB |

Lectura: el payload inicial es razonable para una SPA de este tamaño; la nota de Performance no es concluyente por el entorno (repetir en una máquina quieta). Candidatos claros: `motion` (41,6 KB gzip) está en la ruta crítica del login; `radix` (44,5 KB gzip) entero en la entrada; precache de 3,3 MiB en la primera visita (con 3G pesa).

## A.5 Brechas contra una PWA sólida y backlog priorizado

| # | Prioridad | Item | Por qué (evidencia) | Esfuerzo |
|---|---|---|---|---|
| 1 | P0 | Corregir la CSP para Google Sign-In (o decidir sacar el botón) y pasarla a **header** del host estático; sacar `unsafe-inline` con hash o nonce para el script de tema | B6, B7 (medido) | S |
| 2 | P0 | Definir hosting y cabeceras del front: `sw.js`, `index.html`, `manifest.webmanifest` en `no-cache`; `/assets/*` `immutable, max-age=1y` | A.3; Q-H abierta | S (va con Parte B) |
| 3 | P1 | Refresh token a cookie `HttpOnly; Secure; SameSite=Strict; Path` acotado, access token sigue en memoria | B1; decisión S4 del 5-nov vs. decisión 6 de Épica 24 (se contradicen, ver B.4) | M-L |
| 4 | P1 | Chequeo activo de versión: `registration.update()` al volver a foco/online y cada N horas; hoy una PWA instalada que se abre sin navegar tarda en enterarse | `registerServiceWorker.js` sin `update()` [V] | S |
| 5 | P1 | Reducir el precache: shell + chunks del rol, el resto con runtime cache (las libs de Workbox ya están instaladas) | 3,3 MiB, 237 entradas [M] | M |
| 6 | P1 | `orientation: "portrait"` bloquea apaisado en tablets (preceptores) y se aplica a la app instalada; sacarlo o dejarlo `any` | `pwa.manifest.js` [G sobre el efecto] | XS |
| 7 | P2 | `await` del purge en logout o `Clear-Site-Data`; reintento persistente de `POST /auth/logout` si falló por red | A.2 paso 3 | S |
| 8 | P2 | Bloqueo por passkey/frase (fase C4) para equipos compartidos; cifrar `owner` | B2-B4 | L |
| 9 | P2 | Correr `build:check` en CI en vez de `build`; Lighthouse CI sobre `/login`; E2E offline/actualización (PKG-08) | A.1 última fila | S-M |
| 10 | P2 | Sacar `motion` de la ruta crítica del login; dividir `radix` | A.4 | S-M |
| 11 | P3 | Manifest: `id`, `shortcuts`, `screenshots`; `theme-color` por esquema; `meta description` | Lighthouse SEO 82 | XS |
| 12 | P3 | Push (VAPID, texto genérico, opt-in; iOS solo instalada) | Spec 25-B PKG-05..07, decisión Q3 | L |

---

# PARTE B — Proxy / BFF entre front y back

## B.1 Cómo se despliega hoy (evidencia)

| Aspecto | Hallazgo | Fuente |
|---|---|---|
| Artefactos de despliegue | Ninguno: sin Dockerfile, nginx ni Caddy en develop. `docker-compose.yml` solo tiene Postgres 16 | `git ls-tree origin/develop`; spec 19 paso 8 lo confirma |
| Plan existente | El borrador de la Épica 19 propone `backend/Dockerfile`, `frontend/Dockerfile` (build → `nginx:1.27-alpine` con SPA fallback y **proxy `/api` al backend**), `deploy/docker-compose.instance.yml` por `.env`. Sin aprobar; Q-H "dónde se hospeda" abierta | `Roadmap frontend/Specs de implementación (5-nov)/19 Multi-instituto y consola.md` (pasos 1-3) |
| Modelo de venta | Infra separada por instituto, un solo código, módulos add-on | `docs/adr/0005-...md` |
| URL de la API | Absoluta y **horneada en el build**: `VITE_API_BASE_URL ?? 'http://localhost:8080'` | `front/src/api/client.js:8`; `front/.env.example`; y se inyecta en la CSP vía el plugin `csp-api-origin` (`vite.config.js:16-22`) |
| API sin prefijo | Los endpoints son `/auth/...`, `/me/...`, `/students`, sin `/api` ni context-path | `SecurityConfig.java:97-108` |
| CORS | Lista exacta de orígenes `CORS_ALLOWED_ORIGINS` (default `http://localhost:5173`), métodos, headers `Authorization, Content-Type, Idempotency-Key, If-Match`, `allowCredentials(true)`, **sin `maxAge`** | `SecurityConfig.java:70-80`, `application.properties` |
| CSRF | Deshabilitado a propósito (token por header, sin cookies de sesión) | `SecurityConfig.java:86`; H19 de Épica 24 |
| Dónde vive el token | Access en memoria (`let accessToken`), refresh en `localStorage` | `client.js`, `AuthContext.jsx` |
| Cabeceras de la API | HSTS 1 año + subdominios, nosniff, X-Frame DENY, Referrer no-referrer, CSP `default-src 'none'; frame-ancestors 'none'`, Permissions-Policy; `no-store` solo en `/auth/**`, `/me`, `/me/**`, `/public/certificates/*` | `SecurityConfig.java:89-94`, `NoStoreResponseFilter.java` |
| Rate limit | En memoria por instancia (Bucket4j/limitador propio): login 10/min por IP, refresh 30, reset 10, prospectos 10, lectura autenticada 600/min por usuario, escritura 120/min; lockout 5 intentos / 15 min | `application.properties`, `docs/context/overload-protection.md` |
| IP real tras proxy | `FORWARD_HEADERS_STRATEGY=none` por defecto. **Con proxy hay que poner `native` y `TRUSTED_PROXIES_REGEX` exacto**, si no todos los visitantes comparten la IP del proxy y un atacante agota el bucket (DoS) | `overload-protection.md`; `docs/release/migration-smoke.md` §8 |
| Dev local | Vite sin `server.proxy`; el front en :5173 le pega cross-origin a :8080 | `vite.config.js` completo [V] |
| Observabilidad | Actuator `health,info,metrics,prometheus`; prometheus con credencial dedicada | `application.properties` |

**Hallazgo de performance en la situación actual [I, pendiente de confirmar con DevTools]:** las llamadas llevan `Authorization` y `Content-Type: application/json`, así que el navegador hace preflight `OPTIONS`. `CorsConfiguration.maxAge` queda `null` (se inspeccionó la clase de spring-web 7.0.10 del repo Maven local; el Boot del proyecto es 3.5.16 con spring-web 6.2.x, misma lógica) y no hay otro `setMaxAge` en el backend, entonces la respuesta no trae `Access-Control-Max-Age` y los navegadores usan 5 s por defecto [G]. Resultado: tras cada pausa de más de 5 s, **un viaje de ida y vuelta extra por cada request**. Con el polling de notificaciones cada 15 s, cada polling paga preflight.

## B.2 Modelo de amenazas de esta app

| Amenaza | Estado hoy |
|---|---|
| T1 XSS → robo del refresh token | Abierto (localStorage, CSP débil por `unsafe-inline`). No se encontró `dangerouslySetInnerHTML`/`innerHTML` en `front/src` (hallazgo de Épica 24) |
| T2 XSS usando la sesión (sin robar el token) | Abierto en cualquier diseño: un script en el origen hace requests con la sesión. Solo CSP estricta + sanitización lo frena |
| T3 CSRF | No aplica hoy (bearer por header, CSRF off). Aparece al introducir cookies |
| T4 CORS mal configurado | Mitigado: lista exacta, sin `*`. `allowCredentials(true)` es innecesario hoy (no hay cookies) |
| T5 Enumeración de usuarios/instituciones | Parcial: timing de login cubierto por SEC-2; `GET /institutions` y `/public/modules` son públicos; rate limit por IP |
| T6 Fuerza bruta / credential stuffing | Rate limit 10/min por IP + lockout por cuenta |
| T7 DDoS volumétrico / L7 | Sin protección de red; el rate limit está dentro de la JVM (después de Tomcat) y es por instancia |
| T8 Scraping | Público: `/institutions`, `/public/modules`, `/public/certificates/{code}` (con límite y costo extra por miss) |
| T9 Cabeceras/CSP del front | Sin host definido que las ponga como header |
| T10 Fuga por caché intermedio | `no-store` solo en rutas sensibles; no verificado qué cacheabilidad tienen el resto de las respuestas |

## B.3 Alternativas

### Opción 1 — Reverse proxy de mismo origen (nginx / Caddy / Traefik) sirviendo estáticos + `/api`
- **Qué resuelve realmente:**
  - Sin CORS ni preflight: elimina T4 y el viaje extra (B.1). Una sola conexión TLS/HTTP2 en lugar de dos orígenes.
  - Habilita cookie `HttpOnly; SameSite=Strict` para el refresh (requisito explícito de la decisión 6 de Épica 24: "front y API bajo el mismo sitio") → cierra T1.
  - Un lugar para las cabeceras del front (CSP como header con `frame-ancestors`, HSTS, cache de assets, no-cache de `sw.js`): cierra T9 y la brecha A.3.
  - `limit_req`/`limit_conn` antes de la JVM: parte de T6/T7 barato (no cubre volumétrico).
  - Un único build para todos los institutos (`VITE_API_BASE_URL=/api`): resuelve la fricción de la API horneada con "un solo código". Quita el plugin `csp-api-origin` y `connect-src` queda `'self'`.
- **Qué no resuelve:** T2 (XSS usando la sesión), T5 (enumeración es lógica de aplicación), DDoS volumétrico.
- **Costo en latencia/performance:** un salto local (mismo host/red de Docker): sub-milisegundo típico [G, no medido aquí]; se compensa por el preflight que desaparece [I] y por compresión (brotli/gzip) y HTTP/2-3 en un solo origen. Cuidados: `client_max_body_size` ≥ 10 MB (multipart de postulaciones: 6 MB general, 10 MB con documentos), `proxy_read_timeout` alto (hay endpoints de 3-12 s en la medición A0, y `socketTimeout` de BD de 300 s), no bufferizar descargas de PDF/XLS, pasar `Content-Disposition`, `X-Total-Count`, `Retry-After`.
- **Complejidad operativa (modelo por instituto):** un contenedor más por instituto, ya previsto en el borrador de la Épica 19. Caddy da TLS automático (ACME) por dominio de cada instituto con una línea de configuración [G]; con nginx hay que agregar certbot o un TLS externo. Traefik solo se justifica si varios institutos comparten un host Docker (el modelo es infra separada, así que no).
- **Impacto en PWA/offline:** compatible; el SW no intercepta `/api` (no hay ruta de runtime; la denylist de navegación ya lo contempla). El SW debe seguir sin cachear `/api/*` (hoy es mejor: antes era cross-origin y ahora comparte scope, por eso el test del SW tiene que prohibir explícitamente rutas de runtime sobre `/api`). El resto del almacenamiento no cambia.
- **Impacto en desarrollo local:** opcional; agregar `server.proxy` en Vite para parecerse a producción. Obliga a **dos cambios chicos en el front**: `new URL(API_BASE_URL).host` (`client.js:121` en develop) y `new URL(apiBaseUrl).origin` (`front/csp.js`) lanzan excepción con una URL relativa `/api` [I: `new URL('/api')` sin base es inválido]. Además hay que **reescribir el prefijo** (`/api/x` → `/x`) porque el backend no usa `/api`.
- **Riesgos:** (a) `FORWARD_HEADERS_STRATEGY`/`TRUSTED_PROXIES_REGEX` mal puestos: todos los límites por IP colapsan a un bucket = auto-DoS (documentado); (b) el backend no debe quedar publicado directo; (c) logs de acceso del proxy deben enmascarar `/public/certificates/` y `/verificar/` (código = credencial, documentado); (d) un proxy mal configurado sirve `sw.js` cacheado; (e) punto único de falla por instituto (aceptable, ya hay una app y una base por instituto).

### Opción 2 — BFF liviano (Node) con token en cookie `httpOnly`, rate limit y CSP
- **Qué resuelve:** T1 por completo (ni el access ni el refresh llegan al JS) y centraliza CSP/rate limit en un servicio propio.
- **Qué NO resuelve:** T2 (el XSS sigue usando la sesión, ahora vía cookie); agrega T3 completo: **toda** escritura pasa a ser cookie-autenticada, así que hace falta CSRF en cada endpoint mutante, no solo en `/auth` (CSRF hoy está apagado: `SecurityConfig.java:86`). No mejora T5/T7/T8 respecto de un proxy.
- **Costo en latencia:** salto extra con parseo y re-serialización JSON por request + sesión server-side (estado: store en memoria con afinidad o Redis). Se paga en todos los endpoints, incluidas las respuestas grandes (`/students` 137 KB, `debtors` 128 KB en la medición A0).
- **Complejidad operativa:** un servicio nuevo (otra base de código, otro runtime Node, dependencias, parches, observabilidad) **por instituto**; dos lugares con rate limit; el backend se vuelve segunda clase. Rompe el contrato "un solo código" salvo que el BFF también se versione en lockstep.
- **Impacto en PWA/offline:** alto. Hoy el cliente maneja tokens, 401→refresh, `offlineSessionMode`, perfil cifrado, reintentos y circuit breaker (`client.js`, `AuthContext.jsx`, `retryPolicy.js`). Con BFF el cliente no ve tokens: hay que rediseñar "¿hay sesión?" offline, el arranque offline y la lógica de refresh. Cuesta más retestear lo ya hecho (Épicas 24/25).
- **Impacto local:** hay que levantar un tercer proceso.
- **Riesgos:** nuevo punto de ataque público; si se cae, cae todo; sesión sticky o store compartido. Un BFF se justifica cuando hay múltiples backends a componer, secretos de terceros que ocultar al navegador (el token de Mercado Pago ya vive en el backend) o SSR; **ninguno aplica**.

### Opción 3 — API gateway / WAF gestionado (Cloudflare u otro)
- **Qué resuelve:** T7 (mitigación DDoS volumétrica/L7 y ocultar la IP de origen), parte de T6/T8 (reglas de rate limit, desafío anti-bot en `/auth/*`, Turnstile en login/registro/olvido), CDN para estáticos y TLS/HTTP3 gestionados. Reglas WAF gestionadas contra patrones genéricos. [G: las capacidades y límites exactos del plan gratuito cambian; confirmar antes de decidir.]
- **Qué NO resuelve:** T1, T2, T3, T5 (lógica de app). No da por sí solo mismo origen; se combina con la Opción 1 (el gateway apunta al proxy, un hostname, `/api` hacia el origen).
- **Costo en latencia:** estáticos más rápidos (borde cercano); la API suma un salto con terminación TLS en el proveedor, y no cachea contenido dinámico. Neto: mejora para estáticos, neutro o levemente negativo para la API.
- **Complejidad operativa:** por instituto con **dominio propio** hay que incorporar cada dominio (delegar DNS o usar un subdominio propio); alta de proveedor, reglas y certificados por cada venta. IP real: pasar a `CF-Connecting-IP` (o equivalente) y `TRUSTED_PROXIES_REGEX` con los rangos del proveedor, que cambian [G].
- **Privacidad:** el tráfico (incluido JWT y datos personales de alumnos y menores) pasa descifrado por un tercero: evaluar con el contrato y la normativa de datos personales antes de generalizarlo [no es asesoramiento legal].
- **Impacto PWA/offline:** ninguno si no cachea `/api` (verificar `Cache-Control` de la API; CDN cachea por extensión por defecto, riesgo bajo). Auto Minify/Rocket Loader pueden romper el SW o la CSP: desactivar [G].
- **Impacto local:** ninguno.
- **Riesgos:** dependencia de terceros y de su disponibilidad; falsa sensación de seguridad (el WAF no ve lógica de autorización, que es el riesgo principal de esta app según la matriz de autorización de Épica 24); costo por instituto.

### Opción 4 — No agregar nada: endurecer Spring + cabeceras
- **Qué resuelve:** lo que ya está dentro del control del código: `maxAge` de CORS (quita la mayor parte del costo de preflight), `allowCredentials(false)` mientras no haya cookies, `Cache-Control: no-store` para toda la API, endurecer SEC-4/SEC-5, rate limit por IP/usuario ya existe. Se puede implementar la cookie `HttpOnly` también desde Spring **si** front y API comparten sitio (si no, `SameSite=None` con CSRF, peor).
- **Qué NO resuelve:** alguien tiene que servir los estáticos y poner la CSP como header (queda sin dueño); TLS automático; volumétrico; el front sigue con dos orígenes (dos handshakes, CORS) y el build sigue atado a una URL.
- **Costo de latencia:** cero extra; mejora parcial con `maxAge` (sigue habiendo un preflight por cada ventana de caché y por cada ruta/método distinto [G]).
- **Operativa:** nula, pero el hosting de estáticos igual hay que elegirlo (Q-H) y entonces ya existe un "proxy" implícito (Netlify/Vercel/S3+CDN) con sus propias reglas de cabeceras.
- **PWA/offline y local:** sin cambios.
- **Riesgo:** deuda: el refresh en cookie queda bloqueado por el cross-site, y la configuración de `sw.js`/CSP depende del proveedor de hosting estático que se elija.

## B.4 Comparativa

Escala: ++ resuelve bien, + parcial, 0 nada, − empeora.

| Criterio | 1 Proxy mismo origen | 2 BFF Node | 3 WAF/Gateway | 4 Solo endurecer |
|---|---|---|---|---|
| Performance (latencia API) | ++ (sin preflight, 1 conexión) | − (salto + serialización) | 0 / − (salto extra; + para estáticos) | + (con `maxAge`) |
| T1 robo de refresh por XSS | ++ (habilita cookie HttpOnly) | ++ | 0 | + (solo si hay mismo sitio) |
| T2 XSS usando la sesión | 0 | 0 | 0 | 0 (solo CSP estricta) |
| T3 CSRF | neutral (hay que agregarlo al pasar a cookie, solo en `/auth/*`) | − (en todos los endpoints) | 0 | neutral |
| T4 CORS | ++ (desaparece) | ++ | 0 | + |
| T5 enumeración | 0 | 0 | + (Turnstile) | 0 (arreglo en app) |
| T6 fuerza bruta | + | + | ++ | + |
| T7 DDoS | + (`limit_req`) | 0 | ++ | 0 |
| T8 scraping | + | + | ++ | + (rate limit ya existe) |
| T9 cabeceras del front | ++ | + | + | 0 (depende del host) |
| Un build para todos los institutos | ++ | + | 0 | 0 |
| Complejidad por instituto | Baja (1 contenedor) | Alta (1 servicio de código propio) | Media (alta de dominio y reglas) | Ninguna (pero falta hosting) |
| Impacto en PWA/offline | Bajo | Alto (rediseñar sesión) | Bajo | Ninguno |
| Impacto en desarrollo local | Bajo | Medio | Ninguno | Ninguno |

Nota de consistencia entre decisiones: `01 Decisiones (5-nov)` dice **S4 = refresh en cookie HttpOnly**, pero `Épica 24` (decisión 6) dice "localStorage por ahora, se revisa en el pentest" y el código sigue en `localStorage`. Hay que dejar una sola decisión vigente.

## B.5 Impacto de pasar el refresh a cookie (para dimensionar la Etapa 2)
No necesita BFF: el access token sigue en memoria y viaja por `Authorization` (los endpoints no necesitan CSRF). Solo cambia el refresh:
- Backend: `Set-Cookie` en `/auth/login|register|google|google/register|refresh` con `HttpOnly; Secure; SameSite=Strict; Path` acotado al prefijo de auth; `/auth/refresh` y `/auth/logout` leen la cookie; CSRF solo para esas dos rutas (header custom exigido + SameSite). Mantiene la rotación/detección de reuso existentes.
- Front: hoy `localStorage.getItem('refreshToken')` hace de "¿hay sesión?" en `AuthContext.jsx:104`, `offlinePersistence.js:46`, `client.js:150`; sin acceso a la cookie hace falta un marcador no secreto (p. ej. `hasSession`) para el arranque offline y para decidir si intentar `/auth/refresh`.
- Migración: sesiones existentes con refresh en `localStorage` → aceptar ambos un release y luego limpiar.
- Tests a rehacer: `AuthContext.test.jsx`, `client.*.test`, `offlinePersistence.*.test`.

## B.6 Recomendación

**Opción 1 + endurecer Spring (Opción 4) ahora; cookie HttpOnly del refresh después; Cloudflare/WAF solo si lo justifica un incidente o la escala; BFF descartado.**

Por qué, en el orden de tus prioridades (funcionamiento óptimo y performance, luego seguridad):
1. **Performance:** es la única opción que mejora la latencia de API (sin preflight, una sola conexión, compresión y cache correctos de estáticos) sin agregar un salto pesado.
2. **Funcionamiento:** hoy no hay quién sirva el front ni ponga `sw.js` en `no-cache`; el proxy resuelve eso y la API horneada en el build (un artefacto para todos los institutos).
3. **Seguridad:** habilita la única mejora estructural pendiente (refresh en cookie) y deja las cabeceras en un lugar. No finge cubrir lo que no cubre (T2, enumeración): eso sigue siendo CSP estricta y lógica de la app.
4. **Operativa por instituto:** un contenedor liviano por instituto, ya previsto en el borrador de Épica 19; Caddy simplifica el TLS por dominio (la elección nginx vs. Caddy es de gusto/operación, no cambia el diseño).
5. El BFF cuesta más en latencia, código y reingeniería de la PWA offline que lo que aporta, y no cubre T2.

### Plan por etapas

| Etapa | Contenido | Depende de | Verificación |
|---|---|---|---|
| **0 — Rápido, sin infraestructura** (días) | CSP: permitir Google Identity (script/frame/connect/style) o decidir el botón; `CorsConfiguration.setMaxAge(3600)` (Chrome limita el máximo); `allowCredentials(false)` mientras no haya cookies; `Cache-Control: no-store` en toda la API (con test); `registration.update()` al foco/online; sacar `orientation: portrait`; `meta description`; `build:check` en el job de CI | nada | Login con Google en un build de producción; DevTools → Network: un solo `OPTIONS` por hora; Lighthouse |
| **1 — Proxy mismo origen** | Contenedor Caddy (o nginx) por instituto: estáticos + `/api` → backend con reescritura de prefijo; CSP, HSTS, nosniff, Referrer-Policy como **headers**; `sw.js`/`index.html`/manifest `no-cache`, `/assets` `immutable`; gzip/brotli; `limit_req` en `/api/auth/*`; `client_max_body_size 12m`; timeouts altos; backend sin puerto público; `FORWARD_HEADERS_STRATEGY=native` + `TRUSTED_PROXIES_REGEX` exacto; enmascarar logs de `/public/certificates/` y `/verificar/`. Front: `VITE_API_BASE_URL=/api` (arreglar `client.js:121` y `csp.js` para rutas relativas; quitar `csp-api-origin`), `server.proxy` en Vite para dev. Un solo artefacto/imagen para todos los institutos | Q-H (hosting); alinear con spec 19 paso 2 | Smoke de login/refresh/subida de 10 MB/descarga PDF; test que el rate limit ve IPs distintas (no un solo bucket); test del SW: ninguna ruta sobre `/api` |
| **2 — Refresh token en cookie HttpOnly** | Ver B.5; decidir S4 vs. decisión 6 y registrarlo | Etapa 1 (mismo sitio) | Pentest interno (24.6a): el XSS de prueba ya no puede leer el refresh; suites de auth y offline en verde |
| **3 — CSP estricta** | Reemplazar `'unsafe-inline'` de `script-src` por hash del script de tema; `report-to`; revisar `style-src` | Etapa 1 (header) | Consola sin violaciones; Lighthouse "csp-xss" |
| **4 — PWA** | Ítems 5, 7, 8, 9, 10 del backlog A.5; push al final | Etapas 0-1 | Lighthouse CI, E2E offline/actualización |
| **5 — Opcional: WAF/gateway delante** | Solo si hay abuso real (credential stuffing, scraping), un ataque volumétrico, o muchos institutos que justifiquen una capa común. Empezar por Turnstile en `/auth/login`, `/auth/register`, `/auth/forgot-password` | Etapa 1; revisión de privacidad | Rate limit del WAF + el de Spring en conjunto; IP real correcta |
| **No hacer** | BFF Node. Revisar solo si aparece un segundo backend, secretos de terceros que el navegador no deba ver o SSR | — | — |

### Qué falta medir para cerrar la decisión (no se hizo en este análisis)
- Contar los `OPTIONS` reales en un navegador contra el backend (la afirmación del preflight es inferencia).
- Lighthouse repetido en una máquina sin carga, y sobre una pantalla autenticada (en este análisis solo se midió `/login`, sin backend).
- Latencia del salto del proxy en el hosting elegido (depende de Q-H).
- Confirmar con la documentación vigente los límites del plan de Cloudflare y los requisitos exactos de CSP de Google Identity antes de implementarlos.
