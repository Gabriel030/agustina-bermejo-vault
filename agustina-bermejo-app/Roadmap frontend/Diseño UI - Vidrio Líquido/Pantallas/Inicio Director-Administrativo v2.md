---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Inicio
rol: Director, Administrativo
archivo original: Inicio Director-Administrativo v2.html
artifact: https://claude.ai/artifact/TMseXYhMo9hk3L2p7qSy5T
diseño: Dirección B
estado: mockup aprobado
fecha: 2026-11-18
---

# Inicio Director/Administrativo v2

Mockup aprobado de la pantalla de inicio del Director y del Administrativo.

Enlace al mockup: https://claude.ai/artifact/TMseXYhMo9hk3L2p7qSy5T

## HTML del mockup

```html
<!doctype html><html><head><meta charset=utf8><meta name=viewport content="width=device-width,initial-scale=1,viewport-fit=cover"><style>:root{color-scheme:light;box-sizing:border-box;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}html{scroll-padding-top:env(safe-area-inset-top,0px)}body{margin:0;padding:0;font:14px -apple-system,BlinkMacSystemFont,sans-serif;background:#fff;color:#000}img{max-width:100%}[hidden]:not([hidden=until-found i]){display:none!important}</style></head><body>
<title>Inicio del Director y Administrativo</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap">
<style>
/* Layout: barra de controles del mockup arriba, marco de la app (escritorio o móvil) con shell de dirección B y grilla de tarjetas por urgencia. */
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
  --row-hover: oklch(96.5% 0.006 258);
  --sh-overlay: 0 8px 24px -8px oklch(23% 0.024 274 / 0.18);
  --btn-hover: color-mix(in oklch, var(--accent) 88%, black);
  --r-ctl: 0.5rem; --r-card: 0.75rem; --r-sm: 0.375rem;
  --font-sans: 'Manrope', system-ui, sans-serif;
  --font-heading: 'Sora', system-ui, sans-serif;
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme="light"]) {
    --bg1: oklch(19.2% 0.015 272); --surface: oklch(23.2% 0.020 272); --table-head: oklch(27.0% 0.023 270);
    --border: oklch(32.6% 0.026 270); --ink: oklch(94.9% 0.008 271); --ink-soft: oklch(78.7% 0.023 272);
    --ink-faint: oklch(67.1% 0.029 272); --accent: oklch(76.9% 0.104 218); --accent-soft: oklch(30.0% 0.037 222);
    --on-accent: oklch(19.2% 0.015 272); --success: oklch(76.1% 0.135 157); --success-bg: oklch(28.3% 0.045 154);
    --success-ink: oklch(76.1% 0.135 157); --warning: oklch(79.4% 0.134 81); --warning-bg: oklch(29.1% 0.041 85);
    --warning-ink: oklch(79.4% 0.134 81); --danger: oklch(74.0% 0.126 28); --danger-bg: oklch(27.0% 0.046 27);
    --danger-ink: oklch(74.0% 0.126 28); --neutral-bg: oklch(28.6% 0.023 271); --neutral-ink: oklch(78.7% 0.023 272);
    --row-hover: oklch(26.0% 0.021 271); --sh-overlay: 0 8px 24px -8px rgb(0 0 0 / 0.5);
    --btn-hover: color-mix(in oklch, var(--accent) 90%, white); color-scheme: dark;
  }
}
:root[data-theme="dark"] {
  --bg1: oklch(19.2% 0.015 272); --surface: oklch(23.2% 0.020 272); --table-head: oklch(27.0% 0.023 270);
  --border: oklch(32.6% 0.026 270); --ink: oklch(94.9% 0.008 271); --ink-soft: oklch(78.7% 0.023 272);
  --ink-faint: oklch(67.1% 0.029 272); --accent: oklch(76.9% 0.104 218); --accent-soft: oklch(30.0% 0.037 222);
  --on-accent: oklch(19.2% 0.015 272); --success: oklch(76.1% 0.135 157); --success-bg: oklch(28.3% 0.045 154);
  --success-ink: oklch(76.1% 0.135 157); --warning: oklch(79.4% 0.134 81); --warning-bg: oklch(29.1% 0.041 85);
  --warning-ink: oklch(79.4% 0.134 81); --danger: oklch(74.0% 0.126 28); --danger-bg: oklch(27.0% 0.046 27);
  --danger-ink: oklch(74.0% 0.126 28); --neutral-bg: oklch(28.6% 0.023 271); --neutral-ink: oklch(78.7% 0.023 272);
  --row-hover: oklch(26.0% 0.021 271); --sh-overlay: 0 8px 24px -8px rgb(0 0 0 / 0.5);
  --btn-hover: color-mix(in oklch, var(--accent) 90%, white); color-scheme: dark;
}
* { box-sizing: border-box; }
body { background: var(--bg1); color: var(--ink); font-family: var(--font-sans); font-size: 14px; line-height: 1.45; padding-inline: max(16px, env(safe-area-inset-left, 0px)) max(16px, env(safe-area-inset-right, 0px)); padding-block: 16px 48px; }
svg { width: 1em; height: 1em; fill: none; stroke: currentColor; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; flex: none; }
button { font: inherit; color: inherit; cursor: pointer; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
.tabular { font-variant-numeric: tabular-nums; }

.bar { max-width: 1180px; margin: 0 auto 16px; display: flex; flex-wrap: wrap; gap: 12px 20px; align-items: center; }
.bar h1 { font: 700 15px var(--font-heading); margin: 0; flex-basis: 100%; }
.grp { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; min-width: 0; }
.grp > span { font-size: 11px; font-weight: 700; letter-spacing: .05em; text-transform: uppercase; color: var(--ink-faint); }
.seg { display: inline-flex; flex-wrap: wrap; gap: 2px; padding: 2px; background: var(--neutral-bg); border-radius: var(--r-ctl); }
.seg button { min-height: 36px; padding: 0 12px; border: 0; background: transparent; border-radius: var(--r-sm); font-size: 13px; font-weight: 600; color: var(--ink-soft); }
.seg button[aria-pressed="true"], .seg button[aria-selected="true"] { background: var(--accent); color: var(--on-accent); }

.stage { max-width: 1180px; margin: 0 auto; }
.frame { container: frame / inline-size; background: var(--bg1); border: 1px solid var(--border); border-radius: var(--r-card); overflow: hidden; position: relative; }
.stage.mobile .frame { max-width: 390px; margin: 0 auto; border-radius: 28px; border-width: 6px; }
.shell { display: flex; min-height: 640px; }
.side { display: none; width: 220px; flex: none; background: var(--surface); border-right: 1px solid var(--border); padding: 16px 12px; flex-direction: column; gap: 4px; }
.side .brand { font: 700 15px var(--font-heading); padding: 4px 10px 14px; }
.side a, .tophead .menu { display: flex; align-items: center; gap: 10px; min-height: 40px; padding: 0 10px; border-radius: var(--r-ctl); color: var(--ink-soft); text-decoration: none; font-weight: 600; font-size: 13.5px; }
.side a[aria-current="page"] { background: var(--accent-soft); color: var(--accent); }
.side .grplabel { font-size: 11px; font-weight: 700; letter-spacing: .05em; text-transform: uppercase; color: var(--ink-faint); padding: 12px 10px 4px; }
@container frame (min-width: 900px) { .side { display: flex; } .tophead { display: none !important; } }
.col { flex: 1; min-width: 0; display: flex; flex-direction: column; }
.tophead { display: flex; align-items: center; justify-content: space-between; padding: 8px 12px; background: var(--surface); border-bottom: 1px solid var(--border); font: 700 14px var(--font-heading); }
.tophead .menu { width: 44px; min-height: 44px; justify-content: center; padding: 0; font-size: 20px; }
main { container: main / inline-size; padding: 20px 16px 28px; display: flex; flex-direction: column; gap: 16px; }
@container main (min-width: 700px) { main { padding: 24px 24px 32px; } }

.ph { display: flex; flex-wrap: wrap; align-items: flex-end; justify-content: space-between; gap: 12px; }
.ph h2 { font: 600 22px/1.2 var(--font-heading); margin: 0; text-wrap: balance; }
.ph p { margin: 2px 0 0; color: var(--ink-faint); font-weight: 500; font-size: 13.5px; display: flex; align-items: center; gap: 6px; flex-wrap: wrap; }
.btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 40px; padding: 0 16px; border: 1px solid color-mix(in oklch, var(--accent) 78%, black); border-radius: var(--r-ctl); background: var(--accent); color: var(--on-accent); font-weight: 600; font-size: 13.5px; text-decoration: none; }
.btn:hover { background: var(--btn-hover); }
@container main (max-width: 520px) { .ph .btn { width: 100%; min-height: 44px; } }
.btn-text { display: inline-flex; align-items: center; gap: 6px; min-height: 44px; padding: 0 8px; border: 0; background: none; color: var(--accent); font-weight: 700; font-size: 13.5px; border-radius: var(--r-ctl); }
.btn-text:hover { background: var(--accent-soft); }

.pill { display: inline-flex; align-items: center; gap: 6px; padding: 2px 10px; border-radius: 999px; font-size: 12px; font-weight: 700; white-space: nowrap; }
.pill::before { content: ''; width: 6px; height: 6px; border-radius: 50%; background: currentColor; }
.pill.danger { background: var(--danger-bg); color: var(--danger-ink); }
.pill.warning { background: var(--warning-bg); color: var(--warning-ink); }
.pill.success { background: var(--success-bg); color: var(--success-ink); }
.pill.neutral { background: var(--neutral-bg); color: var(--neutral-ink); }
.pill.accent { background: var(--accent-soft); color: var(--accent); }

.grid { display: grid; grid-template-columns: 1fr; gap: 16px; }
@container main (min-width: 560px) { .grid { grid-template-columns: repeat(2, 1fr); grid-auto-rows: 1fr; } .span2 { grid-column: span 2; } }
@container main (min-width: 860px) { .grid { grid-template-columns: repeat(3, 1fr); } }
.task { position: relative; display: grid; grid-template-columns: auto minmax(0, 1fr) auto; column-gap: 12px; align-items: start; min-width: 0; padding: 18px; background: var(--surface); border: 1px solid var(--border); border-radius: var(--r-card); transition: border-color .15s; }
.task:hover:not(.static) { border-color: var(--accent); }
.task:focus-within { border-color: var(--accent); }
.ico { width: 36px; height: 36px; border-radius: var(--r-ctl); display: grid; place-items: center; font-size: 18px; background: var(--neutral-bg); color: var(--neutral-ink); }
.t-danger .ico { background: var(--danger-bg); color: var(--danger-ink); }
.t-warning .ico { background: var(--warning-bg); color: var(--warning-ink); }
.t-accent .ico { background: var(--accent-soft); color: var(--accent); }
.tb { display: flex; flex-direction: column; gap: 8px; min-width: 0; }
.tb h3 { margin: 0; min-height: 36px; display: flex; align-items: center; font: 600 15px/1.25 var(--font-heading); text-wrap: balance; }
.tb h3 a { color: inherit; text-decoration: none; }
.tb h3 a::after { content: ''; position: absolute; inset: 0; border-radius: var(--r-card); }
.tb h3 a:focus-visible { outline: none; }
.nl { position: relative; display: flex; align-items: baseline; gap: 6px; margin-top: -2px; min-height: 32px; }
.num { font: 600 30px/1 var(--font-heading); font-variant-numeric: tabular-nums; }
.unit { font-size: 13px; color: var(--ink-faint); }
.age { display: flex; align-items: center; gap: 6px; font-size: 12.5px; font-weight: 600; color: var(--ink-faint); }
.age::before { content: ''; width: 6px; height: 6px; border-radius: 50%; background: currentColor; flex: none; }
.t-danger .age { color: var(--danger-ink); }
.t-warning .age { color: var(--warning-ink); }
.tr { display: flex; align-items: center; height: 36px; color: var(--ink-faint); gap: 2px; }
.tr > svg { font-size: 18px; }
.tip { position: relative; z-index: 2; width: 36px; height: 36px; padding: 0; display: grid; place-items: center; color: var(--ink-faint); border-radius: var(--r-ctl); cursor: help; }
.tip svg { font-size: 16px; }
.tip:hover { color: var(--ink); }
.nl .tip { position: absolute; right: -6px; top: -2px; }
.age { white-space: nowrap; }
.tipbox { position: absolute; z-index: 5; top: calc(100% + 2px); right: 0; width: 230px; padding: 10px 12px; border-radius: var(--r-ctl); background: var(--ink); color: var(--bg1); font-size: 12.5px; font-weight: 500; line-height: 1.4; box-shadow: var(--sh-overlay); display: none; text-align: left; }
.tip:hover .tipbox, .tip.open .tipbox { display: block; }
.tipbox em { display: block; margin-top: 6px; font-style: normal; opacity: .75; font-size: 11.5px; }
.ph p .tip { width: 28px; height: 28px; }
.rows { grid-column: 1 / -1; margin-top: 12px; display: flex; flex-direction: column; position: relative; z-index: 2; }
.rows a { display: flex; align-items: center; justify-content: space-between; gap: 8px; min-height: 40px; padding: 0 4px; border-top: 1px solid var(--border); color: var(--ink); text-decoration: none; font-weight: 500; font-size: 13.5px; }
.rows a:hover { background: var(--row-hover); }
.rows .c { font-variant-numeric: tabular-nums; font-weight: 600; display: flex; align-items: center; gap: 4px; color: var(--ink-soft); }
@container main (min-width: 560px) { .task.bk { grid-template-columns: auto minmax(150px, auto) minmax(0, 1fr) auto; } .bk .rows { grid-column: 3; grid-row: 1 / span 1; margin: -6px 0 -6px 12px; padding-left: 20px; border-left: 1px solid var(--border); } .bk .rows a:first-child { border-top: 0; } .bk .tr { grid-column: 4; } }
.task.ph-slot { border-style: dashed; background: transparent; }
.task.ph-slot .unit { font-size: 14px; }
.sk { background: var(--neutral-bg); border-radius: var(--r-sm); animation: pulse 1.2s ease-in-out infinite; }
@keyframes pulse { 50% { opacity: .45; } }
@media (prefers-reduced-motion: reduce) { .sk { animation: none; } }
.err { display: flex; align-items: center; gap: 10px; color: var(--danger-ink); font-weight: 600; font-size: 13.5px; flex-wrap: wrap; }
.err svg { font-size: 18px; }

.zero { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
.zero .lbl { font-size: 11px; font-weight: 700; letter-spacing: .05em; text-transform: uppercase; color: var(--ink-faint); margin-right: 4px; }
.zero .chip { display: inline-flex; align-items: center; gap: 6px; color: var(--success-ink); font-size: 13px; font-weight: 600; }
.zero .chip svg { font-size: 15px; }

.allclear { display: flex; flex-direction: column; align-items: center; text-align: center; gap: 8px; padding: 40px 16px; background: var(--surface); border: 1px solid var(--border); border-radius: var(--r-card); }
.allclear .big { width: 64px; height: 64px; border-radius: 50%; background: var(--success-bg); color: var(--success-ink); display: grid; place-items: center; font-size: 32px; }
.allclear h3 { margin: 4px 0 0; font: 700 22px var(--font-heading); }
.allclear p { margin: 0; color: var(--ink-soft); }

.list { background: var(--surface); border: 1px solid var(--border); border-radius: var(--r-card); padding: 12px; display: flex; flex-direction: column; gap: 4px; }
.list h3 { margin: 0; padding: 4px 8px 8px; font: 600 14.5px var(--font-heading); display: flex; align-items: center; justify-content: space-between; }
.lrow { display: flex; align-items: center; justify-content: space-between; gap: 12px; min-height: 52px; padding: 6px 12px; border-radius: 1rem; color: var(--ink); text-decoration: none; flex-wrap: wrap; }
.lrow:hover { background: var(--row-hover); }
.lrow b { font-size: 13.5px; font-weight: 600; }
.lrow small { display: block; color: var(--ink-faint); font-size: 12px; }
.lrow .r { display: flex; align-items: center; gap: 10px; }

.navnote { position: absolute; left: 12px; right: 12px; bottom: 12px; z-index: 20; padding: 10px 14px; border-radius: var(--r-ctl); background: var(--ink); color: var(--bg1); font-size: 12.5px; box-shadow: var(--sh-overlay); display: none; }
.navnote.on { display: block; }
.navnote code { font-family: var(--font-sans); font-weight: 700; word-break: break-all; }

.notes { max-width: 1180px; margin: 24px auto 0; display: grid; gap: 16px; grid-template-columns: repeat(auto-fit, minmax(min(100%, 340px), 1fr)); }
.note { background: var(--surface); border: 1px solid var(--border); border-radius: var(--r-card); padding: 16px; min-width: 0; }
.note h3 { margin: 0 0 8px; font: 600 14.5px var(--font-heading); }
.note ul { margin: 0; padding-left: 18px; display: flex; flex-direction: column; gap: 6px; color: var(--ink-soft); font-size: 13px; }
.note .tw { overflow-x: auto; }
.note table { border-collapse: collapse; width: 100%; min-width: 440px; font-size: 12.5px; }
.note th { text-align: left; background: var(--table-head); padding: 6px 8px; font-size: 11px; letter-spacing: .05em; text-transform: uppercase; color: var(--ink-faint); }
.note td { padding: 6px 8px; border-top: 1px solid var(--border); color: var(--ink-soft); vertical-align: top; }
.note td:first-child { color: var(--ink); font-weight: 600; }
.note code { font-family: var(--font-sans); font-size: 12px; color: var(--ink); }
</style>

<div class="bar">
  <h1>Inicio del Director y Administrativo · Issue #992 · datos ficticios</h1>
  <div class="grp"><span>Variante</span>
    <div class="seg" role="tablist" id="variants">
      <button role="tab" data-v="dir-off">Director · facturación apagada</button>
      <button role="tab" data-v="dir-on">Director · facturación encendida</button>
      <button role="tab" data-v="adm">Administrativo</button>
      <button role="tab" data-v="clear">Todo al día</button>
      <button role="tab" data-v="appr">Aprobaciones (piloto)</button>
    </div>
  </div>
  <div class="grp"><span>Estado</span>
    <div class="seg" id="states">
      <button data-s="ok" aria-pressed="true">Normal</button>
      <button data-s="load" aria-pressed="false">Cargando</button>
      <button data-s="err" aria-pressed="false">Una tarjeta falla</button>
    </div>
  </div>
  <div class="grp"><span>Tema</span>
    <div class="seg" id="themes">
      <button data-t="light" aria-pressed="false">Claro</button>
      <button data-t="dark" aria-pressed="false">Oscuro</button>
      <button data-t="system" aria-pressed="true">Sistema</button>
    </div>
  </div>
  <div class="grp"><span>Vista</span>
    <div class="seg" id="views">
      <button data-w="desktop" aria-pressed="true">Escritorio</button>
      <button data-w="mobile" aria-pressed="false">Móvil</button>
    </div>
  </div>
</div>

<div class="stage" id="stage">
  <div class="frame">
    <div class="shell">
      <nav class="side" id="side" aria-label="Menú principal"></nav>
      <div class="col">
        <header class="tophead"><button class="menu" aria-label="Abrir menú" style="border:0;background:none"><svg viewBox="0 0 24 24"><path d="M4 6h16M4 12h16M4 18h16"/></svg></button><span id="topttl"></span><span style="width:44px"></span></header>
        <main id="main"></main>
      </div>
    </div>
    <div class="navnote" id="navnote" role="status" aria-live="polite"></div>
  </div>
</div>

<div class="notes" id="notes"></div>

<script>
const P = {
  inbox: '<path d="M22 12h-6l-2 3h-4l-2-3H2"/><path d="M5.5 5.1 2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.5-6.9A2 2 0 0 0 16.7 4H7.3a2 2 0 0 0-1.8 1.1z"/>',
  cap: '<path d="M22 10 12 5 2 10l10 5z"/><path d="M6 12v5c3 2 9 2 12 0v-5"/>',
  lock: '<rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/>',
  alert: '<path d="M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z"/><path d="M12 9v4M12 17h.01"/>',
  cal: '<rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18M12 14v3l2 1"/>',
  pencil: '<path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/>',
  receipt: '<path d="M4 2v20l3-2 2 2 3-2 3 2 2-2 3 2V2l-3 2-2-2-3 2-3-2-2 2z"/><path d="M8 8h8M8 12h8"/>',
  bell: '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.9 1.9 0 0 0 3.4 0"/>',
  file: '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6M8 13h8M8 17h5"/>',
  userplus: '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M19 8v6M22 11h-6"/>',
  clip: '<rect x="8" y="2" width="8" height="4" rx="1"/><path d="M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2"/><path d="m9 14 2 2 4-4"/>',
  usercheck: '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="m16 11 2 2 4-4"/>',
  calx: '<rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18M10 14l4 4M14 14l-4 4"/>',
  wallet: '<path d="M19 7V5a2 2 0 0 0-2-2H5a2 2 0 0 0 0 4h15a1 1 0 0 1 1 1v4h-3a2 2 0 0 0 0 4h3v4a1 1 0 0 1-1 1H5a2 2 0 0 1-2-2V5"/>',
  fileup: '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6M12 18v-6M9 15l3-3 3 3"/>',
  trend: '<path d="m22 7-8.5 8.5-5-5L2 17"/><path d="M16 7h6v6"/>',
  info: '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4M12 8h.01"/>',
  chev: '<path d="m9 18 6-6-6-6"/>',
  check: '<path d="M20 6 9 17l-5-5"/>',
  checkc: '<circle cx="12" cy="12" r="10"/><path d="m9 12 2 2 4-4"/>',
  retry: '<path d="M3 12a9 9 0 0 1 15-6.7L21 8M21 3v5h-5M21 12a9 9 0 0 1-15 6.7L3 16M3 21v-5h5"/>',
  home: '<path d="m3 9 9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><path d="M9 22V12h6v10"/>',
  users: '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.9M16 3.1a4 4 0 0 1 0 7.8"/>',
  book: '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V3H6.5A2.5 2.5 0 0 0 4 5.5z"/><path d="M4 19.5V21h16"/>',
  clock: '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
  risk: '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M19 8v4M19 16h.01"/>'
};
const ic = (k) => `<svg viewBox="0 0 24 24" aria-hidden="true">${P[k]}</svg>`;
const ago = (d) => d === 0 ? 'hoy' : d === 1 ? 'hace 1 día' : `hace ${d} días`;

const D = {
  appr: { id: 'appr', kind: 'breakdown', icon: 'inbox', title: 'Otras aprobaciones', tip: 'Trámites que esperan tu decisión, por tipo. No incluye excepciones ni facturación, que tienen su propia tarjeta.', n: 9, age: 9, urg: 90, to: '/director/aprobaciones', known: 1,
    rows: [['Egresos', 4, '/director/aprobaciones/egresos'], ['Oferta académica', 3, '/director/aprobaciones/oferta-academica'], ['Configuración de evaluación', 2, '/director/aprobaciones/configuracion-evaluacion']] },
  cierres: { id: 'cierres', icon: 'lock', title: 'Cierres sin acta', tip: 'Comisiones cerradas por el docente que esperan el acta de cierre.', n: 5, age: 6, urg: 70, to: '/director/cierres?estado=esperando-acta' },
  exc: { id: 'exc', icon: 'alert', title: 'Excepciones elevadas', tip: 'Excepciones que Secretaría elevó a Dirección para decidir.', n: 2, age: 4, urg: 65, to: '/director/aprobaciones/excepciones', known: 1 },
  mesas: { id: 'mesas', unit: 'esta semana', icon: 'cal', title: 'Mesas de examen', tip: 'Mesas de examen de los próximos 7 días sin tribunal o sin confirmar.', n: 6, foot: 'Próxima: mañana 10:00', tone: 'warning', urg: 60, to: '/director/mesas?desde=hoy&dias=7' },
  evalch: { id: 'evalch', icon: 'pencil', title: 'Cambios de evaluación', tip: 'Cambios de notas posteriores al cierre que esperan tu aprobación.', n: 3, age: 2, urg: 40, to: '/director/cambios-evaluacion?estado=pendiente' },
  auth: { id: 'auth', icon: 'receipt', title: 'Facturación por autorizar', tip: 'Operaciones de facturación que Administración pidió autorizar.', n: 7, age: 5, urg: 68, to: '/director/aprobaciones/facturacion', known: 1 },
  runs: { id: 'runs', unit: 'activas', icon: 'bell', title: 'Alertas de corridas', tip: 'Corridas de facturación con diferencias o fallas que requieren revisión.', n: 2, age: 1, tone: 'danger', urg: 95, to: '/director/facturacion/corridas?alerta=si' }
};
const A = {
  egr: { id: 'egr', icon: 'cap', title: 'Egresos por verificar', tip: 'Solicitudes de egreso a las que les falta verificar la documentación antes de elevarlas a Dirección.', n: 8, age: 11, urg: 90, to: '/administrativo/egresos?estado=por-verificar' },
  cons: { id: 'cons', icon: 'file', title: 'Constancias solicitadas', tip: 'Constancias que pidieron los alumnos y todavía no se emitieron.', n: 12, age: 3, urg: 60, to: '/administrativo/constancias?estado=solicitada' },
  ing: { id: 'ing', icon: 'userplus', title: 'Solicitudes de ingreso', tip: 'Postulantes con solicitud de ingreso sin resolver.', n: 9, age: 5, urg: 70, to: '/administrativo/solicitudes-ingreso?estado=pendiente' },
  just: { id: 'just', icon: 'clip', title: 'Justificaciones', tip: 'Justificaciones de inasistencia que esperan revisión.', n: 6, age: 4, urg: 65, to: '/administrativo/justificaciones?estado=pendiente' },
  asis: { id: 'asis', icon: 'usercheck', title: 'Cambios de asistencia', tip: 'Cambios de asistencia pedidos por docentes que esperan aprobación.', n: 0, age: 0, urg: 40, to: '/administrativo/cambios-asistencia?estado=pendiente' },
  cier: { id: 'cier', icon: 'lock', title: 'Cierres a aprobar', tip: 'Cierres de comisión que esperan la aprobación administrativa.', n: 4, age: 3, urg: 55, to: '/administrativo/cierres?estado=a-aprobar' },
  fer: { id: 'fer', unit: 'faltantes', icon: 'calx', title: 'Feriados 2027', tip: 'Feriados del año que todavía no están cargados en el calendario.', n: 3, foot: 'Calendario 2027', tone: 'neutral', urg: 20, to: '/administrativo/feriados?anio=2027&faltantes=si' },
  mor: { id: 'mor', unit: 'alumnos', icon: 'wallet', title: 'Morosos', tip: 'Alumnos con cuotas vencidas. La antigüedad es la deuda más vieja.', n: 37, age: 94, tone: 'danger', urg: 85, to: '/administrativo/morosos' },
  emi: { id: 'emi', icon: 'fileup', title: 'Emisión pendiente', tip: 'Comprobantes de pagos cobrados que todavía no se emitieron.', n: 15, age: 2, urg: 50, to: '/administrativo/facturacion/emision?estado=pendiente' }
};
const RISK = { id: 'risk', icon: 'risk', title: 'Alumnos en riesgo', tip: 'Se calcula con la analítica de asistencia. Lo vamos a habilitar cuando esté lista.' };

const CFG = {
  'dir-off': { role: 'Director', who: 'Marcela Ibáñez', cards: ['appr', 'cierres', 'exc', 'mesas', 'evalch'], src: D, base: '/director',
    nav: [['home', 'Inicio', 1], ['inbox', 'Aprobaciones'], ['cal', 'Mesas de examen'], ['book', 'Comisiones'], ['users', 'Personas']] },
  'dir-on': { role: 'Director', who: 'Marcela Ibáñez', cards: ['appr', 'cierres', 'exc', 'mesas', 'evalch', 'auth', 'runs'], src: D, base: '/director',
    nav: [['home', 'Inicio', 1], ['inbox', 'Aprobaciones'], ['cal', 'Mesas de examen'], ['book', 'Comisiones'], ['receipt', 'Facturación'], ['users', 'Personas']] },
  adm: { role: 'Administrativo', who: 'Lucas Ferreyra', cards: ['egr', 'cons', 'ing', 'just', 'asis', 'cier', 'fer', 'mor', 'emi'], src: A, base: '/administrativo',
    nav: [['home', 'Inicio', 1], ['users', 'Alumnos'], ['file', 'Constancias'], ['inbox', 'Solicitudes'], ['receipt', 'Facturación']] }
};

const S = { v: 'dir-off', s: 'ok', t: 'system', w: 'desktop', failed: null, loading: {} };
const $ = (q) => document.querySelector(q);
const dateTxt = 'Martes 17 de noviembre';

function toneOf(c) {
  if (c.tone) return c.tone;
  if (c.age >= 7) return 'danger';
  if (c.age >= 3) return 'warning';
  return 'neutral';
}
function footOf(c) { return c.foot ?? `Más antiguo: ${ago(c.age)}`; }
function tipHtml(txt) { return `<button class="tip" type="button" aria-label="Qué significa" aria-expanded="false" style="border:0;background:none">${ic('info')}<span class="tipbox" role="tooltip">${txt}<em>Tocá de nuevo o presioná Esc para cerrar</em></span></button>`; }

function card(c) {
  const wide = c.kind === 'breakdown' ? ' bk span2' : '';
  if (S.s === 'load' || S.loading[c.id]) {
    return `<article class="task static${wide}" aria-busy="true"><span class="ico sk"></span><div class="tb"><span class="sk" style="height:18px;width:70%;margin-top:9px"></span><span class="sk" style="height:30px;width:40%"></span><span class="sk" style="height:14px;width:60%"></span></div></article>`;
  }
  if (S.s === 'err' && S.failed === c.id) {
    return `<article class="task static${wide}" style="border-color:var(--danger)"><span class="ico">${ic(c.icon)}</span><div class="tb"><h3>${c.title}</h3><div class="err">${ic('alert')}<span>No pudimos cargar ${c.title.toLowerCase()}</span></div><div><button class="btn-text" data-retry="${c.id}" style="margin-left:-8px">${ic('retry')}Reintentar</button></div></div></article>`;
  }
  const t = toneOf(c);
  const link = (txt) => `<a href="#" data-to="${c.to}" data-known="${c.known ? 1 : 0}">${txt}</a>`;
  const rows = c.kind === 'breakdown' ? `<div class="rows" role="list">${c.rows.map(r => `<a href="#" role="listitem" data-to="${r[2]}" data-known="1"><span>${r[0]}</span><span class="c">${r[1]}${ic('chev')}</span></a>`).join('')}</div>` : '';
  return `<article class="task t-${t}${wide}"><span class="ico">${ic(c.icon)}</span><div class="tb"><h3>${link(c.title)}</h3><div class="nl"><span class="num">${c.n}</span><span class="unit">${c.unit ?? 'pendientes'}</span>${c.kind === 'breakdown' ? '' : tipHtml(c.tip)}</div><div class="age">${footOf(c)}</div></div><div class="tr">${c.kind === 'breakdown' ? tipHtml(c.tip) : ''}${ic('chev')}</div>${rows}</article>`;
}

function riskSlot() {
  return `<article class="task ph-slot static"><span class="ico">${ic(RISK.icon)}</span><div class="tb"><h3>${RISK.title}</h3><div class="nl"><span class="unit">Próximamente</span>${tipHtml(RISK.tip)}</div><div class="age">Viene de la analítica</div></div></article>`;
}

function renderHome() {
  const cfg = CFG[S.v] ?? CFG['dir-off'];
  const all = S.v === 'clear' ? [] : cfg.cards.map(id => cfg.src[id]);
  const pend = all.filter(c => c.n > 0).sort((a, b) => b.urg - a.urg);
  const zero = all.filter(c => c.n === 0);
  const clearAll = S.v === 'clear';
  if (S.s === 'err' && !S.failed) S.failed = pend[1] ? pend[1].id : null;
  let h = `<div class="ph"><div><h2>Buen día, ${cfg.who.split(' ')[0]}</h2><p>${dateTxt} · ${cfg.role}${tipHtml('Las tarjetas van de lo más urgente a lo menos urgente. Rojo: 7 días o más, o una alerta crítica. Ámbar: de 3 a 6 días.')}</p></div>`;
  if (!clearAll && S.s === 'ok' && pend.length) h += `<a class="btn" href="#" data-to="${pend[0].to}" data-known="${pend[0].known ? 1 : 0}">Empezar por lo más urgente</a>`;
  h += `</div>`;
  if (clearAll) {
    h += `<div class="allclear"><div class="big">${ic('check')}</div><h3>Todo al día</h3><p>No tenés nada pendiente hoy.</p></div><div class="grid">${riskSlot()}</div>`;
  } else {
    h += `<div class="grid">${pend.map(card).join('')}${riskSlot()}</div>`;
    if (zero.length && S.s === 'ok') h += `<div class="zero"><span class="lbl">Al día</span><span class="chip">${ic('checkc')}${zero.map(c => c.title).join(' · ')}: sin pendientes</span></div>`;
  }
  return h;
}

const ROWS = [
  ['Egresos', 'Natalia Ruiz · Tecnicatura en Programación', 9, 'danger', '/director/aprobaciones/egresos/412'],
  ['Oferta académica', 'Ciclo 2027 · Análisis de Sistemas', 7, 'danger', '/director/aprobaciones/oferta-academica'],
  ['Facturación', 'Anulación de factura B-0001-00004321', 5, 'warning', '/director/aprobaciones/facturacion'],
  ['Excepciones', 'Correlatividad · Tomás Benítez', 4, 'warning', '/director/aprobaciones/excepciones/88'],
  ['Evaluación', 'Algoritmos II · Comisión B', 3, 'warning', '/director/revisar-configuracion/57']
];
const TYPES = [
  { id: 'eg', icon: 'cap', title: 'Egresos por aprobar', tip: 'Egresos verificados que esperan tu firma.', n: 4, age: 9, to: '/director/aprobaciones/egresos' },
  { id: 'ex', icon: 'alert', title: 'Excepciones por decidir', tip: 'Pedidos de excepción de alumnos que esperan tu decisión.', n: 3, age: 4, to: '/director/aprobaciones/excepciones' },
  { id: 'ce', icon: 'pencil', title: 'Configuración de evaluación', tip: 'Esquemas de notas que docentes enviaron para aprobar.', n: 2, age: 3, to: '/director/aprobaciones/configuracion-evaluacion' },
  { id: 'of', icon: 'book', title: 'Oferta por aprobar', tip: 'Ciclos y comisiones de la oferta académica que esperan aprobación.', n: 3, age: 7, to: '/director/aprobaciones/oferta-academica' },
  { id: 'fa', icon: 'receipt', title: 'Operaciones de facturación', tip: 'Operaciones de facturación que Administración pidió autorizar.', n: 7, age: 5, to: '/director/aprobaciones/facturacion' }
];
TYPES.forEach(t => { t.known = 1; t.urg = t.age; });

function renderAppr() {
  if (S.s === 'err' && !S.failed) S.failed = 'of';
  const sorted = TYPES.slice().sort((a, b) => b.urg - a.urg);
  const total = TYPES.reduce((s, t) => s + t.n, 0);
  let h = `<div class="ph"><div><h2>Aprobaciones</h2><p>Trámites esperando tu decisión · ${total} pendientes</p></div>`;
  if (S.s === 'ok') h += `<a class="btn" href="#" data-to="/director/aprobaciones/egresos/412" data-known="1">Revisar la más antigua</a>`;
  h += `</div><div class="grid">${sorted.map(card).join('')}</div>`;
  h += `<div class="list"><h3>Más antiguos primero${tipHtml('Los 5 trámites que más tiempo llevan esperando, de cualquier tipo.')}</h3>`;
  if (S.s === 'load') h += `<span class="sk" style="height:52px"></span><span class="sk" style="height:52px"></span><span class="sk" style="height:52px"></span>`;
  else h += ROWS.map(r => `<a class="lrow" href="#" data-to="${r[4]}" data-known="1"><span><b>${r[1]}</b><small>${r[0]}</small></span><span class="r"><span class="pill ${r[3]}">Hace ${r[2]} días</span>${ic('chev')}</span></a>`).join('');
  h += `</div>`;
  return h;
}

function renderSide() {
  const key = S.v === 'dir-off' || S.v === 'dir-on' || S.v === 'appr' ? (S.v === 'dir-off' || S.v === 'appr' ? 'dir-off' : 'dir-on') : S.v === 'clear' ? 'dir-off' : 'adm';
  const cfg = CFG[key];
  const act = S.v === 'appr' ? 'Aprobaciones' : 'Inicio';
  $('#side').innerHTML = `<div class="brand">Instituto Demo</div>` + cfg.nav.map(n => `<a href="#" aria-current="${n[1] === act ? 'page' : 'false'}">${ic(n[0])}${n[1]}</a>`).join('');
  $('#topttl').textContent = act;
}

function render() {
  if (S.s !== 'err') S.failed = null;
  renderSide();
  $('#main').innerHTML = S.v === 'appr' ? renderAppr() : renderHome();
  document.querySelectorAll('#variants [role=tab]').forEach(b => b.setAttribute('aria-selected', b.dataset.v === S.v));
  document.querySelectorAll('#states button').forEach(b => b.setAttribute('aria-pressed', b.dataset.s === S.s));
  document.querySelectorAll('#themes button').forEach(b => b.setAttribute('aria-pressed', b.dataset.t === S.t));
  document.querySelectorAll('#views button').forEach(b => b.setAttribute('aria-pressed', b.dataset.w === S.w));
  $('#stage').classList.toggle('mobile', S.w === 'mobile');
  $('#states').parentElement.style.opacity = S.v === 'clear' ? .4 : 1;
  const r = document.documentElement;
  if (S.t === 'system') r.removeAttribute('data-theme'); else r.setAttribute('data-theme', S.t);
}

let noteTimer;
document.addEventListener('keydown', e => { if (e.key === 'Escape') document.querySelectorAll('.tip.open').forEach(x => { x.classList.remove('open'); x.setAttribute('aria-expanded', 'false'); }); });
document.addEventListener('click', (e) => {
  const tp = e.target.closest('.tip');
  document.querySelectorAll('.tip.open').forEach(x => { if (x !== tp) { x.classList.remove('open'); x.setAttribute('aria-expanded', 'false'); } });
  if (tp) { const o = tp.classList.toggle('open'); tp.setAttribute('aria-expanded', o); return; }
  const rt = e.target.closest('[data-retry]');
  if (rt) { const id = rt.dataset.retry; S.loading[id] = true; render(); setTimeout(() => { delete S.loading[id]; S.failed = '__none'; S.s = 'ok'; render(); }, 800); return; }
  const a = e.target.closest('[data-to]');
  if (a) {
    e.preventDefault();
    const n = $('#navnote');
    n.innerHTML = `Lleva a <code>${a.dataset.to}</code>${a.dataset.known === '1' ? '' : ' · filtro propuesto, a confirmar'}`;
    n.classList.add('on'); clearTimeout(noteTimer); noteTimer = setTimeout(() => n.classList.remove('on'), 3200);
    return;
  }
  if (e.target.closest('a[href="#"]')) e.preventDefault();
  const v = e.target.closest('[data-v]'); if (v) { S.v = v.dataset.v; render(); return; }
  const s = e.target.closest('[data-s]'); if (s) { S.s = s.dataset.s; S.failed = null; render(); return; }
  const t = e.target.closest('[data-t]'); if (t) { S.t = t.dataset.t; render(); return; }
  const w = e.target.closest('[data-w]'); if (w) { S.w = w.dataset.w; render(); }
});

$('#notes').innerHTML = `
<section class="note"><h3>A dónde lleva cada tarjeta</h3><div class="tw"><table><thead><tr><th>Tarjeta</th><th>Destino</th></tr></thead><tbody>
<tr><td>Aprobaciones</td><td><code>/director/aprobaciones</code> y, por fila, cada bandeja existente</td></tr>
<tr><td>Excepciones, Facturación</td><td>Bandejas existentes de Aprobaciones</td></tr>
<tr><td>Cierres, mesas, cambios de evaluación</td><td>Pantalla existente con filtro propuesto por query string</td></tr>
<tr><td>Administrativo (todas)</td><td>Pantalla existente con filtro de estado propuesto</td></tr></tbody></table></div>
<p style="margin:8px 0 0;font-size:12.5px;color:var(--ink-faint)">Tocá cualquier tarjeta para ver el destino. Los filtros marcados como propuestos hay que confirmarlos contra las rutas reales.</p></section>
<section class="note"><h3>Reglas aplicadas</h3><ul>
<li>Un solo botón con acento por vista: "Empezar por lo más urgente" (Inicio) y "Revisar la más antigua" (Aprobaciones). Las tarjetas son enlaces.</li>
<li>Cada tarjeta: ícono, título de 2 a 3 palabras, número grande y antigüedad del más viejo. Las explicaciones van en el tooltip (ⓘ), que también se abre con foco o toque.</li>
<li>Orden por urgencia: primero por gravedad, luego por antigüedad. Rojo desde 7 días (o alerta crítica), ámbar desde 3. El color siempre va con texto.</li>
<li>Tarjetas en cero no ocupan lugar: pasan a la fila "Al día". Si todo está en cero, aparece "Todo al día".</li>
<li>Si una fuente falla, solo esa tarjeta muestra el error y Reintentar. Probalo con "Una tarjeta falla".</li>
<li>Colores solo con tokens de la dirección B, sin sombras ni degradados; objetivos táctiles de 44 px.</li></ul></section>
<section class="note" id="uxnote"><h3>Decisiones a validar</h3><ul>
<li>Excepciones y facturación tienen tarjeta propia, así que quedan fuera del desglose de "Aprobaciones pendientes" para no contarlas dos veces. Por eso la tarjeta se llama "Otras aprobaciones" y su total (9) difiere del de la pantalla Aprobaciones (19).</li>
<li>El hueco de "Alumnos en riesgo de asistencia" aparece en todas las variantes, sin número, hasta que exista la analítica.</li>
</ul></section>`;
render();
</script>

</body></html>
```
