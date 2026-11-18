---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada; C5d BLOQUEADO (formato del proveedor sin definir)
---

# Fase 19C-5 — Espejo, importación externa y paso a completo

Plan: [[Plan de implementación - Consola de features]]. Decisiones D-478, D-479, D-486, D-488. Recomendación de Gabriel confirmada: tres modos y paso a `FULL` con corte + saldo de apertura, **nunca** "prender y compensar". Evidencia que la respalda: el motor calcula mora por factura con la regla vigente al vencimiento (D-288), recargo diario (D-330/D-331) y suspensión por cuota impaga al cierre de mes (D-241); prender el motor sobre cuotas históricas sin corte generaría recargos y suspensiones retroactivos sobre deuda que el proveedor externo ya gestionó, y D-165 prohíbe condonarlos después.

## Depende de
19C-3 (modos y puertos) y 19C-1. Cierra la pieza que 19C-3 deja abierta: el estado de cobranza congelado en `MIRROR` (D-488). Queda sin resolver: el adaptador concreto (C5d).

## Modelo de datos externo (solo lectura)
`external_billing_source(id, code, kind, active)`; `external_installment(id, source_id, external_id, student_person_id null, external_student_ref, concept, period_year_month, due_date, amount_minor, currency, status_raw, status, imported_at, batch_id, row_hash)` único `(source_id, external_id)`; `external_payment(id, source_id, external_id, external_installment_ref, student_person_id null, paid_on, amount_minor, currency, method_raw, imported_at, batch_id, row_hash)` único `(source_id, external_id)`; `external_import_batch(id, source_id, mode PREVIEW|APPLIED, started_at, finished_at, actor_kind, created, updated, unchanged, rejected, status)`; `external_import_rejection(batch_id, external_id, code, detail)`. Montos con `Money` (VO compartido, nunca `BigDecimal` suelto). Sin FK hacia `invoice`: nada se mezcla con el motor (D-486).

## Puerto adaptador
```java
public interface ExternalBillingSource {
    SourceCode code();
    ExternalBillingPage fetchInstallmentsSince(ImportCursor cursor);
    ExternalBillingPage fetchPaymentsSince(ImportCursor cursor);
}
```
Devuelve registros crudos normalizados (`ExternalInstallmentRecord`, `ExternalPaymentRecord`) con `externalId`; no escribe. Servicio `ExternalBillingImporter` (planifica → `ImportPlan` → aplica). Idempotencia: el `row_hash` decide `created`/`updated`/`unchanged`; reimportar el mismo lote no cambia nada; un registro que desaparece de la fuente **no se borra** (se marca `missing_since`). Vista previa: `POST /platform/external-billing/previews` calcula el plan sin escribir (guarda el lote `PREVIEW`); `.../applications` aplica solo un `batchId` de preview vigente, rechaza si cambió la fuente. Alumnos sin match quedan en `student_person_id null` y se listan para vinculación manual (`UNMATCHED_STUDENT`).

## Paquetes
**C5a (~90k):** tablas, puerto, importador, preview/aplicación idempotente, `FakeExternalBillingSource` (fixtures para tests y demo), endpoints `/platform/external-billing/*`.
**C5b (~85k):** `GET /me/external-billing` y `GET /students/{id}/external-billing`, vista espejo del alumno y del staff (back + front, mockups M4/M5/M6), leyenda "Datos importados el <fecha>", sin botones de pago.
**C5c (~100k): paso a `FULL`.** `billing_cutover(id, cutoff_date, status, prepared_by, confirmed_by, executed_at)` y `billing_cutover_opening(cutover_id, student_person_id, currency, opening_balance_minor)`. Flujo: (1) el asistente propone `cutoff_date` (Q12) y calcula el saldo de apertura por alumno desde lo importado (cuotas impagas − pagos; sin recargos); (2) vista previa Hoy/Nuevo/Diferencia con totales y alumnos sin match (bloquean); (3) confirmación del director (Q3); (4) en una transacción: asiento de apertura en la cuenta corriente (`CurrentAccountEntry` de origen `OPENING_BALANCE`, tipo nuevo), apertura de `EnrollmentPaymentStanding` con evento `STANDING_OPENED` y fila de historial con motivo `CUTOVER` (mismo mecanismo que `MIGRATED` en V2-09d d10), historial importado marcado inmutable, modo → `FULL`. La emisión mensual arranca desde el mes siguiente al corte; **nada anterior al corte genera recargo, aviso ni suspensión**. Volver a `FULL` después de `OFF`/`MIRROR` exige un corte nuevo (D-479).
**C5d BLOQUEADO:** adaptador concreto del proveedor. Preguntas: Q13 (formato, id estable, moneda, anulaciones, notas de crédito, medio de pago, frecuencia), credenciales y dónde se guardan por instituto, cómo se vinculan alumnos (DNI/email/legajo), si hay sandbox del proveedor, límite de pedidos. No se estima ni se diseña hasta tener un archivo o contrato real.

## Patrón de diseño usado
Port & Adapter (`ExternalBillingSource`, adaptador por proveedor); Anti-Corruption Layer: tablas y modelo propios, nada del proveedor entra al dominio de `Invoice`; Plan/Apply en dos pasos (misma idea de preview + operación de V2-04); Idempotent Receiver por `(source, external_id)`; State Machine `BillingCutoverStatus` (`PREPARED → CONFIRMED → EXECUTED | CANCELLED`).

## Flujos y criterios
- Dado un lote ya importado, cuando se reimporta idéntico, entonces `unchanged = total` y la base no cambia.
- Dado un registro con `external_id` repetido en el mismo lote, entonces se rechaza con `DUPLICATE_EXTERNAL_ID`.
- Dado `MIRROR`, cuando el alumno abre "Pagos", entonces ve cuotas y pagos importados, sin botón de pagar y con la fecha de la última importación.
- Dado un corte al 1/12 con una cuota importada impaga de 80.000,00 de octubre, cuando se ejecuta, entonces la cuenta del alumno queda con apertura de −80.000,00, la inscripción `UP_TO_DATE` con `STANDING_OPENED/CUTOVER`, sin recargo ni suspensión, y la primera cuota emitida es la de diciembre.
- Dado un alumno sin match, entonces el corte no se puede ejecutar hasta vincularlo o excluirlo explícitamente.
- Dado un corte ejecutado, cuando alguien intenta modificar un registro importado, entonces 409 (inmutable).

## Tests
C5a: `reimportingSameBatchChangesNothing`, `previewWritesNothingToImportedTables`, `applyRejectsStalePreview`, `missingRecordIsMarkedNotDeleted`, `unmatchedStudentIsListedNotImported` (propiedad jqwik: importar dos veces == importar una). C5b: `mirrorStudentSeesImportedInstallmentsWithoutPayAction`, `studentCannotSeeAnotherStudentsImportedData` (matriz de ownership). C5c: `cutoverCreatesOpeningBalanceAndStandingOpened`, `nothingBeforeCutoffAccruesLateFeesAfterFull`, `cutoverWithUnmatchedStudentIsRejected`, `cutoverIsAtomicOnFailure`, `secondFullAfterOffRequiresNewCutoff`, escenario temporal (paso del tiempo con el simulador de V2-12): corte 1/12, noche del 15/12 sin recargos sobre octubre, factura de diciembre vencida genera recargo normal.

## Verificación
CI local completo; recorrido completo con `FakeExternalBillingSource`: `OFF → MIRROR → import → preview → corte → FULL → noche simulada`.
