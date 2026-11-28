---
proyecto: tribu
tipo: investigación
estado: vigente (27-nov-2026)
---

# Investigación — Motor de facturación

Spec afectada: [[Spec - Planes, límites y cobro]] · [[Spec - Grilla de planes, promociones y beneficios]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

**Pregunta de Gabriel.** ¿Necesitamos Java en vez de TypeScript para tener un motor de facturación recurrente estable, sólido y consistente? ¿Qué usa el mercado para emitir facturas recurrentes? Hay que entender bien el plan de suscripción, la emisión de la factura y los descuentos aplicables. En el otro proyecto (agustina-bermejo-app) fue una de las cosas más complejas.

**Cómo leer esta nota.** Lo que dice *(verificado)* salió de la documentación oficial o de la página de precios del proveedor, consultada el 27-nov-2026. Lo que dice *(sin verificar)* viene de una sola fuente secundaria, de una inferencia mía o de un dato que no pude confirmar. Hay que validarlo con el proveedor o con el contador antes de decidir. Los temas fiscales (tipo de comprobante, IVA, percepciones) **siempre** se validan con el contador.

---

## Criterios de investigación

| # | Pregunta | Respuesta corta |
|---|---|---|
| C-1 | ¿Conviene comprar el motor (Stripe Billing, Chargebee, etc.) o construirlo? | **Híbrido.** Ningún motor comercial resuelve bien ARS + Mercado Pago + transferencia Net-30 + factura fiscal de ARCA. Para ARS hay que construir un motor propio **mínimo y bien modelado**. Para USD conviene delegar en un proveedor que ya sea un motor completo (ver C-2) |
| C-2 | ¿Podemos usar Stripe, como dice P-9? | **No directamente.** Stripe **no abre cuentas a empresas argentinas** *(verificado: Argentina no figura en stripe.com/global; en Latinoamérica solo están Brasil y México)*. Las opciones son una LLC en EEUU (Stripe Atlas), un *merchant of record* (Paddle, Stripe Managed Payments) o una pasarela cross-border (dLocal, EBANX, Rebill). **Esto rompe el supuesto de P-9** y es la primera decisión que hay que tomar |
| C-3 | ¿Mercado Pago Suscripciones alcanza como motor? | **No.** El *preapproval* cobra un monto fijo con una frecuencia, con reintentos automáticos. No tiene cambio de plan prorrateado, cupones con duración, notas de crédito ni factura. Su "prorrateo" solo alinea el **primer** cobro al día de facturación, y solo en planes mensuales *(verificado)*. Sirve como **ejecutor de cobros**, no como motor |
| C-4 | ¿La "factura" del motor es la factura legal? | **No.** Son dos documentos distintos: la **factura comercial** del motor (qué se debe, por qué período, con qué descuentos) y el **comprobante fiscal** de ARCA (A, B, C o E, con CAE). Van detrás de puertos distintos: `BillingEngine` produce la primera e `InvoiceIssuer` autoriza la segunda |
| C-5 | ¿Java o TypeScript? | **El problema es el modelo, no el lenguaje.** Los cinco riesgos más graves del motor del otro proyecto pasaron **en Java**, con `BigDecimal` y Spring: seis caminos de emisión, una factura con setters públicos, configuración editada en el lugar. TypeScript con `bigint` en centavos, tipos marcados (*branded*) y transacciones de Postgres alcanza. No hay un motivo fuerte para un servicio separado en otro lenguaje (detalle en [[#Java vs TypeScript]]) |
| C-6 | ¿Qué tiene que tener sí o sí el motor propio? | Precio versionado, suscripción como máquina de estados, **un único punto de emisión**, factura inmutable una vez emitida, notas de crédito en lugar de editar, `Money` en centavos con moneda, redondeo definido por línea, idempotencia de punta a punta y un **harness de tiempo** que simule años |
| C-7 | ¿Cómo se prueba? | Propiedades (fast-check) sobre `Money` y el cálculo, máquinas de estado exhaustivas (estado × evento), escenarios temporales día por día con invariantes después de cada paso, concurrencia real, contrato por adapter (fake en cada PR, sandbox de noche) y homologación de ARCA |

---

## Lecciones del otro proyecto

Fuentes: memorias `feedback_motor_cuotas_tests_temporales`, `feedback_registro_decisiones_facturacion`, `project_gaps_facturacion_pendientes` y `project_value_objects_dinero_porcentaje`, más las notas de Obsidian del otro proyecto [[Auditoría - Blindaje del motor de facturación]], [[Estrategia de pruebas - Motor de facturación v2]], [[Registro de decisiones de facturación]], [[Investigación - Pasarelas de pago por país]] y [[Épica 20 - Factura electrónica AFIP]]. Solo se leyeron; no se modificó nada.

| # | Qué pasó allá | Lección para Tribu |
|---|---|---|
| L-1 | La auditoría encontró **seis caminos de emisión** de facturas que no pasaban por el planificador. Cada uno reescribía las reglas con `if` y divergían (período, vencimiento, descuento) | **Un único `InvoiceComposer`** (o `ChargeIssuer`) es la única forma de crear una factura. Se verifica en CI con una regla de dependencias (dependency-cruiser o un test de arquitectura): nadie fuera de él instancia `Invoice` |
| L-2 | `Invoice` tenía `@Getter @Setter` a nivel de clase: estado, monto y vencimiento se podían cambiar desde cualquier servicio. Las guardas de pago vivían en los servicios | **Factura inmutable una vez emitida.** Sin setters. Los cambios de estado son métodos que validan la transición. Lo emitido no se corrige: se anula (`VOID`) o se compensa con una nota de crédito |
| L-3 | La configuración del año lectivo se editaba en el lugar, sin versión ni fecha de vigencia, y alteraba retroactivamente cómo se interpretaban facturas ya emitidas | **Precio versionado con vigencia** (`planPrice.validFrom/validTo`, ya está en la spec) y la suscripción guarda el precio contratado. La grilla de features ya es inmutable por versión (GD-2): el precio tiene que tener la misma disciplina |
| L-4 | Las reglas eran una cadena de `if` en un solo objeto; Gabriel pidió un **sistema de Policies** (interfaz común, composición, resultado con motivo) | `Policy` puras que devuelven `Allowed | Denied(reason)` para elegibilidad de reembolso, de cupón, de cambio de plan. Mismo patrón que `EntitlementPolicy` |
| L-5 | Se acumularon **más de 500 decisiones D-xxx**, y agentes y fases nuevas las contradecían. Se resolvió con un registro único, ahora en el repo, y un test de CI que exige un test por decisión | Arrancar Tribu **con el registro desde el día 1**, pero chico: las decisiones de cobro de esta nota más las P-x del índice. Cada test de billing nombra la decisión que verifica |
| L-6 | Errores que **solo se ven con el tiempo**: cuota perdida en el mes de matrícula, cuotas que nacían vencidas porque el vencimiento era el día 1 y el job corría del 1 al 5 | **Harness temporal** con reloj inyectable que avanza día por día durante años, corriendo los jobs reales, con invariantes chequeados por SQL después de cada paso |
| L-7 | Mora y reembolso quedaron **diferidos** y después faltaban: no había entidad `Refund` ni reversión de pagos | En Tribu, dunning (`PAST_DUE`, gracia, reintentos) y reembolso (nota de crédito + devolución por el adapter) entran en la **primera** versión del modelo, aunque la UI sea mínima |
| L-8 | `Money` con moneda obligatoria, sin conversión implícita; porcentajes como VO con escala explícita; redondeo HALF_UP **por línea**; el total es la suma de líneas redondeadas | Se adopta igual. Ya está en la spec (`Money` en `bigint`), falta fijar el redondeo y la escala por moneda |
| L-9 | Duplicados: mismo cargo por dos disparadores (job y acción del usuario), webhook repetido, evento entregado dos veces | Clave natural única por cargo (`chargeKey` = suscripción + período + motivo) con índice único en la base como **última barrera**, además de la idempotencia del webhook |
| L-10 | "Lo que no está definido no se inventa": nunca un default silencioso; si no se decidió, se deja configurable o se pregunta | Las preguntas de esta nota (redondeo, granularidad del prorrateo, momento de emisión fiscal) se deciden antes de programar |

---

## Qué usa el mercado

### Tabla comparativa

| Producto | Tipo | Precio (aprox.) | ARS | Mercado Pago | Autoalojable | Lenguaje del producto | Encaje para Tribu |
|---|---|---|---|---|---|---|---|
| **Stripe Billing** | Motor de suscripciones sobre Stripe Payments | 0,7 % del volumen facturado (pay as you go), más el procesamiento *(verificado)* | ARS figura como moneda de presentación, pero Stripe indica que las transacciones en ARS de tarjetas no argentinas se rechazan *(verificado, sin fecha clara)* | No | No | Mayormente Ruby (con Sorbet), más Java, Go y Scala *(verificado en avisos de empleo y blog de Stripe)* | El mejor motor del mercado (prorrateo al segundo, cupones y códigos, *test clocks*, vista previa de la próxima factura). **Pero no hay cuenta para empresas argentinas** *(verificado)*: exige una entidad en un país soportado |
| **Stripe Managed Payments** (absorbe a Lemon Squeezy) | *Merchant of record* | ~3,5 % sobre el procesamiento estándar, en *preview* *(sin verificar, fuente secundaria)*; Billing se cobra aparte | — | No | No | — | Stripe pasa a ser el vendedor legal. Disponibilidad para vendedores argentinos **sin verificar** |
| **Lemon Squeezy** | *Merchant of record* | 5 % + USD 0,50 por transacción *(sin verificar, varias fuentes secundarias)* | — | No | No | — | Comprado por Stripe en 2024; su actualización de enero 2026 orienta a migrar a Managed Payments *(sin verificar)*. No recomendable para empezar algo nuevo |
| **Paddle Billing** | *Merchant of record* con motor de suscripciones propio | 5 % + USD 0,50 por transacción *(verificado)* | ARS como moneda de cobro, mínimo 780,00 *(verificado)* | No | No | — | Paddle es el vendedor legal: cobra y liquida impuestos del cliente final en cada país. Tribu le factura a Paddle. Que un vendedor con base en Argentina pueda cobrar los pagos **sin verificar** (Argentina no figura en su lista de sanciones) |
| **Chargebee** | Motor de suscripciones sobre pasarelas de terceros | Flow: USD 0 + 0,80 % del volumen; Enterprise: USD 99 + 0,65 % *(verificado)* | Según la pasarela | Solo vía dLocal, y la doc lista Brasil, Chile, México y Colombia, **no Argentina** *(verificado)* | No | Java + Spring Boot *(sin verificar, inferido de avisos de empleo)* | No resuelve Argentina |
| **Recurly** | Motor de suscripciones | Starter USD 249/mes + 0,9 % *(sin verificar, fuentes secundarias contradictorias)* | — | Tiene una página de integración con Mercado Pago *(sin verificar alcance)* | No | — | Caro para el volumen inicial |
| **Lago** | Motor open source (fuerte en uso medido) | Autoalojado gratis (AGPLv3); Premium y Cloud a cotizar *(verificado)* | Multimoneda *(verificado)* | No nativo (Stripe, Adyen, GoCardless) *(verificado)* | **Sí** | API en Ruby; *events processor* en Go *(sin verificar, inferido de los topics del repo)* | Operar otro sistema (Rails + ClickHouse + Postgres) para un motor que igual hay que integrar con Mercado Pago y ARCA. AGPL requiere revisión legal |
| **Kill Bill** | Motor open source | Gratis (Apache 2.0) *(verificado)* | Configurable | Por plugin propio | **Sí** | Java (proyecto Maven) *(verificado por el repo)* | Muy completo pero pesado de operar (JVM + plugins OSGi) y con comunidad chica; pide financiamiento para sostenerse *(verificado)* |
| **Orb** | Motor para precios por uso | A medida *(verificado)* | — | No | No | — | Pensado para uso medido (IA, infraestructura). Habría sido comprado por Adyen en julio 2026 *(sin verificar, fuente del propio vendor)*. No aplica |
| **Metronome** | Motor para precios por uso | A medida | — | No | No | — | **Comprado por Stripe** (cerrado en enero 2026) *(verificado)*. No aplica |
| **Mercado Pago Suscripciones** | Cobro recurrente (*preapproval*) | Comisión de Mercado Pago (no la relevé) | Sí | Es Mercado Pago | No | — | Frecuencia semanal, mensual o anual, prueba gratis, reintentos automáticos, medios: dinero en cuenta, tarjetas, línea de crédito, Rapipago, Pago Fácil *(verificado)*. Se puede cambiar el monto (`PUT /preapproval/{id}`) *(verificado)*. **No** tiene cambio de plan prorrateado, cupones, notas de crédito ni facturas *(la doc no los menciona)* |
| **Rebill** | Cobro recurrente cross-border para Latam (SaaS y EdTech) | Sin tarifa pública | Sí | — | No | — | Ya relevada en el otro proyecto: cobra en AR, BR, CL, CO, MX y EEUU sin entidad local, liquida en USD *(sin verificar, de la nota del otro proyecto)* |
| **dLocal / EBANX** | Pasarelas cross-border (pay-ins) | 3,49 % tarjetas en AR + IVA (dLocal) *(de la nota del otro proyecto)* | Sí | dLocal ofrece Mercado Pago en otros países | No | — | Alternativa para cobrar a Latam con tarjeta guardada; el motor lo ponemos nosotros |

### Qué hace bien un motor comercial (y hay que copiar)

De Stripe Billing, que es la referencia de diseño *(verificado en su documentación)*:

- **Prorrateo explícito**: al cambiar de precio o cantidad genera dos líneas, un crédito por el tiempo no usado del plan anterior y un débito por el tiempo restante del nuevo. Ejemplo de su doc: de USD 10 a USD 20 a mitad de mes → −5 + 10 = USD 5. Se puede **previsualizar** con la misma fecha de prorrateo que después se aplica, para que el monto mostrado y el cobrado coincidan.
- Las líneas de prorrateo **no reciben descuentos adicionales**: se calculan sobre el precio ya descontado de la suscripción.
- **Cupón vs. código promocional**: el cupón es la regla del descuento (porcentaje o monto fijo; duración `once`, `repeating` por N meses o `forever`); el código es lo que tipea el cliente y envuelve un cupón, con restricciones (primera compra, monto mínimo, cliente puntual, vencimiento, máximo de canjes). Varios descuentos apilados **dependen del orden** (20 % y después USD 5 no es lo mismo que al revés).
- **Test clocks**: un reloj simulado por cliente que se adelanta y dispara renovaciones, facturas y webhooks. Límite: se avanza de a dos intervalos de facturación por vez.
- Granularidad del prorrateo: **al segundo** por defecto, configurable a día, hora, semana o mes.

---

## Factura fiscal en Argentina

### Comercial vs. fiscal

| | Factura del motor (comercial) | Comprobante fiscal (ARCA) |
|---|---|---|
| Para qué | Decir qué se debe, por qué período, con qué descuentos, y cobrarlo | Cumplir con la ley: el cliente lo usa para computar gastos o IVA; Tribu para declarar |
| Quién la numera | Tribu (`TRB-2026-000123`) | ARCA autoriza con un **CAE** por punto de venta y tipo, con numeración correlativa propia |
| Estados | Borrador, emitida, pagada, anulada, incobrable | Pendiente, autorizado (con CAE), rechazado |
| Se corrige | Anulando o con nota de crédito comercial | **Solo** con nota de crédito fiscal del mismo tipo (NC A, B, C o E) |
| Puerto | `BillingEngine` | `InvoiceIssuer` |

**Por qué separarlas.** Si el comprobante fiscal se emite en la misma transacción que la factura comercial, una caída de ARCA bloquea el cobro. Separadas, la factura comercial se paga y un evento del outbox (`InvoicePaid`) dispara la emisión fiscal con reintentos. Además, cuando el cobro lo hace un *merchant of record* (Paddle), la factura comercial al cliente la emite él y Tribu solo emite un comprobante al MoR.

### Tipos de comprobante

| Tribu es… | Cliente | Comprobante | IVA |
|---|---|---|---|
| Responsable inscripto | Responsable inscripto (empresa con CUIT) | **A** | Discriminado (21 %) |
| Responsable inscripto | Consumidor final, monotributista, exento | **B** | Incluido en el precio *(la forma exacta de informarlo, sin verificar con el contador)* |
| Monotributista | Cualquiera en el país | **C** | No discrimina: el monotributista no es contribuyente de IVA |
| Cualquiera | Cliente del exterior, servicio usado afuera | **E** (exportación) | Sin IVA *(verificado, fuente secundaria)*. El responsable inscripto puede recuperar el IVA de compras vinculadas |

*(Tabla general de tipos verificada contra el catálogo de web services de ARCA; las reglas de qué tipo corresponde a cada par se validan con el contador.)*

- Lo que define la exportación es que el servicio **se use o explote en el exterior**, no la nacionalidad del cliente *(verificado, fuente secundaria)*. Un SaaS a una empresa de Uruguay, en principio, va con factura E; **confirmarlo con el contador**.
- Factura E: tipo de cambio vendedor del Banco Nación al cierre del día hábil anterior a la emisión (RG 5616/2024) *(verificado, fuente secundaria)*. Se autoriza siempre en línea, sin CAEA *(sin verificar)*.
- Derecho de exportación sobre servicios: una fuente dice 5 % desde 2022 y otra no lo menciona en 2026 → **sin verificar**.
- Desde el 1-dic-2026 es obligatorio informar la **condición frente al IVA del receptor** (`CondicionIVAReceptorId`) al pedir el CAE *(sin verificar en la norma; fuente secundaria)*. El checkout ya pide razón social y CUIT (F8-18): falta pedir la condición frente al IVA.

### Web services de ARCA

| Web service | Comprobantes | Norma | Manual |
|---|---|---|---|
| `wsfev1` | A, B, C y M, sin detalle de ítems; CAE (y CAEA solo A y B) | RG 4.291 | v4.7 *(verificado)* |
| `wsmtxca` | A y B con detalle de ítems | RG 2.904 | v0.25.8 *(verificado)* |
| `wsfexv1` | E (exportación) | RG 2.758 y 4.401 | v3.1.1 *(verificado)* |

Además hace falta **WSAA** (autenticación con certificado digital, devuelve un ticket de acceso que vence), un **punto de venta** habilitado para web services (y uno para exportación) y el entorno de **homologación** para probar. Desde junio 2026 el CAEA quedaría solo para contingencias *(sin verificar)*.

### Proveedores que lo resuelven

| Opción | Qué es | Costo | Comentario |
|---|---|---|---|
| **AfipSDK** (afip.js) | API y SDK que envuelve WSAA + web services de ARCA, con guía para Node.js | Free: 1 CUIT, 10 facturas/mes. Pro: USD 25/mes, 10 CUITs, 100 facturas. Growth: USD 80/mes, 1.000 facturas. Startup: USD 250/mes, 10.000 facturas *(verificado)* | Resuelve el certificado, el ticket y el PDF. Que cubra `wsfexv1` (factura E) **sin verificar**: la página de precios no lo nombra |
| **Integración directa** | Cliente SOAP propio contra WSAA, `wsfev1` y `wsfexv1` | Solo desarrollo | Control total, pero hay que mantener certificados, tickets que vencen, cambios de versión del manual (v4.5 → v4.7 en 2026) y contingencias |
| **TusFacturas, Facturante, Xubio, Colppy** | Sistemas de facturación o contables con API | **Sin verificar**: no encontré precios oficiales | Xubio y Colppy además llevan la contabilidad; Colppy tiene guía de factura E *(verificado que existe)*. Útil si el contador ya usa uno |

**Recomendación**: puerto `InvoiceIssuer` con `issue(fiscalDocumentRequest) → { cae, number, caeDueDate, pdf }` e `issueCreditNote(...)`. Primer adapter: AfipSDK (o el sistema que use el contador), un `FakeInvoiceIssuer` para tests y la suite de contrato contra homologación. Si el volumen crece o el proveedor falla, se cambia el adapter sin tocar el motor.

---

## Modelo de dominio recomendado

### Entidades

| Entidad | Qué es | Reglas clave |
|---|---|---|
| `Plan` | Código y línea (FREE, BASIC, PRO, ENTERPRISE × BUSINESS, EDUCATION) | Ya existe en la spec |
| `PlanPrice` | **Precio versionado**: plan + línea + moneda + intervalo + monto unitario + descuento por licencia extra + vigencia | Inmutable una vez vigente. Cambiar el precio es una fila nueva con `validFrom`. El anual se guarda **como fila propia** (no se deriva del mensual con un %), para que el precio cobrado sea exactamente el publicado |
| `Customer` / `BillingProfile` | Datos fiscales de la organización: razón social, CUIT o ID fiscal, **condición frente al IVA**, país, dirección | Se congela una copia en cada factura emitida |
| `Subscription` | Organización + plan + línea + moneda + intervalo + licencias + período actual + **ancla de facturación** | Máquina de estados (abajo). La moneda **no cambia nunca** en una suscripción: cambiar de moneda es una suscripción nueva |
| `SubscriptionItem` | Línea cobrable: licencias del plan (cantidad = asientos) | Separarla de `Subscription` permite agregar ítems después (por ejemplo un add-on) sin rediseñar |
| `PendingChange` | Cambio programado (bajar de plan o de licencias al renovar, P-23) | Se aplica en `currentPeriodEnd`, dentro del job de renovación |
| `Coupon` | Regla de descuento: % o monto fijo (con moneda), duración (`ONCE`, `REPEATING n`, `FOREVER`), planes elegibles | Inmutable |
| `PromotionCode` | Código que tipea el cliente → cupón, con restricciones (vence, máximo de canjes, primera compra, monto mínimo) | Es lo que hoy la spec llama `promoCode` |
| `Discount` | Aplicación de un cupón a una suscripción, con cuántos períodos le quedan | Se consume al emitir |
| `Invoice` | Factura comercial con `InvoiceLine`s, subtotal, descuentos, impuestos y total en `Money` | **Inmutable desde `OPEN`**. Clave única `chargeKey` |
| `InvoiceLine` | Tipo (`RECURRING`, `PRORATION_CREDIT`, `PRORATION_DEBIT`, `ONE_OFF`), período cubierto, cantidad, precio unitario, monto, descuentos de la línea, impuesto de la línea | Cada línea se redondea al materializarse |
| `CreditNote` | Compensa total o parcialmente una factura emitida (reembolso, error) | Nunca se edita una factura: se emite una nota |
| `CustomerBalance` | Saldo a favor (por ejemplo, un crédito de prorrateo mayor que el débito) | Se consume en la próxima factura. No hace falta doble entrada (ver abajo) |
| `PaymentAttempt` | Intento de cobro de una factura por un `PaymentGateway`, con clave de idempotencia | Varios intentos por factura (dunning) |
| `PaymentEvent` | Evento del proveedor, deduplicado por `providerEventId` | Ya está en la spec |
| `FiscalDocument` | Comprobante de ARCA asociado a una factura o nota: tipo, punto de venta, número, CAE, vencimiento del CAE, estado | Lo produce `InvoiceIssuer` |

**¿Ledger de doble entrada?** No para empezar. Un ledger contable completo (cuentas de ingresos, IVA débito, clientes) es lo que hace el sistema contable del contador. Lo que sí hace falta es el invariante del otro proyecto: **ninguna deuda desaparece sin documento** (total de cada factura = pendiente + pagos imputados + notas de crédito). Eso se cumple con facturas inmutables, notas de crédito y `CustomerBalance`, y se verifica con SQL en el harness.

**Conciliación**: un job diario compara los pagos aprobados del proveedor (API de búsqueda de pagos de Mercado Pago, reporte de Paddle o Stripe) contra `PaymentAttempt` y lista diferencias. Para transferencia Net-30, la conciliación es manual: el admin marca la factura pagada con la referencia bancaria.

### Máquina de estados de la suscripción

Mantiene los nombres de la spec y agrega `INCOMPLETE` (checkout iniciado, primer pago pendiente) para no crear suscripciones que nunca se pagaron (F8-23).

```mermaid
stateDiagram-v2
  [*] --> INCOMPLETE: checkout iniciado
  INCOMPLETE --> ACTIVE: primer pago aprobado
  INCOMPLETE --> [*]: pago rechazado o vence el checkout
  ACTIVE --> ACTIVE: renovación pagada / cambio de plan
  ACTIVE --> PAST_DUE: cobro de renovación fallido o factura Net-30 vencida
  PAST_DUE --> ACTIVE: reintento aprobado o pago registrado
  PAST_DUE --> EXPIRED: fin de la gracia (7 días)
  ACTIVE --> EXPIRED: fin de período con cancelAtPeriodEnd
  ACTIVE --> REFUNDED: reembolso dentro de los 14 días (anual)
  EXPIRED --> [*]
  REFUNDED --> [*]
```

`cancelAtPeriodEnd` no es un estado: es una marca sobre `ACTIVE` que el job de renovación lee.

### Máquina de estados de la factura (comercial)

```mermaid
stateDiagram-v2
  [*] --> DRAFT: InvoiceComposer arma las líneas
  DRAFT --> DRAFT: se recalcula (cambia una línea)
  DRAFT --> OPEN: finalize (numera y congela)
  DRAFT --> [*]: se descarta (nunca se numeró)
  OPEN --> PAID: pago imputado por el total, o total cero
  OPEN --> VOID: anulada antes de cobrar (error)
  OPEN --> UNCOLLECTIBLE: fin del dunning sin cobro
  UNCOLLECTIBLE --> PAID: pago tardío registrado
  PAID --> PAID: nota de crédito parcial o total (no cambia el estado)
```

El comprobante fiscal tiene su propia máquina: `PENDING → AUTHORIZED` (con CAE), `PENDING → REJECTED` (error de datos, requiere corrección y reintento), y reintentos automáticos si ARCA no responde. Una factura `PAID` con su comprobante `REJECTED` es una alerta operativa, no un error de cobro.

### Orden de cálculo de una factura

1. **Precio de lista** del período: `PlanPrice` vigente para plan + línea + moneda + intervalo, por cantidad de licencias.
2. **Descuento por volumen** (`perExtraSeatDiscount` × licencias extra).
3. **Cupones o códigos** sobre el subtotal ya descontado por volumen, **en el orden en que se aplicaron**. Un cupón de monto fijo nunca deja la base por debajo de cero.
4. **Prorrateos** (si hay cambio de plan): líneas de crédito y débito calculadas sobre el precio **ya descontado**; no reciben descuentos adicionales (mismo criterio que Stripe).
5. **Base imponible** = suma de las líneas netas.
6. **Impuestos** sobre la base: IVA 21 % para el comprobante A/B si Tribu es responsable inscripto; 0 % en factura E; nada en factura C. Percepciones (por ejemplo IIBB): **sin verificar si aplican**, consultar con el contador.
7. **Saldo a favor** (`CustomerBalance`) se descuenta del total a cobrar, no de la base imponible.
8. Cada línea se redondea **HALF_UP a centavos al materializarse**; el total es la suma de las líneas redondeadas (L-8).

**Ejemplo 1 — alta anual en ARS** (montos de ejemplo, no son precios reales). Pro Business, 3 licencias, anual. `PlanPrice` anual = ARS 115.200,00 por licencia; descuento por licencia extra = ARS 9.600,00 por año; código `LANZAMIENTO15` = 15 % `ONCE`; Tribu responsable inscripto, cliente empresa → factura A.

| Línea | Cálculo | `Money` (centavos, ARS) |
|---|---|---|
| Licencias Pro × 3 | 3 × 11.520.000 | 34.560.000 → **345.600,00** |
| Descuento por volumen | −2 × 960.000 | −1.920.000 → **−19.200,00** |
| Subtotal | | 32.640.000 → **326.400,00** |
| Código `LANZAMIENTO15` (15 %) | 32.640.000 × 15 / 100 = 4.896.000 (exacto) | −4.896.000 → **−48.960,00** |
| Base imponible | | 27.744.000 → **277.440,00** |
| IVA 21 % | 27.744.000 × 21 / 100 = 5.826.240 (exacto) | 5.826.240 → **58.262,40** |
| **Total** | | 33.570.240 → **ARS 335.702,40** |

La renovación del año siguiente no lleva el 15 % (`ONCE`) y usa el `PlanPrice` vigente a esa fecha (F8-32).

**Ejemplo 2 — subida de plan prorrateada, con redondeo.** Básico mensual a ARS 6.000,00 por licencia, 3 licencias, período 1-dic → 1-ene (31 días). El 11-dic sube a Pro a ARS 12.000,00. Quedan 21 días de 31. Granularidad: **días** en la zona `America/Argentina/Buenos_Aires`.

| Línea | Cálculo exacto | Redondeo HALF_UP |
|---|---|---|
| Crédito por Básico no usado | −1.800.000 × 21 / 31 = −1.219.354,8… | **−12.193,55** |
| Débito por Pro restante | 3.600.000 × 21 / 31 = 2.438.709,6… | **24.387,10** |
| Base | | **12.193,55** |
| IVA 21 % | 1.219.355 × 0,21 = 256.064,55 | **2.560,65** |
| **Total a cobrar hoy** | | **ARS 14.754,20** |

Con `bigint` la división se hace con una función `divideRounded(numerator, denominator, HALF_UP)` del VO `Money`, nunca con `Number`. La propiedad a probar: crédito + débito redondeados por separado difiere a lo sumo en un centavo del cálculo neto sin redondear.

### Bordes de calendario que el modelo tiene que fijar

- **Ancla de facturación el 29, 30 o 31**: se recorta al último día del mes (31-ene → 28-feb, o 29-feb en 2028) y vuelve al 31 en marzo. El ancla se guarda como día original, no como la última fecha.
- **Zona horaria**: todos los cortes de período en `America/Argentina/Buenos_Aires` para ARS; el job corre con la zona explícita y los tests corren también con `TZ=UTC`.
- **Precio que cambia el mismo día de la renovación**: gana el `PlanPrice` cuyo `validFrom ≤ inicio del nuevo período`.
- **Cambio de licencias a mitad de período** (comprar más, F8-26): es un prorrateo como el del ejemplo 2. La spec hoy no lo define.

---

## Java vs TypeScript

### Qué usa el mercado

| Producto | Lenguaje |
|---|---|
| Stripe | Mayormente Ruby (tipado con Sorbet), más Java, Go y Scala en servicios nuevos o de datos *(verificado)* |
| Chargebee | Java + Spring Boot *(sin verificar, avisos de empleo)* |
| Kill Bill | Java *(verificado)* |
| Lago | Ruby (API) + Go (eventos) *(sin verificar, topics del repo)* |

Conclusión: **no hay un lenguaje "de facturación"**. El líder del mercado está escrito en un lenguaje dinámico al que le agregaron tipos. Lo que todos tienen en común es el modelo: precio versionado, factura inmutable, notas de crédito, idempotencia y reloj de prueba.

### Qué aporta cada uno, de verdad

| Tema | Java | TypeScript (stack de Tribu: NestJS + Drizzle + Postgres) |
|---|---|---|
| Aritmética exacta | `BigDecimal` nativo con `RoundingMode` | `bigint` nativo en centavos. Falta la división redondeada: se escribe una vez en `Money` (diez líneas) y se prueba con propiedades. `dinero.js` v2 tiene variante `bigint`, pero su estado estable es dudoso *(sin verificar)*: no conviene depender de él |
| Riesgo de `float` accidental | Bajo: `double` hay que pedirlo | **Real**: cualquier `number` compila. Se mitiga con un tipo marcado `Cents` (no asignable desde `number`), una regla de lint que prohíbe `number` en el módulo `billing/domain`, y Drizzle con `bigint({ mode: 'bigint' })` (el modo por defecto devuelve `number`) |
| Serialización | Jackson maneja `BigDecimal` | `JSON.stringify` **falla** con `bigint`: los DTO llevan montos como string decimal (`"335702.40"`) o centavos en string, validados con zod |
| Fechas | `java.time` maduro | **Temporal** viene activado por defecto en Node.js 26 (mayo 2026, LTS desde octubre 2026) *(verificado)*. Usar `Temporal.PlainDate` y `ZonedDateTime` en vez de `Date` |
| Transacciones y bloqueos | JPA/Spring, `@Transactional`, locks | Drizzle `db.transaction`, `SELECT … FOR UPDATE`, índices únicos. Es SQL de Postgres en los dos casos: la garantía la da la base, no el lenguaje |
| Tests de propiedades | jqwik | fast-check (equivalente) |
| Mutation testing | PIT | Stryker |
| Ecosistema de facturación | Kill Bill, SDK Java de varias pasarelas | SDK oficiales de Stripe, Paddle y Mercado Pago en Node; AfipSDK tiene guía para Node *(verificado)* |

### Conclusión

**Quedarse en TypeScript, dentro del monolito modular.** Los argumentos:

1. **La evidencia propia**: el motor del otro proyecto está en Java con `BigDecimal`, y aun así sus cinco riesgos más graves (seis caminos de emisión, setters públicos, configuración editada en el lugar, `if` repartidos, cuotas que nacían vencidas) fueron de **modelo**. Ninguno lo habría evitado el lenguaje.
2. **Un servicio separado en Java crea problemas nuevos**: la suscripción y los *entitlements* (Fase 8.1) tienen que cambiar juntos; separarlos agrega mensajería entre procesos, consistencia eventual en el paywall y un segundo stack para un equipo chico. La arquitectura ya prevé el outbox para lo durable.
3. **Lo que Java da gratis, en TypeScript se paga una sola vez**: un VO `Money` estricto, una regla de lint y la configuración de Drizzle. Es un costo acotado y verificable en CI.
4. **El riesgo real de TypeScript** es el `number` accidental y el `Date` con zona implícita. Se cierran con tipos marcados, lint y tests de propiedades; si esas puertas no se ponen, sí sería un riesgo.

**Cuándo sí convendría otro servicio**: si Tribu tuviera que alojar un motor open source (Kill Bill en Java o Lago en Ruby). No lo recomiendo: el costo de operarlo es mayor que el de un motor propio acotado a lo que Tribu vende (licencias por asiento, sin uso medido).

---

## Arquitectura recomendada

### Qué se compra y qué se construye

| Pieza | Decisión | Por qué |
|---|---|---|
| Motor para **USD / internacional** | **Delegar** en un proveedor que ya sea motor completo: Paddle (*merchant of record*) o Stripe Billing vía entidad en el exterior (pregunta 2) | Prorrateo, cupones, impuestos extranjeros y dunning resueltos y probados. El MoR además se hace cargo de los impuestos del cliente final en cada país |
| Motor para **ARS** (Mercado Pago + transferencia Net-30) | **Construir** un motor mínimo | No hay producto que combine Mercado Pago, transferencia y ARCA |
| Cobro en ARS | Mercado Pago como **ejecutor**: el motor propio decide cuánto y cuándo; Mercado Pago cobra | El *preapproval* no sabe de prorrateos ni cupones (C-3) |
| Comprobante fiscal | **Comprar** la integración (AfipSDK u otro) detrás de `InvoiceIssuer` | ARCA cambia el manual seguido; certificados y tickets son operación pura |
| Catálogo, grilla, promociones de features | **Propio** (Fase 8.1, ya diseñado) | Es producto, no cobro |

### Puertos

```mermaid
flowchart LR
  UC[Use cases de billing<br/>QuoteCheckout, StartCheckout,<br/>ChangePlan, RequestRefund] --> BE{{BillingEngine}}
  BE --> IH[InHouseBillingEngine<br/>ARS: MP + transferencia]
  BE --> EXT[PaddleBillingEngine o<br/>StripeBillingEngine<br/>USD]
  IH --> PG{{PaymentGateway}}
  PG --> MP[MercadoPagoPaymentGateway]
  PG --> BT[BankTransferGateway<br/>Net-30, conciliación manual]
  IH -->|InvoicePaid vía outbox| II{{InvoiceIssuer}}
  EXT -->|pago al MoR vía outbox| II
  II --> AF[AfipSdkInvoiceIssuer]
  II --> FK[FakeInvoiceIssuer]
  BE -->|SubscriptionChanged| ENT[EntitlementPolicy<br/>Fase 8.1]
  CLK{{Clock}} --> IH
```

| Puerto | Responsabilidad | Adapters |
|---|---|---|
| `BillingEngine` | Cotizar, crear y cambiar suscripciones, renovar, cancelar, reembolsar. Emite eventos de dominio (`SubscriptionActivated`, `InvoicePaid`, `SubscriptionPastDue`…) | `InHouseBillingEngine`, `PaddleBillingEngine` o `StripeBillingEngine`, `FakeBillingEngine` |
| `PaymentGateway` | Solo **mover plata**: crear checkout o guardar medio de pago, cobrar un monto con clave de idempotencia, reembolsar, parsear webhooks | `MercadoPagoPaymentGateway`, `BankTransferGateway`, `FakePaymentGateway` |
| `InvoiceIssuer` | Autorizar comprobantes y notas de crédito fiscales | `AfipSdkInvoiceIssuer`, `FakeInvoiceIssuer` |
| `Clock` | Hora actual inyectable | `SystemClock`, `FakeClock` |

El resto del sistema **solo ve la proyección local** `subscription` (estado, plan, licencias, `gridVersionId`, fin del período). Cuando el motor es externo, esa proyección se actualiza por webhook vía outbox. Así `EntitlementPolicy` no sabe qué motor hay detrás.

**Riesgo del enfoque híbrido**: dos motores con reglas que tienen que coincidir (prorrateo, cupones, dunning). Mitigación: la **misma suite de contrato** `billingEngineContract` corre contra los dos (con *test clocks* del proveedor y con `FakeClock` en el propio), y las reglas que no se puedan igualar se documentan como diferencias aceptadas en el registro de decisiones.

### Cómo cobra el motor propio con Mercado Pago

Dos caminos; hay que decidirlo con un spike en sandbox (pregunta 4):

- **A. Preapproval "sin plan" con monto actualizable**: Mercado Pago cobra solo cada mes o año; el motor actualiza `transaction_amount` antes de cada renovación y cobra los prorrateos como pagos sueltos. Ventaja: Mercado Pago gestiona reintentos y actualización de tarjetas. Riesgo: dos relojes (el de Mercado Pago y el nuestro) que pueden desalinearse.
- **B. Tarjeta guardada + cobro iniciado por el motor**: el motor dispara cada cobro con su propio job y clave de idempotencia. Ventaja: un solo reloj, el nuestro. Riesgo: que Mercado Pago permita cobros recurrentes sin el cliente presente con la tarjeta guardada **sin verificar**.

---

## Estrategia de tests

| Capa | Qué | Herramienta | Criterio de hecho |
|---|---|---|---|
| VO | `Money` (suma conmutativa y asociativa en la misma moneda; monedas distintas siempre error; `divideRounded` HALF_UP; nunca negativo donde no corresponde), `Percentage`, `BillingPeriod` (ancla 29/30/31, años bisiestos) | fast-check, ≥ 1000 casos, semilla fija en CI | Una propiedad por invariante |
| Cálculo | `InvoiceComposer` con los dos ejemplos de esta nota como casos literales; propiedad: total = Σ líneas redondeadas; total ≥ 0; prorrateo crédito + débito ≈ neto ± 1 centavo | Vitest + fast-check | Cada orden de descuentos probado |
| Máquinas de estado | Suscripción, factura y comprobante fiscal: tabla **estado × evento** completa, válidas e inválidas | Test parametrizado con tabla esperada literal | Cada inválida lanza 409 y no cambia nada |
| Tiempo | Harness: `FakeClock` avanza **día por día** durante 2–3 años, corre los jobs reales (renovación, dunning, expiración, conciliación) y chequea invariantes por SQL después de cada paso | Vitest + Testcontainers (Postgres real) | Escenarios mínimos: mensual que paga siempre; anual con reembolso a los 10 días; sube de plan el 11 de un mes de 31 días; ancla 31-ene; tarjeta rechazada y recuperada al día 5; rechazada y expirada al día 8; Net-30 pagada al día 29 y al día 31; cambio de precio el día de la renovación; baja programada que aplica al renovar |
| Invariantes | Ninguna factura sin documento que la cubra; a lo sumo una factura no anulada por `chargeKey`; ninguna suscripción `ACTIVE` con período vencido; toda factura `PAID` de ARS tiene comprobante fiscal `AUTHORIZED` o `PENDING` con menos de N horas; monedas coherentes | Un `BillingInvariantChecker` por SQL (no por las entidades, para no heredar sus errores) | Corre después de cada paso temporal |
| Concurrencia | El mismo webhook tres veces en paralelo; el job de renovación y un cambio de plan simultáneos; dos pestañas pagando el mismo checkout | Promesas en paralelo contra Postgres real | Una sola fila resultante, el perdedor recibe 409, nunca 500; se prueba también sin la validación de aplicación para demostrar que el índice único es la última barrera |
| Contrato | `paymentGatewayContract` y `billingEngineContract` contra el fake en cada PR y contra los sandboxes de noche. Para Stripe o Paddle, con *test clocks* si los hay (Stripe sí *(verificado)*; Paddle **sin verificar**) | Vitest | Mismos casos para todos los adapters |
| Fiscal | `invoiceIssuerContract` contra homologación de ARCA: A, B, C según condición, E con tipo de cambio, nota de crédito de cada tipo, reintento por caída | Job nocturno | CAE obtenido en cada tipo |
| Zona horaria | Toda la suite temporal corre dos veces: `TZ=America/Argentina/Buenos_Aires` y `TZ=UTC` | CI | Mismos resultados |
| Mutación | Módulo `billing/domain` | Stryker | Umbral a fijar (en el otro proyecto se pidió ≥ 90 % en VO) |

Cada test nombra la decisión que verifica (`D-001 …`), y un test de CI falla si una decisión vigente no tiene test (L-5).

---

## Impacto sobre la spec actual de la Fase 8

| # | Qué hay hoy | Qué cambia o falta |
|---|---|---|
| I-1 | P-9: Stripe fuera de Argentina | **Bloqueante**: Stripe no abre cuentas a empresas argentinas. Hay que elegir entre entidad en el exterior, MoR (Paddle) o pasarela cross-border (pregunta 2). F8-17 y F8-24 dependen de esto |
| I-2 | Puerto único `PaymentGateway` con `createCheckout`, `refund`, `cancelRecurring` | Separar en `BillingEngine` (suscripción y factura), `PaymentGateway` (mover plata) e `InvoiceIssuer` (fiscal). `cancelRecurring` deja de tener sentido si el motor propio es el que dispara los cobros |
| I-3 | Tabla `invoice` con `number`, `totalCents`, `blobKey` | Falta: estado, líneas (`invoiceLine`), subtotal, descuentos, impuestos por alícuota, período, `chargeKey` único, copia de los datos fiscales, moneda por línea, y la tabla `fiscalDocument` (tipo, punto de venta, número, CAE, vencimiento del CAE). Tablas nuevas: `creditNote`, `customerBalance`, `paymentAttempt`, `pendingChange` |
| I-4 | `promoCode` con `percentOff`/`amountOffCents` | Separar `coupon` (regla, duración `ONCE`/`REPEATING`/`FOREVER`) de `promotionCode` (lo que tipea el cliente, con restricciones). Aclarar la frontera con las **promociones de features** de la Fase 8.1: una da features gratis, la otra baja el precio. Hoy los dos se llaman "promoción" |
| I-5 | Estados `ACTIVE`, `PAST_DUE`, `EXPIRED`, `REFUNDED` | Agregar `INCOMPLETE` (checkout pendiente) y el estado de la factura (`DRAFT`, `OPEN`, `PAID`, `VOID`, `UNCOLLECTIBLE`). Definir reintentos concretos del dunning (qué días) |
| I-6 | Cambio de plan prorrateado (P-23, F8-48) | Falta fijar granularidad (días o segundos), zona horaria, redondeo y si el crédito excedente va a saldo a favor. Falta el **prorrateo por compra de licencias** a mitad de período (F8-26 solo dice "opción de comprar más") |
| I-7 | Checkout: razón social, CUIT, dirección | Falta **condición frente al IVA** del receptor (obligatoria para el CAE). Falta definir si los precios en ARS se muestran con IVA incluido para consumidor final (la spec dice "impuestos aparte") |
| I-8 | `annualDiscountPercent` ~20 % | Recomendado: precio anual como fila propia de `planPrice`, no derivado, para que lo publicado y lo cobrado coincidan sin redondeos |
| I-9 | F8-11: descuento por volumen sobre precio × meses | Definir el **orden de cálculo** completo (lista → volumen → cupones → impuestos) como decisión registrada, y el redondeo HALF_UP por línea |
| I-10 | Reembolso (F8-33) | Un reembolso emite **nota de crédito comercial y fiscal**, además de la devolución por el adapter. Hoy solo cambia el estado a `REFUNDED` |
| I-11 | Transferencia Net-30 (P-26) | Falta: quién y cómo concilia el pago, cuándo se emite el comprobante fiscal (al facturar, porque la empresa lo necesita para pagar), y qué pasa si paga de menos |
| I-12 | Tests: FakeClock en dos criterios (F8-27, F8-55) | Reemplazar por el **harness temporal** con invariantes, más la suite de concurrencia y el contrato de `BillingEngine` |
| I-13 | No hay registro de decisiones de cobro | Crear `docs/billing/decision-registry.md` en el repo de Tribu desde la primera PR de billing (L-5) |
| I-14 | Renovación al precio vigente (F8-32) | Con precios en ARS que se actualizan por tabla, conviene **avisar el nuevo monto antes de renovar** (por ejemplo 7 días antes). Si es obligación legal para consumidor final, **sin verificar** |

---

## Preguntas para Gabriel

| # | Pregunta | Opciones | Recomendación |
|---|---|---|---|
| Q-1 | ¿Cuál va a ser la condición fiscal de Tribu? | (a) Monotributo: factura C en el país y E al exterior, sin IVA. (b) Sociedad (SAS o SRL) responsable inscripta: A, B y E, con IVA 21 % | **(b)** si se apunta a empresas e instituciones: una empresa responsable inscripta necesita factura A para computar el IVA. Confirmarlo con el contador |
| Q-2 | ¿Cómo se cobra fuera de Argentina, si Stripe no abre cuentas argentinas? | (a) Paddle como *merchant of record* (5 % + USD 0,50; se encarga de los impuestos extranjeros). (b) LLC en EEUU con Stripe Atlas + Stripe Billing (más barato por transacción, pero hay otra entidad, otra contabilidad e impuestos en EEUU). (c) dLocal o Rebill con motor propio también en USD | **(a) Paddle** para empezar: menos frentes legales y fiscales; se cambia de adapter si el volumen justifica (b). Antes, confirmar con Paddle que paga a un vendedor con base en Argentina |
| Q-3 | ¿Motor híbrido o uno propio para todo? | (a) Híbrido: propio para ARS, el del proveedor para USD. (b) Propio para todo, el proveedor solo cobra | **(a)**, porque con un MoR el motor del proveedor es obligatorio (él es el vendedor) |
| Q-4 | ¿Cómo cobra el motor propio con Mercado Pago? | (a) Preapproval "sin plan" con monto actualizable. (b) Tarjeta guardada + cobro disparado por el motor | **Spike de 1–2 días en sandbox** y decidir por (b) si Mercado Pago lo permite; si no, (a) |
| Q-5 | ¿Quién emite el comprobante fiscal? | (a) AfipSDK. (b) Integración directa con WSAA y `wsfev1`/`wsfexv1`. (c) El sistema de facturación que use el contador (Xubio, Colppy…) | **(a)** detrás de `InvoiceIssuer`; confirmar que cubre factura E. Si el contador ya usa (c) y tiene API, evaluarlo primero |
| Q-6 | ¿Cuándo se emite el comprobante fiscal? | (a) Al cobrar (tarjeta) y al facturar (transferencia Net-30). (b) Siempre al facturar. (c) Siempre al cobrar | **(a)**: con tarjeta no hay que anular comprobantes de cobros rechazados; en Net-30 la empresa necesita la factura para pagar |
| Q-7 | ¿Los precios en ARS se muestran con IVA incluido? | (a) IVA incluido para todos. (b) "Más impuestos" para todos (como dice la spec). (c) Incluido para consumidor final, aparte para empresas | **(c)**, validando con el contador si mostrar "más IVA" a consumidor final está permitido |
| Q-8 | ¿Redondeo? | (a) HALF_UP por línea, total = suma de líneas (igual que el otro proyecto). (b) HALF_EVEN | **(a)**, por consistencia con lo ya decidido y con cómo lee un contador una factura |
| Q-9 | ¿Granularidad del prorrateo? | (a) Por día, en hora argentina. (b) Al segundo (como Stripe) | **(a)**: es explicable en la factura ("21 de 31 días") y fácil de probar |
| Q-10 | ¿Qué días se reintenta un cobro fallido dentro de los 7 de gracia? | (a) Días 1, 3, 5 y 7. (b) Lo que haga el proveedor (reintentos de Mercado Pago o de Paddle). (c) Todos los días | **(a)** en el motor propio, con aviso por email en cada intento; el proveedor externo usa el suyo y se documenta la diferencia |
| Q-11 | ¿Registro de decisiones de cobro desde el día 1? | (a) Sí, en el repo, con test de cobertura en CI. (b) Solo en Obsidian | **(a)**, pero acotado a cobro: es lo que frenó las contradicciones en el otro proyecto |
| Q-12 | ¿Se agrega el estado `INCOMPLETE` y el prorrateo por licencias extra a la spec de la Fase 8? | (a) Sí, ahora. (b) Después del MVP | **(a)**: ambos cambian el schema de la migración `0008_billing` |

---

## Fuentes

Consultadas el 27-nov-2026.

**Proveedores de billing**
- Stripe Billing, precios: https://stripe.com/billing/pricing
- Stripe, países disponibles: https://stripe.com/global
- Stripe, monedas soportadas: https://docs.stripe.com/currencies
- Stripe, tipo de cambio entrante en Argentina (ARS de tarjetas no argentinas): https://support.stripe.com/questions/argentina-s-new-inbound-non-argentine-foreign-exchange-(fx)-rate-on-stripe
- Stripe, prorrateos: https://docs.stripe.com/billing/subscriptions/prorations
- Stripe, cupones y códigos promocionales: https://docs.stripe.com/billing/subscriptions/coupons
- Stripe, test clocks: https://docs.stripe.com/billing/testing/test-clocks y https://docs.stripe.com/billing/testing/test-clocks/api-advanced-usage
- Stripe completa la compra de Metronome: https://stripe.com/newsroom/news/stripe-completes-metronome-acquisition
- Stripe Managed Payments, términos (preview): https://stripe.com/nz/legal/managed-payments
- Lemon Squeezy y Managed Payments (secundaria): https://dodopayments.com/blogs/lemonsqueezy-review
- Paddle, precios: https://www.paddle.com/pricing
- Paddle, monedas: https://developer.paddle.com/concepts/sell/supported-currencies
- Paddle, países: https://developer.paddle.com/concepts/sell/supported-countries-locales y https://www.paddle.com/help/start/account-verification/which-countries-are-supported-by-paddle
- Chargebee, precios: https://www.chargebee.com/pricing/
- Chargebee, Mercado Pago vía dLocal: https://www.chargebee.com/docs/payments/2.0/payment-gateways-and-configuration/dlocal-mercado-pago
- Chargebee, stack (avisos de empleo, secundaria): https://www.hirist.tech/j/chargebee-senior-software-engineer-java-1616709
- Recurly, precios (secundarias): https://resources.rework.com/tools/billing-revenue/chargebee-vs-recurly y https://dodopayments.com/blogs/chargebee-vs-recurly/
- Recurly y Mercado Pago: https://docs.recurly.com/recurly-subscriptions/docs/mercadopago
- Lago: https://github.com/getlago/lago y https://doc.getlago.com/pricing
- Kill Bill: https://github.com/killbill/killbill
- Orb: https://www.withorb.com/pricing y https://sacra.com/c/orb
- Stripe, lenguajes: https://stripe.com/blog/sorbet-stripes-type-checker-for-ruby y https://newsletter.pragmaticengineer.com/p/stripe

**Mercado Pago**
- Suscripciones, resumen: https://www.mercadopago.com.ar/developers/es/docs/subscriptions/overview
- Actualizar suscripción (`PUT /preapproval/{id}`): https://www.mercadopago.com.ar/developers/es/reference/subscriptions/_preapproval_id/put
- Monto proporcional: https://mercadopago.com.ar/developers/en/docs/subscriptions/integration-customization/payment-methods/proportional-amount

**ARCA y factura electrónica**
- Web services de factura electrónica: https://www.arca.gob.ar/ws/documentacion/ws-factura-electronica.asp
- Manual WSFEv1 (RG 4291): https://www.afip.gob.ar/ws/documentacion/manuales/manual-desarrollador-ARCA-COMPG.pdf
- Comprobantes de exportación de servicios: https://arca.gob.ar/derechos-de-exportacion-de-servicios/comprobantes-y-facturacion/comprobantes.asp
- Factura E de servicios 2026 (secundaria): https://contablix.ar/blog/factura-e-exportacion-servicios-2026
- Factura E (secundaria): https://yo-facturo.com/factura-e-exportacion/
- Condición frente al IVA del receptor (secundaria): https://www.vatupdate.com/2026/09/09/argentina-makes-recipient-vat-status-mandatory-in-electronic-invoices/
- Automatizar facturación ARCA 2026 (secundaria): https://developargentina.com/blog/automatizar-facturacion-arca-2026-paso-paso
- AfipSDK, precios: https://afipsdk.com/pricing
- Colppy, factura E: https://intercom.help/Colppy/es/articles/9096779-configuracion-factura-de-exportacion-e
- RG 4240 (IVA a servicios digitales del exterior; no aplica a Tribu como vendedor argentino): https://www.arca.gob.ar/iva/servicios-digitales/reg-percepcion-4240.asp

**Lenguaje y plataforma**
- Node.js 26 con Temporal: https://nodejs.org/en/blog/release/v26.0.0 y https://infoq.com/news/2026/07/nodejs-26-temporal
- dinero.js releases: https://www.github.com/dinerojs/dinero.js/releases

**Otro proyecto (solo lectura)**
- [[Auditoría - Blindaje del motor de facturación]], [[Estrategia de pruebas - Motor de facturación v2]], [[Registro de decisiones de facturación]], [[Investigación - Pasarelas de pago por país]], [[Épica 20 - Factura electrónica AFIP]]

---

## Anexo — Pasarelas de cobro en Argentina (27-nov)

**Pregunta de Gabriel:** "¿por qué solo Mercado Pago? ¿hay otras plataformas que cobran menos comisión?". Respuesta corta: **sí hay más baratas en el papel** (Payway directo, Getnet, Mobbex), pero el precio no es lo único que importa: el motor propio necesita que la pasarela deje **cobrar una tarjeta guardada sin el cliente presente** (cobro *merchant initiated*, MIT), y ahí la lista se achica mucho.

Consultado el 27-nov-2026. Todas las comisiones son **+ IVA** salvo que diga otra cosa. Para un monotributista el IVA de la comisión **es costo** (no se computa como crédito fiscal); cuando Tribu pase a responsable inscripto, ese IVA pasa a ser crédito fiscal y el costo efectivo baja al número sin IVA. Las marcas *(sin verificar)* indican que el dato sale de una fuente secundaria o que no se pudo confirmar en la página oficial.

### Qué tiene que poder hacer la pasarela para este motor

1. **Guardar la tarjeta** (token) en el alta, con el cliente presente (primer cobro o validación con CVV).
2. **Cobrar ese token más adelante, por un monto que decide el motor**, disparado por un job nuestro, sin CVV ni cliente (MIT). Esto es lo que permite el camino B de "Cómo cobra el motor propio con Mercado Pago": un solo reloj, el nuestro.
3. Webhooks del resultado, clave de idempotencia o referencia única, reembolso por API y sandbox.

Si una pasarela solo ofrece "link de pago" o "QR", sirve para cobros sueltos (por ejemplo, regularizar una factura vencida), pero **no** como `PaymentGateway` del cobro recurrente.

### Tabla comparativa

| Pasarela | Crédito | Débito | Acreditación | Costo fijo / mensual | Cobro MIT disparado por el motor | Monotributo | API, sandbox, webhooks, reintentos | Medios |
|---|---|---|---|---|---|---|---|---|
| **Mercado Pago — Checkout API / Bricks** | Mismo % para todos los medios: **6,29 %** al instante, **4,39 %** a 10 días, **3,39 %** a 18 días, **1,49 %** a 35 días (CABA y otras; en PBA, Córdoba, Entre Ríos y Chubut 6,60 / 4,61 / 3,56 / 1,56 % *(sin verificar, secundaria)*) | Igual que crédito (la página no separa por medio) | Al instante, 10, 18 o 35 días corridos (lo elige el comercio) | No | **Tarjeta guardada de Checkout API: no**, la doc de Argentina exige volver a capturar el CVV en cada pago. **"Pagos automáticos" (Orders API): sí**, con `stored_credential.payment_initiator = merchant`, sin CVV en los cobros siguientes, `retries` de 1 a 5; pero la doc dice que es de uso interno y requiere **autorización previa del equipo comercial**, y solo menciona tarjeta de crédito | Sí (cuenta de MP; sin contrato) | La mejor documentada del mercado; sandbox con usuarios de prueba; webhooks; reintentos en Pagos automáticos y en suscripciones | Crédito, débito, dinero en cuenta, Rapipago/Pago Fácil (en suscripciones) |
| **Mercado Pago — Suscripciones (preapproval)** | **6,99 %** al instante, **4,49 %** a 10 días, **3,39 %** a 18 días, **1,49 %** a 35 días | Igual | Ídem | No | Indirecto: MP cobra solo según la frecuencia del plan; el motor solo puede **actualizar el monto** (`PUT /preapproval/{id}`) antes de la renovación (camino A, dos relojes) | Sí | Reintentos automáticos (la página no dice cuántos ni cada cuánto) | Crédito, débito, dinero en cuenta; 12 marcas de tarjeta |
| **Payway (Prisma, ex Decidir) — gateway e-commerce** | Arancel **máximo 3 %** e-commerce (Visa, Master, Cabal, Diners, Discover, UnionPay). Hay una fuente que suma **1 % por venta online** *(sin verificar)* | Arancel **máximo 2 %** e-commerce | Crédito: **8 días hábiles** para comercio micro/pequeño (10 o 18 para más grandes); débito: 1 día hábil | Tokens de débito automático: **USD 0,03 por token generado**; sin token, +0,066 % por cupón. Abono del gateway: no publicado *(sin verificar)* | **Sí en dos formas**: (a) API del gateway con token de pago (clave pública + privada; sandbox `developers.decidir.com`); el flag exacto de MIT no lo pude confirmar en la doc oficial *(sin verificar)*. (b) **Débito automático con tarjeta**: presentación mensual de archivos TXT en PrismaNet (batch, no API) | Sí, pero requiere **alta de comercio con número de establecimiento por marca** (contrato, no autoservicio) | API REST + SDKs; portal de developers con APIs de tokens (Token Requestor) y notificaciones; reintentos: los maneja el comercio. Un proveedor reportó rechazos masivos de recurrentes en 2023-24 *(secundaria)* | Crédito, débito, prepagas, transferencias (PCT) |
| **Getnet (Santander)** | **Hasta 2 %** estándar (8 días hábiles), hasta 6,75 % a 24 h, hasta 7,28 % instantáneo (solo cuenta Santander) | **Hasta 1 %** (1 día hábil); hasta 1,53 % instantáneo | Ver columnas | No publicado para online (las terminales GetPOS tienen abono) | **No documentado para Argentina**: la página de comisiones no menciona tokenización ni débito automático; la API de "Get Checkout" existe pero no encontré cobro con tarjeta guardada *(sin verificar)* | Sí (alta como comercio) | API vía infraestructura Geopagos *(secundaria)* | Crédito, débito, QR |
| **Mobbex** (plan Essential) | 2,6 % (checkout normal) | 1,9 % (checkout normal) | La página de planes no lo publica ("depende de la procesadora" *(secundaria)*) | No publicado; plan Enterprise con mínimo de $70 M/mes | **Sí, y es el que mejor encaja**: suscripción de tipo **manual** + `POST /p/subscriptions/{id}/subscriber/{sid}/execution` con `total` (monto variable) y `reference` única; programación a futuro y ejecución masiva. **Pero cada ejecución de suscripción paga la tasa de suscripciones: 3,9 %** | No dice requisitos | Docs públicas (mobbex.dev), SDK Node; **el sandbox usa las credenciales productivas**; webhooks `subscription:execution`, `…:suspended`; reintento automático (se desactiva con `no_retry`) y reintento manual por API | Tarjetas tokenizadas (varias por suscriptor), **DEBIN recurrente** (CBU/CVU) |
| **Rebill** (orquestador LatAm) | **3,79 % + USD 0,20** (IVA incluido) | **2,57 % + USD 0,20** (24 h hábiles) | **Fondos disponibles a 15 días**; retiro a banco USD 15 (gratis desde USD 10.000) | Reembolso USD 2, contracargo USD 15. Un mínimo de USD 500/mes para cuentas chicas aparece solo en un agregador *(sin verificar)* | Sí: es un motor de suscripciones completo; duplica el motor propio | Sin dato | Bueno (orientado a SaaS), pero es un **motor**, no solo pasarela | Crédito, débito, Amex 5,13 %, QR transferencia 1,90 % |
| **Ualá Bis** | **4,9 %** para todo medio (dato de Tiendanube, feb-2026); otras notas dicen 4,4 % crédito / 2,9 % débito *(sin verificar)* | Ídem | Al instante | No | **No**: la API "Cobros Online v2" crea órdenes con link de checkout; no hay tarjeta guardada ni recurrencia | Sí | API con entorno *stage*, webhooks, reembolsos, SDK Node/PHP | Visa, Master, Cabal, Amex, Naranja |
| **Naranja X** | Link: tarifa no publicada; QR crédito 4,5 % *(secundaria)* | QR 1,2 % *(secundaria)* | En el día, 2, 14 o 60 días | No | **No vía API**: el "débito automático" que ofrecen es con tarjeta Naranja X, sin API pública de suscripciones | Sí | API y plugins mencionados, sin doc pública de recurrencia | QR, link, terminal |
| **MODO** | 2,8 % a 8 días / 8,6 % a 1 día (las comisiones son las de Payway) *(dato de Tiendanube, fecha desconocida)* | 1,8 % (1 día) | Ver columnas | No | **No**: no hay producto público de cobro recurrente; el propio MODO dijo que no hace pagos recurrentes autónomos | Sí | Checkout y QR | Billetera bancaria, QR, tarjetas |
| **dLocal** | No publica tarifas (venta consultiva) | Ídem | — | — | Sí técnicamente ("Recurring: Yes" en todas las tarjetas AR, token permanente) | Pensado para **comercios globales** que cobran en LatAm; no encontré que tome comercios argentinos chicos *(sin verificar)* | Muy buena API | Tarjetas, transferencia, Rapipago, Pago Fácil, QR, MODO |
| **Débito en CBU — Pagos360** | — | — | No publicado | No publica tarifas; un directorio dice 3,75 % *(sin verificar)* | **Sí**: API de adhesiones y de solicitudes de débito en CBU (crear, consultar, cancelar) | Sin dato | API documentada; webhooks y sandbox no descriptos en la página | CBU (y tarjeta) |
| **DEBIN recurrente** (vía Mobbex u otro PSP / banco) | — | — | Inmediato (transferencia) | Interbancario: hasta 0,3 % con tope de $4,50 *(secundaria, posiblemente desactualizado)*; el PSP suma su margen | **Sí**: el cliente autoriza solo la primera vez desde el home banking (Com. "A" 7841) y después el comercio debita | — | Depende del PSP (Mobbex lo integra en suscripciones) | Cuenta bancaria o CVU |

### Costo total por cobro (ejemplo)

Para comparar en serio hay que mirar **comisión + IVA (costo para monotributista) + plazo**. Sobre una suscripción de **$20.000**:

| Opción | Comisión + IVA | Costo por cobro | Cobrás en |
|---|---|---|---|
| MP Checkout / Suscripciones a 35 días | 1,49 % + 21 % = **1,80 %** | $361 | 35 días corridos |
| MP a 18 días | 3,39 % + 21 % = **4,10 %** | $820 | 18 días corridos |
| MP Suscripciones al instante | 6,99 % + 21 % = **8,46 %** | $1.692 | Al instante |
| Payway e-commerce crédito (techo) | 3 % + 21 % = **3,63 %** (+1 % online si aplica *(sin verificar)*: 4,84 %) | $726 – $968 | 8 días hábiles |
| Payway e-commerce débito (techo) | 2 % + 21 % = **2,42 %** | $484 | 1 día hábil |
| Mobbex suscripciones | 3,9 % + 21 % = **4,72 %** | $944 | No publicado |
| Rebill crédito | 3,79 % (IVA incluido) + USD 0,20 | $758 + USD 0,20 | 15 días |

Lectura: **Mercado Pago no es caro si se acepta esperar el dinero**. A 35 días es lo más barato publicado de toda la lista; a 18 días queda en la misma zona que Payway y Mobbex. Lo caro de Mercado Pago es el cobro **al instante**, que es lo que suele citarse. El plazo se elige en la cuenta, así que es una decisión de caja, no técnica. El fijo de USD 0,20 de Rebill pesa mucho en tickets chicos en pesos.

### Retenciones impositivas que aplican las pasarelas

- **Ganancias**: desde el 1-sep-2024 no se retiene Ganancias sobre cobros electrónicos (RG 5554/2024 derogó RG 4622/2019 y anteriores) *(fuente secundaria: Contablix)*.
- **IVA**: un monotributista **dentro de parámetros** y con la condición fiscal informada en la cuenta no sufre percepción ni retención de IVA; un responsable inscripto puede sufrir una percepción del 1 % computable como pago a cuenta *(secundaria)*. Si la condición fiscal no está cargada en la plataforma, aparecen retenciones de 10,5 % IVA y 2 % Ganancias en notas de prensa *(secundaria, régimen viejo)*. **Acción concreta:** cargar el CUIT y la condición de monotributista en cada pasarela desde el día uno.
- **Ingresos Brutos**: es lo que más pega. **SIRTAC** retiene sobre liquidaciones de tarjetas y **SIRCUPA** sobre acreditaciones en cuentas de pago (billeteras como Mercado Pago); la alícuota depende del padrón de cada provincia. El monotributista solo la recupera si está **inscripto en IIBB** en la jurisdicción (o en el régimen simplificado que corresponda); si no, es costo puro *(secundaria)*. Esto aplica igual a Mercado Pago, Payway o Getnet: **no es un diferencial entre pasarelas**, pero sí hay que modelarlo en la conciliación (el neto acreditado ≠ monto cobrado − comisión).

### Recomendación

1. **Primera: Mercado Pago**, por tres razones: arranca en el día con cuenta de monotributista y sin contrato; es la que más medios cubre (dinero en cuenta incluido, que tiene la menor tasa de rechazo en la práctica *(sin verificar)*); y **a 18 o 35 días su costo es igual o menor que el de las alternativas**. Elegir el plazo de acreditación según la caja: 35 días (1,80 % con IVA) si se puede esperar, 18 días (4,10 %) como punto medio. Técnicamente:
   - **Pedir ya al equipo comercial el acceso a "Pagos automáticos"** (Orders API con `stored_credential`, MIT sin CVV, `retries`). Es lo que habilita el camino B (un solo reloj). Es la pregunta 4 del spike, ahora con nombre concreto.
   - Mientras no esté aprobado, usar el **camino A** (preapproval sin plan con monto actualizable) detrás del mismo `PaymentGateway`.
2. **Segunda detrás del mismo puerto: Mobbex.** No es la más barata (4,72 % con IVA en suscripciones), pero es la **única alternativa con autoservicio y documentación pública que expone exactamente lo que el motor necesita**: suscripción "manual", `POST …/execution` con monto variable y referencia única, webhooks de ejecución, y además **DEBIN recurrente** (débito de cuenta bancaria), que sirve de medio alternativo cuando la tarjeta rebota. Sirve como plan B si Mercado Pago no aprueba Pagos automáticos o si hay que repartir riesgo de cuenta.
3. **A evaluar cuando Tribu sea responsable inscripto y tenga volumen: Payway directo (gateway ex Decidir).** Tiene los aranceles más bajos de la tabla (techo 3 % crédito y 2 % débito online, regulados por el BCRA) y el IVA de la comisión pasa a ser crédito fiscal. Pero exige contrato y números de establecimiento por marca, no publica el costo del gateway, y la recurrencia por API (flag MIT) no la pude confirmar en la doc oficial. Vale una reunión comercial cuando el volumen mensual lo justifique.
4. **Descartadas para el cobro recurrente**: Ualá Bis, Naranja X y MODO (no tienen cobro con tarjeta guardada por API; sirven, como mucho, para links de pago de facturas vencidas), Getnet (sin recurrencia documentada en Argentina), Rebill (es un motor de suscripciones completo: duplicaría el motor propio y cobra en USD con fijo por transacción), dLocal (orientado a comercios globales, venta consultiva).

**Por qué el puerto `PaymentGateway` alcanza:** las tres candidatas (MP Pagos automáticos, Mobbex manual, Payway con token) tienen el mismo contrato de fondo: *guardar medio → cobrar monto X con referencia única → webhook con resultado → reembolsar*. Lo que cambia por adapter: cómo se guarda el medio (Card Form de MP, checkout de Mobbex, token de Payway), si la ejecución es síncrona (MP `automatic`) o asíncrona (Mobbex siempre por webhook, MP `automatic_async`), y quién reintenta. **Decisión de diseño sugerida:** que el puerto exponga `chargeStoredMethod(amount, idempotencyKey)` y el **resultado siempre por evento** (aunque el adapter tenga respuesta síncrona), y que los reintentos los decida el motor (dunning propio) apagando los del proveedor donde se pueda (`no_retry` en Mobbex; sin `retries` en MP).

### Riesgos

- **MP Pagos automáticos puede no aprobarse** para una cuenta chica: la doc es "de uso interno" y requiere aprobación comercial. Mitigación: camino A como fallback y Mobbex como segunda.
- **Concentración en una sola cuenta de MP**: un bloqueo de cuenta o una retención de fondos frena toda la facturación. Mitigación: segundo adapter productivo (Mobbex) aunque cobre poco.
- **Migrar tarjetas entre pasarelas no es posible**: los tokens son de cada proveedor. Cambiar de pasarela obliga a que cada cliente vuelva a cargar su tarjeta. Por eso conviene que el adapter guarde `gatewayId` por medio de pago desde el primer día.
- **Tarifas cambiantes y por provincia**: MP cambia la grilla varias veces por año y varía por domicilio fiscal. Mitigación: la comisión real se lee del webhook/liquidación, nunca se calcula con una tabla hardcodeada.
- **Sandbox de Mobbex con credenciales productivas**: más riesgo de cobrar de verdad en pruebas. Mitigación: tests de contrato contra un `FakePaymentGateway` y solo smoke manual contra Mobbex.
- **IIBB**: las retenciones pueden comerse varios puntos si Tribu no está inscripto en IIBB. Es tema del contador, pero afecta el precio de los planes.
- **Datos sin verificar**: el recargo de 1 % online de Payway, el abono del gateway de Payway, las tarifas de Ualá Bis por API, Naranja X por link y Pagos360. Antes de decidir la segunda pasarela, pedir cotización formal.

### Fuentes (anexo)

Consultadas el 27-nov-2026.

**Oficiales**
- Mercado Pago, Checkout (comisiones por plazo): https://www.mercadopago.com.ar/herramientas-para-vender/check-out
- Mercado Pago, Suscripciones (comisiones, medios, reintentos): https://www.mercadopago.com.ar/herramientas-para-vender/suscripciones
- Mercado Pago, suscripciones para developers: https://www.mercadopago.com.ar/developers/es/docs/subscriptions/overview
- Mercado Pago, tarjetas guardadas exigen CVV: https://www.mercadopago.com.ar/developers/es/docs/checkout-api-orders/payment-management/improve-payment-approval/saved-cards
- Mercado Pago, Pagos automáticos (MIT, aprobación comercial): https://www.mercadopago.com.ar/developers/es/docs/automatic-payments-orders/overview y https://www.mercadopago.com.ar/developers/es/docs/automatic-payments/introduction
- Mercado Pago, cobros con recurrencia programada (`stored_credential`, `retries`): https://www.mercadopago.com.ar/developers/es/docs/automatic-payments-orders/process-recurring-payments
- Payway, aranceles máximos y plazos: https://ayuda.payway.com.ar/cobros/plazos-acreditacion-y-comisiones
- Payway, débito automático y tokens: https://ayuda.payway.com.ar/cobros/medios-de-pago/debito-automatico
- Payway, portal de developers: https://developers.payway.com.ar/catalog
- Getnet, comisiones: https://www.getnet.net/ar/comisiones-por-ventas
- Mobbex, planes: https://www.mobbex.com/planes
- Mobbex, suscripciones: https://www.mobbex.com/suscripciones/
- Mobbex, ejecuciones por API: https://mobbex.dev/ejecuciones y https://mobbex.dev/primeros-pasos
- Rebill, precios: https://www.rebill.com/pricing
- dLocal, Argentina: https://docs.dlocal.com/docs/argentina
- Pagos360, API de débito automático en CBU: https://ayuda.pagos360.com/desarrolladores/API-debito-automatico
- Comafi, DEBIN recurrente: https://desarrolladores.apibanking.comafi.ar/docs/reference/debin/products/debin-recurrente.html

**Secundarias**
- Talo, pasarelas de pago en Argentina (actualizado 3-nov-2026): https://talo.com.ar/blogs/mejores-pasarelas-pago-argentina
- Tiendanube, costos de pasarelas (Ualá Bis, MODO): https://ayuda.tiendanube.com/es_ES/122919-informacion/que-costos-tener-en-cuenta-al-integrar-una-pasarela-de-pagos-con-mi-tiendanube
- Tiendanube, Ualá Bis: https://ayuda.tiendanube.com/es_AR/uala-bis/preguntas-frecuentes-sobre-uala-bis
- Point Web, comisiones de MP por provincia: https://pointweb.com.ar/herramientas/calculadora-mercado-pago/
- Payway/Decidir, SDK y URLs de sandbox: https://packagist.org/packages/payway-ar/php-sdk-venta-online y https://socket.dev/npm/package/@codespar/mcp-payway
- Debi, rechazos masivos por Payway: https://debi.pro/docs/blog/2024/5/9/rechazos-masivos-por-payway-argentina
- Ualá Bis API (índice de terceros): https://apis.io/apis/ual/ual-orders-api/
- MODO y pagos agénticos: https://www.iproup.com/finanzas/71779-modo-lanza-comercio-agentico-para-comprar-y-pagar-sin-salir-de-chatgpt
- Naranja X, comercios: https://www.naranjax.com/comercios
- Contablix, retenciones en e-commerce 2026: https://contablix.ar/blog/retenciones-percepciones-ecommerce-argentina-2026
- iKiwi, DEBIN (tasa de intercambio): https://ikiwi.net.ar/medios-de-pago/debin/comment-page-2/
