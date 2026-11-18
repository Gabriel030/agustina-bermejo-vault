---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.11
estado: para implementar
---

# Fase 6.11 — Productos, cobro manual y observabilidad

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

Última fase — depende de **todas** las anteriores (6.1 a 6.10). Es la fase de
cierre: junta las decisiones transversales que tocan muchas entidades a la
vez (timestamps/auditoría, decisión 67; métricas intento/éxito, decisión 69)
en vez de repartirlas entre las fases de dominio, agrega el "menú de
productos" de un alumno (pieza central del flujo de cobro manual por
posnet), y cierra con observabilidad y reporting completos.

**Patrón de diseño usado**: `ProductRef` es un **Value Object** (identidad
compuesta `{type, catalogId, enrollmentId}`, inmutable, se compara por
valor) — resuelve la ambigüedad de "`Course #7`" vs. "`Program #7`" sin
inventar un ID global nuevo para el catálogo. `BatchExecutionLog`/
`BillingDailySnapshot` son el mecanismo de **Observabilidad como datos**
(no un patrón GoF/DDD con nombre propio, pero vale la aclaración): en vez de
logs de texto plano, el estado de cada corrida/día queda como una fila
consultable — mismo criterio ya aplicado por el proyecto a
`GraduationRequest`/`DirectorApprovalRequest` en la Fase 4.

## Flujos de usuario (spec funcional)

**Flujo 8.c — Desglose de un pago que cubrió varias cuotas**: cuando un
pago único cubrió varias cuotas (ej. matrícula + 5 cuotas mensuales, algunas
con descuento y otras sin), el Administrativo y el alumno tienen que poder
ver el detalle cuota por cuota — no solo el monto total: cuáles tenían
descuento, cuánto era cada una antes/después, y cuánto de ese pago se aplicó
a cada una.

**Flujo 9.b — Monitoreo de altas y bajas múltiples**: un alumno puede darse
de baja y volver a inscribirse varias veces en el año. Cada ciclo queda
registrado por separado (nunca se pierde ni se pisa el anterior), y el
Administrativo puede consultar cuántas veces entró y salió en el año.

**Flujo 15 — Reporting para Administrativo y Director**: el Administrativo
necesita, sin salir de una sola pantalla por alumno, ver todo lo que se
generó y se cobró — y poder buscar alumnos por condición de pago en un mes
puntual (morosos de agosto, al día, suspendidos, dados de baja), y por becas
o descuentos activos. El Director necesita el flujo de fondos: cobrado real,
proyectado, y lo que falló (pagos rechazados) — siempre separado, nunca
mezclado. También morosidad histórica y recupero post-suspensión.

### Criterios de aceptación (Dado/Cuando/Entonces, spec funcional)

- Reporte de flujo de fondos de un rango de meses → distingue tres números
  separados: cobrado, proyectado, fallido — nunca mezclados en un total.
- Administrativo busca "alumnos morosos de un mes puntual" → el resultado
  refleja la condición de pago que tenían en ese mes, no la actual.
- Alumno con varios ciclos de baja/alta en el mismo año → el reporte
  correspondiente muestra la cantidad exacta de ciclos.
- Alumno que combinó formas de pago en distintos tramos → el historial de
  plan de pago muestra cada tramo con su forma de pago y fechas, en orden.
- Pago único que cubrió varias cuotas con descuentos distintos entre sí →
  cada cuota se ve por separado con su propio descuento (o su ausencia).
- Curso/carrera con alumnos activos, se intenta eliminar del catálogo → se
  rechaza mientras tenga cuotas activas asociadas (ya cubierto como test 69
  en Fase 6.1, referenciado acá por completitud del criterio funcional).

## `GET /students/{id}/products` — el "menú" de productos de un alumno

Formaliza `BillableEnrollment` como concepto de primera clase en la API, no
solo a nivel de dominio. Devuelve, por alumno, una fila por cada
carrera/curso/suscripción que tiene, con su plan de pago vigente y su
condición — antes de entrar al detalle cuota por cuota de uno en particular:

```java
public record StudentProductsResponse(List<ProductResponse> products) {}
public record ProductResponse(
        ProductRef productRef, String name, String billingStanding,
        PaymentPlanSummary currentPaymentPlan, Integer pendingInvoicesCount, BigDecimal pendingAmount) {}
public record PaymentPlanSummary(Long optionId, String description, String cadence) {}
public record ProductRef(String type, Long catalogId, Long enrollmentId) {}   // type: COURSE|PROGRAM|SUBSCRIPTION_TIER — ID compuesto que evita ambigüedad entre "Course #7" y "Program #7"
```

`name` se resuelve del catálogo real (`Course.name`/`Program.name`/
`SubscriptionTier.name`). `ProductRef` ya se usa desde Fase 6.1 en
`InvoiceResponse` — acá se formaliza como el tipo de referencia que unifica
toda la API de productos.

**Flujo de cobro manual por posnet** (pedido explícito: "puede que empiece
con un proceso manual de la parte administrativa de que le cobra por posnet
al alumno e inputa el cobro a la invoice buscándolo por su matrícula"): este
endpoint es el punto de entrada completo:

```
1. Administrativo busca al alumno (por matrícula — Student.enrollmentNumber, dependencia externa
   de Fase 2, ver decisión 74 en la spec técnica — o por DNI/nombre mientras esa fase no exista)
2. GET /students/{id}/products → ve cada carrera/curso/suscripción y cuánto debe cada uno
3. Elige un producto → GET /course-enrollments/{id}/invoices (o análogo, Fase 6.1) → detalle cuota por cuota
4. Cobra por posnet (fuera del sistema) → POST /payments (Fase 6.2), method=CARD, sin integración con el posnet en sí
```

No hace falta ningún endpoint nuevo para el paso 4 — reutiliza
`POST /payments` (Fase 6.2) tal cual, ya diseñado para el flujo manual desde
el arranque.

## `Invoice` autodescriptiva — completa `InvoiceResponse` (Fase 6.1)

Hoy una `Invoice` se entiende solo en el contexto del endpoint que la
devolvió (`GET /course-enrollments/{id}/invoices` ya implica "esto es del
curso X"). Eso se rompe en cualquier vista plana — conciliar contra la
planilla del posnet, un reporte cruzando carreras y cursos, un listado
global. `InvoiceResponse` ya declara `studentId`/`studentDni`/`productRef`
desde Fase 6.1 — no es un dato nuevo, es resolver la cadena
`Invoice → enrollment → Student → Person.dni` que ya existe (garantizada por
el `CHECK` de exactamente una FK no nula) y ponerla en la respuesta en vez de
dejarla implícita.

## `BatchExecutionLog` (tabla `batch_execution_log`)

```java
@Entity @Table(name = "batch_execution_log")
public class BatchExecutionLog {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "job_name", nullable = false, length = 100) private String jobName;   // "InvoiceOverdueSweepService", "ArcaSyncJob", etc.
    @Column(name = "execution_date", nullable = false) private LocalDateTime executionDate;
    @Column(name = "records_processed", nullable = false) private Integer recordsProcessed;
    @Column(name = "records_failed", nullable = false) private Integer recordsFailed;
    @Column(name = "candidates_found", nullable = false) private Integer candidatesFound;   // métrica de cobertura: procesados+fallidos debe dar igual a candidatesFound
    @Column(name = "execution_time_ms", nullable = false) private Long executionTimeMs;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false, length = 30) private BatchStatus status;
    @Column(name = "error_details", columnDefinition = "jsonb") private String errorDetails;   // lista de {registroId, mensaje} de las filas que fallaron dentro de un PARTIAL_FAILURE
}
```

Se escribe una fila por corrida de cada uno de los 4 jobs programados
(`InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`,
`ArcaSyncJob`, `MercadoPagoReconciliationJob` — todos de fases anteriores,
que ya referencian esta entidad en su pseudocódigo) — `status=PARTIAL_FAILURE`
cuando algunas filas del chunk fallaron pero otras se procesaron bien.

> **Nota de dependencia hacia atrás**: `InvoiceOverdueSweepService` (Fase
> 6.3) y `EnrollmentBillingComplianceSweepService` (Fase 6.3) ya llaman a
> `batchExecutionLogRepository.save(...)` en su pseudocódigo — en la
> práctica, esta entidad se implementa junto con Fase 6.3, no después. Se
> documenta acá porque conceptualmente es una pieza de observabilidad
> transversal, no porque el orden real de implementación deba esperar hasta
> el final.

## `BillingDailySnapshot` (tabla `billing_daily_snapshot`)

```java
@Entity @Table(name = "billing_daily_snapshot")
public class BillingDailySnapshot {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "snapshot_date", nullable = false, unique = true) private LocalDate snapshotDate;   // una institución por ahora — sin institution_id
    @Column(name = "active_enrollments", nullable = false) private Integer activeEnrollments;
    @Column(name = "pending_invoices", nullable = false) private Integer pendingInvoices;
    @Column(name = "overdue_invoices", nullable = false) private Integer overdueInvoices;
    @Column(name = "suspended_enrollments", nullable = false) private Integer suspendedEnrollments;
    @Column(name = "confirmed_payments_amount", nullable = false) private BigDecimal confirmedPaymentsAmount;
    @Column(name = "rejected_payments_amount", nullable = false) private BigDecimal rejectedPaymentsAmount;
    @Column(name = "pending_gateway_count", nullable = false) private Integer pendingGatewayCount;
    @Column(name = "fiscal_pending_count", nullable = false) private Integer fiscalPendingCount;
    @Column(name = "projected_receivable_amount", nullable = false) private BigDecimal projectedReceivableAmount;
    @Column(name = "generated_invoices_count", nullable = false) private Integer generatedInvoicesCount;
    @Column(name = "batch_failures_count", nullable = false) private Integer batchFailuresCount;
    @Column(name = "computed_at", nullable = false) private LocalDateTime computedAt;
}
```

Calculado por un job propio (`BillingDailySnapshotJob`, `@Scheduled` al
final del día, después de que corrieron los sweeps) — **append-only para
fechas ya cerradas**: si el job se re-ejecuta para una fecha pasada (ej.
reproceso manual), no pisa la fila existente, crea una nueva marcada como
recálculo (o se rechaza, a definir en implementación).

Complementa a `BatchExecutionLog`: uno dice "el job corrió", el otro dice
"así estaba el negocio ese día" — dos preguntas distintas que un log de
texto no responde bien ninguna de las dos.

## Decisión 67 — timestamps y auditoría de acciones excepcionales (regla general)

**Regla 1**: toda entidad nueva de este módulo lleva `createdAt`/`updatedAt`
vía JPA Auditing (`@CreatedDate`/`@LastModifiedDate`) — ya aplicado
entidad por entidad en cada fase anterior (ver sus propias secciones).

**Regla 2 — actor con nombre de dominio, no un `createdBy` genérico**:
cuando una acción es una decisión humana con peso (otorgar una beca,
condonar deuda, cerrar una promoción, cancelar una cuota, rechazar un pago),
el campo que guarda quién la hizo tiene nombre propio de esa acción
(`grantedBy`, `cancelledBy`, `closedBy`, `appliedBy`), no un genérico
`createdBy` que no dice nada del motivo — mismo criterio que ya se usaba en
`InvoiceAdjustment.appliedBy`/`reason` desde la primera ronda, ahora aplicado
de forma consistente a todo lo que faltaba. Ya aplicado campo por campo en
cada fase anterior — esta sección es la regla general, no columnas
pendientes de agregar.

## Decisión 69 — research sobre un sistema real de suscripciones (Mercado Libre, `partners-subscription-api`)

Benchmarking sin reproducir código propietario. Dos patrones adoptados,
aplicados ya en fases anteriores:
- **Métricas de intento/éxito por transición**: `billing_suspension_attempt_total`/
  `_success_total` y `billing_withdrawal_attempt_total`/`_success_total`
  (Fase 6.3, `EnrollmentBillingComplianceSweepService`), `billing_webhook_ignored_total`
  (Fase 6.9, `MercadoPagoWebhookService`).
- **`CreditNoteReasonType`, discriminador tipado en vez de solo texto libre**
  (Fase 6.6) — patrón tomado del `refundReason` tipado de ese sistema real.

Se evaluó y **se rechazó explícitamente** un `AuditService`/ledger genérico
centralizado (`FinancialAuditEvent`, hallazgo T03 de la auditoría) — el
estado financiero ya se puede reconstruir completo a partir de objetos de
dominio reales (`Payment`/`PaymentAllocation` append-only,
`InvoiceAdjustment` que solo crece, `CreditNote`/`CreditApplication`
append-only), sin duplicar esa información en una tabla genérica menos
tipada.

## Observabilidad

- `InvoiceOverdueSweepService` y `EnrollmentBillingComplianceSweepService`
  loguean en `INFO` cuántas `Invoice`/enrollments procesaron y cuántas
  transiciones de estado aplicaron en cada corrida.
- Cada transición a `SUSPENDED`/`WITHDRAWN_FOR_NONPAYMENT` loguea en `WARN`
  con el id del enrollment y el motivo (días de mora).
- El resto de los services (`PaymentService`, altas de
  `Scholarship`/`CollectionsPolicy`) no agrega logging más allá de las
  excepciones de dominio ya centralizadas en `GlobalExceptionHandler`.
- `BatchExecutionLog` (arriba) reemplaza/complementa el logueo en texto
  plano: `GET /reports/billing/batch-executions?jobName=...`
  (`ADMINISTRATIVO|DIRECTOR`) devuelve las últimas corridas de cada job.
- **Métricas Micrometer** (el proyecto ya trae `spring-boot-starter-actuator`,
  sin dependencia nueva salvo `micrometer-registry-prometheus` para el
  formato): `billing_invoices_generated_total` (counter, tag `feeType`),
  `billing_payments_processed_amount` (counter, tag `method`),
  `billing_overdue_accounts_count` (gauge, recalculado en cada corrida de
  `EnrollmentBillingComplianceSweepService`), `billing_arca_errors_total`
  (counter, tag `errorType` = `NETWORK`/`VALIDATION`). Expuestas vía
  `/actuator/prometheus`.

### SLO y alertas recomendadas (umbrales de partida, no infraestructura de alerting implementada en esta fase)

| Señal | Umbral sugerido | Por qué |
|---|---|---|
| `Payment PENDING_GATEWAY_CONFIRMATION` de más de 2 horas | Alerta | El job de reconciliación corre cada 30 min — si algo lleva 2 horas sin resolverse, el job mismo está fallando. |
| `FiscalInvoice EMISSION_PENDING` con `retryCount > 5` | Alerta | Un reintento que no converge después de 5 intentos probablemente no es un problema de red transitorio. |
| `BatchExecutionLog` sin corrida en las últimas 26 horas para un job diario | Alerta (missing run) | El job debería correr una vez por día — su ausencia es tan importante como un fallo. |
| `BatchExecutionLog.candidatesFound != recordsProcessed + recordsFailed` | Alerta | Contradice la garantía de cobertura del keyset pagination (Fase 6.3) — si pasa, hay un bug nuevo. |
| Duración de un sweep (p95) | SLO interno, sin umbral fijo todavía | No hay volumen de datos real todavía para fijar un número con sentido. |

**Multi-nodo**: si el backend llega a correr en más de una instancia, los
`@Scheduled` de este módulo necesitan un lock distribuido (ej. ShedLock) —
hoy el despliegue es single-instance (verificar contra la infra real antes
de producción), así que no se implementa todavía.

**Retención y PII del payload crudo de webhooks**:
`IncomingWebhookLog.rawPayload` (Fase 6.9) se guarda para diagnóstico manual
— no se define una política formal de retención/expurgo ni un catálogo de
campos sensibles. Pendiente de una revisión de seguridad puntual antes de
producción.

## Dashboard financiero del Director — 3 capas (decisión 2026-09-03)

Pedido explícito: el Director necesita entender su flujo de caja pasado y
futuro, deudores actuales y potenciales, y poder generar accionables — no
solo mirar números sueltos. Se diseña en 3 capas con requisitos de datos y
honestidad estadística distintos, no como una lista plana de endpoints:

### Capa 1 — Dashboard en vivo ("¿cómo estamos hoy?")

**Revisión 2026-09-03 (feedback directo sobre el mockup)** — los 4 widgets
principales dejan de ser genéricos y pasan a responder 4 preguntas
distintas, sin mezclar "este mes" con "acumulado histórico":

- **`proyectadoEsteMes`** (widget principal/destacado): suma de
  `getSaldoPendiente()` de toda `Invoice PENDING`/`OVERDUE` cuyo `dueDate`
  cae en el mes actual — "cuánto debería entrar este mes si todos pagan lo
  que corresponde a este mes".
- **`cobradoEsteMes`**: suma de `Payment.amount` `CONFIRMED` con `paidAt` en
  el mes actual — lo que efectivamente ya entró.
- **`deudaDelMes`**: suma de `getSaldoPendiente()` de `Invoice OVERDUE` cuyo
  `dueDate` cae en el mes actual — la porción de lo proyectado de este mes
  puntual que ya venció y sigue sin pagarse. **Distinto de `deudaTotalAcumulada`.**
- **`deudaTotalAcumulada`**: suma de `getSaldoPendiente()` de **toda**
  `Invoice OVERDUE`, sin importar el mes — acumula deudores viejos de meses
  anteriores, no solo lo que venció este mes. Es el número que antes se
  llamaba "Deuda total" a secas y mezclaba ambas cosas.

**Flujo de caja con tendencia y comparación interanual**: cobrado real,
proyectado y fallido como serie de los últimos 12 meses, cada punto
comparado contra el mismo mes del año anterior (`vsMismoMesAñoAnterior`,
no solo contra el mes inmediato anterior) — pedido explícito: "necesito ver
también la comparación interanual". **Cada mes de la serie es clickeable**
(no un modal — navega a `GET /reports/billing/dashboard/cash-flow/{month}`,
pantalla propia de detalle, ver abajo) y **al pasar el mouse muestra el
monto exacto** (tooltip, comportamiento de UI, no de API — el dato ya viene
en la respuesta).

**Detalle de un mes puntual** (`GET /reports/billing/dashboard/cash-flow/{month}`,
pantalla nueva, no modal): desglose de en qué conceptos/carreras se
concentró lo cobrado ese mes, y la lista de `Payment` de ese mes con su
alumno — responde "¿de dónde salió este número?" sin tener que ir a
`billing-overview` alumno por alumno.

**Aging de deuda** (reporte estándar de finanzas, no inventado acá): monto
adeudado total (usa `deudaTotalAcumulada`, no `deudaDelMes`) agrupado por
antigüedad de la `Invoice` impaga más vieja de cada enrollment — `0-10 días`
(en gracia), `11-30` (`OVERDUE` reciente), `31-60` (rango de `SUSPENDED`),
`60+` (rango de `WITHDRAWN_FOR_NONPAYMENT`).

**Alumnos acercándose a la baja** (revisado 2026-09-03 — reemplaza "en
riesgo próximo"): el feedback directo del dueño del producto fue explícito
— "no próximos morosos, esos tienen 10 días para pagar; el tema son los que
se acercan al mes que no pagaron, esos sí tenemos que tener accionables y
medirlos". La lista deja de ser "va a pasar a `OVERDUE` en N días" (eso ya
es solo información, no urgencia real) y pasa a ser: enrollments cuya
`Invoice` impaga más vieja está a `suspensionAfterDays - M` días de cruzar
el umbral de `SUSPENDED` (`M` configurable, default 7) — los que están
genuinamente por perder acceso/quedar suspendidos, no los recién vencidos.
Cada fila de esta lista es candidata directa a `POST .../collections-contacts`
(el botón "Registrar contacto" del header apunta acá primero).

- **Tasa de recupero post-suspensión** (ya diseñada más abajo, "Reportes
  financieros/analíticos").

**Cada uno de los 4 widgets principales es clickeable y desglosa su propia
sumatoria** (revisión 2026-09-03 — pedido explícito: "cada widget me tiene
que permitir ingresar en él y ver el listado de datos que componen dicha
sumatoria"): no es una pantalla nueva por widget — los 4 comparten una única
pantalla de desglose paginada (mismo componente de lista que ya usa el
Constructor de reportes), parametrizada por qué widget se clickeó:

```java
public enum DashboardMetric { PROYECTADO_ESTE_MES, COBRADO_ESTE_MES, DEUDA_DEL_MES, DEUDA_TOTAL_ACUMULADA }
```

`GET /reports/billing/dashboard/summary/breakdown?metric=...` — devuelve,
para el widget pedido, la lista puntual de filas que suman el total
mostrado: `PROYECTADO_ESTE_MES`/`DEUDA_DEL_MES` listan `Invoice`
`PENDING`/`OVERDUE` (según corresponda) con `dueDate` del mes actual;
`COBRADO_ESTE_MES` lista `Payment CONFIRMED` con `paidAt` del mes actual;
`DEUDA_TOTAL_ACUMULADA` lista **toda** `Invoice OVERDUE` sin filtrar por
mes. La suma de `amount` de las filas devueltas tiene que dar exactamente
el número que mostraba el widget — es la misma query de `dashboard/summary`,
solo que sin el `SUM()` final.

### Becas y promociones — costo mensual (decisión 2026-09-03)

Pedido explícito: "dar una beca o una promo tiene un costo y tengo que
poder ver mes a mes cuánto estoy invirtiendo en becas y promos para
apalancar mis ventas". No es lectura, es una sección propia (`GET
/reports/billing/scholarships-and-promotions-cost?months=12`): suma de
`InvoiceAdjustment.signedAmount()` agrupada por mes de `appliedAt` y por
`type` (`SCHOLARSHIP` vs. `PROMOTION`, nunca mezclados en un solo número —
son dos herramientas de negocio distintas con dueños de decisión distintos,
becas las carga el Director caso a caso, promociones son campañas). Cada
punto de la serie desglosa además por carrera/curso, para poder ver "¿en
qué carrera estoy invirtiendo más en becas?".

```java
public record AdjustmentCostMonthResponse(String month, BigDecimal scholarshipCost, BigDecimal promotionCost, List<AdjustmentCostByProductResponse> byProduct) {}
public record AdjustmentCostByProductResponse(ProductRef productRef, String productName, BigDecimal scholarshipCost, BigDecimal promotionCost) {}
```

### Constructor de reportes (decisión 2026-09-03)

Pedido explícito: "la parte de reportes tiene que ser toda una sección que
me permita armar informes... poder armar listas con filtros y guardar esas
vistas". No son 2 botones de export fijos — es un constructor: el Director
elige filtros sobre una entidad base (`Invoice`/`Student`/
`CollectionsContactLog`), ve el resultado en pantalla (paginado, reusa
`Buscador`/`Paginador` ya existentes en el frontend), y puede **guardar esa
combinación de filtros** como una vista con nombre para volver a correrla
después sin re-armarla — no guarda los datos en sí (eso cambia cada vez que
se corre), guarda la definición de filtros. **Siempre trae al alumno con sus
datos de contacto** (`Person.dni`/`phoneNumber`/`email`), sin importar qué
otros filtros se hayan aplicado — pedido explícito: "obviamente trayéndonos
siempre los alumnos con sus datos".

**Vocabulario de filtros para `STUDENT_DEBT`** (revisión 2026-09-03 —
pedido explícito: "otro filtro puede ser carrera, o tipo de carrera que
puede ser curso, carrera o cursos en general... morosos último mes, morosos
1 mes, más de un mes"). `filters` sigue siendo `jsonb` libre (no se le pone
un esquema rígido en base de datos — cada `SavedReportBaseEntity` puede
sumar filtros nuevos sin migración), pero para `STUDENT_DEBT` estas son las
claves que la Fase 1 de implementación tiene que soportar de entrada:

| Clave | Valores | Qué filtra |
|---|---|---|
| `billingStanding` | `UP_TO_DATE`\|`OVERDUE`\|`SUSPENDED`\|`WITHDRAWN_FOR_NONPAYMENT` | condición de pago actual del enrollment |
| `productType` | `COURSE`\|`PROGRAM`\|`SUBSCRIPTION_TIER`\|null | "carrera" = `PROGRAM`, "curso puntual" = `COURSE`+`catalogId`, "cursos en general" = `COURSE` sin `catalogId` (todos los cursos, sin distinguir cuál) |
| `catalogId` | id del catálogo | acota `productType` a una carrera/curso puntual — se ignora si `productType` es null |
| `overdueAgingBucket` | `BUCKET_0_10`\|`BUCKET_11_30`\|`BUCKET_31_60`\|`BUCKET_60_PLUS` | mismo `DebtAgingBucket` que ya usa `dashboard/debt-aging` (abajo) — reutilizado acá en vez de inventar un segundo vocabulario de "cuán moroso": "morosos último mes" ≈ `BUCKET_11_30`, "morosos 1 mes" ≈ `BUCKET_31_60`, "más de un mes" ≈ `BUCKET_60_PLUS` |
| `minAmountOwed`/`maxAmountOwed` | `BigDecimal` | rango de `getSaldoPendiente()` acumulado del enrollment |
| `lastContactChannel` | `PHONE_CALL`\|`EMAIL`\|`WHATSAPP`\|`IN_PERSON`\|`OTHER`\|null | canal del último `CollectionsContactLog` de ese alumno, si tiene alguno |

```java
public enum DebtAgingBucket { BUCKET_0_10, BUCKET_11_30, BUCKET_31_60, BUCKET_60_PLUS }   // formalizado acá porque ahora lo usan dos consumidores: el reporte de aging y el filtro de STUDENT_DEBT — una sola fuente de verdad para "cuán moroso"

public enum SavedReportBaseEntity { STUDENT_DEBT, SCHOLARSHIPS, PROMOTIONS, COLLECTIONS_CONTACTS }

@Entity @Table(name = "saved_report_view")
public class SavedReportView {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "name", nullable = false, length = 120) private String name;   // "Morosos de Enfermería, +30 días"
    @Enumerated(EnumType.STRING) @Column(name = "base_entity", nullable = false) private SavedReportBaseEntity baseEntity;
    @Column(name = "filters", columnDefinition = "jsonb", nullable = false) private String filters;   // ver tabla de arriba para STUDENT_DEBT — jsonb libre, sin esquema rígido en DB
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "last_run_at") private LocalDateTime lastRunAt;
}
```

Endpoints: `POST /reports/billing/saved-views` (crear), `GET
/reports/billing/saved-views` (listar las del Director), `GET
/reports/billing/saved-views/{id}/run` (correr los filtros guardados contra
los datos actuales — nunca datos congelados), `GET
/reports/billing/saved-views/{id}/run?format=xlsx` (mismo resultado,
exportado). `DELETE /reports/billing/saved-views/{id}`.

**Patrón de diseño usado**: `SavedReportView` es una **Specification**
serializada (táctico DDD) — encapsula una condición de negocio ("estos son
los morosos que me interesan") como objeto propio, reutilizable/nombrable,
en vez de que cada combinación de filtros solo exista mientras dura la
sesión del Director en la pantalla.

> **Nota de alcance (2026-09-03)**: la idea de convertir una `SavedReportView`
> en una campaña de contacto gestionada (Administración trabaja la lista,
> Director revisa el resultado a fin de mes) queda **fuera de esta fase** —
> es una pieza de gestión de cobranza propia, con su propio flujo
> (asignación de contactos, seguimiento de campaña, cierre mensual), no una
> extensión chica de reporting. Se documenta como **Épica nueva** en
> `Roadmap backend/Indice.md` una vez que se defina, en vez de sumarse acá
> como si fuera parte del constructor de reportes.

### Capa 2 — Reportes exportables (presets sobre el constructor)

Pedido explícito: "reportes que va a querer exportar como plantilla de
cálculo para que sea el input de llamadas u otras cosas". Formato **XLSX**
(o CSV como alternativa más simple) — **dependencia técnica nueva**: el
proyecto no genera hojas de cálculo hoy, hay que sumar una librería
estándar (ej. Apache POI para XLSX) al backend.

**Revisión 2026-09-03**: dejan de ser 2 endpoints fijos y pasan a ser 2
`SavedReportView` **precargadas por el sistema** (seed, no editables por el
Director aunque sí duplicables como base para una vista propia) — mismo
mecanismo del constructor de arriba, para no mantener dos caminos de
"generar un listado" en paralelo:

- **Lista de morosos**: nombre, DNI, **`Person.phoneNumber`** (ya existe,
  verificado en `entity/Person.java` — sin campo nuevo que agregar), email,
  carrera/curso, monto adeudado, antigüedad de mora — para que
  Administración/Director llame o escriba.
- **Lista de alumnos al día**: nombre, email, carrera actual — para
  campañas de email marketing ofreciendo otros cursos/carreras. Cruza
  contra el catálogo completo (`Course`/`Program`) para sugerir qué **no**
  tiene todavía el alumno (upsell), no solo listar quién está al día.

### Capa 3 — Análisis correlacional (accionables de más largo plazo)

**Advertencia honesta, documentada a propósito**: correlación
precio↔bajas/altas y estacionalidad de inscripciones por plazo son
completamente calculables con los datos que ya existen (`PriceRevision` +
fechas de alta/baja de enrollments), pero **con el volumen de datos que va
a tener la institución al principio, estos números van a ser poco
significativos estadísticamente** — se diseña el cálculo igual (el dato
está, la query es válida), pero se documenta la advertencia para que nadie
tome una decisión grande con 3 meses de datos como si fuera una muestra
robusta.

- **Efecto de cambios de precio sobre altas/bajas**: para cada
  `PriceRevision` con `effectiveFrom` pasado, compara el volumen de altas
  (`ProgramEnrollment`/`CourseEnrollment` creados) y bajas
  (`WITHDRAWN`/`WITHDRAWN_FOR_NONPAYMENT`) en la ventana de N días antes vs.
  N días después de esa fecha — correlación, no causalidad, y se etiqueta
  como tal en la respuesta.
- **Estacionalidad**: altas/bajas agregadas por mes del año, cruzadas por
  carrera/curso — para detectar en qué plazos hay más demanda o más
  abandono.
- **Efectividad de una acción de cobranza** (ej. "llamé y ofrecí 10% a los
  morosos de agosto, ¿cuántos pagaron después?"): **no se puede medir sin
  registrar que la acción pasó** — es la pieza nueva de abajo,
  `CollectionsContactLog`. Sin esto, "efectividad" sería una pregunta sin
  datos para responder, no un cálculo real.

### `CollectionsContactLog` (tabla `collections_contact_log`) — pieza nueva

Bitácora chica de gestión de cobranza — permite, más adelante, cruzar
"de los alumnos que contactamos, cuántos pagaron en los siguientes N días"
en vez de que la efectividad de un llamado/oferta quede solo en la memoria
de quien lo hizo.

```java
public enum CollectionsContactChannel { PHONE_CALL, EMAIL, WHATSAPP, IN_PERSON, OTHER }
public enum CollectionsContactOutcome { PROMISED_PAYMENT, REQUESTED_DISCOUNT, NO_ANSWER, REFUSED, OTHER }

@Entity @Table(name = "collections_contact_log")
public class CollectionsContactLog {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "student_id", nullable = false) private Student student;
    @Enumerated(EnumType.STRING) @Column(name = "channel", nullable = false) private CollectionsContactChannel channel;
    @Column(name = "offered_discount", columnDefinition = "jsonb") private MonetaryAdjustmentValue offeredDiscount;   // nullable — solo si se ofreció algo concreto, mismo Value Object de siempre (Fase 6.1)
    @Enumerated(EnumType.STRING) @Column(name = "outcome", nullable = false) private CollectionsContactOutcome outcome;
    @Column(name = "notes", length = 1000) private String notes;
    @ManyToOne(optional = false) @JoinColumn(name = "contacted_by_id", nullable = false) private Person contactedBy;
    @Column(name = "contacted_at", nullable = false) private LocalDateTime contactedAt;
}
```

No dispara nada automático (no crea un `InvoiceAdjustment` solo por
`offeredDiscount` — si la oferta se concreta, Administración/Director la
carga aparte como un ajuste real, esto es solo el registro de que se
ofreció). El reporte de efectividad (`GET /reports/billing/collections-effectiveness`)
cruza cada `CollectionsContactLog` contra si esa `Invoice`/enrollment pasó a
`PAID`/`UP_TO_DATE` dentro de una ventana configurable después del
contacto.

**Patrón de diseño usado**: ninguno nuevo — mismo criterio de auditoría
explícita ya usado en todo el módulo (`grantedBy`, `cancelledBy`, acá
`contactedBy`), y reutiliza `MonetaryAdjustmentValue` (Fase 6.1) en vez de
inventar una segunda forma de expresar "porcentaje o monto fijo".

## Repositorios

- `BatchExecutionLogRepository`: `findTopByJobNameOrderByExecutionDateDesc(jobName)`.
- `BillingDailySnapshotRepository`: `findBySnapshotDate(date)`.
- `CollectionsContactLogRepository`: `findByStudentId`, `findByContactedAtBetween` (para el reporte de efectividad).

## DTOs

Ver `StudentProductsResponse`/`ProductResponse`/`PaymentPlanSummary`/`ProductRef`
arriba, más:
```java
public record PaymentBreakdownResponse(
        Long paymentId, BigDecimal totalAmount, String method, LocalDateTime paidAt,
        List<PaymentBreakdownInvoiceResponse> invoices) {}   // una fila por cada Invoice que este Payment ayudó a saldar
public record PaymentBreakdownInvoiceResponse(
        Long invoiceId, String period, BigDecimal baseAmount, BigDecimal totalAdjustments,
        BigDecimal netAmount, BigDecimal amountAppliedByThisPayment, List<PriceBreakdownLineResponse> adjustments) {}
```

**Desglose de un pago agrupado** (pedido explícito: "si hizo un pago
semestral con descuento porque tenía 3 cuotas con descuento, tengo que poder
ver que las primeras 3 tenían 10% y las otras 3 no"): recorre las
`PaymentAllocation` de ese `Payment` (Fase 6.2) y arma, para cada `Invoice`
referenciada, el mismo desglose de ajustes que ya usa `price-breakdown`
(Fase 6.2). No es un cálculo nuevo.

## Endpoints y autorización

```
GET    /students/{id}/products                                                    -> 200  ADMINISTRATIVO|DIRECTOR
GET    /payments/{id}/breakdown                                                   -> 200  ADMINISTRATIVO|DIRECTOR
GET    /me/payments/{id}/breakdown                                                -> 200  autoservicio alumno
GET    /reports/billing/batch-executions?jobName=...                              -> 200  ADMINISTRATIVO|DIRECTOR

# Reporting (todos de solo lectura, ADMINISTRATIVO|DIRECTOR salvo que se indique lo contrario)
GET    /students/{id}/billing-overview                                            -> 200  (completa la de Fase 6.3 — junta Invoice+adjustments+allocations, Payment incl. REJECTED, FiscalInvoice, Scholarship, CreditNote, Promotion/redemptions, lostPromotionBenefits, billingStanding de cada enrollment)
GET    /reports/billing/students?standing=OVERDUE&period=2026-08                  -> 200
GET    /reports/billing/scholarships?status=active                                -> 200
GET    /reports/billing/discounts?from=...&to=...                                 -> 200
GET    /reports/billing/payment-plan-history/{enrollmentId}                       -> 200
GET    /reports/billing/reenrollment-churn?year=2026                              -> 200

# Capa 1 — Dashboard en vivo (decisión 2026-09-03, revisada tras feedback sobre el mockup)
GET    /reports/billing/dashboard/summary                                        -> 200  proyectadoEsteMes, cobradoEsteMes, deudaDelMes, deudaTotalAcumulada — los 4 widgets principales, un solo request
GET    /reports/billing/dashboard/summary/breakdown?metric=...                   -> 200  filas que componen la sumatoria de un widget puntual (paginado) — cada widget es clickeable (revisión 2026-09-03)
GET    /reports/billing/dashboard/cash-flow?months=12                             -> 200  serie mensual: cobrado/proyectado/fallido + vsMismoMesAñoAnterior, últimos N meses
GET    /reports/billing/dashboard/cash-flow/{month}                              -> 200  detalle de un mes puntual: desglose por producto + lista de Payment con alumno (pantalla propia, no modal)
GET    /reports/billing/dashboard/debt-aging                                      -> 200  deudaTotalAcumulada agrupada por antigüedad (0-10/11-30/31-60/60+ días)
GET    /reports/billing/dashboard/approaching-withdrawal?daysBeforeThreshold=7    -> 200  enrollments a M días de cruzar suspensionAfterDays — reemplaza "at-risk" (revisión 2026-09-03, ver texto arriba)
GET    /reports/billing/dashboard/scholarships-and-promotions-cost?months=12     -> 200  serie mensual de costo, SCHOLARSHIP y PROMOTION separados, con desglose por producto
GET    /reports/billing/analytics?from=...&to=...                                 -> 200  liquidez, morosidad histórica, recupero post-suspensión

# Constructor de reportes (decisión 2026-09-03)
POST   /reports/billing/saved-views                 CreateSavedReportViewRequest -> 201  DIRECTOR
GET    /reports/billing/saved-views                                              -> 200  DIRECTOR
GET    /reports/billing/saved-views/{id}/run                                     -> 200  DIRECTOR (paginado)
GET    /reports/billing/saved-views/{id}/run?format=xlsx                         -> 200  DIRECTOR
DELETE /reports/billing/saved-views/{id}                                         -> 204  DIRECTOR

# Capa 3 — Análisis correlacional (decisión 2026-09-03, resultados etiquetados "correlación, no causalidad")
GET    /reports/billing/analytics/price-change-impact/{priceRevisionId}?windowDays=30   -> 200  DIRECTOR
GET    /reports/billing/analytics/seasonality?year=2026                          -> 200  DIRECTOR
GET    /reports/billing/collections-effectiveness?windowDays=15                  -> 200  DIRECTOR

# Bitácora de gestión de cobranza (decisión 2026-09-03)
POST   /students/{id}/collections-contacts          CreateCollectionsContactLogRequest -> 201  ADMINISTRATIVO|DIRECTOR
GET    /students/{id}/collections-contacts                                       -> 200  ADMINISTRATIVO|DIRECTOR
```

**Vista 360° por alumno** (`GET /students/{id}/billing-overview`): junta en
una sola respuesta todas las `Invoice` (con `InvoiceAdjustment`/`PaymentAllocation`
expandidas, incluidas las ad-hoc), todos los `Payment` (incluidos los
`REJECTED`), toda `FiscalInvoice` emitida, toda `Scholarship` vigente o
vencida, todo `CreditNote`, toda `Promotion` de la que califica con sus
`PromotionRedemption`, `lostPromotionBenefits`, y el `billingStanding` actual
de cada enrollment — mismos datos que el mockup [[Administrativo ·
Facturación]], ampliada. El endpoint ya se declaró en Fase 6.3 con el
`billingStanding`; acá se completa con el resto de las secciones que
dependen de fases posteriores (becas, promociones, créditos, fiscal).

**Búsqueda de alumnos por condición de pago y mes**: filtra por
`billingStanding` y por mes de referencia — para "morosos de agosto", filtra
enrollments cuya `Invoice` de `period=2026-08` está `OVERDUE` a la fecha de
corte pedida (el estado *en ese mes*, no el actual).

**Flujo de fondos (Capa 1 — `GET /reports/billing/dashboard/cash-flow`)**:
serie mensual de los últimos `months` meses (default 12). *Cobrado real* =
suma de `Payment.amount` `CONFIRMED` agrupado por mes de `paidAt`.
*Proyectado* = suma de `getSaldoPendiente()` de `Invoice PENDING`/`OVERDUE`
agrupado por `dueDate`, solo meses futuros. *Fallido* = suma de
`Payment.amount` `REJECTED` agrupado por mes — expuesto aparte, nunca
mezclado con lo cobrado real. Cada punto de la serie compara además contra
el mes anterior (`deltaVsMesAnterior`).

**Aging de deuda (Capa 1 — `GET /reports/billing/dashboard/debt-aging`)**:
monto adeudado total agrupado en 4 buckets por antigüedad de la `Invoice`
impaga más vieja de cada enrollment — `0-10`/`11-30`/`31-60`/`60+` días
desde `dueDate`. Reporte estándar de finanzas (aging report), no un cálculo
inventado para este proyecto.

**Alumnos en riesgo próximo (Capa 1 — `GET /reports/billing/dashboard/at-risk`)**:
enrollments cuya `Invoice` impaga más vieja va a superar `gracePeriodDays`
(pasar a `OVERDUE`) dentro de los próximos `daysAhead` días si no se paga —
proactivo: para contactar antes de que se atrasen, no un listado de los que
ya están atrasados (eso es la Capa 2, lista de morosos).

**Exports XLSX (Capa 2)** — requiere sumar una librería de generación de
hojas de cálculo al backend (ej. Apache POI), dependencia técnica nueva de
esta fase:
- `debtors`: nombre, DNI, `phoneNumber`, email, carrera/curso, monto
  adeudado, antigüedad — por fila, un alumno moroso.
- `up-to-date-students`: nombre, email, carrera actual, y una columna de
  "cursos que no tiene" (`Course`/`Program` del catálogo menos lo que ya
  cursa) — para campañas de email marketing ofreciendo otros cursos.

**Análisis correlacional (Capa 3)** — cada respuesta incluye explícito
`disclaimer: "correlación, no causalidad — resultado poco significativo con
bajo volumen de datos"` como campo del DTO, no solo en la documentación:
- `price-change-impact/{priceRevisionId}`: compara altas y bajas de
  enrollments en la ventana de `windowDays` antes vs. después de
  `effectiveFrom` de esa `PriceRevision`.
- `seasonality`: altas/bajas agregadas por mes del año, por carrera/curso.
- `collections-effectiveness`: para cada `CollectionsContactLog`, si el
  `Student` (o el enrollment específico si el contacto lo distingue) pasó a
  `PAID`/`UP_TO_DATE` dentro de `windowDays` después de `contactedAt` —
  tasa de conversión por `channel`/`outcome`.

**Reportes financieros/analíticos (ya existente)**: liquidez (cobrado real /
proyectado del período), tasa de morosidad histórica (`OVERDUE` / total
vencidas), tasa de recupero post-suspensión (de los que llegaron a
`SUSPENDED`, qué % volvió a `UP_TO_DATE` vs. qué % terminó dado de baja).

**Recurrencia de pagos por enrollment**: historial completo de
`PaymentPlanSelection` de un enrollment puntual.

**Altas y bajas múltiples en el año**: por alumno, cuenta ciclos de
`WITHDRAWN_FOR_NONPAYMENT` seguidos de reincorporación.

Todos calculados **on-demand con queries agregadas** (`SUM`/`COUNT` con
`GROUP BY`) — no se persiste ningún dato pre-calculado en esta fase; si el
volumen lo justifica más adelante, candidato a vista materializada (mismo
criterio de [[Decisiones de infraestructura]]: solo cuando hay un caso
concreto medido, no preventivo).

## DTOs — dashboard financiero (decisión 2026-09-03)

```java
public record DashboardSummaryResponse(BigDecimal proyectadoEsteMes, BigDecimal cobradoEsteMes, BigDecimal deudaDelMes, BigDecimal deudaTotalAcumulada) {}
public record DashboardMetricBreakdownResponse(String metric, BigDecimal total, List<DashboardMetricBreakdownRowResponse> rows) {}
public record DashboardMetricBreakdownRowResponse(Long studentId, String studentName, ProductRef productRef, String productName, BigDecimal amount, String reference) {}   // reference: period de la Invoice o fecha del Payment, según el metric
public record CashFlowMonthResponse(String month, BigDecimal collected, BigDecimal projected, BigDecimal failed, BigDecimal deltaVsPreviousMonth, BigDecimal vsMismoMesAñoAnterior) {}
public record CashFlowMonthDetailResponse(String month, List<CashFlowMonthDetailByProductResponse> byProduct, List<CashFlowMonthPaymentResponse> payments) {}
public record CashFlowMonthDetailByProductResponse(ProductRef productRef, String productName, BigDecimal collected) {}
public record CashFlowMonthPaymentResponse(Long paymentId, Long studentId, String studentName, BigDecimal amount, LocalDateTime paidAt) {}
public record DebtAgingResponse(BigDecimal bucket0To10, BigDecimal bucket11To30, BigDecimal bucket31To60, BigDecimal bucket60Plus) {}
public record ApproachingWithdrawalEnrollmentResponse(Long enrollmentId, Long studentId, String studentName, String productName, Integer daysUntilWithdrawal, BigDecimal amount) {}   // reemplaza AtRiskEnrollmentResponse — decisión 2026-09-03
public record AdjustmentCostMonthResponse(String month, BigDecimal scholarshipCost, BigDecimal promotionCost, List<AdjustmentCostByProductResponse> byProduct) {}
public record AdjustmentCostByProductResponse(ProductRef productRef, String productName, BigDecimal scholarshipCost, BigDecimal promotionCost) {}
public record CorrelationDisclaimer(String text) {}   // "correlación, no causalidad — resultado poco significativo con bajo volumen de datos", incluido en cada respuesta de Capa 3
public record PriceChangeImpactResponse(Long priceRevisionId, Integer enrollmentsBeforeWindow, Integer enrollmentsAfterWindow, Integer withdrawalsBeforeWindow, Integer withdrawalsAfterWindow, CorrelationDisclaimer disclaimer) {}
public record CollectionsEffectivenessResponse(String channel, String outcome, Integer totalContacts, Integer paidWithinWindow, BigDecimal conversionRate, CorrelationDisclaimer disclaimer) {}
public record CreateCollectionsContactLogRequest(@NotNull CollectionsContactChannel channel, MonetaryAdjustmentValueRequest offeredDiscount, @NotNull CollectionsContactOutcome outcome, String notes) {}
public record CollectionsContactLogResponse(Long id, Long studentId, String channel, String offeredDiscountDescription, String outcome, String notes, String contactedByName, LocalDateTime contactedAt) {}
public record CreateSavedReportViewRequest(@NotBlank String name, @NotNull SavedReportBaseEntity baseEntity, @NotNull Map<String, Object> filters) {}
public record SavedReportViewResponse(Long id, String name, String baseEntity, Map<String, Object> filters, String createdByName, LocalDateTime createdAt, LocalDateTime lastRunAt) {}
```

## Migración (resto de `V23`)

```sql
create table batch_execution_log (...);
create table billing_daily_snapshot (...);
create table collections_contact_log (
    id bigint generated by default as identity,
    student_id bigint not null, channel varchar(20) not null,
    offered_discount jsonb, outcome varchar(30) not null, notes varchar(1000),
    contacted_by_id bigint not null, contacted_at timestamp(6) not null,
    primary key (id),
    constraint fk_ccl_student foreign key (student_id) references student,
    constraint fk_ccl_contacted_by foreign key (contacted_by_id) references person
);
create table saved_report_view (
    id bigint generated by default as identity,
    name varchar(120) not null, base_entity varchar(30) not null, filters jsonb not null,
    created_by_id bigint not null, created_at timestamp(6) not null, last_run_at timestamp(6),
    primary key (id),
    constraint fk_srv_created_by foreign key (created_by_id) references person
);
-- Seed: las 2 vistas precargadas de Capa 2 ("Lista de morosos", "Alumnos al día"), creadas por el
-- primer Director/usuario del sistema, para que el constructor no arranque vacío.
```

(El resto del DDL de `V23` ya está cubierto por las fases 6.1-6.10 — esta
fase agrega estas tres tablas de observabilidad/analítica.)

## Tests

Consolida los tests restantes de la spec original que no encajaban en
ninguna fase de dominio puntual, o que verifican comportamiento cross-fase:

50. `churnDeReinscripciónCuentaLosCiclosCorrectos` — alumno con 3 ciclos `WITHDRAWN_FOR_NONPAYMENT` seguidos de reincorporación en el mismo año → `GET /reports/billing/reenrollment-churn?year=2026` devuelve `3`.
51. `historialDePlanDePagoDevuelveLosTramosEnOrden` — un `ProgramEnrollment` con `PaymentPlanSelection` semestre 1 `UPFRONT` y semestre 2 `MONTHLY` → `GET /reports/billing/payment-plan-history/{id}` devuelve los dos tramos en orden cronológico con sus fechas de vigencia.
52. `reportesDeRecurrenciaYChurnRequierenRolDeStaff` — ambos endpoints autenticados como `Alumno` (no staff) → 403.
84. `rechazoQueLlegaDespuésDeUnaAprobaciónSeIgnora` — webhook `APPROVED` (`10:00`) procesado; después llega `REJECTED` (`09:55`, más viejo) → `IGNORED_OUT_OF_ORDER`, `Payment` sigue `CONFIRMED`. (Ejercita `IncomingWebhookLog`, Fase 6.9.)
85. `aprobaciónQueLlegaDespuésDeUnRechazoSíSeAplicaSiEsMásNueva` — webhook `REJECTED` (`09:00`), después `APPROVED` (`09:05`, más nuevo) → se aplica, `Payment` pasa a `CONFIRMED`.
88. `pagoParcialElMismoDíaDelVencimientoDejaElRecargoSobreElSaldoRestante` — recargo sobre saldo neto real, no sobre el original. (Ejercita Fase 6.3.)
89. `matrículaVencidaEmpujaAlEnrollmentASuspendidoYDetieneLaGeneraciónDeCuotas` — confirma que la regla general de suspensión ya cubre el caso "matrícula gatea cuotas", sin regla especial.
90. `becaRetroactivaSobreCuotasPendientesLasAjustaDeInmediato` — Fase 6.4.
91. `becaRetroactivaSobreCuotasYaPagadasGeneraCréditoPorLaDiferencia` — Fase 6.4 + 6.6.
92. `sweepProcesaEnPáginasYUnaFilaFallidaNoAbortaElResto` — lote de 250 con una fila corrupta → `BatchExecutionLog.status=PARTIAL_FAILURE`, `recordsProcessed=249`, `recordsFailed=1`.
93. `corridaExitosaQuedaRegistradaEnBatchExecutionLogConsultablePorReporting` — `GET /reports/billing/batch-executions?jobName=...` devuelve la corrida más reciente.
94. `losAjustesSiguenSiendoOrdenIndependientesNoSecuenciales` — confirma el modelo aditivo (Fase 6.1), no el secuencial rechazado.
95. `dosDerechosDeExamenEnElMismoMesSiguenSinChocarTrasElCambioDeDdl` — repite el test 77 (Fase 6.7) tras los cambios de esta ronda.
96. `keysetPaginationProcesaLas400CuotasSinSaltearNinguna` — 400 `Invoice PENDING`, página 200 → las 400 terminan `OVERDUE`, `candidatesFound == recordsProcessed == 400`. (Fase 6.3 + `BatchExecutionLog`.)
97. `dosCorridasConcurrentesDelMismoSweepNoDuplicanElRecargo` — cada `Invoice` recibe como máximo un `SURCHARGE`.
98. `webhookConMismoExternalReferenceYDistintoProviderEventIdNoSeConsideraDuplicado` — Fase 6.9.
99. `webhookConMismoProviderEventIdRepetidoEsNoOp` — Fase 6.9.
100. `snapshotDiarioSeCalculaUnaVezPorFechaYNoSePisaSiYaExiste` — `BillingDailySnapshotJob` corrido dos veces el mismo día no duplica ni pisa.
101. `examenAdHocConMateriaYMesaDeExamenQuedaTrazableEnLaVista360` — `Invoice(EXAM_RIGHT)` con `subjectId`/`examBoardRegistrationId` → aparece en `GET /students/{id}/billing-overview`.
102. `bajaUpfrontElMesDeLaBajaCuentaComoConsumidoSinProrratear` — Fase 6.6.
103. `cambiarDeMonthlyAUpfrontConDeudaOverdueVigenteNoBloqueaLaElección` — la respuesta de `POST .../payment-plan` (Fase 6.1) incluye `billingStanding` para que la UI muestre advertencia.
104. `becaRetroactivaSobreOverdueConRecargoNoRecalculaElRecargoViejo` — Fase 6.4.
105. `dosAdministrativosOtorganDescuentoALaMismaCuotaEnParaleloNoDuplicaElAjuste` — Fase 6.2 (lock pesimista extendido a ajustes).
106. `dosConsumosConcurrentesDeLaMismaCreditNoteNoDejanSaldoNegativo` — ya cubierto en Fase 6.6, referenciado acá por completitud.
107. `percentageAmountResuelveSiempreConEscalaDosYRedondeoHalfUp` — `PercentageAmount(0.335).resolve(new BigDecimal("100.005"))` → siempre `scale=2`, `HALF_UP`. (Fase 6.1, Value Object.)
121. `pagoSemestralConTresCuotasConDescuentoYTresSinSeVeDiscriminadoEnElDesglose` — `GET /payments/{id}/breakdown` (arriba).
124. `cerrarUnaPromociónRegistraQuiénYCuándoLaLoseró` — `closedBy`/`closedAt` (Fase 6.5), referenciado acá por ser parte del bloque de tests de auditoría.
125. `elStatusDeUnaInvoiceCambiaYUpdatedAtLoRefleja` — `updatedAt` cambia con cada transición, `createdAt` nunca se toca.
126. `unaBecaOtorgadaConValidFromRetroactivoRegistraLaFechaRealDeOtorgamientoPorSeparado` — `grantedAt` vs. `validFrom` conviven sin pisarse.
127. `unPagoDeMercadoPagoConCuotasDeTarjetaGuardaElDatoInformativoSinAfectarLaFacturación` — `cardInstallments` informativo, la `Invoice` queda `PAID` por el monto total exacto.
128. `desglosarUnaInvoiceMuestraQuiénAplicóCadaAjusteOQueFueElSistema` — `price-breakdown` distingue acción humana de automática.
131. `métricasDeIntentoYÉxitoQuedanParejasEnUnaCorridaSinFallos` — 5 enrollments a `SUSPENDED` sin errores → `billing_suspension_attempt_total` y `_success_total` suben ambos en 5.

**Dashboard financiero del Director (decisión 2026-09-03, nuevos)**:
146. `flujoDeCajaDevuelveSerieMensualConDeltaVsMesAnterior` — 3 meses de `Payment CONFIRMED`/`Invoice PENDING` futura/`Payment REJECTED` con montos distintos → `GET .../dashboard/cash-flow?months=3` devuelve 3 puntos, cada uno con su `deltaVsPreviousMonth` correcto.
147. `agingDeDeudaClasificaCorrectamenteEnLosCuatroBuckets` — 4 `Invoice OVERDUE` de distinta antigüedad (5, 20, 45, 90 días) → cada una cae en su bucket (`0-10`/`11-30`/`31-60`/`60+`) del `GET .../dashboard/debt-aging`.
148. `alumnosAcercándoseALaBajaNoIncluyeAUnoReciénVencido` — un enrollment con `Invoice OVERDUE` desde hace `suspensionAfterDays - 3` días → aparece en `approaching-withdrawal?daysBeforeThreshold=7`; uno vencido hace solo `gracePeriodDays + 1` días (recién `OVERDUE`) no aparece — la lista es sobre acercarse a `SUSPENDED`, no sobre entrar en mora.
149. `exportDeMorososIncluyeTeléfonoYAntigüedad` — `GET .../exports/debtors?format=xlsx` autenticado como `DIRECTOR` → archivo XLSX con una fila por alumno moroso, columna `phoneNumber` poblada desde `Person`.
150. `exportDeMorososRechazaAAdministrativo` — mismo endpoint autenticado como `ADMINISTRATIVO` → 403 (exports son `DIRECTOR` únicamente).
151. `impactoDeCambioDePrecioIncluyeElDisclaimerDeCorrelación` — `GET .../price-change-impact/{id}` → la respuesta siempre trae `disclaimer.text` no vacío, sin importar el resultado numérico.
152. `administrativoRegistraUnContactoDeCobranzaConDescuentoOfrecido` — `POST /students/{id}/collections-contacts` con `channel=PHONE_CALL`, `offeredDiscount={percentage: 0.1}`, `outcome=PROMISED_PAYMENT` → se crea el `CollectionsContactLog`, no se crea ningún `InvoiceAdjustment` (el descuento ofrecido no se aplica solo).
153. `efectividadDeCobranzaCuentaSoloLosQuePagaronDentroDeLaVentana` — dos `CollectionsContactLog` con `channel=PHONE_CALL`; uno de los dos alumnos paga a los 5 días, el otro a los 20 → con `windowDays=15`, `collections-effectiveness` cuenta 1 de 2 como convertido (50%), no 2 de 2.
154. `resumenDelDashboardDistingueDeudaDelMesDeDeudaAcumulada` — un alumno con `Invoice OVERDUE` de este mes ($10.000) y otro alumno con `Invoice OVERDUE` de hace 3 meses ($8.000) → `dashboard/summary` devuelve `deudaDelMes=$10.000` y `deudaTotalAcumulada=$18.000`, nunca el mismo número en los dos campos.
155. `flujoDeCajaIncluyeComparaciónConElMismoMesDelAñoAnterior` — `Payment CONFIRMED` de agosto 2025 por $900.000 y de agosto 2026 por $1.180.000 → el punto de agosto 2026 en la serie trae `vsMismoMesAñoAnterior` reflejando ese +31%.
156. `detalleDeUnMesDevuelveElDesglosePorProductoYLaListaDePagos` — 3 `Payment` de distintos alumnos/productos en el mismo mes → `GET .../dashboard/cash-flow/{month}` devuelve el desglose agrupado por `productRef` y la lista de los 3 pagos con su alumno.
157. `costoDeBecasYPromocionesSeparaLosDosTiposSinMezclarlos` — un mes con `InvoiceAdjustment(SCHOLARSHIP, $5.000)` y otro `InvoiceAdjustment(PROMOTION, $3.000)` → `scholarships-and-promotions-cost` devuelve `scholarshipCost=$5.000` y `promotionCost=$3.000` en el mismo punto, nunca sumados en un solo número.
158. `directorGuardaUnaVistaDeReporteYPuedeVolverACorrerla` — `POST /reports/billing/saved-views` con filtros de morosos de una carrera puntual → se crea la `SavedReportView`; `GET .../saved-views/{id}/run` devuelve el resultado actual (no un snapshot congelado del momento de creación) — un alumno que pagó después de crear la vista ya no aparece al re-correrla.
159. `administrativoNoPuedeCrearNiCorrerVistasGuardadas` — `POST`/`GET /reports/billing/saved-views` autenticado como `ADMINISTRATIVO` → 403 en ambos.
160. `desgloseDeUnWidgetSumaExactamenteElTotalQueMostrabaElWidget` — con los mismos datos del test 154 (`deudaDelMes=$10.000`, `deudaTotalAcumulada=$18.000`) → `GET .../dashboard/summary/breakdown?metric=DEUDA_DEL_MES` devuelve filas cuya suma de `amount` da exactamente `$10.000`, y `metric=DEUDA_TOTAL_ACUMULADA` da exactamente `$18.000` — nunca la misma lista para los dos.

## Verificación

- [ ] Migración corre limpia (última porción de `V23`, después de todas las
      fases anteriores).
- [ ] `GET /students/{id}/products` refleja `billingStanding` y saldo
      pendiente real de cada producto.
- [ ] Todos los reportes son on-demand (sin tablas de pre-cálculo nuevas
      salvo `BillingDailySnapshot`, que es append-only por diseño).
- [ ] `BatchExecutionLog.candidatesFound == recordsProcessed + recordsFailed`
      siempre — alerta si no.
- [ ] Toda la suite de tests de la spec técnica original (1-131) queda
      cubierta por alguna de las 12 fases — ningún test huérfano.
- [ ] Los exports XLSX de Capa 2 son `DIRECTOR` únicamente (no
      `ADMINISTRATIVO`) — dato sensible (teléfono, monto adeudado) para
      llevarse fuera del sistema.
- [ ] Cada respuesta de Capa 3 (análisis correlacional) incluye el
      `disclaimer` de "correlación, no causalidad" — nunca se presenta como
      una conclusión estadística firme.
- [ ] `CollectionsContactLog` nunca crea un `InvoiceAdjustment` por sí
      solo — el descuento ofrecido es un registro, no una aplicación
      automática.
- [ ] `deudaDelMes` y `deudaTotalAcumulada` nunca dan el mismo valor salvo
      que coincida por casualidad — son dos queries distintas, no un alias.
- [ ] `SavedReportView.run` siempre consulta datos actuales, nunca un
      snapshot congelado al momento de guardar el filtro.
- [ ] `dashboard/summary/breakdown?metric=X` suma exactamente el número que
      `dashboard/summary` mostró para ese mismo widget — misma query, sin el
      `SUM()` final, nunca una lista aproximada o de otro período.
- [ ] Tests 146-160 en verde.
