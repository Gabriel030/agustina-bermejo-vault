---
proyecto: agustina-bermejo-app
tipo: auditoría de pantalla (descubrimiento, solo lectura)
pantalla: AL-04 Opciones (`/alumno/opciones`)
angulo: B (usuario/producto hacia backend)
fecha: 2026-11-04
base: origin/develop
---

# AL-04 Opciones - B producto

Parte de [[Épica 27 - Auditoría de pantallas (descubrimiento)]]. Insumo: 25.D de [[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]] (solo PWA/push 25.E1 es relevante acá).

## 0. Hallazgo previo: qué es hoy "Opciones"
- `/alumno/opciones` figura en `frontend/src/routes/roleConfig.js:11` y en el menú (`frontend/src/layouts/AlumnoLayout.jsx:19`), pero **ninguna feature registra una página para esa ruta**: `renderRoleRoutes` la cubre con `Placeholder` (`frontend/src/routes/AppRouter.jsx:19-27`). En `origin/develop` sigue siendo placeholder (el Índice la marca como implementada; es incorrecto).
- Lo que un alumno esperaría en "Opciones" ya existe, pero escondido en **Mi perfil** (`/perfil`, compartida): `frontend/src/features/identity/pages/MiPerfil.jsx:619-633` con pestañas Mis datos / Seguridad (contraseña, sesiones) / Notificaciones (`NotificationMatrix`). El tema claro/oscuro vive en el header (`frontend/src/components/ThemeToggle.jsx`, usado en `TopHeader.jsx:46`).
- Decisión de producto previa a todo (necesita a Gabriel): **Opciones no debería ser una pantalla nueva con backend nuevo, sino el hogar de preferencias personales** (notificaciones, seguridad/sesiones, apariencia, instalación PWA) que hoy están repartidas. Perfil queda para datos personales y foto.

## 1. Qué necesita el alumno en esta pantalla
"Controlo cómo y cuándo me avisan, veo desde dónde está abierta mi cuenta y la cierro donde no reconozco, y ajusto la app a mi celular." El alumno entra mayormente desde el celular.

## 2. Ítems priorizados

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Reemplazar el placeholder por una pantalla Opciones que reúna Notificaciones, Seguridad y Apariencia (reutilizando `NotificationMatrix` y el tab de seguridad) y dejar Perfil solo con datos | `AppRouter.jsx:19-27`; `roleConfig.js:11`; `MiPerfil.jsx:619-633`; `NotificationMatrix.jsx:96` | Muy alto: hoy el ítem de menú lleva a una pantalla vacía (la primera impresión de "Opciones" es rota) | Listo (`GET/PUT /me/notification-preferences`, `PersonController.java:115-125`; `/me/sessions`, `:95-113`) | S | Regresión en Perfil (tests de `MiPerfil.test.jsx`); registrar la ruta en `identity/routes.jsx` rol alumno | Decisión de Gabriel (§4). Resto de ítems cuelgan de este |
| 2 | Cerrar **una** sesión puntual desde la lista (hoy solo "cerrar todas") | `MiPerfil.jsx:576-587` (sin botón por fila); `useMiPerfil.js:22-31` (no existe hook de revocar por id) | Alto: cerrar solo la sesión del celular perdido sin desloguearse de todo | Listo: `DELETE /me/sessions/{id}`, `PersonController.java:109-113`, `RevokeSessionByIdService.java:21-27` | S | Cerrar la sesión actual desloguea al usuario: avisar | Ítem 3 para distinguir "esta sesión" |
| 3 | Identificar sesiones: dispositivo/navegador, ciudad o IP aproximada, último uso, marca "esta sesión" (hoy muestra "Sesión #id" y fecha de creación) | `MiPerfil.jsx:580-583`; `SessionResponse.java` (solo `id, createdAt, expiresAt`); `RefreshToken.java:25-35` (sin user-agent, IP ni `lastUsedAt`) | Alto: sin esto el alumno no puede decidir cuál cerrar; es el estándar de seguridad de cuentas | **Falta**: columnas `user_agent`, `ip`, `last_used_at` en `refresh_token` (migración Flyway: mirar último número en develop y master), poblarlas en el emisor de tokens, exponerlas en `SessionResponse` y marcar `current` | M | Dato personal (IP): definir retención y aviso; compat. con el flujo de rotación de refresh | Ítem 2. Base para ítem 5 |
| 4 | Aviso de seguridad por email "se inició sesión en un dispositivo nuevo" / "cambió tu contraseña" con enlace "no fui yo" | No existe; el cambio de contraseña ya revoca sesiones (`MiPerfil.jsx:512`) | Medio-alto: detección temprana de cuenta robada | **Falta**: evento nuevo en `NotificationEvent.java:3-11` (hoy 7 eventos), plantilla y disparo desde login; requiere ítem 3 para detectar "dispositivo nuevo" | M | Debe ser obligatorio (usar `MandatoryNotificationChannels`); ruido si se dispara en cada login | Ítem 3 |
| 5 | Notificaciones por tipo reales: hoy la matriz cubre 7 eventos y solo 2 canales (APP, EMAIL); faltan los que el alumno vive a diario (cambio de horario/aula, falta cargada, mesa de examen próxima, solicitud aprobada/rechazada, comunicado de su comisión) | `NotificationMatrix.jsx:14-27` (etiquetas); `NotificationEvent.java:3-11`; `NotificationChannel.java:3-6` | Alto: la matriz da sensación de control sobre muy pocos avisos | Parcial: la infraestructura de preferencias es genérica (`UpdateNotificationPreferencesService.java:36-62` itera los enums); falta **agregar eventos** y emitirlos desde cada módulo | M por evento nuevo, L el conjunto | Cada evento nuevo es un cambio en otro módulo (Modulith: usar eventos, no dependencias); defaults y obligatoriedad por evento | Ítem 1; decisión de qué eventos son obligatorios |
| 6 | Push en el celular (canal `PUSH`) con consentimiento y botón "Activar avisos en este dispositivo" | No existe; solo mencionado en 25.E1 | Alto en mobile, pero depende de PWA | **Falta**: canal `PUSH` en `NotificationChannel`, tabla de suscripciones (endpoint web-push), worker de envío vía Outbox | L | Consentimiento, privacidad del contenido del push; iOS exige PWA instalada | Épica 25.E (PWA instalable y service worker). No antes |
| 7 | Instalar la app (PWA) y ver estado de instalación/actualización | No existe (sin manifest verificado en esta lectura) | Medio: hoy el celular es el dispositivo principal | No requiere backend | M | Alcance de caché y datos sensibles (25.E1) | 25.E1; encaja natural en esta pantalla |
| 8 | Bandeja completa de notificaciones con "marcar todas como leídas", filtro y enlace a la entidad relacionada; Opciones enlaza a ella | Solo campana: `features/notifications/components/NotificationBell.jsx`; backend `MeNotificationController.java:24-34` (lista sin paginar, sin "leer todas", `NotificationService.java:21`) | Medio: no hay forma de revisar avisos viejos | Parcial: `GET /me/notifications` y `POST .../{id}/read` existen; **falta** paginación, `POST /me/notifications/read-all` y filtro `unread` | M | Crecimiento de la lista sin paginar (rendimiento) | Puede ser pantalla propia fuera de Opciones |
| 9 | Frecuencia de avisos: resumen diario/semanal en vez de un email por evento, y "no molestar" por horario | No existe | Medio-bajo para alumnos con pocos avisos; sube si el ítem 5 se concreta | **Falta**: preferencia por persona (frecuencia, franja) y job de agrupado (Outbox) | L | Tocar el motor de notificaciones; avisos obligatorios deben saltarse el agrupado | Ítem 5 |
| 10 | Apariencia en Opciones: tema claro/oscuro/sistema persistido en la cuenta (hoy solo toggle en el header) | `ThemeToggle.jsx:4-6`; `ThemeContext` | Bajo-medio | Parcial: hoy es preferencia local; persistir en cuenta requiere `PUT /me/preferences` (Falta). Con local alcanza | S (local) / M (cuenta) | Ninguno relevante | Ítem 1 |
| 11 | Mis datos y privacidad: descargar copia de mis datos, solicitar baja de cuenta, ver qué consentimientos di | No existe | Medio (obligación legal en algunos contextos, Ley 25.326 AR) | **Falta** todo (export, baja de cuenta con reglas académicas y financieras) | L | Alto: legal, datos académicos que no se pueden borrar | Decisión legal/producto de Gabriel; fuera del MVP |
| 12 | Idioma/zona horaria | No existe | Bajo (institución única en AR) | Falta | S | Ninguno | Descartar salvo venta fuera de AR (Épica 19) |

## 3. Modalidad de cursada y facturación
- **Modalidad (Épica 4)**: no cambia la pantalla. Las preferencias son por persona, no por cursada. Única interacción: si en el ítem 5 se agregan avisos de horario/aula, no aplican a cursadas a distancia sin aula.
- **Facturación (pausada)**: la matriz ya contiene eventos de cobranza (`PAYMENT_DUE_SOON`, `INVOICE_GENERATED`) y filas fijas "siempre activo" (`NotificationMatrix.jsx:31-36`). Con facturación apagada por módulo (Épica 19) la matriz debería **ocultar esas filas**; hoy no verifiqué que lo haga.

## 4. Decisiones que necesitan a Gabriel
1. ¿"Opciones" pasa a ser el hogar de Notificaciones + Seguridad + Apariencia y Perfil queda solo con datos? (Recomendado: sí; es el ítem 1 y desbloquea el resto.)
2. ¿Cuáles de los eventos nuevos del ítem 5 son obligatorios (no se pueden apagar)?
3. ¿Se acepta guardar IP y user-agent por sesión (ítem 3) con retención acotada?
4. ¿Push y datos/privacidad (ítems 6 y 11) entran en la roadmap o se difieren?

## Top 3 por valor
1. Ítem 1: dar contenido real a Opciones agrupando lo que ya existe (esfuerzo S, backend listo).
2. Ítems 2 + 3: sesiones útiles (cerrar una puntual con endpoint ya existente; luego identificar dispositivo, lo que sí exige migración).
3. Ítem 5: más tipos de aviso reales en la matriz de preferencias (la infraestructura genérica ya está; cada evento es trabajo de su módulo).

## Huecos de backend (no existe)
- `user_agent`, `ip`, `last_used_at` y marca `current` en sesiones (`RefreshToken.java:25-35`, `SessionResponse.java`).
- Eventos de notificación de seguridad y de vida académica diaria (`NotificationEvent.java:3-11`).
- Canal `PUSH` y suscripciones web-push.
- `POST /me/notifications/read-all`, paginación y filtro en `/me/notifications` (`MeNotificationController.java:24-28`).
- Preferencias de frecuencia/no molestar; endpoint de preferencias generales de cuenta; export y baja de datos.

## No verificado
No corrí la app ni los tests. No leí `ThemeContext`, `NotificationBell.jsx` ni `NotificationService` en detalle (solo firmas y usos). No verifiqué si existe `manifest`/service worker en `origin/develop`, ni que `NotificationMatrix` oculte filas de facturación con el módulo apagado, ni si el emisor de refresh tokens aplica tope de sesiones simultáneas (la nota 25.B1 tampoco lo confirma).
