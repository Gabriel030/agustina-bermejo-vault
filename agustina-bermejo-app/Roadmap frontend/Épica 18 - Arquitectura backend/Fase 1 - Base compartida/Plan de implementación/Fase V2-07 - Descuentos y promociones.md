---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-07 — Descuentos y promociones

Fase del [[Propuesta - Motor de facturación v2]] (§4.8, §14). Reemplaza las tres fuentes de descuento que hoy conviven (`Scholarship`, `Promotion`/`PromotionRedemption` y el descuento de ingreso leído suelto) por un único modelo: un **catálogo de promociones** (`DiscountDefinition`) y la **promoción otorgada a una inscripción** (`StudentDiscount`), sobre el que la emisión elige **una sola promoción por renglón**, la más favorable para el alumno, calculada sobre el **precio final** (D-240, D-295, D-301).

Modelo de precio y promoción (D-240): **precio base − descuento de marketing = precio final** (el descuento de marketing es parte del precio versionado y lo construye V2-06b1); **la promoción es aparte** y se aplica sobre el precio final. Tipos de promoción: **beca, promoción de cohorte o de marketing con cupo, pago anual, forma de pago**. Los cupones van al backlog.

Obligatorios: [[Arquitectura y patrones - Motor de facturación v2]] (subdominio `billing.discount`, pipeline de 4 etapas, cuatro lugares de validación, ArchUnit) y [[Estrategia de pruebas - Motor de facturación v2]] (matriz, invariantes, PIT 90 %, jqwik, `@Tag`). Convenciones: [[Plan de implementación - Base compartida]]. Reglas: [[Registro de decisiones de facturación]] (manda sobre esta spec). Código citado: `origin/develop` `7539d2ac` (merge de #189), rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo aclaración. Insumo: la Definition of Ready del 9-oct (`scratchpad/orquestacion/DOR-V2-07-09.md`), corregida con D-236…D-301.

## Entregas

Cuatro paquetes (detalle, estimación y orden en "Partición en paquetes"). El antiguo **V2-07d (beca retroactiva) no existe**: lo eliminó D-238.

| Paquete | Qué es | Migración | Depende de | Base → ×1,5 |
|---|---|---|---|---|
| **V2-07a** Catálogo de promociones | `DiscountDefinition` con tipo, cálculo, tipo de factura, cuotas, disponible desde/hasta, prioridad, tope y cupo; costo estimado; circuito propuesta/aprobación (D-217) | sí | V2-06b1 | ~110k → ~165k |
| **V2-07b** Becas otorgadas y selección por renglón | `StudentDiscount` + máquina + historial; otorgar y revocar becas (D-238, D-282, D-284); selección por renglón con el orden de D-295; consumo con lock; fin de `Scholarship*` | sí | 07a | ~135k → ~200k (+150k revisión) |
| **V2-07c1** Promociones de cohorte con cupo | adquisición al inscribirse con cupo, caída a la siguiente elegible, aviso al director (D-240, D-295), cuotas que se corren y "disponible hasta" (D-074, D-283); fin de `Promotion*` | sí | 07b | ~115k → ~170k (+150k revisión) |
| **V2-07c2** Ingreso de cohorte, reemisión y cierre del modelo | descuento de ingreso de un solo uso (D-287), reemisión con el mismo descuento (D-286), foto del cálculo en el renglón (D-295), FK y `NOT NULL` de `student_discount_id` (D-199), reporte de beneficios perdidos | sí | 07c1, V2-03b2 | ~95k → ~145k (+150k revisión) |

Total ≈ 455k base → **~680k con ×1,5**, más ~450k de revisión independiente (tres paquetes mueven plata). La propuesta estimaba 400k; la diferencia sale del circuito de aprobación (D-217), del cupo (D-240), de la selección por renglón (D-301) y del reemplazo de las tres fuentes viejas.

## Depende de

- **V2-06b1** (precio versionado con descuento de marketing): la emisión factura el **precio final** y el renglón guarda `price_version_id` más la base y el descuento de marketing (ver [[Fase V2-06 - Configuración versionada]], "Cambio de fondo: el precio lleva un descuento de marketing (D-240)"). La promoción se calcula sobre el monto del renglón, que desde V2-06b1 es el precio final. El costo estimado del cupo (07a) lee el precio final vigente con `PriceReader.findPriceVersionEffectiveOn` (V2-06b1).
- **V2-06a2** (mergeado, #186): ámbito `COHORT_ENTRY` versionado; `BillingConfigurationReader.cohortEntryDiscountEffectiveOn` (`billing/configuration/service/BillingConfigurationReader.java:72-74`) ya lo lee a la fecha de precio (`billing/invoice/service/legacy/CohortEntryDiscountCandidateStrategy.java:44`).
- **V2-00c2** (mergeado): `BillingOperationPipeline`, `AuthorizationRequest`, `DirectorAuthorizationHandler` (`billing/authorization/service/DirectorAuthorizationHandler.java:12-19`, que ya acepta un vencimiento por pedido vía `DirectorApprovable.authorizationExpiresOn()`), `ExpireAuthorizationRequestsJob` (00:15).
- **V2-01a** (mergeado): `InvoiceDiscount` y la tabla `invoice_discount` con un descuento por renglón (`V91__billing_v2_invoice_and_current_account.sql:185-204`, `uk_invoice_discount_line` en `:198`, `CHECK discount_amount > 0 and <= base_amount` en `:201`); `StateTransitionTable` (`shared/domain/statemachine/StateTransitionTable.java`).
- **V2-02c** (mergeado): emisión con `InvoiceDiscountEnrichmentHandler` + `InvoiceDiscountCalculator` + estrategias por tipo (`billing/invoice/operation/`).
- **V2-03b2** (solo para 07c2): cancelación por NC `BILLING_ERROR` con liberación de clave y reemisión (D-202, D-245). D-286 necesita saber que una cuota se canceló por error para devolver el consumo.

**Lo que completa:** D-075 (descuento como objeto completo), D-129 del lado del otorgamiento, D-157 (fin de `ScholarshipScope`), D-199 (FK y `NOT NULL`), D-212/D-287 (el ingreso de cohorte deja de ser un descuento sin `StudentDiscount`).

**Queda sin resolver** (y quién lo retoma):
- Aplicación del **pago anual** como promoción (D-298) y las Policies D-130/D-158: **V2-08**. Esta fase deja el tipo `ANNUAL_UPFRONT` en el catálogo y el dato `StudentDiscount` de beca `ACTIVE` que la Policy consulta. Hay una contradicción abierta (pregunta Q7-5).
- **Forma de pago** (efectivo): tipo en el catálogo, sin mecanismo de aplicación hasta la respuesta de Q7-4.
- **Cupones** (D-240): backlog, fuera de V2-07.
- Pantallas: catálogo, otorgar beca con la explicación de la regla de D-282, bandeja (D-221) en **V2-16**; lo que ve el alumno (regla de D-282 explicada) en **V2-14**. Correcciones del mockup [[Gestión · Configuración y descuentos]] que piden las decisiones: quitar la NC de la beca retroactiva (D-238), quitar el tipo "Cohorte" del formulario de nuevo descuento (D-287), quitar el porcentaje del tema "Pago anual" de Configuración (D-298).
- Devolver el consumo de un borrador descartado en modo `REVIEW`: **V2-11b** (usa el mismo `releaseDiscountConsumption` de 07c2).

## Decisiones que implementa

| ID | Qué hace esta fase | Implementación al mergear |
|---|---|---|
| D-240 | Promoción aparte sobre el precio final; tipos; cupo como cantidad de personas con costo estimado; al agotarse corta para inscripciones nuevas y avisa al director; quien la tenía la conserva | `implementada` (forma de pago, `parcial` por Q7-4; cupones, backlog) |
| D-295 | Gana la que deja el menor precio final del renglón; empate por tipo (beca > cohorte > pago anual > forma de pago) y después la otorgada primero; foto guardada; cupo agotado cae a la siguiente elegible | `implementada` (posición de la prioridad, Q7-2) |
| D-301 | Selección por renglón; una sola promoción por renglón | `implementada` |
| D-073 | Sin acumulación (precisada por D-295) | `implementada` (re-etiquetada sobre `StudentDiscount`) |
| D-074 | La promoción que no gana no consume ("0 de 3") y se corre hacia adelante | `implementada` para promociones; para becas la reemplaza D-282 |
| D-075 | Descuento como objeto: tipo, cálculo fijo o %, a qué factura aplica, cuotas N o sin límite, prioridad, tope; renglón con base, monto positivo y avance "N de M" | `implementada` |
| D-076 | En la emisión se recorta a la base y se registra el monto efectivo | `implementada` (la parte "manual", Q7-1) |
| D-129 | Un solo tipo de factura por definición; "solo el mayor" entre las del mismo tipo; `DISCOUNT_INVOICE_TYPE_MISMATCH` al otorgar | `implementada` |
| D-150 | Beca 100 % → factura $0 `PAID` automática | `implementada` (regresión sobre `StudentDiscount`) |
| D-157 | Beca solo a cuotas; la matrícula se bonifica con otra promoción | `implementada` (borra `ScholarshipScope`) |
| D-238 | Beca sin retroactivo: inicio ≥ próxima cuota a emitir; la propuesta vence al llegar el período de inicio; nunca NC | `implementada` (borra la NC de `ScholarshipGrantSupport`) |
| D-282 | Beca por rango de meses; el mes que pierde se pierde sin correrse | `implementada` (texto en pantalla: V2-16, V2-14) |
| D-283 | Cada promoción define "disponible hasta"; las cuotas no usadas vencen ese día | `implementada` |
| D-284 | Revocar solo hacia adelante, con motivo; el administrativo propone, el director aprueba o revoca directo | `implementada` |
| D-285 | Prioridad y después el otorgado primero | `implementada` dentro del orden de D-295 (Q7-2) |
| D-286 | Cuota cancelada por error y reemitida: mismo descuento y misma cuota "N de M"; la cancelación devuelve el consumo | `implementada` |
| D-287 | Ingreso de cohorte: el valor vive en la configuración (D-212); la emisión registra un descuento de un solo uso; "Cohorte" sale del catálogo | `implementada` |
| D-018, D-019, D-212, D-234 | Ingreso configurable por cohorte, vigente a la fecha de emisión; la matrícula pagada en la admisión no lleva descuento | `implementada` (regresión) |
| D-199 | `invoice_discount.student_discount_id` con FK y `NOT NULL` | `implementada` |
| D-217, D-176, D-221, D-223, D-225 | Catálogo y becas por el circuito de la configuración: el administrativo propone (`AuthorizationRequest`), el director aprueba o carga directo; retiro de la propia propuesta; bandeja única | `implementada` (bandeja, V2-16) |
| D-036 | Lo emitido no cambia; lo otorgado conserva su cálculo aunque cambie la definición | `implementada` |
| D-097, D-099, D-171 | Moneda de la oferta; HALF_UP por renglón; ningún monto negativo | `implementada` (suma cobertura) |
| D-110 | Preceptor, docente y alumno no operan descuentos | `implementada` |
| D-298 | El pago anual es una promoción del catálogo | `parcial (V2-08)` |
| D-130, D-158 | Becado no elige anual; con anual no se otorga beca | `pendiente (V2-08)`, ver Q7-5 |
| D-078 | Reemplazada por D-238 | se borra el código que la implementaba |

---

## Flujos (spec funcional)

### F1. Catálogo de promociones (V2-07a; D-075, D-129, D-157, D-217, D-240, D-283, D-287)

1. El administrativo o el director carga una promoción: nombre, **tipo** (beca, cohorte o marketing, pago anual, forma de pago; **no** "Cohorte de ingreso", D-287), **tipo de factura** al que aplica (uno solo, D-129: cuota mensual, matrícula, pago anual, materia recursada, derecho de examen, título o cargo administrativo; nunca recargo), **cálculo** (porcentaje o monto fijo; en la beca, el porcentaje lo fija cada otorgamiento), **cantidad de cuotas** (solo cuota mensual; vacío = sin límite), **disponible desde** y **disponible hasta** (D-283), **prioridad** (1 = la más alta), **tope por factura** opcional (monto) y, para cohorte o marketing, **alcance** (carrera, cohorte de la carrera o curso), **ventana de inscripción** y **cupo** opcional en cantidad de personas.
2. La validación en vivo (`POST /discount-definitions/validation`) devuelve todas las violaciones a la vez.
3. Si la carga el **administrativo**: 202 y queda un `AuthorizationRequest` `PENDING` en Aprobaciones; la promoción no existe hasta que el director la aprueba. Si la carga el **director**: 201, `ACTIVE`, auditada como publicación directa (D-223). El administrativo puede retirar su propuesta mientras esté pendiente (D-225).
4. El catálogo muestra, por promoción con cupo, el **costo estimado** = ahorro por cuota sobre el precio final vigente × cuotas × cupo, y cuántos lugares del cupo se usaron.
5. **Cerrar** una promoción (deja de poder adquirirse u otorgarse; lo ya otorgado sigue): el director directo, el administrativo por propuesta. Los valores de una promoción aprobada no se editan: cambiarla es cerrar y crear otra (lo otorgado conserva su foto, D-036).

Criterios:
- Dado un porcentaje de 0 % o un monto de 0,00, cuando se crea, entonces 400 `INVALID_DISCOUNT_DEFINITION`; dado 100,01 %, entonces 400.
- Dado una promoción para "recargo", entonces 400; dado una beca para matrícula, entonces 400 `SCHOLARSHIP_ONLY_FOR_MONTHLY_INSTALLMENTS` con el texto "para bonificar la matrícula, creá una promoción de tipo matrícula" (D-157).
- Dado el tipo "Cohorte de ingreso", entonces 400 `DISCOUNT_TYPE_NOT_IN_CATALOG` (D-287).
- Dado una promoción de matrícula con cantidad de cuotas, entonces 400 `INSTALLMENT_COUNT_ONLY_FOR_MONTHLY_INSTALLMENTS`; dado "disponible hasta" anterior a "disponible desde", entonces 400.
- Dado una promoción de cohorte de 3 cuotas al 10 % con cupo 2 y precio final de la cuota 100.000,00, cuando se consulta el catálogo, entonces el costo estimado es 60.000,00 (D-240); sin cupo o sin cantidad de cuotas, el costo se informa como "sin límite" (no se calcula).
- Dado un administrativo que crea una promoción, entonces 202 y queda pendiente; cuando el director la aprueba, entonces queda `ACTIVE`; dado el director, entonces 201 sin pedido (D-217, D-223).
- Dado un monto fijo en ARS para una carrera en USD, entonces 400 `CURRENCY_MISMATCH` (D-097).

### F2. Otorgar una beca (V2-07b; D-238, D-282, D-157, D-129, D-217)

1. Desde la inscripción (carrera o curso), el administrativo o el director otorga una beca: **porcentaje** (o monto fijo en la moneda de la oferta), **desde la cuota de** y **hasta la cuota de** (por defecto, el último mes del año lectivo), **motivo**.
2. **Desde** tiene que ser la **próxima cuota a emitir** o una posterior (D-238): si la cuota de ese mes ya está emitida, se rechaza. Nunca se emite una nota de crédito por cuotas ya emitidas; si hay que compensar algo emitido, es una NC por error de facturación de V2-03b (D-238).
3. Del **director**: rige al instante (`StudentDiscount` `ACTIVE`). Del **administrativo**: 202 y queda pendiente en Aprobaciones; **si el director no la aprueba antes del primer día del período de inicio, vence** (D-238, como D-180) y aprobarla después da 409.
4. La beca aplica a las **cuotas mensuales de ese rango**. Cada mes del rango es "cuota N de M" (M = meses del rango). **Si en un mes gana otra promoción más favorable, ese mes de la beca se pierde y la beca no se extiende** (D-282). La matrícula nunca la toma (D-157).

Criterios:
- Dado marzo ya emitida, cuando el director otorga una beca del 50 % desde marzo, entonces 409 `SCHOLARSHIP_START_BEFORE_NEXT_INSTALLMENT`; desde abril, se acepta: abril sale con el 50 %, marzo no cambia y no hay ninguna NC (D-238).
- Dado una propuesta del administrativo del 25/2 desde marzo sin decidir, cuando llega el 1/3, entonces vence; aprobarla el 5/3 da 409 de pedido vencido y el administrativo recibe el aviso (D-238, D-180).
- Dado una beca de marzo a junio y una promoción más favorable en abril, entonces la beca se aplica en marzo ("1 de 4"), mayo ("3 de 4") y junio ("4 de 4"), abril se pierde y la beca no se extiende a julio (D-282).
- Dado una beca de tipo cuota, cuando se intenta otorgar sobre la matrícula, entonces 409 `DISCOUNT_INVOICE_TYPE_MISMATCH` (D-129).
- Dado una beca en monto fijo de 10.000,00 ARS sobre una carrera en USD, entonces 400 `CURRENCY_MISMATCH` (D-097; igual que a12, corregido 2026-10-15).
- Dado un administrativo que otorga una beca del 25 %, entonces 202, la beca no está `ACTIVE` y la cuota siguiente se emite sin ella; cuando el director aprueba (antes del inicio), entonces la próxima cuota lleva 25 % (D-217).

### F3. Revocar una beca (V2-07b; D-284)

1. El director revoca directo; el administrativo propone y el director aprueba. **Motivo obligatorio.**
2. Rige **desde la próxima cuota a emitir en el momento en que se ejecuta** (al aprobarse, si la propuso el administrativo). Lo emitido no cambia (D-036). No hay nota de débito ni crédito.

Criterios:
- Dado una beca `ACTIVE` revocada el 10/6, entonces las cuotas emitidas antes no cambian y la de julio sale sin beca; sin motivo, 400 `REVOCATION_REASON_REQUIRED` (D-284).
- Dado una beca `REVOKED` o `ENDED`, cuando se intenta revocar, entonces 409 `ILLEGAL_STUDENT_DISCOUNT_TRANSITION`.
- Dado una beca del 50 % revocada desde junio, cuando el mismo día se otorga una del 25 % desde junio, entonces las dos existen (sin error de unicidad) y junio sale con 25 % (hoy lo impide `V50__becas_y_deuda_global.sql:19-22`).

### F4. Promoción de cohorte o marketing con cupo (V2-07c1; D-240, D-295, D-283, D-074)

1. Cuando el alumno elige el plan de pago de una inscripción (mismo momento que hoy: `billing/usecase/paymentplan/SelectPaymentPlanForProgramService.java:80`, `SelectPaymentPlanForCourseService.java:75`), se buscan las promociones de cohorte o marketing `ACTIVE` cuyo alcance incluye la oferta (y la cohorte, si la promoción la acota) y cuya **ventana de inscripción** contiene la fecha de inscripción.
2. Se le otorga (como `StudentDiscount`, origen "adquirida al inscribirse") la que corresponda según Q7-3 (recomendado: **solo la más favorable con cupo disponible**; si la más favorable tiene el cupo agotado, **cae a la siguiente elegible**, D-295). Cada otorgamiento ocupa un lugar del cupo.
3. **Al agotarse el cupo** (el último lugar se ocupa), la promoción deja de adquirirse y **se avisa al director** (una vez). Quienes ya la tenían la conservan (D-240).
4. En la emisión, la promoción se aplica solo si la fecha de emisión es ≤ "disponible hasta" (D-283) y le quedan cuotas. Si pierde contra otra más favorable, **no consume** y queda "0 de 3" (D-074); las cuotas se corren hacia adelante hasta "disponible hasta".

Criterios:
- Dado una promoción de cohorte de 3 cuotas al 10 % con cupo 2, cuando se inscriben tres alumnos dentro de la ventana, entonces los dos primeros la tienen, el tercero no, y el director recibe un aviso; los dos primeros la conservan (D-240).
- Dado dos promociones elegibles y la más favorable sin cupo, cuando el alumno elige plan, entonces recibe la siguiente elegible (D-295).
- Dado una promoción de 3 cuotas disponible hasta el 30/6 con 1 cuota usada, cuando se emite la cuota del 1/7, entonces no se aplica y quedan 2 sin usar (D-283).
- Dado una promoción del 30 % por 3 cuotas y una beca del 50 % de marzo a abril, cuando se emiten marzo, abril y mayo, entonces marzo y abril llevan la beca, la promoción sigue "0 de 3" y mayo lleva la promoción "1 de 3" (D-074, D-282).
- Dado dos inscripciones simultáneas que toman el último lugar del cupo, entonces solo una lo obtiene (lock de la definición).

### F5. Emisión: una promoción por renglón, la más favorable (V2-07b y V2-07c2; D-295, D-301, D-285, D-076, D-150, D-129)

1. Para cada renglón de la factura, se juntan los candidatos: promociones otorgadas a la inscripción (`ACTIVE`) cuyo tipo de factura coincide con el de la factura (D-129), que cubren el período (beca, D-282) o tienen cuotas y siguen disponibles (D-283), y, en la matrícula de ingreso, el descuento de ingreso de la cohorte vigente a la fecha de emisión (D-287, D-212).
2. Cada candidato calcula su **ahorro en pesos sobre el precio final del renglón**: porcentaje × precio final, o monto fijo; recortado al **tope por factura** si lo tiene; recortado al monto del renglón (D-076). Redondeo HALF_UP a 2 decimales (D-099).
3. **Gana uno solo** (D-295): (1) el mayor ahorro; (2) si empatan, por tipo: beca > cohorte o marketing > pago anual > forma de pago; (3) la prioridad (1 = la más alta, D-285; posición sujeta a Q7-2); (4) la otorgada primero (`grantedAt`, después `id`). El resultado no depende del orden en que llegan los candidatos.
4. Se registra en el renglón (`invoice_discount`): referencia a la `StudentDiscount`, base, monto efectivo, avance "N de M" y la **foto del cálculo** (cuál, porcentaje o monto, fecha de emisión). Nunca se recalcula después (D-295, D-036).
5. Solo la ganadora **consume** (D-074): beca → su mes; promoción → una cuota. Si la promoción llega a su última cuota, pasa a `EXHAUSTED`.
6. Total = renglón − descuento ≥ 0; si queda en 0, la factura nace `PAID` sin imputaciones (D-150).

Criterios:
- Dado un precio final de 100.000,00, una promoción del 10 % y otra de 12.000,00 fijos, entonces gana la de 12.000,00; dado una beca del 10 % y una promoción de cohorte de 10.000,00 (mismo ahorro), entonces gana la beca; dado dos de forma de pago con igual ahorro, entonces la otorgada primero; dado un cambio posterior del porcentaje de la promoción elegida, entonces la cuota ya emitida conserva la foto (D-295).
- Dado una factura con cuota y materia recursada, una beca de cuota 30 % y una promoción de recursada 20 %, entonces la cuota lleva la beca y la recursada la promoción (D-301).
- Dado una cuota con precio base 100.000,00 y descuento de marketing del 50 %, cuando se emite con una promoción del 10 %, entonces el descuento es 5.000,00 (sobre el final) y el total 45.000,00 (D-240).
- Dado una promoción del 20 % con tope de 12.000,00 sobre una cuota de 80.000,00, entonces el descuento es 12.000,00 con base 80.000,00.
- Dado un monto fijo de 100.000,00 sobre una cuota de 80.000,00, entonces se registra 80.000,00 efectivo, total 0,00 y `PAID` automática (D-076, D-150).
- Dado una beca del 33,33 % sobre 80.000,00, entonces 26.664,00 y total 53.336,00; dado 12,5 % sobre 80.000,05, entonces 10.000,01 (D-099).
- Dado una beca del 50 % y una promoción de matrícula del 30 % otorgada aparte, cuando se emiten la matrícula y la cuota del mismo mes, entonces la matrícula lleva 30 % y la cuota 50 % (D-157, D-129).

### F6. Descuento de ingreso de la cohorte (V2-07c2; D-287, D-212, D-018, D-019, D-234)

1. Al emitir la matrícula de ingreso, si la cohorte tiene un descuento de ingreso vigente a la fecha de emisión (configuración versionada `COHORT_ENTRY`), se crea **en la misma operación** una `StudentDiscount` de un solo uso (origen "ingreso de cohorte", con la versión de configuración usada) y compite como un candidato más en ese renglón (D-295).
2. La matrícula pagada en la solicitud de admisión no lleva descuento de ingreso (D-019).

Criterios:
- Dado una cohorte de agosto con 30 % vigente, cuando se emite la matrícula de ingreso, entonces lleva 30 % registrado como de un solo uso y la `StudentDiscount` queda `EXHAUSTED` (D-287).
- Dado una cohorte con 10 % vigente y una versión de 15 % desde el 1/12, cuando se emite una matrícula de ingreso el 30/11 y otra el 1/12, entonces 10 % y 15 % (D-212).
- Dado un ingresante que pagó la matrícula en la admisión, cuando elige plan, entonces no se emite otra matrícula ni descuento de ingreso (D-019).

### F7. Cancelación por error y reemisión (V2-07c2; D-286, D-202)

1. Cuando una factura se cancela por NC `BILLING_ERROR` con liberación de clave (V2-03b2), su descuento **devuelve el consumo** (`consumption_released_at` en el `invoice_discount`); si la promoción estaba `EXHAUSTED`, vuelve a `ACTIVE`.
2. La cuota reemitida vuelve a elegir y, si gana la misma promoción, lleva **la misma cuota "N de M"**.

Criterios:
- Dado abril emitida como cuota 2 de 3 de una promoción y cancelada por error de facturación, cuando se reemite, entonces es otra vez la cuota 2 de 3 y la promoción no avanzó (D-286).
- Dado una beca de abril a junio con abril cancelada por error, cuando se reemite abril, entonces vuelve a llevar la beca como "1 de 3".
- Dado una cancelación por motivo `CANCELLATION` (sin reemisión, D-245), entonces también se devuelve el consumo de la promoción (la cuota no se cobra).

---

## Patrón de diseño usado

- **Strategy (reutilizada de V2-02c)** — `InvoiceDiscountCandidateStrategy` (`billing/invoice/operation/InvoiceDiscountCandidateStrategy.java`), una por origen de candidato: `ScholarshipCandidateStrategy` (beca por rango de meses), `CohortPromotionCandidateStrategy` (cuotas que se corren), `CohortEntryCandidateStrategy` (un solo uso). Cada tipo calcula su elegibilidad y su avance distinto; la elección entre ellos es una regla aparte. Elegido sobre un `switch` por tipo porque V2-08 suma `AnnualUpfrontCandidateStrategy` sin tocar la calculadora.
- **Specification / Policy (reutilizada)** — la elección del ganador es un `PolicySet<DiscountContest>` con `BestDiscountPerInvoiceLinePolicy`, que reemplaza a `BestDiscountPerInvoiceTypePolicy` (`billing/invoice/policy/issuing/BestDiscountPerInvoiceTypePolicy.java:17-21`). El orden total de D-295 vive en un único `Comparator` (`DiscountCandidateRanking`), probado con jqwik.
- **Aggregate + State con tabla declarativa** — `StudentDiscount` con `StudentDiscountStatusStateMachine` sobre `StateTransitionTable` de V2-01 (reutilizada tal cual) e historial append-only. `DiscountDefinition` con la misma tabla (`ACTIVE → CLOSED`).
- **Value Object (reutilizado)** — `MonetaryAdjustment` (`shared/domain/MonetaryAdjustment.java:5`, `Nominal`/`Proportional`) para el cálculo; `NonNegativeMoney` para base, tope y montos; `Percentage` para porcentajes. Nuevo VO `ScholarshipPeriodRange(YearMonth from, YearMonth to)` con `contains`, `monthCount`, `ordinalOf(period)`.
- **Snapshot (Memento)** — `StudentDiscount` guarda la foto del cálculo, tope y prioridad al otorgarse; `invoice_discount` guarda la foto del cálculo aplicado (D-295, D-036). La definición puede cerrarse sin afectar lo otorgado ni lo emitido.
- **Pipeline + Chain of Responsibility (reutilizado de V2-00c2)** — `CREATE_DISCOUNT_DEFINITION`, `CLOSE_DISCOUNT_DEFINITION`, `GRANT_STUDENT_DISCOUNT`, `REVOKE_STUDENT_DISCOUNT` pasan por `BillingOperationPipeline` con `DirectorAuthorizationHandler` (D-217); la beca declara su vencimiento con `authorizationExpiresOn()` = primer día del período de inicio (D-238).
- **Pessimistic lock + barrera en la base** — el consumo se serializa con `select … for update` de la `StudentDiscount` dentro de la transacción de emisión, y un único parcial en `invoice_discount (student_discount_id, installment_number) where consumption_released_at is null` impide "4 de 3" aunque falle el lock. El cupo se serializa con lock de la `DiscountDefinition`.

## Decisiones de diseño (técnicas, con su motivo)

1. **Nombres: `DiscountDefinition` (catálogo, en pantalla "promoción") y `StudentDiscount` (otorgada).** Son los que fija [[Arquitectura y patrones - Motor de facturación v2]] (subdominio `billing.discount`) y la columna existente `invoice_discount.student_discount_id`. No se usa `Promotion` porque convive hasta 07c1 con la entidad JPA vieja `billing/entity/Promotion.java` y dos `@Entity` con el mismo nombre simple chocan en Hibernate.
2. **El consumo se deriva del renglón, no de un contador.** "N de M" de una promoción = 1 + cantidad de `invoice_discount` vivos (`consumption_released_at is null`) de esa `StudentDiscount`; en la beca, N = posición del período dentro del rango. Así la devolución de D-286 es marcar una fecha, sin un contador que se desincronice (riesgo R-02 de la DoR), y el índice único es la barrera final.
3. **La propuesta pendiente no crea una `StudentDiscount`.** El pipeline guarda la operación en el `AuthorizationRequest` y la re-ejecuta al aprobar (patrón de V2-03b), re-validando D-238 en ese momento. La bandeja (D-221) lista lo pendiente; no hay estado `PROPOSED` en el agregado.
4. **"Disponible hasta" y el fin del rango de la beca se evalúan por fecha, no con un job.** Una promoción vencida o una beca cuyo rango terminó no se marcan con una transición: la estrategia simplemente no las propone y la lectura informa "vencida" o "finalizada". Evita un job más (mismo criterio que R-16 de la DoR).
5. **El tipo de factura sigue siendo el criterio de aplicabilidad (D-129)**; la selección pasa a ser por renglón (D-301). En las facturas de un solo renglón es equivalente; en la anual de V2-08 solo compiten las promociones de tipo pago anual, salvo que Q7-5 diga otra cosa.
6. **Fin de la inscripción:** cuando la inscripción termina (baja, egreso, curso terminado), sus `StudentDiscount` `ACTIVE` pasan a `ENDED` por el evento de fin (reemplaza `ScholarshipService.cancelActiveFor*`, `billing/service/ScholarshipService.java:16-32`).
7. **La base del descuento es el monto del renglón**, que desde V2-06b1 es el precio final; el descuento de marketing nunca es una `StudentDiscount` (vive en la versión del precio).

## Diseño técnico

### Paquetes

`billing/discount/{domain,policy,operation,usecase,service,repository,controller,dto,exception}`. La calculadora y las estrategias de emisión siguen en `billing/invoice/operation/` (son parte del pipeline de `ISSUE_INVOICE`) pero las estrategias nuevas se mueven a `billing/discount/service/` y se registran por la interfaz. `V2_BILLING_PACKAGES` suma `billing.discount..`; PIT suma `billing.discount.domain..`, `billing.discount.policy..` y `DiscountCandidateRanking` a `targetClasses` (y al patrón del job `local-tests-log`). Se borran (07b) `billing/entity/Scholarship*.java`, `ScholarshipScope`, `ScholarshipRepository`, `ScholarshipGrantSupport`, `ScholarshipService`, `billing/usecase/scholarship/*`, `billing/invoice/service/legacy/ScholarshipDiscountCandidateStrategy.java`; (07c1) `billing/entity/Promotion*.java`, `PromotionRedeemer`, `PromotionBuilder`, `billing/usecase/promotion/*`, `PromotionDiscountCandidateStrategy`, `PromotionDiscountInstallmentCapPolicy`; (07c2) `CohortEntryDiscountCandidateStrategy`, `CohortEntryDiscountAppliesPolicy`, `DiscountAmounts` y el paquete `billing/invoice/service/legacy/`.

### Enums

- `DiscountType` (existe, `billing/invoice/domain/DiscountType.java`): pasa a `SCHOLARSHIP`, `COHORT_PROMOTION` (ex `PROMOTION`), `ANNUAL_UPFRONT`, `PAYMENT_METHOD`, `COHORT_ENTRY`. `MANUAL` se conserva solo si Q7-1 lo confirma. Orden de desempate (D-295) en `DiscountTypeRank`: `SCHOLARSHIP` 1, `COHORT_PROMOTION` 2, `ANNUAL_UPFRONT` 3, `PAYMENT_METHOD` 4; `COHORT_ENTRY` con el rango de "cohorte" (2) salvo que Q7-1 diga otra cosa.
- `DiscountDefinitionStatus`: `ACTIVE`, `CLOSED`.
- `StudentDiscountStatus`: `ACTIVE`, `EXHAUSTED`, `REVOKED`, `ENDED`.
- `StudentDiscountOrigin`: `DIRECT_GRANT` (beca), `ACQUIRED_ON_ENROLLMENT` (cohorte o marketing), `COHORT_ENTRY_CONFIGURATION` (ingreso), y `ANNUAL_UPFRONT_REQUEST` reservado para V2-08.
- `StudentDiscountEvent`: `DISCOUNT_GRANTED`, `LAST_INSTALLMENT_CONSUMED`, `CONSUMPTION_RETURNED`, `DISCOUNT_REVOKED`, `ENROLLMENT_ENDED`.

### `DiscountDefinition` (tabla `discount_definition`)

| Campo | Regla |
|---|---|
| `name` | obligatorio, ≤ 200 |
| `discountType` | `SCHOLARSHIP`, `COHORT_PROMOTION`, `ANNUAL_UPFRONT`, `PAYMENT_METHOD` (nunca `COHORT_ENTRY`, D-287) |
| `applicableInvoiceType` (`InvoiceType`) | uno; nunca `LATE_FEE` (D-129); `SCHOLARSHIP` solo `MONTHLY_INSTALLMENT` (D-157); `ANNUAL_UPFRONT` solo `ANNUAL_UPFRONT` |
| `calculation` (`MonetaryAdjustment`, jsonb) | > 0; % ≤ 100 (VO). Nulo solo en `SCHOLARSHIP` (lo fija cada otorgamiento) |
| `installmentsTotal` | solo `MONTHLY_INSTALLMENT`; nulo = sin límite; ≥ 1 |
| `availableFrom`, `availableUntil` | `availableFrom` obligatorio; `availableUntil ≥ availableFrom` o nulo (D-283). Lo ya emitido no cambia aunque `availableFrom` sea pasado (D-036) |
| `priority` | ≥ 1 (1 = la más alta) |
| `capPerInvoice` (`NonNegativeMoney`) | opcional; > 0; en la moneda del alcance |
| `programId` / `programCohortId` / `courseId` | alcance de `COHORT_PROMOTION` (exactamente uno de carrera o curso; la cohorte acota la carrera) |
| `enrollmentWindowFrom`, `enrollmentWindowTo` | solo `COHORT_PROMOTION` |
| `quota` | opcional, ≥ 1 (personas) |
| `quotaExhaustedNotifiedAt` | aviso único al director (D-240) |
| `status`, `createdBy/At`, `directPublication`, `authorizationRequestId`, `closedBy/At`, `closureReason` | auditoría |
| `version` | lock optimista; el cupo usa además `for update` |

Métodos: `DiscountDefinition.createDiscountDefinition(DiscountDefinitionDraft, StatusChangeActor)`, `closeDiscountDefinition(String reason, StatusChangeActor)`, `isAvailableForAcquisitionOn(LocalDate)`, `estimateQuotaCost(NonNegativeMoney finalInstallmentPrice)` (devuelve `Optional<NonNegativeMoney>`, vacío = "sin límite").

Seed de la migración de 07a: una definición "Beca" (`SCHOLARSHIP`, `MONTHLY_INSTALLMENT`, prioridad 1, sin tope, `ACTIVE`, publicación directa del proceso) para que los otorgamientos tengan definición desde el primer día.

### `StudentDiscount` (tabla `student_discount`)

| Campo | Regla |
|---|---|
| `programEnrollmentId` xor `courseEnrollmentId`, `studentId`, `currency` | la inscripción y su moneda (D-097) |
| `discountDefinitionId` | obligatorio salvo `COHORT_ENTRY_CONFIGURATION` (lleva `configurationVersionId`) |
| `discountType`, `applicableInvoiceType`, `origin` | foto de la definición |
| `calculation` (`MonetaryAdjustment`), `capPerInvoice`, `priority` | foto al otorgar (D-036) |
| `scholarshipFromPeriod`, `scholarshipToPeriod` | solo beca (`ScholarshipPeriodRange`, D-282) |
| `installmentsTotal`, `availableUntil` | solo promociones (D-074, D-283) |
| `status` | máquina |
| `grantedAt`, `grantedBy`, `reason`, `authorizationRequestId` | `grantedAt` desempata (D-295) |
| `revokedAt`, `revokedBy`, `revocationReason`, `revokedFromPeriod` | D-284 |
| `statusChanges` (`StudentDiscountStatusChange`, append-only) | evento, desde, hacia, actor, motivo |

Máquina (`StudentDiscountStatusStateMachine`, tabla completa en el test exhaustivo):

| Desde | Evento | Hacia |
|---|---|---|
| ∅ | `DISCOUNT_GRANTED` | ACTIVE |
| ACTIVE | `LAST_INSTALLMENT_CONSUMED` (solo con `installmentsTotal`) | EXHAUSTED |
| ACTIVE, EXHAUSTED | `CONSUMPTION_RETURNED` | ACTIVE |
| ACTIVE | `DISCOUNT_REVOKED` | REVOKED |
| ACTIVE | `ENROLLMENT_ENDED` | ENDED |

Todo otro par: `IllegalStudentDiscountTransitionException` (409, `ILLEGAL_STUDENT_DISCOUNT_TRANSITION`). `REVOKED` y `ENDED` terminales; `EXHAUSTED` solo vuelve por devolución de consumo (D-286). Castellano en pantalla: Vigente · Agotada · Revocada · Finalizada (más "Vencida" y "Rango terminado" calculados por fecha).

Métodos del agregado: `StudentDiscount.grantScholarship(...)`, `acquireCohortPromotion(...)`, `registerCohortEntryDiscount(...)`, `revokeStudentDiscount(String reason, YearMonth nextInstallmentPeriod, StatusChangeActor)`, `recordInstallmentConsumed(int consumedCount)`, `returnInstallmentConsumption(StatusChangeActor)`, `endWithEnrollment(StatusChangeActor)`, `describeInstallmentProgress(YearMonth period, int consumedCount)` (devuelve `InstallmentProgress(number, total)`; total nulo = sin límite).

### Selección (cambia `InvoiceDiscountCalculator`)

```java
public Map<Integer, InvoiceDiscountCandidate> selectBestDiscountPerInvoiceLine(InvoiceType invoiceType, List<InvoiceLineDraft> lines, List<InvoiceDiscountCandidate> candidates)
public Optional<InvoiceDiscountCandidate> selectBestDiscountForInvoiceLine(InvoiceType invoiceType, int lineNumber, List<InvoiceDiscountCandidate> lineCandidates)
```

`InvoiceDiscountCandidate` (`billing/invoice/domain/issuing/InvoiceDiscountCandidate.java:10-20`) suma `lineNumber`, `typeRank`, `priority`, `grantedAt`, `calculation` y deja `studentDiscountId` obligatorio desde 07c2; `offersMoreThan` (`:36-46`, hoy monto → `sourceId` → orden del enum) se reemplaza por `DiscountCandidateRanking` (ahorro desc → `typeRank` asc → `priority` asc → `grantedAt` asc → `studentDiscountId` asc). `InvoiceDraftAssembler.assembleDraftInvoice` (`billing/invoice/operation/InvoiceDraftAssembler.java:26`, hoy aplica el ganador solo al renglón 1) recorre el mapa por renglón. `InvoiceIssuingContext.recordDiscountSelection` guarda el mapa.

### Operaciones (pipeline de V2-00c2)

| Operación | Momento | Pre | Procesamiento | Eventos |
|---|---|---|---|---|
| `CREATE_DISCOUNT_DEFINITION` | `DISCOUNT_DEFINITION` | `DirectorAuthorizationHandler` | `DiscountDefinition` `ACTIVE` | `DiscountDefinitionCreatedEvent` |
| `CLOSE_DISCOUNT_DEFINITION` | `DISCOUNT_DEFINITION` | `DirectorAuthorizationHandler` | `CLOSED` | — |
| `GRANT_STUDENT_DISCOUNT` (beca) | `DISCOUNT_GRANTING` | `DirectorAuthorizationHandler` (vence el primer día del período de inicio, D-238) | `StudentDiscount` `ACTIVE` | `StudentDiscountGrantedEvent` → aviso |
| `REVOKE_STUDENT_DISCOUNT` | `DISCOUNT_GRANTING` | `DirectorAuthorizationHandler` (vencimiento según Q7-6) | `REVOKED` desde la próxima cuota | `StudentDiscountRevokedEvent` → aviso |
| `ACQUIRE_COHORT_PROMOTION` (07c1, la invoca la selección de plan en la misma transacción) | `DISCOUNT_GRANTING` | — | lock de las definiciones candidatas, elección, `StudentDiscount` `ACTIVE` | `DiscountQuotaExhaustedEvent` → aviso al director, una vez |
| `ISSUE_INVOICE` (existe) | `INVOICE_ISSUING` | `InvoiceDiscountEnrichmentHandler` (existe, `billing/invoice/operation/InvoiceDiscountEnrichmentHandler.java:24-31`) | consumo de las ganadoras **con lock**, dentro de `processOperation` (hoy `InvoiceIssuingOperation.java:89` y `:108-110`, sin lock en promociones) | — |

Los candidatos se cargan con `findActiveByEnrollmentForUpdate` en el handler (misma transacción que `processOperation`), igual que hoy la beca (`ScholarshipDiscountCandidateStrategy.java:60-62`); orden de locks: cuenta corriente primero (la toma `processOperation`, `InvoiceIssuingOperation.java:81`), **pero** el handler corre antes. Para no invertir el orden de V2-04 (R1: cuenta → facturas), los candidatos se bloquean en `processOperation` después de la cuenta: el handler calcula sin lock y `processOperation` re-lee con lock y re-calcula solo si cambió el consumo (verificación optimista por `consumedCount`); si cambió, se repite la selección dentro de la operación.

### Servicios de dominio

```java
YearMonth NextMonthlyInstallmentPeriodQuery.findNextMonthlyInstallmentPeriod(EnrollmentRef enrollment, LocalDate today)
// el menor período ≥ mes de hoy sin cuota mensual viva (charge_key no liberada) de esa inscripción

StudentDiscount ScholarshipGrantingService.grantScholarship(EnrollmentRef enrollment, DiscountDefinition scholarship, MonetaryAdjustment calculation, ScholarshipPeriodRange range, String reason, StatusChangeActor actor)
void StudentDiscountRevocationService.revokeStudentDiscount(StudentDiscount locked, String reason, StatusChangeActor actor)
Optional<StudentDiscount> CohortPromotionAcquisitionService.acquireBestCohortPromotionWithQuota(EnrollmentRef enrollment, LocalDate enrollmentDate, NonNegativeMoney finalInstallmentPrice, StatusChangeActor actor)
void DiscountConsumptionService.consumeWinningDiscounts(Invoice issued, Map<Integer, InvoiceDiscountCandidate> winners)
void DiscountConsumptionService.releaseDiscountConsumption(Invoice cancelled, StatusChangeActor actor)   // 07c2, listener síncrono de la cancelación de V2-03b2
NonNegativeMoney DiscountSavingCalculator.calculateSavingOnFinalPrice(MonetaryAdjustment calculation, NonNegativeMoney finalLineAmount, Optional<NonNegativeMoney> capPerInvoice)
```

### Policies (lugar (b))

| Policy | Momento | Regla | Violación | D |
|---|---|---|---|---|
| `DiscountDefinitionCoherencePolicy` | `DISCOUNT_DEFINITION` | cálculo > 0, tipo de factura ≠ recargo, cuotas solo en cuota mensual, prioridad ≥ 1, fechas coherentes, cupo ≥ 1, alcance según tipo | `INVALID_DISCOUNT_DEFINITION`, `INSTALLMENT_COUNT_ONLY_FOR_MONTHLY_INSTALLMENTS` | D-075, D-129, D-283 |
| `ScholarshipOnlyForMonthlyInstallmentsPolicy` | definición y otorgamiento | beca ⇒ `MONTHLY_INSTALLMENT` | `SCHOLARSHIP_ONLY_FOR_MONTHLY_INSTALLMENTS` | D-157 |
| `DiscountTypeAvailableInCatalogPolicy` | `DISCOUNT_DEFINITION` | nunca `COHORT_ENTRY`; `PAYMENT_METHOD` rechazado hasta Q7-4 | `DISCOUNT_TYPE_NOT_IN_CATALOG` | D-287 |
| `DiscountCurrencyMatchesOfferingPolicy` | definición y otorgamiento | monto fijo y tope en la moneda de la oferta | `CURRENCY_MISMATCH` | D-097 |
| `DiscountMatchesInvoiceTypePolicy` (existe en emisión, se suma al otorgamiento) | `DISCOUNT_GRANTING` | el otorgamiento apunta al tipo de la definición | `DISCOUNT_INVOICE_TYPE_MISMATCH` | D-129 |
| `ScholarshipStartsAtNextInstallmentPolicy` | `DISCOUNT_GRANTING` (al pedir y al aprobar) | `from ≥ findNextMonthlyInstallmentPeriod` | `SCHOLARSHIP_START_BEFORE_NEXT_INSTALLMENT` | D-238 |
| `ScholarshipPeriodRangePolicy` | `DISCOUNT_GRANTING` | `to ≥ from` | `INVALID_SCHOLARSHIP_PERIOD` | D-282 |
| `RevocationReasonRequiredPolicy` | `DISCOUNT_GRANTING` | motivo no vacío | `REVOCATION_REASON_REQUIRED` | D-284 |
| `DiscountDefinitionOpenPolicy` | otorgamiento y adquisición | la definición está `ACTIVE` | `DISCOUNT_DEFINITION_CLOSED` | — |
| `DiscountQuotaAvailablePolicy` | adquisición (decide, no rechaza) | lugares usados < cupo | — | D-240, D-295 |
| `DiscountAvailableOnIssueDatePolicy` | `DISCOUNT_SELECTION` | fecha de emisión ≤ `availableUntil` y quedan cuotas | — (no candidato) | D-283, D-074 |
| `ScholarshipCoversPeriodPolicy` | `DISCOUNT_SELECTION` | período dentro del rango y no revocado desde antes | — (no candidato) | D-282, D-284 |
| `BestDiscountPerInvoiceLinePolicy` (reemplaza `BestDiscountPerInvoiceTypePolicy`) | `DISCOUNT_SELECTION` | ninguna rival del mismo renglón la supera en `DiscountCandidateRanking` | `DISCOUNT_OUTBID_BY_A_BETTER_ONE` | D-295, D-301, D-285, D-073 |
| `DiscountGrantRolePolicy` | todos | administrativo o director | 403 | D-110, D-217 |

### Endpoints

| Método y ruta | Rol | Notas |
|---|---|---|
| `GET /discount-definitions?type=&status=` | ADMINISTRATIVO, DIRECTOR | con `estimatedQuotaCost` ("sin límite" si no aplica), `quotaUsed`, estado calculado (vigente, vencida) |
| `POST /discount-definitions` | ADMINISTRATIVO (202 + `authorizationRequestId`), DIRECTOR (201) | D-217, D-223 |
| `POST /discount-definitions/validation` | ADMINISTRATIVO, DIRECTOR | 200 con `violations[]`, sin persistir |
| `POST /discount-definitions/{id}/closure` `{ reason }` | ADMINISTRATIVO (202), DIRECTOR (201) | |
| `POST /program-enrollments/{id}/scholarships`, `POST /course-enrollments/{id}/scholarships` `{ discountDefinitionId?, percent \| amount, fromPeriod, toPeriod?, reason }` | ADMINISTRATIVO (202), DIRECTOR (201) | mismas rutas que hoy (`billing/controller/ScholarshipController.java:27,34`, hoy solo DIRECTOR en `:29,:36`), contrato nuevo; `toPeriod` por defecto el último mes del año lectivo; el formulario actual del front se adapta sin rediseño |
| `GET /program-enrollments/{id}/student-discounts`, `GET /course-enrollments/{id}/student-discounts` | ADMINISTRATIVO, DIRECTOR | con avance "N de M", meses perdidos y estado |
| `GET /me/student-discounts` | ALUMNO | solo lectura de lo propio, insumo de la explicación de D-282 en V2-14 |
| `POST /student-discounts/{id}/revocation` `{ reason }` | ADMINISTRATIVO (202), DIRECTOR (201) | D-284 |
| `POST /programs/{id}/promotions`, `POST /courses/{id}/promotions`, `POST /promotions/{id}/close`, `GET /promotions` | como hoy (`billing/controller/PromotionController.java:43-68`) | 07c1: alias sobre `CREATE_DISCOUNT_DEFINITION` (`COHORT_PROMOTION`) para no romper el front actual hasta V2-16 |
| `GET /reports/billing/promotions/lost-benefits` | como hoy (`:70`) | 07c2: se calcula sobre `StudentDiscount` (cuotas no usadas al pasar "disponible hasta" o al terminar la inscripción) |
| bandeja | `GET /authorization-requests?operationType=CREATE_DISCOUNT_DEFINITION,CLOSE_DISCOUNT_DEFINITION,GRANT_STUDENT_DISCOUNT,REVOKE_STUDENT_DISCOUNT&status=PENDING` | DIRECTOR (D-221) |

### Código viejo que se reemplaza (verificado en `7539d2ac`)

| Archivo:línea | Hoy | Problema frente al registro | Paquete |
|---|---|---|---|
| `billing/service/ScholarshipGrantSupport.java:53-68` | al otorgar una beca, si la cuota del mes está pagada, emite NC `RETROACTIVE_SCHOLARSHIP` sobre el bruto | viola D-238 (sin retroactivo) | 07b borra |
| `billing/entity/Scholarship.java:67`, `billing/entity/ScholarshipScope.java:5` | beca para cuotas, matrícula o ambas | viola D-157 | 07b borra |
| `src/main/resources/db/migration/V50__becas_y_deuda_global.sql:19-22` | una sola beca activa por inscripción | impide revocar y otorgar otra el mismo día (F3) | 07b borra el índice |
| `billing/usecase/scholarship/GrantScholarshipForProgramService.java:42-53` (y `ForCourse`) | otorga directo, por cantidad de cuotas, sin período de inicio | D-217, D-238, D-282 | 07b reemplaza |
| `billing/controller/ScholarshipController.java:29,36`; `PromotionController.java:45,52,59` | solo DIRECTOR | D-217: el administrativo propone | 07b / 07c1 |
| `billing/invoice/domain/issuing/InvoiceDiscountCandidate.java:36-46` | desempate monto → id interno → orden del enum | D-295, D-285 | 07b |
| `billing/invoice/operation/InvoiceDiscountCalculator.java:21-30` | un ganador por factura | D-301 | 07b |
| `billing/invoice/operation/InvoiceDraftAssembler.java:26` | descuento solo al renglón 1 | D-301 | 07b |
| `billing/invoice/service/legacy/PromotionDiscountCandidateStrategy.java:61,66` | cuenta usos leyendo facturas (incluye canceladas) y usa el id del beneficio como `studentDiscountId` | D-074, D-286, D-199 | 07c1 |
| `billing/service/PromotionRedeemer.java:23-33` | canjea la primera promoción activa por fecha, sin cupo | D-240, D-295 | 07c1 |
| `billing/invoice/service/legacy/CohortEntryDiscountCandidateStrategy.java:50` | descuento de ingreso sin `StudentDiscount` (`studentDiscountId` nulo) | D-287, D-199 | 07c2 |
| `billing/invoice/service/legacy/DiscountAmounts.java:12-15` | recorta en silencio al monto del renglón | D-076 pide registrar el efectivo (el renglón ya lo registra; se reemplaza por `DiscountSavingCalculator` con tope) | 07c2 |
| `billing/service/ScholarshipService.java:16-32` | "cancela" becas activas en la baja | pasa a `ENROLLMENT_ENDED` | 07b |
| `billing/usecase/promotion/FindLostPromotionBenefitsService.java:29-66` | beneficios perdidos sobre `PromotionRedemption` | sobre `StudentDiscount` | 07c2 |

### Repositorios y excepciones

`DiscountDefinitionRepository` (`findAcquirableCohortPromotionsForUpdate(offering, cohortId, enrollmentDate)`, `countGrantedStudentDiscounts(definitionId)`), `StudentDiscountRepository` (`findActiveByEnrollmentForUpdate(enrollment)`, `findById…ForUpdate`), `InvoiceDiscountRepository.countLiveConsumptions(studentDiscountId)`. Excepciones: `InvalidDiscountDefinitionException` (400), `DiscountTypeNotInCatalogException` (400), `ScholarshipStartBeforeNextInstallmentException` (409), `InvalidScholarshipPeriodException` (400), `DiscountInvoiceTypeMismatchException` (409), `DiscountDefinitionClosedException` (409), `IllegalStudentDiscountTransitionException` (409), `StudentDiscountNotFoundException` (404), `DiscountDefinitionNotFoundException` (404). Se borran `ScholarshipNotFoundException`, `ScholarshipExceedsCohortSpanException`, `PromotionNotFoundException`, `PromotionAlreadyClosedException`, `DuplicatePromotionBenefitFeeTypeException`.

### Observabilidad

`info` por otorgamiento, revocación, adquisición y cierre (`studentDiscount, inscripción, tipo, cálculo, rango o cuotas, actor, authorizationRequestId`); en la emisión, `debug` con los candidatos de cada renglón y `info` con el ganador y el motivo del desempate (`savings | typeRank | priority | grantedAt`); `warn` al agotarse un cupo y cuando una propuesta de beca vence sin decisión. Métricas: `billing.discounts.granted{type}`, `billing.discounts.applied{type}`, `billing.discounts.quota_used{definition}` (gauge), `billing.discounts.outbid{type}`. Soporte ve el historial de la `StudentDiscount` y, por renglón, la foto del cálculo aplicado.

## Migración

Número: lo asigna el orquestador al abrir cada PR (mirar `origin/develop` y `origin/master`). Base de facturación sin datos reales (D-056): no se trasladan becas ni promociones viejas; cada migración que borra tablas viejas **falla explícitamente si encuentra filas activas** (no las borra en silencio) y el entorno demo se re-siembra (V2-13).

- **07a:** `discount_definition` (`CHECK` de tipo, tipo de factura ≠ `LATE_FEE`, `priority >= 1`, `quota >= 1`, `installments_total >= 1`, `available_until >= available_from`, `num_nonnulls(program_id, course_id) <= 1`, montos `>= 0`), `discount_definition_status_change` (append-only con el trigger de V91), seed de la definición "Beca".
- **07b:** `student_discount` (FK a `discount_definition`, a la inscripción; `CHECK num_nonnulls(program_enrollment_id, course_enrollment_id) = 1`; `CHECK` de rango de beca y de cuotas), `student_discount_status_change`; `drop index uk_scholarship_active_course_enrollment, uk_scholarship_active_program_enrollment`; `drop table scholarship_installment, scholarship`; `invoice_discount.discount_type` admite los valores nuevos (`alter … drop constraint … add constraint … check (discount_type in ('SCHOLARSHIP','COHORT_PROMOTION','ANNUAL_UPFRONT','PAYMENT_METHOD','COHORT_ENTRY'))`, más `MANUAL` si Q7-1 lo confirma); `invoice_discount` suma `calculation jsonb` (foto, D-295) y `consumption_released_at timestamp`; `create or replace function forbid_issued_invoice_discount_change()` para que, en una factura emitida, permita cambiar **solo** `consumption_released_at` (hoy rechaza cualquier cambio, `V91…sql:169-179`; mismo patrón que `forbid_issued_invoice_line_change` con `charge_key_released_at`, `:152-166`).
- **07c1:** `drop table promotion_redemption, promotion_benefit, promotion` (falla si hay canjes con cuotas pendientes); `update invoice_discount set discount_type = 'COHORT_PROMOTION' where discount_type = 'PROMOTION'` antes de cambiar el `CHECK`.
- **07c2:** `create unique index uk_invoice_discount_consumption on invoice_discount (student_discount_id, installment_number) where consumption_released_at is null and installment_number is not null`; `alter table invoice_discount alter column student_discount_id set not null, add constraint fk_invoice_discount_student_discount foreign key (student_discount_id) references student_discount (id)` (D-199; falla explícita si hay filas con nulo).

## Tests

Montos en `Money` con 2 decimales; reloj `MutableClock`; precio final de la cuota 80.000,00 salvo que diga otra cosa. Herramientas según `docs/context/testing.md` (Paso 1 + Paso 2): lo que mueve plata lleva `BillingInvariantChecker` y revisión independiente; lo que depende de fechas, `MutableClock` con bordes; lo que puede correr dos veces, hilos reales contra Postgres; los roles, matriz rol × endpoint; el dominio puro, PIT ≥ 90 % con su fila en `docs/testing/local-test-log.md`. Cada test lleva `@Tag("D-xxx")`.

### V2-07a — Catálogo

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| a01 | D-075, D-171 | `Proportional` 0 % o `Nominal` 0,00 | se crea | 400 `INVALID_DISCOUNT_DEFINITION` | JUnit (Policy) + MockMvc |
| a02 | D-075, D-099 | 100,01 % | se crea | 400 (porcentaje fuera de 0..100) | JUnit |
| a03 | D-129 | sin tipo de factura, o `LATE_FEE` | se crea | 400; ninguna promoción aplica a un recargo | JUnit |
| a04 | D-157 | beca con tipo de factura matrícula | se crea | 400 `SCHOLARSHIP_ONLY_FOR_MONTHLY_INSTALLMENTS` | JUnit + MockMvc |
| a05 | D-287 | tipo `COHORT_ENTRY` | se crea | 400 `DISCOUNT_TYPE_NOT_IN_CATALOG` | MockMvc |
| a06 | D-075 | promoción de matrícula con cantidad de cuotas | se crea | 400 `INSTALLMENT_COUNT_ONLY_FOR_MONTHLY_INSTALLMENTS` | JUnit |
| a07 | D-283 | "disponible hasta" anterior a "disponible desde" | se crea | 400 | JUnit |
| a08 | D-240 | cohorte 3 cuotas al 10 % con cupo 2; precio final vigente 100.000,00; otra sin cupo | se consulta el catálogo | 60.000,00; la segunda "sin límite"; con un aumento programado, el costo usa el precio vigente hoy | JUnit (`estimateQuotaCost`) + Testcontainers |
| a09 | D-217, D-176 | ADMINISTRATIVO crea | envía | 202, `AuthorizationRequest` `PENDING`, no aparece en el catálogo `ACTIVE`; el director aprueba → `ACTIVE` | Testcontainers + MockMvc |
| a10 | D-217, D-223 | DIRECTOR crea | envía | 201, sin pedido, `directPublication = true` | Testcontainers |
| a11 | D-225 | propuesta del administrativo A | A la retira / B la retira / A retira una aprobada | `WITHDRAWN` / 403 / 409 | Testcontainers |
| a12 | D-097 | monto fijo ARS para una carrera en USD | se crea | 400 `CURRENCY_MISMATCH` | JUnit |
| a13 | D-110 | PRECEPTOR, DOCENTE, ALUMNO | cada endpoint de catálogo | 403 en cada combinación | MockMvc matriz + Karate `discount-definitions.feature` |
| a14 | D-036 | definición cerrada | se lee lo otorgado | lo otorgado conserva su foto; una nueva definición no cambia nada emitido | Testcontainers |
| a15 | — | `billing.discount` | — | sin setters públicos, Policies puras, `UseCaseBranchingTest` sin `if`; catálogo de Policies regenerado | ArchUnit |

### V2-07b — Becas otorgadas y selección por renglón

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| b01 | — | `StudentDiscountStatus` × eventos | cada par | tabla literal de válidos e inválidos; inválido → 409 sin cambio; historial por transición | JUnit parametrizado exhaustivo + `StateTransitionCoverageTest` + PIT |
| b02 | D-238 | marzo emitida (`MutableClock` 10/3) | el director otorga 50 % desde marzo / desde abril | 409 `SCHOLARSHIP_START_BEFORE_NEXT_INSTALLMENT` / `ACTIVE`; abril con 50 %, marzo igual, **ninguna NC** | MutableClock + invariantes |
| b03 | D-238, D-180 | propuesta del administrativo del 25/2 desde marzo | llega el 1/3 sin decisión; el director aprueba el 5/3 | `EXPIRED` y aviso al administrativo; aprobar → 409 | MutableClock + Awaitility (aviso por id de evento) |
| b04 | D-238 | propuesta del 20/3 desde mayo; el director aprueba el 2/4 | se aprueba | se re-valida: abril ya emitida no importa, mayo es posterior → `ACTIVE` | MutableClock |
| b05 | D-282 | beca de marzo a junio y una promoción más favorable en abril | se emiten marzo a julio | marzo "1 de 4", abril con la promoción, mayo "3 de 4", junio "4 de 4", julio sin beca | MutableClock + invariantes |
| b06 | D-157, D-129 | beca de cuota | se otorga apuntando a la matrícula | 409 `DISCOUNT_INVOICE_TYPE_MISMATCH` | Testcontainers |
| b07 | D-097 | beca fija de 10.000,00 ARS | se otorga en una carrera en USD | 400 `CURRENCY_MISMATCH`; nunca se convierte | Testcontainers |
| b08 | D-217 | administrativo otorga 25 % | envía | 202; la cuota siguiente sale sin descuento; el director aprueba → la próxima lleva 25 % | Testcontainers + MockMvc |
| b09 | D-284 | beca `ACTIVE` | revocación el 10/6 con motivo / sin motivo | junio emitida igual, julio sin beca / 400 `REVOCATION_REASON_REQUIRED` | MutableClock |
| b10 | D-284 | beca `REVOKED` o `ENDED` | se revoca | 409 `ILLEGAL_STUDENT_DISCOUNT_TRANSITION` | JUnit |
| b11 | F3 | beca 50 % revocada desde junio | el mismo día se otorga 25 % desde junio | las dos existen; junio sale con 25 % | Testcontainers |
| b12 | D-295 | final 100.000,00; promo 10 % y promo fija 12.000,00 | se elige | 12.000,00 | JUnit (`DiscountCandidateRanking`) |
| b13 | D-295 | beca 10 % y cohorte 10.000,00 | se elige | la beca (empate de ahorro, gana por tipo) | JUnit |
| b14 | D-295, D-285 | dos del mismo tipo y ahorro, prioridades 1 y 2 / misma prioridad otorgadas 1/3 y 5/3 | se elige | prioridad 1 / la del 1/3 (orden sujeto a Q7-2) | JUnit |
| b15 | D-295, D-073 | cualquier lista de candidatos y cualquier permutación | se elige | el ganador no depende del orden; a lo sumo uno por renglón; 0 < descuento ≤ base; ninguno de otro tipo de factura; total ≥ 0 | jqwik (≥ 1000 intentos, semilla fija) |
| b16 | D-301 | factura de dos renglones (cuota y recursada) con beca de cuota y promo de recursada | se emite | cada renglón su promoción | JUnit (calculadora) + Testcontainers con factura de dos renglones de fábrica |
| b17 | D-240 | base 100.000,00, marketing 50 % (final 50.000,00), promo 10 % | se emite | descuento 5.000,00, total 45.000,00, el renglón registra la base y el marketing | Testcontainers (con V2-06b1) |
| b18 | D-075 | promo 20 % con tope 12.000,00 sobre 80.000,00 | se emite | 12.000,00, base 80.000,00 | JUnit |
| b19 | D-076, D-150 | beca fija 100.000,00 sobre 80.000,00 | se emite | efectivo 80.000,00, total 0, `PAID` sin imputaciones, historial con la emisión en 0 | Testcontainers + invariantes (I-04, I-07) |
| b20 | D-099 | 33,33 % sobre 80.000,00; 12,5 % sobre 80.000,05 | se emite | 26.664,00 y 53.336,00; 10.000,01 | JUnit |
| b21 | D-157, D-129 | beca 50 % y promo de matrícula 30 % | se emiten matrícula y cuota del mismo mes | matrícula 30 %, cuota 50 % | Testcontainers |
| b22 | D-074, concurrencia | dos emisiones paralelas (carrera y curso) que comparten candidatos del mismo alumno | se emiten | ningún "N de M" repetido ni excedido; sin deadlock (cuenta primero) | hilos reales + Postgres |
| b23 | D-110 | PRECEPTOR, DOCENTE, ALUMNO | otorgar, revocar, listar de otra inscripción | 403; ALUMNO solo `GET /me/student-discounts` | MockMvc matriz |
| b24 | D-238 | cierre de 07b | `git grep "RETROACTIVE_SCHOLARSHIP\|ScholarshipScope\|ScholarshipGrantSupport" -- backend/src/main` | 0 (el motivo de NC solo queda si V2-03b1 lo necesita para datos viejos) | verificación del PR |
| b25 | D-282 | front actual de otorgar beca | 201 / 202 / 409 | errores traducidos, "desde/hasta" en vez de cantidad | Vitest + RTL + MSW |

### V2-07c1 — Promociones de cohorte con cupo

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| c01 | D-240 | cohorte 3 cuotas 10 % cupo 2 | tres alumnos eligen plan dentro de la ventana | dos la tienen, el tercero no; aviso al director una sola vez; los dos primeros la conservan | Testcontainers + Awaitility |
| c02 | D-295 | dos elegibles, la más favorable sin cupo | elige plan | recibe la siguiente elegible (según Q7-3) | Testcontainers |
| c03 | D-240 | dos inscripciones simultáneas por el último lugar | eligen plan en paralelo | una sola la obtiene; `quotaUsed = quota` | hilos reales + Postgres |
| c04 | D-283 | promo de 3 cuotas disponible hasta el 30/6 con 1 usada | emisión del 1/7 | no se aplica; reporte de perdidos muestra 2 | MutableClock |
| c05 | D-074 | promo 30 % por 3 cuotas y beca 50 % de marzo a abril | se emiten marzo, abril, mayo | beca, beca, promo "1 de 3"; la promo quedó "0 de 3" en marzo y abril | MutableClock + invariantes |
| c06 | D-075 | promo sin límite de cuotas | quinta cuota | "5" sin total | JUnit (`describeInstallmentProgress`) |
| c07 | D-074 | promo "3 de 3" | se intenta la cuarta | no es candidata; `EXHAUSTED` con historial | JUnit (máquina) + Testcontainers |
| c08 | D-240 | promoción fuera de la ventana de inscripción o de otra carrera | elige plan | no la adquiere | Testcontainers |
| c09 | alias | `POST /programs/{id}/promotions` con el contrato actual | se llama | crea una `DiscountDefinition` `COHORT_PROMOTION` equivalente; `GET /promotions` la lista | MockMvc (caracterización) |
| c10 | — | cierre de 07c1 | `git grep "PromotionRedemption\|PromotionRedeemer\|countPromotionDiscountsOfStudent" -- backend/src/main` | 0 | verificación del PR |

### V2-07c2 — Ingreso de cohorte, reemisión y cierre del modelo

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| d01 | D-287 | cohorte de agosto con 30 % | se emite la matrícula de ingreso | 30 %, `StudentDiscount` de un uso `EXHAUSTED`, `student_discount_id` poblado | Testcontainers |
| d02 | D-212, D-018 | 10 % vigente y 15 % desde el 1/12 | matrículas de ingreso el 30/11 y el 1/12 | 10 % y 15 % | MutableClock |
| d03 | D-019 | matrícula pagada en la admisión | elige plan | ninguna matrícula ni descuento de ingreso nuevo | Testcontainers (regresión) |
| d04 | D-286 | abril "2 de 3" de una promo, cancelada por `BILLING_ERROR` | se reemite | otra vez "2 de 3"; la promo no avanzó; si estaba `EXHAUSTED` vuelve a `ACTIVE` | MutableClock + invariantes (con V2-03b2) |
| d05 | D-286, D-282 | beca de abril a junio, abril cancelada por error | se reemite abril | "1 de 3" otra vez | MutableClock |
| d06 | D-245 | cuota cancelada por `CANCELLATION` (sin reemisión) | se cancela | el consumo se devuelve | Testcontainers |
| d07 | D-295, D-036 | cuota emitida con promo 10 % | se cierra la definición y se crea otra del 15 % | el renglón conserva la foto `{Proportional 10 %}` y su monto | Testcontainers |
| d08 | D-199 | después de la migración | `insert` de `invoice_discount` sin `student_discount_id` | lo rechaza la base (`NOT NULL` + FK) | Testcontainers (SQL directo) |
| d09 | concurrencia | misma `StudentDiscount` y mismo `installment_number` | dos inserts por SQL directo | el índice único rechaza el segundo | Testcontainers |
| d10 | D-074, D-283 | promo con cuotas sin usar al pasar "disponible hasta" | `GET /reports/billing/promotions/lost-benefits` | la lista con usadas, totales y perdidas | Testcontainers |
| d11 | invariantes | secuencias aleatorias de otorgar, revocar, adquirir, emitir, cancelar por error y reemitir | después de cada paso | I-01…I-09 y "a lo sumo un descuento por renglón; consumo vivo ≤ total" | jqwik + `BillingInvariantChecker` |
| d12 | D-150, D-019 | escenario marzo–diciembre con beca, promo con cupo, ingreso de agosto y una reemisión | corre la emisión real día a día | ningún invariante falla ningún día | MutableClock (matriz del PR) |
| d13 | — | PIT | `billing.discount.domain..`, `.policy..`, `DiscountCandidateRanking` | ≥ 90 % y fila en `docs/testing/local-test-log.md` | PIT local |

Tests existentes a migrar o reescribir (`backend/src/test/java/com/red_escuela/backend/billing/`): `invoice/operation/InvoiceDiscountCalculatorTest`, `InvoiceDiscountSelectionProperties` (jqwik), `InvoiceIssuingOperationIT`, `InvoiceIssuingReviewFixesIT`, `InvoiceIssuingConcurrencyIT`, `invoice/domain/InvoiceDraftDiscountTest`, `ZeroTotalInvoiceTest`, `invoice/policy/issuing/InvoiceIssuingPoliciesTest`, `service/ScholarshipServiceTest` (el caso de NC retroactiva se borra por D-238), `service/PromotionServiceTest`.

## Partición en paquetes (estimación de la spec × 1,5; tope 150–200k)

| Orden | Paquete | Alcance | Tests | Depende de | Base → ×1,5 (+ revisión) |
|---|---|---|---|---|---|
| 1 | **V2-07a** Catálogo de promociones | `billing.discount` (dominio, Policies de `DISCOUNT_DEFINITION`), `DiscountDefinition` + máquina + historial, operaciones `CREATE/CLOSE_DISCOUNT_DEFINITION` con `DirectorAuthorizationHandler`, costo estimado del cupo con `PriceReader`, endpoints y validación en vivo, migración + seed "Beca", filas del registro del repo (D-217, D-238, D-240, D-282…D-287, D-295, D-298, D-301 y las demás que falten, riesgo R-06), PIT y ArchUnit | a01–a15 | V2-06b1 mergeado | ~110k → **~165k** |
| 2 | **V2-07b** Becas otorgadas y selección por renglón | `StudentDiscount` + máquina + historial, `GRANT/REVOKE_STUDENT_DISCOUNT`, `NextMonthlyInstallmentPeriodQuery`, `ScholarshipCandidateStrategy`, `DiscountCandidateRanking`, `BestDiscountPerInvoiceLinePolicy`, selección por renglón en calculadora y ensamblador, consumo con lock dentro de la operación, `ENROLLMENT_ENDED`, borrar `Scholarship*` y la NC retroactiva, front de otorgar beca sin rediseño | b01–b25 | 07a | ~135k → **~200k** (+150k) |
| 3 | **V2-07c1** Promociones de cohorte con cupo | `ACQUIRE_COHORT_PROMOTION` en la selección de plan, cupo con lock, aviso al director, `CohortPromotionCandidateStrategy` (cuotas que se corren, "disponible hasta"), alias de `/promotions`, borrar `Promotion*` | c01–c10 | 07b; **Q7-3** respondida | ~115k → **~170k** (+150k) |
| 4 | **V2-07c2** Ingreso de cohorte, reemisión y cierre | `CohortEntryCandidateStrategy` de un uso, `releaseDiscountConsumption` en la cancelación, foto del cálculo, índice único de consumo, FK y `NOT NULL` (D-199), reporte de perdidos, borrar `invoice/service/legacy/`, jqwik y escenario de año | d01–d13 | 07c1; **V2-03b2** mergeado | ~95k → **~145k** (+150k) |

### Corte de 07a en 07a1 y 07a2 (14-oct-2026, agente de 07a)

07a (~165k con ×1,5) supera el tope de 100k por paquete, así que se parte en dos por el límite natural entre el modelo y la API. El corte no toca ninguna decisión.

| Paquete | Alcance | Tests | Estimación |
|---|---|---|---|
| **V2-07a1** Modelo del catálogo | Migración (`discount_definition`, historial append-only, trigger de inmutabilidad de valores, seed "Beca"); `DiscountDefinition` + máquina `ACTIVE → CLOSED` + historial; `DiscountDefinitionDraft`; `DiscountSavingCalculator`; Policies del momento `DISCOUNT_DEFINITION` y `DISCOUNT_DEFINITION_CLOSURE` y sus excepciones; operaciones `CREATE_DISCOUNT_DEFINITION` y `CLOSE_DISCOUNT_DEFINITION` por el pipeline con `DirectorAuthorizationHandler` (propuesta, aprobación, retiro por la bandeja genérica); `estimateQuotaCost` como método de dominio; `billing.discount` en ArchUnit, PIT, ci.yml; filas D-217, D-283, D-287 del registro | a01–a07, a09–a12 (a nivel operación), a14, a15 y el cálculo de a08 | ~100k |
| **V2-07a2** API del catálogo | Controller y casos de uso (`POST /discount-definitions` 202/201, `POST /discount-definitions/validation`, `POST /discount-definitions/{id}/closure`, `GET /discount-definitions` con `estimatedQuotaCost` y `quotaUsed` usando `PriceReader.findPriceVersionEffectiveOn`), DTO, matriz de roles, Karate `discount-definitions.feature` | a08 con precio real, a09–a11 por HTTP (202/201), a13 | ~65k |

Decisiones de 07a1 que 07a2 hereda: el tipo del catálogo es el enum nuevo `DiscountDefinitionType` (incluye `COHORT_ENTRY` solo para poder rechazarlo con `DISCOUNT_TYPE_NOT_IN_CATALOG`); `DiscountType` de `invoice` no se toca hasta 07b/07c1. El alcance (carrera/curso/cohorte), la ventana de inscripción y el cupo solo se aceptan en `COHORT_PROMOTION`. Cerrar una promoción exige motivo (`DISCOUNT_CLOSURE_REASON_REQUIRED`, 400). El rechazo por moneda reutiliza el code `CURRENCY_MISMATCH` con una excepción propia de `billing.discount`. La migración de 07a1 es V112. Notas para 07a2 (revisión de #220): `requestedByDirector` se deriva del rol autenticado en el controller, nunca del body; confirmar que el handler de excepciones mapea las dos `CurrencyMismatchException` (pricing y discount) al mismo code `CURRENCY_MISMATCH`; el motivo de cierre admite hasta 450 caracteres (el pedido de autorización guarda 500); `estimateQuotaCost` ya cubre D-326 (un uso por persona en promociones de un solo cargo).

Orden: 07a1 → 07a2 → 07b → 07c1 → 07c2. 07a y 07b no esperan ninguna pregunta (la posición de la prioridad de Q7-2 se implementa con la lectura recomendada y, si Gabriel elige otra, es un cambio de una línea en `DiscountCandidateRanking` y un test). V2-07 puede correr en paralelo con V2-09 salvo por el número de migración y por `InvoiceIssuingOperation` (07b) contra el emisor de notas de débito (09b): coordinar el orden de merge.

## Verificación

- `./mvnw clean verify` (y con `TZ=UTC`), PIT ≥ 90 % en `billing.discount.domain`, `billing.discount.policy` y `DiscountCandidateRanking`, fila en `docs/testing/local-test-log.md`.
- Al cerrar 07c2: `git grep -n "Scholarship\b\|PromotionRedemption\|ScholarshipScope\|offersMoreThan\|invoice/service/legacy" -- backend/src/main` → 0; `BillingDecisionCoverageTest` exige los `@Tag` de las decisiones de la tabla.
- Catálogo de Policies, operaciones y máquinas regenerado.
- QA endpoint por endpoint (feliz, cada violación, roles) y Karate.
- Demo: como administrativo, proponer una promoción de cohorte con cupo 2 y una beca desde el mes siguiente; como director, aprobar; inscribir tres alumnos; avanzar el reloj y emitir; ver el "N de M", el mes perdido de la beca y el aviso de cupo agotado.

## Riesgos y mitigaciones

| # | Riesgo | Dónde | Mitigación |
|---|---|---|---|
| R-01 | **Orden de locks.** El handler de descuentos corre antes de `processOperation`, que bloquea la cuenta (`InvoiceIssuingOperation.java:81`); bloquear las `StudentDiscount` en el handler invierte el orden "cuenta primero" de V2-04 (R1) | `billing/invoice/operation/InvoiceDiscountEnrichmentHandler.java:24-31`; `ScholarshipDiscountCandidateStrategy.java:60-62` (hoy bloquea la beca en el handler) | calcular sin lock en el handler y bloquear dentro de `processOperation` después de la cuenta, con re-verificación del consumo (ver "Operaciones"); b22 con hilos reales |
| R-02 | **"4 de 3" por consumo fuera de la transacción.** Hoy la promoción cuenta usos leyendo facturas, incluidas canceladas | `PromotionDiscountCandidateStrategy.java:61`; `InvoiceRepository.countPromotionDiscountsOfStudent` | consumo derivado del renglón con `consumption_released_at` + índice único (d09) |
| R-03 | **V2-03b1 porta `ScholarshipGrantSupport` a la NC nueva** (lo dice su partición) aunque D-238 eliminó la beca retroactiva | [[Fase V2-03 - Imputación, notas y baja]], partición V2-03b1 | avisar al agente de 03b1 que no lo porte; si ya lo hizo, 07b lo borra (b24) |
| R-04 | **Contradicción D-298 contra D-129/D-130/D-158** (beca y pago anual) | registro | Q7-5; no bloquea 07a–c, sí la Policy D-158 y V2-08 |
| R-05 | **El cupo depende del momento de adquisición** (hoy la selección de plan); si V2-08 o la inscripción cambian ese momento, el cupo se cuenta en otro lugar | `SelectPaymentPlanForProgramService.java:80`, `SelectPaymentPlanForCourseService.java:75` | la adquisición es una operación propia (`ACQUIRE_COHORT_PROMOTION`) invocable desde cualquier punto |
| R-06 | **Registro del repo incompleto**: `docs/billing/decision-registry.md` llega a D-235 y no tiene D-202, D-208, D-216, D-217 ni D-236 en adelante | `origin/develop` | 07a agrega las filas que implementa; `BillingDecisionCoverageTest` las exige |
| R-07 | **PIT**: `billing.discount` no está en `targetClasses` | perfil `mutation` del `backend/pom.xml` | 07a lo suma y actualiza el patrón del job `local-tests-log` |
| R-08 | **Front actual de becas y promociones** usa los contratos viejos (cantidad de cuotas, `appliesTo`) | `billing/dto/CreateScholarshipRequest.java`, `CreatePromotionRequest.java` | 07b adapta el formulario de beca sin rediseño; 07c1 deja alias para promociones; el rediseño es V2-16 |
| R-09 | **`discount_type` cambia de valores** y hay tests y DTO que leen `PROMOTION` | `V91…sql:189`; `billing/invoice/dto/InvoiceLineDiscountResponse.java` | 07b/07c1 migran el `CHECK` y el DTO en el mismo PR; el front traduce el nuevo valor |
| R-11 | **El trigger de inmutabilidad del descuento emitido** rechaza cualquier `UPDATE` de `invoice_discount` de una factura `ISSUED`, también marcar la devolución del consumo (D-286) | `V91__billing_v2_invoice_and_current_account.sql:169-179` | 07b reemplaza la función para permitir solo `consumption_released_at`; test que vea fallar el cambio de cualquier otra columna (d08/d09) |
| R-10 | **Migraciones seguidas** con V2-06b, V2-03b y V2-09 en paralelo | `db/migration/` | número al abrir cada PR, mirando `origin/develop` y `origin/master` |

## Preguntas abiertas

Solo lo que el registro (hasta D-301) no resuelve. No bloquean 07a ni 07b salvo donde se indica.

- **Q7-1 — Otorgamientos individuales que no son beca y su rango en el desempate.** D-157 pide "otro descuento, de tipo matrícula, otorgado aparte" para bonificar la matrícula de un alumno, y D-075/D-076 y el mockup nombran un tipo "Manual"; D-240 enumera solo beca, cohorte o marketing, pago anual y forma de pago, y D-295 da el rango de esos cuatro. Tampoco se dice qué rango lleva el descuento de ingreso de la cohorte (D-287). (a) Un único "descuento individual" (ex Manual) que se otorga como la beca a una inscripción, para cualquier tipo de factura salvo recargo (cubre la matrícula de D-157), con el rango de "cohorte"; el ingreso de cohorte también con el rango de "cohorte". **Recomendada**: cubre D-157 sin inventar un tipo por factura y no altera el orden de D-295. (b) Solo existe la beca como otorgamiento individual; la matrícula se bonifica con una promoción de cohorte o marketing; "Manual" desaparece. (c) Otro orden. *Bloquea:* la existencia de `MANUAL` en el `CHECK` (07b) y el rango de `COHORT_ENTRY` (07c2).
- **Q7-2 — Dónde va la prioridad en el orden de D-295.** D-285 dice "primero la prioridad; si empatan, el otorgado primero"; D-295 (posterior, "precisa D-285") dice "mayor ahorro, después tipo, después la otorgada primero" y no nombra la prioridad. (a) Ahorro → tipo → **prioridad** → otorgada primero. **Recomendada**: conserva el campo que ya tiene el mockup aprobado y D-285 para dos promociones del mismo tipo. (b) Se elimina la prioridad del catálogo. *Bloquea:* nada (se implementa (a) y se ajusta si cambia).
- **Q7-3 — Adquisición de promociones de cohorte o marketing.** D-240 cuenta el cupo en personas y D-295 dice que con el cupo agotado "cae a la siguiente elegible", pero no se dice si al inscribirse el alumno toma todas las elegibles (cada una ocupa un lugar) o solo una. (a) **Solo la más favorable con cupo disponible**, al elegir el plan (como hoy). **Recomendada**: no consume cupos que nunca se usarían (una sola promoción por renglón) y es la lectura directa de "cae a la siguiente". (b) Todas las elegibles, cada una con su lugar. *Bloquea:* 07c1.
- **Q7-4 — Promoción por forma de pago (efectivo).** D-240 la incluye, pero la factura se emite antes de saber cómo va a pagar el alumno, y descontar después obliga a una NC (la investigación fiscal, §4 punto 6, dice que lo conocido al facturar va en la factura). (a) El alumno declara el medio al elegir el plan y la promoción se aplica en la emisión; si después paga por otro medio, no se corrige. (b) Se aplica al pagar con una NC automática. (c) **Se difiere al backlog junto con los cupones** y el catálogo no ofrece el tipo hasta definirla. **Recomendada (c)**: no hay mecanismo limpio sin una decisión de producto; V2-07 queda completa sin ella. *Bloquea:* solo el alta de ese tipo.
- **Q7-5 — Beca y pago anual: ¿conviven?** D-130 (becado no elige anual) y D-158 (con anual no se otorga beca) siguen vigentes, y D-129 dice que un descuento de cuota nunca se aplica a la factura anual; pero el caso de D-298 dice "un alumno que paga el año y tiene además una beca mayor: gana la más favorable". (a) Siguen D-130 y D-158; D-298 compite solo con las promociones de pago anual o de cohorte que apliquen a la factura anual. **Recomendada**: no rompe tres decisiones vigentes. (b) D-298 reemplaza D-130/D-158: el becado puede pedir el anual y en cada renglón compiten la beca y el descuento anual. *Bloquea:* la Policy de D-158 en el otorgamiento (07b la deja preparada pero sin activar) y V2-08.
- **Q7-6 — ¿Vence la propuesta de revocación de una beca?** D-238 fija el vencimiento de la propuesta de otorgamiento, no el de la revocación. (a) **No vence** (como D-253 para las NC): rige desde la próxima cuota a emitir al aprobarse. **Recomendada**. (b) Vence a fin de mes si no se decide. *Bloquea:* nada (se implementa (a)).

## Notas de 07b1 (#239, 15-oct-2026)

- Los endpoints nuevos de 07b1 son `POST/GET /program-enrollments|course-enrollments/{id}/student-discounts` y `POST /student-discounts/{id}/revocation`; conviven con las rutas `/scholarships` del legado hasta 07b2, que las retira (la tabla de endpoints de arriba describe el contrato final).
- Para 07b2 / decisión de Gabriel: (1) qué pasa si se otorgan dos descuentos superpuestos de la misma inscripción (hoy ambos quedan ACTIVE; en 07b2 gana uno por renglón); (2) qué período representa la matrícula para un descuento individual y validar que no esté emitida (análogo a D-238); (3) `AnnualUpfrontCoverageReader` ignora `effectiveTo` (resolver antes de V2-08).

## Partición 07b2b (DoR 16-oct)

Revisión previa (regla 7 del protocolo) contra `origin/develop` `0b50771d` (#252 = 07b2a mergeado, última migración V127; huecos V119, V122, V124, V125 que no se reusan) y el registro hasta D-404. Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` salvo aclaración. Las (1)–(3) de "Notas de 07b1" quedaron resueltas: (1) D-401 (implementado en 07b2a), (2) D-402 (implementado en 07b2a), (3) se corrige en 07b2b3.

### Estado de partida verificado (qué ya existe y qué no)

- **Ya existe (07b1/07b2a):** `StudentDiscount` con máquina, historial, `coversPeriod` (`billing/discount/domain/StudentDiscount.java:192`), `coversLectiveYearOfSameKind` (`:184`), `ScholarshipPeriodRange.ordinalOf/monthCount`; `GRANT/REVOKE_STUDENT_DISCOUNT` con D-238, D-389, D-401, D-402 y la Policy de D-158 (`billing/discount/policy/ScholarshipNotAvailableWithAnnualUpfrontPolicy.java`); lock advisory por inscripción al otorgar (`billing/discount/operation/GrantStudentDiscountOperation.java:121-123`); `DiscountSavingCalculator` con tope y recorte (`billing/discount/domain/DiscountSavingCalculator.java`, ya probado por `DiscountSavingCalculatorTest`, que cubre b18 y b20 a nivel unidad); columnas `invoice_discount.calculation` y `consumption_released_at` y el trigger que solo deja cambiar `consumption_released_at` (`V118__billing_v2_student_discount.sql:70-87`); `discount_type` ya admite `INDIVIDUAL` (`V118…:68-69`). **No hace falta migración en 07b2b1–07b2b3.**
- **No existe:** ninguna estrategia de emisión lee `StudentDiscount`. Hoy una beca otorgada por `/student-discounts` **no se aplica a ninguna factura**; la única beca que descuenta es la legacy (`billing/invoice/service/legacy/ScholarshipDiscountCandidateStrategy.java`), que bloquea la beca en el handler (R-01) y guarda en `invoice_discount.student_discount_id` el id de la tabla `scholarship`, no de `student_discount` (`:72`).
- **Front:** `frontend/src` no llama a `/scholarships`, ni a `/student-discounts`, ni a `/payment-plan` (verificado con `git grep`); no hay formulario de otorgar beca que adaptar. Las etiquetas `SCHOLARSHIP`/`INDIVIDUAL` ya están traducidas (`frontend/src/lib/billing.js:58-65`). **b25 no aplica**: el front de becas es V2-16 y lo del alumno V2-14.

### Estimación y corte

Estimación con el margen ×1,5 ya incluido. 07b2b entero ≈ **275k**, más del doble del tope de 100k, así que se parte en cuatro:

| Orden | Paquete | Alcance | Estimación | Depende de | Migración |
|---|---|---|---|---|---|
| 1 | **07b2b1** Ranking y selección por renglón | `DiscountCandidateRanking` (D-295 + D-384 + D-385), `BestDiscountPerInvoiceLinePolicy`, calculadora y ensamblador por renglón, candidato con campos nuevos, adaptar las 3 estrategias legacy, jqwik | ~55k | develop | ninguna |
| 2 | **07b2b2** Becas y descuentos individuales en la emisión | `StudentDiscountCandidateStrategy` (beca e individual, rango de meses y año lectivo de la matrícula), re-selección con lock dentro de `processOperation`, foto del cálculo en `InvoiceDiscount`, despacho de `markDiscountAsApplied` por origen | ~90k | 07b2b1 | ninguna |
| 3 | **07b2b3** Fin de inscripción, beca contra pago único y lectura del alumno | `ENROLLMENT_ENDED`, D-130 en la elección de plan de curso, IT de D-158 con elección real, `effectiveTo` en `AnnualUpfrontCoverageReader`, `GET /me/student-discounts`, avance "N de M" y meses perdidos en las lecturas, matriz de roles b23, Karate | ~60k | 07b2b2 | ninguna |
| 4 | **07b2b4** Retiro del legado de becas | borrar `Scholarship*` y sus usos, endpoints `/scholarships` (rotura de contrato, G1), migración del drop, ~13 clases de test migradas | ~70k | 07b2b2 (y G1 respondida) | **V128** o la siguiente libre al abrir el PR |

Orden de merge: 07b2b1 → 07b2b2 → (07b2b3 ‖ 07b2b4, en cualquier orden; si van en paralelo, 07b2b4 rebasea sobre 07b2b3 porque los dos tocan `IssuingScenarioFactory`). 07c1 espera a 07b2b4 (también toca `InvoiceDiscountCandidate` y el `CHECK` de `discount_type`). Con V2-09 solo se coordina `InvoiceIssuingOperation` (07b2b2).

Por qué cuesta más que lo que estimaba la spec para todo 07b: el cambio de fuente de la beca en la emisión obliga a reescribir los fixtures de seis ITs de emisión, y el lock nuevo pide tests con hilos reales; además el legado tiene más usuarios que los listados en la spec (enrollment, deuda, planificador; ver 07b2b4).

### 07b2b1 — Ranking y selección por renglón (~55k)

**Alcance exacto**
- `billing/invoice/domain/issuing/InvoiceDiscountCandidate.java`: suma `lineNumber` (int, ≥ 1), `typeRank` (int, derivado del tipo), `priority` (Integer, nulo en candidatos legacy), `grantedAt` (Instant, nulo en legacy), `calculation` (`MonetaryAdjustment`, nulo en legacy) y `origin` (enum nuevo `DiscountCandidateOrigin`: `LEGACY_SCHOLARSHIP`, `LEGACY_PROMOTION`, `LEGACY_COHORT_ENTRY`, `STUDENT_DISCOUNT`). Se borra `offersMoreThan` (`:36-46`).
- `billing/invoice/domain/issuing/DiscountCandidateRanking.java` (nuevo, `Comparator` puro): ahorro desc → `typeRank` asc → `priority` asc (nulos al final) → `grantedAt` asc (nulos al final) → `origin` → `studentDiscountId` asc (nulos al final) → `sourceId` asc. Rangos: `SCHOLARSHIP` 1; `PROMOTION`, `INDIVIDUAL`, `COHORT_ENTRY` 2 (D-384); `ANNUAL_UPFRONT` 3. `PAYMENT_METHOD` no existe en `DiscountType` (D-387) y no se agrega. Va en `invoice.domain` para quedar dentro del `targetClasses` de PIT (`billing.invoice.domain.*`).
- `billing/invoice/policy/issuing/BestDiscountPerInvoiceLinePolicy.java` (nueva, reemplaza `BestDiscountPerInvoiceTypePolicy.java`, mismo code `DISCOUNT_OUTBID_BY_A_BETTER_ONE`, decisiones D-073, D-295, D-301, D-384, D-385): niega si alguna rival **del mismo renglón y tipo de factura** la supera en el ranking. `DiscountContest` suma `lineNumber`. Se registra en `billing/invoice/operation/InvoiceIssuingOperationConfiguration.java`.
- `billing/invoice/operation/InvoiceDiscountCalculator.java`: `selectBestDiscountPerInvoiceLine(InvoiceType, List<InvoiceDiscountCandidate>)` devuelve `Map<Integer, InvoiceDiscountCandidate>` (renglón → ganadora); se borra `selectBestDiscountForInvoice`.
- `InvoiceIssuingContext`: `recordDiscountSelection(List, Map)` y `winningDiscounts()` (mapa); se borra `winningDiscount()`. `InvoiceDraftAssembler.assembleDraftInvoice` (`:27`) recorre el mapa con `addDiscountToDraftLine(lineNumber, …)`. `InvoiceDiscountEnrichmentHandler` usa el método nuevo.
- Las tres estrategias legacy (`billing/invoice/service/legacy/*CandidateStrategy.java`) llenan `lineNumber = 1`, su `origin` y dejan `priority`, `grantedAt`, `calculation` nulos. Comportamiento observable igual en facturas de un renglón, **salvo el desempate**: hoy gana el `sourceId` menor y después el orden del enum (`:41-45`); ahora gana el tipo (beca primero). Cambio buscado por D-295.
- `InvoiceIssuingOperation.markDiscountAsApplied` (`:89`, `:108-110`) recorre todas las ganadoras del mapa.
- Catálogo de Policies regenerado (`docs/billing/policy-catalog.md`, lección J).

**Tests obligatorios** (`@Tag` con la D-xxx)
- `DiscountCandidateRankingTest`: `aLargerSavingWinsOverAPercentageWithLessSaving` (b12), `anEqualSavingIsBrokenByTypeWithTheScholarshipFirst` (b13), `individualAndCohortEntryRankLikeACohortPromotion` (D-384), `anEqualSavingAndTypeIsBrokenByPriority` (b14, D-385), `anEqualPriorityIsBrokenByTheEarliestGrant` (b14, D-285), `anEqualGrantInstantIsBrokenByTheLowestStudentDiscountId`, `candidatesWithoutPriorityOrGrantRankAfterThoseThatHaveThem`.
- `DiscountCandidateRankingProperties` (jqwik, ≥ 1000 intentos, semilla fija; reemplaza `InvoiceDiscountSelectionProperties`): `theWinnerDoesNotDependOnTheCandidateOrder`, `atMostOneWinnerPerLine`, `theWinnerNeverExceedsTheLineBase`, `theWinnerAlwaysMatchesTheInvoiceType`, `theRankingIsATotalOrder` (antisimetría y transitividad) (b15).
- `InvoiceDiscountCalculatorTest` (reescrito): `eachLineGetsItsOwnBestDiscount` (b16, dos renglones cuota y recursada armados a mano), `aCandidateOfAnotherLineNeverCompetes`, `aCandidateOfAnotherInvoiceTypeIsNeverSelected` (D-129), `aLineWithoutCandidatesGetsNoDiscount`.
- `InvoiceIssuingPoliciesTest`: `aRivalOfTheSameLineThatRanksHigherOutbidsTheCandidate`, `aHigherRankedRivalOfAnotherLineDoesNotOutbid`.
- Sabotaje declarado en el PR: invertir el rango de tipo (b13 falla), sacar el filtro por renglón (b16 falla), sacar la prioridad del comparador (b14 falla).
- Consumidores a correr: `InvoiceIssuingOperationIT`, `InvoiceIssuingReviewFixesIT`, `InvoiceIssuingConcurrencyIT`, `InvoiceIssuingTimelineIT`, `PromotionServiceTest`, `InvoiceFactoryTest`, más `billing/catalog/`, `billing/invoice/domain/` y todo `architecture/` (regla 10).

**Contrato OpenAPI:** sin cambios. **Migración:** ninguna.

### 07b2b2 — Becas y descuentos individuales en la emisión (~90k)

**Alcance exacto**
- `billing/discount/service/StudentDiscountCandidateStrategy.java` (nueva, implementa `InvoiceDiscountCandidateStrategy`; ArchUnit: `billing.discount` no usa repositorios de `invoice` ni al revés). Candidatos de la inscripción del pedido (`programEnrollmentId` o `courseEnrollmentId`; sin inscripción, como la cuota de admisión de curso, no hay candidatos), con `status` `ACTIVE` o `REVOKED`, cuyo `applicableInvoiceType` es el de la factura:
  - **Cuota mensual** (beca o individual): candidata si `coversPeriod(request.period())`; avance `installmentNumber = periodRange().ordinalOf(period)`, `installmentsTotal = periodRange().monthCount()` ("N de M", D-282).
  - **Matrícula** (individual): candidata si el `LectiveYearSpan` que cubre el período de la matrícula (`EnrollmentLectiveYearReader.findLectiveYearCovering`) contiene el `fromPeriod` del descuento. **Nunca por igualdad de mes** (nota de 07b2a: el mes guardado solo identifica el año lectivo). Sin avance.
  - **Otros cargos sueltos** (examen, recursada, título, administrativo): candidata si el período del cargo está en `[fromPeriod, toPeriod]`. Sin avance (sujeto a G3).
  - Ahorro con `DiscountSavingCalculator.calculateSavingOnFinalPrice(calculation, chargeAmount, cap)` sobre `context.facts().chargeAmount()` (precio final, D-240); se descartan los de ahorro 0. Concepto: "Beca" / "Descuento individual" + motivo, ≤ 200.
  - `ENDED` nunca es candidata (`coversPeriod` ya lo excluye); `REVOKED` solo para períodos anteriores a `revokedFromPeriod` (D-284).
- **Lock (R-01):** el handler calcula sin lock. `InvoiceIssuingOperation.processOperation` (`:79`), **después** de bloquear la cuenta (`:81`), toma el mismo `pg_advisory_xact_lock` por inscripción que el otorgamiento (extraer `GrantStudentDiscountOperation.lockEnrollmentDiscounts`, `:121-123`, a un componente `EnrollmentDiscountLock` en `billing.discount.service` que usen los dos), relee las `StudentDiscount` con `findActiveOrRevokedByEnrollmentForUpdate` (nuevo en `StudentDiscountRepository`) y **siempre vuelve a correr la selección** antes de armar el borrador. Simplificación sobre "Operaciones": la beca y el individual no tienen contador (`V127` exige `installments_total` para `EXHAUSTED` y ninguno de los dos lo tiene), así que no hay `consumedCount` que comparar ni transición `LAST_INSTALLMENT_CONSUMED` en 07b2b; el "consumo" es el renglón `invoice_discount` con su `student_discount_id`.
- **Despacho por origen:** `InvoiceIssuingOperation.strategiesByType` (`:40`, `:50`) es un `EnumMap` por `DiscountType`; con la estrategia legacy de becas y la nueva, las dos son `SCHOLARSHIP` y la segunda pisa a la primera, así que `markDiscountAsApplied` iría a la equivocada. Se cambia la interfaz para que cada estrategia declare su `DiscountCandidateOrigin` y el mapa se indexe por origen. La estrategia nueva no consume nada en `markDiscountAsApplied`.
- **Foto del cálculo:** `InvoiceDiscount` mapea `calculation` (jsonb, `MonetaryAdjustmentConverter`, como en `StudentDiscount`) y `consumptionReleasedAt` (solo lectura, `insertable=false, updatable=false`; lo escribe 07c2); `InvoiceDiscountDraft` suma `calculation` (nulo en legacy), con un constructor de compatibilidad para los 4 tests que lo construyen (`InvoiceResponseContractTest`, `InvoiceAmountsProperties`, `InvoiceDraftDiscountTest`, `InvoiceTestData`). Ningún método público nuevo en `Invoice` (choca con `IssuedInvoiceImmutabilityTest`, lección J).
- Convivencia hasta 07b2b4: si una inscripción tiene una beca legacy y una `StudentDiscount`, compiten por el ranking y gana una sola (D-073).
- Observabilidad: `debug` con candidatos por renglón; `info` con ganadora y motivo del desempate (`savings | typeRank | priority | grantedAt`).

**Tests obligatorios**
- `StudentDiscountCandidateStrategyTest`: `aScholarshipCoveringThePeriodIsACandidateWithItsOrdinal`, `aScholarshipOutsideItsRangeIsNotACandidate`, `aRevokedScholarshipIsNotACandidateFromItsRevocationPeriod`, `anEndedDiscountIsNeverACandidate`, `anIndividualEnrollmentFeeDiscountMatchesTheEnrollmentFeeOfTheSameLectiveYear` (mes guardado ≠ mes de la matrícula, mismo año lectivo; sabotaje: comparar por igualdad de mes y ver que falla), `anIndividualEnrollmentFeeDiscountIgnoresTheNextLectiveYearsEnrollmentFee`, `aDiscountOfAnotherInvoiceTypeIsNotACandidate`, `theCandidateCarriesCalculationPriorityGrantAndStudentDiscountId`.
- `StudentDiscountIssuingIT` (Testcontainers + `MutableClock` + `BillingInvariantChecker`, asserts de invariantes antes del escenario): `aScholarshipFromTheNextInstallmentDiscountsAprilAndLeavesMarchUntouched` (b02, sin ninguna NC), `aMonthLostToABetterDiscountIsNotRecoveredAtTheEnd` (b05: beca 50 % marzo–junio y un individual de cuota 60 % de abril; marzo "1 de 4", abril el individual, mayo "3 de 4", junio "4 de 4", julio sin descuento; se usa el individual para no depender de `Promotion*`), `anAdministrativeProposalAppliesOnlyAfterTheDirectorApproves` (b08), `aRevocationOnJuneTenthKeepsJuneAndRemovesJuly` (b09), `aRevokedAndARegrantedScholarshipCoexistAndJuneTakesTheNewOne` (b11), `theDiscountIsComputedOnTheFinalPriceAfterTheMarketingDiscount` (b17), `aFixedDiscountAboveTheLineIsClippedAndTheInvoiceIsPaidAtZero` (b19, D-076, D-150, I-04, I-07), `theEnrollmentFeeTakesTheIndividualDiscountAndTheInstallmentTakesTheScholarship` (b21, D-384), `theIssuedDiscountKeepsTheCalculationSnapshotAndTheStudentDiscountReference` (D-295, D-036), `aLegacyScholarshipAndAStudentDiscountNeverStack` (D-073).
- `StudentDiscountIssuingConcurrencyIT` (hilos reales contra Postgres, con latch para forzar el cruce; reemplaza b22, ver contradicción C6): `aGrantRacingTheIssueOfItsStartMonthEitherAppliesOrIsRejected` (D-238: nunca "abril emitida sin beca y beca `ACTIVE` desde abril"; sabotaje: sacar el lock de `processOperation` y ver que falla), `aRevocationRacingAnIssueNeverAppliesARevokedMonth` (D-284), `concurrentIssuesOfTheSameEnrollmentDoNotDeadlock` (cuota y matrícula a la vez; cuenta primero).
- `InvoiceIssuingOperationTest` o IT: `markingAsAppliedReachesTheStrategyThatProducedTheWinner` (sabotaje: volver a indexar por `DiscountType`).
- Consumidores a correr (lección H, sembradores y lectores de `invoice_discount` y `student_discount`): `InvoiceSchemaConstraintIT`, `BillingInvariantChecker` (todos sus usuarios), `AbstractMonthlyMetricsIT` (`DiscountsMetricQuery` agrupa por `discount_type`, ahora aparece `INDIVIDUAL`; `IssuedInvoicesMetricQuery` cuenta `SCHOLARSHIP` en "en $ 0 por beca"), `InvoiceResponseContractTest`, `InvoiceAmountsProperties`, `InvoiceDraftDiscountTest`, `StudentDiscountSchemaIT`, `StudentDiscountMigrationTest`, `StudentDiscountGrantingIT`, `StudentDiscountControllerIT`, los ITs de emisión, `billing/catalog/`, `billing/invoice/domain/`, `architecture/`.

**Contrato OpenAPI:** sin cambios (`InvoiceLineDiscountResponse.discountSource` es `String` y ya puede valer `INDIVIDUAL`). **Migración:** ninguna.

### 07b2b3 — Fin de inscripción, beca contra pago único y lectura del alumno (~60k)

**Alcance exacto**
- **`ENROLLMENT_ENDED`** (diseño 6): `billing/discount/service/StudentDiscountEnrollmentEndService.endActiveDiscountsOf(WithdrawnEnrollmentFacts)` pasa a `ENDED` las `StudentDiscount` `ACTIVE` de esa inscripción (actor proceso), invocado **en la misma transacción** desde `billing/api/WithdrawalCorrectsLateFeesPort.registerWithdrawalForBilling`, que ya recibe la baja (`enrollment/service/ProgramEnrollmentService.java:176-178`, `CourseEnrollmentService.java:227-229`) y el egreso (`enrollment/service/GraduationBillingNotifier.java`). Se elige la llamada síncrona y no un `@ApplicationModuleListener` para que ninguna cuota se emita en el medio. `REVOKED` y `ENDED` se saltean (no se intenta la transición). "Curso terminado" no tiene evento: el fin del rango se evalúa por fecha (diseño 4). Las llamadas legacy a `ScholarshipService` siguen hasta 07b2b4.
- **D-130:** `billing/usecase/paymentplan/SelectPaymentPlanForCourseService.java` (`:63-72`) rechaza el pago único (`PaymentPlanCadence.ANNUAL_UPFRONT`) si la inscripción tiene una beca `ACTIVE` que no terminó, con 409 `ANNUAL_UPFRONT_NOT_AVAILABLE_WITH_SCHOLARSHIP` (Policy `ScholarshipHolderCannotChooseAnnualUpfrontPolicy`, nombre del registro, sobre un lector de `billing.discount.service`, nunca el repositorio). En carrera no hace falta: el pago anual de carrera está bloqueado por D-191 (`billing/invoice/policy/AnnualUpfrontAvailableForProgramPolicy.java`). Sujeto a G4.
- **D-158 con elección real y `effectiveTo`:** `billing/discount/service/AnnualUpfrontCoverageReader.java:29-33` corta la cobertura en `min(effectiveFrom + scopeMonths − 1, effectiveTo)`. Hoy el caso es inalcanzable (solo la carrera cierra selecciones con `effectiveTo`, `SelectPaymentPlanForProgramService.java:69`, y la carrera nunca guarda `scopeMonths` ni puede elegir anual), pero V2-08 lo va a habilitar.
- **Lecturas:** `GET /me/student-discounts` (ALUMNO, solo lo propio, todas sus inscripciones) y las `GET /…-enrollments/{id}/student-discounts` existentes suman, por descuento, `appliedInstallments` (períodos con renglón vivo y su "N de M") y `lostPeriods` (meses del rango ya emitidos con otro descuento o sin él, D-282), calculados desde `invoice_discount.student_discount_id`. Campos nuevos en `StudentDiscountResponse`.
- Matriz de roles y Karate `procesos-administrativos/student-discounts.feature` (otorgar 201/202, revocar, listar, `/me`, 403 por rol, 409 de D-238 y D-401).

**Tests obligatorios**
- `StudentDiscountEnrollmentEndIT`: `aWithdrawalEndsTheActiveDiscountsOfThatEnrollmentOnly`, `aGraduationEndsTheActiveDiscounts`, `aRevokedDiscountStaysRevokedOnWithdrawal`, `anEndedDiscountIsNotACandidateForALaterIssue`, `theEndIsRecordedInTheHistoryWithAProcessActor` (sabotaje: sacar la llamada del port).
- `CoursePaymentPlanScholarshipIT`: `aCourseStudentWithAnActiveScholarshipCannotChooseTheSinglePayment` (D-130), `withTheScholarshipRevokedTheSinglePaymentIsAllowed` (D-130), `theMonthlyPlanIsStillAllowedWithAScholarship`, `aScholarshipCannotBeGrantedAfterTheStudentChoseTheSinglePayment` (D-158 con `POST /course-enrollments/{id}/payment-plan` real con `scopeMonths`, no un `PaymentPlanSelection` armado a mano), `anIndividualDiscountIsStillGrantableWithTheSinglePayment` (D-158 alcanza solo a la beca).
- `AnnualUpfrontCoverageReaderTest`: `aClosedSelectionDoesNotCoverMonthsAfterItsEffectiveTo`, `coverageEndsAtTheEarlierOfScopeAndEffectiveTo`.
- `MyStudentDiscountsControllerIT`: `aStudentSeesOnlyTheirOwnDiscounts`, `anotherStudentsDiscountsAreNeverListed`, `theReadingShowsNOfMAndTheLostMonths` (D-282).
- `StudentDiscountRoleMatrixTest` (b23): PRECEPTOR, DOCENTE, ALUMNO × {otorgar en carrera, otorgar en curso, listar, revocar} → 403; ALUMNO `GET /me/student-discounts` → 200; PRECEPTOR y DOCENTE en `/me/student-discounts` → 403.
- Karate `student-discounts.feature`.
- Consumidores: `EnrollmentWithdrawalIT`, `CancelInvoicesAfterWithdrawalIT`, `EnrollmentWithdrawalBillingPortInvocationTest`, `SuspendedEnrollmentClosureServiceTest`, `LateFeeCorrectionOnWithdrawal*`, `StudentDiscountControllerIT`, `architecture/` (incluido `ModularityTest`).

**Contrato OpenAPI** (sin rotura): ruta nueva `GET /me/student-discounts`; propiedades nuevas de respuesta en `StudentDiscountResponse`; 409 nuevo en `POST /course-enrollments/{id}/payment-plan`. Regenerar `contracts/openapi.json` con `OpenApiSnapshotTest` y correr `scripts/oasdiff-breaking.sh`. **Migración:** ninguna.

### 07b2b4 — Retiro del legado de becas (~70k)

**Alcance exacto**
- **Se borra (main):** `billing/entity/Scholarship.java`, `ScholarshipInstallment.java`, `ScholarshipScope.java`, `ScholarshipStatus.java`; `billing/repository/ScholarshipRepository.java`; `billing/service/ScholarshipService.java`, `ScholarshipGrantSupport.java`; `billing/usecase/scholarship/*` (4); `billing/controller/ScholarshipController.java`; `billing/dto/CreateScholarshipRequest.java`, `ScholarshipResponse.java`; `billing/exception/ScholarshipNotFoundException.java`, `ScholarshipExceedsCohortSpanException.java`; `billing/invoice/service/legacy/ScholarshipDiscountCandidateStrategy.java`; `billing/invoice/policy/issuing/ScholarshipDiscountAppliesPolicy.java`; el origen `LEGACY_SCHOLARSHIP`. Se quitan las llamadas y el parámetro de constructor `ScholarshipService` de `enrollment/service/ProgramEnrollmentService.java:52,68,83,176` y `CourseEnrollmentService.java:45,58,70,227` (baja una dependencia enrollment → billing de la línea base de Modulith). `sourceInstallmentId` sale de `InvoiceDiscount`, `InvoiceDiscountDraft` e `InvoiceDiscountCandidate`.
- La NC `RETROACTIVE_SCHOLARSHIP` **ya no existe** (`CreditNoteIssuingPoliciesTest:165` lo verifica) y `ScholarshipGrantSupport` ya no emite NC: b24 queda como el `git grep` de cierre.
- **Migración V128** (o la siguiente libre): falla con `raise exception` si existe alguna fila de `scholarship` con `status = 'ACTIVE'`; `alter table invoice_discount drop column source_installment_id` (FK a `scholarship_installment`, `V95…sql:1`; un `DROP COLUMN` no dispara el trigger de inmutabilidad); `drop table scholarship_installment` (FK a `invoice`, `V96…sql:12`), `drop table scholarship` (sus índices únicos de `V50…sql:19-22` caen con la tabla).
- `backend/src/test/resources/billing-legacy-classes.txt`: quitar las líneas de las clases borradas. Las entradas congeladas de ArchUnit que mencionan becas quedan obsoletas y no se regeneran (`allowStoreUpdate=false`).

**Tests a migrar o borrar (verificados en develop)**
`billing/invoice/operation/IssuingScenarioFactory` (sembrador común: pasa a otorgar `StudentDiscount`), `InvoiceIssuingOperationIT`, `InvoiceIssuingReviewFixesIT`, `InvoiceIssuingConcurrencyIT`, `InvoiceIssuingTimelineIT`; `billing/service/MonthlyInvoicePlannerClosingTest#aScholarshipNeverDiscountsTheEnrollmentFeeAndOnlyDiscountsTheInstallments` (se reescribe con D-384: la beca de matrícula se rechaza y el individual de matrícula se aplica); `billing/service/StudentDebtResolutionServiceTest#theOldCyclesScholarshipDoesNotCarryOverAutomaticallyOnReenrollment` (con `StudentDiscount`); `billing/service/ScholarshipServiceTest` (se borra; sus casos vivos ya están en b02, b09 y `StudentDiscountEnrollmentEndIT`); `enrollment/service/EnrollmentWithdrawalBillingPortInvocationTest` y `billing/service/SuspendedEnrollmentClosureServiceTest` (constructor). `MoneyCurrencyMigrationTest` inserta en `scholarship` pero migra con `target("95")` sobre su propia base: no se toca, pero se corre.

**Tests nuevos:** `LegacyScholarshipDropMigrationTest` (patrón de `StudentDiscountMigrationTest`): `theMigrationFailsWhenAnActiveLegacyScholarshipExists`, `theMigrationDropsTheLegacyTablesWhenNoneIsActive`, `invoiceDiscountNoLongerHasTheSourceInstallmentColumn`. Verificación del PR (b24): `git grep -n "ScholarshipScope\|ScholarshipGrantSupport\|ScholarshipRepository\|scholarship_installment\|RETROACTIVE_SCHOLARSHIP" -- backend/src/main` → 0 (salvo migraciones viejas).

**Contrato OpenAPI — rotura:** se borran `POST /program-enrollments/{id}/scholarships`, `POST /course-enrollments/{id}/scholarships` y los esquemas `CreateScholarshipRequest` y `ScholarshipResponse`. `oasdiff` lo marca como ERR y exige `contract-break-approved`, que **no está autorizada** para este paquete: **decisión pendiente de Gabriel (G1)**. Sin consumidores verificados: ni el front ni Karate llaman a esas rutas.

**Consumidores a correr:** todo `billing/invoice/operation/`, `billing/service/`, `enrollment/service/`, `billing/note/`, `billing/catalog/`, `billing/invoice/domain/`, `architecture/` (incluido `ModularityTest` y `SurefireDiscoversEveryTestClassTest` por las clases borradas), `OpenApiSnapshotTest`.

### Decisiones que requieren a Gabriel

- **G1 — Rotura de contrato de `/scholarships` (bloquea 07b2b4).** (a) **Autorizar `contract-break-approved` en el PR de 07b2b4.** **Recomendada**: ningún consumidor (front y Karate verificados) y la ruta nueva existe desde 07b1. (b) Dejar las dos rutas como alias que traducen el contrato viejo (cantidad de cuotas → rango desde la próxima cuota; `appliesTo` distinto de cuotas → 400) a `GRANT_STUDENT_DISCOUNT` y devuelven `ScholarshipResponse` armada desde `StudentDiscount`. Cuesta ~15k y deja un contrato que contradice D-282. (c) Marcarlas `deprecated` y borrarlas en V2-16. Obliga a mantener las tablas legacy o un alias como (b).
- **G2 — Descuento individual de matrícula con 2 matrículas por año lectivo (D-010).** D-402 dice que representa el año lectivo, pero no si alcanza a las dos. (a) **Se aplica a todas las matrículas de ese año lectivo.** **Recomendada**: es la lectura directa de "representa el año lectivo", y como el otorgamiento se rechaza en cuanto hay una matrícula emitida (07b2a), las dos la llevan. (b) Solo a la primera que se emite (un uso). Pide contar renglones vivos.
- **G3 — Descuento individual sobre cargos sueltos (examen, recursada, título, administrativo).** (a) **Se aplica a cada cargo de ese tipo cuyo período cae en el rango `[desde, hasta]`, sin contador**, como la beca (D-384: "se otorga como la beca"). **Recomendada**. (b) Un solo uso: el primer cargo del rango. Además, ninguna regla dice desde cuándo puede empezar el rango de esos cargos (no hay "próximo a emitir"): se acepta cualquier rango salvo que Gabriel pida una regla como D-238.
- **G4 — ¿El pago único de curso cuenta como "pago anual" para D-130 y D-158?** D-191 dice que el pago único de cursos "queda como está" hasta V2-08, pero 07b2a ya aplica D-158 a la cadencia `ANNUAL_UPFRONT` de curso. (a) **Sí, cuenta para las dos** (D-158 ya mergeado y D-130 en 07b2b3). **Recomendada**: coherente con lo mergeado y con D-388. (b) Ninguna de las dos aplica a cursos hasta V2-08: 07b2b3 no agrega D-130 y se revierte el alcance de curso de D-158.
- **G5 — Estado de D-328 en el registro.** D-328 ("alcance de cada beca configurable: cuotas, matrícula o las dos") figura **vigente**, pero precisa D-322, que D-384 reemplazó, y contradice D-384 y el código mergeado (`ck_student_discount_scholarship_monthly`, `V118…sql:31`). Recomendado: marcar D-328 como "reemplazada por D-384" y sacar de D-157 la nota "reemplazada parcialmente por D-322". No bloquea código.

### Resuelto con el registro (sin preguntar)

Orden del ranking: D-295 + D-385 (ahorro → tipo → prioridad → otorgada primero). Rango de `INDIVIDUAL` y `COHORT_ENTRY`: el de cohorte (D-384). Superposición: D-401 (07b2a). Período de la matrícula: D-402 (07b2a), emparejado por año lectivo. Beca solo cuotas: D-384/D-157. Beca y anual no conviven: D-388 (D-130, D-158). Sin NC por beca: D-238. Mes perdido sin correrse: D-282. Beca 100 % → `PAID`: D-150. Revocación vence a fin de mes: D-389 (ya implementado). Decisiones técnicas propias: candidatos legacy sin prioridad ni fecha de otorgamiento van detrás en el desempate. Solo pasa con ahorro igual, así que el monto no cambia, solo qué fuente queda registrada. Siempre se re-selecciona bajo lock; fin de inscripción síncrono en el port de baja.

### Contradicciones detectadas (spec contra registro o código)

- **C1** "Preguntas abiertas" Q7-1…Q7-6 están contestadas (D-384…D-389). Q7-6 recomendaba "no vence" y D-389 dice "vence a fin de mes" (manda D-389, y así está el código: `RevocationProposalNotExpiredPolicy`). La tabla "Decisiones que implementa" y "Queda sin resolver" dicen D-130/D-158 "pendiente (V2-08)": D-388 y 07b2a ya las trajeron a V2-07.
- **C2** "Enums" y "Migración 07b" hablan de `MANUAL` condicional: el código usa `INDIVIDUAL` (`V118…sql:66-69`). El renombre `PROMOTION → COHORT_PROMOTION` es de 07c1, no de 07b.
- **C3** "Operaciones": "re-calcula solo si cambió el consumo (`consumedCount`)". En beca e individual no hay contador ni `EXHAUSTED` (V127), así que en 07b2b se re-selecciona siempre bajo lock.
- **C4** b16 pide "Testcontainers con factura de dos renglones de fábrica": el único armado de varios renglones (`InvoiceFactory.createAnnualUpfrontInvoiceDraft`) no lo usa ningún flujo de emisión hasta V2-08. b16 queda a nivel calculadora.
- **C5** b18 y b20 ya están cubiertos por `DiscountSavingCalculatorTest` (07a1); en 07b2b solo hace falta la regresión por emisión (b19).
- **C6** b22 ("carrera y curso que comparten candidatos del mismo alumno") es inalcanzable: `StudentDiscount` es por inscripción. Se reemplaza por las carreras otorgamiento/revocación contra emisión de 07b2b2.
- **C7** b25 y R-08 suponen un formulario de beca en el front que no existe. b25 no aplica (pantallas en V2-16/V2-14).
- **C8** b24 y la tabla "Código viejo": la NC `RETROACTIVE_SCHOLARSHIP` y la emisión de NC de `ScholarshipGrantSupport` ya no existen en develop; lo que queda del legado son las tablas, la entidad y la estrategia de emisión.
- **C9** El criterio de D-130 "las opciones de plan no lo muestran" no tiene endpoint: no hay `GET` de opciones de plan (solo `POST`). Se implementa el rechazo al elegir.
- **C10** La estrategia legacy guarda como `student_discount_id` el id de `scholarship` (`:72`): **07c2** no va a poder agregar la FK de D-199 sobre esas filas. Avisar a 07c2: la base demo se re-siembra (V2-13); en local, borrar esas filas antes de la FK, o hacer que la migración de 07c2 falle con un mensaje claro (ya lo pide la spec).
- **C11** Diseño 6 nombra "curso terminado" como evento de fin: no existe; solo baja y egreso pasan por `EnrollmentWithdrawalBillingPort`.
- **C12** "Endpoints" dice `POST /…/scholarships` "mismas rutas, contrato nuevo"; 07b1 creó rutas nuevas (`/student-discounts`) y el retiro de las viejas es una rotura de contrato (G1).
- **C13** La rama `origin/demo/seed-data` siembra becas legacy (`config/demo/DemoBillingSeeder.java`, `DemoEdgeCaseSeeder.java`): V128 va a fallar sobre la base demo si tiene becas `ACTIVE`. Se re-siembra (V2-13); no bloquea.

## Mockups de las pantallas (frontend)

- [[Gestión · Descuentos y promociones]] (staff) y [[Alumno · Mis descuentos]] (alumno), en revisión, con preguntas abiertas para Gabriel.
