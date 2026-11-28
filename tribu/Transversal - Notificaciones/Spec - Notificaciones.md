---
proyecto: tribu
tipo: spec técnica transversal
estado: diseño
rama base: develop
---

# Spec — Notificaciones (transversal)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Idioma: [[Spec - Multilenguaje (i18n)]] · Índice: [[Indice]]

Decisión que la origina: **P-63** — notificaciones en la app (campana), por email y por push del navegador, desde el lanzamiento.

## Qué resuelve

Hoy cada fase menciona avisos sueltos ("aviso por email y banner", "notificación en la app", "el `Mailer` envía el aviso") con reglas distintas o sin reglas: quién recibe, por qué canal, si se puede apagar, qué pasa si el job se reintenta, en qué idioma sale. Esta spec define **un único camino** para todo aviso del sistema hacia una persona:

- un **catálogo cerrado** de notificaciones (`NotificationKind`), cada una con categoría, destinatarios, canales por defecto, obligatoriedad y agrupación;
- **tres canales** detrás de una misma interfaz: campana en la app (con contador en tiempo real), email y push del navegador;
- **preferencias** por categoría y canal en "Mi cuenta", pausa temporal, silencio por presentación y resumen diario opcional;
- **garantías de entrega**: una notificación por evento y destinatario, reintentos, límites de frecuencia, supresión por rebotes y quejas, baja en un clic;
- los avisos **operativos de la consola de administración** (`admin.tribu.app`, P-61) y los de **cobro** con el mismo mecanismo.

Fuera de alcance: emails de marketing o novedades del producto (requieren consentimiento propio y otra infraestructura), SMS y WhatsApp, y notificaciones a participantes anónimos de una sesión en vivo (no tienen cuenta ni canal persistente; su feedback es la UI en vivo).

## A qué fases aplica y desde cuándo

"Desde el lanzamiento" (P-63) significa que al salir a producción los tres canales funcionan. La construcción se reparte así, siguiendo el orden en que aparecen los disparadores:

| Fase | Qué aporta esta spec |
|---|---|
| Fase 1 | Módulo `notification` (núcleo), tabla `outbox_event` + `PgBossOutboxDispatcher` (**adelantados** desde la Fase 7), puerto `Mailer` (**adelantado** desde la Fase 9) y `MailDeliveryFeedback`, `EmailRenderer` con React Email, supresión por rebote y queja, y las claves de `SECURITY`. Sin campana todavía: los avisos de seguridad son solo email |
| Fase 7 | Canal en la app (campana, `/app/notifications`, evento `notification.created`), canal push (`WebPushSender`, service worker, pedido de permiso en contexto), preferencias en "Mi cuenta", pausa, resumen diario y retención. Primera clave no obligatoria: `results.export_ready` |
| Fase 8.1 y 8 | Claves de `PLAN` y `BILLING`, destinatarios "contactos de facturación", audiencia `ADMIN` y campana de la consola (P-61) |
| Fase 9 | Claves de `COLLABORATION` y `COMMENTS`, agrupación por presentación, silencio por presentación |
| Fase 10 | `AppShell` monta la `NotificationBell` existente en el header; el onboarding **no** pide permiso de push |
| Fase 12 | Claves de `ASSESSMENTS` (alumnos con cuenta propia, P-32) |

Por qué se adelantan el outbox y el `Mailer` a la Fase 1: la Fase 1 ya envía emails (recuperación de contraseña R1.11, verificación al cambiar el email F1-81, I18N-36), y un email enviado desde el request, sin outbox, pierde el aviso si el proveedor falla y no tiene idempotencia. Es poco código (una tabla, un consumidor de pg-boss y un adapter SMTP contra Mailpit) y evita reescribir los envíos de auth en la Fase 7.

## Flujos

**NOT.1 — Recibir un aviso con la app abierta.** Ana tiene Tribu abierto. Alguien la menciona en un comentario. En menos de un segundo el contador de la campana pasa a 1 en todas sus pestañas y aparece un `Toast` "Lucas te mencionó en «Clase 4»" con la acción "Ver". No le llega push (está mirando la app); el email sale según su preferencia.

**NOT.2 — Recibir un aviso con la app cerrada.** Con permiso de push concedido, la notificación del sistema dice "Lucas te mencionó en «Clase 4»". Al tocarla se enfoca la pestaña de Tribu (o se abre una) en el comentario y la notificación queda leída.

**NOT.3 — La campana.** Al abrirla se ven las 20 más recientes, las no leídas con un punto, el ícono de su categoría y el tiempo relativo. Arriba: "Notificaciones" y "Marcar todo como leído". Abajo: "Ver todas", que lleva a `/app/notifications` con el filtro "Todas / No leídas" y scroll infinito. Sin notificaciones: ilustración y "No tienes notificaciones".

**NOT.4 — Preferencias ("Mi cuenta → Notificaciones").**
- Una tabla con una fila por categoría y dos columnas: **Email** (`Inmediato`, `Resumen diario`, `Apagado`) y **Push** (interruptor). La campana siempre recibe todo y no se configura.
- Las categorías obligatorias (Seguridad, Cobro, Plan) muestran el email fijo en "Inmediato" con un candado y el tooltip "Estos avisos son obligatorios porque afectan tu cuenta o tus pagos". Su push sí se puede apagar.
- "Resumen diario" agrega, a la hora elegida (por defecto 08:00 en tu huso horario), un solo email con lo que no leíste de esas categorías.
- "Pausar notificaciones": 1 hora, hasta mañana a las 8:00 o 1 semana. Mientras dura, la campana sigue contando pero no llegan push ni emails inmediatos de categorías no obligatorias. Se ve el chip "Notificaciones en pausa hasta las 15:40" con "Reanudar".
- **Solo estas categorías** (P-165): no hay interruptores por tipo de aviso fuera de esta tabla. Si un tipo nuevo no encaja en ninguna, se agrega como categoría en esta spec. Las filas, con su nombre visible y lo que cubren (incluidos los cuatro tipos que la referencia ofrece como interruptores sueltos):

| Categoría | Nombre en la tabla | Qué cubre | Tipo de la referencia que absorbe |
|---|---|---|---|
| `SECURITY` | Seguridad de la cuenta | Verificación, contraseña, email, baja de la cuenta | — |
| `BILLING` | Pagos y facturas | Cobros, facturas, preventa | — |
| `PLAN` | Tu plan | Vencimientos, lista de espera, piloto | — |
| `COLLABORATION` | Espacio de trabajo y accesos | Invitaciones y accesos a presentaciones, aceptaciones, miembros que se unen por link, transferencias, temas compartidos | "Cambios y pedidos del workspace" y "Cambios en mis accesos" |
| `COMMENTS` | Comentarios y respuestas | Menciones y respuestas en hilos | "Comentarios y respuestas" |
| `RESULTS` | Resultados de presentaciones | Exportaciones listas o fallidas | "Resultados de presentaciones" |
| `ASSESSMENTS` | Evaluaciones | Notas publicadas, evaluaciones cerradas | — |

- "Dispositivos con avisos push": lista ("Chrome en macOS · activo hace 2 días") con "Quitar", y "Enviar una prueba".

**NOT.5 — Silenciar una presentación.** En el panel de comentarios de una presentación: menú "Silenciar comentarios de esta presentación". Deja de avisar respuestas en sus hilos; las **menciones directas** siguen llegando.

**NOT.6 — Pedido de permiso de push en contexto.** Nunca al cargar una página. Aparece el `PushPermissionBanner` solo en momentos donde el aviso tiene valor evidente:
- al pedir una exportación: "¿Te avisamos cuando tu archivo esté listo?";
- al entregar una evaluación (alumno): "¿Te avisamos cuando publiquen tu nota?";
- al recibir la primera mención o al entrar a "Mi cuenta → Notificaciones".

Botones "Activar avisos" (abre el diálogo nativo) y "Ahora no" (no vuelve a aparecer en ese dispositivo por 30 días). En iPhone/iPad sin la app instalada, en lugar del banner aparece `InstallAppHint`: "Para recibir avisos en tu iPhone, agrega Tribu a tu pantalla de inicio" con los pasos (Compartir → Agregar a inicio).

**NOT.7 — Darse de baja desde un email.** Un email no obligatorio trae al pie "Darte de baja de los avisos de comentarios" y "Gestionar notificaciones". Gmail y Apple Mail además muestran su botón nativo "Cancelar suscripción" (List-Unsubscribe con un clic). Abrir el link muestra "¿Dejar de recibir por email los avisos de comentarios?" con el botón "Darme de baja"; al confirmar: "Listo. Ya no te enviaremos estos avisos por email. Puedes cambiarlo en Mi cuenta".

**NOT.8 — Consola de administración.** En `admin.tribu.app` el header tiene su propia campana (otra audiencia, otro canal de tiempo real, otra sesión). Ahí llegan las constancias educativas a revisar, los comprobantes fiscales rechazados y las alertas de cobro que requieren una persona.

## Catálogo de notificaciones

Convenciones de la tabla:
- **Canales por defecto**: 🔔 campana, ✉️ email, 📱 push. "Banner" es UI propia de la fase, no un canal de este módulo.
- **Obligatoria**: no se puede apagar el email ni la campana. Son de seguridad, transaccionales (respuesta a una acción propia o a una acción explícita de otra persona hacia ti) o de cobro. El push siempre se puede apagar porque es por dispositivo.
- **Contactos de facturación** de una organización: los miembros con rol `admin` (Better Auth) más `billingProfile.email` si no coincide con el email de uno de ellos (ese contacto recibe solo email, en el idioma y huso del dueño de la organización).
- **Staff con el permiso X**: las personas activas del staff de la consola (P-61) que tienen ese permiso por alguno de sus roles (CD-4 de la [[Spec - Consola de administración]]). Reemplaza a "Todos los `PLATFORM_ADMIN`", que ya no existe como rol.
- Las claves marcadas con † no estaban en ninguna fase: las propongo yo (ver "Decisiones propias a validar").

| Clave (`NotificationKind`) | Disparador y fase | Destinatario | Canales por defecto | Obligatoria | Agrupación |
|---|---|---|---|---|---|
| `security.email_verification` | `EmailVerificationRequested` (registro con email, F1) | La dirección a verificar | ✉️ | Sí (seguridad) | — |
| `security.password_reset` | `PasswordResetRequested` (R1.11, F1-78) | La cuenta, si existe | ✉️ | Sí (seguridad) | — (el rate limit de F1 limita los pedidos) |
| `security.email_change_requested` | `EmailChangeRequested` (F1-81) | La **dirección nueva** | ✉️ | Sí (seguridad) | — |
| `security.email_changed` † | `EmailChanged` (F1-81, al confirmar) | La **dirección anterior** | ✉️ | Sí (seguridad) | — |
| `security.password_changed` † | `PasswordChanged` (F1-81, R1.11) | La cuenta | ✉️ 🔔 | Sí (seguridad) | — |
| `security.account_deleted` | `AccountDeleted` (P-163, "Eliminar cuenta" en Mi cuenta). Texto: "Eliminamos tu cuenta de Tribu" con la fecha, qué se borró y el buzón de soporte | El email de la cuenta, **guardado en el evento** (`recipientKey = email:{normalizado}`), porque la cuenta ya no existe al entregar | ✉️ | Sí (seguridad) | — |
| `results.export_ready` | `ExportReady` (F7-15, F7-37) | Quien pidió la exportación | 🔔 📱 (toast si está en pantalla) | No | — |
| `results.export_failed` † | `ExportFailed` (F7) | Quien pidió la exportación | 🔔 | No | — |
| `plan.entitlement_expiring` | Job `entitlement.expiry-notice` (GD-3, G8, G-36), 7 y 1 días antes. También el fin de la prueba de 7 días de Completo por cuenta, con **un solo aviso, 1 día antes** (P-86) | Admins de la organización (una cuenta sin organización, como la de un alumno, no tiene destinatarios: P-67) | ✉️ 🔔 📱 | Sí (cambio de servicio) | Una notificación por feature y umbral (G-36); **un** email y **un** push por organización, destinatario y umbral que listan todas las features del mismo vencimiento |
| `plan.entitlement_ended` † | `promotion.end` / fin de beneficio (G8) | Admins de la organización | 🔔 | Sí | Igual que la anterior |
| `plan.purchase_available` † | Apertura de la compra en una moneda: `checkout:open-ars` para ARS (D-AC) y la apertura del cobro en USD (R5b) para el resto (P-79, D47) | Cada entrada de la lista de espera **de esa moneda** | ✉️; con cuenta, también 🔔 | Sí (respuesta a un pedido explícito) | Una por entrada de la lista de espera y moneda |
| `plan.pilot_founder_offer` | Comando `pilot:send-founder-notice` (P-84), una vez por piloto; registra `founderNoticeSentAt`. Texto: "50 % del precio vigente", el monto de referencia por licencia por mes y "30 días después de que abramos la compra en pesos, y nunca antes del {founderNoticeSentAt + 60 días}"; **sin fecha exacta de fin** | Admins de la organización piloto | ✉️ 🔔 | Sí | Una por piloto |
| `plan.pilot_benefit_end_date` | `checkout:open-ars` (D-AC) fija `benefitEndsAt` de cada piloto; `pilot:extend-benefit` lo extiende. Texto: "Tu acceso de piloto termina el {fecha}" | Admins de la organización piloto | ✉️ 🔔 | Sí | Una por piloto y `benefitEndsAt`: se reenvía si la fecha se extiende |
| `billing.renewal_upcoming` | Job de renovación, 7 días antes (Calendario F8, D-013) | Contactos de facturación | ✉️ 🔔 | Sí (cobro) | Una por período |
| `billing.invoice_issued` | ARS: `FiscalDocumentAuthorized` (P-52); Net-30: `InvoiceFinalized`; USD/Paddle: `InvoicePaid` | Contactos de facturación | ARS y Net-30: ✉️ 🔔. Paddle: solo 🔔 (Paddle envía su propio recibo como vendedor legal, P-30) | Sí (cobro) | — |
| `billing.payment_failed` | `PaymentAttemptFailed` (F8-29, F8-81: día 0 y días 1, 3, 5, 7) | Contactos de facturación | ✉️ 🔔 📱 | Sí (cobro) | Una por intento |
| `billing.payment_recovered` | `SubscriptionRecovered` (F8-47, F8-82) | Contactos de facturación | ✉️ 🔔 | Sí (cobro) | — |
| `billing.subscription_expired` | `SubscriptionExpired` (F8-27, F8-81 día 8) | Contactos de facturación | ✉️ 🔔 | Sí (cobro) | — |
| `billing.invoice_overdue` | Net-30 vencida, días 1, 3, 5 y 7 (F8-83) | Contactos de facturación | ✉️ 🔔 | Sí (cobro) | Una por día de aviso |
| `billing.price_change_notice` | `PriceVersionScheduled` / publicada (P-73, D-028, F8-130 a F8-134): una por suscripción viva alcanzada, ≥ 30 días antes de que le aplique; dice precio actual, nuevo, fecha y que puede darse de baja sin cargo. **También la dispara la importación de una preventa** (`presale:import`, D64): la suscripción importada recibe el aviso del precio con el que renovará | Contactos de facturación | ✉️ 🔔 | Sí (cobro) | Una por suscripción y versión |
| `billing.payment_method_required` | Job de renovación sobre una suscripción importada de la preventa (`PREPAID_IMPORT`) sin medio de pago: 30, 7 y 1 día antes del fin de su período. **No se envía mientras `checkoutOpenedAt` es null** (antes de D-AC no hay dónde cargar un medio de pago); con el fin en D-AC + 30 días, el aviso de 30 días sale el mismo día de D-AC (D72) | Contactos de facturación | ✉️ 🔔 | Sí (cobro) | Una por suscripción, período y umbral |
| `billing.prepaid_coverage_extended` | Job diario `presale:extend-pending-coverage` (D72), en **cada** extensión automática de una cobertura de preventa no piloto mientras el checkout no abrió, y `checkout:open-ars` (paso 3) con el fin definitivo `max(fin actual, D-AC + 30 días)`. Texto: "Extendimos tu cobertura sin cargo hasta el {fecha}" | Contactos de facturación de la organización no piloto | ✉️ | Sí (cobro) | Una por fila de `presaleCoverageExtension` |
| `billing.prepaid_refund_available` | Llega la `coverageStartDeadline` de una preventa de piloto y su cobertura no empezó (`coverageStartsAt` null o futura) (P-94, P-98). Texto: "Llegó la fecha límite de tu año prepago: si quieres, puedes pedir el reembolso completo". Además, "Configuración → Plan" muestra el mismo aviso mientras el derecho exista. Se construye en K6; solo se dispara si D-AC pasa del 2-sep-2028 | Contactos de facturación de la organización piloto | ✉️ 🔔 | Sí (cobro) | Una por venta |
| `billing.price_change_cancelled` | Versión `SCHEDULED` cancelada (D-028, F8-122) | Quienes recibieron el aviso | ✉️ 🔔 | Sí (cobro) | Una por suscripción y versión |
| `billing.refund_completed` | `RefundCompleted` (F8-33) | Contactos de facturación | ✉️ 🔔 | Sí (cobro) | — |
| `billing.education_verification_resolved` | `EducationVerificationResolved` (F8-40) | Quien la pidió | ✉️ 🔔 | Sí (respuesta a su pedido) | — |
| `collaboration.invitation` | `InvitationCreated` (F9.2, F9-01, reenvío F9-08) | El email invitado, tenga o no cuenta | ✉️; con cuenta, también 🔔 📱 | Sí (transaccional) | — |
| `collaboration.invitation_accepted` † | `InvitationAccepted` (F9.3) | Quien invitó | 🔔 | No | 10 min por presentación ("Ana y 2 personas más aceptaron…") |
| `collaboration.presentations_transferred` † | `WorkspaceMemberRemoved` (F9-46) | El Admin que recibe las presentaciones | 🔔 | No | — |
| `collaboration.workspace_joined_via_link` | `WorkspaceMemberJoinedViaLink` (P-151, Fase 9: link de invitación al workspace). Texto: "{Nombre} se unió a {workspace} con el link de invitación" | Admins del workspace | 🔔 📱 (✉️ solo en el resumen diario) | No | 1 h por workspace ("Ana y 2 personas más se unieron…") |
| `collaboration.theme_shared` | `ThemeSharedWithWorkspace` (P-153, Fase 10, en Completo). Texto: "{Nombre} compartió el tema «{tema}» con {workspace}" | Miembros del workspace, menos quien lo compartió | 🔔 | No | Una por tema; "Dejar de compartir" no notifica |
| `comments.mention` | `CommentMentioned` (F9.4, F9-33) | La persona mencionada | 🔔 ✉️ 📱 | No | 10 min por destinatario y presentación |
| `comments.reply` † | `CommentReplied` (F9.4) | Autor del comentario raíz y quienes respondieron en el hilo, menos quien responde | 🔔 📱 (✉️ apagado por defecto) | No | 10 min por hilo |
| `assessments.grades_published` | `GradesPublished` (F12-71) | Cada alumno con intento | 🔔 📱; ✉️ solo si la evaluación tiene "Avisar por email" | No | — |
| `assessments.closed` † | `AssessmentClosed` (F12) | El docente dueño | 🔔 | No | — |
| `admin.education_verification_submitted` | `EducationVerificationSubmitted` (F8.7) | Staff con `education.review` (consola) | 🔔 ✉️ | No | ✉️ agrupado por hora |
| `admin.fiscal_document_rejected` | `FiscalDocumentRejected` (F8-100) | Staff con `billing.fiscal` | 🔔 ✉️ | Sí (operativa) | — |
| `admin.billing_alert` | Alertas de F8 Observabilidad: comprobante `PENDING` > 6 h, conciliación sin resolver > 2 días, ticket WSAA sin renovar, certificado de ARCA < 30 días; y las de precios `billing.price_index.stale` y `billing.price_index.blocked` (F8-129) | Staff con `billing.fiscal`; las de precios, staff con `prices.adjustment_rules` | 🔔 ✉️ | Sí (operativa) | Una por alerta y día |
| `admin.sales_lead` | `SalesLeadSubmitted` (F8-59) | Buzón `TRIBU_SALES_INBOX` | ✉️ | Sí (operativa) | — |

Defaults por categoría para una cuenta nueva (lo que devuelve `GET /api/me/notification-preferences` sin cambios):

| Categoría | Email | Push | Editable |
|---|---|---|---|
| `SECURITY` | Inmediato | Sí | Solo push |
| `BILLING` | Inmediato | Sí | Solo push |
| `PLAN` | Inmediato | Sí | Solo push |
| `COLLABORATION` | Inmediato | Sí | Todo (la invitación sigue saliendo por email igual: es transaccional) |
| `COMMENTS` | Inmediato | Sí | Todo |
| `RESULTS` | Apagado | Sí | Todo |
| `ASSESSMENTS` | Inmediato | Sí | Todo |

El email de una clave sale solo si la clave lo admite **y** la preferencia de su categoría no está en "Apagado". Por eso `comments.reply` no envía email aunque `COMMENTS` esté en "Inmediato": esa clave solo admite email dentro del resumen diario.

## Reglas

Las reglas marcadas con † las propuse yo; Gabriel tiene que validarlas.

- **R-NOT.1 — Un solo camino.** Ningún módulo llama al `Mailer`, al `WebPushSender` ni publica `notification.*` directamente. Todo aviso a una persona nace de un evento de dominio en el outbox, que el módulo `notification` traduce a `Notification`. La prueba de push (NOT-49) tampoco es excepción, que también pasa por `NotificationService`.
- **R-NOT.2 — Catálogo cerrado y tipado.** Una clave nueva exige: entrada en `NOTIFICATION_CATALOG` (contracts), esquema zod de sus parámetros, textos en `es-419` y `en` y su regla de destinatarios. CI falla si falta cualquiera (NOT-01).
- **R-NOT.3 — El dominio no arma textos.** `Notification` guarda `kind` y `params`; los textos se renderizan al mostrar (campana) o al enviar (email y push), en el idioma y huso del destinatario en ese momento (I18N.4).
- **R-NOT.4 — Idempotencia.** Una notificación por `(dedupeKey, recipientKey)`. `dedupeKey` es `{kind}:{eventId}` o, para jobs programados, una clave de negocio (`plan.entitlement_expiring:{grantId}:{threshold}`). `recipientKey` es `user:{id}`, `admin:{id}` o `email:{normalizado}`. Una entrega por `(notificationId, channel, pushSubscriptionId)`. El `Mailer` recibe el `deliveryId` como clave de idempotencia del proveedor.
- **R-NOT.5 — Obligatorias.** En `SECURITY`, `BILLING` y `PLAN`, y en las claves marcadas obligatorias, el email y la campana no se pueden apagar, no respetan la pausa ni los límites de frecuencia ni el resumen. El push sí respeta la preferencia de push.
- **R-NOT.6 — Pausa.** `mutedUntil` en el futuro: las no obligatorias se crean en la campana pero sus push se marcan `SKIPPED (MUTED)` y sus emails inmediatos pasan al resumen si la categoría está en "Resumen diario" o se omiten si está en "Inmediato". Al terminar la pausa no se reenvía lo pausado.
- **R-NOT.7 — Silencio por presentación.** `notificationMute(userId, presentationId)` omite `comments.reply` e `collaboration.invitation_accepted` de esa presentación. No afecta `comments.mention`.
- **R-NOT.8 — Resumen diario.** Un job horario busca a quienes tienen al menos una categoría en "Resumen diario" y cuya hora local (con su `timeZone`) es `digestHour`. Les envía **un** email con las notificaciones **no leídas** de esas categorías creadas desde el último resumen, agrupadas por categoría. Sin contenido, no hay email. Nunca dos resúmenes en el mismo día local.
- **R-NOT.9 — Límites de frecuencia** †. Para no obligatorias, por destinatario: como máximo **6 push cada 10 minutos** (el exceso queda `SKIPPED (RATE_LIMITED)`, solo campana) y **10 emails inmediatos por hora** (el exceso pasa al próximo resumen aunque la preferencia sea "Inmediato"). Se cuentan en el `RateLimiter` de la Fase 1.
- **R-NOT.10 — Agrupación.** Las claves con ventana de agrupación crean una notificación por evento en la campana, pero el email y el push se programan con `notBefore = primera + ventana` y `groupKey`; al ejecutarse se envía **uno** que resume a los hermanos aún no enviados ("Tienes 3 menciones nuevas en «Clase 4»"). El push usa `tag = groupKey`, así el sistema operativo reemplaza la anterior en vez de apilar.
- **R-NOT.11 — Supresión de email.**
  - Rebote duro → `emailSuppression` con alcance `ALL`.
  - 3 rebotes blandos en 7 días → igual que un rebote duro.
  - Queja (marcado como spam) → alcance `NON_TRANSACTIONAL` y las categorías no obligatorias de esa cuenta pasan a "Apagado".
  - Una dirección suprimida con `ALL` solo recibe los emails que la persona pide en ese momento (`security.email_verification`, `security.password_reset`, `security.email_change_requested`, `security.account_deleted`): si los pide, puede que haya arreglado su casilla. La cuenta muestra el banner "No podemos entregarte emails en ana@x.com. Revisa la dirección en Mi cuenta".
  - Cambiar el email de la cuenta no hereda la supresión de la dirección anterior.
- **R-NOT.12 — Baja en un clic.** Todo email de una clave no obligatoria lleva `List-Unsubscribe` (https y mailto) y `List-Unsubscribe-Post: List-Unsubscribe=One-Click` (RFC 8058). El token es un HMAC firmado sin vencimiento con `recipientKey` y `category`. El `POST` da de baja sin sesión y es idempotente. El `GET` solo muestra la página de confirmación y **no cambia nada** (los antivirus de correo abren los links).
- **R-NOT.13 — Push en contexto.** El permiso nunca se pide al cargar una página ni en el onboarding. Solo tras una acción del usuario en los puntos de NOT.6 y con el banner propio antes del diálogo nativo (un "Ahora no" del banner no gasta el diálogo nativo, que el navegador solo deja mostrar pocas veces).
- **R-NOT.14 — Suscripciones push.** Una por dispositivo y navegador (`endpoint` único), como máximo 10 por cuenta (al pasar, se borra la de uso más viejo). El push service responde 404 o 410 → la suscripción se borra en el acto. Cerrar sesión borra la suscripción de ese dispositivo.
- **R-NOT.15 — No molestar a quien está mirando** †. Si el destinatario tiene una pestaña visible con la conexión de tiempo real activa (presencia `user.{id}` en `KeyValueStore`, heartbeat de 30 s), el push se marca `SKIPPED (USER_ACTIVE)` y la UI muestra el `Toast`. Las obligatorias también, porque el toast y el banner ya avisan.
- **R-NOT.16 — Contenido del push.** Título y cuerpo cortos, sin montos, sin emails ni datos personales de terceros más allá del nombre visible (la pantalla bloqueada los muestra). Payload ≤ 3 KB.
- **R-NOT.17 — Reintentos.** Error transitorio (timeout, 429, 5xx): hasta 5 intentos con espera 1, 5, 30, 120 y 360 minutos (o el `Retry-After` si es mayor). Error permanente (dirección inválida, 404/410 de push, 413): sin reintento. Cada clave define `deliveryTtl`: una entrega que no salió antes de vencer queda `SKIPPED (EXPIRED)` (por ejemplo, el push de `results.export_ready` vence a las 24 h).
- **R-NOT.18 — Retención** †. Las notificaciones y sus entregas se borran a los **90 días** de creadas, leídas o no. Los registros fiscales y de cobro no dependen de esto: viven en `billing`.
- **R-NOT.19 — Destinatario que ya no corresponde.** Al entregar se revalida: cuenta borrada → `SKIPPED (RECIPIENT_GONE)`, salvo `security.account_deleted`, que va a la dirección guardada en el evento; perdió acceso a la presentación → `SKIPPED (ACCESS_REVOKED)`; el aviso ya no aplica (por ejemplo, subió de plan y la feature que vencía ahora la incluye) → `SKIPPED (NO_LONGER_APPLIES)`.
- **R-NOT.20 — Audiencias separadas.** `APP` (cuentas de `tribu.app`) y `ADMIN` (cuentas de la consola, P-61) no comparten endpoints, canales de tiempo real ni cookies. Una persona del staff que además usa la app recibe cada aviso solo en la audiencia que corresponde.
- **R-NOT.21 — Privacidad en logs.** Nunca se loguean direcciones de email en claro (se usa un hash), ni `params`, ni endpoints de push completos (solo el host).

## Criterios de aceptación

Nivel: U unitario, C contrato, I integración, E E2E, NF no funcional (ver [[Plan de implementación - Tribu MVP#Criterios de aceptación y tests (trazabilidad)]]).

#### NOT.A — Catálogo, núcleo e idempotencia (desde la Fase 1)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| NOT-01 | El catálogo `NOTIFICATION_CATALOG` | Se corre `notification-catalog.spec` | Cada `NotificationKind` tiene categoría, audiencia, canales permitidos, canales por defecto, `mandatory`, `deliveryTtl`, ventana de agrupación, esquema de `params` y las claves `notifications.{kind}.title` y `.body` (y `email.{kind}.subject` y `.preheader` si admite email) en `es-419` y `en`. Si falta una, falla nombrándola (R-NOT.2) | U | `notification-catalog.spec` |
| NOT-02 | Un evento `CommentMentioned` en el outbox | El dispatcher lo entrega 3 veces (reintento simulado) | Existe **una** `notification`, **un** email en Mailpit y **un** push por suscripción del destinatario (R-NOT.4, cubre F9-33) | I | `notification-idempotency.int › reentrega` |
| NOT-03 | Un evento que notifica a 3 destinatarios | Se procesa | 3 notificaciones con el mismo `dedupeKey` y distinto `recipientKey`; ninguna se duplica si el consumidor se reinicia a mitad | I | `notification-idempotency.int › varios destinatarios` |
| NOT-04 | Un use case que inserta un evento notificable y después falla | La transacción hace rollback | No hay fila en `outbox_event`, ni `notification`, ni email | I | `notification-outbox.int › rollback` |
| NOT-05 | Una notificación creada con la cuenta en español | La cuenta cambia a inglés y abre la campana | El título y el cuerpo se ven en inglés: la fila guarda `kind` y `params`, no texto (R-NOT.3) | I, E | `notification-render.int › idioma al mostrar` |
| NOT-06 | El `Mailer` falla con timeout 2 veces y después acepta | Se entrega un email | La entrega queda `SENT` con `attempts = 3` y en Mailpit hay un solo email; con 5 fallos queda `FAILED` y sube `tribu.notifications.deliveries{status="FAILED"}`; con un error permanente queda `FAILED` sin reintentos (R-NOT.17) | I (FakeClock) | `notification-retry.int` |
| NOT-07 | Un push de `results.export_ready` que no pudo salir | Pasan 24 h | La entrega queda `SKIPPED (EXPIRED)` y no se envía (R-NOT.17) | I (FakeClock) | `notification-retry.int › vencida` |
| NOT-08 | Una notificación pendiente de email para una cuenta / para alguien que perdió el acceso a la presentación | Se borra la cuenta / se revoca el acceso antes del envío | `SKIPPED (RECIPIENT_GONE)` / `SKIPPED (ACCESS_REVOKED)`; la campana del ex colaborador no muestra la notificación (R-NOT.19) | I | `notification-recipient.int` |
| NOT-09 | Las claves `security.*` | Se dispara cada una (registro, olvido de contraseña, cambio de email, cambio de contraseña) | Sale un email por clave al destinatario de la tabla del catálogo; `security.email_changed` va a la dirección **anterior** y `security.email_change_requested` a la **nueva**; ninguna se puede apagar | I | `security-notifications.int` |

#### NOT.B — Preferencias, pausa, resumen, límites y agrupación (desde la Fase 7)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| NOT-10 | Una cuenta nueva | `GET /api/me/notification-preferences` | Devuelve exactamente la tabla de defaults del catálogo, con `locked: true` en el email de `SECURITY`, `BILLING` y `PLAN`, y `mutedUntil: null`, `digestHour: 8` | I | `notification-preferences.int › defaults` |
| NOT-11 | `COMMENTS` con email "Apagado" | Ana es mencionada | Le llega a la campana y el push, y la entrega de email queda `SKIPPED (PREFERENCE)` | I | `notification-preferences.int › email apagado` |
| NOT-12 | Una cuenta | `PATCH /api/me/notification-preferences` con `BILLING` email `OFF` | 409 `NOTIFICATION_CATEGORY_MANDATORY` y nada cambia. En la UI esa celda tiene candado y el tooltip "Estos avisos son obligatorios porque afectan tu cuenta o tus pagos" (R-NOT.5) | I, E | `notification-preferences.int › obligatoria`, `preferences.e2e › candado` |
| NOT-13 | Push de `RESULTS` apagado | Termina una exportación | Hay campana y toast; ninguna entrega push se crea | I | `notification-preferences.int › push apagado` |
| NOT-14 | "Pausar notificaciones · 1 hora" a las 14:40 | A las 15:00 llegan una mención y un `billing.payment_failed` | La mención: campana sí, push `SKIPPED (MUTED)`, email inmediato omitido. El pago fallido: email, campana y push normales. A las 15:40 desaparece el chip "Notificaciones en pausa hasta las 15:40" y no se reenvía lo pausado (R-NOT.6) | I (FakeClock), E | `notification-mute.int`, `mute.e2e` |
| NOT-15 | Ana silenció la presentación «Clase 4» | Responden en un hilo suyo y, aparte, la mencionan en esa presentación | La respuesta no crea notificación; la mención sí, por todos sus canales (R-NOT.7) | I | `notification-mute.int › presentación` |
| NOT-16 | `COMMENTS` en "Resumen diario", `digestHour = 8`, huso `America/Mexico_City` | Recibe 3 menciones durante el día y lee una antes de las 8:00 del día siguiente | A las 8:00 hora de México sale **un** email "Tu resumen de Tribu" con las 2 no leídas y sus links; ninguna tuvo email inmediato. Un día sin pendientes no sale email (R-NOT.8) | I (FakeClock) | `notification-digest.int` |
| NOT-17 | Un resumen enviado a las 8:00 en Buenos Aires | La cuenta cambia el huso a `Europe/Madrid` ese mismo día | No sale un segundo resumen ese día local; el siguiente sale a las 8:00 de Madrid | I (FakeClock) | `notification-digest.int › cambio de huso` |
| NOT-18 | Una cuenta con `COMMENTS` en "Inmediato" | Recibe 11 menciones de presentaciones distintas en una hora y 7 push no obligatorios en 10 minutos | Salen 10 emails; el 11.º queda `DIGESTED` y aparece en el próximo resumen. Salen 6 push; el 7.º queda `SKIPPED (RATE_LIMITED)`. La campana tiene las 11. Las obligatorias no cuentan para el límite (R-NOT.9) | I (FakeClock) | `notification-rate-limit.int` |
| NOT-19 | Ana es mencionada 3 veces en «Clase 4» entre las 10:00 y las 10:06 | Pasa la ventana de 10 minutos | La campana tiene 3 notificaciones; sale **un** email con asunto "Tienes 3 menciones nuevas en «Clase 4»" y **un** push con `tag` del grupo. Una mención a las 10:15 abre un grupo nuevo (R-NOT.10) | I (FakeClock) | `notification-grouping.int` |

#### NOT.C — Centro de notificaciones (desde la Fase 7)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| NOT-20 | Ana con dos pestañas abiertas en `/app` | Se crea una notificación para ella | El contador de las dos pestañas sube en < 1 s (p95) sin recargar, por `notification.created` en `user.{userId}` | E | `notification-bell.e2e › tiempo real` |
| NOT-21 | 45 notificaciones | Abre la campana y después "Ver todas" | La campana muestra las 20 más recientes con punto en las no leídas, ícono de categoría y tiempo relativo. `/app/notifications` carga de a 20 con scroll infinito por cursor `(createdAt, id)` y el filtro "No leídas"; una notificación nueva durante el scroll no duplica ni salta elementos | E, I | `notifications-page.e2e`, `notification-list.int › cursor` |
| NOT-22 | Una notificación no leída de una mención | Se toca | Queda leída, navega a la slide con el comentario abierto y el contador de la otra pestaña baja por `notification.read` | E | `notification-bell.e2e › abrir` |
| NOT-23 | 5 no leídas | "Marcar todo como leído" mientras llega una nueva | Las 5 quedan leídas y el contador queda en 1 (la que llegó después del corte `before`) en todas las pestañas (cubre F9-38) | I, E | `notification-read.int › todas`, `notification-bell.e2e › marcar todo` |
| NOT-24 | Una notificación de Ana | Lucas la pide o la marca leída por id | 404 `NOT_FOUND` (no revela existencia) | I | `notification-access.int` |
| NOT-25 | 150 no leídas | Se mira la campana | El badge dice "99+" y su `aria-label` es "150 notificaciones sin leer"; el cambio de contador se anuncia con `aria-live="polite"`; la lista se recorre con Tab y flechas y Escape la cierra | E | `notification-bell.a11y.e2e` |
| NOT-26 | Ana sin conexión 30 s mientras le llegan 2 notificaciones | Vuelve la conexión | Al reconectar, la campana pide `GET /api/notifications/unread-count` y muestra 2 sin recargar | E | `notification-bell.e2e › resincroniza` |
| NOT-27 | Ana con la pestaña de Tribu visible | Termina su exportación | Ve el `Toast` "Tu archivo está listo" con la acción "Descargar"; la entrega push queda `SKIPPED (USER_ACTIVE)`. Con la pestaña oculta, recibe el push (R-NOT.15, cubre F7-37) | E, I | `notification-toast.e2e`, `notification-presence.int` |
| NOT-28 | Notificaciones de hace 91 y de hace 89 días | Corre el job diario `notification.retention` | Se borran las de 91 días con sus entregas; las de 89 quedan. Correrlo dos veces no cambia nada (R-NOT.18) | I (FakeClock) | `notification-retention.int` |

#### NOT.D — Email (desde la Fase 1)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| NOT-29 | Cada plantilla de email | Se renderiza en `es-419` y `en` con parámetros de ejemplo | Hay versión HTML y texto plano, el HTML pasa la validación de React Email sin errores, el texto del usuario va escapado y el snapshot coincide; no hay strings literales (lint I18N-07) | U | `email-templates.spec` |
| NOT-30 | Un email de `comments.mention` y uno de `billing.payment_failed` | Se envían | `From: Tribu <avisos@mail.tribu.app>`; el de cobro lleva `Reply-To: soporte@tribu.app`; la invitación sale como `"Lucas Pérez vía Tribu" <avisos@mail.tribu.app>`; todos llevan pie con "Por qué recibes este email" y "Gestionar notificaciones" | I | `email-headers.int › remitente` |
| NOT-31 | Un email de una clave no obligatoria y uno obligatorio | Se envían | El no obligatorio tiene `List-Unsubscribe: <https://tribu.app/u/{token}>, <mailto:baja@mail.tribu.app?subject={token}>` y `List-Unsubscribe-Post: List-Unsubscribe=One-Click`, y el pie "Darte de baja de los avisos de {categoría}". El obligatorio no tiene esos headers (R-NOT.12) | I | `email-headers.int › list-unsubscribe` |
| NOT-32 | Un token de baja válido de `COMMENTS` | `POST /api/email/unsubscribe/{token}` sin sesión, dos veces | 200 las dos; `COMMENTS` queda con email `OFF`. `GET /u/{token}` muestra "¿Dejar de recibir por email los avisos de comentarios?" y **no** cambia nada hasta tocar "Darme de baja" (R-NOT.12) | I, E | `unsubscribe.int`, `unsubscribe.e2e` |
| NOT-33 | Un token alterado o de una cuenta borrada | Se usa | 410 `UNSUBSCRIBE_LINK_INVALID`; la página dice "Este link ya no es válido. Puedes gestionar tus avisos desde Mi cuenta" | I | `unsubscribe.int › inválido` |
| NOT-34 | Un webhook de rebote duro para `ana@x.com` | Llega | Se crea `emailSuppression (ALL)`; un `comments.mention` posterior queda `SKIPPED (SUPPRESSED)`; un `security.password_reset` pedido por Ana **sí** se envía; la app muestra el banner "No podemos entregarte emails en ana@x.com…". Si el email era una invitación, el share muestra "No pudimos entregar el email" con "Copiar link" (R-NOT.11, cubre F9-15) | I, E | `mail-feedback.int › rebote duro` |
| NOT-35 | Un webhook de queja de `ana@x.com` | Llega | Supresión `NON_TRANSACTIONAL`; sus categorías no obligatorias pasan a email "Apagado"; `billing.payment_failed` le sigue llegando | I | `mail-feedback.int › queja` |
| NOT-36 | 3 rebotes blandos en 7 días / 2 rebotes blandos | Llegan | Con 3: supresión `ALL`, igual que un rebote duro. Con 2: nada | I (FakeClock) | `mail-feedback.int › blandos` |
| NOT-37 | Un webhook del proveedor con firma inválida / el mismo evento válido dos veces | Llega a `POST /api/webhooks/email/{provider}` | Firma inválida: 401 `WEBHOOK_SIGNATURE_INVALID` sin efectos. Duplicado: 200 y un solo efecto (`emailFeedbackEvent` por `providerEventId`) | I | `mail-feedback.int › firma e idempotencia` |
| NOT-38 | Un `billing.renewal_upcoming` para una cuenta `en` con huso `America/Argentina/Buenos_Aires` | Se envía | Fecha con la zona visible ("Dec 1, 2026, 10:00 AM GMT-3") y monto con `formatMoney` de la moneda del `Money` (I18N-23, I18N-36) | I | `email-renderer.int › cobro` |
| NOT-39 | El dominio de envío de producción | Corre `pnpm email-dns:check` en el pipeline de despliegue | Falla si falta el `include` del proveedor en el SPF de `mail.tribu.app`, el registro DKIM del selector configurado (2048 bits) o un DMARC en `tribu.app` con `rua` y política `quarantine` o `reject` alineada; con todo presente, pasa | NF | `email-dns-check.spec` |

#### NOT.E — Push del navegador (desde la Fase 7)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| NOT-40 | Cualquier página de `/app`, `/join`, `/v/…`, `/e/…` y el onboarding | Se carga | `Notification.requestPermission` y `pushManager.subscribe` no se llaman (espía en Playwright) (R-NOT.13) | E | `push-permission.e2e › nunca al cargar` |
| NOT-41 | Un presentador sin decidir el permiso | Pide una exportación | Aparece `PushPermissionBanner` "¿Te avisamos cuando tu archivo esté listo?". "Ahora no": no aparece otra vez en ese dispositivo por 30 días. "Activar avisos": abre el diálogo nativo; concedido → `POST /api/me/push-subscriptions` y "Listo, te avisaremos aquí"; denegado → el banner no vuelve y en preferencias se lee "Bloqueaste los avisos en este navegador" con los pasos para desbloquearlos | E | `push-permission.e2e › en contexto` |
| NOT-42 | Safari en iPhone sin la app instalada (`display-mode` no `standalone`) / con la app instalada en iOS 16.4 o posterior | Llega a un punto de NOT.6 | Sin instalar: se ve `InstallAppHint` "Para recibir avisos en tu iPhone, agrega Tribu a tu pantalla de inicio" y no se intenta suscribir. Instalada: flujo normal de NOT-41 | E (emulación de UA y `display-mode`) + manual | `push-permission.e2e › ios` |
| NOT-43 | Una cuenta con 2 dispositivos suscritos | Llega una mención con la app cerrada en los dos | Sale un push a cada suscripción. Volver a registrar el mismo `endpoint` actualiza la fila sin duplicarla; la suscripción número 11 borra la de uso más viejo (R-NOT.14) | I | `push-subscriptions.int` |
| NOT-44 | El push service responde 410 / 404 / 429 con `Retry-After: 120` / 413 | Se entrega un push | 410 y 404: la suscripción se borra y la entrega queda `FAILED (GONE)` sin reintentos. 429: se reintenta a los 120 s. 413: `FAILED` sin reintento y log ERROR (R-NOT.14, R-NOT.17) | C, I | `webPushSenderContract`, `push-delivery.int` |
| NOT-45 | Un push de `billing.payment_failed` | Se arma el payload | Contiene `notificationId`, título "No pudimos procesar tu pago", cuerpo sin monto ni medio de pago, `url` a Facturación y `tag`; pesa ≤ 3 KB; sale con `TTL` 86400 y `Urgency: high`. Una mención sale con `Urgency: normal` (R-NOT.16) | U | `push-payload.spec` |
| NOT-46 | Una notificación push mostrada con una pestaña de Tribu abierta en otra ruta / sin pestañas | Se toca | Enfoca esa pestaña y navega a `url` / abre una nueva en `url`; el service worker llama a `POST /api/notifications/read` con el id | E (CDP `ServiceWorker.deliverPushMessage`) | `push-click.e2e` |
| NOT-47 | El navegador rota la suscripción | Se dispara `pushsubscriptionchange` | El service worker se vuelve a suscribir y envía `{ oldEndpoint, subscription }`; la fila vieja se reemplaza y el siguiente push llega al endpoint nuevo | E, I | `push-subscriptions.int › rotación` |
| NOT-48 | Ana suscrita en un navegador compartido | Cierra sesión y entra Lucas | Se borra la suscripción de Ana de ese dispositivo; un aviso para Ana ya no llega ahí; Lucas ve el banner de NOT-41 en su momento (R-NOT.14) | E | `push-logout.e2e` |
| NOT-49 | Un usuario en "Mi cuenta → Notificaciones" | Toca "Enviar una prueba" 4 veces en una hora | Las 3 primeras llegan como "Así se verán tus avisos de Tribu"; la 4.ª da 429 `TOO_MANY_ATTEMPTS` con `retryAfterSeconds` | I | `push-test.int` |
| NOT-50 | La lista "Dispositivos con avisos push" | Se toca "Quitar" en "Chrome en macOS" | `DELETE /api/me/push-subscriptions/{id}` → 204; ese dispositivo deja de recibir; si es el dispositivo actual, el interruptor vuelve a "Activar avisos" | E | `push-devices.e2e` |

#### NOT.F — Cobro, plan y consola (desde las Fases 8.1 y 8)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| NOT-51 | El caso de F8-81 en una organización con 2 Admins y `billingProfile.email = pagos@empresa.com` | El harness avanza hasta el 10-mar | Cada Admin recibe 5 `billing.payment_failed` y 1 `billing.subscription_expired` por email, campana y push; `pagos@empresa.com` recibe los mismos 6 solo por email. Si `billingProfile.email` coincide con el de un Admin, recibe una sola copia (cubre F8-29, F8-81) | I (FakeClock) | `billing-notifications.int › dunning` |
| NOT-52 | Una renovación del 1-dic con `renewalNotice` congelado en ARS 40.000,00 | Corre el job el 24-nov | Sale **un** `billing.renewal_upcoming` por contacto con "Tu suscripción se renueva el 1 dic 2026 por $ 40.000,00"; correr el job otra vez ese día no envía otro (cubre F8-85, D-013) | I (FakeClock) | `billing-notifications.int › renovación` |
| NOT-53 | Un cobro en ARS / una suscripción en USD con Paddle | Se autoriza el comprobante de ARCA / Paddle confirma el pago | ARS: email "Tu factura TRB-2026-000123 está disponible" con links firmados a los dos PDF (comercial y fiscal, F8-31) y campana. Paddle: solo campana; no sale email de Tribu | I | `billing-notifications.int › factura emitida` |
| NOT-54 | Una promoción que da "Exportar a Excel" y "Temas propios" a una organización hasta el 31-mar | Corre `entitlement.expiry-notice` el 24-mar y el 30-mar | Cada día: 2 notificaciones (una por feature, G-36) y, por Admin, **un** email y **un** push: "Tu acceso a Exportar a Excel y Temas propios termina el 31 mar. Pásate a Básico para conservarlo", con la fecha en su huso. Si el 26-mar la organización sube a Pro (que incluye las dos), el aviso del 30-mar queda `SKIPPED (NO_LONGER_APPLIES)` (cubre G-36, GD-3) | I (FakeClock) | `plan-notifications.int › vencimiento` |
| NOT-55 | Un usuario que sube una constancia educativa | Se envía | Las personas del staff con `education.review` ven la notificación en la campana de `admin.tribu.app` (canal `admin.{adminId}`) y reciben un solo email por hora con las pendientes. Un usuario de la app que llama a `/api/admin/notifications` recibe 404 (R-NOT.20) | I, E | `admin-notifications.int`, `admin-bell.e2e` |
| NOT-56 | Un comprobante `REJECTED` (F8-100) y un comprobante `PENDING` hace 6 h | Se detectan | `admin.fiscal_document_rejected` y `admin.billing_alert` para cada persona del staff con `billing.fiscal` por consola y email; la misma alerta no se repite en el mismo día aunque el chequeo corra cada hora | I (FakeClock) | `admin-notifications.int › alertas de cobro` |
| NOT-57 | Un formulario "Hablar con ventas" válido (F8-59) | Se envía | Llega un email a `TRIBU_SALES_INBOX` con `Reply-To` igual al email del lead y su mensaje escapado; el visitante no recibe nada más que la pantalla "Te contactamos en 1 día hábil" | I | `sales-lead.int › aviso` |
| NOT-61 | Una lista de espera con 3 entradas en ARS y 2 en USD | Se ejecuta `checkout:open-ars` | Solo las 3 de ARS reciben `plan.purchase_available` ("Ya puedes comprar Completo"), una por entrada; ejecutar el comando de nuevo no envía otra; las de USD lo reciben recién cuando abre el cobro en USD (D47) | I (FakeClock) | `plan-notifications.int › lista de espera` |
| NOT-62 | Un piloto con 2 Admins | Se ejecuta `pilot:send-founder-notice` | Cada Admin recibe `plan.pilot_founder_offer` por email y campana con "50 % del precio vigente", el monto de referencia por licencia y "30 días después de que abramos la compra en pesos, y nunca antes del {founderNoticeSentAt + 60 días}", sin fecha exacta de fin; queda `founderNoticeSentAt`; repetir el comando no envía otro (P-84) | I | `pilot-notifications.int › aviso fundador` |
| NOT-63 | Dos pilotos con aviso fundador del 1-may-2028 | `checkout:open-ars` corre el 3-jul-2028; después, `pilot:extend-benefit` extiende uno al 20-ago-2028 | Los Admins de los dos reciben `plan.pilot_benefit_end_date` con "Tu acceso de piloto termina el 2 ago 2028"; al extender, los del extendido reciben uno nuevo con el 20 ago 2028; los del otro no reciben nada más | I (FakeClock) | `pilot-notifications.int › fecha de fin` |
| NOT-64 | Una cuenta Admin de su workspace con la prueba de 7 días de Completo que termina el 10-mar | El harness avanza del 3-mar al 10-mar | Recibe **un solo** `plan.entitlement_expiring`, el 9-mar, sin aviso de 7 días (P-86); una cuenta sin organización no genera ninguna notificación de plan (P-67) | I (FakeClock) | `plan-notifications.int › fin de prueba` |
| NOT-67 | Una suscripción importada de la preventa sin medio de pago, con fin de período el 2-ago-2028; `checkoutOpenedAt` null hasta el 3-jul-2028 | El harness avanza del 1-jun al 2-ago-2028 y `checkout:open-ars` corre el 3-jul | Antes del 3-jul no sale ningún `billing.payment_method_required`; el 3-jul sale el de 30 días, el 26-jul el de 7 y el 1-ago el de 1, uno por contacto y umbral; cargar un medio de pago el 27-jul cancela el de 1 día (`SKIPPED (NO_LONGER_APPLIES)`) | I (FakeClock) | `billing-notifications.int › medio de pago de la preventa` |
| NOT-68 | Una venta no piloto con fin el 1-jul-2028 y `checkoutOpenedAt` null; D-AC el 15-jul-2028 | Corre `presale:extend-pending-coverage` el 24-jun (dos veces) y `checkout:open-ars` el 15-jul | El 24-jun sale **un** `billing.prepaid_coverage_extended` por contacto, solo por email, con "Extendimos tu cobertura sin cargo hasta el 31 jul 2028" (la segunda corrida no envía otro); el 15-jul sale otro con el fin definitivo, 14 ago 2028 (D72, PV-19, PV-28) | I (FakeClock) | `billing-notifications.int › extensión de la preventa` |
| NOT-69 | Un piloto con preventa pagada, `coverageStartDeadline` 2-oct-2028 y cobertura sin empezar (D-AC el 16-oct-2028) | El harness llega al 2-oct-2028 | Cada contacto recibe `billing.prepaid_refund_available` por email y campana, una sola vez, y "Configuración → Plan" muestra el aviso con el botón para pedir el reembolso; si la cobertura ya empezó antes de esa fecha (D-AC el 3-jul), no sale nada (P-94, P-98) | I (FakeClock), E | `billing-notifications.int › derecho al reembolso`, `plan-settings.e2e › aviso de reembolso` |
| NOT-70 | Una venta no piloto pagada a 80.000 por licencia en 2027 y una `PriceVersion` vigente de 100.000 | Corre `presale:import` | La suscripción importada recibe **un** `billing.price_change_notice` con el precio de la renovación y su fecha, por email y campana; repetir la importación no envía otro (D64) | I | `billing-notifications.int › aviso de precio al importar` |
| NOT-65 | Un IPC sin publicar 5 días después de su fecha esperada y una regla bloqueada por una propuesta manual abierta (F8-129) | Se detectan | `admin.billing_alert` con `billing.price_index.stale` y con `billing.price_index.blocked` para cada persona del staff con `prices.adjustment_rules`, por consola y email; la misma alerta no se repite en el mismo día | I (FakeClock) | `admin-notifications.int › alertas de precios` |

#### NOT.G — Puertos y observabilidad

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| NOT-58 | Los adapters `SmtpMailer`, `ResendMailer`, `InMemoryMailer`, `VapidWebPushSender`, `InMemoryWebPushSender` y los de `MailDeliveryFeedback` | Corre CI | Cada uno pasa su suite de contrato (`mailerContract`, `webPushSenderContract`, `mailDeliveryFeedbackContract`); los externos, en el job nocturno con sandbox | C | `contracts/*.contract.spec` |
| NOT-59 | El sistema enviando | Se miran las métricas | Existen `tribu.notifications.created{kind}`, `tribu.notifications.deliveries{channel,status,reason}`, `tribu.notifications.delivery.latency{channel}` (del `occurredAt` del evento al envío), `tribu.email.bounce_rate` y `tribu.email.complaint_rate` (24 h) y `tribu.notifications.queue.lag`. Hay alerta con rebotes > 2 % o quejas > 0,1 % en 24 h, o lag > 5 min | I | `notification-metrics.int` |
| NOT-60 | Un use case de cobro | Envía un email llamando al `Mailer` directamente | `dependency-cruiser` falla: solo el módulo `notification` puede importar `MAILER` y `WEB_PUSH_SENDER` (R-NOT.1) | U (lint) | `architecture › notification` |
| NOT-66 | Una cuenta con resumen diario a las 08:00, una notificación de hace 91 días y una mención agrupada pendiente | Se adelanta el `FakeClock` (o el `OffsetClock` de staging) sin que pase tiempo real | Corren por el `DueWorkRunner` según el `Clock`: el resumen sale a las 08:00 locales simuladas, se purga la notificación vieja y la mención agrupada sale en su `notBefore`; ningún vencimiento depende del `startAfter` de pg-boss ni de `now()` en SQL (H-07) | I (FakeClock) | `notification-due-work.int` |


#### NOT.H — Categorías y claves de las decisiones del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| NOT-71 | Un Admin y una Editora de un workspace con el link de invitación activo (P-151) | 3 personas se unen con el link entre las 10:00 y las 10:40 | Solo el Admin recibe `collaboration.workspace_joined_via_link`: 3 en la campana y **un** push a las 11:00 ("Ana y 2 personas más se unieron a {workspace}"); sin email inmediato, solo en el resumen diario si `COLLABORATION` está en "Resumen diario"; con `COLLABORATION` en email "Apagado" y push apagado, solo campana (no obligatoria) | I (FakeClock) | `collaboration-notifications.int › unión por link` |
| NOT-72 | Un workspace en Completo con 4 miembros | Lucas comparte el tema «Institucional» con el workspace y después lo deja de compartir | Los otros 3 reciben **una** `collaboration.theme_shared` en la campana; Lucas no; dejar de compartir no notifica; con la preferencia de push de `COLLABORATION` apagada no hay push (P-153) | I | `collaboration-notifications.int › tema compartido` |
| NOT-73 | Ana confirma "Eliminar cuenta" (P-163), con su dirección suprimida por un rebote duro viejo | Se procesa `AccountDeleted` | Sale **un** email `security.account_deleted` a la dirección guardada en el evento, sin `List-Unsubscribe`, aunque la cuenta ya no exista (no queda `SKIPPED (RECIPIENT_GONE)`) y aunque la dirección tenga supresión `ALL`; no se crea campana ni push; `PATCH` de preferencias no puede apagarla (es `SECURITY`) | I | `security-notifications.int › baja de cuenta` |
| NOT-74 | Una cuenta nueva | Abre "Mi cuenta → Notificaciones" | La tabla tiene exactamente las 7 filas de categorías de NOT.4 con sus nombres visibles ("Espacio de trabajo y accesos", "Comentarios y respuestas", "Resultados de presentaciones"…), sin interruptores por clave; el catálogo no tiene ninguna clave fuera de esas categorías (P-165) | E, U | `preferences.e2e › categorías`, `notification-catalog.spec › categorías` |

## Patrón de diseño usado

```mermaid
flowchart LR
  UC[Use case de cualquier módulo] -->|misma tx| OB[(outbox_event)]
  JOB[Jobs programados<br/>expiry-notice, renewal, dunning] --> OB
  OB --> DISP[OutboxDispatcher pg-boss]
  DISP --> TR[NotificationTrigger<br/>uno por tipo de evento]
  TR -->|NotificationIntent| NS[NotificationService]
  NS -->|tx: notification + deliveries| DB[(Postgres)]
  NS --> POL[DeliveryPolicy<br/>preferencias, pausa, límites, supresión, presencia]
  DB --> Q[pg-boss: notification.deliver]
  Q --> CH{NotificationChannel}
  CH --> INAPP[InAppChannel → RealtimeGateway]
  CH --> EMAIL[EmailChannel → EmailRenderer → Mailer]
  CH --> PUSH[PushChannel → WebPushSender]
  WH[Webhook del proveedor] --> FB[MailDeliveryFeedback] --> SUP[(emailSuppression)]
```

- **Domain events + Transactional Outbox** (arquitectura, camino durable). Los módulos emiten sus eventos de siempre (`CommentMentioned`, `PaymentAttemptFailed`, `GradesPublished`…) y **no saben** que existen las notificaciones: el módulo `notification` depende de los contratos públicos de sus eventos, nunca al revés. Así, sumar un aviso no toca el módulo que lo origina.
- **Strategy para los disparadores**: `NotificationTrigger<E>` por tipo de evento, con `toIntents(event): Promise<NotificationIntent[]>`. Resuelve destinatarios con los use cases públicos de otros módulos (por ejemplo `ListBillingContacts` de `billing`, `ListThreadParticipants` de `collaboration`) y arma `params` validados por el esquema de la clave. Un registro (`Map<eventType, trigger>`) los encuentra; un evento sin trigger se ignora.
- **`NotificationService` (application)**: recibe `NotificationIntent { kind, recipient, params, dedupeKey, groupKey?, organizationId?, presentationId? }`. En una transacción inserta `notification` con `ON CONFLICT DO NOTHING` (idempotencia), pide a la política qué canales corresponden, inserta una `notificationDelivery` por canal (y por suscripción push) y encola `notification.deliver` por entrega con su `notBefore`.
- **Specification / Policy**: `DeliveryPolicy.decide(intent, context)` devuelve, por canal, `DELIVER`, `DIGEST` o `SKIP(reason)`. Concentra catálogo, obligatoriedad, preferencias, pausa, silencio por presentación, límites de frecuencia, supresión y presencia. Es una función pura testeable con una matriz de casos; el contexto lo arma el service.
- **Strategy por canal**: `NotificationChannel` con `channel` y `deliver(delivery): Promise<DeliveryOutcome>`; `InAppChannel`, `EmailChannel` y `PushChannel`. Agregar un canal (por ejemplo Slack o SMS después) es una clase nueva y una columna en preferencias, sin tocar los disparadores.
- **Composite para agrupación y resumen**: `GroupedEmailComposer` y `DigestComposer` arman un email a partir de varias notificaciones con la misma plantilla de lista.
- **Ports & Adapters**:

```ts
export const MAILER = Symbol('Mailer')
export interface Mailer {
  send(message: OutgoingEmail): Promise<MailerResult>
}
export type OutgoingEmail = {
  idempotencyKey: string
  from: EmailAddress
  replyTo?: EmailAddress
  to: EmailAddress
  subject: string
  html: string
  text: string
  headers: Record<string, string>
  tags: { kind: NotificationKind; deliveryId: string }
}
export type MailerResult =
  | { status: 'ACCEPTED'; providerMessageId: string }
  | { status: 'TRANSIENT_ERROR'; retryAfterSeconds?: number; detail: string }
  | { status: 'PERMANENT_ERROR'; detail: string }

export const MAIL_DELIVERY_FEEDBACK = Symbol('MailDeliveryFeedback')
export interface MailDeliveryFeedback {
  parse(request: { headers: Record<string, string>; rawBody: Buffer }): Promise<EmailFeedbackEvent[]>
}
export type EmailFeedbackEvent = {
  providerEventId: string
  providerMessageId: string
  type: 'DELIVERED' | 'HARD_BOUNCE' | 'SOFT_BOUNCE' | 'COMPLAINT'
  email: string
  occurredAt: Date
}

export const WEB_PUSH_SENDER = Symbol('WebPushSender')
export interface WebPushSender {
  send(subscription: PushSubscriptionKeys, payload: PushPayload, options: { ttlSeconds: number; urgency: 'low' | 'normal' | 'high'; topic?: string }): Promise<PushResult>
}
export type PushResult =
  | { status: 'ACCEPTED' }
  | { status: 'GONE' }
  | { status: 'TRANSIENT_ERROR'; retryAfterSeconds?: number; detail: string }
  | { status: 'PERMANENT_ERROR'; detail: string }
```

| Puerto | Adapter propio | Externos previstos | `TRIBU_<PUERTO>_PROVIDER` |
|---|---|---|---|
| `Mailer` | `SmtpMailer` (Mailpit en dev y CI), `InMemoryMailer` (tests) | `ResendMailer` (**producción al lanzar**), `SesMailer`, `PostmarkMailer` | `TRIBU_MAILER_PROVIDER=smtp\|resend\|ses\|memory` |
| `MailDeliveryFeedback` | `NoopMailDeliveryFeedback` (SMTP no tiene webhooks) | `ResendDeliveryFeedback` (firma Svix), `SesDeliveryFeedback` (SNS firmado) | El mismo `TRIBU_MAILER_PROVIDER`: el módulo registra el par |
| `WebPushSender` | `VapidWebPushSender` (librería `web-push`, claves VAPID propias), `InMemoryWebPushSender` | Un servicio administrado (OneSignal u otro) solo si la medición lo justifica | `TRIBU_WEB_PUSH_SENDER_PROVIDER=vapid\|memory\|disabled` |

**Por qué hacen falta exactamente estos puertos y no más:**
- `WebPushSender` es nuevo porque firmar el JWT VAPID, cifrar el payload (RFC 8291) y traducir las respuestas de cada push service (FCM, Mozilla, Apple) es infraestructura intercambiable, y debe poder probarse con una suite de contrato.
- `MailDeliveryFeedback` es un puerto **aparte** del `Mailer` porque es el camino inverso (webhook entrante): verificar la firma y traducir el formato del proveedor es propio de cada uno (ACL), y meter `parseWebhook` en el `Mailer` obligaría a los adapters sin webhooks (SMTP) a implementar un método vacío. Se elige junto con el `Mailer` para que nunca queden desparejados.
- **No** hay puerto para "proveedor de notificaciones" completo (Knock, Novu): lo intercambiable son los canales; la orquestación (catálogo, preferencias, idempotencia) es lógica de negocio nuestra y queda en el módulo.
- **No** hay puerto para el canal en la app: usa `RealtimeGateway` (Fase 1) y Postgres, que ya son intercambiables.
- Se reusan `JobScheduler`/`OutboxDispatcher` (pg-boss), `KeyValueStore` (presencia y contadores), `RateLimiter` y `Clock`.

**Suites de contrato** (`apps/api/test/contracts/`):
- `mailerContract`: entrega HTML y texto plano; respeta `From` con nombre, `Reply-To` y headers arbitrarios (`List-Unsubscribe`, `List-Unsubscribe-Post`); la misma `idempotencyKey` dos veces produce un solo email (en SMTP, por `Message-ID` determinístico y verificación en Mailpit); una dirección sintácticamente inválida da `PERMANENT_ERROR`; un proveedor caído da `TRANSIENT_ERROR`, nunca una excepción sin tipar.
- `mailDeliveryFeedbackContract`: con fixtures firmados de cada proveedor, traduce entregado, rebote duro, rebote blando y queja; una firma inválida lanza `WebhookSignatureInvalid`; un cuerpo con varios eventos devuelve todos.
- `webPushSenderContract`: contra un **push service falso** local (servidor HTTP de test con claves conocidas): el payload llega cifrado `aes128gcm` y se descifra igual; el JWT VAPID tiene `aud` igual al origen del endpoint, `exp` ≤ 24 h y `sub` configurado; envía `TTL`, `Urgency` y `Topic`; 404/410 → `GONE`; 429 y 5xx → `TRANSIENT_ERROR` con `Retry-After`; 413 → `PERMANENT_ERROR`.

**Plantillas de email: React Email (y no MJML).**
- La Fase 9 ya la eligió y el stack es TypeScript de punta a punta: las plantillas son componentes TSX tipados por el esquema de `params` de cada clave, así un parámetro faltante es un error de compilación y no un `{{nombre}}` vacío en producción.
- Traduce con el mismo `createTranslator` de `use-intl/core` y los formatos de `packages/i18n` que usa la API (I18N.4), y el lint de strings literales (I18N-07) ya cubre los `.tsx`.
- `render()` genera HTML compatible con clientes de correo (tablas, estilos en línea) y el texto plano desde el mismo árbol.
- MJML resuelve bien el HTML responsivo, pero su plantilla es un lenguaje aparte (XML + un motor de templates para variables), sin tipos ni i18n compartidos; habría que duplicar formateo y validación.

**Remitente y dominio.**
- Envío desde el subdominio `mail.tribu.app` (aísla la reputación del dominio principal): `Tribu <avisos@mail.tribu.app>`. Cobro: `Reply-To: soporte@tribu.app`. Invitaciones: nombre visible `"{Nombre} vía Tribu"` con la misma dirección.
- **Requisitos de despliegue** (verificados por NOT-39 antes de habilitar producción): SPF con el `include` del proveedor en `mail.tribu.app`; DKIM de 2048 bits con dominio alineado; DMARC en `tribu.app` arrancando en `p=none` con `rua` durante 2 semanas de monitoreo y pasando a `p=quarantine` antes del lanzamiento; Return-Path (MAIL FROM) en un subdominio propio para alinear SPF.
- Proveedor de producción al lanzar: **Resend** (webhooks firmados, idempotencia nativa, buen soporte de React Email). SES queda como alternativa más barata cuando el volumen lo justifique: cambiar es `TRIBU_MAILER_PROVIDER=ses` más el DNS.

**Push sin proveedor.** VAPID es estándar y gratuito: las claves se generan una vez (`TRIBU_VAPID_PUBLIC_KEY`, `TRIBU_VAPID_PRIVATE_KEY`, `TRIBU_VAPID_SUBJECT=mailto:soporte@tribu.app`) y el adapter habla directo con el push service del navegador.

**Estado de iOS (verificado el 27-nov-2026).** Web Push en iPhone y iPad existe desde iOS/iPadOS 16.4 **solo para web apps agregadas a la pantalla de inicio**; en una pestaña de Safari no se puede pedir el permiso, y el pedido tiene que venir de un gesto del usuario. iOS 18.4 sumó Declarative Web Push (también solo para web apps instaladas) y desde iOS 26 todo sitio agregado a inicio abre como web app por defecto. No hay anuncios de cambios en iOS 27. Consecuencias: el manifest de la PWA tiene `scope: "/"` (cubre presentador, alumno y participante), `InstallAppHint` reemplaza al banner en iOS sin instalar (NOT-42), y usamos el push estándar con service worker, que funciona en todos los navegadores; Declarative Web Push queda como mejora posterior.

Fuentes: [WebKit — Web Push for Web Apps on iOS and iPadOS](https://webkit.org/blog/13878/web-push-for-web-apps-on-ios-and-ipados/), [WebKit — Meet Declarative Web Push](https://webkit.org/?p=16535), [WWDC25 — sesión 235](https://developer.apple.com/videos/play/wwdc2025/235), [MobiLoud — PWAs en iOS](https://www.mobiloud.com/blog/progressive-web-apps-ios).

## Contratos (`packages/contracts`)

```ts
export const NotificationCategory = z.enum(['SECURITY', 'BILLING', 'PLAN', 'COLLABORATION', 'COMMENTS', 'RESULTS', 'ASSESSMENTS', 'ADMIN'])
export const NotificationChannel = z.enum(['IN_APP', 'EMAIL', 'PUSH'])
export const NotificationAudience = z.enum(['APP', 'ADMIN'])
export const EmailMode = z.enum(['IMMEDIATE', 'DIGEST', 'OFF'])

export const NotificationKind = z.enum([
  'security.email_verification', 'security.password_reset', 'security.email_change_requested', 'security.email_changed', 'security.password_changed',
  'security.account_deleted',
  'results.export_ready', 'results.export_failed',
  'plan.entitlement_expiring', 'plan.entitlement_ended', 'plan.purchase_available',
  'plan.pilot_founder_offer', 'plan.pilot_benefit_end_date',
  'billing.renewal_upcoming', 'billing.invoice_issued', 'billing.payment_failed', 'billing.payment_recovered', 'billing.subscription_expired',
  'billing.invoice_overdue', 'billing.refund_completed', 'billing.education_verification_resolved',
  'billing.price_change_notice', 'billing.price_change_cancelled', 'billing.payment_method_required',
  'billing.prepaid_coverage_extended', 'billing.prepaid_refund_available',
  'collaboration.invitation', 'collaboration.invitation_accepted', 'collaboration.presentations_transferred',
  'collaboration.workspace_joined_via_link', 'collaboration.theme_shared',
  'comments.mention', 'comments.reply',
  'assessments.grades_published', 'assessments.closed',
  'admin.education_verification_submitted', 'admin.fiscal_document_rejected', 'admin.billing_alert', 'admin.sales_lead',
])

export const NotificationCatalogEntry = z.object({
  category: NotificationCategory,
  audience: NotificationAudience,
  mandatory: z.boolean(),
  allowedChannels: z.array(NotificationChannel),
  defaultChannels: z.array(NotificationChannel),
  emailOnlyInDigest: z.boolean(),
  groupingWindowSeconds: z.number().int().nonnegative(),
  deliveryTtlSeconds: z.number().int().positive(),
  pushUrgency: z.enum(['low', 'normal', 'high']),
  showToast: z.boolean(),
})

export const NotificationParams = z.discriminatedUnion('kind', [
  z.object({ kind: z.literal('comments.mention'), actorName: z.string(), presentationName: z.string(), presentationKey: z.string(), slideId: z.string().uuid(), commentId: z.string().uuid() }),
  z.object({ kind: z.literal('billing.payment_failed'), invoiceNumber: z.string(), attemptNumber: z.number().int().min(1).max(5), nextAttemptAt: z.string().datetime().nullable(), amount: MoneyDto }),
  z.object({ kind: z.literal('plan.entitlement_expiring'), featureKey: z.string(), featureName: LocalizedTextSchema, endsAt: z.string().datetime(), threshold: z.enum(['D7', 'D1']), suggestedPlanName: LocalizedTextSchema.nullable() }),
  z.object({ kind: z.literal('results.export_ready'), exportId: z.string().uuid(), format: z.enum(['XLSX', 'PDF', 'PNG']), presentationName: z.string(), expiresAt: z.string().datetime() }),
])

export const NotificationDto = z.object({
  id: z.string().uuid(),
  kind: NotificationKind,
  category: NotificationCategory,
  params: z.record(z.unknown()),
  linkPath: z.string().max(500).nullable(),
  groupKey: z.string().nullable(),
  createdAt: z.string().datetime(),
  readAt: z.string().datetime().nullable(),
})

export const NotificationPageQuery = z.object({
  cursor: z.string().optional(),
  limit: z.coerce.number().int().min(1).max(50).default(20),
  filter: z.enum(['ALL', 'UNREAD']).default('ALL'),
})
export const NotificationPage = z.object({ items: z.array(NotificationDto), nextCursor: z.string().nullable(), unreadCount: z.number().int() })
export const UnreadCount = z.object({ unreadCount: z.number().int() })

export const MarkNotificationsReadRequest = z.union([
  z.object({ ids: z.array(z.string().uuid()).min(1).max(100) }),
  z.object({ all: z.literal(true), before: z.string().datetime() }),
])

export const CategoryPreference = z.object({ category: NotificationCategory.exclude(['ADMIN']), email: EmailMode, push: z.boolean(), locked: z.boolean() })
export const NotificationPreferences = z.object({
  categories: z.array(CategoryPreference),
  mutedUntil: z.string().datetime().nullable(),
  digestHour: z.number().int().min(0).max(23),
})
export const UpdateNotificationPreferencesRequest = z.object({
  categories: z.array(CategoryPreference.omit({ locked: true })).optional(),
  digestHour: z.number().int().min(0).max(23).optional(),
})
export const MuteNotificationsRequest = z.object({ duration: z.enum(['ONE_HOUR', 'UNTIL_TOMORROW', 'ONE_WEEK', 'OFF']) })

export const PushSubscriptionRequest = z.object({
  endpoint: z.string().url().startsWith('https://').max(1000),
  keys: z.object({ p256dh: z.string().max(200), auth: z.string().max(100) }),
  oldEndpoint: z.string().url().optional(),
  deviceLabel: z.string().max(100),
})
export const PushSubscriptionDto = z.object({ id: z.string().uuid(), deviceLabel: z.string(), isCurrentDevice: z.boolean(), createdAt: z.string().datetime(), lastSuccessAt: z.string().datetime().nullable() })
export const VapidPublicKey = z.object({ publicKey: z.string() })

export const PushPayload = z.object({ notificationId: z.string().uuid(), title: z.string().max(120), body: z.string().max(240), url: z.string().max(500), tag: z.string().max(200) })

export const NotificationEvents = z.discriminatedUnion('type', [
  z.object({ type: z.literal('notification.created'), notification: NotificationDto, unreadCount: z.number().int() }),
  z.object({ type: z.literal('notification.read'), ids: z.array(z.string().uuid()).nullable(), unreadCount: z.number().int() }),
])
```

`NotificationParams` lista las 4 claves de ejemplo; la unión completa tiene una entrada por cada `NotificationKind` y NOT-01 verifica que no falte ninguna.

## Backend (`apps/api`)

Módulo `apps/api/src/modules/notification/`:
- `domain/`: `NotificationKind` y catálogo (reexportados de contracts), `DeliveryPolicy`, `DeliveryOutcome`, `UnsubscribeToken` (VO: HMAC-SHA256 con `TRIBU_UNSUBSCRIBE_SECRET`, base64url), `EmailAddress` (VO normalizado).
- `application/`: `NotificationService`, triggers (uno por evento), `DeliverNotification`, `ListNotifications`, `CountUnreadNotifications`, `MarkNotificationsRead`, `GetNotificationPreferences`, `UpdateNotificationPreferences`, `MuteNotifications`, `MutePresentationNotifications`, `RegisterPushSubscription`, `RemovePushSubscription`, `SendTestPush`, `UnsubscribeByToken`, `IngestMailFeedback`, `SendDailyDigests`, `PurgeOldNotifications`.
- `infrastructure/`: repositorios Drizzle, `EmailRenderer` (React Email + `use-intl/core`), canales, adapters de los tres puertos.
- `interface/`: controllers REST y el controller de webhooks.

### Schema Drizzle (migración del módulo, `0001b_notification_core` en la Fase 1 y `0007b_notification_inbox` en la Fase 7)

```ts
outboxEvent:              id uuid pk, type varchar(80), payload jsonb, occurredAt, dispatchedAt null, attempts int default 0; index(dispatchedAt) where dispatchedAt is null
notification:             id uuid pk, audience varchar(5), recipientKey varchar(270), recipientUserId → user (cascade) null, recipientAdminId uuid null,
                          recipientEmail varchar(254) null, organizationId → organization null, presentationId → presentation (set null) null,
                          kind varchar(60), category varchar(20), params jsonb, linkPath varchar(500) null, groupKey varchar(200) null,
                          dedupeKey varchar(200), sourceEventId uuid null, createdAt, readAt null
                          unique(dedupeKey, recipientKey)
                          index(recipientUserId, createdAt desc, id desc) where audience = 'APP'
                          index(recipientUserId) where readAt is null
                          index(recipientAdminId, createdAt desc, id desc) where audience = 'ADMIN'
                          index(createdAt)
notificationDelivery:     id uuid pk, notificationId → notification (cascade), channel varchar(7), pushSubscriptionId → pushSubscription (set null) null,
                          status varchar(12), reason varchar(20) null, notBefore timestamptz, expiresAt timestamptz, attempts int default 0,
                          providerMessageId varchar(200) null, lastError varchar(500) null, sentAt null, updatedAt
                          unique(notificationId, channel, pushSubscriptionId) nulls not distinct
                          index(providerMessageId)
                          index(status, notBefore) where status in ('PENDING', 'SCHEDULED')
notificationPreference:   userId → user (cascade), category varchar(20), emailMode varchar(9), pushEnabled boolean, updatedAt; pk(userId, category)
notificationSettings:     userId pk → user (cascade), mutedUntil timestamptz null, digestHour smallint default 8, lastDigestLocalDate date null, updatedAt
notificationMute:         userId → user (cascade), presentationId → presentation (cascade), createdAt; pk(userId, presentationId)
pushSubscription:         id uuid pk, userId → user (cascade), endpoint text unique, p256dh varchar(200), auth varchar(100), deviceLabel varchar(100),
                          createdAt, lastSuccessAt null, lastUsedAt; index(userId)
emailSuppression:         email varchar(254) pk, scope varchar(17), reason varchar(12), softBounceCount int default 0, firstSoftBounceAt null, createdAt, updatedAt
emailFeedbackEvent:       providerEventId varchar(200) pk, provider varchar(20), type varchar(12), providerMessageId varchar(200), receivedAt
```

- `status` de entrega: `PENDING`, `SCHEDULED` (con `notBefore` futuro por agrupación o resumen), `SENT`, `DELIVERED` (confirmado por webhook), `BOUNCED`, `COMPLAINED`, `DIGESTED`, `SKIPPED`, `FAILED`.
- `reason`: `PREFERENCE`, `MUTED`, `RATE_LIMITED`, `SUPPRESSED`, `USER_ACTIVE`, `EXPIRED`, `RECIPIENT_GONE`, `ACCESS_REVOKED`, `NO_LONGER_APPLIES`, `GONE`, `GROUPED`.
- La tabla `notification` de la Fase 9 se reemplaza por esta (ver "Cambios a otros documentos").
- `recipientAdminId` apunta a la identidad de la consola (P-61), que vive en el módulo de administración; no hay FK cruzada entre audiencias.

### Endpoints

| Método | Ruta | Actor | Use case |
|---|---|---|---|
| GET | `/api/notifications` | cuenta | `ListNotifications` (`NotificationPageQuery` → `NotificationPage`) |
| GET | `/api/notifications/unread-count` | cuenta | `CountUnreadNotifications` |
| POST | `/api/notifications/read` | cuenta | `MarkNotificationsRead` (por ids o todas hasta `before`) |
| GET · PATCH | `/api/me/notification-preferences` | cuenta | `GetNotificationPreferences`, `UpdateNotificationPreferences` (409 `NOTIFICATION_CATEGORY_MANDATORY`) |
| POST | `/api/me/notification-preferences/mute` | cuenta | `MuteNotifications` |
| PUT · DELETE | `/api/presentations/:id/notification-mute` | cuenta con acceso (`PresentationAccessPolicy` VIEW) | `MutePresentationNotifications` |
| GET | `/api/push/vapid-public-key` | público | devuelve `VapidPublicKey` |
| GET · POST | `/api/me/push-subscriptions` | cuenta | lista / `RegisterPushSubscription` (upsert por `endpoint`, reemplazo por `oldEndpoint`) |
| DELETE | `/api/me/push-subscriptions/:id` | cuenta dueña | `RemovePushSubscription` → 204 |
| POST | `/api/me/push-subscriptions/test` | cuenta (rate limit 3/h) | `SendTestPush` |
| POST | `/api/email/unsubscribe/:token` | público | `UnsubscribeByToken` (RFC 8058; 410 `UNSUBSCRIBE_LINK_INVALID`) |
| POST | `/api/webhooks/email/:provider` | proveedor (firma) | `IngestMailFeedback` (401 `WEBHOOK_SIGNATURE_INVALID`) |
| GET | `/api/admin/notifications` · POST `/api/admin/notifications/read` | Sesión de staff en `admin.tribu.app` | mismos use cases con audiencia `ADMIN` |

El `POST` de baja acepta `application/x-www-form-urlencoded` con `List-Unsubscribe=One-Click` (lo que mandan Gmail y Yahoo) y no requiere CSRF ni sesión: el token es la autorización.

### Jobs (pg-boss)

| Job | Cuándo | Qué hace |
|---|---|---|
| `notification.deliver` | Por entrega; si tiene `notBefore` (agrupación, R-NOT.10) se registra como trabajo vencido (`dueWork`, `dueAt = notBefore`) y la encola el `DueWorkRunner` | Revalida (R-NOT.19), compone (agrupado si corresponde) y llama al canal; aplica R-NOT.17 |
| `notification.digest` | `DueWorkRunner`, cada hora en punto según el `Clock` | `SendDailyDigests` para quienes están en `digestHour` local y no tienen `lastDigestLocalDate` de hoy |
| `notification.retention` | `DueWorkRunner`, diario 03:00 UTC según el `Clock` | `PurgeOldNotifications` (90 días), en lotes de 5.000 |
| `notification.mail-feedback` | Por webhook recibido | Actualiza entrega y supresión; si la notificación era `collaboration.invitation`, emite `InvitationEmailBounced` para que la Fase 9 marque el share |

Qué venció lo decide siempre el `DueWorkRunner` preguntándole al `Clock` (H-07): ninguna regla de negocio usa el `startAfter` de pg-boss ni `now()` en SQL. Así el harness con `FakeClock` y el `OffsetClock` de staging ejercitan el resumen, la retención y la agrupación (NOT-66).

### Variables de entorno

`TRIBU_MAILER_PROVIDER`, `TRIBU_MAIL_FROM`, `TRIBU_MAIL_REPLY_TO_BILLING`, `TRIBU_SALES_INBOX`, `TRIBU_RESEND_API_KEY`, `TRIBU_RESEND_WEBHOOK_SECRET`, `TRIBU_WEB_PUSH_SENDER_PROVIDER`, `TRIBU_VAPID_PUBLIC_KEY`, `TRIBU_VAPID_PRIVATE_KEY`, `TRIBU_VAPID_SUBJECT`, `TRIBU_UNSUBSCRIBE_SECRET`. Todas en `.env.example` con valores de desarrollo (Mailpit, claves VAPID de test). Los nombres siguen `TRIBU_<PORT>_PROVIDER` ([[Arquitectura - Monolito modular hexagonal#Entornos y adapters por variable de entorno (C18, D51; aplicado el 27-nov-2026)]]).

En el entorno `shadow`, `TRIBU_MAILER_PROVIDER=ops-mailbox` y `TRIBU_WEB_PUSH_SENDER_PROVIDER=disabled`: **todo** email, incluidas las `billing.*`, llega al buzón de operación por el adapter `OpsMailboxMailer`. Este módulo no tiene ninguna regla propia para la sombra ni lee el nombre del entorno.

## Frontend

Componentes nuevos en `packages/ui` (las pantallas no definen estilos ni animaciones propias, P-18):

| Componente | Qué hace | Textos (es-419) |
|---|---|---|
| `NotificationBell` | Ícono con badge (1–99, "99+"), `aria-label` con el número completo, `aria-live="polite"`; abre `NotificationPopover` | "Notificaciones", "{count} notificaciones sin leer" |
| `NotificationPopover` | Lista de 20, encabezado con "Marcar todo como leído", pie "Ver todas"; estado vacío | "No tienes notificaciones" |
| `NotificationList` / `NotificationItem` | Ícono por categoría, título y cuerpo renderizados del catálogo con `params`, tiempo relativo, punto de no leída; usado en el popover y en `/app/notifications` | "Todas", "No leídas" |
| `Toast` (existente, Fase 0) | Se dispara con `notification.created` cuando `showToast` y la pestaña está visible | "Ver", "Descargar" |
| `PushPermissionBanner` | Banner en contexto antes del diálogo nativo | "¿Te avisamos cuando tu archivo esté listo?", "Activar avisos", "Ahora no", "Listo, te avisaremos aquí" |
| `InstallAppHint` | Instrucciones para instalar la PWA en iOS | "Para recibir avisos en tu iPhone, agrega Tribu a tu pantalla de inicio" |
| `NotificationPreferencesTable` | Categoría × (Select de email, Toggle de push), candado con `Tooltip` en las obligatorias | "Inmediato", "Resumen diario", "Apagado", "Estos avisos son obligatorios porque afectan tu cuenta o tus pagos" |
| `MuteMenu` + `MutedChip` | Pausa global | "Pausar notificaciones", "1 hora", "Hasta mañana a las 8:00", "1 semana", "Notificaciones en pausa hasta las {hora}", "Reanudar" |
| `PushDeviceList` | Dispositivos suscritos | "Dispositivos con avisos push", "Quitar", "Enviar una prueba", "Este dispositivo" |
| `EmailUndeliverableBanner` | Banner por supresión | "No podemos entregarte emails en {email}. Revisa la dirección en Mi cuenta" |

En `apps/web`:
- Hook `useNotifications()` (TanStack Query + `useLiveChannel('user.{userId}')`): página, contador, `markRead`, resincronización al reconectar.
- Hook `usePushSubscription()`: estado (`unsupported`, `ios-not-installed`, `default`, `granted`, `denied`), `subscribe()` (solo desde un handler de click), `unsubscribe()`.
- Rutas: `/app/notifications`, `/app/settings/notifications`, `/u/[token]` (confirmación de baja, sin sesión).
- Service worker `public/sw.js`: `push` (muestra la notificación con `tag`), `notificationclick` (enfoca o abre, marca leída), `pushsubscriptionchange` (re-suscribe). Se registra en la Fase 7 junto con el manifest de la PWA (`scope: "/"`).
- Cerrar sesión llama a `unsubscribe()` antes de borrar la cookie.
- La consola (`admin.tribu.app`) usa los mismos componentes con otra base URL y otro canal.

## Observabilidad

- **Logs (pino, JSON)**:
  - INFO `notification.created` (`kind`, `notificationId`, `recipientKey` con hash);
  - INFO `notification.delivered` (`channel`, `deliveryId`, `attempts`, latencia, adapter);
  - INFO `notification.skipped` (`channel`, `reason`);
  - WARN `email.bounced` / `email.complained` (hash del email, proveedor), `push.gone` (host del endpoint);
  - ERROR `notification.failed` después del último intento.
  - Nunca `params`, email en claro ni endpoint completo (R-NOT.21).
- **Métricas OTel**:
  - `tribu.notifications.created{kind}` (counter);
  - `tribu.notifications.deliveries{channel,status,reason}` (counter);
  - `tribu.notifications.delivery.latency{channel}` (histograma, del `occurredAt` del evento al `sentAt`; objetivo p95 < 5 s en campana y push, < 60 s en email inmediato);
  - `tribu.email.bounce_rate` y `tribu.email.complaint_rate` (ventana de 24 h, desde los webhooks);
  - `tribu.push.subscriptions` (gauge) y `tribu.push.gone` (counter);
  - `tribu.notifications.queue.lag` (antigüedad de la entrega pendiente más vieja);
  - `tribu.notifications.unsubscribes{category}`.
- **Alertas**: rebotes > 2 % o quejas > 0,1 % en 24 h (Gmail exige < 0,3 %); lag > 5 min; `FAILED` de `SECURITY` o `BILLING` > 0 en 15 min.
- **Health**: `/health` suma el adapter de `Mailer` (en SMTP, conexión; en Resend, credenciales válidas cacheadas 5 min).
- **Soporte**: en la consola, buscar entregas por email (se compara por hash) con estado y motivo, para responder "no me llegó".

## Tests

- **Unitarios**: `DeliveryPolicy` con una matriz (categoría × obligatoria × preferencia × pausa × silencio × límite × supresión × presencia); `UnsubscribeToken` (firma, alteración); `notification-catalog.spec` (NOT-01); `push-payload.spec`; plantillas de email con snapshot en `es-419` y `en`; `DigestComposer` y `GroupedEmailComposer`.
- **Contrato**: `mailerContract` (SMTP contra Mailpit en Testcontainers; memoria; Resend en el nocturno con sandbox), `mailDeliveryFeedbackContract` (fixtures firmados), `webPushSenderContract` (push service falso local).
- **Integración** (Testcontainers Postgres + Redis + Mailpit, `FakeClock`): idempotencia y reentrega, rollback, reintentos y vencimiento, preferencias, pausa, resumen y cambio de huso, límites, agrupación, supresión, webhooks, retención, dunning de 8 días, vencimiento de promociones, audiencia `ADMIN`.
- **E2E (Playwright)**: campana en dos pestañas, marcar todo, página de notificaciones, preferencias con candado, baja desde el link, permiso de push en contexto (con `context.grantPermissions(['notifications'])`), click en push con CDP `ServiceWorker.deliverPushMessage`, cierre de sesión, emulación de iOS sin instalar.
- **Arquitectura**: regla de `dependency-cruiser` (NOT-60).

## Verificación

- [ ] `pnpm turbo lint typecheck test` en verde, incluidas las tres suites de contrato.
- [ ] En Mailpit, cada plantilla en `es-419` y en `en`, en claro y oscuro, con texto plano y los headers de baja en las no obligatorias.
- [ ] Un email real a Gmail desde staging muestra "Cancelar suscripción" junto al remitente y pasa SPF, DKIM y DMARC ("Mostrar original"); mail-tester.com da ≥ 9/10.
- [ ] `pnpm email-dns:check` en verde contra el DNS de producción antes de habilitar el envío.
- [ ] Push en Chrome y Firefox de escritorio, Chrome en Android y un iPhone con la PWA instalada (iOS 16.4 o posterior); en el iPhone sin instalar aparece `InstallAppHint`.
- [ ] Forzar un rebote duro en el sandbox del proveedor y ver la supresión y el banner.
- [ ] Avanzar el reloj de QA por un dunning completo y por el vencimiento de una promoción y contar emails, push y campana.

## Decisiones propias a validar

1. **Adelantar `outbox_event`, el dispatcher y el `Mailer` a la Fase 1** (hoy figuran en las Fases 7 y 9), porque la Fase 1 ya envía emails de auth.
2. **Resend como proveedor de producción** al lanzar (SES como alternativa barata), con envío desde `mail.tribu.app`.
3. **`PLAN` obligatoria** (el aviso GD-3 de 7 y 1 días no se puede apagar por email) por ser un cambio en el servicio contratado.
4. **Claves nuevas** †: `plan.purchase_available`, `security.password_changed`, `security.email_changed` (a la dirección anterior), `results.export_failed`, `plan.entitlement_ended`, `collaboration.invitation_accepted`, `collaboration.presentations_transferred`, `comments.reply` y `assessments.closed`.
5. **Comentarios sin mención en mis presentaciones no notifican**; sí las respuestas en hilos donde participo (sin email por defecto). Así se evita el ruido de presentaciones con muchos colaboradores.
6. **Retención de 90 días** para la campana y las entregas.
7. **Límites**: 6 push cada 10 minutos y 10 emails inmediatos por hora para no obligatorias.
8. **Con Paddle no enviamos email de factura** (Paddle ya manda su recibo como vendedor legal); solo campana.
9. **No mandar push si la persona está mirando la app** (también en obligatorias), mostrando el toast.
10. **Resumen diario apagado por defecto**, hora por defecto 08:00 local, y `RESULTS` sin email por defecto.
11. **PWA con `scope: "/"`** para que presentadores y alumnos también puedan instalarla y recibir push en iOS.
12. **Invitaciones con nombre visible "{Nombre} vía Tribu"** en lugar de solo "Tribu" (F9.2 dice "Remitente: Tribu").

Decididas el 27-nov (ya no se validan): preferencias solo por las categorías de NOT.4 (P-165); claves `collaboration.workspace_joined_via_link` (P-151, a los Admins, no obligatoria), `collaboration.theme_shared` (P-153, no obligatoria) y `security.account_deleted` (P-163, email obligatorio).

## Cambios a otros documentos

No se aplicaron. Quedan listados para cuando Gabriel apruebe esta spec.

- **[[Indice]]**: sumar la fila "Transversal · Notificaciones" en "Estado por fase" (📋).
- **[[Plan de implementación - Tribu MVP]]** ✅ aplicado 27-nov:
  - *Trazabilidad*: fila "Transversal · Notificaciones", prefijo `NOT-{nn}` en la lista y total recalculado (hoy 74 criterios, NOT-01 a NOT-74).
  - *Registro de `ErrorCode`*: los 3 códigos de abajo.
  - *Eventos de tiempo real*: sumar `notification.created` y `notification.read` (canales `user.{userId}` y `admin.{adminId}`); `export.ready` se reemplaza por `notification.created` con `kind = results.export_ready`.
  - *Stack*: sumar React Email y `web-push` en la API.
  - *Estructura*: módulo `notification` en `apps/api/src/modules/`.
- **[[Arquitectura - Monolito modular hexagonal]]** ✅ aplicado 27-nov:
  - Catálogo de puertos: `Mailer` "Introducido en" Fase 9 → **Fase 1** y externo previsto Resend como default de producción; `OutboxDispatcher` Fase 7 → **Fase 1**; filas nuevas `WebPushSender` (Fase 7) y `MailDeliveryFeedback` (Fase 1).
  - Lista de módulos: sumar `notification`.
  - Diagrama "Dos caminos": `DISP --> NotificationService` en lugar de `DISP --> MAIL` directo.
- **[[Spec - Multilenguaje (i18n)]]**: I18N-04 suma `notifications` a los namespaces dinámicos; I18N-37 e I18N-38 aplican a email **y push** (el push también se renderiza al enviar).
- **[[Spec - Sesión en vivo y unión por código|Fase 1]]**:
  - *Depende de*: crea el módulo `notification` (núcleo y email), `outbox_event` y el `Mailer`.
  - R1.11 y F1-78: el email es `security.password_reset`.
  - F1-81: el link de verificación es `security.email_change_requested`; sumar `security.email_changed` a la dirección anterior y `security.password_changed`.
  - `docker compose` ya trae Mailpit: sin cambio.
- **[[Spec - Resultados, historial y exportación|Fase 7]]**:
  - Flujo (línea "al terminar aparece una notificación"), F7-15, F7-37 y patrones: `ExportReady` dispara `results.export_ready` por `NotificationService`; el `ExportToast` escucha `notification.created` de esa clave en vez de `export.ready`.
  - *Depende de / introduce*: esta fase suma la campana, el push y las preferencias (ver "A qué fases aplica").
- **[[Spec - Grilla de planes, promociones y beneficios|Fase 8.1]]**:
  - *Depende de* (línea 23): quitar "Si la Fase 9 no está, los avisos son solo dentro de la app" (el `Mailer` existe desde la Fase 1).
  - G8 y GD-3: el aviso es `plan.entitlement_expiring`; el texto pasa a tú al cargarse: "Pásate a Básico para conservarlo".
  - Job `entitlement.expiry-notice`: escribe `NotificationIntent` en el outbox en vez de llamar al `Mailer`.
  - G-36 se mantiene y NOT-54 detalla el envío agrupado.
- **[[Spec - Planes, límites y cobro|Fase 8]]**:
  - Dunning ("Aviso por email en cada fallo y banner"), F8-29 y F8-81 → `billing.payment_failed` y `billing.subscription_expired`.
  - Net-30 (línea 81, "En Net-30 no hay cobro automático: los días 1, 3, 5 y 7 son avisos") y F8-83 → `billing.invoice_overdue`.
  - Calendario, "Aviso de renovación" (D-013) → `billing.renewal_upcoming`.
  - F8-47 → `billing.payment_recovered`; F8-33 → `billing.refund_completed`; F8-40 → `billing.education_verification_resolved`; F8-59 → `admin.sales_lead`.
  - Comprobante fiscal: sumar `billing.invoice_issued` al autorizar (ARS) y al finalizar (Net-30), sin email en Paddle.
  - Observabilidad, "Alertas": además del monitoreo, generan `admin.billing_alert` y `admin.fiscal_document_rejected` (F8-100).
- **[[Spec - Colaboración y comentarios|Fase 9]]**:
  - *Depende de* e **"Introduce el puerto `Mailer`"** → "Usa el `Mailer` y el módulo `notification` (Fase 1 y 7)".
  - F9.2: el email es `collaboration.invitation`; remitente "{Nombre} vía Tribu" si se aprueba la decisión 12; F9-11, F9-12 y F9-14 quedan y NOT-02 los generaliza; F9-15 (rebote) pasa por `MailDeliveryFeedback` y el evento `InvitationEmailBounced`.
  - F9.4 y F9-33: la mención es `comments.mention`, con agrupación de 10 minutos.
  - **Aviso de comentarios**: hoy la Fase 9 solo notifica menciones. Se suma `comments.reply` (campana y push, sin email por defecto) y el silencio por presentación (NOT-15); los comentarios sin mención en presentaciones propias siguen sin notificar (decisión 5). F9-32 (mención a no colaborador no notifica) se mantiene.
  - F9-38 y "Notificaciones: campana en el header": remitir a esta spec (NOT-20 a NOT-23).
  - Schema: quitar la tabla `notification` (la define esta spec). Endpoints: quitar `GET /api/notifications · POST /read` (los define esta spec).
  - Patrones: `SendInvitationEmail` y `SendMentionEmail` pasan a ser triggers del módulo `notification`.
  - Sumar `collaboration.invitation_accepted` y `collaboration.presentations_transferred` (F9-46).
- **[[Spec - Colaboración y comentarios|Fase 9]]** (27-nov): el link de invitación al workspace (P-151) emite `WorkspaceMemberJoinedViaLink`.
- **[[Spec - Biblioteca, plantillas, temas y onboarding|Fase 10]]** (27-nov): compartir un tema (P-153) emite `ThemeSharedWithWorkspace`; "Eliminar cuenta" (P-163) emite `AccountDeleted` con el email de la cuenta en el evento.
- **[[Spec - Biblioteca, plantillas, temas y onboarding|Fase 10]]**: `AppShell` usa `NotificationBell` de `packages/ui`; el onboarding no pide permiso de push (NOT-40).
- **[[Spec - Evaluaciones|Fase 12]]**:
  - *Depende de* (línea 21, "el puerto de email para avisar la publicación de notas") → módulo `notification`.
  - "Avisar por email cuando publique las notas" controla solo el email de `assessments.grades_published`; la campana y el push salen siempre que el alumno no los haya apagado.
  - F12-71 y el job `assessment.grades-published.email` → trigger de `GradesPublished` con `dedupeKey` por `eventId` + `userId` (se conserva la idempotencia que ya pedía).
  - En la entrega del alumno aparece el `PushPermissionBanner` "¿Te avisamos cuando publiquen tu nota?".
  - Sumar `assessments.closed` al docente.

## Códigos de error nuevos

Agregados al [[Plan de implementación - Tribu MVP#Registro central de `ErrorCode`]] el 27-nov.

| Código | HTTP | Mensaje (es-419) | Mensaje (en) | Detalle | Criterios |
|---|---|---|---|---|---|
| `NOTIFICATION_CATEGORY_MANDATORY` | 409 | Estos avisos son obligatorios y no se pueden apagar por email | These notices are required and can't be turned off by email | Con `category` | NOT-12 |
| `UNSUBSCRIBE_LINK_INVALID` | 410 | Este link ya no es válido. Puedes gestionar tus avisos desde Mi cuenta | This link is no longer valid. You can manage your notifications in My account |  | NOT-33 |
| `WEBHOOK_SIGNATURE_INVALID` | 401 | Firma inválida | Invalid signature | Solo para proveedores; si la Fase 8 ya define un código para webhooks de pago, se unifica con ese | NOT-37 |

Los tres están en el registro central desde el 27-nov-2026 (R0a-2 de [[Plan maestro - Iteración 6]]).
