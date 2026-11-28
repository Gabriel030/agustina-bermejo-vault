---
proyecto: agustina-bermejo-app
tipo: spec
epica: E20
fecha: 2026-11-28
estado: propuesta para aprobación de Gabriel; sin código
---

# Épica 20 — Brecha y rebanadas (28-nov)

Investigación de solo lectura sobre `origin/develop` (c4bf330eb). Fuentes: [[Épica 20 - Factura electrónica AFIP]], [[Plan de implementación - Factura electrónica AFIP]], las cuatro fases ([[Fase 20.1 - Modelo fiscal y configuración por instituto]] a [[Fase 20.4 - Front y PDF con CAE y QR]]) y el código. No se buscó nada en la web: lo que la spec no cubre del lado de AFIP/ARCA está en la sección 3 como pregunta.

## 1. Estado real

Avance: **0 %**. Lo único que existe es el interruptor: `FeatureCode.FISCAL_INVOICING` (`platform/model/FeatureCode.java`) y su flag en `GET /me/modules` (`MyModulesResponse`, `availableWithBilling`). No hay CUIT, certificado, `FiscalDocument`, cliente WSAA/WSFE ni pantalla (`git grep -iw 'afip|cuit|cae|wsfe'` sobre `backend/src/main/java` y `frontend/src` no da nada fiscal).

| Fase de la spec | Estado |
|---|---|
| 20.1 Modelo fiscal y configuración por instituto | FALTA (solo el `FeatureCode`) |
| 20.2 Puerto y adaptador AFIP (WSAA, WSFEv1, fake) | FALTA |
| 20.3 Emisión al cobrar y notas de crédito fiscales | FALTA |
| 20.4 Front y PDF con CAE y QR | FALTA (ZXing y PDFBox ya están en el `pom.xml` por el certificado de egreso de E21; faltan SOAP y BouncyCastle para el CMS de WSAA) |

### La spec quedó vieja contra el código (re-verificar antes de implementar)

El "contexto verificado" del plan es del 3-oct sobre `b3a322a` y el motor de facturación se reescribió después. Lo que ya no vale:
- **El enganche de cobro.** `RegisterPaymentService` y `ApprovePaymentReceiptService` ya no existen. Hoy los cobros pasan por `billing/payment/usecase/*` (`RegisterCashPaymentService`, `RegisterAnnualUpfrontCashPaymentService`, `RecordMpWebhookEventService`) y `billing/payment/service/*` (`CashPaymentOperationRunner`, `ApprovedPaymentRegistrationAdapter`, `BankTransferReceiptReviewer`). Hay que encontrar el punto único donde el pago queda `CONFIRMED` antes de insertar el `FiscalDocument` en la misma transacción.
- **`Money` y `Currency`.** El plan dice que billing no usa `Money` (18.4 pendiente). Ya lo usa (`Payment` tiene `Currency` y `NonNegativeMoney`).
- **Notas de crédito.** `CreditNote` pasó a `billing/note/*` (v2). La regla de `fiscalizedAmount` y el consumo de saldo hay que remapearlos.
- **Numeración de migraciones.** La última migración es V512, no V78. Usar `scripts/next-migration.sh`.
- **Normativa fechada hacia adelante.** La spec cita el manual WSFEv1 v4.8 con revisión del 1/12/2026 y la RG 5866/2026 (BO 29/06/2026, obligatoria desde 1/7/2026). Hay que revalidarlas con el contador antes de fijar umbrales y leyendas, porque la spec misma marca varias como "a validar".
- **Dependencia con el corte.** La emisión fiscal solo ocurre con billing en FULL. Sin E19-10 (corte) no hay cobro que facturar, y la Épica 29 §4 la deja afuera del primer despliegue.

## 2. Qué trae la spec del lado de AFIP

Cubierto por el plan: autenticación WSAA (ticket de 12 horas, se cachea, un solo `LoginCms`), WSFEv1 (`FECompUltimoAutorizado`, `FECAESolicitar`, `FECompConsultar`, cotización y condición de IVA del receptor), ambientes de homologación y producción, tipos de comprobante A/B/C y sus notas de crédito, `CondicionIVAReceptorId`, moneda extranjera (`CanMisMonExt`), fechas (ventana de 10 días), QR, idempotencia por consulta previa, certificado y clave cifrados con AES-GCM y clave maestra por variable de entorno.

**Lo que la spec no cubre** (va como pregunta en la sección 3):
1. El trámite ante ARCA: alta del punto de venta para web services, delegación del servicio de facturación electrónica al certificado, y quién tiene la clave fiscal del instituto.
2. Cómo se obtiene el certificado: la spec dice "sube certificado y clave" pero no define si el sistema genera el par de claves y el pedido de firma (CSR) o si el contador sube ambos.
3. Certificado de homologación (pruebas) vs. producción: quién y cuándo.
4. Cuándo y cómo se pasa de homologación a producción para el primer instituto, y con qué CUIT de prueba.
5. Qué pasa con lo cobrado entre el 1/7/2026 y la activación (la spec ya lo deja fuera de alcance hasta que opine el contador).

## 3. Rebanadas propuestas

Tamaños y criterios de revisión como en la nota de la E12. **Todas las de backend tocan plata o credenciales: revisión Opus de negocio**, las de seguridad (S1) también la revisión de seguridad. Identificadores en inglés, cero comentarios, textos de usuario en castellano. Todo bajo `billing/fiscal/` y con regla ArchUnit: ningún import de SOAP o AFIP fuera de `billing/fiscal/infrastructure/`. Antes de S5 hay que cerrar el enganche (primer ítem de la sección 1).

### E20-S1 — Configuración fiscal del instituto y guarda del módulo (A, M, migración, seguridad)

`FiscalSettings` (CUIT con dígito verificador, razón social, condición `MONOTRIBUTO | RESPONSABLE_INSCRIPTO | EXENTO`, domicilio fiscal, punto de venta, inicio de actividades, ambiente, leyenda de incorporación a la enseñanza oficial, `fiscalStartDate`), certificado y clave cifrados (AES-GCM, clave maestra por variable de entorno, nunca se devuelven ni se loguean). `@RequiresModule` para `FISCAL_INVOICING` que exige billing. Endpoints `/fiscal/settings` del Director.
- Dado el módulo apagado, cuando se llama a `/fiscal/*`, entonces 404.
- Dado un CUIT con dígito verificador inválido, cuando se guarda, entonces 400 `InvalidTaxIdException`.
- Dada una configuración guardada, cuando se lee por API, entonces la clave privada y el certificado nunca aparecen en la respuesta ni en los logs.
- Dada la clave maestra ausente al arrancar con el módulo activo, entonces el módulo queda en `FAILED_CONFIG` sin tirar la aplicación.

### E20-S2 — Responsable de pago y oferta oficial (A, M, migración)

`PaymentResponsible` por alumno (por defecto el alumno con DNI; opcional `PERSON` o `COMPANY` con CUIT, condición IVA y razón social) y parámetro `official` en carrera (por defecto verdadero) y curso (por defecto falso), editables. Endpoints de staff; el bloque de pantalla va en S9.
- Dado un alumno sin responsable cargado, entonces el receptor es el propio alumno con su DNI.
- Dada una empresa como responsable, cuando falta el CUIT o la condición de IVA, entonces 400.
- Dada una carrera nueva, entonces `official=true`; dado un curso nuevo, `official=false`.

### E20-S3 — Puerto fiscal, fake y ticket WSAA (A, L)

Interfaz `FiscalAuthorityClient`, `FakeFiscalAuthorityClient` (numeración en memoria, CAE ficticio, usado por los tests y por el perfil local) y `WsaaTicketProvider` (firma CMS con BouncyCastle, caché hasta unos minutos antes de vencer, lock para no pedir dos tickets a la vez). Sin llamar a ARCA real todavía.
- Dado un ticket vigente, cuando se piden dos CAE seguidos, entonces se hace un solo `LoginCms`.
- Dado un certificado vencido, cuando se intenta autenticar, entonces `FiscalConfigurationException` sin llamar a la red.
- Dado el fake, cuando se piden tres comprobantes del mismo tipo y punto de venta, entonces los números son correlativos.

### E20-S4 — Adaptador WSFEv1 contra homologación (A, L)

`AfipFiscalAuthorityClient`: `FECompUltimoAutorizado`, `FECAESolicitar`, `FECompConsultar`, `FEParamGetCotizacion`, `FEParamGetCondicionIvaReceptor`; mapeo a `Authorized | Rejected`; idempotencia por consulta previa (ante timeout, `FECompConsultar` antes de reenviar). "Probar conexión" (`POST /fiscal/settings/test`). Requiere el certificado de homologación (pregunta 2).
- Dado un certificado válido en homologación, cuando se prueba la conexión, entonces responde `ok` y el último número autorizado.
- Dado un timeout tras `FECAESolicitar`, cuando se reintenta, entonces consulta primero y devuelve el CAE del comprobante ya autorizado sin emitir otro número.
- Dado un resultado `R`, entonces devuelve `Rejected` con las observaciones y no lanza excepción de infraestructura.

### E20-S5 — Emisión al cobrar: `FiscalDocument` y outbox (A, L, plata)

Sobre el enganche de cobro ya re-verificado: `FiscalDocumentRequester` (con implementación "módulo apagado" que no hace nada) inserta el `FiscalDocument` en `PENDING_CAE` en la misma transacción del pago, uno por (pago, receptor) con una línea por asignación. Clasificador de comprobante (A/B/C según emisor y receptor, línea exenta o gravada según `official`, rubro programático/extraprogramático/otros). Job con ShedLock y un envío a la vez por (punto de venta, tipo). Un pago nunca falla ni se demora por AFIP.
- Dado un pago manual, un comprobante aprobado o un webhook de Mercado Pago con módulo activo, entonces existe exactamente un `FiscalDocument` por (pago, receptor).
- Dado el mismo pago procesado dos veces, entonces no se crea un segundo documento (índice único).
- Dado un pago `REJECTED`, o anterior a `fiscalStartDate`, o con el módulo apagado, entonces no hay documento y el pago funciona igual.
- Dado un instituto responsable inscripto con una línea oficial y otra no oficial en el mismo pago, entonces la oficial va como exenta, la otra gravada al 21 % y el total cuadra.
- Dado un emisor `EXENTO` con una línea no oficial, entonces `FAILED_CONFIG` y no se envía nada.

### E20-S6 — Moneda extranjera y fechas del comprobante (A, M, plata)

`MonId=DOL` con `CanMisMonExt=S` (cobro cancelado en la misma moneda: efectivo, transferencia o tarjeta en dólares) o `N` con `MonCotiz` de `FEParamGetCotizacion` (pasarela en pesos); `CbteFch` según la ventana de 10 días y el último comprobante; `FchVtoPago` no anterior. La cotización se guarda y se muestra, nunca se convierte entre monedas.
- Dado un cobro en USD en efectivo, entonces `MonId=DOL`, `CanMisMonExt=S`, importes en USD y la cotización guardada tras autorizar.
- Dado un cobro en USD por Mercado Pago, entonces `CanMisMonExt=N` y la cotización dentro del rango permitido.
- Dado un pendiente con la fecha fuera de la ventana de 10 días, entonces se envía con la fecha de hoy y el vencimiento no queda anterior.

### E20-S7 — Notas de crédito fiscales y saldo a favor (A, L, plata)

Cuando una `CreditNote` interna con facturas origen ya autorizadas se crea, se crea un `FiscalDocument` de nota de crédito, misma letra y mismo receptor, asociado a la original, dentro de los 15 días del hecho. `CreditNote.fiscalizedAmount` rastrea qué parte del saldo quedó respaldada, y solo esa parte genera factura al consumirse con `CREDIT_BALANCE`. La baja devuelve el dinero respaldado por una nota fiscal (respuesta de Gabriel a la pregunta 2).
- Dada una baja con cuotas pagas, cuando se emite la nota interna, entonces existe una nota fiscal asociada a la factura original por el monto devuelto.
- Dado un saldo con `fiscalizedAmount` 0 consumido por `CREDIT_BALANCE`, entonces no se crea factura; con `fiscalizedAmount` igual al saldo, sí, por ese monto.
- Dada una nota interna sin factura origen, entonces no se emite nota fiscal y queda registrado el motivo.

### E20-S8 — Pantalla "Facturación electrónica" del Director (C, M)

Configuración fiscal, certificado con fecha de vencimiento y aviso a 30 días, ambiente, "Probar conexión", estado del módulo. Mockup nuevo, `ux-advisor`.
- Dado el módulo apagado, entonces no hay menú ni ruta fiscal.
- Dado un certificado a menos de 30 días de vencer, entonces la pantalla lo avisa.
- Dada una prueba de conexión que falla, entonces muestra el error en castellano y no pierde lo cargado.

### E20-S9 — Bandeja de comprobantes fiscales y responsable de pago (C, L)

Lista con filtros por estado y fecha, pendientes y rechazados con motivo, "Reintentar" y reintento en lote de los `FAILED`; resumen de pendientes en `AdministrativoFacturacion.jsx`; en el perfil del alumno, bloque "Responsable de pago" y sus comprobantes. Mockup nuevo.
- Dado un documento `REJECTED`, cuando el staff toca "Reintentar", entonces vuelve a `PENDING_CAE`.
- Dados 12 documentos `FAILED`, cuando usa el reintento en lote, entonces los 12 vuelven a la cola y la pantalla informa cuántos.
- Dado un alumno con empresa como responsable, entonces el perfil la muestra y permite editarla.

### E20-S10 — PDF con CAE y QR (A, M)

`FiscalPdfRenderer` (PDFBox) con emisor, receptor, líneas por rubro, importes, leyenda de oficialidad, CAE, vencimiento y QR (`AfipQrPayload` con ZXing); `GET /fiscal/documents/{id}/pdf` (staff) y `GET /me/fiscal-documents/{id}/pdf` (alumno, solo los suyos o donde es responsable).
- Dado un documento `AUTHORIZED`, cuando se descarga, entonces el PDF contiene CAE, vencimiento y un QR que decodifica al JSON esperado con importe y número iguales a los del documento.
- Dado un comprobante en USD, entonces el PDF muestra la moneda y la cotización y el QR lleva `DOL` y la misma cotización.
- Dado un alumno que pide el comprobante de otro, entonces 404.

### E20-S11 — "Descargar comprobante" en Mis pagos (B, S)

En `AlumnoPagos` y `AlumnoPagoDetalle`, cada cuota pagada muestra "Descargar comprobante" si el documento está autorizado o "Comprobante en proceso" si está pendiente.
- Dado el módulo apagado, entonces no aparece ningún comprobante fiscal.
- Dado un documento pendiente, entonces dice "Comprobante en proceso" y no ofrece descarga.

**Total: 11 rebanadas, 3 con mockup (S8, S9, S11; S11 es un agregado chico a una pantalla existente). Dependencias:** S1 → S2; S1 → S3 → S4; S2 + S4 → S5 → (S6 ∥ S7); S5 → S10; S1 → S8; S5 + S10 → S9, S11. Todo el bloque depende de billing en FULL (E19-10) para tener cobros reales, aunque S1 a S4 se pueden construir antes con el fake.

## 4. Preguntas para Gabriel

1. **¿Quién tramita ante ARCA el punto de venta y la delegación del servicio de facturación electrónica?** Recomiendo que lo haga el contador del instituto con su clave fiscal, y que el sistema solo cargue el certificado y valide con "Probar conexión". La spec no lo cubre.
2. **¿Cómo se obtiene el certificado?** Recomiendo que el sistema genere el par de claves y el pedido de firma, y que el contador solo suba el certificado ya firmado, así la clave privada no viaja nunca por mail ni chat. Y definir si hay certificado de homologación para probar antes de producción.
3. **¿Hay un instituto real esperando facturar?** La RG 5866 obliga a los institutos privados desde el 1/7/2026. Recomiendo no empezar S5 en adelante sin un instituto y un contador identificados; hasta entonces S1 a S4 (con el fake) son seguras de adelantar.
4. **Clave maestra de cifrado** (pregunta 9 de la spec): recomiendo variable de entorno por instancia, coherente con un despliegue por instituto, y alerta del certificado a 30 días con `FAILED_CONFIG`.
5. **Preguntas para el contador, no para Gabriel** (siguen abiertas en la spec): rubro de cada tipo de cobro (pregunta 11), IIBB y otras jurisdicciones (pregunta 10), qué hacer con lo cobrado entre el 1/7/2026 y la activación, y confirmar la condición real del instituto antes de configurarlo.
