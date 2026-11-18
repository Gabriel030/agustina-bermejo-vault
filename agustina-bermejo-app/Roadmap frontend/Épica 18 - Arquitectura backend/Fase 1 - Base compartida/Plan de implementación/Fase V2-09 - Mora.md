---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-09 — Mora

Fase del [[Propuesta - Motor de facturación v2]] (§4.10, §4.11, §8.10, §14). Cobra el atraso: una cuota o matrícula impaga pasa a vencida con la regla de mora **vigente el día de su vencimiento** (D-288), recibe **un recargo por mes como nota de débito aparte**, sin tope, sobre el **precio final** (D-060, D-061, D-239, D-297), y la inscripción tiene un **estado de cobranza con máquina e historial** que vive en `billing.collections` (D-122, D-185): se suspende solo por la **cuota impaga a fin de mes** y se levanta con la **cuenta en 0** (D-241, D-292).

Obligatorios: [[Arquitectura y patrones - Motor de facturación v2]] (subdominio `billing.collections`, pipeline de 4 etapas, momento `DEBIT_NOTE_ISSUING`, `LateFeeCalculationStrategy`) y [[Estrategia de pruebas - Motor de facturación v2]] (matriz "Vencidas, atraso y mora", invariantes I-10 e I-11, escenarios temporales, PIT 90 %). Convenciones: [[Plan de implementación - Base compartida]]. Reglas: [[Registro de decisiones de facturación]] (manda sobre esta spec). Fiscal: [[Investigación - Tratamiento fiscal de facturación (Argentina)]] §1 (el recargo es una nota de débito asociada a la factura, RG 4540). Código citado: `origin/develop` `7539d2ac`, rutas relativas a `backend/src/main/java/com/red_escuela/backend/`. Insumo: la Definition of Ready del 9-oct (`scratchpad/orquestacion/DOR-V2-07-09.md`), corregida con D-236…D-301.

**D-255:** lo desarrollado se promueve a `master` recién con V2-04 (cobro manual) y V2-09 (mora) mergeadas.

## Entregas

| Paquete | Qué es | Migración | Depende de | Base → ×1,5 |
|---|---|---|---|---|
| **V2-09a** Vencimiento con la regla al vencer | `billing.collections`: paso de detección de vencidas reutilizable, `InvoiceIsPastDueDatePolicy` con la versión de mora del día del vencimiento (D-288), nunca desde `PAYMENT_UNDER_REVIEW` | no | V2-06a2 (mergeado) | ~80k → ~120k |
| **V2-09b** Recargo como nota de débito | mora sin tope (D-239), cobro habilitable (D-210, D-294), `MonthlySimpleLateFeeCalculator` sobre el precio final (D-297), calendario mensual desde el origen, `ISSUE_LATE_FEE_DEBIT_NOTE`, ND a 10 días sin recargo propio, congelamiento en cualquier fin (D-293), solo cuotas y matrículas (D-289), recuperación, idempotencia y concurrencia | sí | 09a, V2-06b1 | ~135k → ~200k (+150k revisión) |
| **V2-09b2** Recargo con tasa diaria (09b2a, 09b2b) | delta sobre 09b por D-330…D-332: tasa diaria, ND al cierre de cada mes y ND final al pagar, períodos por mes calendario, reversión; ver [[Fase V2-09b2 - Recargo por mora con tasa diaria]]. **09c debe reescribirse sobre períodos** (Q-b2-2) | sí | 09b (#196), V2-06b1 (#191) | ~190k → ~285k (+150k revisión) |
| **V2-09c** Pagos tardíos, anulación y reentrada | anulación automática de los recargos posteriores a la fecha del pago (D-243, D-290), recargos de una pagada con fecha verificada tardía (D-259), comprobante rechazado o verificado por menos (D-208), cuota cancelada por error con sus recargos (D-291), orden de imputación con ND real (D-140) | sí | 09b, V2-03b1, V2-03b2, V2-04b2 | ~110k → ~165k (+150k revisión) |
| **V2-09d** Estado de cobranza de la inscripción | `EnrollmentPaymentStanding` en `billing.collections` con máquina e historial (D-122, D-185), suspensión por cuota impaga a fin de mes y levantamiento con la cuenta en 0 (D-241, D-292), API pública para enrollment | sí | 09b; **Q9-1** respondida | ~120k → ~180k |
| **V2-09e** Baja por mora, cursos y bloqueos | baja al cierre del cuatrimestre y al terminar el curso (D-147, D-123), regla por persona configurable (D-065), anual y derecho de examen bloqueados (D-152), recargo como deuda vencida para bloquear (D-292), escenario de año completo | no | 09d, V2-03c1, V2-03c2 | ~90k → ~135k |

Total ≈ 535k base → **~800k con ×1,5**, más ~300k de revisión independiente (09b y 09c mueven plata). La propuesta estimaba 400k sin la máquina de estado con historial (D-122, D-185), los cursos (D-123), los bloqueos (D-152, D-292) ni las reglas del 9-oct (D-239…D-294).

## Depende de

- **V2-06a2** (mergeado, #186): la mora es una versión de `LATE_PAYMENT` y `BillingConfigurationReader.findLatePaymentSettingsEffectiveOn(date)` ya existe (`billing/configuration/service/BillingConfigurationReader.java:40-42`); el barrido ya lee la configuración versionada y no la tabla legacy (`billing/service/InvoiceOverdueSweepService.java:61`, `EnrollmentBillingComplianceSweepService.java:68`), así que el riesgo R-13 de la DoR quedó resuelto.
- **V2-06b1** (para 09b): el renglón guarda la base, el descuento de marketing y el **precio final** (D-240). El recargo se calcula sobre ese precio final (D-297), no sobre el total con la promoción ni sobre la lista.
- **V2-03b1 y V2-03b2** (para 09c): la operación de NC con motivo `LATE_FEE_ANNULMENT` (el motivo ya existe en la spec de V2-03, que dejó la anulación por fecha de pago para esta fase), la cancelación por `BILLING_ERROR` con liberación de clave (D-202) y la regla "anular un recargo no libera la clave".
- **V2-04b1 y V2-04b2** (para 09c): el pago guarda la **fecha de subida del comprobante** como fecha para la mora (test b31 de [[Fase V2-04 - Pagos y puerto de pasarelas]], D-243), `PaymentApprovedEvent(paymentId, accountId, paidOn, amount)`, `BankTransferReceiptRejectedEvent` y la liberación de las facturas no cubiertas con su vencimiento original (D-208).
- **V2-03c1 y V2-03c2** (para 09e): la operación de baja (también por mora, con D-246) y `EnrollmentDebtGuard` + `OutstandingDebtBlocksReenrollmentPolicy` (D-142).
- **V2-01a/b** (mergeados): `Invoice.markInvoiceAsOverdue` (`billing/invoice/domain/Invoice.java:372-378`), `releasePaymentReview` con vencimiento original (`:304-313`), `InvoiceMarkedAsOverdueEvent` (`:312`, `:338`, `:377`), `InvoiceFactory.createLateFeeDebitNoteDraft` (`billing/invoice/domain/InvoiceFactory.java:50-52`, hoy sin uso), ND `LATE_FEE` con origen en la base (`V91__billing_v2_invoice_and_current_account.sql:98-104`), débito `DEBIT_NOTE_ISSUED` (`billing/account/domain/StudentCurrentAccount.java:99-100`), índice único de `charge_key` no liberada (`V91…sql:181`).
- **V2-03a** (mergeado): la imputación ordena por vencimiento y la factura antes que su ND (`billing/account/domain/OldestOverdueFirstAllocationStrategy.java`), que es D-140.

**Lo que completa:** D-060/D-061 (la ND existe por fin), D-148 (hoy violada: el barrido no mira bajas), D-154/D-186/D-208 del lado del recargo (V2-04 los dejó para acá), D-065 configurable (hoy `StudentDebtResolutionService.java:35-39` ignora la configuración), D-185 (hoy el estado vive en `enrollment/entity/ProgramEnrollment.java:70` y `CourseEnrollment.java:53`).

**Queda sin resolver** (y quién lo retoma):
- Orquestar los pasos en el pipeline nocturno (`OVERDUE_INVOICE_DETECTION`, `LATE_FEE_CALCULATION`, `ENROLLMENT_PAYMENT_STANDING`, `TERM_END_WITHDRAWAL`): **V2-11a**. Esta fase **no agrega crons nuevos**: deja cada paso como clase invocable y los llama desde los barridos que ya existen (03:00 y 03:01).
- Pantallas: historial de cobranza en el legajo (D-122) y recargos en la cuenta del alumno: **V2-15** y **V2-14**. Correcciones del mockup [[Gestión · Configuración y descuentos]]: quitar el tope del tema Mora (D-239) y sumar el interruptor de habilitación del cobro.
- Comprobante fiscal electrónico (CAE) de la ND: **Épica 20**; los 13 puntos para el contador siguen abiertos y no bloquean (D-244 rige mientras tanto).
- Pago anual impago: no aplica la mora (D-155: el documento se descarta al vencer el plazo); el bloqueo de D-152 al pedirlo lo consume **V2-08** por la API de esta fase.

## Decisiones que implementa

| ID | Qué hace esta fase | Implementación al mergear |
|---|---|---|
| D-057 | Ninguna factura nace vencida, tampoco la ND | `implementada` (suma cobertura) |
| D-288, D-182 | La versión de mora vigente el día del vencimiento original fija tasa, gracia y plazo de la ND para todos los recargos de esa cuota | `implementada` |
| D-060, D-244 | Recargo = nota de débito aparte, asociada a la factura, con fecha del hecho y el mismo receptor | `implementada` (CAE, Épica 20) |
| D-061, D-239 | Mensual, simple, una ND por mes, **sin tope**; el recargo impago no suspende | `implementada` (quita el tope de la configuración) |
| D-297 | Base = precio final del renglón (base − marketing), no el total con promoción | `implementada` (precisa D-151) |
| D-289, D-242 | Generan recargo las cuotas mensuales y las matrículas; los cargos sueltos nunca | `implementada` |
| D-149 | ND vence a los N días (default 10) y no genera recargo propio | `implementada` |
| D-148, D-293 | Recargo congelado en cualquier fin de la inscripción (baja voluntaria, por mora, egreso, curso terminado); configurable | `implementada` |
| D-294 | Al habilitar la mora, solo los meses que se cumplen desde la habilitación | `implementada` |
| D-210 | La versión 1 la revisa el director antes de cobrar | paso de Verificación (publica la versión con el cobro habilitado) |
| D-153, D-154, D-186, I-10 | En revisión no vence ni recibe recargo; subido tarde no protege | `implementada` (suma cobertura) |
| D-243, D-290 | Para la mora cuenta la fecha de subida; al aprobar, se anulan solos los recargos emitidos después; si se rechaza, quedan | `implementada` |
| D-259, D-208 | Fecha verificada posterior al vencimiento o verificado por menos: vence con la fecha original y corre el recargo | `implementada` |
| D-291, D-202 | Cuota cancelada por error: sus recargos se anulan en la misma operación; anular un recargo no libera la clave | `implementada` |
| D-140 | La ND se paga completa y después de su factura | `implementada` (con ND real) |
| D-241, D-292, D-066 | Suspende solo la cuota impaga a fin de mes; se levanta con la cuenta en 0 (recargos incluidos); los meses suspendidos no se cobran | `implementada` (detalle según Q9-1) |
| D-146, D-065 | Mora por inscripción y por facturas vencidas; regla por persona configurable | `implementada` |
| D-122, D-185 | Historial de cobranza; el estado vive en `billing.collections` y enrollment lo consulta por API | `implementada` (pantalla, V2-15) |
| D-147, D-142, D-175, D-246 | Baja por mora al cierre del cuatrimestre (o año) sin cancelar deuda | `implementada` (suma cobertura) |
| D-123 | Cursos con las mismas reglas; baja por mora al terminar el curso | `implementada` |
| D-152, D-292 | Con deuda vencida (recargos incluidos) no se pide el anual ni se emite un derecho de examen | `implementada` (el pedido del anual, V2-08) |
| D-097, D-099, D-118 | Por moneda; HALF_UP; una política global | `implementada` (suma cobertura) |

---

## Flujos (spec funcional)

### F1. La factura vence con la regla del día de su vencimiento (V2-09a; D-057, D-288, D-153)

1. Cada noche, cada factura `PENDING` (incluidas las ND) se evalúa con la **versión de mora vigente el día de su vencimiento** (`dueDate`): pasa a `OVERDUE` el día siguiente a `dueDate + días de gracia` de esa versión.
2. Una factura `PAYMENT_UNDER_REVIEW` no vence mientras siga en revisión (D-153, I-10). Si el comprobante se rechaza o el monto verificado no la cubre, vuelve con su **vencimiento original** (V2-04) y, si ya pasó la gracia, queda `OVERDUE` en ese momento.
3. Si no existe versión vigente el día del vencimiento (cuotas anteriores a la primera versión migrada por V2-06a), se usa la primera versión de mora.

Criterios:
- Dado una cuota que vence el 12/3 con 5 días de gracia, cuando corre el proceso el 17/3 y el 18/3, entonces el 17/3 sigue `PENDING` y el 18/3 queda `OVERDUE`.
- Dado una cuota que vence el 12/3 con una versión de 5 días de gracia y otra de 3 días desde el 14/3, entonces vence el 18/3 (sigue con 5); otra que vence el 15/3 vence el 19/3 (D-288).
- Dado una cuota `PAYMENT_UNDER_REVIEW` con el vencimiento pasado, cuando corre el proceso, entonces no cambia.
- Dado la JVM en UTC y el proceso a las 03:00 de Buenos Aires, entonces el día de negocio es el de Buenos Aires.

### F2. Un recargo por mes de atraso, como nota de débito (V2-09b; D-060, D-061, D-239, D-297, D-288, D-289, D-149, D-293, D-294, D-244)

1. **Qué facturas:** cuotas mensuales y matrículas (D-289). Nunca una ND (D-149), un cargo suelto (examen, título, administrativo, materia recursada: se pagan en el momento, D-242) ni la factura anual (se descarta si no se paga en plazo, D-155).
2. **Cuándo:** el recargo del mes 1 corresponde el primer día de vencida (`dueDate + gracia + 1`); el del mes *k*, ese mismo día *k − 1* meses después, **calculado siempre desde el origen** (31/1 → 28/2 o 29/2 → 31/3 → 30/4). Ese día es la **fecha del hecho** de la ND.
3. **Cuánto:** tasa mensual × **precio final del renglón** (base − descuento de marketing, D-297), simple (nunca sobre recargos), HALF_UP a 2 decimales. Con la tasa, la gracia y el plazo de la ND de la versión vigente el día del vencimiento (D-288). **Sin tope** (D-239): sigue cada mes mientras la cuota esté impaga.
4. **Documento:** ND `LATE_FEE` con número `ND-…`, asociada a la factura de origen (`origin_invoice_id`), mismo receptor que la factura, fecha del hecho guardada (D-244); vence `fecha de emisión + plazo de la ND` (default 10 días, D-149); débito `DEBIT_NOTE_ISSUED` en la cuenta corriente. La cuota de origen no cambia su monto (D-060).
5. **Congelamiento** (D-148, D-293): si la inscripción terminó (baja voluntaria, baja por mora, egreso o curso terminado) y la versión dice "congelar" (default), no se emite ningún recargo con fecha del hecho posterior al fin.
6. **Habilitación** (D-210, D-294): el recargo del mes *k* solo se emite si la versión de mora vigente en su fecha del hecho tiene el **cobro habilitado**. La migración deja todas las versiones con el cobro deshabilitado; el director lo habilita al publicar la versión revisada (D-210). Así, ningún mes anterior a la habilitación se cobra.
7. **Recuperación:** si el proceso no corrió varios días, al correr emite todos los meses cuya fecha del hecho ya pasó (cada uno con su clave por número de mes de atraso), nunca duplicados.

Criterios:
- Dado una cuota con precio final 80.000,00 `OVERDUE` el 18/3 con 5 %, cuando corre el paso de recargos, entonces hay una ND de 4.000,00 que referencia la cuota, con fecha del hecho 18/3, vencimiento 28/3, mismo receptor, y un débito en la cuenta; la cuota sigue en 80.000,00.
- Dado la misma cuota impaga 14 meses sin baja, entonces hay 14 ND de 4.000,00 (D-239).
- Dado lista 200.000,00 con marketing del 50 % (precio final 100.000,00), una beca del 50 % (total 50.000,00) y 5 %, entonces cada recargo es 5.000,00 (D-297).
- Dado una matrícula vencida, entonces recibe recargo; dado un derecho de examen impago, entonces nunca (D-289).
- Dado una ND impaga vencida hace 3 meses, entonces está `OVERDUE` y nunca recibe recargo (D-149).
- Dado una cuota vencida con 2 % y una versión con 4 % desde el segundo mes de atraso, cuando se emite el tercer recargo, entonces usa 2 %; otra cuota que vence después del cambio usa 4 % (D-182, D-288).
- Dado una baja el 30/6 con mayo `OVERDUE` y un recargo emitido, cuando corre el proceso en agosto, entonces no hay recargo nuevo y mayo sigue `OVERDUE`; con "congelar" en no, sí (D-148). Dado un curso terminado el 30/6 con junio impaga, entonces ningún recargo con fecha posterior al 30/6 (D-293).
- Dado una cuota vencida hace 4 meses cuando se habilita el cobro, entonces no se emite ningún recargo atrasado y el primero llega al cumplirse el siguiente mes de atraso (D-294).
- Dado una propuesta de mora con tope, entonces 400: el campo no existe (D-239).

### F3. Pago tardío: qué recargos quedan y cuáles se anulan (V2-09c; D-243, D-290, D-259, D-208, D-154, D-186)

1. **Fecha para la mora** de un pago: por transferencia, la **fecha de subida del comprobante** (D-243), salvo que la fecha verificada en el banco sea posterior (D-259: manda la verificada). La guarda V2-04b1.
2. Al aprobarse un pago, para cada factura que ese pago deja `PAID`:
   - los recargos con fecha del hecho **posterior** a la fecha para la mora se **anulan solos** con NC `LATE_FEE_ANNULMENT` por el total de cada ND (→ `CANCELLED`), **sin pedido al director** y auditada con el pago que la causó (D-290);
   - los recargos con fecha del hecho **anterior o igual** quedan (D-243, D-186), y si alguno no se había emitido porque la factura estaba en revisión, se emite (D-259).
3. Si el comprobante se **rechaza**, quedan todos los recargos emitidos (D-290) y la factura vuelve vencida con su fecha original; los meses que faltaban se emiten de una vez (D-154, D-208).
4. Si el monto verificado no cubre una factura en revisión, esa factura pierde la protección y corre el recargo desde su vencimiento original (D-208).
5. Una ND anulada que ya estaba paga deja su monto a favor en la cuenta (NC sin offset, D-159/D-144).

Criterios:
- Dado marzo (precio final 80.000,00) que vence el 12/3 con 5 días de gracia, recargo de marzo emitido el 18/3 y de abril el 18/4, cuando el alumno sube el comprobante el 10/4 y se aprueba el 20/4, entonces el recargo del 18/3 queda y el del 18/4 se anula con una NC que referencia el pago y no crea ningún pedido de aprobación (D-243, D-290).
- Dado el mismo comprobante rechazado, entonces los dos recargos quedan.
- Dado el comprobante subido el 11/3 y aprobado el 20/3, entonces la cuota nunca tuvo recargo (vencía el 18/3).
- Dado un vencimiento el 10/3, sin gracia, y una transferencia declarada el 9/3 en revisión, cuando se aprueba el 20/3 con fecha verificada 12/3, entonces la factura queda `PAID` y se emite el recargo con fecha del hecho 11/3 (D-259).
- Dado un comprobante de 160.000,00 a tiempo por marzo y abril verificado por 100.000,00 después del vencimiento de abril, entonces marzo `PAID`, abril `OVERDUE` con su vencimiento original y su recargo corre (D-208).

### F4. Cuota cancelada por error que ya tenía recargos (V2-09c; D-291, D-202)

1. Al cancelar una cuota con NC `BILLING_ERROR` (V2-03b2), **en la misma operación** se anulan todas sus ND vivas con NC `LATE_FEE_ANNULMENT`. Si una anulación falla, no se cancela nada.
2. La cuota reemitida corre su propia mora desde su propio vencimiento.
3. Anular un recargo **no libera su clave** (D-202): el paso de recargos nunca lo reemite.

Criterios:
- Dado marzo con dos recargos, cuando se cancela por error de facturación, entonces los dos quedan anulados en la misma operación y la marzo reemitida empieza sin recargos (D-291).
- Dado una ND anulada, cuando el paso de recargos corre otra vez ese mes, entonces no la reemite.

### F5. Estado de cobranza de la inscripción (V2-09d; D-241, D-292, D-146, D-065, D-066, D-122, D-185)

1. Cada inscripción (carrera o curso) tiene un estado de cobranza: **al día**, **atrasada**, **suspendida**, **dada de baja por mora**. Lo decide la máquina `EnrollmentPaymentStatusStateMachine` y cada cambio queda en el historial con fecha, actor (proceso o persona) y motivo (D-122).
2. **Atrasada:** la inscripción tiene facturas vencidas (D-146: mira facturas vencidas, nunca el saldo), según Q9-1 (e) si cuentan los recargos solos.
3. **Suspendida:** **solo por una cuota mensual impaga al cerrar el mes** (D-241). El recargo no suspende (D-061, D-241). Con detalle según Q9-1 (a)–(c).
4. **Levantar la suspensión:** dejar **la cuenta en 0**, cuotas vencidas y recargos incluidos (D-241, D-292), con el alcance de Q9-1 (d). Al levantarse vuelve a recibir cuotas desde ese mes; los meses suspendidos no se cobran (D-066).
5. Mientras está suspendida, la emisión no factura nada nuevo (D-066, I-16).
6. Por inscripción (D-065): la deuda vencida de un curso no suspende la carrera.
7. Enrollment y las pantallas consultan el estado y el historial por la **API pública de billing** (D-185); el estado deja de estar guardado en las entidades de enrollment.

Criterios:
- Dado una cuota de mayo que vence el 10/5, cuando pasa el vencimiento más la gracia sin pago, entonces se emite el recargo y la inscripción no se suspende; cuando cierra el 31/5 sin pago, entonces queda suspendida (D-241).
- Dado un alumno con la cuota pagada y solo un recargo impago a fin de mes, entonces no se suspende (D-241).
- Dado un suspendido que paga la cuota pero no el recargo, entonces sigue suspendido; cuando paga el recargo y la cuenta queda en 0, entonces se levanta (D-241, D-292).
- Dado un saldo de −80.000,00 por una cuota que todavía no venció, entonces sigue al día (D-146).
- Dado deuda vencida en el curso, entonces solo la inscripción al curso cambia; la carrera sigue al día (D-065).
- Dado una inscripción que pasó de al día a atrasada y a suspendida, cuando se consulta el historial, entonces muestra las dos transiciones en orden con fecha, actor y motivo (D-122).

### F6. Baja por mora (V2-09e; D-147, D-142, D-123, D-246)

1. Carrera: al terminar el cuatrimestre (o el año lectivo, según la configuración, D-147) en que se suspendió, la inscripción suspendida pasa a **dada de baja por mora** por la operación de baja de V2-03c1 (D-246: pedido de cancelación de meses posteriores emitidos e impagos, deuda de los meses cursados viva).
2. Curso: igual, **al terminar el curso** (D-123).
3. Nunca se cancela ni se condona la deuda (D-142, D-165); los recargos se congelan desde la baja (D-293).

Criterios:
- Dado un suspendido sin pago, cuando termina el cuatrimestre, entonces queda dado de baja por mora y sus facturas y ND siguen `OVERDUE`, sin NC ni condonación.
- Dado un alumno de curso con la cuota vencida más allá de la gracia, cuando cierra el mes, entonces queda suspendido como uno de carrera; cuando termina el curso, entonces pasa a baja por mora y su deuda sigue viva (D-123).

### F7. Bloqueos por deuda vencida (V2-09e; D-065, D-152, D-292, D-142)

1. **Inscribirse a algo nuevo:** si la versión de mora tiene `blockNewEnrollmentsWhenOverdue`, cualquier factura vencida de la persona (en cualquier inscripción, recargos incluidos, D-292) lo bloquea (D-065).
2. **Pago anual y derecho de examen:** con cualquier factura vencida (recargos incluidos) no se pide el anual ni se emite un derecho de examen (D-152, D-292).
3. **Reinscripción después de una baja:** la bloquea la deuda de las inscripciones dadas de baja, recargos incluidos (D-142, D-292; guardia de V2-03c2).

Criterios:
- Dado `blockNewEnrollmentsWhenOverdue = true` y deuda vencida en otra carrera, cuando se inscribe, entonces 409; con `false`, se permite (D-065).
- Dado un alumno que solo debe un recargo vencido, entonces no se suspende pero no puede pedir el pago anual (409 `OVERDUE_DEBT_BLOCKS_ANNUAL_UPFRONT`), ni un derecho de examen (409 `OVERDUE_DEBT_BLOCKS_EXAM_FEE`), ni inscribirse a algo nuevo; cuando lo paga, entonces se le permite (D-152, D-292).

---

## Patrón de diseño usado

- **Strategy** — `LateFeeCalculationStrategy` con una sola implementación, `MonthlySimpleLateFeeCalculator` (tasa × precio final, HALF_UP), como fija [[Arquitectura y patrones - Motor de facturación v2]]; una fórmula nueva sería otra estrategia elegida por la versión de mora, sin tocar el paso. El tope que la arquitectura nombraba desaparece por D-239.
- **Value Object** — `LateFeeSchedule(originDueDate, gracePeriodDays)` calcula la fecha del hecho de cada mes de atraso desde el origen (`firstLateFeeDate().plusMonths(k − 1)`, sin encadenar) y `LateFeeMonth(ordinal, factDate)`; `LatePaymentTerms` (existe, `billing/configuration/domain/LatePaymentTerms.java:5`) pierde el tope y gana `lateFeeChargingEnabled`.
- **Specification / Policy (reutilizada)** — `InvoiceIsPastDueDatePolicy`, `LateFeeAppliesToInvoiceTypePolicy`, `LateFeeNotFrozenPolicy`, `LateFeeChargingEnabledPolicy`, `DebitNoteSameRecipientAsOriginPolicy` en los momentos `OVERDUE_DETECTION` y `DEBIT_NOTE_ISSUING`.
- **Factory (reutilizada de V2-01)** — `InvoiceFactory.createLateFeeDebitNoteDraft` (`billing/invoice/domain/InvoiceFactory.java:50-52`): la ND nace válida en un único lugar.
- **Pipeline + Chain of Responsibility (reutilizado de V2-00c2)** — `ISSUE_LATE_FEE_DEBIT_NOTE` (momento `DEBIT_NOTE_ISSUING`); la anulación usa la operación de NC de V2-03b1 con un actor de proceso (`systemInitiated`, como la NC automática de D-229 en V2-03), sin `AuthorizationRequest` (D-290).
- **Idempotent Receiver** — clave `LF:<factura de origen>:M<mes de atraso>` en `charge_key` (índice único de `V91…sql:181`) más `unique (origin_invoice_id, month_ordinal)` en `late_fee_charge`: correr el paso dos veces, en paralelo o después de días sin correr, nunca duplica.
- **Aggregate + State con tabla declarativa** — `EnrollmentPaymentStanding` con `EnrollmentPaymentStatusStateMachine` sobre `StateTransitionTable` de V2-01 (reutilizada tal cual) e historial append-only; reemplaza el `if/else` de `billing/service/EnrollmentBillingComplianceRowProcessor.java:79-98`.
- **Template de paso nocturno** — cada paso (`OverdueInvoiceDetectionStep`, `LateFeeAccrualStep`, `EnrollmentPaymentStandingStep`, `SuspendedEnrollmentWithdrawalStep`) recorre en páginas por id, procesa cada fila en su propia transacción (`REQUIRES_NEW`, como `InvoiceOverdueRowProcessor.java:23`) y registra el resultado, listo para que V2-11a lo ordene.
- **Open Host Service (Modulith)** — `billing.api.EnrollmentPaymentStandingQuery` y `OverdueDebtQuery` son la única puerta para enrollment (D-185); ArchUnit y `ModularityTest` lo verifican.

## Decisiones de diseño (técnicas, con su motivo)

1. **Clave por número de mes de atraso, no por fecha de la corrida.** Si la clave fuera el mes calendario de la corrida, la recuperación de dos meses el mismo día chocaría contra su propio índice (riesgo R-12 de la DoR).
2. **Habilitación por versión (`lateFeeChargingEnabled`).** D-210 pide que el director revise la versión 1 antes de cobrar y D-294 que no se cobren meses anteriores a la habilitación; un campo de la versión, evaluado en la fecha del hecho de cada mes, cumple las dos con el circuito de configuración que ya existe (propuesta, publicación directa, historial).
3. **Conciliación en vez de "solo emitir".** El recargo de una factura se calcula como un conjunto esperado de meses (`fecha del hecho ≤ hoy`, `≤ fecha para la mora` si se pagó, no congelado, habilitado) contra lo emitido: emite lo que falta (recuperación, D-259) y, cuando la causa es un pago o una cancelación por error, anula lo que sobra (D-290, D-291). Un solo cálculo para F2, F3 y F4.
4. **La ND vence con la misma Policy que cualquier factura** (fecha propia + gracia de la versión vigente en su vencimiento), para no tener dos reglas de vencimiento.
5. **El estado de cobranza se mueve a `billing.collections`** (tabla propia) y las columnas `payment_status`/`payment_status_updated_at` de las inscripciones se borran después de copiarlas (D-185); los repositorios de enrollment que filtran por estado (`enrollment/repository/ProgramEnrollmentRepository.java:30`, `CourseEnrollmentRepository.java:36`) pasan a consultar la API.
6. **Sin crons nuevos** (R-16 de la DoR): `InvoiceOverdueSweepService` (03:00) llama a detección y luego a recargos; `EnrollmentBillingComplianceSweepService` (03:01) llama al paso de estado; `MonthlyInstallmentIssuanceJob.java:123` sigue llamando al cierre de suspendidos hasta V2-11a.
7. **El listener de `InvoiceMarkedAsOverdueEvent`** (después del commit, idempotente) concilia los recargos de esa factura al instante, para que un comprobante rechazado emita "de una vez" los meses atrasados sin esperar a la noche.

## Diseño técnico

### Paquetes

`billing/collections/{domain,policy,operation,step,service,repository,controller,dto,exception}` y `billing/api/{EnrollmentPaymentStandingQuery, OverdueDebtQuery}`. Se mueven y reescriben: `billing/service/InvoiceOverdueSweepService.java`, `InvoiceOverdueRowProcessor.java`, `EnrollmentBillingComplianceSweepService.java`, `EnrollmentBillingComplianceRowProcessor.java`, `SuspendedEnrollmentClosureService.java`, `StudentDebtResolutionService.java`, `billing/entity/EnrollmentPaymentStatus.java`. `V2_BILLING_PACKAGES` suma `billing.collections..`; PIT suma `billing.collections.domain..` y `billing.collections.policy..`.

### Configuración de mora (cambia `LatePaymentTerms`, 09b)

```java
public record LatePaymentTerms(int gracePeriodDays, Percentage monthlyLateFeeRate, int suspensionAfterDays, int suspensionAfterInvoiceCount,
                               boolean blockNewEnrollmentsWhenOverdue, int lateFeeDebitNoteDueDays, boolean freezeLateFeesOnWithdrawal,
                               boolean lateFeeChargingEnabled) implements ConfigurationValues
```

Se borran `lateFeeCapMonths` y `lateFeeCapPercentage` (`LatePaymentTerms.java:5`, `:13-15`, `:19`) y sus reglas de `LateFeeSettingsCoherencePolicy.java:29-34` (D-239). `suspensionAfterDays` y `suspensionAfterInvoiceCount` quedan o se borran según Q9-1 (a). El contrato de la propuesta de mora rechaza propiedades desconocidas (un tope → 400). `freezeLateFeesOnWithdrawal` mantiene su nombre y su semántica pasa a "cualquier fin de la inscripción" (D-293).

### `LateFeeSchedule` y cálculo

```java
record LateFeeSchedule(LocalDate originDueDate, int gracePeriodDays) {
    LocalDate firstLateFeeDate()                         // originDueDate + gracePeriodDays + 1
    LateFeeMonth lateFeeMonth(int ordinal)              // factDate = firstLateFeeDate().plusMonths(ordinal - 1)
    List<LateFeeMonth> monthsWithFactDateOnOrBefore(LocalDate limit)
}

interface LateFeeCalculationStrategy { NonNegativeMoney calculateLateFee(NonNegativeMoney finalLinePrice, Percentage monthlyRate); }
final class MonthlySimpleLateFeeCalculator implements LateFeeCalculationStrategy { }   // HALF_UP a 2 decimales
```

### Tabla `late_fee_charge` (09b)

| Campo | Regla |
|---|---|
| `debit_note_id` | la ND (`invoice`, `document_type = DEBIT_NOTE`), único |
| `origin_invoice_id` | la factura de origen; misma cuenta (FK compuesta como `fk_invoice_origin`, `V91…sql:104`) |
| `month_ordinal` | ≥ 1; `unique (origin_invoice_id, month_ordinal)` |
| `fact_date` | fecha del hecho (D-244) |
| `late_payment_version_id` | la versión vigente al vencimiento usada (D-288) |
| `monthly_rate`, `base_amount` | foto: tasa y precio final usados (D-297) |
| `annulled_by_credit_note_id`, `annulment_cause` (`PAYMENT_BEFORE_FACT_DATE`, `ORIGIN_CANCELLED_FOR_BILLING_ERROR`), `annulment_payment_id` | 09c, auditoría de D-290 y D-291 |

### `ChargeKey` (09b)

`ChargeKey.forLateFee(Long originInvoiceId, int monthOrdinal)` → `"LF:" + originInvoiceId + ":M" + monthOrdinal` (hoy no existe, `billing/invoice/domain/ChargeKey.java:22-50`).

### `EnrollmentPaymentStanding` (tabla `enrollment_payment_standing`, 09d)

| Campo | Regla |
|---|---|
| `programEnrollmentId` xor `courseEnrollmentId`, `studentId` | una fila por inscripción |
| `status` (`EnrollmentPaymentStatus`: `UP_TO_DATE`, `OVERDUE`, `SUSPENDED`, `WITHDRAWN_FOR_NONPAYMENT`) | por la máquina |
| `suspendedSince` (`YearMonth`) | para D-066 (desde cuándo no se emite) |
| `version` | lock optimista |
| `statusChanges` (`EnrollmentPaymentStatusChange`, append-only) | evento, desde, hacia, actor, motivo, fecha de negocio |

Máquina (`EnrollmentPaymentStatusStateMachine`; tabla literal en el test exhaustivo; se ajusta a Q9-1):

| Desde | Evento | Hacia |
|---|---|---|
| ∅ | `STANDING_OPENED` | UP_TO_DATE |
| UP_TO_DATE | `OVERDUE_DEBT_DETECTED` | OVERDUE |
| OVERDUE | `OVERDUE_DEBT_CLEARED` | UP_TO_DATE |
| OVERDUE | `MONTH_CLOSED_WITH_UNPAID_INSTALLMENT` | SUSPENDED |
| SUSPENDED | `ACCOUNT_SETTLED` | UP_TO_DATE |
| SUSPENDED | `TERM_CLOSED_WHILE_SUSPENDED`, `COURSE_ENDED_WHILE_SUSPENDED` | WITHDRAWN_FOR_NONPAYMENT |

Todo otro par: 409 `ILLEGAL_ENROLLMENT_PAYMENT_STATUS_TRANSITION`. `WITHDRAWN_FOR_NONPAYMENT` terminal. Castellano: Al día · Atrasada · Suspendida · Dada de baja por mora.

### Operaciones y pasos

| Operación / paso | Momento | Qué hace | Eventos |
|---|---|---|---|
| `OverdueInvoiceDetectionStep` (09a) | `OVERDUE_DETECTION` | `PENDING` con `dueDate + gracia(versión al vencimiento) < hoy` → `markInvoiceAsOverdue` | `InvoiceMarkedAsOverdueEvent` (existe) |
| `LateFeeAccrualStep` (09b) | — | por cada origen `OVERDUE` de tipo cuota o matrícula, `reconcileLateFeesOfInvoice(origin, hoy)` | — |
| `ISSUE_LATE_FEE_DEBIT_NOTE` (09b) | `DEBIT_NOTE_ISSUING` | lock de cuenta (primero) y del origen; Policies; ND por la fábrica; `issueInvoice`; `late_fee_charge`; `recordDebitNoteIssuedDebit` (`StudentCurrentAccountService.java:57`); imputación del saldo a favor si lo hay | `LateFeeIssuedEvent` → aviso al alumno |
| `LateFeeReconciliationListener` (09c) | — | `PaymentApprovedEvent` → para cada factura que el pago dejó `PAID`: anula ND con fecha del hecho > fecha para la mora (NC `LATE_FEE_ANNULMENT`, `systemInitiated`, referencia al pago) y emite las ≤ que falten | `LateFeeAnnulledEvent` |
| Paso dentro de `CANCEL_INVOICE` (09c, extiende V2-03b2) | `INVOICE_CANCELLATION` | si el motivo es `BILLING_ERROR`, anula las ND vivas del origen en la misma transacción | `LateFeeAnnulledEvent` |
| `EnrollmentPaymentStandingStep` (09d) | `PAYMENT_STANDING` | evalúa cada inscripción activa con los hechos de `OverdueDebtQuery`; aplica la transición | `EnrollmentSuspendedEvent`, `EnrollmentSuspensionLiftedEvent` (existe) |
| Levantamiento inmediato (09d) | — | listener de `PaymentApprovedEvent` / NC aplicada: re-evalúa la inscripción suspendida en la misma transacción del cobro (como hoy D-183) | `EnrollmentSuspensionLiftedEvent` |
| `SuspendedEnrollmentWithdrawalStep` (09e) | `TERM_END_WITHDRAWAL` | carreras al cierre del cuatrimestre o año; cursos al terminar el curso; llama a la baja de V2-03c1 | `EnrollmentWithdrawnForNonpaymentEvent` |

### Servicios de dominio

```java
void LateFeeAccrualService.reconcileLateFeesOfInvoice(Invoice origin, LocalDate businessDate)
Set<LateFeeMonth> LateFeeEntitlementCalculator.calculateOwedLateFeeMonths(LateFeeSchedule schedule, LocalDate businessDate,
        Optional<LocalDate> lateFeeCutoffPaymentDate, Optional<LocalDate> enrollmentEndDate, boolean freezeOnEnd,
        Function<LocalDate, Boolean> chargingEnabledOn)
void LateFeeAnnulmentService.annulLateFeesAfterPaymentDate(Invoice paidOrigin, Payment payment, StatusChangeActor processActor)
void LateFeeAnnulmentService.annulLiveLateFeesOfCancelledInvoice(Invoice cancelledOrigin, StatusChangeActor actor)
EnrollmentPaymentEvent EnrollmentPaymentStandingEvaluator.evaluateStanding(EnrollmentPaymentStatus current, EnrollmentDebtFacts facts, LocalDate businessDate)
```

`EnrollmentDebtFacts` separa: cuotas mensuales vencidas impagas, matrículas vencidas, ND vencidas, y si hoy es el cierre del mes (según Q9-1). `OverdueDebtQuery` (API pública) responde "¿tiene deuda vencida?" por persona y por inscripción, **incluyendo las ND** (D-292).

### Policies (lugar (b))

| Policy | Momento | Regla | Violación | D |
|---|---|---|---|---|
| `InvoiceIsPastDueDatePolicy` | `OVERDUE_DETECTION` | `PENDING` y hoy > `dueDate + gracia` de la versión vigente en `dueDate` | — (no aplica) | D-057, D-288, D-153 |
| `LateFeeAppliesToInvoiceTypePolicy` | `DEBIT_NOTE_ISSUING` | origen `INVOICE` de tipo `MONTHLY_INSTALLMENT` o `ENROLLMENT_FEE` | `LATE_FEE_NOT_APPLICABLE` | D-289, D-149 |
| `LateFeeChargingEnabledPolicy` | `DEBIT_NOTE_ISSUING` | la versión vigente en la fecha del hecho tiene el cobro habilitado | `LATE_FEE_CHARGING_DISABLED` | D-210, D-294 |
| `LateFeeNotFrozenPolicy` | `DEBIT_NOTE_ISSUING` | sin fin de la inscripción anterior a la fecha del hecho, o "congelar" en no | `LATE_FEE_FROZEN` | D-148, D-293 |
| `OriginNotUnderPaymentReviewPolicy` | `DEBIT_NOTE_ISSUING` | el origen no está `PAYMENT_UNDER_REVIEW` | `ORIGIN_UNDER_PAYMENT_REVIEW` | D-153, I-10 |
| `DebitNoteSameRecipientAsOriginPolicy` | `DEBIT_NOTE_ISSUING` | receptor y cuenta = los de la factura de origen; misma moneda | `DEBIT_NOTE_RECIPIENT_MISMATCH` | D-244, D-097 |
| `LatePaymentTermsCoherencePolicy` (ex `LateFeeSettingsCoherencePolicy`) | `LATE_PAYMENT_SETTINGS` | sin tope; gracia ≥ 0; plazo de la ND ≥ 0; umbrales según Q9-1 | `INVALID_LATE_PAYMENT_SETTINGS` | D-239, D-147, D-149 |
| `NewEnrollmentBlockedByOverdueDebtPolicy` | inscripción nueva | con `blockNewEnrollmentsWhenOverdue`, sin deuda vencida de la persona (ND incluidas) | `OVERDUE_DEBT_BLOCKS_NEW_ENROLLMENT` | D-065, D-292 |
| `ExamFeeBlockedByOverdueDebtPolicy` / `AnnualUpfrontBlockedByOverdueDebtPolicy` | emisión de derecho de examen / pedido del anual (V2-08) | sin deuda vencida (ND incluidas) | `OVERDUE_DEBT_BLOCKS_EXAM_FEE` / `OVERDUE_DEBT_BLOCKS_ANNUAL_UPFRONT` | D-152, D-292 |

### Endpoints

| Método y ruta | Rol | Notas |
|---|---|---|
| `GET /program-enrollments/{id}/payment-standing`, `GET /course-enrollments/{id}/payment-standing` | ADMINISTRATIVO, DIRECTOR, PRECEPTOR (lectura) | estado actual (D-185) |
| `GET /program-enrollments/{id}/payment-standing/history`, `GET /course-enrollments/{id}/payment-standing/history` | ADMINISTRATIVO, DIRECTOR | historial (D-122; pantalla en V2-15) |
| `GET /invoices/{id}/late-fees` | ADMINISTRATIVO, DIRECTOR; ALUMNO solo lo propio por `/me/invoices/{id}/late-fees` | ND de una factura con mes de atraso, fecha del hecho, tasa, base, estado y anulación |
| `POST /billing-configuration/LATE_PAYMENT/topics/LATE_PAYMENT/changes` (existe, V2-06a) | ADMINISTRATIVO (202), DIRECTOR (201) | contrato sin tope y con `lateFeeChargingEnabled` |

Las ND aparecen en los listados de facturas existentes (`DEBIT_NOTE`, ya soportado por V91); no hay endpoint para emitir un recargo a mano.

### Código viejo que se reemplaza (verificado en `7539d2ac`)

| Archivo:línea | Hoy | Qué cambia | Paquete |
|---|---|---|---|
| `billing/service/InvoiceOverdueSweepService.java:61,72` | gracia de la versión vigente **hoy** | versión vigente al vencimiento de cada factura (D-288) | 09a |
| `billing/service/InvoiceOverdueRowProcessor.java:23-29` | marca `OVERDUE` sin recargo | paso de detección + conciliación de recargos | 09a, 09b |
| `billing/invoice/domain/InvoiceFactory.java:50-52` | `createLateFeeDebitNoteDraft` sin uso | lo usa `ISSUE_LATE_FEE_DEBIT_NOTE` | 09b |
| `billing/invoice/operation/InvoiceDraftAssembler.java:38` | `LATE_FEE` no lo emite el emisor único | camino propio con su `PolicySet` | 09b |
| `billing/configuration/domain/LatePaymentTerms.java:5-19`; `billing/configuration/policy/LateFeeSettingsCoherencePolicy.java:29-34` | tope en meses o en % (12 meses por defecto) | sin tope (D-239) y con `lateFeeChargingEnabled` | 09b |
| `billing/service/EnrollmentBillingComplianceRowProcessor.java:58,68,73-109` | `if/else` sin máquina ni historial; cuenta todas las `OVERDUE` (con ND incluiría recargos); suspende por días desde `dueDate` (`:85-87`) o por cantidad | máquina + historial; hechos separados; regla de D-241 | 09d |
| `enrollment/entity/ProgramEnrollment.java:70`, `CourseEnrollment.java:53`, `enrollment/entity/BillableEnrollment.java` | el estado de cobranza vive en enrollment | pasa a `billing.collections` (D-185) | 09d |
| `billing/service/SuspendedEnrollmentClosureService.java:64-108` | baja al cierre solo para carreras (`ProgramEnrollment`) | + cursos al terminar el curso (D-123), por la baja de V2-03c1 | 09e |
| `billing/service/StudentDebtResolutionService.java:35-39` | bloquea con cualquier `OVERDUE` e ignora `blockNewEnrollmentsWhenOverdue` | `NewEnrollmentBlockedByOverdueDebtPolicy` con la configuración (D-065) | 09e |

### Repositorios y excepciones

`LateFeeChargeRepository` (`findLiveByOriginInvoiceId`, `existsByOriginInvoiceIdAndMonthOrdinal`), `InvoiceRepository` suma `findOverdueLateFeeOriginsAfterIdOrderById(…)`, `findPendingDueBefore…` por página; `EnrollmentPaymentStandingRepository` (`findByEnrollmentForUpdate`). Excepciones: `IllegalEnrollmentPaymentStatusTransitionException` (409), `OverdueDebtBlocksNewEnrollmentException` (409, reemplaza `StudentInDebtException` en este uso), `OverdueDebtBlocksExamFeeException` (409), `OverdueDebtBlocksAnnualUpfrontException` (409), `LateFeeNotApplicableException` (409, inalcanzable si el paso filtra bien). Una violación del índice único en la emisión concurrente de un recargo se traduce a "ya emitido" (sin 500).

### Observabilidad

`info` por ND emitida (`origen, mes, fecha del hecho, tasa, base, monto, versión de mora`) y por anulación (`ND, causa, pago o NC de cancelación`); `info` por transición de estado de cobranza; `warn` si el paso encuentra una factura sin versión de mora vigente o una violación de clave (idempotencia), y al terminar con fallas por fila. Métricas: `billing.late_fees.issued`, `billing.late_fees.annulled{cause}`, `billing.late_fees.amount` (por moneda), `billing.enrollments.suspended` (gauge), `billing_suspension_attempt_total` (existe). El resultado de cada paso queda en `BatchExecutionLog` (como hoy) hasta V2-11a. Soporte ve, por factura, sus ND con la foto del cálculo, y por inscripción el historial de cobranza.

## Migración

Número: lo asigna el orquestador al abrir cada PR (mirar `origin/develop` y `origin/master`).

- **09b:** `create table late_fee_charge (…)` con `unique (debit_note_id)`, `unique (origin_invoice_id, month_ordinal)`, `CHECK month_ordinal >= 1`, `CHECK base_amount >= 0`, FK a `invoice` para la ND y el origen (compuesta con la cuenta); actualizar los valores `jsonb` de `configuration_version` de ámbito `LATE_PAYMENT`: quitar `lateFeeCapMonths` y `lateFeeCapPercentage`, agregar `lateFeeChargingEnabled = false` (hoy `configuration_version` no tiene trigger sobre `values`; V94 solo protege el historial, `V94__configuration_version.sql:132`; riesgo R-05).
- **09c:** `late_fee_charge` suma las columnas de anulación si no entraron en 09b; FK `annulment_payment_id → payment` (existe desde V2-04a).
- **09d:** `create table enrollment_payment_standing (…)` (`CHECK num_nonnulls(program_enrollment_id, course_enrollment_id) = 1`, únicos por inscripción), `enrollment_payment_status_change` (append-only con el trigger de V91); copia de `program_enrollment.payment_status`/`payment_status_updated_at` y `course_enrollment.*` con una fila de historial `MIGRATED`; después, `drop column` de esas columnas.

## Tests

Precio final de la cuota 80.000,00, tasa 5 %, gracia 5 días, plazo de la ND 10 días, cobro habilitado, salvo que diga otra cosa. "Temporal" = escenario de integración con `MutableClock` que avanza día a día y corre `BillingInvariantChecker.assertAllBillingInvariantsHold()` después de cada paso, también con `TZ=UTC`. Cada test lleva `@Tag("D-xxx")`. **I-11 se redefine por D-239** (en este PR, en la Estrategia de pruebas y en el `BillingInvariantChecker`): a lo sumo una ND viva por factura de origen y mes de atraso; ninguna ND sobre una ND ni sobre un cargo suelto; ninguna con fecha del hecho posterior al fin de la inscripción si está congelado; ninguna con fecha del hecho anterior a la habilitación.

### V2-09a — Vencimiento

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| a01 | D-057, D-288 | vence 12/3, gracia 5 | proceso el 17/3 y el 18/3 | `PENDING` / `OVERDUE` | JUnit (`InvoiceIsPastDueDatePolicy`) + temporal |
| a02 | D-288 | versión de gracia 5 y otra de gracia 3 desde el 14/3 | cuotas que vencen el 12/3 y el 15/3 | vencen el 18/3 y el 19/3 | MutableClock + Testcontainers |
| a03 | D-153, I-10 | `PAYMENT_UNDER_REVIEW` con vencimiento pasado | corre el proceso | no cambia | Testcontainers + invariante I-10 |
| a04 | D-288 | cuota con vencimiento anterior a la primera versión de mora | corre el proceso | usa la primera versión; `warn` registrado | Testcontainers |
| a05 | zona | `TZ=UTC`, proceso a las 03:00 de Buenos Aires del 18/3 | corre | día de negocio 18/3 | MutableClock + `-Duser.timezone=UTC` |
| a06 | idempotencia | dos instancias del barrido | corren a la vez | una sola corre (ShedLock); cada factura una transición | hilos reales |
| a07 | — | `billing.collections` | — | sin setters públicos, Policies puras, sin `if` en casos de uso; paso sin cron propio | ArchUnit |

### V2-09b — Recargo como nota de débito

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| b01 | D-060, D-061, D-244 | cuota `OVERDUE` el 18/3 | corre el paso | ND `LATE_FEE` 4.000,00, `ND-…`, `origin_invoice_id`, mismo receptor, fecha del hecho 18/3, débito `DEBIT_NOTE_ISSUED`; la cuota sigue en 80.000,00 | Testcontainers + invariantes |
| b02 | D-061, D-239 | la misma cuota impaga 14 meses, sin baja | temporal | 14 ND de 4.000,00, nunca sobre recargos | Temporal |
| b03 | D-239 | propuesta de mora con `lateFeeCapMonths` | se envía | 400 (campo desconocido); las versiones migradas no tienen tope | MockMvc + Testcontainers (migración) |
| b04 | D-297, D-240 | lista 200.000,00, marketing 50 %, beca 50 % | se emite el recargo | 5.000,00 (5 % de 100.000,00); `late_fee_charge.base_amount` = 100.000,00 | Testcontainers (con V2-06b1) |
| b05 | D-099 | final 48.000,00 al 10 %; final 80.000,05 al 5 % | se calcula | 4.800,00; 4.000,00 (4.000,0025 → HALF_UP) | JUnit (`MonthlySimpleLateFeeCalculator`) + PIT |
| b06 | D-182, D-288 | vencida con 2 %; versión 4 % desde el segundo mes de atraso | tercer recargo; otra cuota que vence después del cambio | 2 %; 4 % | MutableClock |
| b07 | D-288, D-149 | versión al vencimiento con ND a 10 días; después una de 15 | se emiten recargos | todas las ND de esa cuota vencen a los 10 días | MutableClock |
| b08 | D-149, D-057 | recargo emitido el 18/3 | — | la ND vence el 28/3; nunca nace vencida | Testcontainers |
| b09 | D-149 | ND impaga | pasan 3 meses | la ND queda `OVERDUE` y nunca recibe recargo | Temporal |
| b10 | D-289, D-242 | matrícula vencida; derecho de examen, título y cargo administrativo impagos | corre el paso | la matrícula recibe recargo; los demás nunca | Testcontainers |
| b11 | idempotencia | cuota `OVERDUE` el 18/3 | el paso corre dos veces el mismo día | una sola ND | Testcontainers |
| b12 | concurrencia | ídem | dos hilos a la vez | una sola ND; el perdedor termina sin 500 y sin fila; con la Policy desactivada, el índice único sigue siendo la barrera | hilos reales + Postgres |
| b13 | recuperación | el proceso no corrió del 17/3 al 20/4 | corre el 21/4 | ND de los meses 1 y 2 (claves `M1`, `M2`), fechas del hecho 18/3 y 18/4, emitidas el 21/4 con vencimiento 1/5 | Temporal |
| b14 | fin de mes | primera fecha del hecho 31/1 | meses 2 a 4 | 28/2 (29/2 en 2028), 31/3, 30/4, calculados desde el origen | Temporal (2027 y 2028) |
| b15 | fin de año | cuota de diciembre impaga | enero y febrero | ND de enero y febrero; claves sin colisión de año | Temporal |
| b16 | D-148, D-293 | baja el 30/6 con mayo `OVERDUE` y 1 ND; egreso; curso terminado el 30/6 | agosto | ninguna ND con fecha del hecho posterior al fin; con "congelar" en no, sí | Temporal |
| b17 | D-294, D-210 | cuota vencida hace 4 meses; el director publica la versión con el cobro habilitado | primera noche | ningún recargo atrasado; el primero al cumplirse el siguiente mes de atraso | MutableClock |
| b18 | D-210 | versiones con el cobro deshabilitado | corre el paso | ninguna ND | Testcontainers |
| b19 | D-153, I-10 | cuota en revisión con meses de atraso transcurridos | corre el paso | ninguna ND mientras siga en revisión | invariante + Testcontainers |
| b20 | D-154, D-208 | comprobante rechazado el 20/4 de una cuota que vencía el 10/3 (estaba en revisión) | se rechaza | `OVERDUE` con vencimiento 10/3 y ND de marzo y abril emitidas de una vez por el listener | MutableClock + Awaitility (por id de evento) |
| b21 | D-097 | cuota en USD | se emite el recargo | ND en USD en la cuenta USD; la cuenta ARS no cambia | Testcontainers |
| b22 | D-244 | ND armada con otro receptor o en otra cuenta | se intenta emitir | `DEBIT_NOTE_RECIPIENT_MISMATCH` | JUnit (Policy) |
| b23 | I-11 (redefinido), D-239 | secuencias aleatorias (vencer, pagar, rechazar comprobante, dar de baja, cambiar tasa, habilitar) | después de cada paso | I-11 redefinido; I-01…I-10 | jqwik + `BillingInvariantChecker` |
| b24 | — | PIT | `billing.collections.domain..`, `.policy..`, calculadora y `LateFeeSchedule` | ≥ 90 % y fila en el log | PIT local |

### V2-09c — Pagos tardíos, anulación y reentrada

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| c01 | D-243, D-290 | marzo vence 12/3; ND del 18/3 y del 18/4; comprobante subido el 10/4 | se aprueba el 20/4 | la del 18/3 queda; la del 18/4 `CANCELLED` por NC `LATE_FEE_ANNULMENT` sin `AuthorizationRequest`, con `annulment_payment_id` | Temporal + invariantes (I-01, I-09) |
| c02 | D-290 | el mismo comprobante | se rechaza | las dos ND quedan | Temporal |
| c03 | D-243, D-154 | comprobante subido el 11/3 | se aprueba el 20/3 | la cuota nunca tuvo recargo | Temporal |
| c04 | D-259 | vence 10/3 sin gracia; declarada 9/3, en revisión | se aprueba el 20/3 con fecha verificada 12/3 | `PAID` y ND con fecha del hecho 11/3 emitida | Temporal (con V2-04b2) |
| c05 | D-208 | comprobante de 160.000,00 a tiempo por marzo y abril | verificado 100.000,00 después del vencimiento de abril | marzo `PAID`; abril `OVERDUE` con su vencimiento original y su recargo | Temporal (con V2-04b2) |
| c06 | D-291 | marzo con dos ND | se cancela por `BILLING_ERROR` | las dos ND anuladas en la misma operación; si una anulación falla (fallo inyectado), nada se cancela; marzo reemitida sin recargos y con su propia mora | Testcontainers + Temporal |
| c07 | D-202 | ND anulada | el paso corre otra vez ese mes | no se reemite (clave no liberada) | Testcontainers |
| c08 | D-140 | marzo 80.000,00 con su ND de 4.000,00 y abril 80.000,00 | entra un pago de 82.000,00 | marzo `PAID`; la ND sigue impaga; 2.000,00 a favor | Testcontainers (ND real) + invariantes |
| c09 | D-290, D-159 | ND ya pagada que corresponde anular | se aprueba el pago tardío | NC de anulación; su monto queda a favor | invariantes I-01, I-09 |
| c10 | D-244 | NC de anulación | se emite | referencia la ND, el pago y el mismo receptor | Testcontainers |
| c11 | concurrencia | aprobación del comprobante y paso de recargos sobre la misma cuota | en paralelo | nunca queda viva una ND con fecha del hecho posterior a la fecha para la mora; sin deadlock (cuenta primero) | hilos reales |
| c12 | Q9-2 | cobro en efectivo registrado el 20/4 con fecha 15/4 (dentro de los 5 días de D-266) y una ND del 18/4 | se registra | según Q9-2 (recomendado: la ND del 18/4 se anula) | Temporal |

### V2-09d — Estado de cobranza

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| d01 | — | `EnrollmentPaymentStatus` × eventos | cada par | tabla literal de válidos e inválidos; inválido → 409 sin cambio; `StateTransitionCoverageTest` verde | JUnit parametrizado exhaustivo + PIT |
| d02 | D-241 | cuota de mayo vence 10/5 | pasa la gracia; cierra el mes sin pago | recargo emitido y la inscripción no se suspende; al cierre del 31/5, `SUSPENDED` (momento según Q9-1) | Temporal |
| d03 | D-241, D-061 | cuota pagada y un recargo impago | cierra el mes | no se suspende | Temporal |
| d04 | D-241, D-292, D-066 | suspendido | paga la cuota; después paga el recargo | sigue `SUSPENDED`; luego `UP_TO_DATE` y vuelve a recibir cuotas desde ese mes, no los meses suspendidos | Temporal |
| d05 | D-146 | saldo −80.000,00 por una cuota no vencida | corre el paso | `UP_TO_DATE` | Testcontainers |
| d06 | D-065 | deuda vencida en el curso | corre el paso | solo cambia la inscripción al curso | Testcontainers |
| d07 | D-122 | al día → atrasada → suspendida | se consulta el historial | dos filas en orden con fecha, actor y motivo | Testcontainers + MockMvc |
| d08 | D-185 | enrollment consulta el estado | — | por `billing.api.EnrollmentPaymentStandingQuery`; ningún acceso a internos de `billing.collections` | `ModularityTest` + ArchUnit |
| d09 | D-066, I-16 | inscripción suspendida | corre la emisión del mes | no se emite nada nuevo | Temporal |
| d10 | D-185 | inscripciones con estado en las columnas viejas | corre la migración | una fila por inscripción con el mismo estado y una fila de historial `MIGRATED`; columnas borradas | Testcontainers (migración con datos de forma vieja) |
| d11 | concurrencia | pago que deja la cuenta en 0 y paso de cierre de mes | en paralelo | estado final coherente con el orden de commit; sin 500 | hilos reales |
| d12 | D-110, D-122 | ALUMNO, DOCENTE | historial de otra inscripción | 403 | MockMvc matriz |

### V2-09e — Baja por mora, cursos y bloqueos

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| e01 | D-147, D-142, D-246 | suspendido sin pago | termina el cuatrimestre | `WITHDRAWN_FOR_NONPAYMENT` por la baja de V2-03c1; facturas y ND siguen `OVERDUE`; sin NC ni condonación | Temporal |
| e02 | D-123 | alumno de curso con cuota vencida | cierra el mes / termina el curso | suspendido / baja por mora con deuda viva | Temporal |
| e03 | D-065 | `blockNewEnrollmentsWhenOverdue = true` / `false` | se inscribe a otra carrera con deuda vencida | 409 `OVERDUE_DEBT_BLOCKS_NEW_ENROLLMENT` / se permite | Testcontainers + MockMvc |
| e04 | D-152, D-292 | solo un recargo vencido | pide un derecho de examen; consulta la guardia del anual; después paga | 409 `OVERDUE_DEBT_BLOCKS_EXAM_FEE` / la API responde "bloqueado" (V2-08 devuelve `OVERDUE_DEBT_BLOCKS_ANNUAL_UPFRONT`); luego se permite | Testcontainers + MockMvc |
| e05 | D-142, D-292 | baja con un recargo impago | pide una inscripción nueva | 409 por la guardia de V2-03c2 | Testcontainers |
| e06 | escenario año | alumno que paga tarde, recibe recargos, se suspende, paga y sigue, marzo–diciembre, más uno de curso que termina suspendido | corren los barridos reales día a día | ningún invariante falla ningún día | Temporal (matriz del PR) |
| e07 | — | cierre de V2-09 | `git grep "StudentDebtResolutionService\|EnrollmentBillingComplianceRowProcessor\|lateFeeCap" -- backend/src/main frontend/src` | 0 | verificación del PR |

Tests existentes a migrar (`backend/src/test/java/com/red_escuela/backend/billing/`): `service/InvoiceOverdueSweepServiceTest`, `EnrollmentBillingComplianceSweepServiceTest`, `InvoiceGenerationSuspensionTest`, `StudentDebtResolutionServiceTest`, `EnrollmentWithdrawalCreditServiceTest`, `invoice/domain/InvoicePaymentStatusTransitionTest`, y las Policies de mora de V2-00b (`LateFeeSettingsCoherencePolicy`).

## Partición en paquetes (estimación de la spec × 1,5; tope 150–200k)

| Orden | Paquete | Alcance | Tests | Depende de | Base → ×1,5 (+ revisión) |
|---|---|---|---|---|---|
| 1 | **V2-09a** Vencimiento con la regla al vencer | `billing.collections` (paquete, ArchUnit, PIT), `OverdueInvoiceDetectionStep` + `InvoiceIsPastDueDatePolicy` con la versión al vencimiento, movida del barrido de 03:00, filas del registro del repo (D-239, D-241, D-243, D-244, D-288…D-294, D-297 y las que falten, R-08) | a01–a07 | V2-06a2 (mergeado) | ~80k → **~120k** |
| 2 | **V2-09b** Recargo como nota de débito | `LatePaymentTerms` sin tope y con habilitación + migración de valores, `LateFeeSchedule`, `MonthlySimpleLateFeeCalculator`, `ChargeKey.forLateFee`, `late_fee_charge`, `ISSUE_LATE_FEE_DEBIT_NOTE` con sus Policies, `LateFeeAccrualService` (emitir lo que falta), `LateFeeAccrualStep` y listener de `InvoiceMarkedAsOverdueEvent`, consulta del fin de la inscripción a enrollment (API), I-11 redefinido | b01–b24 | 09a, V2-06b1 | ~135k → **~200k** (+150k) |
| 3 | **V2-09c** Pagos tardíos, anulación y reentrada | listener de `PaymentApprovedEvent` (anular y completar), anulación en `CANCEL_INVOICE` por `BILLING_ERROR`, NC automática con actor de proceso, auditoría con el pago | c01–c12 | 09b, V2-03b1, V2-03b2, V2-04b2 | ~110k → **~165k** (+150k) |
| 4 | **V2-09d** Estado de cobranza | `EnrollmentPaymentStanding` + máquina + historial + migración de las columnas de enrollment, `EnrollmentPaymentStandingStep`, levantamiento inmediato, `billing.api` (estado y deuda vencida), endpoints de estado e historial | d01–d12 | 09b; **Q9-1** respondida | ~120k → **~180k** |
| 5 | **V2-09e** Baja por mora, cursos y bloqueos | `SuspendedEnrollmentWithdrawalStep` (carreras y cursos) sobre la baja de V2-03c1, `NewEnrollmentBlockedByOverdueDebtPolicy` (D-065), guardias de D-152, borrar `StudentDebtResolutionService`, escenario de año | e01–e07 | 09d, V2-03c1, V2-03c2 | ~90k → **~135k** |

Orden: 09a → 09b → (09c ∥ 09d) → 09e. 09a no espera nada y puede arrancar ya. 09c y 09d pueden ir en paralelo si coordinan el número de migración. 09d es el único que espera una respuesta (Q9-1); 09c espera a V2-04b2.

## Verificación

- `./mvnw clean verify` (y con `TZ=UTC`), PIT ≥ 90 % en `billing.collections.domain`, `billing.collections.policy`, calculadora y `LateFeeSchedule`, fila en `docs/testing/local-test-log.md`.
- **Antes de mergear 09b (D-210):** el director revisa la versión vigente de mora (tasa, gracia, plazo de la ND, congelar, bloqueo de inscripciones) en una propuesta y la publica con `lateFeeChargingEnabled = true` cuando quiera empezar a cobrar. Es un paso del orquestador con Gabriel, no un test.
- Estrategia de pruebas actualizada: I-11 redefinido por D-239.
- `BillingDecisionCoverageTest` exige los `@Tag` de la tabla de decisiones; catálogo de Policies, operaciones y máquinas regenerado.
- QA endpoint por endpoint (estado, historial, recargos de una factura) y Karate.
- Demo: cuota vencida → avanzar el reloj → recargo; subir un comprobante tarde y aprobarlo → recargo posterior anulado; dejar pasar el fin de mes → suspensión; pagar todo → levantamiento; cerrar el cuatrimestre con otro alumno suspendido → baja por mora.
- D-255: con V2-04 y V2-09 mergeadas se puede promover a `master` (lo decide Gabriel).

## Riesgos y mitigaciones

| # | Riesgo | Dónde | Mitigación |
|---|---|---|---|
| R-01 | **Las ND "ensucian" lo que hoy cuenta `OVERDUE` sin mirar el tipo** (estado de cobranza, `verifyNoDebt`, tableros, D-152) | `billing/service/EnrollmentBillingComplianceRowProcessor.java:58,68`; `billing/service/StudentDebtResolutionService.java:36`; `InvoiceRepository.existsByStudentIdAndPaymentStatus` | 09b inventaria los `countBy…/existsBy…PaymentStatus` de `InvoiceRepository` y decide caso por caso con D-292 (bloqueos: cuentan; suspensión: no); un test por consulta |
| R-02 | **Fechas y gracia ambiguas en el código actual**: la suspensión cuenta días desde `dueDate` (`EnrollmentBillingComplianceRowProcessor.java:85`) y la detección desde `dueDate + gracia` con la versión de hoy (`InvoiceOverdueSweepService.java:72`) | ídem | D-288 y la máquina de 09d; bordes exactos en a01, a02, d02 |
| R-03 | **Orden de locks** entre el paso de recargos (cuenta → origen), la aprobación del comprobante (cuenta → facturas) y la cancelación (V2-03b2) | `billing/account/service/CurrentAccountAllocationService.java`; operaciones de V2-04 y V2-03b | regla única "cuenta primero, después facturas por id ascendente" (la de V2-04, R1); c11 y d11 con hilos reales |
| R-04 | **El fin de la inscripción vive en enrollment** (fecha de baja D-249/D-299, egreso, fin de curso) y billing no puede leer sus internos | `enrollment/entity/*` | API pública de enrollment `EnrollmentLifecycleQuery.findEnrollmentEndDate` (nueva, 09b), verificada por `ModularityTest` |
| R-05 | **Reescribir valores de versiones ya aprobadas**: quitar el tope del `jsonb` de versiones de mora `EFFECTIVE`/`SUPERSEDED` cambia el historial auditado (no hay trigger que lo impida: V94 solo protege `configuration_version_status_change`, `V94__configuration_version.sql:132`) | `V94__configuration_version.sql` | la migración solo quita las claves del tope y agrega la habilitación en `false`, sin tocar otros valores; deja una fila de historial con motivo "D-239: el recargo no tiene tope" por versión tocada; test de migración (b03) |
| R-06 | **Dos fuentes del estado de cobranza durante la migración** (columnas de enrollment y tabla nueva) | `enrollment/entity/ProgramEnrollment.java:70`, `CourseEnrollment.java:53`; `billing/service/InvoicePlanningContextLoader.java`, `CourseInvoicePlanningContextLoader.java` (leen el estado para no emitir a suspendidos) | 09d migra y borra las columnas en el mismo PR y cambia los lectores del planificador a la API; d09 lo prueba |
| R-07 | **V2-09c depende de tres fases sin mergear** (V2-03b1, V2-03b2, V2-04b2) | tablero | 09a, 09b y 09d no las necesitan y van antes; 09c queda en ⏳ |
| R-08 | **Registro del repo incompleto**: llega a D-235 | `docs/billing/decision-registry.md` | 09a agrega las filas que implementa la fase |
| R-09 | **AFIP**: la ND interna tiene que poder mapearse a un comprobante fiscal (RG 4540: asociada, mismo receptor, fecha del hecho, dentro de 15 días) | [[Investigación - Tratamiento fiscal de facturación (Argentina)]] §1 | `late_fee_charge` guarda origen, fecha del hecho y foto; el CAE es de la Épica 20 |
| R-10 | **Arquitectura y Estrategia citan el tope** (`LateFeeCalculationStrategy` "con tope", I-11 "≤ tope") | [[Arquitectura y patrones - Motor de facturación v2]], [[Estrategia de pruebas - Motor de facturación v2]] | 09b corrige los dos documentos junto con el código (D-239) |

## Preguntas abiertas

Solo lo que el registro (hasta D-301) no resuelve.

- **Q9-1 — Suspensión y levantamiento (D-241).** D-241 dice "solo suspende la cuota impaga a fin de mes" y "para levantar hay que dejar la cuenta en 0", pero la política de mora sigue teniendo los umbrales "días para suspender" y "facturas vencidas para suspender" (D-147) y no está dicho:
  - (a) si esos umbrales **siguen** (por ejemplo, suspender a fin de mes solo si la cuota lleva ≥ N días vencida) o **desaparecen** y la única regla es "cuota mensual vencida e impaga al cerrar el mes". **Recomendada: desaparecen** (es la lectura literal de D-241 y evita dos reglas que se contradicen);
  - (b) el **momento** exacto: el proceso del día 1 evalúa con corte a las 23:59 del último día del mes anterior (un pago del 31 cuenta). **Recomendada**: si no, el proceso de la madrugada del 31 suspende a quien paga ese mismo día;
  - (c) si una **matrícula** vencida e impaga suspende (literal de D-241: no, "solo la cuota"). **Recomendada: no**;
  - (d) el alcance de "**cuenta en 0**": todas las facturas **vencidas** de esa inscripción con sus recargos (las no vencidas no cuentan, D-146), o el saldo total de la cuenta corriente de la persona (incluye facturas no vencidas y otras inscripciones). **Recomendada: las vencidas de la inscripción**, coherente con D-065 y D-146;
  - (e) si una inscripción que solo debe recargos se muestra "atrasada" (no suspende, D-292). **Recomendada: sí**, es deuda vencida.
  *Bloquea:* 09d.
- **Q9-2 — Cobro en efectivo con fecha anterior a su registro (D-266) y recargos ya emitidos.** D-243 fija que, para la transferencia, cuenta la fecha de subida y que los recargos emitidos después se anulan (D-290); el efectivo puede registrarse hasta 5 días después de cobrado (D-266) y un recargo pudo emitirse entre las dos fechas. (a) **La fecha del cobro (`paidOn`) cuenta como fecha para la mora y los recargos con fecha del hecho posterior se anulan solos**, igual que la transferencia. **Recomendada**: el alumno pagó antes del recargo; la demora es del registro. (b) En efectivo cuenta la fecha de registro y no se anula nada. *Bloquea:* solo c12 (09c).

---

## Partición y DoR (21-oct)

> [!important] Reemplaza a F3, F4 y la tabla c01–c12 de V2-09c (quedan arriba como historia; **no se implementan como están**). Reescrito sobre el modelo diario vigente: recargo por día (D-330), días desde el vencimiento original (D-331), ND al cierre de mes y ND final al pagar (D-332), base = precio final aun con NC parcial (D-297, D-377, #241), anulación parcial por días (D-378). D-377 parcial: **no hay camino de producción en que una NC salde una cuota** (D-167/D-202/D-127, D-238), así que 09c no contempla "NC que salda" como fecha de corte. Código verificado en `origin/develop` `f74f6f49` (PRs hasta #254; #255 en revisión), rutas relativas a `backend/src/main/java/com/red_escuela/backend/`. Revisión DoR de solo lectura (Opus, 21-oct).

### 1. Qué ya existe y se reutiliza (no se reescribe)

| Pieza | Dónde | Para qué sirve en 09c |
|---|---|---|
| Fecha de pago de la cuota = `effective_date` de la imputación vigente (fecha del dinero que completó la cuota) | `billing/account/domain/AllocationSchedule.java:26,37`; `billing/account/service/InvoiceSettlementQueryService.java:19-22` | es la "fecha para la mora" de D-243/D-308; 09c no inventa otra |
| Efectivo con fecha anterior: `paidOn` del cobro → crédito con esa fecha | `billing/payment/operation/RegisterCashPaymentOperation.java:99,114` | D-308 **ya es alcanzable hoy** (hasta 5 días el administrativo, más con el director, D-266) |
| Transferencia: `paidOn` = **día de la aprobación**, no de la subida | `billing/payment/operation/ApproveBankTransferReceiptOperation.java:74,81,83` | D-243/D-320 **no se cumplen hasta V2-04b1/04b2** (ver §4) |
| Detección del exceso (solo `warn` + métrica) | `billing/collections/service/LateFeeOverchargeRecorder.java:43-61`, llamado desde `LateFeeAccrualService.java:34-38` (listener `LateFeeOnInvoiceSettledListener.java:24-30` y recuperación nocturna `LateFeeAccrualStep.java:62-75`) | 09c reemplaza el `warn` por la NC (D-378) |
| Corrección parcial de una ND por días, con NC, tabla `late_fee_charge_correction`, exclusión de rangos, complemento HALF_UP, ventana fiscal y aviso a Secretaría (D-375, #235/#237) | `collections/domain/LateFeeWithdrawalCorrectionCalculator.java:19-58`, `LateFeeChargeCorrection.java:64-83`, `collections/service/LateFeeCorrectionIssuer.java:78-124`, `collections/operation/LateFeeCorrectionCreditNoteOperation.java:91-133`, `note/service/LateFeeCorrectionCreditNoteIssuer.java:38-59`, `db/migration/V116__late_fee_correction_after_withdrawal.sql:26-57` | **es el mecanismo de D-378**: se generaliza por causa en vez de construir otro. Nota: si la NC cubre toda la deuda impaga de la ND, el emisor ya usa la cancelación (ND → `CANCELLED`, clave no liberada, D-202; `LateFeeCorrectionCreditNoteIssuer.java:41-48`) |
| Guardarraíles que ya contemplan ese emisor | `test/.../architecture/ArchitectureRules.java:140-159` (`cancellationApplicationsAreBuiltOnlyByTheCancellationOperation`, `lateFeeCorrectionCreditNotesAreIssuedOnlyByTheirOperation`) | reutilizar **la misma operación y el mismo emisor** evita tocar reglas de ArchUnit (lección E) |

### 2. Contradicciones y hallazgos (spec ↔ registro ↔ código)

| # | Hallazgo | Evidencia | Se resuelve con |
|---|---|---|---|
| H-1 | F3.2 y c01 anulan "ND enteras con fecha del hecho posterior" (modelo mensual) | F3 arriba; D-330/D-332 | **D-378**: NC parcial por los días sobrantes de cada ND; entera solo si todos sus días sobran |
| H-2 | F3.1 y c04 usan la fecha verificada del banco (D-259) | D-259 "reemplazada parcialmente por D-320" | **D-320**: fecha distinta → se rechaza; c04 queda **sin objeto** |
| H-3 | La spec quería columnas `annulled_by_credit_note_id`, `annulment_cause`, `annulment_payment_id` en `late_fee_charge` | nunca se crearon; existe `late_fee_charge_correction` (V116) | se generaliza `late_fee_charge_correction` (§3, migración) |
| H-4 | La spec disparaba con `PaymentApprovedEvent` | el código corta por imputación (`InvoicePaidDomainEvent` + `effective_date`, 09b2b) | se mantiene el disparador de 09b2b (un pago puede saldar varias cuotas con fechas distintas) |
| H-5 | **El exceso dentro de la gracia se mide mal**: el registrador cuenta solo los días posteriores a la fecha de pago, pero D-331 dice "si paga dentro de la gracia, 0" (todos los días de la ND sobran) | `LateFeeOverchargeRecorder.java:53` (`chargedDaysAfter(paymentDate)`), `LateFeeAccrualPeriod.java:26-37` | D-331: con fecha de pago ≤ vencimiento + gracia (de la versión del vencimiento, D-288) se anulan **todos** los días cobrados |
| H-6 | **La recuperación nocturna excluye los pagos dentro de la gracia**, y un test lo fija | `LateFeeChargeRepository.java:27-33` (`effective_date > due_date + gracia`); `test/.../collections/service/LateFeeSettlementConcurrencyIT.java:170` (`aPaymentInsideTheGraceIsNotACandidateOfTheNightlyRecovery`) | la regla cambia por D-331: candidato si tiene días cobrados por anular. El test se reescribe con su ID nuevo (cambio de regla, no aflojarlo) |
| H-7 | I-11c y I-11i rompen con correcciones por pago: I-11c exige `charged_days − corregidos = días habilitados y no congelados`; I-11i exige `reason = 'LATE_FEE_CORRECTION'` y día > fin de inscripción **para toda corrección** | `test/.../billing/invariant/BillingInvariantChecker.java:368-373`, `:411-428` (`:424`) | I-11c descuenta también los días posteriores a la fecha de pago; I-11i se acota a `cause = 'BACKDATED_WITHDRAWAL'`; regla nueva I-11j (§3) |
| H-8 | La NC de D-375 usa `LATE_FEE_CORRECTION`; D-378 dice `LATE_FEE_ANNULMENT` | `LateFeeCorrectionCreditNoteIssuer.java:46,50`; D-378 | **D-378 manda**: motivo `LATE_FEE_ANNULMENT` para las correcciones por pago. Ya está en el CHECK (`V116…sql:1-3`) y en el contrato (`contracts/openapi.json:959,1853`): sin cambio de contrato |
| H-9 | El tablero Financiero cuenta como "recargos anulados" solo `LATE_FEE_ANNULMENT`: las correcciones por baja (D-375) no aparecen | `billing/reporting/service/LateFeesMetricQuery.java:56-58` | fuera de alcance → Q-09c-2 (no bloquea) |
| H-10 | b31 (V2-04: "la fecha de subida queda como fecha del pago para la mora", D-243) **no está asignado a ningún paquete** de V2-04 (04b1 lista b01, b04–b13, b21, b24–b25, b30; 04b2 b02–b03, b14–b20, b22–b23, b26–b29) | [[Fase V2-04 - Pagos y puerto de pasarelas]] §2 de la DoR | asignarlo a **04b2** (la aprobación es la que escribe `paidOn` y el crédito); avisar a la DoR de 04b1 que corre en paralelo |
| H-11 | El registro del repo no tiene D-320 ni D-400 | `docs/billing/decision-registry.md` (327 filas; `grep` sin D-320/D-400) | 09c2 copia D-320 y 09c3 D-400 textual desde Obsidian si los citan (lección A) |
| H-12 | D-291 (cuota cancelada por error con recargos) **no está implementada**: `CANCEL_INVOICE` no toca las ND de la cuota | `note/service/CancelInvoiceOperation.java:85` (sin referencias a `late_fee_charge`) | paquete propio 09c3; mismo mecanismo que D-400 (baja retroactiva, 03c2b2) |
| H-13 | Reversión de la imputación que causó una anulación: los días anulados quedan "cubiertos" por el período de la ND y el planner no los vuelve a cobrar | `LateFeeAccrualPlanner` usa `findCoveredPeriodsByOriginInvoiceId` (`LateFeeChargeRepository.java:17-19`); reversión sin llamador en producción (`CurrentAccountAllocationService.java:143-168`, recién en 04c1) | **inalcanzable hoy** (como D-377) → Q-09c-1, se implementa con 04c1 |

### 3. Diseño acordado para 09c1 (D-378 + D-331)

1. **Disparo:** el mismo de 09b2b. `LateFeeAccrualService.reconcileLateFeesOfSettledInvoice` (`:34-38`) deja de llamar a `LateFeeOverchargeRecorder` y llama a un servicio nuevo `LateFeeSettlementCorrectionService.correctLateFeesChargedAfterThePaymentOf(originInvoiceId, settlement, today)`, que recorre cada `late_fee_charge` del origen y corrige cada uno en su propia transacción con el emisor existente (cuenta primero, después la ND; `LateFeeCorrectionIssuer.java:90-94`).
2. **Qué días sobran por ND** (puro, `billing.collections.domain`, PIT): `LateFeePaymentDateCorrectionCalculator.planCorrectionOfDebitNote(LateFeeChargeSnapshot charge, List<AppliedLateFeeCorrection> alreadyCorrected, LocalDate paymentDate, boolean paidWithinGrace, Predicate<LocalDate> chargedOn)`:
   - `paidWithinGrace` (`paymentDate ≤ dueDate + gracia` de la versión del vencimiento, D-288/D-331) → candidatos = todos los días del período;
   - si no → días del período **posteriores** a `paymentDate` (el día del pago se cobra, D-330 decisión 4 de 09b2);
   - menos los ya corregidos por cualquier causa, solo días con `chargedOn` (habilitado y no congelado);
   - crédito = complemento `HALF_UP(base × tasa × netos) − HALF_UP(base × tasa × (netos − corregidos))`, igual que `LateFeeWithdrawalCorrectionCalculator.java:54-58` (un solo redondeo por documento, D-099). Si el cálculo se puede compartir con el de baja sin `if` por causa, mejor (Strategy por causa; lo decide el implementador y lo declara).
3. **Causas** (`LateFeeCorrectionCause`): suma `PAYMENT_DATED_BEFORE_CHARGED_DAYS` (D-378) y `PAYMENT_WITHIN_GRACE` (D-331). `LateFeeChargeCorrection.recordPaymentDateCorrection(chargeId, debitNoteId, accountId, creditNoteId, planned, settlementAllocationId, paymentDate, cause)`.
4. **Documento:** NC `LATE_FEE_ANNULMENT` (D-378), actor de proceso propio (`LateFeePaymentDateCorrection`), sin `AuthorizationRequest` (D-290), mismo receptor que la ND (D-244), fecha del hecho = `allocated_on` de la imputación (día en que se registró el pago). La ND original queda intacta (D-378); si todos sus días sobran y está impaga, el emisor la cancela (`CANCELLED`, clave no liberada, D-202). Si la ND ya estaba paga, el crédito queda a favor y se imputa (D-159, D-144; `LateFeeCorrectionCreditNoteOperation.java:108-112`).
5. **Generalizar sin duplicar:** `LateFeeCorrectionCreditNoteIssuer.issueCorrectionCreditNote` recibe motivo y nombre de proceso (hoy fijos, `:22,46,50`); `IssueLateFeeCorrectionCommand` lleva causa, fecha de referencia y justificación; `LateFeeCorrectionCreditNoteOperation.justificationOf` (`:144-147`) y el registro de la corrección (`:113`) dejan de suponer baja. Justificación: "Anulación del recargo por mora: N días posteriores al pago del dd/mm/aaaa (ND-…)"; dentro de la gracia: "… pago del dd/mm/aaaa dentro de la gracia (ND-…)".
6. **Idempotencia:** la barrera es `ex_late_fee_charge_correction_no_overlapping_days` + `uk_…_credit_note` (ya existen) más la verificación previa; desaparece el marcador `processed_effect` del registrador (`LateFeeOverchargeRecorder.java:63-66`, `LateFeeOverchargeMarker.java`) y su condición en la recuperación (`LateFeeChargeRepository.java:34-37`). La métrica `billing_late_fees_overcharged_days_total` pasa a contar los días **detectados**; las anulaciones se cuentan con la métrica existente `billing_late_fee_corrections_total{cause}` (`LateFeeCorrectionCreditNoteOperation.java:154`).
7. **ND en revisión** (el alumno subió comprobante de la ND): la Policy existente difiere (`CorrectionDebitNoteNotUnderPaymentReviewPolicy`); se reintenta al decidirse (generalizar `LateFeeCorrectionOnPaymentReviewDecidedListener.java:23-34`, hoy solo baja) y en el barrido nocturno.
8. **Ventana fiscal (D-325/D-375 por analogía):** si la NC sale más de 15 días después de `allocated_on` (solo en recuperación), se publica `LateFeeCorrectionIssuedAfterFiscalWindowEvent` y se avisa a Secretaría como en D-375 (`LateFeeCorrectionCreditNoteOperation.java:127-130`).
9. **Invariantes:** I-11c resta además los días posteriores a la fecha de pago vigente (o todos si pagó dentro de la gracia); I-11i solo para `BACKDATED_WITHDRAWAL`; **I-11j nuevo**: toda corrección por pago está dentro de su ND, sus días son posteriores a `payment_date` (o la causa es `PAYMENT_WITHIN_GRACE` y `payment_date ≤ vencimiento + gracia`), `payment_date` = `effective_date` de `settlement_allocation_id`, la imputación es del origen de la ND, motivo `LATE_FEE_ANNULMENT`, mismo receptor, monto = complemento (o menor solo si la línea no tenía más acreditable). Actualizar [[Estrategia de pruebas - Motor de facturación v2]].

**Migración 09c1a** (número: **V129 o siguiente libre**; V128 la reserva 07b2b4 para el drop de `scholarship` y **03c2b2 también apunta a V129+**: decide el orden de merge; sin out-of-order, el segundo en mergear renumera arriba del último de develop):
- `late_fee_charge_correction`: `alter column enrollment_end_date drop not null`; `add column settlement_allocation_id bigint references payment_allocation (id)`, `add column payment_date date`;
- `drop constraint ck_late_fee_charge_correction_cause` → `check (cause in ('BACKDATED_WITHDRAWAL','PAYMENT_DATED_BEFORE_CHARGED_DAYS','PAYMENT_WITHIN_GRACE'))`;
- `drop constraint ck_late_fee_charge_correction_after_end` → `check (cause <> 'BACKDATED_WITHDRAWAL' or (enrollment_end_date is not null and first_corrected_day > enrollment_end_date))`;
- `check ((cause = 'BACKDATED_WITHDRAWAL') = (settlement_allocation_id is null and payment_date is null))`; `check (cause <> 'PAYMENT_DATED_BEFORE_CHARGED_DAYS' or first_corrected_day > payment_date)`;
- índice por `settlement_allocation_id`. Sin backfill: las filas existentes son todas `BACKDATED_WITHDRAWAL` (verificar con una consulta en el test de migración). El trigger append-only (`V116…sql:56-57`) no impide `alter table`.

**Endpoints y contrato:** ninguno cambia. `CreditNoteReason` ya expone `LATE_FEE_ANNULMENT` (`contracts/openapi.json:959,1853`); `LateFeeCorrectionCause` no está en ningún DTO. `OpenApiSnapshotTest` debe quedar igual: **cualquier diferencia en `contracts/openapi.json` es una decisión de Gabriel** (la etiqueta `contract-break-approved` no está autorizada para 09c).

**Consumidores y sembradores a revisar (lecciones H, I, J):**
- Sembradores de `late_fee_charge_correction` (CHECK nuevos): `LateFeeCorrectionCreditNoteOperation`, `test/.../collections/service/{AbstractLateFeeCorrectionIT, LateFeeCorrectionAfterWithdrawalIT, LateFeeCorrectionBackupIT, LateFeeCorrectionConcurrencyIT, LateFeeCorrectionIntegrityIT, EnrollmentWithdrawalLateFeeFreezeIT}`, `collections/domain/LateFeeCorrectionDomainTest`, `architecture/fixture/billing/collections/LateFeeCorrectionShortcutFixture`, `invariant/BillingInvariantChecker` (inserciones por SQL de sus tests).
- Lectores del exceso: `LateFeeSettlementIT.java:221,371,391`, `LateFeeSettlementConcurrencyIT.java:152,170`, `collections/domain/LateFeeSettlementProperties.java:84-85,167`, `collections/repository/LateFeeOverchargeMarkerTest`.
- Notificación al alumno: `notification/CreditNoteNotificationListener.java:48-55` (texto específico por motivo, en castellano).
- Correr antes de empujar: `architecture/` completo, `billing/catalog/` (las Policies suman `D-378`/`D-331` en `@PolicyRule.decisions` → regenera `docs/billing/policy-catalog.md`), `billing/invoice/domain/` (no agregar métodos públicos a `Invoice`), y las clases de arriba.

### 4. Dependencia con V2-04b1/04b2 (fecha de subida, D-243/D-320)

- **09c no necesita a 04b1 para su lógica**: corta con `effective_date` de la imputación, que para el efectivo ya es la fecha del cobro. Lo que falta es que la transferencia **lleve la fecha de subida** hasta ese `effective_date`: 04b1 guarda `uploaded_at` (spec V2-04 línea 195) y la aprobación (04b2) tiene que escribir `paidOn` = fecha de subida y acreditar con esa fecha (hoy usa `today`, `ApproveBankTransferReceiptOperation.java:74,81,83`). Con eso, D-243 y D-290 salen solos por 09c1 (sin código nuevo en collections).
- **Antes de 04b1 se puede hacer todo 09c1** (efectivo con fecha anterior, D-308; dentro de la gracia, D-331) y 09c3 (D-291). Solo **09c2** (tests de transferencia) espera a 04b1 **y** 04b2.
- Coordinación con 04b1: un comprobante subido dentro de la gracia (después del vencimiento) deja la cuota en `PAYMENT_UNDER_REVIEW` si sigue `PENDING` (la máquina solo permite `PENDING → PAYMENT_UNDER_REVIEW`, `invoice/domain/InvoicePaymentStatusStateMachine.java:19`); si 04b1 lo rechaza por D-154 y la cuota vence, el cierre emite y la aprobación posterior con fecha dentro de la gracia anula todo por 09c1. Las dos variantes quedan cubiertas; la DoR de 04b1 decide cuál aplica.

### 5. Subpaquetes

| Orden | Paquete | Alcance | Tests | Migración | Depende de | Base → ×1,5 (+ revisión Opus, mueve plata) |
|---|---|---|---|---|---|---|
| 1 | **V2-09c1a** Anulación parcial por fecha de pago | §3 puntos 1–6 y 9: calculadora, causas, generalización de operación/emisor, servicio de corrección en el listener y en la recuperación existente, migración, I-11c/i/j, reescritura de los tests del registrador | C1-01…C1-13 | V129+ | develop actual | ~60k → **~90k** |
| 2 | **V2-09c1b** Recuperación, revisión y escenarios | recuperación nocturna con D-331 (consulta `LateFeeChargeRepository.java:21-41`), ND en revisión diferida y reintentada (§3.7), ventana fiscal (§3.8), texto del aviso, concurrencia, temporal y jqwik, filas del registro (D-378 y D-331 → `implementada`, D-308 → `parcial` hasta 09c2) | C1-20…C1-27 | no | 09c1a | ~45k → **~68k** |
| 3 | **V2-09c2** Transferencia con fecha de subida | solo tests (y, si 04b2 no lo hizo, el `paidOn` = subida en la aprobación, declarado); fila D-320 en el registro del repo | C2-01…C2-04 | no | 09c1a, **V2-04b1 y V2-04b2** (con b31 asignado) | ~25k → **~38k** |
| 4 | **V2-09c3** Cuota cancelada por error con recargos (D-291) | en `CANCEL_INVOICE` con `BILLING_ERROR`/`CANCELLATION` de una cuota, cancelar en la **misma transacción** sus ND vivas con NC `LATE_FEE_ANNULMENT` (cuenta primero, ND por id ascendente); si una falla, nada se cancela; la clave de la ND no se libera (D-202); compartir el servicio con D-400 de 03c2b2 | C3-01…C3-05 | no previsto (si hace falta auditar origen→ND, V-siguiente) | develop actual; coordinar con **03c2b2** (D-400 usa lo mismo: el primero que mergea crea el servicio) | ~50k → **~75k** |

Total ≈ 180k base → **~270k**, más una revisión Opus por paquete que mueve plata (09c1a, 09c1b, 09c3). Orden: 09c1a → 09c1b; 09c3 en paralelo con 09c1a (no comparten archivos salvo `BillingInvariantChecker`: coordinar); 09c2 al final.

### 6. Tests por subpaquete

Valores por defecto (los de 09b2): precio final **100.000,00**, tasa **0,20 % diaria** (200,00 por día), **sin gracia**, ND a 10 días, cobro habilitado, congelar en sí, la cuota vence el **11/3/2027**; cierre de marzo = ND 12–31/3, 20 días, 4.000,00. Herramientas: **JUnit**, **TC** (Testcontainers), **MutableClock** + `BillingInvariantChecker.assertAllBillingInvariantsHold()` en cada paso, **Hilos**, **jqwik** (≥ 1000, semilla fija), **PIT**. Todo test con `@Tag("D-xxx")`; cada uno visto en rojo con su sabotaje antes de darlo por bueno.

#### V2-09c1a

| ID | Test | Dado | Cuando | Entonces | D-xxx | Herramienta | Sabotaje que debe hacerlo fallar |
|---|---|---|---|---|---|---|---|
| C1-01 | `backdatedCashPaymentAnnulsOnlyTheDaysAfterThePaymentDate` | cierre de marzo emitido | el 2/4 el administrativo carga un efectivo del 28/3 que salda la cuota | NC `LATE_FEE_ANNULMENT` 600,00 (29–31/3, 3 días), sin `AuthorizationRequest`; corrección `PAYMENT_DATED_BEFORE_CHARGED_DAYS` con `settlement_allocation_id` y `payment_date` 28/3; ND sigue emitida con pendiente 3.400,00; ninguna ND nueva | D-378, D-308, D-290 | MutableClock + TC + invariantes | cortar con `allocated_on` (2/4): no hay NC; o contar con `isBefore`: 4 días |
| C1-02 | `paymentDatedBeforeTwoClosesAnnulsTheLaterDebitNoteInFull` | cierres de marzo y abril emitidos | el director carga el 2/5 (con motivo) un efectivo del 28/3 | marzo: NC 600,00; abril: NC 6.000,00 que **cancela** la ND (`CANCELLED`), su `charge_key` no se libera y el cierre siguiente no la reemite | D-378, D-202, D-266 | MutableClock + TC | corregir solo la ND más nueva |
| C1-03 | `paymentWithinGraceLoadedAfterACloseAnnulsEveryChargedDay` | gracia 10; detectada vencida el 22/3; cierre 12–31/3 (4.000,00) | el director carga el 2/4 un efectivo del 20/3 | NC 4.000,00 que cancela la ND; causa `PAYMENT_WITHIN_GRACE` | D-331, D-378 | MutableClock + TC | usar `chargedDaysAfter(paymentDate)` (`LateFeeAccrualPeriod.java:26`): 2.200,00 |
| C1-04 | `graceBorderDecidesBetweenFullAndPartialAnnulment` | gracia 10, cierre emitido | efectivos del 21/3 y del 22/3 (dos cuotas) | 21/3: anula los 20 días; 22/3: anula 23–31/3 (9 días, 1.800,00) | D-331 | MutableClock + TC | `>=` en vez de `>` en la comparación con vencimiento + gracia |
| C1-05 | `annulmentOfAnAlreadyPaidDebitNoteLeavesTheCreditInFavour` | cierre emitido | el 2/4 un efectivo del 28/3 por 104.000,00 paga cuota y ND | NC 600,00 sobre la ND `PAID`, queda 600,00 a favor (I-01, I-09) | D-378, D-159, D-144 | TC + invariantes | aplicar la NC solo si la ND está impaga |
| C1-06 | `annulmentIsIssuedOnceAcrossRedeliveryAndConcurrentReconciliation` | C1-01 | el evento se reentrega y dos hilos concilian; verificación previa desactivada (`@MockitoSpyBean`) | una sola NC; el perdedor termina "ya corregido" sin 500 (23P01/23505 traducidos) | D-378 | Hilos + TC | quitar la exclusión del traductor (`LateFeeCorrectionIssuer.java:44-45`) |
| C1-07 | `paymentAnnulmentNeverOverlapsAWithdrawalCorrection` | baja retroactiva el 25/3 ya corregida (26–31/3, D-375) | después se carga un efectivo del 20/3 | NC de 21–25/3 (5 días, 1.000,00); ningún día corregido dos veces; suma de NC ≤ ND | D-378, D-375 | TC + invariantes | ignorar `alreadyCorrected` en la calculadora |
| C1-08 | `annulmentCreditIsTheHalfUpComplementOfTheNetDays` | base 100.001,00 al 0,17 %, ND de 20 días (3.400,03) | se anulan 3 días | NC 510,00 (3.400,03 − 2.890,03); calcular los 3 días directo daría 510,01 | D-099, D-378 | JUnit + PIT | `round(base × tasa × días anulados)` |
| C1-09 | `annulmentCreditNoteIsAuditedWithThePaymentAndTheRecipient` | C1-01 | se emite | NC referencia la ND, mismo `recipient_snapshot`, fecha del hecho 2/4, justificación "3 días posteriores al pago del 28/03/2027"; la imputación lleva al `payment_id` del efectivo por `payment_allocation_source` | D-244, D-290, D-376 | TC | guardar la imputación de otra cuota |
| C1-10 | `paymentDateCorrectionCalculatorPlansTheRightDays` | matriz: pago antes del período, dentro, después; dentro de la gracia; días deshabilitados (D-380); días ya corregidos; 0 días | se planifica | días y crédito esperados; vacío cuando no sobra nada | D-378, D-331, D-380 | JUnit + PIT (≥ 90 %) | cualquier borde de arriba |
| C1-11 | `invariantCheckerDetectsEachPaymentCorrectionViolation` | escenario limpio con correcciones por pago y por baja; inserciones por SQL: día ≤ fecha de pago, crédito > complemento, motivo `LATE_FEE_CORRECTION` con causa de pago, imputación de otra factura, `PAYMENT_WITHIN_GRACE` con pago fuera de la gracia | corre el checker | limpio verde (I-11c ya no da falso positivo); cada inserción, una violación I-11j | D-378, D-331 | TC | dejar I-11c/I-11i como están |
| C1-12 | `migrationGeneralizesCorrectionCausesAndKeepsWithdrawalRows` | Flyway hasta V127 con una corrección de baja | migra | la fila sigue; una causa de pago sin imputación, una baja sin fin y un día ≤ fecha de pago los rechaza el CHECK | D-378, D-375 | TC (migración con datos de forma vieja) | olvidar el CHECK de coherencia por causa |
| C1-13 | `collectionsCorrectionArchitectureAndCatalog` | — | `architecture/`, `billing/catalog/`, `billing/invoice/domain/` | verdes; catálogo regenerado; sin reglas de ArchUnit tocadas ni almacén regenerado | — | ArchUnit + `PolicyCatalogTest` | — |

Tests existentes que **cambian de regla** (D-378/D-331; no es aflojarlos, se anota el ID nuevo en el PR): `LateFeeSettlementIT.java:221` (`paymentDatedBeforeAnIssuedCloseIssuesNothingAndRecordsTheExcess` → C1-01), `:371` y `:391` (los días anulados = los que hoy cuenta como exceso), `LateFeeSettlementConcurrencyIT.java:152` (la recuperación emite la NC una vez), `LateFeeSettlementProperties.java:84-85,167` (lo reportado pasa a lo anulado; la propiedad sigue comparando contra el oráculo día por día), `LateFeeOverchargeMarkerTest` (se borra con el marcador, declarado).

#### V2-09c1b

| ID | Test | Dado | Cuando | Entonces | D-xxx | Herramienta | Sabotaje |
|---|---|---|---|---|---|---|---|
| C1-20 | `nightlyRunAnnulsTheDaysOfASettlementWhoseListenerNeverRan` | listener fallado (excepción inyectada) en C1-01 y en C1-03 | barridos del 3/4 y 4/4 | una sola NC en cada caso; el pago dentro de la gracia **es** candidato (reemplaza `LateFeeSettlementConcurrencyIT.java:170`) | D-378, D-331 | TC + MutableClock | dejar el filtro de gracia de `LateFeeChargeRepository.java:27-33` |
| C1-21 | `annulmentWaitsWhileTheDebitNoteIsUnderReviewAndRetriesOnDecision` | ND en `PAYMENT_UNDER_REVIEW` | se carga el efectivo del 28/3; después se aprueba / rechaza el comprobante de la ND | diferida sin NC; al decidirse, NC 600,00 una vez | D-153, D-378 | TC + Awaitility | reintento solo para la causa de baja |
| C1-22 | `annulmentIssuedAfterTheFiscalWindowNotifiesTheSecretariat` | listener caído 20 días | la recuperación emite la NC | `LateFeeCorrectionIssuedAfterFiscalWindowEvent` y aviso a Secretaría; a los 10 días, sin aviso | D-325, D-375 (analogía), D-378 | TC + MutableClock | medir desde la fecha del pago en vez del registro |
| C1-23 | `studentIsNotifiedOfTheDaysAnnulledByTheirPaymentDate` | C1-01 / C1-03 | se emite | aviso en castellano con ND, días y fecha del pago (texto del cuestionario si Gabriel lo cambia) | D-117, D-378 | TC | texto genérico de NC |
| C1-24 | `concurrentBackdatedPaymentAndMonthCloseNeverChargeADayAfterThePaymentDate` | cuota impaga | carga del efectivo del 28/3 y cierre del 1/4 a la vez | según el orden de commit: ND final 12–28/3, o cierre 12–31/3 + NC 29–31/3; neto 17 días; sin deadlock (cuenta primero) ni 500 | D-378, D-332 | Hilos | listener síncrono dentro de la imputación |
| C1-25 | `temporalScenarioOfBackdatedPaymentsKeepsNetDaysEqualToTheOracle` | marzo–julio, 6 cuotas: efectivo atrasado 1–5 días, director 30 días, dentro de la gracia, con baja congelada, con ND paga | barridos reales día a día | días netos por cuota = oráculo; invariantes I-01…I-11j todos los días | D-330, D-331, D-378, D-293 | MutableClock + TC | cualquier borde anterior |
| C1-26 | `netChargedDaysMatchTheOracleWithBackdatedPayments` | extensión de `LateFeeSettlementProperties`: pagos con fecha anterior a cierres, dentro de la gracia | después de cada paso | días cobrados − anulados = oráculo independiente día por día | D-330, D-331, D-378 | jqwik | oráculo con el mismo código que producción |
| C1-27 | `decisionRegistryRowsOfLatePaymentAnnulment` | — | `BillingDecisionRegistryTest` | filas D-378 y D-331 `implementada`, D-308 `parcial (transferencia en V2-09c2)`, copia textual de Obsidian; recontar filas tras mergear develop | — | JUnit | — |

#### V2-09c2 (después de V2-04b1 y V2-04b2)

| ID | Test | Dado | Cuando | Entonces | D-xxx | Herramienta |
|---|---|---|---|---|---|---|
| C2-01 | `lateUploadedReceiptApprovedAfterACloseAnnulsTheDaysAfterTheUpload` | vencida el 11/3; comprobante subido el 25/3 con transferencia del 25/3; cierre 12–31/3 | se aprueba el 2/4 | `effective_date` 25/3; NC 1.200,00 (26–31/3) | D-243, D-320, D-378 | MutableClock + TC |
| C2-02 | `rejectedReceiptKeepsEveryLateFee` | el mismo | se rechaza | ninguna NC; los cierres siguen | D-290 | MutableClock + TC |
| C2-03 | `receiptWithDifferentTransferDateIsRejectedAndAnnulsNothing` | subido el 25/3, transferencia verificada del 27/3 | se intenta aprobar | rechazado (D-320), ninguna NC | D-320 | TC |
| C2-04 | `receiptUploadedWithinGraceAndApprovedAfterACloseChargesNothing` | gracia 10; subido el 18/3 (según cómo lo resuelva 04b1: en revisión o vencida con cierre) | se aprueba el 2/4 | 0 días netos (sin ND o con NC total, causa `PAYMENT_WITHIN_GRACE`) | D-331, D-243, D-153 | MutableClock + TC |

#### V2-09c3

| ID | Test | Dado | Cuando | Entonces | D-xxx | Herramienta |
|---|---|---|---|---|---|---|
| C3-01 | `cancellingAnInstallmentForBillingErrorAnnulsItsLiveLateFeesInTheSameOperation` | marzo con cierres de marzo y abril | se cancela por `BILLING_ERROR` | las dos ND `CANCELLED` con NC `LATE_FEE_ANNULMENT` en la misma transacción; la reemitida empieza sin recargos | D-291 | TC + invariantes |
| C3-02 | `aFailedLateFeeAnnulmentRollsBackTheInstallmentCancellation` | ídem, fallo inyectado en la segunda ND | se cancela | nada cancelado | D-291 | TC |
| C3-03 | `annulledLateFeeIsNeverReissued` | ND anulada | el barrido corre otra vez | no se reemite (clave no liberada) | D-202 | TC |
| C3-04 | `paidLateFeeAnnulledByCancellationLeavesTheCreditInFavour` | ND paga | se cancela la cuota | crédito a favor | D-291, D-159 | TC + invariantes |
| C3-05 | `reissuedInstallmentAccruesFromItsOwnDueDate` | C3-01 | la reemitida vence y no se paga | sus cierres desde su propio vencimiento | D-291, D-330 | MutableClock + TC |

### 7. Decisiones que resuelve el registro (no se preguntan)

- Motivo de la NC por pago: `LATE_FEE_ANNULMENT` (D-378), sin pedido al director y auditada con el pago (D-290).
- Fecha que corta: la del dinero, efectivo (D-308) y transferencia por subida (D-243, D-320); fecha verificada distinta → rechazo (D-320, reemplaza D-259; c04 sin objeto).
- Dentro de la gracia: 0 días (D-331). Día del pago: se cobra (D-330).
- Base: precio final también con NC parcial (D-297, D-377); el corte por NC que salda la cuota no tiene camino (D-377 parcial).
- ND paga anulada: a favor (D-159, D-144). Anular no libera la clave (D-202). Habilitación por días (D-380).
- Ventana de 15 días y aviso a Secretaría: por analogía con D-325/D-375, medida desde el registro del pago. *Si Gabriel prefiere otra referencia, va al cuestionario; no bloquea 09c1a.*

### 8. Preguntas abiertas para Gabriel

- **Q-09c-1 — Se revierte el pago cuya fecha anuló días de recargo** (revocación o contracargo de V2-04c1; hoy sin camino en producción, H-13). Ejemplo: efectivo del 28/3 cargado el 2/4 anuló 29–31/3; el 10/4 se revierte ese cobro. (a) **Los días anulados vuelven a cobrarse con una ND de reposición por exactamente esos días** (y los siguientes corren como en 09b2b, D-379). **Recomendada:** la mora corre hasta el pago real; requiere que el planner cuente "cubierto neto" y relajar la exclusión de rangos para la reposición. (b) Los días anulados se pierden: solo se cobra desde la reversión. (c) Se anula la NC de anulación (no existe "anular una NC" en el modelo; desaconsejada). *Bloquea:* nada de 09c; un test de 04c1.
- **Q-09c-2 — Tablero Financiero: ¿las correcciones por baja (D-375, `LATE_FEE_CORRECTION`) cuentan como "recargos anulados"?** Hoy solo cuenta `LATE_FEE_ANNULMENT` (H-9), así que con 09c las anulaciones por pago aparecen y las de baja no. (a) **Sí, sumar las dos en "anulados". Recomendada** (para el instituto es el mismo efecto: recargo que no se cobra). (b) Serie aparte "corregidos por baja". (c) Dejarlo como está. *Bloquea:* nada (paquete chico de reporting aparte).
- **Q-09c-3 (opcional) — Texto del aviso al alumno.** Propuesta: "Ajustamos el recargo por mora ND-… : no te cobramos los N días posteriores a tu pago del dd/mm (nota de crédito NC-… por $ …)." y, dentro de la gracia, "… porque pagaste dentro del plazo de gracia". Si no responde, se usa este texto. *Bloquea:* solo C1-23.

### 9. ¿Se puede lanzar ya?

**Sí, V2-09c1a se puede lanzar ya** sobre develop actual: no depende de V2-04b1/04b2 (el efectivo con fecha anterior ya es real), no tiene preguntas que lo bloqueen (Q-09c-1 es de 04c1, Q-09c-2 y Q-09c-3 no tocan 09c1a), no cambia contrato y su migración es V129+ (coordinar el número con 07b2b4 = V128 y 03c2b2 = V129+ según el orden de merge). 09c3 también puede ir en paralelo (coordinar `BillingInvariantChecker` y el servicio compartido con 03c2b2). 09c2 espera a 04b1 **y** 04b2, con b31 asignado a 04b2.
