---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada
---

# Fase V2-00 — Registro de decisiones y validaciones de configuración

Parte de [[Plan de implementación - Base compartida]] (leer sus "Convenciones compartidas") y primera fase del plan de la [[Propuesta - Motor de facturación v2]] (§14). **Lectura obligatoria antes de implementar:** [[Arquitectura y patrones - Motor de facturación v2]] y [[Estrategia de pruebas - Motor de facturación v2]]. Esta fase construye la base que esos dos documentos exigen a todas las fases V2.

Fuentes: F8 y F9 de [[Fase 18.13 - Blindaje estructural del motor de facturación]] (18.13b quedó pausada sin código, P18; la propuesta §13 las pasa a V2-00), respuestas Q10–Q12 de esa fase y el [[Registro de decisiones de facturación]]. Código verificado contra `origin/develop` `b4fbe2d` (merge del PR #154, 18.13a). Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo que se indique otra cosa.

## Entregas

Tres PR, en este orden (mismo criterio que 18.13a/b). El corte responde a que el alcance pedido creció respecto de la estimación original de la propuesta (~200k): ahora incluye las puertas de calidad, la base de arquitectura y el pipeline de operación.

| Entrega | Qué es | Migración | Estimación (sin medir) |
|---|---|---|---|
| **V2-00a** Registro y puertas de calidad | Registro de decisiones en el repo, `BillingDecisionCoverageTest`, `@Tag("D-xxx")` en los tests existentes, tests faltantes de decisiones ya implementadas, jqwik y primeras propiedades de Value Objects, `NonNegativeMoney` + `CHECK` de montos no negativos, PIT (umbral 90 %), reglas ArchUnit de V2, catálogo vivo de validaciones, primer `BillingInvariantChecker`, `backend.md` con paquetes por subdominio | V88 | ~250k |
| **V2-00b** Validaciones de configuración | F8 (coherencia y congelamiento del año lectivo) y F9 (coherencia de la política de mora) como Policies por momento, contrato `violations[]`, eliminación de la baja directa por mora (D-147, aprobada para esta fase: D-175) | V89 | ~200k |
| **V2-00c** Pipeline de operación y registro de eventos | Esqueleto de 4 etapas (validación, pre, procesamiento, post); la etapa post usa el **registro persistente de eventos de Spring Modulith** (D-178, no un Outbox propio), lo que adelanta la infraestructura de la Fase M1 de la Fase 3; primer consumidor: las dos operaciones de configuración de V2-00b | V90 | ~300k (sube de ~230k por absorber M1; se puede partir en dos PR, ver [[Fase 3 en paralelo con Motor de facturación v2]]) |

## Depende de

- **18.13a** mergeada (#154, `b4fbe2d`): base de políticas en `shared/domain/policy/` (`Policy.java:3-7`, `PolicyVerdict.java:3-15`, `PolicyEvaluation.java:20-22` con `denials()`, `PolicySet.java:29-31` con `evaluateAll`) y `billing/issuing/BillingPolicyConfiguration.java:18-19` como primer conjunto de reglas por momento.
- 18.12a (`MutableClock` en `backend/src/test/java/com/red_escuela/backend/shared/time/MutableClock.java`) y `AbstractChargeSequenceTest` (`backend/src/test/java/com/red_escuela/backend/billing/service/AbstractChargeSequenceTest.java`).
- 18.9 (`ArchitectureRules` y `ArchitectureTest` en `backend/src/test/java/com/red_escuela/backend/architecture/`).
- 18.8 (ShedLock, `V78__shedlock_and_indexes.sql`, y `SchedulerLockCoverageTest`) para el job de reenvío de publicaciones incompletas del registro de eventos de V2-00c.
- V2-00c reemplaza a la [[Fase M1 - Infraestructura de eventos]] de la Fase 3 en lo que toca al registro de eventos (D-178): dependencia, tabla, executor, reintento, limpieza, métricas y conversión de los eventos que hoy tienen `@TransactionalEventListener`. Lo que queda de M1 está en [[Fase 3 en paralelo con Motor de facturación v2]].
- No depende de ninguna otra fase V2. Puede mergearse en paralelo con V2-01 si el orquestador serializa V88 a V90.

**Lo que esta fase completa de fases anteriores:** F8 y F9 de 18.13b (declaradas en 18.13, nunca implementadas) y la regla 2 del registro ("todo test de billing referencia el ID de la decisión"), que hoy no se cumple: `git grep -c '@Tag(' origin/develop -- backend/src/test` devuelve 0 archivos.

**Queda sin resolver al terminar V2-00** (y quién lo retoma):
- La configuración del año lectivo y la política de mora siguen editándose en el lugar, sin versión ni aprobación del director (D-095): **V2-06**. Las Policies de esta fase se reusan tal cual en V2-06 como el `PolicySet` del momento "configuración".
- Tope del recargo, recargo mensual sobre precio de lista, vencimiento de la nota de débito, congelamiento del recargo tras la baja (D-061, D-151, D-149, D-148): sus campos no existen en `CollectionsPolicy` (`billing/entity/CollectionsPolicy.java:25-45`). Sus reglas de coherencia (tope ≥ 1 mes o > 0 %, días de vencimiento de la nota ≥ 0) entran con los campos en **V2-06**; el cálculo en **V2-09**.
- La baja al cierre del cuatrimestre todavía condona la deuda (`billing/service/SuspendedEnrollmentClosureService.java:89`, D-142 violada): **V2-03**. Por eso D-147 queda `parcial (V2-03)`.
- Renombres del glosario (§3.3: `CollectionsPolicy` → `LatePaymentSettings`, etc.): **V2-02**. Excepción: las excepciones y códigos de error **nuevos** de esta fase nacen con el nombre final del glosario (`INVALID_LATE_PAYMENT_SETTINGS`), para no cambiar dos veces un contrato con el front.
- `AuthorizationRequest` (etapa de autorización del pipeline): V2-00c deja la etapa y su contrato; la entidad y su flujo llegan con su primer consumidor real, la nota de crédito aprobada por el director, en **V2-03** (ver "Riesgos"). Las propuestas de configuración del administrativo (D-095) también usan `AuthorizationRequest` (D-176), en **V2-06**.
- Máquinas de estado declarativas (`StateTransitionTable`) y su sección en el catálogo: **V2-01**, con la primera máquina (`Invoice`).

## Decisiones que implementa

| ID | Qué hace esta fase | Implementación al mergear |
|---|---|---|
| D-170 (nueva) | Registro en el repo como fuente de verdad + `BillingDecisionCoverageTest` | `implementada` (V2-00a) |
| D-171 | `NonNegativeMoney` para todo monto persistido de billing + `CHECK (amount >= 0)` | `implementada` (V2-00a); las entidades nuevas de V2-01 nacen con él |
| D-172 | PIT con umbral 90 % y exclusiones solo por lista versionada y justificada | `implementada` (V2-00a) |
| D-173 | Paquetes de billing con el subdominio primero; `backend.md` actualizado | `parcial (V2-02)`: lo nuevo nace así; lo existente se mueve en V2-02 |
| D-174 | jqwik en V2-00a | `implementada` (V2-00a) |
| D-175 | La baja directa por mora se elimina en V2-00b | `implementada` (V2-00b) |
| D-176, D-177 | Propuestas de configuración vía `AuthorizationRequest`; término del glosario | `pendiente (V2-06)` / `no aplica` |
| D-178 (nueva) | Etapa de post-procesamiento sobre el registro persistente de eventos de Spring Modulith (no Outbox propio) | `implementada` (V2-00c) |
| D-179 (nueva) | Evaluación de qué partes de la Fase 3 avanzan en paralelo con el v2 | `no aplica` (proceso; ver [[Fase 3 en paralelo con Motor de facturación v2]]) |
| D-164 | Precisada por D-170: el registro vive en el repo | `no aplica` (sin cambio) |
| D-051 | Reglas ArchUnit de V2 y catálogo vivo de validaciones | `parcial (V2-01)`: falta la máquina de estados |
| D-099 | Propiedades jqwik de `Money`/`NonNegativeMoney`/`Percentage`/`MonetaryAdjustment` (redondeo HALF_UP, rango de porcentaje) | `implementada` (ya lo estaba; suma cobertura) |
| D-005, D-028, D-029, D-086 | Implementadas sin test: V2-00a escribe el test (o, si el comportamiento no existe, la marca `violada` con archivo:línea, ver T-A08) | `implementada` |
| D-002 | Coherencia de la plantilla del año lectivo (F8) | `implementada` |
| D-009, D-036 | Congelamiento: lo emitido no cambia y la configuración no puede contradecirlo (F8) | `implementada` |
| D-034 | La cantidad de cuotas no supera el span del `Term`, también al cambiar las fechas del `Term` | `implementada` |
| D-057 | Regresión: cambiar `recurringFeeDueDays` solo afecta lo que se emita después | `implementada` |
| D-059 | Vigencia de la política de mora solo hoy o futura | `implementada` (hoy `violada`: `billing/usecase/collectionspolicy/CreateCollectionsPolicyService.java:36`) |
| D-096 | `violations: [{code, message}]` opcional en los 400/409 de configuración | `implementada` |
| D-147 | Coherencia de mora sin umbrales de baja; se elimina la baja directa por días o cantidad | `parcial (V2-03)` (hoy `violada`: `billing/service/EnrollmentBillingComplianceRowProcessor.java:93-98`) |
| D-058 | — | ya `reemplazada por D-147`: **no** se implementa "gracia ≤ suspensión < baja" de Q10 |

Nota sobre el pedido: D-059 **no** está reemplazada (sigue vigente y violada); la única reemplazada de ese par es D-058.

## Flujos (spec funcional)

### F1. El registro de decisiones vive en el repo (V2-00a, D-170)

Hoy el registro es una nota de Obsidian; la CI no puede leerlo. Decisión de Gabriel del 2026-10-06: "Copia en el repo como fuente".

**Ubicación y formato.** `docs/billing/decision-registry.md`, una **única tabla** (las secciones por área de Obsidian pasan a la columna Área para que el parser lea una sola tabla):

```markdown
# Registro de decisiones de facturación

(encabezado: fuente de verdad, reglas de uso, gramática de columnas, link a la Bitácora de Obsidian)

| ID | Área | Decisión | Estado | Configurable | Implementación | Caso de test |
|---|---|---|---|---|---|---|
| D-059 | Mora | La política de mora solo admite vigencia hoy o futura. | vigente | no | implementada | Dado una política con vigencia ayer, cuando se crea, entonces 400 `INVALID_LATE_PAYMENT_SETTINGS` con la violación `RETROACTIVE_EFFECTIVE_DATE`. |
```

Gramática (la valida el parser, T-A01):

| Columna | Valores |
|---|---|
| ID | `D-\d{3}`, único |
| Estado | `vigente` · `a confirmar` · `pendiente` · `reemplazada por D-xxx[, D-yyy]` · `resuelta por D-xxx[, D-yyy]`; los IDs citados existen |
| Configurable | `no` · `sí` · `sí (<detalle>)` |
| Implementación | `implementada` · `parcial (<fase>)` · `pendiente (<fase>)` · `violada (<fase>): <archivo:línea>` · `no aplica` |
| Caso de test | texto Dado/Cuando/Entonces; obligatorio si Estado es `vigente` o `a confirmar` e Implementación no es `no aplica` |

Un `|` dentro de una celda se escribe `\|`.

**Qué se migra desde Obsidian y qué queda allá.** Pasan al repo: ID, Área, Decisión, Estado, Configurable, Caso de test, y la columna Cobertura convertida a Implementación con esta tabla:

| Cobertura en Obsidian | Implementación en el repo |
|---|---|
| `cubierta: …`, `cumple: …` | `implementada` |
| `parcial: …` con test citado | `parcial (<fase que la completa según §14 de la propuesta>)` |
| `parcial: …` sin test, `sin test` | `implementada` (V2-00a escribe el test, T-A08) |
| `**VIOLADA**: archivo:línea` | `violada (<fase>): archivo:línea` |
| `no implementada (X)` | `pendiente (X)` |
| `no aplica`, `—` | `no aplica` |

Quedan en Obsidian: Pregunta, Fecha, Fuente, la **Bitácora de preguntas**, "Contradicciones y ambigüedades" y "Pendientes" (son conversación, no contrato). La "Tabla principal" de la nota de Obsidian se reemplaza, **en el mismo momento en que se mergea V2-00a**, por un link al archivo del repo en `develop` y una línea: "Desde el merge de V2-00a la tabla vive en el repo; esta nota conserva la bitácora". Hasta el merge, Obsidian sigue siendo la fuente.

**Regla de mantenimiento** (va en el encabezado del archivo y en el checklist de PR de [[Estrategia de pruebas - Motor de facturación v2]]):
1. Todo PR que agrega, reemplaza o implementa una decisión actualiza `docs/billing/decision-registry.md` en el mismo PR. Una respuesta nueva de Gabriel entra primero en la Bitácora de Obsidian y su fila en el repo, en el mismo día.
2. Una fase que implementa una decisión cambia su Implementación a `implementada` o `parcial (…)` en su PR; desde ese momento la CI exige el test.
3. Las decisiones no se borran (regla 4 del registro).

Criterios:
- Dado el registro migrado, cuando se cuentan las filas, entonces hay las mismas IDs que en Obsidian (D-001 a D-179 al 2026-10-07), con el mismo Estado.
- Dado un PR que agrega una fila con un Estado fuera de la gramática, cuando corre la CI, entonces `BillingDecisionRegistryTest` falla con el ID y la columna.

### F2. La CI verifica que cada decisión implementada tiene su test (V2-00a, D-170)

`BillingDecisionCoverageTest` lee `../docs/billing/decision-registry.md` (relativo a `backend/`, donde corre Maven; si no existe, falla con la ruta buscada) y escanea el texto de `backend/src/test/java/**/*.java` buscando `@Tag("D-\d{3}")` y `@Tag("contradicts-D-\d{3}")`, a nivel método o clase. Reglas:

| # | Regla | Falla con |
|---|---|---|
| R1 | Estado `vigente` y Implementación `implementada` o `parcial (…)` ⇒ al menos un `@Tag("D-xxx")` | lista de IDs sin test, con Área y Caso de test (es el input del test que falta) |
| R2 | Todo `@Tag("D-xxx")` cita un ID existente con Estado `vigente` o `a confirmar` | tag a una decisión reemplazada o inexistente (hay que moverlo al ID nuevo) |
| R3 | `@Tag("contradicts-D-xxx")` solo si la Implementación de D-xxx es `violada (…)` | test que afirma el comportamiento viejo de una decisión que ya se implementó: hay que reescribirlo |
| R4 | Un `@Tag("D-xxx")` de una decisión `a confirmar` solo en tests `@Disabled("D-xxx a confirmar")` (regla "Estado a confirmar" del registro) | test activo sobre una interpretación no validada |

**Cómo se distingue "vigente pero de una fase futura" — elección: la columna Implementación.** Se evaluaron tres opciones:
- (a) Columna "Fase que la implementa" + lista de fases mergeadas: necesita una segunda fuente (la lista de fases mergeadas) que se desincroniza, y no expresa una decisión implementada a medias.
- (b) Lista de excepciones versionada aparte: duplica información del registro y crece sin control (es lo contrario de una fuente única).
- (c) **Elegida**: el estado de implementación vive en la misma fila. La fase que implementa la decisión la pasa a `implementada`/`parcial` en su propio PR, y desde ese commit R1 exige el test. No hay lista paralela que mantener; el revisor ve en el diff del PR qué decisiones se declaran implementadas y la CI verifica que tengan test. Un `pendiente (V2-09)` dice además qué fase la debe.

**Tests existentes que se etiquetan.** Las 103 referencias `Clase#método` de la columna Cobertura de Obsidian existen todas en `origin/develop` (verificado con `git grep "void <método>("` método por método). Reglas de etiquetado:
- Si la fila es `cubierta`/`parcial`/`cumple`: `@Tag("D-xxx")` en ese método (un método puede llevar varios tags).
- Si la fila es `VIOLADA` y el test afirma el comportamiento contrario (D-142: `ChargePlannerClosingTest#aSuspendedStudentWhoDoesNotPayIsWithdrawnWhenTheTermOfTheSuspensionEndsWithTheDebtCancelled`, `ChargePlannerCorrectionsTest#suspendedEnrollmentsAreFrozenAndAreWithdrawnWithTheirDebtCancelledWhenTheYearEnds`, `EnrollmentWithdrawalCreditServiceTest#voluntaryWithdrawalCancelsPendingInstallments`; y los citados en D-136, D-127, D-098, D-157): `@Tag("contradicts-D-xxx")`. La fase que corrige la decisión los encuentra con `grep` y R3 la obliga a reescribirlos.
- Se usa `@Tag` y no `@DisplayName`: es lo único que JUnit filtra (`-Dgroups=D-147`) y lo que el test puede contar sin ambigüedad.

Criterios:
- Dado el registro con D-059 `implementada` y ningún test con `@Tag("D-059")`, cuando corre `./mvnw verify`, entonces falla y el mensaje dice "D-059 (Mora) sin test" y su Caso de test.
- Dado D-061 `pendiente (V2-09)` sin test, entonces no falla.
- Dado un test con `@Tag("D-058")` (reemplazada por D-147), entonces falla por R2.

### F3. Configuración del año lectivo coherente y congelada (V2-00b, F8, D-002, D-009, D-034, D-036, D-096)

Hoy la coherencia está repartida en tres lugares y uno saltea en silencio: `billing/service/YearBillingConfigurationApplier.java:54-56` sale sin validar si el `Term` no tiene fechas; `:60-62` y `:63-67` lanzan la primera violación; `billing/entity/ProgramYearBillingTemplate.java:114-118` valida el span en `@PrePersist/@PreUpdate`; y ningún lugar mira lo ya emitido. Además el `Term` puede cambiar de fechas sin que facturación se entere (`academicstructure/usecase/term/UpdateTermService.java:23-32`).

Desde esta fase hay **dos conjuntos de reglas** del momento "configuración del año lectivo", evaluados con `evaluateAll` (juntan todas las violaciones):

| Conjunto | Policy | Violación | Regla |
|---|---|---|---|
| Coherencia (400 `INVALID_YEAR_BILLING_CONFIGURATION`) | `TermHasDatesPolicy` | `TERM_WITHOUT_DATES` | el `Term` tiene inicio y fin |
| | `SecondEnrollmentFeeAfterFirstPolicy` | `SECOND_ENROLLMENT_FEE_NOT_AFTER_FIRST` | con 2 matrículas, mes de la segunda > mes de la primera (hoy `ProgramYearBillingTemplate.java:93-95`) |
| | `FirstEnrollmentFeeNotAfterTermStartPolicy` | `FIRST_ENROLLMENT_FEE_AFTER_TERM_START` | período de la matrícula 1 ≤ mes de inicio del `Term` (hoy `YearBillingConfigurationApplier.java:60-62`) |
| | `SecondEnrollmentFeeWithinTermPolicy` | `SECOND_ENROLLMENT_FEE_OUTSIDE_TERM` | período de la matrícula 2 en (inicio, fin] del `Term` (hoy `:63-67`) |
| | `InstallmentCountWithinTermSpanPolicy` | `INSTALLMENT_COUNT_EXCEEDS_TERM_SPAN` | `recurringFeeInvoicesCount ≤ span en meses del Term` (hoy `ProgramYearBillingTemplate.java:114-118`) |
| Congelamiento (409 `BILLING_CONFIGURATION_FROZEN`) | `EnrollmentFeeCountFrozenPolicy` | `ENROLLMENT_FEE_COUNT_FROZEN` | no cambia la cantidad de matrículas si hay alguna emitida de esta plantilla |
| | `EnrollmentFeeMonthFrozenPolicy` | `ENROLLMENT_FEE_MONTH_FROZEN` | no cambia el mes de un slot que ya tiene matrícula emitida |
| | `IssuedInstallmentsWithinTermRangePolicy` | `INSTALLMENTS_OUTSIDE_NEW_TERM_RANGE` | las nuevas fechas del `Term` contienen el período de toda cuota ya emitida a inscripciones de las carreras con plantilla en ese `Term` |

Orden de evaluación: primero coherencia; si hay violaciones, 400 con todas. Si no, congelamiento; si hay violaciones, 409 con todas. Nada se persiste en ningún rechazo.

Se evalúan en: `UpdateYearBillingConfigurationService` (los dos conjuntos), `CreateProgramYearBillingTemplateService` (solo coherencia: no hay nada emitido) y `UpdateTermService` (los dos, por cada plantilla del `Term`, a través del puerto `TermScheduleChangeValidator`: `academicstructure` declara la interfaz y `billing.configuration` la implementa, para que `academicstructure` no dependa de `billing`).

**Lo que se descarta de F8 de 18.13:** `InstallmentCountNotBelowIssuedPolicy`. Ningún endpoint cambia `recurringFeeInvoicesCount` después de crear la plantilla (`YearBillingConfigurationRequest` no tiene el campo y el único `setRecurringFeeInvoicesCount` es `CreateProgramYearBillingTemplateService.java:55`); el caso "el `Term` se acorta por debajo de lo emitido" ya lo cubren `InstallmentCountWithinTermSpanPolicy` e `IssuedInstallmentsWithinTermRangePolicy`.

Lo libre a mitad de año (anticipación, días de vencimiento, pausa, bloqueos, solo finales, descuento de ingreso) sigue libre y solo afecta lo que se emita después (D-036, D-057).

Criterios:
- Dado un año con la matrícula 1 emitida a un alumno, cuando el director pasa de 2 a 1 matrículas, entonces 409 `BILLING_CONFIGURATION_FROZEN` con `violations: [{code: ENROLLMENT_FEE_COUNT_FROZEN, …}]` y la plantilla no cambia.
- Dado el mismo año, cuando cambia el mes del slot 2 (no emitido), entonces 200.
- Dado un alumno con la cuota de noviembre emitida, cuando se acorta el `Term` a octubre con `PUT /terms/{id}`, entonces 409 con `INSTALLMENTS_OUTSIDE_NEW_TERM_RANGE` y el `Term` conserva sus fechas.
- Dado un `Term` sin fechas, cuando se crea su plantilla, entonces 400 con `TERM_WITHOUT_DATES`.
- Dado una configuración con la matrícula 1 después del inicio y la 2 fuera del `Term`, entonces 400 con **las dos** violaciones (D-096).
- Dado un cambio de `recurringFeeDueDays` de 10 a 15 el 10-abr (con `MutableClock`), entonces la cuota de abril conserva su vencimiento y la de mayo usa 15 (D-036, D-057).

### F4. Política de mora coherente, sin baja directa (V2-00b, F9, D-059, D-096, D-147)

Hoy `POST /collections-policy` (`billing/controller/CollectionsPolicyController.java:27-32`) guarda cualquier combinación y cualquier fecha (`CreateCollectionsPolicyService.java:29-37`), y la entidad tiene `@Setter` público (`CollectionsPolicy.java:15-16`). Además el proceso nocturno da de baja por días o cantidad de facturas (`EnrollmentBillingComplianceRowProcessor.java:93-98`), que D-147 eliminó.

Conjunto del momento "configuración de mora" (400 `INVALID_LATE_PAYMENT_SETTINGS`, `evaluateAll`):

| Policy | Violación | Regla | Decisión |
|---|---|---|---|
| `GracePeriodNotNegativePolicy` | `NEGATIVE_GRACE_PERIOD` | gracia ≥ 0 | D-147 |
| `GracePeriodWithinSuspensionDaysPolicy` | `GRACE_PERIOD_EXCEEDS_SUSPENSION_DAYS` | gracia ≤ días para suspender | D-147 |
| `SuspensionInvoiceCountAtLeastOnePolicy` | `SUSPENSION_INVOICE_COUNT_BELOW_ONE` | facturas para suspender ≥ 1 | D-147 |
| `EffectiveDateNotRetroactivePolicy` | `RETROACTIVE_EFFECTIVE_DATE` | vigencia ≥ hoy (`Clock`) | D-059 |

La tasa de recargo en 0..100 % no es una Policy: ya la garantiza el constructor de `Percentage` (`shared/domain/Percentage.java:15-16`) y la cubre `BillingMoneyContractTest#aSurchargePercentOfTenIsKeptAsTenAndOneHundredFiftyIsRejectedWith400` (D-099). Los códigos `SUSPENSION_DAYS_INCOHERENT` e `INVOICE_COUNT_INCOHERENT` de 18.13 no se usan: describían la regla de Q10 (con umbral de baja) que D-147 reemplazó.

**Eliminación de la baja directa (D-147):** se borran `withdrawalAfterDays` y `withdrawalAfterInvoiceCount` de la entidad (`CollectionsPolicy.java:38-42`), del request (`CreateCollectionsPolicyRequest.java:13-14`), de la respuesta (`CollectionsPolicyResponse.java:11,17`) y de la tabla (V88), y la rama de baja del proceso nocturno (`EnrollmentBillingComplianceRowProcessor.java:93-98`, con sus `Runnable withdraw` de `:66` y `:76`). La inscripción suspendida queda `SUSPENDED` hasta el cierre del cuatrimestre, donde `SuspendedEnrollmentClosureService` la da de baja (`:89`) como hoy. Se avisa en el PR: el comportamiento nocturno cambia (un alumno con 120 días de mora queda suspendido, no dado de baja).

`CollectionsPolicy` pierde `@Setter`; `CreateCollectionsPolicyService` la construye con el builder (convención del repo) **después** de que el conjunto aprobó los valores.

Criterios:
- Un caso por violación (inválido → 400 `INVALID_LATE_PAYMENT_SETTINGS` con esa violación, nada persistido).
- Gracia = días para suspender y vigencia = hoy → 201 (bordes).
- Caso combinado: gracia −1, facturas para suspender 0 y vigencia ayer → 400 con las tres violaciones (la de gracia > suspensión se prueba aparte, con gracia 40 y suspensión 30).
- Dado un alumno con 3 cuotas vencidas hace 120 días, cuando corre el proceso nocturno, entonces queda `SUSPENDED` y `ENROLLED` (no `WITHDRAWN`).
- `GET /collections-policy/current` no devuelve campos de baja.

### F5. Contrato de error con varias violaciones (V2-00b, D-096)

Los 400/409 siguen devolviendo `{ "code": "..." }` (`shared/exception/ErrorCodeResponse.java`, derivado del nombre de la excepción). Las excepciones que llevan violaciones agregan un campo opcional:

```json
{ "code": "BILLING_CONFIGURATION_FROZEN",
  "violations": [ { "code": "ENROLLMENT_FEE_COUNT_FROZEN", "message": "Ya se emitió la matrícula 1 de este año: no se puede cambiar la cantidad de matrículas." } ] }
```

`violations` se omite cuando está vacío: ningún 400/409 existente cambia de forma (T-B14). `message` viene del `reason` del `PolicyVerdict`, en castellano, apto para mostrar.

Front: la sección de años lectivos (`frontend/src/features/gestion-academica/`, que ya llama a `/year-billing-templates`) muestra la lista de `violations[].message` en el área de error del formulario. No es una pantalla nueva ni cambia la navegación, así que no pasa por mockup; si al implementarlo cambia algo más que el área de error, se consulta a `ux-advisor`. `POST /collections-policy` no tiene pantalla hoy.

### F6. Pipeline de operación de facturación (V2-00c)

Toda operación que cambia configuración o el estado económico corre por el mismo esqueleto de cuatro etapas (diseño completo en [[Arquitectura y patrones - Motor de facturación v2]] §4): **validación** (`PolicySet` del momento, rechazo con `violations[]` y nada persistido), **pre-procesamiento** (handlers ordenados en la misma transacción: autorización y enriquecimiento), **procesamiento** (cambio de estado y persistencia, atómico) y **post-procesamiento** (eventos de dominio publicados con `ApplicationEventPublisher` dentro de la transacción; el registro persistente de eventos de Spring Modulith guarda una publicación por listener en `event_publication` en esa misma transacción, y los listeners `@ApplicationModuleListener` corren después del commit, async, en su propia transacción; un fallo no revierte y se reintenta). Decidido por Gabriel el 2026-10-07 (D-178): el registro de Spring Modulith **es** un Outbox transaccional, así que cumple la decisión de infraestructura "sin broker, Outbox para notificaciones" sin programar uno propio.

En V2-00c los primeros consumidores son las operaciones de V2-00b:

| Operación | Validación | Pre | Procesamiento | Post (evento → listener del registro) |
|---|---|---|---|---|
| `UPDATE_YEAR_BILLING_CONFIGURATION` | coherencia + congelamiento del año lectivo | — (la aprobación del director llega en V2-06, D-095) | guardar la plantilla con lock | `YearBillingConfiguredEvent` → emisión de lo pendiente (D-026; hoy `billing/service/YearBillingConfiguredListener.java:34`, `AFTER_COMMIT` en memoria) |
| `CREATE_PROGRAM_YEAR_BILLING_TEMPLATE` | coherencia | — | guardar | `YearBillingConfiguredEvent` |
| `RESCHEDULE_TERM_BILLING_CHECK` (vía puerto) | coherencia + congelamiento por plantilla | — | (lo persiste `academicstructure`) | — |
| `CREATE_LATE_PAYMENT_SETTINGS` | coherencia de mora | — | guardar | `LatePaymentSettingsCreatedEvent` → notificación in-app a directores y administrativos |

Cambio de comportamiento observable: la emisión disparada por configurar el año pasa de un listener en memoria a un evento persistido. Si el proceso se cae entre el commit y la emisión, hoy se pierde; con el registro de eventos queda la publicación incompleta y se reintenta (al reiniciar y con el job de reenvío).

Criterios:
- Dado un rechazo en validación, entonces no hay fila nueva en la tabla de la plantilla ni en `event_publication`.
- Dado un listener de post que falla la primera vez, entonces la plantilla queda guardada, su publicación queda en `event_publication` con `completion_date` nulo, y el siguiente ciclo del job de reenvío la vuelve a entregar y la completa.
- Dado un pedido de recuperación de contraseña con el SMTP caído, entonces la publicación del email queda incompleta y se reenvía cuando el SMTP vuelve (criterio heredado de M1).
- Dado el mismo evento entregado dos veces, entonces la emisión no se duplica (los handlers son idempotentes; la emisión ya lo es por índice único, D-009/D-021).

## Patrón de diseño usado

- **Specification / Policy + Composite (`PolicySet`)**, reutilizado tal cual de 18.13a (`shared/domain/policy/`). Cada regla de F3/F4 es una clase pura que devuelve un `PolicyVerdict` con código y motivo; el conjunto por momento la compone y `evaluateAll` junta todas las causas (D-096). Se elige sobre `if` en el servicio porque cada regla queda nombrada, testeable aislada, con el mismo código en el log, la respuesta y el front, y porque agregar una regla es una clase nueva + una línea en el conjunto. Se agrega `@PolicyRule(violationCodes, decisions)` para que el catálogo vivo y ArchUnit sepan qué código produce y qué decisión implementa cada Policy.
- **Configuración por momento** (`ConfigurationPolicySetsConfiguration`): una sola clase `@Configuration` declara, en orden, los tres conjuntos de este momento (coherencia del año, congelamiento del año, coherencia de mora). Mismo criterio que `BillingPolicyConfiguration.java:18-19` de 18.13a: el orden vive en un solo lugar y aparece en el diff.
- **Puerto (inversión de dependencia)**: `TermScheduleChangeValidator` declarado en `academicstructure`, implementado por `billing.configuration`. Alternativa descartada: un evento "antes de cambiar fechas" que `billing` escuche, porque el rechazo tiene que volver como 409 síncrono en la misma transacción.
- **Template Method + Chain of Responsibility** para el pipeline de V2-00c: `BillingOperationPipeline` fija el orden de las cuatro etapas (no se puede saltear la validación ni publicar antes de procesar); los handlers de pre y post son una cadena ordenada y registrable por operación. Agregar un efecto o una autorización es registrar un handler, sin tocar el caso de uso.
- **Domain Events + Transactional Outbox con el Event Publication Registry de Spring Modulith** (D-178; decisión de infraestructura ya tomada: sin broker externo): la publicación se escribe en `event_publication` en la misma transacción que el cambio; el listener corre después del commit y, si falla, la publicación queda incompleta y la reentrega un job con ShedLock. Se elige sobre un Outbox propio porque es el mismo patrón ya probado, sin código propio de relay, estados ni locks, y porque es la pieza que la Fase 3 (M1) iba a introducir de todos modos: hacerlo propio ahora obligaba a migrarlo después.
- **Decorator** (GoF) para el `TaskDecorator` que copia el MDC (`requestId`, `userId`) y el `correlationId` del evento al hilo del listener async (tomado de M1).
- **Value Objects** reutilizados (`Percentage`, `Money`, 18.1): la forma del valor no se revalida en Policies.
- Detalle y justificación completa de cada patrón, y cómo escala: [[Arquitectura y patrones - Motor de facturación v2]].

## Diseño técnico

### Estructura de paquetes nueva

Sigue el mapa de [[Arquitectura y patrones - Motor de facturación v2]] §1 (subdominio primero, misma estructura interna en todos). Lo que crea esta fase:

```
shared/domain/policy/         + PolicyRule (anotación), PolicyViolation (record code+message),
                                PolicyEvaluation.throwIfDenied(Function<List<PolicyViolation>, RuntimeException>)
shared/exception/             + ReportsPolicyViolations (interfaz), ErrorCodeResponse con violations opcional
shared/event/                 (V2-00c) DomainEvent (correlationId, occurredAt), CorrelationIds,
                                EventPublicationResubmissionJob, EventPublicationMetrics
config/                       (V2-00c) AsyncEventListenerConfiguration (@EnableAsync, executor + MdcTaskDecorator)
billing/events/               (V2-00c) eventos de dominio que billing publica para otros módulos (API pública del
                                módulo; @NamedInterface("events") cuando M0 declare los módulos)
billing/operation/            (V2-00c) BillingOperationPipeline, BillingOperation<C, R>, BillingOperationType,
                                PreProcessingHandler<C>, OperationHandlerRegistry (solo pre; los post son listeners)
billing/configuration/
  policy/                     las 12 Policies de F3/F4, YearBillingConfigurationChange, LatePaymentSettingsValues,
                              ConfigurationPolicySetsConfiguration
  service/                    YearBillingConfigurationChangeLoader, BillingTermScheduleChangeValidator (implementa el puerto)
  exception/                  InvalidYearBillingConfigurationException, BillingConfigurationFrozenException,
                              InvalidLatePaymentSettingsException
academicstructure/service/    + TermScheduleChangeValidator (puerto)
docs/billing/                 decision-registry.md, policy-catalog.md (generado)
```

Los casos de uso existentes (`UpdateYearBillingConfigurationService`, `CreateProgramYearBillingTemplateService`, `CreateCollectionsPolicyService`) **no se mueven** en esta fase: el traslado de paquetes de lo existente va con los renombres de V2-02. Lo nuevo nace en `billing/configuration/`, con el subdominio primero (D-173).

**`docs/context/backend.md` (V2-00a, D-173).** La sección "Paquete por feature: `billing`" pasa a describir el mapa de subdominios y la estructura fija interna (`domain/`, `policy/`, `operation/`, `usecase/`, `service/`, `repository/`, `controller/`, `dto/`, `exception/`) de [[Arquitectura y patrones - Motor de facturación v2]] §1, los cuatro lugares de validación (§2) y el pipeline (§4), con link a esos documentos, y anota que lo existente en `billing/usecase/<subdominio>/` se mueve en V2-02.

### `NonNegativeMoney` (V2-00a, D-171)

```java
public record NonNegativeMoney(Money value) {
    public NonNegativeMoney { ... }
    public static NonNegativeMoney of(BigDecimal amount, Currency currency) { ... }
    public static NonNegativeMoney zero(Currency currency) { ... }
    public NonNegativeMoney plus(NonNegativeMoney other) { ... }
    public NonNegativeMoney minusNotBelowZero(NonNegativeMoney other) { ... }
    public Money minus(NonNegativeMoney other) { ... }
    public NonNegativeMoney times(Percentage rate) { ... }
}
```

Vive en `shared/domain/`, junto a `Money` (que sigue admitiendo negativos para cálculos intermedios: `isNegative`, `shared/domain/Money.java:51`). El constructor rechaza un `Money` negativo con `NegativeMoneyAmountException` (400, base `BadRequestException`). `minus` devuelve `Money` porque una resta puede dar negativa; para persistirla se convierte con `NonNegativeMoney.of`, que falla si es negativa. Persistencia: `@Embeddable` con las mismas columnas `amount`/`currency` que `Money`, compatible con los `@AttributeOverride` existentes. JSON igual que `Money`.

Alcance en V2-00a: el VO, su persistencia y serialización, sus propiedades jqwik (T-A07), la regla ArchUnit 9 y los `CHECK` de V88 sobre las columnas actuales. **No** cambia el tipo de los campos `Money` de las entidades existentes (`Invoice.baseAmount`, `Payment.amount`, `CreditNote.amount`, `PaymentAllocation.amountApplied`, `CreditApplication.amountApplied`, `PriceRevision.monthlyAmount`, `InvoiceAdjustment.resolvedBase`): V2-01 recrea esas tablas con entidades que nacen con `NonNegativeMoney`. Hasta entonces la barrera es el `CHECK`.

### Base de políticas (agregados a `shared.domain.policy`)

```java
@Retention(RUNTIME) @Target(TYPE)
public @interface PolicyRule {
    String[] violationCodes();
    String[] decisions();
}

public record PolicyViolation(String code, String message) {}

public record PolicyEvaluation(List<PolicyVerdict> verdicts) {
    public List<PolicyViolation> violations() { ... }
    public void throwIfDenied(Function<List<PolicyViolation>, ? extends RuntimeException> exceptionFactory) { ... }
}

public final class PolicySet<C> {
    public static <C> PolicySet<C> named(String moment, List<Policy<C>> ordered) { ... }
    public String moment() { ... }
    public List<Policy<C>> policies() { ... }
}
```

`PolicySet.of(...)` sigue existiendo (lo usa `BillingPolicyConfiguration`); ese conjunto pasa a `named("INVOICE_ISSUING", …)` en esta fase para que aparezca en el catálogo. `throwIfDenied` es el único lugar desde donde se lanzan las excepciones de reglas: el caso de uso no tiene `if` ni `throw` de negocio.

### Contextos y reglas de F3

```java
public record YearBillingConfigurationChange(
        ProgramYearBillingTemplateSnapshot current,
        ProgramYearBillingTemplateSnapshot proposed,
        Optional<YearMonth> termStart, Optional<YearMonth> termEnd,
        Set<Integer> issuedEnrollmentFeeSlots,
        Set<YearMonth> issuedInstallmentPeriods) {}
```

`ProgramYearBillingTemplateSnapshot` es un record con los valores de la plantilla (cantidad y meses de matrícula, cantidad de cuotas, etc.), sin JPA, para que las Policies sean puras (regla `policiesArePure`, `ArchitectureRules.java:105`). En la creación, `current` es igual a `proposed` y los conjuntos de emitidos están vacíos.

`YearBillingConfigurationChangeLoader` (colaborador en `service/`) arma el contexto: aplica el request sobre una copia del snapshot (no sobre la entidad), lee el `Term` y los emitidos con:
- `InvoiceRepository.findIssuedEnrollmentFeeSlotsByTemplateId(Long templateId)` (nuevo; usa `template_id` y `enrollment_fee_slot` que ya existen, ver `existsByProgramEnrollmentIdAndFeeTypeAndTemplateIdAndEnrollmentFeeSlot`, `InvoiceRepository.java:25`).
- `InvoiceRepository.findIssuedInstallmentPeriodsByProgramIdAndPeriodBetween(Long programId, YearMonth from, YearMonth to)` (nuevo; facturas `RECURRING_FEE` no `CANCELLED` de inscripciones de la carrera, dentro del rango viejo del `Term`).

Flujo de `UpdateYearBillingConfigurationService.update` (V2-00b, antes del pipeline):

```java
ProgramYearBillingTemplate template = templateRepository.findByIdForUpdate(templateId).orElseThrow(...);
YearBillingConfigurationChange change = changeLoader.loadChange(template, request);
yearCoherencePolicies.evaluateAll(change).throwIfDenied(InvalidYearBillingConfigurationException::new);
yearFreezePolicies.evaluateAll(change).throwIfDenied(BillingConfigurationFrozenException::new);
configurationApplier.applyYearBillingConfiguration(template, request);
templateRepository.save(template);
eventPublisher.publishEvent(new YearBillingConfiguredEvent(template.getProgram().getId()));
```

`YearBillingConfigurationApplier` queda solo como copia de valores (renombre del método `apply` → `applyYearBillingConfiguration`, regla de nombres D-163); se borran `validateAgainstTerm` (`:52-69`) y los `throw` de `ProgramYearBillingTemplate.configureEnrollmentFees` (`:80-99`) y de `validateRecurringFeeInvoicesCountAgainstTermSpan` (`:114-118`), que pasan a Policies. La última barrera son los `CHECK` de V86 (`V86__enrollment_fee_planner.sql:19-27`) y el nuevo de V88.

**Concurrencia.** Un cambio de 2 a 1 matrículas mientras el job emite la matrícula 2 puede dejar "1 matrícula configurada, slot 2 emitido". Mitigación: `ProgramYearBillingTemplateRepository.findByIdForUpdate` (`PESSIMISTIC_WRITE`) en el update, y la emisión de `ENROLLMENT_FEE` lee la plantilla con `findByIdForShare` (`PESSIMISTIC_READ`) dentro de su transacción en `IssuanceContextLoader`. Lo verifica T-B12.

### Contexto y reglas de F4

```java
public record LatePaymentSettingsValues(
        int gracePeriodDays, Percentage surchargeRate, int suspensionAfterDays,
        int suspensionAfterInvoiceCount, LocalDate effectiveFrom, LocalDate today) {}
```

`CreateCollectionsPolicyService.create`: arma `LatePaymentSettingsValues` (vigencia por defecto = hoy, como `:36`), `latePaymentPolicies.evaluateAll(values).throwIfDenied(InvalidLatePaymentSettingsException::new)`, construye con el builder y guarda.

### Excepciones

| Excepción | Base (18.2) | HTTP | `code` | Mensaje |
|---|---|---|---|---|
| `InvalidYearBillingConfigurationException` | `BadRequestException` + `ReportsPolicyViolations` | 400 | `INVALID_YEAR_BILLING_CONFIGURATION` | La configuración tiene errores. Revisá los campos marcados. |
| `BillingConfigurationFrozenException` | `ConflictException` + `ReportsPolicyViolations` | 409 | `BILLING_CONFIGURATION_FROZEN` | Este cambio afecta cargos ya emitidos y no se puede aplicar. |
| `InvalidLatePaymentSettingsException` | `BadRequestException` + `ReportsPolicyViolations` | 400 | `INVALID_LATE_PAYMENT_SETTINGS` | La configuración de mora tiene valores incoherentes. |

`ErrorCodeResponse` pasa a `record ErrorCodeResponse(String code, @JsonInclude(NON_EMPTY) List<PolicyViolation> violations)` con `of(Throwable)` que completa `violations` si la excepción implementa `ReportsPolicyViolations`. Los handlers de `GlobalExceptionHandler.java:55-62` (400) y `:76-82` (409) no cambian. `ProgramYearBillingTemplateExceedsTermSpanException` se borra (su único uso es `ProgramYearBillingTemplate.java:117` y `ProgramYearBillingTemplateServiceTest.java:93`; el front no usa ese código, verificado con `git grep` en `frontend/`). `InvalidEnrollmentFeeConfigurationException` **se conserva**: la usa `enrollment/usecase/enrollmentfee/GrantEnrollmentFeeExemptionService.java:62`.

### Pipeline y registro de eventos (V2-00c)

```java
public interface BillingOperation<C, R> {
    BillingOperationType type();
    PolicySet<C> validationPolicies();
    R processOperation(C context);
    List<Object> domainEventsOf(C context, R result);
}

@Component
public class BillingOperationPipeline {
    @Transactional
    public <C, R> BillingOperationOutcome<R> runOperation(BillingOperation<C, R> operation, C context) { ... }
}

public sealed interface BillingOperationOutcome<R> {
    record Processed<R>(R result) implements BillingOperationOutcome<R> {}
    record AwaitingAuthorization<R>(Long authorizationRequestId) implements BillingOperationOutcome<R> {}
}
```

Orden fijo dentro de `runOperation`: `validationPolicies().evaluateAll(context).throwIfDenied(...)` → handlers de pre de esa operación en orden (si uno devuelve "requiere autorización", se corta y se devuelve `AwaitingAuthorization`) → `processOperation` → `domainEventsOf(context, result).forEach(applicationEventPublisher::publishEvent)` en la misma transacción. `OperationHandlerRegistry` arma, por `BillingOperationType`, la lista ordenada de handlers de **pre** (beans declarados en una clase `@Configuration` por subdominio, como los `PolicySet`). Los efectos de **post** no se registran en el pipeline: son listeners `@ApplicationModuleListener` de cada evento, y cada uno tiene su propia publicación en el registro, así que uno que falla se reintenta solo, sin volver a correr los que ya terminaron. Si dos efectos necesitan orden, el primero publica un evento nuevo que escucha el segundo.

**Registro persistente de eventos de Spring Modulith (D-178).** Verificado contra fuentes oficiales el 2026-10-07:

- **Versión:** Spring Modulith **1.4.x** (última: **1.4.13**, Maven Central). Es la línea compilada contra Spring Boot 3.5 según la matriz de compatibilidad (https://docs.spring.io/spring-modulith/reference/appendix.html#compatibility-matrix). La 2.x requiere Spring Boot 4, así que no aplica hasta migrar Boot. Es la misma versión que usó la medición de la Fase 3 (1.4.13).
- **`backend/pom.xml`:** `org.springframework.modulith:spring-modulith-bom:1.4.13` (`type pom`, `scope import`) en `dependencyManagement`; `spring-modulith-starter-jdbc` en compile (trae `starter-core`, `events-api`, `events-core`, `events-jackson` y `events-jdbc`, verificado en su POM); `spring-modulith-starter-test` en test (trae `spring-modulith-test` y Awaitility).
- **Por qué `-jdbc` y no `-jpa`** (M1 decía `-jpa`): las dos son oficiales y las dos escriben en la misma transacción (el `JpaTransactionManager` expone la conexión JDBC). Con `-jdbc` la tabla es exactamente el `schema-postgresql.sql` del jar y no entra una entidad más al persistence unit que valida `spring.jpa.hibernate.ddl-auto=validate` (`application.properties`); con `-jpa` habría que garantizar que Hibernate acepte los tipos `TEXT`/`UUID`/`TIMESTAMPTZ` de esa entidad en cada actualización. Si el implementador encuentra un motivo para `-jpa`, lo justifica en el PR.
- **Tabla:** la crea Flyway (V90). `spring.modulith.events.jdbc.schema-initialization.enabled=false` explícito (es el default en 1.4, y así no depende del default).
- **`application.properties`:**
  - `spring.modulith.events.republish-outstanding-events-on-restart=true`: al arrancar reentrega las incompletas. Con una sola instancia es seguro; la doc de 2.x advierte que con varias instancias otra podría estar procesándolas, así que al escalar (Q10) se apaga y queda solo el job con ShedLock.
  - `spring.modulith.events.completion-mode=delete`: la publicación completada se borra. Motivos: no hace falta job de limpieza, y algunos eventos llevan datos sensibles mientras están pendientes (el código de recuperación de contraseña). La auditoría de negocio es un listener de post propio, no esta tabla. Alternativa descartada: `update` + borrar con `CompletedEventPublications.deletePublicationsOlderThan(Duration)`.
- **Listeners:** `@ApplicationModuleListener` = `@Async` + `@Transactional(propagation = REQUIRES_NEW)` + `@TransactionalEventListener` (AFTER_COMMIT) (https://docs.spring.io/spring-modulith/reference/1.4/events.html). Si el listener tira excepción, la publicación queda sin `completion_date` "para que se puedan desplegar mecanismos de reintento". La entrega es **al menos una vez**: todo listener es idempotente (por clave única de negocio, como la emisión por `charge_key`/índice único, D-009/D-021, o por una tabla de efectos procesados con el id del evento).
- **`@EnableAsync` y executor:** `AsyncEventListenerConfiguration` en `config/` con un `ThreadPoolTaskExecutor` acotado y un `MdcTaskDecorator` que copia `requestId` y `userId` y agrega el `correlationId` del evento. Sin `@EnableAsync`, `@Async` se ignora y el listener corre en el hilo del request después del commit.
- **Reintento programado:** `EventPublicationResubmissionJob` (`@Scheduled` cada 5 minutos + `@SchedulerLock`, lo exige `SchedulerLockCoverageTest`) llama a `IncompleteEventPublications.resubmitIncompletePublicationsOlderThan(Duration.ofMinutes(5))` (firma verificada en `spring-modulith-events-api-1.4.13.jar`). La 1.4 no guarda intentos ni estado `FAILED` (eso llega en 2.x con `completion_attempts`, `status` y `StalenessMonitor`): no hay backoff ni tope de intentos. Mitigación: la edad mínima de 5 minutos evita reentregar algo que todavía se está procesando (todo listener tiene que terminar en menos de eso; si no, se parte), y las alertas de abajo avisan si algo no se completa.
- **Eventos:** se serializan con Jackson a `serialized_event`. Por eso llevan **ids y valores planos, nunca entidades JPA** (regla del plan de la Fase 3) e implementan `shared.event.DomainEvent` (`correlationId()`, `occurredAt()`); `CorrelationIds.current()` toma el `requestId` del MDC o genera uno en los jobs.
- **Efecto sobre lo existente (obligatorio, no opcional):** en 1.4 el registro intercepta **todo** método con `@TransactionalEventListener` (no existe la propiedad `registry-trigger-annotation`, que es de 2.x; verificado en el `spring-configuration-metadata.json` del jar). En `origin/develop` hay cuatro, y tres publican entidades que no se pueden serializar de forma segura:
  - `identity/service/IdentityEmailDispatcher.java:16` y `:21`: `EmailVerificationIssuedEvent(Person person, String verificationLink)` y `PasswordResetCodeIssuedEvent(Person person, String code)` → pasan a `DomainEvent` con `personId`, email y nombre, y el listener a `@ApplicationModuleListener` (es el paso 7 de M1).
  - `billing/service/ChargesOnReactivationListener.java:26`: `notification/SuspensionLiftedEvent(BillableEnrollment billable, YearMonth, YearMonth)` → ids y valores; `NotificationDispatcher` (`@EventListener` síncrono, no lo toca el registro) recarga lo que necesita.
  - `billing/service/YearBillingConfiguredListener.java:34`: `YearBillingConfiguredEvent(Long programId)` ya es plano; pasa a `@ApplicationModuleListener` como listener de post de las operaciones de configuración.
  - Los `@EventListener` síncronos (`NotificationDispatcher`, `CourseworkConditionRecalculator`) no cambian: la notificación in-app sigue atómica con el cambio de negocio.
- **Regla de M1 sobre listeners async en billing:** M1 prohibía `@ApplicationModuleListener` en `billing..` y `enrollment..` ("plata e inscripción no se procesan async"). Con D-178 la regla queda: en `billing..` solo se permiten en los listeners de post (`..billing..operation..` o `billing.events` consumidos), idempotentes; registrar un pago, imputar y levantar la suspensión siguen síncronos. La emisión de lo pendiente al configurar el año ya era después del commit (`AFTER_COMMIT` en memoria) y pasa a ser reintentable. **A confirmar por Gabriel** (ver [[Fase 3 en paralelo con Motor de facturación v2]]).

### Reglas ArchUnit (V2-00a; en `ArchitectureRules`, ejecutadas en `ArchitectureTest`, **no congeladas**)

Aplican a los paquetes V2 (constante `V2_BILLING_PACKAGES`: `..billing.configuration..`, `..billing.operation..`, y los que cree cada fase siguiente) y a `shared.domain.policy`/`shared.event`. Lo existente de billing se incorpora a medida que V2-02 lo mueve.

1. `businessExceptionsAreThrownOnlyByPolicyEvaluation`: en paquetes V2, ninguna clase fuera de `..policy..`, `..domain..` y `shared.domain.policy` llama al constructor de una subclase de `BadRequestException` o `ConflictException`.
2. `useCasesDependOnlyOnPortsRepositoriesAndPolicies`: clases en `..usecase..` de paquetes V2 solo dependen de `..repository..`, `..policy..`, `..domain..`, `..service..` y `..dto..` de su subdominio, de `shared..`, `billing.operation..`, `java..` y anotaciones de Spring.
3. `subdomainsDoNotUseOtherSubdomainRepositories`: una clase en `billing.X` no depende de `billing.Y.repository..` (va por el servicio o puerto de Y).
4. `billingV2EntitiesHaveNoPublicSetters`: entidades `@Entity` de paquetes V2 sin métodos públicos `set*`.
5. `everyPolicyDeclaresItsRule`: toda implementación de `Policy` está anotada con `@PolicyRule` con al menos un código y una decisión.
6. `policiesArePure` (existe, `ArchitectureRules.java:105`): se extiende a `..billing.configuration.policy..`.
7. `academicStructureDoesNotDependOnBilling`: `..academicstructure..` no depende de `..billing..` (garantiza el puerto de F3).
9. `persistedBillingAmountsAreNonNegative`: en entidades `@Entity` de paquetes V2 ningún campo es de tipo `Money`, solo `NonNegativeMoney` (D-171).
8. `UseCaseBranchingTest` (escaneo del texto de las fuentes, no ArchUnit): los `*Service` anotados `@UseCase` de paquetes V2 no contienen `if (`, `switch` ni operador ternario. Es la verificación automática de "cero `if` de negocio en los casos de uso".

Cada regla lleva su test de fixture que demuestra que detecta la violación (patrón de `ArchitectureTest.java:22-31`).

### Catálogo vivo de validaciones (V2-00a)

`PolicyCatalogTest` (integración, contexto de Spring cacheado de `AbstractIntegrationTest`) recolecta todos los beans `PolicySet` y, desde V2-00c, los registros de `OperationHandlerRegistry`; arma `docs/billing/policy-catalog.md` con, por momento: orden, Policy, códigos de violación, decisiones (`@PolicyRule`); y por operación: validaciones, handlers de pre y de post en orden. Compara con el archivo versionado y falla si difiere, con el mensaje "correr `./mvnw test -Dtest=PolicyCatalogTest -Dpolicy-catalog.write=true` y commitear". La sección de máquinas de estado se agrega en V2-01.

### jqwik y PIT (V2-00a)

- `pom.xml` (hoy solo tiene ArchUnit como librería de test de arquitectura, `backend/pom.xml:156-157`, y ni jqwik ni PIT): agrega `net.jqwik:jqwik` (scope `test`, última estable al implementar). Corre en la plataforma JUnit 5 que ya usa surefire. Aprobado por Gabriel (D-174, resuelve D-121).
- Perfil Maven `mutation` con `pitest-maven` + `pitest-junit5-plugin`: `targetClasses` = `shared.domain..`, `shared.domain.policy..`, `billing.configuration.policy..`, `billing.operation..`; solo tests unitarios (se excluye el tag `integration`, que se agrega a `AbstractIntegrationTest` y lo heredan sus subclases); `mutationThreshold` **90** (D-172; los mutantes equivalentes se excluyen solo con una lista explícita en el perfil, cada uno con su motivo, revisada en el PR; umbral y razones en [[Estrategia de pruebas - Motor de facturación v2]] §3). Job nuevo `mutation` en `.github/workflows/ci.yml`, en paralelo al job `backend` (que corre `./mvnw clean verify`, `ci.yml:30-32`), solo si el PR toca `backend/`.

### Observabilidad

- Rechazo de configuración: `warn` con el `code` principal, todos los códigos de violación, el id de plantilla o de `Term` y el actor (lo hace el handler 400/409 ya existente con el `ErrorCodeResponse` completo).
- Contador `billing_configuration_rejected_total{moment, code}` (Micrometer).
- Registro de eventos (`EventPublicationMetrics`, de M1): gauges `modulith_events_incomplete` (publicaciones sin `completion_date`) y `modulith_events_oldest_incomplete_seconds`; `warn` por cada excepción de listener con `correlationId`, tipo de evento y `listener_id`; `error` cuando una publicación sigue incompleta después de 1 hora. La regla de alerta de Grafana se documenta en la spec de dashboards y alertas de la Épica 17.

## Migración

**V88** (V2-00a, D-171; siguiente libre al abrir el PR):

```sql
alter table invoice add constraint ck_invoice_base_amount_not_negative check (base_amount >= 0);
alter table payment add constraint ck_payment_amount_not_negative check (amount >= 0);
alter table credit_note add constraint ck_credit_note_amount_not_negative check (amount >= 0);
alter table payment_allocation add constraint ck_payment_allocation_amount_applied_not_negative check (amount_applied >= 0);
alter table credit_application add constraint ck_credit_application_amount_applied_not_negative check (amount_applied >= 0);
alter table price_revision add constraint ck_price_revision_monthly_amount_not_negative check (monthly_amount >= 0);
alter table invoice_adjustment add constraint ck_invoice_adjustment_resolved_base_not_negative check (resolved_base >= 0);
```

Tablas y columnas tomadas de los `@AttributeOverride` de `billing/entity/` y de los `CHECK` de moneda de `V81__money_currency_billing.sql:4-34`. Antes de aplicar en una base con datos, contar las filas `< 0` de cada columna y resolverlas.

**V89** (V2-00b; siguiente libre en `develop`, `master` y PRs abiertos al abrir el PR, revalidar antes de mergear):

```sql
alter table collections_policy drop column withdrawal_after_days;
alter table collections_policy drop column withdrawal_after_invoice_count;
alter table collections_policy add constraint ck_collections_policy_grace_not_negative check (grace_period_days >= 0);
alter table collections_policy add constraint ck_collections_policy_grace_within_suspension check (grace_period_days <= suspension_after_days);
alter table collections_policy add constraint ck_collections_policy_suspension_invoice_count check (suspension_after_invoice_count >= 1);
alter table program_year_billing_template add constraint ck_template_recurring_fee_invoices_count check (recurring_fee_invoices_count >= 1);
```

Antes de aplicar en una base con datos (demo en 5433, producción), correr y resolver las filas que devuelvan:

```sql
select * from collections_policy
where not (grace_period_days >= 0 and grace_period_days <= suspension_after_days and suspension_after_invoice_count >= 1);
select id from program_year_billing_template where recurring_fee_invoices_count < 1;
```

La vigencia ≥ hoy no va como `CHECK`: depende del reloj y una fila válida ayer seguiría siéndolo.

**V90** (V2-00c): copia literal de `schema-postgresql.sql` de `spring-modulith-events-jdbc-1.4.13.jar` (coincide con la doc de 1.4, https://docs.spring.io/spring-modulith/reference/1.4/appendix.html). No se inventa ni se cambian tipos: si se actualiza Spring Modulith dentro de 1.4.x, se compara con el jar nuevo; pasar a 2.x requiere una migración con las columnas `status`, `completion_attempts` y `last_resubmission_date`. Con `completion-mode=delete` no hace falta la tabla `event_publication_archive`. Si M1 o M0 de la Fase 3 llega antes, el número se asigna al mergear (convención 5 de ese plan).

```sql
create table if not exists event_publication
(
  id               uuid not null,
  listener_id      text not null,
  event_type       text not null,
  serialized_event text not null,
  publication_date timestamp with time zone not null,
  completion_date  timestamp with time zone,
  primary key (id)
);
create index if not exists event_publication_serialized_event_hash_idx on event_publication using hash(serialized_event);
create index if not exists event_publication_by_completion_date_idx on event_publication (completion_date);
```

## Tests

Todos llevan `@Tag` con las decisiones que verifican; los de infraestructura sin decisión de negocio llevan `@Tag("D-170")` (registro y cobertura), `@Tag("D-051")` (reglas sin `if` sueltos, ArchUnit, catálogo, pipeline) o `@Tag("D-099")` (Value Objects).

### V2-00a

| # | Clase#caso | Tipo | Esperado | Tags |
|---|---|---|---|---|
| T-A01 | `BillingDecisionRegistryTest#parsesEveryRowOfTheRepositoryRegistry` + casos por columna inválida, ID duplicado, reemplazo a ID inexistente, `\|` escapado | unitario | parsea todas las filas (179 al 2026-10-07); cada error con ID y columna | D-170 |
| T-A02 | `BillingDecisionCoverageTest#everyImplementedDecisionHasATaggedTest` | gate (unitario sobre archivos) | verde con el repo real | D-170 |
| T-A03 | `BillingDecisionCoverageRulesTest` con registro y carpeta de tests de fixture: R1 falla sin tag, R1 no falla con `pendiente (V2-09)`, R2 falla con tag a reemplazada, R3 falla con `contradicts-` sobre implementada, R4 falla con tag de `a confirmar` sin `@Disabled`, tag a nivel clase cuenta | unitario | cada regla detecta su caso | D-170 |
| T-A04 | `ArchitectureTest` + fixture por regla nueva (1 a 7 y 9) y `UseCaseBranchingTest` con fuente de fixture (regla 8) | unitario | cada regla detecta su violación | D-051 |
| T-A05 | `PolicyCatalogTest#committedCatalogMatchesTheDeclaredPolicySets` | integración | verde; con una Policy agregada sin regenerar, falla | D-051 |
| T-A06 | `MoneyProperties` (jqwik): suma conmutativa y asociativa en la misma moneda; `a.plus(b).minus(b) = a`; monedas distintas siempre `CurrencyMismatchException`; `times(p)` con escala 2 y HALF_UP igual al cálculo con `BigDecimal`; `times(0 %) = 0`, `times(100 %) = a` | propiedad | 1000 intentos por propiedad, semilla fija en CI | D-099 |
| T-A07 | `PercentageProperties` y `MonetaryAdjustmentProperties`: puntos en [0, 100] aceptados, fuera rechazados con `InvalidPercentageException`; `ofPoints(x).points() = x`; ajuste nunca negativo (`NegativeAdjustmentAmountException`); `NonNegativeMoneyProperties`: `of(x)` acepta todo x ≥ 0 y rechaza todo x < 0 con `NegativeMoneyAmountException`, `plus` y `times` nunca negativos, `minusNotBelowZero` = máx(a − b, 0) | propiedad | ídem | D-099, D-171 |
| T-A11 | `NonNegativeAmountConstraintTest`: insertar por SQL −0,01 en cada una de las 7 columnas de V88 | integración | `DataIntegrityViolationException` en las 7 | D-171 |
| T-A08 | Tests faltantes de decisiones implementadas sin test: `ChargeSequenceTest#firstAndThirdYearStudentsOfTheSameProgramPayTheSameInstallment` (D-005), `EnrollmentFeeExemptionNotificationTest#grantingAndRevokingAnExemptionNotifiesTheStudentTwice` (D-028), `SubjectSectionEnrollmentServiceTest#changingSectionWithinTheSameTermDoesNotEvaluateTheEnrollmentFee` (D-029), `UsdBillingTest#mercadoPagoIsNotOfferedForAnInstallmentInUsdAndStaffRegistersItManually` (D-086) | integración | el comportamiento del Caso de test del registro. Si no se cumple, **no** se cambia el código: la fila pasa a `violada (<fase>): archivo:línea` y el test queda `@Disabled("D-xxx violada")` + `@Tag("contradicts-…")` donde corresponda, y se avisa en el PR | D-005, D-028, D-029, D-086 |
| T-A09 | Etiquetado de los ~100 métodos citados en Cobertura (ver F2) | migración | `BillingDecisionCoverageTest` verde | los de cada fila |
| T-A10 | `BillingInvariantChecker` (soporte de test, `backend/src/test/java/.../billing/invariant/`) con los invariantes verificables sobre el modelo actual: I-05 (una matrícula por inscripción + plantilla + slot), I-06 (ajustes no negativos), I-13, I-14, I-15, I-16 de [[Estrategia de pruebas - Motor de facturación v2]] §2; se llama después de cada `runEveryMonth` de `AbstractChargeSequenceTest` | integración | toda la suite de `ChargeSequenceTest` sigue verde con el chequeo activo | D-009, D-097, D-057, D-034, D-001, D-066 |

### V2-00b

Unitarios puros (sin Spring), una clase por Policy con tabla de casos: permitido, rechazado con su código, y el borde exacto (gracia = suspensión, facturas = 1, vigencia = hoy, matrícula 1 en el mismo mes que el inicio, segunda matrícula en el mes de fin, cantidad de cuotas = span). Cada clase verifica además que todo código devuelto está en su `@PolicyRule`.

| Clase de test | Tags |
|---|---|
| `TermHasDatesPolicyTest`, `SecondEnrollmentFeeAfterFirstPolicyTest`, `FirstEnrollmentFeeNotAfterTermStartPolicyTest`, `SecondEnrollmentFeeWithinTermPolicyTest` | D-002 |
| `InstallmentCountWithinTermSpanPolicyTest` | D-034 |
| `EnrollmentFeeCountFrozenPolicyTest`, `EnrollmentFeeMonthFrozenPolicyTest` | D-009, D-036 |
| `IssuedInstallmentsWithinTermRangePolicyTest` | D-036 |
| `GracePeriodNotNegativePolicyTest`, `GracePeriodWithinSuspensionDaysPolicyTest`, `SuspensionInvoiceCountAtLeastOnePolicyTest` | D-147 |
| `EffectiveDateNotRetroactivePolicyTest` | D-059 |
| `PolicyEvaluationTest#throwIfDeniedCarriesEveryViolationInOrder` | D-096 |

Integración (Testcontainers, `MutableClock` vía `AbstractChargeSequenceTest`; fixture: carrera ARS, cuota 48.000,00, plantilla 2027 de 10 cuotas marzo-diciembre con 2 matrículas en febrero y julio; política de mora gracia 5 / suspensión 30 / 2 facturas):

| # | Caso | Esperado | Tags |
|---|---|---|---|
| T-B01 | 2 → 1 matrículas con la 1 emitida | 409 `BILLING_CONFIGURATION_FROZEN`, `violations` = [`ENROLLMENT_FEE_COUNT_FROZEN`], plantilla igual | D-009, D-036, D-096 |
| T-B02 | cambiar el mes del slot 2 no emitido (julio → agosto) | 200 y el job de agosto emite la matrícula 2 una sola vez | D-009 |
| T-B03 | cambiar el mes del slot 1 ya emitido | 409 `ENROLLMENT_FEE_MONTH_FROZEN` | D-036 |
| T-B04 | `PUT /terms/{id}` que acorta a octubre con la cuota de noviembre emitida | 409 `INSTALLMENTS_OUTSIDE_NEW_TERM_RANGE`; el `Term` conserva sus fechas | D-036 |
| T-B05 | `PUT /terms/{id}` que acorta a 8 meses una plantilla de 10 cuotas sin nada emitido | 400 `INVALID_YEAR_BILLING_CONFIGURATION` con `INSTALLMENT_COUNT_EXCEEDS_TERM_SPAN` | D-034 |
| T-B06 | crear plantilla para un `Term` sin fechas | 400 con `TERM_WITHOUT_DATES` | D-002 |
| T-B07 | matrícula 1 después del inicio y matrícula 2 fuera del `Term` | 400 con las dos violaciones, en el orden del conjunto | D-002, D-096 |
| T-B08 | `recurringFeeDueDays` 10 → 15 el 10-abr-2027 | cuota de abril conserva su vencimiento; la de mayo (emitida el 1-may) vence el 16-may | D-036, D-057 |
| T-B09 | política de mora: un caso por violación + bordes válidos (gracia = suspensión; vigencia hoy) | 400 con la violación / 201 | D-147, D-059 |
| T-B10 | política con gracia −1, facturas 0 y vigencia ayer | 400 `INVALID_LATE_PAYMENT_SETTINGS` con 3 violaciones; ninguna fila nueva | D-147, D-059, D-096 |
| T-B11 | 3 cuotas vencidas hace 120 días; corre el proceso nocturno | `SUSPENDED` y `ENROLLED`, no `WITHDRAWN`; `GET /collections-policy/current` sin campos de baja | D-147 |
| T-B12 | concurrencia: cambio 2 → 1 matrículas y emisión de la matrícula 2 en dos hilos (`CountDownLatch`) | o se emite la 2 y el cambio da 409, o el cambio pasa y no se emite la 2; nunca los dos; ninguna respuesta 500 | D-009, D-036 |
| T-B13 | todo rechazo de T-B01 a T-B10 | cantidad de filas de `program_year_billing_template`, `term` y `collections_policy` igual antes y después | D-096 |
| T-B14 | `ErrorCodeResponseTest`: una `BadRequestException` sin violaciones serializa solo `{code}` | sin campo `violations` | D-096 |
| T-B15 | regresión: `EnrollmentBillingComplianceSweepServiceTest#suspendedStudentWhoPaysBeforeTwoMonthsReturnsToGoodStandingWithoutBeingWithdrawn` y toda la suite de `ChargeSequenceTest`, `ChargePlannerClosingTest`, `ChargePlannerCorrectionsTest` | sin cambio de resultado | los que ya tengan |

Tests existentes que cambian:
- `EnrollmentBillingComplianceSweepServiceTest#suspendedStudentUnpaidForTwoMonthsIsAutomaticallyWithdrawn` (`:153`) y `#theNightlyWithdrawalForNonPaymentWorksWithoutALoggedUserWhenFutureInstallmentsArePending` (`:167`) afirman la baja directa que D-147 eliminó: se reescriben como "sigue `SUSPENDED`" con `@Tag("D-147")`. El helper `persistPolicy` (`:123-130`) pierde los parámetros de baja.
- Pierden los setters de baja: `InvoiceOverdueSweepServiceTest.java:152-153`, `ScholarshipServiceTest.java:289-290`, `BillingMoneyContractTest.java:90` (JSON del request) y `karate/procesos-administrativos/cobranza.feature:11`.
- `MoneyCurrencyMigrationTest.java:45` inserta con las columnas de baja: revisar a qué versión de Flyway corre; si es la última, sacar las columnas del insert.
- `ProgramYearBillingTemplateServiceTest.java:93` espera `ProgramYearBillingTemplateExceedsTermSpanException`: pasa a `InvalidYearBillingConfigurationException` con `INSTALLMENT_COUNT_EXCEEDS_TERM_SPAN`.
- `CollectionsPolicy` sin `@Setter`: los helpers de test usan el builder.

### V2-00c

| # | Clase#caso | Tipo | Esperado | Tags |
|---|---|---|---|---|
| T-C01 | `BillingOperationPipelineTest#stagesRunInFixedOrder` (dobles de handlers que registran su llamada) | unitario | validación → pre en orden → procesamiento → publicación de los eventos de `domainEventsOf` | D-051 |
| T-C02 | `#validationDenialStopsBeforePreProcessing` | unitario | ningún handler ni procesamiento llamado; excepción con todas las violaciones | D-051, D-096 |
| T-C03 | `#authorizationRequiredStopsBeforeProcessing` (handler de pre de prueba que pide autorización) | unitario | `AwaitingAuthorization`; procesamiento no llamado; ningún evento | D-051 |
| T-C04 | `BillingOperationEventPublicationIntegrationTest#rolledBackOperationLeavesNoEventPublication` | integración | rechazo o excepción en procesamiento → 0 filas en `event_publication` (contadas con `JdbcTemplate`) | D-051 |
| T-C05 | `BillingOperationEventPublicationIntegrationTest#failingPostListenerDoesNotRevertAndIsRetried` (listener de prueba que falla la primera vez) | integración | plantilla guardada; esperar con Awaitility a que la publicación quede incompleta en `IncompleteEventPublications`; correr `EventPublicationResubmissionJob` con la edad mínima en 0 (propiedad de test) → la publicación se completa (fila borrada) y el efecto ocurrió una vez | D-051, D-178 |
| T-C06 | `#incompletePublicationIsRepublishedOnRestart` | integración | con una publicación incompleta en la tabla, `resubmitIncompletePublications(p -> true)` (lo que hace el arranque con `republish-outstanding-events-on-restart`) la completa | D-178 |
| T-C07 | `EventPublicationResubmissionJobTest#twoConcurrentRunsResubmitOnce` (dos hilos) | concurrencia | ShedLock deja correr uno; el listener recibe el evento una vez | D-051, D-178 |
| T-C08 | regresión: `ChargeSequenceTest#settingUpTheYearEmitsImmediatelyToWhoeverHasAnOpenWindowWithoutEnrollmentFee` y `ChargeSequenceTest#withoutAConfiguredLectiveYearNothingIsEmittedAnAlertIsRaisedAndConfiguringItCompletesThePending` con el evento ahora por el registro (esperar con Awaitility a que el listener async termine) | integración | mismo resultado | D-026, D-006 |
| T-C09 | `YearBillingConfiguredEventHandlerTest#sameEventDeliveredTwiceIssuesOnce` | integración | una sola matrícula | D-009, D-021 |
| T-C10 | `PolicyCatalogTest` lista por operación las validaciones, los handlers de pre en orden, los eventos que publica y los `@ApplicationModuleListener` de cada evento | integración | catálogo regenerado y verde | D-051 |
| T-C11 | `YearBillingConfiguredScenarioTest` con `Scenario` (`@ApplicationModuleTest(mode = ALL_DEPENDENCIES, verifyAutomatically = false)`, porque `Scenario` solo se inyecta en esos tests, https://docs.spring.io/spring-modulith/reference/1.4/testing.html): `scenario.stimulate(() -> configurar el año).andWaitForStateChange(() -> matrículas emitidas)` | integración | la emisión ocurre después del commit; `verifyAutomatically = false` hasta que M0/M5 dejen billing sin violaciones. Si el arranque por módulo no convive con el Testcontainers de `AbstractIntegrationTest`, se documenta en el PR y el caso queda con Awaitility | D-026, D-178 |
| T-C12 | `PasswordRecoveryEventPublicationIntegrationTest#emailIsResentWhenSmtpRecovers` (`EmailService` mockeado que falla y después anda) | integración | publicación incompleta; tras el reenvío, email enviado y publicación completada (criterio de M1) | D-178 |
| T-C13 | `MdcTaskDecoratorTest#asyncListenerKeepsRequestIdUserIdAndCorrelationId` | unitario | el listener ve los mismos `requestId`/`userId` y el `correlationId` del evento | D-178 |
| T-C14 | ArchUnit `domainEventsCarryNoEntities` (ningún `DomainEvent` ni evento con `@TransactionalEventListener` tiene campos de tipo `@Entity`) y `asyncListenersInBillingOnlyForPostProcessing`, con fixtures que fallan | unitario | detectan la violación | D-051, D-178 |

## Verificación

- `./mvnw clean verify` en verde en cada entrega (incluye ArchUnit, `SchedulerLockCoverageTest`, `BillingDecisionCoverageTest`, `PolicyCatalogTest`, Karate). Con `TZ=UTC` además, según `docs/context/testing.md`.
- `./mvnw -P mutation verify` con umbral 90 sobre los paquetes objetivo; adjuntar el reporte y la lista de exclusiones con su motivo.
- `docs/billing/decision-registry.md` con todas las decisiones de Obsidian; `grep -c "^| D-" docs/billing/decision-registry.md` = cantidad de IDs de la nota (179 al 2026-10-07). La nota de Obsidian del registro apunta al repo (al mergear V2-00a).
- `git grep -n "withdrawalAfter\|withdrawal_after" -- backend/src/main frontend` → 0 (V2-00b).
- `git grep -n "throw new" -- backend/src/main/java/com/red_escuela/backend/billing/usecase/cohort/UpdateYearBillingConfigurationService.java backend/src/main/java/com/red_escuela/backend/billing/usecase/collectionspolicy/CreateCollectionsPolicyService.java` → 0.
- Reporte de QA endpoint por endpoint antes de mergear V2-00b: `POST /programs/{id}/year-billing-templates`, `PATCH /year-billing-templates/{id}/configuration`, `PUT /terms/{id}`, `POST /collections-policy`, `GET /collections-policy/current`, cada uno con un caso válido, uno de cada violación y uno combinado.
- En la base demo: configurar un año con matrícula emitida y comprobar 409 con `violations` en la pantalla de años lectivos.
- Checklist de "hecho" de [[Estrategia de pruebas - Motor de facturación v2]] §4 adjunto al PR, con la matriz D-xxx → test.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Eliminar la baja directa cambia el resultado del proceso nocturno en producción | Avisar en el PR; T-B11; la baja al cierre del cuatrimestre sigue existiendo (`SuspendedEnrollmentClosureService.java:89`) |
| Etiquetar ~100 tests a mano introduce errores | `BillingDecisionCoverageTest` (R1, R2) lo verifica; la lista sale de la columna Cobertura ya verificada |
| PIT lento, o 90 % difícil por mutantes equivalentes | exclusiones solo por lista versionada y justificada; solo tests unitarios y paquetes puros; job aparte en paralelo; `withHistory` para análisis incremental |
| La etapa de autorización del pipeline sin consumidor real en V2-00 (patrón a medias) | V2-00c entrega el contrato y lo prueba con un handler de test (T-C03); la entidad `AuthorizationRequest` y su reanudación llegan completas con la nota de crédito del director en V2-03, con su propio diseño en esa spec |
| El registro cambia el momento en que se emite lo pendiente al configurar el año (async, después del commit) | T-C08, T-C09 y T-C11; el listener es idempotente |
| Al agregar el starter, el registro intercepta los cuatro `@TransactionalEventListener` existentes y tres publican entidades (falla de serialización al publicar → se revierte la transacción del request) | conversión obligatoria a ids/valores en esta fase (sección "Efecto sobre lo existente"); T-C12 y los tests existentes de auth, verificación de email y reactivación en verde; regla T-C14 |
| La 1.4 no cuenta intentos ni tiene estado `FAILED`: un listener roto se reintenta cada 5 minutos sin tope | idempotencia obligatoria; gauge y `error` a la hora; al migrar a Boot 4 / Modulith 2.x se pasa a `FailedEventPublications` y `StalenessMonitor` |
| Reentregar algo que todavía se está procesando (la 1.4 no marca "en proceso") | edad mínima de 5 minutos en el job; listeners que terminan en menos; idempotencia |
| Código de recuperación de contraseña guardado en `event_publication` mientras está pendiente | `completion-mode=delete`; el código vence en minutos; ninguna consulta ni log imprime `serialized_event` |
| Choque con la Fase 3 (M0/M1 tocan `pom.xml`, `application*.properties`, `shared/`) | V2-00c es dueño de esos archivos mientras corre; M1 queda reducida (ver [[Fase 3 en paralelo con Motor de facturación v2]]) |
| V88 a V90 chocan con V2-01 en paralelo | el orquestador serializa los números al abrir cada PR |

## Respuestas de Gabriel (2026-10-07)

- **Registro persistente de eventos de Spring Modulith en V2-00c en lugar de un Outbox propio → aprobado** ("dale me parece bien tu propuesta", B-177, D-178). Esta spec se actualizó el 2026-10-07: sale `shared/outbox` y la tabla `outbox_event`; entran el registro, V90 con `event_publication` y los tests T-C04 a T-C14.
- **Evaluar qué partes de la Fase 3 avanzan en paralelo con el v2 → aprobado** (B-178, D-179). Recomendación en [[Fase 3 en paralelo con Motor de facturación v2]].

## Respuestas de Gabriel (2026-10-06)

Registradas en el [[Registro de decisiones de facturación]] (B-170 a B-176):
- **jqwik en V2-00a → aprobado** (D-174, resuelve D-121).
- **Baja directa por mora eliminada en V2-00b → aprobado** (D-175).
- **Paquetes con el subdominio primero**, `backend.md` actualizado en V2-00a (D-173).
- **Montos negativos**: VO que no los admite (`NonNegativeMoney`) + `CHECK` en la base, en V2-00a (D-171).
- **PIT 90 %** en paquetes de dominio puro; mutantes equivalentes solo por lista explícita versionada y justificada (D-172).
- Decisiones técnicas del orquestador, no preguntadas: propuestas de configuración (D-095) vía `AuthorizationRequest` (D-176); glosario "pedido de autorización → `AuthorizationRequest`" (D-177).

No quedan preguntas abiertas en esta fase.
