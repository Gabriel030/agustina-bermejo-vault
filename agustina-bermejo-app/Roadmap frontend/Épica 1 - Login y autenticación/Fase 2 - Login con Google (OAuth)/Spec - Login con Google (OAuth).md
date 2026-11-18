---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: la que integre la Fase 1 de esta épica
---

# Spec — Login con Google (OAuth)

**Este documento es solo diseño.** Habilita el botón "Continuar con Google" de [[Login]], que en la Fase 1 de esta épica queda deshabilitado con tooltip "Próximamente". Requiere backend nuevo — se documenta ambos lados (backend y frontend) porque no se puede completar solo del lado cliente.

## Contexto verificado antes de diseñar

- `entity/AuthProvider.java` ya define `LOCAL` y `GOOGLE` como valores del enum, y `Person.authProvider` ya existe como campo (default `LOCAL`) — pero es **solo el valor reservado**: grep exhaustivo sobre `GOOGLE`/`google` en todo `backend/src/main/java` no encuentra ningún controller, servicio, o configuración que lo use. Cero implementación real detrás del placeholder.
- `AuthService.login` (línea ~94) ya rechaza el login local si `person.getAuthProvider() != AuthProvider.LOCAL` — es decir, el modelo ya previó que una `Person` con `authProvider = GOOGLE` no debería poder loguearse con `username`/`password`. Esta spec construye el camino que sí le permite entrar.
- No hay ninguna dependencia de OAuth (`spring-boot-starter-oauth2-client` o similar) en `pom.xml` — hay que agregarla.

## Decisiones a tomar con el dueño del producto antes de implementar

1. **¿Google Sign-In es solo para Alumnos, o para cualquier rol?** El mockup lo muestra en la pantalla de Login genérica (antes de saber el rol), así que aplicaría a todos — pero el alta de un `Person` con email institucional de Google puede no existir para todos los roles (un Alumno se auto-registra distinto que un Docente/Preceptor dado de alta por Administrativo). **Bloqueante — no arrancar la implementación sin esta respuesta.**
2. **¿Qué pasa si el email de la cuenta de Google no coincide con ningún `Person` existente?** Dos caminos posibles: (a) rechazar con un mensaje claro ("no encontramos una cuenta con ese email, contactá a la institución"), o (b) auto-registrar como Alumno nuevo. La opción (b) tiene implicancias de negocio serias (¿con qué carrera lo inscribe? ¿queda en estado "prospecto"?) que exceden esta spec — **se recomienda (a) para la v1**, dejando el auto-registro como una spec futura si se pide explícitamente.
3. **¿Se linkea la cuenta de Google a un `Person` LOCAL existente, o son exclusiventes?** Ej.: un Alumno que ya tiene usuario/contraseña, ¿puede además loguearse con Google después? Se recomienda que **no** en la v1 — mantener `authProvider` como valor único y estable por persona, evitando la complejidad de "cuentas vinculadas" sin que se haya pedido.

## Diseño técnico (asumiendo las decisiones de arriba resueltas a favor de las opciones recomendadas)

### Backend

- Dependencia nueva en `pom.xml`: `spring-boot-starter-oauth2-client`.
- Config nueva `spring.security.oauth2.client.registration.google.client-id`/`client-secret` (variables de entorno, nunca hardcodeadas — mismo criterio que `CORS_ALLOWED_ORIGINS` de la spec de hardening).
- Endpoint nuevo `POST /auth/google` que recibe el `idToken` que Google le da al frontend tras el consentimiento, lo valida contra la librería de verificación de Google (`google-api-client` o la validación JWKS estándar), extrae el email verificado, busca un `Person` por ese email con `authProvider = GOOGLE`. Si existe → emite `AuthTokens` igual que `AuthService.login` (mismo `AuthResponse`). Si no existe → 404 con mensaje claro (decisión 2, opción a).
- **No se reusa `POST /auth/login`** — es un endpoint nuevo porque el contrato de entrada es distinto (`idToken` de Google, no `username`/`password`) y mezclar ambos casos en un mismo método degradaría la legibilidad de `AuthService.login`, que ya tiene lógica de lockout/rate-limit específica del flujo local.
- Nueva excepción `GoogleAccountNotLinkedException` (404), agregada a `GlobalExceptionHandler`.
- Rate limiting: mismo criterio que `/auth/login` (`LoginRateLimiter`), reusando el bucket existente por IP o creando uno propio si el volumen esperado difiere — a definir en la implementación, no bloqueante.

### Frontend

- Librería `@react-oauth/google` (o el flujo manual de Google Identity Services, a decidir en la implementación — cualquiera de las dos cumple).
- El botón "Continuar con Google" de `Login.jsx` (Fase 1 de esta épica) deja de estar deshabilitado, dispara el flujo de consentimiento de Google, obtiene el `idToken`, y llama `POST /auth/google` con ese token vía `apiFetch`.
- Éxito → mismo camino que el login local: guarda tokens, llama `GET /me`, redirige por rol.
- Error 404 (`GoogleAccountNotLinkedException`) → mensaje visible: "No encontramos una cuenta con ese email en la institución."

## Alcance

- Endpoint `POST /auth/google` + validación de `idToken` + excepción nueva.
- Botón de Google habilitado en `Login.jsx`, con los 3 estados (éxito, cuenta no encontrada, error de red/Google caído).

**Explícitamente fuera de esta fase:**
- Auto-registro de cuentas nuevas vía Google (decisión 2, opción b) — no se implementa salvo pedido explícito posterior.
- Vinculación de una cuenta LOCAL existente a Google (decisión 3) — no se implementa.

## Verificación (cuando se implemente)

- Login con una cuenta de Google cuyo email coincide con un `Person` `authProvider=GOOGLE` existente → entra normalmente, mismo `AuthResponse` que el login local.
- Login con una cuenta de Google sin `Person` asociado → 404 con mensaje claro, no un error genérico 500.
- Un `Person` `authProvider=LOCAL` no puede loguearse con Google (mismo email) salvo que la decisión 3 se revierta explícitamente — documentar el comportamiento exacto una vez decidido.
- Rate limiting de `/auth/google` probado igual que el de `/auth/login` en la spec de hardening.
