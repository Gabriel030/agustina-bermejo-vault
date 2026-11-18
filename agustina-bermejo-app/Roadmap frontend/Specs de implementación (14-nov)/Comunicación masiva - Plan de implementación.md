---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: borrador para revisión de Gabriel (14-nov-2026); no implementar hasta responder las preguntas abiertas de la spec funcional
fecha: 2026-11-14
---

# Comunicación masiva segmentada — plan de implementación (spec técnica)

Spec funcional: [[Comunicación masiva - spec funcional]] (incluye la tabla de proveedores, la recomendación y las preguntas P1 a P9).

## Método

Es una feature grande (más de 6 conceptos nuevos: canal, plantilla, envío, destinatario, consentimiento, límite por proveedor; fases con dependencia real; el diseño ya pasó por varias decisiones). Por eso se divide en fases autocontenidas: quien implemente una fase lee **solo su documento** más las convenciones de abajo.

## Contexto verificado (contra `origin/develop`, commit `536254ea0`)

El árbol de trabajo local está desactualizado (usa `notification/service`, develop usa `notification/specialist`), por eso todo se verificó con `git show origin/develop:<ruta>`. Rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

| Qué existe | Dónde | Cómo se reutiliza |
|---|---|---|
| Cola de entregas tipo Outbox: tabla `notification_delivery` con `status` QUEUED/SENT/SUPPRESSED/DEFERRED/DISCARDED/FAILED, `attempts`, `dedup_key` único por canal, `not_before`, `provider_message_id` | `notification/delivery/entity/NotificationDelivery.java`, `V113__notification_delivery.sql` | Cada destinatario de correo es una fila (categoría nueva `BROADCAST`); da idempotencia y reintentos sin tabla nueva |
| Despacho con `for update skip locked`, circuito de corte y 3 intentos | `notification/delivery/specialist/EmailDeliveryChannel.java` (`MAX_SEND_ATTEMPTS = 3`) | El canal de correo del puerto delega acá |
| Job por minuto con tope de 200 por corrida para avisos | `notification/delivery/specialist/AnnouncementEmailDispatchJob.java` | Molde del job de envío masivo, con el tope diario |
| Ventana, tope diario y planificador de mails de cobranza; motivo `DAILY_CAP_REACHED` | `notification/delivery/domain/EmailDispatchSettings.java`, `EmailDispatchPlanner.java`, `DeliveryStatusReason.java` | Misma idea; el masivo tiene su propia configuración |
| Gateway de mail transaccional: solo `MockTransactionalEmailGateway` (con `provider=mock`); con otro valor la app no arranca | `shared/mail/TransactionalEmailGateway.java`, `MockTransactionalEmailGateway.java`, `application.properties:85` | **Gap real**: falta el gateway Brevo real (hoy Brevo solo se usa por SMTP para recuperar contraseña: `BrevoEmailService`). Se crea en Fase 3 (coordinar con la tarea I1 de la Épica 29) |
| Preferencias de notificación por persona/evento/canal (solo `APP` y `EMAIL`) | `identity/entity/NotificationPreference.java`, `V56__notification_preference.sql`, `identity/api/NotificationPreferenceFinder.java` | Se complementa con el consentimiento (Fase 1) |
| Opt-in de newsletter | `identity/entity/NewsletterPreference.java` (`person_id`, `opted_in`), `V225__legal_guardian_confirmation_publication_and_newsletter.sql` | Candidato a base del consentimiento promocional de correo (verificar su semántica antes de reutilizar) |
| Teléfono de la persona | `identity/entity/Person.java` (`phone_number`), `V14__person_phone_number.sql` | Origen del número para WhatsApp manual |
| Segmentación de alumnos por comisión (incluye ausencias) | `announcement/service/audience/AudienceService.java`, `AudienceSegmentKey.java` (ALL, ABSENCES, …) | El segmento "comisión + riesgo" delega acá |
| Segmento reutilizable de cobranza ("Para contactar") | `billing/api/StudentSegment.java`, `billing/collections/service/OverdueContactSegment.java` | Se adapta al nuevo contrato; solo con facturación prendida |
| Lectura de ausencias y libres por faltas | `attendance/api/SectionFreeByAbsencesFinder.java`, `SectionAbsenceCountsReader.java` | Segmento riesgo de asistencia |
| Auditoría | `shared/audit/service/AuditTrail.java` (`record`, `Propagation.MANDATORY`), `AuditAction`, `AuditEntityType`, tabla `audit_log` con `check` de acciones y entidades (`V243`, ampliada en `V246`) | Acciones nuevas + migración que amplía los `check` |
| Interruptores por módulo | `platform/api/FeatureQuery.java`, `platform/model/FeatureCode.java` (BILLING, BILLING_NOTIFICATIONS, …) | Consulta de facturación prendida |
| Configuración por propiedades y por vigencia | `application.properties` (`app.mail.*`), `configuration_version` con `scope` y `config_values jsonb` (`V94`, `V126`) | v1: límite diario por propiedades (un despliegue por instituto); `configuration_version` queda como evolución si Dirección debe editarlo desde pantalla |
| Módulo `notification` puede depender de: shared, identity, academicstructure, enrollment, attendance, evaluation, billing, graduation, announcement | `notification/package-info.java` | El paquete nuevo vive dentro de `notification` (`notification.broadcast`), **sin módulo nuevo ni línea base nueva**; `platform` no está en la lista (ver Fase 2, segmento deuda) |
| Última migración | `origin/develop`: V246 (`audit_log_stage_2_3_actions`); `origin/master`: V244 | Usar el próximo número libre **después de revisar PRs abiertos** (regla del repo) |

## Tabla de fases

| Fase | Contenido | Documento |
|---|---|---|
| 1 | Puerto `MessageChannel`, consentimiento y baja por canal, enlace de baja público | [[Comunicación masiva - Fase 1 - Puerto de canales y consentimiento]] |
| 2 | Segmentos, plantillas con variables, vista previa de destinatarios, congelado | [[Comunicación masiva - Fase 2 - Segmentos, plantillas y vista previa]] |
| 3 | Envío masivo por correo: cola, límite diario, reintentos, gateway Brevo, auditoría, registro (back + front) | [[Comunicación masiva - Fase 3 - Envío por correo y registro]] |
| 4 | WhatsApp manual por enlaces `wa.me` (lista de contactos) | [[Comunicación masiva - Fase 4 - WhatsApp manual por enlaces]] |
| 5 | WhatsApp por API (futuro, solo diseño) | [[Comunicación masiva - Fase 5 - WhatsApp por API (futuro)]] |

Orden por dependencia: 1 → 2 → 3 → 4; la 5 depende de 1 y 3. **Primera entrega "base" = fases 1 a 4.**

## Convenciones compartidas

- Código nuevo: identificadores en **inglés**; cero comentarios y cero javadoc (excepto `package-info.java` con los cuatro rótulos); nombres de test en inglés; textos al usuario en castellano; nombres descriptivos (clase con dominio explícito, método acción + objeto).
- Paquete: `notification/broadcast/{domain,entity,repository,specialist,usecase,controller,dto,exception}` con `package-info.java` en cada uno, siguiendo el patrón de `notification/delivery`. Cadena: controller → use case → specialist → repository. `@Transactional` en el especialista, no en el use case. Un use case no llama a otro.
- Entre módulos: solo la `api` de los inferiores (`PersonContactFinder`, `AttendanceStanding`…); hacia arriba, eventos o `*Port`. Verificar con `ModularityTest` que no aparezcan violaciones nuevas.
- Dinero y porcentajes: los VO compartidos (`Money`, `Percentage`); nunca `BigDecimal`/`Double` sueltos (esta feature casi no maneja plata).
- Autorización: `hasAnyRole('DIRECTOR','ADMINISTRATIVO')` en los controllers de envío (P4); el alumno solo toca sus propias preferencias.
- Idempotencia: `dedup_key` = `broadcast:{broadcastId}:{personId}` (límite 120 caracteres, `DeliveryEnvelope.MAX_DEDUP_KEY_LENGTH`).
- Direcciones y teléfonos en logs: siempre enmascarados (`MaskedEmailAddress`); para teléfonos, un enmascarador nuevo con el mismo criterio.
- Migraciones Flyway: `V{N}__snake_case.sql`, `ddl-auto=validate`, constraints en SQL.
- Rama base: `develop`; una rama y un PR por fase; CI local completo antes de abrir (workflow del repo).
- Frontend: feature nueva `frontend/src/features/communications/`; wizard de varios pasos con `Stepper` y React Hook Form + Zod (molde: `features/announcements/pages/AvisoWizard.jsx` y sus componentes `SeccionDestinatarios`, `SeccionMensaje`, `EnvioYCaducidad`, `TiraDeConsecuencias`); diseño por el agente `ux-advisor` y mockup como Artifact antes de codificar; solo componentes del catálogo `docs/context/components.md`.

## Diagrama cross-fase

```
Persona ──< contact_consent (canal × categoría)            [F1]
   │
   │   BroadcastSegmentSpec (criterios)  ──►  RecipientFreezer (congelado)   [F2]
   │            │                                    │
   │      message_template ──render──►  broadcast ──< broadcast_recipient    [F2/F3]
   │                                        │             │
   │                         MessageChannel (puerto)      ├─ EMAIL  ──► notification_delivery (Outbox) ──► gateway Brevo   [F3]
   │                         ├─ EmailMessageChannel       ├─ WHATSAPP_LINK ──► lista de contactos wa.me                   [F4]
   │                         ├─ WhatsAppLinkMessageChannel└─ WHATSAPP_API ──► Cloud API (futuro)                          [F5]
   │                         └─ WhatsAppCloudMessageChannel
   └── audit_log (AuditTrail) en crear / confirmar / cancelar / baja     [F3]

Límite diario por proveedor: app.broadcast.providers.<proveedor>.* ──► BroadcastDailyQuota ──► job de despacho   [F3]
```

Estados del envío (`BroadcastStatus`): `DRAFT → CONFIRMED → SENDING → COMPLETED`, con `CANCELLED` desde `CONFIRMED` o `SENDING`. Estados por destinatario (`BroadcastRecipientStatus`): `EXCLUDED` (con motivo), `PENDING`, `QUEUED`, `SENT`, `FAILED`; para WhatsApp manual: `PENDING`, `DONE`, `SKIPPED`, `INVALID_NUMBER`.

## Patrones (visión global)

Strategy + Adapter (canales intercambiables detrás del puerto), Specification (criterios de segmento componibles), Outbox (ya decidido: la tabla `notification_delivery` es la cola, sin broker), State machine (ya existe `DeliveryStatusStateMachine`; se agrega la del envío), Policy set (ya existe `PolicySet<EmailDeliveryContext>`, se agrega la regla de consentimiento). Cada fase explica los que usa.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| El tope de 300 mails/día de Brevo es de la cuenta y lo comparten los transaccionales | Reserva configurable (P2); el despacho cuenta todo lo enviado hoy por el proveedor, no solo lo masivo |
| Bloqueo del remitente por mala reputación (spam, rebotes) | Dominio propio con SPF y DKIM (Épica 29 I1), baja en un clic, `List-Unsubscribe` (no verificado contra Brevo: se prueba), no mandar promociones sin consentimiento |
| Mandar a quien se dio de baja | La baja se evalúa **en el momento del envío**, no solo al congelar la lista |
| Enviar dos veces | `dedup_key` único por canal + bloqueo `skip locked` ya existentes |
| Plantilla con variable rota ("Hola {{nombre}}") | Variables permitidas en lista cerrada y validadas al guardar; el render falla fuerte, no manda |
| Gateway real inexistente | Fase 3 lo incluye, con el `mock` como valor por defecto en local/demo y test |
| Línea base de Modulith | Todo dentro de `notification`; si aparece una violación nueva se arregla, no se congela |
