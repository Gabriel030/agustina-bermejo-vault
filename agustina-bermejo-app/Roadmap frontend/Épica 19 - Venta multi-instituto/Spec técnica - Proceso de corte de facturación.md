---
proyecto: agustina-bermejo-app
tipo: spec técnica
fecha: 2026-11-03
estado: BORRADOR, depende de las respuestas a [[Spec funcional - Proceso de corte de facturación]] §6
---

# Spec técnica — Proceso de corte de facturación

Funcional: [[Spec funcional - Proceso de corte de facturación]]. Código leído en `origin/develop` (3-nov-2026). Lo que no verifiqué está marcado **(verificar)**.

## 1. Estado actual relevante

- `platform/service/PlatformFeatureChanger.changeFeature`: `@Transactional`, `findByCodeForUpdate` (lock pesimista), chequea `If-Match` contra `version` (→ `StaleFeatureVersionException`), llama `BillingModeStateMachine.requireTransitionAllowed(before, requested, clearance)`, guarda y escribe `FeatureChangeLog` (before/after JSON, actor, motivo, `changed_at`), refresca el snapshot `afterCommit`.
- `clearanceOf`: con `previewConfirmationToken` válido (HMAC-SHA256, 15 min, atado a code+from+to+version) devuelve `preflightPassed=true`; `cutoverCompleted` viene siempre del controller (`NONE`).
- `BillingTransitionPreviewer` + `BillingShutdownImpactPort` (implementado en `billing/run/service/BillingShutdownImpactCounter`) cuentan facturas abiertas, vencidas, borradores, pagos sin conciliar, reembolsos, corridas en curso y jobs.
- Jobs y controllers de billing ya están guardados con `minMode=FULL` (PR #463, #467); el webhook de Mercado Pago es la excepción (#468).
- Candidatos de la emisión mensual: `MonthlyInvoiceCandidateFinder` (solo inscripciones con `PaymentPlanSelection` activo). Una inscripción creada en OFF/MIRROR sin plan **no** es candidata: esto ya da "hacia adelante" para quien no eligió plan.
- `MonthlyInvoiceRun` tiene `period`, `businessDate`, `pricingDate`, `status`, `trigger`; `startRunUnlessPeriodAlreadyHasOne` evita duplicar período (idempotencia de corrida ya existente).
- `EnrollmentPaymentStanding` (`billing/collections/domain`) tiene `status`, `last_closed_month`, historial de cambios con motivo (**verificar** si existe ya el motivo `MIGRATED` y el evento `STANDING_OPENED` que 19C-5 menciona).
- Auditoría de módulos: tabla `feature_change_log`; no hay endpoint de listado ni de lectura de estado con quién/cuándo.
- Último Flyway en `origin/develop`: V171 (V172 en PR abierto). Usar "siguiente libre" al crear (regla de `docs/context/workflow.md`).

## 2. Diseño

### 2.1 Modelo de datos (migración "siguiente libre")

```sql
create table billing_cutover (
  id bigserial primary key,
  feature_code varchar(40) not null,
  status varchar(12) not null,              -- EXECUTED | FAILED_CLOSED no se guarda: la transacción revierte
  from_mode varchar(10) not null,
  cutover_date date not null,               -- día 1 del primer período facturable
  base_feature_version bigint not null,     -- versión de platform_feature leída al ejecutar
  reason varchar(500) not null,
  idempotency_key varchar(64) not null,
  request_fingerprint varchar(64) not null, -- sha-256 de (code, cutoverDate, reason, ack)
  preflight_json jsonb not null,            -- checklist completo al ejecutar (auditoría)
  acknowledged_warnings jsonb not null default '[]',
  standings_opened int not null,
  executed_by_id bigint,
  executed_at timestamp not null,
  change_log_id bigint not null references feature_change_log(id),
  unique (feature_code, idempotency_key),
  check (extract(day from cutover_date) = 1)
);
create index on billing_cutover (feature_code, executed_at desc);
```

Una sola tabla porque con ejecución inmediata (Q9) no existe estado intermedio; evita máquina de estados `PREPARED→CONFIRMED→EXECUTED` de 19C-5 (se reintroduce solo si Gabriel pide aprobación en dos pasos o corte programado). `feature_change_log` gana columna nullable `cutover_id` **no**: la relación va en `billing_cutover.change_log_id` para no tocar la tabla de auditoría existente. El cuerpo de `after_json` del log incluye `cutoverDate` cuando aplica.

Lectura del corte por el motor: `shared.module.BillingActivationQuery` (`Optional<LocalDate> firstBillablePeriod()`), implementado en `platform` (misma técnica que `CurrentBillingModePort`). Si no hay filas, el valor es `empty` y rige solo el modo (compatibilidad con ambientes que ya están en FULL: **backfill de una fila** `from_mode='OFF'`, `cutover_date` = día 1 del mes de despliegue, solo si el modo actual ya es FULL — decisión de migración a confirmar, ver Riesgo R7).

### 2.2 Puertos (respetan Modulith: platform no importa billing)

- `shared.domain.BillingCutoverReadinessPort`: `CutoverChecklist evaluateCutoverReadiness(LocalDate cutoverDate)` — implementado en billing. Devuelve lista de `CutoverCheck(code, severity, status, detail, count)`.
- `shared.domain.BillingCutoverExecutionPort`: `CutoverOutcome openBillingFrom(LocalDate cutoverDate)` — implementado en billing; abre `EnrollmentPaymentStanding` de inscripciones activas con plan que no lo tengan (motivo `CUTOVER`), idempotente por inscripción; no emite facturas. Se invoca **dentro de la misma transacción** que cambia el modo (propagation REQUIRED).
- `platform` orquesta: `BillingCutoverService` (use case) + `BillingCutoverRecorder`.
- Guarda de período en billing: `BillingActivationGuard.requireNotBefore(YearMonth)` consultada por `MonthlyInvoicePlanner` / `MonthlyInvoiceCandidateFinder` y por los emisores de matrícula/admisión: períodos anteriores al corte → `NOT_APPLICABLE / BEFORE_BILLING_CUTOVER` (mismo mecanismo que `BILLING_MODE_NOT_FULL` de 19C-3). **(verificar)** puntos exactos de emisión de matrícula (`ProgramMonthlyInvoicePlanner`, `CourseMonthlyInvoicePlanner`) y el requisito `EnrollmentFeeRequirement`.

### 2.3 Endpoints (todos `PLATFORM_ADMIN`; entradas a la matriz de autorización con 404/403 para otros roles)

| Método y ruta | Uso | Respuesta |
|---|---|---|
| `GET /platform/features` y `GET /platform/features/{code}` | estado por módulo: `enabled`, `mode`, `version` (también en `ETag`), `updatedAt`, `updatedBy{id,name}`, `lastChange{reason}`, `cutover{date, executedAt}` | 200 |
| `GET /platform/features/BILLING/cutover/preflight?cutoverDate=YYYY-MM-01` | checklist + `passed` + `firstRunSimulation{invoices,total}` + `confirmationToken` HMAC (code, from, to=FULL, cutoverDate, version; 15 min) | 200; 400 `CUTOVER_DATE_INVALID` |
| `POST /platform/features/BILLING/cutover` | ejecuta el corte. Headers `Idempotency-Key` (obligatoria), `If-Match` (versión). Body `{cutoverDate, reason, confirmationToken, acknowledgedWarnings:[codes]}` | 200 `{state, cutover}`; 409 `CUTOVER_PREFLIGHT_FAILED` (con checklist), `STALE_FEATURE_VERSION`, `CUTOVER_ALREADY_EXECUTED`, `INVALID_TRANSITION_CONFIRMATION`, `IDEMPOTENCY_KEY_REUSED`; 400 `FEATURE_CHANGE_REASON_INVALID` |
| `GET /platform/features/changes?code=&from=&to=&page=` | listado de `feature_change_log` para la pantalla Auditoría (actor con nombre, motivo, before/after, `cutoverId`) | 200 paginado |
| `PUT /platform/features/BILLING` (existente) | sigue sirviendo OFF↔MIRROR y apagados con token de preview. `→FULL` por este endpoint responde 409 `INVALID_BILLING_MODE_TRANSITION` indicando usar `/cutover` | — |

`PlatformFeatureChanger` no cambia de contrato: `BillingCutoverService` arma `FeatureChange(code, mode=FULL, expectedVersion, reason, new BillingModeChangeClearance(true, true), null)` **solo después** de que el preflight revalidado dio `passed` y de ejecutar `openBillingFrom`. Así la máquina de estados mantiene su significado: `cutoverCompleted` lo afirma únicamente este servicio.

Si se aprueba Q1, `OFF→FULL` pasa a `Requirement.CUTOVER` en `TRANSITIONS` (cambio puntual + test; hoy `BillingModeStateMachineTest` lo afirma como `NONE`, **hay que actualizarlo**).

409 de versión con quién y cuándo: `StaleFeatureVersionException` hoy solo lleva el texto. Extender el cuerpo de error con `details: {currentVersion, changedBy{id,name}, changedAt}` leyendo el último `feature_change_log` (o `platform_feature.updated_*`). Es un campo aditivo al cuerpo estándar; hay que reflejarlo en `docs/api/error-catalog.md` (lo genera `ErrorCatalogTest`).

### 2.4 Idempotencia y concurrencia

- Lock: `findByCodeForUpdate(BILLING)` serializa cortes y cambios de modo (ya existe). Dos cortes simultáneos: el segundo espera, lee la versión nueva, falla por `If-Match` (409 `STALE_FEATURE_VERSION`) o, sin `If-Match`, por `FeatureAlreadyInRequestedState`/`CUTOVER_ALREADY_EXECUTED`. `If-Match` es **obligatorio** en `/cutover`.
- Reintento: la `Idempotency-Key` se guarda en `billing_cutover(feature_code, idempotency_key)` único. Misma clave + mismo `request_fingerprint` → devuelve la respuesta guardada (200, sin efectos). Misma clave + otro fingerprint → 409 `IDEMPOTENCY_KEY_REUSED` (excepción existente en `platform`). Chequeo de la clave **antes** de comparar versión, para que un reintento tras éxito no vea un falso 409 de versión.
- Atomicidad: preflight revalidado, `openBillingFrom`, cambio de modo, `feature_change_log` y `billing_cutover` en una transacción. El refresh del snapshot sigue `afterCommit`. En un despliegue de varias instancias el snapshot de otras instancias se refresca por su mecanismo actual (**verificar** `FeatureSnapshotHolder` si hay más de un nodo; con una instancia por instituto no aplica).
- Carrera con la noche: el corte no corre mientras haya `runsInProgress > 0` (chequeo bajo el lock). Una corrida que arranca entre el chequeo y el commit lee el modo viejo (`MIRROR`) y no emite: seguro.

### 2.5 Catálogo de errores (nuevos; `retryable=false`, todos 409 salvo indicado)

`CUTOVER_PREFLIGHT_FAILED` (con `violations` = checks en FAIL), `CUTOVER_ALREADY_EXECUTED`, `CUTOVER_DATE_INVALID` (400), `CUTOVER_WARNINGS_NOT_ACKNOWLEDGED`. Reutilizados: `STALE_FEATURE_VERSION`, `INVALID_TRANSITION_CONFIRMATION`, `INVALID_BILLING_MODE_TRANSITION`, `IDEMPOTENCY_KEY_REUSED`, `FEATURE_CHANGE_REASON_INVALID`. Ninguno es reintentable: por la política de 409 el front relee y decide. El `POST` es seguro de reintentar ante red/502 gracias a la `Idempotency-Key` (el front lo permite porque la lleva).

## 3. Riesgos de dinero y mitigaciones

| # | Riesgo | Mitigación |
|---|---|---|
| R1 | Corte retroactivo genera recargos/suspensiones sobre deuda sin gestionar (D-165 impide condonar) | Fecha no anterior al mes en curso (BLOCKER) + guarda `BEFORE_BILLING_CUTOVER` en el motor; test temporal |
| R2 | Emisión con precios/configuración faltantes → facturas mal o nada | Checks `YEAR_TERMS`, `PRICES`, `LATE_PAYMENT`, `ISSUANCE` bloqueantes; simulación del primer mes visible |
| R3 | Doble corte/doble apertura de estados | Lock + `If-Match` + idempotency key + apertura idempotente por inscripción |
| R4 | Matrícula del ciclo en curso exigida a quien nunca se le emitió → bloqueo masivo de inscripciones (D-010, D-166) | Excepción explícita del ciclo previo al corte (Q2); test `enrollmentFeeRequirementIgnoresCyclesBeforeCutover` |
| R5 | Avisos de cobranza empiezan de golpe | WARN reconocido + notificaciones solo desde el corte (D-488 inverso) |
| R6 | Facturas de FULL anterior mezcladas con el corte nuevo | Preflight las lista; no se tocan; mora no corre en el período apagado (Q5) |
| R7 | Ambientes ya en FULL (demo/dev) sin fila de corte | Backfill de una fila al migrar, solo si el modo actual es FULL; sin fila + modo FULL = comportamiento previo (sin guarda) |
| R8 | Webhook MP guardó eventos con billing apagado y no se reprocesan (decisión 1-nov) | Fuera de alcance; el preflight muestra cantidad de eventos sin procesar como INFO (**verificar** tabla de eventos del webhook) |

**Datos que se tocan**: `platform_feature`, `feature_change_log`, `billing_cutover` (nueva), `enrollment_payment_standing` y su historial (solo altas para inscripciones sin estado). **Que NO se tocan**: `invoice`, `payment`, `refund`, `current_account_entry`, notas, versiones de configuración/precios, datos académicos.

## 4. Tests exigidos (nombres en inglés; `@Tag("D-xxx")` por decisión verificada; usar el simulador temporal de V2-12 y `Clock` fijo)

Dominio / unitarios: `offToFullRequiresCutoverWhenQ1Approved`, `mirrorToFullWithoutCutoverIsRejected`, `cutoverDateMustBeFirstOfMonthAndNotBeforeCurrentMonth`, `preflightFailsWhenYearTermsMissing` (uno por check), `warningsMustBeAcknowledged`, `confirmationTokenBoundToCutoverDate`.
Integración: `cutoverIsAtomicWhenOpeningStandingsFails`, `secondCutoverWithSameKeyReturnsStoredResult`, `sameKeyDifferentPayloadIsRejected`, `concurrentCutoversOnlyOneWins` (dos hilos), `staleVersionReportsWhoAndWhen`, `changesEndpointListsAuditWithActorNames`, `nonPlatformAdminGets404` (matriz de autorización).
**Escenarios con paso del tiempo (obligatorios por la regla de billing):**
1. *Espejo un mes y luego corte*: 1-mar `MIRROR`; 5-mar y 20-mar se inscriben 3 alumnos con plan; noche del 15-mar y 1-abr: no se emite, no hay recargo ni aviso; 10-abr corte con fecha 1-may; 1-may emite solo mayo para los 3 (precio vigente a esa fecha, D-035/D-054); noche del 15-may sin recargos; 12-may factura vencida del mes genera recargo normal; ninguna factura con período marzo/abril; estados de cobranza `UP_TO_DATE`.
2. *Corte a mitad de mes*: 14-abr corte con fecha 1-may (default) → el 15-abr nada; 1-may emite. Variante (si Q4 elige "mes en curso"): corte el 14-abr con fecha 1-abr → se rechaza `CUTOVER_DATE_INVALID` o, si se aprueba emisión inmediata, una sola corrida manual con simulación (D-055/D-160) sin duplicar con el job del 1-may.
3. *Vuelta*: `FULL → MIRROR (20-jun) → FULL`: sin corte nuevo 409; con corte 1-ago: julio no se emite ni recarga; las facturas abiertas de mayo/junio siguen con su estado congelado, sin recargo por julio; agosto emite normal.
4. *Alumno que se da de baja en espejo*: no queda deuda ni NC tras el corte.

## 5. Decisiones D-xxx a registrar en `docs/billing/decision-registry.md` y en la tabla del vault

Numeración: **siguiente libre** (último visto en el repo: D-519; el vault puede ir adelante, verificar antes). Propuestas:

| Propuesta | Contenido | Relación |
|---|---|---|
| D-A | Corte completado = transacción atómica con fecha, apertura de estados y cambio de modo; preflight revalidado en la transacción | precisa D-479 |
| D-B | Fecha de corte: día 1, mes en curso o futuro, nunca retroactiva | precisa D-479, respeta D-165 |
| D-C | Saldo de apertura 0 sin importación externa | **CHOQUE con D-479** ("solo con fecha de corte y saldo de apertura") y con 19C-5c; ver abajo |
| D-D | Preflight: bloqueantes vs advertencias, advertencias reconocidas y auditadas | nuevo |
| D-E | `OFF→FULL` exige corte (si Q1) | **CHOQUE con la implementación actual** (`BillingModeStateMachine` OFF→FULL = NONE); no con D-479, que ya lo pide |
| D-F | Volver de `FULL` exige corte nuevo; el período en espejo/OFF no se factura | ratifica D-479, D-488 |
| D-G | Matrícula/admisión de períodos previos al corte no se emite ni se exige | precisa D-010, D-166; **tocar con cuidado**: leer ambas |
| D-H | Auditoría de cortes: idempotencia por clave, quién/cuándo en 409 | nuevo |

Choques marcados, nada contradicho sin avisar: (1) D-479 vs decisión 31-oct "sin backfill / sin asistente de corte" — resuelto proponiendo saldo cero y D-479 `parcial`, pendiente de tu OK; (2) D-479 "corte supuesto día 1 del mes a confirmar (Q12)" — esta spec lo fija en día 1; (3) D-165: el corte no puede perdonar ni crear NC masivas; no lo hace; (4) D-488 congela estado de cobranza al apagar: el corte no lo levanta salvo abrir estado a inscripciones sin estado; (5) D-160 emisión el día 1: respetada, el corte no emite fuera de la corrida; (6) D-485 webhook: sin cambios.

## 6. Plan de paquetes (≤100k de plataforma c/u, revisión solo plata/contrato)

| Paquete | Alcance | Est. | Depende de |
|---|---|---|---|
| CUT-0 | Respuestas a Q1–Q10 + mockup del asistente sumado al de Plataforma · Módulos y revisado por `ux-advisor` | — | Gabriel |
| CUT-1 | Migración + `billing_cutover`, `BillingCutoverService/Recorder`, estado `GET /platform/features[/{code}]` con versión, `GET changes`, 409 con quién/cuándo, errores + catálogo, ajuste de la máquina (Q1) | ~85k | CUT-0 |
| CUT-2 | Preflight en billing: `BillingCutoverReadinessPort` + checks + simulación + token y endpoint | ~90k | CUT-1 |
| CUT-3 | Ejecución: `BillingCutoverExecutionPort` (apertura de estados), `BillingActivationGuard` en planificadores y matrícula/admisión, excepción de matrícula previa | ~95k | CUT-1 (en paralelo con CUT-2) |
| CUT-4 | Escenarios temporales 1–4, concurrencia e idempotencia, matriz de autorización | ~80k | CUT-2, CUT-3 |
| CUT-5 | Front: asistente de corte en Plataforma · Módulos + pantalla Auditoría (reglas de pantallas de cambio, Hoy/Nuevo/Diferencia, poco texto) | ~90k | CUT-4 y mockup aprobado |

Orden: CUT-0 → CUT-1 → (CUT-2 ∥ CUT-3) → CUT-4 → CUT-5. Cada paquete entrega algo observable (CUT-1: auditoría y estado consultables; CUT-2: checklist consultable; CUT-3+4: se puede encender facturación por API; CUT-5: por pantalla).

## 7. Cosas que no verifiqué

Entidades de datos bancarios/medios de cobro e instituto (para `PAYMENT_METHOD_ENABLED` y `FISCAL_DATA_PRESENT`), existencia del motivo `MIGRATED`/evento `STANDING_OPENED`, puntos exactos de emisión de matrícula/admisión y del requisito de matrícula, cantidad de nodos con snapshot, tabla de eventos del webhook. Todo se resuelve en CUT-1/CUT-2 con lectura previa; ninguno cambia el diseño salvo que falte alguna entidad (en cuyo caso el check pasa a WARN hasta que exista).
