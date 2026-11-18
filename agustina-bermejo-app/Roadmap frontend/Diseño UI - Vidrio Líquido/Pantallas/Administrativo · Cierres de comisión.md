---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Cierres de comisión
rol: Administrativo
archivo original: Administrativo · Cierres de comisión.html
artifact: https://claude.ai/artifact/6PE7cXBTWq7yRxF6ZXqovt
diseño: Dirección B
estado: mockup en revisión
---

# Administrativo · Cierres de comisión

Punto de entrada del Administrativo (y consulta del Director) para aprobar y cerrar el acta ACTA-AAAA-NNNN con libro y folio. Elegido por Gabriel: listado propio con ítem de menú propio. La acción por fila lleva a la planilla existente; aprobar se hace solo en la planilla.

## Qué muestra
- KPI clicables que son el único control de estado: Todas, Para aprobar (confirmadas por el docente), Pendientes, Cerradas, Reabiertas. Los contadores respetan término y búsqueda.
- Buscador por materia o comisión; select de término (alcance); "Limpiar filtros" solo si hay filtros.
- Tabla con primera columna fija (Materia con la comisión debajo en gris): Docente, Término, Alumnos, Promocionan, A revisar (alertas + promoción condicionada), Estado (una sola `StatusPill`), Última novedad (fecha + hecho), Acta (número y "Libro · Folio"), acción.
- Orden fijo: confirmadas, reabiertas, pendientes, cerradas (más reciente primero). Paginación de 10.
- Acción: «Abrir planilla»; en filas cerradas «Ver acta». Mismo botón outline en todas las filas (el CTA gradient es uno por vista y esta pantalla no tiene).
- Tonos: Confirmada = accent, Cerrada = success, Reabierta = warning, Pendiente = neutral con punto. Nada en danger.

## Componentes a usar
- `PageContainer` (título y subtítulo), `GlassCard`, `StatusPill`, `Button` (outline), `Buscador`/`Input`, `NativeSelect`, `Paginador`, `EmptyState`, `LoadErrorState`, `Skeleton`, `toast`.
- `DataTable` con `mobileLayout="scroll"` y `minWidth`.
- **Componente nuevo / a extender:** KPI clicable como filtro (`StatCard` hoy no es clicable; agregar `onClick` y `pressed`, o un `KpiFilterChip`). **Primera columna fija:** ya existe en `DataTable` de `origin/develop` (verificado: `meta.sticky` en `DataTable.jsx` L102 y L415 con sombra `--sh-sticky-left`, `meta.rowHeader` L407, `overscroll-x-contain` L455). Se usa `meta: { sticky: true, rowHeader: true }` en la columna Materia con `mobileLayout="scroll"`; no hay componente nuevo.
- Textos de la columna "A revisar": tooltip con `InfoTip` (el mockup usa `title` solo como maqueta).

## Revisión ux-advisor
Previa (incorporado): fusionar los tres controles de estado en uno solo (KPI), una sola columna "A revisar" en vez de tres numéricas, "Última novedad" con el hecho debajo de la fecha, botón de fila idéntico, tonos sin danger, orden por defecto visible, "Limpiar" condicional, `aria-live` en el conteo.
Previa (justificado distinto): ux-advisor recomendaba Tabs segmented con KPI no clicables; se usaron KPI clicables porque Gabriel los pidió como filtro, y se descartó el filtro Excel de estado para no duplicar. Sugería estado "Sin iniciar"; se fusionó en "Pendiente del docente".
Mockup terminado (incorporado): contadores KPI sobre las filas filtradas por término y búsqueda, columna Término, "Ver acta" en cerradas, clase `sr-only`, tooltip enfocable. Pendiente en implementación: estados cargando y error (`Skeleton`, `LoadErrorState`).
Mockup terminado (justificado): se mantiene el select de término como alcance además de la columna Término (Gabriel pidió filtro por término; el filtro Excel de columna sería equivalente y puede reemplazarlo si se prefiere).

## Spec de implementación

### Backend: `GET /commission-closures`
- Parámetros: `status` (ClosureStatus, opcional), `termId` (opcional), `q` (opcional, materia o comisión, sin tildes ni mayúsculas), `page` (base 0), `size` (default 10, máx. 50).
- Orden fijo en el servidor: TEACHER_CONFIRMED, REOPENED, DRAFT_AVAILABLE, CLOSED; dentro de cada grupo, fecha de novedad descendente (confirmedAt, reopenedAt o closedAt) y luego nombre.
- Respuesta (patrón `AuthorizationRequestPageResponse`): `{items, page, size, totalElements, counts}`; `counts` = `{all, teacherConfirmed, draftAvailable, closed, reopened}` calculado con `termId` y `q` pero SIN `status`, para los KPI.
- `CommissionClosureListItemResponse`: `sectionKind` (PROGRAM|COURSE), `sectionId`, `closureId` (null si no hay fila), `subjectName`, `sectionName`, `termId`, `termLabel`, `instructorNames` (lista; el front muestra el primero y "+N"), `studentCount` (activos, sin bajas), `promoteCount` (null si DRAFT_AVAILABLE), `toReviewCount` (alumnos con alerta o promoción condicionada), `status`, `statusDate` y `statusFact` (enum: CONFIRMED, REOPENED, CLOSED, NOT_DELIVERED), `reportNumber`, `reportVersion`, `book`, `folio` (nullos si no está cerrada).
- Alcance (decidido por Gabriel): todas las comisiones de términos ya finalizados. Las sin fila de cierre (la fila se crea recién al leer la planilla: `CommissionClosureSheetReader`, `createDraftClosure`) se incluyen como DRAFT_AVAILABLE («Pendiente del docente»), con `closureId` null y conteos en null. No existe un estado «Sin iniciar» aparte. Término: select y columna visibles.
- Los conteos de promocionan y a revisar salen de `commission_closure_student` (snapshot) cuando existe; para comisiones sin snapshot no se calculan (null), para no reimplementar el cálculo de la planilla en el listado.
- Un solo query paginado con proyección y agregados por `closure_id` (sin N+1); índice por `(status)` si el plan lo pide.

### Autorización
`@PreAuthorize("hasAnyRole('ADMINISTRATIVO','DIRECTOR')")`. El Director solo ve el listado y entra a la planilla, donde ya tiene Reabrir y Excepciones. Docente y Preceptor no acceden. La aprobación sigue siendo solo `ADMINISTRATIVO` en la planilla.

### Menú y ruta
- Ítem «Cierres de comisión» (slug `cierres-de-comision`, ícono `ClipboardCheck` o `FileSignature`) en `roleMenu.js` para `administrativo` y `director`, junto a «Mesas de examen»; en el menú agrupado del director va en el grupo académico.
- Ruta del listado: `/{rol}/cierres-de-comision` (rol = administrativo | director). Ruta de la planilla desde el listado: `/{rol}/cierre-de-comision/:sectionId?type=PROGRAM|COURSE`.
- La ruta de la planilla `/{rol}/cierre-de-comision/:sectionId?type=` la registra el PR #797 (CC-FE-2); este trabajo no la toca.
- Si el módulo de evaluación o el de cierres se apaga por instituto, el ítem y la ruta pasan por `ModuleGate`.

### Paquetes (cada uno <=100k tokens)
- **CL-BE-1 (backend, ~60k):** `ListCommissionClosuresUseCase` + servicio en `evaluation/usecase/closure`, especialista `CommissionClosureListReader` con query paginada y `counts`, DTOs, endpoint con `@PreAuthorize`, tests (filtros, orden, conteos con filtros, sección sin fila, autorización por rol, sin N+1), `package-info`, ArchitectureTest/ModularityTest.
- **CL-FE-1 (front, ~40k):** KPI clicable como filtro (`StatCard` con `onClick` y `pressed`, o `KpiFilterChip`) con tests y actualizar `components.md`. La columna fija ya existe en `DataTable`.
- **CL-FE-2 (front, ~80k):** página `ClosureListPage` (hook `useClosureList`, URL como fuente de verdad de `status`, `termId`, `q`, `page`), ítem de menú y ruta del listado para ambos roles, estados cargando/error/vacío, tests. Depende de CL-BE-1, CL-FE-1 y #797 (ruta de la planilla); el hook puede arrancar con fixture hasta que CL-BE-1 se mergee.

## Código fuente
```html
<title>Cierres de comisión</title>
<meta name="claude:viewport-fit-sides" content="cover">
<style>
/* Layout: encabezado, KPI clicables, barra de búsqueda/término, tabla con primera columna fija, paginación. Dirección B (tokens-b.css). */
:root{--bg:oklch(97.3% .003 265);--surface:oklch(100% 0 0);--head:oklch(96% .005 258);--border:oklch(92.1% .009 265);--ink:oklch(23.3% .024 274);--soft:oklch(44.8% .034 270);--faint:oklch(51.5% .033 270);--accent:oklch(50.2% .092 226);--accent-soft:oklch(94.8% .018 218);--on-accent:oklch(100% 0 0);--ok:oklch(40.8% .082 160);--ok-bg:oklch(95.2% .022 160);--warn:oklch(45.4% .1 68);--warn-bg:oklch(95.8% .038 85);--neu:oklch(43.3% .032 271);--neu-bg:oklch(94.2% .007 261);--hover:oklch(96.5% .006 258);--font:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){--bg:oklch(19.2% .015 272);--surface:oklch(23.2% .02 272);--head:oklch(27% .023 270);--border:oklch(32.6% .026 270);--ink:oklch(94.9% .008 271);--soft:oklch(78.7% .023 272);--faint:oklch(67.1% .029 272);--accent:oklch(76.9% .104 218);--accent-soft:oklch(30% .037 222);--on-accent:oklch(19.2% .015 272);--ok:oklch(76.1% .135 157);--ok-bg:oklch(28.3% .045 154);--warn:oklch(79.4% .134 81);--warn-bg:oklch(29.1% .041 85);--neu:oklch(78.7% .023 272);--neu-bg:oklch(28.6% .023 271);--hover:oklch(27% .023 270);color-scheme:dark}}
:root[data-theme="dark"]{--bg:oklch(19.2% .015 272);--surface:oklch(23.2% .02 272);--head:oklch(27% .023 270);--border:oklch(32.6% .026 270);--ink:oklch(94.9% .008 271);--soft:oklch(78.7% .023 272);--faint:oklch(67.1% .029 272);--accent:oklch(76.9% .104 218);--accent-soft:oklch(30% .037 222);--on-accent:oklch(19.2% .015 272);--ok:oklch(76.1% .135 157);--ok-bg:oklch(28.3% .045 154);--warn:oklch(79.4% .134 81);--warn-bg:oklch(29.1% .041 85);--neu:oklch(78.7% .023 272);--neu-bg:oklch(28.6% .023 271);--hover:oklch(27% .023 270);color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font-family:var(--font);font-size:14px;line-height:1.45;padding-block:24px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
.wrap{max-width:1180px;margin:0 auto;display:flex;flex-direction:column;gap:16px}
.top{display:flex;flex-wrap:wrap;gap:8px 16px;justify-content:space-between;align-items:flex-start}
h1{font-size:22px;margin:0;text-wrap:balance}.sub{color:var(--soft);margin:4px 0 0}
.card{background:var(--surface);border:1px solid var(--border);border-radius:12px;padding:16px;min-width:0}
.btn{font:inherit;font-weight:600;border-radius:8px;padding:6px 12px;border:1px solid var(--border);background:var(--surface);color:var(--ink);cursor:pointer;min-height:36px;white-space:nowrap}
.btn:hover{background:var(--hover)}.btn[disabled]{opacity:.5;cursor:not-allowed}
:is(.btn,.kpi,input,select,a,.theme):focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.theme{font:inherit;color:var(--soft);background:none;border:1px solid var(--border);border-radius:8px;padding:6px 10px;cursor:pointer;min-height:36px}
.kpis{display:flex;flex-wrap:wrap;gap:8px}
.kpi{font:inherit;color:inherit;background:var(--surface);border:1px solid var(--border);border-radius:10px;padding:8px 14px;display:flex;align-items:baseline;gap:8px;cursor:pointer;min-height:44px}
.kpi b{font-size:22px;font-variant-numeric:tabular-nums;line-height:1.1}.kpi span{color:var(--soft)}
.kpi:hover{background:var(--hover)}.kpi[aria-pressed=true]{border-color:var(--accent);box-shadow:0 0 0 1px var(--accent);background:var(--accent-soft)}
.kpi[aria-pressed=true] span{color:var(--accent);font-weight:600}
.tools{display:flex;flex-wrap:wrap;gap:8px 12px;align-items:center;margin-bottom:12px}
.tools input,.tools select{font:inherit;color:var(--ink);background:var(--surface);border:1px solid var(--border);border-radius:8px;padding:6px 10px;min-height:40px}
.tools input{flex:1 1 240px;min-width:0;max-width:380px}
.linkbtn{background:none;border:0;font:inherit;color:var(--accent);font-weight:600;cursor:pointer;min-height:36px;padding:0 4px}
.count{color:var(--soft);margin-left:auto}
.tw{position:relative;border:1px solid var(--border);border-radius:10px;overflow:hidden}
.tbw{overflow:auto;max-width:100%;overscroll-behavior-x:contain}
table{width:100%;border-collapse:separate;border-spacing:0;min-width:1160px}
th,td{text-align:left;padding:8px 12px;border-bottom:1px solid var(--border);background:var(--surface);white-space:nowrap;vertical-align:middle;height:56px}
th{background:var(--head);font-weight:600;height:40px;font-size:12px;text-transform:uppercase;letter-spacing:.04em;color:var(--soft)}
tr:last-child td{border-bottom:0}
tr:hover td,tr:hover th[scope=row]{background:var(--hover)}
th:first-child,td:first-child{position:sticky;left:0;z-index:1;min-width:210px;max-width:240px;white-space:normal;border-right:1px solid var(--border);box-shadow:6px 0 8px -6px color-mix(in oklch,var(--ink) 25%,transparent)}
thead th:first-child{z-index:3}thead th{position:sticky;top:0;z-index:2}
th[scope=row]{background:var(--surface);text-transform:none;letter-spacing:0;font-size:14px;color:var(--ink);height:56px}
.n{text-align:right;font-variant-numeric:tabular-nums}
.mat a{color:var(--ink);font-weight:600;text-decoration:none}.mat a:hover{text-decoration:underline}
.mat small{display:block;color:var(--soft);font-weight:400}
.pill{display:inline-flex;align-items:center;gap:6px;padding:2px 10px;border-radius:999px;font-weight:600;font-size:12px}
.dot{width:6px;height:6px;border-radius:50%;background:currentColor}
.p-ok{background:var(--ok-bg);color:var(--ok)}.p-warn{background:var(--warn-bg);color:var(--warn)}.p-acc{background:var(--accent-soft);color:var(--accent)}.p-neu{background:var(--neu-bg);color:var(--neu)}
.fact{display:block;color:var(--faint);font-size:12px}.faint{color:var(--faint)}
.acta small{display:block;color:var(--soft)}
.tip{cursor:help;border-bottom:1px dotted var(--faint)}
.sr{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0)}
.swipe{display:none;color:var(--soft);font-size:12px;margin:8px 0 0}
.pager{display:flex;flex-wrap:wrap;gap:8px 12px;align-items:center;justify-content:space-between;margin-top:12px;color:var(--soft)}
.pager div{display:flex;gap:8px;align-items:center}
.empty{padding:32px 16px;display:flex;flex-direction:column;gap:8px;align-items:center;text-align:center;color:var(--soft)}
.empty b{color:var(--ink);font-size:15px}
.toast{position:fixed;left:max(16px,env(safe-area-inset-left,0px));right:max(16px,env(safe-area-inset-right,0px));bottom:max(16px,env(safe-area-inset-bottom,0px));max-width:560px;margin:0 auto;background:var(--ink);color:var(--bg);border-radius:8px;padding:10px 14px;z-index:60}
@media (max-width:767px){.swipe{display:block}h1{font-size:19px}.btn,.tools input,.tools select{min-height:44px}th:first-child,td:first-child{min-width:150px;max-width:170px}.count{margin-left:0;flex-basis:100%}}
</style>
<div class="wrap">
 <div class="top">
  <div><h1>Cierres de comisión</h1><p class="sub">Aprobá el acta de cada comisión cuando el docente confirmó la planilla.</p></div>
  <button class="theme" id="theme" type="button" aria-label="Cambiar entre tema claro y oscuro">Tema: claro</button>
 </div>
 <div class="kpis" id="kpis" role="group" aria-label="Filtrar por estado del cierre"></div>
 <div class="card">
  <div class="tools">
   <input id="q" type="search" placeholder="Buscar por materia o comisión" aria-label="Buscar por materia o comisión">
   <select id="term" aria-label="Término"></select>
   <span id="clr"></span>
   <span class="count" id="cnt" role="status" aria-live="polite"></span>
  </div>
  <div class="tw"><div class="tbw" id="tbw" tabindex="0" aria-label="Tabla de cierres de comisión, se desplaza horizontalmente"><table>
   <thead><tr><th scope="col">Materia</th><th scope="col">Docente</th><th scope="col">Término</th><th scope="col" class="n">Alumnos</th><th scope="col" class="n">Promocionan</th><th scope="col" class="n"><span class="tip" tabindex="0" title="Alumnos con alertas (por ejemplo correlativa sin aprobar) o con promoción condicionada. El detalle está en la planilla.">A revisar</span></th><th scope="col">Estado</th><th scope="col">Última novedad</th><th scope="col">Acta</th><th scope="col"><span class="sr">Acción</span></th></tr></thead>
   <tbody id="tbody"></tbody></table></div></div>
  <p class="swipe" aria-hidden="true">Deslizá para ver más columnas. La materia queda fija.</p>
  <div class="pager"><span id="ord">Ordenadas: las confirmadas por el docente primero</span><div><button class="btn" id="prev" type="button">Anterior</button><span id="pg"></span><button class="btn" id="next" type="button">Siguiente</button></div></div>
 </div>
</div>
<script>
const TERMS=[['all','Todos los términos'],['t1','1.er cuatrimestre 2026'],['t2','2.º cuatrimestre 2026'],['an','Anual 2026']];
const ST={TEACHER_CONFIRMED:['Confirmada por el docente','p-acc',0],REOPENED:['Reabierta','p-warn',1],DRAFT_AVAILABLE:['Pendiente del docente','p-neu',2],CLOSED:['Cerrada','p-ok',3]};
const KP=[['all','Todas'],['TEACHER_CONFIRMED','Para aprobar'],['DRAFT_AVAILABLE','Pendientes'],['CLOSED','Cerradas'],['REOPENED','Reabiertas']];
const R=[
[101,'PROGRAM','Teorías Socioculturales','Comisión A · Mañana','E. Staib',32,24,3,'TEACHER_CONFIRMED','13/07','confirmada','t1'],
[102,'PROGRAM','Anatomía y Fisiología I','Comisión B · Tarde','M. Ledesma',28,19,5,'TEACHER_CONFIRMED','12/07','confirmada','t1'],
[103,'COURSE','Primeros auxilios','Comisión única · Sábados','R. Quiroga',18,17,1,'TEACHER_CONFIRMED','11/07','confirmada','t1'],
[104,'PROGRAM','Farmacología','Comisión A · Noche','L. Bravo',30,18,6,'TEACHER_CONFIRMED','10/07','confirmada','t2'],
[105,'PROGRAM','Enfermería Comunitaria','Comisión A · Mañana','C. Ferrari',26,15,4,'REOPENED','15/07','reabierta por Dirección','t1'],
[106,'PROGRAM','Psicología Social','Comisión B · Tarde','N. Arce',29,0,0,'DRAFT_AVAILABLE','—','sin entregar','t1'],
[107,'PROGRAM','Introducción a la Salud Pública','Comisión A · Noche','G. Pereyra',34,0,2,'DRAFT_AVAILABLE','—','sin entregar','t1'],
[108,'COURSE','Cuidados paliativos','Comisión única · Viernes','S. Molina',15,0,0,'DRAFT_AVAILABLE','—','sin entregar','t2'],
[109,'PROGRAM','Ética Profesional','Comisión A · Mañana','D. Roldán',31,26,2,'CLOSED','08/07','cerrada','t1','ACTA-2026-0042','L28','93'],
[110,'PROGRAM','Epidemiología','Comisión A · Tarde','V. Giménez',27,20,3,'CLOSED','07/07','cerrada','t1','ACTA-2026-0041','L28','92'],
[111,'PROGRAM','Informática Aplicada','Comisión B · Mañana','J. Navarro',24,22,0,'CLOSED','05/07','cerrada','t1','ACTA-2026-0040','L28','91'],
[112,'PROGRAM','Nutrición y Dietética','Comisión A · Tarde','P. Villalba',22,14,4,'CLOSED','03/07','cerrada','an','ACTA-2026-0039','L28','90'],
[113,'COURSE','RCP y desfibrilación','Comisión única · Sábados','R. Quiroga',20,20,0,'CLOSED','28/06','cerrada','t1','ACTA-2026-0038','L28','89'],
[114,'PROGRAM','Salud Mental','Comisión B · Noche','A. Duarte',25,0,3,'DRAFT_AVAILABLE','—','sin entregar','t2']];
const B=id=>document.getElementById(id),SIZE=10;
let f={st:'all',term:'all',q:'',page:1};
const norm=s=>s.normalize('NFD').replace(/[̀-ͯ]/g,'').toLowerCase();
const all=R.slice().sort((a,b)=>ST[a[8]][2]-ST[b[8]][2]);
const scope=()=>all.filter(r=>(f.term==='all'||r[11]===f.term)&&(!f.q||norm(r[2]+' '+r[3]).includes(norm(f.q))));
const cnt=k=>scope().filter(r=>k==='all'||r[8]===k).length;
const TN={t1:'1.er cuat. 2026',t2:'2.º cuat. 2026',an:'Anual 2026'};
function rows(){return all.filter(r=>(f.st==='all'||r[8]===f.st)&&(f.term==='all'||r[11]===f.term)&&(!f.q||norm(r[2]+' '+r[3]).includes(norm(f.q))))}
function toast(t){let e=B('toast');if(!e){e=document.createElement('div');e.id='toast';e.className='toast';e.setAttribute('role','status');document.body.appendChild(e)}e.textContent=t;e.hidden=false;clearTimeout(e._t);e._t=setTimeout(()=>e.hidden=true,4000)}
function render(){
 B('kpis').innerHTML=KP.map(([k,l])=>`<button class="kpi" type="button" data-k="${k}" aria-pressed="${f.st===k}"><b>${cnt(k)}</b><span>${l}</span></button>`).join('');
 const rs=rows(),pages=Math.max(1,Math.ceil(rs.length/SIZE));f.page=Math.min(f.page,pages);
 const sl=rs.slice((f.page-1)*SIZE,f.page*SIZE);
 B('tbody').innerHTML=sl.map(r=>{const s=ST[r[8]],url=`/administrativo/cierre-de-comision/${r[0]}?type=${r[1]}`;
  const review=r[7]?`<b>${r[7]}</b>`:'<span class="faint">0</span>';
  const prom=r[8]==='DRAFT_AVAILABLE'?'<span class="faint" title="Se calcula cuando el docente publica las notas">—</span>':r[6];
  const acta=r[12]?`<span class="acta">${r[12]}<small>Libro ${r[13]} · Folio ${r[14]}</small></span>`:'<span class="faint">—</span>';
  return `<tr><th scope="row" class="mat"><a href="#${r[0]}" data-open="${url}">${r[2]}</a><small>${r[3]}</small></th><td>${r[4]}</td><td>${TN[r[11]]}</td><td class="n">${r[5]}</td><td class="n">${prom}</td><td class="n">${review}</td><td><span class="pill ${s[1]}">${r[8]==='DRAFT_AVAILABLE'?'<span class="dot" aria-hidden="true"></span>':''}${s[0]}</span></td><td>${r[9]}<span class="fact">${r[10]}</span></td><td>${acta}</td><td><button class="btn" type="button" data-open="${url}" aria-label="${r[8]==='CLOSED'?'Ver acta':'Abrir planilla'} de ${r[2]}, ${r[3]}">${r[8]==='CLOSED'?'Ver acta':'Abrir planilla'}</button></td></tr>`}).join('')
  ||`<tr><td colspan="10" style="white-space:normal;height:auto"><div class="empty"><b>Ninguna comisión coincide con la búsqueda.</b><span>Probá con otro nombre o quitá los filtros.</span><button class="btn" type="button" data-clear>Limpiar filtros</button></div></td></tr>`;
 const act=f.st!=='all'||f.term!=='all'||f.q;B('clr').innerHTML=act?'<button class="linkbtn" type="button" data-clear>Limpiar filtros</button>':'';
 B('cnt').textContent=`${rs.length} de ${R.length} comisiones`;
 B('pg').textContent=`Página ${f.page} de ${pages}`;B('prev').disabled=f.page<=1;B('next').disabled=f.page>=pages;
 document.querySelectorAll('[data-k]').forEach(b=>b.onclick=()=>{f.st=f.st===b.dataset.k?'all':b.dataset.k;f.page=1;render();document.querySelector(`[data-k="${f.st}"]`).focus()});
 document.querySelectorAll('[data-clear]').forEach(b=>b.onclick=()=>{f={st:'all',term:'all',q:'',page:1};B('q').value='';B('term').value='all';render()});
 document.querySelectorAll('[data-open]').forEach(b=>b.onclick=e=>{e.preventDefault();toast('Abre la planilla: '+b.dataset.open)});
}
B('term').innerHTML=TERMS.map(([v,l])=>`<option value="${v}">${l}</option>`).join('');
B('term').onchange=e=>{f.term=e.target.value;f.page=1;render()};
B('q').oninput=e=>{f.q=e.target.value.trim();f.page=1;render()};
B('prev').onclick=()=>{f.page--;render()};B('next').onclick=()=>{f.page++;render()};
B('theme').onclick=()=>{const d=document.documentElement,dark=d.dataset.theme?d.dataset.theme==='dark':matchMedia('(prefers-color-scheme: dark)').matches;d.dataset.theme=dark?'light':'dark';B('theme').textContent='Tema: '+(dark?'claro':'oscuro')};
render();
</script>

```
