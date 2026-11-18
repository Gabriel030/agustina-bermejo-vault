---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-19 — Tablero mensual de facturación

Fase nueva del Motor de facturación v2 (pedida por Gabriel el 10-oct-2026). Muestra **mes contra mes** qué hicieron los procesos de facturación y cómo evoluciona la cobranza: facturas emitidas, descuentos y becas, vencidas detectadas, recargos, pago a término, comprobantes, morosidad por antigüedad, suspensiones y bajas, salud de los procesos nocturnos y efecto de los avisos de [[Fase V2-18 - Avisos de cobranza]]. **Evoluciona la página "Financiero" del director y se abre al administrativo con montos** (D-355), sin agregar ítems al grupo Facturación (D-219). Sale **por partes** (D-356), con **metas configurables** (D-357) y gráficos **Recharts** encapsulados, animados y con "Ver como tabla" (D-358). **Absorbe** la [[Spec funcional - Dashboard financiero del Director]] (Épica 8 Fase 4).

Complementa, no duplica, la pantalla **Corridas** (mockup [[Gestión · Cobranza y corridas]], D-219/D-222): Corridas es operativa (una corrida, sus ítems, reintentar); el tablero es de **tendencia** y cada punto lleva a Corridas o a Cobranza filtradas.

Obligatorios: [[Arquitectura y patrones - Motor de facturación v2]] y [[Estrategia de pruebas - Motor de facturación v2]]. Convenciones: [[Plan de implementación - Base compartida]]. Reglas: [[Registro de decisiones de facturación]] (**D-355 a D-358**, más D-097 y D-146). Pantallas: [[Documento maestro - Stack y sistema de diseño]] §"Estándares de datos y pantallas de cambio". Mockup: lo produce **V2-18a** (incluye el tablero). Insumos: `scratchpad/orquestacion/PROPUESTA-DASH-Y-COBRANZA.md` §3, `RESPUESTAS-R3.md` (r3-d1…d4 y gráficos), `PLAN-GRAFICOS-TANSTACK.md` §3 P1 (la fundación de gráficos, ahora con Recharts). Código citado: `origin/develop` `652d1bad`.

## Entregas

| Paquete | Qué es | Migración | Depende de | Base → ×1,5 |
|---|---|---|---|---|
| **V2-19a** Métricas de flujo y metas | `billing.reporting`: un endpoint por panel desde tablas que ya existen (emisión por factura, becas y descuentos, vencidas detectadas, recargos, pago a término, comprobantes), índices, metas configurables, `/financial-dashboard` abierto al administrativo | sí (índices + ámbito de metas) | V2-06a ✅; paneles de recargos con V2-09b; pago a término con V2-04a2 | ~110k → ~165k |
| **V2-19b** Foto diaria y stock | `collections_daily_snapshot` escrita al final de la noche; morosidad por antigüedad al cierre del mes; cambios de estado de cobranza | sí | V2-19a, V2-09d | ~80k → ~120k |
| **V2-19c** Corridas y salud | emisión por ítem (candidatas, emitidas, no corresponde por motivo, fallidas), borradores, salud diaria de los procesos | no | V2-19a, **V2-11a**, **V2-11b** | ~70k → ~105k |
| **V2-19d1** Fundación de gráficos | `frontend/src/components/charts/` con Recharts **3.8.0 exacta**, tema Vidrio Líquido claro/oscuro, animación que respeta "reducir movimiento", "Ver como tabla", formato es-AR, `ProgressBar` propio | no | V2-18a (mockup aprobado) | ~70k → ~105k |
| **V2-19d2a** Página Financiero (núcleo) | completa la base de gráficos (eje Y secundario, contrato Money o número, drill-down accesible por tabla), página con filtros de mes, rango, moneda y tipo, `StatCard` con delta y meta, los seis paneles de 19a, acceso del administrativo (d2-01 a d2-05, d2-07, d2-08) | no | V2-19a, V2-19d1, V2-18a | ~100k |
| **V2-19d2b** Página Financiero (alcance y navegación) | filtro por carrera o curso, navegación del click en un mes a Corridas y Cobranza con filtros (d2-06; necesita esas páginas en el front), tema "Metas del tablero" si se pide; paneles de 19b/19c/19e se enchufan al estar | no | V2-19d2a, páginas Corridas y Cobranza | ~60k |
| **V2-19e** Panel de avisos | enviados por canal y por aviso (los cinco de la cadencia de D-359 más el resumen de deuda), suprimidos por motivo, diferidos por cupo, fallidos, % que pagó dentro de 72 h del aviso | no | V2-18e, V2-19d2 | ~60k → ~90k |

Total ≈ 510k base → **~765k con ×1,5**. Solo lectura: no lleva revisión de dinero; sí una revisión corta de las consultas (montos por moneda, cortes de mes).

## Depende de

- **Tablas de negocio ya existentes** (`652d1bad`): `invoice` (`issue_date`, `due_date`, `issuing_reason`, `invoice_type`, `document_type`, `currency`, `billing/invoice/domain/Invoice.java`), `invoice_status_change` append-only (`to_status`, `event`, `business_date`), `invoice_discount` (`discount_type`, `base_amount`, `discount_amount`), `bank_transfer_receipt` (`uploaded_at`, `reviewed_at`, `status`).
- **V2-09b** para recargos (`late_fee_charge`; con D-332 una ND por cuota y por mes). Sin 09b el panel devuelve series vacías con `available: false`.
- **V2-04a2** para pago a término (fecha de pago y de imputación del modelo v2, D-154, D-243).
- **V2-09d** para el historial de estado de cobranza (`enrollment_payment_status_change`) y la regla de suspensión.
- **V2-11a/V2-11b** para corridas y salud (`BillingRun/Item`, `MonthlyInvoiceRun/Item`). **No** se arma puente sobre `batch_execution_log` (D-356).
- **V2-18e** para el panel de avisos (`notification_delivery`).
- **V2-18a** (mockup aprobado del tablero) antes de cualquier código de front.

**Lo que completa:** el dashboard financiero de la Épica 8 Fase 4 (D-358): sus KPIs (al día, en mora, monto adeudado) y su selector de alcance pasan a ser los `StatCard` y los filtros por carrera/curso de este tablero; su "lista de riesgo de mora" es "Para contactar" de V2-18f; el legajo financiero es V2-15; becas y descuentos individuales son V2-07; **"Crear campaña"** queda en [[Épica 12 - Campañas de cobranza]], que toma como origen "Para contactar".

**Queda sin resolver:** caché o vistas materializadas (solo con medición, decisión de infraestructura); exportar CSV (no pedido); tablero académico (Épica 15).

## Decisiones que implementa

| ID | Qué hace esta fase | Paquete |
|---|---|---|
| D-355 | Financiero evoluciona y lo ven director y administrativo con montos; D-219 sin cambios | 19a (endpoints), 19d2 (página y menú) |
| D-356 | Por partes; sin puente sobre `batch_execution_log` | 19a, 19b, 19c |
| D-357 | Metas configurables marcadas en los gráficos, con "cumplida / por debajo" | 19a, 19d2 |
| D-358 | Recharts encapsulado, animado, "Ver como tabla", versión exacta, `ProgressBar` propio; absorbe Épica 8 F4 | 19d1, 19d2 |
| D-097 | Montos por moneda, nunca sumados | todos (suma cobertura) |
| D-146 | Morosidad sobre facturas vencidas, no sobre saldo | 19b (suma cobertura) |

---

## Flujos (spec funcional)

### F1. Ver el mes y su tendencia (V2-19a, V2-19d2; D-355, D-097)

1. Director o administrativo entra a **Financiero** (mismo lugar de menú que hoy tiene el director; el administrativo lo gana). Arriba, filtros: **rango de meses** (default: últimos 12; atajo "ciclo lectivo"), **moneda** (obligatoria si hay USD), **carrera o curso** (opcional; reemplaza el selector de alcance de la Épica 8 F4), **tipo de factura**.
2. Fila de `StatCard` del **mes seleccionado** con **delta contra el mes anterior**: deuda vencida al cierre, % pagado a término, facturas emitidas, recargos emitidos, alumnos al día y en mora.
3. Debajo, un panel por tema (tabla de F2), cada uno con su gráfico, su botón **"Ver como tabla"** y, si tiene meta, la línea de meta.
4. Un click en un mes lleva a **Corridas** (paneles de procesos) o a **Cobranza** (paneles de deuda) con ese mes y los filtros aplicados.

Criterios:
- Dado un administrativo, cuando abre Financiero, entonces ve los mismos paneles y montos que el director (D-355).
- Dado un preceptor o un alumno, cuando llama a cualquier `GET /billing/metrics/…` o a `/financial-dashboard`, entonces 403.
- Dado facturas en ARS y en USD, cuando se elige ARS, entonces ningún monto incluye USD; sin moneda elegida y con USD presente, entonces el endpoint responde 400 `CURRENCY_REQUIRED`.
- Dado el sidebar de Facturación, entonces sigue con Cobranza, Corridas y Configuración (D-219); Financiero está en su lugar actual.

### F2. Paneles y fuente de cada métrica

"Mes" = mes de la **fecha de negocio** del hecho (`business_date`, o `issue_date` de la factura), nunca de `occurred_at` (un hecho de las 03:00 no se corre de día). Unidad explícita en cada métrica (factura, alumno o inscripción).

| Panel | Métrica | Fuente | Paquete | Gráfico |
|---|---|---|---|---|
| Emisión mensual | M3 facturas emitidas por el proceso (cantidad y monto por tipo y moneda); M5 facturas en $ 0 por beca 100 % (D-150) | `invoice` con `issuing_reason in (MONTHLY_RUN, COURSE_MONTHLY_RUN)` y `document_status = ISSUED`, por `issue_date` | 19a | barras apiladas por tipo + línea de monto |
| Emisión mensual (corrida) | M1 candidatas; M2 resultado por ítem (emitida / no corresponde por `decision_code` / ya emitida / fallida / reintentos agotados); M4 borradores creados, aprobados, descartados y tiempo hasta aprobación | `monthly_invoice_run_item` (V2-11b), `invoice_status_change` | 19c | barras apiladas por resultado |
| Becas y descuentos | M6 monto resignado y cantidad por tipo (beca, promoción, cohorte, pago anual, manual, marketing) y % sobre el bruto | `invoice_discount` + descuento de marketing del renglón (V2-06b1, D-240) | 19a | barras apiladas en $ + línea de % |
| Vencidas | M7 facturas que pasaron a vencidas en el mes (cantidad y monto pendiente) | `invoice_status_change` `to_status = OVERDUE`, `event = DUE_DATE_PASSED` | 19a | barras |
| Recargos | M9 ND de recargo emitidas (cantidad, monto), anuladas por pago tardío o cancelación (D-290, D-291), emitidas tarde (D-325) | `late_fee_charge` + `invoice` `DEBIT_NOTE`/`LATE_FEE` | 19a | barras + línea de monto |
| Pago a término | M12 % de facturas del mes pagadas a término (fecha de pago ≤ vencimiento, D-154/D-243), atraso promedio de las pagadas tarde, cobrado en el mes | asignaciones de pago v2 (V2-04a2) | 19a | línea con **meta** |
| Comprobantes | M13 subidos, aprobados, aplicados a deuda anterior (D-235), rechazados, tiempo de revisión y > 3 días hábiles (D-268) | `bank_transfer_receipt` (pago v2 cuando esté) | 19a | barras apiladas + línea de tiempo |
| Morosidad al cierre | M11 deuda vencida al último día del mes por antigüedad (1–30, 31–60, 61–90, +90 días) y alumnos con deuda vencida; % deuda vencida / facturado | `collections_daily_snapshot` (nueva) | 19b | área apilada + línea con **meta** |
| Estado de cobranza | M10 inscripciones que pasaron a atrasada, suspendida, levantada, baja por mora | `enrollment_payment_status_change` (V2-09d) | 19b | barras agrupadas |
| Salud de los procesos | M8 omitidas y fallidas por paso; M15 por día: corrió / parcial / falló / no corrió, duración | `billing_run`, `monthly_invoice_run` (V2-11a/b) | 19c | calendario de puntos por día y proceso |
| Avisos | M14 enviados por canal y por aviso ((1) emisión, (2) emisión + 5 días, (3) día antes del vencimiento, (4) vencimiento + 10 días, (5) día antes de la suspensión, resumen de deuda), suprimidos por motivo, diferidos por cupo, fallidos; % que pagó dentro de 72 h | `notification_delivery`, `collection_reminder`, pagos | 19e | barras apiladas + línea de % |

Criterios:
- Dado 38 cuotas y 2 matrículas emitidas por el proceso el 1/3 en ARS y 3 cuotas en USD, cuando se pide marzo en ARS, entonces el panel de emisión muestra 40 facturas (38 cuotas, 2 matrículas) y su monto; las 3 en USD solo aparecen con USD.
- Dado una factura que pasó a vencida con `business_date` 31/3 registrada a las 03:00 del 1/4, entonces cuenta en marzo.
- Dado becas por 120.000,00 y promociones por 80.000,00 sobre un bruto de 2.000.000,00 en marzo, entonces el panel de descuentos muestra 200.000,00 resignados y 10 %.
- Dado V2-09b sin mergear, entonces el panel de recargos responde `available: false` y la página muestra "Disponible cuando esté la mora" sin error.

### F3. Morosidad al cierre del mes (V2-19b; D-146, D-097)

1. Cada noche, al final de los pasos de cobranza (después de detección de vencidas, recargos y estado de cobranza), se guarda una **foto** por moneda, total y por carrera y por curso: deuda vencida por antigüedad (desde el vencimiento de cada factura vencida, D-146), alumnos con deuda vencida, inscripciones suspendidas, saldo a favor sin imputar.
2. El panel toma la foto del **último día** de cada mes. Si ese día no hay foto (la noche no corrió), toma la última anterior del mes y lo marca.
3. Es la única forma de tener el stock histórico: no se reconstruye hacia atrás. El primer mes con foto es el del merge; los anteriores se muestran "sin dato".

Criterios:
- Dado facturas vencidas el 31/3 con 10, 45, 70 y 120 días de atraso por 100.000,00 cada una, entonces la foto del 31/3 tiene 100.000,00 en cada balde.
- Dado la foto del 31/3 faltante y la del 30/3 presente, entonces marzo usa la del 30/3 con `partial: true`.
- Dado la noche corrida dos veces el 31/3, entonces hay una sola foto por moneda y alcance (idempotente).
- Dado un saldo de −80.000,00 por una cuota no vencida, entonces no suma a la deuda vencida (D-146).

### F4. Metas (V2-19a, V2-19d2; D-357)

1. Metas configurables por indicador: **% pagado a término** (≥, default 85 %), **% deuda vencida sobre lo facturado** (≤), **tiempo de revisión de comprobantes** (≤ 3 días hábiles, D-268), **% de avisos con pago dentro de 72 h** (≥). Se cargan en Configuración de facturación, tema **"Metas del tablero"**.
2. El gráfico dibuja la línea de meta y el `StatCard` dice **"cumplida"** o **"por debajo de la meta"**.

Criterios:
- Dado meta de pago a término 85 % y marzo con 80 %, entonces el panel muestra la línea de 85 % y marca marzo "por debajo de la meta"; abril con 90 %, "cumplida".
- Dado una meta sin configurar, entonces el gráfico no dibuja línea ni evalúa.

### F5. Gráficos accesibles (V2-19d1; D-358)

1. Cada gráfico tiene título, subtítulo con unidad y período, estado de carga con la silueta, estado vacío y botón **"Ver como tabla"** que muestra una tabla real con los mismos valores formateados.
2. Animados al cargar y al cambiar filtros; **sin animación** si el sistema operativo tiene "reducir movimiento".
3. Colores de los tokens de Vidrio Líquido, claro y oscuro; montos con `tabular-nums`, nunca `font-mono`, 2 decimales.
4. Barras de un solo valor (avance, porcentaje) usan `ProgressBar` propio con `role="progressbar"`, sin la librería.

Criterios:
- Dado un gráfico del tablero, cuando el usuario toca "Ver como tabla", entonces ve una tabla con los mismos valores formateados ($ 1.234,56; 45 %).
- Dado `prefers-reduced-motion: reduce`, entonces el gráfico se dibuja sin animación.
- Dado `frontend/package.json`, entonces `"recharts": "3.8.0"` sin `^` ni `~`.

---

## Patrón de diseño usado

- **Query object / read model (CQRS liviano)** — `billing.reporting` no toca agregados: cada panel es un `MetricQuery` (Strategy) con `panel()`, `availability()` y `findSeries(MetricFilter)`, implementado con SQL de lectura (`group by date_trunc('month', business_date)`); `GetMonthlyBillingMetricsUseCase` elige la estrategia por panel. Agregar un panel = una clase. Sin caché (decisión de infraestructura: solo con medición).
- **Value Objects** — `MonthRange` (rango de `YearMonth`, máximo 36 meses), `MetricFilter` (rango, moneda, carrera/curso, tipo), `MetricSeries` (meses, series por clave, unidad, `available`, `partial`), `MetricGoal` (indicador, comparador, umbral `Percentage` o días).
- **Snapshot (memento diario)** — `CollectionsDailySnapshotStep` guarda el stock del día, idempotente por clave `(business_date, currency, alcance)`; template de paso nocturno de V2-09, listo para V2-11a.
- **Versión inmutable + Strategy por ámbito (reutilizados de V2-06a)** — las metas son el ámbito `BILLING_DASHBOARD_GOALS` con su `ConfigurationScopeHandler` y su record `BillingDashboardGoals`; mismo circuito de propuesta y aprobación.
- **Adapter de presentación (frontend)** — `components/charts/` envuelve Recharts detrás de componentes propios (`ChartFrame`, `TrendBarChart`, `StackedBarChart`, `TrendLineChart`, `StackedAreaChart`, `ComposedTrendChart`, `DotCalendarChart`, `GoalLine`); ninguna página importa `recharts` directo (regla de ESLint `no-restricted-imports`). Cambiar de librería toca un directorio.
- **Open Host Service (Modulith)** — el panel de avisos vive en `notification` (que está por encima de billing, `docs/context/modules.md:9`) y lee pagos por `billing.api.PaymentFactsQuery`; billing nunca lee `notification_delivery`.

## Decisiones de diseño (técnicas, con su motivo)

1. **Un endpoint por panel** para que carguen en paralelo y un panel no disponible no tumbe la página.
2. **Montos como `{ amount, currency }`** (contrato JSON del plan) dentro de cada serie, y la moneda como filtro obligatorio si hay más de una; nunca un total multi-moneda (D-097).
3. **Foto diaria con alcance** total + por carrera + por curso, porque el filtro por oferta tiene que funcionar para el stock y no se puede recalcular después.
4. **`/financial-dashboard` existente** (`billing/controller/FinancialDashboardController.java:16-32`, solo `DIRECTOR`) se abre al administrativo y queda como fuente de la foto "hoy"; las series mensuales salen de `billing.reporting`. `DirectorFinanciero.jsx` se reescribe dentro de la página Financiero (las pruebas existentes `DirectorFinanciero.test.jsx` se migran).
5. **Recharts 3.8.0**: es la versión que ya resolvió el `package-lock.json` del piloto de mockups (`node_modules/recharts` 3.8.0, sin commitear en el worktree del orquestador); se fija exacta al entrar a `develop`. Si el plan de gráficos (P1) llega antes, 19d1 se reduce a verificar y sumar lo que falte.

## Diseño técnico

### Paquetes

```
billing/reporting/
  domain/     MonthRange, MetricFilter, MetricSeries, MetricGoal, AgingBucket
  service/    MetricQuery (+ IssuedInvoicesMetricQuery, DiscountsMetricQuery, OverdueDetectedMetricQuery, LateFeesMetricQuery,
              OnTimePaymentMetricQuery, ReceiptsMetricQuery, CollectionsStockMetricQuery, PaymentStandingChangesMetricQuery,
              MonthlyRunMetricQuery, NightlyHealthMetricQuery), CollectionsDailySnapshotStep
  usecase/    GetMonthlyBillingMetricsUseCase
  repository/ CollectionsDailySnapshotRepository
  controller/ dto/
billing/configuration/  (+ BillingDashboardGoals, BillingDashboardGoalsScopeHandler)
billing/api/            PaymentFactsQuery
notification/reporting/ CollectionReminderMetricQuery, controller
frontend/src/components/charts/  ChartFrame, TrendBarChart, StackedBarChart, TrendLineChart, StackedAreaChart, ComposedTrendChart,
                                 DotCalendarChart, GoalLine, chartTheme.js, chartFormat.js, usePrefersReducedMotion.js
frontend/src/components/ProgressBar.jsx
frontend/src/features/billing/pages/Financiero/  (reemplaza pages/DirectorFinanciero.jsx)
```

PIT suma `billing.reporting.domain.*`.

### Contrato

`GET /billing/metrics/{panel}?from=2026-03&to=2027-02&currency=ARS&programId=&courseId=&invoiceType=`

```json
{ "panel": "discounts", "available": true, "partial": false, "unit": "MONEY",
  "months": ["2026-03", "2026-04"],
  "series": [ { "key": "SCHOLARSHIP", "values": [ { "amount": "120000.00", "currency": "ARS" }, … ] } ],
  "goal": { "indicator": "ON_TIME_PAYMENT", "comparator": "AT_LEAST", "thresholdPercent": 85, "evaluation": ["BELOW", "MET"] } }
```

| Método y ruta | Rol | Paquete |
|---|---|---|
| `GET /billing/metrics/{issued-invoices, discounts, overdue-detected, late-fees, on-time-payment, receipts}` | DIRECTOR, ADMINISTRATIVO | 19a |
| `GET /billing/metrics/{collections-stock, payment-standing-changes}` | DIRECTOR, ADMINISTRATIVO | 19b |
| `GET /billing/metrics/{monthly-run, nightly-health}` | DIRECTOR, ADMINISTRATIVO | 19c |
| `GET /notification-metrics/collection-reminders` (mismo contrato) | DIRECTOR, ADMINISTRATIVO | 19e |
| `GET /financial-dashboard` (existe) | DIRECTOR, **ADMINISTRATIVO** | 19a |
| `POST /billing-configuration/BILLING_DASHBOARD_GOALS/topics/BILLING_DASHBOARD_GOALS/changes` (circuito de V2-06a) | ADMINISTRATIVO (propone), DIRECTOR | 19a |

Errores: `400 CURRENCY_REQUIRED`, `400 INVALID_MONTH_RANGE` (más de 36 meses o `from > to`), `404 UNKNOWN_METRIC_PANEL`.

### `collections_daily_snapshot` (19b)

`business_date, currency, program_id null, course_id null, overdue_1_30, overdue_31_60, overdue_61_90, overdue_90_plus, students_with_overdue, enrollments_suspended, unallocated_credit_amount, created_at`; `unique (business_date, currency, coalesce(program_id, 0), coalesce(course_id, 0))` (índice de expresión); `check` de montos ≥ 0. Escrita por `CollectionsDailySnapshotStep` dentro del barrido de 03:01 hasta V2-11a (sin cron nuevo).

### Índices (19a)

`invoice (issuing_reason, issue_date)`, `invoice_status_change (to_status, business_date)`, `invoice_discount (invoice_id)` si no existe (verificar al crear), `bank_transfer_receipt (uploaded_at)`.

### Front (19d1, 19d2, 19e)

**Componentes a usar** (contra `docs/context/components.md`): `PageContainer`, `GlassCard`, `StatCard` (gana `delta` y `goalStatus`), `Skeleton`, `EmptyState`, `Table` (para "Ver como tabla"), filtros con `Select`/`toggle-group` de shadcn, `components/charts/*` (nuevos, justificados: no hay gráficos en la app), `ProgressBar` (nuevo). Datos con `@tanstack/react-query` (un `useQuery` por panel). La ruta y el menú de Financiero se habilitan para `ADMINISTRATIVO`.

### Observabilidad

`info` por foto guardada (`fecha, moneda, alcances, total vencido`) y `warn` si a las 06:00 no hay foto del día (gauge `billing.reporting.snapshot.last_date`); duración de cada consulta de panel como timer `billing.reporting.query{panel}` para decidir caché con medición. Errores de consulta con `panel` y filtro en el log.

## Migración

Número: **tomar el siguiente libre de `origin/develop` y `origin/master` al crear cada PR**; hoy `develop` llega a V103 y **V104–V107 están reservadas**.

- **19a:** índices de arriba; ámbito `BILLING_DASHBOARD_GOALS` en los `check` de `configuration_version` (como V2-18b) con versión 1 con meta de pago a término 85 % y las demás vacías.
- **19b:** `create table collections_daily_snapshot (…)`.

## Tests

"Temporal" = `MutableClock` día a día con los barridos reales, también con `TZ=UTC`. Cada test lleva `@Tag("D-xxx")`. Datos sembrados con montos de 2 decimales en `Money`.

### V2-19a — Métricas de flujo y metas

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| a01 | D-097 | 38 cuotas y 2 matrículas ARS y 3 cuotas USD emitidas por el proceso el 1/3 | `issued-invoices` marzo ARS | 40 facturas (38 + 2) y su monto; USD solo con `currency=USD` | Testcontainers + MockMvc |
| a02 | D-097 | facturas ARS y USD, sin `currency` | cualquier panel | 400 `CURRENCY_REQUIRED` | MockMvc |
| a03 | — | vencida con `business_date` 31/3 registrada 03:00 del 1/4 | `overdue-detected` | cuenta en marzo | Testcontainers + `TZ=UTC` |
| a04 | D-240 | becas 120.000,00 + promociones 80.000,00 sobre bruto 2.000.000,00 | `discounts` marzo | 200.000,00 y 10 %; por tipo | Testcontainers |
| a05 | D-150 | 3 cuotas en $ 0 por beca 100 % | `issued-invoices` | M5 = 3 | Testcontainers |
| a06 | D-356 | sin V2-09b | `late-fees` | `available: false`, sin error | MockMvc |
| a07 | D-154, D-243 | 10 facturas de marzo: 8 pagadas con fecha ≤ vencimiento, 1 tarde por 5 días, 1 impaga | `on-time-payment` | 80 %; atraso promedio 5 días | Testcontainers (con V2-04a2) |
| a08 | D-268 | 4 comprobantes, uno revisado a los 4 días hábiles | `receipts` | 1 fuera de plazo | Testcontainers |
| a09 | D-355 | ADMINISTRATIVO / DIRECTOR / PRECEPTOR / ALUMNO | métricas y `/financial-dashboard` | 200 / 200 / 403 / 403 | MockMvc matriz |
| a10 | D-357 | meta 85 %, marzo 80 %, abril 90 % | `on-time-payment` | `evaluation: [BELOW, MET]` | JUnit (`MetricGoal`) + MockMvc |
| a11 | D-357, D-114 | administrativo propone meta 90 % | circuito | propuesta pendiente, aprueba el director | Testcontainers |
| a12 | — | `from=2026-03&to=2029-12` / `from > to` | — | 400 `INVALID_MONTH_RANGE` | JUnit (`MonthRange`) + PIT |
| a13 | — | 24 meses × 400 alumnos de datos sembrados | cada panel | responde < 500 ms en la máquina de CI (timer registrado) | Testcontainers (medición, no umbral duro) |
| a14 | — | PIT | `billing.reporting.domain..` | ≥ 90 % | PIT local |

### V2-19b — Foto diaria y stock

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| b01 | D-146 | vencidas el 31/3 con 10, 45, 70 y 120 días de atraso, 100.000,00 cada una | foto del 31/3 | 100.000,00 en cada balde; 4 alumnos | Temporal |
| b02 | D-146 | saldo −80.000,00 por una cuota no vencida | foto | 0 vencido | Testcontainers |
| b03 | — | la noche corre dos veces el 31/3 | — | una foto por moneda y alcance | Testcontainers |
| b04 | — | falta la foto del 31/3, existe la del 30/3 | `collections-stock` marzo | usa la del 30/3 con `partial: true` | Testcontainers |
| b05 | D-097 | deuda ARS y USD | foto | filas separadas; ninguna suma | Testcontainers |
| b06 | — | filtro por carrera | `collections-stock` | usa las filas de esa carrera | MockMvc |
| b07 | D-122 | 2 suspensiones, 1 levantamiento y 1 baja por mora en abril | `payment-standing-changes` abril | 2 / 1 / 1 | Testcontainers (con V2-09d) |
| b08 | — | año completo de un alumno que paga tarde, se suspende y paga | temporal marzo → diciembre | cada foto coherente con el `BillingInvariantChecker` del día | Temporal |

### V2-19c — Corridas y salud

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| c01 | D-160 | corrida del 1/4 con 50 candidatas: 45 emitidas, 3 suspendidas (no corresponde), 2 fallidas | `monthly-run` abril | 45 / 3 por `decision_code` / 2 | Testcontainers (con V2-11b) |
| c02 | D-052 | 10 borradores, 8 aprobados en 2 días, 2 descartados | `monthly-run` | M4 con tiempo promedio 2 días | Testcontainers |
| c03 | — | noches del 1 al 30/4 con una sin correr y una parcial | `nightly-health` abril | 28 ok, 1 parcial, 1 "no corrió" | Testcontainers |
| c04 | D-356 | `git grep batch_execution_log -- backend/src/main/java/com/red_escuela/backend/billing/reporting` | — | 0 | verificación del PR |

### V2-19d1 — Fundación de gráficos

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| d1-01 | D-358 | `ChartFrame` con datos | toca "Ver como tabla" | `<table>` con encabezados y valores formateados ($ 1.234,56; 45 %; null → "—") | Vitest + RTL |
| d1-02 | D-358 | `prefers-reduced-motion: reduce` | se monta un gráfico | `isAnimationActive = false` | Vitest + RTL (`matchMedia` simulado) |
| d1-03 | D-358 | carga / vacío | — | `Skeleton` con la silueta / `EmptyState` | Vitest + RTL |
| d1-04 | D-358 | cada wrapper | — | `role="img"` con `aria-label` descriptivo | Vitest + RTL |
| d1-05 | D-358 | `ProgressBar` 45 % | — | `role="progressbar"`, `aria-valuenow=45`, texto "45 %" | Vitest + RTL |
| d1-06 | D-358 | `package.json` | — | `"recharts": "3.8.0"` exacto; ESLint prohíbe importar `recharts` fuera de `components/charts/` | script de verificación + ESLint |
| d1-07 | — | tema | claro / oscuro | los colores salen de los tokens (`--accent`, `--success`, …) | Vitest (estilos computados) o verificación manual |

### V2-19d2 — Página Financiero

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| d2-01 | D-355 | administrativo | navega | ve el ítem Financiero y la página con montos | Vitest + RTL (ruteo por rol) |
| d2-02 | D-219 | sidebar | — | Facturación = Cobranza, Corridas, Configuración | Vitest + RTL |
| d2-03 | — | cambio de filtro de moneda / carrera | — | todos los paneles se recargan con el filtro; sin recargar la página | Vitest + RTL (MSW) |
| d2-04 | D-357 | marzo por debajo de la meta | — | `StatCard` "por debajo de la meta" y línea en el gráfico | Vitest + RTL |
| d2-05 | — | panel con `available: false` | — | mensaje "Disponible cuando esté …", los demás paneles cargan | Vitest + RTL |
| d2-06 | — | click en marzo del panel de emisión | — | navega a Corridas filtrada por marzo | Vitest + RTL |
| d2-07 | — | delta | marzo 80 % contra febrero 75 % | "+5 pp" | Vitest |
| d2-08 | — | 375 px, claro/oscuro | — | sin scroll horizontal; montos sin `font-mono` | verificación manual / Playwright si Q14 está |

### V2-19e — Panel de avisos

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| e01 | D-343 | marzo: 500 mails simulados, 40 suprimidos por preferencia, 30 diferidos, 5 fallidos | `collection-reminders` | series por estado, aviso y motivo | Testcontainers |
| e02 | — | 100 alumnos con el mail del aviso (3) el 10/3; 30 pagan antes del 13/3 10:00 | % 72 h | 30 % | Testcontainers |
| e03 | — | `notification` lee pagos | — | solo por `billing.api.PaymentFactsQuery`; billing no conoce `notification_delivery` | `ModularityTest` + ArchUnit |
| e04 | D-355 | PRECEPTOR | endpoint | 403 | MockMvc |

## Partición en paquetes

| Orden | Paquete | Tests | Depende de | Base → ×1,5 |
|---|---|---|---|---|
| 1 | **V2-19a** Métricas de flujo y metas | a01–a14 | V2-06a ✅ (paneles de recargos y pago a término se enchufan con V2-09b y V2-04a2) | ~110k → **~165k** |
| 2 | **V2-19d1** Fundación de gráficos | d1-01–d1-07 | V2-18a | ~70k → **~105k** |
| 3 | **V2-19d2a** Página Financiero (núcleo) | d2-01–d2-05, d2-07, d2-08 | 19a, 19d1, V2-18a | ~100k |
| 3b | **V2-19d2b** Página Financiero (alcance y navegación) | d2-06 y el filtro por carrera o curso de d2-03 | 19d2a, páginas Corridas y Cobranza | ~60k |
| 4 | **V2-19b** Foto diaria y stock | b01–b08 | 19a, V2-09d | ~80k → **~120k** |
| 5 | **V2-19e** Panel de avisos | e01–e04 | V2-18e, 19d2 | ~60k → **~90k** |
| 6 | **V2-19c** Corridas y salud | c01–c04 | 19a, V2-11a, V2-11b | ~70k → **~105k** |

Orden: 19a ∥ 19d1 → 19d2 → (19b con V2-09d) → (19e con V2-18e) → (19c con V2-11a/b). 19a y 19d1 pueden arrancar ya (19d1 después del mockup).

## Verificación

- `./mvnw clean verify` (y con `TZ=UTC`); PIT ≥ 90 % en `billing.reporting.domain`; fila en `docs/testing/local-test-log.md`.
- QA endpoint por endpoint de cada panel con el seed demo (perfil `demo`) y contraste manual de 2 meses contra consultas SQL directas.
- Front: `npm run lint`, `npm test`; revisión visual claro/oscuro y 375 px contra el mockup de V2-18a; "Ver como tabla" en cada panel.
- Notas de la Épica 8 F4 marcadas como absorbidas (hecho al escribir esta spec).

## Definición de hecho (además de §4 de la Estrategia de pruebas)

1. Tabla de tests validada antes del código; cada fila con test y `@Tag`.
2. PIT ≥ 90 % en `billing.reporting.domain` (rango de meses, metas, baldes de antigüedad).
3. Ningún monto multi-moneda en ninguna respuesta (test por panel).
4. Ninguna página importa `recharts` fuera de `components/charts/`; `recharts` fijado exacto.
5. `ModularityTest` sin violaciones nuevas.
6. Reporte de consumo de tokens y gaps a "Deuda técnica y gaps de QA".

## Riesgos y mitigaciones

| # | Riesgo | Mitigación |
|---|---|---|
| R-01 | Consultas lentas con años de datos | índices de 19a, timer por panel (a13); caché o vista materializada solo con medición |
| R-02 | Stock histórico imposible de reconstruir | la foto diaria arranca cuanto antes (19b apenas esté V2-09d); los meses anteriores dicen "sin dato" |
| R-03 | Dos fuentes de corridas (`batch_execution_log` y v2) | 19c lee solo v2 (D-356, c04) |
| R-04 | Choque con el plan de migración de gráficos (P1 hace lo mismo que 19d1) | un solo entregable: el que llegue primero lo construye, el otro lo verifica |
| R-05 | `DirectorFinanciero.jsx` y sus tests se rompen al moverse | se migran en 19d2 en el mismo PR |

## Preguntas abiertas

- **Q19-1 — Circuito de las metas.** D-357 dice "configurables" pero no quién las cambia. Recomendado: como todo lo de Configuración de facturación, **el administrativo propone y el director aprueba** (D-114). *Bloquea:* solo a11 (default implementado así).
- **Q19-2 — Qué metas.** Se proponen 4 (pago a término ≥ 85 %, deuda vencida/facturado ≤, revisión de comprobantes ≤ 3 días hábiles, pago dentro de 72 h del aviso ≥) con solo la primera con valor por defecto. *No bloquea.*

> [!note] Corte de 19d2 (15-oct-2026, agente de 19d2a)
> 19d2 (~180k) no entra en 100k. Corte natural: **19d2a** = base de gráficos completada + página con los seis paneles de 19a; **19d2b** = lo que depende de páginas que todavía no existen en el front (Corridas y Cobranza, para el drill-down de d2-06) y el filtro por carrera o curso. 19d2a deja listos `onCategoryClick` (gráfico) y `onRowOpen` (tabla, accesible con teclado) para que 19d2b solo conecte la navegación.
