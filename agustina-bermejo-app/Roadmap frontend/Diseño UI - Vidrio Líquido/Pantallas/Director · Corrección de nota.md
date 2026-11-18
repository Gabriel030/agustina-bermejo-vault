---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Director · Comisión · Notas
rol: Director
archivo original: Director · Corrección de nota.html
artifact: https://claude.ai/artifact/Kec6qtWWJAGhquoDVmaVwj
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (usuario, 2026-11-07)
---
# Director · Corrección de nota

Resuelve la corrección de una nota ya publicada (backend PR #699): solo el Director, hasta el fin del cuatrimestre, con motivo obligatorio y aviso al alumno. Extiende [[Docente · Publicar notas]] y [[Docente · Carga de notas]]. Controles solo-mockup: rol (Director / Docente / Alumno), cuatrimestre (vigente / vencido) y respuesta del servidor al confirmar (200, 409 fuera de plazo, 409 no publicada, 409 misma nota).

## Decisiones de diseño
- Punto de entrada: pestaña Notas de la comisión con grilla compartida por rol. Director: notas de solo lectura; tocar una nota abre el panel lateral del alumno con una fila por ítem y botón Corregir. Marcas: punto accent = Corregida, punto warning = Sin publicar.
- Docente: celdas publicadas como Input deshabilitado con tooltip "Publicada: solo Dirección puede corregirla" y una línea explicativa; sin candados.
- Corrección en 2 pasos dentro del Sheet del alumno (sin Dialog): Datos (nota actual, nota nueva, motivo con contador /500, impacto en 2 líneas) y Confirmar (tabla Hoy / Nuevo / Diferencia, fila Condición "Se recalcula", motivo citado). Se aplica al confirmar.
- Errores: sin cambios se previene en el paso 1 (inline, botón deshabilitado). Fuera de plazo se calcula en el front (banner único + Corregir deshabilitado con tooltip). Los 409 al confirmar cierran el diálogo, refrescan y avisan por toast.
- Historial por nota en el panel lateral: solo correcciones, orden por fecha, sin filtro (decisión del usuario), cards en móvil. Autor siempre "Dirección".
- Alumno: tag Corregida con tooltip (nota anterior y motivo), "antes N" visible sin hover, y notificación con el cambio y la condición recalculada.
- Móvil: la grilla mantiene scroll horizontal con columna sticky (patrón existente), el panel lateral ocupa todo el ancho.

## Componentes a usar
GlassCard, Tabs segmented, StatusPill, Button gradient/outline/ghost, Sheet con flujo de 2 pasos (`GradeStudentSheet`) y Stepper compartido, Textarea con contador, Sheet (`GradeStudentSheet`), Table con filtro Excel (`ColumnFilter`), Breadcrumb, Tooltip, toast (sonner), Sidebar por rol.
Componentes nuevos a crear: `GradeCorrectionSteps` y `GradeAuditSheetView`. Reuso con promoción a `components/`: `TermDiffTable` (hoy en academic-structure). Pendiente: promover la comisión a `SectionDetail` compartida (hoy la grilla solo vive en `/docente/mis-comisiones/:sectionId`).

## Revisión ux-advisor
Incorporados: entrada de Director en una grilla compartida; celda de solo lectura con Corregir dentro del panel del alumno (no lápiz en hover); sin muro de candados para el docente; paso 2 como estado del mismo Dialog; errores 409 por toast; fuera de plazo calculado en el front y mostrado una vez; fila Condición en la tabla; mantener scroll horizontal en móvil en vez de cards de grilla.
Descartados: ninguno del todo. Parcial: se mantuvo el filtro por Tipo (pedido del usuario) aunque con pocos valores puede sobrar; se mantuvo "Persona #id" (pedido) en vez de "Otro usuario".
Dependencias señaladas: el front hoy no tiene el estado Publicada/Sin publicar (depende de la fase de publicación) y el backend no previsualiza la condición resultante.

## Decisiones del usuario (2026-11-07)
Entrada = comisión compartida con pestaña Notas por rol; el alumno ve el motivo; condición = fila genérica "Se recalcula"; historial sin filtro por Tipo (el backend solo audita correcciones), autor "Dirección". Reconciliado [[Docente · Publicar notas]]: el docente ya no corrige.

## Segunda revisión ux-advisor
Incorporados: la nota tocada resalta su evaluación en el panel; plazo vencido ya no se repite en el encabezado (queda el banner); motivo visible como línea en la vista del alumno (no solo tooltip); Escape cierra diálogo y panel.
Incorporados después (decisión del usuario, 2026-11-07): los 2 pasos van dentro del Sheet (sin Dialog apilado) con indicador de pasos tipo `Stepper` compartido; en móvil el Sheet sube desde abajo; tooltip del docente accesible por teclado (celda readOnly + aria-describedby); estados cargando/vacío/error de la grilla (selector solo-mockup "Grilla"); trampa de foco, Escape y aria-labelledby en el Sheet; clases `card-avisos`/`tabla-avisos` en el markup.

## Código fuente
```html
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Director · Corrección de nota</title>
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
<style>
.tip.wrap:hover::after,.tip.wrap:focus::after{white-space:normal;width:230px;text-align:left}
.gc{display:inline-block;min-width:44px;text-align:right;font-variant-numeric:tabular-nums;font-weight:600;padding:8px 6px;border-radius:8px;border:0;background:none;cursor:pointer}
.gc:hover{background:var(--surface)}.gc.dim{color:var(--ink-faint);font-weight:500}
.mk{display:inline-block;width:7px;height:7px;border-radius:50%;margin-left:4px;vertical-align:middle}.mk.c{background:var(--accent)}.mk.u{border:1.5px solid var(--warning)}
.irow{display:flex;align-items:center;gap:10px;flex-wrap:wrap;justify-content:space-between;border-top:1px solid var(--border);padding:12px 0}
.irow .l{min-width:120px;flex:1}.irow .v{font-family:'Sora';font-weight:700;font-size:20px;font-variant-numeric:tabular-nums;min-width:50px;text-align:right}
.dlg.big{max-width:480px;max-height:calc(100vh - 32px);overflow:auto}
.steps{display:flex;gap:6px;align-items:center;font-size:11.5px;color:var(--ink-faint);font-weight:700;text-transform:uppercase;letter-spacing:.06em}
.steps b{color:var(--accent)}
.diff th{position:static;background:none}.diff td,.diff th{padding:9px 8px}.diff td.d{font-weight:700}
.quote{border-left:3px solid var(--accent);padding:2px 0 2px 12px;color:var(--ink-soft);font-size:13px;white-space:pre-wrap}
.imp{display:flex;flex-direction:column;gap:6px;font-size:12.5px;color:var(--ink-soft)}.imp div{display:flex;gap:8px}
.ctr{font-size:11.5px;color:var(--ink-faint);text-align:right}.ctr.bad{color:var(--danger)}
.notif{display:flex;gap:12px;align-items:flex-start;padding:14px 16px;border-left:4px solid var(--accent)}
.notif .ic{width:34px;height:34px;border-radius:10px;background:var(--accent-soft);display:grid;place-items:center;flex-shrink:0}
.mock select{width:auto;padding:3px 8px;font-size:11.5px;border-radius:8px}
.ov{z-index:75}.sheet{z-index:61}input:disabled{opacity:.6;cursor:not-allowed}input.lk{opacity:.7;cursor:not-allowed}.tip:focus-within::after{content:attr(data-tip);position:absolute;bottom:calc(100% + 6px);right:0;background:var(--ink);color:var(--bg1);padding:5px 9px;border-radius:8px;font-size:11.5px;white-space:nowrap;z-index:20;font-weight:500}
.stp{display:flex;align-items:center;gap:8px;font-size:12px;font-weight:700;color:var(--ink-faint)}.stp span{display:flex;align-items:center;gap:6px}.stp i{width:22px;height:22px;border-radius:50%;display:grid;place-items:center;font-style:normal;background:var(--neutral-bg);color:var(--ink-faint)}.stp .cur{color:var(--ink)}.stp .cur i{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:#fff}.stp .done{color:var(--success-ink)}.stp .done i{background:var(--success-bg);color:var(--success-ink)}.stp u{flex:1;height:2px;background:var(--border);max-width:60px}
.sheet h2{font-size:18px}
@media(max-width:767px){.sheet{top:auto;left:0;right:0;bottom:0;width:100%;max-height:88vh;border-left:0;border-top:1px solid var(--border);border-radius:18px 18px 0 0;transform:translateY(105%)}.sheet.open{transform:none}}
.sheet{padding-bottom:84px}.diff{width:100%}@media(max-width:767px){.diff td,.diff th{padding:8px 4px;font-size:12.5px}.diff th{font-size:10px}}
</style>

<script>
var GST='data';let ROLE_K='director',PLAZO='ok',SRV='ok',SHEETID=null,HIST=null,DLG=null;
const NAVS={director:[['Inicio','Alumnos','Personal','Aprobaciones','Gestión académica','Esquemas de evaluación','Facturación','Descuentos','Recordatorios de pago','Corridas de facturación','Emisión mensual','Financiero'],'Gestión académica','Director','Marcos Ledesma'],docente:[['Inicio','Mis comisiones','Tomar asistencia'],'Mis comisiones','Docente','Laura Méndez'],alumno:[['Inicio','Mis cursos','Mis carreras','Pagos','Opciones'],'Mis cursos','Alumno','Valentina Suárez']};
let NAV=NAVS.director[0],ACTIVE=NAVS.director[1],ROLE=NAVS.director[2],USER=NAVS.director[3];
const STATES=[['director','Director'],['docente','Docente'],['alumno','Alumno']];
const EXTRA_CTRL='<span class="lbl">Cuatrimestre</span><div id="plSeg"></div><span class="lbl">Servidor al confirmar</span><select id="srv" aria-label="Respuesta del servidor"><option value="ok">200 OK</option><option value="late">409 fuera de plazo</option><option value="unpub">409 no publicada</option><option value="same">409 misma nota</option></select><span class="lbl">Grilla</span><select id="gst" aria-label="Estado de la grilla"><option value="data">Con datos</option><option value="loading">Cargando</option><option value="empty">Vacío</option><option value="error">Error</option></select>';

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

STATE='director';
const f=v=>v==null?'':String(v).replace('.',',');
const parse=v=>{const x=parseFloat(String(v).replace(',','.'));return isNaN(x)?null:x};
const valid=x=>x!=null&&x>=1&&x<=10&&Math.round(x*100)===x*100;
const COLS=[['P1','Parcial 1','15/09'],['P2','Parcial 2','27/10'],['T1','TP 1','08/09'],['FI','Final','02/12']];
const CONDS={regular:['success','Regular'],libre:['danger','Libre'],cursando:['accent','Cursando']};
const ENDS={ok:'18/12/2026',late:'30/07/2026'};
const END=()=>ENDS[PLAZO];
const ST=[
 {id:1,n:'Benítez, Lucía',c:'regular',sc:{P1:[7,1],P2:[8,1],T1:[9,1],FI:[null,0]}},
 {id:2,n:'Fernández, Mateo',c:'cursando',sc:{P1:[6,1],P2:[null,0],T1:[7,1],FI:[null,0]}},
 {id:3,n:'Ibarra, Nicolás',c:'libre',sc:{P1:[2,1],P2:[3.5,1],T1:[4,1],FI:[null,0]}},
 {id:4,n:'Rossi, Camila',c:'regular',sc:{P1:[6.5,1],P2:[7,1],T1:[8,1],FI:[8,0]}},
 {id:5,n:'Suárez, Valentina',c:'regular',sc:{P1:[7,1],P2:[8,1],T1:[9,1],FI:[null,0]}}];
const AUD={'5|P1':[{k:'Corrección',p:6,n:7,r:'Se sumó el ejercicio 4, omitido en la planilla de corrección.',by:'Dirección',at:'22/09/2026 15:40'}]};
const hist=(sid,k)=>AUD[sid+'|'+k]||[];
const nCorr=(sid,k)=>hist(sid,k).slice().length;
const stu=id=>ST.find(s=>s.id===id);
const cname=k=>COLS.find(c=>c[0]===k)[1];
const pubState=(s,k)=>{const [v,p]=s.sc[k];return v==null?'none':!p?'unpub':nCorr(s.id,k)?'corr':'pub'};
const stTag=x=>({none:tag('neutral','Sin nota'),unpub:tag('warning','Sin publicar'),pub:tag('success','Publicada'),corr:tag('accent','Corregida')})[x];
const canCorrect=(s,k)=>STATE==='director'&&PLAZO==='ok'&&['pub','corr'].includes(pubState(s,k));
function head(){const d=STATE==='director';
 const crumb=d?'<div class="crumb"><span>Gestión académica</span>›<span>Carreras</span>›<span>Análisis Matemático I</span>›<b>Comisión A</b></div>':'<a class="back">← Mis comisiones</a>';
 return `<div class="col">${crumb}<div class="row"><h1>Análisis Matemático I · Comisión A</h1>${tag('neutral','Cuatrimestral')}${d?`<span class="tip wrap" tabindex="0" data-tip="Dirección puede corregir notas ya publicadas hasta el fin del cuatrimestre. Cada corrección avisa al alumno.">${PLAZO==='ok'?tag('success','Corrección hasta '+END()):''}</span>`:''}</div><div id="tabs"></div></div>`}
function gridHtml(){const d=STATE==='director';
 const th=COLS.map(c=>`<th class="num"><div>${c[1]}</div><div class="muted" style="text-transform:none;letter-spacing:0;font-weight:500;font-size:10.5px">${c[2]}</div></th>`).join('');
 const body=ST.map(s=>`<tr><td class="stk"><a class="back" data-open="${s.id}" style="color:var(--ink);font-size:13px;display:block;line-height:1.25">${esc(s.n)}</a><span style="display:inline-block;margin-top:3px">${tag(...CONDS[s.c])}</span></td>${COLS.map(c=>cell(s,c[0],d)).join('')}</tr>`).join('');
 return `<div class="hs"><div class="hsc" id="hsc"><table class="grid tabla-avisos"><thead><tr><th class="stk">Alumno</th>${th}</tr></thead><tbody>${body}</tbody></table></div><div class="hsm" id="hsm" aria-hidden="true">›</div></div>`}
function cell(s,k,d){const st=pubState(s,k),v=s.sc[k][0];
 if(d){const mk=st==='corr'?'<i class="mk c" title="Corregida"></i>':st==='unpub'?'<i class="mk u" title="Sin publicar"></i>':'';
  return `<td class="num"><button class="gc ${st==='unpub'||st==='none'?'dim':''}" data-open="${s.id}" data-k="${k}" aria-label="${cname(k)} de ${esc(s.n)}: ${v==null?'sin nota':f(v)}${st==='corr'?', corregida':st==='unpub'?', sin publicar':''}">${v==null?'—':f(v)}${mk}</button></td>`}
 const locked=['pub','corr'].includes(st);
 return `<td class="num"><span class="${locked?'tip':''}" ${locked?'data-tip="Publicada: solo Dirección puede corregirla"':''}><input type="text" inputmode="decimal" aria-label="${cname(k)} de ${esc(s.n)}" value="${f(v)}" ${locked?'readonly aria-describedby="lockd" class="lk"':''} style="width:56px;height:40px;padding:4px 6px;text-align:right"></span></td>`}
function legend(){return STATE==='director'?`<div class="row muted"><span><i class="mk c" style="margin:0 6px 0 0"></i>Corregida</span><span><i class="mk u" style="margin:0 6px 0 0"></i>Sin publicar</span><span>Tocá una nota para ver el detalle y corregir.</span></div>`:`<div class="muted" id="lockd">Las notas publicadas quedan bloqueadas. Si hay un error, pedíselo a Dirección.</div>`}
function banner(){return STATE==='director'&&PLAZO==='late'?`<div class="banner danger" role="alert"><span>⚠</span><div><b>El plazo de corrección terminó el ${END()}.</b><br>Las notas publicadas de este cuatrimestre ya no se pueden corregir.</div></div>`:''}
function itemRow(s,k){const st=pubState(s,k),v=s.sc[k][0],nc=nCorr(s.id,k),can=canCorrect(s,k);
 const why=PLAZO==='late'?`Plazo vencido el ${END()}`:'Solo se corrigen notas publicadas';
 return `<div class="irow" ${k===ANCH?'style="background:var(--accent-soft);border-radius:10px;padding-left:8px;padding-right:8px"':''}><div class="l"><b>${cname(k)}</b><div class="muted">${COLS.find(c=>c[0]===k)[2]}</div></div><div class="v">${v==null?'—':f(v)}</div>${stTag(st)}<div class="row" style="gap:4px">${nc?`<button class="btn ghost" data-h="${k}">Historial (${nc})</button>`:''}${st==='none'?'':can?`<button class="btn out" data-c="${k}">Corregir</button>`:`<span class="tip wrap" tabindex="0" data-tip="${why}"><button class="btn out" disabled>Corregir</button></span>`}</div></div>`}
const cmp=(a,b)=>{const p=t=>t.split(' ')[0].split('/').reverse().join('')+t.split(' ')[1];return p(a.at)<p(b.at)?-1:1};
var DLGHTML='';
function sheetHtml(){const s=stu(SHEETID);if(!s)return '';if(DLG)return DLGHTML;
 if(HIST){const sorted=hist(s.id,HIST.k).slice().sort((a,b)=>HIST.asc?cmp(a,b):cmp(b,a));
  const tr=sorted.map(x=>`<tr><td data-l="Fecha">${x.at}</td><td class="num" data-l="Anterior">${f(x.p)}</td><td class="num" data-l="Nueva">${f(x.n)}</td><td data-l="Motivo" style="white-space:normal;min-width:150px">${esc(x.r)}</td><td data-l="Autor">Dirección</td></tr>`).join('');
  return `<div class="row sp"><a class="back" id="hb">← ${esc(s.n)}</a><button class="iconbtn" id="x" aria-label="Cerrar">✕</button></div><div><h2>Historial · ${cname(HIST.k)}</h2><div class="muted">Correcciones de esta nota</div></div><div class="glass tw"><table class="rt"><thead><tr><th><button class="thb fbtn" id="ha" aria-label="Ordenar por fecha">Fecha ${HIST.asc?'↑':'↓'}</button></th><th class="num">Anterior</th><th class="num">Nueva</th><th>Motivo</th><th>Autor</th></tr></thead><tbody>${tr}</tbody></table></div>`}
 return `<div class="row sp"><div><h2>${esc(s.n)}</h2><div class="muted">Análisis Matemático I · Comisión A</div></div><button class="iconbtn" id="x" aria-label="Cerrar">✕</button></div>${tag(...CONDS[s.c])}<div>${COLS.map(c=>itemRow(s,c[0])).join('')}</div>`}
function drawSheet(){const sh=$('#sheet');if(!sh)return;sh.innerHTML=sheetHtml();sh.classList.toggle('open',!!SHEETID);sh.setAttribute('role','dialog');sh.setAttribute('aria-modal','true');sh.setAttribute('aria-labelledby','sh-t');if(!SHEETID)return;const h2=$('h2',sh);if(h2)h2.id='sh-t';
 $('#x').onclick=()=>{if(DLG&&DLG.busy)return;DLG=null;SHEETID=null;HIST=null;drawSheet()};
 $$('[data-c]',sh).forEach(b=>b.onclick=()=>openDlg(SHEETID,b.dataset.c));
 $$('[data-h]',sh).forEach(b=>b.onclick=()=>{HIST={k:b.dataset.h,asc:false,f:null,pop:false};drawSheet()});
 const hb=$('#hb');if(hb){hb.onclick=()=>{HIST=null;drawSheet()};$('#ha').onclick=()=>{HIST.asc=!HIST.asc;drawSheet()}}}
function openDlg(sid,k){DLG={sid,k,step:1,val:'',why:'',busy:false};drawDlg()}
function drawDlg(){if(!DLG){drawSheet();return}
 const s=stu(DLG.sid),cur=s.sc[DLG.k][0],nv=parse(DLG.val),why=DLG.why.trim(),same=valid(nv)&&nv===cur,okv=valid(nv)&&!same,okw=why.length>=5&&DLG.why.length<=500;
 const hd=`<div class="row sp"><a class="back" id="bk0">← ${esc(s.n)}</a><button class="iconbtn" id="x" aria-label="Cerrar">✕</button></div><div class="stp" aria-label="Paso ${DLG.step} de 2"><span class="${DLG.step>1?'done':'cur'}"><i>${DLG.step>1?'✓':'1'}</i>Datos</span><u></u><span class="${DLG.step===2?'cur':''}"><i>2</i>Confirmar</span></div><div><h2>${DLG.step===1?'Corregir nota':'Confirmar corrección'}</h2><div class="muted">${esc(s.n)} · ${cname(DLG.k)}</div></div>`;
 let body,foot;
 if(DLG.step===1){body=`<div class="row" style="flex-wrap:nowrap;align-items:flex-start"><div class="fld" style="flex:1"><label>Nota actual</label><input type="text" value="${f(cur)}" readonly style="cursor:default"></div><div class="fld" style="flex:1"><label for="nv">Nota nueva</label><input id="nv" type="text" inputmode="decimal" value="${esc(DLG.val)}" placeholder="1 a 10" ${DLG.val&&!valid(nv)?'style="border-color:var(--danger)"':''}></div></div>${DLG.val&&!valid(nv)?'<div class="err">Ingresá una nota de 1 a 10 con hasta dos decimales.</div>':''}${same?'<div class="err">La nota nueva es igual a la actual.</div>':''}<div class="fld"><label for="why">Motivo</label><textarea id="why" rows="3" placeholder="Ej.: error de carga en la planilla">${esc(DLG.why)}</textarea><div class="ctr ${DLG.why.length>500||(DLG.why.length>0&&why.length<5)?'bad':''}">${DLG.why.length}/500 · mínimo 5</div></div><div class="imp"><div><span>🔔</span>El alumno recibe un aviso con la nota y el motivo.</div><div><span>↻</span>Se recalcula su condición.</div></div>`;
  foot=`<button class="btn out" id="cx">Cancelar</button><button class="btn grad" id="nx" ${okv&&okw?'':'disabled'}>Revisar cambios</button>`}
 else{const d=Math.round((nv-cur)*100)/100;body=`<table class="diff"><thead><tr><th></th><th class="num">Hoy</th><th class="num">Nuevo</th><th class="num">Diferencia</th></tr></thead><tbody><tr><td>${cname(DLG.k)}</td><td class="num">${f(cur)}</td><td class="num"><b>${f(nv)}</b></td><td class="num d">${d>0?'+':'−'}${f(Math.abs(d))}</td></tr><tr><td>Condición</td><td class="num">${CONDS[s.c][1]}</td><td class="num">Se recalcula</td><td class="num muted">—</td></tr></tbody></table><div class="fld"><label>Motivo</label><div class="quote">${esc(why)}</div></div><div class="note">Se aplica al confirmar y queda en el historial. Para revertirlo hay que hacer otra corrección.</div>`;
  foot=`<button class="btn out" id="bk" ${DLG.busy?'disabled':''}>Volver</button><button class="btn grad" id="cf" ${DLG.busy?'disabled':''}>${DLG.busy?'<span class="spin"></span>':''}Confirmar corrección</button>`}
 DLGHTML=`${hd}${body}<div class="row" style="justify-content:flex-end">${foot}</div>`;drawSheet();
 const nvI=$('#nv'),wy=$('#why');
 if(nvI){const upd=()=>{DLG.val=nvI.value;DLG.why=wy.value;const a=document.activeElement.id,p=document.activeElement.selectionStart;drawDlg();const e=$('#'+a);if(e){e.focus();e.setSelectionRange(p,p)}};nvI.oninput=upd;wy.oninput=upd;if(DLG.val===''&&DLG.why==='')nvI.focus()}
 const cx=$('#cx');if(cx)cx.onclick=()=>{DLG=null;drawDlg()};
 const nx=$('#nx');if(nx)nx.onclick=()=>{DLG.step=2;drawDlg()};
 const bk=$('#bk');if(bk)bk.onclick=()=>{DLG.step=1;drawDlg()};
 const cf=$('#cf');if(cf)cf.onclick=confirmCorr;

 const b0=$('#bk0');if(b0)b0.onclick=()=>{if(!DLG.busy){DLG=null;drawDlg()}}}
function confirmCorr(){DLG.busy=true;drawDlg();const {sid,k,val,why}=DLG,s=stu(sid);setTimeout(()=>{DLG=null;drawDlg();
 if(SRV==='late'){PLAZO='late';toast(`No se pudo corregir: el cuatrimestre terminó el ${END()}.`,'bad');render();return}
 if(SRV==='unpub'){s.sc[k][1]=0;toast('Esa nota ya no está publicada. Actualizamos la grilla.','bad');render();return}
 if(SRV==='same'){toast('La nota nueva es igual a la vigente. No se guardó nada.','bad');return}
 const prev=s.sc[k][0],n=parse(val);(AUD[sid+'|'+k]=AUD[sid+'|'+k]||[]).push({p:prev,n,r:why.trim(),by:'Dirección',at:'07/11/2026 11:20'});s.sc[k][0]=n;
 toast(`Nota corregida. ${s.n.split(', ')[1]} recibió un aviso y se recalculó su condición.`);render()},900)}
function studentView(){const rows=COLS.filter(c=>stu(5).sc[c[0]][1]).map(c=>{const k=c[0],v=stu(5).sc[k][0],h=hist(5,k).slice().slice(-1)[0];
  return `<tr><td data-l="Evaluación"><b>${c[1]}</b></td><td data-l="Fecha">${c[2]}</td><td class="num" data-l="Nota"><b style="font-family:Sora;font-size:16px">${f(v)}</b>${h?` <span class="muted">· antes ${f(h.p)}</span>`:''}</td><td data-l="Estado">${h?`<span class="tip wrap" tabindex="0" data-tip="Dirección corrigió esta nota el ${h.at.split(' ')[0]}. Antes: ${f(h.p)}. Motivo: ${esc(h.r)}">${tag('accent','Corregida')}</span><div class="muted" style="white-space:normal;margin-top:4px;min-width:180px">Motivo: ${esc(h.r)}</div>`:tag('success','Publicada')}</td></tr>`}).join('');
 const h=hist(5,'P1').slice()[0];
 return `<div class="col"><a class="back">← Mis cursos</a><h1>Notas · Análisis Matemático I</h1></div><div class="glass notif st" role="status"><span class="ic">🔔</span><div class="col" style="gap:4px"><div class="row sp"><b>Se corrigió tu nota de Parcial 1</b><span class="muted">22/09 · 15:40</span></div><div style="font-size:13px">Pasó de <b>6</b> a <b>7</b>. Motivo: ${esc(h.r)}</div><div class="muted">Tu condición se recalculó: sigue siendo ${tag('success','Regular')}</div></div></div><div class="glass card col"><div class="tw"><table class="rt"><thead><tr><th>Evaluación</th><th>Fecha</th><th class="num">Nota</th><th>Estado</th></tr></thead><tbody>${rows}</tbody></table></div><div class="muted">Las notas sin publicar todavía no aparecen acá.</div></div>`}
function render(){const v=$('#view'),d=NAVS[STATE];
 if(ROLE!==d[2]){NAV=d[0];ACTIVE=d[1];ROLE=d[2];USER=d[3];$$('.side').forEach(x=>x.outerHTML=buildSide(!x.classList.contains('dsk')));$$('.nav').forEach(n=>{const i=$('.ind',n),go=()=>moveInd(n,'a.on',i,false);requestAnimationFrame(go)})}
 if(STATE!=='director'){SHEETID=null;HIST=null;DLG=null}
 if(STATE==='alumno'){v.innerHTML=studentView();return}
 const GB=GST==='loading'?`<div class="glass card card-avisos">${sk(1,14)}${sk(5,44)}</div>`:GST==='empty'?`<div class="glass card card-avisos">${empty('👥','Todavía no hay alumnos inscriptos','Cuando se inscriba el primero vas a ver sus notas acá.')}</div>`:GST==='error'?`<div class="glass card card-avisos">${empty('⚠','No se pudieron cargar las notas','Revisá tu conexión e intentá de nuevo.','<button class="btn out" id="rt">Reintentar</button>')}</div>`:`<div class="glass card col st card-avisos">${banner()}${legend()}<div id="tbl">${gridHtml()}</div></div>`;
 v.innerHTML=head()+GB+`<aside class="sheet" id="sheet"></aside>`;
 seg($('#tabs'),[['e','Evaluación'],['a','Avisos'],['n','Notas']],'n',()=>{toast('Pestaña existente de la comisión');setTimeout(render,50)});
 $$('[data-open]').forEach(a=>a.onclick=()=>{if(STATE!=='director')return;SHEETID=+a.dataset.open;ANCH=a.dataset.k||null;HIST=null;drawSheet()});

 if(GST!=='data'){const r=$('#rt');if(r)r.onclick=()=>{GST='data';$('#gst').value='data';render()};return}
 const sc=$('#hsc'),m=$('#hsm'),u=()=>m.classList.toggle('on',sc.scrollWidth-sc.clientWidth-sc.scrollLeft>6);sc.onscroll=u;u();
 if(SHEETID)drawSheet()}
const boot=()=>{mountShell();seg($('#plSeg'),[['ok','Vigente'],['late','Vencido']],PLAZO,x=>{PLAZO=x;render()});$('#srv').onchange=e=>SRV=e.target.value;$('#gst').onchange=e=>{GST=e.target.value;render()};render()};
document.readyState==='loading'?document.addEventListener('DOMContentLoaded',boot):boot();

var ANCH=null;document.addEventListener('keydown',e=>{if(e.key!=='Escape')return;if(DLG&&!DLG.busy){DLG=null;drawDlg()}else if(SHEETID&&!DLG){SHEETID=null;HIST=null;drawSheet()}});

document.addEventListener('keydown',e=>{if(e.key!=='Tab')return;const sh=$('#sheet');if(!sh||!sh.classList.contains('open'))return;const els=$$('button:not([disabled]),a.back,input:not([readonly]),textarea,[tabindex="0"]',sh).filter(x=>x.offsetParent);if(!els.length)return;const a=els[0],z=els[els.length-1];if(!sh.contains(document.activeElement)){a.focus();e.preventDefault()}else if(e.shiftKey&&document.activeElement===a){z.focus();e.preventDefault()}else if(!e.shiftKey&&document.activeElement===z){a.focus();e.preventDefault()}});

</script>

```
