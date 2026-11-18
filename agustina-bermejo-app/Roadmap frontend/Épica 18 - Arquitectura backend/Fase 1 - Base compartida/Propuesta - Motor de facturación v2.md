---
proyecto: agustina-bermejo-app
tipo: propuesta
estado: decisiones tomadas
---

# Propuesta — Motor de facturación v2

Pedido de Gabriel (4 de octubre de 2026): "esto no está blindado, tiene muchos huecos, es endeble". Quiere una factura con renglones y un motor de estados, un pago con toda la información del medio de pago y su ciclo (rechazos incluidos) que impacte la factura, descuentos como objetos propios, un alumno que paga a la vez carrera, cursos y cargos sueltos, y un proceso mensual confiable con registro por alumno y reintento de lo que falló.

Esta versión incorpora las **correcciones y respuestas de Gabriel** a la primera propuesta (sección 2) y su **regla de nombres** (sección 3). Todo el documento usa los nombres del glosario.

**Actualización 6 de octubre de 2026.** Se incorporan las decisiones nuevas de Gabriel (§2.3 a §2.5, IDs D-127 a D-169 del [[Registro de decisiones de facturación]]). Las de mayor impacto: **no hay pagos parciales** (desaparece `PARTIALLY_PAID`), **la deuda nunca se cancela ni se condona por una baja**, **cancelar es siempre una NC por el total impago** que lleva la factura a `CANCELLED`, **descuentos tipados por tipo de factura**, el **estado `PAYMENT_UNDER_REVIEW`** que impide vencer una factura con comprobante presentado a tiempo, y la **cuenta corriente del alumno** (`StudentCurrentAccount` con movimientos `CurrentAccountEntry`) como centro del modelo de dinero, que reemplaza al saldo a favor como objeto aparte. Las consecuencias que Gabriel pidió marcar como interpretación quedan como "a confirmar" en la sección 15.

**Insumos:** [[Auditoría - Blindaje del motor de facturación]], las fases [[Fase 18.10 - Emisión mensual de cuotas]] a [[Fase 18.15 - Políticas de cargos y estado de cobranza]] con sus decisiones, y tres investigaciones de esta sesión (scratchpad `investigacion-billing/`): `01-open-source.md` (Kill Bill, Lago, ERPNext, Odoo, OpenEduCat, lectura de código), `02-saas.md` (Stripe, Chargebee, Zuora, Recurly, Mercado Pago, documentación) y `03-modelo-actual.md` (auditoría de `develop` en `b4fbe2d`, con 18.13a mergeada).

**Citas.** Nuestro código: `B/` = `backend/src/main/java/com/red_escuela/backend/billing/`, `M/` = migraciones. Precedentes: `KB` Kill Bill, `LAGO` lago-api, `ERP` erpnext, `ODOO` addons/account, con archivo:línea tal como los leyó la investigación. **[S]** = visto solo en resúmenes de búsqueda.

**Qué es y qué no es.** Es la arquitectura objetivo con las decisiones cerradas y el plan para partirla en fases. No es una spec lista para un agente: cada fase se escribe con la skill `spec-writing` sobre esta base, después de responder las preguntas nuevas de la sección 15. No se escribió ni se corrió código.

---

## 1. Resumen ejecutivo

1. **Causa de fondo:** el modelo actual mezcla conceptos. Un solo enum describe a la vez el documento y el cobro; el monto de una factura emitida cambia con ajustes y recargos; el pago nace confirmado y nunca cambia; descuentos, recargos, condonaciones y notas de crédito son todos `InvoiceAdjustment`. Por eso las guardas terminan repartidas en servicios.
2. **La factura (`Invoice`) tiene dos estados persistidos, cada uno con su máquina de estados e historial:** el del documento (`InvoiceDocumentStatus`: borrador, esperando pago, emitida, descartada) y el de cobro (`InvoicePaymentStatus`: pendiente, pago en revisión, pagada, vencida, anulada; **no existe la condonación**, I1). **No hay pagos parciales** (D-136): una factura se paga completa o no se paga. El de cobro solo lo cambia la máquina de estados ante eventos (pago imputado, comprobante presentado o rechazado, vencimiento detectado por el proceso nocturno, nota de crédito total, reversión de pago), y un chequeo nocturno lo compara contra el saldo real.
3. **Lo emitido no se toca nunca.** Renglones (`InvoiceLine`) y descuentos (`InvoiceDiscount`) se fijan al emitir, **todos en montos positivos**. Las correcciones son documentos nuevos: nota de crédito (`CreditNote`) o de débito (recargo por mora como `DebitNote`). **Cancelar una factura es emitir una NC por el total impago**: la factura no se edita, pero la máquina la pasa a `CANCELLED` (D-127). Queda listo para AFIP.
4. **Pagos con pasarelas intercambiables:** un `Payment` con estados normalizados y el estado crudo del proveedor guardado, detrás de un puerto `PaymentGateway` con un adaptador por proveedor (Mercado Pago, dLocal, y uno manual para efectivo y transferencia) que declara sus capacidades. Nada de Mercado Pago fuera de su adaptador.
5. **Imputación siempre a la factura más vencida primero, documento completo por documento completo** (también para la matrícula que habilita la inscripción, D-128); el dinero que no cubre una factura completa queda como saldo a favor (`StudentCreditBalance`, movimientos inmutables), que también se aplica a la más vencida. Reversión de pagos implementada desde el inicio (contracargo, devolución, comprobante aprobado por error).
6. **Descuentos tipados y sin acumulación:** cada descuento se define para un solo tipo de factura (cuota mensual, pago anual, matrícula…) y solo se aplica a ese tipo; entre los del mismo tipo se aplica solo el más conveniente para el alumno; el que no se aplica no consume cuotas. Cada descuento aplicado dice "cuota 2 de 3".
7. **Pago anual a demanda, solo para alumnos sin beca:** una factura de tipo pago anual con las 10 cuotas (marzo a diciembre) y el descuento anual, sin matrícula, que espera que el pago se **inicie** dentro del plazo (por ejemplo 48 h) y después su aprobación; si se aprueba, se emite y se confirma el plan; si no se inicia a tiempo o se rechaza, se descarta y sigue mensual.
8. **La baja no cancela deuda:** las facturas impagas de un alumno dado de baja siguen `PENDING`/`OVERDUE` y tiene que pagarlas para reinscribirse o reactivarse. En la baja voluntaria el mes en curso no se devuelve; solo se acreditan los meses posteriores ya pagados. **La condonación no existe** (I1): toda reducción de deuda es una nota de crédito justificada y aprobada por el director.
9. **Tres jobs separados:** el proceso nocturno diario (`NightlyBillingJob`: vencimientos, recargos, estado de pago, cierre de ciclo, en orden y con registro por paso); la **emisión mensual** del día 1 (`MonthlyInvoiceIssuanceJob`) con un registro por alumno (`MonthlyInvoiceRunItem`: emitida, no corresponde, ya emitida, falló); y el **reintento** (`FailedInvoiceRetryJob`) que procesa solo los fallidos con tope y backoff, más un botón de reintento manual por el mismo camino. Simulación previa; arranque en modo revisión (borradores que se aprueban en lote).
10. **Plan:** 18 fases (más una opcional de dLocal), ~6,5M tokens sin medir. Ninguna fase pasa de ~480k. Las decisiones del 6 de octubre reacomodan alcance dentro de las mismas fases (§14).

---

## 2. Decisiones de Gabriel (4 de octubre de 2026)

### 2.1 Correcciones al diseño

| # | Corrección | Cómo se aplica |
|---|---|---|
| C1 | **Estado de cobro persistido**, no derivado; lo cambia solo la máquina de estados; `OVERDUE` se persiste (filtros, índices, y el paso a vencida es un evento que dispara recargo y aviso); historial; chequeo nocturno de consistencia contra el saldo real | `InvoicePaymentStatus` + `InvoicePaymentStatusStateMachine` + `InvoiceStatusChange` (4.3, 6.2); paso `CONSISTENCY_CHECK` (9.1) |
| C2 | **Pasarelas abstraídas** (Adapter + Strategy), adaptador por proveedor, uno manual para efectivo y transferencia, estados normalizados + estado crudo, capacidades declaradas | `PaymentGateway`, `PaymentGatewayCapabilities`, `MercadoPagoPaymentGateway`, `DLocalPaymentGateway`, `ManualPaymentGateway` (4.4) |
| C3 | **Descuentos sin montos negativos, jamás.** Total = Σ renglones − Σ descuentos, `CHECK total ≥ 0`. `DiscountDefinition` + asignación por alumno + `InvoiceDiscount` con base, monto positivo y "cuota N de M" | 4.8; la asignación se llama `StudentDiscount` (ver pregunta N8) |

### 2.2 Respuestas

| # | Tema | Decisión | Dónde |
|---|---|---|---|
| P1 | Granularidad | Una factura por inscripción y concepto + estado de cuenta por alumno + pago múltiple | 4.3, 4.11 |
| P2 | Estado de pago | Por inscripción + regla configurable por alumno que bloquea inscripciones nuevas si hay deuda vencida en cualquier inscripción | 4.11, 6.4 |
| P3 | Recargo | Nota de débito aparte, vinculada a la factura | 4.10 |
| P4 | Fórmula del recargo | **Mensual, acumulativo, simple sobre el capital** (5% de 80.000 = 4.000 por mes), una nota de débito por mes, con tope configurable (meses o %). El recargo impago **no suspende** | 4.10 |
| P5 | Emisión | Modo configurable `REVIEW` (borradores que director o administrativo aprueban en lote) / `DIRECT`, con simulación previa; **se arranca en `REVIEW`** | 9.5 |
| P6 | Deuda y emisión | Se sigue emitiendo con deuda hasta la suspensión, como valor explícito de configuración | 11 |
| P7 | Transferencia | Monto, fecha y número de operación obligatorios; se aprueba con el monto verificado (~~menor → pago parcial~~, **reemplazado por G10/D-139**: lo que no cubre una factura completa queda como crédito en la cuenta corriente; mayor → saldo a favor) | 8.4 |
| P8 | Sobrepago | ~~Saldo a favor aplicado solo a la próxima factura~~ **reemplazado por G8/D-134**: a la más vencida primero; sin deuda, a la próxima emitida | 4.7 |
| P9 | Reversión de pagos | **Se implementa ya** (contracargo, devolución, comprobante aprobado por error). Reemplaza la Q7 de 18.13 | 6.3, 8.3 |
| P10 / Q8 | Anular lo emitido | Nunca; se corrige con nota de crédito | 4.6 |
| P11 | Acumulación de descuentos | **No se acumulan: se aplica solo el mayor** (el más conveniente para el alumno), **entre descuentos del mismo tipo de factura** (G3) | 4.8 |
| P12 | Descuento no aplicado | No consume cuotas: queda "0 de 3" y empieza a contar cuando sea el mejor | 4.8 |
| P13 | Pago anual | **A demanda, no por proceso nocturno:** una factura con un renglón por mes (marzo a diciembre) + el descuento anual, que espera el pago un plazo corto configurable (por ejemplo 48 h); si paga se confirma el plan anual, si no se descarta y sigue mensual. Reemplaza la Q1 de 18.13 y la regularización UPFRONT de 18.13a. Precisado por G4, G5 y G6 (sin beca, solo cuotas, plazo para iniciar el pago). Baja a mitad de año: nota de crédito por los meses posteriores ya pagados (G11) | 4.9, 8.9 |
| P14 | Precio en reintentos | El vigente el día de la corrida original | 8.11 |
| P15 | Baja | ~~Acreditación proporcional a los días~~ **reemplazado por G11/D-141**: el mes en curso no se devuelve; solo los meses posteriores ya pagados | 8.6 |
| P16 | Servidor caído el día de la emisión | Aviso automático al director y emisión disparada a mano con simulación previa | 9.2 |
| P17 | Fecha que cuenta para la mora | La del pago (la del comprobante verificado), no la de aprobación; si ya se emitió recargo, se anula con nota de crédito | 4.10, 8.4 |
| P18 | 18.13b | Quedó pausada sin código escrito | 13 |
| P19 | Imputación | **Siempre la más vencida primero (con sus recargos)**, aunque el alumno elija otra; **se mantiene** también para la matrícula que habilita la inscripción (G2) | 4.5 |
| P20 | Migración | Recrear las tablas de facturación y regenerar el seed demo (no hay datos reales) | 14 |
| P21 | Beca retroactiva | Nota de crédito sobre la factura ya emitida (si estaba paga, a saldo a favor) | 8.12 |
| P22 | Q13–Q25 de 18.14/18.15 | Se responden al llegar a la fase de configuración versionada | 14 |

Corrección posterior de Gabriel: **la emisión mensual (día 1) y el reintento de fallidos son dos jobs separados**, ambos con control de no duplicados por inscripción + concepto + período y precio de la corrida original; el resto del proceso nocturno sigue como orquestación diaria aparte (sección 9). Esto reemplaza la ventana 1-5 de 18.12 (el día 1 emite y los días 2 a 5 completan): ver N12.

Siguen vigentes las decisiones anteriores de 18.10–18.13 (vencimiento a 10 días de emitida, suspensión que congela la emisión y se levanta pagando lo adeudado al suspender, matrícula condonada cuenta como pagada, una cuota pagada nunca se anula). Dejan de valer: la **cancelación de la deuda de la inscripción en la baja al cierre del ciclo** (reemplazada por G12) y la Q6 de 18.13 "pagada si hubo algún pago" (sin objeto: no hay pagos parciales, G10).

### 2.3 Decisiones del 6 de octubre de 2026

IDs del [[Registro de decisiones de facturación]]. "A confirmar" = consecuencia que Gabriel pidió modelar como interpretación (sección 15).

| # | Decisión | ID | Dónde |
|---|---|---|---|
| G1 | **Cancelar una factura emitida** es siempre una **nota de crédito por el total impago**. La factura no se edita, pero la máquina de estados la pasa a `CANCELLED` por el evento "nota de crédito total aplicada", con historial | D-127 | 4.6, 6.2, 8.13 |
| G2 | **P19 se mantiene**: la imputación va a la más vencida aunque el alumno quiera pagar la matrícula para inscribirse | D-128 | 4.5 |
| G3 | **Descuentos tipados por tipo de factura**: cada `DiscountDefinition` tiene un único `applicableInvoiceType` y solo se aplica a ese tipo; "solo el mayor" se evalúa entre los del mismo tipo (`DiscountMatchesInvoiceTypePolicy`) | D-129 | 4.3, 4.8 |
| G4 | **El becado no puede elegir el pago anual** (`ScholarshipHolderCannotChooseAnnualUpfrontPolicy`) | D-130 | 4.9 |
| G5 | **Factura anual solo con cuotas**: 10 renglones (marzo a diciembre) + descuento anual; la matrícula se factura aparte | D-131 | 4.9, 8.9 |
| G6 | **Plazo de 48 h del pago anual**: cuenta que el pago se haya **iniciado** en plazo (pasarela o comprobante, por fecha del pago); la factura espera la aprobación; si se rechaza, se descarta y vuelve a mensual | D-132 | 4.9, 6.1 |
| G7 | **Comprobante en revisión presentado antes del vencimiento**: la factura no vence ni genera recargo (estado `PAYMENT_UNDER_REVIEW`); si se rechaza, vence con la fecha original y aplica recargo | D-133, D-137 | 6.2, 8.14 |
| G8 | **Saldo a favor** a la más vencida primero; sin deuda, a la próxima emitida (reemplaza P8) | D-134 | 4.7 |
| G9 | **Capital del recargo** = monto original de la cuota; recargo mensual simple con tope | D-135 | 4.10 |
| G10 | **No hay pagos parciales**: una factura se paga completa o no se paga; desaparece `PARTIALLY_PAID`. Consecuencias (confirmadas en H3): (a) el pago por pasarela es por el total exacto de las facturas elegidas; (b) el dinero que no cubre una factura completa queda como crédito en la cuenta y se imputa cuando cubre una completa; (c) la nota de débito del recargo también se paga completa, y al pagar varias se imputa documento completo por documento completo, más vencida primero | D-136, D-138, D-139, D-140 | 4.3, 4.5, 6.2, 8.5 |
| G11 | **Baja voluntaria**: el mes en curso no se devuelve; solo NC por los meses posteriores ya pagados (reemplaza P15) | D-141 | 8.6 |
| G12 | **La deuda nunca se cancela ni se condona por una baja** (voluntaria o por mora): las facturas impagas quedan `PENDING`/`OVERDUE`, y para reinscribirse o reactivarse hay que pagarla (`OutstandingDebtBlocksReenrollmentPolicy`). La baja por mora sigue existiendo sin cancelar deuda (mecanismo: H4; recargo congelado: H5) | D-142 | 4.11, 6.4, 8.15 |
| G13 | ~~Condonación (`WAIVED`) solo por decisión explícita del director con motivo~~ **reemplazada por I1**: la condonación no existe | D-143 → D-165 | — |
| G14 | **Cuenta corriente del alumno** (`StudentCurrentAccount`) por moneda como concepto central: cada hecho económico es un movimiento inmutable (`CurrentAccountEntry`, débito o crédito con monto positivo); saldo = Σ créditos − Σ débitos (negativo debe, 0 al día, positivo a favor). Reemplaza `StudentCreditBalance`. La imputación sigue diciendo qué factura quedó pagada | D-144 | 4.2, 4.5, 4.7, 8.16 |

### 2.4 Respuestas del 6 de octubre de 2026 (segunda ronda)

| # | Respuesta | ID | Dónde |
|---|---|---|---|
| H1 | Una cuenta corriente **por persona y moneda** que consolida carrera, cursos y cargos sueltos; extracto filtrable por inscripción (N25) | D-145 | 4.2 |
| H2 | Mora y suspensión miran **facturas vencidas**; el saldo es informativo (N26) | D-146 | 4.2, 6.4 |
| H3 | Confirmadas las consecuencias de G10: pago por pasarela por el total exacto; dinero insuficiente se acredita en la cuenta y la factura sigue impaga (y vence) hasta que el saldo la cubra completa; imputación documento por documento, más vencida primero, recargos incluidos (N19–N21) | D-138, D-139, D-140 | 4.5, 8.5 |
| H4 | Baja por mora = **suspensión y baja al cierre del cuatrimestre**; se elimina la baja directa por días o cantidad de facturas; la deuda queda viva (N13) | D-147 | 4.11, 6.4, 12 |
| H5 | El recargo **se congela al darse de baja**, configurable (N14) | D-148 | 4.10 |
| H6 | Emisión el día 1 + job de reintentos aparte; la ventana 1-5 de 18.12 queda reemplazada; si el día 1 no corrió, recuperación manual con alerta (N12). Precio de la emisión manual = día 1 del mes (**a confirmar**) | D-160, D-161 | 9.2, 9.3 |
| H7 | La nota de débito del recargo **vence a los 10 días** de emitida, configurable (N15) | D-149 | 4.10 |
| H8 | Beca 100%: la factura **se emite en $0** (renglón cuota + descuento beca) y queda **`PAID` automáticamente**; no existe `WAIVED` (I1) (N16) | D-150 | 4.6, 6.2 |
| H9 | Base del recargo = **precio de lista de la cuota sin descuento** (N18) | D-151 | 4.10 |
| H10 | Con deuda vencida **no se puede pedir el pago anual ni emitir un derecho de examen** (N1 a y c) | D-152 | 4.9, 12 |
| H11 | El comprobante en revisión protege **solo la factura elegida**, y el alumno solo puede elegir en orden desde la más vencida (N22) | D-153 | 4.3, 6.2 |
| H12 | El comprobante cuenta como pago a tiempo si se **sube hasta el vencimiento inclusive** y la transferencia tiene fecha dentro del plazo; subido después, vence y corre el recargo **sin excepción**; P17 queda solo para la demora de aprobación. Igual para el plazo del pago anual (N24) | D-154, D-155 | 4.3, 4.9, 8.14 |
| H13 | (N7–N10 técnicas) Resueltas en la §15 siguiendo `backend.md` y las reglas de nombres | — | 15 |
| H14 | **Las becas aplican solo a cuotas**; bonificar la matrícula es otro descuento de tipo matrícula (N17) | D-157 | 4.8 |
| H15 | La NC de la baja **queda a favor en la cuenta**; devolución **solo a pedido del alumno con aprobación del director**, por el mismo medio de pago (contradicción 3) | D-159 | 4.6, 4.7 |
| H16 | El pago anual **solo se pide hasta una fecha límite configurable** (contradicción 7) | D-156 | 4.9 |
| H17 | **Quien pagó el año por adelantado no puede recibir una beca** ese año (N23) | D-158 | 4.9, 12 |

### 2.5 Respuestas del 6 de octubre de 2026 (tercera ronda)

| # | Respuesta | ID | Dónde |
|---|---|---|---|
| I1 | **La condonación no existe, en ningún caso** (director incluido). Toda reducción de deuda es una nota de crédito justificada (beca retroactiva, error de facturación) aprobada por el director, que queda en la cuenta corriente. Desaparece `WAIVED`. La exención de matrícula que evita emitirla no es condonación; si ya estaba emitida, se resuelve con nota (contradicción 18) | D-165, D-166 | 4.3, 4.6, 6.2, 11, 12 |
| I2 | La emisión manual de recuperación usa el **precio vigente el día 1** (confirma D-161) | D-161 | 9.2 |
| I3 | Una nota de crédito que deja una factura impaga en $0 la deja **`PAID`** (N27) | D-167 | 4.6, 6.2 |
| I4 | Un alumno con plan anual **no puede volver a mensual** a mitad de año; solo cambia con la baja (meses futuros a favor) (N28) | D-168 | 4.9 |
| I5 | Se muestran **las dos fechas** del pago: la de la transferencia y la de registro. **Default técnico, no preguntado** (N29) | D-169 | 4.4 |
| J1 | **Configuración versionada (V2-06), respuestas del 7 de octubre de 2026:** vigencia nunca pasada (D-111); el administrativo propone todo y el director aprueba (D-114); el director cancela con motivo un cambio que aún no rige (D-115); una propuesta abierta por tema (D-116); avisos (D-117); mora global (D-118); precios por el mismo circuito con inicio futuro (D-119); vencimiento de curso y períodos irregulares editables (D-120); sección "Historial de cobranza" en el legajo (D-122); cursos con las reglas de mora de carreras (D-123); propuesta no decidida vence sola (D-180); borradores con el precio del día de emisión (D-181); recargo con el porcentaje vigente al vencer (D-182) | D-111 a D-123, D-180 a D-182 | 9, V2-06 |
| J2 | **Respuestas del 7 de octubre de 2026 a V2-03, V2-04 y V2-06, y precio como objeto propio:** corregir una cuota mal emitida = cancelar con NC por error de facturación (libera la clave) y reemitir; si es solo monto de más, NC parcial (D-202); NC de la baja automática, devolución con aprobación del director (D-203); cuotas de meses posteriores a la baja emitidas e impagas se cancelan con NC aprobada por el director, sin condonar lo cursado (D-204); egreso igual que la baja (D-205); revocar un pago aprobado, solo el director (D-206); efectivo sin elegir facturas, con vista previa (D-207); comprobante verificado por menos: las no cubiertas pierden la protección (D-208); devolución de varios pagos del más nuevo al más viejo (D-209); mora inicial con la tasa de hoy y tope 12 meses, revisada antes de V2-09 (D-210); tema de precio = oferta + concepto (D-211); descuento de cohorte por propuesta (D-212); períodos irregulares globales (D-213); **el precio es un agregado propio `Price` con versiones `PriceVersion` inmutables** (D-214); primera versión al crear la oferta: director → vigente, administrativo → propuesta sin facturar hasta la aprobación (D-215); NC y devoluciones del director directas, del administrativo a Aprobaciones (D-216); descuentos y becas por el mismo circuito (D-217) | D-202 a D-217 | 3.2, 4.1, 4.13, 14 |

---

## 3. Glosario y convención de nombres

### 3.1 Reglas

1. **El glosario manda:** cada término como lo dice el instituto tiene un único identificador en inglés y se usa igual en clases, tablas, columnas, endpoints y diagramas.
2. **Palabras inglesas simples, sin jerga contable o anglosajona** (nada de `tuition`, `dunning`, `ledger`, `settlement`, `bill run`). Si un concepto no tiene traducción obvia, va como pregunta (sección 15) en vez de inventar un término.
3. **Nombres convencionales**, los que cualquier desarrollador reconoce: del dominio de facturación (`Invoice`, `InvoiceLine`, `Payment`, `PaymentAllocation`, `CreditNote`, `DebitNote`, `Discount`, `LateFee`, `Installment`, `EnrollmentFee`, `Refund`, `Chargeback`) y de las convenciones del repo (`docs/context/backend.md`): `XxxService`, `XxxRepository`, `XxxController`, casos de uso `VerbNounUseCase` + `VerbNounService` anotado `@UseCase`, `XxxPolicy`, `XxxException`, `XxxRequest`/`XxxResponse`, enums `XxxStatus`/`XxxType`, eventos `XxxEvent`, jobs `XxxJob`.
4. **Sufijo de patrón con su nombre canónico:** `XxxFactory`, `XxxStateMachine`, `XxxStrategy`, `XxxGateway` (adaptador de un puerto), `XxxCalculator`, `AbstractXxx` (Template Method).
5. **Métodos acción + objeto:** `markInvoiceAsOverdue`, `allocatePaymentToOldestOverdueInvoice`, `reverseChargedBackPayment`. Prohibidos verbos sueltos sin objeto (`issue`, `apply`, `reverse`, `process`, `evaluate`). Esto choca con la regla actual de `backend.md` para el método de la interfaz de un caso de uso (`login`, `withdraw`, `create`): ver pregunta N9.
6. Identificadores siempre en inglés; textos al usuario en castellano.

### 3.2 Glosario (término del instituto → identificador → qué es)

| Término en castellano | Identificador | Qué es |
|---|---|---|
| alumno | `Student` | la persona que estudia y debe |
| carrera / curso | `Program` / `Course` | las ofertas (existen) |
| inscripción a carrera / a curso | `ProgramEnrollment` / `CourseEnrollment` | el vínculo alumno-oferta que se factura (existen) |
| cuenta corriente del alumno | `StudentCurrentAccount` | la cuenta del alumno (persona) en una moneda; su saldo es Σ créditos − Σ débitos de sus movimientos (G14) |
| movimiento de la cuenta corriente | `CurrentAccountEntry` | cada hecho económico (factura emitida, nota de débito, pago, nota de crédito, devolución, reversión), inmutable, con tipo `DEBIT`/`CREDIT` y monto positivo |
| débito / crédito | `DEBIT` / `CREDIT` (`CurrentAccountEntryDirection`) | débito aumenta lo que debe; crédito lo disminuye |
| saldo de la cuenta | `balance` (monto ≥ 0 + `CurrentAccountBalanceSide`: `OWES`, `ZERO`, `IN_FAVOR`) | negativo = debe, 0 = al día, positivo = a favor; en pantalla y API se muestra con signo |
| extracto de la cuenta corriente | `StudentCurrentAccountStatement` | vista tipo extracto bancario: fecha, concepto, débito, crédito y saldo corrido de cada movimiento, más facturas abiertas y comprobantes en revisión |
| factura | `Invoice` | documento que el alumno debe pagar |
| renglón de factura | `InvoiceLine` | cada concepto cobrado, siempre monto positivo |
| descuento aplicado en la factura | `InvoiceDiscount` | el descuento efectivo sobre un renglón, monto positivo, con "cuota N de M" |
| cuota (mensual) | `MonthlyInstallment` (tipo de cargo `MONTHLY_INSTALLMENT`) | la cuota del mes de una carrera o curso |
| matrícula | `EnrollmentFee` (tipo de cargo `ENROLLMENT_FEE`) | la matrícula anual o de ingreso |
| derecho de examen, cargo administrativo, etc. | `ExamFee`, `AdministrativeFee` (tipos de cargo existentes) | cargos sueltos |
| motivo de emisión | `InvoiceIssuingReason` | por qué se emitió (corrida mensual, alta tardía, pago anual, admisión, cargo suelto…) |
| estado del documento | `InvoiceDocumentStatus` | `DRAFT`, `AWAITING_PAYMENT`, `ISSUED`, `DISCARDED` |
| tipo de factura | `InvoiceType` | `MONTHLY_INSTALLMENT`, `ANNUAL_UPFRONT`, `ENROLLMENT_FEE`, `EXAM_FEE`, `RETAKEN_SUBJECT_FEE`, `DEGREE_ISSUANCE_FEE`, `ADMINISTRATIVE_FEE`, `LATE_FEE`: qué cobra la factura; define qué descuentos admite (G3) |
| clase de documento | `InvoiceDocumentType` | `INVOICE` o `DEBIT_NOTE` |
| estado de cobro de la factura | `InvoicePaymentStatus` | `PENDING`, `PAYMENT_UNDER_REVIEW`, `PAID`, `OVERDUE`, `CANCELLED` (sin pago parcial, G10; sin condonación, I1) |
| pago en revisión | `PAYMENT_UNDER_REVIEW` | la factura tiene un comprobante presentado antes del vencimiento que la cubre completa y espera revisión (G7) |
| vencimiento / vencida | `dueDate` / `OVERDUE` | — |
| saldo pendiente | `outstandingAmount` | lo que falta pagar de una factura |
| condonar | — | **no existe** (I1): no hay identificador; la deuda solo baja con una `CreditNote` justificada y aprobada por el director |
| anular / anulada | `cancel` / `CANCELLED` | dejar sin efecto una factura con una nota de crédito por el total impago (G1); nunca por una baja (G12) |
| pago | `Payment` | dinero que entra, por un medio |
| estado del pago | `PaymentStatus` | `PENDING`, `AUTHORIZED`, `APPROVED`, `REJECTED`, `REFUNDED`, `CHARGED_BACK`, `CANCELLED` |
| medio de pago | `PaymentMethodType` | efectivo, transferencia, tarjeta, billetera |
| pasarela de pago | `PaymentGateway` | proveedor externo (Mercado Pago, dLocal) o el manual |
| comprobante de transferencia | `BankTransferReceipt` | archivo + monto + fecha + número de operación que sube el alumno (ver N10) |
| imputación | `PaymentAllocation` | "el crédito de la cuenta cubrió esta factura completa": dice qué factura quedó pagada y con qué fecha de pago (ver N10) |
| saldo a favor | saldo `IN_FAVOR` de `StudentCurrentAccount` | ya no es un objeto aparte (G14): es el saldo positivo de la cuenta corriente |
| crédito sin imputar | `unallocatedCreditAmount` (de `StudentCurrentAccount`) | créditos de la cuenta que todavía no cubrieron una factura completa |
| nota de crédito | `CreditNote` / `CreditNoteLine` | documento que baja lo que se debe de una factura emitida |
| nota de débito | `DebitNote` (una `Invoice` de tipo `DEBIT_NOTE`) | documento que agrega deuda asociada a una factura (el recargo) |
| recargo por mora | `LateFee` | el monto que se cobra por pagar tarde |
| devolución | `Refund` | plata que el instituto le devuelve al alumno |
| contracargo | `Chargeback` | el banco o la tarjeta le quita al instituto un pago ya cobrado |
| descuento | `Discount` | genérico |
| definición de descuento | `DiscountDefinition` | qué es el descuento (beca, promoción, pago anual, cohorte, manual), cuánto y a qué aplica |
| descuento otorgado al alumno | `StudentDiscount` | la definición asignada a una inscripción, con desde cuándo y cuántas cuotas lleva (ver N8) |
| beca | `Scholarship` (tipo `SCHOLARSHIP` de `DiscountDefinition`) | — |
| tipo de factura al que aplica un descuento | `applicableInvoiceType` (de `DiscountDefinition`) | un único `InvoiceType` (G3) |
| promoción | `Promotion` (tipo `PROMOTION`) | — |
| pago anual adelantado | `ANNUAL_UPFRONT` (cadencia del plan) | elegir pagar el año entero |
| descuento de ingreso por cohorte | `COHORT_ENTRY` (tipo de `DiscountDefinition`) | — |
| plan de pago | `PaymentPlanSelection` (existe) | mensual o anual |
| estado de pago de la inscripción | `EnrollmentPaymentStatus` | `UP_TO_DATE`, `OVERDUE`, `SUSPENDED`, `WITHDRAWN_FOR_NONPAYMENT` (renombre de `EnrollmentBillingStanding`) |
| configuración de mora | `LatePaymentSettings` | gracia, recargo, umbrales de suspensión y baja (renombre de `CollectionsPolicy`) |
| proceso nocturno de facturación | `NightlyBillingJob` | job diario que ejecuta en orden vencimientos, recargos, estado de pago y cierre de ciclo |
| corrida del proceso nocturno / su registro | `BillingRun` / `BillingRunItem` | una ejecución de un paso nocturno y qué pasó con cada sujeto |
| emisión mensual | `MonthlyInvoiceIssuanceJob` | job del día 1 que emite las facturas del mes |
| corrida mensual | `MonthlyInvoiceRun` | una ejecución de la emisión mensual (real o simulación) |
| registro por alumno de la corrida mensual | `MonthlyInvoiceRunItem` | resultado por inscripción: `ISSUED`, `NOT_APPLICABLE`, `ALREADY_ISSUED`, `FAILED`, `RETRIES_EXHAUSTED` |
| reintento de fallidos | `FailedInvoiceRetryJob` | job que reintenta solo los ítems fallidos de la corrida mensual |
| simulación | `SIMULATION` (modo de `BillingRun`) | corrida que calcula sin emitir |
| aviso de corrida que no corrió | `MissedBillingRunAlertJob` | job que avisa si a cierta hora no hay corridas del día |
| precio | `Price` | el precio de un concepto (`FeeType`) de una oferta (carrera o curso), con su moneda; agregado propio, versionado (D-214) |
| versión de precio | `PriceVersion` | un monto con su vigencia, inmutable; cambiar el precio = versión nueva; guarda quién la propuso, quién la aprobó y el motivo (D-214) |
| estado de la versión de precio | `PriceVersionStatus` | `PROPOSED` (propuesta), `SCHEDULED` (aprobada/programada), `EFFECTIVE` (vigente), `SUPERSEDED` (reemplazada), `REJECTED` (rechazada), `WITHDRAWN` (retirada), `EXPIRED` (vencida sin decisión), `CANCELLED` (cancelada antes de regir) |
| precio vigente en una fecha | `Price.findVersionEffectiveOn(date)` | la versión aprobada con mayor "vigente desde" ≤ fecha; sin ninguna, no se factura (`NO_EFFECTIVE_PRICE`) |
| regla | `XxxPolicy` | una regla de negocio con nombre y código (patrón Specification) |

### 3.3 Renombres propuestos para lo que ya existe en `develop`

Se aplican en la fase V2-02 (no antes, para no mezclar con 18.13b). Cada uno cita la convención que sigue: **[UC]** caso de uso `VerbNounUseCase`/`Service` de `backend.md`; **[SVC]** colaborador `XxxService`; **[ENUM]** `XxxStatus`/`XxxType`; **[REQ]** `XxxRequest`/`XxxResponse`; **[PAT]** sufijo de patrón canónico; **[GLO]** término del glosario; **[ACT]** método acción + objeto.

| Hoy (`develop`) | Propuesto | Convención y por qué |
|---|---|---|
| `ChargeIssuer` | `InvoiceIssuingService` | [SVC] [GLO]: colaborador compartido; "charge" no está en el glosario, "factura" sí |
| `ChargeIssuer.issueInOwnTransaction` / `issueInCurrentTransaction` | `issueInvoiceInNewTransaction` / `issueInvoiceInCallerTransaction` | [ACT]: dice qué emite y en qué transacción |
| `ChargeRequest` | `InvoiceIssuingRequest` | [REQ] [GLO] |
| `ChargeRequests` (fábrica estática) | `InvoiceIssuingRequestFactory` | [PAT] Factory |
| `ChargeTarget` (Program, Course, ProgramApplicant, CourseApplicant) | `InvoiceRecipient` (`ProgramEnrollmentRecipient`, `CourseEnrollmentRecipient`, `ProgramApplicantRecipient`, `CourseApplicantRecipient`) | [GLO]: "a quién se le factura" |
| `IssueResult` (`Issued`, `AlreadyIssued`, `Rejected`) | `InvoiceIssuingResult` (`InvoiceIssued`, `InvoiceAlreadyIssued`, `InvoiceIssuingRejected`) | [GLO] [ACT]: el resultado dice de qué |
| `IssueReason` | `InvoiceIssuingReason` | [ENUM] [GLO] |
| `IssuanceContext` / `IssuanceContextLoader` | `InvoiceIssuingContext` / `InvoiceIssuingContextLoader` | [GLO]; `Loader` ya es sufijo del repo |
| `BillingPolicyConfiguration` | `InvoiceIssuingPolicyConfiguration` | `@Configuration` de Spring que arma los conjuntos de reglas: nombre de dominio + sufijo Spring |
| `ChargeAdjustmentApplier` | se elimina → `InvoiceDiscountCalculator` | [PAT] Calculator; "adjustment" desaparece del modelo |
| `ChargePlanner` (interfaz) | `MonthlyInvoicePlanner` | [GLO] [PAT]; lo que planifica son las facturas del mes |
| `MonthlyChargePlanner` / `CourseChargePlanner` | `ProgramMonthlyInvoicePlanner` / `CourseMonthlyInvoicePlanner` | [GLO]: dominio explícito (carrera / curso) |
| `planFor(...)` (método del planificador) | `planInvoicesForMonth(...)` | [ACT] |
| `PlannedCharge` / `ChargePlan` / `PlanDecision` | `PlannedInvoice` / `MonthlyInvoicePlan` / `InvoicePlanningDecision` | [GLO] |
| `ChargePlanExecutor` | `PlannedInvoiceIssuingService` | [SVC] [GLO] |
| `ChargePlanningContextLoader` | `InvoicePlanningContextLoader` | [GLO] |
| `Policy.name()` / `Policy.evaluate(C)` | `Policy.ruleName()` / `Policy.evaluateRule(C context)` | [ACT]: el objeto es "la regla" |
| `PolicySet.evaluateUntilFirstDenial` / `evaluateAll` | `PolicySet.evaluateRulesUntilFirstViolation` / `evaluateAllRules` | [ACT] |
| `PolicyEvaluation` | `PolicyEvaluationResult` | [GLO] resultado de evaluar |
| `Invoice.issue(...)` | `Invoice.createDraftInvoice(...)` (estático) + `Invoice.issueInvoice(InvoiceNumber, LocalDate)` | [ACT] [PAT] método de fábrica |
| `Invoice.registerPayment` | `Invoice.allocatePayment(PaymentAllocation)` | [ACT] [GLO] imputación |
| `Invoice.markOverdue` | `Invoice.markInvoiceAsOverdue(LocalDate businessDate)` | [ACT] |
| `Invoice.applyAdjustment` / `cancel` | se eliminan → `Invoice.applyCreditNote(CreditNote)` | [ACT]; la corrección es por nota |
| `InvoiceStatus` | `InvoicePaymentStatus` (+ nuevo `InvoiceDocumentStatus`) | [ENUM]: hay dos estados, cada nombre dice cuál |
| `InvoiceAdjustment`, `InvoiceAdjustmentType` | se eliminan → `InvoiceDiscount`, `CreditNote`, `DebitNote` | [GLO] |
| `FeeType.RECURRING_FEE` | `MONTHLY_INSTALLMENT` | [GLO] cuota |
| `PaymentPlanCadence.UPFRONT` | `ANNUAL_UPFRONT` | [GLO] pago anual |
| `PaymentReceipt` (comprobante subido) | `BankTransferReceipt` | [GLO]; deja `PaymentReceipt` libre para el recibo que emite el instituto (N10) |
| `ApprovePaymentReceiptService` | `ApproveBankTransferPaymentService` (+ `ApproveBankTransferPaymentUseCase`) | [UC] |
| `RegisterPaymentService` | `RegisterCashPaymentService` y `ApproveBankTransferPaymentService` | [UC]: un caso de uso por operación |
| `ProcessMpWebhookService`, `MpWebhookController` | `ProcessPaymentGatewayNotificationService` (+`UseCase`), `PaymentGatewayWebhookController` | [UC]; lo específico de MP queda en `MercadoPagoPaymentGateway` |
| `SdkMercadoPagoPaymentFetcher`, `CreateMpPreferenceService` | dentro de `MercadoPagoPaymentGateway` | [PAT] Gateway (adaptador del puerto) |
| `CreditNoteService.consumeForInvoice`, saldo a favor como `CreditNote` consumible | `CurrentAccountEntry` de crédito + `CurrentAccountAllocationService.allocateAccountCreditToOldestInvoices` | [SVC] [ACT] [GLO] cuenta corriente (G14) |
| `CreditApplication` | se unifica en `PaymentAllocation` | [GLO] imputación |
| `EnrollmentBillingStanding` | `EnrollmentPaymentStatus` | [ENUM] [GLO]: "standing" es jerga |
| `CollectionsPolicy` | `LatePaymentSettings` | [GLO]; el sufijo `Policy` queda reservado a reglas y `Configuration` a clases `@Configuration` de Spring |
| `InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`, `SuspendedEnrollmentClosureService` | pasos de `NightlyBillingJob`: `OverdueInvoiceDetectionStep`, `EnrollmentPaymentStatusUpdateStep`, `TermEndWithdrawalStep` | [PAT] Template Method (`AbstractBillingRunStep`) [GLO]; "sweep" es jerga |
| `MonthlyInstallmentIssuanceJob` | `MonthlyInvoiceIssuanceJob` (solo día 1) + `FailedInvoiceRetryJob` | sufijo `Job` del repo [GLO]: emite facturas, no solo cuotas; el reintento es un job aparte (corrección de Gabriel) |
| `MonthlyInstallmentRowProcessor` | `MonthlyInvoiceRunItemProcessor.issueMonthlyInvoicesForRunItem` | [SVC] [ACT]; lo usan el job, el reintento y el botón |
| otros `*RowProcessor` de facturación | método `processStudentItem` de cada `AbstractBillingRunStep` | [PAT] |
| `BatchExecutionLog` (para facturación) | `BillingRun`/`BillingRunItem` y `MonthlyInvoiceRun`/`MonthlyInvoiceRunItem` | [GLO] corrida |
| `EnrollmentWithdrawalCreditService` | `IssueWithdrawalCreditNoteService` (+`UseCase`) + `FuturePaidMonthsWithdrawalCreditCalculator` | [UC] [PAT]; calcula solo los meses posteriores ya pagados (G11) |
| `StudentDebtResolutionService.verifyNoDebt` | `OutstandingDebtBlocksNewEnrollmentPolicy` + `OutstandingDebtBlocksReenrollmentPolicy` (G12) | [PAT] Policy |
| `StudentDebtResolutionService.waiveDebtForProgram/Course`, `ReenrollmentController` (WAIVE), `InvoiceAdjustmentType.WAIVE_DEBT`, `InvoiceStatus.WAIVED` | **se eliminan** (I1); la reinscripción solo admite saldar la deuda | violan D-165 del registro |
| `Scholarship`, `Promotion`, `PromotionBenefit`, `PaymentPlanOption.upfrontDiscount`, `ProgramCohort.entryFeeDiscount` | `DiscountDefinition` (tipos `SCHOLARSHIP`, `PROMOTION`, `ANNUAL_UPFRONT`, `COHORT_ENTRY`) + `StudentDiscount` | [GLO] |
| `GrantScholarshipFor*Service` | `GrantScholarshipToProgramEnrollmentService` / `…CourseEnrollmentService` | [UC] |

---

## 4. Modelo de dominio

### 4.0 Factura con renglones: qué es (comparado con lo de hoy)

**Caso:** alumna de carrera con beca del 50% sobre cuotas (alcance por defecto: solo cuotas), otorgada por 3 cuotas. En marzo 2027 le corresponden la matrícula de reinscripción ($50.000) y la cuota de marzo ($80.000). Es la segunda cuota con beca.

**Hoy: dos facturas, cada una con un monto base y ajustes encima.**

| Factura | `baseAmount` | `InvoiceAdjustment` | Lo que se debe (`getAmountDue()`, calculado en cada lectura) |
|---|---|---|---|
| #101 Matrícula 2027 | 50.000,00 | — | 50.000,00 |
| #102 Cuota marzo | 80.000,00 | `SCHOLARSHIP Proportional(50%)` | 40.000,00 |

El monto de la #102 no está escrito en ningún lado: es base + ajustes al momento de leer, y cambia si alguien agrega un ajuste (el recargo por mora es un ajuste más). No se sabe "cuota cuántas de la beca" es.

**Modelo v2: documento con encabezado, renglones y descuentos, todos positivos.** Encabezado = cuenta, datos del alumno congelados, número, fechas, total. Factura #102 (P1: una por inscripción y concepto):

Renglones (`InvoiceLine`):

| Renglón | Tipo de cargo | Concepto | Inscripción / período | Monto |
|---|---|---|---|---|
| 1 | `MONTHLY_INSTALLMENT` | Cuota marzo 2027 | carrera #12, 2027-03 | 80.000,00 |

Descuentos (`InvoiceDiscount`):

| Sobre renglón | Descuento otorgado | Base | Monto descontado | Cuota del descuento |
|---|---|---|---|---|
| 1 | Beca 50% (`StudentDiscount` #7) | 80.000,00 | 40.000,00 | 2 de 3 |

Total = 80.000,00 − 40.000,00 = **40.000,00** (`CHECK total ≥ 0`). La #101 tiene un renglón de 50.000,00 y ningún descuento, porque la beca no alcanza a la matrícula. Si cursa además un curso, su cuota es **otra** factura de la inscripción al curso; el estado de cuenta las muestra juntas y se pagan con un solo pago (P1).

**Qué se gana:**

- **Trazabilidad:** cada renglón dice qué es, de qué inscripción y período, con qué precio y con qué configuración se emitió; cada descuento dice qué beca lo originó, sobre qué base y qué cuota de la beca consumió.
- **Una sola regla de descuento por renglón:** si también tuviera una promoción del 30%, se aplica solo la beca (la más conveniente, P11) y la promoción no consume cuotas (P12). El monto nunca supera la base (tope).
- **Nota de crédito por renglón:** si se da de baja y corresponde devolver parte de marzo, la nota acredita sobre el renglón 1 neto de su descuento (40.000). Cada renglón lleva cuánto se acreditó: imposible acreditar dos veces.
- **AFIP:** un comprobante electrónico es encabezado + ítems, inmutable una vez autorizado; las correcciones son notas de crédito o débito con comprobante asociado. Con este modelo, conectar AFIP es agregar un paso de autorización, no rehacer el modelo.
- **Lo emitido no cambia:** el recargo por mora es una nota de débito nueva asociada a la #102, no un cambio de su total.

### 4.1 Diagrama entidad-relación

```mermaid
erDiagram
    Student ||--o{ StudentCurrentAccount : "una por moneda"
    StudentCurrentAccount ||--|{ CurrentAccountEntry : "movimientos, inmutables"
    StudentCurrentAccount ||--o{ Invoice : "facturas y notas de débito"
    StudentCurrentAccount ||--o{ Payment : ""
    StudentCurrentAccount ||--o{ CreditNote : ""
    CurrentAccountEntry }o--o| Invoice : "débito: factura o nota de débito emitida"
    CurrentAccountEntry }o--o| Payment : "crédito: pago; débito: reversión o contracargo"
    CurrentAccountEntry }o--o| CreditNote : "crédito: nota de crédito"
    CurrentAccountEntry }o--o| Refund : "débito: devolución"
    CurrentAccountEntry }o--o| CurrentAccountEntry : "compensa a"
    Invoice ||--|{ InvoiceLine : "renglones, fijos al emitir"
    InvoiceLine ||--o{ InvoiceDiscount : "a lo sumo uno por renglón"
    InvoiceDiscount }o--|| StudentDiscount : "qué descuento otorgado"
    StudentDiscount }o--|| DiscountDefinition : ""
    Invoice ||--o{ Invoice : "nota de débito -> factura de origen"
    Invoice ||--o{ InvoiceStatusChange : "historial de ambos estados"
    InvoiceLine }o--o| ProgramEnrollment : ""
    InvoiceLine }o--o| CourseEnrollment : ""
    Invoice ||--o| PaymentAllocation : "a lo sumo una imputación vigente (factura completa)"
    Price ||--|{ PriceVersion : "versiones inmutables (D-214)"
    InvoiceLine }o--o| PriceVersion : "precio usado al emitir"
    PaymentAllocation }o--o| PaymentAllocation : "reversión de"
    Payment ||--o{ PaymentCheckoutItem : "facturas elegidas en el checkout"
    Payment ||--o{ PaymentStatusChange : "historial y eventos del proveedor"
    Payment ||--o| BankTransferReceipt : ""
    Payment ||--o{ Refund : ""
    Payment ||--o{ Chargeback : ""
    CreditNote ||--|{ CreditNoteLine : ""
    CreditNote }o--|| Invoice : "comprobante asociado"
    CreditNoteLine }o--|| InvoiceLine : "acredita"
    BillingRun ||--|{ BillingRunItem : "uno por sujeto"
    MonthlyInvoiceRun ||--|{ MonthlyInvoiceRunItem : "uno por inscripción"
    MonthlyInvoiceRunItem ||--o{ MonthlyInvoiceRunItemAttempt : "intentos"
    MonthlyInvoiceRunItem }o--o{ Invoice : "emitidas"
    ProgramEnrollment ||--o{ EnrollmentPaymentStatusChange : "historial"

    StudentCurrentAccount {
        long id PK
        long student_id
        string currency "unique student+currency"
        money balance_amount "siempre >= 0"
        enum balance_side "OWES ZERO IN_FAVOR"
        money unallocated_credit_amount "CHECK >= 0"
        long last_entry_sequence
        long version
    }
    CurrentAccountEntry {
        long id PK
        long student_current_account_id
        int sequence_number "unique account+sequence"
        enum direction "DEBIT CREDIT"
        enum entry_type "INVOICE_ISSUED DEBIT_NOTE_ISSUED PAYMENT_RECEIVED CREDIT_NOTE_ISSUED PAYMENT_REVERSED REFUND_PAID"
        money amount "CHECK > 0"
        money running_balance_amount "CHECK >= 0"
        enum running_balance_side "OWES ZERO IN_FAVOR"
        date effective_date
        string concept "texto del extracto"
        long compensates_entry_id "unique, solo PAYMENT_REVERSED"
    }
    Invoice {
        long id PK
        long student_current_account_id
        enum document_type "INVOICE DEBIT_NOTE"
        enum invoice_type "MONTHLY_INSTALLMENT ANNUAL_UPFRONT ENROLLMENT_FEE EXAM_FEE ADMINISTRATIVE_FEE LATE_FEE ..."
        enum document_status "DRAFT AWAITING_PAYMENT ISSUED DISCARDED"
        enum payment_status "PENDING PAYMENT_UNDER_REVIEW PAID OVERDUE CANCELLED"
        string invoice_number "al emitir"
        date issue_date
        date due_date
        timestamp payment_deadline "solo AWAITING_PAYMENT"
        money lines_total
        money discounts_total
        money total "CHECK >= 0"
        money paid_amount "CHECK = 0 o = total - credited"
        money credited_amount
        money outstanding_amount "CHECK = total - paid - credited"
        enum issuing_reason
        long origin_invoice_id "solo DEBIT_NOTE"
        jsonb student_snapshot
    }
    InvoiceLine {
        long id PK
        enum fee_type
        yearmonth period
        string charge_key "unique, idempotencia"
        money amount "CHECK > 0"
        money discount_amount "CHECK <= amount"
        money credited_amount
        long price_version_id "versión de precio usada (D-214)"
        long configuration_version_id
    }
    Price {
        long id PK
        long program_id "xor course_id"
        long course_id
        enum fee_type "único por oferta"
        string currency "la de la oferta"
    }
    PriceVersion {
        long id PK
        long price_id FK
        money amount "inmutable"
        date effective_from "inmutable, >= hoy"
        enum status "PROPOSED SCHEDULED EFFECTIVE SUPERSEDED REJECTED WITHDRAWN EXPIRED CANCELLED"
        long proposed_by_id
        long decided_by_id "aprobado por"
        string change_reason
        long authorization_request_id
    }
    InvoiceDiscount {
        long id PK
        long student_discount_id
        money base_amount
        money discount_amount "CHECK > 0 y <= base"
        int installment_number
        int installments_total "null = sin límite"
    }
    DiscountDefinition {
        long id PK
        enum type "SCHOLARSHIP PROMOTION ANNUAL_UPFRONT COHORT_ENTRY MANUAL"
        enum applicable_invoice_type "un solo InvoiceType"
        jsonb calculation "MonetaryAdjustment Nominal o Proportional"
        int installments "null = sin límite"
        int priority
        money max_amount_per_installment
    }
    StudentDiscount {
        long id PK
        yearmonth valid_from_period
        int installments_total
        int installments_consumed
        enum status "ACTIVE EXHAUSTED REVOKED"
    }
    Payment {
        long id PK
        string gateway "MANUAL MERCADO_PAGO DLOCAL"
        enum method_type "CASH BANK_TRANSFER CARD WALLET"
        enum status "PENDING AUTHORIZED APPROVED REJECTED REFUNDED CHARGED_BACK CANCELLED"
        string gateway_payment_id
        string gateway_raw_status
        string gateway_raw_status_detail
        money amount
        money refunded_amount
        date paid_on "fecha que cuenta para la mora"
        string idempotency_key "unique"
        jsonb method_details
    }
    PaymentAllocation {
        long id PK
        long invoice_id
        money amount "= outstanding de la factura al imputar"
        date effective_date "paid_on del crédito que completó la cobertura"
        long reverses_allocation_id "unique"
    }
    BillingRun {
        long id PK
        enum step
        date business_date
        enum status
    }
    BillingRunItem {
        long id PK
        string subject
        enum status "PENDING DONE SKIPPED FAILED"
        string decision_code
        string error_code
    }
    MonthlyInvoiceRun {
        long id PK
        yearmonth period
        enum mode "REAL SIMULATION"
        enum issuance_mode "REVIEW DIRECT"
        date business_date
        date pricing_date
        enum status
    }
    MonthlyInvoiceRunItem {
        long id PK
        long enrollment_id
        enum result "ISSUED NOT_APPLICABLE ALREADY_ISSUED FAILED RETRIES_EXHAUSTED"
        string decision_code
        string error_code
        int attempts
        timestamp next_retry_at
    }
```

Nota: ninguna entidad guarda montos negativos (G14). El signo contable vive en `direction` (débito o crédito) y el del saldo en `balance_side`/`running_balance_side`; la API y las pantallas lo muestran con signo (−550.000 = debe). Una factura en `DRAFT` o `AWAITING_PAYMENT` no genera movimiento: el débito nace con `issueInvoice`.

### 4.2 `StudentCurrentAccount` y `CurrentAccountEntry` — la cuenta corriente del alumno (G14)

- **Qué es:** el concepto central del modelo de dinero, no un reporte. Cada alumno (persona) tiene **una cuenta corriente por moneda** (H1/D-145: **una por persona**, que consolida carrera, cursos y cargos sueltos; un curso en USD tiene su propia cuenta en USD). Cada hecho económico es un **movimiento inmutable** (`CurrentAccountEntry`) con `direction` (`DEBIT`/`CREDIT`) y **monto positivo**:

| Hecho | `entry_type` | Dirección | Cuándo nace |
|---|---|---|---|
| factura emitida (cuota, matrícula, pago anual, cargo suelto) | `INVOICE_ISSUED` | débito | `issueInvoice` (un borrador o un documento esperando pago no mueve la cuenta) |
| nota de débito (recargo) | `DEBIT_NOTE_ISSUED` | débito | emisión de la nota |
| pago recibido, por cualquier pasarela, alcance o no para una factura completa | `PAYMENT_RECEIVED` | crédito | `approvePayment` / `registerApprovedCashPayment` |
| nota de crédito | `CREDIT_NOTE_ISSUED` | crédito | emisión de la nota |
| reversión de un pago (contracargo, comprobante aprobado por error) | `PAYMENT_REVERSED` | débito que **compensa** el crédito original (`compensates_entry_id`, único) | `registerChargeback`, `revokeBankTransferApproval`, devolución por pasarela |
| devolución de dinero al alumno | `REFUND_PAID` | débito | `markRefundAsCompleted` |

- **Saldo** = Σ créditos − Σ débitos. Negativo = debe; 0 = al día; positivo = **saldo a favor** (reemplaza a `StudentCreditBalance`, que deja de existir). Se guarda como `balance_amount ≥ 0` + `balance_side` (`OWES`, `ZERO`, `IN_FAVOR`) para no tener montos negativos en las entidades; la API y las pantallas lo muestran con signo.
- **Saldo corrido:** cada movimiento guarda `sequence_number` (único por cuenta) y el saldo después de aplicarlo (`running_balance_amount` + `running_balance_side`). Dos escrituras concurrentes chocan en el único; la cuenta además se toma con **lock pesimista** (`StudentCurrentAccountRepository.findByIdForUpdate`), que serializa toda operación de dinero del alumno, como el lock por cuenta de Kill Bill que cubre factura y pago (`KB invoice/.../InvoiceDispatcher.java:215-227`) y el lock por cliente de Lago (`LAGO app/services/credits/applied_coupons_service.rb:25-44`).
- **La plata vive en la cuenta; la imputación dice qué factura quedó pagada.** Un pago acredita la cuenta (sube `unallocated_credit_amount`). Después, `CurrentAccountAllocationService.allocateAccountCreditToOldestInvoices(account)` recorre las facturas abiertas de la más vencida a la más nueva y, **mientras el crédito sin imputar cubra el saldo completo de la siguiente**, crea una `PaymentAllocation` por el total de esa factura y la pasa a `PAID` (G10, D-139). Lo que no alcanza para la siguiente factura completa queda como crédito sin imputar y se ve en el saldo.
- **Invariantes:** `unique(student_id, currency)`; facturas, pagos, notas, movimientos e imputaciones llevan `student_current_account_id`, con FK compuestas `(invoice_id, student_current_account_id)` y `(payment_id, student_current_account_id)` para que **la base** impida mezclar alumnos o monedas. `saldo = crédito sin imputar − Σ outstanding de las facturas emitidas impagas` (con signo). `unallocated_credit_amount ≥ 0`.
- **Chequeo nocturno** (paso `CONSISTENCY_CHECK`): (1) saldo guardado == Σ movimientos y el saldo corrido de cada movimiento es coherente con el anterior; (2) Σ outstanding de las facturas impagas − crédito sin imputar == deuda reflejada (−saldo); (3) cada factura emitida tiene exactamente un débito y cada pago aprobado un crédito. Si algo no cierra, alerta y la cuenta queda fuera de los pasos siguientes.
- **Por qué:** hoy no hay unidad "alumno" en facturación (el alumno sale por join, `InvoiceRepository.java:91`), un administrativo puede imputar un pago de un alumno a facturas de otro (`RegisterPaymentService.java:81-128` no lo valida) y el saldo a favor es un `CreditNote` que se "consume". Con la cuenta corriente, cada peso que entra o se debe tiene un movimiento y el extracto se explica solo, como un extracto bancario.
- **Pantallas:** alumno (en "Pagar") y administrativo (en el legajo) ven el **saldo** y el **extracto**, **filtrable por inscripción** (H1) (`StudentCurrentAccountStatement`: fecha, concepto, débito, crédito, saldo corrido). El listado de alumnos de gestión muestra el saldo para ver de un vistazo quién está en 0. Fases V2-14 y V2-15.
- **Mora y suspensión** miran **facturas vencidas**, cada una con su vencimiento y por inscripción (H2/D-146, D-065); el saldo de la cuenta es **informativo**.

### 4.3 `Invoice`, `InvoiceLine`, `InvoiceDiscount` — el documento

**Campos clave:** los del diagrama. `invoice_type` (`InvoiceType`) dice qué cobra la factura (cuota mensual, pago anual, matrícula, derecho de examen, recargo…) y define qué descuentos admite (G3); como hay una factura por inscripción y concepto (P1), coincide con el tipo de cargo de sus renglones, salvo la de pago anual, que es `ANNUAL_UPFRONT` con renglones `MONTHLY_INSTALLMENT`. `document_type = DEBIT_NOTE` para notas de débito (recargo, `invoice_type = LATE_FEE`): son deuda con renglones, vencimiento, imputaciones y estado de cobro, así que comparten el agregado, y exigen `origin_invoice_id` (comprobante asociado, como pide AFIP). La nota de crédito no es una `Invoice` porque no se cobra: se imputa o se devuelve (4.6).

**Dos estados persistidos, cada uno con su máquina** (sección 6):

| Estado | Responde | Valores | Lo cambia |
|---|---|---|---|
| `InvoiceDocumentStatus` | ¿el documento existe fiscalmente? | `DRAFT`, `AWAITING_PAYMENT`, `ISSUED`, `DISCARDED` | `InvoiceDocumentStatusStateMachine` |
| `InvoicePaymentStatus` | ¿está pagada, en revisión o vencida? | `PENDING`, `PAYMENT_UNDER_REVIEW`, `PAID`, `OVERDUE`, `CANCELLED` (nulo mientras no está `ISSUED`); **sin pago parcial** (G10) | `InvoicePaymentStatusStateMachine`, solo ante eventos |

Por qué dos: los cuatro sistemas serios estudiados separan documento y cobro (Kill Bill `DRAFT/COMMITTED/VOID` + saldo; Lago `status` + `payment_status`, `LAGO app/models/invoice.rb:95-139`; Odoo `state` + `payment_state`, `ODOO account_move.py:138-146, 618-624`; Stripe `status` + importes). Mezclarlos en un enum es el anti-patrón de ERPNext (`ERP …/sales_invoice/services/status.py:36-68`).

**Estado de cobro persistido (C1).** Odoo también lo persiste (`payment_state` con `store=True`, `ODOO account_move.py:1265-1350`), porque los listados de morosos, los filtros y los índices lo necesitan. El riesgo conocido de persistirlo es que diverja del dinero (Lago necesita validaciones puntuales para evitarlo, `LAGO app/services/invoices/update_service.rb:33-45`). Se blinda con cuatro capas:

1. **Un solo escritor:** solo `InvoicePaymentStatusStateMachine` cambia `payment_status`, siempre por un evento con guarda (tabla 6.2) y siempre dejando una fila en `InvoiceStatusChange` (quién o qué proceso, cuándo, por qué, desde y hacia). Sin setters; ArchUnit prohíbe llamar la transición fuera del agregado.
2. **Importes persistidos junto al estado:** `paid_amount`, `credited_amount`, `outstanding_amount` se actualizan en la misma transacción.
3. **CHECK en la base** que hace imposible una combinación incoherente: `outstanding = total − paid − credited`, `0 ≤ outstanding ≤ total`; **sin pago parcial (G10): `paid = 0 o outstanding = 0`**; `PENDING, PAYMENT_UNDER_REVIEW, OVERDUE ⇒ paid = 0 y outstanding > 0`; `PAID ⇒ paid > 0 y outstanding = 0`; `CANCELLED ⇒ paid = 0 y outstanding = 0 y credited = total` (llega por una nota de crédito por el total impago, G1); `PAID ⇒ outstanding = 0` (por pago, por total 0 al emitir o por una nota que la deja en 0, I3).
4. **Chequeo nocturno de consistencia** (paso `CONSISTENCY_CHECK`): recalcula importes desde renglones, descuentos e imputaciones y el estado esperado desde importes, vencimiento y gracia; si no coincide con lo guardado, alerta y deja a ese alumno fuera de los pasos siguientes (9.1).

`PAYMENT_UNDER_REVIEW` (G7, H11, H12): una factura `PENDING` pasa a este estado cuando el alumno sube un comprobante **eligiéndola**, **hasta su fecha de vencimiento inclusive**, por una transferencia con **fecha dentro del plazo**. Solo queda protegida la o las facturas elegidas, y el alumno **solo puede elegirlas en orden desde la más vencida** (`ReceiptCoversOldestInvoicesFirstPolicy`): así la protección y la imputación a la más vencida (P19) cubren las mismas facturas. En ese estado no vence ni genera recargo, aunque la aprobación llegue después (P17 queda solo para la demora del administrativo). Si se aprueba, el crédito entra a la cuenta y la factura pasa a `PAID`; si se rechaza, vuelve a `PENDING` o, si la fecha original ya pasó, a `OVERDUE` con el recargo calculado desde el vencimiento original. Un comprobante subido **después** del vencimiento **no protege nada**: la factura vence y corre el recargo sin excepción, aunque la transferencia sea anterior (D-154).

**Renglones y descuentos sin negativos (C3).** `InvoiceLine.amount > 0`. Cada renglón tiene a lo sumo un `InvoiceDiscount` (no se acumulan, P11; solo descuentos cuyo `applicableInvoiceType` es el `invoice_type` de la factura, G3) con `base_amount`, `discount_amount > 0` y `≤ base`, y `installment_number` de `installments_total`. El renglón guarda `discount_amount` como copia para un `CHECK discount_amount ≤ amount`. `total = lines_total − discounts_total`, `CHECK total ≥ 0`.

**Idempotencia en el renglón.** `charge_key` determinística y única: `PE:123:MONTHLY_INSTALLMENT:2027-03`, `PE:123:ENROLLMENT_FEE:T45:S1`, `LATE_FEE:inv-881:2027-04` (una por mes de recargo), `ADHOC:<Idempotency-Key>` (cierra G11: doble clic en derecho de examen). Generaliza los índices actuales `uk_invoice_billable_period` (M/V45) y `uk_invoice_enrollment_fee_slot` (M/V86), como los únicos parciales de Lago sobre `invoice_subscriptions` (`LAGO app/models/invoice_subscription.rb:153-162`). El índice es parcial `where charge_key_released_at is null`: un documento `DRAFT` o `AWAITING_PAYMENT` que se descarta libera sus claves (es pre-emisión, se puede modificar); uno `ISSUED` nunca.

**Inmutabilidad.** Desde `ISSUED`: número, fecha, vencimiento, renglones, descuentos y `student_snapshot` (nombre, documento, domicilio, condición fiscal, congelados como hace Stripe al finalizar) no tienen ningún método que los cambie; `InvoiceLine` e `InvoiceDiscount` se mapean con `@org.hibernate.annotations.Immutable` una vez emitidos (en borrador se reemplazan enteros, no se editan).

**Métodos de dominio:** `createDraftInvoice` (estático), `addChargeLineToDraft`, `addDiscountToDraftLine`, `submitDraftForPayment` (a `AWAITING_PAYMENT`), `issueInvoice`, `discardDraftInvoice`, `allocateFullInvoicePayment` (solo por el `outstanding` completo), `reversePaymentAllocation`, `markPaymentUnderReview`, `releasePaymentReview` (comprobante rechazado), `applyCreditNote`, `markInvoiceAsOverdue`. No existe `cancel` directo ni condonación: `CANCELLED` llega solo por `applyCreditNote` con una nota por el total impago (G1, I1).

**Patrones:** Aggregate Root (DDD) con método de fábrica; dos `XxxStateMachine` como tabla de transiciones dentro del agregado (técnica ya elegida en 18.13 sobre "una clase por estado"); Value Object `InvoiceAmounts`; eventos `InvoiceIssuedEvent`, `InvoiceMarkedAsOverdueEvent`, `InvoicePaidEvent`, `InvoicePaymentReversedEvent` por Outbox.

### 4.4 `Payment` y las pasarelas (`PaymentGateway`)

**`Payment`:** dinero real que entra, por un medio, a través de una pasarela.

| Campo | Contenido |
|---|---|
| `student_current_account_id`, `amount`, `status` | estados normalizados: `PENDING`, `AUTHORIZED`, `APPROVED`, `REJECTED`, `REFUNDED`, `CHARGED_BACK`, `CANCELLED` |
| `gateway`, `method_type` | `MANUAL` + `CASH`/`BANK_TRANSFER`; `MERCADO_PAGO` + `CARD`/`WALLET`/…; `DLOCAL` + … |
| `gateway_payment_id`, `gateway_raw_status`, `gateway_raw_status_detail` | **lo que dijo el proveedor, tal cual** (por ejemplo `rejected` / `cc_rejected_insufficient_amount`): auditoría y soporte |
| `paid_on` (+ `registered_at`) | fecha en que el alumno pagó (fecha verificada de la transferencia, fecha de aprobación del proveedor, día del cobro en efectivo): es la que cuenta para la mora (P17); pantallas y extracto muestran **las dos fechas**, pago y registro (I5/D-169, default técnico) |
| `method_details` (jsonb tipado: `sealed interface PaymentMethodDetails`) | efectivo: número de recibo; transferencia: banco, CBU/alias de origen, número de operación, titular; tarjeta: tipo, últimos 4, cuotas; comisión y neto si el proveedor los informa |
| `refunded_amount`, `dispute_opened_at` | devoluciones parciales y disputa abierta (atributo, no estado: N7) |
| `registered_by`, `reviewed_by`, `review_note`, `rejection_reason` | auditoría (cierra G7) |
| `idempotency_key` (único) | dos clics no crean dos pagos (patrón `Idempotency-Key` de Stripe) |
| `PaymentCheckoutItem` | qué facturas eligió el alumno en el checkout, siempre completas y en orden más vencida primero (G10 (a), D-138); el pago es por el total exacto de esas facturas. Sirve para armar el cobro y para auditoría; **no** decide la imputación, que la hace la cuenta corriente (4.2, P19) |
| `PaymentStatusChange` | historial inmutable de transiciones con el evento crudo del proveedor que la causó |
| `BankTransferReceipt`, `Refund`, `Chargeback` | comprobante; devoluciones; contracargos con monto, fecha y resolución |

**Invariantes:** un pago `APPROVED` tiene exactamente un movimiento `PAYMENT_RECEIVED` en la cuenta, y cada reversión o devolución, su débito compensatorio; un pago que no está `APPROVED` no mueve la cuenta; un `APPROVED` no cambia de monto; devolución y contracargo son filas nuevas con reversión de imputaciones, nunca edición (Kill Bill modela `CHARGED_BACK`/`REFUND` como filas enlazadas, `KB invoice/.../ddl.sql:176-200`); a lo sumo un pago en línea pendiente por factura (índice único parcial, como `LAGO app/models/payment.rb:174`).

**Puerto `PaymentGateway` (C2).** Patrón Adapter (cada proveedor traduce su API al lenguaje del dominio) + Strategy (`PaymentGatewayRegistry.findGatewayByCode(code)` elige el adaptador por pago). Nada de un proveedor sale de su adaptador.

```java
public interface PaymentGateway {
    String gatewayCode();
    PaymentGatewayCapabilities describeCapabilities();
    OnlineCheckoutSession createOnlineCheckout(OnlineCheckoutRequest request);
    GatewayNotification parseAndVerifyWebhookNotification(WebhookHttpRequest request);
    GatewayPaymentSnapshot fetchPaymentFromGateway(String gatewayPaymentId);
    GatewayRefundResult requestRefundToGateway(String gatewayPaymentId, Money amount);
}
```

| Pieza | Qué hace |
|---|---|
| `GatewayPaymentSnapshot` | estado normalizado (`PaymentStatus`) + estado crudo + detalle crudo + monto, moneda, fecha de aprobación, medio, cuotas, comisión |
| `PaymentGatewayCapabilities` | `supportsFullRefund`, `supportsPartialRefund`, `notifiesChargebacks`, `supportsCardInstallments`, `supportedCurrencies`, `supportsAutomaticDebit`, `supportsMultiItemCheckout`, `supportsAuthorizationHold` |
| `MercadoPagoPaymentGateway` | firma `x-signature`, topics, consulta `GET /v1/payments/{id}`, traducción de estados (`approved` → `APPROVED`, `pending`/`in_process` → `PENDING`, `authorized` → `AUTHORIZED`, `rejected` → `REJECTED`, `cancelled` → `CANCELLED`, `refunded` → `REFUNDED`, `approved/partially_refunded` → `APPROVED` con `refunded_amount`, `charged_back` → `CHARGED_BACK`, `in_mediation` → `dispute_opened_at`; mapeo a validar con la doc completa, la investigación no pudo abrir la de webhooks [S]) |
| `DLocalPaymentGateway` | igual para dLocal, cuando se contrate (pasarela en USD pendiente en el tablero) |
| `ManualPaymentGateway` | efectivo y transferencia: no tiene checkout ni webhook; las transiciones las hace el personal (registrar efectivo, aprobar o rechazar comprobante, revocar una aprobación errónea) |

**Regla de capacidades:** el sistema solo ofrece lo que el proveedor declara: devolución por pasarela solo si `supportsFullRefund`/`supportsPartialRefund` (si no, devolución manual registrada como `Refund` en efectivo o transferencia); checkout con varias facturas solo si `supportsMultiItemCheckout` (si no, un ítem con el total); moneda solo si está en `supportedCurrencies`. Lo valida `PaymentGatewayCapabilityPolicy` antes de llamar al adaptador.

**Webhook genérico:** `POST /payments/gateway-webhooks/{gatewayCode}` → `PaymentGatewayWebhookController` → `ProcessPaymentGatewayNotificationUseCase`. Responde 200 apenas registra el evento (único por `(gateway, gateway_payment_id, raw_status)`) y **nunca responde error por una regla de imputación**: si la factura ya estaba pagada o anulada, el dinero igual acredita la cuenta corriente y queda como saldo a favor (cierra G5-B: hoy Mercado Pago cobra y el sistema no registra nada).

### 4.5 `PaymentAllocation` — la imputación

**Qué es:** el registro de "**esta factura quedó pagada completa** con el crédito de la cuenta" (G14). La plata vive en la cuenta corriente (4.2); la imputación solo dice qué factura cubrió, por cuánto (siempre su `outstanding` completo, G10) y con qué fecha efectiva. Reemplaza `PaymentAllocation` y `CreditApplication` de hoy. Precedentes: `InvoiceSettlement` de Lago (`LAGO app/models/invoice_settlement.rb:1-40`) y `account.partial.reconcile` de Odoo, con la diferencia de que acá nunca hay conciliación parcial.

**Regla P19 + G10: más vencida primero, documento completo por documento completo.** `OldestOverdueFirstAllocationStrategy.planFullInvoiceAllocations(Money unallocatedCredit, List openInvoices)`: ordena las facturas abiertas de la cuenta por vencimiento ascendente (la factura de origen antes que sus notas de débito de recargo: G10 (c), D-140; el vencimiento de la nota de débito es la N15); recorre en orden y, **mientras el crédito sin imputar alcance para el `outstanding` completo de la siguiente**, la imputa entera; **se detiene en la primera que no alcanza** (no saltea a una más nueva y barata: G10 (b), D-139). Vale igual para la matrícula que el alumno quiere pagar para inscribirse: primero la deuda vieja (G2).

**Cuándo corre:** al aprobar un pago, al emitir una nota de crédito con crédito libre, al emitir una factura nueva si hay saldo a favor (G8: sin deuda, el saldo espera a la próxima factura) y en el paso nocturno `ACCOUNT_CREDIT_ALLOCATION`.

**Invariantes:** a lo sumo una imputación vigente por factura (único parcial `where reverses_allocation_id is null and not reversed`); `amount = outstanding` de la factura al imputar (`FullInvoicePaymentOnlyPolicy`); misma cuenta (FK compuesta); `Σ imputaciones vigentes ≤ créditos de la cuenta − débitos que no son facturas`, que es decir `unallocated_credit_amount ≥ 0`. **Inmutable**: revertir es una fila nueva con `reverses_allocation_id` (único: no se revierte dos veces). `effective_date` = `paid_on` del crédito que completó la cobertura: la mora y la anulación de recargos (P17) se evalúan contra cuándo pagó el alumno.

**Reversión (contracargo, devolución, comprobante aprobado por error):** el débito compensatorio baja el crédito sin imputar; si queda negativo, se revierten imputaciones **de la más nueva a la más vieja** hasta que vuelva a ser ≥ 0, y esas facturas vuelven a `PENDING` u `OVERDUE` según su vencimiento original (D-094).

**Métodos:** `CurrentAccountAllocationService.allocateAccountCreditToOldestInvoices(StudentCurrentAccount)`, `reverseNewestAllocationsUntilCreditCovers(StudentCurrentAccount)`.

### 4.6 `CreditNote`, `CreditNoteLine`, `Refund` — la corrección

**Qué es:** el único modo de bajar lo que se debe de una factura emitida (P10). Documento con número, factura asociada obligatoria, motivo (`CreditNoteReason`: `CANCELLATION`, `WITHDRAWAL`, `RETROACTIVE_SCHOLARSHIP`, `LATE_FEE_ANNULMENT`, `BILLING_ERROR`) y renglones que apuntan a renglones de la factura (acredita sobre el neto del renglón). Toda nota de crédito es un **crédito** en la cuenta corriente. **Toda nota que reduce deuda tiene que estar justificada por su motivo y aprobada por el director** (`CreditNoteApprovedByDirectorPolicy`, I1): el administrativo la propone y el director la aprueba; ningún proceso automático reduce deuda.

**Destino** (cómo se usa ese crédito): `offset_amount` (baja el `outstanding` de la misma factura impaga, sin pasar por la imputación) o crédito libre en la cuenta (factura ya pagada: queda como saldo a favor, que se imputa a la más vencida o se devuelve con un `Refund`). Como no hay pagos parciales, una factura es o totalmente impaga (todo va a `offset`) o totalmente pagada (todo queda libre).

**Invariantes:** `offset + crédito libre = total`; `offset ≤ outstanding`; `crédito libre ≤ paid_amount`; por renglón, `Σ acreditado ≤ amount − discount_amount` (imposible duplicar el crédito de una cuota: cierra G9). Una factura con un comprobante en revisión (`PAYMENT_UNDER_REVIEW`) no se acredita hasta resolverlo.

**Efecto sobre el estado de cobro** (vía `InvoicePaymentStatusStateMachine`):
- **Cancelación (G1):** nota por el **total impago** con motivo `CANCELLATION`, `BILLING_ERROR` o `LATE_FEE_ANNULMENT` → evento `FullCreditNoteApplied` → `CANCELLED`, con historial. La factura no se edita. Es el único camino a `CANCELLED`: no hay método `cancel`.
- **Condonación: no existe (I1/D-165).** Ni el director puede condonar. Lo que antes era "condonar" se resuelve con una nota justificada (beca retroactiva o error de facturación) aprobada por el director. **Exención de matrícula (D-027):** si evita **emitir** la matrícula no hay deuda y no es condonación; la habilitación de hoy (D-027) solo permite inscribirse y deja la factura impaga (no condona); si la matrícula ya estaba emitida y se quiere bajar, es una nota de crédito aprobada por el director.
- **Nota parcial sobre una impaga** (beca retroactiva que no cubre todo, recargo anulado en parte): baja `outstanding`, el estado no cambia; el alumno paga después el resto **completo**.
- **Factura en 0 por una beca (H8/D-150) o por una nota (I3/D-167):** la cuota con beca del 100% se **emite en $0** (renglón de la cuota + descuento de la beca) y queda **`PAID` automáticamente**, sin imputaciones; una nota de crédito (por ejemplo, beca retroactiva) que deja una factura impaga en $0 también la deja **`PAID`**. Solo una nota de **cancelación** (`CANCELLATION`, `BILLING_ERROR`, `LATE_FEE_ANNULMENT`) lleva a `CANCELLED`.
- **Sobre una factura `PAID`:** el estado no cambia; el crédito queda en la cuenta.
- **Baja (G11, G12):** la nota `WITHDRAWAL` se emite solo por los **meses posteriores ya pagados**; las facturas impagas **no** se acreditan ni se cancelan. El crédito de esa nota **queda a favor en la cuenta corriente** (H15/D-159).

**`Refund`:** devolución real, **solo a pedido del alumno y con aprobación del director** (H15/D-159: `RequestRefundUseCase` → `ApproveRefundUseCase`, `RefundApprovedByDirectorPolicy`), **por el mismo medio de pago** del crédito original (`REQUESTED → APPROVED → COMPLETED | FAILED`, o `REJECTED`), por pasarela si su capacidad lo permite o manual; al completarse es un débito `REFUND_PAID` en la cuenta. Cierra el gap "reembolso real por vencimiento de lista de espera".

### 4.7 Saldo a favor: el saldo positivo de la cuenta (G8, G14)

- Ya no es un objeto aparte: `StudentCreditBalance` y `StudentCreditBalanceMovement` desaparecen. El saldo a favor es el saldo `IN_FAVOR` de la cuenta corriente y el crédito sin imputar es `unallocated_credit_amount`.
- **G8 (D-134):** se aplica a la **más vencida primero**; si no hay deuda, espera y se aplica a la **próxima factura emitida** (al emitirla corre la imputación). Por G10 solo cubre facturas completas.
- Se puede **devolver** con un `Refund` solo a pedido del alumno y con aprobación del director (D-159).
- Configurable si la aplicación es automática (`ALLOCATION.autoApplyCreditBalance`, default sí).

### 4.8 Descuentos: `DiscountDefinition`, `StudentDiscount`, `InvoiceDiscount`

| `DiscountDefinition` (qué es el descuento) | |
|---|---|
| `type` | `SCHOLARSHIP`, `PROMOTION`, `ANNUAL_UPFRONT`, `COHORT_ENTRY`, `MANUAL` |
| `calculation` | VO existente `MonetaryAdjustment`: `Nominal` (monto fijo) o `Proportional` (`Percentage`) |
| `applicableInvoiceType` | **un solo** `InvoiceType` (G3): `MONTHLY_INSTALLMENT`, `ANNUAL_UPFRONT` (descuento anual), `ENROLLMENT_FEE` (descuento de cohorte o bonificación de matrícula), etc. Un descuento de cuota nunca se aplica a la factura anual y viceversa. **Las becas son siempre de `MONTHLY_INSTALLMENT`** (H14/D-157, `ScholarshipAppliesOnlyToMonthlyInstallmentsPolicy`); bonificar la matrícula es otro descuento independiente de tipo `ENROLLMENT_FEE`. Vale igual para carreras y cursos (hoy en cursos se ignora, R32) |
| `installments` | N cuotas o sin límite |
| `priority` | desempate cuando dos descuentos dan el mismo monto |
| `maxAmountPerInstallment` | tope en pesos por cuota (opcional) |
| aprobación y versión | reutiliza el flujo de 18.14 (administrativo propone, director aprueba) |

| `StudentDiscount` (descuento otorgado a una inscripción) | |
|---|---|
| definición + `calculationSnapshot` | el valor al otorgar; cambiar la definición después no altera lo otorgado |
| `validFromPeriod`, `installmentsTotal`, `installmentsConsumed`, `status` | `ACTIVE → EXHAUSTED` (consumió todas) o `REVOKED` (con motivo y desde qué período) |
| origen | beca otorgada, canje de promoción, elección de pago anual, cohorte de ingreso, manual |

| `InvoiceDiscount` (descuento efectivo en un renglón) | |
|---|---|
| `invoiceLine`, `studentDiscount`, `baseAmount`, `discountAmount` | positivo, `≤ base` |
| `installmentNumber`, `installmentsTotal` | "cuota 2 de 3" (o "cuota 5" si es sin límite) |

**`InvoiceDiscountCalculator.selectBestDiscountForInvoiceLine` (puro, sin Spring ni repositorios):**

1. Candidatos: descuentos otorgados `ACTIVE` de la inscripción **cuyo `applicableInvoiceType` es el `invoice_type` de la factura** (G3), período del renglón ≥ `validFromPeriod` y cuotas disponibles (`DiscountMatchesInvoiceTypePolicy`, `StudentDiscountActiveForPeriodPolicy`, `StudentDiscountHasInstallmentsLeftPolicy`).
2. Para cada uno calcula el monto: `min(calculation(base), maxAmountPerInstallment, base)`.
3. **Elige solo el mayor (P11) entre los candidatos, que ya son todos del mismo tipo de factura (G3)**; empate → mayor `priority` → el otorgado primero.
4. Solo el elegido consume: `installmentsConsumed + 1` y queda `installmentNumber`. Los demás **no consumen** (P12: "0 de 3" hasta que sea el mejor). Lago corta igual cuando un cupón no aplica y no lo cuenta (`LAGO applied_coupon_service.rb:15-60`).

**Por qué no hay "ajuste manual" suelto:** un descuento manual es un `StudentDiscount` de tipo `MANUAL` antes de emitir, o una nota de crédito si la factura ya se emitió; un recargo manual es una nota de débito. Cierra G8 (hoy `ApplyInvoiceAdjustmentService` acepta cualquier tipo y monto).

**Otorgar un descuento** valida que su tipo de factura exista para la inscripción (`DiscountMatchesInvoiceTypePolicy` → `DISCOUNT_INVOICE_TYPE_MISMATCH` si se intenta usar sobre otro tipo).

**Beca que cambia a mitad de año:** se revoca el descuento otorgado desde un período y se otorga otro (dejan de existir el error de unicidad de G12 y la imposibilidad de modificar).

### 4.9 Pago anual a demanda (P13, G4, G5, G6)

**Qué cambia:** hoy (18.13a, decisión Q1) al elegir UPFRONT se emiten N facturas mensuales juntas, matrícula incluida, y el job de los días 1-5 completa las que falten. Con P13 el pago anual pasa a ser **una oferta que el alumno acepta pagando**.

1. El alumno elige "pagar el año" (`RequestAnnualUpfrontPaymentUseCase`). **Elegibilidad:** dentro de la **fecha límite** configurable del año lectivo, por ejemplo antes de la primera cuota de marzo (`AnnualUpfrontRequestWindowPolicy`, H16/D-156; después no se ofrece, así que no hay pago anual a mitad de año); **sin deuda vencida** (`NoOverdueDebtForAnnualUpfrontPolicy`, H10/D-152); sin beca vigente (`ScholarshipHolderCannotChooseAnnualUpfrontPolicy`, G4); sin otro pedido esperando (`OnlyOneAnnualUpfrontRequestPolicy`). Espejo de G4: con el anual confirmado o esperando pago no se otorga una beca ese año (`AnnualUpfrontHolderCannotReceiveScholarshipPolicy`, H17/D-158).
2. Se arma **una** factura de `invoice_type = ANNUAL_UPFRONT` con **10 renglones `MONTHLY_INSTALLMENT` (marzo a diciembre)**, cada uno con su `charge_key`, y el **descuento anual** (`StudentDiscount` de tipo `ANNUAL_UPFRONT`, cuyo `applicableInvoiceType` es `ANNUAL_UPFRONT`) por renglón. **Sin matrícula** (G5): la o las matrículas se facturan aparte por su circuito normal y el descuento anual no las alcanza.
3. Queda en `AWAITING_PAYMENT` con `payment_deadline` = ahora + plazo configurable (`annualUpfrontPaymentDeadlineHours`, por ejemplo 48). El `PaymentPlanSelection` queda `PENDING_PAYMENT`. No mueve la cuenta corriente (no está emitida).
4. Mientras espera, la corrida mensual saltea esos meses para el alumno (decisión `ANNUAL_UPFRONT_AWAITING_PAYMENT`) porque las claves están tomadas.
5. **Plazo (G6, H12/D-155):** cuenta que el pago se haya **iniciado** dentro del plazo: un `Payment` creado en la pasarela dentro del plazo, o un comprobante **subido dentro del plazo** de una transferencia con **fecha dentro del plazo**. Si hay un pago iniciado a tiempo, el documento **espera la aprobación aunque tarde más** (`AnnualUpfrontPaymentDeadlinePolicy`). Un comprobante subido después del plazo no cuenta.
6. **Pago aprobado por el total** → `issueInvoice` (número, fecha, débito en la cuenta), el crédito del pago lo cubre y queda `PAID` (imputación), plan anual `CONFIRMED`. **Pago o comprobante rechazado** → `discardDraftInvoice` con motivo, claves liberadas, plan descartado: vuelve a mensual. **Plazo vencido sin ningún pago iniciado** → igual, lo descarta el paso nocturno `ANNUAL_UPFRONT_EXPIRATION`.

**Por qué un estado pre-emisión y no emitir y anular:** la inmutabilidad (P10) aplica a lo **emitido**. Un documento que espera pago no tiene número ni efecto fiscal ni movimiento de cuenta: descartarlo no es anular nada, no requiere nota de crédito y no deja un comprobante AFIP a compensar. Es la misma lógica de Stripe (`draft` editable y borrable hasta finalizar) y de Zuora (generado sin postear).

**Qué hay que revertir o adaptar de 18.13a:** la rama UPFRONT del planificador (`MonthlyChargePlanner` planificando N cargos con `IssueReason.UPFRONT` al elegir el plan, matrícula incluida) y la completitud de UPFRONT en el job de los días 1-5; `UpfrontDiscountPolicy` aplicado a cada factura (pasa a `StudentDiscount` de tipo `ANNUAL_UPFRONT`); la selección de plan que hoy no mira becas (`SelectPaymentPlanForProgramService.java:67-81`); los tests de 18.13a sobre UPFRONT (T08–T11 de la matriz de 18.13). La regla "si no elige plan al reinscribirse, vuelve a mensual" se mantiene.

**Sin vuelta a mensual (I4/D-168):** con el plan anual no se puede volver a mensual durante el año lectivo; el único cambio es la baja. **Baja a mitad de año con pago anual (G11):** nota de crédito por los renglones de los **meses posteriores** al de la baja; el mes de la baja no se acredita. El crédito queda a favor en la cuenta corriente y se devuelve solo a pedido, con aprobación del director (D-159).

### 4.10 Recargo por mora: `LateFee` como nota de débito mensual (P3, P4, P17, G9)

- **Cuándo:** el paso `OVERDUE_INVOICE_DETECTION` marca `OVERDUE` (evento `InvoiceMarkedAsOverdueEvent`); el paso `LATE_FEE_CALCULATION` emite por cada mes de atraso una nota de débito (`document_type = DEBIT_NOTE`, `invoice_type = LATE_FEE`) asociada a la factura vencida, con `charge_key = LATE_FEE:<factura>:<mes>`: dos corridas el mismo día no generan dos recargos. Cada nota es un débito en la cuenta corriente.
- **Cuánto (G9, H9/D-151):** `MonthlySimpleLateFeeCalculator`: tasa mensual × **precio de lista de la cuota, sin descuento** (5% de 80.000 = 4.000 por mes, aunque con beca pague 40.000), **simple** (nunca sobre recargos anteriores), con tope configurable en meses o en % (`LatePaymentSettings.lateFeeCap`). El renglón guarda el precio de lista (`amount`) y su `price_revision_id`.
- **Vence a los 10 días de emitida** (configurable, H7/D-149) y **se paga completa** como cualquier factura (G10 (c)); al imputar, la factura de origen va antes que sus notas (D-140, confirmada).
- **Una nota de débito por recargo nunca genera recargo**, y su impago **no cuenta para suspender** (P4): `EnrollmentPaymentStatusFacts` excluye las notas de débito de recargo.
- **Comprobante en revisión (G7):** mientras la factura está `PAYMENT_UNDER_REVIEW` no vence ni recibe recargo. Si el comprobante se rechaza y la fecha original ya pasó, la factura pasa a `OVERDUE` y los meses de atraso se cuentan **desde el vencimiento original**: el paso emite de una vez los recargos de los meses ya transcurridos, hasta el tope.
- **P17:** si un pago se verifica con `paid_on` anterior a meses por los que ya se emitió recargo, esos recargos se cancelan (nota aprobada por el director, I1) con nota de crédito `LATE_FEE_ANNULMENT` por el total (→ `CANCELLED`, G1; si ya estaban pagos, queda crédito en la cuenta).
- **Después de una baja (H5/D-148):** el recargo **se congela** a la fecha de la baja: la deuda sigue viva, pero no se emiten recargos nuevos (`LateFeeFrozenAfterWithdrawalPolicy`, configurable con default congelar).
- **Por qué no un ajuste ni un renglón en la próxima factura:** un ajuste muta lo emitido (C2, imposible con AFIP); un renglón en la próxima factura no se cobra nunca si no hay próxima (egreso, suspensión que congela la emisión). ERPNext también lo hace documento propio (`ERP accounts/doctype/dunning/dunning.py:68-110`).

### 4.11 Estado de pago de la inscripción, deuda tras la baja y extracto

- **Por inscripción, persistido, con máquina** (`EnrollmentPaymentStatusStateMachine`, la de 18.15 con el nombre nuevo): `UP_TO_DATE → OVERDUE → SUSPENDED → WITHDRAWN_FOR_NONPAYMENT`. Gobierna lo decidido por inscripción: congelar la emisión al suspender y la **baja por mora, que es solo la del suspendido al cierre del cuatrimestre** (H4/D-147). **Se elimina la baja directa por días o cantidad de facturas**: `LatePaymentSettings` deja de tener umbrales de baja.
- **La deuda nunca se cancela por una baja (G12):** ni la baja voluntaria ni la baja por mora emiten notas de crédito sobre lo impago ni condonan. Las facturas quedan `PENDING`/`OVERDUE` y siguen como débitos en la cuenta corriente.
- **Reinscripción, reactivación y alta nueva (G12):** `OutstandingDebtBlocksReenrollmentPolicy` rechaza cualquiera de las tres mientras el alumno tenga facturas emitidas impagas (`PENDING`, `PAYMENT_UNDER_REVIEW` u `OVERDUE`) de una inscripción dada de baja, en cualquier año (`OUTSTANDING_DEBT_BLOCKS_REENROLLMENT`). Hoy `StudentDebtResolutionService.java:36-40` solo mira `OVERDUE` y `SuspendedEnrollmentClosureService.java:93-96` condona la deuda: los dos se corrigen.
- **Por alumno, regla configurable (P2):** `OutstandingDebtBlocksNewEnrollmentPolicy` bloquea inscribirse a algo nuevo si hay deuda vencida en cualquier inscripción activa (`LatePaymentSettings.blockNewEnrollmentsWhenOverdue`). Con G12 la deuda de un curso dado de baja **sigue bloqueando**, y eso ahora es lo querido.
- **Extracto (`StudentCurrentAccountStatement`, vista de lectura):** saldo de la cuenta corriente con signo, movimientos (fecha, concepto, débito, crédito, saldo corrido), facturas abiertas por inscripción, notas de débito, comprobantes en revisión y estado de pago de cada inscripción. Lo ve el alumno en "Pagar" y el administrativo en el legajo; el listado de gestión muestra el saldo por alumno. Es candidata a la vista materializada de morosos prevista en memoria, refrescada al final del proceso nocturno.

### 4.12 Diagrama de clases

Ninguna clase tiene setters públicos ni guarda montos negativos (el signo vive en `direction` y `balanceSide`). `Policy`, `PolicySet`, `InvoiceDiscountCalculator`, `MonthlySimpleLateFeeCalculator`, `OldestOverdueFirstAllocationStrategy` y las máquinas de estado son puras (sin Spring ni repositorios). `Policy` es genérica en el contexto (`Policy<C>`); se dibuja sin el parámetro por limitaciones de mermaid.

```mermaid
classDiagram
    direction TB
    class Money {
        <<ValueObject>>
        +BigDecimal amount
        +Currency currency
        +add(Money) Money
        +subtract(Money) Money
        +requireSameCurrency(Money)
    }
    class Percentage {
        <<ValueObject>>
        +BigDecimal value
        +applyToMoney(Money) Money
    }
    class MonetaryAdjustment {
        <<sealed interface>>
        +calculateDiscountOnBase(Money base) Money
    }
    class Policy {
        <<interface>>
        +ruleName() String
        +evaluateRule(context) PolicyVerdict
    }
    class PolicySet {
        +evaluateRulesUntilFirstViolation(context) PolicyEvaluationResult
        +evaluateAllRules(context) PolicyEvaluationResult
    }
    class PolicyVerdict {
        <<record>>
        +String ruleName
        +boolean allowed
        +String violationCode
        +String reason
    }
    class StudentCurrentAccount {
        <<AggregateRoot>>
        +Long id
        +Student student
        +Currency currency
        +Money balanceAmount
        +CurrentAccountBalanceSide balanceSide
        +Money unallocatedCreditAmount
        +recordInvoiceIssuedDebit(Invoice) CurrentAccountEntry
        +recordDebitNoteIssuedDebit(Invoice) CurrentAccountEntry
        +recordPaymentReceivedCredit(Payment) CurrentAccountEntry
        +recordCreditNoteIssuedCredit(CreditNote) CurrentAccountEntry
        +recordPaymentReversalDebit(CurrentAccountEntry original, String reason) CurrentAccountEntry
        +recordRefundPaidDebit(Refund) CurrentAccountEntry
        +calculateSignedBalance() Money
    }
    class CurrentAccountEntry {
        <<Immutable>>
        +Long sequenceNumber
        +CurrentAccountEntryDirection direction
        +CurrentAccountEntryType entryType
        +Money amount
        +Money runningBalanceAmount
        +CurrentAccountBalanceSide runningBalanceSide
        +LocalDate effectiveDate
        +String concept
        +Long compensatesEntryId
    }
    class CurrentAccountAllocationService {
        <<Service>>
        +allocateAccountCreditToOldestInvoices(StudentCurrentAccount)
        +reverseNewestAllocationsUntilCreditCovers(StudentCurrentAccount)
    }
    class Invoice {
        <<AggregateRoot>>
        +InvoiceDocumentType documentType
        +InvoiceType invoiceType
        +InvoiceDocumentStatus documentStatus
        +InvoicePaymentStatus paymentStatus
        +String invoiceNumber
        +LocalDate issueDate
        +LocalDate dueDate
        +Instant paymentDeadline
        +InvoiceAmounts amounts
        +InvoiceIssuingReason issuingReason
        +StudentSnapshot studentSnapshot
        +createDraftInvoice(InvoiceDraftRequest)$ Invoice
        +addChargeLineToDraft(InvoiceLineDraft) InvoiceLine
        +addDiscountToDraftLine(InvoiceLine, StudentDiscount, Money base, Money discount)
        +submitDraftForPayment(Instant deadline)
        +issueInvoice(String invoiceNumber, LocalDate issueDate)
        +discardDraftInvoice(String reason)
        +allocateFullInvoicePayment(PaymentAllocation)
        +reversePaymentAllocation(PaymentAllocation original, String reason) PaymentAllocation
        +markPaymentUnderReview(BankTransferReceipt)
        +releasePaymentReview(LocalDate businessDate)
        +applyCreditNote(CreditNote)
        +markInvoiceAsOverdue(LocalDate businessDate)
    }
    class InvoiceAmounts {
        <<ValueObject>>
        +Money linesTotal
        +Money discountsTotal
        +Money total
        +Money paidAmount
        +Money creditedAmount
        +Money outstandingAmount
    }
    class InvoiceDocumentStatusStateMachine {
        <<StateMachine>>
        +transitionDocumentStatus(Invoice, InvoiceDocumentEvent) InvoiceStatusChange
    }
    class InvoicePaymentStatusStateMachine {
        <<StateMachine>>
        +transitionPaymentStatus(Invoice, InvoicePaymentEvent, LocalDate businessDate) InvoiceStatusChange
    }
    class InvoiceStatusChange {
        <<Immutable>>
        +String statusKind
        +String fromStatus
        +String toStatus
        +String event
        +String reason
        +Person actor
        +Instant occurredAt
    }
    class InvoiceLine {
        +FeeType feeType
        +YearMonth period
        +String chargeKey
        +Money amount
        +Money discountAmount
        +Money creditedAmount
        +calculateNetAmount() Money
        +calculateCreditableAmount() Money
    }
    class InvoiceDiscount {
        <<Immutable>>
        +Money baseAmount
        +Money discountAmount
        +int installmentNumber
        +Integer installmentsTotal
    }
    class PaymentAllocation {
        <<Immutable>>
        +Money amount
        +LocalDate effectiveDate
        +Long reversesAllocationId
    }
    class OldestOverdueFirstAllocationStrategy {
        <<Strategy>>
        +planFullInvoiceAllocations(Money unallocatedCredit, List openInvoices) PaymentAllocationPlan
    }
    class Payment {
        <<AggregateRoot>>
        +String gatewayCode
        +PaymentMethodType methodType
        +PaymentStatus status
        +Money amount
        +Money refundedAmount
        +LocalDate paidOn
        +String gatewayPaymentId
        +String gatewayRawStatus
        +String gatewayRawStatusDetail
        +String idempotencyKey
        +createPendingOnlinePayment(OnlinePaymentRequest)$ Payment
        +registerApprovedCashPayment(CashPaymentRequest)$ Payment
        +createPendingBankTransferPayment(BankTransferReceipt)$ Payment
        +approvePayment(Money verifiedAmount, LocalDate paidOn, Person reviewer)
        +authorizePaymentHold()
        +rejectPayment(String reason, Person reviewer)
        +cancelPendingPayment(String reason)
        +revokeBankTransferApproval(String reason, Person reviewer)
        +registerPartialRefund(Money)
        +registerFullRefund()
        +registerChargeback(Money)
        +reverseChargeback()
        +openPaymentDispute()
        +calculateUnallocatedAmount() Money
    }
    class PaymentStateMachine {
        <<StateMachine>>
        +transitionPaymentStatus(Payment, PaymentEvent) PaymentStatusChange
    }
    class PaymentGateway {
        <<interface>>
        +gatewayCode() String
        +describeCapabilities() PaymentGatewayCapabilities
        +createOnlineCheckout(OnlineCheckoutRequest) OnlineCheckoutSession
        +parseAndVerifyWebhookNotification(WebhookHttpRequest) GatewayNotification
        +fetchPaymentFromGateway(String gatewayPaymentId) GatewayPaymentSnapshot
        +requestRefundToGateway(String gatewayPaymentId, Money amount) GatewayRefundResult
    }
    class PaymentGatewayCapabilities {
        <<record>>
        +boolean supportsFullRefund
        +boolean supportsPartialRefund
        +boolean notifiesChargebacks
        +boolean supportsCardInstallments
        +Set supportedCurrencies
        +boolean supportsAutomaticDebit
        +boolean supportsMultiItemCheckout
    }
    class MercadoPagoPaymentGateway
    class DLocalPaymentGateway
    class ManualPaymentGateway
    class PaymentGatewayRegistry {
        +findGatewayByCode(String) PaymentGateway
    }
    class CreditNote {
        <<AggregateRoot>>
        +String creditNoteNumber
        +CreditNoteReason reason
        +Money total
        +Money offsetAmount
        +Money accountCreditAmount
        +issueCreditNoteForInvoice(CreditNoteRequest)$ CreditNote
    }
    class CreditNoteLine {
        <<Immutable>>
        +Money creditedAmount
    }
    class Refund {
        +RefundStatus status
        +Money amount
        +markRefundAsCompleted()
        +markRefundAsFailed(String reason)
    }
    class DiscountDefinition {
        +DiscountType type
        +MonetaryAdjustment calculation
        +InvoiceType applicableInvoiceType
        +Integer installments
        +int priority
        +Money maxAmountPerInstallment
    }
    class StudentDiscount {
        +MonetaryAdjustment calculationSnapshot
        +YearMonth validFromPeriod
        +Integer installmentsTotal
        +int installmentsConsumed
        +StudentDiscountStatus status
        +grantDiscountToEnrollment(DiscountDefinition, BillableEnrollment, Person)$ StudentDiscount
        +consumeNextDiscountInstallment() int
        +revokeStudentDiscount(YearMonth fromPeriod, String reason, Person)
    }
    class InvoiceDiscountCalculator {
        <<Calculator>>
        +selectBestDiscountForInvoiceLine(InvoiceLineDraft, List candidates, LocalDate) Optional
    }
    class MonthlySimpleLateFeeCalculator {
        <<Calculator>>
        +calculateMonthlyLateFee(Invoice overdueInvoice, int monthOfDelay, LatePaymentSettings) Optional
    }
    class InvoiceIssuingService {
        <<Service>>
        +issueInvoiceInNewTransaction(InvoiceIssuingRequest) InvoiceIssuingResult
        +issueInvoiceInCallerTransaction(InvoiceIssuingRequest) InvoiceIssuingResult
    }
    class EnrollmentPaymentStatusStateMachine {
        <<StateMachine>>
        +recalculateEnrollmentPaymentStatus(EnrollmentPaymentStatusFacts, LatePaymentSettings, LocalDate) Optional
        +liftSuspensionAfterDebtPaid(EnrollmentPaymentStatusFacts) Optional
        +withdrawSuspendedEnrollmentAtTermEnd(LocalDate) EnrollmentPaymentStatusChange
    }
    class BillingRun {
        +BillingRunStep step
        +LocalDate businessDate
        +BillingRunStatus status
        +startBillingRun()
        +completeBillingRun()
        +failBillingRun(String reason)
    }
    class BillingRunItem {
        +String subject
        +BillingRunItemStatus status
        +String decisionCode
        +String errorCode
        +markItemAsDone(String decisionCode)
        +markItemAsSkipped(String decisionCode)
        +markItemAsFailed(String errorCode, String message)
    }
    class MonthlyInvoiceRun {
        +YearMonth period
        +BillingRunMode mode
        +IssuanceMode issuanceMode
        +LocalDate businessDate
        +LocalDate pricingDate
        +MonthlyInvoiceRunStatus status
        +startMonthlyInvoiceRun()
        +completeMonthlyInvoiceRun()
        +failMonthlyInvoiceRun(String reason)
    }
    class MonthlyInvoiceRunItem {
        +Long enrollmentId
        +MonthlyInvoiceRunItemResult result
        +String decisionCode
        +String errorCode
        +int attempts
        +Instant nextRetryAt
        +recordInvoicesIssued(List invoiceIds)
        +recordNotApplicable(String decisionCode)
        +recordAlreadyIssued()
        +recordIssuanceFailure(String errorCode, String message, Instant nextRetryAt)
        +recordRetriesExhausted()
    }
    class MonthlyInvoiceRunItemAttempt {
        <<Immutable>>
        +int attemptNumber
        +Instant attemptedAt
        +MonthlyInvoiceRunItemResult result
        +String errorCode
    }
    class MonthlyInvoiceRunItemProcessor {
        <<Service>>
        +issueMonthlyInvoicesForRunItem(MonthlyInvoiceRunItem)
    }
    class MonthlyInvoiceIssuanceJob {
        <<Job>>
        +runMonthlyInvoiceIssuance()
    }
    class FailedInvoiceRetryJob {
        <<Job>>
        +retryFailedMonthlyInvoiceRunItems()
    }
    class AbstractBillingRunStep {
        <<abstract>>
        +runStepForBusinessDate(BillingRun)
        #selectStudentsForStep(LocalDate)* List
        #processStudentItem(BillingRunItem)*
    }
    class NightlyBillingJob {
        <<Job>>
        +runNightlyBillingSteps()
    }

    PolicySet o-- "1..*" Policy
    Policy ..> PolicyVerdict
    MonetaryAdjustment ..> Percentage
    StudentCurrentAccount "1" o-- "0..*" Invoice
    StudentCurrentAccount "1" o-- "0..*" Payment
    StudentCurrentAccount "1" o-- "0..*" CreditNote
    StudentCurrentAccount "1" *-- "0..*" CurrentAccountEntry
    CurrentAccountEntry "0..*" --> "0..1" Invoice : débito de
    CurrentAccountEntry "0..*" --> "0..1" Payment : crédito o reversión de
    CurrentAccountEntry "0..*" --> "0..1" CreditNote : crédito de
    CurrentAccountAllocationService ..> StudentCurrentAccount
    CurrentAccountAllocationService ..> OldestOverdueFirstAllocationStrategy
    Invoice "1" *-- "1..*" InvoiceLine
    Invoice "1" *-- "1" InvoiceAmounts
    Invoice "1" *-- "0..*" InvoiceStatusChange
    InvoiceLine "1" *-- "0..1" InvoiceDiscount
    InvoiceDiscount "0..*" --> "1" StudentDiscount
    Invoice "0..*" --> "0..1" Invoice : nota de débito de
    Invoice ..> InvoiceDocumentStatusStateMachine
    Invoice ..> InvoicePaymentStatusStateMachine
    Invoice "1" o-- "0..*" PaymentAllocation : una vigente como máximo
    Payment ..> PaymentStateMachine
    Payment "0..*" --> "1" PaymentGateway : por gatewayCode
    PaymentGateway <|.. MercadoPagoPaymentGateway
    PaymentGateway <|.. DLocalPaymentGateway
    PaymentGateway <|.. ManualPaymentGateway
    PaymentGateway ..> PaymentGatewayCapabilities
    PaymentGatewayRegistry o-- "1..*" PaymentGateway
    Payment "1" o-- "0..*" Refund
    CreditNote "0..*" --> "1" Invoice : asociada a
    CreditNote "1" *-- "1..*" CreditNoteLine
    CreditNoteLine "0..*" --> "1" InvoiceLine
    CreditNote "1" o-- "0..1" Refund
    StudentDiscount "0..*" --> "1" DiscountDefinition
    DiscountDefinition ..> MonetaryAdjustment
    InvoiceDiscountCalculator ..> StudentDiscount
    InvoiceDiscountCalculator ..> PolicySet
    InvoiceIssuingService ..> PolicySet
    InvoiceIssuingService ..> Invoice : crea
    InvoiceIssuingService ..> InvoiceDiscountCalculator
    OldestOverdueFirstAllocationStrategy ..> PaymentAllocation
    EnrollmentPaymentStatusStateMachine ..> PolicySet
    NightlyBillingJob "1" ..> "1..*" AbstractBillingRunStep : en orden
    AbstractBillingRunStep ..> BillingRun
    BillingRun "1" *-- "0..*" BillingRunItem
    MonthlyInvoiceIssuanceJob ..> MonthlyInvoiceRun : crea
    MonthlyInvoiceRun "1" *-- "0..*" MonthlyInvoiceRunItem
    MonthlyInvoiceRunItem "1" *-- "0..*" MonthlyInvoiceRunItemAttempt
    MonthlyInvoiceIssuanceJob ..> MonthlyInvoiceRunItemProcessor
    FailedInvoiceRetryJob ..> MonthlyInvoiceRunItemProcessor : mismo camino
    MonthlyInvoiceRunItemProcessor ..> InvoiceIssuingService
    AbstractBillingRunStep ..> MonthlySimpleLateFeeCalculator
    AbstractBillingRunStep ..> EnrollmentPaymentStatusStateMachine
```

### 4.13 `Price` y `PriceVersion` — el precio versionado (D-214, D-215)

Gabriel, 7 de octubre de 2026: "el precio es un objeto diferente, y necesita un tratamiento especial porque tiene que estar versionado y tiene que permitir cambiarse". Por eso el precio no es un ámbito más de la configuración versionada: es un **agregado propio** (subpaquete `billing.pricing`).

- **`Price`** (raíz): una oferta (carrera **o** curso) + un concepto (`FeeType`), con la moneda de la oferta (D-097). Es el "tema" de las propuestas de precio (D-211): la cuota y la matrícula de la misma carrera son dos precios y se proponen por separado.
- **`PriceVersion`**: monto (`NonNegativeMoney`), vigente desde, propuesto por, aprobado por, motivo; **inmutable** (un cambio de precio es siempre una versión nueva). Estados: propuesta → aprobada/programada → vigente → reemplazada, más rechazada, retirada, vencida sin decisión (D-180) y cancelada antes de regir (D-115). La máquina usa la `StateTransitionTable` compartida (6, 7).
- **Resolución por fecha:** el precio en una fecha es la versión aprobada con mayor "vigente desde" ≤ esa fecha (la emisión usa la `pricing_date` de la corrida, P14/D-161). Sin versión vigente, ese concepto no se factura (`NO_EFFECTIVE_PRICE`).
- **Circuito:** el administrativo propone (un `AuthorizationRequest`, una propuesta abierta por precio, D-116) y el director aprueba; el director publica directo (D-095). Inicio nunca pasado (D-111), aumentos programados (D-119).
- **Primera versión (D-215):** al crear una carrera o un curso, si lo crea el director la versión 1 queda vigente; si lo crea el administrativo, queda como propuesta y ese concepto no se puede facturar hasta que el director la apruebe.
- **Factura:** cada renglón guarda `price_version_id` (D-035); lo emitido no se recalcula (D-036).
- **Relación con lo de hoy:** `PriceRevision` (tabla `price_revision`) **se reemplaza migrando la misma tabla** a `price_version` (renombre + estado y auditoría) y se crea `price`. Así los renglones ya emitidos siguen apuntando a las mismas filas sin reescribir nada. Detalle en [[Fase V2-06 - Configuración versionada]] (V2-06b y V2-06c).

---

## 5. Diagnóstico: huecos del modelo actual por causa raíz

Resumen de la primera versión (con escenarios completos en `03-modelo-actual.md`). Cada causa queda cerrada por una pieza del modelo v2.

| Causa | Huecos (G = `03-modelo-actual.md`, R = auditoría) | Escenario de falla | Lo cierra |
|---|---|---|---|
| C1 Estado que mezcla documento y cobro, escrito desde varios flujos | G3, G8, R26 | Factura de 1.000 con 600 pagados y descuento de 50%: saldo −100, queda `PENDING` para siempre, recibe recargo y suspende al alumno | dos estados con máquina, CHECKs y chequeo nocturno (4.3) |
| C2 Factura emitida mutable | R25, G4 bis, G5-A | Checkout de MP por 10.000; el barrido agrega 1.000 de recargo; MP aprueba 10.000 y queda parcial y vencida con el alumno viendo "pago aprobado" | renglones inmutables; recargo como nota de débito (4.3, 4.10) |
| C3 Pago sin ciclo de vida | G2, G4, G5-B, G7 | La factura se anula antes de que MP cobre; el webhook lanza excepción, MP reintenta hasta agotarse y el cobro no se registra nunca | `Payment` con máquina, puerto de pasarelas, sobrante a saldo a favor (4.4) |
| C4 Sin imputación única ni cuenta del alumno | G1, G9, sección 1 de `03` | Cuota de 10.000 con 6.000 pagados, baja: factura `CANCELLED` con 6.000 imputados y sin nota | cuenta corriente con movimientos (`StudentCurrentAccount`, `CurrentAccountEntry`), `PaymentAllocation` de facturas completas, `CreditNote` (4.2, 4.5, 4.6); con G12 la baja ya no cancela nada |
| C5 Descuentos sin modelo | G8, G12, R32, R33 | Segunda beca revienta por unicidad; beca retroactiva calculada sobre la base bruta | `DiscountDefinition`, `StudentDiscount`, `InvoiceDiscount` (4.8) |
| C6 Cobranza sin unidad coherente | G6, R29 | Curso con 3 cuotas vencidas: baja del curso, la deuda sigue bloqueando cualquier inscripción y la carrera sigue sin restricción | estado por inscripción + regla por alumno; con G12 la deuda del curso **sigue** y bloquea la reinscripción a propósito, y la carrera solo se bloquea para inscripciones nuevas si la regla P2 está activa (4.11) |
| C7 Proceso recurrente sin registro por alumno ni orden | G11, crons 03:00/03:01/04:00, `BatchExecutionLog` con `errors` de texto | El barrido de mora tarda 2 min; el de cobranza corre antes de que termine y la emisión de las 04:00 le emite la cuota a alguien que debía quedar suspendido | `NightlyBillingJob` con pasos ordenados y `BillingRunItem` (9) |
| C8 Configuración editable en el lugar | R5–R8, R36 | Cambio de 2 a 1 matrículas con la 2.ª ya emitida | 18.14 conservada y ampliada (V2-06) |

---

## 6. Máquinas de estado

Todas como tabla de transiciones en una clase `XxxStateMachine` invocada solo desde el agregado; cada transición escribe historial; una transición fuera de la tabla lanza una excepción 409 con estado y evento.

### 6.1 Documento: `InvoiceDocumentStatus`

```mermaid
stateDiagram-v2
    [*] --> DRAFT: createDraftInvoice
    DRAFT --> ISSUED: issueInvoice (modo DIRECT o aprobación en lote)
    DRAFT --> AWAITING_PAYMENT: submitDraftForPayment (pago anual)
    DRAFT --> DISCARDED: discardDraftInvoice
    AWAITING_PAYMENT --> ISSUED: issueInvoice (pago iniciado en plazo y aprobado por el total)
    AWAITING_PAYMENT --> DISCARDED: discardDraftInvoice (plazo vencido sin pago iniciado, pago rechazado o desiste)
    DISCARDED --> [*]
```

| Desde | Evento (método) | Hacia | Guardas (Policies) | Efectos |
|---|---|---|---|---|
| — | `createDraftInvoice` | DRAFT | `InvoiceIssuingPolicySet` (motivo y tipo de cargo, slot de matrícula, moneda) | — |
| DRAFT | `addChargeLineToDraft`, `addDiscountToDraftLine` | DRAFT | `ChargeKeyNotAlreadyUsedPolicy`, `DiscountNotGreaterThanLineAmountPolicy` | — |
| DRAFT | `issueInvoice` | ISSUED | `DueDateNotBeforeIssueDatePolicy`, `InvoiceTotalNotNegativePolicy`, aprobador con rol en modo `REVIEW` | número, fecha, snapshot, `paymentStatus` inicial, **débito `INVOICE_ISSUED` en la cuenta corriente**, imputación si hay crédito que la cubra (G8), `InvoiceIssuedEvent` |
| DRAFT | `submitDraftForPayment` | AWAITING_PAYMENT | origen `ANNUAL_UPFRONT_PAYMENT`, plazo > ahora, `ScholarshipHolderCannotChooseAnnualUpfrontPolicy` (G4) | `payment_deadline`; sin movimiento de cuenta |
| AWAITING_PAYMENT | `issueInvoice` | ISSUED | pago **iniciado** con `paid_on ≤ payment_deadline` (G6) y aprobado por el total, aunque la aprobación llegue después del plazo | ídem `ISSUED` + crédito del pago + imputación + plan anual confirmado |
| AWAITING_PAYMENT | `discardDraftInvoice` | DISCARDED | plazo vencido **sin** pago iniciado, o el pago/comprobante iniciado se **rechazó** (G6) | libera `charge_key`; plan anual descartado, vuelve a mensual |
| DRAFT, AWAITING_PAYMENT | `discardDraftInvoice` | DISCARDED | motivo | libera `charge_key`; descuentos no consumidos (se devuelve la cuota consumida al borrador) |
| ISSUED | cualquier cambio de renglones, descuentos, fechas | — | **inválido** | 409 `ISSUED_INVOICE_CANNOT_BE_MODIFIED` |

### 6.2 Cobro: `InvoicePaymentStatus` (persistido, C1, G1, G7, G10, G13)

Sin `PARTIALLY_PAID` (G10): la factura pasa de impaga a `PAID` en un solo evento, cuando el crédito de la cuenta cubre su saldo completo.

```mermaid
stateDiagram-v2
    [*] --> PENDING: issueInvoice (total mayor a 0)
    [*] --> PAID: issueInvoice (total 0 por beca 100%)
    PENDING --> PAYMENT_UNDER_REVIEW: markPaymentUnderReview (comprobante antes del vencimiento que la cubre)
    PAYMENT_UNDER_REVIEW --> PAID: allocateFullInvoicePayment (comprobante aprobado)
    PAYMENT_UNDER_REVIEW --> PENDING: releasePaymentReview (rechazado, todavía no venció)
    PAYMENT_UNDER_REVIEW --> OVERDUE: releasePaymentReview (rechazado, venció con la fecha original)
    PENDING --> PAID: allocateFullInvoicePayment
    OVERDUE --> PAID: allocateFullInvoicePayment
    PENDING --> OVERDUE: markInvoiceAsOverdue
    PAID --> PENDING: reversePaymentAllocation (no vencida)
    PAID --> OVERDUE: reversePaymentAllocation (vencida)
    PENDING --> CANCELLED: applyCreditNote total (FullCreditNoteApplied)
    OVERDUE --> CANCELLED: applyCreditNote total (FullCreditNoteApplied)
    PENDING --> PAID: applyCreditNote que la deja en 0 (beca retroactiva, I3)
    OVERDUE --> PAID: applyCreditNote que la deja en 0 (beca retroactiva, I3)
    CANCELLED --> [*]
```

| Desde | Evento | Hacia | Guarda | Efectos |
|---|---|---|---|---|
| — | `issueInvoice` | PENDING / PAID | total > 0 / total = 0 por descuento (H8/D-150, `ZeroTotalInvoiceIsPaidPolicy`) | historial; débito en la cuenta (y nada que imputar si es 0) |
| PENDING | `markPaymentUnderReview` | PAYMENT_UNDER_REVIEW | comprobante subido **hasta el `dueDate` inclusive**, transferencia con fecha ≤ `dueDate`, factura **elegida** por el alumno en orden desde la más vencida (`ReceiptUploadedByDueDatePolicy`, `ReceiptCoversOldestInvoicesFirstPolicy`, H11, H12) | historial; el paso nocturno no la marca vencida ni le emite recargo (G7) |
| PAYMENT_UNDER_REVIEW | `releasePaymentReview` (comprobante rechazado) | PENDING / OVERDUE | `businessDate ≤ dueDate + gracia` / `>` | si pasa a OVERDUE: `InvoiceMarkedAsOverdueEvent` con el vencimiento **original** y recargos de los meses transcurridos (G7) |
| PENDING, PAYMENT_UNDER_REVIEW, OVERDUE | `allocateFullInvoicePayment` | PAID | `FullInvoicePaymentOnlyPolicy` (`monto = outstanding`), misma cuenta, crédito sin imputar ≥ outstanding | `InvoicePaidEvent`; recálculo del estado de pago de la inscripción; si `effective_date` es anterior a recargos ya emitidos, se cancelan por nota (P17) |
| PENDING | `markInvoiceAsOverdue` (proceso nocturno) | OVERDUE | `outstanding > 0` y `businessDate > dueDate + gracia` (`InvoiceIsPastDueDatePolicy`); **nunca desde PAYMENT_UNDER_REVIEW** | `InvoiceMarkedAsOverdueEvent` → recargo del mes 1, aviso al alumno |
| PAID | `reversePaymentAllocation` (contracargo, devolución, aprobación revocada) | PENDING / OVERDUE según vencimiento original | la imputación es de esta factura y no fue revertida | `InvoicePaymentReversedEvent` |
| PENDING, OVERDUE | `applyCreditNote` por el **total impago** con motivo `CANCELLATION`, `BILLING_ERROR`, `LATE_FEE_ANNULMENT` | CANCELLED | `CancellationByFullCreditNotePolicy` (la nota cubre todo el `outstanding`), `CreditNoteApprovedByDirectorPolicy`, `NoPendingPaymentOnInvoicePolicy` | historial con el evento `FullCreditNoteApplied` (G1); la factura no se edita |
| PENDING, OVERDUE | `applyCreditNote` no de cancelación (beca retroactiva) que deja `outstanding = 0` | PAID | `CreditNoteApprovedByDirectorPolicy` | historial con el motivo de la nota (I3/D-167) |
| PENDING, OVERDUE | `applyCreditNote` parcial (beca retroactiva parcial, recargo anulado en parte) | igual | `CreditNoteDistributionPolicy` | baja `outstanding`; el resto se paga completo |
| PAID | `applyCreditNote` | PAID | `crédito libre ≤ paid` | crédito en la cuenta (saldo a favor o devolución) |
| cualquiera | baja de la inscripción (voluntaria o por mora) | **sin cambio** | — | la deuda queda viva (G12) |
| CANCELLED | cualquiera | — | **terminal** | 409 `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` |

### 6.3 Pago: `PaymentStatus`

```mermaid
stateDiagram-v2
    [*] --> PENDING: createPendingOnlinePayment / createPendingBankTransferPayment
    [*] --> APPROVED: registerApprovedCashPayment
    PENDING --> AUTHORIZED: authorizePaymentHold (si la pasarela lo soporta)
    AUTHORIZED --> APPROVED: approvePayment (captura)
    AUTHORIZED --> CANCELLED: cancelPendingPayment
    PENDING --> APPROVED: approvePayment
    PENDING --> REJECTED: rejectPayment
    PENDING --> CANCELLED: cancelPendingPayment (incluye vencido sin novedad)
    APPROVED --> APPROVED: registerPartialRefund
    APPROVED --> REFUNDED: registerFullRefund
    APPROVED --> CHARGED_BACK: registerChargeback
    CHARGED_BACK --> APPROVED: reverseChargeback
    APPROVED --> REJECTED: revokeBankTransferApproval (solo pasarela manual)
    REJECTED --> [*]
    CANCELLED --> [*]
    REFUNDED --> [*]
```

| Desde | Evento | Hacia | Guardas | Efecto sobre facturas |
|---|---|---|---|---|
| — | `createPendingOnlinePayment` | PENDING | cuenta activa, facturas emitidas de la cuenta, completas y en orden más vencida primero con monto = Σ sus `outstanding` (`CheckoutFollowsOldestOverdueOrderPolicy`, D-138), `PaymentGatewayCapabilityPolicy`, `OnlyOnePendingOnlinePaymentPerInvoicePolicy` | ninguno; si hay un pago anual esperando, cuenta como pago iniciado (G6) |
| — | `createPendingBankTransferPayment` | PENDING | `BankTransferReceiptDetailsRequiredPolicy`, `DuplicateBankTransferPolicy` | `markPaymentUnderReview` en las facturas `PENDING` no vencidas que el monto declarado cubre completas (G7); cuenta como pago iniciado del pago anual (G6) |
| — | `registerApprovedCashPayment` | APPROVED | rol de personal | crédito `PAYMENT_RECEIVED` en la cuenta; imputación de facturas completas, más vencida primero; lo que no cubre una completa queda en la cuenta (D-139) |
| PENDING, AUTHORIZED | `approvePayment(montoVerificado, paidOn)` | APPROVED | monto > 0, moneda, `paidOn ≤ hoy`, revisor con rol si es manual | crédito en la cuenta; si hay un documento de pago anual esperando y el pago es el suyo, emisión (G6); imputación de facturas completas; cancelación por nota de recargos posteriores a `paidOn` (P17) |
| PENDING | `rejectPayment` / `cancelPendingPayment` | REJECTED / CANCELLED | motivo | sin movimiento de cuenta; `releasePaymentReview` de las facturas en revisión (vencen con la fecha original y reciben recargo, G7); si era el pago del pago anual, se descarta el documento (G6) |
| APPROVED | `registerPartialRefund` / `registerFullRefund` | APPROVED / REFUNDED | monto ≤ disponible; por pasarela solo si la capacidad lo permite | débito compensatorio en la cuenta; si el crédito sin imputar queda negativo, reversión de imputaciones de la más nueva a la más vieja |
| APPROVED | `registerChargeback` | CHARGED_BACK | — | débito `PAYMENT_REVERSED` que compensa el crédito original; reversión de imputaciones si hace falta; `PaymentChargedBackEvent` → recálculo del estado de pago de la inscripción |
| CHARGED_BACK | `reverseChargeback` | APPROVED | la pasarela informó que se recuperó | crédito nuevo en la cuenta y reimputación a la más vencida |
| APPROVED | `revokeBankTransferApproval` | REJECTED | pasarela manual, motivo, rol | débito compensatorio y reversión de imputaciones (comprobante aprobado por error, P9) |

### 6.4 Estado de pago de la inscripción: `EnrollmentPaymentStatus`

```mermaid
stateDiagram-v2
    [*] --> UP_TO_DATE
    UP_TO_DATE --> OVERDUE: recalculateEnrollmentPaymentStatus (supera la gracia)
    UP_TO_DATE --> SUSPENDED: recalculateEnrollmentPaymentStatus (umbral de suspensión)
    OVERDUE --> SUSPENDED: recalculateEnrollmentPaymentStatus (umbral de suspensión)
    OVERDUE --> UP_TO_DATE: recalculateEnrollmentPaymentStatus (sin vencidas)
    SUSPENDED --> UP_TO_DATE: liftSuspensionAfterDebtPaid
    SUSPENDED --> WITHDRAWN_FOR_NONPAYMENT: withdrawSuspendedEnrollmentAtTermEnd
    WITHDRAWN_FOR_NONPAYMENT --> [*]
```

| Desde | Evento | Hacia | Guarda (con `LatePaymentSettings` vigente) | Efecto |
|---|---|---|---|---|
| UP_TO_DATE | `recalculateEnrollmentPaymentStatus` | OVERDUE | `GracePeriodExceededPolicy` | historial |
| UP_TO_DATE, OVERDUE | ídem | SUSPENDED | `SuspensionThresholdReachedPolicy` (días o cantidad de facturas vencidas) | congela la emisión; guarda la deuda al suspender |
| OVERDUE | ídem o pago imputado | UP_TO_DATE | 0 facturas vencidas | — |
| SUSPENDED | `liftSuspensionAfterDebtPaid` | UP_TO_DATE | `SuspensionDebtFullyPaidPolicy` (pagó lo que debía al suspenderse) | `SuspensionLiftedEvent` una vez |
| SUSPENDED | `withdrawSuspendedEnrollmentAtTermEnd` | WITHDRAWN_FOR_NONPAYMENT | terminó el ciclo en que se suspendió (`withdrawSuspendedAtTermEnd`) | baja académica; **la deuda queda viva** (sin nota ni condonación, G12) |
| no terminal | pago revertido | recalcula | mismas guardas | puede volver a OVERDUE o SUSPENDED |
| WITHDRAWN_FOR_NONPAYMENT | cualquiera | — | **terminal** para esta inscripción; la reinscripción o reactivación crea una inscripción nueva y exige pagar la deuda (`OutstandingDebtBlocksReenrollmentPolicy`, G12) | 409 |

Hechos de entrada (`EnrollmentPaymentStatusFacts`): facturas de la inscripción en `OVERDUE`, **sin** notas de débito de recargo (P4). Las que están en `PAYMENT_UNDER_REVIEW` no cuentan porque no están vencidas (G7). No mira el saldo de la cuenta (H2). La única baja por mora es `withdrawSuspendedEnrollmentAtTermEnd` (H4); ninguna cancela deuda.

### 6.5 Corridas: `MonthlyInvoiceRun` / `MonthlyInvoiceRunItem` y `BillingRun`

Corrida mensual:

```mermaid
stateDiagram-v2
    [*] --> PENDING
    PENDING --> RUNNING: startMonthlyInvoiceRun
    PENDING --> FAILED: failMonthlyInvoiceRun (el proceso nocturno de hoy no terminó)
    RUNNING --> COMPLETED: completeMonthlyInvoiceRun (ningún ítem FAILED)
    RUNNING --> COMPLETED_WITH_FAILURES: completeMonthlyInvoiceRun (algún ítem FAILED)
    RUNNING --> AWAITING_REVIEW: completeMonthlyInvoiceRun (modo REVIEW)
    AWAITING_REVIEW --> COMPLETED: aprobación o descarte de todos los borradores
    COMPLETED_WITH_FAILURES --> COMPLETED: todos los fallidos resueltos por reintento
    RUNNING --> FAILED: failMonthlyInvoiceRun (error de la corrida, no de un alumno)
    COMPLETED --> [*]
    FAILED --> [*]
```

Ítem de la corrida mensual (resultado explícito por inscripción):

```mermaid
stateDiagram-v2
    [*] --> PENDING
    PENDING --> ISSUED: recordInvoicesIssued
    PENDING --> NOT_APPLICABLE: recordNotApplicable (código)
    PENDING --> ALREADY_ISSUED: recordAlreadyIssued
    PENDING --> FAILED: recordIssuanceFailure (next_retry_at)
    FAILED --> ISSUED: reintento (job o botón)
    FAILED --> ALREADY_ISSUED: reintento, otro camino ya lo emitió
    FAILED --> NOT_APPLICABLE: reintento, el plan ya no emite
    FAILED --> FAILED: reintento fallido (intentos menores al tope)
    FAILED --> RETRIES_EXHAUSTED: recordRetriesExhausted (alerta al personal)
    RETRIES_EXHAUSTED --> ISSUED: reintento manual
    RETRIES_EXHAUSTED --> ALREADY_ISSUED: reintento manual
    RETRIES_EXHAUSTED --> RETRIES_EXHAUSTED: reintento manual fallido
    ISSUED --> [*]
    NOT_APPLICABLE --> [*]
    ALREADY_ISSUED --> [*]
```

Corrida nocturna (`BillingRun`, un paso): `PENDING → RUNNING → COMPLETED | COMPLETED_WITH_ERRORS | FAILED`; ítem `PENDING → DONE | SKIPPED | FAILED`. Sin reintento automático: el paso es diario e idempotente, así que lo fallido se reprocesa la noche siguiente y queda alertado.

---

## 7. Errores y validaciones: dónde están

Tabla de errores en la sección 11 y tabla de validaciones en la sección 12. Los flujos de la sección 8 nombran las reglas y los códigos que usan.

---

## 8. Flujos clave

### 8.1 Mercado Pago aprobado (pago de varias facturas)

```mermaid
sequenceDiagram
    participant A as Alumno
    participant UC as StartOnlinePaymentCheckoutUseCase
    participant ALLOC as OldestOverdueFirstAllocationStrategy
    participant GW as MercadoPagoPaymentGateway
    participant MP as Mercado Pago
    participant WH as ProcessPaymentGatewayNotificationUseCase
    participant P as Payment
    participant I as Invoice
    A->>UC: POST /me/payments/online-checkouts {facturas elegidas, Idempotency-Key}
    UC->>UC: lock StudentCurrentAccount, PaymentGatewayCapabilityPolicy
    UC->>UC: CheckoutFollowsOldestOverdueOrderPolicy (completas, más vencida primero)
    UC->>UC: monto = suma exacta de sus saldos (sin pago parcial)
    UC->>P: createPendingOnlinePayment + PaymentCheckoutItem
    UC->>GW: createOnlineCheckout(paymentId, ítems)
    GW->>MP: preferencia (external_reference = paymentId)
    MP-->>A: checkout
    MP->>WH: webhook (vía PaymentGatewayWebhookController)
    WH->>GW: parseAndVerifyWebhookNotification + fetchPaymentFromGateway
    GW-->>WH: GatewayPaymentSnapshot(APPROVED, raw approved/accredited)
    WH->>WH: registra evento único (gateway, id, raw status), si existe responde 200 y termina
    WH->>P: approvePayment(monto, fecha de aprobación)
    WH->>WH: StudentCurrentAccount.recordPaymentReceivedCredit (crédito, saldo corrido)
    WH->>ALLOC: planFullInvoiceAllocations(crédito sin imputar, facturas abiertas)
    ALLOC->>I: allocateFullInvoicePayment por factura completa, más vencida primero
    I->>I: InvoicePaymentStatusStateMachine (PENDING u OVERDUE a PAID)
    Note over WH,I: Lo que no cubre una factura completa queda como crédito en la cuenta
    WH-->>MP: 200
```

### 8.2 Mercado Pago rechazado

```mermaid
sequenceDiagram
    participant MP as Mercado Pago
    participant CTRL as PaymentGatewayWebhookController
    participant WH as ProcessPaymentGatewayNotificationUseCase
    participant GW as MercadoPagoPaymentGateway
    participant P as Payment
    MP->>CTRL: POST /payments/gateway-webhooks/mercado-pago
    CTRL->>WH: notificación cruda
    WH->>GW: parseAndVerifyWebhookNotification
    alt firma inválida
        GW-->>CTRL: InvalidGatewaySignatureException (401)
    else firma válida
        WH->>GW: fetchPaymentFromGateway(id)
        GW-->>WH: snapshot REJECTED, raw rejected / cc_rejected_insufficient_amount
        WH->>WH: evento único, lock StudentCurrentAccount
        WH->>P: rejectPayment(motivo traducido, SYSTEM)
        P->>P: PENDING a REJECTED, PaymentStatusChange con estado crudo
        WH->>WH: Outbox PaymentRejectedEvent (aviso al alumno)
        WH-->>CTRL: 200
    end
    Note over WH,P: Las facturas no cambian. Los PaymentCheckoutItem quedan como historia.
```

### 8.3 Contracargo

```mermaid
sequenceDiagram
    participant MP as Mercado Pago
    participant WH as ProcessPaymentGatewayNotificationUseCase
    participant P as Payment
    participant AS as PaymentAllocationService
    participant I as Invoice
    participant ST as EnrollmentPaymentStatusStateMachine
    MP->>WH: webhook charged_back (firma verificada, evento único)
    WH->>WH: lock StudentCurrentAccount
    WH->>P: registerChargeback(monto)
    P->>P: APPROVED a CHARGED_BACK, Chargeback + PaymentStatusChange
    WH->>AS: reverseAllocationsOfChargedBackPayment(payment)
    loop por cada imputación del pago, la más nueva primero
        AS->>I: reversePaymentAllocation(imputación, contracargo)
        I->>I: fila de reversión, PAID a PENDING u OVERDUE según vencimiento
    end
    WH->>ST: recalculateEnrollmentPaymentStatus
    ST-->>WH: UP_TO_DATE a OVERDUE o SUSPENDED según umbrales
    WH->>WH: Outbox PaymentChargedBackEvent (alerta a administración)
    WH-->>MP: 200
```

Si después la pasarela informa que el contracargo se revirtió, `reverseChargeback` vuelve el pago a `APPROVED` y lo reimputa.

### 8.4 Transferencia con comprobante y aprobación (P7, P17)

```mermaid
sequenceDiagram
    participant A as Alumno
    participant SUB as SubmitBankTransferReceiptUseCase
    participant P as Payment
    participant AD as Administrativo
    participant APR as ApproveBankTransferPaymentUseCase
    participant AS as PaymentAllocationService
    participant LF as LateFeeAnnulmentService
    A->>SUB: archivo + monto + fecha + nro de operación + Idempotency-Key
    SUB->>SUB: BankTransferReceiptDetailsRequiredPolicy, DuplicateBankTransferPolicy
    SUB->>P: createPendingBankTransferPayment (gateway MANUAL)
    SUB->>SUB: markPaymentUnderReview en las facturas no vencidas que cubre completas (G7)
    Note over SUB,P: Cuenta sin cambios. Esas facturas no vencen ni reciben recargo mientras se revisa.
    AD->>APR: aprobar con monto y fecha verificados en el banco
    APR->>APR: lock StudentCurrentAccount
    APR->>P: approvePayment(montoVerificado, fechaTransferencia, revisor)
    APR->>APR: recordPaymentReceivedCredit(montoVerificado)
    APR->>AS: allocateAccountCreditToOldestInvoices
    Note over AS: solo facturas completas, más vencida primero; si el monto no cubre una completa queda como crédito en la cuenta (D-139)
    APR->>LF: annulLateFeesIssuedAfterPaymentDate(cuenta, fechaTransferencia)
    LF->>LF: nota de crédito LATE_FEE_ANNULMENT por cada recargo de un mes posterior al pago
    APR-->>A: aviso (Outbox)
```

Rechazo: `RejectBankTransferPaymentUseCase` con motivo obligatorio → `rejectPayment` → `releasePaymentReview` de las facturas en revisión (vencen con la fecha original y reciben recargo, G7). Aprobado por error: `RevokeBankTransferApprovalUseCase` → `revokeBankTransferApproval` y reversión de imputaciones.

### 8.5 Dinero que no alcanza para una factura completa y sobrepago (G10, D-139)

1. **No alcanza:** cuota de 80.000, el banco muestra 30.000 → `approvePayment(30.000)` → crédito de 30.000 en la cuenta (saldo −50.000), **ninguna imputación**: la cuota sigue `PENDING` (u `OVERDUE`) con su saldo completo de 80.000. Cuando entran otros 50.000, el crédito sin imputar llega a 80.000 y se imputa la cuota completa → `PAID`. Alternativa del administrativo: rechazar el comprobante.
2. **Sobrepago:** cuota de 80.000, entraron 85.000 → crédito de 85.000, imputación de la cuota completa y +5.000 de saldo a favor en la cuenta, que se aplica a la más vencida o a la próxima emitida (G8).
3. **Varias facturas:** marzo 80.000 (con su nota de recargo de 4.000) y abril 80.000; entra 82.000 → se imputa marzo completa; la nota de 4.000 no se cubre completa y la imputación se detiene ahí; quedan 2.000 de crédito (D-140).

### 8.6 Baja voluntaria (G11, G12)

Baja el 15/5/2027. Caso A: alumno mensual con mayo emitido e impago. Caso B: alumno con pago anual (factura anual `PAID`).

```mermaid
sequenceDiagram
    participant UC as WithdrawFromProgramUseCase
    participant CALC as FuturePaidMonthsWithdrawalCreditCalculator
    participant CN as CreditNote
    participant I as Invoice
    participant CA as StudentCurrentAccount
    UC->>UC: lock StudentCurrentAccount + inscripción
    UC->>CALC: calculateWithdrawalCredit(facturas de la inscripción, 15/5)
    alt Caso A, mensual con mayo impago
        CALC-->>UC: sin crédito (el mes en curso no se acredita y no hay meses posteriores pagos)
        Note over UC,I: Mayo sigue PENDING u OVERDUE. La deuda no se cancela (G12) y bloquea la reinscripción.
    else Caso B, pago anual pagado
        CALC-->>UC: renglones junio a diciembre (mayo no se acredita)
        UC->>CN: issueCreditNoteForInvoice(WITHDRAWAL, renglones 2027-06 a 2027-12)
        CN->>CA: recordCreditNoteIssuedCredit (crédito, saldo a favor)
        UC->>I: applyCreditNote (la factura anual sigue PAID)
        Note over UC,CA: Destino del crédito, devolución o saldo a favor: contradicción 3 del registro
    end
```

### 8.7 Emisión con descuentos (beca 100% + promoción)

```mermaid
sequenceDiagram
    participant ST as MonthlyInvoiceRunItemProcessor
    participant IS as InvoiceIssuingService
    participant PS as InvoiceIssuingPolicySet
    participant DC as InvoiceDiscountCalculator
    participant I as Invoice
    participant SD as StudentDiscount beca
    ST->>IS: issueInvoiceInNewTransaction(cuota 2027-04)
    IS->>IS: lock StudentCurrentAccount + inscripción
    IS->>PS: evaluateRulesUntilFirstViolation
    PS-->>IS: permitido
    IS->>I: createDraftInvoice + addChargeLineToDraft(80.000, PE:12:MONTHLY_INSTALLMENT:2027-04)
    IS->>DC: selectBestDiscountForInvoiceLine(renglón, candidatos de tipo MONTHLY_INSTALLMENT: [beca 100% 3 cuotas, promo 30% 2 cuotas])
    DC->>DC: beca = 80.000, promo = 24.000, gana la beca (P11)
    DC-->>IS: beca, 80.000
    IS->>SD: consumeNextDiscountInstallment (cuota 1 de 3)
    IS->>I: addDiscountToDraftLine(renglón, beca, base 80.000, descuento 80.000, 1 de 3)
    Note over IS,I: La promo no consume: sigue 0 de 2 (P12)
    IS->>I: issueInvoice (DIRECT) o queda DRAFT (REVIEW)
    I->>I: total 0, paymentStatus PAID automático (H8)
```

### 8.8 Mes con matrícula + cuota de carrera + cuota de curso

1. Emisión mensual del 1 de febrero: `ProgramMonthlyInvoicePlanner` emite la matrícula (`PE:12:ENROLLMENT_FEE:T45:S1`, vence al cierre de la ventana); `CourseMonthlyInvoicePlanner`, la cuota del curso si se dicta en febrero.
2. Emisión mensual del 1 de marzo: cuota de carrera (`PE:12:MONTHLY_INSTALLMENT:2027-03`, vence a 10 días) y de curso (`CE:7:MONTHLY_INSTALLMENT:2027-03`).
3. Son facturas distintas (P1), y cada una es un débito en la misma cuenta corriente (G14). El extracto las muestra juntas; un solo pago por el total exacto las cubre; la imputación va a la más vencida primero y por factura completa (P19, G10), así que si el pago no alcanza queda impaga la más nueva (y el resto como crédito), y solo esa inscripción puede entrar en mora.

### 8.9 Pago anual a demanda (P13, G4, G5, G6)

```mermaid
sequenceDiagram
    participant A as Alumno
    participant UC as RequestAnnualUpfrontPaymentUseCase
    participant I as Invoice anual
    participant DC as InvoiceDiscountCalculator
    participant P as Payment
    participant J as NightlyBillingJob
    A->>UC: elegir pago anual (2/3/2027 10:00)
    UC->>UC: lock StudentCurrentAccount + inscripción
    UC->>UC: ScholarshipHolderCannotChooseAnnualUpfrontPolicy (G4), OnlyOneAnnualUpfrontRequestPolicy
    UC->>I: createDraftInvoice(ANNUAL_UPFRONT) + 10 renglones 2027-03 a 2027-12, sin matrícula (G5)
    UC->>DC: selectBestDiscountForInvoiceLine (solo descuentos de tipo ANNUAL_UPFRONT)
    UC->>I: submitDraftForPayment(4/3/2027 10:00)
    UC-->>A: checkout por el total o comprobante de transferencia
    alt pago iniciado antes del plazo (pasarela o comprobante, por fecha del pago)
        A->>P: createPendingOnlinePayment o createPendingBankTransferPayment
        Note over I,P: el documento espera la aprobación aunque pase el plazo (G6)
        alt aprobado por el total
            P->>I: issueInvoice (débito en la cuenta) + crédito del pago + allocateFullInvoicePayment
            UC->>UC: PaymentPlanSelection ANNUAL_UPFRONT confirmado
        else rechazado
            P->>I: discardDraftInvoice(pago rechazado), libera charge_key
            UC->>UC: plan anual descartado, vuelve a mensual
        end
    else ningún pago iniciado al vencer el plazo
        J->>I: discardDraftInvoice(plazo vencido), libera charge_key
        J->>UC: plan anual descartado, sigue mensual
    end
```

### 8.10 Recargo mensual y anulación (P4, P17)

1. Cuota de marzo 80.000, vence 12/3, gracia 5. El 18/3 `OVERDUE_INVOICE_DETECTION` la marca `OVERDUE`; `LATE_FEE_CALCULATION` emite la nota de débito `LATE_FEE:102:2027-03` por 4.000 (5%).
2. El 18/4, sin pago: segunda nota `LATE_FEE:102:2027-04` por 4.000 (simple, sobre el capital). Así hasta el tope configurado.
3. El 20/4 el administrativo aprueba una transferencia verificada del 10/3 por 80.000 (comprobante subido después del vencimiento, así que la cuota estuvo `OVERDUE`): la cuota pasa a `PAID` y las dos notas se cancelan con nota de crédito `LATE_FEE_ANNULMENT` por su total (`CANCELLED`, G1). Si el comprobante se hubiera subido el 9/3, la cuota habría quedado en `PAYMENT_UNDER_REVIEW` y no habría habido recargos (G7, 8.14).
4. El recargo es 5% del **monto original** de la cuota (80.000), no del saldo (G9).

### 8.11 Aumento de precio a mitad de la ventana (P14)

1. Nuevo precio con vigencia 3/3. La corrida del 1/3 fija `pricing_date = 1/3`: quienes se emiten ese día pagan el precio anterior.
2. El reintento de fallidos del 4/3 hereda `pricing_date = 1/3` de la corrida original: todos los alumnos de esa corrida pagan lo mismo.
3. Un alta tardía del 4/3 no es parte de la corrida: usa su propia fecha (precio nuevo), como decidió Gabriel para altas tardías. Cada renglón guarda su `price_version_id` (D-214).

### 8.12 Beca retroactiva (P21)

1. Beca 50% otorgada el 20/3 con vigencia desde marzo; la cuota de marzo ya está emitida sin descuento.
2. `GrantScholarshipToProgramEnrollmentService` calcula con `InvoiceDiscountCalculator` el descuento que tendría el renglón (si supera al que ya tiene, por P11 solo la diferencia).
3. Emite nota `RETROACTIVE_SCHOLARSHIP` por 40.000 (crédito en la cuenta): si la cuota estaba impaga, `offset` (queda 40.000 por pagar, que se pagan completos); si estaba paga, queda como saldo a favor en la cuenta. La beca consume la cuota 1 de N. Solo aplica a facturas del tipo de la beca (G3).

### 8.13 Cancelación de una factura emitida por nota de crédito total (G1)

```mermaid
sequenceDiagram
    participant AD as Director o Administrativo
    participant UC as CancelInvoiceByCreditNoteUseCase
    participant CN as CreditNote
    participant I as Invoice
    participant SM as InvoicePaymentStatusStateMachine
    participant CA as StudentCurrentAccount
    AD->>UC: cancelar factura 102 (motivo BILLING_ERROR)
    UC->>UC: lock StudentCurrentAccount, NoPendingPaymentOnInvoicePolicy
    UC->>CN: issueCreditNoteForInvoice(CANCELLATION o BILLING_ERROR, total impago 80.000, offset)
    CN->>CA: recordCreditNoteIssuedCredit(80.000)
    UC->>I: applyCreditNote(nota)
    I->>SM: FullCreditNoteApplied (outstanding llega a 0 sin pagos)
    SM-->>I: PENDING u OVERDUE a CANCELLED + InvoiceStatusChange
    Note over I: Renglones, total y fechas no cambian. No existe un cancel directo.
```

### 8.14 Comprobante presentado antes del vencimiento (G7)

1. Cuota de marzo 80.000, vence 10/3. El 9/3 el alumno sube un comprobante por 80.000 → `createPendingBankTransferPayment` → la cuota pasa a `PAYMENT_UNDER_REVIEW`.
2. El 15/3 corre el proceso nocturno: `OVERDUE_INVOICE_DETECTION` no la toca y `LATE_FEE_CALCULATION` no emite recargo.
3. **Aprobado** el 18/3 → crédito en la cuenta, imputación, `PAID` (pago a tiempo aunque se apruebe después: P17 solo cubre la demora de aprobación). **Rechazado** el 18/3 → `releasePaymentReview`: como ya pasó el 10/3, pasa a `OVERDUE` con vencimiento 10/3 y se emite el recargo del primer mes; los siguientes siguen el calendario normal desde el 10/3.
4. **Subido tarde** (H12/D-154): si el comprobante se sube el 11/3, aunque la transferencia sea del 9/3, la cuota vence el 10/3 y corre el recargo sin excepción; al aprobarlo, el recargo no se anula.
5. **Elección en orden** (H11/D-153): con febrero `OVERDUE`, el alumno no puede subir un comprobante eligiendo solo marzo; tiene que elegir febrero y marzo (febrero no se protege porque ya venció; marzo sí).

### 8.15 Reinscripción con deuda de una baja (G12)

1. Alumno suspendido en abril de 2027 que no paga; al cierre del cuatrimestre queda `WITHDRAWN_FOR_NONPAYMENT`. Sus cuotas siguen `OVERDUE` (sin nota ni condonación) y su cuenta corriente sigue en −160.000.
2. En febrero de 2028 pide reinscribirse → `OutstandingDebtBlocksReenrollmentPolicy` → 409 `OUTSTANDING_DEBT_BLOCKS_REENROLLMENT`.
3. Paga 160.000 → crédito, imputación de las dos cuotas completas, saldo 0 → la reinscripción pasa. No hay forma de evitar el pago: la condonación no existe (I1); solo una nota justificada (por ejemplo, un error de facturación) aprobada por el director baja la deuda.

### 8.16 Cuenta corriente: el ejemplo de Gabriel (G14)

| # | Hecho | Movimiento | Débito | Crédito | Saldo |
|---|---|---|---|---|---|
| 1 | se emite la cuota (550.000) | `INVOICE_ISSUED` | 550.000 | | −550.000 |
| 2 | vence y se emite el recargo (50.000) | `DEBIT_NOTE_ISSUED` | 50.000 | | −600.000 |
| 3 | se emite la matrícula (500.000) | `INVOICE_ISSUED` | 500.000 | | −1.100.000 |
| 4a | paga 1.100.000 | `PAYMENT_RECEIVED` | | 1.100.000 | 0 |
| 4b | (alternativa) transfiere 1.200.000 | `PAYMENT_RECEIVED` | | 1.200.000 | +100.000 a favor |

```mermaid
sequenceDiagram
    participant IS as InvoiceIssuingService
    participant J as NightlyBillingJob
    participant P as Payment
    participant CA as StudentCurrentAccount
    participant ST as CurrentAccountAllocationService
    participant I as Facturas
    IS->>CA: recordInvoiceIssuedDebit(cuota 550.000)
    Note over CA: saldo -550.000 (OWES)
    J->>I: markInvoiceAsOverdue(cuota)
    J->>CA: recordDebitNoteIssuedDebit(recargo 50.000)
    Note over CA: saldo -600.000
    IS->>CA: recordInvoiceIssuedDebit(matrícula 500.000)
    Note over CA: saldo -1.100.000
    P->>CA: recordPaymentReceivedCredit(1.100.000 o 1.200.000)
    Note over CA: saldo 0 (ZERO) o +100.000 (IN_FAVOR)
    CA->>ST: allocateAccountCreditToOldestInvoices
    ST->>I: allocateFullInvoicePayment cuota 550.000 (vence primero)
    ST->>I: allocateFullInvoicePayment recargo 50.000
    ST->>I: allocateFullInvoicePayment matrícula 500.000
    Note over ST,I: tres facturas PAID; con 1.200.000 quedan 100.000 de crédito sin imputar para la próxima (G8)
```

Si después llega un contracargo de ese pago, se agrega un débito `PAYMENT_REVERSED` por 1.100.000 que compensa el crédito (no se edita): el saldo vuelve a −1.100.000 y las tres imputaciones se revierten de la más nueva a la más vieja (4.5).

---

## 9. Procesos automáticos: proceso nocturno, emisión mensual y reintentos

Corrección de Gabriel: **la emisión mensual y el reintento de lo que falló son dos jobs separados**, y ninguno de los dos es parte del proceso nocturno de vencimientos y mora. Quedan tres jobs, cada uno con su registro:

| Job | Cuándo | Qué hace | Registro |
|---|---|---|---|
| `NightlyBillingJob` | todos los días 03:00 | consistencia de la cuenta corriente, vencimientos, recargos, estado de pago de las inscripciones, cierre de ciclo, imputación del crédito de la cuenta (orquestación ordenada) | `BillingRun` + `BillingRunItem` por paso |
| `MonthlyInvoiceIssuanceJob` | día 1, 04:00 (después del nocturno) | emite las facturas del mes a todos los alumnos candidatos | `MonthlyInvoiceRun` + `MonthlyInvoiceRunItem` por alumno |
| `FailedInvoiceRetryJob` | cada 30 minutos | reintenta **solo** los `MonthlyInvoiceRunItem` en `FAILED` cuyo próximo intento ya llegó | intentos en el mismo ítem (`MonthlyInvoiceRunItemAttempt`) |

Más `MissedBillingRunAlertJob` (06:00), que avisa si alguno de los dos primeros no corrió.

### 9.1 Proceso nocturno (`NightlyBillingJob`)

Un solo `@Scheduled` (03:00, ShedLock) `runNightlyBillingSteps()` que toma la fecha de negocio una vez (`America/Argentina/Buenos_Aires`, aunque cruce la medianoche: Lago documenta el bug de doble emisión por usar timestamps, `LAGO app/jobs/bill_subscription_job.rb:44-53`) y ejecuta los pasos en orden. Cada paso es un `AbstractBillingRunStep` (Template Method: selecciona sujetos, procesa cada uno en su transacción con el lock de su cuenta, registra un `BillingRunItem` con estado, motivo y error).

| # | Paso (`BillingRunStep`) | Clase | Qué hace | Por qué en este lugar |
|---|---|---|---|---|
| 1 | `CONSISTENCY_CHECK` | `InvoiceStatusConsistencyCheckStep` | recalcula importes y estado esperado de cada factura abierta y los compara con lo guardado (C1); controla duplicados de `charge_key`; **cuenta corriente (G14): saldo == Σ movimientos, saldo corrido coherente, Σ facturas impagas − crédito sin imputar == deuda reflejada, un débito por factura emitida y un crédito por pago aprobado** | una cuenta inconsistente queda fuera de los pasos siguientes (`SKIPPED/INCONSISTENT_ACCOUNT`) y se alerta; si el problema es global, el proceso se corta |
| 2 | `PAYMENT_GATEWAY_SYNC` | `PaymentGatewaySyncStep` | consulta a cada pasarela los pagos `PENDING` de más de N horas (webhook perdido); cancela los vencidos | los pasos siguientes evalúan mora con los pagos reales |
| 3 | `ANNUAL_UPFRONT_EXPIRATION` | `AnnualUpfrontPaymentExpirationStep` | descarta documentos de pago anual con plazo vencido **sin ningún pago iniciado en plazo** (G6); los que tienen un pago iniciado esperan su aprobación | libera los meses para la emisión mensual |
| 4 | `OVERDUE_INVOICE_DETECTION` | `OverdueInvoiceDetectionStep` | `markInvoiceAsOverdue` sobre las vencidas en `PENDING`; **nunca sobre `PAYMENT_UNDER_REVIEW`** (G7) | el estado de la inscripción depende de qué está vencido |
| 5 | `LATE_FEE_CALCULATION` | `LateFeeDebitNoteIssuanceStep` | notas de débito del mes de atraso que corresponda, sobre el monto original (G9), contando desde el vencimiento original (también las que vuelven de un comprobante rechazado); débito en la cuenta | después de saber qué está vencido |
| 6 | `ENROLLMENT_PAYMENT_STATUS_UPDATE` | `EnrollmentPaymentStatusUpdateStep` | recalcula el estado de pago de cada inscripción afectada | la emisión del día 1 depende de él (suspendido no recibe cargos) |
| 7 | `TERM_END_WITHDRAWAL` | `TermEndWithdrawalStep` | baja de suspendidos al cierre del ciclo, **sin cancelar ni condonar deuda** (G12; única baja por mora, H4/D-147) | depende del estado recién calculado |
| 8 | `ACCOUNT_CREDIT_ALLOCATION` | `AccountCreditAllocationStep` | imputa el crédito sin imputar de cada cuenta a facturas completas, más vencida primero (G8, G10), si `autoApplyCreditBalance` | con los débitos del día ya registrados |
| 9 | `NOTIFICATION_DISPATCH` | `BillingNotificationStep` | refresca la vista de morosos y publica avisos por Outbox | al final, con todo consistente |

- Un paso corre solo si el anterior terminó `COMPLETED` o `COMPLETED_WITH_ERRORS`; `FAILED` corta y alerta.
- Si el ítem de un alumno falló en un paso, en los siguientes queda `SKIPPED/PREVIOUS_STEP_FAILED`.
- Los pasos nocturnos son idempotentes y diarios: un ítem fallido se vuelve a procesar solo en la corrida de la noche siguiente (no necesitan un job de reintento) y queda alertado.
- Un alumno no frena a los demás (ERPNext `process_all` aísla errores por suscripción, `ERP subscription.py:1021-1034`).

### 9.2 Emisión mensual (`MonthlyInvoiceIssuanceJob`)

- `@Scheduled` el día 1 a las 04:00 (ShedLock). Solo arranca si el `NightlyBillingJob` del día terminó (`NightlyBillingCompletedTodayPolicy`): la emisión necesita los estados de entrada del día (quién se suspendió, quién regularizó). Si no terminó, la corrida queda `FAILED` con `NIGHTLY_BILLING_NOT_COMPLETED` y se alerta.
- Crea un `MonthlyInvoiceRun` (período, `business_date`, `pricing_date` = ese día, modo `REAL`/`SIMULATION`, modo de emisión `REVIEW`/`DIRECT` vigente, versión de configuración) y selecciona **todas** las inscripciones candidatas (activas, carrera y curso).
- Por cada inscripción, `MonthlyInvoiceRunItemProcessor.issueMonthlyInvoicesForRunItem(item)` en su propia transacción registra un `MonthlyInvoiceRunItem` con resultado explícito:

| Resultado (`MonthlyInvoiceRunItemResult`) | Significa |
|---|---|
| `ISSUED` | se emitieron (o, en `REVIEW`, se crearon como borradores) las facturas del plan; guarda sus ids |
| `NOT_APPLICABLE` | el plan decidió no emitir; guarda el código (`INSTALLMENT_CAP_REACHED`, `SUSPENDED_OR_WITHDRAWN`, `ANNUAL_UPFRONT_AWAITING_PAYMENT`…) |
| `ALREADY_ISSUED` | todas las facturas del plan ya existían (emitidas por una corrida anterior, un reintento o una emisión a demanda) |
| `FAILED` | excepción técnica o regla rota; guarda `error_code`, mensaje, intentos y `next_retry_at` |
| `RETRIES_EXHAUSTED` | agotó los reintentos automáticos; espera acción del personal |

- En `REVIEW`, al terminar la corrida pasa a `AWAITING_REVIEW` y los borradores se aprueban en lote (9.5).
- **Si el día 1 no corrió** (servidor caído, P16): `MissedBillingRunAlertJob` avisa al director a las 06:00; el director dispara `RunManualMonthlyInvoiceIssuanceUseCase` con **simulación previa obligatoria** de la misma fecha (`ManualIssuanceRequiresSimulationPolicy`), limitada al mes en curso (`ManualIssuanceWithinCurrentMonthPolicy`). Esa corrida manual usa como `pricing_date` el **día 1 del mes** (D-161, confirmada), igual que el reintento (P14). La ventana 1-5 de 18.12 queda reemplazada (H6/D-160).
- Alta tardía, reactivación, selección de plan, matrícula a demanda y pago anual siguen emitiendo en la operación del usuario (decisión de 18.11) por `InvoiceIssuingService`, con las mismas reglas de no duplicado (9.4).

### 9.3 Reintento de fallidos (`FailedInvoiceRetryJob`)

- **Frecuencia recomendada:** cada 30 minutos, entre las 06:00 y las 22:00 (fuera de ese horario no hay quien atienda una alerta y no compite con el proceso nocturno). Toma solo ítems `FAILED` de corridas `REAL` con `next_retry_at ≤ ahora`.
- **Backoff y tope:** intentos a las 1, 3, 6, 12 y 24 horas del fallo anterior (5 reintentos, ~46 horas: cubre los días 1 y 2 incluyendo una noche), configurables (`ISSUANCE.retryBackoffHours`, `ISSUANCE.maxRetryAttempts`). Cada intento queda en `MonthlyInvoiceRunItemAttempt` (número, hora, resultado, error).
- **Al agotarlos:** el ítem pasa a `RETRIES_EXHAUSTED` y se avisa al personal (director y administración, Outbox) con alumno, error y enlace a la corrida.
- **Reintento manual:** botón por ítem en la pantalla de corridas (`RetryMonthlyInvoiceRunItemUseCase`, `POST /monthly-invoice-runs/{runId}/items/{itemId}/retries`), solo `DIRECTOR` o `ADMINISTRATIVO` (`MonthlyInvoiceRunItemRetryRolePolicy`), válido para `FAILED` y `RETRIES_EXHAUSTED`. Usa **el mismo camino** que el job: `MonthlyInvoiceRunItemProcessor.issueMonthlyInvoicesForRunItem`.
- **Precio:** el reintento usa la `pricing_date` de la corrida original (P14), no la fecha del reintento.

### 9.4 Control de no duplicados (emisión, reintento y emisión a demanda)

Los tres caminos pasan por `InvoiceIssuingService` con el mismo protocolo, de modo que un reintento nunca duplica lo que el job principal o una emisión a demanda ya emitieron:

1. **Lock de la inscripción del alumno** (`ProgramEnrollmentRepository.findByIdForUpdate` / `CourseEnrollmentRepository.findByIdForUpdate`, que 18.13 ya pidió agregar) y de su `StudentCurrentAccount`: dos procesos sobre el mismo alumno se serializan.
2. **Verificación contra lo emitido:** con el lock tomado, el planificador recibe las facturas existentes de la inscripción y `ChargeKeyNotAlreadyUsedPolicy` descarta cada cargo cuya `charge_key` (inscripción + concepto + período) ya exista; si no queda nada que emitir, el resultado es `ALREADY_ISSUED`.
3. **Red final en la base:** índice único sobre `charge_key` (inscripción + concepto + período). Si igual llega un duplicado (por ejemplo, otro nodo), la violación se traduce a `ALREADY_ISSUED`, nunca a error.

### 9.5 Modo de emisión: `REVIEW` / `DIRECT` (P5)

- Configurable y versionado (`issuanceMode`); **arranca en `REVIEW`**.
- **Simulación automática** el día 25 del mes anterior (y a pedido): el mismo `MonthlyInvoiceRun` en modo `SIMULATION`, que calcula planes y montos sin crear facturas y alerta por año no configurado, precio faltante o montos atípicos (Kill Bill tiene dry-run con el mismo propósito, `KB InvoiceDispatcher.java:260-286`).
- En `REVIEW`, la corrida deja facturas `DRAFT` y queda `AWAITING_REVIEW`. Director o administrativo las ven agrupadas (por carrera, curso, tipo de cargo, con diferencias contra el mes anterior) y las **aprueban en lote** (`ApproveDraftInvoicesUseCase`) o descartan con motivo. La fecha de emisión y el vencimiento (emisión + 10 días) se toman al aprobar; el precio, de la corrida (P14). Es el flujo de Zuora (generado sin postear → postear) [S] y de edia (revisar borradores y emitir con CAE).
- En `DIRECT`, se emite en la corrida.

### 9.6 Idempotencia en la base

| Riesgo | Único |
|---|---|
| Dos procesos nocturnos el mismo día | `unique(step, business_date) where mode = 'REAL'` en `billing_run` |
| Dos corridas mensuales del mismo período | `unique(period) where mode = 'REAL' and status <> 'FAILED'` en `monthly_invoice_run` |
| Dos ítems del mismo alumno en una corrida | `unique(monthly_invoice_run_id, enrollment_type, enrollment_id)` y `unique(billing_run_id, subject_type, subject_id)` |
| Doble cargo | `invoice_line.charge_key` (parcial: no liberada) |
| Doble recargo del mismo mes | `charge_key` `LATE_FEE:<factura>:<mes>` |
| Doble transición del estado de pago de una inscripción | `unique(enrollment, business_date, event)` |
| Webhook repetido | `unique(gateway, gateway_payment_id, raw_status)` |
| Doble clic | `Idempotency-Key` guardada con su respuesta (`idempotency_record`), como Stripe |
| Doble reversión | `unique(reverses_allocation_id)` |
| Movimiento de cuenta duplicado o fuera de orden | `unique(student_current_account_id, sequence_number)` + `CHECK running_balance_amount >= 0` + `CHECK unallocated_credit_amount >= 0` |
| Doble débito por la misma factura o doble crédito por el mismo pago | `unique(invoice_id) where entry_type in ('INVOICE_ISSUED','DEBIT_NOTE_ISSUED')`, `unique(payment_id) where entry_type = 'PAYMENT_RECEIVED'`, `unique(compensates_entry_id)` |
| Dos imputaciones vigentes de la misma factura (pago parcial encubierto) | único parcial sobre `payment_allocation(invoice_id)` vigente + `CHECK paid = 0 or outstanding = 0` |

### 9.7 Observabilidad

- `MonthlyInvoiceRunItem` responde "¿por qué García no recibió la cuota de marzo?" (`NOT_APPLICABLE/INSTALLMENT_CAP_REACHED`, con el plan y las reglas evaluadas) y `BillingRunItem` lo mismo para mora y estado de pago.
- Pantalla **Corridas de facturación** (gestión): corridas mensuales con contadores por resultado, fallidos con intentos y próximo reintento, botón de reintento por ítem, borradores para aprobar en lote, comparación simulación contra real; corridas nocturnas por paso.
- Métricas `monthly_invoice_run_items_total{result,code}`, `billing_run_items_total{step,status,code}`, `payment_gateway_events_total{gateway,status}`.
- Alertas por Outbox: corrida `FAILED`, reintentos agotados, inconsistencias del paso 1, job que no corrió, borradores sin aprobar al día 5, transferencias pendientes de revisión con más de N días.
- Módulo apagado (facturación es add-on por instituto): ningún job corre y las reglas que bloquean por deuda devuelven "permitido".

### 9.8 Secuencia: emisión mensual con registro por alumno

```mermaid
sequenceDiagram
    participant SCH as Scheduler día 1 04:00 con ShedLock
    participant JOB as MonthlyInvoiceIssuanceJob
    participant RUN as MonthlyInvoiceRun
    participant PROC as MonthlyInvoiceRunItemProcessor
    participant IS as InvoiceIssuingService
    participant DB as Base
    SCH->>JOB: runMonthlyInvoiceIssuance
    JOB->>JOB: NightlyBillingCompletedTodayPolicy
    alt el proceso nocturno de hoy no terminó
        JOB->>DB: MonthlyInvoiceRun FAILED (NIGHTLY_BILLING_NOT_COMPLETED) y alerta
    else terminó
        JOB->>DB: insert MonthlyInvoiceRun(período, pricingDate = hoy, REAL), único por período
        JOB->>RUN: startMonthlyInvoiceRun
        loop por cada inscripción candidata (transacción propia)
            JOB->>PROC: issueMonthlyInvoicesForRunItem(item)
            PROC->>DB: lock inscripción + StudentCurrentAccount
            PROC->>IS: issueInvoiceInCallerTransaction(plan del mes, pricingDate de la corrida)
            alt facturas nuevas
                IS-->>PROC: InvoiceIssued (o borrador en REVIEW)
                PROC->>DB: item ISSUED con ids
            else el plan no emite
                PROC->>DB: item NOT_APPLICABLE con código
            else ya existían (charge_key)
                PROC->>DB: item ALREADY_ISSUED
            else excepción
                PROC->>DB: item FAILED, error, next_retry_at = ahora + 1 h
            end
        end
        JOB->>RUN: completeMonthlyInvoiceRun (COMPLETED, COMPLETED_WITH_FAILURES o AWAITING_REVIEW)
    end
```

### 9.9 Secuencia: reintento automático y manual

```mermaid
sequenceDiagram
    participant RJ as FailedInvoiceRetryJob cada 30 min
    participant AD as Director o Administrativo
    participant UC as RetryMonthlyInvoiceRunItemUseCase
    participant PROC as MonthlyInvoiceRunItemProcessor
    participant IS as InvoiceIssuingService
    participant DB as Base
    RJ->>DB: ítems FAILED de corridas REAL con next_retry_at vencido
    loop por ítem
        RJ->>PROC: issueMonthlyInvoicesForRunItem(item)
        PROC->>DB: lock inscripción + StudentCurrentAccount, registra MonthlyInvoiceRunItemAttempt
        PROC->>IS: issueInvoiceInCallerTransaction(plan del mes, pricingDate de la corrida original)
        alt emitida o ya existía (job principal o emisión a demanda)
            PROC->>DB: item ISSUED o ALREADY_ISSUED
        else el plan ahora no emite
            PROC->>DB: item NOT_APPLICABLE con código
        else falla otra vez
            alt intentos menores al tope
                PROC->>DB: FAILED, next_retry_at según backoff 1, 3, 6, 12, 24 h
            else tope alcanzado
                PROC->>DB: RETRIES_EXHAUSTED
                PROC->>DB: Outbox alerta al personal
            end
        end
    end
    AD->>UC: botón Reintentar en un ítem FAILED o RETRIES_EXHAUSTED
    UC->>UC: MonthlyInvoiceRunItemRetryRolePolicy
    UC->>PROC: issueMonthlyInvoicesForRunItem(item), mismo camino
```

---

## 10. Qué se conserva, qué se adapta y qué se reemplaza

| Pieza | Fase de origen | Destino |
|---|---|---|
| `Policy`, `PolicyVerdict`, `PolicyEvaluation`, `PolicySet` | 18.13a | **Se conserva**, con los renombres de 3.3. Base de todas las reglas |
| `ChargeIssuer` y su paquete `issuing` (request, target, result, contexto, 9 políticas) | 18.13a | **Se conserva la estructura** con los nombres nuevos; por dentro arma un `Invoice` borrador con renglones y descuentos. `ChargeAdjustmentApplier` → `InvoiceDiscountCalculator` |
| `MonthlyChargePlanner`, `CourseChargePlanner`, `ChargePlanExecutor`, `PlanDecision` y sus códigos | 18.11, 18.13a | **Se conservan** (deciden qué cobrar), renombrados; los códigos pasan a `decision_code` del ítem. **Se revierte** la rama UPFRONT (4.9) |
| `UpfrontDiscountPolicy` y la regularización UPFRONT del job de los días 1-5 | 18.13a | **Se revierten** por P13 |
| `YearCycle`, plantillas, slots de matrícula, emisión en el alta tardía | 18.10, 18.11 | Se conservan |
| Ventana de emisión días 1-5 (el 1 emite, del 2 al 5 completa) | 18.12 | **Se reemplaza** por emisión el día 1 + job de reintento (corrección de Gabriel, N12) |
| `Clock` inyectable, `MutableClock`, `AbstractChargeSequenceTest` | 18.12a | Se conservan; el harness de 18.12b se construye sobre v2 |
| Invariantes I1–I16 de 18.12b | 18.12 | Se reescriben sobre renglones, descuentos, imputaciones y los dos estados |
| Configuración versionada (`ApprovalRecord`, ámbitos, proponer/aprobar, vigencia ≥ hoy) | 18.14 | Se conserva y amplía (ámbitos de mora con recargo mensual y tope, emisión, imputación, baja, pago anual, descuentos) |
| Validaciones de configuración del año lectivo y de mora (F8, F9) | 18.13b (pausada sin código) | Se conservan como V2-00 |
| Máquina de `Invoice` sobre el enum de 5 valores (F7) | 18.13b | **Se descarta**: la reemplazan las dos máquinas de 6.1 y 6.2 |
| Máquina del estado de pago de la inscripción, políticas del planificador | 18.15 | Se conservan con nombres nuevos |
| `Money`, `Percentage`, `MonetaryAdjustment` | 18.1, 18.4 | Se conservan |
| `InvoiceAdjustment`, `PaymentReceipt`, `CreditApplication`, `CreditNote` actual, `Scholarship`/`Promotion`/`upfrontDiscount`/`entryFeeDiscount`, barridos y job de emisión, `BatchExecutionLog` de facturación | — | Se reemplazan según 3.3 |
| `SuspendedEnrollmentClosureService` (baja al cierre con `WAIVE_DEBT`), cancelación de PENDING en `EnrollmentWithdrawalCreditService`, `ReenrollmentController` con WAIVE de motivo fijo | 18.11 | **Se revierten** por G12 y G13: la baja no toca la deuda y la condonación es un caso de uso del director con motivo. Hoy violan D-142 y D-143 del registro |
| Pagos parciales (`RegisterPaymentService` acepta montos menores al saldo, tests de pago parcial) | 18.4, 18.11 | **Se eliminan** por G10 (viola D-136) |
| Saldo a favor como `CreditNote` consumible (`CreditNoteStatus.PARTIALLY_CONSUMED`) | — | **Se reemplaza** por la cuenta corriente (G14) |

---

## 11. Tabla de errores

Contrato del repo: los 400/409 devuelven `{ "code": "..." }`; las validaciones con varias causas agregan `violations: [{ code, message }]` (Q12 de 18.13). Todas extienden las bases de 18.2. "(existe)" = código actual que se conserva.

| Código (`{code}`) | Excepción | HTTP | Cuándo ocurre | Mensaje al usuario |
|---|---|---|---|---|
| **Emisión** | | | | |
| `INVOICE_ISSUING_REJECTED` | `InvoiceIssuingRejectedException` | 409 | una emisión pedida por un usuario no pasa `InvoiceIssuingPolicySet` (causas en `violations`) | No se pudo generar la factura. Revisá los motivos indicados. |
| `DUPLICATE_CHARGE` (existe) | `DuplicateChargeException` | 409 | `charge_key` repetida en la transacción del llamador | Este cargo ya fue facturado. |
| `IDEMPOTENCY_KEY_CONFLICT` | `IdempotencyKeyConflictException` | 409 | misma `Idempotency-Key` con datos distintos | Esta operación ya se registró con otros datos. Recargá la página. |
| `STUDENT_CURRENT_ACCOUNT_CURRENCY_MISMATCH` | `StudentCurrentAccountCurrencyMismatchException` | 400 | renglón, pago o imputación en otra moneda | La moneda no coincide con la de la cuenta del alumno. |
| **Documento y estado de cobro** | | | | |
| `ISSUED_INVOICE_CANNOT_BE_MODIFIED` | `IssuedInvoiceCannotBeModifiedException` | 409 | cambio de renglones, descuentos o fechas de una emitida | Una factura emitida no se puede modificar. Para corregirla se emite una nota de crédito o de débito. |
| `ILLEGAL_INVOICE_DOCUMENT_STATUS_TRANSITION` | `IllegalInvoiceDocumentStatusTransitionException` | 409 | evento fuera de la tabla 6.1 | La factura no admite esta acción en su estado actual. |
| `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` | `IllegalInvoicePaymentStatusTransitionException` | 409 | evento fuera de la tabla 6.2 (imputar a una anulada) | La factura no admite esta acción en su estado de cobro actual. |
| `INVOICE_NOT_FOUND` (existe) | `InvoiceNotFoundException` | 404 | — | No encontramos la factura. |
| **Pago anual** | | | | |
| `ANNUAL_UPFRONT_PAYMENT_ALREADY_REQUESTED` | `AnnualUpfrontPaymentAlreadyRequestedException` | 409 | ya hay un documento de pago anual esperando pago | Ya tenés un pago anual pendiente. Pagalo o esperá a que venza. |
| `ANNUAL_UPFRONT_PAYMENT_EXPIRED` | `AnnualUpfrontPaymentExpiredException` | 409 | se intenta pagar un documento descartado por plazo | El plazo para el pago anual venció. Podés volver a pedirlo. |
| `NO_MONTHS_LEFT_FOR_ANNUAL_UPFRONT` | `NoMonthsLeftForAnnualUpfrontException` | 409 | no quedan meses sin facturar en el año lectivo | No quedan cuotas del año para pagar por adelantado. |
| `ANNUAL_UPFRONT_NOT_AVAILABLE_WITH_SCHOLARSHIP` | `AnnualUpfrontNotAvailableWithScholarshipException` | 409 | pedido de pago anual con una beca vigente (G4) | Con una beca vigente el pago anual no está disponible: seguís en plan mensual con tu beca. |
| **Pagos y pasarelas** | | | | |
| `INVOICE_NOT_PAYABLE` (existe) | `InvoiceNotPayableException` | 409 | la cuenta no tiene facturas emitidas con saldo | No tenés saldo pendiente para pagar. |
| `ONLINE_PAYMENT_ALREADY_PENDING` | `OnlinePaymentAlreadyPendingException` | 409 | ya hay un pago en línea pendiente sobre alguna factura | Ya tenés un pago en proceso. Esperá la confirmación. |
| `PAYMENT_GATEWAY_NOT_FOUND` | `PaymentGatewayNotFoundException` | 404 | código de pasarela inexistente o apagada | El medio de pago no está disponible. |
| `PAYMENT_GATEWAY_CAPABILITY_NOT_SUPPORTED` | `PaymentGatewayCapabilityNotSupportedException` | 409 | devolución, moneda o checkout múltiple que la pasarela no declara | Este medio de pago no permite esta operación. |
| `PAYMENT_GATEWAY_UNAVAILABLE` | `PaymentGatewayUnavailableException` | 503 | la pasarela no responde al crear el checkout o la devolución | El medio de pago no responde. Probá de nuevo en unos minutos. |
| `INVALID_GATEWAY_SIGNATURE` | `InvalidGatewaySignatureException` | 401 | firma del webhook inválida | — (no lo ve el usuario) |
| `BANK_TRANSFER_DETAILS_REQUIRED` | `BankTransferDetailsRequiredException` | 400 | comprobante sin monto, fecha o número de operación, o fecha futura | Completá el monto, la fecha y el número de operación de la transferencia. |
| `POSSIBLE_DUPLICATE_BANK_TRANSFER` | `PossibleDuplicateBankTransferException` | 409 | mismo número de operación, fecha y monto que otro pago | Ya existe un pago con los mismos datos de transferencia. |
| `PAYMENT_REJECTION_REASON_REQUIRED` | `PaymentRejectionReasonRequiredException` | 400 | rechazo o revocación sin motivo | Indicá el motivo. |
| `ILLEGAL_PAYMENT_STATUS_TRANSITION` | `IllegalPaymentStatusTransitionException` | 409 | evento fuera de la tabla 6.3 | El pago no admite esta acción en su estado actual. |
| `REFUND_EXCEEDS_AVAILABLE_AMOUNT` | `RefundExceedsAvailableAmountException` | 409 | devolución mayor a lo cobrado menos lo ya devuelto | El monto a devolver supera lo disponible del pago. |
| **Imputación y saldo a favor** | | | | |
| `PAYMENT_ALLOCATION_ACCOUNT_MISMATCH` | `PaymentAllocationAccountMismatchException` | 409 | imputar entre cuentas distintas | El pago y las facturas deben ser del mismo alumno. |
| `PARTIAL_PAYMENT_NOT_ALLOWED` | `PartialPaymentNotAllowedException` | 409 | imputación por un monto distinto del saldo completo de la factura (G10); en un cobro nunca se lanza: lo que no cubre una factura completa queda como crédito en la cuenta | Las facturas se pagan completas. |
| `PAYMENT_ALLOCATION_ALREADY_REVERSED` | `PaymentAllocationAlreadyReversedException` | 409 | segunda reversión de la misma imputación | Esta imputación ya fue revertida. |
| `INSUFFICIENT_ACCOUNT_CREDIT` | `InsufficientAccountCreditException` (hoy `InsufficientCreditBalanceException`) | 409 | devolución mayor al saldo a favor de la cuenta corriente | El saldo a favor no alcanza. |
| **Notas de crédito y débito** | | | | |
| `CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT` | `CreditNoteExceedsCreditableAmountException` | 409 | crédito de un renglón mayor a su neto menos lo ya acreditado | El monto supera lo que todavía se puede acreditar de ese concepto. |
| `CREDIT_NOTE_DISTRIBUTION_MISMATCH` | `CreditNoteDistributionMismatchException` | 400 | destinos que no suman el total, o imputación mayor al saldo | La distribución de la nota de crédito no coincide con su total. |
| `CREDIT_NOTE_REFUND_EXCEEDS_PAID_AMOUNT` | `CreditNoteRefundExceedsPaidAmountException` | 409 | crédito libre de una nota mayor a lo pagado de la factura | No se puede devolver más de lo que se pagó. |
| `PENDING_BANK_TRANSFER_ON_INVOICE` | `PendingBankTransferOnInvoiceException` | 409 | nota de crédito sobre una factura con transferencia en revisión | Hay una transferencia en revisión para esta factura. Resolvela antes. |
| **Descuentos** | | | | |
| `DISCOUNT_NOT_APPLICABLE_TO_ENROLLMENT` | `DiscountNotApplicableToEnrollmentException` | 409 | otorgar un descuento cuyo alcance no cubre la inscripción | Este descuento no aplica a esta inscripción. |
| `DISCOUNT_INVOICE_TYPE_MISMATCH` | `DiscountInvoiceTypeMismatchException` | 409 | otorgar o aplicar un descuento sobre un tipo de factura distinto de su `applicableInvoiceType` (G3) | Este descuento no aplica a este tipo de factura. |
| `DISCOUNT_DEFINITION_NOT_APPROVED` | `DiscountDefinitionNotApprovedException` | 409 | otorgar una definición no aprobada o fuera de vigencia | El descuento todavía no está aprobado. |
| `PROMOTION_NOT_AVAILABLE` | `PromotionNotAvailableException` | 409 | promoción fuera de ventana o sin cupo | La promoción ya no está disponible. |
| `MANUAL_DISCOUNT_EXCEEDS_LINE_AMOUNT` | `ManualDiscountExceedsLineAmountException` | 400 | descuento manual mayor al renglón (Q5 (a) de 18.13: lo manual se rechaza) | El descuento supera el monto del concepto. |
| `ILLEGAL_STUDENT_DISCOUNT_TRANSITION` | `IllegalStudentDiscountTransitionException` | 409 | revocar un descuento agotado o revocado | El descuento no admite esta acción en su estado actual. |
| **Estado de pago de la inscripción** | | | | |
| `ILLEGAL_ENROLLMENT_PAYMENT_STATUS_TRANSITION` | `IllegalEnrollmentPaymentStatusTransitionException` | 409 | cambio sobre una baja por falta de pago o fuera de la tabla 6.4 | La inscripción no admite este cambio. |
| `OUTSTANDING_DEBT_BLOCKS_ENROLLMENT` | `OutstandingDebtBlocksEnrollmentException` | 409 | inscripción nueva con deuda vencida en otra inscripción (si la regla está activa) | Tenés deuda vencida. Regularizala para inscribirte. |
| `OUTSTANDING_DEBT_BLOCKS_REENROLLMENT` | `OutstandingDebtBlocksReenrollmentException` | 409 | reinscripción, reactivación o alta con facturas impagas de una inscripción dada de baja (G12) | Tenés deuda de una inscripción anterior. Pagala para volver a inscribirte. |
| `OVERDUE_DEBT_BLOCKS_ANNUAL_UPFRONT` | `OverdueDebtBlocksAnnualUpfrontException` | 409 | pedido de pago anual con deuda vencida (D-152) | Tenés cuotas vencidas. Regularizalas para pedir el pago anual. |
| `OVERDUE_DEBT_BLOCKS_EXAM_FEE` | `OverdueDebtBlocksExamFeeException` | 409 | pedido de derecho de examen con deuda vencida (D-152) | Tenés cuotas vencidas. Regularizalas para anotarte al examen. |
| `ANNUAL_UPFRONT_REQUEST_WINDOW_CLOSED` | `AnnualUpfrontRequestWindowClosedException` | 409 | pedido de pago anual después de la fecha límite (D-156) | El plazo para elegir el pago anual de este año ya cerró. |
| `SCHOLARSHIP_NOT_AVAILABLE_WITH_ANNUAL_UPFRONT` | `ScholarshipNotAvailableWithAnnualUpfrontException` | 409 | otorgar beca a quien tiene el pago anual del año (D-158) | Este alumno pagó el año por adelantado: no se le puede otorgar una beca este año. |
| `SCHOLARSHIP_ONLY_FOR_MONTHLY_INSTALLMENTS` | `ScholarshipOnlyForMonthlyInstallmentsException` | 400 | beca definida para otro tipo de factura (D-157) | Las becas aplican solo a las cuotas. Para la matrícula, creá un descuento de matrícula. |
| `RECEIPT_MUST_COVER_OLDEST_INVOICES_FIRST` | `ReceiptMustCoverOldestInvoicesFirstException` | 409 | comprobante que elige una factura dejando impaga una más vencida (D-153) | Primero tenés que pagar las cuotas más vencidas. |
| `REFUND_METHOD_MISMATCH` | `RefundMethodMismatchException` | 409 | devolución por un medio distinto del pago original (D-159) | La devolución se hace por el mismo medio con el que pagaste. |
| `CREDIT_NOTE_DIRECTOR_APPROVAL_REQUIRED` | `CreditNoteDirectorApprovalRequiredException` | 409 | nota de crédito que reduce deuda sin aprobación del director (I1) | Esta nota de crédito necesita la aprobación del director. |
| `CHECKOUT_MUST_FOLLOW_OLDEST_OVERDUE_ORDER` | `CheckoutMustFollowOldestOverdueOrderException` | 409 | checkout que saltea una factura más vencida o pide un monto que no es la suma exacta de facturas completas (D-138) | Para pagar esta factura primero tenés que pagar las más vencidas. |
| — | `CurrentAccountInconsistencyDetected` (alerta, no HTTP) | — | el paso 1 encontró saldo o saldo corrido distinto de Σ movimientos, o deuda reflejada distinta de las facturas impagas (G14) | — (alerta a director y administración) |
| **Configuración** (18.13/18.14, se conservan) | | | | |
| `INVALID_YEAR_BILLING_CONFIGURATION` | `InvalidYearBillingConfigurationException` | 400 | coherencia del año lectivo | La configuración tiene errores. Revisá los campos marcados. |
| `BILLING_CONFIGURATION_FROZEN` | `BillingConfigurationFrozenException` | 409 | cambio que contradice lo ya emitido | Este cambio afecta cargos ya emitidos y no se puede aplicar. |
| `INVALID_LATE_PAYMENT_SETTINGS` | `InvalidLatePaymentSettingsException` (hoy `INVALID_COLLECTIONS_POLICY`) | 400 | gracia, umbrales, tasa o tope incoherentes | La configuración de mora tiene valores incoherentes. |
| `RETROACTIVE_EFFECTIVE_DATE` | `RetroactiveEffectiveDateException` | 400 | vigencia anterior a hoy | La vigencia no puede ser anterior a hoy. |
| `PROPOSAL_ALREADY_OPEN` | `ProposalAlreadyOpenException` | 409 | segunda propuesta abierta del mismo ámbito | Ya hay una propuesta pendiente para esta configuración. |
| **Corridas** | | | | |
| `BILLING_RUN_ALREADY_EXISTS` | `BillingRunAlreadyExistsException` | 409 | disparo manual de un paso nocturno ya corrido ese día | Este paso ya se ejecutó hoy. |
| `MONTHLY_INVOICE_RUN_ALREADY_EXISTS` | `MonthlyInvoiceRunAlreadyExistsException` | 409 | emisión manual de un período que ya tiene corrida real no fallida | La emisión de este mes ya se ejecutó. |
| `NIGHTLY_BILLING_NOT_COMPLETED` | `NightlyBillingNotCompletedException` | 409 | emisión mensual (automática o manual) sin el proceso nocturno del día terminado | Todavía no terminó el proceso nocturno de hoy. Probá más tarde. |
| `MONTHLY_INVOICE_RUN_ITEM_NOT_RETRYABLE` | `MonthlyInvoiceRunItemNotRetryableException` | 409 | reintento manual de un ítem que no está `FAILED` ni `RETRIES_EXHAUSTED`, o de una simulación | Este alumno no tiene una emisión fallida para reintentar. |
| `MANUAL_ISSUANCE_REQUIRES_SIMULATION` | `ManualIssuanceRequiresSimulationException` | 409 | emisión manual sin simulación de la misma fecha | Antes de emitir a mano ejecutá y revisá la simulación. |
| `MANUAL_ISSUANCE_OUTSIDE_CURRENT_MONTH` | `ManualIssuanceOutsideCurrentMonthException` | 409 | emisión manual de un mes que no es el actual | La emisión manual solo cubre el mes en curso. |
| `DRAFT_INVOICES_ALREADY_REVIEWED` | `DraftInvoicesAlreadyReviewedException` | 409 | aprobar o descartar borradores ya emitidos o descartados | Estos borradores ya fueron revisados. |
| — | `InvoiceStatusInconsistencyDetected` (alerta, no HTTP) | — | el paso 1 encontró estado guardado distinto del real | — (alerta a director y administración) |

---

## 12. Tabla de validaciones (Policies)

Todas implementan `Policy<C>` con `evaluateRule(C context)` y devuelven `PolicyVerdict` con el código de violación. **(existe)** = está en `develop` (`B/issuing/policy/`, 18.13a), con su nombre actual y el renombre si corresponde. "Config." dice si el valor es configurable y de qué ámbito versionado sale; un valor configurable nunca tiene default implícito en código.

| Policy | Objeto / contexto | Momento | Regla exacta | Violación | Config. / fuente |
|---|---|---|---|---|---|
| `DueDateNotBeforeIssueDatePolicy` **(existe)** | `InvoiceIssuingRequest` | emisión | `dueDate ≥ issueDate` | `DUE_DATE_BEFORE_ISSUE_DATE` | no |
| `EnrollmentFeeSlotRequiredPolicy` **(existe)** | `InvoiceIssuingRequest` | emisión | matrícula de carrera exige plantilla y slot | `ENROLLMENT_FEE_SLOT_REQUIRED` | no |
| `ReasonFeeTypePolicy` **(existe)** → `IssuingReasonAllowsFeeTypePolicy` | `InvoiceIssuingRequest` | emisión | cargo suelto solo con `EXAM_FEE`, `RETAKEN_SUBJECT_FEE`, `DEGREE_ISSUANCE_FEE`, `ADMINISTRATIVE_FEE` | `FEE_TYPE_NOT_ALLOWED_FOR_REASON` | no |
| `NotAlreadyIssuedPolicy` **(existe)** → `ChargeKeyNotAlreadyUsedPolicy` | `InvoiceIssuingRequest` | emisión | no hay renglón no liberado con la misma `charge_key` | `ALREADY_ISSUED` | no |
| `OfferingCurrencyPolicy` **(existe)** → `ChargeCurrencyMatchesOfferingPolicy` | `InvoiceIssuingRequest` | emisión | moneda del precio = de la oferta = de la cuenta | código actual de 18.13a | no |
| `ScholarshipAppliesPolicy` **(existe)** → `DiscountMatchesInvoiceTypePolicy` | descuento × factura | emisión, otorgamiento | el `applicableInvoiceType` del descuento es el `invoice_type` de la factura (G3); también cursos | `DISCOUNT_INVOICE_TYPE_MISMATCH` al otorgar; en la emisión simplemente no es candidato | sí: `DiscountDefinition.applicableInvoiceType` |
| `PromotionBenefitCapPolicy` **(existe)** → `StudentDiscountHasInstallmentsLeftPolicy` | `StudentDiscount` | emisión | `installmentsConsumed < installmentsTotal` o sin límite | — | sí: `DiscountDefinition.installments` |
| `EntryFeeDiscountPolicy` **(existe)** → reemplazada por `StudentDiscount` de tipo `COHORT_ENTRY` | matrícula de ingreso | emisión | descuento de cohorte si es matrícula de ingreso y no viene de la admisión | — | sí: cohorte |
| `UpfrontDiscountPolicy` **(existe)** → **se revierte** (P13) | — | — | — | — | — |
| `InvoiceTotalNotNegativePolicy` | borrador | emisión | `Σ renglones − Σ descuentos ≥ 0` y ningún renglón con descuento mayor a su monto | `NEGATIVE_INVOICE_TOTAL` | no |
| `DiscountNotGreaterThanLineAmountPolicy` | `InvoiceDiscount` | emisión | `0 < descuento ≤ base ≤ renglón` | `DISCOUNT_EXCEEDS_LINE_AMOUNT` | no |
| `StudentCurrentAccountActivePolicy` | cuenta | emisión, pago | la cuenta existe y el alumno no está dado de baja del sistema | `STUDENT_CURRENT_ACCOUNT_INACTIVE` | no |
| `DueDateFollowsConfiguredDaysPolicy` | `InvoiceIssuingRequest` | emisión | cuota: emisión + N; matrícula: cierre de ventana, o emisión + N si es tardía | `DUE_DATE_NOT_AS_CONFIGURED` | sí: días de vencimiento (`YEAR_TERMS`) |
| `NightlyBillingCompletedTodayPolicy` | corrida mensual | corrida | el `NightlyBillingJob` de hoy terminó `COMPLETED` o `COMPLETED_WITH_ERRORS` | `NIGHTLY_BILLING_NOT_COMPLETED` | no |
| `OneMonthlyInvoiceRunPerPeriodPolicy` | corrida mensual | corrida | una corrida real no fallida por período (respaldo: único) | `MONTHLY_INVOICE_RUN_ALREADY_EXISTS` | no |
| `EnrollmentLockedBeforeIssuingPolicy` | emisión (job, reintento, a demanda) | emisión | la inscripción y la cuenta están bloqueadas por la transacción antes de planificar | `ENROLLMENT_NOT_LOCKED` (error de programación) | no |
| `ManualIssuanceRequiresSimulationPolicy` | emisión manual | corrida | existe simulación de la misma fecha revisada | `MANUAL_ISSUANCE_REQUIRES_SIMULATION` | no |
| `ManualIssuanceWithinCurrentMonthPolicy` | emisión manual | corrida | período = mes en curso | `MANUAL_ISSUANCE_OUTSIDE_CURRENT_MONTH` | no |
| `KeepIssuingWhileOverduePolicy` | inscripción | emisión | si está apagada, no emitir con facturas vencidas (P6) | `OVERDUE_DEBT_BLOCKS_ISSUANCE` | sí: `ISSUANCE.keepIssuingWhileOverdue` |
| `NotSuspendedOrWithdrawnPolicy` | inscripción | emisión | suspendida o dada de baja no recibe cargos | `SUSPENDED_OR_WITHDRAWN` | no (decisión de Gabriel) |
| Reglas del planificador (`AcademicallyActivePolicy`, `InstallmentCapPolicy`, `FinalExamsOnlyPolicy`… de 18.15) | contexto del plan | emisión | las de 18.15 | códigos de `InvoicePlanningDecision` | según 18.15 (`YEAR_TERMS`) |
| `AnnualUpfrontNotAwaitingPaymentPolicy` | inscripción × mes | emisión | no hay documento de pago anual esperando pago que cubra el mes | `ANNUAL_UPFRONT_AWAITING_PAYMENT` | no |
| `PricingDateFromOriginalRunPolicy` | emisión de corrida | emisión | precio a `pricing_date` de la corrida; en reintento, el de la original (P14); en la emisión manual de recuperación, el día 1 del mes (D-161, confirmada) | `PRICING_DATE_MISMATCH` | no |
| `AnnualUpfrontPaymentDeadlinePolicy` | documento de pago anual | transición, pago | hay un pago **iniciado** (pasarela o comprobante) con `paid_on ≤ payment_deadline`; la aprobación puede llegar después; aprobado por el total (G6) | `ANNUAL_UPFRONT_PAYMENT_EXPIRED` | sí: `annualUpfrontPaymentDeadlineHours` |
| `OnlyOneAnnualUpfrontRequestPolicy` | inscripción | pago anual | sin otro documento esperando pago | `ANNUAL_UPFRONT_PAYMENT_ALREADY_REQUESTED` | no |
| `PaymentGatewayCapabilityPolicy` | pago × pasarela | pago, devolución | la pasarela declara la capacidad usada (moneda, devolución, checkout múltiple) | `PAYMENT_GATEWAY_CAPABILITY_NOT_SUPPORTED` | sí: `describeCapabilities()` del adaptador |
| `OnlyOnePendingOnlinePaymentPerInvoicePolicy` | factura | pago | sin otro pago en línea pendiente (respaldo: único parcial) | `ONLINE_PAYMENT_ALREADY_PENDING` | no |
| `BankTransferReceiptDetailsRequiredPolicy` | comprobante | pago | monto > 0, fecha ≤ hoy, número de operación no vacío (P7) | `BANK_TRANSFER_DETAILS_REQUIRED` | no (decisión de Gabriel) |
| `DuplicateBankTransferPolicy` | comprobante | pago | no hay otro pago con mismo número de operación, fecha y monto | `POSSIBLE_DUPLICATE_BANK_TRANSFER` | no |
| `PaymentReviewerRolePolicy` | aprobación, rechazo, revocación | transición | administrativo o director | `FORBIDDEN` (403) | no |
| `PaymentStatusTransitionPolicy` | `Payment` | transición | evento dentro de la tabla 6.3 | `ILLEGAL_PAYMENT_STATUS_TRANSITION` | no |
| `RefundNotGreaterThanAvailablePolicy` | devolución | transición | `monto ≤ amount − refunded` | `REFUND_EXCEEDS_AVAILABLE_AMOUNT` | no |
| `PendingOnlinePaymentExpirationPolicy` | pago pendiente | corrida (paso 2) | se cancela si pasaron N horas sin novedad | `PAYMENT_EXPIRED` (motivo de ítem) | sí: horas (`PAYMENT`) |
| `PaymentAllocationSameAccountPolicy` | imputación | imputación | origen y factura de la misma cuenta y moneda (respaldo: FK compuestas) | `PAYMENT_ALLOCATION_ACCOUNT_MISMATCH` | no |
| `FullInvoicePaymentOnlyPolicy` (antes `PaymentAllocationNotGreaterThanOutstandingPolicy`) | imputación | imputación | `monto = outstanding` de la factura; `paid = 0 o outstanding = 0` (respaldo: CHECK) (G10) | `PARTIAL_PAYMENT_NOT_ALLOWED` | no (decisión de Gabriel) |
| `OldestOverdueFirstAllocationOrderPolicy` | imputación | imputación | se imputa en orden de vencimiento ascendente, la factura antes que sus notas de recargo, documento completo por documento completo, y se detiene en la primera que el crédito no cubre (P19, G2, G10; D-139, D-140) | — (decide el orden) | no (decisión de Gabriel) |
| `AutoApplyCreditBalancePolicy` | crédito sin imputar de la cuenta | corrida (paso 8), pago, emisión | imputa el crédito a la más vencida; sin deuda, a la próxima factura emitida (G8) | — | sí: `ALLOCATION.autoApplyCreditBalance` |
| `PaymentAllocationReversedOnlyOncePolicy` | reversión | imputación | una imputación se revierte una vez (respaldo: único) | `PAYMENT_ALLOCATION_ALREADY_REVERSED` | no |
| `CurrentAccountRunningBalanceConsistentPolicy` | `CurrentAccountEntry` | todo movimiento | `sequence_number` siguiente; saldo corrido = anterior ± monto; `unallocated_credit_amount ≥ 0` (respaldo: único + CHECK) (G14) | `CURRENT_ACCOUNT_ENTRY_SEQUENCE_CONFLICT` (reintento) | no |
| `CreditNoteLineWithinCreditableAmountPolicy` | renglón de nota | nota de crédito | `monto ≤ neto del renglón − ya acreditado` | `CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT` | no |
| `CreditNoteDistributionPolicy` | nota | nota de crédito | `offset + crédito libre = total`, `offset ≤ outstanding`, `crédito libre ≤ paid` | `CREDIT_NOTE_DISTRIBUTION_MISMATCH`, `CREDIT_NOTE_REFUND_EXCEEDS_PAID_AMOUNT` | no |
| `NoPendingPaymentOnInvoicePolicy` | factura | nota de crédito, recargo | la factura no está `PAYMENT_UNDER_REVIEW` | `PENDING_BANK_TRANSFER_ON_INVOICE` | no |
| `FuturePaidMonthsWithdrawalCreditPolicy` (antes `ProportionalDaysWithdrawalCreditPolicy`) | baja | transición (baja) | crédito solo por renglones de meses **posteriores** al de la baja ya pagados; el mes en curso nunca; lo impago no se acredita (G11, G12) | — (calcula) | no (decisión de Gabriel) |
| `StudentDiscountActiveForPeriodPolicy` | `StudentDiscount` | emisión | `ACTIVE` y período ≥ `validFromPeriod` | — | sí: descuento otorgado |
| `BestDiscountOnlyPolicy` | candidatos de un renglón (todos del mismo tipo de factura) | emisión | se aplica solo el de mayor monto entre los del mismo `applicableInvoiceType`; empate por prioridad y antigüedad; los demás no consumen (P11, P12, G3) | — (decide) | no (decisión de Gabriel); prioridad sí (`DiscountDefinition`) |
| `DiscountMaxAmountPerInstallmentPolicy` | `InvoiceDiscount` | emisión | `monto ≤ maxAmountPerInstallment` si está definido | — (recorta y registra) | sí: `DiscountDefinition` |
| `ManualDiscountWithinLineAmountPolicy` | descuento manual | descuento | valor ≤ renglón; si no, se rechaza | `MANUAL_DISCOUNT_EXCEEDS_LINE_AMOUNT` | no |
| `DiscountDefinitionApprovedPolicy` | `DiscountDefinition` | descuento (otorgamiento) | versión aprobada y vigente | `DISCOUNT_DEFINITION_NOT_APPROVED` | no |
| `PromotionAvailablePolicy` | promoción | descuento (otorgamiento) | dentro de ventana y con cupo | `PROMOTION_NOT_AVAILABLE` | sí: definición |
| `InvoiceIsPastDueDatePolicy` | factura | corrida (paso 4) | `PENDING`, `outstanding > 0` y `businessDate > dueDate + gracia`; una `PAYMENT_UNDER_REVIEW` nunca (G7) | — (decide marcar) | sí: gracia (`LATE_PAYMENT`) |
| `MonthlyLateFeeApplicablePolicy` | factura vencida × mes | corrida (paso 5) | `OVERDUE`, no es nota de recargo, mes de atraso (desde el vencimiento original) ≤ tope; base = monto original (G9) | `LATE_FEE_CAP_REACHED` (motivo de ítem) | sí: tasa y tope (`LATE_PAYMENT`) |
| `LateFeeAnnulledWhenPaidBeforeMonthPolicy` | pago aprobado | pago | anula los recargos de meses posteriores a `paid_on` (P17) | — (decide) | no |
| `GracePeriodExceededPolicy`, `SuspensionThresholdReachedPolicy` | `EnrollmentPaymentStatusFacts` | corrida (paso 6), transición | umbrales de días y cantidad de facturas vencidas para suspender; **no hay umbral de baja** (H4/D-147) | `ILLEGAL_ENROLLMENT_PAYMENT_STATUS_TRANSITION` si se fuerza | sí: `LATE_PAYMENT` |
| `LateFeeDoesNotSuspendPolicy` | hechos de la inscripción | corrida (paso 6) | excluye notas de recargo (P4) | — | no (decisión de Gabriel) |
| `SuspensionDebtFullyPaidPolicy` | hechos de la inscripción | pago, transición | saldó lo adeudado al suspender | — | no |
| `OutstandingDebtBlocksNewEnrollmentPolicy` | alumno | inscripción nueva | sin deuda vencida en ninguna inscripción, si está activa (P2) | `OUTSTANDING_DEBT_BLOCKS_ENROLLMENT` | sí: `LATE_PAYMENT.blockNewEnrollmentsWhenOverdue` |
| `OutstandingDebtBlocksReenrollmentPolicy` | alumno | reinscripción, reactivación, alta | sin facturas emitidas impagas (`PENDING`, `PAYMENT_UNDER_REVIEW`, `OVERDUE`) de inscripciones dadas de baja, de cualquier año (G12) | `OUTSTANDING_DEBT_BLOCKS_REENROLLMENT` | no (decisión de Gabriel) |
| `ScholarshipHolderCannotChooseAnnualUpfrontPolicy` | inscripción | pedido de pago anual, opciones de plan | sin `StudentDiscount` de tipo `SCHOLARSHIP` en `ACTIVE` (G4) | `ANNUAL_UPFRONT_NOT_AVAILABLE_WITH_SCHOLARSHIP` | no (decisión de Gabriel) |
| `ReceiptUploadedByDueDatePolicy` (antes `PaymentUnderReviewBeforeDueDatePolicy`) | comprobante × factura | presentación de comprobante | subido hasta el `dueDate` inclusive y transferencia con fecha ≤ `dueDate`; si no, la factura no se protege (D-154) | — (decide si pasa a `PAYMENT_UNDER_REVIEW`) | no |
| `ReceiptCoversOldestInvoicesFirstPolicy` | comprobante | presentación de comprobante | las facturas elegidas son las más vencidas impagas, en orden, sin saltear ninguna (H11/D-153) | `RECEIPT_MUST_COVER_OLDEST_INVOICES_FIRST` | no |
| `ZeroTotalInvoiceIsPaidPolicy` | factura | emisión | total 0 al emitir, o una nota que la deja en 0 → `PAID` automático (H8/D-150, I3/D-167) | — (decide) | no |
| `NoOverdueDebtForAnnualUpfrontPolicy` | alumno | pedido de pago anual | sin facturas `OVERDUE` en la cuenta (H10/D-152) | `OVERDUE_DEBT_BLOCKS_ANNUAL_UPFRONT` | no |
| `NoOverdueDebtForExamFeePolicy` | alumno | emisión de derecho de examen | sin facturas `OVERDUE` en la cuenta (H10/D-152) | `OVERDUE_DEBT_BLOCKS_EXAM_FEE` | no |
| `AnnualUpfrontRequestWindowPolicy` | inscripción × año lectivo | pedido de pago anual, opciones de plan | hoy ≤ fecha límite del año lectivo (H16/D-156) | `ANNUAL_UPFRONT_REQUEST_WINDOW_CLOSED` | sí: fecha límite por año lectivo |
| `AnnualUpfrontHolderCannotReceiveScholarshipPolicy` | inscripción × año lectivo | otorgamiento de beca | sin pago anual confirmado o esperando pago ese año (H17/D-158) | `SCHOLARSHIP_NOT_AVAILABLE_WITH_ANNUAL_UPFRONT` | no |
| `ScholarshipAppliesOnlyToMonthlyInstallmentsPolicy` | `DiscountDefinition` de tipo `SCHOLARSHIP` | alta de beca | `applicableInvoiceType = MONTHLY_INSTALLMENT` (H14/D-157) | `SCHOLARSHIP_ONLY_FOR_MONTHLY_INSTALLMENTS` | no |
| `LateFeeFrozenAfterWithdrawalPolicy` | factura × mes | corrida (paso 5) | no se emite recargo de meses posteriores a la baja de la inscripción, salvo configuración en contrario (H5/D-148) | `LATE_FEE_FROZEN_AFTER_WITHDRAWAL` (motivo de ítem) | sí: `LATE_PAYMENT.freezeLateFeesOnWithdrawal` (default sí) |
| `RefundApprovedByDirectorPolicy` | `Refund` | devolución | pedida por el alumno, aprobada por el director, mismo medio de pago que el crédito original (H15/D-159) | `FORBIDDEN` (403), `REFUND_METHOD_MISMATCH` | no |
| `CancellationByFullCreditNotePolicy` | nota × factura | nota de crédito | para pasar a `CANCELLED` la nota cubre todo el `outstanding` y la factura no tiene pagos (G1) | `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` | no |
| `CreditNoteApprovedByDirectorPolicy` (reemplaza `DirectorWaiverWithReasonPolicy`) | nota de crédito | nota de crédito | toda nota que reduce deuda tiene motivo (`RETROACTIVE_SCHOLARSHIP`, `BILLING_ERROR`, `CANCELLATION`, `LATE_FEE_ANNULMENT`) y aprobación del director; no existe la condonación (I1) | `CREDIT_NOTE_DIRECTOR_APPROVAL_REQUIRED`, `FORBIDDEN` (403) | no |
| `CheckoutFollowsOldestOverdueOrderPolicy` | checkout | pago en línea | facturas completas, sin saltear una más vencida, monto = suma exacta (G10 (a), D-138) | `CHECKOUT_MUST_FOLLOW_OLDEST_OVERDUE_ORDER` | no |
| `WithdrawalKeepsOutstandingDebtPolicy` | baja | transición (baja voluntaria o por mora) | la baja no emite notas sobre lo impago ni condona (G12) | — (decide; ArchUnit prohíbe llamar `WRITE_OFF` desde los pasos de baja) | no |
| F8/F9 de 18.13 (`TermHasDatesPolicy`, `EnrollmentFeeCountFrozenPolicy`, …) | cambio de configuración | configuración | las de 18.13 | sus códigos | — |
| `EffectiveDateNotRetroactivePolicy`, `SingleOpenProposalPolicy`, `ApproverRolePolicy` (18.14) | versión de configuración | configuración | vigencia ≥ hoy; una propuesta abierta; aprueba director | `RETROACTIVE_EFFECTIVE_DATE`, `PROPOSAL_ALREADY_OPEN`, `FORBIDDEN` | no |
| `LateFeeSettingsCoherencePolicy` | `LatePaymentSettings` | configuración | tasa en 0..100%, tope en meses ≥ 1 o en % > 0, gracia ≥ 0, gracia ≤ días para suspender, facturas para suspender ≥ 1; sin umbrales de baja (D-147); vencimiento de la nota de recargo ≥ 0 días (D-149) | `INVALID_LATE_PAYMENT_SETTINGS` | — |
| `OneBillingRunPerStepAndDayPolicy` | `BillingRun` | corrida nocturna | un paso real por fecha (respaldo: único) | `BILLING_RUN_ALREADY_EXISTS` | no |
| `PreviousStepSucceededForStudentPolicy` | `BillingRunItem` | corrida nocturna | el ítem del mismo alumno en el paso anterior no falló | `PREVIOUS_STEP_FAILED` (motivo de ítem) | no |
| `MonthlyInvoiceRunItemRetryablePolicy` | `MonthlyInvoiceRunItem` | reintento | ítem `FAILED` (job: además `next_retry_at ≤ ahora`) o `RETRIES_EXHAUSTED` (solo manual), de una corrida `REAL` | `MONTHLY_INVOICE_RUN_ITEM_NOT_RETRYABLE` | no |
| `MaxRetryAttemptsPolicy` | `MonthlyInvoiceRunItem` | reintento | `attempts < maxRetryAttempts`; al llegar → `RETRIES_EXHAUSTED` y alerta | `RETRIES_EXHAUSTED` (resultado del ítem) | sí: `ISSUANCE.maxRetryAttempts` (recomendado 5) |
| `RetryBackoffPolicy` | `MonthlyInvoiceRunItem` | reintento | `next_retry_at = fallo + backoff[attempts]` | — (calcula) | sí: `ISSUANCE.retryBackoffHours` (recomendado 1, 3, 6, 12, 24) |
| `MonthlyInvoiceRunItemRetryRolePolicy` | reintento manual | reintento | director o administrativo | `FORBIDDEN` (403) | no |
| `InvoiceStatusConsistentWithAmountsPolicy` | factura abierta | corrida (paso 1) | estado e importes guardados = recalculados | `INCONSISTENT_INVOICE_STATUS` (alerta) | no |
| `DraftInvoiceApproverRolePolicy` | borradores | transición (aprobación en lote) | director o administrativo; borradores todavía `DRAFT` | `FORBIDDEN`, `DRAFT_INVOICES_ALREADY_REVIEWED` | no |

---

## 13. 18.13b

Quedó pausada sin código (P18). Sus partes F8 (congelamiento y coherencia del año lectivo) y F9 (coherencia de la mora) pasan a V2-00 sin cambios; F7 (máquina de estados sobre el enum de 5 valores) se descarta.

---

## 14. Plan de fases

Reemplaza 18.13b, 18.14, 18.15 y la 18.13c propuesta. Estimaciones **sin medir**; referencias: 18.10 ~410k, 18.4 ~500k, 18.13a ~500k, 18.11 ~1,3M. Cortes pensados para un agente Sonnet en ≤ 500k, cada uno con su matriz de escenarios temporales (`MutableClock`) en el PR.

- **Front primero:** antes de V2-04 y V2-11a se hacen los mockups (skill `vidrio-liquido-mockup` + `ux-advisor`) del estado de cuenta con "Pagar", la revisión de transferencias, el pago anual con plazo, la aprobación de borradores en lote y la pantalla de corridas, porque fijan los contratos.
- **P20:** desde V2-01 las tablas de facturación se recrean (sin `LEGACY` ni columnas nulas por historia); el seed demo se regenera en V2-13 (rama `demo/seed-data`). Hasta entonces la demo de facturación queda rota: hay que avisar antes de mergear V2-01.
- **P22:** las Q13–Q25 de 18.14/18.15 se responden al escribir la spec de V2-06 y V2-10.

| Fase | Alcance (una línea) | Depende de | Estimación |
|---|---|---|---|
| **V2-00** Validaciones de configuración | F8 y F9 de 18.13b | 18.13a | ~200k |
| **V2-01** Factura, renglones, estados y cuenta corriente | `StudentCurrentAccount` + `CurrentAccountEntry` (débitos y créditos inmutables, saldo corrido, lock, `CHECK`s), `Invoice` + `InvoiceLine` + estructura de `InvoiceDiscount`, `InvoiceType`, las dos máquinas de estado persistidas con historial y CHECKs (sin `PARTIALLY_PAID`, con `PAYMENT_UNDER_REVIEW`), `charge_key`, recreación de tablas, ArchUnit sin setters | 18.13a | ~480k |
| **V2-02** Emisión sobre el modelo nuevo y renombres | renombres de 3.3, `InvoiceIssuingService` y planificadores escriben borradores con renglones, reversión de la rama UPFRONT de 18.13a, lecturas y DTO, migración de los tests que usan `Invoice` | V2-01 | ~400k |
| **V2-03** Imputación, notas y baja | `PaymentAllocation` de facturas completas a la más vencida (`CurrentAccountAllocationService`), crédito sin imputar y saldo a favor de la cuenta, `CreditNote` con `offset`/crédito libre y cancelación por nota total → `CANCELLED`, `Refund` manual, baja con NC solo por meses posteriores pagados, deuda viva tras la baja + `OutstandingDebtBlocksReenrollmentPolicy`, notas aprobadas por el director, eliminación de `WAIVED` y de la condonación (I1); reversión de `SuspendedEnrollmentClosureService` y de la cancelación en la baja | V2-02 | ~450k |
| **V2-04** Pagos y puerto de pasarelas | `Payment` con máquina e historial, `PaymentGateway` + capacidades + registro, `ManualPaymentGateway` (efectivo, transferencia con comprobante y monto, revocación), sobrepago, contracargo y devolución, `Idempotency-Key` | V2-03 | ~450k |
| **V2-05** Adaptador de Mercado Pago | `MercadoPagoPaymentGateway`, webhook genérico, eventos únicos, checkout de varias facturas, consulta de pendientes | V2-04 | ~300k |
| **V2-06** Configuración versionada y precio versionado | 18.14a + ámbitos de mora (recargo mensual y tope), emisión (modo, ventana, seguir emitiendo con deuda, intentos), saldo a favor, pago anual (plazo); **precio como agregado `Price`/`PriceVersion`** (D-214) en dos entregas propias: V2-06b (modelo, migración de `price_revision`, emisión; en paralelo con V2-06a) y V2-06c (circuito del administrativo y alta de ofertas, D-215) | V2-02 | ~620k (antes ~450k; ~870k con el factor ×1,4 medido) |
| **V2-07** Descuentos | `DiscountDefinition` con `applicableInvoiceType`, `StudentDiscount`, `InvoiceDiscountCalculator` con "solo el mayor" por tipo de factura y cuotas consumidas, migración de becas (solo cuotas; las de matrícula pasan a descuento de matrícula, H14), promociones y cohorte, beca retroactiva por nota | V2-03, V2-06 | ~400k |
| **V2-08** Pago anual a demanda | documento `ANNUAL_UPFRONT` solo con cuotas en `AWAITING_PAYMENT`, elegibilidad sin beca, plazo por pago iniciado y espera de la aprobación, descarte por rechazo, plan anual pendiente/confirmado, baja con pago anual | V2-04, V2-07 | ~300k |
| **V2-09** Mora | paso a vencida (excepto `PAYMENT_UNDER_REVIEW`), recargo mensual sobre el monto original como nota de débito con tope, anulación por fecha de pago, comprobante rechazado que vence con la fecha original, estado de pago de la inscripción, bloqueo por alumno, baja por mora sin cancelar deuda (solo al cierre del cuatrimestre, H4; recargo congelado tras la baja, H5) | V2-03, V2-06 | ~400k |
| **V2-10** Planificador como reglas | parte de 18.15: elegibilidad, matrícula y cuota como conjuntos de reglas, matrícula que habilita como reglas, test de equivalencia | V2-02 | ~300k |
| **V2-11a** Proceso nocturno | `BillingRun`/`BillingRunItem`, `NightlyBillingJob` con los 9 pasos en orden, chequeo de consistencia, aviso de job que no corrió | V2-05, V2-08, V2-09 | ~350k |
| **V2-11b** Emisión mensual y reintentos | `MonthlyInvoiceIssuanceJob` (día 1) con `MonthlyInvoiceRun`/`MonthlyInvoiceRunItem`, `FailedInvoiceRetryJob` con tope y backoff, botón de reintento, control de no duplicados por lock + `charge_key`, modo `REVIEW` con aprobación en lote, simulación, emisión manual | V2-10, V2-11a | ~350k |
| **V2-12** Simulación temporal | 18.12b sobre v2 (línea de tiempo que dispara los tres jobs reales, invariantes reescritos) + propiedades con jqwik (Q23) | V2-11b | ~450k |
| **V2-13** Seed demo v2 | regenerar la demo de facturación con el modelo nuevo (rama `demo/seed-data`) | V2-11b | ~200k |
| **V2-14** Front del alumno | **cuenta corriente: saldo con signo y extracto (fecha, concepto, débito, crédito, saldo)**, pagar facturas completas (más vencida primero), transferencia con monto y estado "en revisión", pago anual con plazo (no ofrecido a becados), historial de pagos y rechazos | V2-05, V2-08 | ~320k |
| **V2-15** Front de gestión: cobranza y corridas | **saldo de la cuenta corriente en el listado de alumnos y extracto en el legajo**, revisión de transferencias, pagos pendientes, contracargos y devoluciones, notas de crédito (cancelación por NC total), aprobación de notas de crédito por el director, borradores en lote, corridas con reintentos | V2-11b | ~420k |
| **V2-16** Front de gestión: configuración y descuentos | 18.14b + catálogo de descuentos, aprobaciones, otorgamiento de becas | V2-07 | ~350k |
| **V2-17** (opcional) Adaptador dLocal | `DLocalPaymentGateway`, cuando se contrate la pasarela en USD | V2-04 | ~250k |

**Total ~6,45M tokens** sin V2-17 (~6,7M con ella), sin medir. **Actualización 7 de octubre de 2026:** el precio como agregado propio (D-214, D-215) suma ~170k a V2-06 → **~6,62M** sin V2-17 (~6,87M con ella). Contra la versión anterior (~5,6M) suben: el puerto de pasarelas (+~100k), el pago anual a demanda como fase propia (+~300k), la máquina de cobro persistida con chequeo de consistencia (+~50k), el seed demo (+~200k) y la separación de emisión y reintento en jobs propios (V2-11 se parte en dos, +~250k); bajan los descuentos (sin acumulación, −~50k). Camino crítico: V2-01 → V2-02 → V2-03 → V2-04 → V2-05 → V2-11a → V2-11b → V2-12. V2-00, V2-06, V2-10 pueden intercalarse; V2-06 en paralelo con V2-03/V2-04 solo si el orquestador serializa los números de migración.

**Cambio de alcance 6 de octubre de 2026 (G1–G14).** No cambia el corte en fases. La cuenta corriente (G14) entra en V2-01 (+~30k) y sus pantallas en V2-14/V2-15 (+~40k); la eliminación del pago parcial (G10) simplifica V2-01, V2-03 y V2-04 (−~30k); la deuda viva tras la baja, la política de reinscripción y la condonación del director pasan a V2-03, y la reversión de la cancelación en la baja también (sin costo neto apreciable). Total revisado **~6,5M** sin V2-17, sin medir.

---

## 15. Preguntas abiertas

Actualizada el 6 de octubre de 2026 (segunda ronda). Todas las N anteriores quedaron resueltas: las de negocio con §2.3 (G1–G14) y §2.4 (H1–H17), y las técnicas N7–N10 con la propuesta de abajo.

### 15.1 Resolución técnica de N7–N10 (H13)

- **N7 — Disputa de un pago.** Atributo `disputeOpenedAt` (y `disputeClosedAt`) en `Payment`, con el pago todavía `APPROVED`, más una fila en `PaymentStatusChange` con el estado crudo del proveedor (`in_mediation`). No se agrega un estado `DISPUTED`: una disputa no mueve la cuenta ni las facturas; si termina en contracargo, recién ahí pasa a `CHARGED_BACK`. Mantiene la máquina de 6.3 sin un estado que no tiene efecto contable.
- **N8 — Nombres.** `StudentDiscount` (descuento otorgado a una inscripción; "Application" ya significa solicitud de admisión en el repo) y `BillingRun`/`BillingRunItem` (corrida nocturna), con `MonthlyInvoiceRun`/`MonthlyInvoiceRunItem` para la emisión mensual.
- **N9 — Método del caso de uso.** Se respeta la estructura de `docs/context/backend.md` (interfaz `VerbNounUseCase` con un solo método, implementación `VerbNounService` con `@UseCase`, `VerbNounCommand` si hay 2+ parámetros) y el método se llama **igual que la interfaz sin el sufijo**: `ApproveBankTransferPaymentUseCase.approveBankTransferPayment(command)`, `WaiveInvoiceDebtByDirectorUseCase.waiveInvoiceDebtByDirector(command)`. Cumple las dos reglas: es nombre de dominio (no `execute()`) y es acción + objeto. Hay que actualizar el ejemplo de `backend.md` (`login`, `withdraw`, `create`) en la fase V2-02; los casos de uso existentes no se renombran retroactivamente.
- **N10 — Comprobante, recibo e imputación.** `BankTransferReceipt` = comprobante que sube el alumno; `PaymentReceipt` queda reservado para el recibo que emite el instituto; `PaymentAllocation` = "esta factura quedó pagada completa con el crédito de la cuenta" (con G14 ya no tiene origen por pago, así que el nombre no confunde).

### 15.2 Lo que sigue abierto

Con la tercera ronda (§2.5) quedaron resueltas D-161, N27, N28, N29 (esta como default técnico) y la contradicción 18. **No quedan preguntas de negocio abiertas en esta propuesta**, salvo las Q13–Q25 de 18.14/18.15 (P22, D-162), que se responden al escribir V2-06 y V2-10.

Todas las preguntas hechas a Gabriel, con sus respuestas literales, están en la Bitácora de preguntas del [[Registro de decisiones de facturación]].

---

## Correcciones 9-oct

Respuestas de Gabriel a la Definition of Ready del 9 de octubre de 2026 ([[Registro de decisiones de facturación]], D-236 a D-295). Lo que sigue corrige esta propuesta; donde choque con el texto de arriba, gana esta nota.

### §8.10 corregido: recargo mensual y anulación (D-243, D-239, D-290)

La fecha que cuenta para la mora en una transferencia es la **fecha de subida del comprobante**, que es cuando se genera el pago: no existe una solicitud de pago sin comprobante (D-243). El ejemplo anterior anulaba los dos recargos de una transferencia "del 10/3" subida tarde, y eso estaba mal.

1. Cuota de marzo 80.000,00, vence 12/3, gracia 5. El 18/3 la cuota pasa a `OVERDUE` y se emite la nota de débito `LATE_FEE:102:2027-03` por 4.000,00 (5 % del precio de lista, D-151).
2. El 18/4, sin pago: segunda nota `LATE_FEE:102:2027-04` por 4.000,00. **No hay tope** (D-239): sigue todos los meses mientras la cuota esté impaga, hasta que la baja por mora o el fin de la inscripción la congele (D-148, D-293).
3. El alumno **sube el comprobante el 10/4** (transferencia del 10/4) y el administrativo lo aprueba el 20/4 con fecha verificada 10/4. La cuota pasa a `PAID`. **El recargo de marzo (emitido el 18/3, antes de la subida) se mantiene** (D-154, D-186). **El de abril (emitido el 18/4, después de la subida) se anula automáticamente** con nota de crédito `LATE_FEE_ANNULMENT`, sin pedido al director y auditada con el pago que la causó (D-290). Si el comprobante se rechaza, quedan los dos.
4. Si el comprobante se hubiera subido el 11/3 (antes del vencimiento, con transferencia en plazo), la cuota habría quedado en `PAYMENT_UNDER_REVIEW` y no habría habido recargos (G7, 8.14). Si la fecha verificada en el banco fuera posterior al vencimiento, la protección se pierde aunque el alumno haya declarado otra (D-259).
5. El recargo **no suspende**: suspende solo la cuota impaga a fin de mes, y para levantar la suspensión hay que dejar la cuenta en 0, recargos incluidos (D-241, D-292).

En el diagrama de §8.4, `annulLateFeesIssuedAfterPaymentDate(cuenta, fechaTransferencia)` pasa a usar **la fecha de subida del comprobante**.

### Precio y promoción (D-240, D-295)

Reemplaza la parte de §4.8 que trataba todo como "descuentos" del mismo tipo:

- **Precio (`Price` / `PriceVersion`, V2-06b, §4.13):** precio base (de lista) **menos un descuento de marketing opcional** (en % o fijo, igual para todos, pensado para publicidad) **= precio final**. Ejemplo: lista 100.000,00, descuento 50 % → final 50.000,00. El descuento es parte de la versión del precio (inmutable; cambiarlo es una versión nueva) y queda registrado en el renglón de la factura para medir lo resignado.
- **Promoción (V2-07):** entidad aparte que se aplica **sobre el precio final**, en % o monto fijo. Tipos: beca, pago anual, forma de pago (efectivo, cupón) y promoción de cohorte o de marketing con cupo. **Una sola promoción por alumno y factura.**
- **Cuál gana (D-295):** la más favorable, es decir la que deja el menor precio final en pesos para esa cuota. Si empatan en ahorro: beca > cohorte > pago anual > forma de pago, y después la otorgada primero. Se guarda la foto de la elegida (cuál, % o monto, fecha) y no se recalcula salvo un hecho explícito. Si el cupo se agotó, cae a la siguiente elegible.
- **Cupo = presupuesto en personas.** Costo estimado = % × precio final × cuotas × cupo (por ejemplo, 100 promociones de 3 cuotas al 10 % = 10 % del precio × 3 × 100). Al agotarse, deja de aplicarse a inscripciones nuevas y se avisa al director; quienes ya la tenían la conservan.
- **Cupones** que el alumno usa al pagar: feature nueva, backlog (fuera de V2-07).
- **Becas:** por rango de meses, sin retroactivo (rigen desde la próxima cuota a emitir) y sin correr los meses perdidos (D-238, D-282). El ejemplo de §8.12 (beca retroactiva con NC) queda **sin efecto**: si hay que compensar algo ya emitido, es una NC por error de facturación aprobada por el director.
- **Pago anual:** si el alumno pagó el año por adelantado, en la baja o en el egreso no se le devuelve ni acredita nada; lo acepta explícitamente antes de pagar (D-236). Corrige §8.6 y §8.9 en ese punto.
- **Abierto:** la base del recargo ("precio de lista sin descuento", D-151) con D-240: ¿precio base o precio final? Se pregunta antes de V2-09b.
