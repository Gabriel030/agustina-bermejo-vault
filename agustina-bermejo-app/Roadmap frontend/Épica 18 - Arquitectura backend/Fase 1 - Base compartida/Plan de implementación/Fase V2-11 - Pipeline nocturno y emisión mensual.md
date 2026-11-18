---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-11 — Pipeline nocturno (11a) y emisión día 1 con reintentos (11b)

Parte de [[Plan de implementación - Base compartida]] (leer sus "Convenciones compartidas") y fases V2-11a y V2-11b de la [[Propuesta - Motor de facturación v2]] (§9, §14). **Lectura obligatoria antes de implementar:** [[Arquitectura y patrones - Motor de facturación v2]] y [[Estrategia de pruebas - Motor de facturación v2]]. Pantalla: mockup aprobado [[Gestión · Cobranza y corridas]] (sección "Corridas de facturación"; V2-15). Decisiones: [[Registro de decisiones de facturación]] (D-052, D-054, D-055, D-110, D-160, D-161, D-181, D-194, D-222, D-226, D-356, D-436, D-437). **Nunca se contradicen.**

Código verificado contra `origin/develop` `50f5bdc6` (28-oct-2026, tras `git fetch`). Rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

**Valor que entrega:** una sola corrida registrada por día (nocturna) y por mes (emisión), con sus pasos, su resultado y sus reintentos; el director ve de un vistazo si algo no corrió o falló; la emisión del día 1 se aprueba en lote y lo que falla se reintenta sin duplicar facturas.

## Entregas

16 paquetes (≤100k cada uno, cada uno con algo observable). Los fronts (F) están acá porque son el "ver" del valor, pero **cuentan en la fila V2-14/15/16 del Tablero** (V2-15, Corridas), no en V2-11. Estimación de la spec × 1,5 sobre el esqueleto de la propuesta (la propuesta contaba ~700k solo backend; esta partición suma ~1,2M backend + ~0,35M front).

| # | Paquete | Qué se ve al mergear | ~tokens |
|---|---|---|---|
| 1 | **11a-1** Registro de la noche y orquestador con la mora | `GET /billing-runs`: una noche = un registro con los pasos de mora (vencidas, recargos, corrección) y sus contadores. El cron de las 03:00 pasa a ser uno solo | 95k |
| 2 | **11a-2** Cumplimiento, foto diaria, cierre de ciclo e imputación del saldo a favor | La noche suma 4 pasos; desaparece el cron de las 03:01; el saldo a favor se imputa de noche | 95k |
| 3 | **11a-3** Chequeo de consistencia de cuentas | Una cuenta que no cierra queda marcada y fuera de los pasos siguientes | 95k |
| 4 | **11a-4** Continuidad entre pasos, vigía y alertas al director | "La noche no corrió" / "terminó con errores" llegan como aviso al director | 90k |
| 5 | **11a-5** Avisos como paso de la noche | El job de las 05:00 desaparece; los avisos son el paso 9 | 70k |
| 6 | **11a-6a / 6b / 6c** Pasos que llegan después (estado de cobranza 09d, baja por mora 09e, vencimiento de pago anual V2-08) | Cada paso se enchufa cuando su fase mergea | 40k / 45k / 40k |
| 7 | **11a-F** Front "Procesos nocturnos" | Tab con 9 pasos por noche, badge de noches con error | 90k |
| 8 | **11b-1** Corrida mensual del día 1 (emisión DIRECT) | `GET /monthly-invoice-runs/{id}/items`: una línea por inscripción con su resultado; desaparece la ventana 1-5 | 100k |
| 9 | **11b-2** Reintentos automáticos con tope y backoff | Lo que falla se emite solo, sin duplicar, con el precio del día 1 | 90k |
| 10 | **11b-3** API de corridas y reintento manual | Reintentar un ítem fallido o agotado; contadores por resultado | 80k |
| 11 | **11b-4a** Modo REVIEW: crear borradores | Con el modo en REVIEW, la corrida deja borradores y queda "esperando revisión" | 90k |
| 12 | **11b-4b** Aprobar en lote y descartar | Aprobar y emitir N / Descartar con motivo; el consumo de descuentos se devuelve | 100k |
| 13 | **11b-5** Simulación | Corrida `SIMULATION` (día 25 y a pedido) sin crear nada, con alertas | 90k |
| 14 | **11b-6** Vigía de la emisión y emisión manual de recuperación | "La emisión no corrió" + emitir a mano con simulación previa | 80k |
| 15 | **11b-F1** Front "Emisión mensual" | Alertas, tabla de corridas, detalle por inscripción, Reintentar | 100k |
| 16 | **11b-F2 / F3** Front modo revisión; simulación y "Emitir octubre" | Borradores por grupo con barra sticky; simulación | 95k / 70k |

## Depende de

**Dependencias reales** (verificadas en el código; el Tablero §1 dice "V2-08, V2-09 / V2-10, V2-11a", que es más estricto de lo necesario):

| Paquete | Necesita | Estado | Nota |
|---|---|---|---|
| 11a-1, 11a-2, 11a-3, 11a-4, 11a-5 | Pasos ya invocables: `OverdueInvoiceDetectionStep`, `LateFeeAccrualStep`, `LateFeeWithdrawalCorrectionStep`, `CollectionsDailySnapshotStep`, `CollectionReminderPlanningStep` + `AccountCreditAllocationOperation` | **todos en develop** | V2-09a/b/c ✅, 19b-1 ✅, 18d1 ✅. **No esperan a V2-08, V2-09d ni V2-09e** |
| 11a-6a | V2-09d (`EnrollmentPaymentStandingStep`) | en desarrollo | hasta entonces el cumplimiento de las 03:01 (`EnrollmentBillingComplianceRowProcessor`) cumple ese rol |
| 11a-6b | V2-09e (`SuspendedEnrollmentWithdrawalStep`) | pendiente | hasta entonces el paso usa `SuspendedEnrollmentClosureService.closeFinishedCycles()` (hoy se llama desde el job mensual) |
| 11a-6c | V2-08 | PR abierto (7-nov): paso `ANNUAL_UPFRONT_EXPIRY` entre `GATEWAY_SYNC` y `OVERDUE_DETECTION`, que llama a `AnnualUpfrontDeadlineExpirer` (D-155, D-449, D-451); pedidos fallidos como ítems `ANNUAL_UPFRONT_REQUEST` | el paso corre todas las noches; no queda `NOT_APPLICABLE` |
| Paso `PAYMENT_GATEWAY_SYNC` | V2-05 | pausada (D-226) | se registra en 11a-1 como `NOT_APPLICABLE / GATEWAY_DISABLED` (pregunta Q11-1) |
| 11b-1 | 11a-2 (para que "la noche terminó" signifique algo), V2-10 ✅, V2-06 ✅ (`IssuanceSettings` ya trae `issuanceMode`, `maxRetryAttempts`, `retryBackoffHours`: `billing/configuration/domain/IssuanceSettings.java`) | | `InvoiceIssuingRequest.pricingDate` ya existe (`billing/invoice/domain/issuing/InvoiceIssuingRequest.java:26`) |
| 11b-2, 11b-3 | 11b-1 | | |
| 11b-4a, 11b-4b | 11b-1; 4b además V2-07c2 ✅ (`DiscountConsumptionService.releaseDiscountConsumption`, escucha `InvoiceCancelledEvent`) | | |
| 11b-5 | 11b-1 | | |
| 11b-6 | 11b-1, 11b-5, 11a-4 (vigía) | | |
| Fronts | F nocturno: 11a-1, 11a-4. F1: 11b-3. F2: 11b-4b. F3: 11b-6 | | sidebar "Facturación" con Corridas (D-219) **no existe aún en el front** |

**Lo que esta fase completa de fases anteriores:** V2-02 (`pricingDate` explícito y modo DIRECT fijo hasta acá, D-194), V2-06 (`ISSUANCE`: modo, intentos y backoff, hoy sin consumidor), V2-09 (orquestar los pasos y dejar de tener crons por barrido), V2-10 (`MonthlyInvoicePlan.decisions()` pasa a `decision_code` del ítem), V2-03 (paso `ACCOUNT_CREDIT_ALLOCATION`), V2-18 (el job de avisos pasa a ser el paso `NOTIFICATION_DISPATCH`), V2-07 (devolver el consumo de un borrador descartado).

**Queda sin resolver al terminar:** 19c (tablero de corridas y salud, consume estas tablas, D-356), V2-12 (línea de tiempo que dispara los jobs reales), V2-13 (seed), fronts restantes de V2-15, `PAYMENT_GATEWAY_SYNC` real (V2-05), `Correr proceso nocturno ahora` en la UI (Q11-8).

## Contexto verificado (develop `50f5bdc6`)

- **Crons de facturación hoy:** `InvoiceOverdueSweepService` 03:00 (`billing/service/InvoiceOverdueSweepService.java:49-50`; detecta vencidas, recargos y corrección post-baja, escribe `BatchExecutionLog`); `EnrollmentBillingComplianceSweepService` 03:01 (`:64-65`; cumplimiento por inscripción y, en un `finally`, la foto diaria `:72-82`); `MonthlyInstallmentIssuanceJob` 04:00 días 1-5 (`:72-73`, `ISSUANCE_LAST_DAY = 5`; al final llama `closeSuspendedEnrollments()` y `refreshAlerts(month)`); `CollectionReminderPlanningJob` **05:00** (`billing/collections/operation/CollectionReminderPlanningJob.java:16`; la spec V2-18 decía 03:30, el código dice 05:00). Otros jobs de billing independientes que **no** entran al pipeline: `ExpireAuthorizationRequestsJob` 00:15, `ActivateDue*VersionsJob` 00:05, `AdmissionApplicationExpiryJob` 00:20, `IdempotencyRecordCleanupJob` 03:30, `OverdueReceiptReviewAlertJob` 09:00.
- **Registro actual:** `BatchExecutionLog` (`billing/entity/BatchExecutionLog.java`, tabla `batch_execution_log`): una fila por barrido, con `errors` como texto JSON. También lo usan `PriceVersionActivator` y `ScheduledAnnouncementDispatchJob` (fuera de alcance). **D-356: no se hace puente**; las corridas nuevas son tablas propias y 19c lee solo esas.
- **Pasos ya invocables** (sin `@Scheduled`, reciben la fecha): `OverdueInvoiceDetectionStep.detectOverdueInvoices(LocalDate)`, `LateFeeAccrualStep.accrueLateFees`, `LateFeeWithdrawalCorrectionStep`, `CollectionsDailySnapshotStep.takeCollectionsSnapshot` (tiene su propio `@SchedulerLock` sin cron), `CollectionReminderPlanningStep`, `OverdueContactListPublicationStep`, `PostWithdrawalSummaryPlanningStep`. Todos recorren por páginas de 200 y aíslan errores por fila, pero devuelven un record propio (`OverdueDetectionResult`, `LateFeeAccrualResult`, …) sin contrato común.
- **No existen:** `BillingRun`, `MonthlyInvoiceRun`, `NightlyBillingJob`, `FailedInvoiceRetryJob`, paso de consistencia en producción (las consultas viven solo como `BillingInvariantChecker`, `src/test/.../billing/invariant/`), paso de estado de cobranza (09d en desarrollo), ningún camino que cree borradores de cuota (el único `Invoice.createDraftInvoice` es `billing/invoice/domain/Invoice.java:156` y la máquina `InvoiceDocumentStatusStateMachine` ya admite `DRAFT_CREATED`, `INVOICE_ISSUED` desde `DRAFT` y `DRAFT_DISCARDED`), ni `IssuanceMode` leído por el emisor (solo está en `IssuanceSettings` y en `ConfigurationValuesChangeRows`).
- **Emisión:** `MonthlyInstallmentRowProcessor` (`@Transactional(REQUIRES_NEW)`, un método por tipo de inscripción) planifica con `ProgramMonthlyInvoicePlanner`/`CourseMonthlyInvoicePlanner` y emite con `PlannedInvoiceIssuingService` → `InvoiceIssuingService.issueInvoiceInCallerTransaction`. El resultado hoy es solo `ISSUED`/`SKIPPED`: se pierde el código de la decisión. La clave de no duplicado es `charge_key` con único parcial (`InvoiceIssuingService` traduce la violación a `InvoiceAlreadyIssued`).
- **Locks hoy:** `EnrollmentBackedInvoiceIssuingContextLoader.loadContextLockingRecipient` toma `select … from program_enrollment|course_enrollment where id = ? for update` (no hay `findByIdForUpdate` en el repositorio de inscripciones) y después el pipeline toma la cuenta (`StudentCurrentAccountRepository.findByIdForUpdate`, usado en `StudentCurrentAccountService.java:69`); los descuentos se bloquean por inscripción (`StudentDiscountRepository.findBy…InForUpdate`) y la transición a vencida bloquea **solo la factura** (`OverdueInvoiceTransitionService.java:40`).
- **ShedLock:** `config/SchedulerLockConfig.java` (JDBC, `usingDbTime`, `defaultLockAtMostFor = PT30M`); tabla `shedlock` desde `V78`. Los tests de jobs no llaman al cron: llaman `run(LocalDate)`.
- **Relojes:** `Clock` inyectado y `app.timezone` en los `@Scheduled`; en tests `MutableClock` (`src/test/.../shared/time/MutableClock.java`, 435 clases lo usan) y `RawNowRule` (prohíbe `now()` crudo).
- **Alertas al personal:** el patrón vigente es publicar un evento de dominio y que un listener cree la notificación (`OverdueReceiptReviewAlerter` publica `PaymentReceiptReviewOverdueEvent`).
- **Migraciones:** última en `origin/develop` = **V150**; V151 en vuelo. Las de esta fase toman el siguiente libre **al abrir cada PR** (mirar `origin/develop` y `origin/master`); en esta spec se nombran M-1…M-4.
- **Autorización:** matriz `src/test/resources/security/authorization-matrix.csv` (cabecera `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,ownership,body`); `AuthorizationMatrixCompletenessTest` falla si un endpoint nuevo no tiene fila.
- **Front:** no existe página ni ítem "Corridas" (solo un `financialAccess.test.jsx:66` que asegura que otros roles no ven Cobranza/Corridas/Configuración).

## Lo que muestra el mockup (y esta spec respeta)

- **Alertas arriba:** reintentos agotados (causa y acción: "no hay precio… cargalo en Configuración"); "N fallidos se reintentan solos — próximo intento hoy 14:30, cada 30 minutos entre las 06:00 y las 22:00, hasta 5 veces"; "La emisión de octubre no corrió el 1/10" (el director ve **Simular emisión**; el administrativo ve "ya se avisó al director, que es quien la dispara"); borradores esperando revisión.
- **Tab Emisión mensual:** corridas reales y simulaciones; detalle con contadores que filtran (Todos / Emitida / No corresponde / Ya emitida / Fallida / Reintentos agotados), tabla por inscripción con motivo legible + código, intentos "2 de 5", próximo reintento y **Reintentar** por ítem.
- **Modo revisión:** borradores agrupados por carrera/curso y tipo con diferencia contra el mes anterior, selección por grupo, barra sticky con totales, **Aprobar y emitir N** con confirmación (monto y vencimiento, comentario opcional) y **Descartar** con motivo.
- **Simulación:** misma tabla sin selección; alertas de año sin vencimiento (fila "No se emite" fuera del total) y aumento atípico; para el director en "no corrió", **Emitir octubre**.
- **Tab Procesos nocturnos:** selector de noche (estado y duración) y **9 pasos** con procesados / omitidos / con error: Consistencia de cuentas · Sincronización con pasarelas · Vencimiento de pagos anuales · Detección de facturas vencidas · Recargos por mora · Estado de pago de inscripciones · Bajas al cierre de ciclo · Imputación del saldo a favor · Avisos. Badge rojo = noches con error. Texto: "Corre todos los días a las 03:00… Lo que falla se reprocesa la noche siguiente."
- **Roles:** el administrativo ve todo y reintenta; solo el director emite a mano.

## Decisiones que implementa

| ID | Qué | Paquete | Implementación al mergear |
|---|---|---|---|
| D-160 | Día 1 emite; reintentos en job aparte con tope y backoff; sin ventana 1-5 | 11b-1, 11b-2 | `implementada` |
| D-054, D-161, D-181 | Precio de la corrida original (día 1) para reintento, emisión manual y borradores aprobados tarde | 11b-2, 11b-4b, 11b-6 | `implementada` |
| D-055 | Vigía alerta al director; emisión manual con simulación previa | 11a-4, 11b-6 | `implementada` |
| D-052, D-194 | Modo REVIEW/DIRECT; DIRECT fijo hasta 11b | 11b-1 (DIRECT), 11b-4a (REVIEW) | `implementada` (D-194 se cierra al mergear 11b-4a) |
| D-222, D-110 | Borradores se aprueban en lote desde Corridas, por director o administrativo, sin `AuthorizationRequest` | 11b-4b | `implementada` |
| D-356 | Sin puente sobre `batch_execution_log`; 19c lee las tablas nuevas | 11a-1, 11b-1 | `implementada` (se verifica que ninguna lectura de corridas toca `batch_execution_log`) |
| D-226 | Pasarela apagada: paso de sincronización `NOT_APPLICABLE` | 11a-1 | `implementada` |
| D-436, D-437 | El recupero de avisos (`collection_reminder_run`) no cambia al pasar el job al pipeline | 11a-5 | `implementada` (regresión) |
| D-051, D-172 | Sin `if` en orquestadores; PIT ≥ 90 % en `billing.run.domain`/`policy` | todos | `implementada` |

Decisiones técnicas propias de esta spec. **Aprobadas por Gabriel el 28-oct-2026 y registradas** (DT-11-1, DT-11-3 y DT-11-10 en D-451; DT-11-2 en D-449; DT-11-6 y DT-11-7 en D-450; DT-11-4 en D-457; DT-11-5 en D-458; DT-11-8 en D-459; DT-11-9 en D-460):

| ID | Decisión | Motivo |
|---|---|---|
| DT-11-1 | Tres tablas para la noche: `nightly_billing_run` (una por día), `billing_run` (una por paso y noche) y `billing_run_item` **solo para omitidos y fallidos**; los procesados OK van como contador | "Una sola corrida registrada por día" literal; ~1.200 cuentas × 9 pasos ≈ 11k filas/noche ≈ 4M/año si se guardaran todas (Q11-5) |
| DT-11-2 | Un único `@Scheduled` nocturno (03:00) que recorre una lista ordenada de pasos (`BillingRunStepSequence`) y los barridos legados pierden su `@Scheduled` | Hoy dos crons a 1 minuto de distancia sin garantía de orden (la causa C7 de la propuesta) |
| DT-11-3 | Un paso no lee ni escribe `BatchExecutionLog`; el record de resultado de cada paso se adapta a `BillingRunStepOutcome` (candidatos/procesados/omitidos/fallidos + errores) | D-356 |
| DT-11-4 | Orden de locks único para todo lo que toca una inscripción: **inscripción → cuenta corriente → facturas por id ascendente → descuentos**. Cada paso por sujeto lo toma vía `SubjectLockSequence`; `OverdueInvoiceTransitionService` (hoy solo factura) deja de ser una excepción | Evita deadlock entre la emisión del día 1 y los pasos nocturnos / pagos |
| DT-11-5 | `ShedLock` con `lockAtMostFor = PT2H` en los tres jobs largos (nocturno, emisión, reintento: PT20M) y red final en la base: único `(business_date)` en `nightly_billing_run` y único por período en `monthly_invoice_run` real | PT30M por defecto se puede vencer a mitad de una corrida grande y dejar entrar a un segundo nodo; el lock evita trabajo repetido, la base evita datos repetidos |
| DT-11-6 | El paso `TERM_END_WITHDRAWAL` nace en 11a-2 con `SuspendedEnrollmentClosureService.closeFinishedCycles()` (hoy lo llama el job mensual al final) y 11a-6b lo reemplaza por el paso de 09e | El job mensual deja de cerrar ciclos; sin esto 11b-1 rompería el cierre |
| DT-11-7 | `BillingConfigurationAlertService.refresh(month)` (hoy llamado al final del job mensual) pasa a un hook posterior a la corrida mensual | Mismo motivo |
| DT-11-8 | Alertas = evento de dominio + listener que crea la notificación al director/administración (patrón `OverdueReceiptReviewAlerter`) y registro persistente de eventos (D-178) | Reintento al reiniciar, sin broker |
| DT-11-9 | Fecha de vencimiento al emitir = fecha real de emisión + días (D-057); el precio, de `pricing_date` de la corrida. Vale para reintento y para aprobación de borradores | D-057, D-054, D-181, propuesta 9.5 |
| DT-11-10 | Retención: `billing_run_item` y `monthly_invoice_run_item` 13 meses (job de purga con ShedLock en 11b-1) | Cubre el tablero anual; no crece sin límite |

## Flujos (spec funcional)

### F1. La noche (11a; D-356, D-160)
1. A las 03:00 el sistema abre **una** corrida nocturna con la fecha de negocio de Buenos Aires y ejecuta los pasos en orden: consistencia de cuentas → sincronización con pasarelas → vencimiento de pagos anuales → vencidas → recargos → estado de pago de inscripciones → bajas al cierre de ciclo → imputación del saldo a favor → avisos.
2. Cada paso registra procesados, omitidos y con error. Un alumno que falla en un paso queda salteado en los siguientes (`PREVIOUS_STEP_FAILED`) y no frena a los demás.
3. Un paso que termina con errores no corta; un paso que **falla entero** corta y avisa al director. Lo que quedó sin procesar se reprocesa la noche siguiente (los pasos son diarios e idempotentes).
4. Una cuenta cuyo saldo no coincide con sus movimientos queda fuera de los pasos siguientes y se avisa (no se corrige sola).
5. Si a las 06:00 no hay corrida nocturna del día, el director recibe el aviso.

Criterios:
- Dado el 7/10, cuando corre la noche, entonces hay exactamente un `nightly_billing_run` con fecha 7/10 y nueve `billing_run` (uno por paso) en el orden de arriba; el paso de pasarelas figura `NOT_APPLICABLE`.
- Dado un segundo disparo el mismo día (otro nodo, reinicio), entonces no se crea una segunda corrida ni se procesa nada dos veces.
- Dado un alumno con error en "Detección de vencidas", entonces en "Recargos" figura `SKIPPED/PREVIOUS_STEP_FAILED` y los otros alumnos siguen.
- Dado el paso 1 con la cuenta de Acosta inconsistente, entonces la cuenta no recibe vencimiento, recargo, imputación ni emisión ese día y el director recibe el aviso.
- Dado que a las 06:00 no hay corrida del día, entonces una sola alerta al director (no una por minuto).

### F2. Emisión del día 1 (11b-1, 11b-2; D-160, D-054)
1. El día 1 a las 04:00, **solo si la noche del día terminó** (completa o con errores), se abre una corrida mensual para el período con `pricing_date` = ese día.
2. Se recorre cada inscripción candidata (carrera y curso) en su propia transacción y se registra un ítem: `ISSUED`, `NOT_APPLICABLE` (con el código del plan: `SUSPENDED_OR_WITHDRAWN`, `INSTALLMENT_CAP_REACHED`, `ANNUAL_UPFRONT_CONFIRMED`…), `ALREADY_ISSUED` o `FAILED`.
3. Un ítem `FAILED` se reintenta solo cada 30 minutos entre las 06:00 y las 22:00, según las esperas configuradas (1, 3, 6, 12, 24 h; 5 intentos), con el precio del día 1 y sin duplicar. Al agotar los intentos pasa a `RETRIES_EXHAUSTED` y se avisa al personal con alumno, causa y enlace.
4. Si la noche del día 1 no terminó, la corrida queda `FAILED/NIGHTLY_BILLING_NOT_COMPLETED` y se avisa.

Criterios:
- Dado 50 candidatas el 1/10, cuando corre la emisión, entonces 45 `ISSUED`, 3 `NOT_APPLICABLE/SUSPENDED_OR_WITHDRAWN`, 2 `FAILED` con `next_retry_at = ahora + 1 h` y la corrida queda `COMPLETED_WITH_FAILURES`.
- Dado un aumento vigente desde el 3/10 y un ítem que se emite en el reintento del 4/10, entonces la cuota lleva el precio del 1/10 y vence el 14/10 (4/10 + 10; D-057, D-054).
- Dado un ítem `FAILED` cuyo cargo ya fue emitido por una emisión a demanda, cuando corre el reintento, entonces queda `ALREADY_ISSUED` y hay una sola factura.
- Dado un ítem con 5 intentos fallidos, entonces `RETRIES_EXHAUSTED`, una alerta, y el reintento automático no lo vuelve a tocar.
- Dado el 2 del mes sin corrida del día 1, entonces **no emite solo** (D-160) y hay una alerta al director.

### F3. Ver y reintentar (11b-3, 11b-F1; mockup)
El personal abre Corridas, ve las alertas, entra a una corrida, filtra por resultado y reintenta un ítem fallido o agotado; el reintento usa el mismo camino que el job y el precio del día 1.

Criterios: dado un ítem `RETRIES_EXHAUSTED` por precio faltante, cuando el administrativo carga el precio y pulsa Reintentar, entonces el ítem pasa a `ISSUED` con el precio del día 1 y suma un intento; dado un preceptor, 403; dado un ítem ya `ISSUED`, 409 `RUN_ITEM_NOT_RETRYABLE`.

### F4. Revisar y aprobar el mes (11b-4a, 11b-4b, 11b-F2; D-052, D-222, D-181)
1. Con el modo en REVIEW, la corrida deja los cargos como borradores y queda "esperando revisión"; nada llega al alumno.
2. El director o el administrativo ve los borradores por carrera/curso y tipo, con la diferencia contra el mes anterior, selecciona grupos y pulsa **Aprobar y emitir N** (resumen de monto y vencimiento, comentario opcional) o **Descartar** con motivo.
3. Al aprobar, cada borrador recibe número, fecha de emisión de hoy y vencimiento hoy + días; el precio es el del día 1 aunque entre un aumento antes.
4. Lo no seleccionado sigue en borrador. El día 5 sin aprobar, alerta.

Criterios:
- Dado 40 borradores y la aprobación de un grupo de 25, entonces esos 25 quedan emitidos, 15 siguen en borrador y **no se crea ningún `AuthorizationRequest`** (caso del registro D-222).
- Dado un borrador de $100 y un aumento a $120 el día 3, cuando se aprueba el día 5, entonces queda en $100 y vence el 15.
- Dado un descuento consumido por un borrador, cuando se descarta, entonces el consumo se devuelve y puede volver a generarse con un reintento manual.
- Dado un preceptor, 403; dado un borrador ya descartado en la lista, 409 `DRAFT_NOT_PENDING` sin aprobar los demás (la operación es todo o nada por lote).

### F5. Simulación y emisión de recuperación (11b-5, 11b-6; D-055, D-161)
1. El día 25 el sistema simula el mes siguiente sin crear nada; también a pedido. Alerta por año sin vencimiento (fila "No se emite"), precio faltante y aumento atípico.
2. Si el día 1 no corrió, el director ve la alerta, **simula con la fecha de hoy** (obligatorio) y emite a mano, con precio del día 1 y solo para el mes en curso.

Criterios: dado un director sin simulación previa del día, cuando pide emitir a mano, entonces 409 `MANUAL_ISSUANCE_REQUIRES_SIMULATION`; dado un pedido de otro mes, 409 `MANUAL_ISSUANCE_OUTSIDE_CURRENT_MONTH`; dado un administrativo, 403 (solo simula).

## Patrón de diseño usado

- **Template Method (`AbstractBillingRunStep`)**, reutilizado de V2-09/V2-18/V2-19b (los pasos ya existen como clases que recorren por páginas y aíslan por fila; acá se les da el esqueleto común: seleccionar sujetos → procesar cada uno en su transacción con los locks en orden → registrar). Alternativa descartada: cada paso con su propio bucle (es lo que hay hoy y por eso hay 4 formatos de resultado).
- **Pipeline ordenado como datos (`BillingRunStepSequence`)**: la lista de pasos es un bean con el orden declarado, no una cadena de llamadas; agregar el paso de 09d es una línea. Sin `if` en el orquestador (D-051): el "corre solo si el anterior terminó" es una `Policy` (`PreviousStepAllowsNextPolicy`).
- **State machine** (reutiliza la infraestructura de `InvoiceDocumentStatusStateMachine`): `NightlyBillingRunStatus`, `BillingRunStatus`, `MonthlyInvoiceRunStatus` (`RUNNING → COMPLETED | COMPLETED_WITH_FAILURES | AWAITING_REVIEW | FAILED`) y `MonthlyInvoiceRunItemResult` (`FAILED → ISSUED | ALREADY_ISSUED | NOT_APPLICABLE | RETRIES_EXHAUSTED`); estado × evento exhaustivo en tests (Estrategia §máquinas).
- **Policy / PolicySet** (reutilizado, `shared/domain/policy/`): `NightlyBillingCompletedTodayPolicy`, `PreviousStepAllowsNextPolicy`, `ManualIssuanceRequiresSimulationPolicy`, `ManualIssuanceWithinCurrentMonthPolicy`, `MonthlyInvoiceRunItemRetryRolePolicy`, `RunItemRetryableStatePolicy`, `DraftsPendingApprovalPolicy`.
- **Strategy por modo de emisión** (`DirectInvoiceIssuanceStrategy` / `DraftInvoiceIssuanceStrategy`, elegida desde `IssuanceMode` con un mapa, sin `if`): decide si el plan emite o deja borrador; las dos usan el mismo `InvoiceIssuingService`. Alternativa descartada: un booleano en el procesador.
- **Idempotent Receiver** (unicidad en la base + verificación con lock): ver "Idempotencia" más abajo.
- **Use Case / Operation** (convención del repo): `RetryMonthlyInvoiceRunItemUseCase`, `ApproveDraftInvoicesUseCase`, `DiscardDraftInvoicesUseCase`, `SimulateMonthlyInvoiceRunUseCase`, `RunManualMonthlyInvoiceIssuanceUseCase`; la aprobación pasa por el pipeline de operaciones (`APPROVE_DRAFT_INVOICES`, `Arquitectura y patrones` línea 221).
- **Domain Events + registro persistente (D-178)** para las alertas y para lo posterior a la emisión.
- **Naming:** acción + objeto (`runNightlyBillingSteps`, `issueMonthlyInvoicesForRunItem`, `retryFailedMonthlyInvoiceRunItems`); prohibido `process`/`issue`/`apply` sueltos. Todo en inglés, sin comentarios.

## Diseño técnico

### Paquetes (módulo `billing.run`, nuevo)

```
billing/run/domain/     NightlyBillingRun, BillingRun, BillingRunItem, BillingRunStep (enum), BillingRunStatus,
                        MonthlyInvoiceRun, MonthlyInvoiceRunItem, MonthlyInvoiceRunItemAttempt, MonthlyInvoiceRunItemResult,
                        MonthlyInvoiceRunStatus, BillingRunMode (REAL, SIMULATION), RunItemDecisionCode
billing/run/policy/     las Policies de arriba
billing/run/step/       AbstractBillingRunStep + 9 pasos (adaptan las clases existentes de billing.collections.operation)
billing/run/service/    NightlyBillingRunner, BillingRunStepSequence, MonthlyInvoiceRunItemProcessor, MonthlyInvoiceRunOpener,
                        MonthlyInvoiceRunRetrier, DraftInvoiceApprover, MonthlyInvoiceSimulator, MissedRunDetector, RunRetentionPurger
billing/run/job/        NightlyBillingJob, MonthlyInvoiceIssuanceJob, FailedInvoiceRetryJob, MissedBillingRunAlertJob,
                        MonthlyInvoiceSimulationJob (día 25), RunRetentionPurgeJob
billing/run/controller/ BillingRunController, MonthlyInvoiceRunController
billing/run/api/        BillingRunAlertSummary, NightlyBillingStatusReader (lo consume V2-19c sin tocar tablas)
```

`billing.run` depende de `billing.collections.operation`, `billing.invoice`, `billing.account`, `billing.configuration` y `billing.planning`; nadie depende de `billing.run` salvo 19c vía `billing.run.api`. Hay que agregarlo a `docs/context/modules.md` y a la línea base de Modulith si aparece una violación nueva (no se agrandan violaciones existentes).

### Tablas (migraciones M-1…M-4)

```sql
-- M-1 (11a-1)
create table nightly_billing_run (
  id bigserial primary key, business_date date not null, status varchar(30) not null,
  trigger varchar(12) not null, started_at timestamp not null, finished_at timestamp,
  constraint uq_nightly_billing_run_date unique (business_date));
create table billing_run (
  id bigserial primary key, nightly_billing_run_id bigint not null references nightly_billing_run(id),
  step varchar(40) not null, status varchar(30) not null, candidates int not null default 0, processed int not null default 0,
  skipped int not null default 0, failed int not null default 0, not_applicable_code varchar(40),
  started_at timestamp, finished_at timestamp,
  constraint uq_billing_run_step unique (nightly_billing_run_id, step),
  constraint ck_billing_run_counts check (candidates >= 0 and processed >= 0 and skipped >= 0 and failed >= 0));
create table billing_run_item (
  id bigserial primary key, billing_run_id bigint not null references billing_run(id),
  subject_type varchar(30) not null, subject_id bigint not null, status varchar(12) not null,
  decision_code varchar(60), error_code varchar(60), message varchar(500),
  constraint uq_billing_run_item_subject unique (billing_run_id, subject_type, subject_id),
  constraint ck_billing_run_item_status check (status in ('SKIPPED','FAILED')));
-- M-2 (11b-1)
create table monthly_invoice_run (
  id bigserial primary key, period date not null, mode varchar(12) not null, issuance_mode varchar(10) not null,
  business_date date not null, pricing_date date not null, status varchar(30) not null, trigger varchar(12) not null,
  configuration_version_id bigint, started_at timestamp not null, finished_at timestamp);
create unique index uq_monthly_invoice_run_real_period on monthly_invoice_run(period) where mode = 'REAL' and status <> 'FAILED';
create table monthly_invoice_run_item (
  id bigserial primary key, monthly_invoice_run_id bigint not null references monthly_invoice_run(id),
  enrollment_type varchar(10) not null, enrollment_id bigint not null, result varchar(20) not null,
  decision_code varchar(60), error_code varchar(60), message varchar(500), attempts int not null default 0,
  next_retry_at timestamp, invoice_ids bigint[],
  constraint uq_monthly_invoice_run_item unique (monthly_invoice_run_id, enrollment_type, enrollment_id));
create index ix_monthly_invoice_run_item_retry on monthly_invoice_run_item(next_retry_at) where result = 'FAILED';
-- M-3 (11b-2)
create table monthly_invoice_run_item_attempt (
  id bigserial primary key, monthly_invoice_run_item_id bigint not null references monthly_invoice_run_item(id),
  attempt_number int not null, attempted_at timestamp not null, result varchar(20) not null, error_code varchar(60), message varchar(500),
  constraint uq_run_item_attempt unique (monthly_invoice_run_item_id, attempt_number));
-- M-4 (11b-4a): marca de lote de borrador
alter table invoice add column monthly_invoice_run_id bigint references monthly_invoice_run(id);
create index ix_invoice_run_draft on invoice(monthly_invoice_run_id) where document_status = 'DRAFT';
```

Los montos no negativos y los CHECK siguen la convención del repo (sin montos negativos). Nombres de columna de `invoice` a confirmar contra el esquema vigente al abrir M-4.

### Contrato de un paso

```java
public abstract class AbstractBillingRunStep<S> {
    public abstract BillingRunStep step();
    protected abstract Page<S> selectSubjectsAfter(Long lastId, LocalDate businessDate);
    protected abstract BillingRunItemOutcome processSubject(S subject, LocalDate businessDate);
    public final BillingRunStepOutcome runStepForBusinessDate(BillingRun run, LocalDate businessDate) { }
}
public sealed interface BillingRunItemOutcome { record Done(), Skipped(String code), Failed(String errorCode, String message) }
```

El template cuenta `Done` sin guardar fila y guarda `Skipped`/`Failed` en `billing_run_item`; un error de página (la selección falla) marca el paso `FAILED` y corta. Cada paso existente se **adapta** sin reescribirlo: el paso llama a `OverdueInvoiceDetectionStep`/`LateFeeAccrualStep`/… y traduce su record de resultado a `BillingRunStepOutcome` (los records legados se conservan para sus tests hasta que 19c/V2-12 los reemplacen).

### Endpoints

| Método y ruta | Paquete | Roles | Notas |
|---|---|---|---|
| `GET /billing-runs?from=&to=` | 11a-1 | DIRECTOR, ADMINISTRATIVO | noches con estado, duración y badge de errores |
| `GET /billing-runs/{nightlyRunId}` | 11a-1 | ídem | pasos con procesados/omitidos/con error |
| `GET /billing-runs/{nightlyRunId}/steps/{step}/items` | 11a-1 | ídem | solo omitidos y fallidos |
| `POST /billing-runs/executions` | 11a-4 (si Q11-8 = sí) | DIRECTOR | corre la noche de hoy si no existe |
| `GET /billing-run-alerts` | 11a-4, 11b-3 | DIRECTOR, ADMINISTRATIVO | alertas de arriba (nocturnas y mensuales) |
| `GET /monthly-invoice-runs?period=` · `GET /monthly-invoice-runs/{id}` | 11b-3 | DIRECTOR, ADMINISTRATIVO | contadores por resultado |
| `GET /monthly-invoice-runs/{id}/items?result=` | 11b-3 | ídem | motivo legible + código, intentos, próximo reintento |
| `POST /monthly-invoice-runs/{id}/items/{itemId}/retries` | 11b-3 | DIRECTOR, ADMINISTRATIVO | `FAILED` o `RETRIES_EXHAUSTED` |
| `GET /monthly-invoice-runs/{id}/draft-invoices` | 11b-4a | ídem | agrupado por carrera/curso y tipo, con diferencia contra el mes anterior |
| `POST /monthly-invoice-runs/{id}/draft-invoices/approvals` | 11b-4b | ídem (D-110) | body: ids o grupo, comentario; con `Idempotency-Key` |
| `POST /monthly-invoice-runs/{id}/draft-invoices/discards` | 11b-4b | ídem | body: ids, motivo |
| `POST /monthly-invoice-runs/simulations` | 11b-5 | ídem | body: período; la fecha es la de hoy |
| `POST /monthly-invoice-runs/manual-issuances` | 11b-6 | **solo DIRECTOR** | body: período, `simulationRunId` |

Todos son filas nuevas de la matriz de autorización (Q12): `ALUMNO/DOCENTE/PRECEPTOR/anonymous = DENY`, `ADMINISTRATIVO/DIRECTOR = ALLOW` salvo `manual-issuances` (`ADMINISTRATIVO = DENY`). Sin `ownership`. El front de gestión no expone nada al alumno.

### Idempotencia, locks y relojes

- **Un solo disparo por día/mes:** ShedLock (DT-11-5) + único `(business_date)` en `nightly_billing_run` + único parcial de período real en `monthly_invoice_run`. El segundo intento no es error: se registra `info` y se sale.
- **Un solo ítem por inscripción y corrida:** único `(monthly_invoice_run_id, enrollment_type, enrollment_id)`.
- **Una sola factura por cargo:** protocolo 9.4 ya implementado (lock de inscripción + `charge_key` + único parcial en la base); el reintento y la emisión manual pasan por el mismo `MonthlyInvoiceRunItemProcessor`. Un borrador **conserva** la `charge_key` viva (si no, un reintento duplicaría el cargo).
- **Orden de locks (DT-11-4):** inscripción → cuenta corriente → facturas por id ascendente → descuentos. `SubjectLockSequence` lo centraliza; un test de arquitectura impide `findByIdForUpdate` de facturas fuera de ese orden en `billing.run.step`.
- **Aprobación en lote:** ordena los ids de factura ascendente, bloquea cuenta por cuenta (ordenadas por id) y emite en una sola transacción por lote de hasta 200; `Idempotency-Key` guarda la respuesta (doble clic).
- **Relojes:** todo job es `run()` → `run(LocalDate.now(clock))`; el cron no se prueba ejecutándolo sino parseándolo (`CronExpression.next`); la hora del reintento sale de `LocalDateTime.now(clock)`; `RawNowRule` vigente.

### Observabilidad

- `info`: `Proceso nocturno iniciado/finalizado: fecha, estado, pasos, duracion`; por paso `paso, candidatos, procesados, omitidos, fallidos, duracion`; `Corrida mensual: periodo, modo, candidatas, emitidas, noCorresponde, yaEmitidas, fallidas`; reintento `item, intento, resultado, proximoReintento`.
- `warn`: omitido por inconsistencia (`cuenta, diferencia`); `PREVIOUS_STEP_FAILED`; disparo duplicado ignorado; reintentos agotados; borradores sin aprobar al día 5.
- `error`: paso `FAILED` (corta); corrida `FAILED`.
- Métricas: `billing_run_items_total{step,status,code}`, `billing_run_duration_seconds{step}`, `monthly_invoice_run_items_total{result,code}`, `monthly_invoice_run_retries_total{result}`, `billing_run_last_success_epoch{job}` (gauge para alertar "no corrió").
- Alertas al personal (DT-11-8): `NightlyBillingRunFailedEvent`, `NightlyBillingRunMissedEvent`, `MonthlyInvoiceRunMissedEvent`, `MonthlyInvoiceItemRetriesExhaustedEvent`, `DraftInvoicesAwaitingReviewEvent`, `InconsistentAccountDetectedEvent`.
- Soporte responde "¿por qué García no recibió la cuota?" mirando `monthly_invoice_run_item.decision_code` y, para mora, `billing_run_item` del paso.

## Componentes a usar (front; contra `docs/context/components.md` y el mockup)

`PageContainer`, `TopHeader`, `GlassCard` + `Table` (cards < 768 px), `StatusPill` (Reintentos agotados/Fallida/Emitida/No corresponde/Ya emitida), `Tabs segmented` (Emisión mensual · Procesos nocturnos), `StatCard` clickeable como filtro (`aria-pressed`), `Button` (`gradient` único por vista), `Select` de noche, `ModalMotivo` para descartar, `Dialog` de confirmación para emitir en lote, `EmptyState`, `Skeleton`, `toast`. **Componentes nuevos (ya anotados en el mockup):** `MonthlyInvoiceRunItemsTable` y `DraftInvoiceBatchBar` (selección por grupo con barra sticky); el listado de pasos nocturnos reutiliza `Table` sin componente nuevo. Hooks React Query por tab con estado de error y reintento (pendiente del `ux-advisor` posterior). Todo texto al usuario en castellano; los códigos (`PRICE_NOT_CONFIGURED`) se muestran como secundario con el motivo legible primero.

## Tests (Definition of Ready: casos concretos por paquete)

Niveles: U = unitario, P = propiedades jqwik, IT = integración Testcontainers, C = concurrencia con hilos reales, K = Karate, F = front (Vitest/Testing Library). Todo reloj con `MutableClock`.

### 11a-1 Registro y orquestador con la mora
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| a1 | Corre la noche del 7/10 | 1 `nightly_billing_run`, 9 `billing_run` en orden, pasarela `NOT_APPLICABLE/GATEWAY_DISABLED` | IT |
| a2 | Segundo disparo del mismo día (mismo y otro hilo) | 1 sola corrida; la segunda sale con `info`; contadores sin duplicar | C |
| a3 | Un alumno falla en vencidas | `billing_run_item FAILED`; el resto procesado; paso `COMPLETED_WITH_ERRORS` | IT |
| a4 | El paso falla entero (selección lanza) | paso `FAILED`, noche `FAILED`, los siguientes no corren, evento de alerta | IT |
| a5 | Estado × evento de las tres máquinas (noche, paso) | todas las combinaciones, válidas e inválidas | U |
| a6 | `PreviousStepAllowsNextPolicy` | permite tras `COMPLETED`/`COMPLETED_WITH_ERRORS`, deniega tras `FAILED` | U |
| a7 | El barrido legado ya no tiene `@Scheduled` | ArchUnit: único `@Scheduled` de billing nocturno = `NightlyBillingJob` | U |
| a8 | Cron `0 0 3 * * *` en `America/Argentina/Buenos_Aires` con `MutableClock` | próximo disparo 03:00 local, también el 1/11 (cambio de mes) y el 29/2 | U |
| a9 | Resultado del paso de vencidas = el del barrido legado para el mismo escenario | mismas facturas `OVERDUE` y mismos recargos (regresión) | IT |
| a10 | Ninguna lectura de corridas toca `batch_execution_log` | consulta a las tablas nuevas únicamente (D-356) | U |
| a11 | `GET /billing-runs` | 200 para DIRECTOR/ADMINISTRATIVO, 403 PRECEPTOR | K |
| a12 | PIT ≥ 90 % `billing.run.domain` y `billing.run.policy` | umbral D-172 | PIT |

### 11a-2 Cumplimiento, foto diaria, cierre de ciclo e imputación
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| b1 | Noche con inscripciones activas y pausadas | el cumplimiento corre sobre `ENROLLED`/`PAUSED` como hoy | IT |
| b2 | El cumplimiento falla pero la foto debe tomarse | la foto se toma igual (hoy está en un `finally`); queda `COMPLETED_WITH_ERRORS` | IT |
| b3 | Foto del día dos veces | una sola fila por `(fecha, moneda, alcance)` | IT |
| b4 | `ACCOUNT_CREDIT_ALLOCATION` con saldo a favor y 2 facturas | imputa la más vencida primero, facturas completas; sin `autoApplyCreditBalance` no imputa | IT |
| b5 | Paso de imputación contra un pago que llega en la misma noche | sin deadlock ni doble imputación | C |
| b6 | `TERM_END_WITHDRAWAL` con `closeFinishedCycles()` | mismo resultado que cuando lo llamaba el job mensual; idempotente corrido todos los días | IT |
| b7 | Desaparece el cron de las 03:01 | ArchUnit | U |
| b8 | Sin política de cobranzas vigente | paso `NOT_APPLICABLE/NO_LATE_PAYMENT_POLICY` (hoy: warn y return) | IT |
| b9 | Orden de locks: imputación y pago simultáneos sobre la misma cuenta | termina en orden inscripción → cuenta → facturas | C |

### 11a-3 Consistencia de cuentas
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| c1 | Cuenta con saldo ≠ Σ movimientos (diferencia 35.000,00) | ítem `SKIPPED/INCONSISTENT_ACCOUNT`, evento al director, la cuenta no se toca en los pasos siguientes | IT |
| c2 | Factura emitida sin débito / pago aprobado sin crédito | detectado con código propio | IT |
| c3 | `charge_key` duplicada viva | detectado | IT |
| c4 | Estado de cobro guardado ≠ esperado desde importes, vencimiento y gracia | detectado, alumno fuera | IT |
| c5 | Problema global (todas inconsistentes) | el paso corta y la noche queda `FAILED` | IT |
| c6 | Mismas consultas que `BillingInvariantChecker` | el verificador de tests y el paso de producción comparten las consultas (una sola fuente) | U |
| c7 | Cuenta sana | ningún ítem, contadores en 0 omitidos | IT |

### 11a-4 Continuidad, vigía y alertas
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| d1 | Alumno `FAILED` en el paso 4 | `SKIPPED/PREVIOUS_STEP_FAILED` en 5-9, los demás siguen | IT |
| d2 | 06:00 sin corrida nocturna del día | 1 `NightlyBillingRunMissedEvent`; segundo disparo del vigía no repite | IT |
| d3 | 06:00 con corrida `FAILED` | alerta de "falló", no de "no corrió" | IT |
| d4 | La noche terminó con errores | alerta "terminó con errores" con enlace | IT |
| d5 | `NightlyBillingCompletedTodayPolicy` | permite `COMPLETED`/`COMPLETED_WITH_ERRORS` de hoy, deniega ausente/`FAILED`/de ayer | U |
| d6 | Fin de semana, feriado | la noche corre todos los días; el vigía también | U |
| d7 | `GET /billing-run-alerts` | roles correctos | K |

### 11a-5 Avisos como paso
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| e1 | La noche del lunes corre y el job estuvo caído viernes y sábado | recupera como hoy (D-436, tope 3 días hábiles) y un solo resumen (D-437) | IT |
| e2 | Falla la lista "Para contactar" | el paso termina con error y los avisos igual se planificaron | IT |
| e3 | Desaparece el cron de las 05:00 | ArchUnit | U |
| e4 | Doble disparo | `collection_reminder_run` y unicidad alumno-día sin cambios | C |

### 11a-6a/b/c Pasos que llegan después
Cada paquete: el paso nuevo aparece en `GET /billing-runs/{id}` con contadores; el caso de uso previo deja de llamarse desde su origen; regresión de la tabla de V2-09d/09e/V2-08 correspondiente (no se repiten acá). 6c: vence un documento anual sin pago iniciado y libera los meses; con pago iniciado espera.

### 11a-F Front "Procesos nocturnos"
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| f1 | Noche con un paso con error | fila del paso en rojo con el motivo; badge del tab = noches con error | F |
| f2 | Selector de noche | cambia la tabla sin recargar | F |
| f3 | Paso `NOT_APPLICABLE` | se muestra "No aplica: pasarela desactivada" | F |
| f4 | Estados cargando/error/vacío | `Skeleton`, error con reintento, `EmptyState` | F |
| f5 | Administrativo y director ven lo mismo; preceptor no ve el ítem | | F |

### 11b-1 Corrida mensual DIRECT
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| g1 | 50 candidatas el 1/10 (45 emitidas, 3 suspendidas, 2 con falla) | contadores 45/3/0/2; `COMPLETED_WITH_FAILURES`; `decision_code` del plan en cada ítem | IT |
| g2 | La noche del día no terminó | corrida `FAILED/NIGHTLY_BILLING_NOT_COMPLETED` y alerta | IT |
| g3 | Dos disparos el día 1 (dos nodos) | una sola corrida real del período; cero facturas duplicadas | C |
| g4 | El día 2 con el cron | no emite (D-160) | IT |
| g5 | Ya emitida por alta tardía | `ALREADY_ISSUED` con la factura existente | IT |
| g6 | Carrera + curso candidatos | ambos tipos con su `enrollment_type` | IT |
| g7 | El modo vigente es REVIEW pero 11b-4a no está | se emite DIRECT (D-194) | IT |
| g8 | Orden de locks: emisión y pago de la misma inscripción a la vez | sin deadlock (30 ejecuciones) | C |
| g9 | Cierre de ciclos y alertas de configuración ya no cuelgan del job mensual | `closeFinishedCycles` en la noche, `refresh(month)` como hook posterior | IT |
| g10 | Desaparece `MonthlyInstallmentIssuanceJob` y la ventana 1-5; sus tests (`ChargeSequenceTest#jobFailingOnDayOne…`) migran | los casos pasan sobre el job nuevo | IT |
| g11 | Corrida de 10.000 inscripciones | memoria acotada (páginas de 200), una transacción por ítem | IT |
| g12 | Purga de ítems > 13 meses | borra ítems, deja la corrida | IT |

### 11b-2 Reintentos
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| h1 | Falla el día 1 a las 04:00 | `next_retry_at` = +1 h; a las 06:00 corre el job | IT |
| h2 | Backoff 1, 3, 6, 12, 24 h | cada intento deja su `attempt` y el próximo `next_retry_at` correcto | IT |
| h3 | Quinto fallo | `RETRIES_EXHAUSTED` + evento; el job no lo vuelve a tomar | IT |
| h4 | Aumento desde el 3/10, reintento el 4/10 | precio del 1/10; vence 14/10 (D-054, D-057) | IT |
| h5 | Reintento y emisión a demanda a la vez | una sola factura; el ítem queda `ALREADY_ISSUED` | C |
| h6 | Reintento y job principal a la vez | idem | C |
| h7 | Fuera de 06:00-22:00 | el job no toma ítems | U |
| h8 | El plan ahora no emite (el alumno se suspendió) | ítem `NOT_APPLICABLE/SUSPENDED_OR_WITHDRAWN` | IT |
| h9 | Propiedad: para cualquier secuencia de fallos y reintentos | `attempts <= maxRetryAttempts` y a lo sumo una factura por `charge_key` | P |
| h10 | Configuración con 0 reintentos | pasa directo a `RETRIES_EXHAUSTED` | U |

### 11b-3 API y reintento manual
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| i1 | Reintentar `RETRIES_EXHAUSTED` después de cargar el precio | `ISSUED`, intento +1, precio del día 1 | IT |
| i2 | Reintentar un `ISSUED` | 409 `RUN_ITEM_NOT_RETRYABLE` | K |
| i3 | Doble clic con la misma `Idempotency-Key` | una sola emisión | C |
| i4 | Roles: DIRECTOR y ADMINISTRATIVO 200, PRECEPTOR/ALUMNO 403 | filas de la matriz de autorización | K |
| i5 | Filtro `result=FAILED` y contadores | coinciden con la tabla | K |
| i6 | `GET` de ítems con paginación | orden estable | IT |

### 11b-4a Crear borradores (REVIEW)
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| j1 | Modo REVIEW | facturas `DRAFT` sin número ni débito, corrida `AWAITING_REVIEW`, ítem `ISSUED` con ids | IT |
| j2 | El borrador retiene `charge_key` | un reintento no duplica | IT |
| j3 | Agrupación por carrera/curso y tipo + diferencia con el mes anterior | totales y diferencia correctos, también sin mes anterior | IT |
| j4 | Descuento del borrador | consumo reservado una sola vez | IT |
| j5 | Estrategias `DIRECT`/`REVIEW` | mismo plan, distinto resultado | U |

### 11b-4b Aprobar en lote y descartar
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| k1 | 40 borradores, se aprueba un grupo de 25 | 25 emitidos con número y débito, 15 siguen `DRAFT`, **0 `AuthorizationRequest`** (D-222) | IT |
| k2 | $100 y aumento a $120 el día 3, aprobación el 5 | $100, vence el 15 (D-181, D-057) | IT |
| k3 | Descartar con motivo | `DISCARDED`, `charge_key` liberada, consumo del descuento devuelto (`releaseDiscountConsumption`) | IT |
| k4 | Doble aprobación del mismo lote (dos hilos) | una sola emisión por borrador | C |
| k5 | Aprobar mientras otro descarta uno de los ids | lote completo falla con 409 sin emitir ninguno | C |
| k6 | Aprobación a la vez que un pago a la misma cuenta | sin deadlock; orden de locks respetado | C |
| k7 | Día 5 con borradores | `DraftInvoicesAwaitingReviewEvent` una vez por día | IT |
| k8 | Roles | DIRECTOR y ADMINISTRATIVO 200; PRECEPTOR 403 | K |
| k9 | Corrida pasa a `COMPLETED` cuando no quedan borradores | | U |
| k10 | Aprobación con vencimiento hoy + días | `DUE_DATE_BEFORE_ISSUE_DATE` nunca ocurre | P |

### 11b-5 Simulación
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| l1 | Simulación del mes siguiente el 25/9 | misma tabla de ítems, **0 facturas, 0 movimientos, 0 consumos** | IT |
| l2 | Año sin vencimiento configurado | fila "No se emite" `TERM_NOT_CONFIGURED`, fuera del total, alerta | IT |
| l3 | Precio faltante | alerta con la carrera | IT |
| l4 | Aumento atípico | alerta cuando supera el umbral (Q11-7) | U |
| l5 | Simulación y corrida real del mismo período | no chocan (el único es solo para `REAL`) | IT |
| l6 | Job del 25 repetido | una simulación por día; la última manda | IT |
| l7 | Simulación con un descuento con cupo | no consume cupo | IT |

### 11b-6 Vigía y emisión manual
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| m1 | El 1/10 no corrió; el 2/10 | no emite solo; alerta al director a las 06:00 | IT |
| m2 | Emisión manual sin simulación del día | 409 `MANUAL_ISSUANCE_REQUIRES_SIMULATION` | K |
| m3 | Emisión manual de otro mes | 409 `MANUAL_ISSUANCE_OUTSIDE_CURRENT_MONTH` | K |
| m4 | Aumento desde el 2, emisión manual el 3 | precio del día 1 (D-161) | IT |
| m5 | Administrativo | 403 en `manual-issuances`, 200 en `simulations` | K |
| m6 | Manual y job principal a la vez | una sola corrida real por período | C |
| m7 | Manual sin noche completa | 409 `NIGHTLY_BILLING_NOT_COMPLETED` (o la corre el director, Q11-8) | IT |
| m8 | `MissedBillingRunAlertJob` el mismo día repetido | una sola alerta | IT |

### Fronts 11b-F1, F2, F3
| # | Escenario | Esperado | Nivel |
|---|---|---|---|
| n1 | Escenario "con fallos" | alertas de reintentos agotados y de "se reintentan solos" con el próximo intento | F |
| n2 | Contadores filtran la tabla; "Todos" `aria-pressed` | | F |
| n3 | Reintentar un ítem | toast y la fila pasa a Emitida | F |
| n4 | Modo revisión: selección por grupo, barra sticky con totales, Deseleccionar todo | | F |
| n5 | Aprobar y emitir N | Dialog con monto y vencimiento; confirma; EmptyState final | F |
| n6 | Descartar | `ModalMotivo` exige motivo | F |
| n7 | Escenario "no corrió" | director ve Simular y Emitir; administrativo ve el aviso sin botón | F |
| n8 | Simulación | fila "No se emite" fuera del total | F |
| n9 | E2E selectivo (Q14a): día 1 con un fallo → reintento → aprobar lote | Playwright contra backend real | E2E |

## Partición en paquetes y orden

Orden: **11a-1 → 11a-2 → 11a-3 → 11a-4**; 11a-5 en paralelo con 11a-2 (toca otro paso); 11a-F tras 11a-4; **11b-1 tras 11a-2** → 11b-2 → 11b-3 → 11b-4a → 11b-4b; 11b-5 y 11b-6 (tras 11a-4) en paralelo; 11b-F1 tras 11b-3; 11b-F2 tras 11b-4b; 11b-F3 tras 11b-6. 11a-6a/b/c se lanzan cuando mergea 09d / 09e / V2-08, sin bloquear nada. Las migraciones son seriales (M-1 en 11a-1, M-2 en 11b-1, M-3 en 11b-2, M-4 en 11b-4a): una por vez mirando `origin/develop` y `origin/master`. 11a-2 toca el mismo barrido de las 03:01 que 09d: si 09d no mergeó, 11a-2 espera o la rebasa el orquestador.

Cada paquete cumple la regla de valor por PR: entrega algo observable (API consultable o pantalla), no infraestructura sola.

## Verificación

1. Localmente: `mvn verify` de billing (unitarios, IT, ArchUnit, Modulith), Karate de los endpoints nuevos, PIT del módulo, `npm test` y lint del front; correr la CI local completa antes de abrir cualquier PR.
2. A mano, con el backend real y `MutableClock` simulado por el perfil de pruebas: avanzar al 1/10 03:00 → ver una noche con 9 pasos → 04:00 ver la corrida con ítems → forzar un fallo → ver el reintento a las 06:00 → agotar → alerta → reintentar a mano → aprobar un grupo de borradores → descartar otro.
3. Revisar que no queda ningún `@Scheduled` de los barridos legados, que `batch_execution_log` no recibe filas de los pasos migrados y que las filas nuevas de `authorization-matrix.csv` están.
4. Reporte de QA endpoint por endpoint antes de mergear (regla de fase); gaps a la Deuda técnica.

## Definición de hecho (además de §4 de la Estrategia de pruebas)

- Tabla de tests del paquete implementada, incluido el caso concurrente real cuando la tabla dice C.
- D-356 verificada (ninguna lectura de corridas toca `batch_execution_log`).
- Filas de matriz de autorización para cada endpoint; migración con el número libre al momento del PR.
- `docs/context/modules.md` y `docs/billing/policy-catalog.md` actualizados con el módulo `billing.run` y las Policies nuevas.
- Sin comentarios ni javadoc; identificadores en inglés; textos al usuario en castellano.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| **Inversión de locks** entre pasos nocturnos (`OverdueInvoiceTransitionService` bloquea solo la factura, `OverdueInvoiceTransitionService.java:40`) y la emisión (inscripción → cuenta) o un pago | DT-11-4: `SubjectLockSequence`, test de arquitectura y tests C b9, g8, k6 |
| ShedLock `PT30M` vence en una corrida larga y entra un segundo nodo | `lockAtMostFor` PT2H + únicos en la base (DT-11-5); test C a2/g3 |
| Mover `closeFinishedCycles()` de "días 1-5, después de emitir" a "todas las noches, antes de emitir" cambia el momento de las bajas | DT-11-6 + test b6 (idempotente y equivalente); confirmar con Gabriel en la revisión del PR de 11a-2 |
| 09d está tocando el barrido de las 03:01 | 11a-2 espera su merge; si no, el orquestador ordena la rebase |
| V2-08 no tenía spec | superado: el vencimiento del pago anual (V2-08d) ya existía y 11a-6c solo lo engancha como paso nocturno |
| Volumen del registro | DT-11-1 (solo omitidos/fallidos) y DT-11-10 (purga 13 meses) |
| Modo REVIEW deja todo en borrador y nadie aprueba | alerta día 5 y diaria hasta aprobar (Q11-6); D-194 mantiene DIRECT hasta 11b-4a |
| Tests legados que afirman sobre `BatchExecutionLog` y la ventana 1-5 | g10: migrar cada uno, no borrarlos |
| Violaciones nuevas de Modulith por `billing.run` | exponer solo `billing.run.api`; no agrandar la línea base |
| Evento por factura al aprobar 1.200 borradores satura el registro de eventos | lotes de 200 y `InvoiceIssuedEvent` ya idempotente; medir en el QA del paquete |

## Preguntas abiertas para Gabriel (con recomendación)

1. **Q11-1 Paso "Sincronización con pasarelas" con la pasarela apagada (D-226).** (a) Registrarlo `NOT_APPLICABLE` y mostrarlo así; (b) ocultarlo. **Recomiendo (a):** el mockup aprobado lo muestra y V2-05 lo activa sin tocar la pantalla. **Respondida 28-oct-2026: el paso de pasarelas se registra NOT_APPLICABLE por D-226 (D-447).**
2. **Q11-2 Si la noche del día 1 terminó con errores, ¿la emisión corre?** (a) Sí, y los alumnos con error en pasos de estado quedan `FAILED/PREVIOUS_STEP_FAILED` (reintentables, no se les emite con estado viejo); (b) no, solo con noche limpia. **Recomiendo (a):** (b) frena a 1.200 alumnos por uno; (a) mantiene la regla "un alumno no frena a los demás". **Respondida 28-oct-2026: la emisión del día 1 corre aunque falle un paso de la noche; los alumnos con paso fallido quedan FAILED/PREVIOUS_STEP_FAILED y reintentables (D-448).**
3. **Q11-3 Corte de crons.** (a) En cada paquete se borra el `@Scheduled` legado (sin flag); (b) convivencia con un flag. **Recomiendo (a):** no hay datos productivos (memoria del 9-oct) y dos corridas a la vez es peor que un corte limpio. **Respondida 28-oct-2026: los crons legados se borran en cada paquete, sin flag (D-449).**
4. **Q11-4 Cierre de ciclos de suspendidos** pasa de "días 1-5 tras emitir" a "todas las noches" (DT-11-6). ¿Aceptás el cambio de momento? **Recomiendo sí:** 09e define la baja como parte del estado diario; verificarlo con el test b6. **Respondida 28-oct-2026: el cierre de ciclos corre todas las noches (D-450).**
5. **Q11-5 Qué se guarda por alumno en la noche.** (a) Solo omitidos y fallidos + contadores; (b) una fila por alumno y paso. **Recomiendo (a):** ~4M filas/año con (b) y el mockup solo pide contadores y motivos de lo que no pasó. **Respondida 28-oct-2026: el registro guarda solo omitidos y fallidos, más contadores (D-451).**
6. **Q11-6 Borradores sin aprobar:** alerta el día 5 y luego cada día hábil hasta aprobar; nunca se emiten solos. ¿OK? **Recomiendo sí** (propuesta §9.7 pide solo el día 5; sin repetición se olvida). **Respondida 28-oct-2026: alerta el día 5 y luego cada día hábil; los borradores nunca se emiten solos (D-452).**
7. **Q11-7 "Aumento atípico" de la simulación:** ¿qué umbral? **Recomiendo** alertar si el total emitido por carrera/curso sube más de 15 % contra el mes anterior comparable (constante en código por ahora, configurable en V2-16 si se pide). **Respondida 28-oct-2026: aumento atípico: más de 15 % contra el mes anterior comparable (D-453).**
8. **Q11-8 "Correr proceso nocturno ahora".** Si el servidor estuvo caído a las 03:00 del día 1, la emisión manual exige noche completa (m7). (a) Endpoint solo-director para correr la noche, sin botón; (b) permitir emitir sin noche completa; (c) botón en pantalla. **Recomiendo (a):** (b) emitiría a suspendidos, (c) no está en el mockup aprobado. **Respondida 28-oct-2026: endpoint solo-director para correr la noche, sin botón (D-454).**
9. **Q11-9 Modo REVIEW al mergear 11b-4a.** La versión 1 de configuración ya dice REVIEW (D-052). ¿Pasa a regir cuando mergea 11b-4a o queda DIRECT hasta que el director lo cambie? **Recomiendo** que rija REVIEW al mergear 11b-4b (aprobar en lote), no antes: sin aprobación, REVIEW deja todo en borrador. **Respondida 28-oct-2026: REVIEW rige al mergear 11b-4b (D-455).**
10. **Q11-10 Conteo.** Los fronts (11a-F, 11b-F1/F2/F3, ~355k) ¿cuentan en V2-11 o en la fila V2-14/15/16 del Tablero? **Recomiendo** V2-14/15/16 (es V2-15, Corridas) para no inflar el denominador de V2-11. **Respondida 28-oct-2026: los fronts cuentan en V2-14/15/16 (D-456).**
