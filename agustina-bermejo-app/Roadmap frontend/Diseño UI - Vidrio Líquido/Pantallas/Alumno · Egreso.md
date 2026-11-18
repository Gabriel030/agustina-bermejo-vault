---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Alumno
rol: Alumno
archivo original: AlumnoEgreso.html
artifact: https://claude.ai/artifact/9kxCSVLYZwiWnPgw5LcgrF
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Alumno · Egreso

Solicitud de egreso en Mis carreras (nueva pestaña Egreso). POST /me/program-enrollments/{id}/graduation-request sin body; 400/409 si no es elegible o ya hay solicitud activa. Cadena: REQUESTED, ADMIN_VERIFIED (Administrativo verifica deuda), APPROVED/REJECTED (Director; rechazo con motivo).

## Componentes a usar

- Mis carreras (`AlumnoMisCarreras`) + `Tabs segmented` (pestaña nueva Egreso), `PageContainer` con `action`, `GlassCard`, `StatusPill`, `Dialog` (confirmar solicitud), `toast`.
- Bandeja Director existente (`BandejaTramites`, `DirectorAprobacionesEgresos`) sin cambios.
- Componente nuevo: ninguno (`EgresoCard` de dominio workspace, compuesta con los anteriores).
- A definir: qué pasa tras APPROVED (certificado con QR en backlog); GET de la solicitud del alumno (no hay `GET /me/...graduation-request`; hoy solo POST y listados de staff).

## Revisión ux-advisor

- Incorporado: Egreso como pestaña real (no card flotante); CTA gradient único en el encabezado y solo en estado elegible/rechazada; pill + línea de contexto en vez de Stepper; Dialog solo para confirmar; sin repetir ratio de créditos (solo el faltante); bloque de bandeja del equipo colapsado como referencia.
- Descartado: Stepper de lectura (sugiere navegación).

## Código fuente

```html
<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Alumno Egreso</title>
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
<div class="app"><aside class="side"><div class="logo">Instituto · Alumno</div><nav class="nav"><a href="#" class=""><i></i>Inicio</a><a href="#" class=""><i></i>Mis cursos</a><a href="#" class="on"><i></i>Mis carreras</a><a href="#" class=""><i></i>Pagos</a><a href="#" class=""><i></i>Catálogo</a><a href="#" class=""><i></i>Opciones</a></nav><div class="out">Cerrar sesión</div></aside>
<div class="bd" id="bd" onclick="document.getElementById('drawer').classList.remove('open');this.classList.remove('open')"></div><div class="drawer" id="drawer"><button class="btn o sm" style="align-self:flex-end" aria-label="Cerrar menú" onclick="document.getElementById('drawer').classList.remove('open');document.getElementById('bd').classList.remove('open')">✕ Cerrar</button><div class="logo">Instituto · Alumno</div><nav class="nav"><a href="#" class=""><i></i>Inicio</a><a href="#" class=""><i></i>Mis cursos</a><a href="#" class="on"><i></i>Mis carreras</a><a href="#" class=""><i></i>Pagos</a><a href="#" class=""><i></i>Catálogo</a><a href="#" class=""><i></i>Opciones</a></nav><div class="out">Cerrar sesión</div></div>
<div class="main"><div class="top"><button class="btn o sm burger" onclick="document.getElementById('drawer').classList.add('open');document.getElementById('bd').classList.add('open')" aria-label="Menú">☰ Menú</button><button class="btn o sm" id="theme">Modo oscuro</button></div>
<main class="content st" id="root">
<div class="hd"><div><h1>Mis carreras</h1><div class="sub">Tecnicatura en Gestión Cultural · Cohorte 2024</div></div><div id="act"></div></div>
<div class="mock"><b>Maqueta:</b> estado del egreso <select id="st"><option value="noelig">No elegible</option><option value="elig" selected>Elegible</option><option value="req">Solicitada</option><option value="ver">Deuda verificada</option><option value="apr">Aprobada</option><option value="rej">Rechazada</option></select> <span>(en la app lo define el backend: GET progreso + solicitud)</span></div>
<div class="tabs" id="tabs" style="align-self:flex-start"><button data-v="m">Materias</button><button data-v="p">Plan de estudio</button><button data-v="a">Asistencia</button><button data-v="n">Notas</button><button data-v="e">Mesas de examen</button><button class="on" data-v="g">Egreso</button></div>
<div class="glass p" id="card"></div><div class="note" id="other" hidden>Las otras pestañas ya existen en la app (sin cambios). La nueva es <b>Egreso</b>, última de la fila.</div>
<details class="glass p"><summary class="h" style="cursor:pointer;font-size:14px;font-weight:600">Referencia: así llega a la bandeja del equipo (pantalla existente)</summary><div style="height:8px"></div>
<div class="sm soft" style="margin-bottom:8px">Cadena real del backend: el Administrativo verifica la deuda y el Director aprueba o rechaza con motivo. La bandeja de egresos del Director ya existe; la solicitud del alumno cae ahí.</div>
<div class="row"><div><div class="h" style="font-size:14px;font-weight:600">Valentina Suárez · Tecnicatura en Gestión Cultural</div><div class="faint sm" id="dirDate">Solicitado 28/10/2026</div></div><span class="pill t-warning dot" id="dirPill">Pendiente de revisión</span></div></details>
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

const C={
noelig:{pill:['neutral','Todavía no elegible'],t:'Te faltan 2 materias obligatorias para poder pedir el egreso.',list:['Taller de Gestión de Proyectos II','Práctica Profesional'],link:'Ver en Plan de estudio',ctx:''},
elig:{pill:['success','Elegible'],t:'Cumplís con los requisitos del plan. Podés solicitar tu egreso.',ctx:'Al solicitarlo, Administración revisa tu situación de deuda y la Dirección decide.'},
req:{pill:['warning','Solicitada'],t:'Enviaste tu solicitud el 28/10/2026.',ctx:'Paso siguiente: Administración verifica que no tengas deuda pendiente.'},
ver:{pill:['accent','En revisión de Dirección'],t:'Administración verificó tu situación de deuda el 29/10/2026.',ctx:'Paso siguiente: la Dirección aprueba o rechaza.'},
apr:{pill:['success','Egreso aprobado'],t:'La Dirección aprobó tu egreso el 30/10/2026.',ctx:'Qué pasa después: <span class="todo">a definir</span> (certificado de egreso con QR está en backlog; hoy no hay entrega de documento desde esta pantalla).'},
rej:{pill:['danger','Rechazada'],t:'La Dirección rechazó tu solicitud el 30/10/2026.',motivo:'Tenés una cuota de septiembre sin regularizar.',ctx:'Resolvé el motivo y volvé a solicitar.'}};
function render(){const k=$('#st').value,c=C[k];let h=`<div style="display:flex;justify-content:space-between;gap:10px;flex-wrap:wrap;align-items:center"><h2 class="h" style="font-size:16px">Egreso</h2><span class="pill t-${c.pill[0]} dot">${c.pill[1]}</span></div><p style="margin:10px 0 4px;font-size:14px">${c.t}</p>`;
if(c.list)h+=`<ul class="soft" style="margin:6px 0 8px;padding-left:20px;font-size:13.5px">${c.list.map(x=>`<li>${x}</li>`).join('')}</ul><a href="#" class="sm" style="color:var(--accent);font-weight:700">${c.link} →</a>`;
if(c.motivo)h+=`<div style="color:var(--danger);font-weight:700;font-size:13px;margin:4px 0">Motivo: “${c.motivo}”</div>`;
if(c.ctx)h+=`<div class="sm soft" style="margin-top:6px">${c.ctx}</div>`;
$('#card').innerHTML=h;
$('#act').innerHTML=(k==='elig'||k==='rej')?`<button class="btn g" onclick="ask()">${k==='rej'?'Volver a solicitar egreso':'Solicitar egreso'}</button>`:'';
const d={req:['warning','Pendiente de revisión','Solicitado 28/10/2026'],ver:['warning','Pendiente de revisión','Solicitado 28/10/2026 · deuda verificada'],apr:['success','Aprobado','Decidido 30/10/2026'],rej:['danger','Rechazado','Decidido 30/10/2026']}[k]||['neutral','Sin solicitud','—'];
$('#dirPill').className='pill dot t-'+d[0];$('#dirPill').textContent=d[1];$('#dirDate').textContent=d[2];}
function ask(){dialog(`<h3>¿Solicitar el egreso?</h3><p class="soft" style="font-size:14px">Se enviará tu solicitud a Administración y Dirección. No podés tener otra solicitud activa para esta carrera.</p><div class="acts"><button class="btn o" onclick="closeDlg()">Cancelar</button><button class="btn g" onclick="send()">Solicitar</button></div>`)}
function send(){closeDlg();$('#st').value='req';render();toast('Solicitud de egreso enviada')}
seg($('#tabs'),v=>{$('#card').hidden=v!=='g';$('#other').hidden=v==='g'});$('#st').onchange=render;render();

</script></body></html>
```
