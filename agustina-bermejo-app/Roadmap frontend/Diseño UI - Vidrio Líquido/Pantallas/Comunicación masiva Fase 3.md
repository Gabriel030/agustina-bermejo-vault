---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Envíos masivos por correo
rol: —
archivo original: Comunicación masiva Fase 3.html
artifact: https://claude.ai/artifact/YPHfQ32xUMNexnwqfVQASr
diseño: Dirección B
estado: mockup aprobado
fecha: 2026-11-18
---

# Comunicación masiva Fase 3

Mockup aprobado de la Fase 3 de comunicación masiva (el título del HTML es «Envíos masivos por correo»). Relacionado con [[Épica 29 - Salida a producción y operación real]].

Enlace al mockup: https://claude.ai/artifact/YPHfQ32xUMNexnwqfVQASr

## HTML del mockup

```html
<!doctype html><html><head><meta charset=utf8><meta name=viewport content="width=device-width,initial-scale=1,viewport-fit=cover"><style>:root{color-scheme:light;box-sizing:border-box;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}html{scroll-padding-top:env(safe-area-inset-top,0px)}body{margin:0;padding:0;font:14px -apple-system,BlinkMacSystemFont,sans-serif;background:#fff;color:#000}img{max-width:100%}[hidden]:not([hidden=until-found i]){display:none!important}</style></head><body>
<title>Envíos masivos por correo</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap">
<style>
/* Layout: barra de demo arriba + marco de app (cabecera, contenido en una columna). Tokens del diseño b del repo. */
:root{
  --bg1:oklch(97.3% .003 265);--surface:oklch(100% 0 0);--table-head:oklch(96% .005 258);--border:oklch(92.1% .009 265);
  --ink:oklch(23.3% .024 274);--ink-soft:oklch(44.8% .034 270);--ink-faint:oklch(51.5% .033 270);
  --accent:oklch(50.2% .092 226);--accent-soft:oklch(94.8% .018 218);--on-accent:oklch(100% 0 0);
  --success:oklch(51.8% .11 158);--success-bg:oklch(95.2% .022 160);--success-ink:oklch(40.8% .082 160);
  --warning:oklch(56.5% .126 65);--warning-bg:oklch(95.8% .038 85);--warning-ink:oklch(45.4% .1 68);
  --danger:oklch(54.3% .174 30);--danger-bg:oklch(93.9% .025 27);--danger-ink:oklch(49% .16 30);
  --neutral-bg:oklch(94.2% .007 261);--neutral-ink:oklch(43.3% .032 271);--dialog-bg:var(--surface);
  --row-hover:oklch(96.5% .006 258);--overlay-bg:oklch(23.3% .024 274 / .45);--sh-overlay:0 8px 24px -8px oklch(23% .024 274 / .18);
  --r-card:12px;--r-ctl:8px;--r-dialog:16px;
  --font:'Inter',system-ui,-apple-system,'Segoe UI',sans-serif;
}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){
  --bg1:oklch(19.2% .015 272);--surface:oklch(23.2% .02 272);--table-head:oklch(27% .023 270);--border:oklch(32.6% .026 270);
  --ink:oklch(94.9% .008 271);--ink-soft:oklch(78.7% .023 272);--ink-faint:oklch(67.1% .029 272);
  --accent:oklch(76.9% .104 218);--accent-soft:oklch(30% .037 222);--on-accent:oklch(19.2% .015 272);
  --success:oklch(76.1% .135 157);--success-bg:oklch(28.3% .045 154);--success-ink:var(--success);
  --warning:oklch(79.4% .134 81);--warning-bg:oklch(29.1% .041 85);--warning-ink:var(--warning);
  --danger:oklch(74% .126 28);--danger-bg:oklch(27% .046 27);--danger-ink:var(--danger);
  --neutral-bg:oklch(28.6% .023 271);--neutral-ink:oklch(78.7% .023 272);--dialog-bg:oklch(26% .021 272);
  --row-hover:oklch(26% .021 271);--overlay-bg:oklch(0% 0 0 / .6);--sh-overlay:0 8px 24px -8px rgb(0 0 0 / .5);color-scheme:dark}}
:root[data-theme="dark"]{
  --bg1:oklch(19.2% .015 272);--surface:oklch(23.2% .02 272);--table-head:oklch(27% .023 270);--border:oklch(32.6% .026 270);
  --ink:oklch(94.9% .008 271);--ink-soft:oklch(78.7% .023 272);--ink-faint:oklch(67.1% .029 272);
  --accent:oklch(76.9% .104 218);--accent-soft:oklch(30% .037 222);--on-accent:oklch(19.2% .015 272);
  --success:oklch(76.1% .135 157);--success-bg:oklch(28.3% .045 154);--success-ink:var(--success);
  --warning:oklch(79.4% .134 81);--warning-bg:oklch(29.1% .041 85);--warning-ink:var(--warning);
  --danger:oklch(74% .126 28);--danger-bg:oklch(27% .046 27);--danger-ink:var(--danger);
  --neutral-bg:oklch(28.6% .023 271);--neutral-ink:oklch(78.7% .023 272);--dialog-bg:oklch(26% .021 272);
  --row-hover:oklch(26% .021 271);--overlay-bg:oklch(0% 0 0 / .6);--sh-overlay:0 8px 24px -8px rgb(0 0 0 / .5);color-scheme:dark}
*{box-sizing:border-box}
body{background:var(--bg1);color:var(--ink);font-family:var(--font);font-size:14px;line-height:1.5;margin:0;
  padding-block:0 48px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
button{font:inherit;color:inherit;cursor:pointer}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.wrap{max-width:1080px;margin:0 auto}
svg.i{width:1em;height:1em;stroke:currentColor;fill:none;stroke-width:2;stroke-linecap:round;stroke-linejoin:round;flex:none}
/* demo bar */
.demo{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);margin:16px 0;padding:12px 14px;display:flex;flex-wrap:wrap;gap:10px 18px;align-items:center}
.demo .grp{display:flex;align-items:center;gap:8px;flex-wrap:wrap;min-width:0}
.demo .lbl{font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint)}
.seg{display:inline-flex;background:var(--neutral-bg);border-radius:var(--r-ctl);padding:3px;gap:2px;flex-wrap:wrap}
.seg button{border:0;background:transparent;padding:6px 12px;border-radius:6px;font-size:13px;font-weight:500;color:var(--ink-soft);min-height:32px}
.seg button[aria-selected="true"],.seg button[aria-pressed="true"]{background:var(--accent);color:var(--on-accent)}
/* app frame */
.app{display:flex;flex-direction:column;gap:20px}
.top{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:12px 0;border-bottom:1px solid var(--border);color:var(--ink-soft);font-size:13px}
.top b{color:var(--ink)}
.crumb{display:flex;gap:6px;align-items:center;font-size:13px;color:var(--ink-soft)}
.crumb button{background:none;border:0;padding:0;color:var(--accent);font-weight:500}
.head{display:flex;justify-content:space-between;align-items:flex-start;gap:12px 16px;flex-wrap:wrap}
.head h1{font-size:22px;line-height:1.25;margin:0;font-weight:700;text-wrap:balance}
.head .sub{color:var(--ink-soft);margin:4px 0 0}
.head .act{display:flex;gap:8px;flex-wrap:wrap}
.card{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card)}
.pad{padding:20px}
.btn{display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:40px;padding:0 16px;border-radius:var(--r-ctl);border:1px solid var(--border);background:var(--surface);color:var(--ink);font-weight:600;font-size:14px}
.btn:hover:not(:disabled){background:var(--row-hover)}
.btn.grad{background:linear-gradient(var(--accent),var(--accent));border-color:color-mix(in oklch,var(--accent) 78%,black);color:var(--on-accent)}
.btn.grad:hover:not(:disabled){background:linear-gradient(color-mix(in oklch,var(--accent) 88%,black),color-mix(in oklch,var(--accent) 88%,black))}
.btn.dest{background:var(--danger);border-color:var(--danger);color:var(--on-accent)}
.btn.dest-o{color:var(--danger);border-color:color-mix(in oklch,var(--danger) 45%,var(--border))}
.btn:disabled{opacity:.5;cursor:not-allowed}
.chips{display:flex;gap:8px;flex-wrap:wrap}
.chip{border:1px solid var(--border);background:var(--surface);border-radius:999px;padding:6px 14px;font-size:13px;font-weight:500;color:var(--ink-soft);min-height:36px;display:inline-flex;gap:8px;align-items:center}
.chip .n{font-variant-numeric:tabular-nums;color:var(--ink-faint);font-size:12px}
.chip[aria-pressed="true"]{background:var(--accent-soft);border-color:var(--accent);color:var(--accent)}
.chip[aria-pressed="true"] .n{color:var(--accent)}
.pill{display:inline-flex;align-items:center;gap:6px;border-radius:999px;padding:3px 11px;font-size:11px;font-weight:700;white-space:nowrap;width:fit-content}
.pill.success{background:var(--success-bg);color:var(--success-ink)}.pill.warning{background:var(--warning-bg);color:var(--warning-ink)}
.pill.danger{background:var(--danger-bg);color:var(--danger-ink)}.pill.accent{background:var(--accent-soft);color:var(--accent)}
.pill.neutral{background:var(--neutral-bg);color:var(--neutral-ink)}
/* table */
.tw{overflow-x:auto}
table{width:100%;border-collapse:collapse}
th{background:var(--table-head);text-align:left;font-size:12px;text-transform:uppercase;letter-spacing:.04em;color:var(--ink-soft);padding:10px 16px;font-weight:700;white-space:nowrap}
td{padding:12px 16px;border-top:1px solid var(--border);vertical-align:middle}
tbody tr:hover{background:var(--row-hover)}
td .name{font-weight:600}
td .muted,.muted{color:var(--ink-soft);font-size:12px}
.prog{display:flex;flex-direction:column;gap:4px;min-width:150px}
.prog span{font-size:12px;color:var(--ink-soft);font-variant-numeric:tabular-nums}
.bar{height:8px;border-radius:999px;background:var(--neutral-bg);overflow:hidden}
.bar>i{display:block;height:100%;border-radius:999px;background:var(--accent)}
.bar.big{height:10px}
.rowlink{background:none;border:0;padding:0;text-align:left;font-weight:600;color:var(--ink)}
.rowlink:hover{color:var(--accent)}
.rowlink:focus-visible{outline-offset:3px}
.pager{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:12px 16px;border-top:1px solid var(--border);flex-wrap:wrap;color:var(--ink-soft);font-size:13px}
.pager .btn{min-height:36px;padding:0 12px}
/* stat cards */
.stats{display:grid;grid-template-columns:repeat(4,1fr);gap:12px}
.stat{padding:16px 18px;display:flex;flex-direction:column;gap:6px;min-width:0}
.stat .t{display:flex;align-items:center;gap:8px;font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-faint)}
.stat .v{font-size:30px;font-weight:700;line-height:1.1;font-variant-numeric:tabular-nums;display:flex;align-items:center;gap:10px}
.stat .ic{width:28px;height:28px;border-radius:8px;display:grid;place-items:center;font-size:15px}
.ic.success{background:var(--success-bg);color:var(--success-ink)}.ic.danger{background:var(--danger-bg);color:var(--danger-ink)}
.ic.neutral{background:var(--neutral-bg);color:var(--neutral-ink)}.ic.warning{background:var(--warning-bg);color:var(--warning-ink)}.ic.accent{background:var(--accent-soft);color:var(--accent)}
.tip{position:relative;display:inline-flex;color:var(--ink-faint);cursor:help;font-size:14px;border-radius:50%;background:none;border:0;padding:0}
.tip::after{content:attr(data-tip);position:absolute;left:50%;bottom:calc(100% + 8px);transform:translateX(-50%);width:max-content;max-width:min(240px,calc(100vw - 48px));background:var(--ink);color:var(--bg1);
  padding:8px 10px;border-radius:8px;font-size:12px;font-weight:500;line-height:1.4;text-transform:none;letter-spacing:0;opacity:0;pointer-events:none;transition:opacity .12s;z-index:5;white-space:normal;text-align:left}
.tip:hover::after,.tip:focus-visible::after{opacity:1}
.eta{display:flex;align-items:center;gap:8px;color:var(--ink-soft);font-size:13px;flex-wrap:wrap}
.eta b{color:var(--ink)}
/* stepper */
.stepper{display:flex;align-items:center}
.step{display:flex;flex-direction:column;align-items:center;gap:6px;font-size:12px;color:var(--ink-soft);font-weight:500;text-align:center}
.dot{width:32px;height:32px;border-radius:50%;display:grid;place-items:center;font-weight:700;font-size:13px;background:var(--neutral-bg);color:var(--ink-soft)}
.step.done .dot{background:var(--success);color:var(--on-accent)}
.step.on .dot{background:var(--accent);color:var(--on-accent);box-shadow:0 0 0 4px var(--accent-soft)}
.step.on{color:var(--ink);font-weight:700}
.line{flex:1;height:2px;background:var(--neutral-bg);margin:0 8px;transform:translateY(-10px)}
.line.done{background:var(--success)}
/* notice */
.notice{display:flex;gap:12px;padding:14px 16px;border-radius:var(--r-card);align-items:flex-start;border:1px solid var(--border)}
.notice.danger{background:var(--danger-bg);color:var(--danger-ink);border-color:color-mix(in oklch,var(--danger) 40%,var(--border))}
.notice.accent{background:var(--accent-soft);color:var(--ink)}
.notice .i{margin-top:3px;font-size:16px}
.notice p{margin:2px 0 0;color:var(--ink-soft)}
.notice.danger p{color:var(--danger-ink)}
.sumgrid{display:grid;grid-template-columns:repeat(3,1fr);gap:12px}
.step{position:relative}.sticky{display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap}
/* empty, skeleton, error */
.empty{display:flex;flex-direction:column;align-items:center;text-align:center;padding:48px 20px;gap:8px}
.empty .ic{width:48px;height:48px;font-size:22px;border-radius:12px}
.empty h3{margin:4px 0 0;font-size:16px}.empty p{margin:0;color:var(--ink-soft);max-width:380px}
.sk{border-radius:6px;background:linear-gradient(90deg,var(--neutral-bg) 0%,var(--row-hover) 50%,var(--neutral-bg) 100%);background-size:200% 100%;animation:sh 1.4s infinite}
@keyframes sh{to{background-position:-200% 0}}
@media (prefers-reduced-motion:reduce){.sk{animation:none}}
/* dialog */
.scrim{position:fixed;inset:0;background:var(--overlay-bg);display:grid;place-items:center;padding:16px;z-index:30}
.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-dialog);box-shadow:var(--sh-overlay);width:100%;max-width:460px;padding:24px;display:flex;flex-direction:column;gap:14px;max-height:100%;overflow:auto}
.dlg h2{margin:0;font-size:18px}.dlg p{margin:0;color:var(--ink-soft)}
.dlg .foot{display:flex;justify-content:flex-end;gap:8px;flex-wrap:wrap;margin-top:4px}
.dlg ul{margin:0;padding:0;list-style:none;display:flex;flex-direction:column;gap:8px}
.dlg li{display:flex;gap:10px;align-items:flex-start;color:var(--ink-soft)}
.dlg li .i{margin-top:3px;color:var(--ink-faint)}
textarea{width:100%;min-height:88px;resize:vertical;border:1px solid var(--border);border-radius:var(--r-ctl);background:var(--surface);color:var(--ink);font:inherit;padding:10px 12px}
.fld label{font-weight:600;display:block;margin-bottom:6px}
.fld .hint{display:flex;justify-content:space-between;font-size:12px;color:var(--ink-faint);margin-top:4px}
.toast{position:fixed;bottom:calc(20px + env(safe-area-inset-bottom,0px));left:50%;transform:translateX(-50%);background:var(--ink);color:var(--bg1);padding:12px 18px;border-radius:10px;font-weight:600;z-index:40;max-width:calc(100% - 32px)}
.note{font-size:12px;color:var(--ink-faint);margin:0}
/* mobile: tabla densa -> card por fila */
@media (max-width:767px){
  .stats{grid-template-columns:repeat(2,1fr)}.sumgrid{grid-template-columns:1fr}
  .head .act{width:100%}.head .act .btn{flex:1}
  table.cards thead{display:none}
  table.cards,table.cards tbody,table.cards tr,table.cards td{display:block;width:100%}
  table.cards tr{padding:14px 16px;border-top:1px solid var(--border)}
  table.cards tr:first-child{border-top:0}
  table.cards td{border:0;padding:3px 0;display:flex;justify-content:space-between;gap:12px;align-items:center}
  table.cards td::before{content:attr(data-l);font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.04em;color:var(--ink-faint);flex:none}
  table.cards td.ttl{display:block;padding-bottom:6px}table.cards td.ttl::before{display:none}
  table.cards td.full{display:block}table.cards td.full::before{display:block;margin-bottom:4px}
  .step span.l{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0)}.step.on span.l{position:static;width:auto;height:auto;overflow:visible;clip:auto}
  .dlg{padding:20px}.dlg .foot .btn{flex:1}
}
</style>
<div class="wrap">
  <div class="demo" role="group" aria-label="Controles de la demostración">
    <div class="grp"><span class="lbl">Pantalla</span>
      <div class="seg" id="screens" role="tablist">
        <button role="tab" data-s="list">1 Lista</button><button role="tab" data-s="detail">2 Detalle</button>
        <button role="tab" data-s="confirm">3 Confirmar</button><button role="tab" data-s="cancel">4 Cancelar</button>
      </div></div>
    <div class="grp" id="gState"><span class="lbl">Estado</span><div class="seg" id="state"></div></div>
    <div class="grp"><span class="lbl">Rol</span><div class="seg" id="role">
      <button data-r="Director" aria-pressed="true">Director</button><button data-r="Administrativo" aria-pressed="false">Administrativo</button></div></div>
    <div class="grp"><button class="btn" id="theme" style="min-height:36px"><svg class="i" viewBox="0 0 24 24"><path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/></svg><span>Tema</span></button></div>
  </div>
  <div class="app" id="app"></div>
</div>
<div id="layer"></div><div id="toast"></div>
<script>
const $=s=>document.querySelector(s);
const IC={
 send:'<path d="M22 2 11 13"/><path d="M22 2 15 22l-4-9-9-4z"/>',
 alert:'<path d="M12 9v4"/><path d="M12 17h.01"/><path d="M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z"/>',
 ban:'<circle cx="12" cy="12" r="10"/><path d="m4.9 4.9 14.2 14.2"/>',
 clock:'<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
 info:'<circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/>',
 plus:'<path d="M12 5v14M5 12h14"/>',
 mail:'<rect x="2" y="4" width="20" height="16" rx="2"/><path d="m22 7-10 6L2 7"/>',
 users:'<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.9"/><path d="M16 3.1a4 4 0 0 1 0 7.8"/>',
 cal:'<rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/>',
 check:'<path d="M20 6 9 17l-5-5"/>',
 left:'<path d="m15 18-6-6 6-6"/>',right:'<path d="m9 18 6-6-6-6"/>',
 retry:'<path d="M3 12a9 9 0 0 1 15-6.7L21 8"/><path d="M21 3v5h-5"/><path d="M21 12a9 9 0 0 1-15 6.7L3 16"/><path d="M3 21v-5h5"/>',
 cloud:'<path d="M17.5 19a4.5 4.5 0 1 0-1.4-8.8A6 6 0 1 0 6 18"/><path d="m2 2 20 20"/>'};
const ic=(n,c='')=>`<svg class="i ${c}" viewBox="0 0 24 24" aria-hidden="true">${IC[n]}</svg>`;
const tip=t=>`<button type="button" class="tip" aria-label="Más información: ${t}" data-tip="${t}">${ic('info')}</button>`;
const fmt=n=>n.toLocaleString('es-AR');
const ST={DRAFT:['Borrador','neutral'],CONFIRMED:['Confirmado','accent'],SENDING:['Enviando','warning'],COMPLETED:['Completado','success'],CANCELLED:['Cancelado','danger']};
const pill=(s,t)=>`<span class="pill ${t}">${s}</span>`;
const spill=k=>pill(ST[k][0],ST[k][1]);

const B=[
 {id:1,n:'Recordatorio de cuotas de noviembre',c:'Cobranzas',st:'SENDING',sent:120,tot:500,by:'Lucía Ferrero',cf:'Ramiro Cáceres',d:'17 nov 2026'},
 {id:2,n:'Aviso de mesas de examen de diciembre',c:'Académico',st:'DRAFT',sent:0,tot:72,by:'Julián Paredes',cf:null,d:'17 nov 2026'},
 {id:3,n:'Cierre de inscripción a cursos 2027',c:'Inscripciones',st:'CONFIRMED',sent:0,tot:310,by:'Lucía Ferrero',cf:'Ramiro Cáceres',d:'16 nov 2026'},
 {id:4,n:'Cambio de horario de la sede centro',c:'Institucional',st:'COMPLETED',sent:184,tot:184,by:'Marina Olivera',cf:'Ramiro Cáceres',d:'12 nov 2026'},
 {id:5,n:'Entrega de certificados de octubre',c:'Académico',st:'COMPLETED',sent:96,tot:96,by:'Julián Paredes',cf:'Ramiro Cáceres',d:'05 nov 2026'},
 {id:6,n:'Encuesta de satisfacción 2026',c:'Institucional',st:'CANCELLED',sent:41,tot:420,by:'Marina Olivera',cf:'Ramiro Cáceres',d:'29 oct 2026'},
 {id:7,n:'Recordatorio de cuotas de octubre',c:'Cobranzas',st:'COMPLETED',sent:478,tot:478,by:'Lucía Ferrero',cf:'Ramiro Cáceres',d:'14 oct 2026'}];

const FN=['Valentina','Mateo','Camila','Santiago','Lucía','Joaquín','Martina','Benjamín','Sofía','Tomás','Julieta','Agustín','Florencia','Nicolás','Paula','Facundo','Rocío','Lautaro','Milagros','Emiliano'];
const LN=['Aguirre','Benítez','Cabrera','Domínguez','Escobar','Fernández','Giménez','Herrera','Ibarra','Juárez','Luna','Medina','Navarro','Ortiz','Peralta','Quiroga','Rojas','Sosa','Torres','Vera'];
const DOM=['gmail.com','hotmail.com','outlook.com','yahoo.com.ar'];
const REASON={OPTED_OUT:'Se dio de baja de los avisos',NO_CONSENT:'No dio consentimiento',NO_CHANNEL_ADDRESS:'No tiene correo cargado'};
let seed=7;const rnd=()=>(seed=(seed*16807)%2147483647)/2147483647;
const R=[];for(let i=0;i<500;i++){const f=FN[Math.floor(rnd()*20)],l=LN[Math.floor(rnd()*20)];
  const mail=f[0].toLowerCase()+'*'.repeat(5)+Math.floor(rnd()*9)+'@'+DOM[Math.floor(rnd()*4)];
  let s='PENDING',why=null;
  if(i<120)s='SENT';else if(i<126){s='FAILED';why='Casilla inexistente (rebote)'}
  else if(i<164){s='EXCLUDED';const k=['OPTED_OUT','NO_CONSENT','NO_CHANNEL_ADDRESS'][i%3];why=k}
  R.push({n:f+' '+l,m:k=>k,mail:why==='NO_CHANNEL_ADDRESS'?'Sin dirección':mail,s,why});}
const RS={SENT:['Enviado','success'],FAILED:['Fallido','danger'],EXCLUDED:['Excluido','neutral'],PENDING:['Pendiente','warning']};
const rcount=k=>R.filter(r=>r.s===k).length;

const S={cancelled:false,screen:'list',role:'Director',state:'ok',filter:'ALL',rf:'ALL',page:1,dlg:null,cancelReason:'',toast:null};
const STATES={list:[['ok','Con datos'],['loading','Cargando'],['empty','Vacío'],['error','Error']],detail:[['ok','Normal']],confirm:[['ok','Con elegibles'],['409','Error 409']],cancel:[['ok','Normal']]};

function listView(){
  const top=`<div class="head"><div><h1>Envíos masivos</h1><p class="sub">Correos que se mandan a muchas personas a la vez.</p></div>
   <div class="act">${S.state==='empty'?'':`<button class="btn grad" data-go="confirm">${ic('plus')}Nuevo envío</button>`}</div></div>`;
  if(S.state==='loading')return top+`<div class="card pad" aria-busy="true" aria-label="Cargando envíos">${[0,1,2,3,4].map(()=>`<div style="display:flex;gap:16px;padding:12px 0"><div class="sk" style="height:18px;flex:2"></div><div class="sk" style="height:18px;flex:1"></div><div class="sk" style="height:18px;flex:1"></div></div>`).join('')}</div>`;
  if(S.state==='error')return top+`<div class="card" role="alert"><div class="empty"><div class="ic danger" style="display:grid;place-items:center;border-radius:12px;width:48px;height:48px">${ic('cloud')}</div><h3>No pudimos cargar los envíos</h3><p>Revisá tu conexión e intentá de nuevo. Si el problema sigue, avisá a soporte con el código de seguimiento.</p><button class="btn" data-st="ok" style="margin-top:8px">${ic('retry')}Reintentar</button><span class="muted">Código: 7f3a-91c2</span></div></div>`;
  if(S.state==='empty')return top+`<div class="card"><div class="empty"><div class="ic accent" style="display:grid;place-items:center;border-radius:12px;width:48px;height:48px">${ic('mail')}</div><h3>Todavía no hay envíos masivos</h3><p>Creá el primero para avisar a un grupo de alumnos, docentes o familias por correo.</p><button class="btn grad" data-go="confirm" style="margin-top:8px">${ic('plus')}Nuevo envío</button></div></div>`;
  const fl=[['ALL','Todos']].concat(Object.entries(ST).map(([k,v])=>[k,v[0]]));
  const cnt=k=>k==='ALL'?B.length:B.filter(b=>b.st===k).length;
  const rows=B.filter(b=>S.filter==='ALL'||b.st===S.filter);
  const dir=S.role==='Director';
  const chips=`<div class="chips" role="group" aria-label="Filtrar por estado">${fl.map(([k,l])=>`<button class="chip" data-f="${k}" aria-pressed="${S.filter===k}">${l}<span class="n">${cnt(k)}</span></button>`).join('')}</div>`;
  const body=rows.length?`<div class="tw"><table class="cards"><thead><tr><th>Envío</th><th>Categoría</th><th>Canal</th><th>Estado</th><th>Avance</th><th>Creado por</th>${dir?'<th>Confirmado por</th>':''}<th>Fecha</th></tr></thead><tbody>
  ${rows.map(b=>`<tr><td class="ttl"><button class="rowlink" data-open="${b.id}">${b.n}</button></td><td data-l="Categoría">${b.c}</td><td data-l="Canal">Correo</td><td data-l="Estado">${spill(b.st)}</td>
   <td data-l="Avance" class="full"><div class="prog"><div class="bar"><i style="width:${b.sent/b.tot*100}%"></i></div><span>${b.st==='DRAFT'?`${fmt(b.tot)} destinatarios`:`${fmt(b.sent)} de ${fmt(b.tot)} enviados`}</span></div></td>
   <td data-l="Creado por">${b.by}</td>${dir?`<td data-l="Confirmado por">${b.cf??'<span class="muted">Sin confirmar</span>'}</td>`:''}<td data-l="Fecha">${b.d}</td></tr>`).join('')}</tbody></table></div>`
   :`<div class="empty"><h3>No hay envíos en este estado</h3><p>Probá con otro filtro.</p></div>`;
  return top+chips+`<div class="card">${body}</div>`;
}

function detailView(){
  const can=S.cancelled,sent=120,failed=rcount('FAILED'),exc=rcount('EXCLUDED'),pend=can?0:rcount('PENDING'),disc=can?rcount('PENDING'):0;
  const pct=Math.round(sent/500*100);
  const st=(t,tp,v,c,i)=>`<div class="card stat"><div class="t">${t}${tip(tp)}</div><div class="v"><span class="ic ${c}">${ic(i)}</span>${fmt(v)}</div></div>`;
  const fl=[['ALL','Todos',500],['SENT','Enviados',sent],['FAILED','Fallidos',failed],['EXCLUDED','Excluidos',exc],['PENDING','Pendientes',pend]];
  const list=R.filter(r=>S.rf==='ALL'||r.s===S.rf);const pages=Math.ceil(list.length/25);if(S.page>pages)S.page=1;
  const pg=list.slice((S.page-1)*25,S.page*25);
  return `<div class="crumb"><button data-go="list">Envíos masivos</button>${ic('right')}<span>Recordatorio de cuotas de noviembre</span></div>
  <div class="head"><div><h1>Recordatorio de cuotas de noviembre</h1><p class="sub" style="display:flex;gap:10px;align-items:center;flex-wrap:wrap">${spill(can?'CANCELLED':'SENDING')}<span>Cobranzas · Correo · Creado por Lucía Ferrero${S.role==='Director'?' · Confirmado por Ramiro Cáceres':''}</span></p></div>
   <div class="act">${can?'':`<button class="btn dest-o" data-dlg="cancel">${ic('ban')}Cancelar pendientes</button>`}</div></div>
  <div class="stats">${st('Enviados','Correos entregados al servidor de envío.','120','success','check').replace('>120<','>'+sent+'<')}
   ${st('Fallidos','Correos que rebotaron o no pudieron enviarse.',failed,'danger','alert')}
   ${st('Excluidos','Personas que no cumplen las reglas de envío: baja, sin consentimiento o sin correo.',exc,'neutral','ban')}
   ${can?st('Descartados','Pendientes que se cancelaron y no se van a enviar.',disc,'neutral','ban'):st('Pendientes','Correos que todavía esperan su turno de envío.',pend,'warning','clock')}</div>
  <div class="card pad" style="display:flex;flex-direction:column;gap:14px">
   <div><div style="display:flex;justify-content:space-between;gap:8px;font-size:13px;margin-bottom:6px"><span style="color:var(--ink-soft)">${sent} de 500 enviados</span><b style="font-variant-numeric:tabular-nums">${pct}%</b></div>
   <div class="bar big" role="progressbar" aria-label="Avance del envío" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${pct}"><i style="width:${pct}%"></i></div></div>
   <div class="eta">${can?`${ic('ban')}<span>Cancelado el 17 de noviembre. Motivo: ${S.reasonSaved}</span>`:`${ic('cal')}<span>Fin estimado: <b>viernes 20 de noviembre</b></span>${tip('Se calcula con los 336 pendientes y los correos libres por día: el cupo diario es de 300 y se comparte con los mails del sistema.')}`}</div></div>
  <div class="chips" role="group" aria-label="Filtrar destinatarios por estado">${fl.map(([k,l,n])=>`<button class="chip" data-rf="${k}" aria-pressed="${S.rf===k}">${l}<span class="n">${n}</span></button>`).join('')}</div>
  <div class="card"><div class="tw"><table class="cards"><thead><tr><th>Destinatario</th><th>Correo</th><th>Estado</th><th>Motivo</th></tr></thead><tbody>
   ${pg.map(r=>`<tr><td class="ttl"><span class="name">${r.n}</span></td><td data-l="Correo">${r.mail}</td><td data-l="Estado">${pill(RS[r.s][0],RS[r.s][1])}</td>
   <td data-l="Motivo">${r.why?(REASON[r.why]?`<span title="${r.why}">${REASON[r.why]}</span>`:r.why):'<span class="muted">—</span>'}</td></tr>`).join('')}</tbody></table></div>
   <div class="pager"><span>Mostrando ${(S.page-1)*25+1}–${Math.min(S.page*25,list.length)} de ${fmt(list.length)}</span>
   <span style="display:flex;gap:8px;align-items:center"><button class="btn" data-pg="-1" ${S.page===1?'disabled':''} aria-label="Página anterior">${ic('left')}</button><span>Página ${S.page} de ${pages}</span><button class="btn" data-pg="1" ${S.page===pages?'disabled':''} aria-label="Página siguiente">${ic('right')}</button></span></div></div>`;
}

function confirmView(){
  const none=S.state==='409';
  const steps=['Segmento','Plantilla','Vista previa','Confirmar'];
  const sp=`<div class="card pad"><div class="stepper" role="list" aria-label="Pasos del asistente">${steps.map((s,i)=>`<div class="step ${i<3?'done':'on'}" role="listitem" ${i===3?'aria-current="step"':''}><div class="dot">${i<3?ic('check'):i+1}</div><span class="l">${s}</span></div>${i<3?`<div class="line ${i<2?'done':''}"></div>`:''}`).join('')}</div></div>`;
  const sm=(t,tp,v,c,i)=>`<div class="card stat"><div class="t">${t}${tip(tp)}</div><div class="v"><span class="ic ${c}">${ic(i)}</span>${v}</div></div>`;
  const cards=none?'':`<div class="sumgrid">${sm('Destinatarios','Personas que van a recibir el correo.','72','accent','users')}${sm('Duración','Días que tarda el envío según el cupo diario disponible de 300 correos.','3 días','accent','cal')}${sm('Excluidos','No reciben el correo: baja, sin consentimiento o sin correo cargado.','14','neutral','ban')}</div>`;
  const msg=none?`<div class="notice danger" role="alert">${ic('alert')}<div><b>No hay destinatarios elegibles</b><p>Las 86 personas del segmento están excluidas por baja, falta de consentimiento o falta de correo. Elegí otro segmento para continuar.</p></div></div>`
   :`<div class="notice accent">${ic('info')}<div><b>Aviso de mesas de examen de diciembre</b><p>Plantilla "Mesas de examen" · Categoría Académico · Canal correo</p></div></div>`;
  return `<div class="crumb"><button data-go="list">Envíos masivos</button>${ic('right')}<span>Nuevo envío</span></div>
  <div class="head"><div><h1>Confirmá el envío</h1><p class="sub">Revisá el resumen antes de enviar.</p></div></div>${sp}${cards}${msg}
  <div class="sticky"><button class="btn" data-go="list">${ic('left')}${none?'Elegir otro segmento':'Volver'}</button>${none?'':`<button class="btn grad" data-dlg="confirm">${ic('send')}Confirmar envío</button>`}</div>`;
}

function dialogs(){
  if(S.dlg==='confirm')return `<div class="scrim" data-x><div class="dlg" role="alertdialog" aria-modal="true" aria-labelledby="t1">
   <h2 id="t1">Confirmar envío</h2><p>Se enviará a 72 personas en 3 días. Esta acción no se puede deshacer, pero podés cancelar los pendientes.</p>
   <div class="foot"><button class="btn" data-x>Volver</button><button class="btn grad" data-ok="confirm">Enviar</button></div></div></div>`;
  if(S.dlg==='cancel'){const ok=S.cancelReason.trim().length>=10;
   return `<div class="scrim" data-x><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="t2">
   <h2 id="t2">Cancelar los pendientes</h2>
   <ul><li>${ic('clock')}<span><b>336 pendientes</b> pasan a descartados y no se envían.</span></li><li>${ic('check')}<span><b>120 enviados</b> no se tocan: esos correos ya salieron.</span></li></ul>
   <div class="fld"><label for="rs">Motivo de la cancelación</label><textarea id="rs" aria-describedby="hint" placeholder="Ej.: el monto de la cuota tenía un error">${S.cancelReason}</textarea>
   <div class="hint"><span id="hint">${ok?'':'Escribí al menos 10 caracteres.'}</span><span id="cnt" aria-live="polite">${S.cancelReason.trim().length} / 10 mínimo</span></div></div>
   <div class="foot"><button class="btn" data-x>Volver</button><button class="btn dest" data-ok="cancel" ${ok?'':'disabled'}>Sí, cancelar pendientes</button></div></div></div>`;}
  return '';
}

function render(){
  const act=document.activeElement&&document.activeElement.id;
  const top=`<div class="top"><span><b>Instituto</b> · ${S.role}</span><span>Envíos masivos</span></div>`;
  $('#app').innerHTML=top+({list:listView,detail:detailView,confirm:confirmView,cancel:detailView}[S.screen])();
  $('#layer').innerHTML=dialogs();$('#app').inert=!!S.dlg;
  document.querySelectorAll('#screens button').forEach(b=>b.setAttribute('aria-selected',b.dataset.s===S.screen));
  const sts=STATES[S.screen];$('#gState').hidden=sts.length<2;
  $('#state').innerHTML=sts.map(([k,l])=>`<button data-st="${k}" aria-pressed="${S.state===k}">${l}</button>`).join('');
  document.querySelectorAll('#role button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.r===S.role));
  if(S.dlg&&!document.querySelector('.dlg :focus')){const f=$('.dlg textarea')||$('.dlg .btn');f&&f.focus()}
}
let lastFocus=null;
function closeFocus(){if(lastFocus&&document.contains(lastFocus))lastFocus.focus();lastFocus=null}
function go(s){if(s==='cancel'||s==='detail'&&S.screen!=='cancel'&&S.screen!=='detail')S.cancelled=false;S.screen=s;S.state='ok';S.dlg=s==='cancel'?'cancel':null;S.cancelReason='';render()}
function toast(m){let d=$('#toast');d.innerHTML=`<div class="toast" role="status">${m}</div>`;setTimeout(()=>{d.innerHTML=''},2600)}
document.addEventListener('click',e=>{
  const t=e.target.closest('button,[data-x]');if(!t)return;
  if(t.dataset.s)return go(t.dataset.s);
  if(t.dataset.go)return go(t.dataset.go);
  if(t.dataset.open){S.screen='detail';S.rf='ALL';S.page=1;return render()}
  if(t.dataset.f){S.filter=t.dataset.f;return render()}
  if(t.dataset.rf){S.rf=t.dataset.rf;S.page=1;return render()}
  if(t.dataset.pg){S.page+=+t.dataset.pg;return render()}
  if(t.dataset.st){S.state=t.dataset.st;return render()}
  if(t.dataset.r){S.role=t.dataset.r;return render()}
  if(t.dataset.dlg){lastFocus=t;S.dlg=t.dataset.dlg;return render()}
  if(t.dataset.ok==='confirm'){S.dlg=null;B[1].st='CONFIRMED';B[1].cf='Ramiro Cáceres';S.screen='list';S.state='ok';render();return toast('Envío confirmado. Empieza a salir hoy.')}
  if(t.dataset.ok==='cancel'){S.reasonSaved=S.cancelReason.trim();S.cancelled=true;B[0].st='CANCELLED';S.dlg=null;S.screen='detail';S.cancelReason='';closeFocus();render();return toast('Se descartaron 336 envíos pendientes.')}
  if(t.id==='theme'){const r=document.documentElement,d=r.dataset.theme==='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);r.dataset.theme=d?'light':'dark'}
  if(t.hasAttribute('data-x')&&(t.classList.contains('scrim')?e.target===t:true)){S.dlg=null;if(S.screen==='cancel')S.screen='detail';render();closeFocus()}
});
document.addEventListener('input',e=>{if(e.target.id==='rs'){S.cancelReason=e.target.value;const n=S.cancelReason.trim().length,ok=n>=10;
  $('#cnt').textContent=n+' / 10 mínimo';$('#hint').textContent=ok?'':'Escribí al menos 10 caracteres.';$('[data-ok="cancel"]').disabled=!ok}});
document.addEventListener('keydown',e=>{
  if(e.key==='Escape'&&S.dlg){S.dlg=null;if(S.screen==='cancel')S.screen='detail';render();closeFocus()}
  if(e.key==='Tab'&&S.dlg){const f=[...document.querySelectorAll('.dlg textarea,.dlg button:not(:disabled)')];if(!f.length)return;const a=f[0],z=f[f.length-1];
    if(e.shiftKey&&document.activeElement===a){e.preventDefault();z.focus()}else if(!e.shiftKey&&document.activeElement===z){e.preventDefault();a.focus()}}});
render();
</script>

</body></html>
```
