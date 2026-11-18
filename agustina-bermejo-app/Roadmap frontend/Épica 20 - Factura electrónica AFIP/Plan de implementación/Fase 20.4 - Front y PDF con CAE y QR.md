---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada
---

# Fase 20.4 — Front y PDF con CAE y QR

Parte de [[Plan de implementación - Factura electrónica AFIP]]. Todo diseño de pantalla pasa por `ux-advisor` y los mockups van como Artifact (protocolo del proyecto; el mockup se arma antes de implementar y esta fase no lo incluye).

## Depende de

[[Fase 20.1 - Modelo fiscal y configuración por instituto]] a [[Fase 20.3 - Emisión al cobrar y notas de crédito fiscales]] (endpoints). Front por módulo de la Fase 3 F1 (`GET /me/modules` para esconder lo fiscal). **Sin resolver al terminar:** envío del PDF por email al alumno (no pedido; fuera de alcance).

## Flujos (funcional)

- **Director**: pantalla "Facturación electrónica" (dentro de Configuración): datos fiscales, certificado (con fecha de vencimiento y aviso a 30 días), ambiente, botón "Probar conexión", estado del módulo.
- **Administrativo/Director**: bandeja "Comprobantes fiscales": lista con filtros (estado, fechas), pendientes, rechazados con motivo y botón "Reintentar"; descarga del PDF; resumen de pendientes en `AdministrativoFacturacion.jsx`.
- **Perfil del alumno** (staff): bloque "Responsable de pago" (alumno por defecto; alta de padre, madre o empresa) y lista de sus comprobantes fiscales.
- **Alumno**: en `AlumnoPagos` y `AlumnoPagoDetalle`, cada cuota pagada muestra "Descargar comprobante" cuando hay documento `AUTHORIZED`, o "Comprobante en proceso" si está pendiente. Solo ve los suyos o donde es responsable.
- **PDF**: emisor (razón social, CUIT, domicilio, condición, inicio de actividades, leyenda de incorporación a la enseñanza oficial), tipo y letra, punto de venta y número, fecha, receptor, líneas, importes (con IVA contenido en B, exento marcado, leyenda "IVA EXENTO" en C de emisor exento), líneas agrupadas por rubro (programática, extraprogramática, otros), alumno beneficiario y responsable de pago por separado, moneda y cotización si es USD, CAE y vencimiento, QR de AFIP; NC con referencia a la factura original.

Criterios de aceptación:
- Dado el módulo apagado, entonces no hay menú, rutas ni bloques fiscales, ni "Descargar comprobante".
- Dado un documento `AUTHORIZED`, cuando se descarga, entonces el PDF contiene CAE, vencimiento y un QR que decodifica al JSON de AFIP con `tipoCodAut: "E"`, y el importe y número coinciden con el documento.
- Dado un documento `REJECTED`, entonces la bandeja muestra el motivo y "Reintentar" lo vuelve a `PENDING_CAE`.
- Dado un alumno, entonces no puede descargar el comprobante de otro (404).
- Dado un comprobante en USD, entonces el PDF muestra la moneda `USD` y la cotización, y el QR lleva `moneda: "DOL"` y `ctz` igual al `exchangeRate` del documento.
- Dado un comprobante con líneas de distinto rubro, entonces el PDF las agrupa en programática, extraprogramática y otros.
- Dado un certificado a menos de 30 días de vencer, entonces la pantalla de configuración lo avisa.

## Patrón de diseño usado

- **Template Method** (o composición de bloques) para el PDF: `FiscalPdfRenderer` arma encabezado, receptor, líneas, totales y pie; `A/B/C` y NC cambian solo bloques de totales y referencia. Se usa PDFBox (ya en el pom).
- **Value Object** `AfipQrPayload` que construye el JSON y la URL base64 (`moneda` `PES`/`DOL`, `ctz` 1 para pesos); no se persiste, se calcula del documento.
- Front: reutiliza los componentes de la lista de facturas y de ajustes del proyecto (`docs/context/components.md` del repo se consulta al armar el mockup: lista de comprobantes sobre el componente de tabla existente, estados con el badge existente, "Reintentar" con el botón existente). Componente nuevo solo si no existe equivalente, justificado en el mockup.

## Contrato y componentes

- Backend: `GET /fiscal/documents/{id}/pdf` (staff) y `GET /me/fiscal-documents/{id}/pdf` (alumno), `application/pdf`; librería de QR (por ejemplo ZXing) agregada al pom.
- Front: página `FiscalSettings`, página `FiscalDocuments`, bloque `PaymentResponsibleCard`, bloque `FiscalDocumentsList` reutilizado en perfil y en `AlumnoPagoDetalle`. Estados traducidos al castellano: PENDING_CAE "En proceso", AUTHORIZED "Emitido", REJECTED "Rechazado", FAILED_CONFIG "Requiere configuración". Montos con el formateador único de la Fase 18.4.

## Repositorios / migración

Sin migración. Sin tablas nuevas; el PDF se genera al pedirlo (no se guarda). Si el instituto pide conservarlo, se agrega almacenamiento más adelante (el comprobante legal es el dato en AFIP).

## Tests

Backend: `AfipQrPayloadTest` (JSON y base64 contra el ejemplo oficial), `FiscalPdfRendererTest` (A, B, C y NC: contiene CAE, número y totales; USD con cotización; leyenda de oficialidad y rubros), autorización del endpoint (alumno ajeno 404, módulo apagado 404). Front (Vitest): pantalla de configuración oculta sin módulo; bandeja con filtros y reintento; botón del alumno según estado.

## Verificación

`verify` y tests del front; abrir el PDF generado y escanear el QR con el lector de AFIP; probar en homologación el recorrido completo (configurar, cobrar, ver CAE, descargar); revisar en modo oscuro y a ancho de móvil.
