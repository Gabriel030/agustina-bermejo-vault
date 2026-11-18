---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor y Administrativo
rol: Preceptor
archivo original: StaffSolicitudesdeasistenciayjustificaciones.html
artifact: https://claude.ai/artifact/VhE5Rx8SdqnnP5dimbrv7c
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Staff · Solicitudes de asistencia y justificaciones

Bandeja existente (AdministrativoSolicitudesAsistencia) con Tabs Todas/Correcciones/Justificaciones. Mostrada la vista Actual y la Nueva. Aprobar justificación: POST /attendance/{id}/approve-justification; rechazar: reject-justification (sin body).

## Componentes a usar

- `PageContainer`, `GlassCard`, `Tabs segmented` con contador, `StatusPill`, `Button` (sin gradient), `ModalMotivo`, `EmptyState`, `toast`.
- Componente nuevo: ninguno.
- A definir: listado de justificaciones pendientes (no existe endpoint: solo hay GET de change-requests); motivo de rechazo (ningún endpoint lo recibe); quién la carga hoy (`POST /attendance/{id}/justify` es DOCENTE/PRECEPTOR/ADMINISTRATIVO, no ALUMNO); aviso al alumno; renombrar componente a `SolicitudesAsistencia`.

## Revisión ux-advisor

- Incorporado: Tabs segmentados con contador (no Select); Aprobar sin gradient (evita N gradients) con Deshacer; adjunto visible; bloque de aviso colapsable.
- Descartado: migrar a BandejaTramites + detalle (recomendado A por ux-advisor); queda como alternativa para decidir con Gabriel. Descartado también quitar el modal de rechazo: reutiliza el patrón ModalMotivo existente.

## Código fuente

```html
<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Solicitudes de asistencia</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700&display=swap">
<style>
*{box-sizing:border-box}
:root{--bg1: oklch(88% 0.02 240);--bg2: oklch(83% 0.035 255);--bg3: oklch(85% 0.035 200);--surface: oklch(96% 0.006 240 / 0.7);--border: oklch(80% 0.02 240 / 0.65);--ink: oklch(22% 0.035 260);--ink-soft: oklch(40% 0.03 260);--ink-faint: oklch(55% 0.025 260);--accent: oklch(46% 0.16 225);--accent-2: oklch(48% 0.15 292);--accent-soft: oklch(87% 0.05 225);--success: oklch(58% 0.13 155);--success-bg: oklch(88% 0.06 155);--warning: oklch(66% 0.15 78);--warning-bg: oklch(89% 0.07 78);--warning-ink: oklch(40% 0.1 78);--success-ink: oklch(36% 0.09 155);--danger: oklch(56% 0.17 25);--danger-bg: oklch(88% 0.07 25);--neutral-bg: oklch(87% 0.014 260);--neutral-ink: oklch(40% 0.01 260);--dialog-bg: oklch(97% 0.004 245);--shimmer-hi: oklch(99% 0.01 240 / 0.9);}
@media (prefers-color-scheme: dark){:root:not([data-theme='light']){--bg1: oklch(20% 0.025 260);--bg2: oklch(16% 0.03 270);--bg3: oklch(18% 0.03 245);--surface: oklch(26% 0.02 260 / 0.55);--border: oklch(38% 0.02 260 / 0.55);--ink: oklch(95% 0.01 260);--ink-soft: oklch(80% 0.015 260);--ink-faint: oklch(60% 0.02 260);--accent: oklch(74% 0.13 225);--accent-2: oklch(76% 0.12 292);--accent-soft: oklch(30% 0.06 225);--success: oklch(70% 0.14 155);--success-bg: oklch(28% 0.06 155);--warning: oklch(76% 0.15 78);--warning-bg: oklch(30% 0.07 78);--warning-ink: oklch(82% 0.13 78);--success-ink: oklch(80% 0.14 155);--danger: oklch(70% 0.17 25);--danger-bg: oklch(30% 0.08 25);--neutral-bg: oklch(30% 0.012 260);--neutral-ink: oklch(78% 0.01 260);--shimmer-hi: oklch(50% 0.02 260 / 0.9);--dialog-bg: oklch(24% 0.022 260);}}
:root[data-theme='dark']{--bg1: oklch(20% 0.025 260);--bg2: oklch(16% 0.03 270);--bg3: oklch(18% 0.03 245);--surface: oklch(26% 0.02 260 / 0.55);--border: oklch(38% 0.02 260 / 0.55);--ink: oklch(95% 0.01 260);--ink-soft: oklch(80% 0.015 260);--ink-faint: oklch(60% 0.02 260);--accent: oklch(74% 0.13 225);--accent-2: oklch(76% 0.12 292);--accent-soft: oklch(30% 0.06 225);--success: oklch(70% 0.14 155);--success-bg: oklch(28% 0.06 155);--warning: oklch(76% 0.15 78);--warning-bg: oklch(30% 0.07 78);--warning-ink: oklch(82% 0.13 78);--success-ink: oklch(80% 0.14 155);--danger: oklch(70% 0.17 25);--danger-bg: oklch(30% 0.08 25);--neutral-bg: oklch(30% 0.012 260);--neutral-ink: oklch(78% 0.01 260);--shimmer-hi: oklch(50% 0.02 260 / 0.9);--dialog-bg: oklch(24% 0.022 260);}
html,body{margin:0}
body{font-family:'Manrope',system-ui,sans-serif;color:var(--ink);background:linear-gradient(135deg,var(--bg1),var(--bg2) 55%,var(--bg3));background-color:var(--bg1);min-height:100vh;background-attachment:fixed}
h1,h2,h3,.h{font-family:'Sora',system-ui,sans-serif;margin:0}
.app{display:flex;min-height:100vh}
.side{width:232px;flex:none;padding:16px 12px;display:flex;flex-direction:column;gap:4px;border-right:1px solid var(--border);background:var(--surface);backdrop-filter:blur(18px);position:sticky;top:0;height:100vh}
.logo{font-family:Sora;font-weight:700;font-size:15px;padding:6px 10px 14px}
.nav{position:relative;display:flex;flex-direction:column;gap:2px;overflow:auto}
.nav a{display:flex;align-items:center;gap:10px;padding:9px 10px;border-radius:12px;font-size:13.5px;font-weight:600;color:var(--ink-soft);text-decoration:none;position:relative;z-index:1;transition:color .2s}
.nav a i{width:15px;height:15px;border-radius:5px;border:2px solid currentColor;opacity:.7;flex:none}
.nav a.on{color:#fff;background:linear-gradient(135deg,var(--accent),var(--accent-2))}
.nav a:not(.on):hover{background:var(--accent-soft)}
.side .out{margin-top:auto;padding:9px 10px;font-size:13.5px;font-weight:600;color:var(--ink-soft)}
.main{flex:1;min-width:0;display:flex;flex-direction:column}
.top{display:flex;align-items:center;gap:10px;padding:12px 24px;justify-content:flex-end}
.burger{display:none;margin-right:auto}
.content{padding:8px 24px 48px;max-width:1120px;width:100%;margin:0 auto;display:flex;flex-direction:column;gap:16px}
.glass{background:var(--surface);border:1px solid var(--border);border-radius:20px;backdrop-filter:blur(18px);box-shadow:0 1px 0 oklch(100% 0 0 / .25) inset,0 8px 24px oklch(20% .03 260 / .08);}
.glass.int{cursor:pointer;transition:transform .2s,box-shadow .2s,border-color .2s}.glass.int:hover{transform:translateY(-2px);border-color:var(--accent);box-shadow:0 12px 28px oklch(20% .03 260 / .16)}
.p{padding:16px}
.btn{font:600 13.5px Manrope;border-radius:12px;padding:9px 16px;border:1px solid transparent;cursor:pointer;color:var(--ink);background:var(--neutral-bg);transition:transform .15s,box-shadow .2s}
.btn:hover{transform:translateY(-1px)}
.btn.g{color:#fff;background:linear-gradient(135deg,var(--accent),var(--accent-2));box-shadow:0 6px 18px color-mix(in oklch,var(--accent) 40%,transparent)}
.btn.o{background:transparent;border-color:var(--border)}
.btn.o:hover{background:var(--accent-soft)}
.btn.d{background:var(--danger-bg);color:var(--danger)}
.btn.sm{padding:6px 12px;font-size:12.5px}
.btn:disabled{opacity:.5;cursor:not-allowed;transform:none}
.pill{display:inline-flex;align-items:center;gap:6px;border-radius:999px;padding:3px 10px;font-size:12px;font-weight:700;white-space:nowrap}
.pill.dot:before{content:'';width:6px;height:6px;border-radius:50%;background:currentColor}
.t-success{background:var(--success-bg);color:var(--success-ink)}.t-warning{background:var(--warning-bg);color:var(--warning-ink)}.t-danger{background:var(--danger-bg);color:var(--danger)}.t-neutral{background:var(--neutral-bg);color:var(--neutral-ink)}.t-accent{background:var(--accent-soft);color:var(--accent)}
.hd{display:flex;justify-content:space-between;align-items:flex-start;gap:12px;flex-wrap:wrap}
.hd h1{font-size:24px}.sub{color:var(--ink-soft);font-size:14px;margin-top:2px}
.faint{color:var(--ink-faint)}.soft{color:var(--ink-soft)}.sm{font-size:12.5px}
.tabs{display:inline-flex;position:relative;padding:4px;border-radius:14px;background:var(--neutral-bg);gap:2px;flex-wrap:wrap}
.tabs button{border:0;background:transparent;font:600 13px Manrope;color:var(--ink-soft);padding:7px 14px;border-radius:10px;cursor:pointer;position:relative;z-index:1;transition:color .2s}
.tabs button.on{color:#fff}
.tabs .bg{position:absolute;top:4px;bottom:4px;border-radius:10px;background:linear-gradient(135deg,var(--accent),var(--accent-2));transition:left .25s,width .25s;z-index:0}
.tabs .n{opacity:.8;margin-left:4px}
.row{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:12px 16px;border-radius:16px;transition:background .15s}
.row:hover{background:color-mix(in oklch,var(--neutral-bg) 60%,transparent)}
.grid{display:grid;gap:12px}
.g2{grid-template-columns:repeat(auto-fit,minmax(200px,1fr))}
table{width:100%;border-collapse:collapse}
th{position:sticky;top:0;text-align:left;font-size:11.5px;text-transform:uppercase;letter-spacing:.04em;color:var(--ink-faint);padding:10px 14px;border-bottom:1px solid var(--border)}
td{padding:12px 14px;border-bottom:1px solid var(--border);font-size:13.5px}
tbody tr:hover{background:var(--accent-soft)}
tbody tr:last-child td{border-bottom:0}
label{font-size:12.5px;font-weight:700;color:var(--ink-soft);display:block;margin-bottom:5px}
input,select,textarea{width:100%;font:500 14px Manrope;color:var(--ink);background:var(--surface);border:1px solid var(--border);border-radius:12px;padding:9px 12px}
input:focus,select:focus,textarea:focus{outline:2px solid var(--accent);outline-offset:1px}
input[readonly]{cursor:default;opacity:.85}
.err{color:var(--danger);font-size:12px;margin-top:4px}
.overlay{position:fixed;inset:0;background:oklch(10% .02 260 / .5);display:none;align-items:center;justify-content:center;z-index:50;padding:16px}
.overlay.open{display:flex}
.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:20px;padding:22px;max-width:440px;width:100%;animation:pop .22s}
.dlg h3{font-size:17px;margin-bottom:6px}.dlg .acts{display:flex;justify-content:flex-end;gap:8px;margin-top:16px}
@keyframes pop{from{transform:scale(.94);opacity:0}to{transform:none;opacity:1}}
@keyframes stag{from{transform:translateY(8px);opacity:0}to{transform:none;opacity:1}}
.st>*{animation:stag .35s both}.st>*:nth-child(2){animation-delay:.05s}.st>*:nth-child(3){animation-delay:.1s}.st>*:nth-child(4){animation-delay:.15s}.st>*:nth-child(5){animation-delay:.2s}
.toast{position:fixed;bottom:20px;right:20px;background:var(--dialog-bg);border:1px solid var(--border);border-left:4px solid var(--success);border-radius:14px;padding:12px 16px;font-size:13.5px;font-weight:600;animation:pop .25s;z-index:60;max-width:calc(100% - 40px)}
.skel{height:56px;border-radius:14px;background:linear-gradient(90deg,var(--neutral-bg),var(--shimmer-hi),var(--neutral-bg));background-size:200% 100%;animation:sh 1.4s infinite}
@keyframes sh{to{background-position:-200% 0}}
.empty{text-align:center;padding:28px 12px;color:var(--ink-soft)}
.empty b{display:block;font-family:Sora;color:var(--ink);margin-bottom:4px}
.note{border-radius:14px;padding:10px 14px;font-size:13px;background:var(--accent-soft);color:var(--ink)}
.todo{display:inline-block;font-size:11px;font-weight:700;border:1px dashed var(--warning);color:var(--warning-ink);border-radius:8px;padding:1px 7px;margin-left:6px}
.mock{display:flex;align-items:center;gap:8px;flex-wrap:wrap;font-size:12px;color:var(--ink-faint);border:1px dashed var(--border);border-radius:14px;padding:8px 12px}
.mock select{width:auto;padding:5px 10px;font-size:12.5px}
.menu{position:absolute;right:0;top:34px;min-width:230px;background:var(--dialog-bg);border:1px solid var(--border);border-radius:14px;padding:6px;z-index:20;display:none;box-shadow:0 12px 28px oklch(10% .02 260 / .25)}
.menu.open{display:block}.menu button{display:block;width:100%;text-align:left;border:0;background:transparent;font:600 13px Manrope;color:var(--ink);padding:9px 10px;border-radius:9px;cursor:pointer}.menu button:hover{background:var(--accent-soft)}
.diff td:nth-child(3){font-weight:700}
.cards{display:none}.bd{display:none}.bd.open{display:block;position:fixed;inset:0;background:oklch(10% .02 260 / .5);z-index:40}.fchips{display:none;gap:6px;flex-wrap:wrap;padding:10px 10px 0}.chip{border:1px solid var(--border);background:transparent;color:var(--ink-soft);font:600 12.5px Manrope;border-radius:999px;padding:5px 12px;cursor:pointer}.chip.on{background:var(--accent-soft);color:var(--accent);border-color:var(--accent)}
.drawer{display:none}
@media (max-width:820px){
 .side{display:none}.burger{display:inline-flex}.top{padding:10px 16px}.content{padding:4px 16px 40px}
 .drawer.open{display:flex;position:fixed;inset:0 25% 0 0;z-index:41;flex-direction:column;gap:4px;padding:16px 12px;background:var(--dialog-bg);border-right:1px solid var(--border)}
 .drawer .nav a.on{color:#fff}
 .tbl-wrap table{display:none}.fchips{display:flex}.cards{display:flex;flex-direction:column;gap:10px;padding:10px}
 .hd{flex-direction:column;align-items:stretch}.hd .btn{width:100%}
}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style></head><body>
<div class="app"><aside class="side"><div class="logo">Instituto · Preceptor</div><nav class="nav"><a href="#" class=""><i></i>Inicio</a><a href="#" class=""><i></i>Alumnos</a><a href="#" class=""><i></i>Oferta académica</a><a href="#" class=""><i></i>Mesas de examen</a><a href="#" class="on"><i></i>Solicitudes de asistencia</a><a href="#" class=""><i></i>Períodos</a></nav><div class="out">Cerrar sesión</div></aside>
<div class="bd" id="bd" onclick="document.getElementById('drawer').classList.remove('open');this.classList.remove('open')"></div><div class="drawer" id="drawer"><button class="btn o sm" style="align-self:flex-end" aria-label="Cerrar menú" onclick="document.getElementById('drawer').classList.remove('open');document.getElementById('bd').classList.remove('open')">✕ Cerrar</button><div class="logo">Instituto · Preceptor</div><nav class="nav"><a href="#" class=""><i></i>Inicio</a><a href="#" class=""><i></i>Alumnos</a><a href="#" class=""><i></i>Oferta académica</a><a href="#" class=""><i></i>Mesas de examen</a><a href="#" class="on"><i></i>Solicitudes de asistencia</a><a href="#" class=""><i></i>Períodos</a></nav><div class="out">Cerrar sesión</div></div>
<div class="main"><div class="top"><button class="btn o sm burger" onclick="document.getElementById('drawer').classList.add('open');document.getElementById('bd').classList.add('open')" aria-label="Menú">☰ Menú</button><button class="btn o sm" id="theme">Modo oscuro</button></div>
<main class="content st" id="root">
<div class="hd"><div><h1>Solicitudes de asistencia</h1><div class="sub" id="sub"></div></div></div>
<div class="mock"><b>Maqueta:</b> vista <select id="ver"><option value="new" selected>Nueva</option><option value="old">Actual</option></select> rol <select id="rol"><option>Preceptor</option><option>Administrativo</option></select> <span>(ambos ven lo mismo: mismos permisos en el backend)</span></div>
<div id="tabsw"><div class="tabs" id="tabs"><button class="on" data-v="all">Todas <span class="n" id="n0"></span></button><button data-v="corr">Correcciones <span class="n" id="n1"></span></button><button data-v="just">Justificaciones <span class="n" id="n2"></span></button></div></div>
<div id="list" style="display:flex;flex-direction:column;gap:12px"></div>
<details class="glass p" id="aviso" open><summary class="h" style="cursor:pointer;font-size:14px;font-weight:600">Aviso que recibe el alumno</summary><div style="height:8px"></div><div class="grid g2">
<div class="row glass"><div><div class="h" style="font-size:13.5px;font-weight:600">Tu justificación fue aprobada</div><div class="faint sm">Historia del Arte · 14/10 · tu inasistencia pasó a Justificada</div></div></div>
<div class="row glass"><div><div class="h" style="font-size:13.5px;font-weight:600">Tu justificación fue rechazada</div><div class="faint sm">Historia del Arte · 14/10 · la inasistencia sigue como Ausente <span class="todo">a definir: motivo</span></div></div></div></div>
<div class="sm soft" style="margin-top:8px">Aprobar dispara el evento de cambio de asistencia (existe). Que el alumno reciba aviso y su texto: <span class="todo">a definir</span> (confirmar en notificaciones).</div></details>
</main></div></div>
<div class="overlay" id="ov"><div class="dlg" id="dlg"></div></div>
<script>
const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
(function(){const r=document.documentElement,b=$('#theme');const dk=()=>r.dataset.theme?r.dataset.theme==='dark':matchMedia('(prefers-color-scheme: dark)').matches;
const lab=()=>b.textContent=dk()?'Modo claro':'Modo oscuro';b.onclick=()=>{r.dataset.theme=dk()?'light':'dark';lab()};lab()})();
function toast(t,tone,undo){const e=document.createElement('div');e.className='toast';e.style.borderLeftColor='var(--'+(tone||'success')+')';e.textContent=t+' ';if(undo){const u=document.createElement('button');u.className='btn o sm';u.textContent='Deshacer';u.onclick=()=>{undo();e.remove()};e.appendChild(u)};document.body.appendChild(e);setTimeout(()=>e.remove(),5000)}
function dialog(h,a){$('#dlg').innerHTML=h;$('#ov').classList.add('open');}
function closeDlg(){$('#ov').classList.remove('open')}
$('#ov').onclick=e=>{if(e.target.id==='ov')closeDlg()};
function seg(el,cb){const bg=document.createElement('span');bg.className='bg';el.prepend(bg);const mv=b=>{bg.style.left=b.offsetLeft+'px';bg.style.width=b.offsetWidth+'px'};
$$('button',el).forEach(b=>b.onclick=()=>{$$('button',el).forEach(x=>x.classList.remove('on'));b.classList.add('on');mv(b);cb&&cb(b.dataset.v)});mv($('button.on',el));addEventListener('resize',()=>mv($('button.on',el)))}

const D=[
{k:'corr',m:'Historia del Arte · Comisión A',who:'Docente',who2:'Prof. Lucía Ferreyra',al:'Mateo Giménez',cl:'14/10/2026',ch:'Ausente → Presente',mo:'El alumno llegó y quedó sin marcar.',id:'#41'},
{k:'just',m:'Historia del Arte · Comisión A',who:'Cargada por',who2:'Preceptora Ana Ruiz',al:'Valentina Suárez',cl:'14/10/2026',ch:'Ausente → Justificada',mo:'Certificado médico por gripe.',adj:'certificado-medico.pdf',id:'#42'},
{k:'corr',m:'Taller de Cerámica · Comisión B',who:'Docente',who2:'Prof. Martín Rossi',al:'Sofía Aguirre',cl:'09/10/2026',ch:'Tarde → Presente',mo:'Error de carga, ingresó a horario.',id:'#43'},
{k:'just',m:'Introducción a la Museología · Comisión A',who:'Cargada por',who2:'Prof. Julián Paz',al:'Tomás Herrera',cl:'07/10/2026',ch:'Ausente → Justificada',mo:'Viaje por duelo familiar.',adj:'sin adjunto',id:'#44'}];
let f='all';
const oldHtml=()=>D.filter(x=>x.k==='corr').map(x=>card(x,true)).join('');
function card(x,old){const t=x.k==='just'?'<span class="pill t-accent">Justificación</span>':'<span class="pill t-neutral">Corrección</span>';
return `<div class="glass p" style="display:flex;flex-direction:column;gap:10px"><div style="display:flex;justify-content:space-between;gap:8px;flex-wrap:wrap;align-items:center"><div class="h" style="font-size:14.5px;font-weight:600">${x.m}</div><div style="display:flex;gap:8px;align-items:center">${old?'':t}<span class="faint sm">Solicitud ${x.id}</span></div></div>
<div class="grid g2" style="font-size:12.5px;gap:8px"><div><div class="faint">${x.who}</div><b>${x.who2}</b></div><div><div class="faint">Alumno</div><b>${x.al}</b></div><div><div class="faint">Clase</div><b>${x.cl}</b></div><div><div class="faint">Cambio pedido</div><b>${x.ch}</b></div></div>
<div><div class="faint sm">Motivo</div><div style="font-size:13px">${x.mo}</div>${x.adj&&!old?`<a href="#" class="sm" style="color:var(--accent);font-weight:700">📎 ${x.adj}</a>`:''}</div>
<div style="display:flex;justify-content:flex-end;gap:8px"><button class="btn o sm" onclick="rej('${x.id}')">Rechazar</button><button class="btn ${old?'g':''} sm" onclick="ok('${x.id}')">Aprobar</button></div></div>`}
function draw(){const old=$('#ver').value==='old';$('#tabsw').style.display=old?'none':'';$('#aviso').style.display=old?'none':'';
$('#sub').textContent=old?'Modificaciones pedidas por docentes sobre asistencia ya cargada':'Correcciones pedidas por docentes y justificaciones de inasistencia';
$('#n0').textContent=D.length;$('#n1').textContent=D.filter(x=>x.k==='corr').length;$('#n2').textContent=D.filter(x=>x.k==='just').length;
const L=old?D.filter(x=>x.k==='corr'):D.filter(x=>f==='all'||x.k===f);
$('#list').innerHTML=L.length?(old?L.map(x=>card(x,true)).join('')+'<div class="note">Pantalla actual: solo correcciones, un botón gradient por cada tarjeta, el rechazo no pide motivo.</div>':L.map(x=>card(x)).join('')):'<div class="glass p empty"><b>Sin solicitudes pendientes</b>Cuando haya una corrección o justificación, aparece acá.</div>'}
seg($('#tabs'),v=>{f=v;draw()});$('#ver').onchange=draw;draw();
function ok(id){const i=D.findIndex(x=>x.id===id),x=D[i];D.splice(i,1);draw();toast('Solicitud aprobada',null,()=>{D.splice(i,0,x);draw()})}
function rej(id){dialog(`<h3>Rechazar solicitud ${id}</h3><label>Motivo <span class="todo">a definir: hoy el backend no recibe ni guarda motivo al rechazar</span></label><textarea rows="3" id="mot" placeholder="Explicá por qué se rechaza"></textarea><div class="err" id="e" hidden>Ingresá un motivo</div><div class="acts"><button class="btn o" onclick="closeDlg()">Cancelar</button><button class="btn d" onclick="doRej('${id}')">Rechazar</button></div>`)}
function doRej(id){if(!$('#mot').value.trim()){$('#e').hidden=false;return}closeDlg();const i=D.findIndex(x=>x.id===id);D.splice(i,1);draw();toast('Solicitud rechazada','danger')}

</script></body></html>
```
