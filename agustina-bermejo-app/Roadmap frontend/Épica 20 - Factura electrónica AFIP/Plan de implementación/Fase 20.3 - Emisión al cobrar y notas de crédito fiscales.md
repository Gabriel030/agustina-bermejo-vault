---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada
---

# Fase 20.3 — Emisión al cobrar y notas de crédito fiscales

Parte de [[Plan de implementación - Factura electrónica AFIP]] (contexto, decisiones 2 y 3 y preguntas abiertas en el plan).

## Depende de

[[Fase 20.1 - Modelo fiscal y configuración por instituto]], [[Fase 20.2 - Puerto y adaptador AFIP]], Épica 18 18.4 (billing con `Money`) y 18.8 (ShedLock). **Sin resolver al terminar:** cómo se cobra el USD para fijar `settledInSameCurrency` (pregunta 1, Gabriel), NC de saldos sin factura origen y sobrepago (pregunta 2, contador), cobros entre el 1/7/2026 y la activación (pregunta 5), pantallas (20.4).

## Flujos (funcional)

1. **Cobro**: se registra un pago CONFIRMED por cualquier camino. Si el módulo está activo, se crea un `FiscalDocument` `PENDING_CAE` por cada receptor y, poco después, el job lo envía y queda `AUTHORIZED` con CAE.
2. **Tipo de comprobante** (según `FiscalSettings.taxCondition` y receptor):
   - Monotributo o exento: C (RG 1415 art. 16). Sin IVA. Un emisor `EXENTO` con una línea no oficial deja el documento `FAILED_CONFIG`.
   - Responsable inscripto: A si el receptor es responsable inscripto con CUIT (receptor monotributista con CUIT: A o B según lo que devuelva `FEParamGetCondicionIvaReceptor` para la clase, a validar con contador); si no, B. Un instituto con oferta oficial y no oficial es responsable inscripto: las líneas oficiales van en `ImpOpEx`. Cada línea es exenta si la oferta de la invoice es `official`, y gravada al 21% si no (IVA incluido en el precio: neto = precio / 1,21). Alícuota configurable en `FiscalSettings` en una fase posterior; por ahora constante (21%).
3. **Concepto y fechas**: servicios; `FchServDesde`/`FchServHasta` = mes de `Invoice.period`. `issueDate` = fecha del cobro si está dentro de los 10 días del envío y no es anterior al último comprobante autorizado del tipo y punto de venta; si no, `CbteFch` nulo (hoy). `FchVtoPago` = el mayor entre la fecha del cobro y la fecha efectiva (error 10036). Una alerta si un documento supera 5 días `PENDING_CAE`: se acerca la ventana de 10 días.
   - **Moneda**: `currency` del comprobante = la del pago (`ARS`→`PES`, `USD`→`DOL`). En USD, `settledInSameCurrency` sale del método de pago según la definición de Gabriel (pregunta 1); por defecto, `CASH` y `TRANSFER` en USD = `true`. Con `true` no se envía cotización; después de autorizar se guarda `exchangeRate` en el documento.
   - **Rubro y leyenda (RG 5866)**: cada línea se clasifica en `PROGRAMMATIC`, `EXTRAPROGRAMMATIC` u `OTHER`. Propuesta, a confirmar con Gabriel y contador: `RECURRING_FEE` y `ENROLLMENT_FEE` de oferta oficial = `PROGRAMMATIC`; de curso no oficial = `EXTRAPROGRAMMATIC`; `EXAM_RIGHT`, `RETAKEN_SUBJECT_FEE`, `DEGREE_ISSUANCE`, `ADMINISTRATIVE_FEE`, `SUBSCRIPTION_FEE` = `OTHER`. La descripción de la línea incluye el período y el alumno (beneficiario), distinto del receptor cuando paga otro responsable.
4. **AFIP no responde o rechaza**: sigue `PENDING_CAE` con reintento (backoff 1 min, 5 min, 30 min, 2 h, luego cada 6 h); si AFIP rechaza con observación, pasa a `REJECTED` y aparece en la bandeja (20.4). Nunca bloquea ni revierte el cobro.
5. **Nota de crédito fiscal**: cuando se crea una `CreditNote` interna con `sourceInvoices` que ya tienen `FiscalDocument` `AUTHORIZED`, se crea un `FiscalDocument` `CREDIT_NOTE` (mismo tipo A/B/C que la factura original, mismo receptor) asociado a la original, por el monto de la nota. Se emite dentro de los 15 días corridos desde el hecho (la baja); `PeriodoAsoc` no se usa. La NC copia receptor, moneda, tipo de IVA y rubro por línea de la factura original y puede ser parcial. Cubre bajas voluntarias (`EnrollmentWithdrawalCreditService.java:79`), la nota por egreso con pago anual (18.10 decisión b) y becas retroactivas. Si la nota interna no tiene origen fiscal (`ADMINISTRATIVE_CORRECTION`/`OTHER` sin invoices), **no se emite NC** (pregunta 2 del plan).
6. **Consumo de saldo** (`CREDIT_BALANCE`): emite factura solo por la porción del saldo respaldada por NC fiscal (`CreditNote.fiscalizedAmount`, que crece cuando una NC fiscal queda `AUTHORIZED` y baja al consumirse); el resto no factura porque su factura original sigue vigente. Evita facturar dos veces el mismo dinero. A validar con contador.
7. **Recargo por mora**: va dentro de la línea de la cuota con el mismo tratamiento de IVA que el principal; no genera nota de débito (pregunta 4).

Criterios de aceptación:
- Dado un pago manual, un comprobante aprobado o un webhook de Mercado Pago, con módulo activo, entonces existe exactamente un `FiscalDocument` por (pago, receptor), con una línea por asignación.
- Dado el mismo pago procesado dos veces (webhook repetido), entonces no se crea un segundo documento (índice único).
- Dado un pago `REJECTED`, entonces no hay documento.
- Dado un pago con invoices de dos alumnos con responsables distintos, entonces dos documentos.
- Dado el módulo apagado, entonces `RegisterPaymentService` funciona igual y no hay documentos.
- Dado un pago cuyo envío da timeout y luego AFIP lo había autorizado, entonces el reintento recupera el CAE con `findAuthorized` y no emite un segundo número.
- Dado un instituto responsable inscripto, una línea de carrera oficial y una de curso no oficial en el mismo pago, entonces `ImpOpEx` = línea oficial, `ImpNeto`/`ImpIVA` = línea gravada y el total cuadra.
- Dado un cobro en USD en efectivo, entonces el documento sale con `MonId=DOL`, `CanMisMonExt=S`, importes en USD y `exchangeRate` guardado tras autorizar.
- Dado un cobro anterior a `fiscalStartDate`, entonces no hay documento.
- Dado un `PENDING_CAE` con `issueDate` fuera de la ventana de 10 días, entonces se envía con fecha de hoy y `FchVtoPago` no queda anterior.
- Dado un saldo con `fiscalizedAmount` 0 consumido por `CREDIT_BALANCE`, entonces no se crea factura; dado uno con `fiscalizedAmount` igual al saldo, entonces sí, por ese monto.
- Dada una cuota con recargo por mora pagada, entonces una sola línea, mismo IVA que el principal y sin nota de débito.
- Dado un emisor `EXENTO` con una línea no oficial, entonces `FAILED_CONFIG` y nada se envía.
- Dada una baja con cuotas futuras pagas, entonces se emite una NC fiscal asociada a esas facturas por el monto de la nota.

## Patrón de diseño usado

- **Transactional Outbox propio** (`fiscal_document` PENDING_CAE insertado en la transacción del pago). No reutiliza el Event Publication Registry de la Fase 3 por las razones del plan (numeración serializada, estado visible, regla de M1). Mismo patrón que la decisión de infraestructura "Outbox para notificaciones", con tabla específica.
- **Strategy** para el tipo y el IVA: `VoucherPolicy` con `MonotributoPolicy`, `RegisteredTaxpayerPolicy`, `ExemptPolicy`; `VoucherPolicyFactory` elige según `taxCondition`. Cada una decide tipo, desglose y `CondicionIVAReceptorId`. Evita ifs por condición fiscal repartidos (criterio de la skill de patrones: variantes de una regla de negocio).
- **Port/Adapter** (de 20.1/20.2): el requester y el módulo apagado.
- **Null Object**: `NoOpFiscalDocumentRequester` cuando el módulo está apagado.

## Entidades y contrato

- Puerto en billing: `FiscalDocumentRequester.onPaymentConfirmed(Payment)` y `onCreditNoteCreated(CreditNote)`. `RegisterPaymentService` lo llama después de `lockedInvoices.forEach(...)` (`RegisterPaymentService.java:121`) y `CreditNoteService.createFor` al crear la nota. Implementación real: `CreateFiscalDocumentsService`.
- `FiscalDocument`: `kind` (`INVOICE`/`CREDIT_NOTE`), `payment` (nullable en NC), `creditNote` (nullable), `associatedDocument` (self FK), `receiver*` (copia inmutable de tipo y número de documento, nombre, condición, domicilio), `voucherType`, `salesPoint`, `voucherNumber`, `issueDate`, `currency`, `netAmount`, `vatAmount`, `exemptAmount`, `total` (`Money`), `status`, `cae`, `caeExpiresAt`, `attempts`, `nextAttemptAt`, `lastError`, `blockedReason`. Los datos del receptor y del emisor se **copian** al documento: un comprobante autorizado no cambia si después cambia el perfil.
- `FiscalDocumentLine`: `allocation` (FK a `PaymentAllocation`), `description` (tipo de cuota, período, alumno, carrera o curso), `category`, `official`, `net`, `vat`, `exempt`.
- Endpoints (guard del módulo): `GET /fiscal/documents?status=&from=&to=` (Administrativo, Director), `GET /fiscal/documents/{id}`, `POST /fiscal/documents/{id}/retry` (Director; solo `REJECTED` y `PENDING_CAE`), `GET /students/{id}/fiscal-documents`, `GET /me/fiscal-documents` (alumno: solo los suyos o donde es responsable).

## Servicios

```
EmitPendingFiscalDocumentsJob (ShedLock, cada minuto):
  por (salesPoint, voucherType): lock de fila en fiscal_settings
    docs = PENDING_CAE con nextAttemptAt <= ahora, orden por id
    para cada doc:
      number = lastAuthorizedNumber + 1  (o doc.voucherNumber si ya se había intentado)
      doc.voucherNumber = number; guardar y commit    // antes de enviar
      existing = findAuthorized(type, number)
      si existing coincide: marcar AUTHORIZED con su CAE
      si no: authorize(request)
        Authorized -> AUTHORIZED, cae
        Rejected   -> REJECTED, observaciones
        Unavailable -> attempts++, nextAttemptAt con backoff
        Configuration -> blockedReason, sin consumir intentos
    una falla de un doc no frena a los demás; log por doc
```

El número se persiste **antes** de enviar: si el proceso cae a mitad, el reintento usa el mismo número y recupera con `findAuthorized` en vez de saltar numeración.

## Repositorios / excepciones

`FiscalDocumentRepository` (`findDue`, `existsByPaymentIdAndReceiverKey`, `findByCreditNote...`). Excepciones: `FiscalDocumentNotRetryableException` (Conflict).

## Migración

```sql
CREATE TABLE fiscal_document (
  id BIGSERIAL PRIMARY KEY, kind VARCHAR(15) NOT NULL, payment_id BIGINT REFERENCES payment(id),
  credit_note_id BIGINT REFERENCES credit_note(id), associated_document_id BIGINT REFERENCES fiscal_document(id),
  receiver_key VARCHAR(40) NOT NULL, receiver_doc_type INT NOT NULL, receiver_doc_number VARCHAR(20),
  receiver_name VARCHAR(200) NOT NULL, receiver_tax_condition VARCHAR(30) NOT NULL, receiver_address VARCHAR(300),
  voucher_type INT NOT NULL, sales_point INT NOT NULL, voucher_number BIGINT, issue_date DATE,
  currency VARCHAR(3) NOT NULL, settled_in_same_currency BOOLEAN NOT NULL DEFAULT TRUE, exchange_rate NUMERIC(18,6), net_amount NUMERIC(12,2) NOT NULL, vat_amount NUMERIC(12,2) NOT NULL,
  exempt_amount NUMERIC(12,2) NOT NULL, total NUMERIC(12,2) NOT NULL, status VARCHAR(20) NOT NULL,
  cae VARCHAR(14), cae_expires_at DATE, attempts INT NOT NULL DEFAULT 0, next_attempt_at TIMESTAMP,
  last_error TEXT, blocked_reason VARCHAR(40), created_at TIMESTAMP NOT NULL, updated_at TIMESTAMP NOT NULL);
CREATE UNIQUE INDEX uq_fiscal_document_payment_receiver ON fiscal_document(payment_id, receiver_key) WHERE kind = 'INVOICE';
CREATE UNIQUE INDEX uq_fiscal_document_credit_note ON fiscal_document(credit_note_id) WHERE kind = 'CREDIT_NOTE';
CREATE UNIQUE INDEX uq_fiscal_document_number ON fiscal_document(sales_point, voucher_type, voucher_number) WHERE voucher_number IS NOT NULL;
CREATE INDEX ix_fiscal_document_due ON fiscal_document(status, next_attempt_at);
ALTER TABLE credit_note ADD COLUMN fiscalized_amount NUMERIC(12,2) NOT NULL DEFAULT 0;
CREATE TABLE fiscal_document_line (
  id BIGSERIAL PRIMARY KEY, fiscal_document_id BIGINT NOT NULL REFERENCES fiscal_document(id),
  payment_allocation_id BIGINT REFERENCES payment_allocation(id), description VARCHAR(300) NOT NULL,
  category VARCHAR(20) NOT NULL, official BOOLEAN NOT NULL, net NUMERIC(12,2) NOT NULL, vat NUMERIC(12,2) NOT NULL, exempt NUMERIC(12,2) NOT NULL);
```

## Observabilidad

Un log por transición (`INFO` autorizado, `WARN` rechazado y reintento, `ERROR` configuración) con `documentId`, `paymentId`, tipo y número. Métricas: `fiscal.documents.pending`, `fiscal.documents.rejected`, edad del pendiente más viejo, y alerta si el más viejo supera 1 h. Para soporte: la bandeja de 20.4 muestra `lastError` y `attempts`.

## Tests

Unitarios: cada `VoucherPolicy` (monotributo C; RI con A/B; mezcla oficial y no oficial; redondeo HALF_UP; total cuadra). Integración con el fake: los tres caminos de cobro generan documento; duplicado no genera segundo; USD no se envía; módulo apagado no genera; reintento con timeout recupera CAE; numeración correlativa con dos documentos concurrentes; NC por baja asociada a la factura original; una excepción no frena a los demás. Un test `RegisterPaymentService` existente sigue verde sin el módulo (caracterización).

## Verificación

`verify`; en homologación: pagar una cuota por cada camino y ver el CAE; cortar la red y ver `PENDING_CAE` con reintento; dar de baja con cuota futura paga y ver la NC; confirmar en consulta de AFIP que la numeración no tiene saltos.
