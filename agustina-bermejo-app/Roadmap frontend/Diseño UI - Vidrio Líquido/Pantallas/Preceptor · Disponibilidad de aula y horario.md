---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor
rol: Preceptor
archivo original: PreceptorDisponibilidadAula.html
artifact: https://claude.ai/artifact/VDCC7Fj3ir6fmdzxeaqjkB
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (Gabriel, 4-nov-2026)
---

# Preceptor · Disponibilidad de aula y horario

Chequeo previo **informativo** de aula y horario al crear una comisión, editarla o pedir un cambio de aula u horario (decisión de Gabriel, 4-nov). Hoy el formulario lista todas las aulas y el choque se ve recién al guardar (409 `SECTION_SCHEDULE_CONFLICT` sin nombrar el curso). Parte de [[Épica 4 - Oferta académica (aulas, horarios y ciclos)]]; relacionado con [[Preceptor · Editar comisión]] y [[Plan de implementación - Modalidad de cursada]].

Regla de choque: mismo aula, mismo día, franjas que se cruzan (start < otroEnd y end > otroStart) **y** rangos de fechas del período que se intersectan. Un período que termina antes de que empiece el mío no choca ("Otro período").

## Qué muestra (rehecho 4-nov, dirección B plana)
Decisiones de Gabriel integradas:
1. **Buscador de aula** como selección base: primero día, turno, franja y cupo; la lista muestra cada aula como libre / libre en tu período / capacidad menor / ocupada (código, materia, período y fechas de quien la ocupa) y barra cupo vs capacidad; recién ahí se confirma. **Semana del aula** (vista preferida por Gabriel, 4-nov; descartadas la línea de tiempo horizontal y la agenda vertical del día): al elegir o mirar un aula se ve su semana, lunes a sábado en columnas y módulos u horas en filas; cada bloque ocupado muestra código, materia y, si es de otro período, sus fechas; la franja propuesta es una banda en el "Día elegido"; botón "Elegir aula" dentro de la vista. En mobile, lista por día de la semana para esa aula. Dos pestañas: "Elegir aula" y "Semana del aula" (ux-advisor recomendó sacar "Día completo" por redundante). La aula elegida se marca ("Elegida") y se resume arriba: aula, día, turno, franja, módulos.
2. **Turno** Mañana/Tarde/Noche con rango por instituto (08:00–12:30, 13:30–18:00, 18:30–22:30); la franja debe caer dentro.
3. **Horarios híbrido**: carreras = módulos contiguos de 40 min (mínimo 2 h = 3 módulos, recreo de 15 min cada 3 módulos; valores de ejemplo configurables); cursos = hora inicio/fin libres, paso 15 min, sin mínimo.
4. **Capacidad**: menor al cupo bloquea en presencial, solo advierte en híbrida.
5. **Identificador** MAT1-2027C1-01 solo lectura + nombre heredado; turno aparte.
6. **Modalidad**: online sin aula; híbrida: cada franja presencial u online, solo las presenciales piden aula.
7. **Choque** = mismo día + franja que se pisa **y** períodos con fechas que se intersectan; "Libre en tu período" (ocupada en otro período sin solape) es informativo.
8. **Informativo**: las ocupadas siguen eligibles; la reserva simultánea la decide el servidor al guardar (409 nombrando comisión y período).
Pantallas: Alta de carrera, Alta de curso, Edición, Cambio de aula u horario (tabla Hoy/Nuevo; la franja propia no choca). Estados: normal, choque, cargando, error de chequeo, reserva simultánea. Contenedor responsive (390 y 1440 conmutables desde el panel "Solo mockup"), claro y oscuro.

## Preguntas abiertas (no decididas)
- ¿"Mínimo 2 h" se mide en reloj o en módulos (aquí 3 módulos = 120 min, sin contar recreos dentro del rango)?
- ¿Un rango de módulos puede cruzar un recreo (aquí sí)?
- ¿Hace falta comparar todas las aulas de un mismo día (vista "Día completo", sacada del mockup)?
- ¿Las ocupadas se bloquean o siguen eligibles? (aquí eligibles por la decisión 8; ux-advisor sugirió deshabilitarlas)
- Recreos: duración y frecuencia por instituto (15 min cada 3 módulos es ejemplo).
- ¿El modo híbrido de una franja online cuenta para el mínimo de franjas presenciales?
- ¿Se permite más de una franja en carreras presenciales (aquí hasta 3)?
- El período del curso: nombres y códigos de ciclo (A1/A2 son ejemplo).

## Componentes a usar
`PageContainer`, `GlassCard`, `Breadcrumb`, `Input`, `Button` (un solo `gradient`; `outline`, ghost), `StatusPill`, `Tooltip`, `Table` (Hoy/Nuevo), `Skeleton`, `ToggleGroup`/Tabs segmentados (Presencial/Online, Mi período/Todos). Hoy el aula es un `<select>` nativo con `useClassroomsAvailability` ya existente en el hook de aulas.
**Componentes nuevos a crear:** `ClassroomAvailabilityPicker` (selector con badges; sugerido `Command` inline si hay más de ~8 aulas), `ClassroomWeekOccupancy` (semana tipo + lista mobile). Justificación: no hay equivalente en el catálogo.

## Backend necesario (a confirmar)
- Endpoint de disponibilidad por aula que devuelva, además de libre/ocupada, la comisión que ocupa (curso o carrera, período, fechas, día y franja) y distinga "otro período".
- Que el 409 nombre la comisión en conflicto.

## Revisión ux-advisor (4-nov, dos pasadas)
Previa: pasos en un solo flujo (cupo y período antes del aula), resumen arriba, estados con forma + texto + orden, línea de tiempo solo lectura. Incorporado.
Posterior: incorporados radiogroup con tabindex móvil y flechas, botón "Ver el día" fuera del radio, DOM sin duplicar según ancho, choque informativo en tono de advertencia y rojo solo para el bloqueo por capacidad, nombre unificado "Capacidad menor", "hoy" vs "Elegida", numeración en Cambio, barra de acciones mobile, breadcrumb de curso. Descartado o pendiente: deshabilitar ocupadas (decisión 8), sacar la barra cupo/capacidad (Gabriel la pidió), header sticky del aula elegida en mobile, tooltips táctiles (usan hover/foco), simplificar la línea de tiempo a 3 codificaciones.


Revisión extra de la agenda vertical (ux-advisor): incorporadas leyenda única por pestaña, "Hoy" distinto de "Mi propuesta", eje rotulado Módulo/Hora, columnas más angostas (84 px), estado "Ocupada en tu franja". Pendiente: scroll horizontal con 8 aulas en 880 px y mobile como lista en vez de grilla.


## Endpoint nuevo requerido (semana del aula)
`GET /api/classrooms/{id}/occupancy?from=&to=` (nombre a definir): devuelve los slots que ocupan el aula en el rango de fechas, cada uno con día de la semana, hora de inicio y fin, id y código de la comisión (MAT1-2027C1-01), nombre/materia, tipo (carrera o curso) y fechas de inicio y fin de su período. Sirve a la grilla semanal, al estado de cada aula en el buscador (choque = mismo día, franja que se pisa y períodos que se intersectan) y al 409 de reserva simultánea. Hoy no existe: el choque se descubre recién al guardar (`SECTION_SCHEDULE_CONFLICT`).

Revisión final (ux-advisor, semana): incorporados "Día elegido" en lugar de "Tu día", banda de propuesta sobre las tarjetas, fechas solo en tarjetas de otro período, botón "Elegir" y "Volver a la lista", leyenda con "Tu franja actual". Pendiente: bloques que continúan fuera del turno, botón "Ver la semana" dentro del radiogroup (a11y), código corto en tarjetas angostas.

## Selector de módulos y bloques (ajuste 5-nov)
Tocar elige, tocar un extremo del rango lo quita, tocar uno no pegado avisa en una línea qué módulos se pueden tocar; no se quita desde el medio. Arrastrar elige varios. Estados: libre, elegido, ocupado (en el aula elegida), recreo, fuera del turno. Ayuda arriba, resumen en vivo y contador "N de 3 módulos mínimos" debajo, botón "Limpiar selección". Cursos: mismo criterio con bloques de 15 min. Pendiente de ux-advisor: navegación con teclado (flechas, Shift para extender), deshacer al limpiar, dos selects inicio/fin en mobile para cursos, aviso de solape en el resumen. Pregunta abierta: ¿tocar el medio debe recortar hasta el extremo más cercano?

## Código fuente
```html
<title>Disponibilidad de aula y horario</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@500;600;700&display=swap">
<style>
/* Layout: barra plana + resumen + formulario por pasos (izq.) y buscador de aula / línea de tiempo (der.). Dirección B: plano, gris neutro, acento cian, radios 8/12/16. */
:root{
  --font-display:'Sora',system-ui,sans-serif;--font-body:'Manrope',system-ui,sans-serif;
  --r-sm:8px;--r-md:12px;--r-lg:16px;
  --bg:oklch(97% .004 250);--surface:oklch(100% 0 0);--surface-2:oklch(95.5% .006 250);
  --border:oklch(88% .008 250);--border-strong:oklch(76% .012 250);
  --fg:oklch(24% .012 255);--muted:oklch(47% .012 255);
  --accent:oklch(50% .12 215);--accent-ink:oklch(99% 0 0);--accent-soft:oklch(94% .035 215);--accent-line:oklch(68% .11 215);--accent-border:oklch(40% .11 215);
  --success:oklch(50% .12 155);--success-bg:oklch(94% .045 155);--success-ink:oklch(33% .08 155);
  --warning:oklch(66% .14 80);--warning-bg:oklch(95% .05 85);--warning-ink:oklch(40% .09 70);
  --danger:oklch(54% .17 25);--danger-bg:oklch(95% .035 25);--danger-ink:oklch(40% .13 25);
  --neutral-bg:oklch(93.5% .006 250);--neutral-ink:oklch(40% .01 255);
}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){
  --bg:oklch(19% .008 255);--surface:oklch(23% .008 255);--surface-2:oklch(27% .008 255);
  --border:oklch(34% .01 255);--border-strong:oklch(46% .012 255);
  --fg:oklch(94% .006 255);--muted:oklch(73% .01 255);
  --accent:oklch(76% .11 210);--accent-ink:oklch(18% .02 230);--accent-soft:oklch(30% .05 215);--accent-line:oklch(60% .1 215);--accent-border:oklch(86% .09 210);
  --success:oklch(72% .13 155);--success-bg:oklch(29% .05 155);--success-ink:oklch(82% .12 155);
  --warning:oklch(78% .13 82);--warning-bg:oklch(31% .06 82);--warning-ink:oklch(85% .11 82);
  --danger:oklch(72% .15 25);--danger-bg:oklch(30% .07 25);--danger-ink:oklch(84% .09 25);
  --neutral-bg:oklch(29% .008 255);--neutral-ink:oklch(78% .01 255);color-scheme:dark}}
:root[data-theme="dark"]{
  --bg:oklch(19% .008 255);--surface:oklch(23% .008 255);--surface-2:oklch(27% .008 255);
  --border:oklch(34% .01 255);--border-strong:oklch(46% .012 255);
  --fg:oklch(94% .006 255);--muted:oklch(73% .01 255);
  --accent:oklch(76% .11 210);--accent-ink:oklch(18% .02 230);--accent-soft:oklch(30% .05 215);--accent-line:oklch(60% .1 215);--accent-border:oklch(86% .09 210);
  --success:oklch(72% .13 155);--success-bg:oklch(29% .05 155);--success-ink:oklch(82% .12 155);
  --warning:oklch(78% .13 82);--warning-bg:oklch(31% .06 82);--warning-ink:oklch(85% .11 82);
  --danger:oklch(72% .15 25);--danger-bg:oklch(30% .07 25);--danger-ink:oklch(84% .09 25);
  --neutral-bg:oklch(29% .008 255);--neutral-ink:oklch(78% .01 255);color-scheme:dark}
*{box-sizing:border-box}
body{background:var(--bg);color:var(--fg);font-family:var(--font-body);font-size:14px;line-height:1.45;padding-block:16px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
button,input,select,textarea{font:inherit;color:inherit}
h1,h2,h3{font-family:var(--font-display);margin:0;text-wrap:balance}
.muted{color:var(--muted)}.num{font-variant-numeric:tabular-nums}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
svg.ic{width:16px;height:16px;flex:none;stroke:currentColor;fill:none;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
/* tooltip */
.tip{position:relative;cursor:help}
.tip:hover::after,.tip:focus-visible::after{content:attr(data-tip);position:absolute;left:50%;bottom:calc(100% + 6px);transform:translateX(-50%);width:max-content;max-width:min(250px,70vw);background:var(--fg);color:var(--bg);padding:6px 9px;border-radius:var(--r-sm);font:500 .75rem/1.35 var(--font-body);text-align:left;white-space:normal;z-index:40;pointer-events:none}
/* panel solo mockup */
.mock{max-width:1440px;margin:0 auto 12px;border:1px dashed var(--border-strong);border-radius:var(--r-md);padding:10px 12px;display:flex;flex-wrap:wrap;gap:10px 16px;align-items:flex-end;background:var(--surface)}
.mock b{font:600 .68rem var(--font-body);text-transform:uppercase;letter-spacing:.08em;color:var(--muted);display:block;margin-bottom:4px}
.mock>div{min-width:0;flex:1 1 220px}
/* segmentado con fondo deslizante */
.seg{position:relative;display:grid;grid-template-columns:repeat(var(--n),1fr);background:var(--surface-2);border:1px solid var(--border);border-radius:var(--r-sm);padding:2px;isolation:isolate}
.seg::before{content:"";position:absolute;z-index:-1;top:2px;bottom:2px;left:2px;width:calc((100% - 4px)/var(--n));transform:translateX(calc(var(--i)*100%));background:var(--surface);border:1px solid var(--border-strong);border-radius:6px;transition:transform .2s ease}
.seg button{background:none;border:0;padding:6px 8px;font-size:.8rem;font-weight:600;color:var(--muted);cursor:pointer;border-radius:6px;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.seg button[aria-pressed="true"],.seg button[aria-selected="true"]{color:var(--fg)}
.seg button:disabled{opacity:.45;cursor:not-allowed}
/* marco responsive por container query */
.frame{container-type:inline-size;background:var(--bg);border:1px solid var(--border);border-radius:var(--r-lg);overflow:hidden;margin:0 auto;max-width:1440px}
.frame.vm{max-width:390px}
.bar{display:flex;align-items:center;gap:10px;height:52px;padding:0 16px;background:var(--surface);border-bottom:1px solid var(--border)}
.logo{width:28px;height:28px;border-radius:var(--r-sm);background:var(--accent);color:var(--accent-ink);display:grid;place-items:center;font:700 .75rem var(--font-display)}
.bar .sp{flex:1}.bar .me{font-size:.8rem;color:var(--muted)}
.ham{display:none;background:none;border:1px solid var(--border);border-radius:var(--r-sm);width:34px;height:34px;place-items:center;cursor:pointer}
.page{padding:16px;display:grid;gap:12px}
.crumb{font-size:.78rem;color:var(--muted)}
.title{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
.title h1{font-size:1.3rem;font-weight:600}
.info{display:inline-grid;place-items:center;width:24px;height:24px;border-radius:50%;border:1px solid var(--border-strong);color:var(--muted);background:none;padding:0}
.chipid{font:600 .78rem var(--font-body);background:var(--surface-2);border:1px solid var(--border);border-radius:var(--r-sm);padding:2px 8px;letter-spacing:.02em}
.card{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-md);padding:14px;display:grid;gap:12px;min-width:0}
.sh{display:flex;align-items:center;gap:8px}
.sh h2{font-size:.95rem;font-weight:600}
.sn{width:22px;height:22px;border-radius:50%;border:1px solid var(--border-strong);display:grid;place-items:center;font:600 .72rem var(--font-body);color:var(--muted)}
.sh .rt{margin-left:auto}
.f{display:grid;gap:4px;min-width:0}
.f>label,.lbl{font-size:.76rem;font-weight:600;color:var(--muted)}
.in{height:38px;border:1px solid var(--border-strong);background:var(--surface);border-radius:var(--r-sm);padding:0 10px;width:100%;min-width:0}
.ro{background:var(--surface-2);border-color:var(--border);display:flex;align-items:center;gap:8px;color:var(--fg);height:38px;border-radius:var(--r-sm);padding:0 10px;border:1px solid var(--border);justify-content:space-between}
.ro span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.row2{display:grid;grid-template-columns:1fr 1fr;gap:10px}
.step{display:flex;align-items:center;border:1px solid var(--border-strong);border-radius:var(--r-sm);overflow:hidden;height:38px}
.step button{width:38px;height:100%;background:var(--surface-2);border:0;cursor:pointer}
.step input{flex:1;min-width:0;text-align:center;border:0;background:var(--surface);height:100%;width:100%}
.btn{height:38px;padding:0 14px;border-radius:var(--r-sm);border:1px solid var(--border-strong);background:var(--surface);font-weight:600;cursor:pointer;display:inline-flex;align-items:center;gap:6px;justify-content:center}
.btn.solid{background:var(--accent);color:var(--accent-ink);border-color:var(--accent-border)}
.btn.ghost{border-color:transparent;background:none;color:var(--muted)}
.btn.sm{height:30px;padding:0 10px;font-size:.8rem}
.btn:disabled{opacity:.5;cursor:not-allowed}
/* píldoras y formas de estado */
.pill{display:inline-flex;align-items:center;gap:5px;border-radius:99px;padding:2px 9px;font-size:.74rem;font-weight:700;white-space:nowrap;border:1px solid transparent}
.pill.ok{background:var(--success-bg);color:var(--success-ink)}.pill.warn{background:var(--warning-bg);color:var(--warning-ink)}
.pill.bad{background:var(--danger-bg);color:var(--danger-ink)}.pill.neu{background:var(--neutral-bg);color:var(--neutral-ink)}
.pill.dash{border:1px dashed var(--success)}
.pill.sel{background:var(--accent);color:var(--accent-ink)}
.shape{width:12px;height:12px;flex:none;margin-top:3px}
.s-free{border:2px solid var(--success);border-radius:50%}
.s-otherp{border:2px dashed var(--success);border-radius:50%}
.s-small{background:var(--warning);clip-path:polygon(50% 0,100% 100%,0 100%)}
.s-busy{background:var(--danger);border-radius:2px}
.s-none{border:2px solid var(--border-strong);border-radius:50%}
.shim{background:linear-gradient(90deg,var(--surface-2) 25%,var(--border) 50%,var(--surface-2) 75%);background-size:200% 100%;animation:sh 1.3s linear infinite;border-radius:var(--r-sm);display:inline-block}
@keyframes sh{to{background-position:-200% 0}}
/* resumen */
.sum{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px 12px;align-items:start}
.sum .c{min-width:0}.sum .c b{display:block;font:600 .66rem var(--font-body);text-transform:uppercase;letter-spacing:.07em;color:var(--muted)}
.sum .c span{font-weight:700;font-size:.92rem;overflow-wrap:anywhere}
.sum .st{grid-column:1/-1;display:flex;gap:8px;align-items:center;flex-wrap:wrap}
.sumrow+.sumrow{border-top:1px solid var(--border);padding-top:10px}
.alert{border:1px solid;border-radius:var(--r-sm);padding:9px 11px;display:flex;gap:9px;align-items:flex-start;font-size:.85rem}
.alert.bad{background:var(--danger-bg);border-color:var(--danger);color:var(--danger-ink)}
.alert.warn{background:var(--warning-bg);border-color:var(--warning);color:var(--warning-ink)}
.alert.neu{background:var(--neutral-bg);border-color:var(--border-strong);color:var(--neutral-ink)}
.alert .acts{display:flex;gap:8px;flex-wrap:wrap;margin-top:8px}
.alert>div{min-width:0}
.main{display:grid;gap:12px}
/* módulos */
.mods{display:flex;flex-wrap:wrap;gap:6px}
.mod{min-width:54px;height:46px;border:1px solid var(--border-strong);border-radius:var(--r-sm);background:var(--surface);cursor:pointer;display:grid;place-items:center;line-height:1.15;padding:2px 6px}
.mod b{font-size:.82rem}.mod small{font-size:.68rem;color:var(--muted)}
.mod{touch-action:pan-y;user-select:none}
.mod.sel{background:var(--accent);color:var(--accent-ink);border-color:var(--accent-border)}
.mod.sel small{color:var(--accent-ink)}
.mod.occ{background:var(--warning-bg);border-color:var(--warning);color:var(--warning-ink)}
.mod.occ small{color:var(--warning-ink)}
.mod.sel.occ{box-shadow:inset 0 -4px 0 var(--warning)}
.mod.fuera{border-style:dashed;background:var(--surface-2);color:var(--muted);cursor:not-allowed}
.mod.pend{outline:2px dashed var(--accent);outline-offset:1px}
.mods.c .mod{min-width:46px;height:44px}
.mods.c .mod b{font-size:.74rem}
.rec{width:26px;height:46px;border-radius:var(--r-sm);border:1px dashed var(--border-strong);background-image:repeating-linear-gradient(135deg,var(--border) 0 1px,transparent 1px 5px)}
.hint{font-size:.78rem;color:var(--muted)}
.err{font-size:.8rem;color:var(--danger-ink);font-weight:600}
/* buscador */
.rooms{display:grid;gap:8px}
.room{display:grid;grid-template-columns:auto 1fr auto;gap:10px;align-items:start;text-align:left;width:100%;padding:10px 12px;background:var(--surface);border:1px solid var(--border);border-radius:var(--r-sm);cursor:pointer}
.room:hover{border-color:var(--border-strong)}
.room[aria-checked="true"]{border-color:var(--accent);background:var(--accent-soft);box-shadow:inset 0 0 0 1px var(--accent)}
.room[aria-disabled="true"]{cursor:not-allowed;background:var(--surface-2);opacity:.85}
.rbody{display:grid;gap:3px;min-width:0}.rname{font-weight:700}
.cap{display:flex;align-items:center;gap:8px;font-size:.76rem;color:var(--muted)}
.bar2{width:84px;height:6px;border-radius:99px;background:var(--border);overflow:hidden;flex:none}
.bar2 i{display:block;height:100%;background:var(--accent)}.bar2.over i{background:var(--warning)}
.rinfo{font-size:.78rem;color:var(--muted);overflow-wrap:anywhere}
.rinfo b{color:var(--fg);font-weight:600}
.rtail{display:flex;flex-direction:column;gap:4px;align-items:flex-end}
.grp{display:flex;align-items:center;justify-content:space-between;background:none;border:0;padding:4px 2px;font-weight:700;font-size:.82rem;cursor:pointer;color:var(--muted);width:100%}
.day{display:none;border-top:1px dashed var(--border);margin-top:6px;padding-top:6px;grid-column:1/-1;font-size:.78rem}
.day.open{display:grid;gap:3px}
.empty{border:1px dashed var(--border-strong);border-radius:var(--r-md);padding:22px 14px;text-align:center;color:var(--muted);display:grid;gap:4px;justify-items:center}
.empty b{color:var(--fg)}
/* agenda vertical del día */
.agw{overflow-x:auto;border:1px solid var(--border);border-radius:var(--r-sm);background:var(--surface)}
.ag{display:grid;grid-template-columns:3.8rem repeat(var(--nc),minmax(84px,1fr));min-width:min-content}
.ac{border-left:1px solid var(--border);min-width:0}
.ac.ax{border-left:0;position:sticky;left:0;background:var(--surface);z-index:3}
.ch{height:58px;padding:6px 8px;border-bottom:1px solid var(--border-strong);display:grid;align-content:center;gap:2px;font-size:.8rem;background:var(--surface-2)}
.ch b{font-size:.84rem}.ch small{color:var(--muted);font-size:.7rem}
.ac.cur .ch{box-shadow:inset 0 -3px 0 var(--accent)}
.cb{position:relative}
.hl{position:absolute;left:0;right:0;border-top:1px solid var(--border)}
.ax .hl{border-top-color:var(--border)}
.ax .hl span{position:absolute;top:2px;left:6px;font-size:.68rem;color:var(--muted);line-height:1.15}
.ax .hl b{display:block;color:var(--fg);font-size:.72rem}
.rcb{position:absolute;left:0;right:0;background-image:repeating-linear-gradient(135deg,var(--border) 0 1px,transparent 1px 5px);opacity:.35}
.mine{position:absolute;left:2px;right:2px;background:var(--accent-soft);border:2px dashed var(--accent);border-radius:6px;z-index:1;pointer-events:none}
.mine.top{z-index:3;background:none}
.mine span{position:absolute;top:2px;left:5px;font-size:.68rem;font-weight:700;color:var(--accent)}
.card2{position:absolute;left:5px;right:5px;z-index:2;border-radius:6px;padding:3px 6px;font-size:.7rem;line-height:1.2;overflow:hidden;white-space:nowrap;text-overflow:ellipsis;background:var(--neutral-bg);border:1px solid var(--border-strong);color:var(--neutral-ink)}
.card2 b{display:block;font-size:.72rem}
.card2.c{background:var(--danger-bg);border-color:var(--danger);color:var(--danger-ink)}
.card2.p{background:var(--warning-bg);border:1px dashed var(--warning);color:var(--warning-ink)}
.card2.o{background:var(--surface-2);border:2px solid var(--border-strong);color:var(--fg)}
.lg{display:flex;gap:12px;flex-wrap:wrap;font-size:.74rem;color:var(--muted)}
.lg span{display:inline-flex;gap:5px;align-items:center}
.lg i{width:14px;height:10px;border-radius:3px;border:1px solid var(--border-strong);display:inline-block}
.vday{background:none;border:0;color:var(--accent);font-weight:600;font-size:.76rem;cursor:pointer;padding:0;text-decoration:underline}
.card2.static{position:static;display:block}
.what{font-weight:600;font-size:.88rem}
/* tabla hoy/nuevo */
.tw{overflow-x:auto}
table{border-collapse:collapse;width:100%;min-width:420px}
th{text-align:left;font:600 .68rem var(--font-body);text-transform:uppercase;letter-spacing:.07em;color:var(--muted);padding:8px 10px;border-bottom:1px solid var(--border-strong);background:var(--surface-2);position:sticky;top:0}
td{padding:9px 10px;border-bottom:1px solid var(--border)}
td.chg{background:var(--accent-soft);font-weight:700}
.tag{font-size:.66rem;font-weight:700;margin-left:6px;color:var(--accent);text-transform:uppercase;letter-spacing:.05em}
.actions{position:sticky;bottom:0;display:flex;gap:8px;align-items:center;justify-content:flex-end;flex-wrap:wrap;padding:10px 16px;background:var(--surface);border-top:1px solid var(--border)}
.actions .msg{margin-right:auto;font-size:.8rem;color:var(--muted)}
.toast{position:fixed;left:50%;transform:translateX(-50%);bottom:20px;background:var(--fg);color:var(--bg);padding:9px 14px;border-radius:var(--r-sm);font-weight:600;z-index:60}
@container (min-width:620px){.sum{grid-template-columns:repeat(6,minmax(0,1fr))}.sum .st{grid-column:auto}.page{padding:20px 24px}}
@container (min-width:880px){.main{grid-template-columns:minmax(320px,400px) minmax(0,1fr);align-items:start}}
@container (max-width:619px){.actions .msg{order:3;width:100%;margin:0}.actions .btn{flex:1}.actions{padding-bottom:max(10px,env(safe-area-inset-bottom,0px))}.ham{display:grid}.bar .me{display:none}.title h1{font-size:1.1rem}.tl{--lw:5.5rem}}
@media (prefers-reduced-motion:reduce){.seg::before{transition:none}.shim{animation:none}}
</style>

<div class="mock" id="mock"></div>
<div class="frame" id="frame"></div>
<div id="toast"></div>

<script>
const $=s=>document.querySelector(s);
const hm=m=>String(Math.floor(m/60)).padStart(2,'0')+':'+String(m%60).padStart(2,'0');
const tm=s=>{const[a,b]=s.split(':');return +a*60+ +b};
const DAYS=['Lunes','Martes','Miércoles','Jueves','Viernes','Sábado'],DS=['Lun','Mar','Mié','Jue','Vie','Sáb'];
const MES=['ene','feb','mar','abr','may','jun','jul','ago','sep','oct','nov','dic'];
const dur=m=>m<60?m+' min':Math.floor(m/60)+' h'+(m%60?' '+m%60+' min':'');
const fd=i=>{const[y,m,d]=i.split('-');return(+d)+' '+MES[+m-1]};
const range=p=>fd(p.from)+' – '+fd(p.to)+' '+p.to.slice(0,4);
const IC={info:'<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',lock:'<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',check:'<path d="M5 12l5 5 9-10"/>',menu:'<path d="M4 7h16M4 12h16M4 17h16"/>',alert:'<path d="M12 4l9 16H3z"/><path d="M12 10v4M12 17h.01"/>',chev:'<path d="M6 9l6 6 6-6"/>',plus:'<path d="M12 5v14M5 12h14"/>'};
const ic=n=>`<svg class="ic" viewBox="0 0 24 24" aria-hidden="true">${IC[n]}</svg>`;
const TURNS={M:{n:'Mañana',s:tm('08:00'),e:tm('12:30')},T:{n:'Tarde',s:tm('13:30'),e:tm('18:00')},N:{n:'Noche',s:tm('18:30'),e:tm('22:30')}};
const MOD=40,REC=15,EVERY=3,MINMODS=3;
function buildMods(t){const T=TURNS[t],out=[];let c=T.s,n=0,rec=[];while(c+MOD<=T.e){out.push({i:n,s:c,e:c+MOD});c+=MOD;n++;if(n%EVERY===0&&c+REC+MOD<=T.e){rec.push({s:c,e:c+REC});c+=REC}}return{mods:out,rec}}
const PER={C1:{n:'1.er cuatrimestre 2027',sfx:'C1',from:'2027-03-15',to:'2027-07-02'},C2:{n:'2.º cuatrimestre 2027',sfx:'C2',from:'2027-08-09',to:'2027-11-26'},VER:{n:'Curso de verano 2027',sfx:'V1',from:'2027-01-11',to:'2027-02-26'},A1:{n:'Ciclo abril–junio 2027',sfx:'A1',from:'2027-04-05',to:'2027-06-28'},A2:{n:'Ciclo agosto–octubre 2027',sfx:'A2',from:'2027-08-02',to:'2027-10-29'}};
const ROOMS=[{id:'A1',n:'Aula 1',cap:40},{id:'A2',n:'Aula 2',cap:30},{id:'A3',n:'Aula 3',cap:25},{id:'A4',n:'Aula 4',cap:20},{id:'A7',n:'Aula 7',cap:35},{id:'A8',n:'Aula 8',cap:45},{id:'AM',n:'Aula Magna',cap:80},{id:'LAB',n:'Laboratorio',cap:32}];
const B=(room,day,s,e,code,subj,per,own)=>({room,day,s:tm(s),e:tm(e),code,subj,per,own});
const BOOK=[B('A2',0,'08:40','10:20','CON1-2027C1-01','Contabilidad I','C1'),B('AM',0,'09:00','11:00','DER1-2027C1-03','Derecho Comercial','C1'),B('LAB',0,'08:00','10:00','VER1-2027V1-01','Computación básica','VER'),B('A8',0,'10:15','12:00','ADM2-2027C1-01','Administración II','C1'),B('A4',0,'08:00','09:20','ING1-2027A1-01','Inglés para el trabajo','A1'),B('A1',0,'13:30','15:30','EST1-2027C1-02','Estadística','C1'),B('A3',0,'18:30','21:00','MKT1-2027C1-01','Marketing','C1'),B('A7',0,'08:00','10:00','MAT1-2027C1-01','Matemática I','C1',true),B('A1',2,'08:00','10:00','EST1-2027C1-01','Estadística','C1'),B('LAB',2,'08:40','11:00','INF1-2027C1-01','Informática','C1'),B('AM',2,'10:00','12:00','DER1-2027C1-01','Derecho Comercial','C1'),B('A2',1,'09:00','12:00','CON2-2027C1-02','Contabilidad II','C1'),B('A1',1,'10:00','12:00','ADM1-2027C1-02','Administración I','C1'),B('A2',4,'08:00','10:00','CON2-2027C1-01','Contabilidad II','C1')];
const S={screen:'carrera',state:'normal',modal:'presencial',view:'auto',theme:'auto',period:'C1',cupo:28,active:0,tab:'rooms',busyOpen:false,modMsg:'',open:{},slots:[],hoy:null};
const isCourse=()=>S.screen==='curso';
const isEdit=()=>S.screen==='edicion'||S.screen==='cambio';
const CFG=()=>isCourse()?{prefix:'EXA1',name:'Excel avanzado',sub:'Curso',per:['A1','A2']}:{prefix:'MAT1',name:'Matemática I',sub:'Tecnicatura en Administración',per:['C1','C2']};
const code=()=>CFG().prefix+'-2027'+PER[S.period].sfx+'-01';
const mkSlot=(day,turn,s,e,mode,room)=>({day,turn,s:tm(s),e:tm(e),mode,room});
function presetRoom(){const p=S.state==='choque'?'AM':(S.screen==='edicion'?'A7':'A1');S.slots.forEach(s=>{if(s.mode==='P')s.room=null});const f=S.slots.find(s=>s.mode==='P');if(f)f.room=p}
function fixModes(){S.slots.forEach((s,i)=>{s.mode=S.modal==='online'?'O':S.modal==='presencial'?'P':(i===0?'P':'O')});if(S.modal==='hibrida'&&S.slots.length<2)S.slots.push(mkSlot(2,'M','08:00','10:00','O',null));if(S.modal==='hibrida'&&S.slots.length>2)S.slots.length=2;S.slots.forEach(s=>{if(s.mode==='O')s.room=null})}
function reset(){S.period=CFG().per[0];S.cupo=isCourse()?20:28;S.active=0;S.tab='rooms';S.open={};S.busyOpen=false;S.modMsg='';
 S.slots=[isCourse()?mkSlot(1,'M','10:00','11:30','P',null):mkSlot(0,'M','08:00','10:00','P',null)];
 if(isEdit()){S.hoy={room:'A7',day:0,turn:'M',s:tm('08:00'),e:tm('10:00')}}
 fixModes();presetRoom()}
const slot=()=>S.slots[S.active];
const per=()=>PER[S.period];
const ov=(a,b)=>a.from<=b.to&&b.from<=a.to;
function books(){let b=BOOK.filter(x=>!x.own||isEdit());if(S.state==='reserva')b=b.concat([B('A1',0,'08:00','10:00','CON2-2027C1-03','Contabilidad II','C1')]);return b}
function slotBlocks(s){return S.modal==='presencial'&&s.mode==='P'}
function classify(r,s){const conf=[],oth=[],own=[];books().filter(b=>b.room===r.id&&b.day===s.day).forEach(b=>{if(b.s<s.e&&b.e>s.s){if(b.own)own.push(b);else(ov(PER[b.per],per())?conf:oth).push(b)}});
 const small=r.cap<S.cupo;return{r,conf,oth,own,small,blocked:small&&slotBlocks(s),st:conf.length?'busy':small?'small':'free',ord:conf.length?3:small?2:oth.length?1:0}}
const loading=()=>S.state==='cargando',errored=()=>S.state==='error';
function modsOf(s){const{mods}=buildMods(s.turn);const a=mods.findIndex(m=>m.s>=s.s),bi=mods.map((m,i)=>m.e<=s.e?i:-1).filter(i=>i>=0).pop();return{mods,a,b:bi}}
function slotValid(s){if(s.e<=s.s)return isCourse()?'Elegí el horario del curso':'Elegí los módulos de la comisión';const T=TURNS[s.turn];if(s.s<T.s||s.e>T.e)return'Debe caer dentro del turno ('+hm(T.s)+'–'+hm(T.e)+')';if(!isCourse()){if(selOf(s).n<MINMODS)return'Mínimo 2 h (3 módulos): elegiste '+dur(selOf(s).n*MOD)}return''}
function issues(){const out=[];S.slots.forEach((s,i)=>{const v=slotValid(s);if(v)out.push('Franja '+(i+1)+': '+v);if(s.mode==='P'){if(!s.room)out.push('Falta elegir aula'+(S.slots.length>1?' en la franja '+(i+1):''));else{const c=classify(ROOMS.find(r=>r.id===s.room),s);if(c.blocked)out.push('El aula es chica para el cupo')}}});
 S.slots.forEach((a,i)=>S.slots.forEach((b,j)=>{if(j>i&&a.day===b.day&&a.s<b.e&&a.e>b.s)out.push('Las franjas '+(i+1)+' y '+(j+1)+' se superponen')}));return out}
/* ---------- vistas ---------- */
function seg(act,opts,cur,dis){const i=Math.max(0,opts.findIndex(o=>o[0]===cur));return`<div class="seg" style="--n:${opts.length};--i:${i}" role="group">${opts.map(o=>`<button data-act="${act}" data-v="${o[0]}" data-fid="${act}-${o[0]}" aria-pressed="${o[0]===cur}" ${dis?'disabled':''}>${o[1]}</button>`).join('')}</div>`}
function mockPanel(){$('#mock').innerHTML=`<div style="flex:0 0 auto;min-width:0"><b>Solo mockup</b></div>
<div>${'<b>Pantalla</b>'+seg('screen',[['carrera','Alta carrera'],['curso','Alta curso'],['edicion','Edición'],['cambio','Cambio']],S.screen)}</div>
<div>${'<b>Estado</b>'+seg('state',[['normal','Normal'],['choque','Choque'],['cargando','Cargando'],['error','Error'],['reserva','Reserva']],S.state)}</div>
<div>${'<b>Modalidad</b>'+seg('modal',[['presencial','Presencial'],['hibrida','Híbrida'],['online','Online']],S.modal)}</div>
<div>${'<b>Vista</b>'+seg('view',[['auto','Escritorio 1440'],['m','Móvil 390']],S.view==='m'?'m':'auto')}</div>
<div>${'<b>Tema</b>'+seg('theme',[['light','Claro'],['dark','Oscuro']],S.theme==='dark'?'dark':'light')}</div>`}
const roomName=id=>ROOMS.find(r=>r.id===id).n;
function summary(){const rows=S.slots.map((s,i)=>{const T=TURNS[s.turn];const online=s.mode==='O';const room=s.room?ROOMS.find(r=>r.id===s.room):null;
 let m='—',lab='Módulos';if(isCourse()){lab='Duración';m=s.e>s.s?dur(s.e-s.s):'—'}else{const{a,b}=modsOf(s);m=b>=a&&a>=0?`M${a+1}–M${b+1} · ${b-a+1} mód.`:'—'}
 let chip;if(online)chip='<span class="pill neu">Online · sin aula</span>';else if(!room)chip='<span class="pill neu">Falta elegir aula</span>';else if(loading())chip='<span class="pill neu"><span class="shim" style="width:60px;height:12px"></span></span>';else if(errored())chip='<span class="pill neu">Sin chequear</span>';else{const c=classify(room,s);chip=c.blocked?'<span class="pill bad">Capacidad insuficiente</span>':c.st==='busy'?'<span class="pill warn">Choque · informativo</span>':c.small?'<span class="pill warn">Capacidad menor al cupo</span>':c.oth.length?'<span class="pill ok dash">Libre en tu período</span>':'<span class="pill ok">Libre</span>'}
 return`<div class="sumrow"><div class="sum"><div class="c"><b>Aula</b><span>${online?'—':room?room.n:'Sin elegir'}</span></div><div class="c"><b>Día</b><span>${DAYS[s.day]}</span></div><div class="c"><b>Turno</b><span>${T.n}</span></div><div class="c"><b>Franja</b><span class="num">${hm(s.s)}–${hm(s.e)}</span></div><div class="c"><b>${lab}</b><span>${m}</span></div><div class="c st">${S.slots.length>1?`<span class="chipid tip" tabindex="0" data-tip="Franja ${i+1}">F${i+1} · ${online?'Online':'Presencial'}</span>`:''}${chip}</div></div></div>`}).join('');
 return`<div class="card" style="padding-block:10px">${rows}</div>`}
function bannerFor(){const out=[];const s=slot();const room=s.room?ROOMS.find(r=>r.id===s.room):null;
 if(S.state==='reserva'){out.push(`<div class="alert bad" role="alert">${ic('alert')}<div><b>${roomName('A1')} se reservó mientras elegías.</b> Hoy la ocupa CON2-2027C1-03 · Contabilidad II (${PER.C1.n}, ${range(PER.C1)}), Lun 08:00–10:00. No se guardó nada.<div class="acts"><button class="btn sm" data-act="pick-other">Elegir otra aula</button><button class="btn sm" data-act="see-day">Ver la semana</button></div></div></div>`)}
 else if(errored())out.push(`<div class="alert warn" role="alert">${ic('alert')}<div><b>No pudimos chequear la disponibilidad.</b> Podés guardar igual: el servidor revisa al guardar.<div class="acts"><button class="btn sm" data-act="retry">Reintentar</button></div></div></div>`);
 else if(!loading()&&room&&s.mode==='P'){const c=classify(room,s);if(c.conf.length){const b=c.conf[0];out.push(`<div class="alert warn">${ic('alert')}<div><b>${room.n} está ocupada en esa franja</b> por ${b.code} · ${b.subj} (${PER[b.per].n}, ${range(PER[b.per])}), ${DS[b.day]} ${hm(b.s)}–${hm(b.e)}. Podés guardar igual: el servidor decide.</div></div>`)}
  else if(c.small&&!c.blocked)out.push(`<div class="alert warn">${ic('alert')}<div><b>${room.n} tiene ${room.cap} lugares y el cupo es ${S.cupo}.</b> En comisiones híbridas es solo una advertencia.</div></div>`);
  else if(c.blocked)out.push(`<div class="alert bad">${ic('alert')}<div><b>${room.n} tiene ${room.cap} lugares y el cupo es ${S.cupo}.</b> En presencial no se puede guardar: elegí otra aula o bajá el cupo.</div></div>`)}
 return out.join('')}
function identity(){const c=CFG();const p=per();
 return`<div class="card"><div class="sh"><span class="sn">1</span><h2>${isCourse()?'Curso':'Materia'}</h2><span class="rt chipid">${code()}</span></div>
<div class="f"><label>Identificador</label><div class="ro"><span class="num">${code()}</span><span class="tip" tabindex="0" data-tip="Se genera solo y no se edita.">${ic('lock')}</span></div></div>
<div class="f"><label>Nombre</label><div class="ro"><span>${c.name}</span><span class="tip" tabindex="0" data-tip="Heredado de ${isCourse()?'el curso':'la materia'}. El turno se muestra aparte.">${ic('lock')}</span></div></div>
<div class="row2"><div class="f"><label>${isCourse()?'Tipo':'Carrera'}</label><div class="ro"><span>${c.sub}</span></div></div>
<div class="f"><label for="per">Período</label><select class="in" id="per" data-fid="per" data-act="period">${c.per.map(k=>`<option value="${k}" ${k===S.period?'selected':''}>${PER[k].n}</option>`).join('')}</select></div></div>
<div class="hint num">${range(p)}</div></div>`}
function params(){return`<div class="card"><div class="sh"><span class="sn">2</span><h2>Modalidad y cupo</h2></div>
<div class="row2"><div class="f"><label>Modalidad</label><div class="ro"><span>${{presencial:'Presencial',hibrida:'Híbrida',online:'Online'}[S.modal]}</span><span class="tip" tabindex="0" data-tip="Viene de ${isCourse()?'el curso':'la materia'}. Online no lleva aula; en híbrida cada franja es presencial u online.">${ic('info')}</span></div></div>
<div class="f"><label for="cupo">Cupo</label><div class="step"><button data-act="cupo" data-v="-1" aria-label="Menos">−</button><input id="cupo" data-fid="cupo" data-act="cupo-in" type="number" min="1" value="${S.cupo}" class="num"><button data-act="cupo" data-v="1" aria-label="Más">+</button></div></div></div></div>`}
function unitsOf(s){const T=TURNS[s.turn];if(isCourse()){const u=[];for(let t=T.s;t+15<=T.e;t+=15)u.push({s:t,e:t+15,l:hm(t),sub:''});return{u,rec:[],tail:null}}const{mods,rec}=buildMods(s.turn);const u=mods.map((m,i)=>({s:m.s,e:m.e,l:'M'+(i+1),sub:hm(m.s)}));const last=mods[mods.length-1];return{u,rec,tail:last&&last.e<T.e?{s:last.e,e:T.e}:null}}
function selOf(s){const{u}=unitsOf(s);if(s.e<=s.s)return{u,a:-1,b:-2,n:0};const a=u.findIndex(x=>x.s>=s.s);const b=u.map((x,i)=>x.e<=s.e?i:-1).filter(i=>i>=0).pop();return{u,a,b,n:b>=a?b-a+1:0}}
function setSel(s,u,a,b){if(b<a){s.s=s.e=TURNS[s.turn].s}else{s.s=u[a].s;s.e=u[b].e}}
function toggleUnit(i){const s=slot();const{u,a,b,n}=selOf(s);S.modMsg='';const nm=k=>isCourse()?hm(u[k].s):'M'+(k+1);
 if(!n){setSel(s,u,i,i);return}
 if(i>=a&&i<=b){if(i===a)setSel(s,u,a+1,b);else if(i===b)setSel(s,u,a,b-1);else S.modMsg='Para quitar uno del medio, quitá primero un extremo ('+nm(a)+' o '+nm(b)+').';return}
 if(i===a-1)setSel(s,u,i,b);else if(i===b+1)setSel(s,u,a,i);else{const o=[];if(a>0)o.push(nm(a-1));if(b<u.length-1)o.push(nm(b+1));S.modMsg='Ese '+(isCourse()?'horario':'módulo')+' no está pegado a lo elegido. Tocá '+o.join(' o ')+', o limpiá la selección.'}}
function slotEditor(){const s=slot();const T=TURNS[s.turn];const v=slotValid(s);
 const tabs=S.slots.length>1?seg('slotTab',S.slots.map((x,i)=>[String(i),`Franja ${i+1} · ${DS[x.day]}`]),String(S.active)):'';
 const sd=selOf(s),U=sd.u;const hasRoom=s.mode==='P'&&s.room;const confs=hasRoom?classify(ROOMS.find(x=>x.id===s.room),s).conf:[];
 const occ=u=>confs.some(c=>c.s<u.e&&c.e>u.s);
 const cell=(u,i)=>{const on=i>=sd.a&&i<=sd.b,oc=occ(u);return`<button class="mod num${on?' sel':''}${oc?' occ':''}" data-unit="${i}" data-act="unit" data-v="${i}" data-fid="u-${i}" aria-pressed="${on}" aria-label="${u.l.startsWith('M')?'Módulo '+u.l.slice(1):'Bloque'} ${hm(u.s)} a ${hm(u.e)}${oc?', ocupado':''}" title="${hm(u.s)}–${hm(u.e)}${oc?' · ocupado en '+roomName(s.room):''}"><b>${u.l}${on?' ✓':''}</b>${u.sub?`<small>${u.sub}</small>`:''}${oc?'<small>Ocupado</small>':''}</button>`};
 const parts=[];U.forEach((u,i)=>{parts.push(cell(u,i));const rc=unitsOf(s).rec.find(x=>x.s===u.e);if(rc)parts.push(`<span class="rec tip" data-tip="Recreo ${hm(rc.s)}–${hm(rc.e)}"></span>`)});
 const tl=unitsOf(s).tail;if(tl)parts.push(`<span class="mod fuera tip" data-tip="Fuera del turno: ${hm(tl.s)}–${hm(tl.e)} no alcanza para un módulo."><b>—</b><small>Fuera</small></span>`);
 const n=sd.n,live=n?`${DAYS[s.day]} ${hm(s.s)}–${hm(s.e)} · ${isCourse()?dur(s.e-s.s):n+(n===1?' módulo':' módulos')}`:(isCourse()?'Sin horario elegido':'Sin módulos elegidos');
 const cnt=isCourse()?'':`<span class="pill ${n>=MINMODS?'ok':'warn'}">${n>=MINMODS?ic('check')+' ':''}${n} de ${MINMODS} módulos mínimos${n<MINMODS?' · faltan '+(MINMODS-n):''}</span>`;
 const sel=`<div class="hint">${isCourse()?'Tocá o arrastrá los bloques de 15 min que usa el curso; tocá de nuevo un extremo para quitarlo.':'Tocá los módulos que usa la comisión, pegados entre sí; tocá de nuevo un extremo para quitarlo. También podés arrastrar.'}</div>
 <div aria-live="polite">${S.modMsg?`<div class="alert warn">${ic('alert')}<div>${S.modMsg}</div></div>`:''}</div>
 <div class="mods${isCourse()?' c':''}" role="group" aria-label="${isCourse()?'Bloques de 15 minutos':'Módulos'}">${parts.join('')}</div>
 <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap"><b class="num" style="font-size:.88rem">${live}</b>${cnt}<button class="btn sm ghost" data-act="clear" ${n?'':'disabled'}>Limpiar selección</button></div>
 <div class="lg"><span><i style="background:var(--surface)"></i>Libre</span><span><i style="background:var(--accent);border-color:var(--accent-border)"></i>Elegido</span>${hasRoom?'<span><i style="background:var(--warning-bg);border-color:var(--warning)"></i>Ocupado</span>':''}<span><i style="background-image:repeating-linear-gradient(135deg,var(--border) 0 1px,transparent 1px 5px)"></i>Recreo</span><span><i style="border-style:dashed"></i>Fuera del turno</span></div>`;
 const modeSeg=S.modal==='hibrida'?`<div class="f"><label>Esta franja es</label>${seg('mode',[['P','Presencial'],['O','Online']],s.mode)}</div>`:'';
 return`<div class="card"><div class="sh"><span class="sn">${S.screen==='cambio'?1:3}</span><h2>Día, turno y franja</h2>${S.modal!=='online'||true?`<span class="rt"><button class="btn sm ghost" data-act="addslot" ${S.slots.length>=3?'disabled':''}>${ic('plus')} Franja</button></span>`:''}</div>${tabs}
<div class="row2"><div class="f"><label for="day">Día</label><select class="in" id="day" data-fid="day" data-act="day">${DAYS.map((d,i)=>`<option value="${i}" ${i===s.day?'selected':''}>${d}</option>`).join('')}</select></div>
<div class="f"><label for="turn">Turno</label><select class="in" id="turn" data-fid="turn" data-act="turn">${Object.entries(TURNS).map(([k,t])=>`<option value="${k}" ${k===s.turn?'selected':''}>${t.n} · ${hm(t.s)}–${hm(t.e)}</option>`).join('')}</select></div></div>
${modeSeg}${sel}${v?`<div class="err">${v}</div>`:''}${S.slots.length>1?`<button class="btn sm ghost" style="justify-self:start" data-act="rmslot">Quitar esta franja</button>`:''}</div>`}
let FIRST=null;
function roomRow(c,s){const r=c.r;const sel=s.room===r.id;const sh=loading()||errored()?'s-none':c.st==='busy'?'s-busy':c.st==='small'?'s-small':c.oth.length?'s-otherp':'s-free';
 const over=S.cupo>r.cap;const fill=Math.min(100,Math.round(S.cupo/r.cap*100));
 let pill;if(loading())pill='<span class="shim" style="width:76px;height:20px"></span>';else if(errored())pill='<span class="pill neu">Sin chequear</span>';else pill=c.st==='busy'?'<span class="pill bad">Ocupada</span>':c.st==='small'?'<span class="pill warn">Capacidad menor</span>':c.oth.length?'<span class="pill ok dash">Libre en tu período</span>':'<span class="pill ok">Libre</span>';
 let info='';if(!loading()&&!errored()){if(c.conf.length){const b=c.conf[0];info+=`<b>${b.code}</b> · ${b.subj} · ${PER[b.per].n} (${range(PER[b.per])})`}
  if(c.oth.length){const b=c.oth[0];info+=(info?'<br>':'')+`Libre en tu período · la usa ${b.code} · ${b.subj} en ${PER[b.per].n} (${range(PER[b.per])}), sin solape`}}
 if(c.small){info+=(info?'<br>':'')+(c.blocked?`Cupo ${S.cupo} > capacidad ${r.cap}. Bloqueada en presencial.`:`Cupo ${S.cupo} > capacidad ${r.cap}. Solo advertencia en híbrida.`)}
 
 return`<div style="display:grid"><div class="room" role="radio" tabindex="${sel||(!s.room&&c.r.id===FIRST)?0:-1}" data-act="room" data-v="${r.id}" data-fid="room-${r.id}" aria-checked="${sel}" aria-disabled="${c.blocked}" ${c.blocked?'':''}>
 <span class="shape ${sh}"></span><span class="rbody"><span class="rname">${r.n}${S.hoy&&S.hoy.room===r.id?' <span class="muted" style="font-weight:500">· hoy</span>':''}</span>
 <span class="cap"><span class="bar2 ${over?'over':''}"><i style="width:${fill}%"></i></span><span class="num">cupo ${S.cupo} de ${r.cap}</span></span>
 ${info?`<span class="rinfo">${info}</span>`:''}</span>
 <span class="rtail">${sel?'<span class="pill sel">'+ic('check')+' Elegida</span>':''}${pill}</span>
 </div><div style="padding:2px 12px 0"><button class="vday" data-act="vweek" data-v="${r.id}">Ver la semana</button></div></div>`}
function roomsView(){const s=slot();FIRST=null;
 if(s.mode==='O')return`<div class="empty"><b>Esta franja es online</b><span>No lleva aula.</span></div>`;
 const v=slotValid(s);if(v)return`<div class="empty"><b>Elegí día y horario</b><span>Con la franja completa vemos qué aulas sirven.</span></div>`;
 const cl=ROOMS.map(r=>classify(r,s));const bar=errored()?'':'';
 if(loading()||errored()){FIRST=cl[0].r.id}
 if(loading()||errored())return`<div class="rooms" role="radiogroup" aria-label="Aulas">${cl.map(c=>roomRow(c,s)).join('')}</div>`;
 const ok=cl.filter(c=>c.st!=='busy').sort((a,b)=>a.ord-b.ord||a.r.n.localeCompare(b.r.n));FIRST=ok.length?ok[0].r.id:null;const busy=cl.filter(c=>c.st==='busy');
 const selBusy=busy.some(c=>c.r.id===s.room);const open=S.busyOpen||selBusy||S.state==='choque';
 return`<div class="rooms" role="radiogroup" aria-label="Aulas">${ok.map(c=>roomRow(c,s)).join('')}
 ${busy.length?`<button class="grp" data-act="busy" data-fid="busy" aria-expanded="${open}">Ocupadas (${busy.length}) <span style="transform:rotate(${open?180:0}deg)">${ic('chev')}</span></button>${open?busy.map(c=>roomRow(c,s)).join(''):''}`:''}</div>`}
function weekView(){const s=slot();if(s.mode==='O')return`<div class="empty"><b>Esta franja es online</b><span>No lleva aula.</span></div>`;
 const aid=S.aroom||s.room||'A1',R=ROOMS.find(x=>x.id===aid);const T=TURNS[s.turn],K=1.3,H=Math.round((T.e-T.s)*K),y=m=>Math.round((Math.max(T.s,Math.min(T.e,m))-T.s)*K);
 const sel=`<div class="f" style="margin-bottom:8px"><label for="wroom">Aula</label><select class="in" id="wroom" data-fid="wroom" data-act="aroom">${ROOMS.map(x=>`<option value="${x.id}" ${x.id===aid?'selected':''}>${x.n} · ${x.cap} lugares${s.room===x.id?' · elegida':''}</option>`).join('')}</select></div>`;
 if(loading())return sel+`<div class="ag" style="--nc:6">${[0,1,2,3,4,5].map(()=>`<div class="ac"><div class="ch"><span class="shim" style="height:14px;width:60%"></span></div><div class="cb" style="height:200px;padding:8px"><span class="shim" style="height:70px;width:100%"></span></div></div>`).join('')}</div>`;
 if(errored())return`<div class="empty"><b>No pudimos cargar la semana</b><button class="btn sm" data-act="retry">Reintentar</button></div>`;
 const valid=!slotValid(s);const{mods,rec}=buildMods(s.turn);
 const marks=isCourse()?(()=>{const o=[];for(let m=Math.ceil(T.s/60)*60;m<T.e;m+=60)o.push({m,l:hm(m),t:''});return o})():mods.map((m,i)=>({m:m.s,l:'M'+(i+1),t:hm(m.s)}));
 const cls=b=>b.own?'o':(b.day===s.day&&b.s<s.e&&b.e>s.s)?(ov(PER[b.per],per())?'c':'p'):'';
 const mine=d=>valid&&d===s.day?`<div class="mine top" style="top:${y(s.s)}px;height:${y(s.e)-y(s.s)}px"><span>Tu franja ${hm(s.s)}–${hm(s.e)}</span></div>`:'';
 const rp=p=>fd(PER[p].from)+'–'+fd(PER[p].to);
 const bs=d=>books().filter(b=>b.room===aid&&b.day===d&&b.e>T.s&&b.s<T.e);
 const what=`Semana de ${R.n}, turno ${T.n}`;
 const blockedR=R.cap<S.cupo&&slotBlocks(s);
 const pick=`<div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-bottom:10px">${s.room===aid?'<span class="pill sel">'+ic('check')+' Aula elegida</span>':`<button class="btn sm solid" data-act="room" data-v="${aid}" ${blockedR?'disabled':''}>Elegir ${R.n}</button>`}<button class="btn sm" data-act="tab" data-v="rooms">Volver a la lista</button>${blockedR?'<span class="err">Capacidad menor al cupo: bloqueada en presencial</span>':''}</div>`;
 const lg=`<div class="lg" style="margin-top:10px"><span><i style="background:var(--neutral-bg)"></i>Ocupada</span><span><i style="background:var(--accent-soft);border:2px dashed var(--accent)"></i>Tu franja</span><span><i style="background:var(--danger-bg);border-color:var(--danger)"></i>Choque</span><span><i style="background:var(--warning-bg);border-color:var(--warning);border-style:dashed"></i>Libre en tu período</span>${isEdit()?'<span><i style="background:var(--surface-2);border:2px solid var(--border-strong)"></i>Tu franja actual</span>':''}</div>`;
 if(document.querySelector('#frame').offsetWidth<620){
  return`<div class="what" style="margin-bottom:8px">${what}</div>${sel}<div class="rooms">${DAYS.map((dn,d)=>{const b=bs(d).sort((a,c)=>a.s-c.s);const me=valid&&d===s.day;
   return`<div class="card" style="padding:10px;gap:6px;${me?'border-color:var(--accent)':''}"><b>${dn}${me?' <span class="pill sel">Día elegido</span>':''}</b>${me?`<div class="card2 static" style="border:2px dashed var(--accent);background:var(--accent-soft);color:var(--accent)"><b>Tu franja ${hm(s.s)}–${hm(s.e)}</b></div>`:''}${b.length?b.map(x=>`<div class="card2 static ${cls(x)}"><b>${hm(x.s)}–${hm(x.e)} · ${x.own?'Tu franja actual':x.code}</b>${x.subj} · ${PER[x.per].n} (${rp(x.per)})</div>`).join(''):'<span class="hint">Libre todo el turno</span>'}</div>`}).join('')}</div>`+lg}
 const cols=DAYS.map((dn,d)=>{const sel2=d===s.day;
  const cards=bs(d).map(b=>{const h=y(b.e)-y(b.s);return`<div class="card2 ${cls(b)}" style="top:${y(b.s)}px;height:${h}px" title="${b.code} · ${b.subj} · ${PER[b.per].n} (${rp(b.per)}) · ${hm(b.s)}–${hm(b.e)}"><b>${b.own?'Tu franja actual':b.code}</b>${h>40?b.subj:''}${h>62&&cls(b)==='p'?'<br>'+rp(b.per):''}</div>`}).join('');
  return`<div class="ac ${sel2?'cur':''}"><div class="ch"><b>${DS[d]}</b>${sel2?'<small style="color:var(--accent);font-weight:700">Día elegido</small>':''}</div><div class="cb" style="height:${H}px">${marks.map(k=>`<span class="hl" style="top:${y(k.m)}px"></span>`).join('')}${rec.map(r=>`<span class="rcb" style="top:${y(r.s)}px;height:${y(r.e)-y(r.s)}px"></span>`).join('')}${mine(d)}${cards}</div></div>`}).join('');
 const ax=`<div class="ac ax"><div class="ch"><small>${isCourse()?'Hora':'Módulo'}</small></div><div class="cb" style="height:${H}px">${marks.map(k=>`<span class="hl" style="top:${y(k.m)}px"><span><b>${k.l}</b>${k.t}</span></span>`).join('')}${rec.map(r=>`<span class="rcb" style="top:${y(r.s)}px;height:${y(r.e)-y(r.s)}px"></span>`).join('')}</div></div>`;
 return`<div class="what" style="margin-bottom:8px">${what}</div>${sel}${pick}<div class="agw"><div class="ag" style="--nc:6">${ax}${cols}</div></div>${lg}`}
const wide=()=>{const f=document.querySelector('#frame');return !!f&&f.offsetWidth>=880};
function finder(){const s=slot();const T=TURNS[s.turn];
 return`<div class="card"><div class="sh"><span class="sn">${S.screen==='cambio'?2:4}</span><h2>Aula</h2><span class="rt hint num">${DS[s.day]} · ${T.n} · ${hm(s.s)}–${hm(s.e)} · cupo ${S.cupo}</span></div>
 ${seg('tab',[['rooms','Elegir aula'],['week','Semana del aula']],S.tab)}
 ${bannerFor()}
 ${S.tab==='week'?weekView():roomsView()}
 ${S.tab==='rooms'?`<div class="lg"><span><i class="shape s-free" style="width:12px;height:12px;border-radius:50%"></i>Libre</span><span><span class="shape s-otherp"></span>Libre en tu período</span><span><span class="shape s-small"></span>Capacidad menor</span><span><span class="shape s-busy"></span>Ocupada</span></div>`:''}</div>`}
function changeTable(){const h=S.hoy,s=slot();const hoyM=(()=>{const x={turn:h.turn,s:h.s,e:h.e};const{a,b}=modsOf(x);return`M${a+1}–M${b+1}`})();
 const nm=(()=>{const{a,b}=modsOf(s);return b>=a&&a>=0?`M${a+1}–M${b+1}`:'—'})();
 const nroom=s.mode==='O'?'Online':s.room?roomName(s.room):'Sin elegir';
 const R=[['Aula',roomName(h.room),nroom],['Día',DAYS[h.day],DAYS[s.day]],['Turno',TURNS[h.turn].n,TURNS[s.turn].n],['Franja',hm(h.s)+'–'+hm(h.e),hm(s.s)+'–'+hm(s.e)],['Módulos',hoyM,nm]];
 return`<div class="card"><div class="sh"><h2>Hoy y nuevo</h2><span class="rt chipid">${code()}</span></div><div class="tw"><table><thead><tr><th></th><th>Hoy</th><th>Nuevo</th></tr></thead><tbody>${R.map(r=>{const c=r[1]!==r[2];return`<tr><td class="muted">${r[0]}</td><td>${r[1]}</td><td class="${c?'chg':''}">${r[2]}${c?'<span class="tag">Cambia</span>':''}</td></tr>`}).join('')}</tbody></table></div><div class="hint">Tu franja de hoy no cuenta como choque.</div></div>`}
function actions(){const is=issues();const dis=is.length>0;
 const lab=S.screen==='cambio'?'Solicitar cambio':isEdit()?'Guardar cambios':isCourse()?'Crear curso':'Crear comisión';
 const noChange=S.screen==='cambio'&&(()=>{const h=S.hoy,s=slot();return s.room===h.room&&s.day===h.day&&s.turn===h.turn&&s.s===h.s&&s.e===h.e})();
 return`<div class="actions"><span class="msg">${is[0]||(noChange?'Todavía no cambiaste nada':'Chequeo informativo: el servidor decide al guardar')}</span><button class="btn" data-act="cancel">Cancelar</button><button class="btn solid" data-act="save" ${dis||noChange?'disabled':''}>${lab}</button></div>`}
function render(){const f=document.activeElement&&document.activeElement.dataset&&document.activeElement.dataset.fid;
 mockPanel();const fr=$('#frame');fr.className='frame'+(S.view==='m'?' vm':'');
 const T={carrera:'Nueva comisión',curso:'Nuevo curso',edicion:'Editar comisión',cambio:'Cambio de aula u horario'}[S.screen];
 fr.innerHTML=`<div class="bar"><button class="ham" aria-label="Menú">${ic('menu')}</button><span class="logo">AB</span><b style="font-family:var(--font-display)">Instituto</b><span class="sp"></span><span class="me">Laura Méndez · Preceptora</span></div>
<div class="page"><div><div class="crumb">${isCourse()?'Cursos':'Comisiones'} / ${T}</div></div>
<div class="title"><h1>${T}</h1><span class="info tip" tabindex="0" data-tip="Chequeo informativo: si dos personas eligen la misma aula a la vez, el servidor decide al guardar y te dice qué comisión la ocupa.">${ic('info')}</span>${isEdit()?`<span class="chipid">${code()}</span>`:''}</div>
${summary()}
${S.screen==='cambio'?changeTable():''}
<div class="main"><div style="display:grid;gap:12px;min-width:0">${S.screen==='cambio'?'':identity()}${S.screen==='cambio'?'':params()}${slotEditor()}</div><div style="min-width:0">${finder()}</div></div></div>${actions()}`;
 const g=f&&document.querySelector('[data-fid="'+f+'"]');if(g)g.focus();
 document.documentElement.dataset.theme=S.theme==='dark'?'dark':S.theme==='light'?'light':'';if(!document.documentElement.dataset.theme)delete document.documentElement.dataset.theme}
function toast(t){const e=$('#toast');e.innerHTML=`<div class="toast">${t}</div>`;setTimeout(()=>e.innerHTML='',2400)}
function setTurn(s,t){S.modMsg='';s.turn=t;const T=TURNS[t];if(isCourse()){s.s=T.s+90;s.e=s.s+90}else{const{mods}=buildMods(t);s.s=mods[0].s;s.e=mods[MINMODS-1].e}}
function act(el){const a=el.dataset.act,v=el.dataset.v,s=slot();
 switch(a){
 case'screen':S.screen=v;reset();break;
 case'state':S.state=v;presetRoom();break;
 case'modal':S.modal=v;fixModes();presetRoom();S.active=0;break;
 case'view':S.view=v;break;
 case'theme':S.theme=v;break;
 case'tab':S.tab=v;break;
 case'period':S.period=el.value;break;
 case'cupo':S.cupo=Math.max(1,S.cupo+ +v);break;
 case'cupo-in':S.cupo=Math.max(1,+el.value||1);break;
 case'day':s.day=+el.value;break;
 case'turn':setTurn(s,el.value);break;
 case'tstart':s.s=+el.value;break;
 case'tend':s.e=+el.value;break;
 case'mode':s.mode=v;if(v==='O')s.room=null;break;
 case'slotTab':S.active=+v;break;
 case'addslot':{const last=S.slots[S.slots.length-1];S.slots.push(mkSlot((last.day+2)%6,last.turn,hm(last.s),hm(last.e),S.modal==='hibrida'?'O':S.modal==='online'?'O':'P',null));S.active=S.slots.length-1;break}
 case'rmslot':S.slots.splice(S.active,1);S.active=0;fixModes();break;
 case'unit':if(window.__kbd!==false){toggleUnit(+v)}break;
 case'clear':{const{u}=unitsOf(s);setSel(s,u,0,-1);S.modMsg='';break}
 case'oldmod':{const{a:x,b:y}=modsOf(s);const i=+v,{mods}=buildMods(s.turn);let A=x,Bb=y;if(i<A)A=i;else if(i>Bb)Bb=i;else if(i-A<=Bb-i)A=i;else Bb=i;s.s=mods[A].s;s.e=mods[Bb].e;break}
 case'room':{S.aroom=v;const c=classify(ROOMS.find(r=>r.id===v),s);if(c.blocked)return toast('Aula chica para el cupo '+S.cupo);s.room=s.room===v&&false?null:v;if(S.state==='reserva'&&v!=='A1')S.state='normal';break}
 case'busy':S.busyOpen=!S.busyOpen;break;
 case'aroom':S.aroom=el.value;break;
 case'retry':S.state='cargando';render();setTimeout(()=>{S.state='normal';presetRoom();render()},900);return;
 case'pick-other':S.state='normal';s.room=null;S.busyOpen=false;break;
 case'see-day':S.tab='week';S.aroom='A1';break;
 case'vweek':S.aroom=v;S.tab='week';break;
 case'save':if(issues().length)return;toast('Guardado (mockup)');return;
 case'cancel':toast('Cancelado (mockup)');return;
 }render()}
document.addEventListener('click',e=>{const el=e.target.closest('[data-act]');if(!el||el.tagName==='SELECT'||el.tagName==='INPUT')return;if(el.dataset.act==='unit'&&e.detail!==0)return;act(el)});
let drag=null;
document.addEventListener('pointerdown',e=>{const c=e.target.closest&&e.target.closest('[data-unit]');if(!c)return;const i=+c.dataset.unit;drag={a:i,last:i,moved:false}});
document.addEventListener('pointermove',e=>{if(!drag)return;const t=document.elementFromPoint(e.clientX,e.clientY);const c=t&&t.closest&&t.closest('[data-unit]');if(!c)return;const i=+c.dataset.unit;if(i===drag.last&&!drag.moved)return;if(i===drag.a&&!drag.moved)return;drag.moved=true;drag.last=i;const lo=Math.min(drag.a,i),hi=Math.max(drag.a,i);document.querySelectorAll('[data-unit]').forEach(x=>x.classList.toggle('pend',+x.dataset.unit>=lo&&+x.dataset.unit<=hi))});
document.addEventListener('pointerup',()=>{if(!drag)return;const d=drag;drag=null;if(d.moved){const sl=slot(),{u}=selOf(sl);setSel(sl,u,Math.min(d.a,d.last),Math.max(d.a,d.last));S.modMsg=''}else toggleUnit(d.a);render()});
document.addEventListener('pointercancel',()=>{drag=null;document.querySelectorAll('.pend').forEach(x=>x.classList.remove('pend'))});
document.addEventListener('change',e=>{const el=e.target.closest('[data-act]');if(el&&(el.tagName==='SELECT'||el.tagName==='INPUT'))act(el)});
document.addEventListener('keydown',e=>{if(e.target.matches&&e.target.matches('.room')&&/Arrow|Home|End/.test(e.key)){e.preventDefault();const l=[...document.querySelectorAll('.room')],i=l.indexOf(e.target);const n=e.key==='Home'?0:e.key==='End'?l.length-1:(i+(/Right|Down/.test(e.key)?1:-1)+l.length)%l.length;l[n].focus();return}if((e.key==='Enter'||e.key===' ')&&e.target.matches('.room')){e.preventDefault();act(e.target)}});
reset();render();
let rz;addEventListener('resize',()=>{clearTimeout(rz);rz=setTimeout(render,150)});
</script>

```
