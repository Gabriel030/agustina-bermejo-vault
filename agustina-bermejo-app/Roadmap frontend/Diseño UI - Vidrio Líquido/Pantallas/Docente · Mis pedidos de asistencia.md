---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Docente · Mis pedidos de asistencia
rol: Docente
archivo original: Docente_MisPedidosDeAsistencia.html
artifact: https://claude.ai/artifact/99n8DPaZp3DC6gLWRiv5Jq
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (usuario, 2026-11-07)
---

# Docente · Mis pedidos de asistencia

Resuelve que el docente no ve el estado de sus `AttendanceChangeRequest` ni el motivo de rechazo (obligatorio, 10 a 500 caracteres). Datos: `GET /me/attendance-change-requests`. Estados: con datos, cargando, vacío, error. Ajustado el 7-nov por decisión del usuario: va dentro de Asistencia, sin ítem de menú propio.

## Decisiones de diseño
- Ubicación: Tabs segmented de primer nivel dentro de Tomar asistencia, **Asistencia | Mis pedidos (N pendientes)**. Persisten también al entrar a una comisión. Es cross-comisión, así que no depende del Select de comisión, y la notificación apunta a `/docente/tomar-asistencia?tab=pedidos`. Alternativa C del ux-advisor (enlace con contador en el header, sin tab) queda como opción si se prefiere menos niveles en móvil.
- Un solo nivel de tabs para los pedidos: se quitaron Todas/Pendientes/Resueltas y el estado se filtra con el filtro Excel de la columna Estado (también en Comisión y Alumno).
- Tabla: Pedido el (orden desc, 10 por página), Comisión, Alumno, Clase del, Cambio pedido, Estado (StatusPill). Fila expandible con "Tu motivo" y "Motivo del rechazo" (fallback "Se rechazó sin motivo registrado"). Card por fila en móvil.
- "Volver a pedir" en el detalle del rechazado lleva al Historial de esa comisión y clase, con banner de retorno ("Pedido #40 rechazado...") y la fila resaltada.
- Prevención de duplicados: en el Historial, la fila con pedido pendiente muestra el tag "Pedido pendiente" y el enlace "Ver pedido #N" (lleva a Mis pedidos con la fila abierta) en lugar de "Pedir modificación". Se eligió enlace y no botón deshabilitado porque un `disabled` no recibe foco y no explica el motivo por teclado.
- Historial de staff: backlog, fuera del mockup (falta `resolvedAt`/`resolvedByName` y endpoint con `status` y paginación).

## Cambios de front necesarios
- `DocenteTomarAsistencia.jsx`: Tabs de primer nivel `asistencia | pedidos` (controlado con `useSearchParams`, hoy es `defaultValue="asistencia"`); el Select de comisión y los 4 tabs actuales quedan dentro de `asistencia`.
- Deep link `?tab=historial&seccion=<type>-<id>&fecha=<ISO>` (hoy `seccionId` es `${type}-${id}` en estado local y `classDate` vive en `TabAsistencia`): pasar comisión, pestaña y fecha a estado controlado desde la URL. Caso borde: clase que ya no admite modificación (p. ej. pasados 10 días): llegar con el motivo visible y sin acción que falle al enviar.
- Nuevo `MisPedidos` (DataTable con `renderExpanded`, filtros `meta.filterable` en Comisión, Alumno y Estado) consumiendo `GET /me/attendance-change-requests`; hook en `useDocenteAsistencia.js`.
- Historial: detectar pedido PENDING por (alumno, comisión, clase) y mostrar tag + "Ver pedido #N".
- Notificación al docente: destino `?tab=pedidos`.
- Sin ítem nuevo en `DocenteLayout.jsx` ni `roleMenu.js`.

## Componentes a usar
GlassCard, PageContainer, DataTable (`renderExpanded`, `pageSize`, `meta.filterable`), ColumnFilter, StatusPill, Tabs segmented, TabCount, Select, EmptyState, Skeleton, sonner.
Componente nuevo: variante informativa de banner (hoy solo danger/ok; el mockup usa accent-soft inline). Posible extensión: `expandLabel` como función.
Resuelto fuera de este mockup: motivo obligatorio al rechazar correcciones (#710/#711).

## Revisión ux-advisor
Primera pasada: aplicado menú propio (luego reemplazado por la decisión del usuario), sin StatCards, fila expandible, fallback sin motivo, sin `requestedByName`, rótulos "Pedido el"/"Clase del". Descartado: botón "ir a la asistencia" por fila e Historial de staff ahora.
Segunda pasada: aplicado contadores ocultos en carga/error, texto accesible "De X a Y", hover que no pisa la fila expandida. Diferido a implementación: error con `DataTable isError/onRetry`, facetas de filtro, "Limpiar filtros", toolbar móvil de DataTable.
Tercera pasada (cambio de ubicación):
- Aplicado: tabs de primer nivel persistentes (antes desaparecían al entrar a la comisión), se eliminó la pantalla-lista de comisiones (en el código real es un Select), etiqueta "Asistencia" en lugar de "Comisiones" (colisionaba con "Mis comisiones"), enlace "Ver pedido #N" en vez de botón deshabilitado, banner que identifica el pedido.
- Pendiente: el contador cuenta pendientes y no lo accionable (3 rechazados vs 1 pendiente en los datos de ejemplo); variante informativa del banner; en móvil quedan Select + 2 tabs + 4 tabs antes del contenido.

## Código fuente
```html
<meta charset="utf-8">
<title>Mis pedidos de asistencia</title>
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
.nav a{display:flex;align-items:center;gap:10px}.nav svg{flex-shrink:0}
.cnt{font-size:11px;font-weight:700;border-radius:99px;padding:1px 7px;margin-left:6px;background:var(--neutral-bg);color:var(--ink-faint)}
.seg button.on .cnt{background:var(--accent-soft);color:var(--accent)}
.xbtn{border:0;background:none;cursor:pointer;width:32px;height:32px;border-radius:9px;display:inline-grid;place-items:center;color:var(--ink-faint)}
.xbtn:hover{background:var(--neutral-bg);color:var(--ink)}.xbtn svg{transition:transform .25s}.xbtn[aria-expanded=true] svg{transform:rotate(90deg)}
tr.exp td{background:color-mix(in oklch,var(--neutral-bg) 45%,transparent);padding:14px 16px}
.exg{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:12px;max-width:820px}
.exg h3{font-family:'Manrope';font-size:10.5px;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint);font-weight:700;margin-bottom:4px}
.exg p{margin:0;line-height:1.5;overflow-wrap:anywhere}
.rej{background:var(--danger-bg);border-radius:12px;padding:10px 12px;grid-column:1/-1}.rej h3{color:var(--danger)}.rej p{color:var(--ink)}
.rej.none p{color:var(--ink-soft);font-style:italic}
.okb{background:var(--success-bg);border-radius:12px;padding:10px 12px;color:var(--success-ink);grid-column:1/-1;font-weight:600;font-size:13px}
.wtb{background:var(--warning-bg);border-radius:12px;padding:10px 12px;color:var(--warning-ink);grid-column:1/-1;font-weight:600;font-size:13px}
.chg{white-space:nowrap}.chg i{font-style:normal;color:var(--ink-faint);margin:0 2px}
.pager{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:10px 14px;border-top:1px solid var(--border);flex-wrap:wrap}
.pg{display:flex;gap:4px}.pg button{border:1px solid transparent;background:none;min-width:30px;height:30px;border-radius:9px;cursor:pointer;font-weight:600;color:var(--ink-soft)}
.pg button.on{background:var(--surface);border-color:var(--border);color:var(--accent)}.pg button[disabled]{opacity:.4;pointer-events:none}
.ths{position:relative}
.banner{align-items:center;justify-content:space-between;flex-wrap:wrap}
.hint{font-size:11.5px;color:var(--ink-faint);font-weight:500;text-transform:none;letter-spacing:0}
.refbox{display:flex;flex-direction:column;gap:12px}
.refrow{display:flex;gap:10px;align-items:center;flex-wrap:wrap;justify-content:space-between;padding:10px 12px;border-radius:12px;background:var(--neutral-bg)}
.sr{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0)}
@media(max-width:767px){.rt td[data-l="Pedido el"]{order:1}.rt td[data-l="Clase del"]{order:2}.rt td[data-l="Comisión"]{order:3}.rt td[data-l="Alumno"]{order:4}.rt td[data-l="Cambio pedido"]{order:5}.rt td[data-l="Estado"]{order:6}.rt td.xc{order:7}.rt{min-width:0!important}.rt tr.r{position:relative;display:grid;grid-template-columns:1fr 1fr;gap:8px 12px;padding:12px 14px}.rt tr.r td{padding:0;min-width:0}.rt tr.r td[data-l="Comisión"],.rt tr.r td[data-l="Alumno"]{grid-column:1/-1}.rt tr.r td[data-l="Comisión"]{padding-right:40px}.rt td.xc{position:absolute;right:6px;top:6px;padding:0}.rt tr.exp{padding:0}.rt tr.exp td{padding:12px 14px}.rt td.num{display:block;width:auto}}
tbody tr.r:has(+tr.exp) td{background:none}tr.exp:hover td{background:color-mix(in oklch,var(--neutral-bg) 45%,transparent)}
.rowa{display:grid;gap:12px;align-items:center;padding:12px 14px;border-radius:14px;background:var(--neutral-bg)}.rowa .nm{font-family:'Sora';font-weight:600;font-size:14px}.rowa .rl{font-size:12px;font-weight:600;margin-top:3px;color:var(--ink-faint)}.rowa.hl{outline:2px solid var(--accent);outline-offset:-2px}
@media(max-width:767px){.rowa{grid-template-columns:minmax(0,1fr)!important}.rowa .row{justify-content:flex-start}}
</style>
<div class="app">
<aside class="side glass dsk" id="sideD"></aside>
<div class="main">
<div class="apptop glass"><button class="iconbtn burger" id="burger" aria-label="Abrir menú">☰</button><b class="hd" style="font-size:14px">Mis pedidos de asistencia</b></div>
<div class="content st" id="view"></div>
</div>
</div>
<div class="scrim" id="scrim"></div><aside class="drawer" id="drawer"><div class="side glass" id="sideM"></div></aside>
<div id="toasts" aria-live="polite"></div>
<div class="glass mock" role="group" aria-label="Controles del mockup"><span class="lbl">Mockup</span>
<div class="seg" id="scSeg"></div><div class="seg" id="stSeg"></div><div class="seg" id="thSeg"></div></div>
<script>
const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const ico={home:'<path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/>',com:'<path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5"/><path d="M4 5.5v15A2.5 2.5 0 0 0 6.5 23H20"/>',as:'<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18"/><path d="M9 13.2l1.7 1.7L14.5 11"/>',req:'<path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/>',out:'<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/>'};
const svg=(p,w=18)=>`<svg width="${w}" height="${w}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${p}</svg>`;
const NAV=[['Inicio','home'],['Mis comisiones','com'],['Tomar asistencia','as']];
function side(){return `<div><div class="brand"><i></i>Agustina Bermejo</div><div class="who">Docente<b>Prof. Marina Fernández</b></div></div><nav class="nav" aria-label="Menú docente"><span class="ind"></span>${NAV.map((n,i)=>`<a href="#" class="${i==2?'on':''}" ${i==2?'aria-current="page"':''}>${svg(ico[n[1]])}${n[0]}</a>`).join('')}</nav><button class="logout navitem" style="display:flex;gap:10px;align-items:center;font-size:14px">${svg(ico.out)}Cerrar sesión</button>`}
function ind(box){const on=$('a.on',box),i=$('.ind',box);if(!on||!i)return;i.style.top=on.offsetTop+'px';i.style.height=on.offsetHeight+'px';i.style.width=on.offsetWidth+'px'}
$('#sideD').innerHTML=side();$('#sideM').innerHTML=side();
const drawer=()=>{$('#drawer').classList.toggle('open');$('#scrim').classList.toggle('open')};
$('#burger').onclick=drawer;$('#scrim').onclick=drawer;$$('#sideM a').forEach(a=>a.onclick=e=>{e.preventDefault();drawer()});
function toast(m,k='ok'){const t=document.createElement('div');t.className='toast '+k;t.textContent=m;$('#toasts').append(t);setTimeout(()=>t.remove(),3500)}
const ST={PRESENT:'Presente',LATE:'Tarde',ABSENT:'Ausente',JUSTIFIED:'Justificada'};
const SP={PENDING:['warning','Pendiente'],APPROVED:['success','Aprobada'],REJECTED:['danger','Rechazada']};
const D=[
{id:41,createdAt:'2026-11-06',classDate:'2026-11-04',sub:'Programación II',sec:'Comisión A',stu:'Valentina Suárez',prev:'ABSENT',req:'PRESENT',status:'PENDING',reason:'Valentina rindió el parcial recuperatorio ese día y quedó mal cargada como ausente.'},
{id:40,createdAt:'2026-11-03',classDate:'2026-10-30',sub:'Bases de Datos',sec:'Comisión B',stu:'Joaquín Benítez',prev:'ABSENT',req:'LATE',status:'REJECTED',rr:'La asistencia ya fue cerrada en el acta del 31/10. Si hay un error, adjuntá el registro del aula virtual y volvé a pedirlo.',reason:'Llegó 20 minutos tarde, no estaba ausente.'},
{id:39,createdAt:'2026-11-03',classDate:'2026-10-29',sub:'Programación II',sec:'Comisión A',stu:'Camila Ferreyra',prev:'LATE',req:'PRESENT',status:'APPROVED',reason:'Llegó en horario, el micrófono del aula marcó mal la hora de ingreso.'},
{id:38,createdAt:'2026-10-30',classDate:'2026-10-28',sub:'Inglés Técnico',sec:'Comisión C',stu:'Mateo Domínguez',prev:'PRESENT',req:'ABSENT',status:'APPROVED',reason:'Se retiró antes de la actividad evaluable, corresponde ausente.'},
{id:37,createdAt:'2026-10-27',classDate:'2026-10-23',sub:'Bases de Datos',sec:'Comisión B',stu:'Lucía Herrera',prev:'ABSENT',req:'PRESENT',status:'REJECTED',rr:'',reason:'Estuvo presente en la clase de consulta.'},
{id:36,createdAt:'2026-10-22',classDate:'2026-10-21',sub:'Programación II',sec:'Comisión A',stu:'Tomás Quiroga',prev:'ABSENT',req:'LATE',status:'APPROVED',reason:'Ingresó a los 15 minutos por un corte de transporte.'},
{id:35,createdAt:'2026-10-16',classDate:'2026-10-14',sub:'Álgebra',sec:'Comisión A',stu:'Sofía Maidana',prev:'LATE',req:'PRESENT',status:'REJECTED',rr:'El cambio no está permitido pasados 10 días de la clase. Consultá con preceptoría si corresponde una excepción.',reason:'Había firmado la planilla en horario.'},
{id:34,createdAt:'2026-10-09',classDate:'2026-10-07',sub:'Inglés Técnico',sec:'Comisión C',stu:'Valentina Suárez',prev:'ABSENT',req:'PRESENT',status:'APPROVED',reason:'Presentó el trabajo oral ese día.'},
{id:33,createdAt:'2026-10-02',classDate:'2026-09-30',sub:'Álgebra',sec:'Comisión A',stu:'Joaquín Benítez',prev:'PRESENT',req:'LATE',status:'APPROVED',reason:'Ingresó pasada la primera hora.'},
{id:32,createdAt:'2026-09-25',classDate:'2026-09-23',sub:'Bases de Datos',sec:'Comisión B',stu:'Camila Ferreyra',prev:'ABSENT',req:'PRESENT',status:'APPROVED',reason:'Error de carga: figuraba en otra comisión.'},
{id:31,createdAt:'2026-09-18',classDate:'2026-09-16',sub:'Programación II',sec:'Comisión A',stu:'Mateo Domínguez',prev:'LATE',req:'ABSENT',status:'REJECTED',rr:'El alumno presentó un comprobante de ingreso a las 19:10. Queda como Tarde.',reason:'No ingresó a clase.'}];
const f=d=>{const x=new Date(d+'T12:00:00');return x.toLocaleDateString('es-AR',{day:'2-digit',month:'short'}).replace('.','')};
const S={view:'data',screen:'ped',page:1,sortDesc:true,open:new Set([40]),fil:{com:null,stu:null,est:null},pop:null,PS:10,ctx:null};
const com=r=>r.sub+' · '+r.sec;
const FK={com:com,stu:x=>x.stu,est:x=>SP[x.status][1]};
function rows(){let r=D.slice();for(const k in FK)if(S.fil[k])r=r.filter(x=>S.fil[k].includes(FK[k](x)));
 return r.sort((a,b)=>S.sortDesc?b.createdAt.localeCompare(a.createdAt)||b.id-a.id:a.createdAt.localeCompare(b.createdAt)||a.id-b.id)}
const pendCount=()=>D.filter(x=>x.status=='PENDING').length;
function th(key,label){const opts=[...new Set(D.map(FK[key]))].sort();const sel=S.fil[key];const act=sel&&sel.length<opts.length;
 return `<th class="ths">${label} <button class="xbtn fbtn ${act?'act':''}" data-f="${key}" aria-label="Filtrar por ${label.toLowerCase()}" aria-expanded="${S.pop==key}" style="width:24px;height:24px">${svg('<path d="M3 5h18l-7 8v6l-4 2v-8z"/>',13)}</button>${S.pop==key?`<div class="pop" role="dialog" aria-label="Filtro ${label}">${opts.map(o=>`<label><input type="checkbox" data-o="${esc(o)}" data-k="${key}" ${(!sel||sel.includes(o))?'checked':''}> ${esc(o)}</label>`).join('')}<div class="row" style="margin-top:6px"><button class="btn ghost" data-all="${key}" style="height:30px">Seleccionar todo</button></div></div>`:''}</th>`}
function detail(r){const [t,l]=SP[r.status];let h=`<div class="exg"><div><h3>Tu motivo</h3><p>${esc(r.reason)}</p></div><div><h3>Pedido #${r.id}</h3><p>${f(r.classDate)} · de ${ST[r.prev]} a ${ST[r.req]}</p></div>`;
 if(r.status=='REJECTED')h+=r.rr?`<div class="rej"><h3>Motivo del rechazo</h3><p>${esc(r.rr)}</p><p style="margin-top:8px"><a class="back" href="#" data-vp="${r.id}">Volver a pedir en Tomar asistencia · clase del ${f(r.classDate)} →</a></p></div>`:`<div class="rej none"><h3>Motivo del rechazo</h3><p>Se rechazó sin motivo registrado. Consultá con preceptoría.</p></div>`;
 else if(r.status=='APPROVED')h+=`<div class="okb">El cambio ya figura en la asistencia de esa clase.</div>`;else h+=`<div class="wtb">Esperando la respuesta de preceptoría.</div>`;
 return h+'</div>'}
function table(rs){const tot=rs.length,pages=Math.max(1,Math.ceil(tot/S.PS));if(S.page>pages)S.page=pages;const p=rs.slice((S.page-1)*S.PS,S.page*S.PS);
 const body=p.map(r=>{const [t,l]=SP[r.status],o=S.open.has(r.id);
 return `<tr class="r"><td data-l="Pedido el" class="num" style="text-align:left">${f(r.createdAt)}</td><td data-l="Comisión"><b>${esc(r.sub)}</b><div class="muted">${esc(r.sec)}</div></td><td data-l="Alumno">${esc(r.stu)}</td><td data-l="Clase del">${f(r.classDate)}</td><td data-l="Cambio pedido" class="chg"><span class="sr">De </span>${ST[r.prev]}<i aria-hidden="true">→</i><span class="sr">a </span>${ST[r.req]}</td><td data-l="Estado"><span class="tag t-${t}">${l}</span></td><td class="xc"><button class="xbtn" data-x="${r.id}" aria-expanded="${o}" aria-label="Ver detalle del pedido de ${esc(r.stu)} del ${f(r.createdAt)}">${svg('<path d="M9 6l6 6-6 6"/>',16)}</button></td></tr>${o?`<tr class="exp"><td colspan="7">${detail(r)}</td></tr>`:''}`}).join('');
 return `<div class="tw"><table class="rt" style="min-width:760px"><thead><tr><th><button class="thb" data-sort>Pedido el ${S.sortDesc?'↓':'↑'}</button></th>${th('com','Comisión')}${th('stu','Alumno')}<th>Clase del</th><th>Cambio pedido</th>${th('est','Estado')}<th><span class="sr">Detalle</span></th></tr></thead><tbody>${body}</tbody></table></div>
 <div class="pager"><span class="muted">Mostrando ${(S.page-1)*S.PS+1}–${Math.min(tot,S.page*S.PS)} de ${tot}</span><div class="pg" role="navigation" aria-label="Paginación"><button data-p="${S.page-1}" ${S.page<=1?'disabled':''} aria-label="Anterior">‹</button>${Array.from({length:pages},(_,i)=>`<button data-p="${i+1}" class="${i+1==S.page?'on':''}">${i+1}</button>`).join('')}<button data-p="${S.page+1}" ${S.page>=pages?'disabled':''} aria-label="Siguiente">›</button></div></div>`}
function emptyBlock(t,d){return `<div class="empty">${svg('<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18"/><path d="M9 13.2l1.7 1.7L14.5 11"/>',30)}<div class="hd">${t}</div><div class="muted">${d}</div></div>`}
function hdr(){const pc=S.view=='data'&&pendCount()?`<span class="cnt">${pendCount()}</span>`:'';return `<div><h1>Tomar asistencia</h1><div class="muted" style="margin-top:2px">Tomá la asistencia y seguí tus pedidos de cambio</div></div><div class="seg" id="pt" role="tablist"><span class="pill"></span><button role="tab" data-sc="hist" class="${S.screen=='hist'?'on':''}" aria-selected="${S.screen=='hist'}">Asistencia</button><button role="tab" data-sc="ped" class="${S.screen=='ped'?'on':''}" aria-selected="${S.screen=='ped'}">Mis pedidos${pc}</button></div>`}
function histView(){const c=S.ctx||D[0];const other={stu:c.stu=='Camila Ferreyra'?'Tomás Quiroga':'Camila Ferreyra',st:'PRESENT'};
 const pend=(stu)=>D.find(x=>x.status=='PENDING'&&x.stu==stu&&x.sub==c.sub&&x.sec==c.sec&&x.classDate==c.classDate);
 const line=(n,st,hi)=>{const p=pend(n);return `<div class="rowa ${hi?'hl':''}" style="grid-template-columns:minmax(0,1fr) auto"><div><div class="nm">${esc(n)}</div><div class="rl">${ST[st]}</div></div><div class="row">${p?`<span class="tag t-warning">Pedido pendiente</span><a class="back" href="#" data-vq="${p.id}">Ver pedido #${p.id}</a>`:'<button class="btn out" data-rq>Pedir modificación</button>'}</div></div>`};
 const opts=[...new Set(D.map(com))];
 return hdr()+`<div class="fld" style="max-width:360px"><label for="sel">Comisión</label><select id="sel">${opts.map(o=>`<option ${o==com(c)?'selected':''}>${esc(o)}</option>`).join('')}</select></div>
 <div class="seg" role="tablist"><span class="pill"></span>${['Asistencia','Historial','Reporte de asistencia','Exportar'].map((t,i)=>`<button role="tab" class="${i==1?'on':''}" aria-selected="${i==1}">${t}</button>`).join('')}</div>
 ${S.ctx?`<div class="banner" style="background:var(--accent-soft)"><span>Pedido #${c.id} rechazado: clase del ${f(c.classDate)}, ${esc(c.stu)}. Podés volver a pedir el cambio.</span><a class="back" href="#" data-sc="ped">Volver a Mis pedidos</a></div>`:''}
 <div class="glass card"><div class="row sp" style="margin-bottom:10px"><h2>Clase del ${f(c.classDate)}</h2><span class="muted">Clase guardada</span></div><div class="col" style="gap:8px">${line(c.stu,c.prev,!!S.ctx)}${line(other.stu,other.st,false)}</div></div>`}
function render(){const v=$('#view');let main;
 if(S.screen=='hist'){v.innerHTML=histView();}
 else{
 if(S.view=='load')main=`<div class="glass card">${Array.from({length:5},()=>'<div class="sk" style="height:46px;margin:10px 0"></div>').join('')}</div>`;
 else if(S.view=='err')main=`<div class="glass card"><div class="banner danger" role="alert"><span>No pudimos cargar tus pedidos. Revisá tu conexión y probá de nuevo.</span><button class="btn out" id="retry">Reintentar</button></div></div>`;
 else if(S.view=='empty')main=`<div class="glass">${emptyBlock('Todavía no pediste ningún cambio','Cuando pidas modificar una asistencia de un día anterior, vas a ver acá el estado y la respuesta de preceptoría.')}</div>`;
 else{const rs=rows();main=`<div class="glass" style="padding:0;overflow:visible">${rs.length?table(rs):emptyBlock('Sin resultados','Probá con otro filtro.')}</div>`}
 v.innerHTML=hdr()+main}
$('#stSeg').innerHTML=[['data','Con datos'],['load','Cargando'],['empty','Vacío'],['err','Error']].map(([k,l])=>`<button class="${S.view==k?'on':''}" data-v="${k}">${l}</button>`).join('');
 $('#scSeg').innerHTML=[['hist','Asistencia · Historial'],['ped','Mis pedidos']].map(([k,l])=>`<button class="${S.screen==k?'on':''}" data-sc="${k}">${l}</button>`).join('');
 requestAnimationFrame(()=>{$$('.seg').forEach(sg=>{const o=sg.querySelector('button.on'),p=sg.querySelector('.pill')||sg.insertBefore(Object.assign(document.createElement('span'),{className:'pill'}),sg.firstChild);if(o){p.style.width=o.offsetWidth+'px';p.style.transform=`translateX(${o.offsetLeft-3}px)`}});ind($('#sideD'))})}
$('#thSeg').innerHTML='<button data-th="light" class="on">Claro</button><button data-th="dark">Oscuro</button>';
document.addEventListener('click',e=>{const t=e.target.closest('[data-v],[data-th],[data-vp],[data-vq],[data-sc],[data-com],[data-rq],[data-x],[data-p],[data-sort],[data-f],[data-all],#retry,#reflink');
 if(!t){if(S.pop&&!e.target.closest('.pop')){S.pop=null;render()}return}
 if(t.dataset.v){S.view=t.dataset.v;S.pop=null}
 else if(t.dataset.th){document.documentElement.dataset.theme=t.dataset.th;$$('#thSeg button').forEach(b=>b.classList.toggle('on',b==t))}
 else if(t.dataset.vp){e.preventDefault();S.ctx=D.find(x=>x.id==+t.dataset.vp);S.screen='hist'}
 else if(t.dataset.vq){e.preventDefault();S.open.add(+t.dataset.vq);S.screen='ped';S.ctx=null}
 else if(t.dataset.sc){e.preventDefault();S.screen=t.dataset.sc;if(S.screen!='hist'||t.closest('#scSeg'))S.ctx=null;S.pop=null}
 else if(t.dataset.com){S.ctx=null;S.screen='hist'}
 else if('rq' in t.dataset){toast('Se abre el diálogo de solicitud (sin cambios)');return}
 else if(t.dataset.x){const i=+t.dataset.x;S.open.has(i)?S.open.delete(i):S.open.add(i)}
 else if(t.dataset.p){S.page=+t.dataset.p}
 else if('sort' in t.dataset){S.sortDesc=!S.sortDesc}
 else if(t.dataset.f){S.pop=S.pop==t.dataset.f?null:t.dataset.f}
 else if(t.dataset.all){S.fil[t.dataset.all]=null;S.page=1}
 else if(t.id=='retry'){S.view='load';render();setTimeout(()=>{S.view='data';render();toast('Pedidos actualizados')},900);return}
 else if(t.id=='reflink'){e.preventDefault();window.scrollTo({top:0,behavior:'smooth'});return}
 render()});
document.addEventListener('change',e=>{const c=e.target;if(!c.dataset.k)return;const k=c.dataset.k,all=[...new Set(D.map(FK[k]))];let s=S.fil[k]||all.slice();s=c.checked?[...new Set([...s,c.dataset.o])]:s.filter(x=>x!=c.dataset.o);S.fil[k]=s.length==all.length?null:s;S.page=1;render()});
document.addEventListener('keydown',e=>{if(e.key=='Escape'&&S.pop){S.pop=null;render()}});
window.addEventListener('resize',()=>render());
render();setTimeout(()=>$('#view').classList.remove('st'),700);
</script>

```
