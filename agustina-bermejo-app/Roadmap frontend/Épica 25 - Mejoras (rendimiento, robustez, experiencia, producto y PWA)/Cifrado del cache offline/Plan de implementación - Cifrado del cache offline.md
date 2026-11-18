---
proyecto: agustina-bermejo-app
tipo: plan de implementación (spec Camino B)
epica: 25 (PWA), insumo para 24.6
estado: borrador 7-nov-2026, sin aprobar; solo lectura de código, nada ejecutado (ni Maven ni Vitest)
base: origin/develop @ 6ed46e7e (#653). El PR #656 (sesión que no se cierra por error de red + perfil mínimo) NO estaba en develop al leer: lo que se dice de él es por el pedido, no verificado en código.
---

# Plan - Cifrado del cache offline y ampliación de lo que se ve sin conexión

Decisión del usuario (7-nov): ampliar lo que la PWA muestra sin red yendo por el camino del cifrado, no con la lista blanca mínima. Este plan baja esa decisión con honestidad sobre qué protege y qué no. Cada fase es autocontenida: [[Fase C1 - Núcleo criptográfico del cache]], [[Fase C2 - Endpoint de horario (PW-5b)]], [[Fase C3 - Niveles de datos, sello y acciones offline]], [[Fase C4 - Bloqueo con passkey o frase (fase 2)]].

## 0. Contexto verificado (origin/develop)

| Hecho | Evidencia |
|---|---|
| Persistencia con `idb-keyval` + `createAsyncStoragePersister`; un solo valor serializado bajo `offline-query-cache`, dueño bajo `offline-query-cache-owner`; TTL 24 h | `frontend/src/api/offlinePersistence.js:4-26` |
| Solo se persisten queries `success` con `meta.offline === true` | `offlinePersistence.js:39-41` |
| `restoreClient` borra todo si no hay `refreshToken` en `localStorage` | `offlinePersistence.js:30-36` |
| `claimOfflineCache`: si el dueño guardado difiere, purga | `offlinePersistence.js:52-58` |
| `buster` = `VITE_APP_VERSION` o `'dev'`, `maxAge` 24 h | `frontend/src/App.jsx:17-22` |
| Purga en logout/expiración (`limpiarSesion`) y antes de cada login (`beginSession`) | `frontend/src/context/AuthContext.jsx:37-56` |
| El refresh token vive en `localStorage` (decisión 6 de la Épica 24: se revisa con el pentest) | `AuthContext.jsx:20,27,63`; Épica 24, fila 6 |
| Lista blanca vigente y guard test: solo `announcements/hooks/useNovedades.js` y `notifications/hooks/useNotifications.js`; billing/evaluation/graduation nunca | `frontend/src/api/offlinePersistence.guard.test.js:17-30` |
| `networkMode: 'offlineFirst'` en queries, mutaciones `'always'` (fallan rápido sin red) | `frontend/src/api/queryClient.js:5-8` |
| El SW no cachea la API (solo precache y `NavigationRoute`) | `frontend/src/sw.js` |
| Respuestas `/auth/*` y `/me*` salen con `Cache-Control: no-store` (cubre el cache HTTP, NO el IndexedDB propio) | `backend/.../config/NoStoreResponseFilter.java:25-41` |
| `/me/section-enrollments` devuelve `StudentCourseSectionEnrollmentResponse` con `finalScore`, `finalGradeType`, `schedule` e instructores | `backend/.../academicrecord/dto/StudentCourseSectionEnrollmentResponse.java:10-14` |
| `schedule` es un `String` libre en `CourseSubjectSection` (no hay franja estructurada en develop; `SlotDelivery` de 28-C P1 aún no existe) | `backend/.../academicstructure/entity/CourseSubjectSection.java:47-48`; DoR 6-nov |
| Matriz de autorización: una fila por endpoint; `/me/section-enrollments` = `DENY,ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,DENY` | `backend/src/test/resources/security/authorization-matrix.csv` (`GET,/me/section-enrollments`) |

No verificado: el contenido de `StudentAttendanceResponse`/`StudentGradeItemResponse`/`ProgramProgressResponse` (no los abrí), el registro completo D-xxx, si hay CSP hoy, si los tests de `offlinePersistence` usan `fake-indexeddb`, y si `dataUpdatedAt` sobrevive a la hidratación (hay que confirmarlo con un test en C1/C3).

## 1. Modelo de amenazas (honesto)

Dato central: **el refresh token está en `localStorage`**. Cualquiera que ejecute código en el origen, o use el mismo perfil del navegador, ya tiene sesión para pegarle a la API en línea. El cifrado del cache no puede dar más protección que el almacén del refresh token salvo que la clave NO esté en reposo junto a los datos (fase 2).

| Amenaza | Qué pasa hoy (texto plano en IDB) | Con clave no extraíble (fase 1) | Con clave derivada de passkey/frase (fase 2) |
|---|---|---|---|
| Dispositivo compartido SIN logout, misma sesión del SO | El siguiente usuario abre la app: entra con el refresh token y ve todo | **Igual**: abre la app y se desbloquea sola. El cifrado no ayuda. La mitigación real es sesión (logout, vencimiento del refresh, "cerrar sesión en este dispositivo") | Ayuda: sin la frase/passkey no descifra el cache. Pero el refresh token sigue en `localStorage`: hay que envolverlo también o el atacante igual usa la API en línea |
| Dispositivo robado, bloqueado y con disco cifrado por el SO | El SO protege; el cache no importa | Igual | Igual |
| Dispositivo robado, desbloqueado o sin cifrado de disco | Lee IDB y `localStorage` | Lee todo: la clave y el blob están en el mismo perfil. El ciphertext solo frena a quien copia únicamente el archivo de datos del cache o lo ve en un volcado parcial | Protege el cache (no la sesión salvo envolver el token) |
| Copia del perfil del navegador (backup, forense, malware que roba la carpeta) | Legible | **No protege**: la clave no extraíble no es exportable por JS, pero sus bytes viven en el almacenamiento del perfil (no hardware-bound en general; es conocimiento general, no lo medí) | Protege si el atacante no tiene la frase; un PIN numérico corto se rompe por fuerza bruta offline |
| Malware con acceso al SO del usuario | Todo | Todo | Parcial (keylogger lo vence) |
| Extensión del navegador con content script en el sitio | Lee IDB | Lee IDB y puede usar la `CryptoKey` (mismo origen) para descifrar | Igual mientras el cache esté desbloqueado |
| **XSS en la app** | Lee todo, y el refresh token | **El cifrado en cliente NO protege**: el script usa la `CryptoKey` con `subtle.decrypt` aunque sea no extraíble. Defensa real: CSP, sanitización, pentest (24.6) | Igual mientras esté desbloqueado |
| Dato desactualizado visto como actual | Riesgo | Igual | Igual: se resuelve con sellos y TTL, no con cifrado |

Lo que SÍ da la fase 1: (a) el volcado parcial o la inspección casual de IDB/DevTools no muestra texto legible; (b) **borrar la clave es un borrado criptográfico instantáneo** (si falla el borrado del blob, queda ilegible); (c) el blob queda atado a dueño y versión (AAD), así que un cambio de dueño o de versión no descifra; (d) postura defendible ante el pentest: defensa en profundidad, sin vender protección que no hay. Lo que NO da: protección contra mismo perfil, XSS, extensiones o malware.

## 2. Esquema criptográfico

| Opción | Protege | Costo UX | Arranque en frío sin red | Veredicto |
|---|---|---|---|---|
| A. AES-GCM 256, clave `extractable:false` por usuario, `CryptoKey` en IDB | (a)(b)(c) de arriba | Cero | Funciona: la clave está en IDB local | **Fase 1 (recomendada)** |
| B. Clave derivada de PIN numérico (PBKDF2) | Cache ante copia de perfil, pero PIN de 4-6 dígitos cae en minutos offline aun con 600k iteraciones | Pide PIN en cada arranque; olvidos = soporte | Funciona tras PIN | No recomendado: falsa seguridad |
| C. Clave derivada de frase (>= 10 caracteres) o passkey con extensión PRF de WebAuthn | Cache ante copia de perfil y mismo perfil sin desbloquear | Fricción de desbloqueo; PRF depende de navegador/SO (no verificado su soporte en iOS PWA) | Funciona tras desbloquear (la passkey funciona offline) | **Fase 2, opt-in** |

Fase 1, detalle: al abrir sesión (login o restauración con perfil conocido) se genera `crypto.subtle.generateKey({name:'AES-GCM',length:256}, false, ['encrypt','decrypt'])`; se guarda con `idb-keyval` bajo `offline-key:<userId>` (IDB soporta `CryptoKey` por clonado estructurado). Cada escritura del persister cifra el string completo con IV aleatorio de 12 bytes nuevo (nunca reutilizar IV con la misma clave). Sobre: `{v:1, kid, iv, ct}` en base64. **AAD** = `v1|<userId>|<buster>`. "Por registro" = por escritura del blob (el persister serializa todo el cliente en un string; cifrar por query exigiría reescribir el persister, sin ganancia de seguridad). Clave nueva en cada login (ya se purga el cache en `beginSession`), así la rotación sale gratis; en restauración de sesión se reutiliza la clave hasta que el blob venza a las 24 h, momento en que se descarta todo y se genera otra.

**Falla cerrada**: si no hay `crypto.subtle` (contexto no seguro) o IDB, no se persiste nada (jamás texto plano, jamás `localStorage` de respaldo).

## 3. Niveles de datos

| Nivel | Datos | Regla | Estado |
|---|---|---|---|
| N0 | Notificaciones, novedades/avisos (`/me/announcements`) | Ya persistidos; pasan a cifrarse en C1 | Vigente |
| N1 | Horarios y próxima clase | Solo por el endpoint mínimo de C2 (sin notas ni dinero). Prohibido persistir `/me/section-enrollments` crudo | C2+C3 |
| N2 | Asistencia propia (porcentaje y riesgo; historial) | Consulta propia (`OWNER`). Para el historial, el hook transforma en `queryFn` y deja fuera texto libre (motivos de justificación pueden ser sensibles); no leí el DTO, validar en C3 | C3 |
| N3 | Notas del alumno ya publicadas | Solo tras: C1 en producción + pentest 24.6a sin hallazgos abiertos de XSS/sesión + aprobación explícita (revierte parcialmente Q1 del mockup). 28A-5 "solo publicadas" figura mergeado por el pedido: no lo verifiqué | C4-notas, condicionado |
| N4 | Plan de estudios / progreso (`/me/program-enrollments/{id}/progress`) | Idem N3 si trae notas; si no, igual que N2 | Condicionado |
| NUNCA | Facturación, saldo, medios de pago, comprobantes, notas de crédito, documentos personales, certificados, perfil completo | Ver abajo | Prohibido |

**Facturación: nunca, ni cifrada, ni con sello.** Motivos: un saldo de hace 20 h mostrado sin red puede inducir a pagar de más, a no pagar, o a creer que se regularizó (el estado "regular" depende de pagos al día); un sello "Hace 20 h" no impide decidir con ese número, y las reglas de plata (D-xxx de facturación, VOs `Money`/`Percentage`) exigen consistencia que un snapshot viejo rompe. Además el guard test actual ya lo prohíbe, y el cifrado no cubre XSS/mismo perfil. Offline: la pantalla dice "necesita conexión" (decisión ya aprobada en el mockup). Si el usuario quiere un "último estado conocido" de cuenta corriente, es una decisión aparte con mockup y sin montos adeudados.

Datos desactualizados: sello obligatorio "Actualizado hace X" en cada bloque N0-N4 (hoy el mockup lo muestra solo en Notificaciones, hay que extenderlo); mientras corre el refetch tras restaurar, el sello dice "Actualizando…" y no se muestra como dato fresco; acciones (justificar, inscribirse, etc.) deshabilitadas con `useOnlineStatus` más el fallo rápido de mutaciones; TTL único 24 h.

## 4. Ciclo de vida

| Evento | Acción |
|---|---|
| Logout / 401 sin recuperación / 403 de sesión | Orden: 1) borrar `offline-key:<userId>` 2) borrar blob y dueño 3) `queryClient.clear()`. Si el paso 2 falla, el blob queda ilegible |
| Error de red en refresh (PR #656) | NO purgar: la sesión sigue, el cache sigue |
| Cambio de dueño | `claimOfflineCache` purga y borra la clave del dueño anterior; AAD con otro `userId` no descifra aunque alguien copie la clave |
| Versión nueva (`buster`) | AAD incluye buster: blob ilegible, se descarta y se regenera. Clave se conserva |
| Falla de descifrado (clave ausente, blob alterado, formato legacy en texto plano) | Se descarta el blob, se borra la clave, `restoreClient` devuelve `undefined`, se loguea un contador sin datos (`console.warn` de una línea). La app arranca con cache vacío |
| TTL 24 h | Blob vencido: se descarta y se rota la clave |
| Migración | El blob en texto plano de #648 no tiene sobre `v:1`: se descarta en el primer arranque |

## 5. Convenciones compartidas

- Identificadores y tests en inglés; cero comentarios en código nuevo; textos al usuario en castellano.
- Sin dependencias npm nuevas (WebCrypto nativo, `idb-keyval` ya está).
- Todo hook que marque `meta.offline` debe estar en la lista blanca del guard test y declarar nivel (`meta.offlineLevel`).
- Backend: endpoint nuevo aditivo, `CurrentStudentService`, fila nueva en la matriz CSV, openapi actualizado; sin migración Flyway.
- Ramas desde `develop`, PR a `develop`, CI local antes de abrir, aprobación antes de cada commit/push; el merge lo hace el usuario.

## 6. Paquetes (todos <= 100k)

| Orden | Paquete | Qué | Recurso | Tokens | Depende de |
|---|---|---|---|---|---|
| 1 | [[Fase C1 - Núcleo criptográfico del cache]] | Cifrado AES-GCM del blob, ciclo de vida de la clave, falla cerrada, tests de sabotaje | Vitest | ~70k | #648 (en develop), #656 (perfil mínimo con `id`) |
| 2 | [[Fase C2 - Endpoint de horario (PW-5b)]] | `GET /me/schedule/today` mínimo | Maven | ~45k | Ninguna (paralelo a C1) |
| 3 | [[Fase C3 - Niveles de datos, sello y acciones offline]] | Hooks N1/N2, sello en todos los bloques, acciones deshabilitadas, guard test nuevo | Vitest | ~75k | C1, C2; mockup liviano del sello con `ux-advisor` |
| 4 | [[Fase C4 - Bloqueo con passkey o frase (fase 2)]] | Desbloqueo opt-in + notas/progreso (N3/N4) por separado | Vitest | ~85k + ~50k (cortar en C4a bloqueo / C4b notas) | C1, C3, pentest 24.6a, mockup completo |

Máximo 1 agente con Maven (C2) y 1 con Vitest a la vez. C1 y C2 pueden ir en paralelo.

## 7. Preguntas para el usuario (con recomendación)

1. ¿PIN numérico? **No.** Se rompe offline en minutos; si se quiere bloqueo, frase larga o passkey (fase 2, C4a).
2. ¿La fase 1 se presenta como "protección del dispositivo"? **No**: se documenta como defensa en profundidad + borrado criptográfico; la protección ante dispositivo compartido es sesión (logout/vencimiento). ¿Querés además un vencimiento más corto del refresh en dispositivos nuevos?
3. ¿Facturación nunca offline? **Sí, nunca** (ni con sello).
4. ¿Notas (N3) y progreso (N4) offline? **Esperar** a que C1 esté en producción y el pentest interno 24.6a no tenga XSS/sesión abiertos; ahí aprobar.
5. `schedule` es texto libre: ¿"horario de hoy" real exige estructurar franjas (28-C P1) o se acepta mostrar el texto de cada comisión sin filtrar por día? **Aceptar texto libre ahora**, llamar al endpoint `today` solo si se filtra; si no, `/me/schedule`. Ver C2.
6. ¿Asistencia (N2) incluye el historial por clase o solo porcentaje y riesgo? **Solo porcentaje, riesgo y fechas/estado, sin motivos**.
7. ¿Se aprueba extender el sello "Actualizado hace X" a todos los bloques persistidos (hoy mockup solo en Notificaciones)? **Sí**, con revisión liviana de `ux-advisor`.
8. ¿CSP? Si no existe, abrir ítem en 24.6 antes de N3/N4: es la defensa real contra XSS.
