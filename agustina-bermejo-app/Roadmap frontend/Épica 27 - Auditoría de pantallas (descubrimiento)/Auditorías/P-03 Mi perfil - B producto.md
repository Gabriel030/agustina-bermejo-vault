---
proyecto: agustina-bermejo-app
tipo: auditoría de pantalla (ángulo B, producto hacia backend)
pantalla: P-03 Mi perfil (/perfil)
base: origin/develop
fecha: 2026-11-04
---

# P-03 Mi perfil - B producto

Base: `origin/develop`. Pantalla compartida por todos los roles (3 pestañas: Mis datos, Seguridad, Notificaciones). Referencias: 25.D1 (comunicación con familias, certificados, constancias, alertas), mercado (Google/Microsoft account page, campus tipo Moodle/Classroom: dispositivos conectados, avatar, preferencias).

**Modalidad de cursada:** la pantalla no cambia con `teachingMode`. **Facturación (pausada):** no depende, salvo que el evento `INVOICE_GENERATED`/`PAYMENT_DUE_SOON` de la matriz de notificaciones solo tiene sentido con el módulo prendido.

**Qué necesita el rol:** (alumno) mantener contacto y documento vigentes sin ir a secretaría, elegir cómo enterarse, y sentir que su cuenta está protegida; (staff) lo mismo más saber si alguien entró a su cuenta.

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Cerrar una sesión puntual (no solo "cerrar todas") desde la lista de sesiones | Front: `frontend/src/features/identity/pages/MiPerfil.jsx:576-588` (solo muestra "Sesión #id"), `hooks/useMiPerfil.js:26-32` (solo `DELETE /me/sessions`). Back: `PersonController.java:109-113` ya expone `DELETE /me/sessions/{id}` | Alto: es la acción de seguridad más pedida ("no reconozco este dispositivo") sin desloguearse de todo | Listo | S | Bajo; revocar la sesión actual debe desloguear | - |
| 2 | Identificar cada sesión: dispositivo/navegador, IP aproximada, último uso y marca "esta sesión" | Hoy `SessionResponse(id, createdAt, expiresAt)` (`dto/SessionResponse.java:7`); `RefreshToken` solo tiene id, hash, expiresAt, revoked, createdAt (`entity/RefreshToken.java:18-35`) | Alto: sin esto el ítem 1 es inutilizable (el usuario no sabe cuál cerrar). Hoy muestra "Sesión #17" | Falta: columnas `userAgent`, `ipAddress`, `lastUsedAt` en `refresh_token` (migración, mirar último número en develop/master), llenarlas en login/refresh, y `current` en `SessionResponse` | M | Dato personal (IP): definir retención; migración | Ítem 1 |
| 3 | Mostrar el cambio de email pendiente al volver a entrar (y poder cancelarlo) | Front: el aviso vive solo en `useState` (`MiPerfil.jsx:184`, `:280-318`) y se pierde al recargar. Back: `EmailChangeRequester.java:60 requireNoEmailChangeInFlight` sabe que hay un cambio en curso pero `PersonResponse` no lo expone (`dto/PersonResponse.java`) | Alto: hoy el usuario que recarga no sabe si su pedido sigue vigente ni puede reenviar/cancelar; además se bloquea si hay uno en curso | Parcial: la tabla de tokens existe; falta campo `pendingEmail` + `pendingEmailExpiresAt` en `GET /me` y `DELETE /me/email-change` para cancelar | M | Seguridad: cancelar sin contraseña es aceptable, reenviar no | - |
| 4 | Historial de accesos recientes ("últimos ingresos": fecha, IP, éxito/fallo) para detectar intrusos | Back: `LoginAttempt` guarda `attemptedUsername, successful, ipAddress, attemptedAt` (`entity/LoginAttempt.java:26-35`) pero ningún controller lo expone al usuario | Alto en staff (acceso a legajos y pagos); Medio en alumno | Parcial: dato existe; falta `GET /me/login-history` (paginado, solo propios) | M | Privacidad: solo el titular; no mostrar intentos de terceros con username ajeno | Ítem 2 comparte la decisión de IP |
| 5 | Quitar la foto de perfil (volver a iniciales) | Front: solo subir (`MiPerfil.jsx:72-134`, `useMiPerfil.js:67-80`). Back: `PersonController.java:127-144` solo POST/GET avatar | Medio: expectativa básica; hoy quien sube una foto equivocada no puede sacarla | Falta: `DELETE /me/avatar` (limpiar `avatarPath` y borrar archivo con `TransactionBoundFileCleanup`, como en `UploadAvatarService.java:35-42`) | S | Bajo | - |
| 6 | Recorte/encuadre de la foto antes de subir y soporte WebP/HEIC del celular | Validación solo `image/jpeg`/`image/png` 5 MB (`MiPerfil.jsx:28-30`); backend `storeAvatar` | Medio: el alumno sube desde el celular (HEIC/foto vertical gigante) y recibe el error genérico | Parcial: backend acepta lo que valida `FileStorageService`; recorte y reducción se hacen en el front (canvas) y suben JPG | M | Bajo | Ítem 5 |
| 7 | Preferencias de notificación con más canales y eventos reales: push (PWA), WhatsApp/SMS, y eventos que hoy no existen (cambio de aviso de docente, mesa de examen próxima, justificación resuelta, constancia lista) | Back: solo `NotificationChannel {APP, EMAIL}` (`identity/entity/NotificationChannel.java`) y 7 eventos (`identity/entity/NotificationEvent.java`); único obligatorio `PAYMENT_DUE_SOON/APP` (`MandatoryNotificationChannels.java`). Front: `NotificationMatrix.jsx:14-29` | Alto (25.D1: comunicación con familias y recordatorios): el canal de aviso es lo que más mueve asistencia y deserción | Falta: canal PUSH (depende de 25 PWA, tabla de suscripciones), canales externos (integración proveedor) y nuevos `NotificationEvent` publicados por attendance/evaluation/announcements | L | Costo y consentimiento de canales externos; módulo add-on | Épica 25 (PWA), decisión de Gabriel sobre WhatsApp |
| 8 | Aviso de seguridad por email cuando cambia la contraseña, el email o se revocan sesiones | `ChangeOwnPasswordService.java` solo cambia clave y revoca sesiones; sin evento de notificación | Alto: estándar de mercado; permite reaccionar ante secuestro de cuenta | Falta: publicar evento de dominio y plantilla de mail (outbox ya existe para notificaciones) | M | Bajo; usar el email anterior en el cambio de email | - |
| 9 | Autenticación en dos pasos (TOTP) opcional, obligatoria para staff con acceso a datos de pago/legajos | No hay soporte (búsqueda de totp/mfa/2fa en `origin/develop` sin resultados) | Alto en staff, Bajo en alumno; diferenciador frente a software educativo local | Falta completo: secreto, códigos de recuperación, paso extra en `AuthController`, UI de login y de activación | L | Seguridad alta; bloqueo de cuenta si se pierde el dispositivo; tocar login | Épica 24 (seguridad); decisión de Gabriel |
| 10 | Datos que una institución necesita y el perfil no tiene: fecha de nacimiento, contacto de emergencia, tutor/responsable (alumnos menores), nacionalidad editable | `Person` tiene `nationality` pero no se expone ni edita (`entity/Person.java:58`); `PersonResponse` no incluye `nationality`; no hay fecha de nacimiento ni contacto de emergencia | Medio-Alto: menores y emergencias son requisito real de un instituto (portal de familias, 25.D1) | Falta: columnas + `UpdateOwnProfileRequest` + migración + datos del tutor (modelo nuevo si se quiere portal de familias) | L | Datos personales de menores (consentimiento) | Decisión de producto: si hay menores |
| 11 | Pantalla clara para cuentas que entran con Google: sin cambio de contraseña (o "crear contraseña"), y mostrar que el email lo gestiona Google | `PersonResponse` no expone `authProvider` (`dto/PersonResponse.java`; `Person.authProvider` en `entity/Person.java:83`); `TabSeguridad` muestra siempre el formulario de contraseña (`MiPerfil.jsx:531-561`) | Medio: evita un formulario que no aplica o que falla con mensaje confuso | Parcial: dato existe, falta exponerlo en `GET /me`; no verifiqué qué responde `PUT /me/password` a una cuenta Google | S | Bajo | Depende de cómo cerró P-01 el login con Google |
| 12 | Resumen "quién soy" en el encabezado: roles, legajo, carrera/ciclo vigente o comisión asignada, estado de la cuenta (email verificado) | `PersonResponse.roles` ya llega (`dto/PersonResponse.java`) pero la pantalla solo usa `legajo` (`MiPerfil.jsx:320-327`); `emailVerified` existe en `Person.java:101` y no se devuelve | Medio: evita consultas a secretaría ("¿en qué carrera estoy cargado?") y muestra si el email falta verificar | Parcial: roles listo; `emailVerified` falta en DTO; carrera/comisión vive en enrollment/academic-structure (otros endpoints ya existen) | S-M | Bajo | - |
| 13 | Preferencias de cuenta: tema claro/oscuro/sistema, idioma y zona horaria guardados en el perfil (no solo en el navegador) | No hay campos de preferencia de UI en `Person`/`/me`; solo `notification-preferences` | Bajo-Medio: modo oscuro existe (Vidrio Líquido 2.0) y hoy no persiste entre dispositivos | Falta: `GET/PUT /me/preferences` | S | Bajo | Épica 26 (dirección visual) |
| 14 | Descargar mis datos / solicitar baja de cuenta (derecho de acceso, Ley 25.326) | Sin endpoints (búsqueda de export/anonymize sin resultados) | Medio: cumplimiento y confianza; no urgente sin datos productivos | Falta | L | Legal; anonimizar sin romper legajo, facturas ni notas | Decisión de Gabriel / legal |

## Top 3 por valor
1. Sesiones útiles: ítems 2 + 1 (identificar dispositivo/IP/"esta sesión" y cerrar una puntual). El endpoint de cierre individual ya existe; falta enriquecer `refresh_token` y la UI.
2. Cambio de email pendiente visible y cancelable (ítem 3), junto con avisos de seguridad por email (ítem 8): hoy el estado se pierde al recargar y el titular no se entera de cambios sensibles.
3. Canales y eventos de notificación (ítem 7, PUSH primero por la PWA): es lo que más impacto tiene en asistencia y comunicación (25.D1), aunque es el más grande.

Quick wins de baja complejidad: ítem 5 (borrar foto), ítem 11 y 12 (exponer `authProvider`, `emailVerified`, roles en la UI).

## Huecos de backend (lo que no existe)
- `refresh_token` sin `userAgent`, `ipAddress`, `lastUsedAt` ni marca de sesión actual.
- `GET /me` sin `pendingEmail`/vencimiento, `authProvider`, `emailVerified`, `nationality`; no hay `DELETE /me/email-change`.
- `DELETE /me/avatar`.
- `GET /me/login-history` (el dato existe en `LoginAttempt`).
- Canales PUSH/WhatsApp/SMS y eventos de notificación académicos.
- Evento y mail de aviso de seguridad.
- 2FA/TOTP.
- Fecha de nacimiento, contacto de emergencia, tutor.
- `GET/PUT /me/preferences` (tema, idioma).
- Exportación/baja de datos personales.

## Decisiones para Gabriel
- Retención y exposición de IP/dispositivo (ítems 2 y 4).
- Si hay alumnos menores (ítem 10) y si el portal de familias entra al producto.
- Si staff debe tener 2FA obligatorio (ítem 9) y en qué fase.
- WhatsApp/SMS como módulo add-on pago (ítem 7).

## No verificado
No corrí la app ni los tests; todo por lectura de `origin/develop`. No comprobé qué responde `PUT /me/password` a una cuenta con `authProvider=GOOGLE`, ni cómo se comporta el front al revocar la sesión propia. No leí `FileStorageService.storeAvatar` en detalle (formatos aceptados). No cruzé en profundidad con la tabla de la Épica 28 (deduplicación pendiente).
