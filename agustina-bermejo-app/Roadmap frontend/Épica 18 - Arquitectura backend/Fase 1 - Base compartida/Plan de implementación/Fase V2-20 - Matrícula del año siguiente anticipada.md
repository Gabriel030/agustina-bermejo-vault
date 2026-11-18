---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada (decisiones del 7-nov incorporadas; mockup alumno/staff aprobado; pantalla del Director pendiente de mockup; todas las preguntas cerradas por el usuario el 7-nov; D-528 a D-535 registradas)
---

# Fase V2-20 — Matrícula del año siguiente anticipada

Origen: **D-523** (7-nov-2026): la matrícula del año siguiente puede pagarse desde septiembre, por su circuito aparte, «para reservarme un lugar». No es parte del pago anual (D-131, D-445) y no gasta su opción (D-520). Esta fase la diseña. Reglas vigentes que NO se tocan: D-010, D-012/D-166, D-013, D-014, D-015, D-017, D-019, D-022, D-024, D-035, D-036, D-065, D-009, D-089, D-128, D-165, D-229, D-237, D-300, D-312, D-445.

**Valor de la fase:** *el alumno inscripto paga desde septiembre la matrícula del año siguiente y llega a enero con el requisito cumplido; el staff lo ve.*

## 1. Cómo funciona hoy (verificado en `origin/develop`)

- La matrícula es una factura `ENROLLMENT_FEE` por **inscripción + plantilla del año lectivo + número de matrícula (slot)**. Clave de idempotencia: `ChargeKey.forProgramEnrollmentEnrollmentFee` = `PE:{inscripción}:ENROLLMENT_FEE:T{plantilla}:S{slot}` (`billing/invoice/domain/ChargeKey.java`); índice único vivo en `InvoiceRepository.findLiveInvoiceIdByChargeKey` (D-009).
- El año lectivo y el mes de matrícula salen de `YearCycle` (`billing/planning/domain/YearCycle.java`): la matrícula ya puede caer en el año calendario anterior (`firstFeePeriod`, umbral de 6 meses). Hay una plantilla (`ProgramYearBillingTemplate`) por carrera y `Term`; sin plantilla del año no se emite nada (alerta en `AniosLectivosSection.jsx`).
- **Cuándo se emite**: `EnrollmentFeeSlotDueThisMonthSpecification.emissionMonth` = mes en que abre la ventana de inscripción menos `enrollmentFeeLeadMonths` (default 1). Vencimiento: cierre de la ventana (`ReenrollmentFeeDueDateStrategy`, D-024); si ya pasó, emisión + `lateEnrollmentFeeDueDays` (D-025). Por eso en septiembre **no existe la factura** del año siguiente.
- **Quién la exige**: `EnrollmentFeeRequirementService` (`requireForTerm` para materias/mesas con el ciclo del `Term`; `requireForCurrentPeriod` para certificados vía `CertificateEnrollmentFeeCheck`). Puede emitirla a demanda (`ENROLLMENT_FEE_ON_DEMAND`). `statusOf` ya devuelve, además del ciclo vigente, **el primer ciclo futuro** (`EnrollmentFeeRequirementService.statusOf`), expuesto en `GET /me/program-enrollments/{id}/enrollment-fee-status`.
- **Riesgo encontrado**: `requireForCurrentPeriod` elige `resolveLatestDueSlot` = el slot «vencido ahora» más tardío entre todos los ciclos. Si la matrícula 2027 se volviera «due» en septiembre 2026 (adelantando `emissionMonth`), **los certificados de 2026 exigirían la matrícula 2027** (D-013/D-015 mal aplicados). La anticipación NO puede hacerse moviendo la fecha del planificador.
- **Cupo**: no hay cupo por carrera ni por cohorte. El cupo es por comisión (`SubjectSectionEnrollmentService.java:275`, `CourseEnrollmentService.java:206`) y se ocupa al inscribirse a materias. Pagar la matrícula no reserva banca en una comisión. «Cupo» en billing = cupo de promociones (D-304, D-424), otra cosa.
- Ingresantes: la matrícula de ingreso se factura al aprobar la admisión (D-227, D-229, D-232); eso ya «reserva» para ellos. D-523 se lee, por defecto, como **reinscripción de alumnos con inscripción activa**.
- Baja: matrícula del año siguiente **pagada no se devuelve**; **emitida e impaga se anula sola** con NC automática si la baja es antes del inicio del ciclo (D-237, D-300, D-312).
- Imputación: siempre a la factura más vencida primero, sin excepción para matrícula (D-089, D-128). Deuda vencida en otra inscripción bloquea inscribirse a algo nuevo (D-065).

## 2. Flujo funcional propuesto

1. **Ventana de anticipación** (desde el 1-sep, configurable por año lectivo — Q1): en la cuenta corriente de la carrera el alumno ve «Matrícula 2027» con monto del día y vencimiento regular.
2. **Generar**: `Pagar la matrícula 2027` emite la factura del slot que corresponde al ciclo siguiente, **con el mismo `ChargeKey`** que usaría la emisión de enero. Motivo de emisión nuevo `ENROLLMENT_FEE_ADVANCE` (no `MONTHLY_RUN`, no «a demanda» de bloqueo).
3. **Pagar** por el circuito existente de facturas (transferencia con comprobante / pasarela / efectivo en caja). Vencimiento = el regular de D-024 (no hay mora en septiembre ni recargo antes).
4. **Enero**: el planificador mensual encuentra el `ChargeKey` vivo y no emite otra (D-009). Con la matrícula PAID el requisito de D-010 queda cumplido para 2027.
5. **Staff**: ve «Matrícula 2027 · pagada por adelantado» (fecha, monto, medio) en el estado de cuenta; solo lectura. Preceptor no la ve (D-110).
6. **No se puede generar** si: no hay plantilla/precio vigente del año siguiente (D-275), la inscripción no está activa, está suspendida o dada de baja, tiene deuda vencida en cualquier inscripción (D-065/D-128) — motivo visible —, o ya existe la factura.

## 3. Criterios de aceptación

- Dado un alumno activo sin deuda y plantilla 2027 cargada, el 15-sep pide la matrícula: se emite una factura `ENROLLMENT_FEE` slot 1 de la plantilla 2027, precio vigente ese día (D-017), vencimiento del cierre de ventana 2027, línea con `ChargeKey` `PE:…:T{2027}:S1`.
- Dado ese alumno con la matrícula 2027 PAID, cuando corre el planificador en enero, entonces no emite otra matrícula y `statusOf` la muestra satisfecha.
- Dado ese alumno en octubre, cuando pide un certificado de 2026, entonces la matrícula 2027 impaga **no** bloquea (regresión del riesgo de §1).
- Dado el mismo pedido dos veces, entonces la segunda devuelve la factura existente (idempotente, sin duplicar).
- Dado un alumno con una cuota 2026 vencida, entonces no puede generarla y ve el motivo; si igual pagara algo, se imputa a lo más vencido (D-128).
- Dada una baja en noviembre con la matrícula 2027 emitida e impaga → se anula sola con NC (D-300, D-312); pagada → no se devuelve (D-237).
- Dado el pedido con la matrícula 2027 ya cubierta por un descuento de matrícula del director (D-303), entonces se aplica igual que en enero (misma operación de emisión).
- La opción del pago anual (D-520) no cambia: pagar la matrícula 2027 no cuenta como cuota mensual.

## 4. Diseño técnico

**Patrón:** reutiliza tal cual el pipeline de emisión (`InvoiceIssuingRequest` + `InvoiceIssuingReason` + Policies en `billing/invoice/policy/issuing`); un caso de uso nuevo `RequestAdvanceEnrollmentFeeUseCase` (package-by-feature `billing/advanceenrollmentfee`, UseCase + Operation) y una Policy de elegibilidad `AdvanceEnrollmentFeeEligibility` (PolicySet propio, como `ANNUAL_UPFRONT_REQUEST`), con códigos de rechazo: `ADVANCE_FEE_WINDOW_NOT_OPEN`, `ADVANCE_FEE_NEXT_YEAR_NOT_CONFIGURED`, `ADVANCE_FEE_OVERDUE_DEBT`, `ADVANCE_FEE_ENROLLMENT_NOT_ACTIVE`, `ADVANCE_FEE_ALREADY_ISSUED`.

- `InvoiceIssuingReason.ENROLLMENT_FEE_ADVANCE`; ajustar `InvoiceIssuingReasonMatchesFeeTypePolicy` (reason ↔ `ENROLLMENT_FEE`) y `EnrollmentFeeSlotRequiredPolicy`.
- Resolver el ciclo siguiente con `facts.cycles()` (el mismo que usa `statusOf`), **no** con `resolveLatestDueSlot`. Congelar en un test que `CertificateEnrollmentFeeCheck` ignora ciclos futuros.
- Configuración por año lectivo: `advanceEnrollmentFeeOpensOn` (fecha o mes; default 1-sep del año anterior), versionada (D-095). Validación: no posterior al `emissionMonth` regular. Migración Flyway aditiva en `YearBillingTerms`/plantilla; al agregar el campo respetar congelamiento tipo D-201 una vez emitida alguna anticipada.
- Endpoints: `POST /me/program-enrollments/{id}/advance-enrollment-fee` (alumno) y `GET` de elegibilidad (puede extender `enrollment-fee-status` con `advanceAvailable` + motivo). Respuesta incluye factura para ir al pago existente.
- Avisos: opcional, ver Q9.
- Observabilidad: log `Matrícula anticipada emitida: inscripcion, plantilla, slot`; motivo de rechazo en log INFO (mismo estilo que `EnrollmentFeeRequirementService`).

**Tests:** unit de la Policy (todos los códigos); integración de emisión + idempotencia con enero (escenario temporal, Estrategia de pruebas V2: 15-sep → pago → run de enero); regresión de certificados en octubre; baja en noviembre pagada/impaga; deuda vencida; plantilla faltante; propiedad jqwik: nunca dos facturas vivas por `ChargeKey`.

## 5. Paquetes (≤100k tokens cada uno) — REEMPLAZADO por §12 (reparto actualizado el 7-nov)

Ver §12. El reparto original (20a/20b/20c) quedó superado por las decisiones de §9 a §11.

## 6. Decisiones faltantes (cerradas, con recomendación) — estado al 7-nov en §9 y §13

| # | Pregunta | Opciones | Recomendación |
|---|---|---|---|
| Q1 | ¿Desde cuándo? D-523 dice septiembre | a) 1-sep fijo; b) configurable por año lectivo, default 1-sep | **b** |
| Q2 | ¿Hasta cuándo es «anticipada»? | a) hasta que abre la emisión regular (la de enero la reemplaza); b) hasta el cierre de la ventana | **a**; después rige el circuito normal |
| Q3 | ¿«Reservar un lugar» significa cupo real? Hoy no hay cupo por carrera, solo por comisión al inscribirse | a) solo cumple el requisito y fija precio; b) prioridad en el orden de inscripción a comisiones; c) cupo por carrera nuevo | **a** (no inventar cupo); si Gabriel quiere b/c es otra fase con spec propia |
| Q4 | ¿Quién? | a) alumnos con inscripción activa; b) también ingresantes de la próxima cohorte (ya cubierto por D-227) | **a** |
| Q5 | Precio: ¿el del día de emisión (D-017/D-035) o el que rija en enero si hay aumento programado (D-119)? | a) día de emisión; b) el de enero | **a** (consistente, y es el incentivo de pagar antes); confirmar |
| Q6 | Si desiste sin darse de baja formal (no se reinscribe) y ya pagó: ¿reembolso, crédito o nada? D-237 solo cubre baja en noviembre (pagada: no se devuelve). Devolución solo a pedido con aprobación del director (D-159) | a) no se devuelve (D-237); b) queda a favor en la cuenta corriente; c) devolución a pedido con director | **No inventar: decide Gabriel.** Sugiero c (D-159) |
| Q7 | Si no paga ni se inscribe a nada en 2027 y quedó impaga la anticipada | a) se anula sola al cierre de ventana como D-229; b) queda deuda con mora | **a**, por analogía con D-229/D-300; confirmar |
| Q8 | ¿Puede pedirla el staff por el alumno / cobrarla en efectivo? | a) solo el alumno; b) también staff con cobro en caja | **b** (el pago en caja ya existe para facturas) |
| Q9 | ¿Aviso al alumno en septiembre? (mail, tope diario D-343, prioridad D-422) | a) no; b) un aviso único | **b** de baja prioridad, o diferir |
| Q10 | ¿Aceptar condición de no devolución al generarla (patrón D-236)? | sí/no | Depende de Q6 |
| Q11 | ¿Qué pasa con la plantilla 2027 si Dirección aún no la cargó en septiembre? | a) no se ofrece (D-275); b) se permite cargar solo precio | **a** |

## 7. Mockup

Mockup en revisión (7-nov-2026): [[Alumno y staff · Matrícula anticipada]] (Artifact https://claude.ai/artifact/LTQWSsP4g8i6Aoj3qFbLy2).

Hallazgos de la revisión previa del ux-advisor (7-nov): (1) ya existe `AdmissionInvoicePendingCard` en `AlumnoPagos.jsx`; no sumar una segunda tarjeta de matrícula en el índice — colgar «Matrícula 2027» de la cuenta corriente de la carrera, como el pago anual, con un aviso de una línea en el índice con el nombre de la carrera; (2) nada de «reservar», «lugar» ni «cupo» en los textos mientras Q3 no se confirme: título «Matrícula 2027», CTA «Pagar la matrícula 2027»; (3) pills solo con el estado de la factura (reusar `lib/admissionInvoice.js`), el motivo de «no disponible» visible, no en tooltip; (4) no devolución en bloque «Qué tenés que saber» en la página Confirmar, tono neutral; (5) un solo `gradient` por vista; móvil apilado, CTA ancho completo, `aria-live`.

## 8. Fuera de alcance

Cupo por carrera o prioridad de inscripción (Q3), reembolso automático (Q6), cobro de matrícula de cursos (no tienen matrícula, D-039), cambios en el pago anual.

## 9. Decisiones del usuario (7-nov-2026) y cómo se implementan

| Q | Decisión | Implementación propuesta |
|---|---|---|
| Q1 | Se puede pagar **desde que abren las inscripciones del año siguiente**, configurable | La apertura es una fecha por plantilla de año lectivo: `advanceEnrollmentFeeOpensOn` (nullable) dentro de `YearBillingTerms` (jsonb versionado en `configuration_version`, D-095). **Si es null, vale el inicio de la ventana de inscripción del ciclo siguiente** (`Term.enrollmentStart`, ya cargado por `InvoicePlanningContextLoader` como `SlotWindow.opensOn`). Validación: no posterior al cierre de la ventana (`SlotWindow.closesOn`). Congelada con el patrón D-201 una vez emitida alguna anticipada (D-528). |
| Q7 | Emitida e impaga **se anula sola con NC al cierre de la ventana** (analogía D-229/D-300) | Job nuevo, §10. |
| Q8 | El staff **la cobra en caja** por el alumno y **puede anular una factura generada por error** | Cobro: `POST /students/{studentId}/cash-payments` (`StudentPaymentController`) ya cobra cualquier factura; solo falta que el staff pueda **generar** la factura por el alumno (§10). Anulación: `POST /invoices/{id}/cancellations` (`InvoiceCancellationController`, con preview) ya existe y se usa tal cual: el administrativo propone y el director aprueba (impaga); la pagada no se anula (reembolso D-159). Decisión del 7-nov, ver D-533. |
| Q5/Q3 | **Precio de la versión del año destino** (refina «precio del día», ver §11). **Pagarla NO reserva cupo**: cumple el requisito y fija el precio | Sin código de cupo. Textos del front sin «reservar/lugar/cupo» (ya en el mockup). |

### Modelo de datos y migración (verificado en `origin/develop` el 7-nov; última migración V198, próxima libre **V199**; re-verificar contra `origin/develop`, `origin/master` y PRs abiertos al implementar)

- **La configuración por año ya no vive en columnas.** `YearBillingTerms` se guarda como `jsonb` (`config_values`) en `configuration_version` con `scope = 'YEAR_TERMS'`, clave `YEAR_TERMS:P{programa}:T{term}` (V94; V99 eliminó las columnas de `program_year_billing_template`). Por lo tanto `advanceEnrollmentFeeOpensOn` es un **campo nuevo (opcional) del record `YearBillingTerms`** (`billing/configuration/domain/YearBillingTerms.java`) y de su (de)serialización, **sin columna ni migración**; los registros viejos sin el campo se leen como `null` (= inicio de la ventana). Se versiona y se congela solo (D-095, D-201: mismo patrón que `EnrollmentFeeLeadMonthsFrozenPolicy`).
- **V199 (única, aditiva):**
  - `price_version.applies_to_lective_year smallint null` + índice único parcial: a lo sumo una versión viva por `price_id` y año no nulo (estados vivos de `PriceVersionStatus`, leerlos del enum).
  - `invoice_issuing_reason_check` (nombre real, creado en V93 y no modificado después): `drop constraint` + `add constraint` con **todos los valores del enum `InvoiceIssuingReason` vigente** más `ENROLLMENT_FEE_ADVANCE`. Tomar la lista del enum, no de V93.
- Estado de factura: no hay estado nuevo; la anulada por vencimiento usa la NC automática existente (`CANCELLATION_CREDIT_NOTE_APPLIED`) con motivo `ADVANCE_ENROLLMENT_FEE_EXPIRED`.

### Endpoints
- `GET /me/program-enrollments/{id}/enrollment-fee-status` (existente): se extiende con `advance { available, reasonCode, opensOn, amount, dueDate, invoiceId? }`.
- `POST /me/program-enrollments/{id}/advance-enrollment-fee` (alumno). Idempotente: devuelve la factura existente.
- `POST /program-enrollments/{id}/advance-enrollment-fee` (administrativo y director; no preceptor, D-110): genera la misma factura por el alumno (Q8). Auditado con `requestedByPersonId`.
- Reusar sin cambios: `POST /students/{studentId}/cash-payments` (cobro en caja) y `POST /invoices/{id}/cancellations` (anulación).
- Configuración: la fecha `advanceEnrollmentFeeOpensOn` viaja por el endpoint de plantilla/versión de configuración existente (V2-06); no endpoint nuevo.

### Estados
Los de la factura (`PENDING`, `PAYMENT_UNDER_REVIEW`, `PAID`, `OVERDUE`, `CANCELLED`). La disponibilidad (`reasonCode`) no es un estado persistido: `AVAILABLE`, `ADVANCE_FEE_WINDOW_NOT_OPEN`, `ADVANCE_FEE_NEXT_YEAR_NOT_CONFIGURED` (falta plantilla o versión de precio del año destino), `ADVANCE_FEE_OVERDUE_DEBT`, `ADVANCE_FEE_ENROLLMENT_NOT_ACTIVE`, `ADVANCE_FEE_ALREADY_ISSUED`, `ADVANCE_FEE_WINDOW_CLOSED`.

## 10. Jobs

**`AdvanceEnrollmentFeeExpiry`** (anulación al cierre, D-529). **Verificado:** `NightlyBillingRunner.runNightlyBillingSteps` recorre `BillingRunStepSequence`, que ordena por el enum `BillingRunStep` los beans `AbstractBillingRunStep`; ya hay un paso del mismo tipo (`AnnualUpfrontExpiryBillingRunStep`, `ANNUAL_UPFRONT_EXPIRY`) y no hay constraint de base sobre los nombres de paso. Alcanza con agregar `ADVANCE_ENROLLMENT_FEE_EXPIRY` al enum (después de `ANNUAL_UPFRONT_EXPIRY`, antes de `OVERDUE_DETECTION`) y un `@Component AdvanceEnrollmentFeeExpiryBillingRunStep` que delegue en un expirer (`billing/advanceenrollmentfee/service`), con el mismo patrón de `BillingRunStepOutcome` y fallos por sujeto. **No hace falta job aparte.** Ojo: `BillingRunStep` se serializa en las corridas ya registradas y en el contrato: agregar el valor al final de su semántica de orden revisando `ordinal` usado en `Comparator.comparing(step)`.
- Candidatas: facturas `ENROLLMENT_FEE_ADVANCE` en `PENDING` u `OVERDUE`, sin pagos aplicados, cuya ventana (`SlotWindow.closesOn` del slot) cerró **antes** de la fecha de negocio (cierra el día D, se anula la noche de D+1: mismo criterio que `findApprovedApplicationIdsWithAdmissionClosedBefore`).
- `PAYMENT_UNDER_REVIEW` **no** se anula: espera la decisión del comprobante; recién rechazado e impago se anula en la corrida siguiente. Pagada: no se toca (D-526).
- Acción: NC automática por el total con motivo `ADVANCE_ENROLLMENT_FEE_EXPIRED`, sin pasar por el director (consecuencia del vencimiento, como D-229; no es condonación, D-165). Idempotente por factura.
- Efecto en el planificador (D-534, confirmado): la factura anulada libera el `ChargeKey` vivo; para que **no se reemita sola** la matrícula de un alumno que desistió, el planificador no re-emite el slot cuyo antecedente quedó anulado por vencimiento (`EnrollmentFeeSlotNotAlreadyIssuedPolicy` consulta la NC con ese motivo). Si más adelante se inscribe a algo, rige la emisión a demanda existente (`requireForTerm`, D-010).
- Log INFO: `Vencimiento de matrículas anticipadas finalizado: fecha, candidatas, anuladas, fallidas`.

## 11. Requisito nuevo (7-nov): el Director carga la versión de precio del año que viene

Palabras del usuario: «Yo debería poder generar una versión de precio y poder asignarle eso a la inscripción para el año que viene».

**Lo que ya existe (verificado en `origin/develop`):** el precio de la matrícula (`ENROLLMENT_FEE`) es un `Price` con `PriceVersion` (`billing/pricing`). `POST /prices/{priceId}/versions` recibe `ChangePriceRequest(amount, marketingDiscount, effectiveFrom, changeReason)`. Por D-119 el administrativo **propone** y el director **aprueba** (autorización, `ChangePriceAuthorizationRequestDescriber`); el director publica directo (`directPublication`). Hay vigencia futura (`effectiveFrom`, `ActivateDuePriceVersionsJob`) y a lo sumo una propuesta abierta (`SingleOpenPriceProposalPolicy`). Cada factura guarda su versión (D-035). Es decir: **crear por adelantado una versión del año que viene ya se puede**, con `effectiveFrom` futuro. Lo que no se puede es **usarla antes de que esté vigente**: hoy el precio se resuelve a la fecha de emisión (D-017), y en septiembre sigue rigiendo la versión 2026.

**Reconciliación con Q5 (el «precio del día» no alcanza):** con la matrícula anticipada emitida en septiembre y una versión 2027 con vigencia desde enero, «precio del día de emisión» daría el precio 2026. Se propone:
1. La versión del Director lleva `applies_to_lective_year` (nullable, V199): «esta versión es el precio de la matrícula del año lectivo X». Es lo que la «asigna» al año que viene; no se asigna inscripción por inscripción (todas las del año destino y programa toman la misma versión).
2. La anticipada se emite con **la versión viva etiquetada para el año destino**, aunque todavía no esté vigente; queda en `invoice.price_version_id` y **se congela** (D-035, D-036).
3. Validaciones al cargarla (Policy de pricing nueva): `effectiveFrom` ≤ primer día del mes de emisión regular del año destino (si no, quien espera a enero pagaría distinto de quien adelantó: 400 `ADVANCE_PRICE_STARTS_AFTER_REGULAR_EMISSION`); una sola versión viva por año destino.
4. Sin versión etiquetada: `ADVANCE_FEE_NEXT_YEAR_NOT_CONFIGURED`, el alumno **no ve la tarjeta** (D-275 por analogía, ya dibujado en el mockup).
5. **Si el precio cambia después:** el Director carga una versión nueva del mismo año (reemplaza a la anterior, que queda `SUPERSEDED`/cancelada con el flujo existente). Lo **ya emitido o pagado conserva su precio** (D-035); lo que se genere desde entonces toma el nuevo. La matrícula regular de enero de quien no adelantó toma la versión vigente ese día (que es la etiquetada, por la validación 3).
6. Permisos: iguales a los de precios (D-119): director publica directo, administrativo propone y el director aprueba. Sin permiso nuevo.
7. **Pantalla:** la del Director donde hoy se editan precios (la de «Precios» del módulo de facturación, V2-06; confirmar ruta y nombre al implementar) necesita un campo **«Año lectivo al que aplica» (opcional)** en el alta de versión, con ayuda: «Se usa para la matrícula que se paga por adelantado». **Mockup adicional en revisión (7-nov): [[Director · Matrícula anticipada (precio y apertura)]]**; el aprobado (alumno + estado de cuenta de staff) **no cubre esto** y no se da por aprobado. También hace falta ver en esa pantalla (o en Años lectivos) la fecha de apertura de la anticipada (Q1) y el aviso «sin precio para 2027».

**Contradicciones a resolver (citadas):** D-017/D-035 («precio vigente el día de la emisión») quedan precisadas, no rotas: rige para toda emisión salvo la anticipada, que usa la versión etiquetada. **Pregunta cerrada Q15** para confirmar. D-527 no se contradice.

## 12. Paquetes (≤100k tokens), dependencias y paralelismo

| Paquete | Qué se ve al mergear | Depende de | Paralelo con |
|---|---|---|---|
| **V2-20a** Backend: config + precio etiquetado + elegibilidad | `GET enrollment-fee-status` dice si puede y por qué no; el Director puede etiquetar una versión de precio con año; fecha de apertura configurable. **V199** | — | 20d (mockup) |
| **V2-20b** Backend: emisión anticipada (alumno + staff) | Se genera la factura con la versión del año destino; enero no duplica; certificados 2026 intactos | 20a | 20d |
| **V2-20c** Backend: vencimiento y anulación | Job de cierre con NC automática; no reemisión; baja D-237/D-300; cobro en caja y anulación por error verificados | 20b | 20e |
| **V2-20d** Mockup Director (ux-advisor) | Alta de versión con «Año lectivo al que aplica» + apertura de la anticipada | — | 20a, 20b |
| **V2-20e** Front alumno y staff | Tarjeta «Para el 2027», Confirmar, Factura, fila en estado de cuenta, botón del staff | 20b (contrato) + mockup alumno aprobado | 20c |
| **V2-20f** Front Director | Campo en precios y configuración | 20a + 20d aprobado | 20e |

Backend primero (20a→20b→20c, un slot de Maven cada uno); los frentes 20e/20f solo con 20b mergeado y `openapi` regenerado.

### Briefs para pegar a un agente

**V2-20a (Definition of Ready cumplida).** Leé la spec V2-20 §9, §10, §11 y D-528, D-532, D-535 del registro (Obsidian). Backend, sin front. (1) Migración **V199** (verificá antes `origin/develop`, `origin/master` y PRs abiertos): `price_version.applies_to_lective_year` + índice único parcial; recrear `invoice_issuing_reason_check` con todos los valores del enum `InvoiceIssuingReason` + `ENROLLMENT_FEE_ADVANCE`. (2) `YearBillingTerms` (jsonb en `configuration_version`, scope `YEAR_TERMS`): campo opcional `advanceEnrollmentFeeOpensOn`, null en registros viejos; validación (no posterior a `SlotWindow.closesOn`), congelada con el patrón de `EnrollmentFeeLeadMonthsFrozenPolicy`. (3) `ChangePriceRequest`/`PriceVersionResponse`: campo opcional `appliesToLectiveYear` + Policy en `billing/pricing/policy` (`ADVANCE_PRICE_STARTS_AFTER_REGULAR_EMISSION`, una viva por año). (4) `AdvanceEnrollmentFeeEligibility` (PolicySet propio) con los códigos de §9, y `GET /me/program-enrollments/{id}/enrollment-fee-status` con `advance{...}`; ciclo siguiente por `facts.cycles()`, NO `resolveLatestDueSlot`; test que congela que `CertificateEnrollmentFeeCheck` ignora ciclos futuros. (5) Alerta de Años lectivos: exponer `advanceOpeningAfterRegularEmission` y `nextYearPriceMissing`. Reglas: identificadores en inglés, cero comentarios, `Money`/`NonNegativeMoney`, tests con `@Tag("D-528")`, `@Tag("D-532")`, `@Tag("D-523")`; Modulith (solo `api`/puertos) y oasdiff (aditivo). Tope 100k tokens; reportá cada 10 min.

**V2-20b.** Depende de 20a mergeado. Spec V2-20 §9 y §11; D-523, D-530, D-532. `RequestAdvanceEnrollmentFeeUseCase` (package-by-feature `billing/advanceenrollmentfee`, UseCase + Operation) que emite con `InvoiceIssuingRequest` + `ENROLLMENT_FEE_ADVANCE`, mismo `ChargeKey` que enero (`PE:{insc}:ENROLLMENT_FEE:T{plantilla}:S{slot}`), precio = versión etiquetada del año destino aunque no esté vigente, guardada en la factura (se congela, D-035); vencimiento D-024. Endpoints `POST /me/program-enrollments/{id}/advance-enrollment-fee` (alumno) y `POST /program-enrollments/{id}/advance-enrollment-fee` (administrativo/director, auditado con quién lo pidió, no preceptor). Idempotente. Ajustar `InvoiceIssuingReasonMatchesFeeTypePolicy` y `EnrollmentFeeSlotRequiredPolicy`. Tests `@Tag("D-523")`, `@Tag("D-530")`, `@Tag("D-532")`: escenario temporal 15-sep → pago → corrida de enero sin duplicado; regresión de certificados 2026 en octubre; descuento D-303; deuda vencida (D-065/D-128); precio cambiado después conserva lo emitido; jqwik: nunca dos facturas vivas por ChargeKey. Cero comentarios, inglés, dinero con VOs. Revisión de plata. Tope 100k.

**V2-20c.** Depende de 20b mergeado. Spec V2-20 §10; D-529, D-533, D-534, D-526, D-237/D-300. Agregar `ADVANCE_ENROLLMENT_FEE_EXPIRY` a `BillingRunStep` (después de `ANNUAL_UPFRONT_EXPIRY`; revisá el uso de la ordenación en `BillingRunStepSequence`) y `AdvanceEnrollmentFeeExpiryBillingRunStep extends AbstractBillingRunStep` con el patrón de `AnnualUpfrontExpiryBillingRunStep` (`BillingRunStepOutcome`, fallos por sujeto). Expirer: anula con NC automática (motivo `ADVANCE_ENROLLMENT_FEE_EXPIRED`) las `ENROLLMENT_FEE_ADVANCE` PENDING/OVERDUE sin pagos cuya ventana cerró antes de la fecha de negocio; no toca PAID ni PAYMENT_UNDER_REVIEW; idempotente. El planificador no re-emite el slot anulado por vencimiento (D-534; `EnrollmentFeeSlotNotAlreadyIssuedPolicy`); a demanda sigue funcionando. Anulación por error por staff (D-533, corregida el 7-nov): circuito vigente, el administrativo propone y el director aprueba; la pagada no se anula por esta vía (reembolso D-159); reusa `InvoiceCancellationController` sin cambios. Cobro en caja existente sobre esta factura. Tests `@Tag("D-529")`, `@Tag("D-533")`, `@Tag("D-534")`, `@Tag("D-526")`: cierra el 28-feb, corre el 1-mar; pagada intacta; carrera pago/job. Revisión de plata. Tope 100k.

**V2-20d.** Mockup de la pantalla del Director (skill `vidrio-liquido-mockup`, revisión previa y posterior del ux-advisor, Artifact): alta de versión de precio con «Año lectivo al que aplica» (opcional) en la pantalla de precios existente, aviso «sin precio cargado para 2027», y el campo de apertura de la anticipada (Q1/Q12). No codificar hasta la aprobación del usuario. Componentes reales (shadcn), poco texto, sin «reservar/cupo».

**V2-20e.** Depende de 20b mergeado y OpenAPI regenerado. Leer `docs/context/frontend.md`, `AlumnoPagos.jsx`, `AlumnoPagoDetalle.jsx`, `lib/admissionInvoice.js` y el mockup aprobado `Alumno y staff · Matrícula anticipada`. Implementar `NextYearBlock` («Para el 2027», 5 estados), página Confirmar (stepper de 2 pasos, un solo `gradient`), Factura generada, fila de solo lectura en el estado de cuenta del staff y botón «Generar la matrícula 2027» para administrativo/director. Textos en castellano, hooks de TanStack Query, tests Vitest (2 workers). Sin «reservar/lugar/cupo». Tope 100k.

**V2-20f.** Depende de 20a y de 20d aprobado. En la pantalla de precios del Director, campo opcional «Año lectivo al que aplica» en el alta de versión; en Años lectivos, fecha de apertura de la anticipada y alerta «sin precio para el año siguiente». Usar los endpoints de 20a. Tests Vitest. Tope 100k.

## 13. Decisiones registradas

Registradas en el *Registro de decisiones de facturación* el 7-nov-2026, estado `decidida` (implementación pendiente): **D-528** (apertura configurable y alerta), **D-529** (anulación al cierre), **D-530** (el staff la genera y cobra), **D-531** (no reserva cupo), **D-532** (precio por versión del año destino, requisito del Director), **D-533** (anulación por error), **D-534** (no re-emisión tras la NC), **D-535** (aviso, sin casilla, precio faltante).

## 14. Riesgos

- **Modulith:** `billing` consulta `academicstructure` (ventana del ciclo siguiente) y `enrollment` (inscripción activa): usar solo `api` (`TermEnrollmentWindowFinder`) y puertos, no entidades de otro módulo; `enrollment-fee-status` vive en `enrollment/controller` y llama a billing: respetar la línea base de violaciones (`docs/context/modules.md`), no sumar violaciones nuevas.
- **Contrato/oasdiff:** se agregan campos a `enrollment-fee-status` y endpoints nuevos (aditivo, seguro); el campo opcional en `ChangePriceRequest`/`PriceVersionResponse` también es aditivo. Si algo cambia un tipo o quita un valor de enum, el PR necesita `contract-break-approved` (ver memoria: el usuario lo delegó cuando solo hay cambios seguros; listar el diff).
- **Dinero (revisión de plata obligatoria en 20b y 20c):** precio congelado en la factura (versión no vigente todavía referenciada); la NC automática al cierre (no anular parcial ni pagada; carrera entre pago y job: lock/versión optimista); imputación a lo más vencido (D-089, D-128) cuando paga con deuda; `Money`/`Percentage`, nunca `BigDecimal` suelto; unicidad del `ChargeKey` vivo (D-009); no reemisión tras la NC.
- **Certificados:** `requireForCurrentPeriod` no debe ver el ciclo futuro (§1).
- **Reloj/zona:** cierre de ventana en `LocalDateTime` vs. fecha de negocio del job; definir «cierra el día D» con `app.timezone`.
- **Cambio de precio** entre quien adelantó y quien espera: aceptado por D-035; la validación del §11.3 evita que difieran sin que el Director lo sepa.

## 15. Decisiones cerradas

Sin preguntas abiertas en esta fase (el usuario respondió todas el 7-nov-2026).

| Tema | Decisión | Registro |
|---|---|---|
| Q1 y Q12 apertura | Configurable por año lectivo; por defecto, inicio de la ventana del ciclo siguiente; el Director carga una fecha anterior (p. ej. 1-sep) si quiere septiembre; Años lectivos alerta si la apertura es posterior a la emisión regular | D-528 |
| Q3 cupo | No reserva cupo | D-531 |
| Q5 y Q15 precio | Versión de precio del año destino cargada por el Director, congelada en la factura | D-532 |
| Q6 reembolso | No se devuelve nada | D-526 |
| Q7 anulación | NC automática al cierre de la ventana, paso del nocturno | D-529 |
| Q8 y Q13 staff | Genera y cobra en caja; anular por error: circuito vigente (administrativo propone, director aprueba; la pagada no se anula, reembolso D-159) | D-530, D-533 |
| Q9, Q10, precio faltante | Un aviso de mail diferible; sin casilla; el alumno no ve nada y el staff ve la alerta | D-535 |
| Q14 re-emisión | No se re-emite tras la NC; a demanda sí | D-534 |
| D-527 | La validación enero a marzo de `firstEnrollmentFeeMonth` (hoy 1 a 12) va como **paquete aparte de billing**, anotado en el backlog; no en V2-20. Mover el mes de emisión no mueve la apertura de la anticipada | D-527 |

**Pendiente de mockup (no es pregunta):** pantalla del Director y botón del staff (V2-20d), con ux-advisor.
