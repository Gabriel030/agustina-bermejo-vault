---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-06 — Configuración versionada

Fase del [[Propuesta - Motor de facturación v2]] (§14). Es la 18.14a ([[Fase 18.14 - Configuración de facturación versionada]], archivada) reescrita sobre v2 con **todas** las respuestas de Gabriel del 7 de octubre de 2026 (Q13–Q25, NR1–NR3 y las preguntas P1–P5 de esta spec, D-210 a D-215) y con los ámbitos nuevos de v2 (mora con recargo mensual y tope, emisión, imputación del saldo a favor, pago anual). Toda propuesta del administrativo es un `AuthorizationRequest` (D-176): una sola bandeja del director. El front (18.14b) es **V2-16**. **Rediseño del 2026-10-07 (D-214):** el precio deja de ser un ámbito de la configuración y pasa a ser un agregado propio, `Price` con versiones `PriceVersion` inmutables, en sus propias entregas (V2-06b y V2-06c).

Obligatorios: [[Arquitectura y patrones - Motor de facturación v2]], [[Estrategia de pruebas - Motor de facturación v2]], [[Plan de implementación - Base compartida]]. Código citado: `origin/develop` `fcbbfe0`, rutas relativas a `backend/src/main/java/com/red_escuela/backend/`; se usan los nombres posteriores a V2-02a (`LatePaymentSettings`, `MONTHLY_INSTALLMENT`, …) citando el archivo de hoy.

## Entregas

Propuesta ~450k → ×1,4 ≈ 630k en dos PR. Con el precio como agregado propio (D-214, D-215) pasa a **tres PR, ~620k base → ~870k ×1,4**.

**Corte de precios (decisión del 2026-10-07).** Los precios se separan en dos entregas propias (V2-06b y V2-06c) **dentro de V2-06**, no en una fase nueva: comparten con la configuración el circuito (`AuthorizationRequest`, `DirectorAuthorizationHandler`, vencimiento de propuestas, avisos), las reglas D-111/D-115/D-116/D-180 y la misma pantalla de V2-16, así que una fase aparte duplicaría dependencias sin ganar independencia. Sí van en su propio subpaquete (`billing.pricing`) y **V2-06b corre en paralelo con V2-06a** (solo necesita V2-02 y la `StateTransitionTable` de V2-01). El corte b/c separa lo que cambia el modelo y la emisión (b) de lo que agrega el circuito de propuesta del administrativo (c), que necesita lo de V2-06a.

| Entrega | Qué es | Migración | Depende de | Estimación base → ×1,4 |
|---|---|---|---|---|
| **V2-06a** Versiones, propuestas y ámbitos de configuración | `ConfigurationVersion` genérica (vigencia, estado, valores tipados), ámbitos `YEAR_TERMS`, `COHORT_ENTRY`, `LATE_PAYMENT`, `ISSUANCE`, `ALLOCATION`, `ANNUAL_UPFRONT`, `COURSE_TERMS`, `IRREGULAR_TERMS`; propuesta del administrativo como `AuthorizationRequest`; publicación directa del director; cancelación antes de regir; vencimiento de propuestas no decididas (`EXPIRED`); avisos; resolución de la versión vigente por fecha; migración de lo actual a versión 1 | sí | V2-02, V2-00c2 | ~250k → ~350k |
| **V2-06b** Precio versionado: modelo, migración y emisión | agregado `Price` + `PriceVersion` inmutable + `PriceVersionStatusStateMachine` (tabla compartida) e historial; migración de `price_revision` a `price_version` (renombre + columnas nuevas) y alta de `price`; `invoice_line.price_revision_id` → `price_version_id`; resolución por fecha (`findVersionEffectiveOn`) y `NO_EFFECTIVE_PRICE` en la emisión; publicación directa del director con inicio hoy o futuro y cancelación antes de regir; fin de `PriceRevisionService`/`PriceRevision` | sí | V2-02 (en paralelo con V2-06a) | ~200k → ~280k |
| **V2-06c** Circuito de precios y alta de ofertas | propuesta del administrativo como `AuthorizationRequest` (`CHANGE_PRICE`), aprobar/rechazar/retirar/vencer (D-180), una propuesta abierta por precio (D-211), avisos (D-117); primera versión al crear carrera o curso según el rol (D-215); alias de los `PUT` de carrera y curso; precio de los borradores = del día de emisión (D-181); propiedades `app.billing.*` y `program_cohort.enrollment_fee_month` eliminadas | sí | V2-06a, V2-06b | ~170k → ~240k |

Paralelismo: V2-06 puede correr junto a V2-03/V2-04 (propuesta §14) si el orquestador serializa los números de migración; toca `billing.configuration`, `billing.pricing`, `billing.planning` y `academicstructure` (alta de precios), no `billing.account`/`note`/`payment`.

## Depende de

- **V2-02 completa**: renombres (`CollectionsPolicy` → `LatePaymentSettings`, tabla `late_payment_settings`, `/late-payment-settings`; `FeeType.RECURRING_FEE` → `MONTHLY_INSTALLMENT`), emisión v2 (`InvoiceIssuingOperation`, `InvoicePlanningContextLoader`, `CourseInvoicePlanningContextLoader`), modo `DIRECT` fijo (D-194).
- **V2-00b** mergeada: Policies de coherencia y congelamiento por momento (`billing/configuration/ConfigurationPolicySetsConfiguration.java:27-58`: `YEAR_BILLING_CONFIGURATION`, `YEAR_BILLING_CONFIGURATION_FREEZE`, `LATE_PAYMENT_SETTINGS`), `EffectiveDateNotRetroactivePolicy` (`billing/configuration/policy/EffectiveDateNotRetroactivePolicy.java`, hoy solo para mora y con D-059), contrato `violations[]` (D-096). **Se reutilizan tal cual** como validación de cada propuesta, al proponer y otra vez al aprobar.
- **V2-00c2** (en PR): pipeline y `AuthorizationRequest` (contrato asumido como en [[Fase V2-03 - Imputación, notas y baja]] "Depende de": estados `PENDING | APPROVED | REJECTED | WITHDRAWN`, re-ejecución de la operación al aprobar). Esta fase **agrega el estado `EXPIRED`** a la máquina de `AuthorizationRequest` (D-180). Si V2-03b llega antes, se reutiliza su `DirectorAuthorizationHandler`; si no, V2-06a lo crea con el mismo nombre y contrato y V2-03b lo reutiliza (el orquestador elige quién lo trae según el orden de merge).
- **Estado actual verificado** (lo que se reemplaza):
  - Plantilla del año con 12 parámetros editados en el lugar: `billing/entity/ProgramYearBillingTemplate.java:34-70`; `PATCH /year-billing-templates/{id}/configuration` solo `DIRECTOR` (`billing/usecase/cohort/UpdateYearBillingConfigurationService.java`).
  - Mora: `billing/entity/CollectionsPolicy.java:27-50` (gracia, `surchargeRate`, umbrales de suspensión, `effectiveFrom`); sin tasa mensual con tope, sin días de vencimiento de la ND, sin congelamiento tras la baja (V2-00 "Queda sin resolver").
  - Precios: `billing/entity/PriceRevision.java` (tabla `price_revision`, V43; moneda en V81; `invoice_line.price_revision_id` en `V91…sql:127,148`), `billing/service/PriceRevisionService.java:35,47` fija `effectiveFrom = hoy` siempre; se cargan desde `academicstructure/service/ProgramService.java:66,69,118,120` y `CourseService.java:66,78` sin aprobación.
  - Fuera de la base: `app.billing.course-recurring-fee-due-days=10` (`application.properties:138`, leído en `billing/service/CourseChargeContextLoader.java:33`), `app.billing.irregular-term-types` (`billing/service/ChargePlanningContextLoader.java:48`), umbral `PREVIOUS_YEAR_THRESHOLD_MONTHS = 6` (`billing/planning/YearCycle.java:9`).
  - Dato muerto: `program_cohort.enrollment_fee_month` (`billing/entity/ProgramCohort.java:44,62-69`).
  - Descuento de ingreso de cohorte sin aprobación: `UpdateCohortEntryFeeDiscountService`.
- **Registro en el repo desactualizado:** en `docs/billing/decision-registry.md` de `fcbbfe0`, D-111 a D-120, D-122 y D-123 siguen `pendiente` con decisión "—" (solo D-176, D-180–D-182 están cargadas). La nota de Obsidian ya tiene las respuestas del 7/10. **El PR de V2-06a copia esas filas al repo** (regla 1 del registro) y marca D-112 `resuelta por D-036`, D-113 `resuelta por D-095, D-110`, D-126 `resuelta por D-119`.

**Lo que completa:** D-095 (pendiente desde 18.14), la parte "versionado" de D-061/D-148/D-149 que V2-00b dejó para acá, D-053 (`parcial (V2-06)`), D-156 (fecha límite del anual), D-110 (`parcial (V2-06)`).

**Queda sin resolver** (y quién lo retoma): pantalla única de configuración, bandeja del director, historial con diferencias: **V2-16** (mockup + `ux-advisor` primero). Cálculo del recargo con el porcentaje vigente al vencer (D-182), baja por mora de cursos al terminar el curso (D-123) y **revisión de la versión 1 de mora por el director en una propuesta antes de habilitar V2-09** (D-210, paso de la Verificación de V2-09): **V2-09** (esta fase guarda la versión y expone `findLatePaymentSettingsEffectiveOn(date)`). Modo `REVIEW` operativo y aprobación en lote: **V2-11b** (esta fase versiona `issuanceMode`, pero D-194 lo mantiene `DIRECT` hasta V2-11b). Reintentos con backoff: **V2-11b** (lee `ISSUANCE.maxRetryAttempts/retryBackoffHours`). Plazo y fecha límite del anual: **V2-08** (lee `ANNUAL_UPFRONT`). Historial de cobranza en el legajo (D-122): **V2-09** (datos) + **V2-15/V2-16** (pantalla). Política de mora por carrera: mejora futura fuera de v2 (D-118).

## Decisiones que implementa

| ID | Qué hace esta fase | Implementación al mergear |
|---|---|---|
| D-095 | Configuración concentrada, versionada con auditoría y vigencia; el administrativo propone, el director aprueba o publica directo | `implementada` |
| D-110 | Permisos de configuración: administrativo propone, director aprueba/publica/cancela; resto 403 | `implementada` |
| D-111 | `effectiveFrom ≥ hoy` en toda versión (generaliza `EffectiveDateNotRetroactivePolicy`) | `implementada` |
| D-112 (→ D-036), D-113 (→ D-095, D-110) | lo emitido no se reajusta; el director publica directo con auditoría | `resuelta` (filas del registro) |
| D-114 | Todo ámbito lo propone el administrativo y lo aprueba el director, cada uno como `AuthorizationRequest` | `implementada` |
| D-115 | El director cancela con motivo una versión aprobada que todavía no rige; ya vigente, no | `implementada` |
| D-116 | Una propuesta abierta por tema; la segunda se rechaza | `implementada` |
| D-117 | Aviso al director por propuesta nueva y al administrativo por la decisión | `implementada` |
| D-118 | Una política de mora global, versionada | `implementada` |
| D-119 (resuelve D-126) | Precios por el mismo circuito con inicio futuro; lo emitido conserva su precio | `implementada` (V2-06b publica el director; V2-06c el circuito del administrativo) |
| D-214 | Precio como agregado `Price` con `PriceVersion` inmutables, estados, resolución por fecha, una propuesta abierta por precio, renglón con `price_version_id`; reemplaza `PriceRevision` | `implementada` (V2-06b modelo y emisión; V2-06c circuito) |
| D-215 | Primera versión al crear la oferta: director → vigente; administrativo → propuesta, sin facturar hasta la aprobación | `implementada` (V2-06c) |
| D-218 | La primera versión del administrativo lleva la fecha de inicio que él elige; si no se aprueba antes, vence y se vuelve a cargar | `implementada` (V2-06c) |
| D-211 | Tema de precio = oferta + concepto (= un `Price`) | `implementada` (V2-06c) |
| D-210 | Versión 1 de mora con la tasa de hoy y tope 12 meses; revisión del director antes de V2-09 | `implementada` (V2-06a; la revisión, en la Verificación de V2-09) |
| D-212 | Descuento de ingreso de cohorte por propuesta y aprobación, ámbito `COHORT_ENTRY` | `implementada` (V2-06a) |
| D-120, D-213 | Vencimiento de cuota de curso y tipos de período irregular (lista global del instituto, D-213) como configuración versionada; umbral de 6 meses constante documentada; se borra `program_cohort.enrollment_fee_month` | `implementada` |
| D-176 | Propuestas vía `AuthorizationRequest` | `implementada` |
| D-180 | Propuesta no decidida al llegar su inicio → `EXPIRED` + aviso; libera el tema | `implementada` |
| D-181 | Borradores conservan el precio del día de emisión aunque entre un aumento antes de aprobarlos | `parcial (V2-11b)` (sin `REVIEW` operativo se testea con un borrador creado por fábrica) |
| D-182 | La versión de mora guarda tasa y tope; la regla "porcentaje vigente al vencer" la aplica V2-09 | `parcial (V2-09)` |
| D-122, D-123 | Filas cargadas en el registro; sin código en esta fase | `pendiente (V2-09)` |
| D-052 | `issuanceMode` versionado (default `REVIEW` en la versión 1, efectivo cuando V2-11b lo habilite; hasta entonces D-194) | `parcial (V2-11b)` |
| D-053 | `continueIssuingWhileOverdue` como valor **explícito** de `ISSUANCE` (sin default silencioso en código) | `implementada` |
| D-059, D-061, D-147, D-148, D-149 | `LATE_PAYMENT`: gracia, tasa mensual, tope (meses o %), umbrales de suspensión, sin umbrales de baja, días de vencimiento de la ND (default 10), congelar recargo tras la baja (default sí); coherencia | `parcial (V2-09)` (el cálculo) |
| D-134 | `ALLOCATION.autoApplyCreditBalance` (default sí) | `implementada` (V2-03 lo lee) |
| D-155, D-156 | `ANNUAL_UPFRONT`: horas de plazo (default 48) y fecha límite por año lectivo | `parcial (V2-08)` |
| D-160 | `ISSUANCE`: intentos y backoff | `parcial (V2-11b)` |
| D-002, D-025, D-057, D-201 | `YEAR_TERMS` versionado con sus coherencias y congelamientos de V2-00b | sin cambio (suma cobertura) |
| D-018 | `COHORT_ENTRY` (descuento de ingreso) por el mismo circuito (D-212) | `implementada` |
| D-035, D-036 | Cada factura guarda la versión de configuración y cada renglón la versión de precio con que se emitió; nada emitido cambia | sin cambio (suma cobertura) |
| D-096 | `violations[]` en propuestas y validación en vivo | sin cambio (suma cobertura) |

---

## Flujos (spec funcional)

### Ámbitos ("temas")

| Ámbito | Clave del tema | Contenido |
|---|---|---|
| `YEAR_TERMS` | carrera + año lectivo | los 12 parámetros de `ProgramYearBillingTemplate.java:34-70` |
| `COHORT_ENTRY` | cohorte | descuento de ingreso (`Percentage`, D-018) |
| `LATE_PAYMENT` | global (D-118) | gracia, `monthlyLateFeeRate` (`Percentage`), `lateFeeCap` (meses **o** %), `suspensionAfterDays`, `suspensionAfterInvoiceCount`, `blockNewEnrollmentsWhenOverdue`, `lateFeeDebitNoteDueDays` (10), `freezeLateFeesOnWithdrawal` (sí) |
| `ISSUANCE` | global | `issuanceMode` (`REVIEW`/`DIRECT`), `continueIssuingWhileOverdue` (sí, explícito), `maxRetryAttempts` (5), `retryBackoffHours` ([1, 3, 6, 12, 24]) |
| `ALLOCATION` | global | `autoApplyCreditBalance` (sí) |
| `ANNUAL_UPFRONT` | carrera + año lectivo | `requestDeadline` (fecha límite, D-156), `paymentDeadlineHours` (48, D-155) |
| `COURSE_TERMS` | curso | `monthlyInstallmentDueDays` (hoy la propiedad, 10) |
| `IRREGULAR_TERMS` | global (D-213) | tipos de período irregular, una lista del instituto (hoy la propiedad `irregular-term-types`) |

Los **precios no son un ámbito** (D-214): son el agregado `Price` (ver "Precio versionado" más abajo), con el mismo ciclo de vida y el mismo circuito.

### Ciclo de vida

```mermaid
stateDiagram-v2
    [*] --> PROPOSED: administrativo propone (AuthorizationRequest PENDING)
    [*] --> SCHEDULED: director publica (inicio futuro)
    [*] --> EFFECTIVE: director publica (inicio hoy)
    PROPOSED --> SCHEDULED: director aprueba (inicio futuro)
    PROPOSED --> EFFECTIVE: director aprueba (inicio hoy)
    PROPOSED --> REJECTED: director rechaza con motivo
    PROPOSED --> WITHDRAWN: el administrativo la retira
    PROPOSED --> EXPIRED: llega el inicio sin decisión (D-180)
    SCHEDULED --> EFFECTIVE: llega el inicio
    SCHEDULED --> CANCELLED: director cancela con motivo antes del inicio (D-115)
    EFFECTIVE --> SUPERSEDED: rige otra versión posterior
```

- **Vigente a la fecha `d`** = la versión `EFFECTIVE`/`SUPERSEDED` con mayor `effectiveFrom ≤ d` (desempate por `approvedAt`); se resuelve por consulta, los estados `EFFECTIVE`/`SUPERSEDED` los actualiza el job diario solo para lectura y auditoría (la resolución por fecha no depende del job).
- El estado del `AuthorizationRequest` y el de la versión se mueven juntos: `PENDING ↔ PROPOSED`, `APPROVED → SCHEDULED/EFFECTIVE`, `REJECTED`, `WITHDRAWN`, `EXPIRED`.
- Al **aprobar** se re-evalúan coherencia y congelamiento contra lo emitido en ese momento (validación del pipeline que corre de nuevo, Arquitectura §4.1). Si falla, la aprobación da 409 con `violations[]` y la propuesta **sigue `PROPOSED`** (el pedido no se cierra: el director puede rechazarla o el administrativo retirarla).
- **Una propuesta abierta por tema** (D-116): `PROPOSED` es único por `(scope, scope_key)`.
- `effectiveFrom ≥ hoy` (D-111). Inicio hoy: rige para lo que se emita desde la aprobación.
- Lo emitido **no se recalcula** (D-036): cada factura guarda `configuration_version_id` y cada renglón su `price_version_id`.

### F1. El administrativo propone, el director aprueba (D-114, D-116, D-117)

- Dado un administrativo que propone pasar 2028 a 2 matrículas con inicio 1/12/2027, entonces queda `AuthorizationRequest` `PENDING` y versión `PROPOSED`, la vigente no cambia, el director recibe un aviso y el planificador sigue con la anterior.
- Cuando el director aprueba, entonces versión `SCHEDULED` con `approvedBy/At`, aviso al administrativo; con `MutableClock` en 1/12/2027 la emisión usa la nueva y la factura guarda su id.
- Dado una propuesta de mora `PENDING`, cuando el administrativo carga otra de mora, entonces 409 `PROPOSAL_ALREADY_OPEN`; una de mora y una de precios conviven.
- Dado un preceptor o un alumno, entonces 403; un administrativo que aprueba, 403.

### F2. El director publica directo y cancela (D-095, D-113, D-115)

- Dado el director que publica un cambio de recargo con inicio el 1/12, entonces `SCHEDULED` sin pedido de autorización, auditado como publicación directa.
- Dado un aumento aprobado con inicio 1/12, cuando el director lo cancela el 15/11 con motivo, entonces `CANCELLED`, sigue rigiendo el precio anterior y el historial muestra el motivo; sin motivo, 400; el 1/12 o después, 409 `VERSION_ALREADY_EFFECTIVE`.

### F3. Vigencia nunca pasada y vencimiento de propuestas (D-111, D-180)

- Propuesta de mora con inicio ayer → 400 `RETROACTIVE_EFFECTIVE_DATE`; hoy o mañana → aceptada.
- Propuesta `PENDING` con inicio 1/12 que llega al 1/12 sin decisión → `EXPIRED` (job diario `ConfigurationProposalExpirationJob`, 00:15 Buenos Aires, ShedLock), aviso al administrativo, y se puede cargar otra sobre el tema.
- Aprobación intentada el mismo 1/12 antes de que corra el job → se rechaza igual (`ProposalNotExpiredPolicy`: `effectiveFrom ≥ hoy` re-evaluado al aprobar).

### F4. Precios versionados (V2-06b y V2-06c; D-214, D-215, D-211, D-119, D-035, D-181)

- Dado un aumento de la cuota de $100.000,00 a $120.000,00 aprobado en agosto con inicio 1/9, entonces la cuota de septiembre lleva $120.000,00 y la de agosto ya emitida conserva $100.000,00 y su `price_version_id`; el historial del precio muestra la versión de $100.000,00 `SUPERSEDED` y la de $120.000,00 `EFFECTIVE`.
- Dado borradores de cuota creados el 1/9 con $100.000,00 y un aumento a $120.000,00 que rige desde el 3/9, cuando se aprueban el 5/9, entonces quedan en $100.000,00 (D-181).
- Dado una propuesta abierta sobre la cuota de Enfermería, cuando el administrativo propone la matrícula de Enfermería, entonces se acepta; otra sobre la cuota → 409 `PROPOSAL_ALREADY_OPEN` (D-211).
- Dado un administrativo que crea el curso "Primeros Auxilios" con cuota de $180.000,00, entonces la versión 1 queda `PROPOSED` y emitir una cuota del curso falla con `NO_EFFECTIVE_PRICE`; con la fecha de inicio que eligió el administrativo; el director aprueba antes de esa fecha → `SCHEDULED` y la cuota se emite desde el inicio; si llega el inicio sin aprobación → `EXPIRED` (D-180) y hay que volver a cargarla (D-218). Creado por el director → `EFFECTIVE` desde hoy (D-215).
- Dado una versión vigente, cuando se intenta cambiar su monto, entonces no hay endpoint ni método para hacerlo y el trigger rechaza un `UPDATE` directo (D-214).
- Editar la carrera o el curso ya no escribe precios: el `PUT` con un precio distinto se convierte en una propuesta (administrativo) o una publicación directa con inicio hoy (director) hasta que V2-16 use `POST /prices/{priceId}/versions`.

### F5. Configuración que hoy vive fuera de la base (D-120)

- Dado un cambio aprobado del vencimiento de cuota de curso a 15 días con inicio futuro, cuando se emite una cuota de curso antes del inicio, entonces vence a 10 días; después, a 15.
- `IRREGULAR_TERMS` reemplaza la propiedad; versión 1 = valor actual de la propiedad en `application*.properties`.
- `PREVIOUS_YEAR_THRESHOLD_MONTHS` queda como constante (sin comentario, D-120 dice "documentada": se documenta en `docs/context/backend.md` sección facturación, no en el código, por la regla de cero comentarios).

### F6. Mora global versionada con campos v2 (D-118, D-061, D-148, D-149, D-147, D-182)

- Dado dos alumnos de carreras distintas con cuotas vencidas, entonces ambos se evalúan con la misma versión vigente.
- Propuesta con tope 0 meses y 0 % → 400 `INVALID_LATE_PAYMENT_SETTINGS` (`LateFeeSettingsCoherencePolicy`); con umbral de baja → el campo no existe (D-147).
- La versión vigente al vencer una cuota se puede consultar por fecha (`findLatePaymentSettingsEffectiveOn(dueDate)`), insumo de D-182 en V2-09.

### Precio versionado (`billing.pricing`, V2-06b y V2-06c; D-214, D-215, D-211, D-119)

Gabriel (2026-10-07, B-219): "el precio es un objeto diferente, y necesita un tratamiento especial porque tiene que estar versionado y tiene que permitir cambiarse". Por eso el precio **no** es un ámbito más de `ConfigurationVersion` (el diseño anterior lo guardaba como `PRICE` en `jsonb` y mantenía `PriceRevision` como copia): es un **agregado propio** en el subpaquete `billing.pricing`, que comparte con la configuración solo el circuito (`AuthorizationRequest`, `DirectorAuthorizationHandler`, vencimiento de propuestas, avisos) y las Policies de vigencia.

**Por qué agregado propio y no un ámbito genérico.** (1) El precio tiene identidad de negocio (oferta + concepto, D-211) y la factura lo referencia con una FK real por renglón: un `jsonb` genérico pierde el tipo del monto y obliga a mantener una segunda tabla para la FK. (2) Tiene invariantes propias que el flujo genérico no expresa: moneda igual a la de la oferta (D-097), primera versión al crear la oferta con reglas distintas por rol (D-215) y "sin versión vigente no se factura". (3) Es lo que más cambia (aumentos varias veces por año); aislarlo deja el resto de la configuración estable.

#### Modelo

> **Cambio del 9-oct (D-240):** `PriceVersion` suma un descuento de marketing opcional (precio base − descuento = precio final). Detalle e impacto en "Definition of Ready V2-06b/c (9-oct-2026)" → "Respuestas de Gabriel (9-oct)".

| `Price` (tabla `price`, raíz del agregado) | Regla |
|---|---|
| `programId` **xor** `courseId` | la oferta; `CHECK num_nonnulls(program_id, course_id) = 1` |
| `feeType` (`FeeType`) | el concepto; único por oferta (`unique (program_id, fee_type)` y `unique (course_id, fee_type)`) |
| `currency` | la de la oferta (D-097); fija |
| `description` | texto del concepto (se mueve desde `price_revision.description`) |
| `versions` (`List<PriceVersion>`) | el agregado decide sobre todas sus versiones (lock optimista `version` en `price`) |

| `PriceVersion` (tabla `price_version`, ex `price_revision`) | Regla |
|---|---|
| `amount` (`NonNegativeMoney`) | inmutable; moneda = `Price.currency` |
| `effectiveFrom` | inmutable, nunca nula; `≥` hoy al proponer o publicar (D-111), también en la primera versión que propone el administrativo, que la elige él (D-218) |
| `status` (`PriceVersionStatus`) | por la máquina; historial en `price_version_status_change` (append-only) |
| `changeReason` | obligatorio (el "motivo") |
| `proposedBy/At` | quién la propuso (el director, si publicó directo) |
| `decidedBy/At`, `decisionReason` | quién la aprobó o rechazó ("aprobado por") |
| `directPublication`, `initialVersion` | auditoría: publicación directa del director; primera versión de la oferta (D-215) |
| `authorizationRequestId` | nulo si publicación directa |
| `cancelledBy/At`, `cancellationReason` | D-115 |
| `previousVersionId` | la vigente al proponer (diferencias en V2-16) |

Inmutabilidad: monto, moneda, vigencia y precio no cambian nunca (trigger `forbid_price_version_value_change` que solo deja pasar columnas de estado y auditoría); "cambiar el precio" es **siempre** una versión nueva.

Métodos del agregado (nombres de acción + objeto): `Price.proposePriceVersion(...)`, `Price.publishPriceVersion(...)` (director), `Price.approveProposedVersion(...)`, `Price.rejectProposedVersion(...)`, `Price.withdrawProposedVersion(...)`, `Price.expireProposedVersion(...)`, `Price.cancelScheduledVersion(...)`, `Price.findVersionEffectiveOn(LocalDate)`.

#### Estados de la versión (`PriceVersionStatusStateMachine` sobre `StateTransitionTable` de V2-01, la tabla compartida, sin cambios)

```mermaid
stateDiagram-v2
    [*] --> PROPOSED: el administrativo propone (AuthorizationRequest PENDING)
    [*] --> SCHEDULED: el director publica con inicio futuro
    [*] --> EFFECTIVE: el director publica con inicio hoy / crea la oferta (D-215)
    PROPOSED --> SCHEDULED: el director aprueba (inicio futuro)
    PROPOSED --> EFFECTIVE: el director aprueba (inicio hoy)
    PROPOSED --> REJECTED: el director rechaza con motivo
    PROPOSED --> WITHDRAWN: el administrativo la retira
    PROPOSED --> EXPIRED: llega el inicio sin decisión (D-180)
    SCHEDULED --> EFFECTIVE: llega el inicio
    SCHEDULED --> CANCELLED: el director cancela con motivo antes del inicio (D-115)
    EFFECTIVE --> SUPERSEDED: rige una versión posterior
```

Castellano en pantalla: Propuesta · Aprobada/programada · Vigente · Reemplazada · Rechazada · Retirada · Vencida · Cancelada antes de regir. Cualquier otra transición → 409 `ILLEGAL_PRICE_VERSION_STATUS_TRANSITION`.

#### Resolución por fecha

- **Precio vigente en `d`** = la versión `SCHEDULED`/`EFFECTIVE`/`SUPERSEDED` con mayor `effectiveFrom ≤ d` (desempate `decidedAt desc, id desc`, necesario por las versiones migradas del mismo día). Se resuelve por consulta: no depende de que el job diario haya pasado `SCHEDULED → EFFECTIVE`.
- Sin versión vigente → `NoEffectivePriceException` (409 `NO_EFFECTIVE_PRICE`): la emisión no factura ese concepto y lo registra como fallo del ítem con ese código (D-215). Reemplaza `PriceRevisionNotFoundException` (`billing/issuing/ChargeIssuer.java:95`, `billing/service/PriceRevisionService.java:55-79`).
- La emisión pide el precio a la `pricing_date` de la corrida (P14, D-161) y **cada renglón guarda `price_version_id`** (D-035): lo emitido nunca se recalcula (D-036).

#### Circuito

- **Una propuesta abierta por precio** (D-116, D-211): único parcial `price_version (price_id) where status = 'PROPOSED'` + `SingleOpenPriceProposalPolicy`. La cuota y la matrícula de la misma carrera son precios distintos y conviven.
- Operación `CHANGE_PRICE` por el `BillingOperationPipeline`; el `DirectorAuthorizationHandler` convierte el pedido del administrativo en `AuthorizationRequest` y deja pasar al director (publicación directa). Al aprobar se re-validan moneda, vigencia y propuesta única.
- El job de vencimiento de propuestas de V2-06a (`ConfigurationProposalExpirationJob`) recorre también las versiones `PROPOSED` de precios (puerto `ExpirableProposalSource`, una implementación por subpaquete).

#### Primera versión al crear la oferta (D-215)

- `POST /programs` y `POST /courses` siguen recibiendo los precios iniciales; `academicstructure` llama a la API pública `OfferingPriceCatalog.registerInitialOfferingPrices(offering, prices, actor)` (reemplaza las llamadas a `PriceRevisionService` de `academicstructure/service/ProgramService.java:66,69,118,120` y `CourseService.java:66,78`).
- **Director**: crea `Price` + versión 1 `EFFECTIVE` desde hoy, `directPublication = true`, `initialVersion = true`.
- **Administrativo**: crea `Price` + versión 1 `PROPOSED` con `AuthorizationRequest` y **la fecha de inicio que él elige** (`≥` hoy); si el director no la aprueba antes de esa fecha, vence (D-180) y hay que volver a cargarla con `POST /prices/{priceId}/versions` (D-218); **ese concepto de la oferta no se puede facturar** hasta que el director la apruebe (`NO_EFFECTIVE_PRICE`). La oferta se crea igual (se pueden cargar materias, cohortes e inscripciones); lo que se bloquea es la emisión.
- Editar la carrera o el curso ya no escribe precios: cambiar un precio es `POST /prices/{priceId}/versions`.

---

## Patrón de diseño usado

- **Versión inmutable append-only con vigencia** — generaliza lo que ya hacen `PriceRevision` y `CollectionsPolicy` (`effective_from`): cada cambio es una fila nueva; la vigente se resuelve por fecha; la factura apunta a la versión exacta. Elegido sobre "editar en el lugar + auditoría" porque hace imposible lo retroactivo por construcción (D-036, D-111).
- **Strategy por ámbito** — `ConfigurationScopeHandler<V extends ConfigurationValues>` (uno por ámbito: `YearTermsScopeHandler`, `LatePaymentScopeHandler`, …; los precios no, D-214) con `scope()`, `validationPolicies()` (el `PolicySet` del momento, reusado de V2-00b), `describeTopicKey(...)` y `resolveEffectiveValues(key, date)`. El flujo de propuesta/aprobación es común. Agregar un ámbito = un handler + un record de valores, sin tocar el flujo. Alternativa descartada: una tabla por ámbito con su flujo propio (18.14 original), que duplicaba la aprobación cinco veces.
- **Valores tipados como Value Objects** (`YearBillingTerms`, `LatePaymentSettingsValues` (existe, `billing/configuration/policy/LatePaymentSettingsValues.java`), `IssuanceSettings`, `AllocationSettings`, `AnnualUpfrontSettings`, `CourseTerms`, `IrregularTermTypes`) persistidos como `jsonb` tipado (sealed interface `ConfigurationValues`, Jackson con tipo). La forma la valida el constructor del VO (lugar (a)); la coherencia, las Policies (lugar (b)).
- **Aggregate (DDD) para el precio** — `Price` es la raíz y la única puerta para crear o mover `PriceVersion` (D-214): concentra las invariantes de una propuesta abierta, vigencia no pasada, moneda de la oferta y resolución por fecha. Alternativa descartada: precio como ámbito `PRICE` de `ConfigurationVersion` con `PriceRevision` como copia (diseño anterior): dos fuentes de verdad para el mismo monto.
- **State con tabla declarativa** — `ConfigurationVersionStatusStateMachine` y `PriceVersionStatusStateMachine` sobre `StateTransitionTable` de V2-01 (reutilizada tal cual) e historial; `AuthorizationRequest` gana la transición `PENDING → EXPIRED`.
- **Pipeline + Chain of Responsibility** — cada cambio es la operación `CHANGE_BILLING_CONFIGURATION` por el `BillingOperationPipeline` (V2-00c2); la autorización es el `DirectorAuthorizationHandler` (reutilizado de V2-03b o creado acá con el mismo contrato). Reemplaza la columna "— (V2-06)" de Arquitectura §4.3 para `UPDATE_YEAR_BILLING_CONFIGURATION` y `CREATE_LATE_PAYMENT_SETTINGS`.
- **Specification / Policy** — reutiliza las de V2-00b; nuevas `EffectiveDateNotRetroactivePolicy` generalizada a todos los ámbitos, `SingleOpenProposalPerTopicPolicy`, `ScheduledVersionCancellablePolicy`, `LateFeeSettingsCoherencePolicy` (amplía la de V2-00b con tasa, tope y días de la ND), `IssuanceSettingsCoherencePolicy`, `AnnualUpfrontSettingsCoherencePolicy`, `PriceVersionCurrencyMatchesOfferingPolicy`.
- **Domain Events + registro de Spring Modulith** — `ConfigurationChangeProposedEvent`, `ConfigurationChangeDecidedEvent`, `ConfigurationProposalExpiredEvent`, `ConfigurationVersionCancelledEvent`, `YearBillingConfiguredEvent` (existe; se publica al aprobar `YEAR_TERMS` con inicio hoy para emitir lo pendiente, D-026). Avisos por listener idempotente (D-117, D-184).
- **Puerto de lectura** — `BillingConfigurationReader` (API pública del subdominio): `findYearTermsEffectiveOn(programId, termId, date)`, `findLatePaymentSettingsEffectiveOn(date)`, `findIssuanceSettingsEffectiveOn(date)`, … Los precios se leen por su propia API pública `PriceReader.findPriceVersionEffectiveOn(offering, feeType, date)` (`billing.pricing`). Los planificadores, la emisión, la mora y las corridas leen solo por acá (ArchUnit 3).

## Diseño técnico

### Modelo (`billing.configuration`)

| `ConfigurationVersion` (tabla `configuration_version`) | Regla |
|---|---|
| `scope` (`ConfigurationScope`), `topicKey` (`String`, p. ej. `YEAR_TERMS:P12:T40`, `LATE_PAYMENT`, `COHORT_ENTRY:C7`) | |
| `programId`, `termId`, `courseId`, `cohortId`, `feeType` | columnas de la clave según ámbito (FK reales, `CHECK` por ámbito) |
| `values` (`ConfigurationValues`, jsonb) | validado por el VO |
| `status` | `PROPOSED`, `SCHEDULED`, `EFFECTIVE`, `SUPERSEDED`, `REJECTED`, `WITHDRAWN`, `EXPIRED`, `CANCELLED` |
| `effectiveFrom` | `≥` fecha de creación (D-111) |
| `changeReason` | obligatorio |
| `authorizationRequestId` | nulo si publicación directa |
| `proposedBy/At`, `decidedBy/At`, `decisionReason`, `directPublication`, `cancelledBy/At`, `cancellationReason` | auditoría |
| `previousVersionId` | la vigente al proponer (para mostrar diferencias en V2-16) |

**`PriceRevision` se reemplaza por `PriceVersion` migrando la misma tabla** (V2-06b; D-214). Decisión y motivo: `price_revision` ya es una tabla append-only de montos con vigencia por oferta + concepto, es decir, una `PriceVersion` sin estado ni auditoría. Renombrarla y ampliarla (a) conserva los ids, así que los renglones ya emitidos (`invoice_line.price_revision_id`, V91) y la factura vieja (`legacy_invoice.price_revision_id`, V87) siguen apuntando a la misma fila sin reescribir nada emitido (D-036); (b) deja una sola fuente de verdad del precio. Descartadas: **conservar `PriceRevision` como copia** creada por una versión aprobada (diseño anterior: dos tablas con el mismo monto que hay que mantener sincronizadas) y **tabla nueva + copia de datos** (obliga a reapuntar la FK de renglones emitidos, que son inmutables).

`ProgramYearBillingTemplate` queda como **identidad** del año lectivo (carrera + `Term`): sus 12 columnas de parámetros se borran después de copiarlas a la versión 1 (V2-06a). `YearCycle` se construye con `YearBillingTerms` resuelto a la fecha.

### Operaciones y casos de uso

| Caso de uso | Rol | Operación |
|---|---|---|
| `ProposeBillingConfigurationChangeUseCase` | ADMINISTRATIVO (y DIRECTOR, que publica) | `CHANGE_BILLING_CONFIGURATION` (pre: `DirectorAuthorizationHandler`) |
| `ValidateBillingConfigurationChangeUseCase` | ADMINISTRATIVO, DIRECTOR | solo etapa 1, sin persistir (200 con `violations[]`) |
| aprobar / rechazar / retirar | de `AuthorizationRequest` (V2-00c2) | la aprobación re-ejecuta la operación |
| `CancelScheduledConfigurationVersionUseCase` | DIRECTOR | `CANCEL_CONFIGURATION_VERSION` |
| `GetBillingConfigurationOverviewUseCase`, `ListConfigurationVersionHistoryUseCase` | ADMINISTRATIVO, DIRECTOR | lectura |
| `ExpireUndecidedConfigurationProposalsService` (job) | proceso | `EXPIRE_CONFIGURATION_PROPOSAL` (también las versiones de precio `PROPOSED`, vía `ExpirableProposalSource`) |
| `ProposePriceChangeUseCase` (V2-06b solo director; V2-06c administrativo) | ADMINISTRATIVO (propone), DIRECTOR (publica) | `CHANGE_PRICE` (pre: `DirectorAuthorizationHandler`) |
| `CancelScheduledPriceVersionUseCase` (V2-06b) | DIRECTOR | `CANCEL_PRICE_VERSION` |
| `RegisterInitialOfferingPricesUseCase` (V2-06c; llamado por `OfferingPriceCatalog`) | quien crea la oferta | `CHANGE_PRICE` con `initialVersion` (D-215) |
| `GetOfferingPricesUseCase`, `ListPriceVersionHistoryUseCase` (V2-06b) | ADMINISTRATIVO, DIRECTOR | lectura |

### Endpoints

| Método y ruta | Rol | Qué hace |
|---|---|---|
| `GET /billing-configuration/overview?programId=&courseId=` | ADMINISTRATIVO, DIRECTOR | vigente y próxima por ámbito |
| `GET /billing-configuration/{scope}/topics/{topicKey}/versions` | ADMINISTRATIVO, DIRECTOR | historial |
| `POST /billing-configuration/{scope}/topics/{topicKey}/changes` `{ values, effectiveFrom, changeReason }` | ADMINISTRATIVO (202 + `authorizationRequestId`), DIRECTOR (201, publicación) | propone o publica |
| `POST /billing-configuration/{scope}/topics/{topicKey}/validation` | ADMINISTRATIVO, DIRECTOR | validación en vivo |
| `POST /billing-configuration/versions/{id}/cancellation` `{ reason }` | DIRECTOR | cancela una `SCHEDULED` |
| `GET /prices?programId=&courseId=` | ADMINISTRATIVO, DIRECTOR | por concepto: versión vigente, próxima programada y propuesta abierta (D-214) |
| `GET /prices/{priceId}/versions` | ADMINISTRATIVO, DIRECTOR | historial con estados, quién propuso, quién aprobó y motivo |
| `POST /prices/{priceId}/versions` `{ amount, effectiveFrom, changeReason }` | ADMINISTRATIVO (202 + `authorizationRequestId`, V2-06c), DIRECTOR (201) | propone o publica una versión |
| `POST /prices/{priceId}/versions/validation` | ADMINISTRATIVO, DIRECTOR | validación en vivo |
| `POST /price-versions/{id}/cancellation` `{ reason }` | DIRECTOR | cancela una `SCHEDULED` (D-115) |
| bandeja | `GET /authorization-requests?operationType=CHANGE_BILLING_CONFIGURATION,CHANGE_PRICE&status=PENDING` (V2-00c2) | DIRECTOR |

Se eliminan `PATCH /year-billing-templates/{id}/configuration`, `PATCH /cohorts/{id}/entry-fee-discount`, `POST /late-payment-settings` (renombrado en V2-02a) y la carga directa de precios desde los `PUT` de carrera y curso (el `POST` de alta conserva los precios iniciales y los pasa por D-215). Hasta V2-16, los `PATCH` existentes quedan como **alias** que llaman a `ProposeBillingConfigurationChangeUseCase` (director → publicación directa con inicio hoy; administrativo → propuesta), para no romper el front actual.

### Policies nuevas o ampliadas

| Policy | Momento | Regla | Violación | D |
|---|---|---|---|---|
| `EffectiveDateNotRetroactivePolicy` (generalizada) | `BILLING_CONFIGURATION_CHANGE` | `effectiveFrom ≥ hoy` | `RETROACTIVE_EFFECTIVE_DATE` | D-111, D-059 |
| `SingleOpenProposalPerTopicPolicy` | ídem | sin otra `PROPOSED` del tema (respaldo: único parcial) | `PROPOSAL_ALREADY_OPEN` | D-116 |
| `ScheduledVersionCancellablePolicy` | `CONFIGURATION_VERSION_CANCELLATION` | `SCHEDULED` y `effectiveFrom > hoy`, motivo | `VERSION_ALREADY_EFFECTIVE`, `CANCELLATION_REASON_REQUIRED` | D-115 |
| `ConfigurationChangeReasonRequiredPolicy` | cambio | motivo no vacío | `CHANGE_REASON_REQUIRED` | D-095 |
| `LateFeeSettingsCoherencePolicy` | `LATE_PAYMENT_SETTINGS` | tasa 0..100, tope ≥ 1 mes o > 0 %, gracia ≥ 0 ≤ días para suspender, facturas ≥ 1, días de la ND ≥ 0 | `INVALID_LATE_PAYMENT_SETTINGS` | D-061, D-147, D-149 |
| `IssuanceSettingsCoherencePolicy` | `ISSUANCE_SETTINGS` | intentos ≥ 0, backoff creciente y de largo = intentos, `continueIssuingWhileOverdue` presente | `INVALID_ISSUANCE_SETTINGS` | D-053, D-160 |
| `AnnualUpfrontSettingsCoherencePolicy` | `ANNUAL_UPFRONT_SETTINGS` | horas > 0; fecha límite dentro del año lectivo y ≤ primera cuota | `INVALID_ANNUAL_UPFRONT_SETTINGS` | D-155, D-156 |
| `PriceVersionCurrencyMatchesOfferingPolicy` | `PRICE_CHANGE` | moneda = la de la oferta | `CURRENCY_MISMATCH` | D-097 |
| `SingleOpenPriceProposalPolicy` | `PRICE_CHANGE` | sin otra `PROPOSED` del mismo `Price` (respaldo: único parcial) | `PROPOSAL_ALREADY_OPEN` | D-116, D-211 |
| `EffectiveDateNotRetroactivePolicy` (la misma) | `PRICE_CHANGE` | `effectiveFrom ≥ hoy` (incluida la primera versión, D-218) | `RETROACTIVE_EFFECTIVE_DATE` | D-111 |
| `ScheduledVersionCancellablePolicy` (la misma, sobre `PriceVersion`) | `PRICE_VERSION_CANCELLATION` | `SCHEDULED`, `effectiveFrom > hoy`, motivo | `VERSION_ALREADY_EFFECTIVE`, `CANCELLATION_REASON_REQUIRED` | D-115 |
| `OfferingHasEffectivePricePolicy` | `INVOICE_ISSUING` | hay versión vigente a la `pricing_date` | `NO_EFFECTIVE_PRICE` | D-215, D-214 |
| Coherencia y congelamiento de V2-00b | `YEAR_BILLING_CONFIGURATION(_FREEZE)` | reutilizadas tal cual, al proponer y al aprobar | sus códigos | D-002, D-201, … |

### Repositorios y excepciones

`ConfigurationVersionRepository` (`findEffectiveVersion(scope, topicKey, date)` con `order by effective_from desc, approved_at desc limit 1`, `existsOpenProposal`, `findUndecidedProposalsStartingOnOrBefore(date)`). Excepciones: `ProposalAlreadyOpenException` (409), `VersionAlreadyEffectiveException` (409), `RetroactiveEffectiveDateException` (400, reutiliza código), `ConfigurationVersionNotFoundException` (404), `IllegalConfigurationVersionStatusTransitionException` (409), `InvalidIssuanceSettingsException` (400), `InvalidAnnualUpfrontSettingsException` (400). Precios: `PriceRepository` (`findByOffering(…, feeType)` con sus versiones, lock optimista), `NoEffectivePriceException` (409), `PriceVersionNotFoundException` (404), `IllegalPriceVersionStatusTransitionException` (409); `PriceRevisionNotFoundException` se elimina.

### Observabilidad

`info` por transición (`ambito, tema, version, estado, actor, vigencia, authorizationRequestId`); la emisión loguea la `configurationVersionId` y los `priceVersionId` usados por factura; `warn` por cada `NO_EFFECTIVE_PRICE`; `warn` por propuesta vencida sin decisión; gauge `billing.configuration.pending_proposals`; el historial (`GET …/versions`) es la auditoría consultable.

## Migración

Números al abrir cada PR (siguiente libre).

V2-06a:

```sql
create table configuration_version (
    id bigint generated by default as identity primary key,
    scope varchar(30) not null check (scope in ('YEAR_TERMS','COHORT_ENTRY','LATE_PAYMENT','ISSUANCE','ALLOCATION',
        'ANNUAL_UPFRONT','COURSE_TERMS','IRREGULAR_TERMS')),
    topic_key varchar(120) not null,
    program_id bigint references program (id), term_id bigint references term (id),
    course_id bigint references course (id), cohort_id bigint references program_cohort (id),
    config_values jsonb not null,
    status varchar(20) not null check (status in ('PROPOSED','SCHEDULED','EFFECTIVE','SUPERSEDED','REJECTED','WITHDRAWN','EXPIRED','CANCELLED')),
    effective_from date not null,
    change_reason varchar(1000) not null check (length(change_reason) > 0),
    authorization_request_id bigint references authorization_request (id),
    previous_version_id bigint references configuration_version (id),
    proposed_by_id bigint not null references person (id), proposed_at timestamp(6) not null,
    decided_by_id bigint references person (id), decided_at timestamp(6), decision_reason varchar(1000),
    direct_publication boolean not null default false,
    cancelled_by_id bigint references person (id), cancelled_at timestamp(6), cancellation_reason varchar(1000),
    version bigint not null default 0,
    constraint ck_configuration_version_decided check (status in ('PROPOSED','WITHDRAWN','EXPIRED') or (decided_by_id is not null and decided_at is not null)),
    constraint ck_configuration_version_cancel_reason check (status <> 'CANCELLED' or cancellation_reason is not null),
    constraint ck_configuration_version_reject_reason check (status <> 'REJECTED' or decision_reason is not null)
);
create unique index uk_configuration_version_open_topic on configuration_version (scope, topic_key) where status = 'PROPOSED';
create unique index uk_configuration_version_effective_date on configuration_version (scope, topic_key, effective_from)
    where status in ('SCHEDULED','EFFECTIVE','SUPERSEDED');
create table configuration_version_status_change (...append-only, trigger forbid_append_only_row_change...);
alter table invoice add column configuration_version_id bigint references configuration_version (id);
```

Datos actuales → versión 1 (`EFFECTIVE`, `direct_publication = true`, `change_reason = 'Versión inicial migrada'`, `proposed_by_id = decided_by_id = created_by_id` o el primer director si no hay): una por plantilla (`effective_from = term.start_date` o `created_at::date`), una por cohorte con descuento, una `LATE_PAYMENT` por cada fila de `late_payment_settings` con los campos nuevos en su default (tasa = `surcharge_rate`, tope 12 meses — D-210 —, ND 10 días, congelar sí), una `ISSUANCE` (`REVIEW`, seguir emitiendo sí, 5 intentos, [1,3,6,12,24]), una `ALLOCATION` (sí), una `COURSE_TERMS` por curso (10 días), una `IRREGULAR_TERMS` con el valor de la propiedad, una `ANNUAL_UPFRONT` por plantilla (48 h; fecha límite = día anterior a la primera cuota). Luego: `alter table program_year_billing_template drop column recurring_fee_invoices_count, …` (las 12), `drop table late_payment_settings` (sus filas ya son versiones), `alter table program_cohort drop column enrollment_fee_month, drop column entry_fee_discount`. Base de facturación vacía (P20): las facturas existentes quedan con `configuration_version_id` nulo.

V2-06b (precio versionado; D-214):

```sql
create table price (
    id bigint generated by default as identity primary key,
    program_id bigint references program (id), course_id bigint references course (id),
    fee_type varchar(40) not null, currency varchar(3) not null check (currency in ('ARS','USD')),
    description varchar(200) not null, version bigint not null default 0,
    constraint ck_price_single_offering check (num_nonnulls(program_id, course_id) = 1)
);
create unique index uk_price_program_fee on price (program_id, fee_type) where program_id is not null;
create unique index uk_price_course_fee on price (course_id, fee_type) where course_id is not null;
insert into price (program_id, course_id, fee_type, currency, description)
    select distinct on (program_id, course_id, fee_type) program_id, course_id, fee_type, monthly_amount_currency, description
    from price_revision order by program_id, course_id, fee_type, effective_from desc, created_at desc, id desc;

alter table price_revision rename to price_version;
alter table price_version rename column monthly_amount to amount;
alter table price_version rename column monthly_amount_currency to amount_currency;
alter table price_version add column price_id bigint references price (id),
    add column status varchar(20), add column change_reason varchar(1000),
    add column proposed_by_id bigint references person (id), add column proposed_at timestamp(6),
    add column decided_by_id bigint references person (id), add column decided_at timestamp(6), add column decision_reason varchar(1000),
    add column direct_publication boolean not null default false, add column initial_version boolean not null default false,
    add column authorization_request_id bigint references authorization_request (id),
    add column previous_version_id bigint references price_version (id),
    add column cancelled_by_id bigint references person (id), add column cancelled_at timestamp(6), add column cancellation_reason varchar(1000);
-- backfill: price_id por (oferta, fee_type); la más nueva de cada precio EFFECTIVE, el resto SUPERSEDED;
-- proposed_by = decided_by = created_by, proposed_at = decided_at = created_at, direct_publication = true,
-- change_reason = 'Versión migrada de price_revision', initial_version = true en la más vieja
alter table price_version alter column price_id set not null, alter column status set not null, alter column change_reason set not null,
    alter column proposed_by_id set not null, alter column proposed_at set not null,
    drop column program_id, drop column course_id, drop column fee_type, drop column description;
alter table price_version add constraint ck_price_version_status check (status in
    ('PROPOSED','SCHEDULED','EFFECTIVE','SUPERSEDED','REJECTED','WITHDRAWN','EXPIRED','CANCELLED'));
create unique index uk_price_version_open_proposal on price_version (price_id) where status = 'PROPOSED';
create unique index uk_price_version_effective_date on price_version (price_id, effective_from) where status in ('SCHEDULED','EFFECTIVE');
create table price_version_status_change (...append-only, trigger forbid_append_only_row_change...);
-- trigger forbid_price_version_value_change: amount, amount_currency, effective_from y price_id no cambian
alter table invoice_line rename column price_revision_id to price_version_id;
alter table invoice_line rename constraint ck_invoice_line_priced_fees_have_price_revision to ck_invoice_line_priced_fees_have_price_version;
```

El único de vigencia excluye `SUPERSEDED` a propósito: hoy cada edición de precio crea una fila con `effective_from = hoy` (`PriceRevisionService.java:35,47`), así que puede haber dos del mismo día para el mismo precio; las dos se migran, la más nueva gana por el desempate (`decided_at desc, id desc`) y los renglones que apuntan a la vieja siguen válidos. `legacy_invoice.price_revision_id` (V87) sigue apuntando a la misma fila (el renombre de la tabla arrastra la FK).

V2-06c: se borra `app.billing.course-recurring-fee-due-days` y `app.billing.irregular-term-types` de los `application*.properties` (si V2-06a no lo hizo) y no hay cambios de esquema de precios (el circuito usa `authorization_request` y las columnas de V2-06b).

## Tests

Categorías: **Máquinas de estado** (versión exhaustiva y `AuthorizationRequest` con `EXPIRED`), **Tiempo** (vigencias, vencimiento de propuestas, precios programados), **Duplicados** (propuesta abierta concurrente), **Casos borde** (inicio hoy, cambio de precio el día de la emisión, `TZ=UTC`), **Value Objects** (valores de cada ámbito, jqwik).

| # | Clase#caso | Tipo | Esperado | Tags |
|---|---|---|---|---|
| T-01 | `ConfigurationVersionStatusTransitionTest` exhaustivo (8 estados + ∅ × eventos) con tabla literal | unitario | — | D-095, D-115, D-180 |
| T-02 | `AuthorizationRequestExpirationTransitionTest`: `PENDING → EXPIRED`; desde otro estado ✗ | unitario | — | D-180 |
| T-03 | `ConfigurationValuesTest` + propiedades jqwik por VO (`LatePaymentSettingsValues` con tope en meses xor %, `IssuanceSettings` backoff creciente, `AnnualUpfrontSettings`) | unitario + propiedad | — | D-061, D-160, D-155 |
| T-04 | `EffectiveVersionResolutionTest`: antes de la primera, el mismo día, desempate por `approvedAt`, cancelada no cuenta, vencida no cuenta | unitario | — | D-095 |
| T-05 | Un test por Policy nueva (tabla de casos) | unitario | — | D-111, D-116, D-115, D-061, D-053, D-156 |
| T-06 | `ConfigurationProposalFlowIT` F1 completo (2 matrículas 2028, `MutableClock` hasta 1/12/2027, factura con `configuration_version_id`) | integración temporal | caso de D-114 | D-114, D-095, D-035 |
| T-07 | `#secondOpenProposalOnSameTopicIsRejected` / `#differentTopicsCoexist` + 2 hilos proponiendo a la vez (único parcial, nunca 500) | integración + concurrencia | caso de D-116 | D-116 |
| T-08 | `#rolesAreEnforced` (preceptor, alumno, administrativo que aprueba → 403) | integración | — | D-110 |
| T-09 | `#approvalRevalidatesFreezeAgainstWhatWasIssued` (proponer 2→1 matrículas, emitir la 1, aprobar → 409 y sigue `PROPOSED`) | integración | — | D-002, D-201 |
| T-10 | `DirectPublicationAndCancellationIT` F2 (cancelar 15/11 ok; el 1/12 → 409; sin motivo → 400) | integración temporal | caso de D-115 | D-115, D-095 |
| T-11 | `RetroactiveEffectiveDateIT` (ayer 400; hoy y mañana ok; en todos los ámbitos) | integración | caso de D-111 | D-111 |
| T-12 | `ConfigurationProposalExpirationJobIT` (1/12 sin decisión → `EXPIRED`, aviso, tema libre; aprobar el 1/12 antes del job → rechazada) + `SchedulerLockCoverageTest` | integración temporal | caso de D-180 | D-180 |
| T-13 | `ConfigurationNotificationIT`: aviso al director por propuesta y al administrativo por decisión, después del commit; entrega duplicada → un aviso | integración | caso de D-117 | D-117, D-184 |
| T-14 | `GlobalLatePaymentSettingsIT`: dos carreras, misma versión; consulta por fecha de vencimiento devuelve la versión vigente ese día | integración | caso de D-118 | D-118, D-182 |
| T-15 | `ScheduledPriceIT` F4 (aumento en agosto para 1/9; agosto emitido conserva precio y `price_version_id`) | integración temporal | caso de D-119 | D-119, D-035, D-036 |
| T-23 | `PriceVersionStatusTransitionTest` exhaustivo (8 estados + ∅ × eventos) con tabla literal | unitario | — | D-214 |
| T-24 | `PriceEffectiveVersionResolutionTest`: antes de la primera → `NO_EFFECTIVE_PRICE`; mismo día; `SCHEDULED` cuyo inicio llegó sin job; cancelada, rechazada y vencida no cuentan; desempate de dos versiones del mismo día | unitario | caso de D-214 | D-214 |
| T-25 | `PriceVersionImmutabilityIT`: `UPDATE` de monto o vigencia → el trigger lo rechaza; el agregado no expone setters | integración | — | D-214, D-036 |
| T-26 | `PriceRevisionMigrationIT` (Flyway `target`): base con precios de carrera y curso, dos ediciones el mismo día y renglones emitidos → un `price` por oferta + concepto, versiones `EFFECTIVE`/`SUPERSEDED`, `invoice_line.price_version_id` con los mismos ids, cero renglones reescritos | integración | — | D-214, D-036 |
| T-27 | `InvoiceLineKeepsPriceVersionIT`: cuota y matrícula emitidas guardan `price_version_id` de la versión vigente a la `pricing_date` | integración | — | D-035, D-214 |
| T-28 | `DirectorPublishesAndCancelsPriceIT` (V2-06b): publica con inicio 1/12 → `SCHEDULED`; cancela el 15/11 con motivo → `CANCELLED` y rige la anterior; el 1/12 → 409 | integración temporal | caso de D-115 | D-115, D-214 |
| T-29 | `PriceProposalFlowIT` (V2-06c): administrativo propone → 202 `PENDING`; aprobar, rechazar con motivo, retirar; aviso al director y al administrativo | integración | caso de D-119 | D-119, D-117, D-214 |
| T-30 | `#onlyOneOpenProposalPerPrice` / `#feeTypesOfTheSameOfferingCoexist` + 2 hilos (único parcial, nunca 500) | integración + concurrencia | caso de D-211 | D-211, D-116 |
| T-31 | `PriceProposalExpirationIT`: propuesta con inicio 1/12 sin decisión → `EXPIRED` por el mismo job, precio libre | integración temporal | — | D-180 |
| T-32 | `InitialOfferingPriceIT`: curso creado por administrativo → versión 1 `PROPOSED`, emisión falla con `NO_EFFECTIVE_PRICE`, aprobado antes del inicio → `SCHEDULED` y se emite desde el inicio; creado por director → `EFFECTIVE` hoy | integración | caso de D-215 | D-215 |
| T-35 | `InitialPriceProposalExpiresIT` (`MutableClock`): curso creado por administrativo con inicio 1/12; el 1/12 sin decisión → versión 1 `EXPIRED`, aviso, sigue `NO_EFFECTIVE_PRICE`; nueva propuesta aceptada; propuesta inicial con inicio ayer → 400 `RETROACTIVE_EFFECTIVE_DATE` | integración temporal | caso de D-218 | D-218, D-180, D-111 |
| T-33 | `LegacyOfferingPriceEditAliasIT`: `PUT` de carrera con cuota nueva como administrativo → propuesta; como director → publicación con inicio hoy | integración | — | D-214, D-095 |
| T-34 | ArchUnit: solo `billing.pricing` escribe `price`/`price_version`; nadie fuera de `billing` lee la tabla (usa `PriceReader`); `git grep PriceRevision -- backend/src/main` = 0 | unitario | — | D-214 |
| T-16 | `DraftKeepsIssuingDayPriceIT` (borrador del 1/9 por fábrica, aumento 3/9, aprobación 5/9 → $100.000,00) | integración | caso de D-181 | D-181, D-054 |
| T-17 | `CourseDueDaysVersionedIT` (10 → 15 días con inicio futuro) | integración temporal | caso de D-120 | D-120 |
| T-18 | `IrregularTermTypesVersionedIT` y `git grep app.billing` en `src/main` = 0 | integración | — | D-120 |
| T-19 | `ConfigurationMigrationIT` (base con plantillas, cohortes y mora → exactamente una versión 1 por tema; los precios los cubre T-26 con los mismos valores; columnas viejas borradas) | integración (Flyway `target`) | — | D-095 |
| T-20 | Regresión: `ChargeSequenceTest` y escenarios de V2-02 sin cambios con la versión 1 | integración | — | D-002, D-057 |
| T-21 | `LegacyPatchAliasesIT`: `PATCH /year-billing-templates/{id}/configuration` como director → publicación directa; como administrativo → 202 propuesta | integración | — | D-095, D-114 |
| T-22 | Karate `billing-configuration.feature` (proponer, aprobar, rechazar, retirar, cancelar, validar) | E2E API | — | D-114, D-115, D-116 |

Escenarios temporales del PR: (1) año lectivo 2027 con cambio de vencimiento de cuota en junio (cuotas de marzo a mayo con 10 días, junio en adelante con el nuevo); (2) aumento programado el mismo día de la emisión (rige si inicio ≤ fecha de emisión); (3) propuesta que vence un 31 y otra el 29/2/2028; (4) job de vencimiento de propuestas a las 00:15 Buenos Aires con `TZ=UTC`. Invariantes después de cada paso: I-05, I-07, I-14, I-15, I-17 y el nuevo **I-20** "toda factura emitida desde V2-06 tiene `configuration_version_id` cuando su tipo lo requiere (cuota y matrícula de carrera) y esa versión era la vigente en su fecha de emisión" y el nuevo **I-21** "todo renglón de cuota o matrícula tiene `price_version_id`, esa versión era la vigente del precio de su oferta y concepto a la `pricing_date`, y su monto de lista coincide". Escenario temporal extra de precios: (5) aumento programado para el 1/9, cancelado el 20/8, otro aprobado el 25/8 para el 1/10 (septiembre con el precio viejo, octubre con el nuevo).

## Verificación

- `./mvnw clean verify` (y `TZ=UTC`); PIT ≥ 90 % en `billing.configuration.domain` y `billing.configuration.policy`.
- `git grep -n "app.billing\|enrollmentFeeMonth\b\|setEffectiveFrom(LocalDate.now\|PriceRevision" -- backend/src/main` → 0.
- PIT ≥ 90 % también en `billing.pricing.domain` y `billing.pricing.policy`.
- `docs/billing/decision-registry.md`: filas D-111…D-123 copiadas de Obsidian y Implementación según la tabla; `BillingDecisionCoverageTest` verde; catálogo regenerado (momentos, operación `CHANGE_BILLING_CONFIGURATION`, máquina de la versión).
- QA endpoint por endpoint (cada ámbito: proponer, publicar, validar, aprobar, rechazar, retirar, cancelar; roles).
- Demo: proponer como administrativo, aprobar como director, avanzar el reloj (perfil demo) y ver la emisión con la versión nueva.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Borrar las columnas de la plantilla rompe lecturas que no pasan por `BillingConfigurationReader` | ArchUnit: solo `billing.configuration` lee `configuration_version`; `git grep` de los getters viejos = 0; T-20 |
| El front actual edita directo | alias de los `PATCH` (T-21) hasta V2-16 |
| Choque de migraciones con V2-03/V2-04 en paralelo | el orquestador serializa números |
| `AuthorizationRequest` llega de V2-00c2 sin `EXPIRED` | V2-06a agrega la transición y su test (T-02) |
| Mora con valores nuevos sin dato de origen (tope) | versión 1 con la tasa de hoy y tope 12 meses y revisión del director antes de V2-09 (D-210) |
| Migrar `price_revision` rompe referencias de renglones emitidos | renombre (no copia): mismos ids; T-26 compara los renglones antes y después |
| Ediciones del mismo día en `price_revision` chocan con el único de vigencia | el único excluye `SUPERSEDED`; desempate por `decided_at, id`; T-24 y T-26 |
| Oferta creada por un administrativo queda sin facturar si nadie aprueba | aviso al director (D-117), `warn` y conteo de `NO_EFFECTIVE_PRICE` en la corrida; la propuesta inicial vence en la fecha elegida si nadie la aprueba (D-218, D-180): el aviso de vencimiento al administrativo dice que hay que volver a cargarla |
| V2-06b y V2-06a en paralelo tocan `DirectorAuthorizationHandler` | V2-06b solo usa publicación directa del director; el circuito del administrativo espera a V2-06c |

## Preguntas para Gabriel

**Todas respondidas por Gabriel el 2026-10-07** (registro D-210 a D-215 y D-218; bitácora B-215 a B-220 y B-223). Se conserva el texto de cada pregunta.

- **P1 — Respondida → D-210:** (c) con (a) como versión 1: tasa de hoy y tope 12 meses; el director la revisa en una propuesta antes de habilitar V2-09. Pregunta original: **Valores iniciales de la mora v2** (no hay decisión con el número): tope del recargo y tasa mensual. (a) Tasa = la `surchargeRate` vigente hoy, tope 12 meses; (b) tasa 5 % (el ejemplo de P4), tope 6 meses; (c) cargarlos en la primera propuesta antes de habilitar V2-09. **Recomiendo (c)** con (a) como valor de la versión 1, porque V2-09 es quien empieza a cobrar recargos y esta fase no cambia lo que se cobra hoy.
- **P2 — Respondida → D-215** (ninguna de las dos opciones tal cual): si crea la oferta el director, la versión 1 queda vigente directo; si la crea el administrativo, queda propuesta y ese concepto no se factura hasta que el director la apruebe. Pregunta original: **Precio inicial al crear una carrera o un curso.** D-119 dice que los precios los propone el administrativo y los aprueba el director con inicio futuro. Al **crear** la oferta todavía no hay precio vigente: (a) el precio del alta es la versión 1, publicada directo por quien crea la oferta (hoy solo director/administrativo) con inicio hoy; (b) el alta exige una propuesta aprobada antes de poder emitir. **Recomiendo (a)**: sin precio no se puede emitir nada y la oferta recién creada no tiene alumnos.
- **P3 — Respondida → D-211:** (a) oferta + concepto, que con D-214 es un `Price`. Pregunta original: **Granularidad del "tema" de precios** (D-116, una propuesta abierta por tema). (a) Un tema por oferta y concepto (cuota de la carrera X, matrícula de la carrera X); (b) un tema por oferta (todos sus precios juntos). **Recomiendo (a)**: permite proponer la cuota y la matrícula por separado sin bloquearse.
- **P4 — Respondida → D-212:** (a) propuesta y aprobación, ámbito propio `COHORT_ENTRY`. Pregunta original: **Descuento de ingreso de la cohorte.** D-114 enumera "precios, mora, emisión, imputación y pago anual". ¿El descuento de ingreso (D-018) también pasa por propuesta y aprobación? (a) Sí, como ámbito `COHORT_ENTRY`; (b) queda editable directo por director y administrativo como hoy. **Recomiendo (a)** (coherente con D-095 "concentrada en un solo lugar"); hasta V2-07 sigue siendo un campo de la cohorte.
- **P5 — Respondida → D-213:** (a) lista global del instituto. Pregunta original: **Tipos de período irregular (D-120): ¿globales o por carrera?** (a) Una lista global del instituto (como la propiedad de hoy); (b) por carrera. **Recomiendo (a)**: hoy es global y no hay pedido de distinguir.
- **P6 — Respondida → D-218** (no la recomendada): (b) la primera versión lleva la fecha de inicio que elige el administrativo; si el director no la aprueba antes, vence (D-180) y se vuelve a cargar. Pregunta original: **Vigencia de la primera versión propuesta por el administrativo (D-215 + D-180).** La propuesta inicial de una oferta nueva no tiene un precio anterior que siga rigiendo; si se le aplica D-180 ("vence al llegar su inicio sin decisión") con inicio hoy, vence esa misma noche y la oferta queda sin precio. (a) La primera versión se propone **sin fecha** y **rige desde la aprobación** (no vence; el director recibe aviso y la propuesta queda en la bandeja hasta decidirse); (b) se propone con fecha como cualquier otra y, si vence, el administrativo la vuelve a cargar. **Recomiendo (a)**: es la única versión que no reemplaza a otra, así que esperar no tiene costo para lo ya emitido.

## Definition of Ready V2-06b/c (9-oct-2026)

Pasada previa a la implementación según "Reglas agregadas 9-oct-2026" del [[Protocolo de agentes]]. Contrastada contra `origin/develop` `5c9ea40d` (V2-06a1 mergeada) y el PR #186 (V2-06a2, abierto, worktree `fase-v2-06a2`). Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo que se indique. Las preguntas de negocio (Q1–Q10) y las contradicciones están en el archivo de orquestación `DOR-V2-06bc.md`. **Respondidas el 9-oct**: ver "Respuestas de Gabriel (9-oct)" abajo; ya no quedan filas bloqueadas.

### Respuestas de Gabriel (9-oct)

Gabriel respondió las 10 preguntas y las 10 contradicciones de `DOR-V2-06bc.md` el 9-oct-2026 (consolidado `DECISIONES-DOR-2026-10-09.md`). Quedaron en el [[Registro de decisiones de facturación]] como D-272 a D-281 (bitácora B-253 a B-257). Además, **D-240 cambia de fondo el modelo del precio** (ver abajo). Ninguna fila queda bloqueada: las marcas "según Qn" se reemplazaron por la decisión que las resuelve.

| Pregunta | Opción elegida | Decisión |
|---|---|---|
| Q1 — ¿El director crea carreras y cursos? | (a) Sí; su precio inicial rige directo | D-272 |
| Q2 — ¿Qué precio muestran catálogo, inscripción y ficha? | (a) El vigente hoy, única fuente; desaparecen las columnas de precio de la oferta. Con nota: **backoffice de precios** para director y administrativo, con el **impacto** del cambio (alumnos e ingresos afectados); el administrativo necesita aprobación | D-273, D-274 |
| Q3 — Oferta sin precio vigente | (a) No aparece en el catálogo ni acepta solicitudes | D-275 |
| Q4 — Alta sin precio o con $0 | (a) Sin precio ≠ gratis; $0 explícito = gratuito y la emisión lo omite | D-276 |
| Q5 — Dos versiones con la misma fecha | (a) La nueva reemplaza (la programada queda cancelada con motivo automático; la corrección del día rige desde ese momento) | D-277 |
| Q6 — Fecha de la propuesta hecha desde el formulario actual | **(b) Hoy**: vence esa noche si el director no la aprueba (no la recomendada) | D-278 |
| Q7 — Plazo de vencimiento de cuota al crear un curso | **(b) Igual que el precio**: propuesta si lo crea el administrativo; mientras tanto rige el valor por defecto (no la recomendada) | D-279 |
| Q8 — Años lectivos con la configuración de hoy | (a) Paquete chico aparte, **V2-06a3**, en paralelo con precios | sin D (alcance) |
| Q9 — Propuesta con inicio anterior a un aumento programado | (a) Conviven; la pantalla muestra la línea de tiempo | D-280 |
| Q10 — Alta de carrera por el administrativo: ¿uno o dos pedidos? | (a) Dos, uno por concepto | D-281 |
| Contradicción 2 (dos fuentes del precio) | De acuerdo, con nota: el precio vive centralizado y versionado por carrera y curso, con fecha de inicio elegible | D-273 |
| Contradicción 3 (vencimiento de propuestas) | "No", con nota: no hay que cancelar todas las solicitudes juntas. Aclaración: el mecanismo existente (`AuthorizationRequest.expiresOn` + `ExpireAuthorizationRequestsJob`) recorre todo con un solo proceso **pero cada pedido vence en su propia fecha**, que es lo que pide. Se aplica la propuesta: reutilizar ese mecanismo, sin job nuevo | D-180 (sin cambios) |
| Contradicción 9 (mockup de Precios) | De acuerdo: el mockup se hace ya, en paralelo con b1, y se aprueba antes de cerrar b2 | D-224, D-274 |
| Contradicción 10 (retirar la propia propuesta) | De acuerdo: D-225 vale igual para precios | D-225 |
| Contradicciones 1, 4–8 | De acuerdo con las propuestas (4: el borrado de configuración vieja ya lo hizo V2-06a2; 5: referencias vigentes; 6: alinear la vigencia de configuración con la de precio; 7: se resuelve con Q3; 8: cuatro paquetes) | D-272, D-275 |

#### Cambio de fondo: el precio lleva un descuento de marketing (D-240)

Gabriel separó dos cosas que antes se mezclaban en "descuentos":

- **PRECIO (este paquete, V2-06b):** precio base (de lista) **menos un descuento de marketing opcional** (en % o monto fijo, igual para todos, pensado para publicidad) **= precio final**. Ejemplo: lista 100.000,00, descuento 50 % → precio final 50.000,00. El descuento de marketing **es parte de la versión del precio** y **queda registrado en la factura** para medir cuánto se resigna.
- **PROMOCIÓN (V2-07, no este paquete):** entidad aparte que se aplica **sobre el precio final** (beca, pago anual, forma de pago, cohorte o marketing con cupo). Una sola por alumno y factura; gana la más favorable (D-295).

**Impacto en el modelo.**
- `PriceVersion` suma el descuento de marketing: tipo (`PERCENTAGE` o `FIXED`, reutilizando el value object de ajuste monetario que use V2-07, o `Percentage`/`NonNegativeMoney` según el tipo) y valor, **opcional**; el precio final se **calcula** (base − descuento) y nunca se guarda suelto. Invariantes: % entre 0 y 100; fijo ≤ base y en la moneda del precio; precio final ≥ 0.
- La inmutabilidad (trigger `forbid_price_version_value_change`) cubre también el descuento de marketing: **cambiar solo el descuento es una versión nueva**, por el mismo circuito (propuesta del administrativo, publicación directa del director, vencimiento, cancelación).
- La resolución por fecha devuelve la versión completa (base, descuento, final); la emisión factura el **precio final** y el renglón guarda `price_version_id` **más** la base y el descuento de marketing aplicados (foto en el renglón, para no depender de reconstruirlo y para reportar lo resignado).
- La migración de `price_revision` crea todas las versiones **sin descuento de marketing** (final = base): no cambia ningún monto emitido.
- `GET /prices` y el historial muestran base, descuento y final; el backoffice (D-274) agrega la **consulta de impacto** de una versión propuesta: alumnos con inscripción activa alcanzados y diferencia de ingreso mensual estimada.
- **Resuelto (D-297, 9-oct):** el recargo por mora se calcula sobre el **precio final** (lista menos descuento de marketing, D-240), no sobre la lista. Precisa D-151.

**Impacto en los tests.** Filas nuevas R-36 a R-43 (abajo, en la tabla). Cambian R-01/R-04 (los montos esperados son el precio final), R-16 (la inmutabilidad incluye el descuento), R-19 (la migración deja el descuento vacío) y R-30 (el desglose muestra base, descuento de marketing y final).

**Impacto en la partición.** b1 suma el descuento en `PriceVersion`, su validación, la columna en el renglón y el cálculo del final en la emisión: queda por encima de su estimado (~180k ×1,5). Propuesta: **mover a b2 el desglose de factura por renglón (R-30)** para que b1 no pase el tope; b2 suma la consulta de impacto del backoffice. c1 y c2 no cambian por D-240. El mockup de Precios suma el backoffice con impacto y el descuento de marketing.

**Filas de la tabla de tests que cambian o se agregan.**

| Fila | Qué pasa | Por |
|---|---|---|
| **R-01, R-04** | Cambian: los montos esperados son el precio final (con descuento de marketing vacío, igual a la base) | D-240 |
| **R-15** | Resuelta: la nueva reemplaza a la programada del mismo día; nunca 500 | D-277 |
| **R-16** | Cambia: el trigger rechaza también cambiar el descuento de marketing | D-240 |
| **R-19** | Cambia: la migración crea las versiones sin descuento de marketing | D-240 |
| **R-25** | Resuelta: el director puede crear la carrera | D-272 |
| **R-26** | Resuelta: $0 = gratis y se omite; sin precio = sin facturar | D-276 |
| **R-27** | Resuelta: la oferta sin precio vigente no aparece ni acepta solicitudes (409 claro) | D-275 |
| **R-28** | Resuelta: la propuesta del formulario actual lleva inicio hoy y vence esa noche | D-272, D-278 |
| **R-30** | Cambia y pasa a b2: el desglose muestra base, descuento de marketing y final | D-240 |
| **R-36 a R-39** | Nuevas: precio final, validaciones del descuento, cambio de solo el descuento, foto en el renglón | D-240 |
| **R-40** | Nueva: consulta de impacto del backoffice | D-274 |
| **R-41** | Nueva: versiones con inicio anterior a una programada conviven | D-280 |
| **R-42** | Nueva: alta de carrera por el administrativo = dos pedidos | D-281 |
| **R-43** | Nueva: plazo de vencimiento del curso como propuesta; catálogo sin columnas propias | D-279, D-273 |

### 1. Tabla de tests (Dado / Cuando / Entonces)

Herramienta según `docs/context/testing.md` (mapa de herramientas): reglas puras → JUnit; contra Postgres (CHECK, triggers, únicos) → Testcontainers; tiempo → `MutableClock` + `BillingInvariantChecker` (I-21); concurrencia → hilos reales; estructura → ArchUnit/Modulith; HTTP de punta a punta → Karate. PIT ≥ 90 % en `billing.pricing.domain` y `billing.pricing.policy`.

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| R-01 | D-214, D-035, D-240 | cuota de Enfermería con v1 $100.000,00 desde 1/3 y v2 $120.000,00 `SCHEDULED` desde 1/9 | se resuelve el precio al 31/8, al 1/9 y al 28/2 | $100.000,00; $120.000,00 aunque el job de activación no haya corrido (sigue `SCHEDULED`); `NO_EFFECTIVE_PRICE`; los montos son el precio final (sin descuento de marketing, igual a la base) | JUnit (`PriceEffectiveVersionResolutionTest`) |
| R-02 | D-214 | dos versiones migradas del mismo `effective_from` (ediciones del mismo día) | se resuelve el precio ese día | gana `decided_at desc, id desc` (la más nueva); la vieja queda `SUPERSEDED` y sigue referenciable | JUnit + Testcontainers |
| R-03 | D-214, D-115, D-180 | versiones `CANCELLED`, `REJECTED`, `WITHDRAWN`, `EXPIRED`, `PROPOSED` con `effectiveFrom ≤ d` | se resuelve el precio en `d` | ninguna cuenta; rige la anterior aprobada | JUnit |
| R-04 | D-119, D-035, D-036, D-240 | aumento aprobado en agosto con inicio 1/9 y la cuota de agosto ya emitida | `MutableClock` avanza al 1/9 y corre la emisión | septiembre lleva $120.000,00 y su renglón el `price_version_id` de v2; agosto conserva monto y `price_version_id` de v1 (I-21 en cada paso) | `MutableClock` + Testcontainers (`ScheduledPriceIT`) |
| R-05 | D-119, D-054, D-161 | aumento programado para el mismo día de la corrida (inicio = `pricing_date`) | corre la emisión | rige el nuevo; un reintento del día siguiente de una corrida del 1/4 con aumento desde el 3/4 usa el del 1/4 | `MutableClock` + Testcontainers |
| R-06 | D-115 | v2 `SCHEDULED` para el 1/12 publicada por el director | el director cancela el 15/11 con motivo; el 30/11 sin motivo; el 1/12 con motivo | `CANCELLED` y rige v1; 400 `CANCELLATION_REASON_REQUIRED`; 409 `VERSION_ALREADY_EFFECTIVE` | `MutableClock` + Testcontainers (`DirectorPublishesAndCancelsPriceIT`) |
| R-07 | D-111 | director o administrativo | publica/propone con inicio ayer, hoy y mañana (también la primera versión del alta) | 400 `RETROACTIVE_EFFECTIVE_DATE`; hoy → `EFFECTIVE` (director) o `PROPOSED`; mañana → `SCHEDULED` o `PROPOSED` | JUnit (Policy) + Testcontainers |
| R-08 | D-223, D-095 | director | `POST /prices/{id}/versions` con inicio hoy | 201, `EFFECTIVE`, `directPublication = true`, sin `AuthorizationRequest`; la anterior pasa a `SUPERSEDED` en la misma transacción | Testcontainers |
| R-09 | D-114, D-119, D-117 | administrativo | propone $120.000,00 desde el 1/10 | 202 + `authorizationRequestId`, versión `PROPOSED`, la vigente no cambia, la emisión sigue con la anterior, aviso al director después del commit | Testcontainers + Awaitility (aviso por su eventId) |
| R-10 | D-114, D-117 | propuesta `PENDING` | el director aprueba / rechaza con motivo / rechaza sin motivo | `SCHEDULED` con `decidedBy/At` y aviso al administrativo; `REJECTED` con motivo y aviso; 400 | Testcontainers (`PriceProposalFlowIT`) |
| R-11 | D-225 | propuesta propia `PENDING` y una ajena | el administrativo retira la propia / la ajena / una ya aprobada | `WITHDRAWN` y precio libre; 403; 409 | Testcontainers |
| R-12 | D-180, D-218 | propuesta con inicio 1/12 sin decidir | `MutableClock` al 1/12 00:15 Buenos Aires con `TZ=UTC`; aprobación el 1/12 antes del job | `EXPIRED` por `ExpireAuthorizationRequestsJob`, aviso al administrativo, precio libre; la aprobación tardía → 409 `PROPOSAL_EXPIRED` | `MutableClock` + Testcontainers (`PriceProposalExpirationIT`) |
| R-13 | D-116, D-211 | propuesta abierta sobre la cuota de Enfermería | se propone la matrícula de Enfermería / otra sobre la cuota | aceptada / 409 `PROPOSAL_ALREADY_OPEN` | Testcontainers |
| R-14 | D-116, D-211 | ninguna propuesta abierta | dos hilos proponen sobre el mismo precio a la vez; dos hilos sobre precios distintos | exactamente una `PROPOSED` y un `AuthorizationRequest` (el otro 409, nunca 500 ni `AuthorizationRequest` huérfano); los dos distintos conviven | hilos reales contra Postgres |
| R-15 | D-115, D-277 | director publica dos veces a la vez con el mismo `effectiveFrom` | — | la segunda reemplaza a la primera, que queda `CANCELLED` con motivo automático; nunca 500 por `uk_price_version_effective_date` ni por lock optimista de `price.version` | hilos reales contra Postgres |
| R-16 | D-214, D-240 | versión `EFFECTIVE` | `UPDATE price_version set amount = …` (y el descuento de marketing, `effective_from`, `price_id`, `amount_currency`) por SQL directo | el trigger `forbid_price_version_value_change` lo rechaza; un `UPDATE` de `status`/auditoría pasa | Testcontainers (`PriceVersionImmutabilityIT`) |
| R-17 | D-214 | — | ArchUnit sobre `PriceVersion` | sin setters públicos; solo `Price` crea o mueve versiones; solo `billing.pricing` escribe `price`/`price_version` | ArchUnit |
| R-18 | D-214 | tabla literal (8 estados + ∅) × eventos | se aplica cada transición | las del diagrama pasan; el resto 409 `ILLEGAL_PRICE_VERSION_STATUS_TRANSITION`; cada una deja fila en `price_version_status_change` (append-only) | JUnit exhaustivo (`PriceVersionStatusTransitionTest`) |
| R-19 | D-036, D-035, D-240 | renglones emitidos con `price_revision_id` (cuota y matrícula, carrera y curso) | corre la migración (`Flyway target`) | mismos ids en `invoice_line.price_version_id`, cero renglones reescritos (comparación fila a fila de `invoice_line` antes/después), un `price` por oferta + concepto, la más nueva `EFFECTIVE` y el resto `SUPERSEDED`, la más vieja `initial_version`; todas sin descuento de marketing (final = base) | Testcontainers (`PriceRevisionMigrationIT`) |
| R-20 | D-097 | precio de carrera en USD | se publica/propone una versión en ARS; la migración encuentra una `price_revision` con moneda distinta de la oferta | 400 `CURRENCY_MISMATCH`; la migración falla con mensaje (no migra en silencio) | JUnit (Policy) + Testcontainers |
| R-21 | D-097 | precios de la misma carrera en ARS y de un curso en USD | se emiten | cada renglón en la moneda de su oferta; `amount_currency = price.currency` | Testcontainers |
| R-22 | D-215, D-218 | administrativo crea el curso "Primeros Auxilios" con $180.000,00 desde el 1/11 | se emite una cuota del curso el 20/10 | versión 1 `PROPOSED`, `initialVersion = true`; el ítem falla con `NO_EFFECTIVE_PRICE` y `warn`; la oferta existe y admite materias/cohortes | Testcontainers (`InitialOfferingPriceIT`) |
| R-23 | D-215 | la propuesta inicial de R-22 | el director la aprueba el 25/10; `MutableClock` al 1/11 | `SCHEDULED`; la cuota de noviembre se emite con su `price_version_id` | `MutableClock` + Testcontainers |
| R-24 | D-218, D-180 | la propuesta inicial de R-22 sin decidir | `MutableClock` al 1/11 | `EXPIRED`, aviso que dice que hay que volver a cargarla, sigue `NO_EFFECTIVE_PRICE`; una nueva `POST /prices/{id}/versions` se acepta | `MutableClock` + Testcontainers (`InitialPriceProposalExpiresIT`) |
| R-25 | D-215, D-272 | director crea la carrera (D-272 lo habilita) | — | cuota y matrícula versión 1 `EFFECTIVE` desde hoy, `directPublication` e `initialVersion` | Testcontainers |
| R-26 | D-215, D-276 | alta sin precio / con $0 explícito | se crea la oferta y corre la emisión | sin precio: sin `Price` vigente → `NO_EFFECTIVE_PRICE` y aviso de precio faltante; $0: concepto gratuito que la emisión omite sin fallo. Nunca un 500 por `invoice_line.amount > 0` | Testcontainers |
| R-27 | D-215, D-275 | oferta con concepto sin precio vigente | un alumno pide inscripción a curso / se aprueba una admisión de carrera (D-227) | la oferta no aparece en el catálogo y la solicitud o aprobación se rechaza con 409 claro de precio pendiente (hoy falla con `PriceRevisionNotFoundException`, `ProgramEnrollmentApplicationUseCaseTest.java:306`, `CourseEnrollmentApplicationServiceTest.java:191` en `src/test`) | Testcontainers |
| R-28 | D-095, D-114, D-272, D-278 | front actual sin V2-16 | `PUT /programs/{id}` con cuota nueva como administrativo; como director | administrativo: propuesta con inicio hoy (202) que vence esa noche si el director no la aprueba; director → `EFFECTIVE` hoy | Testcontainers (`LegacyOfferingPriceEditAliasIT`) |
| R-29 | D-110 | preceptor, docente, alumno; administrativo | `GET /prices`, `POST …/versions`, aprobar, cancelar | 403 para los tres primeros en todo; administrativo → 403 al aprobar/rechazar/cancelar | Testcontainers (matriz por rol) |
| R-30 | D-035, D-214, D-240 | factura emitida con v1 y luego aumento | `GET` del desglose de la factura (`InvoiceQueryService`) | la descripción sale de `price` vía el `price_version_id` del renglón, no de la versión vigente a la fecha de vencimiento; muestra base, descuento de marketing y precio final del renglón (pasa a b2) | Testcontainers |
| R-31 | D-181 | borrador por fábrica del 1/9 con $100.000,00; aumento desde 3/9 | se "aprueba" el 5/9 | conserva $100.000,00 (`parcial (V2-11b)`) | Testcontainers (`DraftKeepsIssuingDayPriceIT`) |
| R-32 | D-214 | — | `git grep PriceRevision -- backend/src/main` y `ModularityTest` | 0; sin dependencia nueva `academicstructure → billing` fuera de la API pública/puerto | ArchUnit + Modulith |
| R-33 | D-115, D-119 | aumento para el 1/9 cancelado el 20/8; otro aprobado el 25/8 para el 1/10 | `MutableClock` hasta octubre con emisión mensual | septiembre con el precio viejo, octubre con el nuevo; I-21 en cada paso | `MutableClock` + `BillingInvariantChecker` |
| R-34 | D-214 | versión `SCHEDULED` para hoy | corre el job de activación (00:05 Buenos Aires, `TZ=UTC`, ShedLock) | `EFFECTIVE` y la anterior `SUPERSEDED`, con historial; dos instancias → una corrida (`SchedulerLockCoverageTest`) | `MutableClock` + Testcontainers |
| R-35 | D-114, D-115, D-116 | — | Karate `prices.feature`: listar, historial, publicar, proponer, validar, aprobar, rechazar, retirar, cancelar | status y `violations[]` esperados | Karate |
| R-36 | D-240 | versión con base 100.000,00 y descuento de marketing 50 % / fijo 30.000,00 / sin descuento | se resuelve el precio y se emite la cuota | final 50.000,00 / 70.000,00 / 100.000,00; la factura cobra el final | JUnit + Testcontainers |
| R-37 | D-240 | descuento de marketing de 120 % / fijo 150.000,00 sobre base 100.000,00 / fijo en otra moneda | se publica o propone | 400 por cada caso; el final nunca queda negativo | JUnit (Policy) + PIT |
| R-38 | D-240, D-214 | versión vigente sin descuento | el director publica la misma base con 20 % de descuento desde el 1/9; el administrativo lo propone | versión nueva `SCHEDULED` / `PROPOSED` por el mismo circuito; la vigente no cambia | Testcontainers |
| R-39 | D-240, D-035, D-036 | cuota emitida con base 100.000,00 y 50 % de marketing | después rige otra versión sin descuento | el renglón emitido conserva base, descuento de marketing y final, y su `price_version_id`; un reporte de lo resignado suma 50.000,00 | Testcontainers + MutableClock |
| R-40 | D-274 | cuota de Enfermería con 40 inscripciones activas a 100.000,00 | se consulta el impacto de una propuesta de 120.000,00 | 40 alumnos alcanzados y +800.000,00 de ingreso mensual estimado; director y administrativo pueden consultarlo; otros roles 403 | Testcontainers + MockMvc |
| R-41 | D-280 | 120.000,00 programado desde el 1/10 | se aprueba 110.000,00 desde el 1/9 y `MutableClock` avanza a octubre | septiembre a 110.000,00 y octubre a 120.000,00; las dos versiones conviven | MutableClock + Testcontainers |
| R-42 | D-281 | administrativo crea una carrera con cuota y matrícula | se crea y el director aprueba la cuota y rechaza la matrícula | dos `AuthorizationRequest`; la cuota rige y la matrícula sigue sin precio | Testcontainers |
| R-43 | D-279, D-273 | administrativo crea un curso con plazo de vencimiento de 15 días | se emite antes y después de la aprobación; se consulta el catálogo | 10 días (por defecto) y después 15; el catálogo lee el precio del sistema de precios y la oferta no tiene columnas de precio | Testcontainers |

### 2. Partición en paquetes (≤ 200k, estimación × 1,5)

La spec estimaba V2-06b ~200k y V2-06c ~170k base (× 1,4). Con la regla × 1,5: **~300k y ~255k**, los dos por encima del máximo; se parten en cuatro. Ya no entran en V2-06c el borrado de `app.billing.*` ni de `program_cohort.enrollment_fee_month`: los hizo V2-06a2 (PR #186; en su rama `git grep app.billing -- backend/src/main` = 0).

| Orden | Paquete | Contenido | Tests | Depende de | Base → × 1,5 (+ revisión) |
|---|---|---|---|---|---|
| 0 (paralelo) | **Mockup de Precios** (D-224) | skill `vidrio-liquido-mockup` → `ux-advisor` → Gabriel: lista por concepto (vigente, próxima programada, propuesta abierta), historial con estados y motivo, publicar/proponer con fecha, cancelar, alta de oferta con precio inicial "pendiente de aprobación"; **backoffice de precios para director y administrativo con el impacto del cambio (alumnos e ingresos afectados) y aprobación para el administrativo (D-274, v2-06bc-q2)**; base, descuento de marketing y precio final (D-240); línea de tiempo de versiones que conviven (D-280) | — | nada | sin código; fuera del presupuesto de backend |
| 1 | **V2-06b1** Modelo, migración y emisión | `Price` + `PriceVersion` + `PriceVersionStateMachine` + historial; migración (número siguiente a V99 de #186); descuento de marketing en `PriceVersion` y precio final (D-240); trigger de inmutabilidad; `PriceReader.findPriceVersionEffectiveOn`; emisión (`EnrollmentBackedInvoiceIssuingContextLoader`), `InvoiceLine.priceVersionId` más base y descuento de marketing; `NoEffectivePriceException` 409; `ProgramService`/`CourseService` pasan por `OfferingPriceCatalog` **con el comportamiento de hoy** (versión directa con inicio hoy) para no cambiar nada visible; fin de `PriceRevision*` | R-01–R-05, R-16–R-21, R-32, R-36–R-39, regresión de V2-02 | **PR #186 mergeado** (toca el mismo `EnrollmentBackedInvoiceIssuingContextLoader` y toma V99) | ~120k → **~180k** (+150k revisión: mueve plata) |
| 2 | **V2-06b2** Publicación del director, cancelación, activación y lectura | operación `CHANGE_PRICE` (solo camino director), `CANCEL_PRICE_VERSION`, job de activación `SCHEDULED → EFFECTIVE → SUPERSEDED`, `GET /prices`, `GET /prices/{id}/versions`, validación en vivo, Policies (moneda, retroactiva, cancelable, misma fecha según D-277), consulta de impacto del backoffice (D-274), desglose por renglón (R-30, movido desde b1) | R-06–R-08, R-15, R-18, R-30, R-33, R-34, R-29 (director), R-40, R-41 | b1; contrato de lectura alineado con el mockup aprobado | ~100k → **~150k** |
| 3 | **V2-06c1** Circuito del administrativo | `DirectorAuthorizationHandler` para `CHANGE_PRICE`, `PriceProposalObserver` (`afterOpened/Rejected/ResumeRejected/Withdrawn/Expired`, mismo contrato que `ConfigurationProposalObserver`), único parcial + Policy, avisos D-117, vencimiento por `ExpireAuthorizationRequestsJob`, catálogo de operaciones regenerado | R-09–R-14, R-29 (administrativo), R-31 | b2 | ~105k → **~160k** |
| 4 | **V2-06c2** Alta de ofertas, alias y deuda de V2-06a2 | D-215/D-218 en `POST /programs` y `POST /courses` (director habilitado, D-272; dos pedidos, D-281), sin precio/$0 (D-276), oferta sin precio fuera del catálogo e inscripción (D-275), precio del catálogo desde el sistema de precios y borrado de las columnas de la oferta (D-273), alias de los `PUT` con propuesta de inicio hoy (D-278), `COURSE_TERMS` al crear un curso por el mismo circuito que el precio (D-279), Karate, filas del registro | R-22–R-28, R-35, R-42, R-43 | c1 | ~110k → **~165k** (+150k revisión: decide qué se factura) |

Total ≈ 655k + 300k de revisión. **El mockup va antes del front** (V2-16, que es donde vive la pantalla de Precios) y conviene aprobarlo **antes de cerrar b2**, porque b2 fija la forma de `GET /prices` y del historial; no bloquea b1. Como D-273 y D-275 cambian lo que ve el alumno en el catálogo, ese ajuste de front entra en c2 y también pasa por `ux-advisor`. El mockup suma el backoffice de precios con impacto (D-274) y el descuento de marketing (D-240).

### 3. Riesgos técnicos

| Riesgo | Evidencia (archivo:línea) | Mitigación |
|---|---|---|
| **D-215 asume que el director crea ofertas, pero hoy solo el administrativo puede** (no hay jerarquía de roles: el filtro arma `ROLE_` + rol tal cual) | `academicstructure/controller/ProgramController.java:40-48`, `CourseController.java:43-51` (`hasRole('ADMINISTRATIVO')`); `config/JwtAuthenticationFilter.java:56`; `billing/configuration/service/BillingActorResolver.java:23-25` | D-272 habilita al director (c2); R-25 y R-29 |
| **Dos fuentes del precio**: `program.price`, `program.enrollment_fee_amount` y `course.price` siguen siendo columnas propias, las escribe el `PUT` y las muestran el catálogo, el wizard de inscripción y `/pricing`. Con propuestas y aumentos programados divergen del precio que se factura (contradice "una sola fuente de verdad", D-214) | `academicstructure/entity/Program.java:89-119`, `Course.java:85-97`; `academicstructure/dto/ProgramResponse.java:31-32`, `CourseResponse.java:43`; `ProgramController.java:85-89`, `CourseController.java:88-92`; front `frontend/src/hooks/useCatalogo.js`, `features/enrollment/components/InscripcionWizard.jsx` | D-273: se borran; agregarlas al alcance de c2 |
| **Precio $0 en el alta choca con el CHECK del renglón**: el alta sin precio registra hoy una revisión de $0 y `invoice_line.amount > 0` hace fallar la emisión con error de base | `academicstructure/service/ProgramService.java:115-121`, `CourseService.java:64-66`; `resources/db/migration/V91__billing_v2_invoice_and_current_account.sql:130` | D-276; R-26 |
| **El circuito real de vencimiento no es el de la spec**: la spec pide `ConfigurationProposalExpirationJob` + puerto `ExpirableProposalSource`; lo mergeado vence por `AuthorizationRequest.expiresOn` y notifica a observers por `BillingOperationType` | spec líneas 140, 226, 278; `billing/authorization/service/AuthorizationRequestExpirer.java:22-31`, `ExpireAuthorizationRequestsJob.java:12-16`; `billing/configuration/service/ConfigurationProposalObserver.java:23-41,62-70`; `billing/configuration/policy/ChangeBillingConfigurationCommand.java:13-16` | c1 implementa `PriceProposalObserver` y `ChangePriceCommand.authorizationExpiresOn() = effectiveFrom`; no crear un job nuevo |
| **Orden de escritura vs únicos**: publicar `EFFECTIVE` con inicio hoy guarda la nueva antes de pasar la anterior a `SUPERSEDED`; con el único `(price_id, effective_from) where status in ('SCHEDULED','EFFECTIVE')` una corrección el mismo día o dos publicaciones con la misma fecha dan `DataIntegrityViolation` → 500 | patrón actual en `billing/configuration/service/ChangeBillingConfigurationOperation.java:62-66`; único de la spec línea 402 | D-277; supersede antes del `saveAndFlush` y traducir únicos/lock optimista a 409 (patrón de `ConfigurationProposalObserver.java:33-40`); R-14, R-15 |
| **Migración: moneda por fila**: `price_revision.monthly_amount_currency` es por fila y el backfill de la spec toma la de la más nueva; si alguna fila histórica difiere de `program.currency`/`course.currency` se pierde en silencio | spec líneas 378-380; `billing/entity/PriceRevision.java:41-46`; la emisión lee la moneda de la oferta aparte: `EnrollmentBackedInvoiceIssuingContextLoader.java:44-46` | la migración valida y aborta con mensaje; R-19, R-20 |
| **Descripción del desglose por fecha, no por renglón**: el detalle de factura busca la revisión vigente a la fecha de vencimiento en vez de la del renglón; tras un aumento mostraría la descripción equivocada | `billing/service/InvoiceQueryService.java:141-153` | b1 lee `price` vía `invoice_line.price_version_id`; R-30 |
| **Referencias citadas que ya no existen**: `billing/issuing/ChargeIssuer.java:95` (hoy `billing/invoice/service/legacy/EnrollmentBackedInvoiceIssuingContextLoader.java:47-51,81-85`) y `legacy_invoice.price_revision_id` (V87), tabla borrada | spec líneas 219, 265, 409; `V96__billing_v2_cutover.sql:6` (`drop table legacy_invoice cascade`) | el agente trabaja con las rutas de esta tabla; T-26/R-19 no cubre `legacy_invoice` |
| **Choque con PR #186**: mismo archivo de emisión y número de migración | #186 cambia `EnrollmentBackedInvoiceIssuingContextLoader.java` (lectura de `enrollmentFeeCount` por `BillingConfigurationReader`) y agrega `V99__configuration_cutover.sql` | b1 arranca con #186 mergeado; migración V100 o la siguiente libre en `origin/develop` y `origin/master` |
| **Ciclo de módulos**: `academicstructure` ya depende de `billing` (6 en la línea base) y `billing` de las entidades `Program`/`Course`; `OfferingPriceCatalog` en `billing` mantiene el ciclo | `src/test/resources/modulith-baseline/academicstructure.txt:1`; `academicstructure/service/ProgramService.java:22,28`, `CourseService.java:24,31` | puerto en `shared` como hizo V2-06a2 con `shared/billingterms/YearEnrollmentFeeTermsLookup.java`; la línea base no puede subir (R-32) |
| **Oferta sin precio rompe flujos síncronos del alumno**: hoy la falta de precio corta la solicitud de curso y la aprobación de admisión con una excepción 404; con D-215 pasa a ser un estado normal (oferta del administrativo pendiente) y el código cambia a 409 | `src/test/.../ProgramEnrollmentApplicationUseCaseTest.java:305-306`, `src/test/.../CourseEnrollmentApplicationServiceTest.java:189-191`; `billing/exception/PriceRevisionNotFoundException.java:5` | D-275; R-27 |
| **Deuda de V2-06a2 en juego**: cursos nuevos sin versión `COURSE_TERMS` usan `CourseTerms.initial()`; `YearCycleFactory.cyclesOf` y `SuspendedEnrollmentClosureService` resuelven con la versión de hoy y no con la del hecho | rama #186: `billing/configuration/service/BillingConfigurationReader.java:76-77`, `YearCycleFactory.java:23-35`, `billing/service/SuspendedEnrollmentClosureService.java:81-84` | `COURSE_TERMS` en c2 (D-279); `cyclesOf` con fecha del hecho no es de precios: paquete aparte V2-06a3 (respuesta Q8) |

## Partición de V2-06b2 (16-oct-2026)

- **V2-06b2a** (#243): `CHANGE_PRICE` solo del director (D-277), `CANCEL_PRICE_VERSION`, job de activación (una transacción por precio, lock `PESSIMISTIC_WRITE` sobre `Price`), validación en vivo, policies tipadas con `PriceVersionStatus`, política de motivo.
- **V2-06b2b**: `GET /prices`, `GET /prices/{id}/versions` (contrato alineado con el mockup), consulta de impacto (D-274) y R-30 (desglose de factura; toca `InvoiceQueryService`).
- Diferido a V2-06c1: camino del administrativo (`approveProposedVersion`) y R-14 con hilos reales para propuestas. Diferido a V2-06c2: reemplazo de versiones vigentes por el administrativo (D-278/R-28), alta de ofertas y borrado de las columnas de precio de la oferta.

