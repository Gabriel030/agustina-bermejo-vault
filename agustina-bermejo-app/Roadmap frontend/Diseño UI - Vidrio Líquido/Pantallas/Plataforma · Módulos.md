---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: PLATFORM_ADMIN
rol: —
archivo original: PlataformaModulos.html
artifact: https://claude.ai/artifact/34pPYuHM8Ysg1iemq4rbiM
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Plataforma · Módulos

Consola del dueño (PLATFORM_ADMIN, Épica 19) para cambiar el modo de Facturación (OFF / MIRROR / FULL) con vista previa del impacto, motivo obligatorio y auditoría. Sidebar: Módulos y Primer Director (aprobado el 2-nov). Auditoría queda fuera: no hay endpoint de listado.

Estados (barra inferior "Solo mockup", no va en la app): con datos, elegido, cargando, error, instituto nuevo (OFF), calculando, impacto, prender, confirmar, token vencido (409), versión vieja (409), sin red, resultado. 390 y 1440 px, claro y oscuro.

## Componentes a usar

- `PageContainer`, `GlassCard`, `StatusPill`, `RadioGroup` (filas seleccionables como `ReasonCards`), `Stepper` (2 pasos), `Button gradient` único, `Textarea` con contador, `Breadcrumb`, `InfoTip`, `Skeleton`, `EmptyState`, `toast`, `Sidebar` / `MobileMenu`, tabla Hoy / Nuevo / Diferencia (patrón `AmountDiffTable` / `ReminderConfirmStep`).
- **Componente nuevo:** `ImpactTile` (ícono + número + `InfoTip`), agrupado por bloque; ítem "Módulos" en `PlatformLayout`.

## Endpoints

- Existen: `GET /me/modules`, `GET /public/modules`, `PUT /platform/features/{code}` (If-Match, motivo 5-500, `previewConfirmationToken`), `GET /platform/features/{code}/preview?target=`.
- **Faltan:** (1) `GET` de estado por feature con `version` (hoy `/me/modules` no la trae; solo la da el preview). (2) Listado de auditoría (último cambio: quién, cuándo, motivo; y pantalla Auditoría). (3) Vista previa de entrada a FULL (alumnos alcanzados, cuotas a emitir, primera corrida). (4) Cuerpo del 409 de versión desactualizada con quién y cuándo. (5) El "corte" para MIRROR a FULL: hoy el controller pasa clearance NONE, así que esa transición siempre da 409 y la UI la muestra deshabilitada; FULL a MIRROR/OFF no tiene vuelta hasta que exista.

## Revisión ux-advisor

- **Incorporado (1ª):** selección en la tarjeta y Stepper de 2 pasos (Impacto, Confirmar); motivo y confirmación fusionados; resultado fuera del Stepper; aviso de que no hay vuelta a Completa; tiles agrupados con ceros colapsados e `InfoTip`; countdown solo bajo 3 min; token vencido conserva el motivo; 409 de versión con "Ver estado actual"; tabla Hoy/Nuevo/Diferencia; barra de acción fija en móvil; dependientes que se apagan en el Impacto.
- **Incorporado (2ª):** copy sin jerga técnica; countdown corre en ambos pasos; aviso de irreversibilidad también al entrar a Espejo; dependientes en "Solo lectura" en Espejo; aviso si se toca el modo actual; estado "sin riesgo" cuando todos los contadores son 0; sin toast duplicado.
- **Descartado:** `Dialog` extra (el wizard ya es la doble confirmación); navegación por flechas del radiogroup y botón "Cerrar" del banner (se resuelven al implementar); chip de countdown arriba de la barra en móvil (queda en la barra, revisar al implementar).

## Código fuente

```html
<meta charset="utf-8">
<title>Plataforma · Módulos</title>
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><meta name="claude:viewport-fit-sides" content="cover">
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
.mock{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:8px 10px;font-size:12px}
.mock .lbl{font-weight:700;color:var(--ink-faint);text-transform:uppercase;letter-spacing:.06em;font-size:10.5px;margin-right:2px}
.seg{display:inline-flex;position:relative;background:var(--neutral-bg);border-radius:12px;padding:3px;gap:2px;max-width:100%;overflow:auto}
.seg button{position:relative;z-index:1;border:0;background:none;padding:6px 12px;border-radius:9px;font-weight:600;font-size:12.5px;color:var(--ink-soft);cursor:pointer;white-space:nowrap;transition:color .25s}
.seg button.on{color:var(--ink)}
.seg .pill{position:absolute;z-index:0;top:3px;bottom:3px;border-radius:9px;background:var(--surface);border:1px solid var(--border);box-shadow:0 1px 3px oklch(30% 0.03 260 / .15);transition:transform .3s cubic-bezier(.22,1,.36,1),width .3s cubic-bezier(.22,1,.36,1)}
.seg.full{display:flex;width:100%}.seg.full button{flex:1}
.iconbtn{border:1px solid var(--border);background:var(--surface);border-radius:10px;width:34px;height:34px;cursor:pointer;display:inline-grid;place-items:center;font-size:15px}
.burger{display:none}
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
#toasts{position:fixed;right:16px;bottom:16px;display:flex;flex-direction:column;gap:8px;z-index:90}
.toast{background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:11px 14px;box-shadow:0 14px 30px -10px oklch(30% 0.08 260 / .45);animation:stag .3s both;font-weight:600;font-size:13px;max-width:320px}
.toast.ok{border-left:4px solid var(--success)}.toast.bad{border-left:4px solid var(--danger)}
.ov{position:fixed;inset:0;background:oklch(20% 0.03 260 / .45);z-index:60;display:none;align-items:center;justify-content:center;padding:16px}.ov.open{display:flex}
.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:18px;padding:22px;max-width:440px;width:100%;display:flex;flex-direction:column;gap:14px;animation:pop .3s both}
@keyframes pop{0%{transform:scale(.94);opacity:0}100%{transform:none;opacity:1}}
.sheet{position:fixed;top:0;right:0;bottom:0;width:min(420px,100%);background:var(--dialog-bg);border-left:1px solid var(--border);z-index:61;padding:22px;transform:translateX(105%);transition:transform .35s cubic-bezier(.22,1,.36,1);overflow:auto;display:flex;flex-direction:column;gap:14px}.sheet.open{transform:none}
.drawer{position:fixed;inset:0 auto 0 0;width:270px;z-index:70;transform:translateX(-105%);transition:transform .3s;padding:12px}.drawer.open{transform:none}.drawer .side{position:static;height:100%;width:100%;display:flex}
.scrim{position:fixed;inset:0;background:oklch(20% 0.03 260 / .45);z-index:65;display:none}.scrim.open{display:block}
.tip{position:relative}.tip:hover::after{content:attr(data-tip);position:absolute;bottom:calc(100% + 6px);left:50%;transform:translateX(-50%);background:var(--ink);color:var(--bg1);padding:5px 9px;border-radius:8px;font-size:11.5px;white-space:nowrap;z-index:20;font-weight:500}
@media(max-width:1023px){.app{display:block}.side.dsk{display:none}.burger{display:inline-grid}.main{gap:12px}}
@media(max-width:767px){h1{font-size:19px}.rt thead{display:none}.rt,.rt tbody,.rt tr,.rt td{display:block}.rt tr{border-top:1px solid var(--border);padding:10px 12px}.rt td{border:0;padding:3px 0}.rt td[data-l]::before{content:attr(data-l);display:block;font-size:10.5px;text-transform:uppercase;letter-spacing:.06em;font-weight:700;color:var(--ink-faint);margin-bottom:2px}.rt tbody tr:hover td{background:none}.rt tr:hover{background:var(--accent-soft)}}
@media(max-width:767px){.rt td.num{display:inline-block;width:49%;vertical-align:top;text-align:left}.rt td.num>div{align-items:flex-start!important}}
@media(prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
.mockbar{border:1.5px dashed var(--border);border-radius:14px;padding:10px 12px;display:flex;flex-wrap:wrap;gap:10px 14px;align-items:center;font-size:12px;color:var(--ink-faint);margin-top:8px}
.mockbar .lbl{font-weight:700;text-transform:uppercase;letter-spacing:.06em;font-size:10.5px}
.mockbar .grp{display:flex;align-items:center;gap:8px;flex-wrap:wrap;min-width:0;max-width:100%}
.topm{display:none;align-items:center;gap:10px}
.opt{display:flex;gap:12px;align-items:flex-start;padding:12px 14px;border:1px solid var(--border);border-radius:12px;cursor:pointer;background:transparent;text-align:left;width:100%;transition:background .2s,border-color .2s}
.opt:hover:not([disabled]){background:var(--accent-soft)}
.opt[aria-checked=true]{border-color:var(--accent);background:var(--accent-soft)}
.opt[disabled]{opacity:.6;cursor:not-allowed}
.dot{width:18px;height:18px;border-radius:50%;border:2px solid var(--border);flex-shrink:0;margin-top:1px;display:grid;place-items:center}
.opt[aria-checked=true] .dot{border-color:var(--accent)}.opt[aria-checked=true] .dot::after{content:"";width:8px;height:8px;border-radius:50%;background:var(--accent)}
.opt b{font-family:'Sora';font-size:14px}
.lrow{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:11px 0;border-top:1px solid var(--border)}.lrow:first-of-type{border-top:0}
.tiles{display:grid;grid-template-columns:repeat(auto-fill,minmax(160px,1fr));gap:10px}
.tile{padding:12px 14px;border:1px solid var(--border);border-radius:12px;background:var(--surface);position:relative}
.tile .v{font-family:'Sora';font-size:28px;font-weight:700;font-variant-numeric:tabular-nums;line-height:1.1;margin-top:4px}
.tile .l{font-size:11.5px;color:var(--ink-soft);font-weight:600;display:flex;align-items:center;gap:6px;justify-content:space-between}
.tile .ic{font-size:16px}
.info{width:20px;height:20px;border-radius:50%;border:1px solid var(--border);background:none;font-size:11px;cursor:pointer;color:var(--ink-faint);flex-shrink:0;display:inline-grid;place-items:center;padding:0}
.tipbox{position:absolute;right:8px;left:8px;top:calc(100% - 6px);z-index:25;background:var(--ink);color:var(--bg1);font-size:12px;padding:8px 10px;border-radius:10px;font-weight:500;line-height:1.4}
.gh{font-size:10.5px;font-weight:700;letter-spacing:.07em;text-transform:uppercase;color:var(--ink-faint);margin:2px 0 -2px}
.steps{display:flex;align-items:center;gap:8px;font-size:13px;font-weight:600;flex-wrap:wrap}
.steps .n{width:24px;height:24px;border-radius:50%;display:inline-grid;place-items:center;font-size:12px;background:var(--neutral-bg);color:var(--ink-faint)}
.steps .cur .n{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:#fff}.steps .done .n{background:var(--success);color:#fff}.steps .cur{color:var(--ink)}.steps span.s{display:inline-flex;align-items:center;gap:8px;color:var(--ink-faint)}.steps .line{width:28px;height:2px;background:var(--border)}
.actbar{display:flex;justify-content:space-between;gap:10px;align-items:center;flex-wrap:wrap}
details summary{cursor:pointer;font-weight:600;font-size:13px;padding:6px 0}
details ul{margin:6px 0 0;padding-left:18px;color:var(--ink-soft);font-size:13px;line-height:1.7}
.chips{display:flex;gap:6px;flex-wrap:wrap}
.dt th.num,.dt td.num{text-align:left}
@media(max-width:1023px){.topm{display:flex}.main .content{padding-bottom:0}}
@media(max-width:767px){
 .tiles{grid-template-columns:1fr 1fr}.tile .v{font-size:24px}
 .actbar.stick{position:sticky;bottom:8px;z-index:20;background:var(--dialog-bg);border:1px solid var(--border);border-radius:14px;padding:10px;box-shadow:0 10px 30px -10px oklch(30% 0.08 260 / .4)}
 .actbar.stick .btn{flex:1;justify-content:center}
 .dt thead{display:none}.dt,.dt tbody,.dt tr,.dt td{display:block}.dt tr{border-top:1px solid var(--border);padding:10px 0}.dt td{border:0;padding:2px 0}.dt td[data-l]::before{content:attr(data-l);display:inline-block;width:76px;font-size:10.5px;text-transform:uppercase;letter-spacing:.06em;font-weight:700;color:var(--ink-faint)}.dt tbody tr:hover td{background:none}.dt td.first{font-weight:700;padding-bottom:4px}.dt td.first::before{display:none}
}
</style>
<script>
const NAV=['Módulos','Primer Director'],ACTIVE='Módulos',ROLE='Plataforma',USER='Gabriel (dueño)';
const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
function toast(m,k='ok'){const t=document.createElement('div');t.className='toast '+k;t.textContent=m;$('#toasts').append(t);setTimeout(()=>t.remove(),3800)}
function tag(t,x){return `<span class="tag t-${t}">${x}</span>`}
function sk(n,h){return Array.from({length:n},()=>`<div class="sk" style="height:${h||18}px;margin:10px 0"></div>`).join('')}
function moveInd(box,sel,ind,h){const on=$(sel,box);if(!on)return;ind.style.width=on.offsetWidth+'px';if(h){ind.style.transform=`translateX(${on.offsetLeft}px)`}else{ind.style.height=on.offsetHeight+'px';ind.style.transform=`translateY(${on.offsetTop}px)`}}
function seg(el,items,cur,cb){el.classList.add('seg');el.innerHTML='<span class="pill"></span>'+items.map(([v,l])=>`<button data-v="${v}" class="${v===cur?'on':''}">${l}</button>`).join('');const p=$('.pill',el),go=()=>moveInd(el,'button.on',p,true);requestAnimationFrame(go);$$('button',el).forEach(b=>b.onclick=()=>{cb(b.dataset.v);setSeg(el,b.dataset.v)});el._go=go;window.addEventListener('resize',go)}
function setSeg(el,v){$$('button',el).forEach(x=>x.classList.toggle('on',x.dataset.v===v));el._go()}
function buildSide(d){const nav=NAV.map(n=>`<a class="${n===ACTIVE?'on':''}" data-n="${esc(n)}">${n}</a>`).join('');return `<aside class="side glass ${d?'':'dsk'}"><div><div class="brand"><i></i>Instituto</div><div class="who">${ROLE}<b>${USER}</b></div></div><nav class="nav"><span class="ind"></span>${nav}</nav><button class="logout">Cerrar sesión</button></aside>`}

const MODES={OFF:{n:'Apagada',tone:'neutral',t:'Apagada',d:'No hay facturación, cobros ni pantallas de facturación.',cob:'No',pan:'Ocultas',cat:'Sin precios ni CBU'},
MIRROR:{n:'Espejo',tone:'warning',t:'Espejo',d:'Se observa, pero no se factura ni se cobra.',cob:'No se factura ni cobra',pan:'Solo lectura',cat:'Visible'},
FULL:{n:'Completa',tone:'success',t:'Completa',d:'Se factura y se cobra, con todas las pantallas.',cob:'Se factura y cobra',pan:'Completas',cat:'Visible'}};
const DEPS=[['Medio de pago · Pasarela','GATEWAY'],['Medio de pago · Transferencia','BT'],['Medio de pago · Efectivo','CASH'],['Avisos de facturación','NOT'],['Facturación fiscal','FISC'],['Facturación externa','EXT']];
const IMPACT=[['Cobranza',[['🧾','Cuotas abiertas',148,'Cuotas emitidas que todavía no se pagaron. Quedan sin poder cobrarse.'],['⏰','Cuotas vencidas',23,'Parte de las abiertas que ya pasó su vencimiento.'],['⏳','Esperando pago',37,'Cuotas con un intento de pago iniciado, sin acreditar.']]],
['En curso',[['🔎','En revisión de pago',6,'Comprobantes de transferencia que el staff todavía no revisó.'],['🔁','Pagos por conciliar',4,'Pagos recibidos sin conciliar contra una cuota.'],['↩','Reembolsos en curso',2,'Reembolsos pedidos y aún no completados.'],['⚙','Corridas en curso',0,'Procesos de facturación ejecutándose ahora.'],['📝','Borradores pendientes',0,'Facturas en borrador sin emitir.']]]];
const JOBS=['Emisión mensual de cuotas','Recargos por mora','Recordatorios de pago','Conciliación de pagos','Vencimiento de listas de espera','Reintentos de cobro'];

let S={view:'home',load:'ok',cur:'FULL',sel:null,since:{who:'Gabriel',when:'28 oct 2026',why:'Alta de mensualidades del ciclo 2026'},motive:'',left:900,err:null,sending:false,tip:null,justDid:null,prevLoading:false};
let timer;
function startTimer(sec){S.left=sec;clearInterval(timer);timer=setInterval(()=>{if(S.view==='home')return;S.left=Math.max(0,S.left-1);if(S.left===0&&!S.err){S.err='token'}const t=$('#cd');if(t)t.outerHTML=cdHtml();if(S.left===0)render()},1000)}
function cdHtml(){return `<span id="cd">${S.left>0&&S.left<180?tag('warning','⏱ La vista previa vence en '+Math.floor(S.left/60)+':'+String(S.left%60).padStart(2,'0')):''}</span>`}
const leavingFull=()=>S.cur==='FULL'&&S.sel!=='FULL';
const noReturn=()=>S.sel==='MIRROR'&&S.cur!=='MIRROR'||leavingFull();
function blocked(m){return S.cur==='MIRROR'&&m==='FULL'}

function home(){
 const c=MODES[S.cur];
 const rows=['OFF','MIRROR','FULL'].map(m=>{const isCur=m===S.cur,dis=blocked(m);return `<button class="opt" role="radio" aria-checked="${S.sel===m}" data-m="${m}" ${dis?'disabled aria-disabled="true"':''}><span class="dot"></span><span style="flex:1;min-width:0"><b>${MODES[m].t}</b> ${isCur?tag('accent','Actual'):''}<div class="muted">${dis?'Exige completar el corte, que todavía no está disponible.':MODES[m].d}</div></span></button>`}).join('');
 const on=S.cur!=='OFF';
 const dep=DEPS.map(([n])=>`<div class="lrow"><span>${n}</span><span class="row" style="gap:8px">${S.cur==='MIRROR'?tag('warning','Solo lectura'):on?tag('success','Disponible'):`<span class="muted">Requiere facturación</span>${tag('neutral','No disponible')}`}</span></div>`).join('')+`<div class="lrow"><span>Analítica</span><span class="row" style="gap:8px"><span class="muted">Independiente</span>${tag('success','Disponible')}</span></div>`;
 const can=S.sel&&S.sel!==S.cur;
 const newInst=S.cur==='OFF'&&!S.since;
 return `<div class="col st">
 ${S.justDid?`<div class="banner ok"><span style="font-size:18px">✓</span><div><b>Facturación pasó a ${MODES[S.justDid].n.toLowerCase()}</b><div>El cambio ya está aplicado y quedó registrado en la auditoría con tu motivo.</div></div></div>`:''}
 <div class="glass card col"><div class="row sp"><div class="row"><span style="font-size:22px">🧾</span><h2 style="font-size:17px">Facturación</h2></div>${tag(c.tone,c.n)}</div>
 ${newInst?`<div class="note">Este instituto nació con la facturación apagada. Prendela cuando esté listo para cobrar.</div>`:''}
 <div class="gh">Cambiar a</div>
 <div class="col" role="radiogroup" aria-label="Modo de facturación" style="gap:8px">${rows}</div>
 ${S.since?`<div class="muted">Último cambio: <b>${esc(S.since.who)}</b> · ${S.since.when} · «${esc(S.since.why)}»</div>`:''}
 <div class="row" style="justify-content:flex-end"><button class="btn grad" id="next" ${can?'':'disabled'}>Continuar</button></div></div>
 <div class="glass card"><div class="row sp" style="margin-bottom:4px"><h2>Depende de Facturación</h2><span class="muted">Solo lectura</span></div>${dep}</div></div>`}

function steps(i){const L=['Impacto','Confirmar'];return `<div class="steps">${L.map((l,k)=>`<span class="s ${k<i?'done':k===i?'cur':''}"><span class="n">${k<i?'✓':k+1}</span>${l}</span>${k<L.length-1?'<span class="line"></span>':''}`).join('')}</div>`}
function tile([ic,l,v,tip],k){const z=v===0;return `<div class="tile"><div class="l"><span><span class="ic">${ic}</span> ${l}</span><button class="info" data-tip="${k}" aria-label="Qué significa ${l}">i</button></div><div class="v" ${z?'style="color:var(--ink-faint)"':''}>${v}</div>${S.tip===k?`<div class="tipbox">${tip}</div>`:''}</div>`}
function impact(){
 if(S.load==='prev')return `<div class="col">${head('Impacto')}<div class="glass card"><div class="tiles">${Array.from({length:6},()=>`<div class="sk" style="height:76px;border-radius:12px"></div>`).join('')}</div><div class="row" style="margin-top:14px"><span class="spin"></span><span class="muted">Calculando el impacto real…</span></div></div></div>`;
 const t=MODES[S.sel],lf=leavingFull();let body;
 if(lf){let k=0;const all=IMPACT.flatMap(g=>g[1]);const zeros=all.filter(x=>x[2]===0);
  body=IMPACT.map(([g,items])=>{const nz=items.filter(x=>x[2]>0);return nz.length?`<div class="gh">${g}</div><div class="tiles">${nz.map(x=>tile(x,x[1])).join('')}</div>`:''}).join('')+
  `${zeros.length===all.length?'<div class="banner ok"><span>✓</span><div><b>No hay cuotas ni pagos en riesgo</b></div></div>':''}<div class="muted">Sin impacto (${zeros.length}): ${zeros.map(z=>z[1]).join(', ')}.</div>
  <details><summary>${JOBS.length} procesos programados se detienen</summary><ul>${JOBS.map(j=>`<li>${j}</li>`).join('')}</ul></details>
  ${S.sel==='OFF'?`<div class="gh">Dejan de estar disponibles</div><div class="chips">${DEPS.map(d=>tag('neutral',d[0].replace('Medio de pago · ','Pago: '))).join('')}</div>`:''}`}
 else body=`<div class="col"><div class="gh">Qué empieza a pasar</div><div class="chips">${S.sel==='FULL'?[tag('success','Se factura solo hacia adelante'),tag('accent','Lo ya inscripto queda sin deuda'),tag('neutral','Nada retroactivo')].join(''):S.sel==='MIRROR'?[tag('warning','Se ve la facturación'),tag('neutral','No se factura ni cobra')].join(''):[tag('neutral','Se ocultan pantallas y precios')].join('')}</div><div class="muted">${S.sel==='FULL'?'La primera emisión es la del próximo ciclo.':'Este cambio no deja cuotas ni pagos en riesgo.'}</div></div>`;
 return `<div class="col st">${head('Impacto')}
 ${noReturn()?`<div class="banner danger"><span style="font-size:18px">⚠</span><div><b>No vas a poder volver a Completa hasta que exista el corte</b><div>Pasar de Espejo a Completa exige un corte que hoy no está disponible.</div></div></div>`:''}
 <div class="glass card col"><h2>${lf?'Esto se frena si seguís':'Pasar a '+t.n.toLowerCase()}</h2>${body}</div>
 <div class="actbar stick"><button class="btn out" id="back">Volver</button>${cdHtml()}<button class="btn grad" id="toConfirm">Continuar</button></div></div>`}
function head(s){return `<div class="col"><div class="crumb"><a class="back" id="crumbBack">← Módulos</a></div><h1>${S.cur==='FULL'&&S.sel!=='FULL'?'Bajar':'Cambiar'} el modo de facturación</h1>${steps(s==='Impacto'?0:1)}</div>`}
function confirm(){
 const a=MODES[S.cur],b=MODES[S.sel],lf=leavingFull();
 const diff=(x,y)=>x===y?tag('neutral','Sin cambio'):tag('accent','Cambia');
 const rows=[['Modo',a.n,b.n],['Cobros a alumnos',a.cob,b.cob],['Pantallas de facturación',a.pan,b.pan],['Catálogo público',a.cat,b.cat]];
 const e=S.err;
 const eb=e==='token'?`<div class="banner danger"><span style="font-size:18px">⏱</span><div><b>La vista previa venció</b><div>Valen 15 minutos. Recalculala: tu motivo se conserva.</div><div style="margin-top:8px"><button class="btn out" id="recalc">Recalcular vista previa</button></div></div></div>`
 :e==='stale'?`<div class="banner danger"><span style="font-size:18px">⚠</span><div><b>El modo cambió mientras decidías</b><div>Otro administrador modificó la facturación. Revisá el estado actual antes de volver a intentar.</div><div style="margin-top:8px"><button class="btn out" id="fresh">Ver estado actual</button></div></div></div>`
 :e==='net'?`<div class="banner danger"><span style="font-size:18px">⚠</span><div><b>No pudimos confirmar si se aplicó</b><div>Mirá el estado actual antes de reintentar, para no repetir el cambio.</div><div style="margin-top:8px"><button class="btn out" id="fresh">Ver estado actual</button></div></div></div>`:'';
 const ml=S.motive.trim().length,bad=S.touched&&ml<5;
 const label=S.sel==='OFF'?'Apagar facturación':S.sel==='MIRROR'?'Pasar a Espejo':'Prender facturación';
 return `<div class="col st">${head('Confirmar')}${eb}
 ${noReturn()?`<div class="banner danger"><span style="font-size:18px">⚠</span><div><b>No hay vuelta a Completa por ahora</b><div>Dejan de facturarse y cobrarse las cuotas de los alumnos.</div></div></div>`:''}
 <div class="glass card col"><h2>Qué cambia</h2><div class="tw"><table class="dt"><thead><tr><th>Concepto</th><th>Hoy</th><th>Nuevo</th><th>Diferencia</th></tr></thead><tbody>${rows.map(r=>`<tr><td class="first" data-l="Concepto">${r[0]}</td><td data-l="Hoy">${r[1]}</td><td data-l="Nuevo"><b>${r[2]}</b></td><td data-l="Diferencia">${diff(r[1],r[2])}</td></tr>`).join('')}</tbody></table></div>
 <div class="fld"><label for="mot">Motivo</label><textarea id="mot" rows="3" placeholder="Por qué se hace este cambio (queda en la auditoría)" style="${bad?'border-color:var(--danger)':''}">${esc(S.motive)}</textarea><div class="row sp">${bad?'<span class="err">El motivo necesita al menos 5 caracteres</span>':'<span></span>'}<span class="muted" id="cnt" style="font-variant-numeric:tabular-nums">${S.motive.length}/500</span></div></div></div>
 <div class="actbar stick"><button class="btn out" id="back">Volver</button>${cdHtml()}<button class="btn grad" id="go" ${S.sending?'disabled':''}>${S.sending?'<span class="spin"></span> Aplicando':label}</button></div></div>`}

function render(){
 const v=$('#view');let h='';
 const top=`<div class="col"><div class="crumb"><span>Plataforma</span>›<b>Módulos</b></div><h1>Módulos</h1><div class="muted">Prendé o apagá lo que usa este instituto.</div></div>`;
 if(S.view==='home'){
  if(S.load==='loading')h=top+`<div class="glass card">${sk(1,22)}${sk(3,56)}${sk(1,16)}</div><div class="glass card">${sk(5,22)}</div>`;
  else if(S.load==='error')h=top+`<div class="glass card"><div class="empty"><span style="font-size:26px">⚠</span><div class="hd">No pudimos cargar los módulos</div><div class="muted">Revisá tu conexión e intentá de nuevo.</div><button class="btn out" id="retry">Reintentar</button></div></div>`;
  else h=top+home();
 }else if(S.view==='impact')h=impact();else h=confirm();
 v.innerHTML=h;wire();
}
function wire(){
 $$('.opt').forEach(b=>b.onclick=()=>{if(b.dataset.m===S.cur){toast('Ya es el modo actual');return}S.sel=b.dataset.m;S.justDid=null;render()});
 const bind=(id,f)=>{const e=$('#'+id);if(e)e.onclick=f};
 bind('retry',()=>{S.load='loading';render();setTimeout(()=>{S.load='ok';render();syncBar()},700)});
 bind('next',()=>{S.err=null;S.touched=false;if(leavingFull()){S.view='impact';S.load='prev';render();setTimeout(()=>{S.load='ok';startTimer(900);render()},900)}else{S.view='impact';render()}});
 bind('back',()=>{S.view='impact'===S.view?'home':'impact';if(S.view==='impact'){S.load='ok'}else clearInterval(timer);render()});
 bind('crumbBack',()=>{S.view='home';render()});
 bind('toConfirm',()=>{S.view='confirm';S.err=null;render()});
 bind('recalc',()=>{S.err=null;S.view='impact';S.load='prev';render();setTimeout(()=>{S.load='ok';startTimer(900);render()},900)});
 bind('fresh',()=>{S.err=null;S.view='home';S.sel=null;S.load='loading';render();setTimeout(()=>{S.load='ok';render();toast('Estado actualizado')},700)});
 bind('go',()=>{S.touched=true;if(S.motive.trim().length<5){render();toast('Escribí el motivo','bad');return}S.sending=true;render();setTimeout(()=>{S.sending=false;
   if(window.FAIL){S.err=window.FAIL;render();return}
   S.since={who:'Gabriel',when:'3 nov 2026',why:S.motive.trim()};S.cur=S.sel;S.justDid=S.sel;S.sel=null;S.motive='';S.view='home';clearInterval(timer);render();syncBar()},900)});
 const m=$('#mot');if(m)m.oninput=()=>{S.motive=m.value;$('#cnt').textContent=m.value.length+'/500'};
 $$('.info').forEach(b=>b.onclick=e=>{e.stopPropagation();S.tip=S.tip===b.dataset.tip?null:b.dataset.tip;render()});
}
function syncBar(){setSeg($('#curSeg'),S.cur)}
function jump(v){clearInterval(timer);window.FAIL=null;S.err=null;S.tip=null;S.justDid=null;S.touched=false;S.sending=false;S.load='ok';
 const toFull=()=>{S.cur='FULL';S.since={who:'Gabriel',when:'28 oct 2026',why:'Alta de mensualidades del ciclo 2026'};syncBar()};
 if(v==='data'){S.view='home';S.sel=null}
 else if(v==='loading'){S.view='home';S.load='loading'}
 else if(v==='error'){S.view='home';S.load='error'}
 else if(v==='new'){S.cur='OFF';S.since=null;S.view='home';S.sel=null;syncBar()}
 else if(v==='sel'){S.view='home';S.sel='OFF';if(S.cur==='OFF'){S.cur='FULL';syncBar()}}
 else if(v==='preview'){toFull();S.sel='OFF';S.view='impact';S.load='prev'}
 else if(v==='impact'){toFull();S.sel='OFF';S.view='impact';startTimer(900)}
 else if(v==='enter'){S.cur='OFF';S.since=null;syncBar();S.sel='FULL';S.view='impact'}
 else if(v==='confirm'){toFull();S.sel='OFF';S.view='confirm';S.motive='Se suspende la facturación mientras se migra el sistema contable.';startTimer(165)}
 else if(v==='token'){toFull();S.sel='OFF';S.view='confirm';S.motive='Se suspende la facturación mientras se migra el sistema contable.';S.left=0;S.err='token'}
 else if(v==='stale'){toFull();S.sel='OFF';S.view='confirm';S.motive='Se suspende la facturación mientras se migra el sistema contable.';S.err='stale';S.left=600}
 else if(v==='net'){toFull();S.sel='OFF';S.view='confirm';S.motive='Se suspende la facturación mientras se migra el sistema contable.';S.err='net';S.left=600}
 else if(v==='done'){S.cur='OFF';syncBar();S.since={who:'Gabriel',when:'3 nov 2026',why:'Se suspende la facturación mientras se migra el sistema contable.'};S.justDid='OFF';S.view='home';S.sel=null}
 render()}
const VIEWS=[['data','Con datos'],['sel','Elegido'],['loading','Cargando'],['error','Error'],['new','Instituto nuevo'],['preview','Calculando'],['impact','Impacto'],['enter','Prender'],['confirm','Confirmar'],['token','Token vencido'],['stale','Versión vieja'],['net','Sin red'],['done','Resultado']];
function mount(){
 document.body.insertAdjacentHTML('afterbegin',`<div class="app">${buildSide()}<div class="main"><div class="topm"><button class="iconbtn burger" id="bg" aria-label="Menú" style="display:inline-grid">☰</button><b class="hd">Plataforma</b></div><main class="content" id="view"></main>
 <div class="mockbar"><span class="lbl">Solo mockup</span><div class="grp"><span class="lbl">Pantalla</span><div id="vSeg"></div></div><div class="grp"><span class="lbl">Modo hoy</span><div id="curSeg"></div></div><button class="iconbtn" id="th" aria-label="Cambiar tema">◐</button></div></div></div><div class="scrim" id="scrim"></div><div class="drawer" id="drw">${buildSide(true)}</div><div id="toasts"></div>`);
 $$('.nav').forEach(n=>{const i=$('.ind',n),go=()=>moveInd(n,'a.on',i,false);requestAnimationFrame(go);window.addEventListener('resize',go)});
 $$('.nav a').forEach(a=>a.onclick=()=>{if(a.dataset.n!=='Módulos')toast('Pantalla ya aprobada: Primer Director')});
 $('#th').onclick=()=>{const r=document.documentElement,d=r.dataset.theme==='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);r.dataset.theme=d?'light':'dark'};
 const o=()=>{$('#drw').classList.toggle('open');$('#scrim').classList.toggle('open')};$('#bg').onclick=o;$('#scrim').onclick=o;
 seg($('#vSeg'),VIEWS,'data',jump);
 seg($('#curSeg'),[['OFF','Apagada'],['MIRROR','Espejo'],['FULL','Completa']],'FULL',v=>{S.cur=v;S.sel=null;S.view='home';S.justDid=null;if(v==='OFF'&&!S.since){}render();setSeg($('#vSeg'),'data')});
}
const boot=()=>{mount();render()};document.readyState==='loading'?document.addEventListener('DOMContentLoaded',boot):boot();
</script>

```
