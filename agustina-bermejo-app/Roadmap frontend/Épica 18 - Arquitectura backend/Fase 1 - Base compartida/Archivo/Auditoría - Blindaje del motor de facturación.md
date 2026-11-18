---
proyecto: agustina-bermejo-app
tipo: auditoría
estado: borrador
---

> [!warning] Archivada (7-oct-2026): auditoría del blindaje 18.13–18.15, obsoleta: el Motor v2 reemplazó ese enfoque. Vigente: [[Propuesta - Motor de facturación v2]], [[Arquitectura y patrones - Motor de facturación v2]]

# Auditoría — Blindaje del motor de facturación

Pedido de Gabriel (4 de octubre de 2026): "nuestro módulo de facturación es CORE, tiene que ser súper sólido; tenemos una serie de configuraciones que son clave para crear facturas correctamente; quiero saber qué patrón de arquitectura está blindando cada cosa, no quiero simples if o validaciones sueltas en el código."

**Código auditado:** rama `origin/refactor/fase-18.11-charge-planner` (PR #152, último commit `67c347d`), leída sin checkout. Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo las migraciones (`backend/src/main/resources/db/migration/`). Auditoría de solo lectura: no se corrieron tests ni la app; todo lo que sigue sale de leer el código. Lo que no pude confirmar está marcado como "a verificar".

Relacionado: [[Fase 18.11 - Matrícula como requisito de inscripción]] (decisiones de Gabriel que se usan como especificación).

## Leyenda

| Marca | Significa |
|---|---|
| **VERDE** | Blindado por patrón: Value Object con invariante en el constructor, invariante de la entidad o agregado, o constraint/índice único en la base. No se puede violar desde un servicio nuevo sin tocar el dominio o la base. |
| **AMARILLO** | Blindado a medias: objeto de dominio puro pero monolítico (cadena de `if` dentro de `MonthlyChargePlanner`), o validación solo en DTO + CHECK de la base sin invariante en la entidad (un servicio puede usar el setter y la base es la única red), o callback JPA. |
| **ROJO** | Depende de un `if` suelto en un servicio de aplicación, de un default implícito, de que se use "el camino correcto", o no se valida en absoluto. |

## Resumen ejecutivo

- **38 reglas relevadas: 9 VERDE, 14 AMARILLO, 15 ROJO.** Además, 7 de las AMARILLAS tienen una copia ROJA en otro lugar (la regla está bien en el planificador y vuelta a escribir con `if` en otro servicio).
- El planificador (`billing/planning/`) es una buena base: puro, sin Spring ni repositorios, con motivo auditable por decisión (`PlanDecision`). Pero es **un solo objeto con una cadena de `if`** (`MonthlyChargePlanner.java:24-160`), no un conjunto de políticas componibles, y **no es el único punto de emisión**: hay 6 caminos que crean facturas sin pasar por él.
- **`Invoice` es un agregado con setters públicos** (`entity/Invoice.java:23-24`, `@Getter @Setter` a nivel de clase): el estado, el monto, el vencimiento y el período se pueden cambiar desde cualquier servicio. Las transiciones están en métodos del agregado, pero las guardas importantes (no pagar una factura cancelada, no pagar de más) viven en `RegisterPaymentService`.
- **La configuración del año lectivo se edita en el lugar** (`UpdateYearBillingConfigurationService.java:31-37`): sin versión, sin fecha de vigencia, sin auditoría de quién cambió qué, y sin chequear contra lo ya emitido.

---

## 1. Inventario de configuraciones

### 1.1 Por año lectivo de la carrera — `ProgramYearBillingTemplate` (tabla `program_year_billing_template`)

| Configuración | Dónde vive | Quién la valida al guardar | Quién la consume al emitir |
|---|---|---|---|
| Carrera + año lectivo (`program_id`, `term_id`) | `entity/ProgramYearBillingTemplate.java:26-32`; unique `(program_id, term_id)` línea 19 | Base (unique). **VERDE** | `ChargePlanningContextLoader.java:85` arma un `YearCycle` por plantilla |
| Cantidad de cuotas (`recurring_fee_invoices_count`) | línea 34-35 | DTO `@NotNull @Positive` (`dto/CreateProgramYearBillingTemplateRequest.java:7`); callback `@PrePersist/@PreUpdate` contra el span del `Term` (líneas 95-113). **Sin CHECK > 0 en la base. No se revalida si se edita el `Term`.** AMARILLO | `MonthlyChargePlanner.java:144-148` (tope); duplicado en `RecurringFeeWindowService.java:48` |
| Rango de cuotas | No es columna: se deriva de `Term.startDate..endDate` (`planning/YearCycle.java:75-77`) | Nadie: si el `Term` cambia, el rango cambia sin aviso. ROJO | `YearCycles.forInstallment` (`YearCycles.java:42-45`) |
| Cantidad de matrículas (1 o 2) | línea 37-38, default `1` | Entidad `configureEnrollmentFees` (líneas 74-93) + CHECK `ck_template_enrollment_fee_count` (V86:17) + DTO `@Min(1) @Max(2)`. VERDE | `YearCycle.slotCount()` (`YearCycle.java:79-81`) |
| Mes 1.ª matrícula | línea 40-41, default `2` | Entidad (líneas 78-80) + CHECK V86:18. VERDE en rango; **coherencia con el año lectivo solo en `YearBillingConfigurationApplier.java:46-63` (servicio) y solo si el `Term` tiene fechas.** ROJO | `YearCycle.slotPeriod(1)` con umbral "año anterior" de 6 meses (`YearCycle.java:9, 41-45`) |
| Mes 2.ª matrícula | línea 43-44 | Entidad (líneas 87-89) + CHECK V86:20-22 (`second > first`). VERDE en forma; dentro del año lectivo: solo el applier (líneas 57-62). ROJO | `YearCycle.slotPeriod(2)`, `slotFrom/slotTo` |
| Anticipación en meses (`enrollment_fee_lead_months`) | línea 46-47, default `1` | DTO `@Min(0) @Max(6)` + CHECK V86:23. **El setter de la entidad no valida.** AMARILLO | `MonthlyChargePlanner.emissionMonth` (línea 110) |
| Días de vencimiento tardío (`late_enrollment_fee_due_days`) | línea 49-50, default `10` | DTO `@Min(1) @Max(60)` + CHECK V86:24. AMARILLO | `MonthlyChargePlanner.chargeForSlot` (línea 100); duplicado en `ProgramEnrollmentBillingScheduler.java:61` |
| Paga en pausa (`pays_while_paused`) | línea 52-53, default `false` | Nada que validar (booleano). — | `MonthlyChargePlanner.java:75, 140` |
| Bloquea inscripción / mesas / certificados | líneas 55-62, default `true` | — | `EnrollmentFeeRequirementService.check` (líneas 131-138) |
| Exigir matrícula a "solo finales" | línea 64-65, default `false` | — | `MonthlyChargePlanner.java:79` y gate `EnrollmentFeeRequirementService.java:139-140` (dos lugares) |
| Ventana de inscripción (apertura/cierre por matrícula) | No es columna: se deriva de los `Term` de la carrera con `enrollmentStart` (`ChargePlanningContextLoader.java:110-134`), excluyendo tipos irregulares | Nadie: depende de datos académicos. ROJO | `isDueNow`, `chargeForSlot`, `emissionMonth` |

### 1.2 Por cohorte — `ProgramCohort`

| Configuración | Dónde vive | Validación al guardar | Consumo |
|---|---|---|---|
| Ventana de admisión (`admission_start/end`) | `entity/ProgramCohort.java:34-38` | DTO `@NotNull`. **No se valida `start <= end`.** ROJO | `isAdmissionOpenOn` (línea 57) |
| Inicio de cursada (`cursada_start`) | línea 40-41 | DTO `@NotNull`. **No se valida que caiga dentro del año lectivo de la plantilla.** ROJO | `entryMonth` del planificador (`ChargePlanningContextLoader.java:93`) y slot de la matrícula de ingreso (`ProgramEnrollmentBillingScheduler.java:52-53`) |
| Mes de matrícula del cohorte (`enrollment_fee_month`) | línea 43-44, default implícito `2` en `@PrePersist` (línea 67-69) | DTO + CHECK V82:4 | **Nadie la consume al emitir**: solo la usan `ProgramCohortResponse` y `ProgramEnrollment.isEnrollmentFeeMonth`, que no tiene llamadores. **Configuración muerta que el admin puede editar sin efecto.** ROJO |
| Descuento de ingreso (`entry_fee_discount`) | línea 46-48, default implícito 50% si `SECOND` (línea 70-72) | `Percentage` VO (0..1, `shared/domain/Percentage.java:13-19`) + CHECK V86:28. VERDE | Solo `ProgramEnrollmentBillingScheduler.java:64-69` (un `if` en un camino) |

### 1.3 Precio — `PriceRevision`

| Configuración | Dónde vive | Validación | Consumo |
|---|---|---|---|
| Precio por carrera/curso y tipo (`RECURRING_FEE`, `ENROLLMENT_FEE`) | `entity/PriceRevision.java`, append-only con `effective_from = hoy` (`PriceRevisionService.java:35, 47`) | `@NonNegativeMoney` en DTO de `Program`/`Course` (permite **0**); moneda igual a la de la carrera en `Program.requireProgramCurrency` (`academicstructure/entity/Program.java:118-122`) VERDE; **sin CHECK de monto ≥ 0 en la base.** AMARILLO | `InvoiceFactory.buildForProgram` (línea 122) con `priceDate` |

### 1.4 Moneda

`Program.currency`/`Course.currency`; `Money` VO exige misma moneda en toda operación (`Money.java:64-69`); CHECK `in ('ARS','USD')` en todas las tablas monetarias (V81). Becas, promociones y descuentos de plan validan moneda al crearse (`ScholarshipGrantSupport.java:35`, `PromotionBuilder.java:45`, `PaymentPlanOptionBuilder.java:28`). Mercado Pago solo ARS (`CreateMpPreferenceService.java:71`). VERDE en general.

### 1.5 Beca, promoción y plan de pago

| Configuración | Dónde vive | Validación | Consumo |
|---|---|---|---|
| Valor de la beca (Nominal/Proporcional) | `Scholarship.value` (`MonetaryAdjustment` sealed) | VO (`Nominal` no negativo, `Proportional` con `Percentage`). VERDE | `InvoiceFactory.applyActiveScholarshipIfPresent` (líneas 136-146) |
| Alcance de la beca (`applies_to`) | `Scholarship.appliesTo`, default `INSTALLMENTS` | Enum `ScholarshipScope.covers` + CHECK V86:90. VERDE. **Para cursos se ignora** (`InvoiceFactory.java:138` solo filtra si es carrera). ROJO menor |
| Cantidad de cuotas becadas | `scholarship_installment` | `ScholarshipGrantSupport.validateInstallmentsWithinCohortSpan` (servicio). ROJO | `Scholarship.consumeOne` |
| Una beca activa por inscripción | índice parcial `uk_scholarship_active_program_enrollment` (V50:21) | VERDE | — |
| Ventana de elegibilidad de la promoción | `Promotion.eligibilityValidFrom/To` | CHECK `chk_promotion_window` (V53:2) + `Promotion.isEligibleOn`. VERDE | `PromotionRedeemer` |
| Beneficio por tipo de cargo y tope de facturas | `PromotionBenefit.feeType`, `invoiceScopeCount` | unique `(promotion_id, fee_type)` V53:5 VERDE; **tope solo en `InvoiceFactory.java:155-157` con un count.** ROJO |
| Ventana UPFRONT del plan | `PaymentPlanOption.upfrontWindow*` | `PaymentPlanOptionBuilder.validateUpfrontWindow` (servicio). ROJO | `PaymentPlanSelectionGuard.validateUpfrontWindow` (servicio) |
| Descuento por pago adelantado (`upfrontDiscount`) | `PaymentPlanOption.upfrontDiscount` | moneda validada en el builder | **Nadie lo aplica a ninguna factura** (no hay llamadores de `getUpfrontDiscount`). Configuración muerta. ROJO |
| Alcance en meses del UPFRONT (`scope_months`) | `PaymentPlanSelection.scopeMonths` | `PaymentPlanSelectionGuard.validateScope` (servicio). ROJO | `ChargePlanningContextLoader.java:77-82` decide la vuelta a mensual |
| Un plan abierto por inscripción | `uk_payment_plan_selection_open` (V43:100) | VERDE | — |

### 1.6 Política de mora — `CollectionsPolicy`

Append-only con `effective_from` (bien: ya es una configuración versionada). Campos: días de gracia, recargo (`Percentage`), suspensión por días/cantidad, baja por días/cantidad (`entity/CollectionsPolicy.java:25-45`). **Validación al guardar: solo `@NotNull`** (`dto/CreateCollectionsPolicyRequest.java:8-15`) y el CHECK del recargo (V81:75). Se puede guardar gracia negativa, suspensión después de la baja o cantidades en 0. ROJO. Consumo: `InvoiceOverdueSweepService.java:61-77` y `EnrollmentBillingComplianceRowProcessor.java:86-111`.

### 1.7 application.properties y constantes

| Configuración | Dónde | Validación | Consumo |
|---|---|---|---|
| `app.timezone` | `application.properties:11` | `TimeZoneConfig` falla el arranque si falta (según el comentario, a verificar) | `Clock`, cron |
| `app.billing.irregular-term-types` | default en `@Value` (`ChargePlanningContextLoader.java:48`), no está en el properties | Ninguna. **La decisión de Gabriel dice "ninguno por defecto"; el código trae 5 por defecto.** ROJO | `windowsOf` (línea 117) |
| Ventana de emisión días 1-5 | cron `0 0 4 1-5 * *` + constante `ISSUANCE_LAST_DAY` (`MonthlyInstallmentIssuanceJob.java:72-79`) | Hardcodeada | Job |
| Umbral "mes de matrícula pertenece al año anterior" | constante `PREVIOUS_YEAR_THRESHOLD_MONTHS = 6` (`YearCycle.java:9`) | Implícita | `YearCycle.firstFeePeriod` |
| `mercadopago.*` | `application.properties:96-97` | — | gateway |

---

## 2. Mapa regla → mecanismo que la blinda

| # | Regla | Mecanismo real (archivo:línea) | Clasificación |
|---|---|---|---|
| R1 | Una cuota por inscripción y período | Índice único `uk_invoice_billable_period` (V45:13) + `saveIdempotently` traduce el 23505 en "omitida" (`InvoiceFactory.java:219-234`) + chequeo previo del planificador (`MonthlyChargePlanner.java:153`) | VERDE |
| R2 | Una matrícula por inscripción, año lectivo y número | Índice único parcial `uk_invoice_enrollment_fee_slot` (V86:82) **solo si `template_id` y `enrollment_fee_slot` no son null**: una matrícula emitida por un camino que no los completa (ad hoc, legacy) queda fuera | AMARILLO |
| R3 | Una matrícula por período | Mismo índice R1 (incluye `ENROLLMENT_FEE`). Dos nociones de identidad distintas para la matrícula (período en V45, slot en V86) | VERDE (ver riesgo 3.4) |
| R4 | 1 o 2 matrículas; la 2.ª posterior a la 1.ª | `ProgramYearBillingTemplate.configureEnrollmentFees` (líneas 74-93) + CHECKs V86:17-22. Los setters públicos permiten saltear el método, pero la base lo frena | VERDE |
| R5 | Meses de matrícula dentro del año lectivo | `YearBillingConfigurationApplier.validateAgainstTerm` (líneas 46-63): componente de aplicación, se saltea si el `Term` no tiene fechas, no se revalida al editar el `Term` | ROJO |
| R6 | Anticipación 0..6 meses | DTO + CHECK V86:23; setter libre | AMARILLO |
| R7 | Vencimiento tardío 1..60 días | DTO + CHECK V86:24; setter libre | AMARILLO |
| R8 | Cantidad de cuotas positiva y ≤ meses del año lectivo | DTO `@Positive` + `@PrePersist/@PreUpdate` (líneas 95-113). Sin CHECK > 0; el callback no corre si cambia el `Term` | AMARILLO |
| R9 | Tope de cuotas al emitir | `MonthlyChargePlanner.java:144-148` (puro). **Copia en `RecurringFeeWindowService.canBeBilled` (línea 48)** con otra forma de elegir la plantilla; sin respaldo en la base | AMARILLO + copia ROJA |
| R10 | La matrícula de ingreso cuenta como la del ciclo | `ProgramEnrollmentBillingScheduler.generateEnrollmentFee` (líneas 46-63) y `adoptAdmissionFee` (líneas 73-84), que **completa `templateId`/`slot` por setter sobre una factura ya emitida**; el planificador la reconoce por `IssuedEnrollmentFee.covers` (líneas 18-23) | ROJO |
| R11 | Descuento de ingreso entre 0 y 100% | `Percentage` VO + CHECK V86:28 | VERDE |
| R12 | Aplicar el descuento de ingreso | `if` en `ProgramEnrollmentBillingScheduler.java:64-69`. Si la matrícula del ingresante la emite el planificador, el gate a demanda o el listener de configuración, **no lleva descuento** | ROJO |
| R13 | Matrícula pagada en la admisión no lleva descuento | Implícito: `adoptAdmissionFee` simplemente no lo aplica | ROJO (default implícito) |
| R14 | No emitir a inactivos ni egresados | Planificador P1 (líneas 24-27) con hechos de `ChargePlanningContextLoader.java:65`; **copia en `InvoiceGenerationService.isBillableProgramEnrollment` (102-108)** y en el filtro del job | AMARILLO + copia ROJA |
| R15 | No emitir a suspendidos ni dados de baja | Planificador (28-31); copias en `InvoiceGenerationService.java:56, 114-117` | AMARILLO + copia ROJA |
| R16 | No emitir si completó el plan | Planificador (32-35); copia en `InvoiceGenerationService.java:110-112` | AMARILLO + copia ROJA |
| R17 | Solo finales: sin cuota; matrícula según configuración | Planificador (79, 149); gate (`EnrollmentFeeRequirementService.java:139-140`); **`InvoiceGenerationService.java:107` bloquea todo sin mirar la configuración** | AMARILLO + copias ROJAS |
| R18 | Pausa académica según configuración | Planificador (75, 140) | AMARILLO |
| R19 | Sin cuotas mensuales a UPFRONT; al vencer el alcance vuelve a mensual | Planificador (131) + filtro del job; la vuelta a mensual la decide un `if` en `ChargePlanningContextLoader.java:77-82` (cargador de datos, no dominio) | ROJO |
| R20 | Emitir las facturas del pago anual (UPFRONT) de carreras | `InvoiceGenerationService.generateByFrequency` (119-130), alcanzable solo desde `generateNextInstallmentForProgram`, que **no tiene llamadores en código productivo** (solo tests). A verificar con Gabriel si el UPFRONT de carrera se factura por otro lado | ROJO |
| R21 | No mezclar monedas | `Money.requireSameCurrency` (`Money.java:64-69`), `Program.requireProgramCurrency`, CHECKs V81 | VERDE |
| R22 | Redondeo | `Money` escala 2 HALF_UP en el constructor (`Money.java:22-26`); `Percentage` escala 6 | VERDE |
| R23 | Ninguna factura nace vencida; cuota vence a los 10 días de emitida | Matrícula: `MonthlyChargePlanner.chargeForSlot` (98-101) y copia en el scheduler (61). **Cuota: `due = month.atDay(1)` (`MonthlyChargePlanner.java:157`)**; el job corre días 1-5, así que la cuota del día 3 nace con vencimiento del día 1. UPFRONT y cursos también vencen el día 1 (`InvoiceGenerationService.java:121, 127`); admisión vence hoy (`RequestProgramEnrollmentApplicationService.java:69`). Contradice el cierre del 4 de octubre ("10 días de emitida, ninguna nace vencida") | ROJO |
| R24 | Precio vigente a la fecha de emisión | Planificador pasa `priceDate = today` (`MonthlyChargePlanner.java:102, 158`). **Los caminos legacy usan la fecha de vencimiento** (`InvoiceFactory.java:64, 78, 167`) | AMARILLO + copia ROJA |
| R25 | Lo emitido no se toca | Solo convención. `Invoice` tiene `@Setter` en todos los campos; hay mutaciones post-emisión en `ProgramEnrollmentBillingScheduler.java:74-82` y `ApprovePaymentReceiptService.java:89`. `@Version` solo protege concurrencia | ROJO |
| R26 | Estados de la factura | Métodos del agregado (`Invoice.java:145-199`) con guardas parciales: `cancel` (170), `markOverdue` (161), paso a WAIVED (195-197). **`registerPayment` no tiene guarda de estado ni de saldo**; `applyAdjustment` acepta cualquier estado; `setStatus` público; CHECK de valores V51:2 | AMARILLO |
| R27 | No pagar facturas canceladas/condonadas ni de más | `if` en `RegisterPaymentService.java:93-105` | ROJO |
| R28 | Baja y cancelación de deuda del suspendido al cerrar el ciclo | `SuspendedEnrollmentClosureService.closeIfCycleEnded` (72-94): `if` de fechas + `setBillingStanding` + `WAIVE_DEBT` por factura | ROJO |
| R29 | Transiciones del estado de cobranza (al día → mora → suspendido → baja) | `if/else` en `EnrollmentBillingComplianceRowProcessor.recalculateStanding` (86-111); otra transición en `RegisterPaymentService.restoreStandingIfNoOverdueDebtLeft` (137+) y otra en el cierre (R28). `setBillingStanding` público en `ProgramEnrollment` (`@Setter`, línea 22) | ROJO |
| R30 | Gate de inscripción, mesas y certificados | `EnrollmentFeeRequirementService.check` (128-158), servicio con `if` encadenados. La spec prometía una Specification pura `EnrollmentFeeCoverage`: **no existe en el código** | ROJO |
| R31 | Una habilitación activa por inscripción, año y matrícula | Índice parcial `uk_enrollment_fee_exemption_active` (V86:43) + entidad `enrollment/entity/EnrollmentFeeExemption` | VERDE |
| R32 | Una beca activa por inscripción; alcance por tipo de cargo | `uk_scholarship_active_*` (V50:19-21) + `ScholarshipScope.covers` + CHECK V86:90 | VERDE |
| R33 | Tope de facturas por beneficio de promoción | `count` + `if` en `InvoiceFactory.java:155-157` (con lock de la redención) | ROJO |
| R34 | Un plan de pago abierto por inscripción | `uk_payment_plan_selection_open` (V43:100) | VERDE |
| R35 | Ventana y alcance del UPFRONT | `PaymentPlanSelectionGuard` (servicio, 32-52) | ROJO |
| R36 | Coherencia de la política de mora | Ninguna validación (1.6) | ROJO |
| R37 | Año no configurado: no emitir y alertar | Planificador (`notConfigured`, 44-46) + `BillingConfigurationAlert` con único `(program_id, period, reason)` (V86:87) | AMARILLO |
| R38 | La matrícula habilita solo pagada completa | `IssuedEnrollmentFee.isSettled` (record de dominio, 14-16) usado por el gate | AMARILLO |

**Totales:** VERDE 9 (R1, R3, R4, R11, R21, R22, R31, R32, R34) · AMARILLO 14 · ROJO 15. Siete AMARILLAS (R9, R14, R15, R16, R17, R24 y en parte R26) tienen además una copia ROJA en otro servicio.

---

## 3. Riesgos

### 3.1 Caminos de emisión que no pasan por el planificador

| Camino | Archivo:línea | Qué se saltea |
|---|---|---|
| Matrícula de ingreso al elegir el primer plan | `ProgramEnrollmentBillingScheduler.java:46-70` (llamado desde `SelectPaymentPlanForProgramService.java:89`) | Elegibilidad P1, pausa, solo finales; usa como período el mes de inicio de cursada (`entryMonth`), no `YearCycle.slotPeriod`; vencimiento contra `cursadaStart` y no contra la ventana; usa `createForProgramAtomic`, que **no** traduce el duplicado y aborta toda la selección de plan |
| Adopción de la matrícula de admisión | `ProgramEnrollmentBillingScheduler.java:73-84` | Muta una factura emitida |
| Cuotas UPFRONT y no mensuales de carrera | `InvoiceGenerationService.java:64-76, 119-142` | Planificador entero; tope por `RecurringFeeWindowService`; sin llamadores productivos |
| Cuotas de cursos | `MonthlyInstallmentRowProcessor.java:78-86` → `InvoiceGenerationService.java:55-62, 119-142` | Planificador entero; vencimiento día 1; precio a fecha de vencimiento |
| Factura de admisión de carrera y de curso | `RequestProgramEnrollmentApplicationService.java:69`, `CourseEnrollmentApplicationService.java:71` → `InvoiceFactory.createAdHocFor*` | Sin inscripción, sin plantilla ni slot (queda fuera del índice R2), vence hoy |
| Conceptos ad hoc (mesas, materias) | `CreateAdHocInvoiceFor*Service.java:41` | Correcto que no pase por el planificador, pero comparten `InvoiceFactory` sin distinción de tipo de emisión |

`InvoiceFactory` expone **11 métodos públicos de creación** y no hay ninguna regla ArchUnit que impida crear `Invoice` fuera de él (`ArchitectureRules.java` solo tiene reglas de paquetes).

### 3.2 Reglas duplicadas

| Regla | Lugares |
|---|---|
| Elegibilidad (activo, suspendido, plan completo, solo finales) | `MonthlyChargePlanner:24-39`, `InvoiceGenerationService:56, 102-117`, filtros del job |
| Tope de cuotas | `MonthlyChargePlanner:144`, `RecurringFeeWindowService:48`, `ProgramYearBillingTemplate.canGenerateInvoice:115` |
| Vencimiento tardío de matrícula | `MonthlyChargePlanner:99-101`, `ProgramEnrollmentBillingScheduler:61` |
| Corte por mes de ingreso | `MonthlyChargePlanner:72, 127`, gate `EnrollmentFeeRequirementService:119, 144` |
| Solo finales | planificador, gate, `InvoiceGenerationService:107` (con semántica distinta) |
| Construcción de `YearCycles` | `ChargePlanningContextLoader:85` (con hint), `RecurringFeeWindowService:86` (con hint), `SuspendedEnrollmentClosureService:78` (**sin hint**: puede elegir otra plantilla si hay solapamiento) |
| `YearCycle.of(template, fallbackYear)` | Si el `Term` no tiene fechas ni año, el ciclo depende del mes que consulta el llamador (`YearCycle.java:29-32`) |
| Transición de billing standing | compliance processor, `RegisterPaymentService`, cierre de suspendidos |

### 3.3 Configuraciones combinables que pueden quedar incoherentes

- Meses de matrícula fuera del año lectivo cuando el `Term` no tiene fechas o se editan después (R5).
- `recurringFeeInvoicesCount` mayor que el nuevo span si se acorta el `Term` (R8).
- Cohorte con `cursadaStart` fuera del año lectivo de su plantilla, o admisión con `start > end`.
- `enrollment_fee_month` del cohorte (muerta) distinta de `first_enrollment_fee_month` de la plantilla: dos fuentes de verdad visibles para el admin.
- Anticipación de 6 meses con ventana de inscripción que hace caer la emisión en el año lectivo anterior: no hay validación de que el mes de emisión caiga dentro de la cobertura del ciclo.
- Política de mora con suspensión posterior a la baja o gracia negativa.
- Precio 0 permitido; tipos irregulares por defecto que contradicen la decisión.
- Cambio de cantidad de matrículas de 2 a 1 con la 2.ª ya emitida: el applier lo acepta (no consulta facturas).

### 3.4 Estados de factura sin máquina de estados

- `setStatus` público; el paso a `PAID` en `registerPayment` no exige `PENDING/OVERDUE` y no limita el monto (lo hace el servicio).
- No hay "reapertura": si un pago aprobado se revierte (rechazo posterior de comprobante, contracargo de Mercado Pago) no hay transición `PAID → PENDING/OVERDUE` modelada.
- Cancelar una factura con pagos parciales está permitido (`cancel` no mira `allocations`): el dinero queda aplicado a una factura cancelada sin nota de crédito automática.
- El recargo de mora se aplica dentro de `markOverdue`; no hay protección contra un segundo recargo si se agregara otra transición a `OVERDUE`.
- `getAmountDue` recorta negativos a cero (`Invoice.java:127`) en silencio: un ajuste mayor que el monto no da error.

### 3.5 Los 5 riesgos más graves

1. **Cuotas que nacen vencidas (R23).** `MonthlyChargePlanner.java:157` fija el vencimiento en el día 1; con el job corriendo del 1 al 5 y gracia corta, la cuota recibe recargo de mora y empuja el estado de cobranza al día siguiente. Contradice una decisión cerrada.
2. **Seis caminos de emisión y ninguna barrera (3.1).** El planificador no es el único punto de entrada; las reglas se reescriben en cada camino y divergen (descuento de ingreso, período de la matrícula de ingreso, precio a fecha de vencimiento, UPFRONT sin camino productivo).
3. **`Invoice` mutable por setters (R25, R26, R27).** "Lo emitido no se toca" y las guardas de pago dependen de que cada servicio se porte bien.
4. **Configuración del año lectivo editable en el lugar, sin versión ni chequeo contra lo emitido (3.3).** Un cambio a mitad de año (cantidad de matrículas, meses, `Term`) altera retroactivamente cómo el planificador interpreta las facturas existentes (cobertura de slots, tope de cuotas).
5. **Estado de cobranza y cierre de suspendidos con `if` repartidos y setters públicos (R28, R29), y política de mora sin validar (R36).** Es lo que decide suspensiones y bajas: alto impacto sobre el alumno.

---

## 4. Propuesta de blindaje

Principio: **un único punto de emisión, decisiones como políticas puras con motivo, un agregado `Invoice` con máquina de estados explícita, y una configuración versionada e inmutable por versión**. Cada invariante con respaldo en la base.

### 4.1 Máquina de estados de `Invoice` (patrón State, tabla de transiciones en el agregado)

Estados: `PENDING`, `OVERDUE`, `PAID`, `WAIVED`, `CANCELLED`. El pago parcial **no es un estado** sino un atributo derivado (`remainingBalance` entre 0 y `amountDue`), para no duplicar estados (`PARTIAL_PENDING`, `PARTIAL_OVERDUE`); la UI lo muestra como "pago parcial".

| Desde | Evento | Hacia | Guardas (en el agregado) | Efectos |
|---|---|---|---|---|
| — | `issue` (solo `ChargeIssuer`) | PENDING | monto ≥ 0, moneda de la carrera, `dueDate ≥ issuedOn`, referencia a versión de configuración y a `PriceRevision` | registra `issuedOn`, `priceRevisionId`, `configurationVersionId` |
| PENDING | `markOverdue(policy, today)` | OVERDUE | `today > dueDate + gracia`, saldo > 0, sin recargo previo de este evento | un recargo `SURCHARGE` sobre el saldo, idempotente por factura |
| PENDING / OVERDUE | `applyPayment(monto)` parcial | mismo estado | monto > 0, misma moneda, monto ≤ saldo, lock pesimista ya tomado | `PaymentAllocation` |
| PENDING / OVERDUE | `applyPayment(monto)` que salda | PAID | ídem, saldo resultante = 0 | evento `InvoiceSettled` (recalcula estado de cobranza) |
| PENDING / OVERDUE | `applyCreditNote(nota, monto)` | mismo / PAID | ídem pago; nota con saldo suficiente y misma moneda | `CreditApplication` |
| PENDING / OVERDUE | `waive(motivo, actor)` (condonación, beca 100%, cierre de suspendido) | WAIVED | motivo obligatorio, actor con rol o proceso del sistema identificado, saldo > 0 | ajuste `WAIVE_DEBT` por el saldo |
| PENDING / OVERDUE | `cancel(motivo, actor)` (baja, rechazo de admisión, anulación administrativa) | CANCELLED | motivo obligatorio; **sin pagos aplicados**; si hay pagos, primero `refundToCreditNote` | registra quién/cuándo/por qué |
| PAID | `reversePayment(allocation, motivo)` (contracargo, comprobante revertido) | PENDING u OVERDUE según `dueDate` | la allocation pertenece a la factura; motivo | reapertura; no vuelve a recargar si ya tuvo recargo |
| PAID | `refundToCreditNote` | PAID | — | crea nota de crédito por lo pagado de más o por baja anticipada |
| PENDING / OVERDUE | `applyAdjustment` (descuento, beca, promoción) | mismo / WAIVED si llega a 0 | tipo permitido para el estado; resultado ≥ 0 o se rechaza (no recortar en silencio) | `InvoiceAdjustment` |
| WAIVED, CANCELLED | cualquier evento | — | **inválido**: estados terminales | `IllegalInvoiceTransitionException` con estado y evento |
| PAID | `cancel`, `waive`, `markOverdue` | — | **inválido** (se corrige con nota de crédito) | ídem |

Pagos concurrentes: `findByIdForUpdate` (ya existe) + `@Version` + la guarda de saldo **dentro** del agregado; índice `uk_payment_allocation (payment_id, invoice_id)` ya existe. Respaldo en la base: CHECK de transición no es posible en SQL plano, así que se agrega una tabla `invoice_status_history` (append-only) escrita por el agregado, y un CHECK `status = 'CANCELLED' → cancelled_at is not null and cancelled_reason is not null`.

**Máquina de estados de la inscripción en lo que afecta a la facturación** (`EnrollmentBillingStanding`): `UP_TO_DATE → OVERDUE → SUSPENDED → WITHDRAWN_FOR_NONPAYMENT`, con `SUSPENDED → UP_TO_DATE` solo al pagar lo adeudado al suspenderse (decisión del 4 de octubre) y `WITHDRAWN` terminal. Las guardas son los umbrales de `CollectionsPolicy`; una sola clase `BillingStanding` (State) con `recalculate(overdueFacts, policy, today)` reemplaza las tres escrituras actuales (R29) y publica `SuspensionLifted`. `setBillingStanding` deja de ser público.

### 4.2 Sistema de políticas (Specification + Chain of Responsibility, puras)

```
interface Policy<C> { PolicyVerdict evaluate(C context); }
record PolicyVerdict(boolean allowed, String code, String reason, String policy)
final class PolicySet<C> { List<Policy<C>> ordered; PolicyEvaluation evaluateAll(C); }
```

- **Interfaz común** por contexto: `ChargeContext` (inscripción + mes + versión de configuración + facturas emitidas), `GateContext`, `PaymentContext`, `ConfigurationChangeContext`.
- **Composición:** `PolicySet` ordenado (cadena) que corta en el primer rechazo y devuelve todos los veredictos; combinadores `allOf/anyOf/not` para casos como "solo finales Y no exige matrícula".
- **Resultado con motivo:** cada veredicto tiene código estable (el que hoy está en `PlanDecision`) y texto; el plan, el gate y el rechazo HTTP usan el mismo código → auditable y traducible en el front.
- **Registro:** los `PolicySet` se arman en una clase de configuración de dominio explícita (no autodescubrimiento por Spring), para que el orden quede en un solo lugar y en el diff de cada PR.
- **Testeo aislado:** cada política es una clase pura con test unitario de tabla; además test de propiedad del conjunto (ver 4.6).

| Política | Cubre |
|---|---|
| `AcademicallyActivePolicy`, `NotSuspendedOrWithdrawnPolicy`, `StudyPlanNotCompletedPolicy` | R14, R15, R16 |
| `HasPaymentPlanPolicy`, `MonthlyCadencePolicy`, `UpfrontScopeExpiredPolicy` | R19 (saca el `if` del cargador) |
| `YearConfiguredPolicy` | R37 |
| `NotBeforeEntryPolicy` | corte por ingreso (planificador y gate) |
| `PausedBillingPolicy` | R18 |
| `FinalExamsOnlyPolicy` (parametrizada por tipo de cargo y por scope del gate) | R17 (una sola regla para planificador, gate e `InvoiceGenerationService`) |
| `EnrollmentFeeDuePolicy` (ventana, anticipación, catch-up) | `isDueNow` |
| `InstallmentInRangePolicy`, `InstallmentCapPolicy` | R9 |
| `NotAlreadyIssuedPolicy` | R1, R2 (la base sigue siendo la red final) |
| `DueDatePolicy` (Strategy por tipo de cargo: matrícula en ventana o hoy + N; cuota hoy + N) | R23 |
| `EntryFeeDiscountPolicy` (decide el ajuste; no "si pasa por este servicio") | R12, R13 |
| `ScholarshipAppliesPolicy`, `PromotionBenefitCapPolicy` | R32 (cursos incluidos), R33 |
| `EnrollmentFeeCoveragePolicy`, `GateBlockingPolicy`, `ExemptionPolicy`, `SettledFeePolicy` | R30, R31, R38 |
| `PaymentAmountPolicy`, `PayableStatusPolicy` (o guardas del agregado) | R27 |
| `UpfrontWindowPolicy` | R35 |
| `ConfigurationCoherencePolicy`, `ConfigurationFreezePolicy` | R5–R8, R36, 4.3 |

`MonthlyChargePlanner` pasa a ser un orquestador que corre `PolicySet`s y arma `PlannedCharge`s; conserva su API y sus tests de escenario.

### 4.3 Configuración concentrada, versionada y gobernada

**Modelo.** Un agregado `BillingConfiguration` por carrera y año lectivo con versiones inmutables:

| Entidad | Contenido |
|---|---|
| `BillingConfiguration` (raíz) | carrera, año lectivo (`Term`), lista de versiones |
| `BillingConfigurationVersion` (inmutable) | todos los parámetros de 1.1 + descuento de ingreso por cohorte + umbral de año anterior + tipos irregulares de la carrera; `effectiveFrom`; `status` (`DRAFT`, `PROPOSED`, `APPROVED`, `REJECTED`, `SUPERSEDED`); `proposedBy/At`, `approvedBy/At`, `rejectionReason`; `diff` contra la versión anterior |
| `AcademicYearBillingPolicy` (VO construido con builder validado) | el conjunto de parámetros; el builder corre `ConfigurationCoherencePolicy` y no deja construir una combinación inválida (R5–R8 pasan a VERDE) |

La política de mora ya es append-only; se la mueve al mismo esquema (versión con aprobación) y se le agrega `CollectionsPolicyTerms` como VO con invariantes (gracia ≥ 0, suspensión ≤ baja, cantidades ≥ 1). Los precios siguen en `PriceRevision` (ya versionado), con el mismo flujo de aprobación y CHECK de monto > 0.

**Flujo de autorización.**

| Rol | Puede |
|---|---|
| ADMINISTRATIVO | ver todo; crear `DRAFT` y pasarlo a `PROPOSED` |
| DIRECTOR | aprobar o rechazar con motivo; crear y publicar directamente (queda `APPROVED` con `approvedBy = proposedBy`, registrado como "aprobación directa") |

Hoy la configuración del año la edita solo DIRECTOR (`ProgramYearBillingTemplateController.java:87-88`) y el descuento de ingreso lo edita también ADMINISTRATIVO sin aprobación (líneas 93-94): con este flujo ambos quedan iguales.

**Pantalla única** "Configuración de facturación" por carrera: pestañas por año lectivo, política de mora y precios; muestra la versión vigente, las propuestas pendientes y el historial con el diff. (Diseño a pasar por `ux-advisor` antes de implementar.)

**Vigencia e impacto.** `effectiveFrom ≥ hoy` (nunca retroactiva). El cargador de contexto resuelve la versión vigente a la fecha de emisión (`asOf(today)`), igual que hoy `PriceRevision`; cada factura guarda `configurationVersionId` y `priceRevisionId`. Lo emitido no se recalcula nunca (decisión previa de Gabriel): el cambio impacta solo en lo que el planificador emita desde `effectiveFrom`. Al aprobarse una versión se publica `YearBillingConfiguredEvent` (ya existe) para que el listener emita lo pendiente.

**Qué se puede cambiar a mitad de año y qué se congela.**

| Parámetro | A mitad de año | Validación (`ConfigurationFreezePolicy` contra lo emitido) |
|---|---|---|
| Cantidad de matrículas | Congelado si hay alguna matrícula emitida del año lectivo | rechaza `FEE_COUNT_FROZEN` |
| Mes de la 1.ª / 2.ª matrícula | Libre para un slot aún no emitido; congelado para el slot ya emitido | rechaza `FEE_MONTH_FROZEN` |
| Cantidad y rango de cuotas | Puede subir; no puede bajar por debajo de las ya emitidas en el año | rechaza `INSTALLMENT_COUNT_BELOW_ISSUED` |
| Fechas del `Term` (que definen el rango) | Mismo control que el rango; hoy no existe ninguno | idem, ejecutado también al editar el `Term` |
| Anticipación, días de vencimiento | Libre (aplica a lo próximo que se emita) | coherencia de rango |
| Pausa, bloqueos, solo finales | Libre | — |
| Descuento de ingreso del cohorte | Libre para ingresantes futuros; las matrículas emitidas conservan el suyo | — |
| Moneda de la carrera | Congelada si hay `PriceRevision` o facturas | rechaza `CURRENCY_FROZEN` |
| Política de mora | Nueva versión con vigencia futura | `CollectionsPolicyTerms` |
| Precio | Nueva `PriceRevision` con vigencia futura | monto > 0, misma moneda |

Respaldo en la base: índice único `(configuration_id, effective_from) where status = 'APPROVED'`; FK `invoice.configuration_version_id`; CHECK `approved_by_id is not null` cuando `status = 'APPROVED'`.

### 4.4 Un único `ChargeIssuer`

- Único bean que puede llamar `Invoice.issue(...)` (constructor/fábrica estática package-private). Entradas: `ChargeRequest` con motivo de emisión (`MONTHLY_JOB`, `ENROLLMENT`, `REACTIVATION`, `GATE_ON_DEMAND`, `CONFIGURATION_CHANGE`, `UPFRONT`, `ADMISSION`, `AD_HOC`).
- Todos los caminos de 3.1 pasan a pedir un plan y ejecutarlo vía `ChargeIssuer`; la matrícula de ingreso y la de admisión son `PlannedCharge` con `kind = ENROLLMENT_FEE`, `slot` y `entry = true`, y el descuento lo decide `EntryFeeDiscountPolicy` (desaparecen R10, R12, R13 como `if`). La admisión se emite ya con plantilla y slot (sin adopción por setters).
- Idempotencia uniforme: todas las emisiones traducen el 23505 a "ya emitida" (hoy `createForProgramAtomic` no lo hace).
- **ArchUnit**: (a) ninguna clase fuera de `billing.issuing` invoca `Invoice.issue` ni `new Invoice`; (b) nadie fuera de `billing.entity` llama `Invoice.set*`, `ProgramEnrollment.setBillingStanding`, `ProgramYearBillingTemplate.set*`; (c) `billing.planning` y las políticas no dependen de Spring ni de repositorios.

### 4.5 Constraints en la base que respaldan cada invariante

- `recurring_fee_invoices_count > 0`; `price_revision.monthly_amount > 0`; CHECKs de `collections_policy` (gracia ≥ 0, suspensión ≤ baja, cantidades ≥ 1); `program_cohort admission_start <= admission_end`.
- `invoice`: `ENROLLMENT_FEE` de carrera exige `template_id` y `enrollment_fee_slot` no nulos (cierra el hueco de R2); `due_date >= created_at::date` para facturas emitidas por el planificador; CHECK de cancelación completa.
- `invoice.configuration_version_id` y `price_revision_id` not null para emisiones nuevas.

### 4.6 Tests de propiedad

Con jqwik (a confirmar que se acepta la dependencia): generar configuraciones válidas del builder, cohortes, cambios de estado y meses arbitrarios, correr el plan mes a mes y verificar invariantes: nunca más cuotas que el tope por año, nunca dos matrículas por slot, nunca una factura con `dueDate < issuedOn`, nunca monedas mezcladas, el plan es determinista y reejecutarlo no emite nada (idempotencia), y ninguna versión de configuración cambia facturas ya emitidas. Para la máquina de estados: secuencias aleatorias de eventos que nunca salen de la tabla de transiciones y donde `Σ allocations ≤ amountDue`. `ChargeSequenceTest` ya tiene un `assertInvariants` que se puede reutilizar como oráculo.

### 4.7 Riesgos de la propuesta y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Migrar `Invoice` a sin setters rompe tests y fixtures que usan setters | Fábrica de test en `src/test` con acceso por paquete; migración por etapas detrás de la regla ArchUnit en modo "congelado" (`FreezingArchRule`) para no frenar todo de golpe |
| Versionar la configuración exige migrar las plantillas actuales | Migración que crea la versión 1 `APPROVED` por plantilla con `effectiveFrom = inicio del Term` y `approvedBy = createdBy` |
| Facturas existentes sin `configuration_version_id` | Columna nullable para históricas; NOT NULL vía CHECK solo para `created_at` posterior a la migración |
| El flujo de aprobación demora cambios urgentes | El DIRECTOR publica directo; queda auditado |
| Las políticas agregan clases | Una clase por regla con nombre de dominio; el orden en un solo registro; se reemplazan `if` existentes, no se agregan capas |
| El UPFRONT de carrera puede estar facturándose por un camino que no vi | **Confirmar con Gabriel** antes de mover `generateByFrequency`; si no se factura, es un gap funcional, no solo de diseño |

### 4.8 Prioridad

**Imprescindible antes de producción**
1. Vencimiento de cuotas a N días de emitida con `DueDatePolicy` (R23), para todos los caminos.
2. Confirmar y resolver la emisión del UPFRONT de carrera (R20).
3. `ChargeIssuer` único + ArchUnit que prohíba crear o mutar `Invoice` fuera de él; matrícula de ingreso y de admisión como cargos del planificador con su descuento por política (R10, R12, R13, R25).
4. Máquina de estados de `Invoice` con guardas de pago dentro del agregado y sin `setStatus` público (R26, R27); cancelación con pagos → nota de crédito.
5. `ConfigurationFreezePolicy` mínima sobre la plantilla y el `Term` (no bajar cuotas, no cambiar cantidad ni mes de matrícula ya emitida) y validación de `CollectionsPolicy` (R36), con sus CHECKs.

**Siguiente iteración**
6. Sistema de políticas completo y eliminación de las copias de 3.2.
7. Configuración versionada con aprobación ADMINISTRATIVO → DIRECTOR, vigencia y pantalla única.
8. Máquina de estados de `EnrollmentBillingStanding` (R28, R29).
9. Tests de propiedad.

**Puede esperar**
10. Unificar cursos al mismo planificador.
11. Limpiar configuración muerta (`program_cohort.enrollment_fee_month`, `PaymentPlanOption.upfrontDiscount` si se confirma que no se usa) y mover `irregular-term-types` a la configuración de la carrera con default vacío, como decidió Gabriel.
