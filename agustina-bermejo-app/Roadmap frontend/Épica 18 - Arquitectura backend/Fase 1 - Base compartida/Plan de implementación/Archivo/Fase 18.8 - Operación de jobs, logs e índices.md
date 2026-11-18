---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.8 — Operación de jobs, logs e índices

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones
compartidas".

## Depende de

- Nada de esta épica.
- **`fix/billing` (#129) no agregó ShedLock** (confirmado por Roadmap el 3 de octubre de
  2026; no existe V73). Esta fase crea la tabla `shedlock` y aplica el lock a todos los jobs.

## Qué resuelve (funcional)

Para soporte y operación:

1. **Logs:** hoy hay 15 clases con logger en todo el backend y **ninguna** en billing,
   attendance, enrollment, evaluation o graduation. Si un pago de Mercado Pago no se
   acredita o el job de mora no recarga, no queda ningún rastro.
2. **Jobs duplicados:** hay 5 `@Scheduled` sin ningún lock:
   `InvoiceOverdueSweepService:46`, `EnrollmentBillingComplianceSweepService:53`,
   `CourseEnrollmentWaitlistExpiryJob:31`, `SectionEvaluationConfigReminderJob:39` y
   `ScheduledAnnouncementDispatchJob:45`. Con dos instancias, o si un deploy reinicia la
   app mientras uno corre, se ejecutan dos veces: doble recargo (B4), notificaciones y
   avisos duplicados.
3. **Índices:** el barrido de mora y el roster recorren tablas completas.

Criterios de aceptación:

- Dado un webhook de Mercado Pago, cuando llega, entonces queda un log `info` con el id
  del pago, la factura y el resultado (acreditado, ignorado o rechazado por firma), sin
  datos de tarjeta.
- Dada una corrida de cualquier job, entonces queda un log al empezar y al terminar con
  cantidad de filas procesadas, fallidas y duración. Una fila que falla loguea `error` con
  su id.
- Dadas dos instancias de la app, cuando llega la hora de un job, entonces lo ejecuta una
  sola.
- Dada la consulta del barrido de mora, cuando se mira el plan en Postgres, entonces usa
  el índice `(status, due_date)`.

## Patrón de diseño usado

No aplica un patrón de diseño de código. ShedLock es un **lock distribuido sobre una
tabla JDBC**: no suma infraestructura (respeta la decisión de no tener broker externo) y
se declara con una anotación por job.

## Cambios

- **Logs:** `Logger` de SLF4J en los use cases de pago (`RegisterPayment`,
  `ProcessMpWebhook`, `CreateMpPreference`, `ApprovePaymentReceipt`,
  `RejectPaymentReceipt`), en `InvoiceFactory` y en los 5 jobs y sus `RowProcessor`.
  Niveles: `info` para hechos de negocio, `warn` para rechazos esperables (firma inválida,
  pago ya acreditado), `error` para fallas. Nunca loguear tokens, CBU ni datos de tarjeta.
- **ShedLock:** dependencias `shedlock-spring` y `shedlock-provider-jdbc-template`,
  `@EnableSchedulerLock` en un `@Configuration`, y `@SchedulerLock(name = ...,
  lockAtMostFor = ...)` en cada `@Scheduled`. `lockAtMostFor` según la duración real de
  cada job; medirla en el seed `demo` y dejar margen.
- **Índices** (`create index concurrently` si hay datos en producción):
  - `invoice (status, due_date)`: barrido de mora (`InvoiceRepository:37`).
  - `program_subject_section_enrollment (section_id)` y
    `course_subject_section_enrollment (section_id)`: el roster filtra por comisión y el
    único índice hoy es el unique `(student_id, section_id)`, que no sirve porque empieza
    por `student_id`. Verificar los nombres reales de tabla y columna en `V1__baseline.sql`.
  - `course_enrollment (status)` y `program_enrollment (status)`: barridos de cumplimiento.
  - `person_role (role_id)`: notificaciones por rol (`RoleRecipient`). Verificar antes si la
    PK compuesta ya lo cubre.

## Migración

`V{N}__shedlock_and_indexes.sql`, con N tomado al abrir el PR (hoy sería V78):

```sql
create table shedlock (
    name varchar(64) primary key,
    lock_until timestamp not null,
    locked_at timestamp not null,
    locked_by varchar(255) not null
);
create index ix_invoice_status_due_date on invoice (status, due_date);
```

## Tests

- Por cada job, un test que llame dos veces en paralelo al método anotado y verifique que
  procesa una sola vez (o un test de configuración que verifique que todos los
  `@Scheduled` tienen `@SchedulerLock`, por reflexión, para que un job nuevo no se olvide).
- Webhook: con `OutputCaptureExtension`, un pago acreditado loguea `info` y una firma
  inválida loguea `warn`, sin el secret en el log.
- Índices: no se testean con JUnit. `EXPLAIN` a mano en la verificación.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde.
- [ ] Con dos instancias locales apuntando a la misma base, forzar el cron de mora y
      confirmar un solo recargo por factura.
- [ ] `EXPLAIN` del barrido de mora y del roster usa los índices nuevos.
- [ ] Revisar los logs JSON de una corrida del job de mora y de un webhook: tienen
      `requestId` cuando aplica y no tienen datos sensibles.
