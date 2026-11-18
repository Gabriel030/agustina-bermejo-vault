---
proyecto: agustina-bermejo-app
tipo: tablero de ejecución
estado: en curso
---

# Tablero de ejecución — Épica 18

> [!info] Cómo leerlo
> Lo actualiza **solo el orquestador** (la sesión "Patrón arquitectura UseCase"), cada vez que un agente cambia de estado. Reglas en [[Protocolo de agentes]].
> ✅ mergeado · 🔄 en curso · 🟢 listo para arrancar · ⏳ espera una dependencia · ⛔ bloqueado · ⬜ pendiente

**Última actualización:** 31 de octubre de 2026 (merges #398–#430 sumados en §5 y en Mergeados 30–31 oct; 30-oct: merges #377, #379–#389 sumados en §5 y Registro; §1, §2 y §3 siguen como el 9-oct, sin verificar) · **develop:** `ae8c70a7` (30-oct)

> [!warning] Cambio de plan (4–6 oct)
> El blindaje 18.13 se reemplazó por el **Motor de facturación v2** (fases V2-00…V2-17). Diseño: [[Propuesta - Motor de facturación v2]] · artifact https://claude.ai/artifact/CW8M2whqjSrFR8xfZG8FH9 · decisiones: [[Registro de decisiones de facturación]] (D-001…D-435) · obligatorios: [[Estrategia de pruebas - Motor de facturación v2]] y [[Arquitectura y patrones - Motor de facturación v2]].

---

## 1. Motor de facturación v2 (lo accionable)

> [!warning] Desactualizada (sin verificar)
> Esta sección sigue como el 9-oct. El estado vigente de cada paquete está en §5 y en `~/.claude/epica18/frentes.json`; el 23-oct no se reverificó fila por fila.

| | Fase | Alcance | Depende de | Estado | PR | Tokens (real / estimado) |
|---|---|---|---|---|---|---|
| ✅ | V2-00a Infraestructura de calidad | Registro en repo + cobertura de decisiones, PIT 90% (97/97), jqwik, NonNegativeMoney + V88, ArchUnit, catálogo vivo | 18.13a | Mergeado | #156 | ~360k / 250k (cuota 370k, 1 devolución: PIT no corría en GitHub) |
| ✅ | V2-00b Validaciones de configuración y mora | 13 Policies, violations[], fin de la baja directa por mora, D-201 (V89) | V2-00a | Mergeado | #159 | ~335k / 200k (tope 340k aprobado por Gabriel; 1 devolución QA) |
| ✅ | V2-00c1 Registro de eventos (Modulith 1.4.13) | V90, reintento, correlationId, 4 listeners con ids | M0 | Mergeado | #162 | ~210k / 170k |
| ✅ | V2-00c2 Pipeline de 4 etapas | billing.operation + AuthorizationRequest + dedupe de efectos (V92) | c1 | Mergeado | #166 | ~330k / 280k |
| ✅ | V2-01a Esquema nuevo + máquinas de estado de la factura | V91, numeración F-/ND-/NC-, legacy_invoice | V2-00a | Mergeado | #160 | ~460k / 300k (tope 470k aprobado por Gabriel; 1 devolución por code review) |
| ✅ | V2-01b Cuenta corriente con lock y concurrencia | jqwik + 6 tests de concurrencia, I-01/02/19 | V2-01a | Mergeado | #164 | ~300k / 300k |
| ✅ | V2-02a Renombres (glosario, endpoints, códigos de error) | V93 | V2-01 | Mergeado | #169 | — / 280k |
| ✅ | V2-02b Reversión UPFRONT | | V2-02a | Mergeado | #172 | — / 250k |
| ✅ | V2-02c Emisión nueva | V95 `source_installment_id`; code review: 5 bugs corregidos (ChargeKey global, matrícula↔alumno, doble cobro, tope de promo, beca sin vínculo) | V2-02b | Mergeado | #177 | — / 350k |
| ✅ | V2-02d1 Corte al modelo nuevo (backend atómico, contrato HTTP congelado) | migración de tests casi completa (WIP `22c87dbb`) | V2-02c | Mergeado tras 4 rondas y 3 revisiones de código + 2 UX | #180 | ~1,6M (6 agentes) / 300k |
| ✅ | Tipo de documento (D-233) | `Person` gana tipo de documento (DNI / Pasaporte / Otro) + número, migración, `PUT /me`, wizard y perfil; DNI 7-8 números, el resto alfanumérico | #185 mergeado (toca el wizard) | Pendiente | — | — / 120k |
| ⬜ | V2-00d PIT sobre el camino del dinero (00d1, 00d2) | **Decidido 9-oct: híbrido** (análisis Opus: extraer todo tira ~40% de trabajo porque 04a2 borra RegisterPaymentService y reescribe el webhook; PIT puro con ITs llevaría la corrida a ~20–50 min y da muertes falsas por ITs inestables). **00d1** (~130–170k, después de 09a): extraer de `CurrentAccountAllocationService` a `account.domain` (CreditContributions, AllocationSchedule, NewestAllocationsReversalSelection) + sumar `MpWebhookSignatureVerifier` y `SdkMercadoPagoPaymentFetcher` a PIT; revisión independiente. **00d2** (~120–160k, después de 04a2): perfil `mutation-money` con ITs explícitos (sin los de concurrencia), 2 hilos, umbral propio que solo sube; decisión nueva que modifica D-172. **DoD de V2-04a2…c2:** las decisiones de cobro van en `payment.domain/policy` con PIT ≥90%. Detalle: scratchpad DECISION-V2-00d.md. Pedido de Gabriel 9-oct | V2-03a (reescribe la imputación del puente de pagos; V2-03a ya suma a PIT sus servicios nuevos) | Pendiente. Ojo: PIT excluye tests de integración y `MutationTestingConfigurationTest` exige paquetes puros; para medir servicios hay que extraer la lógica a dominio o abrir PIT a ITs (lento) — decidir al arrancar | — | — / 200k |
| ✅ | V2-02d2 DTO nuevo + front (+ mejoras UX diferidas) | 1 revisión de código + 1 UX con 2 críticos corregidos | V2-02d1 | Mergeado | — | — / 200k |
| ✅ | V2-03a Imputación y saldo a favor (+ D-235) | 3 revisiones de código, 3 rondas; migración V102 | V2-02 | Mergeado | #189 | ~915k (4 agentes) / 250k |
| 🔄 | V2-03b/c Notas, cancelación y baja (DoR hecha: b1 en curso; b2, c1, c2 pendientes) | spec lista | V2-02 | Pendiente | — | — / ~790k |
| ⬜ | V2-04 Pagos y puerto de pasarelas (04a/b/c) | spec lista | V2-03 | Pendiente | — | — / ~660k |
| ⬜ | V2-05 Pasarela multi-proveedor y pago único de cursos (05a, 05b, 05c, 05d, 05e, 05f, 05g, 05h0, 05h1, 05h2, 05i) | spec rediseñada 12-oct: [[Fase V2-05 - Pasarela multi-proveedor y pago único de cursos]] (D-361…D-364; reemplaza el adaptador MP pausado por D-226). 05a Modalidad y factura única (~95k) ∥ 05b Proveedores habilitados (~85k) ∥ 05h0 Mockups (~60k, puede arrancar ya) → 05c Cuota mostrada y neto (~60k) → 05d Checkout y webhook genéricos (~100k) → 05e MP (~90k) ∥ 05f Tarjeta propia (~90k) ∥ 05g MODO (~70k, espera credenciales) → 05h1 (~75k), 05h2 (~95k), 05i (~50k). 10 preguntas abiertas (P1–P10) | V2-04a2; 05d V2-04b1, V2-04c1 | Pendiente (DoR) | — | — / ~870k |
| ✅ | V2-06a2 Corte de configuración + D-225 + D-234 | 1 revisión de código + 1 ronda | V2-06a | Mergeado | #186 | ~720k (3 agentes) / 270k |
| ✅ | V2-06a Configuración versionada | | V2-02 | Mergeado | #174 | — / 300k |
| ⬜ | V2-06a2 Corte de configuración (+ D-225 al registro del repo) · V2-06b/c Price versionado | spec lista | V2-06a, V2-02d1 | Pendiente | — | — / ~570k |
| ⬜ | V2-07 Descuentos y promociones (07a, 07b, 07c1, 07c2) | spec lista: [[Fase V2-07 - Descuentos y promociones]]. 07a Catálogo de promociones (~165k) → 07b Becas otorgadas y selección por renglón (~200k) → 07c1 Promociones de cohorte con cupo (~170k, espera Q7-3) → 07c2 Ingreso de cohorte, reemisión y cierre del modelo (~145k). El viejo 07d (beca retroactiva) no existe (D-238). 6 preguntas abiertas (Q7-1…Q7-6); 07a y 07b no esperan ninguna | V2-06b1 (precio final); 07c2 además V2-03b2 | Pendiente | — | — / ~680k (+~450k revisión: 07b, 07c1, 07c2) |
| ⬜ | V2-08 Pago anual a demanda | spec lista: [[Fase V2-08 - Pago anual a demanda]] (Q8-1 a Q8-10 respondidas el 28-oct, D-439 a D-446; 08a a 08f) | V2-04, V2-07 | Pendiente | — | — / 300k |
| ⬜ | V2-09 Mora (09a, 09b, 09c, 09d, 09e) | spec lista: [[Fase V2-09 - Mora]]. 09a Vencimiento con la regla al vencer (~120k, puede arrancar ya) → 09b Recargo como nota de débito (~200k) → 09c Pagos tardíos, anulación y reentrada (~165k) ∥ 09d Estado de cobranza (~180k, espera Q9-1) → 09e Baja por mora, cursos y bloqueos (~135k). Antes de mergear 09b, el director revisa y habilita la mora (D-210). 2 preguntas abiertas (Q9-1, Q9-2) | 09a: nada pendiente; 09b: V2-06b1; 09c: V2-03b1, V2-03b2, V2-04b2; 09e: V2-03c1, V2-03c2 | Pendiente | — | — / ~800k (+~300k revisión: 09b, 09c) |
| ✅ | V2-10 Planificador como policies | | V2-02 | Mergeado | #175 | — / 300k |
| ⬜ | V2-11a Pipeline nocturno | spec lista: [[Fase V2-11 - Pipeline nocturno y emisión mensual]] (Q11-1 a Q11-10 y DT-11 respondidas el 28-oct, D-447 a D-460; 11a-6c, paso del pago anual: PR abierto el 7-nov, ya no `NOT_APPLICABLE`) | V2-08, V2-09 (V2-05 sale por D-226) | Pendiente | — | — / 350k |
| ⬜ | V2-11b Emisión día 1 + reintentos | spec lista: [[Fase V2-11 - Pipeline nocturno y emisión mensual]] (misma spec que 11a; REVIEW rige al mergear 11b-4b, D-455) | V2-10, V2-11a | Pendiente | — | — / 350k |
| ⬜ | V2-12 Simulación temporal + jqwik | | V2-11b | Pendiente | — | — / 450k |
| ⬜ | V2-13 Seed demo v2 | | V2-11b | Pendiente | — | — / 200k |
| 🔄 | V2-14/15/16 Fronts | mockups aprobados (Cuenta corriente, Cobranza y corridas, Configuración y descuentos). Hechos al 28-oct: reembolsos staff (#312, #315), bandeja de autorizaciones (#319), contracargo/reversión/revocación (#323), cancelar cuota y notas de crédito (#329, sobre #322), descuentos y promociones (#331); backend de apoyo #316, #317, #321, #322, #324, #326, #328. Faltan otros fronts (conteo sin verificar) | varias | Parcial (sin verificar el conteo) | #312, #315, #319, #323, #329, #331 | — / ~1,1M |
| ⏸️ | V2-17 Adaptador dLocal (opcional) | Pausada por D-226 | V2-04 | Pausada | — | — / 250k |
| 🟢 | V2-18 Avisos de cobranza (18a, 18b, 18c, 18d1, 18d2, 18e, 18f, 18g1, 18g2) | spec lista: [[Fase V2-18 - Avisos de cobranza]] (D-333…D-354; D-337 y D-352 a confirmar). 18a Mockups de avisos, configuración y tablero (~165k) ∥ 18b Política "Avisos de cobranza" versionada (~135k) → 18c Puerto de mail simulado y registro de entregas (~180k) → 18d1 Planificador antes/al vencer/vencida (~195k + ~100k revisión) → 18e Despacho con cupo y prioridad (~120k) ∥ 18d2 Resumen de deuda y contenido (~120k, espera V2-09b2 y V2-09d) → 18f Suspensión, baja y "Para contactar" (~180k, espera V2-09d, V2-09e, V2-03c1) → 18g1 Front configuración, preferencias y buzón (~165k, espera V2-16) ∥ 18g2 Front "Para contactar" (~105k, espera V2-15) | 18a, 18b: nada; 18d1: V2-09a ✅; 18d2: V2-09b2, V2-09d; 18f: V2-09d, V2-09e, V2-03c1; 18g1: V2-16; 18g2: V2-15 | Pendiente (18a y 18b pueden arrancar ya) | — | — / ~1,37M (+~100k revisión) |
| ⬜ | V2-19 Tablero mensual de facturación (19a, 19b, 19c, 19d1, 19d2, 19e) | spec lista: [[Fase V2-19 - Tablero mensual de facturación]] (D-355…D-358; absorbe la Épica 8 F4). 19a Métricas de flujo y metas (~165k, puede arrancar ya) ∥ 19d1 Fundación de gráficos Recharts (~105k, tras el mockup 18a; mismo entregable que P1 del plan de gráficos) → 19d2 Página Financiero (~180k) → 19b Foto diaria y stock (~120k, espera V2-09d) → 19e Panel de avisos (~90k, espera V2-18e) → 19c Corridas y salud (~105k, espera V2-11a/11b) | 19a: nada; 19b: V2-09d; 19c: V2-11a, V2-11b; 19d1/19d2: V2-18a; 19e: V2-18e | Pendiente | — | — / ~765k |
| ⬜ | V2-20 Matrícula del año siguiente anticipada (20a a 20f) | spec lista: [[Fase V2-20 - Matrícula del año siguiente anticipada]] (D-523, D-526, D-528 a D-535; mockup alumno/staff aprobado el 7-nov; pantalla del Director pendiente de mockup, 20d). Migración V199. 20a→20b→20c backend; 20e/20f front. D-527 (validación enero–marzo) va como paquete aparte en billing | V2-08 (pago anual, para no gastar su opción), V2-06 (versiones de precio) | Pendiente | — | — / ~540k |

Camino crítico: V2-01 → 02 → 03 → 04 → 05 → 11a → 11b → 12. Paralelizables: V2-06 y V2-10 tras V2-02; V2-07 y V2-09 tras V2-03.

### Orden del Motor v2

```mermaid
flowchart LR
    a["V2-00a Calidad"]:::run --> b["V2-00b Validaciones y mora"]:::wait
    a --> c["V2-00c Pipeline 4 etapas"]:::wait
    b --> v1["V2-01 Factura y cuenta corriente"]:::wait
    c --> v1
    v1 --> v2["V2-02 Emisión y renombres"]:::wait
    v2 --> v3["V2-03 Imputación, notas y baja"]:::wait
    v2 --> v6["V2-06 Config versionada"]:::wait
    v2 --> v10["V2-10 Planificador policies"]:::wait
    v3 --> v4["V2-04 Pagos y pasarelas"]:::wait
    v3 --> v7["V2-07 Descuentos"]:::wait
    v6 --> v7
    v3 --> v9["V2-09 Mora"]:::wait
    v6 --> v9
    v4 --> v9
    v4 --> v5["V2-05 Pasarela multi-proveedor"]:::wait
    v4 --> v8["V2-08 Pago anual"]:::wait
    v7 --> v8
    v4 --> v17["V2-17 dLocal (opcional)"]:::wait
    v5 --> v11a["V2-11a Pipeline nocturno"]:::wait
    v8 --> v11a
    v9 --> v11a
    v10 --> v11b["V2-11b Emisión día 1 + reintentos"]:::wait
    v11a --> v11b
    v11b --> v12["V2-12 Simulación temporal"]:::wait
    v11b --> v13["V2-13 Seed demo"]:::wait
    v11b --> fr["V2-14/15/16 Fronts"]:::wait
    v6 --> v18["V2-18 Avisos de cobranza"]:::wait
    v9 --> v18
    fr --> v18
    v6 --> v19["V2-19 Tablero mensual"]:::wait
    v9 --> v19
    v11b --> v19
    v18 --> v19
    classDef done fill:#2e7d32,color:#fff,stroke:#1b5e20
    classDef run fill:#1565c0,color:#fff,stroke:#0d47a1
    classDef wait fill:#e0e0e0,color:#555,stroke:#9e9e9e
```

## 2. Agentes activos

> [!warning] Desactualizada
> La tabla es del 9-oct. Al 23-oct (cierre de la ronda #281–#307) `agentes.json` queda vacío: 18d2a (#296) y 18e-b (#298) se mergearon y no hay agentes lanzados. Los demás del 9-oct ya terminaron.

| Paquete | Modelo | Tabla de tests | Programa | Testea | CI local | PR | Revisión | Merge | Tokens (real / tope) | Nota |
|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|---|
| **V2-03b1** Notas de crédito v2 (V103) | Sonnet medio | ✅ validada | ✅ | 🔄 | 🔄 (tiene el semáforo) | ⬜ | ⬜ | ⬜ | ~400k + 150k (2.º agente; autorizado por Gabriel) / 280k | Bug real de concurrencia (500 en NC simultáneas) en arreglo |
| **V2-04a1** Modelo de pagos y puerto de pasarelas (V104) | Sonnet medio | ✅ validada | ✅ | 🔄 | ⬜ | ⬜ | ⬜ | ⬜ | — / 210k | Idempotencia con status original; revisión corta antes del merge |
| **V2-06b1** Precio versionado + descuento de marketing (V105) | Sonnet medio | ✅ validada | ✅ | ✅ | 🔄 | ⬜ | ⬜ | ⬜ | ~272k / 270k +40k | 5 tests críticos vistos fallar |
| **V2-09a** Vencimiento con la regla vigente al vencer | Sonnet medio | ✅ validada | 🔄 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | — / 180k | Sin migración |

Orden de merge previsto: V2-03b1 → V2-04a1 → V2-06b1 → V2-09a (migraciones V103/V104/V105 y patrón de PIT del CI compartidos). GitHub Actions sin minutos: merge con CI local completa.

---

## 3. Recursos

> [!warning] Desactualizada (sin verificar)
> Cifras del 9-oct (ventana de 5 h, semanal, memoria, pool); no se reverificaron el 23-oct.

| Recurso | Ahora | Límite | Decisión |
|---|---|---|---|
| Ventana de 5 h del plan | 🟢 2% | se renueva 01:20 | Pool de 3 |
| Semanal del plan | 🟢 45% | se renueva el 8 de octubre | Ritmo sostenible: ~12% por día |
| Memoria | 🟢 68% libre | alerta por debajo de 25% | — |
| CPU (carga en 8 hilos) | 🟢 ~5 | alerta por encima de 16 | 1 CI a la vez (semáforo) |
| Pool de agentes (nota) | — | — | Lección: un agente dejó tests huérfanos en Docker y llevó la carga a 150; ahora se exige CI en primer plano y `pgrep` vacío al terminar |
| Pool de agentes | 2 | — | Todo lo que queda de la Fase 1 espera a 18.4 (choque en billing) |

---

## 4. Decisiones pendientes de Gabriel

La Definition of Ready del 9-oct quedó respondida (D-236…D-295 en el [[Registro de decisiones de facturación]]). Sigue abierto:

| | Tema | Mientras tanto |
|---|---|---|
| ⏳ | Los **13 puntos para el contador** de [[Investigación - Tratamiento fiscal de facturación (Argentina)]] (condición frente al IVA, cursos oficiales y libres, RG 5866, plazo de 15 días de las notas, entre otros) | No bloquea: rige D-244 (ND para el recargo, contracargo solo en la cuenta corriente); el CAE queda para la Épica 20 |
| ⏳ | **V2-05 rediseñada (P1–P10)**: modalidad de cursos existentes, factura única con renglón por mes, redondeo de la cuota mostrada, tarjeta propia (Card Payment Brick vs Payway), cuotas en cursos mensuales, IVA en las tasas, MODO, webhook viejo, alcance de D-226, descuento por transferencia | Bloquea la DoR de V2-05 (cada pregunta con opción recomendada en la spec) |
| ⏳ | **Pasarela en USD**: cómo se cobra en dólares por pasarela (contradicciones 11 y 13 del registro) | No bloquea: pasarela desactivada (D-226), V2-05 y V2-17 pausadas |

**Respondido el 28-oct-2026 (noche), registrado en el [[Registro de decisiones de facturación]] (D-439 a D-476):**

| | Tema | Decisión |
|---|---|---|
| ✅ | **V2-08 Pago anual a demanda** (Q8-1 a Q8-10) | D-439 a D-446: precio vigente al pedir; se puede pedir sin descuento; pide solo el alumno con la aceptación de D-236 (texto fijo y versionado redactado por Gabriel); el efectivo del staff en plazo cuenta como pago iniciado; el alumno puede descartar y el cupo se reserva al pedir; cursos de pago único quedan para V2-05 (D-408 se reevalúa); no se exige matrícula pagada; sin tope de reintentos mientras D-156 esté abierta |
| ✅ | **V2-11 Pipeline nocturno y emisión mensual** (Q11-1 a Q11-10 y DT-11-1 a DT-11-10) | D-447 a D-460: pasarelas `NOT_APPLICABLE`; la emisión del día 1 corre aunque falle un paso; crons legados fuera sin flag; cierre de ciclos todas las noches; registro solo de omitidos y fallidos; borradores sin aprobar alertan el día 5 y luego cada día hábil; aumento atípico 15 %; correr la noche es endpoint solo-director sin botón; REVIEW rige al mergear 11b-4b; fronts cuentan en V2-14/15/16; orden de locks, ShedLock y alertas por evento |
| ✅ | **Mockups de Secretaría (D-270) y de pago por transferencia 04b1c** | D-461 a D-470: fecha fija en hoy; advertencia sin bloquear al autoaprobar; excedente a favor con aviso; `uploadedBy` en el listado; efectivo oculto al preceptor; monto mayor a favor y a la próxima cuota; sin modal de confirmación; titular precargado editable; la carga por el alumno va en otro paquete; rechazo por fecha con "avisale a Secretaría" |
| ✅ | **Rotura de contrato Q4 de V2-04b1c** | D-471: `POST /me/course-enrollments` exige los datos del comprobante y deja de aceptar el viejo |
| ✅ | **Suspensión por mora (V2-09d, Q9-1)** | D-472 a D-475: evaluación al cierre de mes con N cuotas mensuales vencidas (y días si > 0); corte 23:59 del último día; la matrícula impaga no suspende; solo recargos figura atrasada. D-476: la pantalla Períodos no existe, se absorbe en Configuración |

---

## 5. Avance por fase

> [!info] Cómo se calcula
> Se cuenta por **paquetes** (cada uno = un PR mergeado), no por tokens. "En curso" no suma. Las fases pausadas por decisión (V2-17, D-226) no cuentan en el total; V2-05 vuelve a contar desde su rediseño del 12-oct (11 paquetes, a sumar al recalcular). Se recalcula en cada merge.

| Fase | Avance | Hechos | Estado |
|---|---|---|---|
| **1 · Base compartida** | `▓▓▓▓▓▓▓▓▓▓` 100% | 12 de 12 (18.13b descartada, 18.12b absorbida por V2-12) | ✅ cerrada |
| **Motor de facturación v2** | `▓▓▓▓▓▓▓▓▓░` 94% | 104 de 111 (31-oct: sin cambios en el recuento. #425 V2-11b-4a-1, #430 V2-11b-4a-2 y #429 V2-08d son sub-PRs de paquetes que siguen abiertos (11b-4 le falta 4b; 08 le faltan 08c-pago, 08e y 08f) y no certifican cierre, mismo criterio que V2-09d; #420 es fix de test; pendientes del motor: 11b-4b, 08c-pago, 08e, 08f y D-510; V2-14b y V2-16b pausadas. Antes, 30-oct: +1 por V2-11b-6 (#382, vigía y emisión manual, fila 14 de la spec V2-11); 11b-1, 11b-3 y 11b-5 (#372, #379, #380) tomados como ya contados según Gabriel, sin verificar contra el 103; sin contar V2-09d: sus sub-PRs #347, #352, #377, #381, #383 no certifican el cierre de un paquete de 12 tests; estimado, 28-oct tarde, #332–#336, recuento sin verificar contra la lista de paquetes; criterio: +2 paquetes de V2-18g1 ya hechos, #333 V2-18g1-b backend de apoyo y #335 V2-18g1-c front de Recordatorios de pago; 18g1 se parte en b y c, así que el denominador sube 1 (supuesto, sin verificar); pendiente 18g2; anterior: 92% = 101 de 110; antes 89% = 97 de 109. Criterio: +3 paquetes que ya estaban en el denominador (#328 V2-14a-2 tabla Hoy/Nuevo/Diferencia, #329 front de cancelar cuota y notas de crédito, #331 front de descuentos y promociones) y +1 paquete nuevo que suma a numerador y denominador por ser parte de un frente ya contado (#330 V2-18f-d, recuperación de avisos de vencimiento, V150). Pendientes visibles: 04b1c, 04c1c, 09d, 09e, 18g1/g2, 19d2b, 19b-2/19e/19c y los fronts restantes de V2-14/15/16 (conteo sin verificar)) · Recuento anterior (28-oct, #315–#327): 97 de 109 (estimado, 28-oct, recuento sin verificar contra la lista de paquetes; anterior: 82% = 86 de 105. Criterio: +7 paquetes que ya estaban en el denominador (#315 'Pedir reembolso' front, #316 V2-14a bandeja backend, #318 V2-17b D-426, #319 V2-14b bandeja front, #321 V2-17a-1 'migrar promociones al contrato de definiciones', #323 contracargo/revocación front, #325 V2-09c2 transferencia) y +4 paquetes nuevos que suman a numerador y denominador por ser partes de frentes ya contados (#317 V2-15a-1, #320 V2-18f-c, #324 V2-17a-2, #326 V2-15a-2); apoyo/transversal fuera del denominador: #322 apoyo de cancelar cuota/NC (V2-16a), #327 tests zod. Pendientes visibles: NC/cancelar front y descuentos/promociones front (en curso), 04b1c, 04c1c, 09d, 09e, 18g1/g2, 19d2b, 19b-2/19e/19c, 14a-2) · Detalle del recuento anterior (26-oct, 86 de 105: recuento sin verificar contra la lista de paquetes; anterior: 85% = 81 de 95. Mergeados desde el 24-oct: +5 sobre los 81: 18f-b resumen post-baja #308 (D-429, D-338 queda parcial), 04c2a-1 #309, 04c2a-2 #310, 04c2b #311 (D-427, D-265, D-262), front de reembolsos de staff, sección de lista #312. El denominador pasa de 95 a 105 (104 + el paquete nuevo 'migrar promociones al contrato de definiciones', D-432, 27-oct): 04c2 se partió en 04c2a-1/04c2a-2/04c2b (+2 netos), y entran como paquetes nuevos del motor 7 de front/backend de V2-14/15/16: V2-14a bandeja de autorizaciones backend (🔄 en curso, D-428), V2-14b bandeja front (⬜), contracargos/revocación front (⬜), NC/cancelar front (⬜), descuentos y promociones front (⬜), reembolsos front lista (✅ #312) y reembolsos front 'Pedir reembolso' (🔄 en curso). Mockups de V2-14/15/16 aprobados el 25-oct. Fuera del denominador por ser apoyo/transversal: #313 fix de audit (zod 3→4) y #314 apoyo de reembolsos. Pendientes del motor: paquete nuevo 'migrar promociones al contrato de definiciones' (frente Descuentos, D-431/D-432: el administrativo propone, `/promotions` deprecado), 04b1c front, 04c1c, 09c2, 09d, 09e, 18g1/g2, 19d2b, 19b-2/19e/19c, reemisión con promoción vencida (D-426); V2-05 y CST NO están en el denominador) · 81 de 95 (valores estimados, ≈; 23-oct noche, develop `a4ce45e1`, cierre de la ronda de billing: +11 mergeados sobre los 70 de la línea siguiente: 18d2a #296, 18e-b #298, 18b2c Karate #299, 18f-a lista Para contactar #300, 19b-1 foto diaria #301, 07c2a descuento de ingreso de cohorte #302, 04b2b alerta de revisión de comprobantes #303, 04c1a revocación y contracargo manual #304, 18d2b endpoint de impacto #305 (D-425), 04c1b reposición de recargos #306 (D-414, V145), 07c2b retorno del consumo y reemisión #307 (D-286, D-199, V146); el denominador pasa de 92 a ≈95 por los cortes 07c2 en a/b y 04c1 en a/b/c; pendientes: 04c1c, 04c2, 04b1c front, 09c2, 09d, 09e, 18f-b, 18g1/g2, 19d2b, 19b-2/19e/19c, reemisión con promoción vencida (D-426, paquete aparte), V2-05 (11 paquetes) y CST (9) que NO están en el denominador; recuento sin verificar contra la lista de paquetes) · 70 de 92 (estimado, 23-oct, develop `c91d88f4`: +17 mergeados el 22-23 oct: 04b1b #267/#270, 18d1b #264, 09c1b #265, 03c2b2a #281, 18d1c #282, 03c2b2b #283, 18d1d #285, 09c3 #286, 18d1e #287, 07c1a #288, 04b2a-1 #290, 07c1b #291, 19d2b-1 #292, 18e-a #293, 04b2a-3 #294, 04b2a-2 #295, 19d2c selector de mes #297; en vuelo: 18d2a #296 y 18e-b #298; pendientes: 18d2b, 19b-1 foto diaria (sin esperar V2-09d), 07c2 retorno formal y reemisión, 04b2b alerta al director y bandeja, 04b1c front (diseño de ux-advisor hecho; falta el mockup Artifact), 09c2, 09d, 09e, 04c1c, 04c2, 18f-b, 18g1/g2, 19b-2/19e/19c, V2-05 y CST; el denominador crece por los cortes de paquetes; recontar contra la lista) · 59 de 85 (estimado 22-oct: +10 mergeados desde el 16-oct sobre la base de ≈49: #251 04a2c, #252 07b2a, #253 18h-1, #254 07b2b1, #255 07b2b2, #256 18d1a, #258 09c1a, #259 04b1a, #261 07b2b4, #262 07b2b3; el denominador creció ≈13 por cortes: 07b2 en a/b1-b4, 04b1 en a/b/c, 18d1 en a-e (con 18h-2 fusionado), 09c en 1a/1b/2/3; recontar contra la lista de paquetes) · (estimado 16-oct: +8 mergeados #234 04a2a2, #235 03c1b1, #236 04a2b0 D-376, #237 03c1b2, #238 09b2c, #239 07b1, #240 04a2b1, #241 09b2d; el denominador creció 7 por cortes: 04a2b0, 03c1b2, 07b2, 09b2d, 04a2b2 a/b, 03c2 a/b, 06b2 a/b; recalcular contra la lista de paquetes) · (15-oct: #233 V2-03c1 baja sin crédito y #232 V2-04a2a1 cobro en efectivo; #231 V2-18c2 job de envío, días hábiles y buzón; #228 V2-18c1 entrega de mails simulada; #229 V2-07a2 API del catálogo y #227 V2-19d2a página Financiero (los paquetes partidos —07a1/07a2, 18b2a/b, 18c1/c2, 19d2a/b— agrandan el denominador; recalcular al cerrar); #220 V2-07a1 catálogo de promociones (07a se parte en 07a1/07a2); #216 V2-09b2b nota de débito final al pagar; #222 V2-18b2b; 14-oct: #217 V2-19d1 y #218 V2-18b2a mergeados; 12-oct: #208 09b2a recargo diario y #207 D-329 mergeados; CI: #209, #211 aislamiento, #212 CI 10,5→5 min; #210 notificaciones) | 🔄 camino crítico |
| **3 · Modularización (Spring Modulith)** | `▓▓▓▓▓▓▓░░░` 69% | 18 de 26 (31-oct: +12 migraciones a *.api mergeadas, estimado y sin verificar contra la lista de la Fase 3: #414 E4-3, #415 OLA3-P2, #416 E4-2, #417 E4-4, #418 O5a, #419 O5c, #421 O6, #422 O5d, #423 O7, #424 O5e, #426 O8, #427 O9; previo: 6 de 26 (M0, M1, M2.P1, M2.P3, M2.P4, F0; F1 parcial; M3b: movimientos 6 y 7 hechos (#385–#389), 8-12 pendientes (M3b-2), no cuenta completo; M3a: #337 mergeado con movimientos 1, 4 y 5, sin contar hasta verificar el 2 y el 3 diferido a M5)) | 🔄 en paralelo con el v2 |
| **5 · Calidad transversal** | `▓▓░░░░░░░░` 28% | 5 de 18 (Q2, Q7, Q11 #195; Q14a #332; Q12 #334 y #336; estimado 28-oct tarde, +2 sobre 3 de 18; Q13a #192 y Q11b sin verificar si cuentan; Q12 tiene candidatos a un PR3, ver Deuda #126) | 🔄 por condición |
| **Épica 22 · Transacciones en especialistas** | `▓░░░░░░░░░` 7% | 1 de 15 fases (22.0 ✅ #428: plantilla de compositor, AtomicityTestSupport y scripts/r10-progress; R10 = 145 líneas; 22.1 en adelante pendiente) | 🔄 arrancada (22.0 hecha 31-oct), spec escrita 30-oct, 5 preguntas abiertas: [[Épica 22 - Transacciones en especialistas]] |
| **2 · Dominio rico** | `░░░░░░░░░░` 0% | 0 de 3 | ⏳ espera la Fase 3 |
| **4 · Programa y Curso** | `░░░░░░░░░░` 0% | 0 de 2 | ⏳ espera la Fase 2 |

- Siguiente épica anotada (2-nov): [[Épica 24 - Resiliencia, errores y seguridad]] — reintentos con tope, errores reintentables, auditoría de seguridad y pentest; 24.0 corrige el bucle de `GET /me` del front.

**Motor v2, detalle (9-oct, tras partir las fases en paquetes de ≤200k):** pendientes V2-03b2, c1, c2 · V2-04a1 🔄, a2, b1, b2, c1, c2 · V2-06b1 🔄, b2, c1, c2 · V2-07a, b, c1, c2 · V2-08 · V2-09b 🔄, c, d, e · V2-11a, 11b · V2-12 · V2-13 · V2-14/15/16 · V2-00d1, 00d2. Antes: hechos V2-00a, 00b, 00c1, 00c2, 01a, 01b, 02a, 02b, 02c, 02d1, 02d2, 06a, 06a2, 10, 03a, 03b1 (#190), 09a (#193) · pendientes V2-03b, 03c, 04a, 04b, 04c, 06b, 06c, 07, 08, 09, 11a, 11b, 12, 13, 14, 15, 16, 00d · pausadas V2-05, V2-17.

**Fase 3, detalle:** hechos M0 (#158), M1 (dentro de V2-00c1, #162), M2.P1 (#165), M2.P3+P4 (#167), F0 (#155) · parcial F1 (#157, #161) · pendientes M2.P2/P5/P6 (esperan V2-05/V2-11b), M3a, M3b, M4 ×5 + remanente billing, M5 ×9, M6.

**Total ponderado de la Épica 18 (31-oct):** ≈75% (140 de 187, según status.py, que suma también Épica 22 y Fases 2 y 4; Motor v2 sin cambios 104 de 111, Fase 3 18 de 26, Épica 22 1 de 15; estimado) · Anterior (30-oct): ≈74% (127 de 172; Motor v2 ≈94% = 104 de 111; Fase 3 sin cambios, 6 de 26; estimado). Anterior (28-oct tarde, #332–#336): ≈73% (126 de 172; Motor v2 ≈93% = 103 de 111; Fase 5 5 de 18; estimado, recuento sin verificar; Fase 1, 3, 2 y 4 sin cambios). Anterior (28-oct, #328–#331): ≈71% (122 de 171; Motor v2 ≈92% = 101 de 110). Anterior (28-oct, #315–#327): ≈69% (118 de 170; Motor v2 ≈89% = 97 de 109; anterior 26-oct: ≈64% = 107 de 166 con el Motor en 82%). Detalle previo (26-oct): ≈64% (107 de 166; Motor v2 ≈82% = 86 de 105; antes 102 de 156 con el Motor en 85%; Fase 3 y Fase 5 sin cambios). Anterior (23-oct, cierre de ronda): ≈65% (102 de 156 según status.py; Motor v2 ≈85% con el mayor peso; Fase 3 y Fase 5 sin cambios; V2-05 y CST fuera del denominador).

> [!note] Nota 28-oct-2026 (noche)
> V2-08 y V2-11a/b tienen la spec lista con sus preguntas respondidas (D-439 a D-460); los mockups de Secretaría (D-270) y de pago por transferencia 04b1c están aprobados. No se recalcularon los porcentajes.

**Mergeados 23–26 oct (PRs #308–#314):** #308 V2-18f-b resumen post-baja (D-429) · #309 V2-04c2a-1 reembolsos (D-430) · #310 V2-04c2a-2 · #311 V2-04c2b contracargo/revocación con reembolsos pendientes y reserva del crédito (D-427, D-265, D-262) · #312 front de reembolsos de staff, sección de lista · #313 fix de audit (zod 3→4) · #314 apoyo de reembolsos (vista previa y `RefundRequestRecorder.evaluatePlanFor`). Residuos en [[Deuda técnica y gaps de QA]] #92–#99.

**Mergeados 24–28 oct (PRs #315–#327), sin verificar el detalle fila por fila:** #315 front 'Pedir reembolso' desde la ficha del alumno · #316 V2-14a bandeja de autorizaciones, backend (D-428) · #317 V2-15a-1 vista previa de contracargo y revocación + listado de pagos enriquecido · #318 V2-17b reemisión conserva el descuento de cohorte (D-426 confirmada) · #319 front de la bandeja de autorizaciones · #320 V2-18f-c recuperación del resumen post-baja (D-429) · #321 V2-17a-1 promociones de cohorte en `/discount-definitions` con estado derivado (D-431, D-432, D-433) · #322 apoyo de backend a cancelar cuota y notas de crédito, V2-16a (D-434, D-435) · #323 front de contracargo, reversión y revocación · #324 V2-17a-2 listados, vista previa de otorgamiento y vista del alumno de descuentos (D-434) · #325 V2-09c2 tests de transferencia con fecha de subida y recargos · #326 V2-15a-2 planificador de efectos de la vista previa · #327 tests de zod 4 en alta de alumno e inscripción. Residuos en [[Deuda técnica y gaps de QA]] #100–#107.

**Mergeados 28 oct (PRs #328–#331), sin verificar el detalle fila por fila:** #328 V2-14a-2 tabla Hoy / Nuevo / Diferencia en pedidos de cambio de configuración (12 ámbitos) · #329 front de cancelar cuota, notas de crédito y saldo a favor (sobre el backend de #322) · #330 V2-18f-d recuperación de avisos de cobranza perdidos por un job caído, migración V150 `collection_reminder_run` (D-436, D-437, D-438) · #331 front de descuentos y promociones (staff, legajo y Mis descuentos del alumno). Residuos en [[Deuda técnica y gaps de QA]] #108–#115.

**Mergeados 28 oct tarde (PRs #332–#336), sin verificar el detalle fila por fila:** #332 Q14a E2E Playwright contra backend y front reales (`scripts/system-tests.sh`, solo local) · #333 V2-18g1-b backend de apoyo a Recordatorios de pago (nombres de autor en versiones, impacto global, lista Para contactar con motivo y filtros, `mandatoryChannels` en preferencias, mails que nombran la inscripción y dónde subir el comprobante) · #334 y #336 Q12 matriz de autorización rol × endpoint (376 filas, 2.256 chequeos + 14 filas de propiedad real) · #335 V2-18g1-c front de Recordatorios de pago (configuración en 2 pasos, Para contactar, Mails simulados, matriz de preferencias del alumno), verificado en navegador contra backend real (4 bugs corregidos). Otros: #337 abierto (Fase M3a, reubicación de clases, movimientos 1, 4 y 5; el 3 se difiere a M5 y el 6 va en un PR aparte que amplía la regla ArchUnit de casos de uso); #117 (Prometheus y Grafana, Épica 17) pasado a borrador a pedido de Gabriel (Grafana no se usa por ahora). Residuos en [[Deuda técnica y gaps de QA]] #116–#127.

**Mergeados 28 oct noche (PRs #337–#352 salvo los abiertos):** #337 refactor(modulith): Fase M3a reubicacion de clases (movimientos 1, 4 y 5) · #338 feat(billing-front): pulido movil de recordatorios de pago (V2-18g1-d) · #339 test(billing): V2-04c1c endurecimiento de pagos (jqwik, carreras reales, reintento de aviso) · #340 feat(billing-front): stock de morosidad por antigüedad en el Financiero (V2-19b-2a + 19d2b-Cobranza) · #341 fix(test): OwnershipFixtures importa Institution desde identity · #342 test(load): pruebas de carga HTTP con k6 (Q15a: C2, C4 y roster) · #343 docs(architecture): README de regeneración de docs/architecture · #344 docs(architecture): regenerar diagramas Modulith · #345 feat(billing): panel de avisos de cobranza en el Financiero (V2-19e) · #346 feat(billing): circuito de precios del administrativo (V2-06c1) · #347 feat(billing): estado de cobranza de la inscripción en paralelo al legado (V2-09d1) · #348 V2-04b1c-1: front del pago por transferencia del alumno (pasos 2 y 3) · #349 feat(billing): V2-08a elegibilidad y presupuesto del pago anual a demanda · #350 fix(billing): CORS con Idempotency-Key y listado propio de comprobantes completo (V2-04b1c-0) · #352 fix(billing): estado de cobranza no se desfasa por baja fallida ni por meses saltados (V2-09d1b).

**Mergeados 30–31 oct (PRs #398–#430), sin verificar el detalle fila por fila:** Fase 3: #398 ADR 0002 y docs · #399 y siguientes reglas ArchUnit R2–R7/R10 congeladas · academicstructure.api (Finders) con attendance, evaluation, announcement y enrollment migrados · enrollment.api con attendance, announcement, evaluation, graduation y academicrecord migrados (#414, #416, #417) · identity.api: StudentOnboarding #415, finders #421 y #423 · announcement→evaluation.api #418 (con ajuste de R7 para package-info) · evaluation→attendance.api #419 · academicrecord→attendance.api #422 y →evaluation.api con serializador de Grade #424 · interfaces R7 de academicstructure #426 y de enrollment #427 (especialistas o *Port) · baseline Modulith de 1.150 a ~770 en la última medición; ciclos 36 → 28; quedan billing (~316 violaciones, pausado) y otras R7 de billing. Motor v2: #425 V2-11b-4a-1 (borradores en modo REVIEW, V162, resolvedor fuerza DIRECT, D-512 a D-516), #430 V2-11b-4a-2 (GET de draft-invoices con SignedPercentage), #429 V2-08d pago anual (vencimiento, D-168, V163 revocación con actor de proceso; D-155/D-158/D-168 parciales hasta 08c-pago), #420 fix de test intermitente EnrollmentPaymentStandingIT. Épica 22: #428 fase 22.0.

**Mergeados 29 oct (PRs #353–#374):**

- #353 feat(billing): V2-04b1c-3 carga de comprobante por Secretaría en nombre del alumno
- #354 feat(billing): V2-04b1c-2a POST /me/course-enrollments exige el comprobante completo (D-471)
- #355 V2-04b1c-2b: front del comprobante en el wizard de curso y pendientes de ux-advisor
- #356 feat(billing): V2-11a-2 pasos de la noche: foto, cumplimiento, cierre de ciclo e imputacion
- #357 feat(billing): V2-08b1 pedido del pago anual a demanda
- #358 V2-19b-2: panel payment-standing-changes (M10) del tablero mensual
- #359 feat(billing): descarte del pedido de pago anual (V2-08b2, D-443)
- #360 V2-11a-3 Chequeo de consistencia de cuentas
- #361 test(billing): matar sobrevivientes de PIT para volver sobre el umbral de 90%
- #362 feat(billing): cupo, carrera y ventana en la promoción de pago anual (V2-08b3)
- #363 test(billing): V2-11a-3b tests de consistencia de cuentas y umbral D-489
- #364 feat(billing): V2-19c panel nightly-health del tablero mensual
- #365 feat(billing): V2-11a-4 continuidad entre pasos, vigia y alertas del pipeline nocturno
- #366 feat(billing): V2-08c lecturas del pedido de pago anual y tests b07, b11, b12, D-443
- #367 V2-11a-F: pantalla Procesos nocturnos (Corridas de facturación)
- #368 V2-11a-5: avisos de cobranza como paso de la noche
- #369 test(front): validar los mocks de MSW contra el contrato OpenAPI (Q13b, corte 1)
- #370 V2-08c-b: el camino viejo del pago anual de carrera responde 'use el endpoint del pedido' y retiro de D-191
- #371 Cerrar PUT /payment-config al director y auditar cambios
- #372 feat(billing): V2-11b-1 corrida mensual del dia 1 (emision DIRECT)
- #373 test(front): validar contra el contrato los handlers de server.use (Q13b, corte 2)
- #374 fix(contract): Money.amount string y nulabilidad en respuestas (rotura acotada)

**Abiertos (29 oct):** #117 (borrador Prometheus)

**Abiertos (28 oct noche):** #351 (V2-11a-1), #353 (V2-04b1c-3), #354 (V2-04b1c-2a, no mergear hasta el front 04b1c-2b), #117 (draft Prometheus).

**CI (22-23 oct):** PRs de reducción de tiempos #269 a #278, #280, #284 y #289 (plan en [[Plan de reducción del tiempo de CI (22-oct)]]); el push a develop pasó de ~18 min a < 1 min con dedupe (no se vuelve a correr lo ya verificado en el PR).

**Fuera de fase (chips y transversales mergeados):** #163 CI más rápida, #168/#171/#179 tests intermitentes, #170 reglas académicas, #173 reloj, #176/#182 docs de tests, #178 DNI en `PUT /me`, #181 pasarela desactivada, #183/#184/#187 recorte de CI y PIT local. #188 tipo de documento (D-233). #200 CI corre *IT y *Properties (10-oct). #204 reloj de tests (I-16 intermitente, 11-oct). #209 pool Hikari, #210 overflow de notificaciones, #211 aislamiento de BD por clase de IT, #212 CI en shards (12-oct).

## 7. Funcionalidades disponibles hoy

> [!info] Cómo se armó (26-oct)
> Recorridos usables de punta a punta según los PRs mergeados informados por el orquestador (actualizado 28-oct); no se probaron de nuevo (sin verificar contra la app corriendo, ni en modo oscuro/móvil).

- **Alumno:** ve sus cuotas y paga online o por transferencia (con comprobante).
- **Staff:** aprueba o rechaza comprobantes de transferencia.
- **Staff:** registra pagos en efectivo.
- **Dirección y staff:** tablero financiero con selector de mes.
- **Notificaciones** in-app.
- **Staff:** reembolsos: pedir (desde la ficha del alumno, #315), ver y completar o marcar como fallido (sección de lista, #312).
- **Director:** bandeja de autorizaciones (#319, sobre el backend de #316).
- **Staff:** contracargo, reversión y revocación de aprobación con vista previa de efectos (#323, sobre #317 y #326).
- **Staff:** cancelar una cuota, anular un recargo o emitir una nota de crédito desde el detalle de la cuota, con vista previa real; el director ejecuta directo y el administrativo queda pendiente de autorización (#329, sobre #322).
- **Alumno:** ve su saldo a favor en Pagos y la página Mis notas de crédito (#329).
- **Director:** en la bandeja de autorizaciones ve la tabla Hoy / Nuevo / Diferencia de los pedidos de cambio de configuración (#328).
- **Administrativo y director, descuentos y promociones (#331):** ven el catálogo (becas, pago anual y promociones de cohorte); crean (director, directo) o proponen (administrativo, pasa por autorización del director) y cierran o proponen el cierre de definiciones y promociones; otorgan y revocan descuentos desde el legajo con vista previa; auditan los descuentos otorgados (listado global) y el reporte de beneficios perdidos.
- **Alumno:** Mis descuentos dentro de Pagos, sin motivos internos (#331).
- **Administrativo y director, Recordatorios de pago (#335, sobre #333):** configuración en 2 pasos, lista Para contactar, Mails simulados e impacto de cambios (verificado en navegador contra backend real solo en parte; ver Deuda #122).
- **Alumno:** matriz de preferencias de avisos (#335).
- **Red de seguridad (solo local/CI, no es una pantalla):** matriz de autorización rol × endpoint (#334, #336) y E2E con Playwright (`scripts/system-tests.sh`, #332).
- **Sin front todavía:** los avisos de cobranza recuperados (#330) son del job, sin pantalla propia.
- **Alumno, egreso (H1, 31-oct):** puede solicitar el egreso de su carrera y seguir su estado (#450 front, #443 backend).
- **Staff, justificaciones de inasistencia (H2, 31-oct):** bandeja para aprobar o rechazar con motivo, con aviso al alumno (#451 front, #445 backend).

Mergeados del 1 al 2-nov (#452 a #468):

- **Alumno, Mis cursos (H5):** progreso por curso en GET /me/course-enrollments (#452 backend) y pantalla Mis cursos (#455 front).
- **Alumno, inscripción a materias:** vuelve a mostrar las comisiones abiertas (#466, falta de `subjectId` en `useMateriasDelPlan.js`).
- **Director y administrativo, Períodos lectivos (H3):** gestión con catálogo de tipos (#457).
- **Seed demo educativo (E0):** carrera, ciclo, comisiones, alumnos y curso con progreso (#456), con el período creado con tipo ANNUAL (#458).
- **Bandeja de justificaciones (H2) y egreso (H1):** correcciones de la QA visual (#459) y E2E de justificación con rechazo, reenvío y aprobación (#460).
- **Doble reserva de aulas:** corregida al aprobar modificaciones de comisión (#462) y al crear por ciclo (#464).
- **Cobertura de tests:** casos de uso débiles (#462) y servicios sin cubrir (#464), más las olas E2 y E3 de E2E con fix de exit en `system-tests.sh` (#465).
- **Plataforma, billing:** vista previa del apagado y salida de FULL con confirmación (#461); guarda de módulo en 42 controllers de billing (#463); jobs y listeners solo en FULL (#467); webhook de Mercado Pago que guarda el evento crudo con billing apagado o en espejo, V169 (#468).
- **Correcciones de tests:** tests de asistencia del alumno con el campo de rechazo (#453) y contrato OpenAPI con campos nullable (#454).

Sigue: merge de #469 (API para fijar `maxAbsencePercent` de comisión, abierto con CI verde); probar la inscripción con backend real y activar el `test.fixme` de `enrollment.spec.js`; ola 3A de billing (lecturas MIRROR, escrituras FULL); H11 (primer Director desde la consola de Plataforma, V170); mockups de carga de notas del docente, roster de preceptor y administrativo, y pestañas Académico y Evaluación del legajo.

## 8. Backend sin pantalla

Funciona en la API pero todavía no tiene front (pendientes de V2-14/15/16 salvo aclaración; mockups aprobados el 25-oct):

- Avisos de cobranza: resúmenes y avisos recuperados (la configuración, Para contactar y Mails simulados ya tienen front desde #335).
- Precios, períodos y plan de pago.
- Períodos lectivos (H3, 31-oct): backend en PR #449, sin front.
- Mis cursos del alumno (H5, 31-oct): backend #448 mergeado y progressPercent en PR #452; front en PR #455.

## 6. Presupuesto de tokens (análisis 9-oct-2026)

| Tramo | Real | Estimado | Desvío |
|---|---|---|---|
| Fase 1 (14 paquetes con dato) | ~3,0M | ~3,8M | 80% (presupuestos iniciales holgados; mediana por paquete 86%) |
| Motor v2 cerrado, sin V2-02d1 (V2-00a…01b, 02d2) | ~2,4M | ~1,75M | 139% |
| V2-02d1 (corte) | ~1,6M | 300k | 533% (4 rondas, 6 agentes) |
| V2-03a y V2-06a2 (en curso) | ~0,93M y contando | 520k | ~180–210% |
| Revisiones independientes (no presupuestadas) | ~1,7M | 0 | — |

Sin dato: V2-02a/b/c, V2-06a, V2-10 (los agentes no reportaron consumo). Proyección del v2 pendiente (~5,25M estimados): 7,3M a ×1,4; 10,3M a ×2.

Causas (con evidencia): decisiones de negocio descubiertas en la revisión y no en la spec (D-227…D-234, 8 en dos días); rondas de corrección que relanzan agentes nuevos que releen todo; paquetes demasiado grandes (V2-02d1); corridas completas fallidas por carga de la máquina (load ~90); revisiones Opus fuera del presupuesto.

### Fase 5 · Calidad transversal (paquetes sueltos, cada uno con su condición)

| | Paquete | Estado | Condición |
|---|---|---|---|
| ✅ | Q7 Observabilidad por use case | Mergeado #142 (109k / 250k, Sonnet alto) | — |
| ✅ | Q2 Consultas sin N+1 | Mergeado #146 (115k / 150k, Sonnet medio) | — |
| ⏳ | Q9 Asistencia mínima por carrera | Espera 18.5 | — |
| ⏳ | Q1 Pasarela de pago (+ USD) | Espera la Fase 3 (M5 de billing) | Falta elegir la pasarela de USD |
| ⏳ | Q3, Q5, Q6, Q8 | Esperan pasos de la Fase 3 | Ver [[Plan de implementación - Calidad transversal]] |
| ⏳ | Q4 Preferencias de notificación | Con la Épica 5, fase 2 | — |
| ⏳ | Q10 Escalado horizontal | Cuando haya más de una instancia | — |

---

## Historia

> [!abstract]- Historia: Fase 1 mergeada, agentes terminados y registro de eventos
>
> ### Fase 1 · Base compartida (mergeada; las notas están en `Plan de implementación/Archivo/`)
>
> | | Paquete | Estado | PR | Modelo y esfuerzo | Tokens (real / presupuesto) |
> |---|---|---|---|---|---|
> | ✅ | 18.1 Value Objects | Mergeado | #141 | Opus alto | 203k / 800k |
> | ✅ | 18.2 Jerarquía de excepciones | Mergeado | #140 | Sonnet alto | 142k / 400k |
> | ✅ | 18.8 Jobs, logs e índices | Mergeado | #136 | Sonnet alto | 154k / 150k |
> | ✅ | 18.4 Billing con Money | Mergeado | #145 | Sonnet medio | ~500k / 300k (escalado) |
> | ✅ | 18.6 Notas como Grade | Mergeado | #144 | Sonnet medio | 180k / 225k |
> | ✅ | 18.3 Limpieza de paquetes raíz | Mergeado | #150 | Sonnet medio | ~113k / 150k |
> | ✅ | 18.7 Email normalizado | Mergeado | #143 | Sonnet medio | 124k / 130k |
> | ✅ | 18.10 Emisión mensual de cuotas | Mergeado | #148 | Sonnet medio | ~410k / 300k |
> | ✅ | 18.5 Precios, asistencia, períodos | Mergeado | #147 | Sonnet medio | ~250k / 200k |
> | ✅ | 18.12a Reloj inyectable | Mergeado | #151 | Sonnet medio | ~145k / 200k |
> | ✅ | 18.11 Matrícula como requisito + planificador de cargos | Mergeado | #152 | Sonnet medio | ~1,3M |
> | ✅ | 18.13a Emisor único de cargos + policies base | Mergeado | #154 | Sonnet medio | ~500k / 400k (1 devolución) |
> | ❌ | 18.13b Máquina de estados de Invoice | Descartada: la reemplaza el Motor v2 (F8/F9 → V2-00b) | — | — | ~110k / 450k (sin código) |
> | ➡️ | 18.12b Simulación temporal | Absorbida por V2-12 (simulación temporal sobre v2) | — | — | — |
> | ✅ | 18.9 Reglas de arquitectura | Mergeado | #153 | Sonnet medio | ~95k / 150k |
>
> ### Agentes terminados
>
> | | Paquete | PR | Tokens (real / presupuesto) | Devoluciones | Duración |
> |:-:|---|---|---|:-:|---|
> | ✅ | **18.13a** Emisor único de cargos | #154 | ~500k / 400k → 560k | 1 | ~4 h |
> | ✅ | **18.11** Planificador de cargos + matrícula requisito | #152 | ~1,3M (autorizado por Gabriel) | 1 + 2 vueltas de cierre | ~9 h |
> | ✅ | **18.9** Reglas de arquitectura | #153 | ~95k / 150k | 0 | 30 min |
> | ✅ | **18.12a** Reloj inyectable | #151 | ~145k / 200k | 0 | 45 min |
> | ✅ | **18.3** Limpieza de paquetes raíz | #150 | ~113k / 150k | 0 | 1 h |
> | ✅ | **18.5** Precios, asistencia y períodos | #147 | ~250k / 200k | 0 | 2 h |
> | ✅ | **18.10** Emisión mensual de cuotas | #148 | ~410k / 300k | 1 | 3 h |
> | ✅ | **18.4** Billing con Money | #145 | ~500k / 300k | 1 | 2 h 50 min |
> | ✅ | **Q2** Consultas sin N+1 | #146 | 115k / 150k | 0 | 40 min |
> | ✅ | **18.6** Notas como Grade | #144 | 180k / 225k | 1 | 57 min |
> | ✅ | **18.7** Email normalizado | #143 | 124k / 130k | 1 | 72 min |
> | ✅ | **18.8** Jobs, logs e índices | #136 | 154k / 150k | 0 | 13 min |
> | ✅ | **18.2** Excepciones | #140 | 142k / 400k | 0 | 32 min |
> | ✅ | **18.1** Value Objects | #141 | 203k / 800k | 0 | 49 min |
> | ✅ | **Q7** Observabilidad | #142 | 109k / 250k | 0 | 34 min |
>
> ### Registro de eventos (más recientes arriba)
>
>
> | Hora | Paquete | Evento |
> |---|---|---|
> | 30-oct-2026 | V2-11b-6, M3b-1a..1e, V2-09d (sub-PRs) | ✅ Mergeados #382 (V2-11b-6 vigía y emisión manual; +1 al Motor v2, 104 de 111), #385 (M3b-1a, movimiento 6 de M3), #386–#389 (M3b-1b..1e, 16 eventos, movimiento 7). M3b no se cuenta completo: movimientos 6 y 7 hechos; 8-12 pendientes (M3b-2). V2-09d: #347 y #352 (28-oct noche), #377, #381 y #383 (30-oct) son sub-PRs sin cerrar el paquete; no se cuentan. #384 es registro del repo, no paquete. Sin verificar: merges del 29-oct (#353–#374) y de la noche del 28 (#337–#352) no están en el 103 de §5. |
> | 28-oct-2026 (noche) | Decisiones, V2-08, V2-11 | Gabriel respondió Q8-1 a Q8-10 (V2-08) y Q11-1 a Q11-10 con DT-11-1 a DT-11-10 (V2-11), aprobó los mockups de Secretaría (D-270) y de pago por transferencia 04b1c, autorizó la rotura de contrato Q4 y definió la suspensión por mora (Q9-1). Registradas D-439 a D-476; specs V2-08 y V2-11 actualizadas; V2-08 y V2-11a/b quedan con spec lista |
> | 28-oct-2026 (tarde) | Q14a, Q12, V2-18g1-b, V2-18g1-c | ✅ Mergeados #332 (E2E Playwright), #333 (backend de apoyo a Recordatorios de pago), #334 y #336 (matriz de autorización) y #335 (front de Recordatorios de pago). #337 abierto (M3a); #117 a borrador. Motor v2 ≈93% (103 de 111), Fase 5 5 de 18 y total ≈73% (126 de 172), estimados y sin verificar. Residuos en la Deuda técnica #116–#127. |
> | 28-oct-2026 | V2-14a-2, V2-16a, V2-17a, V2-18f-d | ✅ Mergeados #328 (tabla Hoy/Nuevo/Diferencia), #329 (front de cancelar cuota y notas de crédito), #330 (recuperación de avisos de vencimiento, V150, D-436…D-438) y #331 (front de descuentos y promociones). Motor v2 ≈92% (101 de 110) y total ≈71% (122 de 171), estimados y sin verificar. Residuos en la Deuda técnica #108–#115. |
> | 12-oct | V2-05 | Spec rediseñada: [[Fase V2-05 - Pasarela multi-proveedor y pago único de cursos]] (D-361…D-364): 11 paquetes de ≤100k, ~870k; vuelve al conteo del avance (ya no está pausada); 10 preguntas abiertas para la DoR. V2-17 sigue pausada (pasa a ser un adaptador más) |
> | 10-oct | V2-18, V2-19 | Specs escritas tras el cuestionario r3: [[Fase V2-18 - Avisos de cobranza]] (9 paquetes, ~1,37M) y [[Fase V2-19 - Tablero mensual de facturación]] (6 paquetes, ~765k). Registro: D-333…D-358 (D-337 y D-352 a confirmar; D-353 y D-354 derivadas), bitácora B-272. La Épica 8 F4 (dashboard del director) queda absorbida por V2-19. Avance del Motor v2 recalculado sobre 63 paquetes |
> | 10-oct | Q11 | ✅ #195 auditoría de dependencias (perfil Maven dependency-check + npm audit, solo local). Hallazgos: 201 CVE backend (16 artefactos CVSS≥7, máx 9.8, casi todo Spring Boot 3.5.7) y 24 vulnerabilidades front (1 crítica, transitivas de shadcn). Deuda #42. Lanzado Q11b (subir Spring Boot 3.5.x, shadcn a devDependencies, npm audit fix) |
> | 10-oct | V2-09a | ✅ #193 vencimiento con la regla vigente al vencer (sin migración). Revisión: sin defectos funcionales; ronda menor (a04 contra Postgres, ShedLock, omitidas → PARTIAL_FAILURE, 10 filas de mora al registro del repo). ~430k tokens (240% del presupuesto: espera de slot de CI). Lanzados V2-00d1 y V2-09b. Registro maestro: D-309…D-327 (ronda 2) |
> | 10-oct | V2-03b1 | ✅ #190 notas de crédito v2 (V103) tras 2 rondas: revisión independiente con 1 bloqueante (NC por el total dejaba la factura PAID → ahora se rechaza hasta la cancelación de 03b2), 3 mayores (justificación >440 chars, imputación tras NC, guarda de V103) y 7 menores. Actions verde. La base demo necesita resembrado (V103 aborta a propósito con credit_application viejas). Orden siguiente: #194 → #191 → #193 → #192 |
> | 9-oct 22:00 | Paralelización | Repo pasado a **público** (escaneo de historial sin secretos reales) → Actions gratis, a verificar en el próximo PR. Lanzados en paralelo a los 4 en curso: tablas de tests de 03b2/c1/c2, 04a2/b1/b2, 06b2/07a/07b/09b (Opus); brief UX de Backoffice de precios + corrección de Configuración y descuentos (D-238); sync del registro del repo hasta D-308 (Haiku); Q13a y Q11 (solo local, sin secret NVD en el repo); decisión V2-00d (Opus). M3a diferido: reubica clases que tocan los paquetes de billing en vuelo |
> | 9-oct | V2-07, V2-09 | Specs escritas: [[Fase V2-07 - Descuentos y promociones]] (07a, 07b, 07c1, 07c2; ~680k + ~450k revisión; Q7-1…Q7-6) y [[Fase V2-09 - Mora]] (09a…09e; ~800k + ~300k revisión; Q9-1, Q9-2). V2-09 depende además de V2-04b2 (09c) y V2-03c (09e); V2-07 de V2-06b1 y, para 07c2, V2-03b2 |
> | 9-oct | Definition of Ready | DoR respondida: D-236…D-295 (D-236–D-244 de fondo, D-245–D-294 de las respuestas, D-295 cuál promoción gana) y bitácora B-240…B-268. Reemplazadas: D-046 y D-078; parcialmente D-061 (tope), D-074 (becas), D-141/D-203/D-205 (pago anual), D-165 (ejemplo), D-190 (master) y D-210 (tope). V2-07d (beca retroactiva) desaparece por D-238. V2-06b suma el descuento de marketing en el precio (D-240) |
> | 9-oct 21:40 | Varios | DoR respondida: D-236…D-308 en el registro. Specs V2-07 y V2-09 escritas. En curso: V2-03b1 (bug de concurrencia encontrado; Gabriel autorizó cerrarla), V2-04a1, V2-06b1 (+40k), V2-09a. Investigaciones: tratamiento fiscal (Argentina) y combinación de promociones |
> | 9-oct | V2-03a | ✅ #189 imputación y saldo a favor (D-235). Deuda: pedir de nuevo un curso tras comprobante rechazado tira DuplicateChargeException (preexistente) → V2-03b2 (liberación de clave). Lección: nunca renombrar una migración ya mergeada |
> | 9-oct | Varios | ✅ #186 V2-06a2 (configuración versionada + D-234) con CI local. #189 V2-03a abierto, en revisión. 97 ramas remotas mergeadas borradas (lista con SHAs en `Ramas borradas 2026-10-09.txt`). Commits nuevos con email noreply |
> | 9-oct 18:00 | CI | ⚠️ GitHub Actions sin minutos (spending limit). Gabriel: se mergea con CI local completa mientras tanto. ✅ #188 D-233 tipo de documento con CI local (2044 tests, PIT 91%, front 448) |
> | 9-oct | Definition of Ready | 4 revisiones de spec (V2-03b/c, V2-04, V2-06b/c, V2-07/09): 57 preguntas + 35 contradicciones en https://claude.ai/artifact/7vdSziEt4h9aD6mskagqag |
> | 9-oct | V2-02d2 | ✅ #185 (DTO nuevo de factura, modal de cobro sin parciales, UX diferida). ✅ #187 check de PIT acotado a targetClasses. D-233 (documentos extranjeros) registrada. V2-03a y V2-06a2 pasaron el tope; Gabriel autorizó cerrarlas |
> | 9-oct 09:20 | V2-02d1 | ✅ #180 mergeado (c6398d2b). Lanzadas en paralelo V2-03a, V2-06a2 y V2-02d2 |
> | 9-oct | #180 | 3.ª revisión: sin bloqueantes en el camino del dinero (4 tests propios). D-231 (inscripción async, aclara D-183) y D-232 (pagó → se inscribe; aviso a Secretaría si falla técnico > 1 h). 4.ª ronda lanzada. Hallazgo de proceso: PIT no mide servicios de pago → nuevo paquete V2-00d |
> | 8-oct | CI | ✅ #183 recorte de Actions y ✅ #184 PIT solo local + `docs/testing/local-test-log.md` obligatorio para cambios de billing |
> | 8-oct | Varios | ✅ #181 pasarela desactivada (D-226). D-227…D-230 registradas. #180: 2.ª revisión con 1 bloqueante (MP no podía pagar la matrícula de ingreso) y 3 importantes; 3.ª ronda lanzada con los críticos UX. Spec de fase de calidad (Playwright, OpenAPI, carga) en redacción. PR #182 criterio de tests |
> | 8-oct | V2-02d1 | PR #180: CI local verde (2008 tests, Karate 207, PIT 91%, front 349). 5 bugs de producción encontrados por los tests y corregidos. Code review independiente lanzada |
> | 8-oct | Decisión | D-226: pasarela desactivada; la pantalla de pago online muestra "todavía no disponible". V2-05 y V2-17 pausadas; V2-11a ya no depende de V2-05 |
> | 8-oct | Chip flaky | ✅ #179: timeout de 20 s para el flujo de registro (fallaba 1 de 3 en suite completa por CPU saturada) |
> | 8-oct | Chip DNI | ✅ #178: `PUT /me` reportaba email repetido como DNI y un DNI en blanco borraba el guardado |
> | 8-oct 10:20 | V2-02d1, chips | Relanzada V2-02d1 (agente 3) + chips DNI y test intermitente. D-225 registrada (administrativo retira su propuesta sin decidir) |
> | 8-oct 08:55 | Reinicio | Gabriel reinició la PC: semáforo recreado (con TTL), Docker y keep-awake de nuevo |
> | 8-oct 00:06 | Docs | ✅ #176 mapa de herramientas de test en `docs/context/testing.md` |
> | 7-oct 23:30 | V2-02c | ✅ #177 tras code review (5 bugs, V95) |
> | 7-oct 22:36 | V2-10 | ✅ #175 |
> | 7-oct 22:23 | V2-06a | ✅ #174 |
> | 7-oct 21:37 | V2-02b | ✅ #172 |
> | 7-oct 21:30 | Reloj | ✅ #173 reloj inyectable en identidad y asistencia |
> | 7-oct 20:46 | Flaky | ✅ #171 4 tests de auditoría endurecidos |
> | 7-oct 19:33 | V2-02a | ✅ #169 (incluye fix de re-stub del spy del pipeline) |
> | 7-oct 18:28 | Académico | ✅ #170 reglas de asistencia y mesas (5 hallazgos; corrección de final existente permitida) |
> | 7-oct 17:02 | Flaky | ✅ #168 dedupe sin conteos globales de `event_publication` |
> | 7-oct 16:15 | M2.P3+P4 | ✅ #167. Incidente: se mergeó con CI roja por parseo de texto; regla nueva: verificar cada check con `gh pr checks --json` |
> | 7-oct 15:30 | V2-01b | ✅ Mergeado #164: queda cerrada la V2-01. Lanzadas V2-02a y M2.P3+P4 |
> | 7-oct 15:00 | V2-00c2 | ✅ Mergeado #166: V2-00 completa |
> | 7-oct 14:30 | Diseño | Specs V2-03/04/06 listas; Price como objeto versionado; mockups V2-15/16 aprobados; registro hasta D-224 |
> | 7-oct 14:20 | M2.P1 / CI | ✅ #165 (30 tests de acceso; hallazgo: usuario puede cambiar su DNI, chip aparte) y ✅ #163 (suite -34%: 20→13 min) |
> | 7-oct 13:05 | V2-01a | ✅ Mergeado #160 tras code review independiente (2 bugs importantes corregidos) |
> | 7-oct 12:30 | V2-00c1, F1b | ✅ #162 y ✅ #161 |
> | 7-oct 11:40 | V2-00b | ✅ Mergeado #159 tras QA endpoint por endpoint (25 casos) |
> | 7-oct 10:40 | Semáforo | Slot stale 1,5 h (wrapper muerto); se agrega TTL de 1 h con liberación automática |
> | 7-oct 09:10 | M0 | ✅ Mergeado #158 (Modulith 1.4.13, inversión de dependencia D-185 documentada) |
> | 7-oct 08:05 | Incidente | La Mac durmió 02:20–08:05 con la CI de V2-00b en pausa; se activa keep-awake |
> | 7-oct 01:30 | F1 | ✅ Mergeado #157 (parte 1) |
> | 7-oct 01:05 | V2-01a, M0, F1 | Lanzadas en paralelo (worktree propio obligatorio, regla nueva del protocolo) |
> | 7-oct 01:00 | V2-00a | ✅ Mergeado #156 (fbfbebf). Devuelta 1 vez: el job de PIT se apagaba solo en PRs; ahora falla cerrado |
> | 7-oct 00:40 | F0 | ✅ Mergeado #155 (equivalencia de ruteo verificada: 85 rutas, 609 combinaciones rol×ruta). Incidente: usó el worktree del orquestador |
> | 7-oct 00:20 | Diseño | Specs V2-01, V2-02, V2-10 listas; mockup Cuenta corriente aprobado; Q13–Q25 y Modulith respondidas (registro hasta D-200); Obsidian depurado (17 notas a Archivo) |
> | 7-oct 00:30 | V2-00a | Programando: registro migrado al repo (177 filas), 97 @Tag aplicados. ~110k/250k |
> | 6-oct 23:50 | V2-00a | Lanzada. Specs V2-00 + Estrategia de pruebas + Arquitectura y patrones aprobadas (D-171…D-177) |
> | 6-oct | v2 | Gabriel respondió todas las preguntas de negocio (P1–P22, N1–N29, contradicciones). Registro de decisiones D-001…D-170 + bitácora. Cuenta corriente por persona, sin pagos parciales, sin condonación, pipeline de 4 etapas |
> | 4-oct 18:00 | 18.13b | Pausada y luego descartada: investigación (open source, SaaS, auditoría) → Propuesta Motor de facturación v2 |
> | 4-oct 15:05 | 18.13a | ✅ Mergeado #154 |
> | 15:10 | 18.13b | Lanzada (máquina de estados de Invoice, Q4–Q12, freeze de config, mora, test del gate, repitente). Presupuesto 450k |
> | 15:05 | 18.13a | ✅ Mergeado #154 tras devolución (Q9 unificado en todos los caminos, T12, repitente → 18.13b). ~500k tokens |
> | 14:30 | 18.13c | Propuesta a Gabriel: registro de emisión por alumno, reintentos de fallidos, secuencia nocturna ordenada (vencimientos → mora → cierre → emisión). Pendiente de aprobación |
> | 11:00 | 18.13 | Spec escrita en 3 fases (18.13a/b, 18.14a/b, 18.15). Gabriel cerró Q1–Q12 |
> | 10:00 | 18.11 | ✅ Mergeado #152 tras devolución, cierre final y fix de CORS/permisos probado en navegador. Auditoría de blindaje: 9 de 38 reglas blindadas por patrón, 15 por if suelto |
> | 05:00 | 18.9 | ✅ Mergeado #153 |
> | 04:40 | 18.11 | PR #152 devuelto (B1-B4 + decisiones de Gabriel sobre suspensión, pausa, UPFRONT, becas, admisión, anticipación y mesas). Gabriel autorizó agente nuevo con 220k |
> | 03:20 | 18.11 | Lanzada sola, con todas las respuestas de Gabriel |
> | 03:18 | 18.12a | ✅ Mergeado #151 |
> | 02:30 | 18.12a | Lanzada sola |
> | 02:28 | 18.3 | ✅ Mergeado #150; Gabriel aprobó borrar 4 entidades sin uso y sus tablas vacías (V85) |
> | 01:40 | 18.3 | Lanzada sola |
> | 01:38 | — | ✅ Mergeados #147 (18.5) y #149 (facturación, fuera de la épica) |
> | 01:10 | 18.10 | ✅ Mergeado #148 (1 devolución). Modelo de cobro definido con Gabriel: año lectivo de la carrera; job días 1-5 + emisión al inscribir |
> | 00:20 | 18.5 | PR #147 aprobado: V83 verificada sobre datos reales y API de riesgo probada. Merge en espera de 18.10 |
> | 23:50 | 18.10 | Gabriel: una matrícula anual + cuotas mensuales; mes de reinscripción por cohorte (febrero por defecto) |
> | 23:25 | 18.10, 18.5 | Lanzados en paralelo (V82 y V83). 18.3 queda para el final, sola |
> | 23:22 | 18.4 | ✅ Mergeado #145 tras 1 devolución y un conflicto semántico con Q2 resuelto por el orquestador. ~500k tokens (167%), escalado a Gabriel |
> | 23:05 | Q2 | ✅ Mergeado #146 (0 devoluciones) |
> | 22:55 | 18.4 | PR #145 probado en el navegador (tablero financiero y registro de pago OK sobre copia de la demo) y devuelto con 6 observaciones del revisor |
> | 22:50 | Q2 | PR #146 revisado: consultas equivalentes a las anteriores; espera CI |
> | 22:27 | 18.6 | ✅ Mergeado #144 (1 devolución). develop en `0e21ab8`. Nada más se puede lanzar hasta que se mergee 18.4 |
> | 21:55 | Q2 | Lanzado en el lugar de 18.7 |
> | 21:54 | 18.7 | ✅ Mergeado #143 (1 devolución). develop en `8dbf29b` |
> | 21:40 | 18.6 | PR #144 devuelto: el esquema pasó a `INVALID_GRADE` y el front mapea `INVALID_EVALUATION_SCHEME`. +25k autorizados |
> | 21:15 | 18.7 | PR #143 devuelto: emails en blanco o inválidos romperían la carga de `Person`. +30k autorizados |
> | 21:00 | 18.6 | Grade migrado (V80), tests focalizados en verde; espera semáforo de CI |
> | 20:55 | 18.4 | Backend compila con Money y moneda por carrera/curso (V81); faltan tests y front |
> | 20:45 | 18.7 | En CI local; migración V79 reservada. 18.6 usa V80 y 18.4 V81 |
> | 20:33 | 18.7 | Lanzado; pool sube a 3. 18.3 espera a 18.4 |
> | 20:28 | 18.4, 18.6 | Lanzados (Sonnet medio), próxima migración V79 |
> | 19:32 | Q7 | ✅ Mergeado #142. develop en `b3a322a` |
> | 19:28 | 18.1 | ✅ Mergeado #141. Quedan listas 18.3, 18.4, 18.6 y 18.7 |
> | 19:25 | 18.10 | Gabriel confirma la interpretación de cursos; matrículas por defecto en febrero y julio |
> | 19:22 | 18.10 | Decisiones de Gabriel: sin cuota si solo debe finales; nota de crédito por pago anual con egreso temprano; meses de matrícula por cohorte; cursos en el mismo job |
> | 19:22 | 18.1 | Pasó las excepciones de VO a `BadRequestException` |
> | 19:16 | 18.10 | Fase nueva: ninguna cuota mensual se emite en producción |
> | 19:12 | 18.2 | ✅ Mergeado #140 |
> | 19:09 | — | Roadmap mergeó #137, #138 y #139 |
> | 18:59 | — | Ahorro de tokens: ventana de 5 h al 80%; cola pasada a Sonnet con esfuerzo medio |
> | 18:56 | — | Aviso de la sesión de documentación: 4 fixes de Roadmap sobre billing y evaluation |
> | 18:54 | 18.8 | ✅ Mergeado #136. Q7 asignado en su lugar |
> | 18:51 | 18.8 | PR #136 revisado sin observaciones |
> | 18:45 | — | Gabriel: se cobra en USD; la tarjeta convierte a pesos; moneda por carrera o curso |
> | 18:43 | 18.2 | Esperando CI; a revisar: 7 bases en lugar de 4 |
> | 18:42 | 18.1 | Consulta por `Currency`; escalada a Gabriel |
> | 18:39 | 18.1 | 3 decisiones aprobadas (excepciones de VO, `DateTimeRange`, tabla solo de test) |
> | 18:35 | 18.1, 18.2, 18.8 | Ola inicial asignada |
> | 18:35 | — | Roadmap confirma sus ramas mergeadas; próxima migración V78 |
