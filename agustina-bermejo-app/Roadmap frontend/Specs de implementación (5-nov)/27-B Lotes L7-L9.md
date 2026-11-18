---
proyecto: agustina-bermejo-app
tipo: spec de implementación
fecha: 2026-11-05
base: origin/develop @ 7711e138 (#535)
---

# 27-B Lotes L7-L9 (facturación staff 1, staff 2, alumno)

## 0. Estado real (verificado 5-nov)
- **L7, L8 y L9 NO fueron auditados.** Épica 27 §4.6 y §4.3 marcan AD-10..AD-23 y AL-06..AL-08 como "pendiente"; no existen notas `AD-xx`/`AL-06..08` en `Épica 27 .../Auditorías/` y la Épica 28 no tiene hallazgos de L7-L9 (solo §3.8.6 FA-01..FA-07 de AL-05, lote L1). `git log origin/develop` no muestra PRs de esos lotes.
- Por lo tanto esta spec cubre: (a) un bug real encontrado leyendo L9 (AL-08), (b) los ítems FA-01/FA-02/FA-06 de la Épica 28 que L9 toca, con el DTO exacto, y (c) los paquetes de **auditoría** L7/L8 que deben correr antes de poder especificar sus mejoras. No se inventan hallazgos de staff.
- Facturación está pausada (fuera del MVP, `@RequiresModule(BILLING)`); todo lo de abajo se mergea con el módulo apagado sin efecto visible. Mockup (`ux-advisor` + Gabriel) es obligatorio antes de codificar P3.
- Última migración en develop: **V179** (master: V110). Ningún paquete de abajo crea migración (solo lecturas).

## 1. Mapa de paquetes
| Paq | Contenido | Tipo | Tokens | Depende de | Archivos que toca | Paralelo con |
|---|---|---|---|---|---|---|
| P0 | Bug `useMyOpenInvoices` (AL-08) | Front | ~25k | - | `hooks/useBilling.js`, `AlumnoPagarTransferencia.test.jsx` | P1, P4, P5 |
| P1 | Backend: `suspendedSince` + `GET /me/billing-overview` (FA-01/FA-06) | Maven | ~70k | - | `billing/dto/*`, `billing/controller/MeInvoiceController.java`, usecase nuevo, matrix CSV, tests | P0, P4, P5 |
| P2 | Front: resumen de deuda + estado explicado en Pagos | Front | ~60k | P1 mergeado, mockup aprobado | `pages/AlumnoPagos.jsx`, `hooks/useBilling.js` (conflicto con P0: mergear P0 primero) | P4, P5 |
| P3 | Front: historial de pagos (`/me/payments`) en Pagos (FA-02) | Front | ~50k | mockup; P2 mergeado (misma pantalla) | `pages/AlumnoPagos.jsx`, `hooks/useBilling.js` | P4, P5 |
| P4 | Auditoría L7 (AD-10..AD-16), solo lectura | Doc | ~600k en 7 sub-agentes de ~90k | - | solo Obsidian | P5 |
| P5 | Auditoría L8 (AD-17..AD-23) + AL-06/07/08 | Doc | ~560k + ~270k | - | solo Obsidian | P4 |

Orden: P0 y P1 en paralelo -> P2 -> P3. P4/P5 independientes (máx. 2 agentes simultáneos).

---
## P0. Corregir `useMyOpenInvoices` (contrato roto, AL-08)

**1. Objetivo / terminado.**
`useMyOpenInvoices` (`frontend/src/hooks/useBilling.js:66-80`) hace `results.flatMap((r) => r.data ?? [])`, pero `GET /me/{course|program}-enrollments/{id}/invoices` devuelve un **objeto** `MeEnrollmentBillingStatusResponse(paymentStatus, paymentStatusUpdatedAt, invoices, enrollmentType, enrollmentId, productName, productId)` (`MeInvoiceController.java` líneas de `myCourseInstallments`/`myProgramInstallments`). Resultado hoy: `invoices` contiene objetos de estado, `orderedPayableInvoices` (`lib/bankTransferReceipt.js:23`) no los reconoce, `usingList` queda false y "un comprobante cubre varias cuotas" nunca se ofrece. El test lo oculta porque mockea un array (`AlumnoPagarTransferencia.test.jsx:80`).
Terminado: el hook aplana `result.data.invoices`, el test mockea la forma real y pasa; la pantalla ofrece las cuotas pendientes en orden.

**2. Prerrequisitos.** Ninguno. Sin migración.

**3. Pasos.**
1. Modificar `frontend/src/hooks/useBilling.js`, función `useMyOpenInvoices`, línea del flatMap:
```js
const invoices = results.flatMap((result) => result.data?.invoices ?? []);
```
2. Modificar `frontend/src/pages/AlumnoPagarTransferencia.test.jsx`:
   - `renderTransfer` (línea ~80): `http.get(`${API}/me/course-enrollments/9/invoices`, () => HttpResponse.json(enrollmentBilling(invoices)))`.
   - Agregar helper al tope del archivo:
```js
function enrollmentBilling(invoices) {
  return { paymentStatus: 'OVERDUE', paymentStatusUpdatedAt: null, invoices, enrollmentType: 'COURSE', enrollmentId: 9, productName: 'Curso de prueba', productId: 1 };
}
```
   - Mismo cambio en el handler de la línea ~557 (`HttpResponse.json(enrollmentBilling(INSTALLMENTS))`).
3. Revisar `AlumnoPagoDetalle.test.jsx` (ya usa `.invoices`, líneas 44-143): sin cambios; solo confirmar.

**4. Tests.**
- `offersEveryOpenInstallmentOrderedByDueDateWhenBackendReturnsEnrollmentObject` (nuevo, en `AlumnoPagarTransferencia.test.jsx`): arrange 3 cuotas vencidas con `enrollmentBilling`; act: abrir `/alumno/pagos/61/transferencia`, ir al paso comprobante; assert: el formulario lista 3 cuotas ordenadas por `dueDate` y `initialCount` = posición de la 61 + 1.
- Los existentes deben seguir verdes con el mock corregido (si alguno dependía del array, ajustarlo: es evidencia del bug).

**5. Verificar.** `cd frontend && npx vitest run src/pages/AlumnoPagarTransferencia.test.jsx src/pages/AlumnoPagoDetalle.test.jsx src/lib/bankTransferReceipt.test.js` y `npm run lint`.

**6. Archivos:** `frontend/src/hooks/useBilling.js`, `frontend/src/pages/AlumnoPagarTransferencia.test.jsx`.

**7. Trampas.** Cero comentarios. El nombre `useMyOpenInvoices` está en inglés: no renombrar los hooks en castellano (`useFacturasDeCurso`) en este PR. Si falla un test existente al corregir el mock, no volver al array: arreglar el test.

---
## P1. Backend: `suspendedSince` y `GET /me/billing-overview`

**1. Objetivo / terminado.**
(a) El alumno ve desde cuándo está suspendido (`EnrollmentPaymentStandingView.suspendedSince`, hoy descartado en `EnrollmentPaymentStatusResponse`). (b) Un solo endpoint devuelve deuda total, cuotas vencidas y próximo vencimiento calculados con `Money` en servidor (evita N+1 y suma en cliente; regla Money/Percentage del repo).
Terminado: contrato OpenAPI actualizado, matrix con la fila nueva, tests verdes, `ErrorCatalogTest` y tests de arquitectura verdes.

**2. Prerrequisitos.** Sin migración. Leer antes: `docs/context/backend.md` (Use Case, líneas ~21-70 y 105-125), `docs/context/modules.md`, `InvoiceQueryService.java:145-175` (`hasDebt`/`hasOverdueDebt`: reutilizar su definición de "factura abierta" y "vencida"; no reimplementarla).

**3. Pasos.**
1. Modificar `backend/src/main/java/com/red_escuela/backend/billing/dto/EnrollmentPaymentStatusResponse.java`:
```java
public record EnrollmentPaymentStatusResponse(String enrollmentType, Long enrollmentId, String paymentStatus,
                                              LocalDateTime paymentStatusUpdatedAt, LocalDate suspendedSince) {
}
```
2. Modificar `EnrollmentPaymentStandingView.java` (`billing/api/`): agregar
```java
public static LocalDate suspendedSinceOrNull(EnrollmentPaymentStandingView standing) {
    return standing == null ? null : standing.suspendedSince();
}
```
3. Modificar `billing/controller/MeInvoiceController.java`, método `enrollmentPaymentStatusResponse` (única construcción del record): agregar `EnrollmentPaymentStandingView.suspendedSinceOrNull(standing)` como 5º argumento.
4. Crear `billing/dto/MeBillingOverviewResponse.java`:
```java
public record MeBillingOverviewResponse(String currency, Money totalOutstanding, Money overdueOutstanding,
                                        int openInstallmentsCount, int overdueInstallmentsCount,
                                        LocalDate nextDueDate, Money nextDueAmount, List<EnrollmentLine> enrollments) {
    public record EnrollmentLine(String enrollmentType, Long enrollmentId, String productName, String paymentStatus,
                                 Money outstanding, LocalDate nextDueDate, LocalDate suspendedSince) {
    }
}
```
5. Crear interfaz `billing/usecase/<subdominio>/DescribeOwnBillingOverviewUseCase.java` (elegir el subdominio de invoices ya existente en `billing/usecase/`; si no hay, ver `backend.md:123` antes de crear uno):
```java
public interface DescribeOwnBillingOverviewUseCase {
    MeBillingOverviewResponse describeOwnBillingOverview(Long studentId);
}
```
6. Crear `DescribeOwnBillingOverviewService` (`@UseCase`, en el mismo paquete). Si el subdominio tiene `UseCaseBranchingTest` (prohíbe `if`/`switch`/ternarios en `*Service` `@UseCase`; `backend.md:149`), delegar la lógica con ramas a un colaborador en `service/` (p. ej. `BillingOverviewAssembler`) y que el `*Service` solo orqueste. Lógica: por cada inscripción del alumno (`courseEnrollmentRepository.findByStudentId`, `programEnrollmentRepository.findByStudentId`) obtener facturas con `InvoiceQueryService.byOwnCourse/byOwnProgram` (líneas 100-118), quedarse con las abiertas (mismo predicado que `hasDebt`), sumar `outstandingAmount` con `Money::plus` partiendo de `Money.zero(currency)`; vencidas = `dueDate` anterior a hoy (usar el `Clock` inyectado, como el resto del módulo); `nextDue*` = la abierta no vencida de menor `dueDate` (si no hay, `null`).
7. Modificar `MeInvoiceController`: inyectar el use case (agregar al constructor, patrón existente) y agregar
```java
@GetMapping("/billing-overview")
public MeBillingOverviewResponse myBillingOverview() {
    Long studentId = currentStudentService.resolveCurrentStudent().getId();
    return describeOwnBillingOverviewUseCase.describeOwnBillingOverview(studentId);
}
```
   Heredará `@RequiresModule(BILLING)` de la clase (lectura, sin `minMode`: igual que `/enrollment-payment-status`). Agregar `@PreAuthorize("hasRole('ALUMNO')")` al método (el resto de `/me/*` de esta clase se apoya en `CurrentStudentService`; la fila de matrix de abajo exige ALUMNO solo).
8. `backend/src/test/resources/security/authorization-matrix.csv`: agregar fila (misma columna que `/me/credit-balance`):
```
GET,/me/billing-overview,DENY,ALLOW,DENY,DENY,DENY,DENY,DENY,,
```
9. `docs/api/error-catalog.md` y `ErrorCatalogTest`: **sin entradas nuevas** (el endpoint no introduce códigos). Si `ErrorCatalogTest` compara OpenAPI, regenerar `contracts/openapi.json` con el procedimiento de `docs/context/workflow.md`.
10. Respuesta ejemplo (documentar en `@ApiResponse` 200):
```json
{"currency":"ARS","totalOutstanding":"105600.00","overdueOutstanding":"52800.00","openInstallmentsCount":3,"overdueInstallmentsCount":1,
 "nextDueDate":"2026-11-10","nextDueAmount":"52800.00",
 "enrollments":[{"enrollmentType":"CourseEnrollment","enrollmentId":9,"productName":"Curso de prueba","paymentStatus":"OVERDUE","outstanding":"105600.00","nextDueDate":"2026-11-10","suspendedSince":null}]}
```
    Verificar contra la serialización real de `Money` (strings con 2 decimales en los fixtures: `money('52800.00')`).
    Errores: 401/403 estándar; 403 `MODULE_NOT_AVAILABLE`/equivalente si el módulo está apagado (copiar el código real de `@RequiresModule`, no inventarlo).

**4. Tests.**
- `MeInvoiceControllerTest` (o el test de controller existente del módulo): `myPaymentStatusExposesSuspendedSince` (arrange standing SUSPENDED con `suspendedSince=2026-10-01`; assert JSON `[0].suspendedSince == "2026-10-01"`), `myPaymentStatusReturnsNullSuspendedSinceWhenUpToDate`.
- `DescribeOwnBillingOverviewServiceTest` (unitario): `sumsOutstandingAcrossCourseAndProgramEnrollments`, `countsOnlyPastDueInstallmentsAsOverdue`, `picksEarliestFutureDueDateAsNext`, `returnsZeroAndNullNextDueWhenNoOpenInvoices`, `ignoresCreditedAndPaidInvoices`.
- `AuthorizationMatrixTest` (existente) pasa con la fila nueva; agregar caso de integración `billingOverviewIsForbiddenForStaffRoles`.
- Integración: `billingOverviewMatchesPerEnrollmentInvoiceSum` (misma suma que `/me/course-enrollments/{id}/invoices`).

**5. Verificar** (máx. 2 Maven en la máquina; mirar `uptime`): `cd backend && ./mvnw -q test -Dtest='DescribeOwnBillingOverview*,MeInvoiceController*,AuthorizationMatrix*,ErrorCatalogTest,UseCaseBranchingTest,ModulithArchitectureTest'`; luego la CI local completa de `docs/context/workflow.md` antes de abrir el PR contra `develop`.

**6. Archivos:** los 3 modificados + 3 creados + matrix + tests; `contracts/openapi.json` si se regenera.

**7. Trampas.** Identificadores en inglés, cero comentarios. Los DTO de billing viven en `billing/dto/` (no `api/`): `api/` es solo para lo que otros módulos consumen (ADR 0002); el overview es salida HTTP, no cruza módulos. No sumar `BigDecimal`: solo `Money`. No hacer N+1 por factura: cargar por inscripción (1 consulta por inscripción) y medirlo en el test de integración si hay contador de queries. El front actual ignora campos extra: agregar `suspendedSince` es retrocompatible.

---
## P2. Front: resumen de deuda y estado explicado en Pagos (FA-01, FA-06)

**1. Objetivo / terminado.** Arriba de `AlumnoPagos` (`pages/AlumnoPagos.jsx:90`, antes de `AdmissionInvoicePendingCard`) una card: "Debés $X", "Próximo vencimiento D", "N cuotas vencidas", botón "Pagar ahora" (lleva a la cuota vencida más antigua: `/alumno/pagos/{invoiceId}/seleccion`); si no hay deuda, "Estás al día". La pill de estado muestra "Suspendido desde D" cuando `suspendedSince` existe.
Terminado: mockup aprobado, tests de la pantalla verdes, sin cálculo de plata en cliente.

**2. Prerrequisitos.** P1 mergeado (contrato real); P0 mergeado (mismo `useBilling.js`); **mockup** con `ux-advisor` y aprobación de Gabriel (Épica 28 §4); dirección B de la Épica 26 (usar componentes de hoy si 26.B no está).

**3. Pasos.**
1. `frontend/src/hooks/useBilling.js`: agregar
```js
export function useBillingOverview() {
  return useQuery({ queryKey: ['me', 'billing-overview'], queryFn: () => apiFetch('/me/billing-overview') });
}
```
2. Crear `frontend/src/features/billing/components/BillingOverviewCard.jsx` — `export function BillingOverviewCard()`; usa `useBillingOverview`, `GlassCard`, `Skeleton`, `Button`, `formatMoney`/`formatDate` de `@/lib/billing`. Props: ninguna. Estados: loading (Skeleton), error (texto "No pudimos cargar tu deuda" + reintentar), `openInstallmentsCount === 0` ("Estás al día"), con deuda. Texto de usuario en castellano.
3. Exportar en `frontend/src/features/billing/index.js` y renderizar en `AlumnoPagos.jsx` sobre `AdmissionInvoicePendingCard`.
4. `AlumnoPagos.jsx`: en `findStanding` devolver también `suspendedSince` (agregar campo a cada fila) y mostrar bajo la pill `Suspendido desde {formatDate(suspendedSince)}` cuando `standing === 'SUSPENDED'`.
5. Botón "Pagar ahora": necesita el `invoiceId` más antiguo vencido. **Pregunta abierta Q1**: el overview no lo trae; recomendación: agregar `oldestOverdueInvoiceId` (Long, nullable) a `MeBillingOverviewResponse` en P1 en vez de hacer otra llamada.

**4. Tests** (`AlumnoPagos.test.jsx`, existente): `showsTotalOutstandingAndNextDueDateFromOverview`, `showsUpToDateMessageWhenNoOpenInstallments`, `showsSuspendedSinceDateNextToSuspendedPill`, `payNowNavigatesToSelectionOfOldestOverdueInvoice`, `showsRetryWhenOverviewFails`. Mock con `http.get(`${API}/me/billing-overview`, ...)` y la forma exacta del JSON de P1.

**5. Verificar.** `cd frontend && npx vitest run src/pages/AlumnoPagos.test.jsx && npm run lint && npm run build`.

**6. Archivos:** `hooks/useBilling.js`, `features/billing/components/BillingOverviewCard.jsx` (nuevo), `features/billing/index.js`, `pages/AlumnoPagos.jsx`, `pages/AlumnoPagos.test.jsx`.

**7. Trampas.** Montos sin `font-mono` (Épica 28/feedback UI). Poco texto: título corto, número grande, explicación en tooltip. Con módulo en espejo/apagado el endpoint puede responder error de módulo: tratar como estado vacío (FA-05 lo resuelve del todo; no ampliar aquí). No sumar en cliente.

---
## P3. Front: historial de pagos del alumno (FA-02)

**1. Objetivo / terminado.** Tercera pestaña "Historial" en `AlumnoPagos` (hoy `cuotas` y `descuentos`, `AlumnoPagos.jsx:34,63-66`) con `GET /me/payments`: fecha (`paidOn`), método (`methodType`), monto (`amount`), recibo (`receiptNumber`), estado (`status`). Terminado: mockup aprobado, tabla TanStack v8 (estándar del repo), traducciones de enums al castellano.

**2. Prerrequisitos.** P2 mergeado (misma pantalla); mockup aprobado. Backend ya existe: `StudentPaymentController.listOwnPayments` (`@PreAuthorize ALUMNO`, matrix ya tiene `GET,/me/payments`). **Pregunta abierta Q2**: el DTO `StudentPaymentResponse` incluye `actions` y `chargeback` de staff y, para `/me/payments`, `from(Payment)` los deja en `null` (`StudentPaymentResponse.from(Payment)` -> `of(payment, null, null, null)`), así que no se filtra información; recomendación: no crear DTO nuevo, el front ignora esos campos. Confirmar con un test de controller (abajo).

**3. Pasos.**
1. `useBilling.js`: `export function useOwnPayments() { return useQuery({ queryKey: ['me','payments'], queryFn: () => apiFetch('/me/payments') }); }`
2. Crear `frontend/src/features/billing/components/OwnPaymentsTab.jsx` (`export function OwnPaymentsTab()`), tabla TanStack v8 con columnas `paidOn`, `methodType`, `amount`, `receiptNumber`, `status`; ordenada por `paidOn` desc; estado vacío "Todavía no registraste pagos".
3. Crear `frontend/src/features/billing/components/paymentLabels.js` con `METHOD_LABELS` y `STATUS_LABELS` (leer los enums reales: `PaymentMethodType` y `PaymentStatus` en el backend `billing/payment/domain/` antes de escribir las claves; no inventarlas).
4. `AlumnoPagos.jsx`: tab `historial` (`searchParams.get('tab')`) y `TabsTrigger`.
5. Exportar en `features/billing/index.js`.

**4. Tests.** Front: `listsOwnPaymentsNewestFirst`, `showsEmptyStateWhenNoPayments`, `translatesMethodAndStatusToSpanish`. Backend (si el test no existe): `ownPaymentsDoNotExposeStaffActionsOrChargeback` en el test de `StudentPaymentController` (assert `actions == null && chargeback == null` en `/me/payments`).

**5. Verificar.** `npx vitest run src/pages/AlumnoPagos.test.jsx src/features/billing`; backend: `./mvnw -q test -Dtest=StudentPaymentController*`.

**6. Archivos:** `hooks/useBilling.js`, 2 nuevos en `features/billing/components/`, `features/billing/index.js`, `pages/AlumnoPagos.jsx` y su test.

**7. Trampas.** Textos de usuario en castellano, enums traducidos. Montos sin `font-mono`. No mezclar con el comprobante de transferencia (FA-02 menciona su estado; va en un PR aparte usando `useMisComprobantes`).

---
## P4. Auditoría L7 (AD-10 a AD-16) y P5. Auditoría L8 (AD-17 a AD-23) + AL-06/07/08

No hay hallazgos que implementar: primero hay que producirlos con la plantilla de Épica 27 §2 (dos notas por pantalla, formato de ítem con archivo:línea, Top 3, huecos de backend, No verificado). Reglas: solo lectura, base `origin/develop`, ≤90k tokens por pantalla, retorno ≤6 líneas, deduplicar contra Épica 28 §3.8.6 (FA-01..FA-07) y las decisiones D-xxx del Registro de decisiones de facturación (nunca contradecirlas).

| Sub-paquete | Pantallas (archivo en develop) |
|---|---|
| P4a | AD-10 `pages/AdministrativoFacturacion.jsx` + AD-11 `pages/AdministrativoCargarComprobante.jsx` |
| P4b | AD-12 `features/billing/credit-notes/CreateCreditNotePage.jsx` + AD-13 `refunds/RequestRefundPage.jsx` |
| P4c | AD-14 `authorization/AuthorizationInboxPage.jsx` + `AuthorizationRequestDetailPage.jsx` |
| P4d | AD-15 `dashboard/FinancialDashboardPage.jsx` (cruza con I-09) + AD-16 `monthly-run/MonthlyRunPage.jsx` |
| P5a | AD-17 `discounts/DiscountsPage.jsx` + AD-18 `DiscountDefinitionFormPage.jsx` + AD-19 `DiscountDefinitionDetailPage.jsx` |
| P5b | AD-20 `GrantDiscountPage.jsx` + AD-21 `runs/BillingRunsPage.jsx` |
| P5c | AD-22 `reminders/ReminderSettingsPage.jsx` + AD-23 `reminders/SimulatedMailsPage.jsx` |
| P5d | AL-06 `pages/AlumnoPagoEstado.jsx` + `credit-notes/MyCreditNotesPage.jsx`; AL-07 `pages/AlumnoPagoDetalle.jsx`; AL-08 `AlumnoPagarSeleccion/Transferencia/Online.jsx` (arrancar por el bug de P0 ya hallado) |

Criterio de terminado por sub-paquete: notas creadas, filas del inventario (Épica 27 §4.3/§4.6) pasan a "auditada", ítems volcados en Épica 28 con IDs nuevos (prefijo propuesto FS- para staff, FA- continúa para alumno) y decisiones nuevas en §6. Cuando existan, se escriben las specs de implementación como P1..P3 de arriba.

Hallazgos preliminares ya vistos en L9 (confirmar en la auditoría, no implementar sin ella): `AlumnoPagoEstado.jsx` solo lee `?status=` y `?invoiceId=` del query string sin verificar el pago con el backend (un `status=success` arbitrario muestra "Pago realizado": mostrar el estado real de la cuota); no se verificó la UI.

## Preguntas abiertas (con recomendación)
- **Q1** `oldestOverdueInvoiceId` en el overview: recomendado sí (P1).
- **Q2** DTO propio del alumno para pagos: recomendado no (campos de staff vienen null).
- **Q3** ¿Mora con monto en el resumen? (FA-01 "Decisión: sí/no"). Recomendado: no hasta que se defina el gap `billingStanding`/recargo (memoria: gaps de facturación diferidos).
- **Q4** ¿Se mergean P2/P3 con facturación fuera del MVP? Recomendado sí, ocultos tras el módulo, pero P2/P3 esperan mockup.
- **Q5** Orden: ¿P4/P5 se corren ahora o se difieren hasta reactivar facturación (Épica 27 §7.1, sin respuesta registrada)?

## No verificado
No se corrió Maven, vitest ni la UI. Firmas del backend leídas en `origin/develop` (MeInvoiceController, DTOs, StudentPaymentController); el nombre exacto del subdominio de `billing/usecase/` y los enums de pago deben confirmarse al implementar. El contenido de `InvoiceQueryService.hasDebt` (líneas 145-175) no fue leído.
