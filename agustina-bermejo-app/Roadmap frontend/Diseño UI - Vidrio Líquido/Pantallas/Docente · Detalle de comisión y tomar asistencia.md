---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Docente · Detalle de comisión y Tomar asistencia
rol: Docente
archivo original: Docente_ComisionYAsistencia.html
artifact: https://claude.ai/artifact/EKL9EK8VezZSPTUbSnPjZR
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (6-nov-2026, Gabriel)
---

# Docente · Detalle de comisión y tomar asistencia

Resuelve 28A-2 (DC-05 pestaña Alumnos, DC-06 riesgo gradual) y 28A-4 (DC-08 justificar con comprobante, ventana de 5 días hábiles, excepción del preceptor con motivo) de [[28-A D-L2 académico]]. Decisión QA1: la justificación la decide el preceptor a cargo de la carrera o curso. Estados: con datos, cargando, vacío, error, comprobante subido, plazo vencido.

## Decisiones de diseño
- Pestaña **Alumnos** en el detalle de comisión: 3 StatCard (Inscriptos, En riesgo, Faltas acumuladas) y tabla de solo lectura. No lleva CTA gradient.
- Riesgo gradual: texto único "X de Y faltas permitidas" por fila y StatusPill solo cuando sale de "sin riesgo" (Queda 1 falta / Al límite / Superó el máximo). Nunca solo color.
- Justificar: menú ⋯ por fila de clase guardada ("Justificar con comprobante", "Ver comprobante", "Pedir modificación"). Dialog con motivo (500), comprobante PDF/JPG hasta 5 MB y plazo visible.
- Estados de la falta: Justificación pendiente (sigue contando como falta, nombra al preceptor), rechazada (con motivo, se puede volver a presentar dentro del plazo), aprobada, plazo vencido (opción deshabilitada con tooltip).
- Preceptor: recuadro de referencia con el único agregado "Motivo de la excepción" (obligatorio fuera de plazo). "Pedir modificación" (#537) no se toca.

## Componentes a usar
GlassCard, StatCard, Table (TanStack), StatusPill, Tabs segmented, Select, Input, Textarea, Dialog, Button gradient/outline, EmptyState, Skeleton, Tooltip (ui/tooltip.jsx), DropdownMenu, sonner (toast), PageContainer.
Componente nuevo / a promover: dropzone de comprobante (existe `ReceiptDropzone` en components/billing: promover a components/ por uso en 2 dominios); `riskLabel/riskLevel` en `attendanceRisk.js` (de la spec).

## Revisión ux-advisor
Primera pasada (antes):
- Aplicado: Dialog y no sheet; menú de acciones por fila; texto único de riesgo + pill solo fuera de ok; estado rechazada; quitar "Notas pendientes" (fuera de alcance, queda "Faltas acumuladas"); un solo gradient (sin CTA gradient en Alumnos); preceptor como recuadro anotado y no pantalla del selector.
- Descartado: opción B (no crear pestaña Alumnos y enriquecer Reporte). La spec 28A-2 exige DC-05. Queda como pregunta abierta el solapamiento Alumnos vs. Reporte de asistencia.
Segunda pasada (después):
- Aplicado: "En riesgo" coherente con la tabla; aria-pressed en chips; menú + pill agrupados en 390px; "—" en lugar de "Sin riesgo"; "Ver comprobante" en pendiente/aprobada; Escape y clic fuera cierran el diálogo; "Sin faltas"; "Justificación rechazada"; recuadro del preceptor solo en clase con plazo vencido; texto del toast.
- Pendiente (no aplicado): foco inicial y trampa de foco del diálogo, navegación con flechas del menú (se resuelven con los primitivos de shadcn al implementar); re-render por tecla en el mockup (solo afecta al mockup); sacar "Exportar" de las pestañas; confirmación al guardar con alumnos sin marcar; aclarar que el riesgo en clases pasadas es el acumulado actual; token `--danger-ink` para contraste del texto rojo (los tokens no se tocan); tooltips por `title` en vez de `.tip`.

## Hallazgo sobre la spec 28A-2
`riskLabel` usa `permitted = absenceCount + remainingAbsences`; con faltas por encima del máximo `remaining = 0` y daría "4 de 4". El mockup muestra "4 de 3 faltas permitidas". La spec debería exponer `permittedAbsences` desde el backend.

## Código fuente
```html
<title>Docente · Comisión y asistencia</title>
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
<style>
.rowa{display:grid;grid-template-columns:minmax(0,1fr) auto auto;gap:12px;align-items:center;padding:12px 14px;border-radius:14px;background:var(--neutral-bg)}
.rowa.s-ok{background:color-mix(in oklch,var(--success-bg) 70%,transparent)}.rowa.s-late{background:var(--warning-bg)}.rowa.s-abs{background:var(--danger-bg)}.rowa.s-jus{background:var(--accent-soft)}
.rowa .nm{font-family:'Sora';font-weight:600;font-size:14px}
.rl{font-size:12px;font-weight:600;margin-top:3px;display:flex;flex-wrap:wrap;gap:6px;align-items:center;color:var(--ink-faint)}
.rl.warning{color:var(--warning-ink)}.rl.danger{color:var(--danger)}
.chips{display:flex;gap:6px;flex-wrap:wrap}
.chip{border:0;border-radius:99px;padding:5px 12px;font-size:11.5px;font-weight:700;background:var(--neutral-bg);color:var(--ink-faint);cursor:pointer;min-height:30px}
.chip:hover{background:var(--border)}.chip.on.p{background:var(--success);color:#fff}.chip.on.l{background:var(--warning);color:#fff}.chip.on.a{background:var(--danger);color:#fff}
.menuw{position:relative}.menu{position:absolute;right:0;top:calc(100% + 4px);z-index:40;background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:6px;min-width:230px;box-shadow:0 20px 40px -12px oklch(30% 0.08 260 / .4)}
.menu button{display:flex;width:100%;align-items:center;gap:8px;text-align:left;border:0;background:none;padding:9px 10px;border-radius:8px;cursor:pointer;font-size:13px;min-height:38px}.menu button:hover{background:var(--accent-soft)}.menu button[disabled]{opacity:.5;cursor:not-allowed}.menu button[disabled]:hover{background:none}
.drop{border:1.5px dashed var(--border);border-radius:14px;padding:18px;text-align:center;background:var(--surface);cursor:pointer;display:flex;flex-direction:column;gap:4px;align-items:center}.drop:hover,.drop.over{border-color:var(--accent);background:var(--accent-soft)}
.file{display:flex;align-items:center;gap:10px;border:1px solid var(--border);border-radius:12px;padding:10px 12px;background:var(--surface)}.file b{font-size:13px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;display:block}
.dlg{max-width:480px}.dlg textarea{min-height:84px;resize:vertical}
.ref{border:1.5px dashed var(--border);border-radius:16px;padding:16px;display:flex;flex-direction:column;gap:10px}
.rbar{display:flex;align-items:center;gap:8px}.rbar .bar{width:70px}
@media(max-width:767px){.rowa{grid-template-columns:minmax(0,1fr) auto}.rowa .chips{grid-column:1/-1}.btn{min-height:40px}.chip{min-height:38px;padding:6px 14px}.ov{align-items:flex-end;padding:0}.dlg{border-radius:18px 18px 0 0;max-height:92vh;overflow:auto}}
</style>
<script>
let STATE="data";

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
const SCREENS=[['detail','Detalle · Alumnos'],['take','Tomar asistencia']],STATES=[['data','Con datos'],['loading','Cargando'],['empty','Vacío'],['error','Error'],['uploaded','Comprobante subido'],['expired','Plazo vencido']];
const NAV=['Inicio','Mis comisiones','Tomar asistencia'],ROLE='Docente',USER='Laura Méndez';
const EXTRA_CTRL='<span class="lbl">Pantalla</span><div id="scrSeg"></div>';
let ACTIVE='Mis comisiones',SCREEN='detail',TAB='alumnos',DATE='hoy',TT='asistencia',Q='';
const PRE='Marcela Ibáñez',PREF='Marcela Ibáñez, preceptora de la Tecnicatura en Programación',PERM=3,HELD=12;
const R=[[1,'Valentina Suárez','42.118.334',0],[2,'Mateo Giménez','41.902.771',1],[3,'Camila Rojas','43.250.019',2],[4,'Tomás Aguirre','42.667.540',3],[5,'Lucía Fernández','40.885.226',4],[6,'Joaquín Benítez','43.011.982',1],[7,'Martina Paz','42.334.105',2],[8,'Nicolás Ledesma','41.570.668',0]].map(([id,n,dni,abs])=>({id,n,dni,abs}));
const DATES={hoy:'Jue 5/11 · hoy',d3:'Mar 3/11 · guardada',d20:'Mar 20/10 · guardada'};
const SAVED={
 d3:{1:{st:'P'},2:{st:'A'},3:{st:'JP',by:'vos',file:'certificado_medico.pdf'},4:{st:'L'},5:{st:'A',rej:'el certificado no tiene fecha'},6:{st:'J'},7:{st:'P'},8:{st:'P'}},
 d20:{1:{st:'P'},2:{st:'A'},3:{st:'P'},4:{st:'P'},5:{st:'L'},6:{st:'P'},7:{st:'A'},8:{st:'P'}}};
const DL={d3:{until:'mar 10/11',left:3,open:true},d20:{until:'vie 27/10',left:0,open:false}};
let TODAY={};
const ST={P:['Presente','success','s-ok'],L:['Tarde','warning','s-late'],A:['Ausente','danger','s-abs'],JP:['Justificación pendiente','accent','s-jus'],J:['Justificada','success','s-jus']};
const pct=a=>Math.round((HELD-a)/HELD*100);
function risk(a){const rem=Math.max(0,PERM-a);if(a>PERM)return{lv:'danger',label:`${a} de ${PERM} faltas permitidas`,pill:tag('danger','Superó el máximo'),tip:'Superó el máximo de inasistencias de la comisión (25%).'};if(rem<=1)return{lv:'warning',label:`${a} de ${PERM} faltas permitidas`,pill:tag('warning',rem?'Queda 1 falta':'Al límite'),tip:rem?'Le queda 1 falta antes de superar el máximo.':'Está en el límite: una falta más supera el máximo.'};return{lv:'ok',label:`${a} de ${PERM} faltas permitidas`,pill:'',tip:'Dentro del máximo de inasistencias.'}}
function head(){const t=SCREEN==='detail'?`<div class="crumb"><span>Mis comisiones</span><span>›</span><b>Programación II · Comisión A</b></div>`:'';return t}
function stateGate(b){if(STATE==='loading'){b.innerHTML=`<div class="glass card">${sk(7,44)}</div>`;return true}
 if(STATE==='empty'){b.innerHTML=`<div class="glass card">${empty('👥','Todavía no hay alumnos inscriptos','Cuando se inscriba el primero vas a verlo acá con sus faltas y su riesgo.')}</div>`;return true}
 if(STATE==='error'){b.innerHTML=`<div class="glass card">${empty('⚠️','No pudimos cargar los alumnos','Revisá tu conexión e intentá de nuevo.','<button class="btn out" id="retry">Reintentar</button>')}</div>`;$('#retry').onclick=()=>{STATE='data';render();$$('#stSeg button').forEach(x=>x.classList.toggle('on',x.dataset.v==='data'));};return true}return false}
function selfTitle(){return `<div class="row sp"><div class="col" style="gap:8px"><div class="row"><h1>Programación II · Comisión A</h1>${tag('success','Cursando')}</div><div class="row"><span class="muted">Instructores:</span><span class="tag t-accent">Laura Méndez · Titular</span><span class="tag t-accent">Diego Paredes · Auxiliar</span></div></div><button class="btn out" id="goTake">Tomar asistencia</button></div>`}
function viewDetail(b){
 const rows=R.filter(r=>r.n.toLowerCase().includes(Q.toLowerCase()));
 const tot=R.reduce((s,r)=>s+r.abs,0),inr=R.filter(r=>risk(r.abs).lv!=='ok').length;
 b.innerHTML=`<div class="col st">${selfTitle()}<div id="tabs"></div><div id="tb" class="col"></div></div>`;
 $('#goTake').onclick=()=>{go('take')};
 seg($('#tabs'),[['evaluacion','Evaluación'],['avisos','Avisos'],['alumnos','Alumnos']],TAB,v=>{TAB=v;viewDetail(b)});
 const tb=$('#tb');
 if(TAB!=='alumnos'){tb.innerHTML=`<div class="glass card">${empty('🧩','Pestaña existente','Sin cambios en este mockup. Acá solo se agrega la pestaña Alumnos.')}</div>`;return}
 if(stateGate(tb))return;
 tb.innerHTML=`<div class="statg"><div class="glass stat"><div class="l">Inscriptos</div><div class="v">${R.length}</div></div><div class="glass stat"><div class="l">En riesgo</div><div class="v" style="color:var(--danger)">${inr}</div></div><div class="glass stat"><div class="l">Faltas acumuladas</div><div class="v">${tot}</div></div></div>
 <div class="glass card col"><div class="row sp"><input type="text" id="q" placeholder="Buscar alumno..." value="${esc(Q)}" style="max-width:260px" aria-label="Buscar alumno"><span class="muted">Máximo de la comisión: 25% de las clases (${PERM} de ${HELD} dictadas)</span></div>
 ${rows.length?`<div class="tw"><table class="rt"><thead><tr><th>Alumno</th><th>DNI</th><th class="num">Faltas</th><th>Asistencia</th><th>Riesgo</th></tr></thead><tbody>${rows.map(r=>{const k=risk(r.abs);return `<tr><td data-l="Alumno"><b>${esc(r.n)}</b></td><td data-l="DNI">${r.dni}</td><td class="num" data-l="Faltas" title="${k.label}">${r.abs}</td><td data-l="Asistencia"><div class="rbar"><div class="bar"><i style="width:${pct(r.abs)}%"></i></div><span class="num">${pct(r.abs)}%</span></div></td><td data-l="Riesgo"><span title="${k.tip}">${k.pill||'<span class="muted">—</span>'}</span></td></tr>`}).join('')}</tbody></table></div>`:empty('🔎','Ningún alumno coincide','Probá con otro nombre.')}
 </div>`;
 $('#q').oninput=e=>{Q=e.target.value;const p=e.target.selectionStart;viewDetail(b);const q=$('#q');q.focus();q.setSelectionRange(p,p)}}
function rowTake(r){
 const sv=DATE==='hoy'?null:SAVED[DATE][r.id],hoy=DATE==='hoy';
 let st=hoy?TODAY[r.id]:sv.st,extra=0;if(hoy&&(st==='A'))extra=1;
 const k=risk(r.abs+extra),cfg=st?ST[st]:null,dl=DL[DATE];
 let sub='';
 if(sv&&st==='JP')sub=`<div class="rl">Presentada por ${sv.by} · ${esc(sv.file)} · la decide ${PREF}</div>`;
 if(sv&&st==='J')sub=`<div class="rl">Aprobada por ${PRE}</div>`;
 if(sv&&sv.rej)sub=`<div class="rl danger">Rechazada por ${PRE}: ${esc(sv.rej)}</div>`;
 const cls=cfg?cfg[2]:'';
 let right='';
 if(hoy){right=`<div class="chips" role="group" aria-label="Estado de ${esc(r.n)}">${[['P','Presente','p'],['L','Tarde','l'],['A','Ausente','a']].map(([v,l,c])=>`<button aria-pressed="${st===v}" class="chip ${c} ${st===v?'on':''}" data-id="${r.id}" data-v="${v}">${l}</button>`).join('')}</div><span></span>`}
 else{const canJ=st==='A'&&dl.open,expired=st==='A'&&!dl.open;
  right=`<div class="row" style="flex-wrap:nowrap;gap:8px;justify-content:flex-end">${tag(cfg[1],(sv.rej?'Justificación rechazada':cfg[0]))}<div class="menuw"><button class="iconbtn" data-m="${r.id}" aria-label="Acciones de ${esc(r.n)}" aria-haspopup="menu">⋯</button></div></div>`;
  r._m={canJ,expired,rej:!!sv.rej,st}}
 return `<div class="rowa ${cls}"><div style="min-width:0"><div class="nm">${esc(r.n)}</div><div class="rl ${k.lv==='ok'?'':k.lv}" title="${k.tip}"><span>${r.abs+extra===0?'Sin faltas':k.label}</span>${k.pill?' '+k.pill:''}</div>${sub}</div>${right}</div>`}
function viewTake(b){
 b.innerHTML=`<div class="col st"><div class="row sp"><h1>Tomar asistencia</h1><select id="comi" style="max-width:300px" aria-label="Comisión"><option>Programación II · Comisión A (2026)</option></select></div><div id="tabs"></div><div id="tb" class="col"></div></div>`;
 seg($('#tabs'),[['asistencia','Asistencia'],['historial','Historial'],['reporte','Reporte de asistencia'],['exportar','Exportar']],TT,v=>{TT=v;viewTake(b)});
 const tb=$('#tb');
 if(TT!=='asistencia'){tb.innerHTML=`<div class="glass card">${empty('🧩','Pestaña existente','Sin cambios en este mockup.')}</div>`;return}
 if(stateGate(tb))return;
 const sv=DATE==='hoy'?null:SAVED[DATE],dl=DL[DATE];
 const sts=R.map(r=>sv?sv[r.id].st:TODAY[r.id]),pres=sts.filter(x=>x==='P'||x==='L'||x==='J').length,aus=sts.filter(x=>x==='A'||x==='JP').length,done=sts.filter(Boolean).length;
 const dtag=sv?(dl.open?tag('warning',`Justificar hasta el ${dl.until} · quedan ${dl.left} días hábiles`):tag('danger',`Plazo vencido el ${dl.until}`)):'';
 tb.innerHTML=`<div class="row sp"><div class="row"><select id="dsel" style="max-width:240px" aria-label="Clase">${Object.entries(DATES).map(([k,v])=>`<option value="${k}" ${k===DATE?'selected':''}>${v}</option>`).join('')}</select>${dtag}</div></div>
 <div class="statg"><div class="glass stat"><div class="l">Inscriptos</div><div class="v">${R.length}</div></div><div class="glass stat"><div class="l">Presentes</div><div class="v" style="color:var(--success)">${pres}</div></div><div class="glass stat"><div class="l">Ausentes</div><div class="v" style="color:var(--danger)">${aus}</div></div></div>
 ${sv?`<div class="note">La asistencia guardada no se edita desde acá: para corregirla, pedí la modificación. ${dl.open?'':`Pasaron los 5 días hábiles para justificar: solo ${PRE} puede hacerlo como excepción.`}</div>`:''}
 <div class="glass card col"><div class="row sp"><input type="text" id="q2" placeholder="Buscar alumno..." value="${esc(Q)}" style="max-width:240px" aria-label="Buscar alumno">${sv?'':`<div class="row"><span class="muted">${done} / ${R.length} procesados</span><button class="btn out" id="allp">Marcar todos presentes</button></div>`}</div>
 <div class="col" style="gap:8px">${R.filter(r=>r.n.toLowerCase().includes(Q.toLowerCase())).map(rowTake).join('')}</div></div>
 ${sv?'':`<div class="row" style="justify-content:flex-end"><button class="btn grad" id="save" ${done?'':'disabled'}>Guardar asistencia</button></div>`}
 ${DATE==='d20'?`<div class="ref"><div class="row sp"><b class="hd" style="font-size:13px">Referencia · Preceptor › Solicitudes de asistencia y justificaciones</b>${tag('neutral','Pantalla existente, no se rediseña')}</div><div class="muted">Único agregado: al justificar una falta vencida (Mateo Giménez · 20/10) aparece el motivo de la excepción. "Pedir modificación" ya está implementado y no cambia.</div><div class="fld"><label for="rx1">Motivo de la justificación</label><input type="text" id="rx1" readonly value="Control médico con certificado"></div><div class="fld"><label for="rx2">Motivo de la excepción ${tag('accent','Campo nuevo')}</label><input type="text" id="rx2" placeholder="Obligatorio porque venció el plazo del 27/10"><span class="muted">Se guarda junto al motivo y queda en el historial de la falta.</span></div></div></div>`:''}`;
 $('#dsel').onchange=e=>{DATE=e.target.value;viewTake(b)};
 $('#q2').oninput=e=>{Q=e.target.value;const p=e.target.selectionStart;viewTake(b);const q=$('#q2');q.focus();q.setSelectionRange(p,p)};
 $$('.chip',tb).forEach(c=>c.onclick=()=>{TODAY[c.dataset.id]=c.dataset.v;viewTake(b)});
 const ap=$('#allp');if(ap)ap.onclick=()=>{R.forEach(r=>{if(!TODAY[r.id])TODAY[r.id]='P'});viewTake(b)};
 const sa=$('#save');if(sa)sa.onclick=()=>{toast('Asistencia guardada. Los ausentes tienen 5 días hábiles para justificar.');};
 $$('[data-m]',tb).forEach(m=>m.onclick=e=>{e.stopPropagation();openMenu(m)});
}
function closeMenu(){const x=$('#mn');if(x)x.remove()}
function openMenu(btn){const had=$('#mn')&&$('#mn').dataset.f===btn.dataset.m;closeMenu();if(had)return;const r=R.find(x=>x.id==btn.dataset.m),m=r._m,d=document.createElement('div');d.className='menu';d.id='mn';d.dataset.f=btn.dataset.m;d.setAttribute('role','menu');
 const showJ=m.st==='A',showV=m.st==='JP'||m.st==='J',lbl=m.rej?'Volver a presentar':'Justificar con comprobante',dis=m.expired||(m.rej&&!DL[DATE].open);
 d.innerHTML=(showJ?`<button role="menuitem" data-a="j" ${dis?'disabled title="Venció el plazo (5 días hábiles). Pedile al preceptor que la justifique como excepción."':''}>📎 ${lbl}</button>`:'')+(showV?`<button role="menuitem" data-a="v">📄 Ver comprobante</button>`:'')+`<button role="menuitem" data-a="m">✏️ Pedir modificación</button>`;
 btn.parentElement.append(d);d.onclick=e=>{const a=e.target.closest('button');if(!a||a.disabled)return;closeMenu();if(a.dataset.a==='j')openDlg(r.id);else if(a.dataset.a==='v')toast('Se abre el comprobante enviado.');else toast('Se abre el diálogo "Solicitar modificación" ya existente.')};
 setTimeout(()=>document.addEventListener('click',closeMenu,{once:true}),0)}
let FILE=null,MOT='',DID=null;
function openDlg(id,prefill){DID=id;FILE=prefill?{name:'certificado_medico.pdf',size:'284 KB'}:null;MOT=prefill?'Control médico programado, adjunto el certificado.':'';paintDlg();$('#ov').classList.add('open')}
function paintDlg(){const r=R.find(x=>x.id===DID),dl=DL[DATE==='hoy'?'d3':DATE];
 $('#dlg').innerHTML=`<div class="col" style="gap:4px"><h2 id="dt">Justificar falta de ${esc(r.n)}</h2><div class="muted">Clase del ${DATES[DATE==='hoy'?'d3':DATE].split(' · ')[0].toLowerCase()}</div></div>
 <div>${tag('warning',`Plazo hasta el ${dl.until} · quedan ${dl.left} días hábiles`)}</div>
 <div class="fld"><label for="mot">Motivo</label><textarea id="mot" maxlength="500" placeholder="Explicá por qué faltó...">${esc(MOT)}</textarea><span class="muted" id="cnt">${MOT.length} / 500</span></div>
 <div class="fld"><label>Comprobante (PDF o JPG, hasta 5 MB)</label>${FILE?`<div class="file"><span>📄</span><div style="min-width:0;flex:1"><b>${esc(FILE.name)}</b><div class="muted">${FILE.size} · listo para enviar</div></div><button class="btn ghost" id="rm">Quitar</button></div>`:`<label class="drop" id="drop" for="fi"><b>Arrastrá el archivo o tocá para elegirlo</b><span class="muted">PDF o JPG</span></label><input type="file" id="fi" accept=".pdf,.jpg,.jpeg,application/pdf,image/jpeg" hidden><span class="err" id="ferr" role="alert"></span>`}</div>
 <div class="note">Queda pendiente: la decide ${PREF}. Mientras tanto la falta sigue contando.</div>
 <div class="row" style="justify-content:flex-end"><button class="btn out" id="cx">Cancelar</button><button class="btn grad" id="send" ${FILE&&MOT.trim().length>=5?'':'disabled'}>Enviar justificación</button></div>`;
 $('#mot').oninput=e=>{MOT=e.target.value;$('#cnt').textContent=MOT.length+' / 500';$('#send').disabled=!(FILE&&MOT.trim().length>=5)};
 $('#cx').onclick=closeDlg;$('#ov').onclick=e=>{if(e.target.id==='ov')closeDlg()};$('#send').onclick=()=>{const rr=R.find(x=>x.id===DID),key=DATE==='hoy'?'d3':DATE;SAVED[key][DID]={st:'JP',by:'vos',file:FILE.name};closeDlg();toast(`Justificación enviada. ${PRE} la va a revisar.`);render()};
 const rm=$('#rm');if(rm)rm.onclick=()=>{FILE=null;paintDlg()};
 const fi=$('#fi');if(fi){const take=f=>{if(!f)return;const ok=/\.(pdf|jpe?g)$/i.test(f.name);if(!ok||f.size>5*1024*1024){$('#ferr').textContent='Formato no válido o archivo muy pesado. Subí un PDF o JPG de hasta 5 MB.';return}FILE={name:f.name,size:Math.max(1,Math.round(f.size/1024))+' KB'};paintDlg()};fi.onchange=()=>take(fi.files[0]);const dr=$('#drop');dr.ondragover=e=>{e.preventDefault();dr.classList.add('over')};dr.ondragleave=()=>dr.classList.remove('over');dr.ondrop=e=>{e.preventDefault();take(e.dataTransfer.files[0])}}}
function closeDlg(){$('#ov').classList.remove('open')}
document.addEventListener('keydown',e=>{if(e.key==='Escape'){closeDlg();closeMenu()}});
function go(s){SCREEN=s;ACTIVE=s==='take'?'Tomar asistencia':'Mis comisiones';DATE='hoy';$$('.nav').forEach(n=>{$$('a',n).forEach(a=>a.classList.toggle('on',a.dataset.n===ACTIVE));const i=$('.ind',n);moveInd(n,'a.on',i,false)});scrGo&&0;$$('#scrSeg button').forEach(x=>x.classList.toggle('on',x.dataset.v===s));scrGo();render()}
let scrGo,stGo;
let LAST='data';function render(){if(STATE!==LAST){LAST=STATE;DATE='hoy';window.__shown=0;closeDlg()}const v=$('#view');v.innerHTML=head()+'<div id="body"></div>';const b=$('#body');
 if(STATE==='uploaded'||STATE==='expired'){if(SCREEN==='take'&&DATE==='hoy')DATE=STATE==='expired'?'d20':'d3'}
 SCREEN==='detail'?viewDetail(b):viewTake(b);
 if(STATE==='uploaded'&&SCREEN==='take'&&DATE==='d3'&&!window.__shown){window.__shown=1;R[1]._m={};openDlg(2,true)}}
const boot=()=>{mountShell();document.body.insertAdjacentHTML('beforeend','<div class="ov" id="ov" role="dialog" aria-modal="true" aria-labelledby="dt"><div class="dlg" id="dlg"></div></div>');
 scrGo=seg($('#scrSeg'),SCREENS,SCREEN,v=>{SCREEN=v;ACTIVE=v==='take'?'Tomar asistencia':'Mis comisiones';DATE='hoy';$$('.nav').forEach(n=>{$$('a',n).forEach(a=>a.classList.toggle('on',a.dataset.n===ACTIVE));moveInd(n,'a.on',$('.ind',n),false)});render()});
 
 $$('.nav').forEach(n=>$$('a',n).forEach(a=>a.onclick=()=>{if(a.dataset.n==='Tomar asistencia')go('take');else if(a.dataset.n==='Mis comisiones')go('detail');else toast('Pantalla fuera del alcance de este mockup','bad')}));
 $$('.nav').forEach(n=>$$('a',n).forEach(a=>a.classList.toggle('on',a.dataset.n===ACTIVE)));
 render()};
document.readyState==='loading'?document.addEventListener('DOMContentLoaded',boot):boot();
</script>
```
