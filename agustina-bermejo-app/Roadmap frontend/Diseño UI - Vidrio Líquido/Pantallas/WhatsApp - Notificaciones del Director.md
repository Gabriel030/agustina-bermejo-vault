---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Notificaciones por WhatsApp
rol: Director
archivo original: WhatsApp - Notificaciones del Director.html
artifact: https://claude.ai/artifact/86PZmowSK29zmZzyoFoK9z
diseño: Dirección B
estado: mockup aprobado
fecha: 2026-11-18
---

# WhatsApp - Notificaciones del Director

Mockup aprobado de las notificaciones por WhatsApp del Director (el título del HTML es «Mockup WhatsApp»). Relacionado con [[Épica 29 - Salida a producción y operación real]].

Enlace al mockup: https://claude.ai/artifact/86PZmowSK29zmZzyoFoK9z

## HTML del mockup

```html
<!doctype html><html><head><meta charset=utf8><meta name=viewport content="width=device-width,initial-scale=1,viewport-fit=cover"><style>:root{color-scheme:light;box-sizing:border-box;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}html{scroll-padding-top:env(safe-area-inset-top,0px)}body{margin:0;padding:0;font:14px -apple-system,BlinkMacSystemFont,sans-serif;background:#fff;color:#000}img{max-width:100%}[hidden]:not([hidden=until-found i]){display:none!important}</style></head><body>
<title>Mockup WhatsApp</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap">
<style>
/* Layout: barra de controles del mockup arriba; debajo, el "marco" de la app (ancho de escritorio o móvil) con container queries. Diseño b: plano, radios chicos, acento azul petróleo. */
:root{
  --font-sans:'Manrope',system-ui,sans-serif;--font-heading:'Sora',system-ui,sans-serif;
  --bg:oklch(97.3% .003 265);--surface:oklch(100% 0 0);--table-head:oklch(96% .005 258);--border:oklch(92.1% .009 265);
  --ink:oklch(23.3% .024 274);--ink-soft:oklch(44.8% .034 270);--ink-faint:oklch(51.5% .033 270);
  --accent:oklch(50.2% .092 226);--accent-soft:oklch(94.8% .018 218);--on-accent:oklch(100% 0 0);
  --success:oklch(51.8% .11 158);--success-bg:oklch(95.2% .022 160);--success-ink:oklch(40.8% .082 160);
  --warning:oklch(56.5% .126 65);--warning-bg:oklch(95.8% .038 85);--warning-ink:oklch(45.4% .1 68);
  --danger:oklch(54.3% .174 30);--danger-bg:oklch(93.9% .025 27);--danger-ink:oklch(49% .16 30);
  --neutral-bg:oklch(94.2% .007 261);--neutral-ink:oklch(43.3% .032 271);--dialog-bg:var(--surface);
  --row-hover:oklch(96.5% .006 258);--overlay:oklch(23.3% .024 274/.45);--sh-overlay:0 8px 24px -8px oklch(23% .024 274/.18);
  --r-ctl:.5rem;--r-card:.75rem;--r-dialog:1rem;--r-sm:.375rem;
}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){
  --bg:oklch(19.2% .015 272);--surface:oklch(23.2% .02 272);--table-head:oklch(27% .023 270);--border:oklch(32.6% .026 270);
  --ink:oklch(94.9% .008 271);--ink-soft:oklch(78.7% .023 272);--ink-faint:oklch(67.1% .029 272);
  --accent:oklch(76.9% .104 218);--accent-soft:oklch(30% .037 222);--on-accent:oklch(19.2% .015 272);
  --success:oklch(76.1% .135 157);--success-bg:oklch(28.3% .045 154);--success-ink:var(--success);
  --warning:oklch(79.4% .134 81);--warning-bg:oklch(29.1% .041 85);--warning-ink:var(--warning);
  --danger:oklch(74% .126 28);--danger-bg:oklch(27% .046 27);--danger-ink:var(--danger);
  --neutral-bg:oklch(28.6% .023 271);--neutral-ink:oklch(78.7% .023 272);--dialog-bg:oklch(26% .021 272);
  --row-hover:oklch(26% .021 271);--overlay:oklch(0% 0 0/.6);--sh-overlay:0 8px 24px -8px rgb(0 0 0/.5);color-scheme:dark}}
:root[data-theme="dark"]{
  --bg:oklch(19.2% .015 272);--surface:oklch(23.2% .02 272);--table-head:oklch(27% .023 270);--border:oklch(32.6% .026 270);
  --ink:oklch(94.9% .008 271);--ink-soft:oklch(78.7% .023 272);--ink-faint:oklch(67.1% .029 272);
  --accent:oklch(76.9% .104 218);--accent-soft:oklch(30% .037 222);--on-accent:oklch(19.2% .015 272);
  --success:oklch(76.1% .135 157);--success-bg:oklch(28.3% .045 154);--success-ink:var(--success);
  --warning:oklch(79.4% .134 81);--warning-bg:oklch(29.1% .041 85);--warning-ink:var(--warning);
  --danger:oklch(74% .126 28);--danger-bg:oklch(27% .046 27);--danger-ink:var(--danger);
  --neutral-bg:oklch(28.6% .023 271);--neutral-ink:oklch(78.7% .023 272);--dialog-bg:oklch(26% .021 272);
  --row-hover:oklch(26% .021 271);--overlay:oklch(0% 0 0/.6);--sh-overlay:0 8px 24px -8px rgb(0 0 0/.5);color-scheme:dark}
*{box-sizing:border-box}
body{background:var(--bg);color:var(--ink);font-family:var(--font-sans);font-size:14px;line-height:1.45;padding-block:16px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
h1,h2,h3{font-family:var(--font-heading);margin:0;text-wrap:balance}
button{font:inherit;color:inherit;cursor:pointer}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.num{font-variant-numeric:tabular-nums}
.sr{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0)}

.bar{max-width:1040px;margin:0 auto 16px;display:flex;flex-wrap:wrap;gap:10px 18px;align-items:flex-end;padding:12px 14px;border:1px dashed var(--border);border-radius:var(--r-card);background:var(--surface)}
.bar fieldset{border:0;margin:0;padding:0;min-width:0}
.bar legend{font-size:11px;font-weight:700;letter-spacing:.04em;text-transform:uppercase;color:var(--ink-faint);padding:0 0 4px}
.bar .opts{display:flex;flex-wrap:wrap;gap:4px}
.chip{border:1px solid var(--border);background:var(--surface);border-radius:var(--r-ctl);padding:5px 10px;font-size:12.5px;font-weight:600;color:var(--ink-soft)}
.chip[aria-pressed="true"]{background:var(--accent);border-color:var(--accent);color:var(--on-accent)}
.chip:disabled{opacity:.45;cursor:not-allowed}

.stage{max-width:1040px;margin:0 auto}
.frame{container-type:inline-size;margin:0 auto;width:100%;background:var(--bg);border:1px solid var(--border);border-radius:var(--r-card);overflow:hidden}
.frame.mobile{max-width:390px}
.appbar{display:flex;align-items:center;gap:10px;padding:12px 20px;background:var(--surface);border-bottom:1px solid var(--border);font-size:13px;color:var(--ink-soft)}
.appbar b{color:var(--ink);font-family:var(--font-heading)}
.dot{width:22px;height:22px;border-radius:6px;background:var(--accent)}
.page{padding:20px;display:flex;flex-direction:column;gap:16px}
.page h1{font-size:22px}
.card{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card)}
.pad{padding:20px}
.stack{display:flex;flex-direction:column;gap:16px}
.row{display:flex;align-items:center;gap:10px}
.muted{color:var(--ink-soft)}.faint{color:var(--ink-faint);font-size:12.5px}

.btn{display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:40px;padding:0 16px;border-radius:var(--r-ctl);border:1px solid var(--border);background:var(--surface);color:var(--ink);font-weight:600}
.btn:hover{background:var(--row-hover)}
.btn.primary{background:var(--accent);border-color:color-mix(in oklch,var(--accent) 78%,black);color:var(--on-accent)}
.btn.primary:hover{background:color-mix(in oklch,var(--accent) 88%,black)}
.btn.sm{min-height:34px;padding:0 12px;font-size:13px;white-space:nowrap}
.btn.ghost{border-color:transparent;background:transparent;color:var(--accent)}
.btn:disabled{opacity:.5;cursor:not-allowed}
.btn.icon{width:44px;min-height:44px;padding:0}

.pill{display:inline-flex;align-items:center;gap:6px;padding:2px 10px;border-radius:99px;font-size:12px;font-weight:700;background:var(--neutral-bg);color:var(--neutral-ink);white-space:nowrap}
.pill::before{content:"";width:6px;height:6px;border-radius:50%;background:currentColor}
.pill.success{background:var(--success-bg);color:var(--success-ink)}.pill.warning{background:var(--warning-bg);color:var(--warning-ink)}
.pill.danger{background:var(--danger-bg);color:var(--danger-ink)}.pill.accent{background:var(--accent-soft);color:var(--accent)}

.switch{position:relative;width:46px;height:26px;border-radius:99px;border:0;background:var(--neutral-bg);box-shadow:inset 0 0 0 1px var(--border);flex:none;padding:0}
.switch::after{content:"";position:absolute;top:3px;left:3px;width:20px;height:20px;border-radius:50%;background:var(--ink-faint);transition:transform .2s cubic-bezier(.22,1,.36,1)}
.switch[aria-checked="true"]{background:var(--accent);box-shadow:none}
.switch[aria-checked="true"]::after{transform:translateX(20px);background:var(--on-accent)}
.switch:disabled,.switch[aria-disabled="true"]{opacity:.45;cursor:not-allowed}
.hit{display:inline-flex;align-items:center;justify-content:center;min-width:44px;min-height:44px}

.seg{display:inline-flex;padding:3px;background:var(--neutral-bg);border-radius:var(--r-ctl);gap:2px}
.seg button{border:0;background:transparent;padding:7px 14px;border-radius:var(--r-sm);font-weight:600;color:var(--ink-soft);min-height:36px}
.seg button[aria-selected="true"]{background:var(--accent);color:var(--on-accent)}

.head{display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:12px}
.ico{width:40px;height:40px;border-radius:var(--r-ctl);background:var(--accent-soft);color:var(--accent);display:flex;align-items:center;justify-content:center;flex:none}
.ico svg{width:20px;height:20px}
.facts{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px}
.fact{background:var(--neutral-bg);border-radius:var(--r-ctl);padding:12px 14px;min-width:0}
.fact small{display:block;font-size:12px;font-weight:700;color:var(--ink-soft)}
.fact .big{display:block;font-family:var(--font-heading);font-weight:700;font-size:22px;margin-top:2px;font-variant-numeric:tabular-nums}
.fact .big.off{color:var(--ink-faint)}
.fact input{width:100%;margin-top:4px;min-height:40px;border:1px solid var(--border);border-radius:var(--r-ctl);background:var(--surface);color:var(--ink);padding:0 10px;font:700 18px var(--font-heading);font-variant-numeric:tabular-nums}
.bartrack{height:8px;border-radius:99px;background:var(--border);overflow:hidden;margin-top:8px}
.bartrack i{display:block;height:100%;background:var(--accent);border-radius:99px}
.bartrack.danger i{background:var(--danger)}
.req{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:6px}
.req li{display:flex;align-items:center;gap:10px;padding:10px 12px;border-radius:var(--r-ctl);background:var(--neutral-bg)}
.req li span:first-of-type{flex:1;min-width:0}
.req svg{width:18px;height:18px;flex:none}
.req .ok svg{color:var(--success)}.req .todo svg{color:var(--warning)}
.divider{height:1px;background:var(--border);margin:0}

table{width:100%;border-collapse:collapse;table-layout:fixed}
th{background:var(--table-head);text-align:left;font-size:12px;font-weight:700;color:var(--ink-soft);padding:10px 14px;border-bottom:1px solid var(--border);text-transform:uppercase;letter-spacing:.03em}
td{padding:10px 14px;border-bottom:1px solid var(--border);vertical-align:middle;overflow-wrap:anywhere}
tr:last-child td{border-bottom:0}tbody tr:hover{background:var(--row-hover)}
th.r,td.r{text-align:right;font-variant-numeric:tabular-nums}
.tcards{display:none}
@container (max-width:700px){.tablewrap table{display:none}.tcards{display:flex;flex-direction:column;gap:10px;padding:14px}
 .tc{border:1px solid var(--border);border-radius:var(--r-ctl);padding:12px;display:grid;grid-template-columns:1fr auto;gap:6px 10px}
 .tc .meta{grid-column:1/-1;display:flex;flex-wrap:wrap;gap:6px 14px;font-size:12.5px;color:var(--ink-soft)}
 .facts{grid-template-columns:1fr}.page{padding:16px}}
.tablewrap{overflow:hidden;border-radius:var(--r-card)}
.tcond{font-size:12.5px;color:var(--ink-soft)}

.chanrow{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px}
@container (max-width:560px){.chanrow{grid-template-columns:1fr}}
.opt{position:relative;display:flex;gap:10px;align-items:center;text-align:left;border:1px solid var(--border);border-radius:var(--r-card);background:var(--surface);padding:12px;min-height:60px;width:100%}
.opt[aria-checked="true"]{border-color:var(--accent);box-shadow:inset 0 0 0 1px var(--accent);background:var(--accent-soft)}
.opt[aria-disabled="true"]{opacity:.6;cursor:not-allowed}
.opt b{display:block;font-weight:700}.opt small{color:var(--ink-soft);font-size:12px}
.tipwrap{position:relative;display:block}
.tip{position:absolute;left:50%;bottom:calc(100% + 8px);transform:translateX(-50%);z-index:5;background:var(--ink);color:var(--bg);font-size:12.5px;font-weight:600;padding:7px 10px;border-radius:var(--r-sm);width:max-content;max-width:240px;display:none;text-align:center}
.tipwrap:hover .tip,.tipwrap:focus-within .tip,.tipwrap.open .tip{display:block}
.steps{display:flex;gap:8px;flex-wrap:wrap}
.step{display:flex;align-items:center;gap:8px;font-weight:600;color:var(--ink-soft);font-size:13px}
.step i{width:24px;height:24px;border-radius:50%;display:inline-flex;align-items:center;justify-content:center;font-style:normal;font-size:12px;background:var(--neutral-bg)}
.step.done i{background:var(--success);color:var(--on-accent)}.step.cur i{background:var(--accent);color:var(--on-accent)}.step.cur{color:var(--ink)}
.step+.step::before{content:"";width:20px;height:1px;background:var(--border)}
.sum{font-family:var(--font-heading);font-weight:700;font-size:18px}
.alert{border-radius:var(--r-ctl);padding:10px 12px;font-size:13px;background:var(--danger-bg);color:var(--danger-ink);font-weight:600}
.actions{display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end}

.cgrid{display:grid;grid-template-columns:1.2fr 1fr 1fr;gap:12px;align-items:center;background:var(--neutral-bg);padding:12px;border-radius:var(--r-card)}
.chead{display:grid;grid-template-columns:1.2fr 1fr 1fr;gap:12px;padding:0 12px;font-size:12px;font-weight:700;color:var(--ink-soft)}
.chead span+span,.cgrid .c{text-align:center}.cgrid .c{display:flex;justify-content:center}
.cgrid .lab{display:none;font-size:12px;color:var(--ink-soft)}
@container (max-width:560px){.chead{display:none}.cgrid{grid-template-columns:1fr}
 .cgrid .c{justify-content:space-between}.cgrid .lab{display:inline}}
.cgrid b{font-weight:700}

.overlay{position:fixed;inset:0;background:var(--overlay);display:flex;align-items:center;justify-content:center;padding:16px;z-index:50}
.dialog{background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-dialog);box-shadow:var(--sh-overlay);width:100%;max-width:440px;padding:22px;display:flex;flex-direction:column;gap:14px;max-height:92vh;overflow:auto}
.dialog h2{font-size:18px}.dialog ul{margin:0;padding-left:18px;display:flex;flex-direction:column;gap:6px}
.field{display:flex;flex-direction:column;gap:4px}.field label{font-weight:700;font-size:13px}
.field select,.field input{min-height:42px;border:1px solid var(--border);border-radius:var(--r-ctl);background:var(--surface);color:var(--ink);padding:0 10px;font:inherit}
.vars{display:flex;flex-direction:column;gap:8px}.vars .row{display:grid;grid-template-columns:56px 1fr;gap:10px;align-items:center}
.toast{position:fixed;left:50%;bottom:20px;transform:translateX(-50%);background:var(--ink);color:var(--bg);padding:10px 16px;border-radius:var(--r-ctl);font-weight:600;z-index:60}
.skel{background:linear-gradient(90deg,var(--neutral-bg),var(--border),var(--neutral-bg));background-size:200% 100%;animation:sh 1.4s infinite;border-radius:var(--r-ctl)}
@keyframes sh{to{background-position:-200% 0}}
.center{display:flex;flex-direction:column;align-items:center;text-align:center;gap:10px;padding:36px 20px}
.center .ico{width:48px;height:48px}
@media (prefers-reduced-motion:reduce){.skel{animation:none}.switch::after{transition:none}}
</style>

<div class="bar" id="bar"></div>
<div class="stage"><div class="frame" id="frame"></div></div>
<div id="layer"></div>
<div id="toast"></div>

<script>
const PRICE=80,DAILY_USED=132;
const money=n=>new Intl.NumberFormat('es-AR',{style:'currency',currency:'ARS'}).format(n);
const int=n=>new Intl.NumberFormat('es-AR').format(n);
const S={screen:'settings',tab:'notif',status:'ready',view:'normal',width:'desktop',theme:'auto',limit:500,limitDraft:null,
  channel:'email',overCap:false,noPhone:false,consent:{wa:false,mail:true},dialog:null,editRow:null,
  templates:[
    {id:1,name:'Recordatorio de cuota',meta:'recordatorio_cuota_v2',state:'ok',lang:'es_AR',vars:['Nombre','Monto','Vencimiento']},
    {id:2,name:'Cuota vencida',meta:'cuota_vencida_v1',state:'review',lang:'es_AR',vars:['Nombre','Monto']},
    {id:3,name:'Aviso institucional',meta:'aviso_institucional_v3',state:'ok',lang:'es_AR',vars:['Nombre','Mensaje']},
    {id:4,name:'Nota publicada',meta:'nota_publicada_v1',state:'rejected',lang:'es_AR',vars:['Nombre','Materia','Nota']},
    {id:5,name:'Mesa de examen registrada',meta:'',state:null,lang:'',vars:[]}]};
const STATE_LABEL={ok:['Aprobada','success'],review:['En revisión','warning'],rejected:['Rechazada','danger']};
const STATUS={off:['Apagado','neutral'],missing:['Falta configurar','warning'],ready:['Listo para prender','accent'],on:['Encendido','success']};
const I={
 wa:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 11.5a8.4 8.4 0 0 1-12.5 7.3L3 20l1.3-5A8.4 8.4 0 1 1 21 11.5Z"/><path d="M9 9c.5 2.5 2.5 4.5 6 6l1.2-1.4-2-1-.9.7c-.8-.4-1.600-1.200-2-2l.7-.9-1-2Z"/></svg>',
 mail:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/></svg>',
 app:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M6 8a6 6 0 1 1 12 0c0 7 3 8 3 8H3s3-1 3-8Z"/><path d="M10 20a2 2 0 0 0 4 0"/></svg>',
 ok:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="m8 12 3 3 5-6"/></svg>',
 todo:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v6M12 16.500v.01"/></svg>',
 edit:'<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 20h4L19 9l-4-4L4 16v4Z"/></svg>',
 lock:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/></svg>',
 warn:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M12 3 2 20h20L12 3Z"/><path d="M12 10v4M12 17v.01"/></svg>'};
const pill=(t,tone)=>`<span class="pill ${tone}">${t}</span>`;
const stPill=s=>s?pill(...STATE_LABEL[s]):pill('Sin asignar','');
const isOn=()=>S.status==='on';
const reqs=()=>[['Plan de Brevo con WhatsApp',S.status!=='missing'&&false],['Número de WhatsApp Business verificado',false],['Plantillas aprobadas por Meta (1 de 5 aprobada)',false]];

function bar(){
  const g=(leg,key,opts)=>`<fieldset><legend>${leg}</legend><div class="opts">${opts.map(([v,l,d])=>`<button class="chip" ${d?'disabled':''} aria-pressed="${S[key]===v}" data-set="${key}" data-v="${v}">${l}</button>`).join('')}</div></fieldset>`;
  const sc=S.screen;
  return `<b style="font-family:var(--font-heading);align-self:center">Mockup WhatsApp · #995</b>`+
  g('Pantalla','screen',[['settings','Ajustes'],['wizard','Comunicación masiva'],['profile','Mi perfil']])+
  g('Canal (estado real)','status',[['missing','Falta configurar'],['ready','Listo'],['on','Encendido'],['off','Apagado']])+
  g('Vista','view',[['normal','Normal'],['loading','Cargando'],['error','Error'],['denied','Sin permiso',sc!=='settings']])+
  g('Ancho','width',[['desktop','Escritorio'],['mobile','Móvil']])+
  g('Tema','theme',[['auto','Sistema'],['light','Claro'],['dark','Oscuro']])+
  (sc==='wizard'?g('Simular','overCap',[[false,'Dentro del tope'],[true,'Supera el tope']]):'')+
  (sc==='profile'?g('Simular','noPhone',[[false,'Con teléfono'],[true,'Sin teléfono']]):'');
}

function loading(){return `<div class="card pad stack" aria-busy="true" aria-label="Cargando">${[0,1,2].map(()=>'<div class="row"><div class="skel" style="width:40px;height:40px"></div><div class="skel" style="flex:1;height:20px"></div><div class="skel" style="width:90px;height:34px"></div></div>').join('')}</div>`}
function errorBox(what){return `<div class="card center" role="alert"><span class="ico">${I.warn}</span><h2 style="font-size:17px">No pudimos cargar ${what}</h2><span class="muted">Revisá tu conexión e intentá de nuevo.</span><button class="btn" data-act="retry">Reintentar</button></div>`}
function denied(){return `<div class="card center"><span class="ico">${I.lock}</span><h2 style="font-size:17px">Solo el Director puede ver esta sección</h2><span class="muted">Pedile el cambio a la Dirección del instituto.</span></div>`}

function whatsappCard(){
  const st=STATUS[S.status],on=isOn(),canToggle=S.status!=='missing';
  const used=on?DAILY_USED:0;
  const facts=`<div class="facts">
    <div class="fact"><small>Mensajes hoy</small><span class="big num ${on?'':'off'}">${on?int(DAILY_USED):'—'}</span>${on?`<div class="bartrack" role="progressbar" aria-label="Mensajes de hoy sobre el límite" aria-valuenow="${used}" aria-valuemin="0" aria-valuemax="${S.limit}"><i style="width:${Math.min(100,used/S.limit*100)}%"></i></div>`:''}</div>
    <div class="fact"><label for="limit"><small>Límite diario</small></label><input id="limit" class="num" inputmode="numeric" value="${S.limit}" aria-invalid="${!!S.limitError}" aria-describedby="limit-h" ${canToggle?'':'disabled'}><span id="limit-h" class="faint">mensajes por día</span></div>
    <div class="fact"><small>Costo estimado del mes</small><span class="big num ${on?'':'off'}">${on?money(1248*PRICE):'—'}</span><span class="faint num">${on?int(1248)+' mensajes':'Sin envíos'}</span></div></div>`;
  const checklist=S.status==='missing'?`<ul class="req" id="req-list" aria-label="Requisitos pendientes">${reqs().map(([t,d])=>`<li class="${d?'ok':'todo'}">${d?I.ok:I.todo}<span>${t}</span>${pill(d?'Listo':'Pendiente',d?'success':'warning')}</li>`).join('')}</ul><span class="faint">Se resuelven fuera del sistema, en Brevo y en Meta. Cuando estén listos, el interruptor se habilita.</span>`:'';
  const dirty=S.limitDraft!==null&&String(S.limitDraft)!==String(S.limit);
  return `<section class="card pad stack" aria-labelledby="wa-t">
    <div class="head"><div class="row" style="min-width:0"><span class="ico">${I.wa}</span>
      <div><h2 id="wa-t" style="font-size:17px">WhatsApp</h2><span class="faint">Comunicación masiva por API</span></div></div>
      <div class="row">${pill(st[0],st[1])}
      <span class="hit"><button class="switch" role="switch" id="wa-switch" aria-checked="${on}" aria-label="WhatsApp: ${on?'encendido':'apagado'}" ${canToggle?'':'aria-disabled="true" aria-describedby="req-list"'} data-act="toggle"></button></span></div></div>
    ${checklist}
    ${S.status==='off'?'<span class="faint">Tu límite y tus plantillas se conservan. Nadie recibe WhatsApp mientras esté apagado.</span>':''}
    ${S.status!=='missing'?facts:''}
    ${S.limitError?`<div class="alert" role="alert">${S.limitError}</div>`:''}
  </section>`;
}
function templatesCard(){
  const rows=S.templates;
  const act=r=>`<button class="btn sm ${r.state?'icon':''}" data-act="edit" data-id="${r.id}" aria-label="${r.state?'Editar':'Asignar'} plantilla de ${r.name}">${r.state?I.edit:'Asignar'}</button>`;
  return `<section class="card" aria-labelledby="tp-t"><div class="pad head" style="padding-bottom:12px"><div><h2 id="tp-t" style="font-size:17px">Plantillas aprobadas</h2><span class="faint">Se aprueban en Meta. Acá indicás cuál usa cada mensaje.</span></div>
    <button class="btn" data-act="edit" data-id="new">Agregar plantilla</button></div>
    <div class="tablewrap" style="border-top:1px solid var(--border);border-radius:0 0 var(--r-card) var(--r-card)"><table><colgroup><col style="width:24%"><col style="width:25%"><col style="width:16%"><col style="width:10%"><col style="width:13%"><col style="width:12%"></colgroup>
    <thead><tr><th>Plantilla</th><th>En Meta</th><th>Estado</th><th>Idioma</th><th class="r">Variables</th><th class="r"><span class="sr">Acciones</span></th></tr></thead><tbody>
    ${rows.map(r=>`<tr><td><b>${r.name}</b></td><td class="tcond">${r.meta||'—'}</td><td>${stPill(r.state)}</td><td class="tcond">${r.lang||'—'}</td><td class="r num">${r.state?r.vars.length:'—'}</td><td class="r">${act(r)}</td></tr>`).join('')}</tbody></table>
    <div class="tcards">${rows.map(r=>`<div class="tc"><div><b>${r.name}</b><div class="tcond">${r.meta||'Sin plantilla de Meta'}</div></div>${act(r)}<div class="meta">${stPill(r.state)}<span>${r.lang||''}</span><span class="num">${r.state?r.vars.length+' variables':''}</span></div></div>`).join('')}</div></div></section>`;
}
function settings(){
  const tabs=`<div class="seg" role="tablist" aria-label="Secciones de ajustes">${[['general','General'],['notif','Notificaciones']].map(([k,l])=>`<button role="tab" aria-selected="${S.tab===k}" data-set="tab" data-v="${k}">${l}</button>`).join('')}</div>`;
  let body;
  if(S.tab==='general')body=`<div class="card center"><span class="muted">Sin cambios en este mockup: acá van los ajustes Académico y Avisos que ya existen.</span></div>`;
  else if(S.view==='loading')body=loading();
  else if(S.view==='error')body=errorBox('las notificaciones');
  else if(S.view==='denied')body=denied();
  else body=`${whatsappCard()}${S.status==='missing'?'':templatesCard()}`;
  return `<h1>Ajustes del instituto</h1>${tabs}${body}`;
}

function wizard(){
  const steps=['Mensaje','Destinatarios','Canal y envío'].map((l,i)=>`<span class="step ${i<2?'done':'cur'}"><i>${i<2?'✓':i+1}</i>${l}</span>`).join('');
  if(S.view==='loading')return `<h1>Nueva comunicación</h1><div class="steps">${steps}</div>${loading()}`;
  if(S.view==='error')return `<h1>Nueva comunicación</h1><div class="steps">${steps}</div>${errorBox('los canales')}`;
  const on=isOn(),total=90,withC=S.overCap?420:72,sel=(!on&&S.channel==='wa')?'email':S.channel;
  const left=S.limit-DAILY_USED,over=sel==='wa'&&withC>left;
  const opt=(k,ic,l,sub)=>{
    const dis=k==='wa'&&!on;
    const b=`<button class="opt" role="radio" aria-checked="${sel===k}" ${dis?'aria-disabled="true" aria-describedby="tip-wa"':''} data-act="chan" data-v="${k}"><span class="ico">${ic}</span><span><b>${l}</b><small>${dis?'Apagado en Ajustes &gt; Notificaciones':sub}</small></span></button>`;
    return dis?`<div class="tipwrap" data-tip>${b}<span class="tip" role="tooltip" id="tip-wa">Activalo en Configuración &gt; Notificaciones</span></div>`:b;
  };
  let sum;
  if(sel==='wa'){
    const cost=withC*PRICE;
    sum=`<div class="sum num">Se enviarán ${int(withC)} mensajes, costo estimado ${money(cost)}</div>
    <div class="facts"><div class="fact"><small>Reciben</small><span class="big num">${int(withC)}</span></div>
      <div class="fact"><small>Sin consentimiento</small><span class="big num off">${int(total-withC>0?total-withC:0)}</span></div>
      <div class="fact"><small>Tope diario, uso con este envío</small><span class="big num">${int(DAILY_USED+withC)} / ${int(S.limit)}</span><div class="bartrack ${over?'danger':''}" role="progressbar" aria-label="Uso del tope diario" aria-valuenow="${DAILY_USED+withC}" aria-valuemin="0" aria-valuemax="${S.limit}"><i style="width:${Math.min(100,(DAILY_USED+withC)/S.limit*100)}%"></i></div></div></div>
    <div class="row" style="flex-wrap:wrap"><span class="muted">Plantilla</span><b>Aviso institucional</b>${pill('Aprobada','success')}</div>
`;
  }else sum=`<div class="sum num">Se enviarán ${total} mensajes, sin costo</div>`;
  const cta=sel==='wa'?`Enviar ${int(withC)} mensajes`:`Enviar ${total} mensajes`;
  return `<h1>Nueva comunicación</h1><div class="steps" aria-label="Pasos">${steps}</div>
  <section class="card pad stack" aria-labelledby="ch-t"><h2 id="ch-t" style="font-size:17px">Canal</h2>
    <div class="chanrow" role="radiogroup" aria-labelledby="ch-t">${opt('app',I.app,'En la app','Sin costo')}${opt('email',I.mail,'Correo','Sin costo')}${opt('wa',I.wa,'WhatsApp','Con costo')}</div>
    <hr class="divider">${sum}</section>
  ${over?`<div class="alert" id="cap-msg" role="alert">Supera el tope de hoy: quedan ${int(left)} mensajes. Reducí los destinatarios o enviá mañana.</div>`:''}
  <div class="actions"><button class="btn">Volver</button><button class="btn primary" ${over?'disabled aria-describedby="cap-msg"':''}>${cta}</button></div>`;
}

function profile(){
  const head=`<div class="row"><span class="ico" style="border-radius:50%">LF</span><div><h1 style="font-size:20px">Lucía Fernández</h1><span class="faint">lucia.fernandez@ejemplo.com</span></div></div>`;
  if(S.view==='loading')return head+`<div class="card pad stack">${[0,1].map(()=>'<div class="skel" style="height:56px"></div>').join('')}</div>`;
  if(S.view==='error')return head+`<div class="card pad">${errorBox('tus preferencias de contacto')}</div>`;
  const on=isOn(),sw=(k,lab,dis,tip)=>{
    const b=`<button class="switch" role="switch" aria-checked="${S.consent[k]}" aria-label="${lab}: ${S.consent[k]?'activado':'desactivado'}" ${dis?'disabled':''} data-act="consent" data-v="${k}"></button>`;
    return tip?`<span class="tipwrap" tabindex="0" aria-label="${tip}"><span class="hit">${b}</span><span class="tip" role="tooltip">${tip}</span></span>`:`<span class="hit">${b}</span>`;};
  const row=(name,ctrl,promo)=>`<div class="cgrid"><b>${name}</b><div class="c"><span class="lab">Institucional</span>${ctrl}</div><div class="c"><span class="lab">Promocional</span>${promo}</div></div>`;
  const promoOff=lab=>`<span class="hit">${`<button class="switch" role="switch" aria-checked="false" aria-label="${lab}: desactivado" disabled></button>`}</span>`;
  return head+`<section class="card pad stack" aria-label="Consentimiento de contacto"><h2 style="font-size:17px">Comunicaciones de la institución</h2>
    <div class="chead"><span>Canal</span><span>Institucional</span><span>Promocional</span></div>
    ${row('Correo',sw('mail','Correo — Institucional',false),promoOff('Correo — Promocional'))}
    ${on?row('WhatsApp',sw('wa','WhatsApp — Institucional',S.noPhone,S.noPhone?'Cargá tu teléfono en Mi perfil':null),promoOff('WhatsApp — Promocional')):''}
    <span class="faint">${on?'Podés cambiarlo cuando quieras. La cobranza y los avisos obligatorios siguen llegando.':'La cobranza y los avisos obligatorios siguen llegando.'}</span>
    ${on?'':'<span class="faint" style="border-top:1px dashed var(--border);padding-top:8px">Mockup: con el canal apagado la fila de WhatsApp no se muestra.</span>'}
  </section>`;
}

function dialog(){
  const d=S.dialog;if(!d)return '';
  let inner='';
  if(d==='on')inner=`<h2 id="dg-t">¿Prender WhatsApp?</h2><ul><li>Cada mensaje enviado tiene un costo (<b class="num">${money(PRICE)}</b> por mensaje, según la tarifa del proveedor).</li><li>Solo reciben quienes dieron su consentimiento de WhatsApp.</li></ul><span class="faint num">Límite diario actual: ${int(S.limit)} mensajes.</span><div class="actions"><button class="btn" data-act="close">Cancelar</button><button class="btn primary" data-act="confirm-on">Prender WhatsApp</button></div>`;
  if(d==='off')inner=`<h2 id="dg-t">¿Apagar WhatsApp?</h2><span class="muted">Dejan de enviarse mensajes por este canal. Tu límite y tus plantillas se conservan.</span><div class="actions"><button class="btn" data-act="close">Cancelar</button><button class="btn primary" data-act="confirm-off">Apagar</button></div>`;
  if(d==='tpl'){const r=S.templates.find(t=>String(t.id)===String(S.editRow))||{name:'',meta:'',state:'review',lang:'es_AR',vars:['Nombre']};
    const isNew=S.editRow==='new';
    inner=`<h2 id="dg-t">${isNew?'Agregar plantilla':'Editar plantilla'}</h2>
    <div class="field"><label for="f-int">Plantilla del instituto</label><select id="f-int">${S.templates.map(t=>`<option ${t.id===r.id?'selected':''}>${t.name}</option>`).join('')}</select></div>
    <div class="field"><label for="f-meta">Nombre en Meta</label><input id="f-meta" value="${r.meta}" placeholder="ej. aviso_institucional_v3"></div>
    <div class="field"><label for="f-state">Estado en Meta</label><select id="f-state"><option ${r.state==='ok'?'selected':''}>Aprobada</option><option ${r.state==='review'||!r.state?'selected':''}>En revisión</option><option ${r.state==='rejected'?'selected':''}>Rechazada</option></select></div>
    <div class="field"><label for="f-lang">Idioma</label><select id="f-lang"><option selected>es_AR</option><option>es</option></select></div>
    <fieldset class="vars" style="border:0;padding:0;margin:0"><legend class="faint" style="padding:0 0 4px;font-weight:700;color:var(--ink)">Variables</legend>${(r.vars.length?r.vars:['Nombre']).map((v,i)=>`<div class="row"><span class="num muted">{{${i+1}}}</span><select aria-label="Variable ${i+1}"><option selected>${v}</option><option>Monto</option><option>Vencimiento</option><option>Materia</option></select></div>`).join('')}</fieldset>
    <div class="actions"><button class="btn" data-act="close">Cancelar</button><button class="btn primary" data-act="save-tpl">Guardar</button></div>`;}
  return `<div class="overlay" data-act="overlay"><div class="dialog" role="dialog" aria-modal="true" aria-labelledby="dg-t">${inner}</div></div>`;
}

let toastT;
function toast(t){document.getElementById('toast').innerHTML=`<div class="toast" role="status">${t}</div>`;clearTimeout(toastT);toastT=setTimeout(()=>document.getElementById('toast').innerHTML='',2600)}
function render(){
  const r=document.documentElement;
  if(S.theme==='auto')r.removeAttribute('data-theme');else r.setAttribute('data-theme',S.theme);
  document.getElementById('bar').innerHTML=bar();
  const f=document.getElementById('frame');f.className='frame '+(S.width==='mobile'?'mobile':'');
  const body={settings,wizard,profile}[S.screen]();
  f.innerHTML=`<div class="appbar"><span class="dot"></span><b>Instituto Superior Demo</b><span>·</span><span>${S.screen==='profile'?'Alumno':'Director'}</span></div><div class="page">${body}</div>`;
  document.getElementById('layer').innerHTML=dialog();
  const dg=document.querySelector('.dialog');if(dg){const t=dg.querySelector('input,select,button');(dg.querySelector('[data-act="close"]')||t).focus()}
}
function setStatus(v,msg){S.status=v;if(msg)toast(msg)}
document.addEventListener('click',e=>{
  const el=e.target.closest('[data-set],[data-act],.tipwrap');if(!el)return;
  if(el.dataset.set){const k=el.dataset.set,v=el.dataset.v;S[k]=v==='true'?true:v==='false'?false:v;
    if(k==='screen'){S.view='normal';S.dialog=null}render();return}
  if(el.classList.contains('tipwrap')&&!el.dataset.act){el.classList.toggle('open');return}
  const a=el.dataset.act,v=el.dataset.v;
  if(a==='overlay'){if(e.target===el){S.dialog=null;render()}return}
  if(a==='retry'){S.view='loading';render();setTimeout(()=>{S.view='normal';render()},900);return}
  if(a==='toggle'){if(el.getAttribute('aria-disabled')==='true'){toast('Primero completá los requisitos pendientes');return}S.dialog=isOn()?'off':'on';render();return}
  if(a==='close'){S.dialog=null;render();const s=document.getElementById('wa-switch');s&&s.focus();return}
  if(a==='confirm-on'){S.dialog=null;setStatus('on','WhatsApp encendido');render();document.getElementById('wa-switch')?.focus();return}
  if(a==='confirm-off'){S.dialog=null;setStatus('off','WhatsApp apagado');render();document.getElementById('wa-switch')?.focus();return}
  if(a==='edit'){S.editRow=v;S.dialog='tpl';render();return}
  if(a==='save-tpl'){S.dialog=null;toast('Guardamos la plantilla');render();return}
  if(a==='limit-save'){S.limit=Number(S.limitDraft)||S.limit;S.limitDraft=null;toast('Guardamos el límite diario');render();return}
  if(a==='limit-cancel'){S.limitDraft=null;render();return}
  if(a==='chan'){if(el.getAttribute('aria-disabled')==='true'){el.closest('.tipwrap').classList.toggle('open');return}S.channel=v;render();return}
  if(a==='consent'){S.consent[v]=!S.consent[v];render();return}
});
document.addEventListener('change',e=>{if(e.target.id==='limit'){const n=Number(e.target.value);
  if(!Number.isInteger(n)||n<DAILY_USED){S.limitError='Ingresá un número entero, no menor a los '+DAILY_USED+' mensajes de hoy.'}else{S.limitError=null;S.limit=n;toast('Guardamos el límite diario')}render()}});
document.addEventListener('keydown',e=>{
  if(e.key==='Escape'&&S.dialog){S.dialog=null;render();document.getElementById('wa-switch')?.focus()}
  if(S.dialog&&e.key==='Tab'){const f=[...document.querySelectorAll('.dialog button,.dialog input,.dialog select')];if(!f.length)return;const i=f.indexOf(document.activeElement);
    if(e.shiftKey&&i<=0){e.preventDefault();f[f.length-1].focus()}else if(!e.shiftKey&&i===f.length-1){e.preventDefault();f[0].focus()}}
  if(e.target.matches('[role="radio"]')&&(e.key==='ArrowRight'||e.key==='ArrowLeft')){const rs=[...document.querySelectorAll('[role="radio"]:not([aria-disabled="true"])')];const i=rs.indexOf(e.target);const n=rs[(i+(e.key==='ArrowRight'?1:-1)+rs.length)%rs.length];n.click();document.querySelector(`[data-v="${n.dataset.v}"]`)?.focus()}
});
render();
</script>

</body></html>
```
