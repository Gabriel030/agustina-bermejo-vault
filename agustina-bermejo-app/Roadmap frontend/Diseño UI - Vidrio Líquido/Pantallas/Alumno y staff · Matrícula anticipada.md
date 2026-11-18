---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Pagos · Matrícula del año siguiente anticipada / Facturación · Estado de cuenta
rol: Alumno, Administrativo, Director
archivo original: MatriculaAnticipada.html
artifact: https://claude.ai/artifact/LTQWSsP4g8i6Aoj3qFbLy2
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (usuario, 2026-11-07)
---

# Alumno y staff · Matrícula anticipada

Resuelve el front de **V2-20c** ([[Fase V2-20 - Matrícula del año siguiente anticipada]]): D-523 (la matrícula del año siguiente se paga desde septiembre, por su circuito aparte, sin gastar la opción del anual) y D-526 (si desiste, con o sin baja formal, no se devuelve nada).

## Qué muestra (mockbar: pantalla y estado)

- **Alumno · Pagos** (cuenta de la carrera): tarjeta "Para el 2027" sobre la tabla (no una fila: todavía no es factura). Estados: Disponible; Disponible con pago anual (el anual lleva el `gradient`, la matrícula `outline`, y se aclara que el anual no la incluye, D-131/D-445); Con cuotas vencidas (motivo visible, D-065/D-128, sin CTA); Todavía no abre (fecha); Sin precio 2027 cargado (no se muestra nada, Q11-a). Emitida pendiente y Pagada pasan a ser una fila de la tabla (la tarjeta desaparece para no duplicar el importe).
- **Alumno · Pagar la matrícula**: stepper Confirmar, Factura; resumen (precio del día, vencimiento regular), "Cómo sigue", aviso neutral de no devolución sin casilla, barra con "Todavía no pagás nada" y un solo `gradient`.
- **Alumno · Factura generada**: factura emitida, "Pagar ahora" (lleva al flujo de pago ya aprobado) o "Pagar más tarde".
- **Staff · Estado de cuenta** (administrativo y director; el preceptor no tiene Facturación): fila de la matrícula 2027 de solo lectura con detalle expandible (fecha, medio, factura, quién la pidió); si no está emitida, lo dice.

## Componentes a usar

`PageContainer`, `GlassCard`, `Button` (`gradient` único por vista, `outline`, `ghost`), `StatusPill` (solo para estado de factura: Pagada/Pendiente/Vencida, reusar `lib/billing.js`), `Table` (con card por fila en móvil), `Stepper`, `Breadcrumb`, `toast`, `Tooltip`.
**Componentes nuevos a crear:** `NextYearBlock` (tarjeta "Para el 2027", 2 filas máx.), `Notice` neutral, barra de acción sticky (`paybar`, ya definida en el mockup de pago anual), lista "Cómo sigue" (`how`).

## Revisión ux-advisor

**Previa (7-nov), incorporado:** la cuenta corriente V2-14 no existe en develop (hoy `AlumnoPagos.jsx` + `AlumnoPagoDetalle.jsx`); tarjeta y no fila; un solo bloque "Para el 2027" y `gradient` solo para el anual cuando conviven; pills solo para estados de factura (disponibilidad es texto con motivo); textos sin "reservar/lugar/cupo"; no devolución como Notice neutral; staff sin estado de preceptor. **Cortado:** aviso en el índice, sección propia de staff.
**Posterior (7-nov), incorporado:** aclarar que el anual no incluye la matrícula; una sola señal en la fila Pagada (pill; "Pagada por adelantado" en el subtítulo); staff ve "no emitida"; stepper de 2 pasos; textos en segunda persona para la alumna; fecha de pago para la alumna; sin alerta duplicada en deuda; breadcrumb con la carrera; año en "desde el 1 de septiembre de 2026"; encabezado "Cuotas" cuando no hay matrícula.
**Posterior, no incorporado (decisión de Gabriel):** quién anula una factura emitida por error y cómo; si "Sin precio 2027 cargado" necesita algún texto para el alumno; chips de rol de staff sin efecto (ambos ven lo mismo).

## Pendiente de mockup (7-nov)

Este mockup aprobado cubre alumno y estado de cuenta de staff. **No cubre** la pantalla del Director para cargar la versión de precio del año siguiente («Año lectivo al que aplica») ni la fecha de apertura de la anticipada, ni el botón del staff para generarla por el alumno: paquete V2-20d en [[Fase V2-20 - Matrícula del año siguiente anticipada]], con ux-advisor, sin aprobar.

## Preguntas abiertas (no mockeadas)

Q1 inicio de la ventana (se mostró 1-sep de ejemplo); Q3 cupo real; Q5 precio del día vs. el de enero; Q7 anulación automática de la impaga; Q8 cobro en caja por el staff; Q9 aviso en septiembre; Q10 aceptación explícita (hoy, aviso informativo). Montos, fechas y números de factura del mockup son ejemplos.

## Código fuente

```html
<title>Matrícula anticipada</title>
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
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
.btn svg { width: 16px; height: 16px; flex-shrink: 0; }
.btn.sm svg, .btn.xs svg { width: 14px; height: 14px; }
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
.hero .breakdown span b { color: var(--ink); font-family: var(--font-body); font-variant-numeric: tabular-nums; font-weight: 600; }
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
.paybar .sum b { font-family: var(--font-body); font-variant-numeric: tabular-nums; font-size: 18px; }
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
  .cards { display: flex; flex-direction: column; }
  .mcard { padding: 14px 16px; border-bottom: 1px solid var(--border); display: flex; flex-direction: column; gap: 8px; }
  .mcard:last-child { border-bottom: 0; }
  .mcard.sub { padding-left: 34px; position: relative; }
  .mcard.sub::before { content: ''; position: absolute; left: 16px; top: 0; height: 26px; width: 10px; border-left: 1.5px solid var(--border); border-bottom: 1.5px solid var(--border); border-bottom-left-radius: 6px; }
  .mcard.in-sel { background: color-mix(in oklch, var(--accent-soft) 55%, transparent); }
  .mcard .top { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; }
  .mcard .bot { display: flex; justify-content: space-between; gap: 10px; align-items: center; flex-wrap: wrap; font-size: 12.5px; color: var(--ink-faint); }
  .mcard .amt { font-family: var(--font-body); font-variant-numeric: tabular-nums; font-weight: 700; font-size: 15px; white-space: nowrap; }
  .fields { grid-template-columns: minmax(0, 1fr); }
  .paybar .btn.gradient { width: 100%; }
  .paybar #clear-sel { order: 3; width: 100%; }
  .tabs button { padding: 8px 12px; }
  .toast { right: 16px; left: 16px; bottom: calc(150px + env(safe-area-inset-bottom, 0px)); }
}
@media (max-width: 768px) {
  .tablecard.wide .cards { display: flex; flex-direction: column; }
  .tablecard.wide .mcard { padding: 14px 16px; border-bottom: 1px solid var(--border); display: flex; flex-direction: column; gap: 8px; }
  .tablecard.wide .mcard .top { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; }
  .tablecard.wide .mcard .bot { display: flex; justify-content: space-between; gap: 10px; align-items: center; flex-wrap: wrap; font-size: 12.5px; color: var(--ink-faint); }
  .tablecard.wide .mcard .amt { font-family: var(--font-body); font-variant-numeric: tabular-nums; font-weight: 700; font-size: 15px; white-space: nowrap; }
}

.navgroup { margin-top: 10px; padding: 8px 14px 4px; font-size: 10.5px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.navitem .ncount { margin-left: auto; min-width: 20px; height: 18px; padding: 0 6px; border-radius: 100px; font-size: 11px; font-weight: 700; display: inline-grid; place-items: center; background: var(--danger); color: var(--on-accent); }
.navitem.active .ncount { background: var(--on-accent); color: var(--accent); }
.stack { display: flex; flex-direction: column; gap: 14px; }
.row-between { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
.section-title { font-family: var(--font-head); font-size: 16px; font-weight: 600; margin: 0; }
.hint { color: var(--ink-faint); font-size: 12.5px; }
.crumb { display: flex; gap: 6px; align-items: center; color: var(--ink-faint); font-size: 13px; flex-wrap: wrap; }
.crumb button { background: none; border: 0; padding: 0; color: var(--ink-faint); cursor: pointer; font: inherit; }
.crumb button:hover { color: var(--ink); text-decoration: underline; }
.alert { display: flex; gap: 12px; align-items: flex-start; padding: 14px 18px; border-radius: 18px; border: 1px solid var(--border); }
.alert.danger { background: color-mix(in oklch, var(--danger-bg) 75%, transparent); }
.alert.warning { background: color-mix(in oklch, var(--warning-bg) 75%, transparent); }
.alert.neutral { background: var(--surface); }
.alert .aico { width: 34px; height: 34px; border-radius: 11px; display: grid; place-items: center; flex-shrink: 0; background: var(--surface); }
.alert.danger .aico { color: var(--danger); }
.alert.warning .aico { color: var(--warning); }
.alert .aico svg { width: 18px; height: 18px; }
.alert .atxt { flex: 1; min-width: 0; font-size: 13px; line-height: 1.45; }
.alert .atxt b { display: block; font-size: 14px; margin-bottom: 2px; }
.alert .aact { display: flex; gap: 8px; flex-wrap: wrap; align-self: center; }
.stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(150px, 1fr)); gap: 12px; }
.stat { padding: 14px 16px; display: flex; flex-direction: column; gap: 4px; text-align: left; cursor: default; font: inherit; color: inherit; }
button.stat { cursor: pointer; transition: transform .25s cubic-bezier(.22,1,.36,1); }
button.stat:hover { transform: translateY(-2px); }
.stat[aria-pressed='true'] { outline: 2px solid var(--accent); outline-offset: -2px; }
.stat .slabel { font-size: 10.5px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.stat .sval { font-family: var(--font-head); font-size: 24px; font-weight: 700; font-variant-numeric: tabular-nums; }
.stat .sval.success { color: var(--success); }
.stat .sval.warning { color: var(--warning); }
.stat .sval.danger { color: var(--danger); }
.stat small { color: var(--ink-faint); font-size: 12px; }
.search { position: relative; flex: 1; min-width: 200px; }
.search svg { position: absolute; left: 12px; top: 50%; transform: translateY(-50%); width: 15px; height: 15px; color: var(--ink-faint); }
.search .input { padding-left: 34px; }
.thf { display: inline-flex; align-items: center; gap: 4px; background: none; border: 0; padding: 0; font: inherit; color: inherit; letter-spacing: inherit; text-transform: inherit; cursor: pointer; }
.thf svg { width: 12px; height: 12px; }
.thf.on { color: var(--accent); }
.fpop { position: absolute; z-index: 20; margin-top: 8px; min-width: 220px; padding: 10px; background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 14px; box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); text-transform: none; letter-spacing: 0; font-size: 13px; color: var(--ink); font-weight: 500; animation: pop-in .2s ease; }
.fpop label { display: flex; gap: 8px; align-items: center; padding: 6px 4px; cursor: pointer; }
.fpop hr { border: 0; border-top: 1px solid var(--border); margin: 4px 0; }
.th-rel { position: relative; }
.person b { font-weight: 600; display: block; }
.person small { color: var(--ink-faint); font-size: 12px; }
.amt { font-family: var(--font-body); font-variant-numeric: tabular-nums; font-weight: 600; white-space: nowrap; }
.amt.danger { color: var(--danger); }
.amt.success { color: var(--success); }
.amt.muted { color: var(--ink-faint); font-weight: 500; }
.bal { display: flex; flex-direction: column; align-items: flex-end; gap: 2px; }
.bal small { font-size: 11.5px; color: var(--ink-faint); }
.timeline { list-style: none; margin: 0; padding: 4px 0 0; display: flex; flex-direction: column; }
.timeline li { display: grid; grid-template-columns: 22px minmax(0, 1fr); gap: 12px; position: relative; padding-bottom: 18px; }
.timeline li:last-child { padding-bottom: 0; }
.timeline li::before { content: ''; position: absolute; left: 10px; top: 20px; bottom: 0; width: 1.5px; background: var(--border); }
.timeline li:last-child::before { display: none; }
.timeline .tdot { width: 22px; height: 22px; border-radius: 50%; display: grid; place-items: center; background: var(--neutral-bg); color: var(--neutral-ink); }
.timeline .tdot.success { background: var(--success-bg); color: var(--success); }
.timeline .tdot.warning { background: var(--warning-bg); color: var(--warning); }
.timeline .tdot.danger { background: var(--danger-bg); color: var(--danger); }
.timeline .tdot i { width: 8px; height: 8px; border-radius: 50%; background: currentColor; }
.timeline .tbody { display: flex; flex-direction: column; gap: 3px; font-size: 13px; }
.timeline .tbody .tt { display: flex; gap: 8px; flex-wrap: wrap; align-items: center; }
.timeline .tbody small { color: var(--ink-faint); font-size: 12.5px; }
.receipt { aspect-ratio: 3 / 4; max-width: 100%; border-radius: 16px; border: 1px solid var(--border); background: var(--dialog-bg); padding: 22px; display: flex; flex-direction: column; gap: 10px; font-size: 12.5px; color: var(--ink-soft); }
.receipt .rhead { display: flex; justify-content: space-between; align-items: center; padding-bottom: 12px; border-bottom: 1px dashed var(--border); }
.receipt .rhead b { font-family: var(--font-head); font-size: 15px; color: var(--ink); }
.receipt .rrow { display: flex; justify-content: space-between; gap: 10px; }
.receipt .rrow span:last-child { font-family: var(--font-body); color: var(--ink); text-align: right; overflow-wrap: anywhere; }
.receipt .rbig { font-family: var(--font-body); font-size: 26px; font-weight: 700; color: var(--ink); text-align: center; padding: 12px 0; }
.kv { display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 8px 16px; font-size: 13px; }
.kv dt { color: var(--ink-faint); }
.kv dd { margin: 0; font-weight: 600; }
.kv dd.mono { font-weight: 500; }
.violations { margin: 0; padding: 12px 14px 12px 32px; border-radius: 12px; background: color-mix(in oklch, var(--danger-bg) 70%, transparent); color: var(--danger); font-size: 13px; display: flex; flex-direction: column; gap: 4px; }
.violations b { color: var(--ink); }
.violations .vcode { font-family: var(--font-body); font-size: 11px; color: var(--ink-faint); margin-left: 6px; }
.btn.destructive { background: var(--danger); color: var(--on-accent); }
.btn.destructive:hover { filter: brightness(1.05); }
.btn.outline.danger-text { color: var(--danger); }
.btn.outline.success-text { color: var(--success); }
.btn.xs { padding: 4px 10px; font-size: 12px; border-radius: 9px; }
.textarea { border: 1px solid var(--border); background: var(--surface); border-radius: 12px; padding: 10px 12px; font-size: 14px; width: 100%; min-height: 84px; resize: vertical; outline: none; font: inherit; }
.textarea:focus { border-color: var(--accent); }
.dlg-bg { position: fixed; inset: 0; background: oklch(20% 0.03 260 / 0.45); z-index: 60; display: grid; place-items: center; padding: 16px; animation: pop-in .2s ease; }
.dlg { background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 20px; padding: 22px; width: min(460px, 100%); display: flex; flex-direction: column; gap: 14px; box-shadow: 0 24px 60px -20px oklch(20% 0.05 260 / 0.5); }
.dlg h3 { margin: 0; font-family: var(--font-head); font-size: 17px; }
.dlg .dfoot { display: flex; justify-content: flex-end; gap: 8px; flex-wrap: wrap; }
.group-row td { background: color-mix(in oklch, var(--neutral-bg) 55%, transparent); font-weight: 700; font-size: 12.5px; color: var(--ink-soft); padding-top: 9px !important; padding-bottom: 9px !important; }
.diff-up { color: var(--warning); font-weight: 700; }
.diff-eq { color: var(--ink-faint); }
.check { width: 16px; height: 16px; accent-color: var(--accent); }
.topic-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); gap: 14px; }
.topic { padding: 18px 20px; display: flex; flex-direction: column; gap: 12px; }
.topic.interactive { cursor: pointer; transition: transform .3s cubic-bezier(.22,1,.36,1), border-color .3s ease, box-shadow .3s ease; }
.topic.interactive:hover { transform: translateY(-3px); border-color: color-mix(in oklch, var(--accent) 45%, var(--border)); }
.topic .thead { display: flex; justify-content: space-between; align-items: flex-start; gap: 10px; }
.topic .thead b { font-family: var(--font-head); font-size: 15.5px; font-weight: 600; }
.topic .thead small { display: block; color: var(--ink-faint); font-size: 12px; margin-top: 2px; }
.topic .tvals { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 6px 14px; font-size: 13px; }
.topic .tvals span:nth-child(odd) { color: var(--ink-soft); }
.topic .tvals span:nth-child(even) { font-family: var(--font-body); font-variant-numeric: tabular-nums; font-weight: 600; text-align: right; }
.topic .tnext { border-top: 1px solid var(--border); padding-top: 10px; display: flex; flex-direction: column; gap: 6px; font-size: 12.5px; }
.topic .tnext .ln { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
.cmp { display: grid; grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr) minmax(0, 1fr); gap: 10px 16px; align-items: center; font-size: 13.5px; }
.cmp .ch { font-size: 11px; font-weight: 700; letter-spacing: .07em; text-transform: uppercase; color: var(--ink-faint); }
.cmp .cv { font-family: var(--font-body); font-variant-numeric: tabular-nums; }
.cmp .changed { background: var(--accent-soft); border-radius: 8px; padding: 2px 8px; justify-self: start; color: var(--ink); font-weight: 600; }
.cmp .input { padding: 8px 10px; }
.cmp .input.bad { border-color: var(--danger); }
.radio-row { display: flex; gap: 8px; flex-wrap: wrap; }
.radio-row label { display: inline-flex; align-items: center; gap: 8px; padding: 8px 12px; border: 1px solid var(--border); border-radius: 12px; cursor: pointer; background: var(--surface); font-weight: 600; font-size: 13px; }
.radio-row label:has(input:checked) { border-color: var(--accent); background: var(--accent-soft); }
.grid2 { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); gap: 18px; align-items: start; }
.grid-aside { display: grid; grid-template-columns: minmax(0, 1.6fr) minmax(0, 1fr); gap: 18px; align-items: start; }
.legend-line { display: flex; gap: 14px; flex-wrap: wrap; font-size: 12px; color: var(--ink-faint); }
@media (max-width: 900px) {
  .grid2, .grid-aside { grid-template-columns: minmax(0, 1fr); }
  .cmp { grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); }
  .cmp .clabel { grid-column: 1 / -1; font-weight: 700; margin-top: 6px; }
  .cmp .ch.hide-sm { display: none; }
}
@media (max-width: 768px) {
  .alert { flex-wrap: wrap; }
  .alert .aact { width: 100%; }
}

/* ===== Avisos de cobranza: sin font-mono en montos, componentes nuevos ===== */
.mono, .amt, .cmp .cv, .topic .tvals span:nth-child(even), .lines, .hero .breakdown span b { font-family: var(--font-body); font-variant-numeric: tabular-nums; }
.tnum { font-variant-numeric: tabular-nums; }
.sr { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); white-space: nowrap; }
.mockbar .sep { width: 1px; height: 18px; background: var(--border); margin: 0 4px; }
.navgroup:first-child { margin-top: 0; }
.tip { position: relative; display: inline-grid; place-items: center; width: 18px; height: 18px; border-radius: 50%; color: var(--ink-faint); background: none; border: 0; padding: 0; cursor: help; vertical-align: middle; }
.tip svg { width: 15px; height: 15px; }
.tip .tipbox { position: absolute; z-index: 30; left: 50%; bottom: calc(100% + 8px); transform: translateX(-50%); width: max-content; max-width: 260px; padding: 9px 12px; border-radius: 12px; background: var(--dialog-bg); color: var(--ink); border: 1px solid var(--border); box-shadow: 0 14px 34px -14px oklch(20% 0.05 260 / 0.5); font-size: 12.5px; font-weight: 500; line-height: 1.4; text-align: left; text-transform: none; letter-spacing: 0; display: none; pointer-events: none; }
.tip:hover .tipbox, .tip:focus-visible .tipbox, .tip.open .tipbox { display: block; }
.tip.below .tipbox { bottom: auto; top: calc(100% + 8px); }
.tip.left .tipbox { left: 0; transform: none; }
.tip.right .tipbox { left: auto; right: 0; transform: none; }
.switch { position: relative; width: 40px; height: 22px; border-radius: 100px; border: 0; padding: 0; background: var(--neutral-bg); cursor: pointer; flex-shrink: 0; transition: background .25s ease; }
.switch::after { content: ''; position: absolute; top: 3px; left: 3px; width: 16px; height: 16px; border-radius: 50%; background: var(--dialog-bg); box-shadow: 0 1px 3px oklch(20% 0.05 260 / 0.4); transition: transform .3s cubic-bezier(.22,1,.36,1); }
.switch[aria-checked='true'] { background: linear-gradient(135deg, var(--accent), var(--accent-2)); }
.switch[aria-checked='true']::after { transform: translateX(18px); }
.switch[disabled] { opacity: .5; cursor: not-allowed; }
.sheet-bg { position: fixed; inset: 0; background: oklch(20% 0.03 260 / 0.45); z-index: 60; animation: fade-in .2s ease; }
.sheet { position: fixed; top: 0; right: 0; bottom: 0; width: min(560px, 100%); z-index: 61; background: var(--dialog-bg); border-left: 1px solid var(--border); padding: calc(20px + env(safe-area-inset-top, 0px)) 22px 20px; display: flex; flex-direction: column; gap: 14px; overflow-y: auto; animation: sheet-in .35s cubic-bezier(.22,1,.36,1); }
@keyframes sheet-in { from { transform: translateX(100%); } to { transform: none; } }
@keyframes fade-in { from { opacity: 0; } to { opacity: 1; } }
.sheet h3 { margin: 0; font-family: var(--font-head); font-size: 18px; }
.sheet .shead { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; }
.stepper { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
.stepper .st { display: inline-flex; align-items: center; gap: 8px; padding: 6px 14px 6px 6px; border-radius: 100px; font-weight: 600; font-size: 13px; color: var(--ink-faint); background: var(--surface); border: 1px solid var(--border); cursor: default; }
.stepper .st i { width: 24px; height: 24px; border-radius: 50%; display: grid; place-items: center; font-style: normal; font-size: 12px; font-weight: 700; background: var(--neutral-bg); color: var(--neutral-ink); }
.stepper .st.active { color: var(--ink); border-color: var(--accent); }
.stepper .st.active i { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); animation: pulse-ring 2s ease-out infinite; }
.stepper .st.done { color: var(--success); }
.stepper .st.done i { background: var(--success-bg); color: var(--success); }
.stepper .st i svg { width: 14px; height: 14px; }
.stepper .bar { width: 28px; height: 2px; background: var(--border); border-radius: 2px; }
@keyframes pulse-ring { 0% { box-shadow: 0 0 0 0 color-mix(in oklch, var(--accent) 45%, transparent); } 70%, 100% { box-shadow: 0 0 0 8px transparent; } }
@media (prefers-reduced-motion: reduce) { *, *::before, *::after { animation: none !important; transition: none !important; } }
.cmp-table td.chg, .cmp-table th.chg { background: color-mix(in oklch, var(--accent-soft) 60%, transparent); }
.diffpos { color: var(--warning); font-weight: 700; }
.diffadd { color: var(--success); font-weight: 700; }
.diffdel { color: var(--danger); font-weight: 700; }
.struck { color: var(--ink-faint); text-decoration: line-through; }
.chips { display: flex; flex-wrap: wrap; gap: 10px; }
.pchip { display: flex; align-items: center; gap: 10px; padding: 11px 14px; border-radius: 16px; border: 1px solid var(--border); background: var(--surface); cursor: pointer; text-align: left; min-width: 0; transition: transform .25s cubic-bezier(.22,1,.36,1), border-color .25s ease; }
.pchip:hover { transform: translateY(-2px); }
.pchip[aria-pressed='true'] { border-color: var(--accent); background: var(--accent-soft); }
.pchip .pico { width: 34px; height: 34px; border-radius: 11px; display: grid; place-items: center; background: var(--neutral-bg); color: var(--ink-soft); flex-shrink: 0; }
.pchip[aria-pressed='true'] .pico { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); }
.pchip .pico svg { width: 17px; height: 17px; }
.pchip b { display: block; font-size: 13.5px; font-weight: 700; }
.pchip small { display: block; font-size: 11.5px; color: var(--ink-faint); }
.pchip.disabled { border-style: dashed; opacity: .65; cursor: not-allowed; }
.pchip.disabled:hover { transform: none; }
.tag { display: inline-flex; align-items: center; gap: 4px; padding: 1px 8px; border-radius: 100px; font-size: 10.5px; font-weight: 700; text-transform: uppercase; letter-spacing: .05em; }
.tag.warn { background: var(--warning-bg); color: var(--warning); }
.tag.acc { background: var(--accent-soft); color: var(--accent); }
.tag.neu { background: var(--neutral-bg); color: var(--neutral-ink); }
.tl { position: relative; display: grid; gap: 0; }
.tl-group { display: grid; grid-template-columns: 150px minmax(0, 1fr); gap: 14px; padding: 14px 0; border-top: 1px dashed var(--border); }
.tl-group:first-child { border-top: 0; padding-top: 0; }
.tl-ms { display: flex; flex-direction: column; gap: 2px; padding-top: 6px; }
.tl-ms b { font-family: var(--font-head); font-size: 14px; }
.tl-ms small { color: var(--ink-faint); font-size: 12px; }
.tl-ms .dot3 { width: 12px; height: 12px; border-radius: 50%; background: linear-gradient(135deg, var(--accent), var(--accent-2)); margin-bottom: 4px; }
.notices { display: flex; flex-wrap: wrap; gap: 10px; min-width: 0; }
.notice-card { display: flex; flex-direction: column; gap: 6px; padding: 12px 14px; border-radius: 16px; border: 1px solid var(--border); background: var(--surface); min-width: 190px; flex: 1 1 210px; max-width: 320px; position: relative; text-align: left; cursor: pointer; transition: transform .25s cubic-bezier(.22,1,.36,1), border-color .25s ease; }
.notice-card:hover { transform: translateY(-2px); border-color: color-mix(in oklch, var(--accent) 45%, var(--border)); }
.notice-card .nt { display: flex; justify-content: space-between; gap: 8px; align-items: center; }
.notice-card .nt b { font-size: 13.5px; font-weight: 700; }
.notice-card .nd { font-family: var(--font-head); font-weight: 700; font-size: 17px; font-variant-numeric: tabular-nums; }
.notice-card .nm { display: flex; gap: 8px; align-items: center; color: var(--ink-soft); font-size: 12px; flex-wrap: wrap; }
.notice-card .nm svg { width: 14px; height: 14px; }
.notice-card.added { border-color: var(--success); }
.notice-card.edited { border-color: var(--warning); }
.notice-card.removed { opacity: .55; border-style: dashed; }
.notice-card.removed .nd, .notice-card.removed b { text-decoration: line-through; }
.notice-card .nact { display: flex; gap: 2px; margin-left: -6px; }
.icon-ghost { width: 28px; height: 28px; display: grid; place-items: center; border-radius: 9px; border: 0; background: none; color: var(--ink-faint); cursor: pointer; }
.icon-ghost:hover { background: var(--neutral-bg); color: var(--ink); }
.icon-ghost svg { width: 15px; height: 15px; }
.fixedbar { position: sticky; bottom: calc(14px + env(safe-area-inset-bottom, 0px)); z-index: 5; padding: 12px 18px; display: flex; align-items: center; gap: 14px; flex-wrap: wrap; justify-content: space-between; background: var(--dialog-bg); animation: pop-in .35s cubic-bezier(.22,1,.36,1); }
.setgroups { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 22px; }
.setgroup h4 { margin: 0 0 8px; font-size: 11px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.setrow { display: flex; flex-direction: column; gap: 4px; padding: 8px 12px; border-radius: 12px; background: color-mix(in oklch, var(--neutral-bg) 55%, transparent); margin-bottom: 6px; }
.setrow.changed { background: var(--accent-soft); }
.setrow .sr1 { display: flex; justify-content: space-between; align-items: center; gap: 10px; min-height: 32px; }
.setrow .sr1 > span:first-child { color: var(--ink-soft); font-size: 13px; display: flex; align-items: center; gap: 4px; min-width: 0; }
.setrow .inherit { font-size: 11.5px; color: var(--ink-faint); display: flex; justify-content: space-between; gap: 8px; align-items: center; }
.setrow .err { color: var(--danger); font-size: 12px; font-weight: 600; }
.input.sm { padding: 6px 10px; width: 84px; text-align: right; font-weight: 700; font-variant-numeric: tabular-nums; border-radius: 10px; }
.input.bad { border-color: var(--danger); }
.hours { display: flex; align-items: center; gap: 6px; }
.hours .select { padding: 6px 28px 6px 10px; font-variant-numeric: tabular-nums; }
.collapse-h { display: flex; width: 100%; align-items: center; justify-content: space-between; background: none; border: 0; cursor: pointer; padding: 2px 0; font-family: var(--font-head); font-weight: 600; font-size: 15px; color: var(--ink); text-align: left; gap: 10px; }
.collapse-h svg { width: 16px; height: 16px; color: var(--ink-faint); transition: transform .25s ease; flex-shrink: 0; }
.collapse-h[aria-expanded='true'] svg { transform: rotate(180deg); }
.count-pill { display: inline-grid; place-items: center; min-width: 20px; height: 18px; padding: 0 6px; border-radius: 100px; background: var(--neutral-bg); color: var(--ink-soft); font-size: 11px; font-weight: 700; margin-left: 6px; }
.count-pill.acc { background: var(--accent-soft); color: var(--accent); }
.impact { display: flex; align-items: center; gap: 14px; }
.impact .ibig { font-family: var(--font-head); font-weight: 700; font-size: 38px; line-height: 1; font-variant-numeric: tabular-nums; }
.impact .iico { width: 44px; height: 44px; border-radius: 14px; display: grid; place-items: center; background: var(--accent-soft); color: var(--accent); }
.impact .iico svg { width: 21px; height: 21px; }
.label-up { font-size: 11px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.result { padding: 36px 24px; display: flex; flex-direction: column; align-items: center; text-align: center; gap: 12px; }
.result .rico { width: 56px; height: 56px; border-radius: 18px; display: grid; place-items: center; }
.result .rico svg { width: 26px; height: 26px; }
.result .rico.success { background: var(--success-bg); color: var(--success); }
.result .rico.warning { background: var(--warning-bg); color: var(--warning); }
.result h2 { margin: 0; font-family: var(--font-head); font-size: 20px; }
.result p { margin: 0; color: var(--ink-soft); max-width: 52ch; }
.field-err { color: var(--danger); font-size: 12px; font-weight: 600; }
.strip { display: flex; align-items: center; gap: 12px; padding: 12px 16px; border-radius: 18px; border: 1px solid var(--warning); background: color-mix(in oklch, var(--warning-bg) 70%, transparent); flex-wrap: wrap; }
.strip .grow { flex: 1; min-width: 200px; }
.strip b { display: block; font-size: 14px; }
.strip small { color: var(--ink-soft); font-size: 12.5px; }
.datatable-cards { display: none; padding: 12px; gap: 10px; flex-direction: column; }
.rowcard { display: flex; flex-direction: column; gap: 8px; border: 1px solid var(--border); background: var(--surface); border-radius: 16px; padding: 14px; text-align: left; cursor: pointer; }
.rowcard .rc { display: flex; justify-content: space-between; gap: 10px; align-items: center; font-size: 13px; }
.rowcard .rc > span:first-child { font-size: 11px; font-weight: 700; text-transform: uppercase; letter-spacing: .06em; color: var(--ink-faint); }
.pager { display: flex; align-items: center; justify-content: space-between; gap: 10px; padding: 12px 18px; border-top: 1px solid var(--border); flex-wrap: wrap; color: var(--ink-faint); font-size: 12.5px; }
.pager .pbtns { display: flex; gap: 6px; align-items: center; }
.pager .pbtns .btn { min-width: 34px; }
th .thwrap { display: inline-flex; align-items: center; gap: 4px; }
.fbtn { width: 24px; height: 24px; display: inline-grid; place-items: center; border-radius: 7px; border: 0; background: none; color: var(--ink-faint); cursor: pointer; padding: 0; }
.fbtn:hover { background: var(--neutral-bg); color: var(--ink); }
.fbtn.on { background: var(--accent-soft); color: var(--accent); }
.fbtn svg { width: 13px; height: 13px; }
.sortbtn { display: inline-flex; align-items: center; gap: 4px; background: none; border: 0; padding: 0; font: inherit; color: inherit; letter-spacing: inherit; text-transform: inherit; cursor: pointer; }
.sortbtn svg { width: 12px; height: 12px; }
.fpop .fclear { margin-top: 4px; }
.fpop .fcount { margin-left: auto; color: var(--ink-faint); font-variant-numeric: tabular-nums; font-size: 12px; }
.mail { border: 1px solid var(--border); border-radius: 16px; background: var(--dialog-bg); overflow: hidden; }
.mail .mh { padding: 14px 16px; border-bottom: 1px solid var(--border); display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 4px 12px; font-size: 13px; }
.mail .mh dt { color: var(--ink-faint); }
.mail .mh dd { margin: 0; font-weight: 600; overflow-wrap: anywhere; }
.mail .mb { padding: 16px; white-space: pre-wrap; font-size: 14px; line-height: 1.55; font-family: var(--font-body); overflow-wrap: anywhere; }
.pilltabs { display: flex; gap: 8px; flex-wrap: wrap; }
.bellitem { display: flex; gap: 12px; padding: 12px 14px; border-radius: 14px; background: var(--surface); border: 1px solid var(--border); }
.bellitem .bico { width: 34px; height: 34px; border-radius: 11px; display: grid; place-items: center; background: var(--accent-soft); color: var(--accent); flex-shrink: 0; }
.bellitem .bico svg { width: 17px; height: 17px; }
.bellitem p { margin: 0; font-size: 13.5px; line-height: 1.45; }
.bellitem small { color: var(--ink-faint); font-size: 12px; }
.locklist { list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 8px; }
.locklist li { display: flex; gap: 10px; align-items: center; padding: 10px 12px; border-radius: 12px; background: color-mix(in oklch, var(--neutral-bg) 55%, transparent); font-size: 13.5px; }
.locklist li svg { width: 15px; height: 15px; color: var(--ink-faint); flex-shrink: 0; }
.locklist li span { flex: 1; min-width: 0; }
.prefrow { display: flex; align-items: center; justify-content: space-between; gap: 16px; padding: 14px 16px; border-radius: 16px; background: var(--accent-soft); }
.prefrow b { display: block; font-size: 14.5px; }
.prefrow small { color: var(--ink-soft); font-size: 12.5px; }
.shake { animation: none; }
@media (max-width: 900px) {
  .setgroups { grid-template-columns: minmax(0, 1fr); }
  .tl-group { grid-template-columns: minmax(0, 1fr); gap: 8px; }
  .tl-ms { flex-direction: row; align-items: center; gap: 8px; padding-top: 0; flex-wrap: wrap; }
  .tl-ms .dot3 { margin-bottom: 0; }
  .notice-card { max-width: none; }
}
@media (max-width: 767px) {
  .cmp-wrap { display: none; }
  .datatable-cards.cmp { display: flex; }
  .fixedbar .btn { flex: 1; }
}

/* ===== Comprobante de transferencia (V2-04b1c) ===== */
.mono, .amt { font-family: var(--font-body); font-variant-numeric: tabular-nums; }
.page { max-width: 640px; width: 100%; margin: 0 auto; display: flex; flex-direction: column; gap: 16px; }
.page.wide { max-width: 720px; }
.ctx { padding: 16px 18px; display: flex; flex-direction: column; gap: 10px; }
.ctx .chiprow { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
.datechip { display: inline-flex; align-items: center; gap: 6px; background: var(--neutral-bg); border-radius: 100px; padding: 5px 12px; font-size: 12.5px; font-weight: 600; color: var(--ink-soft); }
.datechip svg { width: 14px; height: 14px; }
.invlist { display: flex; flex-direction: column; gap: 6px; }
.invrow { display: grid; grid-template-columns: 22px minmax(0,1fr) auto; gap: 12px; align-items: center; padding: 11px 14px; border-radius: 14px; border: 1px solid var(--border); background: var(--surface); cursor: pointer; text-align: left; width: 100%; transition: background .2s ease, border-color .2s ease; }
.invrow:hover { background: var(--accent-soft); }
.invrow .box { width: 20px; height: 20px; border-radius: 7px; border: 1.5px solid var(--border); display: grid; place-items: center; color: var(--on-accent); }
.invrow .box svg { width: 13px; height: 13px; opacity: 0; }
.invrow.sel { border-color: var(--accent); background: color-mix(in oklch, var(--accent-soft) 55%, transparent); }
.invrow.sel .box { background: linear-gradient(135deg, var(--accent), var(--accent-2)); border-color: transparent; }
.invrow.sel .box svg { opacity: 1; }
.invrow.covered { border-color: var(--success); background: color-mix(in oklch, var(--success-bg) 60%, transparent); }
.invrow.covered .box { background: var(--success); border-color: transparent; }
.invrow.short { border-color: var(--warning); background: color-mix(in oklch, var(--warning-bg) 60%, transparent); }
.invrow.short .box { background: var(--warning); border-color: transparent; }
.invrow.info { cursor: default; opacity: .85; border-style: dashed; }
.invrow.info:hover { background: var(--surface); }
.invrow .t b { font-weight: 600; display: block; font-size: 14px; }
.invrow .t small { color: var(--ink-faint); font-size: 12px; }
.invrow .t small.warn { color: var(--warning); font-weight: 700; }
.invrow .a { text-align: right; display: flex; flex-direction: column; gap: 4px; align-items: flex-end; }
.invrow .a .amt { font-size: 14px; }
.legend { font-size: 12.5px; color: var(--ink-faint); display: flex; gap: 8px; align-items: center; }
.legend svg { width: 14px; height: 14px; flex-shrink: 0; }
.drop { display: flex; flex-direction: column; align-items: center; gap: 4px; }
.drop svg { width: 22px; height: 22px; }
.drop.has { border-style: solid; border-color: var(--success); background: var(--success-bg); color: var(--ink); }
.drop.has .fn { font-weight: 700; }
.drop.bad { border-color: var(--danger); }
.field.err .input { border-color: var(--danger); }
.ferr { color: var(--danger); font-size: 12px; font-weight: 600; }
.addlink { align-self: flex-start; }
.what { display: flex; flex-direction: column; gap: 8px; }
.sumline { display: flex; justify-content: space-between; gap: 12px; font-size: 13.5px; }
.sumline b { font-weight: 700; }
.pending-q { margin-left: 6px; }
.status-hero { display: flex; gap: 14px; align-items: flex-start; padding: 20px 22px; }
.status-hero .big { width: 44px; height: 44px; border-radius: 14px; display: grid; place-items: center; flex-shrink: 0; }
.status-hero .big svg { width: 22px; height: 22px; }
.status-hero .big.warning { background: var(--warning-bg); color: var(--warning); }
.status-hero .big.success { background: var(--success-bg); color: var(--success); }
.status-hero .big.danger { background: var(--danger-bg); color: var(--danger); }
.status-hero h2 { margin: 0; font-family: var(--font-head); font-size: 17px; }
.status-hero p { margin: 4px 0 0; color: var(--ink-soft); font-size: 13.5px; }
.quote { border-left: 3px solid var(--danger); padding: 6px 12px; margin: 8px 0 0; color: var(--ink); background: color-mix(in oklch, var(--danger-bg) 50%, transparent); border-radius: 0 10px 10px 0; font-size: 13.5px; }
.spin { width: 14px; height: 14px; border-radius: 50%; border: 2px solid currentColor; border-right-color: transparent; animation: spin .7s linear infinite; }
@keyframes spin { to { transform: rotate(360deg); } }
.stepper-wrap { overflow-x: auto; }
.paybar { margin-top: 4px; }
@media (max-width: 640px) { .invrow { padding: 10px 12px; gap: 10px; } .stepper .st { font-size: 12.5px; padding-right: 10px; } .stepper .bar { width: 12px; } }
@media (prefers-reduced-motion: reduce) { * { animation-duration: .01ms !important; transition-duration: .01ms !important; } }

.invrow.cov-none { }
.t small.ok { color: var(--success); font-weight: 700; }
@media (max-width: 768px) { .tablecard.wide table { display: none; } .tablecard.wide .mcard .btn { align-self: flex-start; } }
.sep { flex: 1; }
.mcard .amt, .tablecard.wide .mcard .amt, .paybar .sum b { font-family: var(--font-body); }

.countdown { font-family: var(--font-body); font-variant-numeric: tabular-nums; }
.offer { padding: 20px 24px; display: flex; gap: 18px; align-items: center; flex-wrap: wrap; }
.offer .ico { width: 46px; height: 46px; border-radius: 14px; background: var(--accent-soft); color: var(--accent); display: grid; place-items: center; flex-shrink: 0; align-self: flex-start; }
.offer .ico.warning { background: var(--warning-bg); color: var(--warning); }
.offer .ico.success { background: var(--success-bg); color: var(--success); }
.offer .ico.danger { background: var(--danger-bg); color: var(--danger); }
.offer .ico.neutral { background: var(--neutral-bg); color: var(--ink-faint); }
.offer .ico svg { width: 22px; height: 22px; }
.ofr { flex: 1; min-width: 240px; display: flex; flex-direction: column; gap: 8px; align-items: flex-start; }
.label { font-size: 11px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.label.sml { font-size: 10.5px; }
.bigline { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 14px; }
.bignum { font-family: var(--font-head); font-weight: 700; font-size: 32px; letter-spacing: -0.02em; font-variant-numeric: tabular-nums; }
.bignum.xl { font-size: 40px; }
.was { color: var(--ink-faint); font-size: 15px; font-variant-numeric: tabular-nums; }
.ometa { display: flex; align-items: center; gap: 8px; color: var(--ink-soft); font-size: 13px; flex-wrap: nowrap; }
.ometa > span:not(.tip) { min-width: 0; flex: 1 1 auto; }
.ometa .tip { flex-shrink: 0; }
.ometa svg { width: 15px; height: 15px; flex-shrink: 0; }
.ometa.soon { padding: 10px 12px; border-radius: 12px; background: var(--neutral-bg); color: var(--ink-soft); }
.cuotas { width: 100%; max-width: 520px; display: flex; flex-direction: column; font-size: 13px; border: 1px solid var(--border); border-radius: 14px; overflow: hidden; background: var(--surface); }
.crow { display: grid; grid-template-columns: minmax(0, 1.4fr) repeat(3, minmax(0, 1fr)); gap: 8px; padding: 8px 12px; border-bottom: 1px solid var(--border); }
.crow:last-child { border-bottom: 0; }
.crow.chead { font-size: 10.5px; text-transform: uppercase; letter-spacing: .07em; color: var(--ink-faint); font-weight: 700; }
.crow.ctot { font-weight: 700; background: color-mix(in oklch, var(--neutral-bg) 50%, transparent); }
.crow .minus { color: var(--success); }
.crow .num { text-align: right; }
.termcheck { display: grid; grid-template-columns: 20px minmax(0, 1fr); gap: 12px; align-items: start; padding: 14px; border-radius: 14px; border: 1px solid var(--border); background: var(--surface); font-size: 14px; line-height: 1.5; cursor: pointer; }
.termcheck.err { border-color: var(--danger); }
.termcheck .check { margin-top: 3px; }
.mocknote { align-self: flex-start; border: 1px dashed var(--border); border-radius: 10px; padding: 5px 10px; font-size: 11.5px; color: var(--ink-faint); }
.field.err .input { border-color: var(--danger); }
.field.err .reason, .reason { color: var(--danger); }
.annual-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(190px, 1fr)); gap: 12px; padding: 12px 20px; }
.glass-flat { background: color-mix(in oklch, var(--neutral-bg) 45%, transparent); border-radius: 16px; }
.annual-meta { padding: 4px 20px 16px; }
.termsbox { margin-top: 10px; padding: 12px 14px; border-radius: 12px; background: var(--neutral-bg); color: var(--ink-soft); font-size: 13px; line-height: 1.5; }
.stack > .section-title { margin-top: 4px; }
.paybar .btn[aria-disabled='true'] { opacity: .5; cursor: not-allowed; }
.pay-grid .panel .bigline { margin-bottom: 2px; }
.status-hero b { font-variant-numeric: tabular-nums; }
.fpop { right: 0; }
@media (max-width: 640px) { .bignum { font-size: 28px; } .bignum.xl { font-size: 34px; } .offer { padding: 18px; } .offer > .btn { width: 100%; } .crow { grid-template-columns: minmax(0, 1.3fr) repeat(3, minmax(0, 1fr)); padding: 8px; font-size: 12px; } .tabs { max-width: 100%; } }
@media (prefers-reduced-motion: reduce) { * { animation: none !important; transition: none !important; } }

.stepper .st.fail { color: var(--danger); border-color: var(--danger); }
.stepper .st.fail i { background: var(--danger-bg); color: var(--danger); }
.bank .mono { font-family: var(--font-mono); }
@media (max-width: 640px) { .crow { grid-template-columns: minmax(0, 1fr) auto; } .crow > :not(:first-child):not(:last-child) { display: none; } }

.drawer-user { display: flex; flex-direction: column; gap: 2px; padding: 12px 14px; margin-bottom: 4px; border-top: 1px solid var(--border); }
.drawer-user small { color: var(--ink-faint); }
.paybar .sum { transition: none; }
.yblock { padding: 18px 22px; display: flex; flex-direction: column; gap: 2px; }
.yrow { display: flex; gap: 16px; align-items: center; flex-wrap: wrap; padding: 12px 0; }
.yrow + .yrow { border-top: 1px solid var(--border); }
.yrow .ico { width: 42px; height: 42px; border-radius: 13px; background: var(--accent-soft); color: var(--accent); display: grid; place-items: center; flex-shrink: 0; }
.yrow .ico svg { width: 20px; height: 20px; }
.yrow.blocked .ico { background: var(--neutral-bg); color: var(--ink-faint); }
.yrow .txt { flex: 1; min-width: 220px; }
.yrow .txt b { font-weight: 700; font-size: 14.5px; }
.yrow .txt p { margin: 3px 0 0; color: var(--ink-soft); font-size: 13px; }
.yrow .txt .why { display: block; margin-top: 3px; font-size: 13px; color: var(--ink); font-weight: 600; }
.how { margin: 0; padding: 0; list-style: none; display: flex; flex-direction: column; gap: 12px; counter-reset: n; }
.how li { display: grid; grid-template-columns: 24px minmax(0, 1fr); gap: 10px; font-size: 13.5px; counter-increment: n; }
.how li::before { content: counter(n); width: 24px; height: 24px; border-radius: 50%; background: var(--neutral-bg); color: var(--neutral-ink); display: grid; place-items: center; font-size: 12px; font-weight: 700; }
.how small { display: block; color: var(--ink-faint); font-size: 12.5px; margin-top: 2px; }
.okhead { display: flex; gap: 14px; align-items: center; }
.okhead .eico { width: 48px; height: 48px; border-radius: 16px; background: var(--success-bg); color: var(--success); display: grid; place-items: center; flex-shrink: 0; }
.okhead .eico svg { width: 22px; height: 22px; }
.okhead b { font-family: var(--font-head); font-size: 17px; display: block; }
.okhead small { color: var(--ink-faint); font-size: 13px; }
@media (max-width: 640px) { .yrow .btn { width: 100%; } .okactions .btn { width: 100%; } }
.okactions { display: flex; gap: 10px; flex-wrap: wrap; }
</style>
<div id="app"></div>
<script>
const ICONS = {
  home: '<path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/>',
  users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5s5.7 2 6.5 5.5"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.8c1.8.8 3 2.6 3.5 5.2"/>',
  usercog: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5 1.3 0 2.5.3 3.5 1"/><circle cx="18" cy="17" r="2.5"/><path d="M18 13v1.5M18 19.5V21M14 17h1.5M20.5 17H22"/>',
  receipt: '<path d="M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2z"/><path d="M9 8h6M9 12h6"/>',
  file: '<path d="M14 3H6a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9z"/><path d="M14 3v6h6"/>',
  calcheck: '<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18M8 3v3M16 3v3"/><path d="M9 15l2 2 4-4"/>',
  book: '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V3H6.5A2.5 2.5 0 0 0 4 5.5z"/><path d="M4 19.5A2.5 2.5 0 0 0 6.5 22H20v-5"/>',
  checkc: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16 10"/>',
  clip: '<rect x="5" y="4" width="14" height="17" rx="2"/><path d="M9 4V3h6v1"/><path d="M9 11l2 2 4-4M9 17h6"/>',
  chart: '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
  wallet: '<path d="M3 7a2 2 0 0 1 2-2h13v4"/><rect x="3" y="7" width="18" height="13" rx="2.5"/><path d="M16 13.5h2"/>',
  refresh: '<path d="M20 11a8 8 0 0 0-14.5-4.5L3 9"/><path d="M3 4v5h5"/><path d="M4 13a8 8 0 0 0 14.5 4.5L21 15"/><path d="M21 20v-5h-5"/>',
  sliders: '<path d="M4 6h10M18 6h2M4 12h4M12 12h8M4 18h12M20 18h0"/><circle cx="16" cy="6" r="2"/><circle cx="10" cy="12" r="2"/><circle cx="18" cy="18" r="2"/>',
  out: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/>',
  bell: '<path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
  moon: '<path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/>',
  menu: '<path d="M4 6h16M4 12h16M4 18h16"/>',
  chev: '<path d="M6 9l6 6 6-6"/>',
  back: '<path d="M19 12H5"/><path d="M12 19l-7-7 7-7"/>',
  info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  check: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16 10"/>',
  warn: '<path d="M12 3l9.5 17h-19z"/><path d="M12 10v4M12 17h.01"/>',
  x: '<circle cx="12" cy="12" r="9"/><path d="M9 9l6 6M15 9l-6 6"/>',
  search: '<circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/>',
  filter: '<path d="M3 5h18l-7 8v6l-4 2v-8z"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  flask: '<path d="M9 3h6M10 3v6L4.5 18.5A2 2 0 0 0 6.2 21.5h11.6a2 2 0 0 0 1.7-3L14 9V3"/><path d="M7.5 15h9"/>',
  cap: '<path d="M22 10L12 5 2 10l10 5 10-5z"/><path d="M6 12v5c3 2 9 2 12 0v-5"/>',
  lock: '<rect x="5" y="11" width="14" height="10" rx="2.5"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  mail: '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="M3.5 7l8.5 6 8.5-6"/>',
  trash: '<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/>',
  pencil: '<path d="M4 20l1-4L16.5 4.5a2.1 2.1 0 0 1 3 3L8 19z"/>',
  copy: '<rect x="8" y="8" width="12" height="12" rx="2.5"/><path d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/>',
  repeat: '<path d="M17 2l3 3-3 3"/><path d="M4 11V9a4 4 0 0 1 4-4h12"/><path d="M7 22l-3-3 3-3"/><path d="M20 13v2a4 4 0 0 1-4 4H4"/>',
  phone: '<path d="M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2z"/>',
  branch: '<circle cx="6" cy="5" r="2"/><circle cx="6" cy="19" r="2"/><circle cx="18" cy="9" r="2"/><path d="M6 7v10M18 11c0 4-12 2-12 6"/>',
  graduation: '<path d="M22 10L12 5 2 10l10 5 10-5z"/><path d="M6 12v5c3 2 9 2 12 0v-5"/>',
  belloff: '<path d="M9 4.5A5 5 0 0 1 17 8v3.4c0 .6.2 1.2.6 1.7l1.4 2.3M7 8c0 3-1 4.5-2 6.5V17h11"/><path d="M10 20a2 2 0 0 0 4 0M3 3l18 18"/>',
  usersgroup: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5s5.7 2 6.5 5.5"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.8c1.8.8 3 2.6 3.5 5.2"/>',
  sort: '<path d="M8 9l4-4 4 4M8 15l4 4 4-4"/>',
  sortup: '<path d="M8 14l4-4 4 4"/>',
  sortdown: '<path d="M8 10l4 4 4-4"/>',
  listfilter: '<path d="M3 6h18M7 12h10M10 18h4"/>',
  arrowr: '<path d="M5 12h14M13 6l6 6-6 6"/>',
  eye: '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
  inbox: '<path d="M3 13l3-8h12l3 8v6a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"/><path d="M3 13h5l1 2h6l1-2h5"/>',
  shield: '<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/>',
  user: '<circle cx="12" cy="8" r="4"/><path d="M4 21c1-4 4-6 8-6s7 2 8 6"/>',
  pin: '<path d="M12 21s7-6.2 7-11a7 7 0 0 0-14 0c0 4.8 7 11 7 11z"/><circle cx="12" cy="10" r="2.5"/>',
  send: '<path d="M21 3L10 14"/><path d="M21 3l-7 18-4-7-7-4z"/>',
  layers: '<path d="M12 3l9 5-9 5-9-5z"/><path d="M3 13l9 5 9-5"/>'
};
const svg = (n, extra = '') => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" ${extra}>${ICONS[n]}</svg>`;
const esc = (s) => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const pill = (tone, label, dot = true) => `<span class="pill ${tone}">${dot ? '<span class="dot"></span>' : ''}${label}</span>`;
const fmtMoney = (n, cur = 'ARS') => (cur === 'USD' ? 'USD ' : 'ARS ') + n.toLocaleString('es-AR', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const tip = (text, pos = '') => `<button type="button" class="tip ${pos}" aria-label="Más información">${svg('info')}<span class="tipbox" role="tooltip">${esc(text)}</span></button>`;
const isDark = () => { const r = document.documentElement; return r.dataset.theme === 'dark' || (!r.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches); };
function toggleTheme() { document.documentElement.dataset.theme = isDark() ? 'light' : 'dark'; }
function toast(msg, tone = 'success') {
  document.querySelectorAll('.toast').forEach(t => t.remove());
  const el = document.createElement('div');
  el.className = 'toast'; el.setAttribute('role', 'status');
  el.innerHTML = (tone === 'error' ? svg('x', 'style="color:var(--danger)"') : svg('check')) + `<span>${msg}</span>`;
  document.body.appendChild(el);
  setTimeout(() => el.remove(), 4200);
}
function moveSlider(listId) {
  const list = document.getElementById(listId), slider = document.getElementById(listId + '-s');
  if (!list || !slider) return;
  const active = list.querySelector('[aria-selected="true"]');
  if (!active) return;
  slider.style.width = active.offsetWidth + 'px';
  if (list.scrollWidth > list.clientWidth) list.scrollLeft = Math.max(0, active.offsetLeft - 24);
  slider.style.transform = `translateX(${active.offsetLeft}px)`;
}
const moveAllSliders = () => document.querySelectorAll('.tabs[id]').forEach(t => moveSlider(t.id));
function tabs(id, items, current, attr) {
  return `<div class="tabs" id="${id}" role="tablist"><span class="slider" id="${id}-s"></span>${items.map(t => `<button role="tab" aria-selected="${t.id === current}" data-${attr}="${t.id}">${t.label}${t.count != null ? `<span class="count-pill" style="${t.id === current ? 'background:color-mix(in oklch, var(--on-accent) 25%, transparent);color:var(--on-accent)' : ''}">${t.count}</span>` : ''}</button>`).join('')}</div>`;
}
function sidebarHtml(items, activeId, counts = {}, drawer = false) {
  const list = items.map(i => i.group ? `<div class="navgroup">${i.group}</div>` : `<button class="navitem ${i.id === activeId ? 'active' : ''}" data-nav="${i.id}" ${i.id === activeId ? 'aria-current="page"' : ''}>${svg(i.icon)}<span>${i.label}</span>${i.pill ? `<span class="tag acc" style="margin-left:auto">${i.pill}</span>` : ''}${counts[i.id] ? `<span class="ncount">${counts[i.id]}</span>` : ''}</button>`).join('');
  const who = isStaff() ? USER[S.staffRole] : 'Valentina Suárez';
  return `<div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b>${drawer ? `<button class="iconbtn drawer-close" aria-label="Cerrar menú" style="margin-left:auto">${svg('x')}</button>` : ''}</div><nav class="nav" aria-label="Principal">${list}</nav><div class="spacer"></div>${drawer ? `<div class="drawer-user"><b>${who}</b><small>${isStaff() ? 'Personal' : 'Alumna'}</small></div>` : ''}<button class="navitem">${svg('out')}<span>Cerrar sesión</span></button>`;
}
function topbarHtml(title, sub) {
  return `<div class="topbar"><button class="iconbtn burger" id="burger" aria-label="Abrir menú">${svg('menu')}</button><div class="grow"><h1>${title}</h1>${sub ? `<div class="sub">${sub}</div>` : ''}</div><button class="iconbtn" aria-label="Notificaciones">${svg('bell')}<span class="badge">2</span></button><button class="iconbtn" id="theme" aria-label="Cambiar tema">${svg(isDark() ? 'sun' : 'moon')}</button></div>`;
}
function openDrawer(html) {
  const bg = document.createElement('div'); bg.className = 'drawer-bg';
  const d = document.createElement('div'); d.className = 'drawer glass'; d.innerHTML = html;
  bg.addEventListener('click', () => { bg.remove(); d.remove(); });
  d.addEventListener('click', e => { if (e.target.closest('[data-nav], .drawer-close')) { bg.remove(); d.remove(); } });
  d.setAttribute('role', 'dialog'); d.setAttribute('aria-modal', 'true'); d.setAttribute('aria-label', 'Menú');
  const cb = d.querySelector('.drawer-close'); if (cb) cb.focus();
  document.body.append(bg, d);
  return d;
}
function closeOverlays() { document.querySelectorAll('.sheet, .sheet-bg, .dlg-bg, .drawer, .drawer-bg').forEach(n => n.remove()); }
document.addEventListener('keydown', e => { if (e.key === 'Escape') { closeOverlays(); document.querySelectorAll('.fpop').forEach(n => n.remove()); } });
document.addEventListener('click', e => {
  if (e.target.closest('.tip')) { const t = e.target.closest('.tip'); document.querySelectorAll('.tip.open').forEach(x => x !== t && x.classList.remove('open')); t.classList.toggle('open'); return; }
  document.querySelectorAll('.tip.open').forEach(x => x.classList.remove('open'));
});
addEventListener('resize', moveAllSliders);
addEventListener('load', () => { moveAllSliders(); setTimeout(moveAllSliders, 300); });

const NAVA = [
  { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'cursos', label: 'Mis cursos', icon: 'book' },
  { id: 'carreras', label: 'Mis carreras', icon: 'cap' }, { id: 'pagos', label: 'Pagos', icon: 'wallet' },
  { id: 'catalogo', label: 'Catálogo', icon: 'layers' }, { id: 'opciones', label: 'Opciones', icon: 'sliders' }
];
const NAVS = [
  { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'alumnos', label: 'Alumnos', icon: 'users' },
  { id: 'personal', label: 'Personal', icon: 'usercog' }, { id: 'facturacion', label: 'Facturación', icon: 'receipt' },
  { id: 'financiero', label: 'Financiero', icon: 'chart' }, { id: 'constancias', label: 'Constancias', icon: 'file' },
  { id: 'asistencia', label: 'Solicitudes de asistencia', icon: 'calcheck' }, { id: 'gestion', label: 'Gestión académica', icon: 'cap' }
];
const USER = { administrativo: 'Marcos Ledesma', director: 'Inés Carbone' };
const FEE = 45000, DUE = '12/02/2027', CAREER = 'Tecnicatura en Enfermería', INSTALLMENT = 80000, INVOICE = 'A-0001-00004812';
const SCN = ['offer', 'both', 'debt', 'early', 'nofee', 'issued', 'paid'];
const SCN_LABEL = {
  offer: 'Disponible', both: 'Disponible con pago anual', debt: 'Con cuotas vencidas', early: 'Todavía no abre',
  nofee: 'Sin precio 2027 cargado', issued: 'Emitida, pendiente de pago', paid: 'Pagada por adelantado'
};
const SCREENS = [['a-cuenta', 'Alumno · Pagos'], ['a-confirmar', 'Alumno · Pagar la matrícula'], ['a-factura', 'Alumno · Factura generada'], ['s-cuenta', 'Staff · Estado de cuenta']];
const S = { screen: 'a-cuenta', scn: 'offer', staffRole: 'administrativo', open: true, sending: false };
const money = (n) => '$' + n.toLocaleString('es-AR');
const isStaff = () => S.screen[0] === 's';
const crumb = (...p) => `<nav class="crumb" aria-label="Ubicación">${p.map((x, i) => i === p.length - 1 ? `<span aria-current="page" style="color:var(--ink)">${x[0]}</span>` : `<button data-crumb="${x[1]}">${x[0]}</button><span>›</span>`).join('')}</nav>`;
const kv = (rows) => `<dl class="kv">${rows.map(r => `<dt>${r[0]}</dt><dd>${r[1]}</dd>`).join('')}</dl>`;
const stepper = (cur) => `<div class="stepper" role="list">${['Confirmar', 'Factura'].map((l, k) => `${k ? '<span class="bar"></span>' : ''}<span class="st ${k < cur ? 'done' : k === cur ? 'active' : ''}" role="listitem" ${k === cur ? 'aria-current="step"' : ''}><i>${k < cur ? svg('check') : k + 1}</i>${l}</span>`).join('')}</div>`;
const statePill = (st) => ({ paid: pill('success', 'Pagada'), pending: pill('warning', 'Pendiente'), overdue: pill('danger', 'Vencida') }[st]);

function accountRows() {
  const early = S.scn === 'early', debt = S.scn === 'debt';
  const rows = early
    ? [['Cuota junio 2026', '10/06/2026', 'paid', '12/06/2026'], ['Cuota julio 2026', '10/07/2026', 'paid', '09/07/2026'], ['Cuota agosto 2026', '10/08/2026', 'pending', null]]
    : [['Cuota septiembre 2026', '10/09/2026', 'paid', '08/09/2026'], ['Cuota octubre 2026', '10/10/2026', debt ? 'overdue' : 'paid', debt ? null : '09/10/2026'], ['Cuota noviembre 2026', '10/11/2026', 'pending', null]];
  const out = rows.map(r => ({ concept: r[0], due: r[1], amount: INSTALLMENT, st: r[2], paidOn: r[3] }));
  if (S.scn === 'issued') out.push({ concept: 'Matrícula 2027', due: DUE, amount: FEE, st: 'pending', adv: true, sub: isStaff() ? 'Factura emitida a pedido de la alumna' : 'Factura generada por vos el 10/11/2026' });
  if (S.scn === 'paid') out.push({ concept: 'Matrícula 2027', due: DUE, amount: FEE, st: 'paid', paidOn: '18/09/2026', adv: true, sub: isStaff() ? 'Pagada por adelantado' : 'Pagada por adelantado el 18/09/2026' });
  return out;
}

function advDetail(r) {
  if (r.st === 'paid') return kv([['Pagada el', '18/09/2026'], ['Medio', 'Transferencia · comprobante verificado'], ['Importe', money(FEE)], ['Factura', INVOICE], ['Pedida por', 'la alumna, el 15/09/2026'], ['Si desiste', 'No se devuelve ni queda a favor']]);
  return kv([['Emitida el', '10/11/2026'], ['Importe', money(FEE) + ' · precio del día de emisión'], ['Factura', INVOICE], ['Pedida por', 'la alumna, el 10/11/2026'], ['Pagos', 'Ninguno todavía']]);
}

function accountTable(staff) {
  const rows = accountRows();
  const concept = (r) => `<div class="concept"><b>${r.concept}</b>${r.sub ? `<small>${r.sub}</small>` : ''}</div>`;
  const act = (r) => !staff && r.st !== 'paid' ? `<button class="btn outline sm" data-act="toast" data-msg="Abre el flujo de pago ya aprobado (transferencia con comprobante).">Pagar</button>` : '';
  const head = `<tr><th class="c-pl">Concepto</th><th>Vencimiento</th><th class="num">Importe</th>${staff ? '<th>Pagada el</th>' : ''}<th>Estado</th><th class="c-pr"></th></tr>`;
  const body = rows.map(r => {
    const main = `<tr class="row"><td class="c-pl">${concept(r)}</td><td>${r.due}</td><td class="num amt">${money(r.amount)}</td>${staff ? `<td class="muted">${r.paidOn || '—'}</td>` : ''}<td>${statePill(r.st)}</td><td class="c-pr"><div class="actions">${staff ? (r.adv ? `<button class="chev" data-act="open" aria-expanded="${S.open}" aria-label="Ver detalle">${svg('chev')}</button>` : '') : act(r)}</div></td></tr>`;
    const det = staff && r.adv && S.open ? `<tr class="detail"><td colspan="6">${advDetail(r)}</td></tr>` : '';
    return main + det;
  }).join('');
  const cards = rows.map(r => `<div class="mcard"><div class="top">${concept(r)}<span class="amt">${money(r.amount)}</span></div><div class="bot"><span>Vence ${r.due}</span><span>${statePill(r.st)}</span></div>${staff && r.adv ? `<div>${advDetail(r)}</div>` : ''}${act(r) ? `<div>${act(r)}</div>` : ''}</div>`).join('');
  return `<div class="glass tablecard wide"><div class="row-between" style="padding:16px 20px 8px"><div class="section-title">${staff ? 'Estado de cuenta' : rows.some(x => x.adv) ? 'Cuotas y matrícula' : 'Cuotas'}</div></div><div class="tscroll"><table><thead>${head}</thead><tbody>${body}</tbody></table></div><div class="cards">${cards}</div></div>`;
}

function nextYearBlock() {
  const s = S.scn;
  if (['nofee', 'issued', 'paid'].includes(s)) return '';
  const annual = s === 'both' ? `<div class="yrow"><div class="ico">${svg('repeat')}</div><div class="txt"><b>Pago anual 2027</b><p>Pagá el año completo y ahorrás $80.000. Pedilo hasta el 04/02/2027. No incluye la matrícula, que se paga aparte.</p></div><button class="btn gradient" data-act="toast" data-msg="Pantalla ya aprobada: Pago anual a demanda.">Pedir el año completo</button></div>` : '';
  let fee;
  if (s === 'debt') fee = `<div class="yrow blocked"><div class="ico">${svg('lock')}</div><div class="txt"><b>Matrícula 2027</b><span class="why">Tenés cuotas vencidas: pagalas primero.</span></div><button class="btn outline" data-act="scroll">Ver mis cuotas vencidas</button></div>`;
  else if (s === 'early') fee = `<div class="yrow blocked"><div class="ico">${svg('clock')}</div><div class="txt"><b>Matrícula 2027</b><span class="why">Se puede pagar desde el 1 de septiembre de 2026.</span></div></div>`;
  else fee = `<div class="yrow"><div class="ico">${svg('receipt')}</div><div class="txt"><b>Matrícula 2027</b><p>Al precio de hoy: <b>${money(FEE)}</b>. Vence el ${DUE}.</p></div><button class="btn ${s === 'both' ? 'outline' : 'gradient'}" data-go="a-confirmar">Pagar la matrícula 2027</button></div>`;
  return `<section class="glass yblock" aria-live="polite" aria-label="Para el 2027"><div class="section-title" style="padding-bottom:4px">Para el 2027</div>${s === 'both' ? annual : ''}${fee}</section>`;
}

function cuentaView() {
  return `<div class="stack" style="gap:18px">${crumb(['Pagos', 'a-cuenta'], [CAREER])}
  ${nextYearBlock()}
  <div id="account">${accountTable(false)}</div></div>`;
}

function confirmarView() {
  return `<div class="page wide stack" style="gap:18px">${crumb(['Pagos', 'a-cuenta'], [CAREER, 'a-cuenta'], ['Pagar la matrícula 2027'])}${stepper(0)}
  <div class="pay-grid">
    <section class="glass panel"><h2>Resumen</h2>
      <div class="sumlist"><div class="sumrow"><span>Matrícula 2027<small>${CAREER}</small></span><span class="amt">${money(FEE)}</span></div></div>
      <div class="sumtot"><span>Total</span><span class="amt">${money(FEE)}</span></div>
      ${kv([['Precio', 'El de hoy'], ['Vence', DUE]])}
    </section>
    <section class="glass panel"><h2>Cómo sigue</h2>
      <ol class="how"><li><span><b>Generamos la factura</b><small>Todavía no pagás nada.</small></span></li><li><span><b>La pagás cuando quieras</b><small>Elegís cómo pagarla en el paso siguiente.</small></span></li><li><span><b>En enero no se vuelve a cobrar</b><small>La matrícula queda cubierta para el 2027.</small></span></li></ol>
      <div class="notice neutral" role="note"><b>Qué tenés que saber.</b> Si no cursás en 2027, la matrícula no se devuelve ni queda a favor.</div>
    </section>
  </div>
  <div class="paybar glass"><div class="sum"><b>${money(FEE)}</b><small>Se genera la factura. Todavía no pagás nada.</small></div><button class="btn ghost" data-go="a-cuenta">Cancelar</button><button class="btn gradient" id="do-gen" ${S.sending ? 'disabled' : ''}>${S.sending ? 'Generando…' : 'Continuar al pago'}${S.sending ? '' : svg('arrowr')}</button></div></div>`;
}

function facturaView() {
  return `<div class="page wide stack" style="gap:18px">${crumb(['Pagos', 'a-cuenta'], [CAREER, 'a-cuenta'], ['Pagar la matrícula 2027'])}${stepper(1)}
  <section class="glass panel"><div class="okhead"><div class="eico">${svg('check')}</div><div><b>Factura generada</b><small>Falta el pago para completar la matrícula 2027.</small></div></div>
    ${kv([['Concepto', 'Matrícula 2027 · ' + CAREER], ['Factura', INVOICE], ['Importe', money(FEE)], ['Vence', DUE], ['Estado', pill('warning', 'Pendiente')]])}
    <div class="okactions"><button class="btn gradient" data-act="toast" data-msg="Abre el flujo de pago ya aprobado (transferencia con comprobante).">Pagar ahora</button><button class="btn outline" id="later">Pagar más tarde</button></div>
  </section></div>`;
}

function staffView() {
  return `<div class="stack" style="gap:18px">${crumb(['Facturación', 's-cuenta'], ['Estado de cuenta'])}
  <section class="glass panel"><div class="row-between"><div class="person"><b>Valentina Suárez</b><small>DNI 41.256.390 · ${CAREER} · Inscripción activa</small></div>${S.scn === 'paid' ? pill('success', 'Matrícula 2027 cubierta') : S.scn === 'issued' ? pill('warning', 'Matrícula 2027 pendiente') : pill('neutral', 'Matrícula 2027: no emitida')}</div></section>
  ${accountTable(true)}
  <p class="hint" style="margin:0">Solo lectura. La matrícula anticipada la genera la alumna desde su cuenta.</p></div>`;
}

function coerce() {
  if (S.screen === 'a-confirmar' && !['offer', 'both'].includes(S.scn)) S.scn = 'offer';
  if (S.screen === 'a-factura') S.scn = 'issued';
}

function render() {
  coerce();
  const staff = isStaff();
  const nav = staff ? NAVS : NAVA, active = staff ? 'facturacion' : 'pagos';
  const titles = { 'a-cuenta': ['Pagos', CAREER + ' · 2026'], 'a-confirmar': ['Pagar la matrícula 2027', ''], 'a-factura': ['Pagar la matrícula 2027', ''], 's-cuenta': ['Facturación', ''] }[S.screen];
  const main = { 'a-cuenta': cuentaView, 'a-confirmar': confirmarView, 'a-factura': facturaView, 's-cuenta': staffView }[S.screen]();
  const scnChips = S.screen === 'a-confirmar' || S.screen === 'a-factura' ? '' : `<div class="mockbar"><b>Estado</b>${SCN.map(c => `<button class="chip" data-scn="${c}" aria-pressed="${S.scn === c}">${SCN_LABEL[c]}</button>`).join('')}${staff ? `<b style="margin-left:12px">Rol</b>${['administrativo', 'director'].map(r => `<button class="chip" data-srole="${r}" aria-pressed="${S.staffRole === r}">${r === 'administrativo' ? 'Administrativo' : 'Director'}</button>`).join('')}` : ''}</div>`;
  document.getElementById('app').innerHTML = `<div class="shell"><aside class="sidebar glass">${sidebarHtml(nav, active)}</aside><main class="main">
  <div class="mockbar"><b>Mockup</b>${SCREENS.map(([id, l]) => `<button class="chip" data-screen="${id}" aria-pressed="${S.screen === id}">${l}</button>`).join('')}</div>
  ${scnChips}${topbarHtml(titles[0], titles[1])}${main}</main></div>`;
}

function go(screen) { S.screen = screen; S.sending = false; render(); window.scrollTo({ top: 0 }); }

document.addEventListener('click', e => {
  const t = e.target; let el;
  if ((el = t.closest('[data-screen]'))) { go(el.dataset.screen); return; }
  if ((el = t.closest('[data-scn]'))) { S.scn = el.dataset.scn; if (S.screen === 'a-factura') S.screen = 'a-cuenta'; render(); return; }
  if ((el = t.closest('[data-srole]'))) { S.staffRole = el.dataset.srole; render(); return; }
  if ((el = t.closest('[data-go]'))) { go(el.dataset.go); return; }
  if ((el = t.closest('[data-crumb]'))) { go(el.dataset.crumb); return; }
  if ((el = t.closest('[data-act="toast"]'))) { toast(el.dataset.msg); return; }
  if (t.closest('[data-act="open"]')) { S.open = !S.open; render(); return; }
  if (t.closest('[data-act="scroll"]')) { const a = document.getElementById('account'); if (a) a.scrollIntoView({ behavior: 'smooth', block: 'start' }); return; }
  if (t.closest('#do-gen')) { S.sending = true; render(); setTimeout(() => { S.sending = false; S.screen = 'a-factura'; S.scn = 'issued'; render(); window.scrollTo({ top: 0 }); toast('Factura de la matrícula 2027 generada.'); }, 700); return; }
  if (t.closest('#later')) { S.screen = 'a-cuenta'; S.scn = 'issued'; render(); window.scrollTo({ top: 0 }); return; }
  if (t.closest('#theme')) { toggleTheme(); return render(); }
  if (t.closest('#burger')) { openDrawer(sidebarHtml(isStaff() ? NAVS : NAVA, isStaff() ? 'facturacion' : 'pagos', {}, true)); return; }
  if ((el = t.closest('[data-nav]')) && !el.closest('.drawer')) return toast('Fuera del alcance de este mockup.');
});
render();
</script>

```
