---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Alumnos · Alta, atajo de inscripción e inscripción por staff
rol: Preceptor, Administrativo, Director
archivo original: AltaDeAlumnoStaff.html
artifact: https://claude.ai/artifact/PdH1hMKUoxoUfjNcWAMwxp
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (6-nov-2026, Gabriel)
---

# Staff · Alta de alumno (con menores y atajo «Inscribir ahora»)

Resuelve P4a, P4b y P5 de [[28-B D-L3 personas y períodos]]: alta con fecha de nacimiento, tutor y contacto de emergencia si es menor de 18, «Nuevo alumno» visible para el Director (D-L3-08), auditoría de quién da el alta y atajo a la inscripción por staff desde el legajo (S3 de [[01 Decisiones (5-nov)]]; Q2 y Q9 de la Cola de paquetes de la Épica 28).

Flujo: Padrón (+ Nuevo alumno) -> Stepper: Datos básicos -> Documentos -> Datos personales -> [Responsables, solo si es menor] -> Revisar y confirmar -> Alta confirmada (Inscribir ahora / Ir al legajo / Dar de alta a otro) -> Inscripción por staff (tabs Carrera/Curso, comisión con ocupación, resumen). El mockup tiene controles de Rol, Vista y Estado (normal, cargando, vacío, error) solo para revisión.

## Componentes a usar
- `PageContainer`, `GlassCard`, `Button` (gradient, un único CTA por vista; outline; ghost), `Input`, `Select`, `Stepper` (pasos dinámicos), `StatusPill`, `Tabs segmented`, `Table` del padrón, `EmptyState`, `Skeleton`, `ProgressBar`, `Sonner`.
- Existentes a modificar: `NuevoAlumno.jsx`, `DatosConfirmacionStep.jsx`, `ResumenStep.jsx`, `PadronAlumnos.jsx:95,117`.
- Componente nuevo a crear: `GuardianStep` (paso «Responsables», condicional por edad) y la página `InscribirAlumno` de personal (cards seleccionables tipo radiogroup con `ProgressBar` de ocupación, patrón `ReasonCards`; barra inferior fija en móvil). Ambos son el paquete previo de S3/Q9.
- Cambio de comportamiento propuesto: la confirmación del alta pasa del final del paso 3 (hoy `NuevoAlumno.jsx:135-164`) al paso «Revisar y confirmar», para mostrar el resumen antes de crear el alumno. `ResumenStep` se parte en recap y estado final.

## Decisiones abiertas para el usuario
1. Confirmar en el paso final (propuesto) o dejar la confirmación en el paso 3.
2. Menores: paso aparte «Responsables» (propuesto, evita ~20 campos juntos) o bloque dentro del paso de datos.
3. Q2: el mockup usa tutor con nombre, DNI, parentesco, teléfono y email opcional; emergencia con nombre, parentesco y teléfono. Distinto del contrato P4a (`guardian.fullName/relationship/phone/email`, `emergencyContact.name/phone`): faltan DNI del tutor y parentesco de emergencia en el backend.
4. Documentos: se muestran opcionales (el alumno queda «Documentación pendiente»); falta confirmar que el backend permite confirmar sin ellos.
5. Comisión llena: queda deshabilitada (no hay lista de espera en este flujo).

## Revisión ux-advisor
Primera pasada (previa), incorporado: confirmar en el paso 4 con recap (opción A); paso condicional «Responsables» (opción B); error de DNI duplicado como bloque persistente con link al legajo existente, no toast; aviso de menor como banner `accent-soft` al cambiar la fecha, con región `aria-live`; comisiones como radio-cards con barra de ocupación y pill «Lleno»; único gradient por vista (en el estado final, «Inscribir ahora»); barra fija inferior en móvil; ruta de `alumnos/nuevo` también para Director (`routes/roleConfig.js`).
Segunda pasada (posterior, revisión estática): incorporado: faltaba el CSS del stepper, radio-cards y layout (clobber de archivos temporales, rehecho); colisión de clase `.sw` renombrada; la barra fija de inscripción solo en <768px para no duplicar el gradient; el banner de DNI duplicado se limpia al editar el documento; foco al título al cambiar de paso; `aria-live` en el contenedor `#minorB`; `aria-label` en los radiogroup; `aria-disabled` en pasos futuros.
Descartado: tokens `--spring`/`--radius-md` (eran de otro archivo, no están en este); `--danger-ink` (el contraste del banner de error usa los tokens vigentes de `tokens.css`, que no definen esa variante; queda como observación para Épica 26); navegación por flechas dentro del radiogroup (no se implementó en el mockup, anotado para el código real).

## Revisión ux-advisor: aplicados y descartados (tercera pasada)
Aplicados (críticos): (a) el estado «Error» ahora es caída de red: el padrón muestra aviso con Reintentar, el alta muestra banner de conexión al guardar el paso 1 y al confirmar (no se pierde lo cargado) y la inscripción muestra su banner; los duplicados solo se disparan con email `valentina.suarez@mail.com` o DNI `38.456.123`. (b) El DNI duplicado se detecta al salir del campo y también al avanzar del paso 3; el total de pasos es fijo (siempre «Paso X de 5»), con «Responsables» marcado «solo si es menor» y salteado (se muestra «–») cuando no aplica. (c) La inscripción por staff tiene un paso de revisión con tabla Hoy / Nuevo / Diferencia (matrícula, comisión, cupo) antes de «Confirmar inscripción»; el botón previo pasó a «Revisar inscripción».
Aplicados (mayores): comisión llena con `aria-disabled` (sigue enfocable) en lugar de `disabled`; errores asociados con `aria-describedby`; filas del padrón con botón chevron «Abrir legajo de …» (reemplaza `tabindex` en la fila); buscador del padrón con `label`; se quitó la duplicación pestañas/Estado: la columna ahora es «Documentación» (Completa/Pendiente); buscador en la oferta con `label`.
Descartado: navegación con flechas en los radiogroup (sigue anotada para el código real). Pendiente: la tabla de revisión no muestra importes porque el mockup no define la matrícula; se resuelve con la spec de facturación.
Verificación: Chrome headless con el estado inyectado (DNI duplicado al salir del campo, 5 pasos fijos, salto de Responsables, revisión Hoy/Nuevo/Diferencia, error de padrón). Sin revisión visual en 1440/390.

## Código fuente
```html
<!doctype html><html lang="es"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Alta de alumno por staff</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700&display=swap">
<style>

:root{--bg1:oklch(88% 0.02 240);--bg2:oklch(83% 0.035 255);--bg3:oklch(85% 0.035 200);--surface:oklch(96% 0.006 240 / 0.7);--border:oklch(80% 0.02 240 / 0.65);--ink:oklch(22% 0.035 260);--ink-soft:oklch(40% 0.03 260);--ink-faint:oklch(46% 0.025 260);--accent:oklch(43% 0.16 225);--accent-2:oklch(48% 0.15 292);--accent-soft:oklch(87% 0.05 225);--success:oklch(58% 0.13 155);--success-bg:oklch(88% 0.06 155);--warning:oklch(66% 0.15 78);--warning-bg:oklch(89% 0.07 78);--warning-ink:oklch(40% 0.1 78);--success-ink:oklch(36% 0.09 155);--danger:oklch(48% 0.17 25);--danger-bg:oklch(88% 0.07 25);--neutral-bg:oklch(87% 0.014 260);--neutral-ink:oklch(40% 0.01 260);--dialog-bg:oklch(97% 0.004 245);--shimmer-hi:oklch(99% 0.01 240 / 0.9);}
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
.stp{display:flex;align-items:flex-start;margin:4px 0 6px}.stpi{display:flex;align-items:flex-start;flex:1}.stpi:last-child{flex:0}
.stp button.si{display:flex;flex-direction:column;align-items:center;gap:6px;background:none;border:0;cursor:default;padding:0;min-width:64px}.stp button.si.nav{cursor:pointer}
.sc{width:32px;height:32px;border-radius:50%;display:grid;place-items:center;font-weight:700;font-size:13px;background:var(--neutral-bg);color:var(--ink-faint);transition:all .3s}
.si.cur .sc{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:#fff;box-shadow:0 4px 12px -4px color-mix(in oklch,var(--accent) 60%,transparent)}
.si.ok .sc{background:var(--success-bg);color:var(--success-ink)}
.sl{font-size:12px;font-weight:600;color:var(--ink-faint);text-align:center}.si.cur .sl{color:var(--ink)}.si.ok .sl{color:var(--ink-soft)}
.ln{flex:1;height:2px;background:var(--neutral-bg);margin:15px 4px 0;border-radius:2px;position:relative;overflow:hidden}.ln i{position:absolute;inset:0;background:var(--success);transform:scaleX(0);transform-origin:left;transition:transform .4s}.ln.f i{transform:none}
.g2{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}.g3{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px}.span2{grid-column:1/-1}
.blk{border:1px solid var(--border);border-radius:12px;padding:16px;display:flex;flex-direction:column;gap:14px}
.banner.info{background:var(--accent-soft);color:var(--ink)}.banner b{font-weight:700}.banner .bi{font-size:16px;line-height:1.2}
.rrow{display:flex;justify-content:space-between;gap:16px;padding:7px 0;border-top:1px solid var(--border);font-size:13px}.rrow:first-child{border-top:0}.rrow span:first-child{color:var(--ink-faint)}.rrow span:last-child{font-weight:600;text-align:right;min-width:0;overflow-wrap:anywhere}
.docrow{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:12px 14px;border-bottom:1px solid var(--border)}.docrow:last-child{border-bottom:0}
.opt{display:flex;gap:12px;align-items:flex-start;text-align:left;width:100%;background:var(--surface);border:1px solid var(--border);border-radius:12px;padding:12px 14px;cursor:pointer;transition:transform .25s,border-color .2s,background .2s}
.opt:hover:not([disabled]){transform:translateY(-2px);border-color:var(--accent)}.opt[aria-checked=true]{border-color:var(--accent);background:var(--accent-soft)}.opt[disabled]{opacity:.55;cursor:not-allowed}
.rad{width:18px;height:18px;border-radius:50%;border:2px solid var(--border);flex-shrink:0;margin-top:2px;display:grid;place-items:center}.opt[aria-checked=true] .rad{border-color:var(--accent)}.opt[aria-checked=true] .rad::after{content:"";width:8px;height:8px;border-radius:50%;background:var(--accent)}
.ocu{display:flex;align-items:center;gap:10px;margin-top:8px}.ocu .bar{flex:1}.ocu .bar.w i{background:var(--warning)}.ocu .bar.f i{background:var(--danger)}.ocu small{font-variant-numeric:tabular-nums;font-weight:600;color:var(--ink-soft);white-space:nowrap}
.split{display:grid;grid-template-columns:minmax(0,1fr) 320px;gap:16px;align-items:start}.sumc{position:sticky;top:16px}
.okmark{width:56px;height:56px;border-radius:50%;background:var(--success-bg);color:var(--success-ink);display:grid;place-items:center;font-size:28px;animation:pop .4s both}
.aud{display:flex;gap:8px;align-items:center;font-size:12.5px;color:var(--ink-soft);border-top:1px solid var(--border);padding-top:12px}
.sbar{display:none}.lnk{color:var(--accent);font-weight:600;cursor:pointer;text-decoration:underline;background:none;border:0;padding:0}
h1:focus,#view [tabindex="-1"]:focus{outline:none}
@media(max-width:767px){.split{grid-template-columns:1fr}.sumc{display:none}.sbar{display:flex;position:fixed;left:8px;right:8px;bottom:54px;z-index:75;padding:10px 12px;gap:10px;align-items:center;justify-content:space-between}.sbar div{min-width:0;font-size:12.5px}.sbar b{display:block;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.app{padding-bottom:140px}.g2,.g3{grid-template-columns:1fr}.sl{font-size:0}.si.cur .sl{font-size:12px;position:absolute;margin-top:40px;white-space:nowrap}.stp{margin-bottom:26px}.stp button.si{min-width:32px;position:relative}.nvr{flex-direction:column-reverse}.nvr .btn{width:100%;justify-content:center;height:44px}}
@media(min-width:768px) and (max-width:1023px){.split{grid-template-columns:minmax(0,1fr) 280px}}
@media(max-width:1023px){.burger{width:44px;height:44px}.main .btn,.main .btn.grad,.sbar .btn{min-height:44px;height:auto}.main .back{display:inline-flex;align-items:center;min-height:44px}.main .seg button{min-height:44px}.nav a{min-height:44px;align-items:center}.logout{min-height:44px}.apptop{padding:4px 10px}.main input,.main select{min-height:44px}.si.nav{min-width:44px;min-height:44px}}
@media(max-width:767px){.mock .seg{flex-shrink:0;overflow:visible}.mock .lbl,.mock #th{flex-shrink:0}.mock .lbl:nth-of-type(2){display:inline}.mock{scrollbar-width:none}}
.sr{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0);white-space:nowrap}.opt[aria-disabled=true]{opacity:.55;cursor:not-allowed}.stpi small{font-size:11px;opacity:.8;display:block}.c-go{width:44px;text-align:right}.c-go .lnk{min-width:44px;min-height:44px;font-size:20px}.hy{width:100%;border-collapse:collapse}.hy th,.hy td{padding:10px;text-align:left;border-top:1px solid var(--border)}</style></head><body><script>
const NAVS=['Inicio','Alumnos','Oferta académica','Mesas de examen','Solicitudes de asistencia','Períodos'];
const ROLES={Preceptor:{user:'Paula Roldán',nav:NAVS},Administrativo:{user:'Marcos Díaz',nav:['Inicio','Alumnos','Personal','Facturación','Descuentos','Recordatorios de pago','Emisión mensual','Aprobaciones','Financiero','Constancias','Solicitudes de asistencia','Banco de materias']},Director:{user:'Laura Bermejo',nav:['Inicio','Alumnos','Personal','Aprobaciones','Banco de materias','Esquemas de evaluación','Facturación','Descuentos','Recordatorios de pago','Emisión mensual','Financiero']}};
const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const esc=s=>String(s??'').replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
function toast(m,k='ok'){const t=document.createElement('div');t.className='toast '+k;t.textContent=m;$('#toasts').append(t);setTimeout(()=>t.remove(),3800)}
const tag=(t,x)=>`<span class="tag t-${t}">${x}</span>`;
const sk=(n,h)=>Array.from({length:n},()=>`<div class="sk" style="height:${h||18}px;margin:12px 0"></div>`).join('');
function moveInd(box,sel,ind,horizontal){const on=$(sel,box);if(!on)return;ind.style.width=on.offsetWidth+'px';if(horizontal)ind.style.transform=`translateX(${on.offsetLeft}px)`;else{ind.style.height=on.offsetHeight+'px';ind.style.transform=`translateY(${on.offsetTop}px)`}}
function seg(el,items,cur,cb){el.classList.add('seg');el.innerHTML='<span class="pill"></span>'+items.map(([v,l])=>`<button data-v="${v}" class="${v===cur?'on':''}">${l}</button>`).join('');const p=$('.pill',el),go=()=>moveInd(el,'button.on',p,true);requestAnimationFrame(go);$$('button',el).forEach(b=>b.onclick=()=>{$$('button',el).forEach(x=>x.classList.toggle('on',x===b));go();cb(b.dataset.v)});window.addEventListener('resize',go)}
const NOW=new Date(2026,10,5,10,42),fmtD=d=>d.toLocaleDateString('es-AR',{day:'2-digit',month:'2-digit',year:'numeric'});
const fdni=d=>String(d).replace(/\D/g,'').replace(/\B(?=(\d{3})+(?!\d))/g,'.');
const STU=[['Suárez, Valentina','38.456.123','A-2200','hace 41 días','Marcos Díaz','Activo'],['Ortiz, Camila','40.220.115','A-2201','hace 7 meses','Paula Roldán','Activo'],['Gómez, Lucas','30.111.222','A-2203','hace 1 año','Laura Bermejo','Activo'],['Herrera, Tomás','42.870.331','A-2210','hace 3 días','Paula Roldán','Documentación pendiente']];
const DUP_EMAIL='valentina.suarez@mail.com',DUP_DNI='38456123';
let ROLE='Administrativo',STATE='normal',VIEW='padron',STEP='basic',DONE=false,BUSY=false,NEWSTU=null,ERR={},VISITED=['basic'];
let F={fn:'',ln:'',email:'',phone:'',dt:'DNI',dni:'',birth:'',sex:'',nat:'Argentina',street:'',num:'',floor:'',city:'',state:'',zip:'',g_name:'',g_dni:'',g_rel:'',g_phone:'',g_email:'',e_name:'',e_rel:'',e_phone:'',docs:{}};
const ageOf=b=>{if(!b)return null;const d=new Date(b+'T00:00:00');if(isNaN(d))return null;let a=NOW.getFullYear()-d.getFullYear();if(NOW<new Date(NOW.getFullYear(),d.getMonth(),d.getDate()))a--;return a};
const isMinor=()=>{const a=ageOf(F.birth);return a!==null&&a<18};
const steps=()=>[['basic','Datos básicos'],['docs','Documentos'],['data','Datos personales'],['guard','Responsables'],['review','Revisar y confirmar']];
const skipGuard=(st,j,d)=>st[j]&&st[j][0]==='guard'&&!isMinor()?j+d:j;
const netB=m=>`<div class="banner danger" role="alert"><span class="bi">!</span><div><b>${m}</b> No se guardó nada y tus datos siguen acá. Revisá la conexión y probá de nuevo.</div></div>`;
const me=()=>ROLES[ROLE].user+' · '+ROLE;
function buildSide(dr){const r=ROLES[ROLE];return `<aside class="side glass ${dr?'':'dsk'}"><div><div class="brand"><i></i>Instituto</div><div class="who">${ROLE}<b>${r.user}</b></div></div><nav class="nav"><span class="ind"></span>${r.nav.map(n=>`<a class="${n==='Alumnos'?'on':''}" data-n="${esc(n)}">${n}</a>`).join('')}</nav><button class="logout">Cerrar sesión</button></aside>`}
function closeDrawer(){$('#drw').classList.remove('open');$('#scrim').classList.remove('open')}
function mountSide(){$('#sideDsk').innerHTML=buildSide();$('#drw').innerHTML=buildSide(true);$$('.nav').forEach(n=>{const i=$('.ind',n),go=()=>moveInd(n,'a.on',i,false);requestAnimationFrame(go);window.addEventListener('resize',go);$$('a',n).forEach(a=>a.onclick=()=>{if(a.dataset.n==='Alumnos'){setView('padron');closeDrawer()}else toast('«'+a.dataset.n+'» no es parte de este mockup.')})})}
function mountShell(){document.body.insertAdjacentHTML('afterbegin',`<div class="app"><div id="sideDsk" style="display:contents"></div><div class="main"><div class="glass apptop"><button class="iconbtn burger" id="bg" aria-label="Menú">☰</button><div class="brand"><i></i>Instituto</div></div><main class="content" id="view"></main></div></div><div class="glass mock" title="Controles solo del mockup"><span class="lbl">Solo mockup · Rol</span><div id="roleSeg"></div><span class="lbl">Vista</span><div id="viewSeg"></div><span class="lbl">Estado</span><div id="stSeg"></div><button class="iconbtn" id="th" aria-label="Cambiar tema" style="width:28px;height:28px">◐</button></div><div class="scrim" id="scrim"></div><div class="drawer" id="drw"></div><div id="toasts"></div>`);
 seg($('#roleSeg'),Object.keys(ROLES).map(r=>[r,r]),ROLE,v=>{ROLE=v;mountSide();render()});
 seg($('#viewSeg'),[['padron','Padrón'],['alta','Alta'],['inscribir','Inscripción']],VIEW,v=>setView(v,true));
 seg($('#stSeg'),[['normal','Normal'],['loading','Cargando'],['empty','Vacío'],['error','Error']],STATE,v=>{STATE=v;render()});
 $('#th').onclick=()=>{const r=document.documentElement,d=r.dataset.theme==='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches);r.dataset.theme=d?'light':'dark'};
 $('#bg').onclick=()=>{$('#drw').classList.add('open');$('#scrim').classList.add('open')};$('#scrim').onclick=closeDrawer}
function setView(v,fromSeg){VIEW=v;if(v==='alta'&&DONE&&!fromSeg)resetAlta();if(v==='inscribir'&&!NEWSTU)NEWSTU={name:'Valentina Paz',leg:'A-2311',dni:'50111222'};if(!fromSeg){$$('#viewSeg button').forEach(b=>b.classList.toggle('on',b.dataset.v===v));const e=$('#viewSeg');moveInd(e,'button.on',$('.pill',e),true)}render()}
function resetAlta(){F={fn:'',ln:'',email:'',phone:'',dt:'DNI',dni:'',birth:'',sex:'',nat:'Argentina',street:'',num:'',floor:'',city:'',state:'',zip:'',g_name:'',g_dni:'',g_rel:'',g_phone:'',g_email:'',e_name:'',e_rel:'',e_phone:'',docs:{}};STEP='basic';DONE=false;BUSY=false;ERR={};VISITED=['basic']}
function render(){window.scrollTo(0,0);({padron:drawPadron,alta:drawAlta,inscribir:drawInscribir})[VIEW]()}

function drawPadron(){let rows=STU.slice();if(NEWSTU&&DONE)rows.unshift([NEWSTU.name.split(' ').reverse().join(', '),fdni(NEWSTU.dni),NEWSTU.leg,'hoy',ROLES[ROLE].user,'Documentación pendiente']);
 const body=STATE==='error'?`<div class="banner danger" role="alert"><span class="bi">!</span><div><b>No pudimos cargar el padrón.</b> Revisá tu conexión. <button class="lnk" id="rt">Reintentar</button></div></div>`:STATE==='loading'?sk(5,44):STATE==='empty'?`<div class="empty"><div class="eico">☷</div><div class="hd">Todavía no hay alumnos</div><div class="muted">Cuando des de alta al primero, va a aparecer acá.</div></div>`:`<div class="tw"><table class="pt"><thead><tr><th>Alumno</th><th>DNI</th><th>Alta</th><th>Dada de alta por</th><th>Documentación</th><th><span class="sr">Abrir legajo</span></th></tr></thead><tbody>${rows.map(r=>`<tr class="click"><td class="c-al"><div class="who2"><span class="av">${r[0].split(', ').map(x=>x[0]).reverse().join('')}</span><div class="col2"><span class="nm">${esc(r[0])}</span><span class="muted">${r[2]}</span></div></div></td><td class="c-dni">${r[1]}</td><td class="c-alta">${r[3]}</td><td class="muted">${r[4]}</td><td class="c-est">${r[5]==='Activo'?tag('success','Completa'):tag('warning','Pendiente')}</td><td class="c-go"><button class="lnk" aria-label="Abrir legajo de ${esc(r[0])}" data-leg>›</button></td></tr>`).join('')}</tbody></table></div>`;
 $('#view').innerHTML=`<div class="row sp st"><h1>Padrón de alumnos</h1><button class="btn grad" id="nw">+ Nuevo alumno</button></div><div class="glass card col st"><div class="srch"><span class="sico">⌕</span><label class="sr" for="q">Buscar alumno</label><input id="q" type="text" placeholder="Buscar por nombre, apellido, DNI o legajo…"></div><div id="tb" class="seg full"></div>${body}</div>${ROLE==='Director'?'<div class="note">Novedad: el Director también ve «Nuevo alumno» y puede dar de alta.</div>':''}`;
 seg($('#tb'),[['a','Activos'],['p','Prospectos'],['b','Bajas']],'a',()=>toast('Las otras pestañas no son parte de este mockup.'));$('#tb').classList.add('full');$('#nw').onclick=()=>{if(DONE)resetAlta();setView('alta')};$$('[data-leg]').forEach(b=>b.onclick=()=>toast('Abre el legajo (no es parte de este mockup).'));const rt=$('#rt');if(rt)rt.onclick=()=>{STATE='normal';$$('#stSeg button').forEach(x=>x.classList.toggle('on',x.dataset.v==='normal'));const e=$('#stSeg');moveInd(e,'button.on',$('.pill',e),true);render()}}

function stepper(){const st=steps(),ci=st.findIndex(s=>s[0]===STEP);return `<div class="stp" role="list">${st.map((s,i)=>{const ok=DONE||i<ci,cls=DONE?'ok':i===ci?'cur':VISITED.includes(s[0])&&i<ci?'ok':'';const nav=!DONE&&VISITED.includes(s[0])&&i<ci&&!(s[0]==='guard'&&!isMinor());return `<div class="stpi" role="listitem"><button type="button" class="si ${cls} ${nav?'nav':''}" ${nav?`data-go="${s[0]}"`:'aria-disabled="true"'} ${i===ci?'aria-current="step"':''}><span class="sc">${s[0]==='guard'&&!isMinor()&&i<st.length-1&&(ok||DONE)?'–':ok?'✓':i+1}</span><span class="sl">${s[1]}${s[0]==='guard'&&!isMinor()?'<small>solo si es menor</small>':''}</span></button>${i<st.length-1?`<span class="ln ${ok?'f':''}"><i></i></span>`:''}</div>`}).join('')}</div>`}
const inp=(k,l,o={})=>`<div class="fld ${o.span?'span2':''}"><label for="f-${k}">${l}${o.opt?' <span class="muted">(opcional)</span>':''}</label><input id="f-${k}" data-k="${k}" type="${o.t||'text'}" value="${esc(F[k])}" ${o.ph?`placeholder="${o.ph}"`:''} class="${ERR[k]?'bad':''}" ${ERR[k]?'aria-invalid="true"':''} aria-describedby="er-${k}"><div class="err" id="er-${k}">${ERR[k]||''}</div></div>`;
const sel=(k,l,opts,o={})=>`<div class="fld"><label for="f-${k}">${l}</label><select id="f-${k}" data-k="${k}" aria-describedby="er-${k}" class="${ERR[k]?'bad':''}">${o.blank?'<option value="">Elegí…</option>':''}${opts.map(x=>`<option ${F[k]===x?'selected':''}>${x}</option>`).join('')}</select><div class="err" id="er-${k}">${ERR[k]||''}</div></div>`;
const bnrMinor=()=>isMinor()?`<div class="banner info"><span class="bi">ⓘ</span><div><b>Es menor de 18 años (${ageOf(F.birth)}).</b> Vas a cargar tutor y contacto de emergencia en el próximo paso; son obligatorios.</div></div>`:'';
function drawAlta(){
 const st=steps(),idx=st.findIndex(s=>s[0]===STEP),last=STEP==='review';
 let body='';
 if(DONE)body=final();
 else if(STEP==='basic')body=`<div class="g2">${inp('fn','Nombre')}${inp('ln','Apellido')}${inp('email','Email',{t:'email',span:1})}${inp('phone','Teléfono',{t:'tel',opt:1})}</div>${ERR.net?netB(ERR.net):''}${ERR.emailDup?`<div class="banner danger" role="alert"><span class="bi">!</span><div><b>Ya existe una persona registrada con ese email.</b> Revisá si ya está en el padrón o usá otro email.</div></div>`:''}`;
 else if(STEP==='docs')body=`<div class="note">Los documentos se pueden adjuntar ahora o después; si faltan, el alumno queda con «Documentación pendiente» en el padrón.</div><div class="dlist">${[['dnif','DNI (frente)'],['dnid','DNI (dorso)'],['anal','Analítico del secundario']].map(([k,l])=>`<div class="docrow"><div class="col2"><span class="nm">${l}</span><span class="muted">${F.docs[k]?F.docs[k]:'PDF o imagen, hasta 5 MB'}</span></div>${F.docs[k]?`<div class="row">${tag('success','Adjunto')}<button class="btn ghost" data-rm="${k}">Quitar</button></div>`:`<button class="btn out" data-up="${k}">Adjuntar</button>`}</div>`).join('')}</div>`;
 else if(STEP==='data')body=`${ERR.dniDup?`<div class="banner danger" role="alert"><span class="bi">!</span><div><b>Ya existe una persona con ese documento.</b> Es Valentina Suárez (A-2200). <button class="lnk" data-act="legajo">Ver legajo existente</button></div></div>`:''}<div class="blk"><h3 class="sec">Identidad</h3><div class="g3">${sel('dt','Tipo de documento',['DNI','Pasaporte','Otro'])}${inp('dni','Número de documento')}${inp('birth','Fecha de nacimiento',{t:'date'})}${sel('sex','Sexo',['Femenino','Masculino','Otro'],{blank:1})}${inp('nat','Nacionalidad')}</div><div id="minorB" role="status" aria-live="polite">${bnrMinor()}</div></div><div class="blk"><h3 class="sec">Domicilio</h3><div class="g3">${inp('street','Calle')}${inp('num','Número',{opt:1})}${inp('floor','Piso / depto',{opt:1})}${inp('city','Ciudad')}${inp('state','Provincia',{opt:1})}${inp('zip','Código postal',{opt:1})}</div></div>`;
 else if(STEP==='guard')body=`<div class="banner info" role="status"><span class="bi">ⓘ</span><div>${esc(F.fn)} tiene ${ageOf(F.birth)} años. Tutor y contacto de emergencia son obligatorios. El tutor no tiene usuario ni acceso a la app.</div></div><div class="blk"><h3 class="sec">Tutor</h3><div class="g2">${inp('g_name','Nombre y apellido')}${inp('g_dni','DNI')}${sel('g_rel','Parentesco',['Madre','Padre','Tutor/a legal','Otro'],{blank:1})}${inp('g_phone','Teléfono',{t:'tel'})}${inp('g_email','Email',{t:'email',opt:1,span:1})}</div></div><div class="blk"><h3 class="sec">Contacto de emergencia</h3><div class="g2">${inp('e_name','Nombre y apellido')}${sel('e_rel','Parentesco',['Madre','Padre','Hermano/a','Abuelo/a','Otro'],{blank:1})}${inp('e_phone','Teléfono',{t:'tel'})}</div></div>`;
 else body=review();
 const nav=DONE?'':`<div class="row sp nvr" style="margin-top:6px"><button class="btn ghost" id="bk" ${idx===0||BUSY?'disabled':''}>← Atrás</button><button class="btn grad" id="nx" ${BUSY?'disabled':''}>${BUSY?'<span class="spin"></span> '+(last?'Confirmando…':'Guardando…'):last?'Confirmar alta':'Siguiente →'}</button></div>`;
 $('#view').innerHTML=`<div class="st col"><a class="back" id="bp">← Volver al padrón</a><div class="row sp"><h1>${DONE?'Alta confirmada':'Nuevo alumno'}</h1>${DONE?'':tag('neutral','Paso '+(idx+1)+' de '+st.length)}</div><div class="glass card col" id="card">${stepper()}${body}${nav}</div></div>`;
 $('#bp').onclick=()=>setView('padron');
 $$('[data-go]').forEach(b=>b.onclick=()=>{collect();STEP=b.dataset.go;drawAlta()});
 $$('[data-up]').forEach(b=>b.onclick=()=>{F.docs[b.dataset.up]={dnif:'dni-frente.jpg',dnid:'dni-dorso.jpg',anal:'analitico.pdf'}[b.dataset.up];drawAlta()});
 $$('[data-rm]').forEach(b=>b.onclick=()=>{delete F.docs[b.dataset.rm];drawAlta()});
 $$('[data-edit]').forEach(b=>b.onclick=()=>{STEP=b.dataset.edit;drawAlta()});
 const lg=$('[data-act=legajo]');if(lg)lg.onclick=()=>toast('Abre el legajo de Valentina Suárez (no es parte de este mockup).');
 $$('#card input,#card select').forEach(e=>{if(!e.dataset.k)return;e.addEventListener('input',()=>{F[e.dataset.k]=e.value;if(e.dataset.k==='dni'||e.dataset.k==='email'){delete ERR.dniDup;const bd=$('#card .banner.danger');if(bd&&e.dataset.k==='dni')bd.remove()}e.classList.remove('bad');const r=$('#er-'+e.dataset.k);if(r)r.textContent=''});if(e.dataset.k==='dni')e.addEventListener('change',()=>{collect();if(F.dni.replace(/\D/g,'')===DUP_DNI){ERR.dni='Ese documento ya está registrado.';ERR.dniDup=1;drawAlta();const d=$('#f-dni');if(d)d.focus()}});if(e.dataset.k==='birth')e.addEventListener('change',()=>{F.birth=e.value;if(ageOf(e.value)!==null&&new Date(e.value)>=NOW){ERR.birth='La fecha de nacimiento tiene que ser anterior a hoy.';$('#er-birth').textContent=ERR.birth;e.classList.add('bad');$('#minorB').innerHTML='';return}delete ERR.birth;e.classList.remove('bad');$('#er-birth').textContent='';$('#minorB').innerHTML=bnrMinor()})});
 const h=$('h1');h.tabIndex=-1;if(window.__started)h.focus({preventScroll:true});window.__started=1;
 if(!DONE){$('#bk').onclick=()=>{collect();STEP=st[skipGuard(st,idx-1,-1)][0];drawAlta()};$('#nx').onclick=next}
 else bindFinal()}
function collect(){$$('#card [data-k]').forEach(e=>F[e.dataset.k]=e.value)}
function need(k,m){if(!String(F[k]).trim()){ERR[k]=m;return 1}return 0}
function validate(){ERR={};let b=0;const r='Campo obligatorio.';
 if(STEP==='basic'){b+=need('fn','Ingresá el nombre.')+need('ln','Ingresá el apellido.');if(!/^\S+@\S+\.\S+$/.test(F.email.trim())){ERR.email='Ingresá un email válido.';b++}}
 if(STEP==='data'){if(!/^\d{7,8}$/.test(F.dni.replace(/\D/g,''))){ERR.dni='El documento debe tener 7 u 8 dígitos.';b++}else if(F.dni.replace(/\D/g,'')===DUP_DNI){ERR.dni='Ese documento ya está registrado.';ERR.dniDup=1;b++}
  if(!F.birth){ERR.birth='La fecha de nacimiento es obligatoria.';b++}else if(new Date(F.birth)>=NOW){ERR.birth='La fecha de nacimiento tiene que ser anterior a hoy.';b++}
  b+=need('sex','Elegí una opción.')+need('nat',r)+need('street',r)+need('city',r)}
 if(STEP==='guard')['g_name','g_dni','g_rel','g_phone','e_name','e_rel','e_phone'].forEach(k=>b+=need(k,r));
 return b===0}
function next(){collect();if(STEP==='review')return confirmAlta();
 if(!validate()){drawAlta();const f=$('.bad');if(f)f.focus();return}
 const go=()=>{BUSY=false;const st=steps(),i=st.findIndex(s=>s[0]===STEP);STEP=st[skipGuard(st,i+1,1)][0];if(!VISITED.includes(STEP))VISITED.push(STEP);drawAlta()};
 if(STEP==='basic'){delete ERR.emailDup;if(STATE==='error'){ERR={net:'No pudimos verificar el email por un problema de conexión.'};BUSY=true;drawAlta();setTimeout(()=>{BUSY=false;drawAlta()},500);return}if(F.email.trim().toLowerCase()===DUP_EMAIL){ERR={email:'Ya existe una cuenta con ese email.',emailDup:1};BUSY=true;drawAlta();setTimeout(()=>{BUSY=false;drawAlta();$('#f-email').focus()},500);return}BUSY=true;drawAlta();setTimeout(go,700)}else go()}
function review(){const r=(a,b)=>`<div class="rrow"><span>${a}</span><span>${esc(b||'—')}</span></div>`,sec=(t,k,rows)=>`<div class="blk" style="gap:6px"><div class="row sp"><h3 class="sec">${t}</h3><button class="btn ghost" data-edit="${k}">Editar</button></div>${rows}</div>`;
 const dn=Object.keys(F.docs).length;
 return (ERR.net?netB(ERR.net):'')+(ERR.dniDup?`<div class="banner danger" role="alert"><span class="bi">!</span><div><b>Ya existe una persona con ese documento (${fdni(F.dni)}).</b> Es Valentina Suárez (A-2200). <button class="lnk" data-act="legajo">Ver legajo existente</button> · <button class="lnk" data-edit="data">Corregir documento</button></div></div>`:'')+
 `<div class="banner info"><span class="bi">ⓘ</span><div>Revisá los datos. Al confirmar se crea el alumno y le enviamos un email para que elija su contraseña; ingresa con su documento.</div></div>`+
 sec('Datos básicos','basic',r('Nombre',F.fn+' '+F.ln)+r('Email',F.email)+r('Teléfono',F.phone))+
 sec('Documentos','docs',r('Adjuntos',dn+' de 3')+(dn<3?r('Falta',['dnif','dnid','anal'].filter(k=>!F.docs[k]).map(k=>({dnif:'DNI frente',dnid:'DNI dorso',anal:'Analítico'}[k])).join(', ')):''))+
 sec('Datos personales','data',r(F.dt,fdni(F.dni))+r('Nacimiento',F.birth.split('-').reverse().join('/')+' ('+ageOf(F.birth)+' años)')+r('Sexo',F.sex)+r('Nacionalidad',F.nat)+r('Domicilio',[F.street,F.num,F.floor].filter(Boolean).join(' ')+', '+F.city))+
 (isMinor()?sec('Responsables','guard',r('Tutor',F.g_name+' · '+F.g_rel+' · DNI '+fdni(F.g_dni))+r('Contacto del tutor',[F.g_phone,F.g_email].filter(Boolean).join(' · '))+r('Emergencia',F.e_name+' · '+F.e_rel+' · '+F.e_phone)):'')+
 `<div class="aud"><span>🛡</span><span>El alta queda registrada a nombre de <b>${esc(me())}</b>.</span></div>`}
function confirmAlta(){ERR={};BUSY=true;drawAlta();setTimeout(()=>{BUSY=false;if(STATE==='error'){ERR.net='No pudimos confirmar el alta.';drawAlta();return}if(F.dni.replace(/\D/g,'')===DUP_DNI){ERR.dniDup=1;drawAlta();return}
 NEWSTU={name:F.fn+' '+F.ln,leg:'A-2311',dni:F.dni.replace(/\D/g,''),minor:isMinor(),at:new Date(NOW)};DONE=true;drawAlta();toast('Alta confirmada. Email enviado a '+F.email+'.')},900)}
function final(){const n=NEWSTU;return `<div class="col" style="align-items:center;text-align:center;padding:10px 0 4px"><div class="okmark">✓</div><h2 style="font-size:19px">${esc(n.name)} ya es parte del instituto</h2><div class="muted">Legajo ${n.leg} · ${n.minor?tag('accent','Menor de edad'):tag('success','Activo')}</div></div>
 <div class="blk" style="gap:6px">${[['Email enviado a',F.email],['Usuario de acceso','Su documento ('+fdni(n.dni)+')'],['Documentación',Object.keys(F.docs).length===3?'Completa':'Pendiente: '+(3-Object.keys(F.docs).length)+' de 3'],...(n.minor?[['Tutor',F.g_name+' · '+F.g_rel]]:[])].map(([a,b])=>`<div class="rrow"><span>${a}</span><span>${esc(b)}</span></div>`).join('')}<div class="aud"><span>🛡</span><span>Alta registrada por <b>${esc(me())}</b> · ${fmtD(NOW)} ${NOW.toLocaleTimeString('es-AR',{hour:'2-digit',minute:'2-digit'})}</span></div></div>
 <div class="row nvr" style="justify-content:center"><button class="btn ghost" id="again">Dar de alta a otro alumno</button><button class="btn out" id="leg">Ir al legajo</button><button class="btn grad" id="enr">Inscribir ahora</button></div>
 <div class="muted" style="text-align:center">«Inscribir ahora» te lleva a elegir carrera o curso y comisión; es un paso aparte del alta.</div>`}
function bindFinal(){$('#again').onclick=()=>{resetAlta();drawAlta()};$('#leg').onclick=()=>toast('Abre el legajo de '+NEWSTU.name+' (no es parte de este mockup).');$('#enr').onclick=()=>{ENR={tab:'career',offer:null,com:null,done:false,busy:false,err:false,review:false,net:false,q:''};setView('inscribir')}}

const OFF={career:[['c1','Tecnicatura en Programación','3 años · Inscripción abierta hasta el 20/11'],['c2','Licenciatura en Administración','4 años · Inscripción abierta hasta el 20/11'],['c3','Tecnicatura en Higiene y Seguridad','2,5 años · Inscripción abierta hasta el 30/11']],course:[['k1','Excel avanzado','8 clases · Inicia el 17/11'],['k2','Inglés B1','24 clases · Inicia el 24/11']]};
const COM={c1:[['A','Turno mañana','Lun y mié 8:00–12:00 · Aula 3',18,30],['B','Turno noche','Mar y jue 19:00–22:00 · Aula 5',28,30],['C','Turno tarde','Vie 14:00–20:00 · Aula 2',30,30]],c2:[['A','Turno noche','Lun a jue 19:00–21:00 · Aula 4',9,35]],c3:[['A','Turno mañana','Mié y vie 8:00–12:00 · Aula 1',22,25]],k1:[['A','Sábados','Sáb 9:00–12:00 · Sala informática',12,20]],k2:[['A','Turno tarde','Mar y jue 17:00–18:30 · Aula 6',14,15],['B','Turno noche','Lun y mié 19:00–20:30 · Aula 6',15,15]]};
let ENR={tab:'career',offer:null,com:null,done:false,busy:false,err:false};
function drawInscribir(){const n=NEWSTU||{name:'Valentina Paz',leg:'A-2311',dni:'50111222'};
 const comObj=ENR.com&&COM[ENR.offer].find(c=>c[0]===ENR.com),offObj=ENR.offer&&[...OFF.career,...OFF.course].find(o=>o[0]===ENR.offer);
 const hdr=`<a class="back" id="bl">← Volver al legajo</a><div class="row sp"><div class="col2"><h1>Inscribir a ${esc(n.name)}</h1><span class="muted">Legajo ${n.leg} · DNI ${fdni(n.dni)}</span></div></div>`;
 if(ENR.done){$('#view').innerHTML=`<div class="st col">${hdr}<div class="glass card col" style="align-items:center;text-align:center"><div class="okmark">✓</div><h2 style="font-size:19px">${esc(n.name)} quedó inscripto/a</h2><div class="muted">${esc(offObj[1])} · Comisión ${comObj[0]} (${esc(comObj[1])})</div><div class="aud"><span>🛡</span><span>Inscripción registrada por <b>${esc(me())}</b> · ${fmtD(NOW)}</span></div><div class="row nvr" style="justify-content:center"><button class="btn ghost" id="al">Dar de alta a otro alumno</button><button class="btn grad" id="gl">Ir al legajo</button></div></div></div>`;$('#bl').onclick=$('#gl').onclick=()=>toast('Abre el legajo (no es parte de este mockup).');$('#al').onclick=()=>{resetAlta();setView('alta')};return}
 if(ENR.review){const lib=comObj[4]-comObj[3];$('#view').innerHTML=`<div class="st col">${hdr}${ENR.net?netB('No pudimos registrar la inscripción.'):''}<div class="glass card col"><h2 style="font-size:17px">Revisá antes de confirmar</h2><div class="tw"><table class="hy"><thead><tr><th>Concepto</th><th>Hoy</th><th>Nuevo</th><th>Diferencia</th></tr></thead><tbody><tr><td>Matrícula</td><td>Sin inscripción en esta oferta</td><td>${esc(offObj[1])}</td><td>+1 inscripción</td></tr><tr><td>Comisión</td><td>—</td><td>${comObj[0]} · ${esc(comObj[1])}</td><td>Se asigna</td></tr><tr><td>Cupo</td><td>${comObj[3]}/${comObj[4]}</td><td>${comObj[3]+1}/${comObj[4]}</td><td>+1 ocupado, ${lib-1} libres</td></tr></tbody></table></div><div class="aud"><span>🛡</span><span>Se registra a nombre de <b>${esc(me())}</b></span></div><div class="row sp nvr"><button class="btn ghost" id="rv" ${ENR.busy?'disabled':''}>← Volver a editar</button><button class="btn grad" id="cf" ${ENR.busy?'disabled':''}>${ENR.busy?'<span class="spin"></span> Inscribiendo…':'Confirmar inscripción'}</button></div></div></div>`;$('#bl').onclick=()=>toast('Vuelve al legajo (no es parte de este mockup).');$('#rv').onclick=()=>{ENR.review=false;ENR.net=false;drawInscribir()};$('#cf').onclick=()=>{ENR.busy=true;ENR.net=false;drawInscribir();setTimeout(()=>{ENR.busy=false;if(STATE==='error'){ENR.net=true;drawInscribir();return}ENR.done=true;ENR.review=false;drawInscribir();toast('Inscripción registrada.')},800)};return}
 let left;
 if(STATE==='loading')left=`<div class="glass card">${sk(4,64)}</div>`;
 else if(STATE==='empty')left=`<div class="glass card"><div class="empty"><div class="eico">▤</div><div class="hd">No hay ${ENR.tab==='career'?'carreras':'cursos'} con inscripción abierta</div><div class="muted">Cuando se abra un período de inscripción, la oferta va a aparecer acá.</div><button class="btn out" id="otr">Ver ${ENR.tab==='career'?'cursos':'carreras'}</button></div></div>`;
 else left=`<div class="glass card col"><div id="tab" class="seg full"></div><div class="sec">1 · Elegí ${ENR.tab==='career'?'la carrera':'el curso'}</div><div class="fld"><label for="oq" class="sr">Buscar en la oferta</label><input id="oq" type="search" placeholder="Buscar en la oferta…" value="${esc(ENR.q||'')}"></div><div role="radiogroup" aria-label="Oferta" class="col" style="gap:10px">${OFF[ENR.tab].filter(o=>o[1].toLowerCase().includes((ENR.q||'').toLowerCase())).map(o=>`<button class="opt" role="radio" aria-checked="${ENR.offer===o[0]}" data-o="${o[0]}"><span class="rad"></span><div class="col2"><span class="nm">${o[1]}</span><span class="muted">${o[2]}</span></div></button>`).join('')}</div>${ENR.offer?`<div class="sec" style="margin-top:6px">2 · Elegí la comisión</div><div role="radiogroup" aria-label="Comisión" class="col" style="gap:10px">${COM[ENR.offer].map(c=>{const p=c[3]/c[4],full=c[3]>=c[4],cls=full?'f':p>=.9?'w':'';return `<button class="opt" role="radio" aria-checked="${ENR.com===c[0]}" data-c="${c[0]}" ${full?'aria-disabled="true"':''}><span class="rad"></span><div class="col2" style="flex:1"><div class="row sp"><span class="nm">Comisión ${c[0]} · ${c[1]}</span>${full?tag('danger','Lleno'):p>=.9?tag('warning','Últimos cupos'):''}</div><span class="muted">${c[2]}</span><div class="ocu"><div class="bar ${cls}" role="progressbar" aria-valuenow="${c[3]}" aria-valuemax="${c[4]}"><i style="width:${p*100}%"></i></div><small>${c[3]}/${c[4]}</small></div></div></button>`}).join('')}</div>`:''}</div>`;
 const ready=!!comObj;
 const btn=`<button class="btn grad" id="go" ${ready&&!ENR.busy?'':'disabled'} style="width:100%;justify-content:center;height:40px">${ENR.busy?'<span class="spin"></span> Inscribiendo…':'Revisar inscripción'}</button>`;
 const err=ENR.net?netB('No pudimos registrar la inscripción.'):ENR.err?`<div class="banner danger" role="alert"><span class="bi">!</span><div><b>La comisión se llenó mientras elegías.</b> Elegí otra comisión para continuar.</div></div>`:'';
 const sum=`<aside class="glass card col sumc"><h3 class="sec">Resumen</h3><div class="col" style="gap:0"><div class="rrow"><span>Alumno</span><span>${esc(n.name)}</span></div><div class="rrow"><span>${ENR.tab==='career'?'Carrera':'Curso'}</span><span>${offObj?esc(offObj[1]):'—'}</span></div><div class="rrow"><span>Comisión</span><span>${comObj?comObj[0]+' · '+comObj[1]:'—'}</span></div><div class="rrow"><span>Cupos</span><span>${comObj?(comObj[4]-comObj[3])+' libres':'—'}</span></div></div>${btn}<div class="aud"><span>🛡</span><span>Se registra a nombre de <b>${esc(me())}</b></span></div></aside>`;
 const bar=`<div class="glass sbar"><div><span class="muted">${comObj?'Comisión elegida':'Sin comisión'}</span><b>${comObj?esc(offObj[1])+' · '+comObj[0]:'Elegí una comisión'}</b></div><button class="btn grad" id="go2" ${ready&&!ENR.busy?'':'disabled'}>Revisar</button></div>`;
 $('#view').innerHTML=`<div class="st col">${hdr}${err}<div class="split">${left}${sum}</div>${bar}</div>`;
 $('#bl').onclick=()=>toast('Vuelve al legajo (no es parte de este mockup).');
 const tb=$('#tab');if(tb)seg(tb,[['career','Carrera'],['course','Curso']],ENR.tab,v=>{ENR={...ENR,tab:v,offer:null,com:null,err:false,q:''};drawInscribir()});
 const ot=$('#otr');if(ot)ot.onclick=()=>{ENR.tab=ENR.tab==='career'?'course':'career';STATE='normal';$$('#stSeg button').forEach(b=>b.classList.toggle('on',b.dataset.v==='normal'));const e=$('#stSeg');moveInd(e,'button.on',$('.pill',e),true);drawInscribir()};
 const oq=$('#oq');if(oq)oq.oninput=()=>{ENR.q=oq.value;const p=oq.selectionStart;drawInscribir();const n=$('#oq');n.focus();n.setSelectionRange(p,p)};
 $$('[data-o]').forEach(b=>b.onclick=()=>{ENR.offer=b.dataset.o;ENR.com=null;ENR.err=false;drawInscribir()});
 $$('[data-c]').forEach(b=>b.onclick=()=>{if(b.getAttribute('aria-disabled')==='true')return;ENR.com=b.dataset.c;ENR.err=false;drawInscribir()});
 const submit=()=>{ENR.review=true;ENR.net=false;drawInscribir()};
 $('#go').onclick=submit;$('#go2').onclick=submit}
const boot=()=>{mountShell();mountSide();render()};document.readyState==='loading'?document.addEventListener('DOMContentLoaded',boot):boot();
</script></body></html>
<!-- revisado a 1440 y 390 px, claro y oscuro -->
```
