---
proyecto: agustina-bermejo-app
tipo: spec (funcional + técnica en una nota)
estado: borrador para revisión de Gabriel (14-nov-2026); push apagado por decisión: esta spec dice qué haría falta para encenderlo
fecha: 2026-11-14
esfuerzo: M
prioridad: P3
---

# Notificaciones push de la PWA

Índice: [[Indice]]. Relacionadas: [[Análisis - PWA y proxy entre front y back (8-nov)]], [[Spec - Calendario académico unificado del alumno]] (recordatorios de clases y mesas), [[Épica 30 - CSP estricta de estilos]].

## Paso previo obligatorio

`ux-advisor` + mockup aprobado por Gabriel antes de codificar: el pedido de permiso del navegador es una decisión de UX crítica (un "No permitir" es casi irreversible) y la matriz de preferencias ya tiene diseño propio.

---

# Parte A — Funcional

## 1. Problema

La PWA funciona sin conexión y se puede instalar, pero no avisa nada fuera de la app. Un alumno se entera de una nota publicada, una mesa reprogramada o una clase cancelada solo si abre la app (campana) o mira su correo. El push es la forma de llegar al celular, pero hoy está apagado por decisión (inventario 2.13: "no existen").

## 2. Usuarios

Alumno (principal), Docente y personal para avisos operativos (aprobación pendiente, solicitud nueva).

## 3. Flujo

1. Tras usar la app instalada, aparece una invitación propia (no el diálogo del navegador) para "Recibir avisos en este dispositivo".
2. Si acepta, se muestra el diálogo del navegador; el resultado se guarda por dispositivo.
3. En Mi perfil, la matriz de preferencias de notificación (hoy `APP`/`EMAIL`) suma el canal "Push", por tipo de aviso.
4. Cuando ocurre un evento que el usuario habilitó, recibe una notificación con título corto y un enlace profundo a la pantalla.
5. Puede desactivarlo por dispositivo o por tipo; al cerrar sesión se desactiva el push de ese dispositivo.
6. Eventos obligatorios (los que ya figuran como obligatorios en `identity/domain/MandatoryNotificationChannels`) no pueden apagarse en el canal APP; el push respeta la elección del usuario.

## 4. Alcance mínimo vs completo

- **Mínimo:** push en Android/Chrome/Edge/Firefox y escritorio, para 5 eventos del alumno (nota publicada, nota corregida, mesa reprogramada o cancelada, clase cancelada, solicitud resuelta). Preferencias por canal.
- **Completo:** push iOS (solo si la PWA está instalada en la pantalla de inicio, iOS 16.4 o superior), push para personal, silenciar por horario, agrupación, recordatorios programados (clase en 1 hora, mesa mañana).

## 5. Criterios de aceptación

- Dado un alumno con push activo y evento "nota publicada" habilitado, cuando el docente publica, entonces llega una notificación al dispositivo con el nombre de la materia y sin la nota.
- Dado un alumno que desactivó el tipo de aviso, entonces no recibe push de ese tipo aunque sí campana.
- Dado un dispositivo con suscripción vencida (el servicio de push responde 404 o 410), entonces se elimina la suscripción y no se reintenta.
- Dado un cierre de sesión, entonces ese dispositivo deja de recibir.
- Dado que el usuario negó el permiso, entonces la app no lo vuelve a pedir y explica cómo habilitarlo.

## 6. Fuera de alcance

WhatsApp, SMS, notificaciones nativas de tienda de aplicaciones, push con datos sensibles (notas, deudas, documentos).

---

# Parte B — Técnica

## 7. Contexto verificado (`origin/develop` 536254ea0)

- Frontend: hay service worker (`frontend/src/sw.js`) y utilidades PWA en `frontend/src/pwa/` (`registerServiceWorker.js`, `InstallPrompt.jsx`, `OfflineState.jsx`, `swMessages.js`). **No encontré manejo de eventos `push` ni uso de `pushManager`** (búsqueda en `frontend/src/pwa` y `sw.js`).
- Backend: **no hay** dependencia ni código de Web Push (`pom.xml` no tiene biblioteca VAPID; verificado por ausencia de coincidencias). Los canales son `APP` y `EMAIL` (`identity/entity/NotificationChannel.java`). El correo sale por Brevo SMTP (`application.properties`).
- Notificaciones: módulo `notification` con unas 80 clases de evento (`DomainNotificationEvent`), campana `GET /me/notifications`, políticas de entrega en `notification/delivery` y preferencias por persona (`NotificationPreferenceFinder`, `UpdateNotificationPreferencesRequest`). Hay precedente de entrega asíncrona con reintento.
- Política de seguridad de contenido: Caddy fija `default-src 'self'` y `script-src` con Google (`docs/security/plan-produccion.md:63-64`); las llamadas de push van del navegador al servicio de push del navegador, no pasan por la CSP de la página, pero el service worker sí necesita registrarse desde el mismo origen (ya ocurre).
- HTTPS obligatorio: el despliegue de producción con Caddy lo cubre (`#873`).

## 8. Qué hace falta para encenderlo (checklist)

| Pieza | Detalle |
|---|---|
| Claves VAPID | Un par de claves por instituto (infraestructura separada por instituto); la privada en variable de entorno/secreto, rotación documentada en el runbook |
| Biblioteca backend | Una librería de Web Push para Java (por ejemplo `nl.martijndwars:web-push`); a elegir y a verificar en el primer paquete, junto con la licencia y las vulnerabilidades |
| Tabla de suscripciones | `push_subscription(id, person_id, endpoint, p256dh, auth, user_agent, created_at, last_success_at, revoked_at)`, con unicidad por `endpoint` |
| Canal nuevo | `PUSH` en `NotificationChannel` + columna/CHECK de canal en preferencias + política de entrega en `notification/delivery` |
| Endpoints | `GET /me/push/public-key`, `POST /me/push/subscriptions`, `DELETE /me/push/subscriptions/{id}` |
| Service worker | Handler `push` (mostrar con título/cuerpo/icono) y `notificationclick` (abrir la ruta); plantilla de payload mínima |
| Frontend | Invitación propia, estado del permiso, preferencias por canal, baja al cerrar sesión |
| Operación | Limpieza de suscripciones 404/410, métricas de entrega, circuit breaker como el de Brevo |

## 9. Decisiones

| # | Decisión | Motivo |
|---|---|---|
| P1 | El push es un **canal más** del módulo `notification` (no un módulo nuevo) | Reusa eventos, preferencias y entrega; evita un segundo sistema |
| P2 | El payload lleva solo un identificador y un título genérico; el detalle se pide a la API al abrir | No filtrar datos sensibles por un servicio de terceros |
| P3 | Sin broker externo; entrega en el mismo proceso con reintento acotado | Decisión vigente: no hay broker externo |
| P4 | Por defecto desactivado por instituto (bandera de módulo/plataforma), activable por el dueño | La decisión actual es "apagado"; así se enciende por instituto sin deploy |
| P5 | Una suscripción pertenece a un dispositivo y a una persona; al cambiar de usuario en el mismo dispositivo se revoca | Evitar que el avisos de un alumno lleguen al siguiente usuario del equipo |

**Patrón:** *Strategy* por canal de entrega (ya existente: APP y EMAIL son estrategias en `notification/delivery`; `PushChannel` es una tercera) y *Adapter* para aislar la biblioteca de Web Push detrás de un puerto propio (`PushGateway`) — así se puede simular en test y cambiar de librería sin tocar el dominio.

## 10. Costos y permisos

- **Costo por mensaje:** ninguno propio; Web Push usa los servicios gratuitos de cada navegador (FCM para Chrome, Mozilla autopush, Apple para Safari). No hay cuota facturable por el protocolo estándar (dato general del protocolo, no verificado contra los términos vigentes de cada proveedor).
- **Costo de ingeniería:** M. **Costo operativo:** claves VAPID, limpieza de suscripciones, soporte por permisos denegados o iOS no instalado.
- **Permisos:** consentimiento explícito del usuario por dispositivo (el navegador lo exige). Privacidad: dos puntos a revisar con el instituto, tratamiento de datos de dispositivo (endpoint) y política de privacidad vigente (documentos legales con aceptación versionada: hay que actualizar el texto y volver a pedir aceptación).
- **Limitaciones:** iOS requiere PWA instalada; navegadores en modo ahorro pueden demorar; no hay garantía de entrega.

## 11. Seguridad

Endpoints solo del dueño de la suscripción; el `endpoint` es un secreto de entrega (quien lo conoce puede enviar al dispositivo si tuviera las claves, pero necesita VAPID privada; igual se trata como dato sensible y no se loguea completo). Rate limit en alta de suscripciones. Sin datos personales en el payload (P2).

## 12. Rendimiento

El envío no bloquea la transacción de negocio: se encola como los correos pendientes (hay job de correos pendientes). Presupuesto: 500 push por minuto sin degradar la API; lotes con reintento limitado. Medir con el volumen real antes de optimizar.

## 13. Cómo se prueba

- `pushSentOnlyWhenChannelEnabledForEventType`, `expiredSubscriptionIsRemovedOn410`, `logoutRevokesDeviceSubscription`, `payloadContainsNoGradeOrDebtData`, `userSwitchOnSameDeviceRevokesPreviousOwner`, `deniedPermissionIsNotRequestedAgain` (front), `preferencesMatrixIncludesPushColumn`.
- `PushGateway` con doble de prueba; una prueba manual en dispositivo real Android e iOS instalado (no se puede automatizar el servicio de push real).
- Servicio de entrega: reintento acotado y circuit breaker.

## 14. Esfuerzo, prioridad y preguntas abiertas

**Esfuerzo: M** (backend S-M, service worker y front S-M, más el trabajo legal de privacidad). **Prioridad P3:** está apagado por decisión; el informe de mercado lo trata como diferencial poco documentado ("PWA/app con notificaciones"), pero el valor real depende de que haya eventos importantes que el alumno no vea por correo, y hoy el correo y la campana cubren el caso. Reabrir cuando haya estabilidad de producción y el instituto lo pida.

| Pregunta | Recomendación |
|---|---|
| ¿Cuándo encenderlo? | Después de la salida a producción y de medir la tasa de lectura de correos |
| ¿Eventos del mínimo? | Los 5 del alumno de la sección 4 |
| ¿Se pide aceptación nueva de privacidad? | Sí, al activar el canal |
| ¿Push para personal? | Fase completa |
| ¿Librería? | Elegir en el primer paquete verificando mantenimiento y licencia |
