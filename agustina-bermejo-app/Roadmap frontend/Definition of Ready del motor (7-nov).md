---
proyecto: agustina-bermejo-app
tipo: Definition of Ready (solo lectura, sin código)
fecha: 2026-11-07
base: origin/develop @ 6ed46e7e (#653), Flyway V190 (la próxima libre es V191); master en V186
no_verificado: no se corrió Maven ni Vitest; el Registro de decisiones se leyó con grep acotado por D-xxx citada (no completo); el Tablero de ejecución está desactualizado desde ~31-oct, por eso el estado sale de `git grep`/`git ls-tree` sobre origin/develop
---

# Definition of Ready del motor (7-nov)

Complementa `Plan de cierre del motor de facturación.md` (5-nov) y `Definition of Ready de la cola (6-nov).md`. Reglas vigentes: facturación OFF en bases migradas y solo front por ahora; billing sin datos productivos; escenarios temporales para el motor de cuotas; reparto mín. 60% gestión / hasta 40% motor; máx. 2 agentes con Maven; paquetes ≤100k; nunca contradecir el Registro D-xxx (cada test de plata cita su D en `@Tag`).

## Hechos que corrigen el Plan de cierre del 5-nov (verificados en origin/develop)

- **Idempotencia de nota de crédito y reembolso (B17, M2-1, FS-P4b-02): ya mergeada.** Backend #632 (`8fa34600`, `576925fd`) y front #640 (`fde9d324`). No relanzar.
- **"22.3b" (decisión 1 del Plan): es #602** (`refactor/tx-22-3b`, lecturas de billing en readers transaccionales), mergeado. La pregunta se cierra.
- **SEC-3 ya está en develop** (#654, `V189__mp_webhook_event_request_id_unique`), no en la ventana como V195. El Plan de ventana quedó viejo en ese punto.
- **V2-09e está parcialmente hecho, no "FALTA":** existe `TermEndWithdrawalBillingRunStep` (`billing/run/operation/`, paso `TERM_END_WITHDRAWAL`) sobre `SuspendedEnrollmentClosureService`, pero ese servicio solo recorre `ProgramEnrollment` (cero referencias a `CourseEnrollment`). `StudentDebtResolutionService` ya no existe. `blockNewEnrollmentsWhenOverdue` existe solo en la configuración (`LatePaymentTerms`, `ConfigurationValuesChangeRows`) y no hay `NewEnrollmentBlockedByOverdueDebtPolicy`. `InvoiceDebtEnrollmentGuard` (`billing/invoice/service`) es el único guardián (sin verificar si respeta el flag).
- **V2-08: 08a, 08b y 08d están; falta 08c-pago** (pago iniciado, emisión y confirmación), que el Plan de cierre no lista y es prerrequisito real de 08f y de 12-4. Verificado: `PAYMENT_INITIATED` solo aparece en `AnnualUpfrontRequestEvent`, la máquina de estados y su test (nadie lo dispara); `annualUpfrontAwaitingPayment` solo en `ProgramInvoicePlanningFacts` y el IT de vencimiento; `billing/payment` no tiene ninguna referencia al anual. El Tablero lo daba por pendiente ("08c-pago"), correcto.
- **V2-11b-4b ya fue partido por D-519** en 4b-1 (servicios, **mergeado** #436: `DraftInvoiceApprovalOperation`, `MonthlyRunDraftReviewer.approveDraftsOfRun/discardDraftsOfRun`, `BillingOperationType.APPROVE_DRAFT_INVOICES`), 4b-2 (endpoints con `Idempotency-Key`) y 4b-3 (alerta del día 5 y quitar el forzado a DIRECT del resolvedor, D-512). No existe controller de aprobar/descartar (el único endpoint de borradores es `GET /monthly-invoice-runs/{id}/draft-invoices`) ni `invoiceIds` en `DraftInvoiceGroupResponse` (lo exige D-518).
- **V2-12 ya no tiene el bloqueo de jobs:** existen `NightlyBillingJob`, `MonthlyInvoiceIssuanceJob`, `FailedInvoiceRetryJob`, `NightlyBillingRunner`. Sigue sin existir `backend/src/test/**/simulation/` (solo hay tests sueltos de simulación de corrida, no el harness) y las preguntas Q12-1 a Q12-8 no tienen respuesta en el Registro.
- **V2-05: sin una sola clase** (`COURSE_SINGLE_PAYMENT`, `ONLINE_PAYMENT_PROVIDERS` no existen). Las P1 a P10 están respondidas desde el 12-oct (todas con la opción recomendada; P9 = D-226 pasa a "cada proveedor apagado por defecto"), pero el Plan de cierre del 5-nov la sigue tratando como pausada por D-226 y el Tablero la marca "Pendiente (DoR)". Hay que reconciliar (decisión 11).
- **FS-P4a-12 confirmado:** `BankTransferReceiptResponse` (`billing/dto/`) no trae `studentId` (trae `studentName`, `studentDni`). La ruta `?alumno=<id>` ya existe en `AdministrativoFacturacion.jsx:278`.
- **Numeración:** el Plan de ventana reserva V191 para 28-C P1. Ningún paquete "listo" de abajo necesita migración; los de V2-05/CST la asignan al abrir el PR mirando `origin/develop` y `origin/master`.

## Tabla ordenada por prioridad

Prioridad = lo que destraba la red de seguridad (V2-12) con menos riesgo, sin migración y compatible con facturación OFF. Todos los "Sí" son backend salvo indicación.

| # | Paquete | Listo para lanzar | Qué falta decidir | Mockup | Tamaño | Recurso |
|---|---|---|---|---|---|---|
| 1 | **FS-P4a-12** `studentId` en el comprobante + enlace "Ver estado de cuenta" (BE aditivo en `BankTransferReceiptResponse` + snapshot OpenAPI; FE link `?alumno=`) | Sí | D1 (destino del enlace) | No (un enlace en la tarjeta existente; ux-advisor opcional) | ~35k | Maven (test de controller + openapi) y Vitest chico |
| 2 | **V2-11b-4b-2** endpoints `POST /monthly-invoice-runs/{id}/draft-invoices/approvals` y `/discards` con `Idempotency-Key`, `invoiceIds` en `DraftInvoiceGroupResponse` (D-518), roles DIRECTOR y ADMINISTRATIVO, sin `AuthorizationRequest` (D-222, D-110), vencimiento al aprobar (D-517), consumo de descuento (D-516). Tests k1 a k6, k8, k10 de la spec | Sí | Nada (todo cerrado por D-517, D-518, D-519) | No (el mockup "Gestión · Cobranza y corridas" ya trae el modo revisión) | ~70k | Maven |
| 3 | **V2-08c-pago** comprobante/efectivo del anual: hecho `annualUpfrontAwaitingPayment` en las policies de comprobante, `PAYMENT_INITIATED`, aprobación = emisión + imputación + `PaymentPlanSelection`, rechazo = descarte (D-155, D-138, D-254, D-158). Tests c01 a c13 | Sí | D2 (¿revisión independiente de plata ahora?) | No | ~100k (en el límite; la spec ya lo dimensiona así, no cortar: emisión e imputación son atómicas) | Maven |
| 4 | **V2-09e-1** baja por mora de cursos al terminar el curso (D-123, D-246, D-142) en `SuspendedEnrollmentClosureService`/`TermEndWithdrawalBillingRunStep` | Sí | D3 (fecha de fin de curso) | No | ~70k | Maven |
| 5 | **V2-09e-2** `NewEnrollmentBlockedByOverdueDebtPolicy` con el flag de D-065, recargo cuenta para bloquear (D-292), derecho de examen bloqueado (D-152), escenario de año | Sí, tras 09e-1 si comparten archivos | D4 (semántica del flag) | No | ~65k | Maven |
| 6 | **V2-12-1** harness (`simulation/Timeline`, `Scenario`, `Ledger`, invariantes por paso, escenario humo de 3 meses con los jobs reales, reporte) | Sí, con D5 y D6 | D5 (dónde corre en CI, Q12-2), D6 (jqwik contra Postgres, Q12-3), D7 (presupuesto, Q12-1), D8 (fixture, Q12-5) | No | ~90k | Maven (Testcontainers, pesado) |
| 7 | **V2-12-2** año lectivo base y calendario (marzo a diciembre, 31 a 30, febrero, `TZ=UTC`) | No: espera 12-1 | D9 (Q12-4 d: vencimiento día 31) | No | ~75k | Maven |
| 8 | **V2-08e** aviso 24 h antes del plazo del anual (D-349; scope `ANNUAL_UPFRONT` ya existe desde V106; fila nueva en el registro V150 sin tabla) | Sí | D10 (texto del aviso) | No (reusa "Alumno · Avisos de cobranza") | ~55k | Maven |
| 9 | **Serie M: M1-1** extender `billingV2DoesNotDependOnLegacyBilling` a `payment`, `discount`, `collections` | Sí | D11 (¿qué es "serie M"?) | No | ~30k | Maven |
| 10 | **Serie M: M1-2 y M1-3** bajar R10 en `billing.usecase.{dashboard,invoice,cohort,paymentgateway}` y 22.10/22.13 (escrituras atómicas, locks) con un IT de falla a mitad por caso (cuenta corriente cuadra) | Sí, pero conviene medirlo antes (R10 de billing no re-medido: eran 18 el 5-nov) | D11 | No | ~60k cada uno | Maven |
| 11 | **V2-11b-4b-3** alerta del día 5 (`DraftInvoicesAwaitingReviewEvent`, una vez por día) y quitar el forzado a DIRECT (D-512), cierra D-194 y hace regir REVIEW (D-455) | No: espera 4b-2 | D12 (confirmar que REVIEW rija aunque facturación esté OFF) | No | ~50k | Maven |
| 12 | **V2-11b-F2** front de borradores (aprobar y emitir N, descartar con `ModalMotivo`, selección por ids) | No: espera 4b-2 | Nada propio | Aprobado en "Gestión · Cobranza y corridas" (sección "Posterior aplicado"); sin chequeo de que el front de `monthly-run/` no tiene nada de borradores | ~75k | Vitest |
| 13 | **V2-12-6** robustez de jobs y modo REVIEW | No: espera 12-1 y 4b-3 | Nada | No | ~85k | Maven |
| 14 | **V2-12-5** descuentos, becas, precios y configuración versionada | No: espera 12-1 (V2-07 y V2-06 están) | Nada | No | ~80k | Maven |
| 15 | **V2-12-3** mora, suspensión y pagos tardíos | No: espera 12-1 y 09e-1/09e-2 | D9 | No | ~100k (tope; si el harness se complica, cortar bordes de fecha en 12-3b) | Maven |
| 16 | **V2-12-4** bajas, cierre de ciclo y pago anual | No: espera 12-1, 09e y 08c-pago | D9 (Q12-4 a, b, c) | No | ~90k | Maven |
| 17 | **V2-12-7** propiedades jqwik y generador de secuencias | No: último; espera 12-1 y lo que 12-2 a 12-6 muestren | D6 | No | ~95k | Maven |
| 18 | **V2-08f** front del anual (alumno y staff) | No: espera 08c-pago, mockup aprobado y el texto D-236 v1 de Gabriel (D-441) | D13 (aprobar mockup), D14 (redactar D-236 v1) | Existe "Alumno y staff · Pago anual a demanda" con estado "en revisión" desde el 28-oct, sin aprobación registrada | ~100k; propongo cortar en 08f-a alumno (~60k) y 08f-b staff (~45k) | Vitest |
| 19 | **V2-05h0 / CST-0** mockups de pasarela y de "Resultado por curso" (skill `vidrio-liquido-mockup` + `ux-advisor`) | Sí (no tocan código) | D15 | Es el mockup | ~60k cada uno | Ninguno (Artifact) |
| 20 | **V2-05a y V2-05b** modalidad del curso con factura única; proveedores habilitados (migración cada una; `mp_enabled` pasa a configuración generalizada) | No: espera D15/D16 y que el motor base cierre | D15 (reconciliar con D-226), D16 (orden) | 05h1 y 05h2 dependen de 05h0 | ~95k y ~85k | Maven |
| 21 | **V2-05c, 05d, 05f, 05g, 05h1, 05h2, 05i** | No: cadena detrás de 05a/05b (05g además espera credenciales de MODO, P7) | Igual que 20 | 05h0 | 60k, 100k, 90k, 70k, 75k, 95k, 50k | Maven y Vitest |
| 22 | **V2-05e Adaptador Mercado Pago (el "PR4")** | **NO LANZAR.** Va último y solo con aprobación explícita de Gabriel | Aprobación explícita | No | ~90k | Maven |
| 23 | **CST-1 a CST-6** costeo por curso (edición en inscripción y factura, módulo `costing`, devengamiento, neto de pasarela, costos, reporte, exportación) | No: CST-1 espera V2-05a (migración con backfill), CST-3 espera 05d | Q1 al contador (no bloquea código; ver abajo) | CST-0 y CST-5b | 90k, ~100k, 55k, 85k, 70k+90k, 40k | Maven y Vitest |

Notas de la tabla:
- Filas 1, 2, 3, 4 son independientes entre sí (tocan `payment`/`dto`, `run`, `annualupfront`+`payment`, `collections`+`run.operation`); pueden ir de a dos en los slots de Maven. Fila 3 y fila 2 no comparten archivos. Fila 4 y 5 sí podrían tocar `SuspendedEnrollmentClosureService`: secuenciales.
- Ninguna fila del 1 al 18 requiere migración. Tampoco 08c-pago, salvo que el agente descubra que necesita extender un `check` de `payment` o de `student_discount.origin` (la spec dice "no (o mínima)"); si pasa, V191 está reservada para 28-C P1, se numera al abrir el PR.
- CST con IVA: las respuestas del 12-oct fijan exento o gravado según curso aprobado por el Ministerio, configurable por curso, "el contador valida el detalle". El contacto con el contador no bloquea ningún paquete de código, solo la letra del comprobante y del margen (4.4).

## Por paquete: qué existe, qué contradice, riesgos y tests exigidos

### 1. FS-P4a-12
- Existe: `GET /bank-transfer-receipts` → `BankTransferReceiptResponse` sin `studentId`; ruta del front con `?alumno=`.
- Contradicciones: ninguna con D-xxx. La auditoría marca "no verificado" y ahora está verificado.
- Riesgo: contrato HTTP congelado: el campo nuevo es aditivo y se refleja en `contracts/openapi.json`. De dónde sale el id (la respuesta arma `payer` como `Person`, no `Student`) no está verificado: el agente debe leer `BankTransferReceipt` antes.
- Tests: controller IT con el campo; Vitest del enlace; un caso con comprobante cargado por el staff.

### 2. V2-11b-4b-2
- Existe: servicios de 4b-1; GET de borradores con agrupación (D-513); `MonthlyInvoiceRun` con `AWAITING_REVIEW`, `finishMonthlyRun` en el reviewer; resolvedor de modo efectivo que fuerza DIRECT (D-512).
- No contradice nada si NO toca el forzado (eso es 4b-3 por D-519). Contradicción a evitar: la spec V2-11 dice "REVIEW rige al mergear 11b-4b" (D-455) pero D-519 precisa que es en 4b-3; seguir D-519.
- Riesgos de plata: doble aprobación, aprobación vs descarte concurrente, aprobación vs pago a la misma cuenta (orden de locks). Tests k1 a k6, k8, k10 de la spec, con `@Tag` D-222, D-181, D-516, D-517, D-518.
- Los k7 y k9 (alerta del día 5, corrida a COMPLETED) van en 4b-3/4b-1 respectivamente.

### 3. V2-08c-pago
- Existe: 08a, 08b (pedido con idempotencia, orden de locks, D-152 y D-158 como policies), 08d (descarte al vencer), máquina de estados con `PAYMENT_INITIATED`.
- Falta: extender los hechos del comprobante (`ReceiptInvoiceFact`, R-04 de la spec) para usar `payment_deadline` en vez de `dueDate`; aprobación que emite, imputa a `PAID` y confirma el plan; rechazo que descarta.
- Decisiones aplicables: D-155, D-138 (pago por el total), D-254, D-168, D-158, D-236. Respuestas Q8 cerradas en D-439 a D-446.
- Riesgo de plata alto (R-04). La spec pide revisión independiente de 08b y 08c; el criterio de revisiones vigente es "solo plata/contrato, con Sonnet" (decisión D2).
- Test temporal: pedido el lunes, comprobante subido dentro del plazo, aprobación después del plazo (la factura espera), rechazo y vuelta a mensual con los meses reservados liberados.

### 4 y 5. V2-09e
- Cortar la spec original (~135k) así: **09e-1** cursos (extender el servicio de cierre a `CourseEnrollment`, baja al terminar el curso con D-123, sin acreditar nada D-246, deuda viva D-142; tests e01 a e04); **09e-2** bloqueos (política con el flag D-065 y recargo impago que bloquea pero no suspende D-292 y D-061; derecho de examen D-152; escenario de año; tests e05 a e07).
- Recordar D-147: no existe baja directa por días ni por cantidad de facturas; solo suspensión por mora y baja al cierre.
- Test temporal: suspensión, cierre del cuatrimestre, baja y el recargo se congela (D-148); curso: se suspende, termina el curso, baja, deuda viva bloquea inscripción nueva.

### 6 y 7 y 13 a 17. V2-12
- Ya cumple dependencias de producción para 12-1, 12-2 y 12-5. 12-3 espera 09e, 12-4 espera 08c-pago, 12-6 espera 4b-3 (corregir la spec: dice "11b-4b").
- Corregir en la spec: la sección "Depende de" aún dice que los jobs "hoy no existen".
- Reglas a recordar en cada escenario: cita de D-xxx; DT-12-9 (arreglar el bug en el mismo PR si cabe en ≤20k, si no `@Disabled("Q…/DT-…")` con el caso mínimo); los casos que dependen de Q12-4 quedan `@Disabled` hasta que se decidan.
- Nombrar en 12-3: D-135/D-151 (base = precio de lista), D-149 (vence a 10 días), D-182, D-186, D-153/D-154/D-243/D-320 (comprobante protege).

### 8. V2-08e
- Existe: el scope `ANNUAL_UPFRONT` en la configuración de avisos (V106), `AnnualUpfrontRequestDeadlineDiscarder` (08d), planificador `CollectionReminderPlanningStep`.
- Falta: tipo de aviso nuevo y planificación a 24 h del plazo, solo para pedidos sin pago iniciado (depende de lo que exponga 08c-pago; si 08c-pago no está, el aviso se envía a todos los `AWAITING_PAYMENT`, que es lo correcto de D-349; el cambio cuando llegue 08c-pago es filtrar los que ya iniciaron). Por eso puede ir antes o después de 3.
- Tests e01 a e05 con reloj movido: a las 18:00 del 9/2 con plazo 10/2 18:00 se envía una vez; no se repite.

### 9 y 10. Serie M (interpretación)
- Leí "serie M" como los carriles M1/M2 del Plan de cierre (arquitectura y transacciones de billing). El otro candidato es la modularización de billing por olas B0 a B6 (`Plan de modularización de billing (análisis y olas)`): **esas olas B4 en adelante NO deben correr en paralelo con 08c-pago, 09e ni 4b** porque tocan `invoice/service`, `run`, `planning` y `usecase/paymentplan` (compuerta por PR abierto). B0 a B3 son aditivas y de bajo riesgo de plata; no están pedidas aquí.
- Verificado: `billingV2DoesNotDependOnLegacyBilling` sigue cubriendo solo los paquetes originales (`ArchitectureTest.java:420`). R10 de billing sin re-medir.

### 11, 12. V2-11b-4b-3 y front
- 4b-3 quita el forzado. Con facturación OFF no cambia nada visible; cuando se prenda, REVIEW deja todo en borrador hasta que alguien apruebe (D-455 ya lo aceptó). Por eso el front 11b-F2 debe estar mergeado antes de prender facturación.

### 18. V2-08f
- Bloqueado por tres cosas fuera de código: mockup sin aprobar, texto D-236 v1 que redacta Gabriel (D-441), y 08c-pago. El mockup define componentes nuevos (`AnnualPaymentCard`, `ReceiptUploadField`, disclosure con `npx shadcn add collapsible`) y estados nuevos en `lib/billing.js`. Ya hay `ReceiptDropzone` en `components/billing` (promovido en AT-4b según la cola del 6-nov, sin verificar).

### 19 a 23. V2-05 y CST
- Contradicción registrada: D-226 (pasarela desactivada, 8-oct) vs. D-361 a D-364 y P9 (12-oct, "D-226 pasa a cada proveedor apagado por defecto"). Hay que anotar en el Registro la precisión de D-226 antes de lanzar 05a; hoy no consta en el vault.
- CST-1 necesita decidir "edición" (Q2 respondida con la recomendada: mismo `Course` + `AcademicOfferingCycle`; la rama `refactor/cycle-identity-api` ya dejó ese concepto en develop, sin verificar el uso en `CourseEnrollment`).
- Decidido por Gabriel el 12-oct (no preguntar de nuevo): docente monotributista, sin cargas; costos asignados por curso como plantilla; exento o gravado por curso; cierre de mes lo hace el Director; no se prorratean indirectos.

## Orden de lanzamiento sugerido con las plazas disponibles

Plaza Maven A: 2 (4b-2) → 11 (4b-3) → 13 (12-6). Plaza Maven B: 3 (08c-pago) → 8 (08e) → 4 y 5 (09e) → 6 (12-1) → 7 → 14. Vitest/sin Maven: 1 (FE), 12, 18 cuando se libere. Si solo hay una plaza: 2, luego 6, luego 3.

## Decisiones para el usuario (con recomendación)

1. **D11 · ¿"Serie M" es M1-1..M1-3 (arquitectura y transacciones de billing) o las olas de modularización B0..B6?** Recomiendo M1-1 a M1-3 ahora (bajo riesgo, protegen el camino del dinero antes de 12-6) y las olas B0 a B3 solo si sobra capacidad; B4 en adelante, después de cerrar 08c-pago, 09e y 4b.
2. **D5 · Q12-2, dónde corren los escenarios en CI:** (a) todo en PR; (b) en PR solo el insignia de cada paquete con una semilla fija, el resto local/nocturno; (c) todo nocturno. Recomiendo (b) (la CI local es el filtro hoy).
3. **D6 · Q12-3, jqwik contra Postgres:** ¿se puede agregar una dependencia de test (`jqwik-spring` o un titular estático) tras un spike en 12-1? Recomiendo sí, con `Random`+`ExplorationTier` como respaldo si el spike falla.
4. **D7 · Q12-1, presupuesto de V2-12:** el Tablero dice ~450k y la partición suma ~615k. Recomiendo actualizar el Tablero a ~615k; si hay que recortar, el orden de corte es 12-5 y después 12-4.
5. **D8 · Q12-5, valores del fixture** (cuota 48.000, matrícula 60.000 ilustrativa, tasa 0,17 % diaria, gracia 5 días, vence a 10 días, cuatrimestres marzo-julio y agosto-diciembre). Recomiendo aprobar tal cual, salvo la matrícula si el monto real ya se definió.
6. **D9 · Q12-4, cuatro reglas sin derivar del Registro** (alta a mitad de año, repitente con cuotas de un año cerrado, reinscripción en el mismo año tras baja sin deuda, emisión el día 31). Recomiendo no responder ahora y dejar esos escenarios `@Disabled("Q12-4x")`; no bloquea 12-1 ni 12-2 salvo el (d) en 12-2.
7. **D2 · ¿08c-pago lleva revisión independiente de plata?** Recomiendo sí, una sola ronda con Sonnet y solo sobre emisión, imputación y cupo de promoción (es lo que mueve plata, R-04).
8. **D3 · 09e-1, ¿qué fecha marca "al terminar el curso"** para la baja por mora (D-123)? Recomiendo la fecha de fin del curso/edición vigente (`Course.endDate` o el término del ciclo) sin gracia adicional.
9. **D4 · 09e-2, semántica del flag `blockNewEnrollmentsWhenOverdue` (D-065):** (a) bloquea con cualquier factura vencida de cualquier inscripción de la persona (incluye recargo impago, D-292); (b) solo con suspensión. Recomiendo (a), que es lo que dice D-065 y D-292.
10. **D1 · FS-P4a-12, ¿a dónde lleva el enlace?** (a) ficha del alumno `?alumno=<id>` en la pestaña actual; (b) con `&tab=comprobantes` (patrón ya usado en `CreateCreditNotePage.test.jsx:345`). Recomiendo (a) porque la intención es revisar la cuota antes de aprobar.
11. **D10 · 08e, texto del aviso** (in-app y mail). Recomiendo que el agente proponga el texto estándar del catálogo de V2-18 y Gabriel lo ajuste en la revisión del PR, sin bloquear el lanzamiento.
12. **D12 · 4b-3, ¿REVIEW debe regir al mergear aunque facturación esté OFF?** Recomiendo sí (D-455/D-519) y exigir que 11b-F2 esté mergeado antes de prender facturación en cualquier base.
13. **D13 · Aprobar el mockup "Alumno y staff · Pago anual a demanda"** (en revisión desde el 28-oct). Recomiendo aprobarlo antes de lanzar 08f para no frenar al agente.
14. **D14 · Redactar el texto D-236 v1** (condición del pago anual, que también menciona D-309 para cursos de pago único). Lo pide D-441 y bloquea solo 08f.
15. **D15 · V2-05 y CST:** ¿se reactiva V2-05 y se registra la precisión de D-226 (P9)? Recomiendo registrar la precisión ya (es solo documentación) pero lanzar únicamente los mockups 05h0 y CST-0, y diferir 05a/05b hasta cerrar 4b, 08c-pago, 09e y V2-12-1 a 12-3, para no abrir migraciones en la ventana mientras se estabiliza el motor.
16. **D16 · Mercado Pago "PR4":** lo interpreto como V2-05e (adaptador MP). Confirmar. Queda marcado NO LANZAR hasta aprobación explícita.
17. **Sobre numeración:** V191 está reservada para 28-C P1 en el Plan de ventana; ningún paquete listo necesita migración. Si 08c-pago la necesita, numerar al abrir el PR.
18. **Housekeeping (sin costo de agente):** resincronizar el Tablero (idempotencia #632/#640, 22.3b #602, SEC-3 #654, 4b-1 #436, partición D-519) y quitar de la spec V2-12 la frase "los jobs hoy no existen". Sin eso los agentes releen estado viejo.

## Qué no pude verificar

- Si `InvoiceDebtEnrollmentGuard` respeta el flag de D-065; el origen de `studentId` en `BankTransferReceipt`; R10 de billing actual; el estado exacto de aprobación del mockup de 08f y del de "Cobranza y corridas" (solo vi el campo "estado" del frontmatter); si `ReceiptDropzone` ya fue promovido; el uso de edición/ciclo en `CourseEnrollment` para CST-1.
- No leí el Registro D-xxx completo: las D citadas salen de filas leídas con grep. El implementador confirma cada `@Tag` contra la fila real (y contra `docs/billing/decision-registry.md` del repo, que llega a D-519 según el vault).
