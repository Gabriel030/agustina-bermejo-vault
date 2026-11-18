---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada, con preguntas abiertas
---

> [!warning] Archivada (7-oct-2026): reemplazada por V2-06 (configuración versionada); sus preguntas Q13–Q25 están en el Registro (D-111…D-123, pendientes). Vigente: [[Propuesta - Motor de facturación v2]], [[Registro de decisiones de facturación]]

# Fase 18.14 — Configuración de facturación versionada

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones compartidas".
Segunda fase del blindaje del motor de facturación ([[Auditoría - Blindaje del motor de facturación]] §4.3).
Requisito de Gabriel (4 de octubre de 2026): **configuración concentrada** en un solo lugar; el
administrativo la ve y **propone** cambios que el director **aprueba**; el director modifica directo;
cada cambio queda **versionado, auditado y con fecha de vigencia**, e impacta solo lo que se emite
desde entonces. La factura guarda la versión de configuración y el precio aplicado.

Dos entregas con PR propio:

| Entrega | Qué es | Estimación |
|---|---|---|
| **18.14a** Backend | Versiones inmutables, flujo proponer/aprobar/rechazar/retirar, vigencia, resolución por fecha en el planificador, `invoice.configuration_version_id`, migración de datos actuales a versión 1 | ~350k tokens (Sonnet medio) |
| **18.14b** Front | Pantalla única "Configuración de facturación" (mockup + `ux-advisor` antes de programar), bandeja de aprobaciones, historial con diferencias | ~250k tokens (Sonnet medio) |

## Depende de

- [[Fase 18.13 - Blindaje estructural del motor de facturación]] mergeada (18.13a y 18.13b): base de
  políticas (`shared.domain.policy`), `ChargeIssuer` (único lugar donde se guarda la versión en la
  factura), políticas de coherencia y congelamiento del año lectivo y de la política de mora
  (se reutilizan tal cual como validación de cada propuesta), `CollectionsPolicyTerms`.
- Las preguntas Q13–Q22 del final; **bloquean** Q13, Q14, Q18 y Q21.

Queda **sin resolver** al terminar 18.14: el planificador sigue siendo una cadena de `if` (consume la
versión vigente en vez de la plantilla, pero no cambia sus reglas) y el estado de cobranza sigue con
setter: [[Fase 18.15 - Políticas de cargos y estado de cobranza]].

Completa lo que 18.13 dejó abierto: borra las reglas ArchUnit temporales
`yearTemplateIsMutatedOnlyByConfiguration` (la plantilla deja de tener parámetros editables) y la
edición en el lugar de `CollectionsPolicy`.

## Estado actual verificado (`origin/develop` `7e48c2b`)

| Hecho | Dónde |
|---|---|
| Configuración del año: `PATCH /year-billing-templates/{id}/configuration`, solo `DIRECTOR`, edita la plantilla en el lugar y publica `YearBillingConfiguredEvent` | `billing/controller/ProgramYearBillingTemplateController.java:87-88`; `billing/usecase/cohort/UpdateYearBillingConfigurationService.java:31-37` |
| Descuento de ingreso: `PATCH /cohorts/{id}/entry-fee-discount`, `ADMINISTRATIVO` o `DIRECTOR`, sin aprobación | `ProgramYearBillingTemplateController.java:93-94`; `UpdateCohortEntryFeeDiscountService.java:23` |
| Política de mora: append-only con `effective_from`, global (no por carrera), crea solo `DIRECTOR`, sin pantalla en el front | `CollectionsPolicyController.java:27-35`; grep `collections-policy` en `frontend/src`: 0 |
| Precios: `PriceRevision` append-only con `effective_from = hoy` siempre (no hay aumento programado) | `billing/service/PriceRevisionService.java:28-50` |
| Plantilla: 12 parámetros de cobro en `program_year_billing_template` | `V86__enrollment_fee_planner.sql:1-12` |
| Fuentes de configuración fuera de la base: `app.billing.recurring-fee-due-days` (cursos y UPFRONT), `app.billing.irregular-term-types`, ventana 1-5 (`MonthlyInstallmentIssuanceJob.java:35`), umbral de 6 meses (`YearCycle.java:9`) | — |
| Dato muerto: `program_cohort.enrollment_fee_month` (solo lo lee `ProgramEnrollment.isEnrollmentFeeMonth`, que no tiene llamadores) | `ProgramCohort.java:44,61-69`; `ProgramEnrollment.java:76-77` |
| Front actual del año lectivo | `frontend/src/features/gestion-academica/pages/DirectorAniosLectivos*`, `components/AniosLectivosSection*`, `hooks/useCohorts.js` |

## Flujos (spec funcional)

### Qué se versiona (los "ámbitos")

| Ámbito | Clave | Contenido de cada versión |
|---|---|---|
| `YEAR_TERMS` | carrera + año lectivo (`Term`) | los 12 parámetros de la plantilla: matrículas (cantidad, meses), anticipación, días de vencimiento de matrícula tardía y de cuota, pausa, bloqueos, solo finales, baja del suspendido al cierre del cuatrimestre, cantidad de cuotas |
| `COHORT_ENTRY` | cohorte | descuento de ingreso |
| `COLLECTIONS` | global (Q20) | `CollectionsPolicyTerms` |
| `PRICE` | carrera o curso + tipo de cargo | monto (`Money`) — Q21 |
| `COURSE_TERMS` | curso | días de vencimiento de cuota de curso (hoy la propiedad `app.billing.recurring-fee-due-days`) — Q22 |

### Ciclo de vida de una versión

```mermaid
stateDiagram-v2
    [*] --> PROPOSED: administrativo propone
    [*] --> APPROVED: director publica directo
    PROPOSED --> APPROVED: director aprueba
    PROPOSED --> REJECTED: director rechaza (motivo)
    PROPOSED --> WITHDRAWN: quien propuso la retira
    APPROVED --> CANCELLED: director cancela antes de la vigencia (Q17)
    REJECTED --> [*]
    WITHDRAWN --> [*]
    CANCELLED --> [*]
```

- La **versión vigente** de un ámbito a una fecha `d` es la `APPROVED` con mayor `effectiveFrom ≤ d`
  (desempate por `approvedAt`). "Reemplazada" no es un estado: se deriva.
- Una versión es **inmutable** desde que se crea: corregir una propuesta es retirarla y proponer otra.
- `effectiveFrom ≥ hoy` (Q13). Si es hoy, aplica a lo que se emita después del momento de aprobación.
- Al aprobar, se re-evalúan las políticas de coherencia y congelamiento de 18.13 contra lo emitido **a
  ese momento** (entre la propuesta y la aprobación pudo emitirse algo). Si fallan, la aprobación se
  rechaza con las violaciones y la propuesta sigue `PROPOSED`.
- Una propuesta abierta por ámbito a la vez (Q18): la segunda da 409 `PROPOSAL_ALREADY_OPEN`.
- Al aprobarse una versión `YEAR_TERMS` con vigencia hoy se publica `YearBillingConfiguredEvent`
  (ya existe) para completar lo pendiente; con vigencia futura, lo toma el job en su ventana.
- Lo emitido **no se recalcula nunca**: una factura `PENDING` emitida con la versión vieja conserva
  monto, vencimiento y período (Q14).

### Roles

| Rol | Puede |
|---|---|
| ADMINISTRATIVO | ver todo (vigente, propuestas, historial); proponer en cualquier ámbito (Q16); retirar sus propuestas |
| DIRECTOR | todo lo anterior; aprobar o rechazar con motivo; publicar directo (queda `APPROVED` con `approvedBy = proposedBy` y marca `directPublication`); cancelar una aprobada antes de su vigencia |
| Otros | 403 |

Notificaciones (Outbox, patrón existente): al director cuando hay una propuesta nueva; a quien
propuso cuando se aprueba o rechaza (Q19).

### Criterios de aceptación

- Dado un administrativo, cuando propone 2 matrículas para 2028 con vigencia 1-dic-2027, entonces queda `PROPOSED`, la plantilla vigente no cambia y el job no la usa.
- Dado el director, cuando aprueba esa propuesta, entonces queda `APPROVED` con quién y cuándo; desde el 1-dic-2027 el planificador la usa (con `MutableClock`).
- Dado el director, cuando rechaza sin motivo, entonces 400; con motivo, `REJECTED` y notificación al proponente.
- Dado una propuesta con vigencia ayer, entonces 400 `RETROACTIVE_EFFECTIVE_DATE`.
- Dado una propuesta que pasa de 2 a 1 matrículas y, antes de aprobarla, se emite la matrícula 1, cuando el director aprueba, entonces 409 `FEE_COUNT_FROZEN` y la propuesta sigue abierta.
- Dado una segunda propuesta abierta del mismo ámbito, entonces 409.
- Dado un preceptor o un alumno, cuando intenta proponer o aprobar, entonces 403.
- Dado una factura emitida en marzo con la versión 1 y una versión 2 aprobada en abril que cambia el vencimiento, entonces la factura de marzo conserva su vencimiento y su `configuration_version_id = v1`; la de mayo tiene `v2`.
- Dado un aumento de precio aprobado con vigencia 1-sep, entonces las cuotas de agosto usan el precio viejo y las de septiembre el nuevo, y cada una guarda su `price_revision_id` (18.13).
- Dado el director que cancela una versión aprobada con vigencia futura, entonces deja de aplicar; si ya está vigente, 409 `VERSION_ALREADY_EFFECTIVE`.
- Dado el historial de un ámbito, entonces cada versión muestra quién propuso, quién decidió, cuándo, motivo, vigencia y las diferencias contra la anterior.

### Flujos de UI (18.14b) — **pasan por `ux-advisor` y por la skill `vidrio-liquido-mockup` antes de programar**

Pantalla única **Configuración de facturación** (gestión, director y administrativo). Contenido
mínimo, sin decidir todavía layout ni componentes (eso lo define el mockup contra
`docs/context/components.md`):

1. **Selector de ámbito**: carrera → año lectivo; cohortes de ese año; política de mora; precios de la carrera; cursos.
2. **Vista "Vigente"** de cada ámbito: valores actuales en castellano, con "vigente desde", "aprobada por" y, si existe, la próxima versión aprobada con su fecha ("Desde el 1 de diciembre: ...").
3. **Proponer cambio** (administrativo) / **Cambiar** (director): formulario con los valores vigentes precargados, fecha de vigencia (mínimo hoy) y motivo. Antes de enviar, validación en vivo contra el backend (`POST .../validate`) que muestra todas las violaciones (contrato de Q12 de 18.13) y, si hay facturas ya emitidas afectadas por el congelamiento, cuáles.
4. **Bandeja de aprobaciones** (director): propuestas abiertas de todos los ámbitos, cada una con diferencias resaltadas contra la vigente, quién y cuándo propuso, y acciones **Aprobar** / **Rechazar** (motivo obligatorio). Contador en el menú.
5. **Mis propuestas** (administrativo): estado de cada una y **Retirar** mientras esté abierta.
6. **Historial** por ámbito: línea de tiempo de versiones con estado, actores, motivo, vigencia y diferencias.
7. Todo texto en castellano; estados traducidos (Propuesta, Aprobada, Rechazada, Retirada, Cancelada); montos con 2 decimales.

Reemplaza la edición directa actual de `DirectorAniosLectivos` y del descuento de cohorte (que pasan a
mostrar la vigente y abrir el flujo de cambio).

## Patrón de diseño usado

- **Versión inmutable append-only con vigencia** (mismo patrón que ya usan `PriceRevision` y
  `CollectionsPolicy`, generalizado): cada cambio es una fila nueva; la vigente se resuelve por fecha.
  Elegido sobre "editar en el lugar + tabla de auditoría" porque la factura puede apuntar a la versión
  exacta con la que se emitió y nada retroactivo es posible por construcción.
- **State** para el flujo de aprobación (`ApprovalStatus` con tabla de transiciones en `ApprovalRecord`,
  igual técnica que la máquina de `Invoice` de 18.13).
- **Strategy por ámbito** (`ConfigurationScopeHandler<V>`: valida, materializa y resuelve la vigente
  de `YEAR_TERMS`, `COHORT_ENTRY`, `COLLECTIONS`, `PRICE`, `COURSE_TERMS`), con un flujo de aprobación
  común (`ConfigurationApprovalWorkflow`). Evita un `switch` por tipo y que agregar un ámbito toque el flujo.
- **Specification / Policy** (reutiliza tal cual de 18.13): coherencia y congelamiento evaluados al
  proponer y otra vez al aprobar; nuevas `EffectiveDateNotRetroactivePolicy`, `SingleOpenProposalPolicy`,
  `ApproverRolePolicy`.
- **Use Case por operación** (convención del repo): `ProposeConfigurationChangeUseCase`,
  `PublishConfigurationChangeUseCase`, `ApproveConfigurationChangeUseCase`, `RejectConfigurationChangeUseCase`,
  `WithdrawConfigurationChangeUseCase`, `CancelApprovedConfigurationUseCase`, `ValidateConfigurationChangeUseCase`,
  `GetConfigurationOverviewUseCase`, `ListConfigurationHistoryUseCase`, `ListPendingApprovalsUseCase`.
- **Outbox** (existente) para las notificaciones.

## Diseño técnico

### Modelo

```
billing/configuration/entity/
  ApprovalRecord (embeddable): status, proposedBy, proposedAt, decidedBy, decidedAt, decisionReason,
                               changeReason, directPublication, effectiveFrom
  YearTermsVersion: program, term, terms (YearBillingTerms embebido), approval
  CohortEntryVersion: cohort, entryFeeDiscount (Percentage), approval
  CollectionsPolicyVersion: terms (CollectionsPolicyTerms embebido), approval      (reemplaza a CollectionsPolicy)
  PriceVersion: PriceRevision gana ApprovalRecord                                   (si Q21 = sí)
  CourseTermsVersion: course, recurringFeeDueDays, approval                         (si Q22 = sí)
billing/configuration/domain/
  YearBillingTerms (record con builder validado por las políticas de coherencia de 18.13)
  ConfigurationScope (sealed: YearTerms(programId, termId), CohortEntry(cohortId), Collections, Price(...), CourseTerms(courseId))
  EffectiveConfiguration (lo que el planificador recibe: YearBillingTerms + versionId)
```

`ProgramYearBillingTemplate` queda como **identidad** del año lectivo (carrera + `Term`, único) y
pierde los 12 parámetros; el planificador recibe `EffectiveConfiguration` resuelta a la fecha de
emisión por `ChargePlanningContextLoader`. `YearCycle` pasa a construirse con `YearBillingTerms`.

`Invoice` gana `configurationVersionId` (FK a `year_terms_version`, nulo para cursos, ad hoc y
facturas anteriores). Lo completa el `ChargeIssuer` a partir del `PlannedCharge`.

### Endpoints

| Método y ruta | Rol | Qué hace |
|---|---|---|
| `GET /billing-configuration/overview?programId=` | ADMINISTRATIVO, DIRECTOR | vigente y próxima por ámbito de la carrera |
| `GET /billing-configuration/{scope}/{key}/versions` | ADMINISTRATIVO, DIRECTOR | historial con diferencias |
| `POST /billing-configuration/{scope}/{key}/proposals` | ADMINISTRATIVO, DIRECTOR | propone (201, `PROPOSED`) |
| `POST /billing-configuration/{scope}/{key}/publications` | DIRECTOR | publica directo (201, `APPROVED`) |
| `POST /billing-configuration/{scope}/{key}/validate` | ADMINISTRATIVO, DIRECTOR | evalúa sin persistir (200 con violaciones) |
| `POST /billing-configuration/versions/{id}/approve` | DIRECTOR | aprueba |
| `POST /billing-configuration/versions/{id}/reject` `{ reason }` | DIRECTOR | rechaza |
| `POST /billing-configuration/versions/{id}/withdraw` | quien propuso | retira |
| `POST /billing-configuration/versions/{id}/cancel` `{ reason }` | DIRECTOR | cancela antes de la vigencia |
| `GET /billing-configuration/pending-approvals` | DIRECTOR | bandeja |

Se eliminan `PATCH /year-billing-templates/{id}/configuration`, `PATCH /cohorts/{id}/entry-fee-discount`
y `POST /collections-policy` (el front se adapta en 18.14b; hasta entonces 18.14a mantiene los
`PATCH` como alias que crean una publicación directa del director, para no romper el front en medio).

### Excepciones nuevas

`ProposalAlreadyOpenException` (409), `IllegalApprovalTransitionException` (409),
`VersionAlreadyEffectiveException` (409), `RetroactiveEffectiveDateException` (400),
`ConfigurationVersionNotFoundException` (404), `NotProposalOwnerException` (403).

### Observabilidad

`info` en cada transición (`ambito, clave, version, estado, actor, vigencia`); el plan de cargos
loguea la `configurationVersionId` usada; `GET .../versions` es la auditoría consultable.

## Migración (números al abrir el PR)

```sql
create table year_terms_version (
    id bigint generated by default as identity primary key,
    program_id bigint not null references program (id),
    term_id bigint not null references term (id),
    recurring_fee_invoices_count integer not null check (recurring_fee_invoices_count > 0),
    enrollment_fee_count integer not null check (enrollment_fee_count in (1, 2)),
    first_enrollment_fee_month integer not null check (first_enrollment_fee_month between 1 and 12),
    second_enrollment_fee_month integer check (second_enrollment_fee_month is null or second_enrollment_fee_month between 1 and 12),
    enrollment_fee_lead_months integer not null check (enrollment_fee_lead_months between 0 and 6),
    late_enrollment_fee_due_days integer not null check (late_enrollment_fee_due_days between 1 and 60),
    recurring_fee_due_days integer not null check (recurring_fee_due_days between 1 and 60),
    withdraw_suspended_at_term_end boolean not null,
    pays_while_paused boolean not null,
    blocks_enrollment boolean not null,
    blocks_exam_registration boolean not null,
    blocks_certificates boolean not null,
    require_enrollment_fee_for_final_exam_only_students boolean not null,
    status varchar(20) not null check (status in ('PROPOSED','APPROVED','REJECTED','WITHDRAWN','CANCELLED')),
    effective_from date not null,
    change_reason varchar(1000) not null,
    proposed_by_id bigint not null references person (id),
    proposed_at timestamp(6) not null,
    decided_by_id bigint references person (id),
    decided_at timestamp(6),
    decision_reason varchar(1000),
    direct_publication boolean not null default false,
    constraint ck_year_terms_version_decided check (status = 'PROPOSED' or (decided_by_id is not null and decided_at is not null)),
    constraint ck_year_terms_version_rejection_reason check (status not in ('REJECTED','CANCELLED') or decision_reason is not null)
);
create unique index uk_year_terms_version_open on year_terms_version (program_id, term_id) where status = 'PROPOSED';
create unique index uk_year_terms_version_effective on year_terms_version (program_id, term_id, effective_from) where status = 'APPROVED';
alter table invoice add column configuration_version_id bigint references year_terms_version (id);
```

Tablas análogas para `cohort_entry_version`, `collections_policy_version` (o columnas de aprobación
en `collections_policy`), y columnas de aprobación en `price_revision` según Q21.

**Datos actuales → versión 1:** por cada plantilla, una fila `APPROVED` con sus valores,
`effective_from = term.start_date` (o `created_at::date` si el `Term` no tiene fechas, que 18.13 ya
no permite configurar), `proposed_by_id = decided_by_id = created_by_id`, `direct_publication = true`,
`change_reason = 'Versión inicial migrada'`. Facturas anteriores: `configuration_version_id` nulo
(no se infiere). Las columnas de parámetros de `program_year_billing_template` se borran en la misma
migración, después de copiar. `program_cohort.enrollment_fee_month` se borra (dato muerto, Q22).

## Tests

- Unitarios: tabla completa de `ApprovalStatus` × acciones; `YearBillingTerms` builder (reusa los casos de coherencia de 18.13); resolución de vigente por fecha (antes de la primera, el mismo día, desempate, cancelada).
- Integración (Testcontainers + `MutableClock`):

| # | Tipo | Esperado |
|---|---|---|
| C01 | feliz | administrativo propone, director aprueba, el job del mes de vigencia usa la versión nueva; la factura guarda `v2` |
| C02 | feliz | director publica directo con vigencia futura; hasta ese día rige `v1` |
| C03 | infeliz | vigencia pasada → 400 |
| C04 | infeliz | segunda propuesta abierta → 409 |
| C05 | borde | emisión entre propuesta y aprobación que congela → aprobación 409, propuesta sigue abierta |
| C06 | infeliz | administrativo aprueba → 403; preceptor propone → 403 |
| C07 | feliz | rechazo con motivo; notificación en Outbox |
| C08 | feliz | retiro por el proponente; otro administrativo no puede retirarla (403) |
| C09 | borde | cancelación de aprobada futura OK; de aprobada vigente → 409 |
| C10 | borde | factura `PENDING` de `v1` sigue igual tras aprobar `v2` (monto, vencimiento, período) |
| C11 | feliz | aumento de precio programado aplica desde su fecha (si Q21) |
| C12 | feliz | nueva política de mora con vigencia futura: el barrido usa la vieja hasta ese día |
| C13 | regresión | escenarios de `ChargeSequenceTest` y de 18.13 sin cambios con la versión 1 migrada |
| C14 | migración | sobre una base con plantillas de 18.11, cada plantilla tiene exactamente una versión 1 con los mismos valores |

- Front (Vitest): formulario con validación en vivo, bandeja con aprobar/rechazar, historial, estados traducidos, permisos por rol.

## Verificación

- `./mvnw clean verify` y lint y tests del front en verde.
- Demo: proponer como administrativo, aprobar como director, avanzar el reloj (perfil demo) y ver la emisión con la versión nueva; revisar el historial.
- `grep -rn "app.billing.recurring-fee-due-days" backend/src/main` → 0 (si Q22).
- Reporte de QA endpoint por endpoint.

## Preguntas para Gabriel

13. **Q13 (bloquea) — Vigencia retroactiva.** (a) Nunca: `effectiveFrom ≥ hoy` para todos; (b) el director puede con fecha pasada. **Recomiendo (a)**: lo emitido no se toca y una vigencia pasada no cambiaría nada emitido, solo confundiría el historial.
14. **Q14 (bloquea) — Facturas `PENDING` emitidas con la versión vieja.** (a) Quedan como están (monto, vencimiento); (b) se reajustan al precio nuevo mientras no estén pagas. **Recomiendo (a)**, coherente con "las cuotas ya emitidas conservan su precio" (18.11).
15. **Q15 — El director propone.** (a) Publica directo y queda auditado; (b) necesita aprobación de otro director. **Recomiendo (a)** (hay un solo director por instituto en los datos actuales).
16. **Q16 — Ámbitos que puede proponer el administrativo.** (a) Todos; (b) todos menos política de mora. **Recomiendo (a)**: igual aprueba el director.
17. **Q17 — Cancelar una aprobada con vigencia futura.** (a) Sí, el director, con motivo; (b) no, se corrige con otra versión. **Recomiendo (a).**
18. **Q18 (bloquea) — Propuestas simultáneas por ámbito.** (a) Una abierta a la vez; (b) varias, se aprueban en orden. **Recomiendo (a)**: evita que dos propuestas se pisen.
19. **Q19 — Notificaciones.** (a) Al director por propuesta nueva y al proponente por decisión; (b) solo bandeja, sin avisos. **Recomiendo (a)**, con el Outbox existente.
20. **Q20 — Política de mora por carrera o global.** Hoy es global. (a) Global; (b) por carrera. **Recomiendo (a)** para esta fase; (b) es una feature aparte.
21. **Q21 (bloquea) — Precios en el mismo flujo.** (a) Sí: los aumentos los propone administración y aprueba el director, con vigencia futura (resuelve además Q13 de 18.12); (b) los precios siguen fuera. **Recomiendo (a)**: el precio es la configuración que más afecta a la factura.
22. **Q22 — Configuración que hoy vive en propiedades o constantes.** Vencimiento de cuota de curso (`app.billing.recurring-fee-due-days`), tipos irregulares de `Term` (`app.billing.irregular-term-types`), ventana de emisión 1-5, umbral de 6 meses de `YearCycle`, y el dato muerto `program_cohort.enrollment_fee_month`. **Recomiendo:** los dos primeros a configuración versionada (curso y carrera); ventana y umbral quedan como constantes operativas documentadas; borrar el dato muerto.
