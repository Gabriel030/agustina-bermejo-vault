---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Padrón de alumnos, legajo y edición
rol: Preceptor, Administrativo y Director
archivo original: StaffPadronDeAlumnos.html
artifact: https://claude.ai/artifact/JWm9Hwv1tmyg71kkHeziai
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (5-nov)
---

# Staff · Padrón de alumnos

Resuelve PAD-01 (paginación y orden en el servidor, contador por pestaña, legajo en la fila), PAD-03 (señales en la fila) y los paquetes P2 (reactivar alumno), P3 (editar datos) y P5 (front de personas) de la spec `28-B D-L3 personas y períodos`. Incluye tres vistas navegables: padrón, legajo (Datos personales) y editar datos. Los controles de rol y estado de la barra inferior son solo del mockup. Responsive 1440 / 390 px, claro y oscuro.

## Decisiones de diseño

- **Tabla propia con orden en la cabecera, sin filtro estilo Excel.** `DataTable` es 100 % cliente: con 50 filas por página el filtro ofrecería solo valores de la página y el orden reordenaría 50 de 342. Las pestañas ya filtran. Deuda explícita: darle a `DataTable` modo servidor (`manualSorting`/`manualPagination`) antes de usarlo en el padrón.
- **Paginación de a 50 (decisión P2 del 5-nov):** `Paginador` existente más el texto "1–50 de N". El contador de universo vive en la pestaña (Activos 342 / Prospectos 18 / Bajas 27). Buscar o cambiar de pestaña vuelve a la página 1; el placeholder dice dentro de qué pestaña busca.
- **Señales:** chips `StatusPill` warning con texto ("Email sin verificar", "Doc. pendiente"), máximo 2 por fila, sin iconos sueltos (en móvil no hay hover). Avatar con iniciales como ancla (con `hasAvatar` va la foto). Sin deuda (facturación pausada).
- **"Alumno en riesgo" NO se muestra** (B4: diferido a LEG-01). Q8 (umbral "cerca del máximo", recomendación 80 % de las inasistencias permitidas o libre) queda pendiente para ese paquete.
- **Motivo de baja (B1):** columna "Motivo" en la pestaña Bajas y campos Motivo/Detalle en el legajo, solo para Director y Administrativo. El Preceptor no ve la columna ni los campos (no hay guion ni celda vacía).
- **Reactivar (P2, S2):** `Dialog` con motivo obligatorio (contador 0/500). Aclara que vuelve sin inscripciones previas y que la facturación no cambia. En el legajo de baja desaparece "Dar de baja" y aparece "Reactivar alumno" (único gradient). El texto de baja pasa a "Se puede revertir reactivando al alumno".
- **Dar de baja** queda deshabilitado de entrada, con la razón visible, si el alumno tiene inscripciones activas (guard existente en el backend).
- **Editar datos (P3, P11, B3):** página propia con "← Volver al legajo", no modal (el sistema reserva el `Dialog` para acciones breves). Cambiar email o documento muestra una tabla Hoy / Nuevo con las consecuencias (email sin verificar y link de verificación; usuario de acceso nuevo y sesiones cerradas) y exige "Confirmo el cambio". Cuentas solo-Google: email deshabilitado con explicación. Errores de DNI y email duplicados con foco al primer campo inválido. Salir con cambios pide confirmar el descarte.
- **Director ve "Nuevo alumno"** (P5 paso 9 de la spec lo habilita).

## Componentes a usar

`PageContainer`, `GlassCard`, `Tabs segmented` + contador (`TabCount`), `Input`, `Table` (`ui/table`) con `SortableColumnHeader` (existe en `components/alumno/`), `StatusPill`, `Paginador` (existente), `EmptyState`, `Skeleton`, `Button` (gradient / outline / destructive), `Dialog`, `Select`, `Textarea`, `Checkbox`, `ChangeDiffTable` (existente, spec P5), `Toast`.

**Componentes nuevos / extensiones:** texto "1–50 de N" junto a `Paginador` (extensión menor); tarjeta de cards por fila a < 768 px (el `DataTable` ya tiene `mobileLayout="cards"`, la tabla a mano debe replicarlo); avatar con iniciales (verificar si ya hay uno en `components/alumno/`).

## Endpoints y huecos de backend

- `GET /students` con `page`/`size`/`sort` y totales por pestaña, `legajo`, `registeredAt`, `withdrawnAt`, `withdrawalReason` (solo Director y Administrativo según B1; la spec P1 paso 11 decía solo Director, hay que cambiar el booleano a `director || administrativo`), `hasAvatar`, `emailVerified`, documentación pendiente (hoy no llega en la lista).
- `POST /students/{id}/reactivate`, `PUT /students/{id}` (P2/P3).
- El historial de baja/reactivación existe en backend (P1) pero no tiene pantalla en este mockup; queda como pregunta abierta.

## Revisión ux-advisor

**Ronda previa (antes de armar):**
- Incorporado: tabla a mano en vez de `DataTable` (cliente) y sin filtro Excel; cards a < 768 px; chips con texto máx. 2 en vez de iconos; contador solo en la pestaña; motivo de baja sin columna para quien no lo ve; página propia para editar; `EmptyState` distinto por pestaña y por búsqueda sin resultados; DNI sin `font-mono`; placeholder que aclara el alcance de la búsqueda.
- Descartado: `Stepper` de 2 pasos en editar (la confirmación cabe en la misma página y la spec P3 pide una checkbox).

**Ronda posterior (mockup terminado):**
- Incorporado: "Dar de baja" deshabilitado con la razón visible en lugar de fallar al confirmar; confirmación de descarte al salir de Editar con cambios; bug del tipo de documento (ahora entra en el diff y se guarda); Escape cierra el diálogo, foco inicial y `aria-labelledby`; filas con `role="link"` y `aria-label`, Enter y Espacio; el pager vuelve al inicio de la lista.
- Descartado: ocultar "Nuevo alumno" al Director (marcado crítico): la spec P5 paso 9 lo habilita explícitamente, hoy lo bloquea `PadronAlumnos.jsx:116`; quitar Nombre y Estado del legajo por redundancia (se mantiene el espejo del `DatosPersonalesTab` real); estados de error en reset/baja/reactivar (el mockup muestra el camino feliz; los errores de API siguen el patrón de toasts `bad` ya definido); mover la live region del contador (detalle de implementación).

## Verificado y no verificado

Verificado en navegador: 1440 y 390 px, claro y oscuro (padrón, bajas con Director, legajo de baja, diálogo de reactivación, editar con diff); flujo completo por script (baja bloqueada, descarte, DNI duplicado, confirmación obligatoria, guardado con email nuevo, búsqueda, columna Motivo oculta para Preceptor); sin errores de consola; sin scroll horizontal a 390 px. No verificado: lectores de pantalla, navegación por teclado completa, estados loading/error/vacío a 390 px en oscuro, Safari/Firefox.

## Código fuente

```html
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Padrón de alumnos</title>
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

.dng{background:var(--surface);border-color:var(--danger);color:var(--danger)}.dng:hover{background:var(--danger-bg)}
.srch{position:relative}.srch input{padding-left:34px;height:40px}.sico{position:absolute;left:12px;top:50%;transform:translateY(-50%);color:var(--ink-faint);font-size:16px;pointer-events:none}
.cnt{display:inline-block;min-width:22px;padding:1px 7px;margin-left:6px;border-radius:99px;background:var(--neutral-bg);color:var(--ink-soft);font-size:11px;font-weight:700;font-variant-numeric:tabular-nums}
.seg button.on .cnt{background:var(--accent-soft);color:var(--accent)}
.pt{table-layout:auto}.pt th{background:transparent}.pt td{height:56px;padding:8px 12px}
.pt tbody tr:hover td{background:var(--accent-soft)}.pt tr.click:focus-visible{outline:2px solid var(--accent);outline-offset:-2px}
.who2{display:flex;align-items:center;gap:12px;min-width:0}.col2{display:flex;flex-direction:column;gap:2px;min-width:0}.nm{font-weight:600;font-size:14px}
.av{width:34px;height:34px;border-radius:50%;flex-shrink:0;display:grid;place-items:center;background:var(--accent-soft);color:var(--accent);font-family:'Sora';font-weight:600;font-size:12px}
.chips{display:flex;flex-wrap:wrap;gap:6px}.c-dni,.c-alta{white-space:nowrap;font-variant-numeric:tabular-nums;color:var(--ink-soft)}.c-chev{width:28px;color:var(--ink-faint);font-size:20px;text-align:right}
tr.click:hover .c-chev{color:var(--accent)}
.thb .ar{font-size:9px;opacity:.7}
.pgbar{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;padding-top:12px;border-top:1px solid var(--border)}
.pager{display:flex;align-items:center;gap:12px}.pager button{border:1px solid var(--border);background:var(--surface);border-radius:8px;padding:6px 12px;font-size:12.5px;font-weight:600;cursor:pointer}.pager button[disabled]{opacity:.4;cursor:default}
.empty .eico{font-size:28px;color:var(--ink-faint)}
.grid3{display:grid;grid-template-columns:repeat(auto-fill,minmax(230px,1fr));gap:16px}
.sec{font-family:'Manrope';font-size:11px;font-weight:700;letter-spacing:.07em;text-transform:uppercase;color:var(--ink-faint)}
.hint{font-size:12px;color:var(--ink-faint)}.fld input.bad{border-color:var(--danger)}.fld input:disabled{opacity:.6;cursor:not-allowed}
.dlist,.alist{display:flex;flex-direction:column;border:1px solid var(--border);border-radius:12px}.drow,.arow{display:flex;align-items:center;justify-content:space-between;gap:16px;padding:12px 14px}.drow+.drow,.arow+.arow{border-top:1px solid var(--border)}
.banner.warn{background:var(--warning-bg);color:var(--warning-ink)}
.note-card{border:1px solid var(--border);border-radius:12px;padding:14px 16px;background:var(--neutral-bg)}
.diff{width:100%}.diff th,.diff td{padding:8px 10px;font-size:13px;text-align:left}.diff th{position:static;background:transparent}
.cons{margin:0;padding-left:18px;font-size:13px;color:var(--ink-soft);line-height:1.6}
.chk{display:flex;gap:8px;align-items:center;font-weight:600;cursor:pointer}.chk input{width:18px;height:18px}
.tw{overflow-x:auto}
@media(max-width:767px){
 .pt thead{display:none}.pt,.pt tbody{display:block}
 .pt tr{display:grid;grid-template-columns:minmax(0,1fr) 120px;grid-template-areas:"al chev" "dni alta" "est est";gap:6px 12px;padding:12px 4px;border-top:1px solid var(--border)}
 .pt td{display:block;border:0;padding:0;height:auto}.pt tbody tr:hover td{background:none}.pt tr.click:hover{background:var(--accent-soft)}
 .c-al{grid-area:al}.c-chev{grid-area:chev;align-self:center}.c-dni{grid-area:dni;font-size:12.5px}.c-alta{grid-area:alta;font-size:12.5px;text-align:right}.c-est{grid-area:est}.c-est:empty,.c-est .chips:empty{display:none}
 .c-dni::before{content:'DNI ';color:var(--ink-faint)}.c-alta::before{content:'Alta ';color:var(--ink-faint)}
 .arow{flex-direction:column;align-items:stretch}.arow .btn{justify-content:center;height:44px}
 .btn{min-height:40px}.pgbar{justify-content:center}.mock .lbl:nth-of-type(2){display:none}
 .dlg .row{flex-wrap:wrap}.dlg .btn{flex:1;justify-content:center;height:44px}
 .c-alta.bj::before{content:'Baja '}
}

input[type=tel],input[type=date]{background:var(--surface);border:1px solid var(--border);border-radius:10px;padding:8px 11px;width:100%;min-width:0}select:disabled,input:disabled{opacity:.6}
.col2 .muted{overflow:hidden;text-overflow:ellipsis;white-space:nowrap;max-width:100%}.col2{max-width:100%}.who2{min-width:0}.c-al{max-width:340px}
@media(max-width:767px){.seg.full button{padding:7px 8px;font-size:12.5px}.cnt{min-width:0;padding:1px 6px;margin-left:4px}.c-al{max-width:none}}

@media(max-width:767px){.pt td{min-width:0}.pt{width:100%}.pt tr{width:100%}}
@media(max-width:767px){.c-chev{text-align:right}}
</style>
<script>
const ROLES={Preceptor:{user:'Paula Roldán',nav:['Inicio','Alumnos','Oferta académica','Mesas de examen','Solicitudes de asistencia','Períodos']},Administrativo:{user:'Marcos Díaz',nav:['Inicio','Alumnos','Personal','Facturación','Descuentos','Recordatorios de pago','Emisión mensual','Aprobaciones','Financiero','Constancias','Solicitudes de asistencia','Banco de materias']},Director:{user:'Laura Bermejo',nav:['Inicio','Alumnos','Personal','Aprobaciones','Banco de materias','Esquemas de evaluación','Facturación','Descuentos','Recordatorios de pago','Emisión mensual','Financiero']}};
const STATES=[['data','Con datos'],['loading','Cargando'],['empty','Pestaña vacía'],['error','Error']];
const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
function toast(m,k='ok'){const t=document.createElement('div');t.className='toast '+k;t.textContent=m;$('#toasts').append(t);setTimeout(()=>t.remove(),3800)}
function tag(t,x,title){return `<span class="tag t-${t}"${title?` title="${esc(title)}"`:''}>${x}</span>`}
function sk(n,h){return Array.from({length:n},()=>`<div class="sk" style="height:${h||18}px;margin:12px 0"></div>`).join('')}
function moveInd(box,sel,ind,horizontal){const on=$(sel,box);if(!on)return;if(horizontal&&box.scrollWidth>box.clientWidth+2){box.scrollLeft=on.offsetLeft-(box.clientWidth-on.offsetWidth)/2}if(horizontal){ind.style.width=on.offsetWidth+'px';ind.style.transform=`translateX(${on.offsetLeft}px)`}else{ind.style.width=on.offsetWidth+'px';ind.style.height=on.offsetHeight+'px';ind.style.transform=`translateY(${on.offsetTop}px)`}}
function seg(el,items,cur,cb){el.classList.add('seg');el.innerHTML='<span class="pill"></span>'+items.map(([v,l])=>`<button data-v="${v}" class="${v===cur?'on':''}">${l}</button>`).join('');const p=$('.pill',el),go=()=>moveInd(el,'button.on',p,true);requestAnimationFrame(go);$$('button',el).forEach(b=>b.onclick=()=>{$$('button',el).forEach(x=>x.classList.toggle('on',x===b));go();cb(b.dataset.v)});window.addEventListener('resize',go);return go}

const FIRST=['Valentina','Mateo','Camila','Lucas','Sofía','Julián','Martina','Tomás','Lucía','Franco','Agustina','Nicolás','Emilia','Bruno','Julieta','Santiago','Carolina','Joaquín','Florencia','Ignacio','Delfina','Gonzalo','Renata','Facundo','Abril','Maximiliano','Brenda','Ezequiel','Milagros'];
const LAST=['Suárez','Fernández','Ortiz','Gómez','Romero','Díaz','Acosta','Benítez','Molina','Herrera','Peralta','Ríos','Castro','Medina','Aguirre','Sosa','Luna','Paz','Ledesma','Cabrera','Ibarra','Vera','Navarro','Figueroa','Correa','Quiroga','Villalba','Moreno','Giménez','Rojas','Domínguez'];
const REASON={ABANDONO:'Abandono',CAMBIO_CARRERA:'Cambio de carrera',OTRO:'Otro'};
const TODAY=new Date(2026,10,5),PER=50;
const fmt=d=>d.toLocaleDateString('es-AR',{day:'2-digit',month:'2-digit',year:'numeric'});
const dAgo=n=>{const d=new Date(TODAY);d.setDate(d.getDate()-n);return d};
function ago(n){if(n<1)return'hoy';if(n<60)return`hace ${n} días`;if(n<365){const m=Math.round(n/30);return`hace ${m} ${m===1?'mes':'meses'}`}const y=Math.floor(n/365);return`hace ${y} ${y===1?'año':'años'}`}
const slug=s=>s.normalize('NFD').replace(/[̀-ͯ]/g,'').toLowerCase();
const STU=[];
function mk(kind,i,o={}){const n=STU.length+1,fn=FIRST[(i*7)%29],ln=LAST[(i*11+3)%31];
 const s={id:n,kind,fn,ln,leg:kind==='prospect'?null:'A-'+(2200+i),dni:String(27000000+(i*7919)%16000000),days:(i*37)%700+2,emailOk:kind==='prospect'?i%2===0:i%7!==0,doc:i%9===4?'Falta analítico':(i%23===5?'Falta DNI dorso':null),enr:i%3===0,google:false,sex:i%2?'F':'M',nat:'Argentina',phone:'+54 341 '+(5000000+(i*137)%900000),birth:`${1990+i%14}-${String(1+i%12).padStart(2,'0')}-${String(1+i%27).padStart(2,'0')}`,street:'Mitre',num:String(100+i*3%900),floor:'',city:'Rosario',state:'Santa Fe',zip:'2000',wd:null,reason:null,detail:null};
 if(kind==='prospect'){s.doc=i%3?'Falta analítico':'Falta DNI dorso';s.days=i*3%40+1}
 if(kind==='withdrawn'){s.wd=(i*29)%300+3;s.days=s.wd+120+(i*13)%400;s.reason=['ABANDONO','CAMBIO_CARRERA','OTRO'][i%3];s.detail=['No pudo sostener los horarios de cursada.','Se pasó a Licenciatura en otra institución.','Mudanza a otra provincia.'][i%3];s.enr=false;s.doc=null}
 s.email=slug(fn+'.'+ln)+(n%5===0?n:'')+'@mail.com';Object.assign(s,o);STU.push(s);return s}
mk('active',0,{fn:'Valentina',ln:'Suárez',leg:'A-2200',dni:'38456123',emailOk:false,doc:'Falta analítico',enr:false,days:41,email:'valentina.suarez@mail.com'});
mk('active',1,{fn:'Camila',ln:'Ortiz',leg:'A-2201',dni:'40220115',google:true,emailOk:true,doc:null,enr:true,days:210,email:'camila.ortiz@gmail.com'});
mk('withdrawn',2,{fn:'Matías',ln:'Benítez',leg:'A-1987',dni:'36909877',wd:12,days:530,reason:'ABANDONO',detail:'No pudo sostener los horarios de cursada.',email:'matias.benitez@mail.com'});
mk('active',3,{fn:'Lucas',ln:'Gómez',leg:'A-2203',dni:'30111222',emailOk:true,doc:null,enr:true,days:600,email:'lucas.gomez@mail.com'});
for(let i=4;i<343;i++)mk('active',i);
for(let i=1;i<=18;i++)mk('prospect',400+i);
for(let i=1;i<=26;i++)mk('withdrawn',500+i);
const KIND={activos:'active',prospectos:'prospect',bajas:'withdrawn'};
const TABS=[['activos','Activos'],['prospectos','Prospectos'],['bajas','Bajas']];
const tabCount=t=>STU.filter(s=>s.kind===KIND[t]).length;

let ROLE='Preceptor',STATE='data',VIEW='padron',CUR=1,TABP='activos',Q='',PAGE=1,SORT={k:'name',d:1},DIRTY=false,ACTIVE_NAV='Alumnos';
const canReason=()=>ROLE!=='Preceptor',canEdit=()=>ROLE!=='Preceptor',canReset=()=>ROLE!=='Director';
const nm=s=>`${s.ln}, ${s.fn}`,ini=s=>(s.fn[0]+s.ln[0]).toUpperCase(),fdni=d=>d.replace(/\B(?=(\d{3})+(?!\d))/g,'.');
const find=id=>STU.find(s=>s.id===id);

function buildSide(isDrawer){const r=ROLES[ROLE];const nav=r.nav.map(n=>`<a class="${n===ACTIVE_NAV?'on':''}" data-n="${esc(n)}">${n}</a>`).join('');return `<aside class="side glass ${isDrawer?'':'dsk'}"><div><div class="brand"><i></i>Instituto</div><div class="who">${ROLE}<b>${r.user}</b></div></div><nav class="nav"><span class="ind"></span>${nav}</nav><button class="logout">Cerrar sesión</button></aside>`}
function mountSide(){$('#sideDsk').innerHTML=buildSide();$('#drw').innerHTML=buildSide(true);$$('.nav').forEach(n=>{const i=$('.ind',n),go=()=>moveInd(n,'a.on',i,false);requestAnimationFrame(go);window.addEventListener('resize',go);$$('a',n).forEach(a=>a.onclick=()=>{if(a.dataset.n==='Alumnos'){VIEW='padron';render();closeDrawer()}else{toast('«'+a.dataset.n+'» no es parte de este mockup.')}})})}
function closeDrawer(){$('#drw').classList.remove('open');$('#scrim').classList.remove('open')}
function mountShell(){document.body.insertAdjacentHTML('afterbegin',`<div class="app"><div id="sideDsk" style="display:contents"></div><div class="main"><div class="glass apptop"><button class="iconbtn burger" id="bg" aria-label="Menú">☰</button><div class="brand"><i></i>Instituto</div></div><main class="content" id="view"></main></div></div><div class="glass mock" title="Controles solo del mockup, no forman parte de la pantalla"><span class="lbl">Solo mockup · Rol</span><div id="roleSeg"></div><span class="lbl">Estado</span><div id="stSeg"></div><button class="iconbtn" id="th" aria-label="Cambiar tema" style="width:28px;height:28px">◐</button></div><div class="scrim" id="scrim"></div><div class="drawer" id="drw"></div><div class="ov" id="ov"></div><div id="toasts"></div>`);
 mountSide();
 $('#th').onclick=()=>{const r=document.documentElement,d=r.dataset.theme==='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);r.dataset.theme=d?'light':'dark'};
 const o=()=>{$('#drw').classList.toggle('open');$('#scrim').classList.toggle('open')};$('#bg').onclick=o;$('#scrim').onclick=o;
 seg($('#roleSeg'),Object.keys(ROLES).map(r=>[r,r]),ROLE,v=>{ROLE=v;mountSide();render()});
 seg($('#stSeg'),STATES,STATE,v=>{STATE=v;if(VIEW==='padron')drawList()})}

function render(){window.scrollTo(0,0);({padron:drawPadron,legajo:drawLegajo,editar:drawEditar})[VIEW]()}
function go(v,id){VIEW=v;if(id)CUR=id;render()}

/* PADRON */
function filtered(){const q=slug(Q.trim());let a=STU.filter(s=>s.kind===KIND[TABP]);if(q)a=a.filter(s=>slug(nm(s)+' '+s.fn+' '+ln0(s)+' '+s.dni+' '+(s.leg||'')).includes(q));
 const k=SORT.k;a=[...a].sort((x,y)=>{let r=k==='name'?nm(x).localeCompare(nm(y),'es'):(TABP==='bajas'?x.wd-y.wd:x.days-y.days);return r*SORT.d});return a}
const ln0=s=>s.ln;
function chips(s){const c=[];if(!s.emailOk)c.push(tag('warning','Email sin verificar','El alumno no confirmó su email'));if(s.doc)c.push(tag('warning','Doc. pendiente',s.doc));return c.slice(0,2).join('')}
function rowHtml(s){const bj=TABP==='bajas';let est='';if(bj){est=canReason()?`<td class="c-est"><span class="muted rs">${REASON[s.reason]}</span></td>`:''}else est=`<td class="c-est"><div class="chips">${chips(s)}</div></td>`;
 const altaTxt=bj?`<span title="Baja ${fmt(dAgo(s.wd))}">${ago(s.wd)}</span>`:`<span title="${fmt(dAgo(s.days))}">${ago(s.days)}</span>`;
 return `<tr class="click" tabindex="0" role="link" aria-label="Abrir legajo de ${esc(nm(s))}" data-id="${s.id}"><td class="c-al"><div class="who2"><span class="av" aria-hidden="true">${ini(s)}</span><div class="col2"><b class="nm">${esc(nm(s))}</b><span class="muted">${s.leg?'Legajo '+s.leg:'Sin legajo'} · ${esc(s.email)}</span></div></div></td><td class="c-dni">${fdni(s.dni)}</td><td class="c-alta${bj?' bj':''}">${altaTxt}</td>${est}<td class="c-chev" aria-hidden="true">›</td></tr>`}
function sortBtn(k,l){const on=SORT.k===k;return `<button class="thb" data-sort="${k}">${l} <span class="ar">${on?(SORT.d===1?'▲':'▼'):'↕'}</span></button>`}
function drawPadron(){ACTIVE_NAV='Alumnos';$$('.nav a').forEach(a=>a.classList.toggle('on',a.dataset.n==='Alumnos'));$$('.nav').forEach(n=>moveInd(n,'a.on',$('.ind',n),false));
 $('#view').innerHTML=`<div class="row sp"><h1>Padrón de alumnos</h1><button class="btn grad" id="newBtn">Nuevo alumno</button></div>
 <section class="glass card col"><div class="srch"><span class="sico" aria-hidden="true">⌕</span><input id="q" type="text" autocomplete="off" value="${esc(Q)}" aria-label="Buscar alumno"></div><div id="tabs"></div><div id="listBox" class="st"></div></section>`;
 $('#newBtn').onclick=()=>toast('El alta de alumno no es parte de este mockup.');
 $('#q').oninput=e=>{Q=e.target.value;PAGE=1;drawList()};
 seg($('#tabs'),TABS.map(([v,l])=>[v,`${l} <span class="cnt" id="cnt-${v}">${tabCount(v)}</span>`]),TABP,v=>{TABP=v;PAGE=1;SORT={k:'name',d:1};drawList()});$('#tabs').classList.add('full');drawList()}
function drawList(){const box=$('#listBox');if(!box)return;const tl=TABS.find(t=>t[0]===TABP)[1];$('#q').placeholder=`Buscar en ${tl} por nombre, DNI o legajo…`;TABS.forEach(([v])=>{const c=$('#cnt-'+v);if(c)c.textContent=tabCount(v)});
 if(STATE==='loading'){box.innerHTML=sk(6,40);return}
 if(STATE==='error'){box.innerHTML=`<div class="banner danger" role="alert"><span>No pudimos cargar el padrón. Revisá tu conexión e intentá de nuevo.</span><button class="btn out" id="retry" style="margin-left:auto">Reintentar</button></div>`;$('#retry').onclick=()=>{STATE='data';seg0();drawList()};return}
 if(STATE==='empty'){const m={activos:['Todavía no hay alumnos activos','Los alumnos aparecen acá cuando confirman su alta.'],prospectos:['No hay prospectos pendientes','Quienes inician el alta y no la terminan aparecen en esta pestaña.'],bajas:['No hay alumnos dados de baja','Cuando des de baja a un alumno vas a verlo acá, con el motivo.']}[TABP];box.innerHTML=`<div class="empty"><span class="eico" aria-hidden="true">◌</span><div class="hd">${m[0]}</div><div class="muted">${m[1]}</div></div>`;return}
 const all=filtered(),n=all.length,pages=Math.max(1,Math.ceil(n/PER));if(PAGE>pages)PAGE=pages;
 if(!n){box.innerHTML=`<div class="empty"><span class="eico" aria-hidden="true">⌕</span><div class="hd">Sin resultados para «${esc(Q)}»</div><div class="muted">Revisá el nombre, el DNI o el legajo. La búsqueda se hace dentro de ${tl}.</div><button class="btn out" id="clr">Limpiar búsqueda</button></div>`;$('#clr').onclick=()=>{Q='';$('#q').value='';drawList()};return}
 const a=(PAGE-1)*PER,b=Math.min(n,a+PER),rows=all.slice(a,b).map(rowHtml).join('');
 
 box.innerHTML=`<div class="tw"><table class="pt"><thead><tr><th aria-sort="${SORT.k==='name'?(SORT.d===1?'ascending':'descending'):'none'}">${sortBtn('name','Alumno')}</th><th>DNI</th><th aria-sort="${SORT.k==='alta'?(SORT.d===1?'ascending':'descending'):'none'}">${sortBtn('alta',TABP==='bajas'?'Baja':'Alta')}</th>${TABP==='bajas'?(canReason()?'<th>Motivo</th>':''):'<th>Señales</th>'}<th></th></tr></thead><tbody>${rows}</tbody></table></div>
 <div class="pgbar"><span class="muted" aria-live="polite">${a+1}–${b} de ${n}</span><div class="pager"><button id="pp" ${PAGE<=1?'disabled':''}>← Anterior</button><span class="muted">Página ${PAGE} de ${pages}</span><button id="pn" ${PAGE>=pages?'disabled':''}>Siguiente →</button></div></div>`;
 $$('[data-sort]',box).forEach(x=>x.onclick=()=>{const k=x.dataset.sort;SORT=SORT.k===k?{k,d:-SORT.d}:{k,d:1};PAGE=1;drawList()});
 $$('tr.click',box).forEach(r=>{const o=()=>go('legajo',+r.dataset.id);r.onclick=o;r.onkeydown=e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();o()}}});
 $('#pp').onclick=()=>{PAGE--;drawList();box.scrollIntoView({block:'start'})};$('#pn').onclick=()=>{PAGE++;drawList();box.scrollIntoView({block:'start'})}}
function seg0(){const p=$('#stSeg');$$('button',p).forEach(x=>x.classList.toggle('on',x.dataset.v==='data'));const on=$('button.on',p);if(on){$('.pill',p).style.transform=`translateX(${on.offsetLeft}px)`;$('.pill',p).style.width=on.offsetWidth+'px'}}

/* LEGAJO */
function campo(l,v,extra,wide){if(!v)return'';return `<div class="fld"${wide?' style="grid-column:1/-1"':''}><label>${l}</label><input type="text" readonly value="${esc(v)}">${extra||''}</div>`}
function secc(t,inner){return `<div class="col"><h3 class="sec">${t}</h3><div class="grid3">${inner}</div></div>`}
function drawLegajo(){const s=find(CUR),w=s.kind==='withdrawn';ACTIVE_NAV='Alumnos';
 const addr=[s.street+' '+s.num,s.city,s.state].join(', ');
 const baja=w?secc('Información de baja',campo('Fecha de baja',fmt(dAgo(s.wd)))+(canReason()?campo('Motivo',REASON[s.reason])+campo('Detalle',s.detail,'',1):'')):'';
 const docs=[['DNI frente',true],['DNI dorso',s.doc!=='Falta DNI dorso'],['Analítico secundario',s.doc!=='Falta analítico']].map(([l,ok])=>`<div class="drow"><span>${l}</span>${ok?`<span class="muted">${fmt(dAgo(s.days-3>0?s.days-3:0))}</span>`:tag('warning','Pendiente')}</div>`).join('');
 let acts='';
 if(canReset())acts+=actRow('Resetear contraseña','Envía un link de recuperación al email del alumno.','<button class="btn out" data-a="reset">Resetear contraseña</button>');
 if(canEdit()&&!w)acts+=actRow('Editar datos','Corregí nombre, contacto, documento o domicilio.','<button class="btn out" data-a="edit">Editar datos</button>');
 if(canEdit()&&!w)acts+=actRow('Dar de baja',s.enr?'No se puede dar de baja: tiene inscripciones activas. Dalo de baja de esas cursadas primero.':'Marca al alumno como dado de baja. Se puede revertir reactivando al alumno.',`<button class="btn dng" data-a="baja" ${s.enr?'disabled aria-disabled="true"':''}>Dar de baja</button>`);
 if(canEdit()&&w)acts+=actRow('Reactivar alumno','Vuelve como alumno activo, sin inscripciones previas. La facturación no cambia.','<button class="btn grad" data-a="react">Reactivar alumno</button>');
 $('#view').innerHTML=`<a class="back" id="bk">← Volver al padrón</a>
 <div class="row sp"><div class="col" style="gap:4px"><h1>${esc(nm(s))}</h1><span class="muted">${s.leg?'Legajo '+s.leg:'Prospecto sin legajo'} · DNI ${fdni(s.dni)}</span></div>${w?tag('neutral','Dado de baja'):s.kind==='prospect'?tag('accent','Prospecto'):tag('success','Activo')}</div>
 <section class="glass card col" style="gap:20px"><div id="ltabs"></div>
 ${(!s.emailOk&&!w)?`<div class="banner warn" role="status"><span>El email <b>${esc(s.email)}</b> todavía no fue verificado. El alumno no recibe avisos hasta confirmarlo.</span></div>`:''}
 ${secc('Información personal',campo('Nombre',s.fn+' '+s.ln)+campo('Legajo',s.leg)+campo('DNI',fdni(s.dni))+campo('Fecha de nacimiento',fmt(new Date(s.birth+'T12:00')))+campo('Sexo / Género',s.sex==='F'?'Femenino':'Masculino')+campo('Nacionalidad',s.nat)+campo('Teléfono',s.phone)+campo('Email',s.email,s.emailOk?'':'<span class="hint">Sin verificar</span>')+campo('Usuario',s.dni)+campo('Estado',w?'Dado de baja':'Activo')+campo('Fecha de alta',fmt(dAgo(s.days))))}
 ${secc('Domicilio',campo('Dirección',addr)+campo('Código postal',s.zip))}
 ${baja}
 <div class="col"><h3 class="sec">Documentos</h3><div class="dlist">${docs}</div></div>
 ${acts?`<div class="col"><h3 class="sec">Acciones</h3><div class="alist">${acts}</div></div>`:''}</section>`;
 $('#bk').onclick=()=>go('padron');
 seg($('#ltabs'),[['d','Datos personales'],['a','Académico'],['e','Evaluación'],['f','Financiero']],'d',v=>{if(v!=='d'){toast('Esa pestaña tiene su propio mockup.');}});$('#ltabs').classList.add('full');
 $$('[data-a]').forEach(b=>b.onclick=()=>({reset:()=>toast('Enviamos el link de recuperación a '+s.email+'.'),edit:()=>go('editar'),baja:openBaja,react:openReact})[b.dataset.a]())}
function actRow(t,d,btn){return `<div class="arow"><div class="col" style="gap:2px"><b>${t}</b><span class="muted">${d}</span></div>${btn}</div>`}
function openDlg(html){const ov=$('#ov');ov.innerHTML=`<div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dT">${html}</div>`;$('h2',ov).id='dT';ov.classList.add('open');ov.onclick=e=>{if(e.target===ov)closeDlg()};const f=$('select,textarea',ov);if(f)f.focus();return ov}
document.addEventListener('keydown',e=>{if(e.key==='Escape')closeDlg()});
function closeDlg(){$('#ov').classList.remove('open')}
function openBaja(){const s=find(CUR);openDlg(`<h2>Dar de baja al alumno</h2><div class="muted">${esc(nm(s))} pasa a la pestaña Bajas. Se puede revertir reactivando al alumno.</div><div id="dErr"></div><div class="fld"><label for="bR">Motivo *</label><select id="bR"><option value="">Seleccioná un motivo</option>${Object.entries(REASON).map(([k,v])=>`<option value="${k}">${v}</option>`).join('')}</select></div><div class="fld"><label for="bD">Detalle (opcional)</label><textarea id="bD" rows="3" placeholder="Información adicional sobre la baja…"></textarea></div><div class="row" style="justify-content:flex-end"><button class="btn out" id="dX">Cancelar</button><button class="btn dng" id="dOk" disabled>Confirmar baja</button></div>`);
 $('#bR').onchange=e=>$('#dOk').disabled=!e.target.value;$('#dX').onclick=closeDlg;
 $('#dOk').onclick=()=>{
  s.kind='withdrawn';s.wd=0;s.reason=$('#bR').value;s.detail=$('#bD').value.trim()||'Sin detalle.';closeDlg();toast('Alumno dado de baja.');drawLegajo()}}
function openReact(){const s=find(CUR);openDlg(`<h2>Reactivar a ${esc(s.fn+' '+s.ln)}</h2><div class="muted">Vuelve como alumno activo, sin inscripciones previas ni cambios en la facturación. Entra con su contraseña actual o usa «Olvidé mi contraseña».</div><div class="fld"><label for="rR">Motivo de la reactivación *</label><textarea id="rR" rows="3" maxlength="500" placeholder="Ej.: Retomó los estudios y se reinscribe en marzo."></textarea><span class="hint" id="rC">0 / 500</span></div><div class="row" style="justify-content:flex-end"><button class="btn out" id="dX">Cancelar</button><button class="btn grad" id="dOk" disabled>Confirmar reactivación</button></div>`);
 $('#rR').oninput=e=>{const v=e.target.value.trim();$('#rC').textContent=e.target.value.length+' / 500';$('#dOk').disabled=!v};$('#dX').onclick=closeDlg;
 $('#dOk').onclick=()=>{s.kind='active';s.wd=null;s.reason=null;s.detail=null;s.enr=false;closeDlg();toast('Alumno reactivado. Ya figura en Activos.');drawLegajo()}}

/* EDITAR */
const ED=['fn','ln','sex','nat','phone','birth','dt','dni','email','street','num','city','state','zip'];
function drawEditar(){const s=find(CUR);ACTIVE_NAV='Alumnos';
 const v={fn:s.fn,ln:s.ln,sex:s.sex,nat:s.nat,phone:s.phone,birth:s.birth,dt:s.dt||'DNI',dni:s.dni,email:s.email,street:s.street,num:s.num,city:s.city,state:s.state,zip:s.zip};
 const inp=(k,l,o={})=>`<div class="fld ${o.w||''}"><label for="e-${k}">${l}${o.req?' *':''}</label><input id="e-${k}" type="${o.t||'text'}" value="${esc(v[k])}" ${o.dis?'disabled':''} ${o.im?`inputmode="${o.im}"`:''}><span class="err" id="er-${k}" role="alert"></span>${o.h?`<span class="hint">${o.h}</span>`:''}</div>`;
 $('#view').innerHTML=`<a class="back" id="bk">← Volver al legajo</a>
 <div class="col" style="gap:4px"><h1>Editar datos</h1><span class="muted">${esc(nm(s))} · ${s.leg?'Legajo '+s.leg:''}</span></div>
 <form class="glass card col" id="frm" style="gap:22px" novalidate>
 <div class="col"><h3 class="sec">Información personal</h3><div class="grid3">${inp('fn','Nombre',{req:1})}${inp('ln','Apellido',{req:1})}${inp('birth','Fecha de nacimiento',{t:'date'})}
 <div class="fld"><label for="e-sex">Sexo / Género</label><select id="e-sex"><option value="F" ${v.sex==='F'?'selected':''}>Femenino</option><option value="M" ${v.sex==='M'?'selected':''}>Masculino</option><option value="X">Otro</option></select></div>${inp('nat','Nacionalidad')}${inp('phone','Teléfono',{t:'tel'})}</div></div>
 <div class="col"><h3 class="sec">Documento y contacto</h3><div class="grid3"><div class="fld"><label for="e-dt">Tipo de documento</label><select id="e-dt"><option ${v.dt==='DNI'?'selected':''}>DNI</option><option ${v.dt==='Pasaporte'?'selected':''}>Pasaporte</option></select></div>${inp('dni','Número de documento',{req:1,im:'numeric'})}
 ${inp('email','Email',{req:1,t:'email',dis:s.google,h:s.google?'Esta cuenta ingresa con Google. El alumno gestiona su email desde su cuenta de Google.':''})}</div></div>
 <div class="col"><h3 class="sec">Domicilio</h3><div class="grid3">${inp('street','Calle')}${inp('num','Número')}${inp('city','Ciudad')}${inp('state','Provincia')}${inp('zip','Código postal')}</div></div>
 <div id="sens"></div>
 <div class="row sp" style="justify-content:flex-end"><span class="muted" id="sv" style="margin-right:auto"></span><button type="button" class="btn out" id="cx">Cancelar</button><button type="submit" class="btn grad" id="sb" disabled>Guardar cambios</button></div></form>`;
 const g=k=>$('#e-'+k).value.trim(),norm=()=>({email:g('email').toLowerCase(),dni:g('dni').replace(/\D/g,'')});
 let confirm=false;
 const upd=()=>{const n=norm(),ec=!s.google&&n.email!==s.email.toLowerCase(),dc=n.dni!==s.dni||g('dt')!==(s.dt||'DNI');DIRTY=ED.some(k=>$('#e-'+k).value.trim()!==String(v[k]));
  let h='';if(ec||dc){h=`<div class="note-card col"><h3 class="sec">Confirmá los cambios sensibles</h3><div class="tw"><table class="diff"><thead><tr><th>Dato</th><th>Hoy</th><th>Nuevo</th></tr></thead><tbody>${ec?`<tr><td>Email</td><td>${esc(s.email)}</td><td><b>${esc(g('email'))}</b></td></tr>`:''}${dc?`<tr><td>Documento</td><td>${s.dt||'DNI'} ${fdni(s.dni)}</td><td><b>${g('dt')} ${fdni(n.dni)}</b></td></tr>`:''}</tbody></table></div>
  <ul class="cons">${ec?'<li>El email nuevo queda <b>sin verificar</b> y le enviamos un link de verificación.</li>':''}${dc?'<li>El usuario de acceso del alumno pasa a ser el documento nuevo y se <b>cierran sus sesiones</b>.</li>':''}<li>Los cambios quedan registrados con tu nombre.</li></ul>
  <label class="chk"><input type="checkbox" id="cf" ${confirm?'checked':''}> Confirmo el cambio</label></div>`}
  else confirm=false;
  const cur=$('#sens');if(cur.dataset.k!==h){cur.innerHTML=h;cur.dataset.k=h;const c=$('#cf');if(c)c.onchange=()=>{confirm=c.checked;upd()}}
  $('#sb').disabled=!DIRTY||((ec||dc)&&!confirm);$('#sv').textContent=!DIRTY?'Sin cambios.':((ec||dc)&&!confirm?'Marcá «Confirmo el cambio» para guardar.':'')};
 $$('#frm input,#frm select').forEach(e=>e.addEventListener('input',()=>{e.classList.remove('bad');const r=$('#er-'+e.id.slice(2));if(r)r.textContent='';upd()}));
 const leave=()=>{if(!DIRTY)return go('legajo');openDlg(`<h2>¿Descartar los cambios?</h2><div class="muted">Los datos que modificaste no se guardaron.</div><div class="row" style="justify-content:flex-end"><button class="btn out" id="dX">Seguir editando</button><button class="btn dng" id="dOk">Descartar</button></div>`);$('#dX').onclick=closeDlg;$('#dOk').onclick=()=>{DIRTY=false;closeDlg();go('legajo')}};$('#bk').onclick=$('#cx').onclick=leave;
 $('#frm').onsubmit=e=>{e.preventDefault();let bad=0;const fail=(k,m)=>{$('#er-'+k).textContent=m;$('#e-'+k).classList.add('bad');bad++};const n=norm();
  if(!g('fn'))fail('fn','Ingresá el nombre.');if(!g('ln'))fail('ln','Ingresá el apellido.');
  if(!/^\d{7,8}$/.test(n.dni))fail('dni','El documento debe tener 7 u 8 dígitos.');else if(n.dni!==s.dni&&STU.some(x=>x.dni===n.dni&&x.id!==s.id))fail('dni','Ya existe un alumno con ese documento ('+nm(STU.find(x=>x.dni===n.dni))+').');
  if(!s.google){if(!/^\S+@\S+\.\S+$/.test(g('email')))fail('email','Ingresá un email válido.');else if(n.email!==s.email.toLowerCase()&&STU.some(x=>x.email.toLowerCase()===n.email&&x.id!==s.id))fail('email','Ya existe una cuenta con ese email.')}
  if(g('birth')&&new Date(g('birth'))>=TODAY)fail('birth','La fecha de nacimiento tiene que ser anterior a hoy.');
  if(bad){const f=$('.bad');if(f)f.focus();return}
  const ec=!s.google&&n.email!==s.email.toLowerCase(),dc=n.dni!==s.dni||g('dt')!==(s.dt||'DNI');
  Object.assign(s,{dt:g('dt'),fn:g('fn'),ln:g('ln'),sex:g('sex'),nat:g('nat'),phone:g('phone'),birth:g('birth')||s.birth,street:g('street'),num:g('num'),city:g('city'),state:g('state'),zip:g('zip'),dni:n.dni});
  if(ec){s.email=g('email');s.emailOk=false}
  DIRTY=false;toast(ec?'Datos guardados. Enviamos un link de verificación a '+s.email+'.':dc?'Datos guardados. Se cerraron las sesiones del alumno.':'Datos guardados.');go('legajo')};
 upd()}

const boot=()=>{mountShell();render()};document.readyState==='loading'?document.addEventListener('DOMContentLoaded',boot):boot();

</script>

```
