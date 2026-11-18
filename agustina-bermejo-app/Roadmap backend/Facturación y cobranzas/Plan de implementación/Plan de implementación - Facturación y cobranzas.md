---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: en migración desde la spec narrativa
---

# Plan de implementación — Facturación y cobranzas (Fase 6)

Índice maestro de las specs por feature de la Fase 6. Reemplaza, para efectos de
**implementación**, a [[Spec técnica - Facturación y cobranzas]] y
[[Spec funcional - Facturación y cobranzas]] — esos dos documentos siguen siendo
la fuente de diseño y quedan como referencia narrativa/histórica (con las
decisiones y el porqué de cada una), pero un agente que va a programar una fase
puntual debe leer **solo el documento de esa fase acá abajo**, no las specs
completas.

## Reconciliación con Épica 8 (2026-09-03)

Al auditar la migración se descubrió que **[[Épica 8 - Gestión financiera
avanzada (precios, mora y dashboard del Director)]]** (roadmap frontend) es
un segundo diseño de facturación, con su Fase 1 ya **implementada y
mergeada** ([PR #25](https://github.com/Gabriel030/agustina-bermejo-app/pull/25),
`FeeSchedule`/`LateFeePolicy`/`BillingPeriod`/`Discount`/`Promotion`/
`PaymentReceipt`), construida **sobre el `Invoice`/`Payment` viejo** que esta
Fase 6 iba a eliminar (Fase 6.0). Confirmado con el dueño del producto: **la
Épica 8 queda obsoleta, gana esta Fase 6** — hay que revertir/reemplazar lo
mergeado de Épica 8 Fase 1 (no solo el `Invoice` de Fase 4) como parte de
[[Fase 6.0 - Baja del sistema viejo]], y no implementar las Fases 2-4 de
Épica 8 (diseñadas pero no implementadas).

De esa reconciliación surgieron features reales que Fase 6 no tenía y se
agregaron: **cohortes de carrera** (2 por año, matrícula de la segunda al
50% automático — [[Fase 6.1 - Núcleo de facturación]]), **`BillingPeriod`**
(ventana informativa de emisión — Fase 6.1), **`PaymentReceipt`** (comprobante
subido por el Alumno, revisado por Administración — [[Fase 6.2 - Pagos y
allocations]]), y dos correcciones sobre decisiones ya tomadas en esta
sesión: **suspensión/baja con criterio doble** (días O cantidad de cuotas
`OVERDUE`, Fase 6.3) reemplaza el criterio de un solo eje, y **solo el
Director otorga becas/descuentos/promociones/política de precios** —
Administrativo opera dentro de esas reglas, no las define (ver "Convenciones
compartidas" abajo).

## Método de migración (por qué este documento existe)

Las specs técnica/funcional se escribieron en orden cronológico de diseño (una
decisión atrás de la otra, por ronda de auditoría) — perfecto para entender el
razonamiento, pero inmanejable como contexto para programar: para tocar una sola
entidad hay que leer decisiones, tests y DTOs esparcidos en 2000+ líneas.

Cada fase de abajo es un documento autocontenido: entidades exactas, servicios,
DTOs, endpoints, migraciones y tests que le corresponden, con las decisiones
citadas por número (no repetidas — el motivo completo sigue viviendo en la spec
técnica). A medida que el contenido de la spec técnica/funcional se copia a una
fase, se marca en el documento origen con:

> 🔷 **[MIGRADO → Fase 6.X]** — ver `Fase 6.X - <nombre>`

inmediatamente debajo del heading de la sección migrada. Cuando **todo** el
documento origen esté marcado, no queda contenido huérfano sin fase asignada.

## Fases

| Fase | Nombre | Contenido | Estado |
|---|---|---|---|
| [[Fase 6.0 - Baja del sistema viejo]] | Baja del sistema viejo | Eliminar `Invoice`/`Payment`/`PaymentStanding` (Fase 4), migración `V42` (no `V22`, ver reconciliación en la nota de fase), re-cablear `GraduationRequest.verificarDeuda` | ✅ migrado y ✅ **implementado en código** (verificado 2026-09-04, 398 tests en verde) |
| [[Fase 6.1 - Núcleo de facturación]] | Núcleo de facturación | `PriceRevision`, `ProgramYearBillingTemplate`, `ProgramCohort`, `BillingPeriod`, `PaymentPlanOption`/`Selection`, `Invoice`, `MonetaryAdjustmentValue`, `InvoiceAdjustment`, `InvoiceFactory`, `InvoiceGenerationService` | ✅ migrado y ✅ **implementado en código** (verificado 2026-09-04, ver reconciliación en la nota de fase — `TUITION`→`RECURRING_FEE`, autoservicio de payment-plan cerrado) |
| [[Fase 6.2 - Pagos y allocations]] | Pagos y allocations | `Payment`, `PaymentAllocation`, `PaymentReceipt`, `PaymentService`, lock pesimista, `CollectionsPolicy` | ✅ migrado y ✅ **implementado en código** (verificado 2026-09-04, [PR #36](https://github.com/Gabriel030/agustina-bermejo-app/pull/36) — ver reconciliación en la nota de fase) |
| [[Fase 6.3 - Mora, suspensión y baja automática]] | Mora, suspensión y baja | `EnrollmentBillingStanding`, `InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`, `BillableEnrollment` | ✅ migrado y ✅ **implementado en código** (verificado 2026-09-04 — ver reconciliación en la nota de fase) |
| [[Fase 6.4 - Becas, descuentos y deuda global]] | Becas, descuentos y deuda global | `Scholarship`, `StudentDebtResolutionService`, deuda global (decisión 62) | ✅ migrado |
| [[Fase 6.5 - Promociones]] | Promociones | `Promotion`, `PromotionBenefit`, `PromotionRedemption` | ✅ migrado |
| [[Fase 6.6 - Notas de crédito]] | Notas de crédito | `CreditNote`, `CreditApplication`, `EnrollmentWithdrawalCreditService` | ✅ migrado |
| [[Fase 6.7 - Conceptos ad-hoc]] | Conceptos ad-hoc | `InvoiceFactory.crearAdHoc`, `FeeType` ad-hoc, vínculo a `Subject`/`ExamBoardRegistration` | ✅ migrado |
| [[Fase 6.8 - Facturación electrónica ARCA]] | Facturación electrónica ARCA | `FiscalInvoice`, `ArcaInvoiceEmitter`, `ArcaSyncJob`, toggle `billing.arca.enabled` | ✅ migrado |
| [[Fase 6.9 - Mercado Pago]] | Mercado Pago | `MercadoPagoWebhookService`, `MercadoPagoCheckoutService`, `IncomingWebhookLog`, toggle `billing.mercadopago.enabled` | ✅ migrado |
| [[Fase 6.10 - Suscripciones]] | Suscripciones | `SubscriptionTier`, `Subscription` | ✅ migrado |
| [[Fase 6.11 - Productos, cobro manual y observabilidad]] | Productos, cobro manual y observabilidad | `GET /students/{id}/products`, cobro manual por posnet, `BatchExecutionLog`, `BillingDailySnapshot`, `CollectionsContactLog`, dashboard financiero del Director (3 capas: en vivo, exports, correlacional) | ✅ migrado + Épica 8 + dashboard |

## Diagramas de referencia (cross-fase)

### Ciclo de vida de la facturación de un alumno (spec funcional)

```mermaid
flowchart TD
    A[Matriculación] --> B[Elige plan de pago:\nUPFRONT o MONTHLY]
    B --> C[Se generan cuotas\nsegún el plan]
    C --> D{¿Paga a tiempo?}
    D -->|Sí| E[Cuota PAID\nse emite comprobante ARCA]
    D -->|No, pasan los días de gracia| F[Cuota OVERDUE\n+ recargo]
    F --> G{¿Sigue sin pagar\nun mes?}
    G -->|No, paga| E
    G -->|Sí| H[Suspendido\nno se generan cuotas nuevas]
    H --> I{¿Paga antes\nde 2 meses?}
    I -->|Sí| C
    I -->|No| J[Dado de baja\npor falta de pago]
    J --> K[Quiere reincorporarse]
    K --> L{¿Salda deuda vieja\no el Director la condona?}
    L -->|Sí| A
    E --> M{¿Se da de baja\nvoluntariamente después?}
    M -->|Sí, con UPFRONT ya pagado a futuro| N[Saldo a favor\nCreditNote]
    M -->|No| C
```

Recorre, en orden: alta (Fase 6.1) → generación (6.1) → mora/recargo (6.3) →
suspensión (6.3) → baja automática (6.3) → reincorporación (6.4) → baja
voluntaria con saldo a favor (6.6) → comprobante fiscal (6.8).

### Diagrama de entidades completo

```mermaid
erDiagram
    BillableEnrollment ||--o{ Invoice : "genera"
    CourseEnrollment ..|> BillableEnrollment : implementa
    ProgramEnrollment ..|> BillableEnrollment : implementa
    Subscription ..|> BillableEnrollment : implementa

    Invoice ||--o{ InvoiceAdjustment : "tiene"
    Invoice ||--o{ PaymentAllocation : "recibe"
    Invoice ||--o| FiscalInvoice : "emite"
    Invoice }o--o| Subject : "referencia (ad-hoc)"
    Invoice }o--o| ExamBoardRegistration : "referencia (ad-hoc)"

    Payment ||--o{ PaymentAllocation : "reparte"
    Payment ||--o{ CreditApplication : "consume crédito vía"

    CreditNote ||--o{ CreditApplication : "se aplica en"
    CreditNote }o--o{ Invoice : "origen (sourceInvoices)"

    PaymentPlanOption ||--o{ PaymentPlanSelection : "catálogo de"
    BillableEnrollment ||--o{ PaymentPlanSelection : "elige"

    Program ||--o{ ProgramYearBillingTemplate : "define por año"
    ProgramYearBillingTemplate ||--o{ ProgramYearBillingTemplateFeeDate : "matrículas"

    Course ||--o{ PriceRevision : "historial de precio"
    Program ||--o{ PriceRevision : "historial de precio"
    SubscriptionTier ||--o{ PriceRevision : "historial de precio"

    SubscriptionTier ||--o{ Subscription : "vende"
    SubscriptionTier }o--o{ Course : "unlockedCourses"

    Student ||--o{ CreditNote : "titular de"
    Student ||--o{ Scholarship : "beneficiario de (vía enrollment)"

    Promotion ||--o{ PromotionBenefit : "define"
    Promotion ||--o{ PromotionRedemption : "califica a"
    PaymentPlanSelection ||--o| PromotionRedemption : "califica (solo la 1ra selección del enrollment)"
    PaymentPlanSelection ||--o{ Invoice : "genera bajo"
    PromotionBenefit ||--o{ InvoiceAdjustment : "referencia (para contar cuántas ya se aplicaron)"
```

*Fuera del diagrama por no tener FK directa a las entidades de arriba (documentadas igual en sus propias fases): `CollectionsPolicy` (Fase 6.2), `IncomingWebhookLog` (Fase 6.9), `BatchExecutionLog` y `BillingDailySnapshot` (Fase 6.11).*

### Pipeline de cálculo del importe (referencia rápida — el detalle completo vive en cada fase: SCHOLARSHIP → Fase 6.4, PROMOTION → Fase 6.5, DISCOUNT/SURCHARGE → Fases 6.1/6.2/6.3)

```mermaid
flowchart LR
    A["baseAmount\n(PriceRevision vigente)"] --> B["− SCHOLARSHIP\n(sobre baseAmount)"]
    B --> B2["− PROMOTION\n(sobre baseAmount, si califica)"]
    B2 --> C["− DISCOUNT manual\n(sobre baseAmount)"]
    C --> D["max(resultado, 0)\n= getAmountDue()"]
    D --> E["− PaymentAllocation\nconfirmadas"]
    E --> F["= getSaldoPendiente()"]
    F -->|"vence la gracia"| G["+ SURCHARGE\n(sobre getSaldoPendiente(), una sola vez)"]
    G --> H["nuevo getAmountDue()\nincluye el recargo"]
```

SCHOLARSHIP, PROMOTION y DISCOUNT son **aditivos e independientes entre sí**
(cada uno se resuelve contra `baseAmount`, no contra el resultado del
anterior). SURCHARGE es el único paso que depende de un cálculo previo
(`getSaldoPendiente()` en el momento de entrar en mora), y se aplica una sola
vez.

## Convenciones compartidas por todas las fases

Para no repetirlas en cada documento — válidas para las 12 fases:

- **Idioma**: clases/métodos/columnas en inglés; métodos de service en español
  (`darDeBaja`, `registrarPago`) por consistencia con el resto del módulo
  (contexto verificado, spec técnica).
- **Montos**: `BigDecimal`, `scale=2`, `RoundingMode.HALF_UP`, ARS única moneda
  (decisión 58).
- **Timestamps y auditoría**: toda entidad nueva lleva `createdAt`/`updatedAt`
  vía JPA Auditing; toda acción excepcional (ajuste manual, cancelación,
  condonación) lleva el actor con nombre de campo explícito (`grantedBy`,
  `cancelledBy`, etc.) con id, no un `createdBy` genérico (decisión 67).
- **Toggles**: `billing.arca.enabled` / `billing.mercadopago.enabled`, default
  `false` — el sistema tiene que operar 100% manual sin ninguno de los dos
  prendido (decisión 70).
- **Autorización** (revisada 2026-09-03 contra Épica 8): **solo el Director**
  define reglas con impacto monetario — precios (`PriceRevision`), política
  de mora (`CollectionsPolicy`), becas/descuentos (`InvoiceAdjustment` manual,
  `Scholarship`), promociones (`Promotion`, ya era así). **Administrativo**
  opera dentro de esas reglas ya definidas: registra pagos
  (`PaymentService.registrarPago`), emite cuotas ad-hoc con monto ya
  definido por el Director, gestiona el catálogo de planes de pago
  (`PaymentPlanOption`). Alumno es autoservicio de lectura sobre lo propio +
  puede pagar lo propio.
- **Rama base**: `develop`, última migración real `V21`.

## Estado de la migración

**Completa — las 12 fases están migradas, spec técnica y funcional**
(2026-09-03, auditada y corregida el mismo día tras una primera pasada
incompleta). Todo el contenido técnico ejecutable de [[Spec técnica -
Facturación y cobranzas]] (entidades, Value Objects, servicios, repositorios,
excepciones, DTOs, endpoints, migraciones, diagramas de estado, checklist de
producción ARCA, y los 131 tests) y todo el contenido funcional ejecutable de
[[Spec funcional - Facturación y cobranzas]] (los 18 flujos de usuario,
reglas de negocio, criterios de aceptación) tienen su marcador `🔷 [MIGRADO →
Fase 6.X]` en el documento origen y su contraparte completa acá. Cada fase
además declara explícitamente qué patrón de diseño (GoF o táctico DDD) usa,
no solo qué construye.

Lo que queda solo en las specs originales, a propósito: en la técnica, el
porqué narrativo de cada una de las 75 decisiones, "Consistencia y manejo de
fallos", "Brainstorming", "Cobertura de la matriz de auditoría" y
"Verificación"; en la funcional, "Qué resuelve y para quién", "Fuera de
alcance" y "Preguntas abiertas" (decisiones de producto todavía sin cerrar).
Un agente que implemente una fase lee solo su documento (`Fase 6.X`); para
el razonamiento detrás de una decisión puntual, cada documento de fase
referencia el número de decisión/flujo exacto a buscar en la spec original.

**Verificación de completitud**: auditado con grep automatizado — los 131
tests de la spec técnica confirmados presentes exactamente en algún
documento de fase (`grep` por número de test 1-131, sin huérfanos), los 18
flujos de la spec funcional confirmados con su marcador de migración en el
origen.
