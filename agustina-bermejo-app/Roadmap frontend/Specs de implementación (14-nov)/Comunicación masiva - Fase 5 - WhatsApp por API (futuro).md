---
proyecto: agustina-bermejo-app
tipo: fase de implementación (futura, solo diseño)
estado: diferida hasta decidir P7 y tener cuenta de Meta; no implementar en la primera entrega (14-nov-2026)
fecha: 2026-11-14
---

# Fase 5 — WhatsApp por API oficial de Meta (futuro)

Plan: [[Comunicación masiva - Plan de implementación]] · Funcional: [[Comunicación masiva - spec funcional]] (3.2 B y C, recomendación 3). Reemplaza a la Fase 2 de la [[Épica 5 - Integraciones institucionales nuevas]] ("Notificaciones por WhatsApp", bloqueada por decisión de proveedor).

## 1. Depende de

Fases 1 y 3 (puerto, consentimiento, Outbox, auditoría y límites). Requisitos **externos**, hoy sin resolver (tareas de Gabriel / del instituto): cuenta de Meta con portfolio de negocio, **número de teléfono propio** del instituto dedicado a la API, **verificación del negocio** (sube el límite de 250 a 2.000 contactos nuevos por 24 h; pasos y tiempos: **no verificado**), **plantillas aprobadas** por Meta, decisión P7 (quién paga la tarifa) y consentimientos WhatsApp ya registrados (Fase 1). **No se arranca** sin estos cuatro.

## 2. Flujos y criterios de aceptación (a confirmar cuando se active)

- Solo se envían **plantillas de utilidad aprobadas** a destinatarios con consentimiento `WHATSAPP_API` `GRANTED`.
- Dado un destinatario sin consentimiento, cuando se confirma, entonces `NO_CONSENT` (igual que en las otras fases).
- Dado que Meta responde que el mensaje no se pudo entregar, entonces `FAILED` con el motivo del proveedor, sin reintentos por errores de política (solo por errores transitorios).
- Dado el límite de mensajería del número (250 / 2.000 / …), cuando el cupo diario se agota, entonces continúa al día siguiente (mismo mecanismo de la Fase 3, con `daily-limit` del proveedor `meta`).
- Dado un destinatario que responde "BAJA" o bloquea al número, cuando llega el aviso del proveedor, entonces se registra la baja `REVOKED` (webhook, ver 4).
- Respuestas de alumnos: **fuera de alcance** (bandeja de conversaciones).

## 3. Patrón de diseño usado

- **Strategy/Adapter**: `WhatsAppCloudMessageChannel implements MessageChannel` (`AUTOMATIC`, `requiresOptIn = true`, `supportsTemplates = true`) — **reutiliza el puerto de la Fase 1 sin cambiarlo**; si hiciera falta cambiarlo, es señal de que el puerto estuvo mal diseñado y se corrige en la Fase 1 antes de implementar.
- **Outbox** de la Fase 3, con `category = BROADCAST` y `channel = WHATSAPP_API` (requiere ampliar el `check` de `notification_delivery.channel`, que hoy solo admite `IN_APP` y `EMAIL`: migración análoga a V187).
- **Anti-corruption layer**: DTOs del proveedor aislados en el adaptador; ningún tipo de Meta sale del paquete del canal.
- **Circuit breaker** existente (`CircuitBreakerFactory`) con un breaker propio para este proveedor.

## 4. Diseño técnico

Configuración: `app.broadcast.providers.meta.{phone-number-id, business-account-id, access-token, daily-limit}`; el token va en variables de entorno, **nunca** en el repo ni en logs.

```
WhatsAppCloudClient.sendTemplate(phoneNumberId, to, templateName, languageCode, components): ProviderReceipt
WhatsAppTemplateRegistry.templateFor(messageTemplateId): ApprovedTemplate   // nombre y estado de aprobación en Meta
WhatsAppWebhookController  POST /public/whatsapp/webhook                    // estados de entrega y bajas; firma X-Hub-Signature-256 validada
```

- Las plantillas se aprueban **fuera** del sistema (en Meta); acá solo se guarda la correspondencia `message_template` ↔ plantilla aprobada. Variables posicionales mapeadas a las de la Fase 2.
- El webhook valida la firma antes de procesar, es idempotente por `message id`, y responde 200 rápido.
- Costo: se registra la categoría de cada mensaje para estimar gasto mensual (Meta cobra por mensaje entregado según categoría y país; tarifas de Argentina **no verificadas**, ver funcional 3.2).

Migración prevista: ampliar `check` de `notification_delivery.channel`, agregar `provider_error_code`, tabla `whatsapp_template_mapping`.

## 5. Tests (a escribir cuando se active)

`WhatsAppCloudClientTest` con servidor simulado (éxito, 4xx de política, 5xx, timeout), `WhatsAppWebhookSignatureTest` (firma válida e inválida, replay), `WhatsAppApiBroadcastIT` (consentimiento, cupo diario, reintentos), `TemplateMappingTest`, y un test de contrato que verifica que `WhatsAppCloudMessageChannel` cumple el mismo contrato de `MessageChannelContractTest` que los otros canales.

## 6. Verificación (cuando se active)

Número de prueba de Meta con 1 destinatario propio; plantilla de utilidad aprobada; confirmar la tarifa real de Argentina en la tarifa vigente de Meta antes de habilitar a más de 50 destinatarios; confirmar el límite de 250/24 h y el paso a 2.000.

## 7. Decisión pendiente

P7 de la funcional. Mientras no se resuelva, el canal no se registra en `ChannelRegistry` y la pantalla ni lo ofrece.
