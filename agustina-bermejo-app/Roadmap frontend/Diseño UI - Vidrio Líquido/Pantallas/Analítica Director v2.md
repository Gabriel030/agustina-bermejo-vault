---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Analítica
rol: Director
archivo original: Analítica Director v2.html
artifact: https://claude.ai/artifact/SQPvo6R8nzpSGE1Zwhx7sK
diseño: Dirección B
estado: mockup aprobado
fecha: 2026-11-18
---

# Analítica Director v2

Mockup aprobado de la pantalla de analítica del Director.

Enlace al mockup: https://claude.ai/artifact/SQPvo6R8nzpSGE1Zwhx7sK

## HTML del mockup

```html
<!doctype html><html><head><meta charset=utf8><meta name=viewport content="width=device-width,initial-scale=1,viewport-fit=cover"><style>:root{color-scheme:light;box-sizing:border-box;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}html{scroll-padding-top:env(safe-area-inset-top,0px)}body{margin:0;padding:0;font:14px -apple-system,BlinkMacSystemFont,sans-serif;background:#fff;color:#000}img{max-width:100%}[hidden]:not([hidden=until-found i]){display:none!important}</style></head><body>
<title>Analítica del Director</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@500;600;700&display=swap">
<style>
/* Maqueta de la pantalla Analítica, entrega 1. Dirección B (plana): tokens de frontend/src/theme/tokens-b.css */
:root {
  --bg1: oklch(97.3% 0.003 265);
  --surface: oklch(100% 0 0);
  --table-head: oklch(96.0% 0.005 258);
  --border: oklch(92.1% 0.009 265);
  --ink: oklch(23.3% 0.024 274);
  --ink-soft: oklch(44.8% 0.034 270);
  --ink-faint: oklch(51.5% 0.033 270);
  --accent: oklch(50.2% 0.092 226);
  --accent-soft: oklch(94.8% 0.018 218);
  --on-accent: oklch(100% 0 0);
  --success: oklch(51.8% 0.110 158);
  --success-bg: oklch(95.2% 0.022 160);
  --success-ink: oklch(40.8% 0.082 160);
  --warning: oklch(56.5% 0.126 65);
  --warning-bg: oklch(95.8% 0.038 85);
  --warning-ink: oklch(45.4% 0.100 68);
  --danger: oklch(54.3% 0.174 30);
  --danger-bg: oklch(93.9% 0.025 27);
  --danger-ink: oklch(49.0% 0.160 30);
  --neutral-bg: oklch(94.2% 0.007 261);
  --neutral-ink: oklch(43.3% 0.032 271);
  --dialog-bg: var(--surface);
  --shimmer-hi: oklch(100% 0 0 / 0.7);
  --sh-overlay: 0 8px 24px -8px oklch(23% 0.024 274 / 0.18);
  --btn-hover: color-mix(in oklch, var(--accent) 88%, black);
  --row-hover: oklch(96.5% 0.006 258);
  --overlay-bg: oklch(23.3% 0.024 274 / 0.45);
  --r-control: 0.5rem;
  --r-card: 0.75rem;
  --font-sans: 'Manrope', system-ui, sans-serif;
  --font-heading: 'Sora', system-ui, sans-serif;
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme="light"]) {
    --bg1: oklch(19.2% 0.015 272);
    --surface: oklch(23.2% 0.020 272);
    --table-head: oklch(27.0% 0.023 270);
    --border: oklch(32.6% 0.026 270);
    --ink: oklch(94.9% 0.008 271);
    --ink-soft: oklch(78.7% 0.023 272);
    --ink-faint: oklch(67.1% 0.029 272);
    --accent: oklch(76.9% 0.104 218);
    --accent-soft: oklch(30.0% 0.037 222);
    --on-accent: oklch(19.2% 0.015 272);
    --success: oklch(76.1% 0.135 157);
    --success-bg: oklch(28.3% 0.045 154);
    --success-ink: oklch(76.1% 0.135 157);
    --warning: oklch(79.4% 0.134 81);
    --warning-bg: oklch(29.1% 0.041 85);
    --warning-ink: oklch(79.4% 0.134 81);
    --danger: oklch(74.0% 0.126 28);
    --danger-bg: oklch(27.0% 0.046 27);
    --danger-ink: oklch(74.0% 0.126 28);
    --neutral-bg: oklch(28.6% 0.023 271);
    --neutral-ink: oklch(78.7% 0.023 272);
    --dialog-bg: oklch(26.0% 0.021 272);
    --shimmer-hi: oklch(50% 0.02 260 / 0.9);
    --sh-overlay: 0 8px 24px -8px rgb(0 0 0 / 0.5);
    --btn-hover: color-mix(in oklch, var(--accent) 90%, white);
    --row-hover: oklch(26.0% 0.021 271);
    --overlay-bg: oklch(0% 0 0 / 0.6);
    color-scheme: dark;
  }
}
:root[data-theme="dark"] {
  --bg1: oklch(19.2% 0.015 272);
  --surface: oklch(23.2% 0.020 272);
  --table-head: oklch(27.0% 0.023 270);
  --border: oklch(32.6% 0.026 270);
  --ink: oklch(94.9% 0.008 271);
  --ink-soft: oklch(78.7% 0.023 272);
  --ink-faint: oklch(67.1% 0.029 272);
  --accent: oklch(76.9% 0.104 218);
  --accent-soft: oklch(30.0% 0.037 222);
  --on-accent: oklch(19.2% 0.015 272);
  --success: oklch(76.1% 0.135 157);
  --success-bg: oklch(28.3% 0.045 154);
  --success-ink: oklch(76.1% 0.135 157);
  --warning: oklch(79.4% 0.134 81);
  --warning-bg: oklch(29.1% 0.041 85);
  --warning-ink: oklch(79.4% 0.134 81);
  --danger: oklch(74.0% 0.126 28);
  --danger-bg: oklch(27.0% 0.046 27);
  --danger-ink: oklch(74.0% 0.126 28);
  --neutral-bg: oklch(28.6% 0.023 271);
  --neutral-ink: oklch(78.7% 0.023 272);
  --dialog-bg: oklch(26.0% 0.021 272);
  --shimmer-hi: oklch(50% 0.02 260 / 0.9);
  --sh-overlay: 0 8px 24px -8px rgb(0 0 0 / 0.5);
  --btn-hover: color-mix(in oklch, var(--accent) 90%, white);
  --row-hover: oklch(26.0% 0.021 271);
  --overlay-bg: oklch(0% 0 0 / 0.6);
  color-scheme: dark;
}
* { box-sizing: border-box; }
body {
  margin: 0; background: var(--bg1); color: var(--ink); font-family: var(--font-sans); font-size: 14px; line-height: 1.45;
  padding-block: 12px 40px; padding-left: max(16px, env(safe-area-inset-left, 0px)); padding-right: max(16px, env(safe-area-inset-right, 0px));
}
button, select { font: inherit; color: inherit; }
button { cursor: pointer; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
h1, h2, h3 { font-family: var(--font-heading); margin: 0; text-wrap: balance; }
.num { font-variant-numeric: tabular-nums; }
svg.i { width: 1em; height: 1em; flex: none; fill: none; stroke: currentColor; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; }

/* Barra de la maqueta */
.mock-bar { max-width: 1240px; margin: 0 auto 12px; display: flex; flex-wrap: wrap; gap: 10px 18px; align-items: center; padding: 10px 12px; background: var(--surface); border: 1px solid var(--border); border-radius: var(--r-card); }
.mock-bar .grp { display: flex; align-items: center; gap: 6px; flex-wrap: wrap; }
.mock-bar .lbl { font-size: 11px; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-faint); margin-right: 2px; }
.seg { display: inline-flex; padding: 2px; background: var(--neutral-bg); border-radius: var(--r-control); gap: 2px; }
.seg button { border: 0; background: transparent; padding: 6px 10px; border-radius: .375rem; font-weight: 600; font-size: 12.5px; color: var(--ink-soft); min-height: 32px; }
.seg button[aria-pressed="true"], .seg button[aria-selected="true"] { background: var(--accent); color: var(--on-accent); }
.mock-bar select { min-height: 36px; }

/* Marco de la app */
.stage { max-width: 1240px; margin: 0 auto; }
.frame { container-type: inline-size; container-name: app; margin: 0 auto; border: 1px solid var(--border); border-radius: var(--r-card); background: var(--bg1); overflow: hidden; transition: max-width .25s; }
.frame[data-width="mobile"] { max-width: 390px; }
.app { display: grid; grid-template-columns: 1fr; min-height: 720px; position: relative; }
.side { display: none; background: var(--surface); border-right: 1px solid var(--border); padding: 16px 12px; flex-direction: column; gap: 4px; }
.brand { display: flex; align-items: center; gap: 10px; padding: 4px 8px 14px; font-family: var(--font-heading); font-weight: 600; font-size: 14px; }
.brand b { display: grid; place-items: center; width: 32px; height: 32px; border-radius: .5rem; background: var(--accent); color: var(--on-accent); font-size: 13px; }
.nav a { display: flex; align-items: center; gap: 10px; padding: 0 12px; min-height: 44px; border-radius: .5rem; color: var(--ink-soft); text-decoration: none; font-weight: 600; font-size: 13.5px; }
.nav a[aria-current="page"] { background: var(--accent-soft); color: var(--accent); }
.nav a svg { font-size: 18px; }
.main { min-width: 0; display: flex; flex-direction: column; }
.top { display: flex; align-items: center; gap: 10px; min-height: 56px; padding: 0 16px; background: var(--surface); border-bottom: 1px solid var(--border); }
.top .grow { flex: 1; }
.icon-btn { display: inline-grid; place-items: center; width: 44px; height: 44px; border: 0; background: transparent; border-radius: .5rem; color: var(--ink); font-size: 20px; }
.icon-btn:hover { background: var(--row-hover); }
.role-chip { display: inline-flex; align-items: center; gap: 8px; font-size: 12.5px; font-weight: 600; color: var(--ink-soft); }
.avatar { display: grid; place-items: center; width: 32px; height: 32px; border-radius: 999px; background: var(--neutral-bg); color: var(--neutral-ink); font-weight: 700; font-size: 12px; }
.hamb { display: inline-grid; }
.drawer { position: absolute; inset: 0; background: var(--overlay-bg); z-index: 20; display: none; }
.drawer.open { display: block; }
.drawer .sheet { width: min(280px, 84%); height: 100%; background: var(--surface); padding: 16px 12px; display: flex; flex-direction: column; gap: 4px; }
@container app (min-width: 1024px) {
  .app { grid-template-columns: 240px 1fr; }
  .side { display: flex; }
  .hamb { display: none; }
}

.page { padding: 20px 16px 28px; display: flex; flex-direction: column; gap: 16px; max-width: 1100px; width: 100%; margin: 0 auto; }
@container app (min-width: 640px) { .page { padding: 24px 24px 32px; gap: 20px; } }
.page-head { display: flex; flex-wrap: wrap; align-items: flex-start; justify-content: space-between; gap: 12px; }
.page-head h1 { font-size: 22px; font-weight: 600; }
.sub { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; margin-top: 6px; color: var(--ink-soft); font-size: 12.5px; }

/* Componentes */
.card { background: var(--surface); border: 1px solid var(--border); border-radius: var(--r-card); min-width: 0; }
.btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 44px; padding: 0 16px; border-radius: .5rem; font-weight: 600; font-size: 13.5px; border: 1px solid transparent; background: transparent; }
.btn svg { font-size: 16px; }
.btn.primary { background: var(--accent); color: var(--on-accent); border-color: color-mix(in oklch, var(--accent) 78%, black); }
.btn.primary:hover { background: var(--btn-hover); }
.btn.outline { background: var(--surface); border-color: var(--border); color: var(--ink); }
.btn.outline:hover { background: var(--row-hover); }
.btn.ghost { color: var(--ink-soft); padding: 0 10px; }
.btn.ghost:hover { background: var(--row-hover); color: var(--ink); }
.btn.sm { min-height: 36px; padding: 0 12px; font-size: 12.5px; }
.pill { display: inline-flex; align-items: center; gap: 6px; padding: 2px 10px; border-radius: 999px; font-size: 12px; font-weight: 600; line-height: 1.6; white-space: nowrap; }
.pill.success { background: var(--success-bg); color: var(--success-ink); }
.pill.warning { background: var(--warning-bg); color: var(--warning-ink); }
.pill.danger { background: var(--danger-bg); color: var(--danger-ink); }
.pill.neutral { background: var(--neutral-bg); color: var(--neutral-ink); }
.pill.accent { background: var(--accent-soft); color: var(--accent); }
.pill svg { font-size: 13px; }
.dot { width: 6px; height: 6px; border-radius: 999px; background: currentColor; }
.tip { display: inline-grid; place-items: center; width: 32px; height: 32px; border: 0; background: transparent; border-radius: 999px; color: var(--ink-soft); font-size: 15px; padding: 0; }
.tip:hover { color: var(--ink); background: var(--row-hover); }
.pop { position: fixed; z-index: 100; width: min(288px, calc(100vw - 24px)); background: var(--dialog-bg); color: var(--ink-soft); border: 1px solid var(--border); border-radius: .5rem; box-shadow: var(--sh-overlay); padding: 12px; font-size: 12.5px; line-height: 1.5; display: none; text-wrap: pretty; }
.pop strong { display: block; color: var(--ink); font-size: 13px; margin-bottom: 4px; }
.pop.open { display: block; }
.toast { position: fixed; left: 50%; bottom: max(20px, env(safe-area-inset-bottom, 0px)); transform: translate(-50%, 20px); opacity: 0; background: var(--ink); color: var(--bg1); padding: 10px 16px; border-radius: .5rem; font-weight: 600; font-size: 13px; z-index: 120; pointer-events: none; transition: opacity .2s, transform .2s; max-width: calc(100vw - 32px); }
.toast.show { opacity: 1; transform: translate(-50%, 0); }

/* Filtros */
.filters { display: grid; grid-template-columns: 1fr; gap: 12px; padding: 14px 16px; align-items: end; }
@container app (min-width: 640px) { .filters.f3 { grid-template-columns: repeat(3, 1fr); } .filters.f2 { grid-template-columns: 1fr 1fr auto; } }
.field { display: flex; flex-direction: column; gap: 4px; min-width: 0; }
.field label { font-size: 11.5px; font-weight: 700; letter-spacing: .04em; text-transform: uppercase; color: var(--ink-faint); }
.field select { appearance: none; min-height: 44px; padding: 0 36px 0 12px; border: 1px solid var(--border); border-radius: var(--r-control); background: var(--surface) url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='14' height='14' viewBox='0 0 24 24' fill='none' stroke='%23888' stroke-width='2.5' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpath d='m6 9 6 6 6-6'/%3E%3C/svg%3E") no-repeat right 12px center; font-size: 14px; width: 100%; text-overflow: ellipsis; }
.toolbar-actions { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }

/* Tarjetas KPI */
.kpis { display: grid; grid-template-columns: 1fr; gap: 12px; }
@container app (min-width: 560px) { .kpis { grid-template-columns: repeat(2, 1fr); } }
@container app (min-width: 1024px) { .kpis { grid-template-columns: repeat(4, 1fr); } }
.kpi { padding: 16px; display: flex; flex-direction: column; gap: 10px; min-height: 148px; text-align: left; font: inherit; color: inherit; width: 100%; animation: stagger-in .45s cubic-bezier(.22,1,.36,1) both; }
.kpi:nth-child(2) { animation-delay: 60ms; } .kpi:nth-child(3) { animation-delay: 120ms; } .kpi:nth-child(4) { animation-delay: 180ms; }
button.kpi { cursor: pointer; }
button.kpi:hover { border-color: var(--accent); }
.kpi-wrap { position: relative; display: flex; }
.kpi-wrap .kpi { flex: 1; }
.kpi-tip { position: absolute; top: 10px; right: 8px; }
.tip-space { width: 32px; height: 32px; }
.kpi-top { display: flex; align-items: center; gap: 8px; }
.kpi-ico { display: none; place-items: center; width: 28px; height: 28px; border-radius: .5rem; background: var(--accent-soft); color: var(--accent); font-size: 15px; }
.kpi-lbl { flex: 1; font-size: 11px; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-faint); }
.kpi-val { font-family: var(--font-heading); font-weight: 600; font-size: 34px; line-height: 1.1; font-variant-numeric: tabular-nums; }
.kpi-val small { font-family: var(--font-sans); font-size: 14px; font-weight: 600; color: var(--ink-soft); margin-left: 4px; }
.kpi-note { font-size: 12.5px; color: var(--ink-soft); }
.kpi.soon { background: transparent; border-style: dashed; border-color: color-mix(in oklch, var(--ink-faint) 45%, transparent); }
.kpi.soon .kpi-ico { background: var(--neutral-bg); color: var(--neutral-ink); }
.kpi-nodata { display: flex; flex-direction: column; gap: 6px; }
.kpi-nodata strong { font-family: var(--font-heading); font-size: 16px; font-weight: 600; color: var(--ink-soft); display: flex; align-items: center; gap: 8px; }
@keyframes stagger-in { from { opacity: 0; transform: translateY(8px); } to { opacity: 1; transform: none; } }

/* Gráfico */
.chart-card { padding: 16px; display: flex; flex-direction: column; gap: 12px; }
.chart-head { display: flex; align-items: flex-start; justify-content: space-between; gap: 12px; }
.chart-head h2 { font-size: 15px; font-weight: 600; display: flex; align-items: center; gap: 4px; }
.chart-head p { margin: 2px 0 0; font-size: 12px; color: var(--ink-soft); }
.legend { display: flex; flex-wrap: wrap; gap: 6px 16px; font-size: 12.5px; color: var(--ink-soft); }
.legend span { display: inline-flex; align-items: center; gap: 6px; }
.legend i { width: 10px; height: 10px; border-radius: 3px; display: inline-block; }
.chart-body { min-height: 260px; width: 100%; }
.fb-row { display: grid; grid-template-columns: 110px 1fr 32px; gap: 8px; align-items: center; margin: 10px 0; font-size: 12px; color: var(--ink-soft); }
.fb-bar { display: flex; height: 20px; }
.fb-bar i { display: block; height: 100%; transform-origin: left; animation: grow .7s cubic-bezier(.22,1,.36,1) both; }
@keyframes grow { from { transform: scaleX(0); } }

/* Tabla */
.tbl-wrap { overflow-x: auto; }
table { width: 100%; border-collapse: collapse; table-layout: fixed; min-width: 720px; }
thead th { position: sticky; top: 0; background: var(--table-head); border-bottom: 1px solid var(--border); text-align: left; font-size: 12px; font-weight: 700; letter-spacing: .04em; text-transform: uppercase; color: var(--ink-soft); padding: 0 16px; height: 40px; }
thead th:first-child { border-top-left-radius: var(--r-card); }
thead th button { border: 0; background: transparent; padding: 0; display: inline-flex; align-items: center; gap: 4px; font: inherit; letter-spacing: inherit; text-transform: inherit; color: inherit; min-height: 32px; }
thead th button:hover { color: var(--ink); }
tbody td { height: 56px; padding: 6px 16px; border-bottom: 1px solid var(--border); vertical-align: middle; overflow: hidden; text-overflow: ellipsis; }
tbody tr:last-child td { border-bottom: 0; }
tbody tr:hover { background: var(--row-hover); }
.who b { display: block; font-weight: 600; }
.who span { font-size: 12px; color: var(--ink-faint); }
.sub-date { font-size: 12px; color: var(--ink-faint); display: block; }
.cards-list { display: none; flex-direction: column; gap: 8px; padding: 12px; }
.rcard { border: 1px solid var(--border); border-radius: .5rem; padding: 12px; display: grid; gap: 8px; }
.rcard .rtop { display: flex; justify-content: space-between; gap: 8px; align-items: flex-start; }
.rcard dl { margin: 0; display: grid; grid-template-columns: 1fr 1fr; gap: 6px 12px; font-size: 12.5px; }
.rcard dt { color: var(--ink-faint); font-size: 11px; font-weight: 700; text-transform: uppercase; letter-spacing: .04em; }
.rcard dd { margin: 0; }
@container app (max-width: 719px) { .tbl-wrap { display: none; } .cards-list { display: flex; } }
.pager { display: flex; align-items: center; justify-content: space-between; gap: 8px; padding: 10px 16px; border-top: 1px solid var(--border); font-size: 12.5px; color: var(--ink-soft); flex-wrap: wrap; }
.list-meta { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; padding: 12px 16px; border-bottom: 1px solid var(--border); font-size: 12.5px; color: var(--ink-soft); }

/* Segmento / campaña */
.segment { position: sticky; bottom: 8px; display: flex; align-items: center; justify-content: space-between; gap: 12px; flex-wrap: wrap; padding: 12px 16px; background: var(--surface); border: 1px solid var(--accent); border-radius: var(--r-card); box-shadow: var(--sh-overlay); z-index: 5; }
.segment .who2 { display: flex; flex-direction: column; gap: 6px; min-width: 0; }
.segment .lbl { font-size: 11px; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-faint); }
.chips { display: flex; flex-wrap: wrap; gap: 6px; }
.segment .btn { flex: none; }
@container app (max-width: 559px) { .segment { flex-direction: column; align-items: stretch; } .segment .btn { width: 100%; } }

/* Estados */
.state { display: flex; flex-direction: column; align-items: center; text-align: center; gap: 10px; padding: 40px 20px; }
.state .ico { display: grid; place-items: center; width: 48px; height: 48px; border-radius: 999px; background: var(--neutral-bg); color: var(--neutral-ink); font-size: 22px; }
.state .ico.ok { background: var(--success-bg); color: var(--success-ink); }
.state .ico.bad { background: var(--danger-bg); color: var(--danger-ink); }
.state h3 { font-size: 16px; font-weight: 600; }
.state p { margin: 0; color: var(--ink-soft); max-width: 44ch; font-size: 13px; text-wrap: pretty; }
.sk { border-radius: .5rem; background: linear-gradient(90deg, var(--neutral-bg) 25%, var(--shimmer-hi) 50%, var(--neutral-bg) 75%); background-size: 200% 100%; animation: shimmer 1.4s linear infinite; }
@keyframes shimmer { to { background-position: -200% 0; } }

.tag { display: inline-flex; align-items: center; padding: 0 8px; border: 1px solid var(--border); border-radius: 999px; font-size: 11px; font-weight: 600; color: var(--ink-soft); line-height: 1.7; white-space: nowrap; }
.tags { margin-top: 4px; }
.kpi-foot { margin-top: auto; }
.kpi-val { font-weight: 600 !important; }
.tabs-scroll { overflow-x: auto; max-width: 100%; }
.tabs-scroll .seg { min-width: max-content; }
.notice { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 12px; font-size: 12.5px; color: var(--ink-soft); }
.stats { display: grid; grid-template-columns: repeat(4, 1fr); gap: 12px; }
.stats div { display: flex; flex-direction: column; gap: 2px; }
.stats span { font-size: 11px; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-soft); }
.stats b { font-family: var(--font-heading); font-weight: 600; font-size: 17px; }
@container app (max-width: 559px) { .stats { grid-template-columns: repeat(2, 1fr); } }
.two { display: grid; grid-template-columns: 1fr; gap: 16px; }
@container app (min-width: 900px) { .two { grid-template-columns: 1fr 1fr; } }
.sec-h { font-size: 15px; font-weight: 600; display: flex; align-items: center; gap: 4px; }
.kpi-lbl { color: var(--ink-soft) !important; }
.kpi-nodata strong { font-weight: 600; }
/* Notas */
.notes { max-width: 1240px; margin: 16px auto 0; padding: 16px; background: var(--surface); border: 1px solid var(--border); border-radius: var(--r-card); }
.notes h2 { font-size: 14px; margin-bottom: 8px; }
.notes ul { margin: 0; padding-left: 18px; display: grid; gap: 6px; color: var(--ink-soft); font-size: 13px; max-width: 90ch; }
@media (prefers-reduced-motion: reduce) { * { animation: none !important; transition: none !important; } }
</style>

<div class="mock-bar" role="toolbar" aria-label="Controles de la maqueta">
  <div class="grp"><span class="lbl">Rol</span><div class="seg" id="seg-role"></div></div>
  <div class="grp"><span class="lbl">Estado</span><div class="seg" id="seg-state"></div></div>
  <div class="grp"><span class="lbl">Ancho</span><div class="seg" id="seg-width"></div></div>
  <div class="grp"><span class="lbl">Tema</span><div class="seg" id="seg-theme"></div></div>
</div>

<div class="stage">
  <div class="frame" id="frame" data-width="desktop">
    <div class="app">
      <aside class="side" id="side"></aside>
      <div class="main">
        <header class="top">
          <button class="icon-btn hamb" id="hamb" aria-label="Abrir menú"><svg class="i" viewBox="0 0 24 24"><path d="M4 6h16M4 12h16M4 18h16"/></svg></button>
          <span class="grow"></span>
          <span class="role-chip"><span id="who-role"></span><span class="avatar" aria-hidden="true">MG</span></span>
        </header>
        <main class="page" id="page" aria-live="polite"></main>
      </div>
      <div class="drawer" id="drawer"><div class="sheet" id="sheet"></div></div>
    </div>
  </div>
</div>

<section class="notes">
  <h2>Notas para el equipo (no forman parte de la pantalla)</h2>
  <ul>
    <li>Los datos son ficticios. El corte es el 17/11/2026 y el rango "desde marzo de 2019" también es de ejemplo.</li>
    <li>Versión 2: la maqueta muestra todos los indicadores con la etiqueta de la entrega en que se construyen (1: R1; 2: A1 y A2; 3: D1 a D4 y R2). Los datos son de ejemplo y las cohortes, materias y embudo no cambian con Carrera; Cohorte filtra las líneas de retención.</li>
    <li>La deserción (D2) es una propuesta y lleva el aviso "definición a confirmar por el instituto".</li>
    <li>R1 se calcula por inscripción (alumno + materia). La tarjeta cuenta alumnos distintos y la lista muestra una fila por inscripción.</li>
    <li>Las inscripciones cuya materia no tiene máximo de ausencias definido no se evalúan; se informan en un aviso sobre la lista.</li>
    <li>Preceptor ve solo sus carreras (en la maqueta: Análisis de Sistemas y Profesorado de Educación Primaria). Hay que confirmar ese alcance.</li>
    <li>Revisión UX incorporada: un solo CTA primario por vista (Vista general no tiene; la lista tiene "Crear campaña"), la tarjeta real va primero, sin subtítulo duplicado en el gráfico. Pendiente en el código: el gráfico va con Recharts dentro de ChartFrame + StackedBarChart; las tarjetas con StatCard (variante "Próximamente") o KpiFilterChip; la tabla con DataTable; la barra de segmento con StickyActionBar; estados con EmptyState y LoadErrorState; tooltips con InfoTip; pills con StatusPill; el CTA con Button variant="gradient".</li>
    <li>Cohorte y Período no cambian la tarjeta de riesgo (es una foto de hoy); empiezan a pesar con Retención y Deserción. El gráfico sí respeta Carrera y Cohorte. Decidir si se deshabilitan en esta entrega.</li>
    <li>El botón "Crear campaña" no abre nada: la campaña es otra épica. Recibe el segmento (filtros y cantidad de alumnos).</li>
  </ul>
</section>

<div class="pop" id="pop" role="tooltip"></div>
<div class="toast" id="toast" role="status"></div>

<script src="https://cdnjs.cloudflare.com/ajax/libs/react/18.3.1/umd/react.production.min.js"></script>
<script src="https://cdnjs.cloudflare.com/ajax/libs/react-dom/18.3.1/umd/react-dom.production.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/react-is@18.3.1/umd/react-is.production.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/recharts@3.8.0/umd/Recharts.js"></script>
<script>
(function () {
  var ICON = {
    info: '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4M12 8h.01"/>',
    download: '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><path d="m7 10 5 5 5-5"/><path d="M12 15V3"/>',
    table: '<path d="M12 3v18M3 9h18M3 15h18"/><rect x="3" y="3" width="18" height="18" rx="2"/>',
    chart: '<path d="M3 3v18h18"/><path d="M18 17V9M13 17V5M8 17v-3"/>',
    users: '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.9M16 3.1a4 4 0 0 1 0 7.8"/>',
    up: '<path d="m22 7-8.5 8.5-5-5L2 17"/><path d="M16 7h6v6"/>',
    down: '<path d="m22 17-8.5-8.5-5 5L2 7"/><path d="M16 17h6v-6"/>',
    clock: '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
    warn: '<path d="m21.7 18-8-14a2 2 0 0 0-3.4 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.7-3z"/><path d="M12 9v4M12 17h.01"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M6.3 17.7l-1.4 1.4M19.1 4.9l-1.4 1.4"/>',
    mega: '<path d="m3 11 18-5v12L3 14v-3z"/><path d="M11.6 16.8a3 3 0 1 1-5.8-1.6"/>',
    refresh: '<path d="M3 12a9 9 0 0 1 15-6.7L21 8"/><path d="M21 3v5h-5"/><path d="M21 12a9 9 0 0 1-15 6.7L3 16"/><path d="M3 21v-5h5"/>',
    check: '<circle cx="12" cy="12" r="10"/><path d="m9 12 2 2 4-4"/>',
    lock: '<rect x="3" y="11" width="18" height="11" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
    searchx: '<circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3M9 9l4 4M13 9l-4 4"/>',
    db: '<ellipse cx="12" cy="5" rx="9" ry="3"/><path d="M3 5v14a9 3 0 0 0 18 0V5"/><path d="M3 12a9 3 0 0 0 18 0"/>',
    home: '<path d="m3 9 9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><path d="M9 22V12h6v10"/>',
    stamp: '<path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/>',
    card: '<rect x="2" y="5" width="20" height="14" rx="2"/><path d="M2 10h20"/>',
    cal: '<rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/>',
    sort: '<path d="m7 15 5 5 5-5M7 9l5-5 5 5"/>',
    sortd: '<path d="m6 9 6 6 6-6"/>',
    sortu: '<path d="m18 15-6-6-6 6"/>',
    moon: '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9z"/>'
  };
  function ic(n) { return '<svg class="i" viewBox="0 0 24 24" aria-hidden="true">' + ICON[n] + '</svg>'; }

  var CAREERS = {
    sis: { name: 'Tecnicatura Superior en Análisis de Sistemas', short: 'Análisis de Sistemas', chart: 'Sistemas' },
    adm: { name: 'Tecnicatura en Gestión Administrativa', short: 'Gestión Administrativa', chart: 'Administración' },
    pri: { name: 'Profesorado de Educación Primaria', short: 'Profesorado de Primaria', chart: 'Prof. Primaria' },
    seg: { name: 'Tecnicatura en Seguridad e Higiene', short: 'Seguridad e Higiene', chart: 'Seg. e Higiene' }
  };
  var SUBJECTS = {
    sis: [['Programación II', 25], ['Base de Datos', 25], ['Arquitectura de Computadoras', 30], ['Sistemas Operativos', 25], ['Taller de Práctica Profesional', 20], ['Inglés Técnico', 25]],
    adm: [['Contabilidad I', 25], ['Derecho Laboral', 25], ['Administración de Personal', 30], ['Costos y Presupuestos', 25], ['Práctica Profesionalizante', 20]],
    pri: [['Didáctica General', 25], ['Psicología Educativa', 25], ['Matemática y su Didáctica', 30], ['Prácticas Docentes II', 20], ['Lengua y Literatura', 25]],
    seg: [['Riesgos Físicos', 25], ['Legislación Laboral', 25], ['Higiene Industrial', 30], ['Ergonomía', 25]]
  };
  var POOL = {
    sis: ['Lucas Benítez', 'Camila Ferreyra', 'Joaquín Domínguez', 'Valentina Acosta', 'Matías Quiroga', 'Agustina Peralta', 'Franco Sosa', 'Julieta Medina', 'Nahuel Rojas'],
    adm: ['Sofía Giménez', 'Tomás Herrera', 'Micaela Aguirre', 'Ezequiel Núñez', 'Florencia Vera', 'Bruno Cabrera', 'Rocío Luna'],
    pri: ['Martina Ledesma', 'Facundo Ramírez', 'Luciana Paz', 'Santiago Ojeda', 'Milagros Correa', 'Gonzalo Funes', 'Brenda Molina'],
    seg: ['Ignacio Barrios', 'Carolina Maldonado', 'Leandro Salinas', 'Daniela Cruz']
  };
  var ROWS_PER = { sis: 14, adm: 10, pri: 11, seg: 6 };

  function rng(seed) { return function () { seed |= 0; seed = seed + 0x6D2B79F5 | 0; var t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
  var rand = rng(992);
  var TODAY = new Date(2026, 10, 17);
  var ALL = [];
  Object.keys(ROWS_PER).forEach(function (c) {
    var pool = POOL[c], subj = SUBJECTS[c], studs = pool.map(function (n) { return { name: n, leg: 'Leg. ' + (20000 + Math.floor(rand() * 5999)), cohort: 2022 + Math.floor(rand() * 5) }; });
    for (var k = 0; k < ROWS_PER[c]; k++) {
      var st = k < pool.length ? studs[k] : studs[Math.floor(rand() * pool.length)];
      var sj = subj[(k * 2 + Math.floor(rand() * 2)) % subj.length];
      var max = sj[1], pct = Math.round(max * (0.81 + rand() * 0.45) * 10) / 10;
      var d = new Date(TODAY.getTime() - (4 + Math.floor(rand() * 30)) * 86400000);
      ALL.push({ career: c, name: st.name, leg: st.leg, cohort: st.cohort, subject: sj[0], pct: pct, max: max, last: d });
    }
  });
  var seen = {};
  ALL = ALL.filter(function (r) { var key = r.career + r.name + r.subject; if (seen[key]) return false; seen[key] = 1; return true; });

  var ROLES = { director: 'Director', admin: 'Administrativo', prec: 'Preceptor' };
  var PREC_CAREERS = ['sis', 'pri'];
  var S = { role: 'director', view: 'summary', st: 'ok', theme: 'system', width: 'desktop', career: '', cohort: '', period: '2026', subject: '', sortKey: 'pct', sortDir: -1, page: 0, tbl: {}, roots: [] };
  var PER_PAGE = 8;
  var STATES = [['ok', 'Con datos'], ['loading', 'Cargando'], ['empty', 'Vacío'], ['nodata', 'Sin datos suficientes'], ['error', 'Error'], ['forbidden', 'Sin permiso']];

  var DEF = {
    risk: ['Alumnos en riesgo', 'Alumnos con al menos una inscripción activa cuyo porcentaje de ausencias supera el 80 % del máximo de ausencias permitido de la materia. Se calcula con las asistencias cargadas hasta hoy y no depende del período elegido.'],
    retention: ['Retención', 'Porcentaje de alumnos de la cohorte que siguen con inscripción activa al cierre del período. Fórmula: alumnos de la cohorte con inscripción activa al cierre ÷ alumnos de la cohorte al inicio × 100.'],
    dropout: ['Deserción', 'Porcentaje de alumnos de la cohorte que dejaron de cursar sin egresar: sin inscripción activa durante dos períodos seguidos. Fórmula: alumnos desertores de la cohorte ÷ alumnos de la cohorte × 100.'],
    time: ['Tiempo a egreso', 'Promedio de meses entre la primera inscripción y la fecha de egreso. Cuenta solo a los alumnos de la cohorte que ya egresaron.']
  };
  var IMPORTED = ['Incluye datos importados', 'Parte del período viene de la importación del sistema anterior (marzo de 2019 a julio de 2021). Pueden faltar asistencias o inscripciones de esos años.'];
  var UNEVAL = ['Inscripciones sin evaluar', 'La materia no tiene máximo de ausencias definido, así que no se puede calcular el riesgo. Se informan para que se complete la configuración.'];

  var $ = function (id) { return document.getElementById(id); };
  var fmt = function (n) { return n.toLocaleString('es-AR', { minimumFractionDigits: 1, maximumFractionDigits: 1 }); };
  var fmtDate = function (d) { return String(d.getDate()).padStart(2, '0') + '/' + String(d.getMonth() + 1).padStart(2, '0') + '/' + d.getFullYear(); };
  var ago = function (d) { var n = Math.round((TODAY - d) / 86400000); return 'hace ' + n + ' días'; };
  var esc = function (s) { return String(s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); };

  function tip(key, label, extra) {
    var d = typeof key === 'string' ? DEF[key] : key;
    return '<button type="button" class="tip" aria-label="Definición de ' + esc(label || d[0]) + '" data-tip-title="' + esc(d[0]) + '" data-tip-text="' + esc(d[1]) + '">' + ic('info') + '</button>';
  }

  function allowed() { return S.role === 'prec' ? PREC_CAREERS : Object.keys(CAREERS); }
  function baseRows() {
    if (S.st === 'empty' || S.st === 'nodata') return [];
    return ALL.filter(function (r) { return allowed().indexOf(r.career) >= 0; });
  }
  function filtered(forList) {
    return baseRows().filter(function (r) {
      if (S.career && r.career !== S.career) return false;
      if (forList && S.subject && r.subject !== S.subject) return false;
      if (!forList && S.cohort && String(r.cohort) !== S.cohort) return false;
      return true;
    });
  }
  function importedActive() { return S.view !== 'risk' && (S.period === 'all' || S.period === '2021' || (S.cohort && +S.cohort <= 2021)); }
  function distinct(rows) { var m = {}; rows.forEach(function (r) { m[r.career + r.name] = 1; }); return Object.keys(m).length; }

  function options(list, cur, allLabel) {
    return (allLabel ? '<option value="">' + allLabel + '</option>' : '') + list.map(function (o) { return '<option value="' + o[0] + '"' + (String(o[0]) === String(cur) ? ' selected' : '') + '>' + esc(o[1]) + '</option>'; }).join('');
  }
  function field(id, label, opts) { return '<div class="field"><label for="' + id + '">' + label + '</label><select id="' + id + '" data-f="' + id + '">' + opts + '</select></div>'; }
  function careerOpts() { return allowed().map(function (c) { return [c, CAREERS[c].name]; }); }

  function head(title, withTabs) {
    var rangeLine = '<div class="sub"><span class="pill neutral">' + ic('db') + 'Datos desde marzo de 2019</span>' + (importedActive() ? '<span class="pill warning">' + ic('warn') + 'Incluye datos importados</span>' + tip(IMPORTED, 'datos importados') : '') + '<span>Actualizado hoy, 08:40</span></div>';
    var cta = '';
    var T = [['summary', 'Resumen'], ['cohorts', 'Cohortes'], ['subjects', 'Materias'], ['risk', 'Riesgo']];
    var tabs = withTabs ? '<div class="tabs-scroll"><div class="seg" role="tablist" aria-label="Secciones de analítica">' + T.map(function (t) { return '<button role="tab" aria-selected="' + (S.view === t[0]) + '" data-a="tab" data-v="' + t[0] + '">' + t[1] + '</button>'; }).join('') + '</div></div>' : '';
    return '<div class="page-head"><div><h1>' + title + '</h1>' + rangeLine + '</div>' + cta + '</div>' + tabs;
  }

  function skeletonCards() { return '<div class="kpis">' + [1, 2, 3, 4].map(function () { return '<div class="card kpi" style="animation:none"><div class="sk" style="height:20px;width:60%"></div><div class="sk" style="height:40px;width:45%"></div><div class="sk" style="height:14px;width:75%"></div></div>'; }).join('') + '</div><div class="card chart-card"><div class="sk" style="height:18px;width:30%"></div><div class="sk" style="height:240px"></div></div>'; }
  function errorBlock() { return '<div class="card state"><div class="ico bad">' + ic('warn') + '</div><h3>No se pudieron cargar los indicadores</h3><p>Hubo un problema de conexión. Tus filtros se mantienen.</p><button class="btn outline" data-a="retry">' + ic('refresh') + 'Reintentar</button></div>'; }
  function forbiddenBlock() { return '<div class="card state"><div class="ico">' + ic('lock') + '</div><h3>No tenés acceso a esta pantalla</h3><p>Los indicadores estratégicos son solo para la Dirección.</p><button class="btn outline" data-a="noop">Volver al inicio</button></div>'; }

  var COH = [
    { y: 2022, ing: 142, act: [128, 115, 104, 98, 92, 88, 85, 82], egr: 31 },
    { y: 2023, ing: 156, act: [141, 127, 118, 109, 103, 99], egr: 6 },
    { y: 2024, ing: 168, act: [152, 139, 128, 120], egr: 0 },
    { y: 2025, ing: 175, act: [160, 147], egr: 0 }
  ];
  var LINE_COLORS = ['var(--accent)', 'var(--success)', 'var(--warning)', 'var(--ink-soft)'];
  var SUBJ = [
    { n: 'Física', c: 'sis', corr: 3, ins: 135, ap: 62, de: 40, ab: 33 },
    { n: 'Matemática I', c: 'sis', corr: 4, ins: 148, ap: 74, de: 41, ab: 33 },
    { n: 'Contabilidad I', c: 'adm', corr: 2, ins: 120, ap: 66, de: 30, ab: 24 },
    { n: 'Programación I', c: 'sis', corr: 3, ins: 162, ap: 118, de: 22, ab: 22 },
    { n: 'Base de Datos', c: 'sis', corr: 0, ins: 131, ap: 99, de: 17, ab: 15 },
    { n: 'Didáctica General', c: 'pri', corr: 1, ins: 87, ap: 70, de: 9, ab: 8 },
    { n: 'Derecho Laboral', c: 'adm', corr: 0, ins: 98, ap: 79, de: 10, ab: 9 },
    { n: 'Inglés Técnico', c: 'sis', corr: 0, ins: 110, ap: 94, de: 8, ab: 8 }
  ];
  var TTE = [['30–33', 3], ['34–36', 10], ['37–39', 9], ['40–42', 7], ['43–45', 5], ['46 o más', 3]];
  var FUNNEL = [['Ingresó', 641], ['Cursó el 1.er cuatrimestre', 598], ['Llegó a mitad de carrera', 412], ['Egresó', 37]];
  var SIG = { att: 'Asistencia', fail: '2 o más desaprobadas', idle: 'Sin actividad 30 días', mora: 'Mora' };
  var R2ROWS = [['Camila Ferreyra', 'sis', ['att', 'fail', 'idle']], ['Brenda Molina', 'pri', ['att', 'fail']], ['Rocío Luna', 'adm', ['att', 'mora']], ['Lucas Benítez', 'sis', ['fail', 'idle']], ['Ezequiel Núñez', 'adm', ['fail', 'idle', 'mora']], ['Daniela Cruz', 'seg', ['att', 'idle']]];
  var DEF2 = {
    retention: ['Retención', 'Porcentaje de ingresantes de las cohortes que siguen activos o ya egresaron. Fórmula: (activos + egresados) ÷ ingresantes × 100. El gráfico muestra solo los que siguen activos al fin de cada cuatrimestre.'],
    dropout: ['Deserción', 'Propuesta: alumnos con baja registrada, más los que no tuvieron inscripción a comisión en los últimos 2 cuatrimestres, sobre los ingresantes de la cohorte. Definición a confirmar por el instituto.'],
    time: ['Tiempo a egreso', 'Mediana de meses entre el ingreso y el egreso, con percentiles 25 y 75, comparada con la duración nominal del plan. Solo cuenta a quienes ya egresaron.'],
    funnel: ['Embudo de cohorte', 'Cuántos ingresantes llegan a cada etapa: ingresó, cursó el primer cuatrimestre, llegó a mitad de carrera y egresó.'],
    cohort: ['Retención por cohorte', 'Porcentaje de ingresantes de cada cohorte que siguen activos al fin de cada cuatrimestre.'],
    a1: ['Aprobación por materia', 'Tasa de aprobación = aprobados ÷ inscriptos × 100. Los abandonos son inscriptos que dejaron la cursada antes del cierre.'],
    a2: ['Cuellos de botella', 'Materias ordenadas por la suma de desaprobados y abandonos sobre inscriptos. Se indica si la materia es correlativa de otras, porque frena a más alumnos.'],
    r2: ['Riesgo combinado', 'Alumnos con 2 o más señales: asistencia en riesgo, 2 o más materias desaprobadas, sin actividad en 30 días y mora (solo si Facturación está encendida).']
  };
  function tag(n) { return '<span class="tag">Entrega ' + n + '</span>'; }
  function pc(a, b) { return fmt(a / b * 100) + ' %'; }

  function kpi(o) {
    var body = o.nodata ? '<div class="kpi-nodata"><strong>' + ic('db') + 'Sin datos suficientes</strong><span class="kpi-note">' + o.nodata + '</span></div>' : '<div class="kpi-val" ' + (o.count != null ? 'data-count="' + o.count + '"' : '') + '>' + o.val + '<small>' + (o.unit || '') + '</small></div><div class="kpi-note">' + o.note + '</div>';
    var inner = '<div class="kpi-top"><span class="kpi-lbl">' + o.label + '</span><span class="tip-space"></span></div>' + body + '<div class="kpi-foot">' + tag(o.entrega) + '</div>';
    var card = o.click ? '<button type="button" class="card kpi" data-a="go-risk" aria-label="' + o.label + ': ver la lista">' + inner + '</button>' : '<div class="card kpi">' + inner + '</div>';
    return '<div class="kpi-wrap">' + card + '<span class="kpi-tip">' + tip(o.def, o.label) + '</span></div>';
  }
  function kpiCards(rows) {
    var nd = S.st === 'nodata', n = distinct(rows);
    var risk = nd ? { nodata: 'Faltan asistencias cargadas' } : { val: n, count: n, unit: ' alumnos', note: n === 0 ? '<span class="pill success">' + ic('check') + 'Nadie supera el 80 %</span>' : 'en ' + rows.length + ' inscripciones · hoy' };
    return '<div class="kpis">' +
      kpi(Object.assign({ label: 'Retención', def: DEF2.retention, entrega: 3 }, nd ? { nodata: 'Faltan cohortes cerradas' } : { val: '75,7', unit: ' %', note: '485 de 641 ingresantes' })) +
      kpi(Object.assign({ label: 'Deserción', def: DEF2.dropout, entrega: 3 }, nd ? { nodata: 'Faltan cohortes cerradas' } : { val: '24,3', unit: ' %', note: '156 bajas · definición a confirmar' })) +
      kpi(Object.assign({ label: 'Tiempo a egreso', def: DEF2.time, entrega: 3 }, nd ? { nodata: 'Aún no hay egresados' } : { val: '38', unit: ' meses', note: 'mediana · el plan dura 36' })) +
      kpi(Object.assign({ label: 'Alumnos en riesgo', def: DEF.risk, entrega: 1, click: true }, risk)) + '</div>';
  }

  var CH = {};
  function chartCard(id, title, info, entrega, o) {
    var asT = S.tbl[id];
    var toggle = '<button class="btn ghost sm" data-a="toggle-table" data-id="' + id + '" aria-label="' + (asT ? 'Ver como gráfico' : 'Ver como tabla') + '">' + ic(asT ? 'chart' : 'table') + '<span>' + (asT ? 'Ver como gráfico' : 'Ver como tabla') + '</span></button>';
    var body = asT ? '<div class="tbl-wrap" style="display:block">' + o.table + '</div>' : (o.pre || '') + (o.legend ? '<div class="legend">' + o.legend + '</div>' : '') + '<div class="chart-body" id="ch-' + id + '" data-chart="' + id + '" role="img" aria-label="' + esc(o.aria) + '"></div>';
    if (!asT) CH[id] = o; else delete CH[id];
    return '<div class="card chart-card"><div class="chart-head"><div><h2>' + title + tip(info, title) + '</h2><div class="tags">' + tag(entrega) + '</div></div>' + toggle + '</div>' + body + '</div>';
  }
  function tbl(head, rowsHtml, min) { return '<table style="min-width:' + (min || 420) + 'px"><thead><tr>' + head.map(function (h) { return '<th>' + h + '</th>'; }).join('') + '</tr></thead><tbody>' + rowsHtml + '</tbody></table>'; }
  function noCard(icon, title, text) { return '<div class="card state"><div class="ico">' + ic(icon) + '</div><h3>' + title + '</h3><p>' + text + '</p></div>'; }

  function riskByCareer(rows) {
    var keys = Object.keys(CAREERS).filter(function (c) { return allowed().indexOf(c) >= 0 && (!S.career || S.career === c); });
    var data = keys.map(function (c) { var rs = rows.filter(function (r) { return r.career === c; }), over = rs.filter(function (r) { return r.pct >= r.max; }).length; return { name: CAREERS[c].chart, near: rs.length - over, over: over, total: rs.length }; });
    return chartCard('risk', 'Riesgo por carrera', ['Riesgo por carrera', 'Inscripciones en riesgo de asistencia (R1) por carrera. "Superó el máximo" son las que ya pasaron el máximo de ausencias permitido.'], 1, {
      kind: 'stack', data: data, aria: 'Barras apiladas de inscripciones en riesgo por carrera: ' + data.map(function (d) { return d.name + ' ' + d.total; }).join(', '),
      legend: '<span><i style="background:var(--warning)"></i>Cerca del máximo (80 % a 100 %)</span><span><i style="background:var(--danger)"></i>Superó el máximo</span>',
      table: tbl(['Carrera', 'Cerca del máximo', 'Superó el máximo', 'Total'], data.map(function (d) { return '<tr><td>' + esc(d.name) + '</td><td class="num">' + d.near + '</td><td class="num">' + d.over + '</td><td class="num"><b>' + d.total + '</b></td></tr>'; }).join(''))
    });
  }
  function cohortCharts() {
    var cohs = COH.filter(function (c) { return !S.cohort || String(c.y) === S.cohort; });
    if (!cohs.length) return noCard('searchx', 'Sin cohortes para estos filtros', 'No hay ingresantes en esa cohorte con datos de cursada.');
    var lineData = []; for (var k = 0; k < 8; k++) { var row = { c: 'C' + (k + 1) }; cohs.forEach(function (c) { row['y' + c.y] = k < c.act.length ? Math.round(c.act[k] / c.ing * 1000) / 10 : null; }); lineData.push(row); }
    var legend = cohs.map(function (c, i) { return '<span><i style="background:' + LINE_COLORS[COH.indexOf(c)] + '"></i>Cohorte ' + c.y + '</span>'; }).join('');
    var ret = chartCard('ret', 'Retención por cohorte', DEF2.cohort, 3, {
      kind: 'line', cohs: cohs, data: lineData, legend: legend, aria: 'Líneas de retención por cohorte al fin de cada cuatrimestre',
      table: tbl(['Cohorte', 'Ingresaron', 'Siguen activos', 'Egresaron', 'Bajas', 'Deserción'], cohs.map(function (c) { var a = c.act[c.act.length - 1], b = c.ing - a - c.egr; return '<tr><td>' + c.y + '</td><td class="num">' + c.ing + '</td><td class="num">' + a + ' (' + pc(a, c.ing) + ')</td><td class="num">' + c.egr + '</td><td class="num">' + b + '</td><td class="num">' + pc(b, c.ing) + '</td></tr>'; }).join(''), 560)
    });
    var warn = '<div class="notice"><span class="pill warning">' + ic('warn') + 'Definición a confirmar por el instituto</span><span>La deserción (bajas más inscripciones sin comisión en los últimos 2 cuatrimestres) todavía es una propuesta.</span></div>';
    var fun = chartCard('fun', 'Embudo de cohorte', DEF2.funnel, 3, {
      kind: 'funnel', data: FUNNEL.map(function (f) { return { name: f[0], v: f[1], label: f[1] + ' · ' + pc(f[1], 641) }; }), aria: 'Embudo: ' + FUNNEL.map(function (f) { return f[0] + ' ' + f[1]; }).join(', '),
      table: tbl(['Etapa', 'Alumnos', 'Sobre ingresantes'], FUNNEL.map(function (f) { return '<tr><td>' + f[0] + '</td><td class="num">' + f[1] + '</td><td class="num">' + pc(f[1], 641) + '</td></tr>'; }).join(''), 360)
    });
    var stats = '<div class="stats"><div><span>Mediana</span><b class="num">38 meses</b></div><div><span>Percentil 25</span><b class="num">35 meses</b></div><div><span>Percentil 75</span><b class="num">43 meses</b></div><div><span>Duración del plan</span><b class="num">36 meses</b></div></div>';
    var tte = chartCard('tte', 'Tiempo a egreso', DEF2.time, 3, {
      kind: 'hist', pre: stats, data: TTE.map(function (t) { return { name: t[0], v: t[1] }; }), aria: 'Distribución de egresados por meses hasta el egreso',
      table: tbl(['Meses hasta egresar', 'Egresados'], TTE.map(function (t) { return '<tr><td>' + t[0] + '</td><td class="num">' + t[1] + '</td></tr>'; }).join(''), 320)
    });
    return warn + ret + '<div class="two">' + fun + tte + '</div>';
  }
  function subjectCharts() {
    var ss = SUBJ.filter(function (s) { return allowed().indexOf(s.c) >= 0 && (!S.career || S.career === s.c); });
    if (!ss.length) return noCard('searchx', 'Sin materias para estos filtros', 'No hay cursadas de esa carrera en el período.');
    var byRate = ss.slice().sort(function (a, b) { return a.ap / a.ins - b.ap / b.ins; });
    var tone = function (r) { return r >= 75 ? 'success' : r >= 60 ? 'warning' : 'danger'; };
    var a1table = tbl(['Materia', 'Inscriptos', 'Aprobados', 'Desaprobados', 'Abandonos', 'Tasa de aprobación'], byRate.map(function (s) { var r = s.ap / s.ins * 100; return '<tr><td><div class="who"><b>' + esc(s.n) + '</b><span>' + esc(CAREERS[s.c].short) + '</span></div></td><td class="num">' + s.ins + '</td><td class="num">' + s.ap + '</td><td class="num">' + s.de + '</td><td class="num">' + s.ab + '</td><td><span class="pill ' + tone(r) + ' num">' + fmt(r) + ' %</span></td></tr>'; }).join(''), 720);
    var a1 = '<div class="card"><div class="list-meta"><h2 class="sec-h">Aprobación por materia' + tip(DEF2.a1, 'aprobación por materia') + '</h2>' + tag(2) + '</div><div class="tbl-wrap" style="display:block">' + a1table + '</div></div>';
    var bn = ss.slice().sort(function (a, b) { return (b.de + b.ab) / b.ins - (a.de + a.ab) / a.ins; }).slice(0, 6);
    var a2 = chartCard('bot', 'Cuellos de botella', DEF2.a2, 2, {
      kind: 'bottle', data: bn.map(function (s) { return { name: s.n + (s.corr ? ' · correlativa de ' + s.corr : ''), des: Math.round(s.de / s.ins * 1000) / 10, ab: Math.round(s.ab / s.ins * 1000) / 10 }; }), aria: 'Barras horizontales: materias con más desaprobación y abandono',
      legend: '<span><i style="background:var(--warning)"></i>Desaprobados</span><span><i style="background:var(--danger)"></i>Abandonos</span>',
      table: tbl(['Materia', 'Desaprobados', 'Abandonos', 'Total', 'Correlativa de'], bn.map(function (s) { return '<tr><td>' + esc(s.n) + '</td><td class="num">' + pc(s.de, s.ins) + '</td><td class="num">' + pc(s.ab, s.ins) + '</td><td class="num"><b>' + pc(s.de + s.ab, s.ins) + '</b></td><td>' + (s.corr ? s.corr + ' materias' : 'Ninguna') + '</td></tr>'; }).join(''), 560)
    });
    return a2 + a1;
  }

  function mountCharts() {
    var R = window.Recharts, Re = window.React, RD = window.ReactDOM, reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    S.roots = [];
    document.querySelectorAll('[data-chart]').forEach(function (el) {
      var o = CH[el.dataset.chart], ok = false;
      if (R && Re && RD && R.BarChart) {
        try {
          var h = Re.createElement, tick = { fill: 'var(--ink-soft)', fontSize: 12 }, ax = { stroke: 'var(--border)', tick: tick }, anim = { isAnimationActive: !reduced, animationDuration: 700 };
          var tt = h(R.Tooltip, { cursor: { fill: 'var(--row-hover)' }, contentStyle: { background: 'var(--dialog-bg)', border: '1px solid var(--border)', borderRadius: 8, color: 'var(--ink)', fontSize: 12 }, itemStyle: { color: 'var(--ink-soft)' }, labelStyle: { color: 'var(--ink)', fontWeight: 600 } });
          var grid = function (hz) { return h(R.CartesianGrid, { stroke: 'var(--border)', horizontal: hz, vertical: !hz }); };
          var chart;
          if (o.kind === 'line') chart = h(R.LineChart, { data: o.data, margin: { left: 0, right: 16, top: 8, bottom: 0 } }, grid(true), h(R.XAxis, Object.assign({ dataKey: 'c' }, ax)), h(R.YAxis, Object.assign({ domain: [40, 100], tickFormatter: function (v) { return v + ' %'; }, width: 48 }, ax)), h(R.Tooltip, { formatter: function (v) { return fmt(v) + ' %'; }, contentStyle: { background: 'var(--dialog-bg)', border: '1px solid var(--border)', borderRadius: 8, fontSize: 12 }, labelStyle: { color: 'var(--ink)', fontWeight: 600 } }), o.cohs.map(function (c) { return h(R.Line, Object.assign({ key: c.y, type: 'monotone', dataKey: 'y' + c.y, name: 'Cohorte ' + c.y, stroke: LINE_COLORS[COH.indexOf(c)], strokeWidth: 2, dot: { r: 3 }, connectNulls: false }, anim)); }));
          else if (o.kind === 'hist') chart = h(R.BarChart, { data: o.data, margin: { left: 0, right: 16, top: 8, bottom: 0 } }, grid(true), h(R.XAxis, Object.assign({ dataKey: 'name' }, ax)), h(R.YAxis, Object.assign({ allowDecimals: false, width: 32 }, ax)), tt, h(R.ReferenceLine, { x: '34–36', stroke: 'var(--ink-soft)', strokeDasharray: '4 4', label: { value: 'Plan: 36 meses', fill: 'var(--ink-soft)', fontSize: 11, position: 'top' } }), h(R.Bar, Object.assign({ dataKey: 'v', name: 'Egresados', fill: 'var(--accent)', radius: [4, 4, 0, 0] }, anim)));
          else if (o.kind === 'funnel') chart = h(R.BarChart, { data: o.data, layout: 'vertical', margin: { left: 0, right: 84, top: 4, bottom: 0 }, barCategoryGap: '24%' }, grid(false), h(R.XAxis, Object.assign({ type: 'number', hide: true }, ax)), h(R.YAxis, Object.assign({ type: 'category', dataKey: 'name', width: 150, tickLine: false }, ax)), tt, h(R.Bar, Object.assign({ dataKey: 'v', name: 'Alumnos', fill: 'var(--accent)', radius: [0, 4, 4, 0] }, anim), h(R.LabelList, { dataKey: 'label', position: 'right', fill: 'var(--ink-soft)', fontSize: 12 })));
          else if (o.kind === 'bottle') chart = h(R.BarChart, { data: o.data, layout: 'vertical', margin: { left: 0, right: 16, top: 4, bottom: 0 }, barCategoryGap: '28%' }, grid(false), h(R.XAxis, Object.assign({ type: 'number', tickFormatter: function (v) { return v + ' %'; } }, ax)), h(R.YAxis, Object.assign({ type: 'category', dataKey: 'name', width: 170, tickLine: false }, ax)), h(R.Tooltip, { formatter: function (v) { return fmt(v) + ' %'; }, cursor: { fill: 'var(--row-hover)' }, contentStyle: { background: 'var(--dialog-bg)', border: '1px solid var(--border)', borderRadius: 8, fontSize: 12 } }), h(R.Bar, Object.assign({ dataKey: 'des', name: 'Desaprobados', stackId: 'b', fill: 'var(--warning)' }, anim)), h(R.Bar, Object.assign({ dataKey: 'ab', name: 'Abandonos', stackId: 'b', fill: 'var(--danger)', radius: [0, 4, 4, 0] }, anim)));
          else chart = h(R.BarChart, { data: o.data, layout: 'vertical', margin: { left: 0, right: 16, top: 4, bottom: 0 }, barCategoryGap: '28%' }, grid(false), h(R.XAxis, Object.assign({ type: 'number', allowDecimals: false }, ax)), h(R.YAxis, Object.assign({ type: 'category', dataKey: 'name', width: 104, tickLine: false }, ax)), tt, h(R.Bar, Object.assign({ dataKey: 'near', name: 'Cerca del máximo', stackId: 'r', fill: 'var(--warning)' }, anim)), h(R.Bar, Object.assign({ dataKey: 'over', name: 'Superó el máximo', stackId: 'r', fill: 'var(--danger)', radius: [0, 4, 4, 0] }, anim)));
          var root = RD.createRoot(el); S.roots.push(root);
          root.render(h(R.ResponsiveContainer, { width: '100%', height: 260 }, chart)); ok = true;
        } catch (e) { ok = false; }
      }
      if (ok) return;
      if (o.kind === 'stack' || o.kind === 'bottle') {
        var mx = Math.max.apply(null, o.data.map(function (d) { return o.kind === 'stack' ? d.total : d.des + d.ab; })) || 1;
        el.innerHTML = o.data.map(function (d) { var a = o.kind === 'stack' ? d.near : d.des, b = o.kind === 'stack' ? d.over : d.ab; return '<div class="fb-row"><span>' + esc(d.name) + '</span><div class="fb-bar"><i style="width:' + (a / mx * 100) + '%;background:var(--warning)"></i><i style="width:' + (b / mx * 100) + '%;background:var(--danger)"></i></div><b class="num">' + fmt(a + b).replace(',0', '') + '</b></div>'; }).join('');
      } else if (o.kind === 'funnel' || o.kind === 'hist') {
        var m2 = Math.max.apply(null, o.data.map(function (d) { return d.v; }));
        el.innerHTML = o.data.map(function (d) { return '<div class="fb-row"><span>' + esc(d.name) + '</span><div class="fb-bar"><i style="width:' + (d.v / m2 * 100) + '%;background:var(--accent)"></i></div><b class="num">' + d.v + '</b></div>'; }).join('');
      } else { el.innerHTML = '<div class="tbl-wrap" style="display:block">' + o.table + '</div>'; }
    });
  }

  function filtersBar() {
    return '<div class="card filters f3">' + field('career', 'Carrera', options(careerOpts(), S.career, 'Todas las carreras')) + field('cohort', 'Cohorte', options([[2026, '2026'], [2025, '2025'], [2024, '2024'], [2023, '2023'], [2022, '2022'], [2021, '2021'], [2020, '2020'], [2019, '2019']], S.cohort, 'Todas las cohortes')) + field('period', 'Período', options([['2026', 'Año lectivo 2026'], ['2025', 'Año lectivo 2025'], ['2024', 'Año lectivo 2024'], ['2021', 'Año lectivo 2021'], ['all', 'Todo el historial']], S.period)) + '</div>';
  }
  function summaryView() {
    var out = head('Analítica', true) + filtersBar();
    if (S.st === 'loading') return out + skeletonCards();
    if (S.st === 'error') return out + errorBlock();
    if (S.st === 'forbidden') return forbiddenBlock();
    var rows = filtered(false);
    if (S.view === 'cohorts') return out + (S.st === 'empty' ? noCard('searchx', 'Sin cohortes para estos filtros', 'No hay ingresantes con datos de cursada.') : S.st === 'nodata' ? noCard('db', 'Sin datos suficientes', 'Todavía no hay cohortes con un cuatrimestre cerrado.') : cohortCharts());
    if (S.view === 'subjects') return out + (S.st === 'empty' ? noCard('searchx', 'Sin materias para estos filtros', 'No hay cursadas en el período.') : S.st === 'nodata' ? noCard('db', 'Sin datos suficientes', 'Todavía no hay notas cargadas para calcular la aprobación.') : subjectCharts());
    var chart = S.st === 'nodata' ? noCard('db', 'Sin datos suficientes', 'Todavía no hay asistencias cargadas para calcular el riesgo.') : !rows.length ? noCard('check', 'Sin alumnos en riesgo', 'Ninguna inscripción supera el 80 % del máximo de ausencias.') : riskByCareer(rows);
    return out + kpiCards(rows) + chart;
  }
  function r2Card() {
    var rows = R2ROWS.map(function (r) { return '<tr><td><div class="who"><b>' + esc(r[0]) + '</b><span>' + esc(CAREERS[r[1]].short) + '</span></div></td><td style="white-space:normal"><div class="chips">' + r[2].map(function (s) { return '<span class="pill ' + (s === 'mora' ? 'neutral' : 'warning') + '">' + SIG[s] + '</span>'; }).join('') + '</div></td><td class="num"><b>' + r[2].length + '</b></td></tr>'; }).join('');
    return '<div class="card"><div class="list-meta"><h2 class="sec-h">Riesgo combinado' + tip(DEF2.r2, 'riesgo combinado') + '</h2>' + tag(3) + '<span class="pill neutral num">41 alumnos con 2 o más señales</span><span class="pill neutral">Mora: Facturación encendida</span></div><div class="tbl-wrap" style="display:block"><table style="min-width:560px"><colgroup><col style="width:32%"><col style="width:56%"><col style="width:12%"></colgroup><thead><tr><th>Alumno</th><th>Señales</th><th>Cantidad</th></tr></thead><tbody>' + rows + '</tbody></table></div></div>';
  }

  function sortRows(rows) {
    var k = S.sortKey, d = S.sortDir;
    return rows.slice().sort(function (a, b) {
      var x = k === 'name' ? a.name : k === 'subject' ? a.subject : k === 'last' ? a.last.getTime() : a[k], y = k === 'name' ? b.name : k === 'subject' ? b.subject : k === 'last' ? b.last.getTime() : b[k];
      return (x < y ? -1 : x > y ? 1 : 0) * d;
    });
  }
  function th(key, label, w) { var on = S.sortKey === key; return '<th style="width:' + w + '" aria-sort="' + (on ? (S.sortDir > 0 ? 'ascending' : 'descending') : 'none') + '"><button data-a="sort" data-k="' + key + '">' + label + ic(on ? (S.sortDir > 0 ? 'sortu' : 'sortd') : 'sort') + '</button></th>'; }
  function pctPill(r) { var over = r.pct >= r.max; return '<span class="pill ' + (over ? 'danger' : 'warning') + ' num">' + (over ? ic('warn') : '') + fmt(r.pct) + ' %</span>'; }

  function segmentBar(rows) {
    var chips = [];
    chips.push('<span class="pill accent">' + (S.career ? esc(CAREERS[S.career].short) : S.role === 'prec' ? 'Mis carreras' : 'Todas las carreras') + '</span>');
    chips.push('<span class="pill accent">' + (S.subject ? esc(S.subject) : 'Todas las materias') + '</span>');
    chips.push('<span class="pill neutral num">' + distinct(rows) + ' alumnos · ' + rows.length + ' inscripciones</span>');
    return '<div class="segment" role="region" aria-label="Segmento para campaña de contacto"><div class="who2"><span class="lbl">Segmento para contactar</span><div class="chips">' + chips.join('') + '</div></div><button class="btn primary" data-a="campaign">' + ic('mega') + 'Crear campaña</button></div>';
  }

  function riskView() {
    var withTabs = S.role === 'director';
    var out = head(withTabs ? 'Analítica' : 'Alumnos en riesgo', withTabs);
    var subjects = [];
    allowed().forEach(function (c) { if (!S.career || S.career === c) SUBJECTS[c].forEach(function (s) { subjects.push([s[0], s[0] + (S.career ? '' : ' · ' + CAREERS[c].short)]); }); });
    var active = S.career || S.subject;
    out += '<div class="card filters f2">' + field('career', 'Carrera', options(careerOpts(), S.career, S.role === 'prec' ? 'Todas mis carreras' : 'Todas las carreras')) + field('subject', 'Materia', options(subjects, S.subject, 'Todas las materias')) + '<div class="toolbar-actions">' + (active ? '<button class="btn ghost" data-a="clear">Limpiar filtros</button>' : '') + '<button class="btn outline" data-a="export" ' + (S.st === 'ok' ? '' : 'disabled') + '>' + ic('download') + 'Exportar</button></div></div>';
    if (S.st === 'loading') return out + '<div class="card"><div style="padding:16px;display:grid;gap:10px">' + [1, 2, 3, 4, 5].map(function () { return '<div class="sk" style="height:44px"></div>'; }).join('') + '</div></div>';
    if (S.st === 'error') return out + errorBlock();
    if (S.st === 'forbidden') return forbiddenBlock();
    if (S.st === 'nodata') return out + '<div class="card state"><div class="ico">' + ic('db') + '</div><h3>Sin datos suficientes</h3><p>Todavía no hay asistencias cargadas para calcular el riesgo. No es lo mismo que no tener alumnos en riesgo.</p></div>';
    var rows = filtered(true);
    if (!rows.length) {
      if (S.st === 'empty') return out + '<div class="card state"><div class="ico ok">' + ic('check') + '</div><h3>Nadie en riesgo de asistencia</h3><p>Ninguna inscripción activa supera el 80 % del máximo de ausencias permitido.</p></div>';
      return out + '<div class="card state"><div class="ico">' + ic('searchx') + '</div><h3>Sin resultados con estos filtros</h3><p>No hay inscripciones en riesgo para esa combinación.</p><button class="btn outline" data-a="clear">Limpiar filtros</button></div>';
    }
    var sorted = sortRows(rows), pages = Math.ceil(sorted.length / PER_PAGE); if (S.page >= pages) S.page = pages - 1;
    var slice = sorted.slice(S.page * PER_PAGE, S.page * PER_PAGE + PER_PAGE);
    var tbl = '<div class="tbl-wrap"><table><colgroup><col style="width:25%"><col style="width:25%"><col style="width:16%"><col style="width:16%"><col style="width:18%"></colgroup><thead><tr>' + th('name', 'Alumno', '25%') + th('subject', 'Materia', '25%') + th('pct', 'Ausencias', '16%') + th('max', 'Máximo permitido', '16%') + th('last', 'Última asistencia', '18%') + '</tr></thead><tbody>' + slice.map(function (r) {
      return '<tr><td><div class="who"><b>' + esc(r.name) + '</b><span>' + esc(r.leg) + ' · ' + esc(CAREERS[r.career].short) + '</span></div></td><td>' + esc(r.subject) + '</td><td>' + pctPill(r) + '</td><td class="num">' + fmt(r.max) + ' %</td><td class="num">' + fmtDate(r.last) + '<span class="sub-date">' + ago(r.last) + '</span></td></tr>';
    }).join('') + '</tbody></table></div>';
    var cards = '<div class="cards-list">' + slice.map(function (r) {
      return '<div class="rcard"><div class="rtop"><div class="who"><b>' + esc(r.name) + '</b><span>' + esc(r.leg) + '</span></div>' + pctPill(r) + '</div><div>' + esc(r.subject) + '<span class="sub-date">' + esc(CAREERS[r.career].short) + '</span></div><dl><div><dt>Máximo permitido</dt><dd class="num">' + fmt(r.max) + ' %</dd></div><div><dt>Última asistencia</dt><dd class="num">' + fmtDate(r.last) + '</dd></div></dl></div>';
    }).join('') + '</div>';
    var pager = '<div class="pager"><span class="num">Mostrando ' + (S.page * PER_PAGE + 1) + ' a ' + Math.min(sorted.length, (S.page + 1) * PER_PAGE) + ' de ' + sorted.length + '</span><span><button class="btn outline sm" data-a="prev" ' + (S.page === 0 ? 'disabled' : '') + '>Anterior</button> <button class="btn outline sm" data-a="next" ' + (S.page >= pages - 1 ? 'disabled' : '') + '>Siguiente</button></span></div>';
    var meta = '<div class="list-meta"><span>Ausencias sobre el 80 % del máximo, ordenadas de mayor a menor</span><span class="pill neutral">3 inscripciones sin evaluar</span>' + tip(UNEVAL, 'inscripciones sin evaluar') + '</div>';
    return out + '<div class="card">' + meta + tbl + cards + pager + '</div>' + (withTabs ? r2Card() : '') + segmentBar(rows);
  }

  function navHtml() {
    var items = S.role === 'director' ? [['home', 'Inicio'], ['stamp', 'Aprobaciones'], ['chart', 'Analítica', 1], ['card', 'Facturación'], ['users', 'Personal']] : [['home', 'Inicio'], ['users', 'Alumnos'], ['warn', 'Alumnos en riesgo', 1], ['cal', 'Calendario']];
    return '<div class="brand"><b>AB</b>Instituto Agustina Bermejo</div><nav class="nav" aria-label="Principal">' + items.map(function (i) { return '<a href="#" onclick="return false" ' + (i[2] ? 'aria-current="page"' : '') + '>' + ic(i[0]) + i[1] + '</a>'; }).join('') + '</nav>';
  }

  function render() {
    var focusId = document.activeElement && document.activeElement.id;
    (S.roots || []).forEach(function (r) { try { r.unmount(); } catch (e) {} }); S.roots = []; CH = {};
    if (S.role !== 'director') S.view = 'risk';
    $('side').innerHTML = navHtml(); $('sheet').innerHTML = navHtml();
    $('who-role').textContent = ROLES[S.role];
    $('page').innerHTML = S.view === 'risk' ? riskView() : summaryView();
    mountCharts();
    if (S.st === 'ok' || S.st === 'empty') countUp();
    if (focusId && $(focusId)) $(focusId).focus();
    mockBar();
  }
  function countUp() {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    document.querySelectorAll('[data-count]').forEach(function (el) {
      var target = +el.dataset.count, small = el.querySelector('small'), t0 = performance.now(), node = el.firstChild;
      (function step(t) { var p = Math.min(1, (t - t0) / 700), v = Math.round(target * (1 - Math.pow(1 - p, 3))); node.nodeValue = String(v); if (p < 1) requestAnimationFrame(step); })(t0);
    });
  }

  function segBtns(id, list, cur, attr) {
    $(id).innerHTML = list.map(function (o) { return '<button type="button" aria-pressed="' + (o[0] === cur) + '" data-' + attr + '="' + o[0] + '">' + o[1] + '</button>'; }).join('');
  }
  function mockBar() {
    segBtns('seg-role', Object.keys(ROLES).map(function (k) { return [k, ROLES[k]]; }), S.role, 'role');
    segBtns('seg-state', STATES, S.st, 'state');
    segBtns('seg-width', [['desktop', 'Escritorio'], ['mobile', 'Móvil']], S.width, 'pick-width');
    segBtns('seg-theme', [['system', 'Sistema'], ['light', 'Claro'], ['dark', 'Oscuro']], S.theme, 'pick-theme');
  }

  function toast(msg) { var t = $('toast'); t.textContent = msg; t.classList.add('show'); clearTimeout(toast.t); toast.t = setTimeout(function () { t.classList.remove('show'); }, 2800); }

  var pop = $('pop'), popFor = null;
  function openTip(btn) {
    pop.innerHTML = '<strong>' + btn.dataset.tipTitle + '</strong>' + btn.dataset.tipText;
    pop.classList.add('open'); popFor = btn;
    var r = btn.getBoundingClientRect(), w = pop.offsetWidth, left = Math.max(12, Math.min(r.left + r.width / 2 - w / 2, window.innerWidth - w - 12));
    var top = r.bottom + 6; if (top + pop.offsetHeight > window.innerHeight - 8) top = Math.max(8, r.top - pop.offsetHeight - 6);
    pop.style.left = left + 'px'; pop.style.top = top + 'px';
    btn.setAttribute('aria-describedby', 'pop');
  }
  function closeTip() { pop.classList.remove('open'); if (popFor) popFor.removeAttribute('aria-describedby'); popFor = null; }

  document.addEventListener('click', function (e) {
    var tb = e.target.closest('.tip');
    if (tb) { e.stopPropagation(); e.preventDefault(); popFor === tb ? closeTip() : openTip(tb); return; }
    closeTip();
    var el = e.target.closest('[data-role],[data-state],[data-pick-width],[data-pick-theme],[data-a]'); if (!el) return;
    var d = el.dataset;
    if (d.role) { S.role = d.role; S.career = ''; S.subject = ''; S.cohort = ''; S.page = 0; S.view = d.role === 'director' ? 'summary' : 'risk'; }
    else if (d.state) { S.st = d.state; S.page = 0; }
    else if (d.pickWidth) { S.width = d.pickWidth; $('frame').dataset.width = d.pickWidth; }
    else if (d.pickTheme) { S.theme = d.pickTheme; if (d.pickTheme === 'system') document.documentElement.removeAttribute('data-theme'); else document.documentElement.setAttribute('data-theme', d.pickTheme); }
    else if (d.a === 'tab') { S.view = d.v; S.page = 0; }
    else if (d.a === 'go-risk') { S.view = 'risk'; S.page = 0; }
    else if (d.a === 'go-risk-nav') { S.role = 'admin'; S.view = 'risk'; S.st = 'ok'; }
    else if (d.a === 'retry') { S.st = 'loading'; render(); setTimeout(function () { S.st = 'ok'; render(); }, 900); return; }
    else if (d.a === 'toggle-table') S.tbl[d.id] = !S.tbl[d.id];
    else if (d.a === 'sort') { if (S.sortKey === d.k) S.sortDir *= -1; else { S.sortKey = d.k; S.sortDir = d.k === 'name' || d.k === 'subject' ? 1 : -1; } S.page = 0; }
    else if (d.a === 'prev') S.page--; else if (d.a === 'next') S.page++;
    else if (d.a === 'clear') { S.career = ''; S.subject = ''; S.page = 0; }
    else if (d.a === 'export') { toast('Se exportó la lista: ' + filtered(true).length + ' filas, con los filtros aplicados'); return; }
    else if (d.a === 'campaign') { toast('Segmento listo: ' + distinct(filtered(true)) + ' alumnos. La campaña se arma en otra épica.'); return; }
    render();
  });
  document.addEventListener('change', function (e) {
    var f = e.target.dataset && e.target.dataset.f; if (!f) return;
    S[f] = e.target.value; S.page = 0;
    if (f === 'career') S.subject = '';
    render();
  });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') { closeTip(); $('drawer').classList.remove('open'); } });
  window.addEventListener('resize', closeTip);
  $('hamb').addEventListener('click', function () { $('drawer').classList.add('open'); });
  $('drawer').addEventListener('click', function (e) { if (e.target === $('drawer')) $('drawer').classList.remove('open'); });

  render();
})();
</script>

</body></html>
```
