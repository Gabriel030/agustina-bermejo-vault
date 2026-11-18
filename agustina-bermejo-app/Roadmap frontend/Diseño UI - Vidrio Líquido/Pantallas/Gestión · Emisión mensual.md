---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Facturación › Emisión mensual (fase 11b-F1)
rol: Director / Administrativo
archivo original: GestionEmisionMensual.html
artifact: https://claude.ai/artifact/5xnfyvw3HbotDt6jSs5Lzy
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Gestión · Emisión mensual

Operación de la corrida mensual de facturación: estado del período, ítems con reintento, simulación previa, emisión manual de recuperación (solo Director) e historial. Contratos: `/monthly-invoice-runs` (listado, detalle, `/items`, `/items/{id}/retries`), `/monthly-invoice-runs/simulations`, `/monthly-invoice-runs/manual-issuances`. Reglas: precio del día 1 del período, vencimiento = emisión + días (D-509, D-511).

Mockup: [Artifact](https://claude.ai/artifact/5xnfyvw3HbotDt6jSs5Lzy). La barra punteada superior cambia escenario (Completada, Con fallas, Reintentos agotados, No corrió, En curso) y rol.

## Componentes a usar
- `PageContainer` con `title` y acción (`Simular emisión`, `Button gradient` solo Director con corrida inexistente; `outline` en el resto).
- `MonthPicker` para el período (los meses con corrida deshabilitan la emisión; no se puede avanzar más allá del mes en curso).
- `StatCard` x3 (Emitidas, Fallidas, Reintentos agotados) con ícono + `InfoTip`/`Tooltip`; `ProgressBar` en estado En curso.
- `StatusPill` para estado de corrida y resultado de ítem (tonos: success, warning, danger, neutral, accent).
- `Tabs` `segmented` (Ítems | Historial) con contador.
- `DataTable` (TanStack v8) con `meta.filterable` en Tipo, Resultado, Estado y Disparador; `renderExpanded` para el detalle; `mobileLayout="scroll"` con primera columna fija.
- `DropdownMenu` por fila (Reintentar ahora, Ver legajo); `Button outline sm` para la acción masiva.
- `GlassCard`, `Skeleton`, `EmptyState`, `toast`, `Dialog` (único: confirmación irreversible de la emisión).
- Componentes nuevos a crear (dominio billing/monthly-run): `MonthlyRunHeader` (período + estado + disparador), `RunCounterCards`, `MonthlyRunItemsTable`, `ManualIssuanceSimulationPanel` (KPIs, alertas, checklist de precondiciones, detalle por inscripción), `ManualIssuanceConfirmDialog`, `RunSupervisionBanner` (alertas del vigía), `MonthlyRunHistoryTable`. Justificación: ningún componente existente cubre el panel de simulación con checklist ni el banner del vigía.

## Revisión ux-advisor
Incorporados (previa): un solo CTA que abre la simulación como panel (no tab); 3 cards en vez de 4 ("ya emitidas" como dato secundario); checklist de precondiciones en vez de tooltip sobre botón deshabilitado; acción masiva en la tabla y menú por fila; fila expandible con motivo, código, intentos y próximo reintento; Emitir ausente para Administrativo con texto "La emisión la hace dirección"; estado En curso con barra de progreso; solo tabs Ítems | Historial; banner por motivo común con enlace a Precios; filtro de Resultado aplicado desde el banner del vigía.
Incorporados (posterior): botón único "Simular emisión" (el de emitir vive solo dentro del panel); contador del tab en warning si solo hay fallidas y danger si hay agotados; En curso deshabilita Simular; primera columna fija en móvil; "Mostrando N de 437"; `aria-label` con nombre del alumno; cards sin hover de elevación (no son clickeables).
Descartados: reemplazar el Dialog por un segundo paso en el panel (el pedido explícito es Dialog para la acción irreversible); botón de confirmar con gradient en vez de destructive (evita dos gradient simultáneos); separar "Reintentar agotados" de "Reintentar fallidos" (se deja una masiva única, a decidir con Gabriel); quitar el detalle expandible duplicado.

## Código fuente
```html
<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Emisión mensual</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700;800&display=swap">
<style>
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
  --warning-ink: oklch(40% 0.1 78);
  --success-ink: oklch(36% 0.09 155);
  --danger: oklch(56% 0.17 25);
  --danger-bg: oklch(88% 0.07 25);
  --neutral-bg: oklch(87% 0.014 260);
  --neutral-ink: oklch(40% 0.01 260);
  --dialog-bg: oklch(97% 0.004 245);
  --shimmer-hi: oklch(99% 0.01 240 / 0.9);
  --on-accent: oklch(99% 0 0);
  --font-head: 'Sora', 'Segoe UI', system-ui, sans-serif;
  --font-body: 'Manrope', 'Segoe UI', system-ui, sans-serif;
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme='light']) {
    --bg1: oklch(20% 0.025 260); --bg2: oklch(16% 0.03 270); --bg3: oklch(18% 0.03 245);
    --surface: oklch(26% 0.02 260 / 0.55); --border: oklch(38% 0.02 260 / 0.55);
    --ink: oklch(95% 0.01 260); --ink-soft: oklch(80% 0.015 260); --ink-faint: oklch(60% 0.02 260);
    --accent: oklch(74% 0.13 225); --accent-2: oklch(76% 0.12 292); --accent-soft: oklch(30% 0.06 225);
    --success: oklch(70% 0.14 155); --success-bg: oklch(28% 0.06 155);
    --warning: oklch(76% 0.15 78); --warning-bg: oklch(30% 0.07 78); --warning-ink: oklch(82% 0.13 78); --success-ink: oklch(80% 0.14 155);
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
  --warning: oklch(76% 0.15 78); --warning-bg: oklch(30% 0.07 78); --warning-ink: oklch(82% 0.13 78); --success-ink: oklch(80% 0.14 155);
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
.tnum { font-variant-numeric: tabular-nums; }
.shell { display: flex; gap: 20px; padding: 20px; min-height: 100vh; }
.glass { background: var(--surface); backdrop-filter: blur(22px) saturate(160%); -webkit-backdrop-filter: blur(22px) saturate(160%); border: 1px solid var(--border); border-radius: 22px; box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 12px 32px -12px oklch(30% 0.05 260 / 0.18); }
.glass.interactive { transition: transform .3s cubic-bezier(.22,1,.36,1), box-shadow .3s ease; }
.glass.interactive:hover { transform: translateY(-2px); box-shadow: 0 16px 36px -12px oklch(30% 0.05 260 / 0.28); }

.sidebar { width: 232px; flex-shrink: 0; display: flex; flex-direction: column; padding: 24px 18px; position: sticky; top: 20px; height: calc(100vh - 40px); }
.brand { display: flex; align-items: center; gap: 10px; padding: 0 8px 24px; }
.logo { width: 34px; height: 34px; border-radius: 11px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); display: grid; place-items: center; color: var(--on-accent); font-family: var(--font-head); font-weight: 700; font-size: 15px; }
.brand b { font-family: var(--font-head); font-weight: 600; font-size: 15px; }
.nav { display: flex; flex-direction: column; gap: 2px; overflow-y: auto; }
.navitem { display: flex; align-items: center; gap: 12px; padding: 10px 14px; border-radius: 14px; color: var(--ink-soft); font-weight: 500; font-size: 14px; cursor: pointer; border: 0; background: none; text-align: left; transition: transform .35s cubic-bezier(.22,1,.36,1); }
.navitem:hover { transform: translateX(3px); }
.navitem.active { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); font-weight: 600; }
.navitem svg, .ic { width: 18px; height: 18px; flex-shrink: 0; }
.spacer { flex: 1; }

.main { flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 16px; }
.topbar { display: flex; align-items: center; gap: 12px; flex-wrap: wrap; }
.topbar h1 { font-family: var(--font-head); font-weight: 700; font-size: 24px; letter-spacing: -0.015em; margin: 0; text-wrap: balance; }
.grow { flex: 1; min-width: 0; }
.iconbtn { width: 42px; height: 42px; border-radius: 14px; background: var(--surface); border: 1px solid var(--border); display: grid; place-items: center; cursor: pointer; flex-shrink: 0; transition: transform .25s cubic-bezier(.22,1,.36,1); }
.iconbtn:hover { transform: scale(1.06); }
.iconbtn svg { width: 17px; height: 17px; }
.burger { display: none; }

.mockbar { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 10px 14px; border-radius: 16px; border: 1px dashed var(--border); color: var(--ink-faint); font-size: 12.5px; }
.mockbar b { color: var(--ink-soft); font-weight: 700; text-transform: uppercase; letter-spacing: .06em; font-size: 11px; }
.mockbar .sep { width: 1px; height: 18px; background: var(--border); margin: 0 4px; }
.chip { border: 1px solid var(--border); background: var(--surface); border-radius: 100px; padding: 5px 12px; cursor: pointer; font-size: 12.5px; font-weight: 600; color: var(--ink-soft); }
.chip[aria-pressed='true'] { background: var(--accent-soft); color: var(--accent); border-color: transparent; }

.pill { display: inline-flex; align-items: center; gap: 6px; font-size: 11.5px; font-weight: 700; padding: 4px 11px; border-radius: 100px; white-space: nowrap; }
.pill.success { background: var(--success-bg); color: var(--success-ink); }
.pill.warning { background: var(--warning-bg); color: var(--warning-ink); }
.pill.danger { background: var(--danger-bg); color: var(--danger); }
.pill.neutral { background: var(--neutral-bg); color: var(--neutral-ink); }
.pill.accent { background: var(--accent-soft); color: var(--accent); }
.pill .dot { width: 6px; height: 6px; border-radius: 50%; background: currentColor; }

.btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; border-radius: 12px; padding: 9px 16px; font-weight: 700; font-size: 13.5px; cursor: pointer; border: 1px solid transparent; white-space: nowrap; transition: transform .2s ease, box-shadow .3s ease, background .2s ease; }
.btn:active { transform: scale(.98); }
.btn svg { width: 16px; height: 16px; }
.btn.gradient { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); box-shadow: 0 8px 22px -8px var(--accent); }
.btn.gradient:hover { box-shadow: 0 10px 28px -6px var(--accent); }
.btn.outline { background: var(--surface); border-color: var(--border); color: var(--ink); }
.btn.outline:hover { background: var(--accent-soft); }
.btn.ghost { background: none; color: var(--ink-soft); }
.btn.ghost:hover { background: var(--neutral-bg); }
.btn.destructive { background: var(--danger); color: var(--on-accent); }
.btn.sm { padding: 6px 12px; font-size: 12.5px; border-radius: 10px; }
.btn[disabled] { opacity: .5; cursor: not-allowed; }
.link { background: none; border: 0; padding: 0; color: var(--accent); font-weight: 600; cursor: pointer; }
.link:hover { text-decoration: underline; }

.period { display: inline-flex; align-items: center; gap: 4px; padding: 4px; border-radius: 14px; background: var(--surface); border: 1px solid var(--border); }
.period button { width: 34px; height: 34px; border-radius: 10px; border: 0; background: none; cursor: pointer; display: grid; place-items: center; color: var(--ink-soft); }
.period button:hover:not([disabled]) { background: var(--accent-soft); color: var(--accent); }
.period button[disabled] { opacity: .35; cursor: not-allowed; }
.period span { min-width: 132px; text-align: center; font-weight: 700; font-family: var(--font-head); font-size: 14px; }

.runline { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 12px; color: var(--ink-soft); font-size: 13px; }

.banner { display: flex; gap: 14px; align-items: center; padding: 14px 18px; border-radius: 18px; border: 1px solid var(--border); flex-wrap: wrap; animation: pop-in .35s cubic-bezier(.22,1,.36,1); }
.banner .bico { width: 38px; height: 38px; border-radius: 12px; display: grid; place-items: center; flex-shrink: 0; }
.banner .bico svg { width: 19px; height: 19px; }
.banner .txt { flex: 1; min-width: 200px; }
.banner .txt b { font-weight: 700; font-size: 14.5px; display: block; }
.banner .txt span { color: var(--ink-soft); font-size: 13px; }
.banner.danger { background: var(--danger-bg); border-color: transparent; }
.banner.danger .bico { background: var(--danger); color: var(--on-accent); }
.banner.warning { background: var(--warning-bg); border-color: transparent; }
.banner.warning .bico { background: var(--warning); color: var(--on-accent); }
.banner.neutral { background: var(--neutral-bg); border-color: transparent; }
.banner.neutral .bico { background: var(--accent-soft); color: var(--accent); }

.stats { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 14px; }
.stat { padding: 18px 20px; display: flex; gap: 14px; align-items: center; min-width: 0; animation: stagger-in .5s cubic-bezier(.22,1,.36,1) both; }
.stat:nth-child(2) { animation-delay: .07s; } .stat:nth-child(3) { animation-delay: .14s; }
.stat .sico { width: 44px; height: 44px; border-radius: 14px; display: grid; place-items: center; flex-shrink: 0; background: var(--neutral-bg); color: var(--ink-soft); }
.stat .sico svg { width: 21px; height: 21px; }
.stat .sico.success { background: var(--success-bg); color: var(--success-ink); }
.stat .sico.danger { background: var(--danger-bg); color: var(--danger); }
.stat .sico.warning { background: var(--warning-bg); color: var(--warning-ink); }
.stat .lab { font-size: 11px; font-weight: 700; text-transform: uppercase; letter-spacing: .08em; color: var(--ink-faint); display: flex; align-items: center; gap: 6px; }
.stat .big { font-family: var(--font-head); font-weight: 700; font-size: 32px; letter-spacing: -0.02em; line-height: 1.1; font-variant-numeric: tabular-nums; }
.stat .big.danger { color: var(--danger); }
.stat .aside { font-size: 12px; color: var(--ink-faint); margin-top: 2px; }
@keyframes stagger-in { from { opacity: 0; transform: translateY(10px); } to { opacity: 1; transform: none; } }
.progress { height: 8px; border-radius: 100px; background: var(--neutral-bg); overflow: hidden; margin-top: 8px; }
.progress i { display: block; height: 100%; border-radius: 100px; background: linear-gradient(90deg, var(--accent), var(--accent-2)); }

.tip { position: relative; display: inline-grid; }
.tipbtn { width: 18px; height: 18px; border-radius: 50%; border: 0; background: none; color: var(--ink-faint); padding: 0; cursor: help; display: grid; place-items: center; }
.tipbtn svg { width: 15px; height: 15px; }
.tipbtn:hover, .tipbtn:focus-visible { color: var(--accent); }
.tipbox { position: absolute; z-index: 30; left: 50%; bottom: calc(100% + 8px); transform: translateX(-50%); width: max-content; max-width: 250px; background: var(--dialog-bg); color: var(--ink); border: 1px solid var(--border); border-radius: 12px; padding: 9px 12px; font-size: 12.5px; font-weight: 500; line-height: 1.45; text-transform: none; letter-spacing: 0; box-shadow: 0 14px 34px -12px oklch(20% 0.05 260 / 0.45); display: none; }
.tip:hover .tipbox, .tip:focus-within .tipbox { display: block; }
.tip.end .tipbox { left: auto; right: -8px; transform: none; }

.tabs { display: inline-flex; position: relative; padding: 4px; border-radius: 14px; background: var(--neutral-bg); gap: 2px; max-width: 100%; align-self: flex-start; }
.tabs .slider { position: absolute; top: 4px; bottom: 4px; left: 0; border-radius: 10px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); transition: transform .4s cubic-bezier(.22,1,.36,1), width .4s cubic-bezier(.22,1,.36,1); z-index: 0; }
.tabs button { position: relative; z-index: 1; border: 0; background: none; padding: 8px 18px; border-radius: 10px; font-weight: 600; font-size: 13.5px; color: var(--ink-soft); cursor: pointer; white-space: nowrap; transition: color .3s ease; }
.tabs button[aria-selected='true'] { color: var(--on-accent); }
.tabs .count { display: inline-grid; place-items: center; min-width: 20px; height: 18px; padding: 0 6px; margin-left: 6px; border-radius: 100px; font-size: 11px; font-weight: 700; background: var(--danger); color: var(--on-accent); }
.tabs .count.warn { background: var(--warning-bg); color: var(--warning-ink); }
.tabpanel { animation: tab-in .35s cubic-bezier(.22,1,.36,1); display: flex; flex-direction: column; gap: 14px; }
@keyframes tab-in { from { opacity: .4; transform: translateY(4px); } to { opacity: 1; transform: none; } }

.tablecard { padding: 0; overflow: hidden; }
.tbar { display: flex; align-items: center; gap: 10px; padding: 12px 16px; border-bottom: 1px solid var(--border); flex-wrap: wrap; }
.tbar .grow { color: var(--ink-faint); font-size: 12.5px; }
.tscroll { overflow-x: auto; }
table { width: 100%; border-collapse: collapse; font-size: 13.5px; min-width: 720px; }
thead th { position: sticky; top: 0; text-align: left; font-size: 11px; text-transform: uppercase; letter-spacing: .07em; color: var(--ink-faint); font-weight: 700; padding: 12px 14px; border-bottom: 1px solid var(--border); background: var(--surface); white-space: nowrap; }
thead th .hd { display: inline-flex; align-items: center; gap: 4px; }
thead th .sortbtn { border: 0; background: none; padding: 0; text-transform: inherit; letter-spacing: inherit; font-weight: inherit; color: inherit; cursor: pointer; display: inline-flex; align-items: center; gap: 4px; }
.fbtn { width: 24px; height: 24px; border-radius: 7px; border: 0; background: none; color: var(--ink-faint); cursor: pointer; display: inline-grid; place-items: center; }
.fbtn:hover { background: var(--neutral-bg); color: var(--ink); }
.fbtn.on { background: var(--accent-soft); color: var(--accent); }
.fbtn svg { width: 14px; height: 14px; }
tbody td { padding: 12px 14px; border-bottom: 1px solid var(--border); vertical-align: middle; }
tbody tr:last-child td { border-bottom: 0; }
tbody tr.row:hover { background: var(--accent-soft); }
tbody tr.row.attn td:first-child { box-shadow: inset 3px 0 0 var(--danger); }
.who b { font-weight: 600; display: block; }
.who small { color: var(--ink-faint); font-size: 12px; }
.muted { color: var(--ink-faint); }
.num { text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums; }
.chev { border: 0; background: none; color: var(--ink-faint); padding: 4px; border-radius: 8px; cursor: pointer; display: inline-grid; }
.chev svg { width: 16px; height: 16px; transition: transform .25s ease; }
.chev[aria-expanded='true'] svg { transform: rotate(180deg); }
.detail td { background: color-mix(in oklch, var(--neutral-bg) 45%, transparent); padding: 10px 20px 16px 48px; }
.dgrid { display: grid; grid-template-columns: repeat(auto-fit, minmax(170px, 1fr)); gap: 10px 24px; font-size: 13px; }
.dgrid small { display: block; color: var(--ink-faint); font-size: 11px; text-transform: uppercase; letter-spacing: .06em; font-weight: 700; margin-bottom: 2px; }
.dgrid .full { grid-column: 1 / -1; }
.actcell { width: 1%; white-space: nowrap; text-align: right; }
.foot { padding: 10px 16px; border-top: 1px solid var(--border); color: var(--ink-faint); font-size: 12.5px; display: flex; justify-content: space-between; gap: 10px; flex-wrap: wrap; }

.pop { position: absolute; z-index: 35; width: 224px; background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 14px; padding: 8px; box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); animation: pop-in .2s ease; }
.pop label { display: flex; align-items: center; gap: 9px; padding: 7px 8px; border-radius: 9px; cursor: pointer; font-size: 13px; }
.pop label:hover { background: var(--neutral-bg); }
.pop label.all { font-weight: 700; border-bottom: 1px solid var(--border); border-radius: 9px 9px 0 0; margin-bottom: 4px; }
.pop input[type=checkbox] { accent-color: var(--accent); width: 15px; height: 15px; }
.pop .cnt { margin-left: auto; color: var(--ink-faint); font-size: 12px; font-variant-numeric: tabular-nums; }
.menu { position: absolute; z-index: 35; min-width: 190px; background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 14px; padding: 6px; box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); animation: pop-in .2s ease; }
.menu button { display: flex; align-items: center; gap: 10px; width: 100%; border: 0; background: none; padding: 9px 10px; border-radius: 9px; cursor: pointer; font-size: 13.5px; text-align: left; }
.menu button:hover { background: var(--neutral-bg); }
.menu button svg { width: 16px; height: 16px; color: var(--ink-faint); }
.menu button[disabled] { opacity: .45; cursor: not-allowed; }

.sim { padding: 20px 22px; display: flex; flex-direction: column; gap: 16px; animation: pop-in .35s cubic-bezier(.22,1,.36,1); border-color: var(--accent); }
.simhead { display: flex; align-items: center; gap: 10px 14px; flex-wrap: wrap; }
.simhead h2 { font-family: var(--font-head); font-size: 17px; font-weight: 600; margin: 0; }
.kpis { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 12px; }
.kpi { padding: 12px 14px; border-radius: 16px; background: var(--neutral-bg); min-width: 0; }
.kpi .lab { font-size: 11px; font-weight: 700; text-transform: uppercase; letter-spacing: .07em; color: var(--ink-faint); display: flex; align-items: center; gap: 4px; }
.kpi .val { font-family: var(--font-head); font-weight: 700; font-size: 22px; margin-top: 2px; font-variant-numeric: tabular-nums; }
.checks { display: flex; flex-wrap: wrap; gap: 8px 18px; font-size: 13px; }
.checks span { display: inline-flex; align-items: center; gap: 6px; }
.checks svg { width: 16px; height: 16px; }
.checks .ok svg { color: var(--success); }
.checks .ko { color: var(--danger); font-weight: 600; }
.checks .ko svg { color: var(--danger); }
.alerts { display: flex; flex-direction: column; gap: 8px; }
.alert { display: flex; gap: 10px; align-items: center; font-size: 13px; padding: 9px 12px; border-radius: 12px; background: var(--warning-bg); }
.alert svg { width: 16px; height: 16px; color: var(--warning-ink); flex-shrink: 0; }
.alert .grow { min-width: 0; }
.simactions { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; justify-content: flex-end; }
.simactions .note { flex: 1; color: var(--ink-faint); font-size: 12.5px; min-width: 180px; }
details.lines summary { cursor: pointer; font-weight: 600; font-size: 13px; color: var(--accent); }
details.lines table { min-width: 560px; margin-top: 8px; }

.empty { padding: 44px 20px; text-align: center; display: flex; flex-direction: column; align-items: center; gap: 8px; }
.empty .eico { width: 48px; height: 48px; border-radius: 16px; background: var(--neutral-bg); color: var(--ink-faint); display: grid; place-items: center; }
.empty .eico svg { width: 22px; height: 22px; }
.empty b { font-family: var(--font-head); font-size: 16px; }
.empty p { margin: 0; color: var(--ink-faint); font-size: 13px; max-width: 46ch; }

.toast { position: fixed; right: 20px; bottom: calc(20px + env(safe-area-inset-bottom, 0px)); z-index: 60; background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 14px; padding: 12px 16px; box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); display: flex; gap: 10px; align-items: center; font-weight: 600; font-size: 13.5px; animation: pop-in .3s ease; max-width: calc(100vw - 40px); }
.toast svg { width: 18px; height: 18px; flex-shrink: 0; }
.toast.success svg { color: var(--success); } .toast.error svg { color: var(--danger); }
@keyframes pop-in { from { opacity: 0; transform: translateY(8px) scale(.98); } to { opacity: 1; transform: none; } }

.modal-bg { position: fixed; inset: 0; z-index: 50; background: oklch(20% 0.03 260 / 0.5); display: grid; place-items: center; padding: 16px; }
.modal { width: min(440px, 100%); background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 22px; padding: 24px; display: flex; flex-direction: column; gap: 14px; animation: pop-in .25s ease; box-shadow: 0 24px 60px -20px oklch(20% 0.05 260 / 0.55); }
.modal h2 { font-family: var(--font-head); font-size: 18px; margin: 0; }
.modal p { margin: 0; color: var(--ink-soft); font-size: 13.5px; line-height: 1.5; }
.modal .sum { display: flex; gap: 10px; }
.modal .sum div { flex: 1; padding: 10px 12px; border-radius: 14px; background: var(--neutral-bg); }
.modal .sum small { display: block; color: var(--ink-faint); font-size: 11px; font-weight: 700; text-transform: uppercase; letter-spacing: .06em; }
.modal .sum b { font-family: var(--font-head); font-size: 18px; font-variant-numeric: tabular-nums; }
.modal .mact { display: flex; justify-content: flex-end; gap: 10px; flex-wrap: wrap; }

.drawer-bg { position: fixed; inset: 0; background: oklch(20% 0.03 260 / 0.4); z-index: 40; }
.drawer { position: fixed; top: 0; bottom: 0; left: 0; width: 264px; z-index: 41; border-radius: 0 22px 22px 0; padding: calc(20px + env(safe-area-inset-top, 0px)) 16px 20px; display: flex; flex-direction: column; background: var(--dialog-bg); border: 1px solid var(--border); animation: drawer-in .3s cubic-bezier(.22,1,.36,1); }
@keyframes drawer-in { from { transform: translateX(-100%); } to { transform: none; } }

.skel { border-radius: 8px; height: 14px; background: linear-gradient(90deg, var(--neutral-bg) 25%, var(--shimmer-hi) 50%, var(--neutral-bg) 75%); background-size: 200% 100%; animation: shimmer 1.4s linear infinite; }
@keyframes shimmer { from { background-position: 200% 0; } to { background-position: -200% 0; } }
.pulse { animation: pulse-ring 1.8s ease-out infinite; }
@keyframes pulse-ring { 0% { box-shadow: 0 0 0 0 var(--accent-soft); } 100% { box-shadow: 0 0 0 10px transparent; } }

@media (max-width: 900px) {
  .shell { padding: 16px; }
  .sidebar { display: none; }
  .burger { display: grid; }
  .kpis { grid-template-columns: repeat(2, minmax(0, 1fr)); }
}
@media (max-width: 640px) {
  .topbar h1 { font-size: 20px; }
  .stats { grid-template-columns: minmax(0, 1fr); }
  .stat { padding: 14px 16px; }
  .stat .big { font-size: 28px; }
  .topbar .btn { width: 100%; }
  .topbar .period { width: 100%; justify-content: space-between; }
  .tabs { width: 100%; } .tabs button { flex: 1; padding: 8px 10px; }
  .simactions .btn { flex: 1; }
  .toast { left: 16px; right: 16px; }
  .detail td { padding-left: 20px; }
  tbody td:first-child, thead th:first-child { position: sticky; left: 0; background: var(--dialog-bg); z-index: 2; }
  .tscroll table { min-width: 680px; }
}
@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after { animation-duration: .01ms !important; animation-iteration-count: 1 !important; transition-duration: .01ms !important; }
}
</style>
</head>
<body>
<div class="shell">
  <aside class="sidebar glass" id="sidebar"></aside>
  <main class="main" id="main"></main>
</div>
<div id="overlay"></div>
<script>
const ICONS = {
  home: '<path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/>',
  users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5s5.7 2 6.5 5.5"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.8c1.8.8 3 2.6 3.5 5.2"/>',
  usercog: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5 1.3 0 2.5.3 3.5 1"/><circle cx="18" cy="17" r="2.5"/><path d="M18 13v1.5M18 19.5V21M14 17h1.5M20.5 17H22"/>',
  receipt: '<path d="M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2z"/><path d="M9 8h6M9 12h6"/>',
  tag: '<path d="M3 12V4a1 1 0 0 1 1-1h8l9 9-9 9z"/><circle cx="7.5" cy="7.5" r="1.5"/>',
  bellring: '<path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/>',
  checkc: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16 10"/>',
  chart: '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
  book: '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V3H6.5A2.5 2.5 0 0 0 4 5.5z"/><path d="M4 19.5A2.5 2.5 0 0 0 6.5 22H20v-5"/>',
  clip: '<rect x="5" y="4" width="14" height="17" rx="2"/><path d="M9 4V3h6v1"/><path d="M9 11l2 2 4-4M9 17h6"/>',
  calsync: '<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18M8 3v3M16 3v3"/><path d="M12 12.5v3l2 1"/>',
  out: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
  moon: '<path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/>',
  menu: '<path d="M4 6h16M4 12h16M4 18h16"/>',
  chev: '<path d="M6 9l6 6 6-6"/>',
  left: '<path d="M15 6l-6 6 6 6"/>',
  right: '<path d="M9 6l6 6-6 6"/>',
  info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  check: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16 10"/>',
  warn: '<path d="M12 3l9.5 17h-19z"/><path d="M12 10v4M12 17h.01"/>',
  x: '<circle cx="12" cy="12" r="9"/><path d="M9 9l6 6M15 9l-6 6"/>',
  filter: '<path d="M3 5h18l-7 8v6l-4 2v-8z"/>',
  sort: '<path d="M8 4v16M8 4l-3.5 3.5M8 4l3.5 3.5M16 20V4M16 20l-3.5-3.5M16 20l3.5-3.5"/>',
  dots: '<circle cx="12" cy="5" r="1.4"/><circle cx="12" cy="12" r="1.4"/><circle cx="12" cy="19" r="1.4"/>',
  refresh: '<path d="M20 11a8 8 0 0 0-14.5-4.5L3 9"/><path d="M3 4v5h5"/><path d="M4 13a8 8 0 0 0 14.5 4.5L21 15"/><path d="M21 20v-5h-5"/>',
  flask: '<path d="M9 3h6M10 3v6L4.5 18.5A2 2 0 0 0 6.2 21.5h11.6a2 2 0 0 0 1.7-3L14 9V3"/><path d="M7.5 15h9"/>',
  send: '<path d="M21 3L10 14"/><path d="M21 3l-7 18-4-7-7-4z"/>',
  user: '<circle cx="12" cy="8" r="4"/><path d="M4 21c1-4.5 4-6.5 8-6.5s7 2 8 6.5"/>',
  inbox: '<path d="M3 13l3-8h12l3 8v6a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"/><path d="M3 13h5l1 3h6l1-3h5"/>',
  lock: '<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  hourglass: '<path d="M6 3h12M6 21h12M7 3c0 5 5 6 5 9s-5 4-5 9M17 3c0 5-5 6-5 9s5 4 5 9"/>'
};
const svg = (n, cls = '') => `<svg class="${cls}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICONS[n]}</svg>`;
const money = (n) => '$' + Math.round(n).toLocaleString('es-AR');
const pill = (tone, label, dot = true) => `<span class="pill ${tone}">${dot ? '<span class="dot"></span>' : ''}${label}</span>`;
const tip = (text, end = false) => `<span class="tip${end ? ' end' : ''}"><button class="tipbtn" type="button" aria-label="Más información">${svg('info')}</button><span class="tipbox" role="tooltip">${text}</span></span>`;

const CURRENT = '2026-11';
const MONTHS = ['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'];
const periodLabel = (p) => { const [y, m] = p.split('-'); return `${MONTHS[+m - 1][0].toUpperCase()}${MONTHS[+m - 1].slice(1)} ${y}`; };
const shiftPeriod = (p, d) => { const [y, m] = p.split('-').map(Number); const t = y * 12 + (m - 1) + d; return `${Math.floor(t / 12)}-${String(t % 12 + 1).padStart(2, '0')}`; };

const RESULT = {
  ISSUED: { label: 'Emitida', tone: 'success' },
  ALREADY_ISSUED: { label: 'Ya emitida', tone: 'neutral' },
  NOT_APPLICABLE: { label: 'No aplica', tone: 'neutral' },
  FAILED: { label: 'Falló', tone: 'warning' },
  RETRIES_EXHAUSTED: { label: 'Reintentos agotados', tone: 'danger' }
};
const RUN_STATUS = {
  RUNNING: { label: 'En curso', tone: 'accent' },
  COMPLETED: { label: 'Completada', tone: 'success' },
  COMPLETED_WITH_FAILURES: { label: 'Con fallas', tone: 'warning' },
  FAILED: { label: 'Falló', tone: 'danger' },
  NONE: { label: 'No corrió', tone: 'danger' }
};
const MAX_ATTEMPTS = 5;

const BASE = [
  { id: 101, name: 'Valentina Suárez', program: 'Tecnicatura en Enfermería', type: 'Carrera', result: 'ISSUED' },
  { id: 102, name: 'Mateo Giménez', program: 'Diplomatura en Gestión Cultural', type: 'Curso', result: 'ISSUED' },
  { id: 103, name: 'Lucía Fernández', program: 'Tecnicatura en Enfermería', type: 'Carrera', result: 'ISSUED' },
  { id: 104, name: 'Joaquín Romero', program: 'Profesorado de Matemática', type: 'Carrera', result: 'ISSUED' },
  { id: 105, name: 'Camila Benítez', program: 'Curso de Inglés B1', type: 'Curso', result: 'ISSUED' },
  { id: 106, name: 'Tomás Aguirre', program: 'Profesorado de Matemática', type: 'Carrera', result: 'ISSUED' },
  { id: 107, name: 'Sofía Medina', program: 'Tecnicatura en Enfermería', type: 'Carrera', result: 'ALREADY_ISSUED' },
  { id: 108, name: 'Bruno Paz', program: 'Curso de Inglés B1', type: 'Curso', result: 'ALREADY_ISSUED' },
  { id: 109, name: 'Martina Ortiz', program: 'Diplomatura en Gestión Cultural', type: 'Curso', result: 'NOT_APPLICABLE', code: 'SCHOLARSHIP_FULL', msg: 'Beca total vigente: sin cargos en el período' },
  { id: 110, name: 'Agustín Ledesma', program: 'Profesorado de Matemática', type: 'Carrera', result: 'NOT_APPLICABLE', code: 'NO_CHARGES_PLANNED', msg: 'Sin cuotas planificadas para el período' }
];
const FAILS = {
  fails: [
    { id: 201, name: 'Nicolás Herrera', program: 'Tecnicatura en Seguridad e Higiene', type: 'Carrera', result: 'FAILED', code: 'NoEffectivePriceException', msg: 'Sin precio vigente para la oferta al 01/11/2026', attempts: 2, next: '03/11 18:00' },
    { id: 202, name: 'Julieta Domínguez', program: 'Curso de Inglés B1', type: 'Curso', result: 'FAILED', code: 'DISCOUNT_SERVICE_TIMEOUT', msg: 'Tiempo de espera agotado al calcular descuentos', attempts: 1, next: '03/11 16:00' },
    { id: 203, name: 'Franco Álvarez', program: 'Tecnicatura en Seguridad e Higiene', type: 'Carrera', result: 'FAILED', code: 'NoEffectivePriceException', msg: 'Sin precio vigente para la oferta al 01/11/2026', attempts: 2, next: '03/11 18:00' }
  ],
  exhausted: [
    { id: 201, name: 'Nicolás Herrera', program: 'Tecnicatura en Seguridad e Higiene', type: 'Carrera', result: 'RETRIES_EXHAUSTED', code: 'NoEffectivePriceException', msg: 'Sin precio vigente para la oferta al 01/11/2026', attempts: 5, next: null },
    { id: 203, name: 'Franco Álvarez', program: 'Tecnicatura en Seguridad e Higiene', type: 'Carrera', result: 'RETRIES_EXHAUSTED', code: 'NoEffectivePriceException', msg: 'Sin precio vigente para la oferta al 01/11/2026', attempts: 5, next: null },
    { id: 202, name: 'Julieta Domínguez', program: 'Curso de Inglés B1', type: 'Curso', result: 'FAILED', code: 'DISCOUNT_SERVICE_TIMEOUT', msg: 'Tiempo de espera agotado al calcular descuentos', attempts: 4, next: '03/11 20:00' }
  ]
};
const SCEN = {
  ok: { status: 'COMPLETED', trigger: 'Programada', counters: { issued: 412, already: 18, na: 7, failed: 0, ex: 0 }, finished: '01/11 02:14', started: '01/11 02:00' },
  fails: { status: 'COMPLETED_WITH_FAILURES', trigger: 'Programada', counters: { issued: 405, already: 18, na: 7, failed: 3, ex: 0 }, finished: '01/11 02:16', started: '01/11 02:00' },
  exhausted: { status: 'COMPLETED_WITH_FAILURES', trigger: 'Programada', counters: { issued: 405, already: 18, na: 7, failed: 1, ex: 2 }, finished: '01/11 02:16', started: '01/11 02:00' },
  missed: { status: 'NONE', trigger: null, counters: null },
  running: { status: 'RUNNING', trigger: 'Programada', counters: { issued: 214, already: 9, na: 3, failed: 0, ex: 0 }, total: 437, started: '03/11 02:00' }
};
const SCEN_LABEL = { ok: 'Completada', fails: 'Con fallas', exhausted: 'Reintentos agotados', missed: 'No corrió', running: 'En curso' };
const HISTORY = [
  { period: '2026-10', status: 'COMPLETED', trigger: 'Programada', issued: 398, failed: 0, date: '01/10/2026', scen: 'ok' },
  { period: '2026-09', status: 'COMPLETED_WITH_FAILURES', trigger: 'Programada', issued: 391, failed: 3, date: '01/09/2026', scen: 'exhausted' },
  { period: '2026-08', status: 'COMPLETED', trigger: 'Manual', issued: 376, failed: 0, date: '02/08/2026', scen: 'ok' },
  { period: '2026-07', status: 'COMPLETED', trigger: 'Programada', issued: 372, failed: 0, date: '01/07/2026', scen: 'ok' },
  { period: '2026-06', status: 'FAILED', trigger: 'Programada', issued: 0, failed: 0, date: '01/06/2026', scen: 'ok' },
  { period: '2026-05', status: 'COMPLETED', trigger: 'Programada', issued: 365, failed: 0, date: '01/05/2026', scen: 'ok' }
];
const SIM_LINES = [
  { name: 'Valentina Suárez', program: 'Tecnicatura en Enfermería', result: 'ISSUED', charges: 1, total: 58000 },
  { name: 'Mateo Giménez', program: 'Diplomatura en Gestión Cultural', result: 'ISSUED', charges: 1, total: 41500 },
  { name: 'Lucía Fernández', program: 'Tecnicatura en Enfermería', result: 'ISSUED', charges: 2, total: 116000 },
  { name: 'Camila Benítez', program: 'Curso de Inglés B1', result: 'ISSUED', charges: 1, total: 32000 },
  { name: 'Nicolás Herrera', program: 'Tecnicatura en Seguridad e Higiene', result: 'FAILED', charges: 0, total: null },
  { name: 'Martina Ortiz', program: 'Diplomatura en Gestión Cultural', result: 'NOT_APPLICABLE', charges: 0, total: null }
];

const state = { role: 'director', scenario: 'fails', period: CURRENT, tab: 'items', filters: { result: null, type: null, hres: null, htrig: null }, sortAsc: true, expanded: new Set(), items: null, sim: null, popover: null, drawer: false, hist: null };

function buildItems() {
  const s = state.scenario;
  let rows = [];
  if (s === 'missed') rows = [];
  else if (s === 'running') rows = BASE.filter(r => r.result === 'ISSUED');
  else rows = BASE.map(r => ({ ...r })).concat((FAILS[s] || []).map(r => ({ ...r })));
  state.items = rows;
}
buildItems();

const isCurrent = () => state.period === CURRENT;
const counters = () => {
  const sc = SCEN[state.scenario];
  if (!sc.counters) return null;
  const sample = state.items;
  const c = { ...sc.counters };
  const delta = (k, res) => { c[k] += sample.filter(r => r.result === res).length - (sc._base?.[k] ?? 0); };
  return c;
};
const runTotals = () => {
  const items = state.items; const fixed = SCEN[state.scenario].counters; if (!fixed) return null;
  const c = { ...fixed };
  const baseF = (FAILS[state.scenario] || []);
  const nowF = items.filter(r => r.result === 'FAILED').length;
  const nowX = items.filter(r => r.result === 'RETRIES_EXHAUSTED').length;
  const initF = baseF.filter(r => r.result === 'FAILED').length;
  const initX = baseF.filter(r => r.result === 'RETRIES_EXHAUSTED').length;
  c.failed = fixed.failed - initF + nowF;
  c.ex = fixed.ex - initX + nowX;
  c.issued = fixed.issued + (initF + initX - nowF - nowX);
  return c;
};

function render() {
  renderSidebar();
  const m = document.getElementById('main');
  m.innerHTML = '';
  m.append(topbarEl(), mockbarEl());
  if (isCurrent()) { const b = bannerEl(); if (b) m.append(b); }
  m.append(runHeaderEl());
  m.append(statsEl());
  if (state.sim) m.append(simEl());
  m.append(tabsEl(), panelEl());
  placeSlider();
}

function renderSidebar() {
  const items = state.role === 'director'
    ? [['home', 'Inicio'], ['users', 'Alumnos'], ['usercog', 'Personal'], ['checkc', 'Aprobaciones'], ['book', 'Banco de materias'], ['clip', 'Esquemas de evaluación'], ['receipt', 'Facturación'], ['calsync', 'Emisión mensual', true], ['tag', 'Descuentos'], ['bellring', 'Recordatorios de pago'], ['chart', 'Financiero']]
    : [['home', 'Inicio'], ['users', 'Alumnos'], ['usercog', 'Personal'], ['receipt', 'Facturación'], ['calsync', 'Emisión mensual', true], ['tag', 'Descuentos'], ['bellring', 'Recordatorios de pago'], ['checkc', 'Aprobaciones'], ['chart', 'Financiero']];
  const html = `<div class="brand"><div class="logo">AB</div><b>Instituto Bermejo</b></div>
    <nav class="nav">${items.map(i => `<button class="navitem${i[2] ? ' active' : ''}">${svg(i[0])}${i[1]}</button>`).join('')}</nav>
    <div class="spacer"></div><button class="navitem">${svg('out')}Cerrar sesión</button>`;
  document.getElementById('sidebar').innerHTML = html;
  const ov = document.getElementById('overlay');
  ov.innerHTML = state.drawer ? `<div class="drawer-bg" id="dbg"></div><aside class="drawer">${html}</aside>` : '';
  const dbg = document.getElementById('dbg'); if (dbg) dbg.onclick = () => { state.drawer = false; render(); };
}

function topbarEl() {
  const el = document.createElement('div'); el.className = 'topbar';
  const canIssue = state.role === 'director' && isCurrent() && state.scenario === 'missed' && !state.sim;
  const showSim = !state.sim && isCurrent();
  const running = state.scenario === 'running';
  const simBtn = showSim ? `<button class="btn ${canIssue ? 'gradient' : 'outline'}" id="b-sim"${running ? ' disabled title="Disponible cuando termine la corrida"' : ''}>${svg('flask')}Simular emisión</button>` : '';
  const issueBtn = '';
  el.innerHTML = `<button class="iconbtn burger" id="burger" aria-label="Abrir menú">${svg('menu')}</button>
    <h1>Emisión mensual</h1><div class="grow"></div>
    <div class="period" role="group" aria-label="Período"><button id="p-prev" aria-label="Mes anterior">${svg('left')}</button><span>${periodLabel(state.period)}</span><button id="p-next" aria-label="Mes siguiente"${isCurrent() ? ' disabled' : ''}>${svg('right')}</button></div>
    ${simBtn}${issueBtn}
    <button class="iconbtn" id="b-theme" aria-label="Cambiar tema">${svg(document.documentElement.dataset.theme === 'dark' ? 'sun' : 'moon')}</button>`;
  setTimeout(() => {
    q('#burger').onclick = () => { state.drawer = true; render(); };
    q('#p-prev').onclick = () => gotoPeriod(shiftPeriod(state.period, -1));
    const n = q('#p-next'); if (n && !n.disabled) n.onclick = () => gotoPeriod(shiftPeriod(state.period, 1));
    q('#b-theme').onclick = toggleTheme;
    const bs = q('#b-sim'); if (bs) bs.onclick = openSim;
    const bi = q('#b-issue'); if (bi) bi.onclick = openSim;
  });
  return el;
}
const q = (s) => document.querySelector(s);

function gotoPeriod(p) {
  state.period = p; state.sim = null; state.expanded.clear();
  if (p === CURRENT) { /* conserva el escenario elegido */ }
  else { const h = HISTORY.find(x => x.period === p); state.scenario = h ? h.scen : 'ok'; }
  state.tab = 'items'; buildItems(); render();
}

function toggleTheme() {
  const dark = document.documentElement.dataset.theme === 'dark' || (!document.documentElement.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);
  document.documentElement.dataset.theme = dark ? 'light' : 'dark'; render();
}

function mockbarEl() {
  const el = document.createElement('div'); el.className = 'mockbar';
  el.innerHTML = `<b>Mockup</b><span>Estado de la corrida</span>${Object.keys(SCEN_LABEL).map(k => `<button class="chip" data-s="${k}" aria-pressed="${state.scenario === k && isCurrent()}">${SCEN_LABEL[k]}</button>`).join('')}<span class="sep"></span><span>Rol</span>
    <button class="chip" data-r="director" aria-pressed="${state.role === 'director'}">Director</button><button class="chip" data-r="administrativo" aria-pressed="${state.role === 'administrativo'}">Administrativo</button>`;
  el.querySelectorAll('[data-s]').forEach(b => b.onclick = () => { state.scenario = b.dataset.s; state.period = CURRENT; state.sim = null; state.expanded.clear(); state.tab = 'items'; buildItems(); render(); });
  el.querySelectorAll('[data-r]').forEach(b => b.onclick = () => { state.role = b.dataset.r; render(); });
  return el;
}

function bannerEl() {
  const s = state.scenario; const c = runTotals();
  let html = null;
  if (s === 'missed') html = `<div class="banner danger" role="alert"><div class="bico">${svg('warn')}</div><div class="txt"><b>La corrida de ${periodLabel(CURRENT).toLowerCase()} no corrió</b><span>Las cuotas del mes no se emitieron.${state.role === 'director' ? '' : ' La emisión la hace dirección.'}</span></div></div>`;
  else if (c && c.ex > 0) html = `<div class="banner danger" role="alert"><div class="bico">${svg('warn')}</div><div class="txt"><b>${c.ex} ${c.ex === 1 ? 'ítem agotó' : 'ítems agotaron'} los reintentos</b><span>Ya no se reintentan solos.</span></div><button class="btn outline sm" id="b-filter-ex">Ver ${c.ex === 1 ? 'ítem' : 'ítems'}</button></div>`;
  if (!html) return null;
  const d = document.createElement('div'); d.innerHTML = html;
  const b = d.firstElementChild; const f = b.querySelector('#b-filter-ex');
  if (f) f.onclick = () => { state.tab = 'items'; state.filters.result = ['RETRIES_EXHAUSTED']; render(); };
  return b;
}

function runHeaderEl() {
  const sc = SCEN[state.scenario]; const st = RUN_STATUS[sc.status];
  const el = document.createElement('div'); el.className = 'runline';
  if (sc.status === 'NONE') el.innerHTML = `${pill(st.tone, st.label)}<span>Sin corrida registrada para el período</span>`;
  else {
    const hist = HISTORY.find(h => h.period === state.period);
    const trig = hist ? hist.trigger : sc.trigger;
    const when = isCurrent() ? (sc.finished ? `Terminó ${sc.finished}` : `Inició ${sc.started}`) : `Corrida del ${hist ? hist.date : ''}`;
    el.innerHTML = `${pill(st.tone, st.label)}<span>${trig}${trig === 'Manual' && !isCurrent() ? ' · Gabriela Rossi' : ''} · ${when}</span>${state.scenario === 'running' ? tip('Se actualiza sola mientras la corrida está en curso.') : ''}`;
  }
  return el;
}

function statsEl() {
  const c = runTotals(); const el = document.createElement('div'); el.className = 'stats';
  const sc = SCEN[state.scenario];
  const dash = '—';
  if (state.scenario === 'running') {
    const done = c.issued + c.already + c.na; const pct = Math.round(done / sc.total * 100);
    el.className = 'stats';
    el.innerHTML = `<div class="glass stat" style="grid-column:1/-1"><div class="sico pulse">${svg('hourglass')}</div><div class="grow"><div class="lab">Corrida en curso ${tip('Se actualiza sola cada pocos segundos. Hasta que termine no se puede emitir ni reintentar.')}</div><div class="big">${done} <span class="aside" style="font-size:15px;font-weight:600">de ${sc.total} inscripciones</span></div><div class="progress" role="progressbar" aria-valuenow="${pct}" aria-valuemin="0" aria-valuemax="100" aria-label="Avance de la corrida"><i style="width:${pct}%"></i></div></div></div>`;
    return el;
  }
  const none = !c;
  el.innerHTML = `
    <div class="glass stat"><div class="sico success">${svg('check')}</div><div><div class="lab">Emitidas ${tip('Cuotas generadas en esta corrida. “Ya emitidas”: inscripciones que ya tenían su cuota del período.')}</div><div class="big">${none ? dash : c.issued}</div><div class="aside">${none ? '&nbsp;' : `+ ${c.already} ya emitidas`}</div></div></div>
    <div class="glass stat"><div class="sico ${!none && c.failed ? 'warning' : ''}">${svg('refresh')}</div><div><div class="lab">Fallidas ${tip('Fallaron y se reintentan solas. Podés reintentar a mano desde la tabla.')}</div><div class="big">${none ? dash : c.failed}</div><div class="aside">${none ? '&nbsp;' : (c.failed ? 'con reintento programado' : 'sin pendientes')}</div></div></div>
    <div class="glass stat"><div class="sico ${!none && c.ex ? 'danger' : ''}">${svg('lock')}</div><div><div class="lab">Reintentos agotados ${tip('Llegaron a 5 intentos y ya no se reintentan solos: requieren revisión y reintento manual.', true)}</div><div class="big ${!none && c.ex ? 'danger' : ''}">${none ? dash : c.ex}</div><div class="aside">${none ? '&nbsp;' : (c.ex ? 'requieren revisión' : 'ninguno')}</div></div></div>`;
  return el;
}

function openSim() {
  state.sim = { loading: true, at: '14:20' };
  render();
  setTimeout(() => { if (state.sim) { state.sim.loading = false; render(); } }, 900);
}

function checkEl(ok, text) { return `<span class="${ok ? 'ok' : 'ko'}">${svg(ok ? 'check' : 'x')}${text}</span>`; }

function simEl() {
  const el = document.createElement('section'); el.className = 'glass sim'; el.setAttribute('aria-label', 'Simulación de la emisión');
  const hasRun = state.scenario !== 'missed';
  const canIssue = state.role === 'director' && !hasRun && isCurrent();
  const head = (extra) => `<div class="simhead">${svg('flask', 'ic')}<h2>Simulación de ${periodLabel(state.period).toLowerCase()}</h2>${extra}<div class="grow"></div><button class="btn ghost sm" id="sim-close">Cerrar</button></div>`;
  if (state.sim.loading) {
    el.innerHTML = head('') + `<div class="kpis">${[1,2,3,4].map(() => '<div class="kpi"><div class="skel" style="width:60%"></div><div class="skel" style="width:40%;height:22px;margin-top:8px"></div></div>').join('')}</div>`;
  } else {
    const checks = `<div class="checks">${checkEl(true, 'Simulación de hoy · 14:20')}${checkEl(true, 'Corrida nocturna finalizada')}${checkEl(!hasRun, hasRun ? 'Ya existe corrida del período' : 'Sin corrida previa del período')}</div>`;
    el.innerHTML = head(pill('success', 'Válida hoy hasta las 23:59')) + `
      <div class="kpis">
        <div class="kpi"><div class="lab">A emitir</div><div class="val">431</div></div>
        <div class="kpi"><div class="lab">Cuotas</div><div class="val">462</div></div>
        <div class="kpi"><div class="lab">Total ${tip('Precio vigente al 01/11/2026, aunque se emita hoy.')}</div><div class="val">${money(27480000)}</div></div>
        <div class="kpi"><div class="lab">Vencen ${tip('Fecha de emisión (03/11) más 15 días de vencimiento.', true)}</div><div class="val">18/11/2026</div></div>
      </div>
      <div class="alerts">
        <div class="alert">${svg('warn')}<span class="grow"><b>2 sin precio</b> · Tecnicatura en Seguridad e Higiene</span><button class="link">Ir a Precios</button></div>
        <div class="alert">${svg('warn')}<span class="grow"><b>Aumento atípico</b> · Curso de Inglés B1: de ${money(32000)} a ${money(44000)} (+37%)</span></div>
      </div>
      ${checks}
      <details class="lines"><summary>Ver detalle por inscripción</summary><div class="tscroll"><table><thead><tr><th>Alumno</th><th>Resultado</th><th class="num">Cuotas</th><th class="num">Total</th></tr></thead><tbody>${SIM_LINES.map(l => `<tr><td class="who"><b>${l.name}</b><small>${l.program}</small></td><td>${pill(RESULT[l.result].tone, l.result === 'FAILED' ? 'Fallaría' : RESULT[l.result].label.replace('Emitida', 'Se emitiría'))}</td><td class="num">${l.charges || '—'}</td><td class="num">${l.total ? money(l.total) : '—'}</td></tr>`).join('')}</tbody></table></div></details>
      <div class="simactions">
        <span class="note">${state.role !== 'director' ? 'La emisión la hace dirección.' : (hasRun ? 'Ya hay corrida: no se puede emitir.' : '')}</span>
        <button class="btn ghost" id="sim-redo">${svg('refresh')}Volver a simular</button>
        ${canIssue ? `<button class="btn gradient" id="sim-go">${svg('send')}Emitir 462 cuotas</button>` : ''}
      </div>`;
  }
  setTimeout(() => {
    q('#sim-close').onclick = () => { state.sim = null; render(); };
    const r = q('#sim-redo'); if (r) r.onclick = openSim;
    const g = q('#sim-go'); if (g) g.onclick = confirmDialog;
  });
  return el;
}

function confirmDialog() {
  const bg = document.createElement('div'); bg.className = 'modal-bg';
  bg.innerHTML = `<div class="modal" role="dialog" aria-modal="true" aria-labelledby="mt"><h2 id="mt">¿Emitir las cuotas de noviembre?</h2>
    <div class="sum"><div><small>Cuotas</small><b>462</b></div><div><small>Total</small><b>${money(27480000)}</b></div></div>
    <p>Se generan hoy con vencimiento el 18/11/2026. Esta acción no se puede deshacer.</p>
    <div class="mact"><button class="btn outline" id="m-no">Cancelar</button><button class="btn destructive" id="m-yes">Emitir</button></div></div>`;
  document.body.append(bg);
  const close = () => bg.remove();
  bg.querySelector('#m-no').onclick = close; bg.onclick = (e) => { if (e.target === bg) close(); };
  bg.querySelector('#m-yes').onclick = () => {
    close();
    SCEN.ok = { ...SCEN.ok, trigger: 'Manual', finished: '03/11 14:25', started: '03/11 14:24' };
    state.scenario = 'ok'; state.sim = null; buildItems(); render(); toast('success', 'Emisión completada: 462 cuotas');
  };
  bg.querySelector('#m-yes').focus();
  bg.addEventListener('keydown', (e) => { if (e.key === 'Escape') close(); });
}

function toast(kind, text) {
  document.querySelectorAll('.toast').forEach(t => t.remove());
  const t = document.createElement('div'); t.className = 'toast ' + kind; t.setAttribute('role', 'status');
  t.innerHTML = svg(kind === 'success' ? 'check' : 'warn') + `<span>${text}</span>`;
  document.body.append(t); setTimeout(() => t.remove(), 3200);
}

function tabsEl() {
  const el = document.createElement('div'); el.className = 'tabs'; el.setAttribute('role', 'tablist');
  const c = runTotals(); const bad = c ? c.failed + c.ex : 0;
  el.innerHTML = `<span class="slider" id="slider"></span>
    <button role="tab" data-t="items" aria-selected="${state.tab === 'items'}">Ítems${bad ? `<span class="count${c.ex ? '' : ' warn'}">${bad}</span>` : ''}</button>
    <button role="tab" data-t="history" aria-selected="${state.tab === 'history'}">Historial</button>`;
  el.querySelectorAll('button').forEach(b => b.onclick = () => { state.tab = b.dataset.t; state.popover = null; render(); });
  return el;
}
function placeSlider() {
  const s = q('#slider'); const sel = q('.tabs [aria-selected="true"]'); if (!s || !sel) return;
  s.style.width = sel.offsetWidth + 'px'; s.style.transform = `translateX(${sel.offsetLeft}px)`;
}
window.addEventListener('resize', placeSlider);

function panelEl() {
  const p = document.createElement('div'); p.className = 'tabpanel'; p.setAttribute('role', 'tabpanel');
  if (state.tab === 'history') p.append(historyEl()); else p.append(itemsEl());
  return p;
}

function distinct(rows, key, labelFn) {
  const m = new Map(); rows.forEach(r => m.set(r[key], (m.get(r[key]) || 0) + 1));
  return [...m].map(([value, count]) => ({ value, label: labelFn(value), count }));
}

function filterBtn(id, active) {
  return `<button class="fbtn${active ? ' on' : ''}" data-f="${id}" aria-label="Filtrar" aria-haspopup="dialog">${svg('filter')}</button>`;
}

function itemsEl() {
  const wrap = document.createElement('div'); wrap.style.display = 'contents';
  const all = state.items;
  const retryable = all.filter(r => r.result === 'FAILED' || r.result === 'RETRIES_EXHAUSTED');
  let rows = all.filter(r => (!state.filters.result || state.filters.result.includes(r.result)) && (!state.filters.type || state.filters.type.includes(r.type)));
  rows = rows.slice().sort((a, b) => a.name.localeCompare(b.name, 'es') * (state.sortAsc ? 1 : -1));
  const card = document.createElement('div'); card.className = 'glass tablecard';
  if (state.scenario === 'missed') {
    card.innerHTML = `<div class="empty"><div class="eico">${svg('inbox')}</div><b>Sin corrida este mes</b><p>${state.role === 'director' ? 'Simulá la emisión para ver qué se generaría.' : 'Dirección puede emitir las cuotas del mes.'}</p></div>`;
    wrap.append(card); return wrap;
  }
  const group = state.scenario === 'fails' || state.scenario === 'exhausted'
    ? `<div class="banner neutral"><div class="bico">${svg('info')}</div><div class="txt"><b>${all.filter(r => r.code === 'NoEffectivePriceException' && r.result !== 'ISSUED').length} sin precio vigente</b><span>Tecnicatura en Seguridad e Higiene</span></div><button class="link">Ir a Precios</button></div>` : '';
  const hasPrice = group && all.some(r => r.code === 'NoEffectivePriceException' && (r.result === 'FAILED' || r.result === 'RETRIES_EXHAUSTED'));
  if (hasPrice) wrap.insertAdjacentHTML('beforeend', group);
  const resOpts = distinct(all, 'result', v => RESULT[v].label);
  const typeOpts = distinct(all, 'type', v => v);
  card.innerHTML = `<div class="tbar"><span class="grow">Mostrando ${rows.length} de 437 inscripciones</span>${retryable.length ? `<button class="btn outline sm" id="retry-all">${svg('refresh')}Reintentar fallidos (${retryable.length})</button>` : ''}</div>
  <div class="tscroll"><table><thead><tr>
    <th><span class="hd"><button class="sortbtn" id="sort-name">Alumno ${svg('sort', 'ic" style="width:13px;height:13px')}</button></span></th>
    <th><span class="hd">Tipo ${filterBtn('type', state.filters.type)}</span></th>
    <th><span class="hd">Resultado ${filterBtn('result', state.filters.result)}</span></th>
    <th>Motivo</th><th class="num">Intentos</th><th class="actcell"></th></tr></thead>
  <tbody>${rows.length ? rows.map(rowHtml).join('') : `<tr><td colspan="6"><div class="empty"><div class="eico">${svg('filter')}</div><b>Sin resultados</b><p>Ningún ítem coincide con el filtro.</p></div></td></tr>`}</tbody></table></div>
  <div class="foot"><span>Se cargan más al desplazarte</span>${(state.filters.result || state.filters.type) ? '<button class="link" id="clear-f">Quitar filtros</button>' : ''}</div>`;
  wrap.append(card);
  setTimeout(() => wire(card, resOpts, typeOpts));
  return wrap;
}

function rowHtml(r) {
  const res = RESULT[r.result]; const failed = r.result === 'FAILED' || r.result === 'RETRIES_EXHAUSTED';
  const open = state.expanded.has(r.id);
  const reason = r.msg ? `<span title="${r.msg}">${r.msg.length > 38 ? r.msg.slice(0, 38) + '…' : r.msg}</span>` : '<span class="muted">—</span>';
  const tr = `<tr class="row${r.result === 'RETRIES_EXHAUSTED' ? ' attn' : ''}">
    <td><div style="display:flex;gap:6px;align-items:center">${r.msg ? `<button class="chev" data-x="${r.id}" aria-expanded="${open}" aria-label="Ver detalle de ${r.name}">${svg('chev')}</button>` : '<span style="width:24px"></span>'}<div class="who"><b>${r.name}</b><small>${r.program}</small></div></div></td>
    <td>${r.type}</td><td>${pill(res.tone, res.label)}</td><td>${reason}</td>
    <td class="num">${failed ? `${r.attempts} de ${MAX_ATTEMPTS}` : '<span class="muted">—</span>'}</td>
    <td class="actcell">${failed ? `<button class="fbtn" data-m="${r.id}" aria-label="Acciones de ${r.name}" aria-haspopup="menu" style="width:32px;height:32px">${svg('dots')}</button>` : ''}</td></tr>`;
  const detail = open ? `<tr class="detail"><td colspan="6"><div class="dgrid"><div class="full"><small>Motivo</small>${r.msg}</div><div><small>Código</small>${r.code}</div>${failed ? `<div><small>Intentos</small>${r.attempts} de ${MAX_ATTEMPTS}</div><div><small>Próximo reintento</small>${r.next || 'No se reintenta solo'}</div>` : ''}<div><small>Legajo</small><button class="link">Ver alumno</button></div></div></td></tr>` : '';
  return tr + detail;
}

function wire(card, resOpts, typeOpts) {
  card.querySelectorAll('[data-x]').forEach(b => b.onclick = () => { const id = +b.dataset.x; state.expanded.has(id) ? state.expanded.delete(id) : state.expanded.add(id); render(); });
  const sn = card.querySelector('#sort-name'); if (sn) sn.onclick = () => { state.sortAsc = !state.sortAsc; render(); };
  const ra = card.querySelector('#retry-all'); if (ra) ra.onclick = () => retry(state.items.filter(r => r.result === 'FAILED' || r.result === 'RETRIES_EXHAUSTED').map(r => r.id));
  const cf = card.querySelector('#clear-f'); if (cf) cf.onclick = () => { state.filters.result = null; state.filters.type = null; render(); };
  card.querySelectorAll('[data-f]').forEach(b => b.onclick = (e) => { e.stopPropagation(); openFilter(b, b.dataset.f, b.dataset.f === 'result' ? resOpts : typeOpts, 'filters'); });
  card.querySelectorAll('[data-m]').forEach(b => b.onclick = (e) => { e.stopPropagation(); openMenu(b, +b.dataset.m); });
}

function closePop() { document.querySelectorAll('.pop,.menu').forEach(n => n.remove()); }
document.addEventListener('click', (e) => { if (!e.target.closest('.pop,.menu')) closePop(); });
document.addEventListener('keydown', (e) => { if (e.key === 'Escape') closePop(); });

function placePop(el, anchor) {
  document.body.append(el);
  const r = anchor.getBoundingClientRect(); const w = el.offsetWidth;
  el.style.top = (window.scrollY + r.bottom + 6) + 'px';
  el.style.left = Math.max(8, Math.min(window.scrollX + r.left, window.innerWidth - w - 8)) + 'px';
}
function openFilter(anchor, key, options, bag) {
  closePop();
  const sel = state[bag][key]; const values = options.map(o => o.value);
  const cur = sel || values;
  const el = document.createElement('div'); el.className = 'pop'; el.setAttribute('role', 'dialog');
  el.innerHTML = `<label class="all"><input type="checkbox" ${cur.length === values.length ? 'checked' : ''} data-all>Seleccionar todo</label>${options.map(o => `<label><input type="checkbox" value="${o.value}" ${cur.includes(o.value) ? 'checked' : ''}>${o.label}<span class="cnt">${o.count}</span></label>`).join('')}`;
  el.onclick = (e) => e.stopPropagation();
  el.querySelectorAll('input').forEach(i => i.onchange = () => {
    let next;
    if (i.dataset.all !== undefined) next = i.checked ? values : [];
    else next = [...el.querySelectorAll('input[value]:checked')].map(x => x.value);
    state[bag][key] = next.length === values.length ? null : next; closePop(); render();
  });
  placePop(el, anchor);
}
function openMenu(anchor, id) {
  closePop();
  const r = state.items.find(x => x.id === id);
  const el = document.createElement('div'); el.className = 'menu'; el.setAttribute('role', 'menu');
  el.innerHTML = `<button role="menuitem" data-a="retry">${svg('refresh')}Reintentar ahora</button><button role="menuitem" data-a="view">${svg('user')}Ver legajo</button>`;
  el.onclick = (e) => e.stopPropagation();
  el.querySelector('[data-a=retry]').onclick = () => { closePop(); retry([id]); };
  el.querySelector('[data-a=view]').onclick = closePop;
  placePop(el, anchor);
  const w = el.offsetWidth, rr = anchor.getBoundingClientRect(); el.style.left = Math.max(8, window.scrollX + rr.right - w) + 'px';
}

function retry(ids) {
  let ok = 0, ko = 0;
  ids.forEach(id => {
    const r = state.items.find(x => x.id === id); if (!r) return;
    if (r.code === 'NoEffectivePriceException') {
      r.attempts = Math.min(MAX_ATTEMPTS, r.attempts + 1); if (r.attempts >= MAX_ATTEMPTS) { r.result = 'RETRIES_EXHAUSTED'; r.next = null; } ko++;
    } else { r.result = 'ISSUED'; delete r.msg; delete r.code; ok++; }
  });
  render();
  if (ok && !ko) toast('success', ok === 1 ? 'Cuota emitida' : `${ok} cuotas emitidas`);
  else if (ko && !ok) toast('error', ko === 1 ? 'Volvió a fallar: falta el precio' : `${ko} volvieron a fallar: falta el precio`);
  else toast('success', `${ok} emitidas · ${ko} siguen fallando`);
}

function historyEl() {
  const opts1 = distinct(HISTORY, 'status', v => RUN_STATUS[v].label);
  const opts2 = distinct(HISTORY, 'trigger', v => v);
  let rows = HISTORY.filter(h => (!state.filters.hres || state.filters.hres.includes(h.status)) && (!state.filters.htrig || state.filters.htrig.includes(h.trigger)));
  const card = document.createElement('div'); card.className = 'glass tablecard';
  card.innerHTML = `<div class="tscroll"><table><thead><tr><th>Período</th>
    <th><span class="hd">Estado ${filterBtn('hres', state.filters.hres)}</span></th>
    <th><span class="hd">Disparador ${filterBtn('htrig', state.filters.htrig)}</span></th>
    <th class="num">Emitidas</th><th class="num">Fallidas</th><th>Fecha</th></tr></thead>
    <tbody>${rows.length ? rows.map(h => `<tr class="row" tabindex="0" data-p="${h.period}" style="cursor:pointer"><td><b>${periodLabel(h.period)}</b></td><td>${pill(RUN_STATUS[h.status].tone, RUN_STATUS[h.status].label)}</td><td>${h.trigger}</td><td class="num">${h.issued}</td><td class="num">${h.failed || '<span class="muted">0</span>'}</td><td class="muted">${h.date}</td></tr>`).join('') : `<tr><td colspan="6"><div class="empty"><div class="eico">${svg('filter')}</div><b>Sin resultados</b><p>Ninguna corrida coincide con el filtro.</p></div></td></tr>`}</tbody></table></div>
    <div class="foot"><span>Tocá una corrida para ver sus ítems</span></div>`;
  setTimeout(() => {
    card.querySelectorAll('[data-p]').forEach(tr => { const go = () => gotoPeriod(tr.dataset.p); tr.onclick = go; tr.onkeydown = (e) => { if (e.key === 'Enter') go(); }; });
    card.querySelectorAll('[data-f]').forEach(b => b.onclick = (e) => { e.stopPropagation(); openFilter(b, b.dataset.f, b.dataset.f === 'hres' ? opts1 : opts2, 'filters'); });
  });
  return card;
}

render();
</script>
</body>
</html>

```
