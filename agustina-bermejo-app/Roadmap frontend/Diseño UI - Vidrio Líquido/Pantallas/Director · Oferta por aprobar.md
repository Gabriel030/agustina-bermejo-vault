---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Aprobaciones
rol: Director
archivo original: DirectorOfertaPorAprobar.html
artifact: https://claude.ai/artifact/3KiNa9qmuApNvREPTQUhAs
diseño: Dirección B (Claridad Operativa), títulos en Sora y texto en Manrope
estado: mockup en revisión
---

# Director · Oferta por aprobar

> Rehecho el 8-nov en Dirección B (tokens de la sección 4 de [[26-A Dirección B tokens y primitivos]]): fondo plano, sin vidrio ni sombras de glow, cards con borde, radios 8/12/16, botón primario sólido con borde, tabs con indicador sólido, sidebar plano. Tipografía según la decisión D1: Sora en títulos (h1, h2, h3 y títulos de fila), Manrope en el texto. El contenido y los flujos no cambian respecto de la versión en Vidrio Líquido.

Resuelve el hallazgo B2 de [[Análisis - Flujos de punta a punta por rol (8-nov)]]: Preceptoría envía un ciclo de oferta a aprobación pero el Director no tenía dónde aprobarlo o rechazarlo (la aprobación activa las comisiones), ni dónde decidir los pedidos de modificación de comisiones ya aprobadas. Ruta propuesta: `/director/aprobaciones/oferta-academica`, entrando desde una tarjeta nueva en [[Director · Aprobaciones]].

## Qué define
- Hub de Aprobaciones: una `StatCard` "Oferta por aprobar" (ciclos + cambios). Sin preview nueva ni badge en el menú.
- Campana: notificación cuando Preceptoría envía un ciclo o pide un cambio; cuenta no leídas y lleva a la pestaña correspondiente.
- Bandeja con tabs `segmented`: Ciclos, Cambios de comisión, Historial (solo ciclos). Abre en la pestaña que tiene pendientes. Filtros tipo Excel en Carrera/curso, Período, Carrera (cambios) y Año/Resultado (historial).
- Detalle de ciclo: comisiones con materia, turno, horarios y aulas, docentes y cupo; carga docente; comparación con el ciclo anterior; panel "Si aprobás"; cruces de aula y docente antes de decidir. Barra fija con Rechazar y Aprobar ciclo, confirmación en dos pasos (sin Dialog).
- Rechazo con motivo obligatorio (mínimo 10 caracteres) y vista de lo que recibe Preceptoría.
- Cambio de comisión: fila expandible solo para ver; detalle propio con tabla Hoy / Propuesto / Diferencia y la misma barra de decisión.
- Estados: normal, con cruces, cargando, vacío, error de carga, ya decidido por otra persona.
- Responsive: bajo 760 px el menú pasa a hamburguesa y las tablas a tarjetas.

## Datos nuevos que supone del backend
Fecha y persona que envía el ciclo; cantidad de comisiones en el listado; listado de cambios pendientes (también cursos, hoy no traen propuesta) con quién los pidió; chequeo previo de cruces para ciclos y cambios; inscriptos por comisión; tipos de notificación nuevos y aviso a Preceptoría al decidir; `CYCLE_NOT_PENDING_APPROVAL` en `ALREADY_DECIDED_CODES`.

## Componentes a usar
- `PageContainer`, `GlassCard`, `StatCard`, `Tabs` segmented + `TabCount`, `StatusPill`, `EmptyState`, `Skeleton`, `LoadErrorState`, `Button` (un solo `gradient`), `Input` readOnly, `Breadcrumb`/link "← Volver", toast (`sonner`), `NotificationBell`.
- `DataTable` + `ColumnFilter` (TanStack, filas expandibles, tarjetas bajo 768 px) para las cuatro tablas.
- `ModalMotivo` (extender con un bloque `children` para el aviso a Preceptoría) y `UnavailableRequestState`.
- Barra fija de decisión y panel de consecuencias: mismo patrón que `AuthorizationRequestDetailPage` (billing).
- Diff Hoy / Propuesto: patrón de `AmountDiffTable`.
- Componente nuevo: ninguno; solo la extensión de `ModalMotivo`.

## Revisión ux-advisor (Dirección B, tercera pasada)
Tokens B verificados uno por uno contra la sección 4; sin blur, glow ni color literal; contraste AA medido en todos los pares pedidos. Corregido: el velo de los modales era claro en oscuro (ahora `--overlay-bg` fijo oscuro), faltaba el banner de resultado en el detalle del ciclo, el hover oscuro del primario mezclaba con negro (ahora con blanco), contador de tabs sin forma de chip, tinte de filas cambiadas perdido en tarjeta, radios literales por token, bordes de alertas y botón destructivo. Pendiente para la implementación: `--row-hover` y `--row-selected` (tokens G0 sin valor fijado), `thead` pegajoso dentro de scroll horizontal, popover de filtros con portal de Radix. Verificado visualmente en navegador a 1440 claro, 1440 oscuro (con cruces) y 390 claro; el modal y el drawer móvil no los vi renderizados.

### Revisiones anteriores (Vidrio Líquido)
Primera pasada (incorporado): se descartó la pestaña de cambios como promesa sin backend y se declaró el endpoint; se renombró lo que dependía de datos inexistentes (enviado por/cuándo) como dato nuevo; se reemplazó el Dialog por confirmación en dos pasos en la barra fija; la fila expandible solo muestra el diff y la decisión va en página propia; sin badge en el menú; hub con una sola tarjeta nueva; quitados cupo total, filtro en "Enviado por" y columna "Cambia"; agregados cruces antes de aprobar, comparación con el ciclo anterior y carga docente.
Segunda pasada (incorporado): hamburguesa y tarjetas a 390 px; botón bloqueado con `aria-disabled` y motivo asociado; campana con no leídas propias; `--danger-ink` en pills y alertas; notas de implementación fuera del lienzo; datos de cruces coherentes con la tabla y filas resaltadas; tablas hermanas con fila clickeable y chevron; el nombre de la columna ordena y el filtro es un botón aparte; textos del rechazo corregidos; estados error y "ya decidido" también en el cambio; filtro por año en el historial; tabs con `aria-controls` y panel; foco visible; al decidir vuelve a la bandeja con toast; "Rechazar" precarga los cruces como motivo.
Pendiente o descartado: devolver el foco al popover de filtro tras cada render (limitación del mockup; Radix lo resuelve); paginación del historial (se documenta para la implementación); agrupar el menú del Director en secciones (fuera de alcance de esta pantalla).

## Código fuente
```html
<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Oferta por aprobar</title></head><body><link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap"><style>
:root{
--bg1:oklch(97.3% 0.003 265);--bg2:var(--bg1);--bg3:var(--bg1);--surface:oklch(100% 0 0);--table-head:oklch(96% 0.005 258);--border:oklch(92.1% 0.009 265);
--ink:oklch(23.3% 0.024 274);--ink-soft:oklch(44.8% 0.034 270);--ink-faint:oklch(51.5% 0.033 270);
--accent:oklch(50.2% 0.092 226);--accent-2:var(--accent);--accent-soft:oklch(94.8% 0.018 218);--on-accent:oklch(100% 0 0);
--success:oklch(51.8% 0.110 158);--success-bg:oklch(95.2% 0.022 160);--success-ink:oklch(40.8% 0.082 160);
--warning:oklch(56.5% 0.128 65);--warning-bg:oklch(95.8% 0.038 85);--warning-ink:oklch(45.4% 0.100 68);
--danger:oklch(54.3% 0.174 30);--danger-bg:oklch(93.9% 0.025 27);--danger-ink:oklch(49.0% 0.160 30);
--neutral-bg:oklch(94.2% 0.007 261);--neutral-ink:oklch(43.3% 0.032 271);--dialog-bg:var(--surface);--shimmer-hi:oklch(100% 0 0 / 0.7);
--sh-overlay:0 8px 24px -8px oklch(23% 0.024 274 / 0.18);--overlay-bg:color-mix(in oklch,oklch(23.3% 0.024 274) 55%,transparent);
--font-h:'Sora','Manrope',system-ui,sans-serif;--font-b:'Manrope',system-ui,sans-serif;
--r-control:8px;--r-seg:6px;--r-card:12px;--r-dialog:16px;--row-h:48px;color-scheme:light}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){
--bg1:oklch(19.2% 0.015 272);--bg2:var(--bg1);--bg3:var(--bg1);--surface:oklch(23.2% 0.020 272);--table-head:oklch(27% 0.023 270);--border:oklch(32.6% 0.026 270);
--ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
--accent:oklch(76.9% 0.104 218);--accent-2:var(--accent);--accent-soft:oklch(30% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
--success:oklch(76.1% 0.135 157);--success-bg:oklch(28.3% 0.045 154);--success-ink:var(--success);
--warning:oklch(79.4% 0.134 81);--warning-bg:oklch(29.1% 0.041 85);--warning-ink:var(--warning);
--danger:oklch(74% 0.126 28);--danger-bg:oklch(27% 0.046 27);--danger-ink:var(--danger);
--neutral-bg:oklch(28.6% 0.023 271);--neutral-ink:oklch(78.7% 0.023 272);--dialog-bg:oklch(26% 0.021 272);--shimmer-hi:oklch(50% 0.02 260 / 0.9);
--sh-overlay:0 8px 24px -8px rgb(0 0 0 / 0.5);--overlay-bg:color-mix(in oklch,oklch(12% 0.01 272) 70%,transparent);color-scheme:dark}}
:root[data-theme='dark']{
--bg1:oklch(19.2% 0.015 272);--bg2:var(--bg1);--bg3:var(--bg1);--surface:oklch(23.2% 0.020 272);--table-head:oklch(27% 0.023 270);--border:oklch(32.6% 0.026 270);
--ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
--accent:oklch(76.9% 0.104 218);--accent-2:var(--accent);--accent-soft:oklch(30% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
--success:oklch(76.1% 0.135 157);--success-bg:oklch(28.3% 0.045 154);--success-ink:var(--success);
--warning:oklch(79.4% 0.134 81);--warning-bg:oklch(29.1% 0.041 85);--warning-ink:var(--warning);
--danger:oklch(74% 0.126 28);--danger-bg:oklch(27% 0.046 27);--danger-ink:var(--danger);
--neutral-bg:oklch(28.6% 0.023 271);--neutral-ink:oklch(78.7% 0.023 272);--dialog-bg:oklch(26% 0.021 272);--shimmer-hi:oklch(50% 0.02 260 / 0.9);
--sh-overlay:0 8px 24px -8px rgb(0 0 0 / 0.5);--overlay-bg:color-mix(in oklch,oklch(12% 0.01 272) 70%,transparent);color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:var(--bg1);color:var(--ink);font-family:var(--font-b);font-size:14px;padding-block:12px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
button,input,select,textarea{font:inherit;color:inherit}
button{cursor:pointer}
.frame{container-type:inline-size;container-name:app;margin:0 auto;max-width:100%;width:var(--w,100%);border-radius:var(--r-card);overflow:clip;border:1px solid var(--border);position:relative;transition:width .25s}
.mesh{background:var(--bg1);min-height:820px;display:flex;position:relative}
.glass{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card)}
.side{width:232px;flex:none;padding:16px 10px;display:flex;flex-direction:column;gap:2px;background:var(--surface);border:0;border-right:1px solid var(--border);border-radius:0}
.logo{font-weight:700;font-size:15px;padding:4px 10px 14px}.logo i{font-style:normal;color:var(--accent)}
.nav{border:0;background:transparent;text-align:left;padding:9px 12px;border-radius:var(--r-control);color:var(--ink-soft);font-weight:500;font-size:13.5px}
.nav:hover{background:var(--bg1)}
.nav.on{background:var(--accent-soft);color:var(--accent);font-weight:700}
.nav.out{margin-top:auto}
.main{flex:1;min-width:0;padding:20px 24px;display:flex;flex-direction:column;gap:16px}
.top{display:none;align-items:center;gap:10px}
.burger{border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);width:44px;height:44px;font-size:18px}
.page-head{display:flex;flex-wrap:wrap;gap:12px;align-items:flex-start;justify-content:space-between}
h1,h2,h3,.lk{font-family:var(--font-h)}h1{font-size:24px;margin:0 0 4px;letter-spacing:-.01em}
.sub{color:var(--ink-faint);font-size:13px;max-width:62ch}
.btn{border:1px solid transparent;border-radius:var(--r-control);padding:0 16px;height:44px;font-weight:600;font-size:13.5px;display:inline-flex;align-items:center;gap:6px;justify-content:center;background:none}
.btn.gradient{background:var(--accent);color:var(--on-accent);border-color:color-mix(in oklch,var(--accent) 78%,black)}
:root[data-theme='dark'] .btn.gradient{border-color:color-mix(in oklch,var(--accent) 78%,white)}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']) .btn.gradient{border-color:color-mix(in oklch,var(--accent) 78%,white)}}
.btn.outline{border-color:var(--border);background:var(--surface);color:var(--ink)}
.btn.destructive{background:var(--danger);color:var(--on-accent);border-color:color-mix(in oklch,var(--danger) 78%,black)}
:root[data-theme='dark'] .btn.destructive{border-color:color-mix(in oklch,var(--danger) 78%,white)}
.btn.danger-outline{border-color:var(--danger);background:var(--surface);color:var(--danger-ink)}
.btn.sm{height:36px;padding:0 12px;font-size:13px}
.btn.gradient:hover{background:color-mix(in oklch,var(--accent) 88%,black)}
:root[data-theme='dark'] .btn.gradient:hover{background:color-mix(in oklch,var(--accent) 90%,white)}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']) .btn.gradient:hover{background:color-mix(in oklch,var(--accent) 90%,white)}}
.btn.outline:hover,.btn.danger-outline:hover{background:var(--bg1)}
.btn:disabled{opacity:.5;cursor:not-allowed}
.mock-bar{display:flex;flex-wrap:wrap;gap:8px 14px;align-items:center;max-width:1480px;margin:0 auto 12px;font-size:12px;color:var(--ink-soft)}
.mock-bar select{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-control);padding:6px 8px;min-height:36px}
.seg{display:inline-flex;background:var(--neutral-bg);border-radius:var(--r-control);padding:3px;gap:2px;position:relative}.seg button{border:0;background:transparent;border-radius:var(--r-seg);padding:7px 14px;font-weight:600;font-size:13px;color:var(--neutral-ink);min-height:36px;transition:background .2s,color .2s}.seg button[aria-selected=true]{background:var(--accent);color:var(--on-accent)}
.seg button[aria-selected=true] .tc{background:var(--on-accent);color:var(--accent)}
.pill{display:inline-flex;border-radius:999px;padding:3px 10px;font-size:12px;font-weight:700}.p-warn{background:var(--warning-bg);color:var(--warning-ink)}.p-ok{background:var(--success-bg);color:var(--success-ink)}.p-bad{background:var(--danger-bg);color:var(--danger-ink)}.p-n{background:var(--neutral-bg);color:var(--neutral-ink)}
.card{padding:18px}.card h2{font-size:16px;font-weight:700;margin:0 0 10px}
.r b{font-size:14px}
table{width:100%;border-collapse:collapse}th{position:sticky;top:0;text-align:left;font-size:12px;letter-spacing:.05em;text-transform:uppercase;font-weight:700;color:var(--ink-soft);background:var(--table-head);padding:8px 10px;border-bottom:1px solid var(--border)}td{padding:10px;border-bottom:1px solid var(--border);height:var(--row-h)}tr.tot td{font-weight:700;border:0}.num{text-align:right;font-variant-numeric:tabular-nums}
.fields{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:12px}.fields label{font-size:12px;color:var(--ink-faint);display:flex;flex-direction:column;gap:4px}.fields input{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-control);height:44px;padding:0 12px;color:var(--ink)}
.alert{display:flex;gap:10px;flex-wrap:wrap;align-items:center;padding:12px 16px;border-radius:var(--r-card);font-weight:500;border:1px solid transparent}.a-bad{background:var(--danger-bg);color:var(--danger-ink);border-color:color-mix(in oklch,var(--danger) 28%,transparent)}.a-n{background:var(--neutral-bg);color:var(--neutral-ink)}.a-ok{background:var(--success-bg);color:var(--success-ink);border-color:color-mix(in oklch,var(--success) 28%,transparent)}.a-bad b{font-weight:700}
.actions{display:flex;flex-wrap:wrap;gap:10px;align-items:center}.micro{font-size:12px;color:var(--ink-faint)}
.back{border:0;background:none;color:var(--accent);font-weight:600;padding:0;min-height:36px;text-align:left}
.sk{height:56px;border-radius:var(--r-control);margin:6px 0;background:linear-gradient(90deg,var(--neutral-bg) 30%,var(--shimmer-hi) 50%,var(--neutral-bg) 70%);background-size:200% 100%;animation:sh 1.4s infinite}@keyframes sh{to{background-position:-200% 0}}
.empty{text-align:center;padding:40px 16px;color:var(--ink-faint)}.empty h3{color:var(--ink);margin:8px 0 4px}
.scrim{position:absolute;inset:0;background:var(--overlay-bg);display:grid;place-items:center;padding:16px;z-index:5}.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-dialog);box-shadow:var(--sh-overlay);padding:20px;max-width:440px;width:100%;display:flex;flex-direction:column;gap:12px}.dlg textarea{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-control);min-height:84px;padding:10px;color:var(--ink)}
.toast{position:absolute;left:50%;bottom:20px;transform:translateX(-50%);background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-control);padding:10px 16px;font-weight:600;box-shadow:var(--sh-overlay);z-index:6;max-width:calc(100% - 32px)}
.drawer{position:absolute;left:0;top:0;bottom:0;width:260px;background:var(--surface);border-right:1px solid var(--border);padding:16px 10px;display:flex;flex-direction:column;gap:2px;z-index:7}
.frame{--w:100%}
@container app (max-width:760px){.side{display:none}.top{display:flex}.main{padding:14px}.only-d{display:none}}
@container app (min-width:761px){.only-m{display:none}}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}

.stat{padding:16px 18px;display:flex;flex-direction:column;gap:6px;text-align:left;border:1px solid var(--border);cursor:pointer;color:var(--ink);transition:border-color .2s}.stat:hover{border-color:var(--accent)}
.stat .l{font-size:12px;letter-spacing:.05em;text-transform:uppercase;color:var(--ink-faint);font-weight:600}.stat .n{font-size:32px;font-weight:700}
.grid{display:grid;gap:14px;grid-template-columns:repeat(3,1fr)}
.tc{display:inline-grid;place-items:center;min-width:20px;height:20px;border-radius:999px;background:var(--surface);border:1px solid var(--border);color:var(--warning-ink);font-size:11px;font-weight:700;margin-left:6px;padding:0 6px}
.seg button{display:inline-flex;align-items:center}
.top-r{display:flex;align-items:center;gap:10px;justify-content:flex-end;position:relative}
.bell{position:relative;border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);width:44px;height:44px;display:grid;place-items:center;font-size:18px}
.bell .bd{position:absolute;top:-5px;right:-5px;min-width:20px;height:20px;border-radius:999px;background:var(--danger);color:var(--on-accent);font-size:11px;font-weight:700;display:grid;place-items:center;padding:0 5px}
.pop{position:absolute;z-index:4;background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-card);box-shadow:var(--sh-overlay);padding:10px;min-width:230px;max-width:min(340px,calc(100vw - 48px))}
.bellpop{background:var(--dialog-bg);top:52px;right:0;width:360px;max-width:calc(100cqw - 32px)}
.nt{display:flex;gap:10px;width:100%;border:0;background:none;text-align:left;padding:10px;border-radius:var(--r-control);align-items:flex-start}.nt:hover{background:var(--accent-soft)}.nt small{display:block;color:var(--ink-faint);font-size:12px;margin-top:2px}.nt .dot{width:8px;height:8px;border-radius:50%;background:var(--warning);margin-top:6px;flex:none}
.tw{position:relative}
.th{display:inline-flex;gap:4px;align-items:center;border:0;background:none;text-transform:uppercase;letter-spacing:.08em;font-size:11px;font-weight:700;color:var(--ink-soft);padding:4px 2px;min-height:32px}
.th.fl{color:var(--accent)}.th:hover{color:var(--ink)}
.fopt{display:flex;gap:8px;align-items:center;padding:7px 8px;border-radius:var(--r-control);font-size:13px;min-height:36px}.fopt:hover{background:var(--accent-soft)}.fopt input{width:18px;height:18px;accent-color:var(--accent)}.fopt em{margin-left:auto;font-style:normal;color:var(--ink-faint);font-size:12px}
tbody tr.rw:hover td{background:var(--bg1)}tbody tr.rw{cursor:pointer}
.lk{border:0;background:none;color:var(--ink);font-weight:700;font-size:14px;text-align:left;padding:0;min-height:32px}.lk:hover{color:var(--accent)}
.sub2{display:block;color:var(--ink-faint);font-size:12px;font-weight:500}
.mbar{display:none;gap:8px;flex-wrap:wrap;margin-bottom:8px}.mbar button{border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);padding:0 14px;min-height:40px;font-weight:600;font-size:13px}.mbar button.fl{border-color:var(--accent);color:var(--accent)}
.sched{display:block;white-space:nowrap}
.note{display:flex;gap:10px;align-items:flex-start;padding:12px 16px;border-radius:var(--r-card);background:var(--neutral-bg);color:var(--neutral-ink);font-size:13px}
.a-warn{background:var(--warning-bg);color:var(--warning-ink)}
.cons{margin:6px 0 0;padding-left:18px;display:flex;flex-direction:column;gap:6px;font-size:13.5px}
.bar{border-radius:var(--r-card);position:sticky;bottom:12px;z-index:3;padding:12px 16px;display:flex;flex-wrap:wrap;gap:10px;align-items:center;justify-content:space-between}
.bar .micro{flex:1;min-width:200px}
.pad-b{height:8px}
.cmp{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:12px}.cmp div{background:var(--neutral-bg);border-radius:var(--r-control);padding:10px 14px}.cmp b{font-size:18px;display:block}.cmp span{font-size:12px;color:var(--ink-faint)}
.chip{display:inline-flex;border-radius:999px;background:var(--neutral-bg);color:var(--neutral-ink);padding:3px 10px;font-size:12px;font-weight:600;margin:2px 6px 2px 0}
.chg{background:var(--warning-bg)}.chg td:last-child{color:var(--warning-ink);font-weight:700}
.dlg .pv{background:var(--neutral-bg);border-radius:var(--r-control);padding:10px 12px;font-size:12.5px;color:var(--ink-soft)}.dlg .pv b{color:var(--ink)}
.dlg .cnt{font-size:12px;color:var(--ink-faint)}
.badge-new{font-size:10px;text-transform:uppercase;letter-spacing:.06em;border:1px dashed var(--ink-faint);color:var(--ink-faint);border-radius:var(--r-seg);padding:1px 5px;margin-left:6px}
.xr td{background:color-mix(in oklch,var(--neutral-bg) 55%,transparent)}
@container app (max-width:900px){.grid{grid-template-columns:1fr 1fr}}
@container app (max-width:760px){
.grid{grid-template-columns:1fr}
table.rt{min-width:0!important}table.rt thead{display:none}table.rt,table.rt tbody,table.rt tr,table.rt td{display:block;width:100%}
table.rt tr{border:1px solid var(--border);border-radius:var(--r-card);padding:10px 12px;margin-bottom:10px;background:var(--surface)}
table.rt td{border:0;padding:4px 0;display:flex;justify-content:space-between;gap:12px;text-align:right}
table.rt td::before{content:attr(data-l);color:var(--ink-faint);font-size:12px;text-align:left;flex:none}
table.rt td.ct{text-align:left;display:block}table.rt td.ct::before{display:none}
table.rt td.blk{display:block;text-align:left}table.rt td.blk::before{display:block;margin-bottom:2px}
table.rt td.hid{display:none}table.rt tr.chg{background:var(--warning-bg)}
table.rt td.num{text-align:right}
.mbar{display:flex}.bellpop{background:var(--dialog-bg);right:-8px}
.bar .btn{flex:1 1 100%}.pop{max-width:calc(100cqw - 32px)}
}

:focus-visible{outline:2px solid var(--accent);outline-offset:2px;border-radius:var(--r-control)}
.hl td{background:var(--danger-bg)!important}
.th.fi{padding:4px 6px;border-radius:var(--r-control)}
.chev{color:var(--ink-faint);margin-left:6px}
.notes{max-width:1480px;margin:12px auto 0;font-size:12.5px;color:var(--ink-soft);background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);padding:10px 16px}.notes summary{font-weight:700;cursor:pointer;min-height:36px;display:flex;align-items:center}.notes ul{margin:6px 0 4px;padding-left:18px;display:flex;flex-direction:column;gap:4px}
.alert[role=alert] ul{margin:6px 0 0}.alert .lkb{border:0;background:none;color:inherit;text-decoration:underline;padding:0;text-align:left}
@container app (max-width:760px){.side.only-d,.only-d{display:none!important}.top{display:flex!important}}
@container app (min-width:761px){.top{display:none!important}}

</style>
<div class="mock-bar"><b>Mockup · Director · Oferta por aprobar · Dirección B</b>
<label>Escenario <select id="sc"><option value="ok">Normal</option><option value="conf">Ciclo con cruces de aula y docente</option><option value="load">Cargando</option><option value="empty">Bandeja vacía</option><option value="err">Error de carga</option><option value="done">Ya decidido por otra persona</option></select></label>
<label>Ancho <select id="wd"><option value="100%">Completo</option><option value="390px">390 (móvil)</option></select></label>
<button class="btn sm outline" id="th">Claro / oscuro</button></div>
<div class="frame" id="frame"><div class="mesh" id="app"></div></div>
<details class="notes"><summary>Notas del mockup (fuera de la pantalla)</summary><ul><li>Datos nuevos del backend que esta pantalla supone: fecha y persona que envía el ciclo (submittedAt, submittedBy), cantidad de comisiones en el listado de ciclos, listado de cambios de comisión pendientes (incluye cursos y quién los pidió), chequeo previo de cruces de aula y docentes para ciclos y cambios, cantidad de inscriptos por comisión, tipos de notificación nuevos y aviso a Preceptoría al decidir.</li><li>Componente existente a extender: ModalMotivo necesita un bloque extra para mostrar lo que recibe Preceptoría.</li><li>Historial: solo ciclos, con paginación y filtro por año en la implementación.</li><li>La campana cuenta notificaciones sin leer; la tarjeta de Aprobaciones cuenta trámites pendientes. Son dos números distintos.</li><li>El Inicio del Director hoy es un placeholder: no se le suma contador.</li></ul></details>
<script>
const NAV=['Inicio','Alumnos','Oferta académica','Personal','Aprobaciones','Gestión académica','Esquemas de evaluación','Ajustes del instituto','Facturación','Descuentos','Precios','Recordatorios de pago','Medios de pago','Términos del pago anual','Emisión mensual','Financiero','Constancias','Períodos'];
const D=(d,a)=>({d,a});
const SEC={
1:[
['Contabilidad I','A','Noche',['Lun 18:00–20:00 · Aula 3','Jue 18:00–20:00 · Aula 5'],[['Pablo Ledesma','Titular']],35],
['Contabilidad I','B','Mañana',['Mar 08:00–10:00 · Aula 2','Vie 08:00–10:00 · Aula 2'],[['Pablo Ledesma','Titular'],['Sol Arias','Auxiliar']],35],
['Matemática','A','Noche',['Mar 18:00–20:00 · Aula 4','Jue 20:00–22:00 · Aula 4'],[['Irene Campos','Titular']],30],
['Matemática','B','Tarde',['Lun 14:00–16:00 · Aula 1','Mié 14:00–16:00 · Aula 1'],[['Irene Campos','Titular']],30],
['Derecho Laboral','A','Noche',['Mié 18:00–21:00 · Aula 3'],[['Tomás Reyes','Titular']],30],
['Administración General','A','Mañana',['Lun 10:00–12:00 · Aula 2','Mié 10:00–12:00 · Aula 2'],[['Gabriela Núñez','Titular']],35],
['Administración General','B','Noche',['Mar 20:00–22:00 · Aula 5','Vie 18:00–20:00 · Aula 5'],[['Gabriela Núñez','Titular']],35],
['Informática','A','Tarde',['Jue 14:00–17:00 · Laboratorio 1'],[['Nicolás Paz','Titular']],20],
['Inglés Técnico I','A','Tarde',['Vie 14:00–16:00 · Aula 1'],[['Camila Ferrero','Titular']],20]],
2:[
['Gramática Inglesa I','A','Mañana',['Lun 09:00–11:00 · Aula 6','Mié 09:00–11:00 · Aula 6'],[['Lorena Quiroga','Titular']],25],
['Gramática Inglesa I','B','Noche',['Lun 18:00–20:00 · Aula 6','Mié 18:00–20:00 · Aula 6'],[['Lorena Quiroga','Titular']],25],
['Fonética','A','Tarde',['Mar 15:00–17:00 · Aula 7'],[['Esteban Molina','Titular']],20],
['Didáctica General','A','Noche',['Jue 18:00–21:00 · Aula 7'],[['Valeria Duarte','Titular']],30],
['Literatura Inglesa','A','Tarde',['Vie 15:00–18:00 · Aula 6'],[['Esteban Molina','Titular']],25],
['Inglés Técnico II','B','Noche',['Mar 19:00–21:00 · Aula 3'],[['Camila Ferrero','Titular']],20]],
3:[
['Excel Avanzado','Única','Noche',['Mar 19:00–21:00 · Laboratorio 1','Jue 19:00–21:00 · Laboratorio 1'],[['Nicolás Paz','Titular']],18],
['Excel Avanzado','Sábados','Mañana',['Sáb 09:00–13:00 · Laboratorio 1'],[['Nicolás Paz','Titular']],18]]};
const CY=[
{id:1,p:'Tecnicatura en Administración',k:'Carrera',t:'1.er cuatrimestre 2027',n:9,by:'Marina Fernández',d:'03/11/2026',age:'Hace 5 días',prev:{t:'2.º cuatrimestre 2026',n:8,c:240,d:'14/07/2026'}},
{id:2,p:'Profesorado de Inglés',k:'Carrera',t:'1.er cuatrimestre 2027',n:6,by:'Marina Fernández',d:'05/11/2026',age:'Hace 3 días',prev:{t:'2.º cuatrimestre 2026',n:6,c:145,d:'10/07/2026'}},
{id:3,p:'Curso de Excel Avanzado',k:'Curso',t:'Verano 2027',n:2,by:'Lucas Giménez',d:'06/11/2026',age:'Hace 2 días',prev:null}];
const CH=[
{id:11,sec:'Contabilidad I · Comisión A',p:'Tecnicatura en Administración',t:'2.º cuatrimestre 2026',d:'04/11/2026',age:'Hace 4 días',repl:true,
 rows:[['Lunes','Lun 18:00–20:00 · Aula 3','Lun 19:00–21:00 · Aula 3','Cambia la hora'],['Jueves','Jue 18:00–20:00 · Aula 5','Jue 18:00–20:00 · Aula 5','Sin cambios']],en:18,cap:35},
{id:12,sec:'Inglés Técnico II · Comisión B',p:'Profesorado de Inglés',t:'2.º cuatrimestre 2026',d:'06/11/2026',age:'Hace 2 días',repl:false,
 rows:[['Martes','Mar 19:00–21:00 · Aula 3','Mar 19:00–21:00 · Aula 3','Sin cambios'],['Viernes','—','Vie 18:00–20:00 · Aula 4','Franja nueva']],en:12,cap:20}];
const HI=[
{id:21,p:'Tecnicatura en Administración',t:'2.º cuatrimestre 2026',n:8,st:'APPROVED',who:'Carolina Paz',d:'14/07/2026',m:'—'},
{id:22,p:'Profesorado de Inglés',t:'2.º cuatrimestre 2026',n:6,st:'REJECTED',who:'Carolina Paz',d:'10/07/2026',m:'Inglés Técnico II se superpone con el Aula 3 reservada para exámenes. Corregir aulas y reenviar.'},
{id:23,p:'Curso de Excel Avanzado',t:'Otoño 2026',n:2,st:'APPROVED',who:'Carolina Paz',d:'02/03/2026',m:'—'}];
const NOTIFS=[['Marina Fernández envió a aprobación el ciclo Tecnicatura en Administración · 1.er cuatrimestre 2027','Hace 5 días',1],['Marina Fernández envió a aprobación el ciclo Profesorado de Inglés · 1.er cuatrimestre 2027','Hace 3 días',1],['Pidieron cambiar el horario de Inglés Técnico II · Comisión B','Hace 2 días',1]];
const CONFL=[['Aula 3 · lunes de 19:00 a 20:00','Contabilidad I · A (Lun 18:00–20:00) y Derecho Laboral · A (Lun 19:00–21:00) usan la misma aula a la vez.','Contabilidad I|Derecho Laboral'],['Docente Pablo Ledesma · martes de 08:00 a 10:00','Contabilidad I · B (Mar 08:00–10:00) se pisa con Costos · A, comisión activa del 2.º cuatrimestre 2026.','Contabilidad I']];
let s={tab:'cy',nav:'Aprobaciones',v:'hub',cur:null,fl:{},sort:{},pop:null,bell:false,menu:false,modal:null,toast:null,confirming:false,res:null,decided:{},load:false,busy:false,xp:{},mtext:'',unread:3};
const $=i=>document.getElementById(i);const sc=()=>$('sc').value;
const pend=()=>CY.filter(c=>!s.decided[c.id]);const pchg=()=>CH.filter(c=>!s.decided[c.id]);
const hist=()=>[...Object.entries(s.decided).map(([id,r])=>{const c=CY.find(x=>x.id==id);return c&&{id:'n'+id,p:c.p,t:c.t,n:c.n,st:r.st,who:'Carolina Paz',d:'08/11/2026',m:r.m||'—'}}).filter(Boolean),...HI];
const total=()=>pend().length+pchg().length;
function side(){return '<div class="logo"><i>●</i> Instituto</div>'+NAV.map(n=>`<button class="nav${n==s.nav?' on':''}" data-nav="${n}">${n}</button>`).join('')+'<button class="nav out">Cerrar sesión</button>'}
const pill=(t,l)=>`<span class="pill p-${t}">${l}</span>`;
function bell(){const n=s.unread;return `<div class="top-r"><button class="bell" data-bell aria-label="Notificaciones, ${n} sin leer" aria-expanded="${s.bell}">🔔${n?`<span class="bd">${n}</span>`:''}</button>${s.bell?`<div class="pop bellpop" role="dialog" aria-label="Notificaciones"><div style="padding:6px 10px;font-weight:700;font-weight:700">Notificaciones</div>${NOTIFS.map((x,i)=>`<button class="nt" data-gobandeja="${i==2?'chg':'cy'}"><span class="dot"></span><span>${x[0]}<small>${x[1]} · lleva a la bandeja</small></span></button>`).join('')||'<div class="empty">Sin novedades</div>'}</div>`:''}</div>`}
function filt(id,k,vals){const sel=(s.fl[id]||{})[k];return sel&&sel.length<vals.length}
function tbl(id,cols,rows,o={}){
 const f=s.fl[id]||{};let r=rows.filter(x=>cols.every(c=>!c.f||!f[c.k]||f[c.k].includes(c.f(x))));
 const so=s.sort[id];if(so){const c=cols.find(c=>c.k==so.k);r=[...r].sort((a,b)=>{const x=(c.s||c.f||(()=>0))(a),y=(c.s||c.f||(()=>0))(b);return (x>y?1:x<y?-1:0)*so.dir})}
 const fcols=cols.filter(c=>c.f);
 const popFor=c=>{if(s.pop!=id+c.k)return '';const vals=[...new Set(rows.map(c.f))];const cur=f[c.k]||vals;return `<div class="pop" role="dialog" aria-label="Filtrar ${c.l}"><label class="fopt"><input type="checkbox" data-fall="${id}|${c.k}" ${cur.length==vals.length?'checked':''}>Seleccionar todo</label>${vals.map(v=>`<label class="fopt"><input type="checkbox" data-fopt="${id}|${c.k}|${v}" ${cur.includes(v)?'checked':''}>${v}<em>${rows.filter(x=>c.f(x)==v).length}</em></label>`).join('')}</div>`};
 const head=c=>`<th class="${c.cls||''}" ${so&&so.k==c.k?`aria-sort="${so.dir>0?'ascending':'descending'}"`:''}><span class="tw"><button class="th" ${c.s||c.f?`data-sort="${id}|${c.k}"`:'tabindex="-1" style="cursor:default"'}>${c.l}${so&&so.k==c.k?(so.dir>0?' ↑':' ↓'):(c.s||c.f?' ↕':'')}</button>${c.f?`<button class="th fi ${filt(id,c.k,[...new Set(rows.map(c.f))])?'fl':''}" data-fpop="${id}${c.k}" aria-label="Filtrar ${c.l}" aria-expanded="${s.pop==id+c.k}">▾</button>`:''}${popFor(c)}</span></th>`;
 const mb=`<div class="mbar">${fcols.map(c=>`<span class="tw"><button class="${filt(id,c.k,[...new Set(rows.map(c.f))])?'fl':''}" data-fpop="${id}${c.k}">${c.l} ▾</button>${popFor(c)}</span>`).join('')}${cols.filter(c=>c.s).map(c=>`<button data-sort="${id}|${c.k}">Ordenar: ${c.l} ${so&&so.k==c.k?(so.dir>0?'↑':'↓'):''}</button>`).join('')}</div>`;
 const body=r.length?r.map(x=>`<tr class="${o.row?'rw':''} ${o.rc?o.rc(x):''}" ${o.row?`data-open="${x.id}"`:''}>${cols.map(c=>`<td data-l="${c.l}" class="${c.m||''} ${c.cls||''}">${c.r(x)}</td>`).join('')}</tr>${o.exp&&s.xp[x.id]?`<tr class="xr"><td colspan="${cols.length}" style="display:block">${o.exp(x)}</td></tr>`:''}`).join(''):`<tr><td colspan="${cols.length}" style="display:block"><div class="empty"><h3>Ningún resultado con estos filtros</h3><p>Probá quitar algún filtro para ver más filas.</p><button class="btn outline sm" data-clear="${id}">Limpiar filtros</button></div></td></tr>`;
 return `${mb}<div style="overflow-x:auto"><table class="rt" style="min-width:${o.min||680}px"><thead><tr>${cols.map(head).join('')}</tr></thead><tbody>${body}</tbody></table></div>`}
const sk=()=>'<div class="glass card">'+[1,2,3].map(()=>'<div class="sk"></div>').join('')+'</div>';
const errBox=()=>'<div class="glass card"><div class="empty"><h3>No pudimos cargar la oferta por aprobar</h3><p>Revisá tu conexión e intentá de nuevo.</p><button class="btn outline sm" data-retry>Reintentar</button></div></div>';
function head(){return `<div class="top"><button class="burger" data-burger aria-label="Menú">☰</button><b style="font-weight:700">Instituto</b><span style="margin-left:auto">${bell()}</span></div><div class="only-d" style="display:flex;justify-content:flex-end">${bell()}</div>`}
function hub(){const n=total();return `<div><h1>Aprobaciones</h1><div class="sub">Trámites esperando tu decisión</div></div>
<div class="grid">${[['Egresos por aprobar',2],['Excepciones por decidir',1],['Config. de evaluación pendientes',0],['Operaciones de facturación',4]].map(a=>`<div class="glass stat" style="cursor:default"><span class="l">${a[0]}</span><span class="n">${a[1]}</span></div>`).join('')}
<button class="glass stat" data-gobandeja="auto" aria-label="Oferta por aprobar: ${n}"><span class="l">Oferta por aprobar</span><span class="n">${sc()=='load'?'<div class="sk" style="height:32px;width:48px;margin:0"></div>':sc()=='err'?'—':sc()=='empty'?0:n}</span><span class="micro">${sc()=='empty'?'Nada pendiente':`${pend().length} ciclos · ${pchg().length} cambios de comisión`}</span></button></div>
`}
function ciclos(){
 const rows=sc()=='empty'?[]:pend();
 if(!rows.length)return '<div class="glass card"><div class="empty"><h3>No hay ciclos esperando tu decisión</h3><p>Cuando Preceptoría envíe un ciclo de oferta, va a aparecer acá.</p></div></div>';
 return '<div class="glass card">'+tbl('cy',[
 {k:'p',l:'Carrera / curso',f:x=>x.p,s:x=>x.p,cls:'ct',r:x=>`<button class="lk" data-open="${x.id}">${x.p}<span class="chev" aria-hidden="true">›</span></button><span class="sub2">${x.k}</span>`},
 {k:'t',l:'Período',f:x=>x.t,r:x=>x.t},
 {k:'n',l:'Comisiones',s:x=>x.n,m:'num',r:x=>x.n},
 {k:'by',l:'Enviado por',r:x=>x.by},
 {k:'d',l:'Enviado',s:x=>x.d.split('/').reverse().join(''),r:x=>`${x.d}<span class="sub2">${x.age}</span>`}],rows,{row:1,min:720})+'</div>'}
function cambios(){
 const rows=sc()=='empty'?[]:pchg();
 if(!rows.length)return '<div class="glass card"><div class="empty"><h3>No hay cambios de comisión pendientes</h3><p>Los pedidos de Preceptoría para comisiones ya aprobadas van a aparecer acá.</p></div></div>';
 return '<div class="glass card">'+tbl('ch',[
 {k:'sec',l:'Comisión',s:x=>x.sec,cls:'ct',r:x=>`<button class="lk" data-open="${x.id}">${x.sec}<span class="chev" aria-hidden="true">›</span></button><span class="sub2">${(k=>k==1?'1 franja cambia':k+' franjas cambian')(x.rows.filter(r=>r[3]!='Sin cambios').length)}</span>`},
 {k:'p',l:'Carrera / curso · período',f:x=>x.p,r:x=>`${x.p}<span class="sub2">${x.t}</span>`},
 {k:'d',l:'Pedido',s:x=>x.d.split('/').reverse().join(''),r:x=>`${x.d}<span class="sub2">${x.age}</span>`},
 {k:'v',l:'Vista rápida',r:x=>`<button class="btn outline sm" data-xp="${x.id}" aria-expanded="${!!s.xp[x.id]}">${s.xp[x.id]?'Ocultar':'Ver cambio'}</button>`}],rows,{row:1,exp:x=>diff(x,true),min:640})+'</div>'}
function diff(x,mini){return `<div style="padding:6px 4px;display:flex;flex-direction:column;gap:10px"><div>${pill(x.repl?'warn':'n',x.repl?'Reemplaza todo el horario':'Agrega franjas al horario')}</div><div style="overflow-x:auto"><table class="rt" style="min-width:560px"><thead><tr><th>Franja</th><th>Hoy</th><th>Propuesto</th><th>Diferencia</th></tr></thead><tbody>${x.rows.map(r=>`<tr class="${r[3]=='Sin cambios'?'':'chg'}"><td data-l="Franja">${r[0]}</td><td data-l="Hoy">${r[1]}</td><td data-l="Propuesto">${r[2]}</td><td data-l="Diferencia">${r[3]}</td></tr>`).join('')}</tbody></table></div>${mini?`<div class="actions"><button class="btn outline sm" data-open="${x.id}">Revisar y decidir</button></div>`:''}</div>`}
function historial(){
 return '<div class="glass card">'+tbl('hi',[
 {k:'p',l:'Carrera / curso',f:x=>x.p,cls:'ct',r:x=>`<b style="font-weight:700">${x.p}</b><span class="sub2">${x.t}</span>`},
 {k:'st',l:'Resultado',f:x=>x.st=='APPROVED'?'Aprobado':'Rechazado',r:x=>x.st=='APPROVED'?pill('ok','Aprobado'):pill('bad','Rechazado')},
 {k:'who',l:'Decidió',r:x=>x.who},{k:'d',l:'Fecha',f:x=>x.d.slice(6),s:x=>x.d.split('/').reverse().join(''),r:x=>x.d},
 {k:'m',l:'Motivo',m:'blk',r:x=>x.m}],hist(),{min:760})+'</div><div class="micro">Historial de ciclos decididos.</div>'}
function bandeja(){
 const tabs=[['cy','Ciclos',sc()=='empty'?0:pend().length],['ch','Cambios de comisión',sc()=='empty'?0:pchg().length],['hi','Historial',null]];
 let c='';if(sc()=='load')c=sk();else if(sc()=='err')c=errBox();else c=s.tab=='cy'?ciclos():s.tab=='ch'?cambios():historial();
 return `<button class="back" data-nav="Aprobaciones">← Volver a Aprobaciones</button><div><h1>Oferta por aprobar</h1><div class="sub">Ciclos de oferta académica y cambios de horario en comisiones ya aprobadas.</div></div>
 <div class="seg" role="tablist" style="align-self:flex-start;flex-wrap:wrap">${tabs.map(t=>`<button role="tab" aria-selected="${s.tab==t[0]}" aria-controls="panel" data-tab="${t[0]}">${t[1]}${t[2]?`<span class="tc">${t[2]}</span>`:''}</button>`).join('')}</div><div id="panel" role="tabpanel">${c}</div>`}
function secTable(c,conf){const rows=SEC[c.id].map((x,i)=>({id:i,sub:x[0],code:x[1],shift:x[2],sl:(conf&&c.id==1&&x[0]=='Derecho Laboral')?['Lun 19:00–21:00 · Aula 3']:x[3],doc:x[4],cap:x[5],tit:x[4][0][0]}));
 return tbl('sc'+c.id,[
 {k:'sub',l:'Materia',f:x=>x.sub,s:x=>x.sub,cls:'ct',r:x=>`<b style="font-weight:700">${x.sub}</b><span class="sub2">Comisión ${x.code}</span>`},
 {k:'shift',l:'Turno',f:x=>x.shift,r:x=>x.shift},
 {k:'sl',l:'Horarios',m:'blk',r:x=>x.sl.map(z=>`<span class="sched">${z}</span>`).join('')},
 {k:'doc',l:'Docentes',f:x=>x.tit,m:'blk',r:x=>x.doc.map(z=>`${z[0]} <span class="micro">· ${z[1]}</span>`).join('<br>')},
 {k:'cap',l:'Cupo',s:x=>x.cap,m:'num',r:x=>x.cap}],rows,{min:780,rc:x=>(conf&&c.id==1&&((x.sub=='Contabilidad I'&&x.code=='A')||x.sub=='Derecho Laboral'||(x.sub=='Contabilidad I'&&x.code=='B')))?'hl':''})}
function detail(){
 const c=CY.find(x=>x.id==s.cur);if(!c)return '';
 if(sc()=='load')return `<button class="back" data-back>← Volver a Oferta por aprobar</button>${sk()}`;
 if(sc()=='err')return `<button class="back" data-back>← Volver a Oferta por aprobar</button>${errBox()}`;
 if(sc()=='done')return `<button class="back" data-back>← Volver a Oferta por aprobar</button><div class="glass card"><div class="empty"><h3>Otra persona de dirección ya decidió este trámite</h3><p>Ya no está pendiente. Podés ver el resultado en el Historial.</p><button class="btn outline sm" data-back>Volver a la bandeja</button></div></div>`;
 const secs=SEC[c.id];const cap=secs.reduce((a,x)=>a+x[5],0);const load={};secs.forEach(x=>x[4].forEach(d=>{load[d[0]]=(load[d[0]]||0)+1}));
 const conf=sc()=='conf'&&c.id==1;const dec=s.decided[c.id];
 const status=dec?(dec.st=='APPROVED'?pill('ok','Aprobado'):pill('bad','Rechazado')):pill('warn','Pendiente');
 let banner='';
 if(dec&&dec.st=='APPROVED')banner=`<div class="alert a-ok" role="status"><span><b>Ciclo aprobado.</b> ${c.n} comisiones pasaron a activas y ya se pueden inscribir. Preceptoría recibió el aviso.</span></div>`;
 if(dec&&dec.st=='REJECTED')banner=`<div class="alert a-bad" role="status"><span><b>Ciclo rechazado.</b> Preceptoría recibió el motivo y puede corregirlo y reenviarlo.</span></div>`;
 const consq=`<div class="glass card"><h2>Si aprobás</h2><ul class="cons"><li>${c.n} comisiones pasan a <b>activas</b> y quedan visibles para inscribir (alumnos y staff).</li><li>No se puede deshacer: después solo se cambian horarios con un pedido de modificación.</li>${conf?'':'<li>Aulas y horarios de docentes: sin cruces.</li>'}</ul></div>`;
 const cross=conf?`<div class="alert a-bad" role="alert"><div><b>Hay ${CONFL.length} cruces. No se puede aprobar hasta que Preceptoría los corrija.</b><ul class="cons">${CONFL.map(z=>`<li><b>${z[0]}</b>: ${z[1]}</li>`).join('')}</ul></div></div>`:'';
 const cmp=c.prev?`<div class="glass card"><h2>Contra el ciclo anterior <span class="micro">(${c.prev.t}, aprobado el ${c.prev.d})</span></h2><div class="cmp"><div><b>${c.prev.n} → ${c.n}</b><span>Comisiones</span></div><div><b>${c.prev.c} → ${cap}</b><span>Cupo total (${cap-c.prev.c>=0?'+':''}${cap-c.prev.c})</span></div></div></div>`:`<div class="glass card"><h2>Contra el ciclo anterior</h2><p class="micro" style="margin:0">Es el primer ciclo de este curso: no hay uno anterior para comparar.</p></div>`;
 const bar=dec?'':`<div class="glass bar" role="region" aria-label="Decisión">${s.confirming?`<span class="micro" style="color:var(--ink)"><b>Confirmá la aprobación.</b> Se ejecuta ahora y no se puede deshacer.</span><div class="actions"><button class="btn outline" data-unconf>Volver</button><button class="btn gradient" data-doapprove ${s.busy?'disabled':''}>${s.busy?'Aprobando…':'Confirmar aprobación'}</button></div>`:`<span class="micro" id="why">${conf?'No se puede aprobar mientras haya cruces. Podés rechazar el ciclo y avisar a Preceptoría.':'Aprobar activa las comisiones; rechazar devuelve el ciclo a Preceptoría.'}</span><div class="actions"><button class="btn danger-outline" data-rej>Rechazar</button><button class="btn gradient" data-approve ${conf?'aria-disabled="true" aria-describedby="why"':''}>Aprobar ciclo</button></div>`}</div>`;
 return `<button class="back" data-back>← Volver a Oferta por aprobar</button>
 <div class="page-head"><div><h1>${c.p}</h1><div class="sub">${c.t} · enviado por ${c.by} el ${c.d} · ${c.n} comisiones</div></div>${status}</div><div role="status" aria-live="polite">${banner}</div>
 ${cross}
 <div class="glass card"><h2>Comisiones del ciclo</h2>${secTable(c,conf)}<div style="margin-top:10px"><span class="micro">Carga docente en este ciclo: </span>${Object.entries(load).map(([k,v])=>`<span class="chip">${k} · ${v} ${v>1?'comisiones':'comisión'}</span>`).join('')}</div></div>
 ${cmp}${consq}
 ${bar}<div class="pad-b"></div>`}
function chgDetail(){
 const x=CH.find(z=>z.id==s.cur);const dec=s.decided[x.id];
 if(sc()=='load')return `<button class="back" data-back>← Volver a Oferta por aprobar</button>${sk()}`;
 if(sc()=='err')return `<button class="back" data-back>← Volver a Oferta por aprobar</button>${errBox()}`;
 if(sc()=='done')return `<button class="back" data-back>← Volver a Oferta por aprobar</button><div class="glass card"><div class="empty"><h3>Otra persona de dirección ya decidió este trámite</h3><p>Ya no está pendiente. Podés ver el resultado en el historial de la comisión.</p><button class="btn outline sm" data-back>Volver a la bandeja</button></div></div>`;
 let banner=dec?(dec.st=='APPROVED'?`<div class="alert a-ok" role="status"><span><b>Cambio aprobado.</b> El nuevo horario ya rige. Preceptoría recibió el aviso.</span></div>`:`<div class="alert a-bad" role="status"><span><b>Cambio rechazado.</b> Preceptoría recibió el motivo.</span></div>`):'';
 const bar=dec?'':`<div class="glass bar">${s.confirming?`<span class="micro" style="color:var(--ink)"><b>Confirmá el cambio.</b> Se ejecuta ahora y no se puede deshacer.</span><div class="actions"><button class="btn outline" data-unconf>Volver</button><button class="btn gradient" data-doapprove ${s.busy?'disabled':''}>${s.busy?'Aprobando…':'Confirmar aprobación'}</button></div>`:`<span class="micro">El horario actual se mantiene hasta que decidas.</span><div class="actions"><button class="btn danger-outline" data-rej>Rechazar</button><button class="btn gradient" data-approve>Aprobar cambio</button></div>`}</div>`;
 return `<button class="back" data-back>← Volver a Oferta por aprobar</button><div class="page-head"><div><h1>${x.sec}</h1><div class="sub">${x.p} · ${x.t} · pedido por Marina Fernández el ${x.d}</div></div>${dec?(dec.st=='APPROVED'?pill('ok','Aprobado'):pill('bad','Rechazado')):pill('warn','Pendiente')}</div><div role="status" aria-live="polite">${banner}</div>
  <div class="glass card"><h2>Horario: hoy y propuesto</h2>${diff(x,false)}</div>
 <div class="glass card"><h2>Si aprobás</h2><ul class="cons"><li>El horario propuesto reemplaza al actual ahora mismo.</li><li>Sin cruces de aula ni de docentes con el horario propuesto.</li><li>${x.en} alumnos inscriptos (de ${x.cap} cupos) van a ver el nuevo horario.</li></ul></div>${bar}<div class="pad-b"></div>`}
function modal(){
 if(s.modal!='rej')return '';
 const c=CY.find(z=>z.id==s.cur)||CH.find(z=>z.id==s.cur);const name=c.p&&c.t&&!c.sec?`${c.p} · ${c.t}`:c.sec;const ok=s.mtext.trim().length>=10;
 return `<div class="scrim"><div class="dlg" role="dialog" aria-labelledby="mh" aria-modal="true"><h2 id="mh" style="margin:0;font-weight:700;font-size:17px">${c.sec?'Rechazar cambio':'Rechazar ciclo'}</h2><div class="micro">Escribí el motivo. Preceptoría lo va a ver.</div><textarea id="mt" aria-label="Motivo del rechazo" placeholder="Motivo del rechazo (obligatorio)" oninput="s.mtext=this.value;const k=this.value.trim().length;document.getElementById('cf').disabled=k<10;document.getElementById('cc').textContent=k+' / 10 mínimo'">${s.mtext}</textarea><div class="cnt" id="cc">${s.mtext.trim().length} / 10 mínimo</div>
 <div class="pv"><b>Qué recibe Preceptoría</b><br>Notificación: «${c.sec?`Rechazaron el cambio de horario de ${name}`:`Rechazaron el ciclo ${name}`}». ${c.sec?'El horario actual se mantiene.':'El ciclo vuelve a borrador para que Preceptoría lo corrija y lo reenvíe.'} Además, Preceptoría va a ver este motivo en la pantalla de ${c.sec?'la comisión':'la carrera'}.</div>
 <div class="actions" style="justify-content:flex-end"><button class="btn outline sm" data-cancel>Cancelar</button><button class="btn destructive sm" id="cf" data-conf ${ok?'':'disabled'}>Rechazar</button></div></div></div>`}
function render(){
 let body='';
 if(s.nav=='Inicio')body=`<div><h1>Inicio</h1><div class="sub">Hoy es un marcador: el Inicio del Director aún no existe.</div></div><div class="note">Esta pantalla queda fuera del mockup. Los pendientes se ven en Aprobaciones y la campana avisa cuando llega uno.</div>`;
 else if(s.nav!='Aprobaciones')body=`<div><h1>${s.nav}</h1></div><div class="note">Pantalla fuera de este mockup.</div>`;
 else body=s.v=='hub'?hub():s.v=='list'?bandeja():(CH.some(z=>z.id==s.cur)?chgDetail():detail());
 const m=s.menu?'<div class="scrim" data-menu style="z-index:6"></div><aside class="drawer" role="dialog" aria-modal="true" aria-label="Menú" style="overflow:auto"><div style="display:flex;justify-content:space-between;padding:4px 6px 12px"><div class="logo" style="padding:0"><i>●</i> Instituto<div style="font-size:12px;font-weight:600;color:var(--ink-faint);margin-top:8px">Director</div></div><button data-menu aria-label="Cerrar menú" style="border:0;background:none;width:44px;height:44px;font-size:22px;color:var(--ink-faint)">×</button></div>'+side().replace('<div class="logo"><i>●</i> Instituto</div>','')+'</aside>':'';
 const sy=window.scrollY;$('app').innerHTML=`<aside class="side glass only-d" style="overflow:auto">${side()}</aside><main class="main">${head()}${body}</main>${m}${modal()}${s.toast?'<div class="toast" role="status">'+s.toast+'</div>':''}`}
function toast(t){s.toast=t;render();setTimeout(()=>{s.toast=null;render()},3000)}
function decide(st,m){s.decided[s.cur]={st,m};s.v='list';s.confirming=false;s.modal=null;s.mtext='';s.busy=false;render();toast(st=='APPROVED'?'Aprobado. Preceptoría recibió el aviso y las comisiones ya se pueden inscribir.':'Rechazado. Preceptoría recibió el motivo.')}
$('app').addEventListener('click',e=>{
 const t=e.target.closest('[data-nav],[data-tab],[data-open],[data-back],[data-gobandeja],[data-bell],[data-burger],[data-menu],[data-fpop],[data-sort],[data-clear],[data-xp],[data-retry],[data-approve],[data-unconf],[data-doapprove],[data-rej],[data-cancel],[data-conf]');
 if(!t){if(s.pop||s.bell){s.pop=null;s.bell=false;if(!e.target.closest('.pop'))render()}return}
 const d=t.dataset;
 if(d.nav){s.nav=d.nav;s.v='hub';s.menu=false;s.bell=false}
 else if(d.tab){s.tab=d.tab;s.pop=null}
 else if(d.open){s.cur=+d.open;s.v='det';s.confirming=false;s.pop=null;window.scrollTo(0,0)}
 else if('back' in d){s.v='list';s.confirming=false}
 else if(d.gobandeja){s.nav='Aprobaciones';s.v='list';s.bell=false;s.tab=d.gobandeja=='auto'?(pend().length?'cy':pchg().length?'ch':'cy'):d.gobandeja}
 else if('bell' in d){s.bell=!s.bell;if(s.bell)s.unread=0}
 else if('burger' in d)s.menu=true;else if('menu' in d)s.menu=false;
 else if(d.fpop){s.pop=s.pop==d.fpop?null:d.fpop}
 else if(d.sort){const[i,k]=d.sort.split('|');const o=s.sort[i];s.sort[i]=o&&o.k==k?{k,dir:-o.dir}:{k,dir:1}}
 else if(d.clear){s.fl[d.clear]={}}
 else if(d.xp){s.xp[d.xp]=!s.xp[d.xp]}
 else if('retry' in d){$('sc').value='ok'}
 else if('approve' in d){if(t.getAttribute('aria-disabled')=='true'){toast('Hay cruces sin resolver: rechazá el ciclo para avisar a Preceptoría.');return}s.confirming=true}else if('unconf' in d)s.confirming=false;
 else if('doapprove' in d){s.busy=true;render();setTimeout(()=>decide('APPROVED'),700);return}
 else if('rej' in d){s.modal='rej';s.mtext=(sc()=='conf'&&!CH.some(z=>z.id==s.cur))?'Cruces detectados: '+CONFL.map(z=>z[0]+' ('+z[1]+')').join(' ; '):''}
 else if('cancel' in d)s.modal=null;
 else if('conf' in d){const m=s.mtext.trim();if(m.length>=10){decide('REJECTED',m);return}}
 render();if(s.modal)setTimeout(()=>{const a=$('mt');a&&a.focus()},0)});
$('app').addEventListener('change',e=>{const a=e.target.dataset;
 if(a.fall){const[i,k]=a.fall.split('|');s.fl[i]=s.fl[i]||{};s.fl[i][k]=e.target.checked?undefined:[];if(e.target.checked)delete s.fl[i][k];else s.fl[i][k]=['__none__']}
 else if(a.fopt){const[i,k,v]=a.fopt.split('|');s.fl[i]=s.fl[i]||{};const all=[...new Set(allVals(i,k))];let cur=(s.fl[i][k]||all).filter(x=>x!='__none__');cur=e.target.checked?[...cur,v]:cur.filter(x=>x!=v);s.fl[i][k]=cur.length==all.length?undefined:cur.length?cur:['__none__'];if(!s.fl[i][k])delete s.fl[i][k]}
 render();const el=document.querySelector('.pop input');});
function allVals(i,k){const map={cy:[CY,{p:x=>x.p,t:x=>x.t}],ch:[CH,{p:x=>x.p}],hi:[hist(),{p:x=>x.p,st:x=>x.st=='APPROVED'?'Aprobado':'Rechazado',d:x=>x.d.slice(6)}]};
 if(map[i])return map[i][0].map(map[i][1][k]);
 const c=CY.find(z=>'sc'+z.id==i);const rows=SEC[c.id].map(x=>({sub:x[0],shift:x[2],tit:x[4][0][0]}));return rows.map(r=>k=='sub'?r.sub:k=='shift'?r.shift:r.tit)}
$('sc').onchange=()=>{s.decided={};s.confirming=false;s.modal=null;render()};
$('wd').onchange=()=>{$('frame').style.width=$('wd').value;render()};
$('th').onclick=()=>{const r=document.documentElement;r.dataset.theme=(r.dataset.theme=='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches))?'light':'dark'};
document.addEventListener('keydown',e=>{if(e.key=='Escape'){s.pop=null;s.bell=false;s.modal=null;s.menu=false;render()}});
render();

</script></body></html>
```
