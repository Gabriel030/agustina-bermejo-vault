# Plan de cierre del motor de facturación

Fecha: 2026-11-05. Investigación de solo lectura contra `origin/develop` (HEAD `1ef893b2`, PR #591) y el vault. El Tablero de ejecución dejó de actualizarse alrededor del 28-oct, así que **el estado de abajo sale del código y de `git log`, no del Tablero**. Lo que no pude comprobar está marcado **(sin verificar)**.

Reglas que atraviesan todo el plan:
- Develop está congelado sin migraciones hasta el release develop→master. Después hay una ventana ordenada de migraciones (V183…V196+, `Plan de ventana de migraciones (post-release)`). El corte de facturación E19-10 CUT-1 va **al final** de esa ventana.
- La facturación queda OFF en las bases migradas. Prenderla es decisión de Gabriel.
- Mercado Pago PR4 va último y solo con aprobación explícita.
- Las decisiones D-xxx del registro (`docs/billing/decision-registry.md`) nunca se contradicen. En el repo llegan hasta D-511 y el vault tiene más. Todo cálculo de plata cita su D-xxx en el test.
- El motor de cuotas exige escenarios de integración con paso del tiempo (Fase 18.12 / V2-12).

## 1. Inventario verificado: qué falta para dar el motor por terminado

Estados: HECHO / PARCIAL / FALTA / SIN VERIFICAR. Migración: "no" o **BLOQUEADO** (hasta la ventana).

### 1.1 Backend

| # | Ítem | Estado real | Origen | Migración |
|---|---|---|---|---|
| B1 | Esquema nuevo, cuenta corriente con lock, imputación, notas de crédito v2, pagos y puerto de pasarelas, configuración versionada, precio versionado, descuentos (V2-01…V2-07) | HECHO: los paquetes `billing.{invoice,account,note,payment,configuration,pricing,discount}` existen y el log tiene PRs mergeados de cada fase | Tablero V2 | no |
| B2 | Pago anual a demanda (V2-08): 08a…08d | PARCIAL: el último PR mergeado es #429 (08d, vencimiento del plazo). No encontré commits de 08e ni 08f (sin verificar si se fusionaron con otro nombre) | Fase V2-08 | no (sin verificar) |
| B3 | Mora: 09a, 09b2 (recargo diario, V110), 09c (pago tardío), 09d (estado de cobranza; #383 `drop-enrollment-payment-status`) | HECHO | Fase V2-09, D-210, D-472…D-475 | no |
| B4 | V2-09e: baja por mora, cursos y bloqueos (`SuspendedEnrollmentWithdrawalStep`) | FALTA: no hay commit ni clase con ese nombre. Hoy el paso se resuelve con `SuspendedEnrollmentClosureService.closeFinishedCycles()` | Fase V2-09, V2-11 (11a-6b) | no |
| B5 | Pipeline nocturno V2-11a (pasos 11a-1…11a-5) | HECHO: están `NightlyBillingRunner`, `BillingRunStepSequence` y los tests `Nightly*IT` | Fase V2-11 | no |
| B6 | 11a-6a (`EnrollmentPaymentStandingStep`) | PARCIAL: la 09d está mergeada pero no verifiqué el paso | V2-11 | no |
| B7 | 11a-6c (paso del pago anual, hoy `NOT_APPLICABLE`) | FALTA y la spec dice "sin spec escrita" | V2-11 | no |
| B8 | Emisión día 1 + reintentos (11b-1, 11b-2, 11b-3, 11b-5, 11b-6) y borradores en modo REVIEW (11b-4a-1, 4a-2, 4b-1 aprobador) | HECHO hasta #436. Falta 11b-4b-2: no hay commits y la spec dice que REVIEW rige al mergear 11b-4b (D-455) | V2-11 | V162 ya existe; 4b-2 sin verificar |
| B9 | V2-12 Simulación temporal + jqwik (7 paquetes 12-1…12-7) | FALTA: no existe `backend/src/test/**/simulation/`. Hay escenarios temporales sueltos que ayudan pero no son la fase: `AllocationTemporalScenariosIT`, `LateFeeYearScenarioIT`, `LateFeePaymentDateTemporalScenarioIT`, `LateFeeRandomScenariosIT`, `NightlyBillingRunnerIT` | Fase V2-12, memoria 18.12 | no (solo tests) |
| B10 | V2-13 Seed demo v2 | FALTA: ningún commit | Fase V2-13 | no |
| B11 | V2-05 pasarela multi-proveedor y pago único de cursos (11 paquetes) | FALTA, y está pausada por D-226 | Fase V2-05 | probable, sin verificar |
| B12 | V2-17 dLocal | Pausada por D-226 | Tablero | — |
| B13 | V2-00d PIT sobre el camino del dinero | PARCIAL: el Tablero lo marca ⬜ con decisión "híbrido"; no revisé el estado actual de PIT | Tablero | no |
| B14 | Reembolso real por vencimiento de lista de espera | FALTA. `CourseWaitlistExpiration` solo llama a `cancelModuleEnrollments` y no toca facturas ni reembolsos | memoria `gaps_facturacion` | no |
| B15 | Mora/`billingStanding` (gap de septiembre) | HECHO: reemplazado por `EnrollmentPaymentStatus`/V2-09. La memoria de gaps está vieja en este punto | memoria | — |
| B16 | `GET /me/billing-overview` y `suspendedSince` (27-B L7 P1) | PARCIAL: `suspendedSince` existe en `EnrollmentPaymentStandingView`. El endpoint `/me/billing-overview` no existe; solo hay el de staff `/{id}/billing-overview` | 27-B | no |
| B17 | Idempotencia de nota de crédito y reembolso (FS-P4b-02) | FALTA en backend. `Idempotency-Key` solo está en `StudentPaymentController`, `BankTransferReceiptSubmissionController`, `AnnualUpfrontRequestController` y los controllers de enrollment | Auditoría P4b | no |
| B18 | Webhook MP: índice único `x_request_id` (SEC-3, V195) | **BLOQUEADO** hasta la ventana (fila 12) | Plan de ventana | sí |
| B19 | Factura electrónica AFIP (Épica 20) | FALTA entera; es un add-on y no está en el cierre del motor, solo se anota | Épica 20, D-100…D-106 | sí |
| B20 | Corte de facturación CUT-1 (tabla `billing_cutover`) | **BLOQUEADO**: va al final de la ventana y depende de Q-A y E19-01 | Épica 19, Plan de ventana | sí |
| B21 | E19-02 medios de pago por instituto (V194) | **BLOQUEADO** hasta la ventana (alimenta E19-03/09) | Plan de ventana | sí |
| B22 | 25-A P3: índice parcial `ix_invoice_overdue_due_date` | **BLOQUEADO**; usar `create index concurrently` | Plan de ventana | sí |
| B23 | Los 13 puntos para el contador (tratamiento fiscal) | FALTA la respuesta; no bloquea mientras facturación esté OFF | Tablero, Investigación fiscal | no |

### 1.2 Frontend (`frontend/src/features/billing/**` y `pages/`)

| # | Ítem | Estado | Origen |
|---|---|---|---|
| F1 | Reembolsos, autorizaciones, contracargo/reversión, notas de crédito, descuentos, avisos, corridas, dashboard, config versionada | HECHO en lo grueso: existen las carpetas `credit-notes`, `refunds`, `authorization`, `payment-reversals`, `discounts`, `reminders`, `runs`, `monthly-run`, `dashboard` | Tablero V2-14/15/16 (conteo exacto sin verificar) |
| F2 | Fronts de precios, períodos y plan de pago; pago anual (V2-08); tablero mensual 19d/e | SIN VERIFICAR: el Tablero §8 los lista como "backend sin pantalla" al 28-oct; no recorrí `pages/` entero | Tablero §8 |
| F3 | Bug AL-08 `useMyOpenInvoices` | FALTA, confirmado: `hooks/useBilling.js:78` hace `result.data ?? []`, pero el backend devuelve un objeto con `.invoices` | 27-B P0 |
| F4 | Gating por módulo | HECHO (#590) | PR #590 |
| F5 | Hallazgos FS-P4a / FS-P4b | Ver sección 3 | Auditorías |
| F6 | Lotes L8-L9 de 27-B (descuentos, corridas, avisos, alumno) | SIN VERIFICAR: no leí esas auditorías | 27-B |

### 1.3 Tests temporales, contrato y docs

| # | Ítem | Estado |
|---|---|---|
| T1 | Harness `simulation/` y escenarios (12-1…12-7) | FALTA (B9) |
| T2 | Invariantes I-01… (`BillingInvariantChecker`) | HECHO; la V2-12 agrega más en 12-1 y 12-6 |
| T3 | Registro de decisiones en el repo con cobertura por test (`BillingDecisionCoverageRulesTest`) | HECHO |
| T4 | Contrato HTTP: congelado desde V2-02d1; el MIRROR/FULL tiene tabla de clasificación de 52 métodos (#487) | HECHO. Hay que revisar el contrato de cada endpoint nuevo (`/me/billing-overview`, borradores) |
| T5 | Docs: `Resumen de facturación` (Obsidian), `policy-catalog.md`, `decision-registry.md` | HECHO. El Tablero de ejecución y la memoria de gaps están **desactualizados** y conviene resincronizarlos antes de lanzar agentes |

## 2. Lo que billing arrastra de modularización y transacciones

Verificado contra `origin/develop`:

| Ítem | Estado | ¿Antes de funcionalidad? |
|---|---|---|
| Almacén R10 (`@Transactional` en casos de uso) | 60 líneas totales, **18 de billing** (11 `dto`, 7 `usecase`). Eran 58 de billing al empezar la 22. Quedan sobre todo en `billing.dto` y `billing.usecase.{cohort,dashboard,invoice,paymentgateway}` | Las del camino del dinero, sí. El resto puede ir intercalado |
| 22.2, 22.3, 22.6 de billing | HECHO (#569, #580, #591) | — |
| "22.3b" y las 5 clases en curso | SIN VERIFICAR: no hay doc "22.3b" en el vault, ni rama `tx-22-3b`, ni PR abierto. Los PR abiertos hoy son solo #561 y #117 | Confirmar con Gabriel qué son |
| 22.10 (varias escrituras atómicas en billing, 6 clases) y 22.13 (locks, MANDATORY, rollback en `billing/usecase/{cohort,invoice}`) | FALTA. Tocan el camino del dinero; exigen un escenario de integración por caso de uso con dos escrituras de dinero (falla a mitad y la cuenta corriente cuadra, chequeo V2-11a-3) | **Sí, antes de la 12-6 y de cualquier flujo nuevo de plata** |
| 22.7 y 22.8 | Son de identity, no de billing. El pedido las mencionaba como "22.7+ de billing" y no lo son | No aplica |
| R4 (controllers sin dependencia de service/repo/usecase de otro módulo) | Regla activa en el almacén congelado; no medí las violaciones propias de billing | Sin verificar |
| `billingV2DoesNotDependOnLegacyBilling` | HECHO: el test existe en `ArchitectureTest.java:410` y cubre `billing.invoice`, `billing.account`, `billing.note` | Extenderlo a `payment`, `discount` y `collections` es barato y va primero |
| "Legacy plano" | Siguen en la raíz de billing `service/` (29 clases), `entity/` (15), `repository/` (9), `usecase/` (67), `dto/` (43). D-173 pide subdominio primero. Mover cuesta mucho y rinde poco al usuario | **No** antes de terminar funcionalidad. Se hace por goteo, solo cuando un paquete toque esas clases |

## 3. Hallazgos abiertos de front de facturación

Los de las auditorías P4a (comprobantes) y P4b (nota de crédito y reembolso). Las líneas son las citadas por la auditoría.

Confirmados abiertos en el código:
- **FS-P4b-01 (Alta), saldo a favor $0 falso.** `credit-notes/CreateCreditNotePage.jsx:100` hace `const { data: creditBalance } = useStudentCreditBalance(studentId)` sin leer `isLoading` ni `isError`. Si falla o tarda, la pantalla muestra "Crédito a favor $0". Es un dato de plata mentiroso.
- **FS-P4b-14 (Media), `parseAmountInput`.** `refunds/refundForm.js:8-17` borra todos los puntos y después cambia la coma: "1.5" se lee como 15 y "80.5" como 805. Con el placeholder "Ej.: 80.000" educa el formato, pero un monto con punto decimal mueve 10 veces más plata. Existe otro `parseAmountInput` en `components/cashAmount.js`: **sin verificar** si se comportan igual.
- **FS-P4b-02 (Alta), idempotencia.** El POST de emitir nota de crédito y el de reembolso no mandan clave. `newIdempotencyKey()` solo existe en `components/cashAmount.js:64`. Un doble clic o un reintento de red puede emitir dos notas o dos reembolsos. Se resuelve en front y en back a la vez (B17).
- **FS-P4b-11 (Alta).** "Registrar reembolso" aprueba directo para el director, sin paso de confirmación (D-216).
- **FS-P4b-12 (Alta).** La pantalla de reembolso nunca nombra al alumno.

Sin re-verificar contra el código (los tomo de la auditoría): FS-P4a-01 (error de la bandeja se muestra como "Sin comprobantes"), FS-P4a-02 (aprobar con un solo clic y sin monto ni nº de operación a la vista), FS-P4a-03 (skeleton infinito), P4a-04…12 y P4b-03…10, 13, 15…20. Los de plata, ordenados: P4a-02, P4a-01, P4b-01, P4b-14, P4b-02, P4b-11.

## 4. Orden propuesto por carriles

Límites: máximo 2 agentes con Maven y 3 de Vitest a la vez, cada paquete ≤100k tokens, sin releer specs ya leídas. Cada paquete entrega algo observable. Todo se mergea con facturación OFF o en MIRROR, así que hoy el cambio no es visible para un usuario real; "observable" significa test en verde y pantalla verificable en la base demo con BILLING en FULL.

### 4.1 Qué se puede empezar YA, sin migración

**Carril F (Vitest, solo front, no depende de nada)**

| Paquete | Contenido | Tamaño |
|---|---|---|
| F-1 | Bug AL-08 (`useMyOpenInvoices`, 27-B P0). Es una línea más el mock del test | ~25k |
| F-2 | Montos: `parseAmountInput` aceptando punto decimal, "Devolver todo" (P4b-17) y tests de borde. Cierra P4b-14 | ~40k |
| F-3 | Nota de crédito: leer `isLoading`/`isError` del saldo (P4b-01), cuota ausente (P4b-03), error crudo (P4b-06), foco y aria (P4b-04/05) | ~60k |
| F-4 | Bandeja de comprobantes: manejo de error (P4a-01), tarjeta con monto, nº de operación, fecha y cuotas, confirmación de "Aprobar" (P4a-02), ModalMotivo (P4a-05) | ~70k |
| F-5 | Reembolso: confirmación antes de mover plata (P4b-11), nombrar al alumno (P4b-12), aria-live (P4b-16) | ~50k |

**Carril M1 (Maven, rápido: transacciones y arquitectura de billing)**

| Paquete | Contenido | Tamaño |
|---|---|---|
| M1-1 | Extender `billingV2DoesNotDependOnLegacyBilling` a `payment`, `discount`, `collections` y aclarar el estado de las "5 clases de 22.3b" con Gabriel | ~30k |
| M1-2 | Bajar R10 en `billing.usecase.{dashboard,invoice,cohort,paymentgateway}` (las 7 líneas de usecase) con un escenario de falla a mitad por caso de uso | ~60k |
| M1-3 | 22.10: varias escrituras atómicas en billing (6 clases) con el chequeo de consistencia de cuentas | ~60k |

**Carril M2 (Maven, funcionalidad)**

| Paquete | Contenido | Tamaño |
|---|---|---|
| M2-1 | Idempotencia de nota de crédito y reembolso en backend (B17) más el consumo en el front (clave por apertura de formulario). Cierra P4b-02 | ~80k |
| M2-2 | `GET /me/billing-overview` (27-B P1) | ~70k |
| M2-3 | V2-08e/f. Verificar primero con git qué falta y escribir la spec de 11a-6c | ~100k |
| M2-4 | V2-09e: baja por mora, cursos y bloqueos (`SuspendedEnrollmentWithdrawalStep`, 11a-6b) | ~135k, partir en dos |
| M2-5 | V2-11b-4b-2: REVIEW rige (D-455) | ~100k |
| M2-6 | **V2-12**, 7 paquetes de ~85k: 12-1 harness; 12-2 año lectivo base; 12-3 mora (requiere M2-4); 12-4 pago anual (requiere M2-3); 12-5 descuentos; 12-6 corrida mensual con REVIEW (requiere M2-5); 12-7 propiedades jqwik | ~600k total |
| M2-7 | V2-13 seed demo v2 (24k de spec) | ~100k |

Dependencias duras: 12-3 necesita 09e; 12-4 necesita 08e/f; 12-6 necesita 11b-4b-2. Se puede arrancar 12-1 y 12-2 ya mismo mientras se terminan 09e y 08e/f. **El gating por D-xxx y la simulación temporal no esperan a que el motor esté "funcionalmente completo", porque los escenarios son los que descubren los bugs que quedan.**

### 4.2 Después de la ventana de migraciones (BLOQUEADO)

| Orden | Qué | Por qué espera |
|---|---|---|
| 1 | E19-02 (V194) medios de pago por instituto | Tabla nueva; alimenta E19-03/09 |
| 2 | SEC-3 (V195) índice único del webhook MP | Puede abortar con duplicados; pre-chequear. Billing OFF, urgencia baja |
| 3 | 25-A P3: `ix_invoice_overdue_due_date` | `invoice` es la tabla más grande; `concurrently` |
| 4 | V2-05 pasarela multi-proveedor (si Gabriel la reactiva) | Bajo D-226 |
| 5 | CUT-1 (`billing_cutover`) | Último de la ventana; depende de Q-A y E19-01 |
| 6 | Mercado Pago PR4 | Último y solo con aprobación explícita de Gabriel |
| 7 | AFIP (Épica 20) | Add-on; depende de las respuestas del contador |

## 5. Riesgos de plata y consistencia, y tests temporales por paquete

| Paquete | Riesgo principal | Test temporal o de integración que se exige |
|---|---|---|
| F-2, F-3 | Mostrar un monto o saldo equivocado a quien aprueba plata | Vitest: "1.5" → 1,50 y "80.5" → 80,50; saldo en error muestra error y no $0 |
| F-4, F-5 | Aprobar o reembolsar sin ver el dato | Vitest de confirmación; sin migración |
| M2-1 | Dos NC o dos reembolsos por un reintento (D-092, D-127: las NC no se anulan, se corrigen con otra NC) | IT: mismo `Idempotency-Key` dos veces → un solo documento, misma respuesta. Concurrencia con 2 hilos |
| M1-2, M1-3 | Perder la atomicidad al sacar `@Transactional` de los casos de uso | IT por caso: falla en la segunda escritura y `BillingInvariantChecker` cuadra |
| M2-4 (09e) | Baja que cancela deuda (D-142: la deuda nunca se cancela por la baja; D-147/D-148: el recargo se congela) | Escenario con tiempo: suspensión, cierre del cuatrimestre, baja, y el recargo no corre más |
| M2-3 (08e/f) | Beca + pago anual (D-130, D-158); plazo de 48 h (D-132, D-155) | Escenario con tiempo: pedido, vence el plazo, planificador saltea los meses reservados |
| M2-5 (REVIEW) | Precio nuevo con borradores sin aprobar (D-181: precio del día de emisión) | Escenario: entra precio nuevo con borradores pendientes |
| M2-6 (V2-12) | Es la red de seguridad de todo el resto | El propio paquete. Cada escenario cita D-xxx. Los bugs que encuentre se corrigen en ≤20k o se dejan `@Disabled("Q…/DT-…")` con el caso mínimo (DT-12-9) |
| Todo lo que toque el saldo | Cuenta corriente inconsistente (D-144, D-145) | `AccountConsistencyNightIT` y los 6 tests de concurrencia ya existentes siguen verdes |

Recargo y vencimientos son lo que más duele si fallan: D-135/D-151 (base = precio de lista), D-149 (vence a 10 días), D-182 (porcentaje vigente) y D-186 (transferencia sobre factura vencida no cuenta como pago a tiempo). Los escenarios 12-3 deben nombrarlas.

## 6. Decisiones de Gabriel, con recomendación

1. **¿Qué son las "5 clases de 22.3b"?** No encuentro doc, rama ni PR. Recomiendo que me indique la sesión o el PR, o descartarlo del plan.
2. **¿Se retoma billing antes del release?** Recomiendo **sí, pero solo lo que no tiene migración**: carriles F, M1 y M2 de 4.1. Si el release se acerca, hacer solo F-1…F-3 y M2-1.
3. **¿Cuándo prender BILLING?** Recomiendo no prenderlo en ninguna base real hasta tener: V2-12 completa (al menos 12-1…12-6) en verde, V2-13 con el seed demo, un ensayo en una base copia con los modos OFF → MIRROR → FULL, los 13 puntos del contador respondidos (o la decisión explícita de ir sin factura electrónica) y CUT-1 hecho. Mientras tanto, MIRROR sirve para que el equipo vea lecturas sin escrituras.
4. **Lugar de Mercado Pago.** Sigue último, como pediste. Recomiendo que PR4 ni se planifique hasta que 4.1 esté cerrado y que SEC-3 vaya antes (hardening). Con V2-05 pausada por D-226, MP es hoy el único medio digital: la decisión real es si hay pasarela en la primera instancia en producción o se opera con transferencias (D-136/D-138/D-139 ya fijan que no hay pago parcial).
5. **¿Se arregla el "legacy plano"?** Recomiendo por goteo, nunca como paquete propio.
6. **Orden de V2-12 contra los restos de 09e y 08e/f.** Recomiendo arrancar 12-1 y 12-2 ya y terminar 09e y 08e/f en el otro slot Maven.
7. **Resincronizar el Tablero y la memoria de gaps** antes de lanzar agentes. Sin eso los agentes releen estado viejo.

## 7. Qué no pude verificar

- Qué es 22.3b y si hay trabajo en curso en otra rama o worktree.
- Si 08e/08f están en el log bajo otro nombre.
- Cuántas pantallas del Tablero §8 ("backend sin pantalla") se hicieron después del 28-oct.
- Las auditorías L8-L9 de 27-B y los hallazgos de P4c y P4d (autorizaciones, dashboard, corrida mensual).
- El estado actual de PIT (V2-00d) y si `InitialBillingModeRunner` mantiene ese nombre (la búsqueda por nombre no devolvió clases; el plan de release lo cita).
- La cobertura real de R4 para los controllers de billing.
