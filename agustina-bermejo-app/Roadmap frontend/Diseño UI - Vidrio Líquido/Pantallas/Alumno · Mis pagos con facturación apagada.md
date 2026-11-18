---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Alumno · Mis pagos con facturación apagada
rol: Alumno
archivo original: pagos-sin-facturacion.html
artifact: https://claude.ai/artifact/KrVmvomqjnhqnKJB3Zy75H
diseño: Dirección B (Épica 26, tokens de tokens-b.css)
estado: mockup aprobado por Gabriel el 14-nov-2026 con un cambio: el ítem «Pagos» se OCULTA del menú del alumno cuando la facturación está apagada (el mockup lo mostraba visible con toggle)
---

# Alumno · Mis pagos con facturación apagada

Estado de /alumno/pagos con billing en OFF: estado vacío honesto, sin deuda, cuotas ni «Al día». Depende de consumir GET /me/modules (existe, el front no lo usa); un 404 no debe leerse como apagado. Decisión pendiente de Gabriel: ítem Pagos visible u oculto. Requiere dato nuevo: contacto de administración (por eso no hay botón). Efecto colateral: la card «Estado de cuenta» de Inicio debe desaparecer con billing OFF (hoy afirma «No tenés saldo pendiente»). MIRROR no está diseñado.

## Componentes a usar
- `PageContainer`, `EmptyState`, `Skeleton`, `Button outline`, superficie de card B.
- No usa `DataTable`, `Tabs` ni `AmountBreakdown`: se sacan con el módulo apagado.
- Componente nuevo: ninguno; hook nuevo `useMyModules` sobre `/me/modules`.

## Revisión ux-advisor
Previa (incorporado): una sola barra de progreso y sin cards KPI duplicadas; acordeón por materia (un curso puede tener varias); 3 KPIs en grilla compacta; riesgo de quedar libre con patrón success/warning/danger y sin usar el acento; lista de espera con un único estado vacío; Pagos sin lista de inscripciones, sin buscador y sin botón de contacto inventado; toggle de ítem Pagos en el menú.
Final (incorporado): asistencia calculada desde una sola fuente (ausentes / clases); sin tooltips para información clave (texto visible en Pagos y en el avance); se conserva scroll y foco al abrir una materia; aria-controls y tabindex en tablas.
Descartado o diferido: copiar el shell B completo (salta al contenido, trampa de foco, toggle de tema): se deja como deuda del mock, el shell real ya lo resuelve; tabla con "Ver todas" y color del pill de nota según aprobación: se resuelven al implementar. Tampoco se pudo renderizar en navegador: la revisión fue por código.

## Código fuente

```html
<title>Mis pagos sin facturación</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap">
<style>:root{
--bg1:oklch(97.3% 0.003 265);--surface:oklch(100% 0 0);--table-head:oklch(96% 0.005 258);--border:oklch(92.1% 0.009 265);
--ink:oklch(23.3% 0.024 274);--ink-soft:oklch(44.8% 0.034 270);--ink-faint:oklch(51.5% 0.033 270);
--accent:oklch(50.2% 0.092 226);--accent-soft:oklch(94.8% 0.018 218);--on-accent:oklch(100% 0 0);
--success:oklch(51.8% 0.110 158);--success-bg:oklch(95.2% 0.022 160);--success-ink:oklch(40.8% 0.082 160);
--warning:oklch(56.5% 0.126 65);--warning-bg:oklch(95.8% 0.038 85);--warning-ink:oklch(45.4% 0.100 68);
--danger:oklch(54.3% 0.174 30);--danger-bg:oklch(93.9% 0.025 27);--danger-ink:oklch(49.0% 0.160 30);
--neutral-bg:oklch(94.2% 0.007 261);--neutral-ink:oklch(43.3% 0.032 271);--dialog-bg:var(--surface);
--sh-overlay:0 8px 24px -8px oklch(23% 0.024 274 / 0.18);--row-hover:oklch(96.5% 0.006 258);--overlay-bg:oklch(23.3% 0.024 274 / 0.45);
--r-control:0.5rem;--r-card:0.75rem;--r-dialog:1rem;--nav-indicator-bg:var(--accent-soft);--nav-active-fg:var(--accent);
--font-h:'Sora','Manrope',system-ui,sans-serif;--font-b:'Manrope',system-ui,sans-serif;color-scheme:light}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){
--bg1:oklch(19.2% 0.015 272);--surface:oklch(23.2% 0.020 272);--table-head:oklch(27.0% 0.023 270);--border:oklch(32.6% 0.026 270);
--ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
--accent:oklch(76.9% 0.104 218);--accent-soft:oklch(30.0% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
--success:oklch(76.1% 0.135 157);--success-bg:oklch(28.3% 0.045 154);--success-ink:var(--success);
--warning:oklch(79.4% 0.134 81);--warning-bg:oklch(29.1% 0.041 85);--warning-ink:var(--warning);
--danger:oklch(74.0% 0.126 28);--danger-bg:oklch(27.0% 0.046 27);--danger-ink:var(--danger);
--neutral-bg:oklch(28.6% 0.023 271);--neutral-ink:oklch(78.7% 0.023 272);--dialog-bg:oklch(26.0% 0.021 272);
--sh-overlay:0 8px 24px -8px rgb(0 0 0 / 0.5);--row-hover:oklch(26.0% 0.021 271);--overlay-bg:oklch(0% 0 0 / 0.6);color-scheme:dark}}
:root[data-theme='dark']{
--bg1:oklch(19.2% 0.015 272);--surface:oklch(23.2% 0.020 272);--table-head:oklch(27.0% 0.023 270);--border:oklch(32.6% 0.026 270);
--ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
--accent:oklch(76.9% 0.104 218);--accent-soft:oklch(30.0% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
--success:oklch(76.1% 0.135 157);--success-bg:oklch(28.3% 0.045 154);--success-ink:var(--success);
--warning:oklch(79.4% 0.134 81);--warning-bg:oklch(29.1% 0.041 85);--warning-ink:var(--warning);
--danger:oklch(74.0% 0.126 28);--danger-bg:oklch(27.0% 0.046 27);--danger-ink:var(--danger);
--neutral-bg:oklch(28.6% 0.023 271);--neutral-ink:oklch(78.7% 0.023 272);--dialog-bg:oklch(26.0% 0.021 272);
--sh-overlay:0 8px 24px -8px rgb(0 0 0 / 0.5);--row-hover:oklch(26.0% 0.021 271);--overlay-bg:oklch(0% 0 0 / 0.6);color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:var(--bg1);color:var(--ink);font-family:var(--font-b);font-size:14px;line-height:1.45;padding-block:12px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
button{font:inherit;color:inherit;cursor:pointer}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
svg.i{width:18px;height:18px;flex:none;fill:none;stroke:currentColor;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
.tools{display:flex;flex-wrap:wrap;gap:8px 20px;align-items:center;max-width:1440px;margin:0 auto 10px;padding:10px 14px;border:1px dashed var(--border);border-radius:var(--r-card);color:var(--ink-faint);font-size:12px}
.tools b{text-transform:uppercase;letter-spacing:.08em;font-size:11px;color:var(--ink-soft)}
.tg{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
.tg button{border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);padding:0 12px;min-height:36px;font-size:12.5px;font-weight:600;color:var(--ink-soft)}
.tg button[aria-pressed=true]{background:var(--accent);border-color:var(--accent);color:var(--on-accent)}
.frame{container-type:inline-size;container-name:app;position:relative;margin:0 auto;width:var(--w,100%);max-width:min(100%,1440px);height:clamp(620px,calc(100svh - 150px),900px);border:1px solid var(--border);border-radius:var(--r-card);overflow:clip;background:var(--bg1)}
.shell{display:flex;height:100%}
.side{display:none;flex-direction:column;width:248px;flex:none;background:var(--surface);border-right:1px solid var(--border);min-height:0}
@container app (min-width:1024px){.side{display:flex}}
.sb-top{padding:16px 16px 12px;flex:none}
.brand{display:flex;align-items:center;gap:10px}
.logo{width:36px;height:36px;border-radius:var(--r-control);background:var(--accent);color:var(--on-accent);display:grid;place-items:center;font-family:var(--font-h);font-weight:700;font-size:14px;flex:none}
.brand b{font-family:var(--font-h);font-size:14px;line-height:1.2;display:block}.brand small{color:var(--ink-faint);font-size:12px;display:block}
.nav{flex:1;min-height:0;overflow-y:auto;padding:4px 10px 10px;display:flex;flex-direction:column;gap:2px}
.it{position:relative;display:flex;align-items:center;gap:10px;width:100%;min-height:40px;padding:0 12px;border:0;border-radius:var(--r-control);background:transparent;color:var(--ink-soft);font-weight:500;font-size:13.5px;text-align:left;text-decoration:none}
.it:hover{background:var(--row-hover);color:var(--ink)}
.it[aria-current=page]{background:var(--nav-indicator-bg);color:var(--nav-active-fg);font-weight:700}
.it[aria-current=page]::before{content:"";position:absolute;left:0;top:8px;bottom:8px;width:3px;border-radius:0 3px 3px 0;background:var(--accent)}
.sb-foot{flex:none;border-top:1px solid var(--border);padding:8px 10px;display:flex;flex-direction:column;gap:2px}
.col{flex:1;min-width:0;display:flex;flex-direction:column;min-height:0}
.hd{flex:none;background:var(--surface);border-bottom:1px solid var(--border);padding-inline:12px}
.hd-in{max-width:1200px;margin:0 auto;height:64px;display:flex;align-items:center;justify-content:space-between;gap:10px}
.pt{font-family:var(--font-h);font-weight:700;font-size:15px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.hd-l{display:flex;align-items:center;gap:10px;min-width:0}.hd-r{display:flex;align-items:center;gap:8px}
.ib{position:relative;width:44px;height:44px;border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);display:grid;place-items:center;color:var(--ink)}
.ib:hover{background:var(--row-hover)}
.av{width:40px;height:40px;border-radius:var(--r-control);background:var(--accent-soft);color:var(--accent);display:grid;place-items:center;font-family:var(--font-h);font-weight:700;font-size:13px}
@container app (min-width:1024px){.burger,.pt{display:none}.hd{padding-inline:32px}}
main{flex:1;min-height:0;overflow-y:auto;padding:20px 16px}
@container app (min-width:640px){main{padding:24px 32px}}
.page{max-width:1200px;margin:0 auto;display:flex;flex-direction:column;gap:16px}
.crumb{display:flex;flex-wrap:wrap;gap:4px 6px;font-size:12.5px;color:var(--ink-faint)}.crumb a{color:var(--ink-soft);text-decoration:none}.crumb a:hover{color:var(--accent)}
h1{font-family:var(--font-h);font-size:22px;line-height:1.25;margin:0;text-wrap:balance}
h2{font-family:var(--font-h);font-size:14px;margin:0}
.sub{color:var(--ink-soft);margin:4px 0 0}
.card{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);min-width:0}
.pill{display:inline-flex;align-items:center;gap:6px;align-self:flex-start;border-radius:999px;padding:2px 10px;font-size:12px;font-weight:600;white-space:nowrap}
.pill.dot::before{content:"";width:6px;height:6px;border-radius:50%;background:currentColor}
.p-w{background:var(--warning-bg);color:var(--warning-ink)}.p-s{background:var(--success-bg);color:var(--success-ink)}.p-d{background:var(--danger-bg);color:var(--danger-ink)}.p-n{background:var(--neutral-bg);color:var(--neutral-ink)}
.tip{position:relative;display:inline-grid;place-items:center;width:22px;height:22px;border:0;background:none;color:var(--ink-faint);border-radius:50%;padding:0}
.tip:hover,.tip:focus-visible{color:var(--ink)}
.tip::after{content:attr(data-tip);position:absolute;z-index:20;left:50%;bottom:calc(100% + 6px);transform:translateX(-50%);width:max-content;max-width:min(16rem,70cqw);background:var(--dialog-bg);color:var(--ink);border:1px solid var(--border);border-radius:var(--r-control);box-shadow:var(--sh-overlay);padding:8px 10px;font-size:12px;font-weight:500;line-height:1.4;text-align:left;opacity:0;pointer-events:none;white-space:normal}
.tip:hover::after,.tip:focus-visible::after{opacity:1}
.empty{display:flex;flex-direction:column;align-items:center;text-align:center;gap:8px;padding:40px 20px}
.empty .ico{width:44px;height:44px;border-radius:var(--r-control);background:var(--neutral-bg);color:var(--ink-faint);display:grid;place-items:center}
.empty b{font-family:var(--font-h);font-size:15px}.empty p{margin:0;color:var(--ink-soft);max-width:48ch}
.btn{border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);min-height:40px;padding:0 16px;font-weight:600;margin-top:6px}.btn:hover{background:var(--row-hover)}
.sk{border-radius:var(--r-card);background:linear-gradient(90deg,var(--neutral-bg) 25%,var(--row-hover) 50%,var(--neutral-bg) 75%);background-size:200% 100%;animation:sh 1.4s linear infinite}
@keyframes sh{to{background-position:-200% 0}}
.notes{max-width:1440px;margin:12px auto 0;border:1px dashed var(--border);border-radius:var(--r-card);padding:12px 16px;color:var(--ink-soft);font-size:12.5px}
.notes b{color:var(--ink)}.notes ul{margin:6px 0 0;padding-left:18px}.notes li{margin:2px 0}
.scrim{position:absolute;inset:0;z-index:40;background:var(--overlay-bg)}
.drawer{position:absolute;z-index:41;top:0;bottom:0;left:0;width:18rem;max-width:80%;display:flex;flex-direction:column;background:var(--surface);border-right:1px solid var(--border);box-shadow:var(--sh-overlay)}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
.why{display:inline-flex;align-items:center;gap:2px;color:var(--ink-soft);font-weight:600;font-size:13px;margin-top:4px}
.mut{color:var(--ink-faint)!important;font-size:13px}
</style>
<div id="tb"></div><div class="frame" id="frame"></div>
<div class="notes"><b>Notas de diseño (fuera de la pantalla)</b><ul>
<li><b>Honestidad:</b> sin deuda, sin cuotas, sin «Al día». Se sacan la lista de inscripciones, el buscador y la columna de estado de pago (con billing OFF todo da 404 o «—»).</li>
<li><b>Requiere cambio en el front, no solo esta pantalla:</b> hoy Inicio muestra «No tenés saldo pendiente» con billing OFF (el 404 cae en la rama de éxito). La card «Estado de cuenta» de Inicio debe desaparecer con el módulo apagado.</li>
<li><b>Fuente de verdad del módulo:</b> <code>GET /me/modules</code> ya existe (<code>billing.mode</code> OFF/MIRROR/FULL) y el front no lo consume. Un 404 no debe interpretarse como «apagado»: es el estado de error con Reintentar.</li>
<li><b>Requiere dato nuevo:</b> contacto de administración (mail, teléfono o enlace). Hoy no hay un dato de contacto en la API; por eso no hay botón «Contactar».</li>
<li><b>Decisión pendiente de Gabriel:</b> ítem Pagos visible (esta pantalla alcanzable) u oculto con billing OFF y ruta viva por links viejos. MIRROR no está diseñado acá.</li></ul></div>

<script>const P={home:'M3 11l9-8 9 8M5 9.5V20h5v-6h4v6h5V9.5',book:'M4 5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2zM4 21V5M9 7h6',cap:'M2 9l10-5 10 5-10 5zM6 11.5V16c0 1.5 3 3 6 3s6-1.5 6-3v-4.5',card:'M3 6h18v12H3zM3 10h18M7 15h4',grid:'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z',gear:'M4 7h10M18 7h2M4 17h2M10 17h10M16 4v6M8 14v6',bell:'M6 16V11a6 6 0 0 1 12 0v5l2 2H4zM10 21h4',out:'M14 4h5v16h-5M10 8l-4 4 4 4M6 12h10',menu:'M4 7h16M4 12h16M4 17h16',x:'M6 6l12 12M18 6L6 18',info:'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M12 11v5M12 8h.01',chev:'M9 6l6 6-6 6',down:'M6 9l6 6 6-6',chk:'M5 12l5 5 9-10',wallet:'M3 7h16a2 2 0 0 1 2 2v9H5a2 2 0 0 1-2-2zM3 7l12-3v3M16 14h2',cal:'M4 6h16v14H4zM4 10h16M8 3v4M16 3v4',warn:'M12 3l10 18H2zM12 10v5M12 18h.01',clock:'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M12 7v5l3 2'};
const ic=n=>`<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="${P[n]}"/></svg>`;
const $=s=>document.querySelector(s);
function shellHTML(activeLabel,main,opts={}){
 const items=[['Inicio','home'],['Mis cursos','book'],['Mis carreras','cap'],['Pagos','card'],['Catálogo','grid']].filter(x=>!(x[0]==='Pagos'&&opts.hidePagos));
 const nav=a=>items.map(([l,i])=>`<a href="#" class="it" data-go="${l}"${l===activeLabel?' aria-current="page"':''}>${ic(i)}<span>${l}</span></a>`).join('');
 const foot=`<a href="#" class="it">${ic('gear')}<span>Opciones</span></a><a href="#" class="it">${ic('out')}<span>Cerrar sesión</span></a>`;
 const brand=`<div class="brand"><div class="logo">AB</div><div><b>Agustina Bermejo</b><small>Alumno</small></div></div>`;
 return `<div class="shell"><aside class="side" aria-label="Menú">${`<div class="sb-top">${brand}</div><nav class="nav">${nav()}</nav><div class="sb-foot">${foot}</div>`}</aside>
 <div class="col"><header class="hd"><div class="hd-in"><div class="hd-l"><button class="ib burger" id="burger" aria-label="Abrir menú" aria-expanded="${S.drawer}">${ic('menu')}</button><span class="pt">${activeLabel}</span></div>
 <div class="hd-r"><button class="ib" aria-label="Notificaciones">${ic('bell')}</button><div class="av" aria-label="Lucía Fernández">LF</div></div></div></header>
 <main id="main"><div class="page">${main}</div></main></div>
 ${S.drawer?`<div class="scrim" id="scrim"></div><div class="drawer" role="dialog" aria-label="Menú"><div class="sb-top" style="display:flex;justify-content:space-between">${brand}<button class="ib" id="xdr" aria-label="Cerrar menú" style="border:0">${ic('x')}</button></div><nav class="nav">${nav()}</nav><div class="sb-foot">${foot}</div></div>`:''}</div>`;
}
function dark(){return S.theme?S.theme==='dark':matchMedia('(prefers-color-scheme: dark)').matches}
function bindTools(render){
 document.addEventListener('click',e=>{
  const b=e.target.closest('[data-k]');
  if(b){S[b.dataset.k]=b.dataset.v==='true'?true:b.dataset.v==='false'?false:/^-?\d+$/.test(b.dataset.v)?Number(b.dataset.v):b.dataset.v;
   if(b.dataset.k==='theme')document.documentElement.setAttribute('data-theme',S.theme);
   if(b.dataset.k==='w')document.documentElement.style.setProperty('--w',b.dataset.v);
   render();return}
  if(e.target.closest('#burger')){S.drawer=true;render();$('#xdr')&&$('#xdr').focus();return}
  if(e.target.closest('#xdr')||e.target.closest('#scrim')){S.drawer=false;render();$('#burger')&&$('#burger').focus();return}
  const a=e.target.closest('a[href="#"]');if(a){e.preventDefault();if(a.dataset.go&&window.onGo)window.onGo(a.dataset.go)}
 });
 document.addEventListener('keydown',e=>{if(e.key==='Escape'&&S.drawer){S.drawer=false;render()}});
}
function toolbar(groups){return `<div class="tools" role="group" aria-label="Herramientas de revisión"><b>Revisión</b>${groups.map(g=>`<div class="tg" role="group" aria-label="${g.l}"><span>${g.l}</span>${g.o.map(([v,t])=>`<button type="button" data-k="${g.k}" data-v="${v}" aria-pressed="${String(S[g.k])===String(v)}">${t}</button>`).join('')}</div>`).join('')}</div>`}
const S={theme:null,w:'100%',mod:'OFF',hidePagos:false,drawer:false};
function body(){
 if(S.mod==='LOADING')return `<h1>Pagos</h1><div class="sk" style="height:220px"></div>`;
 if(S.mod==='ERROR')return `<h1>Pagos</h1><div class="card empty"><div class="ico">${ic('warn')}</div><b>No pudimos consultar tus pagos</b><p>Revisá tu conexión e intentá de nuevo.</p><button class="btn" data-k="mod" data-v="OFF">Reintentar</button></div>`;
 return `<h1>Pagos</h1>
 <div class="card empty" style="padding:56px 20px"><div class="ico">${ic('wallet')}</div>
  <b>Tus pagos no se gestionan desde la app</b>
  <p>Las cuotas y los pagos los coordinás directamente con la administración del instituto.</p>
  <p class="mut">El instituto todavía no activó la facturación en la app. Cuando lo haga, vas a ver acá tus cuotas, pagos y saldo.</p>
 </div>`}
function render(){
 $('#frame').innerHTML=shellHTML('Pagos',body(),{hidePagos:S.hidePagos});
 $('#tb').innerHTML=toolbar([{k:'mod',l:'Estado',o:[['OFF','Facturación apagada'],['LOADING','Consultando módulos'],['ERROR','Error al consultar']]},{k:'hidePagos',l:'Ítem Pagos en el menú',o:[['false','Visible'],['true','Oculto (recomendado por ux-advisor)']]},{k:'theme',l:'Tema',o:[['light','Claro'],['dark','Oscuro']]},{k:'w',l:'Ancho',o:[['100%','Escritorio'],['390px','Móvil 390']]}])}
bindTools(render);render();
</script>
```
