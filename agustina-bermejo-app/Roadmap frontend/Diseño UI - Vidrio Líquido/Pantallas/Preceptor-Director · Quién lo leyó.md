---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Oferta académica › Inscriptos de una comisión › Avisos
rol: Preceptor, Director
archivo original: QuienLoLeyo.html
artifact: https://claude.ai/artifact/E6FWsDsMntLH3Lees769Qt
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (6-nov, "aprobados" del usuario; páginas propias, no panel)
---

# Preceptor-Director · Quién lo leyó

Resuelve el acuse de lectura para staff (PR #643: `/subject-sections|course-sections/{id}/announcements/read-receipts` y `/announcements/{id}/recipients`). Cambia la entrada "Ver quién lo leyó" de [[Avisos con acuse de lectura]] por una entrada desde la nómina. ADMINISTRATIVO no accede. Alcance global por rol.

## Flujo
1. Nómina (`StaffSectionRoster`): botón `outline` "Avisos y lectura" a la derecha del título (sin contador ni cuarta StatCard).
2. Página "Avisos de la comisión": Aviso / Estado / Envío / Lo abrieron (barra "X de Y"). Cards por fila bajo 768px. Programado: "Se calcula al enviar"; sin acuse: "Sin registro".
3. Página "Quién lo abrió": tabs segmentados "Sin abrir (n)" / "Lo abrieron (n)", buscador, Alumno / Legajo / Lo abrió, paginado de 10. Tab por defecto "Sin abrir" si hay alguno.
Estados: con datos, cargando, vacío, error con reintento; vacíos del detalle (todos lo abrieron / todavía nadie / sin resultados).

## Decisiones que se apartan de la propuesta de partida (confirmar con Gabriel)
- Sheet/panel descartado a favor de páginas propias (Dialog solo para irreversibles; `TablaAvisos` ya abre un Dialog por dentro; 880px no entra en 390px).
- No se reutiliza `TablaAvisos` (7 columnas, tabla a mano, textos en 2.ª persona del docente): lista nueva sobre `DataTable`. Se reutiliza el recurso de destinatarios, no el diálogo.
- Un solo control de estado de lectura (tabs); se retira el filtro Excel en Estado del mockup de acuse.

## Bloqueantes señalados por ux-advisor (verificar en la rama real)
- Las rutas `oferta-academica/*` existen solo para `preceptor` en el worktree consultado: el director no llega a la nómina. Decidir: registrar para director o V1 solo preceptor.
- El advisor leyó `AnnouncementController` como DOCENTE-only; el PR #643 debería resolverlo (el worktree pudo estar atrasado).
- El menú del Director en el mockup es una lista supuesta: confirmar contra `RUTAS_POR_ROL`.

## Componentes a usar
`PageContainer`, `Breadcrumb`, `GlassCard`, `StatCard`, `Buscador`, `DataTable` (cards en móvil), `ProgressBar` (label "X de Y", showValue=false), `StatusPill`, `Tabs variant="segmented"` + `TabCount`, `EmptyState`, `LoadErrorState`, `Skeleton`, `Button outline`, `MobileMenu`, paginación de DataTable. Componente nuevo: ninguno (páginas nuevas de lista y de detalle).

## Menú móvil
Drawer con fondo atenuado, botón cerrar, foco devuelto a la hamburguesa, Escape cierra, "Cerrar sesión" al pie. Réplica de `MobileMenu`; el scrim más oscuro es pedido del usuario (el real usa `bg-black/20`).

## Revisión ux-advisor
Incorporado: páginas propias; botón outline en el encabezado; lista recortada con Estado/Envío; tabs con contadores y tab por defecto inteligente; "Sin registro"/"Programado"; vocabulario unificado en "abrir"; vacío "Todavía nadie lo abrió" (aviso con 0 aperturas agregado); nombre de alumno como enlace y Alumno antes de Legajo; contexto de la comisión en el detalle; hover solo en filas clickeables; Programado en tono accent; roles tablist/tabpanel; drawer oculto en desktop y foco devuelto.
Descartado o diferido: iconos en el drawer y overlay exacto de MobileMenu (cambio global propio); acción de reenviar/copiar para "sin abrir" (pregunta de producto abierta); foco tras paginar y uso de `ProgressBar`/`LoadErrorState`/`InfoTip` reales (se resuelven al implementar); `TopHeader` no dibujado; breadcrumb completo en el detalle (vía `useBreadcrumb` al implementar).

## Código fuente

```html
<!doctype html>
<html lang="es"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Quién lo leyó</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700&display=swap">
<style>
:root{--bg1:oklch(88% 0.02 240);--bg2:oklch(83% 0.035 255);--bg3:oklch(85% 0.035 200);--surface:oklch(96% 0.006 240 / 0.7);--border:oklch(80% 0.02 240 / 0.65);--ink:oklch(22% 0.035 260);--ink-soft:oklch(40% 0.03 260);--ink-faint:oklch(55% 0.025 260);--accent:oklch(46% 0.16 225);--accent-2:oklch(48% 0.15 292);--accent-soft:oklch(87% 0.05 225);--success:oklch(58% 0.13 155);--success-bg:oklch(88% 0.06 155);--warning:oklch(66% 0.15 78);--warning-bg:oklch(89% 0.07 78);--warning-ink:oklch(40% 0.1 78);--success-ink:oklch(36% 0.09 155);--danger:oklch(56% 0.17 25);--danger-bg:oklch(88% 0.07 25);--danger-ink:oklch(38% 0.14 25);--neutral-bg:oklch(87% 0.014 260);--neutral-ink:oklch(40% 0.01 260);--dialog-bg:oklch(97% 0.004 245);--shimmer-hi:oklch(99% 0.01 240 / 0.9);}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){--bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);--surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);--ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);--accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);--success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);--warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);--danger-ink:oklch(84% 0.1 25);--neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--shimmer-hi:oklch(50% 0.02 260 / 0.9);--dialog-bg:oklch(24% 0.022 260);color-scheme:dark;}}
:root[data-theme='dark']{--bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);--surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);--ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);--accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);--success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);--warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);--danger-ink:oklch(84% 0.1 25);--neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--shimmer-hi:oklch(50% 0.02 260 / 0.9);--dialog-bg:oklch(24% 0.022 260);color-scheme:dark;}
*{box-sizing:border-box}
body{margin:0;font-family:'Manrope',system-ui,sans-serif;color:var(--ink);background:linear-gradient(160deg,var(--bg1),var(--bg2) 55%,var(--bg3)) fixed,var(--bg1);font-size:14px}
h1,h2,.hd{font-family:'Sora',system-ui,sans-serif;text-wrap:balance;margin:0}
button,input{font:inherit;color:inherit}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.app{display:flex;gap:16px;padding:16px 16px 76px;min-height:100vh}
.glass{background:var(--surface);border:1px solid var(--border);border-radius:16px;backdrop-filter:blur(28px) saturate(1.6);-webkit-backdrop-filter:blur(28px) saturate(1.6);box-shadow:0 1px 2px oklch(30% 0.03 260 / .04),0 24px 60px -20px oklch(30% 0.08 260 / .28)}
.side{width:232px;flex-shrink:0;padding:20px;display:flex;flex-direction:column;gap:20px;position:sticky;top:16px;height:calc(100vh - 32px)}
.brand{font-family:'Sora';font-weight:700;font-size:15px;display:flex;align-items:center;gap:10px}
.brand i{width:30px;height:30px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent-2));display:inline-block}
.who{font-size:13px;font-weight:600;color:var(--ink-faint);margin-top:14px}.who b{display:block;font-family:'Sora';font-size:15px;color:var(--ink);margin-top:2px}
nav.nav{position:relative;display:flex;flex-direction:column;gap:4px;flex:1;overflow:auto}
.nav a{position:relative;z-index:1;padding:10px 12px;border-radius:10px;font-weight:500;font-size:14px;color:var(--ink-soft);cursor:pointer;display:block;transition:transform .3s cubic-bezier(.22,1,.36,1),color .3s}
.nav a:hover{transform:translateX(3px);color:var(--ink)}.nav a.on{color:#fff}
.nav .ind{position:absolute;left:0;z-index:0;border-radius:10px;background:linear-gradient(135deg,var(--accent),var(--accent-2));transition:transform .3s cubic-bezier(.22,1,.36,1);box-shadow:0 2px 6px oklch(30% 0.05 260 / .25)}
.logout{border:0;border-top:1px solid var(--border);background:none;padding:12px 12px 4px;text-align:left;color:var(--ink-faint);cursor:pointer;min-height:44px}.logout:hover{color:var(--danger)}
.main{flex:1;min-width:0;display:flex;flex-direction:column;gap:16px}
.content{display:flex;flex-direction:column;gap:16px;min-width:0}
.col{display:flex;flex-direction:column;gap:12px;min-width:0}.row{display:flex;flex-wrap:wrap;align-items:center;gap:10px}.sp{justify-content:space-between}
.mock{position:fixed;left:50%;transform:translateX(-50%);bottom:max(8px,env(safe-area-inset-bottom));z-index:50;max-width:calc(100vw - 16px);display:flex;align-items:center;gap:8px;padding:4px 8px;font-size:11px;opacity:.95;border-style:dashed;overflow-x:auto;white-space:nowrap}
.mock .lbl{font-weight:700;color:var(--ink-faint);text-transform:uppercase;letter-spacing:.06em;font-size:10.5px}
.seg{display:inline-flex;position:relative;background:var(--neutral-bg);border-radius:12px;padding:3px;gap:2px;max-width:100%;overflow:auto}
.seg button{position:relative;z-index:1;border:0;background:none;padding:6px 12px;border-radius:9px;font-weight:600;font-size:12.5px;color:var(--ink-soft);cursor:pointer;white-space:nowrap;min-height:34px}
.seg button.on{color:var(--ink)}
.seg .pill{position:absolute;z-index:0;top:3px;bottom:3px;border-radius:9px;background:var(--surface);border:1px solid var(--border);box-shadow:0 1px 3px oklch(30% 0.03 260 / .15);transition:transform .3s cubic-bezier(.22,1,.36,1),width .3s cubic-bezier(.22,1,.36,1)}
.seg.full{display:flex;width:100%}.seg.full button{flex:1}
.mock .seg button{padding:4px 9px;min-height:28px;font-size:11.5px}
.cnt{display:inline-block;margin-left:6px;min-width:20px;padding:0 6px;border-radius:99px;background:var(--neutral-bg);font-size:11px;font-weight:700;line-height:18px}
.seg button.on .cnt{background:var(--accent-soft);color:var(--accent)}
.iconbtn{border:1px solid var(--border);background:var(--surface);border-radius:12px;width:44px;height:44px;cursor:pointer;display:inline-grid;place-items:center;font-size:18px}
.mock .iconbtn{width:28px;height:28px;font-size:14px;border-radius:10px}
.burger,.apptop{display:none}
.btn{border:1px solid transparent;border-radius:10px;height:36px;padding:0 14px;font-weight:600;font-size:13px;cursor:pointer;display:inline-flex;align-items:center;gap:8px;white-space:nowrap}
.btn.out{background:var(--surface);border-color:var(--border)}.btn.out:hover{background:var(--neutral-bg)}
.btn svg{width:15px;height:15px}
.tag{display:inline-flex;align-items:center;border-radius:99px;padding:3px 10px;font-size:10.5px;font-weight:700;width:fit-content;white-space:nowrap}
.t-success{background:var(--success-bg);color:var(--success-ink)}.t-warning{background:var(--warning-bg);color:var(--warning-ink)}.t-danger{background:var(--danger-bg);color:var(--danger-ink)}.t-accent{background:var(--accent-soft);color:var(--accent)}.t-neutral{background:var(--neutral-bg);color:var(--neutral-ink)}
.card{padding:18px}
.muted{color:var(--ink-faint);font-size:12.5px}.fine{color:var(--ink-faint);font-size:11.5px}
.crumb{font-size:12.5px;color:var(--ink-faint);display:flex;flex-wrap:wrap;gap:6px}.crumb a{cursor:pointer;color:var(--accent);font-weight:600}.crumb b{color:var(--ink-soft);font-weight:600}
h1{font-size:22px;font-weight:700}
.statg{display:grid;grid-template-columns:repeat(3,1fr);gap:12px}
.stat{padding:14px 16px}.stat .l{font-size:10.5px;font-weight:700;letter-spacing:.07em;text-transform:uppercase;color:var(--ink-faint)}.stat .v{font-family:'Sora';font-size:26px;font-weight:700;margin-top:4px;font-variant-numeric:tabular-nums}
.tw{overflow-x:auto}table{border-collapse:collapse;width:100%}
th{text-align:left;font-size:10.5px;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint);font-weight:700;padding:10px 12px;white-space:nowrap;background:var(--surface)}
td{padding:11px 12px;border-top:1px solid var(--border);vertical-align:middle}
tbody tr.click:hover td{background:var(--accent-soft)}tr.click{cursor:pointer}
.num{font-variant-numeric:tabular-nums}
.lnk{background:none;border:0;color:var(--accent);font-weight:600;cursor:pointer;padding:0;min-height:44px;display:inline-flex;align-items:center}.lnk:hover{text-decoration:underline}
input[type=text]{background:var(--surface);border:1px solid var(--border);border-radius:10px;padding:8px 11px;width:100%;max-width:340px;height:40px}
input::placeholder{color:var(--ink-faint)}
.bar{height:8px;border-radius:99px;background:var(--neutral-bg);overflow:hidden;width:90px;flex:none}.bar i{display:block;height:100%;border-radius:99px;background:linear-gradient(90deg,var(--accent),var(--accent-2))}
.bar.ok i{background:var(--success)}
.rd{display:flex;align-items:center;gap:10px;white-space:nowrap}
.sk{position:relative;overflow:hidden;background:var(--neutral-bg);border-radius:10px;height:44px;margin:8px 0}
.sk::after{content:"";position:absolute;inset:0;transform:translateX(-100%);background:linear-gradient(90deg,transparent,var(--shimmer-hi),transparent);animation:shimmer 1.4s infinite}
@keyframes shimmer{100%{transform:translateX(100%)}}@keyframes stag{from{opacity:0;transform:translateY(10px)}to{opacity:1;transform:none}}
.st>*{animation:stag .45s both}.st>*:nth-child(2){animation-delay:.05s}.st>*:nth-child(3){animation-delay:.1s}
.empty{display:flex;flex-direction:column;align-items:center;gap:8px;text-align:center;padding:36px 16px}.empty .hd{font-size:15px;font-weight:600}.empty .muted{max-width:380px}
.pager{display:flex;align-items:center;justify-content:space-between;gap:8px;padding-top:6px}
#toasts{position:fixed;right:16px;bottom:64px;display:flex;flex-direction:column;gap:8px;z-index:90}
.toast{background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:11px 14px;box-shadow:0 14px 30px -10px oklch(30% 0.08 260 / .45);animation:stag .3s both;font-weight:600;font-size:13px;max-width:320px}
.tip{position:relative}.tip:hover::after,.tip:focus::after{content:attr(data-tip);position:absolute;bottom:calc(100% + 6px);left:0;background:var(--ink);color:var(--bg1);padding:5px 9px;border-radius:8px;font-size:11.5px;white-space:nowrap;z-index:20;font-weight:500}
.scrim{position:fixed;inset:0;background:color-mix(in oklch,var(--ink) 50%,transparent);z-index:65;opacity:0;pointer-events:none;transition:opacity .25s}.scrim.open{opacity:1;pointer-events:auto}
.drawer{visibility:hidden;position:fixed;inset:0 auto 0 0;width:288px;max-width:80vw;z-index:70;transform:translateX(-105%);transition:transform .3s cubic-bezier(.22,1,.36,1);background:var(--dialog-bg);border-right:1px solid var(--border);padding:20px;display:flex;flex-direction:column;gap:20px;box-shadow:0 24px 60px -10px oklch(20% 0.05 260 / .5)}.drawer.open{transform:none;visibility:visible}@media(min-width:1024px){.drawer,.scrim{display:none}}
.drawer .hdr{display:flex;justify-content:space-between;align-items:flex-start}
.drawer .x{border:0;background:none;width:44px;height:44px;margin:-8px -10px 0 0;border-radius:10px;cursor:pointer;font-size:22px;color:var(--ink-faint)}.drawer .x:hover{color:var(--ink)}
.drawer .nav a{padding:12px}
@media(max-width:1023px){.app{display:block;padding:12px 16px 76px}.side.dsk{display:none}.apptop{display:flex;align-items:center;gap:10px;padding:6px 10px;margin-bottom:12px}.burger{display:inline-grid}}
@media(max-width:767px){.seg.full button{min-height:44px}h1{font-size:19px}.stat{padding:10px 12px}.stat .v{font-size:22px}.rt thead{display:none}.rt,.rt tbody,.rt tr,.rt td{display:block}.rt tr{border-top:1px solid var(--border);padding:12px}.rt td{border:0;padding:3px 0}.rt td[data-l]::before{content:attr(data-l);display:block;font-size:10.5px;text-transform:uppercase;letter-spacing:.06em;font-weight:700;color:var(--ink-faint);margin-bottom:2px}.rt tbody tr:hover td{background:none}.rt tr:hover{background:var(--accent-soft)}.card{padding:12px}input[type=text]{max-width:none}.head .btn{width:100%;justify-content:center;min-height:44px}.btn{min-height:44px}}
@media(prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style></head><body>
<script>
const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const NAVS={Preceptor:{user:'Paula Roldán',items:['Inicio','Alumnos','Oferta académica','Mesas de examen','Solicitudes de asistencia','Períodos']},Director:{user:'Ricardo Salas',items:['Inicio','Alumnos','Oferta académica','Aprobaciones','Mesas de examen','Períodos']}};
const ACTIVE='Oferta académica';
let ROLE='Preceptor',STATE='data',V='roster',CUR=null,TAB='unread',Q='',PG=0;
const SECTION='Historia del Arte · Com. B · Mar 18:30 · Prof. Peña';
const NM=['Acosta, Joaquín','Benítez, Lucía','Cabrera, Julieta','Domínguez, Franco','Escobar, Sofía','Fernández, Mateo','Giménez, Tomás','Herrera, Abril','Ibarra, Nicolás','Juárez, Renata','Luna, Bruno','Medina, Agustina','Navarro, Facundo','Ortiz, Delfina','Peralta, Martina','Quiroga, Lautaro','Rossi, Camila','Suárez, Valentina'];
const NM2=['Torres, Milagros','Vega, Santino','Villalba, Emilia','Zapata, Ian'];
const ALL=[...NM,...NM2].map((n,i)=>({n,f:'A-'+(2301+i*7)}));
const UNREAD={1:[1,5,12,20],3:[0,2,3,6,8,10,13,15,17,19,21,4,9]};
const WHEN=['03/11 15:02','03/11 14:41','04/11 09:15','03/11 18:30','05/11 08:02','04/11 21:47'];
const AV=[
{id:1,t:'Cambio de aula para el parcial',urg:true,sent:'03/11 14:20',r:18,n:22,trk:true},
{id:2,t:'Material de la unidad 3',sent:'28/10 10:05',r:22,n:22,trk:true},
{id:3,t:'Recordatorio: entrega del TP 2',sent:'24/10 17:40',r:9,n:22,trk:true},
{id:7,t:'Cambio de horario del viernes',sent:'05/11 08:10',r:0,n:22,trk:true},
{id:4,t:'Visita al museo',sent:'12/11 09:00',prog:true,trk:true},
{id:5,t:'Consigna del trabajo de campo',sent:'02/09 11:12',r:19,n:21,trk:true,venc:true},
{id:6,t:'Programa de la materia',sent:'10/03 08:30',trk:false}];
const ico='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m3 11 18-5v12L3 14v-3z"/><path d="M11.6 16.8a3 3 0 1 1-5.8-1.6"/></svg>';
function toast(m){const t=document.createElement('div');t.className='toast';t.textContent=m;$('#toasts').append(t);setTimeout(()=>t.remove(),3200)}
const tag=(t,x)=>`<span class="tag t-${t}">${x}</span>`;
const sk=(n,h)=>Array.from({length:n},()=>`<div class="sk" style="height:${h||44}px"></div>`).join('');
const empty=(ic,t,d,a)=>`<div class="empty"><span style="font-size:26px">${ic}</span><div class="hd">${t}</div><div class="muted">${d||''}</div>${a||''}</div>`;
const errBox=`<div class="glass card">${empty('⚠️','No pudimos cargar los avisos','Revisá tu conexión e intentá de nuevo.','<button class="btn out" data-act="retry">Reintentar</button>')}</div>`;
function moveInd(box,sel,ind,h){const on=$(sel,box);if(!on)return;if(h){ind.style.width=on.offsetWidth+'px';ind.style.transform=`translateX(${on.offsetLeft}px)`}else{ind.style.width=on.offsetWidth+'px';ind.style.height=on.offsetHeight+'px';ind.style.transform=`translateY(${on.offsetTop}px)`}}
function seg(el,items,cur,cb,full){el.className='seg'+(full?' full':'');if(full)el.setAttribute('role','tablist');el.innerHTML='<span class="pill"></span>'+items.map(([v,l])=>`<button ${full?`role="tab" aria-selected="${v===cur}" id="tab-${v}" aria-controls="lst"`:`aria-pressed="${v===cur}"`} data-v="${v}" class="${v===cur?'on':''}">${l}</button>`).join('');const p=$('.pill',el),go=()=>moveInd(el,'button.on',p,true);requestAnimationFrame(go);$$('button',el).forEach(b=>b.onclick=()=>{cb(b.dataset.v)});return go}
function sideHTML(drawer){const d=NAVS[ROLE];const nav=d.items.map(n=>`<a class="${n===ACTIVE?'on':''}" data-nav="${esc(n)}">${n}</a>`).join('');
 return `<aside class="${drawer?'drawer':'side glass dsk'}" ${drawer?'id="drw" role="dialog" aria-modal="true" aria-label="Menú"':''}>${drawer?`<div class="hdr">`:''}<div><div class="brand"><i></i>Instituto</div><div class="who">${ROLE}<b>${d.user}</b></div></div>${drawer?'<button class="x" data-act="close" aria-label="Cerrar menú">×</button></div>':''}<nav class="nav"><span class="ind"></span>${nav}</nav><button class="logout" data-act="logout">Cerrar sesión</button></aside>`}
function shell(){document.body.insertAdjacentHTML('afterbegin',`<div class="app"><div id="sideH"></div><div class="main"><div class="glass apptop"><button class="iconbtn burger" data-act="open" aria-label="Abrir menú">☰</button><div class="brand"><i></i>Instituto</div></div><main class="content" id="view"></main></div></div><div class="glass mock"><span class="lbl">Solo mockup</span><div id="stSeg"></div><div id="roSeg"></div><button class="iconbtn" id="th" aria-label="Cambiar tema">◐</button></div><div class="scrim" id="scrim" data-act="close"></div><div id="drwH"></div><div id="toasts"></div>`);
 $('#th').onclick=()=>{const r=document.documentElement,d=r.dataset.theme==='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);r.dataset.theme=d?'light':'dark'};
 seg($('#stSeg'),[['data','Con datos'],['loading','Cargando'],['empty','Vacío'],['error','Error']],STATE,v=>{STATE=v;PG=0;redo()});
 seg($('#roSeg'),[['Preceptor','Preceptor'],['Director','Director']],ROLE,v=>{ROLE=v;redo();mountSide()});mountSide();
 document.addEventListener('keydown',e=>{if(e.key==='Escape')closeMenu()});
 document.body.addEventListener('click',e=>{const t=e.target.closest('[data-act],[data-go],[data-nav],[data-toast]');if(!t)return;const d=t.dataset;
  if(d.act==='open')openMenu();else if(d.act==='close')closeMenu();else if(d.act==='logout'){closeMenu();toast('Cierra la sesión')}
  else if(d.act==='retry'){STATE='data';sync();redo()}
  else if(d.toast){toast(d.toast)}else if(d.nav){closeMenu();if(d.nav===ACTIVE){V='roster';redo()}else toast('Abre '+d.nav)}
  else if(d.go){if(d.go==='detail'){CUR=+d.id;TAB=unreadOf(CUR).length?'unread':'read';Q='';PG=0}V=d.go;window.scrollTo(0,0);redo()}})}
function sync(){$$('#stSeg button').forEach(b=>b.classList.toggle('on',b.dataset.v===STATE))}
function mountSide(){$('#sideH').innerHTML=sideHTML(false);$('#drwH').innerHTML=sideHTML(true);$$('.nav').forEach(n=>{const i=$('.ind',n),go=()=>moveInd(n,'a.on',i,false);requestAnimationFrame(go);window.addEventListener('resize',go)})}
function openMenu(){$('#drw').classList.add('open');$('#scrim').classList.add('open');requestAnimationFrame(()=>{$$('#drw .nav').forEach(n=>moveInd(n,'a.on',$('.ind',n),false));$('#drw .x').focus()})}
function closeMenu(){if(!$('#drw').classList.contains('open'))return;$('#drw').classList.remove('open');$('#scrim').classList.remove('open');const b=$('.burger');if(b&&b.offsetParent)b.focus()}
const unreadOf=id=>(UNREAD[id]||[]).length?UNREAD[id].map(i=>ALL[i]):(()=>{const a=AV.find(x=>x.id===id);const k=a.n-a.r;return ALL.slice(0,a.n).slice(a.n-k)})();
const readOf=id=>{const u=new Set(unreadOf(id).map(x=>x.f)),a=AV.find(x=>x.id===id);return ALL.slice(0,a.n).filter(x=>!u.has(x.f)).map((x,i)=>({...x,at:WHEN[i%WHEN.length]}))};
const crumbBase=`<a data-go="roster">Oferta académica</a>›<span>Tecnicatura en Gestión Cultural</span>›<span>2.º cuatr. 2026</span>`;
function rosterView(){const body=STATE==='loading'?`<div class="statg">${[1,2,3].map(()=>`<div class="glass stat">${sk(1,10)}${sk(1,24)}</div>`).join('')}</div><div class="glass card">${sk(6)}</div>`
 :STATE==='error'?`<div class="glass card">${empty('⚠️','No se pudieron cargar los inscriptos','Revisá tu conexión e intentá de nuevo.','<button class="btn out" data-act="retry">Reintentar</button>')}</div>`
 :STATE==='empty'?`<div class="glass card">${empty('👥','Esta comisión todavía no tiene inscriptos','Cuando se inscriba el primer alumno va a aparecer acá.')}</div>`
 :`<div class="statg st"><div class="glass stat"><div class="l">Inscriptos</div><div class="v">22</div></div><div class="glass stat"><div class="l">En riesgo</div><div class="v" style="color:var(--danger)">3</div></div><div class="glass stat"><div class="l">Asist. media</div><div class="v">86,4%</div></div></div><div class="glass card col"><input type="text" placeholder="Buscar por nombre o DNI" aria-label="Buscar"><div class="tw"><table><thead><tr><th>Alumno</th><th>DNI</th><th>Ausencias</th><th>Asistencia</th></tr></thead><tbody>${[['Acosta, Joaquín',1,'41.204.118',7,'70,8%'],['Benítez, Lucía',0,'42.115.903',1,'95,8%'],['Cabrera, Julieta',0,'40.872.331',0,'100%']].map(r=>`<tr><td><b style="font-weight:600">${r[0]}</b>${r[1]?'<br>'+tag('danger','En riesgo'):''}</td><td class="muted">${r[2]}</td><td class="num">${r[3]}</td><td class="num">${r[4]}</td></tr>`).join('')}</tbody></table></div></div>`;
 return `<div class="col" style="gap:6px"><div class="crumb">${crumbBase.replace('data-go="roster"','')}</div><div class="row sp head"><h1>Inscriptos y asistencia</h1><button class="btn out" data-go="list">${ico}Avisos y lectura</button></div><div class="muted">${SECTION}</div></div>${body}`}
function readCell(a){if(a.prog)return `<span class="muted">Se calcula al enviar</span>`;if(!a.trk)return `<span class="tip" tabindex="0" data-tip="Se envió antes del acuse de lectura">${tag('neutral','Sin registro')}</span>`;const p=Math.round(a.r/a.n*100);return `<div class="rd" role="img" aria-label="Lo abrieron ${a.r} de ${a.n}"><div class="bar ${a.r===a.n?'ok':''}"><i style="width:${p}%"></i></div><span class="num">${a.r} de ${a.n}</span></div>`}
function listView(){const head=`<div class="col" style="gap:6px"><div class="crumb"><a data-go="roster">Inscriptos y asistencia</a>›<b>Avisos</b></div><h1>Avisos de la comisión</h1><div class="muted">${SECTION}</div></div>`;
 if(STATE==='loading')return head+`<div class="glass card" aria-busy="true" aria-label="Cargando">${sk(6)}</div>`;
 if(STATE==='error')return head+errBox;
 if(STATE==='empty')return head+`<div class="glass card">${empty('📣','Esta comisión todavía no tiene avisos','Los avisos los crea el docente de la comisión.')}</div>`;
 const rows=AV.map(a=>{const link=(a.trk&&!a.prog)?`<button class="lnk" data-go="detail" data-id="${a.id}" aria-label="Quién lo abrió de ${esc(a.t)}">Quién lo abrió ›</button>`:'<span class="muted">—</span>';
  return `<tr ${(a.trk&&!a.prog)?`class="click" data-go="detail" data-id="${a.id}"`:''}><td><b style="font-weight:600">${esc(a.t)}</b> ${a.urg?tag('danger','Urgente'):''}</td><td data-l="Estado">${a.prog?tag('accent','Programado'):a.venc?tag('neutral','Vencido'):tag('success','Enviado')}</td><td data-l="${a.prog?'Se envía':'Envío'}" class="muted num">${a.sent}</td><td data-l="Lo abrieron">${readCell(a)}</td><td>${link}</td></tr>`}).join('');
 return head+`<div class="glass card col st"><div class="fine">Horarios en UTC−3 · "Lo abrieron" marca cuándo se abrió el aviso en Novedades</div><div class="tw"><table class="rt"><thead><tr><th>Aviso</th><th>Estado</th><th>Envío</th><th>Lo abrieron</th><th><span class="sr" style="position:absolute;left:-9999px">Acción</span></th></tr></thead><tbody>${rows}</tbody></table></div></div>`}
function detailView(){const a=AV.find(x=>x.id===CUR);const head=`<div class="col" style="gap:6px"><div class="crumb"><a data-go="roster">Inscriptos y asistencia</a>›<a data-go="list">Avisos</a>›<b>Quién lo abrió</b></div><h1>${esc(a.t)}</h1><div class="muted">${SECTION}</div><div class="muted">Enviado ${a.sent} · ${a.r} de ${a.n} lo abrieron</div></div>`;
 if(STATE==='loading')return head+`<div class="glass card" aria-busy="true" aria-label="Cargando">${sk(7)}</div>`;
 if(STATE==='error')return head+`<div class="glass card">${empty('⚠️','No pudimos cargar quién lo abrió','Revisá tu conexión e intentá de nuevo.','<button class="btn out" data-act="retry">Reintentar</button>')}</div>`;
 if(STATE==='empty')return head+`<div class="glass card">${empty('👥','Este aviso no tuvo destinatarios','No había alumnos inscriptos cuando se envió.')}</div>`;
 const un=unreadOf(CUR),rd=readOf(CUR);let list=(TAB==='unread'?un:rd).filter(x=>!Q||(x.n+x.f).toLowerCase().includes(Q.toLowerCase())).sort((p,q)=>p.n.localeCompare(q.n));
 const per=10,pages=Math.max(1,Math.ceil(list.length/per));PG=Math.min(PG,pages-1);const pg=list.slice(PG*per,PG*per+per);
 const body=!list.length?(Q?empty('🔎','Sin resultados','Probá con otra búsqueda.'):TAB==='unread'?empty('✅','Lo abrieron todos','Ya no queda nadie sin abrirlo.'):empty('⏳','Todavía nadie lo abrió','Puede tardar un rato en registrarse.')):
 `<div class="tw"><table class="rt"><thead><tr><th>Alumno</th><th>Legajo</th>${TAB==='read'?'<th>Lo abrió</th>':''}</tr></thead><tbody>${pg.map(x=>`<tr><td data-l="Alumno"><a class="lnk" style="font-weight:600;min-height:32px" data-toast="Abre la ficha de ${esc(x.n)}">${esc(x.n)}</a></td><td data-l="Legajo" class="muted num">${x.f}</td>${TAB==='read'?`<td data-l="Lo abrió" class="muted num">${x.at}</td>`:''}</tr>`).join('')}</tbody></table></div>${pages>1?`<div class="pager"><button class="btn out" data-pg="-1" ${PG===0?'disabled':''}>‹ Anterior</button><span class="muted">Página ${PG+1} de ${pages}</span><button class="btn out" data-pg="1" ${PG>=pages-1?'disabled':''}>Siguiente ›</button></div>`:''}`;
 return head+`<div class="glass card col st"><div id="tabs"></div><input type="text" id="q" placeholder="Buscar por nombre o legajo" aria-label="Buscar" value="${esc(Q)}"><div id="lst" role="tabpanel" aria-live="polite" aria-labelledby="tab-${TAB}">${body}</div><div class="fine">Horarios en UTC−3</div></div>`}
function redo(){const v=$('#view');v.innerHTML=V==='roster'?rosterView():V==='list'?listView():detailView();
 if(V==='detail'&&STATE==='data'){const a=AV.find(x=>x.id===CUR);seg($('#tabs'),[['unread',`Sin abrir<span class="cnt">${unreadOf(CUR).length}</span>`],['read',`Lo abrieron<span class="cnt">${readOf(CUR).length}</span>`]],TAB,t=>{TAB=t;PG=0;redo()},true);
  const q=$('#q');q.oninput=e=>{Q=e.target.value;PG=0;const pos=q.selectionStart;redo();const n=$('#q');n.focus();n.setSelectionRange(pos,pos)};
  $$('[data-pg]').forEach(b=>b.onclick=()=>{PG+=+b.dataset.pg;redo()})}}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',()=>{shell();redo()});else{shell();redo()}
</script>
</body></html>

```
