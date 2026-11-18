---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor y Administrativo
rol: Preceptor
archivo original: PreceptorPeríodoslectivos.html
artifact: https://claude.ai/artifact/UoLSegSdJCqUiwL3D4uJGP
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Preceptor · Períodos lectivos

Pantalla Períodos (hoy Placeholder). TermController: GET /terms, POST /terms, PUT /terms/{id}, activate/deactivate, enrollment/open|close|clear-override. Validación real: fin no anterior a inicio (InvalidTermDatesException); ventana de inscripción válida (EnrollmentWindow); cambio de fechas contra TermScheduleChangeValidator. Edición solo permite descripción, fechas y ventana (no año ni tipo).

## Componentes a usar

- `DataTable` (filtros Excel Tipo/Estado, cards bajo 768px), `DropdownMenu` por fila, `StatusPill` x2, `PageContainer` con `action` (único gradient), `Input`/`Select`, `Dialog` (confirmar activar/desactivar/abrir/cerrar), `Skeleton`, `EmptyState`, tabla Hoy/Nuevo/Diferencia (patrón `AmountDiffTable`).
- Componente nuevo: ninguno (en la maqueta los filtros están a mano; en la app es `ColumnFilter`).
- A definir: catálogo de tipos (`type` es String libre); relación con 'Años lectivos' del Director.

## Revisión ux-advisor

- Incorporado: alta/edición en página propia; edición con paso Hoy/Nuevo/Diferencia con todos los campos modificados; dos pills (activo / inscripción) con estado 'Abierta (manual)' y 'Según ventana'; filtros con indicador y chips en mobile; estado de carga.
- Descartado: reemplazar los Dialog de activar/abrir/cerrar por confirmación inline (son acciones breves, caso legítimo de Dialog).

## Código fuente

```html
<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Períodos lectivos</title>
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
<div class="app"><aside class="side"><div class="logo">Instituto · Preceptor</div><nav class="nav"><a href="#" class=""><i></i>Inicio</a><a href="#" class=""><i></i>Alumnos</a><a href="#" class=""><i></i>Oferta académica</a><a href="#" class=""><i></i>Mesas de examen</a><a href="#" class=""><i></i>Solicitudes de asistencia</a><a href="#" class="on"><i></i>Períodos</a></nav><div class="out">Cerrar sesión</div></aside>
<div class="bd" id="bd" onclick="document.getElementById('drawer').classList.remove('open');this.classList.remove('open')"></div><div class="drawer" id="drawer"><button class="btn o sm" style="align-self:flex-end" aria-label="Cerrar menú" onclick="document.getElementById('drawer').classList.remove('open');document.getElementById('bd').classList.remove('open')">✕ Cerrar</button><div class="logo">Instituto · Preceptor</div><nav class="nav"><a href="#" class=""><i></i>Inicio</a><a href="#" class=""><i></i>Alumnos</a><a href="#" class=""><i></i>Oferta académica</a><a href="#" class=""><i></i>Mesas de examen</a><a href="#" class=""><i></i>Solicitudes de asistencia</a><a href="#" class="on"><i></i>Períodos</a></nav><div class="out">Cerrar sesión</div></div>
<div class="main"><div class="top"><button class="btn o sm burger" onclick="document.getElementById('drawer').classList.add('open');document.getElementById('bd').classList.add('open')" aria-label="Menú">☰ Menú</button><button class="btn o sm" id="theme">Modo oscuro</button></div>
<main class="content st" id="root">
<div id="vList"><div class="hd"><div><h1>Períodos lectivos</h1><div class="sub">Calendario de cursada e inscripción</div></div><button class="btn g" onclick="show('vForm')">Nuevo período</button></div>
<div class="mock" style="margin-top:12px"><b>Maqueta:</b> <button class="btn o sm" onclick="load()">Ver estado de carga</button></div><div class="glass tbl-wrap" style="margin-top:12px;overflow:visible"><div id="tb"></div></div></div>
<div id="vForm" hidden></div>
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

const T=[
{id:1,y:2026,d:'Primer cuatrimestre',ty:'Cuatrimestral',s:'02/03/2026',e:'03/07/2026',st:'ACTIVE',en:'closed'},
{id:2,y:2026,d:'Segundo cuatrimestre',ty:'Cuatrimestral',s:'03/08/2026',e:'28/11/2026',st:'ACTIVE',en:'open'},
{id:3,y:2026,d:'Anual 2026',ty:'Anual',s:'02/03/2026',e:'28/11/2026',st:'ACTIVE',en:'manual'},
{id:4,y:2027,d:'Primer cuatrimestre',ty:'Cuatrimestral',s:'01/03/2027',e:'02/07/2027',st:'ACTIVE',en:'window'},
{id:5,y:2025,d:'Anual 2025',ty:'Anual',s:'03/03/2025',e:'28/11/2025',st:'INACTIVE',en:'closed'}];
const fl={ty:new Set(),st:new Set()};
const EN={open:['success','Abierta'],closed:['neutral','Cerrada'],window:['accent','Según ventana'],manual:['warning','Abierta (manual)']};
function rows(){return T.filter(t=>(!fl.ty.size||fl.ty.has(t.ty))&&(!fl.st.size||fl.st.has(t.st)))}
function menu(t){return `<div style="position:relative;display:inline-block"><button class="btn o sm" aria-label="Acciones" onclick="tg(event,${t.id})">⋮</button><div class="menu" id="m${t.id}"><button onclick="show('vForm',${t.id})">Editar período</button><button onclick="cf(${t.id},'tog')">${t.st==='ACTIVE'?'Desactivar':'Activar'} período</button>${t.st==='ACTIVE'?`<button onclick="cf(${t.id},'open')">Abrir inscripción ahora</button><button onclick="cf(${t.id},'close')">Cerrar inscripción ahora</button>${t.en==='manual'?`<button onclick="cf(${t.id},'clr')">Quitar apertura manual</button>`:''}`:''}</div></div>`}
function filt(k,label,opts){return `<span style="position:relative">${label} <a href="#" onclick="event.preventDefault();$('#f${k}').classList.toggle('open')" style="color:${fl[k].size?'var(--accent)':'var(--ink-faint)'}">▾${fl[k].size?' ('+fl[k].size+')':''}</a><div class="menu" id="f${k}" style="text-transform:none;letter-spacing:0;font-size:13px;font-weight:600">${opts.map(([v,l])=>`<label style="display:flex;gap:8px;align-items:center;padding:6px 8px;margin:0;color:var(--ink)"><input type="checkbox" style="width:auto" ${fl[k].has(v)?'checked':''} onchange="fl['${k}'][this.checked?'add':'delete']('${v}');draw()">${l}</label>`).join('')}</div></span>`}
function draw(){const R=rows();
const th=`<table><thead><tr><th>Período</th><th>${filt('ty','Tipo',[['Anual','Anual'],['Cuatrimestral','Cuatrimestral']])}</th><th>Fechas</th><th>${filt('st','Estado',[['ACTIVE','Activo'],['INACTIVE','Inactivo']])}</th><th>Inscripción</th><th></th></tr></thead><tbody>`;
const tr=R.map(t=>`<tr><td><b>${t.d}</b><div class="faint sm">${t.y}</div></td><td>${t.ty}</td><td>${t.s} → ${t.e}</td><td><span class="pill dot ${t.st==='ACTIVE'?'t-success':'t-neutral'}">${t.st==='ACTIVE'?'Activo':'Inactivo'}</span></td><td><span class="pill dot t-${EN[t.en][0]}">${EN[t.en][1]}</span></td><td style="text-align:right">${menu(t)}</td></tr>`).join('');
const cards=R.map(t=>`<div class="glass p"><div style="display:flex;justify-content:space-between"><div><b class="h">${t.d}</b><div class="faint sm">${t.y} · ${t.ty}</div></div>${menu(t)}</div><div class="sm soft" style="margin:6px 0">${t.s} → ${t.e}</div><span class="pill dot ${t.st==='ACTIVE'?'t-success':'t-neutral'}">${t.st==='ACTIVE'?'Activo':'Inactivo'}</span> <span class="pill dot t-${EN[t.en][0]}">Inscripción: ${EN[t.en][1]}</span></div>`).join('');
$('#tb').innerHTML=th+(R.length?tr:`<tr><td colspan="6"><div class="empty"><b>Sin períodos con esos filtros</b>Quitá un filtro o creá un período nuevo.</div></td></tr>`)+`</tbody></table><div class="fchips">${[['ty','Anual','Anual'],['ty','Cuatrimestral','Cuatrimestral'],['st','ACTIVE','Activo'],['st','INACTIVE','Inactivo']].map(([k,v,l])=>`<button class="chip ${fl[k].has(v)?'on':''}" onclick="fl['${k}'][fl['${k}'].has('${v}')?'delete':'add']('${v}');draw()">${l}</button>`).join('')}</div><div class="cards">${cards}</div>`}
function tg(e,id){e.stopPropagation();$$('.menu').forEach(m=>m.classList.remove('open'));$('#m'+id).classList.add('open')}
document.addEventListener('click',e=>{if(!e.target.closest('.menu')&&!e.target.closest('th'))$$('.menu').forEach(m=>m.classList.remove('open'))});
function cf(id,a){const t=T.find(x=>x.id===id),msg={tog:t.st==='ACTIVE'?'El período deja de estar disponible para nuevas cursadas.':'El período vuelve a estar disponible.',open:'La inscripción queda abierta aunque la ventana todavía no haya empezado.',close:'La inscripción queda cerrada aunque la ventana siga vigente.',clr:'La inscripción vuelve a regirse solo por su ventana de fechas.'}[a],tt={tog:(t.st==='ACTIVE'?'Desactivar':'Activar')+' período',open:'Abrir inscripción',close:'Cerrar inscripción',clr:'Quitar apertura manual'}[a];
dialog(`<h3>${tt}: ${t.d} ${t.y}</h3><p class="soft" style="font-size:14px">${msg}</p><div class="acts"><button class="btn o" onclick="closeDlg()">Cancelar</button><button class="btn ${a==='tog'&&t.st==='ACTIVE'?'d':''}" onclick="ap(${id},'${a}')">Confirmar</button></div>`)}
function ap(id,a){const t=T.find(x=>x.id===id);if(a==='tog')t.st=t.st==='ACTIVE'?'INACTIVE':'ACTIVE';if(a==='open')t.en='manual';if(a==='close')t.en='closed';if(a==='clr')t.en='window';closeDlg();draw();toast('Cambio aplicado')}
let step=1;
function show(v,id){$('#vList').hidden=v!=='vList';$('#vForm').hidden=v!=='vForm';if(v==='vForm'){step=1;form(id?T.find(x=>x.id===id):null)}}
function form(t){const ed=!!t;const hoy={s:'2026-08-03',e:'2026-11-28'};
$('#vForm').innerHTML=`<a href="#" onclick="event.preventDefault();show('vList')" class="sm" style="color:var(--accent);font-weight:700">← Volver a Períodos</a>
<div class="hd" style="margin:8px 0 16px"><div><h1>${ed?'Editar período':'Nuevo período'}</h1><div class="sub">${ed?t.d+' '+t.y:'Definí el calendario de cursada y, si querés, la ventana de inscripción'}</div></div></div>
<div class="glass p" style="display:flex;flex-direction:column;gap:14px" id="fb"></div>`;fb(ed,t)}
let cur;function fb(ed,t){cur=t;const sv=ed?'2026-08-03':'',ev=ed?'2026-11-28':'';
if(ed&&step===2){$('#fb').innerHTML=`<h2 class="h" style="font-size:15px">Confirmá los cambios</h2><div class="note">Este período está activo: el cambio de fechas se valida contra cursadas y comisiones ya cargadas (<span class="todo">a definir: qué mensajes muestra el backend si hay conflicto</span>).</div>${diff(cur)}<div style="display:flex;justify-content:space-between;gap:8px;flex-wrap:wrap"><button class="btn o" onclick="step=1;fb(true)">Volver</button><button class="btn g" onclick="show('vList');toast('Período actualizado')">Confirmar cambios</button></div>`;return}
$('#fb').innerHTML=`<div class="grid g2"><div><label>Año</label><input id="fy" type="number" value="${ed?2026:2026}" ${ed?'readonly':''}></div>
<div><label>Tipo ${ed?'':'<span class="todo">catálogo de tipos a definir</span>'}</label>${ed?'<input readonly value="Cuatrimestral">':'<select id="ft"><option value="">Elegí un tipo</option><option>Anual</option><option>Cuatrimestral</option></select>'}</div></div>
<div><label>Descripción</label><input id="fd" value="${ed?t.d:''}" placeholder="Ej.: Primer cuatrimestre"><div class="err" id="ed" hidden>La descripción es obligatoria</div></div>
<div class="grid g2"><div><label>Inicio de cursada</label><input id="fs" type="date" value="${sv}"></div><div><label>Fin de cursada</label><input id="fe" type="date" value="${ev}"><div class="err" id="ee" hidden>El fin no puede ser anterior al inicio</div></div></div>
<div class="grid g2"><div><label>Inicio de inscripción (opcional)</label><input id="fi" type="date" value="${ed?'2026-07-20':''}"></div><div><label>Fin de inscripción (opcional)</label><input id="fx" type="date" value="${ed?'2026-08-14':''}"><div class="err" id="ex" hidden>La ventana de inscripción no es válida</div></div></div>
<div style="display:flex;justify-content:space-between;gap:8px;flex-wrap:wrap"><button class="btn o" onclick="show('vList')">Cancelar</button><button class="btn g" onclick="sub(${ed})">${ed?'Revisar cambios':'Crear período'}</button></div>`}
function fmt(x){return x?x.split('-').reverse().join('/'):'—'}
function diff(t){const H={fd:[t.d,'Descripción',x=>x],fs:['2026-08-03','Inicio de cursada',fmt],fe:['2026-11-28','Fin de cursada',fmt],fi:['2026-07-20','Inicio de inscripción',fmt],fx:['2026-08-14','Fin de inscripción',fmt]};
const r=Object.entries(H).filter(([k,[o]])=>$('#'+k).value!==o).map(([k,[o,l,f]])=>{let df='';if(k!=='fd'&&o&&$('#'+k).value){df=Math.round((new Date($('#'+k).value)-new Date(o))/864e5);df=(df>0?'+':'')+df+' días'}return `<tr><td>${l}</td><td>${f(o)}</td><td>${f($('#'+k).value)}</td><td>${df}</td></tr>`}).join('');
return r?`<table class="diff"><thead><tr><th></th><th>Hoy</th><th>Nuevo</th><th>Diferencia</th></tr></thead><tbody>${r}</tbody></table>`:'<div class="empty"><b>No cambiaste nada</b>Volvé y modificá algún dato.</div>'}
function sub(ed){let ok=true;const v=i=>$('#'+i).value;const d=ed||v('fd').trim();
$('#ed').hidden=!!d;if(!d)ok=false;
const bad=v('fs')&&v('fe')&&v('fe')<v('fs');$('#ee').hidden=!bad;if(bad)ok=false;
const bx=v('fi')&&v('fx')&&v('fx')<v('fi');$('#ex').hidden=!bx;if(bx)ok=false;
if(!ok)return;if(ed){step=2;fb(true)}else{show('vList');toast('Período creado (queda Activo)')}}
function load(){$('#tb').innerHTML='<div style="display:flex;flex-direction:column;gap:8px;padding:12px"><div class="skel"></div><div class="skel"></div><div class="skel"></div></div>';setTimeout(draw,1500)}
draw();

</script></body></html>
```
