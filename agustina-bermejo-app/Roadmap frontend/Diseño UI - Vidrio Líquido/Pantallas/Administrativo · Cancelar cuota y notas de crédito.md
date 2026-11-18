---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Facturación › ficha del alumno (cancelar cuota, notas de crédito)
rol: Administrativo, Director, Alumno
archivo original: CancelarCuotaYNotasDeCredito.html
artifact: https://claude.ai/artifact/YKcYbttF8wsdKYNttRvuGy
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Administrativo · Cancelar cuota y notas de crédito

Resuelve la UI de la cancelación de facturas (`POST /invoices/{id}/cancellations`) y de las notas de crédito (`POST /invoices/{id}/credit-notes`, `GET /students/{id}/credit-notes`, `GET /me/credit-notes`) desde la ficha de facturación del staff, más la vista del alumno. Decisiones de billing: D-127, D-165, D-167, D-202, D-238, D-286, D-291, D-400, D-416. Extiende [[Administrativo · Facturación]], [[Gestión · Cobranza y corridas]] y [[Director · Autorizaciones y Reembolsos]]. Hecho el 24/10/2026. **No está aprobado: lo decide Gabriel.**

## Qué muestra

Un Artifact con switches de mockup (rol, pantalla y respuesta simulada del servidor; no son UI real).

1. **Ficha del staff** (`AdministrativoFacturacion`, alumno seleccionado): igual que hoy más un dato "Saldo a favor" junto a la deuda, la fila de recargo (nota de débito) y una sección colapsable **Notas de crédito del alumno · N** debajo de las inscripciones (sin tabs anidadas). Las acciones **Emitir nota de crédito** y **Cancelar cuota** viven dentro del detalle expandible de la cuota (slot `actions`), no en una columna nueva.
2. **Cancelar cuota** = único `Dialog`: motivo en dos tarjetas rotuladas por consecuencia (Error de facturación: se puede volver a emitir; Cancelación: no se vuelve a emitir), justificación obligatoria con contador, lista corta "Qué va a pasar" (nota por todo lo pendiente, cuota sin efecto, recargos vivos anulados, consumo del descuento devuelto), aviso de matrícula con descuento (D-416) y aviso de rol. En la fila del recargo el mismo Dialog es "Anular recargo" con motivo fijo `LATE_FEE_ANNULMENT`.
3. **Nota de crédito** = página propia de 2 pasos (Stepper): paso 1 con motivo de solo lectura (Error de facturación), justificación, importes por renglón con tope y resumen en vivo (destino: reduce deuda o crédito a favor; si la suma iguala la deuda se bloquea y se deriva a Cancelar cuota); paso 2 con tabla Hoy / Nuevo / Diferencia y el CTA que emite. A 390px el resumen baja debajo de la tabla y la barra fija muestra total, CTA y la razón del bloqueo.
4. **Estados**: confirmación; **pendiente de autorización** (202: banner y toast en tono warning, pill "Autorización pendiente" junto al estado de cobro, "Retirar pedido" solo para quien lo pidió, enlace a la bandeja solo para el director); **éxito** (201: toast con número de NC, qué se liberó y si se devolvió el consumo del descuento; la cuota pasa a "Cuota sin efecto" y la NC aparece en la sección); **409** dentro del Dialog o de la página, con código, consecuencia ("no se canceló nada") y una acción: comprobante en revisión (`PENDING_BANK_TRANSFER_ON_INVOICE`, enlace a Comprobantes y la justificación escrita se conserva), recargo en revisión (`LATE_FEE_UNDER_PAYMENT_REVIEW`, rechaza toda la cancelación), la cuota cambió (`ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION` / `CREDIT_NOTE_DISTRIBUTION_MISMATCH`, "Recargar la cuota"), supera lo acreditable (`CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT`).
5. **Vista del alumno**: card "Saldo a favor" (solo si hay crédito) y lista "Mis notas de crédito" con motivo traducido ("Corrección de la facturación", "Cuota anulada", "Se anuló un recargo"), efecto en lenguaje simple (A tu favor / Descontado de la cuota / Sin saldo a pagar) y sin justificación interna ni nombres del personal.
6. **Bandeja del director**: escena de apoyo para mostrar el destino del enlace. La decisión real va en el detalle de pedido ya diseñado en [[Director · Autorizaciones y Reembolsos]] (aprobar/rechazar desde la página de detalle, nunca desde la fila).

Quién puede qué (verificado en `CancelInvoiceService`, `IssueCreditNoteService`, `DirectorAuthorizationHandler`): ADMINISTRATIVO y DIRECTOR inician ambas operaciones; si las inicia el director se ejecutan al instante (201), si las inicia el administrativo quedan pendientes de autorización del director (202 con `authorizationRequestId`). Listar notas de crédito del alumno: ADMINISTRATIVO y DIRECTOR. `GET /me/credit-notes`: solo ALUMNO. Los controllers de cancelación y NC no llevan `@PreAuthorize`: la seguridad está en el use case.

Reglas del backend que condicionan la UI: se cancela solo una factura emitida PENDING/OVERDUE sin pagos (una pagada no se cancela: se acredita con NC y queda como crédito a favor); la clave del cargo se libera solo con `BILLING_ERROR`; el consumo del descuento se devuelve en cualquier cancelación; los recargos vivos se anulan en la misma operación; la NC del staff admite `BILLING_ERROR` (y `LATE_FEE_ANNULMENT`), nunca `CANCELLATION`; `WITHDRAWAL` y `LATE_FEE_CORRECTION` los emite el sistema.

## Componentes a usar

- Existentes: `PageContainer`, `GlassCard`, `Tabs`/`TabsList variant="segmented"` (los tabs de nivel página), `Table` dentro de `GlassCard`, `StatusPill` (estado `CANCELLED` ya existe como "Cuota sin efecto"), `InvoiceDetail` (con prop nuevo `actions`), `Button` (`gradient` único por vista, `outline`, `destructive`, `loading`), `Dialog`, `Textarea`, `Input` (solo lectura), `Stepper`, `toast`, `EmptyState`, `Skeleton`, `Breadcrumb` o el botón "Volver" de `AlumnoPagoDetalle`, `ModalMotivo` (rechazo, con `requerido`), `Tooltip`/`InfoTip` para las explicaciones.
- Cambios a componentes existentes: `hasInvoiceDetail` y el gate de expansión de `AdministrativoFacturacion` deben dejar expandir también las cuotas sin pagos ni notas (hoy las cancelables no se pueden expandir); `InvoiceDetail` recibe las acciones por prop y no conoce roles; sacar `font-mono` de `InvoiceLinesBreakdown`.
- Componente nuevo: `ColumnFilter` multi-selección compartido (el mismo que pide [[Director · Autorizaciones y Reembolsos]]); `ReasonCards` (dos tarjetas seleccionables, con `role="radiogroup"` y flechas; evita sumar `radio-group`); `CreditNoteLinesForm` (renglones con tope y error inline); `AmountDiffTable` (Hoy/Nuevo/Diferencia, ya usado como patrón en cambios); card `CreditBalanceCard` del alumno.
- Dependencia: `@tanstack/react-table` v8 no está en `package.json` (la regla de tablas la pide); aprobación aparte.
- Mover `selectedStudent` de `AdministrativoFacturacion` a `?alumno=<id>` antes de agregar la ruta hija de la NC; la página nueva nace en `features/billing/pages/`.

## Revisión ux-advisor

Primera pasada (sobre el diseño propuesto, antes de construir) y segunda (sobre el mockup).

Incorporado de la primera:
- Acciones fuera de la tabla, en el slot del detalle; el gate de expansión se corrige. Prop `actions` sin roles dentro de `InvoiceDetail`.
- Tabs anidadas descartadas: sección colapsable "Notas de crédito del alumno".
- NC en página de 2 pasos con tabla Hoy/Nuevo/Diferencia (patrón "pantallas de cambio") en vez de página + Dialog; el Dialog queda solo para cancelar.
- Motivo en dos tarjetas con la consecuencia escrita, en vez de `Select`; `LATE_FEE_ANNULMENT` no se ofrece como motivo: se deriva en la fila del recargo ("Anular recargo").
- "Qué va a pasar" corto y neutro (sin verdes) y aviso incondicional de matrícula con descuento; vista previa real marcada como endpoint a crear.
- 202 en tono warning (nunca verde), con "Retirar pedido"; prevención de 409 (botones deshabilitados con tooltip y enlace a Comprobantes; NC que iguala la deuda se bloquea y deriva a Cancelar cuota; "Recargar la cuota" que reinicia importes).
- Alumno: sin tab nueva en Pagos, card de saldo a favor, sin justificación interna, textos "A tu favor" solo si hay crédito libre.

Incorporado de la segunda: resumen y razón del bloqueo visibles en 390px; Hoy/Nuevo/Diferencia en pares etiqueta/valor en mobile; bandeja con un solo patrón "Ver y decidir" y detalle con justificación y efectos; enlace a la bandeja solo para el director; filtro de motivo con los 5 motivos; saldo a favor en la ficha del staff; acciones visibles-deshabilitadas cuando hay otro pedido pendiente; estado de cobro y "Autorización pendiente" juntos; "obligatoria" en la justificación; la justificación sobrevive a un 409; "Recargo anulado" para el recargo; "Ya acreditado" en vez de input muerto; motivo obligatorio al rechazar; aviso de irreversibilidad en el Dialog; lista de efectos recortada; scrim por token; toast con número de NC; "Sin saldo a pagar" para cancelaciones; sin botón duplicado en Comprobantes.

Descartado o diferido (con motivo):
- Filtros Excel en la lista de NC: el advisor los consideró sobreingeniería (0-3 filas por alumno). Se dejó solo el de Motivo para respetar la regla de tablas de Gabriel; pregunta abierta.
- Pedir tipear "CANCELAR": descartado, la justificación obligatoria ya es la fricción.
- Estados vacíos de la tabla de cuotas y de la bandeja, contador "N de M" con filtro, indentación del recargo bajo su cuota, contador de caracteres solo cerca del límite, navegación por flechas del radiogroup y chevron decorativo con `aria-hidden`: se resuelven al implementar (no cambian el diseño).
- Ocultar por completo "Cancelar cuota" en cuotas pagadas: se reemplazó el botón por una línea de ayuda; el motivo queda explicado donde el operador lo busca.

## Endpoints que consume

Existentes (backend mergeado):
- `POST /invoices/{id}/cancellations` `{reason, justification}`: 201 con `CreditNoteResponse`, 202 `{authorizationRequestId}`, 400 (`CREDIT_NOTE_JUSTIFICATION_REQUIRED`, `INVALID_CREDIT_NOTE_REASON`), 409 (`PENDING_BANK_TRANSFER_ON_INVOICE`, `LATE_FEE_UNDER_PAYMENT_REVIEW`, `ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION`, `CREDIT_NOTE_DIRECTOR_APPROVAL_REQUIRED`). Roles ADMINISTRATIVO y DIRECTOR.
- `POST /invoices/{id}/credit-notes` `{reason, justification, lines:[{lineNumber, amount}]}`: mismas respuestas más 409 `CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT`, `CREDIT_NOTE_FULL_DEBT_REQUIRES_CANCELLATION`, `CREDIT_NOTE_REFUND_EXCEEDS_PAID_AMOUNT`, `CREDIT_NOTE_DISTRIBUTION_MISMATCH` y 400 `CREDIT_NOTE_LINES_INVALID`.
- `GET /students/{id}/credit-notes` (ADMINISTRATIVO, DIRECTOR) y `GET /me/credit-notes` (ALUMNO): `{id, creditNoteNumber, invoiceId, invoiceNumber, reason, justification, offsetAmount, freeCreditAmount, totalAmount, issueDate, factDate, authorizationRequestId, lines}`.
- `POST /authorization-requests/{id}/approve|reject|withdraw`.
- Ya en la factura del staff: `creditNotes`, `creditedAmount`, `outstandingAmount`, `receipts` (para deshabilitar acciones con comprobante en revisión).

Endpoint a crear (el mockup lo marca):
- **Vista previa de efectos** de la cancelación (`POST /invoices/{id}/cancellations/preview`): efectos reales, recargos que se anulan con su monto, descuento devuelto y si la reemisión de una matrícula perdería el descuento (D-416). Hoy el texto es estático.
- **Máximo acreditable por renglón** (campo `creditableAmount` en `InvoiceLineResponse` o `GET /invoices/{id}/creditable-amounts`); `InvoiceLineResponse` hoy solo trae `lineNumber, feeType, period, description, amount, discount`.
- **Pedido pendiente en la factura**: campo `pendingAuthorization {id, type, requestedByName, requestedAt}` en `AdminInvoiceResponse` (hoy `LinkInvoicesToOpenedRequestObserver` guarda el vínculo pero no se expone).
- `GET /authorization-requests` (listado) y `GET /authorization-requests/{id}` (detalle): ya pedidos por [[Director · Autorizaciones y Reembolsos]].
- Quién pidió y quién autorizó una NC (`requestedByName`, `authorizedByName`, `authorizedAt`) en `CreditNoteResponse`: hoy solo hay `authorizationRequestId`.
- Saldo a favor del alumno para la card (hoy se puede sumar `freeCreditAmount` de la lista de NC, pero no es el saldo vigente tras imputaciones).
- Si el alumno debe ver el estado del pedido pendiente de su cuota: no definido.

## Preguntas abiertas para Gabriel

1. **Alcance del administrativo**: sin el listado de pedidos y el campo `pendingAuthorization`, el pedido pendiente no se puede mostrar tras recargar y un operador podría pedir dos veces lo mismo. ¿Se construyen esos endpoints en esta fase o se habilita primero solo el director (201 directo) y el flujo del administrativo después?
2. **Dónde viven las notas de crédito**: [[Gestión · Cobranza y corridas]] (aprobado) pone las NC en un tab de Cobranza con "Nueva nota de crédito" y beca retroactiva; D-238 eliminó la beca retroactiva y este mockup las pone en la ficha del alumno. ¿Se mantienen las dos entradas o la ficha reemplaza al tab?
3. **Navegación**: usé el sidebar real de hoy (Facturación). El mockup aprobado agrupa Facturación en Cobranza / Corridas / Configuración (D-219). ¿Cuál tomo como base?
4. **Filtro Excel de Motivo** en una lista de pocas notas: ¿lo dejamos por la regla de tablas o lo sacamos como sugiere el advisor? Implica `ColumnFilter` nuevo y `@tanstack/react-table`.
5. **Motivo de la cancelación**: ¿confirmás que "Cancelación" (no reemite) y "Error de facturación" (reemite) son los únicos dos que ve el staff, y que `LATE_FEE_ANNULMENT` solo aparece como "Anular recargo" en la fila del recargo? Los recargos son documentos separados (nota de débito con su propio número), por eso la anulación se hace sobre su fila.
6. **Vista del alumno**: ¿va una card "Saldo a favor" en Pagos con enlace a "Mis notas de crédito" (propuesta) o prefieren solo ver la NC dentro de cada cuota? ¿Se muestra alguna explicación al alumno distinta de la justificación interna (campo aparte)?
7. **Preview de matrícula con descuento (D-416)**: hoy el aviso es incondicional en toda matrícula. ¿Alcanza hasta tener la vista previa real?
8. D-417, D-421 y D-426 (citadas en el encargo) **no existen** en `docs/billing/decision-registry.md` (llega hasta D-416): no pude aplicar lo que digan. ¿Dónde están, o aplica D-416?
9. **Cuota ya pagada**: se ofrece la NC que genera crédito a favor y se oculta Cancelar. El reembolso real de dinero sigue siendo el flujo de [[Director · Autorizaciones y Reembolsos]]. ¿Se enlaza desde la NC de una cuota pagada?

## Código fuente

Archivo standalone: `Pantallas/html/Administrativo · Cancelar cuota y notas de crédito.html`.

```html
<title>Cancelar cuota y notas de crédito</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700;800&display=swap">
<style>
/* Layout: sidebar 232px + contenido; <900px sidebar -> drawer; <640px tablas -> cards. Extiende Administrativo · Facturación y Gestión · Cobranza y corridas (Vidrio Líquido 2.0). */
:root {
  --bg1: oklch(88% 0.02 240); --bg2: oklch(83% 0.035 255); --bg3: oklch(85% 0.035 200);
  --surface: oklch(96% 0.006 240 / 0.7); --border: oklch(80% 0.02 240 / 0.65);
  --ink: oklch(22% 0.035 260); --ink-soft: oklch(40% 0.03 260); --ink-faint: oklch(55% 0.025 260);
  --accent: oklch(46% 0.16 225); --accent-2: oklch(48% 0.15 292); --accent-soft: oklch(87% 0.05 225);
  --success: oklch(58% 0.13 155); --success-bg: oklch(88% 0.06 155); --success-ink: oklch(36% 0.09 155);
  --warning: oklch(66% 0.15 78); --warning-bg: oklch(89% 0.07 78); --warning-ink: oklch(40% 0.1 78);
  --danger: oklch(56% 0.17 25); --danger-bg: oklch(88% 0.07 25);
  --neutral-bg: oklch(87% 0.014 260); --neutral-ink: oklch(40% 0.01 260);
  --scrim: oklch(20% 0.03 260 / 0.45); --dialog-bg: oklch(97% 0.004 245); --shimmer-hi: oklch(99% 0.01 240 / 0.9); --on-accent: oklch(99% 0 0);
  --font-head: 'Sora', 'Segoe UI', system-ui, sans-serif; --font-body: 'Manrope', 'Segoe UI', system-ui, sans-serif;
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme='light']) {
    --bg1: oklch(20% 0.025 260); --bg2: oklch(16% 0.03 270); --bg3: oklch(18% 0.03 245);
    --surface: oklch(26% 0.02 260 / 0.55); --border: oklch(38% 0.02 260 / 0.55);
    --ink: oklch(95% 0.01 260); --ink-soft: oklch(80% 0.015 260); --ink-faint: oklch(60% 0.02 260);
    --accent: oklch(74% 0.13 225); --accent-2: oklch(76% 0.12 292); --accent-soft: oklch(30% 0.06 225);
    --success: oklch(70% 0.14 155); --success-bg: oklch(28% 0.06 155); --success-ink: oklch(80% 0.14 155);
    --warning: oklch(76% 0.15 78); --warning-bg: oklch(30% 0.07 78); --warning-ink: oklch(82% 0.13 78);
    --danger: oklch(70% 0.17 25); --danger-bg: oklch(30% 0.08 25);
    --neutral-bg: oklch(30% 0.012 260); --neutral-ink: oklch(78% 0.01 260);
    --shimmer-hi: oklch(50% 0.02 260 / 0.9); --dialog-bg: oklch(24% 0.022 260); --on-accent: oklch(15% 0.02 260); --scrim: oklch(8% 0.02 260 / 0.7);
    color-scheme: dark;
  }
}
:root[data-theme='dark'] {
  --bg1: oklch(20% 0.025 260); --bg2: oklch(16% 0.03 270); --bg3: oklch(18% 0.03 245);
  --surface: oklch(26% 0.02 260 / 0.55); --border: oklch(38% 0.02 260 / 0.55);
  --ink: oklch(95% 0.01 260); --ink-soft: oklch(80% 0.015 260); --ink-faint: oklch(60% 0.02 260);
  --accent: oklch(74% 0.13 225); --accent-2: oklch(76% 0.12 292); --accent-soft: oklch(30% 0.06 225);
  --success: oklch(70% 0.14 155); --success-bg: oklch(28% 0.06 155); --success-ink: oklch(80% 0.14 155);
  --warning: oklch(76% 0.15 78); --warning-bg: oklch(30% 0.07 78); --warning-ink: oklch(82% 0.13 78);
  --danger: oklch(70% 0.17 25); --danger-bg: oklch(30% 0.08 25);
  --neutral-bg: oklch(30% 0.012 260); --neutral-ink: oklch(78% 0.01 260);
  --shimmer-hi: oklch(50% 0.02 260 / 0.9); --dialog-bg: oklch(24% 0.022 260); --on-accent: oklch(15% 0.02 260); --scrim: oklch(8% 0.02 260 / 0.7);
  color-scheme: dark;
}
* { box-sizing: border-box; }
html, body { min-height: 100%; }
body { margin: 0; font-family: var(--font-body); color: var(--ink); background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)) fixed; background-color: var(--bg1); font-size: 14px; }
button, input, select, textarea { font: inherit; color: inherit; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
.glass { background: var(--surface); backdrop-filter: blur(22px) saturate(160%); -webkit-backdrop-filter: blur(22px) saturate(160%); border: 1px solid var(--border); border-radius: 22px; box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 12px 32px -12px oklch(30% 0.05 260 / 0.18); }
.shell { display: flex; gap: 20px; padding: 20px; min-height: 100vh; }
.sidebar { width: 232px; flex-shrink: 0; display: flex; flex-direction: column; padding: 24px 18px; position: sticky; top: 20px; height: calc(100vh - 40px); }
.brand { display: flex; align-items: center; gap: 10px; padding: 0 8px 24px; }
.logo { width: 34px; height: 34px; border-radius: 11px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); display: grid; place-items: center; color: var(--on-accent); font-family: var(--font-head); font-weight: 700; font-size: 15px; }
.brand b { font-family: var(--font-head); font-weight: 600; font-size: 15px; }
.nav { display: flex; flex-direction: column; gap: 2px; }
.navitem { display: flex; align-items: center; gap: 12px; padding: 11px 14px; border-radius: 14px; color: var(--ink-soft); font-weight: 500; font-size: 14px; cursor: pointer; border: 0; background: none; text-align: left; transition: transform .35s cubic-bezier(.22,1,.36,1); }
.navitem:hover { transform: translateX(3px); }
.navitem.active { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); font-weight: 600; }
.navitem svg { width: 18px; height: 18px; flex-shrink: 0; }
.navitem .ncount { margin-left: auto; min-width: 20px; height: 18px; padding: 0 6px; border-radius: 100px; font-size: 11px; font-weight: 700; display: inline-grid; place-items: center; background: var(--danger); color: var(--on-accent); }
.spacer { flex: 1; }
svg.i { width: 16px; height: 16px; fill: none; stroke: currentColor; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; flex-shrink: 0; }
.main { flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 18px; }
.topbar { display: flex; align-items: center; gap: 12px; }
.topbar h1 { font-family: var(--font-head); font-weight: 700; font-size: 24px; letter-spacing: -0.015em; margin: 0; text-wrap: balance; }
.topbar .sub { color: var(--ink-soft); font-size: 13.5px; margin-top: 2px; }
.grow { flex: 1; min-width: 0; }
.iconbtn { width: 42px; height: 42px; border-radius: 14px; background: var(--surface); border: 1px solid var(--border); display: grid; place-items: center; cursor: pointer; flex-shrink: 0; transition: transform .25s cubic-bezier(.22,1,.36,1); }
.iconbtn:hover { transform: scale(1.06); }
.iconbtn svg { width: 17px; height: 17px; }
.burger { display: none; }
.mockbar { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 14px; padding: 10px 14px; border-radius: 16px; border: 1px dashed var(--border); color: var(--ink-faint); font-size: 12.5px; }
.mockbar b { color: var(--ink-soft); font-weight: 700; text-transform: uppercase; letter-spacing: .06em; font-size: 11px; }
.mockbar .grp { display: flex; align-items: center; gap: 6px; flex-wrap: wrap; }
.chip { border: 1px solid var(--border); background: var(--surface); border-radius: 100px; padding: 5px 12px; cursor: pointer; font-size: 12.5px; font-weight: 600; color: var(--ink-soft); }
.chip[aria-pressed='true'] { background: var(--accent-soft); color: var(--accent); border-color: transparent; }
.msel { border: 1px solid var(--border); background: var(--surface); border-radius: 100px; padding: 5px 10px; font-size: 12.5px; font-weight: 600; max-width: 100%; }
.anno { display: inline-flex; align-items: center; gap: 6px; border: 1px dashed var(--warning); color: var(--warning-ink); background: color-mix(in oklch, var(--warning-bg) 60%, transparent); border-radius: 100px; padding: 2px 10px; font-size: 11.5px; font-weight: 700; }
.pill { display: inline-flex; align-items: center; gap: 6px; font-size: 11.5px; font-weight: 700; padding: 4px 11px; border-radius: 100px; white-space: nowrap; }
.pill.success { background: var(--success-bg); color: var(--success-ink); }
.pill.warning { background: var(--warning-bg); color: var(--warning-ink); }
.pill.danger { background: var(--danger-bg); color: var(--danger); }
.pill.neutral { background: var(--neutral-bg); color: var(--neutral-ink); }
.pill.accent { background: var(--accent-soft); color: var(--accent); }
.pill .dot { width: 6px; height: 6px; border-radius: 50%; background: currentColor; }
.btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; border-radius: 12px; padding: 9px 16px; font-weight: 700; font-size: 13.5px; cursor: pointer; border: 1px solid transparent; white-space: nowrap; transition: transform .2s ease, box-shadow .2s ease, background .2s ease; }
.btn:active { transform: scale(.98); }
.btn.gradient { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); box-shadow: 0 8px 22px -8px var(--accent); }
.btn.gradient:hover { transform: translateY(-2px); box-shadow: 0 10px 28px -6px var(--accent); }
.btn.outline { background: var(--surface); border-color: var(--border); color: var(--ink); }
.btn.outline:hover { background: var(--accent-soft); }
.btn.outline.dangertxt { color: var(--danger); }
.btn.outline.dangertxt:hover { background: var(--danger-bg); }
.btn.outline.okbtn { color: var(--success-ink); border-color: var(--success); }
.btn.outline.okbtn:hover { background: var(--success-bg); }
.btn.destructive { background: var(--danger); color: var(--on-accent); }
.btn.destructive:hover { filter: brightness(1.06); }
.btn.sm { padding: 6px 12px; font-size: 12.5px; border-radius: 10px; }
.btn[disabled], .btn.is-disabled { opacity: .5; cursor: not-allowed; pointer-events: none; }
.btn .spin { width: 14px; height: 14px; border-radius: 50%; border: 2px solid currentColor; border-right-color: transparent; animation: spin .7s linear infinite; }
@keyframes spin { to { transform: rotate(360deg); } }
.link { background: none; border: 0; padding: 0; color: var(--accent); font-weight: 600; cursor: pointer; text-decoration: none; }
.link:hover { text-decoration: underline; }
.tip { position: relative; display: inline-flex; }
.tip[data-tip]:hover::after, .tip[data-tip]:focus-visible::after { content: attr(data-tip); position: absolute; bottom: calc(100% + 8px); left: 50%; transform: translateX(-50%); width: max-content; max-width: min(260px, 70vw); background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 10px; padding: 8px 10px; font-size: 12.5px; font-weight: 500; line-height: 1.4; color: var(--ink); box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); z-index: 30; white-space: normal; text-align: left; }
.tipico { width: 18px; height: 18px; border-radius: 50%; border: 1px solid var(--border); color: var(--ink-faint); display: inline-grid; place-items: center; font-size: 11px; font-weight: 700; cursor: help; }
.tabs { display: inline-flex; position: relative; padding: 4px; border-radius: 14px; background: var(--neutral-bg); gap: 2px; max-width: 100%; overflow-x: auto; }
.tabs .slider { position: absolute; top: 4px; bottom: 4px; left: 0; border-radius: 10px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); transition: transform .4s cubic-bezier(.22,1,.36,1), width .4s cubic-bezier(.22,1,.36,1); z-index: 0; }
.tabs button { position: relative; z-index: 1; border: 0; background: none; padding: 8px 16px; border-radius: 10px; font-weight: 600; font-size: 13.5px; color: var(--ink-soft); cursor: pointer; white-space: nowrap; transition: color .3s ease; }
.tabs button[aria-selected='true'] { color: var(--on-accent); }
.back { display: inline-flex; align-items: center; gap: 6px; color: var(--ink-faint); font-size: 13.5px; background: none; border: 0; cursor: pointer; padding: 0; align-self: flex-start; }
.back:hover { color: var(--ink); }
.stack { display: flex; flex-direction: column; gap: 14px; }
.row-between { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
.muted { color: var(--ink-faint); }
.hint { color: var(--ink-faint); font-size: 12.5px; }
.panel { padding: 20px 22px; display: flex; flex-direction: column; gap: 14px; min-width: 0; }
.panel h2 { font-family: var(--font-head); font-size: 16px; margin: 0; font-weight: 600; }
.studentcard { padding: 16px 20px; display: flex; gap: 14px 24px; justify-content: space-between; align-items: center; flex-wrap: wrap; }
.studentcard .nm { font-weight: 700; font-size: 15.5px; }
.studentcard .debt small { display: block; color: var(--ink-faint); font-size: 12px; }
.studentcard .debt b { font-family: var(--font-head); font-size: 20px; font-variant-numeric: tabular-nums; }
.studentcard .acts { display: flex; gap: 8px; flex-wrap: wrap; align-items: center; }
.enroll { padding: 0; overflow: hidden; }
.enroll > .head { display: flex; align-items: center; gap: 12px; padding: 16px 20px; width: 100%; border: 0; background: none; text-align: left; cursor: pointer; }
.enroll > .head b { font-weight: 700; }
.enroll > .head small { display: block; color: var(--ink-faint); font-size: 12px; }
.chev svg { transition: transform .25s ease; }
[aria-expanded='true'] > .chev svg, .chev[aria-expanded='true'] svg { transform: rotate(180deg); }
.chev { border: 0; background: none; color: var(--ink-faint); padding: 4px; border-radius: 8px; display: inline-grid; cursor: pointer; }
.body { border-top: 1px solid var(--border); }
.tscroll { overflow-x: auto; }
table { width: 100%; border-collapse: collapse; font-size: 13.5px; }
thead th { position: sticky; top: 0; text-align: left; font-size: 11px; text-transform: uppercase; letter-spacing: .07em; color: var(--ink-faint); font-weight: 700; padding: 12px 14px; border-bottom: 1px solid var(--border); background: var(--surface); white-space: nowrap; }
tbody td { padding: 13px 14px; border-bottom: 1px solid var(--border); vertical-align: middle; }
tbody tr:last-child td { border-bottom: 0; }
tbody tr.row { cursor: pointer; }
tbody tr.row:hover, tbody tr.row.open { background: var(--accent-soft); }
.num { text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums; }
.c-pl { padding-left: 20px !important; }
.c-pr { padding-right: 20px !important; }
.concept b { font-weight: 600; display: block; }
.concept small { color: var(--ink-faint); font-size: 12px; }
.amt { font-variant-numeric: tabular-nums; font-weight: 600; white-space: nowrap; }
.amt.success { color: var(--success-ink); }
.amt.danger { color: var(--danger); }
.detail td { background: color-mix(in oklch, var(--neutral-bg) 45%, transparent); padding: 6px 20px 18px; }
.dgrid { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); gap: 16px 28px; padding-top: 10px; }
.lines { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 7px 24px; font-size: 13px; align-content: start; }
.lines .tot { border-top: 1px solid var(--border); padding-top: 8px; font-weight: 700; }
.lines .meta { grid-column: 1 / -1; color: var(--ink-faint); font-size: 12px; }
.lines .neg { color: var(--success-ink); }
.lines .amtc { font-variant-numeric: tabular-nums; text-align: right; }
.subh { font-size: 11px; font-weight: 700; text-transform: uppercase; letter-spacing: .07em; color: var(--ink-faint); margin: 0 0 8px; }
.evt { border: 1px solid var(--border); border-radius: 12px; padding: 10px 12px; font-size: 13px; display: flex; flex-direction: column; gap: 3px; background: var(--surface); }
.evt .r { display: flex; justify-content: space-between; gap: 10px; flex-wrap: wrap; }
.evt small { color: var(--ink-faint); font-size: 12px; }
.actbar { grid-column: 1 / -1; display: flex; gap: 8px; flex-wrap: wrap; align-items: center; border-top: 1px dashed var(--border); padding-top: 14px; }
.notice { border-radius: 12px; padding: 10px 12px; font-size: 12.5px; line-height: 1.45; display: flex; gap: 10px; align-items: flex-start; }
.notice svg { margin-top: 2px; }
.notice.warning { background: var(--warning-bg); color: var(--ink); }
.notice.warning svg { color: var(--warning-ink); }
.notice.neutral { background: var(--neutral-bg); color: var(--ink-soft); }
.notice.danger { background: var(--danger-bg); color: var(--ink); }
.notice.danger svg { color: var(--danger); }
.notice b { font-weight: 700; }
.alert { display: flex; gap: 12px; align-items: flex-start; padding: 14px 18px; border-radius: 18px; border: 1px solid var(--border); background: color-mix(in oklch, var(--warning-bg) 75%, transparent); animation: pop-in .35s cubic-bezier(.22,1,.36,1); }
.alert .aico { width: 34px; height: 34px; border-radius: 11px; display: grid; place-items: center; flex-shrink: 0; background: var(--surface); color: var(--warning-ink); }
.alert .atxt { flex: 1; min-width: 0; font-size: 13px; line-height: 1.45; }
.alert .atxt b { display: block; font-size: 14px; margin-bottom: 2px; }
.alert .aact { display: flex; gap: 8px; flex-wrap: wrap; align-self: center; }
.sect { padding: 0; overflow: hidden; }
.sect > .head { display: flex; align-items: center; gap: 12px; padding: 16px 20px; width: 100%; border: 0; background: none; text-align: left; cursor: pointer; }
.sect .head b { font-weight: 700; }
.thf { display: inline-flex; align-items: center; gap: 4px; background: none; border: 0; padding: 0; font: inherit; color: inherit; letter-spacing: inherit; text-transform: inherit; cursor: pointer; }
.thf.on { color: var(--accent); }
.thf svg { width: 12px; height: 12px; }
.th-rel { position: relative; }
.fpop { position: absolute; z-index: 20; top: 100%; left: 0; margin-top: 6px; min-width: 230px; padding: 10px; background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 14px; box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); text-transform: none; letter-spacing: 0; font-size: 13px; color: var(--ink); font-weight: 500; }
.fpop label { display: flex; gap: 8px; align-items: center; padding: 6px 4px; cursor: pointer; }
.fpop hr { border: 0; border-top: 1px solid var(--border); margin: 4px 0; }
.check { width: 16px; height: 16px; accent-color: var(--accent); }
.cards { display: none; }
.empty { padding: 36px 20px; text-align: center; display: flex; flex-direction: column; align-items: center; gap: 8px; }
.empty b { font-family: var(--font-head); font-size: 16px; }
.empty p { margin: 0; color: var(--ink-faint); font-size: 13px; max-width: 46ch; }
.field { display: flex; flex-direction: column; gap: 6px; }
.field > label, .field > .lbl { font-size: 12px; font-weight: 700; text-transform: uppercase; letter-spacing: .06em; color: var(--ink-faint); display: flex; align-items: center; gap: 6px; }
.input { border: 1px solid var(--border); background: var(--surface); border-radius: 12px; padding: 10px 12px; font-size: 14px; width: 100%; outline: none; }
.input:focus { border-color: var(--accent); }
.input[readonly] { cursor: default; }
.input.bad { border-color: var(--danger); }
.input.amount { text-align: right; font-variant-numeric: tabular-nums; max-width: 150px; margin-left: auto; }
.textarea { border: 1px solid var(--border); background: var(--surface); border-radius: 12px; padding: 10px 12px; font-size: 14px; width: 100%; min-height: 84px; resize: vertical; outline: none; }
.textarea:focus { border-color: var(--accent); }
.counter { align-self: flex-end; font-size: 12px; color: var(--ink-faint); }
.counter.over { color: var(--danger); font-weight: 700; }
.reasons { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); gap: 10px; }
.reasoncard { text-align: left; border: 1px solid var(--border); background: var(--surface); border-radius: 16px; padding: 12px 14px; cursor: pointer; display: flex; flex-direction: column; gap: 4px; transition: transform .3s cubic-bezier(.22,1,.36,1), border-color .3s ease; }
.reasoncard:hover { transform: translateY(-2px); border-color: color-mix(in oklch, var(--accent) 45%, var(--border)); }
.reasoncard[aria-checked='true'] { border-color: var(--accent); background: var(--accent-soft); }
.reasoncard b { font-size: 13.5px; }
.reasoncard span { font-size: 12.5px; color: var(--ink-soft); line-height: 1.4; }
.effects { margin: 0; padding: 0; list-style: none; display: flex; flex-direction: column; gap: 6px; font-size: 13px; color: var(--ink-soft); }
.effects li { display: grid; grid-template-columns: 8px minmax(0, 1fr); gap: 10px; line-height: 1.4; }
.effects li i { width: 6px; height: 6px; border-radius: 50%; background: var(--ink-faint); margin-top: 7px; }
.violations { padding: 12px 14px; border-radius: 12px; background: color-mix(in oklch, var(--danger-bg) 75%, transparent); color: var(--ink); font-size: 13px; display: flex; flex-direction: column; gap: 6px; }
.violations b { color: var(--danger); }
.violations .vcode { font-size: 11px; color: var(--ink-faint); }
.violations .vact { display: flex; gap: 8px; flex-wrap: wrap; margin-top: 2px; }
.dlg-bg { position: fixed; inset: 0; background: var(--scrim); z-index: 60; display: grid; place-items: center; padding: 16px; animation: pop-in .2s ease; overflow-y: auto; }
.dlg { background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 20px; padding: 22px; width: min(540px, 100%); display: flex; flex-direction: column; gap: 14px; box-shadow: 0 24px 60px -20px oklch(20% 0.05 260 / 0.5); max-height: calc(100vh - 32px); overflow-y: auto; }
.dlg h3 { margin: 0; font-family: var(--font-head); font-size: 17px; }
.dlg .dfoot { display: flex; justify-content: flex-end; gap: 8px; flex-wrap: wrap; }
.dlg .who { font-size: 13px; color: var(--ink-soft); }
@keyframes pop-in { from { opacity: 0; transform: translateY(8px) scale(.98); } to { opacity: 1; transform: none; } }
.toast { position: fixed; right: 20px; bottom: calc(20px + env(safe-area-inset-bottom, 0px)); z-index: 80; background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 14px; padding: 12px 16px; box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); display: flex; gap: 10px; align-items: flex-start; font-weight: 600; max-width: min(420px, calc(100vw - 32px)); animation: pop-in .3s cubic-bezier(.22,1,.36,1); font-size: 13.5px; }
.toast.success svg { color: var(--success); }
.toast.warning svg { color: var(--warning-ink); }
.toast small { display: block; font-weight: 500; color: var(--ink-soft); margin-top: 2px; font-size: 12.5px; }
.stepper { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
.step { display: flex; align-items: center; gap: 8px; font-weight: 600; font-size: 13.5px; color: var(--ink-faint); }
.step .sn { width: 26px; height: 26px; border-radius: 50%; display: grid; place-items: center; background: var(--neutral-bg); font-size: 12.5px; font-weight: 700; }
.step.active { color: var(--ink); }
.step.active .sn { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); animation: pulse-ring 2s ease-out infinite; }
.step.done { color: var(--ink-soft); }
.step.done .sn { background: var(--success-bg); color: var(--success-ink); }
.stepline { width: 28px; height: 2px; background: var(--border); border-radius: 2px; }
@keyframes pulse-ring { 0% { box-shadow: 0 0 0 0 color-mix(in oklch, var(--accent) 50%, transparent); } 100% { box-shadow: 0 0 0 10px transparent; } }
.grid-aside { display: grid; grid-template-columns: minmax(0, 1.6fr) minmax(0, 1fr); gap: 18px; align-items: start; }
.sumrow { display: flex; justify-content: space-between; gap: 12px; font-size: 13.5px; align-items: baseline; }
.sumrow span:last-child { font-variant-numeric: tabular-nums; font-weight: 600; text-align: right; }
.sumtot { border-top: 1px solid var(--border); padding-top: 12px; display: flex; justify-content: space-between; font-weight: 700; font-size: 16px; font-variant-numeric: tabular-nums; }
.lerr { color: var(--danger); font-size: 12px; margin-top: 4px; text-align: right; }
.cmp { display: grid; grid-template-columns: minmax(0, 1.3fr) minmax(0, 1fr) minmax(0, 1fr) minmax(0, 1fr); gap: 10px 16px; align-items: center; font-size: 13.5px; }
.cmp .ch { font-size: 11px; font-weight: 700; letter-spacing: .07em; text-transform: uppercase; color: var(--ink-faint); }
.cmp .cv { font-variant-numeric: tabular-nums; }
.cmp .diff { color: var(--ink); font-weight: 700; font-variant-numeric: tabular-nums; }
.cmp .cl { color: var(--ink-soft); }
.stickybar { display: none; }
.statbox { padding: 16px 20px; display: flex; gap: 14px; align-items: center; flex-wrap: wrap; }
.statbox .ico { width: 42px; height: 42px; border-radius: 13px; background: var(--success-bg); color: var(--success-ink); display: grid; place-items: center; flex-shrink: 0; }
.statbox .txt { flex: 1; min-width: 200px; }
.statbox .txt small { display: block; color: var(--ink-faint); font-size: 12px; text-transform: uppercase; letter-spacing: .06em; font-weight: 700; }
.statbox .txt b { font-family: var(--font-head); font-size: 22px; font-variant-numeric: tabular-nums; }
.mcard { padding: 14px 16px; border-bottom: 1px solid var(--border); display: flex; flex-direction: column; gap: 8px; }
.mcard:last-child { border-bottom: 0; }
.mcard .top { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; }
.mcard .bot { display: flex; justify-content: space-between; gap: 10px; align-items: center; flex-wrap: wrap; font-size: 12.5px; color: var(--ink-faint); }
.drawer-bg { position: fixed; inset: 0; background: var(--scrim); z-index: 40; }
.drawer { position: fixed; top: 0; bottom: 0; left: 0; width: 264px; z-index: 41; border-radius: 0 22px 22px 0; padding: calc(20px + env(safe-area-inset-top, 0px)) 16px 20px; display: flex; flex-direction: column; background: var(--dialog-bg); border: 1px solid var(--border); animation: drawer-in .3s cubic-bezier(.22,1,.36,1); overflow-y: auto; }
@keyframes drawer-in { from { transform: translateX(-100%); } to { transform: none; } }
.view { animation: tab-in .35s cubic-bezier(.22,1,.36,1); display: flex; flex-direction: column; gap: 18px; }
@keyframes tab-in { from { opacity: .4; transform: translateY(4px); } to { opacity: 1; transform: none; } }
@media (max-width: 900px) {
  .shell { padding: 16px; }
  .sidebar { display: none; }
  .burger { display: grid; }
  .grid-aside, .dgrid { grid-template-columns: minmax(0, 1fr); }
}
@media (max-width: 640px) {
  .topbar h1 { font-size: 20px; }
  .topbar .sub { display: none; }
  .tbl-resp table { display: none; }
  .tbl-resp .cards { display: flex; flex-direction: column; }
  .reasons { grid-template-columns: minmax(0, 1fr); }
  .cmp { grid-template-columns: minmax(0, 1fr); gap: 4px; }
  .cmp .hd-sm { display: none; }
  .cmp .cl { font-weight: 700; margin-top: 8px; }
  .cmp .cv::before, .cmp .diff::before { content: attr(data-l) ': '; color: var(--ink-faint); font-weight: 500; }
  .deskcta { display: none; }
  .toast { left: 16px; right: 16px; max-width: none; bottom: calc(96px + env(safe-area-inset-bottom, 0px)); }
  .stickybar { display: flex; position: sticky; bottom: calc(14px + env(safe-area-inset-bottom, 0px)); z-index: 5; padding: 12px 14px; gap: 12px; align-items: center; justify-content: space-between; }
  .stickybar .btn { flex: 1; }
  .stickybar b { font-variant-numeric: tabular-nums; font-size: 16px; }
  .stickybar small.why { display: block; color: var(--danger); font-size: 12px; max-width: 24ch; }
  .dlg .dfoot .btn { flex: 1; }
  .actbar .btn { flex: 1; }
}
@media (prefers-reduced-motion: reduce) { *, *::before, *::after { animation: none !important; transition: none !important; } }
</style>

<div class="shell" id="shell">
  <aside class="sidebar glass" id="sidebar"></aside>
  <div class="main">
    <div class="topbar">
      <button class="iconbtn burger" id="burger" aria-label="Abrir menú"></button>
      <div class="grow"><h1 id="ttl"></h1><div class="sub" id="sub"></div></div>
      <button class="iconbtn" id="theme" aria-label="Cambiar entre modo claro y oscuro"></button>
    </div>
    <div class="mockbar" id="mockbar"></div>
    <div id="view"></div>
  </div>
</div>
<div id="dlg"></div>
<div id="toast"></div>
<div id="drawer"></div>

<script>
'use strict';
const IC = {
  menu: '<path d="M4 6h16M4 12h16M4 18h16"/>', x: '<path d="M18 6 6 18M6 6l12 12"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
  moon: '<path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/>',
  down: '<path d="m6 9 6 6 6-6"/>', right: '<path d="m9 6 6 6-6 6"/>', left: '<path d="m15 18-6-6 6-6"/>',
  home: '<path d="M3 11 12 3l9 8v10H3z"/>', users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0M16 4.5a3.5 3.5 0 0 1 0 7M18 14.5a6.5 6.5 0 0 1 3.5 5.5"/>',
  receipt: '<path d="M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2zM9 8h6M9 12h6"/>', chart: '<path d="M4 20V10M10 20V4M16 20v-8M22 20H2"/>',
  file: '<path d="M14 3H6a1 1 0 0 0-1 1v16a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V8zM14 3v5h5"/>', help: '<circle cx="12" cy="12" r="9"/><path d="M9.5 9a2.5 2.5 0 1 1 3.5 2.3c-.7.4-1 1-1 1.7M12 17h.01"/>',
  book: '<path d="M4 5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2zM4 19V5"/>', check: '<path d="m5 12 5 5 9-10"/>',
  alert: '<path d="M12 3 2 20h20zM12 10v4M12 17.5h.01"/>', info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  out: '<path d="M9 4H5a1 1 0 0 0-1 1v14a1 1 0 0 0 1 1h4M16 8l4 4-4 4M20 12H9"/>', wallet: '<path d="M3 7h16a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2zM3 7V6a2 2 0 0 1 2-2h11M17 14h.01"/>',
  shield: '<path d="M12 3 4 6v6c0 5 3.5 8 8 9 4.5-1 8-4 8-9V6z"/>', cog: '<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M5 19l2-2M17 7l2-2"/>',
  filter: '<path d="M3 5h18l-7 8v6l-4-2v-4z"/>', ban: '<circle cx="12" cy="12" r="9"/><path d="m5.6 5.6 12.8 12.8"/>', minus: '<path d="M5 12h14"/>'
};
const ic = (n, c) => `<svg class="i ${c || ''}" viewBox="0 0 24 24" aria-hidden="true">${IC[n]}</svg>`;
const money = n => (n < 0 ? '−' : '') + '$' + String(Math.abs(Math.round(n))).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const STATUS = { PENDING: ['Pendiente', 'warning'], UNDER_REVIEW: ['En revisión', 'neutral'], OVERDUE: ['Vencida', 'danger'], PAID: ['Pagada', 'success'], CANCELLED: ['Cuota sin efecto', 'neutral'] };
const REASON_STAFF = { BILLING_ERROR: 'Error de facturación', CANCELLATION: 'Cancelación', LATE_FEE_ANNULMENT: 'Anulación de recargo', WITHDRAWAL: 'Baja de la inscripción', LATE_FEE_CORRECTION: 'Corrección de recargo' };
const REASON_STUDENT = { BILLING_ERROR: 'Corrección de la facturación', CANCELLATION: 'Cuota anulada', LATE_FEE_ANNULMENT: 'Se anuló un recargo', WITHDRAWAL: 'Baja de la inscripción', LATE_FEE_CORRECTION: 'Ajuste de recargo' };

const S = {
  role: 'adm', view: 'ficha', resp: 'ok', tab: 'estado', expanded: 'abr', alumnoSub: 'pagos', enrollOpen: true, ncOpen: false, ncExpanded: null,
  filterOpen: false, motivos: new Set(Object.keys({ BILLING_ERROR: 1, CANCELLATION: 1, LATE_FEE_ANNULMENT: 1, WITHDRAWAL: 1, LATE_FEE_CORRECTION: 1 })),
  pending: null, dlg: null, draft: null, drawer: false, bandejaDone: null,
  invoices: [
    { id: 'ene', kind: 'cuota', concept: 'Cuota mensual', period: 'ene 2026', due: '10/01/2026', total: 48000, out: 0, paidAmt: 0, status: 'CANCELLED', lines: [{ n: 1, d: 'Cuota mensual', a: 42000, max: 0 }, { n: 2, d: 'Seguro escolar', a: 6000, max: 0 }], number: 'FC-0000412', ncs: ['NC-0000118'] },
    { id: 'mar', kind: 'cuota', concept: 'Cuota mensual', period: 'mar 2026', due: '10/03/2026', total: 48000, out: 0, paidAmt: 48000, freeCredited: 6000, status: 'PAID', paidOn: '08/03/2026', method: 'Transferencia bancaria', lines: [{ n: 1, d: 'Cuota mensual', a: 42000, max: 42000 }, { n: 2, d: 'Seguro escolar', a: 6000, max: 0 }], number: 'FC-0000457', ncs: ['NC-0000102'] },
    { id: 'abr', kind: 'cuota', concept: 'Cuota mensual', period: 'abr 2026', due: '10/04/2026', total: 48000, out: 48000, paidAmt: 0, status: 'OVERDUE', discount: 'Beca de excelencia · cuota 2 de 3', lines: [{ n: 1, d: 'Cuota mensual', a: 42000, max: 42000, disc: 'Beca 20% · cuota 2 de 3' }, { n: 2, d: 'Seguro escolar', a: 6000, max: 6000 }], number: 'FC-0000503', ncs: [], lateFee: 'RC-0000045' },
    { id: 'rec', kind: 'recargo', concept: 'Recargo por mora', period: 'abr 2026', due: '10/04/2026', total: 2400, out: 2400, paidAmt: 0, status: 'OVERDUE', lines: [{ n: 1, d: 'Recargo por 12 días de mora', a: 2400, max: 2400 }], number: 'RC-0000045', ncs: [], parent: 'abr' },
    { id: 'may', kind: 'cuota', concept: 'Cuota mensual', period: 'may 2026', due: '10/05/2026', total: 48000, out: 48000, paidAmt: 0, status: 'UNDER_REVIEW', lines: [{ n: 1, d: 'Cuota mensual', a: 42000, max: 42000 }, { n: 2, d: 'Seguro escolar', a: 6000, max: 6000 }], number: 'FC-0000561', ncs: [], receipt: 'Subido el 09/05/2026 · $48.000' },
    { id: 'mat', kind: 'matricula', concept: 'Matrícula', period: '2027', due: '15/11/2026', total: 30000, out: 30000, paidAmt: 0, status: 'PENDING', discount: 'Promoción de cohorte 20%', lines: [{ n: 1, d: 'Matrícula 2027', a: 30000, max: 30000, disc: 'Promoción de cohorte 20%' }], number: 'FC-0000622', ncs: [] }
  ],
  ncs: [
    { num: 'NC-0000118', invNum: 'FC-0000412', inv: 'Cuota mensual · ene 2026', reason: 'CANCELLATION', date: '12/02/2026', offset: 48000, free: 0, by: 'Marcela Ibarra', auth: 'Rodolfo Fernández', lines: [['Cuota mensual', 42000], ['Seguro escolar', 6000]] },
    { num: 'NC-0000102', invNum: 'FC-0000457', inv: 'Cuota mensual · mar 2026', reason: 'BILLING_ERROR', date: '20/03/2026', offset: 0, free: 6000, by: 'Marcela Ibarra', auth: 'Rodolfo Fernández', lines: [['Seguro escolar', 6000]] },
    { num: 'NC-0000131', invNum: 'RC-0000031', inv: 'Recargo por mora · feb 2026', reason: 'LATE_FEE_ANNULMENT', date: '02/03/2026', offset: 1800, free: 0, by: 'Rodolfo Fernández', auth: 'Directo (director)', lines: [['Recargo por 9 días de mora', 1800]] }
  ]
};
const inv = id => S.invoices.find(i => i.id === id);
const invName = i => `${i.concept} · ${i.period}`;
const isDir = () => S.role === 'dir';
const $ = id => document.getElementById(id);
const payable = i => ['PENDING', 'OVERDUE'].includes(i.status);
const debt = () => S.invoices.filter(payable).reduce((s, i) => s + i.out, 0);
const pendingFor = id => S.pending && S.pending.invoiceId === id;

function navFor() {
  if (S.view === 'alumno') return { items: [['home', 'Inicio'], ['book', 'Mis cursos'], ['book', 'Mis carreras'], ['wallet', 'Pagos'], ['cog', 'Opciones']], active: 'Pagos' };
  if (isDir()) return { items: [['home', 'Inicio'], ['users', 'Alumnos'], ['users', 'Personal'], ['shield', 'Aprobaciones'], ['book', 'Gestión académica'], ['file', 'Esquemas de evaluación'], ['receipt', 'Facturación'], ['chart', 'Financiero']], active: S.view === 'bandeja' ? 'Aprobaciones' : 'Facturación' };
  return { items: [['home', 'Inicio'], ['users', 'Alumnos'], ['users', 'Personal'], ['receipt', 'Facturación'], ['chart', 'Financiero'], ['file', 'Constancias'], ['help', 'Solicitudes de asistencia'], ['book', 'Gestión académica']], active: 'Facturación' };
}
function navHtml(inDrawer) {
  const n = navFor();
  const items = n.items.map(([i, l]) => {
    const badge = l === 'Aprobaciones' && S.pending ? '<span class="ncount">1</span>' : '';
    return `<button class="navitem ${l === n.active ? 'active' : ''}" data-act="nav" data-l="${l}">${ic(i)}<span>${l}</span>${badge}</button>`;
  }).join('');
  return `<div class="brand"><div class="logo">AB</div><b>Instituto Bermejo</b></div><nav class="nav">${items}</nav><div class="spacer"></div><button class="navitem" data-act="nav" data-l="out">${ic('out')}<span>Cerrar sesión</span></button>`;
}

function renderChrome() {
  $('sidebar').innerHTML = navHtml();
  $('drawer').innerHTML = S.drawer ? `<div class="drawer-bg" data-act="drawer-close"></div><aside class="drawer">${navHtml(true)}</aside>` : '';
  $('burger').innerHTML = ic('menu');
  const dark = document.documentElement.dataset.theme === 'dark' || (!document.documentElement.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);
  $('theme').innerHTML = ic(dark ? 'sun' : 'moon');
  const titles = { ficha: ['Facturación', 'Estado de cuenta y comprobantes'], nc1: ['Nota de crédito', 'Paso 1 de 2 · importes'], nc2: ['Nota de crédito', 'Paso 2 de 2 · confirmación'], alumno: ['Pagos', 'Tus cuotas y movimientos'], bandeja: ['Aprobaciones', 'Pedidos esperando tu decisión'] };
  $('ttl').textContent = titles[S.view][0]; $('sub').textContent = titles[S.view][1];
  const views = [['ficha', 'Ficha del staff'], ['nc1', 'Nota de crédito'], ['alumno', 'Vista del alumno'], ['bandeja', 'Bandeja del director']];
  const respOpts = [['ok', 'Éxito (201, o 202 si pide el administrativo)'], ['bank', '409 comprobante en revisión'], ['late', '409 recargo en revisión'], ['changed', '409 la cuota cambió'], ['exceeds', '409 supera lo acreditable']];
  $('mockbar').innerHTML = `<b>Mockup</b>
    <div class="grp">Rol <button class="chip" aria-pressed="${S.role === 'adm'}" data-act="role" data-v="adm">Administrativo</button><button class="chip" aria-pressed="${S.role === 'dir'}" data-act="role" data-v="dir">Director</button></div>
    <div class="grp">Pantalla ${views.map(([v, l]) => `<button class="chip" aria-pressed="${S.view === v || (v === 'nc1' && S.view === 'nc2')}" data-act="view" data-v="${v}">${l}</button>`).join('')}</div>
    <div class="grp">Respuesta del servidor <select class="msel" id="resp" aria-label="Respuesta simulada del servidor">${respOpts.map(([v, l]) => `<option value="${v}" ${S.resp === v ? 'selected' : ''}>${l}</option>`).join('')}</select></div>
    ${S.pending || S.invoices.some(i => i.status === 'CANCELLED' && i.id === 'abr') ? '<button class="chip" data-act="reset">Reiniciar datos</button>' : ''}`;
}

function toast(kind, msg, small) {
  $('toast').innerHTML = `<div class="toast ${kind}" role="status">${ic(kind === 'success' ? 'check' : 'alert')}<div>${msg}${small ? `<small>${small}</small>` : ''}</div></div>`;
  clearTimeout(toast.t); toast.t = setTimeout(() => { $('toast').innerHTML = ''; }, 6500);
}

function pillFor(i) {
  let [l, t] = STATUS[i.status]; if (i.status === 'CANCELLED' && i.kind === 'recargo') l = 'Recargo anulado';
  const base = `<span class="pill ${t}">${l}</span>`;
  return pendingFor(i.id) ? base + ' <span class="pill warning"><span class="dot"></span>Autorización pendiente</span>' : base;
}

function actionsFor(i) {
  const p = pendingFor(i.id);
  const dir = isDir();
  if (p) {
    return `<span class="hint">${ic('info')} Pedido de ${esc(p.by)} enviado el ${p.date}. La cuota sigue vigente hasta que lo autorice la dirección.</span>
      ${isDir() ? '<button class="link" data-act="go-bandeja">Ver en la bandeja del director</button>' : ''}
      ${p.byRole === S.role ? '<button class="btn outline sm" data-act="withdraw">Retirar pedido</button>' : ''}`;
  }
  if (i.status === 'CANCELLED') return '<span class="hint">La cuota quedó sin efecto. No admite más acciones.</span>';
  if (S.pending) {
    const tp = 'Ya hay un pedido pendiente de autorización en otra cuota de este alumno. Resolvelo primero.';
    return `<span class="tip" tabindex="0" data-tip="${tp}"><button class="btn outline sm is-disabled">Emitir nota de crédito</button></span><span class="tip" tabindex="0" data-tip="${tp}"><button class="btn outline dangertxt sm is-disabled">Cancelar cuota</button></span>`;
  }
  const review = i.status === 'UNDER_REVIEW';
  const paid = i.status === 'PAID';
  const cancelLabel = i.kind === 'recargo' ? 'Anular recargo' : 'Cancelar cuota';
  let cancelBtn;
  if (paid) cancelBtn = `<span class="hint">Una cuota pagada no se cancela: para devolver un importe se emite una nota de crédito.</span>`;
  else if (review) cancelBtn = `<span class="tip" tabindex="0" data-tip="Tiene un comprobante de transferencia esperando revisión. Resolvelo antes de cancelar."><button class="btn outline dangertxt sm is-disabled">${cancelLabel}</button></span>`;
  else cancelBtn = `<button class="btn outline dangertxt sm" data-act="cancel-open" data-id="${i.id}">${ic('ban')}${cancelLabel}</button>`;
  let ncBtn = '';
  if (i.kind !== 'recargo') {
    ncBtn = review
      ? `<span class="tip" tabindex="0" data-tip="Tiene un comprobante de transferencia esperando revisión."><button class="btn outline sm is-disabled">Emitir nota de crédito</button></span>`
      : `<button class="btn outline sm" data-act="nc-open" data-id="${i.id}">Emitir nota de crédito</button>`;
  }
  const rv = review ? '<button class="link" data-act="tab-receipts">Revisar en Comprobantes</button>' : '';
  return `${ncBtn}${cancelBtn}${rv}`;
}

function detailHtml(i) {
  const lines = i.lines.map(l => `<span>${esc(l.d)}${l.disc ? `<br><small class="muted">${esc(l.disc)}</small>` : ''}</span><span class="amtc">${money(l.a)}</span>`).join('');
  const myNcs = S.ncs.filter(n => i.ncs.includes(n.num));
  const evts = [];
  if (i.status === 'PAID') evts.push(`<div class="evt"><div class="r"><b class="amt">${money(i.paidAmt)}</b><span>${i.method}</span><span class="muted">${i.paidOn}</span></div><small>Registrado por Marcela Ibarra</small></div>`);
  if (i.receipt) evts.push(`<div class="evt"><div class="r"><b>Comprobante en revisión</b><span class="pill neutral">En revisión</span></div><small>${i.receipt}</small></div>`);
  myNcs.forEach(n => evts.push(`<div class="evt"><div class="r"><b class="amt">${money(n.offset + n.free)}</b><span>Nota de crédito ${n.num}</span></div><small>${REASON_STAFF[n.reason]} · ${n.date}</small></div>`));
  if (i.lateFee && S.invoices.find(x => x.id === 'rec').status !== 'CANCELLED') evts.push(`<div class="evt"><div class="r"><b>Recargo vivo ${i.lateFee}</b><span class="amt">${money(2400)}</span></div><small>Se anula junto con la cuota</small></div>`);
  return `<div class="dgrid">
    <div><p class="subh">Renglones</p><div class="lines">${lines}<span class="tot">Total</span><span class="tot amtc">${money(i.total)}</span><span class="meta">${i.number} · vence ${i.due}</span></div></div>
    <div><p class="subh">Pagos y notas</p><div class="stack" style="gap:8px">${evts.join('') || '<span class="hint">Sin pagos ni notas de crédito.</span>'}</div></div>
    <div class="actbar">${actionsFor(i)}</div></div>`;
}

function rowsHtml() {
  return S.invoices.map(i => {
    const open = S.expanded === i.id;
    const amount = i.status === 'PAID' ? `<span class="amt success">${money(i.total)}</span>` : i.status === 'CANCELLED' ? `<span class="amt muted" style="text-decoration:line-through">${money(i.total)}</span>` : `<span class="amt ${i.status === 'OVERDUE' ? 'danger' : ''}">${money(i.out)}</span>`;
    return `<tr class="row ${open ? 'open' : ''}" data-act="toggle-inv" data-id="${i.id}">
      <td class="c-pl concept"><b>${esc(i.concept)}</b><small>${i.period}${i.kind === 'recargo' ? ' · nota de débito' : ''}</small></td>
      <td class="muted">${i.due}</td><td class="muted">${i.paidOn || '—'}</td><td class="num">${amount}</td><td>${pillFor(i)}</td>
      <td class="c-pr"><button class="chev" aria-expanded="${open}" aria-label="Ver detalle de ${esc(invName(i))}">${ic('down')}</button></td></tr>
      ${open ? `<tr class="detail"><td colspan="6">${detailHtml(i)}</td></tr>` : ''}`;
  }).join('');
}
function cardsHtml() {
  return S.invoices.map(i => {
    const open = S.expanded === i.id;
    return `<div class="mcard" data-act="toggle-inv" data-id="${i.id}"><div class="top"><div class="concept"><b>${esc(i.concept)}</b><small>${i.period} · vence ${i.due}</small></div>${pillFor(i)}</div>
      <div class="bot"><span class="amt">${money(i.status === 'PAID' ? i.total : i.out || i.total)}</span><span class="chev" aria-expanded="${open}">${ic('down')}</span></div>
      ${open ? `<div class="stack" data-stop="1" style="gap:12px">${detailInner(i)}</div>` : ''}</div>`;
  }).join('');
}
function detailInner(i) { return detailHtml(i).replace('class="dgrid"', 'class="dgrid" style="grid-template-columns:minmax(0,1fr)"'); }

function ncTableHtml() {
  const list = S.ncs.filter(n => S.motivos.has(n.reason));
  const all = Object.keys(REASON_STAFF);
  const filterOn = S.motivos.size < 5;
  const pop = S.filterOpen ? `<div class="fpop" data-stop="1"><label><input class="check" type="checkbox" data-act="f-all" ${S.motivos.size === 5 ? 'checked' : ''}> Seleccionar todo</label><hr>${all.map(k => `<label><input class="check" type="checkbox" data-act="f-one" data-k="${k}" ${S.motivos.has(k) ? 'checked' : ''}> ${REASON_STAFF[k]}</label>`).join('')}</div>` : '';
  if (!S.ncs.length) return `<div class="empty"><b>Sin notas de crédito</b><p>Si se anula una cuota o se corrige un importe, va a aparecer acá.</p></div>`;
  const dest = n => n.free > 0 ? `<span class="pill accent">Crédito a favor</span>` : `<span class="pill neutral">Reduce deuda</span>`;
  const rows = list.map(n => {
    const open = S.ncExpanded === n.num;
    return `<tr class="row ${open ? 'open' : ''}" data-act="toggle-nc" data-n="${n.num}"><td class="c-pl concept"><b>${n.num}</b><small>${n.date}</small></td><td>${esc(n.inv)}</td><td>${REASON_STAFF[n.reason]}</td><td>${dest(n)}</td><td class="num"><b class="amt">${money(n.offset + n.free)}</b></td><td class="c-pr"><button class="chev" aria-expanded="${open}" aria-label="Ver renglones de ${n.num}">${ic('down')}</button></td></tr>
      ${open ? `<tr class="detail"><td colspan="6"><div class="dgrid"><div><p class="subh">Renglones acreditados</p><div class="lines">${n.lines.map(l => `<span>${esc(l[0])}</span><span class="amtc">${money(l[1])}</span>`).join('')}</div></div><div><p class="subh">Quién intervino ${'<span class="anno">campo a crear</span>'}</p><div class="lines"><span class="muted">Pedida por</span><span class="amtc">${n.by}</span><span class="muted">Autorizada por</span><span class="amtc">${n.auth}</span></div></div></div></td></tr>` : ''}`;
  }).join('');
  const cards = list.map(n => `<div class="mcard"><div class="top"><div class="concept"><b>${n.num}</b><small>${esc(n.inv)}</small></div><b class="amt">${money(n.offset + n.free)}</b></div><div class="bot"><span>${REASON_STAFF[n.reason]} · ${n.date}</span>${dest(n)}</div></div>`).join('');
  return `<div class="tbl-resp"><div class="tscroll"><table style="min-width:640px"><thead><tr><th class="c-pl">Número</th><th>Cuota</th><th class="th-rel"><button class="thf ${filterOn ? 'on' : ''}" data-act="f-toggle" aria-haspopup="true" aria-expanded="${S.filterOpen}">Motivo ${ic('filter')}</button>${pop}</th><th>Efecto</th><th class="num">Total</th><th class="c-pr"></th></tr></thead><tbody>${rows || '<tr><td colspan="6"><div class="empty"><b>Ningún resultado</b><p>Probá con otro filtro de motivo.</p></div></td></tr>'}</tbody></table></div><div class="cards">${cards}</div></div>`;
}

function viewFicha() {
  const banner = S.pending ? `<div class="alert" role="status"><div class="aico">${ic('alert')}</div><div class="atxt"><b>Pedido enviado, todavía no se aplicó</b>${esc(S.pending.label)} sigue vigente hasta que lo autorice el director.</div><div class="aact">${isDir() ? '<button class="btn outline sm" data-act="go-bandeja">Ver en la bandeja del director</button>' : ''}${S.pending.byRole === S.role ? '<button class="btn outline sm" data-act="withdraw">Retirar pedido</button>' : ''}</div></div>` : '';
  const students = `<div class="glass studentcard"><div><div class="nm">Suárez, Valentina</div><div class="muted">DNI 41.256.890</div></div>
    <div class="acts">${S.ncs.reduce((a, n) => a + n.free, 0) > 0 ? `<div class="debt"><small>Saldo a favor</small><b style="color:var(--success-ink)">${money(S.ncs.reduce((a, n) => a + n.free, 0))}</b></div>` : ''}<div class="debt"><small>Deuda</small><b>${money(debt())}</b></div><button class="btn gradient">${ic('wallet')}Cobrar en efectivo</button><button class="btn outline">Cambiar alumno</button></div></div>`;
  const enroll = `<div class="glass enroll"><button class="head" data-act="toggle-enroll" aria-expanded="${S.enrollOpen}"><div class="grow"><b>Carrera: Tecnicatura en Diseño Gráfico</b><small>Desde 01/03/2026</small></div><span class="pill danger">En mora</span><span class="chev" aria-expanded="${S.enrollOpen}">${ic('down')}</span></button>
    ${S.enrollOpen ? `<div class="body tbl-resp"><div class="tscroll"><table style="min-width:760px"><thead><tr><th class="c-pl">Concepto</th><th>Vencimiento</th><th>Fecha de pago</th><th class="num">Importe</th><th>Estado</th><th class="c-pr"></th></tr></thead><tbody>${rowsHtml()}</tbody></table></div><div class="cards">${cardsHtml()}</div></div>` : ''}</div>`;
  const ncs = `<div class="glass sect"><button class="head" data-act="toggle-ncs" aria-expanded="${S.ncOpen}"><div class="grow"><b>Notas de crédito del alumno · ${S.ncs.length}</b></div><span class="chev" aria-expanded="${S.ncOpen}">${ic('down')}</span></button>${S.ncOpen ? `<div class="body">${ncTableHtml()}</div>` : ''}</div>`;
  const receiptsStub = `<div class="glass empty"><b>Comprobantes pendientes</b><p>La bandeja de comprobantes no cambia. Acá se resuelven los que bloquean una cancelación.</p></div>`;
  return `<div class="view"><div class="tabs" id="tabs" role="tablist"><span class="slider" id="slider"></span><button role="tab" aria-selected="${S.tab === 'estado'}" data-act="tab-estado">Estado de cuenta</button><button role="tab" aria-selected="${S.tab === 'comp'}" data-act="tab-receipts">Comprobantes · 1</button></div>
  ${S.tab === 'estado' ? banner + students + enroll + ncs + '<div><span class="anno">Mockup: las acciones entran por un slot en el detalle de la cuota; hoy la fila solo se expande si hay pagos, notas o comprobantes</span></div>' : receiptsStub}</div>`;
}

function moveSlider() {
  const t = $('tabs'); if (!t) return;
  const sel = t.querySelector('[aria-selected="true"]'), s = $('slider');
  s.style.width = sel.offsetWidth + 'px'; s.style.transform = `translateX(${sel.offsetLeft}px)`;
}

function render() {
  renderChrome();
  const v = { ficha: viewFicha, nc1: viewNc1, nc2: viewNc2, alumno: viewAlumno, bandeja: viewBandeja }[S.view];
  $('view').innerHTML = v();
  moveSlider(); renderDlg();
}

function ncReasonOf(i) { return i.kind === 'recargo' ? 'LATE_FEE_ANNULMENT' : 'BILLING_ERROR'; }

function openCancel(id) {
  const i = inv(id);
  S.dlg = { id, reason: i.kind === 'recargo' ? 'LATE_FEE_ANNULMENT' : 'BILLING_ERROR', just: (S.kept && S.kept[id]) || '', err: null, loading: false };
  renderDlg();
}
function effectsFor(i, reason) {
  const e = ['Se emite una nota de crédito por todo lo pendiente de la cuota.', 'La cuota queda sin efecto. Sus renglones no se modifican.'];
  if (i.kind === 'recargo') return ['Se emite una nota de crédito por el recargo.', 'El recargo deja de contar en la deuda del alumno.', 'La cuota que lo originó no cambia.'];
  e.push('Los recargos vivos de la cuota se anulan en la misma operación.');
  e.push('Si la cuota usó un descuento, se devuelve su consumo.');
  return e;
}
function renderDlg() {
  const d = S.dlg; const host = $('dlg');
  if (!d) { host.innerHTML = ''; return; }
  const i = inv(d.id), recargo = i.kind === 'recargo';
  const title = recargo ? `Anular recargo · ${i.period}` : `Cancelar cuota · ${i.period}`;
  const adm = !isDir();
  const cards = recargo ? '' : `<div class="field"><span class="lbl" id="lblm">Motivo <span class="tip tipico" tabindex="0" data-tip="Define si la cuota se puede volver a emitir. Elegí con cuidado: no se cambia después.">?</span></span>
    <div class="reasons" role="radiogroup" aria-labelledby="lblm">
      <button class="reasoncard" role="radio" aria-checked="${d.reason === 'BILLING_ERROR'}" data-act="dlg-reason" data-v="BILLING_ERROR"><b>Error de facturación</b><span>La cuota se emitió mal. Se puede volver a emitir.</span></button>
      <button class="reasoncard" role="radio" aria-checked="${d.reason === 'CANCELLATION'}" data-act="dlg-reason" data-v="CANCELLATION"><b>Cancelación</b><span>La cuota ya no corresponde. No se vuelve a emitir.</span></button></div></div>`;
  const matric = i.kind === 'matricula' && d.reason === 'BILLING_ERROR' ? `<div class="notice warning">${ic('alert')}<div><b>Antes de reemitir la matrícula:</b> el descuento puede no aplicarse si ya hay otra matrícula emitida ese año. Avisale a la dirección.</div></div>` : '';
  const role = adm ? `<div class="notice warning">${ic('info')}<div><b>Necesita autorización de la dirección.</b> La cuota sigue vigente hasta que la apruebe.</div></div>` : `<div class="notice neutral">${ic('info')}<div>Como director, se aplica de inmediato. No se puede deshacer.</div></div>`;
  const errs = {
    bank: ['PENDING_BANK_TRANSFER_ON_INVOICE', 'La cuota tiene un comprobante de transferencia esperando revisión.', 'No se canceló nada. Resolvé el comprobante y volvé a intentar.', '<button class="btn outline sm" data-act="tab-receipts-close">Revisar en Comprobantes</button>'],
    late: ['LATE_FEE_UNDER_PAYMENT_REVIEW', 'El recargo RC-0000045 tiene un comprobante en revisión.', 'No se puede cancelar la cuota hasta que se decida. No se canceló nada, tampoco los otros recargos.', '<button class="btn outline sm" data-act="tab-receipts-close">Revisar en Comprobantes</button>'],
    changed: ['ILLEGAL_INVOICE_PAYMENT_STATUS_TRANSITION', 'La cuota cambió y ya no se puede cancelar.', 'Puede que se haya pagado o tenga pagos. Recargá la cuota para ver su estado actual.', '<button class="btn outline sm" data-act="dlg-reload">Recargar la cuota</button>']
  };
  const er = d.err ? errs[d.err] : null;
  const errHtml = er ? `<div class="violations" role="alert"><b>${er[1]}</b><span>${er[2]}</span><span class="vcode">${er[0]}</span><div class="vact">${er[3]}</div></div>` : '';
  const cta = adm ? 'Enviar a autorización' : (recargo ? 'Anular recargo' : 'Cancelar cuota');
  const ok = d.just.trim().length > 0 && d.just.length <= 1000;
  host.innerHTML = `<div class="dlg-bg" data-act="dlg-bg"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dt">
    <h3 id="dt">${title}</h3>
    <div class="who">${invName(i)} · ${i.number} · ${money(i.out)} pendiente${i.status === 'OVERDUE' ? ' · vencida' : ''}</div>
    ${cards}
    <div class="field"><label for="just">Justificación · obligatoria</label><textarea class="textarea" id="just" maxlength="1100" placeholder="Contá por qué se cancela. Queda en el registro de auditoría.">${esc(d.just)}</textarea><span class="counter ${d.just.length > 1000 ? 'over' : ''}" id="cnt">${d.just.length} / 1000</span></div>
    ${matric}
    <div class="field"><span class="lbl">Qué va a pasar <span class="anno">endpoint a crear: vista previa de efectos</span></span><ul class="effects">${effectsFor(i, d.reason).map(t => `<li><i></i><span>${t}</span></li>`).join('')}</ul></div>
    ${role}${errHtml}
    <div class="dfoot"><button class="btn outline" data-act="dlg-close">Descartar</button><button class="btn destructive ${ok ? '' : 'is-disabled'}" id="dcta" data-act="dlg-submit" ${d.loading ? 'disabled' : ''}>${d.loading ? '<span class="spin"></span>' : ''}${cta}</button></div></div></div>`;
}

function applyCancelled(id, byDirector) {
  const i = inv(id); const reason = (S.dlg && S.dlg.id === id) ? S.dlg.reason : (S.pending ? S.pending.reason : 'BILLING_ERROR');
  const num = 'NC-0000140';
  i.status = 'CANCELLED'; i.ncs.push(num);
  const rec = inv('rec'); if (i.kind === 'cuota' && i.lateFee && rec.status !== 'CANCELLED') { rec.status = 'CANCELLED'; rec.ncs.push('NC-0000141'); S.ncs.unshift({ num: 'NC-0000141', invNum: 'RC-0000045', inv: 'Recargo por mora · abr 2026', reason: 'LATE_FEE_ANNULMENT', date: '24/10/2026', offset: 2400, free: 0, by: 'Marcela Ibarra', auth: byDirector ? 'Directo (director)' : 'Rodolfo Fernández', lines: [['Recargo por 12 días de mora', 2400]] }); }
  S.ncs.unshift({ num, invNum: i.number, inv: invName(i), reason: i.kind === 'recargo' ? 'LATE_FEE_ANNULMENT' : reason, date: '24/10/2026', offset: i.total, free: 0, by: byDirector ? 'Rodolfo Fernández' : 'Marcela Ibarra', auth: byDirector ? 'Directo (director)' : 'Rodolfo Fernández', lines: i.lines.map(l => [l.d, l.a]) });
  return reason;
}

function submitCancel() {
  const d = S.dlg; if (!d || d.loading || !d.just.trim() || d.just.length > 1000) return;
  d.loading = true; renderDlg();
  setTimeout(() => {
    const map = { bank: 'bank', late: 'late', changed: 'changed', exceeds: 'changed' };
    if (map[S.resp]) { d.loading = false; d.err = map[S.resp]; renderDlg(); return; }
    const i = inv(d.id);
    if (!isDir()) {
      S.pending = { invoiceId: d.id, type: 'cancel', reason: d.reason, label: invName(i), by: 'Marcela Ibarra', byRole: 'adm', date: '24/10/2026', just: d.just };
      S.dlg = null; render();
      toast('warning', 'Pedido enviado. Todavía no se aplicó.', 'La cuota sigue vigente hasta que lo autorice el director.');
    } else {
      const hadDisc = !!i.discount; const reason = d.reason; S.dlg = null;
      applyCancelled(d.id, true); render();
      const msg = i.kind === 'recargo' ? 'Recargo anulado.' : reason === 'BILLING_ERROR' ? 'Cuota sin efecto. Ya se puede volver a emitir.' : 'Cuota sin efecto. Esta cuota no se vuelve a emitir.';
      toast('success', msg, 'Nota de crédito NC-0000140.' + (hadDisc && i.kind !== 'recargo' ? ` Se devolvió el consumo del descuento (${i.discount}).` : ''));
    }
  }, 700);
}

function startNc(id) {
  const i = inv(id);
  S.draft = { id, just: i.status === 'PAID' ? '' : 'Se cobró de más el seguro escolar.', amounts: i.lines.map(l => (i.status !== 'PAID' && l.n === 2) ? l.max : 0), err: null, loading: false };
  S.view = 'nc1'; render(); window.scrollTo(0, 0);
}
function ncCalc() {
  const d = S.draft, i = inv(d.id), paid = i.status === 'PAID';
  const total = d.amounts.reduce((a, b) => a + b, 0);
  const over = i.lines.map((l, k) => d.amounts[k] > l.max);
  const equalsDebt = !paid && total > 0 && total === i.out;
  const refundMax = paid ? i.paidAmt - (i.freeCredited || 0) : Infinity;
  const overAll = paid && total > refundMax;
  const blocked = total === 0 || over.some(Boolean) || equalsDebt || overAll || d.just.trim().length === 0 || d.just.length > 1000;
  return { total, over, equalsDebt, paid, blocked, overAll, i };
}
function blockReason(c) {
  if (c.total === 0) return 'Ingresá al menos un importe.';
  if (c.over.some(Boolean)) return 'Hay un importe que supera el máximo.';
  if (c.equalsDebt) return 'Cubre toda la deuda: usá Cancelar cuota.';
  if (c.overAll) return 'Supera lo pagado.';
  if (S.draft.just.trim().length === 0) return 'Falta la justificación.';
  return '';
}
function ncSummaryHtml() {
  const c = ncCalc(), i = c.i;
  const rows = c.paid
    ? `<div class="sumrow"><span>Crédito a favor hoy</span><span>${money(i.freeCredited || 0)}</span></div><div class="sumrow"><span>Crédito a favor después</span><span>${money((i.freeCredited || 0) + c.total)}</span></div>`
    : `<div class="sumrow"><span>Deuda de la cuota hoy</span><span>${money(i.out)}</span></div><div class="sumrow"><span>Deuda de la cuota después</span><span>${money(i.out - c.total)}</span></div>`;
  const msg = c.equalsDebt ? `<div class="notice danger">${ic('alert')}<div>Esa nota cubre toda la deuda. Para dejar la cuota sin efecto usá <button class="link" data-act="nc-to-cancel">Cancelar cuota</button>.</div></div>` : c.overAll ? `<div class="notice danger">${ic('alert')}<div>El importe supera lo que se pagó y todavía no se acreditó.</div></div>` : '';
  return `<div class="sumrow"><span>Efecto ${'<span class="tip tipico" tabindex="0" data-tip="' + (c.paid ? 'La cuota está pagada: queda como crédito a favor en la cuenta del alumno. No es una devolución de dinero.' : 'La cuota está impaga: la nota reduce lo que debe.') + '">?</span>'}</span><span>${c.paid ? 'Crédito a favor' : 'Reduce la deuda'}</span></div>${rows}<div class="sumtot"><span>Total de la nota</span><span>${money(c.total)}</span></div>${msg}`;
}
function viewNc1() {
  const d = S.draft, i = inv(d.id), c = ncCalc();
  const reason = ncReasonOf(i);
  const lineRows = i.lines.map((l, k) => `<tr><td class="c-pl concept"><b>${esc(l.d)}</b><small>${l.disc ? esc(l.disc) : 'Renglón ' + l.n}</small></td><td class="num">${money(l.a)}</td><td class="num">${money(l.max)}</td><td class="c-pr">${l.max === 0 ? '<span class="hint">Ya acreditado' + (i.ncs[0] ? ' · ' + i.ncs[0] : '') + '</span>' : ''}<input class="input amount" id="am${k}" inputmode="numeric" data-k="${k}" value="${d.amounts[k] ? String(d.amounts[k]).replace(/\B(?=(\d{3})+(?!\d))/g, '.') : ''}" placeholder="$0" aria-label="Importe a acreditar de ${esc(l.d)}" ${l.max === 0 ? 'hidden' : ''}><div class="lerr" id="le${k}"></div></td></tr>`).join('');
  const lineCards = i.lines.map((l, k) => `<div class="mcard"><div class="top"><div class="concept"><b>${esc(l.d)}</b><small>Importe ${money(l.a)} · máximo ${money(l.max)}</small></div></div><input class="input" data-k="${k}" data-m="1" inputmode="numeric" value="${d.amounts[k] || ''}" placeholder="A acreditar $0" aria-label="Importe a acreditar de ${esc(l.d)}" ${l.max === 0 ? 'disabled' : ''}><div class="lerr" data-lem="${k}"></div></div>`).join('');
  const err = d.err ? ({
    bank: ['PENDING_BANK_TRANSFER_ON_INVOICE', 'La cuota tiene un comprobante esperando revisión.', 'No se emitió nada. Resolvelo y volvé a intentar.', '<button class="btn outline sm" data-act="tab-receipts">Revisar en Comprobantes</button>'],
    changed: ['CREDIT_NOTE_DISTRIBUTION_MISMATCH', 'La cuota cambió mientras armabas la nota.', 'Los importes pueden haber quedado desactualizados. Recargá la cuota y volvé a cargarlos.', '<button class="btn outline sm" data-act="nc-reload">Recargar la cuota</button>'],
    exceeds: ['CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT', 'La nota supera lo que se puede acreditar.', 'Alguien acreditó un importe antes. Recargá la cuota para ver el máximo vigente.', '<button class="btn outline sm" data-act="nc-reload">Recargar la cuota</button>']
  })[d.err] : null;
  const errHtml = err ? `<div class="violations" role="alert"><b>${err[1]}</b><span>${err[2]}</span><span class="vcode">${err[0]}</span><div class="vact">${err[3]}</div></div>` : '';
  return `<div class="view"><button class="back" data-act="nc-back">${ic('left')} Volver a Suárez, Valentina</button>
  ${stepper(1)}
  <div class="grid-aside"><div class="glass panel"><h2>${invName(i)} <span class="muted" style="font-weight:500;font-size:13px">· ${i.number}</span></h2>
    <div class="field"><label for="mot">Motivo ${'<span class="tip tipico" tabindex="0" data-tip="Las notas de crédito del staff corrigen un error de facturación. Para cancelar una cuota completa se usa Cancelar cuota.">?</span>'}</label><input class="input" id="mot" readonly value="${REASON_STAFF[reason]}"></div>
    <div class="field"><label for="njust">Justificación · obligatoria</label><textarea class="textarea" id="njust" maxlength="1100" placeholder="Contá qué se corrige. Queda en el registro de auditoría.">${esc(d.just)}</textarea><span class="counter" id="ncnt">${d.just.length} / 1000</span></div>
    <div class="field"><span class="lbl">Importes por renglón <span class="anno">endpoint a crear: máximo acreditable por renglón</span></span>
      <div class="tbl-resp"><div class="tscroll"><table style="min-width:560px"><thead><tr><th class="c-pl">Renglón</th><th class="num">Importe</th><th class="num">Máximo</th><th class="num c-pr">A acreditar</th></tr></thead><tbody>${lineRows}</tbody></table></div><div class="cards">${lineCards}</div></div></div>
    ${errHtml}</div>
  <div class="glass panel asidepanel" id="nsum" style="position:sticky;top:20px"><h2>Resumen</h2><div id="nsumbody" class="stack" style="gap:10px">${ncSummaryHtml()}</div>${isDir() ? '' : `<div class="notice warning">${ic('info')}<div>Necesita autorización de la dirección.</div></div>`}<button class="btn gradient deskcta" id="ncta" data-act="nc-next" ${c.blocked ? 'disabled' : ''}>Revisar la nota</button></div></div>
  <div class="glass stickybar"><div><small class="muted">Total</small><br><b id="stot">${money(c.total)}</b><small class="why" id="swhy">${blockReason(c)}</small></div><button class="btn gradient" id="stcta" data-act="nc-next" ${c.blocked ? 'disabled' : ''}>Revisar la nota</button></div></div>`;
}
function stepper(n) {
  const s = (k, l) => `<div class="step ${n === k ? 'active' : n > k ? 'done' : ''}"><span class="sn">${n > k ? ic('check') : k}</span>${l}</div>`;
  return `<div class="stepper">${s(1, 'Importes')}<span class="stepline"></span>${s(2, 'Confirmar')}</div>`;
}
function updateNcLive() {
  const c = ncCalc();
  if ($('nsumbody')) $('nsumbody').innerHTML = ncSummaryHtml();
  $('stot') && ($('stot').textContent = money(c.total));
  ['ncta', 'stcta'].forEach(id => { const b = $(id); if (b) b.disabled = c.blocked; });
  const sw = $('swhy'); if (sw) sw.textContent = blockReason(c);
  c.i.lines.forEach((l, k) => {
    const msg = c.over[k] ? `Supera el máximo de ${money(l.max)}.` : '';
    const e = $('le' + k); if (e) e.textContent = msg;
    const m = document.querySelector(`[data-lem="${k}"]`); if (m) m.textContent = msg;
    [document.getElementById('am' + k), document.querySelector(`input[data-m="1"][data-k="${k}"]`)].forEach(inp => inp && inp.classList.toggle('bad', !!c.over[k]));
  });
  const cnt = $('ncnt'); if (cnt) { cnt.textContent = `${S.draft.just.length} / 1000`; cnt.classList.toggle('over', S.draft.just.length > 1000); }
}
function viewNc2() {
  const d = S.draft, c = ncCalc(), i = c.i, adm = !isDir();
  const hoyL = c.paid ? i.freeCredited || 0 : i.out, nuevoL = c.paid ? hoyL + c.total : hoyL - c.total;
  const rows = [
    [c.paid ? 'Crédito a favor del alumno' : 'Deuda de la cuota', hoyL, nuevoL, c.paid ? c.total : -c.total],
  ];
  const lineList = i.lines.map((l, k) => d.amounts[k] ? `<span>${esc(l.d)}</span><span class="amtc">${money(d.amounts[k])}</span>` : '').join('');
  const err = d.err ? ({ bank: 'La cuota tiene un comprobante esperando revisión (PENDING_BANK_TRANSFER_ON_INVOICE).', changed: 'La cuota cambió mientras confirmabas (CREDIT_NOTE_DISTRIBUTION_MISMATCH).', exceeds: 'La nota supera lo que se puede acreditar (CREDIT_NOTE_EXCEEDS_CREDITABLE_AMOUNT).' })[d.err] : null;
  return `<div class="view"><button class="back" data-act="nc-edit">${ic('left')} Volver a editar los importes</button>${stepper(2)}
  <div class="glass panel"><h2>Así queda la cuota</h2>
    <div class="cmp"><span class="ch hd-sm"></span><span class="ch hd-sm">Hoy</span><span class="ch hd-sm">Nuevo</span><span class="ch hd-sm">Diferencia</span>
    ${rows.map(r => `<span class="cl">${r[0]}</span><span class="cv" data-l="Hoy">${money(r[1])}</span><span class="cv" data-l="Nuevo">${money(r[2])}</span><span class="diff" data-l="Diferencia">${r[3] > 0 ? '+' : ''}${money(r[3])}</span>`).join('')}
    <span class="cl">Estado de la cuota</span><span class="cv" data-l="Hoy">${STATUS[i.status][0]}</span><span class="cv" data-l="Nuevo">${STATUS[i.status][0]}</span><span class="cv muted" data-l="Diferencia">Sin cambios</span></div>
    <div class="lines" style="max-width:420px"><span class="subh" style="grid-column:1/-1;margin:6px 0 0">Renglones acreditados</span>${lineList}<span class="tot">Total de la nota</span><span class="tot amtc">${money(c.total)}</span></div>
    <div class="field"><span class="lbl">Justificación</span><div class="hint" style="color:var(--ink-soft)">${esc(d.just)}</div></div>
    <div class="notice neutral">${ic('info')}<div>${c.paid ? 'Queda como crédito a favor en la cuenta del alumno. No es una devolución de dinero.' : 'La nota reduce lo que debe el alumno en esta cuota.'} La nota de crédito no se puede deshacer.</div></div>
    ${adm ? `<div class="notice warning">${ic('info')}<div><b>Necesita autorización de la dirección.</b> No se aplica hasta que la apruebe.</div></div>` : ''}
    ${err ? `<div class="violations" role="alert"><b>${err}</b><div class="vact"><button class="btn outline sm" data-act="nc-reload">Recargar la cuota</button></div></div>` : ''}
    <div class="row-between"><button class="btn outline" data-act="nc-edit">Volver a editar</button><button class="btn gradient" data-act="nc-submit" ${d.loading ? 'disabled' : ''}>${d.loading ? '<span class="spin"></span>' : ''}${adm ? 'Enviar a autorización' : 'Emitir nota de crédito'}</button></div></div></div>`;
}
function submitNc() {
  const d = S.draft; if (d.loading) return; d.loading = true; render();
  setTimeout(() => {
    d.loading = false;
    if (['bank', 'late'].includes(S.resp)) { d.err = 'bank'; render(); return; }
    if (['changed', 'exceeds'].includes(S.resp)) { d.err = S.resp; render(); return; }
    const c = ncCalc(), i = c.i;
    if (!isDir()) {
      S.pending = { just: d.just, detail: i.lines.map((l, k) => d.amounts[k] ? `${l.d}: ${money(d.amounts[k])}` : '').filter(Boolean).join(' · '), invoiceId: i.id, type: 'nc', label: `La nota de crédito de ${money(c.total)} sobre ${invName(i)}`, by: 'Marcela Ibarra', byRole: 'adm', date: '24/10/2026', reason: 'BILLING_ERROR' };
      S.view = 'ficha'; S.draft = null; render(); toast('warning', 'Pedido enviado. Todavía no se aplicó.', 'La nota de crédito se emite cuando la autorice el director.');
    } else {
      S.ncs.unshift({ num: 'NC-0000142', invNum: i.number, inv: invName(i), reason: 'BILLING_ERROR', date: '24/10/2026', offset: c.paid ? 0 : c.total, free: c.paid ? c.total : 0, by: 'Rodolfo Fernández', auth: 'Directo (director)', lines: i.lines.map((l, k) => [l.d, d.amounts[k]]).filter(x => x[1]) });
      i.ncs.push('NC-0000142');
      if (c.paid) i.freeCredited = (i.freeCredited || 0) + c.total; else i.out -= c.total;
      S.view = 'ficha'; S.ncOpen = true; S.ncExpanded = 'NC-0000142'; S.draft = null; render();
      toast('success', 'Nota de crédito NC-0000142 emitida.', c.paid ? `${money(c.total)} quedaron como crédito a favor del alumno.` : `La deuda de la cuota bajó a ${money(i.out)}.`);
    }
  }, 700);
}

function viewAlumno() {
  const free = S.ncs.reduce((a, n) => a + n.free, 0);
  if (S.alumnoSub === 'ncs') {
    const rows = S.ncs.map(n => {
      const eff = n.free > 0 ? `<span class="pill accent">A tu favor</span>` : n.reason === 'CANCELLATION' ? `<span class="pill neutral">Sin saldo a pagar</span>` : `<span class="pill neutral">Descontado de la cuota</span>`;
      return `<tr class="row"><td class="c-pl concept"><b>${REASON_STUDENT[n.reason]}</b><small>${n.num}</small></td><td>${esc(n.inv)}</td><td class="muted">${n.date}</td><td>${eff}</td><td class="num c-pr"><b class="amt">${money(n.offset + n.free)}</b></td></tr>`;
    }).join('');
    const cards = S.ncs.map(n => `<div class="mcard"><div class="top"><div class="concept"><b>${REASON_STUDENT[n.reason]}</b><small>${esc(n.inv)} · ${n.num}</small></div><b class="amt">${money(n.offset + n.free)}</b></div><div class="bot"><span>${n.date}</span>${n.free > 0 ? '<span class="pill accent">A tu favor</span>' : n.reason === 'CANCELLATION' ? '<span class="pill neutral">Sin saldo a pagar</span>' : '<span class="pill neutral">Descontado de la cuota</span>'}</div></div>`).join('');
    return `<div class="view"><button class="back" data-act="alumno-back">${ic('left')} Volver a Pagos</button>
    <div class="glass tbl-resp" style="overflow:hidden">${S.ncs.length ? `<div class="tscroll"><table style="min-width:640px"><thead><tr><th class="c-pl">Qué pasó</th><th>Cuota</th><th>Fecha</th><th>Efecto</th><th class="num c-pr">Importe</th></tr></thead><tbody>${rows}</tbody></table></div><div class="cards">${cards}</div>` : '<div class="empty"><b>Sin notas de crédito</b><p>Si se corrige o se anula una cuota, el ajuste aparece acá.</p></div>'}</div>
    <div><span class="anno">GET /me/credit-notes · sin justificación interna ni nombres del personal</span></div></div>`;
  }
  return `<div class="view">${free > 0 ? `<div class="glass statbox"><div class="ico">${ic('wallet', '')}</div><div class="txt"><small>Saldo a favor</small><b>${money(free)}</b></div><button class="btn outline" data-act="alumno-ncs">Ver mis notas de crédito</button></div>` : '<div class="hint"><button class="link" data-act="alumno-ncs">Mis notas de crédito</button></div>'}
  <div class="glass tbl-resp" style="overflow:hidden"><div class="tscroll"><table style="min-width:560px"><thead><tr><th class="c-pl">Nombre</th><th>Tipo</th><th>Estado de cuenta</th><th class="c-pr"></th></tr></thead><tbody>
  <tr class="row"><td class="c-pl concept"><b>Tecnicatura en Diseño Gráfico</b></td><td class="muted">Carrera</td><td><span class="pill danger">En mora</span></td><td class="c-pr">${ic('right')}</td></tr>
  <tr class="row"><td class="c-pl concept"><b>Taller de ilustración digital</b></td><td class="muted">Curso</td><td><span class="pill success">Al día</span></td><td class="c-pr">${ic('right')}</td></tr></tbody></table></div>
  <div class="cards"><div class="mcard"><div class="top"><div class="concept"><b>Tecnicatura en Diseño Gráfico</b><small>Carrera</small></div><span class="pill danger">En mora</span></div></div><div class="mcard"><div class="top"><div class="concept"><b>Taller de ilustración digital</b><small>Curso</small></div><span class="pill success">Al día</span></div></div></div></div>
  <div class="glass panel"><h2>Cuota abr 2026 · detalle de la cuota</h2><div class="evt"><div class="r"><b>Cuota mensual · abr 2026</b>${S.invoices.find(x => x.id === 'abr').status === 'CANCELLED' ? '<span class="pill neutral">Cuota sin efecto</span>' : '<span class="pill danger">Vencida</span>'}</div><small>La nota de crédito de una cuota aparece también dentro de su detalle, como hoy.</small></div></div>
  <div><span class="anno">Saldo a favor: se muestra solo si hay crédito. Mockup: card nueva junto a AdmissionInvoicePendingCard</span></div></div>`;
}

function viewBandeja() {
  const p = S.pending;
  const done = S.bandejaDone ? `<div class="notice neutral">${ic('check')}<div>${S.bandejaDone}</div></div>` : '';
  if (p && S.bjOpen) {
    const i = inv(p.invoiceId);
    const kind = p.type === 'cancel' ? 'Cancelación de cuota' : 'Nota de crédito';
    const effects = p.type === 'cancel' ? effectsFor(i, p.reason).map(t => `<li><i></i><span>${t}</span></li>`).join('') : `<li><i></i><span>Se emite una nota de crédito de ${money(6000)}.</span></li><li><i></i><span>${esc(p.detail || '')}</span></li><li><i></i><span>La deuda de la cuota baja de ${money(i.out)} a ${money(i.out - 6000)}.</span></li>`;
    return `<div class="view"><button class="back" data-act="bj-back">${ic('left')} Volver a Aprobaciones</button>
    <div class="glass panel"><h2>${kind} · Suárez, Valentina</h2>
      <div class="lines"><span class="muted">Cuota</span><span class="amtc">${esc(invName(i))}</span><span class="muted">Pedido por</span><span class="amtc">${p.by} · ${p.date}</span>${p.type === 'cancel' ? `<span class="muted">Motivo</span><span class="amtc">${REASON_STAFF[p.reason]}</span>` : ''}</div>
      <div class="field"><span class="lbl">Justificación</span><div style="color:var(--ink-soft)">${esc(p.just || '')}</div></div>
      <div class="field"><span class="lbl">Qué pasa si aprobás</span><ul class="effects">${effects}</ul></div>
      <div class="notice neutral">${ic('info')}<div>Al aprobar se aplica de inmediato y no se puede deshacer.</div></div>
      <div class="row-between"><button class="btn outline dangertxt" data-act="bj-no">Rechazar</button><button class="btn outline okbtn" data-act="bj-ok">Aprobar</button></div></div></div>`;
  }
  const rowP = p ? `<tr class="row"><td class="c-pl concept"><b>${p.type === 'cancel' ? 'Cancelación de cuota' : 'Nota de crédito'}</b><small>${p.date}</small></td><td>Suárez, Valentina</td><td>${esc(p.label)}</td><td>${p.by}<br><small class="muted">Administrativo</small></td><td class="c-pr" style="text-align:right"><button class="btn outline sm" data-act="bj-open">Ver y decidir</button></td></tr>` : '';
  const rowO = `<tr class="row"><td class="c-pl concept"><b>Devolución de saldo</b><small>23/10/2026</small></td><td>Quiroga, Matías</td><td>Saldo a favor de $12.000</td><td>Marcela Ibarra<br><small class="muted">Administrativo</small></td><td class="c-pr" style="text-align:right"><button class="btn outline sm">Ver y decidir</button></td></tr>`;
  const cardP = p ? `<div class="mcard"><div class="top"><div class="concept"><b>${p.type === 'cancel' ? 'Cancelación de cuota' : 'Nota de crédito'}</b><small>Suárez, Valentina · ${esc(p.label)}</small></div></div><div class="bot"><span>${p.by} · ${p.date}</span><button class="btn outline sm" data-act="bj-open">Ver y decidir</button></div></div>` : '';
  return `<div class="view">${done}<div class="glass tbl-resp" style="overflow:hidden"><div class="tscroll"><table style="min-width:760px"><thead><tr><th class="c-pl">Tipo</th><th>Alumno</th><th>Detalle</th><th>Pedido por</th><th class="c-pr"></th></tr></thead><tbody>${rowP}${rowO}</tbody></table></div><div class="cards">${cardP}<div class="mcard"><div class="top"><div class="concept"><b>Devolución de saldo</b><small>Quiroga, Matías · $12.000</small></div></div></div></div></div>
  <div><span class="anno">Bandeja única aprobada (D-221). endpoint a crear: GET /authorization-requests?status=PENDING</span></div></div>`;
}

function openReject() {
  $('dlg').innerHTML = `<div class="dlg-bg"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="rt"><h3 id="rt">Rechazar el pedido</h3><div class="who">${esc(S.pending.label)} · ${S.pending.by}</div><div class="field"><label for="rmot">Motivo del rechazo · obligatorio</label><textarea class="textarea" id="rmot" placeholder="Indicá por qué se rechaza. Lo ve quien hizo el pedido."></textarea></div><div class="dfoot"><button class="btn outline" data-act="rej-close">Volver</button><button class="btn destructive" data-act="rej-ok">Rechazar pedido</button></div></div></div>`;
}

function reset() { location.reload(); }

document.addEventListener('click', e => {
  const t = e.target.closest('[data-act]'); if (!t) { if (S.filterOpen && !e.target.closest('.fpop')) { S.filterOpen = false; render(); } return; }
  const a = t.dataset.act;
  if (e.target.closest('[data-stop]') && !['cancel-open', 'nc-open', 'go-bandeja', 'withdraw', 'tab-receipts', 'f-one', 'f-all'].includes(a) && t.closest('[data-stop]') !== t) return;
  switch (a) {
    case 'role': S.role = t.dataset.v; if (S.view === 'bandeja' && S.role === 'adm') S.view = 'ficha'; S.dlg = null; render(); break;
    case 'view': S.view = t.dataset.v; if (S.view === 'nc1') { if (!S.draft) startNc('abr'); else render(); } else { if (S.view === 'bandeja') S.role = 'dir'; if (S.view === 'alumno') S.alumnoSub = 'pagos'; render(); } break;
    case 'nav': if (t.dataset.l === 'Aprobaciones') { S.view = 'bandeja'; render(); } else if (t.dataset.l === 'Facturación') { S.view = 'ficha'; render(); } else if (t.dataset.l === 'Pagos') { S.alumnoSub = 'pagos'; render(); } S.drawer = false; renderChrome(); break;
    case 'drawer-close': S.drawer = false; renderChrome(); break;
    case 'toggle-inv': S.expanded = S.expanded === t.dataset.id ? null : t.dataset.id; render(); break;
    case 'toggle-enroll': S.enrollOpen = !S.enrollOpen; render(); break;
    case 'toggle-ncs': S.ncOpen = !S.ncOpen; render(); break;
    case 'toggle-nc': S.ncExpanded = S.ncExpanded === t.dataset.n ? null : t.dataset.n; render(); break;
    case 'f-toggle': S.filterOpen = !S.filterOpen; render(); break;
    case 'f-all': S.motivos = t.checked ? new Set(Object.keys(REASON_STAFF)) : new Set(); render(); break;
    case 'f-one': t.checked ? S.motivos.add(t.dataset.k) : S.motivos.delete(t.dataset.k); render(); break;
    case 'tab-estado': S.tab = 'estado'; render(); break;
    case 'tab-receipts': S.tab = 'comp'; S.dlg = null; if (S.view !== 'ficha') S.view = 'ficha'; render(); break;
    case 'tab-receipts-close': S.kept = S.kept || {}; S.kept[S.dlg.id] = S.dlg.just; S.dlg = null; S.tab = 'comp'; render(); break;
    case 'cancel-open': openCancel(t.dataset.id); break;
    case 'dlg-reason': S.dlg.reason = t.dataset.v; S.dlg.err = null; renderDlg(); break;
    case 'dlg-close': S.dlg = null; renderDlg(); break;
    case 'dlg-bg': if (e.target === t && !S.dlg.loading) { S.dlg = null; renderDlg(); } break;
    case 'dlg-submit': submitCancel(); break;
    case 'dlg-reload': S.dlg.err = null; S.resp = 'ok'; renderChrome(); renderDlg(); toast('success', 'Cuota recargada.', 'Se muestra su estado actual.'); break;
    case 'nc-open': startNc(t.dataset.id); break;
    case 'nc-back': S.view = 'ficha'; render(); break;
    case 'nc-to-cancel': { const id = S.draft.id; S.view = 'ficha'; render(); openCancel(id); break; }
    case 'nc-next': { const c = ncCalc(); if (!c.blocked) { S.view = 'nc2'; render(); window.scrollTo(0, 0); } break; }
    case 'nc-edit': S.draft.err = null; S.view = 'nc1'; render(); break;
    case 'nc-submit': submitNc(); break;
    case 'nc-reload': S.draft.err = null; S.resp = 'ok'; S.view = 'nc1'; S.draft.amounts = S.draft.amounts.map(() => 0); render(); toast('success', 'Cuota recargada.', 'Los importes se reiniciaron con los máximos vigentes.'); break;
    case 'go-bandeja': S.role = 'dir'; S.view = 'bandeja'; S.bandejaDone = null; render(); window.scrollTo(0, 0); break;
    case 'withdraw': S.pending = null; render(); toast('success', 'Pedido retirado.', 'La cuota sigue como estaba.'); break;
    case 'bj-ok': { const p = S.pending; const i = inv(p.invoiceId);
      if (p.type === 'cancel') { S.dlg = { id: p.invoiceId, reason: p.reason }; applyCancelled(p.invoiceId, false); S.dlg = null; }
      else { i.ncs.push('NC-0000142'); S.ncs.unshift({ num: 'NC-0000142', invNum: i.number, inv: invName(i), reason: 'BILLING_ERROR', date: '24/10/2026', offset: 6000, free: 0, by: p.by, auth: 'Rodolfo Fernández', lines: [['Seguro escolar', 6000]] }); i.out -= 6000; }
      S.bjOpen = false; S.bandejaDone = 'Pedido aprobado. Se aplicó y se avisó a ' + p.by + '.'; S.pending = null; render(); toast('success', 'Pedido aprobado y aplicado.'); break; }
    case 'bj-no': openReject(); break;
    case 'bj-open': S.bjOpen = true; render(); window.scrollTo(0, 0); break;
    case 'bj-back': S.bjOpen = false; render(); break;
    case 'rej-close': $('dlg').innerHTML = ''; break;
    case 'rej-ok': { if (!$('rmot').value.trim()) { $('rmot').classList.add('bad'); $('rmot').focus(); break; } const by = S.pending.by; S.pending = null; S.bjOpen = false; S.bandejaDone = 'Pedido rechazado. ' + by + ' ve el motivo y la cuota sigue como estaba.'; $('dlg').innerHTML = ''; render(); toast('success', 'Pedido rechazado.'); break; }
    case 'alumno-ncs': S.alumnoSub = 'ncs'; render(); break;
    case 'alumno-back': S.alumnoSub = 'pagos'; render(); break;
    case 'reset': reset(); break;
  }
});
document.addEventListener('input', e => {
  const t = e.target;
  if (t.id === 'just' && S.dlg) { S.dlg.just = t.value; $('cnt').textContent = `${t.value.length} / 1000`; $('cnt').classList.toggle('over', t.value.length > 1000); $('dcta').classList.toggle('is-disabled', !(t.value.trim() && t.value.length <= 1000)); }
  else if (t.id === 'njust' && S.draft) { S.draft.just = t.value; updateNcLive(); }
  else if (t.dataset && t.dataset.k !== undefined && t.tagName === 'INPUT' && S.draft) {
    const n = parseInt(t.value.replace(/\D/g, ''), 10) || 0; S.draft.amounts[+t.dataset.k] = n;
    if (!t.dataset.m) t.value = n ? String(n).replace(/\B(?=(\d{3})+(?!\d))/g, '.') : '';
    updateNcLive();
  }
});
document.addEventListener('change', e => { if (e.target.id === 'resp') { S.resp = e.target.value; if (S.dlg) S.dlg.err = null; } });
document.addEventListener('keydown', e => { if (e.key === 'Escape') { if (S.dlg && !S.dlg.loading) { S.dlg = null; renderDlg(); } if (S.drawer) { S.drawer = false; renderChrome(); } } });
$('burger').addEventListener('click', () => { S.drawer = true; renderChrome(); });
$('theme').addEventListener('click', () => {
  const r = document.documentElement; const dark = r.dataset.theme === 'dark' || (!r.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);
  r.dataset.theme = dark ? 'light' : 'dark'; renderChrome();
});
window.addEventListener('resize', moveSlider);
render();
</script>

```
