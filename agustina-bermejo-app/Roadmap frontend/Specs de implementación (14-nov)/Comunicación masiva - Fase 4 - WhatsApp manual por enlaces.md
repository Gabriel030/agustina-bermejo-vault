---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: borrador (14-nov-2026)
fecha: 2026-11-14
---

# Fase 4 — WhatsApp manual por enlaces `wa.me` (lista de contactos)

Plan: [[Comunicación masiva - Plan de implementación]] · Funcional: [[Comunicación masiva - spec funcional]] (3.2 A, 5.9, 5.10, F2).

## 1. Depende de

Fases 1 a 3: [[Comunicación masiva - Fase 1 - Puerto de canales y consentimiento]] (puerto `ASSISTED`, normalizador de teléfono, consentimiento), [[Comunicación masiva - Fase 2 - Segmentos, plantillas y vista previa]] (segmento, plantilla, congelado) y [[Comunicación masiva - Fase 3 - Envío por correo y registro]] (confirmar, cancelar, auditoría, registro). **Queda sin resolver**: envío automático por API (Fase 5). Costo de esta fase: $0, sin proveedor.

## 2. Flujos y criterios de aceptación

- **Confirmar un envío de WhatsApp manual**: igual que en correo pero sin cola ni despacho: cada destinatario elegible queda `PENDING` en `broadcast_recipient`. Dado un alumno sin consentimiento WhatsApp o sin teléfono válido, cuando se congela, entonces queda `EXCLUDED` con `NO_CONSENT` o `NO_VALID_PHONE`.
- **Lista de contactos**: filas con nombre, teléfono enmascarado parcialmente y botón "Abrir WhatsApp". Dado un destinatario con teléfono `0341 15 555-1234`, cuando se arma el enlace, entonces es `https://wa.me/549341555XXXX?text=...` con el mensaje codificado en URL (formato [oficial de WhatsApp](https://faq.whatsapp.com/5913398998672934); el prefijo argentino `549` y la forma exacta: **no verificado**, se prueba con números reales).
- **Marcado manual**: "Marcado como enviado" → `DONE`; "Omitir" → `SKIPPED`; "Número inválido" → `INVALID_NUMBER` (y se avisa para corregir el dato en el legajo). El sistema **nunca** marca `DONE` por sí solo (no puede saber si se envió).
- **Retomar**: se puede cerrar y volver otro día; el progreso se conserva; la lista se ordena pendientes primero.
- **Mensaje completo y sin variables rotas**: dado un mensaje con `{{nombre}}`, cuando se arma el enlace, entonces ya está reemplazado; si el texto codificado supera el largo razonable de URL (≈ 2.000 caracteres: **no verificado** el límite real de `wa.me`), se muestra aviso y se ofrece "Copiar mensaje".
- **Baja desde WhatsApp**: el pie del mensaje sugiere "Respondé BAJA para no recibir más"; cuando el alumno responde, el personal usa "Registrar baja" en la fila (consentimiento `REVOKED`, origen `STAFF_ON_BEHALF`, auditado). No hay lectura automática de respuestas.
- **Ritmo**: el contador muestra cuántos se marcaron hoy; no hay límite técnico, pero se muestra una advertencia a partir de un umbral configurable (por defecto 100 por día por persona) para evitar que WhatsApp bloquee el número del instituto. Umbral: **decisión operativa, no verificada contra la política de WhatsApp**.
- **Quién ve qué**: solo quien tiene rol Director/Administrativo; el envío puede asignarse a una persona (campo `assignedToPersonId`, opcional) para repartir la lista; la persona asignada ve solo sus filas.

### Componentes a usar

| Bloque | Componente |
|---|---|
| Lista de contactos | `DataTable` en `GlassCard` (modo tarjeta bajo 768 px, útil en celular) |
| Botón principal por fila | `Button` (variante `default`) con ícono; abre `target="_blank" rel="noopener noreferrer"` |
| Acciones secundarias | `DropdownMenu` (omitir, número inválido, registrar baja) |
| Estado por fila | `StatusPill` (`neutral` pendiente, `success` hecho, `warning` omitido, `danger` inválido) |
| Avance | `ProgressBar` + `StatCard` |
| Copiar mensaje | `Button variant="outline"` + `toast.success` |
| Vacío y errores | `EmptyState`, `LoadErrorState`, `Skeleton` |
Mockup (Artifact) por `ux-advisor`; priorizar el uso desde el celular de quien envía.

## 3. Patrón de diseño usado

- **Strategy/Adapter** (de la Fase 1): `WhatsAppLinkMessageChannel implements MessageChannel` con `DeliveryMode.ASSISTED`; su `dispatch` no envía, devuelve `ReadyForManualAction(actionUrl)`. Reutiliza el puerto tal cual; es la prueba de que un canal manual y uno automático caben en el mismo contrato.
- **State machine** del destinatario manual (`PENDING → DONE | SKIPPED | INVALID_NUMBER`, y `DONE`/`SKIPPED` reversibles a `PENDING` por error de toque, con auditoría). Mismo estilo que la de la Fase 3.
- **Value Object** `WhatsAppLink` (construye y valida la URL).
- No hay Outbox: no hay nada que despachar en segundo plano; se dice explícito para no forzar el patrón.

## 4. Entidades, DTOs y endpoints

Sin tabla nueva: se usa `broadcast_recipient` (Fase 2). Se agrega la columna `assigned_to_person_id` (nullable) y `marked_at`/`marked_by_person_id` (migración).

| Método y ruta | Rol | Qué hace |
|---|---|---|
| `GET /broadcasts/{id}/contact-list?status=&assignedToMe=` | DIRECTOR, ADMINISTRATIVO | Filas con `{ recipientId, fullName, phoneMasked, whatsAppUrl, status }` |
| `POST /broadcasts/{id}/recipients/{recipientId}/mark` | idem | Body `{ status: DONE|SKIPPED|INVALID_NUMBER|PENDING }` |
| `POST /broadcasts/{id}/recipients/{recipientId}/revoke-consent` | idem | Baja registrada por el personal |
| `PUT /broadcasts/{id}/assignment` | idem | Reparte la lista entre personal |

La URL con el teléfono completo se devuelve **solo** a quien tiene permiso y solo en esta consulta (el número viaja en el enlace); el listado general siempre enmascarado.

## 5. Servicios de dominio

```
WhatsAppLinkBuilder.build(phone: ChannelAddress, text: String): WhatsAppLink   // wa.me/<E.164 sin +>?text=<url-encoded>
ManualContactMarker.mark(broadcastId, recipientId, newStatus, actor)           // valida transición, audita
ManualContactAssigner.assign(broadcastId, assignments)
```

El enlace usa `URLEncoder` con `UTF-8` y reemplaza `+` por `%20`; el mensaje se renderiza con las mismas reglas de la Fase 2.

## 6. Repositorios y excepciones

`BroadcastRecipientRepository` suma `findContactList(broadcastId, status, assignedTo, pageable)`. Excepciones: `InvalidManualContactTransitionException` (409), `RecipientNotInBroadcastException` (404), `WhatsAppLinkTooLongException` (se convierte en aviso, no en error 500).

## 7. Migración

```sql
alter table broadcast_recipient add column assigned_to_person_id bigint references person (id);
alter table broadcast_recipient add column marked_at timestamptz;
alter table broadcast_recipient add column marked_by_person_id bigint references person (id);
create index ix_broadcast_recipient_assignee on broadcast_recipient (broadcast_id, assigned_to_person_id, status);
```

## 8. Tests

Unitarios: `WhatsAppLinkBuilderTest` (`encodesAccentsAndNewlines`, `stripsPlusAndSpacesFromPhone`, `buildsLinkForArgentineMobile`, `rejectsEmptyText`, `flagsTooLongText`), `ManualContactStateMachineTest` (válidas e inválidas), `PhoneNumberNormalizerTest` ampliado con 10 formatos reales anonimizados.
Integración: `ManualBroadcastConfirmIT` (`excludesNoConsentAndNoValidPhone`, `createsPendingRowsOnly`), `ContactListControllerIT` (roles; filtro por asignado; teléfono completo solo en el enlace), `MarkRecipientIT` (`neverMarksDoneAutomatically`, `undoAuditEntry`), `RevokeConsentOnBehalfIT` (consentimiento `REVOKED` + audit + el próximo envío lo excluye), `ManualBroadcastCancelIT`.
Frontend: abrir enlace (se verifica `href`, `target`, `rel`), marcar y deshacer, retomar en otro día, `Copiar mensaje`, estado vacío, vista tarjeta en 375 px.
`ModularityTest` y ArchUnit.

## 9. Observabilidad

Logs `info` con `broadcastId`, `recipientId`, transición; nunca teléfonos completos ni el texto. Métrica `broadcast_manual_contacts_total{status}`. Para soporte: contar filas por estado y por asignado.

## 10. Verificación

- CI local completo.
- A mano en celular y en WhatsApp Web: abrir 5 enlaces con números reales de prueba (formatos con `0`, con `15`, sin código de área) y confirmar que abre el chat correcto con el mensaje completo y los acentos intactos. Anotar el resultado para resolver el "no verificado" del prefijo `549`.
- Probar un mensaje largo (≥ 1.000 caracteres) y verificar el aviso.
- Probar cancelar el envío con filas `DONE`: se conservan.
