---
proyecto: agustina-bermejo-app
tipo: spec (funcional + técnica en una nota)
estado: borrador para revisión de Gabriel (14-nov-2026); bloqueada por las preguntas de la sección 14
fecha: 2026-11-14
esfuerzo: M
prioridad: P2
---

# Doble factor de autenticación (TOTP) para Director, Administrativo y dueño

Índice: [[Indice]]. Relacionadas: [[Análisis - Seguridad de endpoints, roles y errores (8-nov)]], [[Épica 24 - Resiliencia, errores y seguridad]], [[Épica 1 - Login y autenticación]].

## Paso previo obligatorio

`ux-advisor` + mockup aprobado por Gabriel (Artifact) de: pantalla de activación (QR y códigos de recuperación), paso de código en el login y pantalla de recuperación. El login es crítico: un mal flujo bloquea a todo el personal.

---

# Parte A — Funcional

## 1. Problema

Las cuentas con más poder (Director: aprueba, corrige notas, reabre cierres; Administrativo: personal, constancias, facturación cuando esté ON; dueño de la plataforma: enciende módulos) se protegen solo con contraseña o Google. No hay autenticación en dos pasos (inventario 5, ítem 7). Una contraseña filtrada da acceso a datos de alumnos, notas y dinero.

## 2. Usuarios

Obligatorio (configurable) para: Director, Administrativo y `platform_admin`. Opcional para Preceptor y Docente. Alumno: no en esta spec.

## 3. Flujo

**Activación** (desde Mi perfil, o forzada en el primer login si el instituto lo exige):
1. La persona elige "Activar verificación en dos pasos".
2. Pide la contraseña actual (reautenticación) y ve un QR y la clave en texto para una app autenticadora (TOTP estándar, 6 dígitos, 30 segundos).
3. Ingresa el primer código para confirmar. Recién ahí queda activo.
4. Ve **10 códigos de recuperación** de un solo uso, una única vez, con aviso de guardarlos.

**Login con 2FA:**
1. Ingresa usuario y contraseña (o Google).
2. Si tiene 2FA, la respuesta no entrega sesión: pide el código.
3. Ingresa el código de 6 dígitos (o uno de recuperación) y recibe la sesión normal. Puede marcar "confiar en este dispositivo por 30 días" (opcional, ver preguntas).
4. Después, el renovado de sesión no vuelve a pedir el código durante la vida de la sesión (7 días hoy).

**Recuperación:** con un código de recuperación; si perdió todo, otro administrador reinicia el 2FA con motivo (Director reinicia al Administrativo; el dueño reinicia al Director). Queda auditado y se avisa por correo a la persona.

**Selector de rol:** el 2FA es de la persona, no del rol: si alguien tiene Director y Docente, se valida una vez al entrar y luego puede cambiar de rol sin repetir el código.

## 4. Alcance mínimo vs completo

- **Mínimo:** TOTP, códigos de recuperación, activación voluntaria, obligatoriedad configurable para Director/Administrativo/dueño, reinicio por otro administrador, auditoría.
- **Completo:** dispositivos de confianza, llaves de seguridad (WebAuthn/passkeys), SMS (no recomendado), reautenticación para acciones sensibles (corregir nota, anular egreso), 2FA para alumno opcional.

## 5. Criterios de aceptación

- Dada una persona con 2FA activo, cuando ingresa usuario y contraseña correctos, entonces no recibe tokens hasta enviar un código válido.
- Dado un código TOTP reutilizado dentro de su ventana, entonces se rechaza (un código sirve una sola vez).
- Dado un código de recuperación usado, entonces no sirve de nuevo.
- Dado un Director obligado y sin 2FA, cuando entra, entonces es llevado a activarlo antes de ver nada más.
- Dados 5 códigos erróneos seguidos, entonces la cuenta se bloquea temporalmente (reusando el bloqueo existente `failedLoginAttempts`/`lockedUntil`).
- Dado un reinicio de 2FA por un administrador, entonces el secreto anterior deja de valer, las sesiones activas se cierran y queda registro en auditoría con quién y por qué.
- Dado un inicio de sesión con Google de un Director obligado, entonces también pide el código (ver pregunta 2).
- El código de activación nunca se muestra después de la confirmación; los códigos de recuperación tampoco.

## 6. Fuera de alcance

SMS y llamadas, WebAuthn (completo), 2FA para alumnos, recuperación por correo sin intervención de otro administrador (debilita el factor).

---

# Parte B — Técnica

## 7. Contexto verificado (`origin/develop` 536254ea0)

- **Login:** `identity/controller/AuthController.java` `POST /auth/login` responde con `withRefreshCookie(HttpStatus.OK, tokens)`: el access token va en el cuerpo (`AuthResponse(accessToken, refreshToken, expiresIn)`) y el refresh viaja en cookie. `POST /auth/google` y `POST /auth/google/register`, `POST /auth/refresh`, `POST /auth/logout`.
- **Cookie:** `identity/infrastructure/RefreshCookieSession.java`: `HttpOnly`, `Secure`, `SameSite=Strict`, ruta `/api/auth`, duración `jwt.refresh-token-expiration-days` (7 días); al renovar exige la cabecera `X-Requested-With: fetch` y un `Origin` permitido (defensa CSRF). El front envía `credentials: 'include'` y esa cabecera (`frontend/src/api/client.js:102-103`) y renueva con un único vuelo (`refreshInFlight`, `:142-151`).
- **JWT:** `JwtService.java:49-56`: lleva `roles` (todos los de la persona) y `tokenVersion`; access de 15 minutos (`jwt.access-token-expiration-minutes=15`). `tokenVersion` permite invalidar sesiones.
- **Selector de rol:** vive solo en el front (`/elegir-rol`, `RoleSwitcher`, preferencia recordada); el token no lleva "rol activo". Por eso el 2FA se modela por persona.
- **Bloqueo:** `Person.failedLoginAttempts` y `lockedUntil`; `LoginRateLimiter` (10 intentos de login); `GoogleCircuit`/`GoogleIdTokenService` para Google.
- **Sesiones activas:** pantalla en Mi perfil con cierre de otras sesiones; verificación de acceso con `AccountAccessStateCache` (30 s).
- **Auditoría:** `audit_log` (V243, V246) con CHECK de acciones y entidades; las acciones nuevas requieren migración.
- **Dependencias:** zxing está en el `pom.xml` (QR); no hay biblioteca TOTP. TOTP (RFC 6238) se puede implementar con HMAC-SHA1 del JDK, o con una biblioteca; a decidir en el primer paquete.
- **Cifrado de secretos:** existe `JwtSecretPolicy` como precedente de política sobre secretos; no verificado que haya cifrado de campos en base.

## 8. Decisiones

| # | Decisión | Motivo |
|---|---|---|
| F1 | El login pasa a dos pasos: `POST /auth/login` devuelve `{ mfaRequired: true, challengeToken }` si la persona tiene 2FA activo, y `POST /auth/mfa/verify` entrega la sesión | El reto no es una sesión: no se emite refresh cookie ni access token antes del segundo paso |
| F2 | `challengeToken` es un JWT corto (5 minutos) con claim `purpose=mfa` que **no** autoriza ninguna API (el filtro lo rechaza) | Evita que el paso intermedio se use como sesión |
| F3 | La cookie de refresh se emite solo al completar el segundo factor; renovar no vuelve a pedirlo mientras viva la familia de refresh | El segundo factor se prueba al abrir sesión, no a los 15 minutos; la cookie sigue siendo HttpOnly/Strict |
| F4 | Un claim `mfa=true` viaja en el access token y se hereda en cada renovación; las acciones sensibles futuras pueden exigirlo | Preparar reautenticación sin implementarla ahora |
| F5 | Secreto TOTP cifrado en base (AES-GCM, clave de entorno), nunca en texto plano ni en logs | Un volcado de base no debe entregar el factor |
| F6 | Códigos de recuperación guardados como hash (como contraseñas), de un solo uso | Si se filtra la base, no sirven |
| F7 | Un código TOTP ya usado en su ventana se guarda (último paso aceptado) y se rechaza su reuso | Evita repetición |
| F8 | Reiniciar 2FA incrementa `tokenVersion` (cierra sesiones activas) y lo audita | Ya existe el mecanismo de invalidación |
| F9 | Política por instituto: `OPTIONAL` o `REQUIRED_FOR_STAFF` (Director, Administrativo), y el dueño siempre obligado | Permite desplegar gradualmente |

**Patrón:** *State* explícito del proceso de autenticación (`PASSWORD_VERIFIED` a `MFA_VERIFIED`) con un *Strategy* para el segundo factor (`SecondFactorVerifier`: `TotpVerifier` hoy, `RecoveryCodeVerifier` y a futuro WebAuthn). El caso de uso `LoginUseCase` existente no se modifica por herencia: se agrega un caso de uso `VerifySecondFactorUseCase` (regla del repo: un caso de uso nunca llama a otro; el especialista compartido es el que emite los tokens).

## 9. Modelo de datos y endpoints

Migración nueva (tras el último Flyway de `origin/develop` y `origin/master`, hoy V246):

```
person_second_factor(person_id pk/fk, secret_encrypted, enabled_at, last_used_step,
                     failed_attempts, locked_until)
second_factor_recovery_code(id, person_id, code_hash, used_at)
```
Más: relajar el CHECK de acciones de `audit_log` (`MFA_ENABLED`, `MFA_RESET`, `MFA_RECOVERY_USED`) y, si corresponde, un campo de política en los ajustes del instituto.

```
POST /me/mfa/setup            (reautenticación con contraseña) devuelve secreto y URI otpauth
POST /me/mfa/confirm          primer código; devuelve los 10 códigos de recuperación (una vez)
POST /auth/mfa/verify         {challengeToken, code | recoveryCode} devuelve sesión + cookie
POST /me/mfa/disable          contraseña + código (solo si la política lo permite)
POST /people/{id}/mfa/reset   DIRECTOR (a Administrativo/Preceptor/Docente), PLATFORM_ADMIN (a Director); motivo obligatorio
```

`/auth/login` y `/auth/google` cambian su respuesta posible: `AuthResponse` más un tipo `MfaChallengeResponse`. Es un **cambio de contrato**: el front y los contratos OpenAPI/Karate/Bruno deben actualizarse en el mismo PR (etiqueta `contract-break-approved` a criterio de Gabriel, ver memoria de proceso).

Frontend: pasos nuevos en el flujo de login, pantalla de activación en Mi perfil, y aviso de "Activá la verificación" para obligados. El `apiFetch` no cambia: el reto es una respuesta del login, no un 401.

## 10. Seguridad

- Reautenticación con contraseña para activar, desactivar y regenerar códigos.
- Límite de intentos del segundo factor por persona y por IP (reusar `LoginRateLimiter`), con bloqueo temporal.
- Comparación en tiempo constante y tolerancia de una ventana de reloj (±1 paso).
- El QR se genera en el servidor con zxing y se envía una sola vez, o en el cliente a partir de la URI; no se loguea.
- Auditoría de activación, uso de recuperación y reinicio; aviso por correo ante cada cambio.
- Google: la identidad de Google ya puede tener su propio 2FA, pero el control sobre ese factor no es del instituto; ver pregunta 2.
- Riesgo: bloqueo masivo del personal si se activa la obligatoriedad sin canal de rescate. Mitigación: reinicio por otro administrador y despliegue gradual por política.
- Sesiones existentes al activar la obligatoriedad: se invalidan con `tokenVersion` en el siguiente login, no a los 15 minutos de golpe.

## 11. Rendimiento

El segundo factor suma una verificación HMAC y una lectura por persona: despreciable (menos de 5 ms). El login conserva su límite de tasa. Sin impacto en renovaciones.

## 12. Cómo se prueba

- `loginWithMfaReturnsChallengeNotTokens`, `challengeTokenCannotCallApis`, `validTotpIssuesSessionAndRefreshCookie`, `reusedTotpStepIsRejected`, `recoveryCodeWorksOnce`, `fiveWrongCodesLockAccount`, `resetByAdministratorRevokesSessions`, `requiredPolicyForcesActivationBeforeAnyPage`, `googleLoginAlsoRequiresSecondFactorForRequiredRoles`, `refreshDoesNotRequireCodeAgain`, `roleSwitchDoesNotRepeatCode`, `secretIsNeverReturnedAfterConfirmation`, `plainSecretNeverInLogsOrDatabase`.
- Tests de contrato actualizados (login con dos respuestas posibles).
- Front: flujo completo de activación, de login con código y de recuperación.
- Prueba manual con dos apps autenticadoras reales.

## 13. Esfuerzo y prioridad

**Esfuerzo: M** (backend M, front M, contratos y pruebas). **Prioridad P2:** protege las cuentas críticas ante la salida a producción con datos reales; el informe de mercado no lo lista como esperado de los proveedores argentinos (no es diferencial visible), así que no sube a P1, pero el riesgo de seguridad es real y los accesos del Director permiten corregir notas y reabrir cierres. Conviene antes de la primera semana con datos reales si la política de seguridad del instituto lo pide.

## 14. Preguntas abiertas

| Pregunta | Recomendación |
|---|---|
| ¿Es obligatorio para Director/Administrativo desde el día uno? | Opcional con aviso al principio y obligatorio al mes; el dueño siempre |
| ¿Se exige también con Google? | Sí para los roles obligados, porque el instituto no controla el factor de la cuenta de Google |
| ¿"Confiar en este dispositivo" 30 días? | No en el mínimo; sumarlo si los directores se quejan |
| ¿Quién reinicia al dueño? | Nadie por la app: procedimiento manual documentado en el runbook |
| ¿Biblioteca TOTP o implementación propia? | Biblioteca estándar auditada si la licencia lo permite; verificar en el primer paquete |
| ¿Cifrado del secreto con clave de entorno? | Sí; definir rotación en el runbook de despliegue |
