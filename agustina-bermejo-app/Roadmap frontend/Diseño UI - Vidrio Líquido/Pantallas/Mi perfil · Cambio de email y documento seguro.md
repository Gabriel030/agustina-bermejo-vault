---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Mi perfil
rol: —
archivo original: Mi perfil · Cambio de email y documento seguro.html
artifact: https://claude.ai/artifact/KLi37kk9JA6NvYCeAwRq8o
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (Gabriel, 4-nov-2026)
---

# Mi perfil · Cambio de email y documento seguro

Fiel al backend de #493: email nuevo queda pendiente hasta confirmar por enlace (/verificar-email?token, vence 48 h); contraseña actual obligatoria al cambiar email o documento (INVALID_CURRENT_PASSWORD); staff que cambia email ajeno genera pendiente y el reseteo de contraseña se bloquea 24 h (conflicto 409). Decisión de Gabriel (4-nov): sin endpoints nuevos. 'Reenviar enlace' = volver a guardar el email con la contraseña actual (reemplaza el token). El aviso de pendiente es estado local posterior al guardado (no sobrevive a recargar). En el legajo no se consulta el pendiente: tras guardar se muestra el aviso, y el bloqueo de reseteo (24 h) aparece cuando el backend responde 409.

## Componentes a usar
- GlassCard, Input, Button, StatusPill, Tabs segmented, tabla Hoy/Nuevo (patrón AmountDiffTable / ReminderConfirmStep), página pública como VerificacionEmail.jsx (se extiende con estados vencido / ya usado / verificando).
- Sin componentes nuevos. Los conmutadores de escenario del mockup no se implementan.

## Revisión ux-advisor
- Incorporado: paso Hoy/Nuevo con contraseña; error inline role=alert; aviso posterior al guardado con vencimiento absoluto; estados de la página de confirmación (confirmado, vencido, ya usado, verificando); legajo con mismo paso Hoy/Nuevo y estado warning.
- Simplificación 4-nov: se quitó 'Descartar el cambio', el campo deshabilitado y el estado pendiente persistente; no se vuelvió a pasar por ux-advisor porque solo se eliminaron elementos ya revisados.

## Código fuente
```html
<title>Cambio seguro de email</title>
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
<a class="nav" href="#">Inicio</a><a class="nav" href="#">Alumnos</a><a class="nav" href="#">Personal</a><a class="nav" href="#">Aprobaciones</a><a class="nav" href="#">Gestión académica</a>
<a class="nav out" href="#">Cerrar sesión</a>
</aside>
<main>
<div class="seg" id="scen" role="group" aria-label="Pantalla del mockup (solo para revisión)" style="align-self:flex-start;flex-wrap:wrap"><button aria-pressed="true" data-s="perfil">Mi perfil</button><button aria-pressed="false" data-s="confirm">Confirmar nuevo email</button><button aria-pressed="false" data-s="staff">Legajo (personal)</button></div>

<section id="s-perfil" style="display:flex;flex-direction:column;gap:16px;max-width:760px">
<div class="head"><div><h1>Mi perfil</h1><p class="sub">Para cambiar tu email o tu documento te pedimos la contraseña actual.</p></div></div>
<div class="note warn" id="pending" hidden style="flex-direction:column;gap:8px">
 <div><b>Te enviamos un enlace a <span id="pmail">nuevo@correo.com</span>;</b> hasta confirmarlo seguís usando el actual. Vence en 48 h (jue 6/11 a las 14:30). Si guardás otro email, reemplaza este pedido.</div>
 <div style="display:flex;gap:8px;flex-wrap:wrap"><button class="btn out" id="resend" type="button" style="padding:7px 14px">Reenviar enlace</button></div>
 <div id="resendbox" hidden style="display:none;gap:8px;flex-wrap:wrap;align-items:flex-end"><div style="flex:1;min-width:200px"><label class="lbl" for="rpw">Contraseña actual</label><input class="inp" id="rpw" type="password" autocomplete="current-password"></div><button class="btn grad" id="resendok" type="button">Reenviar</button></div>
</div>
<form class="glass" id="pf" style="padding:22px;display:flex;flex-direction:column;gap:16px" novalidate>
<div class="grid2"><div><label class="lbl" for="n1">Nombre</label><input class="inp ro" id="n1" value="Valentina" disabled></div><div><label class="lbl" for="n2">Apellido</label><input class="inp ro" id="n2" value="Suárez" disabled></div></div>
<div><label class="lbl" for="dn">Documento (DNI)</label><input class="inp" id="dn" value="30123456" inputmode="numeric"></div>
<div><label class="lbl" for="em">Email</label><div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap"><input class="inp" id="em" type="email" value="valentina.suarez@correo.com" style="flex:1;min-width:220px"><span class="pill warn" id="empill" hidden>Pendiente: <span id="empm"></span></span></div></div>
<div><label class="lbl" for="ph">Teléfono</label><input class="inp" id="ph" value="+54 11 5555-1234"></div>
<div class="grid2"><div><label class="lbl" for="st">Calle</label><input class="inp" id="st" value="Av. Rivadavia"></div><div><label class="lbl" for="nu">Número</label><input class="inp" id="nu" value="4520"></div></div>
<div id="confirm" hidden style="border:1px solid var(--border);border-radius:16px;padding:16px;display:none;flex-direction:column;gap:12px;background:var(--field)">
 <h3 style="font-size:15px">Confirmá los cambios sensibles</h3>
 <div style="overflow-x:auto"><table style="width:100%;border-collapse:collapse;font-size:13px;min-width:360px" id="diff"></table></div>
 <div><label class="lbl" for="cpw">Contraseña actual</label><input class="inp" id="cpw" type="password" autocomplete="current-password" aria-describedby="cpwerr"><p id="cpwerr" role="alert" hidden style="color:var(--danger);font-size:12.5px;margin:5px 0 0">La contraseña actual no es correcta</p></div>
 <p class="sub" id="cnote"></p>
 <div style="display:flex;gap:8px;justify-content:flex-end;flex-wrap:wrap"><button type="button" class="btn out" id="cback">Volver a editar</button><button type="button" class="btn grad" id="cok">Confirmar cambios</button></div>
</div>
<div id="savebar" style="display:flex;justify-content:flex-end"><button class="btn grad" type="submit" id="psave">Guardar cambios</button></div>
</form>
<p class="sub">Para probar: cambiá el email o el documento y guardá. La contraseña de prueba es cualquiera distinta de "mal".</p>
</section>

<section id="s-confirm" hidden style="display:none;justify-content:center;padding:24px 0">
<div style="width:min(400px,100%);display:flex;flex-direction:column;gap:14px;align-items:stretch">
<div class="seg" id="cstate" style="align-self:center;flex-wrap:wrap;justify-content:center"><button aria-pressed="true" data-c="ok">Confirmado</button><button aria-pressed="false" data-c="exp">Enlace vencido</button><button aria-pressed="false" data-c="used">Enlace ya usado</button><button aria-pressed="false" data-c="load">Verificando</button></div>
<div class="glass" style="padding:32px 24px;text-align:center;display:flex;flex-direction:column;align-items:center;gap:14px" id="cardc" aria-live="polite"></div></div>
</section>

<section id="s-staff" hidden style="display:none;flex-direction:column;gap:16px;max-width:760px">
<a class="back" href="#">← Volver a Personal</a>
<div class="head"><div><h1>Legajo · Martín Ibarra</h1><p class="sub">Docente · Activo</p></div><span class="pill warn" id="spill" hidden>Cambio de email enviado a confirmar</span></div>
<div class="glass" style="padding:22px;display:flex;flex-direction:column;gap:14px">
<div><label class="lbl" for="se">Email</label><div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap"><input class="inp" id="se" value="martin.ibarra@correo.com" style="flex:1;min-width:220px"><button class="btn out" id="ssave" type="button">Guardar email</button></div></div>
<div id="sconf" style="display:none;border:1px solid var(--border);border-radius:14px;padding:14px;flex-direction:column;gap:10px;background:var(--field)"><table style="width:100%;font-size:13px;border-collapse:collapse"><tr style="text-align:left;color:var(--ink-faint);font-size:11px;text-transform:uppercase"><th style="padding:6px 8px">Dato</th><th>Hoy</th><th>Nuevo</th></tr><tr style="border-top:1px solid var(--border)"><td style="padding:8px"><b>Email</b></td><td>martin.ibarra@correo.com</td><td style="color:var(--accent);font-weight:600">m.ibarra@nuevomail.com</td></tr></table><p class="sub" style="margin:0">Martín recibe un enlace a la casilla nueva y sigue ingresando con la actual hasta confirmarlo. Su reseteo de contraseña queda bloqueado 24 h.</p><div style="display:flex;gap:8px;justify-content:flex-end;flex-wrap:wrap"><button class="btn out" id="scancel" type="button">Cancelar</button><button class="btn grad" id="sok" type="button">Confirmar y enviar enlace</button></div></div>
<div class="note warn" id="snote" hidden>Enviamos un enlace de confirmación a <b>m.ibarra@nuevomail.com</b>. Hasta que Martín lo confirme, sigue usando el email actual. Vence en 48 h.</div>
</div>
<div class="glass" style="padding:18px 22px;display:flex;flex-direction:column;gap:10px">
<h3 style="font-size:15px">Acceso</h3>
<div style="display:flex;gap:12px;align-items:center;flex-wrap:wrap"><button class="btn out" id="sreset" type="button">Resetear contraseña</button></div>
<div class="note bad" id="sblock" role="alert" hidden>No se puede resetear la contraseña: hay un cambio de email pendiente o reciente. Probá de nuevo pasadas 24 horas.</div>
</div></section>
</main></div>
<div class="theme"><button class="iconbtn glass" id="th" aria-label="Cambiar tema">◐ Tema</button></div>
<div id="toast" class="toast" hidden></div>
<script>
const $=s=>document.querySelector(s),$$=s=>document.querySelectorAll(s);
const root=document.documentElement;
$('#th').onclick=()=>{const d=root.dataset.theme==='dark'||(!root.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);root.dataset.theme=d?'light':'dark'};
const side=$('#side'),dbg=$('#dbg');
function drawer(o){side.classList.toggle('open',o);dbg.classList.toggle('open',o)}
$('#burger').onclick=()=>drawer(true);dbg.onclick=()=>drawer(false);
function toast(t){const e=$('#toast');e.textContent=t;e.hidden=false;setTimeout(()=>e.hidden=true,2600)}
function show(id,d){const e=$('#s-'+id);e.hidden=false;e.style.display=d}
$$('[data-s]').forEach(b=>b.onclick=()=>{$$('[data-s],[data-x]').forEach(x=>x.setAttribute('aria-pressed',x===b));
 ['perfil','confirm','staff'].forEach(i=>{$('#s-'+i).hidden=true;$('#s-'+i).style.display='none'});
 show(b.dataset.s,b.dataset.s==='confirm'?'flex':'flex')});
const orig={dn:'30123456',em:'valentina.suarez@correo.com'};let pend=null;
const em=$('#em'),dn=$('#dn');
function setPending(mail){pend=mail;$('#pending').hidden=!mail;$('#empill').hidden=!mail;if(mail){$('#pmail').textContent=mail;$('#empm').textContent=mail;em.value=orig.em}}
$('#pf').onsubmit=e=>{e.preventDefault();
 const ch=[];if(dn.value!==orig.dn)ch.push(['Documento (DNI)',orig.dn,dn.value]);if(em.value!==orig.em)ch.push(['Email',orig.em,em.value]);
 if(!ch.length){toast('No hay cambios para guardar');return}
 $('#diff').innerHTML='<tr style="text-align:left;color:var(--ink-faint);font-size:11px;text-transform:uppercase;letter-spacing:.06em"><th style="padding:6px 8px">Dato</th><th>Hoy</th><th>Nuevo</th></tr>'+ch.map(r=>'<tr style="border-top:1px solid var(--border)"><td style="padding:8px"><b>'+r[0]+'</b></td><td>'+r[1]+'</td><td style="color:var(--accent);font-weight:600">'+r[2]+'</td></tr>').join('');
 $('#cnote').textContent=ch.some(r=>r[0]==='Email')?'El email nuevo no rige hasta que lo confirmes con el enlace que te enviamos. Mientras tanto seguís ingresando con el actual.':'El documento se actualiza en el momento.';
 $('#cpwerr').hidden=true;$('#cpw').removeAttribute('aria-invalid');$('#cpw').value='';
 $('#confirm').hidden=false;$('#confirm').style.display='flex';$('#savebar').style.display='none';$('#cpw').focus()};
$('#cback').onclick=()=>{$('#confirm').hidden=true;$('#confirm').style.display='none';$('#savebar').style.display='flex'};
$('#cok').onclick=()=>{const p=$('#cpw').value;if(!p||p==='mal'){$('#cpwerr').hidden=false;$('#cpw').setAttribute('aria-invalid','true');return}
 const mailChanged=em.value!==orig.em;const newmail=em.value;orig.dn=dn.value;
 if(mailChanged)setPending(newmail);$('#cback').click();toast(mailChanged?'Te enviamos un enlace a '+newmail:'Documento actualizado')};
$('#resend').onclick=()=>{const b=$('#resendbox');b.hidden=false;b.style.display='flex';$('#rpw').focus()};
$('#resendok').onclick=()=>{if(!$('#rpw').value)return;$('#resendbox').style.display='none';toast('Enlace reenviado a '+pend)};
const C={ok:['ok','Email confirmado','Desde ahora ingresás con <b>nuevo@correo.com</b>.','<a class="btn grad" style="text-decoration:none;display:inline-block" href="#">Ir a ingresar</a>'],
exp:['bad','El enlace venció','Los enlaces duran 48 horas. Entrá a Mi perfil y pedí un enlace nuevo.','<a class="btn out" style="text-decoration:none;display:inline-block" href="#">Ir a Mi perfil</a>'],
used:['neu','Este enlace ya se usó','Tu email ya está confirmado. No hace falta hacer nada más.','<a class="btn out" style="text-decoration:none;display:inline-block" href="#">Ir a ingresar</a>']};
function cstate(k){$$('[data-c]').forEach(x=>x.setAttribute('aria-pressed',x.dataset.c===k));const c=$('#cardc');
 if(k==='load'){c.innerHTML='<div style="width:56px;height:56px;border-radius:99px;border:4px solid var(--border);border-top-color:var(--accent);animation:sp 1s linear infinite"></div><p style="margin:0;color:var(--ink-soft)">Confirmando tu email…</p>';return}
 const d=C[k],ic={ok:'✓',bad:'✕',neu:'i'}[d[0]];
 c.innerHTML='<div style="width:64px;height:64px;border-radius:99px;display:grid;place-items:center;font-size:30px;font-weight:700" class="pill '+d[0]+'">'+ic+'</div><h2 style="font-size:20px">'+d[1]+'</h2><p style="margin:0;color:var(--ink-soft);font-size:13.5px">'+d[2]+'</p>'+d[3]}
$$('[data-c]').forEach(b=>b.onclick=()=>cstate(b.dataset.c));cstate('ok');
let sent=false;function staffPending(on){sent=on;$('#spill').hidden=!on;$('#snote').hidden=!on}
$('#sreset').onclick=()=>{if(sent)$('#sblock').hidden=false;else toast('Contraseña reseteada')};
$('#ssave').onclick=()=>{$('#sconf').style.display='flex'};$('#scancel').onclick=()=>{$('#sconf').style.display='none'};$('#sok').onclick=()=>{$('#sconf').style.display='none';staffPending(true);toast('Enviamos el enlace de confirmación')};
</script>
<style>@keyframes sp{to{transform:rotate(360deg)}}</style>

```
