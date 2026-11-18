---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: borrador (14-nov-2026)
fecha: 2026-11-14
---

# Fase 3 — Envío masivo por correo: cola, límite diario, reintentos, auditoría y registro

Plan: [[Comunicación masiva - Plan de implementación]] · Funcional: [[Comunicación masiva - spec funcional]] (5.4, 5.7, 5.8, F1 pasos 6-7, F4).

## 1. Depende de

[[Comunicación masiva - Fase 1 - Puerto de canales y consentimiento]] y [[Comunicación masiva - Fase 2 - Segmentos, plantillas y vista previa]]. Completa dos huecos existentes: el **gateway transaccional real** (hoy solo `MockTransactionalEmailGateway`; `app.mail.transactional.provider` distinto de `mock` impide arrancar) y el uso de `DeliveryStatusReason.DAILY_CAP_REACHED`, que existe pero no tiene un tope diario por proveedor para avisos. Coordinar con la tarea I1 de la Épica 29 (cuenta Brevo, dominio, SPF/DKIM): esta fase **no** crea la cuenta (es tarea de Gabriel). **Queda sin resolver**: WhatsApp (Fases 4 y 5).

## 2. Flujos y criterios de aceptación

- **Confirmar**: `POST /broadcasts/{id}/confirm` congela destinatarios (`RecipientFreezer`), pasa a `CONFIRMED`, encola y audita. Dado un envío sin destinatarios elegibles, cuando se confirma, entonces 409.
- **Despacho con tope diario**: ver los criterios de aceptación de la funcional (200 + 200 + 100 sin repetidos).
- **El tope se comparte con los transaccionales**: dado un límite total de 300 con reserva de 100 y 120 mails transaccionales ya enviados hoy, cuando corre el despacho, entonces el masivo envía como máximo `300 − max(120, 100) − masivos ya enviados`; los transaccionales nunca se retrasan por el masivo.
- **Reintentos**: error del proveedor → reintenta hasta 3 veces (`EmailDeliveryChannel.MAX_SEND_ATTEMPTS`); luego `FAILED` con `PROVIDER_ERROR`. Circuito abierto → no consume intentos (comportamiento existente).
- **Baja entre confirmar y enviar**: dado un destinatario que se da de baja después de confirmar, cuando le toca, entonces se suprime con `OPTED_OUT` y no se envía.
- **Cancelar**: los `QUEUED` y `DEFERRED` pasan a `DISCARDED`; los `SENT` no se tocan.
- **Fecha estimada**: la respuesta del envío incluye `estimatedCompletionDate` calculada con pendientes y cupo diario.
- **Registro**: lista de envíos y detalle por destinatario; el Director ve quién creó y confirmó.
- **Auditoría**: crear, confirmar, cancelar y cambio de consentimiento por el personal quedan en `audit_log` y se ven en la pantalla de auditoría existente.

### Componentes a usar

| Bloque | Componente |
|---|---|
| Lista de envíos | `DataTable` en `GlassCard`, `StatusPill` por estado |
| Avance | `ProgressBar` (con `label` "120 de 500 enviados"), `StatCard` (enviados / fallidos / excluidos / pendientes) |
| Filtros | `KpiFilterChip` o `ChoiceChip` por estado |
| Revisión y confirmación | `Stepper` paso final + `Dialog` ("Se enviará a 72 personas en 3 días. Esta acción no se puede deshacer, pero podés cancelar los pendientes.") |
| Cancelar | `Button variant="destructive"` + `ModalMotivo` (pide motivo) |
| Estados | `Skeleton`, `EmptyState`, `LoadErrorState`, `toast` |
Mockup (Artifact) por `ux-advisor` antes de codificar. Ruta nueva bajo Director y Administrativo (`routes/roleConfig.js`), sin componentes nuevos previstos.

## 3. Patrón de diseño usado

- **Outbox** (decisión ya tomada en la memoria del proyecto: sin broker externo): `broadcast_recipient` + `notification_delivery` son la cola; el job la drena. Se **reutiliza tal cual** el mecanismo de `AnnouncementEmailDispatchJob`/`EmailDeliveryChannel` (`findDispatchableIds`, `for update skip locked`, `recordFailedAttempt`).
- **Adapter** del gateway: `BrevoTransactionalEmailGateway implements TransactionalEmailGateway`, elegido por `app.mail.transactional.provider=brevo`; `mock` sigue por defecto. Cambiar a SES = otra clase con otro valor, sin tocar el resto.
- **State machine** del envío (`BroadcastStatusStateMachine`, mismo estilo que `DeliveryStatusStateMachine`): transiciones válidas explícitas y excepción en las inválidas.
- **Strategy** para el cálculo de cupo (`DailyQuotaCalculator`) por proveedor.
- **Domain event** `BroadcastConfirmedEvent` (ids planos) solo si otro módulo debe reaccionar; hoy no hace falta: no se agrega.

## 4. Entidades, DTOs y endpoints

Configuración (v1, sin migración): 

```
app.broadcast.email.provider=brevo
app.broadcast.providers.brevo.daily-limit=300
app.broadcast.providers.brevo.reserved-for-transactional=100
app.broadcast.dispatch.max-per-run=100
```

Si Dirección necesita editarlo desde pantalla, evoluciona a `configuration_version` (scope nuevo), pero no antes: hay un despliegue por instituto y lo administra Plataforma.

Nuevas acciones de auditoría (extienden `AuditAction`/`AuditEntityType`): `BROADCAST_CREATED`, `BROADCAST_CONFIRMED`, `BROADCAST_CANCELLED`, `CONTACT_CONSENT_CHANGED_BY_STAFF`; entidad `BROADCAST`. `before_value`/`after_value` son `varchar(100)`: guardar solo estado, nunca el cuerpo del mensaje.

Endpoints (`hasAnyRole('DIRECTOR','ADMINISTRATIVO')`):

| Método y ruta | Qué hace |
|---|---|
| `POST /broadcasts/{id}/confirm` | Congela, encola, audita |
| `POST /broadcasts/{id}/cancel` | Body `{ reason }`; descarta pendientes |
| `GET /broadcasts` | Lista paginada con conteos |
| `GET /broadcasts/{id}` | Detalle con `estimatedCompletionDate`, conteos por estado |
| `GET /broadcasts/{id}/recipients?status=` | Paginado, direcciones enmascaradas |

Header `List-Unsubscribe` y el enlace `{{linkBaja}}` en el pie de todo mail masivo (`UnsubscribeTokenIssuer` de la Fase 1). Que Brevo por SMTP/API respete el header: **no verificado**; se prueba en la verificación.

## 5. Servicios de dominio

```
BroadcastConfirmer.confirm(broadcastId, actor): ConfirmedBroadcast   // @Transactional aquí (especialista), no en el use case
BroadcastCanceller.cancel(broadcastId, reason, actor)
BroadcastDailyQuota.remainingToday(providerKey, now): int            // límite − max(enviados transaccionales hoy, reserva) − enviados masivos hoy
BroadcastEmailDispatchJob.run()                                      // @Scheduled(cron = "0 * * * * *") + @SchedulerLock, tope por corrida
BroadcastProgressUpdater.refresh(broadcastId)                        // SENDING → COMPLETED cuando no quedan pendientes
BrevoTransactionalEmailGateway.send(TransactionalEmail)              // API HTTP v3 o SMTP; devuelve EmailDeliveryReceipt(messageId, simulated=false)
```

El job: toma `BROADCAST` + `EMAIL` + `QUEUED/DEFERRED` con `scheduled_for <= hoy`, hasta `min(remainingToday, max-per-run)`; lo que no entra no se toca (queda para mañana, sin consumir intentos). **No** usa la ventana horaria de cobranza (09:00–11:00): los masivos tienen su propia franja configurable (a definir con P2; por defecto 09:00–20:00).

## 6. Repositorios y excepciones

`NotificationDeliveryRepository.countSentSince(channel, since)` (nuevo, por proveedor/día; índice `idx_notification_delivery_dispatch` ya cubre canal/estado/fecha: **medir** antes de agregar otro). `InvalidBroadcastStatusTransitionException` (409), `BroadcastNotConfirmableException`.

## 7. Migración

```sql
alter table notification_delivery drop constraint notification_delivery_category_check;
alter table notification_delivery add constraint notification_delivery_category_check
    check (category in ('COLLECTION_REMINDER', 'ANNOUNCEMENT', 'BROADCAST'));

alter table audit_log drop constraint ck_audit_log_action;
alter table audit_log drop constraint ck_audit_log_entity_type;
-- recrear ambos con la lista vigente + BROADCAST_CREATED, BROADCAST_CONFIRMED, BROADCAST_CANCELLED,
-- CONTACT_CONSENT_CHANGED_BY_STAFF y la entidad BROADCAST (molde: V246__audit_log_stage_2_3_actions.sql)
```

Atención: `category varchar(30)` en `notification_delivery` alcanza para `BROADCAST`. Antes de escribir la migración volver a leer la última versión de `ck_audit_log_*` en `origin/develop` (otra rama puede haberla ampliado).

## 8. Tests

Unitarios: `BroadcastStatusStateMachineTest` (todas las transiciones válidas y una por cada inválida), `BroadcastDailyQuotaTest` (`reservesTransactionalCapacity`, `neverNegative`, `countsOnlyTodayInConfiguredTimezone`), `EstimatedCompletionTest`.
Integración (Postgres + `Clock` fijo; **escenarios temporales** al estilo del motor de cuotas):
- `BroadcastDispatchOverThreeDaysIT`: 500 destinatarios, límite 200 → días 1/2/3 envían 200/200/100, sin repetidos, estado `COMPLETED`.
- `BroadcastDispatchSharesQuotaWithTransactionalIT`.
- `BroadcastRetryIT` (`retriesThreeTimesThenFails`, `openCircuitDoesNotConsumeAttempts`).
- `BroadcastOptOutBetweenConfirmAndSendIT`.
- `BroadcastCancelIT` (`pendingDiscardedSentKept`).
- `BroadcastConfirmIdempotencyIT` (doble clic = una sola cola; `dedup_key`).
- `BroadcastConcurrentWorkersIT` (dos jobs a la vez no duplican: `skip locked`).
- `BroadcastAuditIT` (acciones y actor).
- `BrevoTransactionalEmailGatewayTest` con servidor HTTP simulado: éxito, 4xx (no reintenta), 5xx/timeout (reintenta).
- `ModularityTest`, ArchUnit, y el test existente que impide arrancar con un `provider` sin bean sigue verde.
Frontend: lista y detalle con estados, confirmar con `Dialog`, cancelar con motivo, errores 409 con `toast`.

## 9. Observabilidad

Logs `info` con `broadcastId`, estado y conteos (nunca el cuerpo ni la dirección completa); `warn` cuando el cupo se agota con pendientes y cuando el proveedor rechaza; `error` solo para fallos inesperados del job. Métricas Micrometer: `broadcast_messages_total{channel,status}`, `broadcast_pending{channel}` (gauge), `broadcast_daily_quota_remaining{provider}` (gauge) y `ScheduledJobFailureCounter` para el job (patrón de `EmailDeliveryDispatchJob`). Para soporte: con el `broadcastId` alcanza para ver estado, conteos, último error por destinatario (`status_reason`) y por qué un envío "no avanza" (cupo agotado vs. proveedor caído vs. circuito abierto).

## 10. Verificación

- CI local completo.
- Con `TRANSACTIONAL_MAIL_PROVIDER=mock`: envío de 30 destinatarios con límite 10 → 3 días simulando el reloj; confirmar registros y audit log.
- Con cuenta Brevo real y dominio verificado (tarea I1): enviar a 3 casillas propias (Gmail, Outlook, institucional), verificar remitente, pie de baja y que el enlace de baja funciona; revisar que el mail no cae en spam; confirmar en el panel de Brevo que el conteo diario coincide con `broadcast_daily_quota_remaining`.
- Confirmar si el tope de 300/día es de cuenta (dato no verificado) mirando el panel de Brevo.
