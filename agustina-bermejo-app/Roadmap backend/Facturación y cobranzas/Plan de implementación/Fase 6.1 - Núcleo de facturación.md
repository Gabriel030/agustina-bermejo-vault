---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.1
estado: implementado (verificado contra código 2026-09-04)
---

# Fase 6.1 — Núcleo de facturación

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

Depende de [[Fase 6.0 - Baja del sistema viejo]] (el `Invoice` viejo ya no
existe). Define el corazón del módulo: cómo se versiona un precio, cómo un
alumno elige un plan de cuotas, y cómo nace cada `Invoice` individual —
**sin** pagos, mora, becas, promociones, notas de crédito, ARCA ni Mercado
Pago todavía (fases siguientes). Al terminar esta fase, el sistema puede
generar el plan completo de cuotas de un alumno y mostrarlo, pero no hay forma
de pagarlas.

> **Reconciliación 2026-09-04** (auditoría código vs. spec, post-implementación):
> - `FeeType.TUITION` y `ProgramYearBillingTemplate.tuitionInvoicesCount`
>   (columna `tuition_invoices_count`) se renombraron a `FeeType.RECURRING_FEE`
>   y `recurringFeeInvoicesCount`/`recurring_fee_invoices_count` — el nombre
>   original generaba confusión sobre qué representaba. Migración dedicada:
>   `V45__rename_tuition_to_recurring_fee.sql`. Este documento ya está
>   actualizado con el nombre nuevo en todo el texto.
> - Las columnas `promotion_benefit_id` (en `InvoiceAdjustment`) y
>   `subscription_id` (en `Invoice`/`PaymentPlanOption`/`PaymentPlanSelection`)
>   que esta spec pedía crear "ya en esta fase" **no se agregaron** — se aplicó
>   el mismo criterio que ya usa el código para otras FK contra tablas que
>   todavía no existen (`Invoice.java`, comentario de cabecera): agregar una
>   columna que apunta a una tabla inexistente y queda permanentemente en null
>   hasta la fase que la usa es exactamente el tipo de columna especulativa que
>   este proyecto evita. Se agregan en Fase 6.5 (`PromotionBenefit`) y 6.10
>   (`Subscription`) junto con la entidad correspondiente, no antes.
> - `PaymentReceipt`/`PaymentAllocation`/`PaymentReceiptService` YA EXISTEN en
>   el código, pero son un puente temporal de Épica 7 Fase 3 (autoservicio de
>   inscripción con pago), explícitamente comentados como tal en el código
>   (`"Fase 6.2 (Pagos y allocations) replaces this with the real design"`) —
>   no son un adelanto de alcance de Fase 6.2. `PaymentReceiptService.aprobar()`
>   hoy hace un bypass directo de `Invoice.status = PAID` sin pasar por
>   `Payment`/`PaymentAllocation` reales; **Fase 6.2 tiene que reemplazar por
>   completo esa implementación**, no extenderla — ver la nota de esa fase.
>
> **Auditoría 2026-09-04 (segunda pasada, agente dedicado) — hallazgo corregido**:
> `ProgramEnrollmentBillingScheduler.generarMatricula` creaba la `Invoice` de
> matrícula vía `InvoiceFactory.crearParaCarrera` (`REQUIRES_NEW`) — esa Invoice
> quedaba commiteada en su propia transacción, ya cerrada, antes de que el resto
> de `generarMatricula` (aplicar el 50% de cohorte SECOND) terminara. Si algo
> fallaba después, quedaba una Invoice de matrícula huérfana (sin
> `PaymentPlanSelection` y, para cohorte SECOND, sin el descuento, de forma
> permanente). Fix: `InvoiceFactory.crearParaCarreraAtomica` (REQUIRED, sin el
> catch-and-swallow idempotente), atada a la misma transacción que el resto de
> `generarMatricula` — test de regresión en `ProgramEnrollmentBillingSchedulerTest`
> (usa `TransactionTemplate` para simular una falla real después de crear la
> Invoice y confirma que no queda huérfana). También se agregó
> `Invoice.registerPayment(...)` (faltaba, aunque el comentario de cabecera de
> `Invoice.java` ya lo prometía) y se cerró un gap: `PaymentPlanOption` con
> ventana UPFRONT mal configurada ahora rechaza con 400 en la creación, en vez
> de explotar con NPE recién cuando un alumno intenta seleccionar el plan.

## Flujos de usuario (spec funcional)

**Flujo 1 — Alta del plan de cuotas de un Course**: el Administrativo, al
crear/editar un `Course`, define el precio (ya existe) y qué formas de pago
ofrece — 1 sola cuota (`UPFRONT`) o repartido en tantas cuotas como meses
dure el curso (`MONTHLY`). Si ofrece pago único, puede definir un % de
descuento por pronto pago (opcional).

**Flujo 2 — Alta del plan de cuotas de un Program**: el Administrativo define,
por carrera y por año calendario (`Term`), la plantilla del año: cuántas
cuotas mensuales tiene ese año (ej. 10) y en qué fechas caen las matrículas
(ej. 1-mar y 1-ago). Es la misma plantilla para todos los alumnos de esa
carrera ese año; lo que varía por alumno es cuánto le corresponde según
cuándo se inscribió (Flujo 4).

**Flujo 3 — Elección del plan de pago al matricularse**: el Alumno (o el
Administrativo en su nombre) elige cómo pagar el primer tramo: todo junto
(`UPFRONT`, eligiendo cuánto adelantar) o mes a mes (`MONTHLY`). Para un
curso esta elección es única e inmutable. Para una carrera se puede rehacer
en cualquier momento, sin afectar lo ya generado ni lo ya pagado.

**Flujo 3.b — Ventana de pago adelantado con descuento**: el Director puede
definir, por carrera y por año, una ventana de fechas (mín/máx) dentro de la
cual se puede elegir pago adelantado — y puede prenderla/apagarla por
completo. Fuera de la ventana, o apagada, esa opción no está disponible
(queda siempre `MONTHLY`).

**Flujo 4 — Ingreso a mitad de año**: si un alumno se inscribe en marzo, se
le genera todo lo que corresponde ese año según la plantilla. Si se inscribe
en agosto, solo lo que queda del año desde su ingreso — nunca se cobra nada
de meses anteriores.

**Precisión 2026-09-03 (reconciliando con Épica 8): "ingreso" es la fecha de
matriculación, no necesariamente el primer mes de cursada real.** Un alumno
puede matricularse (pagar la matrícula) con anticipación, en la ventana de
admisión de una cohorte cuya cursada todavía no arrancó — ej. se matricula
en agosto 2025 pagando la matrícula de la cohorte que arranca a cursarse en
marzo 2026, porque la ventana de admisión de esa cohorte ya está abierta
aunque falten meses para que empiece. La primera cuota mensual (`RECURRING_FEE`)
que se le genera corresponde siempre al primer mes **real** de cursada de su
`ProgramCohort` (`cursadaStart`), nunca al mes en que hizo la solicitud —
nunca se le puede exigir pagar una cuota de un período en el que la carrera
todavía no había arrancado a cursar. Distinto de la ventana de admisión (que
regula cuándo se puede pagar matrícula/inscribirse): esto regula desde
cuándo corren las cuotas mensuales.

**Flujo 5 — Generación mensual de cuotas**: cada mes, el sistema genera
automáticamente la próxima cuota de cada alumno activo según su plan
(`MONTHLY`) o de una sola vez si eligió `UPFRONT` (todas las cuotas del
tramo nacen juntas). Cada cuota nace "pendiente de cobro".

**Flujo 12 — Ajuste de precio**: cuando sube el precio de un curso/carrera
(inflación), el ajuste rige solo para las cuotas que se generen de ahí en
adelante — ninguna cuota ya generada cambia de monto retroactivamente.

**Flujo 14 — Carrera y curso simultáneos**: nada impide que un alumno tenga
en paralelo una carrera y un curso corto — son dos planes de pago totalmente
independientes, cada uno con sus propias cuotas, mora y condición de pago.

### Reglas de negocio citadas en esta fase

- Una cuota (`Invoice`) siempre representa un solo concepto puntual (un mes
  de cursada, o una matrícula) — nunca agrupa varios meses en una fila,
  aunque se paguen juntos.
- Nunca se recalcula retroactivamente nada: ni precio, ni recargo, ni plan
  de pago elegido en el pasado. Cualquier cambio de configuración rige solo
  hacia adelante.

### Criterios de aceptación (formato Dado/Cuando/Entonces, spec funcional)

- Alumno de carrera de 3 años ingresando en marzo cada año → se generan
  exactamente las cuotas y matrículas que define la plantilla anual, sin
  faltantes ni duplicados.
- Alumno que ingresa en agosto → solo se generan cuotas/matrículas desde
  agosto en adelante, nunca las de marzo a julio.
- Curso de 3/6/10 meses, alumno elige 1 cuota o N cuotas → se generan
  exactamente esa cantidad, con Mercado Pago habilitado para el pago único.
- Plan de 6 cuotas con 2 ya pagadas → cada una se identifica como "cuota N
  de 6" por su posición; si el alumno cambia de plan a mitad de camino, lo ya
  generado no se recalcula, solo se agrega lo nuevo a continuación.
- Alumno con carrera y curso simultáneos → generarse/atrasarse en uno no
  afecta al otro en absoluto.
- Ajuste de precio a mitad de año → cuotas nuevas usan el precio nuevo; las
  ya generadas no cambian.
- Ver también, en la sección "Los 10 puntos de la última ronda" de la spec
  funcional: puntos 2 (ventana de pago adelantado), 3 (alcance del pago
  adelantado), 4 (nunca se duplican cuotas), 7 (beca/descuento: % o monto
  fijo, nunca ambos ni ninguno), 8 (descripción obligatoria) — ya reflejados
  en los tests 29-43, 53-59 de este documento.

## Contexto verificado (heredado de la spec técnica)

- `Course.price` (`BigDecimal`) y `durationMonths` (`Integer`) ya existen — se
  reutilizan para derivar el plan de cuotas de un curso corto.
- `Program.price` y `totalYears` ya existen, sin campo de cuotas/matrículas por
  año — se agrega `ProgramYearBillingTemplate` sin tocar `Program`.
- `Term.startDate`/`endDate` ya existen — se reutiliza como el año al que se
  asocia cada `ProgramYearBillingTemplate`.
- `CourseEnrollment`/`ProgramEnrollment` son entidades hermanas sin superclase
  común — la interfaz `BillableEnrollment` (Fase 6.3) las unifica más
  adelante; esta fase todavía trabaja contra cada una por separado.
- Convención de métodos en español (`crear`, `calcularDeuda`) ya establecida en
  el módulo — se mantiene en los services nuevos.

## Enums (`entity/`)

Subconjunto que usa esta fase (el resto de `FeeType`/`InvoiceAdjustmentType`
se agrega en fases posteriores, ver [[Spec técnica - Facturación y
cobranzas]] sección 1 para el enum completo):

```java
public enum FeeType { RECURRING_FEE, ENROLLMENT_FEE, SUBSCRIPTION_FEE }   // ad-hoc (EXAM_RIGHT, etc.) se agregan en Fase 6.7
public enum PaymentPlanCadence { UPFRONT, MONTHLY }
public enum InvoiceStatus { PENDING, OVERDUE, PAID, WAIVED, CANCELLED }   // OVERDUE/PAID/CANCELLED se usan recién en fases 6.2/6.3, pero el valor completo va en el enum desde el arranque
public enum InvoiceAdjustmentType { SCHOLARSHIP, DISCOUNT, SURCHARGE, WAIVE_DEBT, PROMOTION }   // esta fase no aplica ningún ajuste todavía, pero Invoice.aplicarAjuste ya lo soporta (lo usan las fases 6.2-6.5)
```

Reemplazan a `InvoiceStatus`/`PaymentStanding` viejos (ya eliminados en Fase
6.0).

## Entidades

### `PriceRevision` (tabla `price_revision`)

```java
@Entity @Table(name = "price_revision")
public class PriceRevision {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne @JoinColumn(name = "course_id") private Course course;               // exactamente una de las tres
    @ManyToOne @JoinColumn(name = "program_id") private Program program;
    @ManyToOne @JoinColumn(name = "subscription_tier_id") private SubscriptionTier subscriptionTier;   // FK válida desde ya; la entidad SubscriptionTier nace en Fase 6.10 — hasta entonces, siempre null
    @Enumerated(EnumType.STRING) @Column(name = "fee_type", nullable = false) private FeeType feeType;
    @Column(name = "description", nullable = false, length = 200) private String description;   // pedido explícito: "cada plan de precio debe tener alguna descripción" — ej. "Ajuste inflacionario agosto 2026"
    @Column(name = "monthly_amount", nullable = false) private BigDecimal monthlyAmount;
    @Column(name = "effective_from", nullable = false) private LocalDate effectiveFrom;
    @ManyToOne @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @Column(name = "created_at", nullable = false) private LocalDateTime createdAt;
}
```

Resolución del precio vigente: `findTopByCourseIdAndFeeTypeAndEffectiveFromLessThanEqualOrderByEffectiveFromDesc`
(análogo para `program`) — un solo query, sin cargar todo el historial.

**Patrón de diseño usado**: Value Object con vigencia temporal (mismo idioma
que `PaymentPlanSelection` y, en Fase 6.2, `CollectionsPolicy`) — resuelve "un
valor que cambia en el tiempo sin afectar retroactivamente lo ya generado" sin
tres mecanismos distintos.

### `ProgramYearBillingTemplate` (tabla `program_year_billing_template`)

```java
@Entity @Table(name = "program_year_billing_template")
public class ProgramYearBillingTemplate {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "program_id", nullable = false) private Program program;
    @ManyToOne(optional = false) @JoinColumn(name = "term_id", nullable = false) private Term term;
    @Column(name = "recurring_fee_invoices_count", nullable = false) private Integer recurringFeeInvoicesCount; // ej. 10 por cohorte
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
}
```

Unique constraint `(program_id, term_id)` — una sola plantilla por carrera y
año, define **cuántas cuotas mensuales** tiene cada cohorte de ese año (las
fechas de matrícula/admisión, que antes vivían acá como
`ProgramYearBillingTemplateFeeDate`, pasan a `ProgramCohort` de abajo —
decisión 2026-09-03, reconciliando con Épica 8: la fecha de matrícula ya no
es un dato suelto, es un atributo de la cohorte concreta).

### `ProgramCohort` (tabla `program_cohort`) — decisión 2026-09-03

**Toda carrera abre exactamente 2 cohortes de inicio de cursada por año**
(política institucional, no una cantidad libre que el Director configure a
su criterio — ej. marzo y agosto, pero las fechas exactas sí las define el
Director). Reemplaza el concepto suelto de "fecha de matrícula" de
`ProgramYearBillingTemplateFeeDate`: cada cohorte es administrativamente
independiente, con su propia ventana de admisión y su propio inicio real de
cursada.

```java
public enum CohortIntake { FIRST, SECOND }   // "primera"/"segunda" cohorte del año lectivo — no se hardcodea el mes calendario, lo define el Director vía admissionStart/cursadaStart

@Entity @Table(name = "program_cohort")
public class ProgramCohort {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "template_id", nullable = false) private ProgramYearBillingTemplate template;
    @Enumerated(EnumType.STRING) @Column(name = "intake", nullable = false) private CohortIntake intake;   // FIRST | SECOND
    @Column(name = "admission_start", nullable = false) private LocalDate admissionStart;   // desde cuándo se puede pagar la matrícula de ESTA cohorte
    @Column(name = "admission_end", nullable = false) private LocalDate admissionEnd;
    @Column(name = "cursada_start", nullable = false) private LocalDate cursadaStart;   // primer mes REAL de cursada de esta cohorte — nunca el mes de la solicitud
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
}
```

Unique constraint `(template_id, intake)` — exactamente una fila `FIRST` y
una `SECOND` por plantilla anual.

**Matrícula de la segunda cohorte = 50% automático de la primera**: no es un
`PriceRevision` separado — al generar la `Invoice ENROLLMENT_FEE` de un
enrollment atado a una cohorte `SECOND`, `InvoiceFactory` resuelve el
`PriceRevision` vigente de `ENROLLMENT_FEE` igual que siempre y aplica un
`InvoiceAdjustment(DISCOUNT, PercentageAmount(0.5))` automático con
`reason = "Matrícula proporcional — segunda cohorte del año"`,
`appliedBy = null` (sistema, no un Administrativo cargándolo a mano) — evita
que alguien se olvide de actualizar un precio separado cuando cambia el
precio base de matrícula. La matrícula de cualquier cohorte se puede pagar
desde el momento en que se abren sus inscripciones (`admissionStart`), sin
ventana especial para la segunda.

**`ProgramEnrollment` gana una FK nueva** (impacto en código existente, ver
abajo): `program_cohort_id`, obligatoria al matricularse — el alumno (o el
Administrativo en su nombre) elige explícitamente a qué cohorte se inscribe,
no a la carrera en abstracto. Un curso (`Course`) no tiene cohortes múltiples
ni matrícula (ya decidido) — arranca según su
`Course.registrationStart/registrationEnd`/`Term` existente, sin el concepto
de "elegir cohorte".

### `PaymentPlanOption` (catálogo, tabla `payment_plan_option`)

```java
@Entity @Table(name = "payment_plan_option")
public class PaymentPlanOption {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne @JoinColumn(name = "course_id") private Course course;                         // exactamente una de las tres
    @ManyToOne @JoinColumn(name = "program_id") private Program program;
    @ManyToOne @JoinColumn(name = "subscription_tier_id") private SubscriptionTier subscriptionTier;   // null hasta Fase 6.10
    @Column(name = "description", nullable = false, length = 200) private String description;  // ej. "Pago semestral con descuento", visible al alumno al elegir
    @Enumerated(EnumType.STRING) @Column(name = "cadence", nullable = false) private PaymentPlanCadence cadence;
    @Column(name = "upfront_discount", columnDefinition = "jsonb") private MonetaryAdjustmentValue upfrontDiscount; // nullable, solo tiene sentido si cadence = UPFRONT

    // La ventana de pago adelantado con descuento es un beneficio que el Director puede
    // prender/apagar por carrera y por año (Term), no una propiedad fija para siempre.
    @Column(name = "upfront_window_enabled", nullable = false) private boolean upfrontWindowEnabled;
    @Column(name = "upfront_window_start") private LocalDate upfrontWindowStart;   // nullable si upfrontWindowEnabled = false
    @Column(name = "upfront_window_end") private LocalDate upfrontWindowEnd;

    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;   // se actualiza cuando el Director prende/apaga upfrontWindowEnabled
}
```

**Ventana de pago adelantado**: `upfrontWindowEnabled`/`Start`/`End` en la
`PaymentPlanOption` de cadencia `UPFRONT` — como cada opción ya está asociada
a un `Program` (y, vía `ProgramYearBillingTemplate`, a un `Term` concreto), el
Director la prende/apaga y le define fechas por carrera y por año sin
entidad nueva. Si `upfrontWindowEnabled = false`, esa opción no es elegible en
`POST /program-enrollments/{id}/payment-plan` (`UpfrontWindowClosedException`,
409) aunque siga en el catálogo. Si está habilitada, la selección solo se
acepta con `LocalDate.now()` entre `upfrontWindowStart`/`End` inclusive.

**Alcance del bloque `UPFRONT`**: `PaymentPlanSelection.scopeMonths` (ver
abajo) define explícitamente cuántos meses cubre el bloque, elegido por el
actor al seleccionar el plan, validado contra lo que queda del `Term` según
`ProgramYearBillingTemplate` (no puede exceder ni cruzar a otro `Term`).
Pagar "el semestre" o "el año completo" es la misma mecánica con distinto
`scopeMonths`, no dos casos especiales — cubre el pedido "un alumno paga 1
cuota anual y el año siguiente paga en cuotas".

### `PaymentPlanSelection` (tabla `payment_plan_selection`)

```java
@Entity @Table(name = "payment_plan_selection")
public class PaymentPlanSelection {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne @JoinColumn(name = "course_enrollment_id") private CourseEnrollment courseEnrollment;     // exactamente una de las tres
    @ManyToOne @JoinColumn(name = "program_enrollment_id") private ProgramEnrollment programEnrollment;
    @ManyToOne @JoinColumn(name = "subscription_id") private Subscription subscription;   // null hasta Fase 6.10
    @ManyToOne(optional = false) @JoinColumn(name = "payment_plan_option_id", nullable = false) private PaymentPlanOption paymentPlanOption;
    @Column(name = "effective_from", nullable = false) private YearMonth effectiveFrom;
    @Column(name = "effective_to") private YearMonth effectiveTo;   // null = vigente hasta que otra selección la reemplace
    @Column(name = "scope_months") private Integer scopeMonths;   // solo si paymentPlanOption.cadence = UPFRONT
    // Quién eligió el plan (Alumno o Administrativo en su nombre) y cuándo — dato que en Fase 6.5
    // decide si una Promotion califica (solo la 1ra selección del enrollment).
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
}
```

**Validación de `scopeMonths`** (en el service, no en la DB): no puede exceder
los meses que quedan entre `effectiveFrom` y el fin del `Term` vigente según
`ProgramYearBillingTemplate` — se rechaza con `InvalidPaymentPlanScopeException`
(400) si lo excede.

**Invariantes de negocio** (validados en el service): para `CourseEnrollment`
solo puede existir una `PaymentPlanSelection` en toda la vida del enrollment
(`CoursePaymentPlanAlreadySetException` en la segunda). Para `ProgramEnrollment`
se permiten varias sucesivas pero nunca solapadas (al insertar una nueva, se
cierra la anterior seteando su `effectiveTo`).

DB: `create unique index uk_payment_plan_selection_open on payment_plan_selection
(coalesce(course_enrollment_id, 0), coalesce(program_enrollment_id, 0), coalesce(subscription_id, 0)) where effective_to is null;`
— solo una selección "abierta" por billable a la vez.

### `BillingPeriod` (tabla `billing_period`) — decisión 2026-09-03

Ventana informativa del mes durante la cual se pueden emitir boletas de la
cuota corriente (ej. del 1 al 10) — **por ahora no bloquea nada**,
Administración sigue pudiendo generar/cobrar en cualquier momento; queda
configurada para el día en que haya autoservicio de generación de boleta por
parte del Alumno. Institucional única (sin FK a `Program`/`Course`), mismo
patrón de vigencia temporal que el resto de la configuración del Director.

```java
@Entity @Table(name = "billing_period")
public class BillingPeriod {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "start_day", nullable = false) private Integer startDay;   // día del mes, ej. 1
    @Column(name = "end_day", nullable = false) private Integer endDay;      // ej. 10
    @Column(name = "effective_from", nullable = false) private LocalDate effectiveFrom;
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
}
```

Endpoint: `POST /billing-periods` (`DIRECTOR`), `GET /billing-periods/current`
(`ADMINISTRATIVO|DIRECTOR`). `BillingPeriodRepository`:
`findTopByEffectiveFromLessThanEqualOrderByEffectiveFromDesc` (mismo patrón
que `PriceRevision`/`CollectionsPolicy`).

### `MonetaryAdjustmentValue` — Value Object para "monto fijo o porcentaje, nunca los dos"

Pedido explícito: "la beca y los descuentos pueden ser porcentual o fijo, y
tenemos que tener value objects que no permitan mezclar eso". Se modela como
jerarquía sellada, embebida (no una tabla propia — es un valor, no una
entidad con identidad):

```java
public sealed interface MonetaryAdjustmentValue permits FixedAmount, PercentageAmount {
    BigDecimal resolve(BigDecimal baseAmount);   // cada implementación sabe resolverse sola

    record FixedAmount(BigDecimal amount) implements MonetaryAdjustmentValue {
        public FixedAmount {
            if (amount == null || amount.signum() < 0) throw new IllegalArgumentException("amount debe ser positivo");
        }
        public BigDecimal resolve(BigDecimal baseAmount) { return amount; }
    }

    record PercentageAmount(BigDecimal percentage) implements MonetaryAdjustmentValue {
        public PercentageAmount {
            if (percentage == null || percentage.signum() < 0 || percentage.compareTo(BigDecimal.ONE) > 0)
                throw new IllegalArgumentException("percentage debe estar entre 0 y 1");
        }
        public BigDecimal resolve(BigDecimal baseAmount) { return baseAmount.multiply(percentage).setScale(2, RoundingMode.HALF_UP); }   // ARS, scale 2, HALF_UP siempre
    }
}
```

Persistencia: `@Convert` con un `AttributeConverter<MonetaryAdjustmentValue, String>`
propio (serializa a JSON `{"type":"FIXED","amount":500}` /
`{"type":"PERCENTAGE","percentage":0.30}` en una sola columna `jsonb`) —
estructuralmente imposible construir un valor mixto o vacío. Usado por
`InvoiceAdjustment` (esta fase), y por `Scholarship`/`PaymentPlanOption.upfrontDiscount`
(este último ya arriba).

**Patrón de diseño usado**: Value Object polimórfico (sealed interface) — el
"nunca los dos a la vez" es una invariante del tipo, no una restricción de
base de datos que se podría rodear con un `UPDATE` directo.

### `Invoice` — Aggregate Root (tabla `invoice`)

```java
@Entity @Table(name = "invoice")
public class Invoice {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Version private Long version;
    @ManyToOne @JoinColumn(name = "course_enrollment_id") private CourseEnrollment courseEnrollment;   // exactamente una de las tres
    @ManyToOne @JoinColumn(name = "program_enrollment_id") private ProgramEnrollment programEnrollment;
    @ManyToOne @JoinColumn(name = "subscription_id") private Subscription subscription;   // null hasta Fase 6.10
    // Bajo qué PaymentPlanSelection nació — nullable porque las ad-hoc (Fase 6.7) no pasan por
    // ningún plan.
    @ManyToOne @JoinColumn(name = "payment_plan_selection_id") private PaymentPlanSelection paymentPlanSelection;
    @Enumerated(EnumType.STRING) @Column(name = "fee_type", nullable = false) private FeeType feeType;
    @Column(name = "period", nullable = false) private YearMonth period;         // a qué mes corresponde
    @Column(name = "due_date", nullable = false) private LocalDate dueDate;
    @Column(name = "base_amount", nullable = false) private BigDecimal baseAmount;   // snapshot del PriceRevision al generarse
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private InvoiceStatus status;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;
    // Auditoría de la cancelación — se usa recién en fases posteriores (baja voluntaria), pero la
    // columna nace ya en esta fase junto con el resto de la tabla.
    @ManyToOne @JoinColumn(name = "cancelled_by_id") private Person cancelledBy;
    @Column(name = "cancelled_reason", length = 500) private String cancelledReason;
    @Column(name = "cancelled_at") private LocalDateTime cancelledAt;
    // Contexto académico opcional, ad-hoc (Fase 6.7) — columnas nacen acá, se usan después.
    @ManyToOne @JoinColumn(name = "subject_id") private Subject subject;
    @ManyToOne @JoinColumn(name = "exam_board_registration_id") private ExamBoardRegistration examBoardRegistration;

    @OneToMany(mappedBy = "invoice", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<InvoiceAdjustment> adjustments;
    @OneToMany(mappedBy = "invoice", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<PaymentAllocation> allocations;   // la entidad PaymentAllocation nace en Fase 6.2 — esta FK/relación se declara ya, queda vacía hasta entonces

    public BigDecimal getAmountDue() {
        BigDecimal neto = baseAmount.add(adjustments.stream().map(InvoiceAdjustment::signedAmount)
                .reduce(BigDecimal.ZERO, BigDecimal::add));
        return neto.max(BigDecimal.ZERO);   // nunca negativo
    }

    public BigDecimal getSaldoPendiente() {
        BigDecimal aplicado = allocations.stream().map(PaymentAllocation::getAmountApplied)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        return getAmountDue().subtract(aplicado);
    }

    // SCHOLARSHIP/DISCOUNT se resuelven contra baseAmount (orden-independientes entre sí).
    // SURCHARGE se resuelve contra getSaldoPendiente() calculado ANTES de agregarlo — un pago
    // parcial ya hecho antes de entrar en mora también se descuenta de la base del recargo.
    // Cualquier ajuste que deje getSaldoPendiente() en cero transiciona a WAIVED solo.
    public void aplicarAjuste(InvoiceAdjustmentType type, MonetaryAdjustmentValue value, String reason, Person appliedBy) {
        aplicarAjuste(type, value, reason, appliedBy, null);
    }

    public void aplicarAjuste(InvoiceAdjustmentType type, MonetaryAdjustmentValue value, String reason, Person appliedBy, PromotionBenefit promotionBenefit) {
        BigDecimal base = (type == InvoiceAdjustmentType.SURCHARGE) ? getSaldoPendiente() : this.baseAmount;
        adjustments.add(new InvoiceAdjustment(this, type, value, base, reason, appliedBy, LocalDateTime.now(), promotionBenefit));
        if (getSaldoPendiente().compareTo(BigDecimal.ZERO) == 0 && status == InvoiceStatus.PENDING) {
            status = InvoiceStatus.WAIVED;
        }
    }
}
```

Constraint de integridad (migración): `CHECK` de exactamente una de las tres
FKs no nula, análogo en `PaymentPlanOption`/`PaymentPlanSelection`.

**Validación de no-duplicación entre `UPFRONT` y `MONTHLY`**: un **unique
constraint a nivel de base de datos** — `(course_enrollment_id,
program_enrollment_id, subscription_id, fee_type, period)` no puede repetirse
— garantiza que un mismo billable no tenga dos `Invoice RECURRING_FEE` para el
mismo mes, sin importar si se generó por el camino `UPFRONT` o `MONTHLY`.
`InvoiceGenerationService` envuelve el `save` en `try/saveAndFlush/catch
DataIntegrityViolationException` (mismo patrón ya usado en
`ProgramSubjectService`/`ExamBoardRegistrationService`) — si el constraint
salta, se trata como no-op idempotente, no como error.

**Patrón de diseño usado**: Aggregate Root — `Invoice` es la raíz;
`InvoiceAdjustment` (esta fase) y `PaymentAllocation` (Fase 6.2) son hijos que
solo se modifican vía métodos de `Invoice` (`aplicarAjuste(...)`, y
`registrarPago(...)` en Fase 6.2), nunca seteando `status` desde afuera.

### `InvoiceAdjustment` (tabla `invoice_adjustment`)

```java
@Entity @Table(name = "invoice_adjustment")
public class InvoiceAdjustment {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "invoice_id", nullable = false) private Invoice invoice;
    @Enumerated(EnumType.STRING) @Column(name = "type", nullable = false) private InvoiceAdjustmentType type;
    @Convert(converter = MonetaryAdjustmentValueConverter.class)
    @Column(name = "value", nullable = false, columnDefinition = "jsonb") private MonetaryAdjustmentValue value;
    // Snapshot de la base contra la que se resolvió value en el momento de aplicarse: para
    // SCHOLARSHIP/DISCOUNT es invoice.baseAmount; para SURCHARGE es invoice.getAmountDue() calculado
    // ANTES de este ajuste. Se guarda, no se recalcula después (inmutabilidad del historial).
    @Column(name = "resolved_base", nullable = false) private BigDecimal resolvedBase;
    @Column(name = "reason", length = 500, nullable = false) private String reason;
    @ManyToOne @JoinColumn(name = "applied_by_id") private Person appliedBy;   // null = aplicado por el sistema
    // Solo se completa cuando type = PROMOTION (Fase 6.5) — columna nace ya en esta fase.
    @ManyToOne @JoinColumn(name = "promotion_benefit_id") private PromotionBenefit promotionBenefit;
    @Column(name = "applied_at", nullable = false) private LocalDateTime appliedAt;

    public BigDecimal signedAmount() {
        BigDecimal magnitud = value.resolve(resolvedBase);
        return type == InvoiceAdjustmentType.SURCHARGE ? magnitud : magnitud.negate();
    }
}
```

## Servicios de dominio (`service/`)

**`InvoiceFactory`** — construye una `Invoice` nueva (en esta fase, sin
resolver beca — `scholarshipRepository.buscarVigente` se agrega en Fase 6.4;
el pseudocódigo completo con beca ya incluida vive en la spec técnica, acá
solo la porción de esta fase):
```
función crear(billable, feeType, period: YearMonth, dueDate):
    precio := priceRevisionRepository.resolverVigente(billable, feeType, period)
    invoice := new Invoice(billable, feeType, period, dueDate, baseAmount = precio, status = PENDING)
    intentar: devolver invoiceRepository.saveAndFlush(invoice)
    capturar DataIntegrityViolationException (viola el unique de billable+feeType+period):
        devolver null   // ya existe, no-op idempotente — quien llama no publica InvoiceGeneratedEvent para este caso
```

**`InvoiceGenerationService`** (invocado por `@Scheduled` mensual + a demanda
desde `ProgramEnrollmentBillingScheduler` en el alta):
```
función generarProximaCuota(billable, hoy: YearMonth):
    // Fase 6.3 agrega acá el chequeo de billingStanding SUSPENDED/WITHDRAWN_FOR_NONPAYMENT
    // ("no debe seguir generando invoices") — todavía no existe billingStanding en esta fase.
    selección := paymentPlanSelectionRepository.vigenteEn(billable, hoy)
    si selección no existe: lanzar NoActivePaymentPlanException
    si selección.cadence == MONTHLY:
        invoiceFactory.crear(billable, selección, RECURRING_FEE, hoy, dueDate = primerDíaDe(hoy))
    si selección.cadence == UPFRONT:
        si hoy == selección.effectiveFrom (primer mes del bloque):
            finDelBloque := selección.effectiveFrom + selección.scopeMonths - 1
            para cada mes en [selección.effectiveFrom .. finDelBloque]:
                invoiceFactory.crear(billable, selección, RECURRING_FEE, mes, dueDate = primerDíaDe(selección.effectiveFrom))
    publicar InvoiceGeneratedEvent por cada Invoice efectivamente creada (no por los no-op idempotentes)   // sin listener todavía — se engancha en Fase 6.8 (ARCA)
```

**`ProgramEnrollmentBillingScheduler`** (invocado una vez al matricular, en
`ProgramEnrollmentService.matricular`):
```
función inicializarFacturación(enrollment: ProgramEnrollment):
    cohort := enrollment.programCohort   // elegida explícitamente al matricularse, obligatoria
    template := cohort.template
    // mesesAplicables se calcula desde cohort.cursadaStart (mes REAL de cursada), nunca desde
    // enrollment.enrollmentDate — un alumno puede matricularse con meses de anticipación si la
    // ventana de admisión de la cohorte ya está abierta, sin que eso adelante ninguna cuota.
    mesesAplicables := desde cohort.cursadaStart hasta fin del term
    // no genera nada todavía — solo dimensiona el primer PaymentPlanSelection según lo que elija el alumno/administrativo al matricularse

función generarMatrícula(enrollment: ProgramEnrollment):   // se dispara junto con la primera PaymentPlanSelection, no en el alta pura
    invoice := invoiceFactory.crear(enrollment, ENROLLMENT_FEE, period = YearMonth.from(enrollment.programCohort.cursadaStart), dueDate = enrollment.programCohort.cursadaStart)
    si enrollment.programCohort.intake == SECOND:
        invoice.aplicarAjuste(DISCOUNT, new PercentageAmount(0.5), "Matrícula proporcional — segunda cohorte del año", appliedBy = null)
```

## Repositorios nuevos (`repository/`)

- `PriceRevisionRepository`: `findTopByCourseIdAndFeeTypeAndEffectiveFromLessThanEqualOrderByEffectiveFromDesc`, análogo `programId`.
- `ProgramYearBillingTemplateRepository`: `findByProgramIdAndTermId`.
- `ProgramCohortRepository`: `findByTemplateId` (las 2 cohortes del año), `findByTemplateIdAndIntake`.
- `PaymentPlanOptionRepository`, `PaymentPlanSelectionRepository`: `findVigenteEn(billableId, tipo, YearMonth)`, `findByBillable(billableId)`.
- `InvoiceRepository`: `findByCourseEnrollmentId`, `findByProgramEnrollmentId`, `findByStudentId` (join con las tres — la versión completa con `findByStatusAndDueDateBefore`/lock pesimista se completa en fases 6.2/6.3).

## Excepciones nuevas (`exception/`)

| Excepción | HTTP | Cuándo |
|---|---|---|
| `InvoiceNotFoundException` | 404 | id de cuota inexistente |
| `CoursePaymentPlanAlreadySetException` | 409 | se intenta crear una segunda `PaymentPlanSelection` para un `CourseEnrollment` |
| `NoActivePaymentPlanException` | 409 | se intenta generar una cuota sin ninguna `PaymentPlanSelection` vigente |
| `UpfrontWindowClosedException` | 409 | se intenta elegir un plan `UPFRONT` fuera de la ventana habilitada, o con `upfrontWindowEnabled = false` |
| `InvalidPaymentPlanScopeException` | 400 | `scopeMonths` pedido excede lo que queda del `Term` según la plantilla anual |
| `ProgramCohortNotFoundException` | 404 | id de cohorte inexistente |
| `CohortAdmissionWindowClosedException` | 409 | se intenta matricular contra una `ProgramCohort` fuera de `admissionStart`/`admissionEnd` |

Agregadas a `GlobalExceptionHandler`, agrupadas por status.

## DTOs (`dto/`)

```java
public record CreatePaymentPlanOptionRequest(
        @NotBlank String description, @NotNull PaymentPlanCadence cadence, MonetaryAdjustmentValueRequest upfrontDiscount,
        boolean upfrontWindowEnabled, LocalDate upfrontWindowStart, LocalDate upfrontWindowEnd) {}
public record MonetaryAdjustmentValueRequest(BigDecimal fixedAmount, BigDecimal percentage) {}   // exactamente uno de los dos, validado en el service (no Bean Validation) para un mensaje de dominio claro
public record SelectPaymentPlanRequest(@NotNull Long paymentPlanOptionId, Integer scopeMonths) {}   // scopeMonths obligatorio solo si la option es UPFRONT
public record InvoiceResponse(
        Long id, String feeType, String period, LocalDate dueDate, BigDecimal baseAmount,
        BigDecimal amountDue, BigDecimal saldoPendiente, String status,
        List<InvoiceAdjustmentResponse> adjustments, String fiscalInvoiceStatus,
        LocalDateTime createdAt, LocalDateTime updatedAt,
        String cancelledByName, String cancelledReason, LocalDateTime cancelledAt,
        // Decisión 71 — Invoice autodescriptiva, ver Fase 6.11 para el detalle de ProductRef:
        Long studentId, String studentDni, ProductRef productRef) {}   // fiscalInvoiceStatus siempre "EMISSION_PENDING"/null hasta Fase 6.8; los tres últimos de cancelación null si nunca se canceló
public record InvoiceAdjustmentResponse(String type, BigDecimal resolvedAmount, String reason, String appliedByName, LocalDateTime appliedAt) {}
public record EnrollmentBillingStatusResponse(String billingStanding, LocalDateTime billingStandingUpdatedAt, List<InvoiceResponse> invoices) {}   // billingStanding fijo "UP_TO_DATE" hasta Fase 6.3
public record CreateProgramCohortRequest(@NotNull CohortIntake intake, @NotNull LocalDate admissionStart, @NotNull LocalDate admissionEnd, @NotNull LocalDate cursadaStart) {}
public record ProgramCohortResponse(Long id, String intake, LocalDate admissionStart, LocalDate admissionEnd, LocalDate cursadaStart, String createdByName, LocalDateTime createdAt) {}
```

`ProductRef` (decisión 71/72, definido completo en [[Fase 6.11 - Productos,
cobro manual y observabilidad]]): `record ProductRef(String type, Long
catalogId, Long enrollmentId)` — se usa ya en `InvoiceResponse` desde esta
fase porque `Invoice` ya sabe a qué `courseEnrollment`/`programEnrollment`
pertenece.

## Endpoints y autorización

```
# Configuración (Administrativo/Director)
POST   /courses/{id}/payment-plan-options          CreatePaymentPlanOptionRequest  -> 201  DIRECTOR (decisión 2026-09-03: define cadencia y % de descuento por pronto pago — es una regla de precio, no una operación de Administrativo)
POST   /programs/{id}/payment-plan-options          CreatePaymentPlanOptionRequest  -> 201  DIRECTOR
POST   /programs/{id}/year-billing-templates         ...                            -> 201  DIRECTOR
POST   /year-billing-templates/{id}/cohorts         CreateProgramCohortRequest     -> 201  DIRECTOR
GET    /year-billing-templates/{id}/cohorts                                       -> 200  ADMINISTRATIVO|DIRECTOR|autoservicio alumno (para elegir cohorte al matricularse)

# Plan del alumno
POST   /course-enrollments/{id}/payment-plan        SelectPaymentPlanRequest       -> 201  ADMINISTRATIVO|autoservicio alumno
POST   /program-enrollments/{id}/payment-plan       SelectPaymentPlanRequest       -> 201  ADMINISTRATIVO|autoservicio alumno

# Cuotas (solo lectura en esta fase — pagar es Fase 6.2)
GET    /course-enrollments/{id}/invoices                                      -> 200  ADMINISTRATIVO|DIRECTOR
GET    /program-enrollments/{id}/invoices                                     -> 200  ADMINISTRATIVO|DIRECTOR
GET    /me/course-enrollments/{id}/invoices                                   -> 200  autoservicio alumno
GET    /me/program-enrollments/{id}/invoices                                  -> 200  autoservicio alumno
```

## Migración (fragmento de `V23__billing_and_collections.sql` para esta fase)

```sql
create table price_revision (...);   -- columnas exactas: ver entidad arriba
create table program_year_billing_template (...);
create table program_cohort (
    id bigint generated by default as identity,
    template_id bigint not null, intake varchar(10) not null,   -- FIRST | SECOND
    admission_start date not null, admission_end date not null, cursada_start date not null,
    created_by_id bigint not null, created_at timestamp(6) not null,
    primary key (id),
    constraint fk_program_cohort_template foreign key (template_id) references program_year_billing_template,
    constraint fk_program_cohort_created_by foreign key (created_by_id) references person,
    constraint uk_program_cohort_intake unique (template_id, intake)
);
alter table program_enrollment add column program_cohort_id bigint not null,
    add constraint fk_program_enrollment_cohort foreign key (program_cohort_id) references program_cohort;   -- tabla ya existente (Fase 2, Inscripciones académicas)
create table billing_period (
    id bigint generated by default as identity,
    start_day int not null, end_day int not null, effective_from date not null,
    created_by_id bigint not null, created_at timestamp(6) not null,
    primary key (id),
    constraint fk_billing_period_created_by foreign key (created_by_id) references person
);
create table payment_plan_option (...);
create table payment_plan_selection (...);
create table invoice (
    ...,
    cancelled_by_id bigint, cancelled_reason varchar(500), cancelled_at timestamp(6),
    constraint chk_invoice_billable check (
        (num_nonnulls(course_enrollment_id, program_enrollment_id, subscription_id) = 1)
    ),
    constraint fk_invoice_cancelled_by foreign key (cancelled_by_id) references person
);
create unique index uk_invoice_billable_period on invoice
    (course_enrollment_id, program_enrollment_id, subscription_id, fee_type, period)
    where fee_type in ('RECURRING_FEE', 'ENROLLMENT_FEE', 'SUBSCRIPTION_FEE');   -- el WHERE se acota más en Fase 6.7 cuando se agregan los FeeType ad-hoc
create table invoice_adjustment (
    ...,
    value jsonb not null,
    resolved_base numeric(12,2) not null
);

-- Timestamps y auditoría (agrupados, no repetidos por CREATE TABLE):
alter table program_year_billing_template add column created_by_id bigint not null, add column created_at timestamp(6) not null,
    add constraint fk_pybt_created_by foreign key (created_by_id) references person;
alter table payment_plan_option add column created_by_id bigint not null, add column created_at timestamp(6) not null, add column updated_at timestamp(6) not null,
    add constraint fk_ppo_created_by foreign key (created_by_id) references person;
alter table payment_plan_selection add column created_by_id bigint not null, add column created_at timestamp(6) not null,
    add constraint fk_pps_created_by foreign key (created_by_id) references person;
alter table invoice add column updated_at timestamp(6) not null;

create unique index uk_payment_plan_selection_open on payment_plan_selection
    (coalesce(course_enrollment_id, 0), coalesce(program_enrollment_id, 0), coalesce(subscription_id, 0))
    where effective_to is null;
```

`num_nonnulls` es función nativa de Postgres, usable directo en el `CHECK`.

## Impacto en código existente

- **`ProgramService.crear`/`editar` y `CourseService.crear`/`editar`** (ya
  implementados): se les agrega la creación de una `PriceRevision` nueva con
  `effectiveFrom = LocalDate.now()` — en `crear`, siempre (nace la primera
  versión del precio); en `editar`, solo cuando `price` efectivamente cambió.
  Sin el hook en `crear`, un `Course`/`Program` recién dado de alta no tendría
  ninguna `PriceRevision` y `InvoiceFactory` no podría resolver ningún precio
  al generar la primera cuota.
- **`ProgramEnrollment` (Fase 2, Inscripciones académicas, ya implementada)
  gana la FK `program_cohort_id`, obligatoria** — el flujo de matriculación
  existente (`ProgramEnrollmentService.matricular`) tiene que exigir elegir
  una `ProgramCohort` (de las 2 vigentes del año) en vez de matricular contra
  la carrera en abstracto. Es un cambio sobre código ya en producción, no
  una entidad nueva aislada — coordinar con quien mantenga esa fase antes de
  implementar, mismo criterio que el resto de esta sección.

## Máquina de estados (`Invoice`)

```mermaid
stateDiagram-v2
    [*] --> PENDING: generación
    PENDING --> OVERDUE: vence gracia sin pago
    PENDING --> PAID: allocations cubren getAmountDue()
    OVERDUE --> PAID: allocations cubren getAmountDue()
    PENDING --> WAIVED: ajuste deja saldo en 0
    OVERDUE --> WAIVED: ajuste deja saldo en 0
    PENDING --> CANCELLED: baja voluntaria
    PAID --> [*]
    WAIVED --> [*]
    CANCELLED --> [*]
```

| Desde | Hacia | Disparador | Quién |
|---|---|---|---|
| — | `PENDING` | Generación (mensual, upfront, ad-hoc, reincorporación) | `InvoiceGenerationService`/`InvoiceFactory` |
| `PENDING` | `OVERDUE` | Vence el período de gracia sin pago | `InvoiceOverdueSweepService` (Fase 6.3) |
| `PENDING`/`OVERDUE` | `PAID` | La suma de `PaymentAllocation` confirmadas cubre `getAmountDue()` | `PaymentService.registrarPago` (Fase 6.2) |
| `PENDING`/`OVERDUE` | `WAIVED` | Un ajuste (beca, descuento, `WAIVE_DEBT`) deja `getSaldoPendiente()` en cero | `Invoice.aplicarAjuste` (invariante del propio agregado) |
| `PENDING` | `CANCELLED` | Baja voluntaria del enrollment, antes del vencimiento | `EnrollmentWithdrawalCreditService` (Fase 6.6) |
| `PAID`, `WAIVED`, `CANCELLED` | — | **Terminales — ninguna transición sale de estos tres.** Una corrección se expresa como un `CreditNote`/ajuste nuevo sobre otra fila, nunca reabriendo esta. | — |

## Tests

1. `alumnoDeCarreraDeTresAñosIngresandoEnMarzoGeneraCuotasSegúnPlantillaCadaAño` — `Program(totalYears=3)`, `ProgramYearBillingTemplate` de 10 cuotas + matrículas 1-mar/1-ago por cada uno de los 3 `Term`. Alumno ingresa marzo año 1. Simulando el paso de los 3 años, verificar exactamente 30 `Invoice RECURRING_FEE` + 6 `ENROLLMENT_FEE`.
2. `alumnoQueIngresaEnAgostoSoloRecibeCincoCuotasYUnaMatrícula` — mismo template, `enrollmentDate = 2026-08-15`. Verificar 5 `Invoice RECURRING_FEE` (agosto-diciembre) + 1 `ENROLLMENT_FEE`, ninguna con `period` anterior a agosto.
4. `cursoDeSeisMesesOfreceUnaCuotaOSeisCuotasSegúnElPlanElegido` — `Course(durationMonths=6)`; un alumno elige `UPFRONT` (1 `Invoice` por el total) y otro `MONTHLY` (6 `Invoice` de un mes cada una). Verificar cantidad y monto de cada caso.
16. `ajusteDePrecioAMitadDeAñoNoAfectaCuotasYaGeneradas` — `PriceRevision` nueva con `effectiveFrom` a mitad de año. Verificar: `Invoice` generadas antes mantienen su `baseAmount` viejo; las generadas después usan el nuevo.
20. `numeroDeCuotaSeCalculaPorPosiciónYSobreviveUnCambioDePlan` — pedido original ("contabilizar el número de cuota en el plan"): 6 `Invoice` de un `CourseEnrollment MONTHLY`, verificar posición 1-based en `findByCourseEnrollmentIdOrderByPeriod` da "cuota 1 de 6".. "cuota 6 de 6". Para un `ProgramEnrollment` que cambia de `UPFRONT` a `MONTHLY` a mitad de año, las cuotas del primer plan conservan su posición y las nuevas se numeran a continuación, sin recalcular ni duplicar.
21. `alumnoConCarreraYCursoSimultáneosMantieneEstadosDeFacturaciónIndependientes` — (parcial en esta fase, sin `billingStanding` real todavía) un alumno con `ProgramEnrollment` y `CourseEnrollment` activos a la vez: sus planes/cuotas se generan de forma completamente independiente, confirmando que no hay acoplamiento accidental entre los dos tipos.

**Ventana de pago adelantado (`upfrontWindowEnabled`/`Start`/`End`)**:
29. `opciónDeshabilitadaRechazaLaElecciónSiempre` — `upfrontWindowEnabled=false` → elegirla en cualquier fecha → 409 `UpfrontWindowClosedException`.
30. `fechaAntesDeLaVentanaRechaza` — habilitada, `hoy < upfrontWindowStart` → 409.
31. `fechaDespuésDeLaVentanaRechaza` — habilitada, `hoy > upfrontWindowEnd` → 409.
32 (test, no confundir con la decisión 32). `bordeInclusiveInicioYFinDeVentanaAceptan` — `hoy == upfrontWindowStart` → 201; `hoy == upfrontWindowEnd` → 201 (ambos extremos inclusive).
33. `dosCarrerasConVentanasDistintasNoSeInterfieren` — `Program A` con ventana marzo-abril, `Program B` con ventana junio-julio; en mayo, ambos rechazan — confirma que la ventana es por `PaymentPlanOption`, no un valor global.
34. `opciónMonthlyNuncaSeVeAfectadaPorLaVentana` — con la ventana `UPFRONT` cerrada o fuera de fecha, elegir `MONTHLY` sigue funcionando siempre.

**Alcance explícito del bloque `UPFRONT` (`scopeMonths`)**:
35. `scopeMonthsIgualATodoElAñoGeneraElAñoCompletoDeUna` — 10 cuotas de plantilla, `scopeMonths=10` → 10 `Invoice` de una sola vez.
36. `scopeMonthsMenorGeneraSoloEseTramo` — `scopeMonths=5` → 5 `Invoice`, el resto del año queda para una `PaymentPlanSelection` posterior.
37. `scopeMonthsMayorAlQueQuedaDelAñoSeRechaza` — `scopeMonths=12` cuando solo quedan 10 meses de plantilla → 400 `InvalidPaymentPlanScopeException`.
38. `scopeMonthsCeroONegativoSeRechaza` — validación básica de rango, 400.
39. `unAñoUpfrontCompletoYElSiguienteMensualSinArrastre` — año 1 con `scopeMonths=10` (pagado de una), año 2 con `MONTHLY` normal — ambos años se generan y validan de forma independiente.
40. `cambioDeMonthlyAUpfrontAMitadDeAñoTambiénFunciona` — primeros meses `MONTHLY` generados uno a uno, después el alumno adelanta el resto del año con `UPFRONT, scopeMonths=resto` — se generan de una las que faltan, sin duplicar las ya generadas.

**Constraint de base de datos anti-duplicación**:
41. `bloqueUpfrontYCorridaMonthlyPosteriorNoDuplican` — bloque `UPFRONT` de 5 meses ya generado; forzar una corrida `MONTHLY` sobre uno de esos meses → `DataIntegrityViolationException` capturada, no-op, sin 500.
42. `dosNodosCorriendoElMismoJobEnParaleloNoDuplican` — dos invocaciones concurrentes de `generarProximaCuota` para el mismo billable+mes → una sola `Invoice` persiste, la otra se resuelve como no-op.
43. `reintentoTrasUnCrashParcialNoDuplica` — se simula que la primera corrida creó la `Invoice` pero "cayó" antes de publicar el evento; una segunda corrida para el mismo mes no crea una fila nueva.

**`MonetaryAdjustmentValue` como Value Object**:
53. `fixedAmountNegativoSeRechazaEnLaConstrucción` — construir `FixedAmount(-100)` → `IllegalArgumentException` / 400 al deserializar un request con `fixedAmount` negativo.
54. `percentageFueraDeRangoSeRechaza` — `PercentageAmount(1.5)` (150%) → mismo tipo de rechazo; `PercentageAmount(-0.1)` también.
55. `requestConAmbosValoresALaVezSeRechaza` — `MonetaryAdjustmentValueRequest(fixedAmount=500, percentage=0.1)` → 400, mensaje de dominio claro.
56. `requestSinNingúnValorSeRechaza` — los dos campos en `null` → 400.
57. `resolveContraDistintasBasesDaElResultadoEsperado` — unit test puro (sin Spring/DB): `FixedAmount(500).resolve(cualquierBase) == 500`; `PercentageAmount(0.3).resolve(1000) == 300`.

**Descripción obligatoria en los planes de precio/pago**:
58. `crearPriceRevisionSinDescripciónSeRechaza` — `description` vacío o ausente → 400 (`@NotBlank`).
59. `crearPaymentPlanOptionSinDescripciónSeRechaza` — ídem.

**Selección de plan concurrente**:
67. `dosSeleccionesDePlanSimultáneasPorCarreraDeEscrituraFallaLaSegunda` — dos requests concurrentes creando una `PaymentPlanSelection` nueva para el mismo billable (sin `effective_to` todavía) → el índice único parcial `uk_payment_plan_selection_open` rechaza la segunda con 409, no quedan dos selecciones "abiertas" a la vez.
69. `eliminarUnCourseOProgramConInvoicesActivasSeRechaza` — intentar borrar un `Course`/`Program` con algún `CourseEnrollment`/`ProgramEnrollment` que tenga `Invoice` en estado distinto de `PAID`/`CANCELLED`/`WAIVED` → falla por integridad referencial (o una excepción de dominio explícita si se prefiere un mensaje más claro que el error crudo de FK).

Los tests de mora/suspensión (6-9, 24, 26-28), pagos (10, 12-14, 18-19), becas
(11), promociones, suscripción (17), curso-vía-suscripción (22) y comprobante
fiscal (23) se migran a sus fases correspondientes (6.2 a 6.10).

**Cohortes (decisión 2026-09-03, nuevos)**:
135. `carreraDeTresAñosPorTresCohortesGeneraExactamente30CuotasMás6Matrículas` — `ProgramYearBillingTemplate` de 10 cuotas por año durante 3 años, cada año con sus 2 `ProgramCohort` (`FIRST`/`SECOND`). Un alumno cursa la carrera completa por la cohorte `FIRST` de cada año → exactamente 30 `Invoice RECURRING_FEE` + 3 `ENROLLMENT_FEE`, ni una de más.
136. `alumnoQueSeMatriculaConAnticipaciónEnLaCohorteFirstDelAñoSiguienteNoRecibeCuotasAnteriores` — cohorte `FIRST` con `cursadaStart=2026-03-01`, un alumno se matricula (paga matrícula) el `2025-08-15`, dentro de la ventana de admisión ya abierta → la primera `Invoice RECURRING_FEE` generada corresponde a marzo 2026, ninguna a agosto 2025 ni meses intermedios.
137. `matrículaDeLaCohorteSecondEsElCincuentaPorCientoAutomáticoDeLaFirst` — `PriceRevision(ENROLLMENT_FEE) = $50.000`; un alumno matriculado en la cohorte `SECOND` → su `Invoice ENROLLMENT_FEE` nace con `InvoiceAdjustment(DISCOUNT, 50%, appliedBy=null)`, `getAmountDue() = $25.000`.
138. `matricularseFueraDeLaVentanaDeAdmisiónDeLaCohorteSeRechaza` — intentar `POST .../matricular` contra una `ProgramCohort` con `hoy` fuera de `admissionStart`/`admissionEnd` → 409 `CohortAdmissionWindowClosedException`.
139. `dosCohortesDelMismoAñoTienenVentanasYCalendariosIndependientes` — `ProgramCohort(FIRST, cursadaStart=marzo)` y `ProgramCohort(SECOND, cursadaStart=agosto)` del mismo `ProgramYearBillingTemplate` → cada una resuelve su propio calendario de cuotas sin interferirse, un alumno de una cohorte no ve afectada su generación por la otra.

## Verificación

- [x] Migración corre limpia (terminó como `V43`, no `V22` — ver reconciliación
      de arriba y la de Fase 6.0).
- [x] `InvoiceFactory` (antes `InvoiceFactory.crear`) es idempotente ante
      duplicados concurrentes (no lanza excepción al usuario, devuelve `null`).
- [x] `POST .../payment-plan` respeta la ventana `UPFRONT` y el invariante
      "una sola selección abierta" (constraint de DB + excepción de dominio).
      **Cerrado 2026-09-04**: además ahora sí permite autoservicio del alumno
      (`ADMINISTRATIVO|ALUMNO`), con ownership validado en
      `PaymentPlanSelectionService` — quedaba pendiente desde el cierre
      original de esta fase (comentario "follow-up before this phase closes"
      en el controller, encontrado en la auditoría del 2026-09-04).
- [x] Una `ProgramCohort` `SECOND` siempre resuelve su matrícula al 50%
      automático, sin que nadie cargue un precio separado.
- [x] La primera cuota mensual de un alumno matriculado con anticipación
      corresponde al `cursadaStart` real de su cohorte, nunca a la fecha de
      matriculación.
- [x] Tests correspondientes en verde (398/398 en la suite completa al
      2026-09-04, incluida la progresión multi-año, cupo de curso, ventana de
      facturación acotada al Term vigente, y el autoservicio de payment-plan).
