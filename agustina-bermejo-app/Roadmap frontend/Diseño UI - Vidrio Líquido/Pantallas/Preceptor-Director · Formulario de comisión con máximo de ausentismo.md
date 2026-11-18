---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor / Director
rol: Preceptor
archivo original: Preceptor-Director · Formulario de comisión con máximo de ausentismo.html
artifact: https://claude.ai/artifact/DSPfqdsMXUFB9Yu5dEAwPv
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (Gabriel, 4-nov-2026)
---

# Preceptor-Director · Formulario de comisión con máximo de ausentismo

Agrega 'Máximo de ausentismo (%)' al formulario real de comisión (PreceptorNuevoCiclo, paso 3). API: maxAbsencePercent 0-100 (#469). Vacío en backend = sin límite (no hay herencia de instituto; null = no calculable, nunca libre). En UpdateSection null = no cambiar: una vez definido no se puede volver a vacío.

## Componentes a usar
- GlassCard, Input, label de campo en mayúsculas, select nativo, Tabs segmented (días), Button gradient/outline: existentes.
- RadioGroup (ui/radio-group.jsx) existente; Tooltip/popover existente. Sin componentes nuevos.

## Revisión ux-advisor
- Incorporado: radio 'Sin límite' / 'Con límite' en vez de input vacío ambiguo; bloque 'Régimen de asistencia' bajo Aula; helper dinámico con ejemplo (40 clases); aviso de irreversibilidad desde el alta; 0 % y 100 % con advertencia; pill redundante eliminado.
- Descartado: reusar patrón heredar/override del instituto (no existe valor institucional en backend). Se mantiene un tooltip tipo popover (pedido explícito) con contenido distinto al helper (justificadas no cuentan).
- Pendiente de decisión: bloquear 0 % (hoy solo advierte; backend lo acepta).

## Código fuente
```html
<title>Formulario de comisión</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700&display=swap">
<style>
:root{
--bg1:oklch(88% 0.02 240);--bg2:oklch(83% 0.035 255);--bg3:oklch(85% 0.035 200);
--surface:oklch(96% 0.006 240 / 0.7);--border:oklch(80% 0.02 240 / 0.65);
--ink:oklch(22% 0.035 260);--ink-soft:oklch(40% 0.03 260);--ink-faint:oklch(55% 0.025 260);
--accent:oklch(46% 0.16 225);--accent-2:oklch(48% 0.15 292);--accent-soft:oklch(87% 0.05 225);
--success:oklch(58% 0.13 155);--success-bg:oklch(88% 0.06 155);--warning:oklch(66% 0.15 78);--warning-bg:oklch(89% 0.07 78);--warning-ink:oklch(40% 0.1 78);--success-ink:oklch(36% 0.09 155);
--danger:oklch(56% 0.17 25);--danger-bg:oklch(88% 0.07 25);--neutral-bg:oklch(87% 0.014 260);--neutral-ink:oklch(40% 0.01 260);
--dialog-bg:oklch(97% 0.004 245);--field:oklch(98% 0.004 240 / 0.6);--on-accent:oklch(99% 0 0);
--font-h:'Sora',system-ui,sans-serif;--font-b:'Manrope',system-ui,sans-serif;--ease:cubic-bezier(0.22,1,0.36,1)}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){--bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);--surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);--ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);--accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);--success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);--warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);--neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--dialog-bg:oklch(24% 0.022 260);--field:oklch(22% 0.02 260 / 0.6);--on-accent:oklch(15% 0.02 260);color-scheme:dark}}
:root[data-theme='dark']{--bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);--surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);--ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);--accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);--success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);--warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);--neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--dialog-bg:oklch(24% 0.022 260);--field:oklch(22% 0.02 260 / 0.6);--on-accent:oklch(15% 0.02 260);color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;font-family:var(--font-b);font-size:14px;color:var(--ink);background:var(--bg1);min-height:100vh;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));padding-block:16px;background-image:radial-gradient(900px 500px at 10% 0%,var(--bg2),transparent 70%),radial-gradient(800px 500px at 100% 100%,var(--bg3),transparent 70%);background-attachment:fixed}
h1,h2,h3{font-family:var(--font-h);margin:0;text-wrap:balance}
button,input,select{font:inherit;color:inherit}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.shell{display:grid;grid-template-columns:232px minmax(0,1fr);gap:20px;max-width:1440px;margin:0 auto}
.glass{background:var(--surface);backdrop-filter:blur(22px) saturate(160%);-webkit-backdrop-filter:blur(22px) saturate(160%);border:1px solid var(--border);border-radius:22px;box-shadow:0 1px 2px oklch(30% 0.03 260 / .05),0 12px 32px -12px oklch(30% 0.05 260 / .22)}
.side{position:sticky;top:16px;align-self:start;padding:18px 12px;display:flex;flex-direction:column;gap:4px;height:calc(100vh - 32px);max-height:760px}
.logo{display:flex;align-items:center;gap:10px;padding:4px 10px 16px;font-family:var(--font-h);font-weight:700}
.logo i{width:30px;height:30px;border-radius:10px;background:linear-gradient(135deg,var(--accent),var(--accent-2));display:block}
.nav{display:block;padding:9px 12px;border-radius:12px;color:var(--ink-soft);text-decoration:none;font-weight:600;font-size:13.5px;transition:transform .35s var(--ease),background .35s var(--ease)}
.nav:hover{transform:translateX(3px);background:var(--accent-soft)}
.nav.on{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:var(--on-accent)}
.nav.out{margin-top:auto}
.topbar{display:none;align-items:center;justify-content:space-between;margin:0 auto 12px;max-width:1440px;padding:10px 12px}
.iconbtn{border:1px solid var(--border);background:var(--field);border-radius:12px;min-width:40px;height:40px;padding:0 12px;cursor:pointer;font-weight:600}
.drawer-bg{display:none}
@media (max-width:860px){.shell{grid-template-columns:minmax(0,1fr)}.topbar{display:flex}.side{display:none;position:fixed;z-index:30;left:0;top:0;bottom:0;width:260px;height:auto;max-height:none;border-radius:0 22px 22px 0;padding-top:max(18px,env(safe-area-inset-top,0px))}
.side.open{display:flex}.drawer-bg.open{display:block;position:fixed;inset:0;z-index:20;background:oklch(10% 0.02 260 / .5)}}
main{min-width:0;display:flex;flex-direction:column;gap:16px}
.back{display:inline-flex;gap:6px;align-items:center;color:var(--accent);font-weight:600;font-size:13px;text-decoration:none;transition:gap .3s var(--ease)}
.back:hover{gap:10px}
.head{display:flex;justify-content:space-between;align-items:flex-end;gap:12px;flex-wrap:wrap}
.head h1{font-size:24px;letter-spacing:-.01em}
.sub{color:var(--ink-soft);margin:4px 0 0;font-size:13px}
.seg{display:inline-flex;background:var(--neutral-bg);border-radius:14px;padding:4px;gap:2px;position:relative}
.seg button{border:0;background:none;padding:7px 14px;border-radius:10px;font-weight:600;font-size:13px;color:var(--ink-soft);cursor:pointer;position:relative;z-index:1;transition:color .3s}
.seg button[aria-pressed='true']{color:var(--on-accent);background:linear-gradient(135deg,var(--accent),var(--accent-2))}
.lbl{display:block;font-size:11px;font-weight:600;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint);margin-bottom:5px}
.inp,.sel{width:100%;border:1px solid var(--border);background:var(--field);border-radius:12px;padding:10px 13px;font-size:13.5px;transition:border-color .25s}
.inp:hover,.sel:hover{border-color:var(--accent)}
.inp[aria-invalid='true']{border-color:var(--danger)}
.btn{border:1px solid transparent;border-radius:12px;padding:10px 18px;font-weight:600;font-size:13.5px;cursor:pointer;transition:transform .3s var(--ease),box-shadow .3s}
.btn:hover{transform:translateY(-2px)}
.btn.grad{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:var(--on-accent);box-shadow:0 8px 20px -8px var(--accent)}
.btn.out{background:var(--field);border-color:var(--border)}
.btn.dest{background:var(--danger-bg);color:var(--danger)}
.btn:disabled{opacity:.5;cursor:not-allowed;transform:none}
.pill{display:inline-flex;align-items:center;gap:6px;padding:3px 10px;border-radius:99px;font-size:12px;font-weight:600}
.pill.ok{background:var(--success-bg);color:var(--success-ink)}.pill.warn{background:var(--warning-bg);color:var(--warning-ink)}.pill.bad{background:var(--danger-bg);color:var(--danger)}.pill.neu{background:var(--neutral-bg);color:var(--neutral-ink)}
.toast{position:fixed;left:50%;transform:translateX(-50%);bottom:max(20px,env(safe-area-inset-bottom,0px));background:var(--dialog-bg);border:1px solid var(--border);border-radius:14px;padding:12px 18px;box-shadow:0 12px 32px -8px oklch(10% 0.03 260 / .4);z-index:50;font-weight:600;animation:pop .35s var(--ease)}
@keyframes pop{from{opacity:0;transform:translate(-50%,8px) scale(.96)}}
.theme{position:fixed;right:max(16px,env(safe-area-inset-right,0px));bottom:max(16px,env(safe-area-inset-bottom,0px));z-index:40}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
.ro{background:var(--neutral-bg);color:var(--ink-soft)}
.grid2{display:grid;grid-template-columns:1fr 1fr;gap:12px}
@media (max-width:520px){.grid2{grid-template-columns:1fr}}
.note{border-radius:12px;padding:10px 12px;font-size:12.5px;display:flex;gap:8px;align-items:flex-start}
.note.info{background:var(--accent-soft);color:var(--ink)}.note.warn{background:var(--warning-bg);color:var(--warning-ink)}.note.bad{background:var(--danger-bg);color:var(--danger)}.note.ok{background:var(--success-bg);color:var(--success-ink)}
</style>
<div class="drawer-bg" id="dbg"></div>
<div class="glass topbar"><button class="iconbtn" id="burger" aria-label="Abrir menú">☰</button><b style="font-family:var(--font-h)">Instituto</b><span></span></div>
<div class="shell">
<aside class="glass side" id="side">
<div class="logo"><i></i>Instituto</div>
<a class="nav" href="#">Inicio</a><a class="nav" href="#">Alumnos</a><a class="nav on" href="#">Oferta académica</a><a class="nav" href="#">Mesas de examen</a><a class="nav" href="#">Solicitudes de asistencia</a><a class="nav" href="#">Períodos</a>
<a class="nav out" href="#">Cerrar sesión</a>
</aside>
<main>
<a class="back" href="#">← Volver a Nuevo ciclo · Tecnicatura en Gestión Ambiental</a>
<div class="head">
<div><h1 id="title">Nueva comisión</h1><p class="sub">Matemática I · Ciclo 2026 · 1.er cuatrimestre</p></div>
<div class="seg" role="group" aria-label="Estado del mockup (solo para revisión)"><button aria-pressed="false" data-m="new">Alta</button><button aria-pressed="true" data-m="newlim">Alta con límite</button><button aria-pressed="false" data-m="edit">Edición</button></div>
</div>
<form class="glass" id="f" style="padding:22px;display:flex;flex-direction:column;gap:16px;max-width:760px" novalidate>
<div class="grid2">
<div><label class="lbl" for="name">Nombre / turno</label><input class="inp" id="name" value="Turno mañana"></div>
<div><label class="lbl" for="cap">Cupo</label><input class="inp" id="cap" type="number" min="1" value="30"></div>
</div>
<div><label class="lbl" for="doc">Docente titular</label><select class="sel" id="doc"><option>Valentina Suárez</option><option>Martín Ibarra</option></select></div>
<div><span class="lbl">Día</span><div class="seg" id="days" style="flex-wrap:wrap"><button aria-pressed="false">Lun</button><button aria-pressed="true">Mar</button><button aria-pressed="false">Mié</button><button aria-pressed="false">Jue</button><button aria-pressed="false">Vie</button></div></div>
<div class="grid2"><div><label class="lbl" for="t1">Horario inicio</label><input class="inp" id="t1" type="time" value="08:00"></div><div><label class="lbl" for="t2">Horario fin</label><input class="inp" id="t2" type="time" value="10:00"></div></div>
<div><label class="lbl" for="room">Aula</label><select class="sel" id="room"><option>Aula 3 (35 lugares)</option><option>Aula 5 (24 lugares)</option></select></div>

<fieldset style="border:1px solid var(--border);border-radius:16px;padding:14px 16px;margin:0;display:flex;flex-direction:column;gap:12px;min-width:0" id="reg">
<legend style="padding:0 8px;font-size:11px;font-weight:600;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint)">Régimen de asistencia</legend>
<div style="display:flex;align-items:center;gap:8px"><b style="font-size:13.5px">Máximo de ausentismo</b>
<span style="position:relative"><button type="button" class="iconbtn" id="tipbtn" aria-label="Qué significa" aria-expanded="false" aria-controls="tip" style="min-width:26px;height:26px;padding:0;border-radius:99px;font-size:12px">i</button>
<span id="tip" hidden role="tooltip" style="position:absolute;z-index:5;left:0;top:32px;width:min(280px,70vw);background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:10px 12px;font-size:12.5px;box-shadow:0 12px 28px -8px oklch(10% 0.03 260 / .4)">Se calcula sobre las clases ya dictadas. Las ausencias justificadas no cuentan. Al superar el máximo, el alumno figura como libre en esta comisión.</span></span></div>
<label style="display:flex;gap:10px;align-items:flex-start;cursor:pointer"><input type="radio" name="reg" id="r-none" value="none" checked style="margin-top:3px"><span><b style="font-size:13.5px">Sin límite</b><br><span style="color:var(--ink-soft);font-size:12.5px">Nadie queda libre por inasistencias.</span></span></label>
<label style="display:flex;gap:10px;align-items:flex-start;cursor:pointer"><input type="radio" name="reg" id="r-lim" value="lim" style="margin-top:3px"><span><b style="font-size:13.5px">Con límite de ausentismo</b></span></label>
<div id="limbox" style="padding-left:26px;display:flex;flex-direction:column;gap:8px" hidden>
<div style="display:flex;align-items:center;gap:8px"><div style="position:relative;width:140px"><input class="inp" id="pct" type="number" min="0" max="100" step="1" inputmode="numeric" placeholder="25" aria-describedby="help" style="padding-right:34px"><span style="position:absolute;right:12px;top:50%;transform:translateY(-50%);color:var(--ink-faint)">%</span></div></div>
<div class="note info" id="help" aria-live="polite"></div>
</div>
<div class="note warn" id="lockmsg" hidden>Una vez guardado, el límite se puede cambiar pero no quitar. Para volver a "Sin límite" hay que crear una comisión nueva.</div>
</fieldset>

<div style="display:flex;justify-content:flex-end;gap:8px;flex-wrap:wrap"><button type="button" class="btn out">Cancelar</button><button type="submit" class="btn grad" id="save">Agregar comisión</button></div>
</form>
</main></div>
<div class="theme"><button class="iconbtn glass" id="th" aria-label="Cambiar tema">◐ Tema</button></div>
<div id="toast" class="toast" hidden></div>
<script>
const $=s=>document.querySelector(s);
const root=document.documentElement;
$('#th').onclick=()=>{const d=root.dataset.theme==='dark'||(!root.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);root.dataset.theme=d?'light':'dark'};
const side=$('#side'),dbg=$('#dbg');
function drawer(o){side.classList.toggle('open',o);dbg.classList.toggle('open',o)}
$('#burger').onclick=()=>drawer(true);dbg.onclick=()=>drawer(false);
$('#tipbtn').onclick=e=>{const t=$('#tip');t.hidden=!t.hidden;e.currentTarget.setAttribute('aria-expanded',!t.hidden)};
const closeTip=()=>{$('#tip').hidden=true;$('#tipbtn').setAttribute('aria-expanded','false')};addEventListener('keydown',e=>{if(e.key==='Escape')closeTip()});addEventListener('click',e=>{if(!e.target.closest('#tipbtn,#tip'))closeTip()});
document.querySelectorAll('#days button').forEach(b=>b.onclick=()=>{document.querySelectorAll('#days button').forEach(x=>x.setAttribute('aria-pressed','false'));b.setAttribute('aria-pressed','true')});
let mode='new',saved=null;
const lim=$('#r-lim'),none=$('#r-none'),box=$('#limbox'),pct=$('#pct'),help=$('#help'),save=$('#save');
function validate(){
 const isLim=lim.checked;box.hidden=!isLim;$('#lockmsg').hidden=!isLim;
 if(!isLim){pct.removeAttribute('aria-invalid');save.disabled=false;return}
 const raw=pct.value.trim();const v=Number(raw);
 let cls='info',msg='',p='Sin definir',pc='neu',ok=true;
 if(raw===''){msg='Ingresá un porcentaje entre 0 y 100.';cls='bad';ok=false}
 else if(!Number.isFinite(v)||v<0||v>100){msg='Ingresá un valor entre 0 y 100.';cls='bad';p='Valor inválido';pc='bad';ok=false;pct.setAttribute('aria-invalid','true')}
 else{
  pct.removeAttribute('aria-invalid');
  if(v===0){cls='warn';msg='Con 0 %, cualquier ausencia injustificada deja libre al alumno.';p='Muy estricto';pc='warn'}
  else if(v===100){cls='warn';msg='Con 100 % nunca se marca libre a nadie. Si es lo que querés, elegí "Sin límite".';p='Equivale a sin límite';pc='warn'}
  else{const n=Math.floor(40*v/100)+1;cls='ok';msg='Queda libre con más de '+v+' % de ausencias. Ejemplo: en 40 clases dictadas, desde la ausencia número '+n+'.';p=v+' % de ausentismo';pc='ok'}
 }
 
 help.className='note '+cls;help.textContent=msg;save.disabled=!ok;
}
document.querySelectorAll('input[name=reg]').forEach(r=>r.onchange=validate);pct.oninput=validate;
function setMode(m){mode=m;document.querySelectorAll('[data-m]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.m===m));
 $('#title').textContent=m!=='edit'?'Nueva comisión':'Editar comisión';save.textContent=m!=='edit'?'Agregar comisión':'Guardar cambios';
 if(m==='edit'){lim.checked=true;pct.value=25;none.disabled=true;none.closest('label').style.opacity=.55}
 else{none.disabled=false;if(m==='newlim'){lim.checked=true;pct.value=25}else{none.checked=true;pct.value=''}none.closest('label').style.opacity=1}
 validate()}
document.querySelectorAll('[data-m]').forEach(b=>b.onclick=()=>setMode(b.dataset.m));
$('#f').onsubmit=e=>{e.preventDefault();if(save.disabled)return;const t=$('#toast');t.textContent=mode!=='edit'?'Comisión agregada':'Cambios guardados';t.hidden=false;setTimeout(()=>t.hidden=true,2400)};
setMode('newlim');
</script>

```
