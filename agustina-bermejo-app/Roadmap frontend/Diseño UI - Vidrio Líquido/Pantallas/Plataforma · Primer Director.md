---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: PLATFORM_ADMIN
rol: —
archivo original: PlataformaPrimerDirector.html
artifact: https://claude.ai/artifact/AJ7bikAUqUAV9DRDwdh2Hk
diseño: Vidrio Líquido 2.0
estado: mockup aprobado
---

# Plataforma · Primer Director

H11 (huecos funcionales, 31-oct): no hay API ni rol para crear la institución ni el primer Director. Pantalla de la consola de Plataforma (Épica 19, C4a) solo para PLATFORM_ADMIN, sin acceso a datos de alumnos (D-484). El sidebar (Módulos · Primer Director · Auditoría) es una propuesta: la pantalla de Módulos de la consola todavía no tiene mockup aprobado.

> **Aprobado por Gabriel (2-nov-2026).** El selector "Estado" de arriba del mockup es un control SOLO del mockup (para ver Formulario / Enviando / Éxito / Ya existe / Error de red); no va en la pantalla real.

Estados: con datos, cargando, vacío, error (selector "Estado" arriba del mockup, no es parte de la app). Responsive 1440 / 390 px, claro y oscuro.

## Componentes a usar

- `PageContainer`, `GlassCard`, `Input`, `Select`, `Textarea` con contador, `Button gradient` único, `Dialog` de confirmación (acción irreversible que envía un mail), banners de éxito y error, `Breadcrumb`, `Sidebar` con ítems de PLATFORM_ADMIN.
- **Componente nuevo:** layout de rol `PlatformLayout` (hoy no existe) con sus 3 ítems.

## Endpoints y huecos de backend

- **Requiere backend nuevo (todo):** `POST` de alta de institución + primer Director (nombre de institución, nombre, apellido, email, tipo y número de documento `DNI|PASSPORT|OTHER`, motivo de 5 a 500 caracteres; solo PLATFORM_ADMIN; 409 si ya existe un Director; manda el mail de contraseña; auditoría con motivo). Además un `GET` que diga si ya existe Director (para mostrar la vista "ya existe" sin formulario) y la pantalla de Auditoría. Hoy `platform` solo tiene `PUT /platform/features/{code}` y su preview (en `origin/develop`; la rama `feat/h11-platform-first-director` todavía no tiene código).
- La tabla Hoy / Nuevo / Diferencia de la consola no aplica: no hay un "hoy" (no existe Director).

## Revisión ux-advisor

- **Incorporado:** un solo paso con Dialog de confirmación (nombra institución, Director, documento y email resaltado); error 409 prevenido con vista "Ya existe" al entrar (más el 409 de carrera al enviar); mensaje de red que avisa que quizás se creó y manda a Auditoría antes de reintentar.
- **Descartado:** mostrar quién es el Director actual (el backend no manda body de error); prellenar la institución (esta acción la crea); confirmar el email dos veces (se resalta en el Dialog).

## Código fuente

```html
<meta charset="utf-8">
<title>Plataforma · Primer Director</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700&display=swap">
<style>
:root{--bg1:oklch(88% 0.02 240);--bg2:oklch(83% 0.035 255);--bg3:oklch(85% 0.035 200);--surface:oklch(96% 0.006 240 / 0.7);--border:oklch(80% 0.02 240 / 0.65);--ink:oklch(22% 0.035 260);--ink-soft:oklch(40% 0.03 260);--ink-faint:oklch(55% 0.025 260);--accent:oklch(46% 0.16 225);--accent-2:oklch(48% 0.15 292);--accent-soft:oklch(87% 0.05 225);--success:oklch(58% 0.13 155);--success-bg:oklch(88% 0.06 155);--warning:oklch(66% 0.15 78);--warning-bg:oklch(89% 0.07 78);--warning-ink:oklch(40% 0.1 78);--success-ink:oklch(36% 0.09 155);--danger:oklch(56% 0.17 25);--danger-bg:oklch(88% 0.07 25);--neutral-bg:oklch(87% 0.014 260);--neutral-ink:oklch(40% 0.01 260);--dialog-bg:oklch(97% 0.004 245);--shimmer-hi:oklch(99% 0.01 240 / 0.9);}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){--bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);--surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);--ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);--accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);--success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);--warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);--neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--shimmer-hi:oklch(50% 0.02 260 / 0.9);--dialog-bg:oklch(24% 0.022 260);color-scheme:dark;}}
:root[data-theme='dark']{--bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);--surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);--ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);--accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);--success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);--warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);--neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--shimmer-hi:oklch(50% 0.02 260 / 0.9);--dialog-bg:oklch(24% 0.022 260);color-scheme:dark;}
*{box-sizing:border-box}
body{margin:0;font-family:'Manrope',system-ui,sans-serif;color:var(--ink);background:linear-gradient(160deg,var(--bg1),var(--bg2) 55%,var(--bg3)) fixed,var(--bg1);font-size:14px;padding-left:max(0px,env(safe-area-inset-left,0px));padding-right:max(0px,env(safe-area-inset-right,0px))}
h1,h2,h3,.hd{font-family:'Sora',system-ui,sans-serif;text-wrap:balance;margin:0}
button,input,select,textarea{font:inherit;color:inherit}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.app{display:flex;gap:16px;padding:16px max(16px,env(safe-area-inset-right,0px)) 16px max(16px,env(safe-area-inset-left,0px));min-height:100vh}
.glass{background:var(--surface);border:1px solid var(--border);border-radius:16px;backdrop-filter:blur(28px) saturate(1.6);-webkit-backdrop-filter:blur(28px) saturate(1.6);box-shadow:0 1px 2px oklch(30% 0.03 260 / .04),0 24px 60px -20px oklch(30% 0.08 260 / .28)}
.side{width:256px;flex-shrink:0;padding:20px;display:flex;flex-direction:column;gap:20px;position:sticky;top:16px;height:calc(100vh - 32px)}
.brand{font-family:'Sora';font-weight:700;font-size:15px;display:flex;align-items:center;gap:10px}
.brand i{width:30px;height:30px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent-2));display:inline-block}
.who{font-size:13px;font-weight:600;color:var(--ink-faint);margin-top:14px}.who b{display:block;font-family:'Sora';font-size:15px;color:var(--ink);margin-top:2px}
nav.nav{position:relative;display:flex;flex-direction:column;gap:4px;flex:1;overflow:auto}
.nav a{position:relative;z-index:1;padding:10px 12px;border-radius:10px;font-weight:500;font-size:14px;color:var(--ink-soft);text-decoration:none;cursor:pointer;transition:transform .3s cubic-bezier(.22,1,.36,1),color .3s;display:block}
.nav a:hover{transform:translateX(3px);color:var(--ink)}.nav a.on{color:#fff}
.nav .ind{position:absolute;left:0;z-index:0;border-radius:10px;background:linear-gradient(135deg,var(--accent),var(--accent-2));transition:transform .3s cubic-bezier(.22,1,.36,1);box-shadow:0 2px 6px oklch(30% 0.05 260 / .25)}
.logout{border-top:1px solid var(--border);padding-top:12px;color:var(--ink-faint);background:none;border-left:0;border-right:0;border-bottom:0;text-align:left;cursor:pointer;padding-left:12px}
.logout:hover{color:var(--danger)}
.main{flex:1;min-width:0;display:flex;flex-direction:column;gap:16px}
.mock{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:8px 10px;font-size:12px}
.mock .lbl{font-weight:700;color:var(--ink-faint);text-transform:uppercase;letter-spacing:.06em;font-size:10.5px;margin-right:2px}
.seg{display:inline-flex;position:relative;background:var(--neutral-bg);border-radius:12px;padding:3px;gap:2px;max-width:100%;overflow:auto}
.seg button{position:relative;z-index:1;border:0;background:none;padding:6px 12px;border-radius:9px;font-weight:600;font-size:12.5px;color:var(--ink-soft);cursor:pointer;white-space:nowrap;transition:color .25s}
.seg button.on{color:var(--ink)}
.seg .pill{position:absolute;z-index:0;top:3px;bottom:3px;border-radius:9px;background:var(--surface);border:1px solid var(--border);box-shadow:0 1px 3px oklch(30% 0.03 260 / .15);transition:transform .3s cubic-bezier(.22,1,.36,1),width .3s cubic-bezier(.22,1,.36,1)}
.seg.full{display:flex;width:100%}.seg.full button{flex:1}
.iconbtn{border:1px solid var(--border);background:var(--surface);border-radius:10px;width:34px;height:34px;cursor:pointer;display:inline-grid;place-items:center;font-size:15px}
.burger{display:none}
.content{display:flex;flex-direction:column;gap:16px;min-width:0}
.btn{border:1px solid transparent;border-radius:10px;height:34px;padding:0 14px;font-weight:600;font-size:13px;cursor:pointer;display:inline-flex;align-items:center;gap:6px;white-space:nowrap;transition:transform .25s,box-shadow .25s,background .2s}
.btn.grad{border-radius:12px;color:#fff;background:linear-gradient(135deg,var(--accent),var(--accent-2));box-shadow:0 10px 24px -8px color-mix(in oklch,var(--accent) 60%,transparent)}
.btn.grad:hover{transform:translateY(-2px);box-shadow:0 16px 34px -8px color-mix(in oklch,var(--accent) 65%,transparent)}
.btn.out{background:var(--surface);border-color:var(--border)}.btn.out:hover{background:var(--neutral-bg)}
.btn.ghost{background:none;color:var(--ink-soft)}.btn.ghost:hover{background:var(--neutral-bg)}
.btn[disabled]{opacity:.5;pointer-events:none}
.spin{width:14px;height:14px;border:2px solid currentColor;border-right-color:transparent;border-radius:50%;animation:spin .7s linear infinite}
@keyframes spin{to{transform:rotate(360deg)}}
.tag{display:inline-flex;align-items:center;gap:6px;border-radius:99px;padding:3px 11px;font-size:11px;font-weight:700;width:fit-content;white-space:nowrap}
.t-success{background:var(--success-bg);color:var(--success-ink)}.t-warning{background:var(--warning-bg);color:var(--warning-ink)}.t-danger{background:var(--danger-bg);color:var(--danger)}.t-accent{background:var(--accent-soft);color:var(--accent)}.t-neutral{background:var(--neutral-bg);color:var(--ink-faint)}
.card{padding:18px}.row{display:flex;flex-wrap:wrap;align-items:center;gap:10px}.sp{justify-content:space-between}.col{display:flex;flex-direction:column;gap:12px;min-width:0}
.muted{color:var(--ink-faint);font-size:12.5px}.back{color:var(--accent);font-weight:600;font-size:13px;text-decoration:none;cursor:pointer}
.crumb{font-size:12.5px;color:var(--ink-faint);display:flex;flex-wrap:wrap;gap:6px}.crumb b{color:var(--ink-soft);font-weight:600}
h1{font-size:22px;font-weight:700}h2{font-size:15px;font-weight:600}
.statg{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:12px}
.stat{padding:14px 16px}.stat .l{font-size:10.5px;font-weight:700;letter-spacing:.07em;text-transform:uppercase;color:var(--ink-faint)}.stat .v{font-family:'Sora';font-size:26px;font-weight:700;margin-top:4px;font-variant-numeric:tabular-nums}
.tw{overflow-x:auto}table{border-collapse:collapse;width:100%}
th{position:sticky;top:0;text-align:left;font-size:10.5px;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint);font-weight:700;padding:10px 12px;white-space:nowrap;background:var(--surface)}
td{padding:10px 12px;border-top:1px solid var(--border);vertical-align:middle}
tbody tr:hover td{background:var(--accent-soft)}tr.click{cursor:pointer}
.num{text-align:right;font-variant-numeric:tabular-nums}th.num{text-align:right}
.thb{background:none;border:0;padding:0;font:inherit;text-transform:inherit;letter-spacing:inherit;color:inherit;font-weight:inherit;cursor:pointer;display:inline-flex;align-items:center;gap:4px}.thb:hover{color:var(--ink)}
.fbtn{opacity:.7}.fbtn.act{color:var(--accent);opacity:1}
.pop{position:absolute;z-index:30;background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:10px;box-shadow:0 20px 40px -12px oklch(30% 0.08 260 / .4);min-width:190px;text-transform:none;letter-spacing:0;font-size:13px;color:var(--ink);font-weight:500}
.pop label{display:flex;gap:8px;align-items:center;padding:5px 4px;cursor:pointer}
input[type=text],input[type=email],input[type=number],select,textarea{background:var(--surface);border:1px solid var(--border);border-radius:10px;padding:8px 11px;width:100%;min-width:0}
input[readonly]{cursor:default}input::placeholder,textarea::placeholder{color:var(--ink-faint)}
.fld{display:flex;flex-direction:column;gap:6px}.fld label{font-size:12px;font-weight:600;color:var(--ink-soft)}.err{color:var(--danger);font-size:12px}
.bar{height:8px;border-radius:99px;background:var(--neutral-bg);overflow:hidden;min-width:70px}.bar i{display:block;height:100%;border-radius:99px;background:linear-gradient(90deg,var(--accent),var(--accent-2));transition:width .6s cubic-bezier(.22,1,.36,1)}
.sk{position:relative;overflow:hidden;background:var(--neutral-bg);border-radius:10px;height:18px}
.sk::after{content:"";position:absolute;inset:0;transform:translateX(-100%);background:linear-gradient(90deg,transparent,var(--shimmer-hi),transparent);animation:shimmer 1.4s infinite}
@keyframes shimmer{100%{transform:translateX(100%)}}
@keyframes stag{from{opacity:0;transform:translateY(10px)}to{opacity:1;transform:none}}
.st>*{animation:stag .45s both}.st>*:nth-child(2){animation-delay:.05s}.st>*:nth-child(3){animation-delay:.1s}.st>*:nth-child(4){animation-delay:.15s}
.empty{display:flex;flex-direction:column;align-items:center;gap:8px;text-align:center;padding:36px 16px}.empty .hd{font-size:15px;font-weight:600}.empty .muted{max-width:380px}
.note{border-left:3px solid var(--border);padding:2px 0 2px 12px;color:var(--ink-soft);font-size:12.5px;line-height:1.5}
.banner{border-radius:12px;padding:12px 14px;display:flex;gap:10px;align-items:flex-start;font-size:13px}.banner.danger{background:var(--danger-bg);color:var(--danger)}.banner.ok{background:var(--success-bg);color:var(--success-ink)}
#toasts{position:fixed;right:16px;bottom:16px;display:flex;flex-direction:column;gap:8px;z-index:90}
.toast{background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:11px 14px;box-shadow:0 14px 30px -10px oklch(30% 0.08 260 / .45);animation:stag .3s both;font-weight:600;font-size:13px;max-width:320px}
.toast.ok{border-left:4px solid var(--success)}.toast.bad{border-left:4px solid var(--danger)}
.ov{position:fixed;inset:0;background:oklch(20% 0.03 260 / .45);z-index:60;display:none;align-items:center;justify-content:center;padding:16px}.ov.open{display:flex}
.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:18px;padding:22px;max-width:440px;width:100%;display:flex;flex-direction:column;gap:14px;animation:pop .3s both}
@keyframes pop{0%{transform:scale(.94);opacity:0}100%{transform:none;opacity:1}}
.sheet{position:fixed;top:0;right:0;bottom:0;width:min(420px,100%);background:var(--dialog-bg);border-left:1px solid var(--border);z-index:61;padding:22px;transform:translateX(105%);transition:transform .35s cubic-bezier(.22,1,.36,1);overflow:auto;display:flex;flex-direction:column;gap:14px}.sheet.open{transform:none}
.drawer{position:fixed;inset:0 auto 0 0;width:270px;z-index:70;transform:translateX(-105%);transition:transform .3s;padding:12px}.drawer.open{transform:none}.drawer .side{position:static;height:100%;width:100%;display:flex}
.scrim{position:fixed;inset:0;background:oklch(20% 0.03 260 / .45);z-index:65;display:none}.scrim.open{display:block}
.tip{position:relative}.tip:hover::after{content:attr(data-tip);position:absolute;bottom:calc(100% + 6px);left:50%;transform:translateX(-50%);background:var(--ink);color:var(--bg1);padding:5px 9px;border-radius:8px;font-size:11.5px;white-space:nowrap;z-index:20;font-weight:500}
@media(max-width:1023px){.app{display:block}.side.dsk{display:none}.burger{display:inline-grid}.main{gap:12px}}
@media(max-width:767px){h1{font-size:19px}.rt thead{display:none}.rt,.rt tbody,.rt tr,.rt td{display:block}.rt tr{border-top:1px solid var(--border);padding:10px 12px}.rt td{border:0;padding:3px 0}.rt td[data-l]::before{content:attr(data-l);display:block;font-size:10.5px;text-transform:uppercase;letter-spacing:.06em;font-weight:700;color:var(--ink-faint);margin-bottom:2px}.rt tbody tr:hover td{background:none}.rt tr:hover{background:var(--accent-soft)}}
@media(max-width:767px){.rt td.num{display:inline-block;width:49%;vertical-align:top;text-align:left}.rt td.num>div{align-items:flex-start!important}}
@media(prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style>

<script>
const NAV=['Módulos', 'Primer Director', 'Auditoría'],ACTIVE='Primer Director',ROLE='Plataforma',USER='Gabriel (dueño)',STATES=[['form', 'Formulario'], ['sending', 'Enviando'], ['success', 'Éxito'], ['conflict', 'Ya existe (409)'], ['neterr', 'Error de red']];

const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
function toast(m,k='ok'){const t=document.createElement('div');t.className='toast '+k;t.textContent=m;$('#toasts').append(t);setTimeout(()=>t.remove(),3800)}
function tag(t,x){return `<span class="tag t-${t}">${x}</span>`}
function sk(n,h){return Array.from({length:n},()=>`<div class="sk" style="height:${h||18}px;margin:10px 0"></div>`).join('')}
function empty(ic,t,d,a){return `<div class="empty"><span style="font-size:26px">${ic}</span><div class="hd">${t}</div><div class="muted">${d||''}</div>${a||''}</div>`}
function moveInd(box,sel,ind,horizontal){const on=$(sel,box);if(!on)return;if(horizontal){ind.style.width=on.offsetWidth+'px';ind.style.transform=`translateX(${on.offsetLeft}px)`}else{ind.style.width=on.offsetWidth+'px';ind.style.height=on.offsetHeight+'px';ind.style.transform=`translateY(${on.offsetTop}px)`}}
function seg(el,items,cur,cb){el.classList.add('seg');el.innerHTML='<span class="pill"></span>'+items.map(([v,l])=>`<button data-v="${v}" class="${v===cur?'on':''}">${l}</button>`).join('');const p=$('.pill',el),go=()=>moveInd(el,'button.on',p,true);requestAnimationFrame(go);$$('button',el).forEach(b=>b.onclick=()=>{$$('button',el).forEach(x=>x.classList.toggle('on',x===b));go();cb(b.dataset.v)});return go}
function buildSide(isDrawer){const nav=NAV.map(n=>`<a class="${n===ACTIVE?'on':''}" data-n="${esc(n)}">${n}</a>`).join('');return `<aside class="side glass ${isDrawer?'':'dsk'}"><div><div class="brand"><i></i>Instituto</div><div class="who">${ROLE}<b>${USER}</b></div></div><nav class="nav"><span class="ind"></span>${nav}</nav><button class="logout">Cerrar sesión</button></aside>`}
function mountShell(){document.body.insertAdjacentHTML('afterbegin',`<div class="app">${buildSide()}<div class="main"><div class="glass mock"><button class="iconbtn burger" id="bg" aria-label="Menú">☰</button><span class="lbl">Estado</span><div id="stSeg"></div><span style="flex:1"></span>${typeof EXTRA_CTRL!=='undefined'?EXTRA_CTRL:''}<button class="iconbtn" id="th" aria-label="Cambiar tema">◐</button></div><main class="content" id="view"></main></div></div><div class="scrim" id="scrim"></div><div class="drawer" id="drw">${buildSide(true)}</div><div id="toasts"></div>`);
 $$('.nav').forEach(n=>{const i=$('.ind',n),go=()=>moveInd(n,'a.on',i,false);requestAnimationFrame(go);window.addEventListener('resize',go)});
 const th=$('#th');th.onclick=()=>{const r=document.documentElement,d=r.dataset.theme==='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);r.dataset.theme=d?'light':'dark'};
 const o=()=>{$('#drw').classList.toggle('open');$('#scrim').classList.toggle('open')};$('#bg').onclick=o;$('#scrim').onclick=o;
 seg($('#stSeg'),STATES,STATES[0][0],v=>{STATE=v;render()})}
let STATE;

STATE=STATES[0][0];

const F={inst:'',nom:'',ape:'',mail:'',tipo:'DNI',doc:'',mot:''};
const FILLED={inst:'Instituto Superior Nuevo Horizonte',nom:'Carolina',ape:'Ledesma',mail:'carolina.ledesma@nuevohorizonte.edu.ar',tipo:'DNI',doc:'28441907',mot:'Alta inicial del instituto contratado. Primer Director designado por la rectoría.'};
let touched=false,sending=false;
const PAT={DNI:/^\d{7,8}$/,PASSPORT:/^[A-Za-z0-9]{4,20}$/,OTHER:/^[A-Za-z0-9]{4,20}$/};
function errs(){const e={};if(!F.inst.trim())e.inst='Ingresá el nombre de la institución';if(!F.nom.trim())e.nom='Ingresá el nombre';if(!F.ape.trim())e.ape='Ingresá el apellido';
 if(!/^\S+@\S+\.\S+$/.test(F.mail))e.mail='Ingresá un email válido';if(!PAT[F.tipo].test(F.doc))e.doc=F.tipo==='DNI'?'El DNI tiene 7 u 8 dígitos':'De 4 a 20 letras o números';
 if(F.mot.trim().length<5)e.mot='El motivo necesita al menos 5 caracteres';if(F.mot.length>500)e.mot='El motivo admite hasta 500 caracteres';return e}
function fld(id,lab,ph,type,e,extra){return `<div class="fld"><label for="${id}">${lab}</label><input type="${type||'text'}" id="${id}" value="${esc(F[id])}" placeholder="${ph||''}" ${extra||''} style="${touched&&e[id]?'border-color:var(--danger)':''}">${touched&&e[id]?`<span class="err">${e[id]}</span>`:''}</div>`}
function formHtml(){const e=errs();return `<div class="glass card col st" style="max-width:760px">
 <div class="col"><h2>Institución</h2>${fld('inst','Nombre de la institución','Ej. Instituto Superior Nuevo Horizonte','text',e)}</div>
 <div class="col"><h2>Director</h2><div class="statg" style="grid-template-columns:repeat(auto-fit,minmax(220px,1fr))">${fld('nom','Nombre','','text',e)}${fld('ape','Apellido','','text',e)}</div>${fld('mail','Email','nombre@institucion.edu.ar','email',e)}
 <div class="statg" style="grid-template-columns:minmax(140px,180px) 1fr"><div class="fld"><label for="tipo">Tipo de documento</label><select id="tipo"><option value="DNI" ${F.tipo==='DNI'?'selected':''}>DNI</option><option value="PASSPORT" ${F.tipo==='PASSPORT'?'selected':''}>Pasaporte</option><option value="OTHER" ${F.tipo==='OTHER'?'selected':''}>Otro</option></select></div>${fld('doc','Número de documento','','text',e,'inputmode="text"')}</div></div>
 <div class="fld"><label for="mot">Motivo</label><textarea id="mot" rows="3" placeholder="Por qué se da de alta este Director (queda en la auditoría)" style="${touched&&e.mot?'border-color:var(--danger)':''}">${esc(F.mot)}</textarea><div class="row sp">${touched&&e.mot?`<span class="err">${e.mot}</span>`:'<span></span>'}<span class="muted" style="font-variant-numeric:tabular-nums">${F.mot.length}/500</span></div></div>
 <div class="row sp"><span class="muted">Se le envía un email para crear su contraseña.</span><button class="btn grad" id="go">Crear Director</button></div></div>`}
function wire(){['inst','nom','ape','mail','doc','mot'].forEach(k=>{const i=$('#'+k);if(i)i.oninput=()=>{F[k]=i.value;if(k==='mot'){$('.muted[style*=tabular]',i.parentNode).textContent=F.mot.length+'/500'}if(touched){const a=document.activeElement.id,p=i.selectionStart;paint(a,p)}}});
 const t=$('#tipo');if(t)t.onchange=()=>{F.tipo=t.value;paint()};
 const g=$('#go');if(g)g.onclick=()=>{touched=true;if(Object.keys(errs()).length){paint();toast('Revisá los campos marcados','bad');return}$('#dlg').classList.add('open')}}
function paint(a,p){$('#frm').innerHTML=formHtml();wire();if(a){const i=$('#'+a);if(i){i.focus();try{i.setSelectionRange(p,p)}catch(x){}}}}
function dialog(){return `<div class="ov" id="dlg"><div class="dlg" role="dialog" aria-label="Confirmar alta"><h2>¿Crear el primer Director?</h2><div class="col" style="gap:6px"><div><span class="muted">Institución</span><br><b>${esc(F.inst)}</b></div><div><span class="muted">Director</span><br><b>${esc(F.nom)} ${esc(F.ape)}</b> · ${F.tipo==='PASSPORT'?'Pasaporte':F.tipo==='OTHER'?'Documento':'DNI'} ${esc(F.doc)}</div><div><span class="muted">Email para crear su contraseña</span><br><b style="color:var(--accent)">${esc(F.mail)}</b></div></div><div class="note">Va a recibir un email para crear su contraseña. El alta queda registrada en la auditoría con tu motivo.</div><div class="row" style="justify-content:flex-end"><button class="btn out" id="no">Cancelar</button><button class="btn grad" id="yes">Crear Director</button></div></div></div>`}
function bindDlg(){$('#no').onclick=()=>$('#dlg').classList.remove('open');$('#yes').onclick=()=>{$('#dlg').classList.remove('open');STATE='sending';render();setTimeout(()=>{STATE='success';$$('#stSeg button').forEach(b=>b.classList.toggle('on',b.dataset.v==='success'));render()},1300)}}
function render(){const v=$('#view');
 const head=`<div class="col"><div class="crumb"><span>Plataforma</span>›<b>Primer Director</b></div><h1>Primer Director</h1><div class="muted">Da de alta la institución y a su primer Director. Solo se puede hacer una vez.</div></div>`;
 if(STATE==='success'){v.innerHTML=head+`<div class="glass card col" style="max-width:760px"><div class="banner ok"><span style="font-size:18px">✓</span><div><b>Se envió el email para crear su contraseña</b><div>Le llegó a ${esc(F.mail||FILLED.mail)}. Cuando la cree, ya puede entrar y dar de alta al resto del personal.</div></div></div><div class="statg" style="grid-template-columns:repeat(auto-fit,minmax(200px,1fr))"><div><div class="muted">Institución</div><b>${esc(F.inst||FILLED.inst)}</b></div><div><div class="muted">Director</div><b>${esc((F.nom||FILLED.nom)+' '+(F.ape||FILLED.ape))}</b></div><div><div class="muted">Registrado</div><b>2 nov 2026, 10:42</b></div></div><div class="note">Queda en la auditoría de Plataforma con tu motivo.</div><div class="row"><button class="btn out" id="aud">Ver auditoría</button></div></div>`;$('#aud').onclick=()=>toast('Abre Auditoría');return}
 if(STATE==='sending'){v.innerHTML=head+`<div class="glass card col" style="max-width:760px">${sk(1,16)}${sk(3,40)}<div class="row"><span class="spin"></span><span class="muted">Creando el Director…</span></div></div>`;return}
 if(STATE==='conflict'){v.innerHTML=head+`<div class="glass card col" style="max-width:760px"><div class="banner danger"><span style="font-size:18px">⚠</span><div><b>Ya existe un Director</b><div>Esta institución ya tiene su primer Director. Para sumar más, entrá como Director y usá Personal.</div></div></div><div class="muted">Esta vista aparece al entrar si el backend ya informa un Director. Si alguien lo crea mientras completás el formulario, el 409 al enviar muestra este mismo aviso.</div></div>`;return}
 if(STATE==='neterr'){Object.assign(F,FILLED)}
 v.innerHTML=head+`<div id="frm"></div>`+dialog();
 $('#frm').innerHTML=formHtml();wire();bindDlg();
 if(STATE==='neterr'){const g=$('#go');g.onclick=()=>{touched=true;$('#dlg').classList.add('open');$('#yes').onclick=()=>{$('#dlg').classList.remove('open');g.innerHTML='<span class="spin"></span> Creando';g.disabled=true;setTimeout(()=>{g.disabled=false;g.textContent='Crear Director';if(STATE==='neterr')toast('No pudimos confirmar si se creó. Revisá en Auditoría antes de reintentar.','bad');else{window.scrollTo({top:0,behavior:'smooth'});toast('Ya existe un Director','bad')}},900)}}}}

const boot=()=>{mountShell();render()};document.readyState==='loading'?document.addEventListener('DOMContentLoaded',boot):boot();
</script>

```
