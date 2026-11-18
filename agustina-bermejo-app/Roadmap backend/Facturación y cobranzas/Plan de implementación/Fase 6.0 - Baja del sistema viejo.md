---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.0
estado: para implementar
---

# Fase 6.0 — Baja del sistema viejo

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

Primer paso obligatorio antes de cualquier otra fase de Facturación y
cobranzas: elimina el sistema de Fase 4 (`Invoice`/`Payment`/`PaymentStanding`)
que el dueño del producto confirmó que no se usa y no está bien diseñado, y
deja el terreno limpio (rama base, última migración real) para que `V23` (Fase
6.1 en adelante) cree el modelo nuevo sin colisión de nombres.

**Amplía su alcance (2026-09-03, reconciliación con Épica 8)**: también hay
que revertir/reemplazar el código real ya mergeado de **Épica 8 Fase 1**
([PR #25](https://github.com/Gabriel030/agustina-bermejo-app/pull/25),
implementada sobre el `Invoice` viejo que esta fase elimina) — confirmado
obsoleta frente a esta Fase 6, ver [[Épica 8 - Gestión financiera avanzada
(precios, mora y dashboard del Director)]] para el detalle completo de la
reconciliación.

**Patrón de diseño usado**: ninguno nuevo — esta fase es limpieza de código
(eliminar una feature vieja y confirmada como no usada), no una feature de
dominio. No hay abstracción que introducir para "borrar código".

## Alcance

- Eliminar del código: `entity/Invoice.java`, `entity/Payment.java`,
  `entity/PaymentStanding.java`, `service/InvoiceService.java`,
  `service/PaymentService.java` (el viejo), `controller/InvoiceController.java`,
  `controller/MeInvoiceController.java`, y sus DTOs (`CreateInvoiceRequest`,
  `InvoiceResponse` viejo, `PaymentResponse` viejo, `PaymentStandingResponse`,
  `DebtSummaryResponse`) y tests asociados.
- **No tocar** el resto de [[Spec - Procesos administrativos y financieros]]:
  `GraduationRequest`, `DirectorApprovalRequest`, `TermEnrollmentOverride`,
  constancias en PDF — son features independientes, ya en uso, sin relación con
  facturación.
- No se migra ningún dato: no hay datos reales cargados en uso (confirmado con
  el dueño del producto).
- **Revertir/eliminar del código lo mergeado de Épica 8 Fase 1**:
  `entity/FeeSchedule.java`, `FeeScheduleConcept.java`, `LateFeePolicy.java`,
  `BillingPeriod.java`, `Discount.java`, `DiscountType.java`, `Promotion.java`
  (el de Épica 8 — colisiona en nombre con el `Promotion` nuevo de [[Fase 6.5
  - Promociones]], que tiene diseño distinto y lo reemplaza), `PaymentReceipt.java`,
  `PaymentReceiptStatus.java`; `controller/PaymentReceiptController.java`,
  `PricingController.java`; los `service/`/`repository/`/`dto/`/`exception/`
  asociados (`FeeScheduleService`, `BillingPeriodService`, `LateFeePolicyService`,
  `PaymentReceiptService`, sus repositorios y DTOs); el endpoint agregado a
  `InvoiceController.java` (`POST /students/{id}/invoices/from-fee-schedule`,
  `CreateInvoiceFromFeeScheduleRequest`); el Karate
  (`karate/procesos-administrativos/precios-mora-becas.feature`) y Bruno
  (`qa/bruno/Procesos administrativos y financieros/Caso de uso - Precios,
  mora y becas/`) asociados.
- **Verificar el impacto en Épica 7 Fase 3** (Catálogo/Detalle de
  carrera-curso e inscripción con pago, [PR #26](https://github.com/Gabriel030/agustina-bermejo-app/pull/26)/[PR #28](https://github.com/Gabriel030/agustina-bermejo-app/pull/28),
  ya mergeada e implementada en frontend real): consume `FeeSchedule`/`Invoice`
  viejo para cobrar matrícula/primera cuota al inscribirse — el wizard de
  inscripción con pago tiene que re-cablearse contra el modelo nuevo de Fase 6
  (`PaymentPlanSelection`/`InvoiceFactory`/`PaymentReceipt` nuevo de [[Fase 6.2
  - Pagos y allocations]]) antes de que esta fase se dé por terminada — no es
  opcional, es una feature de frontend ya en producción que se rompería en
  silencio si solo se borra el backend viejo sin re-cablear el caller real.

## Migración `V22__drop_legacy_billing.sql`

Rama base: `develop`, última migración real `V21__billing_certificates_graduation.sql`.

```sql
drop table if exists payment;
drop table if exists invoice;
```

Va separada de `V23` (que crea el modelo nuevo, ver fases siguientes) para que
el DROP quede auditable como su propio paso de migración.

## Re-cableo de `GraduationRequestService.verificarDeuda`

`GraduationRequestService.verificarDeuda` (spec vieja, punto 8 de "Servicios
propuestos") llamaba a `InvoiceService.calcularDeuda(studentId)` — al borrar
`InvoiceService` este método queda roto si no se re-cablea.

Se re-cablea contra el nuevo modelo: **deuda = existe alguna `Invoice`
`PENDING`/`OVERDUE` de cualquiera de los `ProgramEnrollment` del alumno**.
Cambiar la inyección de `InvoiceService` a `InvoiceRepository` (o un método
nuevo `InvoiceQueryService.tieneDeuda(studentId)`) en
`GraduationRequestService`.

> **Dependencia hacia adelante**: este re-cableo requiere que la entidad
> `Invoice` nueva (Fase 6.1) ya exista — en la práctica, esta fase se
> implementa en el mismo cambio que Fase 6.1, no antes por separado, aunque
> conceptualmente son dos pasos distintos (borrar vs. crear).

## Decisiones citadas

Ver [[Spec técnica - Facturación y cobranzas]] para el texto completo:
decisión 1 (baja completa confirmada por el dueño del producto).

## Verificación

- [ ] `V22` corre limpio sobre una base con `V21` aplicada.
- [ ] No queda ninguna referencia en el código a `InvoiceService`,
      `PaymentService` (viejo), `PaymentStanding`, `InvoiceController`,
      `MeInvoiceController` — `grep -r` sobre `backend/src` da cero resultados.
- [ ] `GraduationRequestService.verificarDeuda` compila y tiene test de
      integración contra el nuevo `InvoiceRepository` (se agrega junto con
      Fase 6.1, no acá).
- [ ] No queda ninguna referencia en el código a `FeeSchedule`, `LateFeePolicy`,
      `BillingPeriod` (el de Épica 8), `Discount`, `Promotion` (el de Épica 8),
      `PaymentReceipt` (el de Épica 8) — `grep -r` sobre `backend/src` da cero
      resultados antes de que Fase 6.1/6.2 introduzcan sus propias versiones.
- [ ] El wizard de inscripción con pago de Épica 7 Fase 3 (frontend, ya en
      producción) sigue funcionando de punta a punta contra el modelo nuevo —
      verificado a mano en el navegador, no solo que compile.
