---
proyecto: agustina-bermejo-app
tipo: spec funcional + técnica (varias pantallas)
estado: borrador para revisión de Gabriel (14-nov-2026); NO se activa hasta prender el módulo de facturación
fecha: 2026-11-14
---

# Spec 4 — Pantallas de facturación que hoy son solo API

Parte de [[Specs de implementación (14-nov) - Resumen]].

> **Facturación está APAGADA por decisión** (módulos prendibles solo por el dueño de plataforma). Estas pantallas se construyen detrás del flag del módulo (`@RequiresModule(BILLING)` en el backend; en el front, ocultas del menú si el módulo está OFF) y **no se enciende nada** en producción hasta que se prenda. Esta spec no contradice el [[Registro de decisiones de facturación]]; cada bloque cita las D-xxx que lo gobiernan y cuando el endpoint actual **diverge** de la decisión se marca como "decisión a resolver antes de construir".

## 0. Estado verificado por bloque
| Bloque | Endpoint (develop) | Rol backend | Pantalla hoy |
|---|---|---|---|
| A. Mora y recargos | `POST /late-payment-settings`, `GET /late-payment-settings/current` | POST `DIRECTOR`; GET `ADMINISTRATIVO`/`DIRECTOR` | ninguna (`git grep` vacío) |
| B. Imputación a cuenta corriente | `POST /students/{studentId}/current-account/allocations` | sin `@PreAuthorize` en el controller (solo `@RequiresModule(BILLING, FULL)`): **verificar la regla de acceso real** | ninguna |
| C. Elección de plan de pago | `POST /course-enrollments/{id}/payment-plan`, `POST /program-enrollments/{id}/payment-plan`; opciones: `POST /programs/{id}/payment-plan-options`, `POST /courses/{id}/payment-plan-options` | selección `ADMINISTRATIVO`/`ALUMNO`; alta de opciones `DIRECTOR` | ninguna. **No hay GET de opciones** en el contrato |
| D. Avance del año de facturación | `POST /program-enrollments/{id}/advance-billing-year` (`{templateId}`) | `PRECEPTOR`/`ADMINISTRATIVO` | ninguna |
| E. Facturas ad hoc | `POST /program-enrollments/{id}/invoices/ad-hoc`, `POST /course-enrollments/{id}/invoices/ad-hoc` | `ADMINISTRATIVO` | ninguna |
Ya existe en el front (no se rehace): plantillas y cohortes por carrera (`useCohorts.js`), pago anual (`annual-upfront-*`), bandeja de autorizaciones, notas de crédito, recordatorios, descuentos.

## A. Configuración de mora y recargos
- **Decisiones que lo gobiernan:** D-118 (una política global del instituto), D-061/D-151 (recargo mensual simple sobre la lista, con tope), D-111 y D-059 (vigencia hoy o futura, nunca retroactiva), D-147 (suspensión por mora; sin baja directa), D-114/D-116 (**el administrativo propone, el director aprueba, vía `AuthorizationRequest`; una propuesta abierta por tema**).
- **Divergencia a resolver:** `POST /late-payment-settings` lo crea el Director directo y su cuerpo tiene `suspensionAfterDays`, `suspensionAfterInvoiceCount`, `gracePeriodDays`, `dailyLateFeeRatePercent` (recargo **diario**), mientras D-061 dice recargo **mensual** con tope y D-114 exige circuito de autorización. Esto sugiere que el endpoint es del modelo viejo. **No construir esta pantalla sobre él hasta que Gabriel confirme** si se migra al circuito `/authorization-requests` + `billing-configuration` (como los recordatorios). Pregunta 1.
- **Flujo (cuando se resuelva):** Facturación > Configuración > Mora. Paso 1: valores vigentes (gracia, recargo, suspensión, tope) y versión futura si existe. Paso 2: tabla Hoy / Nuevo / Diferencia, fecha de vigencia (`MonthPicker`/fecha ≥ hoy), motivo; enviar a aprobación. Reuso: patrón de `ReminderSettingsPage` (2 pasos con `Stepper`, `ReminderConfirmStep`, historial `VersionHistory`).
- **Pruebas:** vigencia pasada rechazada (`RETROACTIVE_EFFECTIVE_DATE`); % fuera de 0-100; segunda propuesta abierta rechazada; Director aprueba y la versión queda programada.

## B. Imputación de pagos a la cuenta corriente
- **Decisiones:** D-089/D-128/D-140 (siempre a la más vencida, documento completo, factura antes que su nota de débito), D-136/D-139 (no hay pago parcial: lo que no alcanza queda a favor), D-144/D-145 (cuenta por persona y moneda), D-146, D-200 (saldo total arriba).
- **Qué hace el endpoint:** aplica el crédito acumulado del alumno a facturas impagas; responde `{allocations: [{allocationId, invoiceId, amount, allocatedOn, effectiveDate}]}`. No recibe cuerpo.
- **Pantalla:** acción "Imputar saldo a favor" en la cuenta corriente del alumno del staff (`StudentPaymentsCard`/Financiero del legajo), visible solo si hay saldo a favor y facturas impagas; resultado en una tabla de imputaciones con enlace a cada factura. Sin elegir facturas (D-089: el sistema decide). Reuso: `StatusPill`, `Table`, `AmountBreakdown`, `toast`.
- **Decisión abierta 2:** ¿se imputa automáticamente al recibir el pago (y este botón es solo de contingencia) o es acción manual? Verificar en el backend antes de diseñar; la respuesta cambia si es botón o un aviso.
- **Pruebas:** saldo a favor suficiente para 2 facturas -> orden más vencida primero; saldo insuficiente -> no imputa en parte; sin deuda -> lista vacía con mensaje.

## C. Elección de plan de pago
- **Decisiones:** D-040 (cada año se vuelve a elegir; si no, mensual), D-130/D-158 (beca vigente excluye el plan anual), D-152 (con deuda vencida no se puede pedir pago anual), D-156 (fecha límite configurable).
- **Divergencia:** el producto ya tiene el flujo "pago anual" con pantallas y endpoints (`/annual-upfront-*`, `/me/.../annual-upfront-requests`). `payment-plan` + `payment-plan-options` (cadencia `ANNUAL_UPFRONT|MONTHLY`, `scopeMonths`, ventana, descuento) parece un **modelo paralelo** sin GET para listar opciones. Pregunta 3: ¿se descarta o se unifica? Recomendación: **no construir pantalla** hasta aclararlo, para no duplicar el pago anual ya implementado; documentar el endpoint como candidato a retiro en la Deuda técnica.

## D. Avance del año de facturación
- **Decisiones:** D-003/D-007 (se factura contra el año lectivo vigente de la carrera, no la cohorte), D-006 (año sin configurar = no se emite + alerta), D-040.
- **Qué hace:** pasa la inscripción a una plantilla (`templateId`) de año lectivo siguiente. Responde `ProgramEnrollmentResponse`.
- **Pantalla:** acción en el legajo > Financiero de la inscripción: "Pasar al año lectivo AAAA" con selector de plantilla (de `GET /programs/{id}/year-billing-templates`, ya consumido por `useCohorts`), confirmación Hoy / Nuevo. Visible solo si hay una plantilla posterior. Roles `PRECEPTOR`/`ADMINISTRATIVO`.
- **Pregunta 4:** ¿esto debería ser automático al reinscribirse (D-040) y la acción manual solo corrección? No verificado en código.

## E. Facturas ad hoc
- **Decisiones:** D-075 (líneas positivas), D-091/D-127 (correcciones por nota de crédito, nunca edición), D-165 (sin condonación), D-099 (2 decimales, HALF_UP), D-152 (con deuda vencida no se emite derecho de examen).
- **Contrato:** `{feeType, description, amount: Money, dueDate, subjectId, examBoardRegistrationId}`; `feeType` incluye `MONTHLY_INSTALLMENT` y `LATE_FEE`, que no deberían poder cargarse a mano (ver D-060/D-061: el recargo lo emite el motor). El backend tiene `InvoiceIssuingReasonMatchesFeeTypePolicy`: leerla antes de limitar la lista en el front.
- **Pantalla:** "Emitir cargo" en el legajo del alumno (Administrativo): tipo de cargo (solo los permitidos), concepto, importe (`Input` Money sin `font-mono`), vencimiento >= hoy, materia/inscripción a mesa si el tipo lo exige; paso 2 resumen y confirmación; luego enlace a la factura. Reuso: `CreateCreditNotePage` como patrón de 2 pasos, `InvoiceSummary`.
- **Pruebas:** importe 0 o negativo rechazado; vencimiento pasado rechazado; tipos no permitidos ausentes; el cargo aparece en cuenta corriente como débito.

## Permisos y modo espejo
Todas las rutas detrás del módulo BILLING (`@RequiresModule`); B exige modo `FULL`. En modo apagado, 404/redirección y el menú no las lista. Textos en castellano, enums traducidos.

## Decisiones abiertas (resumen)
1. Mora: ¿se mantiene `/late-payment-settings` o se migra al circuito de autorización (D-114)? Recomendación: migrar; no construir sobre el viejo.
2. Imputación: ¿automática o manual? Recomendación: verificar; si es automática, solo mostrar historial.
3. Plan de pago: ¿modelo paralelo al pago anual? Recomendación: no construir; marcar para retiro.
4. Avance de año: ¿automático en reinscripción? Recomendación: acción manual solo para corrección.

## Esfuerzo y prioridad
A: M (+ backend S si se migra). B: S. C: no construir (0) hasta decidir. D: S. E: M. **Prioridad baja/diferida** a todo el bloque por estar el módulo apagado; si Gabriel prende facturación, orden sugerido: E (cobrar cargos sueltos), B, A, D. Paso previo común: mockup Artifact + `ux-advisor` + aprobación de Gabriel por bloque.
