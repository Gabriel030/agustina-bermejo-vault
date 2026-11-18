---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Administrativo · Egresos
rol: Administrativo
archivo original: AdministrativoEgresosPorVerificar.html
artifact: https://claude.ai/artifact/UJGAsPwVMVjdsXV8EZBeTY
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (7-nov, el usuario aprobó todos los mockups)
---

# Administrativo · Egresos por verificar

Resuelve el hallazgo T01-06 (importante): el Administrativo no tiene pantalla para la verificación de deuda de egreso, primer paso del flujo (REQUESTED -> ADMIN_VERIFIED -> Director aprueba). Coherente con [[Director · Aprobaciones]] y [[Alumno · Egreso]]. FE-M2 #600 lo dejó afuera por requerir pantalla nueva.

## Flujo
- Ítem de sidebar "Egresos por verificar" (distinto de "Aprobaciones", que es saliente). Ruta propia, detalle en página con "Volver".
- Bandeja: tabs Por verificar (n) / Historial; fila = alumno · carrera, antigüedad. Sin pill de deuda en la fila (el dato es por alumno y se revalida al verificar).
- Detalle: ficha readOnly, tarjeta "Situación de deuda", CTA gradient "Verificar deuda" SIEMPRE habilitado (solo disabled mientras envía). Sin deuda -> toast + aviso "Pasó al Director". Con deuda -> banner danger (aria-live) con total y salida "Ir al Financiero del alumno"; el estado no cambia (PendingDebtException).
- "Rechazar egreso" outline + diálogo de motivo (reject lo permiten ADMINISTRATIVO y DIRECTOR), botón deshabilitado hasta tener motivo.
- Control de deuda apagado (GraduationDebtGate.mustCheckDebt=false): banner neutro y tarjeta "No se controla".
- Estados: cargando (skeleton), vacío, error con Reintentar. Escenarios seleccionables en la barra del mockup.

## Qué ve cada rol
- Administrativo: bandeja, detalle, Verificar, Rechazar.
- Director: sin cambios (ve ADMIN_VERIFIED en su bandeja; su detalle ya existe).
- Alumno: sin cambios; ve el estado en "Alumno · Egreso".

## Componentes a usar
`BandejaTramites` (hoy en `components/director/`: moverlo a `components/` y parametrizar: contador en tab, ocultar "volver", `onRetry` en error), `PageContainer`, `StatusPill`, `GlassCard`, `ModalMotivo` (`requerido`), `DataTable` (cards <768px) para las cuotas, `Button` (gradient/outline), `EmptyState`, `Skeleton`, toast. Hooks de egreso existentes (`useEgresosPendientes`, etc.) más uno nuevo de verificar. Componente nuevo: ninguno. Mockup usa `.seg` con aria-pressed; en código usar `Tabs` de shadcn.

## Gaps de backend (propuesta aditiva, sin migración)
1. `GraduationRequestResponse` no trae situación de deuda. Hoy el detalle puede usar `GET /program-enrollments/{id}/payment-standing` (existe) pero no lista cuotas. Propuesta: `GET /graduation-requests/{id}/debt-summary` (solo lectura, ADMINISTRATIVO/DIRECTOR) con `{ mustCheckDebt, totalDue, installments:[{period, dueDate, amount, status}] }` sobre `InvoiceQueryService` (ya tiene `hasDebt`/`hasOverdueDebt`).
2. `hasDebt` es booleano: el error de `verify-debt` no informa monto ni cuotas. Propuesta: que `PendingDebtException` incluya `totalDue` y `installmentCount` en el cuerpo del 409/422.
3. Opcional: `hasDebt` en `GET /graduation-requests` para columna/filtro "Con deuda" en la bandeja (hoy sería N+1).
4. Frontend sin gap de permisos: la matriz ya permite listar/ver/rechazar y verificar al ADMINISTRATIVO. Falta ruta + ítem en `roleConfig.js`.

## Revisión ux-advisor
Ronda 1 incorporada: CTA habilitado (sin tooltip sobre disabled), salida al Financiero, tabs Pendientes/Historial vía BandejaTramites, sin Stepper (StatusPill), sin pill de deuda en bandeja, rechazo outline + ModalMotivo, microcopy "no se puede deshacer", plan de pago por fila descartado (sobra).
Ronda 2 incorporada: tarjeta coherente con control apagado, aria-live en resultado, tabla con scroll horizontal en móvil, una sola etiqueta de salida, rechazo deshabilitado sin motivo, aria en filtro. Pendientes para implementación: detalle readOnly sin acciones al abrir desde Historial (no mockeado), `Tabs` shadcn con roles, token `--danger-ink`, paginador/búsqueda de BandejaTramites (no mostrados).

## Código fuente
```html
<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Egresos por verificar</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap"><style>
:root{
--bg1:oklch(88% 0.02 240);--bg2:oklch(83% 0.035 255);--bg3:oklch(85% 0.035 200);
--surface:oklch(96% 0.006 240 / .7);--border:oklch(80% 0.02 240 / .65);
--ink:oklch(22% 0.035 260);--ink-soft:oklch(40% 0.03 260);--ink-faint:oklch(55% 0.025 260);
--accent:oklch(46% 0.16 225);--accent-2:oklch(48% 0.15 292);--accent-soft:oklch(87% 0.05 225);
--success:oklch(58% 0.13 155);--success-bg:oklch(88% 0.06 155);--success-ink:oklch(36% 0.09 155);
--warning:oklch(66% 0.15 78);--warning-bg:oklch(89% 0.07 78);--warning-ink:oklch(40% 0.1 78);
--danger:oklch(56% 0.17 25);--danger-bg:oklch(88% 0.07 25);
--neutral-bg:oklch(87% 0.014 260);--neutral-ink:oklch(40% 0.01 260);
--dialog-bg:oklch(97% 0.004 245);--shimmer-hi:oklch(99% 0.01 240 / .9);
--font-h:'Sora',system-ui,sans-serif;--font-b:'Manrope',system-ui,sans-serif;
color-scheme:light}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){
--bg1:oklch(20% .025 260);--bg2:oklch(16% .03 270);--bg3:oklch(18% .03 245);
--surface:oklch(26% .02 260 / .55);--border:oklch(38% .02 260 / .55);
--ink:oklch(95% .01 260);--ink-soft:oklch(80% .015 260);--ink-faint:oklch(60% .02 260);
--accent:oklch(74% .13 225);--accent-2:oklch(76% .12 292);--accent-soft:oklch(30% .06 225);
--success:oklch(70% .14 155);--success-bg:oklch(28% .06 155);--success-ink:oklch(80% .14 155);
--warning:oklch(76% .15 78);--warning-bg:oklch(30% .07 78);--warning-ink:oklch(82% .13 78);
--danger:oklch(70% .17 25);--danger-bg:oklch(30% .08 25);
--neutral-bg:oklch(30% .012 260);--neutral-ink:oklch(78% .01 260);
--dialog-bg:oklch(24% .022 260);--shimmer-hi:oklch(50% .02 260 / .9);color-scheme:dark}}
:root[data-theme='dark']{
--bg1:oklch(20% .025 260);--bg2:oklch(16% .03 270);--bg3:oklch(18% .03 245);
--surface:oklch(26% .02 260 / .55);--border:oklch(38% .02 260 / .55);
--ink:oklch(95% .01 260);--ink-soft:oklch(80% .015 260);--ink-faint:oklch(60% .02 260);
--accent:oklch(74% .13 225);--accent-2:oklch(76% .12 292);--accent-soft:oklch(30% .06 225);
--success:oklch(70% .14 155);--success-bg:oklch(28% .06 155);--success-ink:oklch(80% .14 155);
--warning:oklch(76% .15 78);--warning-bg:oklch(30% .07 78);--warning-ink:oklch(82% .13 78);
--danger:oklch(70% .17 25);--danger-bg:oklch(30% .08 25);
--neutral-bg:oklch(30% .012 260);--neutral-ink:oklch(78% .01 260);
--dialog-bg:oklch(24% .022 260);--shimmer-hi:oklch(50% .02 260 / .9);color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:var(--bg2);color:var(--ink);font-family:var(--font-b);font-size:14px;padding-block:12px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
button,input,select,textarea{font:inherit;color:inherit}
button{cursor:pointer}
.frame{container-type:inline-size;container-name:app;margin:0 auto;max-width:100%;width:var(--w,100%);border-radius:20px;overflow:hidden;border:1px solid var(--border);position:relative;transition:width .25s}
.mesh{background:radial-gradient(60% 50% at 15% 10%,var(--bg1),transparent),radial-gradient(60% 50% at 90% 20%,var(--bg3),transparent),var(--bg2);min-height:820px;display:flex;position:relative}
.glass{background:var(--surface);backdrop-filter:blur(18px) saturate(1.4);border:1px solid var(--border);border-radius:20px;box-shadow:0 1px 0 oklch(100% 0 0 / .35) inset,0 8px 28px oklch(20% .03 260 / .10)}
.side{width:232px;flex:none;margin:12px 0 12px 12px;padding:16px 10px;display:flex;flex-direction:column;gap:2px}
.logo{font-family:var(--font-h);font-weight:700;font-size:15px;padding:4px 10px 14px}.logo i{font-style:normal;color:var(--accent)}
.nav{border:0;background:transparent;text-align:left;padding:9px 12px;border-radius:12px;color:var(--ink-soft);font-weight:500;font-size:13.5px}
.nav.on{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:var(--dialog-bg);font-weight:600}
.nav.out{margin-top:auto}
.main{flex:1;min-width:0;padding:20px 24px;display:flex;flex-direction:column;gap:16px}
.top{display:none;align-items:center;gap:10px}
.burger{border:1px solid var(--border);background:var(--surface);border-radius:12px;width:44px;height:44px;font-size:18px}
.page-head{display:flex;flex-wrap:wrap;gap:12px;align-items:flex-start;justify-content:space-between}
h1{font-family:var(--font-h);font-size:24px;margin:0 0 4px;letter-spacing:-.01em}
.sub{color:var(--ink-faint);font-size:13px;max-width:62ch}
.btn{border:1px solid transparent;border-radius:12px;padding:0 16px;height:44px;font-weight:600;font-size:13.5px;display:inline-flex;align-items:center;gap:6px;justify-content:center;background:none}
.btn.gradient{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:var(--dialog-bg);box-shadow:0 4px 16px color-mix(in oklch,var(--accent) 35%,transparent)}
.btn.outline{border-color:var(--border);color:var(--ink)}
.btn.destructive{background:var(--danger);color:var(--dialog-bg)}
.btn.danger-outline{border-color:var(--danger);color:var(--danger)}
.btn.sm{height:36px;padding:0 12px;font-size:13px}
.btn:hover{filter:brightness(1.06)}
.btn:disabled{opacity:.5;cursor:not-allowed}

.mock-bar{display:flex;flex-wrap:wrap;gap:8px 14px;align-items:center;max-width:1480px;margin:0 auto 12px;font-size:12px;color:var(--ink-soft)}
.mock-bar select{background:var(--surface);border:1px solid var(--border);border-radius:10px;padding:6px 8px;min-height:36px}
.seg{display:inline-flex;background:var(--neutral-bg);border-radius:999px;padding:3px;gap:2px}.seg button{border:0;background:transparent;border-radius:999px;padding:7px 14px;font-weight:600;font-size:13px;color:var(--neutral-ink);min-height:36px}.seg button[aria-pressed=true]{background:var(--surface);color:var(--ink);box-shadow:0 1px 4px oklch(20% .03 260/.18)}
.pill{display:inline-flex;border-radius:999px;padding:3px 10px;font-size:12px;font-weight:600}.p-warn{background:var(--warning-bg);color:var(--warning-ink)}.p-ok{background:var(--success-bg);color:var(--success-ink)}.p-bad{background:var(--danger-bg);color:var(--danger)}.a-bad{color:var(--ink)}.p-n{background:var(--neutral-bg);color:var(--neutral-ink)}
.card{padding:18px}.card h2{font-family:var(--font-h);font-size:16px;margin:0 0 10px}
.list .r{display:flex;align-items:center;gap:12px;width:100%;border:0;background:none;text-align:left;border-radius:14px;padding:10px 12px;min-height:56px}.list .r:hover{background:var(--accent-soft)}
.r b{font-family:var(--font-h);font-size:14px}.r small{display:block;color:var(--ink-faint);font-size:12px;margin-top:2px}.r .g{flex:1;min-width:0}
table{width:100%;border-collapse:collapse}th{position:sticky;top:0;text-align:left;font-size:11px;letter-spacing:.08em;text-transform:uppercase;color:var(--ink-faint);padding:8px 10px;border-bottom:1px solid var(--border)}td{padding:10px;border-bottom:1px solid color-mix(in oklch,var(--border) 50%,transparent)}tr.tot td{font-weight:700;border:0}.num{text-align:right;font-variant-numeric:tabular-nums}
.fields{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:12px}.fields label{font-size:12px;color:var(--ink-faint);display:flex;flex-direction:column;gap:4px}.fields input{background:var(--neutral-bg);border:1px solid var(--border);border-radius:12px;height:44px;padding:0 12px;color:var(--ink)}
.alert{display:flex;gap:10px;flex-wrap:wrap;align-items:center;padding:12px 16px;border-radius:16px;font-weight:500}.a-bad{background:var(--danger-bg);color:var(--danger)}.a-n{background:var(--neutral-bg);color:var(--neutral-ink)}.a-ok{background:var(--success-bg);color:var(--success-ink)}.a-bad b{font-weight:700}
.actions{display:flex;flex-wrap:wrap;gap:10px;align-items:center}.micro{font-size:12px;color:var(--ink-faint)}
.back{border:0;background:none;color:var(--accent);font-weight:600;padding:0;min-height:36px;text-align:left}
.sk{height:56px;border-radius:14px;margin:6px 0;background:linear-gradient(90deg,var(--neutral-bg) 30%,var(--shimmer-hi) 50%,var(--neutral-bg) 70%);background-size:200% 100%;animation:sh 1.4s infinite}@keyframes sh{to{background-position:-200% 0}}
.empty{text-align:center;padding:40px 16px;color:var(--ink-faint)}.empty h3{font-family:var(--font-h);color:var(--ink);margin:8px 0 4px}
.scrim{position:absolute;inset:0;background:oklch(15% .02 260/.5);display:grid;place-items:center;padding:16px;z-index:5}.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:20px;padding:20px;max-width:440px;width:100%;display:flex;flex-direction:column;gap:12px}.dlg textarea{background:var(--neutral-bg);border:1px solid var(--border);border-radius:12px;min-height:84px;padding:10px;color:var(--ink)}
.toast{position:absolute;left:50%;bottom:20px;transform:translateX(-50%);background:var(--dialog-bg);border:1px solid var(--border);border-radius:14px;padding:10px 16px;font-weight:600;box-shadow:0 8px 28px oklch(20% .03 260/.25);z-index:6;max-width:calc(100% - 32px)}
.drawer{position:absolute;left:0;top:0;bottom:0;width:260px;background:var(--dialog-bg);padding:16px 10px;display:flex;flex-direction:column;gap:2px;z-index:7;border-radius:0 20px 20px 0}
.frame{--w:100%}
@container app (max-width:760px){.side{display:none}.top{display:flex}.main{padding:14px}.only-d{display:none}}
@container app (min-width:761px){.only-m{display:none}}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style></head><body>
<div class="mock-bar"><b>Mockup · Administrativo · Egresos por verificar</b>
<label>Escenario <select id="sc"><option value="debt">Alumno con deuda</option><option value="clean">Alumno al día</option><option value="off">Control de deuda apagado</option><option value="load">Cargando</option><option value="empty">Bandeja vacía</option><option value="err">Error de carga</option></select></label>
<label>Ancho <select id="wd"><option value="100%">Completo</option><option value="390px">390 (móvil)</option></select></label>
<button class="btn sm outline" id="th">Claro / oscuro</button></div>
<div class="frame" id="frame"><div class="mesh" id="app"></div></div>
<script>
const NAV=['Inicio','Alumnos','Personal','Facturación','Descuentos','Emisión mensual','Aprobaciones','Egresos por verificar','Financiero','Constancias','Gestión académica','Feriados'];
const ON='Egresos por verificar';
const P=[
{id:41,n:'Valentina Suárez',c:'Tecnicatura en Administración',d:'12/09',age:'hace 3 días',st:'REQUESTED'},
{id:43,n:'Joaquín Benítez',c:'Tecnicatura en Administración',d:'14/09',age:'hace 1 día',st:'REQUESTED'},
{id:44,n:'Lucía Romero',c:'Profesorado de Inglés',d:'15/09',age:'hoy',st:'REQUESTED'}];
const H=[{id:38,n:'Martín Acosta',c:'Profesorado de Inglés',d:'02/09',st:'ADMIN_VERIFIED',x:'Esperando al Director'},{id:35,n:'Camila Ibarra',c:'Tecnicatura en Administración',d:'28/08',st:'APPROVED',x:'Aprobado'},{id:33,n:'Sofía Peralta',c:'Profesorado de Inglés',d:'20/08',st:'REJECTED',x:'Rechazado · "Documentación incompleta"'}];
const DEBT=[['Cuota 6 · Mar 2026','Vencida hace 190 días','$15.000'],['Cuota 7 · Abr 2026','Vencida hace 160 días','$15.000'],['Cuota 8 · May 2026','Vencida hace 130 días','$18.000']];
let s={v:'list',tab:'pend',cur:null,res:null,modal:false,toast:null,menu:false,load:false};
const $=i=>document.getElementById(i);const sc=()=>$('sc').value;
function side(){return '<div class="logo"><i>●</i> Instituto</div>'+NAV.map(n=>`<button class="nav${n==ON?' on':''}" data-nav="${n}">${n}</button>`).join('')+'<button class="nav out">Cerrar sesión</button>'}
function list(){
 if(sc()=='load')return [1,2,3].map(()=>'<div class="sk"></div>').join('');
 if(sc()=='err')return '<div class="empty"><h3>No pudimos cargar los egresos</h3><p>Revisá tu conexión e intentá de nuevo.</p><button class="btn outline sm" onclick="render()">Reintentar</button></div>';
 const rows=s.tab=='pend'?(sc()=='empty'?[]:P):H;
 if(!rows.length)return '<div class="empty"><h3>Nada por verificar</h3><p>Cuando un alumno solicite su egreso, va a aparecer acá.</p></div>';
 return '<div class="list">'+rows.map(g=>`<button class="r" data-open="${g.id}"><div class="g"><b>${g.n} · ${g.c}</b><small>${s.tab=='pend'?'Solicitado el '+g.d+' · '+g.age:g.d+' · '+g.x}</small></div>${s.tab=='pend'?'<span class="pill p-warn">Por verificar</span>':`<span class="pill ${g.st=='APPROVED'?'p-ok':g.st=='REJECTED'?'p-bad':'p-n'}">${g.st=='APPROVED'?'Aprobado':g.st=='REJECTED'?'Rechazado':'En el Director'}</span>`}<span class="micro" aria-hidden="true">›</span></button>`).join('')+'</div>'}
function listView(){const n=sc()=='empty'?0:P.length;return `<div class="page-head"><div><h1>Egresos por verificar</h1><div class="sub">Primer paso del egreso: confirmá que el alumno no tenga deuda. Después pasa al Director.</div></div></div>
<div class="seg" role="group" aria-label="Filtro de bandeja"><button aria-pressed="${s.tab=='pend'}" data-tab="pend">Por verificar (${n})</button><button aria-pressed="${s.tab=='hist'}" data-tab="hist">Historial</button></div>
<div class="glass card">${list()}</div>`}
function pillSt(){return s.res=='ok'?'<span class="pill p-n">En el Director</span>':'<span class="pill p-warn">Por verificar</span>'}
function detail(){const g=P[0];const debt=sc()=='debt';const off=sc()=='off';
 let alert='';
 if(off)alert='<div class="alert a-n">El control de deuda está desactivado en este instituto: la verificación no revisa cuotas.</div>';
 if(s.res=='ok')alert='<div class="alert a-ok"><b>Deuda verificada.</b> La solicitud pasó al Director para su decisión.</div>';
 if(s.res=='debt')alert='<div class="alert a-bad"><span><b>No se puede verificar:</b> el alumno tiene $48.000 pendientes en 3 cuotas. La solicitud sigue por verificar.</span><button class="btn outline sm" data-fin>Ir al Financiero del alumno</button></div>';
 const card=off?`<div class="glass card"><h2>Situación de deuda <span class="pill p-n">No se controla</span></h2><p class="micro" style="margin:0">El control de deuda está desactivado: no se muestran cuotas.</p></div>`:debt?`<div class="glass card"><h2>Situación de deuda <span class="pill p-bad">Con deuda</span></h2><div style="overflow-x:auto"><table style="min-width:420px"><thead><tr><th>Cuota</th><th>Estado</th><th class="num">Monto</th></tr></thead><tbody>${DEBT.map(r=>`<tr><td>${r[0]}</td><td>${r[1]}</td><td class="num">${r[2]}</td></tr>`).join('')}<tr class="tot"><td colspan="2">Total adeudado</td><td class="num">$48.000</td></tr></tbody></table></div><p class="micro">Datos al momento de abrir la ficha. Al verificar se vuelven a controlar.</p><button class="btn outline sm" data-fin>Ir al Financiero del alumno</button></div>`
 :`<div class="glass card"><h2>Situación de deuda <span class="pill p-ok">Al día</span></h2><p class="micro" style="margin:0">Sin cuotas vencidas ni impagas.</p></div>`;
 return `<button class="back" data-back>← Volver a Egresos por verificar</button>
<div class="page-head"><div><h1>${g.n}</h1><div class="sub">${g.c}</div></div>${pillSt()}</div><div role="status" aria-live="polite">${alert}</div>
<div class="glass card"><div class="fields"><label>Alumno<input readonly value="${g.n}"></label><label>Carrera<input readonly value="${g.c}"></label><label>Solicitado<input readonly value="12/09/2026 · ${g.age}"></label></div></div>
${card}
${s.res=='ok'?'':`<div class="actions"><button class="btn gradient" data-verify ${s.busy?'disabled':''}>${s.busy?'Verificando…':'Verificar deuda'}</button><button class="btn outline" data-rej>Rechazar egreso</button><span class="micro">Verificar no se puede deshacer.</span></div>`}`}
function modal(){return s.modal?`<div class="scrim"><div class="dlg" role="dialog" aria-label="Rechazar egreso"><h2 style="margin:0;font-family:var(--font-h);font-size:17px">Rechazar egreso</h2><div class="micro">El alumno va a ver el motivo. Esta acción no se puede deshacer.</div><textarea id="mt" aria-label="Motivo del rechazo" autofocus oninput="document.getElementById('cf').disabled=!this.value.trim()" placeholder="Motivo del rechazo (obligatorio)"></textarea><div class="actions" style="justify-content:flex-end"><button class="btn outline sm" data-cancel>Cancelar</button><button class="btn destructive sm" id="cf" data-conf disabled>Rechazar</button></div></div></div>`:''}
function render(){
 const body=s.v=='list'?listView():detail();
 $('app').innerHTML=`<aside class="side glass only-d">${side()}</aside><main class="main"><div class="top only-m"><button class="burger" data-burger aria-label="Menú">☰</button><b style="font-family:var(--font-h)">Instituto</b></div>${body}</main>${s.menu?'<div class="scrim" data-menu style="z-index:6"></div><aside class="drawer">'+side()+'</aside>':''}${modal()}${s.toast?'<div class="toast">'+s.toast+'</div>':''}`}
function toast(t){s.toast=t;render();setTimeout(()=>{s.toast=null;render()},2600)}
$('app').addEventListener('click',e=>{const t=e.target.closest('[data-open],[data-tab],[data-back],[data-verify],[data-rej],[data-cancel],[data-conf],[data-burger],[data-menu],[data-fin],[data-nav]');if(!t)return;const d=t.dataset;
 if(d.open){s.v='det';s.res=null}else if(d.tab){s.tab=d.tab}else if('back' in d){s.v='list'}
 else if('verify' in d){s.busy=true;render();setTimeout(()=>{s.busy=false;if(sc()=='debt'){s.res='debt'}else{s.res='ok';toast('Deuda verificada. Pasó al Director.');return}render()},700);return}
 else if('rej' in d)s.modal=true;else if('cancel' in d)s.modal=false;else if('conf' in d){s.modal=false;s.v='list';render();toast('Egreso rechazado');return}
 else if('burger' in d)s.menu=true;else if('menu' in d)s.menu=false;else if('fin' in d){toast('Abre Financiero del alumno');return}
 else if(d.nav){s.menu=false}
 render()});
$('sc').onchange=()=>{s.res=null;render()};$('wd').onchange=()=>{$('frame').style.width=$('wd').value;render()};
$('th').onclick=()=>{const r=document.documentElement;r.dataset.theme=(r.dataset.theme=='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches))?'light':'dark'};
render();
</script></body></html>
```
