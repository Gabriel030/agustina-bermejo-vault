---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: implementada
---

# Spec técnica — Recuperar contraseña

[[Spec funcional - Recuperar contraseña]]

> Nota: esta spec pasó por dos rediseños de UI antes de cerrar la fase.
> Primero, un solo endpoint `resetPassword(email, code, newPassword)` se
> reemplazó por el flujo de dos pasos (`verifyResetCode` +
> `resetPassword(exchangeToken, newPassword)`) descripto acá. Después, la
> UI de ese primer paso — pedida inicialmente como dos pantallas separadas
> (pedir email, y una pantalla nueva para el código) — se aplanó a **una
> sola pantalla** que va mostrando el código progresivamente en el mismo
> lugar (mismo componente React, sin navegación): pedís el email, y la
> MISMA pantalla pasa a mostrar el mensaje de éxito + el campo de código +
> el cronómetro de reenvío. Recién al verificar el código correctamente se
> pasa a la pantalla de elegir la contraseña (ese sí es un cambio de vista
> real, confirmado por el usuario). El backend (dos endpoints,
> `verifyResetCode`/`resetPassword`) no cambió con este segundo rediseño —
> solo cambió cómo el frontend organiza esos dos pasos visualmente.
> También se encontró y corrigió, en la misma vuelta, un problema de
> contraste real en el token de color `--accent` (ver Decisión 12).

## Contexto verificado

- `AuthService.requestPasswordReset(email)` ya existía y ya era
  anti-enumeración. Generaba un token random de 32 bytes pensado para un
  link; el envío real no existía (`log.info` con el token en texto plano).
- `AuthService.resetPassword(rawToken, newPassword)` validaba la política de
  password antes de tocar el token, buscaba por hash global
  (`findByTokenHash`), y si matcheaba actualizaba el password.
- `PasswordResetToken`: `person`, `tokenHash` (`unique=true`), `expiresAt`,
  `used`, `createdAt`. Sin campo de intentos — no hacía falta con un token de
  32 bytes no fuerza-bruteable.
- `AuthService.login` (`AuthService.java:98`, antes del cambio) rechazaba el
  intento si `person.getPassword() == null` **o** `person.getAuthProvider()
  != AuthProvider.LOCAL` — esta segunda condición le impedía a una cuenta de
  alta Google loguearse con usuario/contraseña aunque tuviera una seteada.
- `AuthService.loginWithGoogle` ya NO dependía de `authProvider` para nada —
  confirmaba que el modelo ya venía siendo asimétrico entre los dos caminos
  de login.
- No existía `EmailService` ni dependencia de mail en el proyecto.
- `notification/NotificationChannel.java`/`InAppNotificationChannel.java`:
  el patrón `DomainNotificationEvent` + `NotificationChannel` está diseñado
  para eventos de dominio con destinatario ya resuelto/autenticado — un
  código de recuperación se manda a alguien sin sesión, es un email
  transaccional puntual. Se descartó reusar ese patrón; se resolvió con un
  `EmailService` propio.
- No había ningún test (unitario ni Karate) cubriendo
  `requestPasswordReset`/`resetPassword`.
- `Institution` (entidad) no tiene campo de logo — solo `name`. El email usa
  el nombre en texto, no un logo embebido (ver Decisiones).

## Decisiones tomadas

1. **Código numérico de 6 dígitos en vez de token de link** — evita la
   fricción de que un link de email abra el navegador del sistema en vez de
   la PWA instalada. `SecureRandom.nextInt(1_000_000)`, formateado a 6
   dígitos (`"%06d"`), hasheado con `TokenHashUtil.sha256Hex` antes de
   persistir.
2. **Flujo en dos pasos, con un token de intercambio en el medio** (cambio
   de diseño pedido explícitamente por el usuario, ver nota al principio).
   En vez de un solo `resetPassword(email, code, newPassword)`:
   - `verifyResetCode(email, code)` — verifica el código contra el
     `PasswordResetToken` vigente de esa persona. Si es correcto, genera un
     **token de intercambio** nuevo (32 bytes random, mismo generador que
     usa `refreshToken`), lo hashea y lo guarda en dos columnas nuevas de la
     misma fila (`exchangeTokenHash`, `exchangeExpiresAt`, vencimiento de 5
     minutos), marca el código (`used=true`) y devuelve el token de
     intercambio en crudo al caller.
   - `resetPassword(exchangeToken, newPassword)` — ya no recibe `email` ni
     `code`. Busca la fila por `exchangeTokenHash` + `exchangeExpiresAt >
     now`, cambia la contraseña, y limpia `exchangeTokenHash = null` (en vez
     de otro booleano) para que el mismo intercambio no sirva dos veces.

   Por qué separar en dos: la pantalla 2 (elegir contraseña) deja de
   necesitar el código o el email — solo el token de intercambio, que viaja
   en memoria de React entre las dos pantallas, nunca en la URL. Esto es lo
   que permite que la pantalla de código tenga su propio cronómetro de
   reenvío sin arrastrar campos de más, y que la pantalla de contraseña sea
   mínima (dos campos, nada de contexto previo visible).
3. **El email tampoco se vuelve a pedir en la pantalla de código** — viaje
   por `location.state` de React Router desde `ForgotPassword.jsx` (o desde
   el propio `ResetPassword.jsx` al reenviar). Si alguien llega directo a
   `/restablecer-contrasena` sin ese estado (recarga de página, link
   compartido), se redirige a `/olvide-mi-contrasena` — no hay forma de
   completar el flujo sin saber a qué email corresponde el código, y
   pedirlo de nuevo ahí sería la misma fricción que se quiso evitar.
4. **Vencimiento del código: 15 minutos. Vencimiento del token de
   intercambio: 5 minutos** — el intercambio es de uso inmediato (se genera
   y se consume en la misma sesión de un par de minutos, mientras la persona
   ya está mirando el formulario de contraseña nueva), no necesita la misma
   ventana que el código (que puede tardar en llegar por email).
5. **Límite de intentos: 5 por código**, campo `attempts` (`int`, default
   0) en `PasswordResetToken`. Al llegar a 5 el código se marca `used=true`
   igual que si se hubiera consumido con éxito.
6. **Bug real encontrado en verificación manual, no solo en tests**: sin
   `@Transactional(noRollbackFor = InvalidPasswordResetTokenException.class)`
   en `verifyResetCode`, el incremento de `attempts` se PERDÍA — Spring
   revierte toda la transacción (incluido el `save()` del intento fallido)
   al propagar una excepción unchecked, aunque esa excepción se haya lanzado
   después de guardar. Los tests de integración (`PasswordResetTest`) NO
   detectaron esto porque corren dentro de la misma transacción del test
   (`@Transactional` a nivel de clase) sin commit real de por medio — exacto
   el mismo patrón de falso positivo que ya documenta
   `docs/context/testing.md` para otro caso. Se encontró probando el
   endpoint real con `curl` contra Postgres real y confirmando con una query
   directa que `attempts` seguía en 0. Fix: `noRollbackFor` en
   `verifyResetCode`.
7. **`login()` deja de rechazar por `authProvider != LOCAL`** — queda solo
   `person.getPassword() == null` como gate. `authProvider` sigue existiendo
   como dato de alta original, pero deja de leerse en el camino de login
   local. Verificado a mano: una `Person` de alta Google sin password que
   pasa por este flujo termina pudiendo loguearse con usuario/contraseña Y
   con el botón de Google, indistintamente.
8. **Política de contraseña: se agrega requisito de mayúscula** (pedido
   explícito del usuario, además de letra+dígito que ya existía). Config
   nueva `auth.password.require-uppercase=true`, independiente del flag
   existente `auth.password.require-letter-and-digit` — mismo criterio de
   "configurable, no hardcodeada" que ya regía la política. Esto es un
   cambio **global** (`AuthService.validarPoliticaDePassword` es compartido
   por `RegistrationService`), no solo de este flujo — se decidió así porque
   tener una política más laxa en Registrarse que en el reset de contraseña
   sería inconsistente y confuso, y la spec funcional ya establecía "mismas
   reglas que el registro". Se actualizó también la validación de cliente y
   el texto de ayuda en `Registrarse.jsx`. Esto rompió varios tests
   existentes que usaban contraseñas de prueba sin mayúscula (`"nueva123"`,
   etc.) — se corrigieron todos a variantes con mayúscula (`"Nueva123"`).
9. **`EmailService` — Facade sobre `JavaMailSender`** (Spring Mail,
   `spring-boot-starter-mail`, SMTP relay de Brevo). Interfaz mínima
   (`sendPasswordResetCode(Person, String)`), sin motor de templates
   (HTML inline en `BrevoEmailService`, tablas para compatibilidad con
   clientes de email). `BrevoEmailService` queda anotado `@Profile("!test")`
   y se agrega un `NoOpEmailService` `@Profile("test")` en
   `src/test/java` — sin esto, la suite completa (que llama
   `requestPasswordReset` desde varios flujos: `StudentService`,
   `StaffService`, `ProspectService`) intentaría una conexión SMTP real
   contra Brevo en cada test, lento y dependiente de red.
10. **Se saca el `log.info(...rawToken...)`** original — se reemplaza por
    un log sin el valor del código.
11. **Migraciones**: `V40__password_reset_token_code_and_attempts.sql`
    (dropea `uk_password_reset_token_hash`, agrega `attempts`);
    `V41__password_reset_token_exchange.sql` (agrega
    `exchange_token_hash`, `exchange_expires_at`, ambas nullable).
12. **Fix de contraste, primer intento (insuficiente por sí solo)**: bajar
    `--accent`/`--accent-2` en `theme/tokens.css` de `oklch(62%
    ...)`/`oklch(64% ...)` a `oklch(46% ...)`/`oklch(48% ...)`. Necesario
    pero no alcanzaba — ver Decisión 14, la causa real era otra.
13. **UI del paso 1 aplanada a una sola pantalla** (pedido explícito del
    usuario tras ver el flujo armado: "no sé por qué está en dos
    pantallas, tiene que ser más corto"). Se elimina `ResetPassword.jsx`
    y la ruta `/restablecer-contrasena` — todo el paso de
    email+código vive en `ForgotPassword.jsx` con estado local
    (`codigoPedido`, `resetToken`), sin ningún `navigate`/`Link` entre
    pedir el email y verificar el código. La pantalla de contraseña sigue
    siendo un cambio de vista real (otro componente, `NuevaPasswordForm`,
    renderizado condicionalmente en el mismo archivo) porque el usuario
    confirmó que ese salto sí tiene sentido como pantalla aparte.
14. **Causa real del contraste — no era el valor del token, era el mapeo
    de Tailwind**: después del fix de la Decisión 12, el usuario mandó una
    segunda captura mostrando el mismo problema sin cambios. La causa real
    (`index.css:29`): `--color-accent: var(--accent-soft)` — shadcn/ui
    reserva el nombre semántico `accent`/`bg-accent`/`text-accent` para el
    fondo pálido de estados hover (mapeado a `--accent-soft`, ~93% de
    lightness), **no** para el acento de marca. Los 8 usos de la clase
    Tailwind `text-accent` en Login/Registrarse/ForgotPassword nunca
    leyeron el token `--accent` que se ajustó en la Decisión 12 — leían
    `--accent-soft`, que sigue siendo pálido a propósito (es el que usan
    los estados hover pálidos de los componentes shadcn). El
    `hover:text-accent-2` de esos mismos links sí apuntaba correctamente
    al token de marca (por eso al pasar el mouse el link se veía bien,
    solo el estado de reposo era ilegible). Fix real: se agrega un token
    nuevo, no reservado por shadcn, `--color-brand: var(--accent)` en
    `index.css`, y se reemplaza `text-accent` por `text-brand` en los 8
    usos (Login, Registrarse, ForgotPassword) — sin tocar `--color-accent`
    (lo siguen usando `command.jsx`/`select.jsx` para su hover pálido
    legítimo) ni los gradientes de los botones (`from-accent to-accent-2`,
    que sí buscan ese tono más pálido como punto de partida del gradiente,
    es un uso distinto y correcto). Regla para el futuro: cualquier texto
    que necesite el color de marca tiene que usar `text-brand`, nunca
    `text-accent` — la clase `text-accent` da texto casi invisible sobre
    fondo claro por este shadowing con shadcn.
15. **El bug de la Decisión 14 era app-wide, no solo de esta feature** —
    pedido explícito del usuario ("fijate en todas las pantallas si hay
    botones con esos colores que no se veían en ningún lado"). Grep de
    todo `src/**/*.jsx` por clases Tailwind `bg-`/`text-`/`border-`/`ring-`/
    `from-`/`to-accent` (sin sufijo `-2`/`-soft`/`-foreground`) encontró
    ~50 usos afectados en 28 archivos — el más notorio: **todos los
    botones/gradientes de marca del sistema** (`bg-gradient-to-br
    from-accent to-accent-2`, definido una sola vez en
    `components/ui/button.jsx` y repetido a mano en Login, Registrarse,
    Stepper, Sidebar, MobileMenu, tabs de Alumno, InscripcionWizard, etc.)
    arrancaban el degradé en el mismo pálido `--accent-soft` en vez del
    azul de marca — confirmado con `getComputedStyle(...).backgroundImage`
    en el botón real de Login: `linear-gradient(..., oklch(0.93 0.045 225)
    0%, oklch(0.48 0.15 292) 100%)` antes del fix. También afectaba: el
    puntito de "no leída" de `NotificationBell`, el dot de
    `StatusPill`/`COLOR_DOT.accent`, el chip activo "Justificada" en
    `DocenteTomarAsistencia` (texto blanco sobre fondo pálido, invisible —
    mismo patrón que el bug original), la leyenda "Parcial" del
    calendario de `CalendarioConfiguracion`, el spinner de `CargaInicial`,
    el anillo de foco de `Buscador`, y los bordes de tarjeta seleccionada
    en `InscripcionMaterias`/`InscripcionWizard`. Fix: reemplazo mecánico
    (`perl`, con negative lookahead para no tocar `-2`/`-soft`/
    `-foreground`) de la clase bare `-accent` por `-brand` en todos los
    `.jsx` de `src/`, **excepto** `components/ui/command.jsx` y
    `components/ui/select.jsx` — esos dos sí quieren el hover pálido de
    shadcn (`data-[selected=true]:bg-accent`), es el uso legítimo del
    nombre reservado. Las referencias a `var(--accent)` directas en CSS
    inline (`MeshBackground.jsx`, un par de `style={{...}}` en
    `DocenteTomarAsistencia.jsx`) no estaban afectadas — solo la clase
    Tailwind generada pasa por el `--color-accent` shadowed, la variable
    CSS cruda no.

## Patrones de implementación

- **Facade** (GoF, estructural) para `EmailService`: encapsula
  `JavaMailSender` + MIME + HTML detrás de un método de vocabulario de
  dominio. `AuthService` no sabe nada de SMTP/MIME.
- Se descartó **Strategy** para un futuro canal SMS — sin una segunda
  implementación real hoy, sería abstracción especulativa.
- El token de intercambio no es un patrón nuevo — es el mismo mecanismo que
  `RefreshToken`/`PasswordResetToken` ya usan (random + hash + expiración),
  aplicado a un propósito distinto (probar que un paso previo ya se cumplió,
  no autenticar una sesión).

## Diseño técnico

### Backend

**Config** (`application.properties`):
```properties
auth.password-reset-code-expiration-minutes=15
auth.password-reset-code-max-attempts=5
auth.password-reset-exchange-token-expiration-minutes=5
auth.password.require-uppercase=true
spring.mail.host=smtp-relay.brevo.com
spring.mail.port=587
spring.mail.username=${BREVO_SMTP_USERNAME:}
spring.mail.password=${BREVO_SMTP_KEY:}
spring.mail.properties.mail.smtp.auth=true
spring.mail.properties.mail.smtp.starttls.enable=true
app.mail.from-address=${MAIL_FROM_ADDRESS:no-reply@example.com}
```

**`PasswordResetToken`**: `attempts` (Integer, default 0),
`exchangeTokenHash` (String, nullable), `exchangeExpiresAt` (LocalDateTime,
nullable).

**`PasswordResetTokenRepository`**:
`findFirstByPersonAndUsedFalseAndExpiresAtAfterOrderByCreatedAtDesc(Person,
LocalDateTime)` (para verificar el código) y
`findByExchangeTokenHashAndExchangeExpiresAtAfter(String, LocalDateTime)`
(para el paso de cambiar la contraseña).

**`AuthService`**:
- `requestPasswordReset(email)`: sin cambios de forma, genera el código de
  6 dígitos y llama `emailService.sendPasswordResetCode`.
- `verifyResetCode(email, code)` → `String` (el token de intercambio en
  crudo). `@Transactional(noRollbackFor =
  InvalidPasswordResetTokenException.class)` — imprescindible, ver Decisión
  6.
- `resetPassword(exchangeToken, newPassword)` → `void`. `@Transactional`
  simple (no necesita `noRollbackFor`: si el token no existe, tira antes de
  escribir nada).
- `login()`: sin la condición de `authProvider`.
- `validarPoliticaDePassword`: suma el chequeo de mayúscula.

**`EmailService`** (`service/EmailService.java`, interfaz) +
`BrevoEmailService` (`@Service @Profile("!test")`) +
`NoOpEmailService` (test, `@Service @Profile("test")`).

**`AuthController`**: `POST /auth/verify-reset-code`
(`VerifyResetCodeRequest(email, code)` → `VerifyResetCodeResponse(resetToken)`,
reusa el bucket `tryConsumeForgotPassword` del rate limiter) y
`POST /auth/reset-password` (`ResetPasswordRequest(resetToken, newPassword)`,
204).

**`pom.xml`**: `spring-boot-starter-mail`.

### Frontend

- `ForgotPassword.jsx` (un solo archivo, dos componentes — ver Decisión
  13): tres estados locales encadenados sin navegación entre los dos
  primeros:
  1. **Pedir email** (`codigoPedido=false`): formulario de un campo.
  2. **Verificar código** (`codigoPedido=true`, `resetToken=null`): la
     MISMA pantalla, mismo componente, ahora muestra "Te mandamos un
     código a {email}" (subtítulo dinámico vía `InstitutionBrand`), el
     mensaje de éxito, un input numérico de 6 dígitos, y un botón
     "Reenviar código" deshabilitado con cuenta regresiva de 60 segundos
     (`setInterval` en un `useEffect`) que al llegar a 0 se habilita y, al
     click, vuelve a llamar `/auth/forgot-password` con el mismo email
     (ya en estado del componente, no se vuelve a pedir) y reinicia el
     contador. Al verificar el código con éxito
     (`POST /auth/verify-reset-code`), guarda el `resetToken` devuelto.
  3. **Elegir contraseña** (`resetToken` no nulo): acá sí se renderiza un
     componente distinto, `NuevaPasswordForm` — solo dos campos
     (contraseña, repetir), validación de cliente con mayúscula+dígito+8
     caracteres mínimo, `POST /auth/reset-password` con `{resetToken,
     newPassword}`, éxito redirige a `/login` a los 2 segundos.
- `Registrarse.jsx`: validación de cliente y texto de ayuda actualizados a
  "mayúscula y número" (antes "letras y números"), por el cambio global de
  política (Decisión 8).
- Ruta (`AppRouter.jsx`, dentro de `PublicLayout`): una sola,
  `/olvide-mi-contrasena` → `ForgotPassword` (no existe
  `/restablecer-contrasena` — se sacó junto con `ResetPassword.jsx`).

## Observabilidad

- `BrevoEmailService`: log `error` si falla el envío (con `person.getId()`,
  sin el código), log `info` en éxito.
- Sin logging adicional en `verifyResetCode`/`resetPassword` — los intentos
  fallidos quedan auditables vía el campo `attempts` de la tabla.

## Tests

- **`PasswordResetTest`** (integración, Postgres real vía
  `AbstractIntegrationTest`, `@MockBean EmailService`): cubre
  `requestPasswordReset` (con y sin email existente), el flujo feliz
  completo (`verifyResetCode` → `resetPassword` → `login`) para una cuenta
  `LOCAL` y para una cuenta `GOOGLE` sin password previo, código usado,
  código expirado, código incorrecto incrementando `attempts` sin devolver
  token, 5 intentos incorrectos invalidando el código, token de intercambio
  inválido, mismo token de intercambio usado dos veces (falla la segunda),
  y los tres casos de política de password (corta, sin dígito, inválida sin
  consumir el token).
- **`AuthServiceTest`**: reemplaza el test viejo
  `loginSobrePersonaConAuthProviderGoogleRechazaIgual` (asumía la regla que
  se sacó) por `loginSobrePersonaGoogleSinPasswordRechaza` y
  `loginSobrePersonaGoogleConPasswordSeteadaFunciona`.
- **`AuthControllerTest`**: `verifyResetCodeConEmailInexistenteDevuelve401`,
  `resetPasswordConTokenDeIntercambioInvalidoDevuelve401`.
- **`ProspectControllerTest`**: el test existente que ejercitaba
  `resetPassword` con un token armado a mano se actualizó a la firma nueva
  (`verifyResetCode` primero, después `resetPassword` con el token de
  intercambio).
- **Karate** (`karate/auth/forgot-reset-password.feature`, nuevo):
  `forgot-password` con email existente/inexistente (mismo 202 sin body en
  los dos casos), `verify-reset-code` con email inexistente / código
  incorrecto / sin código previo pedido (401 en los tres), `reset-password`
  con token de intercambio inválido (401). El flujo feliz completo no se
  puede cubrir en Karate (el código real solo existe en el email que
  `NoOpEmailService` no manda en el perfil test) — queda cubierto por
  `PasswordResetTest` a nivel de servicio y se verificó a mano contra
  Postgres real (ver Verificación).
- **Frontend** (`ForgotPassword.test.jsx`): al pedir el código, la misma
  pantalla pasa a mostrar el mensaje de éxito + el campo de código sin
  dejar rastro del campo de email; rechaza en cliente un código
  incompleto; muestra el error del backend en un código incorrecto; con
  código válido pasa a la pantalla de contraseña sin dejar rastro del
  input de código; rechaza en cliente una contraseña sin mayúscula; reset
  exitoso muestra el mensaje de éxito; el botón de reenviar arranca
  deshabilitado por la cuenta regresiva. Se agregaron handlers "felices"
  por default para los 3 endpoints en `test/mocks/handlers.js`
  (`forgot-password` 202, `verify-reset-code` 200 con un `resetToken` de
  prueba, `reset-password` 204) — no existían, cada test tenía que armar
  su propio `server.use` incluso para el camino feliz.

## Alcance explícito

**Entró en esta fase:**
- Código OTP de 6 dígitos, flujo en dos pasos con token de intercambio.
- Reenvío de código con cronómetro de 60 segundos.
- Envío real vía Brevo/SMTP.
- Reset universal (cualquier `Person`, sin importar `authProvider`) —
  `login()` deja de gatear por `authProvider`.
- Política de password con mayúscula obligatoria, global (afecta también
  Registrarse).

**Quedó fuera:**
- SMS como canal alternativo.
- Verificación de email en el registro independiente (se evaluó
  explícitamente durante esta fase a pedido del usuario y se decidió NO
  incluirla — cambiaría el flujo de onboarding de Épica 7 y no es gratis
  solo porque ya existe el `EmailService`; queda anotado como spec futura
  si se pide).
- Motor de templates de email genérico reutilizable.
- Endpoint para que soporte/administración reenvíe un código a mano.

## Verificación

Todo lo siguiente se corrió y confirmó, no solo se planeó:

- `./mvnw -q compile` y `./mvnw test` — suite completa 412/416 verde (los 4
  fallos restantes son de `SectionEvaluationConfigServiceTest`, por una
  fecha de test que choca con un feriado seedeado — no relacionado con este
  trabajo, preexistente).
- `KarateSuiteTest#testAuth` — 23/23 escenarios verdes, incluyendo el
  feature nuevo.
- `npx eslint` y `npx vitest run` en frontend — verde.
- **Manual, contra Postgres + backend reales** (perfil `local`, sin
  credenciales de Brevo configuradas — el envío real falla silenciosamente
  como está diseñado, el código se inyectó directo en la tabla vía `psql`
  para poder probar el resto del flujo sin depender del email real):
  1. `POST /auth/forgot-password` con email real → 202, fila nueva en
     `password_reset_token`.
  2. `POST /auth/verify-reset-code` con código incorrecto → 401, **y se
     confirmó con una query directa que `attempts` pasó a 1** (esto fue lo
     que encontró el bug del `noRollbackFor`, arreglado y reverificado).
  3. `POST /auth/verify-reset-code` con código correcto → 200 con
     `resetToken`.
  4. `POST /auth/reset-password` con ese `resetToken` y una contraseña sin
     mayúscula → 400 (política nueva).
  5. Mismo `resetToken` con contraseña válida → 204, y login inmediato con
     la contraseña nueva → 200 con tokens.
  6. Reintento del mismo `resetToken` ya usado → 401 (no reutilizable).
  7. En el browser real, con el diseño final de una sola pantalla: pedir
     email en `/olvide-mi-contrasena` → la MISMA pantalla pasa a mostrar el
     mensaje de éxito + el código + el cronómetro corriendo (sin ningún
     salto de página) → código correcto → pantalla de solo-contraseña (sin
     rastro de email ni código) → éxito → redirect a Login → login con la
     contraseña nueva funcionando. Verificado también visualmente que
     "¿Olvidaste tu contraseña?" y "Registrate" en Login quedaron legibles
     después del fix de contraste del token `--accent`.
