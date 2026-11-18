---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor y Administrativo · Legajo del alumno › Académico
rol: Preceptor
archivo original: Justificar-falta-directo.html
artifact: https://claude.ai/artifact/EPYF6nog87gpqDtfqM4cfK
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (7-nov, el usuario aprobó todos los mockups)
---

# Preceptor y Administrativo · Justificar falta directo (AT-4c)

Resuelve el frontend de AT-4c: `POST /attendance/{id}/justify` (solo PRECEPTOR y ADMINISTRATIVO tras AT-4a, PR #660). La acción vive en el Legajo del alumno › Académico (fila de materia expandible con las faltas); el Director ve la tabla en solo lectura (la matriz le deniega `justify`).

## Componentes a usar
`GlassCard`, `DataTable` con `renderExpanded`, `StatusPill`, `Tabs segmented`, `Dialog`, `Textarea`, `Button` (outline por fila, un solo gradient en el diálogo), `Skeleton`, `EmptyState`, `toast`. Componente nuevo de dominio: `JustificarFaltaDialog` en `features/attendance/components/` (no extender `ModalMotivo`).

## Revisión ux-advisor
- Incorporado: un solo Dialog (el sistema prohíbe wizards en modal) con impacto Hoy/Nuevo/Diferencia dentro; camino por legajo (alcanza a ambos roles sin tocar menú); Solicitudes de asistencia no cambia; sin campo de adjunto (el endpoint solo acepta una clave ya almacenada); columnas Estado y Plazo separadas; motivo de excepción solo fuera de plazo; contador único con presupuesto compartido de 500, sin maxlength mudo; "Dentro de plazo" en verde; nota de auditoría sin fondo rojo; Director en solo lectura.
- Descartado o pendiente: pestaña "Faltas" por comisión (segunda iteración); 409 que conserva el diálogo abierto; CTA sticky en móvil; tabla de impacto con asistencia % y riesgo (requiere que el backend los proyecte); estado vacío dentro del expandible; mejora del docente fuera del alcance de AT-4c (PR propio).

## Código fuente
```html
<meta charset="utf-8">
<title>Justificar falta directo</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700&display=swap">
<style>
*{box-sizing:border-box}
/* Layout: legajo del alumno (shell de staff) con tabla de materias expandible; dialogo unico de justificacion */
:root{--bg1: oklch(88% 0.02 240);--bg2: oklch(83% 0.035 255);--bg3: oklch(85% 0.035 200);--surface: oklch(96% 0.006 240 / 0.7);--border: oklch(80% 0.02 240 / 0.65);--ink: oklch(22% 0.035 260);--ink-soft: oklch(40% 0.03 260);--ink-faint: oklch(55% 0.025 260);--accent: oklch(46% 0.16 225);--accent-2: oklch(48% 0.15 292);--accent-soft: oklch(87% 0.05 225);--success: oklch(58% 0.13 155);--success-bg: oklch(88% 0.06 155);--warning: oklch(66% 0.15 78);--warning-bg: oklch(89% 0.07 78);--warning-ink: oklch(40% 0.1 78);--success-ink: oklch(36% 0.09 155);--danger: oklch(56% 0.17 25);--danger-bg: oklch(88% 0.07 25);--neutral-bg: oklch(87% 0.014 260);--neutral-ink: oklch(40% 0.01 260);--dialog-bg: oklch(97% 0.004 245);--shimmer-hi: oklch(99% 0.01 240 / 0.9);}
@media (prefers-color-scheme: dark){:root:not([data-theme='light']){color-scheme:dark;--bg1: oklch(20% 0.025 260);--bg2: oklch(16% 0.03 270);--bg3: oklch(18% 0.03 245);--surface: oklch(26% 0.02 260 / 0.55);--border: oklch(38% 0.02 260 / 0.55);--ink: oklch(95% 0.01 260);--ink-soft: oklch(80% 0.015 260);--ink-faint: oklch(60% 0.02 260);--accent: oklch(74% 0.13 225);--accent-2: oklch(76% 0.12 292);--accent-soft: oklch(30% 0.06 225);--success: oklch(70% 0.14 155);--success-bg: oklch(28% 0.06 155);--warning: oklch(76% 0.15 78);--warning-bg: oklch(30% 0.07 78);--warning-ink: oklch(82% 0.13 78);--success-ink: oklch(80% 0.14 155);--danger: oklch(70% 0.17 25);--danger-bg: oklch(30% 0.08 25);--neutral-bg: oklch(30% 0.012 260);--neutral-ink: oklch(78% 0.01 260);--shimmer-hi: oklch(50% 0.02 260 / 0.9);--dialog-bg: oklch(24% 0.022 260);}}
:root[data-theme='dark']{color-scheme:dark;--bg1: oklch(20% 0.025 260);--bg2: oklch(16% 0.03 270);--bg3: oklch(18% 0.03 245);--surface: oklch(26% 0.02 260 / 0.55);--border: oklch(38% 0.02 260 / 0.55);--ink: oklch(95% 0.01 260);--ink-soft: oklch(80% 0.015 260);--ink-faint: oklch(60% 0.02 260);--accent: oklch(74% 0.13 225);--accent-2: oklch(76% 0.12 292);--accent-soft: oklch(30% 0.06 225);--success: oklch(70% 0.14 155);--success-bg: oklch(28% 0.06 155);--warning: oklch(76% 0.15 78);--warning-bg: oklch(30% 0.07 78);--warning-ink: oklch(82% 0.13 78);--success-ink: oklch(80% 0.14 155);--danger: oklch(70% 0.17 25);--danger-bg: oklch(30% 0.08 25);--neutral-bg: oklch(30% 0.012 260);--neutral-ink: oklch(78% 0.01 260);--shimmer-hi: oklch(50% 0.02 260 / 0.9);--dialog-bg: oklch(24% 0.022 260);}
body{margin:0;font-family:'Manrope',system-ui,sans-serif;color:var(--ink);background:linear-gradient(135deg,var(--bg1),var(--bg2) 55%,var(--bg3));background-color:var(--bg1);min-height:100vh;background-attachment:fixed}
h1,h2,h3,.h{font-family:'Sora',system-ui,sans-serif;margin:0}
.app{display:flex;min-height:100vh}
.side{width:232px;flex:none;padding:16px 12px;display:flex;flex-direction:column;gap:4px;border-right:1px solid var(--border);background:var(--surface);backdrop-filter:blur(18px);position:sticky;top:0;height:100vh}
.logo{font-family:Sora;font-weight:700;font-size:15px;padding:6px 10px 14px}
.nav{display:flex;flex-direction:column;gap:2px;overflow:auto;min-height:0}
.nav a{display:flex;align-items:center;gap:10px;padding:9px 10px;border-radius:12px;font-size:13.5px;font-weight:600;color:var(--ink-soft);text-decoration:none}
.nav a i{width:15px;height:15px;border-radius:5px;border:2px solid currentColor;opacity:.7;flex:none}
.nav a.on{color:#fff;background:linear-gradient(135deg,var(--accent),var(--accent-2))}
.nav a:not(.on):hover{background:var(--accent-soft)}
.foot{margin-top:auto;padding:10px;border-top:1px solid var(--border);display:flex;flex-direction:column;gap:2px}
.foot b{font-size:13.5px}.foot span{font-size:12px;color:var(--ink-faint)}.foot a{margin-top:6px;font-size:13.5px;font-weight:600;color:var(--ink-soft);text-decoration:none;padding:6px 0}
.main{flex:1;min-width:0;display:flex;flex-direction:column}
.top{display:flex;align-items:center;gap:10px;padding:12px 24px;justify-content:flex-end}
.burger{display:none;margin-right:auto}
.content{padding:8px 24px 48px;max-width:1120px;width:100%;margin:0 auto;display:flex;flex-direction:column;gap:16px}
.glass{background:var(--surface);border:1px solid var(--border);border-radius:20px;backdrop-filter:blur(18px);box-shadow:0 1px 0 oklch(100% 0 0 / .25) inset,0 8px 24px oklch(20% .03 260 / .08)}
.p{padding:16px}
.btn{font:600 13.5px Manrope;border-radius:12px;padding:9px 16px;border:1px solid transparent;cursor:pointer;color:var(--ink);background:var(--neutral-bg);transition:transform .15s,box-shadow .2s}
.btn:hover{transform:translateY(-1px)}
.btn.g{color:#fff;background:linear-gradient(135deg,var(--accent),var(--accent-2));box-shadow:0 6px 18px color-mix(in oklch,var(--accent) 40%,transparent)}
.btn.o{background:transparent;border-color:var(--border)}.btn.o:hover{background:var(--accent-soft)}
.btn.sm{padding:6px 12px;font-size:12.5px}
.btn:disabled{opacity:.5;cursor:not-allowed;transform:none}
.btn:focus-visible,input:focus-visible,select:focus-visible,textarea:focus-visible,a:focus-visible,button:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.pill{display:inline-flex;align-items:center;gap:6px;border-radius:999px;padding:3px 10px;font-size:12px;font-weight:700;white-space:nowrap}
.pill.dot:before{content:'';width:6px;height:6px;border-radius:50%;background:currentColor}
.t-success{background:var(--success-bg);color:var(--success-ink)}.t-warning{background:var(--warning-bg);color:var(--warning-ink)}.t-danger{background:var(--danger-bg);color:var(--danger)}.t-neutral{background:var(--neutral-bg);color:var(--neutral-ink)}.t-accent{background:var(--accent-soft);color:var(--accent)}
.faint{color:var(--ink-faint)}.soft{color:var(--ink-soft)}.sm{font-size:12.5px}
.crumb{font-size:13px;color:var(--accent);font-weight:700;text-decoration:none}
.tabs{display:inline-flex;position:relative;padding:4px;border-radius:14px;background:var(--neutral-bg);gap:2px;max-width:100%;overflow-x:auto}
.tabs button{white-space:nowrap;border:0;background:transparent;font:600 13px Manrope;color:var(--ink-soft);padding:7px 14px;border-radius:10px;cursor:pointer;position:relative;z-index:1}
.tabs button.on{color:#fff}
.tabs .bg{position:absolute;top:4px;bottom:4px;border-radius:10px;background:linear-gradient(135deg,var(--accent),var(--accent-2));transition:left .25s,width .25s;z-index:0}
.tw{overflow-x:auto}
table{width:100%;border-collapse:collapse}
th{text-align:left;font-size:11.5px;text-transform:uppercase;letter-spacing:.04em;color:var(--ink-faint);padding:10px 14px;border-bottom:1px solid var(--border);white-space:nowrap}
td{padding:11px 14px;border-bottom:1px solid var(--border);font-size:13.5px;vertical-align:middle}
tbody tr.m:hover{background:var(--accent-soft)}
tr.m{cursor:pointer}
tr.x>td{padding:0;background:color-mix(in oklch,var(--neutral-bg) 35%,transparent)}
.inner{padding:6px 14px 14px 36px}
.inner table td,.inner table th{padding:9px 10px}
.chev{display:inline-block;transition:transform .2s;margin-right:8px;color:var(--ink-faint)}.open .chev{transform:rotate(90deg)}
.cards{display:none;flex-direction:column;gap:8px}
.fc{border:1px solid var(--border);border-radius:14px;padding:12px;display:flex;flex-direction:column;gap:8px}
.fc .r{display:flex;justify-content:space-between;gap:8px;align-items:center;flex-wrap:wrap}
label{font-size:12.5px;font-weight:700;color:var(--ink-soft);display:block;margin-bottom:5px}
input,select,textarea{width:100%;font:500 14px Manrope;color:var(--ink);background:var(--surface);border:1px solid var(--border);border-radius:12px;padding:9px 12px}
textarea{resize:vertical;min-height:72px}
.cnt{display:flex;justify-content:space-between;font-size:12px;color:var(--ink-faint);margin-top:4px}.cnt.bad{color:var(--danger)}
.overlay{position:fixed;inset:0;background:oklch(10% .02 260 / .55);display:none;align-items:center;justify-content:center;z-index:50;padding:16px}
.overlay.open{display:flex}
.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:20px;padding:22px;max-width:480px;width:100%;max-height:calc(100vh - 32px);overflow:auto;animation:pop .22s;display:flex;flex-direction:column;gap:12px}
.dlg>*{flex:none}.dlg h3{font-size:17px}.acts{display:flex;justify-content:flex-end;gap:8px;flex-wrap:wrap}
.imp{border:1px solid var(--border);border-radius:14px;overflow:hidden}.imp th,.imp td{padding:8px 12px;font-size:13px}.imp td:last-child{font-weight:700}
.note{border-radius:14px;padding:10px 14px;font-size:13px;background:var(--accent-soft)}
.note.w{background:var(--warning-bg);color:var(--warning-ink)}.note.d{background:var(--danger-bg);color:var(--danger)}
@keyframes pop{from{transform:scale(.94);opacity:0}to{transform:none;opacity:1}}
@keyframes sh{to{background-position:-200% 0}}
.skel{height:48px;border-radius:14px;background:linear-gradient(90deg,var(--neutral-bg),var(--shimmer-hi),var(--neutral-bg));background-size:200% 100%;animation:sh 1.4s infinite}
.toast{position:fixed;bottom:20px;right:20px;background:var(--dialog-bg);border:1px solid var(--border);border-left:4px solid var(--success);border-radius:14px;padding:12px 16px;font-size:13.5px;font-weight:600;animation:pop .25s;z-index:60;max-width:calc(100% - 40px)}
.empty{text-align:center;padding:24px 12px;color:var(--ink-soft)}.empty b{display:block;font-family:Sora;color:var(--ink);margin-bottom:4px}
.mock{display:flex;align-items:center;gap:10px;flex-wrap:wrap;font-size:12px;color:var(--ink-faint);border:1px dashed var(--border);border-radius:14px;padding:8px 12px}
.mock select{width:auto;padding:5px 10px;font-size:12.5px}
.todo{display:inline-block;font-size:11px;font-weight:700;border:1px dashed var(--warning);color:var(--warning-ink);border-radius:8px;padding:1px 7px}
.bd{display:none}.drawer{display:none}
.grid2{display:grid;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));gap:10px}
@media (max-width:820px){
 .side{display:none}.burger{display:inline-flex}.top{padding:10px max(16px,env(safe-area-inset-right,0px)) 10px max(16px,env(safe-area-inset-left,0px))}
 .content{padding:4px max(16px,env(safe-area-inset-right,0px)) 40px max(16px,env(safe-area-inset-left,0px))}
 .bd.open{display:block;position:fixed;inset:0;background:oklch(10% .02 260 / .6);z-index:40}
 .drawer.open{display:flex;position:fixed;top:0;bottom:0;left:0;width:78%;max-width:300px;z-index:41;flex-direction:column;gap:4px;padding:16px 12px;background:var(--dialog-bg);border-right:1px solid var(--border);animation:slide .22s}
 .drawer .nav a.on{color:#fff}
 .inner{padding:6px 10px 12px}.inner .dt{display:none}.cards{display:flex}
 .dlg{padding:18px}.acts .btn{flex:1}
 .hide-m{display:none}.tabs{display:flex}.tabs button{flex:1;padding:7px 6px;font-size:12.5px}
}
@keyframes slide{from{transform:translateX(-100%)}to{transform:none}}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style>
<div class="app"><aside class="side" id="side"></aside>
<div class="bd" id="bd"></div><div class="drawer" id="drawer"></div>
<div class="main"><div class="top"><button class="btn o sm burger" id="burger" aria-label="Abrir menú">☰ Menú</button><button class="btn o sm" id="theme">Modo oscuro</button></div>
<main class="content" id="root"></main></div></div>
<div class="overlay" id="ov"><div class="dlg" id="dlg" role="dialog" aria-modal="true"></div></div>
<script>
const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const NAV={Preceptor:['Inicio','Alumnos','Oferta académica','Mesas de examen','Solicitudes de asistencia','Períodos'],Administrativo:['Inicio','Alumnos','Personal','Facturación','Descuentos','Recordatorios de pago','Emisión mensual','Aprobaciones','Financiero','Constancias','Solicitudes de asistencia','Banco de materias','Períodos']};
const USER={Director:['Marina Díaz','Directora'],Preceptor:['Ana Ruiz','Preceptora'],Administrativo:['Carlos Benítez','Administrativo']};
const HOY='09/11/2026';
let S={rol:'Preceptor',est:'datos',res:'ok',vista:'staff',open:{h:true,c:false},mat:'h'};
const F={h:[
 {id:41,d:'05/11',st:'A',dl:'12/11',left:3},
 {id:40,d:'29/10',st:'A',dl:'05/11',left:0},
 {id:39,d:'22/10',st:'JP',by:'Prof. Lucía Ferreyra',dl:'29/10',left:0},
 {id:38,d:'15/10',st:'J',by:'Ana Ruiz'},
 {id:37,d:'08/10',st:'A',rej:'El certificado no tiene fecha ni sello.',dl:'15/10',left:0}],
 c:[{id:52,d:'03/11',st:'A',dl:'10/11',left:1},{id:51,d:'27/10',st:'J',by:'Carlos Benítez'}]};
const MAT={h:{n:'Historia del Arte · Comisión A',max:6},c:{n:'Taller de Cerámica · Comisión B',max:5}};
const ST={A:['Ausente','danger'],JP:['Justificación pendiente','accent'],J:['Justificada','success']};
const cnt=k=>F[k].filter(f=>f.st!=='J').length;
function pill(t,tone,dot){return `<span class="pill t-${tone}${dot?' dot':''}">${t}</span>`}
function estado(f){return f.st==='A'&&f.rej?pill('Justificación rechazada','danger'):pill(ST[f.st][0],ST[f.st][1])}
function plazo(f){if(f.st==='J')return `<span class="faint">Por ${f.by}</span>`;if(f.st==='JP')return `<span class="faint">Cargó ${f.by}</span>`;
 return f.left>0?`<span style="color:var(--${f.left<=2?'warning-ink':'ink-soft'});font-weight:700">Quedan ${f.left} ${f.left>1?'días hábiles':'día hábil'}</span> <span class="faint">· hasta ${f.dl}</span>`:`<span style="color:var(--danger);font-weight:700">Vencido el ${f.dl}</span>`}
function accion(f,k){const lab=`Justificar la falta del ${f.d} de Valentina Suárez`;
 if(S.rol==='Director')return '<span class="faint sm">Solo lectura</span>';
 if(f.st==='J')return `<span class="faint sm">Sin acción</span>`;
 if(f.st==='JP')return `<a class="btn o sm" href="#" style="text-decoration:none;display:inline-block" onclick="toast('Abre Solicitudes de asistencia, pestaña Justificaciones','accent');return false">Revisar solicitud</a>`;
 return `<button class="btn o sm" aria-label="${lab}" onclick="event.stopPropagation();openDlg('${k}',${f.id})">Justificar</button>`}
function rowsT(k){return `<div class="dt tw"><table><thead><tr><th>Clase</th><th>Estado</th><th>Plazo</th><th></th></tr></thead><tbody>${F[k].map(f=>`<tr><td><b>${f.d}</b></td><td>${estado(f)}${f.rej?`<div class="faint sm" style="margin-top:4px">Motivo del rechazo: ${f.rej}</div>`:''}</td><td>${plazo(f)}</td><td style="text-align:right">${accion(f,k)}</td></tr>`).join('')}</tbody></table></div>
<div class="cards">${F[k].map(f=>`<div class="fc"><div class="r"><b>Clase del ${f.d}</b>${estado(f)}</div>${f.rej?`<div class="faint sm">Motivo del rechazo: ${f.rej}</div>`:''}<div class="sm">${plazo(f)}</div><div>${accion(f,k)}</div></div>`).join('')}</div>`}
function matRow(k){const o=S.open[k],n=cnt(k);return `<tr class="m ${o?'open':''}" data-k="${k}" tabindex="0" role="button" aria-expanded="${o}"><td><span class="chev">▸</span><b>${MAT[k].n}</b></td><td>${n} sin justificar</td><td class="hide-m">${k==='h'?'78%':'84%'}</td><td class="hide-m">${pill(k==='h'?'Queda 1 falta':'Sin riesgo',k==='h'?'warning':'success')}</td></tr>${o?`<tr class="x"><td colspan="4"><div class="inner">${rowsT(k)}</div></td></tr>`:''}`}
function body(){
 if(S.vista==='docente')return docente();
 if(S.est==='carga')return `<div class="glass p" style="display:flex;flex-direction:column;gap:10px" aria-busy="true"><div class="skel"></div><div class="skel"></div><div class="skel"></div></div>`;
 if(S.est==='error')return `<div class="glass p empty"><b>No pudimos cargar la asistencia</b>Revisá tu conexión y probá de nuevo.<div style="margin-top:12px"><button class="btn o" onclick="S.est='datos';draw()">Reintentar</button></div></div>`;
 if(S.est==='vacio')return `<div class="glass p empty"><b>Sin cursadas con asistencia</b>Cuando Valentina curse una materia, sus faltas aparecen acá.</div>`;
 return `${S.rol==='Director'?'':`<div class="note">Justificar acá deja la falta como <b>Justificada</b> sin pasar por aprobación. Si el docente cargó un comprobante, se resuelve en Solicitudes de asistencia.</div>`}
 <div class="glass tw"><table><thead><tr><th>Materia</th><th>Faltas</th><th class="hide-m">Asistencia</th><th class="hide-m">Riesgo</th></tr></thead><tbody>${matRow('h')}${matRow('c')}</tbody></table></div>`}
function docente(){return `<div class="mock"><b>Vista del docente</b> Detalle de asistencia en Tomar asistencia <span class="todo">propuesta mínima, ver pregunta 4</span></div>
<div class="glass p" style="max-width:480px;display:flex;flex-direction:column;gap:10px"><div class="h" style="font-size:16px;font-weight:600">Detalle de asistencia</div><div class="soft sm">Valentina Suárez · clase del 08/10</div>
<div>${pill('Justificación rechazada','danger')}</div>
<div class="note d"><b>Motivo del rechazo</b><br>El certificado no tiene fecha ni sello.<div class="sm" style="margin-top:4px">Ana Ruiz · 12/10</div></div>
<div class="note w">El plazo para volver a presentar venció el 15/10. Solo Preceptoría puede justificar esta falta como excepción.</div>
<div class="acts"><button class="btn o" disabled title="Plazo vencido">Volver a presentar</button></div></div>
<div class="sm soft">Hoy el docente ve la falta otra vez como Ausente sin saber por qué. El alumno ya recibe el motivo; el dato <code>justificationRejectionReason</code> existe en AttendanceResponse pero no en las celdas del historial.</div>`}
function draw(){
 const nav=NAV[S.rol==='Director'?'Preceptor':S.rol],u=USER[S.rol]||USER.Preceptor;
 const navH=`<nav class="nav" aria-label="Menú">${nav.map(n=>`<a href="#" class="${n==='Alumnos'?'on':''}"><i></i>${n}</a>`).join('')}</nav>`;
 const ft=`<div class="foot"><b>${u[0]}</b><span>${u[1]}</span><a href="#">Cerrar sesión</a></div>`;
 $('#side').innerHTML=`<div class="logo">Instituto · ${S.rol}</div>${navH}${ft}`;
 $('#drawer').innerHTML=`<div style="display:flex;justify-content:space-between;align-items:center"><div class="logo" style="padding-bottom:6px">Instituto · ${S.rol}</div><button class="btn o sm" id="xd" aria-label="Cerrar menú">✕</button></div>${navH}${ft}`;
 $('#xd').onclick=closeD;
 $('#root').innerHTML=`<div class="mock"><b>Maqueta</b> rol <select id="rol" aria-label="Rol"><option>Preceptor</option><option>Administrativo</option><option>Director</option></select> estado <select id="est" aria-label="Estado"><option value="datos">Con datos</option><option value="carga">Cargando</option><option value="vacio">Vacío</option><option value="error">Error</option></select> vista <select id="vis" aria-label="Vista"><option value="staff">Legajo (staff)</option><option value="docente">Docente: rechazada</option></select> al confirmar <select id="res" aria-label="Resultado"><option value="ok">Éxito</option><option value="409">409 ya cambió</option><option value="400">400 límite</option><option value="500">Error de red</option></select></div>
 <a class="crumb" href="#">← Volver a Alumnos</a>
 <div><h1 style="font-size:24px">Valentina Suárez</h1><div class="soft" style="font-size:14px">DNI 41.256.803 · Tecnicatura en Artes Visuales</div></div>
 <div class="tabs" id="lt" role="tablist"><button>Datos</button><button class="on">Académico</button><button>Finanzas</button><button>Documentos</button></div>
 ${body()}`;
 $('#rol').value=S.rol;$('#est').value=S.est;$('#vis').value=S.vista;$('#res').value=S.res;
 $('#rol').onchange=e=>{S.rol=e.target.value;draw()};$('#est').onchange=e=>{S.est=e.target.value;draw()};$('#vis').onchange=e=>{S.vista=e.target.value;draw()};$('#res').onchange=e=>{S.res=e.target.value};
 $$('tr.m').forEach(r=>{const t=()=>{S.open[r.dataset.k]=!S.open[r.dataset.k];draw()};r.onclick=t;r.onkeydown=e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();t()}}});
 const lt=$('#lt'),bg=document.createElement('span');bg.className='bg';lt.prepend(bg);const on=$('button.on',lt);const mv=()=>{bg.style.left=on.offsetLeft+'px';bg.style.width=on.offsetWidth+'px'};mv();document.fonts&&document.fonts.ready.then(mv);addEventListener('resize',mv);
}
function toast(t,tone){const e=document.createElement('div');e.className='toast';e.style.borderLeftColor='var(--'+(tone||'success')+')';e.textContent=t;document.body.appendChild(e);setTimeout(()=>e.remove(),4500)}
function openD(){$('#drawer').classList.add('open');$('#bd').classList.add('open')}
function closeD(){$('#drawer').classList.remove('open');$('#bd').classList.remove('open')}
$('#burger').onclick=openD;$('#bd').onclick=closeD;
(function(){const r=document.documentElement,b=$('#theme');const dk=()=>r.dataset.theme?r.dataset.theme==='dark':matchMedia('(prefers-color-scheme: dark)').matches;const lab=()=>b.textContent=dk()?'Modo claro':'Modo oscuro';b.onclick=()=>{r.dataset.theme=dk()?'light':'dark';lab()};lab()})();
/* diálogo */
let D=null;
function closeDlg(){$('#ov').classList.remove('open');D=null}
$('#ov').onclick=e=>{if(e.target.id==='ov')closeDlg()};
document.addEventListener('keydown',e=>{if(e.key==='Escape'){closeDlg();closeD()}});
function openDlg(k,id){const f=F[k].find(x=>x.id===id);D={k,f,mot:'',exc:'',busy:false,err:''};renderDlg();$('#ov').classList.add('open');setTimeout(()=>$('#mot').focus(),30)}
const MAX=500,venc=()=>D.f.left<=0;
function renderDlg(){const f=D.f,v=venc(),hoyF=cnt(D.k)+0;
 const left=MAX-D.mot.length-D.exc.length,mm=MAX-D.exc.length,em=MAX-D.mot.length;
 const ok=D.mot.trim().length>=5&&(!v||D.exc.trim().length>=5)&&left>=0;
 $('#dlg').innerHTML=`<div><h3 id="dt">Justificar falta</h3><div class="soft sm">Valentina Suárez · ${MAT[D.k].n.split(' · ')[0]} · clase del ${f.d}</div></div>
 ${v?`<div class="note w"><b>Plazo vencido el ${f.dl}.</b> Podés justificarla como excepción: explicá por qué.</div>`:`<div class="soft sm">${pill('Dentro de plazo','success')} Quedan ${f.left} días hábiles, hasta el ${f.dl}.</div>`}
 ${f.rej?`<div class="note d">Justificación rechazada antes: ${f.rej}</div>`:''}
 <div><label for="mot">Motivo</label><textarea id="mot" placeholder="Ej.: Presentó certificado médico por gripe">${D.mot}</textarea></div>
 ${v?`<div><label for="exc">Motivo de la excepción</label><textarea id="exc" placeholder="Ej.: Entregó el certificado después del plazo por internación">${D.exc}</textarea></div>`:''}
 <div class="cnt ${left<0?'bad':''}" style="margin-top:-4px"><span aria-live="polite">Motivo ${D.mot.length} · Excepción ${D.exc.length} · máximo ${MAX} entre ambos</span><span>${left<0?'Te pasaste '+(-left):'Quedan '+left}</span></div>
 <div class="faint sm">Esta justificación queda sin adjunto: el comprobante lo carga el alumno o el docente.</div>
 <div class="imp"><table><thead><tr><th></th><th>Hoy</th><th>Nuevo</th><th>Diferencia</th></tr></thead><tbody>
 <tr><td>Estado</td><td>Ausente</td><td>Justificada</td><td></td></tr>
 <tr><td>Faltas computadas (materia)</td><td>${hoyF}</td><td>${hoyF-1}</td><td>−1</td></tr></tbody></table></div>
 <div class="note w">No se puede deshacer desde esta pantalla.</div><div class="faint sm">Queda registrado a nombre de ${USER[S.rol][0]}.</div>
 ${D.err?`<div class="note d" role="alert">${D.err}</div>`:''}
 <div class="acts"><button class="btn o" id="cx">Cancelar</button><button class="btn g" id="go" ${ok&&!D.busy?'':'disabled'}>${D.busy?'Justificando…':'Justificar falta'}</button></div>`;
 $('#mot').oninput=e=>{D.mot=e.target.value;keep('mot')};
 if(v)$('#exc').oninput=e=>{D.exc=e.target.value;keep('exc')};
 $('#cx').onclick=closeDlg;$('#go').onclick=confirmar}
function keep(id){const p=$('#'+id).selectionStart;renderDlg();const el=$('#'+id);el.focus();el.setSelectionRange(p,p)}
function confirmar(){D.busy=true;D.err='';renderDlg();
 setTimeout(()=>{const {k,f}=D;
  if(S.res==='ok'){f.st='J';f.by=USER[S.rol][0];closeDlg();draw();toast(`Falta del ${f.d} justificada`)}
  else if(S.res==='409'){f.st='JP';f.by='Prof. Lucía Ferreyra';closeDlg();draw();toast('Esta falta ya cambió de estado. Actualizamos la lista.','warning')}
  else if(S.res==='400'){D.busy=false;D.err='Motivo y excepción juntos superan los 500 caracteres. Acortá el texto.';renderDlg()}
  else{D.busy=false;D.err='No pudimos justificar la falta. Revisá tu conexión y probá de nuevo.';renderDlg()}},900)}
draw();
</script>

```
