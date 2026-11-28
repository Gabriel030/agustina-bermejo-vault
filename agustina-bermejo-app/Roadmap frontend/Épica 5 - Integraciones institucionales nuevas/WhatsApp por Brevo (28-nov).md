---
proyecto: agustina-bermejo-app
tipo: spec
epica: E5
fecha: 2026-11-28
relacionado: ["[[Brecha y rebanadas (28-nov)]]", "[[Opciones de infraestructura - gratis a pago (28-nov)]]"]
---

# WhatsApp por Brevo (28-nov)

Decisión de Gabriel del 28-nov: el proveedor de WhatsApp y del correo transaccional es **Brevo**. Esta spec reemplaza a E5-R1, E5-R2 y E5-R3 de [[Brecha y rebanadas (28-nov)]], que estaban pensadas para Meta Cloud API directo. Relevado contra `origin/develop` del 28-nov (solo lectura del código). Todo lo que se afirma sobre la API de Brevo está marcado **no verificado**: no se buscó en la web y hay que contrastarlo con la documentación oficial y con una cuenta real antes de escribir el cliente.

## 1. Qué hay hoy y qué se reusa

### Correo: ya es Brevo

El correo transaccional ya habla con Brevo por dos vías, así que de ese lado no hay migración:

- `BrevoTransactionalEmailGateway` (`shared/mail`) pega a `POST /v3/smtp/email` de la API v3 con el header `api-key`, se activa con `app.mail.transactional.provider=brevo` y falla al arrancar si falta `BREVO_API_KEY`. Hay un `MockTransactionalEmailGateway` para el resto de los casos.
- El SMTP relay (`smtp-relay.brevo.com:587`, `BREVO_SMTP_USERNAME` y `BREVO_SMTP_KEY`) sigue configurado para el `JavaMailSender`, con `CircuitBreakingMailSender` y bulkhead (`resilience.mail.*`).
- El tope diario de la cuenta (`app.broadcast.providers.brevo.daily-limit`=300 y `reserved-for-transactional`=100) ya existe para el correo masivo.

Lo único que se podría sumar al correo es un webhook de rebotes y quejas, pero está fuera de esta spec (ver pregunta 6).

### WhatsApp: hoy habla directo con Meta, apagado y sin pantalla

La cadena entera ya sigue las figuras del equipo, y casi toda se reusa tal cual:

| Pieza | Clase (paquete `notification`) | Figura | Qué pasa con Brevo |
|---|---|---|---|
| Interruptor por instituto | `platform`: `WhatsAppApiSettingsController` (`/institute-settings/notifications/whatsapp`), `WhatsAppApiSettingChanger`, `WhatsAppApiSettingReader`, `InstituteSetting` código `WHATSAPP_API`, auditoría en `institute_setting_change_log` (V263, #998) | Coordinador, especialistas | Se reusa sin cambios |
| ¿Hay proveedor configurado? | `WhatsAppProviderConfiguration` y `EnvironmentWhatsAppProviderConfiguration` (acepta `none` o `meta` más las tres credenciales de Meta) | Herramienta | Cambia: acepta `brevo` y chequea las credenciales de Brevo |
| Canal | `WhatsAppCloudMessageChannel` implementa `MessageChannel` (tipo `WHATSAPP_API`, modo automático, capacidades 1024 caracteres), pasa por `BroadcastChannelGate`, consentimiento y políticas, y encola | Especialista | Se reusa. Nombre engañoso (`Cloud` es de Meta): renombrar a `WhatsAppMessageChannel` en un commit estructural |
| Outbox | `WhatsAppDeliverySender` (`enqueue` y `sendQueued`), `NotificationDelivery` canal `WHATSAPP_API` con `template_name`, `template_language`, `template_variables`, `pricing_category`, `provider_error_code` (V264, #1002) | Especialista, entidad | Se reusa. Falta el estado «entregado» (ver 3.4) |
| Despacho y cupo | `BroadcastWhatsAppDispatchJob`, `WhatsAppProviderSettings` (`app.broadcast.providers.whatsapp.meta.daily-limit`=250) | Máquina, especialista | Se reusa; el cupo se renombra |
| Plantillas | `WhatsAppTemplateResolver`, `WhatsAppTemplateMapping` (tabla `whatsapp_template_mapping`: `provider_template_name`, `language_code`, `status` APPROVED/PENDING/REJECTED, `variable_order`), CRUD en `/institute-settings/notifications/whatsapp/templates` | Especialista, material, coordinador | Se reusa; cambia lo que significa `provider_template_name` (ver 3.3) |
| Puerto del proveedor | `WhatsAppProvider.sendTemplate(to, templateName, languageCode, variables)` devuelve `ProviderReceipt`; excepciones `WhatsAppProviderRejectedException` (política, no se reintenta) y `WhatsAppProviderUnavailableException` (se reintenta) | Interfaz del borde | Se reusa: es el punto donde entra Brevo |
| Cliente de Meta | `MetaCloudWhatsAppProvider` (`notification/delivery/infrastructure`), activo con `app.broadcast.providers.whatsapp.provider=meta`, cuerpo y respuesta no verificados contra Meta (lo dice el reporte de #1002) | Herramienta | Se reemplaza (ver 3.5) |
| Resiliencia | circuito y bulkhead `whatsapp-meta` (`WhatsAppDeliverySender.CIRCUIT_NAME`), env `RESILIENCE_WHATSAPP_META_*` | Herramienta | Se renombra a `whatsapp-provider` |
| Consentimiento y baja | `ContactConsentLedger`, `ConsentChannel`, matriz en Mi perfil (#927), página pública de baja (#937) | Especialista | Se reusa |
| Webhook público | **No hay ninguno de WhatsApp.** El precedente es `/payments/mp-webhook` (`permitAll` en `SecurityConfig`, `RecordMpWebhookEventService`, `MpWebhookRawEventRecorder`, tabla de eventos crudos) | Coordinador, especialista | Se imita el patrón para el webhook de Brevo |
| Pantalla | **No hay**: `DirectorInstitutionSettings.jsx` no tiene sección WhatsApp y el front no llama a ningún endpoint de WhatsApp | | Rebanada con mockup |

Configuración y flags actuales (`application.properties`, documentadas en `deploy/.env.example`): `BROADCAST_WHATSAPP_PROVIDER` (`none` por defecto), `BROADCAST_WHATSAPP_DAILY_LIMIT`=250, `WHATSAPP_META_PHONE_NUMBER_ID`, `WHATSAPP_META_BUSINESS_ACCOUNT_ID`, `WHATSAPP_META_ACCESS_TOKEN` (secreto), `WHATSAPP_META_API_VERSION`=v21.0, `WHATSAPP_META_BASE_URL`, `WHATSAPP_META_DAILY_LIMIT`=250 y los `RESILIENCE_WHATSAPP_META_*`. Hay dos propiedades de cupo (`whatsapp.daily-limit` y `whatsapp.meta.daily-limit`) que el reporte de #1002 ya marcaba para unificar.

Dos hechos del código que condicionan el diseño:

1. **La configuración del proveedor es de entorno, no de instituto.** `institute_setting` es una tabla de un registro por código: el despliegue es de un solo instituto, y lo «por instituto» de hoy es solo el interruptor y las plantillas. No existe ningún lugar donde guardar una credencial en base de datos, y no conviene crearlo (ver 3.2).
2. **`DeliveryStatus` no tiene «entregado».** Los estados son `QUEUED`, `SENT`, `SENT_SIMULATED`, `SUPPRESSED`, `DEFERRED`, `DISCARDED` y `FAILED`. La nota de [[Brecha y rebanadas (28-nov)]] hablaba de pasar a `DELIVERED`; ese estado hay que crearlo.

## 2. Lo que se sabe de la API de WhatsApp de Brevo

**Todo este bloque es no verificado.** Es conocimiento previo, sin consulta a la documentación, y cada punto tiene que confirmarse antes de implementar. Se agrupa por lo que condiciona el diseño.

- **Envío por plantilla** (no verificado): Brevo expone un endpoint transaccional de mensajes de WhatsApp en la API v3 (recuerdo `POST /v3/whatsapp/sendMessage`) que recibe el **id numérico de la plantilla de Brevo**, el número o los números destino y las variables del cuerpo, y devuelve un identificador de mensaje. La plantilla se crea en el panel de Brevo, se envía a aprobación de Meta desde ahí, y recién aprobada se puede usar. La API no tomaría el nombre de la plantilla de Meta ni el idioma por llamada: el idioma queda fijado en la plantilla. Esto cambia el contrato respecto de `sendTemplate(to, templateName, languageCode, variables)`.
- **Mensajes fuera de plantilla** (no verificado): fuera de la ventana de 24 horas de servicio solo se puede mandar plantilla aprobada. Es el mismo criterio de Meta y es el que el sistema ya asume (`WhatsAppTemplateNotApproved`).
- **Autenticación** (no verificado): header `api-key`, el mismo que usa `BrevoTransactionalEmailGateway`. Si la clave de la cuenta sirve para correo y WhatsApp, hay una sola credencial. Puede que la clave tenga que habilitarse o que WhatsApp sea un módulo contratado aparte.
- **Webhooks de estados** (no verificado): Brevo ofrece webhooks de eventos de WhatsApp (enviado, entregado, leído, fallido) configurables desde el panel o la API de webhooks. Hay que confirmar: el nombre y la forma de cada evento, si el cuerpo trae el mismo identificador de mensaje que devolvió el envío, y **cómo se autentica el origen**. No sé si Brevo firma los webhooks de WhatsApp como hace Meta con `X-Hub-Signature-256`; lo más probable es que no, y que se resuelva con un secreto en la URL, un header propio o autenticación básica configurables en la alta del webhook, y eventualmente una lista de IPs de origen. Esta es la incógnita que más pesa sobre el diseño del webhook.
- **Respuestas entrantes y bajas** (no verificado): que Brevo reenvíe al backend los mensajes entrantes (por ejemplo un alumno que contesta «BAJA») no está claro; podría vivir en el módulo de Conversaciones y no en la API de envío. Si no hay webhook de entrantes, la baja por respuesta no se puede implementar por Brevo. Lo que sí sigue funcionando es la baja por enlace: el sistema ya tiene la página pública de baja (#937), y el enlace puede ir en un botón o en el texto de la plantilla.
- **Requisitos de cuenta** (no verificado): se necesita una cuenta de Brevo con el módulo de WhatsApp activo, una cuenta de WhatsApp Business conectada desde Brevo con el flujo de alta de Meta, un **Meta Business Manager verificado** (verificación de empresa con documentación legal del instituto) y un número de teléfono que no esté ya registrado en una app de WhatsApp común. Brevo hace de intermediario del proveedor de la API: hay que confirmar si la cuenta queda a nombre de Brevo o del instituto, y qué pasa con el número si algún día se migra a Meta directo.
- **Límites** (no verificado): el límite de mensajes a usuarios únicos por 24 horas lo fija Meta según la calidad y la verificación del negocio (el 250 de `BROADCAST_WHATSAPP_DAILY_LIMIT` es el escalón inicial de una cuenta nueva, no un dato de Brevo). Brevo puede sumar topes propios por plan y limitar la tasa de la API. Confirmar los dos.
- **Costos** (no verificado): se paga el cargo de Meta por mensaje o conversación según categoría (utilidad, marketing, autenticación, servicio) y país, más lo que cobre Brevo por el módulo (créditos propios o recargo). La nota de E29 estima USD 0,02 a 0,08 por conversación con alta variabilidad y tampoco está verificada. Es la razón de existir de `pricing_category` en la entrega (`UTILITY` o `MARKETING`).
- **Plan gratis** (no verificado): el plan gratis de correo (~300 mails por día) no implica que WhatsApp esté incluido ni gratis.

## 3. Diseño

### 3.1 Un cliente de Brevo detrás del mismo puerto

El puerto `WhatsAppProvider` se mantiene, y se agregan dos clases en el borde (el borde es `notification/delivery/infrastructure`, donde hoy vive el cliente de Meta):

- `BrevoWhatsAppClient`: herramienta (`-Client`), una sola cosa mecánica, hacer el `POST` con `RestClient`, el header `api-key` y los timeouts, y devolver el cuerpo crudo. No decide nada. Mismo armado que `BrevoTransactionalEmailGateway` (misma `api-url` base `app.mail.brevo.api-url`, misma clave).
- `BrevoWhatsAppTranslator`: herramienta (`-Translator`), convierte en el borde: de los parámetros propios (`to`, `templateName`, `languageCode`, `variables`) al cuerpo de Brevo, y de la respuesta y los errores de Brevo a `ProviderReceipt`, `WhatsAppProviderRejectedException` o `WhatsAppProviderUnavailableException`. Ningún tipo de Brevo cruza hacia adentro: los registros de respuesta son privados del borde.

`BrevoWhatsAppProvider` implementa `WhatsAppProvider` y compone las dos. Se activa con `app.broadcast.providers.whatsapp.provider=brevo`, igual que hoy con `meta`. Mantiene la política actual de errores, que se confirma con Brevo: 4xx es rechazo definitivo salvo 429, y 5xx o timeout es reintento. El `WhatsAppDeliverySender` no cambia salvo el nombre del circuito.

### 3.2 Configuración

El proveedor se elige por entorno, no por instituto. Propuesta de variables:

- `BROADCAST_WHATSAPP_PROVIDER=brevo` (valores `none` o `brevo`).
- Se **reusa `BREVO_API_KEY`** (secreto, ya existe, nunca se loguea ni se guarda en base). No se agrega una segunda clave salvo que Brevo exija una separada para WhatsApp (no verificado).
- `BREVO_WHATSAPP_SENDER_NUMBER`: el número de WhatsApp Business conectado en Brevo, si la API lo pide en cada envío (no verificado).
- `BREVO_WHATSAPP_WEBHOOK_SECRET` (secreto): lo que valida el origen del webhook (ver 3.4).
- Un solo cupo diario, `BROADCAST_WHATSAPP_DAILY_LIMIT`; se eliminan `whatsapp.meta.daily-limit`.
- Se renombran `RESILIENCE_WHATSAPP_META_*` a `RESILIENCE_WHATSAPP_*`. Es un cambio de contrato de despliegue: va declarado en el PR y en `deploy/.env.example` (hay un test `test_check_env_example.py` que lo hace cumplir).

`EnvironmentWhatsAppProviderConfiguration.isConfigured()` pasa a ser verdadero cuando el proveedor es `brevo` y están la clave y el número. Mientras no, el interruptor del Director sigue sin poder prenderse (`WhatsappProviderNotConfiguredException`).

**Por qué no hay credenciales por instituto en base de datos:** el despliegue es de un solo instituto, la clave ya vive en el `.env` del servidor junto con la del correo y las demás, y guardar un secreto en una tabla exigiría cifrado en reposo y una pantalla que lo muestre o lo oculte, o sea más superficie de ataque por nada. Lo que sí es por instituto, y ya existe, es el interruptor y las plantillas. Si más adelante el producto sirve a varios institutos por despliegue, ahí se rediseña (ver pregunta 1).

### 3.3 Plantillas: el mapeo cambia de significado

Hoy `provider_template_name` guarda el nombre de la plantilla en Meta y `language_code` el idioma. Con Brevo el identificador natural es el **id numérico de la plantilla en Brevo** (no verificado). Propuesta sin migración: `provider_template_name` guarda ese id como texto (cabe en `varchar(120)`) y el traductor lo convierte a número; `language_code` se mantiene porque `notification_delivery_whatsapp_template_required` y la entrega lo exigen, y queda informativo hasta confirmar si Brevo lo usa. La pantalla lo rotula «Id de la plantilla en Brevo». El estado `APPROVED`/`PENDING`/`REJECTED` lo sigue cargando a mano el Director, porque no se sabe si Brevo expone el estado de aprobación por API (no verificado); si lo expone, sería una mejora posterior (sincronizar el estado en vez de cargarlo).

### 3.4 Webhook de estados y bajas

`POST /public/whatsapp/webhook`, público (`permitAll` documentado en `SecurityConfig`, como el de Mercado Pago). Mismo patrón que el de pagos:

- **Coordinador** (`-Controller`): recibe el cuerpo crudo y los headers, valida el origen y delega. No ramifica sobre negocio.
- **Validación de origen** (herramienta, `-Gatekeeper`): compara en tiempo constante el secreto configurado contra el que llegue en el mecanismo que Brevo permita (header propio, autenticación básica o secreto en la ruta; no verificado). Si Brevo no admite nada de eso, la alternativa es la lista de IPs de origen, que es más frágil. Sin validación válida, 401 y no se toca nada. El cuerpo nunca se confía por sí solo: solo sirve para ubicar una entrega por el identificador de mensaje que devolvió el envío.
- **Registro crudo e idempotencia:** se guarda el evento recibido (misma idea que `MpWebhookReceivedEvent`) con una clave única por identificador de mensaje y tipo de evento, así un reintento de Brevo no cambia nada y se responde 200 rápido.
- **Caso de uso** `ApplyWhatsAppDeliveryEventUseCase`: ubica el `NotificationDelivery` por `provider_message_id`, y aplica la transición con la máquina de estados que ya existe (`DeliveryStatusStateMachine`). El orden de los eventos no está garantizado (llega «leído» antes que «entregado», o duplicado): la transición solo avanza, nunca retrocede.
- **Estado nuevo:** hay que agregar `DELIVERED` (y opcionalmente `READ`) a `DeliveryStatus`, a la máquina de estados y al check de la tabla. Es una migración chica (`scripts/next-migration.sh` da el número; recordar revalidarlo con `--check`). Alternativa más liviana: dejar `SENT` y sumar una columna `delivered_at`; se recomienda el estado nuevo porque es lo que el detalle del envío necesita mostrar.
- **Bajas:** el evento «el alumno respondió BAJA» **solo existe si Brevo lo reenvía** (no verificado). Si existe, se aplica `ContactConsentLedger.recordConsent(..., granted=false)` y el próximo envío da `NO_CONSENT`. Si no existe, el webhook queda solo con estados y la baja sigue siendo por la página pública de baja, con el enlace en la plantilla.
- **Fallos:** un evento «falló» con código de política deja la entrega `FAILED` con `provider_error_code` y no se reintenta.

### 3.5 El código de Meta: borrar

**Recomendación: borrarlo**, en un commit aparte del cambio de comportamiento (Tidy First, aunque técnicamente sea remover una clase seleccionable):

- `MetaCloudWhatsAppProvider` nunca corrió contra Meta real: el reporte de #1002 declara «no verificado contra Meta» la forma del cuerpo, el path de la Graph API y el formato de la respuesta. No es un activo probado, es código supuesto.
- Mantener dos proveedores obliga a mantener dos juegos de variables, dos tests y la rama `meta` en `EnvironmentWhatsAppProviderConfiguration`, para un camino que la decisión del 28-nov descarta.
- El puerto `WhatsAppProvider` queda, así que volver a Meta directo es agregar una clase. La nota de E29 ya fija el disparador para reevaluarlo (más de ~500 conversaciones por mes o necesidad de bot de respuesta). Mientras tanto vive en el historial de git.

Se borran: `MetaCloudWhatsAppProvider`, `MetaCloudWhatsAppProviderTest`, las variables `WHATSAPP_META_*` de `application.properties` y `deploy/.env.example`, y el valor `meta` de la propiedad. Hay que declarar en el PR que el perímetro cambia solo en configuración de despliegue (ningún contrato REST).

## 4. Rebanadas (reemplazan a E5-R1, R2 y R3)

Orden: B1, después B2 (no se pueden probar en real hasta que exista la cuenta, pero sí con servidor simulado), B3 en paralelo con B2 y B4 al final.

### E5-B1: cliente de Brevo, borrado de Meta y cupo único
- **Tipo:** A (sin pantalla). **Tamaño:** M. **Depende de:** ninguna decisión externa para el código; la verificación contra la API real depende de la cuenta (B4). **Revisión:** Opus (integración externa, secretos y contrato de despliegue).
- **Alcance:** commit estructural 1: renombrar `WhatsAppCloudMessageChannel` a `WhatsAppMessageChannel` y el circuito a `whatsapp-provider`. Commit estructural 2: borrar el cliente de Meta y sus variables. Commit de comportamiento: `BrevoWhatsAppClient`, `BrevoWhatsAppTranslator`, `BrevoWhatsAppProvider`, `isConfigured()` con `brevo`, `BREVO_WHATSAPP_SENDER_NUMBER` si corresponde, cupo único, `deploy/.env.example` actualizado. Sin migración.
- **Criterios de aceptación:**
  1. Given `provider=brevo` con clave y número cargados, when el Director consulta el estado del canal, then `providerConfigured` es verdadero y puede prenderlo; given `provider=none` o falta la clave, then es falso y el interruptor da `WhatsappProviderNotConfigured`.
  2. Given una entrega en cola con plantilla aprobada y un servidor de Brevo simulado que responde con identificador de mensaje, when corre el despacho, then la entrega queda `SENT` con ese identificador como `provider_message_id`.
  3. Given el servidor simulado responde 400 con un código de política, when corre el despacho, then la entrega queda `FAILED` con `PROVIDER_REJECTED` y el código del proveedor, y no se reintenta; given responde 503 o no responde, then queda para reintento sin consumir el intento si el circuito está abierto.
  4. Given la clave de Brevo, when se loguea cualquier envío o error, then la clave y el número del alumno no aparecen en ningún mensaje de log.

### E5-B2: webhook de Brevo, estados de entrega y bajas
- **Tipo:** A (sin pantalla). **Tamaño:** M. **Depende de:** B1 y de confirmar con la documentación de Brevo la forma de los eventos y cómo autentica el origen (es lo que define el tamaño real; si Brevo no firma, suma una decisión de seguridad). **Revisión:** Opus (seguridad y estados de datos).
- **Alcance:** `POST /public/whatsapp/webhook` (público documentado), validación de origen, registro crudo idempotente, `ApplyWhatsAppDeliveryEventUseCase`, estado nuevo `DELIVERED` (y `READ` si hace falta), migración del check, baja a `REVOKED` solo si Brevo reenvía entrantes. Alta del webhook en el panel de Brevo con la URL pública (queda para B4 y para el despliegue).
- **Criterios de aceptación:**
  1. Given un evento sin el secreto de origen o con uno inválido, when llega al webhook, then responde 401 y no cambia ningún dato.
  2. Given un mensaje `SENT` y un evento «entregado» válido, when llega, then la entrega pasa a `DELIVERED`; given el mismo evento repetido, then no cambia nada y responde 200.
  3. Given un evento «leído» que llega antes que «entregado», when llegan los dos en ese orden, then la entrega termina en el estado más avanzado y nunca retrocede.
  4. Given un evento «falló» con código de política, when llega, then la entrega queda `FAILED` con el código del proveedor y no se reintenta; given una respuesta «BAJA» de un destinatario con consentimiento `GRANTED` (solo si Brevo reenvía entrantes), then el consentimiento pasa a `REVOKED` y el próximo envío a esa persona da `NO_CONSENT`.

### E5-B3: sección «WhatsApp» en Ajustes del instituto
- **Tipo:** B (cambia `DirectorInstitutionSettings`). **Tamaño:** M. **Lleva mockup** y pasa por `ux-advisor` antes de codificar. **Depende de:** nada técnico (los endpoints de interruptor y plantillas ya están); conviene después de B2 para mostrar el estado real de las entregas.
- **Alcance:** bloque «WhatsApp» solo para `DIRECTOR`: interruptor con diálogo de confirmación y aviso «prender solo cuando la cuenta de Brevo y las plantillas estén aprobadas»; indicador de solo lectura «Conectado a Brevo / Falta configurar en el servidor» tomado de `providerConfigured`, **sin ningún campo para cargar claves** (la clave vive en el servidor); cupo diario informado; lista de plantillas con alta y edición: plantilla propia, «Id de la plantilla en Brevo», estado de aprobación e idioma. Con el canal apagado se pueden editar las plantillas (se preparan antes de prender). El resto de la pantalla no se toca.
- **Criterios de aceptación:**
  1. Given el Director en Ajustes del instituto con el canal apagado y proveedor sin configurar, when abre el bloque, then ve el interruptor deshabilitado con el motivo «falta configurar el proveedor» y puede cargar plantillas.
  2. Given el proveedor configurado, when el Director prende el interruptor y confirma el diálogo, then el canal queda habilitado, queda auditado en `institute_setting_change_log` y el asistente de Comunicaciones empieza a ofrecer WhatsApp.
  3. Given una plantilla en estado no aprobado, when se arma un envío, then no se ofrece, y si se fuerza se muestra el error traducido `WhatsappTemplateNotApproved`.
  4. Given un usuario que no es Director, when entra a la pantalla, then no ve el bloque y las llamadas a los endpoints dan 403.

### E5-B4: primer envío real y checklist de habilitación
- **Tipo:** A (corrida con la cuenta real más una nota en el vault). **Tamaño:** S. **Depende de:** B1, B2, B3 y de las tres cosas externas de la sección 5.
- **Alcance:** con un solo destinatario propio y una plantilla de utilidad aprobada, prender el canal en el ambiente de prueba, enviar, ver `DELIVERED`, comprobar la baja, y dejar en el vault los costos y límites **reales** de la cuenta (que reemplazan a todo lo marcado «no verificado» de la sección 2). No se prende para más de 50 destinatarios hasta confirmar tarifa y límite.
- **Criterios de aceptación:**
  1. Given el canal prendido y un destinatario con consentimiento, when se confirma un envío de prueba, then la entrega llega a `DELIVERED` y se ve en el detalle del envío.
  2. Given el destinatario usa la baja (por respuesta si Brevo la reenvía, o por la página pública), when se intenta un segundo envío, then da `NO_CONSENT`.
  3. Given el cupo diario agotado, when se confirma un envío grande, then el excedente sigue al día siguiente sin perder mensajes.

Equivalencias con lo anterior: R1 pasa a B2 (cambia la firma de Meta por la validación de Brevo y agrega el estado `DELIVERED`), R2 pasa a B3 (agrega el indicador de proveedor y el rótulo del id de plantilla) y R3 pasa a B4. B1 es nueva. El tablero `.github/epic-board.json` de E5 suma B1 y B2 en lugar de R1 y R2, y B4 va como paso de #995. La corrección del Issue #995 deja de ser «Brevo vs. Meta»: queda **Brevo**, y se agrega la lista de requisitos de la sección 5.

## 5. Lo que depende de Gabriel o del instituto

Nada de esto se puede hacer desde el código:

1. **Cuenta de Brevo con el módulo de WhatsApp activo** (y confirmar si el plan gratis lo incluye).
2. **Meta Business Manager verificado a nombre del instituto**, con la documentación legal que Meta pida. Suele ser lo más lento (días a semanas).
3. **Un número de teléfono** dedicado para el WhatsApp Business, que no esté en uso en una app de WhatsApp personal.
4. **Plantillas creadas en Brevo y aprobadas por Meta**, una por cada tipo de aviso que se vaya a mandar (empezando por una de utilidad para la prueba de B4). Los textos y las variables los define el instituto con la lista candidata del Issue #995.
5. **Alta del webhook en el panel de Brevo** apuntando a la URL pública del backend (requiere que el servidor ya sea alcanzable desde afuera; depende de E29).
6. **Validación legal del consentimiento** (bloque C4 del Issue #995): WhatsApp dentro de la aceptación obligatoria para avisos del servicio y casilla propia para promociones.
7. **Quién paga la tarifa y desde cuándo se prende en producción.**

## 6. Preguntas para Gabriel, con recomendación

1. **¿Credenciales de Brevo en el servidor (variables de entorno) o por instituto en base de datos?** Recomiendo **en el servidor**: hay un instituto por despliegue, la clave ya es una variable más, y guardarla en base obliga a cifrado en reposo y a una pantalla que la maneje. Lo único por instituto sigue siendo el interruptor y las plantillas. Cambia la respuesta solo si un mismo despliegue va a atender a varios institutos.
2. **¿Se borra el código de Meta?** Recomiendo **borrar**, en un commit aparte: nunca se verificó contra Meta, duplica configuración y tests, y el puerto queda para volver a Meta directo si el volumen lo justifica (disparador de E29: más de ~500 conversaciones por mes).
3. **¿Una sola clave de Brevo para correo y WhatsApp?** Recomiendo **sí** (reusar `BREVO_API_KEY`), salvo que la documentación de Brevo diga que WhatsApp pide una clave o un scope distinto; en ese caso, una variable aparte.
4. **¿Sin webhook de entrantes se acepta que la baja sea solo por enlace?** Recomiendo **sí**: el enlace a la página pública de baja ya existe y cubre el requisito, y la baja por responder «BAJA» pasa a mejora si Brevo reenvía entrantes. Hay que decidirlo antes de B2 porque cambia su alcance.
5. **¿Estado nuevo `DELIVERED` en `DeliveryStatus` o solo una columna `delivered_at`?** Recomiendo **estado nuevo**, porque el detalle del envío y la máquina de estados lo necesitan; cuesta una migración chica.
6. **¿Se suma ahora el webhook de rebotes y quejas del correo de Brevo?** Recomiendo **no**: es otra épica de entregabilidad, y hoy el tope diario y el circuito alcanzan. Reevaluar cuando haya correo masivo real (disparador de E29: más de 2 % de rebotes o spam en una semana).
7. **¿Verificamos la API de Brevo antes de escribir B1?** Recomiendo **sí, como primer paso de B1**: una pasada por la documentación oficial y una llamada de prueba con la cuenta (sin enviar a nadie), porque el contrato de plantilla (id numérico, idioma, número remitente) cambia la firma del puerto si resulta distinto de lo supuesto acá.
