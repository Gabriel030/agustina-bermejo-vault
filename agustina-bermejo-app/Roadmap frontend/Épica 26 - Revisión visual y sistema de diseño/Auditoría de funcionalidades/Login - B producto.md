# Login y accesos — Ángulo B (producto → backend)

Base verificada: `origin/develop`. Pantallas: Login.jsx, ForgotPassword.jsx, Registrarse.jsx, VerificacionEmail.jsx (frontend/src/features/identity/pages).

## Qué hay hoy
- Backend `AuthController` (`/auth`): register, login, google, google/register, refresh, logout, forgot-password, verify-reset-code, reset-password; `GET /verify-email`. Rate limit por IP (`LoginRateLimiter`) en login/registro/recuperación. `LoginAttempt` se registra en `LoginService`.
- `GET /institutions` público devuelve solo `{id, name}` (`InstitutionResponse`). La entidad `Institution` tiene dirección, teléfonos, web, redes y email, pero nada de logo ni colores.
- Front: `InstitutionBrand.jsx` tiene el nombre "Agustina Bermejo" y las iniciales "AB" hardcodeadas ("despliegue de una sola institución"). No hay manifest, service worker ni íconos (solo vite.svg). `index.html` tiene `lang="en"`.
- Login: usuario + contraseña, Google, enlace "¿Olvidaste tu contraseña?", mensaje genérico "Usuario o contraseña incorrectos".

## Lista priorizada
| # | Mejora | Valor | Backend | Esfuerzo | Riesgo seg. |
|---|---|---|---|---|---|
| 1 | Marca por instituto (nombre, logo, color de acento, favicon, título) resuelta al cargar: `GET /institutions/current` o por subdominio/config, y `InstitutionBrand` + tokens leen de ahí | Alto: ADR 0005 vende infra separada por instituto; hoy cada venta exige tocar código | Falta: sin campos logoUrl/brandColor ni endpoint público de marca; `Institution` ya existe | M | Bajo (solo datos públicos; validar subida de logo, SVG sanitizado) |
| 2 | Recuperación guiada y anti-enumeración completa: pasos visibles (email → código → clave nueva), reenvío con cuenta regresiva, texto "si existe la cuenta, te enviamos un código", ayuda si no llega | Alto | Parcial: endpoints y rate limit listos. Verificar que `forgot-password` responda igual exista o no la cuenta y que `EmailAlreadyExists` en registro no revele cuentas; `/auth/google` devuelve 404 si no hay cuenta (revela existencia, aceptable por token Google verificado) | S-M | Medio (enumeración, timing, fuerza bruta del código de 6 dígitos) |
| 3 | Bloqueo progresivo / aviso de intentos sin filtrar cuentas, mensaje de espera claro ante 429 (hoy lo trata como error de red) | Medio-alto | Parcial: `LoginAttempt` guarda intentos pero no vi bloqueo por cuenta; limiter solo por IP | M | Medio-alto (DoS por bloqueo dirigido; usar backoff por cuenta+IP) |
| 4 | Móvil/PWA (Épica 25.E): manifest, íconos por instituto, `theme-color`, safe-area, teclado correcto (`inputmode`, `autocomplete=username/current-password`), mostrar/ocultar contraseña | Alto (alumnos entran desde el celu) | No necesita backend; íconos dependen de #1 | M | Bajo (el SW no debe cachear `/auth`) |
| 5 | Aceptación de términos y privacidad en registro (checkbox + versión + fecha) y enlaces en el pie del login | Medio-alto (legal, ley 25.326 AR) | Falta: `RegisterRequest` no tiene campo de aceptación ni se guarda versión/fecha | S-M | Bajo |
| 6 | Ayuda y contacto: "¿Necesitás ayuda?" con email/teléfono/web de la secretaría | Medio | Casi listo: `Institution` ya tiene phone/website/email, falta exponerlo en el endpoint público de marca | S | Bajo (exponer solo contacto público) |
| 7 | Primer ingreso guiado: tras verificar email o primer login, bienvenida por rol, pedir cambiar clave si la creó el staff, aviso de email sin verificar | Medio | Parcial: falta flag `mustChangePassword`/`firstLogin` en `AuthResponse` | M | Bajo |
| 8 | Accesos rápidos por rol (alumno/docente/director) y "recordar usuario" | Bajo-medio | Innecesario backend | S | Bajo (nunca guardar clave; no etiquetar roles antes de autenticar) |
| 9 | Accesibilidad: `lang="es"`, labels reales asociados, `aria-live` para errores, foco en el primer error, contraste del botón Google, objetivos táctiles de 44px | Medio-alto | No | S | Ninguno |
| 10 | Idioma: textos centralizados (i18n) para futura versión pt/en | Bajo hoy | No | L | Ninguno |
| 11 | Sesiones activas y "cerrar sesión en otros dispositivos" (`SessionResponse` ya existe) | Medio | Parcial | M | Bajo |

## Notas de seguridad
- Mantener mensaje único en login; no distinguir usuario inexistente de clave mala (hoy cumple).
- Revisar respuesta de `/auth/register` ante email o username ya usado: es el vector de enumeración más probable.
- El código de recuperación necesita límite de intentos por token, no solo por IP.
- Portales universitarios típicos: marca de la institución visible, ayuda/contacto, SSO institucional y bloqueo con aviso por mail; ninguno de estos detalles se tomó de fuentes públicas específicas.

## No verificado
No corrí la UI ni los tests; la revisión de enumeración en `forgot-password` y register queda como punto a confirmar leyendo `PasswordResetCodeRequester` y `RegisterService`.
