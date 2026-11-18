---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Docente · Comisión · Notas
rol: Docente
archivo original: Docente · Publicar notas.html
artifact: https://claude.ai/artifact/P1qMo8G1BZDKsiS2qGU8yj
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (6-nov-2026, Gabriel; v4 grilla por ítem, publicar y bloquear por columna, Corregir con motivo)
---
# Docente · Publicar notas

Resuelve NT-01 (paquete 28A-5 de la Épica 28): el docente carga notas que quedan "sin publicar", las publica con confirmación y el alumno recibe el aviso (evento `GRADE_POSTED`). Corregir una nota ya publicada exige motivo, se re-publica sola con aviso al alumno (decisión QA4) y queda auditada. Extiende [[Docente · Carga de notas]]. Selector solo-mockup: rol (Docente / Alumno / Director-Admin.) y estado (con pendientes, todo publicado, cargando, error).

## Decisiones de diseño
- Estados de nota: Sin publicar (warning), Publicada (success), Corregida (accent), Sin nota (neutral). Se evita la palabra "borrador" en pantalla.
- Carga por ítem de evaluación, en filas (no en `Table`, no inline en tabla); la grilla alumno x ítem es solo lectura y panorámica.
- Una sola acción gradient por vista: "Publicar notas (N)" en el banner. Guardar es `outline`. Se deshabilita con cambios sin guardar y el banner dice por qué.
- Confirmar publicación (Dialog): selección de ítems (por defecto todos; se marca el que se está cargando), conteo de notas y alumnos avisados, incompletos por ítem, detalle colapsado, "no se puede deshacer".
- Corregir: **ya no lo hace el docente** (decisión 2026-11-07: solo Dirección corrige una nota publicada, hasta el fin del cuatrimestre, con motivo y aviso). Ver [[Director · Corrección de nota]]. En este mockup el botón se quitó de la fila del docente; el docente ve las notas publicadas bloqueadas.
- Historial de correcciones: tabla al pie con filtro Excel por ítem (en mobile, botón "Filtrar por ítem" porque el encabezado pasa a cards).
- Alumno: banner "el docente todavía está cargando notas" sin conteo, notas pendientes ocultas, chip Corregida con nota anterior y motivo, avisos recibidos, tooltip que explica que la condición usa notas aún no publicadas.
- Director/Admin.: solo lectura con banner.
- FINAL de mesa se publica al cargarse (no aparece en esta pantalla).

## Componentes a usar
GlassCard, Tabs segmented, StatusPill (4 tonos), Button gradient/outline/ghost, Dialog (corregir y confirmar publicación), Textarea con contador, Skeleton, EmptyState, toast (sonner), Table (historial, card por fila <768px) con filtro Excel, Sidebar por rol, InfoTip/Tooltip.
Componentes nuevos a crear: fila de carga de nota (`GradeEntryRow`, evolución de la fila de `DocenteTomarAsistencia`) y grilla panorámica sticky (`TeacherGradeGrid` no existe hoy en `frontend/src`). Pendiente de decidir: buscador y filtro "solo sin nota" en la carga para comisiones grandes.

## Revisión ux-advisor
Primera pasada, incorporado: Dialog por celda descartado en favor de carga por ítem en filas; Dialog solo para corregir y confirmar; incompletos y "no se puede deshacer" en la confirmación; "Sin publicar" en vez de "borrador"; cards de resumen eliminadas (solo banner); historial como tabla al pie; historial de la nota dentro del diálogo de corrección; leyenda del FINAL de mesa; InfoTip de condición en el alumno; sticky en grilla y Textarea con contador.
Segunda pasada, incorporado: contador "sin guardar" en vivo, motivo visible de por qué "Publicar" está deshabilitado, publicar por ítem (checkboxes en la confirmación), contador del historial respeta filtro, valor publicado como texto (no input), sin tabs de un solo ítem para el alumno, aclaración sobre alumnos libres.
Pendiente / no aplicado: buscador y orden en la carga (comisiones de 40+ alumnos); en la grilla panorámica el FINAL solo se aclara por texto; "1 cambios" sin singularizar.

## Código fuente
```html
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Docente · Publicar notas</title>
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

.app{padding-bottom:84px}.mock{bottom:max(8px,env(safe-area-inset-bottom,0px))}
.col>*,.content>*,.glass{min-width:0;max-width:100%}
.btn.sm{height:30px;padding:0 10px;font-size:12px}
.banner{border-radius:12px;padding:12px 14px;display:flex;gap:12px;align-items:center;justify-content:space-between;flex-wrap:wrap;font-size:13px}
.banner.warn{background:var(--warning-bg);color:var(--warning-ink)}.banner.info{background:var(--accent-soft);color:var(--ink)}.banner.neu{background:var(--neutral-bg);color:var(--ink-soft)}.banner .bt{flex:1;min-width:200px;display:flex;flex-direction:column;gap:2px}.banner b{font-weight:700}
.rowc{display:flex;align-items:center;gap:12px;flex-wrap:wrap;padding:10px 14px;border:1px solid var(--border);border-radius:16px;background:var(--surface)}
.rowc .nm{flex:1;min-width:150px;display:flex;flex-direction:column;gap:3px}.rowc .nm a{font-weight:600;font-size:13px}
.rowc input{width:72px;height:40px;text-align:right}
.rowc.dim{opacity:.6}
.gr th.stk,.gr td.stk{position:sticky;left:0;z-index:3;background:var(--dialog-bg);min-width:130px;box-shadow:6px 0 8px -6px oklch(30% 0.05 260 / .25)}
.gr th{background:var(--dialog-bg)}.gr{width:max-content;min-width:100%;border-collapse:separate;border-spacing:0}.gr td,.gr th{padding:8px 10px;white-space:nowrap}
.gr td.num{text-align:right}.cellv{display:inline-flex;flex-direction:column;align-items:flex-end;gap:3px}
.dot{width:8px;height:8px;border-radius:50%;display:inline-block}.d-w{background:var(--warning)}.d-s{background:var(--success)}.d-a{background:var(--accent)}
.hint{font-size:11px;color:var(--ink-faint)}
details summary{cursor:pointer;color:var(--accent);font-weight:600;font-size:12.5px}
.notif{display:flex;gap:12px;align-items:flex-start;padding:12px 14px;border:1px solid var(--border);border-radius:14px;background:var(--surface)}
.notif i{width:34px;height:34px;border-radius:10px;background:var(--accent-soft);display:grid;place-items:center;font-style:normal;flex-shrink:0}
.dlg{max-height:calc(100vh - 32px);overflow:auto;max-width:480px}.dlg textarea{min-height:76px;resize:vertical}
.cnt{font-size:11px;color:var(--ink-faint);text-align:right}
.hl{display:flex;flex-direction:column;gap:6px}.hl div{border-left:3px solid var(--accent);padding:2px 0 2px 10px;font-size:12px;color:var(--ink-soft)}
.unsaved{color:var(--warning-ink);font-weight:600;font-size:12.5px;display:inline-flex;gap:6px;align-items:center}
@media(max-width:767px){.gr td.stk,.gr th.stk{min-width:104px;max-width:104px;white-space:normal}.banner .btn{width:100%;justify-content:center}.rowc input{width:64px}.mock .lbl{display:none}}
.rt td[data-l]{white-space:normal}

.mf{display:none}@media(max-width:767px){.mf{display:inline-flex}}
</style>
<script>
const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const tag=(t,x)=>`<span class="tag t-${t}">${x}</span>`;
const f=v=>v==null?'':String(v).replace('.',',');
const parse=v=>{const x=parseFloat(String(v).replace(',','.'));return isNaN(x)?null:x};
const valid=x=>x!=null&&x>=1&&x<=10&&Math.round(x*100)===x*100;
function toast(m,k='ok'){const t=document.createElement('div');t.className='toast '+k;t.textContent=m;$('#toasts').append(t);setTimeout(()=>t.remove(),4200)}
const NAVS={Docente:[['Inicio','Mis comisiones','Tomar asistencia'],'Mis comisiones','Laura Méndez'],Alumno:[['Inicio','Mi carrera','Mis cursos','Notas','Asistencia','Mesas de examen'],'Mis cursos','Valentina Suárez'],Director:[['Inicio','Aprobaciones','Gestión académica','Esquemas de evaluación','Dashboard financiero'],'Gestión académica','Marcos Ledesma']};
const ROLES=[['Docente','Docente'],['Alumno','Alumno'],['Director','Director/Admin.']];
const STATES=[['data','Con pendientes'],['clean','Todo publicado'],['loading','Cargando'],['error','Error']];
const COND={regular:['success','Regular'],cursando:['accent','Cursando'],aprobado:['success','Aprobado'],libre:['danger','Libre']};
const ITEMS=[['E1','Parcial 1','15/09'],['E2','Parcial 2','27/10'],['T1','TP 1','08/09'],['T2','TP 2','20/10']];
const g=(v,p=true)=>v==null?null:{v,p};
function seed(){return [
 {id:1,n:'Acosta, Joaquín',c:'libre',s:{E1:g(3),E2:null,T1:g(5.5),T2:null}},
 {id:2,n:'Benítez, Lucía',c:'regular',s:{E1:g(8),E2:g(8,false),T1:g(9),T2:g(8.5,false)}},
 {id:3,n:'Fernández, Mateo',c:'cursando',s:{E1:g(6),E2:g(5.5,false),T1:g(7),T2:null}},
 {id:4,n:'Giménez, Tomás',c:'cursando',s:{E1:g(4),E2:null,T1:g(6),T2:null}},
 {id:5,n:'Ibarra, Nicolás',c:'cursando',s:{E1:g(2),E2:g(3.5,false),T1:g(4),T2:null}},
 {id:6,n:'Peralta, Martina',c:'aprobado',s:{E1:g(9),E2:g(9.5,false),T1:g(10),T2:g(9,false)}},
 {id:7,n:'Rossi, Camila',c:'regular',s:{E1:g(6.5),E2:g(7,false),T1:g(8),T2:g(7.5,false)}},
 {id:8,n:'Suárez, Valentina',c:'regular',s:{E1:g(9),E2:g(8,false),T1:g(9),T2:null}}]}
let HIST=[['02/10 10:42',2,'E1',7,8,'Error de suma en el ejercicio 3','Laura Méndez'],['28/09 16:05',7,'T1',7.5,8,'Se reconoció la entrega con prórroga','Laura Méndez'],['21/09 09:18',8,'E1',8,9,'Falta de puntaje en el ejercicio 5','Laura Méndez']];
let ROLE='Docente',STATE='data',D=seed(),CUR='E2',ED={},filt=null,popOn=false;
const nameOf=id=>D.find(s=>s.id===id).n;const itemN=k=>ITEMS.find(i=>i[0]===k)[1];
const pending=()=>D.reduce((a,s)=>a+Object.values(s.s).filter(x=>x&&!x.p).length,0);
const corrected=(id,k)=>HIST.some(h=>h[1]===id&&h[2]===k);
const edN=()=>Object.keys(ED).length;
function buildSide(dr){const [nav,act,user]=NAVS[ROLE];return `<aside class="side glass ${dr?'':'dsk'}"><div><div class="brand"><i></i>Instituto</div><div class="who">${ROLE}<b>${user}</b></div></div><nav class="nav"><span class="ind"></span>${nav.map(n=>`<a class="${n===act?'on':''}">${n}</a>`).join('')}</nav><button class="logout">Cerrar sesión</button></aside>`}
function moveInd(box,sel,ind,h){const on=$(sel,box);if(!on)return;ind.style.width=on.offsetWidth+'px';if(h){ind.style.transform=`translateX(${on.offsetLeft}px)`}else{ind.style.height=on.offsetHeight+'px';ind.style.transform=`translateY(${on.offsetTop}px)`}}
function seg(el,items,cur,cb){el.classList.add('seg');el.innerHTML='<span class="pill"></span>'+items.map(([v,l])=>`<button data-v="${v}" class="${v===cur?'on':''}">${l}</button>`).join('');const p=$('.pill',el),go=()=>moveInd(el,'button.on',p,true);requestAnimationFrame(go);$$('button',el).forEach(b=>b.onclick=()=>{$$('button',el).forEach(x=>x.classList.toggle('on',x===b));go();cb(b.dataset.v)})}
function shell(){document.body.innerHTML=`<div class="app"><div id="sidehost">${buildSide()}</div><div class="main"><div class="glass apptop"><button class="iconbtn burger" id="bg" aria-label="Menú">☰</button><div class="brand"><i></i>Instituto</div></div><main class="content" id="view"></main></div></div><div class="glass mock"><span class="lbl">Solo mockup · Rol</span><div id="rlSeg"></div><span class="lbl">Estado</span><div id="stSeg"></div><button class="iconbtn" id="th" aria-label="Cambiar tema" style="width:28px;height:28px">◐</button></div><div class="scrim" id="scrim"></div><div class="drawer" id="drw">${buildSide(true)}</div><div class="ov" id="ov"></div><div id="toasts"></div>`;
 $$('.nav').forEach(n=>{const i=$('.ind',n),go=()=>moveInd(n,'a.on',i,false);requestAnimationFrame(go);window.addEventListener('resize',go)});
 $('#th').onclick=()=>{const r=document.documentElement,d=r.dataset.theme==='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);r.dataset.theme=d?'light':'dark'};
 const o=()=>{$('#drw').classList.toggle('open');$('#scrim').classList.toggle('open')};$('#bg').onclick=o;$('#scrim').onclick=o;
 seg($('#rlSeg'),ROLES,ROLE,v=>{ROLE=v;$('#sidehost').innerHTML=buildSide();$('#drw').innerHTML=buildSide(true);$$('.nav').forEach(n=>{const i=$('.ind',n);requestAnimationFrame(()=>moveInd(n,'a.on',i,false))});render()});
 seg($('#stSeg'),STATES,STATE,v=>{STATE=v;D=seed();ED={};if(v==='clean')D.forEach(s=>Object.values(s.s).forEach(x=>x&&(x.p=true)));render()})}
function head(sub){return `<div class="col"><a class="back">← ${ROLE==='Alumno'?'Mis cursos':ROLE==='Director'?'Gestión académica':'Mis comisiones'}</a><div class="row"><h1>Análisis Matemático I · Comisión A</h1>${tag('success','Cursada abierta')}${tag('neutral','Cuatrimestral')}</div><div id="tabs"></div></div>`}
function dlg(h){const o=$('#ov');o.innerHTML=`<div class="dlg" role="dialog" aria-modal="true">${h}</div>`;o.classList.add('open');o.onclick=e=>{if(e.target===o)closeDlg()}}
function closeDlg(){$('#ov').classList.remove('open')}
const cellTag=(x,id,k)=>!x?tag('neutral','Sin nota'):x.p?(corrected(id,k)?tag('accent','Corregida'):tag('success','Publicada')):tag('warning','Sin publicar');
const PBS='Los alumnos todavía no las ven. Al publicarlas reciben un aviso.';
function banner(){const n=pending();
 if(ROLE==='Docente'){if(!n)return `<div class="banner neu"><div class="bt"><b>Todas las notas están publicadas</b><span>Si corregís una nota publicada, se vuelve a publicar sola y el alumno recibe un aviso.</span></div></div>`;
  return `<div class="banner warn"><div class="bt"><b>Tenés ${n} notas sin publicar</b><span id="pbs">${edN()?`Guardá los ${edN()} cambios para poder publicar.`:PBS}</span></div><button class="btn grad" id="pub" ${edN()?'disabled':''}>Publicar notas (${n})</button></div>`}
 return `<div class="banner neu"><div class="bt"><b>Solo lectura</b><span>Las notas las carga y las publica el docente de la comisión. Acá ves lo que cargó y las correcciones.</span></div>${n?tag('warning',n+' sin publicar'):tag('success','Todo publicado')}</div>`}
function loader(){const k=CUR,pend=D.filter(s=>s.s[k]&&!s.s[k].p).length;
 const rows=D.map(s=>{const x=s.s[k],ed=s.id in ED?ED[s.id]:null,has=ed!=null,pub=x&&x.p,v=has?ed:f(x&&x.v),inv=has&&ed!==''&&!valid(parse(ed));
  const act='';
  return `<div class="rowc"><div class="nm"><a>${esc(s.n)}</a><span>${tag(...COND[s.c])}</span></div>${cellTag(x,s.id,k)}<input type="text" inputmode="decimal" id="in${s.id}" aria-label="${itemN(k)} de ${esc(s.n)}" data-s="${s.id}" value="${v}" ${pub?'readonly tabindex="-1"':''} style="${pub?'background:none;border-color:transparent;font-weight:700;':''}${inv?'border-color:var(--danger);':has?'border-color:var(--accent);':''}">${act||'<span style="width:74px"></span>'}</div>`}).join('');
 return `<div class="glass card col"><div class="row sp"><h2>Cargar notas por ítem</h2><div id="itSeg"></div></div><div class="note">${itemN(k)} · ${ITEMS.find(i=>i[0]===k)[2]}. ${pend?`${pend} notas cargadas sin publicar.`:'Todas las notas cargadas están publicadas.'} Una nota publicada solo se cambia con "Corregir" y un motivo.</div><div class="col" style="gap:8px">${rows}</div><div class="row sp"><span id="ust" class="${edN()?'unsaved':'muted'}">${edN()?`<i class="dot d-w"></i>${edN()} cambios sin guardar`:'Todo guardado'}</span><button class="btn out" id="save" ${edN()&&!badEd()?'':'disabled'}>Guardar ${edN()||''} ${edN()===1?'nota':'notas'}</button></div></div>`}
const badEd=()=>Object.values(ED).some(v=>v!==''&&!valid(parse(v)));
function grid(){const th=ITEMS.map(i=>`<th class="num">${i[1]}<div class="hint" style="text-transform:none;letter-spacing:0">${i[2]}</div></th>`).join('');
 const body=D.map(s=>`<tr><td class="stk"><b style="font-size:13px">${esc(s.n)}</b><div>${tag(...COND[s.c])}</div></td>${ITEMS.map(i=>{const x=s.s[i[0]];return `<td class="num"><span class="cellv"><b>${x?f(x.v):'—'}</b>${x?(x.p?(corrected(s.id,i[0])?'<span class="hint"><i class="dot d-a"></i> corregida</span>':'<span class="hint"><i class="dot d-s"></i> publicada</span>'):'<span class="hint"><i class="dot d-w"></i> sin publicar</span>'):''}</span></td>`}).join('')}</tr>`).join('');
 return `<div class="glass card col"><div class="row sp"><h2>Vista general</h2><span class="muted">El FINAL de mesa se publica al cargarse y no pasa por acá.</span></div><div style="overflow-x:auto;border-radius:10px"><table class="gr"><thead><tr><th class="stk">Alumno</th>${th}</tr></thead><tbody>${body}</tbody></table></div></div>`}
function histRows(){return HIST.filter(h=>!filt||filt.includes(h[2]))}
function hist(){const r=histRows();
 const body=r.length?r.map(h=>`<tr><td data-l="Fecha">${h[0]}</td><td data-l="Alumno"><b>${esc(nameOf(h[1]))}</b></td><td data-l="Ítem">${itemN(h[2])}</td><td class="num" data-l="Cambio">${f(h[3])} → <b>${f(h[4])}</b></td><td data-l="Motivo" style="white-space:normal;min-width:180px">${esc(h[5])}</td><td data-l="Docente">${h[6]}</td></tr>`).join(''):`<tr><td colspan="6"><div class="empty"><div class="hd">Sin correcciones</div><div class="muted">Cuando se corrija una nota publicada, el cambio queda registrado acá.</div></div></td></tr>`;
 return `<div class="glass card col"><div class="row sp"><h2>Historial de correcciones</h2><span class="muted">${r.length} ${r.length===1?'corrección':'correcciones'}${filt?' (filtradas)':''} · cada una avisó al alumno</span><button class="btn out sm mf" data-pb="it2" id="fIt2">Filtrar por ítem ▾</button></div><div style="overflow-x:auto;position:relative"><table class="rt"><thead><tr><th>Fecha</th><th>Alumno</th><th><button class="thb" data-pb="it" id="fIt">Ítem ▾</button></th><th class="num">Cambio</th><th>Motivo</th><th>Docente</th></tr></thead><tbody>${body}</tbody></table></div></div>`}
function openFilter(btn){const had=$('#pophost');if(had){had.remove();return}const r=btn.getBoundingClientRect(),d=document.createElement('div');d.className='pop';d.id='pophost';d.style.cssText=`position:fixed;top:${r.bottom+4}px;left:${Math.max(8,Math.min(r.left,innerWidth-210))}px`;d.innerHTML=ITEMS.map(i=>`<label style="min-height:36px"><input type="checkbox" value="${i[0]}" ${!filt||filt.includes(i[0])?'checked':''}> ${i[1]}</label>`).join('');document.body.append(d);d.onchange=()=>{const v=$$('input',d).filter(x=>x.checked).map(x=>x.value);filt=v.length===ITEMS.length?null:v;paintHist()}}
function paintHist(){const h=$('#hist');if(h){h.innerHTML=hist();wireHist()}}
function wireHist(){['#fIt','#fIt2'].forEach(q=>{const b=$(q);if(b)b.onclick=e=>{e.stopPropagation();openFilter(b)}})}
document.addEventListener('click',e=>{const p=$('#pophost');if(p&&!e.target.closest('#pophost')&&!e.target.closest('#fIt')&&!e.target.closest('#fIt2'))p.remove()});
function teacherOrRead(){const ro=ROLE!=='Docente';
 return banner()+(ro?'':loader())+grid()+`<div id="hist">${hist()}</div>`}
function studentView(){const me=D.find(s=>s.id===8);
 const hidden=ITEMS.filter(i=>me.s[i[0]]&&!me.s[i[0]].p).map(i=>i[1]);
 const rows=ITEMS.map(i=>{const x=me.s[i[0]];const h=HIST.find(z=>z[1]===8&&z[2]===i[0]);
  const val=x&&x.p?`<b>${f(x.v)}</b>`:`<span class="muted">${x?'Pendiente de publicación':'Sin nota'}</span>`;
  const st=x&&x.p?(h?tag('accent','Corregida'):tag('success','Publicada')):tag('neutral',x?'Pendiente':'Sin nota');
  return `<tr><td data-l="Ítem"><b>${i[1]}</b><div class="hint">${i[2]}</div></td><td class="num" data-l="Nota">${val}</td><td data-l="Estado">${st}</td><td data-l="Detalle" style="white-space:normal">${x&&x.p&&h?`Antes ${f(h[3])}. Motivo: ${esc(h[5])}`:'—'}</td></tr>`}).join('');
 const notifs=`<div class="notif"><i>🔔</i><div><b style="font-size:13px">Se publicaron tus notas en Análisis Matemático I</b><div class="muted">Parcial 1 y TP 1 · 02/10 10:40</div></div></div><div class="notif"><i>🔔</i><div><b style="font-size:13px">Se corrigió tu nota de Parcial 1 en Análisis Matemático I</b><div class="muted">Pasó de 8 a 9. Motivo: falta de puntaje en el ejercicio 5 · 21/09</div></div></div>`;
 return (hidden.length?`<div class="banner info"><div class="bt"><b>El docente todavía está cargando notas</b><span>Vas a recibir un aviso cuando publique ${hidden.join(' y ')}.</span></div></div>`:`<div class="banner neu"><div class="bt"><b>Tus notas están al día</b><span>Cuando el docente publique o corrija una nota, te llega un aviso.</span></div></div>`)+
 `<div class="glass card col"><div class="row sp"><h2>Mis notas</h2><span class="tag t-success tip" tabindex="0" data-tip="La condición se calcula con todas las notas cargadas, aunque todavía no estén publicadas">Condición: Regular ⓘ</span></div><div style="overflow-x:auto"><table class="rt"><thead><tr><th>Ítem</th><th class="num">Nota</th><th>Estado</th><th>Detalle</th></tr></thead><tbody>${rows}</tbody></table></div></div><div class="glass card col"><h2>Avisos que recibís</h2>${notifs}</div>`}
function openCorr(id){const s=D.find(x=>x.id===id),k=CUR,x=s.s[k],hs=HIST.filter(h=>h[1]===id&&h[2]===k);
 dlg(`<div class="row sp"><div><h2>Corregir nota publicada</h2><div class="muted">${esc(s.n)} · ${itemN(k)}</div></div><button class="iconbtn" id="x" aria-label="Cerrar">✕</button></div><div class="fld"><label for="nn">Nota actual: ${f(x.v)}. Nota nueva</label><input type="text" inputmode="decimal" id="nn" value="${f(x.v)}"><span class="err" id="e1"></span></div><div class="fld"><label for="rs">Motivo de la corrección</label><textarea id="rs" maxlength="255" placeholder="Ej.: error de suma en el ejercicio 3"></textarea><div class="cnt"><span id="c">0</span>/255</div><span class="err" id="e2"></span></div><div class="banner info" style="font-size:12.5px"><div class="bt">La nota se publica sola con el cambio y ${esc(s.n.split(', ')[1])} recibe el aviso "Se corrigió tu nota de ${itemN(k)}". La corrección queda en el historial.</div></div>${hs.length?`<details><summary>Correcciones anteriores de esta nota (${hs.length})</summary><div class="hl" style="margin-top:6px">${hs.map(h=>`<div>${h[0]} · ${f(h[3])} → ${f(h[4])} · ${esc(h[5])}</div>`).join('')}</div></details>`:''}<div class="row" style="justify-content:flex-end"><button class="btn ghost" id="no">Cancelar</button><button class="btn grad" id="ok">Corregir y avisar</button></div>`);
 $('#x').onclick=$('#no').onclick=closeDlg;$('#rs').oninput=e=>$('#c').textContent=e.target.value.length;
 $('#ok').onclick=()=>{const n=parse($('#nn').value),r=$('#rs').value.trim();$('#e1').textContent=valid(n)?(n===x.v?'La nota nueva es igual a la actual.':''):'Ingresá una nota entre 1 y 10.';$('#e2').textContent=r?'':'El motivo es obligatorio para corregir una nota publicada.';if(!valid(n)||n===x.v||!r)return;
  HIST.unshift(['05/11 '+new Date().toTimeString().slice(0,5),id,k,x.v,n,r,'Laura Méndez']);x.v=n;closeDlg();render();toast(`Nota corregida y publicada. ${s.n.split(', ')[1]} fue avisado/a.`)}}
let SEL=null;
function openPub(){const all=ITEMS.filter(i=>D.some(s=>s.s[i[0]]&&!s.s[i[0]].p));if(!SEL)SEL=all.map(i=>i[0]);SEL=SEL.filter(x=>all.some(i=>i[0]===x));
 const k=all.filter(i=>SEL.includes(i[0])).map(i=>[i,D.filter(s=>s.s[i[0]]&&!s.s[i[0]].p)]);const studs=new Set(),miss={};let total=0;
 k.forEach(([i,c])=>{c.forEach(s=>studs.add(s.id));total+=c.length;miss[i[0]]=D.filter(s=>!s.s[i[0]]&&s.c!=='libre').length});
 dlg(`<div class="row sp"><h2>Publicar notas</h2><button class="iconbtn" id="x" aria-label="Cerrar">✕</button></div><div class="fld"><label>Ítems a publicar</label>${all.map(i=>`<label style="display:flex;gap:8px;align-items:center;font-weight:500;min-height:32px"><input type="checkbox" data-it="${i[0]}" ${SEL.includes(i[0])?'checked':''}> ${i[1]} <span class="muted">${D.filter(s=>s.s[i[0]]&&!s.s[i[0]].p).length} notas${i[0]===CUR?' · el ítem que estás cargando':''}</span></label>`).join('')}</div><div class="statg" style="grid-template-columns:1fr 1fr"><div class="glass stat"><div class="l">Notas</div><div class="v">${total}</div></div><div class="glass stat"><div class="l">Alumnos avisados</div><div class="v">${studs.size}</div></div></div>${k.map(([i])=>miss[i[0]]?`<div class="banner warn" style="font-size:12.5px"><div class="bt"><b>${i[1]}: ${miss[i[0]]} alumnos sin nota</b><span>No se publica nada para ellos (no cuenta a quienes quedaron libres). Podés cargarla después.</span></div></div>`:'').join('')}<details><summary>Ver detalle por alumno</summary><div class="hl" style="margin-top:6px">${[...studs].map(id=>`<div>${esc(nameOf(id))}: ${k.filter(([i,c])=>c.some(s=>s.id===id)).map(([i])=>i[1]).join(', ')}</div>`).join('')}</div></details><div class="note">Cada alumno recibe un aviso: "Se publicaron tus notas en Análisis Matemático I". Publicar no se puede deshacer; después solo podés corregir una nota con un motivo.</div><div class="row" style="justify-content:flex-end"><button class="btn ghost" id="no">Cancelar</button><button class="btn grad" id="ok" ${total?'':'disabled'}>Publicar ${total} notas</button></div>`);
 $('#x').onclick=$('#no').onclick=()=>{SEL=null;closeDlg()};$$('[data-it]').forEach(c=>c.onchange=()=>{SEL=$$('[data-it]').filter(x=>x.checked).map(x=>x.dataset.it);openPub()});
 $('#ok').onclick=()=>{const b=$('#ok');b.innerHTML='<span class="spin"></span> Publicando';b.disabled=true;setTimeout(()=>{k.forEach(([i,c])=>c.forEach(s=>s.s[i[0]].p=true));SEL=null;closeDlg();render();toast(`${total} notas publicadas. Se avisó a ${studs.size} alumnos.`)},700)}}
function wire(){const p=$('#pub');if(p)p.onclick=openPub;
 const it=$('#itSeg');if(it)seg(it,ITEMS.map(i=>[i[0],i[1]]),CUR,v=>{CUR=v;ED={};render()});
 $$('[data-s]').forEach(i=>i.oninput=()=>{const s=D.find(x=>x.id==i.dataset.s),x=s.s[CUR],v=i.value;if(v.trim()===f(x&&x.v)||(v.trim()===''&&!x))delete ED[s.id];else ED[s.id]=v;const b=$('#save');const bar=$('#bar2');
   i.style.borderColor=v&&!valid(parse(v))?'var(--danger)':s.id in ED?'var(--accent)':'';const n=edN();$('#save').disabled=!n||badEd();$('#save').textContent=`Guardar ${n||''} ${n===1?'nota':'notas'}`.replace('  ',' ');const u=$('#ust');u.className=n?'unsaved':'muted';u.innerHTML=n?`<i class="dot d-w"></i>${n} cambios sin guardar`:'Todo guardado';const ph=$('#pbs');if(ph)ph.textContent=n?`Guardá los ${n} cambios para poder publicar.`:PBS;
   const pb=$('#pub');if(pb){pb.disabled=!!n}});
 $$('[data-corr]').forEach(b=>b.onclick=()=>openCorr(+b.dataset.corr));
 const sv=$('#save');if(sv)sv.onclick=()=>{Object.entries(ED).forEach(([id,v])=>{const s=D.find(x=>x.id==id);s.s[CUR]=v.trim()===''?null:g(parse(v),false)});const n=edN();ED={};render();toast(`${n} ${n===1?'nota guardada':'notas guardadas'} sin publicar. El alumno todavía no las ve.`)};
 wireHist()}
function render(){const v=$('#view');v.innerHTML=head()+'<div id="body" class="col st"></div>';
 const tb=ROLE==='Alumno'?[['n','Notas']]:[['e','Evaluación'],['a','Avisos'],['n','Notas']];
 if(ROLE==='Alumno')$('#tabs').remove();else seg($('#tabs'),tb,'n',()=>toast('Pestaña existente de la comisión'));
 const b=$('#body');
 if(STATE==='loading'){b.innerHTML='<div class="glass card">'+Array.from({length:6},()=>'<div class="sk" style="height:44px;margin:10px 0"></div>').join('')+'</div>';return}
 if(STATE==='error'){b.innerHTML=`<div class="glass card"><div class="empty"><span style="font-size:26px">⚠️</span><div class="hd">No se pudieron cargar las notas</div><div class="muted">Revisá tu conexión e intentá de nuevo.</div><button class="btn out" id="rt">Reintentar</button></div></div>`;$('#rt').onclick=()=>{STATE='data';$$('#stSeg button').forEach(x=>x.classList.toggle('on',x.dataset.v==='data'));moveInd($('#stSeg'),'button.on',$('#stSeg .pill'),true);render()};return}
 b.innerHTML=ROLE==='Alumno'?studentView():teacherOrRead();wire()}
const boot=()=>{shell();render()};document.readyState==='loading'?document.addEventListener('DOMContentLoaded',boot):boot();

</script>

```


## Nota de implementación (6-nov)
Aprobado tal como está en v4. Pendientes de ux-advisor NO incorporados al mockup y a considerar en la implementación: estado de celda "Ausente / No rindió" al publicar con vacíos, celda bloqueada entera como botón de corrección (✎ solo en hover/foco), aviso al salir con cambios sin guardar, estados de carga/vacío/error, motivo del botón Publicar deshabilitado.
