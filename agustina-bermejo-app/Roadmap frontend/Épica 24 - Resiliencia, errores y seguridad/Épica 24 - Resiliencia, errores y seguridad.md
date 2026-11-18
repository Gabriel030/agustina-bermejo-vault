---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en curso (62 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 24 — Resiliencia, errores y seguridad

Pedido de Gabriel (2-nov-2026): tener un **límite de reintentos**, distinguir **errores reintentables de los que no lo son**, no poder "explotar" el backend ante un error, **validar todos los endpoints uno a uno** (inyección y acceso sin scope), **entender si usamos Spring Security y cómo**, y hacer **pentest**.

Origen concreto: una prueba contra backend real mostró al front en un bucle de **481 pedidos `GET /me` → 403 → refresh → `/me`**. El `PLATFORM_ADMIN` no podía iniciar sesión (se decidió permitir `GET /me`), pero el bucle sin tope del front es un defecto aparte: ver 24.0.

Todo lo de "Línea base" está **leído en el código** (rama `refactor/o5a-announcement-uses-evaluation-api` en `920029d5`; `SecurityConfig` de `origin/develop` `128082f8`, que agrega `PLATFORM_ADMIN`, porque el worktree está 2 días atrás). Lo que no pude ver está marcado **no verificado**.

## Objetivo

1. Que ningún error (de red, de un servicio externo o de un bug) pueda provocar una avalancha de pedidos (front) ni de trabajo (back).
2. Que cada error tenga un **código estable** y diga si es **reintentable**, y que el front y los jobs actúen según eso con un tope.
3. Que cada endpoint esté revisado contra autorización por rol **y por objeto**, inyección, validación y fuga de datos, con tests que lo impidan en el CI.
4. Un pentest con reporte y plan de remediación antes de vender a un instituto real ([[Épica 19 - Venta multi-instituto]]).

## Alcance

- Contrato de errores y política de reintentos (back + front).
- Cliente HTTP del front: política única, corte de bucles, un solo refresh en vuelo.
- Protección contra sobrecarga del back: rate limit, timeouts, pool, tamaños, jobs y cola de eventos con tope.
- Auditoría de seguridad endpoint por endpoint, dependencias, configuración y cabeceras.
- Pentest (alcance, entorno aislado, reporte) y regresión de seguridad en CI.

## Fuera de alcance

- Observabilidad y alertas: [[Épica 17 - Observabilidad]] (esta épica solo agrega las métricas de reintentos/cortes que necesite).
- Multi-tenancy y apagado de módulos: [[Épica 19 - Venta multi-instituto]].
- Cifrado de datos en reposo, backups y hardening de la infraestructura/Docker: [[Épica 6 - Infraestructura, Docker y CI]] y Épica 19. Se anota como insumo del pentest, no se implementa acá.
- Autenticación multifactor y SSO institucional (no pedido).

## Decisiones de Gabriel (3-nov-2026)

- Hacer ya la fase 24.0 (decisión 8).
- Decisión 3: el backend devuelve **401** para token vencido o ausente (`TOKEN_EXPIRED` / `UNAUTHENTICATED`) y 403 solo por falta de permisos (`FORBIDDEN`).
- Decisión 2: reintentos automáticos del front solo para GET/PUT/DELETE (POST solo con `Idempotency-Key`), máx. 3 intentos con espera exponencial y jitter, solo errores de red o 502/503/504 (se implementa en 24.2).
- Decisión 6: el refresh token se queda en `localStorage` por ahora; se revisa en el pentest.
- Decisión 5: se acepta la ventana de 15 minutos de revocación del access token.

## Decisiones abiertas para Gabriel

| # | Decisión | Opciones | Recomendación |
|---|---|---|---|
| 1 | **Código de error y `retryable` en el cuerpo** | (a) seguir derivando `code` del nombre de la clase (`ErrorCodeResponse.java:16-24`) y sumar `retryable`; (b) catálogo explícito `ErrorCode` (enum) con `code`, `retryable`, `status` | **(b)**, manteniendo los mismos valores de `code` de hoy (no rompe al front). Renombrar una clase hoy cambia el contrato sin que nadie se entere |
| 2 | **Qué reintenta el front solo** | solo GET / también PUT y DELETE / POST con `Idempotency-Key` | GET, HEAD, PUT y DELETE automáticamente; POST **solo** si lleva `Idempotency-Key`. Máx. 3 intentos en total, espera 300 ms × 2^n con jitter, tope 5 s, respetando `Retry-After`. Nunca 4xx salvo 408/429 |
| 3 | **Token vencido: 401 en vez de 403** | dejar 403 (hoy) / agregar `AuthenticationEntryPoint` que devuelva 401 | **Agregarlo.** Hoy el token inválido cae en 403 porque no hay entry point (ver hallazgo H2); el front compensó refrescando también en 403, que es lo que produjo el bucle |
| 4 | **Dónde vive el rate limit** | en la app (Bucket4j, ya existe para login) / en el proxy o CDN delante | Ambos: la app por usuario autenticado y por ruta (límites generosos, estrictos en escrituras, subidas y exportaciones), y el proxy por IP. Requiere definir `server.forward-headers-strategy` (H4) |
| 5 | **Revocación del access token** | aceptar 15 min de ventana / `tokenVersion` o chequeo de estado en cada pedido | Aceptar la ventana de 15 min, pero **revalidar `status`/roles al refrescar** (ya valida `ACTIVE`) y evaluar un chequeo barato con caché de 30 s solo para desactivaciones. Decidir tras 24.4 |
| 6 | **Dónde se guarda el refresh token** | `localStorage` (hoy, `client.js:70,81`) / cookie `HttpOnly; Secure; SameSite=Strict` | Pasar a cookie HttpOnly **si** el front y la API quedan bajo el mismo sitio; obliga a reactivar CSRF en `/auth/*`. Decidir con el pentest en la mano |
| 7 | **Pentest: interno, externo o ambos** | agentes en entorno aislado / empresa externa | **Ambos y en orden:** interno primero (24.6a, barato, barre OWASP API Top 10 y deja el sistema limpio) y externo antes de la primera venta real (24.6b) |
| 8 | **Prioridad frente al resto** | esta épica antes / en paralelo con la ola actual | 24.0 **ya** (un paquete, defecto real). 24.1 y 24.2 antes de usar el front contra backend real de forma habitual. 24.4 y 24.6 antes de cualquier instituto real |

## Línea base real (2-nov-2026)

### (a) Cómo se aplica Spring Security hoy

- **Una cadena principal y una de actuator.** `SecurityConfig` (`config/SecurityConfig.java`): `@EnableMethodSecurity` (:21), `BCryptPasswordEncoder` por defecto (:33-36), CORS con orígenes de `app.cors.allowed-origins` (default `http://localhost:5173`, `application.properties:89`), métodos y cabeceras permitidas explícitas y `allowCredentials(true)` (:39-50), **CSRF deshabilitado** (:55), HSTS 1 año con subdominios (:57-59), filtro JWT antes de `UsernamePasswordAuthenticationFilter` (:68). No hay `exceptionHandling` ni `sessionManagement` en la cadena principal (no declara `STATELESS`; **no verificado** que no se cree `JSESSIONID`).
- **Rutas públicas** (`SecurityConfig.java:61-66`; en develop se suman `GET /public/modules`): `/auth/**`, `POST /prospects`, `GET /institutions`, `/error`, `POST /payments/mp-webhook`, `GET /verify-email`.
- **develop (`128082f8`):** `/platform/**` exige `hasRole('PLATFORM_ADMIN')` (:85), `/me/modules` solo autenticado, y el resto usa `authenticatedExceptPlatformAdmin` (:40-48, :87): autenticado **y no** `PLATFORM_ADMIN`. Eso es lo que dejó al admin de plataforma sin poder pedir `/me` (arreglado permitiéndolo).
- **Actuator:** cadena propia `@Order(1)` con Basic: `health` público, el resto exige rol `ACTUATOR`; sin `ACTUATOR_USER/PASSWORD` no existe usuario y queda inaccesible (`ActuatorSecurityConfig.java:36-60`, `application.properties:106-121`). Solo se exponen `health,info,metrics,prometheus`.
- **JWT:** HS256, subject = id de persona, claim `roles`, 15 min (`JwtService.java:41-52`, `application.properties:32`); la clave es el SHA-256 del secreto (:32-39), sin `iss`/`aud`/`jti`. `JwtAuthenticationFilter.java:36-45` valida y arma `ROLE_<rol>`; con token inválido limpia el contexto y **sigue la cadena** (por eso termina en 403, no 401).
- **Autorización por rol:** `@PreAuthorize` en 134 archivos (361 ocurrencias); 20 controllers no lo usan: los `Me*`, `AuthController`, `HolidayController`, etc. Los `/me/**` solo exigen estar autenticados y el control es en runtime (`CurrentStudentService`, `requireOwner` en `MeAcademicRecordController.java:~96`).
- **Refresh tokens:** aleatorios, guardados con SHA-256, 7 días, rotación (el viejo se revoca) sin detección de reuso (`AuthTokenIssuer.java:38-50`, `RefreshTokenService.java:25-39`); el reset de contraseña revoca todas las sesiones (`ResetPasswordService.java:48`).
- **Login:** bloqueo de cuenta tras 5 intentos por 15 min (`LoginService.java:56-60,78-87`, `application.properties:50-51`) + rate limit Bucket4j **por IP** en login/google (10/min), forgot y verify-reset (5/min), register (20/min) (`LoginRateLimiter.java:57-67`, `AuthController.java:73-132`). Política de contraseña configurable (`application.properties:54-56`). Código de recuperación de 6 dígitos con 5 intentos (:37-38).
- **Cabeceras:** solo HSTS explícito; el resto son los defaults de Spring (no verificado empíricamente); sin CSP en back ni en `frontend/index.html`.

### (b) Autorización a nivel de objeto

- Patrón: el controller o el caso de uso resuelve a la persona actual por `CurrentPersonService` (`identity/service/CurrentPersonService.java:~17`, lee el id del `SecurityContext`) y compara con el dueño del recurso (alumno ↔ inscripción, docente ↔ comisión). Para el alumno ajeno devuelve **404**, para el docente de otra comisión **403** (`OwnershipKind.strangerStatus`).
- **Matriz** `backend/src/test/resources/security/authorization-matrix.csv`: ~402 filas (un endpoint por fila) × anónimo + 5 roles (ALUMNO, DOCENTE, PRECEPTOR, ADMINISTRATIVO, DIRECTOR) = 2.256 celdas que `AuthorizationMatrixTest` pega por MockMvc (`@SlowTest`). `AuthorizationMatrixCompletenessTest` obliga a que cada mapping tenga fila, sin duplicados ni filas huérfanas. `AuthorizationMatrixOwnershipTest` prueba dueño vs. ajeno **solo en las 19 filas con columna `ownership`**.
- **Lo que NO cubre:** `PLATFORM_ADMIN` y `/platform/**` (no es columna); IDOR en los endpoints de staff con `{id}` que no son "mis cosas" (un PRECEPTOR leyendo un recurso de otro instituto es de Épica 19, pero un DOCENTE sobre una comisión ajena solo está en 19 filas); mass assignment; contenido de las respuestas (fuga de campos); el rol "Director de otro programa" si existiera. Es una prueba de **status HTTP por rol**, no de qué datos devuelve.

### (c) Manejo de errores

- `GlobalExceptionHandler` (`shared/exception/GlobalExceptionHandler.java:24-135`): `Unauthorized→401`, `Forbidden→403`, `NotFound→404` (con cuerpo solo si implementa `ReportsErrorCode`), `Conflict`/`IllegalState`/`DataIntegrityViolation`/`OptimisticLocking→409`, `BadRequest`/`IllegalArgument`/validación/tipo de parámetro/`MaxUploadSize→400`, `TooManyRequests→429`, `ExternalService→502`, `DataIntegrityBroken→500`.
- **Formato:** `ErrorCodeResponse{code, violations[]}` con `code` = nombre de la clase sin `Exception` en `SNAKE_UPPER` (`ErrorCodeResponse.java:16-24`, p. ej. `ACTIVE_TERM_ALREADY_EXISTS`). **Sin** `retryable`, `message`, `requestId` ni `Retry-After`. Varios errores salen con cuerpo vacío: 401, 403, 429, 502, validación por Bean Validation, 409 de integridad y de lock optimista.
- **No hay handler genérico de `Exception`**: un `RuntimeException` no mapeado cae al `/error` de Spring con `include-message/stacktrace/binding-errors=never` (`application.properties:21-23`): no filtra detalles, pero el front no recibe código.
- Riesgo de diseño: `IllegalStateException→409` e `IllegalArgumentException→400` convierten **cualquier bug** que lance esas excepciones en un error "de cliente" no reintentable.
- Front: `client.js:23-33` muestra mensajes por status; su comentario "el backend nunca manda body en sus errores" quedó viejo (`readErrorBody` :35-42 ya lee `code`).

### (d) Reintentos y protección existentes

| Dónde | Qué hay | Evidencia |
|---|---|---|
| Front, HTTP | Wrapper de `fetch` sin Axios; refresh y **un** reintento ante 401 **o 403** en cualquier ruta que no sea `/auth/`; sin tope por ventana, sin single-flight, sin backoff, sin cancelación | `frontend/src/api/client.js:55-120` |
| Front, React Query | Default global `retry:false`, `refetchOnWindowFocus:false` (las queries no reintentan solas) | `frontend/src/App.jsx:11-13` |
| Front, idempotencia | `Idempotency-Key` en inscripción a curso y en pagos/facturación | `useCatalogo.js:76`, `useBilling.js:57,117` |
| Back, idempotencia | Header `Idempotency-Key` en 7 endpoints, **opcional** (`required=false`) salvo anual por adelantado | `MeEnrollmentController.java:81`, `BankTransferReceiptSubmissionController.java:47,71`, `StudentPaymentController.java:49`, `AnnualUpfrontRequestController.java:37` |
| Back, eventos | `ProcessedEffectGuard` (insert `on conflict do nothing` por evento+handler) y republicación de eventos incompletos cada 5 min | `shared/event/ProcessedEffectGuard.java:25-37`, `EventPublicationResubmissionJob.java:30-33`, `application.properties:130-132` |
| Back, jobs | Facturas fallidas con calendario de reintentos y backoff en horas; mail con `MAX_SEND_ATTEMPTS`; ShedLock en los jobs | `billing/run/domain/FailedInvoiceRetrySchedule.java:9`, `EmailDeliveryChannel.java:99`, `NotificationDelivery.java:167-172` |
| Back, timeouts | SMTP 5 s (`application.properties:81-83`). Sin Hikari, Tomcat, query timeout ni timeout del SDK de Mercado Pago **configurados** (no verificado el default del SDK) | ídem |
| Back, rate limit | Solo los 3 buckets por IP de `/auth/*` en memoria | `LoginRateLimiter.java:22-24` |
| Back, tamaños | Multipart 5 MB (`application.properties:95-96`); `Pageable` sin `max-page-size` propio (default de Spring Data) | ídem |

### (e) Consultas dinámicas

- **Sin concatenación de input de usuario en SQL/JPQL.** Las 18 `@Query(nativeQuery=true)` son estáticas con parámetros con nombre (p. ej. `StudentRepository.java:34,39`, `PaymentRepository.java:41`). Los `JdbcTemplate` y `NamedParameterJdbcTemplate` concatenan **fragmentos constantes** y pasan valores como parámetros: `InvoiceScope.java:20-36` (condiciones fijas, `:programId`, `:courseId`), `HeldAccountLookup.java:75` (`table` es un literal de llamadores internos), `CollectionsDailySnapshotStore.java:32`. Specifications con Criteria API: `StudentSpecifications.java:58-66`, `PersonSpecifications.java:34-36`.
- **Riesgo de inyección: bajo.** Residuales: (1) `LIKE` sin escapar `%` y `_` en la búsqueda `q` (permite patrones costosos, no inyección); (2) `HeldAccountLookup.findHeldAmong(table, …)` concatena un nombre de tabla: hoy seguro, frágil si un día recibe input. No revisé los ~20 archivos restantes con `Specification`/`createQuery`: **no verificado** completo (queda para 24.4).

### (f) Subida de archivos

- `FileStorageService.java`: allowlist de tipos PDF/JPEG/PNG por **`Content-Type` declarado por el cliente** (:18-22, :31, :49, :78), sin verificar firma (magic bytes) ni contenido; nombre generado (`carpeta_UUID.ext`, :39, :57, :86), por lo que no hay path traversal por nombre original; `carpeta` es una constante o un enum en todos los llamadores. Tamaño: 5 MB global. Almacenamiento: disco local bajo `app.uploads.directory` (`./data/uploads`). `file.getContentType()` nulo produce `NullPointerException` en el `switch` de `storeAvatar`/`storeQr` (→ 500). `readBytes/exists/delete` resuelven la ruta guardada en la base sin comprobar que quede dentro del directorio (la ruta la escribimos nosotros: riesgo bajo mientras nadie pueda editar esa columna). Cómo se **sirven** los comprobantes y con qué cabeceras: **no verificado** (solo vi el avatar, `PersonController.java:134-139`).

### (g) Endpoints públicos

| Endpoint | Qué lo protege hoy |
|---|---|
| `POST /auth/login`, `/auth/google` | Rate limit IP 10/min + bloqueo de cuenta (solo login) |
| `POST /auth/register`, `/auth/google/register` | Rate limit IP 20/min; responde 409 si el usuario existe (enumeración) |
| `POST /auth/forgot-password`, `/verify-reset-code` | Rate limit IP 5/min; forgot responde 202 siempre; código con 5 intentos |
| `POST /auth/refresh`, `/logout`, `/reset-password` | **Sin rate limit**; el refresh depende de ser un token de 256 bits (`SecureTokenGenerator`, longitud no verificada) |
| `POST /prospects` | **Nada** (ni rate limit ni captcha) |
| `GET /institutions`, `GET /verify-email`, `GET /public/modules` (develop) | Nada específico; datos públicos |
| `POST /payments/mp-webhook` | Firma HMAC (`x-signature`), fail-closed salvo perfil `local` (`MpWebhookSignatureVerifier.java:32-55`); sin ventana de tiempo sobre `ts` |
| `/error` | Cuerpo sin mensajes |

### Tabla de hallazgos

| ID | Hallazgo | Evidencia | Riesgo | Fase |
|---|---|---|---|---|
| H1 | Bucle del front: 401/403 → refresh → reintento, sin tope por ventana, sin single-flight, sin corte del circuito; cada vuelta **rota** el refresh token (escritura en base) | `client.js:96-104`; 481 pedidos observados | **Alto** | 24.0, 24.2 |
| H2 | Token inválido/vencido responde **403** (sin `AuthenticationEntryPoint`), indistinguible de rol insuficiente; origen de H1 | `SecurityConfig.java:52-70` (sin `exceptionHandling`), `JwtAuthenticationFilter.java:40-45`, `client.js:88-95` | **Alto** | 24.1 |
| H3 | Refresh concurrente: dos pedidos refrescan a la vez, la rotación revoca el token usado por el segundo y la sesión se pierde; no hay detección de reuso | `RefreshTokenService.java:27-39`, `client.js:69-83` | **Medio** | 24.2, 24.4 |
| H4 | Rate limit por `getRemoteAddr()` y `server.forward-headers-strategy` sin definir: detrás de un proxy todos comparten bucket (se bloquean entre sí) y si se habilita mal, la IP se falsifica; buckets en memoria por instancia | `AuthController.java:73-132`, `LoginRateLimiter.java:22-24`, `application.properties` (sin la clave) | **Medio** | 24.3 |
| H5 | Sin rate limit en `/auth/refresh`, `/auth/reset-password`, `POST /prospects` ni en ninguna ruta autenticada | `SecurityConfig.java:61-62`, `ProspectController.java:37` | **Medio** | 24.3 |
| H6 | Login: usuario inexistente corta antes de BCrypt (timing = enumeración) y el bloqueo por cuenta deja a un atacante bloquear a la víctima 15 min | `LoginService.java:49-52`, `:78-87` | **Medio** | 24.4 |
| H7 | JWT con roles embebidos y sin revalidación: un usuario desactivado o con rol quitado conserva acceso hasta 15 min; sin `jti`/`iss`/`aud`; clave derivada con SHA-256 sin exigir largo mínimo | `JwtAuthenticationFilter.java:36-45`, `AccessTokenVerifier.java:19-26`, `JwtService.java:32-52` | **Medio** | 24.4 |
| H8 | Subidas: tipo por `Content-Type` del cliente (sin magic bytes), `Content-Type` nulo → NPE/500, guardado en disco local | `FileStorageService.java:31,49,78`; `MeAcademicRecordController.java:~88` | **Medio** | 24.4 |
| H9 | Contrato de errores: `code` atado al nombre de clase, sin `retryable`/`Retry-After`/`requestId`; 401/403/429/502 y varios 409 sin cuerpo; `IllegalState→409` e `IllegalArgument→400` enmascaran bugs; sin handler genérico | `ErrorCodeResponse.java:16-24`, `GlobalExceptionHandler.java:68-128` | **Medio** | 24.1 |
| H10 | Cola de eventos Modulith: republica cada 5 min **sin tope ni dead letter**; un evento venenoso se reintenta para siempre y solo hay `log.error` | `EventPublicationResubmissionJob.java:30-44`, `application.properties:130-132` | **Medio** | 24.3 |
| H11 | Sin timeouts/pool/límites explícitos (Hikari, Tomcat, query, SDK Mercado Pago); sin circuit breaker ni bulkhead | `application.properties` (ausentes); `SdkMercadoPagoPaymentFetcher` (no verificado) | **Medio** | 24.3 |
| H12 | `Idempotency-Key` opcional en 6 de 7 endpoints: un reintento sin clave puede duplicar el efecto | `MeEnrollmentController.java:81`, `StudentPaymentController.java:49` y otros | **Medio** | 24.1 |
| H13 | Refresh token en `localStorage` (robable con XSS); no hallé `dangerouslySetInnerHTML` en `frontend/src` | `client.js:70,81`, `AuthContext.jsx:13,36` | **Medio** | 24.4 |
| H14 | Matriz de autorización: sin `PLATFORM_ADMIN`, ownership en 19 de ~402 filas, solo status HTTP (no contenido) | `authorization-matrix.csv`, `AuthorizationMatrixOwnershipTest.java` | **Medio** | 24.4 |
| H15 | Cabeceras: solo HSTS explícito; sin CSP, `Referrer-Policy` ni `Permissions-Policy` (back y `index.html`) | `SecurityConfig.java:57-59` | **Bajo** | 24.5 |
| H16 | `dependency-check` es un perfil Maven opcional (falla a CVSS ≥ 7) y no está en `ci.yml`; `npm audit` sí (`audit:prod`) | `backend/pom.xml:468-479`, `.github/workflows/ci.yml:528` | **Bajo** | 24.5 |
| H17 | Búsqueda `LIKE` sin escapar `%`/`_`; `HeldAccountLookup` concatena nombre de tabla | `StudentSpecifications.java:58-66`, `HeldAccountLookup.java:75` | **Bajo** | 24.4 |
| H18 | Webhook de Mercado Pago sin ventana de tiempo (replay); idempotencia del procesamiento **no verificada** | `MpWebhookSignatureVerifier.java:51-55` | **Bajo** | 24.4 |
| H19 | CSRF deshabilitado: correcto mientras el token viaje en `Authorization` y no haya cookies; deja de serlo si se pasa a cookie (decisión 6) | `SecurityConfig.java:55` | **Bajo** | 24.4 |
| H20 | Registro devuelve 409 si el usuario existe (enumeración); `LocalSeedRunner` loguea contraseñas demo (solo perfil `local`) | `RegisterService.java:50,69`, `LocalSeedRunner.java:65` | **Bajo** | 24.4 |
| H21 | Swagger/OpenAPI: apagado por defecto, encendido en `local` | `application.properties:135-136`, `application-local.properties:1` | **Bajo** | 24.5 |

## Explicación para Gabriel: cómo funciona hoy Spring Security en nuestra app

Sí usamos Spring Security, y de forma bastante clásica. Es un **API sin sesiones de servidor**: nadie "se loguea" en el sentido de que el servidor se acuerde de vos; en cada pedido llega un **JWT** (un token firmado de 15 minutos) en la cabecera `Authorization: Bearer ...`, y el servidor lo verifica de cero cada vez. Hay tres capas de protección, una adentro de la otra:

1. **La cadena de filtros** (`SecurityConfig`) decide *quién sos* y si la **ruta** es pública, para cualquier usuario autenticado, o de un rol puntual.
2. **`@PreAuthorize` en el controller** (method security, `@EnableMethodSecurity`) decide si tu **rol** alcanza para ese endpoint (p. ej. `hasRole('DIRECTOR')`).
3. **El caso de uso o el controller** decide si ese **objeto concreto** es tuyo (ownership): que el alumno 7 no lea la inscripción del alumno 8, o que un docente no toque una comisión ajena. Esto **no** lo hace Spring Security: lo escribimos nosotros con `CurrentPersonService`/`CurrentStudentService`.

```mermaid
flowchart TD
    A[Pedido HTTP] --> B{¿Ruta de actuator?}
    B -- sí --> C[Cadena actuator, Order 1: Basic auth<br/>health público, resto rol ACTUATOR]
    B -- no --> D[CorsFilter: orígenes permitidos]
    D --> E[Cabeceras de seguridad: HSTS + defaults]
    E --> F[JwtAuthenticationFilter<br/>lee Bearer, verifica firma y vencimiento]
    F -- token válido --> G[SecurityContext: personId + ROLE_x]
    F -- token inválido o ausente --> H[Sin autenticación, sigue la cadena]
    G --> I[AuthorizationFilter: authorizeHttpRequests]
    H --> I
    I -- ruta pública permitAll --> K
    I -- sin autenticar en ruta protegida --> X[403 hoy, sin entry point]
    I -- /platform/** solo PLATFORM_ADMIN<br/>resto: autenticado y no PLATFORM_ADMIN --> K[Controller]
    K --> L[@PreAuthorize: ¿tu rol alcanza?]
    L -- no --> Y[403]
    L -- sí --> M[Caso de uso: ¿el objeto es tuyo?<br/>CurrentPersonService + comparación]
    M -- ajeno --> Z[404 alumno / 403 docente]
    M -- propio --> R[Respuesta]
```

**Ejemplo recorrido (un alumno mira sus asistencias):**

1. `POST /auth/login` con usuario y contraseña. La ruta es pública (`SecurityConfig.java:61`). `AuthController.java:82` cuenta el pedido contra el límite de la IP; `LoginService.java:44-72` busca a la persona, verifica el bloqueo, compara con BCrypt (`passwordEncoder.matches`) y, si coincide, `AuthTokenIssuer` emite un **access token** JWT (subject = id de persona, claim `roles`, 15 min, `JwtService.java:41-52`) y un **refresh token** aleatorio, del que solo se guarda el hash.
2. El front guarda el access token en memoria y el refresh en `localStorage` (`client.js:44-49,70`).
3. `GET /me/section-enrollments/42/attendance` con `Authorization: Bearer <jwt>`. Pasa por CORS y por `JwtAuthenticationFilter.java:36-45`: verifica la firma con la clave del servidor y el vencimiento; lee los roles del propio token (no consulta la base) y arma `ROLE_ALUMNO` en el `SecurityContext` con el id de persona como "nombre".
4. `AuthorizationFilter` aplica `anyRequest().authenticated()` (en develop, "autenticado y no `PLATFORM_ADMIN`"): hay autenticación, pasa. Si el token estuviera vencido, el filtro limpia el contexto y el pedido llega sin autenticar: hoy Spring responde **403** (sin `AuthenticationEntryPoint`), y el front lo interpreta como "probá refrescar".
5. `MeAcademicRecordController` no tiene `@PreAuthorize`; llama a `requireOwner(42)`: resuelve al alumno actual desde el id del token, trae la inscripción 42 y compara. Si la inscripción es de otro alumno, responde **404** (no confirma que exista). Si es suya, devuelve la lista.
6. A los 15 minutos el access token vence. El front llama `POST /auth/refresh`: `RefreshTokenService.java:27-39` busca el hash, exige que no esté revocado ni vencido y que la persona siga `ACTIVE`, **revoca ese refresh y emite uno nuevo** (rotación).

**Cosas que conviene saber (están en la tabla de hallazgos):** los roles viajan dentro del token, así que si desactivás a alguien conserva acceso hasta 15 minutos; CSRF está apagado a propósito porque no usamos cookies de sesión (si algún día el refresh pasa a cookie, hay que volver a encenderlo); y la matriz de autorización prueba por rol que cada endpoint responda el status esperado, pero la verificación de "este objeto es tuyo" solo se prueba en 19 endpoints.

Archivos clave: `backend/src/main/java/com/red_escuela/backend/config/SecurityConfig.java`, `config/JwtAuthenticationFilter.java`, `config/ActuatorSecurityConfig.java`, `identity/infrastructure/JwtService.java`, `identity/api/AccessTokenVerifier.java`, `identity/usecase/auth/LoginService.java`, `identity/usecase/auth/RefreshTokenService.java`, `identity/service/CurrentPersonService.java`, `shared/exception/GlobalExceptionHandler.java`, `backend/src/test/java/com/red_escuela/backend/security/AuthorizationMatrixTest.java`, `frontend/src/api/client.js`.

## Plan por fases

Estimación en paquetes de ≤100k tokens (tope duro de 150k por agente, según el criterio vigente del 28-oct). Cada fase entrega algo observable.

| Fase | Entrada | Salida | Paquetes | Depende de |
|---|---|---|---|---|
| **24.0 Contención del bucle (HECHA, PR #477)** | H1, H3 | `client.js` con tope de 1 refresh por pedido, un solo refresh en vuelo (promesa compartida), y corte con mensaje si el refresh falla o el reintento vuelve a dar 401/403; sin tocar el contrato del back. Test que reproduce el bucle de 481 pedidos y verifica máx. 2 | 1 | nada |
| **24.1 Contrato de errores y política de reintentos** (HECHA: PR #479, 3-nov) | H2, H9, H12; decisiones 1, 2, 3 | Catálogo `ErrorCode` (code estable + `retryable` + status) con tabla de clasificación; cuerpo estándar `{code, retryable, requestId, violations}`; `AuthenticationEntryPoint`→401 y `AccessDeniedHandler`→403 con cuerpo; handler genérico → 500 `INTERNAL_ERROR` reintentable solo si es idempotente; `Retry-After` en 429/503; `Idempotency-Key` obligatorio en los POST que crean dinero o inscripciones; documento de política en el OpenAPI | 3 | 24.0 |
| **24.2 Front: cliente HTTP con política única** (HECHA: PR abierto, 3-nov) | 24.1 | `client.js` con reintentos (backoff exponencial + jitter, tope de intentos, solo errores `retryable` e idempotentes), refresh único en vuelo, circuito abierto con mensaje al usuario, `AbortSignal` al desmontar, `retry` de React Query alineado; sin refresh en 403 una vez que el back devuelve 401 | 2 | 24.1 |
| **24.3 Back: protección contra sobrecarga (HECHA parcial, PR abierto: rate limit en la app, `forward-headers-strategy` configurable, timeouts de Hikari/JPA/Mercado Pago, tope y dead letter de la cola de eventos, límites de entrada, NPE de `Content-Type` nulo; pendiente: circuit breaker/bulkhead y revisión de jobs; ver `docs/context/overload-protection.md`)** | H4, H5, H10, H11; decisión 4 | Rate limit por usuario/IP/ruta (extender `LoginRateLimiter` o filtro dedicado) y `forward-headers-strategy`; timeouts de Hikari, Tomcat, JPA y del SDK de Mercado Pago; `max-page-size` y tope de tamaño de JSON; circuit breaker/bulkhead (Resilience4j) para Mercado Pago y Brevo; tope de reintentos y dead letter en la republicación de eventos Modulith; revisión de jobs ante error | 4 | 24.1 (para `Retry-After`) |
| **24.4 Auditoría de seguridad endpoint por endpoint** | H6, H7, H8, H13, H14, H17-H20; decisiones 5, 6 | Checklist por controller (IDOR, mass assignment, validación, fuga de datos en respuestas y logs, XSS, SSRF, deserialización), ampliación de la matriz (columna `PLATFORM_ADMIN`, ownership en todos los `{id}` no públicos, asserts sobre el cuerpo), subidas con magic bytes y servidos con `Content-Disposition`/`nosniff`, enumeración y timing de login, política de JWT (`jti`, revalidación), reuso de refresh. Informe por módulo | 8 (≈ 91 controllers en lotes de ~12) | 24.1 |
| **24.5 Dependencias y configuración** | H15, H16, H21 | `dependency-check` y `npm audit` en CI (job nocturno), Dependabot, escaneo de secretos, revisión de perfiles (`local` no llega a producción), CSP y demás cabeceras, Swagger y actuator verificados por perfil | 2 | nada (en paralelo) |
| **24.6 Pentest** | 24.3-24.5 | **24.6a interno:** entorno aislado con perfil `local,demo` (nunca producción), ZAP/Burp + agentes por categoría OWASP API Security Top 10 2023 y ASVS nivel 2, reglas de enganche escritas, reporte con severidades (CVSS) y plan de remediación. **24.6b externo:** contratar antes de la primera venta | 3 (interno) + externo | 24.3, 24.4, 24.5 |
| **24.7 Remediación y regresión en CI** | reporte de 24.6 | Fixes por severidad (críticos y altos primero), un test de regresión por hallazgo, la matriz ampliada y un job de seguridad en el CI | 4 (estimado) | 24.6 |

Orden: 24.0 → 24.1 → (24.2 ‖ 24.3 ‖ 24.5) → 24.4 → 24.6 → 24.7. Total estimado: **≈ 25 paquetes** más el pentest externo. 24.0 y 24.5 no dependen de nada y pueden salir ya.

- **24.4a (HECHA, 3-nov): análisis de 420 endpoints sin tocar código.** Hallazgo crítico A1 (IDOR de escritura en `/attendance/{id}/justify`) y 8 más; 150 endpoints (billing) quedan *no verificados*. Ver [[Auditoría de endpoints (24.4a)]] y [[Hallazgos de seguridad nuevos (24.4a)]]. Pendiente 24.4b: corregir A1-A5 con sus tests y ampliar la matriz con ownership.
- **24.4b (HECHA, 3-nov): auditoría en profundidad de los 150 no verificados, sin tocar código.** Sin críticos nuevos; 7 hallazgos B1-B7 (medios: cambio de email/DNI sin reverificar en `PUT /me`, webhook MP sin frescura de `ts` y acreditación sin vínculo con la preferencia). A8 resuelto sin hallazgo. Ver [[Auditoría de endpoints (24.4b)]] y [[Hallazgos de seguridad nuevos (24.4b)]].

## Notas por fase

Todavía no hay notas separadas: esta nota tiene datos reales solo para la línea base. Cuando Gabriel responda las 8 decisiones se escribe la spec de 24.1 (la que desbloquea al resto), siguiendo la skill `spec-writing`.

## Relaciones

[[Épica 17 - Observabilidad]] · [[Épica 18 - Arquitectura backend]] · [[Épica 19 - Venta multi-instituto]] · [[Deuda técnica y gaps de QA]] (sección 59).

## Estado 18-nov

Todos los datos de esta sección son «según el coordinador 18-nov, sin verificar contra GitHub».

PRs mergeados desde el release 23 (según el coordinador 18-nov, sin verificar contra GitHub): #952 #957 #960 #966 #969 #970 #971 #973 #977 #983 #984 #987 #988 #990 #993 #1000 #1001.
- De esta épica (según el coordinador 18-nov, sin verificar contra GitHub): #952 #957 #984 #970.
- Release 24: pendiente tras la cadena de PRs (según el coordinador 18-nov, sin verificar contra GitHub).
