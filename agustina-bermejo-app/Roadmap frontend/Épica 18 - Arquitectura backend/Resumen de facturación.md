---
proyecto: agustina-bermejo-app
tipo: resumen de contexto para agentes
estado: vigente
---

# Resumen de facturación — lectura obligatoria para agentes de billing

Reemplaza leer ~100k de specs, registro y código antes de empezar. Protocolo: [[Protocolo de agentes]] (eficiencia de tokens, regla 2). Fuentes condensadas: `origin/develop` al 2026-10-12 (rutas relativas a `backend/src/main/java/com/red_escuela/backend/billing/` salvo que se indique), `docs/context/{backend,testing,modules}.md`, [[Arquitectura y patrones - Motor de facturación v2]], [[Estrategia de pruebas - Motor de facturación v2]], [[Registro de decisiones de facturación]].

**Cómo usarlo:** leelo entero, después abrí solo los archivos que tu fase toca. Las decisiones D-xxx se buscan por número (sección 7). Si algo de acá contradice el código real, gana el código y lo reportás. Lo que no esté acá ni en tu fase: no se inventa, se pregunta al orquestador.

---

## 1. Mapa del módulo `billing`

Estructura fija por subdominio: `domain/ policy/ operation|service/ usecase/ repository/ controller/ dto/ exception/` (solo las carpetas que hagan falta). Un subdominio usa a otro por su servicio o puerto, nunca por su `repository`. Todo lo nuevo nace con el subdominio como primer nivel; lo viejo (`billing/{entity,service,usecase,repository,controller,dto}` planos) convive hasta que se mueva.

| Subdominio | Responsabilidad | Clases clave |
|---|---|---|
| `operation` | Pipeline de operaciones económicas (validar, pre, procesar, eventos) | `BillingOperation`, `BillingOperationPipeline`, `BillingOperationType`, `PreProcessingHandler`, `OperationHandlerRegistry`, `OperationPreHandlers`, `AuthorizationRequestPort`, `AuthorizationRole`, `PriorAuthorization` |
| `invoice` | Factura (documento y cobro), renglones, descuentos, emisión | `domain/Invoice`, `InvoiceFactory`, `InvoiceLine`, `InvoiceDiscount`, `InvoiceDocumentStatusStateMachine`, `InvoicePaymentStatusStateMachine`, `service/InvoiceIssuingService`, `operation/InvoiceIssuingOperation`, `InvoiceDiscountCalculator`, `InvoiceDiscountCandidateStrategy`, `service/InvoiceLockingService`, `InvoiceView(Loader)`, `policy/issuing/*` |
| `account` | Cuenta corriente por alumno y moneda, imputación de crédito | `domain/StudentCurrentAccount`, `CurrentAccountEntry(Type)`, `PaymentAllocation`, `AccountCreditAllocationStrategy`, `OldestOverdueFirstAllocationStrategy`, `service/StudentCurrentAccountService`, `AccountCreditAllocationOperation`, `usecase/AllocateAccountCreditService` |
| `note` | Notas de crédito, cancelación de factura | `domain/CreditNote`, `CreditNoteReason`, `CreditNoteDestination`, `service/IssueCreditNoteOperation`, `CancelInvoiceOperation`, `usecase/CancelInvoiceBySystemService`, `policy/*` |
| `collections` | Vencimiento, mora, nota de débito del recargo | `domain/LateFeeCharge`, `LateFeeCalculationStrategy`, `MonthlySimpleLateFeeCalculator`, `operation/LateFeeDebitNoteIssuingOperation`, `LateFeeAccrualStep`, `OverdueInvoiceDetectionStep`, `service/LateFeeAccrualService`, `OverdueInvoiceTransitionService`, `LateFeeIssuer` |
| `payment` | Pago v2, pasarelas (puerto + registro), idempotencia | `domain/Payment`, `PaymentStatusStateMachine`, `gateway/PaymentGateway`, `PaymentGatewayRegistry`, `manual/ManualPaymentGateway`, `operation/IdempotencyKeyHandler`, `service/IdempotencyRecordService`. El cobro operativo todavía pasa por `usecase/payment/RegisterPaymentService` y `entity/Payment` (legado) |
| `pricing` | Precio versionado por oferta + concepto, descuento de marketing | `domain/Price`, `PriceVersion`, `PriceVersionStateMachine`, `service/PriceReader`, `OfferingPriceCatalogService`, `PriceVersionPolicyEvaluator` |
| `configuration` | Configuración versionada (mora, emisión, año lectivo, imputación, avisos, metas) y su circuito de propuesta/aprobación | `domain/ConfigurationVersion`, `ConfigurationScope`, `ConfigurationTopic`, `LatePaymentVersion`, `EffectiveConfigurations`, `service/ChangeBillingConfigurationOperation`, `ConfigurationScopeHandler(s)`, `BillingConfigurationReader`, `ActivateDueConfigurationVersionsJob` |
| `authorization` | Pedido de autorización (bandeja del director) | `domain/AuthorizationRequest(StateMachine)`, `service/AuthorizationRequestOpener`, `AuthorizationRequestDecider`, `AuthorizedOperationResumer`, `DirectorAuthorizationHandler`, `ExpireAuthorizationRequestsJob` |
| `planning` | Planificación de cuotas y matrículas como Policies | `policy/InvoicePlanningPolicy`, `MonthlyCadencePolicy`, `service/MonthlyInvoicePlanner`, `CourseMonthlyInvoicePlanner`, `EnrollmentFeeOnDemandIssuer`, `domain/YearCycle(s)`, `PlannedInvoice` |
| `reporting` | Tablero mensual de facturación | `service/*MetricQuery`, `domain/MetricSeries`, `MetricPanel`, `usecase/GetMonthlyBillingMetricsService` |
| `events` | API pública del módulo (`@NamedInterface("events")`) | `InvoiceIssuedEvent`, `InvoicePaidEvent`, `CreditNoteIssuedEvent`, `LateFeeIssuedEvent`, `AuthorizationRequestedEvent`, … |
| `api` | Puertos hacia otros módulos | `AdmissionReceiptLookup`, `VersionedYearEnrollmentFeeTermsLookup` |
| raíz (legado) | Becas, promociones, cohortes, plantillas, planes de pago, comprobantes, MP, tablero financiero, jobs | `entity/*`, `service/MonthlyInstallmentIssuanceJob`, `InvoiceOverdueSweepService`, `usecase/{scholarship,promotion,cohort,paymentplan,paymentreceipt,paymentgateway}`, `controller/*`, `infrastructure/Sdk*MercadoPago*` |

Conjuntos de reglas: `<Sub>PolicySetsConfiguration`; handlers de pre: `<Sub>OperationHandlersConfiguration`. Tipos de operación: ver `operation/BillingOperationType`.

Capas Modulith (de abajo hacia arriba): `shared < identity < academicstructure < enrollment < attendance < evaluation < billing < graduation < announcement < notification`. Billing depende de los inferiores solo por su `api`/`events`/`model`; `enrollment -> billing` es deuda congelada en `src/test/resources/modulith-baseline/` (se invierte con puertos que enrollment declara y billing implementa, D-185).

---

## 2. Modelo y estados

**Invoice** (`invoice/domain/Invoice`): un solo agregado con dos máquinas independientes, ambas con tabla declarativa (`shared/domain/statemachine/StateTransitionTable`) e historial en `invoice_status_change` (I-17).

| Máquina | Estados | Eventos |
|---|---|---|
| Documento (`InvoiceDocumentStatus`) | `DRAFT, AWAITING_PAYMENT, ISSUED, DISCARDED` | `DRAFT_CREATED, DRAFT_CONTENT_CHANGED, DRAFT_SUBMITTED_FOR_PAYMENT, INVOICE_ISSUED, DRAFT_DISCARDED` |
| Cobro (`InvoicePaymentStatus`) | `PENDING, PAYMENT_UNDER_REVIEW, PAID, OVERDUE, CANCELLED` (no existen `PARTIALLY_PAID` ni `WAIVED`) | `ISSUED_WITH_AMOUNT_DUE/ZERO_TOTAL`, `BANK_TRANSFER_RECEIPT_SUBMITTED_ON_TIME`, `..._REJECTED_BEFORE/AFTER_DUE_DATE_PASSED`, `FULL_PAYMENT_ALLOCATED`, `PAYMENT_ALLOCATION_REVERSED_BEFORE/AFTER_DUE_DATE_PASSED`, `DUE_DATE_PASSED`, `*_CREDIT_NOTE_APPLIED` (cancelación, reducción de deuda, a factura pagada) |

- `InvoiceType`: `MONTHLY_INSTALLMENT, ANNUAL_UPFRONT, ENROLLMENT_FEE, EXAM_FEE, RETAKEN_SUBJECT_FEE, DEGREE_ISSUANCE_FEE, ADMINISTRATIVE_FEE, LATE_FEE` (la nota de débito del recargo es una `Invoice` de tipo `LATE_FEE`). `InvoiceIssuingReason` dice quién emite (`MONTHLY_RUN, PAYMENT_PLAN_SELECTION, PROGRAM_ADMISSION, COURSE_ADMISSION, AD_HOC_CHARGE, LATE_FEE, ...`).
- Una factura se paga **completa o no se paga** (D-136). Total = Σ renglones − Σ descuentos, HALF_UP por línea, ≥ 0. Factura de $0 por beca 100 % nace `PAID` (`ISSUED_WITH_ZERO_TOTAL`, D-150). Nace siempre en `InvoiceFactory`; nunca nace vencida (D-057).
- Idempotencia de emisión: `charge_key` (inscripción + concepto + período o slot) con índice único `uk_invoice_line_charge_key` (D-009, D-021). Número correlativo por tipo: `F-/ND-/NC-` (D-192).
- Nada se edita tras emitir (D-036): una corrección es otra operación (nota de crédito), nunca un `UPDATE`.

**Cuenta corriente** (`account`): `StudentCurrentAccount` (una por alumno y moneda, D-144) + `CurrentAccountEntry` **append-only** con monto > 0 y dirección: `INVOICE_ISSUED`, `DEBIT_NOTE_ISSUED`, `PAYMENT_REVERSED`, `REFUND_PAID` (débitos); `PAYMENT_RECEIVED`, `CREDIT_NOTE_ISSUED` (créditos). Saldo = Σ créditos − Σ débitos (I-01), saldo corrido por movimiento (I-02), crédito sin imputar guardado en la cuenta (`unallocated_credit_amount`). Una corrección es un movimiento compensatorio (`compensatesEntryId`), nunca un borrado. `PaymentAllocation` imputa dinero a una factura **completa** (también append-only; la reversión es otra fila).

**Nota de crédito** (`note`): `CreditNote` + `CreditNoteLine` por renglón de la factura. Motivos `BILLING_ERROR, CANCELLATION, LATE_FEE_ANNULMENT, WITHDRAWAL`; destino `DEBT_OFFSET` (factura impaga) o `FREE_CREDIT` (factura `PAID`, deja saldo a favor). Cancelar una factura = NC total por el impago → `CANCELLED`. NC que reduce deuda: aprobación del director (`AuthorizationRequest`). **Nota de débito** = `Invoice LATE_FEE` + fila en `late_fee_charge` (`debitNoteId, originInvoiceId, monthOrdinal, factDate, latePaymentVersionId, rate, baseAmount`).

**Pago v2** (`payment`): `PaymentStatus` `PENDING, AUTHORIZED, APPROVED, REJECTED, REFUNDED, CHARGED_BACK, CANCELLED`; eventos `CASH_PAYMENT_REGISTERED`, `PENDING_*_CREATED`, `PAYMENT_APPROVED/REJECTED`, `*_REFUND_REGISTERED`, `CHARGEBACK_REGISTERED/REVERSED`, `BANK_TRANSFER_APPROVAL_REVOKED`. Medios: `CASH, BANK_TRANSFER, CARD, WALLET` (details como value objects). Pasarela: puerto `PaymentGateway` con adaptador por proveedor + `PaymentGatewayRegistry` por capacidades; Mercado Pago apagado hoy (D-226). Un comprobante de transferencia (`BankTransferReceipt`, legado) pasa la factura a `PAYMENT_UNDER_REVIEW` hasta que se aprueba o rechaza.

**Price / PriceVersion** (`pricing`): `Price` = oferta (carrera o curso) + `FeeType`; `PriceVersion` con estados `PROPOSED, SCHEDULED, EFFECTIVE, SUPERSEDED, REJECTED, WITHDRAWN, EXPIRED, CANCELLED`, vigencia `effectiveFrom ≥ hoy`, descuento de marketing opcional (precio final = base − marketing, D-240). Resolver siempre con `PriceReader` a la fecha de emisión.

**ConfigurationVersion** (`configuration`): mismos 8 estados que `PriceVersion`. Ámbitos (`ConfigurationScope`): `YEAR_TERMS, COHORT_ENTRY, LATE_PAYMENT, ISSUANCE, ALLOCATION, ANNUAL_UPFRONT, COURSE_TERMS, IRREGULAR_TERMS, COLLECTION_REMINDERS, BILLING_DASHBOARD_GOALS`, identificados por `ConfigurationTopic`. El administrativo propone, el director aprueba o publica directo (D-095, D-114); una propuesta abierta por tema (D-116). Cada scope tiene su `ConfigurationScopeHandler`; la vigencia de una cuota/recargo la fija la versión vigente al vencer (D-182, D-288).

**AuthorizationRequest**: `PENDING, APPROVED, REJECTED, WITHDRAWN, EXPIRED`; `operationType` + `operationPayload` (jsonb) + `requiredRole` (`DIRECTOR` o `DIRECTOR_OR_ADMINISTRATIVE`). Al aprobar se reanuda con `resumeAuthorizedOperation` y la validación corre de nuevo.

**Tablas principales:** `invoice(_line,_discount,_status_change), student_current_account, current_account_entry, payment(_status_change), payment_allocation, payment_receipt, credit_note(_line), late_fee_charge, price, price_revision, configuration_version(_status_change), authorization_request(_status_change), idempotency_record, processed_effect, event_publication, program_cohort, program_year_billing_template, payment_plan_option/selection`.

---

## 3. Patrones obligatorios

### 3.1 Dónde vive cada validación (exactamente cuatro lugares)
(a) constructor de Value Object (forma del valor) → 400; (b) **Policy** de un `PolicySet` por momento (reglas entre datos) → 400/409 con `violations[]`; (c) guarda de la **máquina de estados** → 409; (d) restricción de base (unique, CHECK, FK) → 409. Los casos de uso y servicios **solo orquestan**: cero `if`/`switch`/ternario de negocio y cero `throw` de excepciones de negocio fuera de (a)–(d) (`UseCaseBranchingTest` lo escanea).

### 3.2 Pipeline `BillingOperationPipeline`
Toda operación que cambia estado económico o configuración implementa `BillingOperation<C,R>` (`type()`, `contextType()`, `validationMoments()`, `publishedEventTypes()`, `requireValidContext(c)`, `processOperation(c)`, `domainEventsOf(c, r)`) y se ejecuta con `pipeline.runOperation(op, ctx)` (`@Transactional`):
1. **Validación**: `PolicySet` del momento (`evaluateAll` para pedidos de usuario, `evaluateUntilFirstDenial` para decisiones del motor); falla antes de persistir nada.
2. **Pre-procesamiento**: `PreProcessingHandler`s en orden (registrados por `OperationHandlerRegistry` según `BillingOperationType`): autorización (`RequiresAuthorization` → abre `AuthorizationRequest` y devuelve `AwaitingAuthorization(id)`; la operación NO se procesa), idempotencia (`ReplayStoredOutcome`), enriquecimiento.
3. **Procesamiento**: `processOperation`, atómico, con locks.
4. **Post**: `handleAfterProcessing` y `ApplicationEventPublisher.publishEvent` de los eventos de `domainEventsOf` **dentro de la misma transacción**; los efectos son `@ApplicationModuleListener` (async, tras commit, una publicación por listener en `event_publication`, entrega al menos una vez).

Momentos (`PolicySet` con nombre): `INVOICE_ISSUING, DRAFT_INVOICE_APPROVAL, PAYMENT_REGISTRATION, PAYMENT_ALLOCATION, CREDIT_NOTE_ISSUING, DEBIT_NOTE_ISSUING, INVOICE_CANCELLATION, PAYMENT_REVERSAL, REFUND, DISCOUNT_GRANTING, ANNUAL_UPFRONT_REQUEST, ENROLLMENT_ELIGIBILITY, YEAR_BILLING_CONFIGURATION(_FREEZE), LATE_PAYMENT_SETTINGS, BILLING_RUN_STEP, MONTHLY_INVOICE_RUN_ITEM_RETRY`. Un momento nuevo se agrega a esta lista en el PR que lo crea.

**Nueva regla** = clase `XxxPolicy` pura con `@PolicyRule(violationCodes = {...}, decisions = {"D-xxx"})` + una línea en la `<Sub>PolicySetsConfiguration` + test unitario con `@Tag("D-xxx")` + regenerar `docs/billing/policy-catalog.md` (`./mvnw test -Dtest=PolicyCatalogTest -Dpolicy-catalog.write=true`, se commitea). Policies: sin Spring, sin JPA, sin repositorios (`policiesArePure`).

### 3.3 Strategy de imputación
`account/domain/AccountCreditAllocationStrategy` (`planFullInvoiceAllocations(unallocatedCredit, openInvoices)`, `sortInAllocationOrder`) con la única implementación `OldestOverdueFirstAllocationStrategy` (orden: `dueDate`, documento antes que su nota, `issueDate`, `invoiceId`). Otras Strategy: `InvoiceDiscountCandidateStrategy` (beca/promoción/cohorte), `LateFeeCalculationStrategy`, `EnrollmentFeeDueDateStrategy`. Agregar caso = estrategia nueva registrada, no un `switch`.

### 3.4 Value Objects (`shared/domain`)
`Money` (moneda obligatoria, 2 decimales HALF_UP, admite negativos solo en cálculo), `NonNegativeMoney` (**todo monto persistido**, `CHECK >= 0` en la columna, D-171), `Percentage` (0..100), `MonetaryAdjustment`. Nunca `BigDecimal`/`Double` sueltos en entidades ni DTOs de plata/porcentaje (ArchUnit `noPrimitiveMoneyPercentOrGradeFields`); DTO con porcentaje: campo termina en `Percent`/`Rate`. Monedas distintas → `CurrencyMismatchException`; nunca se convierte (D-097).

### 3.5 Eventos y efectos idempotentes
Eventos en `billing/events` (API pública): records inmutables con ids y valores planos, **nunca entidades**; implementan `shared.event.DomainEvent` (`correlationId()`, `occurredAt()`); si el efecto debe ser único, `DeduplicableDomainEvent` (con `eventId()`). Listener tipo:
`@ApplicationModuleListener void xxx(Event e) { guard.runEffectOnce(e, "HandlerName", () -> ...); }` con `shared/event/ProcessedEffectGuard.runEffectOnce(event, handlerName, effect)` (insert en `processed_effect (event_id, handler_name)` con `on conflict do nothing`; si ya estaba, no repite). Quitar o renombrar un campo de un evento exige revisar publicaciones pendientes. Lo que mueve plata (pago, imputación, levantar suspensión) es **síncrono**; async solo para avisos, auditoría, AFIP (`asyncListenersInBillingOnlyForPostProcessing`).

### 3.6 Orden de locks (anti-deadlock)
1. **Cuenta primero**: `StudentCurrentAccountService.findOrOpenAndLockStudentCurrentAccount(studentId, currency)` o `lockStudentCurrentAccount(id)` (`PESSIMISTIC_WRITE` + `refresh`); todos los métodos `record*`/`consume*` exigen `Propagation.MANDATORY` y cuenta bloqueada (`requireLocked`).
2. **Después las facturas, por id ascendente**: `InvoiceRepository.findByIdForUpdate` / `InvoiceLockingService.lockInvoiceForUpdate`. Ejemplo: `RegisterPaymentService` ordena por `invoiceId` y llama `lockAccountsOfInvoicesInAscendingOrder` antes de bloquear facturas.
3. Con varias cuentas, bloquearlas también por id ascendente. Nunca invertir (factura → cuenta).
4. Idempotencia de pagos: `IdempotencyRecordRepository.findByIdLockingForUpdate`.

### 3.7 Idempotencia y duplicados
Primera defensa: la Policy (`ChargeKeyNotAlreadyUsedPolicy`, etc.). **Última defensa: índice único**. Cuando dos hilos emiten lo mismo, el perdedor cae en `DataIntegrityViolationException`; se recorre la cadena de causas buscando `SQLException` con `SQLState "23505"` y el nombre de la constraint (ver `InvoiceIssuingService.violatesChargeKeyUniqueness`, `LateFeeIssuer`) y se traduce a un resultado de dominio (`ALREADY_ISSUED`, 409), **nunca 500**. La emisión corre en su propia transacción (`TransactionTemplate`) para no envenenar la del llamador. El mismo evento entregado dos veces → `ProcessedEffectGuard`. Mismo `Idempotency-Key` → `ReplayStoredOutcome` o `IdempotencyKeyConflictException`.

### 3.8 Reglas ArchUnit que más muerden (`src/test/.../architecture/ArchitectureRules`)
`economicStateIsPersistedOnlyByOperations` (`save` de `Invoice`, `Payment`, `CreditNote`, `CurrentAccountEntry` solo desde clases que implementan `BillingOperation`), `invoicesAreCreatedOnlyByInvoiceFactory`, `invoicesAreIssuedOnlyByInvoiceIssuingService`, `invoicesAreCancelledOnlyThroughTheCancellationOperation`, `debitNotesAreIssuedOnlyThroughOperations`, `currentAccountIsWrittenOnlyThroughItsService`, `currentAccountEntriesAreAppendOnly`, `paymentAllocationsAreAppendOnly`, `statusFieldIsWrittenOnlyThroughItsTransitionTable`, `businessExceptionsAreThrownOnlyByPolicyEvaluation`, `useCasesDependOnlyOnPortsRepositoriesAndPolicies`, `subdomainsDoNotUseOtherSubdomainRepositories`, `everyPolicyDeclaresItsRule`, `policiesArePure`, `persistedBillingAmountsAreNonNegative`, `domainEventsCarryNoEntities`, `billingClassesLiveInTheirSubdomainFolders`, `sharedDoesNotDependOnFeatures`. `ModularityTest` (Modulith) compara con la línea base: violación nueva falla; una arreglada también hasta regenerar (`-DargLine=-Dmodulith.baseline.update=true`).

### 3.9 Excepciones y contrato HTTP
Una excepción de dominio por caso, con nombre descriptivo, que extiende una base de `shared.exception` (`BadRequest` 400, `Conflict` 409; cuerpo `{ "code": "NOMBRE_EN_SNAKE" }` derivado de la clase). El `code` es contrato con el front: no se cambia. Controllers llaman `*UseCase` (interfaz `VerbNounUseCase` + `VerbNounService` con `@UseCase`); colaboradores en `service/` sin `@UseCase`.

---

## 4. Invariantes (`BillingInvariantChecker`, consultan por SQL)

| # | Regla |
|---|---|
| I-01 | saldo de cuenta = Σ créditos − Σ débitos de sus movimientos |
| I-02 | saldo corrido de cada movimiento = anterior ± monto; secuencia contigua |
| I-03 | factura nunca imputada en parte ni más allá de su total |
| I-04 | factura `PAID` cubierta por imputaciones o notas (salvo total $0) |
| I-05 | a lo sumo una línea viva por `charge_key`; una matrícula por inscripción + plantilla + slot |
| I-06 | ningún monto negativo persistido (pagos, imputaciones, NC, precios, tablas V2) |
| I-07 | total = Σ renglones − Σ descuentos (HALF_UP por línea), ≥ 0 |
| I-08 | estado de cobro guardado = estado recalculado de importes/fechas/comprobantes |
| I-09 | total = pendiente + Σ imputaciones + Σ NC aplicadas (la deuda no desaparece sin documento) |
| I-10 | factura `PAYMENT_UNDER_REVIEW` nunca `OVERDUE` ni recibe recargo |
| I-11 | una nota de débito viva por origen y mes; no sobre ND ni cargo suelto; ni posterior a baja (congelado) ni anterior a habilitación |
| I-12 | no existen `PARTIALLY_PAID` ni `WAIVED` (factura ni historial) |
| I-13 | imputaciones, renglones, descuentos y cuenta en la moneda de su factura |
| I-14 | `dueDate >= issueDate` |
| I-15 | cuotas por inscripción y año ≤ configuradas; ninguna en enero/febrero |
| I-16 | inscripción `SUSPENDED` no recibe facturas nuevas del job |
| I-17 | cada cambio de estado tiene su fila de historial; el último coincide con el actual |
| I-18 | todo evento publicado llega a sus listeners (`IncompleteEventPublications` vacío al terminar) |
| I-19 | saldo de cuenta = crédito sin imputar − facturas pendientes; factura emitida con exactamente un débito (o $0 con uno) |

`assertAllBillingInvariantsHold()` agrupa los activos; se llama después de cada paso de un escenario temporal.

---

## 5. Cómo testear

Elegí por **pregunta de riesgo** (tabla completa en `docs/context/testing.md`): regla pura → JUnit con bordes; toca base → Testcontainers; plata → invariantes + `@Tag("D-xxx")`; fechas → `MutableClock` avanzando; invariante combinatorio → jqwik; duplicable → hilos reales; asíncrono → Awaitility por el **propio** `eventId`. Un test de regla crítica se ve fallar al menos una vez (romper el código a propósito).

| Pieza | Para qué / dónde |
|---|---|
| `config/AbstractIntegrationTest` | Base de integración: Postgres 16 Testcontainers singleton (`@Tag("integration")`, `@AutoConfigureMockMvc`), resetea el reloj tras cada test. No mockear la base. Sin `@Transactional` cuando el código usa `REQUIRES_NEW`, locks o hilos |
| `shared/time/MutableClock.INSTANCE` + `ApplicationTime` | `setDate/setDateTime/advance/reset`; todo código de negocio lee la hora por `ApplicationTime` (`today()`, `now()`, `currentMonth()`), nunca `LocalDate.now()`. JVM con `TZ=UTC`, negocio en `America/Argentina/Buenos_Aires` |
| `billing/support/BillingTestFixtures` | `invoice()` (builder fluido: `forProgramEnrollment`, `ofType`, `forPeriod`, `dueOn`, `withBaseAmount`, `pending/paid/overdue/inState`), `issueProgramMonthlyInstallment`, `issueCourseMonthlyInstallment`, `issueEnrollmentFee`, `markInvoiceAsOverdueOn`, `payInvoiceInFull` |
| `billing/support/PriceFixtures` | `persistPriceVersion(programId, courseId, feeType, description, money, effectiveFrom, createdById)` para tener precio vigente |
| `billing/invariant/BillingInvariantChecker` | `startingNow(jdbc)` (fija línea base para no heredar datos de otros tests) y `assertAllBillingInvariantsHold()`; un método por invariante |
| jqwik | Clases `*Properties` (surefire las corre; scope test). Una propiedad por invariante, semilla fija |
| `@Tag("D-xxx")` | Obligatorio en todo test de billing por cada decisión que verifica (clase o método); `@Tag("contradicts-D-xxx")` si afirma lo contrario de una decisión marcada `violada`. `BillingDecisionCoverageTest` falla si una decisión `implementada`/`parcial` del registro no tiene test con su tag |
| `BillingDecisionRegistryTest` | Parsea `docs/billing/decision-registry.md` (columnas ID, Área, Decisión, Estado, Configurable, Implementación, Caso de test; `\|` escapado). **Cuenta filas**: `registry.size()` hoy 256 (`BillingDecisionRegistryTest.java:38`); si agregás o quitás filas, actualizá ese número en el mismo PR. Las decisiones no se borran: se marcan `reemplazada por D-yyy` |
| `PolicyCatalogTest` | `docs/billing/policy-catalog.md` debe coincidir con las Policies, handlers y transiciones; regenerar y commitear |
| `StateTransitionTableTest` + test exhaustivo por máquina | tabla literal de **todos** los pares estado × evento (válidos e inválidos) con su fila de historial |
| Concurrencia | `ExecutorService` + `CountDownLatch`, hilos reales contra Postgres; afirmar una sola fila, perdedor con `ALREADY_ISSUED`/409, ninguna respuesta 500; probar también con la Policy desactivada para demostrar que el índice único responde |
| Escenarios temporales | integración que avanza día a día y ejecuta los jobs reales; invariantes después de cada paso; bordes: fin de mes, febrero bisiesto, 31 de diciembre, corrida a las 00:30 ART con `TZ=UTC`. Cada PR adjunta su matriz (línea de tiempo, jobs, resultado) |
| Karate / MockMvc | Contrato HTTP (status, JSON, `code`, roles) en Karate; MockMvc solo para concurrencia, rate limit, reloj, multipart |
| Surefire | `<includes>` explícitos: `*Test`, `*Tests`, `*IT`, `*Properties`. Una clase con otro sufijo no corre (`SurefireDiscoversEveryTestClassTest` lo detecta) |

Nombres de test en inglés, escenario + resultado en camelCase. Montos en `Money`/`NonNegativeMoney`, nunca `double`. Tabla `Dado/Cuando/Entonces` de la columna "Caso de test" del registro: sus datos aparecen literalmente en el test.

**PIT (mutation)**: solo local, umbral 90 % en dominio puro. Comando (desde `backend/`, con turno del semáforo): `./mvnw -P mutation test-compile org.pitest:pitest-maven:mutationCoverage`. `targetClasses` del perfil `mutation` en `backend/pom.xml`: `shared.domain.*`, `shared.domain.policy.*`, `shared.domain.statemachine.*`, `billing.operation.*`, `billing.{configuration,authorization,invoice,account,note,planning,collections,pricing}` en sus `domain/policy`, `invoice.policy.issuing.*`, `invoice.operation.InvoiceDiscountCalculator`, `planning.service.*`, `payment.{domain,policy,gateway}`, `reporting.domain`. Si agregás un paquete de dominio puro nuevo, sumalo a `targetClasses` **y** a la regex del job `local-tests-log` en `.github/workflows/ci.yml`. Los tests `@Tag("integration")` no entran en PIT. Mutantes equivalentes solo en `docs/billing/mutation-exclusions.md`, con clase, línea, operador y motivo; nunca se baja el umbral.

**Registro de pruebas locales**: si el PR toca código que PIT muta (regex del job `local-tests-log`: `shared/domain`, `billing/operation`, `*/domain` y `*/policy` de los subdominios listados, `planning/service`, `payment/gateway`, `pom.xml`, `MpWebhookSignatureVerifier`, `SdkMercadoPagoPaymentFetcher`), agregá una fila a `docs/testing/local-test-log.md` (fecha, PR, commit sobre el que corrió, área, herramienta, comando, resultado; la más reciente arriba; las corridas rojas también). Sin fila, el job falla.

**Semáforo de CI (obligatorio para TODA corrida Maven o vitest, también `-Dtest` y PIT; máximo 2 turnos):**
```bash
zsh ~/.claude/epica18/ci-slot.sh acquire <nombre-paquete>
# ... correr Maven / tests, agrupados en una sola corrida
zsh ~/.claude/epica18/ci-slot.sh release <nombre-paquete>   # SIEMPRE, también si falla
```
Mientras se programa: solo los tests del área tocada (`-Dtest=...`). La suite completa (`./mvnw clean verify`, front lint/build/test) la corre GitHub Actions en el PR (abrir en borrador mientras se itera). No dejar procesos Maven en segundo plano al reportar; nunca `pkill`/`killall`.

---

## 6. Convenciones

- **Idioma:** identificadores, endpoints, tests en inglés; textos al usuario final en castellano. Nombres con dominio explícito: clase con su dominio (`LateFeeDebitNoteIssuingOperation`), método acción + objeto (`allocateAccountCredit`, `requireValidContext`); prohibidos `issue`, `apply`, `process`, `evaluate`, `execute` sueltos y la palabra "ledger" en identificadores.
- **Cero comentarios y cero javadoc** en código nuevo (ni "por qué"). El razonamiento va en la conversación o el PR.
- **Alcance:** solo lo que dice tu documento de fase. Un bug de paso se reporta, no se arregla. Prohibido borrar, `@Disabled` o aflojar un test existente. No se quita ningún control de acceso. Sin refactors oportunistas. Contrato HTTP congelado salvo lo que declara la spec (si cambia, el front se adapta en el mismo PR).
- **Entidades:** `@Builder` + `@NoArgsConstructor` + `@AllArgsConstructor` en JPA, sin setters públicos de estado; updates parciales con `Optional.ofNullable(x).ifPresent(...)`; montos `NonNegativeMoney`; transiciones de estado solo por métodos del agregado que consultan la tabla.
- **Flyway** (`backend/src/main/resources/db/migration/V{N}__snake_case.sql`): `git fetch` y mirá el último número en `origin/develop` (hoy V109), `origin/master` y las **ramas/PRs abiertos** (al 12-oct la rama `refactor/fase-v2-09b2a-daily-late-fee` ya trae V110: tomar el siguiente libre y revalidar justo antes del PR). Solo hacia adelante, nunca se edita ni renombra una ya mergeada o aplicada. `ddl-auto=validate`: el schema se define en la migración (NOT NULL, unique, índices parciales, `CHECK >= 0`), con backfill de datos existentes y sin pérdida de precisión.
- **Rama y git:** `git fetch origin` y `git worktree add .claude/worktrees/<fase> -b refactor/fase-<id>-<nombre> origin/develop`; trabajar solo en tu worktree; nunca `develop`/`master`, nunca `git stash` sin etiqueta. Email de commit: `71539634+Gabriel030@users.noreply.github.com` (`git config user.email` en tu worktree). Cada commit termina con el trailer `Co-Authored-By` que indique tu entorno. **Un solo push por ronda** (cada push a un PR dispara Actions; WIP solo en PR borrador); merge de `origin/develop` una vez justo antes del PR y se revalida la migración (`gh pr update-branch` si basta). PR con `gh pr create --base develop` (borrador mientras iterás), cuerpo = reporte final del Protocolo. El merge lo hace el orquestador; vos no mergeás.
- **PR de billing:** decisiones D-xxx que toca, matriz D-xxx → `Clase#método`, escenarios temporales, invariantes activados, PIT si aplica, diff del catálogo si cambió una Policy/handler/transición, test de concurrencia por operación duplicable, tests antes → después.
- **Reportes de avance** al orquestador (`SendMessage` a `main`) con el formato del Protocolo. Corte duro a los 250k de contexto: handoff (qué está verde, qué falta, qué archivos) y frenar. Reportá enseguida si la spec contradice el código real.

---

## 7. Índice de decisiones vigentes más usadas

Reglas de lectura: ninguna decisión vigente puede violarse (código, refactor ni spec); la más nueva precisa o reemplaza la anterior (si dos chocan, vale la de número mayor salvo que diga lo contrario). Las dos marcadas "a confirmar" (D-337, D-352) se testean como caracterización `@Disabled("D-xxx a confirmar")`. Mora: D-330 a D-332 (tasa diaria) reemplazan la parte mensual de D-061; la implementación del recargo diario está en la rama `refactor/fase-v2-09b2a-daily-late-fee` y `develop` todavía tiene el calculador mensual simple (verificar el estado antes de tocar mora).

| ID | Tema | Regla (≤12 palabras) |
|---|---|---|
| D-009 | emisión | Matrícula idempotente por inscripción + año + número, índice único |
| D-021 | emisión | Cargo único sin importar qué disparador lo emita |
| D-035 | precios | Precio a la fecha de emisión; cada factura guarda su revisión |
| D-036 | emisión | Lo emitido no se toca: cambios rigen solo hacia adelante |
| D-057 | vencimiento | N días tras emisión; ninguna factura nace vencida |
| D-073 | descuentos | No se acumulan: se aplica solo el mayor |
| D-075 | descuentos | Líneas siempre positivas; total ≥ 0; descuento es objeto tipado |
| D-089 | imputación | Todo pago va primero a la factura más vencida |
| D-094 | reversión | Contracargo anula el pago (REVERSED); la deuda sigue existiendo |
| D-095 | configuración | Administrativo propone, director aprueba o publica directo |
| D-097 | moneda | ARS y USD conviven por oferta; nunca se convierte |
| D-099 | moneda | 2 decimales, HALF_UP por línea; total suma de líneas |
| D-111 | configuración | Vigencia hoy o futura; nunca retroactiva |
| D-127 | cancelación | Cancelar = nota de crédito por el total impago → `CANCELLED` |
| D-128 | imputación | Siempre a la más vencida, aunque el alumno quiera otra |
| D-130 | pago anual | Con beca vigente no se ofrece plan anual |
| D-134 | saldo a favor | A la más vencida; sin deuda, espera la próxima factura |
| D-136 | pagos | Factura se paga completa; no existe pago parcial |
| D-138 | pagos | Pago por el total exacto de facturas elegidas, en orden |
| D-139 | pagos | Dinero insuficiente queda como crédito; factura sigue impaga |
| D-140 | imputación | Nota de débito se paga completa, más vencida primero |
| D-142 | baja | La baja jamás cancela ni condona deuda; bloquea volver |
| D-144 | cuenta corriente | Cuenta por alumno y moneda; movimientos inmutables, monto > 0 |
| D-147 | baja | Suspensión por mora; baja al cierre del cuatrimestre |
| D-148 | mora | Recargo se congela al darse de baja |
| D-149 | mora | Nota de débito vence a 10 días y no genera recargo |
| D-150 | becas | Beca 100 %: factura $0 emitida y `PAID` automática |
| D-153 | pagos | Comprobante en revisión protege la factura de vencer |
| D-154 | pagos | Comprobante subido hasta vencimiento inclusive cuenta como a tiempo |
| D-159 | devoluciones | Baja deja saldo a favor; devolver exige director |
| D-165 | notas | Sin condonación: reducir deuda es NC aprobada por director |
| D-167 | notas | NC que deja la factura en cero la deja `PAID` |
| D-171 | dinero | Todo monto persistido es `NonNegativeMoney` con CHECK |
| D-178 | proceso | Efectos post-commit por registro de eventos de Modulith |
| D-182 | mora | Cada cuota conserva la regla de mora vigente al vencer |
| D-186 | mora | Comprobante tardío se permite pero el recargo corre igual |
| D-202 | cancelación | Cancelar por error: NC total impaga; libera la clave de cargo |
| D-207 | pagos | Cobro registra monto; imputación automática a la más vencida |
| D-214 | precios | Precio versionado por oferta + concepto (`Price`, `PriceVersion`) |
| D-226 | pasarelas | Pasarela online apagada; solo efectivo y transferencia |
| D-236 | baja | Pago anual anticipado no se devuelve ni acredita en la baja |
| D-238 | becas | Sin retroactivo: rige desde la próxima cuota a emitir |
| D-239 | mora | Recargo sin tope de meses ni de porcentaje |
| D-241 | suspensión | Suspende solo cuota impaga a fin de mes; recargo no suspende |
| D-243 | mora | Cuenta la fecha de subida del comprobante, no de aprobación |
| D-276 | precios | Sin precio no es gratis: $0 explícito omite la emisión |
| D-288 | mora | Configuración vigente al vencimiento original fija tasa y gracia |
| D-293 | mora | Recargo se congela en cualquier fin de inscripción |
| D-295 | descuentos | Gana el descuento que deja menor precio final |
| D-297 | mora | Recargo sobre precio final, no sobre lista (precisa D-151) |
| D-323 | descuentos | Desempate: mayor ahorro, tipo, prioridad, otorgada primero |
| D-330 | mora | Tasa diaria simple sobre precio final, sin tope |
| D-331 | mora | Gracia es tolerancia: pagando después se cobra desde el vencimiento |
| D-332 | mora | Una nota por cuota y mes; al pagar, nota final |

**Texto completo, fecha, fuente y caso de test de cada decisión:** buscá `| D-xxx ` en el [[Registro de decisiones de facturación]] (la fila entera es una línea) o en `docs/billing/decision-registry.md` del repo. Los D-xxx que no estén en esta tabla (matrícula D-010…D-032, avisos D-333…D-358, planificador D-049…D-056, años D-002…D-008) también se buscan por número.
