---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Docente
rol: Docente
archivo original: DocenteCargaDeNotas.html
artifact: https://claude.ai/artifact/R5Ro5oPMJdGQy1VfjNxVa2
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Docente · Carga de notas

Detectada por la prueba de punta a punta (#465): el docente no tiene dónde cargar notas. Nueva pestaña **Notas** en `DocenteComisionDetalle` (hoy Evaluación / Avisos), para comisiones de carrera y de curso.

Estados: con datos, cargando, vacío, error y sin esquema. Los selectores "Estado" y "Esquema" (barra inferior "Solo mockup") son controles SOLO del mockup (no van en la pantalla real). Responsive 1440 / 390 px, claro y oscuro.

**Rehecho el 2-nov tras el rechazo de Gabriel** (en 390 px cada alumno era una tarjeta con los ítems apilados). Ahora la grilla es horizontal también en móvil: una fila por alumno, columnas = ítems del esquema + Nota final, columna Alumno fija a la izquierda (con la condición como pill debajo del nombre), Nota final fija a la derecha, cabecera fija, scroll horizontal con indicador de overflow, filas compactas. Estado: en revisión.

## De dónde salen las columnas (esquema de la comisión)

- Las columnas **no son fijas**: salen del esquema de evaluación de la comisión y su cuatrimestre/año. El mockup trae dos ejemplos (selector "Esquema" del mockup): cuatrimestral con 2 parciales + 2 TP + final, y anual con 4 parciales + 3 TP + final.
- **Endpoint que entrega las columnas (existe):** `GET /me/section-evaluation-configs/{sectionId}` (DOCENTE). `SectionEvaluationConfigResponse` trae `examCountExpected` (parciales, del `EvaluationScheme`; la config admite hasta 4 fechas `exam1..4Date`), `tpCount` (TP, hasta 3 fechas `tp1..3DueDate`), `hasFinal` + `finalCall1/2Date`, los mínimos (`minRegularGrade`, `minApprovalGrade`, `promotionMinGrade`) y `evaluationSchemeName`. Es el mismo dato que revisa el Director en "Revisar configuración de evaluación". Cada columna usa su fecha como subtítulo.
- Cada nota se carga con `POST .../grade-items` con `type` EXAM, TP o FINAL y `sequenceNumber` (Parcial 2 = EXAM 2). El servidor calcula la condición con `EvaluationScheme` (`examCountExpected`, `tpCountExpected`, método de agregación, mínimos).
- **Ojo:** `GET /me/section-evaluation-configs/{id}` es solo de carrera. Para comisiones de **curso** no hay endpoint equivalente (requiere backend nuevo). Y el esquema tiene `tpCountExpected` pero `EvaluationSchemeResponse` no lo expone; la grilla usa el `tpCount` de la config, que hay que garantizar que coincida.

## Componentes a usar

- Tabs `segmented` (existente) con una pestaña nueva "Notas".
- Grilla horizontal alumno x ítem: no usa `DataTable` en modo tarjetas; se usa `mobileLayout='scroll'` (tabla con scroll horizontal) con columna Alumno y Nota final sticky. Filtro estilo Excel de Condición (`ColumnFilter`, fuera de la celda fija para que no se recorte) y orden por alumno. **Excepción justificada a "no editar inline en tablas"**: es una grilla de carga, como Tomar asistencia.
- `Input` por celda (40 px de alto en móvil), `StatusPill`, `Button gradient` único (Guardar N notas, barra sticky), `Skeleton`, `EmptyState`, toast resumen (`sonner`).
- **Componentes nuevos:** `GradeEntryCell` (estados editando / guardando / guardada / error con reintento, corrección anterior→nueva) y el indicador de overflow horizontal (puede subirse a `DataTable` con `mobileLayout='scroll'`). `Sheet` por alumno ya existe.

## Endpoints y huecos de backend

- **Existentes:** `GET /{program|course}-sections/{id}/roster` (alumno, DNI, ausencias, asistencia, en riesgo; DOCENTE, OWNER), `POST /section-enrollments/{id}/grade-items` y `POST /course-section-enrollments/{id}/grade-items` (DOCENTE; type, sequenceNumber, date, score 1 a 10 con 2 decimales, comments, weight, examBoardId; reenviar el mismo type+sequenceNumber corrige), `GET /me/section-evaluation-configs/{sectionId}` (columnas, ver arriba).
- **Requiere backend nuevo:** (1) `GET` de notas ya cargadas de una comisión para el DOCENTE (hoy `GET .../grade-items` es solo PRECEPTOR/ADMINISTRATIVO/DIRECTOR y por inscripción): sin él la grilla no sabe qué está cargado. (2) Condición actual y nota final de cada alumno (Cursando/Regular/Libre/Aprobado, `finalScore`) en ese mismo GET o en el roster. (3) Esquema/columnas de comisiones de curso. (4) Lote opcional: hoy es un POST por celda; el mockup los dispara en secuencia desde un solo botón.
- Reglas del servidor reflejadas: el FINAL exige alumno regular (celda deshabilitada con tooltip), sin esquema el POST falla (estado "Sin esquema"), al guardar se recalcula la condición.

## Revisión ux-advisor

- **Incorporado (ronda 1):** estado por celda y un solo toast resumen; Final deshabilitado con tooltip; corrección anterior→nueva inline; Sheet por alumno para fecha y comentario; sin ausencias en la grilla; Reintentar corregido; Guardar excluye y bloquea notas inválidas; aviso al salir con notas sin guardar.
- **Incorporado (ronda 2, grilla horizontal en 390 px):** cabecera fija con scroll vertical propio; filtro de Condición fuera de la celda fija (no se recorta); inputs de 40 px y Reintentar de 28 px (más táctiles); Nota final fija a la derecha; barra con el único CTA fija arriba al hacer scroll.
- **Descartado:** renombrar la pestaña Evaluación a "Esquema" (pantalla existente); reordenar columnas cronológicamente (se agrupan Parciales y TP como en el esquema); llegar a 44 px de alto táctil (la fila compacta pedida por Gabriel lo impide; se deja en 40).

## Revisión mobile (3-nov, feedback de Gabriel)

- **Lo que se veía mal a 390 px:** (ya aprobado el criterio) solo se movió la barra Estado/Esquema a la barra inferior del mockup y se agregó el header de app con hamburguesa.
- **Cambios:** tabla horizontal compacta (primera columna fija con sombra, cabecera fija, indicador de overflow, filas de 46 px, sin tarjetas apiladas); filtros Excel en la cabecera con popover `fixed` que no se recorta y que se abre hacia arriba si no entra; tabs segmentadas con scroll a la activa y difuminado en los bordes; header de app con hamburguesa; los controles Estado/Esquema/tema pasaron a una barra inferior discreta, punteada y rotulada "Solo mockup" (no forman parte de la pantalla); stats de un vistazo (número grande); 
- **ux-advisor (ronda mobile):** incorporado: botones de cabecera de 44 px, popover con tope de alto y volteo, tooltip de "En riesgo" también por foco/tap, toasts sobre la barra del mockup. Descartado: quitar el scroll vertical interno de la tabla (se limita a la altura de pantalla para mantener la cabecera fija, criterio aprobado en Carga de notas); unificar el clic de fila entre las dos pantallas (en el legajo la fila expande el detalle de la cursada, en Inscriptos abre el legajo).
- Verificado con screenshots a 390 px (claro y oscuro) en con datos, cargando, vacío y error, y con el filtro abierto.

## Código fuente

```html
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Docente · Carga de notas</title>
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
<style>.col>*,.content>*,.glass{min-width:0;max-width:100%}.hs{position:relative;min-width:0;max-width:100%}.hsc{max-width:100%;max-height:62vh;overflow:auto}#bar{position:sticky;top:0;z-index:8;background:var(--dialog-bg);padding:8px 0;border-radius:10px}.grid td.fin,.grid th.fin{position:sticky;right:0;z-index:3;background:var(--dialog-bg);min-width:68px;box-shadow:-6px 0 8px -6px oklch(30% 0.05 260 / .25)}.grid th.fin{z-index:5}.hsc{overflow-x:auto;border-radius:10px}.grid{border-collapse:separate;border-spacing:0;width:max-content;min-width:100%}.grid th,.grid td{padding:6px 7px;white-space:nowrap}.grid td{border-top:1px solid var(--border);height:46px}.grid th.num{text-align:right}.grid td.stk,.grid th.stk{position:sticky;left:0;z-index:3;background:var(--dialog-bg);min-width:148px;max-width:148px;white-space:normal;box-shadow:6px 0 8px -6px oklch(30% 0.05 260 / .25)}.grid th{background:var(--dialog-bg);z-index:4}.grid th.stk{z-index:5}.grid tbody tr:hover td{background:var(--accent-soft)}.grid tbody tr:hover td.stk{background:var(--accent-soft)}.hsm{position:absolute;top:0;right:68px;bottom:0;width:36px;pointer-events:none;opacity:0;transition:opacity .25s;display:flex;align-items:center;justify-content:flex-end;padding-right:6px;color:var(--ink-soft);font-size:20px;background:linear-gradient(90deg,transparent,var(--dialog-bg));border-radius:0 10px 10px 0}.hsm.on{opacity:1}@media(max-width:767px){.grid td.stk,.grid th.stk{min-width:106px;max-width:106px}.grid th.fin{white-space:normal;min-width:52px;max-width:56px;text-align:right}.grid td.fin,.grid th.fin{min-width:52px}.hsm{right:56px}.glass.card{padding:12px}}</style>
<script>
const NAV=['Inicio', 'Mis comisiones', 'Tomar asistencia'],ACTIVE='Mis comisiones',ROLE='Docente',USER='Laura Méndez',STATES=[['data', 'Con datos'], ['loading', 'Cargando'], ['empty', 'Vacío'], ['error', 'Error'], ['noscheme', 'Sin esquema']];const EXTRA_CTRL='<span class="lbl">Esquema</span><div id="schSeg"></div>';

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

let COLS,S,K='q';
const CONDS={cursando:['accent','Cursando'],regular:['success','Regular'],libre:['danger','Libre'],aprobado:['success','Aprobado'],desaprobado:['danger','Desaprobado']};
const SQ=[
 {id:1,n:'Acosta, Joaquín',dni:'40.118.992',c:'libre',reg:false,sc:{E1:3,E2:null,T1:5.5,T2:null,F:null}},
 {id:2,n:'Benítez, Lucía',dni:'42.007.315',c:'regular',reg:true,sc:{E1:7,E2:8,T1:9,T2:8.5,F:null}},
 {id:3,n:'Fernández, Mateo',dni:'41.552.870',c:'cursando',reg:false,sc:{E1:6,E2:null,T1:7,T2:null,F:null}},
 {id:4,n:'Giménez, Tomás',dni:'41.903.446',c:'cursando',reg:false,sc:{E1:null,E2:null,T1:null,T2:null,F:null}},
 {id:5,n:'Ibarra, Nicolás',dni:'42.331.108',c:'desaprobado',reg:false,sc:{E1:2,E2:3.5,T1:4,T2:null,F:null}},
 {id:6,n:'Peralta, Martina',dni:'41.760.229',c:'aprobado',reg:true,sc:{E1:9,E2:9.5,T1:10,T2:9,F:null}},
 {id:7,n:'Rossi, Camila',dni:'42.114.673',c:'regular',reg:true,sc:{E1:6.5,E2:7,T1:8,T2:7.5,F:8}},
 {id:8,n:'Suárez, Valentina',dni:'41.236.587',c:'regular',reg:true,sc:{E1:8,E2:null,T1:9,T2:null,F:null}}];
const SA=[
 {id:21,n:'Bianchi, Julieta',dni:'41.880.234',c:'regular',reg:true,sc:{E1:8,E2:7,E3:8,E4:null,T1:9,T2:8,T3:null,F:null},ff:null},
 {id:22,n:'Cardozo, Ramiro',dni:'40.771.905',c:'libre',reg:false,sc:{E1:4,E2:null,E3:null,E4:null,T1:5,T2:null,T3:null,F:null},ff:null},
 {id:23,n:'Domínguez, Aylén',dni:'42.215.660',c:'cursando',reg:false,sc:{E1:6,E2:6.5,E3:null,E4:null,T1:7,T2:7,T3:null,F:null},ff:null},
 {id:24,n:'Funes, Bautista',dni:'41.449.118',c:'aprobado',reg:true,sc:{E1:9,E2:9,E3:10,E4:9,T1:10,T2:9,T3:10,F:9.5},ff:9.5},
 {id:25,n:'Molina, Sofía',dni:'42.060.371',c:'cursando',reg:false,sc:{E1:null,E2:null,E3:null,E4:null,T1:null,T2:null,T3:null,F:null},ff:null},
 {id:26,n:'Vera, Matías',dni:'41.302.846',c:'regular',reg:true,sc:{E1:7,E2:7,E3:6.5,E4:null,T1:8,T2:7.5,T3:8,F:null},ff:null}];
SQ.forEach(s=>{s.ff=s.sc.F});
const SCH={
 q:{title:'Análisis Matemático I · Comisión A',tag:'Cuatrimestral',data:SQ,note:'Esquema cuatrimestral: 2 parciales, 2 TP y final. Regular desde 6, aprueba con 7, promoción desde 8. El final solo se carga a alumnos regulares.',cols:[['E1','Parcial 1','15/09'],['E2','Parcial 2','27/10'],['T1','TP 1','08/09'],['T2','TP 2','20/10'],['F','Final','02/12']]},
 a:{title:'Historia del Arte Argentino · Comisión A',tag:'Anual',data:SA,note:'Esquema anual: 4 parciales, 3 TP y final. Regular desde 6, aprueba con 7. El final solo se carga a alumnos regulares.',cols:[['E1','Parcial 1','28/04'],['E2','Parcial 2','30/06'],['E3','Parcial 3','15/09'],['E4','Parcial 4','10/11'],['T1','TP 1','14/04'],['T2','TP 2','23/06'],['T3','TP 3','29/09'],['F','Final','02/12']]}};
var sortAsc=true,condF=null,openPop=false;
function useScheme(k){K=k;COLS=SCH[k].cols;S=SCH[k].data;S.forEach(s=>{s.d={};s.st={}});condF=null;openPop=false}


useScheme('q');
const f=v=>v==null?'':String(v).replace('.',',');
const parse=v=>{const x=parseFloat(String(v).replace(',','.'));return isNaN(x)?null:x};
const valid=x=>x==null||(x>=1&&x<=10&&Math.round(x*100)===x*100);
const pend=()=>S.reduce((a,s)=>a+Object.keys(s.d).filter(k=>s.st[k]!=='saving'&&valid(parse(s.d[k]))).length,0);
const bad=()=>S.some(s=>Object.keys(s.d).some(k=>!valid(parse(s.d[k]))));
function head(){return `<div class="col"><a class="back">← Mis comisiones</a><div class="row"><h1>${SCH[K].title}</h1>${tag('success','Cursada abierta')}${tag('neutral',SCH[K].tag)}</div><div id="tabs"></div></div>`}
function scheme(){return `<div class="note">${SCH[K].note}</div>`}
function popHtml(){return openPop?`<div class="pop" id="pop" style="top:40px;left:0">${Object.keys(CONDS).map(k=>`<label><input type="checkbox" data-c="${k}" ${!condF||condF.includes(k)?'checked':''}> ${CONDS[k][1]} <span class="muted">${S.filter(s=>s.c===k).length}</span></label>`).join('')}</div>`:''}
function table(){let rows=S.filter(s=>!condF||condF.includes(s.c)).sort((a,b)=>sortAsc?a.n.localeCompare(b.n):b.n.localeCompare(a.n));
 const th=COLS.map(c=>`<th class="num"><div>${c[1]}</div><div class="muted" style="text-transform:none;letter-spacing:0;font-weight:500;font-size:10.5px">${c[2]}</div></th>`).join('');
 const pop0=openPop?`<div class="pop" id="pop" style="top:38px;left:0">${Object.keys(CONDS).map(k=>`<label><input type="checkbox" data-c="${k}" ${!condF||condF.includes(k)?'checked':''}> ${CONDS[k][1]} <span class="muted">${S.filter(s=>s.c===k).length}</span></label>`).join('')}</div>`:'';
 const body=rows.map(s=>`<tr><td class="stk"><a class="back" data-open="${s.id}" style="color:var(--ink);font-size:13px;display:block;line-height:1.25">${esc(s.n)}</a><span class="${s.c==='libre'?'tip':''}" ${s.c==='libre'?'data-tip="Libre por ausencias"':''} style="display:inline-block;margin-top:3px">${tag(...CONDS[s.c])}</span></td>${COLS.map(c=>cell(s,c[0],c[1])).join('')}<td class="num fin"><b>${s.ff==null?'—':f(s.ff)}</b></td></tr>`).join('');
 return `<div class="hs"><div class="hsc" id="hsc" style="min-height:${openPop?240:0}px"><table class="grid"><thead><tr><th class="stk" style="position:sticky;top:0"><button class="thb" id="srt">Alumno ${sortAsc?'↑':'↓'}</button></th>${th}<th class="num fin">Nota final</th></tr></thead><tbody>${body}</tbody></table></div><div class="hsm" id="hsm" aria-hidden="true">›</div></div>`}
function cell(s,k,lab){const saved=s.sc[k],has=k in s.d,v=has?s.d[k]:saved,st=s.st[k]||'';
 const off=k==='F'&&!s.reg,inv=has&&!valid(parse(v));
 const corr=has&&saved!=null&&parse(v)!=null&&parse(v)!==saved&&valid(parse(v))?`<div class="muted" style="font-size:10px;white-space:nowrap">${f(saved)}→${f(parse(v))}</div>`:'';
 const ic=st==='saving'?'<span class="spin"></span>':st==='saved'?'<span style="color:var(--success);font-size:12px">✓</span>':st==='error'?`<button class="btn ghost" data-retry="${s.id}|${k}" style="height:28px;padding:0 6px;font-size:11px;color:var(--danger)">Reintentar</button>`:'';
 const inp=`<input type="text" inputmode="decimal" aria-label="${lab} de ${esc(s.n)}" data-s="${s.id}" data-k="${k}" value="${f(v)}" ${off||st==='saving'?'disabled':''} style="width:56px;height:40px;padding:4px 6px;text-align:right;${inv?'border-color:var(--danger);':''}${has&&!inv?'border-color:var(--accent);':''}">`;
 return `<td class="num"><div class="${off?'tip':''}" ${off?'data-tip="Requiere condición regular"':''} style="display:inline-flex;flex-direction:column;align-items:flex-end;gap:1px">${inp}${corr}${ic}</div></td>`}
function bar(){const n=pend(),b=bad();window.onbeforeunload=n?()=>'':null;return `<div class="row sp"><div class="row" style="position:relative"><button class="btn out fbtn ${condF?'act':''}" id="flt" aria-label="Filtrar por condición" style="height:34px">Condición ▾</button>${popHtml()}<span class="muted">${n?`<b style="color:var(--ink)">${n}</b> sin guardar`:'Todo guardado'}${b?' · <span class="err">hay notas fuera de 1 a 10</span>':''} · se guarda una nota por ítem y alumno</span></div><button class="btn grad" id="save" ${n&&!b?'':'disabled'}>Guardar ${n||''} ${n===1?'nota':'notas'}</button></div>`}
function paint(){const t=$('#tbl');if(!t)return;const sc=$('#hsc'),x=sc?sc.scrollLeft:0;t.innerHTML=table();$('#bar').innerHTML=bar();const n=$('#hsc');n.scrollLeft=x;const m=$('#hsm'),u=()=>m.classList.toggle('on',n.scrollWidth-n.clientWidth-n.scrollLeft>6);n.onscroll=u;u();wire()}
function wire(){$$('[data-s]').forEach(i=>{i.oninput=()=>{const s=S.find(x=>x.id==i.dataset.s),k=i.dataset.k,x=parse(i.value);if(i.value.trim()===''||x===s.sc[k]){delete s.d[k]}else s.d[k]=i.value;s.st[k]='';$('#bar').innerHTML=bar();const td=i.closest('td');i.style.borderColor=valid(parse(i.value))?(k in s.d?'var(--accent)':''):'var(--danger)';$('#save').onclick=save}});
 $$('[data-open]').forEach(a=>a.onclick=()=>openSheet(+a.dataset.open));
 const sr=$('#srt');if(sr)sr.onclick=()=>{sortAsc=!sortAsc;paint()};
 const fl=$('#flt');if(fl)fl.onclick=e=>{openPop=!openPop;paint()};
 $$('#pop input').forEach(c=>c.onchange=()=>{const all=Object.keys(CONDS);let cur=condF||all;cur=c.checked?[...cur,c.dataset.c]:cur.filter(x=>x!==c.dataset.c);condF=cur.length===all.length?null:cur;paint();});
 $$('[data-retry]').forEach(b=>b.onclick=()=>{const[i,k]=b.dataset.retry.split('|');const s=S.find(x=>x.id==i);s.st[k]='';paint()});
 const sv=$('#save');if(sv)sv.onclick=save}
function save(){const jobs=[];S.forEach(s=>Object.keys(s.d).forEach(k=>{if(valid(parse(s.d[k])))jobs.push([s,k])}));if(!jobs.length)return;let ok=0,bad=0;jobs.forEach(([s,k])=>s.st[k]='saving');paint();
 jobs.forEach(([s,k],i)=>setTimeout(()=>{if(s.id===4){s.st[k]='error';bad++}else{s.sc[k]=parse(s.d[k]);delete s.d[k];s.st[k]='saved';ok++;if(k==='F'&&s.sc.F>=7)s.c='aprobado'}paint();if(i===jobs.length-1){toast(bad?`${ok} guardadas, ${bad} con error`:`${ok} ${ok===1?'nota guardada':'notas guardadas'}`,bad?'bad':'ok');setTimeout(()=>{S.forEach(s=>Object.keys(s.st).forEach(k=>{if(s.st[k]==='saved')s.st[k]=''}));paint()},1500)}},500*(i+1)))}
function openSheet(id){const s=S.find(x=>x.id===id);const sh=$('#sheet');sh.innerHTML=`<div class="row sp"><div><h2>${esc(s.n)}</h2><div class="muted">DNI ${s.dni}</div></div><button class="iconbtn" id="x" aria-label="Cerrar">✕</button></div>${tag(...CONDS[s.c])}`+COLS.map(c=>{const off=c[0]==='F'&&!s.reg;return `<div class="fld"><label>${c[1]} · ${c[2]}</label><div class="row" style="flex-wrap:nowrap"><input type="text" value="${f(c[0] in s.d?s.d[c[0]]:s.sc[c[0]])}" ${off?'disabled':''} data-sk="${c[0]}" style="width:90px"><input type="text" placeholder="Comentario (opcional)" ${off?'disabled':''}></div></div>`}).join('')+`<button class="btn out" id="ap">Aplicar a la grilla</button>`;sh.classList.add('open');$('#x').onclick=()=>sh.classList.remove('open');$('#ap').onclick=()=>{$$('[data-sk]',sh).forEach(i=>{const k=i.dataset.sk,x=parse(i.value);if(i.value.trim()===''||x===s.sc[k])delete s.d[k];else s.d[k]=i.value});sh.classList.remove('open');paint()}}
function render(){const v=$('#view');v.innerHTML=head()+'<div id="body"></div><aside class="sheet" id="sheet"></aside>';
 const ss=$('#schSeg');if(ss){seg(ss,[['q','Cuatrimestral'],['a','Anual']],K,x=>{useScheme(x);render()})}
 seg($('#tabs'),[['e','Evaluación'],['a','Avisos'],['n','Notas']],'n',x=>{if(x!=='n'){toast('Pestaña existente de la comisión','ok');}});
 $$('#tabs button').forEach(b=>{if(b.dataset.v!=='n')b.addEventListener('click',()=>{setTimeout(()=>{$$('#tabs button').forEach(y=>y.classList.toggle('on',y.dataset.v==='n'));const p=$('#tabs .pill'),on=$('#tabs button.on');p.style.transform=`translateX(${on.offsetLeft}px)`;p.style.width=on.offsetWidth+'px'},0)})});
 const b=$('#body');
 if(STATE==='loading'){b.innerHTML=`<div class="glass card">${sk(1,14)}${sk(6,44)}</div>`;return}
 if(STATE==='error'){b.innerHTML=`<div class="glass card">${empty('⚠️','No se pudieron cargar las notas','Revisá tu conexión e intentá de nuevo.','<button class="btn out" onclick="STATE=\'data\';render()">Reintentar</button>')}</div>`;return}
 if(STATE==='empty'){b.innerHTML=`<div class="glass card">${empty('👥','Todavía no hay alumnos inscriptos','Cuando se inscriba el primero vas a poder cargar sus notas acá.')}</div>`;return}
 if(STATE==='noscheme'){b.innerHTML=`<div class="glass card">${empty('📋','Esta comisión no tiene esquema de evaluación','Dirección tiene que asignarle un esquema antes de que puedas cargar notas.')}</div>`;return}
 b.innerHTML=`<div class="glass card col st">${scheme()}<div id="bar"></div><div id="tbl"></div></div>`;paint()}

const boot=()=>{mountShell();render()};document.readyState==='loading'?document.addEventListener('DOMContentLoaded',boot):boot();
</script>

```
