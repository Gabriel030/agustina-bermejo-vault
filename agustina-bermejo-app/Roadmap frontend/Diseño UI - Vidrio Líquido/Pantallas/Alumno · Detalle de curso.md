---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Alumno · Detalle de curso
rol: Alumno
archivo original: detalle-curso.html
artifact: https://claude.ai/artifact/F91ybrS2Xw7vnkYfBUBQvb
diseño: Dirección B (Épica 26, tokens de tokens-b.css)
estado: mockup aprobado por Gabriel el 14-nov-2026 tal cual
---

# Alumno · Detalle de curso

Detalle de una inscripción a curso (ruta propuesta /alumno/mis-cursos/:id). Cierra el hallazgo I2 del análisis de flujos (8-nov): hoy la tarjeta de Mis cursos no lleva a ningún lado. Requiere GET /me/course-enrollments/{id} (no existe); asistencia, riesgo y notas salen de /me/course-section-enrollments/* (ya existen). Avisos, aula, fecha de fin y total de clases requieren endpoint nuevo y no se muestran.

## Componentes a usar
- `PageContainer`, `Breadcrumb`/`useBreadcrumb`, `StatusPill`, `ProgressBar`, `EmptyState`, `Skeleton`, `Table` dentro de superficie B, `Tabs segmented` (lista de entrada), `Button outline` (Reintentar).
- Superficie de card B (reemplaza a `GlassCard`: borde fino, sin blur ni sombra).
- Componente nuevo: acordeón de materia (`Collapsible`/CLI de shadcn) porque ninguno del catálogo cubre secciones expandibles.
- Reuso de la lógica de riesgo de `SeccionAsistencia` (cursada de materia de carrera).
- Cambio en `AlumnoMisCursos`: `GlassCard interactive` con enlace al detalle.

## Revisión ux-advisor
Previa (incorporado): una sola barra de progreso y sin cards KPI duplicadas; acordeón por materia (un curso puede tener varias); 3 KPIs en grilla compacta; riesgo de quedar libre con patrón success/warning/danger y sin usar el acento; lista de espera con un único estado vacío; Pagos sin lista de inscripciones, sin buscador y sin botón de contacto inventado; toggle de ítem Pagos en el menú.
Final (incorporado): asistencia calculada desde una sola fuente (ausentes / clases); sin tooltips para información clave (texto visible en Pagos y en el avance); se conserva scroll y foco al abrir una materia; aria-controls y tabindex en tablas.
Descartado o diferido: copiar el shell B completo (salta al contenido, trampa de foco, toggle de tema): se deja como deuda del mock, el shell real ya lo resuelve; tabla con "Ver todas" y color del pill de nota según aprobación: se resuelven al implementar. Tampoco se pudo renderizar en navegador: la revisión fue por código.

## Código fuente

```html
<title>Detalle de curso del alumno</title>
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
.hdr{display:flex;justify-content:space-between;align-items:flex-start;gap:12px;flex-wrap:wrap}
.prog{padding:14px 18px;display:flex;flex-direction:column;gap:10px}.pr-h{display:flex;justify-content:space-between;align-items:center;font-size:13px;color:var(--ink-soft);font-weight:600}.pr-h b{font-family:var(--font-h);font-size:20px;color:var(--ink)}
.bar{height:8px;border-radius:999px;background:var(--neutral-bg);overflow:hidden}.bar i{display:block;height:100%;background:var(--accent);border-radius:999px}.bar.sm{height:6px}
.note2{display:flex;gap:10px;align-items:center;padding:12px 16px;color:var(--ink-soft);background:var(--neutral-bg)}
.stack{display:flex;flex-direction:column;gap:12px}
.sec{overflow:hidden}.sh{display:flex;align-items:center;gap:12px;width:100%;border:0;background:none;padding:14px 18px;text-align:left;min-height:56px}.sh:hover{background:var(--row-hover)}
.sh-t{flex:1;min-width:0}.sh-t h2{font-size:14.5px}.sh-t small{color:var(--ink-faint);font-size:12.5px}.chev{transition:transform .15s;color:var(--ink-faint);display:grid}
.sb{border-top:1px solid var(--border);padding:16px 18px;display:flex;flex-direction:column;gap:20px}
.dl{display:grid;gap:12px;grid-template-columns:repeat(auto-fit,minmax(min(100%,190px),1fr));margin:0}.dl dt{font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-faint);font-weight:600}.dl dd{margin:2px 0 0;font-weight:600}
.h{margin-bottom:10px}
.kp{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:1px;background:var(--border);border:1px solid var(--border);border-radius:var(--r-control);overflow:hidden}
.kp div{background:var(--surface);padding:10px 14px;display:flex;flex-direction:column;gap:2px}.kp span{font-size:11.5px;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-faint);font-weight:600}.kp b{font-family:var(--font-h);font-size:22px}
.rk{display:flex;gap:10px;align-items:flex-start;margin:10px 0;font-weight:600;font-size:13px}.rk .i{margin-top:1px}
.tw{overflow-x:auto;border:1px solid var(--border);border-radius:var(--r-control);margin-top:10px}
table{width:100%;border-collapse:collapse}th{background:var(--table-head);text-align:left;font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-soft);padding:0 14px;height:40px;border-bottom:1px solid var(--border)}
td{padding:0 14px;height:48px;border-top:1px solid var(--border)}tbody tr:first-child td{border-top:0}tbody tr:hover{background:var(--row-hover)}.r{text-align:right}
.mut{color:var(--ink-faint);margin:0}
.tabs{display:inline-flex;gap:2px;padding:3px;background:var(--neutral-bg);border-radius:var(--r-control);align-self:flex-start}
.tabs button{border:0;background:transparent;border-radius:6px;min-height:36px;padding:0 14px;font-weight:600;color:var(--ink-soft)}.tabs button[aria-pressed=true]{background:var(--surface);color:var(--ink)}
.cnt{display:inline-block;margin-left:4px;background:var(--neutral-bg);border-radius:999px;padding:0 7px;font-size:11.5px}
.grid{display:grid;gap:12px;grid-template-columns:repeat(auto-fill,minmax(min(100%,300px),1fr))}
.cc{display:flex;flex-direction:column;gap:12px;padding:18px;text-decoration:none;color:inherit}.cc:hover{border-color:var(--accent);background:var(--row-hover)}
.cc-h{display:flex;justify-content:space-between;align-items:center}.cc-i{width:40px;height:40px;border-radius:var(--r-control);background:var(--accent-soft);color:var(--accent);display:grid;place-items:center}
.cc b{display:block;font-family:var(--font-h);font-size:14.5px}.cc small{color:var(--ink-faint)}.cc-go{display:flex;align-items:center;justify-content:flex-end;color:var(--accent);font-weight:600;font-size:13px}
</style>
<div id="tb"></div><div class="frame" id="frame"></div>
<div class="notes"><b>Notas de diseño (fuera de la pantalla)</b><ul>
<li><b>Requiere endpoint nuevo:</b> <code>GET /me/course-enrollments/{id}</code> (hoy solo existe el listado). Alcanza con los campos de <code>MyCourseEnrollmentResponse</code> (curso, estado, inscripción, finalización, avance).</li>
<li><b>Ya existe en el contrato:</b> cursadas por materia (<code>/me/course-section-enrollments</code>: comisión, docentes, horario, estado, nota final), asistencia, riesgo y notas por cursada. Falta definir cómo se vincula una inscripción con sus cursadas (campo <code>courseEnrollmentId</code>, ya presente).</li>
<li><b>Requiere endpoint nuevo o dato nuevo, por eso no se muestra:</b> avisos del curso, aula, fecha de fin del curso, cantidad total de clases, qué mide exactamente el avance (<code>progressPercent</code>).</li>
<li><b>Cambio en Mis cursos:</b> la tarjeta pasa a ser clickeable (hoy no lo es) y entra al detalle.</li>
<li><b>Facturación apagada:</b> esta pantalla no usa ningún endpoint de billing, no necesita variante.</li>
<li><b>Pendiente de definir:</b> qué mide el avance. Se muestra solo con la leyenda «informado por el instituto» y se oculta en las bajas; si no se define, conviene sacar la barra. La asistencia se calcula como ausentes / clases (las justificadas no restan); si el back manda <code>absencePercent</code>, se muestra ese valor.</li><li><b>Deuda del mock (el shell real ya lo resuelve):</b> falta enlace «Saltar al contenido», trampa de foco del drawer y toggle de tema en el header. La tabla de asistencia real debería mostrar las últimas 5 con «Ver todas».</li><li>Datos de ejemplo ficticios. Estados de asistencia (Presente/Ausente/Justificada) tomados de las reglas de negocio; los códigos reales del enum hay que verificarlos al implementar.</li></ul></div>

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
const S={theme:null,w:'100%',st:'ENROLLED',view:'detail',open:0,drawer:false};
const FONTS='';
const SECS=[
 {name:'Planillas y fórmulas',sec:'Comisión A',tit:'Marcos Ledesma',adj:'Julieta Roldán',sch:'Martes y jueves, 18:30 a 20:30',status:'IN',final:null,
  att:[['03/03','P'],['05/03','P'],['10/03','A'],['12/03','P'],['17/03','J'],['19/03','P'],['24/03','P'],['26/03','P']],risk:{pct:25,max:30,calc:true,libre:false},
  grades:[['Parcial 1','7,50','02/04/2026'],['Trabajo práctico 1','9,00','16/04/2026']]},
 {name:'Tablas dinámicas y reportes',sec:'Comisión B',tit:'Rocío Aguirre',adj:null,sch:'Sábados, 09:00 a 12:00',status:'IN',final:null,
  att:[['07/03','P'],['14/03','P'],['21/03','A'],['28/03','A'],['04/04','A']],risk:{pct:60,max:30,calc:true,libre:true},grades:[]}];
const ST={ENROLLED:['Cursando','p-s'],APPROVED:['Aprobado','p-s'],WITHDRAWN:['Dado de baja','p-n'],WAITLISTED:['En lista de espera','p-w']};
const AS={P:['Presente','p-s'],A:['Ausente','p-d'],J:['Justificada','p-n']};
const pill=(t,c,d)=>`<span class="pill ${c}${d?' dot':''}">${t}</span>`;
function secData(s){
 if(S.st==='APPROVED')return {...s,status:'AP',final:s.name.startsWith('Planillas')?'8,50':'7,00',risk:{...s.risk,libre:false}};
 if(S.st==='WITHDRAWN')return {...s,status:'DR'};return s}
function risk(r){
 if(!r.calc)return '';
 if(r.libre)return `<div class="rk" style="color:var(--danger-ink)">${ic('warn')}<span>Inasistencias: ${r.pct}%, por encima del máximo de ${r.max}%. Quedaste libre en esta materia. Consultá con tu preceptor.</span></div>`;
 if(r.pct>=r.max*0.7)return `<div class="rk" style="color:var(--warning-ink)">${ic('warn')}<span>Inasistencias: ${r.pct}% (máximo ${r.max}%). Justificá tus faltas a tiempo.</span></div>`;
 return `<div class="rk" style="color:var(--success-ink)">${ic('chk')}<span>Inasistencias: ${r.pct}% (máximo ${r.max}%). Estás en regla.</span></div>`}
function secBlock(s0,i){
 const s=secData(s0),open=S.open===i;
 const stp=S.st==='WITHDRAWN'?pill('Baja','p-n'):s.final?pill('Nota final '+s.final,'p-s'):pill('En curso','p-s','dot');
 const tot=s.att.length,aus=s.att.filter(a=>a[1]==='A').length,jus=s.att.filter(a=>a[1]==='J').length;
 s.risk={...s.risk,pct:Math.round(100*aus/tot),libre:100*aus/tot>s.risk.max};
 return `<section class="card sec"><button class="sh" data-k="open" data-v="${open?-1:i}" aria-expanded="${open}" aria-controls="p${i}"><div class="sh-t"><h2>${s.name}</h2><small>${s.sec}</small></div>${stp}<span class="chev" style="transform:rotate(${open?180:0}deg)">${ic('down')}</span></button>
 ${open?`<div class="sb" id="p${i}">
  <dl class="dl"><div><dt>Docente titular</dt><dd>${s.tit}</dd></div>${s.adj?`<div><dt>Docente adjunto</dt><dd>${s.adj}</dd></div>`:''}<div><dt>Horario</dt><dd>${s.sch}</dd></div></dl>
  <div><h2 class="h">Asistencia</h2>
   <div class="kp"><div><span>Clases</span><b>${tot}</b></div><div><span>Ausentes</span><b>${aus}</b></div><div><span>Justificadas</span><b>${jus}</b></div></div>
   ${risk(s.risk)}
   <div class="tw" tabindex="0"><table><thead><tr><th>Fecha</th><th>Estado</th></tr></thead><tbody>${s.att.map(a=>`<tr><td>${a[0]}/2026</td><td>${pill(AS[a[1]][0],AS[a[1]][1])}</td></tr>`).join('')}</tbody></table></div></div>
  <div><h2 class="h">Notas</h2>${s.grades.length?`<div class="tw" tabindex="0"><table><thead><tr><th>Evaluación</th><th>Fecha</th><th class="r">Nota</th></tr></thead><tbody>${s.grades.map(g=>`<tr><td>${g[0]}</td><td>${g[2]}</td><td class="r"><b>${g[1]}</b></td></tr>`).join('')}</tbody></table></div>`:`<p class="mut">Todavía no hay notas cargadas.</p>`}</div>
 </div>`:''}</section>`}
function detail(){
 if(S.st==='LOADING')return `<div class="sk" style="height:28px;width:55%"></div><div class="sk" style="height:84px"></div><div class="sk" style="height:64px"></div><div class="sk" style="height:64px"></div>`;
 if(S.st==='ERROR')return `<div class="card empty"><div class="ico">${ic('warn')}</div><b>No pudimos cargar tu curso</b><p>Revisá tu conexión e intentá de nuevo.</p><button class="btn" data-k="st" data-v="ENROLLED">Reintentar</button></div>`;
 const [lab,cls]=ST[S.st];
 const head=`<div class="crumb"><a href="#" data-go="Mis cursos">Mis cursos</a><span>/</span><span>Excel para la gestión administrativa</span></div>
 <div class="hdr"><div><h1>Excel para la gestión administrativa</h1><p class="sub">Inscripto el 12/02/2026${S.st==='APPROVED'?' · Finalizado el 28/06/2026':''}${S.st==='WITHDRAWN'?' · Baja el 09/04/2026':''}</p></div>${pill(lab,cls,S.st==='ENROLLED')}</div>`;
 if(S.st==='WAITLISTED')return head+`<div class="card empty"><div class="ico">${ic('clock')}</div><b>Estás en lista de espera</b><p>Cuando se libere un lugar te inscribimos y te avisamos. Hasta entonces no hay asistencia ni notas.</p></div>`;
 const prog=S.st==='APPROVED'?100:S.st==='WITHDRAWN'?35:62;
 return head+`${S.st==='WITHDRAWN'?'':`<div class="card prog"><div class="pr-h"><span>Avance del curso</span><b>${prog}%</b></div><div class="bar" role="progressbar" aria-valuenow="${prog}" aria-valuemin="0" aria-valuemax="100" aria-label="Avance del curso"><i style="width:${prog}%"></i></div><small class="mut">Avance informado por el instituto.</small></div>`}
 ${S.st==='WITHDRAWN'?`<div class="card note2">${ic('info')}<span>Te diste de baja de este curso. Ves tus datos hasta la baja, sin cambios.</span></div>`:''}
 <div class="stack">${SECS.map(secBlock).join('')}</div>`}
function listView(){
 const rows=[['Excel para la gestión administrativa','ENROLLED',62,'12/02/2026'],['Atención al cliente','APPROVED',100,'05/09/2025']];
 return `<h1>Mis cursos</h1><div class="tabs"><button aria-pressed="true">En curso <span class="cnt">1</span></button><button>Terminados <span class="cnt">1</span></button></div>
 <div class="grid">${rows.slice(0,1).map(r=>`<a href="#" class="card cc" data-go="detalle"><div class="cc-h"><div class="cc-i">${ic('book')}</div>${pill(ST[r[1]][0],ST[r[1]][1],1)}</div><div><b>${r[0]}</b><small>Inscripto el ${r[3]}</small></div><div class="bar sm"><i style="width:${r[2]}%"></i></div><span class="cc-go">Ver detalle ${ic('chev')}</span></a>`).join('')}</div>`}
function render(){
 const old=$('#main'),keep=old?old.scrollTop:0,ae=document.activeElement,aeK=ae&&ae.dataset?ae.dataset.v:null;
 const m=S.view==='list'?listView():detail();
 $('#frame').innerHTML=shellHTML('Mis cursos',m);
 $('#tb').innerHTML=toolbar([{k:'view',l:'Pantalla',o:[['detail','Detalle'],['list','Lista (entrada)']]},{k:'st',l:'Estado',o:[['ENROLLED','Cursando'],['APPROVED','Aprobado'],['WITHDRAWN','Baja'],['WAITLISTED','Lista de espera'],['LOADING','Cargando'],['ERROR','Error']]},{k:'theme',l:'Tema',o:[['light','Claro'],['dark','Oscuro']]},{k:'w',l:'Ancho',o:[['100%','Escritorio'],['390px','Móvil 390']]}]);
 const mn=$('#main');if(mn)mn.scrollTop=keep;if(aeK!==null&&ae.classList&&ae.classList.contains('sh')){const f=document.querySelector('.sh[aria-controls="p'+S.open+'"]')||document.querySelector('.sh');f&&f.focus({preventScroll:true})}}
window.onGo=g=>{if(g==='detalle'){S.view='detail'}else if(g==='Mis cursos'){S.view='list'}render()};
bindTools(render);render();
</script>
```
