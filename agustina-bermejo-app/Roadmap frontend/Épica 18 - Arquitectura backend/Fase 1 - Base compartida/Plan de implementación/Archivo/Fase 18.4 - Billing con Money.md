---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.4 — Billing con Money

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones
compartidas", sobre todo el **contrato JSON** y el **redondeo**.

## Depende de

- [[Fase 18.1 - Value Objects compartidos]]: `Money`, `Currency`, `Percentage`,
  `MonetaryAdjustment` y su persistencia.
- **`fix/billing` mergeado** (sesión de Roadmap). Toca los mismos archivos: B3, B4
  (`Invoice.markOverdue`), B5 (rango de `surchargePercentage`), B6, B9 (monto del webhook) y
  B21 (dashboard). Arrancar después, desde `develop` fetcheado.
- **Queda sin resolver al terminar:** los precios de carreras y cursos siguen como
  `BigDecimal` (`Course.price`, `Program.price`, `Program.enrollmentFeeAmount`). Billing los
  lee en el borde y los convierte a `Money` hasta la Fase 18.5.

## Qué resuelve (funcional)

Billing es el 25% del backend y concentra casi toda la plata: 157 usos de `BigDecimal`.
Hoy ningún monto dice en qué moneda está, el redondeo se fija en un solo lugar
(`MonetaryAdjustmentValue:31`) y el resto de las cuentas no lo fija. El front asume pesos
en 4 formateadores distintos, cada uno con su propia cantidad de decimales:
`lib/utils.js:22`, `DirectorFinanciero.jsx:15`, `AlumnoPagoDetalle.jsx:53` y
`AdministrativoFacturacion.jsx:73`. Al terminar esta fase, cada monto de billing sabe en qué
moneda está y el front la muestra a partir del dato, sin asumirla.

Flujos que tienen que seguir funcionando igual (son la prueba de regresión): generar
facturas de cuota y matrícula, aplicar beca, promoción y plan de pago, recargo por mora,
pagar por transferencia con comprobante, pagar con Mercado Pago, registrar pago en
mostrador, nota de crédito y su imputación, cuenta corriente del alumno y tablero
financiero del Director.

Criterios de aceptación:

- Dada una factura existente antes de la migración, cuando se lee después, entonces su
  monto es el mismo y su moneda es ARS.
- Dado cualquier endpoint de billing que hoy devuelve un monto, cuando se llama, entonces
  el monto viaja como `{ "amount": "48000.00", "currency": "ARS" }`.
- Dado un request que manda un monto sin moneda, cuando llega, entonces responde 400.
- Dada una factura con base 48.000 ARS y un recargo por mora del 10%, cuando corre el
  job de mora, entonces el recargo es 4.800,00 ARS y el saldo 52.800,00 ARS (el caso del
  alumno demo de septiembre).
- Dada una política de mora creada con `surchargePercent: 10`, cuando se guarda, entonces
  queda como 10%. Con `surchargePercent: 150` responde 400.
- Dadas las pantallas de pagos del alumno, facturación del administrativo y tablero del
  Director, cuando se abren, entonces muestran los mismos importes que antes de la fase,
  con un único formato.

## Patrón de diseño usado

- **Value Object** (`Money`, `Percentage`), reutilizado tal cual de la Fase 18.1.
- **Sealed interface como tipo suma** (`MonetaryAdjustment`, de 18.1). Reemplaza a
  `MonetaryAdjustmentValue`, que se borra. Los DTOs que hoy lo desarman con `instanceof`
  pasan a un `switch` exhaustivo.
- **Anticorruption en el borde con Mercado Pago:** el SDK trabaja con `BigDecimal`. La
  conversión `Money` ↔ SDK se hace en un solo lugar del use case (o del adaptador, si la
  propuesta F1 de la revisión ya se implementó), nunca repartida.

## Entidades

Campos que cambian. Mostrar solo el fragmento; el resto de cada entidad queda igual.

```java
@Embedded
@AttributeOverrides({
        @AttributeOverride(name = "amount", column = @Column(name = "base_amount", nullable = false)),
        @AttributeOverride(name = "currency", column = @Column(name = "base_amount_currency", nullable = false))
})
private Money baseAmount;
```

| Entidad | Campo | Tipo nuevo | Columnas |
|---|---|---|---|
| `Invoice` | `baseAmount` | `Money` | `base_amount`, `base_amount_currency` |
| `Payment` | `amount` | `Money` | `amount`, `amount_currency` |
| `CreditNote` | `amount` | `Money` | `amount`, `amount_currency` |
| `PaymentAllocation` | `amountApplied` | `Money` | `amount_applied`, `amount_applied_currency` |
| `CreditApplication` | `amountApplied` | `Money` | `amount_applied`, `amount_applied_currency` |
| `PriceRevision` | `monthlyAmount` | `Money` | `monthly_amount`, `monthly_amount_currency` |
| `InvoiceAdjustment` | `resolvedBase` | `Money` | `resolved_base`, `resolved_base_currency` |
| `InvoiceAdjustment`, `PromotionBenefit`, `Scholarship` | `value` | `MonetaryAdjustment` | `value` (jsonb) |
| `PaymentPlanOption` | `upfrontDiscount` | `MonetaryAdjustment` | `upfront_discount` (jsonb) |
| `CollectionsPolicy` | `surchargePercentage` → `surchargeRate` | `Percentage` | `surcharge_percentage` |

Los métodos de dominio de `Invoice` (`getRemainingBalance`, `registerPayment`,
`applyAdjustment`, `markOverdue`, `cancel`) pasan a operar con `Money`. Un saldo que da
negativo no es un `Money` inválido: `isNegative()` lo detecta y cada regla decide.

## DTOs y contrato

20 DTOs de billing tienen hoy `BigDecimal`:
`CollectionsPolicyResponse`, `CreateCreditNoteRequest`, `CreateCollectionsPolicyRequest`,
`CoursePricingResponse`, `CreateAdHocInvoiceRequest`, `CreditNoteResponse`,
`InvoiceAdjustmentResponse`, `FinancialDashboardResponse`, `DebtorSummaryResponse`,
`InvoiceResponse`, `MonetaryAdjustmentValueRequest`, `PaymentAllocationRequest`,
`PaymentAllocationResponse`, `PriceBreakdownLineResponse`, `PriceBreakdownPaymentResponse`,
`PaymentResponse`, `PriceBreakdownResponse`, `ProgramPricingResponse`,
`PromotionBenefitResponse` y `ScholarshipResponse`.

- Todos los campos de monto pasan a `Money` (en requests y responses).
- Campos con nombre en castellano en DTOs de response (`cuotaMensual`, `montoAdeudado`,
  `matriculaCohorte1`, `matriculaCohorte2`): **no** se renombran en esta fase. El
  renombre es un cambio de contrato aparte que hay que coordinar con el front.
- `MonetaryAdjustmentValueRequest(fixedAmount, percentage)` pasa a
  `MonetaryAdjustmentRequest(type, amount, ratePercent)` con `type` = `NOMINAL` o
  `PROPORTIONAL`. Validación: exactamente uno de los dos según el tipo.
- `CollectionsPolicy`: el request y el response pasan de `surchargePercentage` (fracción) a
  `surchargePercent` (puntos, 0 a 100).
- `PromotionBenefitResponse` y `ScholarshipResponse`: `valueType` + `valueAmount` pasan a
  devolver el `MonetaryAdjustment` serializado (`{ type, amount }` o `{ type, ratePercent }`).

## Front (mismo PR)

- Un único `formatMoney(money)` en `frontend/src/lib/utils.js` que usa `money.currency` y
  `Intl.NumberFormat('es-AR', { style: 'currency', currency: money.currency, minimumFractionDigits: 2, maximumFractionDigits: 2 })`.
  Siempre 2 decimales (decisión del 3 de octubre de 2026): hoy conviven
  `maximumFractionDigits: 0` y `minimumFractionDigits: 0`. Se borran los 3 formateadores
  locales.
- Archivos que leen montos de billing (de `develop`, `51edd2e`): `DirectorFinanciero.jsx`,
  `AdministrativoFacturacion.jsx`, `AlumnoPagoDetalle.jsx`, `InscripcionWizard.jsx` y los
  hooks que los alimentan. Al enviar un monto (registrar pago, nota de crédito, factura ad
  hoc, política de mora, beca, promoción, plan de pago), el front manda
  `{ amount, currency }`.
- Antes de implementar, leer `docs/context/frontend.md` de `develop`.

## Migración

`V{N}__money_currency_billing.sql`:

```sql
alter table invoice add column base_amount_currency varchar(3);
update invoice set base_amount_currency = 'ARS';
alter table invoice alter column base_amount_currency set not null;
```

Repetir para `payment`, `credit_note`, `payment_allocation`, `credit_application`,
`price_revision` e `invoice_adjustment.resolved_base`. **Sin `default`**: cada insert
nuevo tiene que decir la moneda. El `update ... = 'ARS'` es explícito porque los datos
existentes sí se sabe que son pesos.

JSON de ajustes en `invoice_adjustment.value`, `scholarship.value`,
`promotion_benefit.value` y `payment_plan_option.upfront_discount`:

```sql
update scholarship set value = jsonb_build_object('type', 'NOMINAL', 'amount', value->>'amount', 'currency', 'ARS')
where value->>'type' = 'FIXED';
update scholarship set value = jsonb_build_object('type', 'PROPORTIONAL', 'fraction', value->>'percentage')
where value->>'type' = 'PERCENTAGE';
```

`collections_policy.surcharge_percentage`: hoy `numeric(5,4)` con la fracción. Pasa a
`numeric(7,6)` (`alter column ... type numeric(7,6)`), sin cambiar los datos.

## Tests

- Los tests de integración de billing existentes tienen que pasar con los asserts
  adaptados a `Money`. Si un valor numérico cambia, es una regresión.
- `MonetaryAdjustmentConverterTest`: lee el JSON viejo migrado y el nuevo.
- Test de la migración: con datos sembrados antes de `V{N}` (factura, pago, beca fija,
  beca porcentual), después de migrar se leen con moneda ARS y los mismos valores.
- Test de contrato: `GET` de una factura devuelve `amount` como string y `currency`.
- Request con monto sin moneda → 400. `surchargePercent: 150` → 400.
- Recargo por mora del 10% sobre 48.000 → 4.800,00.
- Karate: actualizar los `.feature` de billing que leen montos.
- Front: tests de `formatMoney` (ARS con y sin decimales).

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde, incluido Karate.
- [ ] `npm --prefix frontend run lint` y `npm --prefix frontend test` en verde.
- [ ] `grep -rn "BigDecimal" backend/src/main/java/com/red_escuela/backend/billing/{entity,dto}`
      solo devuelve lo que se justifique por escrito en el PR.
- [ ] `MonetaryAdjustmentValue` y `MonetaryAdjustmentValueConverter` borrados.
- [ ] A mano, con perfil `demo`: `alumno.demo` ve septiembre en $ 52.800,00 y octubre en
      $ 48.000,00; `administrativo.demo` aprueba un comprobante; `director.demo` ve el tablero
      con los mismos totales que antes.

## Moneda USD (decisión de Gabriel, 3 de octubre de 2026)

Agregado después de escribir esta spec. Prevalece sobre cualquier supuesto de "solo ARS" de arriba.

- `Currency` tiene `ARS` y `USD` (lo agregó 18.1).
- La moneda se define **por carrera o curso**. En un mismo instituto pueden convivir las dos.
- **Nunca se convierte** entre monedas: una cuota en USD se cancela con un pago en USD. Si el alumno paga con tarjeta, la conversión a pesos la hace su tarjeta, no el sistema.
- El estado de cuenta, la deuda y la mora se calculan y muestran **por moneda**, sin sumar ARS con USD.
- Esta fase modela USD en billing. **No** agrega la pasarela que cobra en USD: eso va con [[Fase Q - Paquetes de calidad transversal|Q1]]. Hasta entonces, una cuota en USD solo admite pagos manuales registrados por el instituto.
- Tests a sumar:
  - una cuota en USD con un pago en USD queda saldada;
  - un pago en ARS no se aplica a una cuota en USD;
  - un estado de cuenta con deudas en las dos monedas muestra dos totales.
