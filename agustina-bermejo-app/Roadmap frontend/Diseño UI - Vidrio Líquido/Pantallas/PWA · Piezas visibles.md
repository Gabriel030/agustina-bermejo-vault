---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: PWA (ícono, offline, versión, instalación, push)
rol: —
archivo original: PWAPiezasVisibles.html
artifact: https://claude.ai/artifact/Niz2rBP5D819F6mZ8xam33
diseño: Dirección B (plana, tokens de 26-A)
estado: mockup aprobado (6-nov-2026, Gabriel)
---

# PWA · Piezas visibles

Resuelve los mockups pedidos por la spec 25-B (PKG-04, PKG-07 y el ícono de PKG-03). Decisiones X1 (offline: notificaciones, horarios y avisos) y X3 (push al final, cuerpo genérico).

## Componentes a usar
- Existentes: `EmptyState` (con WifiOff + Reintentar), `Switch`, `StatusPill`, `Button`, `Popover`/`InfoTip`, `toast` (sonner).
- Componente nuevo a crear: slot de barra de sistema bajo `TopHeader` (offline y versión nueva, prioridad offline), `PushDeviceCard`, `InstallPrompt`. Ninguno existente los cubre.
- Matriz: tercera columna Push; bajo 640 px pasa a lista apilada (precedente `mobileLayout="cards"`).
- Un solo botón principal por vista: Instalar, Activar avisos, Actualizar, Guardar.

## Revisión ux-advisor
Previa (incorporado): un único slot sticky para offline y versión; tarjeta en 3 formas (ofrecer, activo, no se puede) más error como mensaje; permiso del navegador solo tras el clic; columna Push deshabilitada con una línea de explicación; aclaración de privacidad una vez; instalar desde la segunda sesión y fija en Mi perfil; ícono en zona segura de 80%.
Pendiente o no incorporado: sello de frescura se muestra solo en Notificaciones; debounce de 3 s y chequeo por fetch del banner, y actualizar en silencio al cambiar de ruta, son de implementación y no se ven en el mockup. Revisión posterior del mockup terminado: no se hizo por presupuesto.

## Revisión ux-advisor: aplicados y descartados
Aplicados (críticos): (a) un solo canal de «versión nueva», la barra `.bar.upd`; se quitó el toast. (b) Offline coherente: la barra y el cuerpo ahora dicen lo mismo; las secciones que se leen sin conexión (próxima clase, avisos, decisión X1, notificaciones) muestran datos guardados con el sello «Hace 3 h», y solo Cuenta corriente muestra «necesita conexión» con Reintentar. (c) Los switches Push ya no mienten: `aria-checked` refleja la elección guardada, `aria-disabled` indica que no se pueden usar y `aria-describedby` apunta al texto «Activá los avisos…; tus elecciones se conservan».
Aplicados (mayores): el «ⓘ» es un botón con `aria-expanded` que muestra un texto visible, y «¿Qué puedo ver?» despliega el detalle en la barra (ya no hay `title` como único medio); un solo botón principal por sección en avisos («Activar avisos» y luego «Guardar cambios») con confirmación «Preferencias guardadas»; los contenedores `role="status"` existen vacíos en el DOM y reciben el contenido después; typo corregido («Si coinciden los dos avisos, gana Sin conexión»).
Parcial / descartado: `background_color` del splash. El mockup ya sigue el tema, pero el manifest admite un solo valor; queda anotado declarar el claro en el manifest y resolver el oscuro con `theme-color` por `prefers-color-scheme`, a verificar en Android. Sección 4 conserva un «Instalar» principal por variante porque solo se muestra una según el dispositivo.
Verificación: sintaxis y flujos clave probados en Chrome headless (offline, popover, switches con push desactivado). No se hizo revisión visual en 1440/390.

## Código fuente
```html
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>PWA Piezas visibles</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap">
<style>
/* Dirección B plana: tokens de 26-A. Layout: secciones numeradas por pieza, cada una con su demo. */
:root{--bg1:oklch(97.3% .003 265);--surface:oklch(100% 0 0);--table-head:oklch(96% .005 258);--border:oklch(92.1% .009 265);--ink:oklch(23.3% .024 274);--ink-soft:oklch(44.8% .034 270);--ink-faint:oklch(51.5% .033 270);--accent:oklch(50.2% .092 226);--accent-soft:oklch(94.8% .018 218);--on-accent:oklch(100% 0 0);--success:oklch(51.8% .11 158);--success-bg:oklch(95.2% .022 160);--success-ink:oklch(40.8% .082 160);--warning:oklch(56.5% .128 65);--warning-bg:oklch(95.8% .038 85);--warning-ink:oklch(45.4% .1 68);--danger:oklch(54.3% .174 30);--danger-bg:oklch(93.9% .025 27);--danger-ink:oklch(49% .16 30);--neutral-bg:oklch(94.2% .007 261);--r-control:.5rem;--r-card:.75rem;--r-seg:.5rem;--r-ind:.375rem;--ring:var(--accent);--f-title:'Sora',system-ui,sans-serif;--f-text:'Manrope',system-ui,sans-serif}
@media (prefers-color-scheme:dark){:root:not([data-theme=light]){--bg1:oklch(19.2% .015 272);--surface:oklch(23.2% .02 272);--table-head:oklch(27% .023 270);--border:oklch(32.6% .026 270);--ink:oklch(94.9% .008 271);--ink-soft:oklch(78.7% .023 272);--ink-faint:oklch(67.1% .029 272);--accent:oklch(76.9% .104 218);--accent-soft:oklch(30% .037 222);--on-accent:oklch(19.2% .015 272);--success:oklch(76.1% .135 157);--success-bg:oklch(28.3% .045 154);--success-ink:var(--success);--warning:oklch(79.4% .134 81);--warning-bg:oklch(29.1% .041 85);--warning-ink:var(--warning);--danger:oklch(74% .126 28);--danger-bg:oklch(27% .046 27);--danger-ink:var(--danger);--neutral-bg:oklch(28.6% .023 271);color-scheme:dark}}
:root[data-theme=dark]{--bg1:oklch(19.2% .015 272);--surface:oklch(23.2% .02 272);--table-head:oklch(27% .023 270);--border:oklch(32.6% .026 270);--ink:oklch(94.9% .008 271);--ink-soft:oklch(78.7% .023 272);--ink-faint:oklch(67.1% .029 272);--accent:oklch(76.9% .104 218);--accent-soft:oklch(30% .037 222);--on-accent:oklch(19.2% .015 272);--success:oklch(76.1% .135 157);--success-bg:oklch(28.3% .045 154);--success-ink:var(--success);--warning:oklch(79.4% .134 81);--warning-bg:oklch(29.1% .041 85);--warning-ink:var(--warning);--danger:oklch(74% .126 28);--danger-bg:oklch(27% .046 27);--danger-ink:var(--danger);--neutral-bg:oklch(28.6% .023 271);color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:var(--bg1);color:var(--ink);font:400 14px/1.5 var(--f-text);padding-block:0 48px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
.wrap{max-width:1100px;margin:0 auto;display:flex;flex-direction:column;gap:28px}
h1,h2,h3{font-family:var(--f-title);margin:0;text-wrap:balance}h1{font-size:22px}h2{font-size:17px}h3{font-size:14px}
p{margin:0}.soft{color:var(--ink-soft)}.faint{color:var(--ink-faint);font-size:12px}
header.top{position:sticky;top:env(safe-area-inset-top,0px);z-index:5;background:var(--bg1);border-bottom:1px solid var(--border);padding-block:12px;display:flex;flex-wrap:wrap;gap:12px;align-items:center;justify-content:space-between}
.card{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);padding:16px;min-width:0}
section{display:flex;flex-direction:column;gap:12px}
.grid{display:grid;gap:12px;grid-template-columns:repeat(auto-fit,minmax(260px,1fr))}
.seg{display:inline-flex;background:var(--neutral-bg);border-radius:var(--r-seg);padding:3px;gap:2px;flex-wrap:wrap}
.seg button{all:unset;cursor:pointer;padding:6px 12px;border-radius:var(--r-ind);font-weight:600;font-size:13px;color:var(--ink-soft)}
.seg button[aria-pressed=true]{background:var(--accent);color:var(--on-accent)}
button:focus-visible,a:focus-visible,input:focus-visible{outline:2px solid var(--ring);outline-offset:2px}
.btn{all:unset;box-sizing:border-box;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px;min-height:44px;padding:0 16px;border-radius:var(--r-control);font-weight:600;border:1px solid var(--border);background:var(--surface);color:var(--ink)}
.btn.primary{background:var(--accent);color:var(--on-accent);border-color:color-mix(in oklch,var(--accent) 78%,black)}
.btn.ghost{border-color:transparent;background:transparent;color:var(--accent)}
.btn.sm{min-height:44px;padding:0 12px;font-size:13px}
.pill{display:inline-flex;align-items:center;gap:4px;border-radius:999px;padding:2px 10px;font-size:12px;font-weight:600}
.pill.ok{background:var(--success-bg);color:var(--success-ink)}.pill.warn{background:var(--warning-bg);color:var(--warning-ink)}.pill.bad{background:var(--danger-bg);color:var(--danger-ink)}.pill.neu{background:var(--neutral-bg);color:var(--ink-soft)}
/* icon lab */
.ic{display:flex;gap:10px;align-items:flex-end;flex-wrap:wrap}.ic figure{margin:0;text-align:center;font-size:11px;color:var(--ink-faint)}
.ic svg{display:block;border:1px solid var(--border)}
.round{border-radius:50%;overflow:hidden}.squircle{border-radius:22%;overflow:hidden}
/* phone */
.phone{width:min(100%,340px);border:1px solid var(--border);border-radius:var(--r-card);background:var(--bg1);overflow:hidden;display:flex;flex-direction:column;min-height:420px;position:relative}
.phone .hd{display:flex;justify-content:space-between;align-items:center;padding:12px 14px;background:var(--surface);border-bottom:1px solid var(--border);font-family:var(--f-title);font-weight:600}
.slot{min-height:0}
.bar{display:flex;gap:8px;align-items:flex-start;padding:10px 14px;font-size:13px;font-weight:600}
.bar.off{background:var(--warning-bg);color:var(--warning-ink)}.bar.upd{background:var(--accent-soft);color:var(--ink)}
.bar small{display:block;font-weight:500;opacity:.9}.bar .grow{flex:1}
.row{padding:12px 14px;border-bottom:1px solid var(--border);background:var(--surface);display:flex;flex-direction:column;gap:2px}
.need{padding:28px 14px;text-align:center;display:flex;flex-direction:column;gap:8px;align-items:center}
.splash{aspect-ratio:9/16;max-height:420px;display:grid;place-items:center;background:var(--bg1);border:1px solid var(--border);border-radius:var(--r-card)}
.info{all:unset;cursor:pointer;min-width:24px;min-height:24px;display:inline-grid;place-items:center;color:var(--accent);font-weight:700}
.pop{display:block;text-transform:none;letter-spacing:0;font-weight:500;font-size:12px;color:var(--ink-soft);background:var(--neutral-bg);border-radius:var(--r-control);padding:6px 8px;margin-top:6px;text-align:left}
.stamp{display:inline-flex;font-size:11px;font-weight:600;color:var(--warning-ink);background:var(--warning-bg);border-radius:999px;padding:1px 8px;margin-left:6px}
/* matrix */
.tw{overflow-x:auto}table{border-collapse:collapse;width:100%;min-width:0}
th{background:var(--table-head);font-size:12px;text-transform:uppercase;letter-spacing:.04em;text-align:center;padding:10px;color:var(--ink-soft)}th:first-child,td:first-child{text-align:left}
td{padding:0 10px;height:48px;border-top:1px solid var(--border);text-align:center}
.sw{all:unset;cursor:pointer;width:38px;height:22px;border-radius:999px;background:var(--border);position:relative;display:inline-block}
.sw::after{content:'';position:absolute;top:3px;left:3px;width:16px;height:16px;border-radius:50%;background:var(--surface);transition:left .15s}
.sw[aria-checked=true]{background:var(--accent)}.sw[aria-checked=true]::after{left:19px;background:var(--on-accent)}
.sw::before{content:"";position:absolute;inset:-11px -3px}
.sw[aria-disabled=true]{opacity:.4;cursor:not-allowed}
.cards{display:none;flex-direction:column}
.mrow{padding:12px 0;border-top:1px solid var(--border);display:flex;flex-direction:column;gap:8px}
.mrow .ch{display:flex;gap:16px;flex-wrap:wrap}.mrow label{display:flex;gap:8px;align-items:center;font-size:13px;color:var(--ink-soft)}
@media(max-width:640px){.tw{display:none}.cards{display:flex}header.top{position:static}}
.note{background:var(--neutral-bg);border-radius:var(--r-control);padding:8px 12px;font-size:12px;color:var(--ink-soft)}
@media(prefers-reduced-motion:reduce){*{transition:none!important;animation:none!important}}
</style>

<div class="wrap">
<header class="top"><div><h1>PWA: piezas visibles</h1><p class="faint">Mockup · Dirección B · estado: en revisión</p></div>
<div style="display:flex;gap:8px;flex-wrap:wrap">
<div class="seg" role="group" aria-label="Conexión"><button aria-pressed="true" data-net="on">En línea</button><button aria-pressed="false" data-net="off">Sin conexión</button><button aria-pressed="false" data-net="upd">Actualizando</button></div>
<div class="seg" role="group" aria-label="Tema"><button aria-pressed="false" data-th="light">Claro</button><button aria-pressed="false" data-th="dark">Oscuro</button></div></div></header>

<section><h2>1. Ícono y pantalla de inicio</h2>
<p class="soft">Tres alternativas. Todas tienen el motivo dentro del 80% central, así que sirven como maskable sin retocar. Sin trazos finos ni degradados.</p>
<div class="grid" id="icons"></div>
<div class="card"><h3>Pantalla de inicio (splash)</h3><p class="faint" style="margin-bottom:10px">Fondo por token del tema (cambiá Claro/Oscuro arriba) y marca centrada. Sin spinner ni texto de carga. El manifest admite un solo background_color: se declara el del tema claro y el oscuro se resuelve con theme-color por prefers-color-scheme; a verificar en Android.</p>
<div class="grid"><div class="splash"><svg width="96" height="96" viewBox="0 0 100 100" aria-label="Opción A"><use href="#iA"/></svg></div><div class="splash"><svg width="96" height="96" viewBox="0 0 100 100" aria-label="Opción B"><use href="#iB"/></svg></div><div class="splash"><svg width="96" height="96" viewBox="0 0 100 100" aria-label="Opción C"><use href="#iC"/></svg></div></div></div></section>

<section><h2>2 y 3. Sin conexión y versión nueva</h2>
<p class="soft">Un solo canal, la barra fija bajo el encabezado (sin toast aparte). Si coinciden los dos avisos, gana «Sin conexión». Cambiá el estado arriba.</p>
<div class="grid">
<div class="phone" id="ph1"><div class="hd"><span>Inicio</span><span class="pill neu">Alumna</span></div><div class="slot" id="slot1" role="status"></div><div id="body1"></div></div>
<div class="phone" id="ph2"><div class="hd"><span>Notificaciones</span><span class="faint" id="fresh">Actualizado hoy 08:12</span></div><div class="slot" id="slot2" role="status"></div><div id="body2"></div></div>
</div></section>

<section><h2>4. Invitación a instalar</h2>
<p class="soft">Aparece desde la segunda sesión, una sola vez, y queda fija en Mi perfil. Se oculta si la app ya corre instalada. Se muestra una sola de las dos variantes según el dispositivo, así que hay un solo botón principal.</p>
<div class="grid">
<div class="card"><h3>Android / Chrome</h3><div style="display:flex;gap:12px;align-items:center;margin-top:10px"><svg width="44" height="44" viewBox="0 0 100 100" class="squircle"><use href="#iA"/></svg><div style="flex:1"><b>Instalá la app</b><p class="soft">Entrá más rápido y recibí avisos.</p></div></div><div style="display:flex;gap:8px;margin-top:12px;justify-content:flex-end"><button class="btn ghost">Ahora no</button><button class="btn primary">Instalar</button></div></div>
<div class="card"><h3>iPhone / Safari</h3><div style="display:flex;gap:12px;align-items:center;margin-top:10px"><svg width="44" height="44" viewBox="0 0 100 100" class="squircle"><use href="#iA"/></svg><div style="flex:1"><b>Instalá la app</b><p class="soft">Tocá Compartir y elegí "Agregar a inicio". Hace falta para recibir avisos en el iPhone.</p></div></div><div style="display:flex;gap:8px;margin-top:12px;justify-content:flex-end"><button class="btn ghost">Entendido</button></div></div>
</div></section>

<section><h2>5. Avisos en este dispositivo y matriz</h2>
<p class="soft">La tarjeta va arriba de la matriz. "Activar avisos" es la única acción que pide el permiso del navegador. Un solo botón principal por sección: "Activar avisos" mientras los avisos no estén activos; "Guardar cambios" pasa a principal una vez activados, y confirma con "Preferencias guardadas".</p>
<div class="seg" role="group" aria-label="Estado de la tarjeta"><button aria-pressed="true" data-dev="off">Desactivado</button><button aria-pressed="false" data-dev="on">Activado</button><button aria-pressed="false" data-dev="blocked">Bloqueado</button><button aria-pressed="false" data-dev="unsup">No soportado</button><button aria-pressed="false" data-dev="err">Error</button></div>
<div class="card" id="dev" aria-live="polite"></div>
<div class="card"><h3 style="margin-bottom:8px">Preferencias de notificaciones</h3>
<div class="tw"><table><thead><tr><th>Notificación</th><th>En la app</th><th>Por email</th><th>Push <button class="info" id="infoB" aria-expanded="false" aria-controls="infoP" aria-label="Qué se ve en la pantalla bloqueada">ⓘ</button><span class="pop" id="infoP" hidden>Con la pantalla bloqueada el aviso dice solo: Tenés una novedad.</span></th></tr></thead><tbody id="mx"></tbody></table></div>
<div class="cards" id="mxc"></div>
<div class="note" style="margin-top:12px">En la pantalla bloqueada el aviso dice solo "Tenés una novedad". Los datos se ven al abrir la app.</div>
<div style="display:flex;justify-content:flex-end;align-items:center;gap:12px;margin-top:12px"><p class="faint" id="savemsg" role="status"></p><button class="btn" id="save" hidden>Guardar cambios</button></div></div></section>
</div>

<svg width="0" height="0" style="position:absolute" aria-hidden="true"><defs>
<g id="iA"><rect width="100" height="100" fill="oklch(50.2% .092 226)"/><path d="M50 22 74 74H61L50 48 39 74H26Z" fill="oklch(100% 0 0)"/><rect x="38" y="62" width="24" height="7" fill="oklch(50.2% .092 226)"/></g>
<g id="iB"><rect width="100" height="100" fill="oklch(23.3% .024 274)"/><path d="M28 30H72V66H52L40 76V66H28Z" fill="none" stroke="oklch(76.9% .104 218)" stroke-width="7" stroke-linejoin="round"/><circle cx="50" cy="48" r="6" fill="oklch(100% 0 0)"/></g>
<g id="iC"><rect width="100" height="100" fill="oklch(94.8% .018 218)"/><path d="M24 40 50 28 76 40 50 52Z" fill="oklch(50.2% .092 226)"/><path d="M36 48V62C42 70 58 70 64 62V48L50 55Z" fill="oklch(50.2% .092 226)"/><rect x="73" y="42" width="4" height="22" fill="oklch(50.2% .092 226)"/></g>
</defs></svg>

<script>
const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
function pressed(g,v,a){$$('button',g).forEach(b=>b.setAttribute('aria-pressed',String(b.dataset[a]===v)))}
function safe(f){try{return f()}catch(e){}}
function setTheme(t){document.documentElement.dataset.theme=t;pressed($('[aria-label=Tema]'),t,'th');safe(()=>localStorage.setItem('th',t))}
setTheme(safe(()=>localStorage.getItem('th'))||(matchMedia('(prefers-color-scheme:dark)').matches?'dark':'light'));
$$('[data-th]').forEach(b=>b.onclick=()=>setTheme(b.dataset.th));
const names=[['A','Letra A geométrica','Reconocible a 48 px'],['B','Aula: globo de mensaje','Dice avisos'],['C','Birrete','Dice estudios']];
$('#icons').innerHTML=names.map(([k,t,d])=>`<div class="card"><h3>${k}. ${t}</h3><p class="faint">${d}</p><div class="ic" style="margin-top:10px">
<figure><svg width="192" height="192" viewBox="0 0 100 100"><use href="#i${k}"/></svg>192</figure>
<figure><svg width="96" height="96" viewBox="0 0 100 100" class="round"><use href="#i${k}"/></svg>maskable círculo</figure>
<figure><svg width="96" height="96" viewBox="0 0 100 100" class="squircle"><use href="#i${k}"/></svg>iOS</figure>
<figure><svg width="48" height="48" viewBox="0 0 100 100" class="squircle"><use href="#i${k}"/></svg>48</figure></div>
<p class="faint" style="margin-top:6px">512 px: mismo SVG, sin cambios.</p></div>`).join('');
let net='on';
const wifi='<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M2 2l20 20M8.5 16.4a5 5 0 0 1 7 0M2 8.8a15 15 0 0 1 4.2-2.6M10.7 5.1A15 15 0 0 1 22 8.8M5 12.9a10 10 0 0 1 5-2.7M19 12.9a10 10 0 0 0-2.2-1.8M12 20h.01"/></svg>';
let see=false;
function bar(){return net==='off'?`<div class="bar off">${wifi}<div class="grow">Sin conexión<small>Estás viendo lo último guardado. Los cambios necesitan internet.</small>${see?'<small id="seeTxt">Se leen sin conexión: notificaciones, horarios, avisos y la decisión X1. Cuenta corriente y pagos necesitan internet.</small>':''}</div><button class="btn ghost sm" style="color:inherit" aria-expanded="${see}" data-see>¿Qué puedo ver?</button></div>`:net==='upd'?`<div class="bar upd"><div class="grow">Hay una versión nueva<small>Actualizando… un momento.</small></div><button class="btn primary sm" disabled style="opacity:.7">Actualizando…</button></div>`:'';}
function render(){
 $('#slot1').innerHTML=bar();$('#slot2').innerHTML=bar();
 $('#fresh').textContent=net==='off'?'Hace 3 h':'Actualizado hoy 08:12';
 const sv=net==='off'?'<span class="stamp">Hace 3 h</span>':'';
 $('#body1').innerHTML=net==='off'?`<div class="row"><b>Próxima clase ${sv}</b><span class="soft">Álgebra I · lunes 18:30 · Aula 4</span></div><div class="row"><b>Aviso: cambio de aula ${sv}</b><span class="soft">Lunes 18:30, ahora Aula 7</span></div><div class="row"><b>Decisión X1 ${sv}</b><span class="soft">Cursada confirmada, sin cambios pendientes</span></div><div class="need"><span style="color:var(--ink-faint)">${wifi}</span><b>Cuenta corriente necesita conexión</b><p class="soft">Los pagos y saldos solo se ven con internet.</p><button class="btn sm">Reintentar</button></div>`:`<div class="row"><b>Cuenta corriente</b><span class="soft">Cuota 5 · vence 10/12 · $15.000</span></div><div class="row"><b>Próxima clase</b><span class="soft">Álgebra I · lunes 18:30 · Aula 4</span></div>`;
 $('#body2').innerHTML=`<div class="row"><b>Nota publicada: Álgebra I ${sv}</b><span class="faint">Valentina Suárez · hace 2 h</span></div><div class="row"><b>Aviso: cambio de aula ${sv}</b><span class="faint">Lunes 18:30, ahora Aula 7</span></div><div class="row"><b>Mesa de examen registrada ${sv}</b><span class="faint">Física I · 14/12</span></div>`;
 pressed($('[aria-label=Conexión]'),net,'net')}
$$('[data-net]').forEach(b=>b.onclick=()=>{net=b.dataset.net;see=false;render()});
document.addEventListener('click',e=>{if(e.target.closest('[data-see]')){see=!see;render()}});
const devs={
off:`<div style="display:flex;gap:12px;justify-content:space-between;align-items:center;flex-wrap:wrap"><div style="flex:1;min-width:220px"><h3>Avisos en este dispositivo</h3><p class="soft">Recibí novedades en este celular aunque la app esté cerrada. Cuando lo actives, el navegador te va a pedir permiso.</p></div><button class="btn primary" id="act">Activar avisos</button></div>`,
on:`<div style="display:flex;gap:12px;justify-content:space-between;align-items:center;flex-wrap:wrap"><div style="flex:1;min-width:220px"><h3>Avisos en este dispositivo <span class="pill ok">Activado</span></h3><p class="soft">Chrome en Android. Con la pantalla bloqueada ves solo "Tenés una novedad".</p></div><div style="display:flex;gap:8px;align-items:center"><button class="btn sm">Probar aviso</button><button class="sw" role="switch" aria-checked="true" aria-label="Avisos en este dispositivo"></button></div></div>`,
blocked:`<h3>Avisos en este dispositivo <span class="pill warn">Bloqueado</span></h3><p class="soft">El navegador tiene los avisos bloqueados para este sitio. Cambialo en Configuración del sitio, Notificaciones, y volvé a esta pantalla.</p>`,
unsup:`<h3>Avisos en este dispositivo <span class="pill neu">No disponible</span></h3><p class="soft">Este navegador no admite avisos. En iPhone, instalá la app desde Compartir, Agregar a inicio.</p>`,
err:`<div style="display:flex;gap:12px;justify-content:space-between;align-items:center;flex-wrap:wrap"><div style="flex:1;min-width:220px"><h3>Avisos en este dispositivo</h3><p class="soft">Recibí novedades en este celular aunque la app esté cerrada.</p><p class="note" role="alert" style="margin-top:8px;background:var(--danger-bg);color:var(--danger-ink)">No pudimos activar los avisos. Probá de nuevo en un momento.</p></div><button class="btn primary">Activar avisos</button></div>`};
let dev='off';
const evs=['Recordatorio antes del vencimiento','Nota publicada','Aviso institucional','Mesa de examen registrada','Inscripción a materia'];
const st=evs.map(()=>[true,true,true]);
function pushOn(){return dev==='on'}
function renderDev(){$('#dev').innerHTML=devs[dev]+'';$('#save').classList.toggle('primary',dev==='on');pressed($('[aria-label="Estado de la tarjeta"]'),dev,'dev');renderMx()}
function sw(i,j){const dis=j===2&&!pushOn();return `<button class="sw" role="switch" aria-checked="${st[i][j]}" ${dis?'aria-disabled="true" aria-describedby="pushHint"':''} data-i="${i}" data-j="${j}" aria-label="${evs[i]}: ${['en la app','email','push'][j]}"></button>`}
function renderMx(){
 const hint=pushOn()?'':`<tr><td colspan="4" style="height:auto;padding:8px 10px;text-align:left"><span class="faint" id="pushHint">Activá los avisos en este dispositivo para usar Push. Tus elecciones se conservan.</span></td></tr>`;
 $('#mx').innerHTML=hint+evs.map((e,i)=>`<tr><td>${e}</td><td>${sw(i,0)}</td><td>${sw(i,1)}</td><td>${sw(i,2)}</td></tr>`).join('');
 $('#mxc').innerHTML=(pushOn()?'':'<p class="faint" id="pushHint" style="padding-bottom:8px">Activá los avisos en este dispositivo para usar Push. Tus elecciones se conservan.</p>')+evs.map((e,i)=>`<div class="mrow"><b>${e}</b><div class="ch">${['App','Email','Push'].map((n,j)=>`<label>${sw(i,j)} ${n}</label>`).join('')}</div></div>`).join('');
 $$('.sw[data-i]').forEach(b=>b.onclick=()=>{const i=+b.dataset.i,j=+b.dataset.j;if(j===2&&!pushOn())return;st[i][j]=!st[i][j];$('#save').hidden=false;$('#savemsg').textContent='';renderMx()})}
$$('[data-dev]').forEach(b=>b.onclick=()=>{dev=b.dataset.dev;renderDev()});
document.addEventListener('click',e=>{const ib=e.target.closest('#infoB');if(ib){const o=ib.getAttribute('aria-expanded')!=='true';ib.setAttribute('aria-expanded',o);$('#infoP').hidden=!o}});
document.addEventListener('click',e=>{if(e.target.id==='act'){dev='on';renderDev()}});
$('#save').onclick=function(){this.hidden=true;$('#savemsg').textContent='Preferencias guardadas';setTimeout(()=>{$('#savemsg').textContent=''},3000)};
render();renderDev();
</script>
```
