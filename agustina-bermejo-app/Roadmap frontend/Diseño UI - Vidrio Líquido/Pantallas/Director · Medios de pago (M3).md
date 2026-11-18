---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Director · Medios de pago
rol: Director
archivo original: DirectorMediosDePagoM3.html
artifact: https://claude.ai/artifact/G7Vq1BD4FSyyGcvpXpP34W
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (7-nov, el usuario aprobó todos los mockups)
---
# Director · Medios de pago (M3)

Mockup M3 de E19-09: el Director prende o apaga medios de pago y avisos de facturación dentro de lo habilitado por la plataforma. Solo con facturación en FULL. NO es la consola de plataforma (esa es Plataforma · Módulos v7).

## Componentes a usar
- `RoleShell`/`Sidebar`/`MobileMenu` (ítem nuevo 'Medios de pago' en `roleMenu.js` director)
- `Switch` [ui], `StatusPill` (neutral 'No habilitado'), `InfoTip` (charts/), tabs segmentados [ui/tabs], `GlassCard`, `Dialog` [ui] (confirmación con motivo), `Skeleton`, `LoadErrorState`
- Tabla Hoy/Nuevo/Diferencia: promover `AmountDiffTable` (credit-notes) a `components/` o replicar `ChangesTable`
- Auditoría: `DataTable` con filtro Excel; paginación server-side: promover `Paginador` (hoy domain catalogo)
- Componente nuevo mínimo: contador de caracteres 5–500 del motivo (no existe hoy)

## Revisión ux-advisor
Incorporados: InfoTip botón en vez de tooltip sobre switch deshabilitado; el switch solo cambia al confirmar y el error del último medio digital va dentro del diálogo; pill solo para 'No habilitado' (el switch es la única señal activo/inactivo); banner único en solo lectura; vocabulario Activar/Desactivar unificado; maxlength 500; Confirmar deshabilitado mientras el error siga sin cambios; filtro 'Qué cambió'; sin switch deshabilitado en la fila no habilitada. Descartados o diferidos a React: foco y retorno del diálogo (lo da Dialog shadcn), enlace 'Ver cobros online abiertos' (falta definir destino), filtros en más columnas y orden por fecha (DataTable), scroll horizontal 641–1023px (mobileLayout scroll). Abierto: confirmar que 'Avisos de facturación' no duplique los switches de Recordatorios de pago (SettingsFields.jsx:8).

## Código fuente
```html
<title>Director · Medios de pago</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700&display=swap">
<style>
/* Layout: sidebar fijo 232px + contenido; <1024px hamburguesa con drawer. Tokens literales de frontend/src/theme/tokens.css */
:root{color-scheme:light;
--bg1:oklch(88% 0.02 240);--bg2:oklch(83% 0.035 255);--bg3:oklch(85% 0.035 200);
--surface:oklch(96% 0.006 240 / 0.7);--border:oklch(80% 0.02 240 / 0.65);
--ink:oklch(22% 0.035 260);--ink-soft:oklch(40% 0.03 260);--ink-faint:oklch(55% 0.025 260);
--accent:oklch(46% 0.16 225);--accent-2:oklch(48% 0.15 292);--accent-soft:oklch(87% 0.05 225);
--success:oklch(58% 0.13 155);--success-bg:oklch(88% 0.06 155);--success-ink:oklch(36% 0.09 155);
--warning:oklch(66% 0.15 78);--warning-bg:oklch(89% 0.07 78);--warning-ink:oklch(40% 0.1 78);
--danger:oklch(56% 0.17 25);--danger-bg:oklch(88% 0.07 25);--danger-ink:oklch(38% 0.14 25);
--neutral-bg:oklch(87% 0.014 260);--neutral-ink:oklch(40% 0.01 260);
--dialog-bg:oklch(97% 0.004 245);--shimmer-hi:oklch(99% 0.01 240 / 0.9);
--scrim:oklch(20% 0.03 260 / 0.45);--on-accent:oklch(99% 0 0);
--f-head:'Sora',system-ui,sans-serif;--f-body:'Manrope',system-ui,sans-serif}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){color-scheme:dark;
--bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);--surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);--ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);--accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);--success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);--warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);--danger-ink:oklch(84% 0.1 25);--neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--shimmer-hi:oklch(50% 0.02 260 / 0.9);--dialog-bg:oklch(24% 0.022 260);--on-accent:oklch(15% 0.02 260)}}
:root[data-theme='dark']{color-scheme:dark;
--bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);--surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);--ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);--accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);--success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);--warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);--danger-ink:oklch(84% 0.1 25);--neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--shimmer-hi:oklch(50% 0.02 260 / 0.9);--dialog-bg:oklch(24% 0.022 260);--on-accent:oklch(15% 0.02 260)}
*{box-sizing:border-box}
html,body{margin:0}
body{font-family:var(--f-body);font-size:15px;color:var(--ink);background:var(--bg1);background-image:linear-gradient(135deg,var(--bg1),var(--bg2) 55%,var(--bg3));background-attachment:fixed;min-height:100vh}
h1,h2,h3{font-family:var(--f-head);margin:0;text-wrap:balance}
h1{font-size:24px}h2{font-size:17px}
button,input,textarea{font:inherit;color:inherit}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
svg.i{width:18px;height:18px;flex:none;stroke:currentColor;fill:none;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}
.glass{background:var(--surface);border:1px solid var(--border);border-radius:16px;backdrop-filter:blur(28px) saturate(1.6);box-shadow:0 1px 0 oklch(100% 0 0 / .25) inset,0 6px 24px oklch(20% 0.03 260 / .08)}
.app{display:grid;grid-template-columns:232px minmax(0,1fr);min-height:100vh}
.side{position:sticky;top:0;height:100vh;padding:20px 14px;display:flex;flex-direction:column;gap:14px;border-right:1px solid var(--border);background:var(--surface);backdrop-filter:blur(28px) saturate(1.6)}
.brand{display:flex;align-items:center;gap:10px;font-family:var(--f-head);font-weight:700;padding:0 6px}
.logo{width:32px;height:32px;border-radius:10px;background:linear-gradient(135deg,var(--accent),var(--accent-2));display:grid;place-items:center;color:var(--on-accent);font-size:14px}
.role{font-size:13px;font-weight:600;color:var(--ink-faint);padding:0 8px}
.uname{font-family:var(--f-head);font-weight:600;padding:0 8px;margin-top:-8px}
nav.menu{display:flex;flex-direction:column;gap:2px;overflow-y:auto;flex:1;min-height:0}
.nav{display:flex;align-items:center;gap:10px;min-height:40px;padding:0 12px;border-radius:10px;color:var(--ink-soft);text-decoration:none;font-weight:600;font-size:14px;white-space:nowrap}
.nav:hover{background:var(--neutral-bg);color:var(--ink)}
.nav.on{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:var(--on-accent);box-shadow:0 2px 8px oklch(40% 0.1 250 / .3)}
.sfoot{border-top:1px solid var(--border);padding-top:10px;display:flex;flex-direction:column;gap:2px}
.link{background:none;border:0;text-align:left;min-height:40px;padding:0 12px;border-radius:10px;color:var(--ink-faint);font-weight:600;cursor:pointer;display:flex;align-items:center;gap:10px}
.link:hover{color:var(--danger)}.link.th:hover{color:var(--ink)}
.main{min-width:0;padding-block:28px 56px;padding-left:max(24px,env(safe-area-inset-left,0px));padding-right:max(24px,env(safe-area-inset-right,0px))}
.wrap{max-width:860px;margin:0 auto;display:flex;flex-direction:column;gap:18px}
.wrap>*{min-width:0}
.topbar{display:none}
.hamb{width:44px;height:44px;border-radius:12px;border:1px solid var(--border);background:var(--surface);display:grid;place-items:center;cursor:pointer}
.head p{margin:4px 0 0;color:var(--ink-soft)}
.mock{display:flex;flex-wrap:wrap;gap:8px;align-items:center;font-size:12.5px;color:var(--ink-faint)}
.mock .seg{padding:3px}
.seg{display:inline-flex;gap:2px;padding:4px;border-radius:12px;background:var(--neutral-bg);max-width:100%;flex-wrap:wrap}
.seg button{min-height:40px;padding:0 16px;border:0;border-radius:9px;background:none;font-weight:700;font-size:14px;color:var(--ink-soft);cursor:pointer}
.mock .seg button{min-height:32px;padding:0 10px;font-size:12.5px}
.seg button[aria-selected=true],.seg button[aria-pressed=true]{background:var(--dialog-bg);color:var(--ink);box-shadow:0 1px 4px oklch(20% 0.03 260 / .18)}
.card{padding:6px 0}
.card h2{padding:14px 20px 4px}
.row{display:grid;grid-template-columns:40px minmax(0,1fr) auto auto;align-items:center;gap:12px;min-height:68px;padding:10px 20px;border-top:1px solid var(--border)}
.card h2+.row,.card>.row:first-child{border-top:0}
.ico{width:40px;height:40px;border-radius:12px;background:var(--accent-soft);color:var(--accent);display:grid;place-items:center}
.row.na .ico{background:var(--neutral-bg);color:var(--ink-faint)}
.nm{font-weight:700}.ds{font-size:13px;color:var(--ink-soft)}
.tx{min-width:0;display:flex;flex-direction:column;gap:2px}
.pill{display:inline-flex;align-items:center;gap:6px;border-radius:99px;padding:4px 12px;font-size:11px;font-weight:700;width:fit-content;white-space:nowrap}
.pill.dot::before{content:"";width:8px;height:8px;border-radius:50%;background:currentColor}
.p-s{background:var(--success-bg);color:var(--success-ink)}.p-n{background:var(--neutral-bg);color:var(--neutral-ink)}.p-w{background:var(--warning-bg);color:var(--warning-ink)}.p-d{background:var(--danger-bg);color:var(--danger-ink)}
.sw{position:relative;width:52px;height:44px;border:0;background:none;padding:0;cursor:pointer;display:grid;place-items:center}
.sw::before{content:"";width:44px;height:26px;border-radius:99px;background:var(--neutral-bg);border:1px solid var(--border);transition:background .2s}
.sw::after{content:"";position:absolute;top:50%;left:50%;margin:-9px 0 0 -18px;width:18px;height:18px;border-radius:50%;background:var(--ink-faint);transition:transform .2s,background .2s}
.sw[aria-checked=true]::before{background:linear-gradient(135deg,var(--accent),var(--accent-2));border-color:transparent}
.sw[aria-checked=true]::after{transform:translateX(18px);background:var(--on-accent)}
.sw:disabled{cursor:not-allowed;opacity:.45}
.tip{position:relative}
.ib{width:44px;height:44px;border-radius:50%;border:0;background:none;color:var(--ink-faint);cursor:pointer;display:grid;place-items:center}
.ib:hover{color:var(--ink);background:var(--neutral-bg)}
.pop{position:absolute;right:0;top:46px;z-index:5;width:min(260px,calc(100vw - 48px));padding:10px 12px;border-radius:12px;background:var(--dialog-bg);border:1px solid var(--border);box-shadow:0 8px 28px oklch(20% 0.03 260 / .25);font-size:13px;color:var(--ink-soft)}
.end{display:flex;align-items:center;gap:2px}
.banner{border-radius:12px;padding:12px 14px;display:flex;gap:10px;align-items:flex-start;font-size:14px}
.b-n{background:var(--accent-soft);color:var(--ink)}.b-d{background:var(--danger-bg);color:var(--danger-ink)}
.btn{min-height:44px;padding:0 18px;border-radius:12px;border:1px solid var(--border);background:var(--surface);font-weight:700;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:8px}
.btn:hover{background:var(--neutral-bg)}
.btn.pri{border:0;color:var(--on-accent);background:linear-gradient(135deg,var(--accent),var(--accent-2));box-shadow:0 2px 12px oklch(40% 0.12 250 / .35)}
.btn.pri:disabled{opacity:.45;cursor:not-allowed;box-shadow:none}
.tw{overflow-x:auto}
table{width:100%;border-collapse:collapse;font-size:14px}
th,td{text-align:left;padding:12px 16px;border-top:1px solid var(--border);vertical-align:top}
thead th{border-top:0;font-size:11.5px;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-soft);position:sticky;top:0;background:var(--dialog-bg);white-space:nowrap}
tbody tr:hover{background:var(--accent-soft)}
.fh{display:inline-flex;align-items:center;gap:4px;background:none;border:0;padding:6px 8px;margin:-6px -8px;border-radius:8px;font:inherit;text-transform:inherit;letter-spacing:inherit;color:inherit;cursor:pointer;font-weight:700}
.fh:hover{background:var(--neutral-bg)}.fh.act{color:var(--accent)}
.fpop{position:absolute;margin-top:6px;z-index:6;min-width:200px;padding:8px;border-radius:12px;background:var(--dialog-bg);border:1px solid var(--border);box-shadow:0 8px 28px oklch(20% 0.03 260 / .25);text-transform:none;letter-spacing:0;font-weight:600;font-size:14px;color:var(--ink)}
.fpop label{display:flex;gap:10px;align-items:center;min-height:40px;padding:0 8px;border-radius:8px;cursor:pointer}
.fpop label:hover{background:var(--neutral-bg)}
.fpop input{width:18px;height:18px;accent-color:var(--accent)}
.pg{display:flex;justify-content:space-between;align-items:center;gap:12px;padding:12px 16px;border-top:1px solid var(--border);font-size:13px;color:var(--ink-soft)}
.pg .btn{min-height:40px;padding:0 12px}
.empty{padding:40px 20px;text-align:center;display:flex;flex-direction:column;gap:10px;align-items:center}
.sk{border-radius:10px;background:linear-gradient(90deg,var(--neutral-bg) 0%,var(--shimmer-hi) 50%,var(--neutral-bg) 100%);background-size:200% 100%;animation:sh 1.4s linear infinite}
@keyframes sh{to{background-position:-200% 0}}
.scrim{position:fixed;inset:0;z-index:50;background:var(--scrim);display:grid;place-items:center;padding:16px;animation:fi .15s}
@keyframes fi{from{opacity:0}}
.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:16px;width:100%;max-width:520px;max-height:calc(100vh - 32px);overflow:auto;padding:22px;display:flex;flex-direction:column;gap:14px;animation:pop .18s}
@keyframes pop{from{opacity:0;transform:scale(.96)}}
.dlg table{border:1px solid var(--border);border-radius:12px;overflow:hidden}
.dlg th,.dlg td{padding:10px 12px}.dlg thead th{position:static}
label.f{font-weight:700;font-size:13.5px}
textarea{width:100%;min-height:84px;resize:vertical;border-radius:12px;border:1px solid var(--border);background:var(--surface);padding:10px 14px;margin-top:6px}
.cnt{display:flex;justify-content:space-between;font-size:12.5px;color:var(--ink-faint);margin-top:4px}
.acts{display:flex;gap:10px;justify-content:flex-end;flex-wrap:wrap}
.toast{position:fixed;left:50%;bottom:calc(24px + env(safe-area-inset-bottom,0px));transform:translateX(-50%);z-index:80;background:var(--ink);color:var(--bg1);padding:12px 18px;border-radius:12px;font-weight:600;display:flex;gap:8px;align-items:center;max-width:calc(100vw - 32px)}
.drawer{position:fixed;inset:0 auto 0 0;z-index:60;width:288px;max-width:80vw;padding:20px 16px calc(20px + env(safe-area-inset-bottom,0px)) max(16px,env(safe-area-inset-left,0px));background:var(--dialog-bg);border-right:1px solid var(--border);display:flex;flex-direction:column;gap:14px;animation:sl .2s}
@keyframes sl{from{transform:translateX(-100%)}}
.dhead{display:flex;justify-content:space-between;align-items:flex-start}
.x{width:44px;height:44px;border-radius:12px;border:0;background:none;cursor:pointer;display:grid;place-items:center;color:var(--ink-faint);margin:-8px -8px 0 0}
.x:hover{color:var(--ink)}
.note{font-size:12.5px;color:var(--ink-faint)}
@media(max-width:1023px){
.app{display:block}.side{display:none}
.topbar{display:flex;align-items:center;gap:12px;position:sticky;top:env(safe-area-inset-top,0px);z-index:20;padding:10px max(16px,env(safe-area-inset-right,0px)) 10px max(16px,env(safe-area-inset-left,0px));background:var(--surface);backdrop-filter:blur(28px) saturate(1.6);border-bottom:1px solid var(--border)}
.main{padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));padding-top:20px}
}
@media(max-width:640px){
.row{grid-template-columns:40px minmax(0,1fr) auto;padding:12px 16px}
.row .pill{grid-column:2;grid-row:2;margin-top:-4px}
.row .end{grid-column:3;grid-row:1 / span 2}
thead{display:none}
table,tbody,tr,td{display:block;width:100%}
tr{padding:12px 16px;border-top:1px solid var(--border)}
td{border:0;padding:2px 0}
td[data-l]::before{content:attr(data-l) ": ";color:var(--ink-faint);font-weight:600;font-size:12.5px}
.dlg table,.dlg tbody{display:table;width:100%}.dlg tbody{display:table-row-group}.dlg tr{display:table-row;padding:0}.dlg td{display:table-cell;padding:10px 12px;border-top:1px solid var(--border)}.dlg td::before{content:none}.dlg thead{display:table-header-group}.dlg tbody tr{display:table-row}
}
@media(prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style>

<div class="app">
  <aside class="side" id="side"></aside>
  <div>
    <div class="topbar">
      <button class="hamb" id="hamb" aria-label="Abrir menú"><svg class="i" viewBox="0 0 24 24"><path d="M4 7h16M4 12h16M4 17h16"/></svg></button>
      <div class="brand"><span class="logo">AB</span>Medios de pago</div>
    </div>
    <main class="main"><div class="wrap" id="root"></div></main>
  </div>
</div>
<div id="layer"></div>

<script>
var IC={
 home:'<path d="M3 11l9-8 9 8M5 10v10h14V10"/>',users:'<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.6-3.6 3.2-5.5 6.5-5.5s5.9 1.9 6.5 5.5M16 4.5a3.5 3.5 0 010 7M18 14.8c2 .6 3.2 2.300 3.500 5.200"/>',
 id:'<rect x="3" y="5" width="18" height="14" rx="2"/><circle cx="9" cy="11" r="2"/><path d="M14 10h4M14 14h4M6 16c.5-1.500 1.500-2 3-2s2.500.5 3 2"/>',
 chk:'<path d="M5 12l5 5 9-10"/>',book:'<path d="M4 5a2 2 0 012-2h13v16H6a2 2 0 00-2 2zM4 19V5"/>',
 clip:'<rect x="6" y="4" width="12" height="17" rx="2"/><path d="M9 4h6v3H9zM9 12h6M9 16h4"/>',
 file:'<path d="M7 3h8l4 4v14H7zM15 3v4h4M10 13h6M10 17h6"/>',tag:'<path d="M3 12V4h8l10 10-8 8zM7.500 8.500h.01"/>',
 bell:'<path d="M6 16V11a6 6 0 1112 0v5l2 2H4zM10 21h4"/>',play:'<path d="M7 4l13 8-13 8z"/>',
 chart:'<path d="M4 20V4M4 20h16M8 16v-5M12 16V8M16 16v-8"/>',cert:'<rect x="3" y="4" width="18" height="13" rx="2"/><path d="M8 21l4-3 4 3v-4M8 9h8M8 12h5"/>',
 cal:'<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/>',wallet:'<path d="M3 7a2 2 0 012-2h13v4M3 7v11a2 2 0 002 2h15V9H5a2 2 0 01-2-2z"/><circle cx="16.500" cy="14.500" r="1"/>',
 cash:'<rect x="2" y="6" width="20" height="12" rx="2"/><circle cx="12" cy="12" r="3"/>',bank:'<path d="M3 10l9-6 9 6M5 10v8M9 10v8M15 10v8M19 10v8M3 20h18"/>',card:'<rect x="2" y="5" width="20" height="14" rx="2"/><path d="M2 10h20M6 15h4"/>',
 x:'<path d="M6 6l12 12M18 6L6 18"/>',info:'<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',filter:'<path d="M3 5h18l-7 8v6l-4 2v-8z"/>',
 sun:'<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4 12H2M22 12h-2M5 5l1.500 1.500M17.500 17.500L19 19M5 19l1.500-1.500M17.500 6.500L19 5"/>',
 warn:'<path d="M12 3l10 18H2zM12 10v5M12 18h.01"/>',ok:'<circle cx="12" cy="12" r="9"/><path d="M8 12l3 3 5-6"/>'};
function ic(n){return '<svg class="i" viewBox="0 0 24 24" aria-hidden="true">'+IC[n]+'</svg>'}
var MENU=[['Inicio','home'],['Alumnos','users'],['Personal','id'],['Aprobaciones','chk'],['Gestión académica','book'],['Esquemas de evaluación','clip'],['Facturación','file'],['Descuentos','tag'],['Avisos de cobranza','bell'],['Corridas','play'],['Financiero','chart'],['Constancias','cert'],['Períodos','cal'],['Medios de pago','wallet']];
function esc(s){return String(s).replace(/[&<>"]/g,function(c){return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]})}
function menuHtml(){return MENU.map(function(m){return '<a href="#" class="nav'+(m[0]==='Medios de pago'?' on':'')+'" onclick="return false">'+ic(m[1])+'<span>'+m[0]+'</span></a>'}).join('')}
function sideHtml(drawer){
 return '<div class="'+(drawer?'dhead':'')+'"><div><div class="brand"><span class="logo">AB</span>Agustina Bermejo</div><div class="role" style="margin-top:16px">Director</div><div class="uname">Marcela Ferreyra</div></div>'+(drawer?'<button class="x" id="dclose" data-act="dclose" aria-label="Cerrar menú">'+ic('x')+'</button>':'')+'</div>'
 +'<nav class="menu" aria-label="Menú del director" style="'+(drawer?'overflow-y:auto;flex:1;display:flex;flex-direction:column;gap:2px':'')+'">'+menuHtml()+'</nav>'
 +'<div class="sfoot"><button class="link th" data-act="theme">'+ic('sun')+'Modo claro / oscuro</button><button class="link" data-act="logout">Cerrar sesión</button></div>';
}
var S={tab:'medios',mode:'normal',page:1,filter:null,openTip:null,openFilter:false,dlg:null,
 m:{cash:{name:'Efectivo',d:'Cobro en caja',icon:'cash',on:true,plat:true,digital:false},
    transfer:{name:'Transferencia',d:'Con comprobante',icon:'bank',on:true,plat:true,digital:true},
    gateway:{name:'Pasarela online',d:'Mercado Pago',icon:'card',on:false,plat:false,digital:true}},
 notif:true,
 log:[['02/11/2026 10:42','Efectivo','Activado','Marcela Ferreyra','Reapertura de caja de secretaría'],
 ['28/10/2026 16:05','Avisos de facturación','Desactivado','Marcela Ferreyra','Pausa mientras se revisan los importes'],
 ['28/10/2026 16:20','Avisos de facturación','Activado','Marcela Ferreyra','Importes revisados y confirmados'],
 ['14/10/2026 09:18','Transferencia','Activado','Julián Acosta','Alta de la cuenta bancaria del instituto'],
 ['14/10/2026 09:10','Efectivo','Desactivado','Julián Acosta','Caja cerrada por inventario'],
 ['01/09/2026 11:30','Transferencia','Desactivado','Marcela Ferreyra','Cambio de cuenta bancaria en curso'],
 ['01/09/2026 11:00','Efectivo','Activado','Marcela Ferreyra','Habilitación inicial del instituto']]};
var PER=5;
function nowStr(){return '06/11/2026 '+new Date().toTimeString().slice(0,5)}
function filtered(){return S.filter?S.log.filter(function(r){return S.filter.indexOf(r[1])>-1}):S.log}
function ro(){return S.mode==='ro'}
function rowHtml(k){var m=S.m[k],na=!m.plat;
 return '<div class="row'+(na?' na':'')+'"><span class="ico">'+ic(m.icon)+'</span><div class="tx"><span class="nm">'+m.name+'</span><span class="ds">'+m.d+'</span></div>'
 +(na?'<span class="pill p-n">No habilitado</span>':(ro()?'<span class="pill p-'+(m.on?'s':'n')+' dot">'+(m.on?'Activo':'Inactivo')+'</span>':'<span></span>'))
 +'<div class="end">'+(na?'<div class="tip"><button class="ib" data-tip="'+k+'" aria-label="Por qué no está habilitado" aria-expanded="'+(S.openTip===k)+'">'+ic('info')+'</button>'+(S.openTip===k?'<div class="pop" role="status">El instituto no tiene este medio habilitado. Lo habilita el dueño de la plataforma.</div>':'')+'</div>':'')
 +((ro()||na)?'':'<button class="sw" role="switch" aria-label="'+m.name+'" aria-checked="'+m.on+'" data-sw="'+k+'"></button>')+'</div></div>'}
function mediosHtml(){
 if(S.mode==='loading')return '<div class="glass card" aria-busy="true" style="padding:20px;display:flex;flex-direction:column;gap:16px"><div class="sk" style="height:52px"></div><div class="sk" style="height:52px"></div><div class="sk" style="height:52px"></div></div><div class="glass" style="padding:20px"><div class="sk" style="height:52px"></div></div>';
 if(S.mode==='error')return '<div class="glass empty" role="alert"><span class="ico" style="background:var(--danger-bg);color:var(--danger-ink)">'+ic('warn')+'</span><h2>No pudimos cargar los medios</h2><div class="ds">Es un problema de conexión o del servidor.</div><button class="btn" data-act="retry">Reintentar</button></div>';
 return (ro()?'<div class="banner b-n">'+ic('info')+'<span>Solo lectura. Los cambios los hace el director.</span></div>':'')
 +'<div class="glass card"><h2>Medios de pago</h2>'+['cash','transfer','gateway'].map(rowHtml).join('')+'</div>'
 +'<div class="glass card"><h2>Avisos</h2><div class="row"><span class="ico">'+ic('bell')+'</span><div class="tx"><span class="nm">Avisos de facturación</span><span class="ds">Cobranza, recibos y deudas</span></div>'
 +(ro()?'<span class="pill p-'+(S.notif?'s':'n')+' dot">'+(S.notif?'Activo':'Inactivo')+'</span>':'<span></span>')
 +'<div class="end"><div class="tip"><button class="ib" data-tip="notif" aria-label="Qué afecta" aria-expanded="'+(S.openTip==='notif')+'">'+ic('info')+'</button>'+(S.openTip==='notif'?'<div class="pop" role="status">Apaga solo los avisos de facturación. Los avisos académicos siguen igual.</div>':'')+'</div>'
 +(ro()?'':'<button class="sw" role="switch" aria-label="Avisos de facturación" aria-checked="'+S.notif+'" data-sw="notif"></button>')+'</div></div></div>'}
function auditHtml(){
 if(S.mode==='loading')return '<div class="glass" style="padding:20px;display:flex;flex-direction:column;gap:12px"><div class="sk" style="height:36px"></div><div class="sk" style="height:36px"></div><div class="sk" style="height:36px"></div><div class="sk" style="height:36px"></div></div>';
 if(S.mode==='error')return '<div class="glass empty" role="alert"><span class="ico" style="background:var(--danger-bg);color:var(--danger-ink)">'+ic('warn')+'</span><h2>No pudimos cargar el historial</h2><button class="btn" data-act="retry">Reintentar</button></div>';
 var rows=filtered(),pages=Math.max(1,Math.ceil(rows.length/PER)),p=Math.min(S.page,pages),sl=rows.slice((p-1)*PER,p*PER);
 var names=['Efectivo','Transferencia','Pasarela online','Avisos de facturación'];
 var th='<th><span style="position:relative;display:inline-block"><button class="fh'+(S.filter?' act':'')+'" data-act="filt" aria-haspopup="true" aria-expanded="'+S.openFilter+'">Qué cambió '+ic('filter')+'</button>'
 +(S.openFilter?'<div class="fpop" role="group" aria-label="Filtrar por medio">'+names.map(function(n){return '<label><input type="checkbox" data-fv="'+n+'"'+(!S.filter||S.filter.indexOf(n)>-1?' checked':'')+'>'+n+'</label>'}).join('')+'<button class="btn" style="width:100%;margin-top:6px;min-height:40px" data-act="fclear">Quitar filtro</button></div>':'')+'</span></th>';
 var body=sl.length?sl.map(function(r){return '<tr><td data-l="Fecha">'+r[0]+'</td><td data-l="Medio"><b>'+r[1]+'</b></td><td data-l="Cambio"><span class="pill p-'+(r[2]==='Activado'?'s':'n')+' dot">'+r[2]+'</span></td><td data-l="Quién">'+esc(r[3])+'</td><td data-l="Motivo">'+esc(r[4])+'</td></tr>'}).join(''):'';
 return '<div class="glass" style="overflow:visible"><div class="tw" style="overflow:visible"><table><thead><tr><th>Fecha</th>'+th+'<th>Cambio</th><th>Quién</th><th>Motivo</th></tr></thead><tbody>'+body+'</tbody></table></div>'
 +(sl.length?'':'<div class="empty"><b>Sin cambios para este filtro</b><button class="btn" data-act="fclear">Quitar filtro</button></div>')
 +'<div class="pg"><span>'+(rows.length?((p-1)*PER+1)+'–'+((p-1)*PER+sl.length)+' de '+rows.length:'0 de 0')+'</span><span style="display:flex;gap:8px"><button class="btn" data-pg="-1"'+(p<=1?' disabled style="opacity:.5"':'')+'>Anterior</button><button class="btn" data-pg="1"'+(p>=pages?' disabled style="opacity:.5"':'')+'>Siguiente</button></span></div></div>'}
function render(){
 document.getElementById('side').innerHTML=sideHtml(false);
 var modes=[['normal','Normal'],['loading','Cargando'],['error','Error'],['ro','Solo lectura']];
 document.getElementById('root').innerHTML=
 '<div class="head"><h1>Medios de pago</h1><p>Qué medios usa el instituto para cobrar.</p></div>'
 +'<div class="mock"><span>Solo mockup:</span><div class="seg" role="group" aria-label="Estado del mockup">'+modes.map(function(m){return '<button data-mode="'+m[0]+'" aria-pressed="'+(S.mode===m[0])+'">'+m[1]+'</button>'}).join('')+'</div></div>'
 +'<div class="seg" role="tablist" style="align-self:flex-start"><button role="tab" data-tab="medios" aria-selected="'+(S.tab==='medios')+'">Medios</button><button role="tab" data-tab="audit" aria-selected="'+(S.tab==='audit')+'">Auditoría</button></div>'
 +(S.tab==='medios'?mediosHtml():auditHtml());
 renderDlg();
}
function renderDlg(){
 var L=document.getElementById('layer'),d=S.dlg,h='';
 if(S.drawer)h+='<div class="scrim" data-act="dclose" style="place-items:stretch"></div><aside class="drawer" role="dialog" aria-modal="true" aria-label="Menú">'+sideHtml(true)+'</aside>';
 if(d){var m=d.key==='notif'?{name:'Avisos de facturación'}:S.m[d.key],cur=d.key==='notif'?S.notif:S.m[d.key].on,nx=!cur,len=d.reason.length,ok=len>=5&&len<=500&&!d.err;
  h+='<div class="scrim" data-act="dcancel"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dt" onclick="event.stopPropagation()"><h2 id="dt">'+(nx?'Activar ':'Desactivar ')+m.name+'</h2>'
  +'<table><thead><tr><th></th><th>Hoy</th><th>Nuevo</th><th>Diferencia</th></tr></thead><tbody><tr><td><b>'+m.name+'</b></td><td>'+(cur?'Activo':'Inactivo')+'</td><td>'+(nx?'Activo':'Inactivo')+'</td><td><span class="pill p-'+(nx?'s':'w')+'">'+(nx?'Se activa':'Se desactiva')+'</span></td></tr></tbody></table>'
  +(d.err?'<div class="banner b-d" role="alert">'+ic('warn')+'<span>No se puede apagar el último medio digital mientras haya cobros online abiertos.</span></div>':'')
  +'<div><label class="f" for="rs">Motivo</label><textarea id="rs" maxlength="500" placeholder="Por qué hacés este cambio">'+esc(d.reason)+'</textarea><div class="cnt"><span>'+(len>0&&len<5?'Mínimo 5 caracteres':'')+'</span><span>'+len+'/500</span></div></div>'
  +'<div class="acts"><button class="btn" data-act="dcancel">Cancelar</button><button class="btn pri" data-act="dok"'+(ok?'':' disabled')+'>Confirmar</button></div></div></div>'}
 if(S.toast)h+='<div class="toast" role="status">'+ic('ok')+S.toast+'</div>';
 var ta=document.activeElement&&document.activeElement.id==='rs',pos=ta?document.activeElement.selectionStart:0;
 L.innerHTML=h;
 if(d){var t=document.getElementById('rs');if(t&&(ta||d.fresh)){t.focus();t.setSelectionRange(pos||t.value.length,pos||t.value.length);d.fresh=false}}
 var dc=document.getElementById('dclose');if(dc&&S.drawerFresh){dc.focus();S.drawerFresh=false}
}
function toast(t){S.toast=t;renderDlg();clearTimeout(S.tt);S.tt=setTimeout(function(){S.toast=null;renderDlg()},2600)}
function theme(){var r=document.documentElement,d=r.getAttribute('data-theme')==='dark'||(!r.getAttribute('data-theme')&&matchMedia('(prefers-color-scheme: dark)').matches);r.setAttribute('data-theme',d?'light':'dark')}
document.addEventListener('click',function(e){
 var t=e.target.closest('[data-act],[data-sw],[data-tab],[data-mode],[data-tip],[data-pg]');
 if(!t){if(S.openTip||S.openFilter){if(!e.target.closest('.pop,.fpop')){S.openTip=null;S.openFilter=false;render()}}return}
 var a=t.dataset;
 if(a.sw){S.dlg={key:a.sw,reason:'',err:false,fresh:true};render();return}
 if(a.tab){S.tab=a.tab;S.openTip=null;S.openFilter=false;render();return}
 if(a.mode){S.mode=a.mode;render();return}
 if(a.tip){S.openTip=S.openTip===a.tip?null:a.tip;render();return}
 if(a.pg){S.page=Math.max(1,S.page+ +a.pg);render();return}
 switch(a.act){
  case 'theme':theme();break;
  case 'logout':toast('Sesión cerrada (mockup)');S.drawer=false;renderDlg();break;
  case 'retry':S.mode='normal';render();break;
  case 'filt':S.openFilter=!S.openFilter;render();break;
  case 'fclear':S.filter=null;S.page=1;S.openFilter=false;render();break;
  case 'dcancel':S.dlg=null;render();break;
  case 'dclose':S.drawer=false;renderDlg();document.getElementById('hamb').focus();break;
  case 'dok':{var d=S.dlg,k=d.key;
   if(k==='transfer'&&S.m.transfer.on){d.err=true;render();break}
   if(k==='notif')S.notif=!S.notif;else S.m[k].on=!S.m[k].on;
   var nm=k==='notif'?'Avisos de facturación':S.m[k].name,on=k==='notif'?S.notif:S.m[k].on;
   S.log.unshift([nowStr(),nm,on?'Activado':'Desactivado','Marcela Ferreyra',d.reason]);S.dlg=null;render();toast(nm+(on?' activado':' desactivado'));break}
 }
});
document.addEventListener('input',function(e){if(e.target.id==='rs'){S.dlg.reason=e.target.value.slice(0,500);S.dlg.err=false;renderDlg()}
 if(e.target.dataset.fv!==undefined){var all=['Efectivo','Transferencia','Pasarela online','Avisos de facturación'],cur=S.filter||all.slice(),n=e.target.dataset.fv;
  cur=e.target.checked?cur.concat([n]):cur.filter(function(x){return x!==n});S.filter=cur.length===all.length?null:cur;S.page=1;render()}});
document.addEventListener('keydown',function(e){if(e.key==='Escape'){if(S.dlg){S.dlg=null;render()}else if(S.drawer){S.drawer=false;renderDlg()}else if(S.openTip||S.openFilter){S.openTip=null;S.openFilter=false;render()}}});
document.getElementById('hamb').addEventListener('click',function(){S.drawer=true;S.drawerFresh=true;renderDlg()});
render();
</script>

```
