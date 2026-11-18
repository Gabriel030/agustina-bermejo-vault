---
proyecto: agustina-bermejo-app
tipo: investigación
estado: borrador
---

# Investigación — Pasarelas de pago por país

Investigación hecha el 3 de octubre de 2026 para decidir cómo cobrar los cursos online a alumnos extranjeros. Alimenta el paquete Q1 de [[Fase Q - Paquetes de calidad transversal]] (puerto `PaymentGatewayClient`, sección "Agregado a Q1 — cobro en USD").

**Cómo leer esta nota.** Todo lo que está marcado *(verificado)* salió de una fuente oficial o de un resumen de especialistas citado al final. Lo marcado *(a validar)* es inferencia mía o dato de una sola fuente secundaria, y hay que confirmarlo con la pasarela (por una llamada comercial) o con el contador antes de decidir. Las comisiones de dLocal, EBANX y Rebill **no son públicas**: se negocian por comercio, así que los números son orientativos.

---

## 1. Resumen ejecutivo

1. **Mercado Pago no sirve para cobrar fuera de Argentina.** Sus credenciales son por país y exigen cuenta del país y cuenta bancaria del país (docs de MP). Para Chile, México, Colombia, etc. haría falta una entidad local en cada uno. Se queda para Argentina en pesos.
2. **Stripe no abre cuentas a empresas argentinas** (Argentina no figura en su lista de países, [stripe.com/global](https://stripe.com/global)). La única vía es una LLC o C-Corp en EEUU (Stripe Atlas), que para un instituto argentino trae problemas fiscales y cambiarios serios (sección 5).
3. **Recomendación:** una pasarela *cross-border* latinoamericana, **dLocal** (cobra en moneda local con medios locales, liquida en USD a Argentina, sin entidad local), para Chile, México, Colombia, Perú y Uruguay; y para España/EEUU/resto del mundo un **Merchant of Record** (Paddle o Lemon Squeezy, o Stripe Managed Payments si llega a estar disponible para Argentina) o PayPal. Cada una detrás del puerto `PaymentGatewayClient`.
4. **Alternativa:** **Rebill** (startup argentina, hecha para suscripciones en educación, un solo contrato, liquidación en USD) en lugar de dLocal, si dLocal no acepta el volumen inicial del instituto.
5. **Lo más importante de lo cambiario:** el instituto es persona jurídica, por lo que tiene que **ingresar y liquidar en el mercado de cambios los dólares de la exportación en 20 días hábiles** (no aplica la excepción para personas humanas). Esto afecta la elección: la pasarela tiene que girar los fondos **directo a una cuenta bancaria del instituto** (a su CUIT), no a una entidad intermedia.

---

## 2. Países objetivo — ajuste de la lista

| País | Comentario |
|---|---|
| Argentina | Se mantiene Mercado Pago en ARS. Para USD, ver sección 3 (fila Argentina). |
| Chile | Mercado de referencia (Coderhouse). Webpay/Transbank solo para comercios con RUT y cuenta corriente chilena: no es accesible directo. Se llega por agregador. |
| Uruguay | Mercado chico. Se cubre casi gratis si ya se integra dLocal (cobertura incluida). |
| México | Mercado grande. Medios clave: tarjetas con MSI (meses sin intereses), OXXO, SPEI. Las pasarelas locales (Conekta) piden RFC. |
| Colombia | Mercado grande. PSE y tarjetas con cuotas. |
| Perú | Tarjetas y billeteras (Yape/Plin) *(a validar con dLocal)*. |
| España | **Sugiero postergarlo.** El curso online a consumidor español lleva IVA 21% salvo que cumpla los requisitos de exención educativa (hay que ser entidad autorizada del sistema educativo español, lo que no es el caso). Para un vendedor fuera de la UE, el IVA se declara por el régimen OSS no-Unión en un país de la UE. Un Merchant of Record lo absorbe. |
| Estados Unidos | **Sugiero postergarlo**, o cobrarlo solo por MoR/PayPal. dLocal Go lo acepta solo como "pagos internacionales" (tarjeta en USD), sin medios locales. Hay obligaciones de sales tax por estado (a validar si se supera el umbral económico). |
| Sumar | **Brasil** (el mayor mercado de la región, Pix y cuotas; pero idioma portugués, IOF ~3,5% en operaciones internacionales y liquidación a D+30 según Rebill). **Paraguay, Ecuador, Bolivia, Costa Rica, Panamá, Guatemala**: dLocal Go los cubre con la misma integración; sumarlos es un cambio de configuración, no de código. |

Orden sugerido de salida: Chile → Colombia → México → Uruguay → Perú → (resto de dLocal) → España/EEUU por MoR.

---

## 3. Tabla comparativa por país

Moneda local de cobro y medios típicos de cada país; la columna "Opción recomendada" es la que se propone para el instituto (empresa argentina sin entidad local). Los porcentajes son del orden de magnitud publicado, no una oferta.

| País | Moneda | Medios locales relevantes | Pasarelas locales (y por qué no) | Opción recomendada | Alternativa |
|---|---|---|---|---|---|
| **Argentina** (ARS y USD) | ARS / USD | Tarjetas con cuotas (~60% de las compras online), transferencia, Mercado Pago | **Mercado Pago** (hoy): solo ARS, no convierte monedas. Payway/Fiserv: informan cobro en USD con liquidación en cuenta en dólares sin conversión *(a validar que apliquen a e-commerce y a crédito, no solo a débito)* | ARS: seguir con **Mercado Pago**. USD: **dLocal** (Argentina cubierto, 3,49% tarjetas / 2,99% efectivo + IVA 21% sobre la comisión, según tarifario público de dLocal Go) o Payway/Fiserv en USD | Rebill; PayPal |
| **Chile** | CLP | Webpay (Transbank), Redcompra, transferencia (Khipu, Servipag), cuotas | Transbank, Flow, Khipu, Mercado Pago Chile: **piden RUT y cuenta corriente chilena** (Transbank; Flow suele pedirlo *a validar*) | **dLocal** | **Rebill** (Chile cubierto, con cuotas) o EBANX |
| **Uruguay** | UYU | Tarjetas locales, transferencia | Mercado Pago UY (requiere entidad local) | **dLocal** (cubierto) | EBANX (cubre Uruguay) |
| **México** | MXN | Tarjetas con MSI, OXXO (efectivo), SPEI (transferencia) | Conekta, Openpay, Stripe MX: **piden RFC mexicano**. Stripe MX exige entidad en México | **dLocal** (OXXO y SPEI incluidos) | **Rebill** (México cubierto, liquidación D+1 a D+3) o EBANX |
| **Colombia** | COP | PSE (transferencia), tarjetas con cuotas, Nequi, efectivo | PayU, Wompi, Mercado Pago CO: exigen entidad local *(a validar caso por caso)* | **dLocal** | **Rebill** o EBANX |
| **Perú** | PEN | Tarjetas, Yape/Plin, PagoEfectivo | Niubiz, Culqi: exigen RUC peruano *(a validar)* | **dLocal** (Perú cubierto) | EBANX (cubre Perú) |
| **España** | EUR | Tarjetas, Bizum, SEPA | Stripe/Redsys: exigen entidad o cuenta de la UE. dLocal Go **no** recibe de Europa | **Merchant of Record** (Paddle/Lemon Squeezy) que cobra y declara el IVA | PayPal (4–5,5% + retiro USD 10 + IVA, fuente secundaria) |
| **Estados Unidos** | USD | Tarjetas, wallets | Stripe: exige entidad en EEUU | **Merchant of Record** (como España) o dLocal Go "pagos internacionales" | PayPal |

### Detalle por pasarela

| Pasarela | Acepta comercio argentino sin entidad local | Países que cubre para nosotros | Liquidación | Comisión (orden de magnitud) | Suscripciones / cuotas | API y webhooks |
|---|---|---|---|---|---|---|
| **dLocal** (pay-ins; dLocal Go es la versión *self-service*) | **Sí**: opera cross-border sin entidad local por país. Comercios con base en la mayoría de los países de Latam pueden vender (con las restricciones de EEUU, Canadá y otros que lista su help center) | AR, CL, UY, MX, CO, PE, BO, BR, EC, PY, CR, GT, PA y otros. **No** Europa. EEUU solo internacional | USD, EUR, GBP, stablecoins o "monedas locales seleccionadas"; el help center de dLocal Go dice que el dinero se retira en **la moneda del país donde está la empresa** (ARS en nuestro caso: choca con el requisito de poder recibir USD, ver preguntas). Plazos T+2 a T+14 según país. Sin cargo por liquidación mayor a USD 10 | Publicado para AR: tarjetas 3,49%, efectivo 2,99%, wallets 1,99% + IVA sobre la comisión. dLocal Go: ~2,99%. Pay-ins enterprise: a medida, típico 3–5% más spread de FX. USD 1 por reembolso, USD 5 por contracargo | Sí: guarda tarjeta (card-on-file) y cobra después con el `card_id`; "enrollment" para pagos recurrentes sin redirección; soporta tipo de credencial almacenada `INSTALLMENTS` | API REST única. Cada llamada se firma con HMAC-SHA256 (headers `X-Login`, `X-Date`, `Authorization`). Webhooks asíncronos con estados PENDING, PAID, REJECTED, VERIFIED, ACTIVE. Sandbox con webhooks simulados. Hay SDK Java según la documentación |
| **Rebill** | **Sí**: modelo cross-border, "sin estructuras legales en cada país", integración en 1 a 4 semanas | AR, BR, CL, CO, MX, EEUU (Perú y Uruguay no figuran en lo que leí) | USD u otra moneda a elección. Plazos que publica: México D+1 a D+3, Argentina D+2 a D+5, Brasil D+30 a D+33. Spread de FX entre 1% y 3,5% | Sin tarifa pública | **Es su foco**: suscripciones y cobros recurrentes para SaaS y EdTech, con reintentos inteligentes (dice recuperar ~52% de los rechazos) y cuotas en AR, BR, MX, CO y CL | API propia; documentación en docs.rebill.com *(no la revisé a fondo)* |
| **EBANX** | **Sí**, pero con cláusula: sus términos exigen que procese **al menos 80% del volumen** del comercio en los territorios que cubre, y que los servicios se vendan desde fuera del territorio | AR, BO, BR, CL, CO, EC, MX, PE, UY | Convierte a USD y transfiere a la entidad internacional del comercio | A medida, ~3,3–4% según guías de terceros | Sí, con tarjetas tokenizadas *(a validar)* | API REST con webhooks y sandbox |
| **Stripe** | **No** abre cuentas en Argentina; solo vía entidad en EEUU (Atlas) o en otro país soportado | Con entidad EEUU: tarjetas globales. Con entidad en México/España: local | USD a cuenta bancaria de EEUU | 2,9% + USD 0,30 (EEUU). Tarjetas locales cobradas en USD desde EEUU: aceptación baja (una guía de Latam la estima en ~60% para suscripciones B2C) | Muy buenas (Billing) | La mejor API y SDK Java del mercado |
| **Stripe Managed Payments** (MoR) | A confirmar: hoy en lista de espera, "35+ países de comercios" | Global | Pago a cuenta del vendedor | No publicada | Sí | Stripe |
| **Paddle / Lemon Squeezy** (MoR) | **Sí**: pagan a cuentas de Argentina. Lemon Squeezy: transferencia bancaria o PayPal, dos veces por mes | Cobran a consumidores de >135 países con tarjetas y PayPal; **sin medios locales latinoamericanos** *(a validar)* | Quincenal o mensual en USD | ~5% + USD 0,50 por transacción | Sí | API REST y webhooks. Verificar que las políticas permitan vender cursos *(a validar)* |
| **PayPal** | **Sí**: Argentina puede recibir y retirar | Global | Retiro a banco argentino **solo en pesos**; en USD solo a cuenta en el exterior (fuente secundaria) | 4–5,5% + USD 10 por retiro + IVA | Suscripciones PayPal | API REST, webhooks |
| **Adyen** | Posible vía entidad o programa enterprise *(no investigado a fondo)* | Global | USD | Mínimos de volumen altos | Sí | Excelente, pero sobredimensionado |
| **Mercado Pago** (por país) | **No**: cuenta, credenciales y banco por país | Solo donde haya entidad | Moneda local | ~3,79% + fijo (guía de Latam) | Sí, por país | Ya integrado |

Nota sobre PayU, Conekta, Kushki, Webpay: son excelentes **dentro de su país**, pero ninguno atiende a un comercio sin entidad local. Se descartan para esta etapa salvo que el instituto abra una sociedad en ese país.

---

## 4. Una sola pasarela vs. una por país

| Criterio | Una sola (dLocal / Rebill / EBANX) | Una por país (con entidad local) | Stripe vía LLC en EEUU |
|---|---|---|---|
| Entidades legales a crear | Ninguna | Una por país (formar una entidad local demora 3 a 9 meses según Rebill) | Una (LLC) |
| Costo por transacción | Más alto (3–4% + spread FX 1–3,5%) | Más bajo (~2–3%) | 2,9% + 0,30 pero con baja aceptación de tarjetas locales |
| Aceptación | Buena (cobra en moneda local, medios locales) | La mejor | Peor (cobra USD a tarjetas locales) |
| Integraciones | 1 (más MoR para Europa/EEUU) | N | 1 |
| Plazo de liquidación | D+2 a D+14 | D+1 a D+3 | D+2 |
| Riesgo regulatorio | Medio: el dinero llega a una cuenta del instituto; se factura al exterior | Alto: impuestos, contador y balances en cada país | **Alto**: ver abajo |
| Costo de arranque | Bajo | Muy alto | Medio |

**Riesgo del camino "LLC de EEUU"** *(a validar con contador)*: los cobros quedarían como ingresos de la LLC, no del instituto. Para traer ese dinero a Argentina habría que documentarlo como dividendo, préstamo o pago de servicios entre vinculadas, con implicancias en Ganancias (régimen de transparencia fiscal internacional por rentas de entes controlados en el exterior), en el mercado de cambios y en la factura E (el cliente sería la LLC, parte vinculada). Es el camino que dejo para el final.

**Riesgo de dLocal / EBANX / Rebill:** son un único punto de falla comercial (si la cuenta se suspende por contracargos, se pierden todos los países) y el comercio no ve directamente a los bancos locales. Mitigación: el puerto de Q1 permite tener una segunda pasarela como respaldo.

---

## 5. Implicancias fiscales y cambiarias (orientativo — todo a validar con contador)

1. **Factura E (WSFEX).** La exportación de servicios se factura con factura E, punto de venta exclusivo para exportación, en la moneda pactada y al tipo de cambio vendedor del BNA de la fecha (guías de contadores citadas abajo). Lo decisivo para que sea exportación es **dónde se aprovecha el servicio**, no la nacionalidad del cliente. IVA 0% para el responsable inscripto. Pregunta crítica: **a quién se le factura** cuando el pago pasa por un agregador. Con dLocal/Rebill el comprador es el alumno (consumidor final extranjero) y el agregador es solo procesador, así que hay que emitir una factura E por alumno o una consolidada. Con un MoR, el cliente del instituto es el MoR (una sola factura mensual al exterior, mucho más simple). *(a validar)*
2. **Ingreso y liquidación de divisas.** Para **personas jurídicas**, los cobros por exportación de servicios deben ingresarse y liquidarse en el mercado de cambios en **20 días hábiles** desde el cobro. La Com. "A" 8330 (18 de septiembre de 2025) y la "A" 8481 (14 de septiembre de 2026) flexibilizaron el régimen **solo para personas humanas**: sin tope y sin obligación de liquidar si el dinero se acredita en una cuenta en moneda extranjera local. Para empresas no cambió: la excepción sigue limitada a las beneficiarias del régimen de economía del conocimiento (Decreto 679/22). Conclusión: el instituto, siendo empresa, tiene que **liquidar en pesos** (vía su banco) y el dinero tiene que llegar a una cuenta propia. La pasarela debe poder girar a una cuenta bancaria argentina del instituto, directa o por transferencia desde el exterior.
3. **Derechos de exportación (retenciones).** Desde el 1 de enero de 2022 no hay derechos de exportación sobre servicios *(fuente: nota de Infocus citada abajo; el gobierno anunció la eliminación el 2021)*. Sin embargo, algunas pasarelas aplican retenciones o impuestos propios del país del comprador (por ejemplo, IVA sobre la comisión en Argentina, IOF en Brasil), que son un costo, no un impuesto del instituto.
4. **IVA y educación.** Los institutos con enseñanza reglada y oficial suelen tener exención de IVA en el mercado local; la exportación va con IVA 0% con derecho a recupero según el caso. *(a validar con contador: qué exenciones aplican al instituto y si la actividad exportadora mantiene el beneficio)*
5. **Impuestos en el país del comprador.** España: IVA 21% sobre e-learning a consumidores (OSS no-Unión). Otros países pueden exigir IVA sobre servicios digitales a no residentes (México, Colombia, Chile lo hacen según normas locales). *(a validar; un MoR lo resuelve, dLocal no)*
6. **Tipo de cambio.** El sistema "nunca convierte" (decisión de Q1) es compatible con precio en USD solo si la pasarela hace la conversión a moneda local en el checkout. Si el precio se fija en moneda local (CLP, MXN), el instituto asume riesgo cambiario hasta liquidar en 20 días hábiles.

---

## 6. Recomendación concreta

**Fase 1 (cobrar a Latam):** integrar **dLocal** como pasarela para Chile, México, Colombia, Perú y Uruguay (y Argentina en USD con tarjeta), con precios por país (lista en moneda local o USD convertido por dLocal, ver preguntas abiertas), liquidación a una cuenta bancaria del instituto. Mercado Pago sigue para ARS.

**Fase 2 (resto del mundo):** un **Merchant of Record** (Paddle o Lemon Squeezy) para España, EEUU y países fuera de la cobertura de dLocal, o PayPal si se quiere algo rápido de bajo volumen.

**Alternativa:** **Rebill** como primera opción si (a) dLocal exige volúmenes que el instituto no tiene (dLocal Go es *self-service*, pero la oferta enterprise pasa por ventas), o (b) se prioriza la gestión de cuotas mensuales y reintentos de pago con soporte local en Argentina. Rebill no cubre Perú ni Uruguay según lo que leí.

**Por qué no Stripe:** no atiende comercios argentinos, y la vía de la LLC complica lo fiscal y lo cambiario, además de mala aceptación de tarjetas locales cobradas en USD.

**Por qué no una pasarela por país:** exige una entidad en cada país y meses de trámite; se reserva para un país que supere volúmenes que justifiquen constituirse.

**Plan de validación antes de integrar (barato y rápido):**
1. Llamada comercial a dLocal y Rebill con tres preguntas: aceptan al instituto (rubro educación, volumen estimado), en qué moneda y a qué cuenta liquidan, y cómo se emite la documentación para la factura E.
2. Mostrar la lista de preguntas del contador (sección 8).
3. Probar el sandbox de la pasarela elegida con un pago de prueba en CLP y COP.

---

## 7. Qué implica para el puerto `PaymentGatewayClient` de Q1

Q1 hoy define `createCheckout(...)` y `fetchPayment(...)` con un único adaptador de Mercado Pago. Con varias pasarelas, el diseño tiene que cubrir lo siguiente.

1. **Una abstracción, un adaptador por pasarela** (Port/Adapter, ya previsto en Q1). `MercadoPagoGatewayClient`, `DLocalGatewayClient`, `MerchantOfRecordGatewayClient` (Paddle/Lemon Squeezy). Ningún use case ni DTO conoce el SDK ni el vocabulario de una pasarela. Se extiende la regla de ArchUnit de Q1: ningún import de `com.mercadopago` ni de clientes de dLocal fuera de `billing/infrastructure/`.
2. **Selector por país y moneda.** Un `PaymentGatewayRouter` (Strategy + registro de adaptadores) que dado `(buyerCountry, chargeCurrency)` devuelve el cliente. La regla vive en datos, no en código: una tabla de configuración (`payment_gateway_routing`: país, moneda, pasarela, estado) administrable por la dirección, igual que la actual `payment_gateway_config` (V60) que hoy guarda alias, CBU y `mp_enabled`. Cada adaptador declara `supports(country, currency)` y el router falla de forma explícita si ninguno aplica.
3. **Contrato de entrada neutral.** `CheckoutRequest` con `Money` (el VO compartido del repo; hay que agregar moneda, no `BigDecimal` suelto), país del comprador, `idempotencyKey` (un cargo = una clave, para que un reintento no cobre dos veces), referencia interna del cargo, URLs de retorno y datos del pagador. `CheckoutSession` de salida: URL de redirección o instrucciones (cupón, referencia), más el identificador externo.
4. **Capacidades que no todas las pasarelas tienen**, modeladas como interfaces opcionales o `PaymentGatewayCapabilities` consultables: cuotas (installments), guardado de tarjeta para cobros posteriores, reembolso, medios de pago locales (OXXO, PSE, SPEI). Las cuotas del instituto se siguen generando con el scheduler propio (el batch de facturación con `BatchExecutionLog`), y cada mes se cobra un cargo contra el token guardado: así no se depende de la lógica de suscripción de cada pasarela.
5. **Webhooks: un endpoint por pasarela, un evento normalizado.** `POST /webhooks/payments/{provider}`. Cada adaptador implementa `parseWebhook(headers, rawBody)`, que verifica la firma (HMAC-SHA256 en dLocal; secret de Mercado Pago) y **falla cerrado si falta el secret fuera del perfil local** (criterio de Q1), y devuelve un `PaymentEvent` normalizado (`PENDING`, `APPROVED`, `REJECTED`, `REFUNDED`, `CHARGEBACK`) con la referencia externa. El use case no confía en el cuerpo: vuelve a consultar el pago a la pasarela (`fetchPayment`), como ya hace el webhook de Mercado Pago. Se guarda el evento crudo en una tabla `payment_event` con clave única `(provider, externalEventId)` para idempotencia, y la reacción (activar inscripción, mandar mail) sale por el outbox, consistente con la decisión de infraestructura vigente.
6. **Persistencia.** La entidad de pago guarda `provider`, `externalId`, moneda cobrada, **monto cobrado**, **monto neto liquidado en USD** y comisión (para conciliar), país del comprador y estado normalizado. Hay que distinguir el estado de **cobro** del estado de **liquidación** (el dinero puede estar cobrado y no liquidado durante D+2 a D+14).
7. **Factura E como puerto aparte.** `ExportInvoiceIssuer` (WSFEX), disparado por el evento de pago aprobado. Queda fuera de Q1, pero el modelo de pago tiene que guardar los datos del comprador que exige ARCA (razón social o nombre, país, identificación fiscal de su país).
8. **Tests.** Un `FakePaymentGatewayClient` por capacidad; un test de contrato por adaptador con respuestas grabadas; tests del router con tabla de países/monedas; test de idempotencia del webhook duplicado.
9. **Tensión con la decisión de Q1.** "El sistema nunca convierte" funciona si el precio está en USD y la pasarela convierte, pero entonces el instituto no sabe de antemano cuánto paga el alumno en moneda local ni qué tipo de cambio aplicó; o bien se fija una lista de precios en moneda local por país. Esto es una **decisión de producto** (pregunta 1 de Gabriel).

---

## 8. Preguntas abiertas

### Para Gabriel
1. ¿El precio de un curso internacional se fija **en USD** (la pasarela convierte a moneda local) o hay **lista de precios por país** en moneda local? Cambia el modelo (`Money` con moneda por precio) y el riesgo cambiario.
2. ¿Volumen esperado de alumnos extranjeros el primer año y ticket promedio? Define si dLocal enterprise acepta al instituto o si conviene Rebill o dLocal Go.
3. ¿Las **cuotas mensuales** a alumnos extranjeros se cobran con tarjeta guardada (débito automático) o el alumno paga cada cuota a mano? Define si hace falta card-on-file.
4. ¿Se acepta empezar solo con Chile, Colombia, México y Uruguay (los de mayor cobertura) y postergar España y EEUU por el IVA?
5. ¿Se aceptan medios no tarjeta (transferencia PSE/SPEI, efectivo OXXO)? Mejoran conversión, pero el cobro es asíncrono y el alumno queda "pendiente" más tiempo.
6. ¿Se factura al alumno extranjero con factura E individual o se acepta un esquema por MoR (una factura al MoR)?
7. ¿Qué se hace ante reembolsos y contracargos de alumnos en el exterior? La comisión de dLocal por contracargo es USD 5 y los reembolsos tienen costo.

### Para el contador
1. ¿Los cursos online consumidos por alumnos en el exterior califican como **exportación de servicios** (factura E, IVA 0%) y se mantiene la exención/beneficio fiscal del instituto?
2. ¿A quién se factura cuando cobra un agregador (alumno, agregador, o MoR) y con qué fecha y tipo de cambio?
3. Siendo persona jurídica, ¿cómo se cumple el ingreso y liquidación de divisas en 20 días hábiles, y qué documentación pide el banco para acreditar la exportación (código de concepto S-xx)? ¿Aplica alguna excepción al instituto?
4. ¿La pasarela puede liquidar en **USD a una cuenta del instituto en el exterior** y de ahí ingresarlo, o tiene que liquidar directo a una cuenta argentina? ¿En qué moneda es mejor?
5. ¿Hay retenciones o percepciones en origen (por ejemplo IOF en Brasil, impuestos a servicios digitales en México/Colombia/Chile) que sean computables en Argentina?
6. ¿Qué implicaría formar una LLC en EEUU (Stripe Atlas)? ¿Transparencia fiscal internacional, vinculada, giro de dividendos?
7. España: ¿conviene registrarse en el OSS no-Unión, o se resuelve solo con un MoR?

---

## 9. Fuentes

Fechas: consulta del 3 de octubre de 2026. Las comisiones públicas pueden haber cambiado; verificar con la pasarela.

**Pasarelas**
- dLocal, soluciones de pay-ins: https://www.dlocal.com/en/our-solution/payins/
- dLocal Go, cobertura (países y métodos): https://dlocalgo.com/en/coverage
- dLocal Go, países donde puede vender un comercio: https://helpcenter.dlocalgo.com/en/articles/7229140-in-which-countries-can-i-sell-with-dlocal-go
- dLocal Go, tarifario (PDF, abril de 2023 y septiembre de 2024; el contenido de tarifas lo tomé de resúmenes de búsqueda, el PDF no era legible): https://dlocalgo.com/wp-content/uploads/2024/09/pricinglist.pdf
- dLocal, documentación de API (firma HMAC, webhooks, card-on-file, instalments): https://docs.dlocal.com/
- Reseña de dLocal (tarifas a medida, 3–5%, T+2 a T+14): https://comparepsp.com/providers/dlocal/
- Rebill, cuotas en Latam para empresas extranjeras: https://www.rebill.com/soluciones/cobrar-en-cuotas-latinoamerica
- Rebill, qué es: https://docs.rebill.com/es/articles/4993148-que-es-rebill
- EBANX, términos de procesamiento de pagos (cláusula de 80% de volumen): https://trustcenter.ebanx.com/en-US/legal/terms-and-conditions-of-payment-processing-services
- EBANX, pay-in cross-border: https://www.ebanx.com/en/cross-border-payment-solutions/pay-in/
- Stripe, países donde está disponible: https://stripe.com/global
- Stripe Managed Payments (MoR) y Lemon Squeezy: https://www.lemonsqueezy.com/blog/2026-update
- Lemon Squeezy, países soportados y payouts: https://docs.lemonsqueezy.com/help/getting-started/supported-countries
- Paddle, países soportados: https://developer.paddle.com/concepts/sell/supported-countries-locales/
- PayPal Argentina, comisiones por pagos internacionales: https://www.paypal.com/ar/cshelp/article/%C2%BFcu%C3%A1les-son-las-comisiones-por-pagos-internacionales-cuando-se-realiza-una-venta-a-otro-pa%C3%ADs-help550
- PayPal Argentina, retiro de fondos: https://blog.mycontador.com.ar/como-retirar-dinero-de-paypal-en-argentina-prex-bancos-y-factura-e/
- Mercado Pago Developers, credenciales por país: https://www.mercadopago.com.ar/developers/es/docs/your-integrations/credentials
- Payway/Fiserv, pagos en dólares: https://www.infobae.com/economia/2025/02/27/comienzan-los-pagos-con-tarjeta-de-debito-en-dolares-paso-a-paso-que-deben-hacer-los-comerciantes-y-los-usuarios/
- Transbank Webpay, requisitos (RUT y cuenta corriente): https://klevo.cl/blog/webpay-pymes-requisitos-2026/
- Conekta, términos (datos y RFC): https://www.conekta.com/legal/tos
- Guía de pasarelas de Latam 2026 (comisiones comparadas, límites cross-border): https://dev.to/ctala/pasarelas-de-pago-en-latam-2026-la-guia-que-necesitas-antes-de-cobrar-tu-primer-dolar-2oo0
- Guía de cobro de cursos online desde Argentina (20 de julio de 2026): https://uselearnbase.com/blog/es/como-cobrar-cursos-online-argentina

**Normativa y fiscal (Argentina)**
- BCRA, Com. "A" 8481 (14 de septiembre de 2026): https://allende.com/bancario/el-bcra-flexibiliza-el-cobro-de-exportaciones-de-servicios-y-ajusta-reglas-de-acceso-al-mercado-de-cambios-09-15-2026/
- BCRA, Com. "A" 8417 (9 de abril de 2026): https://allende.com/bancario/el-banco-central-flexibiliza-el-regimen-cambiario-para-exportaciones-transferencias-en-moneda-extranjera-y-pagos-financieros-04-14-2026/
- BCRA, Com. "A" 8330 (18 de septiembre de 2025), exportadores de servicios personas humanas: https://blogdelcontador.com.ar/news-46233-exportaciones-de-servicios-como-cobrar-en-dolares-sin-limites-y-condiciones-del-nuevo-regimen-del-bcra
- Excepciones a la liquidación obligatoria (2022, económica del conocimiento): https://rctzz.com.ar/en/insights/exportacion-de-servicios-excepciones-a-la-liquidacion-obligatoria-de-divisas
- BCRA, régimen de disponibilidad para exportadores de servicios: https://www.bcra.gob.ar/noticias/regimen-disponibilidad-exportadores-de-servicios.asp
- Derechos de exportación de servicios (0% desde 2022): https://in-focus.com.ar/exportacion-de-servicios-en-argentina-se-pagan-derechos-de-exportacion-en-2026/
- Factura E de servicios, guía 2026: https://www.contaonline.com.ar/blog/factura-e-exportacion-servicios-2026/
- ARCA, manual WSFEX v3.1.1: https://arca.gob.ar/ws/documentacion/manuales/WSFEX-Manualparaeldesarrollador_V3.1.1_ARCA.pdf
- ARCA, RG 5827/2026 (factura E opcional solo para envíos sin venta comercial; no aplica a nuestro caso): https://bamboogroup.com.ar/factura-e-exportacion-arca-5827/
- IVA a servicios de e-learning en España y OSS no-Unión: https://vat-one-stop-shop.ec.europa.eu/national-vat-rules/spain-vat-rules_en

**Límites de esta investigación.** No pude verificar: tarifas actuales de dLocal Go (PDF ilegible), cobertura exacta de medios locales por país en dLocal (Webpay, Yape), si Payway/Fiserv cobran USD en e-commerce con crédito, las políticas de contenido de Paddle/Lemon Squeezy para cursos, y la disponibilidad de Stripe Managed Payments para comercios argentinos. Hay que confirmarlas con cada proveedor.

## Decisión de Gabriel (3 de octubre de 2026)

**El precio va en moneda local.** Cada curso internacional tiene una lista de precios por país, en la moneda de ese país (CLP, MXN, COP, PEN, UYU…). La pasarela cobra ese monto tal cual y el sistema **nunca convierte**, coherente con la regla de Money.

Implicancias de diseño (para cuando se encare la internacionalización, no para la Fase 1):
- `Currency` deja de ser solo `ARS | USD`: se agregan las monedas de cada país habilitado. Es un cambio aditivo al enum.
- **Decimales por moneda:** CLP y COP no usan centavos en la práctica (CLP tiene 0 decimales ISO 4217). Hoy `Money` redondea siempre a 2 decimales; habrá que tomar la escala de la moneda (`Currency.fractionDigits`).
- El precio deja de ser un solo `Money` por carrera/curso: pasa a una lista de precios (`CoursePrice` por moneda o país). La moneda única por carrera/curso de 18.4 queda como el precio de Argentina.
- El router de pasarelas elige por la moneda del precio cobrado.
