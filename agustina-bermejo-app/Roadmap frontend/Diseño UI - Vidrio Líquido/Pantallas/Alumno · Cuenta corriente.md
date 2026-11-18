---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Alumno · Pagos
rol: Alumno
archivo original: AlumnoCuentaCorriente.html
artifact: https://claude.ai/artifact/H5mR55tFfDAHA71nmmgs1x
diseño: Vidrio Líquido 2.0
estado: mockup aprobado, corregido 2026-10-09 (D-238), pendiente de revisión
---

# Alumno · Cuenta corriente

Resuelve la fase **V2-14** del [[Propuesta - Motor de facturación v2|Motor de facturación v2]] (§4.2, §4.9, §4.11, §8.4, §8.16): reemplaza la lista de inscripciones de `/alumno/pagos` (`AlumnoPagos.jsx`) y el detalle por inscripción (`AlumnoPagoDetalle.jsx`) por **una sola cuenta corriente por persona** (D-145) con saldo con signo, facturas a pagar en orden (D-139, D-153), extracto y pagos. Datos del ejemplo de Gabriel (§8.16): cuota 550.000, recargo 50.000, matrícula 500.000. Hecho el 06/10/2026.

## Qué muestra

- **Saldo** con la palabra primero: "Debés $1.567.500" (danger), "Tenés a favor $100.000" (success), "Estás al día $0". Debajo, una línea Vencido / Por vencer / En revisión y el **estado de pago por inscripción** (Al día / Con deuda vencida, D-146).
- **Pago anual 2027** (banner outline): oferta con ahorro y fecha límite (D-156); deshabilitado con motivo si hay deuda vencida (D-152); oculto para becados o pasada la fecha; con el pedido iniciado, countdown de 48 h (D-155) y es el CTA de la vista.
- **Tabs segmented**: *A pagar* (default, badge con el tono del peor estado) · *Movimientos* · *Pagos*. Select de inscripción a la derecha filtra las tres.
  - **A pagar**: tabla ordenada por vencimiento; cada fila tiene **"Pagar hasta acá"** (radio): elige desde la más vencida hasta esa, sin poder saltear (la regla se cumple por construcción). Preview al hover/foco, "✓ Incluida en el pago" en el estado. La **nota de débito por recargo** va como sub-fila conectada a su cuota (D-140). Fila expandible con renglones: cuota, descuento "Promoción reinscripción 15% · cuota 1 de 3" en positivo restándose, total. Barra sticky con total y único CTA gradient. Por defecto se preselecciona lo vencido (o la primera pagable).
  - **Movimientos**: extracto bancario (fecha, concepto, débito, crédito, saldo corrido), más nuevo arriba, con facturas, nota de débito, pagos, nota de crédito y reversión por contracargo. "Ver movimientos anteriores". Con filtro activo se oculta el saldo corrido.
  - **Pagos**: medio, a qué se aplicó, monto, **fecha de pago y fecha de aprobación**, estado (Aprobado / En revisión / Rechazado / Revertido) con motivo del rechazo.
- **Pagar facturas** (página propia, no modal): resumen + tabs Mercado Pago (total exacto) / Transferencia (CBU/alias con copiar, monto vacío con placeholder, fecha, nº de operación, comprobante). Bloque **"Qué pasa con cada factura"** calculado desde la fecha de la transferencia: una factura no vencida queda protegida solo si el comprobante se sube hasta su vencimiento con transferencia dentro del plazo; si la transferencia es posterior, no cuenta como pago a tiempo. **Las facturas vencidas se pueden pagar por transferencia**, con aviso de que no cuenta como pago a tiempo y el recargo corre igual (B-158: un comprobante tardío no sirve para evitar el recargo). Aviso si el monto es menor (queda a favor, no paga ninguna, D-139) o mayor (sobrante a favor). Al enviar, las facturas pasan a "En revisión" y salen de lo pagable.
- Switch "Mockup · escenario" (no es UI real): deuda vencida / comprobante en revisión / saldo a favor / pago anual iniciado.

## Componentes a usar

- `PageContainer` (title + acción), `Sidebar`/`MobileMenu` (ítem "Pagos" activo), `TopHeader`, `ThemeToggle`, `NotificationBell`.
- `GlassCard` para hero, banner anual, tablas y paneles de pago.
- `Table` dentro de `GlassCard`; en mobile card por fila (`< 640px` A pagar, `< 768px` Movimientos y Pagos).
- `StatusPill`: Vencida danger, Pendiente warning, En revisión neutral, Aprobado success, Rechazado/Revertido danger.
- `Tabs` + `TabsList variant="segmented"` (tabs de la cuenta y medio de pago).
- `Select` (filtro de inscripción), `Input`, `Button` (`gradient` único por vista, `outline`, `ghost`), `toast`, `Skeleton`, `EmptyState` (por tab).
- `AmountBreakdown` e `InvoiceDetail` (hoy dominio alumno/billing) para los renglones expandidos, adaptados a renglones con descuento "cuota N de M".
- `BankAccountDetails` (hoy dominio catálogo) para CBU/alias → **subir a `components/`** porque lo usa un segundo dominio.
- **Componente nuevo:** `PayUpToInvoiceButton`/barra `InvoicePaymentSelectionBar` (selección por prefijo + barra sticky): no hay equivalente; reemplaza checkboxes porque un checkbox promete selección libre.
- **Componente nuevo:** `CurrentAccountBalance` (hero de saldo con signo) y `CurrentAccountStatementTable` (extracto con saldo corrido).
- **Componente nuevo:** `TransferOutcomeList` ("Qué pasa con cada factura").
- Se elimina el modal hecho a mano de `AlumnoPagoDetalle.jsx` y el flujo por `invoiceId` (`AlumnoPagarSeleccion`/`AlumnoPagarTransferencia`) migra a un lote de facturas.

## Revisión ux-advisor

**Previa (aplicado):** "Pagar hasta acá" en vez de checkboxes que se marcan solos; hero compacto con palabra primero y sin 3 StatCards (Miller en mobile); banner anual `outline` (un solo gradient); banner deshabilitado con motivo y fecha cuando el bloqueo es removible, oculto si no aplica; "A pagar" siempre default; línea de ayuda de la regla de orden; Movimientos con "ver anteriores" en vez de paginador; empty states por tab; página propia para pagar.
**Previa (descartado):** recargo dentro del detalle de su cuota en vez de fila → se mantiene como sub-fila porque es un documento propio que se paga completo y en orden (D-140); estado por inscripción dentro del Select → queda en el hero, es información de un vistazo. El conflicto `variant="line"` era del worktree desactualizado: en develop es `segmented`.
**Posterior (aplicado):** el filtro ya no esconde facturas que entran en el pago ("Se incluye por orden de pago") y la selección se resetea al filtrar; al enviar comprobante las facturas pasan a En revisión (sin doble pago); monto vacío con placeholder y decimales; aviso de protección calculado desde la fecha de la transferencia y unificado en "Qué pasa con cada factura"; selección comunicada también por texto y radio con `aria-checked`, preview con foco; saldo corrido oculto con filtro (debe venir del backend por movimiento); preselección siempre; badge con tono del peor estado; "Moroso" → "Con deuda vencida"; paybar y toast en mobile; conector del recargo en mobile; cards a 768px en Movimientos/Pagos; "Pagó" → "Se aplicó a".
**Posterior (pendiente):** estado de error con reintento por tab (se resuelve en la implementación con el patrón de React Query).

## Decisiones de Gabriel (06/10/2026)

Mockup **aprobado** con un cambio: la transferencia no se deshabilita por deuda vencida; se puede transferir para pagar lo vencido, pero no cuenta como pago a tiempo y el recargo corre. Lo que se impide es usar un comprobante tardío para evitar el recargo.
Aprobado también: reemplazo de `AlumnoPagos`/`AlumnoPagoDetalle` por esta pantalla, recargo como sub-fila bajo su cuota, pago en una sola página (resumen + medio).
Saldo a favor: "Se usa solo para cubrir tu deuda más vencida; si no debés nada, se descuenta de la próxima factura. Si querés que te lo devolvamos, pedilo en Secretaría" (G8, D-159).
Pendiente sin decisión explícita: ocultar el saldo corrido del extracto con un filtro de inscripción activo. **Resuelto el 2026-10-07 (D-200):** se oculta.

## Aprobado por Gabriel 2026-10-07

1. Transferencia con deuda vencida: se permite, pero no cuenta como pago a tiempo y el recargo corre igual (D-186, aclara D-154). La pestaña **Transferencia NO debe deshabilitarse** por deuda vencida; avisa que el recargo corre.
2. La pantalla "Cuenta corriente" reemplaza la lista por inscripción y el detalle de pagos del alumno (D-187).
3. El recargo (nota de débito) es una sub-fila bajo su cuota y se paga aparte, completo y en orden (D-188).
4. El pago es una sola página (resumen + pestañas Mercado Pago / Transferencia), no el asistente de 3 pasos (D-189).
5. Con un filtro por inscripción activo se oculta la columna de saldo corrido (el saldo es por persona); arriba siempre se muestra el saldo total de la cuenta (D-200, V2-14).

## Correcciones 2026-10-09 (D-238)

D-238 reemplaza a D-078: las becas ya no son retroactivas (se aplican desde la próxima cuota a emitir y no generan nota de crédito por cuotas ya emitidas). En el desglose de una factura, debajo de cualquier línea de beca se muestra la nota muted "Las becas se aplican desde la próxima cuota que se emite; no modifican cuotas ya emitidas." Hoy ninguna factura de ejemplo del mockup tiene línea de beca (la cuota de octubre lleva la promoción de reinscripción), así que la nota queda como regla del desglose para la implementación y no se ve en los escenarios actuales; no se inventaron datos nuevos en las facturas aprobadas.

## Código fuente

```html
<meta charset="utf-8">
<title>Alumno · Cuenta corriente</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700;800&display=swap">
<style>
/* Layout: sidebar 232px + contenido (PageContainer); < 900px sidebar pasa a drawer y las tablas a cards */
:root {
  --bg1: oklch(88% 0.02 240);
  --bg2: oklch(83% 0.035 255);
  --bg3: oklch(85% 0.035 200);
  --surface: oklch(96% 0.006 240 / 0.7);
  --border: oklch(80% 0.02 240 / 0.65);
  --ink: oklch(22% 0.035 260);
  --ink-soft: oklch(40% 0.03 260);
  --ink-faint: oklch(55% 0.025 260);
  --accent: oklch(46% 0.16 225);
  --accent-2: oklch(48% 0.15 292);
  --accent-soft: oklch(87% 0.05 225);
  --success: oklch(58% 0.13 155);
  --success-bg: oklch(88% 0.06 155);
  --warning: oklch(66% 0.15 78);
  --warning-bg: oklch(89% 0.07 78);
  --danger: oklch(56% 0.17 25);
  --danger-bg: oklch(88% 0.07 25);
  --neutral-bg: oklch(87% 0.014 260);
  --neutral-ink: oklch(40% 0.01 260);
  --dialog-bg: oklch(97% 0.004 245);
  --shimmer-hi: oklch(99% 0.01 240 / 0.9);
  --on-accent: oklch(99% 0 0);
  --font-head: 'Sora', 'Segoe UI', system-ui, sans-serif;
  --font-body: 'Manrope', 'Segoe UI', system-ui, sans-serif;
  --font-mono: ui-monospace, 'SF Mono', Menlo, Consolas, monospace;
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme='light']) {
    --bg1: oklch(20% 0.025 260); --bg2: oklch(16% 0.03 270); --bg3: oklch(18% 0.03 245);
    --surface: oklch(26% 0.02 260 / 0.55); --border: oklch(38% 0.02 260 / 0.55);
    --ink: oklch(95% 0.01 260); --ink-soft: oklch(80% 0.015 260); --ink-faint: oklch(60% 0.02 260);
    --accent: oklch(74% 0.13 225); --accent-2: oklch(76% 0.12 292); --accent-soft: oklch(30% 0.06 225);
    --success: oklch(70% 0.14 155); --success-bg: oklch(28% 0.06 155);
    --warning: oklch(76% 0.15 78); --warning-bg: oklch(30% 0.07 78);
    --danger: oklch(70% 0.17 25); --danger-bg: oklch(30% 0.08 25);
    --neutral-bg: oklch(30% 0.012 260); --neutral-ink: oklch(78% 0.01 260);
    --shimmer-hi: oklch(50% 0.02 260 / 0.9); --dialog-bg: oklch(24% 0.022 260);
    --on-accent: oklch(15% 0.02 260);
    color-scheme: dark;
  }
}
:root[data-theme='dark'] {
  --bg1: oklch(20% 0.025 260); --bg2: oklch(16% 0.03 270); --bg3: oklch(18% 0.03 245);
  --surface: oklch(26% 0.02 260 / 0.55); --border: oklch(38% 0.02 260 / 0.55);
  --ink: oklch(95% 0.01 260); --ink-soft: oklch(80% 0.015 260); --ink-faint: oklch(60% 0.02 260);
  --accent: oklch(74% 0.13 225); --accent-2: oklch(76% 0.12 292); --accent-soft: oklch(30% 0.06 225);
  --success: oklch(70% 0.14 155); --success-bg: oklch(28% 0.06 155);
  --warning: oklch(76% 0.15 78); --warning-bg: oklch(30% 0.07 78);
  --danger: oklch(70% 0.17 25); --danger-bg: oklch(30% 0.08 25);
  --neutral-bg: oklch(30% 0.012 260); --neutral-ink: oklch(78% 0.01 260);
  --shimmer-hi: oklch(50% 0.02 260 / 0.9); --dialog-bg: oklch(24% 0.022 260);
  --on-accent: oklch(15% 0.02 260);
  color-scheme: dark;
}
* { box-sizing: border-box; }
html, body { min-height: 100%; }
body { margin: 0; font-family: var(--font-body); color: var(--ink); background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)) fixed; background-color: var(--bg1); font-size: 14px; }
button, input, select { font: inherit; color: inherit; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
.mono { font-family: var(--font-mono); font-variant-numeric: tabular-nums; }

.shell { display: flex; gap: 20px; padding-block: 20px; padding-inline: 20px; min-height: 100vh; }
.glass { background: var(--surface); backdrop-filter: blur(22px) saturate(160%); -webkit-backdrop-filter: blur(22px) saturate(160%); border: 1px solid var(--border); border-radius: 22px; box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 12px 32px -12px oklch(30% 0.05 260 / 0.18); }

.sidebar { width: 232px; flex-shrink: 0; display: flex; flex-direction: column; padding: 24px 18px; position: sticky; top: 20px; height: calc(100vh - 40px); }
.brand { display: flex; align-items: center; gap: 10px; padding: 0 8px 24px; }
.logo { width: 34px; height: 34px; border-radius: 11px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); display: grid; place-items: center; color: var(--on-accent); font-family: var(--font-head); font-weight: 700; font-size: 15px; }
.brand b { font-family: var(--font-head); font-weight: 600; font-size: 15px; }
.nav { display: flex; flex-direction: column; gap: 2px; position: relative; }
.navitem { display: flex; align-items: center; gap: 12px; padding: 11px 14px; border-radius: 14px; color: var(--ink-soft); font-weight: 500; font-size: 14px; cursor: pointer; border: 0; background: none; text-align: left; transition: transform .35s cubic-bezier(.22,1,.36,1); }
.navitem:hover { transform: translateX(3px); }
.navitem.active { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); font-weight: 600; }
.navitem svg { width: 18px; height: 18px; flex-shrink: 0; }
.spacer { flex: 1; }

.main { flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 18px; }
.topbar { display: flex; align-items: center; gap: 12px; }
.topbar h1 { font-family: var(--font-head); font-weight: 700; font-size: 24px; letter-spacing: -0.015em; margin: 0; text-wrap: balance; }
.topbar .sub { color: var(--ink-soft); font-size: 13.5px; margin-top: 2px; }
.topbar .grow { flex: 1; min-width: 0; }
.iconbtn { width: 42px; height: 42px; border-radius: 14px; background: var(--surface); border: 1px solid var(--border); display: grid; place-items: center; cursor: pointer; flex-shrink: 0; transition: transform .25s cubic-bezier(.22,1,.36,1); position: relative; }
.iconbtn:hover { transform: scale(1.06); }
.iconbtn svg { width: 17px; height: 17px; }
.burger { display: none; }
.badge { position: absolute; top: -3px; right: -3px; width: 16px; height: 16px; border-radius: 50%; background: var(--danger); color: var(--on-accent); font-size: 9px; font-weight: 700; display: grid; place-items: center; }

.mockbar { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 10px 14px; border-radius: 16px; border: 1px dashed var(--border); color: var(--ink-faint); font-size: 12.5px; }
.mockbar b { color: var(--ink-soft); font-weight: 700; text-transform: uppercase; letter-spacing: .06em; font-size: 11px; }
.chip { border: 1px solid var(--border); background: var(--surface); border-radius: 100px; padding: 5px 12px; cursor: pointer; font-size: 12.5px; font-weight: 600; color: var(--ink-soft); }
.chip[aria-pressed='true'] { background: var(--accent-soft); color: var(--accent); border-color: transparent; }

.pill { display: inline-flex; align-items: center; gap: 6px; font-size: 11.5px; font-weight: 700; padding: 4px 11px; border-radius: 100px; white-space: nowrap; }
.pill.success { background: var(--success-bg); color: var(--success); }
.pill.warning { background: var(--warning-bg); color: var(--warning); }
.pill.danger { background: var(--danger-bg); color: var(--danger); }
.pill.neutral { background: var(--neutral-bg); color: var(--neutral-ink); }
.pill.accent { background: var(--accent-soft); color: var(--accent); }
.pill .dot { width: 6px; height: 6px; border-radius: 50%; background: currentColor; }

.btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; border-radius: 12px; padding: 9px 16px; font-weight: 700; font-size: 13.5px; cursor: pointer; border: 1px solid transparent; white-space: nowrap; transition: transform .2s ease, box-shadow .3s ease, background .2s ease; }
.btn:active { transform: scale(.98); }
.btn.gradient { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); box-shadow: 0 8px 22px -8px var(--accent); }
.btn.gradient:hover { box-shadow: 0 10px 28px -6px var(--accent); }
.btn.outline { background: var(--surface); border-color: var(--border); color: var(--ink); }
.btn.outline:hover { background: var(--accent-soft); }
.btn.ghost { background: none; color: var(--ink-soft); }
.btn.ghost:hover { background: var(--neutral-bg); }
.btn.sm { padding: 6px 12px; font-size: 12.5px; border-radius: 10px; }
.btn[disabled] { opacity: .5; cursor: not-allowed; }
.link { background: none; border: 0; padding: 0; color: var(--accent); font-weight: 600; cursor: pointer; }
.link:hover { text-decoration: underline; }

.select-wrap { position: relative; }
.select { appearance: none; border: 1px solid var(--border); background: var(--surface); border-radius: 12px; padding: 9px 36px 9px 14px; font-size: 13.5px; font-weight: 600; cursor: pointer; max-width: 100%; }
.select-wrap svg { position: absolute; right: 12px; top: 50%; transform: translateY(-50%); width: 14px; height: 14px; pointer-events: none; color: var(--ink-faint); }

.hero { padding: 22px 24px; display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 18px 28px; align-items: center; }
.hero .label { font-size: 11px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.hero .verdict { font-family: var(--font-head); font-weight: 700; font-size: 34px; letter-spacing: -0.02em; margin-top: 6px; display: flex; flex-wrap: wrap; align-items: baseline; gap: 4px 12px; }
.hero .verdict .word { font-size: 18px; font-weight: 600; }
.hero .verdict.owes { color: var(--danger); }
.hero .verdict.favor { color: var(--success); }
.hero .verdict.zero { color: var(--ink); }
.hero .breakdown { display: flex; flex-wrap: wrap; gap: 6px 18px; margin-top: 10px; color: var(--ink-soft); font-size: 13px; }
.hero .breakdown span b { color: var(--ink); font-family: var(--font-mono); font-variant-numeric: tabular-nums; font-weight: 600; }
.hero .breakdown .over b { color: var(--danger); }
.hero .note { margin-top: 10px; font-size: 12.5px; color: var(--ink-faint); max-width: 62ch; }
.enrolls { display: flex; flex-direction: column; gap: 8px; min-width: 240px; }
.enroll { display: flex; justify-content: space-between; align-items: center; gap: 12px; font-size: 13px; padding: 8px 12px; border-radius: 12px; background: var(--neutral-bg); }
.enroll span:first-child { font-weight: 600; min-width: 0; }

.annual { padding: 18px 22px; display: flex; gap: 16px; align-items: center; flex-wrap: wrap; }
.annual .ico { width: 42px; height: 42px; border-radius: 13px; background: var(--accent-soft); color: var(--accent); display: grid; place-items: center; flex-shrink: 0; }
.annual .ico svg { width: 20px; height: 20px; }
.annual .txt { flex: 1; min-width: 220px; }
.annual .txt b { font-weight: 700; font-size: 14.5px; }
.annual .txt p { margin: 3px 0 0; color: var(--ink-soft); font-size: 13px; }
.annual.blocked .ico { background: var(--neutral-bg); color: var(--ink-faint); }
.countdown { font-family: var(--font-mono); font-weight: 700; color: var(--warning); }

.tabs { display: inline-flex; position: relative; padding: 4px; border-radius: 14px; background: var(--neutral-bg); gap: 2px; max-width: 100%; overflow-x: auto; }
.tabs .slider { position: absolute; top: 4px; bottom: 4px; left: 0; border-radius: 10px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); transition: transform .4s cubic-bezier(.22,1,.36,1), width .4s cubic-bezier(.22,1,.36,1); z-index: 0; }
.tabs button { position: relative; z-index: 1; border: 0; background: none; padding: 8px 16px; border-radius: 10px; font-weight: 600; font-size: 13.5px; color: var(--ink-soft); cursor: pointer; white-space: nowrap; transition: color .3s ease; }
.tabs button[aria-selected='true'] { color: var(--on-accent); }
.tabs .count { display: inline-grid; place-items: center; min-width: 20px; height: 18px; padding: 0 6px; margin-left: 6px; border-radius: 100px; font-size: 11px; font-weight: 700; }
.tabs .count.danger { background: var(--danger); color: var(--on-accent); }
.tabs .count.warning { background: var(--warning-bg); color: var(--warning); }
.incl { display: block; margin-top: 4px; font-size: 11.5px; font-weight: 700; color: var(--accent); }
.byorder { display: block; margin-top: 2px; font-size: 11.5px; color: var(--accent); font-weight: 600; }
.outcome { display: flex; flex-direction: column; gap: 8px; }
.outcome .ln { display: grid; grid-template-columns: 8px minmax(0, 1fr); gap: 10px; font-size: 12.5px; line-height: 1.45; align-items: start; }
.outcome .ln i { width: 8px; height: 8px; border-radius: 50%; margin-top: 5px; }
.outcome .ln i.success { background: var(--success); }
.outcome .ln i.warning { background: var(--warning); }
.outcome .ln i.neutral { background: var(--ink-faint); }
.outcome .ln b { font-weight: 700; }
.field small { color: var(--ink-faint); font-size: 12px; }
.tabpanel { animation: tab-in .35s cubic-bezier(.22,1,.36,1); }
@keyframes tab-in { from { opacity: .4; transform: translateY(4px); } to { opacity: 1; transform: none; } }

.tablecard { padding: 0; overflow: hidden; }
.tscroll { overflow-x: auto; }
table { width: 100%; border-collapse: collapse; font-size: 13.5px; }
thead th { position: sticky; top: 0; text-align: left; font-size: 11px; text-transform: uppercase; letter-spacing: .07em; color: var(--ink-faint); font-weight: 700; padding: 12px 14px; border-bottom: 1px solid var(--border); background: var(--surface); white-space: nowrap; }
tbody td { padding: 13px 14px; border-bottom: 1px solid var(--border); vertical-align: middle; }
tbody tr:last-child td { border-bottom: 0; }
tbody tr.row:hover { background: var(--accent-soft); }
.num { text-align: right; white-space: nowrap; }
td.num, th.num { font-variant-numeric: tabular-nums; }
.c-pl { padding-left: 20px !important; }
.c-pr { padding-right: 20px !important; }
.concept b { font-weight: 600; display: block; }
.concept small { color: var(--ink-faint); font-size: 12px; }
.sub-row td:first-child { padding-left: 44px !important; position: relative; }
.sub-row td:first-child::before { content: ''; position: absolute; left: 26px; top: 0; bottom: 50%; width: 10px; border-left: 1.5px solid var(--border); border-bottom: 1.5px solid var(--border); border-bottom-left-radius: 6px; }
tr.in-sel td { background: color-mix(in oklch, var(--accent-soft) 55%, transparent); }
tr.preview td { background: color-mix(in oklch, var(--accent-soft) 35%, transparent); }
.chev { border: 0; background: none; color: var(--ink-faint); padding: 4px; border-radius: 8px; cursor: pointer; display: inline-grid; }
.chev svg { width: 16px; height: 16px; transition: transform .25s ease; }
.chev[aria-expanded='true'] svg { transform: rotate(180deg); }
.actions { display: flex; justify-content: flex-end; align-items: center; gap: 6px; }
.detail td { background: color-mix(in oklch, var(--neutral-bg) 45%, transparent); padding: 4px 20px 16px 44px; }
.lines { max-width: 480px; display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 7px 24px; padding-top: 12px; font-size: 13px; }
.lines .minus { color: var(--success); }
.lines .tot { border-top: 1px solid var(--border); padding-top: 8px; font-weight: 700; }
.lines .meta { grid-column: 1 / -1; color: var(--ink-faint); font-size: 12px; }
.debit { color: var(--ink); }
.credit { color: var(--success); }
.bal-neg { color: var(--danger); }
.bal-pos { color: var(--success); }
.muted { color: var(--ink-faint); }
.help { display: flex; gap: 8px; align-items: center; padding: 12px 20px; border-top: 1px solid var(--border); color: var(--ink-faint); font-size: 12.5px; }
.help svg { width: 15px; height: 15px; flex-shrink: 0; }
.reason { display: block; margin-top: 4px; font-size: 12px; color: var(--danger); max-width: 34ch; }

.paybar { position: sticky; bottom: calc(14px + env(safe-area-inset-bottom, 0px)); z-index: 5; padding: 14px 18px; display: flex; align-items: center; gap: 14px; flex-wrap: wrap; animation: pop-in .35s cubic-bezier(.22,1,.36,1); }
.paybar .sum { flex: 1; min-width: 180px; }
.paybar .sum b { font-family: var(--font-mono); font-variant-numeric: tabular-nums; font-size: 18px; }
.paybar .sum small { display: block; color: var(--ink-faint); font-size: 12px; }
@keyframes pop-in { from { opacity: 0; transform: translateY(8px) scale(.98); } to { opacity: 1; transform: none; } }

.empty { padding: 44px 20px; text-align: center; display: flex; flex-direction: column; align-items: center; gap: 8px; }
.empty .eico { width: 48px; height: 48px; border-radius: 16px; background: var(--success-bg); color: var(--success); display: grid; place-items: center; }
.empty .eico svg { width: 22px; height: 22px; }
.empty b { font-family: var(--font-head); font-size: 16px; }
.empty p { margin: 0; color: var(--ink-faint); font-size: 13px; max-width: 46ch; }
.loadmore { display: flex; justify-content: center; padding: 12px; border-top: 1px solid var(--border); }

.skel { border-radius: 8px; height: 14px; background: linear-gradient(90deg, var(--neutral-bg) 25%, var(--shimmer-hi) 50%, var(--neutral-bg) 75%); background-size: 200% 100%; animation: shimmer 1.4s linear infinite; }
@keyframes shimmer { from { background-position: 200% 0; } to { background-position: -200% 0; } }

.cards { display: none; }

.pay-grid { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1.25fr); gap: 18px; align-items: start; }
.panel { padding: 20px 22px; display: flex; flex-direction: column; gap: 14px; }
.panel h2 { font-family: var(--font-head); font-size: 16px; margin: 0; font-weight: 600; }
.sumlist { display: flex; flex-direction: column; gap: 10px; }
.sumrow { display: flex; justify-content: space-between; gap: 12px; font-size: 13.5px; align-items: flex-start; }
.sumrow small { display: block; color: var(--ink-faint); font-size: 12px; }
.sumtot { border-top: 1px solid var(--border); padding-top: 12px; display: flex; justify-content: space-between; font-weight: 700; font-size: 15px; }
.back { display: inline-flex; align-items: center; gap: 6px; color: var(--ink-faint); font-size: 13.5px; background: none; border: 0; cursor: pointer; padding: 0; align-self: flex-start; }
.back:hover { color: var(--ink); }
.back svg { width: 16px; height: 16px; }
.field { display: flex; flex-direction: column; gap: 6px; }
.field label { font-size: 12.5px; font-weight: 600; color: var(--ink-soft); }
.input { border: 1px solid var(--border); background: var(--surface); border-radius: 12px; padding: 10px 12px; font-size: 14px; width: 100%; outline: none; }
.input:focus { border-color: var(--accent); }
.input[readonly] { cursor: default; }
.fields { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px; }
.fields .full { grid-column: 1 / -1; }
.bank { display: grid; grid-template-columns: auto minmax(0, 1fr) auto; gap: 8px 14px; align-items: center; font-size: 13px; padding: 14px; border-radius: 14px; background: var(--neutral-bg); }
.bank span:nth-child(3n+1) { color: var(--ink-faint); }
.bank .mono { overflow-wrap: anywhere; }
.drop { border: 1.5px dashed var(--border); border-radius: 14px; padding: 18px; text-align: center; color: var(--ink-faint); font-size: 13px; cursor: pointer; }
.drop:hover { border-color: var(--accent); color: var(--accent); }
.notice { border-radius: 12px; padding: 10px 12px; font-size: 12.5px; line-height: 1.45; }
.notice.warning { background: var(--warning-bg); color: var(--ink); }
.notice.warning b { color: var(--warning); }
.notice.success { background: var(--success-bg); color: var(--ink); }
.notice.success b { color: var(--success); }
.notice.neutral { background: var(--neutral-bg); color: var(--ink-soft); }

.toast { position: fixed; right: 20px; bottom: calc(20px + env(safe-area-inset-bottom, 0px)); z-index: 50; background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 14px; padding: 12px 16px; box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); display: flex; gap: 10px; align-items: center; font-weight: 600; font-size: 13.5px; animation: pop-in .3s ease; max-width: calc(100vw - 40px); }
.toast svg { width: 18px; height: 18px; color: var(--success); flex-shrink: 0; }

.drawer-bg { position: fixed; inset: 0; background: oklch(20% 0.03 260 / 0.4); z-index: 40; }
.drawer { position: fixed; top: 0; bottom: 0; left: 0; width: 264px; z-index: 41; border-radius: 0 22px 22px 0; padding: calc(20px + env(safe-area-inset-top, 0px)) 16px 20px; display: flex; flex-direction: column; background: var(--dialog-bg); border: 1px solid var(--border); animation: drawer-in .3s cubic-bezier(.22,1,.36,1); }
@keyframes drawer-in { from { transform: translateX(-100%); } to { transform: none; } }

@media (max-width: 900px) {
  .shell { padding-inline: 16px; padding-block: 16px; }
  .sidebar { display: none; }
  .burger { display: grid; }
  .hero { grid-template-columns: minmax(0, 1fr); }
  .enrolls { min-width: 0; }
  .pay-grid { grid-template-columns: minmax(0, 1fr); }
}
@media (max-width: 640px) {
  .topbar h1 { font-size: 20px; }
  .topbar .sub { display: none; }
  .hero .verdict { font-size: 28px; }
  .tablecard table { display: none; }
  .cards { display: flex; flex-direction: column; }
  .mcard { padding: 14px 16px; border-bottom: 1px solid var(--border); display: flex; flex-direction: column; gap: 8px; }
  .mcard:last-child { border-bottom: 0; }
  .mcard.sub { padding-left: 34px; position: relative; }
  .mcard.sub::before { content: ''; position: absolute; left: 16px; top: 0; height: 26px; width: 10px; border-left: 1.5px solid var(--border); border-bottom: 1.5px solid var(--border); border-bottom-left-radius: 6px; }
  .mcard.in-sel { background: color-mix(in oklch, var(--accent-soft) 55%, transparent); }
  .mcard .top { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; }
  .mcard .bot { display: flex; justify-content: space-between; gap: 10px; align-items: center; flex-wrap: wrap; font-size: 12.5px; color: var(--ink-faint); }
  .mcard .amt { font-family: var(--font-mono); font-variant-numeric: tabular-nums; font-weight: 700; font-size: 15px; white-space: nowrap; }
  .fields { grid-template-columns: minmax(0, 1fr); }
  .paybar .btn.gradient { width: 100%; }
  .paybar #clear-sel { order: 3; width: 100%; }
  .tabs button { padding: 8px 12px; }
  .toast { right: 16px; left: 16px; bottom: calc(150px + env(safe-area-inset-bottom, 0px)); }
}
@media (max-width: 768px) {
  .tablecard.wide table { display: none; }
  .tablecard.wide .cards { display: flex; flex-direction: column; }
  .tablecard.wide .mcard { padding: 14px 16px; border-bottom: 1px solid var(--border); display: flex; flex-direction: column; gap: 8px; }
  .tablecard.wide .mcard .top { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; }
  .tablecard.wide .mcard .bot { display: flex; justify-content: space-between; gap: 10px; align-items: center; flex-wrap: wrap; font-size: 12.5px; color: var(--ink-faint); }
  .tablecard.wide .mcard .amt { font-family: var(--font-mono); font-variant-numeric: tabular-nums; font-weight: 700; font-size: 15px; white-space: nowrap; }
}
@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after { animation: none !important; transition: none !important; }
}
</style>

<div class="shell">
  <aside class="sidebar glass" id="sidebar"></aside>
  <main class="main" id="main"></main>
</div>
<div id="overlay"></div>

<script>
const ICONS = {
  home: '<path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/>',
  book: '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V3H6.5A2.5 2.5 0 0 0 4 5.5z"/><path d="M4 19.5A2.5 2.5 0 0 0 6.5 22H20v-5"/>',
  cap: '<path d="M22 10L12 5 2 10l10 5 10-5z"/><path d="M6 12v5c3 2 9 2 12 0v-5"/>',
  card: '<rect x="2.5" y="5.5" width="19" height="13" rx="2.5"/><path d="M2.5 10h19"/>',
  gear: '<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M4.2 4.2l2.1 2.1M17.7 17.7l2.1 2.1M2 12h3M19 12h3M4.2 19.8l2.1-2.1M17.7 6.3l2.1-2.1"/>',
  out: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/>',
  bell: '<path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
  moon: '<path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/>',
  menu: '<path d="M4 6h16M4 12h16M4 18h16"/>',
  chev: '<path d="M6 9l6 6 6-6"/>',
  back: '<path d="M19 12H5"/><path d="M12 19l-7-7 7-7"/>',
  info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  check: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16 10"/>',
  cal: '<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18M8 3v3M16 3v3"/>',
  lock: '<rect x="4" y="10" width="16" height="11" rx="2.5"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/>',
  copy: '<rect x="9" y="9" width="12" height="12" rx="2"/><path d="M5 15V5a2 2 0 0 1 2-2h10"/>',
  upload: '<path d="M12 16V4"/><path d="M7 9l5-5 5 5"/><path d="M4 16v3a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-3"/>'
};
const svg = (n, extra = '') => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" ${extra}>${ICONS[n]}</svg>`;
const money = (n) => '$' + Math.abs(n).toLocaleString('es-AR', { maximumFractionDigits: 0 });

const ENR = {
  ENF: { name: 'Tecnicatura Superior en Enfermería', short: 'Enfermería', type: 'Carrera' },
  PA: { name: 'Curso de Primeros Auxilios', short: 'Primeros Auxilios', type: 'Curso' },
  SUELTO: { name: 'Cargos sueltos', short: 'Cargo suelto', type: '' }
};

const STATUS = {
  OVERDUE: { label: 'Vencida', tone: 'danger' },
  PENDING: { label: 'Pendiente', tone: 'warning' },
  REVIEW: { label: 'En revisión', tone: 'neutral' }
};

const INVOICES_DEBT = [
  { id: 'f1', number: 'B 0003-00001977', concept: 'Cuota mensual · sep 2026', enr: 'ENF', due: '10/09/2026', total: 550000, status: 'OVERDUE',
    lines: [['Cuota mensual septiembre 2026', 550000]] },
  { id: 'f2', parent: 'f1', number: 'ND 0003-00000214', concept: 'Nota de débito · recargo por mora', enr: 'ENF', due: '21/09/2026', total: 50000, status: 'OVERDUE',
    lines: [['Recargo por mora · 1 mes de atraso de la cuota de sep 2026', 50000]], meta: 'Se calcula sobre el precio de lista de la cuota, sin descuentos. No genera recargo propio.' },
  { id: 'f3', number: 'B 0003-00002104', concept: 'Cuota mensual · oct 2026', enr: 'ENF', due: '10/10/2026', total: 467500, status: 'PENDING',
    lines: [['Cuota mensual octubre 2026', 550000], ['Promoción reinscripción 15% · cuota 1 de 3', -82500]] },
  { id: 'f4', number: 'B 0003-00002131', concept: 'Matrícula 2026', enr: 'PA', due: '15/10/2026', total: 500000, status: 'PENDING',
    lines: [['Matrícula Curso de Primeros Auxilios', 500000]] }
];

const INVOICES_REVIEW = [
  { id: 'r1', number: 'B 0003-00002104', concept: 'Cuota mensual · oct 2026', enr: 'ENF', due: '10/10/2026', total: 467500, status: 'REVIEW',
    lines: [['Cuota mensual octubre 2026', 550000], ['Promoción reinscripción 15% · cuota 1 de 3', -82500]], meta: 'Comprobante subido el 05/10/2026, antes del vencimiento: no vence ni suma recargo mientras lo revisamos.' },
  { id: 'r2', number: 'B 0003-00002131', concept: 'Matrícula 2026', enr: 'PA', due: '15/10/2026', total: 500000, status: 'PENDING',
    lines: [['Matrícula Curso de Primeros Auxilios', 500000]] }
];

const MOVES_BASE = [
  { date: '01/08/2026', kind: 'Factura', concept: 'Cuota mensual · ago 2026', doc: 'B 0003-00001861', enr: 'ENF', debit: 467500 },
  { date: '08/08/2026', kind: 'Pago', concept: 'Pago con Mercado Pago', doc: 'Tarjeta de crédito · 1 cuota', enr: 'ENF', credit: 467500 },
  { date: '22/08/2026', kind: 'Reversión', concept: 'Reversión del pago del 08/08', doc: 'Contracargo de la tarjeta', enr: 'ENF', debit: 467500 },
  { date: '27/08/2026', kind: 'Pago', concept: 'Pago por transferencia', doc: 'Op. 00451234 · aprobado 27/08', enr: 'ENF', credit: 467500 },
  { date: '01/09/2026', kind: 'Factura', concept: 'Cuota mensual · sep 2026', doc: 'B 0003-00001977', enr: 'ENF', debit: 550000 },
  { date: '11/09/2026', kind: 'Nota de débito', concept: 'Recargo por mora · cuota sep', doc: 'ND 0003-00000214', enr: 'ENF', debit: 50000 },
  { date: '12/09/2026', kind: 'Factura', concept: 'Derecho de examen · Anatomía y Fisiología', doc: 'B 0003-00001990', enr: 'SUELTO', debit: 35000 },
  { date: '12/09/2026', kind: 'Factura', concept: 'Derecho de examen · Anatomía y Fisiología', doc: 'B 0003-00001991', enr: 'SUELTO', debit: 35000 },
  { date: '16/09/2026', kind: 'Nota de crédito', concept: 'Anulación por factura duplicada', doc: 'NC 0003-00000088', enr: 'SUELTO', credit: 35000 },
  { date: '18/09/2026', kind: 'Pago', concept: 'Pago con Mercado Pago', doc: 'Dinero en cuenta', enr: 'SUELTO', credit: 35000 },
  { date: '01/10/2026', kind: 'Factura', concept: 'Cuota mensual · oct 2026', doc: 'B 0003-00002104', enr: 'ENF', debit: 467500 },
  { date: '01/10/2026', kind: 'Factura', concept: 'Matrícula 2026', doc: 'B 0003-00002131', enr: 'PA', debit: 500000 }
];
const MOVES_FAVOR = MOVES_BASE.concat([
  { date: '03/10/2026', kind: 'Pago', concept: 'Pago por transferencia', doc: 'Op. 00517702 · aprobado 04/10', enr: 'ENF', credit: 1200000 },
  { date: '04/10/2026', kind: 'Nota de crédito', concept: 'Anulación del recargo de sep', doc: 'NC 0003-00000091 · pago con fecha anterior', enr: 'ENF', credit: 50000 },
  { date: '05/10/2026', kind: 'Pago', concept: 'Pago con Mercado Pago', doc: 'Tarjeta de débito', enr: 'PA', credit: 417500 }
]);
const MOVES_REVIEW = MOVES_BASE.concat([
  { date: '02/10/2026', kind: 'Pago', concept: 'Pago con Mercado Pago', doc: 'Tarjeta de crédito · 3 cuotas', enr: 'ENF', credit: 600000 }
]);

const PAYMENTS_BASE = [
  { paid: '08/08/2026', approved: '08/08/2026', method: 'Mercado Pago', detail: 'Tarjeta de crédito · 1 cuota', amount: 467500, applied: 'Cuota ago 2026', status: ['Revertido', 'danger'], reason: 'Contracargo de la tarjeta el 22/08/2026.' },
  { paid: '25/08/2026', approved: '27/08/2026', method: 'Transferencia', detail: 'Op. 00451234', amount: 467500, applied: 'Cuota ago 2026', status: ['Aprobado', 'success'] },
  { paid: '03/09/2026', approved: null, rejected: '05/09/2026', method: 'Transferencia', detail: 'Op. 00488120', amount: 550000, applied: 'Cuota sep 2026', status: ['Rechazado', 'danger'], reason: 'El comprobante no muestra el CBU del instituto como destino.' },
  { paid: '18/09/2026', approved: '18/09/2026', method: 'Mercado Pago', detail: 'Dinero en cuenta', amount: 35000, applied: 'Derecho de examen', status: ['Aprobado', 'success'] }
];

const SCENARIOS = {
  debt: {
    label: 'Con deuda vencida',
    invoices: INVOICES_DEBT, moves: MOVES_BASE, payments: PAYMENTS_BASE,
    standing: { ENF: ['Con deuda vencida', 'danger'], PA: ['Al día', 'success'] },
    annual: 'blocked'
  },
  review: {
    label: 'Comprobante en revisión',
    invoices: INVOICES_REVIEW, moves: MOVES_REVIEW,
    payments: PAYMENTS_BASE.concat([{ paid: '02/10/2026', approved: '02/10/2026', method: 'Mercado Pago', detail: 'Tarjeta de crédito · 3 cuotas', amount: 600000, applied: 'Cuota sep 2026 y recargo', status: ['Aprobado', 'success'] }, { paid: '05/10/2026', approved: null, method: 'Transferencia', detail: 'Op. 00519833', amount: 467500, applied: 'Cuota oct 2026', status: ['En revisión', 'neutral'] }]),
    standing: { ENF: ['Al día', 'success'], PA: ['Al día', 'success'] },
    annual: 'offer'
  },
  favor: {
    label: 'Saldo a favor',
    invoices: [], moves: MOVES_FAVOR,
    payments: PAYMENTS_BASE.concat([{ paid: '03/10/2026', approved: '04/10/2026', method: 'Transferencia', detail: 'Op. 00517702', amount: 1200000, applied: 'Cuota sep, recargo y cuota oct', status: ['Aprobado', 'success'] }, { paid: '05/10/2026', approved: '05/10/2026', method: 'Mercado Pago', detail: 'Tarjeta de débito', amount: 417500, applied: 'Matrícula 2026', status: ['Aprobado', 'success'] }]),
    standing: { ENF: ['Al día', 'success'], PA: ['Al día', 'success'] },
    annual: 'offer'
  },
  annual: {
    label: 'Pago anual iniciado',
    invoices: [], moves: MOVES_FAVOR.slice(0, -1).concat([{ date: '05/10/2026', kind: 'Pago', concept: 'Pago con Mercado Pago', doc: 'Tarjeta de débito', enr: 'PA', credit: 317500 }]),
    payments: PAYMENTS_BASE,
    standing: { ENF: ['Al día', 'success'], PA: ['Al día', 'success'] },
    annual: 'started'
  }
};

const state = { scenario: 'debt', tab: 'pay', filter: 'ALL', selectedUpTo: null, expanded: new Set(), view: 'account', method: 'mp', drawer: false, movesShown: 8, loading: false, hover: null, sent: new Set() };

function sc() { return SCENARIOS[state.scenario]; }
function statusOf(i) { return state.sent.has(i.id) && i.status === 'PENDING' ? 'REVIEW' : i.status; }
function hasReceipt(i) { return i.status === 'REVIEW' || state.sent.has(i.id); }
function visibleInvoices() { const sel = new Set(selected().map(i => i.id)); return sc().invoices.filter(i => state.filter === 'ALL' || i.enr === state.filter || sel.has(i.id)); }
function payable() { return sc().invoices.filter(i => !hasReceipt(i)); }
function defaultSelection() {
  const p = payable();
  let last = null;
  p.forEach(i => { if (i.status === 'OVERDUE') last = i.id; });
  return last || (p[0] ? p[0].id : null);
}
function selected() {
  if (!state.selectedUpTo) return [];
  const p = payable();
  const idx = p.findIndex(i => i.id === state.selectedUpTo);
  return idx < 0 ? [] : p.slice(0, idx + 1);
}
function previewSet(id) {
  const p = payable();
  const idx = p.findIndex(i => i.id === id);
  return new Set(p.slice(0, idx + 1).map(i => i.id));
}
function balance() {
  return sc().moves.reduce((acc, m) => acc + (m.credit || 0) - (m.debit || 0), 0);
}

function renderSidebar(target) {
  const items = [['home', 'Inicio'], ['book', 'Mis cursos'], ['cap', 'Mis carreras'], ['card', 'Pagos', true], ['gear', 'Opciones']];
  return `
    <div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b></div>
    <nav class="nav" aria-label="Principal">
      ${items.map(([i, l, a]) => `<button class="navitem ${a ? 'active' : ''}" ${a ? 'aria-current="page"' : ''}>${svg(i)}${l}</button>`).join('')}
    </nav>
    <div class="spacer"></div>
    <button class="navitem" style="color:var(--ink-faint)">${svg('out')}Cerrar sesión</button>`;
}

function renderTopbar(title, sub) {
  const dark = document.documentElement.dataset.theme === 'dark' || (!document.documentElement.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);
  return `
  <div class="topbar">
    <button class="iconbtn burger" id="burger" aria-label="Abrir menú">${svg('menu')}</button>
    <div class="grow"><h1>${title}</h1><div class="sub">${sub}</div></div>
    <button class="iconbtn" id="theme" aria-label="Cambiar tema">${svg(dark ? 'sun' : 'moon')}</button>
    <button class="iconbtn" aria-label="Notificaciones">${svg('bell')}<span class="badge">2</span></button>
  </div>`;
}

function renderMockbar() {
  return `<div class="mockbar"><b>Mockup · escenario</b>${Object.entries(SCENARIOS).map(([k, v]) => `<button class="chip" data-scn="${k}" aria-pressed="${state.scenario === k}">${v.label}</button>`).join('')}</div>`;
}

function renderHero() {
  const b = balance();
  const inv = sc().invoices;
  const over = inv.filter(i => statusOf(i) === 'OVERDUE').reduce((a, i) => a + i.total, 0);
  const pend = inv.filter(i => statusOf(i) === 'PENDING').reduce((a, i) => a + i.total, 0);
  const rev = inv.filter(i => statusOf(i) === 'REVIEW').reduce((a, i) => a + i.total, 0);
  let verdict, note;
  if (b < 0) {
    verdict = `<div class="verdict owes"><span class="word">Debés</span><span class="mono">${money(b)}</span></div>`;
    note = over > 0 ? 'Tenés facturas vencidas: siguen sumando recargo por mora cada mes hasta que las pagues.' : rev > 0 ? 'Parte de lo que debés ya tiene un comprobante en revisión. Cuando lo aprobemos, se descuenta del saldo.' : '';
  } else if (b > 0) {
    verdict = `<div class="verdict favor"><span class="word">Tenés a favor</span><span class="mono">${money(b)}</span></div>`;
    note = 'Se usa solo para cubrir tu deuda más vencida; si no debés nada, se descuenta de la próxima factura. Si querés que te lo devolvamos, pedilo en Secretaría.';
  } else {
    verdict = `<div class="verdict zero"><span class="word">Estás al día</span><span class="mono">$0</span></div>`;
    note = '';
  }
  const parts = [];
  if (over) parts.push(`<span class="over">Vencido <b>${money(over)}</b></span>`);
  if (pend) parts.push(`<span>Por vencer <b>${money(pend)}</b></span>`);
  if (rev) parts.push(`<span>En revisión <b>${money(rev)}</b></span>`);
  const st = sc().standing;
  return `
  <section class="glass hero" aria-label="Saldo de la cuenta corriente">
    <div style="min-width:0">
      <div class="label">Saldo de tu cuenta corriente · al 06/10/2026</div>
      ${verdict}
      ${parts.length ? `<div class="breakdown">${parts.join('')}</div>` : ''}
      ${note ? `<div class="note">${note}</div>` : ''}
    </div>
    <div class="enrolls" aria-label="Estado de pago por inscripción">
      <div class="label">Estado por inscripción</div>
      ${['ENF', 'PA'].map(k => `<div class="enroll"><span>${ENR[k].name}</span><span class="pill ${st[k][1]}"><span class="dot"></span>${st[k][0]}</span></div>`).join('')}
    </div>
  </section>`;
}

function renderAnnual() {
  const mode = sc().annual;
  if (mode === 'blocked') {
    return `
    <section class="glass annual blocked">
      <div class="ico">${svg('lock')}</div>
      <div class="txt"><b>Pago anual 2027 con 15% de descuento</b><p>Disponible hasta el 28/02/2027. Para pedirlo, primero pagá las facturas vencidas.</p></div>
      <button class="btn outline sm" disabled>Ver pago anual</button>
    </section>`;
  }
  if (mode === 'offer') {
    return `
    <section class="glass annual">
      <div class="ico">${svg('cal')}</div>
      <div class="txt"><b>Pagá el año 2027 y ahorrá 15%</b><p>10 cuotas de marzo a diciembre por <span class="mono">${money(4675000)}</span> en vez de <span class="mono">${money(5500000)}</span>. La matrícula se paga aparte. Disponible hasta el 28/02/2027.</p></div>
      <button class="btn outline sm" id="annual-open">Ver pago anual</button>
    </section>`;
  }
  return `
  <section class="glass annual">
    <div class="ico">${svg('cal')}</div>
    <div class="txt"><b>Pago anual 2027 esperando tu pago</b><p>Te quedan <span class="countdown" id="cd">41 h 12 min</span> para iniciar el pago de <span class="mono">${money(4675000)}</span>. Si no lo iniciás a tiempo, seguís con cuotas mensuales.</p></div>
    <button class="btn gradient sm" id="annual-pay">Pagar ${money(4675000)}</button>
  </section>`;
}

function renderTabs() {
  const p = payable();
  const n = p.length;
  const tone = p.some(i => i.status === 'OVERDUE') ? 'danger' : 'warning';
  const tabs = [['pay', 'A pagar', n], ['moves', 'Movimientos'], ['payments', 'Pagos']];
  return `<div class="tabs" role="tablist" id="tabs"><span class="slider" id="slider"></span>${tabs.map(([k, l, c]) => `<button role="tab" data-tab="${k}" aria-selected="${state.tab === k}">${l}${c ? `<span class="count ${tone}">${c}</span>` : ''}</button>`).join('')}</div>`;
}

function renderFilter() {
  return `<div class="select-wrap"><label for="enr-filter" class="sr" style="position:absolute;left:-9999px">Inscripción</label>
    <select class="select" id="enr-filter">
      <option value="ALL" ${state.filter === 'ALL' ? 'selected' : ''}>Todas las inscripciones</option>
      ${Object.entries(ENR).map(([k, v]) => `<option value="${k}" ${state.filter === k ? 'selected' : ''}>${v.name}</option>`).join('')}
    </select>${svg('chev')}</div>`;
}

function invoiceRowActions(inv, idx) {
  if (hasReceipt(inv)) return `<button class="btn ghost sm" data-goto="payments">Ver comprobante</button>`;
  const isEnd = state.selectedUpTo === inv.id;
  return `<button class="btn ${isEnd ? 'gradient' : 'outline'} sm" data-upto="${inv.id}" role="radio" aria-checked="${isEnd}" aria-label="Pagar desde la más vencida hasta ${inv.concept}" style="${isEnd ? 'box-shadow:none' : ''}">${isEnd ? 'Pagás hasta acá' : 'Pagar hasta acá'}</button>`;
}

function renderPayTab() {
  const inv = visibleInvoices();
  if (state.loading) return renderSkeleton();
  if (!inv.length) {
    return `<div class="glass tablecard"><div class="empty"><div class="eico">${svg('check')}</div><b>No tenés facturas para pagar</b><p>${state.filter === 'ALL' ? 'Cuando se emita una nueva factura la vas a ver acá, con su vencimiento.' : 'Esta inscripción no tiene facturas impagas.'}</p></div></div>`;
  }
  const sel = new Set(selected().map(i => i.id));
  const prev = state.hover ? previewSet(state.hover) : new Set();
  const statusCell = (i) => {
    const s = STATUS[statusOf(i)];
    const extra = state.sent.has(i.id) && i.status === 'OVERDUE' ? '<span class="byorder" style="color:var(--ink-faint)">Comprobante en revisión</span>' : '';
    return `<span class="pill ${s.tone}">${s.label}</span>${sel.has(i.id) ? '<span class="incl">✓ Incluida en el pago</span>' : ''}${extra}`;
  };
  const outOfFilter = (i) => state.filter !== 'ALL' && i.enr !== state.filter ? '<span class="byorder">Se incluye por orden de pago</span>' : '';
  const rows = inv.map((i) => {
    const open = state.expanded.has(i.id);
    const cls = ['row', i.parent ? 'sub-row' : '', sel.has(i.id) ? 'in-sel' : '', !sel.has(i.id) && prev.has(i.id) ? 'preview' : ''].join(' ');
    return `
      <tr class="${cls}">
        <td class="c-pl concept"><b>${i.concept}</b><small>${i.number} · ${ENR[i.enr].short}</small>${outOfFilter(i)}</td>
        <td class="muted">${i.due}</td>
        <td class="num mono">${money(i.total)}</td>
        <td>${statusCell(i)}</td>
        <td class="c-pr"><div class="actions" role="radiogroup" aria-label="Hasta qué factura pagás">${invoiceRowActions(i)}<button class="chev" data-exp="${i.id}" aria-expanded="${open}" aria-label="Ver renglones de ${i.concept}">${svg('chev')}</button></div></td>
      </tr>
      ${open ? `<tr class="detail"><td colspan="5">${renderLines(i)}</td></tr>` : ''}`;
  }).join('');
  const cards = inv.map(i => {
    const open = state.expanded.has(i.id);
    return `<div class="mcard ${i.parent ? 'sub' : ''} ${sel.has(i.id) ? 'in-sel' : ''}">
      <div class="top"><div class="concept"><b>${i.parent ? 'Recargo de la cuota de sep' : i.concept}</b><small>${ENR[i.enr].short} · vence ${i.due}</small>${outOfFilter(i)}</div><span class="amt">${money(i.total)}</span></div>
      <div class="bot"><span>${statusCell(i)}</span><div class="actions">${invoiceRowActions(i)}<button class="chev" data-exp="${i.id}" aria-expanded="${open}" aria-label="Ver renglones">${svg('chev')}</button></div></div>
      ${open ? renderLines(i) : ''}
    </div>`;
  }).join('');
  return `
  <div class="glass tablecard">
    <div class="tscroll"><table>
      <thead><tr><th class="c-pl">Concepto</th><th>Vencimiento</th><th class="num">Total</th><th>Estado</th><th class="c-pr"></th></tr></thead>
      <tbody>${rows}</tbody>
    </table></div>
    <div class="cards">${cards}</div>
    <div class="help">${svg('info')}<span>Las facturas se pagan completas y en orden, desde la más vencida. La nota de débito por recargo se paga después de su cuota.</span></div>
  </div>
  ${renderPaybar()}`;
}

function renderLines(i) {
  const total = i.lines.reduce((a, l) => a + l[1], 0);
  return `<div class="lines">
    ${i.lines.map(([l, a]) => `<span>${l}</span><span class="num mono ${a < 0 ? 'minus' : ''}">${a < 0 ? '− ' : ''}${money(a)}</span>${l.startsWith('Beca') ? '<span class="meta">Las becas se aplican desde la próxima cuota que se emite; no modifican cuotas ya emitidas.</span>' : ''}`).join('')}
    <span class="tot">Total</span><span class="tot num mono">${money(total)}</span>
    ${i.meta ? `<span class="meta">${i.meta}</span>` : ''}
  </div>`;
}

function renderPaybar() {
  const s = selected();
  if (!s.length) return '';
  const total = s.reduce((a, i) => a + i.total, 0);
  const label = s.length === 1 ? '1 factura' : `${s.length} facturas`;
  const hasOver = s.some(i => i.status === 'OVERDUE');
  return `<div class="glass paybar" role="region" aria-label="Resumen del pago">
    <div class="sum"><small>${label}${hasOver ? ' · incluye lo vencido' : ''}</small><b>${money(total)}</b></div>
    <button class="btn ghost sm" id="clear-sel">Quitar selección</button>
    <button class="btn gradient" id="go-pay">Pagar ${money(total)}</button>
  </div>`;
}

function renderMovesTab() {
  if (state.loading) return renderSkeleton();
  const all = sc().moves.filter(m => state.filter === 'ALL' || m.enr === state.filter);
  let run = 0;
  const withBal = all.map(m => { run += (m.credit || 0) - (m.debit || 0); return { ...m, bal: run }; }).reverse();
  const shown = withBal.slice(0, state.movesShown);
  const balCell = (b) => `<span class="${b < 0 ? 'bal-neg' : b > 0 ? 'bal-pos' : ''}">${b < 0 ? '−' : b > 0 ? '+' : ''}${money(b)}</span>`;
  const showBal = state.filter === 'ALL';
  const balHead = 'Saldo';
  if (!all.length) return emptyCard('Todavía no hay movimientos', state.filter === 'ALL' ? 'Cuando se emita tu primera factura o registremos un pago, lo vas a ver acá.' : 'Esta inscripción no tiene movimientos.');
  const rows = shown.map(m => `
    <tr class="row">
      <td class="c-pl muted">${m.date}</td>
      <td class="concept"><b>${m.concept}</b><small>${m.kind} · ${m.doc} · ${ENR[m.enr].short}</small></td>
      <td class="num mono debit">${m.debit ? money(m.debit) : '<span class="muted">—</span>'}</td>
      <td class="num mono credit">${m.credit ? money(m.credit) : '<span class="muted">—</span>'}</td>
      ${showBal ? `<td class="num mono c-pr">${balCell(m.bal)}</td>` : ''}
    </tr>`).join('');
  const cards = shown.map(m => `<div class="mcard">
      <div class="top"><div class="concept"><b>${m.concept}</b><small>${m.date} · ${m.kind}</small></div><span class="amt ${m.credit ? 'credit' : ''}">${m.credit ? '+' : '−'}${money(m.credit || m.debit)}</span></div>
      <div class="bot"><span>${m.doc}</span>${showBal ? `<span>${balHead}: <b class="mono">${balCell(m.bal)}</b></span>` : ''}</div>
    </div>`).join('');
  return `
  <div class="glass tablecard wide">
    <div class="tscroll"><table>
      <thead><tr><th class="c-pl">Fecha</th><th>Concepto</th><th class="num">Débito</th><th class="num">Crédito</th>${showBal ? `<th class="num c-pr">${balHead}</th>` : ''}</tr></thead>
      <tbody>${rows}</tbody>
    </table></div>
    <div class="cards">${cards}</div>
    ${showBal ? '' : `<div class="help">${svg('info')}<span>Con un filtro activo no mostramos el saldo corrido: tu saldo es uno solo para todas tus inscripciones.</span></div>`}
    ${withBal.length > state.movesShown ? `<div class="loadmore"><button class="btn ghost sm" id="more">Ver movimientos anteriores (${withBal.length - state.movesShown})</button></div>` : ''}
    <div class="help">${svg('info')}<span>Débito: lo que se te cobra (facturas, recargos, reversiones). Crédito: lo que pagaste o se te reconoce (pagos, notas de crédito). El saldo negativo es deuda.</span></div>
  </div>`;
}

function renderPaymentsTab() {
  if (state.loading) return renderSkeleton();
  const list = sc().payments.slice().reverse();
  if (!list.length) return emptyCard('Todavía no hiciste pagos', 'Acá vas a ver cada pago con su fecha, la fecha en que lo aprobamos y, si lo rechazamos, el motivo.');
  const rows = list.map(p => `
    <tr class="row">
      <td class="c-pl concept"><b>${p.method}</b><small>${p.detail}</small></td>
      <td>${p.applied}</td>
      <td class="num mono">${money(p.amount)}</td>
      <td class="muted">${p.paid}</td>
      <td class="muted">${p.approved || (p.rejected ? `<span class="muted">Rechazado ${p.rejected}</span>` : '—')}</td>
      <td class="c-pr"><span class="pill ${p.status[1]}">${p.status[0]}</span>${p.reason ? `<span class="reason">${p.reason}</span>` : ''}</td>
    </tr>`).join('');
  const cards = list.map(p => `<div class="mcard">
      <div class="top"><div class="concept"><b>${p.method} · ${p.applied}</b><small>${p.detail}</small></div><span class="amt">${money(p.amount)}</span></div>
      <div class="bot"><span>Pagado ${p.paid} · ${p.approved ? 'aprobado ' + p.approved : p.rejected ? 'rechazado ' + p.rejected : 'sin aprobar'}</span><span class="pill ${p.status[1]}">${p.status[0]}</span></div>
      ${p.reason ? `<span class="reason">${p.reason}</span>` : ''}
    </div>`).join('');
  return `
  <div class="glass tablecard wide">
    <div class="tscroll"><table>
      <thead><tr><th class="c-pl">Medio</th><th>Se aplicó a</th><th class="num">Monto</th><th>Fecha de pago</th><th>Fecha de aprobación</th><th class="c-pr">Estado</th></tr></thead>
      <tbody>${rows}</tbody>
    </table></div>
    <div class="cards">${cards}</div>
  </div>`;
}

function emptyCard(title, text) {
  return `<div class="glass tablecard"><div class="empty"><div class="eico" style="background:var(--neutral-bg);color:var(--ink-faint)">${svg('info')}</div><b>${title}</b><p>${text}</p></div></div>`;
}

function renderSkeleton() {
  return `<div class="glass tablecard" style="padding:18px 20px; display:flex; flex-direction:column; gap:16px">${[1, 2, 3, 4].map(() => `<div style="display:flex; gap:16px; align-items:center"><div class="skel" style="width:40%"></div><div class="skel" style="width:16%"></div><div class="skel" style="width:14%"></div><div class="skel" style="width:70px; height:22px; border-radius:100px"></div></div>`).join('')}</div>`;
}

function renderAccount() {
  return `
    ${renderTopbar('Cuenta corriente', 'Todo lo que se te facturó y pagaste, en carrera, cursos y cargos sueltos')}
    ${renderMockbar()}
    ${renderHero()}
    ${renderAnnual()}
    <div style="display:flex; flex-wrap:wrap; gap:12px; justify-content:space-between; align-items:center">${renderTabs()}${renderFilter()}</div>
    <div class="tabpanel" role="tabpanel">${state.tab === 'pay' ? renderPayTab() : state.tab === 'moves' ? renderMovesTab() : renderPaymentsTab()}</div>`;
}

function renderPayPage() {
  const isAnnual = state.view === 'pay-annual';
  const items = isAnnual
    ? [{ concept: 'Pago anual 2027', sub: '10 cuotas mar–dic · 15% de descuento', total: 4675000, status: null }]
    : selected().map(i => ({ concept: i.concept, sub: `${ENR[i.enr].short} · vence ${i.due}`, total: i.total, status: i.status, due: i.due }));
  const total = items.reduce((a, i) => a + i.total, 0);
  const overdueItems = items.filter(i => i.status === 'OVERDUE');
  const trBlocked = false;
  const methodTabs = `<div class="tabs" role="tablist" id="mtabs"><span class="slider" id="mslider"></span><button role="tab" data-method="mp" aria-selected="${state.method === 'mp'}">Mercado Pago</button><button role="tab" data-method="tr" aria-selected="${state.method === 'tr'}" ${trBlocked ? 'disabled aria-disabled="true" style="opacity:.5;cursor:not-allowed"' : ''}>Transferencia</button></div>`;
  const trBlockedNotice = '';
  const mp = `
    <div class="notice neutral">Vas a pagar exactamente <b class="mono">${money(total)}</b>. Te llevamos a Mercado Pago para elegir tarjeta o dinero en cuenta, y al volver ves el resultado acá.</div>
    <button class="btn gradient" id="mp-go">Ir a Mercado Pago</button>`;
  const tr = `
    <div class="bank">
      <span>Titular</span><span>Instituto Agustina Bermejo S.R.L.</span><span></span>
      <span>CBU</span><span class="mono">0170099220000067894321</span><button class="chev" data-copy="0170099220000067894321" aria-label="Copiar CBU">${svg('copy')}</button>
      <span>Alias</span><span class="mono">INSTITUTO.BERMEJO.PAGOS</span><button class="chev" data-copy="INSTITUTO.BERMEJO.PAGOS" aria-label="Copiar alias">${svg('copy')}</button>
    </div>
    <div class="fields">
      <div class="field"><label for="tr-amount">Monto transferido</label><input class="input mono" id="tr-amount" placeholder="${money(total)}" inputmode="decimal"><small>El monto exacto que figura en el comprobante.</small></div>
      <div class="field"><label for="tr-date">Fecha de la transferencia</label><input class="input" id="tr-date" type="date" value="2026-10-06"></div>
      <div class="field full"><label for="tr-op">Número de operación</label><input class="input mono" id="tr-op" placeholder="Figura en el comprobante del banco"></div>
      <div class="field full"><label for="tr-file">Comprobante (PDF o imagen)</label><label class="drop" for="tr-file">${svg('upload', 'style="width:18px;height:18px;vertical-align:-4px"')} Elegí el archivo o arrastralo acá</label><input id="tr-file" type="file" accept="image/*,.pdf" hidden></div>
    </div>
    <div id="amount-warn"></div>
    ${overdueItems.length ? `<div class="notice warning"><b>Lo vencido no cuenta como pago a tiempo.</b> ${overdueItems.map(i => i.concept + ' venció el ' + i.due).join(' y ')}: podés pagarlo por transferencia, pero el recargo por mora corre igual hasta que aprobemos el pago.</div>` : ''}
    <div class="notice neutral">Una factura que todavía no venció queda protegida si subís el comprobante hasta su vencimiento, de una transferencia hecha hasta esa fecha: mientras lo revisamos no vence ni suma recargo.</div>
    <div class="field"><label>Qué pasa con cada factura</label><div class="outcome" id="outcome">${renderOutcome(items, isAnnual, '2026-10-06')}</div></div>
    <button class="btn gradient" id="tr-send">Enviar comprobante</button>`;
  return `
    ${renderTopbar(isAnnual ? 'Pagar el año 2027' : 'Pagar facturas', 'Las facturas se pagan completas')}
    <button class="back" id="back">${svg('back')}Volver a Cuenta corriente</button>
    <div class="pay-grid">
      <section class="glass panel" aria-label="Qué vas a pagar">
        <h2>Qué vas a pagar</h2>
        <div class="sumlist">${items.map(i => `<div class="sumrow"><div><b style="font-weight:600">${i.concept}</b><small>${i.sub}</small></div><div style="text-align:right"><span class="mono">${money(i.total)}</span>${i.status ? `<div style="margin-top:4px"><span class="pill ${STATUS[i.status].tone}">${STATUS[i.status].label}</span></div>` : ''}</div></div>`).join('')}</div>
        <div class="sumtot"><span>Total</span><span class="mono">${money(total)}</span></div>
      </section>
      <section class="glass panel" aria-label="Cómo vas a pagar">
        <h2>Cómo vas a pagar</h2>
        ${methodTabs}
        ${trBlockedNotice}
        <div class="tabpanel" style="display:flex; flex-direction:column; gap:14px">${state.method === 'mp' ? mp : tr}</div>
      </section>
    </div>`;
}

function toIso(d) { const [dd, mm, yy] = d.split('/'); return `${yy}-${mm}-${dd}`; }
function fmtIso(iso) { const [y, m, d] = iso.split('-'); return `${d}/${m}/${y}`; }
function renderOutcome(items, isAnnual, trDate) {
  const today = '2026-10-06';
  if (isAnnual) {
    const ok = trDate && trDate <= today && trDate >= '2026-10-05';
    return `<div class="ln"><i class="${ok ? 'success' : 'warning'}"></i><span><b>Pago anual 2027:</b> ${ok ? `transferencia del ${fmtIso(trDate)}, dentro del plazo. Si la aprobamos, se emite la factura anual aunque la revisión tarde más.` : `la transferencia tiene que ser dentro del plazo (te quedan <span class="countdown">41 h 12 min</span>); si no, seguís con cuotas mensuales.`}</span></div>`;
  }
  return items.map(i => {
    if (i.status === 'OVERDUE') return `<div class="ln"><i class="warning"></i><span><b>${i.concept}:</b> ya venció el ${i.due}. Se paga con esta transferencia, pero no cuenta como pago a tiempo: el recargo corre igual.</span></div>`;
    const due = toIso(i.due);
    if (!trDate || trDate > today) return `<div class="ln"><i class="neutral"></i><span><b>${i.concept}:</b> poné la fecha de la transferencia para ver si llega a tiempo.</span></div>`;
    if (trDate <= due) return `<div class="ln"><i class="success"></i><span><b>${i.concept}:</b> transferencia del ${fmtIso(trDate)}, antes del vencimiento del ${i.due}. Mientras revisamos el comprobante no vence ni suma recargo.</span></div>`;
    return `<div class="ln"><i class="warning"></i><span><b>${i.concept}:</b> la transferencia es posterior al vencimiento del ${i.due}: no cuenta como pago a tiempo y corre el recargo.</span></div>`;
  }).join('');
}

function moveSlider(listId, sliderId) {
  const list = document.getElementById(listId);
  const slider = document.getElementById(sliderId);
  if (!list || !slider) return;
  const active = list.querySelector('[aria-selected="true"]');
  if (!active) return;
  slider.style.width = active.offsetWidth + 'px';
  slider.style.transform = `translateX(${active.offsetLeft}px)`;
}

function toast(msg) {
  const el = document.createElement('div');
  el.className = 'toast';
  el.setAttribute('role', 'status');
  el.innerHTML = svg('check') + `<span>${msg}</span>`;
  document.body.appendChild(el);
  setTimeout(() => el.remove(), 3200);
}

function render() {
  document.getElementById('sidebar').innerHTML = renderSidebar();
  document.getElementById('main').innerHTML = state.view === 'account' ? renderAccount() : renderPayPage();
  document.getElementById('overlay').innerHTML = state.drawer ? `<div class="drawer-bg" id="drawer-bg"></div><aside class="drawer">${renderSidebar()}</aside>` : '';
  requestAnimationFrame(() => { moveSlider('tabs', 'slider'); moveSlider('mtabs', 'mslider'); });
}

function setTheme() {
  const root = document.documentElement;
  const dark = root.dataset.theme === 'dark' || (!root.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);
  root.dataset.theme = dark ? 'light' : 'dark';
  render();
}

document.addEventListener('click', (e) => {
  const t = e.target.closest('button, [data-scn]');
  if (!t) { if (e.target.id === 'drawer-bg') { state.drawer = false; render(); } return; }
  if (t.id === 'theme') return setTheme();
  if (t.id === 'burger') { state.drawer = true; return render(); }
  if (t.dataset.scn) {
    state.scenario = t.dataset.scn; state.sent = new Set(); state.filter = 'ALL'; state.selectedUpTo = defaultSelection(); state.expanded = new Set(); state.view = 'account'; state.loading = true; state.movesShown = 8;
    render();
    setTimeout(() => { state.loading = false; render(); }, 450);
    return;
  }
  if (t.dataset.tab) { state.tab = t.dataset.tab; return render(); }
  if (t.dataset.goto) { state.tab = t.dataset.goto; return render(); }
  if (t.dataset.method) { if (t.disabled) return; state.method = t.dataset.method; return render(); }
  if (t.dataset.upto) { state.selectedUpTo = t.dataset.upto; state.hover = null; return render(); }
  if (t.dataset.exp) { const id = t.dataset.exp; state.expanded.has(id) ? state.expanded.delete(id) : state.expanded.add(id); return render(); }
  if (t.dataset.copy) {
    const v = t.dataset.copy;
    navigator.clipboard?.writeText(v).then(() => toast('Copiado'), () => toast('Seleccioná el dato y copialo a mano'));
    return;
  }
  if (t.id === 'clear-sel') { state.selectedUpTo = null; return render(); }
  if (t.id === 'go-pay') { state.view = 'pay'; state.method = 'mp'; window.scrollTo(0, 0); return render(); }
  if (t.id === 'annual-open' || t.id === 'annual-pay') { state.view = 'pay-annual'; state.method = 'mp'; window.scrollTo(0, 0); return render(); }
  if (t.id === 'back') { state.view = 'account'; return render(); }
  if (t.id === 'more') { state.movesShown += 8; return render(); }
  if (t.id === 'mp-go') { toast('Te estamos llevando a Mercado Pago…'); return; }
  if (t.id === 'tr-send') { selected().forEach(i => state.sent.add(i.id)); state.selectedUpTo = defaultSelection(); state.view = 'account'; state.tab = 'pay'; render(); toast('Recibimos tu comprobante. Te avisamos cuando lo revisemos.'); return; }
});

document.addEventListener('change', (e) => {
  if (e.target.id === 'enr-filter') { state.filter = e.target.value; state.selectedUpTo = defaultSelection(); render(); }
  if (e.target.id === 'tr-date') {
    const isAnnual = state.view === 'pay-annual';
    const items = isAnnual ? [] : selected().map(i => ({ concept: i.concept, status: i.status, due: i.due }));
    document.getElementById('outcome').innerHTML = renderOutcome(items, isAnnual, e.target.value);
  }
  if (e.target.id === 'tr-file' && e.target.files[0]) { document.querySelector('label.drop').textContent = e.target.files[0].name; }
});

document.addEventListener('input', (e) => {
  if (e.target.id !== 'tr-amount') return;
  const typed = parseFloat(e.target.value.replace(/[^\d,]/g, '').replace(',', '.')) || 0;
  const total = state.view === 'pay-annual' ? 4675000 : selected().reduce((a, i) => a + i.total, 0);
  const warn = document.getElementById('amount-warn');
  if (typed && typed < total) warn.innerHTML = `<div class="notice warning"><b>El monto es menor al total.</b> Si transferiste ${money(typed)}, el dinero queda a tu favor en la cuenta y ninguna factura se da por pagada hasta completar ${money(total)}.</div>`;
  else if (typed > total) warn.innerHTML = `<div class="notice neutral">Lo que sobre (${money(typed - total)}) queda a tu favor: cubre tu deuda más vencida o, si no debés nada, se descuenta de la próxima factura.</div>`;
  else warn.innerHTML = '';
});

function preview(e) {
  const b = e.target.closest('[data-upto]');
  const id = b ? b.dataset.upto : null;
  if (id !== state.hover) {
    state.hover = id;
    if (state.view === 'account' && state.tab === 'pay') {
      const prev = id ? previewSet(id) : new Set();
      const sel = new Set(selected().map(i => i.id));
      const inv = visibleInvoices();
      document.querySelectorAll('.tablecard tbody tr.row').forEach((tr, i) => {
        const inv_i = inv[i];
        if (!inv_i) return;
        tr.classList.toggle('preview', !sel.has(inv_i.id) && prev.has(inv_i.id));
      });
    }
  }
}
document.addEventListener('mouseover', preview);
document.addEventListener('focusin', preview);

window.addEventListener('resize', () => { moveSlider('tabs', 'slider'); moveSlider('mtabs', 'mslider'); });
state.selectedUpTo = defaultSelection();
render();
</script>

```
