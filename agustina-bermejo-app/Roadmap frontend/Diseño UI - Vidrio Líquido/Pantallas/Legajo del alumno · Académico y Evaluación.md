---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor, Administrativo y Director
rol: Preceptor
archivo original: LegajoAlumnoAcademicoEvaluacion.html
artifact: https://claude.ai/artifact/HKvLfLDLrYHaVeiuGmemNS
diseño: Vidrio Líquido 2.0
estado: mockup aprobado
---

# Legajo del alumno · Académico y Evaluación

Las pestañas Académico y Evaluación de `LegajoAlumno` dicen "Disponible próximamente". Se llenan con endpoints que el staff ya tiene.

Estados: con datos, cargando, vacío, error (selector "Estado" arriba del mockup, no es parte de la app). Responsive 1440 / 390 px, claro y oscuro.

## Componentes a usar

- `Tabs segmented` (existente), `Select` de inscripción y de cursada, `StatCard` (créditos con `ProgressBar`, promedio, condición, elegibilidad), `DataTable` de cursadas con filtros Excel (Año, Estado), filas expandibles (`renderExpanded`), `StatusPill`, `EmptyState`, `Skeleton`. Sin gradient. Sin componente nuevo.

## Endpoints y huecos de backend

- **Endpoints existentes (PRECEPTOR/ADMINISTRATIVO/DIRECTOR):** `GET /students/{id}/program-enrollments` y `/course-enrollments`; `GET /program-enrollments/{id}/progress`, `/section-enrollments`, `/attendance-summary`; `GET /course-enrollments/{id}/progress` y `/section-enrollments`; `GET /section-enrollments/{id}/grade-items` (y `/course-section-enrollments/{id}/grade-items`).
- **Requiere backend nuevo:** ninguno obligatorio. Mejoras: el ítem de nota no trae peso ni comentario (`GradeItemResponse`), y no hay el esquema (mínimos) por cursada para colorear aprobado/desaprobado; por eso las notas van sin color.

## Revisión ux-advisor

- **Incorporado:** Evaluación carga las notas de una sola cursada (sin N+1); se muestra la inscripción de contexto.
- **Descartado:** fusionar en una sola pestaña (Académico con filas expandibles con notas) y quitar el selector de cursada de Evaluación: las dos pestañas ya existen y el pedido las nombra; la fila de Académico preselecciona la cursada en Evaluación como atajo. Queda como alternativa a decidir al aprobar.

## Revisión mobile (3-nov, feedback de Gabriel)

- **Lo que se veía mal a 390 px:** tablas convertidas en tarjetas apiladas (cursadas y notas) que hacían una columna interminable; popovers de filtro recortados; tabs apretadas.
- **Cambios:** tabla horizontal compacta (primera columna fija con sombra, cabecera fija, indicador de overflow, filas de 46 px, sin tarjetas apiladas); filtros Excel en la cabecera con popover `fixed` que no se recorta y que se abre hacia arriba si no entra; tabs segmentadas con scroll a la activa y difuminado en los bordes; header de app con hamburguesa; los controles Estado/Esquema/tema pasaron a una barra inferior discreta, punteada y rotulada "Solo mockup" (no forman parte de la pantalla); stats de un vistazo (número grande); Cursadas en tabla horizontal con Materia fija y detalle expandible; Evaluación en una tabla corta de 4 columnas que entra sin scroll.
- **ux-advisor (ronda mobile):** incorporado: botones de cabecera de 44 px, popover con tope de alto y volteo, tooltip de "En riesgo" también por foco/tap, toasts sobre la barra del mockup. Descartado: quitar el scroll vertical interno de la tabla (se limita a la altura de pantalla para mantener la cabecera fija, criterio aprobado en Carga de notas); unificar el clic de fila entre las dos pantallas (en el legajo la fila expande el detalle de la cursada, en Inscriptos abre el legajo).
- Verificado con screenshots a 390 px (claro y oscuro) en con datos, cargando, vacío y error, y con el filtro abierto.

## Código fuente

```html
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Legajo del alumno · Académico y Evaluación</title>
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
.mock{position:fixed;left:50%;transform:translateX(-50%);bottom:max(8px,env(safe-area-inset-bottom,0px));z-index:80;max-width:calc(100vw - 16px);display:flex;align-items:center;gap:8px;padding:4px 8px;font-size:11px;opacity:.92;border-style:dashed;overflow-x:auto;white-space:nowrap}.mock .seg button{padding:4px 9px;font-size:11.5px}.apptop{display:none}.app{padding-bottom:76px}
.mock .lbl{font-weight:700;color:var(--ink-faint);text-transform:uppercase;letter-spacing:.06em;font-size:10.5px;margin-right:2px}
.seg{display:inline-flex;position:relative;background:var(--neutral-bg);border-radius:12px;padding:3px;gap:2px;max-width:100%;overflow:auto}
.seg button{position:relative;z-index:1;border:0;background:none;padding:6px 12px;border-radius:9px;font-weight:600;font-size:12.5px;color:var(--ink-soft);cursor:pointer;white-space:nowrap;transition:color .25s}
.seg button.on{color:var(--ink)}
.seg .pill{position:absolute;z-index:0;top:3px;bottom:3px;border-radius:9px;background:var(--surface);border:1px solid var(--border);box-shadow:0 1px 3px oklch(30% 0.03 260 / .15);transition:transform .3s cubic-bezier(.22,1,.36,1),width .3s cubic-bezier(.22,1,.36,1)}
.seg.full{display:flex;width:100%}.seg.full button{flex:1}
.iconbtn{border:1px solid var(--border);background:var(--surface);border-radius:10px;width:34px;height:34px;cursor:pointer;display:inline-grid;place-items:center;font-size:15px}
.burger{display:none}.hsm2{display:none}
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
#toasts{position:fixed;right:16px;bottom:64px;display:flex;flex-direction:column;gap:8px;z-index:90}
.toast{background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:11px 14px;box-shadow:0 14px 30px -10px oklch(30% 0.08 260 / .45);animation:stag .3s both;font-weight:600;font-size:13px;max-width:320px}
.toast.ok{border-left:4px solid var(--success)}.toast.bad{border-left:4px solid var(--danger)}
.ov{position:fixed;inset:0;background:oklch(20% 0.03 260 / .45);z-index:60;display:none;align-items:center;justify-content:center;padding:16px}.ov.open{display:flex}
.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:18px;padding:22px;max-width:440px;width:100%;display:flex;flex-direction:column;gap:14px;animation:pop .3s both}
@keyframes pop{0%{transform:scale(.94);opacity:0}100%{transform:none;opacity:1}}
.sheet{position:fixed;top:0;right:0;bottom:0;width:min(420px,100%);background:var(--dialog-bg);border-left:1px solid var(--border);z-index:61;padding:22px;transform:translateX(105%);transition:transform .35s cubic-bezier(.22,1,.36,1);overflow:auto;display:flex;flex-direction:column;gap:14px}.sheet.open{transform:none}
.drawer{position:fixed;inset:0 auto 0 0;width:270px;z-index:70;transform:translateX(-105%);transition:transform .3s;padding:12px}.drawer.open{transform:none}.drawer .side{position:static;height:100%;width:100%;display:flex}
.scrim{position:fixed;inset:0;background:oklch(20% 0.03 260 / .45);z-index:65;display:none}.scrim.open{display:block}
.tip{position:relative}.tip:hover::after,.tip:focus::after{content:attr(data-tip);position:absolute;bottom:calc(100% + 6px);left:50%;transform:translateX(-50%);background:var(--ink);color:var(--bg1);padding:5px 9px;border-radius:8px;font-size:11.5px;white-space:nowrap;z-index:20;font-weight:500}
@media(max-width:1023px){.app{display:block}.side.dsk{display:none}.apptop{display:flex;align-items:center;gap:10px;padding:6px 10px}.burger{display:inline-grid}.main{gap:12px}}
@media(max-width:767px){.seg{-webkit-mask-image:linear-gradient(90deg,transparent 0,#000 14px,#000 calc(100% - 14px),transparent 100%);mask-image:linear-gradient(90deg,transparent 0,#000 14px,#000 calc(100% - 14px),transparent 100%)}.stat{padding:10px 12px}.stat .v{font-size:22px}}
@media(max-width:767px){h1{font-size:19px}.rt thead{display:none}.rt,.rt tbody,.rt tr,.rt td{display:block}.rt tr{border-top:1px solid var(--border);padding:10px 12px}.rt td{border:0;padding:3px 0}.rt td[data-l]::before{content:attr(data-l);display:block;font-size:10.5px;text-transform:uppercase;letter-spacing:.06em;font-weight:700;color:var(--ink-faint);margin-bottom:2px}.rt tbody tr:hover td{background:none}.rt tr:hover{background:var(--accent-soft)}}
@media(max-width:767px){.rt td.num{display:inline-block;width:49%;vertical-align:top;text-align:left}.rt td.num>div{align-items:flex-start!important}}
@media(prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style>
<style>.col>*,.content>*,.glass{min-width:0;max-width:100%}.hs{position:relative;min-width:0;max-width:100%}.hsc{max-width:100%;max-height:62vh;overflow:auto}#bar{position:sticky;top:0;z-index:8;background:var(--dialog-bg);padding:8px 0;border-radius:10px}.grid td.fin,.grid th.fin{position:sticky;right:0;z-index:3;background:var(--dialog-bg);min-width:68px;box-shadow:-6px 0 8px -6px oklch(30% 0.05 260 / .25)}.grid th.fin{z-index:5}.hsc{overflow-x:auto;border-radius:10px}.grid{border-collapse:separate;border-spacing:0;width:max-content;min-width:100%}.grid th,.grid td{padding:6px 7px;white-space:nowrap}.grid td{border-top:1px solid var(--border);height:46px}.grid th.num{text-align:right}.grid td.stk,.grid th.stk{position:sticky;left:0;z-index:3;background:var(--dialog-bg);min-width:148px;max-width:148px;white-space:normal;box-shadow:6px 0 8px -6px oklch(30% 0.05 260 / .25)}.grid th{background:var(--dialog-bg);z-index:4}.grid th.stk{z-index:5}.grid tbody tr:hover td{background:var(--accent-soft)}.grid tbody tr:hover td.stk{background:var(--accent-soft)}.hsm{position:absolute;top:0;right:68px;bottom:0;width:36px;pointer-events:none;opacity:0;transition:opacity .25s;display:flex;align-items:center;justify-content:flex-end;padding-right:6px;color:var(--ink-soft);font-size:20px;background:linear-gradient(90deg,transparent,var(--dialog-bg));border-radius:0 10px 10px 0}.hsm.on{opacity:1}@media(max-width:767px){.grid td.stk,.grid th.stk{min-width:106px;max-width:106px}.grid th.fin{white-space:normal;min-width:52px;max-width:56px;text-align:right}.grid td.fin,.grid th.fin{min-width:52px}.hsm{right:56px}.glass.card{padding:12px}}.hsm{right:0!important}.hsc{max-height:calc(100dvh - 190px)}.thb{min-height:44px;padding:0 4px}@media(max-width:767px){.hsm{right:0!important}}</style>
<script>
const NAV=['Inicio', 'Alumnos', 'Oferta académica', 'Mesas de examen', 'Solicitudes de asistencia', 'Períodos'],ACTIVE='Alumnos',ROLE='Preceptor',USER='Paula Roldán',STATES=[['data', 'Con datos'], ['loading', 'Cargando'], ['empty', 'Sin inscripciones'], ['error', 'Error']];

const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
function toast(m,k='ok'){const t=document.createElement('div');t.className='toast '+k;t.textContent=m;$('#toasts').append(t);setTimeout(()=>t.remove(),3800)}
function tag(t,x){return `<span class="tag t-${t}">${x}</span>`}
function sk(n,h){return Array.from({length:n},()=>`<div class="sk" style="height:${h||18}px;margin:10px 0"></div>`).join('')}
function empty(ic,t,d,a){return `<div class="empty"><span style="font-size:26px">${ic}</span><div class="hd">${t}</div><div class="muted">${d||''}</div>${a||''}</div>`}
function moveInd(box,sel,ind,horizontal){const on=$(sel,box);if(!on)return;if(horizontal&&on.scrollIntoView&&box.scrollWidth>box.clientWidth+2){box.scrollLeft=on.offsetLeft-(box.clientWidth-on.offsetWidth)/2}if(horizontal){ind.style.width=on.offsetWidth+'px';ind.style.transform=`translateX(${on.offsetLeft}px)`}else{ind.style.width=on.offsetWidth+'px';ind.style.height=on.offsetHeight+'px';ind.style.transform=`translateY(${on.offsetTop}px)`}}
function seg(el,items,cur,cb){el.classList.add('seg');el.innerHTML='<span class="pill"></span>'+items.map(([v,l])=>`<button data-v="${v}" class="${v===cur?'on':''}">${l}</button>`).join('');const p=$('.pill',el),go=()=>moveInd(el,'button.on',p,true);requestAnimationFrame(go);$$('button',el).forEach(b=>b.onclick=()=>{$$('button',el).forEach(x=>x.classList.toggle('on',x===b));go();cb(b.dataset.v)});return go}
function buildSide(isDrawer){const nav=NAV.map(n=>`<a class="${n===ACTIVE?'on':''}" data-n="${esc(n)}">${n}</a>`).join('');return `<aside class="side glass ${isDrawer?'':'dsk'}"><div><div class="brand"><i></i>Instituto</div><div class="who">${ROLE}<b>${USER}</b></div></div><nav class="nav"><span class="ind"></span>${nav}</nav><button class="logout">Cerrar sesión</button></aside>`}
function mountShell(){document.body.insertAdjacentHTML('afterbegin',`<div class="app">${buildSide()}<div class="main"><div class="glass apptop"><button class="iconbtn burger" id="bg" aria-label="Menú">☰</button><div class="brand"><i></i>Instituto</div></div><main class="content" id="view"></main></div></div><div class="glass mock" title="Controles solo del mockup, no forman parte de la pantalla"><span class="lbl">Solo mockup · Estado</span><div id="stSeg"></div>${typeof EXTRA_CTRL!=='undefined'?EXTRA_CTRL:''}<button class="iconbtn" id="th" aria-label="Cambiar tema" style="width:28px;height:28px">◐</button></div><div class="scrim" id="scrim"></div><div class="drawer" id="drw">${buildSide(true)}</div><div id="toasts"></div>`);
 $$('.nav').forEach(n=>{const i=$('.ind',n),go=()=>moveInd(n,'a.on',i,false);requestAnimationFrame(go);window.addEventListener('resize',go)});
 const th=$('#th');th.onclick=()=>{const r=document.documentElement,d=r.dataset.theme==='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);r.dataset.theme=d?'light':'dark'};
 const o=()=>{$('#drw').classList.toggle('open');$('#scrim').classList.toggle('open')};$('#bg').onclick=o;$('#scrim').onclick=o;
 seg($('#stSeg'),STATES,STATES[0][0],v=>{STATE=v;render()})}
let STATE;
function closePop(){const p=$('#pophost');if(p)p.remove();document.removeEventListener('click',outPop,true)}
function outPop(e){if(!e.target.closest('#pophost')&&!e.target.closest('[data-pb]'))closePop()}
function showPop(btn,opts,cur,cb){const had=$('#pophost')&&$('#pophost').dataset.for===btn.dataset.pb;closePop();if(had)return;const r=btn.getBoundingClientRect(),d=document.createElement('div');d.className='pop';d.id='pophost';d.dataset.for=btn.dataset.pb;d.style.cssText=`position:fixed;top:${r.bottom+4}px;left:${Math.max(8,Math.min(r.left,innerWidth-210))}px`;d.innerHTML=opts.map(([v,l,n])=>`<label style="min-height:36px"><input type="checkbox" value="${v}" ${!cur||cur.includes(v)?'checked':''}> ${l}${n!=null?` <span class="muted">${n}</span>`:''}</label>`).join('');document.body.append(d);d.style.maxHeight='55vh';d.style.overflow='auto';const h=d.offsetHeight;if(r.bottom+4+h>innerHeight-8)d.style.top=Math.max(8,r.top-h-4)+'px';d.onchange=()=>{const vals=$$('input',d).filter(i=>i.checked).map(i=>i.value);cb(vals.length===opts.length?null:vals)};setTimeout(()=>document.addEventListener('click',outPop,true),0)}

STATE=STATES[0][0];

const ES={APPROVED:['success','Aprobada'],REGULAR:['accent','Regular'],IN_PROGRESS:['accent','Cursando'],FAILED:['danger','Desaprobada'],DROPPED:['neutral','Dada de baja'],ENROLLED:['neutral','Inscripta']};
const CUR=[
 {id:11,m:'Historia del Arte I',c:'A',y:1,t:'1.er cuatrimestre',s:'APPROVED',a:1,fs:8.5,ft:'Final',as:92,h:'Lun 18:30–21:30',ti:'Marcos Peña',ad:'—',g:[['Parcial',1,8,'14/04/2026'],['Parcial',2,9,'09/06/2026'],['TP',1,9,'31/03/2026'],['Final',1,8.5,'07/07/2026']]},
 {id:12,m:'Gestión de Proyectos Culturales',c:'B',y:1,t:'1.er cuatrimestre',s:'FAILED',a:1,fs:null,ft:null,as:71,h:'Mié 18:30–21:30',ti:'Julia Ferrero',ad:'Raúl Díaz',g:[['Parcial',1,3,'15/04/2026'],['Parcial',2,4,'10/06/2026'],['TP',1,5,'02/04/2026']]},
 {id:13,m:'Gestión de Proyectos Culturales',c:'A',y:1,t:'2.º cuatrimestre',s:'REGULAR',a:2,fs:null,ft:null,as:88,h:'Jue 18:30–21:30',ti:'Julia Ferrero',ad:'—',g:[['Parcial',1,7,'16/09/2026'],['Parcial',2,8,'28/10/2026'],['TP',1,8,'09/09/2026'],['TP',2,7.5,'21/10/2026']]},
 {id:14,m:'Teoría Estética',c:'A',y:2,t:'2.º cuatrimestre',s:'IN_PROGRESS',a:1,fs:null,ft:null,as:95,h:'Vie 18:30–21:30',ti:'Ana Lombardi',ad:'—',g:[['Parcial',1,9,'18/09/2026']]},
 {id:15,m:'Políticas Culturales',c:'B',y:2,t:'2.º cuatrimestre',s:'ENROLLED',a:1,fs:null,ft:null,as:null,h:'Mar 18:30–21:30',ti:'Hernán Costa',ad:'—',g:[]}];
const OBL=['Antropología Cultural','Producción de Eventos','Legislación Cultural','Seminario de Tesis','Práctica Profesional I','Práctica Profesional II'];
const EL=[['Electivas humanísticas',1,2,false],['Electivas de gestión',2,2,true]];
let TAB='ac',ENR='p',SEL=11,OPEN=null,fY=null,fE=null,pop=null,showObl=false;
const f=x=>x==null?'—':String(x).replace('.',',');
function rowsF(){return CUR.filter(c=>(!fY||fY.includes(String(c.y)))&&(!fE||fE.includes(c.s)))}
function tableC(){const r=rowsF();const open=OPEN?CUR.find(c=>c.id===OPEN):null;
 return `<div class="hs"><div class="hsc" id="hsc"><table class="grid"><thead><tr><th class="stk" style="min-width:150px;max-width:150px">Materia</th><th><button class="thb fbtn ${fY?'act':''}" data-pb="y">Año ▾</button></th><th><button class="thb fbtn ${fE?'act':''}" data-pb="e">Estado ▾</button></th><th class="num">Intento</th><th class="num">Nota final</th><th class="num">Asist.</th></tr></thead><tbody>${r.map(c=>`<tr class="click" data-x="${c.id}"><td class="stk" style="min-width:150px;max-width:150px"><b style="font-weight:600;font-size:13px;display:block;line-height:1.25">${c.m}</b><span class="muted">Com. ${c.c} ${OPEN===c.id?'⌃':'⌄'}</span></td><td class="muted">${c.y}.º · ${c.t.slice(0,3)==='1.e'?'1C':'2C'}</td><td>${tag(...ES[c.s])}</td><td class="num">${c.a}</td><td class="num"><b>${f(c.fs)}</b></td><td class="num">${c.as==null?'—':f(c.as)+'%'}</td></tr>${OPEN===c.id?`<tr><td colspan="6" class="stk" style="position:sticky;left:0;background:var(--accent-soft);white-space:normal"><div style="width:calc(var(--hw,330px) - 24px)" class="col"><div class="muted">${c.h}</div><div class="muted">Titular ${c.ti}${c.ad!=='—'?' · Adjunto '+c.ad:''}</div><button class="btn out" data-ev="${c.id}" style="height:40px;width:fit-content">Ver notas →</button></div></td></tr>`:''}`).join('')||`<tr><td colspan="6" class="stk" style="position:static">${empty('🔎','Sin resultados','Probá con otro filtro.')}</td></tr>`}</tbody></table></div><div class="hsm" id="hsm" aria-hidden="true">›</div></div>`}
function acad(){
 const sel=`<div class="fld" style="max-width:360px"><label for="en">Inscripción</label><select id="en"><option value="p" ${ENR==='p'?'selected':''}>Tecnicatura en Gestión Cultural · Carrera</option><option value="c" ${ENR==='c'?'selected':''}>Fotografía digital · Curso</option></select></div>`;
 if(ENR==='c')return sel+`<div class="statg"><div class="glass stat"><div class="l">Módulos pendientes</div><div class="v">2</div></div><div class="glass stat"><div class="l">Elegible para completar</div><div style="margin-top:10px">${tag('neutral','Todavía no')}</div></div></div><div class="glass card col"><h2>Módulos pendientes</h2><div class="row">${['Edición y revelado','Fotografía de producto'].map(m=>`<span class="tag t-neutral">${m}</span>`).join('')}</div></div>`;
 return sel+`<div class="statg st"><div class="glass stat"><div class="l">Créditos</div><div class="v">62 <span class="muted" style="font-size:14px">/ 120</span></div><div class="bar" style="margin-top:8px"><i style="width:51.7%"></i></div></div><div class="glass stat"><div class="l">Promedio general</div><div class="v">7,84</div></div><div class="glass stat"><div class="l">Condición</div><div style="margin-top:10px">${tag('success','Alumno regular')}</div></div><div class="glass stat"><div class="l">Elegible para egresar</div><div style="margin-top:10px">${tag('neutral','Todavía no')}</div></div></div>
 <div class="glass card col"><h2>Cursadas</h2>${tableC()}</div>
 <div class="glass card col"><div class="row sp"><h2>Obligatorias pendientes · ${OBL.length}</h2><button class="btn ghost" id="to">${showObl?'Ocultar':'Ver lista'}</button></div>${showObl?`<div class="row">${OBL.map(m=>`<span class="tag t-neutral">${m}</span>`).join('')}</div>`:''}<h2 style="margin-top:6px">Grupos de electivas</h2>${EL.map(e=>`<div class="row" style="flex-wrap:nowrap"><span style="flex:1;min-width:0">${e[0]}</span><span class="muted">${e[1]} de ${e[2]}</span>${tag(e[3]?'success':'warning',e[3]?'Cumplido':'Falta')}</div>`).join('')}</div>`}
function evalu(){const c=CUR.find(x=>x.id===SEL);
 const sel=`<div class="muted">Tecnicatura en Gestión Cultural · Carrera</div><div class="fld" style="max-width:420px"><label for="cu">Cursada</label><select id="cu">${CUR.map(x=>`<option value="${x.id}" ${x.id===SEL?'selected':''}>${x.m} · Com. ${x.c} · ${x.y}.º ${x.t.slice(0,3)}</option>`).join('')}</select></div>`;
 if(!c.g.length)return sel+`<div class="glass card">${empty('📝','Sin notas cargadas','Esta cursada todavía no tiene notas.')}</div>`;
 return sel+`<div class="glass card col"><div class="row sp"><div class="row">${tag(...ES[c.s])}${c.fs?`<span class="muted">Nota final <b style="color:var(--ink)">${f(c.fs)}</b></span>`:''}</div></div><div class="tw"><table class="grid" style="width:100%"><thead><tr><th>Ítem</th><th class="num">N.º</th><th class="num">Nota</th><th>Fecha</th></tr></thead><tbody>${c.g.map(g=>`<tr><td><b style="font-weight:600">${g[0]}</b></td><td class="num">${g[1]}</td><td class="num">${f(g[2])}</td><td class="muted">${g[3]}</td></tr>`).join('')}</tbody></table></div></div>`}
function wire(){const e=$('#en');if(e)e.onchange=()=>{ENR=e.value;draw()};const cu=$('#cu');if(cu)cu.onchange=()=>{SEL=+cu.value;draw()};
 $$('[data-pb]').forEach(b=>b.onclick=()=>{const k=b.dataset.pb;if(k==='y')showPop(b,[...new Set(CUR.map(c=>String(c.y)))].map(v=>[v,v+'.º año']),fY,v=>{fY=v;closePop();draw()});else showPop(b,Object.keys(ES).map(v=>[v,ES[v][1]]),fE,v=>{fE=v;closePop();draw()})});
 $$('tr[data-x]').forEach(t=>t.onclick=()=>{const i=+t.dataset.x;OPEN=OPEN===i?null:i;draw()});
 $$('[data-ev]').forEach(b=>b.onclick=()=>{SEL=+b.dataset.ev;TAB='ev';render()});const t=$('#to');if(t)t.onclick=()=>{showObl=!showObl;draw()};
 const n=$('#hsc');if(n){const m=$('#hsm'),u=()=>m.classList.toggle('on',n.scrollWidth-n.clientWidth-n.scrollLeft>6);n.parentNode.style.setProperty('--hw',n.clientWidth+'px');n.onscroll=u;u()}}
function draw(){closePop();const b=$('#pane');b.innerHTML=TAB==='ac'?acad():evalu();wire()}
function render(){const v=$('#view');
 const hd=STATE==='loading'?sk(1,36):STATE==='error'?'<span class="muted">No se pudo cargar el legajo.</span>':`<div class="row"><div><h1>Suárez, Valentina</h1><div class="muted">DNI 41.236.587</div></div>${tag('success','Activo')}</div>`;
 v.innerHTML=`<div class="col"><a class="back">← Volver a Alumnos</a></div><div class="glass card col">${hd}<div id="tabs"></div><div id="pane" class="col"></div></div>`;
 seg($('#tabs'),[['dp','Datos personales'],['ac','Académico'],['ev','Evaluación'],['fi','Financiero']],TAB,x=>{if(x==='dp'||x==='fi'){toast('Pestaña existente del legajo');setTimeout(render,0);return}TAB=x;draw()});
 $('#tabs').classList.add('full');
 const p=$('#pane');
 if(STATE==='loading'){p.innerHTML=`<div class="statg">${[1,2,3,4].map(()=>`<div class="glass stat">${sk(1,12)}${sk(1,28)}</div>`).join('')}</div>${sk(5,40)}`;return}
 if(STATE==='error'){p.innerHTML=empty('⚠️','No se pudo cargar '+(TAB==='ac'?'el avance académico':'las notas'),'Revisá tu conexión e intentá de nuevo.','<button class="btn out" onclick="STATE=\'data\';render()">Reintentar</button>');return}
 if(STATE==='empty'){p.innerHTML=empty('🎓','Sin inscripciones','Este alumno todavía no se inscribió a una carrera ni a un curso.');return}
 draw()}

const boot=()=>{mountShell();render()};document.readyState==='loading'?document.addEventListener('DOMContentLoaded',boot):boot();
</script>

```
