---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: diseñado, no implementado
---

# Plan de implementación — Factura electrónica AFIP (Épica 20)

Índice maestro de [[Épica 20 - Factura electrónica AFIP]]. Cada fase es **autocontenida**: un agente lee solo su documento más este plan (contexto verificado, decisiones, convenciones). Orden por dependencia real. Código verificado en `origin/develop` `b3a322a` (3 de octubre de 2026).

## Tabla de fases

| Fase | Qué construye | Documento |
|---|---|---|
| 20.1 | Modelo fiscal: módulo add-on, configuración fiscal por instituto (con certificado cifrado), responsable de pago, parámetro `official` en carrera y curso | [[Fase 20.1 - Modelo fiscal y configuración por instituto]] |
| 20.2 | Puerto `FiscalAuthorityClient` y adaptadores WSAA y WSFEv1 (fake, homologación, producción), con idempotencia | [[Fase 20.2 - Puerto y adaptador AFIP]] |
| 20.3 | Emisión al cobrar (`FiscalDocument`, PENDING_CAE, reintento) y notas de crédito fiscales | [[Fase 20.3 - Emisión al cobrar y notas de crédito fiscales]] |
| 20.4 | Front y PDF con CAE y QR | [[Fase 20.4 - Front y PDF con CAE y QR]] |

Dependencias: 20.1 → 20.2 → 20.3 → 20.4. Externas: [[Épica 18 - Arquitectura backend]] Fase 1 (18.4 billing con `Money`, 18.8 ShedLock, 18.10 egreso anual), Fase 3 (billing como módulo), Q1 (puerto de pasarela) y [[Épica 19 - Venta multi-instituto]] (`module_entitlement`, `@RequiresModule`). 20.1 y 20.2 pueden empezar antes que la Fase 3; 20.3 necesita 18.4 y el enganche de billing de abajo.

## Decisiones de Gabriel (3 de octubre de 2026, no se tocan)

1. Condición fiscal **por instituto, configurable**: monotributista emite C; responsable inscripto emite A (receptor responsable inscripto con CUIT) o B (consumidor final y otros); exento se marca.
2. **Se emite al cobrar** (pago manual, comprobante aprobado, webhook de Mercado Pago), no al generar la cuota.
3. **Receptor = responsable de pago**: por defecto el alumno (DNI); se puede cargar otro (padre, madre o empresa con CUIT y condición IVA) en el perfil del alumno.
4. **IVA según oferta oficial**: carreras y cursos oficiales exentos; no oficiales gravados. Parámetro `official` en carrera y en curso.
5. **Add-on apagable** por instituto. Sin el módulo, billing emite solo `Invoice` interna.
6. Nunca se convierte entre monedas.

## Contexto verificado (una sola vez, acá)

- **Un solo enganche**: los tres caminos de cobro terminan en `RegisterPaymentService.register` (`billing/usecase/payment/RegisterPaymentService.java:55`). `ApprovePaymentReceiptService.java:65` y `ProcessMpWebhookService.java:89` lo llaman; lo manual entra por `PaymentController` `POST /payments` (`PaymentController.java:25`). El pago CONFIRMED se crea en `RegisterPaymentService.java:99-108`; los REJECTED salen antes (`:60-73`) y no facturan.
- Un pago puede cubrir varias `Invoice` (`PaymentAllocation`: payment, invoice, `amountApplied`) que pueden ser de alumnos distintos (`RegisterPaymentService.java:158-162`).
- `PaymentMethod` = CASH, TRANSFER, CARD, MERCADO_PAGO, CREDIT_BALANCE (`PaymentMethod.java:3-5`). `CREDIT_BALANCE` consume una nota de crédito (`RegisterPaymentService.java:116`). `Payment.cardInstallments` (`Payment.java:51`) es solo dato de financiación; no cambia el comprobante.
- `Invoice` (`Invoice.java:23-179`): `baseAmount` BigDecimal sin moneda ni IVA; `FeeType` (`FeeType.java:3-6`) = RECURRING_FEE, ENROLLMENT_FEE, SUBSCRIPTION_FEE, EXAM_RIGHT, RETAKEN_SUBJECT_FEE, DEGREE_ISSUANCE, ADMINISTRATIVE_FEE. Billing todavía no usa `Money` (18.4 pendiente); `shared/domain/Money.java` y `Currency` (ARS, USD) ya existen.
- `CreditNote` (`CreditNote.java:17-98`) es un **saldo a favor** del alumno, no un comprobante: tiene `sourceInvoices`, `applications`, y `CreditNoteReasonType` = ADMINISTRATIVE_CORRECTION, OTHER, EARLY_WITHDRAWAL_UPFRONT_UNUSED, RETROACTIVE_SCHOLARSHIP. La baja la crea en `EnrollmentWithdrawalCreditService.java:75-81`.
- Datos fiscales hoy: `Person` solo tiene `dni` (`Person.java:38`), `address` obligatoria con calle, número, ciudad, provincia y código postal (`Person.java:41-43`, `Address.java`). **No hay CUIT, CUIL, condición IVA, razón social ni responsable de pago** (`Student.java` sin datos fiscales). `Institution.java` sin CUIT ni condición. `Program.java` (con `level`) y `Course.java` sin campo "oficial". `grep` de cuit/afip en backend y front: nada.
- `PaymentGatewayConfig.java` es una tabla singleton (alias, CBU, QR, `mpEnabled`); el token de Mercado Pago sale de `application.properties:96`. No sirve para secretos fiscales.
- pom: solo `pdfbox`; faltan librerías de QR, SOAP y CMS (BouncyCastle). Última migración: V78.
- Front: `AdministrativoFacturacion.jsx`, `AlumnoPagos.jsx`, `AlumnoPagoDetalle.jsx`, `components/alumno/InvoiceSummary.jsx`.
- Fase 3 M1: Event Publication Registry y regla de `verify` que **prohíbe `@ApplicationModuleListener` en billing** (plata no async).

## Investigación AFIP (resumen y fuentes)

Actualizada el 3 de octubre de 2026. El **manual oficial WSFEv1 v4.8** (revisión del 1/12/2026, [afip.gob.ar/fe/ayuda/documentos/wsfev1-RG-4291.pdf](https://www.afip.gob.ar/fe/ayuda/documentos/wsfev1-RG-4291.pdf)) sí fue legible extrayendo el texto del PDF y es la fuente primaria de lo que sigue (códigos de error y validaciones citados de ahí). Lo que viene de notas de terceros está marcado "(secundaria)" y se valida antes de implementar.
- **WSAA**: ticket de 12 horas; pedir otro con uno vigente da error, así que se cachea. Servicio `wsfe`, CMS firmado con certificado y clave. Hay ambientes de homologación y producción (URLs en F20.2). (secundaria) [sistemasagiles](https://sistemasagiles.com.ar/site/websites/factura_electronica/wsfev1.html)
- **Tipos** (validar con `FEParamGetTiposCbte`): A=1, ND A=2, NC A=3, B=6, ND B=7, NC B=8, C=11, ND C=12, NC C=13. DocTipo: 80 CUIT, 86 CUIL, 96 DNI, 99 consumidor final. Alícuotas: id 3=0%, 4=10,5%, 5=21%. Clase A exige DocTipo 80 (error 10013).
- **Clase C no lleva objeto IVA** (error 10071). Total: `ImpNeto + ImpOpEx + ImpTotConc + ImpIVA + ImpTrib = ImpTotal`. Enseñanza es **servicio** (`Concepto` 2): obliga `FchServDesde`, `FchServHasta`, `FchVtoPago` (10049, 10031-10035).
- **Fechas** (manual v4.8): `CbteFch` para servicios puede ser nulo o estar entre N-10 y N+10 (N = fecha de envío) y debe ser mayor o igual a la del último comprobante emitido para ese tipo y punto de venta (10016); `FchVtoPago` no puede ser anterior a `CbteFch` (10036).
- **Nota de crédito**: obliga `CbtesAsoc` (tipo, punto de venta, número) **o** `PeriodoAsoc`, no ambos (10197, 10198); no hay límite de antigüedad del asociado en el manual. Debe emitirse al mismo receptor y por el mismo emisor, **dentro de 15 días corridos desde el hecho** que la origina (RG 4540/2019). (secundaria) [ignacioonline](https://www.ignacioonline.com.ar/rg-4540-afip-condiciones-de-emision-de-notas-de-credito-y-o-debito/). En NC, CUIT receptora inactiva o no confiable no bloquea (10247, 10248).
- **Idempotencia**: numerar con `FECompUltimoAutorizado`; ante timeout, `FECompConsultar` antes de reenviar.
- **`CondicionIVAReceptorId`** (RG 5616/2024): el manual v4.8 lo declara obligatorio (error excluyente 10246; 10245 queda en desuso; 10242 valor inválido; 10243 no válido para la clase). Resuelve la contradicción v4.5/v4.8: la tabla de versiones del manual indica 4.8 = 01/12/2026. Se envía siempre. Códigos (`FEParamGetCondicionIvaReceptor`): 1 Responsable Inscripto, 4 Sujeto Exento, 5 Consumidor Final, 6 Responsable Monotributo, 7 No Categorizado, 13 Monotributista Social, 15 No Alcanzado (la tabla de qué clase admite cada valor se pide con el parámetro `Cmp_Clase`).
- **QR** (RG 4892): `https://www.afip.gob.ar/fe/qr/?p=` + base64 del JSON {ver, fecha, cuit, ptoVta, tipoCmp, nroCmp, importe, moneda, ctz, tipoDocRec, nroDocRec, tipoCodAut "E", codAut}. (secundaria) [fuente](https://www.clubdelphi.com/foros/showthread.php?t=96361)
- **Factura B de responsable inscripto** debe informar "IVA contenido" (RG 5614/2024). (secundaria) [afipsdk](https://afipsdk.com/blog/factura-b-datos-obligatorios-iva/)
- **IVA educación**: exentos los servicios de establecimientos privados incorporados a la enseñanza oficial y reconocidos (Ley de IVA art. 7 inc. h pto. 3); los cursos no oficiales quedan gravados. (secundaria) [dictamen](https://trivia.consejo.org.ar/ficha/17767-dictamen_dat_507._direccion_de_asesoria_tecnica._impuesto_al_valor_agregado._exenciones._establecimientos_educacionales_privados_incorporados_a_la_ensenanza_oficial._cursos_de_capacitacion_de_personal) El monotributista nunca discrimina IVA: `official` solo importa para responsable inscripto.
- **Letra según emisor** (RG 1415/2003 art. 16): el sujeto exento y el monotributista emiten siempre **C**; el responsable inscripto emite A o B. [texto](https://www.argentina.gob.ar/normativa/nacional/resoluci%C3%B3n-1415-2003-81316/texto)
- **Moneda extranjera** (RG 5616/2024; web service obligatorio desde 15/4/2025): `MonId` "DOL" y, si el pago se cancela en la misma moneda extranjera, tipo de cambio vendedor divisa del Banco Nación del día hábil anterior a la emisión; campo `CanMisMonExt` S/N. Aplica a A, B, C, E y T. [AFIP](https://servicioscf.afip.gob.ar/publico/sitio/contenido/novedad/ver.aspx?id=4468). Validaciones del manual: `MonCotiz` obligatorio salvo `CanMisMonExt`=S (10038); con S, si se informa debe coincidir **exactamente** con la de ARCA del día hábil anterior (10038); con N el valor debe estar entre el 2% y el 400% de `FEParamGetCotizacion` (10119); `CanMisMonExt` no se informa con `PES` (10241).
- **RG 5866/2026 (BO 29/06/2026)**, no relevada antes: obliga a las instituciones educativas privadas a emitir comprobante electrónico (ya no están exceptuadas) para hechos imponibles desde el **1/7/2026** (art. 4); permite **liquidación electrónica mensual** (un comprobante mensual por cliente, emitido hasta el último día del mes y puesto a disposición dentro de 10 días); el comprobante debe indicar el nombre del establecimiento **con indicación de su incorporación a la enseñanza oficial** y desglosar enseñanza programática, extraprogramática (cantidad de módulos y denominación) y otros conceptos (comedor, transporte); y se emiten comprobantes separados por actividad comprendida o no en los niveles que la norma menciona (primaria y secundaria). Servicios continuos: se emite a más tardar el último día del mes o antes si se percibe el precio. [texto oficial](https://www.argentina.gob.ar/normativa/nacional/norma-427092/texto). Las notas de terceros discrepan en la vigencia (1/7 o 1/8/2026); vale la del texto oficial.
- **Consumidor final**: desde la RG 5700/2025 y la RG 5866/2026 (art. 1 inc. f) hay que identificar (DNI, CUIL o CDI) a partir de **$10.000.000**; por debajo se admite DocTipo 99 con DocNro 0 (manual 1417, 1418, 1419, que remiten al monto de la RG 4444 vigente). Sin importar el monto, si el comprador pide computar el gasto en Ganancias hay que identificarlo con CUIT. [texto oficial](https://www.argentina.gob.ar/normativa/nacional/norma-427092/texto)
- **Intereses**: la Ley de IVA art. 10 los trata como parte del precio neto gravado si integran el precio; la CSJN en "Angulo" (2010) aplicó que el accesorio sigue al principal, incluso si el principal es exento. (secundaria) [Cronista](https://www.cronista.com/fiscal/El-principio-de-unicidad-de-los-intereses-en-el-IVA-20111114-0023.html)

## Decisiones de diseño (propuestas por esta spec)

1. **Módulo**: habilitación propia `fiscal-invoicing` en `module_entitlement`, que **requiere** `billing`. Apagado: no se crea `FiscalDocument` ni se muestran pantallas; billing no cambia. (Corrige la fila "billing incluye factura electrónica" de la Épica 19.)
2. **Un `FiscalDocument` por (pago, receptor)**, con una línea por asignación. Facturar lo efectivamente cobrado (pago parcial = factura por ese monto).
3. **Outbox propio, no evento**: `RegisterPaymentService` inserta el `FiscalDocument` en estado `PENDING_CAE` en la misma transacción del pago (vía puerto de billing `FiscalDocumentRequester`, con implementación "módulo apagado" que no hace nada). Un job con ShedLock lo envía y reintenta. Motivo: la numeración AFIP es correlativa por punto de venta y tipo (hay que serializar), el estado debe verse en la UI, y la regla de M1 prohíbe listeners async en billing. Un pago nunca falla ni se demora por AFIP.
4. **Un envío a la vez por (punto de venta, tipo)**: lock por fila de configuración; el número lo da `FECompUltimoAutorizado + 1`.
5. **Credenciales**: certificado y clave privada cifrados en base con AES-GCM; la clave maestra sale de una variable de entorno (no se guarda en base). Nunca se devuelven por API ni se loguean.
6. **Moneda**: el comprobante se emite en la moneda del cobro (`ARS`→`PES`, `USD`→`DOL`); la cotización es un dato fiscal que fija ARCA (`CanMisMonExt=S`), no una conversión del sistema (pregunta 1).
7. **Fecha del comprobante**: `CbteFch` = fecha del cobro si está dentro de los 10 días del envío y no es anterior al último comprobante del tipo y punto de venta; si no, se envía nula (hoy). `FchVtoPago` = el mayor entre la fecha del cobro y `CbteFch`.
8. **Saldo a favor**: `CreditNote.fiscalizedAmount` rastrea qué parte del saldo quedó respaldada por una NC fiscal; solo esa parte genera factura al consumirse con `CREDIT_BALANCE` (pregunta 2).
9. **Contenido educativo (RG 5866)**: cada línea lleva rubro (`PROGRAMMATIC`, `EXTRAPROGRAMMATIC`, `OTHER`) y el comprobante la leyenda de incorporación a la enseñanza oficial del establecimiento.

## Convenciones compartidas

Identificadores en inglés; cero comentarios; texto visible en castellano. Rama por fase `feature/fase-20.N-<nombre>`, PR contra `develop`. Montos con `Money`; contrato JSON `{ "amount": "48000.00", "currency": "ARS" }`. Redondeo HALF_UP a 2 decimales por línea. Excepciones desde `shared/exception`. Package-by-feature + Use Case: todo en `billing/fiscal/` (entity, repository, usecase, infrastructure, controller). Tests con Testcontainers y el fake del puerto. Ningún import de AFIP/SOAP fuera de `billing/fiscal/infrastructure/` (regla ArchUnit).

## Modelo cross-fase

```mermaid
classDiagram
    class FiscalSettings { cuit; taxCondition; salesPoint; environment; certificate; fiscalStartDate; officialIncorporationNote }
    class PaymentResponsible { student; kind; taxId; taxCondition; legalName }
    class FiscalDocument { payment; receiver; voucherType; status; cae; voucherNumber; associatedDocument; currency; exchangeRate }
    class FiscalDocumentLine { allocation; description; category; net; vat; exempt }
    FiscalDocument "1" --> "*" FiscalDocumentLine
    FiscalDocument --> FiscalSettings
    FiscalDocument --> PaymentResponsible
```

Estados de `FiscalDocument`: `PENDING_CAE` → `AUTHORIZED` | `REJECTED` (observación de AFIP, requiere intervención) | `FAILED_CONFIG` (módulo sin configuración o certificado vencido, reintentable). Tipos: `INVOICE` y `CREDIT_NOTE`.

## Respuestas de Gabriel a las preguntas abiertas (3 de octubre de 2026, noche)

- **Cobro en USD (pregunta 1).** Una carrera o curso en USD se puede pagar por todos los medios, y el precio se toma contra el **dólar oficial**:
  - efectivo en dólares, transferencia en dólares y tarjeta de crédito con pago en dólares: el cobro se cancela en la misma moneda, `CanMisMonExt=S`;
  - En Argentina las pasarelas (Mercado Pago y similares) **siempre cobran en pesos**: el alumno paga el equivalente al dólar oficial, así que `CanMisMonExt=N` y `MonCotiz` de `FEParamGetCotizacion`.
  - **Internacionalización (futuro):** si se venden cursos a otros países, cada alumno paga en su moneda local con una pasarela de su país (ejemplo de referencia: Coderhouse Chile cobra en CLP con tarjeta o Webpay). Eso es exportación de servicios: el comprobante es **factura E** por otro web service de AFIP (WSFEX), fuera del alcance de esta épica. La elección de pasarela por país se investiga aparte.
  - El método de pago define `CanMisMonExt`; F20.3 lo toma del `Payment`.
- **Rubro programático, extraprogramático u otros (pregunta 11).** Gabriel no lo sabe: **queda para el contador**, con la propuesta de F20.3 como punto de partida.
- **Baja (pregunta 2).** La baja **devuelve el dinero**, respaldado con una nota de crédito fiscal. No queda como saldo a favor. El caso `CREDIT_BALANCE` sigue existiendo para sobrepagos y correcciones.
- **Herramienta de regularización en lote (pregunta 5).** Le parece útil pero no tiene un uso claro. Sirve para dos cosas:
  - emitir con fecha de hoy los comprobantes de lo cobrado entre el 1/7/2026 y la activación, si el contador dice que hay que hacerlo;
  - reintentar de una vez los comprobantes que quedaron `FAILED` (AFIP caída, configuración incompleta).
  - Decisión: el reintento en lote de `FAILED` entra en F20.3 o F20.4; la emisión retroactiva queda **fuera de alcance** hasta que opine el contador.
- **Factura mensual consolidada (pregunta 12).** Sin necesidad actual: **fuera de alcance**. Sirve si un responsable de pago tiene muchos cobros chicos en el mes y se quiere un solo comprobante; se retoma si aparece ese caso.

## Preguntas (resueltas y abiertas, 3 de octubre de 2026)

Cada resuelta cita fuente (arriba, "Investigación AFIP"). Las marcadas **a validar con contador** son un default seguro, no una certeza: la norma deja la decisión al contribuyente o depende de su situación.

1. **Moneda extranjera. Resuelto (normativa) + una pregunta para Gabriel.** Se emite en moneda extranjera: `MonId` `DOL`, importes en USD (el sistema no convierte) y la cotización como dato fiscal. Si el cobro se canceló en dólares (efectivo o transferencia en USD) se envía `CanMisMonExt=S` y se **omite** `MonCotiz` (el manual lo exige solo sin `S`; con `S` debe coincidir exacto con la de ARCA del día hábil anterior, así que no se calcula a mano; se confirma en homologación qué devuelve `FECompConsultar` para guardarla y mostrarla en el PDF y el QR). Si el cobro en USD se liquidó en pesos (por ejemplo la pasarela convierte), `CanMisMonExt=N` y `MonCotiz` = `FEParamGetCotizacion` (con fecha del día hábil anterior), validado dentro del rango 2%–400% (10119). Fuente: RG 5616 y manual v4.8. Para un monotributista, el ingreso en pesos que cuenta para su categoría es el del comprobante por la cotización (dato informativo, no lo calcula el sistema). Facturar un cobro en USD directamente en pesos no está prohibido por lo que se encontró, pero contradice el precio pactado en USD; **a validar con contador**. **Pregunta para Gabriel**: ¿cómo se cobra realmente una cuota en USD (efectivo en dólares, transferencia a cuenta en USD, tarjeta/Mercado Pago que liquida en pesos)? Define `CanMisMonExt` por método de pago. Cambia F20.2 y F20.3 (ya no se bloquea `CURRENCY_NOT_SUPPORTED`).
2. **Nota de crédito. Resuelto (normativa); reglas de saldo a validar con contador.** Corresponde NC fiscal cuando se deshace total o parcialmente una operación ya facturada: baja con cuotas futuras pagas, egreso anticipado, anulación, devolución, beca o descuento retroactivo (RG 4540). Se emite **dentro de 15 días corridos desde el hecho** (la baja, no la fecha de la factura), al **mismo receptor**, asociada con `CbtesAsoc` a la factura original (o `PeriodoAsoc`; nunca ambos). Regla anti doble facturación con `CREDIT_BALANCE`: un saldo a favor solo "factura de nuevo" si antes tuvo NC fiscal. Si la nota interna nació de una NC fiscal, la factura original quedó anulada y consumir el saldo en otra cuota es un cobro nuevo que **sí** se factura; si la nota interna no tuvo NC fiscal (la factura original sigue vigente), consumir el saldo **no** factura. Se rastrea con `CreditNote.fiscalizedAmount` (monto respaldado por NC fiscal). Sin factura origen (`ADMINISTRATIVE_CORRECTION`/`OTHER` sin invoices) no hay a qué asociar: no se emite NC; **a validar con contador** (en particular el sobrepago que genera saldo). **Pregunta para Gabriel**: ¿la baja devuelve plata o deja saldo? Fiscalmente la NC corresponde igual; cambia solo si hay un egreso de dinero.
3. **Emisor exento o monotributista. Resuelto.** Letra por emisor (RG 1415 art. 16): monotributo y exento → siempre C; responsable inscripto → A (receptor con CUIT y condición que admite A) o B. Un instituto con carreras oficiales exentas **y** cursos libres gravados es **responsable inscripto con operaciones exentas** (no "exento" total): emite A/B y las líneas oficiales van en `ImpOpEx`, las gravadas en `ImpNeto`/`ImpIVA` al 21%. El valor `EXENTO` de `taxCondition` queda solo para un emisor inscripto como sujeto exento, que emite C y no puede tener líneas gravadas (si una línea no oficial llega a un emisor `EXENTO`, el documento queda `FAILED_CONFIG`). La asignación de letra A para receptor monotributista con CUIT se confirma con `FEParamGetCondicionIvaReceptor` (`Cmp_Clase=A`) en homologación; **a validar con contador** la condición real del instituto antes de configurarlo. Un emisor con exento y gravado en el mismo comprobante (A/B con `ImpOpEx` y `ImpNeto`) se prueba en homologación.
4. **Recargos por mora. Resuelto (diseño) + a validar con contador.** Hoy el recargo es un `InvoiceAdjustment` `SURCHARGE` que ya integra el total de la `Invoice`; como se factura al cobrar, **no hace falta nota de débito**: el recargo entra como parte de la línea cobrada, con el mismo tratamiento de IVA que el principal (Ley de IVA art. 10; CSJN Angulo: el accesorio sigue al principal, o sea exento si la cuota es oficial, 21% si no, sin IVA en C). Se discrimina en la descripción ("incluye recargo por mora"). La nota de débito (tipos 2, 7, 12, asociada a la factura) solo se necesitaría si se cobrara un recargo **después** de emitida la factura; queda fuera de alcance. Pago parcial con recargo: prorrateo del cobro entre principal y recargo, **a validar con contador**.
5. **Cobros previos a activar el módulo. Resuelto parcialmente.** Desde el 1/7/2026 los institutos privados están obligados a facturar (RG 5866 art. 4), así que lo cobrado desde esa fecha sin comprobante es una situación a regularizar por el instituto y su contador, no por el sistema. Técnicamente, `CbteFch` solo admite ±10 días y no puede ser anterior al último comprobante emitido, por lo que un comprobante retroactivo sale con fecha de hoy. Default: **no facturar retroactivamente**; `FiscalSettings.fiscalStartDate` marca el corte, y los pagos anteriores no generan documento. **Pregunta para el contador**: qué hacer con lo cobrado entre el 1/7/2026 y la activación. **Pregunta para Gabriel**: si se quiere una herramienta de regularización (emitir en lote con fecha de hoy) o queda fuera de la épica.
6. **Consumidor final. Resuelto.** Umbral de **$10.000.000** (RG 5866 art. 1 inc. f; antes RG 5700/2025): por debajo se admite DocTipo 99 con DocNro 0; igual o por encima hay que identificar (DNI, CUIL o CDI), y sin importar el monto, si el comprador pide computar en Ganancias, con CUIT. El sistema siempre tiene un receptor con DNI (`DocTipo 96`), por lo que 99 solo aplica si falta el DNI. El umbral se configura (`fiscal.consumer-final-threshold`), no se hardcodea; en USD se compara el total por la cotización.
7. **Fecha de `CondicionIVAReceptorId`. Resuelto.** Obligatorio según el manual v4.8 (1/12/2026, error 10246); se envía siempre desde el primer día.
8. **Vencimiento del certificado.** Abierta, para Gabriel. Propuesto: alerta a 30 días y `FAILED_CONFIG`.
9. **Gestión de la clave maestra.** Abierta, para Gabriel: variable de entorno (propuesto) o gestor de secretos; la Épica 19 aún no define aprovisionamiento.
10. **IIBB y otras jurisdicciones.** Abierta, para el contador: no relevado; ¿hace falta algún campo en el comprobante?
11. **Nueva: alcance de la RG 5866 para un instituto.** La norma habla de enseñanza programática y extraprogramática y de "comprobantes separados por actividad comprendida o no" en los niveles primaria y secundaria. Abierta, para el contador: si carreras con título oficial de nivel superior y cursos libres quedan en "otros conceptos"/actividad no comprendida y si exige comprobantes separados. Para Gabriel: mapeo de `FeeType` a rubro (propuesto en F20.3).
12. **Nueva: facturación mensual consolidada.** La RG 5866 permite un comprobante mensual por cliente. Se mantiene la decisión 2 (se emite al cobrar, que cumple el plazo porque se emite como máximo cuando se percibe el precio). Para Gabriel y contador: si se quiere consolidar por mes como opción futura.
