---
proyecto: agustina-bermejo-app
tipo: nota de impacto
estado: para decidir
---

# Impacto del año lectivo configurable (7-nov)

Decisión: [[Registro de decisiones de facturación]] **D-524** (precisa D-001, D-131, D-156, D-522). Marzo a diciembre (10 cuotas) es el default; febrero a diciembre (11 cuotas) es el segundo valor permitido. Relevado el 7-nov sobre `origin/develop` (con `git fetch`); código no modificado.

## Hallazgo principal

**El calendario ya es configurable; lo que está fijo es un tope de 10 renglones en el pago anual.** El período de cuotas de un año lectivo sale de `ProgramYearBillingTemplate` (programa x `Term`): fechas del `Term` + `recurringFeeInvoicesCount` (versionado en `configuration_version`, tipo `YEAR_TERMS`). La corrida mensual y el planificador leen ese ciclo, no un "marzo" cableado. Solo hay un "3" como valor de respaldo (sin fechas de `Term`).

## Dónde está fijado (verificado)

| Qué | Archivo:línea (origin/develop) | Efecto |
|---|---|---|
| Tope de renglones del pago anual = 10 | `billing/invoice/domain/Invoice.java:63` (`MAX_ANNUAL_UPFRONT_LINES = 10`) y `:498` (`requireLineAllowedForInvoiceType`) | **Bloqueante:** una factura `ANNUAL_UPFRONT` no admite el renglón 11 (`InvoiceLineNotAllowedForInvoiceTypeException`) |
| Política de cantidad soportada | `billing/annualupfront/policy/AnnualUpfrontLineCountSupportedPolicy.java:18-19` | Rechaza > `MAX_ANNUAL_UPFRONT_LINES`; el mensaje dice "entre 1 y 10 cuotas" |
| Mes de inicio de respaldo = marzo | `billing/planning/domain/YearCycle.java:10` (`LECTIVE_YEAR_FIRST_MONTH = 3`) y `:34` | Solo aplica si la plantilla no tiene fechas de `Term`; es el "default marzo" y puede quedar |
| Períodos del anual | `billing/annualupfront/service/AnnualUpfrontQuoteService.java:151-155` (`periodsOf`) | Ya genera `recurringFeeInvoicesCount` renglones desde `termStart`: **no cambia** |
| Cantidad de cuotas <= meses del término | `billing/configuration/policy/InstallmentCountWithinTermSpanPolicy.java:16` (D-034) | Ya valida contra el span del `Term`; **no cambia** |
| Piso de cuotas | `V89__billing_configuration_constraints.sql:7` (`>= 1`) | Sin tope superior en la base; **no cambia** |
| Fecha límite del anual | `billing/configuration/policy/AnnualUpfrontSettingsCoherencePolicy.java:19` | Compara con `check.termStart()` (inicio del término), **no con el vencimiento de la primera cuota** como pide D-522: brecha previa, a revisar |
| Matrícula | `V86__enrollment_fee_planner.sql:2` (default `first_enrollment_fee_month = 2`) y `YearCycle.java:43-47` | Con inicio en febrero la matrícula (febrero) cae en el mismo mes que la primera cuota; ver riesgos |
| Tests con "10 cuotas" | `frontend/.../academic-structure/components/NuevaCohortDialog.test.jsx:33,50`; `backend/src/test/resources/billing/planning/planning-equivalence-golden.json` (32 coincidencias de `2026-0x-01`/meses); `.../billing/planning/TestTemplateTerms.java` (11 usos de `recurringFeeInvoicesCount`); `.../billing/AnnualUpfront*` (verificar) | Los del default no cambian; hay que **agregar** escenarios de febrero |
| Seeds | `git grep` de `recurring_fee`/fechas de término en `src/main/resources` (excl. migraciones): sin resultados | No hay seed de producción que fije 10 |

## Modelo propuesto

- **Dónde:** por programa y año lectivo, que **ya existe** (plantilla x `Term`). No hay tabla nueva ni migración. Como `AnnualUpfrontSettings`, vive en la configuración versionada de esa plantilla.
- **Valores permitidos:** inicio en febrero o marzo, fin en diciembre; cantidad = meses del período. Se agrega una Policy de configuración (`YearBillingConfigurationChange`) que rechaza otro mes de inicio o un fin distinto de diciembre.
- **Default:** marzo (10 cuotas) precargado al crear la plantilla (UI y `CreateProgramYearBillingTemplateService.java:65-83`).
- **Descartado:** por institución (obliga a una tabla y a otro nivel de resolución, y los programas pueden diferir) y por ciclo `AcademicOfferingCycle` (es oferta de comisiones, no el calendario de cobro).
- **Descuento anual, matrícula, fecha límite:** el descuento se aplica por renglón (sin cambio); la matrícula no cambia; la fecha límite sigue siendo <= primera cuota.

## Paquetes propuestos

| # | Paquete | Qué cambia | Tokens | Recurso | Migración |
|---|---|---|---|---|---|
| 1 | Tope del anual | `MAX_ANNUAL_UPFRONT_LINES` pasa a 11 (o 12) en `Invoice.java:63`; mensaje de la policy `:19` deja de decir "10"; tests unitarios de 10 y 11 renglones | <= 40k | 1 Maven | no |
| 2 | Policy de calendario | Policy nueva: inicio febrero/marzo, fin diciembre; default marzo en la creación; tests | <= 60k | 1 Maven (+ Vitest 2 workers si toca el dialog de cohorte) | no |
| 3 | Escenarios temporales | Corrida mensual de enero a diciembre con 11 cuotas (D-001 con febrero), anual de 11 renglones, fecha límite, matrícula | <= 80k | 1 Maven | no |
| 4 | Fecha límite (brecha D-522) | Comparar con el vencimiento de la primera cuota y no con `termStart` | <= 30k | 1 Maven | no |

Migración: **ninguna**. Última tomada en `origin/develop`: V191 (certificados). Próxima libre: V192; no hay PR abierto con migración (PR abiertos: #662, #661, #660, #625, #615, #117).

## Riesgos de tests temporales

- Los tests de D-001 (`ChargePlannerClosingTest#everyInstallmentIsDueTenDaysAfterItsEmission...`) y el golden de equivalencia del planificador asumen el default: no se tocan, pero hay que correr ambos para confirmar que el default sigue igual.
- Con inicio en febrero y matrícula en febrero (default de `V86`), la matrícula y la primera cuota caen el mismo mes; revisar `EnrollmentFeeSlotDueThisMonthSpecification` y el corte de `YearCycle.firstFeePeriod`.
- Un `Term` con inicio en febrero tiene `slotOf`/`covering` distintos; probar el cambio de ciclo en enero y la baja a mitad de año (D-141) con 11 renglones.

## Qué NO verifiqué

- No corrí Maven ni Vitest: nada confirma que los tests existentes pasen con 11 cuotas.
- No leí `ChargePlannerClosingTest` ni los tests de `annualupfront` renglón por renglón; los números de coincidencias salen de `git grep`, no de lectura.
- No revisé el frontend de configuración de plantillas (qué campos permite editar) ni la pantalla de Años lectivos.
- No verifiqué cómo reaccionan la matrícula, las becas por rango de meses (D-401) ni la mora ante un febrero con cuota.
- No auditué la copia del registro en el repo (`docs/billing/decision-registry.md`): D-524 se escribió solo en Obsidian y debe sincronizarse por el flujo normal del repo.
- No confirmé si algún dato de producción/demo ya tiene `Term` con inicio en febrero.

## Preguntas abiertas (con recomendación)

1. **¿Se puede cambiar el período de un año lectivo ya con cuotas emitidas?** Recomendación: **no**; solo antes de emitir la primera cuota (lo emitido no cambia, D-036).
2. **¿Cuál es el mes de la matrícula con inicio en febrero?** Recomendación: **enero**, un mes antes de la primera cuota; si no, coincide con la cuota de febrero.
3. **¿Tope del anual en 11 o en 12?** Recomendación: **12** (un año de calendario completo), así no hay que volver a tocarlo.
4. **¿La fecha límite se compara con el vencimiento de la primera cuota (D-522) o con el inicio del término?** Recomendación: con el **vencimiento**, como dice D-522 (hoy el código compara con el inicio del término).
