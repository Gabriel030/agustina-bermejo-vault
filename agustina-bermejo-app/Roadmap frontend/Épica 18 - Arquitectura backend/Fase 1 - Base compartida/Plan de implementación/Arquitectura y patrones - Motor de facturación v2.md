---
proyecto: agustina-bermejo-app
tipo: convención transversal
estado: diseñada
---

# Arquitectura y patrones — Motor de facturación v2

**Obligatorio para todas las fases V2** (V2-00 a V2-17) de la [[Propuesta - Motor de facturación v2]]. Cada documento de fase lo cita y declara qué parte de acá construye o usa; no lo repite. Pedido de Gabriel (6 de octubre de 2026): "patrones claros, escalables y que permitan leer fácilmente dónde se concentran las validaciones", y "el flujo principal de procesamiento de invoice tiene que tener un flujo de validaciones, un flujo de eventos pre procesamiento, el procesamiento en sí y eventos posteriores o efectos post procesamiento; acá mínimo tendremos todo lo que son autorizaciones y notificaciones".

Respeta `docs/context/backend.md` (package-by-feature + Use Case: interfaz `VerbNounUseCase` + `VerbNounService` anotado `@UseCase`, colaboradores en `service/`) y el glosario de la propuesta (§3: identificadores en inglés convencionales, sin jerga; métodos acción + objeto; prohibidos `issue`, `apply`, `process`, `evaluate` sueltos). Catálogo de patrones: skill `design-patterns`. Se complementa con [[Estrategia de pruebas - Motor de facturación v2]].

Código citado: `origin/develop` `b4fbe2d`, rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

---

## 1. Mapa de paquetes por subdominio

`billing` se parte en subdominios. Cada subdominio es un mini-feature con **la misma estructura interna fija**, así que quien busca "dónde está la regla X del pago" siempre mira `billing/payment/policy/`.

| Subdominio | Paquete | Contiene (glosario §3.2) | Fase que lo crea |
|---|---|---|---|
| Decisiones | `billing.decision` (solo en `src/test`) | lector del registro, `BillingDecisionCoverageTest` | V2-00a |
| Operación | `billing.operation` | `BillingOperationPipeline`, etapas, registro de handlers de pre | V2-00c |
| Eventos publicados | `billing.events` | eventos de dominio que billing publica hacia otros módulos: **API pública del módulo** (`@NamedInterface("events")` desde M0 de la Fase 3) | V2-00c (y cada fase que agrega un evento) |
| Configuración | `billing.configuration` | año lectivo, `LatePaymentSettings`, versiones (V2-06) | V2-00b |
| Autorización | `billing.authorization` | `AuthorizationRequest` y su aprobación | V2-03 |
| Factura | `billing.invoice` | `Invoice`, `InvoiceLine`, `InvoiceDiscount`, `InvoiceFactory`, máquinas de estado de documento y de cobro | V2-01 |
| Cuenta corriente | `billing.account` | `StudentCurrentAccount`, `CurrentAccountEntry`, `PaymentAllocation`, extracto | V2-01 / V2-03 |
| Notas | `billing.note` | `CreditNote`, `CreditNoteLine`, nota de débito del recargo, `Refund` | V2-03 |
| Pago | `billing.payment` | `Payment`, `BankTransferReceipt`, `Chargeback`, máquina de estado del pago | V2-04 |
| Pasarelas | `billing.payment.gateway` | puerto `PaymentGateway`, `PaymentGatewayRegistry`, `ManualPaymentGateway`, `mercadopago/`, `dlocal/` | V2-04 / V2-05 |
| Descuentos | `billing.discount` | `DiscountDefinition`, `StudentDiscount`, `InvoiceDiscountCalculator` | V2-07 |
| Pago anual | `billing.annualupfront` | pedido, plazo y factura `ANNUAL_UPFRONT` | V2-08 |
| Mora | `billing.collections` | vencimiento, `LateFee`, `EnrollmentPaymentStatus` | V2-09 |
| Planificación | `billing.planning` (existe) | planificadores como conjuntos de reglas | V2-10 |
| Corridas | `billing.run` | `NightlyBillingJob`, `BillingRun`, `MonthlyInvoiceIssuanceJob`, `MonthlyInvoiceRun`, `FailedInvoiceRetryJob` | V2-11a / V2-11b |

Estructura fija dentro de cada subdominio (se crean solo las carpetas que hagan falta, con estos nombres y no otros):

```
billing/<subdominio>/
  domain/        entidades, Value Objects propios, tabla de transiciones, eventos internos del subdominio
  policy/        Policies puras + <Subdominio>PolicySetsConfiguration (un PolicySet por momento)
  operation/     implementaciones de BillingOperation (la etapa "procesamiento") y sus handlers de pre/post
  usecase/       VerbNounUseCase + VerbNounService (@UseCase): solo orquestan
  service/       colaboradores compartidos (loaders de contexto, calculadoras, Strategy)
  repository/    Spring Data
  controller/    REST
  dto/           XxxRequest / XxxResponse
  exception/     XxxException sobre las bases de 18.2
```

```mermaid
flowchart LR
  subgraph shared
    VO[shared.domain: Money, Percentage, MonetaryAdjustment]
    POL[shared.domain.policy: Policy, PolicySet, PolicyRule]
    OUT[shared.event: DomainEvent + registro de eventos de Spring Modulith]
    EXC[shared.exception]
  end
  OP[billing.operation: pipeline] --> POL
  OP --> OUT
  subgraph billing
    CFG[configuration] --> OP
    INV[invoice] --> OP
    ACC[account] --> OP
    NOTE[note] --> OP
    PAY[payment] --> OP
    GW[payment.gateway] --> PAY
    DISC[discount] --> OP
    COL[collections] --> OP
    AUTH[authorization] --> OP
    RUN[run] --> INV
    RUN --> COL
  end
  INV -. "servicio o puerto, nunca su repository" .-> ACC
  PAY -. puerto .-> ACC
```

Regla de dependencia: un subdominio usa otro **por su servicio o su puerto**, nunca por su `repository` (ArchUnit §6, regla 3). `shared` no depende de ninguna feature (regla existente de 18.9).

**Diferencia con `backend.md`.** Hoy el repo usa `billing/usecase/<subdominio>/`. El mapa de arriba pone el subdominio primero. Se aplica a todo lo nuevo de V2 desde V2-00; lo existente se mueve con los renombres de V2-02; `backend.md` se actualiza en V2-00a. Decidido por Gabriel (D-173).

---

## 2. Dónde vive cada validación: exactamente cuatro lugares

| # | Lugar | Qué valida | Cómo falla | Ejemplo con decisión |
|---|---|---|---|---|
| (a) | **Constructor del Value Object** (y Bean Validation del DTO solo para presencia y formato del pedido HTTP) | forma e invariantes del valor, sin mirar otros objetos: monto con escala 2 y HALF_UP, monto persistido nunca negativo (`NonNegativeMoney`, D-171), moneda soportada, porcentaje en 0..100, ajuste no negativo | excepción del VO (`InvalidPercentageException`, `CurrencyMismatchException`, `NegativeAdjustmentAmountException`) → 400 | tasa de recargo 150 % → 400 (D-099; `shared/domain/Percentage.java:15-16`) |
| (b) | **Policy de negocio, agrupada en el `PolicySet` del momento** | reglas que relacionan varios datos o miran el estado del sistema | `PolicyEvaluation.throwIfDenied(...)` → 400/409 con `violations[]` | vigencia de la política de mora ayer → `RETROACTIVE_EFFECTIVE_DATE` (D-059); beca sobre matrícula → `SCHOLARSHIP_ONLY_FOR_MONTHLY_INSTALLMENTS` (D-157) |
| (c) | **Guarda de la máquina de estados** (tabla de transiciones declarativa, una por agregado) | si un evento es válido en el estado actual | `IllegalInvoicePaymentStatusTransitionException` (y equivalentes) → 409 | pagar una factura `CANCELLED`; `PAYMENT_UNDER_REVIEW` → `OVERDUE` prohibido (D-153) |
| (d) | **Restricción de base de datos** | última barrera: unicidad, `CHECK` de rango, FK | `DataIntegrityViolationException` → 409 (handler existente) | una sola factura por inscripción + concepto + período (`charge_key` único, D-009/D-021); `amount >= 0` |

**Los casos de uso y servicios solo orquestan**: cargan el contexto, llaman al pipeline (§4) o al `PolicySet`, y devuelven. **Cero `if` de negocio y cero `throw` de excepciones de negocio** fuera de (a)–(d). Un `if` en un use case que decide algo del negocio es una Policy que falta.

**Momentos** (cada uno es un `PolicySet` con nombre, declarado en la `<Subdominio>PolicySetsConfiguration` de su subdominio, en orden): `INVOICE_ISSUING`, `DRAFT_INVOICE_APPROVAL`, `PAYMENT_REGISTRATION`, `PAYMENT_ALLOCATION`, `CREDIT_NOTE_ISSUING`, `DEBIT_NOTE_ISSUING`, `INVOICE_CANCELLATION`, `PAYMENT_REVERSAL`, `REFUND`, `DISCOUNT_GRANTING`, `ANNUAL_UPFRONT_REQUEST`, `ENROLLMENT_ELIGIBILITY`, `YEAR_BILLING_CONFIGURATION`, `YEAR_BILLING_CONFIGURATION_FREEZE`, `LATE_PAYMENT_SETTINGS`, `BILLING_RUN_STEP`, `MONTHLY_INVOICE_RUN_ITEM_RETRY`. Un momento nuevo se agrega a esta lista en el PR que lo crea.

Cada `PolicySet` se evalúa con uno de dos modos (ya existen en `shared/domain/policy/PolicySet.java:17-31`): `evaluateUntilFirstDenial` para decisiones del motor (emitir o no emitir, con un motivo auditable) y `evaluateAll` para pedidos de un usuario (configuración, notas, pagos), que devuelven todas las causas juntas (D-096).

---

## 3. Patrones por pieza

Formato: qué pieza, por qué este patrón y no otro, y **cómo se agrega un caso nuevo**.

| Pieza | Patrón | Por qué este y no otro | Cómo escala |
|---|---|---|---|
| Reglas de negocio | **Specification / Policy + Composite** (`PolicySet` por momento) | cada regla nombrada, pura, testeable aislada, con un código estable que comparten log, respuesta y front; el orden vive en un solo lugar. Alternativa descartada: Chain of Responsibility puro, porque mezcla "decidir" con "pasar al siguiente" y no permite juntar todas las causas | nueva regla = clase `XxxPolicy` con `@PolicyRule` + una línea en el `PolicySet` del momento + test unitario con `@Tag("D-xxx")`; el catálogo se regenera |
| `Invoice` (documento y cobro), `Payment`, `EnrollmentPaymentStatus`, corridas | **Aggregate + State con tabla de transiciones declarativa** (`StateTransitionTable<S, E>`: estado origen × evento → estado destino, en un solo lugar por agregado) | el estado solo cambia por eventos con nombre, con historial; el test exhaustivo estado × evento sale de la tabla. Alternativa descartada: una clase por estado (patrón State clásico), que con JPA obliga a mapear el estado como objeto y no aporta nada a tablas de 5 a 9 estados | nuevo estado o evento = fila nueva en la tabla; el test de cobertura de transiciones ([[Estrategia de pruebas - Motor de facturación v2]] §3) falla hasta que el caso tenga test |
| Creación de facturas por tipo | **Factory** (`InvoiceFactory`, un método por `InvoiceType`: `createMonthlyInstallmentInvoice`, `createEnrollmentFeeInvoice`, `createLateFeeDebitNote`…) | una factura nace válida (renglones, total ≥ 0, `charge_key`) en un único lugar; lo exige ArchUnit. Alternativa descartada: Builder público, que permite construir facturas incompletas desde cualquier lado | nuevo tipo de factura = valor de `InvoiceType` + método de la fábrica + `PolicySet` de emisión si tiene reglas propias |
| Cálculo de descuentos | **Strategy** (`InvoiceDiscountCalculator` con una estrategia por `DiscountType`: beca, promoción, cohorte, pago anual, manual) | cada tipo calcula distinto; "solo el mayor" por tipo de factura (D-129) es una regla aparte sobre los resultados. Alternativa descartada: `switch` por tipo | nuevo tipo de descuento = estrategia nueva registrada por tipo |
| Cálculo del recargo | **Strategy** (`LateFeeCalculationStrategy`; hoy una sola: `DailySimpleLateFeeCalculator`, tasa diaria simple sobre el precio final de la línea por día cobrado, sin tope, D-297/D-330) | la fórmula se cambia en un solo lugar sin tocar la corrida ni el paso nocturno | nueva fórmula = estrategia nueva y cambiar el bean en `CollectionsPolicySetsConfiguration` (no es un valor de la configuración versionada) |
| Pasarelas de pago | **Adapter + Registry** (puerto `PaymentGateway`, `PaymentGatewayRegistry` por código de pasarela y capacidades) | lo específico de Mercado Pago o dLocal queda en su adaptador; el resto del motor ve un `Payment` | nueva pasarela = nuevo adaptador + alta en el registro, sin tocar el resto |
| Cuenta corriente | **Registro de solo agregado** (`CurrentAccountEntry` inmutable, débito o crédito con monto positivo; saldo = Σ créditos − Σ débitos; lock por cuenta) | nada se edita ni se borra: una corrección es otro movimiento (D-144, D-165). Se evita la palabra "ledger" en identificadores (regla de jerga del glosario) | nuevo hecho económico = nuevo `CurrentAccountEntryType` |
| Operaciones que cambian el estado económico | **Pipeline / Template Method** (`BillingOperationPipeline`) + **Chain of Responsibility** en pre y post | el esqueleto de cuatro etapas no se puede alterar desde un caso de uso; las autorizaciones y los efectos son eslabones registrables (§4) | nueva autorización o nuevo efecto = handler registrado en la etapa de esa operación |
| Proceso nocturno y emisión mensual | **Template Method** (`AbstractBillingRunStep` con `processStudentItem`) | todos los pasos comparten registro por alumno, aislamiento de fallos y reintento | nuevo paso = subclase + lugar en el orden de `NightlyBillingJob` |
| Efectos después del commit | **Domain Events + Transactional Outbox sobre el registro persistente de eventos de Spring Modulith** (D-178; sin broker externo) | la publicación se guarda en `event_publication` en la misma transacción; un fallo de notificación no revierte el cobro, la publicación queda incompleta y se reintenta | nuevo efecto = un `@ApplicationModuleListener` idempotente para el evento |
| Valores | **Value Objects** (`Money`, `Percentage`, `MonetaryAdjustment` de 18.1; `NonNegativeMoney` de V2-00a para todo monto persistido, D-171) | la forma del valor se valida una vez, en el constructor | nuevo concepto con invariantes propias = VO nuevo en `shared.domain` o en el `domain/` del subdominio |

---

## 4. Pipeline de operación de facturación

Toda operación que cambia el estado económico (o la configuración que lo determina) pasa por el **mismo esqueleto de cuatro etapas**, en este orden, sin excepciones:

| Etapa | Qué hace | Transacción | Si falla |
|---|---|---|---|
| 1. **Validación** | `PolicySet` del momento con `evaluateAll` | sí (lectura) | 400/409 con `violations[]`; nada se persiste |
| 2. **Pre-procesamiento** | handlers ordenados: **autorización** (¿esta operación necesita aprobación y la tiene?) y **enriquecimiento** (precio vigente, descuento ganador, "cuota N de M", fecha de pago aplicable) | la misma que el procesamiento | autorización faltante → se crea una `AuthorizationRequest` `PENDING` y la operación **no se procesa**; error de enriquecimiento → se revierte todo |
| 3. **Procesamiento** | `processOperation`: transición de estado (§2 c), persistencia y movimiento en la cuenta corriente, atómico, con lock por cuenta (`StudentCurrentAccount` `PESSIMISTIC_WRITE`) | una sola | se revierte todo |
| 4. **Post-procesamiento** | eventos de dominio publicados con `ApplicationEventPublisher` **en la misma transacción**; el **registro persistente de eventos de Spring Modulith** (Event Publication Registry, D-178) guarda una publicación por listener en `event_publication` dentro de esa transacción; los listeners `@ApplicationModuleListener` corren **después del commit**, async, cada uno en su transacción: notificaciones (alumno, administrativo, director, por el paquete `notification` existente, `notification/DomainNotificationEvent.java`), auditoría, a futuro factura electrónica AFIP (Épica 20) | fuera de la transacción de la operación (`REQUIRES_NEW` por listener) | **no revierte** el procesamiento; la publicación de ese listener queda incompleta y se reentrega (al reiniciar y con `EventPublicationResubmissionJob`); entrega al menos una vez → listeners idempotentes |

```java
@Component
public class BillingOperationPipeline {
    @Transactional
    public <C, R> BillingOperationOutcome<R> runOperation(BillingOperation<C, R> operation, C context) { ... }
}

public interface PreProcessingHandler<C> {
    PreProcessingResult handleBeforeProcessing(BillingOperationType type, C context);
}

@Component
class CreditNoteIssuedNotificationListener {
    @ApplicationModuleListener
    void notifyCreditNoteIssued(CreditNoteIssuedEvent event) { ... }
}
```

Los handlers de pre de cada operación se declaran **en orden** en la `<Subdominio>OperationHandlersConfiguration` del subdominio (mismo criterio que los `PolicySet`), y `OperationHandlerRegistry` los entrega por `BillingOperationType`. Los efectos de post son **listeners del evento**, no eslabones del pipeline: cada uno tiene su propia publicación en el registro, así que si uno falla se reintenta solo, sin repetir los que ya terminaron; si dos efectos necesitan orden, el primero publica un evento que escucha el segundo. El caso de uso solo arma el contexto y llama a `runOperation`: agregar una autorización o un efecto **no toca el caso de uso**.

**Eventos de dominio como API pública del módulo billing.** Los eventos que salen de billing (`InvoiceIssuedEvent`, `CreditNoteIssuedEvent`, `PaymentRegisteredEvent`, `AuthorizationRequestedEvent`, …) viven en `billing/events/`, que es la interfaz nombrada `events` del módulo (Spring Modulith `@NamedInterface("events")`, declarada en M0 de la Fase 3). Son records inmutables con **ids y valores planos, nunca entidades JPA** (se serializan con Jackson en `event_publication`), implementan `shared.event.DomainEvent` (`correlationId()`, `occurredAt()`) y su forma es un contrato: agregar un campo es compatible, quitar o renombrar uno exige revisar las publicaciones pendientes en la tabla. Otro módulo (notification, announcement, a futuro la factura electrónica) depende solo de ese paquete, nunca del `domain/` del subdominio. Los eventos que solo se usan dentro de un subdominio pueden quedarse en su `domain/`.

**Detalle operativo del registro** (versión 1.4.13 para Spring Boot 3.5, starter `spring-modulith-starter-jdbc`, tabla `event_publication` creada por Flyway V90, `completion-mode=delete`, reintento al reiniciar y job de reenvío con ShedLock, límites de la 1.4): [[Fase V2-00 - Registro de decisiones y validaciones de configuración]], sección "Pipeline y registro de eventos".

### 4.1 `AuthorizationRequest`

Nombre convencional y del dominio (término del glosario "pedido de autorización → `AuthorizationRequest`", D-177).

| Campo | Qué es |
|---|---|
| `operationType` | `BillingOperationType` que espera aprobación |
| `operationPayload` | `jsonb` con el contexto serializado para reanudar |
| `requiredRole` | quién puede aprobar (`DIRECTOR`, o `DIRECTOR`/`ADMINISTRATIVO`) |
| `status` | `PENDING`, `APPROVED`, `REJECTED`, `WITHDRAWN` (retirado por quien lo pidió), con su propia tabla de transiciones e historial |
| `requestedBy`/`requestedAt`, `decidedBy`/`decidedAt`, `decisionReason` | auditoría |

Reanudación: `ApproveAuthorizationRequestUseCase` marca `APPROVED` y vuelve a llamar a `runOperation` con el mismo contexto y la aprobación adjunta. **La validación corre de nuevo**: si entre el pedido y la aprobación el estado cambió (por ejemplo la factura se pagó), la operación se rechaza con sus violaciones y el pedido queda `APPROVED` con resultado "rechazado al reanudar". El handler de autorización ve la aprobación y deja pasar.

Ámbitos conocidos: nota de crédito que reduce deuda (D-165, director), devolución (D-159, director), aprobación en lote de borradores en modo `REVIEW` (§9.5 de la propuesta, director o administrativo). La propuesta de cambios de configuración del administrativo (D-095) también es un ámbito de este mecanismo, en lugar del modelo de propuestas aparte de 18.14 (D-176): una sola bandeja del director y un solo flujo testeado. Lo implementa V2-06.

### 4.2 Secuencia: nota de crédito con autorización del director

```mermaid
sequenceDiagram
  actor Adm as Administrativo
  participant UC as IssueCreditNoteService
  participant P as BillingOperationPipeline
  participant PS as PolicySet CREDIT_NOTE_ISSUING
  participant AH as DirectorAuthorizationHandler
  participant AR as AuthorizationRequest
  participant OP as CreditNoteIssuingOperation
  participant OB as event_publication
  participant L as @ApplicationModuleListener (async)
  participant N as NotificationDispatcher
  actor Dir as Director

  Adm->>UC: emitir NC por beca retroactiva
  UC->>P: runOperation(op, context)
  P->>PS: evaluateAll(context)
  PS-->>P: sin violaciones
  P->>AH: handleBeforeProcessing
  AH->>AR: crear PENDING (requiredRole DIRECTOR)
  AH-->>P: requiere autorización
  P->>OB: AuthorizationRequestedEvent (misma transacción)
  P-->>UC: AwaitingAuthorization(id)
  UC-->>Adm: 202 { authorizationRequestId }
  OB-->>L: después del commit, entrega AuthorizationRequestedEvent
  L->>N: notificar a directores
  L->>OB: publicación completada
  Dir->>P: aprobar pedido (ApproveAuthorizationRequestService → runOperation)
  P->>PS: evaluateAll(context) de nuevo
  P->>AH: ve la aprobación, deja pasar
  P->>OP: processOperation: NC + movimiento CREDIT en la cuenta + transición de la factura
  P->>OB: CreditNoteIssuedEvent (misma transacción)
  OB-->>L: después del commit, entrega CreditNoteIssuedEvent
  L->>N: notificar al alumno y al administrativo
  L->>OB: publicación completada (si falla, queda incompleta y se reentrega)
```

### 4.3 Operación → validaciones → autorizaciones → procesamiento → eventos

| Operación (`BillingOperationType`) | Validaciones (momento) | Pre: autorización / enriquecimiento | Procesamiento | Post: eventos → efectos | Fase |
|---|---|---|---|---|---|
| `UPDATE_YEAR_BILLING_CONFIGURATION`, `CREATE_PROGRAM_YEAR_BILLING_TEMPLATE` | `YEAR_BILLING_CONFIGURATION` (+ `_FREEZE` en el update) | — (V2-06: propuesta del administrativo, D-095) | guardar plantilla con lock | `YearBillingConfiguredEvent` → emitir lo pendiente (D-026) | V2-00c |
| `CREATE_LATE_PAYMENT_SETTINGS` | `LATE_PAYMENT_SETTINGS` | — (V2-06) | guardar | `LatePaymentSettingsCreatedEvent` → notificar a dirección y administración | V2-00c |
| `ISSUE_INVOICE` | `INVOICE_ISSUING` | modo `REVIEW` → borrador en lote / precio vigente, descuento ganador, cuota N de M | factura + renglones + movimiento `DEBIT` | `InvoiceIssuedEvent` → notificar al alumno; AFIP (Épica 20) | V2-02 |
| `APPROVE_DRAFT_INVOICES` | `DRAFT_INVOICE_APPROVAL` | director o administrativo | `DRAFT` → `ISSUED` en lote | `InvoiceIssuedEvent` por factura | V2-11b |
| `REGISTER_PAYMENT` | `PAYMENT_REGISTRATION` | — / fecha aplicable del pago (D-154) | `Payment` + movimiento `CREDIT` + imputación | `PaymentApprovedEvent` → notificar; anular recargos posteriores (P17) | V2-04 |
| `ALLOCATE_ACCOUNT_CREDIT` | `PAYMENT_ALLOCATION` | — / orden de la más vencida (D-128, D-140) | `PaymentAllocation` documento completo por documento (D-138, D-139) | `InvoicePaidEvent` → notificar; levantar suspensión si corresponde | V2-03 |
| `ISSUE_CREDIT_NOTE` | `CREDIT_NOTE_ISSUING` | **director** (D-165) | NC + movimiento `CREDIT` + transición (`PAID` si queda en 0, D-167) | `CreditNoteIssuedEvent` → notificar | V2-03 |
| `CANCEL_INVOICE` | `INVOICE_CANCELLATION` | **director** (es una NC total, D-127) | NC total → `CANCELLED` | `InvoiceCancelledEvent` → notificar | V2-03 |
| `ISSUE_LATE_FEE_DEBIT_NOTE` | `DEBIT_NOTE_ISSUING` | — / mes de atraso, base el precio final de la línea (D-297), sin tope (D-239) | nota de débito + movimiento `DEBIT` | `LateFeeIssuedEvent` → notificar al alumno | V2-09 |
| `REVERSE_PAYMENT` | `PAYMENT_REVERSAL` | — (lo dispara la pasarela) | `CHARGED_BACK` + movimiento `DEBIT` + factura vuelve a impaga | `PaymentChargedBackEvent` → notificar a administración y al alumno | V2-04 |
| `ISSUE_REFUND` | `REFUND` | **director** (D-159) | `Refund` + movimiento `DEBIT` sobre saldo a favor | `RefundIssuedEvent` → notificar | V2-04 |
| `GRANT_STUDENT_DISCOUNT` | `DISCOUNT_GRANTING` | según ámbito (V2-06/V2-07) | `StudentDiscount` | `StudentDiscountGrantedEvent` → notificar | V2-07 |
| `REQUEST_ANNUAL_UPFRONT` | `ANNUAL_UPFRONT_REQUEST` | — / precio y descuento anual | factura `ANNUAL_UPFRONT` en `AWAITING_PAYMENT` | `AnnualUpfrontRequestedEvent` → notificar plazo de 48 h | V2-08 |

Las corridas (`NightlyBillingJob`, `MonthlyInvoiceIssuanceJob`) no son operaciones: **llaman** a operaciones (`ISSUE_INVOICE`, `ISSUE_LATE_FEE_DEBIT_NOTE`…) por alumno, así que todo efecto económico de un job también pasa por el pipeline.

---

## 5. Tests por etapa

| Qué | Cómo | Dónde se exige |
|---|---|---|
| Validación | test unitario por Policy (tabla de casos y bordes) + test del `PolicySet` del momento (orden y conjunto completo) | cada fase |
| Pre-procesamiento | test unitario por handler; integración: autorización pendiente → no hay cambios de estado ni movimientos ni eventos de procesamiento | V2-00c (contrato), V2-03 (primer handler real) |
| Procesamiento | integración con Testcontainers; atomicidad (fallo a mitad → nada persistido); lock concurrente por cuenta con hilos reales | cada operación |
| Post-procesamiento | integración: rechazo o rollback → 0 filas en `event_publication`; listener que falla → el procesamiento queda, la publicación queda incompleta, se reentrega y se completa; entrega duplicada → efecto único; con `Scenario` de `spring-modulith-starter-test` (`stimulate(...).andWaitForStateChange(...)`) o Awaitility para esperar al listener async | V2-00c y cada listener nuevo |
| Pipeline completo | integración extremo a extremo por operación (validación → … → notificación), incluida la secuencia de §4.2 | la fase de cada operación |

Detalle de la matriz por categoría y de las puertas de calidad en [[Estrategia de pruebas - Motor de facturación v2]].

---

## 6. Enforcement automático (ArchUnit y escaneo de fuentes)

Reglas en `ArchitectureRules` (`backend/src/test/java/com/red_escuela/backend/architecture/`), **no congeladas**, aplicadas a los paquetes V2 (constante `V2_BILLING_PACKAGES`, que cada fase amplía). Cada una con su test de fixture que demuestra que detecta la violación.

| # | Regla | Qué garantiza | Desde |
|---|---|---|---|
| 1 | `businessExceptionsAreThrownOnlyByPolicyEvaluation`: subclases de `BadRequestException`/`ConflictException` solo se construyen en `..policy..`, `..domain..` (máquinas de estado, VOs) y `shared.domain.policy` | ningún `throw` de negocio en casos de uso ni servicios | V2-00a |
| 2 | `useCasesDependOnlyOnPortsRepositoriesAndPolicies` | los casos de uso solo orquestan | V2-00a |
| 3 | `subdomainsDoNotUseOtherSubdomainRepositories` | un subdominio va por el servicio o puerto del otro | V2-00a |
| 4 | `billingV2EntitiesHaveNoPublicSetters` | el estado cambia por métodos con nombre del agregado | V2-00a |
| 4b | `persistedBillingAmountsAreNonNegative`: entidades V2 sin campos `Money`, solo `NonNegativeMoney` | montos persistidos nunca negativos (D-171) | V2-00a |
| 5 | `everyPolicyDeclaresItsRule` (`@PolicyRule`) | el catálogo sabe código y decisión de cada regla | V2-00a |
| 6 | `policiesArePure` (existe en `ArchitectureRules.java:105`, se extiende) | Policies sin Spring, JPA ni repositorios | V2-00a |
| 7 | `academicStructureDoesNotDependOnBilling` | puerto `TermScheduleChangeValidator` | V2-00a |
| 8 | `UseCaseBranchingTest` (escaneo de fuentes, no ArchUnit): los `*Service` anotados `@UseCase` de paquetes V2 no contienen `if (`, `switch`, ni operador ternario | "cero `if` de negocio" verificable | V2-00a |
| 9 | `invoicesAreCreatedOnlyByInvoiceFactory` (reemplaza `invoicesAreIssuedOnlyByChargeIssuer`, `ArchitectureRules.java:89`) | toda factura nace en la fábrica | V2-01 |
| 10 | `statusChangesOnlyThroughTransitionTables`: los campos de estado de agregados V2 solo se escriben dentro de su clase, desde el método que consulta la tabla | guarda (c) única | V2-01 |
| 11 | `currentAccountEntriesAreAppendOnly`: `CurrentAccountEntry` sin setters ni métodos de mutación; su repositorio no declara `delete*` ni `@Modifying` | cuenta corriente inmutable | V2-01 |
| 12 | `economicStateIsPersistedOnlyByOperations`: `save` de `Invoice`, `Payment`, `CreditNote`, `CurrentAccountEntry` solo desde clases que implementan `BillingOperation` (y los jobs de V2-11 vía operaciones) | todo pasa por el pipeline | V2-01 |
| 13 | `gatewaySpecificCodeStaysInItsAdapter`: `com.mercadopago..` solo en `billing.payment.gateway.mercadopago..` | Adapter real | V2-04 |
| 14 | `domainEventsCarryNoEntities`: ningún `DomainEvent` (ni evento escuchado con `@TransactionalEventListener`) tiene campos de tipo `@Entity` | el registro puede serializar el evento y el consumidor no depende del modelo interno | V2-00c |
| 15 | `asyncListenersInBillingOnlyForPostProcessing`: en `billing..`, `@ApplicationModuleListener`/`@Async` solo en listeners de post; pagos, imputación y levantamiento de suspensión, síncronos (reemplaza la regla 8 de M1, a confirmar por Gabriel) | lo que mueve plata en el momento no queda con consistencia eventual | V2-00c |

---

## 7. Documentación viva: el catálogo de validaciones

`docs/billing/policy-catalog.md` lo **genera un test** (`PolicyCatalogTest`, V2-00a) a partir del código y la CI falla si el archivo versionado no coincide. Así, "dónde se concentran las validaciones" se lee en un solo archivo y nunca está desactualizado. Contenido:

1. **Por momento**: orden, Policy, códigos de violación y decisiones (`@PolicyRule`), modo de evaluación.
2. **Por operación** (desde V2-00c): validaciones (momento), handlers de pre en orden, procesamiento, eventos que publica y los `@ApplicationModuleListener` de cada evento.
3. **Por máquina de estados** (desde V2-01): tabla estado × evento → destino, generada desde `StateTransitionTable`.

Para regenerarlo: `./mvnw test -Dtest=PolicyCatalogTest -Dpolicy-catalog.write=true` y commitear el archivo en el mismo PR.

---

## 8. Qué construye cada fase de esta arquitectura

| Fase | Construye |
|---|---|
| V2-00a | `@PolicyRule`, `PolicySet.named`, reglas 1–8, catálogo (sección 1), `backend.md` actualizado |
| V2-00b | `billing.configuration` con sus `PolicySet` y `violations[]` |
| V2-00c | `billing.operation` (pipeline, registro de handlers de pre, contrato de autorización), registro de eventos de Spring Modulith (`shared.event`, executor, V90, job de reenvío, métricas), `billing.events`, reglas 14–15, catálogo (sección 2) |
| V2-01 | `StateTransitionTable`, `InvoiceFactory`, cuenta corriente, reglas 9–12, catálogo (sección 3) |
| V2-03 | `AuthorizationRequest` completo con su primer handler (nota de crédito del director) |
| V2-04 | puerto de pasarelas, regla 13 |
| resto | cada fase agrega sus momentos, operaciones, handlers y máquinas siguiendo este documento |

## Decisiones (2026-10-06)

- Subdominio primero en los paquetes de billing; `backend.md` se actualiza en V2-00a (D-173, Gabriel).
- Propuestas de configuración (D-095) vía `AuthorizationRequest` (D-176) y término del glosario "pedido de autorización → `AuthorizationRequest`" (D-177): decisiones técnicas del orquestador, no preguntadas.

## Decisiones (2026-10-07)

- La etapa 4 (post-procesamiento) usa el **registro persistente de eventos de Spring Modulith**, no un Outbox propio (D-178, Gabriel: "dale me parece bien tu propuesta"). Salen `shared.outbox`, `OutboxEventHandler`, `OutboxEventRelayJob` y la tabla `outbox_event`.
- Los eventos de dominio que billing publica son la API pública del módulo (`billing.events`).
