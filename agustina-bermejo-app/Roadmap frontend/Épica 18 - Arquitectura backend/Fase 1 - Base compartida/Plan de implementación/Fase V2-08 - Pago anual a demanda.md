---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-08 — Pago anual a demanda

Fase del [[Propuesta - Motor de facturación v2]] (§4.9, §8.9, P13, G4–G6). El alumno de una **carrera** pide pagar el año lectivo completo: se arma **una** factura `ANNUAL_UPFRONT` con una cuota por mes y el descuento anual, queda **esperando el pago** un plazo corto y, si el pago se inicia a tiempo y se aprueba, se emite y el alumno queda con el plan anual; si no, se descarta y sigue en mensual. Hoy no existe nada de esto: el plan anual de carrera está bloqueado con 409 (D-191) y la factura anual solo se ensaya en tests.

**Valor de la fase:** *el alumno pide pagar el año completo con un plazo de pago y el staff ve el pedido; el descuento anual se aplica según la política (D-298, D-295).*

Obligatorios: [[Arquitectura y patrones - Motor de facturación v2]] (subdominio `billing.annualupfront`, pipeline de 4 etapas, cuatro lugares de validación, ArchUnit) y [[Estrategia de pruebas - Motor de facturación v2]] (matriz, invariantes, PIT 90 %, jqwik, `@Tag`, `MutableClock`). Convenciones: [[Plan de implementación - Base compartida]]. Reglas: [[Registro de decisiones de facturación]] (manda sobre esta spec). Código citado: `origin/develop` `50f5bdc6` (28-oct-2026), rutas relativas a `backend/src/main/java/com/red_escuela/backend/`. Migraciones: el último número en develop es **V150** (`V150__collection_reminder_run.sql`) y en master **V110**; mirar de nuevo `origin/develop` y `origin/master` antes de crear cada una.

## Entregas

Seis paquetes de ≤100k (estimación **base**; la convención de las fases anteriores es ×1,5 para el presupuesto). Cada uno entrega algo que se ve o se prueba solo. Las dos primeras filas son el valor pedido; las demás cierran el ciclo de vida.

| Paquete | Qué se ve al mergear | Migración | Depende de | Base |
|---|---|---|---|---|
| **V2-08a** Elegibilidad y presupuesto | El alumno (y el staff, por inscripción) consulta si puede pedir el año, **por qué no** (beca, deuda vencida, fuera de fecha, ya hay un pedido) y **cuánto pagaría**: 10 cuotas, descuento anual aplicado y total. Sin escribir nada | no | V2-07 (catálogo y selección), V2-09 (deuda vencida) | ~70k |
| **V2-08b** Pedido del año y vista del staff | El alumno **pide** el año aceptando la condición de D-236: nace la factura `ANNUAL_UPFRONT` en `AWAITING_PAYMENT` con plazo, el descuento ganador y los meses reservados. Alumno y staff **ven el pedido** (estado, plazo, total, descuento) | sí (V151 o la siguiente libre) | 08a | ~100k |
| **V2-08c** Pago iniciado, emisión y confirmación | El alumno sube el comprobante de transferencia (o el staff registra el efectivo) **por el total del anual**; la factura espera la aprobación aunque pase el plazo; al aprobarse se **emite, se imputa (`PAID`) y el plan queda confirmado**; si se rechaza, se descarta | no (o mínima) | 08b, V2-04 | ~100k |
| **V2-08d** Vencimiento, descarte y plan anual vigente | El pedido sin pago iniciado **se descarta al vencer el plazo** y el alumno vuelve a mensual; los meses reservados no se emiten mientras espera; con el plan confirmado no se puede volver a mensual (D-168) ni otorgar una beca (D-158) | no | 08b (08c para la rama confirmada) | ~75k |
| **V2-08e** Aviso 24 h antes del plazo | El alumno que no pagó recibe un aviso (in-app + mail) 24 h antes de que venza el plazo (D-349) | no | 08b, V2-18 | ~55k |
| **V2-08f** Front del alumno y del staff | Pantalla "Pagar el año" en la cuenta del alumno (V2-14) y la lista de pedidos en la ficha de la inscripción (V2-16). **Hace falta mockup** (ver "Mockup especificado") | no | 08b…08d; mockup aprobado por `ux-advisor` antes | ~100k |

Total ≈ 500k base → **~750k con ×1,5**, más revisión independiente de 08b y 08c (mueven plata: emisión, imputación, cupo de promociones). La propuesta original estimaba 300k: la diferencia sale de partir en paquetes, de la integración con el pago de V2-04 (que dejó el pago del anual para esta fase), del cupo/consumo del descuento y de la aceptación de D-236.

Orden: 08a → 08b → (08c ∥ 08d) → 08e → 08f. 08d puede empezar tras 08b: su rama "plan confirmado" se prueba con un pedido confirmado armado por fixture hasta que 08c esté mergeado.

## Depende de

- **V2-01** (mergeado): `Invoice` con tipo `ANNUAL_UPFRONT` (`billing/invoice/domain/Invoice.java:62`, `MAX_ANNUAL_UPFRONT_LINES = 10`; `:257-266` `submitDraftForPayment`, solo `ANNUAL_UPFRONT`), `InvoiceFactory.createAnnualUpfrontInvoiceDraft` (`InvoiceFactory.java:20-27`), máquina de estados `DRAFT → AWAITING_PAYMENT → ISSUED | DISCARDED` (`InvoiceDocumentStatusStateMachine.java:22-26`), `ck_invoice_awaiting_payment_has_deadline` (`V91__billing_v2_invoice_and_current_account.sql:90`), `InvoiceDiscardedEvent` y `discardDraftInvoice` (libera `chargeKeyReleasedAt` por renglón).
- **V2-02c** (mergeado): emisión con enriquecimiento de descuento. **Hoy no arma la anual**: `InvoiceDraftAssembler.createDraftOfType` lanza `IllegalStateException` para `ANNUAL_UPFRONT` (`billing/invoice/operation/InvoiceDraftAssembler.java:39`).
- **V2-04** (mergeado): `Payment` con `startedAt` (`billing/payment/domain/Payment.java:105`, `V104__billing_v2_payment_model.sql:25`), comprobante de transferencia (`SubmitBankTransferReceiptOperation`), efectivo (`RegisterCashPaymentOperation`), aprobación (`ApprovePendingBankTransferPaymentOperation`), `ReceiptInvoiceFact` con bandera `issued` (`payment/domain/ReceiptInvoiceFact.java:12`). **Completa:** el "pago iniciado cuenta como pago del anual" que V2-04 dejó en `parcial (V2-08)` (D-155, fila de la fase V2-04).
- **V2-06a/a2** (mergeado): `AnnualUpfrontSettings(requestDeadline, paymentDeadlineHours)` versionada por programa y año lectivo (`billing/configuration/domain/AnnualUpfrontSettings.java:5`), `BillingConfigurationReader.findAnnualUpfrontSettingsEffectiveOn` (`:107`), `AnnualUpfrontSettingsCoherencePolicy` (`:15`: plazo ≥ 1 h, fecha límite ≤ inicio del año lectivo). Cubre D-155 y D-156.
- **V2-07** (mergeado en su mayor parte): tipo `ANNUAL_UPFRONT` en el catálogo (`DiscountDefinitionType`), regla "la promoción anual solo aplica a la factura anual" (`DiscountDefinitionCoherencePolicy.java:42`), ranking con `typeRank` anual = 3 (`InvoiceDiscountCandidate.java:67`), `DiscountConsumptionService`, `ReleasedDiscountConsumption`, `AnnualUpfrontCoverageReader` (`billing/discount/service/AnnualUpfrontCoverageReader.java:20`, lado D-158 al otorgar una beca). **Falta** (verificado): una estrategia de candidatos para promociones anuales (las estrategias hoy son beca, cohorte, ingreso), el origen `ANNUAL_UPFRONT_REQUEST` en `StudentDiscountOrigin` (hoy solo `DIRECT_GRANT`, `COHORT_ACQUISITION`, `COHORT_ENTRY_CONFIGURATION`) y la Policy D-130 del lado de elegir el plan (no existe `ScholarshipHolderCannotChooseAnnualUpfrontPolicy`).
- **V2-09** (mergeado en parte): deuda vencida. La Policy de bloqueo `AnnualUpfrontBlockedByOverdueDebtPolicy` está prevista en [[Fase V2-09 - Mora]] (fila de la tabla de Policies) pero **no existe todavía** en develop; hoy hay `InvoiceQueryService.hasOverdueDebt(studentId)` (`billing/service/InvoiceQueryService.java:146`) y `OverdueDebtFactsQuery`. 08a decide cuál usar con D-292 (los recargos vencidos cuentan) y lo deja probado.
- **V2-10** (mergeado): planificador como policies. 08d agrega la decisión `ANNUAL_UPFRONT_AWAITING_PAYMENT` (lo anticipa [[Fase V2-10 - Planificador como policies]]).
- **V2-18** (para 08e): puerto de mail y registro de avisos.

**Lo que completa:** D-130 y D-302 (lado de elegir el plan), D-131 (la factura anual real), D-152/D-292 (el bloqueo por deuda al pedir), D-155/D-156, D-168, D-198, D-236 (aceptación al pedir), D-298/D-295 (descuento anual como promoción), D-349 (aviso). Deja a **V2-03c2** la baja con anual (D-248, D-399; ver Riesgos R-06) y a **V2-11a** el paso nocturno que llame al vencimiento de 08d.

**Queda sin resolver** (y quién lo retoma):
- Pasarela online para el anual: desactivada por D-226; cuando exista (V2-05/V2-17) el `Payment` creado en la pasarela cuenta como pago iniciado con la misma regla (08c deja el punto de extensión y el caso probado con un gateway de prueba).
- Pago único de **cursos**: no es de esta fase (ver Q8-8): D-361…D-364 lo mueven a V2-05 (`InvoiceType.COURSE_SINGLE_PAYMENT`, [[Fase V2-05 - Pasarela multi-proveedor y pago único de cursos]]). D-408 sigue vigente: el pago único de curso no cuenta como anual para D-130/D-158.
- Borrado físico de `payment_plan_option`/`payment_plan_selection` para cursos: depende de V2-05 (mismas tablas).
- Pantalla de configuración del anual (fecha límite, plazo): V2-16.

## Decisiones que implementa

| ID | Qué hace esta fase | Implementación al mergear |
|---|---|---|
| D-044, D-131 | Pago a demanda, **una factura solo con cuotas** (un renglón por mes del año lectivo) + descuento anual; la matrícula se factura aparte por su circuito y el descuento anual no la alcanza | `implementada` (08b) |
| D-132 | Reemplazada por D-155 | sin código |
| D-155 | Plazo: cuenta el pago **iniciado** en plazo (comprobante subido en plazo con transferencia con fecha dentro del plazo; pago de pasarela creado en plazo); la factura espera la aprobación aunque tarde más; rechazo → descarte → mensual | `implementada` (08c, 08d); pasarela `parcial` por D-226 |
| D-156 | Solo hasta la fecha límite configurable del año lectivo; después 409 `ANNUAL_UPFRONT_REQUEST_WINDOW_CLOSED` y la opción no se muestra | `implementada` (08a) |
| D-130, D-302, D-388 | Con beca activa no se ofrece el anual; 409 `ANNUAL_UPFRONT_NOT_AVAILABLE_WITH_SCHOLARSHIP` | `implementada` (08a) |
| D-158 | Con anual esperando pago o confirmado no se otorga beca ese año (la Policy del otorgamiento ya existe; 08d completa la lectura con el pedido nuevo) | `implementada` (08d) |
| D-152, D-292 | Con deuda vencida (recargos incluidos) 409 `OVERDUE_DEBT_BLOCKS_ANNUAL_UPFRONT` | `implementada` (08a) |
| D-168 | Con el anual confirmado no se vuelve a mensual: 409 `ANNUAL_UPFRONT_PLAN_CANNOT_BE_CHANGED` | `implementada` (08d) |
| D-198 | Un documento en `AWAITING_PAYMENT` no admite cambios de renglones (409); se descarta y se pide de nuevo | `implementada` (08b, ya garantizada por la celda de la máquina; se prueba) |
| D-236 | **Antes de pagar el año el alumno acepta explícitamente** que si se da de baja o egresa antes de diciembre no se le devuelve ni acredita nada; la aceptación queda con fecha, usuario y texto aceptado. Sin aceptar: se rechaza | `implementada` (08b); la baja y el egreso sin NC son de V2-03c1 |
| D-298, D-295, D-323, D-385 | El descuento anual es una **promoción del catálogo** (tipo `ANNUAL_UPFRONT`, % o monto, vigencia, cupo opcional); compite solo con las promociones que aplican a la factura anual; gana la más favorable en pesos; empate: tipo → prioridad → la otorgada primero; foto guardada, no se recalcula | `implementada` (08a, 08b) |
| D-240 | Cupo en cantidad de personas; al agotarse corta para pedidos nuevos y avisa al director | `implementada` para el tipo anual (08b) |
| D-075, D-076, D-099, D-171 | Descuento como objeto con monto positivo, recortado a la base, HALF_UP por renglón, total ≥ 0 | `implementada` (regresión) |
| D-191 | Hasta ahora "no disponible" (409 `ANNUAL_UPFRONT_NOT_AVAILABLE`) | **`reemplazada`** al mergear 08b: se borra `AnnualUpfrontAvailableForProgramPolicy` y su 409 |
| D-349 | Aviso 24 h antes del vencimiento del plazo si no pagó | `implementada` (08e) |
| D-408 | El pago único de curso no cuenta como anual | `vigente` (sin cambios; ver Q8-8) |
| D-110, D-114 | Solo `ADMINISTRATIVO`/`DIRECTOR` ven pedidos de otros; preceptor y docente no | `implementada` |

## Flujos (spec funcional)

### F1. Consultar si puedo pagar el año y cuánto pagaría (08a; D-156, D-130, D-302, D-152, D-292, D-298, D-295)

1. El alumno abre su inscripción a la carrera y toca "Pagar el año". El sistema calcula, sin guardar nada: **si puede pedirlo**, y si no, **el motivo** (uno solo, el primero que aplica, en el orden de la lista de Policies de abajo); el **plazo** que tendría para pagar; las **cuotas** (un renglón por mes del año lectivo con su precio final); el **descuento anual** ganador (nombre, % o monto y ahorro) o "sin descuento"; y el **total**.
2. El staff (administrativo o director) ve lo mismo desde la ficha de la inscripción.

Criterios de aceptación:
- Dado una fecha límite el 28-feb-2027, cuando el alumno consulta el 27-feb, entonces `eligible = true`; cuando consulta el 1-mar, entonces `eligible = false` con `ANNUAL_UPFRONT_REQUEST_WINDOW_CLOSED` (D-156).
- Dado un alumno con una beca `ACTIVE` en la inscripción, cuando consulta, entonces `eligible = false` con `ANNUAL_UPFRONT_NOT_AVAILABLE_WITH_SCHOLARSHIP`; con la beca revocada, `true` (D-130).
- Dado un alumno con la cuota de abril `OVERDUE` (o solo un recargo vencido), cuando consulta, entonces `OVERDUE_DEBT_BLOCKS_ANNUAL_UPFRONT`; cuando paga, `true` (D-152, D-292).
- Dado un pedido ya esperando pago, cuando consulta, entonces `ANNUAL_UPFRONT_PAYMENT_ALREADY_REQUESTED` y se devuelve ese pedido.
- Dado un año con 10 cuotas de 80.000,00 y una promoción anual del 10 %, cuando consulta, entonces 10 renglones de 80.000,00 con descuento de 8.000,00 cada uno y total 720.000,00; sin promoción vigente, total 800.000,00 y `discount = null` (ver Q8-2).
- Dado una promoción anual del 10 % y otra de 70.000,00 fijos por la factura, cuando consulta, entonces gana la de mayor ahorro en pesos por renglón (D-295); con ahorro igual gana el tipo y después la prioridad (D-323).
- La consulta no crea factura, no consume cupo ni mueve la cuenta.

### F2. Pedir el año (08b; D-044, D-131, D-236, D-298, D-198)

1. El alumno ve el presupuesto de F1, **marca la casilla** con el texto de D-236 y confirma "Pedir pago anual".
2. El sistema vuelve a validar todo bajo lock (F1), arma **una factura `ANNUAL_UPFRONT` con un renglón por mes del año lectivo y el descuento ganador por renglón**, la deja en `AWAITING_PAYMENT` con `payment_deadline = ahora + paymentDeadlineHours`, **reserva el cupo** de la promoción ganadora y guarda el pedido con la aceptación.
3. Mientras espera, la factura **no mueve la cuenta corriente** y los meses reservados no se emiten mensualmente (F5).
4. El alumno ve el pedido con su plazo y el total, y cómo pagarlo (F3). El staff ve el pedido en la ficha de la inscripción y en la lista de pedidos.

Criterios de aceptación:
- Dado un alumno elegible que pide el 2-mar-2027 10:00 con plazo de 48 h, cuando confirma con la casilla marcada, entonces existe una factura `ANNUAL_UPFRONT` en `AWAITING_PAYMENT` con 10 renglones `MONTHLY_INSTALLMENT` (2027-03 a 2027-12), `payment_deadline` 2027-03-04 10:00, el descuento por renglón, **sin renglón de matrícula**, y la cuenta corriente sin movimientos (D-131).
- Dado el mismo caso sin marcar la casilla, entonces 400 `ANNUAL_UPFRONT_TERMS_NOT_ACCEPTED` y no se crea nada; marcándola, el pedido guarda fecha, usuario y texto aceptado (D-236).
- Dado un pedido esperando pago, cuando el alumno pide otro de la misma inscripción y año, entonces 409 `ANNUAL_UPFRONT_PAYMENT_ALREADY_REQUESTED` (también con dos pedidos simultáneos: uno gana, el otro recibe el 409).
- Dado un documento `AWAITING_PAYMENT`, cuando se intenta cambiar sus renglones, entonces 409 (D-198).
- Dado una promoción anual con cupo 1 y dos alumnos que piden a la vez, entonces uno recibe el descuento y el otro compite por la siguiente elegible o paga sin descuento; nunca el cupo queda en negativo (D-240, D-295).
- Dado cualquiera de los bloqueos de F1, cuando el alumno pide igual (cliente desactualizado), entonces recibe el mismo 409 que muestra la consulta y no se crea nada.
- Dado un alumno de otra inscripción, cuando intenta pedir por ella, entonces 403 (propiedad).

### F3. Iniciar el pago dentro del plazo y esperar la aprobación (08c; D-155, D-138, D-154)

1. El alumno paga el **total exacto** del anual (sin pagos parciales, D-138). Con la pasarela desactivada (D-226) el medio es la **transferencia**: sube el comprobante con monto, fecha y número de operación. El staff puede además registrar un **efectivo** del alumno (ver Q8-4).
2. **Cuenta como pago iniciado** si el comprobante se sube **dentro del plazo** y la transferencia tiene **fecha dentro del plazo** (misma regla que D-154). Un comprobante subido después del plazo, o con transferencia posterior al plazo, se rechaza al subirlo y el pedido sigue su curso hacia el vencimiento.
3. Con un pago iniciado a tiempo el pedido pasa a "en revisión" y **espera la aprobación aunque tarde más que el plazo**: el vencimiento no lo descarta.
4. El staff aprueba el comprobante por el total: la factura se **emite** (número, fecha, débito en la cuenta), el crédito del pago la cubre, queda `PAID` y el pedido `CONFIRMED`; el alumno queda con el plan anual del año.
5. Si el staff **rechaza** el comprobante (o lo revoca antes de aprobarse), la factura se **descarta** con motivo, se liberan los meses y el alumno vuelve a mensual; puede volver a pedir el año si la fecha límite (D-156) lo permite.

Criterios de aceptación:
- Dado un pedido del 2-mar 10:00 con plazo de 48 h, cuando el alumno sube el 3-mar un comprobante de una transferencia del 3-mar por el total, entonces cuenta y el pedido queda en revisión; cuando el staff lo aprueba el 6-mar, entonces la factura se emite con fecha 6-mar, queda `PAID` y el pedido `CONFIRMED` (D-155).
- Dado el mismo pedido, cuando el alumno sube el 5-mar el comprobante de una transferencia del 3-mar, entonces no cuenta (400 con el código de comprobante tardío) y el documento se descarta al vencer el plazo (D-155).
- Dado un comprobante por un monto distinto del total del anual, entonces se rechaza al subirlo (D-138, sin parciales).
- Dado un comprobante iniciado en plazo y rechazado el 6-mar, entonces la factura queda `DISCARDED` con motivo, los renglones liberan su `charge_key` y el pedido `DISCARDED` (`PAYMENT_REJECTED`).
- Dado un comprobante aprobado y luego revocado por error (D-262), entonces se aplica el circuito de reversión de V2-04 sobre una factura ya emitida: la anual vuelve a impaga y **no** se descarta (ya está emitida).
- Dado un pedido ya vencido y descartado, cuando el alumno intenta pagarlo, entonces 409 `ANNUAL_UPFRONT_PAYMENT_EXPIRED` ("podés volver a pedirlo").
- El monto, la fecha y la moneda del pago se verifican como en V2-04; el crédito del pago y la imputación a la anual ocurren en la misma transacción que la emisión.

### F4. Plazo vencido sin pago (08d; D-044, D-155)

Cuando pasa `payment_deadline` y el pedido **no tiene ningún pago iniciado**, el sistema descarta el documento (`DEADLINE_EXPIRED`), libera los meses y el cupo, y el alumno sigue en mensual. No hay nota de crédito (nunca se emitió). El alumno puede pedirlo de nuevo si la fecha límite lo permite.

Criterios de aceptación:
- Dado un pedido con plazo hasta el 4-mar 10:00 sin pagos, cuando corre el vencimiento a las 10:01, entonces `DISCARDED` (`DEADLINE_EXPIRED`), `charge_key` liberadas, cupo devuelto, `InvoiceDiscardedEvent` publicado y la cuenta intacta.
- Dado el mismo pedido con un comprobante iniciado a tiempo y pendiente, cuando corre el vencimiento, entonces no se toca.
- Dado el vencimiento ejecutado dos veces o por dos instancias, entonces el resultado es el mismo y no hay doble liberación (idempotente, ShedLock).
- Dado un descarte, cuando la corrida mensual del día 1 pasa, entonces emite las cuotas de los meses liberados con el flujo normal.

### F5. Mientras espera y una vez confirmado (08d; D-168, D-158, D-198)

- Mientras el pedido espera pago, la emisión mensual **saltea** esos meses para ese alumno (`NOT_APPLICABLE` con `ANNUAL_UPFRONT_AWAITING_PAYMENT`): las claves ya están tomadas, no se emite doble.
- Con el anual **confirmado**, no se emiten cuotas mensuales de los meses cubiertos, el alumno no puede pasar a mensual (409 `ANNUAL_UPFRONT_PLAN_CANNOT_BE_CHANGED`) y no se le otorga una beca ese año (el otorgamiento ya devuelve `SCHOLARSHIP_NOT_AVAILABLE_WITH_ANNUAL_UPFRONT`, que ahora también mira el pedido esperando o confirmado).
- Al año siguiente el alumno **vuelve a elegir** (D-040): el pedido es por año lectivo; sin pedido nuevo, el planificador lo emite mensual.

Criterios de aceptación:
- Dado un pedido esperando pago de 2027, cuando corre la emisión del día 1 de marzo, entonces la inscripción queda `NOT_APPLICABLE` con ese código y no se emite la cuota de marzo.
- Dado un anual `CONFIRMED`, cuando el alumno pide pasar a mensual en junio, entonces 409 `ANNUAL_UPFRONT_PLAN_CANNOT_BE_CHANGED`.
- Dado un anual esperando o confirmado, cuando el administrativo propone una beca para ese año, entonces 409 `SCHOLARSHIP_NOT_AVAILABLE_WITH_ANNUAL_UPFRONT` (D-158).
- Dado el año lectivo 2028 sin pedido, entonces el planificador emite mensual.

### F6. Aviso antes de que venza el plazo (08e; D-349)

El alumno cuyo pedido sigue esperando pago y sin pago iniciado recibe, **24 h antes** de `payment_deadline`, un aviso (in-app + mail) con el plazo, el total y cómo pagar. Si ya inició el pago, no se avisa. Si el plazo es menor a 24 h, no hay aviso (el aviso de creación del pedido ya dice el plazo).

Criterios de aceptación:
- Dado un pedido con plazo hasta el 10/2 18:00, cuando son las 18:00 del 9/2 y no pagó, entonces recibe el aviso; si ya pagó o inició el pago, no (D-349).
- Dado el aviso ya enviado, cuando el job corre de nuevo, entonces no se duplica (registro de entrega).
- Dado un pedido descartado, entonces no recibe aviso.

## Patrón de diseño usado

- **Operación del pipeline de 4 etapas (reutiliza V2-00c2)** — `RequestAnnualUpfrontCommand`/`RequestAnnualUpfrontOperation` (`ANNUAL_UPFRONT_REQUEST`, ya listada en [[Arquitectura y patrones - Motor de facturación v2]] §3) y `DiscardAnnualUpfrontRequestOperation` (vencimiento, rechazo): validación de contexto → enriquecimiento (candidatos de descuento, sin lock) → procesamiento atómico bajo lock de cuenta → publicación del evento. Es el mismo camino que toda operación que mueve dinero o estado de factura; no se inventa uno propio.
- **State Machine por tabla (reutiliza `StateTransitionTable` de V2-01)** — `AnnualUpfrontRequestStatusStateMachine` para el pedido, declarativa, con celdas ilegales = 409. Evita `if`s de estado dispersos entre el job, el pago y la baja.
- **Policy / Specification (reutiliza el catálogo de Policies, lugar (b))** — la elegibilidad es un `PolicySet<AnnualUpfrontRequestCheck>` ordenado (`evaluateRulesUntilFirstViolation`): cada regla de negocio (ventana, beca, deuda, ya pedido) es una clase con su `@PolicyRule(decisions=…)`; la consulta de 08a y el pedido de 08b usan **el mismo** `PolicySet` (una sola fuente de verdad: la pantalla nunca ofrece lo que el pedido rechaza).
- **Strategy por origen (reutiliza `InvoiceDiscountCandidateStrategy` de V2-02c/V2-07)** — `AnnualUpfrontDiscountCandidateStrategy` aporta los candidatos de tipo pago anual al `InvoiceDiscountCalculator` existente; el ranking (D-295/D-323/D-385) no se toca.
- **Factory (reutiliza `InvoiceFactory`)** — `createAnnualUpfrontInvoiceDraft` ya arma el agregado con N renglones y descuentos por número de renglón; 08b agrega solo el *assembler* que le alimenta los datos.
- **Observer por eventos de dominio (reutiliza Modulith + registro de eventos V2-00c1)** — `AnnualUpfrontRequestedEvent`, `AnnualUpfrontConfirmedEvent`, `AnnualUpfrontDiscardedEvent`. El módulo de pagos publica `PaymentApprovedEvent`/`BankTransferReceiptRejectedEvent` y `billing.annualupfront` reacciona; así `payment` no conoce al anual (ArchUnit: sin dependencia `payment → annualupfront`; la integración va por un *port* `AwaitingPaymentDocumentPort` que implementa `annualupfront`).
- **Idempotency Key (reutiliza V2-04)** — el pedido y la subida del comprobante del anual llevan `Idempotency-Key`; reintento del cliente = misma respuesta.
- **Sin patrón nuevo para el vencimiento:** es un *use case* directo invocado por un job fino (`@Scheduled` + `@SchedulerLock`, como `ExpireAuthorizationRequestsJob`); V2-11a lo llama como un paso más sin reescribirlo.

## Decisiones de diseño (técnicas, con su motivo)

1. **Entidad propia `AnnualUpfrontRequest` (pedido), no un estado más de `PaymentPlanSelection`.** La propuesta §4.9 hablaba de un `PaymentPlanSelection` en `PENDING_PAYMENT`; hoy `PaymentPlanSelection` no tiene estado (`billing/entity/PaymentPlanSelection.java`) y está atada a `PaymentPlanOption` (que además usa V2-05 para cursos). Un pedido tiene ciclo de vida, plazo, aceptación y vínculo a la factura: es un agregado en `billing.annualupfront` con su tabla. Al **confirmarse** se crea la `PaymentPlanSelection` `ANNUAL_UPFRONT` (`effectiveFrom` = primer mes cubierto, `scopeMonths` = renglones) para que el planificador y `AnnualUpfrontCoverageReader` sigan funcionando sin cambios de contrato; mientras **espera**, el planificador y el lector D-158 consultan el pedido. Motivo: no mezclar estados de espera en una tabla que el resto del sistema lee como "plan vigente", y no tocar tablas que V2-05 aún usa.
2. **Una sola fuente del plazo:** `payment_deadline` vive en la factura (ya existe, `ck_invoice_awaiting_payment_has_deadline`); el pedido no lo duplica, lo lee.
3. **Cantidad de renglones = `YearBillingTerms.recurringFeeInvoicesCount`** del año lectivo (no un 10 fijo). `Invoice.MAX_ANNUAL_UPFRONT_LINES = 10` queda como tope duro de seguridad; 08b parametriza el tope por factura o falla con claridad si la configuración excede 10 (R-03).
4. **Precio del renglón** y fecha de precio: ver Q8-1 (recomendado: el precio vigente a la fecha del pedido para todos los meses, descuento de marketing incluido por V2-06b1).
5. **Vencimiento de la factura al emitirse:** `issueDate = fecha de aprobación`, `dueDate = issueDate` (nace pagada: la imputación del crédito del pago la deja `PAID` en la misma transacción, así que nunca está vencida ni recibe recargo). Decisión técnica no preguntada; el aviso de V2-18 ya excluye las pagadas.
6. **Fecha del pago** (`paidOn`) = fecha de la transferencia (D-154/D-169); `registeredAt` = aprobación. Sin cambios respecto de V2-04.
7. **Reserva del cupo** de la promoción ganadora al crear el pedido y **liberación** al descartarlo (reusa `ReleasedDiscountConsumption`/`DiscountConsumptionService`, el mismo mecanismo de D-286); ver Q8-6.
8. **El anual y la matrícula son facturas independientes** (D-131): el pedido no exige ni emite matrícula; si la matrícula está sin emitir o impaga se rige por D-010/D-065 (ver Q8-9).
9. **Pedido de otra moneda / sin precio:** si el programa no tiene precio de cuota vigente para el año, 409 con el código de precio faltante existente de V2-06b; no se inventa uno.
10. **Estado de la inscripción:** solo inscripciones de carrera activas (`ACTIVE`); suspendida o dada de baja → 409 con el código existente de planificación (reusa `NotSuspendedOrWithdrawnForNonPaymentPolicy` como `Specification`).

## Diseño técnico

### Paquetes

`billing.annualupfront` (nuevo subdominio, ya previsto en [[Arquitectura y patrones - Motor de facturación v2]] fila "Pago anual"): `domain/`, `policy/`, `operation/`, `service/`, `usecase/`, `controller/`, `dto/`, `repository/`, `exception/`, `event/`. Puertos hacia `billing.payment` y `billing.invoice` por interfaz; Spring Modulith: `annualupfront` depende de `invoice`, `discount`, `configuration`, `account`; `payment` no depende de `annualupfront`.

### Enums

- `AnnualUpfrontRequestStatus`: `AWAITING_PAYMENT`, `PAYMENT_UNDER_REVIEW`, `CONFIRMED`, `DISCARDED`.
- `AnnualUpfrontDiscardReason`: `DEADLINE_EXPIRED`, `PAYMENT_REJECTED`, `WITHDRAWAL` (lo escribe V2-03c2b2), `CANCELLED_BY_STUDENT` (solo si Q8-5 = sí).
- `AnnualUpfrontRequestEvent`: `REQUESTED`, `PAYMENT_INITIATED`, `PAYMENT_APPROVED`, `PAYMENT_REJECTED`, `DEADLINE_PASSED`, `WITHDRAWN`.
- `StudentDiscountOrigin` gana `ANNUAL_UPFRONT_REQUEST` (reservado por la spec de V2-07, hoy ausente del enum).

### Máquina de estados del pedido (`StateTransitionTable`)

| Desde | Evento | Hasta | Guarda | Efecto |
|---|---|---|---|---|
| — | `REQUESTED` | `AWAITING_PAYMENT` | `PolicySet` de elegibilidad, aceptación | factura `AWAITING_PAYMENT`, cupo reservado, aceptación guardada |
| `AWAITING_PAYMENT` | `PAYMENT_INITIATED` | `PAYMENT_UNDER_REVIEW` | pago por el total, `startedAt`/fecha de transferencia ≤ `payment_deadline` | vínculo al `Payment` |
| `PAYMENT_UNDER_REVIEW` | `PAYMENT_APPROVED` | `CONFIRMED` | monto verificado = total | `issueInvoice`, imputación completa (`PAID`), `PaymentPlanSelection` anual |
| `PAYMENT_UNDER_REVIEW` | `PAYMENT_REJECTED` | `DISCARDED` | motivo | `discardDraftInvoice`, claves y cupo liberados |
| `AWAITING_PAYMENT` | `DEADLINE_PASSED` | `DISCARDED` | `payment_deadline` < ahora **y sin pago iniciado** | ídem |
| `AWAITING_PAYMENT` | `WITHDRAWN` | `DISCARDED` | baja de la inscripción | ídem (lo invoca V2-03c2b2) |
| `PAYMENT_UNDER_REVIEW` | `WITHDRAWN` | — (ilegal) | la baja deja el pedido fuera hasta decidir el comprobante (D-311) | 409 |
| `CONFIRMED`, `DISCARDED` | cualquiera | — | terminales | 409 |

Todas las otras celdas = 409 `ILLEGAL_ANNUAL_UPFRONT_REQUEST_TRANSITION`. La tabla se prueba entera (cada celda legal e ilegal) como las máquinas de V2-01.

### Entidad `AnnualUpfrontRequest` (tabla `annual_upfront_request`)

`id`, `version` (`@Version`), `program_enrollment_id`, `lective_year_term_id` (año lectivo), `invoice_id` (UNIQUE), `status`, `discard_reason` (nullable), `payment_id` (nullable, sin FK como `current_account_entry`), `requested_by_person_id`, `requested_at`, `accepted_terms_version`, `accepted_terms_text` (texto completo aceptado, D-236), `accepted_at`, `accepted_by_person_id`, `decided_at`. Índice único parcial `uk_annual_upfront_request_open (program_enrollment_id, lective_year_term_id) where status in ('AWAITING_PAYMENT','PAYMENT_UNDER_REVIEW','CONFIRMED')`: la barrera en la base contra el doble pedido aunque falle el lock. Se arma con `@Builder + @NoArgsConstructor + @AllArgsConstructor` como el resto de las entidades JPA.

### Contrato HTTP

| Método y ruta | Quién | Qué hace | Errores |
|---|---|---|---|
| `GET /me/program-enrollments/{id}/annual-upfront/quote` | alumno dueño | presupuesto de F1 (siempre 200; `eligible=false` con el motivo, el presupuesto se omite si no es elegible) | 404 inscripción |
| `GET /program-enrollments/{id}/annual-upfront/quote` | administrativo, director | idem para el staff | 404 |
| `POST /me/program-enrollments/{id}/annual-upfront-requests` | alumno dueño | `{ "termsAccepted": true, "termsVersion": "…" }` + `Idempotency-Key` → 201 con el pedido | 400 `ANNUAL_UPFRONT_TERMS_NOT_ACCEPTED`; 409 `ANNUAL_UPFRONT_REQUEST_WINDOW_CLOSED`, `ANNUAL_UPFRONT_NOT_AVAILABLE_WITH_SCHOLARSHIP`, `OVERDUE_DEBT_BLOCKS_ANNUAL_UPFRONT`, `ANNUAL_UPFRONT_PAYMENT_ALREADY_REQUESTED`, `NO_MONTHS_LEFT_FOR_ANNUAL_UPFRONT` |
| `GET /me/program-enrollments/{id}/annual-upfront-requests` | alumno dueño | sus pedidos del año (estado, plazo, total, descuento, motivo de descarte) | 404 |
| `GET /program-enrollments/{id}/annual-upfront-requests` | administrativo, director | lo mismo para la ficha de la inscripción | 404 |
| `GET /annual-upfront-requests?status=&lectiveYear=&page=` | administrativo, director | lista paginada de pedidos (el "staff ve el pedido") | — |
| `POST /me/annual-upfront-requests/{id}/discard` | alumno dueño | **solo si Q8-5 = sí**: descarta un pedido `AWAITING_PAYMENT` sin pago iniciado | 409 si hay pago iniciado |

El pago del anual **no** tiene endpoint propio: reutiliza `POST /me/bank-transfer-receipts` (alumno) y `POST /students/{studentId}/bank-transfer-receipts` / registro de efectivo (staff) de V2-04, aceptando como destino la factura anual `AWAITING_PAYMENT` (08c). El rechazo/aprobación del staff reutiliza los endpoints de revisión de V2-04.

Respuesta del pedido (`AnnualUpfrontRequestResponse`): `id`, `status`, `invoiceId`, `lectiveYear`, `paymentDeadline`, `lines[]` (`period`, `baseAmount`, `discountAmount`, `finalAmount`), `total`, `discount{name, calculation, savingPerLine}`, `acceptedAt`, `paymentUnderReview`, `discardReason`. Montos siempre `Money` (nunca `BigDecimal` sueltos, requisito del 3-oct).

### Policies (lugar (b), `PolicySet` `ANNUAL_UPFRONT_REQUEST`, en este orden)

| Policy | Código | Decisión |
|---|---|---|
| `AnnualUpfrontRequestWindowPolicy` | `ANNUAL_UPFRONT_REQUEST_WINDOW_CLOSED` | D-156 (lee `AnnualUpfrontSettings.requestDeadline` vigente a la fecha) |
| `ScholarshipHolderCannotChooseAnnualUpfrontPolicy` | `ANNUAL_UPFRONT_NOT_AVAILABLE_WITH_SCHOLARSHIP` | D-130, D-302, D-388 |
| `AnnualUpfrontBlockedByOverdueDebtPolicy` | `OVERDUE_DEBT_BLOCKS_ANNUAL_UPFRONT` | D-152, D-292 (la define V2-09; si no está, 08a la crea con el nombre de [[Fase V2-09 - Mora]]) |
| `OnlyOneAnnualUpfrontRequestPolicy` | `ANNUAL_UPFRONT_PAYMENT_ALREADY_REQUESTED` | D-044 |
| `AnnualUpfrontMonthsStillAvailablePolicy` | `NO_MONTHS_LEFT_FOR_ANNUAL_UPFRONT` | D-131 (ninguna cuota del año ya emitida con clave viva) |
| `AnnualUpfrontTermsAcceptedPolicy` | `ANNUAL_UPFRONT_TERMS_NOT_ACCEPTED` | D-236 (solo en el pedido, no en la consulta) |
| `AnnualUpfrontPaymentDeadlinePolicy` | `ANNUAL_UPFRONT_PAYMENT_EXPIRED` / comprobante tardío | D-155 (en 08c; ya prevista en V2-01) |
| `AnnualUpfrontPlanCannotBeChangedPolicy` | `ANNUAL_UPFRONT_PLAN_CANNOT_BE_CHANGED` | D-168 (en 08d) |

Se **borran** `AnnualUpfrontAvailableForProgramPolicy` y `AnnualUpfrontNotAvailableException` (D-191 reemplazada), y `PaymentPlanSelectionGuard.requireAnnualUpfrontAvailableForProgram`/`validateUpfrontWindow` dejan de aplicarse al programa: `POST /program-enrollments/{id}/payment-plan` con una opción `ANNUAL_UPFRONT` pasa a responder 409 con `ANNUAL_UPFRONT_USE_REQUEST_ENDPOINT` (rotura de contrato **menor**: hoy ya responde 409; ver R-05). `PaymentPlanOption.upfront*` quedan sin lectura para carrera.

### Orden de locks

Regla única de V2-04 (R1): **cuenta primero, después facturas por id ascendente**; V2-07 (R-01): los descuentos se calculan sin lock en el handler y se bloquean dentro de `processOperation` después de la cuenta, re-verificando el consumo.

| Camino | Orden |
|---|---|
| Pedido (`RequestAnnualUpfrontOperation`) | (1) `StudentCurrentAccount` `PESSIMISTIC_WRITE` (la toma `processOperation`) → (2) bloqueo de la inscripción para descuentos (`EnrollmentDiscountLock`, V2-07) → (3) `DiscountDefinition` de los candidatos, por id ascendente (cupo) → (4) filas nuevas (factura, pedido; el índice único parcial es la barrera) |
| Pago iniciado (subir comprobante o registrar efectivo) | cuenta → factura anual (por id) → pedido |
| Aprobación / rechazo del pago | cuenta → factura anual → pedido → `Payment` (igual que V2-04: cuenta antes que facturas); la emisión y la imputación ocurren dentro del mismo `processOperation` |
| Vencimiento (job) | por pedido, en su propia transacción: cuenta → factura → pedido. **Nunca** se recorre con un lock global; se usa `SKIP LOCKED` para no esperar a un pago en curso |
| Baja con anual en espera (V2-03c2b2) | cuenta → factura → pedido (mismo orden) |

Prohibido: bloquear el pedido o la factura anual antes de la cuenta. Test de concurrencia cruzada con timeout de lock corto (T-08c-conc).

### Descuento anual (cambia `InvoiceDiscountCalculator` solo por extensión)

`AnnualUpfrontDiscountCandidateStrategy` (origen `ANNUAL_UPFRONT_REQUEST`) devuelve las definiciones activas con `applicableInvoiceType = ANNUAL_UPFRONT` para el programa, vigentes a la fecha del pedido, con cupo disponible. `InvoiceDiscountCandidateStrategy.registerWinnerBeforeInvoiceIsAssembled` crea la `StudentDiscount` con origen `ANNUAL_UPFRONT_REQUEST` (foto: cuál, % o monto, fecha; no se recalcula, D-295). `InvoiceDraftAssembler` gana `assembleAnnualUpfrontDraft`, que llama a `InvoiceFactory.createAnnualUpfrontInvoiceDraft` con `monthlyLines` y `discountsByLineNumber`; el `IllegalStateException` de `InvoiceDraftAssembler.java:39` se mantiene solo para `LATE_FEE` (que sigue su circuito).

### Cuándo "el pago se inicia" y cómo se integra con V2-04

`ReceiptInvoiceFact` ya distingue `issued` y `programAdmission` (admisión, un precedente de comprobante sobre un documento aún no emitido). 08c agrega a la lectura de hechos del comprobante un hecho `annualUpfrontAwaitingPayment` con `paymentDeadline`, de modo que las Policies de protección (`ReceiptUploadedByDueDatePolicy`, `ReceiptTransferDateMatchesUploadDatePolicy`) usan `payment_deadline` donde para una cuota usan `dueDate`, y `SelectedInvoicesBelongToAccountPolicy` acepta el documento. Un comprobante válido dispara `PAYMENT_INITIATED`. No se "marca en revisión" una factura sin emitir (`PAYMENT_UNDER_REVIEW` del pedido reemplaza al estado de pago de la factura para este caso).

### Observabilidad

- Logs `INFO` con `requestId`, `enrollmentId`, `invoiceId`, `status` en cada transición del pedido; `WARN` en descartes por rechazo; `ERROR` solo en fallos de emisión tras pago aprobado (caso grave: pago aprobado y factura sin emitir), que además reintenta y alerta al director.
- Métricas Micrometer: `billing.annual_upfront.requests{status}`, `billing.annual_upfront.discarded{reason}`, `billing.annual_upfront.time_to_confirm` (histograma), `billing.annual_upfront.awaiting_past_deadline` (gauge: pedidos en revisión que pasaron el plazo; indica aprobaciones demoradas).
- El job de vencimiento registra por corrida cuántos descartó, cuántos saltó por pago en revisión y cuántos fallaron; si falla un pedido, sigue con los demás y la corrida termina `PARTIAL_FAILURE` (patrón de V2-11a).
- Soporte puede reconstruir un caso solo con: el pedido (estado, plazo, motivo de descarte), `invoice_status_change` (historial de la factura, V91) y `payment_status_change`, sin leer código.

### Impacto en el registro de decisiones y en el repo

Al mergear cada paquete, el orquestador actualiza (esta spec no toca el repo):

| Decisión | Cambio en el registro (Obsidian y `docs/billing/decision-registry.md`) | Paquete |
|---|---|---|
| D-130, D-302, D-388 | `no implementada` → `implementada` (con `@Tag("D-130")` en los tests) | 08a |
| D-152, D-292 | idem (pedido del anual) | 08a |
| D-156 | `parcial` → `implementada` | 08a |
| D-191 | `vigente` → **`reemplazada por V2-08`** (el 409 `ANNUAL_UPFRONT_NOT_AVAILABLE` desaparece; sus tests de V2-02 se reescriben) | 08b |
| D-044, D-131, D-198 | `implementada` | 08b |
| D-236 (aceptación) | queda `parcial` hasta V2-03c1 (baja sin NC); `implementada` la parte "al pedir" | 08b |
| D-298 | `implementada` (el anual como promoción) | 08b |
| D-155 | `no implementada` → `implementada` (pasarela `parcial`, D-226) | 08c/08d |
| D-168, D-158 | `implementada` | 08d |
| D-349 | `implementada` | 08e |
| D-408 | sin cambio (ver Q8-8) | — |
| nuevas | las respuestas a las preguntas abiertas se registran como D-4xx (próximo número libre a verificar en el registro; el último visto en el Tablero es D-438) y bitácora B-xxx | tras la DoR |

`docs/billing/policy-catalog.md` suma las Policies de la tabla anterior (el test de cobertura de decisiones de `BillingDecisionCoverageTest` exige `@Tag("D-xxx")` por cada `decisions = {…}` de `@PolicyRule`).

### Matriz de autorización (`backend/src/test/resources/security/authorization-matrix.csv`)

Filas a agregar (formato: `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,ownership,body`); la matriz falla si falta un endpoint nuevo (Q12/#334). `OWNER` = el alumno solo sobre su inscripción (hay que sumar la fixture de propiedad como en `OwnershipFixtures`).

```
GET,/me/program-enrollments/{id}/annual-upfront/quote,DENY,OWNER,DENY,DENY,DENY,DENY,program-enrollment,
POST,/me/program-enrollments/{id}/annual-upfront-requests,DENY,OWNER,DENY,DENY,DENY,DENY,program-enrollment,{"termsAccepted":true}
GET,/me/program-enrollments/{id}/annual-upfront-requests,DENY,OWNER,DENY,DENY,DENY,DENY,program-enrollment,
GET,/program-enrollments/{id}/annual-upfront/quote,DENY,DENY,DENY,DENY,ALLOW,ALLOW,,
GET,/program-enrollments/{id}/annual-upfront-requests,DENY,DENY,DENY,DENY,ALLOW,ALLOW,,
GET,/annual-upfront-requests,DENY,DENY,DENY,DENY,ALLOW,ALLOW,,
POST,/me/annual-upfront-requests/{id}/discard,DENY,OWNER,DENY,DENY,DENY,DENY,annual-upfront-request,   (solo si Q8-5 = sí)
```

(El formato exacto de la columna `body` y de las filas `OWNER` se copia de las filas hermanas `GET /me/student-discounts` y `/me/program-enrollments/{id}/progress` al implementar.) Filas existentes con **comportamiento** cambiado, sin cambio de rol: `POST /program-enrollments/{id}/payment-plan` (ALUMNO y ADMINISTRATIVO) y los comprobantes `POST /me/bank-transfer-receipts` / `POST /students/{studentId}/bank-transfer-receipts` (aceptan ahora la factura anual). Roles: preceptor y docente no ven pedidos de nadie (D-110); la propiedad se valida en el caso de uso con `CurrentStudentService`, no solo con `@PreAuthorize`.

### Migración (08b, primer número libre ≥ V151)

```sql
create table annual_upfront_request (
    id bigserial primary key,
    version bigint not null default 0,
    program_enrollment_id bigint not null references program_enrollment (id),
    lective_year_term_id bigint not null references term (id),
    invoice_id bigint not null unique references invoice (id),
    status varchar(24) not null check (status in ('AWAITING_PAYMENT','PAYMENT_UNDER_REVIEW','CONFIRMED','DISCARDED')),
    discard_reason varchar(24) check (discard_reason in ('DEADLINE_EXPIRED','PAYMENT_REJECTED','WITHDRAWAL','CANCELLED_BY_STUDENT')),
    payment_id bigint,
    requested_by_person_id bigint not null references person (id),
    requested_at timestamp(6) not null,
    accepted_terms_version varchar(20) not null,
    accepted_terms_text text not null,
    accepted_at timestamp(6) not null,
    accepted_by_person_id bigint not null references person (id),
    decided_at timestamp(6),
    constraint ck_annual_upfront_request_discard check ((status = 'DISCARDED') = (discard_reason is not null))
);
create unique index uk_annual_upfront_request_open on annual_upfront_request (program_enrollment_id, lective_year_term_id)
    where status in ('AWAITING_PAYMENT','PAYMENT_UNDER_REVIEW','CONFIRMED');
create index ix_annual_upfront_request_deadline on annual_upfront_request (status) where status = 'AWAITING_PAYMENT';
```

(El nombre exacto de las tablas referenciadas — `term`, `person` — se verifica contra el esquema en develop al escribir la migración. El enum `StudentDiscountOrigin.ANNUAL_UPFRONT_REQUEST` extiende el `check` de `student_discount.origin`; ese cambio va en la misma migración.) 08e puede sumar una fila en el registro de avisos existente (V150) sin tabla nueva.

## Tests

Criterio de la fase: lo que mueve plata lleva `BillingInvariantChecker` (I-01…I-19) construido antes, `@Tag("D-xxx")` y revisión independiente; lo que depende de fechas, `MutableClock` con bordes (zona Buenos Aires, JVM en UTC); lo concurrente, hilos reales. Nombres de tests en inglés.

### V2-08a — Elegibilidad y presupuesto

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| a01 | D-156 | límite 28-feb-2027, reloj 27-feb y 1-mar | consulta | `eligible` true / false `WINDOW_CLOSED`; borde: 28-feb 23:59 permite, 1-mar 00:00 no | `MutableClock` |
| a02 | D-130, D-302 | beca `ACTIVE`; beca revocada | consulta | `NOT_AVAILABLE_WITH_SCHOLARSHIP`; luego `eligible` | Testcontainers |
| a03 | D-152, D-292 | cuota `OVERDUE`; solo un recargo vencido; todo pagado | consulta | bloqueado / bloqueado / permitido | Testcontainers |
| a04 | D-044 | pedido en espera | consulta | `ALREADY_REQUESTED` y devuelve el pedido | Testcontainers |
| a05 | D-298 | 10 × 80.000,00 + promoción 10 % | consulta | descuento 8.000,00 × 10, total 720.000,00 | unitario + IT |
| a06 | D-295, D-323 | promoción 10 % vs 70.000,00 fijos por factura vs misma ahorro | consulta | gana mayor ahorro por renglón; empate por tipo, prioridad, otorgada primero | unitario (tabla) |
| a07 | D-099 | precio 100.000,01 con 33,33 % | consulta | HALF_UP por renglón, total = Σ renglones, nunca negativo | jqwik |
| a08 | — | promoción cerrada o fuera de vigencia; cupo agotado | consulta | no es candidata; cae a la siguiente elegible | unitario |
| a09 | D-110 | preceptor, docente, alumno ajeno | consulta | 403 | MockMvc |
| a10 | — | consulta repetida | consulta | sin escrituras (ninguna factura, cupo ni movimiento) | IT con contador de filas |
| a11 | Policy | `PolicySet` `ANNUAL_UPFRONT_REQUEST` | — | orden y conjunto exactos; mismo `PolicySet` en consulta y pedido | unitario del set |

### V2-08b — Pedido y vista del staff

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| b01 | D-131, D-044 | elegible, 2-mar-2027 10:00, plazo 48 h | pide con casilla | factura `ANNUAL_UPFRONT` `AWAITING_PAYMENT`, 10 renglones 2027-03…12, `payment_deadline` 4-mar 10:00, sin matrícula, cuenta sin movimientos | IT + invariantes |
| b02 | D-236 | sin casilla; con casilla | pide | 400 `TERMS_NOT_ACCEPTED`, nada creado; con casilla, fecha, usuario y texto guardados | IT |
| b03 | D-044 | dos pedidos simultáneos | pide ×2 | uno 201, otro 409; una sola factura (índice único parcial) | hilos reales |
| b04 | D-198 | `AWAITING_PAYMENT` | cambia renglones | 409 | unitario de la máquina |
| b05 | D-240, D-295 | promoción con cupo 1, dos alumnos | piden a la vez | uno recibe el descuento; cupo nunca < 0; el otro cae a la siguiente o sin descuento | hilos reales |
| b06 | — | idempotency key repetida | pide ×2 | misma respuesta, una factura | IT |
| b07 | D-110 | alumno ajeno / preceptor | pide / lista | 403; staff ve el pedido en lista y en la ficha | MockMvc |
| b08 | D-191 | opción `ANNUAL_UPFRONT` en `POST /payment-plan` de carrera | elige | 409 `ANNUAL_UPFRONT_USE_REQUEST_ENDPOINT`; ya no existe `ANNUAL_UPFRONT_NOT_AVAILABLE` | IT (reescribe el test de V2-02) |
| b09 | máquina | todas las celdas | — | legales pasan, ilegales 409 | unitario (tabla completa) |
| b10 | Modulith/ArchUnit | paquetes | — | `payment` no depende de `annualupfront`; sin `catch`/`if` de estado fuera de la tabla | ArchUnit |
| b11 | D-131 | matrícula del año sin emitir | pide | la matrícula no entra a la factura anual ni recibe el descuento | IT |
| b12 | D-171 | descuento mayor que el renglón | pide | se recorta a la base y se registra el monto efectivo | unitario |

### V2-08c — Pago iniciado, emisión y confirmación

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| c01 | D-155 | pedido 2-mar 10:00, plazo 48 h | sube el 3-mar comprobante del 3-mar por el total | pedido `PAYMENT_UNDER_REVIEW`; el vencimiento no lo toca | `MutableClock` + IT |
| c02 | D-155 | idem | aprobado el 6-mar | factura emitida con fecha 6-mar, `PAID`, pedido `CONFIRMED` (no se crea `PaymentPlanSelection`: el pedido confirmado es la fuente de verdad, decisión del orquestador 6-nov), saldo = Σ movimientos | `MutableClock` + invariantes |
| c03 | D-155 | idem | sube el 5-mar comprobante del 3-mar | rechazado al subir; el documento se descarta al vencer | `MutableClock` |
| c04 | D-155 | idem | transferencia del 5-mar subida el 5-mar | no cuenta (fecha de transferencia fuera de plazo) | `MutableClock` |
| c05 | D-138 | comprobante por monto ≠ total | sube | rechazado, sin parciales | IT |
| c06 | D-155 | comprobante en revisión | rechazado | factura `DISCARDED` con motivo, claves y cupo liberados, pedido `DISCARDED` | IT + invariantes |
| c07 | D-262 | anual aprobada y luego revocada | revoca | reversión de V2-04 sobre factura emitida; la anual no se descarta | IT |
| c08 | — | pedido descartado | intenta pagar | 409 `ANNUAL_UPFRONT_PAYMENT_EXPIRED` | IT |
| c09 | R1 | subir + aprobar + revocar sobre la misma cuenta | en paralelo | sin deadlock con timeout corto; cuenta → factura → pedido | hilos reales |
| c10 | I-01/I-02/I-19 | aprobación | emite+imputa | emisión, crédito e imputación en una transacción; si falla la emisión, se revierte todo y el pago queda aprobable de nuevo | IT con fallo inyectado |
| c11 | D-226 | gateway de pruebas que crea un `Payment` online | crea | cuenta como pago iniciado con `startedAt` ≤ plazo | IT con gateway de prueba |
| c12 | efectivo | staff registra efectivo en plazo (si Q8-4 = sí) | registra | factura emitida y `PAID` en el acto | IT |
| c13 | I-17 | cualquier camino | — | el total del anual = Σ renglones − Σ descuentos; el crédito aprobado = total exacto | jqwik |

### V2-08d — Vencimiento, descarte y plan vigente

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| d01 | D-044 | plazo hasta 4-mar 10:00 sin pago | vencimiento 10:01 | `DISCARDED` `DEADLINE_EXPIRED`, claves y cupo liberados, `InvoiceDiscardedEvent` | `MutableClock` |
| d02 | D-155 | pago en revisión | vencimiento | no se toca | `MutableClock` |
| d03 | — | job doble / dos instancias | corre | idempotente, una sola liberación (ShedLock) | hilos reales |
| d04 | D-160 | pedido en espera | emisión del día 1 | `NOT_APPLICABLE` `ANNUAL_UPFRONT_AWAITING_PAYMENT` | `MutableClock` + IT |
| d05 | D-160 | pedido descartado | emisión del día 1 | emite los meses liberados | `MutableClock` |
| d06 | D-168 | anual `CONFIRMED` | pide mensual en junio | 409 `ANNUAL_UPFRONT_PLAN_CANNOT_BE_CHANGED` | IT |
| d07 | D-158 | anual en espera / confirmada | propone beca | `SCHOLARSHIP_NOT_AVAILABLE_WITH_ANNUAL_UPFRONT` | IT |
| d08 | D-040 | año 2028 sin pedido | planificador | emite mensual | IT |
| d09 | una falla | un pedido falla al descartar | corre | los demás siguen, corrida `PARTIAL_FAILURE` | IT con fallo inyectado |
| d10 | simulación temporal | pedido → comprobante → aprobación → baja de marzo a diciembre | avanza el reloj | saldos coherentes, I-01…I-19 | `MutableClock` + `BillingInvariantChecker` |

### V2-08e — Aviso

| # | Decisión | Dado | Cuando | Entonces |
|---|---|---|---|---|
| e01 | D-349 | plazo hasta 10/2 18:00, sin pago | son las 18:00 del 9/2 | un aviso (in-app + mail) |
| e02 | D-349 | ya inició o completó el pago | misma hora | ningún aviso |
| e03 | — | job dos veces | corre | no duplica (registro) |
| e04 | — | pedido descartado / plazo < 24 h | corre | ningún aviso |
| e05 | D-354 | factura anual en espera | corre el recordatorio de cobranza | no cuenta como deuda ni se recuerda (D-354, D-131) |

### V2-08f — Front

Tests de componentes y flujo (Vitest + Testing Library): la casilla de D-236 deshabilita el botón, los motivos de F1 se muestran en castellano, el contador del plazo, la pantalla del staff con filtro por estado; un E2E Playwright (patrón #332) del camino pide → sube comprobante → aprueba el staff → ve el plan confirmado.

## Partición en paquetes (detalle)

| Paquete | Alcance | No incluye |
|---|---|---|
| 08a (~70k) | `PolicySet` de elegibilidad (5 Policies nuevas + reuso), `AnnualUpfrontQuoteService`, estrategia de candidatos anuales **solo lectura**, 2 endpoints `quote`, filas de matriz, tests a01–a11 | escrituras, migración |
| 08b (~100k) | tabla y entidad, máquina, operación de pedido, `assembleAnnualUpfrontDraft`, origen `ANNUAL_UPFRONT_REQUEST`, reserva de cupo, aceptación, endpoints de pedido y lista, retiro de D-191 y reescritura de sus tests, tests b01–b12 | pago, vencimiento, avisos |
| 08c (~100k) | hecho `annualUpfrontAwaitingPayment` en comprobante/efectivo, `PAYMENT_INITIATED`, aprobación → emisión + imputación + `PaymentPlanSelection`, rechazo → descarte, tests c01–c13 | vencimiento por tiempo |
| 08d (~75k) | caso de uso de vencimiento + job, decisión `ANNUAL_UPFRONT_AWAITING_PAYMENT` en el planificador, `AnnualUpfrontPlanCannotBeChangedPolicy`, lector D-158 sobre el pedido, tests d01–d10 | paso nocturno de V2-11a |
| 08e (~55k) | planificador del aviso 24 h, plantilla in-app/mail, registro de entrega, tests e01–e05 | otros avisos |
| 08f (~100k) | front alumno y staff, tras el mockup | backend |

Si 08b supera el tope en la revisión de spec previa, se corta en **08b1** (tabla + entidad + máquina + `assembleAnnualUpfrontDraft`, sin endpoint; se prueba por IT) y **08b2** (operación, endpoints, matriz, retiro de D-191); 08b1 deja de ser "valor observable" y por eso se prefiere no cortar.

> Mockup de 08f (en revisión, 28-oct-2026): [[Alumno y staff · Pago anual a demanda]] · https://claude.ai/artifact/LNwMif7mS9ZAnMmSx5Gt4N

## Mockup especificado (no se hace en esta fase de spec; lo hace el agente de 08f con `ux-advisor` antes de codificar)

Reglas del proyecto: mockup como Artifact con la skill `vidrio-liquido-mockup`, componentes reales de [[Componentes - Vidrio Líquido]] (`docs/context/components.md`), montos sin `font-mono`, UI con poco texto (número grande, ícono, explicaciones en tooltip), tablas TanStack v8, todo texto en castellano.

- **Pantalla del alumno "Pagar el año"** (se cuelga de [[Alumno · Cuenta corriente]], V2-14): tarjeta de un vistazo con el **total del año** (número grande), el ahorro ("Ahorrás $80.000,00") y el plazo; detalle de las 10 cuotas plegable; **casilla de aceptación de D-236** con el texto completo visible (no escondido) y botón deshabilitado hasta marcarla; estados: *no disponible* (con el motivo en una línea y qué hacer: beca → "seguís con tu beca"; deuda → botón "Ver mis cuotas vencidas"; fuera de fecha), *pedido esperando pago* (cuenta regresiva del plazo, total exacto, botón "Subir comprobante" que reutiliza el formulario de transferencia de V2-14), *en revisión* ("Recibimos tu comprobante; lo estamos revisando": aclarar que no vence aunque pase el plazo), *confirmado*, *vencido* ("Podés volver a pedirlo" si la fecha límite lo permite). La pasarela online aparece deshabilitada con "todavía no disponible" (D-226).
- **Vista del staff**: sección "Pago anual" en la ficha de la inscripción (V2-16) con el pedido actual (estado, plazo, total, descuento, quién y cuándo aceptó) y la lista de pedidos con filtro por estado; el administrativo/director aprueban o rechazan el comprobante en la bandeja de V2-15 ya existente, no acá.
- Variantes a mockear: claro/oscuro, móvil, los 5 estados del alumno, el estado vacío del staff.

## Verificación

- `mvn` completo local (CI de Actions sin minutos): tests unitarios, `BillingDecisionCoverageTest` (cada `@PolicyRule(decisions=…)` con `@Tag`), PIT sobre `annualupfront` (≥ 90 %), ArchUnit/Modulith (sin ciclos), matriz de autorización (`AuthorizationMatrixTest`).
- Contra el Postgres de desarrollo con perfil `local,demo`: crear una carrera con año lectivo y fecha límite futura, una promoción anual del 10 %, un alumno sin beca y sin deuda; pedir el año, ver el pedido como administrativo, subir un comprobante, aprobarlo y comprobar factura `PAID`, plan anual y cuenta en 0; repetir con comprobante rechazado y con plazo vencido (avanzando el reloj de prueba).
- Con la fecha límite vencida, con una beca, con una cuota vencida: ver los tres 409 y que la pantalla no ofrece la acción.
- Informe de QA por endpoint (Karate/Bruno) de los siete endpoints nuevos antes del merge, y gaps a "Deuda técnica y gaps de QA".

## Riesgos y mitigaciones

| # | Riesgo | Evidencia | Mitigación |
|---|---|---|---|
| R-01 | **Deadlock por orden de locks** entre pedido, pago y vencimiento | V2-04 R1; V2-07 R-01 | Orden único cuenta → inscripción → definiciones (id asc.) → factura → pedido; test c09 con hilos reales y timeout corto; vencimiento con `SKIP LOCKED` |
| R-02 | **Pago aprobado y factura sin emitir** si falla la emisión después de aprobar | `issueInvoice` exige número y `requireAtLeastOneLine` (`Invoice.java:269-290`) | Emisión e imputación en la misma transacción que la aprobación; test c10 con fallo inyectado; alerta `ERROR` y reintento manual |
| R-03 | `MAX_ANNUAL_UPFRONT_LINES = 10` fijo contra `recurringFeeInvoicesCount` configurable | `Invoice.java:62,480` vs `YearBillingTerms` | 08a valida que el año tenga ≤ 10 cuotas o falla con código claro; subir el tope es parte de 08b si Gabriel cambia el año lectivo |
| R-04 | **El comprobante de pago hoy asume factura emitida** (`dueDate`, estado de pago) | `ReceiptInvoiceFact` (`payment/domain/ReceiptInvoiceFact.java:12`), `ReceiptUploadedByDueDatePolicy` | 08c extiende los hechos con el plazo del anual en vez de reutilizar `dueDate`; revisión independiente obligatoria; precedente de `programAdmission` |
| R-05 | Rotura de contrato de `POST /program-enrollments/{id}/payment-plan` con opción anual | hoy responde 409 `ANNUAL_UPFRONT_NOT_AVAILABLE` (D-191) | sigue siendo 409 (cambia el código); si el contrato OpenAPI lo exige, etiqueta `contract-break-approved` solo en 08b, como D-407 |
| R-06 | **D-399** habla de "factura anual con número fiscal" pero una factura en `AWAITING_PAYMENT` **no tiene número** (se asigna en `issueInvoice`) | `Invoice.java:268-290` | la baja con anual en espera sin pago iniciado se descarta (`WITHDRAWN`); con pago en revisión queda fuera hasta decidir el comprobante (D-311). Avisar a V2-03c2b2 y confirmar con Gabriel al leer su spec |
| R-07 | Cupo consumido por pedidos que nunca se pagan (agotar el cupo sin pagar) | D-240 | reserva liberada al vencer (48 h); métrica de descartes; Q8-6/Q8-10 |
| R-08 | La pasarela desactivada (D-226) deja solo transferencia y efectivo: el plazo de 48 h exige aprobación humana rápida | D-154 | el plazo se cuenta hasta el **inicio** del pago, no la aprobación (D-155); alerta de aprobaciones demoradas (`OverdueReceiptReviewAlertJob` ya existe) cubre el comprobante del anual |
| R-09 | `AnnualUpfrontCoverageReader` ignora `effectiveTo` y nunca vio un pedido en espera | nota de 07b1; `AnnualUpfrontCoverageReader.java:20-33` | 08d lo corrige y lo prueba con selección real |
| R-10 | Tablas `payment_plan_*` compartidas con V2-05 para cursos | [[Fase V2-05 - Pasarela multi-proveedor y pago único de cursos]] línea 224 | 08 no las borra; solo deja de leerlas para carrera |

## Preguntas abiertas para Gabriel

Cada una con mi recomendación; ninguna se resolvió con un supuesto silencioso. **Las diez quedaron respondidas por Gabriel el 28-oct-2026** (D-439 a D-446 del [[Registro de decisiones de facturación]]): se aprobaron las recomendadas y ya no bloquean ningún paquete (el texto de D-236 de Q8-7 debe estar redactado por Gabriel antes del front de 08f).

1. **Q8-1 — ¿Qué precio lleva cada mes del anual?** Las decisiones no lo fijan. (a) **El precio vigente el día del pedido para los 10 meses** (el alumno sabe cuánto paga y el aumento de abril no lo toca; el descuento de marketing de V2-06b1 incluido). (b) El precio de cada mes (el de cada período). **Recomendada: (a)**: "pagar por adelantado" tiene ese sentido, y D-036 dice que lo emitido no cambia. **Respondida 28-oct-2026: el precio vigente el día del pedido para todos los meses (D-439).**
2. **Q8-2 — Si no hay ninguna promoción de pago anual vigente, ¿se puede pedir el año igual, sin descuento?** D-298 mueve el descuento a una promoción del catálogo, pero no dice qué pasa si no existe ninguna. (a) **Sí, se permite sin descuento** (el pago por adelantado sigue siendo una opción; la pantalla dice "sin descuento"). (b) No se ofrece sin promoción vigente. **Recomendada: (a)**. **Respondida 28-oct-2026: se puede pedir sin descuento si no hay promoción anual vigente (D-440).**
3. **Q8-3 — ¿Quién puede pedir el año: solo el alumno o el staff en su nombre (mostrador)?** D-236 exige que el alumno acepte explícitamente la condición. (a) **Solo el alumno**; el staff ve y registra el pago, pero no pide. (b) El staff también, registrando que el alumno aceptó. **Recomendada: (a)**: la aceptación de D-236 tiene que ser del alumno. **Respondida 28-oct-2026: pide solo el alumno, con la aceptación de D-236 (D-441).**
4. **Q8-4 — ¿El efectivo registrado por el staff dentro del plazo cuenta como "pago iniciado"?** D-155 nombra solo la pasarela y el comprobante de transferencia; con la pasarela desactivada (D-226) el efectivo es el otro medio. (a) **Sí**: el efectivo registrado en plazo emite y paga la anual en el acto. (b) Solo transferencia. **Recomendada: (a)**. **Respondida 28-oct-2026: el efectivo del staff dentro del plazo cuenta como pago iniciado (D-442).**
5. **Q8-5 — ¿El alumno puede descartar su propio pedido antes de pagar?** D-198 dice "se descarta y se pide de nuevo" sin decir quién descarta. (a) **Sí, mientras esté `AWAITING_PAYMENT` y sin pago iniciado**: libera los meses y el cupo ya. (b) Solo vence solo. **Recomendada: (a)**. **Respondida 28-oct-2026: el alumno puede descartar su pedido antes de pagar (D-443).**
6. **Q8-6 — Cupo de la promoción anual: ¿se reserva al pedir o recién al emitir?** (a) **Reserva al pedir y liberación al descartar** (evita prometer un descuento que ya no hay). (b) Se consume al emitir. **Recomendada: (a)**. **Respondida 28-oct-2026: el cupo se reserva al pedir y se libera al descartar (D-443).**
7. **Q8-7 — Texto de la condición de D-236 y su versionado.** ¿Quién redacta el texto exacto y cómo cambia? **Recomendada:** texto fijo y versionado (`v1`) en el código, redactado por vos antes del front de 08f; cada cambio crea una versión nueva y el pedido guarda texto y versión aceptados. Tiene que decir también que, en los cursos de pago único, la condición es la de D-309. No bloquea hasta 08f. **Respondida 28-oct-2026: texto de D-236 fijo y versionado (v1), redactado por Gabriel (D-441).**
8. **Q8-8 — Cursos de pago único (D-039, D-191, D-408) frente a V2-05.** D-191 dejaba la decisión del pago único de cursos "para V2-08"; D-361…D-364 la llevaron a V2-05 (factura única `COURSE_SINGLE_PAYMENT`). **Recomendada:** V2-08 es **solo carrera**; el curso queda en V2-05; D-408 se mantiene y se reevalúa (¿cuenta como anual para D-130/D-158?) cuando V2-05 esté mergeado. Confirmá que D-191 deja de pedirle algo a V2-08 respecto de cursos. **Respondida 28-oct-2026: V2-08 es solo carrera; los cursos de pago único quedan para V2-05 y D-408 se reevalúa (D-444).**
9. **Q8-9 — ¿Hay que tener la matrícula del año emitida o pagada para pedir el año?** D-131 las separa, D-010/D-065 hacen de la matrícula un requisito de inscripción. (a) **No se exige** para pedirlo; la matrícula sigue su circuito y su bloqueo propio. (b) Se exige matrícula pagada. **Recomendada: (a)** (más simple; no mezcla facturas). **Respondida 28-oct-2026: no se exige matrícula pagada ni emitida (D-445).**
10. **Q8-10 — Reintentos: tras un vencimiento o rechazo, ¿cuántas veces se puede volver a pedir?** El mensaje de error de la propuesta dice "podés volver a pedirlo". **Recomendada:** sin tope mientras la fecha límite (D-156) esté abierta, porque el cupo se libera al descartar; se mide con la métrica de descartes y se agrega un tope si hubiera abuso. **Respondida 28-oct-2026: sin tope de reintentos mientras la fecha límite de D-156 esté abierta (D-446).**

## Contradicciones y notas detectadas (spec contra registro o código)

- **D-191 contra D-361:** D-191 reservaba la decisión del pago único de cursos para V2-08; D-361…D-364 (12-oct) la movieron a V2-05. Ver Q8-8.
- **D-399 contra el agregado:** ver R-06.
- **El Tablero** (fila V2-08, "300k", sin spec) queda desactualizado: debe pasar a "spec lista: [[Fase V2-08 - Pago anual a demanda]]" con los seis paquetes y las preguntas Q8-1…Q8-10. No lo edito: lo actualiza solo el orquestador.
- **Propuesta §4.9** habla de `PaymentPlanSelection` en `PENDING_PAYMENT`; esta spec lo cambia por una entidad propia (decisión técnica 1). El texto de la propuesta no se reescribe: manda esta fase.
- **Los números de la tabla de errores** de la Propuesta (`ANNUAL_UPFRONT_PAYMENT_EXPIRED`, `NO_MONTHS_LEFT_FOR_ANNUAL_UPFRONT`, etc.) se usan tal cual; `ANNUAL_UPFRONT_TERMS_NOT_ACCEPTED` y `ANNUAL_UPFRONT_USE_REQUEST_ENDPOINT` son códigos nuevos de esta fase.

## Cambios del 7-nov

Decisiones nuevas de Gabriel (D-520 a D-523 en el [[Registro de decisiones de facturación]]); el resto de la spec no se reescribe y sigue vigente.

- **08a (elegibilidad):** suma la Policy de exclusión en el `PolicySet` `ANNUAL_UPFRONT_REQUEST` (propuesto `ANNUAL_UPFRONT_MONTHLY_ALREADY_USED`, código a confirmar): no es elegible quien pagó o inició el pago de una cuota mensual del año lectivo (D-520). Suma la validación fecha límite <= vencimiento de la primera cuota (D-522).
- **08b / 08d (reintento):** un pedido caído por vencimiento o rechazo no gasta la opción; se puede volver a pedir mientras no haya cuota mensual pagada o iniciada y dentro de la fecha límite (D-521, precisa D-446).
- **08f (UI):** estado «Ya no disponible» cuando rige la exclusión; mockup versión 5: https://claude.ai/artifact/LNwMif7mS9ZAnMmSx5Gt4N
- **Fuera de V2-08:** la matrícula anticipada desde septiembre (D-523) queda decidida pero sin spec.
- **Año lectivo configurable (D-524):** el mockup v5 usa febrero a diciembre (11 cuotas) como UNO de los dos casos configurables; el default es marzo a diciembre (10 cuotas). Los renglones del anual son las cuotas del período configurado y el tope de 10 de `Invoice.java:63` hay que subirlo. Ver [[Impacto del año lectivo configurable (7-nov)]].
