# AL-04 Opciones - A backend (backend hacia la pantalla)

Base: `origin/develop`. Ángulo A de la [[Épica 27 - Auditoría de pantallas (descubrimiento)]]. Solo lectura; no se corrió la app.

## Hallazgo de contexto
- `/alumno/opciones` sigue siendo Placeholder en `origin/develop`: está en `frontend/src/routes/roleConfig.js:11` y en el menú (`frontend/src/layouts/AlumnoLayout.jsx:19`), pero no hay página registrada y la cubre `Placeholder` (`frontend/src/routes/AppRouter.jsx:26`, `frontend/src/pages/Placeholder.jsx`).
- El contenido que "Opciones" debería tener ya existe en `/perfil` (`MiPerfil`, ruta compartida `frontend/src/features/identity/routes.jsx:21`, enlazada solo desde `frontend/src/components/TopHeader.jsx:28`): pestañas Mis datos / Seguridad / Notificaciones (`MiPerfil.jsx:621-623`), cambio de contraseña, sesiones activas, matriz de notificaciones, avatar. Es decir, AL-04 hoy es una pantalla vacía y el backend ya está casi entero consumido por otra ruta.
- Backend del módulo identity, `PersonController` (`@RequestMapping("/me")`, `backend/src/main/java/com/red_escuela/backend/identity/controller/PersonController.java:40`): GET/PUT `/me` (79-86), PUT `/me/password` (89), GET/DELETE `/me/sessions` (95-106), DELETE `/me/sessions/{id}` (109), GET/PUT `/me/notification-preferences` (115-124), POST/GET `/me/avatar` (127-133). Además `/me/notifications` (bandeja in-app, `features/notifications/hooks/useNotifications.js:7`) y `/me/modules`.
- Modalidad de cursada: no cambia esta pantalla (es de cuenta, no académica). Facturación (pausada): solo toca el evento obligatorio `PAYMENT_DUE_SOON` (ver ítem 5).

## Ítems (lo que el backend ofrece y la pantalla no usa o usa mal)

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Construir la página Opciones del alumno reutilizando `MiPerfil` (o sus pestañas Seguridad y Notificaciones) y apuntar `/alumno/opciones` a ella, en vez de Placeholder; hoy el alumno solo llega a sus preferencias por el avatar del header | `AppRouter.jsx:26`, `roleConfig.js:11`, `AlumnoLayout.jsx:19`, `identity/routes.jsx:21` | Muy alto: ítem de menú muerto en la pantalla más usada desde el celular | Listo | S | Bajo; decidir si Opciones y Perfil quedan duplicadas | Decisión de Gabriel: ¿Opciones = Perfil, o Opciones solo preferencias y Perfil datos? |
| 2 | Cerrar una sesión puntual (botón por fila) en vez de solo "cerrar todas" | `DELETE /me/sessions/{id}` `PersonController.java:109`; `RevokeSessionByIdService.revokeById`; front sin hook: `useMiPerfil.js:22-32` solo tiene lista y revocar todas; filas sin acción `MiPerfil.jsx:576-588` | Alto: "no reconozco esta sesión" se resuelve sin sacarse de todos los dispositivos | Listo (endpoint operativo, valida pertenencia) | S | Bajo; cerrar la sesión propia tiene que redirigir a login | Ítem 3 para saber cuál es la actual |
| 3 | Marcar "Esta sesión" y mostrar vencimiento/antigüedad legible; hoy se muestra "Sesión #id" y solo `createdAt` | `SessionResponse` (`id, createdAt, expiresAt`), `MiPerfil.jsx:580-584`; `expiresAt` no se usa | Medio | Parcial: `expiresAt` ya viene sin usar; para marcar la actual hay que devolver un flag `current` o el id del refresh token en `/auth/refresh` y `/auth/login` | S (vencimiento) / M (flag actual, toca identity) | Bajo | Ítem 2 |
| 4 | Dispositivo/navegador e IP de cada sesión ("Chrome en Android, Rosario") | `RefreshToken` solo guarda `tokenHash, expiresAt, revoked, createdAt` (entity `RefreshToken.java:25-35`); `LoginAttempt.ipAddress` existe (`LoginAttempt.java:32`) pero no se vincula a la sesión | Alto como señal de seguridad | Falta: columnas `user_agent`/`ip` en el refresh token + migración + exponerlas en `SessionResponse` | M | Dato personal (IP); migración Flyway (mirar último número en develop y master) | Ítem 3 |
| 5 | Mostrar los eventos obligatorios que devuelve el backend en vez de una lista fija en el front | `NotificationPreferencesResponse.mandatoryChannels`; `NotificationMatrix.jsx:102` lo lee, pero `COLLECTION_EVENT`, `EVENT_LABELS` y `ALWAYS_ON_COLLECTION_ROWS` están cableados (`NotificationMatrix.jsx:14-36`); regla real: solo `PAYMENT_DUE_SOON`+`APP` (`MandatoryNotificationChannels.java`, método `cannotBeTurnedOff`) | Bajo ahora; evita desfasaje cuando facturación vuelva | Listo | S | Toca texto de cobranzas; módulo facturación pausado | Reactivación de facturación |
| 6 | **Las preferencias se guardan pero casi ninguna se respeta** (hallazgo de backend con impacto en la pantalla): de los 7 eventos y 2 canales, el único consumo real es `isPreDueReminderEmailEnabled` (`NotificationPreferenceFinder.java`, usado en `notification/CollectionReminderEmailDispatchSource.java:54,105`, `CollectionReminderNotificationListener.java:49`, `EmailDeliveryChannel.java:67`). `GRADE_POSTED`, `INVOICE_GENERATED`, `INSTITUTIONAL_NOTICE`, `EXAM_BOARD_REGISTERED`, etc. no se emiten ni se consultan en ningún lugar fuera de identity | `NotificationEvent.java` (7 valores) vs. búsqueda de usos en `backend/src/main` | Muy alto: la matriz le muestra al alumno switches que no hacen nada (confianza) | Falta: cada emisor (avisos, notas, mesas, inscripciones) tiene que consultar la preferencia; o ocultar en el front las filas sin efecto | M (backend, varios módulos) o S (ocultar filas) | Alto de producto: promesa falsa en UI; el canal APP/EMAIL de avisos `announcements` hoy no pasa por estas preferencias | Decisión de Gabriel: ¿recortar la matriz a lo que funciona o implementar el respeto? Ver Épica de notificaciones |
| 7 | Mostrar el canal/estado de verificación del email y el cambio de email pendiente al abrir Opciones (el flujo existe en Perfil: diálogo de reenvío y plazo) | `UpdateOwnProfileService.updateOwnProfile` → `EmailChangeRequester.requestOwnChange`; front `MiPerfil.jsx:184,253`, `identity/emailChange.js`; `PersonResponse` no trae email pendiente (`PersonResponse.java`) | Medio | Parcial: `GET /me` no expone `pendingEmail`; el front lo guarda solo en estado local tras el PUT, se pierde al recargar | S-M | Bajo | Ítem 1 |
| 8 | Aviso explícito de que cambiar la contraseña cierra todas las sesiones | `ChangeOwnPasswordService.changePassword` llama `revokeAll`; el toast ya lo dice (`MiPerfil.jsx:512`) | Bajo: ya cubierto; decirlo antes de enviar (texto del formulario) | Listo | S | - | - |
| 9 | Códigos de error de política de contraseña ya mapeados; falta mostrar la política en vivo (checklist 8+ caracteres, mayúscula, número) | `PasswordPolicyValidator`; mensajes fijos en `MiPerfil.jsx:33-34` | Bajo-medio | Listo (la política es fija en el servicio; no hay endpoint que la publique, se duplica en el front) | S | Desfasaje si cambia la política | - |

## Cosas del backend sin equivalente (no listadas como ítem: no existen)
- Historial de inicios de sesión visible para el usuario (hay `LoginAttempt` con IP, sin endpoint `/me`).
- Verificación en dos pasos, vinculación/desvinculación de Google (hay `POST /auth/google`, `/auth/google/register`, pero ningún endpoint de cuenta que diga si la cuenta tiene Google vinculado).
- Idioma, zona horaria, tema: el tema vive en el front; no hay preferencias de interfaz en backend.
- Baja de la cuenta / exportar mis datos: no hay endpoint.
- No hay auditoría de cambio de contraseña ni de revocación de sesiones (no se encontraron eventos en identity).

## Top 3 por valor
1. Ítem 1: dar vida a `/alumno/opciones` reutilizando lo que ya existe (S, backend listo).
2. Ítem 6: alinear la matriz de notificaciones con lo que el backend realmente respeta (hoy solo el recordatorio de vencimiento por email).
3. Ítems 2 y 3 (y 4 como segunda etapa): sesiones accionables por fila y con "esta sesión".

## Huecos de backend
- Respeto de preferencias por los emisores de `GRADE_POSTED`, `INSTITUTIONAL_NOTICE`, `EXAM_BOARD_REGISTERED`, `SUBJECT_ENROLLMENT`, `INVOICE_GENERATED`, `ACCOUNT_CREATED`.
- Marcador de sesión actual y metadatos de dispositivo/IP en sesiones.
- `pendingEmail` en `GET /me`.

## Decisiones para Gabriel
- ¿Opciones y Perfil son la misma pantalla o se reparten (datos vs. cuenta/preferencias)?
- ¿Se recorta la matriz a lo que funciona hoy o se prioriza que los emisores respeten las preferencias?

## No verificado
No se corrió la UI ni los tests; los números de línea de los use cases (`RevokeSessionByIdService`, `ChangeOwnPasswordService`, `UpdateNotificationPreferencesService`, `NotificationPreferenceFinder`, `MandatoryNotificationChannels`) se citan por método porque la lectura se hizo filtrando imports y la numeración no es confiable. "No se emiten" para los eventos de notificación se concluye de una búsqueda textual en `backend/src/main` (sin usos fuera de identity); no se revisó el módulo `announcements` ni outbox en profundidad. El contrato (`contracts/openapi.json`) se leyó solo para listar paths `/me/*`.
