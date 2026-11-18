---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.5
estado: implementado (verificado contra código 2026-09-05, PR pendiente)
---

> **Nota de implementación (2026-09-05)**: el modelo se implementó sin
> `subscription_tier_id` en `Promotion` — esa tabla nace recién en [[Fase
> 6.10 - Suscripciones]], así que se agrega ahí junto con el endpoint
> `POST /subscription-tiers/{id}/promotions`. `GET /promotions?status=active`
> hoy solo soporta `status=active` (único caso de uso real). El endpoint
> `GET /students/{id}/billing-overview` con la sección `lostPromotionBenefits`
> sigue diferido a [[Fase 6.11 - Productos, cobro manual y observabilidad]]
> tal cual esta spec ya preveía; mientras tanto el reporte agregado
> `GET /reports/billing/promotions/lost-benefits` ya expone la misma
> información. Se corrigió además un gap real en
> `ProgramEnrollmentBillingScheduler.generarMatricula`: la Invoice de
> matrícula no llevaba ninguna `PaymentPlanSelection` asociada, lo que
> hubiera impedido aplicarle nunca el beneficio de promoción sobre la
> matrícula — se agregó un overload que recibe la selection real.
>
> **Auditoría cruzada (2026-09-05)**: 3 agentes (spec funcional, spec técnica,
> diseño estados-vs-fechas) confirmaron el resto de los criterios de
> aceptación cumplidos. Encontraron y se corrigió: (1) el desglose de precio
> (`GET /invoices/{id}/price-breakdown`) no mostraba qué `PaymentPlanSelection`
> había habilitado el descuento de promoción (test 117) — ahora
> `InvoiceQueryService.toLine` arma esa referencia dentro de `humanLabel`;
> (2) `InvoiceQueryService.priceBreakdown` no tenía `@Transactional` (dependía
> de `open-in-view`, que no cubre una llamada directa fuera de un request
> HTTP) — agregado `@Transactional(readOnly = true)`; (3) `CreatePromotionRequest`
> no validaba `eligibilityValidFrom <= eligibilityValidTo` — agregado el
> chequeo con `InvalidWindowConfigurationException`. Se confirmó
> explícitamente, con evidencia de código, que NO conviene reemplazar
> `eligibilityValidFrom`/`eligibilityValidTo` por el patrón de
> estados/installments consumibles de [[Fase 6.4 - Becas, descuentos y deuda
> global|Scholarship]] — son conceptos distintos (ventana de admisión de
> campaña vs. vigencia de consumo de un beneficio ya otorgado); la parte de
> Promotion que sí es análoga a Scholarship (`invoiceScopeCount`, cuántas
> cuotas le quedan a quien ya calificó) ya usa conteo, no fechas.
>
> **Robustez de BD y concurrencia (2026-09-05)**: 3 agentes adicionales
> auditaron índices, transacciones, y casos borde (fin de año, multi-enrollment).
> Se corrigieron 2 bugs reales: (1) sin `unique(promotion_id, fee_type)`, dos
> `PromotionBenefit` con el mismo `feeType` en la misma `Promotion` aplicaban el
> descuento DOBLE en cada invoice — agregado el constraint + validación en
> `PromotionService.build` (`DuplicatePromotionBenefitFeeTypeException`); (2)
> `InvoiceFactory.applyActivePromotionIfPresent` no tenía lock pesimista —
> bajo generación concurrente de invoices (scheduler mensual + disparo manual)
> el conteo contra `invoiceScopeCount` podía excederse — agregado
> `PromotionRedemptionRepository.findByPaymentPlanSelectionIdForUpdate`
> (`PESSIMISTIC_WRITE`), mismo patrón que ya usa `ScholarshipRepository`.
> También se agregaron índices en `promotion.course_id/program_id`,
> `promotion_benefit.promotion_id`, `invoice_adjustment.promotion_benefit_id`
> e `invoice.payment_plan_selection_id` (gap preexistente de Fase 6.1), y un
> `CHECK` de `eligibility_valid_from <= eligibility_valid_to` a nivel BD
> (`V53__promociones_robustez.sql`).
>
> **Gaps de producto identificados, NO implementados (a decidir)**: no existe
> forma de revocar una `PromotionRedemption` ya otorgada (fraude/error de
> otorgamiento) — ni endpoint ni método de servicio; `findLostBenefits()` no
> detecta beneficio no consumido por BAJA de enrollment, solo por cambio de
> plan de pago (`darDeBaja` no cierra la `PaymentPlanSelection`); no hay
> forma de editar los benefits de una Promotion ya creada (parece deliberado
> — inmutable tras creación — pero no está declarado explícitamente). Ninguno
> de los tres es un bug: son decisiones de alcance pendientes de confirmar.
> Pendiente de cobertura (no bloqueante): un test de integración que cruce
> `ProgramEnrollmentService.avanzarAñoLectivo` con una `PromotionRedemption`
> con cuotas pendientes — el código es correcto (confirmado por auditoría)
> pero no hay ningún test que ejercite esa interacción entre Fase 6.3 y 6.5.

# Fase 6.5 — Promociones

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

Depende de [[Fase 6.1 - Núcleo de facturación]] (`PaymentPlanSelection`,
`InvoiceFactory`) y [[Fase 6.4 - Becas, descuentos y deuda global]] (mismo
lugar del pipeline donde ya se resuelve la beca). Agrega `Promotion`: una
oferta pública con **ventana de elegibilidad** (ej. "1 semana"), evaluada
automáticamente al momento de elegir el plan de pago — a diferencia de
`Scholarship`, que es un beneficio otorgado a mano, caso por caso, después de
la inscripción.

**Origen de esta feature**: pedido explícito del dueño del producto — el
Director abre una campaña de alta acotada en el tiempo y los alumnos que se
inscriben en esa ventana se llevan beneficios sobre sus primeras cuotas o su
matrícula, sin importar cuándo se generen esas cuotas después.

## Flujos de usuario (spec funcional)

**Flujo 9.c — Promociones**: el Director puede abrir una promoción sobre un
curso, carrera o tier de suscripción, con ventana de fechas acotada (ej. una
semana) — cualquier alumno que se inscriba **dentro de esa ventana** se
lleva automáticamente los beneficios definidos. Una promoción puede definir
varios beneficios a la vez (ej. 10% en las primeras 3 cuotas + 50% en la
matrícula). El Director puede cerrarla antes de tiempo — no le saca nada a
quien ya calificó, solo impide que califiquen alumnos nuevos de ahí en
adelante. Distinta de una beca: la beca la otorga el Administrativo a mano
sobre un alumno puntual; la promoción es una oferta pública automática.
**El beneficio queda atado a la forma de pago elegida al calificar, no al
alumno en general**: si cambia de forma de pago después, pierde lo que le
quedaba, aunque no lo hubiera terminado de usar — y si vuelve a esa misma
forma de pago, tampoco lo recupera (se evaluó una sola vez).

**Flujo 8.d — Visibilidad cuando un cambio de plan corta un beneficio**: si
un alumno tenía una promoción con cupo sin usar y la pierde por cambiar su
forma de pago, eso no puede quedar oculto — el Administrativo y el Director
tienen que poder ver, en la ficha del alumno y en un reporte general, qué
promoción era, cuántas cuotas le quedaban sin usar, y en qué fecha se cortó.

### Criterios de aceptación (Dado/Cuando/Entonces, spec funcional)

- Director abre promoción de una semana con 10% en las primeras 3 cuotas →
  cualquier alumno que se inscriba en esa semana se lleva el beneficio sin
  que nadie se lo otorgue a mano.
- Alumno se inscribe fuera de la ventana → no recibe ningún beneficio.
- Alumno califica para una promoción con dos beneficios (10% en 3 cuotas,
  50% en matrícula) → cada cuota que corresponde refleja su descuento; a
  partir de la 4ta cuota mensual ya no hay descuento.
- Director cierra la promoción antes del vencimiento → deja de otorgar el
  beneficio a alumnos nuevos, pero no le saca nada a quien ya había calificado.
- Dos promociones vigentes que aplican al mismo curso → el alumno solo
  califica para una, nunca se combinan.
- Alumno que calificó con `MONTHLY` y todavía le quedaban cuotas con
  beneficio, cambia a `UPFRONT` → pierde el beneficio restante.
- Ese mismo alumno vuelve más adelante a `MONTHLY` → tampoco recupera el
  beneficio (se evaluó una sola vez, en la primera elección de plan).
- Alumno que perdió cupo de una promoción por cambiar de plan → el
  Administrativo puede ver exactamente cuánto beneficio le quedó sin usar y
  cuándo se cortó, en su ficha y en el reporte correspondiente.
- Matriculación el 3-mar, elección de plan recién el 9-mar (fuera de la
  ventana) → igual califica — lo que cuenta es la fecha de matriculación, no
  la de elección del plan.
- Alumno dado de baja por falta de pago que se reincorpora dentro de la
  ventana de una promoción vigente → puede volver a calificar (es un
  enrollment nuevo), pero antes tiene que resolver la deuda vieja (Fase 6.4).
- Un cobro puntual (examen, recursada, título — Fase 6.7) → nunca lleva
  descuento de promoción, las promociones solo tocan cuotas y matrícula.

## Entidades

```java
@Entity @Table(name = "promotion")
public class Promotion {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "description", nullable = false, length = 200) private String description;   // ej. "Semana del estudiante 2026" — toda config tiene descripción, mismo criterio que PriceRevision/PaymentPlanOption
    @ManyToOne @JoinColumn(name = "course_id") private Course course;              // exactamente una de las tres — mismo alcance que PaymentPlanOption
    @ManyToOne @JoinColumn(name = "program_id") private Program program;
    @ManyToOne @JoinColumn(name = "subscription_tier_id") private SubscriptionTier subscriptionTier;   // null hasta Fase 6.10
    @Column(name = "eligibility_valid_from", nullable = false) private LocalDate eligibilityValidFrom;   // la "ventana de 1 semana": desde
    @Column(name = "eligibility_valid_to", nullable = false) private LocalDate eligibilityValidTo;       // hasta
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private PromotionStatus status;   // ACTIVE|CLOSED — el Director puede cerrarla antes de eligibilityValidTo
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    // Cerrar una promoción antes de tiempo (POST /promotions/{id}/close) es una decisión del Director con
    // impacto real (corta la elegibilidad para todos los que se inscriban después) — auditada.
    @ManyToOne @JoinColumn(name = "closed_by_id") private Person closedBy;   // null mientras status = ACTIVE
    @Column(name = "closed_at") private LocalDateTime closedAt;

    @OneToMany(mappedBy = "promotion", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<PromotionBenefit> benefits;
}

@Entity @Table(name = "promotion_benefit")
public class PromotionBenefit {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "promotion_id", nullable = false) private Promotion promotion;
    @Enumerated(EnumType.STRING) @Column(name = "fee_type", nullable = false) private FeeType feeType;   // a qué tipo de cuota aplica: TUITION, ENROLLMENT_FEE, ...
    @Convert(converter = MonetaryAdjustmentValueConverter.class)
    @Column(name = "value", nullable = false, columnDefinition = "jsonb") private MonetaryAdjustmentValue value;   // mismo Value Object de siempre — 10%, o un monto fijo
    @Column(name = "invoice_scope_count") private Integer invoiceScopeCount;   // "las primeras 3 cuotas" = 3; null = todas las que se generen de ese feeType bajo el mismo plan, sin límite
}

@Entity @Table(name = "promotion_redemption")
public class PromotionRedemption {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "promotion_id", nullable = false) private Promotion promotion;
    // UNA PaymentPlanSelection puntual, no el enrollment — si esa selección se cierra (el alumno cambia
    // de plan), la promoción no se traslada a la selección nueva (Opción C, elegida explícitamente por
    // el dueño del producto sobre otras alternativas más "portables").
    @OneToOne(optional = false) @JoinColumn(name = "payment_plan_selection_id", nullable = false, unique = true) private PaymentPlanSelection paymentPlanSelection;
    @Column(name = "redeemed_at", nullable = false) private LocalDateTime redeemedAt;   // = fecha de matriculación (no la fecha de la selección — ver debajo)
}
```

**Patrón de diseño usado**: mismo Value Object polimórfico (`MonetaryAdjustmentValue`)
que `InvoiceAdjustment`/`Scholarship` para `PromotionBenefit.value` — sin
mecanismo nuevo. `PromotionRedemption` es la pieza que ata una oferta pública
genérica (`Promotion`) a un caso concreto (una `PaymentPlanSelection`), sin
mezclar los dos conceptos en una sola entidad.

## Dónde y cuándo se decide "este alumno califica"

Se evalúa contra la **fecha de matriculación** (`enrollmentDate`, ya
congelada en el enrollment), pero el `PromotionRedemption` recién puede
crearse cuando existe una `PaymentPlanSelection` real a la cual atarlo. Como
la primera `PaymentPlanSelection` de un enrollment se crea en un paso
separado (`POST .../payment-plan`, elegido por el Alumno/Administrativo
después de matricularse), el chequeo va ahí, no en `matricular`:

```
función seleccionarPlanDePago(billable: BillableEnrollment, request: SelectPaymentPlanRequest):   // PaymentPlanSelectionService, hook nuevo sobre la Fase 6.1
    esLaPrimeraSelecciónDeEsteEnrollment := paymentPlanSelectionRepository.findByBillable(billable).isEmpty()
    selección := ... (alta normal de PaymentPlanSelection, sin cambios en esa parte)

    si esLaPrimeraSelecciónDeEsteEnrollment:   // solo la primera selección puede calificar, nunca una posterior
        promoción := promotionRepository.findActiveByScopeAndDateInWindow(course/program, fechaElegibilidad = billable.enrollmentDate)
        si promoción existe:
            // Solo la primera promoción vigente que matchea — no se combinan dos promociones entre sí.
            promotionRedemptionRepository.save(new PromotionRedemption(promoción, selección, redeemedAt = now()))
    devolver selección
```

## Cómo se aplica sobre cuotas que todavía no existen

No se aplica nada en el momento de elegir el plan más allá de crear el
`PromotionRedemption` (que es solo "esta selección de plan calificó", no
todavía un descuento). El descuento real nace cuando `InvoiceFactory` genera
cada `Invoice` bajo esa selección — el mismo momento en que ya se consulta si
hay una `Scholarship` activa (Fase 6.4). Completa la versión final de
`InvoiceFactory.crear`:

```
función crear(billable, selección: PaymentPlanSelection, feeType, period, dueDate):   // InvoiceFactory, versión final
    precio := priceRevisionRepository.resolverVigente(billable, feeType, period)
    invoice := new Invoice(billable, selección, feeType, period, dueDate, baseAmount = precio, status = PENDING)   // invoice.paymentPlanSelection = selección

    becaActiva := scholarshipRepository.buscarVigente(billable, period)
    si becaActiva existe:
        invoice.aplicarAjuste(SCHOLARSHIP, becaActiva.value, becaActiva.reason, appliedBy = null)

    redemption := promotionRedemptionRepository.findByPaymentPlanSelection(selección)   // atado a ESTA selección, no al billable
    si redemption existe:
        para cada benefit en redemption.promotion.benefits donde benefit.feeType == feeType:
            // El conteo se acota a Invoice de la MISMA selección — si el alumno vuelve a este plan
            // después de haber pasado por otro, esa selección nueva es una fila distinta sin redemption,
            // así que este conteo nunca "revive" un beneficio ya cortado.
            yaAplicadas := invoiceRepository.countByPaymentPlanSelectionAndFeeTypeAndPromotionBenefit(selección, feeType, benefit)
            si benefit.invoiceScopeCount == null O yaAplicadas < benefit.invoiceScopeCount:
                invoice.aplicarAjuste(PROMOTION, benefit.value, "Promoción: " + redemption.promotion.description, appliedBy = null, promotionBenefit = benefit)

    intentar: devolver invoiceRepository.saveAndFlush(invoice)
    capturar DataIntegrityViolationException: devolver null
```

**Por qué el conteo se calcula, no se guarda como contador mutable**: mismo
criterio que `getSaldoPendiente()`/`getAmountDue()` en todo este dominio — un
contador aparte se puede desincronizar de la realidad. Contar cuántas
`InvoiceAdjustment(PROMOTION)` referenciando ese `benefit`, dentro de la misma
`PaymentPlanSelection`, existen ya es siempre la verdad, sin mantenimiento.

`getAmountDue()` de cada cuota ya suma todos sus ajustes — `Promotion` no le
agrega ninguna regla nueva al motor de cálculo, solo un origen más para el
mismo tipo de fila que ya existía. `InvoiceAdjustmentType.PROMOTION` (ya
declarado en el enum desde Fase 6.1) queda trazable en la vista 360° —
nunca se confunde con un `DISCOUNT` manual o una `SCHOLARSHIP`.

## Beneficio perdido al cambiar de plan

Pedido explícito: si un alumno cambia de plan y pierde cuotas de descuento
sin usar, eso tiene que quedar visible, no perderse silenciosamente. Como
`PromotionRedemption` queda atado a una `PaymentPlanSelection` que se cierra
(`effectiveTo` deja de ser `null`) cuando el alumno cambia de plan, se puede
calcular exactamente cuánto le quedó sin usar:

```
función calcularBeneficioPerdido(redemption: PromotionRedemption):
    si redemption.paymentPlanSelection.effectiveTo == null: devolver null   // la selección sigue abierta, no se "perdió" nada todavía
    para cada benefit en redemption.promotion.benefits:
        usadas := invoiceRepository.countByPaymentPlanSelectionAndFeeTypeAndAdjustmentsPromotionBenefit(redemption.paymentPlanSelection, benefit.feeType, benefit)
        si benefit.invoiceScopeCount != null Y usadas < benefit.invoiceScopeCount:
            devolver { benefit, usadas, restantes = benefit.invoiceScopeCount - usadas, cortadoEl = redemption.paymentPlanSelection.effectiveTo }
```

Expuesto en la vista 360° del alumno (`GET /students/{id}/billing-overview`,
sección `lostPromotionBenefits` — detalle completo del endpoint en [[Fase
6.11 - Productos, cobro manual y observabilidad]]) y en un reporte agregado:
`GET /reports/billing/promotions/lost-benefits` (`ADMINISTRATIVO|DIRECTOR`).

## Desglose de precio muestra el origen de la promoción

`GET /invoices/{id}/price-breakdown` (DTO ya definido en Fase 6.2) — la línea
`PROMOTION` del desglose se completa en esta fase: muestra
`Promotion.description` y una referencia legible a la `PaymentPlanSelection`
que la habilitó, para que un Administrativo entienda sin leer código por qué
esta cuota tiene el descuento y una cuota de un plan cambiado no.

## Repositorios

- `PromotionRepository`: `findActiveByScopeAndDateInWindow(courseOrProgramOrTierId, fecha)` (`status=ACTIVE` y fecha entre `eligibilityValidFrom`/`eligibilityValidTo`).
- `PromotionRedemptionRepository`: `findByPaymentPlanSelection(paymentPlanSelectionId)`.
- `InvoiceRepository` (agregado): `countByPaymentPlanSelectionAndFeeTypeAndAdjustmentsPromotionBenefit(paymentPlanSelectionId, feeType, benefitId)`.

## Excepciones nuevas

| Excepción | HTTP | Cuándo |
|---|---|---|
| `PromotionNotFoundException` | 404 | id de promoción inexistente |
| `PromotionAlreadyClosedException` | 409 | se intenta cerrar una `Promotion` que ya está `CLOSED` |

## DTOs

```java
public record CreatePromotionRequest(
        @NotBlank String description, @NotNull LocalDate eligibilityValidFrom, @NotNull LocalDate eligibilityValidTo,
        @NotEmpty List<CreatePromotionBenefitRequest> benefits) {}   // course/program/subscriptionTier: exactamente uno, se resuelve del path del endpoint
public record CreatePromotionBenefitRequest(
        @NotNull FeeType feeType, @NotNull MonetaryAdjustmentValueRequest value, Integer invoiceScopeCount) {}   // null = sin límite
public record PromotionResponse(
        Long id, String description, LocalDate eligibilityValidFrom, LocalDate eligibilityValidTo, String status,
        String createdByName, LocalDateTime createdAt, String closedByName, LocalDateTime closedAt,   // los dos últimos null mientras status = ACTIVE
        List<PromotionBenefitResponse> benefits) {}
public record PromotionBenefitResponse(Long id, String feeType, BigDecimal resolvedSample, Integer invoiceScopeCount) {}
```

## Endpoints y autorización

```
POST   /courses/{id}/promotions                     CreatePromotionRequest        -> 201  DIRECTOR
POST   /programs/{id}/promotions                     CreatePromotionRequest        -> 201  DIRECTOR
POST   /subscription-tiers/{id}/promotions           CreatePromotionRequest        -> 201  DIRECTOR   (la tabla subscription_tier nace en Fase 6.10 — este endpoint puntual se activa recién entonces)
POST   /promotions/{id}/close                                                     -> 204  DIRECTOR (cierre anticipado, setea closedBy/closedAt)
GET    /promotions?status=active                                                  -> 200  ADMINISTRATIVO|DIRECTOR
GET    /reports/billing/promotions/lost-benefits                                 -> 200  ADMINISTRATIVO|DIRECTOR
```

## Migración (fragmento de `V23` para esta fase)

```sql
create table promotion (
    id bigint generated by default as identity,
    description varchar(200) not null,
    course_id bigint, program_id bigint, subscription_tier_id bigint,
    eligibility_valid_from date not null, eligibility_valid_to date not null,
    status varchar(20) not null, created_by_id bigint not null,
    primary key (id),
    constraint chk_promotion_scope check (num_nonnulls(course_id, program_id, subscription_tier_id) = 1),
    constraint fk_promotion_course foreign key (course_id) references course,
    constraint fk_promotion_program foreign key (program_id) references program,
    constraint fk_promotion_tier foreign key (subscription_tier_id) references subscription_tier,
    constraint fk_promotion_created_by foreign key (created_by_id) references person
);
create table promotion_benefit (
    id bigint generated by default as identity,
    promotion_id bigint not null, fee_type varchar(30) not null,
    value jsonb not null, invoice_scope_count int,
    primary key (id),
    constraint fk_promotion_benefit_promotion foreign key (promotion_id) references promotion
);
create table promotion_redemption (
    id bigint generated by default as identity,
    promotion_id bigint not null,
    payment_plan_selection_id bigint not null,
    redeemed_at timestamp(6) not null,
    primary key (id),
    constraint fk_pr_promotion foreign key (promotion_id) references promotion,
    constraint fk_pr_payment_plan_selection foreign key (payment_plan_selection_id) references payment_plan_selection,
    -- Una sola redención por selección de plan.
    constraint uk_promotion_redemption_selection unique (payment_plan_selection_id)
);
alter table invoice_adjustment add column promotion_benefit_id bigint,
    add constraint fk_ia_promotion_benefit foreign key (promotion_benefit_id) references promotion_benefit;
alter table invoice add column payment_plan_selection_id bigint,
    add constraint fk_invoice_payment_plan_selection foreign key (payment_plan_selection_id) references payment_plan_selection;   -- nullable (las ad-hoc no tienen plan)

-- Timestamps y auditoría:
alter table promotion add column created_at timestamp(6) not null, add column closed_by_id bigint, add column closed_at timestamp(6),
    add constraint fk_promotion_closed_by foreign key (closed_by_id) references person;
```

**Nota**: la tabla `promotion` referencia `subscription_tier` (FK
`fk_promotion_tier`) — esa tabla nace en [[Fase 6.10 - Suscripciones]]; esta
migración debe correr después, o la FK debe diferirse/crearse sin
`subscription_tier` hasta entonces según el orden real de implementación.

## Tests

108. `alumnoQueEligeSuPrimerPlanDentroDeLaVentanaDeLaPromociónCalificaAutomáticamente` — `Promotion(eligibilityValidFrom=1-mar, eligibilityValidTo=7-mar)` con beneficio `TUITION 10%, scopeCount=3` y otro `ENROLLMENT_FEE 50%, scopeCount=null`; alumno con `enrollmentDate=3-mar` elige su primera `PaymentPlanSelection` → se crea un `PromotionRedemption` sin que nadie lo otorgue a mano.
109. `alumnoQueSeMatriculaFueraDeLaVentanaNoCalifica` — mismo escenario, `enrollmentDate=10-mar` → no se crea ningún `PromotionRedemption`.
110. `lasPrimerasTresCuotasDelPlanQueCalificóLlevanElDescuentoYLaCuartaNo` — plan `MONTHLY`: `Invoice TUITION` de los meses 1-3 nacen con `InvoiceAdjustment(PROMOTION, 10%)`; la del mes 4 nace sin ese ajuste.
111. `laMatrículaLlevaElDescuentoSinLímiteDeCantidad` — `Invoice ENROLLMENT_FEE` nace con `InvoiceAdjustment(PROMOTION, 50%)`, `invoiceScopeCount=null` no limita.
112. `elMontoTotalDeCadaCuotaSumaElDescuentoDeLaPromociónComoCualquierOtroAjuste` — `getAmountDue()` de la primera cuota con 10% de promoción da exactamente `baseAmount × 0.90`.
113. `cerrarUnaPromociónAntesDeSuVencimientoImpideNuevasCalificacionesSinAfectarLasYaOtorgadas` — `Promotion` cerrada el 5-mar; alumno que elige plan el 6-mar no califica; el `PromotionRedemption` calificado el 3-mar sigue intacto.
114. `dosPromocionesVigentesParaElMismoCursoNoSeCombinan` — dos `Promotion ACTIVE` que matchean el mismo `Course` → solo se crea un `PromotionRedemption`.
115. `cambiarDePlanCortaElBeneficioDeLaPromociónDeInmediato` — el caso central del diseño. Alumno calificó con su primera selección `MONTHLY` (10% en las primeras 3 cuotas), consumió el beneficio en 1 y 2; en el mes 3 cambia a `UPFRONT` → la nueva selección **no tiene** `PromotionRedemption`, las cuotas nuevas no llevan el ajuste, aunque quedaba 1 cuota sin usar.
116. `volverAlPlanOriginalNoRecuperaElBeneficioPerdido` — sobre el mismo alumno del test 115, volver a `MONTHLY` es una tercera selección → tampoco califica para ningún `PromotionRedemption` nuevo.
117. `elDesgloseDePrecioMuestraElNombreDeLaPromociónYElPlanQueLaHabilitó` — `GET /invoices/{id}/price-breakdown` de una cuota con `InvoiceAdjustment(PROMOTION)` → la línea muestra `Promotion.description` y la selección que la habilitó.
122. `beneficioPerdidoPorCambioDePlanApareceEnLaVista360YEnElReporte` — alumno del test 115 → `GET /students/{id}/billing-overview` incluye `lostPromotionBenefits` con `restantes=1`; mismo caso en `GET /reports/billing/promotions/lost-benefits`.
123. `unaSelecciónDePlanTodavíaAbiertaNuncaApareceComoBeneficioPerdido` — alumno con `effectiveTo == null` → `calcularBeneficioPerdido` devuelve `null`, no aparece en ningún listado.

## Verificación

- [ ] Migración corre limpia después de `V23` (fragmentos 6.1-6.4; `subscription_tier`
      debe existir antes por la FK — ver nota arriba).
- [ ] `seleccionarPlanDePago` solo crea `PromotionRedemption` en la primera
      selección del enrollment, nunca en selecciones posteriores.
- [ ] Cambiar de plan corta el beneficio de inmediato (test 115) y no se
      recupera al volver al plan original (test 116).
- [ ] Tests 108-117, 122, 123 en verde.
