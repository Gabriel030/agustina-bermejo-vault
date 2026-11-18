# AL-05 Pagos (cuenta corriente) - A backend

Pantalla: `/alumno/pagos` (`frontend/src/pages/AlumnoPagos.jsx`). Base `origin/develop`. Ángulo A: backend hacia la pantalla. Solo lectura; la UI no se corrió.

## Qué usa hoy la pantalla
- `GET /me/enrollment-payment-status` (`hooks/useBilling.js:7`, `AlumnoPagos.jsx:35`): un estado por inscripción, pintado como pill (`AlumnoPagos.jsx:15-20`).
- Listas de inscripciones (`useMisCursos`, `useMisMatriculaciones`, `AlumnoPagos.jsx:33-34`), `AdmissionInvoicePendingCard` (`AlumnoPagos.jsx:93`, sale de solicitudes de carrera), `GET /me/credit-balance` (`CreditBalanceCard.jsx:13`), y la pestaña `GET /me/student-discounts` (`useStudentDiscounts.js:41`).
- Búsqueda solo en memoria por nombre/tipo (`AlumnoPagos.jsx:57-64`).

## Ítems (backend ofrece, la pantalla no usa)

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Resumen "cuánto debo y qué vence primero" arriba de la lista (deuda total, próxima fecha, cantidad de cuotas vencidas), sin entrar a cada inscripción | Front: `AlumnoPagos.jsx:90-97` solo muestra pill. Back: `MeInvoiceController.java:97-107` devuelve `MeInvoiceResponse` con `dueDate`, `outstandingAmount`, `paymentStatus` (`dto/MeInvoiceResponse.java:16-21`); el hook ya existe y calcula todo en cliente: `useMyOpenInvoices` (`hooks/useBilling.js:66-80`) | Muy alto: es la pregunta #1 del alumno y hoy exige abrir cada inscripción | Parcial: hay datos pero por inscripción (N+1: una llamada por inscripción, `useBilling.js:70-75`). Falta un agregado `GET /me/billing-overview` (existe el equivalente de staff `GET /students/{id}/billing-overview`, `StudentBillingOverviewController`) | M con el hook actual (S para el front, riesgo de N+1); L si se agrega el endpoint | Datos: sumar importes en cliente puede divergir del backend; usar `Money` | Ninguna; conviene el agregado si crece la lista |
| 2 | Historial de pagos realizados del alumno (fecha, método, monto, comprobante, estado) | Back: `GET /me/payments` `StudentPaymentController.java:73-75` (`@PreAuthorize ALUMNO`), DTO `StudentPaymentResponse.java:13-14` (amount, approvedAmount, refundedAmount, status, gateway, methodType, paidOn, receiptNumber, chargeback). Front: ningún uso (grep de `/me/payments` en `frontend/src` sin resultados) | Alto: constancia de qué pagué, imprescindible para reclamos | Listo (ojo: el DTO incluye `actions` y `chargeback` pensados para staff, `StudentPaymentResponse.java:28-30`; revisar si el alumno debe verlos) | S/M | Exposición de campos de staff al alumno | Ninguna |
| 3 | Estado de los comprobantes de transferencia enviados (pendiente / aprobado / rechazado con motivo) visible en la lista | Back: `GET /me/bank-transfer-receipts` `MeInvoiceController.java:85-89`; hook `useBilling.js:30`. Front: no se consume en `AlumnoPagos.jsx` (sí en el detalle) | Alto: evita que el alumno reenvíe o llame a administración | Listo | S | Bajo | Ninguna |
| 4 | Pago anual adelantado: cotización con ahorro y pedido desde el alumno | Back: `GET /me/program-enrollments/{id}/annual-upfront/quote` `AnnualUpfrontQuoteController.java:19`, `POST .../annual-upfront-requests` (con `Idempotency-Key`) `AnnualUpfrontRequestController.java:39-42`, `POST /me/annual-upfront-requests/{id}/discard` `:32`, `GET /me/annual-upfront-requests` `AnnualUpfrontRequestViewController.java:25-37`. Cotización con líneas por mes, descuento y `requestDeadline` (`AnnualUpfrontQuoteResponse.java:16-24,32`). Front: sin uso (grep `annual-upfront` en `frontend/src` vacío) | Alto: ahorro real para el alumno y cobro anticipado para el instituto | Listo (completo, con idempotencia y descarte) | L (flujo nuevo: cotizar, confirmar, ver pedido, descartar) | Plata: debe respetar D-xxx de facturación; facturación pausada; `@RequiresModule` FULL | Decisión de Gabriel sobre incluir en el MVP; módulo de facturación pausado |
| 5 | Elegir plan de pago (cuotas) al inscribirse o cambiarlo | Back: `POST /course-enrollments/{id}/payment-plan` y `/program-enrollments/{id}/payment-plan` permiten rol ALUMNO (`PaymentPlanSelectionController.java:31-42`). Front: sin uso (grep `payment-plan` vacío) | Medio-alto: autonomía del alumno | Parcial: falta un GET de opciones para el alumno; `PaymentPlanOptionController.java:31-41` solo tiene POST de DIRECTOR | M (L si hay que crear el GET) | Plata | Ítem de backend (GET de opciones) |
| 6 | Explicar "por qué estoy moroso/suspendido" y desde cuándo | Back: `EnrollmentPaymentStandingView.java:8-9` tiene `suspendedSince` y `statusChangedAt`; `EnrollmentPaymentStatusResponse.java:5` solo expone `paymentStatusUpdatedAt` (se pierde `suspendedSince`). El historial `.../payment-standing/history` es solo staff (`EnrollmentPaymentStandingController.java:40-50`). Front: pill sin fecha (`AlumnoPagos.jsx:128`) | Medio-alto: transparencia ante una baja o suspensión | Parcial: falta exponer `suspendedSince` y causa al alumno | S/M | Dato sensible; consistencia con las decisiones de mora | Gap de billingStanding (mora) pendiente en memoria del proyecto |
| 7 | Saldo a favor: mostrar desglose (reservado por devoluciones pendientes vs. disponible) | Back: `StudentCreditBalanceResponse.java:6` (`unallocatedCredit`, `reservedByPendingRefunds`, `availableCredit`). Front: solo `availableCredit` (`CreditBalanceCard.jsx:14,28`) y texto "consultá en administración" (`:26`) | Bajo-medio | Listo | S | Bajo | Ninguna |
| 8 | Notas de crédito propias con detalle en la misma pantalla | Back: `GET /me/credit-notes`. Front: ya existe como subruta (`CreditBalanceCard.jsx:10`) | Bajo (ya cubierto) | Listo | - | - | Cubierto por la subpantalla |
| 9 | Indicar si la inscripción es online (puede cambiar qué se factura) | Back: `findIdsOfOnlineOnlyEnrollments` filtra facturación por `teachingMode = ONLINE` (`CourseEnrollmentRepository.java:42`, `ProgramEnrollmentRepository.java:20`, según Plan Modalidad de cursada línea 99). No se expone al alumno | Bajo | Falta (campo en `MeEnrollmentBillingStatusResponse.java:11-14`) | S | Q9 abierta (híbrido) | Decisión Q9 de Modalidad de cursada |
| 10 | Aviso de pago pendiente de acreditar (MP pendiente) y fecha de vencimiento de mora | Back: `LatePaymentSettings` solo ADMINISTRATIVO/DIRECTOR (`LatePaymentSettingsController.java:38-39`); no hay endpoint de alumno que diga recargo o fecha de mora | Medio | Falta (endpoint de lectura para ALUMNO o campo en la factura) | M | Plata | Facturación pausada |

## Modalidad de cursada y facturación
- Modalidad: la pantalla hoy no cambia por modalidad; el backend solo distingue "solo online" al facturar (ítem 9). Pendiente Q9 (híbrido).
- Facturación: toda la pantalla depende de facturación (pausada). Los endpoints de pago llevan `@RequiresModule(BILLING, FULL)` (`MeInvoiceController.java:69,77`); las lecturas (`/me/enrollment-payment-status`, listas de cuotas, receipts) no. Con el módulo apagado la pantalla debería mostrar un estado vacío explícito; no se verificó cómo se comporta.

## Top 3 por valor
1. Ítem 1: resumen de deuda y próximo vencimiento (backend casi listo; riesgo de N+1 si se usa `useMyOpenInvoices` tal cual).
2. Ítem 2: historial de pagos con `GET /me/payments` (backend listo, cero uso en el front).
3. Ítem 4: pago anual adelantado (backend completo y sin pantalla; es el hueco funcional más grande).

## Huecos de backend
- Endpoint agregado de deuda del alumno (`/me/billing-overview`) para evitar N+1.
- GET de opciones de plan de pago para ALUMNO (`PaymentPlanOptionController.java:31-41` solo tiene POST de DIRECTOR).
- `suspendedSince` y causa de mora en `EnrollmentPaymentStatusResponse.java:5`.
- Lectura de recargo por mora para el alumno.
- Paginación/filtros: ninguno de los endpoints `/me/*` pagina ni filtra (devuelven listas completas); aceptable para un alumno, a revisar si crece el historial.

## No verificado
No se corrió la app ni los tests; la UI no se vio. No se revisaron los roles en runtime ni qué hace el front con el módulo de facturación apagado. Se verificó por lectura de `origin/develop` (controllers, DTOs y front). No se cruzó contra la tabla de la Épica 28 (no se editó el inventario ni la épica, por ser solo lectura).
