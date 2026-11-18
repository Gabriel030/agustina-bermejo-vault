---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: borrador (14-nov-2026)
fecha: 2026-11-14
---

# Fase 1 — Puerto `MessageChannel`, consentimiento y baja por canal

Plan: [[Comunicación masiva - Plan de implementación]] · Funcional: [[Comunicación masiva - spec funcional]] (secciones 4, 5.1 a 5.3 y F3).

## 1. Depende de

Nada de esta feature. Completa piezas existentes: la matriz de preferencias de notificación (`identity/entity/NotificationPreference.java`) hoy solo cubre `APP` y `EMAIL` por evento y no distingue "promocional"; no hay baja pública. **Queda sin resolver al terminar**: nadie envía todavía; solo existen el puerto, un canal de correo que delega en lo existente y el consentimiento.

## 2. Flujos y criterios de aceptación

- **Alumno acepta o se da de baja desde Mi perfil** (canal Correo / WhatsApp × categoría Institucional / Promocional). Dado un alumno sin consentimiento promocional de correo, cuando lo activa, entonces queda registrado con fecha y origen `PROFILE`.
- **Baja pública desde el mail** (sin sesión). Dado un enlace de baja válido, cuando la persona confirma, entonces queda `REVOKED` para ese canal y categoría con origen `EMAIL_LINK`; con un enlace adulterado o vencido, 404 genérico sin revelar nada.
- **Institucional no se bloquea por falta de opt-in**, sí por baja explícita. Dado un alumno dado de baja de correo institucional, cuando se evalúa, entonces `BroadcastConsentPolicy` deniega con `OPTED_OUT`.
- **Promocional exige consentimiento.** Dado un alumno sin registro, cuando se evalúa promocional, entonces deniega con `NO_CONSENT`.
- Las comunicaciones obligatorias del sistema no pasan por esta política (recuperar contraseña, verificación de email).
- Visual: la matriz en Mi perfil reutiliza el patrón `Switch` de la matriz de notificaciones existente (components.md §4); textos en castellano ("Recibir novedades por WhatsApp").

## 3. Patrón de diseño usado

- **Strategy + Adapter** para `MessageChannel`: cada canal (correo, WhatsApp manual, WhatsApp API) es una estrategia intercambiable que adapta un proveedor concreto al contrato único; el resto del sistema nunca nombra a Brevo ni a Meta. Se eligió porque Gabriel necesita cambiar de proveedor sin reescribir (hoy no hay uno gratis que escale).
- **Policy set** reutilizado de `shared/domain/policy` (ya lo usa `EmailDeliveryChannel` con `PolicySet<EmailDeliveryContext>`): se agrega `BroadcastConsentPolicy` como regla nueva, igual que `PreDueEmailOptOutPolicy`.
- **Value Object** `ChannelAddress` (correo o teléfono normalizado): evita pasar strings sueltos.

## 4. Entidades, DTOs, endpoints y contratos

Puerto (`notification/broadcast/domain` o `specialist`, interno al módulo; no va en `api`, así que no aplica la regla R7 de `*Port`):

```java
public interface MessageChannel {
    ChannelType type();
    DeliveryMode deliveryMode();
    ChannelCapabilities capabilities();
    Optional<ChannelAddress> resolveAddress(Long personId);
    DispatchOutcome dispatch(OutboundMessage message);
}

public enum ChannelType { EMAIL, WHATSAPP_LINK, WHATSAPP_API }
public enum DeliveryMode { AUTOMATIC, ASSISTED }
public record ChannelCapabilities(boolean supportsHtml, boolean requiresOptIn, boolean supportsTemplates, int maxBodyLength) {}
public record OutboundMessage(Long broadcastId, Long recipientPersonId, ChannelAddress address, RenderedContent content, BroadcastCategory category) {}
public sealed interface DispatchOutcome permits Queued, ReadyForManualAction, Rejected {}
```

- `AUTOMATIC` (correo, API): `dispatch` encola en el Outbox y devuelve `Queued(deliveryId)`.
- `ASSISTED` (WhatsApp por enlaces): `dispatch` no envía; devuelve `ReadyForManualAction(actionUrl)`.
- `ChannelRegistry` (especialista): `Map<ChannelType, MessageChannel>` armado con los beans; `channel(type)` falla con `ChannelNotAvailableException` si el canal no está habilitado.
- `EmailMessageChannel`: arma un `DeliveryRequest` (`notification/delivery/specialist/DeliveryRequest.java`) con categoría `BROADCAST` y llama a `NotificationDeliveryEnqueuer`. **No reimplementa** el despacho.

Consentimiento:

```java
@Entity @Table(name = "contact_consent")
class ContactConsent { Long id; Long personId; ChannelType channel; BroadcastCategory category;
  ConsentStatus status; ConsentSource source; Instant recordedAt; String evidence; }
enum ConsentStatus { GRANTED, REVOKED }
enum ConsentSource { PROFILE, EMAIL_LINK, STAFF_ON_BEHALF, IMPORT }
enum BroadcastCategory { INSTITUTIONAL, PROMOTIONAL }
```

Única fila vigente por `(person_id, channel, category)` (se actualiza y se audita el cambio).

Endpoints:

| Método y ruta | Rol | Qué hace |
|---|---|---|
| `GET /me/contact-consents` | ALUMNO (y cualquier autenticado) | Estado por canal × categoría |
| `PUT /me/contact-consents` | idem | Cambia uno (`channel`, `category`, `granted`) |
| `GET /public/unsubscribe/{token}` | público | Muestra qué se va a dar de baja (sin cambiar nada: evita que escáneres de mail lo ejecuten) |
| `POST /public/unsubscribe/{token}` | público | Confirma la baja |

Token de baja: firmado con HMAC (clave de la aplicación, igual criterio que los tokens de verificación de email), contiene `personId`, `channel`, `category`, `issuedAt`; vigencia larga (una baja nunca debería "vencer": se acepta siempre que la firma sea válida). `SecurityConfig` permite `/public/unsubscribe/**` sin JWT (hoy solo `/auth/**` y `POST /prospects`: hay que agregar esta ruta) y con rate limiting.

Teléfono: `PhoneNumberNormalizer` (domain) → E.164 para Argentina (`+54 9 <área> <número>`); entrada con `0`, `15`, espacios, guiones. Número inválido → `Optional.empty()`.

## 5. Servicios de dominio

```
ConsentLedger.isAllowed(personId, channel, category): ConsentDecision      // GRANTED/REVOKED + reglas por categoría
ConsentLedger.record(personId, channel, category, granted, source, evidence)
UnsubscribeTokenIssuer.issue(personId, channel, category): String
UnsubscribeTokenVerifier.verify(token): UnsubscribeClaims | throws InvalidUnsubscribeTokenException
```

`isAllowed`: `INSTITUTIONAL` → permitido salvo `REVOKED`; `PROMOTIONAL` → permitido solo con `GRANTED`. `PROMOTIONAL` por correo puede sembrarse desde `NewsletterPreference.opted_in = true` (pregunta P5; verificar qué texto aceptó la persona antes de tratarlo como consentimiento).

`BroadcastConsentPolicy implements Policy<BroadcastDeliveryContext>`: códigos `OPTED_OUT`, `NO_CONSENT`. Se enchufa en `NotificationDeliveryPolicySetsConfiguration` para la categoría `BROADCAST`. `EmailDeliveryContext` hoy no lleva categoría ni consentimiento: se agrega un contexto propio en vez de ensuciar el de cobranza (`PreDueEmailOptOutPolicy` queda intacta).

## 6. Repositorios y excepciones

`ContactConsentRepository` (`findByPersonIdAndChannelAndCategory`, `findAllByPersonId`). Excepciones: `InvalidUnsubscribeTokenException` (404), `ChannelNotAvailableException` (409). Los mensajes al usuario en castellano.

## 7. Migración (próximo número libre; revisar `origin/develop`, `origin/master` y PRs abiertos)

```sql
create table contact_consent (
    id bigint generated by default as identity primary key,
    person_id bigint not null references person (id),
    channel varchar(20) not null check (channel in ('EMAIL', 'WHATSAPP_LINK', 'WHATSAPP_API')),
    category varchar(20) not null check (category in ('INSTITUTIONAL', 'PROMOTIONAL')),
    status varchar(10) not null check (status in ('GRANTED', 'REVOKED')),
    source varchar(20) not null check (source in ('PROFILE', 'EMAIL_LINK', 'STAFF_ON_BEHALF', 'IMPORT')),
    evidence varchar(200),
    recorded_at timestamptz not null,
    constraint uq_contact_consent unique (person_id, channel, category)
);
create index ix_contact_consent_person on contact_consent (person_id);
```

Para `WHATSAPP_API` y `WHATSAPP_LINK` se considera un único consentimiento "WHATSAPP" a nivel de producto: la pantalla muestra una sola casilla y el servicio escribe/lee ambos valores de canal juntos (decisión P6 pendiente; si Gabriel elige otra cosa, se simplifica el `check`).

## 8. Tests

Unitarios (sin Spring): `PhoneNumberNormalizerTest` (`normalizesArgentineMobileWithLeadingZeroAndFifteen`, `rejectsTooShortNumber`, `keepsAlreadyNormalizedNumber`), `ConsentLedgerRulesTest` (`institutionalAllowedWithoutRecord`, `institutionalDeniedAfterRevocation`, `promotionalDeniedWithoutRecord`, `promotionalAllowedAfterGrant`), `UnsubscribeTokenTest` (`rejectsTamperedSignature`, `acceptsOldTokenWithValidSignature`, `roundTripsClaims`), `BroadcastConsentPolicyTest`.
Integración (Postgres, Testcontainers): `ContactConsentRepositoryIT` (unicidad), `PublicUnsubscribeControllerIT` (`getDoesNotChangeState`, `postRevokesAndIsIdempotent`, `invalidTokenReturns404WithoutDetails`, `worksWithoutAuthentication`), `MeContactConsentControllerIT` (solo toca los propios).
Arquitectura: `ModularityTest` sin violaciones nuevas; `ArchUnit` R2 a R10 verdes; test negativo de que `BroadcastConsentPolicy` no se evalúa para mails obligatorios.
Frontend (Vitest + Testing Library): matriz de preferencias, estado deshabilitado mientras guarda, error con `toast`.

## 9. Verificación

- `./mvnw -f backend/pom.xml test` focalizado (`backend/dev-test`) y luego CI local completo.
- A mano: activar y desactivar consentimientos en Mi perfil; abrir un enlace de baja en ventana privada y confirmar; reabrir el enlace (idempotente).
- Confirmar que `ModularityTest` no suma líneas a la línea base.
