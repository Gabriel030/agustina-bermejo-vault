---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-09b2 — Recargo por mora con tasa diaria

Delta sobre [[Fase V2-09 - Mora]] §F2 y sobre el código de **V2-09b** (PR #196, rama `refactor/fase-v2-09b-late-fee-debit-note`, HEAD `949fa874`). El recargo deja de ser "un porcentaje por mes de atraso" y pasa a ser **una tasa diaria por cada día de atraso** (D-330), contada **desde el vencimiento original** si se paga después de la gracia (D-331), facturada en **una nota de débito al cierre de cada mes** por los días de ese mes y **una nota final al pagar** por los días hasta la fecha de pago (D-332). Todo lo demás de 09b sigue: ND aparte (D-060), sin tope (D-239), sobre el precio final (D-297), versión de mora del día del vencimiento (D-288), ND a 10 días sin recargo propio (D-149), congelamiento en cualquier fin (D-148, D-293), habilitación (D-210, D-294), recuperación con aviso a Secretaría (D-325).

Obligatorios: [[Fase V2-09 - Mora]] (lo que este documento no cambia sigue valiendo tal cual), [[Arquitectura y patrones - Motor de facturación v2]], [[Estrategia de pruebas - Motor de facturación v2]] (I-11 se redefine acá). Reglas: [[Registro de decisiones de facturación]] (manda sobre esta spec). Convenciones: [[Plan de implementación - Base compartida]]. Código citado: rama de #196 (`949fa874`), rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

**Motivo de negocio (D-330):** "no debería ser lo mismo que pague el día 11 que el día 25 … todos dejan vencer y pagan el último día del mes". Con el modelo mensual de #196, pagar el 12/3 o el 10/4 cuesta lo mismo (un recargo); con el diario, cada día cuesta.

## Entregas

| Paquete | Qué es | Migración | Depende de | Base → ×1,5 |
|---|---|---|---|---|
| **V2-09b2a** Modelo diario y cierre de mes | `LatePaymentTerms.dailyLateFeeRate`, migración de la configuración y de `late_fee_charge` (períodos en vez de meses de atraso), `LateFeeAccrualPeriod`, `DailyLateFeeSchedule`, `DailySimpleLateFeeCalculator`, `LateFeeAccrualPlanner`, ND de cierre de mes en el barrido de las 03:00 y al detectar la vencida, Policies ajustadas, I-11 redefinido (a, b, d–g), propiedad jqwik sin pagos, reescritura de los tests de #196 | sí | #196 (V2-09b) y #191 (V2-06b1) mergeados | ~100k → **~150k** |
| **V2-09b2b** ND final al pagar y reversión | listener de `InvoicePaidDomainEvent` con la fecha efectiva de la imputación como fecha de corte, recuperación de pagos sin ND final, reversión (los días siguen desde el último cubierto), I-11 (c, h), concurrencia pago × cierre, escenarios temporales del 11/20/25/31 y de otro mes, propiedad jqwik con pagos y reversiones, escenarios aleatorios contra Postgres | no | 09b2a | ~90k → **~135k** |

Total ≈ 190k base → **~285k con ×1,5**, más ~150k de revisión independiente (mueve plata; una sola revisión para los dos paquetes). Con la regla de lectura de billing del [[Protocolo de agentes]] (+100k, 10-oct): presupuesto 09b2a ≈ 300k, 09b2b ≈ 285k. Una sola entrega no entra en 200k: por eso se parte en dos.

## Depende de

- **#196 (V2-09b) mergeado.** Esta fase reemplaza piezas de 09b que el diseño mensual dejó en la base: `LateFeeSchedule`/`LateFeeMonth` (`billing/collections/domain/LateFeeSchedule.java:8-38`, `LateFeeMonth.java:6`), `MonthlySimpleLateFeeCalculator` (`MonthlySimpleLateFeeCalculator.java:8-16`), `month_ordinal` y `uk_late_fee_charge_origin_month` (`db/migration/V107__billing_v2_late_fee_charge.sql:20,28`), `ChargeKey.forLateFee(originId, monthOrdinal)` (`billing/invoice/domain/ChargeKey.java:53-58`), `LatePaymentTerms.monthlyLateFeeRate` (`billing/configuration/domain/LatePaymentTerms.java:10,15-16,21`), el contexto y el cargador por mes (`collections/policy/LateFeeIssuingContext.java:11-13`, `collections/service/LateFeeContextLoader.java:38-57`), el evento (`billing/events/LateFeeIssuedEvent.java:13-15`, campo `monthOrdinal`) y el texto del aviso (`notification/LateFeeNotificationListener.java:45`, "recargo mes N").
- **#191 (V2-06b1) mergeado.** `invoice_line.amount` = precio final (base − marketing); es la base diaria (D-297). #196 ya la lee así (`LateFeeContextLoader.java:76`, `line.getAmount()`).
- **Lo que se reutiliza sin cambios:** `LateFeeIssuer` (cuenta primero, después el origen, transacción propia y traducción de la violación de unicidad, `collections/service/LateFeeIssuer.java:55-98`), `LateFeeDebitNoteIssuingOperation` (`collections/operation/LateFeeDebitNoteIssuingOperation.java:87-102`: ND por `DebitNoteIssuer`, débito en la cuenta, `late_fee_charge`, imputación del saldo a favor), `LateFeeAccrualStep` dentro de `InvoiceOverdueSweepService` (03:00, ShedLock, sin cron nuevo), `LateFeeOnOverdueInvoiceListener` (`@ApplicationModuleListener` de `InvoiceMarkedAsOverdueEvent`), `LatePaymentVersionResolver`, `EnrollmentLifecycleQuery`, las 5 Policies de `CollectionsPolicySetsConfiguration.java:29-37`.
- **Lo que trae develop y usa 09b2b:** `CurrentAccountAllocationService.allocateAccountCreditToOldestInvoices` publica `InvoicePaidDomainEvent(invoiceId, accountId, cause, businessDate)` por cada factura saldada (`billing/account/service/CurrentAccountAllocationService.java:152-156`); la imputación guarda `effective_date` = fecha del dinero que la pagó (`account/domain/AllocationEffectiveDateCalculator.java`, `PaymentAllocation.effectiveDate`) y `PaymentAllocationRepository.findCurrentAllocationByInvoiceId` la devuelve (`:30-34`). `Invoice.reversePaymentAllocation` vuelve la factura a `OVERDUE` y publica `InvoiceMarkedAsOverdueEvent` si ya pasó la gracia (`billing/invoice/domain/Invoice.java:325-339`). La imputación es **por documento completo** (D-140, `Invoice.allocateFullInvoicePayment`, `:316-323`): no hay cuota "pagada en parte".

**Lo que completa:** D-330, D-331, D-332 (hoy `no implementada`; #196 implementa la versión mensual). Reemplaza la parte mensual de D-061.

**Queda sin resolver** (y quién lo retoma):
- **V2-09c tiene que reescribirse sobre el modelo diario.** Hoy su F3 anula "los recargos con fecha del hecho posterior a la fecha para la mora" (D-290) como documentos enteros; con períodos, una ND de cierre de mes puede quedar **parcialmente** después de la fecha del pago (comprobante subido el 25/3 y aprobado el 2/4, después del cierre del 31/3). 09b2b **detecta y registra** ese exceso (9B2-35) pero no lo corrige: lo corrige 09c según **Q-b2-2**.
- **Fecha del pago por transferencia = fecha de subida del comprobante (D-243, D-320):** la pone V2-04b1 en el `paidOn` del pago, que es lo que llega a `effective_date`. Hasta entonces, 09b2b usa el `effective_date` que haya (fecha del cobro registrada).
- Pantallas: la pantalla de Mora (cambios listados abajo, sin implementar) y la vista de la ND en la cuenta del alumno (período y días): **V2-14**/**V2-15** y el mockup [[Gestión · Configuración y descuentos]].
- Estado de cobranza (09d) y bajas (09e): sin cambios por esta fase (la suspensión no mira recargos, D-241).

## Decisiones que implementa

| ID | Qué hace esta fase | Implementación al mergear |
|---|---|---|
| D-330 | Tasa **diaria** cargada en la configuración de Mora, simple sobre el precio final, sin tope; reemplaza la parte mensual de D-061 | `implementada` (09b2a) |
| D-331 | Con gracia, los días se cuentan desde el vencimiento original; si paga dentro de la gracia, 0 | `implementada` (09b2a cierre, 09b2b pago) |
| D-332 | ND al cierre de cada mes por los días de ese mes si sigue impaga; ND final al pagar por los días hasta la fecha de pago; máximo una ND por cuota y mes (por tramo impago, Q-b2-3) | `implementada` (09b2a cierre, 09b2b final) |
| D-060, D-149, D-244 | ND aparte, vence a los N días de emitida, sin recargo propio, fecha del hecho = último día del período | sin cambio (suma cobertura) |
| D-288, D-182 | La versión vigente el día del vencimiento fija tasa diaria, gracia y plazo de la ND para todas las ND de esa cuota | sin cambio (suma cobertura) |
| D-293, D-148 | Congelamiento: no se cobra ningún día posterior al fin de la inscripción (el día del fin sí) | sin cambio de regla; pasa de "meses" a "días" |
| D-294, D-210 | Solo cuentan los días en que la versión vigente ese día tiene el cobro habilitado (Q-b2-4) | reinterpretada en días |
| D-297, D-099 | Base = precio final; HALF_UP a 2 decimales **por ND** (un solo redondeo por documento) | `implementada` |
| D-325 | ND recuperada más de 15 días después de su fecha del hecho: se emite igual y avisa a Secretaría | sin cambio (suma cobertura) |
| D-140, D-139 | La ND se paga después de su cuota; el dinero que no cubre la cuota entera queda a favor y no frena los días | sin cambio (suma cobertura) |
| D-243, D-308 | La fecha que corta los días es la del dinero (subida del comprobante / fecha del cobro), no la de la imputación | `implementada` (09b2b, con V2-04b1 para la transferencia) |

---

## Flujos (spec funcional)

Ejemplo base de todo el documento: cuota con precio final **100.000,00**, tasa **0,20 % diaria** (200,00 por día), **sin gracia**, ND a 10 días, cobro habilitado, vence el **jueves 11/3/2027**. "Día de atraso" = cada día **posterior** al vencimiento hasta la fecha de pago **inclusive** (D-330: vence 11/3, paga 25/3 → 14 días; paga 31/3 → 20 días).

### F1. Cuánto se cobra (09b2a; D-330, D-331, D-297, D-288, D-099)

1. **Días:** se cuentan desde el día siguiente al vencimiento original (D-331). La gracia es solo tolerancia: si la cuota se paga dentro de la gracia, son 0 días; si se paga después, se cobran todos los días desde el vencimiento.
2. **Monto de una ND:** precio final × tasa diaria × días del período, **un solo redondeo HALF_UP a 2 decimales por ND** (D-099 "por renglón"; la ND tiene un renglón). Nunca sobre recargos.
3. **Versión:** la vigente el día del vencimiento fija tasa, gracia y plazo de la ND de todas las ND de esa cuota (D-288); la **habilitación** se mira **día por día** con la versión vigente ese día (D-294, Q-b2-4) y el **congelamiento** con la versión vigente en el último día del período (como #196, `LateFeeNotFrozenPolicy.java:17-18`).
4. **Sin tope** (D-239).

Criterios:
- Dado el ejemplo base, cuando paga el 11/3, entonces 0; el 20/3, 9 días = 1.800,00; el 25/3, 14 días = 2.800,00; el 31/3, 20 días = 4.000,00 (D-330).
- Dado gracia 10 y vencimiento 11/3, cuando paga el 20/3 o el 21/3, entonces 0; el 22/3, 11 días = 2.200,00; el 25/3, 14 días = 2.800,00 (D-331).
- Dado precio final 100.001,00 al 0,17 % por 20 días, entonces la ND es 3.400,03 (redondear por día daría 3.400,00).

### F2. ND al cierre de cada mes (09b2a; D-332, D-060, D-149, D-244, D-325)

1. El barrido de las 03:00 del **día 1** (o el primero que corra después) cierra el mes anterior: para cada cuota o matrícula `OVERDUE` (D-289), emite una ND por los días de atraso **no cubiertos** de cada mes calendario ya terminado. Fecha del hecho = último día del mes; vence `emisión + plazo` (D-149).
2. Una cuota que todavía está en gracia al cerrar el mes no recibe ND ese día. **Cuando se detecta vencida** (`InvoiceMarkedAsOverdueEvent`), el listener existente emite las ND de los meses ya cerrados que le correspondan (Q-b2-7): vence 25/3 con gracia 10 → vencida el 5/4 → ese día ND de marzo por 26–31/3 con fecha del hecho 31/3.
3. Si el barrido no corrió, la primera corrida emite todos los meses cerrados que falten, cada uno con su fecha del hecho real; los que salen más de 15 días después avisan a Secretaría (D-325).
4. Una cuota `PAYMENT_UNDER_REVIEW` no recibe ND (D-153). Si el comprobante se rechaza y la cuota vuelve vencida con su vencimiento original, el listener emite en el acto los meses cerrados (D-154, D-208).
5. Congelada (D-293): el período se corta en el fin de la inscripción (el día del fin cuenta) y no hay ND de meses posteriores.

Criterios:
- Dado el ejemplo base impago, cuando corre el barrido el 1/4, entonces una ND de 4.000,00 (12–31/3, 20 días), fecha del hecho 31/3, vence 11/4; el 1/5 otra de 6.000,00 (1–30/4, 30 días); del 2/4 al 30/4 ninguna.
- Dado vencimiento 25/3 con gracia 10, cuando corre el 1/4, entonces nada; cuando se detecta vencida el 5/4, entonces ND de marzo 26–31/3 (6 días, 1.200,00); el 1/5, ND de abril (30 días).
- Dado una baja el 20/3 con congelamiento, entonces la ND de marzo es por 12–20/3 (9 días, 1.800,00) y no hay más.

### F3. ND final al pagar (09b2b; D-332, D-243, D-308, D-140)

1. Cuando la cuota queda `PAID` por una imputación (`InvoicePaidDomainEvent` con causa `FULL_PAYMENT_ALLOCATED`), se emite **una ND final** por los días no cubiertos desde el vencimiento hasta la **fecha de pago** inclusive, partidos por mes calendario. Fecha de pago = `effective_date` de la imputación vigente de la cuota (la fecha del dinero: subida del comprobante, D-243; fecha del cobro en efectivo, D-308), no la fecha en que se imputó.
2. Si la fecha de pago cae dentro de la gracia (≤ vencimiento + gracia), no hay ND (D-331).
3. Normalmente es una sola ND (la del mes del pago). Si el cierre de un mes anterior todavía no corrió (pago del 1/4 a la madrugada, barrido caído), la misma conciliación emite también esos meses: nunca dos ND para los mismos días.
4. **Pagos parciales:** la imputación es por documento completo (D-140); un pago que no alcanza para la cuota queda a favor (D-139), la cuota sigue `OVERDUE` y los días siguen corriendo hasta el pago que la salda. La ND final se emite **al saldar**, no al primer pago (derivado de D-140/D-139; ver Q-b2-1 para la NC de reducción de deuda).
5. Si la fecha de pago es **anterior** a días ya facturados por un cierre (efectivo del 28/3 cargado el 2/4; comprobante subido el 25/3 aprobado el 2/4), no se emite nada nuevo y el exceso queda registrado para 09c (Q-b2-2).
6. Congelada: la ND final se corta en el fin de la inscripción.

Criterios:
- Dado el ejemplo base, cuando paga el 20/3, entonces una ND final de 1.800,00 (12–20/3), fecha del hecho 20/3; el 31/3, **una sola** ND de 4.000,00 y el cierre del 1/4 no emite nada (D-332).
- Dado el cierre de marzo emitido (4.000,00), cuando paga el 9/4, entonces una ND final de 1.800,00 (1–9/4) (D-332).
- Dado 50.000,00 pagados el 20/3, entonces la cuota sigue `OVERDUE`, el cierre del 1/4 emite 20 días y al completar el 9/4 sale la ND de 1–9/4.

### F4. Reversión de un pago (09b2b; D-290, D-331)

1. Si se revierte la imputación que saldó la cuota y ya pasó la gracia, la cuota vuelve a `OVERDUE` (existe, `Invoice.java:325-339`). Las ND emitidas **quedan** (D-290: si se rechaza, quedan todos los recargos).
2. Los días siguen corriendo **desde el día siguiente al último cubierto** por una ND; el próximo cierre o el próximo pago los factura. Por eso, después de una reversión, un mes puede tener **dos ND** (la final hasta el pago revertido y la del cierre por el resto) — Q-b2-3.
3. Si el pago revertido había sido antes del vencimiento (sin ND), los días corren desde el vencimiento original.

Criterios:
- Dado marzo cerrado, pago el 9/4 (ND 1–9/4) y reversión el 15/4, cuando cierra abril, entonces ND 10–30/4 (21 días, 4.200,00); cuando paga el 10/5, entonces ND 1–10/5 (2.000,00). Cobertura 12/3–10/5 sin huecos ni días repetidos.
- Dado un pago del 5/3 revertido el 20/4, entonces el listener emite marzo (20 días) en el acto y el 1/5 abril (30 días).

---

## Patrón de diseño usado

- **Strategy (reutilizada de 09b, cambia la implementación)** — `LateFeeCalculationStrategy` pasa a `calculateLateFee(NonNegativeMoney finalLinePrice, Percentage dailyRate, int chargedDays)`; `DailySimpleLateFeeCalculator` reemplaza a `MonthlySimpleLateFeeCalculator` (multiplica primero, redondea una vez). Cambiar la fórmula sigue siendo cambiar el bean de `CollectionsPolicySetsConfiguration`, sin tocar el paso.
- **Value Object** — `LateFeeAccrualPeriod(firstDay, lastDay)`: invariantes en el constructor (`firstDay ≤ lastDay`, mismo mes calendario), `days()`, `accrualMonth()`. Reemplaza a `LateFeeMonth`. `DailyLateFeeSchedule(originDueDate, gracePeriodDays)` reemplaza a `LateFeeSchedule`: `firstChargeableDay()` (= vencimiento + 1, D-331), `isPastGraceOn(date)`, `splitByCalendarMonth(from, to)`. Un período nunca cruza meses: es lo que hace cumplir "una ND por mes" por construcción.
- **Domain Service puro (nuevo)** — `LateFeeAccrualPlanner`: dado el cronograma, los períodos ya cubiertos, el corte (fin del último mes cerrado si está `OVERDUE`; fecha de pago si está `PAID`), la línea de tiempo de versiones y el fin de la inscripción, devuelve los períodos que faltan con sus días cobrables. Es la "conciliación en vez de solo emitir" de la decisión técnica 3 de [[Fase V2-09 - Mora]], ahora con días: **un solo cálculo** para el cierre, el pago, la recuperación y la reversión, y es lo que ejerce la propiedad jqwik con código de producción. Va en `billing.collections.domain` (PIT).
- **Specification / Policy (reutilizada)** — las 5 Policies de `DEBIT_NOTE_ISSUING` siguen; `LateFeeChargingEnabledPolicy` niega si el período no tiene **ningún** día habilitado y `LateFeeNotFrozenPolicy` si el período empieza después del fin; los días parciales los cuenta el planner, no la Policy (una Policy da sí/no, no cantidades).
- **Idempotent Receiver (cambia la clave)** — `LF:<origen>:D<primer día del período>` en `charge_key` + `unique (origin_invoice_id, period_start)` + **exclusión de rangos superpuestos** por origen. La clave por mes calendario no alcanza (después de una reversión hay dos ND en el mismo mes) y la clave por ordinal de 09b no sirve (no existe "mes de atraso").
- **Event-driven trigger (Observer después del commit)** — `LateFeeOnInvoiceSettledListener` (`@ApplicationModuleListener` de `InvoicePaidDomainEvent`, como `LateFeeOnOverdueInvoiceListener`): nunca síncrono, para no invertir el orden de locks (nota del orquestador sobre #193: factura → cuenta).
- **Template de paso nocturno (reutilizado)** — `LateFeeAccrualStep` sigue paginando por id con una transacción por fila; solo cambia qué corte le pasa al planner.

## Decisiones de diseño (técnicas, con su motivo)

1. **Período = tramo de días dentro de un mes calendario, no "mes de atraso".** D-332 agrupa por mes calendario (cierre del 31/3, final del 9/4); el ordinal de 09b se calculaba desde el vencimiento (`firstLateFeeDate().plusMonths(k-1)`) y no coincide con ningún mes calendario.
2. **La clave idempotente es el primer día del período.** Respuesta a "¿sirve `uk_late_fee_charge_origin_month`?": **no**, por dos casos. (a) Pago el 31/3, el mismo día del cierre: el pago y el cierre calculan el mismo período 12–31/3 → misma clave → una sola ND (correcto también con `unique (origen, mes)`). (b) Pago el 9/4 y reversión el 15/4: abril tiene 1–9/4 (final) y 10–30/4 (cierre) → `unique (origen, mes)` rechazaría la segunda y perdería 21 días. Con `unique (origin_invoice_id, period_start)` + `EXCLUDE USING gist (origin_invoice_id WITH =, daterange(period_start, period_end, '[]') WITH &&)`, (a) da una sola ND, (b) da dos, y ningún día se cobra dos veces aunque la verificación previa falle. Pago el 9/4 después del cierre de marzo: abril no tenía nada, no hay conflicto.
3. **Corte según el estado del origen, leído bajo lock.** `OVERDUE` → fin del último mes terminado (`businessDate.withDayOfMonth(1).minusDays(1)`); `PAID` → `effective_date` de la imputación vigente; `PAYMENT_UNDER_REVIEW` → nada. Así el barrido y el listener del pago no pueden pisarse: el que llega segundo ve lo emitido y no emite.
4. **El día del pago cuenta como día de atraso** (D-330: 11/3 → 25/3 = 14 días = días en (11/3, 25/3]).
5. **Redondeo una vez por ND** (D-099 por renglón): `HALF_UP(base × tasa × días, 2)`. La suma de las ND puede diferir en centavos del total "exacto" del atraso; es lo aceptado por D-099 y la propiedad lo acota (≤ 0,005 × cantidad de ND).
6. **Fecha de pago = `effective_date` de la imputación**, no `businessDate` del evento: el evento trae la fecha en que se imputó (aprobación del comprobante, carga del efectivo), que puede ser días después del dinero (D-243, D-266, D-308).
7. **Recuperación del pago:** el listener usa el registro de publicaciones de Modulith (se republica si falló); además `LateFeeAccrualStep` revisa las cuotas `PAID` con imputación vigente de los últimos 35 días cuyo `effective_date` pase la gracia y tenga días sin cubrir (`findRecentlySettledLateFeeOriginIdsAfter`). Barato y cierra el hueco de un listener caído.
8. **Precisión de la tasa:** `Percentage` guarda 6 decimales de fracción, pero `ValueObjectJacksonModule.writePoints` serializa los puntos con 2 decimales (`shared/domain/Percentage.java:35-37`): 0,1667 % viajaría como 0,17 %. Se fija la tasa diaria a **2 decimales de porcentaje** y la Policy de coherencia rechaza más (Q-b2-5), en vez de cambiar el serializador compartido.
9. **El exceso por pago con fecha anterior a un cierre no se corrige en 09b2b** (necesita NC, que es de 09c): se registra (`warn` + métrica) para que 09c lo resuelva sin buscarlo a mano.

## Diseño técnico

### Configuración (`LatePaymentTerms`, 09b2a)

```java
public record LatePaymentTerms(int gracePeriodDays, Percentage dailyLateFeeRate, int suspensionAfterDays, int suspensionAfterInvoiceCount,
                               boolean blockNewEnrollmentsWhenOverdue, int lateFeeDebitNoteDueDays, boolean freezeLateFeesOnWithdrawal,
                               boolean lateFeeChargingEnabled) implements ConfigurationValues
```

- `monthlyLateFeeRate` → `dailyLateFeeRate` (`LatePaymentTerms.java:10,15-16,21`, `initial()` en `:35`). El deserializador estricto de #196 (`@JsonAnySetter`, `:26-29`) ya rechaza la clave vieja: una propuesta con `monthlyLateFeeRate` da 400 `INVALID_LATE_PAYMENT_SETTINGS`.
- `LateFeeSettingsCoherencePolicy` (`billing/configuration/policy/LateFeeSettingsCoherencePolicy.java:16-33`) suma: tasa diaria con a lo sumo 2 decimales de porcentaje y dentro del rango de Q-b2-5.
- `CreateLatePaymentSettingsOperation` (endpoint legacy `POST /late-payment-settings`) y su DTO pasan a la tasa diaria; hereda la habilitación como en #196 (9B-04).

### Dominio (`billing.collections.domain`, 09b2a)

```java
record LateFeeAccrualPeriod(LocalDate firstDay, LocalDate lastDay) {
    int days()
    YearMonth accrualMonth()
}

record DailyLateFeeSchedule(LocalDate originDueDate, int gracePeriodDays) {
    LocalDate firstChargeableDay()                                  // originDueDate + 1
    boolean isPastGraceOn(LocalDate date)                           // date > originDueDate + gracePeriodDays
    List<LateFeeAccrualPeriod> splitByCalendarMonth(LocalDate from, LocalDate to)
}

record LateFeeCutoff(LateFeeCutoffKind kind, LocalDate lastDay)     // MONTH_CLOSE | SETTLEMENT
record PlannedLateFeePeriod(LateFeeAccrualPeriod period, int chargedDays, LateFeeCutoffKind kind)

final class LateFeeAccrualPlanner {
    List<PlannedLateFeePeriod> planMissingPeriods(DailyLateFeeSchedule schedule, List<LateFeeAccrualPeriod> coveredPeriods, LateFeeCutoff cutoff,
                                                  Predicate<LocalDate> chargingEnabledOn, Optional<LocalDate> frozenAfter)
}

interface LateFeeCalculationStrategy { NonNegativeMoney calculateLateFee(NonNegativeMoney finalLinePrice, Percentage dailyRate, int chargedDays); }
final class DailySimpleLateFeeCalculator implements LateFeeCalculationStrategy { }
```

Reglas de `planMissingPeriods`: vacío si `!schedule.isPastGraceOn(cutoff.lastDay())`; desde = máx(`firstChargeableDay`, último día cubierto + 1) — con huecos por reversión, "último día cubierto" es el fin del último período antes del corte; hasta = mín(`cutoff.lastDay`, `frozenAfter`); partido por mes; cada período con `chargedDays` = días con `chargingEnabledOn`; los de 0 días no se devuelven. Se borran `LateFeeSchedule`, `LateFeeMonth`, `MonthlySimpleLateFeeCalculator` y sus tests (reemplazados, ver tabla de mapeo).

### `LateFeeCharge` y `late_fee_charge` (09b2a)

| Campo | Regla |
|---|---|
| `period_start`, `period_end` | días cubiertos (inclusive), mismo mes; `period_start > fecha de vencimiento del origen` (verificado en el dominio y en I-11) |
| `fact_date` | = `period_end` (D-244); `CHECK fact_date = period_end` |
| `charged_days` | 1 … `period_end − period_start + 1` (menos si hubo días deshabilitados) |
| `daily_rate` | ex `monthly_rate`: foto de la tasa diaria de la versión al vencimiento |
| `cutoff_kind` | `MONTH_CLOSE` / `SETTLEMENT` (auditoría: qué disparó la ND) |
| `settlement_allocation_id` | la imputación cuya `effective_date` cortó (solo `SETTLEMENT`) |
| se borra | `month_ordinal`, `uk_late_fee_charge_origin_month` |

`LateFeeCharge.recordLateFeeCharge(debitNoteId, originInvoiceId, accountId, PlannedLateFeePeriod, versionId, dailyRate, baseAmount, Optional<Long> settlementAllocationId)`.

### `ChargeKey` (09b2a)

`ChargeKey.forLateFee(Long originInvoiceId, LocalDate periodStart)` → `"LF:" + originInvoiceId + ":D" + periodStart` (ISO, p. ej. `LF:812:D2027-03-12`). Reemplaza la firma por ordinal (`ChargeKey.java:53-58`).

### Contexto, cargador y Policies (09b2a)

- `LateFeeIssuingContext` (`collections/policy/LateFeeIssuingContext.java:11-13`): `LateFeeMonth month` → `PlannedLateFeePeriod period`; `factDateTerms` = versión vigente en `period.lastDay()`; suma `int enabledDays` (para la Policy). `lateFeeAmount` lo calcula el cargador con la estrategia y `chargedDays`.
- `LateFeeContextLoader.loadMissingMonthContexts` → `loadMissingPeriodContexts(Invoice origin, List<LateFeeAccrualPeriod> covered, LocalDate businessDate)`: arma el `LateFeeCutoff` por estado (decisión 3), la línea de tiempo de habilitación (versiones vigentes en cada día del rango, una consulta por rango) y delega en el planner. Estados candidatos: `OVERDUE` y `PAID` (09b2b); `PAYMENT_UNDER_REVIEW` sigue entrando para que la Policy lo niegue con su código.
- `LateFeeCandidateFinder` / `LateFeeAccrualService` / `LateFeeIssuer`: el ordinal pasa a `LocalDate periodStart`; `LATE_FEE_UNIQUE_CONSTRAINTS` (`LateFeeIssuer.java:30`) suma `uk_late_fee_charge_origin_period_start` y `ex_late_fee_charge_no_overlapping_days` (SQLState `23P01` para la exclusión, además de `23505`).
- `LateFeeDebitNoteIssuingOperation.conceptOf` (`:128-131`): "Recargo por mora F-… del 12/03 al 31/03 (20 días)".
- `LateFeeChargeRepository`: `findCoveredPeriodsByOriginInvoiceId` (reemplaza `findMonthOrdinalsByOriginInvoiceId`, `:16-17`).

### Disparadores

| Disparador | Paquete | Corte | Qué hace |
|---|---|---|---|
| `LateFeeAccrualStep` en el barrido de las 03:00 (existe) | 09b2a | `MONTH_CLOSE` = fin del último mes terminado | concilia cada origen `OVERDUE` (consulta existente `findOverdueLateFeeOriginIdsAfter`); sin cambios de horario ni de ShedLock |
| `LateFeeOnOverdueInvoiceListener` (existe) | 09b2a | `MONTH_CLOSE` | al detectarse vencida (o volver vencida por rechazo o reversión) emite los meses cerrados |
| `LateFeeOnInvoiceSettledListener` (nuevo, `@ApplicationModuleListener` de `InvoicePaidDomainEvent` con causa `FULL_PAYMENT_ALLOCATED`) | 09b2b | `SETTLEMENT` = `effective_date` de `findCurrentAllocationByInvoiceId` | emite la ND final (y los meses sin cerrar si los hay) |
| Recuperación de pagos en `LateFeeAccrualStep` | 09b2b | `SETTLEMENT` | `InvoiceRepository.findRecentlySettledLateFeeOriginIdsAfter(lastId, since = hoy − 35, page)` |

### Evento y aviso

`LateFeeIssuedEvent` (`billing/events/LateFeeIssuedEvent.java:13-15`): `int monthOrdinal, LocalDate factDate` → `LocalDate periodStart, LocalDate periodEnd, int chargedDays, LateFeeCutoffKind cutoffKind`; `issuedAfterFiscalWindow()` sigue sobre `periodEnd`. `LateFeeNotificationListener.java:45`: "La nota de débito ND-… (recargo del 12/03 al 31/03, 20 días, de la factura F-…)". El front (`frontend/src/lib/notificaciones.js:23-24`) no cambia de etiquetas.

### Repositorios y excepciones

`LateFeeChargeRepository.findCoveredPeriodsByOriginInvoiceId`, `existsByOriginInvoiceIdAndPeriodStart`; `InvoiceRepository.findRecentlySettledLateFeeOriginIdsAfter` (09b2b). Sin excepciones nuevas: la violación de unicidad o de exclusión se traduce a "ya emitido" (sin 500), como en #196.

### Observabilidad

- `info` por ND: `nota, origen, período (desde–hasta), días cobrados, días del período, tasa diaria, base, monto, corte (MONTH_CLOSE/SETTLEMENT), imputación, versión de mora, días de demora` (extiende `LateFeeDebitNoteIssuingOperation.java:113-117`).
- `warn` por ND fuera de la ventana de 15 días (existe) y **por exceso**: pago con fecha anterior a días ya facturados (`origen, imputación, fecha de pago, último día cubierto, días de más`) — insumo de 09c.
- Métricas: `billing_late_fees_issued_total{currency, cutoff_kind}`, `billing_late_fees_amount_total{currency}`, `billing_late_fees_charged_days_total{currency}`, `billing_late_fees_overcharged_days_total` (exceso pendiente de 09c).
- `BatchExecutionLog` del barrido suma `recargosCierre`, `recargosPagoRecuperados`.
- Soporte ve por factura sus ND con período, días y foto (tasa, base, versión) en `late_fee_charge`.

## Migración

Número: lo asigna el orquestador al abrir el PR de 09b2a (mirar `origin/develop` y `origin/master`; hoy V107 es de #196 y V104–V106 están reservadas). Sin datos productivos (todo local/demo), pero Flyway exige números crecientes.

1. **Precondición:** `DO $$ … IF EXISTS (select 1 from late_fee_charge) THEN RAISE EXCEPTION 'V2-09b2: late_fee_charge tiene recargos mensuales; regenerar la base demo' …` (Q-b2-6 b). Con V107 todas las versiones quedaron con el cobro deshabilitado (D-210), así que fuera de los tests no debería haber filas.
2. **Configuración:** en `configuration_version` de ámbito `LATE_PAYMENT`: `config_values - 'monthlyLateFeeRate' || jsonb_build_object('dailyLateFeeRate', round((monthlyLateFeeRate)::numeric / 30, 4), 'lateFeeChargingEnabled', false)` (5 % → 0,17 %, en puntos con 2 decimales; Q-b2-6 a), y una fila de historial por versión con motivo "D-330: la tasa de mora pasa a ser diaria; el cobro queda deshabilitado hasta que el director revise la tasa (D-210)", igual que V107 (`V107…sql:5-13`).
3. **`late_fee_charge`:** `create extension if not exists btree_gist`; `drop constraint uk_late_fee_charge_origin_month`; `drop column month_ordinal`; `rename column monthly_rate to daily_rate`; `add column period_start date not null, period_end date not null, charged_days integer not null, cutoff_kind varchar(20) not null check (cutoff_kind in ('MONTH_CLOSE','SETTLEMENT')), settlement_allocation_id bigint references payment_allocation (id)`; checks `period_end >= period_start`, `date_trunc('month', period_start) = date_trunc('month', period_end)`, `fact_date = period_end`, `charged_days between 1 and (period_end - period_start + 1)`, `(cutoff_kind = 'SETTLEMENT') = (settlement_allocation_id is not null)`; `constraint uk_late_fee_charge_origin_period_start unique (origin_invoice_id, period_start)`; `constraint ex_late_fee_charge_no_overlapping_days exclude using gist (origin_invoice_id with =, daterange(period_start, period_end, '[]') with &&)`.

## Invariante I-11 (redefinido por D-330/D-332; actualizar la Estrategia de pruebas y `BillingInvariantChecker.lateFeesRespectTheRedefinedI11`)

| | Regla | Paquete |
|---|---|---|
| a | Ningún día de una factura de origen está cubierto por dos ND (vivas o anuladas: anular no libera, D-202) | 09b2a |
| b | Cada período está dentro de un mes calendario, empieza después del vencimiento del origen y `charged_days` = días del período en que la versión vigente ese día tenía el cobro habilitado (`generate_series` sobre el período) | 09b2a |
| c | A lo sumo una ND por origen y mes **por tramo impago**: dos ND del mismo origen y mes solo si hay una reversión de imputación del origen entre ellas | 09b2b |
| d | Ninguna ND sobre una ND ni sobre un cargo que no devenga (D-149, D-289) | se mantiene |
| e | Ningún día cobrado posterior al fin de una inscripción congelada (D-293) | se mantiene, sobre `period_end` |
| f | `amount` de la ND = `HALF_UP(base_amount × daily_rate × charged_days, 2)` | 09b2a |
| g | Ninguna ND de una factura `PAYMENT_UNDER_REVIEW` con período posterior al inicio de la revisión (I-10) | 09b2a |
| h | **Completitud** (al final de un escenario, con las publicaciones de eventos drenadas): una cuota `PAID` con fecha de pago P > vencimiento + gracia tiene cubiertos todos los días cobrables de (vencimiento, P]; una `OVERDUE` todos los de los meses cerrados | 09b2b |

## Tests

Valores por defecto, salvo que la fila diga otra cosa: precio final **100.000,00**, tasa **0,20 % diaria** (200,00 por día), **gracia 0**, plazo de la ND 10 días, cobro habilitado, congelar en sí, la cuota vence el **11/3/2027**. Herramientas y convenciones como en las tablas de 09b: **JUnit** puro; **TC** Testcontainers con `AbstractIntegrationTest`; **MutableClock** (`shared/time/MutableClock`) con `BillingInvariantChecker.assertAllBillingInvariantsHold()` después de cada paso; **Hilos** reales contra Postgres; **jqwik** ≥ 1000 intentos y semilla fija; **PIT** perfil `mutation` con fila en `docs/testing/local-test-log.md`. Todo test lleva `@Tag("D-xxx")`. Los casos de redondeo usan montos donde HALF_UP y HALF_EVEN difieren.

### Tests de #196 que se reemplazan (la regla que probaban cambió por D-330/D-332; no es aflojarlos)

| 9B (#196) | Pasa a | Por qué |
|---|---|---|
| 9B-01, 9B-02 | 9B2-06 | un recargo por mes de atraso → ND por días al cierre |
| 9B-06 | 9B2-03 | tasa × base → tasa × base × días, un redondeo |
| 9B-07, 9B-08, 9B-09 | 9B2-08, 9B2-09, 9B2-10 | habilitación por fecha del hecho → por día |
| 9B-16, 9B-17, 9B-18 | 9B2-12, 9B2-15, 9B2-16 | clave por ordinal → por primer día del período |
| 9B-19, 9B-20 | 9B2-04, 9B2-17 | `plusMonths` desde el origen → meses calendario |
| 9B-21 | 9B2-11 | congelamiento por fecha del hecho → por día |
| 9B-28 | 9B2-20, 9B2-21, 9B2-45, 9B2-46 | I-11 redefinido |
| 9B-03, 9B-04, 9B-05, 9B-10…9B-15, 9B-22…9B-27, 9B-29 | se mantienen con los valores nuevos | la regla no cambia; cambia el monto esperado |

### V2-09b2a — Modelo diario y cierre de mes

| ID | Dado | Cuando | Entonces | D-xxx | Herramienta | Debe verse fallar primero |
|---|---|---|---|---|---|---|
| 9B2-01 `latePaymentTermsRequireDailyRateAndRejectMonthlyRate` | `jsonb` o propuesta con `monthlyLateFeeRate`; otra sin tasa; otra con 0,175 % | se deserializa / se propone | 400 `INVALID_LATE_PAYMENT_SETTINGS` en los tres (clave desconocida, obligatoria, más de 2 decimales) | D-330 | JUnit (Jackson) + MockMvc | aceptar `monthlyLateFeeRate` como alias (`@JsonAlias`): la tasa mensual se toma como diaria (×30) |
| 9B2-02 `migrationConvertsMonthlyToDailyRateAndDisablesCharging` | Flyway hasta V107 con una versión al 5 % habilitada y otra al 4 %; `late_fee_charge` vacía / con una fila | migra | 0,17 % y 0,13 %, `lateFeeChargingEnabled = false`, sin `monthlyLateFeeRate`, una fila de historial "D-330" por versión; con una fila en `late_fee_charge`, la migración falla con el mensaje de la precondición | D-330, D-210 | TC (migración con datos de forma vieja) | olvidar `lateFeeChargingEnabled = false`: la versión habilitada cobra 0,17 % sin revisión del director |
| 9B2-03 `dailyLateFeeRoundsHalfUpOncePerDebitNote` | 100.002,00 × 0,25 % × 1 día; 100.001,00 × 0,17 % × 20 días; 100.000,00 × 0,20 % × 0 días | se calcula | 250,01 (HALF_EVEN da 250,00); 3.400,03 (redondear por día da 3.400,00); 0,00 | D-099, D-330 | JUnit (`DailySimpleLateFeeCalculator`) + PIT | redondear cada día antes de multiplicar, o `HALF_EVEN` |
| 9B2-04 `accrualPeriodsAreSplitByCalendarMonth` | vence 11/3/2027; vence 20/2/2028 | se parte hasta el 9/5/2027; hasta el 2/3/2028 | 12–31/3 (20), 1–30/4 (30), 1–9/5 (9); 21–29/2/2028 (9, bisiesto), 1–2/3 (2); `LateFeeAccrualPeriod` rechaza 25/3–2/4 | D-332 | JUnit (`DailyLateFeeSchedule`, `LateFeeAccrualPeriod`) + PIT | partir en bloques de 30 días: el corte cae el 10/4 |
| 9B2-05 `graceIsToleranceAndDaysCountFromOriginalDueDate` | gracia 10, vence 11/3 | el planner con corte de pago 20/3, 21/3, 22/3, 25/3 | vacío, vacío, 12–22/3 (11 días), 12–25/3 (14 días) | D-331 | JUnit (`LateFeeAccrualPlanner`) + PIT | contar desde vencimiento + gracia + 1 (como `LateFeeSchedule.firstLateFeeDate`, `:17-19` de #196): 22/3 da 1 día |
| 9B2-06 `monthCloseIssuesOneDebitNotePerMonthForUnpaidInstallment` | cuota impaga | MutableClock día a día del 11/3 al 2/5 corriendo el barrido real | 1/4: ND 4.000,00, 12–31/3, 20 días, fecha del hecho 31/3, vence 11/4, clave `LF:<id>:D2027-03-12`, `cutoff_kind = MONTH_CLOSE`; 1/5: ND 6.000,00 (30 días); ninguna ND los demás días; cuota en 100.000,00 | D-332, D-330, D-060, D-149, D-244 | MutableClock + TC + invariantes | conciliar con corte = hoy: aparece una ND por día |
| 9B2-07 `installmentStillInGraceAtMonthCloseIsChargedWhenItBecomesOverdue` | vence 25/3, gracia 10 | corre el 1/4; se detecta vencida el 5/4; corre el 1/5 | 1/4: nada; 5/4 (listener): ND marzo 26–31/3, 6 días, 1.200,00, fecha del hecho 31/3, emitida 5/4; 1/5: ND abril 30 días | D-331, D-332 (Q-b2-7) | MutableClock + TC + Awaitility (por id de evento) | listener con corte = hoy: la ND del 5/4 cruza meses (26/3–5/4) |
| 9B2-08 `allDebitNotesOfAnInstallmentUseTheRateAndGraceOfItsDueDateVersion` | versión A 0,20 %, gracia 0; versión B 0,30 %, gracia 5 desde el 1/4; marzo vence 11/3, abril 11/4 | cierres del 1/4 y 1/5 | marzo: 4.000,00 y 6.000,00 (A); abril: vencida el 17/4, ND 12–30/4, 19 días × 300,00 = 5.700,00 (B) | D-288, D-182 | MutableClock + TC | leer la tasa de la versión vigente en el período: abril de marzo sale al 0,30 % |
| 9B2-09 `chargingEnablementCountsOnlyEnabledDays` | versión deshabilitada; otra habilitada desde el 20/3; otra deshabilitada desde el 15/4 | cierres del 1/4 y 1/5 | marzo: 12 días (20–31/3) = 2.400,00 con período 12–31/3 y `charged_days` 12; abril: 14 días (1–14/4) = 2.800,00 | D-294, D-210 (Q-b2-4) | MutableClock + TC | evaluar la habilitación una vez por período con la versión del último día: marzo cobra 20 días |
| 9B2-10 `disabledChargingIssuesNothingAndNeverBackfills` | todas deshabilitadas hasta el 31/5; habilitada desde el 1/6 | MutableClock hasta el 2/7 | ninguna ND de marzo a mayo (ni al habilitar); la primera es junio (30 días) | D-210, D-294 | MutableClock + TC | dejar la Policy fuera del `PolicySet`: aparecen marzo–mayo |
| 9B2-11 `lateFeesFreezeOnEnrollmentEndCountingTheEndDay` | baja el 20/3 por (a) voluntaria, (b) mora, (c) egreso, (d) curso terminado | MutableClock hasta junio | ND marzo 12–20/3, 9 días, 1.800,00; ninguna después; con congelar en no, 20 días y abril, mayo… | D-148, D-293 | MutableClock + TC (`EnrollmentLifecycleQuery`) | cortar con `isBefore` en vez de `!isAfter`: el 20/3 no se cobra (8 días) |
| 9B2-12 `skippedRunsAreRecoveredWithRealFactDatesAndSecretariatNotice` | el barrido no corrió del 31/3 al 20/5 | corre el 21/5 | ND marzo (fecha del hecho 31/3) y abril (30/4), emitidas el 21/5 con vencimiento 31/5; aviso a Secretaría por las dos (51 y 21 días > 15); ninguna con la fecha de hoy | D-325, D-244, D-332 | MutableClock + TC | emitir un solo período 12/3–30/4: cruza meses y lo rechaza el VO |
| 9B2-13 `debitNotesAndNonAccruingChargesNeverAccrue` | ND vencida; derecho de examen, recursada, título, administrativo y anual vencidos; matrícula vencida | cierres | solo la matrícula recibe ND; la ND vencida nunca | D-149, D-289, D-155 | JUnit (Policy) + TC | quitar `LATE_FEE` del filtro de `LateFeeAppliesToInvoiceTypePolicy` |
| 9B2-14 `paymentReviewSkipsMonthCloseAndRejectionCatchesUp` | comprobante subido el 10/3 (a tiempo), cuota `PAYMENT_UNDER_REVIEW` | cierre del 1/4; rechazo el 20/4; cierre del 1/5 | 1/4 nada; 20/4 (listener): `OVERDUE` con vencimiento 11/3 y ND marzo 20 días; 1/5: abril 30 días | D-153, D-154, D-208 | MutableClock + TC + Awaitility | sacar `PAYMENT_UNDER_REVIEW` de los candidatos del cargador: el rechazo no emite marzo hasta la noche (y el cierre lo deja sin `debug` del motivo) |
| 9B2-15 `rerunsAndListenerOnTheSameDayIssueOneDebitNotePerPeriod` | cuota vencida | el barrido corre dos veces el 1/4 y el listener sobre la misma cuota | una sola ND 12–31/3 | D-332 | TC | quitar `existsByOriginInvoiceIdAndPeriodStart` y el `unique`: aparecen dos |
| 9B2-16 `databaseRejectsDuplicateAndOverlappingPeriods` | verificación previa desactivada (`@MockitoSpyBean`); inserción por SQL de 20–31/3 sobre una 12–31/3; de 25/3–2/4 | dos hilos concilian a la vez / se inserta | una sola ND, el perdedor sin 500 ("ya emitido"); el solapado lo rechaza `ex_late_fee_charge_no_overlapping_days` (23P01); el que cruza meses, el `check` | D-332 | Hilos + TC | dejar solo `unique (origen, mes)`: el solapado 20–31/3 se acepta |
| 9B2-17 `yearBoundaryClosesDecemberAndKeepsAccruing` | cuota que vence el 10/12/2027 | MutableClock hasta el 2/3/2028 | ND diciembre 11–31/12 (21 días), enero 31, febrero 29 (bisiesto); claves sin colisión | D-332 | MutableClock + TC | cortar en el último mes del año lectivo |
| 9B2-18 `debitNoteFollowsCurrencyOfOrigin` | cuota en USD | cierre | ND en USD en la cuenta USD; la ARS no cambia | D-097 | TC + invariantes | tomar la moneda de la persona |
| 9B2-19 `unallocatedCreditNeverPaysTheDebitNoteBeforeItsOrigin` | origen 100.000,00 vencido y 5.000,00 a favor | cierre del 1/4 (ND 4.000,00) | la ND queda impaga; el saldo sigue en 5.000,00 | D-140, D-089 | TC + invariantes | `continue` en vez de `break` en `OldestOverdueFirstAllocationStrategy` |
| 9B2-20 `invariantCheckerDetectsEachDailyI11Violation` | escenario limpio; inserciones por SQL de: días solapados, período que cruza meses, `charged_days` distinto de los días habilitados, monto mal redondeado, día cobrado después de una baja congelada, ND sobre ND, ND en revisión | se corre el checker | limpio: verde; cada inserción: una violación con su regla (a, b, b, f, e, d, g) | D-330, D-332, D-293, D-294, D-149 | TC | checker que solo cuenta ND por mes: no ve el solapamiento |
| 9B2-21 `dailyAccrualPlannerMatchesDayByDayOracleWithoutPayments` | secuencias aleatorias de: avanzar N días (1–45), correr o no el barrido, entrar/salir de revisión, terminar la inscripción, publicar versión (tasa, gracia), habilitar/deshabilitar, congelar sí/no | después de cada paso, con `LateFeeAccrualPlanner`, las Policies de `CollectionsPolicySetsConfiguration` y `DailySimpleLateFeeCalculator` reales | (1) ningún día cubierto dos veces; (2) cada período en un mes; (3) días cobrados = oráculo día por día (vencido, pasada la gracia, mes cerrado, habilitado ese día, no congelado, no en revisión); (4) monto = HALF_UP(base × tasa al vencimiento × días); (5) correr todos los días o salteado da los mismos períodos | D-330, D-331, D-332, D-288, D-293, D-294 | jqwik (1000, semilla fija) | encadenar el "desde" con el fin del último período + 0: un día repetido en cada mes |
| 9B2-22 `lateFeeEventAndNotificationCarryPeriodAndDays` | ND de cierre de marzo | después del commit | `LateFeeIssuedEvent` con `periodStart`, `periodEnd`, `chargedDays`, `cutoffKind`; aviso "del 12/03 al 31/03, 20 días"; un aviso por `eventId` (reentrega sin duplicar) | D-244, D-117 | TC + Awaitility | seguir mostrando "mes 1" (`LateFeeNotificationListener.java:45` de #196) |
| 9B2-23 `collectionsDailyLateFeeArchitectureAndMutation` | `billing.collections` | ArchUnit / `UseCaseBranchingTest` / PIT / catálogos | sin setters; Policies puras; planner y VOs en `domain` con PIT ≥ 90 %; catálogo de Policies y operaciones regenerado; filas D-330…D-332 en `docs/billing/decision-registry.md`; Arquitectura y Estrategia de pruebas sin "recargo mensual" y con I-11 nuevo | D-330 | ArchUnit + PIT | — |

**Total V2-09b2a: 23 tests.**

### V2-09b2b — ND final al pagar y reversión

| ID | Dado | Cuando | Entonces | D-xxx | Herramienta | Debe verse fallar primero |
|---|---|---|---|---|---|---|
| 9B2-30 `paymentOnDueDateOrWithinGraceIssuesNothing` | sin gracia / gracia 10 | paga el 11/3 / el 20/3 y el 21/3 | ninguna ND en ningún caso; el cierre del 1/4 tampoco emite (la cuota está `PAID`) | D-331 | MutableClock + TC | corte con `>=` en `isPastGraceOn`: el 21/3 con gracia 10 cobra 10 días |
| 9B2-31 `paymentInTheSameMonthIssuesFinalDebitNoteUpToPaymentDate` | ejemplo base; otro con gracia 10 | paga el 20/3; el 25/3; con gracia 10, el 25/3 | ND final 1.800,00 (12–20/3, 9 días, fecha del hecho 20/3, `SETTLEMENT`, `settlement_allocation_id`); 2.800,00 (14 días); 2.800,00 (14 días: desde el vencimiento, D-331) | D-330, D-331, D-332 | MutableClock + TC + Awaitility | tomar `businessDate` del evento como corte con el pago aprobado días después |
| 9B2-32 `paymentOnTheLastDayOfTheMonthIssuesASingleDebitNote` | ejemplo base | (a) efectivo cargado el 31/3 y barrido del 1/4; (b) barrido del 1/4 a las 03:00 y después imputación del 1/4 con fecha efectiva 31/3 | (a) una ND final 4.000,00 (12–31/3) y el cierre no emite; (b) una ND de cierre 4.000,00 y el pago no emite | D-332 | MutableClock + TC | clave por tipo de corte (`LF:<id>:CLOSE:2027-03` y `:SETTLE:…`): aparecen dos ND de 20 días |
| 9B2-33 `paymentInALaterMonthIssuesFinalDebitNoteForThatMonthOnly` | marzo cerrado (4.000,00) | paga el 9/4; otro caso, el 1/4 a las 10:00 | ND final 1.800,00 (1–9/4, 9 días); 200,00 (1/4, 1 día); marzo no se toca | D-332 | MutableClock + TC | "desde" = vencimiento + 1 sin mirar lo cubierto: 1–9/4 se reemplaza por 12/3–9/4 y el VO lo rechaza |
| 9B2-34 `paymentBeforeAMissedCloseCoversTheUnclosedMonthsToo` | el barrido no corrió del 1/4 al 5/4 | paga el 3/4 | el listener emite marzo (20 días, fecha del hecho 31/3, `SETTLEMENT`) y abril (1–3/4, 3 días); el barrido del 6/4 no emite nada | D-332, D-325 | MutableClock + TC | emitir solo el mes del pago: se pierden los 20 días de marzo |
| 9B2-35 `paymentDatedBeforeAnIssuedCloseIssuesNothingAndRecordsTheExcess` | efectivo cobrado el 28/3 y cargado el 2/4 (D-266, D-308); cierre de marzo ya emitido (20 días) | se imputa el 2/4 | ninguna ND nueva; `warn` con 3 días de más (29–31/3) y `billing_late_fees_overcharged_days_total` +3; si el cierre no había corrido, una sola ND de 17 días (12–28/3) | D-308, D-243, D-332 (Q-b2-2) | MutableClock + TC | cortar con la fecha de imputación (2/4): ND de abril 1–2/4 que no corresponde |
| 9B2-36 `partialMoneyDoesNotStopTheDays` | 50.000,00 pagados el 20/3 | cierre del 1/4; se completa el 9/4 | 50.000,00 a favor y la cuota `OVERDUE`; ND marzo 20 días; ND final 1–9/4 | D-140, D-139 | MutableClock + TC | emitir la ND final con el primer pago a cuenta (`PaymentLeftAsAccountCreditEvent`) |
| 9B2-37 `reversalResumesFromTheDayAfterTheLastCoveredDay` | marzo cerrado; pagada el 9/4 (ND 1–9/4) | se revierte la imputación el 15/4; cierre del 1/5; paga el 10/5 | ND 1–9/4 queda; 1/5: ND 10–30/4 (21 días, 4.200,00): **dos ND en abril**; 10/5: ND 1–10/5 (2.000,00); cobertura 12/3–10/5 sin huecos ni solapes | D-332, D-290 (Q-b2-3) | MutableClock + TC + invariantes | `unique (origen, mes)`: la ND 10–30/4 se traduce a "ya emitido" y se pierden 21 días (I-11 h lo detecta) |
| 9B2-38 `reversalOfAPaymentMadeBeforeTheDueDateChargesFromTheDueDate` | pagada el 5/3 | revertida el 20/4 | `OVERDUE`; el listener emite marzo (20 días) en el acto; el 1/5, abril (30 días) | D-331 | MutableClock + TC + Awaitility | tomar la fecha del pago revertido como "último día cubierto": marzo sale 26 días… o 0 |
| 9B2-39 `withdrawalBeforePaymentCutsTheFinalDebitNoteAtTheEndDate` | marzo cerrado; baja el 20/4 con congelamiento | paga el 30/4 | ND final 1–20/4 (20 días, 4.000,00), no 30 | D-293 | MutableClock + TC | aplicar el congelamiento solo al cierre de mes |
| 9B2-40 `versionChangeBetweenCloseAndPaymentKeepsTheDueDateRate` | versión A 0,20 % hasta el 31/3; B 0,30 % desde el 1/4 | marzo pagada el 9/4 | ND final 1–9/4 al 0,20 % (1.800,00) | D-288 | MutableClock + TC | tasa de la versión del día del pago: 2.700,00 |
| 9B2-41 `concurrentPaymentAndMonthCloseIssueOneDebitNotePerPeriod` | ejemplo base | (a) imputación con fecha efectiva 31/3 y cierre del 1/4 a la vez; (b) fecha efectiva 1/4 y cierre a la vez; (c) el evento del pago reentregado dos veces y el barrido | (a) una sola ND 12–31/3; (b) marzo 12–31/3 y abril 1/4, una de cada una; (c) sin duplicados; sin deadlock (cuenta primero) y sin 500 | D-332 | Hilos | listener síncrono (`@EventListener`) dentro de la imputación: orden de locks factura → cuenta y deadlock con el barrido |
| 9B2-42 `concurrentReversalAndMonthCloseKeepCoverageExact` | pagada el 9/4 | reversión y cierre del 1/5 a la vez | según el orden de commit: ND 10–30/4 en esta corrida o en la siguiente conciliación; nunca solapada; sin 500 | D-332, D-290 | Hilos + invariantes | leer el estado del origen antes del lock: el cierre ve `PAID` y no vuelve a mirar |
| 9B2-43 `failedSettlementListenerIsRecoveredOnce` | el listener falla una vez (excepción inyectada) | republicación del registro de eventos / barrido de la noche | una sola ND final 12–20/3; `findRecentlySettledLateFeeOriginIdsAfter` la encuentra si el registro no republica | D-332 | TC + Awaitility | recuperación sin filtro de cobertura: emite de nuevo y lo frena el `unique` con `warn` en cada noche |
| 9B2-44 `temporalYearOfDailyLateFees` | cinco cuotas: paga el 11, el 20, el 25, el 31 y el 9 del mes siguiente; una con reversión; otra con baja | MutableClock día a día de marzo a diciembre con el barrido real | días cobrados por cuota = 0, 9, 14, 20 y 29 (20 + 9), los de la reversión y los de la baja según 9B2-37/39; invariantes I-01…I-11 todos los días | D-330, D-331, D-332, D-293 | MutableClock + TC (matriz del PR) | cualquier error de borde de los anteriores |
| 9B2-45 `dailyAccrualPlannerMatchesDayByDayOracleWithPaymentsAndReversals` | 9B2-21 + pagar (fecha efectiva ≤ hoy, a veces anterior a un cierre), pagar en parte, revertir | ídem | (1)–(5) de 9B2-21 + (6) a lo sumo una ND por mes y tramo impago; (7) completitud (I-11 h); (8) los días de más solo aparecen con fecha de pago anterior a un cierre y se reportan | D-330, D-331, D-332, D-290, D-140 | jqwik (1000, semilla fija) | oráculo y producción con el mismo código: el oráculo es un recorrido día por día independiente, no el planner |
| 9B2-46 `randomScenariosAgainstPostgresKeepI11` | 30 semillas fijas de 9B2-45 | se ejecutan con el barrido, los listeners y la base reales | `BillingInvariantChecker` verde cada día y días cobrados = oráculo | D-330, D-332 | TC + MutableClock (`@ParameterizedTest` por semilla) | — (cubre el desvío de #196: la propiedad de I-11 era solo de dominio) |
| 9B2-47 (INALCANZABLE hoy, 16-oct: ninguna NC puede saldar una cuota; una NC que iguala la deuda se rechaza por D-167/D-202/D-127 y la beca retroactiva quedó sin objeto por D-238; se implementa cuando exista el camino real) `debtReductionCreditNoteThatSettlesTheInstallmentCutsAtItsDate` | cuota vencida; NC de reducción de deuda que la salda el 20/3 (`DEBT_REDUCTION_CREDIT_NOTE_SETTLED_INVOICE`) | se aplica | según Q-b2-1 (recomendado: ND final 12–20/3 sobre el precio final) | D-297 (Q-b2-1) | TC | — |

> Nota 2026-10-16 (V2-09b2d): el evento `DEBT_REDUCTION_CREDIT_NOTE_SETTLED_INVOICE` es inalcanzable hoy: `CreditNoteFullDebtRequiresCancellationPolicy` rechaza la NC que iguala la deuda (D-167/D-202/D-127, va por cancelación) y la beca retroactiva quedó sin objeto (D-238). Solo se probó la base con NC parcial y el pago posterior; el corte por NC se implementa si aparece un camino real.

**Total V2-09b2b: 18 tests. Total V2-09b2: 41.**

Tests existentes a adaptar (de #196, `backend/src/test/java/com/red_escuela/backend/`): `billing/collections/domain/LateFeeDomainTest`, `LateFeeAccrualProperties` (se reemplaza por 9B2-21/45), `billing/collections/policy/LateFeePoliciesTest`, `billing/collections/service/LateFeeAccrualIT`, `billing/configuration/domain/LatePaymentTermsStrictnessTest`, `ConfigurationPoliciesTest`, `VersionedConfigurationIntegrationTest`, `ConfigurationModelContractTest`, `billing/service/LatePaymentTestFixtures`, `billing/invariant/BillingInvariantChecker`, `notification/LateFeeNotificationListenerIT`. `LateFeeCapRemovalMigrationTest` no se toca (prueba V107, que no cambia).

## Pantalla de Mora (cambios de UI, sin implementar)

Mockup actual: `frontend/src/mockups/latePayment/` (worktree `usecase-architecture-pattern-12bccd`). Todo cambio pasa por `ux-advisor` antes de mostrarse (CLAUDE.md); los textos en castellano, montos sin `font-mono`.

| Archivo:línea | Hoy | Cambio |
|---|---|---|
| `latePaymentData.js:9,19` | `monthlyRate: 5` / `6` | `dailyRate: 0.17` / `0.2`; historial (`:27-28`) con "Recargo 0,13 % → 0,17 % diario" |
| `latePaymentData.js:37-39` | `monthlySurcharge(rate)` = cuota × tasa | `dailySurcharge(rate)` (96.000 × 0,17 % = 163,20 por día) y `surchargeForDays(rate, days)` para el ejemplo (30 días ≈ 4.896,00), con 2 decimales |
| `LatePaymentPage.jsx:60` | gracia: "Desde el vencimiento, antes del primer recargo" | "Si paga dentro de la gracia no hay recargo; si paga después, se cobran todos los días desde el vencimiento" (D-331) |
| `LatePaymentPage.jsx:62-64` | "Recargo mensual" · "5 %" · "suma $ X por mes" | "Recargo diario" · "0,17 % por día" · "Una cuota de $ 96.000 suma $ 163,20 por día de atraso (≈ $ 4.896 en 30 días)" |
| `LatePaymentPage.jsx:66` | "Vencimiento de cada recargo: para pagar la nota de débito" | sumar el cuándo: "Se emite una nota de débito al cierre de cada mes por los días de ese mes y otra al pagar" (D-332) |
| `LatePaymentPage.jsx:75,118` | "recargo 5 % → 6 %" | "recargo 0,17 % → 0,20 % diario" |
| `LatePaymentChangePage.jsx:37` | valida 0 < tasa ≤ 10 % | rango y decimales de Q-b2-5 (recomendado 0,01 % a 0,50 %, 2 decimales), mensaje "El recargo diario tiene que ser de 0,01 % a 0,50 %." |
| `LatePaymentChangePage.jsx:97-108` | campo "Recargo mensual", sufijo " %", hint por mes | "Recargo diario", sufijo " % por día", `decimalScale={2}`, hint con $ por día y por 30 días (hoy vs. propuesto); opcional: mini ejemplo "si vence el 10 y paga el 11 / 20 / 31" con los tres montos |
| `LatePaymentComparison.jsx:11-14,28-35` | diferencia en "puntos" enteros; detalle "por mes" | diferencia con 2 decimales ("0,03 puntos"); detalle "$ X por día · $ Y en 30 días" |
| `LatePaymentComparison.jsx:79-80` | ejemplo "suma $ X por mes en vez de $ Y" | "suma $ X por día de atraso en vez de $ Y (≈ $ … en 30 días)" |
| `ConfigurationPage.jsx:16` | "recargo 5 % mensual" | "recargo 0,17 % diario" |
| — | no hay interruptor de habilitación ni de congelamiento (ya pendiente en [[Fase V2-09 - Mora]], "Queda sin resolver") | sumarlos; al migrar, la pantalla muestra "Cobro de recargos deshabilitado hasta revisar la tasa diaria" (D-210, Q-b2-6) |

## Definition of Done

- [ ] Las tablas de tests de arriba completadas por el agente y validadas por el orquestador **antes** de escribir código de producción (Protocolo, regla del 9-oct).
- [ ] 9B2-01…9B2-23 (09b2a) y 9B2-30…9B2-47 (09b2b) en verde, cada uno visto en rojo primero con el sabotaje de su fila (anotado en el PR para los de integración).
- [ ] Ningún test de #196 borrado ni aflojado fuera de la tabla de mapeo; los reemplazados, con su ID nuevo en el PR.
- [ ] `./mvnw clean verify -P mutation` con turno del semáforo: exit 0, conteo de tests antes/después, PIT ≥ 90 % en `billing.collections.domain..` y `.policy..` (planner, VOs y calculadora incluidos), fila en `docs/testing/local-test-log.md`; también con `TZ=UTC`.
- [ ] Migración probada sobre datos de forma vieja (9B2-02) y con la precondición; número validado contra `origin/develop` y `origin/master`.
- [ ] I-11 redefinido en `BillingInvariantChecker` y en [[Estrategia de pruebas - Motor de facturación v2]]; [[Arquitectura y patrones - Motor de facturación v2]] con `DailySimpleLateFeeCalculator`; filas D-330…D-332 en `docs/billing/decision-registry.md` y en el registro de Obsidian pasan a `implementada`.
- [ ] `git grep -n "monthlyLateFeeRate\|MonthlySimpleLateFeeCalculator\|LateFeeMonth\b\|monthOrdinal\|month_ordinal" -- backend/src/main` = 0 (los `src/test` solo en `LateFeeCapRemovalMigrationTest`).
- [ ] Criterios transversales del [[Protocolo de agentes]] (naming en inglés, cero comentarios, seguridad, retrocompatibilidad: el contrato de la propuesta de mora cambia **solo** en `monthlyLateFeeRate` → `dailyLateFeeRate`, declarado; cohesión en `billing.collections`).
- [ ] Antes de mergear 09b2a: el director revisa la tasa diaria y publica la versión con el cobro habilitado cuando quiera cobrar (D-210). Paso del orquestador con Gabriel, no un test.
- [ ] Consumo real de tokens reportado; revisión independiente hecha (mueve plata).

## Verificación

- Demo con `MutableClock`: cuota que vence el 11/3 → pagar el 20/3 (ND de 1.800,00); otra impaga → el 1/4 ND de 4.000,00 → pagar el 9/4 (ND de 1.800,00); revertir y ver la ND 10–30/4 al cierre de abril.
- `GET` de las facturas del alumno: las ND con concepto "del 12/03 al 31/03 (20 días)".
- QA endpoint por endpoint de la propuesta de mora (tasa diaria, 400 con la mensual) y Karate existente sin cambios fuera de ese campo.

## Riesgos y mitigaciones

| # | Riesgo | Dónde | Mitigación |
|---|---|---|---|
| R-01 | **Doble trabajo sobre #196**: 09b2 reescribe dominio, clave, migración y la mitad de los tests de 09b | #196 | se respeta la dependencia pedida (09b2 después del merge) y la tabla de mapeo evita perder casos; alternativa más barata, para que decida el orquestador: incorporar 09b2a en #196 antes del merge (sin migración intermedia) |
| R-02 | **`btree_gist`** puede no estar disponible en el Postgres de producción del instituto | migración | es una extensión `contrib` estándar; si no se puede crear, la exclusión se reemplaza por la verificación bajo lock + I-11 (a) y se declara en el PR |
| R-03 | **Pago con fecha anterior a un cierre ya emitido** cobra días de más hasta 09c | F3.5 | `warn` + métrica (9B2-35); Q-b2-2 resuelve cómo devolverlo; 09c no se mergea sin eso |
| R-04 | **Recuperación de pagos**: un listener caído deja una cuota `PAID` sin ND final | listener | registro de publicaciones de Modulith + consulta de los últimos 35 días en el barrido (9B2-43) |
| R-05 | **Precisión de la tasa en JSON** (2 decimales de puntos) | `ValueObjectJacksonModule.writePoints`, `Percentage.points()` | Policy rechaza más de 2 decimales (9B2-01); cambiar el serializador compartido queda fuera |
| R-06 | **Orden de locks** entre la imputación (cuenta → facturas), el listener del pago y el barrido | `CurrentAccountAllocationService`, `LateFeeIssuer` | listener asíncrono después del commit (nunca dentro de la imputación); el emisor toma cuenta y después origen, como #196 (9B2-41) |
| R-07 | **V2-09c especificado sobre el modelo mensual** | [[Fase V2-09 - Mora]] F3/F4, tests c01–c12 | reescribir F3 de 09c sobre períodos antes de lanzarlo (anulación parcial por días, Q-b2-2) |
| R-08 | **Ventana fiscal de 15 días (D-325)** con gracias largas: una cuota que sale de la gracia más de 15 días después del fin del mes emite la ND de ese mes fuera de plazo | 9B2-07 | el aviso de D-325 ya cubre el caso; con gracias ≤ 15 días no ocurre |

## Preguntas abiertas

Solo lo que el registro (hasta D-332) no resuelve. Cada una con su opción recomendada.

- **Q-b2-1 — Base cuando una NC de reducción de deuda baja la cuota o la salda.** D-297 fija la base en el precio final; una NC parcial (`PARTIAL_DEBT_REDUCTION_CREDIT_NOTE_APPLIED`) reduce lo que se debe. (a) **La base sigue siendo el precio final y, si la NC salda la cuota, la ND final corta en la fecha de la NC. Recomendada** (simple, literal de D-297). (b) La base pasa a ser el saldo pendiente desde la NC. *Bloquea:* 9B2-47.
- **Q-b2-2 — Días de más por un pago con fecha anterior a un cierre ya emitido** (efectivo cargado tarde, D-266/D-308; comprobante subido antes del cierre y aprobado después, D-243). (a) **NC parcial automática `LATE_FEE_ANNULMENT` por los días sobrantes, sin pedido al director, auditada con el pago (extiende D-290 a días). Recomendada:** mantiene "una ND por mes" y la ND original intacta para AFIP. (b) Anular la ND entera y reemitir una con los días correctos (dos ND en el mes). *Bloquea:* 09c (09b2b solo registra el exceso).
- **Q-b2-3 — Reversión de un pago: segunda ND en el mismo mes.** (a) **Se acepta: la ND final hasta el pago revertido queda y el cierre factura el resto del mes en otra ND. Recomendada** (D-290: los recargos emitidos quedan; no hay que tocar documentos fiscales). (b) Anular la ND final y emitir una sola al cierre por todo el mes. *Bloquea:* 9B2-37, regla I-11 (c).
- **Q-b2-4 — Habilitación en días (D-294 hablaba de meses).** (a) **Solo cuentan los días desde el día de la habilitación (y ninguno mientras esté deshabilitada). Recomendada:** es D-294 trasladado a la unidad nueva. (b) Solo cuentan los meses completos posteriores a la habilitación. *Bloquea:* 9B2-09, 9B2-10.
- **Q-b2-5 — Precisión y rango de la tasa diaria.** (a) **2 decimales de porcentaje (pasos de 0,01 %, 10,00 por día sobre 100.000) y rango 0,01 %–0,50 % por día (≈ 0,3 %–15 % en 30 días). Recomendada** (no toca el serializador compartido; el ejemplo de D-330 es 0,17 %). (b) 4 decimales (permite 5 %/30 exacto = 0,1667 %), cambiando la serialización de `Percentage`. *Bloquea:* 9B2-01 y la validación de la pantalla.
- **Q-b2-6 — Migración de la configuración.** (a) **Convertir mensual/30 redondeado (5 % → 0,17 %), dejar el cobro deshabilitado hasta que el director revise la tasa (D-210) y exigir `late_fee_charge` vacía (regenerar la base demo si tiene recargos mensuales). Recomendada:** no hay datos productivos. (b) Cargar una tasa fija por defecto y convertir las filas mensuales existentes a períodos. *Bloquea:* 9B2-02.
- **Q-b2-7 — Cuota que todavía está en gracia al cerrar el mes** (vence 25/3, gracia 10). (a) **Al detectarse vencida (5/4) se emite la ND de marzo por 26–31/3 con fecha del hecho 31/3; cada ND queda dentro de un mes. Recomendada** (respeta "una ND por mes" y la fecha del hecho real, D-244). (b) Esos días se suman a la ND de abril (un período que cruza meses). *Bloquea:* 9B2-07.

> Nota 2026-10-21: V2-09c quedó reescrito sobre este modelo diario (D-378 anulación parcial por días, D-331 exceso dentro de la gracia) y partido en 09c1a/09c1b/09c2/09c3. Ver [[Fase V2-09 - Mora]], sección «Partición y DoR (21-oct)». R-03 y R-07 de este documento se cierran con 09c1a/09c1b.
