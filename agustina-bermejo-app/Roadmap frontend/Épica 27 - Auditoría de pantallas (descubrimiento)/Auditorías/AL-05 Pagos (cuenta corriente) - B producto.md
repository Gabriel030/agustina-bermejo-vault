# AL-05 Pagos (cuenta corriente) - B producto

Ruta `/alumno/pagos`, `frontend/src/pages/AlumnoPagos.jsx`. Base `origin/develop`. Pregunta del alumno: "¿cuánto debo, cuándo vence, cómo pago y qué ya pagué?". Hoy la pantalla solo responde "¿estoy al día?" por inscripción.

## Qué hace hoy (verificado por lectura)
- Pestañas Cuotas / Mis descuentos (`AlumnoPagos.jsx:34,79-83`); buscador de texto (`:85-94`).
- Tarjeta de matrícula de admisión pendiente (`:96`, `features/billing/components/AdmissionInvoicePendingCard.jsx`) y saldo a favor (`:98`, `features/billing/credit-notes/CreditBalanceCard.jsx:12-45`, solo si hay saldo > 0; si no, un link a notas de crédito).
- Tabla de inscripciones con nombre, tipo, estado de inscripción, fecha de alta y pill de estado (Al día / Moroso / Suspendido / Dado de baja) (`:119-158`). El único dato financiero es esa pill. Click lleva a `/alumno/pagos/{curso|carrera}/{id}` (`:137`, es AL-06).
- Fuente del estado: `GET /me/enrollment-payment-status` (`hooks/useBilling.js:4-9`), que devuelve solo `paymentStatus` y `paymentStatusUpdatedAt` (`MeInvoiceController.java:109`).

## Modalidad y facturación
- Modalidad de cursada: la pantalla no cambia. El único cruce es que facturación ya distingue inscripciones solo online (`OnlineOnlyEnrollmentLookupService`, `ProgramEnrollmentRepository.java:21`); la pregunta abierta Q9 del plan de modalidad (híbrida en facturación) no impacta esta vista hasta que se decida.
- Facturación está pausada: los POST de pago exigen `@RequiresModule(BILLING, minMode = FULL)` (`MeInvoiceController.java` mp-preference y bank-transfer-receipts), los GET no. En modo espejo la pantalla lista deuda sin permitir pagar; hoy no se le dice al alumno por qué (ver ítem 9).

## Ítems priorizados

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Resumen de deuda arriba: "Debés $X, próximo vencimiento el D" con botón "Pagar ahora" | Front: `AlumnoPagos.jsx:96-98` (hoy solo cards de admisión y saldo). Back: `outstandingAmount`, `dueDate`, `paymentStatus` en `MeInvoiceResponse` vía `/me/{program,course}-enrollments/{id}/invoices` (`MeInvoiceController.java:~100-107`) | Muy alto: es la pregunta número uno del alumno y hoy exige entrar a cada inscripción | Parcial: los datos existen pero repartidos en N llamadas; `useMyOpenInvoices` ya las agrega en el cliente (`useBilling.js:66-80`). Falta un endpoint agregado `GET /me/billing-summary` (total adeudado, próxima cuota, cantidad vencidas) | M (S si se reutiliza `useMyOpenInvoices`, M con endpoint) | Datos de plata: debe salir del mismo cálculo de `outstandingAmount`, no recalcularse en el front; facturación pausada | Decisión de producto: ¿se muestra mora con monto? |
| 2 | Columnas "Próximo vencimiento" y "Saldo" por inscripción (y ordenar por vencimiento) | `AlumnoPagos.jsx:119-158`; DTO sin esos campos `EnrollmentPaymentStatusResponse` (`paymentStatus`, `paymentStatusUpdatedAt`) | Muy alto: la pill "Moroso" no dice cuánto ni desde cuándo | Falta: ampliar `EnrollmentPaymentStatusResponse` con `outstandingAmount`, `nextDueDate`, `overdueInstallments` (el use case de standing ya existe: `invoiceQueryService.courseStanding/programStanding`, `MeInvoiceController.java:109-125`) | M | Cambio de contrato; baseline `frontend/src/test/contract/contract-baseline.json` | Ítem 1 comparte la consulta |
| 3 | Pagar directo desde la lista (botón "Pagar" en cuota vencida o por vencer) | Flujo existe: `AlumnoPagarSeleccion.jsx`, `AlumnoPagarTransferencia.jsx`, `useCrearPreferenciaMp` (`useBilling.js:82-87`), `/payment-config` (`:89`) | Alto: baja la fricción de 3 clics a 1 en el celular | Listo | S | Solo habilitado con billing FULL; manejar 403 del módulo | Ítems 1-2 para saber qué cuota |
| 4 | Historial de pagos del alumno ("Mis pagos realizados" con número de recibo, fecha, método, monto, estado) | Sin consumo en el front. Back: `GET /me/payments` (`StudentPaymentController.java:73`) devuelve `receiptNumber`, `paidOn`, `methodType`, `status`, `refundedAmount`, `chargeback`, `pendingRefunds` | Alto: es la prueba de pago que el alumno busca ("pagué y me reclaman"); hoy solo lo ve desde el detalle de cada factura | Listo | S-M (tercera pestaña "Pagos" o sección) | Mostrar solo campos del alumno (el DTO es compartido con staff y trae `actions`) | Ninguna |
| 5 | Descargar / compartir comprobante de pago (PDF) | Ningún endpoint de PDF o descarga en `contracts/openapi.json` (búsqueda de pdf/download/statement: sin resultados de facturas) | Alto: constancia para trámites, becas, empleadores | Falta: endpoint de comprobante PDF (depende de la factura electrónica) | L | Valor legal, ver AFIP | Épica 20 (Factura electrónica AFIP) y Épica 23 (constancias) |
| 6 | Pedir devolución del saldo a favor desde la app (elegibilidad, preview, solicitud, seguimiento) | Sin consumo en el front. Back: `GET /me/refund-eligibility` (`RefundPreviewController.java:50`), `POST /me/refund-requests/preview` (`:34`), `POST /me/refund-requests` (`RefundController.java:50`), `GET /me/refunds`, `GET /me/refund-requests`. Hoy la tarjeta dice "consultá en administración" (`CreditBalanceCard.jsx:26`) | Alto: el alumno espera autoservicio; descarga a administración | Listo (con `blockedBy` y regla D-264 de deuda vencida) | M | Dinero y aprobación: el pedido abre una solicitud en Aprobaciones; requiere billing FULL; copy claro cuando `REFUND_BLOCKED_BY_OVERDUE_DEBT` | Registro de decisiones D-264; facturación pausada |
| 7 | Pago anual adelantado con cotización (descuento por pagar el año) | Sin consumo en el front. Back: `GET /me/program-enrollments/{id}/annual-upfront/quote` (`AnnualUpfrontQuoteController.java:19`), `POST /me/program-enrollments/{id}/annual-upfront-requests` (`AnnualUpfrontRequestController.java:39`), `POST .../discard` (`:32`), `GET /me/annual-upfront-requests` (`AnnualUpfrontRequestViewController.java:25`) | Alto: impulsa recaudación temprana y el alumno ahorra; diferenciador | Listo | L | Flujo con cotización y aprobación; módulo pausado | Decisión de Gabriel: ¿se ofrece en el MVP? |
| 8 | Aviso y recordatorios in-app/push de vencimiento ("tu cuota vence en 3 días") | Back: motor de recordatorios de cobranza (`billing/collections/domain/CollectionReminder.java`, `DailyReminderDigest.java`) y `/me/notifications`, `/me/notification-preferences` en el contrato; la pantalla no los enlaza | Medio-alto: reduce mora sin intervención humana | Parcial: los recordatorios salen por mail; falta confirmar canal in-app/push | M | Duplicar avisos si se suma un canal; preferencias del alumno | Épica 25 (PWA/push) |
| 9 | Mensaje claro cuando facturación está en modo espejo (no se puede pagar online; "pagá en administración") | `AlumnoPagos.jsx` no consulta el modo; los POST devuelven error de módulo | Medio: evita errores crudos | Parcial: el GET de módulo existe en la consola de switches; falta confirmar endpoint lectura para alumno | S | Ninguno | Backlog consola de switches |
| 10 | Estados vacíos y ayuda: "Sin deuda" explícito, explicación de Moroso/Suspendido con qué hacer | `AlumnoPagos.jsx:15-20,113-117` (mensaje vacío genérico "No tenés inscripciones activas") | Medio | Listo (solo copy y tooltip; `paymentStatusUpdatedAt` ya llega y no se muestra, "Moroso desde...") | S | Ninguno | Ninguna |
| 11 | Búsqueda reemplazable por filtros útiles (solo con deuda, por año) | Buscador de texto sobre pocas filas (`:32,69-75`); un alumno típico tiene 1-3 inscripciones | Bajo | Listo (cliente) | S | Ninguno | Reasignar el espacio al ítem 1 |
| 12 | Notas de crédito y descuentos más visibles (hoy un link suelto) | `CreditBalanceCard.jsx:38-44`, `MyDiscountsTab` (`GET /me/student-discounts`, `StudentDiscountController.java:98`) | Bajo-medio | Listo | S | Ninguno | Ítem 1 |

## Top 3 por valor
1. Ítems 1 y 2: resumen de deuda y columnas de vencimiento y saldo (dar la respuesta a "¿cuánto y cuándo?" sin entrar a cada inscripción). Backend parcial: conviene un endpoint agregado o ampliar `EnrollmentPaymentStatusResponse`.
2. Ítem 4 junto con el 3: historial de pagos realizados y pagar directo desde la lista; backend listo (`/me/payments`, flujo de pago existente).
3. Ítem 6: autoservicio de devolución del saldo a favor; backend completo, falta toda la UI.

## Huecos de backend
- Resumen agregado de deuda del alumno (total adeudado, próxima cuota, vencidas) y los mismos campos en `EnrollmentPaymentStatusResponse`.
- Comprobante de pago en PDF (depende de Épica 20).
- Canal in-app/push de recordatorios de vencimiento por alumno (por confirmar).

## Decisiones para Gabriel
- ¿El alumno ve el monto de mora y recargos, o solo el estado?
- ¿Pago anual adelantado y autoservicio de devolución entran antes o después de reactivar facturación?
- Con facturación en espejo: ¿la pantalla se oculta, o se muestra de solo lectura con aviso?

## No verificado
- No se corrió la app ni los tests; no se vio el render real de la pantalla ni en celular.
- No se confirmó qué módulo/modo se activa por instituto en runtime ni si existe lectura de modo para el alumno.
- No se leyó el detalle AL-06 ni los DTO de `PaymentActionsResponse`/`chargeback` línea a línea; las líneas de `MeInvoiceController` de mp-preference y recibos son aproximadas (bloque 60-125 leído).
- Deduplicación contra la tabla de la Épica 28 y actualización de la fila AL-05 del inventario quedan pendientes (el brief prohíbe tocar otras notas).
