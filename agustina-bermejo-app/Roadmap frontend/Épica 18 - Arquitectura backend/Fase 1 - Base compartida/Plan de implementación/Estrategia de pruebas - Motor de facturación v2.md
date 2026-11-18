---
proyecto: agustina-bermejo-app
tipo: convención transversal
estado: diseñada
---

# Estrategia de pruebas — Motor de facturación v2

**Toda fase V2 la cumple** (V2-00 a V2-17 de la [[Propuesta - Motor de facturación v2]]); cada documento de fase la cita y lista qué categorías toca. [[Fase V2-00 - Registro de decisiones y validaciones de configuración]] construye la infraestructura (registro y `BillingDecisionCoverageTest`, jqwik, PIT, catálogo vivo). Complementa [[Arquitectura y patrones - Motor de facturación v2]] (dónde vive cada regla) y `docs/context/testing.md` del repo (Testcontainers, Karate, `TZ=UTC`).

Pedido de Gabriel (6 de octubre de 2026): "value objects, transiciones de estados, casos borde, casos con avance de tiempo probados, facturas, duplicados, saldo a favor, saldo en contra, vencidas, atraso, mora: todo tiene que estar probado estrictamente". Y la regla 2 del [[Registro de decisiones de facturación]]: todo test de billing referencia la decisión que verifica.

## 0. Reglas generales

- Todo test de billing lleva `@Tag("D-xxx")` con cada decisión que verifica (lo exige `BillingDecisionCoverageTest`). Un test que afirma un comportamiento contrario a una decisión todavía no corregida lleva `@Tag("contradicts-D-xxx")`.
- La columna **Caso de test** del registro es el input **mínimo** del test: los datos y el resultado de ese Dado/Cuando/Entonces tienen que aparecer literalmente.
- Montos de prueba con 2 decimales y en `Money` (`Money.of(new BigDecimal("48000.00"), ARS)`), nunca `double`.
- El reloj es siempre `MutableClock` (`backend/src/test/java/com/red_escuela/backend/shared/time/MutableClock.java`); ningún test usa `LocalDate.now()` sin reloj.
- Integración contra Postgres real (Testcontainers, `AbstractIntegrationTest`), sin `@Transactional` en los tests donde el código usa `REQUIRES_NEW` o locks.
- Concurrencia con **hilos reales** (`ExecutorService` + `CountDownLatch`), nunca simulada con mocks; se verifica el resultado en base y que ninguna respuesta sea 500.

## 1. Matriz obligatoria por categoría

| Categoría | Tipo de test exigido | Ejemplo concreto (con decisión) | Fases | Criterio de "hecho" |
|---|---|---|---|---|
| **Value Objects** (`Money`, `NonNegativeMoney`, `Percentage`, `MonetaryAdjustment`, y todo VO nuevo) | unitario puro + **propiedades jqwik** | `Money` 48.000,00 × 10 % = 4.800,00 (D-099); suma conmutativa y asociativa en la misma moneda; monedas distintas siempre `CurrencyMismatchException`; `Percentage` fuera de 0..100 rechazado; HALF_UP por línea (0,005 → 0,01); cero como neutro; ajuste negativo rechazado; `NonNegativeMoney` rechaza todo monto < 0 y sus operaciones nunca dan negativo (D-171) | V2-00a (existentes), cada fase que cree un VO | una propiedad por invariante del VO, ≥ 1000 intentos, semilla fija en CI; PIT ≥ 90 % en el paquete |
| **Máquinas de estado** (documento y cobro de la factura, pago, `EnrollmentPaymentStatus`, `AuthorizationRequest`, corridas) | unitario **parametrizado exhaustivo estado × evento** (válidas e inválidas) + integración de historial | cobro: 5 estados × N eventos; `PAYMENT_UNDER_REVIEW` + "vencimiento detectado" → rechazado (D-153); NC que deja 0 → `PAID` (D-167); no existe `PARTIALLY_PAID` ni `WAIVED` (D-136, D-165) | V2-01, V2-03, V2-04, V2-09, V2-11 | el test tiene su **propia tabla esperada literal** de todos los pares; cada par válido escribe una fila de historial con actor y motivo; cada inválido lanza la excepción 409 y no cambia nada; `StateTransitionCoverageTest` verde (§3) |
| **Emisión de facturas** | unitario (Factory y Policies de `INVOICE_ISSUING`) + integración por tipo | un test por `InvoiceType` con sus renglones; descuento "solo el mayor" por tipo (D-129); total ≥ 0; beca 100 % → factura $0 `PAID` automática (D-150); vencimiento ≥ emisión (D-057); matrícula y cuota en el mismo mes (D-033) | V2-01, V2-02, V2-07, V2-08 | cada tipo con caso feliz, rechazo por cada Policy del momento y borde; renglones y total verificados al centavo |
| **Duplicados** | **concurrencia real** (2+ hilos) + índice único | mismo cargo por dos disparadores (selección de plan y job, D-021); reintento contra corrida principal; emisión a demanda contra job; webhook de Mercado Pago repetido; misma `Idempotency-Key` dos veces; el mismo evento entregado dos veces por el registro de eventos de Spring Modulith (al menos una vez, D-178) | V2-01 (`charge_key`), V2-04, V2-05, V2-11b, V2-00c | una sola fila resultante; el perdedor recibe `ALREADY_ISSUED` o 409, nunca 500; se prueba también con la Policy desactivada para demostrar que el índice único es la última barrera |
| **Cuenta corriente: saldo a favor y en contra** | integración + propiedades jqwik sobre secuencias de operaciones | saldo = Σ créditos − Σ débitos siempre (D-144); saldo corrido por movimiento; sobrepago → saldo a favor imputado a la más vencida (D-134); dinero insuficiente queda como crédito sin imputar y la factura sigue impaga (D-139); reversión por contracargo; NC de baja a favor (D-159) | V2-01, V2-03, V2-04 | invariantes I-01 a I-04 (§2) después de cada operación; lock por cuenta probado con dos pagos simultáneos |
| **Vencidas, atraso y mora** | integración con `MutableClock` + escenarios temporales | vence el día siguiente a `dueDate` + gracia; comprobante subido hasta el vencimiento → `PAYMENT_UNDER_REVIEW`, no vence (D-153, D-154); recargo mensual sobre el precio final (D-297) sin tope (D-239); congelado tras la baja (D-148); nota de débito vence a 10 días (D-149); recargo impago no suspende (D-061); suspensión por facturas vencidas (D-146, D-147); baja al cierre del cuatrimestre con deuda viva (D-142); reinscripción bloqueada (D-142) | V2-00b (configuración), V2-09, V2-03 | cada decisión del área con su borde exacto (día del vencimiento, día siguiente, mes del tope, mes siguiente al tope) |
| **Tiempo** | **escenarios de integración que avanzan día a día** por meses y años, ejecutando los jobs reales por su cron, con **chequeo de invariantes después de cada paso** | un año lectivo completo marzo–diciembre de un alumno que paga tarde, se suspende, paga y sigue; dos años con cambio de configuración y de precio; alumno que se da de baja en mayo con pago anual | toda fase que toque emisión, cobro o mora; harness completo en V2-12 | cada PR adjunta su matriz de escenarios temporales (§4); ningún invariante falla en ningún día |
| **Casos borde** | integración, en la matriz temporal | fin de mes (31 → 30, emisión el 31 con vencimiento a 10 días); febrero (28 y 29, 2028 bisiesto); año lectivo marzo–diciembre sin cuotas en enero y febrero (D-001); cambio de precio el mismo día de la emisión (D-035, D-161); zona horaria (corrida a las 00:30 en `America/Argentina/Buenos_Aires` con `TZ=UTC` en la JVM); alumno con carrera + curso + cargo suelto en la misma cuenta (D-145); repitente con cuotas de un año ya cerrado; USD y ARS en la misma persona (D-097) | todas | cada borde de la lista aparece al menos una vez en la fase que toca su área; los de fecha se corren también con `TZ=UTC` |

## 2. Invariantes globales

Se verifican en dos lugares: **propiedades jqwik** (secuencias aleatorias de operaciones sobre el modelo) y **después de cada paso** de los escenarios temporales. Viven en una sola clase de soporte, `BillingInvariantChecker` (`backend/src/test/java/.../billing/invariant/`), con un método por invariante consultando la base por SQL (no por las entidades, para no heredar sus errores) y `assertAllBillingInvariantsHold()`. Cada fase activa los que su modelo permite verificar.

| # | Invariante | Decisión | Activo desde |
|---|---|---|---|
| I-01 | saldo de cada `StudentCurrentAccount` = Σ créditos − Σ débitos de sus movimientos | D-144 | V2-01 |
| I-02 | el saldo corrido de cada movimiento = saldo corrido del anterior ± su monto, en orden | D-144 | V2-01 |
| I-03 | Σ imputaciones de una factura ≤ su total; ninguna imputación parcial (cubre la factura completa) | D-136, D-138 | V2-03 |
| I-04 | ninguna factura `PAID` sin imputaciones o notas que cubran su total, salvo total $0 | D-150, D-167 | V2-03 |
| I-05 | a lo sumo una factura no `CANCELLED`/`DISCARDED` por `charge_key` (inscripción + concepto + período o slot) | D-009, D-021 | V2-01 (hoy: una matrícula por inscripción + plantilla + slot, V2-00a) |
| I-06 | ningún monto negativo persistido (renglones, descuentos, movimientos, pagos, notas): todo campo de monto de una entidad V2 es `NonNegativeMoney` y cada columna tiene `CHECK (>= 0)` | D-075, D-171 | V2-00a (`CHECK` sobre las columnas actuales), V2-01 (entidades nuevas) |
| I-07 | total de la factura = Σ renglones − Σ descuentos, cada uno redondeado HALF_UP a 2 decimales, y ≥ 0 | D-099 | V2-01 |
| I-08 | estado de cobro guardado = estado recalculado de importes, fechas y comprobantes | D-137 → D-165 | V2-01 |
| I-09 | ninguna deuda desaparece sin documento: para toda factura emitida, total = pendiente + Σ imputaciones + Σ notas de crédito aplicadas | D-142, D-165 | V2-03 |
| I-10 | una factura `PAYMENT_UNDER_REVIEW` nunca está `OVERDUE` ni recibe recargo mientras siga en revisión | D-153, D-154 | V2-04 |
| I-11 | recargo diario: a lo sumo una nota de débito por origen y mes por tramo impago (dos solo con una reversión entre ellas); ningún día cobrado dos veces; ninguna sobre una nota de débito ni sobre un cargo suelto; ninguna con fecha del hecho posterior al fin de la inscripción si está congelado; solo días con cobro habilitado; completitud: una cuota `PAID` tiene cubiertos los días cobrables hasta su fecha de pago y una `OVERDUE` los de los meses cerrados | D-330, D-331, D-332, D-379, D-380, D-293 | V2-09b2 |
| I-12 | no existen los estados `WAIVED` ni `PARTIALLY_PAID` | D-136, D-165 | V2-01 |
| I-13 | cada factura tiene una moneda y solo recibe imputaciones de esa moneda | D-097 | V2-01 (hoy, V2-00a) |
| I-14 | `dueDate ≥ issueDate` en toda factura | D-057 | V2-00a |
| I-15 | cuotas por inscripción y año lectivo ≤ cantidad configurada; ninguna en enero ni febrero | D-034, D-001 | V2-00a |
| I-16 | una inscripción `SUSPENDED` no recibe facturas nuevas emitidas por el job | D-066 | V2-00a |
| I-17 | cada cambio de estado de un agregado V2 tiene su fila de historial | D-137 → D-165 | V2-01 |
| I-18 | cada evento publicado por una operación llega a todos sus listeners y, al terminar un escenario sin fallos inyectados, `IncompleteEventPublications` no tiene publicaciones (registro de eventos de Spring Modulith, D-178) | — (arquitectura) | V2-00c |

Los I1–I16 de 18.12b se reescriben sobre esta lista en V2-12.

## 3. Puertas de calidad automáticas en CI

| Puerta | Qué verifica | Falla si | Dónde corre | Desde |
|---|---|---|---|---|
| `BillingDecisionCoverageTest` | cada decisión `vigente` con Implementación `implementada`/`parcial` tiene un test con su `@Tag`; tags válidos | falta un test, tag a decisión reemplazada, `contradicts-` sobre una implementada | job `backend` (`./mvnw clean verify`) | V2-00a |
| **PIT (mutation testing)** | que los tests **detectan** cambios en el código, no solo que lo recorren | mutation score < umbral en los paquetes objetivo | job `mutation` (perfil Maven `mutation`), en paralelo, si el PR toca `backend/` | V2-00a |
| ArchUnit + `UseCaseBranchingTest` | reglas de [[Arquitectura y patrones - Motor de facturación v2]] §6 | una regla violada | job `backend` | V2-00a |
| `StateTransitionCoverageTest` | cada máquina: el test exhaustivo tiene expectativa literal para **todos** los pares estado × evento de los enums | se agrega un estado o evento sin agregar su expectativa | job `backend` | V2-01 |
| `PolicyCatalogTest` | `docs/billing/policy-catalog.md` coincide con el código | se agregó una Policy, handler o transición sin regenerar | job `backend` | V2-00a |
| Propiedades jqwik | VOs e invariantes con datos aleatorios | contraejemplo encontrado (se imprime la semilla y el caso mínimo) | job `backend` | V2-00a (requiere D-121) |

**Umbral de PIT: 90 % de mutation score** (decisión de Gabriel, D-172; y test strength ≥ 90 %) sobre los paquetes **puros**: `shared.domain..`, `shared.domain.policy..`, y en cada subdominio de billing `domain..`, `policy..`, las calculadoras y estrategias de `service..`, y `billing.operation..`. Razones:
- Son clases sin I/O testeadas con tablas de casos: un test estricto mata casi todos los mutantes. Los mutantes equivalentes (que no cambian el comportamiento) suelen ser 5 a 10 %, así que 100 % no es alcanzable; con 90 % habrá que excluir algunos, **solo con una lista explícita versionada** en el perfil `mutation`, cada mutante con clase, línea, operador de mutación y motivo de por qué es equivalente, revisada en el PR. Nunca se baja el umbral para hacer pasar un PR.
- 80 % es el valor habitual para código "bien testeado"; facturación es el núcleo del sistema (pedido de Gabriel: "súper sólido"), así que se pide 90.
- Casos de uso, operaciones con base y jobs **no** entran en PIT: necesitan Testcontainers y la corrida de mutantes tardaría horas. Ahí la garantía es la matriz de §1 y los invariantes de §2.
- Se usa `withHistory` para que PIT analice solo lo que cambió. Un mutante sobreviviente que no es equivalente se mata con un test, no se excluye.

## 4. Definición de "hecho" por fase

El PR de cada fase V2 adjunta en su descripción:

1. **Matriz D-xxx → test**: cada decisión que la fase implementa o toca, con `Clase#método` de sus tests, y el cambio de su columna Implementación en `docs/billing/decision-registry.md`.
2. **Categorías tocadas** (filas de §1) y, por cada una, los tests que cumplen su criterio de "hecho".
3. **Escenarios temporales agregados**: tabla (# · línea de tiempo · jobs que corren · resultado esperado) con los bordes de fecha de §1 que correspondan.
4. **Invariantes**: cuáles de §2 activa la fase y confirmación de que corren después de cada paso de sus escenarios.
5. **Reporte de PIT** del perfil `mutation` (score por paquete ≥ 90 %; diff de la lista de exclusiones con el motivo de cada mutante equivalente agregado).
6. **Catálogo** regenerado si cambió alguna Policy, handler o transición (diff de `docs/billing/policy-catalog.md`).
7. **Concurrencia**: para cada operación nueva que pueda duplicarse, el test con hilos reales.
8. `./mvnw clean verify` en verde (también con `TZ=UTC`), lint del front si se tocó, y el reporte de QA endpoint por endpoint de `docs/context/testing.md`.
9. Gaps encontrados registrados en "Deuda técnica y gaps de QA" de Obsidian.

Un PR sin estos puntos no se mergea.

## 5. jqwik desde V2-00

**Decidido: la dependencia jqwik entra en V2-00a** (D-174, aprobado por Gabriel; resuelve Q23/D-121, que estaba atada a 18.15/V2-12). Motivo: las propiedades de los Value Objects y de las máquinas de estado tienen que nacer con el código que verifican (V2-00a para `Money`/`NonNegativeMoney`/`Percentage`/`MonetaryAdjustment`, V2-01 para la factura, la cuenta corriente y sus invariantes I-01, I-02, I-07). Esperar a V2-12 significa escribir esas propiedades sobre código ya mergeado sin ellas, que es exactamente el hueco que Gabriel pidió cerrar. V2-00a agrega la dependencia (scope `test`) y las primeras propiedades; V2-01 agrega los generadores de secuencias de operaciones (`Arbitrary<List<BillingOperationCommand>>`) para los invariantes. Requiere la confirmación de Gabriel de D-121.

## Respuestas de Gabriel (2026-10-06)

- jqwik en V2-00a → aprobado (D-174).
- PIT → umbral 90 % en paquetes de dominio puro; mutantes equivalentes solo por lista explícita versionada y justificada (D-172).
- Montos negativos → VO que no los admite (`NonNegativeMoney`) + `CHECK` en la base, en V2-00a (D-171). `Money` sigue admitiendo negativos para cálculos intermedios; ninguna entidad V2 lo persiste.
