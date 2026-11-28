---
proyecto: agustina-bermejo-app
tipo: spec
epica: E5
fecha: 2026-11-28
---

# Épica 5 — Brecha y rebanadas (28-nov)

Relevado contra `origin/develop` del 28-nov. **La Fase 1 (Avisos del docente) está completa. La Fase 2 (WhatsApp) tiene el backend entregado pero apagado, sin ninguna pantalla para operarlo ni webhook de estados.** Real: ~85 % (7 de 8 paquetes del tablero, más el backend de WhatsApp que el tablero no cuenta). Para llegar a «cerrada» faltan 3 rebanadas, de las cuales solo 2 se pueden hacer sin tu decisión externa.

## 1. Paquetes y estado

### Fase 1 — Avisos del docente (plan de 7 fases)

| Fase | Estado | Evidencia |
|---|---|---|
| 5.0 Zona horaria explícita | HECHO | plan implementado; ver tablero (6/8 el 14-nov) |
| 5.1 Núcleo de avisos | HECHO | módulo `announcement` (a82615c5c, da882cf75, 894ef6093) |
| 5.2 Segmentación de destinatarios | HECHO | `recipients` por permiso (#1179), read-receipts por sección (#1207) |
| 5.3 Envío programado | HECHO | job del módulo `announcement` |
| 5.4 Frontend, hub y tabla | HECHO | `StaffSectionAnnouncements.jsx`, `StaffAnnouncementReaders.jsx` |
| 5.5 Frontend, alta y edición | HECHO | `AvisoWizard.jsx`, `AvisoEditar.jsx` |
| 5.6 Novedades del alumno y campanita | HECHO | #1190 (pantalla) y #1617 (test exhaustivo de los 93 `NotificationType`), Issue #1170 cerrado |

### Fase 2 — Notificaciones por WhatsApp

| Pieza | Estado | Evidencia |
|---|---|---|
| Interruptor `WHATSAPP_API` por instituto, apagado por defecto | HECHO (backend) | V263, `WhatsAppApiSettingsController`, `ChangeWhatsAppApiSettingService`, #998 |
| Cliente del proveedor, adaptador del canal, outbox, cupo diario | HECHO (backend) | `MetaCloudWhatsAppProvider`, `WhatsAppCloudMessageChannel`, `BroadcastWhatsAppDispatchJob`, V264, #1002 |
| Mapeo de plantillas aprobadas (CRUD) | HECHO (backend) | `WhatsAppTemplateMappingController` en `/institute-settings/notifications/whatsapp/templates` |
| Consentimiento por canal y baja | HECHO | `ContactConsentMatrix` en Mi perfil, página de baja pública (#927, #937) |
| Bulkhead y circuit breaker del canal | HECHO | #1334 |
| **Pantalla para que el Director prenda el canal y cargue las plantillas** | **FALTA** | el Issue #995 prometía «Configuración > Notificaciones»; `DirectorInstitutionSettings.jsx` no tiene sección WhatsApp y el front no llama a ninguno de los dos endpoints |
| **Webhook de estados de entrega y bajas** (`POST /public/whatsapp/webhook`, firma validada, idempotente) | **FALTA** | no existe en el backend; hoy un mensaje queda «enviado» sin saber si se entregó ni si el alumno pidió BAJA por WhatsApp |
| Primer envío real y verificación de tarifa/cupo | PENDIENTE (externo) | depende de la cuenta del proveedor (#933 R3); es del Issue #995 |
| Verificación de número por código (spec original) | NO APLICA | la spec 14-nov lo reemplazó por consentimiento; no se construye (ver pregunta 3) |

Discrepancia a resolver: el Issue #995 dice «WhatsApp por API desde Brevo»; el código habla directo con **Meta Cloud API** (`app.broadcast.providers.whatsapp.meta.*`). Ver pregunta 1.

## 2. Rebanadas propuestas

### E5-R1 — Webhook de WhatsApp: estados de entrega y bajas
- **Tipo:** A (sin pantalla). **Tamaño:** M. **Depende de:** nada (se prueba con servidor simulado). **Revisión:** Opus (seguridad y estados de datos).
- **Alcance:** `POST /public/whatsapp/webhook` (público, `permitAll` documentado): valida la firma `X-Hub-Signature-256` antes de procesar, es idempotente por id de mensaje y responde 200 rápido. Actualiza el `NotificationDelivery` a `DELIVERED` / `FAILED` con el código del proveedor, y registra la baja `REVOKED` en el ledger de consentimiento cuando el alumno responde «BAJA» o bloquea. Más el handshake de verificación (`GET` con challenge) si el proveedor lo exige. Sin migración salvo que falte columna de estado (verificar `NotificationDelivery`).
- **Criterios de aceptación:**
  1. Given un evento con firma inválida o ausente, when llega al webhook, then responde 401 y no cambia ningún dato.
  2. Given un mensaje enviado y un evento «entregado» válido, when llega, then la entrega pasa a `DELIVERED`; given el mismo evento repetido, then no cambia nada y responde 200 (idempotente).
  3. Given un evento «falló» con código de política, when llega, then la entrega queda `FAILED` con el motivo del proveedor y no se reintenta.
  4. Given una respuesta «BAJA» de un destinatario con consentimiento WhatsApp `GRANTED`, when llega, then el consentimiento pasa a `REVOKED` y el próximo envío a esa persona queda `NO_CONSENT`.

### E5-R2 — Sección «WhatsApp» en Ajustes del instituto (interruptor y plantillas)
- **Tipo:** B (cambia `DirectorInstitutionSettings`; ver pregunta 2 por si conviene C). **Tamaño:** M. **Necesita mockup + `ux-advisor`.** **Depende de:** nada técnico (los endpoints ya existen); conviene después de E5-R1 para mostrar el estado real.
- **Alcance:** en Ajustes del instituto, bloque «WhatsApp»: interruptor del canal con confirmación y aviso «solo prender cuando la cuenta y las plantillas estén aprobadas»; lista de plantillas (propia ↔ aprobada por el proveedor, estado, idioma) con alta y edición. Solo `DIRECTOR`. Con el canal apagado, la lista se puede editar igual (se prepara antes de prender). Sin backend nuevo; contrato ya publicado.
- **Criterios de aceptación:**
  1. Given el Director en Ajustes del instituto, when abre el bloque WhatsApp con el canal apagado, then ve el interruptor apagado y el texto de advertencia, y puede cargar plantillas.
  2. Given el Director prende el interruptor, when confirma el diálogo, then el canal queda `enabled`, queda auditado (`institute_setting_change_log`) y el asistente de Comunicaciones empieza a ofrecer WhatsApp.
  3. Given una plantilla en estado no aprobado, when el Director intenta usarla, then el sistema muestra el error traducido (`WhatsappTemplateNotApproved`) y no la ofrece al armar un envío.
  4. Given un usuario que no es Director, when entra a la pantalla, then no ve el bloque ni puede llamar a los endpoints (403).

### E5-R3 — Primer envío real y checklist de habilitación (operativa)
- **Tipo:** A (sin pantalla; es una corrida con la cuenta real más una nota). **Tamaño:** S. **Depende de:** E5-R1, E5-R2 y la decisión externa (cuenta/número/plantilla aprobada, #933 R3).
- **Alcance:** con un único destinatario propio y una plantilla de utilidad aprobada: prender el canal en el ambiente de prueba, enviar, ver `DELIVERED` en la entrega, responder «BAJA» y comprobar la revocación. Dejar el resultado y las tarifas vigentes en el vault (no en el repo). No se prende para más de 50 destinatarios hasta confirmar tarifa y límite (250/24 h).
- **Criterios de aceptación:**
  1. Given el canal prendido y un destinatario con consentimiento, when se confirma un envío de prueba, then la entrega llega a `DELIVERED` y se ve en el detalle del envío.
  2. Given el destinatario responde «BAJA», when llega el evento, then queda `REVOKED` y un segundo envío da `NO_CONSENT`.
  3. Given el cupo diario del proveedor agotado, when se confirma un envío grande, then el excedente sigue al día siguiente sin perder mensajes.

## 3. Tareas de documentación (para el coordinador)

- Nota de la épica: Fase 1 en ✅ completa (5.0 a 5.6); Fase 2 «backend entregado, apagado; faltan webhook y pantalla». Marcar la spec «Notificaciones por WhatsApp» (alcance original con `whatsappNumber` y verificación por código) como **obsoleta**: la reemplaza la Fase 5 de Comunicación masiva.
- `.github/epic-board.json`: E5 pasa de 8 a 10 paquetes (suma R1 y R2; R3 va como paso de #995) para que el tablero refleje lo que falta.
- Corregir el Issue #995: «Brevo» → proveedor real una vez respondida la pregunta 1.

## 4. Preguntas para Gabriel

1. **¿Qué proveedor es el definitivo: Meta Cloud API directo (lo que está implementado) o Brevo (lo que decía el Issue #995)?** Recomiendo **Meta directo**: ya está construido y probado, y Brevo exigiría escribir otro adaptador. Si preferís Brevo, hay que sumar una rebanada A (M) con el adaptador.
2. **¿El interruptor y las plantillas van como bloque dentro de Ajustes del instituto o como pantalla propia «Notificaciones»?** Recomiendo **bloque dentro de Ajustes** (son 2 controles y evita otro ítem de menú).
3. **¿Confirmás que no se construye la verificación del número por código (la spec original)?** Recomiendo **sí, descartarla**: el consentimiento por canal con baja ya cubre el requisito legal y el proveedor valida el destinatario al enviar.
4. **¿Quién paga la tarifa por mensaje y desde cuándo se prende en producción?** Recomiendo **prender en producción solo después de E5-R3 y con la tarifa vigente confirmada**; es una decisión tuya o del instituto, no técnica.

## 5. Recomendación

No cerrar E5 todavía. Hacer **E5-R1** ahora (no depende de nadie), **E5-R2** después de aprobar el mockup, y dejar **E5-R3** atada a la cuenta real. Con R1 y R2 mergeadas la épica queda en ~95 %, y R3 es el único paso externo para cerrarla.
