---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: borrador (14-nov-2026)
fecha: 2026-11-14
---

# Fase 2 — Segmentos, plantillas con variables y vista previa de destinatarios

Plan: [[Comunicación masiva - Plan de implementación]] · Funcional: [[Comunicación masiva - spec funcional]] (5.4 a 5.6, 5.10, F1 pasos 3 a 5).

## 1. Depende de

[[Comunicación masiva - Fase 1 - Puerto de canales y consentimiento]] (puerto, `ConsentLedger`, normalizador de teléfono). **Queda sin resolver**: no se envía nada; el envío queda en `DRAFT`/`CONFIRMED` sin despacho (lo completa la Fase 3).

## 2. Flujos y criterios de aceptación

- **Armar segmento**: el usuario combina criterios y ve el conteo en vivo. Dado "carrera X" + "riesgo de asistencia", cuando se ejecuta, entonces devuelve solo alumnos de X con riesgo, sin duplicados.
- **Plantilla con variables**: variables permitidas `{{nombre}}`, `{{apellido}}`, `{{carrera}}`, `{{materia}}`, `{{comision}}`, `{{institucion}}`, `{{linkBaja}}`. Dado un cuerpo con `{{saldo}}`, cuando se guarda, entonces falla con "La variable saldo no existe".
- **Vista previa de destinatarios** con motivo de exclusión: `NO_VERIFIED_EMAIL`, `OPTED_OUT`, `NO_CONSENT`, `NO_VALID_PHONE`, `NO_CHANNEL_ADDRESS`. Dado el ejemplo de 80 alumnos de la funcional, devuelve 72 incluidos y 8 excluidos con motivo y conteo por motivo.
- **Congelar**: al confirmar (Fase 3) se guarda la lista; esta fase deja el servicio `RecipientFreezer`. Dado un alumno en dos criterios, aparece una vez.
- **Deuda solo con facturación prendida**: con facturación apagada, el segmento no figura en `GET /broadcasts/segment-catalog` y pedirlo devuelve 409.
- **Vista previa del mensaje**: con los datos de una persona real del grupo; variables sin valor (ej. alumno sin materia) se resuelven con un texto vacío controlado o bloquean según la variable (`required`): se bloquea la confirmación, no se manda "Hola ,".

### Componentes a usar (contra `docs/context/components.md`)

| Bloque | Componente |
|---|---|
| Contenedor y cabecera | `PageContainer` con `title` y acción |
| Pasos | `Stepper` (Canal y categoría → Destinatarios → Mensaje → Revisión) |
| Elegir canal/categoría | `ChoiceChip` o `RadioGroup` |
| Criterios de segmento | `Select`, `Command` + `Popover` (combobox de carrera/materia/comisión), `Checkbox` |
| Conteo en vivo | `StatCard` / `KpiFilterChip` para filtrar excluidos por motivo |
| Lista de destinatarios | `DataTable` (orden y filtro tipo Excel por motivo) dentro de `GlassCard` |
| Motivos | `StatusPill` (`warning`, `neutral`) |
| Mensaje | `Input` (asunto), `Textarea` (cuerpo), inserción de variables con `DropdownMenu` |
| Estados | `Skeleton`, `EmptyState`, `LoadErrorState`, `toast` |
| Confirmaciones | `Dialog` |
Molde de composición: `features/announcements/components/SeccionDestinatarios.jsx`, `RosterSegmento.jsx`, `SeccionMensaje.jsx`, `TiraDeConsecuencias.jsx`. Componentes nuevos: ninguno previsto; si el selector de variables exige uno, se justifica en el PR. Diseño y mockup (Artifact) por `ux-advisor` **antes** de codificar.

## 3. Patrón de diseño usado

- **Specification** (composición de criterios): `RecipientCriterion` con `matches`/`toQuery`; se combinan con `AND`/`OR`. Elegido porque los criterios se arman en pantalla y se persisten como datos (`segment_spec jsonb`), no como código.
- **Strategy** por tipo de criterio + registro (mismo estilo que `AudienceResolver`/`AudienceService` de `announcement`).
- **Adapter** de dos orígenes existentes al contrato nuevo: `announcement.AudienceService` (por comisión y ausencias) y `billing.api.StudentSegment` (deuda). Se adapta en vez de reescribir.
- **Template Method / renderizador de cadena de variables** simple: sustitución de `{{variable}}` de lista cerrada; **no** se usa un motor de plantillas con expresiones (superficie de inyección innecesaria).
- **Snapshot** (`RecipientFreezer`): foto inmutable de destinatarios.

## 4. Entidades, DTOs y endpoints

Criterios (`BroadcastSegmentSpec`, JSON versionado):

| Clave | Parámetros | Fuente |
|---|---|---|
| `PROGRAM` | `programIds` | `enrollment.api` / `academicstructure.api` (alumnos con inscripción activa a la carrera) |
| `SUBJECT` | `subjectIds` | idem, por materia |
| `SECTION` | `sectionId`, `audienceKey`, parámetros | delega en `announcement` `AudienceService` (comisión + `AudienceSegmentKey`: ALL, ABSENCES, …) |
| `ENROLLMENT_STATUS` | `status` (cursando, regular, libre, egresado, de baja) | `enrollment.api` / `identity` (`StudentFinder`) |
| `ATTENDANCE_RISK` | `sectionId?`, `thresholdPercent` | `attendance.api` (`SectionAbsenceCountsReader`, `SectionFreeByAbsencesFinder`, `AttendanceStanding`) |
| `OVERDUE_DEBT` | (sin parámetros; usa los de cobranza) | `billing.api.StudentSegment` (`OverdueContactSegment`); **solo si facturación está prendida** |
| `STAFF_ROLE` | `roles` | `identity.api` (`PersonRecipientFinder`) |

Cómo se consulta que facturación esté prendida: `FeatureQuery.isEnabled(FeatureCode.BILLING)` está en `platform.api`, y `platform` **no** figura en `allowedDependencies` de `notification`. Opciones, a decidir en la implementación y sin agregar violaciones: (a) agregar `platform :: *` al `package-info` de `notification` si `platform` queda por debajo en las capas, o (b) que el adaptador de deuda viva en `billing` y devuelva "no disponible" cuando está apagado (preferible: billing ya conoce su propio estado). **Verificar con `ModularityTest` antes de elegir.**

Entidades:

```java
@Entity @Table(name = "message_template")
class MessageTemplate { Long id; String name; BroadcastCategory category; ChannelType channel;
  String subject; String bodyText; boolean active; Long createdByPersonId; Instant createdAt; Instant updatedAt; }

@Entity @Table(name = "broadcast")
class Broadcast { Long id; String name; BroadcastCategory category; ChannelType channel; BroadcastStatus status;
  String segmentSpec; String subjectSnapshot; String bodySnapshot; Long templateId; Long createdByPersonId;
  Instant confirmedAt; Long confirmedByPersonId; Instant createdAt; }

@Entity @Table(name = "broadcast_recipient")
class BroadcastRecipient { Long id; Long broadcastId; Long personId; BroadcastRecipientStatus status; String exclusionReason;
  String addressMasked; Long deliveryId; Instant updatedAt; }
```

El asunto y el cuerpo se **copian** (`*Snapshot`) al crear el envío: editar la plantilla después no cambia lo ya preparado.

Endpoints (`hasAnyRole('DIRECTOR','ADMINISTRATIVO')`):

| Método y ruta | Qué hace |
|---|---|
| `GET /broadcasts/segment-catalog` | Criterios disponibles hoy (según facturación y módulos) |
| `POST /broadcasts/audience-preview` | Body: canal, categoría, `segmentSpec`. Respuesta: `{ included, excludedByReason, sample[], total }` paginada, direcciones enmascaradas |
| `GET/POST/PUT /message-templates`, `DELETE` (baja lógica) | CRUD de plantillas |
| `POST /message-templates/render-preview` | Plantilla + `personId` de ejemplo → texto renderizado o errores de variables |
| `POST /broadcasts` | Crea en `DRAFT` con segmento y plantilla; no congela |

## 5. Servicios de dominio

```
SegmentResolver.resolve(spec): Set<Long>                       // une criterios, sin duplicados
RecipientEligibilityEvaluator.evaluate(personId, channel, category): Eligible | Excluded(reason)
AudiencePreviewer.preview(channel, category, spec, page): AudiencePreview
TemplateVariableCatalog.allowed(): Set<String>
TemplateRenderer.render(template, TemplateContext): RenderedContent   // falla ante variable desconocida o requerida vacía
RecipientFreezer.freeze(broadcastId): int                       // inserta broadcast_recipient; usa el mismo evaluator
```

Los valores insertados en HTML se escapan (`HtmlUtils.htmlEscape`, como en `BrevoEmailService`); el texto plano no.

## 6. Repositorios y excepciones

`MessageTemplateRepository`, `BroadcastRepository`, `BroadcastRecipientRepository` (conteos por motivo con `group by`, paginado: la vista previa no carga 10.000 filas a memoria). Excepciones: `UnknownTemplateVariableException`, `MissingRequiredVariableException`, `SegmentNotAvailableException` (409, "Deuda requiere facturación activa"), `EmptyAudienceException` (409 al confirmar).

## 7. Migración

```sql
create table message_template (
    id bigint generated by default as identity primary key,
    name varchar(120) not null,
    category varchar(20) not null check (category in ('INSTITUTIONAL', 'PROMOTIONAL')),
    channel varchar(20) not null check (channel in ('EMAIL', 'WHATSAPP_LINK', 'WHATSAPP_API')),
    subject varchar(300),
    body_text text not null,
    active boolean not null default true,
    created_by_person_id bigint not null references person (id),
    created_at timestamptz not null,
    updated_at timestamptz not null,
    constraint ck_message_template_email_subject check (channel <> 'EMAIL' or subject is not null)
);
create table broadcast (
    id bigint generated by default as identity primary key,
    name varchar(160) not null,
    category varchar(20) not null,
    channel varchar(20) not null,
    status varchar(20) not null check (status in ('DRAFT', 'CONFIRMED', 'SENDING', 'COMPLETED', 'CANCELLED')),
    segment_spec jsonb not null,
    subject_snapshot varchar(300),
    body_snapshot text not null,
    template_id bigint references message_template (id),
    created_by_person_id bigint not null references person (id),
    confirmed_by_person_id bigint references person (id),
    confirmed_at timestamptz,
    created_at timestamptz not null
);
create table broadcast_recipient (
    id bigint generated by default as identity primary key,
    broadcast_id bigint not null references broadcast (id),
    person_id bigint not null references person (id),
    status varchar(20) not null check (status in ('EXCLUDED', 'PENDING', 'QUEUED', 'SENT', 'FAILED', 'DONE', 'SKIPPED', 'INVALID_NUMBER')),
    exclusion_reason varchar(40),
    address_masked varchar(120),
    delivery_id bigint references notification_delivery (id),
    updated_at timestamptz not null,
    constraint uq_broadcast_recipient unique (broadcast_id, person_id),
    constraint ck_broadcast_recipient_reason check (status <> 'EXCLUDED' or exclusion_reason is not null)
);
create index ix_broadcast_recipient_status on broadcast_recipient (broadcast_id, status);
```

## 8. Tests

Unitarios: `TemplateRendererTest` (`replacesAllowedVariables`, `rejectsUnknownVariable`, `escapesHtmlInHtmlBody`, `failsWhenRequiredVariableIsEmpty`, `doesNotEvaluateExpressions`), `SegmentSpecTest` (serialización versionada), `RecipientEligibilityEvaluatorTest` (una prueba por motivo de exclusión y precedencia entre motivos).
Integración (Postgres): `SegmentResolverIT` (`programAndRiskIntersect`, `studentInTwoCriteriaAppearsOnce`, `withdrawnStudentIsNotIncludedInActiveStatus`), `OverdueDebtSegmentAvailabilityIT` (`hiddenWhenBillingOff`, `rejectsWithConflictWhenBillingOff`), `AudiencePreviewControllerIT` (conteos por motivo; paginado; direcciones enmascaradas; roles: ALUMNO recibe 403), `RecipientFreezerIT` (`freezeIsIdempotent`, `freezeDoesNotChangeWhenRosterChangesAfterwards`), `MessageTemplateControllerIT`.
Arquitectura: `ModularityTest` y ArchUnit sin violaciones.
Frontend: pasos del wizard, validación Zod (falta de asunto en correo), vista previa con exclusiones, estado vacío; accesibilidad (`*.a11y.test.jsx`) como el wizard de avisos.

## 9. Verificación

CI local completo; probar con el seed demo: segmento por carrera, por riesgo y por deuda con facturación ON y OFF; verificar que el conteo de la vista previa coincide con el padrón; correr contra una base con 10.000 alumnos sintéticos y medir el tiempo de la vista previa (criterio de aceptación: < 2 s con paginado; si no, indexar y medir antes de cachear).

## Decisiones de Gabriel (17-nov-2026)
- Mockup aprobado: https://claude.ai/artifact/Vy8b3cmwWL1ttrondhrtT3 (asistente de 4 pasos: canal y categoría, destinatarios con contador, mensaje con vista previa, revisión; termina en "Listo para enviar").
- Defaults del coordinador aceptados: ofrecer "Excluir a esos N" a quienes no tienen la variable usada; segmento Deuda oculto con facturación apagada; "Guardar como nueva" por defecto y sobrescribir solo con confirmación; sumar criterios STAFF_ROLE y egresado/de baja; salir sin guardar con borrador autoguardado.
- Promocional sigue bloqueado hasta la validación legal C4.


## Decisiones de Gabriel (17-nov-2026, tarde)
- Mockup del consentimiento al crear la cuenta (#949) APROBADO. Artifact: https://claude.ai/artifact/G6L8QwW4xDH2c8xYpLgbUj. Se codifica en 2 PRs: backend (origen ACCOUNT_CREATION, migración) y front.
- Mockup de la Fase 3 (registro de envíos, detalle, confirmar y cancelar) en preparación en la nube; necesita OK de Gabriel antes del front 933#3c.
- Fase 4 (WhatsApp manual por enlaces): después de cerrar la Fase 3.
- (17-nov, noche) Mockup del consentimiento CONFIRMADO en su versión v8: casilla única obligatoria de avisos institucionales y T&C en el registro, sin Omitir, sin casilla de promociones. Mockup de la Fase 3 APROBADO: https://claude.ai/artifact/YPHfQ32xUMNexnwqfVQASr; se codifica el front 933#3c.
- (18-nov) WhatsApp: se DESCARTA la Fase 4 (enlaces manuales wa.me) por ahora. Se implementa la Fase 5 (WhatsApp por API) usando Brevo, el mismo proveedor de mails, con el canal APAGADO por defecto y un interruptor en Configuración > Notificaciones del Director (todavía no hay plan ni número verificado con Meta). Pendientes de Gabriel: confirmar plan de Brevo con WhatsApp, precio por mensaje en Argentina y número de WhatsApp Business verificado.
- (18-nov) Retención de 12 meses de comunicación masiva: se borran las filas de destinatarios (sin vínculo con la persona) y se conservan los totales del envío.
- (18-nov) Mockups APROBADOS por Gabriel: Auditoría general v2 (https://claude.ai/artifact/QUaAhTuxp4Tv5A2ga4vc7A), Inicio del Director y Administrativo v2 (https://claude.ai/artifact/TMseXYhMo9hk3L2p7qSy5T), Analítica v2 (https://claude.ai/artifact/SQPvo6R8nzpSGE1Zwhx7sK) y WhatsApp en Notificaciones del Director (https://claude.ai/artifact/86PZmowSK29zmZzyoFoK9z). Descartados: Fase 4 WhatsApp manual y los pilotos del restyling. WhatsApp: proveedor agnóstico (Meta Cloud API directo primero; Brevo descartado por costo de 500 USD/mes).
