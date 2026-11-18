---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Mesas de examen
rol: Docente, Preceptor, Administrativo, Director
archivo original: MesasDeExamen.html
artifact: https://claude.ai/artifact/G8ALrTs95e5L8Q21mDYcP7
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (5-nov)
---

# Mesas de examen (pantalla única por rol)

Resuelve los paquetes 28A-6 (MS-02, D-L2-03, reprogramar y cancelar) y 28A-7 (MS-10, acta PDF) de la spec `28-A D-L2 académico`, con las decisiones P13 (el docente revierte hasta cerrar el acta, después solo el Director con motivo) y QA5 (no se revierte con solicitud de egreso activa). Reemplaza a `PreceptorMesaExamen.jsx`. El selector "Ver como" es solo del mockup.

## Matriz por rol (según la matriz de autorización de la spec)
| Acción | Docente (tribunal) | Preceptor / Administrativo | Director |
|---|---|---|---|
| Ver mesas | solo las suyas | todas | todas |
| Cargar o corregir nota final | sí, mesa pendiente de cierre | no | no |
| Revertir nota final | sí, hasta cerrar acta | no | sí, también con acta cerrada |
| Reprogramar / cancelar | no | sí (bloqueado si hay notas) | no |
| Asignar tribunal, cerrar acta, dar de baja | no | sí | no |
| Acta PDF | sí | sí | sí |

## Componentes a usar
`GlassCard`, `StatCard`, `StatusPill`, `Tabs variant="segmented"` con contador (`TabCount`), `Stepper` (reprogramar), `ModalMotivo` (revertir y cancelar), `Dialog`, `DropdownMenu` (Más acciones y menú de fila), `ProgressBar` (notas cargadas), `EmptyState`, `Breadcrumb`, `toast` (sonner), `AvatarTribunal` (extraer de `PreceptorMesaExamen.jsx`), `ColumnFilter` (filtro Excel en Materia), `Input`, `Textarea`, `Select`. Layout: `RoleShell` con el ítem "Mesas de examen" agregado a Docente, Administrativo y Director.
Componentes nuevos: ninguno. Pendiente de implementación: tarjeta de fila en móvil (patrón `DataTable` bajo 768 px).

## Decisiones de diseño
- Cuatro pestañas por estado: Pendientes de cierre (para el docente "Notas por cargar"), Agendadas, Cerradas, Canceladas.
- Un único botón gradient por rol y estado: Docente "Cargar notas", Preceptor/Administrativo "Cerrar acta", Director ninguno.
- Cargar notas en secuencia con "Guardar y siguiente" (diálogo, sin edición inline en tabla).
- Revertir con motivo; si hay egreso activo se explica el bloqueo en un diálogo. La fila queda marcada "Nota revertida" con quién, cuándo y por qué.
- Reprogramar en dos pasos con tabla Hoy / Nuevo / Diferencia; bloqueado si ya hay notas.
- Cancelar con motivo y conteo de afectados; bloqueado si hay notas finales (`EXAM_BOARD_HAS_GRADES`).
- Cerrar acta confirma con conteo de notas faltantes.

## Revisión ux-advisor
Previa, incorporado: 4ª pestaña de pendientes; CTA por rol y estado; confirmación de cierre con conteo; Asignar tribunal junto al tribunal; bloqueos con texto visible; rastro de la reversión; tarjeta Notas cargadas; breadcrumb; filtro Excel; "Ver como" rotulado.
Previa, descartado: nota inline (el proyecto prohíbe edición inline; se usó diálogo con "Guardar y siguiente"); Cancelar como sub-vista (acción irreversible, Dialog legítimo, con conteos); "Nueva mesa" (fuera de alcance, es MS-03).
Posterior, incorporado: reprogramar bloqueado con notas; acta solo en Pendiente y Cerrada; cabecera sin sticky; "Notas por cargar" para el docente; "Descartar cambios"; rótulo de nota unificado; banner cuando el docente completó las notas.
Posterior, pendiente: filtros de Carrera, Aula y "Sin tribunal" para el volumen de Director y Administrativo; skeleton y error con reintento (los provee `DataTable`); `aria-controls` en las pestañas.

## Preguntas abiertas
- La línea de la spec dice "ADMINISTRATIVO solo lectura" pero la matriz permite reprogramar y cancelar; el mockup sigue la matriz.
- ¿El acta se puede descargar antes de cerrarla (borrador)? El mockup la ofrece en Pendiente y Cerrada.
- El alumno hoy ve "De baja" en Mis inscripciones; conviene distinguir "Mesa cancelada" (cambio en `TabMesasDeExamen`, no mockeado).

## Código fuente
```html
<meta charset="utf-8">
<title>Mesas de examen</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700&display=swap">
<style>
:root{
  --bg1:oklch(88% 0.02 240);--bg2:oklch(83% 0.035 255);--bg3:oklch(85% 0.035 200);
  --surface:oklch(96% 0.006 240 / 0.7);--border:oklch(80% 0.02 240 / 0.65);
  --ink:oklch(22% 0.035 260);--ink-soft:oklch(40% 0.03 260);--ink-faint:oklch(55% 0.025 260);
  --accent:oklch(46% 0.16 225);--accent-2:oklch(48% 0.15 292);--accent-soft:oklch(87% 0.05 225);
  --success:oklch(58% 0.13 155);--success-bg:oklch(88% 0.06 155);--success-ink:oklch(36% 0.09 155);
  --warning:oklch(66% 0.15 78);--warning-bg:oklch(89% 0.07 78);--warning-ink:oklch(40% 0.1 78);
  --danger:oklch(56% 0.17 25);--danger-bg:oklch(88% 0.07 25);
  --neutral-bg:oklch(87% 0.014 260);--neutral-ink:oklch(40% 0.01 260);
  --dialog-bg:oklch(97% 0.004 245);--shimmer-hi:oklch(99% 0.01 240 / 0.9);
  --font-sans:'Manrope',system-ui,sans-serif;--font-heading:'Sora',system-ui,sans-serif;
}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){
  --bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);
  --surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);
  --ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);
  --accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);
  --success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);
  --warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);
  --neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--shimmer-hi:oklch(50% 0.02 260 / 0.9);--dialog-bg:oklch(24% 0.022 260);color-scheme:dark}}
:root[data-theme='dark']{
  --bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);
  --surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);
  --ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);
  --accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);
  --success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);
  --warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);
  --neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--shimmer-hi:oklch(50% 0.02 260 / 0.9);--dialog-bg:oklch(24% 0.022 260);color-scheme:dark}
*{box-sizing:border-box}
html{background:var(--bg1)}
body{margin:0;min-height:100vh;font-family:var(--font-sans);color:var(--ink);font-size:14px;line-height:1.45;
  background:linear-gradient(160deg,var(--bg1),var(--bg2) 55%,var(--bg3)) fixed;
  padding-block:12px 32px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
h1,h2,h3{font-family:var(--font-heading);margin:0;text-wrap:balance}
button{font:inherit;color:inherit;cursor:pointer}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.glass{background:var(--surface);border:1px solid var(--border);border-radius:16px;backdrop-filter:blur(28px) saturate(1.6);-webkit-backdrop-filter:blur(28px) saturate(1.6);
  box-shadow:0 1px 2px color-mix(in oklch,var(--ink) 6%,transparent),0 24px 60px -20px color-mix(in oklch,var(--ink) 30%,transparent)}
.mock{display:flex;flex-wrap:wrap;align-items:center;gap:8px 14px;padding:8px 14px;margin-bottom:14px;border-style:dashed}
.mock b{font-size:11px;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint)}
.seg{display:inline-flex;flex-wrap:wrap;gap:2px;padding:3px;border-radius:12px;background:var(--neutral-bg)}
.seg button{border:0;background:transparent;padding:6px 14px;border-radius:9px;font-weight:600;font-size:13px;color:var(--ink-soft);display:inline-flex;align-items:center;gap:7px;min-height:32px}
.seg button[aria-selected=true]{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:#fff;box-shadow:0 4px 16px -4px color-mix(in oklch,var(--accent) 65%,transparent);animation:pop-in .3s ease}
.seg .n{font-size:11px;font-weight:700;min-width:20px;padding:1px 6px;border-radius:99px;background:color-mix(in oklch,var(--ink) 10%,transparent);text-align:center}
.seg button[aria-selected=true] .n{background:rgba(255,255,255,.25)}
.shell{display:flex;gap:20px;align-items:flex-start}
.side{display:none;width:256px;flex-shrink:0;position:sticky;top:12px;height:calc(100dvh - 24px);padding:20px;flex-direction:column;gap:16px}
.brand{display:flex;gap:10px;align-items:center}
.logo{width:34px;height:34px;border-radius:11px;background:linear-gradient(135deg,var(--accent),var(--accent-2));color:#fff;display:grid;place-items:center;font:700 14px var(--font-heading)}
.nav{display:flex;flex-direction:column;gap:2px;overflow-y:auto;flex:1;min-height:0}
.ni{display:flex;align-items:center;gap:10px;padding:9px 12px;border-radius:9px;color:var(--ink-soft);font-weight:500;font-size:14px;border:0;background:none;text-align:left;width:100%;transition:transform .3s cubic-bezier(.22,1,.36,1),background .2s}
.ni:hover{background:var(--neutral-bg);color:var(--ink);transform:translateX(3px)}
.ni.on{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:#fff;box-shadow:0 2px 8px -2px color-mix(in oklch,var(--accent) 50%,transparent)}
.ni svg{flex-shrink:0}
.out{border-top:1px solid var(--border);padding-top:10px}
.main{flex:1;min-width:0;display:flex;flex-direction:column;gap:16px}
.top{display:flex;align-items:center;gap:12px;padding:10px 14px}
.top .hb{border:1px solid var(--border);background:var(--surface);border-radius:10px;width:44px;height:44px;display:grid;place-items:center}
.drawer-ov{position:fixed;inset:0;z-index:40;background:color-mix(in oklch,var(--ink) 40%,transparent)}
.drawer{position:fixed;z-index:41;left:0;top:0;bottom:0;width:min(300px,86vw);background:var(--dialog-bg);border-right:1px solid var(--border);padding:20px 16px;padding-top:max(20px,env(safe-area-inset-top,0px));display:flex;flex-direction:column;gap:16px;animation:slide-in .25s ease}
@media(min-width:1024px){.side{display:flex}.top{display:none}}
.crumb{font-size:13px;color:var(--ink-faint);display:flex;gap:6px;flex-wrap:wrap;align-items:center}
.crumb button{border:0;background:none;color:var(--accent);font-weight:600;padding:0;text-decoration:underline;text-underline-offset:3px}
.head{display:flex;flex-wrap:wrap;align-items:flex-start;justify-content:space-between;gap:12px}
.head h1{font-size:24px;font-weight:700;color:var(--ink)}
.sub{color:var(--ink-soft);font-size:14px;margin-top:2px}
.btn{display:inline-flex;align-items:center;justify-content:center;gap:7px;min-height:36px;padding:0 14px;border-radius:10px;border:1px solid var(--border);background:var(--surface);color:var(--ink);font-weight:600;font-size:13px;transition:transform .25s cubic-bezier(.22,1,.36,1),box-shadow .25s,background .2s;white-space:nowrap}
.btn:hover:not(:disabled){background:var(--neutral-bg)}
.btn:disabled{opacity:.5;cursor:not-allowed}
.btn.grad{border-color:transparent;border-radius:12px;color:#fff;background:linear-gradient(135deg,var(--accent),var(--accent-2));box-shadow:0 10px 24px -8px color-mix(in oklch,var(--accent) 60%,transparent)}
.btn.grad:hover:not(:disabled){transform:translateY(-2px);box-shadow:0 16px 34px -8px color-mix(in oklch,var(--accent) 65%,transparent);background:linear-gradient(135deg,var(--accent),var(--accent-2))}
.btn.dest{background:var(--danger-bg);color:var(--danger);border-color:transparent}
.btn.dest:hover:not(:disabled){background:color-mix(in oklch,var(--danger-bg) 80%,var(--danger))}
.btn.ic{width:44px;padding:0}
.pill{display:inline-flex;align-items:center;gap:6px;width:fit-content;border-radius:99px;padding:3px 11px;font-size:11px;font-weight:700;white-space:nowrap}
.t-success{background:var(--success-bg);color:var(--success-ink)}.t-warning{background:var(--warning-bg);color:var(--warning-ink)}
.t-danger{background:var(--danger-bg);color:var(--danger)}.t-accent{background:var(--accent-soft);color:var(--accent)}.t-neutral{background:var(--neutral-bg);color:var(--neutral-ink)}
.card{padding:18px}
.lbl{font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-faint)}
.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:12px}
.stat{padding:16px 18px;min-width:0}
.num{font:700 26px var(--font-heading);margin-top:4px;font-variant-numeric:tabular-nums}
.link{border:0;background:none;color:var(--accent);font-weight:700;font-size:12.5px;padding:0;min-height:28px;text-decoration:underline;text-underline-offset:3px}
.avs{display:flex;margin-top:8px;align-items:center}
.av{width:30px;height:30px;border-radius:10px;border:2px solid var(--dialog-bg);margin-left:-8px;display:grid;place-items:center;font-size:11px;font-weight:700;color:#fff;background:linear-gradient(135deg,var(--accent),var(--accent-2))}
.av:first-child{margin-left:0}.av.more{background:var(--neutral-ink)}
.bar{height:8px;border-radius:99px;background:var(--neutral-bg);overflow:hidden;margin-top:10px}
.bar i{display:block;height:100%;background:linear-gradient(90deg,var(--accent),var(--accent-2));border-radius:99px}
.banner{display:flex;gap:10px;align-items:flex-start;padding:12px 14px;border-radius:12px;font-size:13.5px;border:1px solid transparent}
.banner svg{flex-shrink:0;margin-top:2px}
.b-info{background:var(--accent-soft);color:var(--ink)}.b-info svg{color:var(--accent)}
.b-warn{background:var(--warning-bg);color:var(--ink)}.b-warn svg{color:var(--warning-ink)}
.b-danger{background:var(--danger-bg);color:var(--ink)}.b-danger svg{color:var(--danger)}
.b-neutral{background:var(--neutral-bg);color:var(--ink)}
.th,.lrow,.arow{display:grid;align-items:center;gap:10px;padding:10px 14px}
.th{font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-faint);border-bottom:1px solid var(--border)}
.lrow{grid-template-columns:2.2fr 1.5fr .9fr .8fr 1.1fr 1.2fr 24px;min-height:56px;border-radius:12px;border:0;background:none;width:100%;text-align:left;transition:background .2s}
.lrow:hover,.arow:hover{background:var(--accent-soft)}
.arow{grid-template-columns:2.2fr 1.5fr .7fr .8fr 1.2fr 48px;min-height:56px;border-radius:12px;position:relative}
.sep{border-top:1px solid var(--border)}
.nm{font-weight:600;font-size:13.5px}.sm{font-size:12px;color:var(--ink-faint)}
.hint{font-size:12px;color:var(--ink-soft)}
.warnTx{color:var(--warning-ink);font-weight:600;font-size:12.5px}
.menu{position:absolute;right:6px;top:46px;z-index:20;min-width:230px;padding:6px;border-radius:12px;background:var(--dialog-bg);border:1px solid var(--border);box-shadow:0 18px 40px -12px color-mix(in oklch,var(--ink) 40%,transparent)}
.mi{display:flex;align-items:center;gap:8px;width:100%;text-align:left;border:0;background:none;padding:10px 12px;border-radius:8px;font-size:13.5px;font-weight:500;min-height:40px}
.mi:hover{background:var(--neutral-bg)}.mi.d{color:var(--danger)}.mi small{display:block;color:var(--ink-faint);font-size:11.5px;font-weight:500}
.msep{height:1px;background:var(--border);margin:4px 0}
.pop{position:absolute;z-index:20;top:34px;left:0;min-width:240px;padding:10px;border-radius:12px;background:var(--dialog-bg);border:1px solid var(--border);box-shadow:0 18px 40px -12px color-mix(in oklch,var(--ink) 40%,transparent);text-transform:none;letter-spacing:0;font-size:13.5px;color:var(--ink)}
.pop label{display:flex;gap:9px;align-items:center;padding:7px 6px;border-radius:8px;min-height:36px;font-weight:500}
.pop label:hover{background:var(--neutral-bg)}
.fbtn{border:0;background:none;padding:6px;margin:-6px 0 -6px -2px;border-radius:8px;display:inline-flex;align-items:center;gap:6px;color:inherit;font:inherit;text-transform:inherit;letter-spacing:inherit;min-height:32px}
.fbtn.on{color:var(--accent)}
.ov{position:fixed;inset:0;z-index:60;background:color-mix(in oklch,var(--ink) 45%,transparent);display:grid;place-items:center;padding:16px;animation:fade .2s ease}
.dlg{width:min(480px,100%);max-height:calc(100dvh - 32px);overflow-y:auto;background:var(--dialog-bg);border:1px solid var(--border);border-radius:16px;padding:22px;display:flex;flex-direction:column;gap:14px;animation:pop-in .25s ease}
.dlg h2{font-size:18px}.dlg p{margin:0;color:var(--ink-soft)}
.dlg ul{margin:0;padding-left:18px;color:var(--ink-soft);display:flex;flex-direction:column;gap:4px}
.foot{display:flex;flex-wrap:wrap;justify-content:flex-end;gap:8px;margin-top:4px}
.fld{display:flex;flex-direction:column;gap:5px}
.fld label{font-size:12.5px;font-weight:600;color:var(--ink-soft)}
.in{width:100%;min-height:40px;padding:8px 12px;border-radius:10px;border:1px solid var(--border);background:var(--surface);color:var(--ink);font:inherit}
.in[readonly]{background:var(--neutral-bg);color:var(--ink-soft)}
textarea.in{min-height:84px;resize:vertical}
.err{color:var(--danger);font-size:12.5px;font-weight:600;min-height:0}
.steps{display:flex;gap:12px;align-items:center;flex-wrap:wrap}
.st{display:flex;align-items:center;gap:8px;font-weight:600;color:var(--ink-faint)}
.st i{width:30px;height:30px;border-radius:50%;display:grid;place-items:center;font:700 13px var(--font-heading);font-style:normal;background:var(--neutral-bg)}
.st.on{color:var(--ink)}.st.on i{background:linear-gradient(135deg,var(--accent),var(--accent-2));color:#fff;animation:pulse-ring 2s infinite}
.st.done{color:var(--ink)}.st.done i{background:var(--success);color:#fff}
.line{width:36px;height:2px;background:var(--border)}
.form{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:14px}
.dt{width:100%;border-collapse:collapse;font-size:13.5px}
.dt th{text-align:left;font-size:11px;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-faint);padding:8px 12px;border-bottom:1px solid var(--border)}
.dt td{padding:11px 12px;border-bottom:1px solid var(--border)}
.dt tr:hover td{background:var(--accent-soft)}
.empty{display:flex;flex-direction:column;align-items:center;text-align:center;gap:6px;padding:36px 16px;color:var(--ink-soft)}
.empty h3{font-size:16px;color:var(--ink)}
#toasts{position:fixed;z-index:80;right:max(16px,env(safe-area-inset-right,0px));bottom:max(16px,env(safe-area-inset-bottom,0px));display:flex;flex-direction:column;gap:8px;max-width:min(380px,calc(100vw - 32px))}
.toast{padding:12px 14px;border-radius:12px;background:var(--dialog-bg);border:1px solid var(--border);box-shadow:0 14px 34px -10px color-mix(in oklch,var(--ink) 40%,transparent);display:flex;gap:10px;font-weight:600;font-size:13.5px;animation:pop-in .25s ease}
.toast svg{color:var(--success);flex-shrink:0;margin-top:1px}
.stag>*{animation:stagger-in .45s cubic-bezier(.22,1,.36,1) both}.stag>*:nth-child(2){animation-delay:.05s}.stag>*:nth-child(3){animation-delay:.1s}.stag>*:nth-child(4){animation-delay:.15s}
.spin{width:14px;height:14px;border-radius:50%;border:2px solid currentColor;border-right-color:transparent;animation:spin .7s linear infinite}
@keyframes stagger-in{from{opacity:0;transform:translateY(8px)}to{opacity:1;transform:none}}
@keyframes pop-in{from{opacity:0;transform:scale(.96)}to{opacity:1;transform:none}}
@keyframes fade{from{opacity:0}to{opacity:1}}
@keyframes slide-in{from{transform:translateX(-100%)}to{transform:none}}
@keyframes spin{to{transform:rotate(360deg)}}
@keyframes pulse-ring{0%{box-shadow:0 0 0 0 color-mix(in oklch,var(--accent) 50%,transparent)}70%{box-shadow:0 0 0 8px transparent}100%{box-shadow:0 0 0 0 transparent}}
@media(prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
.only-m{display:none}
@media(max-width:767px){
  .th{display:none}.only-d{display:none}.only-m{display:flex}
  .lrow{grid-template-columns:1fr auto;grid-template-areas:"a s" "b b" "c c";gap:4px 10px;padding:14px}
  .lrow>.c-subj{grid-area:a}.lrow>.c-state{grid-area:s;justify-self:end}.lrow>.c-date{grid-area:b}.lrow>.c-meta{grid-area:c}
  .lrow>.c-room,.lrow>.c-trib,.lrow>.c-cnt,.lrow>.c-chev{display:none}
  .arow{grid-template-columns:1fr 44px;grid-template-areas:"n a" "c c" "t t" "s s" "e e";gap:4px 10px;padding:14px}
  .arow>.c-name{grid-area:n}.arow>.c-act{grid-area:a;justify-self:end}.arow>.c-car{grid-area:c}.arow>.c-att{grid-area:t}.arow>.c-score{grid-area:s}.arow>.c-state{grid-area:e}
  .arow [data-l]::before{content:attr(data-l) ": ";color:var(--ink-faint)}
  .head h1{font-size:21px}.btn{min-height:44px}.seg button{min-height:44px}.mi{min-height:44px}
  .menu{top:52px}
}
</style>
<div id="mock"></div>
<div class="shell"><aside class="glass side" id="side"></aside><div class="main" id="main"></div></div>
<div id="drawer"></div><div id="dlg"></div><div id="toasts" role="status" aria-live="polite"></div>
<script>
const $=s=>document.querySelector(s);
const pad=n=>String(n).padStart(2,'0');
const MES=['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'];
const NOW=new Date('2026-11-05T10:00');
const ICON={
 home:'<path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/>',
 users:'<path d="M17 21v-2a4 4 0 0 0-4-4H7a4 4 0 0 0-4 4v2"/><circle cx="10" cy="7" r="4"/>',
 book:'<path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5z"/>',
 file:'<path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z"/><path d="M14 3v5h5"/><path d="M9 14l2 2 4-4"/>',
 calc:'<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M8 3v3M16 3v3M3 9.5h18"/><path d="M9 14.5l2 2 4-4"/>',
 cal:'<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M8 3v3M16 3v3M3 9.5h18"/>',
 clip:'<rect x="6" y="4" width="12" height="17" rx="2"/><path d="M9 4V3h6v1M9 11h6M9 15h4"/>',
 clock:'<circle cx="12" cy="12" r="9"/><path d="M12 8v4l3 2"/>',
 okc:'<circle cx="12" cy="12" r="9"/><path d="M8.5 12.5l2.5 2.5 4.5-5"/>',
 chev:'<path d="M9 6l6 6-6 6"/>',more:'<circle cx="12" cy="5" r="1.4"/><circle cx="12" cy="12" r="1.4"/><circle cx="12" cy="19" r="1.4"/>',
 funnel:'<path d="M3 5h18l-7 8v6l-4-2v-4z"/>',dl:'<path d="M12 4v11"/><path d="M7 11l5 5 5-5"/><path d="M5 20h14"/>',
 menu:'<path d="M4 7h16M4 12h16M4 17h16"/>',out:'<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5M21 12H9"/>',
 info:'<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',alert:'<path d="M12 3l10 18H2z"/><path d="M12 10v5M12 18h.01"/>',
 check:'<path d="M5 12.5l4.5 4.5L19 7"/>',moon:'<path d="M20 14.5A8 8 0 0 1 9.5 4 8 8 0 1 0 20 14.5z"/>'
};
const svg=(n,s=18)=>`<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICON[n]}</svg>`;
const NAVS={
 docente:[['Inicio','home'],['Mis comisiones','clip'],['Tomar asistencia','calc'],['Mesas de examen','file']],
 preceptor:[['Inicio','home'],['Alumnos','users'],['Oferta académica','book'],['Mesas de examen','file'],['Solicitudes de asistencia','calc'],['Períodos','cal']],
 administrativo:[['Inicio','home'],['Alumnos','users'],['Personal','users'],['Facturación','clock'],['Descuentos','clock'],['Recordatorios de pago','clock'],['Emisión mensual','cal'],['Aprobaciones','okc'],['Financiero','clock'],['Constancias','file'],['Solicitudes de asistencia','calc'],['Banco de materias','book'],['Mesas de examen','file']],
 director:[['Inicio','home'],['Alumnos','users'],['Personal','users'],['Aprobaciones','okc'],['Banco de materias','book'],['Esquemas de evaluación','clip'],['Mesas de examen','file'],['Facturación','clock'],['Descuentos','clock'],['Recordatorios de pago','clock'],['Emisión mensual','cal'],['Financiero','clock']]
};
const ROLES={docente:['Docente','Mariana Ferreyra'],preceptor:['Preceptor','Lorena Quiroga'],administrativo:['Administrativo','Sergio Paz'],director:['Director','Dr. Alberto Sosa']};
const DOCENTES=['Mariana Ferreyra','Ricardo Campos','Julieta Núñez','Hernán Molina'];
let rid=100;
const R=(name,dni,career,att,status,score,extra)=>({id:++rid,name,dni,career,att,status,score,grad:false,rev:null,...extra});
const TDS='Tec. Desarrollo de Software',TAS='Tec. Análisis de Sistemas';
const BOARDS=[
 {id:41,subject:'Bases de Datos',kind:'Carrera',career:TDS,date:'2026-10-30T18:00',room:'Aula 4',status:'SCHEDULED',trib:['Mariana Ferreyra','Ricardo Campos','Julieta Núñez'],rs:'2026-10-16T08:00',re:'2026-10-28T23:59',rows:[
  R('Valentina Suárez','41.208.331',TDS,1,'REGISTERED',8),R('Matías Gómez','40.117.552',TDS,2,'REGISTERED',null),R('Lucía Romero','42.330.918',TDS,1,'WITHDRAWN',null),
  R('Franco Cabral','39.884.120',TDS,1,'REGISTERED',3),R('Camila Ortiz','42.015.774',TDS,1,'REGISTERED',9,{grad:true}),
  R('Tomás Aguirre','41.662.903',TDS,1,'REGISTERED',null,{rev:{by:'Mariana Ferreyra',at:'04/11',reason:'La nota se cargó en el alumno equivocado.'}}),R('Sofía Benítez','40.559.218',TAS,3,'REGISTERED',null)]},
 {id:47,subject:'Sistemas Operativos',kind:'Carrera',career:TAS,date:'2026-11-03T16:00',room:'Lab 2',status:'SCHEDULED',trib:['Mariana Ferreyra','Hernán Molina'],rs:'2026-10-19T08:00',re:'2026-11-01T23:59',rows:[
  R('Brenda Luna','41.774.205',TAS,1,'REGISTERED',null),R('Nicolás Paredes','40.902.116',TAS,2,'REGISTERED',null),R('Julián Ferrari','42.118.349',TAS,1,'REGISTERED',null)]},
 {id:44,subject:'Programación I',kind:'Carrera',career:TDS,date:'2026-11-12T09:00',room:'Aula 3',status:'SCHEDULED',trib:['Mariana Ferreyra','Ricardo Campos'],rs:'2026-10-26T08:00',re:'2026-11-10T23:59',rows:[
  R('Agustín Medina','43.020.587',TDS,1,'REGISTERED',null),R('Micaela Sosa','42.671.440',TDS,1,'REGISTERED',null),R('Pablo Ledesma','41.309.862',TDS,2,'REGISTERED',null),R('Ailén Duarte','43.115.298',TDS,1,'REGISTERED',null),R('Rocío Vera','42.884.071',TDS,1,'WITHDRAWN',null)]},
 {id:45,subject:'Matemática II',kind:'Carrera',career:TAS,date:'2026-11-17T10:00',room:'Aula 2',status:'SCHEDULED',trib:['Ricardo Campos','Julieta Núñez'],from:'2026-11-10T10:00',rs:'2026-11-02T08:00',re:'2026-11-15T23:59',rows:[
  R('Dante Ruiz','41.993.610',TAS,1,'REGISTERED',null),R('Florencia Gil','42.447.923',TAS,2,'REGISTERED',null),R('Gonzalo Ibáñez','40.236.784',TAS,1,'REGISTERED',null)]},
 {id:48,subject:'Estadística',kind:'Carrera',career:TAS,date:'2026-11-26T11:00',room:'Aula 1',status:'SCHEDULED',trib:[],rs:'2026-11-09T08:00',re:'2026-11-24T23:59',rows:[
  R('Martina Acosta','43.201.775',TAS,1,'REGISTERED',null),R('Leandro Peralta','41.558.302',TAS,1,'REGISTERED',null)]},
 {id:42,subject:'Redes y Comunicaciones',kind:'Carrera',career:TAS,date:'2026-10-22T15:00',room:'Lab 2',status:'CLOSED',closedAt:'23/10',trib:['Mariana Ferreyra','Julieta Núñez'],rs:'2026-10-05T08:00',re:'2026-10-20T23:59',rows:[
  R('Carolina Bravo','40.771.236',TAS,1,'REGISTERED',7),R('Ezequiel Rojas','41.220.658',TAS,1,'REGISTERED',4),R('Milagros Pérez','42.509.147',TAS,2,'REGISTERED',2),R('Iván Castro','39.640.312',TAS,1,'REGISTERED',10),R('Abril Domínguez','43.067.501',TAS,1,'REGISTERED',6),R('Santiago Mora','41.891.044',TAS,1,'WITHDRAWN',null)]},
 {id:39,subject:'Álgebra',kind:'Carrera',career:TDS,date:'2026-10-02T09:00',room:'Aula 1',status:'CLOSED',closedAt:'03/10',trib:['Ricardo Campos','Hernán Molina'],rs:'2026-09-15T08:00',re:'2026-09-30T23:59',rows:[
  R('Noelia Herrera','42.116.775',TDS,1,'REGISTERED',5),R('Bruno Sánchez','41.003.289',TDS,1,'REGISTERED',8),R('Delfina Roldán','43.250.640',TDS,1,'REGISTERED',6),R('Maximiliano Cruz','40.688.931',TDS,3,'REGISTERED',4)]},
 {id:46,subject:'Inglés Técnico I',kind:'Curso',career:'Curso de Inglés Técnico',date:'2026-11-19T14:00',room:'Aula 5',status:'CANCELED',canceledAt:'04/11',reason:'Docente con licencia médica. Se vuelve a abrir en el próximo llamado.',trib:['Mariana Ferreyra','Julieta Núñez'],rs:'2026-11-02T08:00',re:'2026-11-17T23:59',rows:[
  R('Camila Ibarra','42.760.318',TDS,1,'WITHDRAWN',null),R('Joaquín Navarro','41.447.906',TDS,1,'WITHDRAWN',null),R('Valeria Torres','40.915.227',TDS,1,'WITHDRAWN',null)]}
];
const ui={role:'preceptor',view:'list',tab:'pending',boardId:null,menu:null,filter:false,subj:new Set(),drawer:false,dl:false,step:1,rs:null};
const bd=id=>BOARDS.find(b=>b.id===id);
const act=b=>b.rows.filter(r=>r.status!=='WITHDRAWN');
const graded=b=>act(b).filter(r=>r.score!=null).length;
const st=b=>b.status==='CANCELED'?'canceled':b.status==='CLOSED'?'closed':(new Date(b.date)<NOW?'pending':'scheduled');
const STATE={scheduled:['accent','Agendada'],pending:['warning','Pendiente de cierre'],closed:['neutral','Cerrada'],canceled:['danger','Cancelada']};
const pill=(t,l)=>`<span class="pill t-${t}">${l}</span>`;
const sPill=b=>{const s=STATE[st(b)];return pill(s[0],s[1])};
const dLong=i=>{const x=new Date(i);return `${x.getDate()} de ${MES[x.getMonth()]} de ${x.getFullYear()} · ${pad(x.getHours())}:${pad(x.getMinutes())}`};
const dShort=i=>{const x=new Date(i);return `${pad(x.getDate())}/${pad(x.getMonth()+1)} · ${pad(x.getHours())}:${pad(x.getMinutes())}`};
const dDay=i=>{const x=new Date(i);return `${pad(x.getDate())}/${pad(x.getMonth()+1)}`};
const ini=n=>n.replace('Dr. ','').split(' ').map(p=>p[0]).slice(0,2).join('');
const visible=()=>ui.role==='docente'?BOARDS.filter(b=>b.trib.includes(ROLES.docente[1])):BOARDS;
const isTrib=b=>b.trib.includes(ROLES.docente[1]);
const avs=t=>!t.length?'<span class="warnTx">Sin asignar</span>':`<div class="avs" style="margin:0" title="${t.join(', ')}">${t.slice(0,2).map(n=>`<div class="av">${ini(n)}</div>`).join('')}${t.length>2?`<div class="av more">+${t.length-2}</div>`:''}</div>`;

function toast(msg){const t=document.createElement('div');t.className='toast';t.innerHTML=svg('check')+`<span>${msg}</span>`;$('#toasts').appendChild(t);setTimeout(()=>t.remove(),4200)}
function dlg(html){$('#dlg').innerHTML=`<div class="ov" data-act="dlgx" data-ov="1"><div class="dlg" role="dialog" aria-modal="true" data-keep>${html}</div></div>`;const f=$('#dlg input:not([readonly]),#dlg textarea,#dlg select');if(f)f.focus()}
const dlgClose=()=>{$('#dlg').innerHTML=''};

function renderChrome(){
  const mk=Object.keys(ROLES).map(k=>`<button role="tab" aria-selected="${ui.role===k}" data-act="role" data-v="${k}">${ROLES[k][0]}</button>`).join('');
  $('#mock').innerHTML=`<div class="glass mock"><b>Control solo del mockup</b><span class="hint">Ver como</span><div class="seg" role="tablist" aria-label="Ver como">${mk}</div><button class="btn" data-act="theme" style="margin-left:auto">${svg('moon',16)}Claro / oscuro</button></div>`;
  const nav=NAVS[ui.role].map(([l,i])=>`<button class="ni${l==='Mesas de examen'?' on':''}" ${l==='Mesas de examen'?'aria-current="page" data-act="home"':''}>${svg(i)}<span>${l}</span></button>`).join('');
  const sb=`<div class="brand"><div class="logo">AB</div><div><div style="font:600 14px var(--font-heading)">Agustina Bermejo</div><div class="sm">${ROLES[ui.role][0]} · ${ROLES[ui.role][1]}</div></div></div><nav class="nav" aria-label="Menú principal">${nav}</nav><div class="out"><button class="ni">${svg('out')}<span>Cerrar sesión</span></button></div>`;
  $('#side').innerHTML=sb;
  $('#drawer').innerHTML=ui.drawer?`<div class="drawer-ov" data-act="drawer"></div><div class="drawer" role="dialog" aria-label="Menú">${sb}</div>`:'';
}

function topbar(){return `<div class="glass top"><button class="hb" data-act="drawer" aria-label="Abrir menú">${svg('menu',20)}</button><div><div style="font:600 14px var(--font-heading)">Mesas de examen</div><div class="sm">${ROLES[ui.role][0]}</div></div></div>`}

function listView(){
  const all=visible();
  const cnt=k=>all.filter(b=>st(b)===k).length;
  const tabs=[['pending',ui.role==='docente'?'Notas por cargar':'Pendientes de cierre'],['scheduled','Agendadas'],['closed','Cerradas'],['canceled','Canceladas']];
  const tabsHtml=tabs.map(([k,l])=>`<button role="tab" aria-selected="${ui.tab===k}" data-act="tab" data-v="${k}">${l}<span class="n">${cnt(k)}</span></button>`).join('');
  const inTab=all.filter(b=>st(b)===ui.tab);
  const subjects=[...new Set(inTab.map(b=>b.subject))].sort();
  const rows=inTab.filter(b=>!ui.subj.size||ui.subj.has(b.subject)).sort((a,b)=>ui.tab==='closed'?b.date.localeCompare(a.date):a.date.localeCompare(b.date));
  const fOn=ui.subj.size>0;
  const pop=ui.filter?`<div class="pop" data-keep>${subjects.map(s=>`<label><input type="checkbox" data-act="subj" data-v="${s}" ${ui.subj.has(s)?'checked':''}> ${s}</label>`).join('')||'<span class="hint">Sin materias</span>'}${fOn?`<div class="msep"></div><button class="link" data-act="subjclear">Quitar filtro</button>`:''}</div>`:'';
  const EMPTY={pending:['Todo al día','No hay mesas esperando el cierre del acta.'],scheduled:['No hay mesas agendadas','Cuando se agende una mesa la vas a ver acá.'],closed:['Todavía no hay mesas cerradas','Las mesas con acta cerrada aparecen acá.'],canceled:['No hay mesas canceladas','Las mesas canceladas quedan acá con su motivo.']};
  const body=rows.length?rows.map(b=>{
    const re=b.from?`<span class="pill t-neutral">Reprogramada desde ${dDay(b.from)}</span>`:'';
    const noTrib=!b.trib.length&&['scheduled','pending'].includes(st(b));
    return `<button class="lrow sep" data-act="open" data-v="${b.id}" aria-label="Abrir mesa de ${b.subject}">
     <div class="c-subj" style="min-width:0"><div class="nm">${b.subject}</div><div class="sm">${b.kind==='Curso'?'Curso':'Carrera'} · ${b.career}</div></div>
     <div class="c-date"><div class="nm" style="font-variant-numeric:tabular-nums">${dShort(b.date)}</div>${re}</div>
     <div class="c-room hint">${b.room}</div>
     <div class="c-cnt nm" style="font-variant-numeric:tabular-nums">${act(b).length}</div>
     <div class="c-trib">${avs(b.trib)}</div>
     <div class="c-state">${sPill(b)}</div>
     <div class="c-meta only-m hint" style="gap:10px;flex-wrap:wrap"><span>${act(b).length} inscriptos</span><span>${b.room}</span>${noTrib?'<span class="warnTx">Sin tribunal</span>':''}</div>
     <div class="c-chev only-d" style="color:var(--ink-faint)">${svg('chev',16)}</div></button>`}).join(''):`<div class="empty">${svg('file',32)}<h3>${EMPTY[ui.tab][0]}</h3><div>${ui.subj.size?'Ninguna mesa coincide con el filtro de materia.':EMPTY[ui.tab][1]}</div>${ui.subj.size?'<button class="btn" data-act="subjclear">Quitar filtro</button>':''}</div>`;
  const scope=ui.role==='docente'?`<div class="banner b-info">${svg('info')}<div>Ves solo las mesas donde sos parte del tribunal.</div></div>`:'';
  return `${topbar()}<div class="head"><div><h1>Mesas de examen</h1><div class="sub">${ui.role==='director'?'Consulta de todas las mesas del instituto.':ui.role==='docente'?'Tus mesas como integrante del tribunal.':'Todas las mesas del instituto.'}</div></div></div>
  ${scope}<div class="seg" role="tablist" aria-label="Estado de la mesa" style="align-self:flex-start;max-width:100%">${tabsHtml}</div>
  <div class="glass card stag" style="padding:8px"><div class="th lrow" style="min-height:0;padding-block:10px"><div class="c-subj" style="position:relative"><button class="fbtn${fOn?' on':''}" data-act="filter" aria-haspopup="true" aria-expanded="${ui.filter}">Materia ${svg('funnel',13)}${fOn?`<span>(${ui.subj.size})</span>`:''}</button>${pop}</div><div>Fecha y hora</div><div>Aula</div><div>Inscriptos</div><div>Tribunal</div><div>Estado</div><div></div></div>${body}</div>`;
}

function crumb(b,extra){return `<nav class="crumb" aria-label="Ruta"><button data-act="back">Mesas de examen</button><span>/</span>${extra?`<button data-act="open" data-v="${b.id}">${b.subject}</button><span>/</span><span>${extra}</span>`:`<span>${b.subject}</span>`}</nav>`}

function rowItems(b,r){
  const s=st(b),items=[];
  if(r.status==='WITHDRAWN')return items;
  if(ui.role==='docente'&&isTrib(b)&&s==='pending'){
    if(r.score==null)items.push(['grade',r.id,'Cargar nota']);else{items.push(['grade',r.id,'Corregir nota']);items.push(['revert',r.id,'Revertir nota',1])}
  }
  if((ui.role==='preceptor'||ui.role==='administrativo')&&r.score==null&&(s==='pending'||s==='scheduled'))items.push(['baja',r.id,'Dar de baja',1]);
  if(ui.role==='director'&&r.score!=null&&(s==='pending'||s==='closed'))items.push(['revert',r.id,'Revertir nota',1]);
  return items;
}

function detailView(){
  const b=bd(ui.boardId),s=st(b),a=act(b),g=graded(b),r=ui.role;
  const mine=r==='docente'&&isTrib(b),staff=r==='preceptor'||r==='administrativo';
  const missing=a.length-g;
  const ban=[];
  if(s==='canceled')ban.push(`<div class="banner b-danger">${svg('alert')}<div><b>Mesa cancelada el ${b.canceledAt}.</b> Motivo: ${b.reason}<br><span class="hint">Las inscripciones pasaron a "Dado de baja" y el intento se devolvió a cada alumno.</span></div></div>`);
  if(s==='closed')ban.push(`<div class="banner b-neutral">${svg('info')}<div><b>Acta cerrada el ${b.closedAt}.</b> ${r==='docente'?'Ya no podés cargar ni revertir notas. Solo Dirección puede revertir una nota, con motivo.':r==='director'?'Podés revertir una nota con motivo si hace falta.':'La mesa queda en solo lectura.'}</div></div>`);
  if(s==='pending'&&mine&&!missing)ban.push(`<div class="banner b-info">${svg('check')}<div><b>Están las ${a.length} notas cargadas.</b> Preceptoría cierra el acta. Hasta entonces podés revertir una nota.</div></div>`);
  if(s==='pending'&&mine)ban.push(`<div class="banner b-info">${svg('info')}<div>La mesa ya se tomó. Cargá las notas finales: la materia del alumno se actualiza al guardar. Podés revertir una nota hasta que se cierre el acta.</div></div>`);
  if(s==='pending'&&staff)ban.push(`<div class="banner b-warn">${svg('alert')}<div><b>Esta mesa espera el cierre del acta.</b> ${missing?`Faltan ${missing} de ${a.length} notas.`:'Están todas las notas cargadas.'}</div></div>`);
  if(s==='scheduled'&&mine)ban.push(`<div class="banner b-info">${svg('info')}<div>Podrás cargar notas a partir del ${dDay(b.date)}, después del examen.</div></div>`);
  if(ui.role==='director'&&s==='pending')ban.push(`<div class="banner b-neutral">${svg('info')}<div>Desde esta pantalla solo podés consultar y revertir notas. Cargar notas y cerrar el acta lo hacen el tribunal y Preceptoría.</div></div>`);
  let cta='';
  if(mine&&s==='pending'&&missing)cta=`<button class="btn grad" data-act="gradeNext">Cargar notas (${missing} pendientes)</button>`;
  if(staff&&s==='pending')cta=`<button class="btn grad" data-act="closeActa">Cerrar acta</button>`;
  const dl=!(s==='pending'||s==='closed')?'':`<button class="btn" data-act="acta" ${ui.dl?'disabled':''}>${ui.dl?'<span class="spin"></span>Generando…':svg('dl',16)+'Descargar acta (PDF)'}</button>`;
  const more=(staff&&(s==='pending'||s==='scheduled'))?`<div style="position:relative"><button class="btn" data-act="menu" data-v="more" aria-haspopup="true" aria-expanded="${ui.menu==='more'}">Más acciones ${svg('chev',14)}</button>${ui.menu==='more'?`<div class="menu" style="top:42px" data-keep><button class="mi" data-act="resched">Reprogramar mesa</button><div class="msep"></div><button class="mi d" data-act="cancel">Cancelar mesa</button></div>`:''}</div>`:'';
  const wOpen=NOW>=new Date(b.rs)&&NOW<=new Date(b.re);
  const third=(s==='pending'||s==='closed')?`<div class="glass stat"><div class="lbl">Notas cargadas</div><div class="num">${g}<span style="font-size:16px;color:var(--ink-faint)"> / ${a.length}</span></div><div class="bar" role="progressbar" aria-valuenow="${g}" aria-valuemax="${a.length}"><i style="width:${a.length?g/a.length*100:0}%"></i></div></div>`
   :s==='canceled'?`<div class="glass stat"><div class="lbl">Inscripciones</div><div class="num" style="font-size:18px">Dadas de baja</div><div class="hint">Intento devuelto</div></div>`
   :`<div class="glass stat"><div class="lbl">Ventana de inscripción</div><div class="num" style="font-size:20px">${wOpen?'Abierta':'Cerrada'}</div><div class="hint">${dDay(b.rs)} al ${dDay(b.re)}</div></div>`;
  const canAssign=staff&&(s==='pending'||s==='scheduled');
  const showScore=s!=='scheduled'&&s!=='canceled';
  const rows=b.rows.map(x=>{
    const its=rowItems(b,x),key='r'+x.id;
    const m=its.length?`<div style="position:relative"><button class="btn ic" data-act="menu" data-v="${key}" aria-haspopup="true" aria-expanded="${ui.menu===key}" aria-label="Acciones de ${x.name}"><svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor">${ICON.more}</svg></button>${ui.menu===key?`<div class="menu" data-keep>${its.map(i=>(i[3]?'<div class="msep"></div>':'')+`<button class="mi${i[0]==='revert'||i[0]==='baja'?' d':''}" data-act="${i[0]}" data-v="${i[1]}">${i[2]}</button>`).join('').replace('<div class="msep"></div>','')}</div>`:''}</div>`:'<span class="sm">—</span>';
    const sp=x.status==='WITHDRAWN'?pill('neutral','Dado de baja'):x.score!=null?pill('success','Rindió'):x.rev?pill('neutral','Nota revertida'):pill('accent','Anotado');
    const note=x.rev?`<div class="sm">Nota revertida el ${x.rev.at} por ${x.rev.by}: «${x.rev.reason}»</div>`:'';
    const gr=x.grad?`<div class="warnTx" style="margin-top:2px">Tiene una solicitud de egreso activa</div>`:'';
    return `<div class="arow sep"><div class="c-name" style="min-width:0"><div class="nm">${x.name}</div><div class="sm">DNI ${x.dni}</div>${note}${gr}</div>
      <div class="c-car hint" data-l="Carrera">${x.career}</div><div class="c-att hint" data-l="Intento">${x.att}°</div>
      <div class="c-score nm" data-l="Nota" style="font-variant-numeric:tabular-nums">${x.score??'—'}</div><div class="c-state">${sp}</div><div class="c-act">${m}</div></div>`}).join('');
  return `${topbar()}${crumb(b)}
  <div class="head"><div><h1>${b.subject}</h1><div class="sub">${dLong(b.date)} · ${b.room}</div><div style="display:flex;gap:8px;margin-top:8px;flex-wrap:wrap">${sPill(b)}${b.from?pill('neutral','Reprogramada desde '+dDay(b.from)):''}<span class="sm" style="align-self:center">${b.kind==='Curso'?'Curso':'Carrera'} · ${b.career}</span></div></div>
   <div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center">${dl}${more}${cta}</div></div>
  ${ban.join('')}
  <div class="stats stag"><div class="glass stat"><div class="lbl">Inscriptos</div><div class="num">${a.length}</div></div>
   <div class="glass stat"><div class="lbl">Tribunal</div><div class="avs" style="min-height:30px">${b.trib.length?b.trib.map(n=>`<div class="av" title="${n}">${ini(n)}</div>`).join(''):'<span class="warnTx">Sin asignar</span>'}</div>${canAssign?`<button class="link" data-act="tribunal">${b.trib.length?'Cambiar tribunal':'Asignar tribunal'}</button>`:''}</div>${third}</div>
  <div class="glass card" style="padding:8px"><h2 style="font-size:16px;padding:10px 14px 4px">Alumnos anotados</h2>
   <div class="th arow" style="min-height:0;padding-block:10px"><div>Alumno</div><div>Carrera</div><div>Intento</div><div>${showScore?'Nota final':'Nota'}</div><div>Estado</div><div></div></div>${rows||`<div class="empty"><h3>Todavía no hay alumnos anotados</h3></div>`}</div>`;
}

function reschedView(){
  const b=bd(ui.boardId),x=ui.rs;
  const steps=`<div class="steps"><div class="st ${ui.step===1?'on':'done'}"><i>${ui.step===1?'1':svg('check',15)}</i>Nuevos datos</div><div class="line"></div><div class="st ${ui.step===2?'on':''}"><i>2</i>Confirmar</div></div>`;
  let body='';
  if(ui.step===1){
    body=`<div class="glass card" style="display:flex;flex-direction:column;gap:14px"><div class="form">
     <div class="fld"><label for="f-exam">Fecha y hora del examen</label><input class="in" id="f-exam" type="datetime-local" value="${x.exam}" oninput="rsUp()"></div>
     <div class="fld"><label for="f-room">Aula</label><input class="in" id="f-room" value="${x.room}" oninput="rsUp()"></div>
     <div class="fld"><label for="f-rs">Inscripción desde</label><input class="in" id="f-rs" type="datetime-local" value="${x.rs}" oninput="rsUp()"></div>
     <div class="fld"><label for="f-re">Inscripción hasta</label><input class="in" id="f-re" type="datetime-local" value="${x.re}" oninput="rsUp()"></div></div>
     <div class="err" id="rs-err" role="alert"></div>
     <div class="banner b-info">${svg('info')}<div>Las ${act(b).length} inscripciones se mantienen. Los alumnos y el tribunal reciben un aviso con la fecha nueva.</div></div>
     <div class="foot"><button class="btn" data-act="open" data-v="${b.id}">Descartar cambios</button><button class="btn grad" id="rs-next" data-act="rsNext" disabled>Continuar</button></div></div>`;
  }else{
    const o={exam:b.date,room:b.room,rs:b.rs,re:b.re};
    const diffD=Math.round((new Date(x.exam)-new Date(o.exam))/864e5);
    const row=(l,h,n,d,ch)=>`<tr><td><b>${l}</b></td><td>${h}</td><td>${n}</td><td style="${ch?'color:var(--warning-ink);font-weight:700':'color:var(--ink-faint)'}">${d}</td></tr>`;
    const dd=(a,c)=>a===c?['Sin cambios',0]:[`${Math.round((new Date(c)-new Date(a))/36e5/24*10)/10>0?'+':''}${Math.round((new Date(c)-new Date(a))/864e5*10)/10} días`,1];
    const ex=dd(o.exam,x.exam),s1=dd(o.rs,x.rs),s2=dd(o.re,x.re);
    body=`<div class="glass card" style="display:flex;flex-direction:column;gap:14px"><h2 style="font-size:16px">Revisá los cambios</h2><div style="overflow-x:auto"><table class="dt"><thead><tr><th></th><th>Hoy</th><th>Nuevo</th><th>Diferencia</th></tr></thead><tbody>
     ${row('Examen',dLong(o.exam),dLong(x.exam),ex[0],ex[1])}${row('Inscripción desde',dShort(o.rs),dShort(x.rs),s1[0],s1[1])}${row('Inscripción hasta',dShort(o.re),dShort(x.re),s2[0],s2[1])}${row('Aula',o.room,x.room,o.room===x.room?'Sin cambios':'Cambia',o.room!==x.room)}</tbody></table></div>
     <div class="banner b-warn">${svg('alert')}<div>Se mantienen ${act(b).length} inscripciones. Se avisa a ${act(b).length} alumnos y a ${b.trib.length} docentes del tribunal.</div></div>
     <div class="foot"><button class="btn" data-act="rsBack">Volver</button><button class="btn grad" data-act="rsOk">Confirmar reprogramación</button></div></div>`;
  }
  return `${topbar()}${crumb(b,'Reprogramar')}<div class="head"><div><h1>Reprogramar mesa</h1><div class="sub">${b.subject} · hoy ${dLong(b.date)}</div></div></div>${steps}${body}`;
}
function rsUp(){
  const b=bd(ui.boardId),x=ui.rs;
  x.exam=$('#f-exam').value;x.room=$('#f-room').value.trim();x.rs=$('#f-rs').value;x.re=$('#f-re').value;
  let e='';
  if(!x.exam||!x.rs||!x.re)e='Completá las tres fechas.';
  else if(new Date(x.exam)<=NOW)e='La fecha del examen tiene que ser posterior a hoy.';
  else if(x.exam.slice(0,10)==='2026-11-23')e='El 23 de noviembre es feriado (Día de la Soberanía Nacional). Elegí otro día.';
  else if(new Date(x.re)>=new Date(x.exam))e='La inscripción tiene que cerrar antes del examen.';
  else if(new Date(x.rs)>=new Date(x.re))e='La inscripción tiene que abrir antes de cerrar.';
  const changed=x.exam!==b.date||x.room!==b.room||x.rs!==b.rs||x.re!==b.re;
  $('#rs-err').textContent=e;$('#rs-next').disabled=!!e||!changed;
}

function render(){
  renderChrome();
  $('#main').innerHTML=ui.view==='list'?listView():ui.view==='detail'?detailView():reschedView();
  if(ui.view==='resched'&&ui.step===1)rsUp();
}

function gradeDlg(rowId,fromNext){
  const b=bd(ui.boardId),x=b.rows.find(r=>r.id===rowId),corr=x.score!=null;
  const nxt=act(b).find(r=>r.score==null&&r.id!==rowId);
  dlg(`<h2>${corr?'Corregir nota final':'Cargar nota final'}</h2><p>${x.name} · DNI ${x.dni}<br>${b.subject}, ${dLong(b.date)}</p>
   <div class="fld"><label for="g-sc">Nota final (1 a 10)</label><input class="in" id="g-sc" type="number" min="1" max="10" step="1" value="${corr?x.score:''}" oninput="gChk(${corr})"></div>
   <div class="fld"><label for="g-dt">Fecha del examen</label><input class="in" id="g-dt" value="${dLong(b.date)}" readonly></div>
   ${corr?`<div class="fld"><label for="g-mt">Motivo de la corrección</label><textarea class="in" id="g-mt" oninput="gChk(true)"></textarea></div>`:''}
   <div class="banner b-info">${svg('info')}<div>Al guardar, la materia del alumno se actualiza y el alumno ve la nota enseguida.</div></div>
   <div class="foot"><button class="btn" data-act="dlgx">Cancelar</button>${nxt&&!corr?`<button class="btn" id="g-ok2" data-act="gradeSave" data-v="${rowId}" data-n="1" disabled>Guardar</button><button class="btn grad" id="g-ok" data-act="gradeSave" data-v="${rowId}" data-n="${nxt.id}" disabled>Guardar y siguiente</button>`:`<button class="btn grad" id="g-ok" data-act="gradeSave" data-v="${rowId}" data-n="0" disabled>Guardar nota</button>`}</div>`);
  gChk(corr);
}
function gChk(corr){const v=+$('#g-sc').value,ok=Number.isInteger(v)&&v>=1&&v<=10&&(!corr||$('#g-mt').value.trim());['#g-ok','#g-ok2'].forEach(s=>{const e=$(s);if(e)e.disabled=!ok})}
function reasonDlg(title,body,btn,act2,id){
  dlg(`<h2>${title}</h2>${body}<div class="fld"><label for="m-mt">Motivo (obligatorio)</label><textarea class="in" id="m-mt" oninput="$('#m-ok').disabled=!this.value.trim()"></textarea></div><div class="foot"><button class="btn" data-act="dlgx">Volver</button><button class="btn dest" id="m-ok" data-act="${act2}" data-v="${id||''}" disabled>${btn}</button></div>`);
}
function blockDlg(title,msg){dlg(`<h2>${title}</h2><div class="banner b-warn">${svg('alert')}<div>${msg}</div></div><div class="foot"><button class="btn grad" data-act="dlgx">Entendido</button></div>`)}

const A={
 role(d){ui.role=d.v;ui.view='list';ui.boardId=null;ui.tab='pending';ui.subj=new Set();ui.menu=null;ui.filter=false;render()},
 theme(){const r=document.documentElement,dark=r.dataset.theme?r.dataset.theme==='dark':matchMedia('(prefers-color-scheme: dark)').matches;r.dataset.theme=dark?'light':'dark';render()},
 drawer(){ui.drawer=!ui.drawer;render()},
 home(){ui.drawer=false;ui.view='list';render()},
 tab(d){ui.tab=d.v;ui.subj=new Set();ui.filter=false;render()},
 filter(){ui.filter=!ui.filter;render()},
 subj(d){ui.subj.has(d.v)?ui.subj.delete(d.v):ui.subj.add(d.v);render()},
 subjclear(){ui.subj=new Set();ui.filter=false;render()},
 open(d){ui.boardId=+d.v;ui.view='detail';ui.menu=null;ui.dl=false;dlgClose();render();scrollTo(0,0)},
 back(){ui.view='list';ui.boardId=null;render()},
 menu(d){ui.menu=ui.menu===d.v?null:d.v;render()},
 acta(){ui.dl=true;render();setTimeout(()=>{ui.dl=false;toast(`acta-mesa-${ui.boardId}.pdf lista. En el producto se descarga el archivo.`);render()},1100)},
 gradeNext(){const b=bd(ui.boardId);gradeDlg(act(b).find(r=>r.score==null).id)},
 grade(d){ui.menu=null;render();gradeDlg(+d.v)},
 gradeSave(d){const b=bd(ui.boardId),x=b.rows.find(r=>r.id===+d.v),v=+$('#g-sc').value;
  x.score=v;x.rev=null;dlgClose();render();toast(`Nota guardada: ${x.name}, ${v}. ${v>=4?'La materia pasó a Aprobada.':'La materia sigue Regular.'}`);
  if(d.n&&d.n!=='1')gradeDlg(+d.n)},
 revert(d){ui.menu=null;render();const b=bd(ui.boardId),x=b.rows.find(r=>r.id===+d.v);
  if(x.grad){blockDlg('No se puede revertir esta nota',`${x.name} tiene una solicitud de egreso activa que se generó con esta nota. Dirección tiene que cancelar esa solicitud antes de revertir.${ui.role==='director'?' Podés hacerlo desde Aprobaciones.':''}`);return}
  reasonDlg('Revertir nota final',`<p>${x.name} · nota ${x.score} en ${b.subject}.</p><ul><li>La nota se elimina y la materia vuelve a Regular.</li><li>Queda registrado quién la revirtió, cuándo y por qué.</li><li>Después se puede cargar una nota nueva${st(b)==='closed'?' (con el acta cerrada solo Dirección)':''}.</li></ul>`,'Revertir nota','revertOk',x.id)},
 revertOk(d){const b=bd(ui.boardId),x=b.rows.find(r=>r.id===+d.v);const why=$('#m-mt').value.trim();x.rev={by:ROLES[ui.role][1],at:'05/11',reason:why};x.score=null;dlgClose();render();toast(`Nota revertida. ${x.name} vuelve a figurar como Regular.`)},
 baja(d){ui.menu=null;const b=bd(ui.boardId),x=b.rows.find(r=>r.id===+d.v);x.status='WITHDRAWN';render();toast(`${x.name} quedó dado de baja de la mesa.`)},
 closeActa(){const b=bd(ui.boardId),m=act(b).length-graded(b);
  dlg(`<h2>¿Cerrar el acta de esta mesa?</h2><p>${graded(b)} de ${act(b).length} notas cargadas.</p>${m?`<div class="banner b-warn">${svg('alert')}<div>${m} ${m===1?'alumno queda':'alumnos quedan'} sin nota. Después de cerrar ya no se pueden cargar.</div></div>`:''}<ul><li>La mesa queda en solo lectura.</li><li>El docente ya no puede revertir notas; solo Dirección, con motivo.</li></ul><div class="foot"><button class="btn" data-act="dlgx">Volver</button><button class="btn grad" data-act="closeOk">Cerrar acta</button></div>`)},
 closeOk(){const b=bd(ui.boardId);b.status='CLOSED';b.closedAt='05/11';dlgClose();render();toast('Acta cerrada. La mesa quedó en solo lectura.')},
 cancel(){ui.menu=null;render();const b=bd(ui.boardId),n=graded(b);
  if(n){blockDlg('No se puede cancelar esta mesa',`Ya hay ${n} ${n===1?'nota final cargada':'notas finales cargadas'}. Pedile al docente del tribunal o a Dirección que las reviertan y después cancelá la mesa.`);return}
  reasonDlg('Cancelar mesa',`<p>${b.subject} · ${dLong(b.date)}</p><ul><li>Se dan de baja las ${act(b).length} inscripciones y se devuelve el intento a cada alumno.</li><li>Se avisa a ${act(b).length} alumnos y a ${b.trib.length} docentes del tribunal.</li><li>No se puede deshacer.</li></ul>`,'Cancelar mesa','cancelOk')},
 cancelOk(){const b=bd(ui.boardId);b.status='CANCELED';b.canceledAt='05/11';b.reason=$('#m-mt').value.trim();b.rows.forEach(r=>r.status='WITHDRAWN');dlgClose();render();toast('Mesa cancelada. Los alumnos recibieron el aviso.')},
 tribunal(){ui.menu=null;const b=bd(ui.boardId),av=DOCENTES.filter(n=>!b.trib.includes(n));
  dlg(`<h2>Asignar tribunal</h2><p>Elegí un docente para sumarlo al tribunal de esta mesa.</p><div class="fld"><label for="t-sel">Docente</label><select class="in" id="t-sel" onchange="$('#t-ok').disabled=!this.value"><option value="">Elegí un docente</option>${av.map(n=>`<option>${n}</option>`).join('')}</select></div><div class="foot"><button class="btn" data-act="dlgx">Cerrar</button><button class="btn grad" id="t-ok" data-act="tribOk" disabled>Agregar al tribunal</button></div>`)},
 tribOk(){const b=bd(ui.boardId),n=$('#t-sel').value;b.trib.push(n);dlgClose();render();toast(`${n} se sumó al tribunal.`)},
 resched(){ui.menu=null;const b=bd(ui.boardId),n=graded(b);
  if(n){render();blockDlg('No se puede reprogramar esta mesa',`Ya hay ${n} ${n===1?'nota final cargada':'notas finales cargadas'}: el examen se tomó. Pedile al docente del tribunal o a Dirección que las reviertan antes de reprogramar.`);return}
  ui.rs={exam:b.date,room:b.room,rs:b.rs,re:b.re};ui.step=1;ui.view='resched';render();scrollTo(0,0)},
 rsNext(){ui.step=2;render()},rsBack(){ui.step=1;render()},
 rsOk(){const b=bd(ui.boardId),x=ui.rs;b.from=b.date;b.date=x.exam;b.room=x.room;b.rs=x.rs;b.re=x.re;ui.view='detail';render();toast(`Mesa reprogramada. Se avisó a ${act(b).length} alumnos y ${b.trib.length} docentes.`)},
 dlgx(d,e){if(d.ov&&e.target!==e.currentTarget)return;dlgClose()}
};
document.addEventListener('click',e=>{
  const el=e.target.closest('[data-act]');
  if(!el){if(e.target.closest('[data-keep]'))return;if(ui.menu||ui.filter){ui.menu=null;ui.filter=false;render()}return}
  if(el.dataset.act==='dlgx'&&el.dataset.ov&&e.target!==el)return;
  const keepPop=el.dataset.act==='subj';
  if(!['menu','filter','subj'].includes(el.dataset.act)&&(ui.menu||ui.filter)&&!keepPop){ui.menu=null;ui.filter=false}
  A[el.dataset.act](el.dataset,e);
});
document.addEventListener('keydown',e=>{if(e.key==='Escape'){if($('#dlg').innerHTML)dlgClose();else if(ui.menu||ui.filter||ui.drawer){ui.menu=null;ui.filter=false;ui.drawer=false;render()}}});
render();
</script>

```
