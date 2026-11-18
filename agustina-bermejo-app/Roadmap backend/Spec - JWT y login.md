---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: implementado (Fases 1-6, rama refactor/domain-model-decisions)
rama base: refactor/domain-model-decisions (desde develop)
---

# Spec — Autenticación JWT + login

## Contexto

Este documento retoma el trabajo de la Fase 1 ("Identidad, autenticación y roles") de la spec funcional del sistema de gestión académica. Documentos de referencia:

- Análisis de integridad original: `https://docs.google.com/document/d/1t5QlLADRSF-ydVQbb1ldFE5ZALHj_GfXkhrJmD--s-I`
- Spec funcional (roles, permisos, plan de fases): `https://docs.google.com/document/d/10PnhREbZvgq3ptXgaq5H1uyh6W19qp51v1Odrl8_hPY`

### Ya implementado (rama `refactor/domain-model-decisions`, partiendo de `develop`)

1. Entidad `Role` real (`ALUMNO`, `DOCENTE`, `PRECEPTOR`, `ADMINISTRATIVO`, `DIRECTOR`), relación many-to-many con `Person` vía `person_role` — una persona puede tener varios roles a la vez (decisión explícita, difiere de la nota "rol fijo" de la spec funcional; falta actualizar ese documento).
2. Unificación `CourseEnrollmentStatus`/`SectionEnrollmentStatus` → `EnrollmentStatus`.
3. `Boolean status` → `StatusType` (ACTIVE/INACTIVE/DELETED) en las 9 entidades que lo usaban binario.
4. `SecurityConfig`: bean `PasswordEncoder` (BCrypt).
5. **Autenticación JWT completa (este documento, Fases 1-6 — ver detalle abajo).**

### Punto de partida técnico (histórico, previo a este documento)

- Spring Boot 3.5.7, Java 21, `spring-boot-starter-security` ya en el `pom.xml`.
- Flyway activo (`ddl-auto=validate`), migraciones en `backend/src/main/resources/db/migration/`, última antes de esta spec era `V6__status_type_unification.sql`.
- No existía ninguna capa de servicio (`service/`, `controller/`, `dto/` estaban vacíos).
- `Person.password` es un `String` sin `@Column(nullable = false)` — sigue siendo así, decisión deliberada (ver sección 1 de "Diseño técnico implementado").
- **Actualización posterior a esta spec:** en su momento la base era H2 embebida en memoria, sin PostgreSQL, sin Testcontainers y sin CI (Fase 0 de la spec funcional quedó incompleta). Se cerró aparte, después de esta spec — ver sección "Verificación" abajo, que ya refleja el estado real (Postgres, no H2).

## Alcance cubierto

RF-AUTH-01 (login con access+refresh token), RF-AUTH-02 (logout que invalida refresh token), RF-AUTH-03 (parcial: estructura completa del token de recuperación, endpoints `forgot-password`/`reset-password`, sin el envío de email todavía), RF-AUTH-04 (hasheo BCrypt), RF-AUTH-06 (bloqueo temporal tras N intentos fallidos — no estaba en el alcance original del documento, se sumó durante la implementación por ser barato dado el diseño ya en curso), RF-AUTH-08 (auditoría de login exitoso/fallido con IP y fecha/hora — mismo caso que RF-AUTH-06), RF-AUTH-11 (infraestructura de validación de rol vía `@PreAuthorize`, filtro JWT registrado y funcional, sin endpoints de negocio que proteger todavía).

## Decisiones tomadas al implementar (resuelven las preguntas abiertas originales)

1. **Identificador de login: `username`, no `email`.** La spec original no encontraba otro candidato que `email`; se decidió agregar `username` como campo separado. Es `nullable + unique` (`Person.java`), mismo criterio que `password` — hay personas con `grant_system_access = false` que no necesitan login, forzar `NOT NULL` rompería esa semántica.
2. **`jwt.secret` sale de una variable de entorno, sin default.** `application.properties`: `jwt.secret=${JWT_SECRET}`. Si la env var no está seteada, el boot falla explícito con `PlaceholderResolutionException` — verificado en vivo, no asumido.
3. **Rama:** se siguió trabajando en `refactor/domain-model-decisions`, no se abrió una rama nueva.
4. **Seam para Google como proveedor de auth futuro:** campo `authProvider` (enum `AuthProvider`: `LOCAL`/`GOOGLE`, default `LOCAL`, `NOT NULL`) en `Person`. No se implementó el flujo de Google — es una feature aparte, ver "Deuda técnica" — pero `AuthService.login` ya lo usa: si `authProvider != LOCAL`, el login por password rechaza con el mismo error genérico que password incorrecta. No es una columna inerte.

## Diseño técnico implementado

### 1. Entidades nuevas

- **`Person`** (`entity/Person.java`) — se agregaron `username` (nullable, unique), `authProvider` (`AuthProvider`, not null, default `LOCAL`), `failedLoginAttempts` (Integer, not null, default 0) y `lockedUntil` (`LocalDateTime`, nullable). Migraciones `V7__add_username_and_auth_provider_to_person.sql` y `V10__login_lockout_fields.sql`.
- **`RefreshToken`** (`entity/RefreshToken.java`, migración `V8__refresh_token.sql`): `id`, `person` (FK `ON DELETE CASCADE`), `tokenHash` (SHA-256, único), `expiresAt`, `revoked` (default false), `createdAt`. Igual a lo especificado originalmente.
- **`PasswordResetToken`** (`entity/PasswordResetToken.java`, migración `V9__password_reset_token.sql`): mismo patrón que `RefreshToken`, con `used` en vez de `revoked` (el concepto de dominio es "consumido", no "revocado").
- **`LoginAttempt`** (`entity/LoginAttempt.java`, migración `V11__login_attempt.sql`): `id`, `person` (FK nullable — un intento con username inexistente no tiene persona asociada, pero igual se audita), `attemptedUsername`, `successful`, `ipAddress`, `attemptedAt`.
- **`AuthProvider`** (`entity/AuthProvider.java`): enum `LOCAL` / `GOOGLE`.
- **`TokenHashUtil`** (`util/TokenHashUtil.java`): `sha256Hex(String)`, compartido entre `RefreshToken` y `PasswordResetToken` para no duplicar el hasheo.

### 2. `JwtService` (`service/JwtService.java`)

Responsabilidad única: generar y validar el access token. No toca la base de datos.

- `generateAccessToken(Person person)` → `sub` = `person.getId()`, claim `roles` = nombres de `person.getRoles()`, expiración desde `jwt.access-token-expiration-minutes` (15 min por default). Firmado HMAC-SHA256 con una clave derivada por SHA-256 del `jwt.secret` configurado — así siempre da exactamente 256 bits sin importar cuántos caracteres tenga el secret.
- `validateAndParse(String token)` → devuelve `Claims` o deja propagar la `JwtException` de la librería.
- Librería: `io.jsonwebtoken:jjwt-api/impl/jackson` 0.12.6.

### 3. `AuthService` (`service/AuthService.java`)

Orquesta login/refresh/logout/recuperación de contraseña. Usa `PersonRepository`, `RefreshTokenRepository`, `LoginAttemptRepository`, `PasswordResetTokenRepository` (todos nuevos).

- **`login(String username, String rawPassword, String ipAddress)`**:
  1. Busca `Person` por `username`. Si no existe → `InvalidCredentialsException` + `LoginAttempt` fallido.
  2. Si la cuenta está bloqueada (`lockedUntil` en el futuro), sin password (`grant_system_access = false`) o es de otro `authProvider` → mismo error genérico, sin intentar el match.
  3. Compara password con BCrypt. Si falla → incrementa `failedLoginAttempts`; al llegar a `auth.lockout.max-attempts` (5 por default), setea `lockedUntil = now + auth.lockout.duration-minutes` (15 min) y resetea el contador.
  4. Si tiene éxito → resetea `failedLoginAttempts`/`lockedUntil`, emite access token + refresh token (`SecureRandom` 32 bytes, hasheado con `TokenHashUtil` antes de guardar).
  5. En **todos** los casos (persona encontrada o no, éxito o falla) se guarda un `LoginAttempt` — la auditoría no cambia qué le llega al cliente.
- **`refresh(String rawRefreshToken)`**: busca por hash, valida no revocado ni expirado, **rota** (marca el actual `revoked = true`, emite uno nuevo).
- **`logout(String rawRefreshToken)`**: marca `revoked = true`. Idempotente si no existe.
- **`requestPasswordReset(String email)`**: busca por `email` (no por `username` — es lo que recibiría el email real cuando exista el envío). Si no existe, no hace nada (anti-enumeración). Si existe, genera token, lo guarda hasheado con expiración de `jwt.password-reset-token-expiration-minutes` (60 min por default), y lo **loguea** (`log.info`, placeholder hasta que haya envío real de email).
- **`resetPassword(String rawToken, String newPassword)`**: valida no usado ni expirado, cambia la password, marca el token usado.

### 4. `AuthController` (`controller/AuthController.java`)

```
POST /auth/login            { username, password }      -> 200 { accessToken, refreshToken, expiresIn }
POST /auth/refresh          { refreshToken }             -> 200 { accessToken, refreshToken, expiresIn }
POST /auth/logout           { refreshToken }              -> 204
POST /auth/forgot-password  { email }                     -> 202 (siempre, exista o no el email)
POST /auth/reset-password   { token, newPassword }        -> 204
```

DTOs en `dto/` (records con `jakarta.validation`): `LoginRequest`, `RefreshRequest`, `LogoutRequest`, `ForgotPasswordRequest`, `ResetPasswordRequest`, `AuthResponse`. `GlobalExceptionHandler` (`@RestControllerAdvice`) mapea `InvalidCredentialsException`/`InvalidRefreshTokenException`/`InvalidPasswordResetTokenException` → 401 y `MethodArgumentNotValidException` → 400, todos sin body (no filtrar causa). Los 5 endpoints están en `permitAll()` explícito en `SecurityConfig` (`/auth/**`).

### 5. `JwtAuthenticationFilter` (`config/JwtAuthenticationFilter.java`)

`extends OncePerRequestFilter`, registrado con `.addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class)`. Lee `Authorization: Bearer`, valida con `JwtService`, arma `Authentication` con authorities `ROLE_<nombre>` desde el claim `roles`. Sin token o inválido → limpia el contexto y deja pasar la request (no bloquea nada, `SecurityFilterChain` sigue `permitAll()` en todo). Deja lista la infraestructura para que, cuando existan endpoints de negocio, alcance con `@PreAuthorize("hasRole('DOCENTE')")` sin tocar el filtro.

## Verificación

27 tests automatizados, `mvn clean test` en verde (JDK 21 vía `maven-toolchains-plugin`, ver deuda técnica). **Corren contra PostgreSQL real vía Testcontainers** (un Postgres efímero por corrida, patrón singleton container — un solo contenedor, no uno por clase), no contra H2: eso se cerró después como parte de la Fase 0 de la spec funcional (ver documento de esa fase). También corren en CI (GitHub Actions) en cada push:

- `JwtServiceTest` (3): generación/parseo, token expirado, secret distinto.
- `JwtServiceBootstrapTest` (2): el fail-fast de `jwt.secret` sin resolver, con `ApplicationContextRunner` + `PropertyPlaceholderAutoConfiguration`.
- `AuthServiceTest` (6): login OK/mal/Google/bloqueo, refresh rota, logout invalida.
- `PasswordResetTest` (5): token generado en tabla, email inexistente no crea nada, reset OK permite loguear con la nueva password, token usado/expirado falla.
- `AuthControllerTest` (7): los 5 endpoints por HTTP real (`MockMvc`, security filter chain completa).
- `JwtAuthenticationFilterTest` (3): token válido arma la authentication con los roles, sin token / inválido no bloquea.
- `BackendApplicationTests` (1): contexto completo levanta.

Cada criterio de aceptación relevante quedó blindado por un test real, no solo por compilación — con dos excepciones explícitas documentadas en "Deuda técnica".

## Deuda técnica

Ítems que quedaron deliberadamente afuera de esta spec, con la razón puntual de por qué no se hicieron ahora:

- **RF-AUTH-05 — política de contraseña configurable.** Una regla fija (ej. mínimo 8 caracteres) sería trivial de agregar. "Configurable" implica una entidad de configuración por institución que no existe hoy — eso es una feature aparte, no un detalle de esta spec.
- **RF-AUTH-07 — forzar cambio de contraseña en primer login.** Requiere el primer endpoint del sistema que exige estar ya autenticado (hoy `SecurityFilterChain` es `permitAll()` en todo). Es la primera vez que el filtro JWT se usaría para bloquear algo en vez de solo dejar pasar — se prefirió no apurarlo dentro de esta spec y hacerlo con cuidado aparte.
- **RF-AUTH-09 — reset de contraseña disparado por otro rol (Preceptor/Admin).** Necesita `@PreAuthorize("hasRole(...)")` real, y es un endpoint de negocio (no puro auth) — la spec funcional lo ubica en otra fase.
- **RF-AUTH-10 — 2FA.** La propia spec funcional lo marca "opcional, fase avanzada". Es una feature grande (TOTP, códigos de recuperación), no un agregado incremental.
- **Envío real de email** (recuperación de contraseña). Necesita credenciales de un proveedor externo (SMTP/SendGrid/SES) que el usuario tiene que provisionar — no es complejidad de código, es una dependencia externa que no se puede resolver desde acá. Hoy el token de reset se loguea (`log.info`) como placeholder.
- **Login con Google completo.** Necesita un client ID de Google Cloud (provisión externa del usuario) y, más importante, una decisión de negocio sin resolver: ¿un login de Google nuevo auto-crea un `Person`? ¿Con qué rol? Hoy no existe ningún flujo de alta de `Person` en absoluto (ver punto siguiente), así que esta pregunta ni siquiera se puede responder todavía. Se dejó únicamente el campo `authProvider` como seam para no tener que volver a migrar la tabla `person` cuando se encare.
- **No existe ningún flujo de alta de `Person` vía API.** La única forma de crear una persona con username/password hoy es insertar directo por SQL o `EntityManager` (así es como se prueban login/refresh/logout en los tests). Esto no estaba en el alcance de esta spec, pero es el gap más grande para que el sistema de auth sea usable de punta a punta fuera de un entorno de test. Ya tiene spec propia: `Gestión de personas/Spec - Gestión de personas.md`.

**Nota aparte — no es deuda, ya está resuelto:** durante la implementación aparecieron dos problemas de infraestructura preexistentes (no introducidos por esta spec, solo nunca antes ejercitados): Lombok fallaba en silencio bajo JDK 23 (el build ahora fija JDK 21 vía `maven-toolchains-plugin` + `~/.m2/toolchains.xml`), y `application.properties` de test reemplazaba entero al de main en vez de combinarse (se pasó a perfil `test` con `application-test.properties` + `@ActiveProfiles`). Ambos quedaron corregidos y verificados, no son deuda pendiente.
