---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: propuesta — pendiente de aprobación de Gabriel (mockup + respuestas a preguntas abiertas)
rama base: develop
depende de: PR #145 (pantallas de facturación, Épica 18.4)
mockup: scratchpad/mockup-facturacion-admin.html
---

# Spec — Correcciones de UI en facturación (administrativo y director)

Análisis hecho sobre la rama del PR #145 (todavía sin mergear). Revisado por `ux-advisor`; los hallazgos aplicados están marcados. Solo diseño: no hay código implementado.

## Punto 1 — Métricas con montos que se salen de la tarjeta

**Problema.** En Resumen financiero del director, los montos ("$ 1.743.500,00") se salen del div de la tarjeta.

**Causa.**
- `DirectorFinanciero.jsx:33` — grilla `grid-cols-2 sm:grid-cols-3 lg:grid-cols-6`: con 6 columnas cada tarjeta tiene ~110-150px útiles.
- `DirectorFinanciero.jsx:47-56` — monto en `text-2xl font-heading bold` (~200px); `Intl.NumberFormat('es-AR')` (`lib/utils.js:17`) usa espacio no separable, así que no hace wrap.
- `Stagger.jsx:12` envuelve cada hijo en un `<div>` que es el verdadero ítem de la grilla (`min-width:auto`): un `min-w-0` solo en `StatCard` no alcanza.
- Es el único lugar donde `StatCard` muestra montos (verificado con grep; las demás pantallas muestran conteos).
- Con más de una moneda el `flatMap` (`:43`) genera 2 + 4·N tarjetas (10 con ARS y USD), con el sufijo "(ARS)" repetido en cada label.

**Propuesta.**
- Dos grupos: conteos (Alumnos en deuda / al día) y montos (4 tarjetas) en grillas `repeat(auto-fit, minmax(15rem,1fr))` (conteos `minmax(10rem,1fr)`).
- `<Stagger className="min-w-0">`, `min-w-0` en la tarjeta, `tabular-nums`, `overflow-hidden` en el valor (nowrap solo con overflow-hidden).
- Multimoneda: una fila de montos por moneda con un encabezado chico ("ARS") en lugar del sufijo en cada label (opción B del advisor; alternativa: tabs de moneda).
- Decimales ",00" en tamaño menor: descartado por ahora (patrón de un solo uso).
- Aprovechar el PR: `PageContainer title` en vez del `h1` a mano (`:120-123`, que duplica el espaciado).

**Componentes.** `StatCard`, `Stagger`, `GlassCard`, `PageContainer`.

**Backend.** Ninguno.

## Punto 2 — Tabs "Facturación" / "Comprobantes" gigantes

**Causa.** `AdministrativoFacturacion.jsx:640-646`: `TabsList variant="segmented" className="w-full"` + `TabsTrigger className="flex-1"`. `ui/tabs.jsx` ya nace `w-fit`; Catálogo, Mis carreras, Asistencia, Mesa de examen y Gestión académica usan la versión compacta. La pantalla además no tiene título.

**Propuesta.**
- Quitar `w-full` y `flex-1`.
- `PageContainer title="Facturación"` (coincide con el ítem del sidebar).
- Tabs: "Estado de cuenta" y "Comprobantes · N" (N = pendientes de revisión, texto plano, oculto si es 0; sin pill para no ensuciar el trigger activo blanco sobre gradiente). Nombre a confirmar (ver preguntas).
- Estado de la tab en `?tab=` con `useSearchParams` (como `AdministrativoSubjects.jsx:396-409`): prerrequisito del link "Revisar en Comprobantes" del punto 4.
- Corregir `docs/context/frontend.md` (dice `variant="line"` obligatorio; el código usa `segmented` en ~15 pantallas). Incluir en el mismo PR.

## Punto 3 — Columna FECHA DE PAGO y formatos de fecha

**Causa.** `AdministrativoFacturacion.jsx:332-339` define las columnas; `:347` usa `formatPeriod` ("mar 2026") y `:348` `formatFecha` (dd/MM/yyyy). El backend ya manda `paymentDate` y `paymentMethod` en `InvoiceResponse` (`InvoiceResponse.java`, fecha del último pago), usados en `AlumnoPagoDetalle.jsx:116,171`; el administrativo no los muestra. Hay `formatPeriod`/`formatFecha`/`FEE_TYPE_LABELS` duplicados entre `AdministrativoFacturacion.jsx` y `AlumnoPagoDetalle.jsx` (`lib/billing.js:23-41` ya tiene `formatPeriod` e `invoiceConcept`).

**Criterio de fechas.** Todas las fechas de día en `dd/MM/yyyy`; el período mensual deja de ser columna y pasa al concepto ("Cuota mensual · mar 2026", `invoiceConcept`). Así hay un único formato de fecha en la tabla y el período sigue visible.

**Columnas nuevas:** Concepto (con período) / Vencimiento / Fecha de pago / Importe + saldo / Estado / chevron.
- Fecha de pago: fecha del último pago confirmado; sin pagos `—` (`text-ink-faint`, no `text-border`); en pago parcial, fecha del último pago y debajo "2 pagos" (no repetir "parcial": ya lo dice Estado).
- Hallazgo crítico del advisor: hoy solo se muestra SALDO, así que toda cuota pagada dice "$ 0,00" y el administrativo ve menos que el alumno (`AlumnoPagoDetalle.jsx:173` muestra `amountDue`). Se muestra importe (principal) y saldo (secundario, solo si > 0), en una celda.
- Agregar estado "En revisión" (cuota con comprobante pendiente) al `INVOICE_STATUS_CONFIG` del admin (el alumno ya lo tiene).
- Unificar en `lib/billing` los diccionarios y formatters duplicados (ojo: SUSPENDED es `danger` en `AdministrativoFacturacion.jsx:57` y `warning` en `AlumnoPagos.jsx:15`).

**Backend.** Solo front para la columna (usa `paymentDate`, `amountDue`, `remainingBalance`). Para el "2 pagos" se necesita `payments[]` (punto 4).

## Punto 4 — Detalle de pago y comprobante al presionar una cuota

### Qué existe hoy (verificado en el código)

| Dato | Estado |
|---|---|
| Subida de comprobante por el alumno | Existe: `POST /me/invoices/{id}/payment-receipts` (`MeInvoiceController`), `UploadPaymentReceiptService`, archivo en `FileStorageService` (carpeta `comprobantes`) |
| Entidad `PaymentReceipt` | `invoice`, `filePath`, `uploadedAt`, `status`, `rejectionReason`, `reviewedBy`, `reviewedAt`, `uploadedBy` |
| Ver el archivo | `GET /payment-receipts/{id}/file` (ADMINISTRATIVO, DIRECTOR); el front ya tiene `openReceiptFile` |
| Listado de comprobantes | `GET /payment-receipts` solo trae los PENDING_REVIEW (bandeja); no hay forma de pedir los de una cuota |
| `Payment` | `method` (CASH, TRANSFER, CARD, MERCADO_PAGO, CREDIT_BALANCE), `externalReference`, `cardInstallments`, `notes`, `registeredBy`, `paidAt`, `status`, allocations por cuota. NO existe tipo de tarjeta (crédito/débito) |
| `PaymentResponse` | Expone método, cuotas, registeredByName, allocations; NO expone `externalReference` ni `notes` |
| `InvoiceResponse` | Solo `paymentDate` y `paymentMethod` del último pago; sin lista de pagos ni comprobantes |
| Vínculo comprobante a pago | No existe. `ApprovePaymentReceiptService` registra un pago TRANSFER sin referencia y sin guardar el id del comprobante |
| Front de registro | El modal (`AdministrativoFacturacion.jsx:136,245`) captura referencia y nota pero nunca `cardInstallments` |
| `GET /payments` | No existe |

Conclusión: el punto 4 requiere backend. "Cacheado" se resuelve embebiendo los datos en el overview: queda en el caché de React Query (`['students', id, 'billing-overview']`, ya invalidado al registrar/aprobar) y al desplegar no hay request. El archivo se baja recién al tocar "Ver comprobante".

### Propuesta de UI (ver mockup)

- Fila expandible con `colSpan` (patrón `FilaAviso.jsx`, con `aria-expanded` y botón enfocable, que ese componente no tiene): `<button aria-expanded aria-controls aria-label="Ver pagos de Cuota mensual mar 2026">` en la última celda; `<tr id>` de detalle. Se pueden abrir varias a la vez (estado en un `Set`).
- Solo son expandibles las cuotas con pagos o comprobantes (sin chevron ni hover en el resto).
- Por cada pago (más reciente primero), bloque `rounded-xl border`: línea 1 = monto aplicado · método · fecha y hora · estado; línea 2 (faint) = referencia (con botón copiar + toast sonner), registrado por / "Aprobado por X el dd/MM". Nota solo si existe. "Aplicado a esta cuota $X de un pago de $Y" solo si el pago cubrió varias cuotas.
- Comprobante: asociado al pago que originó (ícono, archivo, fecha de subida, `StatusPill`, "Ver comprobante"). Si está pendiente de revisión: aviso `warning` arriba con link `?tab=comprobantes`. Si fue rechazado: motivo.
- Desglose del importe (`AmountBreakdown`, hoy solo lo ve el alumno) en el detalle: sin backend.
- Cuota ANULADA: mostrar quién y por qué (`cancelledByName`, `cancelledReason`, `cancelledAt` ya vienen).
- Mobile (<md): card por fila; tocar despliega los pagos apilados.
- Si el alumno tiene una sola inscripción, abrirla automáticamente. Eliminar el banner `successMsg` (`:300,324`), ya hay toasts.

### Cambios de backend y contrato propuesto

El overview del administrativo (`GET /students/{id}/billing-overview`, `StudentController.java:113`) pasa a devolver cuotas con `payments` y `receipts`. Para no inflar `InvoiceResponse` (lo consumen también las pantallas del alumno), se crea `AdminInvoiceResponse` (`InvoiceResponse` + dos campos) solo para este endpoint.

```json
{
  "id": 301, "feeType": "RECURRING_FEE", "period": "2026-05", "dueDate": "2026-05-10",
  "amountDue": {"amount": "52000.00", "currency": "ARS"},
  "remainingBalance": {"amount": "20000.00", "currency": "ARS"},
  "status": "PARTIALLY_PAID",
  "paymentDate": "2026-05-20T09:05:00",
  "payments": [
    {
      "paymentId": 812, "status": "CONFIRMED",
      "method": "CARD", "cardType": "CREDIT", "cardInstallments": 3,
      "amountApplied": {"amount": "12000.00", "currency": "ARS"},
      "paymentTotal": {"amount": "30000.00", "currency": "ARS"},
      "paidAt": "2026-05-20T09:05:00",
      "externalReference": "LOTE 4412-0087", "notes": null,
      "registeredByName": "Ana Ruiz",
      "receiptId": 55
    }
  ],
  "receipts": [
    {
      "id": 55, "status": "APPROVED", "fileName": "comprobante-abril.pdf",
      "uploadedAt": "2026-04-11T16:20:00", "uploadedByName": "Lucía Pérez",
      "reviewedByName": "Laura Gómez", "reviewedAt": "2026-04-12T09:00:00",
      "rejectionReason": null
    }
  ]
}
```

Cambios concretos:
1. `AdminInvoiceResponse` con `payments[]` (por allocation de la cuota, solo pagos CONFIRMED, más reciente primero; `paymentTotal` = `payment.amount`) y `receipts[]` (todos los estados). Sin `filePath` (dato interno); el archivo se abre por `GET /payment-receipts/{id}/file` existente.
2. Evitar N+1: consultas con fetch join de `allocations -> payment -> registeredBy` y de receipts (`findByCourseEnrollmentIdOrderByPeriod`/`ByProgram`) o `@EntityGraph`/`@BatchSize`. Medir con un alumno de 24 cuotas.
3. Vínculo comprobante a pago: columna nueva `payment_receipt.payment_id` (FK nullable a `payment`), seteada en `ApprovePaymentReceiptService.approve` con el pago devuelto por `registerPaymentUseCase.register`. Migración `V82__payment_receipt_payment_link.sql` (usar el próximo número libre al momento de mergear; ya hubo colisión V59/V60). Backfill best-effort de aprobados históricos (misma cuota, método TRANSFER, `registered_by = reviewed_by`, pago más cercano a `reviewed_at`); sin backfill, el comprobante aparece igual en `receipts[]` pero sin asociarse a un pago.
4. Opcional según pregunta 1: `payment.card_type varchar(10)` nullable (CREDIT/DEBIT) con enum `CardType`; migración en el mismo script. `RegisterPaymentRequest` suma `cardType` (obligatorio si `method=CARD`, desde ahora; los históricos quedan null y se muestran como "Tarjeta"). `cardInstallments` solo válido con CREDIT (>= 1).
5. Front del modal de registro: si método = Tarjeta, mostrar tipo (crédito/débito) y cuotas.
6. `PaymentResponse` suma `externalReference` y `notes` (hoy se guardan pero no salen).
7. Verificar que `paidAt` sea la fecha real del pago y no solo la de carga, antes de mostrar HH:mm (hoy se setea en el registro: `RegisterPaymentService`, `Payment.paidAt`); si no, mostrar solo fecha o permitir ingresarla.

Alternativa descartada (por ahora): `GET /invoices/{id}/payments` al expandir (más liviano en payload pero agrega estados de carga/error y no está "cacheado" desde el inicio). Se reevalúa si el overview resulta pesado.

## Criterios de aceptación (Dado / Cuando / Entonces)

1. Dado el resumen financiero con deuda total de $ 1.743.500,00, cuando lo veo en 1024, 1280 y 375px de ancho, entonces ningún monto sobresale de su tarjeta y no aparece scroll horizontal.
2. Dado que hay ARS y USD, cuando abro el resumen, entonces veo una fila de montos por moneda con su encabezado y labels sin sufijo.
3. Dado que entro a Facturación, cuando se renderiza, entonces veo el título "Facturación" y dos tabs compactas alineadas a la izquierda, con la activa resaltada.
4. Dado que hay 3 comprobantes por revisar, entonces la tab dice "Comprobantes · 3"; con 0 no muestra número.
5. Dado `?tab=comprobantes` en la URL, cuando recargo, entonces se abre esa tab; al volver con "atrás" vuelvo a la anterior.
6. Dado que expando una inscripción, entonces la tabla muestra Concepto (con período), Vencimiento, Fecha de pago, Importe/saldo, Estado; todas las fechas son dd/MM/yyyy.
7. Dado una cuota pagada el 12/03/2026, entonces Fecha de pago muestra 12/03/2026 y el importe pagado (no $ 0,00).
8. Dado una cuota con 2 pagos parciales, entonces Fecha de pago muestra la del último y debajo "2 pagos".
9. Dado una cuota sin pagos ni comprobantes, entonces no tiene chevron ni hover ni es expandible.
10. Dado una cuota con pagos, cuando la presiono (clic o teclado), entonces se despliega el detalle con un bloque por pago (más reciente primero) con monto, método, fecha y hora, referencia, nota y quién lo registró; `aria-expanded` pasa a true.
11. Dado un pago con tarjeta de crédito en 3 cuotas, entonces el método dice "Tarjeta de crédito · 3 cuotas"; con CARD histórico sin tipo, dice "Tarjeta".
12. Dado un pago originado en un comprobante aprobado, cuando toco "Ver comprobante", entonces se abre el archivo en otra pestaña sin colapsar la fila; si falla, toast de error.
13. Dado un comprobante pendiente, entonces el detalle muestra el aviso con link a `?tab=comprobantes`; con comprobante rechazado muestra el motivo.
14. Dado un pago que cubrió dos cuotas, entonces el detalle de cada una muestra "Aplicado a esta cuota $X de un pago de $Y".
15. Dado que registro un pago o apruebo un comprobante, entonces el overview se invalida y el detalle refleja el pago nuevo sin recargar.
16. Dado 375px de ancho, entonces la tabla pasa a card por fila y el detalle se apila.
17. Dado modo claro y oscuro, entonces todos los colores salen de tokens y se leen bien en ambos.

## Tests

- Backend: test de `AdminInvoiceResponse` (con 0, 1 y 2 pagos, pago multi-cuota, pago REJECTED excluido, comprobantes en cada estado); test del endpoint `billing-overview` (roles ADMINISTRATIVO y DIRECTOR, 403 para otros, sin `filePath`); `ApprovePaymentReceiptService` setea `payment_id`; `RegisterPaymentRequest` valida `cardType`/`cardInstallments`; test de migración con Flyway sobre datos existentes; test de cantidad de queries (sin N+1).
- Frontend (Vitest + Testing Library): tabs con `getByRole('tab')`, `?tab=`; contador oculto en 0; columnas y formato de fechas; fila expandible por clic y teclado (`aria-expanded`); cuota sin pagos no expandible; método y cuotas de tarjeta; "Ver comprobante" invoca `apiFetchBlob` y no colapsa; aviso de pendiente; `KpiCards` con montos largos (los tests de jsdom no miden layout: el overflow se verifica a mano a 1024/1280/375px, claro y oscuro, en el navegador).
- Actualizar `AlumnoPagoDetalle.test.jsx` si se unifican los helpers de `lib/billing`.

## Decisiones de Gabriel (3 de octubre de 2026)

- **Tarjeta:** crédito con cuotas, débito en un solo pago. Lo ofrece y lo informa la pasarela, no el sistema: el tipo de tarjeta y las cuotas se toman de lo que devuelve la pasarela (en Mercado Pago, `payment_type_id` `credit_card`/`debit_card` e `installments`). En el registro manual del administrativo no se agrega selector de cuotas.
- **Fecha de pago:** se muestra la fecha en que se registra el pago (`paidAt`), en la fila de la cuota pagada. No se agrega campo para cargar una fecha distinta. Vale igual para el administrativo y para el alumno.
- **Alumno:** se aplica lo mismo en `AlumnoPagoDetalle`, en el mismo PR, para que las dos vistas no diverjan.
- **Nombre de la tab:** "Estado de cuenta".
- **Vínculo comprobante–pago:** no hay producción, solo datos de test, así que la migración agrega `payment_receipt.payment_id` **sin backfill**.
- **Cuándo:** se implementa después de la Fase 1 de la Épica 18 (toca las mismas pantallas que 18.4, ya mergeada).

## Preguntas abiertas para Gabriel

1. Tarjeta de crédito vs débito: el modelo solo tiene `CARD` + cuotas. ¿Lo necesitás por separado (agrega columna y campo en el modal) o alcanza con "Tarjeta · 3 cuotas"?
2. "Ahí tenemos que tener cacheado eso": ¿lo entendí bien como "que el detalle ya esté cargado al desplegar, sin esperar"? (Es lo que propone el contrato embebido).
3. ¿Aplicamos el mismo formato (período dentro del concepto, fecha de pago, detalle expandible) a la pantalla del alumno (`AlumnoPagoDetalle`) en el mismo PR para que no diverjan, o solo administrativo?
4. Nombre de la tab: "Estado de cuenta" (también incluye matrícula, derecho a examen, etc.) o "Cuotas".
5. ¿Hay moneda USD en producción? Define cuánto invertir en el layout multimoneda del director.
6. Los comprobantes históricos aprobados: ¿alcanza un backfill aproximado del vínculo con el pago o preferís no asociarlos?
7. `paidAt` hoy es el momento de carga: ¿el administrativo debería poder indicar la fecha real del pago (ej. se cobró el viernes y se carga el lunes)?
8. Fuera de alcance, para decidir después: recibo/constancia de pago, anulación de pagos (requiere regla de negocio), `fiscalInvoiceStatus` hoy siempre null.
