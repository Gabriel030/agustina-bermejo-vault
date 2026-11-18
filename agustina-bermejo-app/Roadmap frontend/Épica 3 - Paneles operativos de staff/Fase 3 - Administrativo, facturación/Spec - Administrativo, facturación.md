---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar — reescrita 2026-09-10 contra el modelo billing/ actual
rama base: develop
---

# Spec — Administrativo, facturación

Pantalla de gestión financiera del Administrativo. Dos responsabilidades: (1) ver
y registrar pagos sobre las inscripciones de los alumnos, y (2) revisar los
comprobantes de pago subidos por los propios alumnos vía autoservicio (Épica 8
Fase 3). Ambas se resuelven en la misma pantalla — dos tabs.

> ⚠️ **Spec anterior estaba OBSOLETA** — referenciaba `POST /students/{id}/invoices`
> y `GET /students/{id}/payment-standing` del modelo viejo. Esos endpoints no
> existen. Todo el dominio de facturación vive ahora en `billing/` (PR #35–46).

## Contexto verificado (2026-09-10)

### Endpoints disponibles para ADMINISTRATIVO

**Facturas por inscripción**
- `GET /course-enrollments/{id}/invoices` — `EnrollmentBillingStatusResponse` con `billingStanding` + lista de `InvoiceResponse`. Devuelve el estado de pago de la inscripción y todas sus facturas.
- `GET /program-enrollments/{id}/invoices` — ídem para carrera.
- `GET /invoices/{id}/price-breakdown` — desglose detallado: monto base, adjustments aplicados, monto final. Accesible por ADMINISTRATIVO y DIRECTOR.

**Registrar pago** (Administrativo carga el pago a mano, sin comprobante de self-service)
- `POST /payments` — body: `{ allocations: [{invoiceId, amount}], method, notes, externalReference }`. Un solo pago puede cubrir parcialmente varias facturas (allocations). Accesible por ADMINISTRATIVO y ALUMNO.

**Comprobantes subidos por el Alumno**
- `GET /payment-receipts` — lista todos los `PaymentReceipt` en estado `PENDING_REVIEW`. Accesible por ADMINISTRATIVO y DIRECTOR.
- `POST /payment-receipts/{id}/approve` — aprueba el comprobante y crea el `Payment` correspondiente en la misma transacción.
- `POST /payment-receipts/{id}/reject` — body: `{ rejectionReason }` (obligatorio). Marca el receipt como `REJECTED`, devuelve la razón al Alumno vía su panel.

**Solo lectura (contexto)**
- `GET /collections-policy/current` — política de mora vigente (recargos, días de gracia). Solo lectura para ADMINISTRATIVO; el DIRECTOR la configura.

### Lo que ADMINISTRATIVO NO puede hacer (solo DIRECTOR)
- `POST /invoices/{id}/adjustments` — descuentos, becas, condonaciones de deuda.
- `POST /collections-policy` — crear/actualizar política de mora.
- `POST /program-enrollments/{id}/scholarships`, `POST /course-enrollments/{id}/scholarships` — becas.

### Modelo de datos clave

`InvoiceResponse` expone: `id`, `feeType` (`MATRICULA | CUOTA_MENSUAL | AD_HOC | ...`),
`period` (ej. `"2026-04"`), `dueDate`, `baseAmount`, `amountDue`, `remainingBalance`,
`status` (`PENDING | PARTIALLY_PAID | PAID | OVERDUE | CANCELLED`),
`adjustments` (lista de descuentos/recargos aplicados), `studentId`, `studentDni`,
`productRef` (`{type: "PROGRAM"|"COURSE", productId, enrollmentId}`).

`PaymentReceiptResponse` expone: `id`, `invoiceId`, `filePath`, `status`
(`PENDING_REVIEW | APPROVED | REJECTED`), `uploadedAt`.

`EnrollmentBillingStatusResponse` expone: `billingStanding` (estado global de la
inscripción: `CURRENT | OVERDUE | SUSPENDED | WITHDRAWN`), `billingStandingUpdatedAt`,
lista de `InvoiceResponse`.

### Las facturas NO se crean manualmente
El Administrativo no puede crear facturas — son generadas automáticamente por el
motor de facturación (`@Scheduled`) en base a `FeeSchedule`, `ProgramCohort` y
`BillingPeriod` (PR #27). El Administrativo solo ve, registra pagos, y revisa comprobantes.
Los conceptos ad-hoc (Fase 6.7) sí se pueden crear, pero eso es rol DIRECTOR.

---

## Pantalla

La pantalla tiene **dos tabs** bajo un mismo layout de Administrativo:

### Tab 1 — Facturación

**Flujo: buscar un alumno → ver sus inscripciones → gestionar sus facturas**

1. Buscador de alumno por nombre, DNI o número de legajo. Devuelve una lista de
   resultados (nombre + DNI). El Administrativo selecciona uno.

2. Al seleccionar el alumno, se cargan sus inscripciones activas:
   - Inscripciones a carrera (`ProgramEnrollment`) con `billingStanding` y nombre
     de la carrera.
   - Inscripciones a curso (`CourseEnrollment`) con `billingStanding` y nombre del
     curso.
   - El `billingStanding` se muestra como badge con semántica de color:
     `CURRENT` → verde, `OVERDUE` → amarillo, `SUSPENDED` → rojo,
     `WITHDRAWN` → gris.

3. Al seleccionar una inscripción, se muestra la grilla de facturas
   (`EnrollmentBillingStatusResponse.invoices`) con columnas:
   - Período (`period`).
   - Tipo (`feeType` traducido: `MATRICULA` → "Matrícula", `CUOTA_MENSUAL` →
     "Cuota mensual", etc.).
   - Vencimiento (`dueDate`).
   - Monto base / Monto final (con adjustments).
   - Saldo pendiente (`remainingBalance`).
   - Estado (`status` traducido): `PENDING` → "Pendiente", `PARTIALLY_PAID` →
     "Pago parcial", `PAID` → "Pagada", `OVERDUE` → "Vencida",
     `CANCELLED` → "Cancelada".
   - Acción: botón **"Registrar pago"** (solo si el estado NO es `PAID` ni
     `CANCELLED`).

4. **"Registrar pago"** abre un modal con:
   - Monto a aplicar (pre-completo con `remainingBalance`).
   - Método de pago: `TRANSFER` / `CASH` / `CARD` / `CHECK` (los que exponga el
     enum `PaymentMethod` del backend).
   - Referencia externa (número de operación, CBU origen — texto libre, opcional).
   - Notas (texto libre, opcional).
   - Al confirmar: `POST /payments` con `allocations: [{invoiceId, amount}]`.
   - Si el monto ingresado es menor que `remainingBalance` → `PARTIALLY_PAID`;
     si cubre el total → `PAID`. El frontend no calcula esto — lo refleja del
     estado que devuelve el endpoint después del POST.

5. **Desglose de factura** (opcional, expandible inline o modal secundario):
   - `GET /invoices/{id}/price-breakdown` — muestra monto base, cada adjustment
     aplicado (descuento, beca, recargo por mora), y monto final. Útil cuando
     el alumno pregunta "¿por qué me cobran X?".

6. **Cancelar una factura `PAID`**: el botón "Cancelar" está deshabilitado con
   tooltip "No se puede cancelar una factura ya pagada" — el backend también
   rechaza la operación (doble guarda), pero el frontend no debe dejar que el
   usuario la dispare.

---

### Tab 2 — Comprobantes pendientes

**Bandeja de revisión de comprobantes subidos por Alumnos vía autoservicio**

1. Lista de todos los `PaymentReceipt` en estado `PENDING_REVIEW` —
   `GET /payment-receipts`. Columnas:
   - Alumno (nombre + DNI — obtenible desde la invoice asociada: `invoiceId` →
     `InvoiceResponse.studentDni`, el nombre requiere un fetch del alumno o que
     el backend lo incluya en `PaymentReceiptResponse` — **ver nota de gap abajo**).
   - Factura asociada (`invoiceId`, período, carrera/curso).
   - Fecha de subida (`uploadedAt`).
   - Acciones: **"Aprobar"** / **"Rechazar"**.

2. **"Aprobar"**: confirmación simple → `POST /payment-receipts/{id}/approve`.
   La factura pasa a `PAID` (o `PARTIALLY_PAID` si el monto declarado no cubría
   el total). El Alumno lo ve en su panel.

3. **"Rechazar"**: modal con campo "Motivo del rechazo" (texto libre, obligatorio)
   → `POST /payment-receipts/{id}/reject`. El `rejectionReason` queda en el
   `PaymentReceipt` y es visible para el Alumno. El Alumno puede reintentar
   subiendo un comprobante nuevo.

4. Cuando la bandeja está vacía: estado vacío explícito — "Sin comprobantes
   pendientes de revisión".

> **Gap de backend identificado**: `PaymentReceiptResponse` hoy solo expone `id`,
> `invoiceId`, `filePath`, `status`, `uploadedAt` — no incluye datos del alumno
> (nombre, DNI) ni de la factura (período, carrera/curso). El Administrativo
> necesita ese contexto para saber de quién es el comprobante sin tener que
> buscar la factura por separado. **Opciones**:
> (a) enriquecer `PaymentReceiptResponse` con los datos del alumno y de la factura
> directamente (cambio en el backend, el más limpio); o
> (b) el frontend hace un fetch adicional por cada receipt para obtener la
> `InvoiceResponse` correspondiente (más requests, menos recomendable).
> **Decisión al implementar** — si se elige (a), es un cambio chico en
> `PaymentReceiptResponse.from()` y en `PaymentReceiptController.listarPendientes()`.

---

## Criterios de aceptación

- Dado un alumno con una factura `OVERDUE`, cuando el Administrativo la busca y
  registra un pago por el monto completo, entonces la factura pasa a `PAID` y el
  `billingStanding` de la inscripción refleja el nuevo estado.
- Dado un pago parcial (monto < `remainingBalance`), cuando se registra, entonces
  la factura pasa a `PARTIALLY_PAID` — no a `PAID`.
- Dado que el Administrativo intenta registrar un pago sobre una factura `PAID`,
  el botón "Registrar pago" no existe (no se renderiza para facturas pagadas).
- Dado un comprobante `PENDING_REVIEW`, cuando el Administrativo lo aprueba,
  entonces desaparece de la bandeja y la factura asociada queda pagada.
- Dado un rechazo con motivo, cuando el Alumno entra a su panel de pagos (Épica 8
  Fase 3), entonces ve el motivo del rechazo y puede subir un comprobante nuevo.
- Dado que la bandeja de comprobantes está vacía, el Administrativo ve un estado
  vacío explícito — no una lista en blanco sin explicación.

---

## Verificación (cuando se implemente)

- Registrar un pago parcial sobre una factura → `PARTIALLY_PAID`; registrar el
  resto → `PAID`; `billingStanding` refleja el cambio.
- Registrar un pago sobre una factura `OVERDUE` → factura pasa a `PAID`; el
  recargo por mora (si aplica) ya está reflejado en `amountDue` (calculado por
  el motor, no por el frontend).
- Intentar cancelar una factura `PAID` → botón no visible; si se dispara igual
  via DevTools → backend devuelve 409, frontend muestra error sin romper el estado.
- Aprobar un comprobante → la factura del alumno pasa a `PAID`; el alumno lo ve
  en su panel.
- Rechazar con motivo → el comprobante queda en `REJECTED` con `rejectionReason`;
  el alumno puede subir uno nuevo; el Administrativo ve el mismo `invoiceId` volver
  a aparecer cuando el alumno suba el nuevo.
