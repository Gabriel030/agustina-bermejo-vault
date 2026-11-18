---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Feriados
rol: Administrativo
archivo original: Administrativo · Feriados.html
artifact: https://claude.ai/artifact/6PWgcRdnXJTcvkzvKsJCWu
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (v4, 5-nov)
---
# Administrativo · Feriados

Vista de calendario (v4, reemplaza la v3 lista + formulario, rechazada por el usuario). El Administrativo carga, edita y elimina feriados tocando el calendario. Sin feriados del año siguiente no se pueden crear períodos ni cohortes (D-L3-15, HOLIDAYS_NOT_LOADED_FOR_YEAR). Código fuente en `html/Administrativo · Feriados.html`.

## Decisión de layout
- **1440 px: un mes grande + lista del año** (no 12 mini-meses). La acción principal es crear o editar en una fecha concreta, así que la celda tiene que ser un target de acción. Con 12 mini-meses la celda mide ~34 px, no entra el "+" ni el nombre, y quedan ~365 celdas para 12 datos. El año completo lo cubre la lista agrupada por mes.
- **390 px: un mes por vez** con ‹ mes ›, celdas de ~43 px de ancho por 56 de alto; la lista muestra el mes visible con toggle "Este mes / Todo el año".
- Un solo estado de selección: clic en una celda o en una fila de la lista abre el mismo panel con la misma fecha. La lista selecciona, no navega.

## Interacción
- **Día vacío**: alta con la fecha precargada (camino principal). El botón "Agregar feriado" hace lo mismo con hoy o el 1.º del mes visible.
- **Día con feriado**: edición (fecha, nombre, tipo, descripción opcional) y "Eliminar" con Dialog de confirmación (único Dialog; texto con nombre, fecha y consecuencia).
- **Panel**: lateral derecho en desktop (sin scrim, el calendario sigue operable) y bottom sheet en 390 px (con scrim, `aria-modal` y foco atrapado). Nunca modal para alta/edición.
- **Duplicado** (backend 409 `HOLIDAY_ALREADY_EXISTS`): error inline bajo Fecha con enlace "Editar ese feriado".
- **Estados**: skeleton al cambiar de año; error "No pudimos cargar los feriados de AAAA" con Reintentar (checkbox del mockup para simularlo); año vacío con empty state.
- **Alerta**: banner warning si el año siguiente no tiene feriados, con acción "Cargar feriados de 2027" (2027 está vacío a propósito para mostrarla; se apaga al cargar uno).
- **Teclado**: grilla `role="grid"` con filas, un solo tab stop, flechas, Home/End, PageUp/PageDown cambian de mes, Enter abre.
- Hoy = círculo relleno; seleccionado = borde grueso. El botón de cabecera pasa a outline mientras el panel está abierto para que solo haya un gradient.

## Tipos y tonos
Letra + tono + trazo, nunca solo color: N Nacional (accent), P Provincial (accent-2 sobre accent-soft), A Asueto (neutral), Pu Puente (borde punteado). Se evitó success/warning/danger para que warning siga significando "atención" (banner).

## Componentes a usar
GlassCard, StatusPill (chip de tipo), EmptyState, Skeleton, Button (gradient / outline / destructive), Sheet (`ui/sheet`, lateral y bottom), Dialog (baja), Input, Textarea, RadioGroup (tipo), Sonner (toast), stepper de año y de mes (Button icon ghost). Reutilizar `lib/calendario.js` (`construirGrillaDeMes`, `NOMBRES_DIA_SEMANA`).

**Componentes nuevos a crear**
- `MonthGrid` / `HolidayCalendar` (shared): grilla mensual interactiva con `role="grid"`, roving tabindex, celdas con feriado, hoy y selección. `CalendarioConfiguracion` es solo lectura, de evaluación y sin accesibilidad, no sirve de base. No hay `ui/calendar` en el repo.
- `HolidayList`: lista por mes con filas clicables (patrón de fila existente), headers sticky. No usa DataTable (≈15 filas, sin filtros).

## Brecha con el backend
Holiday hoy tiene `id`, `date` única y `description` (hace de nombre); solo existe `GET /holidays`. Faltan `POST`, `PUT`, `DELETE /holidays/{id}`, `type` (enum), `name` + `description` opcional y el error HOLIDAYS_NOT_LOADED_FOR_YEAR. Decisión abierta: ¿dos feriados el mismo día? Se mockea bloqueo (409).

## Revisión ux-advisor
**Previa** (elegir año vs mes): recomendó mes grande + lista del año. Incorporado: layout, selección única, 44 px, hover "+" y texto de ayuda, a11y de grilla, 409 inline, banner con acción, skeleton / error / empty, Dialog con nombre y fecha.
**Posterior** (sobre el HTML):
- Incorporado: tonos semánticos (success/warning ya no son categorías; ver arriba); filas `role="row"` y `aria-selected`; `aria-modal` y foco atrapado en bottom sheet; foco tras eliminar; texto del gradient sobre `--dialog-bg` (contraste en oscuro); "Hoy" solo con círculo; contador en texto plano; headers de mes sticky; `title` en nombres truncados; mes de hoy derivado de la fecha; banner `role="status"`; CSS muerto removido.
- Descartado: seleccionado con anillo accent (el accent ya es el tono de Nacional; se mantiene borde ink vs círculo relleno de hoy, formas distintas); aviso al cambiar la fecha a una ocupada y usar "Editar ese feriado" (se pierde lo tipeado; aceptable en mockup, a decidir en la spec).
- Nota: `--dialog-bg` como tinta del gradient es una decisión del mockup; en el repo hoy el botón gradient usa texto blanco (revisar contraste en oscuro en una fase de tokens).

## Código fuente
```html
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Feriados Administrativo</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap">
<style>
/* Layout: toolbar de mockup (ancho 390/1440, tema, simular error) y debajo la app Administrativo en un frame con container queries. Un mes grande + lista del año; alta/edición en panel lateral (desktop) o bottom sheet (mobile). Tokens literales de frontend/src/theme/tokens.css. */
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
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.mock-bar{display:flex;flex-wrap:wrap;gap:8px 16px;align-items:center;justify-content:space-between;max-width:1480px;margin:0 auto 12px}
.mock-bar span{font-size:12px;color:var(--ink-faint)}
.mock-bar label{display:inline-flex;gap:6px;align-items:center;font-size:12px;color:var(--ink-soft);min-height:32px}
.seg{display:inline-flex;background:var(--neutral-bg);border-radius:999px;padding:3px;gap:2px}
.seg button{border:0;background:transparent;border-radius:999px;padding:6px 14px;font-size:13px;font-weight:600;color:var(--neutral-ink);min-height:32px}
.seg button[aria-pressed=true]{background:var(--surface);color:var(--ink);box-shadow:0 1px 4px oklch(20% .03 260 / .18)}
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
.toolrow{display:flex;flex-wrap:wrap;align-items:center;gap:10px 18px}
.stepper{display:inline-flex;align-items:center;background:var(--neutral-bg);border-radius:999px;padding:4px}
.step{border:0;background:transparent;width:44px;height:44px;border-radius:50%;font-size:20px;color:var(--neutral-ink)}.step:hover{background:var(--surface)}
.yr{min-width:84px;text-align:center;font-family:var(--font-h);font-weight:700;font-size:17px;font-variant-numeric:tabular-nums}
.legend{display:flex;flex-wrap:wrap;gap:6px 8px;margin-left:auto}
.lg{display:inline-flex;align-items:center;gap:6px;border-radius:999px;padding:4px 10px 4px 5px;font-size:12px;font-weight:600;background:var(--tb);color:var(--ti)}
.lg b,.chip{display:inline-grid;place-items:center;min-width:20px;height:20px;border-radius:7px;border:1.5px solid var(--ti);font-size:10.5px;font-weight:800;line-height:1;color:var(--ti);padding:0 3px}
.lg em{font-style:normal;opacity:.75;font-variant-numeric:tabular-nums}
.t-NATIONAL{--tb:var(--accent-soft);--ti:var(--accent)}
.t-PROVINCIAL{--tb:var(--accent-soft);--ti:var(--accent-2)}
.t-DAY_OFF{--tb:var(--neutral-bg);--ti:var(--neutral-ink)}
.t-BRIDGE{--tb:transparent;--ti:var(--ink-soft)}
.cell.h.t-BRIDGE,.lg.t-BRIDGE,.pill.t-BRIDGE{border:1px dashed var(--ink-faint)}
.pill{display:inline-flex;align-items:center;gap:6px;border-radius:999px;padding:3px 10px 3px 4px;font-size:12px;font-weight:600;background:var(--tb);color:var(--ti);white-space:nowrap}
.banner{display:flex;flex-wrap:wrap;align-items:center;gap:10px 14px;padding:12px 16px;border-radius:16px;background:var(--warning-bg);color:var(--warning-ink);border:1px solid color-mix(in oklch,var(--warning) 45%,transparent)}
.banner svg{flex:none}.banner p{margin:0;flex:1 1 260px;font-weight:500}.banner p b{font-weight:700}
.banner .btn{border-color:var(--warning-ink);color:var(--warning-ink)}
.cols{display:grid;grid-template-columns:minmax(0,1fr) 340px;gap:16px;align-items:start}
.cal{padding:16px}
.cal-head{display:flex;flex-wrap:wrap;align-items:center;gap:8px 12px;margin-bottom:6px}
.mname{font-family:var(--font-h);font-weight:700;font-size:18px;min-width:170px;text-align:center}
.cal-head .btn{margin-left:auto}
.hint{color:var(--ink-faint);font-size:12px;margin:0 0 10px}
.dow,.week{display:grid;grid-template-columns:repeat(7,minmax(0,1fr));gap:6px}
.dow span{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;color:var(--ink-faint);text-align:center;padding:4px 0}
.weeks{display:flex;flex-direction:column;gap:6px;margin-top:6px}.week{margin:0}.week>*{min-width:0}
.cell{position:relative;min-height:80px;border-radius:14px;border:1px solid transparent;background:color-mix(in oklch,var(--neutral-bg) 35%,transparent);padding:6px 7px;text-align:left;display:flex;flex-direction:column;gap:3px;overflow:hidden;transition:background .15s,box-shadow .15s}
.cell.we{background:color-mix(in oklch,var(--neutral-bg) 70%,transparent)}
.cell:hover{background:var(--surface);border-color:var(--border)}
.cell.h{background:var(--tb);border-color:color-mix(in oklch,var(--ti) 25%,transparent)}
.cell.h:hover{filter:brightness(.97)}
.cell.sel{border:2px solid var(--ink);box-shadow:0 6px 18px oklch(20% .03 260 / .22);padding:5px 6px}
.cell .n{font-variant-numeric:tabular-nums;font-weight:600;font-size:13px;width:26px;height:26px;display:grid;place-items:center;border-radius:50%;flex:none}
.cell.today .n{background:var(--ink);color:var(--dialog-bg);font-weight:700}
.cell .hn{font-size:11.5px;font-weight:600;line-height:1.25;color:var(--ti);display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}
.cell .chip{position:absolute;top:6px;right:6px}
.cell .plus{position:absolute;right:8px;bottom:6px;font-size:18px;color:var(--ink-faint);opacity:0;font-weight:500;line-height:1}
.cell:not(.h):hover .plus,.cell:focus-visible .plus{opacity:1}
.blank{min-height:80px}
.listc{padding:8px;display:flex;flex-direction:column;max-height:640px;overflow:auto}
.lhead{display:flex;align-items:center;justify-content:space-between;gap:8px;padding:8px 10px 4px}
.lhead h2{font-family:var(--font-h);font-size:15px;margin:0}
.month{position:sticky;top:-8px;background:var(--dialog-bg);z-index:1;font-size:11px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;color:var(--ink-faint);padding:12px 10px 4px}
.row{display:flex;align-items:center;gap:12px;width:100%;min-height:56px;border:0;background:none;text-align:left;border-radius:14px;padding:6px 8px 6px 10px}
.row:hover{background:color-mix(in oklch,var(--neutral-bg) 60%,transparent)}
.row.sel{background:var(--accent-soft)}
.dt{width:40px;flex:none;font-variant-numeric:tabular-nums}.dt b{font-family:var(--font-h);font-size:17px;display:block;line-height:1.1}.dt span{font-size:11px;color:var(--ink-faint);text-transform:uppercase;letter-spacing:.06em}
.nm{flex:1;min-width:0;font-weight:500;font-size:13.5px}.row .chev{color:var(--ink-faint);flex:none}
.empty{display:flex;flex-direction:column;align-items:center;text-align:center;gap:8px;padding:28px 16px}
.empty h2{font-family:var(--font-h);font-size:15px;margin:0}.empty p{margin:0;max-width:40ch;color:var(--ink-faint)}
.empty .ic{width:44px;height:44px;border-radius:14px;background:var(--warning-bg);color:var(--warning-ink);display:grid;place-items:center;font-size:20px;font-weight:700}
.empty .ic.err{background:var(--danger-bg);color:var(--danger)}
.sk{border-radius:14px;background:linear-gradient(90deg,var(--neutral-bg) 30%,var(--shimmer-hi) 50%,var(--neutral-bg) 70%) 0 0/200% 100%;animation:sh 1.4s linear infinite}
@keyframes sh{to{background-position:-200% 0}}
.skgrid{display:grid;grid-template-columns:repeat(7,minmax(0,1fr));gap:6px}.skgrid .sk{height:80px}
.sklist .sk{height:48px;margin:8px 6px}
/* capa de overlays: se ajusta al tramo visible del frame */
.layer{position:absolute;left:0;right:0;top:0;height:100%;pointer-events:none;z-index:30;overflow:hidden}
.layer>*{pointer-events:auto}
.scrim{position:absolute;inset:0;background:oklch(15% .02 260 / .5)}
.scrim.soft{background:oklch(15% .02 260 / .35)}
.sheet{position:absolute;right:12px;top:12px;bottom:12px;width:392px;background:var(--dialog-bg);border:1px solid var(--border);border-radius:20px;box-shadow:0 12px 40px oklch(20% .03 260 / .3);display:flex;flex-direction:column;animation:slide .22s ease-out}
@keyframes slide{from{transform:translateX(24px);opacity:0}}
@keyframes rise{from{transform:translateY(40px);opacity:0}}
.grab{display:none;width:44px;height:5px;border-radius:3px;background:var(--border);margin:8px auto 0}
.sh-head{padding:18px 20px 8px;display:flex;gap:10px;align-items:flex-start;justify-content:space-between}
.sh-head h2{font-family:var(--font-h);font-size:17px;margin:0 0 2px}.sh-head p{margin:0;color:var(--ink-faint);font-size:12.5px}
.x{border:0;background:none;width:44px;height:44px;border-radius:12px;font-size:20px;color:var(--ink-faint);margin:-8px -10px 0 0;flex:none}.x:hover{background:var(--neutral-bg)}
.sh-body{padding:8px 20px 12px;overflow:auto;display:flex;flex-direction:column;gap:14px;flex:1}
.sh-foot{padding:12px 20px 16px;display:flex;gap:8px;align-items:center;border-top:1px solid var(--border);flex-wrap:wrap}
.sh-foot .sp{flex:1}
.field label,.field .lb{display:block;font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;color:var(--ink-faint);margin-bottom:6px}
.field input,.field textarea{width:100%;min-height:44px;border-radius:12px;border:1px solid var(--border);background:var(--surface);padding:0 12px;color:var(--ink)}
.field textarea{padding:10px 12px;resize:vertical;min-height:76px}
.field [aria-invalid=true]{border-color:var(--danger)}
.err{color:var(--danger);font-size:12.5px;margin-top:6px;display:flex;flex-wrap:wrap;gap:4px 10px;align-items:center}
.err button{border:0;background:none;color:var(--danger);font-weight:700;text-decoration:underline;padding:6px 0;min-height:32px}
.types{display:grid;grid-template-columns:1fr 1fr;gap:8px}
.types label{margin:0;text-transform:none;letter-spacing:0;font-size:13px;font-weight:600;color:var(--ti);display:flex;gap:8px;align-items:center;min-height:48px;padding:6px 10px;border-radius:12px;border:1px solid var(--border);background:var(--surface);cursor:pointer}
.types input{position:absolute;opacity:0;width:1px;height:1px}
.types input:checked+span.box{background:var(--tb);box-shadow:0 0 0 2px var(--ti)}
.types label:has(input:checked){background:var(--tb);border-color:var(--ti)}
.types label:has(input:focus-visible){outline:2px solid var(--accent);outline-offset:2px}
.dlg{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);background:var(--dialog-bg);border:1px solid var(--border);border-radius:20px;padding:20px;width:min(420px,calc(100% - 32px));display:flex;flex-direction:column;gap:12px;box-shadow:0 12px 40px oklch(20% .03 260 / .3)}
.dlg h2{font-family:var(--font-h);font-size:17px;margin:0}.dlg p{margin:0;color:var(--ink-soft)}
.dlg .foot{display:flex;gap:8px;justify-content:flex-end;flex-wrap:wrap}
.toast{position:absolute;left:50%;bottom:20px;transform:translateX(-50%);background:var(--dialog-bg);border:1px solid var(--border);border-radius:14px;padding:10px 16px;font-weight:600;box-shadow:0 8px 28px oklch(20% .03 260 / .25);max-width:calc(100% - 32px)}
.drawer{position:absolute;left:0;top:0;bottom:0;width:260px;margin:0;border-radius:0 20px 20px 0;background:var(--dialog-bg);padding:16px 10px;display:flex;flex-direction:column;gap:2px;overflow:auto}
.seg2{display:inline-flex;background:var(--neutral-bg);border-radius:999px;padding:3px}
.seg2 button{border:0;background:transparent;border-radius:999px;padding:0 12px;min-height:36px;font-size:12.5px;font-weight:600;color:var(--neutral-ink)}
.seg2 button[aria-pressed=true]{background:var(--surface);color:var(--ink);box-shadow:0 1px 4px oklch(20% .03 260 / .18)}
@container app (max-width:900px){.cols{grid-template-columns:1fr}.listc{max-height:none}}
@container app (max-width:760px){
 .side{display:none}.top{display:flex}.main{padding:12px 10px}h1{font-size:20px}
 .page-head .btn{width:100%}
 .toolrow{gap:8px}.stepper{width:100%;justify-content:space-between}.legend{margin-left:0;flex-wrap:nowrap;overflow-x:auto;width:100%;padding-bottom:2px}.lg{flex:none;font-size:11.5px}
 .cal{padding:12px 6px}.cal-head{justify-content:space-between}.mname{min-width:0;flex:1;font-size:16px}.cal-head .btn{margin-left:0;flex-basis:100%}
 .dow,.week{gap:3px}
 .cell,.blank{min-height:56px}.cell{align-items:center;padding:4px 2px;border-radius:12px}.cell .hn,.cell .plus{display:none}.cell .chip{position:static;margin-top:2px}.cell.sel{padding:3px 1px}
 .sheet{left:0;right:0;top:auto;bottom:0;width:auto;max-height:92%;border-radius:20px 20px 0 0;animation:rise .22s ease-out}
 .grab{display:block}.sh-foot{padding-bottom:max(16px,env(safe-area-inset-bottom,0px))}
}
@container app (min-width:761px){.drawer,.drawer-scrim{display:none}.only-m{display:none!important}}
@container app (max-width:760px){.only-d{display:none!important}}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style>

<div class="mock-bar">
 <div class="seg" role="group" aria-label="Ancho"><button id="w390" aria-pressed="false">390 px</button><button id="w1440" aria-pressed="false">1440 px</button><button id="wauto" aria-pressed="true">Ajustar</button></div>
 <span>Mockup en revisión · Administrativo / Feriados · Vidrio Líquido 2.0</span>
 <label><input type="checkbox" id="simErr"> Simular error al cambiar de año</label>
 <div class="seg" role="group" aria-label="Tema"><button id="tl" aria-pressed="false">Claro</button><button id="td" aria-pressed="false">Oscuro</button></div>
</div>

<div class="frame" id="frame"><div class="mesh">
 <aside class="side glass" aria-label="Navegación">
  <div class="logo"><i>●</i> Instituto</div>
  <button class="nav">Inicio</button><button class="nav">Alumnos</button><button class="nav">Personal</button><button class="nav">Facturación</button><button class="nav">Descuentos</button><button class="nav">Emisión mensual</button><button class="nav">Aprobaciones</button><button class="nav">Financiero</button><button class="nav">Constancias</button><button class="nav">Solicitudes de asistencia</button><button class="nav">Gestión académica</button><button class="nav on" aria-current="page">Feriados</button>
  <button class="nav out">Cerrar sesión</button>
 </aside>
 <main class="main">
  <div class="top"><button class="burger" id="burger" aria-label="Abrir menú">☰</button><b style="font-family:var(--font-h)">Feriados</b></div>
  <div class="page-head">
   <div><h1>Feriados</h1><div class="sub">Los períodos académicos se crean sobre los días hábiles del año. Cargá los feriados antes de abrir un año nuevo.</div></div>
   <button class="btn gradient" id="newBtn">＋ Agregar feriado</button>
  </div>
  <div class="toolrow">
   <div class="stepper" role="group" aria-label="Año"><button class="step" id="yPrev" aria-label="Año anterior">‹</button><span class="yr" id="yLabel" aria-live="polite"></span><button class="step" id="yNext" aria-label="Año siguiente">›</button></div>
   <div class="legend" id="legend" aria-label="Tipos de feriado"></div>
  </div>
  <div id="banner"></div>
  <div class="cols" id="cols"></div>
 </main>
 <div class="layer" id="layer"></div>
</div></div>

<script>
const NOW='2026-11-04',CUR=2026;
const TYPES={NATIONAL:{l:'Feriado nacional',s:'N',short:'Nacional'},PROVINCIAL:{l:'Feriado provincial',s:'P',short:'Provincial'},DAY_OFF:{l:'Asueto',s:'A',short:'Asueto'},BRIDGE:{l:'Feriado puente',s:'Pu',short:'Puente'}};
let nid=200;
const H=[
['2026-01-01','Año Nuevo','NATIONAL'],['2026-02-16','Carnaval','NATIONAL'],['2026-02-17','Carnaval','NATIONAL'],['2026-03-23','Día no laborable con fines turísticos','BRIDGE','Feriado puente para unir con el 24 de marzo.'],['2026-03-24','Día Nacional de la Memoria','NATIONAL'],['2026-04-02','Día del Veterano y de los Caídos en Malvinas','NATIONAL'],['2026-04-03','Viernes Santo','NATIONAL'],['2026-05-01','Día del Trabajador','NATIONAL'],['2026-05-25','Día de la Revolución de Mayo','NATIONAL'],['2026-06-15','Paso a la Inmortalidad del General Güemes','NATIONAL','Se traslada desde el 17 de junio.'],['2026-06-20','Día de la Bandera','NATIONAL'],['2026-07-09','Día de la Independencia','NATIONAL'],['2026-07-10','Día no laborable con fines turísticos','BRIDGE','Se traslada la actividad académica al sábado siguiente.'],['2026-07-25','Santo Apóstol Santiago','PROVINCIAL'],['2026-08-17','Paso a la Inmortalidad del General San Martín','NATIONAL'],['2026-09-11','Día del Maestro','DAY_OFF','Sin clases de nivel inicial y primario.'],['2026-09-21','Día del Estudiante','DAY_OFF','Sin clases; secretaría atiende hasta las 13.'],['2026-10-12','Día del Respeto a la Diversidad Cultural','NATIONAL'],['2026-11-06','Aniversario del Instituto','DAY_OFF','Sin actividad académica; acto a las 10.'],['2026-11-10','Día de la Tradición','PROVINCIAL'],['2026-11-23','Día de la Soberanía Nacional','NATIONAL'],['2026-12-07','Día no laborable con fines turísticos','BRIDGE'],['2026-12-08','Inmaculada Concepción de María','NATIONAL'],['2026-12-25','Navidad','NATIONAL']
].map((a,i)=>({id:i+1,date:a[0],name:a[1],type:a[2],description:a[3]||''}));
const $=id=>document.getElementById(id);
const esc=t=>String(t).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/"/g,'&quot;');
const cap=s=>s.charAt(0).toUpperCase()+s.slice(1);
const p2=n=>String(n).padStart(2,'0');
const iso=(y,m,d)=>y+'-'+p2(m+1)+'-'+p2(d);
const dObj=s=>new Date(s+'T12:00:00');
const fmt=(s,o)=>new Intl.DateTimeFormat('es-AR',o).format(dObj(s));
const dmy=s=>s.slice(8)+'/'+s.slice(5,7)+'/'+s.slice(0,4);
const of=y=>H.filter(h=>h.date.startsWith(y+'-')).sort((a,b)=>a.date<b.date?-1:1);
const byDate=d=>H.find(h=>h.date===d);
let year=CUR,month=+NOW.slice(5,7)-1,scope='month',loading=false,loadErr=false,sel=null,sheet=null,focusDate=NOW,pendingFocus=null,timer=null;
const CM=+NOW.slice(5,7)-1;
const frame=$('frame'),layer=$('layer');

function place(){const r=frame.getBoundingClientRect();const top=Math.max(0,-r.top),bot=Math.min(r.height,innerHeight-r.top);layer.style.top=top+'px';layer.style.height=Math.max(0,bot-top)+'px'}
addEventListener('scroll',place,{passive:true});addEventListener('resize',place);

function toast(t){const e=document.createElement('div');e.className='toast';e.setAttribute('role','status');e.textContent=t;layer.appendChild(e);place();setTimeout(()=>e.remove(),3200)}

function renderLegend(){const L=of(year);$('legend').innerHTML=Object.entries(TYPES).map(([k,v])=>'<span class="lg t-'+k+'"><b>'+v.s+'</b>'+v.short+' <em>'+L.filter(x=>x.type===k).length+'</em></span>').join('')}
function renderBanner(){
 const miss=of(CUR+1).length===0&&year!==CUR+1;
 $('banner').innerHTML=miss?'<div class="banner" role="status"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3 2 20h20z"/><path d="M12 10v4M12 17.5v.01"/></svg><p><b>Faltan los feriados de '+(CUR+1)+'.</b> Sin ellos no se pueden crear períodos ni cohortes de ese año.</p><button class="btn outline sm" id="goNext">Cargar feriados de '+(CUR+1)+'</button></div>':'';
 if(miss)$('goNext').onclick=()=>{goYear(CUR+1,()=>openSheet('add',iso(CUR+1,0,1)))}
}
function renderCols(){
 $('yLabel').textContent=year;
 const c=$('cols');
 if(loading){c.innerHTML='<section class="glass cal" aria-busy="true" aria-label="Cargando feriados"><div class="sk" style="height:40px;width:60%;margin:0 auto 14px"></div><div class="skgrid">'+'<div class="sk"></div>'.repeat(35)+'</div></section><section class="glass listc sklist" aria-hidden="true"><div class="sk"></div><div class="sk"></div><div class="sk"></div><div class="sk"></div><div class="sk"></div></section>';return}
 if(loadErr){c.innerHTML='<section class="glass" style="grid-column:1/-1"><div class="empty" role="alert"><div class="ic err" aria-hidden="true">!</div><h2>No pudimos cargar los feriados de '+year+'</h2><p>Revisá tu conexión e intentá de nuevo. Si sigue fallando, avisá a soporte.</p><button class="btn outline" id="retry">Reintentar</button></div></section>';$('retry').onclick=()=>goYear(year);return}
 c.innerHTML='<section class="glass cal" id="calc"></section><section class="glass listc" id="listc"></section>';
 renderCal();renderList();
}
const WD=['L','M','M','J','V','S','D'];
function renderCal(){
 const nd=new Date(year,month+1,0).getDate(),lead=(new Date(year,month,1).getDay()+6)%7;
 const mn=cap(new Intl.DateTimeFormat('es-AR',{month:'long'}).format(new Date(year,month,15)));
 const inCur=NOW.startsWith(year+'-'+p2(month+1));
 let h='<div class="cal-head"><div class="stepper" role="group" aria-label="Mes"><button class="step" id="mPrev" aria-label="Mes anterior">‹</button><span class="mname" aria-live="polite">'+mn+' '+year+'</span><button class="step" id="mNext" aria-label="Mes siguiente">›</button></div>'+(inCur||year!==CUR&&false?'':'<button class="btn outline sm" id="toToday">Ir a hoy</button>')+'</div>';
 h+='<p class="hint">Tocá un día vacío para agregar un feriado, o un día marcado para editarlo.</p>';
 h+='<div role="grid" aria-label="Calendario de '+mn+' '+year+'"><div role="row" class="dow">'+['Lun','Mar','Mié','Jue','Vie','Sáb','Dom'].map(d=>'<span role="columnheader">'+d+'</span>').join('')+'</div>';
 const cells=[];for(let i=0;i<lead;i++)cells.push(null);for(let d=1;d<=nd;d++)cells.push(d);while(cells.length%7)cells.push(null);
 const fd=focusDate.startsWith(year+'-'+p2(month+1))?focusDate:iso(year,month,1);
 h+='<div class="weeks">';
 cells.forEach((d,i)=>{
  if(i%7===0)h+='<div role="row" class="week">';
  if(d===null){h+='<div class="blank" role="gridcell" aria-label="Sin día"></div>'+(i%7===6?'</div>':'');return}
  const ds=iso(year,month,d),hol=byDate(ds),we=i%7>=5,cls=['cell'];
  if(hol)cls.push('h','t-'+hol.type);if(we)cls.push('we');if(ds===NOW)cls.push('today');if(sel===ds)cls.push('sel');
  const lbl=cap(fmt(ds,{weekday:'long',day:'numeric',month:'long'}))+(ds===NOW?', hoy':'')+(hol?': '+hol.name+', '+TYPES[hol.type].l.toLowerCase()+'. Editar':'. Sin feriado. Agregar');
  h+='<div role="gridcell"'+(sel===ds?' aria-selected="true"':'')+'><button class="'+cls.join(' ')+'" style="width:100%;height:100%" data-d="'+ds+'" tabindex="'+(ds===fd?0:-1)+'" aria-label="'+esc(lbl)+'"'+'><span class="n">'+d+'</span>'+(hol?'<span class="chip" aria-hidden="true">'+TYPES[hol.type].s+'</span><span class="hn" title="'+esc(hol.name)+'">'+esc(hol.name)+'</span>':'<span class="plus" aria-hidden="true">＋</span>')+'</button></div>'+(i%7===6?'</div>':'');
 });
 h+='</div></div>';
 $('calc').innerHTML=h;
 $('mPrev').onclick=()=>moveMonth(-1);$('mNext').onclick=()=>moveMonth(1);
 if($('toToday'))$('toToday').onclick=()=>{if(year!==CUR)goYear(CUR,()=>{month=+NOW.slice(5,7)-1;renderCols()});else{month=+NOW.slice(5,7)-1;renderCols()}};
 $('calc').querySelectorAll('.cell').forEach(b=>{b.onclick=()=>{focusDate=b.dataset.d;const hol=byDate(b.dataset.d);openSheet(hol?'edit':'add',b.dataset.d,hol)};b.onkeydown=cellKey});
 if(pendingFocus){const t=$('calc').querySelector('[data-d="'+pendingFocus+'"]');if(t)t.focus();pendingFocus=null}
}
function cellKey(e){
 const k=e.key,map={ArrowLeft:-1,ArrowRight:1,ArrowUp:-7,ArrowDown:7};let t=null;const cur=dObj(e.currentTarget.dataset.d);
 if(k in map){cur.setDate(cur.getDate()+map[k]);t=cur}
 else if(k==='Home'){cur.setDate(cur.getDate()-((cur.getDay()+6)%7));t=cur}
 else if(k==='End'){cur.setDate(cur.getDate()+(6-(cur.getDay()+6)%7));t=cur}
 else if(k==='PageUp'||k==='PageDown'){cur.setMonth(cur.getMonth()+(k==='PageUp'?-1:1));t=cur}
 if(!t)return;e.preventDefault();
 const s=iso(t.getFullYear(),t.getMonth(),t.getDate());focusDate=s;pendingFocus=s;
 if(t.getFullYear()!==year)goYear(t.getFullYear(),()=>{month=t.getMonth()});
 else if(t.getMonth()!==month){month=t.getMonth();renderCols()}
 else{const el=$('calc').querySelector('[data-d="'+s+'"]');$('calc').querySelectorAll('.cell').forEach(c=>c.tabIndex=-1);el.tabIndex=0;el.focus();pendingFocus=null}
}
function moveMonth(d){let m=month+d,y=year;if(m<0){m=11;y--}if(m>11){m=0;y++}if(y!==year)goYear(y,()=>{month=m});else{month=m;focusDate=iso(y,m,1);renderCols()}}
function renderList(){
 const L=$('listc');
 const all=of(year),items=scope==='month'?all.filter(x=>x.date.startsWith(year+'-'+p2(month+1))):all;
 const mn=new Intl.DateTimeFormat('es-AR',{month:'long'}).format(new Date(year,month,15));
 let h='<div class="lhead"><h2>'+(scope==='month'?cap(mn):'Feriados de '+year)+'</h2>'+(all.length?'<span class="seg2 only-m" role="group" aria-label="Alcance"><button data-sc="month" aria-pressed="'+(scope==='month')+'">Este mes</button><button data-sc="year" aria-pressed="'+(scope==='year')+'">Todo el año</button></span><span class="only-d" style="font-size:12px;color:var(--ink-faint)">'+all.length+' en el año</span>':'')+'</div>';
 if(!all.length){
  h+='<div class="empty"><div class="ic" aria-hidden="true">!</div><h2>Sin feriados en '+year+'</h2><p>Sin feriados no se pueden crear períodos académicos de este año. Tocá un día del calendario o agregá el primero.</p><button class="btn outline" id="emptyAdd">Agregar el primero</button></div>';
 }else if(!items.length){
  h+='<div class="empty"><p>No hay feriados en '+mn+'. Tocá un día del calendario para agregar uno.</p></div>';
 }else{
  let m='';
  items.forEach(x=>{const mm=cap(fmt(x.date,{month:'long'}));if(scope==='year'&&mm!==m){m=mm;h+='<div class="month">'+m+'</div>'}
   const T=TYPES[x.type];
   h+='<button class="row'+(sel===x.date?' sel':'')+'" data-d="'+x.date+'"><div class="dt"><b>'+dObj(x.date).getDate()+'</b><span>'+fmt(x.date,{weekday:'short'}).replace('.','')+'</span></div><div class="nm">'+esc(x.name)+'<span class="pill t-'+x.type+'" style="margin-top:4px"><span class="chip" style="min-width:18px;height:18px">'+T.s+'</span>'+T.short+'</span></div><svg class="chev" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="m9 6 6 6-6 6"/></svg></button>'});
 }
 L.innerHTML=h;
 L.querySelectorAll('.row').forEach(b=>b.onclick=()=>{const d=b.dataset.d;year=+d.slice(0,4);month=+d.slice(5,7)-1;focusDate=d;openSheet('edit',d,byDate(d))});
 L.querySelectorAll('[data-sc]').forEach(b=>b.onclick=()=>{scope=b.dataset.sc;renderList()});
 if($('emptyAdd'))$('emptyAdd').onclick=()=>openSheet('add',iso(year,0,1));
}
function render(){renderLegend();renderBanner();renderCols()}
function goYear(y,after){
 clearTimeout(timer);year=y;sel=null;closeSheet(true);loadErr=false;loading=true;
 if(y===CUR&&!after)month=+NOW.slice(5,7)-1;
 renderLegend();renderBanner();renderCols();
 timer=setTimeout(()=>{loading=false;if($('simErr').checked)loadErr=true;if(after)after();focusDate=iso(year,month,1);render();if(after&&!loadErr&&after.length===0&&false)0},650);
}
$('yPrev').onclick=()=>goYear(year-1);$('yNext').onclick=()=>goYear(year+1);

/* panel / bottom sheet */
function openSheet(mode,date,hol){
 closeSheet(true);
 sel=date;sheet={mode,id:hol?hol.id:null,opener:document.activeElement};
 if(+date.slice(0,4)!==year){year=+date.slice(0,4)}
 month=+date.slice(5,7)-1;
 const bar=document.createElement('div');bar.id='shWrap';
 bar.innerHTML='<div class="scrim soft only-m" id="shScrim"></div><section class="sheet" role="dialog" aria-modal="'+(frame.clientWidth<=760)+'" aria-labelledby="shT"><div class="grab"></div><div class="sh-head"><div><h2 id="shT">'+(mode==='add'?'Agregar feriado':'Editar feriado')+'</h2><p>'+(mode==='add'?'La fecha viene del día que tocaste.':'Cambiá los datos y guardá.')+'</p></div><button class="x" id="shX" aria-label="Cerrar">×</button></div>'
 +'<form id="hf" novalidate style="display:contents"><div class="sh-body"><div class="field"><label for="fDate">Fecha</label><input id="fDate" type="date" value="'+date+'"><div class="err" id="eDate" aria-live="polite" hidden></div></div>'
 +'<div class="field"><label for="fName">Nombre</label><input id="fName" type="text" maxlength="120" placeholder="Ej: Día de la Soberanía Nacional" value="'+(hol?esc(hol.name):'')+'"><div class="err" id="eName" aria-live="polite" hidden></div></div>'
 +'<div class="field" role="radiogroup" aria-labelledby="tyL"><div class="lb" id="tyL">Tipo</div><div class="types">'+Object.entries(TYPES).map(([k,v])=>'<label class="t-'+k+'"><input type="radio" name="ty" value="'+k+'"'+(hol&&hol.type===k?' checked':'')+'><span class="chip">'+v.s+'</span>'+v.short+'</label>').join('')+'</div><div class="err" id="eType" hidden></div></div>'
 +'<div class="field"><label for="fDesc">Descripción <span style="text-transform:none;letter-spacing:0;font-weight:500">(opcional)</span></label><textarea id="fDesc" maxlength="240" placeholder="Ej: Se traslada desde el 17 de junio">'+(hol?esc(hol.description):'')+'</textarea></div></div>'
 +'<div class="sh-foot">'+(mode==='edit'?'<button type="button" class="btn danger-outline" id="shDel">Eliminar</button>':'')+'<span class="sp"></span><button type="button" class="btn outline" id="shCancel">Cancelar</button><button type="submit" class="btn outline" id="shSave" style="'+'">Guardar</button></div></form></section>';
 layer.appendChild(bar);place();
 $('newBtn').classList.remove('gradient');$('newBtn').classList.add('outline');
 const save=$('shSave');save.classList.remove('outline');save.classList.add('gradient');
 $('shX').onclick=()=>closeSheet();$('shCancel').onclick=()=>closeSheet();if($('shScrim'))$('shScrim').onclick=()=>closeSheet();
 if($('shDel'))$('shDel').onclick=()=>confirmDelete(hol.id);
 $('fDate').addEventListener('change',()=>checkDup());
 $('hf').onsubmit=submit;
 renderCols();
 $('fName').focus();
 if(frame.clientWidth<=760)$('shWrap').addEventListener('keydown',trap);
}
function trap(e){if(e.key!=='Tab')return;const f=[...$('shWrap').querySelectorAll('button,input,textarea')].filter(x=>!x.disabled&&x.offsetParent);const a=f[0],z=f[f.length-1];if(e.shiftKey&&document.activeElement===a){e.preventDefault();z.focus()}else if(!e.shiftKey&&document.activeElement===z){e.preventDefault();a.focus()}}
function closeSheet(silent){
 const w=$('shWrap');if(w)w.remove();
 const op=sheet&&sheet.opener;sheet=null;
 $('newBtn').classList.add('gradient');$('newBtn').classList.remove('outline');
 if(!silent){sel=null;renderCols();const t=focusDate&&document.querySelector('[data-d="'+focusDate+'"].cell');if(t)t.focus()}
}
function showErr(id,html,inp){const e=$(id);e.innerHTML=html;e.hidden=!html;if(inp)inp.setAttribute('aria-invalid',html?'true':'false')}
function checkDup(){
 const d=$('fDate').value,dup=d&&H.find(h=>h.date===d&&h.id!==sheet.id);
 if(dup){showErr('eDate','<span>Ya hay un feriado el '+dmy(d)+': '+esc(dup.name)+'.</span><button type="button" id="goDup">Editar ese feriado</button>',$('fDate'));$('goDup').onclick=()=>openSheet('edit',dup.date,dup)}
 else showErr('eDate','',$('fDate'));
 return !!dup;
}
function submit(ev){
 ev.preventDefault();let bad=false;
 if(!$('fDate').value){showErr('eDate','Elegí una fecha.',$('fDate'));bad=true}else if(checkDup())bad=true;
 const n=$('fName').value.trim();if(!n){showErr('eName','Escribí el nombre del feriado.',$('fName'));bad=true}else showErr('eName','',$('fName'));
 const ty=document.querySelector('input[name=ty]:checked');if(!ty){showErr('eType','Elegí el tipo de feriado.');bad=true}else showErr('eType','');
 if(bad){const f=document.querySelector('[aria-invalid=true]')||$('eType');if(f.focus)f.focus();return}
 const d=$('fDate').value,rec={date:d,name:n,type:ty.value,description:$('fDesc').value.trim()};
 if(sheet.mode==='edit')Object.assign(H.find(h=>h.id===sheet.id),rec);else H.push(Object.assign({id:nid++},rec));
 const msg=sheet.mode==='edit'?'Feriado guardado':'Feriado agregado';
 year=+d.slice(0,4);month=+d.slice(5,7)-1;focusDate=d;
 closeSheet(true);sel=null;render();toast(msg);
 const t=document.querySelector('[data-d="'+d+'"].cell');if(t)t.focus();
}
function confirmDelete(id){
 const x=H.find(h=>h.id===id),T=TYPES[x.type];
 const w=document.createElement('div');w.id='dlgWrap';
 w.innerHTML='<div class="scrim" id="dScrim"></div><div class="dlg" role="alertdialog" aria-modal="true" aria-labelledby="dT"><h2 id="dT">¿Eliminar este feriado?</h2><p><b>'+esc(x.name)+'</b> <span class="pill t-'+x.type+'"><span class="chip" style="min-width:18px;height:18px">'+T.s+'</span>'+T.short+'</span><br>'+cap(fmt(x.date,{weekday:'long',day:'numeric',month:'long',year:'numeric'}))+'</p><p>Ese día pasa a contar como día hábil en el calendario de asistencia y en los períodos que se creen desde ahora. No se puede deshacer.</p><div class="foot"><button class="btn outline" id="dn">Cancelar</button><button class="btn destructive" id="dy">Eliminar feriado</button></div></div>';
 layer.appendChild(w);place();$('dn').focus();
 const close=()=>w.remove();$('dn').onclick=close;$('dScrim').onclick=close;
 w.addEventListener('keydown',e=>{if(e.key==='Escape'){e.stopPropagation();close()}});
 $('dy').onclick=()=>{H.splice(H.indexOf(x),1);close();closeSheet(true);sel=null;render();toast('Feriado eliminado');const mh=document.querySelector('.mname');if(mh){mh.tabIndex=-1;mh.focus()}};
}
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&sheet&&!$('dlgWrap'))closeSheet()});
$('newBtn').onclick=()=>openSheet('add',(year===+NOW.slice(0,4)&&month===+NOW.slice(5,7)-1?NOW:iso(year,month,1)));
/* menú mobile */
$('burger').onclick=()=>{const w=document.createElement('div');w.innerHTML='<div class="scrim" id="nsc"></div><aside class="drawer glass" aria-label="Menú"><div class="logo"><i>●</i> Instituto</div><button class="nav">Inicio</button><button class="nav">Alumnos</button><button class="nav">Personal</button><button class="nav">Facturación</button><button class="nav">Financiero</button><button class="nav">Gestión académica</button><button class="nav on">Feriados</button><button class="nav out">Cerrar sesión</button></aside>';layer.appendChild(w);place();w.querySelector('#nsc').onclick=()=>w.remove()};
function setW(w){frame.style.setProperty('--w',w?w+'px':'100%');$('w390').setAttribute('aria-pressed',w===390);$('w1440').setAttribute('aria-pressed',w===1440);$('wauto').setAttribute('aria-pressed',!w);setTimeout(place,300)}
$('w390').onclick=()=>setW(390);$('w1440').onclick=()=>setW(1440);$('wauto').onclick=()=>setW(0);
function setT(t){document.documentElement.setAttribute('data-theme',t);$('tl').setAttribute('aria-pressed',t==='light');$('td').setAttribute('aria-pressed',t==='dark')}
$('tl').onclick=()=>setT('light');$('td').onclick=()=>setT('dark');
render();place();
</script>

```
