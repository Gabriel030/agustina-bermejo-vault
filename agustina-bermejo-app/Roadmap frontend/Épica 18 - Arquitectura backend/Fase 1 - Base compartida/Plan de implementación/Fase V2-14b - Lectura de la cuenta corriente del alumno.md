---
proyecto: agustina-bermejo-app
tipo: fase
estado: listo para implementar
---

# Fase V2-14b — Lectura de la cuenta corriente del alumno (backend)

Parte de [[Plan de implementación - Base compartida]] (leer sus "Convenciones compartidas") y de la fase V2-14 de la [[Propuesta - Motor de facturación v2]] (§4.2, §4.9, §4.11, §8.4, §8.16). **Lectura obligatoria antes de implementar:** [[Arquitectura y patrones - Motor de facturación v2]] y [[Estrategia de pruebas - Motor de facturación v2]]. Modelo que se lee: [[Fase V2-01 - Factura, líneas, estados y cuenta corriente]] (cuenta y movimientos), V2-03 (imputación), V2-04 (pagos, reembolsos y reserva). Pantalla que lo consume: mockup [[Alumno · Cuenta corriente]] (estado "aprobado, corregido 2026-10-09 (D-238), pendiente de revisión"; el front es V2-14, otra spec). Decisiones: [[Registro de decisiones de facturación]] (D-097, D-098, D-099, D-139, D-144, D-145, D-146, D-153, D-159, D-165, D-187, D-188, D-193, D-200, D-209, D-247, D-262, D-265, D-376, D-430). **Nunca se contradicen.**

Código verificado en la rama de trabajo (`3bf64822`, 29-oct-2026), rutas relativas a `backend/src/main/java/com/red_escuela/backend/`. La última decisión del registro es D-490; las propuestas de esta fase empiezan en **D-491** y se registran al aprobar la spec.

**Valor que entrega:** el alumno (y Secretaría/Dirección) pueden ver, con una sola lectura por moneda, cuánto debe, cuánto es vencido, cuánto vence después, cuánto está en revisión, cuánto tiene a favor y cuánto de ese favor está reservado por un pedido de devolución; el extracto paginado explica cada peso con su documento (factura, nota de débito, pago, nota de crédito, reversión, devolución); y la lista "A pagar" en el orden en que se pagan. Hoy nada de esto se puede leer: solo existe `POST /students/{studentId}/current-account/allocations` (`billing/account/controller/CurrentAccountAllocationController.java:17`).

## Entregas

7 paquetes (≤100k cada uno, cada uno con una API consultable). El front (V2-14) cuenta en la fila V2-14 del Tablero, no acá.

| # | Paquete | Qué se ve al mergear | ~tokens |
|---|---|---|---|
| 1 | **14b-1** Resumen de la cuenta | `GET /me/current-account` y `GET /students/{id}/current-account`: saldo con signo, vencido, por vencer, en revisión, a favor, reservado, por moneda | 60k |
| 2 | **14b-2a** Extracto paginado: facturas, notas de débito y de crédito | `GET …/movements` con paginación por cursor, saldo corrido y el documento de cada movimiento de factura/ND/NC | 75k |
| 3 | **14b-2b** Extracto: pagos, reversiones y devoluciones | los movimientos de pago traen medio, nº de operación y estado; la reversión muestra un texto neutro al alumno | 55k |
| 4 | **14b-3** Filtros del extracto y líneas informativas | filtro por inscripción (saldo corrido oculto, D-200), tipo y fechas; factura en $0 como línea informativa (D-193) | 85k |
| 5 | **14b-4** Facturas abiertas ("A pagar") | `GET …/open-invoices`: lista plana en orden de pago, recargo bajo su cuota, pagable o no con motivo | 70k |
| 6 | **14b-5** Pestaña Pagos (condicionada a Q14b-2) | `GET /me/payments` gana "a qué se aplicó", fecha de aprobación y motivo de rechazo (campos aditivos) | 50k |
| 7 | **14b-6** Escenarios integrales, rendimiento y contrato | historia de 14 meses con reloj simulado, ledger de 5.000 movimientos medido, snapshot OpenAPI y `oasdiff` | 60k |

## Depende de

| Paquete | Necesita | Estado | Nota |
|---|---|---|---|
| 14b-1 | V2-01b (`StudentCurrentAccount`, `CurrentAccountEntry`), V2-03 (`unallocatedCreditAmount` consistente), V2-04c2b (reserva por reembolso pendiente, `ReservedAccountCredit`) | **todo en develop** | `StudentCurrentAccountService.reservedCreditOf` (`billing/account/service/StudentCurrentAccountService.java:41`), `PendingRefundReservedAccountCredit` (`billing/payment/service/`) |
| 14b-2a, 14b-2b | 14b-1 (DTO de moneda y reglas de roles) | | 2b necesita las clases de pago/reembolso de `billing.payment` |
| 14b-3 | 14b-2a, 14b-2b | | usa `ix_invoice_line_program_enrollment` / `ix_invoice_line_course_enrollment`, `ix_payment_allocation_source_entry`, `ix_credit_note_invoice` (ya existen) |
| 14b-4 | 14b-1 | | reutiliza `OpenInvoiceView` (`billing/account/domain/OpenInvoiceView.java`) y la consulta de abiertas ordenadas (`InvoiceRepository.java:47-56`) |
| 14b-5 | 14b-2b y Q14b-2 respondida | | |
| 14b-6 | 14b-1…14b-4 | | |
| Front V2-14 | 14b-1, 14b-2a/2b, 14b-3, 14b-4 (y 14b-5 si Q14b-2 = sí) | | el mockup no se codifica hasta que el contrato esté mergeado |

**Lo que esta fase completa de fases anteriores:** V2-01 declaró que "el extracto filtrable por inscripción es de V2-14/V2-15" (D-145 `parcial (V2-14)`); acá se entrega la lectura. D-187, D-188, D-193 y D-200 pasan de `no implementada (V2-14)` a implementada en su parte de backend.

**Queda sin resolver al terminar:** la pantalla (V2-14 front), el pago de facturas por selección ("Pagar hasta acá", V2-04b) que ya tiene su propio contrato, la oferta de pago anual del banner (V2-08, su spec no existe), el estado de pago por inscripción (D-146) que ya expone `GET /me/enrollment-payment-status` y se consume tal cual, la pantalla de Secretaría (V2-15) que usará los endpoints de staff.

## Contexto verificado

- **Existe y se reutiliza:** `StudentCurrentAccount` (saldo `balance` con lado `OWES/ZERO/IN_FAVOR`, `unallocatedCreditAmount`, `lastEntrySequence`; `billing/account/domain/StudentCurrentAccount.java:41-74`), `CurrentAccountEntry` inmutable con `entryType`, `direction`, `amount`, `runningBalance`, `effectiveDate`, `recordedAt`, `concept` y las cinco referencias a su documento (`invoiceId`, `paymentId`, `creditNoteId`, `refundId`, `compensatesEntryId`; `…/CurrentAccountEntry.java:36-105`), `CurrentAccountEntryRepository` (hoy sin lectura paginada: solo `findByStudentCurrentAccountIdOrderBySequenceNumberAsc`, que trae todo), `StudentCurrentAccountRepository.findIdsByStudentId` (cuentas de un alumno), `StudentCurrentAccountService.reservedCreditOf` y `creditAvailableForAllocation`, `PaymentAllocationSource` (`credit_entry_id` → qué pago/NC financió cada imputación, D-376).
- **Lo que ya lee `/me/…` en facturación y NO se duplica:** `GET /me/credit-balance?currency=` (`billing/payment/controller/StudentCreditBalanceController.java:27`: crédito sin imputar, reservado y disponible, con **default ARS**), `GET /me/payments` (`StudentPaymentController.java:69`), `GET /me/credit-notes` (`CreditNoteController.java:56`), `GET /me/refunds`, `GET /me/refund-requests`, `GET /me/enrollment-payment-status` (`MeInvoiceController.java:104`: estado por inscripción, D-146), `GET /me/program-enrollments/{id}/invoices` y `/me/course-enrollments/{id}/invoices` (facturas **por inscripción**, `MeInvoiceController.java:92-102`), `GET /me/invoices/{id}/price-breakdown`.
- **Lo que NO existe:** ningún `GET` de `current-account`; ningún listado de facturas abiertas **de toda la cuenta** (los de `/me/…/invoices` son por inscripción y no cubren los cargos sueltos del mockup: derecho de examen, `SUELTO`); ninguna paginación en el backend (no hay `Page` ni cursor en ningún controller: grep `Pageable` solo aparece en repositorios); ningún endpoint de staff con el saldo de la cuenta (`GET /students/{id}/credit-balance` devuelve solo el crédito).
- **Índices que ya cubren la lectura (no hace falta migración):** `uk_current_account_entry_sequence (student_current_account_id, sequence_number)` (`V91__billing_v2_invoice_and_current_account.sql:254`) sirve la página hacia atrás por `sequence_number desc`; `ix_current_account_entry_account_effective_date`; `ix_invoice_account_open_by_due_date` y `ix_invoice_account_document_status` (cuentas abiertas); `ix_payment_allocation_source_entry`; `ix_credit_note_invoice`; `ix_invoice_line_program_enrollment`/`_course_enrollment`.
- **Una factura pertenece a una sola inscripción** (`InvoiceLinesEnrollmentMismatchException`, V2-01a), así que su atribución a una inscripción no es ambigua.
- **Facturas en $0 (beca del 100 %):** no generan movimiento (`recordInvoiceIssuedDebit` devuelve `Optional.empty()` con total 0; D-193), por eso el extracto necesita otra fuente para mostrarlas.
- **Las facturas con pedido de cancelación pendiente** quedan fuera de la imputación (`InvoiceRepository.java:47-56`, D-247) pero siguen siendo deuda.
- **`concept` de una reversión es el motivo escrito por quien la registra** (`StudentCurrentAccount.java:135-152`: `recordPaymentReversalDebit(…, reason)` lo guarda como concepto): puede contener texto interno de Dirección.
- **Autorización de los vecinos:** `GET /me/credit-balance` es `hasRole('ALUMNO')`; `GET /students/{studentId}/credit-balance` es `hasAnyRole('ADMINISTRATIVO','DIRECTOR')`, con 404 `STUDENT_NOT_FOUND` (`StudentCreditBalanceController.java:26-39`); las filas de la matriz están en `src/test/resources/security/authorization-matrix.csv` (ALUMNO ALLOW en `/me/…`, `ownership` vacío porque el alumno sale del token).
- **Ordenamiento de la cuenta:** el saldo corrido de cada movimiento se calcula en el orden de `sequence_number` (V2-01b, bajo lock de cuenta), no por `effective_date`; un movimiento con fecha efectiva anterior (ej. NC "con fecha de pago anterior" del mockup) queda con secuencia posterior.
- **Reloj:** `ApplicationTime.today()` / `Clock` inyectado en los casos de uso (`AllocateAccountCreditService`); `MutableClock` en `src/test/java/…/shared/time/MutableClock.java`.
- **Migraciones:** esta fase no espera ninguna (los índices existen). Si el PR de un paquete descubre que hace falta una, mirar el último número en `origin/develop` y `origin/master` antes de crearla.

## Lo que muestra el mockup (y esta spec respeta)

Hero con "Debés / Tenés a favor / Estás al día" más línea Vencido · Por vencer · En revisión; tabs A pagar (default) · Movimientos · Pagos; Select de inscripción que filtra las tres; extracto "más nuevo arriba" con "Ver movimientos anteriores" (no paginador numérico); con filtro de inscripción se oculta el saldo corrido y arriba siempre queda el saldo total (D-200); recargo como sub-fila bajo su cuota (D-188); línea "cubierta 100% por beca" (D-193); estados de pago Aprobado / En revisión / Rechazado / Revertido con motivo del rechazo; cargos sueltos sin inscripción; estado de error con reintento por tab (pendiente del front).

Brechas del mockup contra lo que el modelo guarda hoy (el front no debe inventarlas): el subtítulo "Tarjeta de crédito · 1 cuota" requiere `CardPaymentDetails.installments` (existe, `billing/payment/domain/CardPaymentDetails.java:6`); el subtítulo "Dinero en cuenta" del medio Mercado Pago **no** está verificado como dato (queda fuera hasta confirmarlo, Q14b-2).

## Decisiones propuestas (D-491 en adelante; se registran al aprobar)

| ID | Decisión | Fundamento |
|---|---|---|
| **D-491** | **El resumen lee el saldo guardado, no lo recalcula.** `balance` y `unallocatedCredit` salen de `student_current_account`; vencido / por vencer / en revisión salen de las facturas abiertas. No se suma el extracto en cada pedido. El chequeo "saldo == Σ movimientos" es del paso nocturno (D-144, 11a-3). | D-144; evita una lectura O(n) por pantalla |
| **D-492** | **Una cuenta por moneda, nunca sumadas (D-097).** El resumen devuelve una entrada por cuenta existente (`accounts: []` si el alumno no tiene ninguna). `movements` y `open-invoices` **exigen** `currency` (400 `CURRENCY_REQUIRED` si falta, sin default a ARS, D-098); una moneda sin cuenta devuelve 200 con lista vacía y saldo cero, no 404. `/me/credit-balance` queda como está (su default ARS es deuda ajena a esta fase). | D-097, D-098, D-145 |
| **D-493** | **Cómo se clasifica la deuda en el resumen.** Se toma el pendiente (`outstandingAmount`) de cada factura o nota de débito emitida abierta: **vencida** = `OVERDUE`, o `PENDING` con `dueDate < hoy` (para que el resumen no mienta entre el vencimiento y el paso nocturno); **por vencer** = `PENDING` con `dueDate ≥ hoy`; **en revisión** = `PAYMENT_UNDER_REVIEW` (no vence, D-153). El recargo suma en su categoría. Las facturas con pedido de cancelación pendiente cuentan igual (siguen siendo deuda) pero se marcan no pagables. | D-146, D-153, D-247 |
| **D-494** | **Orden del extracto = `sequenceNumber` descendente** (el orden en que se registró, el único en que el saldo corrido tiene sentido). Paginación por **cursor** (`beforeSequence`), sin conteo total, `limit` por defecto 20, máximo 100 (400 `PAGE_SIZE_INVALID` fuera de rango). La fecha mostrada es `effectiveDate`. | D-144; el mockup carga "anteriores", no numera páginas |
| **D-495** | **El saldo corrido se oculta solo con filtro de inscripción** (`runningBalance = null`); con filtros de fecha o de tipo se devuelve, porque sigue siendo verdadero. El resumen del hero va siempre. | D-200 (literal) |
| **D-496** | **A qué inscripción pertenece cada movimiento (D-145):** factura y nota de débito → la inscripción de sus renglones; nota de crédito → la de su factura; pago → las inscripciones de las facturas que financió (alguna fuente de imputación, D-376; puede ser más de una); reversión → la del pago que compensa; devolución (`REFUND_PAID`) y un pago sin imputar → **ninguna** (solo aparecen sin filtro). "Cargo suelto" = factura sin inscripción. | D-145, D-376 |
| **D-497** | **Cada movimiento trae su documento resuelto en lote**, una consulta por tipo de documento por página (sin N+1), mediante puertos que implementa cada subdominio dueño (invoice, note, payment). Account no lee los repositorios de otro subdominio. | regla ArchUnit 3 de V2-01; patrón `ReservedAccountCredit` |
| **D-498** | **La reversión se muestra al alumno con un texto neutro derivado del estado del pago** (contracargo / pago revertido); el `concept` crudo (motivo interno) lo ve solo el personal. | privacidad del motivo (Q14b-4) |
| **D-499** | **Línea informativa de factura en $0:** viaja en `coveredInvoices` de cada página del extracto, con la ventana de fechas de esa página (ver F4); no se inventa un movimiento. | D-193, D-144 (movimiento siempre > 0) |
| **D-500** | **"A pagar" es un endpoint de toda la cuenta**, no un agregado de los de `/me/…/invoices`: lista plana de facturas y notas de débito emitidas abiertas de una moneda, en **orden de pago** (`dueDate`, `id`; el de la imputación, D-089/D-153), con `payOrder`, `payable` y motivo si no. El recargo lleva `originInvoiceId` para dibujarse como sub-fila (D-188) pero se paga como documento propio. | D-139, D-140, D-153, D-188 |
| **D-501** | **Roles y propiedad.** Alumno: solo su cuenta, resuelta del token (no hay id en la ruta, no hay IDOR). Staff: `ADMINISTRATIVO` y `DIRECTOR` leen la de cualquier alumno; `PRECEPTOR` y `DOCENTE` reciben 403; alumno inexistente → 404 `STUDENT_NOT_FOUND`. Mismo criterio que `credit-balance`. | consistencia con `StudentCreditBalanceController` |
| **D-502** | **Lectura consistente y sin escritura.** Cada endpoint corre en una transacción de solo lectura con aislamiento `REPEATABLE_READ` para que el saldo y la página salgan de la misma foto; la respuesta incluye `lastEntrySequence` para que el front detecte "hay movimientos nuevos". Las lecturas no toman lock de cuenta (no frenan una imputación) y no abren cuentas (un alumno sin cuenta no crea una al mirar). | D-144 (lock solo para escribir) |
| **D-503** | **Sin caché** (decisión de infraestructura vigente: caché solo con medición); la medición de 14b-6 decide si hace falta. | memoria de infraestructura |
| **D-504** | **Contrato aditivo.** Endpoints nuevos y campos nuevos opcionales; `GET /me/credit-balance`, `/me/payments` y compañía no cambian de forma (salvo los campos nuevos de 14b-5). Sin rotura de contrato. | contrato OpenAPI |

## Flujos (spec funcional)

### F1. Ver cuánto debo (14b-1; D-144, D-145, D-146, D-492, D-493)

- **Dado** un alumno con una cuota de septiembre de 550.000,00 vencida el 10/09 y su recargo de 50.000,00, la cuota de octubre de 467.500,00 (vence el 10/10) y la matrícula de 500.000,00 (vence el 15/10), **cuando** consulta el 05/10, **entonces** `balance` = −1.567.500,00 `OWES`, `overdue` 600.000,00, `upcoming` 967.500,00, `underReview` 0 (cifras del mockup, escenario "Con deuda vencida").
- **Dado** el mismo alumno con un comprobante en revisión sobre la cuota de octubre, **entonces** esa cuota pasa de `upcoming` a `underReview`.
- **Dado** un alumno con 1.200.000,00 pagados y 1.100.000,00 de deuda, **entonces** `balance` = 100.000,00 `IN_FAVOR`, `unallocatedCredit` 100.000,00 y `availableCredit` 100.000,00 (D-139).
- **Dado** 50.000,00 de ese favor reservados por un pedido de devolución pendiente, **entonces** `reservedCredit` = 50.000,00 y `availableCredit` = 50.000,00 (D-265).
- **Dado** un alumno sin movimientos, **entonces** `accounts` es `[]` (no se abre una cuenta al consultar). **Dado** uno con cuenta en ARS y en USD, **entonces** hay dos entradas independientes y ningún total que las sume (D-097).
- **Dado** una factura vencida ayer (`PENDING`, el paso nocturno aún no corrió), **entonces** cuenta como `overdue` (D-493).

### F2. Ver el extracto (14b-2a/2b; D-144, D-494)

- **Dado** el ledger del mockup (12 movimientos), **cuando** pide `limit=8`, **entonces** recibe los 8 de mayor `sequenceNumber`, cada uno con su saldo corrido, y `nextBeforeSequence` apuntando al último; **cuando** pide con `beforeSequence=<ese valor>`, **entonces** recibe los siguientes sin repetir ni saltear ninguno, aunque mientras tanto se haya registrado un movimiento nuevo (el cursor es por secuencia, no por posición).
- **Dado** una factura de septiembre y su nota de débito, **entonces** el movimiento de la ND trae `document.originInvoiceId` y `document.originInvoiceNumber` de la cuota (D-188).
- **Dado** un pago por transferencia aprobado, **entonces** el movimiento trae `document.kind = PAYMENT`, medio, número de operación y fecha de pago; **dado** un pago con tarjeta en 3 cuotas, trae `installments = 3`.
- **Dado** un contracargo (débito que compensa un crédito), **entonces** el movimiento `PAYMENT_REVERSED` trae `compensatesEntryId`, y al alumno el texto neutro; el personal ve además el motivo (D-498).
- **Dado** una nota de crédito con fecha efectiva anterior a otros movimientos, **entonces** el orden sigue siendo por secuencia y la `effectiveDate` se muestra tal cual.
- **Dado** el saldo corrido del último movimiento, **entonces** coincide con el `balance` del resumen (misma foto, D-502).

### F3. Filtrar por inscripción, tipo y fecha (14b-3; D-145, D-200, D-496)

- **Dado** un alumno con una carrera y un curso en ARS, **cuando** filtra por el curso, **entonces** ve las facturas y ND del curso, las NC de esas facturas, los pagos que financiaron facturas del curso y las reversiones de esos pagos; **no** ve las del otro; `runningBalance` es `null` en todas las filas y el resumen sigue mostrando el saldo total (D-200).
- **Dado** un pago de 1.200.000,00 que cubrió cuotas de la carrera y la matrícula del curso, **entonces** aparece en el filtro de ambas inscripciones.
- **Dado** `withoutEnrollment=true`, **entonces** solo aparecen los movimientos de facturas sin inscripción (derechos de examen, cargos sueltos) y sus NC/pagos.
- **Dado** un pago sin imputar (saldo a favor) o una devolución, **entonces** solo aparecen sin filtro de inscripción.
- **Dado** `from`/`to` (por `effectiveDate`, inclusivos) o `types=PAYMENT_RECEIVED,PAYMENT_REVERSED`, **entonces** se devuelve el subconjunto con su saldo corrido real.
- **Dado** dos filtros de inscripción a la vez (`programEnrollmentId` y `courseEnrollmentId`, o cualquiera con `withoutEnrollment`), **entonces** 400 `ENROLLMENT_FILTER_CONFLICT`. **Dado** una inscripción de otro alumno, **entonces** 404 `ENROLLMENT_NOT_FOUND` (nunca revela que existe) para el alumno; para el personal también 404 si no es del alumno consultado.

### F4. Factura en $0 por beca del 100 % (14b-3; D-193, D-499)

- **Dado** una cuota de 400.000,00 con beca del 100 % (factura emitida en $0, `PAID`, sin movimiento), **cuando** el alumno pide la página que cubre su fecha de emisión, **entonces** `coveredInvoices` incluye `{invoiceId, number, concept, issueDate, listAmount, enrollment}` y el saldo no cambia.
- **Ventana de una página:** una factura en $0 viaja en la página cuya franja `[fecha de registro del movimiento más viejo, fecha de registro del más nuevo]` la contiene por `issueDate`; la primera página extiende la franja hasta hoy y la última hasta el origen. Cada factura aparece en una sola página; el front la intercala por fecha.
- **Dado** el filtro por una inscripción, **entonces** solo las de esa inscripción.

### F5. Qué tengo que pagar (14b-4; D-139, D-153, D-188, D-247)

- **Dado** las cuatro facturas del mockup, **cuando** pide `open-invoices?currency=ARS`, **entonces** recibe `[cuota sep (vencida), ND recargo (vencida, originInvoiceId = cuota sep), cuota oct, matrícula]` con `payOrder` 1…4.
- **Dado** una factura `PAYMENT_UNDER_REVIEW`, **entonces** viene con `payable = false` y `notPayableReason = PAYMENT_UNDER_REVIEW` (el mockup la saca de lo pagable).
- **Dado** una factura con pedido de cancelación pendiente, **entonces** `payable = false` y `notPayableReason = CANCELLATION_REQUESTED` pero sigue en la lista (es deuda).
- **Dado** una nota de débito por recargo, **entonces** se paga como documento propio, completo y en orden: `payOrder` la ubica según su vencimiento, y el campo `originInvoiceId` solo sirve para dibujarla como sub-fila.
- **Dado** los renglones con descuento "cuota 1 de 3", **entonces** cada factura trae sus renglones y descuentos con el mismo `InvoiceLineResponse` de `/me/invoices/{id}/price-breakdown`.
- **Dado** saldo a favor suficiente y sin deuda, **entonces** la lista es `[]` (el estado vacío del tab; el saldo a favor lo cubre la próxima factura, D-134).

## Patrón de diseño usado

- **CQRS ligero: casos de uso de lectura con modelo de lectura propio** (`CurrentAccountSummary`, `CurrentAccountMovementPage`, `OpenInvoicePage`; records inmutables en `billing/account/domain/`). La lectura no pasa por los agregados ni por `BillingOperationPipeline` (que es para escribir): no toma lock, no publica eventos. Alternativa descartada: reconstruir el `StudentCurrentAccount` con sus movimientos para leerlo (trae todo el ledger y obliga a lockear).
- **Strategy por tipo de movimiento (`LedgerDocumentDescriber`)**, elegida desde un mapa `CurrentAccountEntryType → describer` sin `if` (D-051): `InvoiceLedgerDocumentDescriber` (INVOICE_ISSUED, DEBIT_NOTE_ISSUED), `CreditNoteLedgerDocumentDescriber`, `PaymentLedgerDocumentDescriber` (PAYMENT_RECEIVED, PAYMENT_REVERSED), `RefundLedgerDocumentDescriber`. Cada una resuelve **un lote** (`describeAll(Collection<CurrentAccountEntry>) → Map<entryId, LedgerDocument>`), que es lo que evita el N+1. Agregar un tipo de movimiento = un valor del enum + un describer; un test de completitud falla si falta.
- **Puerto / adaptador entre subdominios** (reutiliza el patrón de `ReservedAccountCredit` ↔ `PendingRefundReservedAccountCredit`): la interfaz vive en `billing.account.service` y la implementa el subdominio dueño del dato (`billing.invoice`, `billing.note`, `billing.payment`). Account nunca importa repositorios ajenos (regla ArchUnit 3).
- **Specification para el alcance del filtro (`EnrollmentLedgerScope`)**: dado un filtro (inscripción de carrera, de curso o sin inscripción) devuelve el conjunto de ids de movimientos que le pertenecen, componiendo los resultados de los puertos de facturas y notas con las fuentes de imputación de la propia cuenta. Se prefirió a un `JOIN` nativo entre tablas de cuatro subdominios (rompe la regla de repositorios y no se puede testear sin base).
- **Value Objects**: `Money` para todo importe (D-099, 2 decimales), con moneda explícita (D-098); `NonNegativeMoney` para las categorías de deuda; `LedgerCursor(long beforeSequence)` validado (> 0); `PageSize` (1…100). Ningún `BigDecimal`/`double` suelto en los DTO (regla ArchUnit).
- **Policy / PolicySet** (reutilizado, `shared/domain/policy/`): `LedgerPageSizePolicy`, `LedgerEnrollmentFilterExclusivePolicy`, `LedgerEnrollmentBelongsToStudentPolicy`, `OpenInvoicePayableByStatusPolicy` (devuelve `payable` y el motivo). Las violaciones salen solo de Policies (ArchUnit de V2).
- **Naming** acción + objeto: `describeOwnCurrentAccount`, `describeCurrentAccountOfStudent`, `listOwnCurrentAccountMovements`, `listOpenInvoicesOfStudent`; prohibido `get`/`process` sueltos. Todo en inglés, sin comentarios.

## Diseño técnico

### Paquetes (todo en `billing.account`, sin módulo nuevo)

```
billing/account/
  controller/  CurrentAccountReadController         (nuevo; el de allocations no se toca)
  usecase/     DescribeCurrentAccountUseCase + Service, ListCurrentAccountMovementsUseCase + Service,
               ListOpenInvoicesUseCase + Service
  domain/      CurrentAccountSummary, CurrencyAccountSummary, CurrentAccountMovement, CurrentAccountMovementPage,
               LedgerCursor, LedgerFilter, EnrollmentRef, LedgerDocument, CoveredInvoiceLine, OpenInvoiceLine,
               OpenInvoicePage, OpenInvoiceNotPayableReason, DebtBreakdown
  policy/      LedgerPageSizePolicy, LedgerEnrollmentFilterExclusivePolicy, LedgerEnrollmentBelongsToStudentPolicy,
               OpenInvoicePayableByStatusPolicy
  service/     LedgerDocumentDescriber (puerto), LedgerDocumentDescribers (mapa por tipo),
               DebtBreakdownSource (puerto), EnrollmentLedgerScope, EnrollmentLedgerScopeSource (puertos),
               CoveredInvoiceSource (puerto), CurrentAccountReadFacade
  repository/  CurrentAccountEntryRepository (+ consultas de lectura)
  dto/         CurrentAccountSummaryResponse, CurrentAccountMovementPageResponse, CurrentAccountMovementResponse,
               LedgerDocumentResponse, OpenInvoicePageResponse, OpenInvoiceResponse
  exception/   CurrencyRequiredException, PageSizeInvalidException, EnrollmentFilterConflictException
billing/invoice/service/  InvoiceLedgerDocumentDescriber, InvoiceDebtBreakdownSource, InvoiceEnrollmentLedgerScopeSource,
                          CoveredInvoiceQuery
billing/note/service/     CreditNoteLedgerDocumentDescriber, CreditNoteEnrollmentLedgerScopeSource
billing/payment/service/  PaymentLedgerDocumentDescriber, RefundLedgerDocumentDescriber
```

### Endpoints

| Método y ruta | Roles | Respuesta | Notas |
|---|---|---|---|
| `GET /me/current-account` | ALUMNO | `CurrentAccountSummaryResponse` | una entrada por cuenta existente |
| `GET /me/current-account/movements?currency&limit&beforeSequence&programEnrollmentId&courseEnrollmentId&withoutEnrollment&types&from&to` | ALUMNO | `CurrentAccountMovementPageResponse` | `currency` obligatorio |
| `GET /me/current-account/open-invoices?currency` | ALUMNO | `OpenInvoicePageResponse` | `currency` obligatorio |
| `GET /students/{studentId}/current-account` | ADMINISTRATIVO, DIRECTOR | igual | 404 `STUDENT_NOT_FOUND` |
| `GET /students/{studentId}/current-account/movements?…` | ADMINISTRATIVO, DIRECTOR | igual | idem + filtros |
| `GET /students/{studentId}/current-account/open-invoices?currency` | ADMINISTRATIVO, DIRECTOR | igual | |

Errores: 400 `CURRENCY_REQUIRED`, 400 `PAGE_SIZE_INVALID`, 400 `ENROLLMENT_FILTER_CONFLICT`, 400 `LEDGER_CURSOR_INVALID` (≤ 0), 404 `ENROLLMENT_NOT_FOUND`, 404 `STUDENT_NOT_FOUND`; los códigos nuevos se agregan a la tabla de `docs/context/backend.md` §Excepciones.

### Contrato (DTO; todos los importes `Money` = `{amount, currency}`, D-099)

```
CurrentAccountSummaryResponse(asOf: LocalDate, accounts: List<CurrencyAccountSummaryResponse>)

CurrencyAccountSummaryResponse(
  currency, balance: Money (con signo: negativo = debe), balanceSide: OWES|ZERO|IN_FAVOR,
  overdue: Money, upcoming: Money, underReview: Money,
  unallocatedCredit: Money, reservedCredit: Money, availableCredit: Money,
  openInvoiceCount: int, lastEntrySequence: long)

CurrentAccountMovementPageResponse(
  currency, balance: Money, balanceSide, lastEntrySequence,
  items: List<CurrentAccountMovementResponse>, hasMore: boolean, nextBeforeSequence: Long?,
  runningBalanceHidden: boolean, coveredInvoices: List<CoveredInvoiceResponse>)

CurrentAccountMovementResponse(
  entryId, sequenceNumber, entryType, direction: DEBIT|CREDIT,
  effectiveDate, recordedAt, concept, amount: Money (> 0),
  runningBalance: Money?  (con signo; null con filtro de inscripción),
  document: LedgerDocumentResponse, enrollments: List<EnrollmentRefResponse>, compensatesEntryId: Long?)

LedgerDocumentResponse(kind: INVOICE|DEBIT_NOTE|PAYMENT|CREDIT_NOTE|REFUND, id, number: String?,
  originInvoiceId: Long?, originInvoiceNumber: String?,
  methodType: CASH|BANK_TRANSFER|CARD|WALLET?, operationNumber: String?, installments: Integer?,
  paidOn: LocalDate?, approvedOn: LocalDate?, paymentStatus: String?, reversalCause: CHARGEBACK|APPROVAL_REVOKED?,
  staffReason: String? (solo en endpoints de personal))

EnrollmentRefResponse(type: PROGRAM|COURSE, id, name)   // lista vacía = cargo suelto o movimiento sin inscripción
CoveredInvoiceResponse(invoiceId, number, concept, issueDate, listAmount: Money, enrollment: EnrollmentRefResponse?)

OpenInvoicePageResponse(currency, items: List<OpenInvoiceResponse>)
OpenInvoiceResponse(
  invoiceId, number, documentType: INVOICE|DEBIT_NOTE, invoiceType, concept, issueDate, dueDate,
  total: Money, outstanding: Money, paymentStatus, displayStatus: OVERDUE|PENDING|PAYMENT_UNDER_REVIEW,
  originInvoiceId: Long?, enrollment: EnrollmentRefResponse?,
  payOrder: int, payable: boolean, notPayableReason: PAYMENT_UNDER_REVIEW|CANCELLATION_REQUESTED?,
  lines: List<InvoiceLineResponse>)
```

Notas del contrato: `entryType`, `kind`, `methodType`, etc. son códigos estables (el front los traduce al castellano; el `concept` y los textos libres ya vienen en castellano desde la escritura); `displayStatus` aplica D-493; la moneda de cada importe coincide con `currency` (test de contrato); `staffReason` y `reversalCause` solo se completan para el rol que corresponde (D-498).

### Servicios (pseudocódigo)

```java
CurrentAccountSummary describeOwnCurrentAccount(Long studentId)            // 14b-1; @Transactional(readOnly, REPEATABLE_READ)
  accountIds = accountService.findStudentCurrentAccountIds(studentId)      // sin abrir cuentas
  por cada cuenta: balance = account.getBalance(); credit = unallocated;
                   reserved = accountService.reservedCreditOf(account); available = credit.minusNotBelowZero(reserved)
                   debt = debtBreakdownSource.breakdownOf(accountId, hoy)  // overdue, upcoming, underReview, count

CurrentAccountMovementPage listOwnCurrentAccountMovements(Long studentId, Currency currency, LedgerFilter filter, PageSize size, LedgerCursor cursor)
  policies.require(size, filter)                                           // sin if; excepciones desde Policies
  account = findStudentCurrentAccount(studentId, currency).orElse(vacía)
  scope = enrollmentLedgerScope.entryIdsOf(account, filter.enrollment())   // vacío si no hay filtro de inscripción
  entries = entryRepository.findPageBefore(accountId, cursor, filter, scope, size + 1)  // size+1 para hasMore
  documents = describers.describeAll(entries)                              // un lote por tipo
  covered = coveredInvoiceSource.within(accountId, franja(entries, cursor), filter)
```

### Consulta del extracto (14b-2a/3)

`CurrentAccountEntryRepository` gana (lectura, sin `@Modifying`; sigue sin `delete*`, regla 11 de V2-01):

- sin filtro de inscripción: `where e.studentCurrentAccountId = :accountId and (:before is null or e.sequenceNumber < :before) [and e.entryType in :types] [and e.effectiveDate between :from and :to] order by e.sequenceNumber desc` con `PageRequest.of(0, size + 1)`; usa `uk_current_account_entry_sequence` hacia atrás.
- con filtro de inscripción: la misma consulta más `and e.id in :scopeIds` (arreglo `= any(:ids)`). Tope de seguridad: si el alcance supera 10.000 ids se loguea `warn` y se sigue (una cuenta así ya es un caso para medir, 14b-6).

Resolución del alcance por inscripción (D-496), cada puerto con una consulta por llamada, no por movimiento:

1. `InvoiceEnrollmentLedgerScopeSource.invoiceIdsOf(accountId, enrollmentRef)` → ids de facturas/ND con renglones de esa inscripción (o sin ninguna inscripción para `withoutEnrollment`).
2. Movimientos de factura/ND: `invoice_id in (…)`.
3. Notas de crédito: `CreditNoteEnrollmentLedgerScopeSource.creditNoteIdsOfInvoices(invoiceIds)` → movimientos `credit_note_id in (…)`.
4. Pagos: `payment_allocation_source` → `payment_allocation.invoice_id in (…)` → `credit_entry_id` (ambas tablas son de `billing.account`).
5. Reversiones: `compensates_entry_id in (movimientos de pago hallados)`.

### Dependencias entre subdominios

Account conoce a invoice, note y payment solo a través de los puertos de `billing.account.service`; las implementaciones viven en cada dueño y están en el `ArchitectureRules` regla "puerto de lectura implementado fuera de account". Spring Modulith: los puertos se exponen por `billing.api` solo si otro módulo (no subdominio) los necesita; hoy ninguno.

### Seguridad

`@PreAuthorize("hasRole('ALUMNO')")` en `/me/current-account/**` y `hasAnyRole('ADMINISTRATIVO','DIRECTOR')` en `/students/{id}/current-account/**`. El alumno de `/me` se resuelve con `CurrentStudentService.resolveCurrentStudent()` (como `StudentCreditBalanceController`). **Filas nuevas de la matriz** (`authorization-matrix.csv`; cabecera `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,ownership,body`):

```
GET,/me/current-account,DENY,ALLOW,DENY,DENY,DENY,DENY,,
GET,/me/current-account/movements,DENY,ALLOW,DENY,DENY,DENY,DENY,,
GET,/me/current-account/open-invoices,DENY,ALLOW,DENY,DENY,DENY,DENY,,
GET,/students/{studentId}/current-account,DENY,DENY,DENY,DENY,ALLOW,ALLOW,,
GET,/students/{studentId}/current-account/movements,DENY,DENY,DENY,DENY,ALLOW,ALLOW,,
GET,/students/{studentId}/current-account/open-invoices,DENY,DENY,DENY,DENY,ALLOW,ALLOW,,
```

`ownership` queda vacío en las filas `/me` por la misma razón que `GET /me/credit-balance` (no hay id de recurso en la ruta). El caso "un alumno no ve la cuenta de otro" se prueba con un IT (los dos alumnos con cuentas y movimientos distintos) porque la matriz no lo expresa; el filtro por inscripción ajena (F3) también.

### Rendimiento

- **Página:** una consulta de movimientos (índice por secuencia), **una consulta por tipo de documento** presente en la página (máximo 4), una de inscripciones por lote (nombres de carrera/curso), una de facturas en $0 por ventana. Total por página ≤ 8 consultas, **independiente del `limit`** (test de conteo de consultas con `Statistics` de Hibernate: a1/b-n1).
- **Resumen:** una lectura de cuentas del alumno + una agregación de facturas abiertas por cuenta (`ix_invoice_account_open_by_due_date`), + una de reembolsos pendientes por cuenta (ya existente). Sin recorrer el ledger.
- **Tope de página** 100; sin conteo total (`count(*)` sobre ledger crecería con el tiempo; `hasMore` sale del registro `size + 1`).
- **Medición** (14b-6): ledger de 5.000 movimientos (≈ 40 años de cuotas mensuales de una carrera con recargos; caso patológico) y 1.200 alumnos con cuenta; criterio de aceptación: p95 de la primera página y del resumen < 150 ms en la base de CI con `EXPLAIN` guardado en el PR; si no cumple, se abre una migración de índice en el mismo PR (con número verificado).
- Sin caché (D-503).

### Observabilidad

- `info` (una línea por lectura de **personal**, para saber quién miró qué cuenta): `Cuenta corriente consultada: actor, rol, alumno, moneda, endpoint, filtros, items, duracionMs`. Las lecturas del propio alumno se loguean a `debug` (volumen).
- `warn`: alcance de filtro por inscripción > 10.000 ids; página con > 1 s; `coveredInvoices` > 50 en una página; un movimiento cuyo describer no devolvió documento (`entryId`, `entryType`; el movimiento se devuelve con `document` mínimo `{kind, id}` en vez de fallar la pantalla).
- `error`: describer sin registrar para un tipo del enum (ya lo evita el test de completitud, pero queda por si se agrega un tipo sin describer en caliente).
- Métricas: `current_account_read_requests_total{endpoint,role}`, `current_account_read_duration_seconds{endpoint}`, `current_account_page_items`, `current_account_read_slow_total`.
- Soporte responde "mi saldo no coincide con lo que veo" comparando `balance` del resumen con `runningBalance` del último movimiento y `lastEntrySequence`; si no coinciden, la inconsistencia ya la marca el paso nocturno (`InconsistentAccountDetectedEvent`, 11a-3) y el log de la lectura trae el `entryId`.

## Componentes a usar (front V2-14; contra `docs/context/components.md` y el mockup)

El mockup ya los lista: `CurrentAccountBalance` (hero), `CurrentAccountStatementTable` (extracto con saldo corrido opcional), `Tabs` segmented, `Select` de inscripción, `StatusPill`, `EmptyState` por tab, `Skeleton`, `AmountBreakdown`/`InvoiceDetail`. Esta spec solo fija el contrato que alimenta esos componentes (arriba); la nueva `InvoicePaymentSelectionBar` consume `payOrder` y `payable`. Estados vacíos que el contrato permite distinguir: sin cuenta (`accounts = []`), cuenta en 0 sin movimientos (`items = []`, `hasMore = false`), filtro sin resultados (`items = []`, `runningBalanceHidden = true`), sin deuda (`open-invoices.items = []`), y error por tab (lo resuelve React Query en el front).

## Tests (Definition of Ready: casos concretos por paquete)

Leyenda de nivel: U unitario, IT integración con base, C concurrencia real, K contrato/Karate, M matriz de autorización, A ArchUnit, P propiedad (jqwik), PIT mutación (≥ 90 % en `billing.account.domain` y `billing.account.policy`, D-172). Todo test de billing lleva `@Tag("D-xxx")` de las decisiones que verifica. Nombres en inglés. **Sabotaje:** cambio que el test debe detectar, declarado en el PR (verificado a mano antes de mergear).

### 14b-1 Resumen

| # | Test | Dado | Cuando | Entonces | D-xxx | Nivel | Sabotaje |
|---|---|---|---|---|---|---|---|
| a1 | `summaryOfDebtScenarioMatchesTheMockupFigures` | cuota sep 550.000 vencida, ND 50.000 vencida, cuota oct 467.500, matrícula 500.000; reloj 05/10 | consulta | balance −1.567.500 `OWES`, overdue 600.000, upcoming 967.500, underReview 0 | D-144, D-493 | IT | clasificar `PENDING` vencida como `upcoming` |
| a2 | `invoiceUnderReviewMovesFromUpcomingToUnderReview` | comprobante sobre la cuota de octubre | consulta | upcoming −467.500, underReview +467.500 | D-153, D-493 | IT | sumar `PAYMENT_UNDER_REVIEW` en overdue |
| a3 | `invoiceDueYesterdayStillPendingCountsAsOverdue` | factura con `dueDate = 04/10`, `PENDING`; `MutableClock` 05/10 08:00 (antes del paso nocturno) | consulta | overdue la incluye; al avanzar al 10/10 sigue igual | D-493 | IT | usar solo `paymentStatus` |
| a4 | `dueTodayIsUpcomingNotOverdue` | `dueDate = hoy` | consulta a las 23:59 y a las 00:00 del día siguiente | upcoming; luego overdue | D-493 | U | `<=` en vez de `<` |
| a5 | `creditAvailableSubtractsReservedRefund` | favor 100.000, devolución pendiente 50.000 | consulta | reserved 50.000, available 50.000; rechazo del pedido → reserved 0, available 100.000 | D-265, D-159 | IT | no restar lo reservado |
| a6 | `aStudentWithoutAccountGetsEmptyAccountsAndNoAccountIsOpened` | alumno sin movimientos | consulta | `accounts = []`; `student_current_account` sin filas nuevas | D-502 | IT | abrir la cuenta al leer |
| a7 | `arsAndUsdAccountsAreIndependent` | cuenta ARS −550.000 y USD −300 | consulta | dos entradas, sin total combinado | D-097 | IT | sumar sin mirar la moneda |
| a8 | `outstandingMinusUnallocatedCreditEqualsMinusBalance` | escenarios a1, a5 y uno con pago de 1.200.000 | consulta | Σ pendientes − crédito sin imputar = −balance con signo | D-144 | P | olvidar las ND en el desglose |
| a9 | `summaryDoesNotLockOrWriteTheAccount` | transacción de imputación abierta sobre la cuenta | consulta | responde sin esperar el lock; ningún `insert/update` | D-502 | C | `findByIdForUpdate` en la lectura |
| a10 | filas de matriz de `/me/current-account` y `/students/{id}/current-account` | roles | pedido | ALUMNO sólo `/me`; ADMINISTRATIVO/DIRECTOR sólo staff; DOCENTE/PRECEPTOR/anónimo denegados | D-501 | M | abrir el rol PRECEPTOR |
| a11 | `ownSummaryNeverShowsAnotherStudent` | dos alumnos con cuentas distintas | cada uno consulta | cada uno ve la suya | D-501 | IT | resolver alumno por parámetro |
| a12 | `unknownStudentReturns404ForStaff` | `studentId` inexistente | staff consulta | 404 `STUDENT_NOT_FOUND` | D-501 | K | devolver 200 vacío |
| a13 | contrato: moneda de cada `Money` = `currency`; sin `BigDecimal` en DTO | respuesta | validar | ok | D-098, D-099 | K/A | omitir la moneda |

### 14b-2a Extracto: facturas, ND y NC

| # | Test | Dado | Cuando | Entonces | D-xxx | Nivel | Sabotaje |
|---|---|---|---|---|---|---|---|
| b1 | `firstPageReturnsNewestEntriesFirstWithRunningBalance` | ledger del mockup (12 movimientos) | `limit=8` | secuencias 12…5, saldo corrido de cada una, `hasMore`, `nextBeforeSequence = 5` | D-494 | IT | orden ascendente |
| b2 | `nextPageContinuesWithoutGapsOrRepeats` | idem | `beforeSequence=5` | secuencias 4…1, `hasMore = false` | D-494 | IT | `<=` en el cursor |
| b3 | `cursorSurvivesAnEntryRecordedBetweenPages` | se agrega la secuencia 13 entre las dos pidas | 2.ª página | idéntica a b2 | D-494 | IT | paginar con offset |
| b4 | `pageOrderFollowsSequenceNotEffectiveDate` | NC con `effectiveDate` anterior | consulta | el orden es por secuencia; `effectiveDate` intacta | D-144 | IT | ordenar por fecha |
| b5 | `runningBalanceOfNewestEntryEqualsSummaryBalance` | cualquier ledger | resumen y página | iguales | D-502 | P | leer en dos fotos |
| b6 | `invoiceEntryCarriesNumberAndDebitNoteCarriesOriginInvoice` | cuota y su ND | consulta | `document.number`; ND con `originInvoiceId` y `originInvoiceNumber` | D-188 | IT | omitir el origen |
| b7 | `creditNoteEntryCarriesNumberAndInvoice` | NC de anulación por duplicada | consulta | `kind = CREDIT_NOTE`, número NC, factura anulada | D-376 | IT | resolver por `invoiceId` en vez de `creditNoteId` |
| b8 | `pageOf100EntriesRunsTheSameNumberOfQueriesAsPageOf5` | 100 y 5 movimientos de factura | contar consultas | iguales (≤ 8) | rendimiento | IT | un `findById` por movimiento |
| b9 | `limitAbove100OrBelow1Returns400` | `limit=0`, `101` | consulta | 400 `PAGE_SIZE_INVALID`; `100` ok | D-494 | K | tope 1000 |
| b10 | `missingCurrencyReturns400WithoutDefaultingToArs` | sin `currency` | consulta | 400 `CURRENCY_REQUIRED` | D-098 | K | default ARS |
| b11 | `currencyWithoutAccountReturnsEmptyPage200` | alumno solo ARS | `currency=USD` | 200, `items = []`, saldo 0 `ZERO`, sin abrir cuenta | D-492, D-502 | IT | 404 |
| b12 | `everyEntryTypeHasADescriber` | enum | reflexión | un describer por valor | D-497 | A/U | agregar un tipo sin describer |
| b13 | `accountNeverReadsForeignRepositories` | clases de `billing.account` | ArchUnit | sin dependencia a repos de invoice/note/payment | D-497 | A | importar `InvoiceRepository` en el describer |
| b14 | filas de matriz de `…/movements` | roles | pedido | igual que a10 | D-501 | M | |
| b15 | `emptyAccountWithNoEntriesReturnsEmptyPage` | cuenta abierta en 0, sin movimientos | consulta | `items = []`, `hasMore = false`, `nextBeforeSequence = null` | D-492 | IT | |

### 14b-2b Extracto: pagos, reversiones y devoluciones

| # | Test | Dado | Cuando | Entonces | D-xxx | Nivel | Sabotaje |
|---|---|---|---|---|---|---|---|
| c1 | `transferPaymentEntryCarriesMethodOperationAndDates` | transferencia pagada 25/08, aprobada 27/08, op. 00451234 | consulta | `methodType = BANK_TRANSFER`, `operationNumber`, `paidOn`, `approvedOn` | D-376 | IT | tomar `registeredAt` como fecha de pago |
| c2 | `cardPaymentEntryCarriesInstallments` | tarjeta en 3 cuotas | consulta | `installments = 3` | | IT | |
| c3 | `chargebackEntryShowsNeutralCauseToStudentAndRawReasonToStaff` | contracargo con motivo interno "comprobante apócrifo" | alumno y staff consultan | alumno: `reversalCause = CHARGEBACK`, sin `staffReason`, `concept` neutro; staff: ambos | D-498 | IT | exponer `concept` crudo al alumno |
| c4 | `reversalEntryPointsToCompensatedCredit` | pago revertido | consulta | `compensatesEntryId` = id del crédito | D-144 | IT | |
| c5 | `refundEntryHasNoEnrollmentAndPointsToRefund` | devolución de 50.000 | consulta | `kind = REFUND`, `enrollments = []` | D-159, D-209 | IT | |
| c6 | `paymentMethodsOfEveryPaymentTypeAreMapped` | efectivo, transferencia, tarjeta, billetera | consulta | `methodType` presente en todos | | U | |
| c7 | `describerFailureDegradesTheItemNotThePage` | describer devuelve vacío para un pago | consulta | item con `document` mínimo y `warn`; página 200 | | IT | lanzar 500 |
| c8 | `revokedApprovalShowsApprovalRevokedCause` | aprobación revocada por Dirección | consulta | `reversalCause = APPROVAL_REVOKED` | D-262 | IT | |

### 14b-3 Filtros e informativas

| # | Test | Dado | Cuando | Entonces | D-xxx | Nivel | Sabotaje |
|---|---|---|---|---|---|---|---|
| d1 | `enrollmentFilterKeepsOnlyThatEnrollmentsMovements` | carrera ENF + curso PA + cargo suelto (ledger del mockup) | filtro curso PA | solo factura matrícula, su pago, sus NC/ND | D-145, D-496 | IT | filtrar solo facturas |
| d2 | `runningBalanceIsHiddenWhenFilteringByEnrollment` | filtro por inscripción | consulta | `runningBalance = null`, `runningBalanceHidden = true`; el saldo del encabezado intacto | D-200, D-495 | IT | devolver el saldo corrido |
| d3 | `runningBalanceIsKeptWithDateAndTypeFilters` | `from`/`to`/`types` | consulta | `runningBalance` presente y verdadero | D-495 | IT | ocultarlo siempre |
| d4 | `paymentFinancingTwoEnrollmentsShowsInBothFilters` | pago 1.200.000 cubre ENF y PA | filtra cada una | aparece en ambos | D-496, D-376 | IT | atribuir solo a la primera |
| d5 | `unallocatedPaymentAndRefundOnlyShowWithoutEnrollmentFilter` | pago sin imputar y devolución | filtra y sin filtro | solo sin filtro | D-496 | IT | |
| d6 | `withoutEnrollmentFilterShowsOnlyLooseCharges` | derechos de examen duplicados + NC + pago | `withoutEnrollment=true` | solo esos | D-496 | IT | |
| d7 | `reversalFollowsItsPaymentIntoTheFilter` | pago de PA revertido | filtra PA | pago y reversión | D-496 | IT | |
| d8 | `twoEnrollmentFiltersAtOnceReturn400` | `program` + `course` | consulta | 400 `ENROLLMENT_FILTER_CONFLICT` | | K | tomar el primero |
| d9 | `foreignEnrollmentReturns404ForStudentAndStaff` | inscripción de otro alumno | consulta | 404 `ENROLLMENT_NOT_FOUND` | D-501 | IT | 200 vacío (revela existencia) / 403 |
| d10 | `dateRangeIsInclusiveOnEffectiveDate` | movimiento del 05/10 | `from=to=2026-10-05` | incluido; `to=2026-10-04` excluido | | U | |
| d11 | `coveredInvoiceAppearsOncePerPageWindow` | cuota $0 emitida el 01/10 | 3 páginas consecutivas | aparece en una sola; el saldo no cambia | D-193, D-499 | IT | repetirla en cada página |
| d12 | `firstPageWindowReachesToday` | cuota $0 emitida hoy, sin movimientos posteriores | primera página | incluida | D-499 | IT | ventana solo hasta el último movimiento |
| d13 | `coveredInvoiceRespectsEnrollmentFilter` | $0 de ENF y de PA | filtra PA | solo la de PA | D-193 | IT | |
| d14 | `scopeOfFilterUsesOnePortCallPerSourceNotPerEntry` | 200 movimientos de una inscripción | filtra | ≤ 4 consultas de alcance | rendimiento | IT | un puerto por movimiento |
| d15 | `scopeOfAnEnrollmentWithZeroMovementsReturnsEmptyPage` | inscripción sin movimientos | filtra | `items = []` | | IT | |

### 14b-4 Facturas abiertas

| # | Test | Dado | Cuando | Entonces | D-xxx | Nivel | Sabotaje |
|---|---|---|---|---|---|---|---|
| e1 | `openInvoicesComeInPayOrderWithDebitNoteAfterItsDueDate` | cuatro facturas del mockup | consulta | `[sep, ND, oct, matrícula]`, `payOrder` 1…4 | D-153, D-188 | IT | ordenar por id |
| e2 | `debitNoteCarriesOriginInvoiceAndIsPayableOnItsOwn` | ND vencida | consulta | `originInvoiceId` = cuota; `payable = true` | D-188, D-140 | IT | |
| e3 | `invoiceUnderReviewIsListedButNotPayable` | comprobante sobre oct | consulta | `payable = false`, `PAYMENT_UNDER_REVIEW`, `displayStatus` ídem | D-153 | IT | excluirla de la lista |
| e4 | `invoiceWithPendingCancellationRequestIsListedButNotPayable` | pedido de NC pendiente | consulta | `payable = false`, `CANCELLATION_REQUESTED` | D-247 | IT | ocultarla (deuda invisible) |
| e5 | `paidCancelledAndDraftInvoicesAreNotListed` | `PAID`, `CANCELLED`, `DRAFT`, `AWAITING_PAYMENT` | consulta | no aparecen | D-165 | IT | incluir `CANCELLED` |
| e6 | `linesShowDiscountOfInstallmentOneOfThree` | cuota con promoción 15 % | consulta | renglón −82.500 y total 467.500 | D-238 | IT | |
| e7 | `openInvoicesAreScopedByCurrency` | deudas ARS y USD | `currency=USD` | solo USD | D-097 | IT | |
| e8 | `openInvoicesOfAnotherStudentAreNeverReturned` | dos alumnos | cada uno | solo las propias | D-501 | IT | |
| e9 | `emptyListWhenOnlyCreditRemains` | saldo a favor, sin deuda | consulta | `items = []` | D-134 | IT | |
| e10 | `statusAtDueDateBoundaryFollowsTheClock` | `MutableClock` a 23:59 y 00:00 del vencimiento | consulta | `PENDING` → `OVERDUE` en `displayStatus` | D-493 | U | |
| e11 | filas de matriz de `…/open-invoices` | roles | pedido | igual que a10 | D-501 | M | |
| e12 | `openInvoicesRunConstantQueriesRegardlessOfCount` | 5 y 60 abiertas | contar consultas | iguales (renglones en lote) | rendimiento | IT | `lazy` por factura |

### 14b-5 Pestaña Pagos (condicionada a Q14b-2)

| # | Test | Dado | Cuando | Entonces | D-xxx | Nivel | Sabotaje |
|---|---|---|---|---|---|---|---|
| f1 | `paymentResponseListsWhatItWasAppliedTo` | pago que financió cuota sep y recargo | `/me/payments` | `appliedTo` con ambas facturas y montos | D-376 | IT | |
| f2 | `rejectedTransferShowsRejectionReasonToStudent` | transferencia rechazada ("no muestra el CBU") | consulta | `rejectionReason` presente | | IT | |
| f3 | `existingFieldsOfPaymentResponseAreUnchanged` | snapshot previo | oasdiff | solo adiciones | D-504 | K | quitar un campo |
| f4 | `approvalDateIsExposedSeparatelyFromPaymentDate` | pagó el 25/08, aprobada 27/08 | consulta | `paidOn` y `approvedOn` distintos | | IT | |

### 14b-6 Escenarios integrales, rendimiento y contrato

| # | Test | Dado | Cuando | Entonces | D-xxx | Nivel | Sabotaje |
|---|---|---|---|---|---|---|---|
| g1 | `fourteenMonthStoryWithMutableClock` | ago-26 → oct-27 con `MutableClock`: cuotas mensuales, contracargo, ND de recargo, NC por duplicada, pago de 1.200.000, baja con favor, devolución aprobada | en cada hito (1.º, día 10, día 11, fin de mes, noche) | resumen y extracto coinciden con la tabla esperada por hito; Σ movimientos = balance | D-144, D-493 | IT | no pasar el reloj al caso de uso |
| g2 | `summaryAndLastRunningBalanceNeverDisagree` | 200 secuencias de operaciones aleatorias (jqwik, semilla fija) | tras cada una | resumen = último saldo corrido; outstanding − crédito = −balance | D-144 | P | |
| g3 | `readsDuringConcurrentAllocationsSeeOneConsistentSnapshot` | 20 imputaciones y 100 lecturas en paralelo | lecturas | ningún par (balance, página) incoherente | D-502 | C | `READ_COMMITTED` |
| g4 | `ledgerOf5000EntriesFirstPageUnder150ms` | 5.000 movimientos | primera página y resumen, 50 veces | p95 < 150 ms; `EXPLAIN` sin `Seq Scan` sobre `current_account_entry` | rendimiento | IT | quitar `order by` indexado |
| g5 | `openApiSnapshotIncludesOnlyAdditiveChanges` | `contracts/openapi.json` regenerado | `scripts/oasdiff-breaking.sh` | 0 cambios incompatibles | D-504 | K | |
| g6 | `staffReadIsLoggedAtInfoWithActor` | lectura de ADMINISTRATIVO | consulta | línea `info` con actor y alumno | observabilidad | U | |
| g7 | `dayBoundaryUsesApplicationTimeZone` | `MutableClock` 23:59 y 00:01 en `America/Argentina/Buenos_Aires` | resumen | la deuda cambia de categoría con la hora local, no UTC | D-493 | U | usar `LocalDate.now()` sin zona |

## Alcance explícito

**Entra:** los seis endpoints, DTO, puertos, policies, filas de matriz, snapshot OpenAPI, métricas y logs, tests de arriba. **No entra:** pantalla (V2-14 front); cualquier escritura; pago de facturas por selección y subida de comprobantes (V2-04b); oferta de pago anual (V2-08); notificaciones; exportación a PDF/CSV del extracto; búsqueda de texto libre; ver la cuenta del alumno desde la ficha de Secretaría con acciones (V2-15); cache; vistas por inscripción del estado de pago (ya cubierto por `GET /me/enrollment-payment-status`); cambiar el default ARS de `/me/credit-balance`.

## Verificación

1. Localmente: `mvn verify` de billing (unitarios, IT, ArchUnit, Modulith, matriz de autorización, snapshot OpenAPI), Karate de los endpoints nuevos, PIT del dominio de `billing.account`; CI local completa antes de abrir cualquier PR (reglas del repo).
2. A mano con el backend real y el perfil de pruebas con `MutableClock`: levantar el seed demo del alumno con deuda vencida, pedir `GET /me/current-account` y comparar con el mockup (−1.567.500; 600.000 vencido; 967.500 por vencer); avanzar al 11/10 y ver el cambio; pagar por transferencia y ver el movimiento y la factura en revisión; pedir `movements?limit=8` y `beforeSequence`.
3. `EXPLAIN` de la primera página y del filtro por inscripción guardado en el PR de 14b-2a y 14b-3.
4. Reporte de QA endpoint por endpoint antes de mergear cada paquete; gaps a la Deuda técnica del roadmap.

## Definición de hecho (además de §4 de la Estrategia de pruebas)

- Tabla de tests del paquete implementada, incluido el caso concurrente real cuando la tabla dice C y el sabotaje declarado en el PR.
- Decisiones D-491…D-504 registradas en el Registro con su columna de implementación, y en `docs/billing/decision-registry.md`; `BillingDecisionCoverageTest` en verde.
- Filas de matriz de autorización para cada endpoint; `contracts/openapi.json` regenerado y `oasdiff` sin cambios incompatibles.
- `docs/context/backend.md` (códigos de error nuevos) y `docs/billing/policy-catalog.md` (Policies nuevas, regenerado con `PolicyCatalogTest`) actualizados.
- Sin comentarios ni javadoc; identificadores y tests en inglés; textos al usuario en castellano.

## Partición en paquetes y orden

Orden: **14b-1 → 14b-2a → 14b-2b → 14b-3**; **14b-4** en paralelo con 14b-2b (solo comparte el DTO de moneda de 14b-1); **14b-5** tras 14b-2b y Q14b-2; **14b-6** al final. Sin migraciones previstas, por lo que no hay serialización de números de Flyway. Agente recomendado por paquete: el mismo de 14b-1 a 14b-3 (comparte puertos); un segundo para 14b-4 si hay slot de Maven libre (máx. 3).

Cada paquete cumple la regla de valor por PR: entrega una API consultable con su contrato y su fila de matriz, no infraestructura sola.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| **N+1 al resolver documentos** (un `findById` por movimiento) | describers por lote (D-497) y test de conteo b8/e12 |
| **Filtro por inscripción con `IN` enorme** en cuentas largas | tope con `warn` a 10.000 ids, medición g4; migración de índice solo si la medición lo exige |
| **Revelar el motivo interno de una reversión al alumno** | texto neutro por defecto (D-498); `staffReason` solo en endpoints de personal; pregunta Q14b-4 |
| **Saldo y página de fotos distintas** | `REPEATABLE_READ` de solo lectura + `lastEntrySequence` (D-502), test g3 |
| **Resumen que miente entre el vencimiento y el paso nocturno** | D-493 deriva la categoría por fecha (tests a3, a4, g7) |
| **`concept` guardado en castellano y sin versión** | se muestra tal cual; el front no lo parsea; cualquier dato estructurado va en `document` |
| **Zona horaria** | `Clock`/`ApplicationTime` en `America/Argentina/Buenos_Aires` en todo cálculo de "hoy" (g7) |
| **Cargos en $0 en páginas intermedias** (ventana por fecha mal definida) | D-499 + tests d11, d12; Q14b-3 por si se prefiere otra forma |
| **Duplicar `/me/…/invoices`** | decisión D-500 explícita: este endpoint es por cuenta y moneda; los por inscripción no se tocan |
| **Violaciones nuevas de Modulith** | no exponer nada por `billing.api`; los puertos son internos de `billing` |

## Preguntas para Gabriel

1. **Q14b-1 ¿La lista "A pagar" (`open-invoices`) entra en esta fase?** Hoy no hay forma de listar las facturas abiertas de toda la cuenta (los `/me/…/invoices` son por inscripción y no incluyen cargos sueltos). Opciones: (a) sí, paquete 14b-4 (70k); (b) no, se arma en el front juntando los de cada inscripción y los sueltos quedan afuera; (c) sí, pero devolviendo también las `PAID` recientes. **Recomiendo (a):** es la pestaña por defecto del mockup y el contrato de "pagar hasta acá" (V2-04b) necesita el orden en el servidor.

   **Respuesta de Gabriel (29-oct-2026):** sí, `open-invoices` ("A pagar") entra en V2-14b, en el paquete 14b-4.

   **Decidida el 30-oct-2026: se aplica la recomendación.**


2. **Q14b-2 ¿La pestaña Pagos se resuelve acá (14b-5) o en otra fase?** `GET /me/payments` hoy no dice "a qué se aplicó", ni la fecha de aprobación separada, ni el motivo del rechazo, que el mockup muestra; el subtítulo "Dinero en cuenta" de Mercado Pago tampoco está verificado como dato. Opciones: (a) 14b-5 con campos aditivos (50k); (b) nueva fase 14c; (c) el mockup se simplifica y se quita lo que no existe. **Recomiendo (a):** son campos nuevos opcionales (sin rotura de contrato); y que el mockup quite "Dinero en cuenta" hasta confirmar que el medio guarda ese dato.

   **Respuesta de Gabriel (29-oct-2026):** sí, la pestaña Pagos entra en V2-14b, en el paquete 14b-5.

   **Decidida el 30-oct-2026: se aplica la recomendación.**


3. **Q14b-3 ¿Cómo se muestran las facturas en $0 (beca del 100 %, D-193)?** No tienen movimiento, así que no entran en el extracto paginado. Opciones: (a) lista `coveredInvoices` por ventana de fechas en cada página, el front las intercala (D-499); (b) endpoint aparte `GET …/covered-invoices` y el front las pide una vez; (c) mostrarlas solo en el detalle de la inscripción, no en el extracto. **Recomiendo (a):** respeta la paginación sin romper el cursor y no suma una llamada más al abrir la pantalla.

   **Decidida el 30-oct-2026: se aplica la recomendación.**
4. **Q14b-4 ¿Qué ve el alumno de una reversión o un contracargo?** El `concept` de la reversión es el motivo que escribió quien la registró (puede ser interno, ej. "comprobante apócrifo"). Opciones: (a) texto neutro por causa ("Contracargo de la tarjeta", "Pago revertido") y el motivo crudo solo para el personal; (b) el motivo tal cual para todos; (c) el motivo solo si Dirección lo marca como visible al registrar. **Recomiendo (a):** protege al instituto y al alumno; (c) exige tocar el formulario de reversión (V2-04) y no está en el mockup.

   **Respuesta de Gabriel (29-oct-2026):** texto neutro ("Pago revertido") sin el motivo crudo; el motivo solo lo ve el personal.

   **Decidida el 30-oct-2026: se aplica la recomendación.**


5. **Q14b-5 ¿Qué ve Secretaría en `GET /students/{id}/current-account…`?** Opciones: (a) lo mismo que el alumno más `staffReason`; (b) lo mismo más borradores y facturas con pedido de cancelación pendiente marcadas; (c) lo mismo exacto que el alumno. **Recomiendo (a) ahora** y (b) cuando se diseñe V2-15 (la pantalla de Secretaría está sin mockup para esta lectura).

   **Decidida el 30-oct-2026: se aplica la recomendación.**
6. **Q14b-6 ¿Tope de 100 movimientos por página y 20 por defecto está bien?** El mockup carga de a 8. Opciones: (a) default 20, máximo 100; (b) default 8, máximo 50; (c) sin tope. **Recomiendo (a):** el front pide 8 explícitamente y el máximo de 100 cubre la vista de Secretaría sin riesgo de abuso.

   **Decidida el 30-oct-2026: se aplica la recomendación.**
7. **Q14b-7 ¿Las lecturas del personal se auditan con una línea de log o con registro persistente?** Hoy no hay antecedente en `billing` de auditar lecturas. Opciones: (a) línea `info` con actor y alumno (D-501/observabilidad); (b) tabla de auditoría de accesos; (c) nada. **Recomiendo (a):** alcanza para soporte, y (b) es un proyecto aparte (privacidad) que habría que decidir para todo el sistema, no solo para esta lectura.

   **Decidida el 30-oct-2026: se aplica la recomendación.**
