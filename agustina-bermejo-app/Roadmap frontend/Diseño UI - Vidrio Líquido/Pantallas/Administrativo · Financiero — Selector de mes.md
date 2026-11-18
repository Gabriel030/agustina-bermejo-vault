---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Financiero (cabecera con selector de mes)
rol: Administrativo
archivo original: Administrativo-Financiero-MonthPicker.html
artifact: https://claude.ai/artifact/J2vFwg2mYfQsYz2fxR8ooH
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---
# Administrativo · Financiero — Selector de mes

Reemplaza el select de mes del tablero Financiero (lista larga, sin poder cambiar de año) por un `MonthPicker`. Incluye lo ya implementado: select único «Oferta» en Filtros, chip «Carrera: …» con X y rótulo «Hoy · todas las ofertas». Pantalla de `FinancialDashboardPage.jsx` (rama develop).

## Componentes a usar
- `PageContainer` con `title`, `description` (mes · ámbito) y `action` (toolbar): existente.
- `Button` `outline` h-10 (trigger y Filtros), `ghost` (atajos): existente.
- `Popover` (ui) para el picker y para Filtros: existente.
- `Tooltip` (ui) para meses/años deshabilitados y estado vacío: existente.
- `Select` (ui) dentro de Filtros: existente. `StatCard` + `Stagger`, `StatusPill`, `Tabs` segmented, `EmptyState`, `GlassCard`: existentes.
- **Componente nuevo: `MonthPicker` [shared, `components/`]** = Popover + Button + Tooltip. Ningún componente existente cubre selección de mes con navegación de año; no hay calendar en `components/ui/`. Props sugeridas: `value`, `onChange`, `minMonth`, `maxMonth`, `disabled`, `disabledReason`.
- El gráfico de barras del mockup es ilustrativo; en la app va con `TrendBarChart`/`ChartFrame`.

## Comportamiento
- Trigger: ícono de calendario + mes largo («octubre 2026»). Popover `w-[min(18rem,calc(100vw-2rem))]`, cabecera ‹ [2026] ›, tocar el año abre 12 años paginables (flechas «Años anteriores/siguientes»), grilla 3×4, seleccionado relleno, mes actual con anillo y punto. Elegir cierra y aplica.
- Límites: inferior = primer mes con datos, superior = mes actual. Tooltips «Sin datos de este mes» / «Todavía no ocurrió».
- Teclado: flechas, Enter, Esc, PageUp/PageDown. Celdas de 44 px. Tab fuera del popover lo cierra.
- Vacío total: trigger con `aria-disabled` y tooltip «Todavía no hay meses con datos».
- Responsive: escritorio con sidebar 232 px; hamburguesa con drawer por debajo de 640 px.

## Decisiones abiertas para Gabriel
a. El límite del picker no depende del rango de gráficos; el rango se extiende para incluir el mes elegido (el mockup muestra el aviso «Rango ampliado…»). Alternativa de ux-advisor (2ª revisión): eliminar «Período» y derivar el rango de los 12 meses previos al mes elegido, o mover Período al `ChartFrame`. Recomienda derivarlo.
b. Tope superior = mes actual (sin meses futuros). Recomendado.
c. Límite inferior: hoy el backend no expone el primer mes con datos. Opciones: endpoint aditivo (recomendado) o mínimo fijo en el front.
d. Atajos «Este mes» y «Mes anterior» (mes anterior al actual, no al seleccionado). Recomendado mantenerlos.
e. Reuso: ubicar `MonthPicker` en `components/` para otras pantallas de billing. Recomendado.

## Revisión ux-advisor
1ª revisión (previa, incorporada): diseño base del picker, límites, teclado, estado vacío, celdas de 44 px.
2ª revisión (mockup terminado):
- Incorporado: cierre del popover al salir con Tab; estado vacío con `aria-disabled` en el botón (sin wrapper); motivo del mes deshabilitado dentro del `aria-label`; atajos del pie a h-10; botón de año con borde para que se vea clickeable; declarar `MonthPicker` como componente nuevo.
- Descartado, con motivo: eliminar «Período» (alto): contradice la decisión (a) ya fijada con Gabriel; queda como alternativa en la decisión abierta (a). Mes repetido en trigger, subtítulo y rótulo (medio): el subtítulo con el mes fue pedido explícitamente y el rótulo es el `aria-label` de la sección ya implementada; el chip ya existe y se mantiene. `listbox/option` en la grilla (medio): se mantienen botones con `aria-pressed` y `aria-label` completo, patrón más simple y consistente con el resto del proyecto; revisar en la spec si se prefiere calendar ARIA.
- Pendiente de implementación: nombrar el mes en «Mes anterior» (hoy va en el `aria-label`) y usar `TrendBarChart` en vez de las barras de ejemplo.

## Código fuente
```html
<meta charset="utf-8">
<title>Selector de mes Financiero</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@600;700;800&family=Manrope:wght@400;500;600;700;800&display=swap">
<style>
/* Layout: shell con sidebar 232px (drawer en mobile) + PageContainer con cabecera y toolbar; panel de demo fuera del shell. Tokens copiados de frontend/src/theme/tokens.css */
:root {
  --bg1: oklch(88% 0.02 240); --bg2: oklch(83% 0.035 255); --bg3: oklch(85% 0.035 200);
  --surface: oklch(96% 0.006 240 / 0.7); --border: oklch(80% 0.02 240 / 0.65);
  --ink: oklch(22% 0.035 260); --ink-soft: oklch(40% 0.03 260); --ink-faint: oklch(55% 0.025 260);
  --accent: oklch(46% 0.16 225); --accent-2: oklch(48% 0.15 292); --accent-soft: oklch(87% 0.05 225);
  --success: oklch(58% 0.13 155); --success-bg: oklch(88% 0.06 155); --success-ink: oklch(36% 0.09 155);
  --warning: oklch(66% 0.15 78); --warning-bg: oklch(89% 0.07 78); --warning-ink: oklch(40% 0.1 78);
  --danger: oklch(56% 0.17 25); --danger-bg: oklch(88% 0.07 25);
  --neutral-bg: oklch(87% 0.014 260); --neutral-ink: oklch(40% 0.01 260);
  --dialog-bg: oklch(97% 0.004 245); --shimmer-hi: oklch(99% 0.01 240 / 0.9);
  --on-accent: #fff;
  --font-h: 'Sora', system-ui, sans-serif; --font-b: 'Manrope', system-ui, sans-serif;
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
    --shimmer-hi: oklch(50% 0.02 260 / 0.9); --dialog-bg: oklch(24% 0.022 260);
    --on-accent: oklch(16% 0.03 260); color-scheme: dark;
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
  --shimmer-hi: oklch(50% 0.02 260 / 0.9); --dialog-bg: oklch(24% 0.022 260);
  --on-accent: oklch(16% 0.03 260); color-scheme: dark;
}
* { box-sizing: border-box; }
body { margin: 0; background: var(--bg1); color: var(--ink); font-family: var(--font-b); font-size: 14px; padding-inline: 16px; padding-block: 16px 40px; }
button, select { font-family: inherit; color: inherit; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
.stage { max-width: 1440px; margin: 0 auto; display: flex; flex-direction: column; gap: 16px; }

.demo { display: flex; flex-wrap: wrap; align-items: center; gap: 6px 14px; padding: 6px 10px; border: 1px dashed var(--border); border-radius: 12px; background: var(--surface); font-size: 11.5px; color: var(--ink-soft); }
.demo b { font-family: var(--font-h); font-size: 11px; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.demo label { display: inline-flex; align-items: center; gap: 6px; }
.demo select { height: 26px; border-radius: 8px; border: 1px solid var(--border); background: var(--dialog-bg); padding: 0 6px; font-size: 11.5px; }
.demo .btn.sm { height: 26px; font-size: 11.5px; padding: 0 8px; }
.seg { display: inline-flex; padding: 3px; border-radius: 12px; border: 1px solid var(--border); background: var(--neutral-bg); position: relative; }
.seg { padding: 2px; border-radius: 9px; } .seg button { position: relative; z-index: 1; border: 0; background: transparent; padding: 3px 9px; border-radius: 7px; font-size: 11.5px; font-weight: 700; color: var(--ink-soft); cursor: pointer; }
.seg button[aria-pressed='true'] { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); }

/* overflow visible: los popovers se abren sobre el contenido sin recortarse; el fondo mesh va en .bg que sí recorta */
.app { position: relative; display: flex; align-items: flex-start; border-radius: 22px; border: 1px solid var(--border); background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); }
.bg { position: absolute; inset: 0; border-radius: 22px; overflow: hidden; pointer-events: none; }
.bg::before, .bg::after { content: ''; position: absolute; width: 520px; height: 520px; border-radius: 50%; filter: blur(50px); opacity: .28; pointer-events: none; }
.bg::before { top: -160px; right: -120px; background: radial-gradient(circle, var(--accent-2), transparent 70%); }
.bg::after { bottom: -200px; left: -100px; background: radial-gradient(circle, var(--accent), transparent 70%); }
.glass { border-radius: 14px; border: 1px solid var(--border); background: var(--surface); backdrop-filter: blur(20px) saturate(1.5); box-shadow: 0 1px 2px oklch(30% 0.03 260 / .04), 0 24px 60px -20px oklch(30% 0.08 260 / .28); }

.sidebar { position: sticky; top: 16px; z-index: 2; width: 232px; flex-shrink: 0; margin: 16px 0 16px 16px; min-height: 560px; padding: 22px 12px; display: flex; flex-direction: column; border-radius: 22px; border: 1px solid var(--border); background: var(--dialog-bg); }
.brand { display: flex; align-items: center; gap: 10px; padding: 0 8px 22px; font-family: var(--font-h); font-weight: 700; font-size: 15px; }
.logo { width: 34px; height: 34px; border-radius: 11px; display: grid; place-items: center; color: var(--on-accent); font-weight: 800; font-size: 15px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); }
.nav { position: relative; display: flex; flex-direction: column; gap: 4px; flex: 1; }
.thumb { position: absolute; left: 0; right: 0; height: 42px; border-radius: 10px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); box-shadow: 0 6px 16px -6px color-mix(in oklch, var(--accent) 55%, transparent); transition: transform .3s cubic-bezier(.22,1,.36,1); }
.nav a { position: relative; z-index: 1; display: flex; align-items: center; gap: 12px; height: 42px; padding: 0 14px; border-radius: 10px; font-weight: 700; color: var(--ink-soft); text-decoration: none; }
.nav a.on { color: var(--on-accent); font-weight: 800; }
.nav svg, .ico { width: 18px; height: 18px; flex-shrink: 0; fill: none; stroke: currentColor; stroke-width: 1.9; stroke-linecap: round; stroke-linejoin: round; }
.logout { display: flex; align-items: center; gap: 12px; height: 42px; padding: 0 14px; border: 0; background: none; border-radius: 10px; font-weight: 700; color: var(--ink-soft); cursor: pointer; }
.topbar { display: none; }
.scrim { display: none; }

.main { position: relative; z-index: 1; flex: 1; min-width: 0; padding: 28px 32px 40px; display: flex; flex-direction: column; gap: 28px; }
.head { display: flex; flex-wrap: wrap; align-items: flex-start; justify-content: space-between; gap: 14px; }
.head h1 { margin: 0; font-family: var(--font-h); font-size: 28px; font-weight: 800; letter-spacing: -.02em; }
.head p { margin: 4px 0 0; color: var(--ink-soft); font-size: 14px; min-height: 20px; }
.toolbar { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
.pw { position: relative; }

.btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; height: 40px; padding: 0 14px; border-radius: 12px; border: 1.5px solid var(--border); background: var(--dialog-bg); font-weight: 700; font-size: 13.5px; cursor: pointer; transition: border-color .18s, background .18s; white-space: nowrap; }
.btn:hover:not(:disabled) { border-color: var(--accent); background: var(--accent-soft); }
.btn:disabled, .btn[aria-disabled='true'] { opacity: .55; cursor: not-allowed; }
.btn[aria-disabled='true']:hover { border-color: var(--border); background: var(--dialog-bg); }
.btn.ghost { border-color: transparent; background: transparent; }
.btn.ghost:hover:not(:disabled) { background: var(--accent-soft); border-color: transparent; }
.btn.sm { height: 32px; padding: 0 10px; font-size: 12.5px; border-radius: 10px; }
.btn.month { min-width: 188px; justify-content: flex-start; font-weight: 700; }
.btn.month .chev { margin-left: auto; opacity: .6; }
.cnt { border-radius: 99px; background: var(--accent); color: var(--on-accent); font-size: 11px; font-weight: 800; line-height: 18px; padding: 0 6px; }

.pop { position: absolute; z-index: 20; top: calc(100% + 8px); background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 16px; box-shadow: 0 24px 60px -16px oklch(30% 0.08 260 / .45); padding: 12px; }
.pop[hidden], .pop.fp[hidden] { display: none; }
.pop.mp { left: 0; width: min(18rem, calc(100vw - 2rem)); }
.pop.fp { right: 0; width: min(18rem, calc(100vw - 2rem)); padding: 16px; display: flex; flex-direction: column; gap: 16px; }
.mp-head { display: flex; align-items: center; justify-content: space-between; gap: 4px; margin-bottom: 8px; }
.iconbtn { width: 44px; height: 40px; display: grid; place-items: center; border: 0; background: transparent; border-radius: 10px; cursor: pointer; color: var(--ink-soft); }
.iconbtn:hover:not(:disabled) { background: var(--accent-soft); color: var(--ink); }
.iconbtn:disabled { opacity: .35; cursor: not-allowed; }
.yearbtn { height: 40px; padding: 0 12px; border: 1.5px solid var(--border); background: transparent; border-radius: 10px; font-family: var(--font-h); font-weight: 700; font-size: 16px; cursor: pointer; display: inline-flex; align-items: center; gap: 6px; }
.yearbtn:hover { background: var(--accent-soft); }
.yearlabel { font-family: var(--font-h); font-weight: 700; font-size: 15px; font-variant-numeric: tabular-nums; }
.grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 6px; }
.cell { position: relative; height: 44px; border: 1.5px solid transparent; border-radius: 12px; background: transparent; font-weight: 700; font-size: 14px; cursor: pointer; text-transform: lowercase; font-variant-numeric: tabular-nums; }
.cell:hover:not([aria-disabled='true']):not(.sel) { background: var(--accent-soft); }
.cell.cur { border-color: var(--accent); }
.cell.cur::after { content: ''; position: absolute; bottom: 5px; left: 50%; width: 5px; height: 5px; margin-left: -2.5px; border-radius: 50%; background: var(--accent); }
.cell.sel { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); border-color: transparent; }
.cell.sel.cur::after { background: var(--on-accent); }
.cell[aria-disabled='true'] { color: var(--ink-faint); opacity: .5; cursor: not-allowed; }
.mp-foot .btn { flex: 1; padding: 0 8px; } .mp-foot { display: flex; justify-content: space-between; gap: 6px; margin-top: 10px; padding-top: 10px; border-top: 1px solid var(--border); }
.tip { position: fixed; z-index: 60; pointer-events: none; padding: 6px 10px; border-radius: 8px; background: var(--ink); color: var(--bg1); font-size: 12px; font-weight: 600; max-width: 240px; }
.tip[hidden] { display: none; }

.lbl { font-size: 11px; font-weight: 800; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-faint); }
.field { display: flex; flex-direction: column; gap: 6px; min-width: 0; }
.field select { height: 40px; width: 100%; border-radius: 12px; border: 1.5px solid var(--border); background: var(--dialog-bg); padding: 0 10px; font-size: 13.5px; font-weight: 600; }
.lblrow { display: flex; align-items: center; gap: 6px; }
.info { border: 0; background: none; padding: 0; color: var(--ink-faint); cursor: help; display: grid; }
.ghostlink { align-self: flex-start; }

.chip { display: inline-flex; align-items: center; align-self: flex-start; max-width: 100%; border-radius: 99px; border: 1px solid var(--border); background: var(--surface); padding-left: 14px; font-size: 13.5px; }
.chip span { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.chip button { width: 44px; height: 32px; margin-block: -6px; display: grid; place-items: center; border: 0; background: none; color: var(--ink-soft); cursor: pointer; }

.section { display: flex; flex-direction: column; gap: 10px; min-width: 0; }
.kgrid { display: grid; gap: 16px; grid-template-columns: repeat(auto-fit, minmax(14rem, 1fr)); }
.stat { border-radius: 14px; border: 1px solid var(--border); background: var(--surface); backdrop-filter: blur(20px) saturate(1.5); padding: 18px 20px; display: flex; flex-direction: column; gap: 6px; min-width: 0; transition: transform .22s cubic-bezier(.22,1,.36,1), box-shadow .22s; animation: rise .45s cubic-bezier(.22,1,.36,1) both; }
.stat:nth-child(2) { animation-delay: .06s; } .stat:nth-child(3) { animation-delay: .12s; }
.stat:hover { transform: translateY(-3px); box-shadow: 0 18px 30px -14px color-mix(in oklch, var(--accent) 35%, transparent); }
.stat .v { font-family: var(--font-h); font-weight: 700; font-size: 30px; letter-spacing: -.02em; font-variant-numeric: tabular-nums; }
.stat .v.danger { color: var(--danger); } .stat .v.ok { color: var(--success-ink); }
.delta { display: flex; align-items: center; gap: 4px; font-size: 12px; font-weight: 800; font-variant-numeric: tabular-nums; }
.delta.good { color: var(--success-ink); } .delta.bad { color: var(--warning-ink); } .delta small { font-weight: 500; color: var(--ink-soft); font-size: 12px; margin-left: 4px; }
.pill { display: inline-flex; align-items: center; gap: 4px; align-self: flex-start; border-radius: 99px; padding: 2px 10px; font-size: 11px; font-weight: 800; }
.pill.success { background: var(--success-bg); color: var(--success-ink); } .pill.warning { background: var(--warning-bg); color: var(--warning-ink); }
@keyframes rise { from { opacity: 0; transform: translateY(8px); } to { opacity: 1; transform: none; } }

.tabs { display: inline-flex; padding: 4px; border-radius: 14px; border: 1px solid var(--border); background: var(--surface); position: relative; }
.tabs button { position: relative; z-index: 1; border: 0; background: transparent; padding: 8px 14px; border-radius: 10px; font-weight: 700; font-size: 13.5px; color: var(--ink-soft); cursor: pointer; }
.tabs button[aria-selected='true'] { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); }
.panel { padding: 16px 18px 14px; display: flex; flex-direction: column; gap: 12px; }
.panel h3 { margin: 0; font-family: var(--font-h); font-size: 14.5px; font-weight: 600; }
.bars { display: flex; align-items: flex-end; gap: 4px; height: 150px; border-bottom: 1px solid var(--border); }
.bars i { flex: 1; min-width: 4px; border-radius: 4px 4px 0 0; background: var(--neutral-bg); transition: height .3s; }
.bars i.on { background: linear-gradient(180deg, var(--accent), var(--accent-2)); }
.axis { display: flex; justify-content: space-between; font-size: 11.5px; color: var(--ink-soft); }
.note { display: flex; align-items: center; gap: 8px; font-size: 12.5px; color: var(--warning-ink); background: var(--warning-bg); border-radius: 10px; padding: 6px 10px; align-self: flex-start; }
.empty { display: flex; flex-direction: column; align-items: center; gap: 6px; padding: 36px 16px; text-align: center; }
.empty strong { font-family: var(--font-h); font-size: 15px; } .empty span { color: var(--ink-soft); }

.notes { font-size: 12px; padding: 12px 16px; display: grid; gap: 8px 28px; grid-template-columns: repeat(auto-fit, minmax(18rem, 1fr)); }
.notes h2 { grid-column: 1 / -1; margin: 0; font-family: var(--font-h); font-size: 12px; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-faint); }
.notes p { margin: 0; color: var(--ink-soft); line-height: 1.5; }
.notes b { color: var(--ink); }
.sr { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }

@media (max-width: 640px) {
  .app { flex-direction: column; align-items: stretch; border-radius: 18px; }
  .sidebar { position: fixed; z-index: 50; inset: 0 auto 0 0; margin: 0; min-height: 0; width: min(280px, 82vw); border-radius: 0 22px 22px 0; transform: translateX(-105%); transition: transform .3s cubic-bezier(.22,1,.36,1); }
  .app.drawer .sidebar { transform: none; }
  .app.drawer .scrim { display: block; position: fixed; inset: 0; z-index: 40; background: oklch(20% 0.03 260 / .45); }
  .topbar { display: flex; align-items: center; gap: 10px; padding: 12px 16px 0; position: relative; z-index: 1; font-family: var(--font-h); font-weight: 700; }
  .main { padding: 16px 16px 32px; gap: 22px; }
  .head h1 { font-size: 24px; } .toolbar { width: 100%; } .toolbar .pw:first-child { flex: 1; min-width: 0; } .btn.month { width: 100%; min-width: 0; }
  .btn .hide-sm { display: none; }
}
@media (prefers-reduced-motion: reduce) { *, *::before, *::after { animation: none !important; transition: none !important; } }
</style>

<div class="stage">
  <div class="demo" role="group" aria-label="Controles del mockup">
    <b>Demo</b>
    <span class="seg" role="group" aria-label="Estado del tablero">
      <button type="button" id="st-data" aria-pressed="true">Con datos</button>
      <button type="button" id="st-empty" aria-pressed="false">Sin meses con datos</button>
    </span>
    <label for="hist">Datos desde
      <select id="hist"><option value="2024-2">marzo 2024</option><option value="2019-8">septiembre 2019</option><option value="2012-0">enero 2012</option></select>
    </label>
    <button type="button" class="btn sm" id="theme">Cambiar tema</button>
  </div>

  <div class="app" id="app">
    <div class="bg" aria-hidden="true"></div>
    <div class="scrim" id="scrim"></div>
    <aside class="sidebar" id="sidebar" aria-label="Navegación">
      <div class="brand"><div class="logo">AB</div>Agustina Bermejo</div>
      <nav class="nav" id="nav">
        <div class="thumb" id="thumb" style="transform: translateY(138px)"></div>
        <a href="#inicio"><svg viewBox="0 0 24 24"><path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/></svg>Inicio</a>
        <a href="#alumnos"><svg viewBox="0 0 24 24"><path d="M17 21v-2a4 4 0 0 0-4-4H7a4 4 0 0 0-4 4v2"/><circle cx="10" cy="7" r="4"/></svg>Alumnos</a>
        <a href="#facturacion"><svg viewBox="0 0 24 24"><rect x="2.5" y="5.5" width="19" height="13" rx="2.5"/><path d="M2.5 10h19"/></svg>Facturación</a>
        <a href="#financiero" class="on" aria-current="page"><svg viewBox="0 0 24 24"><path d="M4 20V10M10 20V4M16 20v-8M22 20H2"/></svg>Financiero</a>
        <a href="#personal"><svg viewBox="0 0 24 24"><circle cx="9" cy="8" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0"/><path d="M17 5a3.5 3.5 0 0 1 0 7M21.5 20a6.5 6.5 0 0 0-4-6"/></svg>Personal</a>
        <a href="#gestion"><svg viewBox="0 0 24 24"><path d="M3 9l9-5 9 5-9 5-9-5z"/><path d="M7 11.5V16c0 1.5 2.2 3 5 3s5-1.5 5-3v-4.5"/></svg>Gestión académica</a>
        <a href="#oferta"><svg viewBox="0 0 24 24"><rect x="3.5" y="4.5" width="17" height="16" rx="2.5"/><path d="M3.5 9.5h17M8 3v3M16 3v3"/></svg>Oferta académica</a>
      </nav>
      <button type="button" class="logout"><svg class="ico" viewBox="0 0 24 24"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9"/></svg>Cerrar sesión</button>
    </aside>

    <div class="topbar"><button type="button" class="iconbtn" id="burger" aria-label="Abrir menú"><svg class="ico" viewBox="0 0 24 24"><path d="M4 6h16M4 12h16M4 18h16"/></svg></button>Agustina Bermejo</div>

    <main class="main">
      <header class="head">
        <div>
          <h1>Financiero</h1>
          <p id="subtitle"></p>
        </div>
        <div class="toolbar">
          <div class="pw" id="mpw">
                          <button type="button" class="btn month" id="mtrig" aria-haspopup="dialog" aria-expanded="false" aria-controls="mpop">
                <svg class="ico" viewBox="0 0 24 24"><rect x="3.5" y="4.5" width="17" height="16" rx="2.5"/><path d="M3.5 9.5h17M8 3v3M16 3v3"/></svg>
                <span id="mtext">octubre 2026</span>
                <svg class="ico chev" viewBox="0 0 24 24"><path d="M6 9l6 6 6-6"/></svg>
              </button>
            <div class="pop mp" id="mpop" role="dialog" aria-label="Elegir mes" hidden></div>
          </div>
          <div class="pw">
            <button type="button" class="btn" id="ftrig" aria-haspopup="dialog" aria-expanded="false" aria-controls="fpop">
              <svg class="ico" viewBox="0 0 24 24"><path d="M4 6h10M18 6h2M4 12h4M12 12h8M4 18h12M20 18h0"/><circle cx="16" cy="6" r="2"/><circle cx="10" cy="12" r="2"/><circle cx="18" cy="18" r="2"/></svg>
              <span class="hide-sm">Filtros</span><span class="cnt" id="fcnt"></span>
            </button>
            <div class="pop fp" id="fpop" role="dialog" aria-label="Filtros" hidden>
              <div class="field"><label class="lbl" for="f-range">Período</label>
                <select id="f-range"><option>Últimos 6 meses</option><option selected>Últimos 12 meses</option><option>Últimos 24 meses</option><option>Año en curso</option></select></div>
              <div class="field"><label class="lbl" for="f-type">Tipo de factura</label>
                <select id="f-type"><option>Todos los tipos</option><option>Cuota</option><option>Matrícula</option><option>Recargo</option></select></div>
              <div class="field"><div class="lblrow"><label class="lbl" for="f-offer">Oferta</label>
                <button type="button" class="info" data-tip="Limita los números a una carrera o a un curso." aria-label="Qué limita la oferta"><svg class="ico" style="width:14px;height:14px" viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h0"/></svg></button></div>
                <select id="f-offer">
                  <option value="">Todas las ofertas</option>
                  <optgroup label="Carreras"><option>Tecnicatura en Enfermería</option><option>Profesorado de Inglés</option></optgroup>
                  <optgroup label="Cursos"><option>Curso de Primeros Auxilios</option></optgroup>
                </select></div>
              <button type="button" class="btn ghost sm ghostlink" id="fclear" hidden>Quitar filtros</button>
            </div>
          </div>
        </div>
      </header>

      <div id="chipslot"></div>

      <div id="body"></div>
    </main>
  </div>

  <section class="glass notes" aria-label="Notas de diseño">
    <h2>Notas</h2>
    <p><b>Trigger:</b> botón outline h-10 con ícono de calendario y mes largo. Reemplaza el select de mes; el resto de la cabecera no cambia.</p>
    <p><b>Popover (w-72):</b> flechas ‹ › cambian de año; tocar el año abre 12 años paginables. Elegir cierra y aplica, sin botón Aplicar.</p>
    <p><b>Teclado:</b> flechas mueven el foco (arriba/abajo saltan una fila), Enter selecciona, Esc cierra, PageUp/PageDown cambian de año.</p>
    <p><b>Límites:</b> inferior = primer mes con datos; superior = mes actual. Los meses fuera de rango quedan deshabilitados con tooltip. Probalo con el panel de arriba.</p>
  </section>
</div>

<div class="tip" id="tip" role="tooltip" hidden></div>
<div class="sr" id="live" aria-live="polite"></div>

<script>
(function () {
  var MONTHS = ['ene','feb','mar','abr','may','jun','jul','ago','sep','oct','nov','dic'];
  var LONG = ['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'];
  var NOW = 2026 * 12 + 9;
  var st = { sel: NOW, min: 2024 * 12 + 2, empty: false, open: false, view: 'months', vy: 2026, yEnd: 2026, focus: 9, wantFocus: false, scope: 'Tecnicatura en Enfermería', tab: 0, rangeSel: 'Últimos 12 meses' };
  var $ = function (id) { return document.getElementById(id); };
  var mpop = $('mpop'), mtrig = $('mtrig'), fpop = $('fpop'), ftrig = $('ftrig'), tip = $('tip');
  var minY = function () { return Math.floor(st.min / 12); }, maxY = 2026;
  var longName = function (i) { return LONG[i % 12] + ' ' + Math.floor(i / 12); };
  var ICON = {
    l: '<svg class="ico" viewBox="0 0 24 24"><path d="M15 6l-6 6 6 6"/></svg>',
    r: '<svg class="ico" viewBox="0 0 24 24"><path d="M9 6l6 6-6 6"/></svg>',
    d: '<svg class="ico" style="width:14px;height:14px" viewBox="0 0 24 24"><path d="M6 9l6 6 6-6"/></svg>'
  };

  function monthTip(i) { return i > NOW ? 'Todavía no ocurrió' : 'Sin datos de este mes'; }
  function yearTip(y) { return y > maxY ? 'Todavía no ocurrió' : 'Sin datos de este año'; }
  function monthOk(i) { return i >= st.min && i <= NOW; }
  function yearOk(y) { return y >= minY() && y <= maxY; }

  function renderPicker() {
    var h = '', i, y, start;
    if (st.view === 'months') {
      h += '<div class="mp-head"><button type="button" class="iconbtn" data-a="py" aria-label="Año anterior"' + (st.vy <= minY() ? ' disabled' : '') + '>' + ICON.l + '</button>' +
        '<button type="button" class="yearbtn" data-a="years" aria-label="' + st.vy + ', elegir año" aria-expanded="false">' + st.vy + ICON.d + '</button>' +
        '<button type="button" class="iconbtn" data-a="ny" aria-label="Año siguiente"' + (st.vy >= maxY ? ' disabled' : '') + '>' + ICON.r + '</button></div><div class="grid" role="group" aria-label="Meses de ' + st.vy + '">';
      for (i = 0; i < 12; i++) {
        var idx = st.vy * 12 + i, ok = monthOk(idx), cls = 'cell' + (idx === st.sel ? ' sel' : '') + (idx === NOW ? ' cur' : '');
        h += '<button type="button" class="' + cls + '" data-m="' + i + '" tabindex="' + (i === st.focus ? 0 : -1) + '"' +
          (ok ? '' : ' aria-disabled="true" data-tip="' + monthTip(idx) + '"') + (idx === st.sel ? ' aria-pressed="true"' : '') + (idx === NOW ? ' aria-current="date"' : '') +
          ' aria-label="' + longName(idx) + (idx === NOW ? ', mes actual' : '') + (ok ? '' : ', ' + monthTip(idx).toLowerCase()) + '">' + MONTHS[i] + '</button>';
      }
      h += '</div><div class="mp-foot"><button type="button" class="btn ghost" data-a="now">Este mes</button><button type="button" class="btn ghost" data-a="prev" aria-label="Mes anterior, '+longName(NOW - 1)+'"' + (monthOk(NOW - 1) ? '' : ' disabled') + '>Mes anterior</button></div>';
    } else {
      start = st.yEnd - 11;
      h += '<div class="mp-head"><button type="button" class="iconbtn" data-a="pp" aria-label="Años anteriores"' + (start <= minY() ? ' disabled' : '') + '>' + ICON.l + '</button>' +
        '<span class="yearlabel" aria-live="polite">' + start + ' – ' + st.yEnd + '</span>' +
        '<button type="button" class="iconbtn" data-a="np" aria-label="Años siguientes"' + (st.yEnd >= maxY ? ' disabled' : '') + '>' + ICON.r + '</button></div><div class="grid" role="group" aria-label="Años">';
      for (i = 0; i < 12; i++) {
        y = start + i;
        var yok = yearOk(y), ycls = 'cell' + (y === Math.floor(st.sel / 12) ? ' sel' : '') + (y === maxY ? ' cur' : '');
        h += '<button type="button" class="' + ycls + '" data-y="' + y + '" tabindex="' + (y === st.vy ? 0 : -1) + '"' + (yok ? '' : ' aria-disabled="true" data-tip="' + yearTip(y) + '"') + '>' + y + '</button>';
      }
      h += '</div><div class="mp-foot"><button type="button" class="btn ghost sm" data-a="back">Volver a los meses</button></div>';
    }
    mpop.innerHTML = h;
    if (st.wantFocus) { var f = mpop.querySelector('.cell[tabindex="0"]'); if (f) f.focus(); st.wantFocus = false; }
  }

  function openPicker(focus) {
    closeFilters();
    st.view = 'months'; st.vy = Math.floor(st.sel / 12); st.focus = st.sel % 12; st.wantFocus = !!focus; st.open = true;
    mpop.hidden = false; mtrig.setAttribute('aria-expanded', 'true'); renderPicker();
  }
  function closePicker(back) {
    if (!st.open) return;
    st.open = false; mpop.hidden = true; mtrig.setAttribute('aria-expanded', 'false'); hideTip();
    if (back) mtrig.focus();
  }
  function closeFilters() { fpop.hidden = true; ftrig.setAttribute('aria-expanded', 'false'); }
  function choose(idx) {
    if (!monthOk(idx)) return;
    st.sel = idx; closePicker(true); renderAll();
    $('live').textContent = 'Mes seleccionado: ' + longName(idx);
  }
  function setYear(y, keepIdx) {
    if (!yearOk(y)) return;
    st.vy = y; if (keepIdx != null) st.focus = keepIdx; st.wantFocus = true; renderPicker();
  }
  function openYears() {
    st.view = 'years'; st.yEnd = maxY - 12 * Math.floor((maxY - st.vy) / 12); st.wantFocus = true; renderPicker();
  }

  mtrig.addEventListener('click', function () { if (mtrig.getAttribute('aria-disabled') === 'true') return; st.open ? closePicker(false) : openPicker(false); });
  mtrig.addEventListener('keydown', function (e) { if (e.key === 'ArrowDown' && !st.open && mtrig.getAttribute('aria-disabled') !== 'true') { e.preventDefault(); openPicker(true); } });
  mpop.addEventListener('click', function (e) {
    var b = e.target.closest('button'); if (!b) return;
    var a = b.dataset.a;
    if (b.dataset.m != null) { if (b.getAttribute('aria-disabled') === 'true') return; choose(st.vy * 12 + +b.dataset.m); return; }
    if (b.dataset.y != null) { if (b.getAttribute('aria-disabled') === 'true') return; st.vy = +b.dataset.y; st.view = 'months'; st.focus = Math.min(Math.max(st.sel % 12, 0), 11); st.wantFocus = true; renderPicker(); return; }
    if (a === 'py') setYear(st.vy - 1, st.focus);
    else if (a === 'ny') setYear(st.vy + 1, st.focus);
    else if (a === 'years') openYears();
    else if (a === 'back') { st.view = 'months'; st.wantFocus = true; renderPicker(); }
    else if (a === 'pp') { st.yEnd -= 12; st.vy = Math.max(st.yEnd - 11, minY()); st.vy = Math.min(st.vy, st.yEnd); st.wantFocus = true; renderPicker(); }
    else if (a === 'np') { st.yEnd = Math.min(st.yEnd + 12, maxY); st.vy = Math.max(st.yEnd - 11, minY()); st.wantFocus = true; renderPicker(); }
    else if (a === 'now') choose(NOW);
    else if (a === 'prev') choose(NOW - 1);
  });
  mpop.addEventListener('keydown', function (e) {
    var k = e.key, c = e.target.closest('.cell');
    if (k === 'Escape') { e.preventDefault(); e.stopPropagation(); closePicker(true); return; }
    if (st.view === 'months') {
      if (k === 'PageUp') { e.preventDefault(); setYear(st.vy - 1, st.focus); return; }
      if (k === 'PageDown') { e.preventDefault(); setYear(st.vy + 1, st.focus); return; }
    } else if (k === 'PageUp' || k === 'PageDown') {
      e.preventDefault(); mpop.querySelector('[data-a="' + (k === 'PageUp' ? 'pp' : 'np') + '"]').click(); return;
    }
    if (!c) return;
    var d = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -3, ArrowDown: 3 }[k];
    if (d == null) { if ((k === 'Enter' || k === ' ') && c.getAttribute('aria-disabled') === 'true') e.preventDefault(); return; }
    e.preventDefault();
    if (st.view === 'months') {
      var n = st.focus + d;
      if (n < 0) { if (yearOk(st.vy - 1)) { st.vy--; n += 12; } else return; }
      else if (n > 11) { if (yearOk(st.vy + 1)) { st.vy++; n -= 12; } else return; }
      st.focus = n;
    } else {
      var s = st.yEnd - 11, ny = st.vy + d;
      if (ny < s || ny > st.yEnd) return;
      st.vy = ny;
    }
    st.wantFocus = true; renderPicker();
  });
  $('mpw').addEventListener('focusout', function (e) { if (st.open && e.relatedTarget && !$('mpw').contains(e.relatedTarget)) closePicker(false); });
  document.addEventListener('click', function (e) {
    if (st.open && e.composedPath().indexOf($('mpw')) < 0) closePicker(false);
    if (!fpop.hidden && !e.target.closest('#fpop') && !e.target.closest('#ftrig')) closeFilters();
  });
  document.addEventListener('keydown', function (e) {
    if (e.key === 'Escape') { if (!fpop.hidden) { closeFilters(); ftrig.focus(); } $('app').classList.remove('drawer'); }
  });

  function showTip(el) {
    var t = el.getAttribute('data-tip'); if (!t) return;
    tip.textContent = t; tip.hidden = false;
    var r = el.getBoundingClientRect(), w = tip.offsetWidth;
    tip.style.left = Math.max(8, Math.min(innerWidth - w - 8, r.left + r.width / 2 - w / 2)) + 'px';
    tip.style.top = Math.max(8, r.top - tip.offsetHeight - 8) + 'px';
  }
  function hideTip() { tip.hidden = true; }
  document.addEventListener('mouseover', function (e) { var el = e.target.closest('[data-tip]'); el ? showTip(el) : hideTip(); });
  document.addEventListener('focusin', function (e) { var el = e.target.closest && e.target.closest('[data-tip]'); el ? showTip(el) : hideTip(); });
  document.addEventListener('focusout', hideTip);
  window.addEventListener('scroll', hideTip, true);

  ftrig.addEventListener('click', function () {
    var open = fpop.hidden; closePicker(false);
    fpop.hidden = !open; ftrig.setAttribute('aria-expanded', String(open));
  });
  ['f-range', 'f-type', 'f-offer'].forEach(function (id) {
    $(id).addEventListener('change', function () { if (id === 'f-offer') st.scope = $(id).value; st.rangeSel = $('f-range').value; renderAll(); });
  });
  $('f-offer').value = st.scope;
  $('fclear').addEventListener('click', function () { $('f-range').value = 'Últimos 12 meses'; $('f-type').value = 'Todos los tipos'; $('f-offer').value = ''; st.scope = ''; renderAll(); });

  function activeFilters() { return ($('f-range').value !== 'Últimos 12 meses' ? 1 : 0) + ($('f-type').value !== 'Todos los tipos' ? 1 : 0) + (st.scope ? 1 : 0); }

  var scale = function () { return st.scope ? (st.scope.indexOf('Curso') === 0 ? 0.3 : 0.45) : 1; };
  function mval(i, tab) {
    if (tab === 0) return Math.min(98, 74 + ((i * 7) % 17));
    if (tab === 1) return Math.round((380 + ((i * 37) % 110)) * scale());
    return Math.round((10 + ((i * 5) % 19)) * Math.max(scale(), .4));
  }
  var UNIT = ['%', '', ''];
  function delta(i, tab, betterUp) {
    if (i <= st.min) return '<span class="delta"><small style="margin:0">Sin dato previo</small></span>';
    var d = mval(i, tab) - mval(i - 1, tab), up = d > 0, good = betterUp ? up : !up;
    if (d === 0) return '<span class="delta"><small style="margin:0">Igual vs ' + MONTHS[(i - 1) % 12] + '</small></span>';
    return '<span class="delta ' + (good ? 'good' : 'bad') + '">' + (up ? '↗' : '↘') + ' ' + (up ? '+' : '−') + Math.abs(d) + (tab === 0 ? ' pts' : tab === 1 ? ' facturas' : ' notas') + '<small>vs ' + MONTHS[(i - 1) % 12] + '</small></span>';
  }
  var money = function (n) { return '$' + Math.round(n).toLocaleString('es-AR'); };

  function renderAll() {
    var scopeTxt = st.scope ? ((st.scope.indexOf('Curso') === 0 ? 'Curso' : 'Carrera') + ': ' + st.scope) : 'Todas las ofertas';
    var mt = $('mtext');
    if (st.empty) {
      mtrig.setAttribute('aria-disabled', 'true'); mtrig.setAttribute('data-tip', 'Todavía no hay meses con datos'); mt.textContent = 'Sin datos';
      $('subtitle').textContent = scopeTxt;
    } else {
      mtrig.removeAttribute('aria-disabled'); mtrig.removeAttribute('data-tip'); mt.textContent = longName(st.sel);
      $('subtitle').textContent = longName(st.sel) + ' · ' + scopeTxt;
    }
    var n = activeFilters();
    $('fcnt').textContent = n || ''; $('fcnt').hidden = !n;
    ftrig.setAttribute('aria-label', n ? 'Filtros, ' + n + ' activos' : 'Filtros');
    $('fclear').hidden = !n;
    $('chipslot').innerHTML = st.scope ? '<div class="chip"><span>' + scopeTxt + '</span><button type="button" id="chipx" aria-label="Quitar filtro de oferta"><svg class="ico" viewBox="0 0 24 24"><path d="M6 6l12 12M18 6L6 18"/></svg></button></div>' : '';
    var cx = $('chipx'); if (cx) cx.onclick = function () { st.scope = ''; $('f-offer').value = ''; renderAll(); };

    var s = scale(), today = '<section class="section" aria-label="Hoy"><div class="lbl">Hoy · ' + (st.scope ? scopeTxt.toLowerCase().replace(/^(.)/, function (m) { return m; }) : 'todas las ofertas') + '</div><div class="kgrid">' +
      '<div class="stat"><div class="lbl">Deuda total</div><div class="v">' + money(2480000 * s) + '</div></div>' +
      '<div class="stat"><div class="lbl">Alumnos con deuda vencida</div><div class="v danger">' + Math.round(37 * s) + '</div></div>' +
      '<div class="stat"><div class="lbl">Alumnos al día</div><div class="v ok">' + Math.round(412 * s) + '</div></div></div></section>';
    if (st.empty) {
      $('body').innerHTML = '<div class="glass empty"><svg class="ico" style="width:32px;height:32px;color:var(--ink-faint)" viewBox="0 0 24 24"><rect x="3.5" y="4.5" width="17" height="16" rx="2.5"/><path d="M3.5 9.5h17M8 3v3M16 3v3"/></svg><strong>Todavía no hay meses con datos</strong><span>Cuando se emita la primera factura, vas a poder elegir el mes acá.</span></div>' + '<div style="height:28px"></div>' + today;
      return;
    }
    var i = st.sel, kp = '<section class="section" aria-label="' + longName(i) + '"><div class="lbl">' + longName(i) + '</div><div class="kgrid" id="kg">' +
      '<div class="stat"><div class="lbl">Pago a término</div><div class="v">' + mval(i, 0) + '%</div>' + delta(i, 0, true) + (mval(i, 0) >= 80 ? '<span class="pill success">✓ Cumplida</span>' : '<span class="pill warning">✕ Por debajo de la meta</span>') + '</div>' +
      '<div class="stat"><div class="lbl">Facturas emitidas</div><div class="v">' + mval(i, 1) + '</div>' + delta(i, 1, true) + '</div>' +
      '<div class="stat"><div class="lbl">Recargos</div><div class="v">' + mval(i, 2) + '</div>' + delta(i, 2, false) + '</div></div></section>';

    var rs = Math.max(st.min, NOW - 11), extended = false;
    if (st.rangeSel === 'Últimos 6 meses') rs = Math.max(st.min, NOW - 5);
    if (st.rangeSel === 'Últimos 24 meses') rs = Math.max(st.min, NOW - 23);
    if (st.rangeSel === 'Año en curso') rs = Math.max(st.min, 2026 * 12);
    if (i < rs) { rs = i; extended = true; }
    var bars = '', mx = 0, k;
    for (k = rs; k <= NOW; k++) mx = Math.max(mx, mval(k, st.tab));
    for (k = rs; k <= NOW; k++) bars += '<i class="' + (k === i ? 'on' : '') + '" style="height:' + Math.round(mval(k, st.tab) / mx * 100) + '%" title="' + longName(k) + ': ' + mval(k, st.tab) + UNIT[st.tab] + '"></i>';
    var titles = ['Pago a término por mes', 'Facturas emitidas por mes', 'Recargos emitidos por mes'], tabs = ['Cobranza', 'Facturación', 'Mora'];
    var tb = tabs.map(function (t, j) { return '<button type="button" role="tab" data-tab="' + j + '" aria-selected="' + (j === st.tab) + '">' + t + '</button>'; }).join('');
    var panel = '<section class="section"><div class="tabs" role="tablist" aria-label="Paneles">' + tb + '</div><div class="glass panel"><h3>' + titles[st.tab] + '</h3>' +
      (extended ? '<div class="note">Rango ampliado para incluir ' + longName(i) + '</div>' : '') +
      '<div class="bars" role="img" aria-label="' + titles[st.tab] + ', ' + (NOW - rs + 1) + ' meses, resaltado ' + longName(i) + '">' + bars + '</div><div class="axis"><span>' + longName(rs) + '</span><span>' + longName(NOW) + '</span></div></div></section>';
    $('body').innerHTML = '<div style="display:flex;flex-direction:column;gap:28px">' + kp + today + panel + '</div>';
    Array.prototype.forEach.call(document.querySelectorAll('[data-tab]'), function (b) { b.onclick = function () { st.tab = +b.dataset.tab; renderAll(); }; });
  }

  $('st-data').onclick = function () { setEmpty(false); };
  $('st-empty').onclick = function () { setEmpty(true); };
  function setEmpty(v) {
    st.empty = v; closePicker(false);
    $('st-data').setAttribute('aria-pressed', String(!v)); $('st-empty').setAttribute('aria-pressed', String(v)); renderAll();
  }
  $('hist').onchange = function () {
    var p = $('hist').value.split('-'); st.min = +p[0] * 12 + +p[1]; if (st.sel < st.min) st.sel = st.min; closePicker(false); renderAll();
  };
  $('theme').onclick = function () {
    var r = document.documentElement, dark = r.getAttribute('data-theme') === 'dark' || (!r.getAttribute('data-theme') && matchMedia('(prefers-color-scheme: dark)').matches);
    r.setAttribute('data-theme', dark ? 'light' : 'dark');
  };
  $('burger').onclick = function () { $('app').classList.add('drawer'); };
  $('scrim').onclick = function () { $('app').classList.remove('drawer'); };
  renderAll();
})();
</script>

```
