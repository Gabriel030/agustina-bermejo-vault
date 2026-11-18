---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor / Administrativo
rol: Preceptor
archivo original: Preceptor · Editar comisión.html
artifact: https://claude.ai/artifact/T8sb2rc4zkxV8qXPJMpCyG
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (Gabriel, 4-nov-2026)
---

# Preceptor · Editar comisión

Hoy no existe pantalla de edición de comisión (solo el alta inline del paso 3 de PreceptorNuevoCiclo). Entra por un botón "Editar" en cada fila de comisión de Oferta académica › Detalle de carrera/curso, junto a "Inscriptos": `.../oferta-academica/ciclos/:cicloId/comisiones/:id/editar`. Base visual: [[Preceptor-Director · Formulario de comisión con máximo de ausentismo]].

Vistas: Editar (paso 1), Confirmar (paso 2, tabla Hoy/Nuevo/Diferencia), Proponer cambio de aula u horario, Docentes. Estados: normal, con inscriptos y clases, pedido pendiente, pedido rechazado, inactiva, cargando, error. 1440 y 390 px, claro y oscuro.

## Backend (verificado)
- `PUT /program-sections/{id}` y `/course-sections/{id}` (PRECEPTOR y ADMINISTRATIVO; el DIRECTOR no): name, capacity, evaluationSchemeId, maxAbsencePercent (null = no cambiar; no se puede volver a "Sin límite"). `schedule` es texto legado: no se expone.
- Aula y horario: `POST /subject-sections/{id}/modification-request` (slots), aprobación del director; 409 SECTION_MODIFICATION_ALREADY_PENDING, 409 SECTION_SCHEDULE_CONFLICT, 400 SECTION_CAPACITY_EXCEEDS_CLASSROOM. Solo existe para materias de carrera (`subject-sections`); para cursos no hay endpoint equivalente.
- Docentes: `POST/DELETE /program-sections/{id}/instructors` (y course-sections); 409 INSTRUCTOR_ALREADY_ASSIGNED. Se aplican al instante.
- Desactivar/reactivar: `POST .../deactivate|activate`.

## Componentes a usar
- `PageContainer`, `Breadcrumb`, `GlassCard`, `Input`, `Select`, `AttendanceRegimeField` (con `lockUnlimited`), `Stepper`, `StatusPill`, `Button` (un solo gradient), `Dialog` (desactivar y quitar docente), `Skeleton`, `EmptyState`, `toast`, `InfoTip`.
- Tabla Hoy/Nuevo/Diferencia: generalizar `AmountDiffTable` (hoy solo Money) a texto, o variante nueva.
- Componente nuevo: vista "Proponer cambio de aula u horario" (editor de slots), porque ninguno cubre día + horas + aula con validación de cupo.
- Docentes: `Command`+`Popover` (combobox) en la versión real; el mockup usa un select simple.

## Revisión ux-advisor
- Incorporado (previa): docentes en vista propia con aviso "se aplica al instante" (un solo modelo de guardado por pantalla); botón de horario deshabilitado con cambios sin guardar; validación de cupo contra el aula en el cliente; `schedule` legado no expuesto; botón Editar no se renderiza para DIRECTOR.
- Incorporado (final): chip de inscriptos fijo al valor guardado; sin `aria-live` global; radios agrupados; Stepper visible desde el paso 1; aviso de esquema de evaluación; padding mobile; duplicado de docente por persona; candado del ausentismo en el subtítulo del radio.
- Descartado/diferido a la implementación: `InfoTip` y `RadioGroup` reales sustituyen los equivalentes del mockup; combobox con búsqueda de docentes.

## Cambio 4-nov: turno y nomenclatura (Gabriel)
- El TURNO es un campo estructurado propio (lista fija Mañana / Tarde / Noche), separado del nombre. El rango horario de cada turno es configurable por instituto (ej. Mañana 08:00-12:30, Tarde 13:30-18:00, Noche 18:30-22:30). Hoy el backend no tiene campo de turno.
- Las franjas de la comisión deben caer dentro del rango de su turno: el mockup avisa si el horario actual queda fuera al cambiar el turno (se resuelve con "Proponer cambio") y bloquea el pedido de horario fuera de franja. Al elegir aula se ve su disponibilidad en el día y la franja (libre / ocupada / chica).
- El NOMBRE es un identificador único por nomenclatura, de solo lectura en edición; en el alta solo se edita el sufijo final. Dos variantes lado a lado (vista "Nomenclatura A/B"): A `MAT1-2026C1-01` (<código materia>-<año><ciclo>-<número>) y B `MAT1-1C26-A` (con letra, máximo 26 por materia y ciclo).
- Backend a crear: campo turno y configuración de franjas por instituto, generación y unicidad del identificador, chequeo de franja contra turno.

## Preguntas abiertas
Ver el mensaje de entrega (permiso del director, validación de cupo en el PUT, vista previa del impacto, pedido de horario en cursos).

## Código fuente

```html
<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Editar comisión</title>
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
body{margin:0;font-family:var(--font-b);font-size:14px;color:var(--ink);background:var(--bg1);min-height:100vh;padding:16px max(16px,env(safe-area-inset-right,0px)) 72px max(16px,env(safe-area-inset-left,0px));background-image:radial-gradient(900px 500px at 10% 0%,var(--bg2),transparent 70%),radial-gradient(800px 500px at 100% 100%,var(--bg3),transparent 70%);background-attachment:fixed}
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
.iconbtn{border:1px solid var(--border);background:var(--field);border-radius:12px;min-width:44px;height:44px;padding:0 12px;cursor:pointer;font-weight:600}
.drawer-bg{display:none}
@media (max-width:860px){.shell{grid-template-columns:minmax(0,1fr)}.topbar{display:flex}.side{display:none;position:fixed;z-index:30;left:0;top:0;bottom:0;width:260px;height:auto;max-height:none;border-radius:0 22px 22px 0}
.side.open{display:flex}.drawer-bg.open{display:block;position:fixed;inset:0;z-index:20;background:oklch(10% 0.02 260 / .5)}}
main{min-width:0;display:flex;flex-direction:column;gap:16px;max-width:820px}
.crumb{display:flex;flex-wrap:wrap;gap:6px;align-items:center;font-size:12.5px;color:var(--ink-faint)}
.crumb a{color:var(--accent);font-weight:600;text-decoration:none}
.head{display:flex;justify-content:space-between;align-items:flex-start;gap:12px;flex-wrap:wrap}
.head h1{font-size:24px;letter-spacing:-.01em}
.sub{color:var(--ink-soft);margin:4px 0 0;font-size:13px}
.seg{display:inline-flex;background:var(--neutral-bg);border-radius:14px;padding:4px;gap:2px;flex-wrap:wrap}
.seg button{border:0;background:none;padding:7px 12px;border-radius:10px;font-weight:600;font-size:12.5px;color:var(--ink-soft);cursor:pointer}
.seg button[aria-pressed='true']{color:var(--on-accent);background:linear-gradient(135deg,var(--accent),var(--accent-2))}
.lbl{display:block;font-size:11px;font-weight:600;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint);margin-bottom:5px}
.inp,.sel{width:100%;border:1px solid var(--border);background:var(--field);border-radius:12px;padding:10px 13px;font-size:13.5px;min-height:44px;transition:border-color .25s}
.inp:hover,.sel:hover{border-color:var(--accent)}
.inp[aria-invalid='true'],.sel[aria-invalid='true']{border-color:var(--danger)}
.inp:disabled,.sel:disabled{background:var(--neutral-bg);color:var(--ink-soft);cursor:not-allowed}
.err{color:var(--danger);font-size:12.5px;margin-top:4px}
.btn{border:1px solid transparent;border-radius:12px;padding:10px 18px;min-height:44px;font-weight:600;font-size:13.5px;cursor:pointer;transition:transform .3s var(--ease),box-shadow .3s}
.btn:hover{transform:translateY(-2px)}
.btn.grad{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:var(--on-accent);box-shadow:0 8px 20px -8px var(--accent)}
.btn.out{background:var(--field);border-color:var(--border)}
.btn.dest{background:var(--danger-bg);color:var(--danger)}
.btn.sm{min-height:36px;padding:6px 12px;font-size:12.5px}
.btn:disabled{opacity:.5;cursor:not-allowed;transform:none}
.pill{display:inline-flex;align-items:center;gap:6px;padding:3px 10px;border-radius:99px;font-size:12px;font-weight:600;white-space:nowrap}
.pill.ok{background:var(--success-bg);color:var(--success-ink)}.pill.warn{background:var(--warning-bg);color:var(--warning-ink)}.pill.bad{background:var(--danger-bg);color:var(--danger)}.pill.neu{background:var(--neutral-bg);color:var(--neutral-ink)}.pill.acc{background:var(--accent-soft);color:var(--ink)}
.note{border-radius:12px;padding:10px 12px;font-size:12.5px;display:flex;gap:8px;align-items:flex-start}
.note.info{background:var(--accent-soft)}.note.warn{background:var(--warning-bg);color:var(--warning-ink)}.note.bad{background:var(--danger-bg);color:var(--danger)}.note.ok{background:var(--success-bg);color:var(--success-ink)}
.card{padding:20px;display:flex;flex-direction:column;gap:14px}
.card h2{font-size:15px}
.grid2{display:grid;grid-template-columns:1fr 1fr;gap:12px}
@media (max-width:560px){.grid2{grid-template-columns:1fr}}
.row{display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap}
.tip{position:relative;display:inline-block}
.tip>button{min-width:26px;height:26px;padding:0;border-radius:99px;border:1px solid var(--border);background:var(--field);font-size:12px;cursor:pointer}
.tip>span{position:absolute;z-index:6;left:0;top:32px;width:min(280px,72vw);background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:10px 12px;font-size:12.5px;box-shadow:0 12px 28px -8px oklch(10% 0.03 260 / .4);font-weight:400;text-transform:none;letter-spacing:0;color:var(--ink)}
.tip>span[hidden]{display:none}
.steps{display:flex;gap:10px;align-items:center;font-size:13px;font-weight:600;color:var(--ink-faint)}
.steps .s{display:flex;align-items:center;gap:8px}
.steps .n{width:26px;height:26px;border-radius:99px;display:grid;place-items:center;background:var(--neutral-bg);font-size:12px}
.steps .s.on{color:var(--ink)}.steps .s.on .n{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:var(--on-accent)}
.steps .s.done .n{background:var(--success-bg);color:var(--success-ink)}
.steps hr{flex:1;border:0;border-top:1px solid var(--border);margin:0;min-width:16px}
table{width:100%;border-collapse:collapse}
th{font-size:11px;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint);text-align:left;padding:8px 10px;border-bottom:1px solid var(--border)}
td{padding:11px 10px;border-bottom:1px solid var(--border);font-size:13.5px}
tbody tr:hover{background:var(--accent-soft)}
td.pos{color:var(--success-ink);font-weight:600}td.neg{color:var(--warning-ink);font-weight:600}
@media (max-width:600px){.stack thead{display:none}.stack tr{display:block;padding:10px 4px;border-bottom:1px solid var(--border)}.stack td{display:flex;justify-content:space-between;gap:10px;border:0;padding:3px 6px}.stack td::before{content:attr(data-l);color:var(--ink-faint);font-size:11px;text-transform:uppercase;letter-spacing:.05em;align-self:center}.stack td:first-child{font-weight:700}.stack td:first-child::before{content:''}}
.bar{position:sticky;bottom:0;display:flex;gap:8px;justify-content:flex-end;flex-wrap:wrap;padding:12px;border-radius:18px}
@media (max-width:560px){.bar{position:fixed;left:8px;right:8px;bottom:56px;z-index:15}.bar .btn{flex:1}main{padding-bottom:150px}}
.sk{border-radius:12px;background:linear-gradient(90deg,var(--neutral-bg) 25%,var(--accent-soft) 50%,var(--neutral-bg) 75%);background-size:200% 100%;animation:sh 1.4s linear infinite}
@keyframes sh{to{background-position:-200% 0}}
.empty{text-align:center;padding:36px 16px;display:flex;flex-direction:column;gap:8px;align-items:center}
.dlg-bg{position:fixed;inset:0;z-index:60;background:oklch(10% 0.02 260 / .5);display:grid;place-items:center;padding:16px}
.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:20px;padding:22px;max-width:420px;width:100%;display:flex;flex-direction:column;gap:12px;animation:pop .3s var(--ease)}
.toast{position:fixed;left:50%;transform:translateX(-50%);bottom:110px;background:var(--dialog-bg);border:1px solid var(--border);border-radius:14px;padding:12px 18px;box-shadow:0 12px 32px -8px oklch(10% 0.03 260 / .4);z-index:70;font-weight:600;max-width:92vw;animation:pop .35s var(--ease)}
.toast.bad{border-color:var(--danger)}
@keyframes pop{from{opacity:0;transform:translate(-50%,8px) scale(.96)}}
.dlg{animation-name:pop2}@keyframes pop2{from{opacity:0;transform:scale(.96)}}
.mock{position:fixed;left:0;right:0;bottom:0;z-index:40;display:flex;gap:8px;align-items:center;justify-content:center;flex-wrap:wrap;padding:8px 12px;background:var(--dialog-bg);border-top:1px dashed var(--border);font-size:11.5px;color:var(--ink-faint)}
.mock .seg button{padding:4px 8px;font-size:11.5px}
.days{display:flex;gap:6px;flex-wrap:wrap}
.days button{border:1px solid var(--border);background:var(--field);border-radius:10px;min-height:40px;min-width:48px;font-weight:600;cursor:pointer}
.days button[aria-pressed='true']{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:var(--on-accent);border-color:transparent}
fieldset{border:1px solid var(--border);border-radius:16px;padding:14px 16px;margin:0;display:flex;flex-direction:column;gap:12px;min-width:0}
legend{padding:0 8px;font-size:11px;font-weight:600;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint)}
.opt{display:flex;gap:10px;align-items:flex-start;cursor:pointer}.opt[data-dis]{opacity:.55;cursor:not-allowed}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style>
</head>
<body>
<div class="drawer-bg" id="dbg"></div>
<div class="glass topbar"><button class="iconbtn" id="burger" aria-label="Abrir menú">☰</button><b style="font-family:var(--font-h)">Instituto</b><span></span></div>
<div class="shell">
<aside class="glass side" id="side">
<div class="logo"><i></i>Instituto</div>
<a class="nav" href="#">Inicio</a><a class="nav" href="#">Alumnos</a><a class="nav on" href="#">Oferta académica</a><a class="nav" href="#">Mesas de examen</a><a class="nav" href="#">Solicitudes de asistencia</a><a class="nav" href="#">Períodos</a>
<a class="nav out" href="#">Cerrar sesión</a>
</aside>
<main id="app"></main>
</div>
<div class="mock" aria-label="Controles del mockup, no forman parte de la pantalla">
<span>Solo mockup · Estado:</span>
<div class="seg" id="views"></div><span>Estado:</span><div class="seg" id="states"></div>
<button class="iconbtn" id="th" style="min-width:40px;height:32px" aria-label="Cambiar tema">◐</button>
</div>
<div id="dlg"></div><div id="toast" hidden></div>
<script>
const $=s=>document.querySelector(s);
const root=document.documentElement;
$('#th').onclick=()=>{const d=root.dataset.theme==='dark'||(!root.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);root.dataset.theme=d?'light':'dark'};
const side=$('#side'),dbg=$('#dbg');
function drawer(o){side.classList.toggle('open',o);dbg.classList.toggle('open',o)}
$('#burger').onclick=()=>drawer(true);dbg.onclick=()=>drawer(false);

const STATES=[['normal','Normal'],['busy','Con inscriptos y clases'],['pending','Pedido pendiente'],['rejected','Pedido rechazado'],['inactive','Inactiva'],['loading','Cargando'],['error','Error']];
const ROLES={LEAD:'Titular',ASSISTANT:'Ayudante',PRACTICAL:'Práctico',LAB:'Laboratorio',GUEST:'Invitado'};
const ROOMS=[{id:3,n:'Aula 3',c:35},{id:5,n:'Aula 5',c:24},{id:2,n:'Aula 2',c:40}];
const DAYS=['Lun','Mar','Mié','Jue','Vie'];
const SCHEMES=['Cursada con parcial y final','Cursada con dos parciales','Proyecto integrador'];
const OCCUPIED={'2|Mié|08:00-10:00':'Biología I · Turno mañana'};
const TURNOS={'Mañana':['08:00','12:30'],'Tarde':['13:30','18:00'],'Noche':['18:30','22:30']};
const NOM={A:{label:'A · Numérica',ex:n=>'MAT1-2026C1-'+n,rule:'<código materia>-<año><ciclo>-<número>'},B:{label:'B · Con letra',ex:n=>'MAT1-1C26-'+String.fromCharCode(64+Number(n)),rule:'<código materia>-<ciclo><año>-<letra>'}};
const BASE={num:'01',turno:'Mañana',cap:30,scheme:SCHEMES[0],pct:25,enrolled:24,dictated:18,slot:{day:'Mar',from:'08:00',to:'10:00',room:3},
 teachers:[{id:1,name:'Valentina Suárez',role:'LEAD'},{id:2,name:'Martín Ibarra',role:'ASSISTANT'}]};
let S={nom:'A',state:'busy',view:'edit',f:{},sched:null,teachers:null,tip:null};
function ident(n){return NOM[S.nom].ex(n||BASE.num)}
function resetForm(){S.f={turno:BASE.turno,cap:BASE.cap,scheme:BASE.scheme,pct:BASE.pct};S.sched=null;S.teachers=S.teachers||BASE.teachers.map(t=>({...t}))}
resetForm();
const room=id=>ROOMS.find(r=>r.id==id);
const enrolledN=()=>S.state==='normal'?0:BASE.enrolled;
const dictatedN=()=>S.state==='normal'?0:BASE.dictated;
const inactive=()=>S.state==='inactive';
const pendingOn=()=>S.state==='pending';
function changes(){const o=BASE,f=S.f,c=[];
 if(f.turno!==o.turno)c.push(['Turno',o.turno,f.turno,'—','']);
 if(Number(f.cap)!==o.cap){const d=Number(f.cap)-o.cap;c.push(['Cupo',o.cap,f.cap,(d>0?'+':'')+d,d>0?'pos':'neg'])}
 if(f.scheme!==o.scheme)c.push(['Esquema de evaluación',o.scheme,f.scheme,'—','']);
 if(Number(f.pct)!==o.pct){const d=Number(f.pct)-o.pct;c.push(['Máximo de ausentismo',o.pct+' %',f.pct+' %',(d>0?'+':'')+d+' pts',d>0?'pos':'neg'])}
 return c}
function errors(){const f=S.f,e={};
 
 const cap=Number(f.cap);
 if(!Number.isInteger(cap)||cap<1||cap>10000)e.cap='Ingresá un cupo entre 1 y 10000.';
 else if(cap>room(BASE.slot.room).c)e.cap='El '+room(BASE.slot.room).n+' tiene '+room(BASE.slot.room).c+' lugares.';
 const p=Number(f.pct);if(f.pct===''||!(p>=0&&p<=100))e.pct='Ingresá un porcentaje entre 0 y 100.';
 return e}
function pctHelp(){const v=Number(S.f.pct);if(S.f.pct===''||!(v>=0&&v<=100))return['bad','Ingresá un porcentaje entre 0 y 100.'];
 if(v===0)return['warn','Con 0 %, cualquier ausencia injustificada deja libre al alumno.'];
 if(v===100)return['warn','Con 100 % nunca se marca libre a nadie.'];
 return['ok','Queda libre con más de '+v+' % de ausencias. Ejemplo: en 40 clases dictadas, desde la ausencia número '+(Math.floor(40*v/100)+1)+'.']}
function tip(id,txt){return `<span class="tip"><button type="button" data-tip="${id}" aria-label="Más información" aria-expanded="${S.tip===id}">i</button><span role="tooltip" ${S.tip===id?'':'hidden'}>${txt}</span></span>`}
function toast(t,bad){const el=$('#toast');el.className='toast'+(bad?' bad':'');el.textContent=t;el.hidden=false;clearTimeout(toast.t);toast.t=setTimeout(()=>el.hidden=true,3600)}
function crumb(last){return `<nav class="crumb" aria-label="Ruta"><a href="#">Oferta académica</a>›<a href="#">Tecnicatura en Gestión Ambiental</a>›${last}</nav>`}
function head(){const st=inactive()?'<span class="pill neu">Inactiva</span>':pendingOn()?'<span class="pill acc">Modificación pendiente</span>':'<span class="pill ok">Activa</span>';
 return `<div class="head"><div><h1>Editar comisión</h1><p class="sub">${ident()} · Matemática I · 1.er cuatrimestre 2026</p></div><div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap">${st}<span class="pill neu" title="Inscriptos">${enrolledN()} / ${BASE.cap} inscriptos</span></div></div>`}
function slotTxt(s){return `${s.day} ${s.from}–${s.to} · ${room(s.room).n}`}

function viewEdit(){
 const e=errors(),ch=changes(),dis=inactive(),f=S.f;const [hc,ht]=pctHelp();
 let h=crumb('Editar comisión')+head();
 if(pendingOn())h+=`<div class="note info" role="status">Pedido de nuevo horario en revisión del director: ${slotTxt({day:'Mié',from:'10:00',to:'12:00',room:2})}.</div>`;
 if(S.state==='rejected')h+=`<div class="note warn" role="status"><div><b>El director rechazó el último pedido de horario.</b><br>Motivo: "El aula 2 está reservada para el taller de los miércoles."</div></div>`;
 if(dis)h+=`<div class="note warn">Comisión inactiva: solo lectura. Reactivala para editarla.</div>`;
 if(S.state==='busy'&&Number(f.cap)<enrolledN())h+='';
 h+=`<div class="steps"><div class="s on"><span class="n">1</span>Cambios</div><hr><div class="s"><span class="n">2</span>Confirmar</div></div>`;
 h+=`<div class="glass card"><h2>Datos de la comisión</h2>
 <div class="grid2"><div><label class="lbl" for="idn">Identificador ${tip('idn','Único por comisión y no cambia al editar. Sigue la nomenclatura elegida por el instituto.')}</label><input class="inp" id="idn" value="${ident()}" readonly disabled></div>
 <div><label class="lbl" for="turno">Turno ${tip('tur','Define en qué tramo del día se dicta. Las franjas de referencia las configura cada instituto y limitan los horarios y las aulas disponibles.')}</label><select class="sel" id="turno" ${dis?'disabled':''}>${Object.entries(TURNOS).map(([k,v])=>`<option value="${k}" ${k===f.turno?'selected':''}>${k} · ${v[0]}–${v[1]}</option>`).join('')}</select>
 ${(()=>{const w=TURNOS[f.turno];const ok=BASE.slot.from>=w[0]&&BASE.slot.to<=w[1];return ok?`<div class="pill ok" style="margin-top:6px">Horario actual dentro de la franja</div>`:`<div class="note warn" style="margin-top:6px">El horario actual (${BASE.slot.day} ${BASE.slot.from}–${BASE.slot.to}) queda fuera de la franja ${f.turno}.</div>`})()}</div></div>
 <div class="grid2"><div><label class="lbl" for="cap">Cupo ${tip('cap','No desinscribe a nadie: si el cupo queda por debajo de los inscriptos, solo se cierran las inscripciones nuevas.')}</label><input class="inp" id="cap" type="number" min="1" value="${f.cap}" ${dis?'disabled':''} ${e.cap?'aria-invalid="true"':''}>${e.cap?`<div class="err">${e.cap}</div>`:''}
 ${!e.cap&&Number(f.cap)<enrolledN()?`<div class="note warn" style="margin-top:6px">Hay ${enrolledN()} inscriptos: no se les da de baja.</div>`:''}</div></div>
 <div><label class="lbl" for="scheme">Esquema de evaluación</label><select class="sel" id="scheme" ${dis?'disabled':''}>${SCHEMES.map(s=>`<option ${s===f.scheme?'selected':''}>${s}</option>`).join('')}</select></div>
 <fieldset ${dis?'disabled':''}><legend>Régimen de asistencia</legend>
 <div class="row" style="justify-content:flex-start;gap:8px"><b style="font-size:13.5px">Máximo de ausentismo</b>${tip('abs','Se calcula sobre las clases ya dictadas. Las ausencias justificadas no cuentan. Al superar el máximo, el alumno figura como libre en esta comisión.')}</div>
 <div role="radiogroup" aria-label="Régimen de asistencia" style="display:flex;flex-direction:column;gap:12px"><label class="opt" data-dis><input type="radio" name="reg" disabled style="margin-top:3px"><span><b style="font-size:13.5px">Sin límite</b><br><span style="color:var(--ink-soft);font-size:12.5px">No disponible: ya hay un límite definido.</span></span></label>
 <label class="opt"><input type="radio" name="reg" checked style="margin-top:3px"><span><b style="font-size:13.5px">Con límite de ausentismo</b><br><span style="color:var(--ink-soft);font-size:12.5px">Se puede cambiar, no quitar.</span></span></label></div>
 <div style="padding-left:26px;display:flex;flex-direction:column;gap:8px"><div style="position:relative;width:140px"><input class="inp" id="pct" type="number" min="0" max="100" step="any" value="${f.pct}" aria-label="Porcentaje máximo de ausentismo" ${e.pct?'aria-invalid="true"':''} style="padding-right:34px"><span style="position:absolute;right:12px;top:50%;transform:translateY(-50%);color:var(--ink-faint)">%</span></div>
 <div class="note ${hc==='ok'?'ok':hc}" aria-live="polite">${ht}</div>
 </div></fieldset></div>
 <div class="glass card"><div class="row"><h2>Aula y horario</h2><button class="btn out sm" id="go-sched" ${dis||pendingOn()||ch.length?'disabled':''} title="${ch.length?'Guardá o descartá los cambios primero':pendingOn()?'Ya hay un pedido pendiente':''}">Proponer cambio</button></div>
 <div class="row"><span>${slotTxt(BASE.slot)}</span>${tip('sch','Mover la comisión de aula u horario necesita la aprobación del director. Hasta entonces sigue valiendo el horario actual.')}</div>
 ${ch.length&&!dis?'<div class="note info">Guardá o descartá los cambios para proponer un nuevo horario.</div>':''}</div>
 <div class="glass card"><div class="row"><h2>Docentes</h2><button class="btn out sm" id="go-teach" ${dis?'disabled':''}>Gestionar docentes</button></div>
 ${S.teachers.map(t=>`<div class="row"><span>${t.name}</span><span class="pill neu">${ROLES[t.role]}</span></div>`).join('')||'<span style="color:var(--ink-soft)">Sin docentes asignados.</span>'}</div>
 ${dis?`<div class="glass card"><div class="row"><div><h2>Comisión inactiva</h2><p class="sub">No admite cambios.</p></div><button class="btn out" id="react">Reactivar</button></div></div>`
 :`<div class="glass card" style="border-color:var(--danger)"><div class="row"><div><h2>Desactivar comisión</h2><p class="sub">Deja de ofrecerse. Se puede reactivar.</p></div><button class="btn dest" id="deact">Desactivar</button></div></div>`}
 ${dis?'':`<div class="glass bar"><button class="btn out" id="discard" ${ch.length?'':'disabled'}>Descartar</button><button class="btn grad" id="next" ${ch.length&&!Object.keys(e).length?'':'disabled'}>Revisar cambios${ch.length?' ('+ch.length+')':''}</button></div>`}`;
 return h}

function viewConfirm(){const ch=changes();
 const abs=ch.some(c=>c[0]==='Máximo de ausentismo'),cap=ch.find(c=>c[0]==='Cupo');
 return crumb('Editar comisión')+`<div class="head"><div><h1>Confirmar cambios</h1><p class="sub">${ident()} · Matemática I</p></div></div>
 <div class="steps"><div class="s done"><span class="n">✓</span>Cambios</div><hr><div class="s on"><span class="n">2</span>Confirmar</div></div>
 <div class="glass card"><h2>Qué cambia</h2><table class="stack"><thead><tr><th>Campo</th><th>Hoy</th><th>Nuevo</th><th>Diferencia</th></tr></thead><tbody>
 ${ch.map(c=>`<tr><td>${c[0]}</td><td data-l="Hoy">${c[1]}</td><td data-l="Nuevo"><b>${c[2]}</b></td><td data-l="Diferencia" class="${c[4]}">${c[3]}</td></tr>`).join('')}</tbody></table>
 ${abs?`<div class="note warn">Se recalcula quién queda libre con las ${dictatedN()} clases ya dictadas. Un límite más estricto puede dejar libres a alumnos que hoy no lo están.</div>`:''}
 ${cap&&Number(cap[2])<enrolledN()?`<div class="note warn">El cupo queda por debajo de los ${enrolledN()} inscriptos. Nadie se da de baja.</div>`:''}
 ${ch.some(c=>c[0]==='Turno')&&!(BASE.slot.from>=TURNOS[S.f.turno][0]&&BASE.slot.to<=TURNOS[S.f.turno][1])?'<div class="note warn">El horario y el aula actuales quedan fuera de la franja nueva. Después de guardar, usá "Proponer cambio" en Aula y horario para moverlo dentro de la franja.</div>':''}
 ${ch.some(c=>c[0]==='Esquema de evaluación')?'<div class="note warn">Las notas ya cargadas no se modifican; el nuevo esquema aplica a lo que se evalúe desde ahora.</div>':''}
 <div class="note info">El horario, el aula y los docentes no cambian con este guardado.</div></div>
 <div class="glass bar"><button class="btn out" id="back">Volver</button><button class="btn grad" id="confirm">Confirmar y guardar</button></div>`}

function viewSched(){const sc=S.sched||(S.sched={...BASE.slot,to:BASE.slot.to}),r=room(sc.room);
 const same=sc.day===BASE.slot.day&&sc.from===BASE.slot.from&&sc.to===BASE.slot.to&&sc.room===BASE.slot.room;
 const fr=TURNOS[BASE.turno],outFr=sc.from<fr[0]||sc.to>fr[1],tooSmall=Number(BASE.cap)>r.c,badTime=sc.from>=sc.to,conflict=OCCUPIED[sc.room+'|'+sc.day+'|'+sc.from+'-'+sc.to];
 return crumb('<a href="#" id="bk">Editar comisión</a>›Cambio de horario')+`<div class="head"><div><h1>Proponer cambio de aula u horario</h1><p class="sub">${ident()} · Matemática I</p></div></div>
 <div class="glass card"><h2>Nuevo horario ${tip('s2','Un pedido por vez. El director lo aprueba o lo rechaza con un motivo; el horario actual sigue valiendo hasta entonces.')}</h2>
 <div><span class="lbl">Día</span><div class="days" id="days">${DAYS.map(d=>`<button type="button" data-d="${d}" aria-pressed="${sc.day===d}">${d}</button>`).join('')}</div></div>
 <div class="grid2"><div><label class="lbl" for="t1">Inicio</label><input class="inp" id="t1" type="time" value="${sc.from}"></div><div><label class="lbl" for="t2">Fin</label><input class="inp" id="t2" type="time" value="${sc.to}" ${badTime?'aria-invalid="true"':''}>${badTime?'<div class="err">El fin debe ser posterior al inicio.</div>':''}</div></div>
 ${outFr?`<div class="err">Fuera de la franja ${BASE.turno} (${fr[0]}–${fr[1]}).</div>`:''}
 <div><label class="lbl" for="room">Aula</label><select class="sel" id="room" ${tooSmall||conflict?'aria-invalid="true"':''}>${ROOMS.map(x=>`<option value="${x.id}" ${x.id==sc.room?'selected':''}>${x.n} (${x.c} lugares)</option>`).join('')}</select>
 <div style="display:flex;gap:6px;flex-wrap:wrap;margin-top:8px">${ROOMS.map(x=>{const o=OCCUPIED[x.id+'|'+sc.day+'|'+sc.from+'-'+sc.to];return `<span class="pill ${o?'bad':x.c<BASE.cap?'warn':'ok'}">${x.n}: ${o?'ocupada':x.c<BASE.cap?'chica':'libre'}</span>`}).join('')}</div>${tooSmall?`<div class="err">El cupo (${BASE.cap}) supera los ${r.c} lugares del aula.</div>`:''}${conflict?`<div class="err">Ocupada en ese horario por ${conflict}.</div>`:''}</div></div>
 <div class="glass card"><h2>Hoy y nuevo</h2><table class="stack"><thead><tr><th>Campo</th><th>Hoy</th><th>Nuevo</th></tr></thead><tbody><tr><td>Horario</td><td data-l="Hoy">${BASE.slot.day} ${BASE.slot.from}–${BASE.slot.to}</td><td data-l="Nuevo"><b>${sc.day} ${sc.from}–${sc.to}</b></td></tr><tr><td>Aula</td><td data-l="Hoy">${room(BASE.slot.room).n}</td><td data-l="Nuevo"><b>${r.n}</b></td></tr></tbody></table>
 <div class="note info">Al enviarlo queda "Modificación pendiente" hasta que el director lo resuelva. ${enrolledN()?'Se avisa a los '+enrolledN()+' inscriptos recién cuando se aprueba.':''}</div></div>
 <div class="glass bar"><button class="btn out" id="cancel-s">Cancelar</button><button class="btn grad" id="send" ${same||tooSmall||badTime||outFr?'disabled':''}>Enviar a aprobación</button></div>`}

function viewTeach(){const t=S.teachers;
 return crumb('<a href="#" id="bk">Editar comisión</a>›Docentes')+`<div class="head"><div><h1>Docentes de la comisión</h1><p class="sub">${ident()} · Matemática I ${tip('t1','Los cambios de esta pantalla se aplican al instante.')}</p></div></div>
 <div class="glass card"><h2>Asignados</h2>${t.length?t.map(x=>`<div class="row"><div><b>${x.name}</b> <span class="pill neu">${ROLES[x.role]}</span></div><button class="btn dest sm" data-rm="${x.id}">Quitar</button></div>`).join(''):'<div class="empty"><b>Sin docentes</b><span style="color:var(--ink-soft)">Agregá un titular para esta comisión.</span></div>'}</div>
 <div class="glass card"><h2>Agregar docente</h2><div class="grid2"><div><label class="lbl" for="ins">Docente</label><select class="sel" id="ins"><option>Valentina Suárez</option><option>Martín Ibarra</option><option>Lucía Paredes</option></select></div><div><label class="lbl" for="rol">Rol</label><select class="sel" id="rol">${Object.entries(ROLES).map(([k,v])=>`<option value="${k}">${v}</option>`).join('')}</select></div></div>
 <div style="display:flex;justify-content:flex-end"><button class="btn out" id="add">Agregar</button></div></div>
 <div style="display:flex;justify-content:flex-start"><button class="btn out" id="bk2">← Volver a la comisión</button></div>`}


function viewAlta(){const n=S.altaNum||'02',t=S.altaTurno||'Mañana',w=TURNOS[t],dup=n===BASE.num,bad=!/^\d{2}$/.test(n)&&S.nom==='A';
 return crumb('Nueva comisión')+`<div class="head"><div><h1>Nueva comisión</h1><p class="sub">Matemática I · 1.er cuatrimestre 2026</p></div></div>
 <div class="glass card"><h2>Identificación</h2><div class="grid2">
 <div><label class="lbl">Identificador ${tip('ai','Se genera con la nomenclatura del instituto. Solo se edita el número o la letra del final; el resto es fijo.')}</label><div style="display:flex;gap:6px;align-items:center"><span class="pill neu" style="min-height:44px;font-size:13.5px">${NOM[S.nom].ex('01').replace(/[A-Z0-9]+$/,'')}</span><input class="inp" id="anum" value="${S.nom==='A'?n:String.fromCharCode(64+Number(n))}" style="max-width:90px" ${dup?'aria-invalid="true"':''}></div>${dup?'<div class="err">Ya existe una comisión con ese identificador.</div>':`<div class="sub">Quedará: <b>${NOM[S.nom].ex(n)}</b></div>`}</div>
 <div><label class="lbl" for="aturno">Turno</label><select class="sel" id="aturno">${Object.entries(TURNOS).map(([k,v])=>`<option ${k===t?'selected':''}>${k}</option>`).join('')}</select><div class="sub">Franja de referencia: ${w[0]}–${w[1]}</div></div></div>
 <div class="note info">El horario y el aula se eligen en el paso siguiente, dentro de la franja del turno. Las aulas ocupadas en esa franja no se ofrecen.</div></div>
 <div class="glass bar"><button class="btn out">Cancelar</button><button class="btn grad" ${dup?'disabled':''}>Continuar</button></div>`}
function viewNom(){const card=k=>`<div class="glass card" style="${S.nom===k?'border-color:var(--accent)':''}"><div class="row"><h2>${NOM[k].label}</h2>${S.nom===k?'<span class="pill acc">Elegida</span>':''}</div>
 <code style="font-size:12.5px;color:var(--ink-soft)">${NOM[k].rule}</code>
 <table class="stack"><thead><tr><th>Comisión</th><th>Identificador</th><th>Turno</th></tr></thead><tbody>
 <tr><td>Matemática I</td><td data-l="Identificador"><b>${NOM[k].ex('01')}</b></td><td data-l="Turno">Mañana</td></tr>
 <tr><td>Matemática I</td><td data-l="Identificador"><b>${NOM[k].ex('02')}</b></td><td data-l="Turno">Tarde</td></tr>
 <tr><td>Biología I</td><td data-l="Identificador"><b>${NOM[k].ex('01').replace('MAT1','BIO1')}</b></td><td data-l="Turno">Mañana</td></tr></tbody></table>
 <div class="sub">${k==='A'?'Más simple de generar y de buscar; el número crece sin límite práctico.':'Más corto; se agota en 26 comisiones por materia y ciclo.'}</div>
 <button class="btn ${S.nom===k?'out':'grad'}" data-nom="${k}">Elegir ${k}</button></div>`;
 return crumb('Nomenclatura de comisiones')+`<div class="head"><div><h1>Nomenclatura de comisiones</h1><p class="sub">El turno es un campo aparte, nunca parte del nombre.</p></div></div><div class="grid2" style="align-items:start">${card('A')}${card('B')}</div>`}
function viewLoading(){return crumb('Editar comisión')+`<div class="sk" style="height:34px;width:60%"></div><div class="sk" style="height:300px"></div><div class="sk" style="height:90px"></div><div class="sk" style="height:90px"></div>`}
function viewError(){return crumb('Editar comisión')+`<div class="glass empty"><b style="font-size:16px">No pudimos cargar la comisión</b><span style="color:var(--ink-soft)">Revisá tu conexión e intentá de nuevo.</span><button class="btn out" id="retry">Reintentar</button></div>`}

function render(){const v=S.state==='loading'?viewLoading():S.state==='error'?viewError():({edit:viewEdit,confirm:viewConfirm,sched:viewSched,teach:viewTeach,alta:viewAlta,nom:viewNom})[S.view]();
 const ae=document.activeElement&&document.activeElement.id,pos=document.activeElement&&document.activeElement.selectionStart;
 $('#app').innerHTML=v;bind();
 if(ae){const el=document.getElementById(ae);if(el){el.focus();try{el.setSelectionRange(pos,pos)}catch(_){}}}}
function go(v){S.view=v;S.tip=null;render();if(window.syncViews)syncViews();window.scrollTo({top:0})}
function bind(){const $$=s=>document.querySelectorAll(s),on=(s,fn)=>{const e=$(s);if(e)e.onclick=fn};
 $$('[data-tip]').forEach(b=>b.onclick=e=>{e.stopPropagation();S.tip=S.tip===b.dataset.tip?null:b.dataset.tip;render()});
 const inp=(id,fn)=>{const e=$(id);if(e)e.oninput=()=>{fn(e.value);render()}};
 const tu=$('#turno');if(tu)tu.onchange=()=>{S.f.turno=tu.value;render()};inp('#cap',v=>S.f.cap=v);inp('#pct',v=>S.f.pct=v);
 const sc=$('#scheme');if(sc)sc.onchange=()=>{S.f.scheme=sc.value;render()};
 on('#discard',()=>{resetForm();render();toast('Cambios descartados')});
 on('#next',()=>go('confirm'));on('#back',()=>go('edit'));
 on('#confirm',()=>{BASE.turno=S.f.turno;BASE.cap=Number(S.f.cap);BASE.scheme=S.f.scheme;BASE.pct=Number(S.f.pct);resetForm();go('edit');toast('Cambios guardados')});
 on('#go-sched',()=>go('sched'));on('#go-teach',()=>go('teach'));
 on('#bk',e=>{e&&e.preventDefault&&e.preventDefault();go('edit')});$$('#bk').forEach(a=>a.onclick=e=>{e.preventDefault();go('edit')});on('#bk2',()=>go('edit'));on('#cancel-s',()=>{S.sched=null;go('edit')});
 $$('#days button').forEach(b=>b.onclick=()=>{S.sched.day=b.dataset.d;render()});
 const t1=$('#t1'),t2=$('#t2'),rm=$('#room');
 if(t1)t1.oninput=()=>{S.sched.from=t1.value;render()};if(t2)t2.oninput=()=>{S.sched.to=t2.value;render()};if(rm)rm.onchange=()=>{S.sched.room=Number(rm.value);render()};
 on('#send',()=>{const sc=S.sched,k=sc.room+'|'+sc.day+'|'+sc.from+'-'+sc.to;
  if(OCCUPIED[k]){toast('Ese aula ya está ocupada en ese horario. Probá otra aula u otro horario.',true);render();return}
  S.sched=null;S.state='pending';syncStates();go('edit');toast('Pedido enviado al director')});
 document.querySelectorAll('[data-nom]').forEach(b=>b.onclick=()=>{S.nom=b.dataset.nom;render();toast('Nomenclatura '+S.nom+' elegida (mockup)')});
 const an=$('#anum');if(an)an.oninput=()=>{const v=an.value.trim();S.altaNum=S.nom==='A'?v.padStart(2,'0'):String(v.toUpperCase().charCodeAt(0)-64).padStart(2,'0');render()};const at=$('#aturno');if(at)at.onchange=()=>{S.altaTurno=at.value;render()};
 on('#retry',()=>{S.state='busy';syncStates();render()});
 on('#react',()=>{S.state='busy';syncStates();render();toast('Comisión reactivada')});
 on('#deact',()=>dialog('Desactivar comisión',`Va a quedar Inactiva y en solo lectura. Se puede reactivar cuando quieras.`,'Desactivar',()=>{S.state='inactive';syncStates();render();toast('Comisión desactivada')}));
 $$('[data-rm]').forEach(b=>b.onclick=()=>{const x=S.teachers.find(t=>t.id==b.dataset.rm);dialog('Quitar docente',`${x.name} (${ROLES[x.role]}) deja de estar asignado a la comisión.`,'Quitar',()=>{S.teachers=S.teachers.filter(t=>t!==x);render();toast('Docente quitado')})});
 on('#add',()=>{const n=$('#ins').value,r=$('#rol').value;
  if(S.teachers.some(t=>t.name===n)){toast(n+' ya está asignado a esta comisión.',true);return}
  S.teachers.push({id:Date.now(),name:n,role:r});render();toast('Docente agregado')})}
function dialog(t,msg,ok,fn){const d=$('#dlg');d.innerHTML=`<div class="dlg-bg" id="dbgx"><div class="dlg" role="dialog" aria-modal="true" aria-label="${t}"><h2>${t}</h2><p style="margin:0;color:var(--ink-soft)">${msg}</p><div style="display:flex;gap:8px;justify-content:flex-end"><button class="btn out" id="dno">Cancelar</button><button class="btn dest" id="dyes">${ok}</button></div></div></div>`;
 const close=()=>d.innerHTML='';$('#dno').focus();$('#dno').onclick=close;$('#dbgx').onclick=e=>{if(e.target.id==='dbgx')close()};$('#dyes').onclick=()=>{close();fn()}}
addEventListener('keydown',e=>{if(e.key==='Escape'){$('#dlg').innerHTML='';if(S.tip){S.tip=null;render()}}});
addEventListener('click',e=>{if(S.tip&&!e.target.closest('.tip')){S.tip=null;render()}});
function syncViews(){$('#views').innerHTML=[['edit','Edición'],['alta','Alta'],['nom','Nomenclatura A/B']].map(([k,l])=>`<button data-v="${k}" aria-pressed="${S.view===k}">${l}</button>`).join('');document.querySelectorAll('#views button').forEach(b=>b.onclick=()=>{go(b.dataset.v);syncViews()})}
function syncStates(){$('#states').innerHTML=STATES.map(([k,l])=>`<button data-s="${k}" aria-pressed="${S.state===k}">${l}</button>`).join('');
 document.querySelectorAll('#states button').forEach(b=>b.onclick=()=>{S.state=b.dataset.s;S.view='edit';S.tip=null;syncStates();syncViews();render()})}
syncStates();syncViews();render();
</script>
</body>
</html>

```
