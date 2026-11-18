---
proyecto: agustina-bermejo-app
tipo: plan / spec de implementación (SEC-2b)
epica: 24
estado: borrador para aprobación (7-nov-2026); leído contra origin/develop (última migración V191)
---

# Plan: ventana de gracia del refresh token (SEC-2b)

Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` (`M/`) y `backend/src/test/java/com/red_escuela/backend/` (`T/`). Es la "SEC-2b" que `24-A Seguridad y pentest.md` (paso 3.2) dejó explícitamente diferida ("si aparece en QA, abrir SEC-2b con migración `V<N>__refresh_token_revoked_at.sql`"). Nota de consistencia: el objetivo de SEC-2 en esa spec (línea 137) todavía habla de una "ventana de 10 s", pero el paso 3.2 la descarta; este plan reemplaza ambas por 30 s configurables.

## 1. Cómo funciona hoy (verificado en origin/develop)

- **No existe el concepto de "familia"**. Tabla `refresh_token` (`V8__refresh_token.sql`): `id, person_id, token_hash (unique, SHA-256 hex), expires_at, revoked boolean, created_at`. Nada más (ninguna migración posterior la toca). Entidad: `M/identity/entity/RefreshToken.java:14-36`. El token en claro nunca se guarda.
- **Emisión**: `AuthTokenIssuer.issueRefreshToken` (`M/identity/service/AuthTokenIssuer.java:38-50`) genera el token con `SecureTokenGenerator`, guarda el hash y vence a `jwt.refresh-token-expiration-days=7` (`application.properties:34`). Access token: 15 min (`:32`).
- **Rotación y detección de reuso**: `RefreshTokenRotation.rotate` (`M/identity/service/RefreshTokenRotation.java:29-44`), `@Transactional(noRollbackFor = InvalidRefreshTokenException)`:
  1. busca por hash;
  2. si está `revoked` **y no vencido** → `SessionRevoker.revokeAllSessions(person)` (`M/identity/service/SessionRevoker.java:20-25`: marca `revoked=true` en TODOS los tokens de la persona; la "familia" es la persona entera);
  3. si está activo, vigente y la persona `ACTIVE` → `revokeIfActive(hash)` (`RefreshTokenRepository.java:24-26`, UPDATE atómico `where revoked=false`); si devuelve 1 emite el par nuevo (`issueTokens`), si no → `InvalidRefreshTokenException` (401, `UnauthorizedException`).
- Entrada: `AuthController.refresh` (`M/identity/controller/AuthController.java:109-113`) → `RefreshTokenService` → `RefreshTokenRotation`. Es `PUBLIC` en la matriz (`backend/src/test/resources/security/authorization-matrix.csv:28`) y tiene rate limit propio (`RequestRateLimitFilter.java:73`, 30/min).
- **Problema clave para el diseño**: `revoked=true` significa tres cosas distintas hoy y no se pueden distinguir: (a) rotado por refresh, (b) logout / `revokeSession` / `revokeAllSessions` de usuario (`PersonController.java:105-112`), (c) cierre masivo por cambio/reset de contraseña (`ResetPasswordService.java:48`, `ChangeOwnPasswordService`) o por SEC-2. La gracia solo puede aplicar a (a); sin una marca de "rotado" un token deslogueado reenviado dentro de 30 s recibiría sesión nueva. Por eso **hace falta migración**.
- Observación sobre concurrencia (leída del código, **no ejecutada**): dos refrescos simultáneos del mismo token: el perdedor leyó el token como activo, `revokeIfActive` devuelve 0 y recibe 401 **sin** revocar todo (el filtro de reuso se evaluó con el estado leído antes). Con la gracia, ese perdedor debe pasar por la rama de gracia (ver 2.4).
- No hay IP ni user agent guardados en ningún token (`RefreshToken.java`); `RefreshRequest` es solo `{refreshToken}`. IP real = `getRemoteAddr()` con `server.tomcat.remoteip` (`application.properties:111-112`). No encontré tabla de auditoría de seguridad (`git grep -il audit` solo devolvió ruido no revisado): el registro será `log.warn`/`log.info` estructurado, como ya prevé SEC-2.

## 2. Diseño

### 2.1 Alternativas para "qué se devuelve"

| Opción | Cómo | Veredicto |
|---|---|---|
| A. Reemitir el MISMO par ya emitido | requiere guardar el refresh en claro o cifrado reversible | **Descartada**: rompe el principio de V8 (solo hash). Guardarlo cifrado agrega gestión de clave y un secreto vivo en la base durante la ventana |
| B. Emitir un par NUEVO encadenado y dejar válidos ambos hijos | el token viejo T generó S1 (respuesta perdida); el reintento con T genera S2 (hijo adicional de T) | **Recomendada**. Solo hashes, sin secretos nuevos |
| C. B + revocar S1 al emitir S2 | evita el "huérfano" S1 | **Descartada**: si la "pérdida" era en realidad una carrera de dos pestañas, la pestaña que ya tiene S1 la reusaría y dispararía SEC-2 contra un usuario legítimo |

Costo aceptado de B: S1 queda como token huérfano vivo (hasta 7 días) que nadie conoce salvo (i) el cliente legítimo si la respuesta no se perdió, o (ii) un atacante que haya interceptado la respuesta perdida. Hoy un token robado vivo ya da esa misma capacidad (ver 3).

### 2.2 Esquema (migración `V192__refresh_token_rotation_grace.sql`, tentativa)

Verificado: `git ls-tree origin/develop` termina en `V191__regular_student_certificate.sql`; `gh pr list --state open` devuelve 4 PRs (#660, #625, #615, #117) y el #660 no toca migraciones. Releer ambos al empezar.

```sql
alter table refresh_token add column rotated_at timestamp null;
alter table refresh_token add column rotated_user_agent_hash varchar(64) null;
alter table refresh_token add column grace_used boolean not null default false;
alter table refresh_token add column parent_id bigint null references refresh_token(id) on delete set null;
create index ix_refresh_token_parent on refresh_token(parent_id);
```
Aditiva, sin backfill (filas viejas: `rotated_at null` → nunca tienen gracia → SEC-2 estricto, comportamiento actual). `rotated_at` solo lo setea la rotación; logout/revokeAll/reset NO lo tocan. `parent_id` sirve para auditoría y para la prueba "token de otra familia". Compatible hacia atrás con un rollback de código (columnas nullable/default).

### 2.3 Regla de decisión (`RefreshTokenRotation.rotate(rawToken, ClientContext)`)

`ClientContext` = record `(userAgentHash, remoteAddr)` armado en `AuthController.refresh` con `HttpServletRequest` (SHA-256 del `User-Agent`; IP solo para log).

1. Hash y búsqueda como hoy.
2. Activo y vigente y persona `ACTIVE`: rotación normal; el UPDATE pasa a `set revoked=true, rotatedAt=:now, rotatedUserAgentHash=:ua where tokenHash=:h and revoked=false`; el hijo se emite con `parent_id = existing.id`.
3. Revocado y vigente:
   - **Gracia** solo si TODO se cumple: `graceSeconds > 0`; `rotatedAt != null`; `now - rotatedAt <= graceSeconds`; `userAgentHash == rotatedUserAgentHash`; persona `ACTIVE`; el UPDATE atómico `set graceUsed=true where tokenHash=:h and graceUsed=false` devuelve 1. Resultado: `issueTokens(person, parent=existing)` (hijo nuevo S2) y `log.info("Gracia de refresh usada")` con personId, tokenId, segundos desde la rotación, IP actual.
   - **Cualquier otro caso** (sin `rotatedAt` = logout/reset/SEC-2, fuera de ventana, UA distinto, ya usó su gracia, persona inactiva): comportamiento actual intacto → `revokeAllSessions` + 401 + `log.warn` (con el motivo: `outside-window`, `ua-mismatch`, `grace-already-used`, `not-rotated`).
4. **Carrera de dos refrescos simultáneos del mismo token**: el perdedor del `revokeIfActive` (0 filas) NO lanza 401 de inmediato; vuelve a leer el token por una consulta que no use la caché de primer nivel (el UPDATE `@Modifying(clearAutomatically = true)` o un `findProjectedByTokenHash`), ve `rotatedAt` ya confirmado (en PostgreSQL READ COMMITTED el UPDATE se bloquea hasta el commit del ganador y la relectura ve su fila) y entra a la rama de gracia (pasos de 3). Es el caso más delicado: si queda mal implementado, el usuario legítimo se desloguea de todo.
5. Un token de otra persona o desconocido: sin cambios (404 no existe → 401 sin revocar nada).

### 2.4 Qué NO se permite
- Más de 1 reuso por token (`graceUsed`): el segundo → SEC-2 estricto.
- Token revocado por logout, `revokeSession`, `revokeAll`, cambio/reset de contraseña o por SEC-2: nunca gracia (no tienen `rotatedAt`).
- UA distinto al que rotó. IP distinta: **no** se bloquea (el escenario de uso es justamente un cambio de red; ver 3), solo se registra.
- Pasados `graceSeconds`: SEC-2 estricto sin cambios. `graceSeconds = 0`: el código ignora la gracia (equivale a hoy).
- El hijo S2 nace con su propia gracia disponible (`graceUsed=false`); no hereda ni acumula.

## 3. Riesgos de seguridad

- **Qué gana un atacante con T robado**: Hoy (estricto): si el atacante usa T primero, obtiene sesión (el legítimo rota después con T ya revocado → SEC-2 dispara cierre masivo: se detecta pero el atacante ya tiene un par). Si el legítimo rota primero y el atacante usa T después → cierre masivo (detectado, atacante sin sesión). Con gracia: en los 30 s posteriores a la rotación legítima, el atacante con T obtiene **un** par S2 válido y SEC-2 NO se dispara. Es una regresión acotada: solo existe si el atacante usa T dentro de 30 s tras la rotación legítima, con el mismo user agent, una sola vez. Fuera de eso no cambia nada. Cuando el legítimo y el atacante convivan, ambos linajes siguen vivos hasta que alguien reuse un token cerrado (SEC-2 los corta).
- **Señales disponibles**: (1) user agent hasheado, guardado al rotar → bloquea reuso con UA distinto (barato, no infalible: lo adivina quien robó desde el mismo navegador/XSS); (2) límite de 1 reuso; (3) IP: **solo log/alerta**, no bloqueo, porque el reintento tras un fallo de red suele venir de otra IP (wifi↔datos móviles) y bloquear reintroduce el bug que se quiere arreglar; (4) log estructurado de cada uso de gracia y de cada SEC-2 con motivo, para el reporte de pentest 24.6a; (5) rate limit existente de `/auth/refresh`.
- **Ventana máxima recomendada**: 30 s por defecto y techo duro 120 s (validar al arrancar: fuera de 0–120 → fallo de arranque, mismo criterio fail-fast que el secreto JWT de SEC-1). No recomiendo subir de 30: un timeout de red típico más un reintento con backoff entra bien en 30 s.
- **Orfandad de S1** (ver 2.1): equivalente al estado actual de "token robado vivo"; mitigación opcional (pregunta 4).
- **Fuga de sesión por logs**: no loguear tokens ni hashes completos; solo ids.
- **No verificado**: no medí cómo el cliente (PR #656) reintenta (cuántas veces, con qué backoff). Si reintenta más de una vez tras perder la respuesta, el segundo reintento dispara SEC-2 (ver pregunta 1).

## 4. Cambios por área

- **Migración**: `V192__refresh_token_rotation_grace.sql` (2.2). Nombre/número tentativo hasta releer `origin/develop` y `origin/master` (workflow: mirar ambos).
- **Contrato**: sin cambios de request/response de `POST /auth/refresh` (`AuthResponse` igual). Aditivo en comportamiento: un reintento del token viejo en 30 s ahora devuelve 200 con un par nuevo en vez de 401. El 401 `INVALID_REFRESH_TOKEN` se mantiene para los demás casos. Actualizar OpenAPI/descripción del endpoint y el feature Karate. No hay cambio de frontend obligatorio.
- **Matriz de autorización**: sin filas nuevas; `POST /auth/refresh` sigue `PUBLIC` (`authorization-matrix.csv:28`). Verificar que `AuthorizationMatrixCompletenessTest` pasa sin tocar nada.
- **Propiedad**: `app.auth.refresh-reuse-grace-seconds=${REFRESH_REUSE_GRACE_SECONDS:30}` en `application.properties` (rango 0–120, `0` = estricto). El repo usa `@Value` para configuración (`AuthTokenIssuer.java:23`), no `@ConfigurationProperties`; inyectar con `@Value` y validar en el constructor (lanzar `IllegalStateException` fuera de rango). Documentar en `application-*.properties` solo si hay override por perfil (no verificado).
- **Tests de sabotaje** (nombres en inglés; unitarios en `T/identity/service/RefreshTokenReuseTest.java` existente + un IT con Postgres/Testcontainers para la concurrencia; reloj controlable con `ApplicationTime` si el patrón del repo lo permite, **no verificado**):
  1. `reuseWithinGraceWindowReturnsNewTokenPairAndKeepsOtherSessions`
  2. `reuseAfterGraceWindowRevokesAllSessions` (límite: `graceSeconds + 1`)
  3. `secondReuseInsideWindowRevokesAllSessions`
  4. `reuseWithDifferentUserAgentRevokesAllSessions`
  5. `logoutTokenReusedInsideWindowRevokesAllSessions` (sin `rotatedAt`)
  6. `tokenRevokedByPasswordChangeNeverGetsGrace`
  7. `graceDisabledWhenSecondsIsZeroBehavesStrict` y `propertyOutsideRangeFailsStartup`
  8. `tokenOfAnotherPersonOrUnknownNeverGetsGraceNorRevokesAnything`
  9. `graceTokenFromAnotherSessionOfSamePersonIsNotAffected` (la sesión B de la misma persona sigue válida tras gracia en la A)
  10. IT `twoSimultaneousRefreshesOfSameTokenBothSucceedWithoutRevokingSessions` (2 hilos con `CountDownLatch`; resultado esperado: 200 y 200, ninguna revocación masiva)
  11. IT `threeSimultaneousRefreshesRevokeAllSessions` (el tercero ya excede el único reuso: documenta el límite)
  12. `graceIssuedTokenCanRotateNormally` (S2 sigue funcionando y su rotación crea su propia gracia).
  - Actualizar `PentestSuiteIT.refreshTokenReuseRevokesTheFamily` (24-A) para que reuse **fuera** de ventana.

## 5. Paquete de implementación (un solo paquete Maven, estimado ≤ 80-100k tokens)

Orden:
1. Migración V192 + campos en `M/identity/entity/RefreshToken.java`.
2. `RefreshTokenRepository`: UPDATE de rotación con `rotatedAt/UA`; `markGraceUsedIfAvailable(hash)`; relectura sin caché.
3. `AuthTokenIssuer.issueTokens(person, parent)` (sobrecarga; el resto de callers no cambia).
4. `M/identity/dto/ClientContext.java` (record) + `AuthController.refresh` lo arma; `RefreshTokenUseCase`/`RefreshTokenService` lo propagan.
5. `RefreshTokenRotation`: lógica 2.3 (extraer la decisión a una clase pequeña `RefreshReusePolicy` para tests unitarios; naming descriptivo según memoria) + `@Value` y validación del rango.
6. `application.properties` (y variable de entorno).
7. Tests 1-12, Karate de refresh (reintento dentro de ventana), actualizar `AuthControllerTest.java:105-132` si asserts de 401 en reuso inmediato (a revisar: puede que hoy asuman 401 en reuso instantáneo, que ahora será 200 por gracia).
8. CI local completa antes del PR (regla del repo); PR a `develop`, rama propia.

Archivos probables: `db/migration/V192__...sql`, `RefreshToken.java`, `RefreshTokenRepository.java`, `AuthTokenIssuer.java`, `RefreshTokenRotation.java`, `RefreshTokenService.java`, `RefreshTokenUseCase.java`, `AuthController.java`, nuevo `ClientContext.java`, `application.properties`, `RefreshTokenReuseTest.java`, nuevo IT de concurrencia, `refresh-logout.feature`, `AuthControllerTest.java`.

## 6. Preguntas cerradas (con recomendación)

1. **¿1 solo reuso por token en la ventana, o permitir 2?** Recomiendo **1** (lo pedido). Riesgo: si el cliente pierde dos respuestas seguidas, el tercer intento cierra todas las sesiones. Confirmar que el cliente reintenta una sola vez, o aceptar el caso.
2. **¿Atar la gracia al user agent?** Recomiendo **sí** (hash del UA guardado al rotar, comparar al reusar). IP solo log. ¿Aceptás no bloquear por IP?
3. **¿Opción B (par nuevo encadenado, ambos hijos vivos)?** Recomiendo **sí** frente a guardar el token en claro/cifrado.
4. **¿Acortar el huérfano S1** (al emitir S2, limitar `expires_at` de S1 a, p. ej., 24 h)? Recomiendo **no en v1**: agrega lógica y el riesgo equivale a un token robado hoy; reevaluar con el reporte 24.6a.
5. **¿Default 30 s y tope 120 s con fail-fast fuera de rango?** Recomiendo **sí**.
6. **¿Paquete único o separar migración (PR 1) y lógica (PR 2)?** Recomiendo **uno solo**: la migración sin lógica no entrega valor observable (regla "valor por PR").
7. **¿Ventana de migraciones?** La migración es aditiva, sin backfill ni bloqueo prolongado; recomiendo mergearla fuera del congelamiento de migraciones del plan de release (revisar `Plan de ventana de migraciones (post-release).md`, no releído).

## Qué no verifiqué
- No corrí Maven ni tests; el comportamiento de concurrencia (2.3 paso 4) está razonado desde el código y el modelo de aislamiento READ COMMITTED de PostgreSQL, no probado.
- No leí el cliente (`frontend/src/api/client.js`, PR #656) ni sus reintentos.
- No revisé `ChangeOwnPasswordService` línea a línea (solo que usa `SessionRevoker`) ni si existe tabla de auditoría.
