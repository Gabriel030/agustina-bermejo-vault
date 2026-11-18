---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.10
estado: para implementar
---

# Fase 6.10 — Suscripciones

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

Depende de [[Fase 6.1 - Núcleo de facturación]] y [[Fase 6.3 - Mora,
suspensión y baja automática]] (`BillableEnrollment`, que `Subscription`
implementa). Agrega el catálogo de tiers (`Standard`, `Premium`, nombres
libres) y la suscripción del alumno — una tercera forma de venta paralela al
curso/carrera con plan de cuotas, no un concepto excluyente.

**La suscripción y el plan de cuotas de un curso conviven como formas de
venta paralelas del mismo `Course`**: `Invoice` ya tiene desde Fase 6.1 una
tercera FK opcional (`subscription_id`), exactamente una de las tres no nula.
Qué cursos desbloquea una suscripción es un problema de catálogo/acceso
(`SubscriptionTier.unlockedCourses`), no de facturación — se modela el
catálogo pero no se cablea ningún control de acceso real (fuera de alcance,
spec funcional).

**No hace falta ningún mecanismo de generación de cuotas nuevo**: como
`Subscription implements BillableEnrollment` (Fase 6.3), reutiliza
`InvoiceGenerationService`/`InvoiceFactory`/`PaymentPlanSelection` tal cual —
alta de una suscripción es, mecánicamente, crear la fila `Subscription` +
una `PaymentPlanSelection` (típicamente `UPFRONT` anual o `MONTHLY`) sobre
ella, igual que cualquier otro billable.

## Flujo de usuario (spec funcional)

**Flujo 10 — Suscripciones**: un mismo curso puede venderse por dos caminos
a la vez, sin ser excluyentes: un alumno lo paga directo con su propio plan
de cuotas (Flujo 1), o accede a él porque tiene una suscripción activa que
lo incluye. La suscripción tiene tiers (`Standard`/`Premium`, nombres que se
pueden ir cambiando) que dan acceso a distintos cursos. El alumno paga mes a
mes o por año completo (con descuento por pago anual).

### Criterios de aceptación (Dado/Cuando/Entonces, spec funcional)

- Suscripción anual con descuento, se contrata → se generan las 12 cuotas
  mensuales de una, cada una con el descuento aplicado.
- Curso que se vende tanto por plan directo como por suscripción, un alumno
  accede por tener una suscripción activa que lo incluye → no se le genera
  ninguna cuota adicional por ese curso — el cobro ya lo cubre la cuota de
  la suscripción.

**Patrón de diseño usado**: interfaz de dominio pura (`BillableEnrollment`,
Fase 6.3) — `Subscription` es su **tercer** implementador (junto a
`CourseEnrollment`/`ProgramEnrollment`), confirmando que la interfaz cumple
su propósito de tratar tipos heterogéneos de forma polimórfica sin forzar
una jerarquía JPA.

## Entidades

```java
@Entity @Table(name = "subscription_tier")
public class SubscriptionTier {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "name", nullable = false, unique = true) private String name;   // "Standard", "Premium" — string libre, catálogo abierto sin migración por cada tier nuevo
    @ManyToMany
    @JoinTable(name = "subscription_tier_unlocked_course",
        joinColumns = @JoinColumn(name = "subscription_tier_id"), inverseJoinColumns = @JoinColumn(name = "course_id"))
    private Set<Course> unlockedCourses;
    // No tenía NINGÚN timestamp ni actor: ni quién la creó, ni cuándo, ni cuándo se le agregó/sacó un
    // curso desbloqueado.
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;
}

@Entity @Table(name = "subscription")
public class Subscription {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Version private Long version;
    @ManyToOne(optional = false) @JoinColumn(name = "student_id", nullable = false) private Student student;
    @ManyToOne(optional = false) @JoinColumn(name = "subscription_tier_id", nullable = false) private SubscriptionTier subscriptionTier;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private SubscriptionStatus status;
    @Column(name = "billing_standing", nullable = false) private String billingStanding;  // mismo tipo EnrollmentBillingStanding que CourseEnrollment/ProgramEnrollment (Fase 6.3)
    @Column(name = "billing_standing_updated_at") private LocalDateTime billingStandingUpdatedAt;   // el sweep lo actualiza solo
    @Column(name = "start_date", nullable = false) private LocalDate startDate;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;
    // Cancelar una suscripción (manual, por el Administrativo, o automática por el sweep de deuda) no
    // dejaba rastro de quién ni cuándo. null si fue automática (el sweep no es una Person).
    @ManyToOne @JoinColumn(name = "cancelled_by_id") private Person cancelledBy;
    @Column(name = "cancelled_at") private LocalDateTime cancelledAt;
}
```

`Subscription implements BillableEnrollment` (`getStudent()`,
`getBillingStanding()`/`setBillingStanding(...)`) — sin esto,
`InvoiceGenerationService`/`InvoiceOverdueSweepService`/
`EnrollmentBillingComplianceSweepService` (Fases 6.1/6.3) no podrían tratarla
polimórficamente junto a `CourseEnrollment`/`ProgramEnrollment`.

## Completar piezas ya diseñadas en fases anteriores

Estas fases ya declararon las columnas/FKs que apuntan a `subscription_tier`/
`subscription`, dejándolas sin efecto hasta que esta fase exista:
- `PriceRevision.subscriptionTier` (Fase 6.1) — desde acá, `PriceRevisionRepository.resolverVigente`
  también resuelve por `subscriptionTierId`.
- `PaymentPlanOption.subscriptionTier`, `PaymentPlanSelection.subscription`,
  `Invoice.subscription`, `Scholarship.subscription` (fases 6.1/6.4) — mismo
  caso, quedan activos recién con `Subscription` existiendo.
- `Promotion.subscriptionTier` (Fase 6.5), incluida su FK `fk_promotion_tier`
  en la migración — esa migración debía correr después de esta.
- `EnrollmentBillingComplianceSweepService` (Fase 6.3) ya itera
  `Subscription ACTIVE` en su pseudocódigo y ya llama a
  `billable.status = CANCELLED` para el caso `WITHDRAWN_FOR_NONPAYMENT` — sin
  cambios adicionales, la tabla simplemente empieza a tener filas.

## Repositorios

- `SubscriptionTierRepository`, `SubscriptionRepository`.

## Excepciones nuevas

| Excepción | HTTP | Cuándo |
|---|---|---|
| `SubscriptionTierNotFoundException` | 404 | id de tier inexistente |
| `SubscriptionNotFoundException` | 404 | id de suscripción inexistente |

## DTOs

No hay records explícitos para `SubscriptionTier`/`Subscription` en la spec
técnica original (los endpoints de alta están marcados `...` como
placeholder) — inferidos siguiendo el mismo patrón que el resto del módulo,
a confirmar antes de implementar:
```java
public record CreateSubscriptionTierRequest(@NotBlank String name, List<Long> unlockedCourseIds) {}
public record SubscriptionTierResponse(Long id, String name, List<Long> unlockedCourseIds, String createdByName, LocalDateTime createdAt, LocalDateTime updatedAt) {}
public record CreateSubscriptionRequest(@NotNull Long subscriptionTierId, @NotNull Long paymentPlanOptionId, Integer scopeMonths) {}
public record SubscriptionResponse(Long id, Long studentId, String tierName, String status, String billingStanding, LocalDate startDate, LocalDateTime createdAt) {}
```

## Endpoints y autorización

```
POST   /subscription-tiers                          CreateSubscriptionTierRequest  -> 201  ADMINISTRATIVO|DIRECTOR
POST   /subscriptions                               CreateSubscriptionRequest      -> 201  ADMINISTRATIVO|autoservicio alumno
GET    /me/subscription                                                           -> 200  autoservicio alumno
```

## Migración (fragmento de `V23` para esta fase)

```sql
create table subscription_tier (...);
create table subscription_tier_unlocked_course (...);
create table subscription (...);
alter table subscription_tier add column created_by_id bigint not null, add column created_at timestamp(6) not null, add column updated_at timestamp(6) not null,
    add constraint fk_st_created_by foreign key (created_by_id) references person;
alter table subscription add column billing_standing_updated_at timestamp(6), add column created_at timestamp(6) not null, add column updated_at timestamp(6) not null,
    add column cancelled_by_id bigint, add column cancelled_at timestamp(6),
    add constraint fk_subscription_cancelled_by foreign key (cancelled_by_id) references person;
```

**Orden de migración**: esta tabla debe crearse **antes** que la migración de
[[Fase 6.5 - Promociones]] (que referencia `subscription_tier` vía
`fk_promotion_tier`) si ambas corren en el mismo despliegue — o correr Fase
6.10 primero en el orden real de implementación.

## Tests

17. `suscripciónAnualConDescuentoGeneraDoceInvoicesConElDescuentoAplicado` — `PaymentPlanOption(cadence=UPFRONT, upfrontDiscountPercentage=15%)` para una `Subscription` anual. Verificar 12 `Invoice SUBSCRIPTION_FEE`, cada una con `InvoiceAdjustment(DISCOUNT, -15%)`.
22. `cursoVendidoPorSuscripciónNoGeneraCuotaPropiaMientrasLaSuscripciónEstáActiva` — un `Course` incluido en `SubscriptionTier.unlockedCourses`; un alumno con `Subscription ACTIVE` de ese tier no tiene ningún `CourseEnrollment`-`Invoice` propio para ese curso — confirma que son caminos de venta paralelos, no acoplados.

## Verificación

- [ ] Migración corre limpia después de `V23` (fragmentos 6.1-6.9), y antes
      de que corra la porción de Fase 6.5 que referencia `subscription_tier`.
- [ ] Una `Subscription` genera sus `Invoice SUBSCRIPTION_FEE` con el mismo
      mecanismo que cualquier `BillableEnrollment`, sin código nuevo en
      `InvoiceGenerationService`.
- [ ] Tests 17, 22 en verde.
