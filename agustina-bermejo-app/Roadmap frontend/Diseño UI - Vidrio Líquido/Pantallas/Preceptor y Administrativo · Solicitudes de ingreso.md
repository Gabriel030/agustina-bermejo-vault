---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Solicitudes de ingreso
rol: Preceptor
archivo original: PreceptorAdministrativoSolicitudesDeIngreso.html
artifact: https://claude.ai/artifact/5XXGnNBGdgrPm5TFM4EdXQ
diseño: Dirección B (Claridad Operativa); v1 en Vidrio Líquido 2.0 reemplazada el 8-nov
estado: mockup en revisión
---

# Preceptor y Administrativo · Solicitudes de ingreso

Resuelve el hallazgo B1 de [[Análisis - Flujos de punta a punta por rol (8-nov)]]: las solicitudes de inscripción a carrera quedan PENDING porque el front solo usa `/me/...`; sin aprobación no se emite la matrícula de ingreso ni se otorga el rol ALUMNO. Rol: Preceptor y Administrativo (mismo componente, misma pantalla). Coherente con [[Administrativo · Egresos por verificar]].

## Definición
- Ruta: `/preceptor/solicitudes-de-ingreso` y `/administrativo/solicitudes-de-ingreso`. Ítem de menú **Solicitudes de ingreso** (no "de inscripción", para no confundirse con "Solicitudes de asistencia").
- Lista: Tabs segmented **Pendientes (n)** / **Historial**. `DataTable` (TanStack v8) en `GlassCard`. Columnas: Alumno (nombre + email), Carrera (+ cohorte), Solicitada (fecha + antigüedad, orden más antigua primero), Documentación (Completa / Falta X), Estado (solo Historial), Resuelta por (solo Historial), Revisar. Filtros tipo Excel en Carrera, Documentación y Estado. Buscador por alumno o DNI solo en Historial.
- Estados: PENDING (warning, "Pendiente"), APPROVED (success, "Aprobada"), REJECTED (danger, "Rechazada"), EXPIRED (neutral, "Vencida": la matrícula de ingreso aprobada no se pagó a tiempo).
- Ficha (página, no modal): campos readOnly, card Documentación (DNI frente, DNI dorso, analítico con "Ver"), card "Antes de aprobar" (documentación y deuda, con salida accionable por bloqueo), barra de acciones con **Aprobar** (único gradient) y **Rechazar**.
- Aprobar: diálogo de confirmación (acción irreversible) que enumera consecuencias: factura de matrícula de ingreso, acceso como alumno, aviso. Opción "Abrir la siguiente solicitud pendiente". Con `loading` y ambas acciones deshabilitadas mientras se envía.
- Rechazar: `ModalMotivo`, motivo obligatorio (mínimo 10 caracteres).
- Conflictos: "Otra persona ya resolvió esta solicitud" (409 por estado ya decidido) con vuelta a la bandeja.
- Cargando (skeleton), vacío ("No hay solicitudes por revisar"), error con Reintentar, sin resultados con filtros, historial vacío.
- Aviso al staff: campana con nueva notificación "Nueva solicitud de ingreso — alumno, carrera, antigüedad" que abre la ficha. Contador de pendientes: `TabCount` en el tab Pendientes. No se agrega badge en el menú ni StatCard (ver ux-advisor).
- Lo que ve el alumno al ser rechazado (no se rediseña, ya existe en `DetalleSolicitud.jsx:152-162` de develop): en Mis solicitudes la solicitud pasa a "Rechazada", muestra el motivo escrito por el staff y el botón "Solicitar de nuevo". Al aprobar recibe la notificación `PROGRAM_APPLICATION_APPROVED`, ve la factura de matrícula de ingreso en Pagos y "Mis carreras".

## Componentes a usar
`PageContainer`, `GlassCard`, `Tabs` (`TabsList variant="segmented"`) + `TabCount`, `DataTable` + `ColumnFilter` (cards bajo 768px), `StatusPill` (tonos warning/success/danger/neutral), `Input readOnly`, `Button` (gradient / outline / destructive, prop `loading`), `ModalMotivo`, `ConfirmActionDialog` (la opción "Abrir la siguiente" es **prop nueva**), `Buscador`, `EmptyState`, `LoadErrorState`, `Skeleton`, `Breadcrumb`/volver, `NotificationBell` (tipo de notificación nuevo `PROGRAM_APPLICATION_RECEIVED` y deep link), `StickyActionBar`. Componente nuevo: ninguno.

## Prerrequisitos de backend (el contrato actual no alcanza)
`ProgramEnrollmentApplicationResponse` (origin/develop) solo trae ids, `programName`, `status`, fechas y `rejectionReason`. Para esta pantalla hace falta: nombre, email y DNI del alumno; nombre de cohorte; estado de documentación (qué tipos faltan); `decidedBy`; endpoint de historial paginado (hoy `GET /program-enrollment-applications` devuelve solo PENDING sin paginar); endpoint de descarga/visualización de documento (hoy `StudentDocumentResponse` es `{id, type, uploadedAt}`); `Idempotency-Key` en approve; notificación al staff al recibir una solicitud; resumen de deuda previo a aprobar.

## Revisión ux-advisor
Revisión 1 (previa): incorporado: lista + ficha (no expandir fila con decisiones), DataTable con filtros Excel y orden por antigüedad, tabs Pendientes/Historial con contador (nombre alineado a Egresos), buscador solo en Historial, sin badge de menú ni StatCard (el Inicio de staff no existe y el Sidebar no soporta badges), nombre de menú distinto de "Solicitudes de asistencia", salida accionable en Aprobar deshabilitado, "Otra persona ya resolvió", "abrir la siguiente" en lugar de aprobación masiva (descartada: éxito parcial sobre una acción que mueve plata), `loading` e idempotencia como criterio de aceptación, flujo del alumno rechazado fuera de alcance (ya existe). Los tres críticos de contrato se resolvieron asumiendo la opción A (extender el DTO) y quedan como prerrequisitos.
Revisión 2 (mockup terminado): incorporado: deuda mostrada antes de aprobar (el banner de conflicto por deuda quedó como fallback del backend), filtros en modo card a 390, historial vacío distinto de sin coincidencias, motivo mínimo 10 caracteres, contador del tab con tokens de acento, badge de la campana con par bg/ink, `aria-label` en "Revisar" y sin doble tab stop por fila. Pendientes de implementación (no del mockup): `TabsList` real, mover la campana a `TopHeader`, foco al h1 tras auto-avanzar. Abierto: dos modelos de bandeja en el mismo rol (`BandejaTramites` en Egresos vs `DataTable` acá); se propone migrar a `DataTable` con paginación de 10, decisión de Gabriel.

## Dirección B (rehecho 8-nov)
Cambio de dirección confirmado por Gabriel: el mockup pasa de Vidrio Líquido a la dirección B. Mismo contenido, flujos y decisiones; cambia el sistema visual. Tokens exactos de la sección 4 de [[26-A Dirección B tokens y primitivos]] (claro y oscuro), fondo plano, cards planas con borde (radio 12), controles 8, diálogo 16, botón primario sólido con borde, ítem activo del menú `accent-soft` + texto `accent` (D2), tabs segmentado deslizante con indicador `accent`, header barra plana full-width, sidebar plano con borde, filas de 48 px (D3), encabezado de tabla `--table-head` en 12px, títulos en Sora (Q1 cerrada). Tokens que la spec deja a fijar en P1 (`--overlay-bg`, `--row-hover`) están en el mockup como valores provisorios.
Verificación: capturas reales con Chrome headless a 1440 y 430 en claro y oscuro, y un recorrido de flujo (aprobar, conflicto, siguiente, bloqueo por deuda) ejecutado en Chrome. No se corrió test de contraste automático: la revisión de contraste fue de ux-advisor sobre las capturas.

## Revisión ux-advisor (dirección B)
Incorporado: el estado activo del tab ya no depende del indicador medido por JS (el botón activo lleva su propio fondo); Aprobar bloqueado usa `aria-disabled` con el motivo visible (focusable, estado por tokens); tras "Otra persona ya resolvió" la barra de acciones desaparece y la ficha pasa a solo lectura; objetivos táctiles de 44 px en móvil; hover de fila neutro (`--row-hover`) distinto del acento de selección; overlay por token; badge de campana en acento (no rojo); botón destructivo sin borde; radios dentro de la escala 8/12/16. Pendiente de implementación: filtros de columna con `Popover` (portal) para que no se recorten dentro del contenedor con scroll horizontal, y `th` sticky; el barrido P6 del `text-white` del botón `gradient` (1.9:1 sobre acento oscuro).

## Código fuente
```html
<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Solicitudes de ingreso</title><meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap"><style>
:root{--bg1:oklch(97.3% 0.003 265);--bg2:var(--bg1);--bg3:var(--bg1);
--surface:oklch(100% 0 0);--table-head:oklch(96% 0.005 258);--border:oklch(92.1% 0.009 265);
--ink:oklch(23.3% 0.024 274);--ink-soft:oklch(44.8% 0.034 270);--ink-faint:oklch(51.5% 0.033 270);
--accent:oklch(50.2% 0.092 226);--accent-2:var(--accent);--accent-soft:oklch(94.8% 0.018 218);--on-accent:oklch(100% 0 0);
--success:oklch(51.8% 0.11 158);--success-bg:oklch(95.2% 0.022 160);--success-ink:oklch(40.8% 0.082 160);
--warning:oklch(56.5% 0.128 65);--warning-bg:oklch(95.8% 0.038 85);--warning-ink:oklch(45.4% 0.1 68);
--danger:oklch(54.3% 0.174 30);--danger-bg:oklch(93.9% 0.025 27);--danger-ink:oklch(49% 0.16 30);
--neutral-bg:oklch(94.2% 0.007 261);--neutral-ink:oklch(43.3% 0.032 271);
--dialog-bg:var(--surface);--shimmer-hi:oklch(100% 0 0 / 0.7);
--sh-overlay:0 8px 24px -8px oklch(23% 0.024 274 / 0.18);--overlay-bg:oklch(23% 0.024 274 / 0.4);--row-hover:var(--neutral-bg);
--btn-border:color-mix(in oklch,var(--accent) 78%,black);--btn-hover:color-mix(in oklch,var(--accent) 88%,black);
--font-h:'Sora',system-ui,sans-serif;--font-b:'Manrope',system-ui,sans-serif;color-scheme:light}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){--bg1:oklch(19.2% 0.015 272);--bg2:var(--bg1);--bg3:var(--bg1);
--surface:oklch(23.2% 0.02 272);--table-head:oklch(27% 0.023 270);--border:oklch(32.6% 0.026 270);
--ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
--accent:oklch(76.9% 0.104 218);--accent-2:var(--accent);--accent-soft:oklch(30% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
--success:oklch(76.1% 0.135 157);--success-bg:oklch(28.3% 0.045 154);--success-ink:var(--success);
--warning:oklch(79.4% 0.134 81);--warning-bg:oklch(29.1% 0.041 85);--warning-ink:var(--warning);
--danger:oklch(74% 0.126 28);--danger-bg:oklch(27% 0.046 27);--danger-ink:var(--danger);
--neutral-bg:oklch(28.6% 0.023 271);--neutral-ink:oklch(78.7% 0.023 272);
--dialog-bg:oklch(26% 0.021 272);--shimmer-hi:oklch(50% 0.02 260 / 0.9);
--sh-overlay:0 8px 24px -8px rgb(0 0 0 / 0.5);--overlay-bg:oklch(10% 0.01 272 / 0.72);--row-hover:var(--neutral-bg);
--btn-border:color-mix(in oklch,var(--accent) 78%,white);--btn-hover:color-mix(in oklch,var(--accent) 90%,white);color-scheme:dark}}
:root[data-theme='dark']{--bg1:oklch(19.2% 0.015 272);--bg2:var(--bg1);--bg3:var(--bg1);
--surface:oklch(23.2% 0.02 272);--table-head:oklch(27% 0.023 270);--border:oklch(32.6% 0.026 270);
--ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
--accent:oklch(76.9% 0.104 218);--accent-2:var(--accent);--accent-soft:oklch(30% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
--success:oklch(76.1% 0.135 157);--success-bg:oklch(28.3% 0.045 154);--success-ink:var(--success);
--warning:oklch(79.4% 0.134 81);--warning-bg:oklch(29.1% 0.041 85);--warning-ink:var(--warning);
--danger:oklch(74% 0.126 28);--danger-bg:oklch(27% 0.046 27);--danger-ink:var(--danger);
--neutral-bg:oklch(28.6% 0.023 271);--neutral-ink:oklch(78.7% 0.023 272);
--dialog-bg:oklch(26% 0.021 272);--shimmer-hi:oklch(50% 0.02 260 / 0.9);
--sh-overlay:0 8px 24px -8px rgb(0 0 0 / 0.5);
--btn-border:color-mix(in oklch,var(--accent) 78%,white);--btn-hover:color-mix(in oklch,var(--accent) 90%,white);color-scheme:dark}
:root[data-theme='light']{color-scheme:light}
*{box-sizing:border-box}
body{margin:0;background:var(--bg1);color:var(--ink);font-family:var(--font-b);font-size:14px;padding-block:12px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
button,input,select,textarea{font:inherit;color:inherit}button{cursor:pointer}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.frame{container-type:inline-size;container-name:app;margin:0 auto;max-width:100%;width:var(--w,100%);border-radius:12px;overflow:hidden;border:1px solid var(--border);position:relative;transition:width .25s}
.appbg{background:var(--bg1);min-height:860px;display:flex;flex-direction:column;position:relative}
.shell{display:flex;flex:1;min-width:0}
.hdr{display:flex;align-items:center;gap:10px;height:56px;padding:0 16px;background:var(--surface);border-bottom:1px solid var(--border);position:relative;flex:none}
.hdr .sp{flex:1}
.logo{font-family:var(--font-h);font-weight:700;font-size:15px;display:flex;gap:6px;align-items:center}.logo i{font-style:normal;color:var(--accent)}
.card,.flat{background:var(--surface);border:1px solid var(--border);border-radius:12px}
.side{width:232px;flex:none;padding:12px 10px;display:flex;flex-direction:column;gap:2px;background:var(--surface);border-right:1px solid var(--border);position:relative}
.nav{border:0;background:transparent;text-align:left;padding:9px 12px;border-radius:8px;color:var(--ink-soft);font-weight:500;font-size:13.5px;min-height:38px}
.nav:hover{background:var(--neutral-bg)}
.nav.on{background:var(--accent-soft);color:var(--accent);font-weight:600}
.nav.out{margin-top:auto}
.main{flex:1;min-width:0;padding:20px 24px 24px;display:flex;flex-direction:column;gap:16px}
.burger{display:none;border:1px solid var(--border);background:var(--surface);border-radius:8px;width:44px;height:44px;font-size:18px}
.iconbtn{position:relative;border:1px solid var(--border);background:var(--surface);border-radius:8px;width:44px;height:44px;font-size:17px}
.dot{position:absolute;top:4px;right:4px;min-width:18px;height:18px;border-radius:9px;background:var(--accent-soft);color:var(--accent);border:1px solid var(--accent);font-size:12px;font-weight:700;display:grid;place-items:center;padding:0 4px}
.pop{position:absolute;right:16px;top:52px;width:340px;max-width:calc(100vw - 48px);background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:8px;z-index:8;box-shadow:var(--sh-overlay)}
.pop h4{margin:6px 10px 6px;font-family:var(--font-h);font-size:13px}
.nt{display:block;width:100%;text-align:left;border:0;background:none;border-radius:8px;padding:10px;min-height:56px}.nt:hover{background:var(--accent-soft)}.nt b{font-size:13px;display:block}.nt small{color:var(--ink-faint);font-size:12px}.nt.unread b::before{content:"";display:inline-block;width:8px;height:8px;border-radius:50%;background:var(--accent);margin-right:6px}
h1{font-family:var(--font-h);font-size:24px;margin:0 0 4px;letter-spacing:-.01em}
.sub{color:var(--ink-faint);font-size:13px;max-width:64ch}
.btn{border:1px solid transparent;border-radius:8px;padding:0 16px;height:44px;font-weight:600;font-size:13.5px;display:inline-flex;align-items:center;gap:6px;justify-content:center;background:none;white-space:nowrap}
.btn.gradient{background:var(--accent);border-color:var(--btn-border);color:var(--on-accent)}
.btn.gradient:hover:not(:disabled){background:var(--btn-hover)}
.btn.outline{border-color:var(--border);background:var(--surface);color:var(--ink)}.btn.outline:hover:not(:disabled){background:var(--neutral-bg)}
.btn.destructive{background:var(--danger-bg);color:var(--danger-ink)}
.btn[aria-disabled=true]{background:var(--neutral-bg);color:var(--ink-faint);border-color:var(--border);cursor:not-allowed}
.btn.sm{height:36px;padding:0 12px;font-size:13px}
.btn:disabled{opacity:.5;cursor:not-allowed}
.spin{width:14px;height:14px;border-radius:50%;border:2px solid currentColor;border-right-color:transparent;animation:rot .7s linear infinite}@keyframes rot{to{transform:rotate(1turn)}}
.mock-bar{display:flex;flex-wrap:wrap;gap:8px 14px;align-items:center;max-width:1480px;margin:0 auto 12px;font-size:12px;color:var(--ink-soft)}
.mock-bar select{background:var(--surface);border:1px solid var(--border);border-radius:8px;padding:6px 8px;min-height:36px}
.seg{display:inline-flex;background:var(--neutral-bg);border:1px solid var(--border);border-radius:8px;padding:3px;gap:2px;align-self:flex-start;position:relative}
.seg .ind{position:absolute;top:3px;bottom:3px;left:0;width:0;border-radius:6px;background:var(--accent);transition:transform .25s cubic-bezier(.22,1,.36,1),width .25s}
.seg button{position:relative;z-index:1;border:0;background:transparent;border-radius:6px;padding:7px 14px;font-weight:600;font-size:13px;color:var(--neutral-ink);min-height:36px;display:inline-flex;gap:6px;align-items:center}
.seg button[aria-pressed=true]{color:var(--on-accent);background:var(--accent)}
.cnt{background:var(--accent-soft);color:var(--accent);border-radius:999px;font-size:11px;font-weight:700;padding:1px 7px}
.seg button[aria-pressed=true] .cnt{background:var(--on-accent);color:var(--accent)}
.pill{display:inline-flex;align-items:center;gap:6px;border-radius:999px;padding:3px 10px;font-size:11px;font-weight:700;white-space:nowrap}
.p-warn{background:var(--warning-bg);color:var(--warning-ink)}.p-ok{background:var(--success-bg);color:var(--success-ink)}.p-bad{background:var(--danger-bg);color:var(--danger-ink)}.p-n{background:var(--neutral-bg);color:var(--neutral-ink)}
.card{padding:18px}.card h2{font-family:var(--font-h);font-size:16px;margin:0 0 10px;display:flex;gap:10px;align-items:center;flex-wrap:wrap}
.tw{overflow-x:auto}
table{width:100%;border-collapse:collapse;min-width:720px}
th{position:sticky;top:0;text-align:left;font-size:12px;letter-spacing:.06em;text-transform:uppercase;color:var(--ink-soft);background:var(--table-head);padding:10px;border-bottom:1px solid var(--border);white-space:nowrap}
th .h{display:flex;align-items:center;gap:4px}
th .sortb{border:0;background:none;text-transform:uppercase;letter-spacing:.06em;font-size:12px;font-weight:700;color:inherit;padding:0;display:inline-flex;gap:4px;align-items:center}
td{padding:6px 10px;height:48px;border-bottom:1px solid var(--border);vertical-align:middle}
tbody tr{cursor:pointer}tbody tr:hover{background:var(--row-hover)}tbody tr:last-child td{border-bottom:0}
.who b{font-family:var(--font-h);font-size:14px;display:block}.who small,.two small{display:block;color:var(--ink-faint);font-size:12px;margin-top:2px}
.fbtn{position:relative;border:0;background:none;border-radius:8px;width:28px;height:28px;color:var(--ink-faint)}.fbtn:hover{background:var(--neutral-bg);color:var(--ink)}.fbtn.act{background:var(--accent-soft);color:var(--accent)}
.fpop{position:absolute;z-index:6;margin-top:6px;width:240px;background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:8px;box-shadow:var(--sh-overlay);text-transform:none;letter-spacing:0;font-size:13.5px;font-weight:500;color:var(--ink)}
.fpop label{display:flex;gap:8px;align-items:center;padding:7px 8px;border-radius:8px;min-height:36px;cursor:pointer}.fpop label:hover{background:var(--neutral-bg)}
.fpop label span.n{margin-left:auto;color:var(--ink-faint);font-size:12px}.fpop input{width:16px;height:16px;accent-color:var(--accent)}
.fpop .sep{border-top:1px solid var(--border);margin-top:4px;padding-top:4px}
.fields{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:12px}.fields label{font-size:12px;color:var(--ink-faint);display:flex;flex-direction:column;gap:4px}
.fields input{background:var(--surface);border:1px solid var(--border);border-radius:8px;height:44px;padding:0 12px;color:var(--ink);cursor:default}
.search{background:var(--surface);border:1px solid var(--border);border-radius:8px;height:40px;padding:0 12px;min-width:240px;max-width:100%}
.alert{display:flex;gap:10px;flex-wrap:wrap;align-items:center;padding:12px 16px;border-radius:12px;font-weight:500;border:1px solid var(--border)}
.a-bad{background:var(--danger-bg);color:var(--danger-ink);border-color:var(--danger)}.a-n{background:var(--neutral-bg);color:var(--neutral-ink)}.a-ok{background:var(--success-bg);color:var(--success-ink);border-color:var(--success)}.a-warn{background:var(--warning-bg);color:var(--warning-ink);border-color:var(--warning)}
.actions{display:flex;flex-wrap:wrap;gap:10px;align-items:center}.micro{font-size:12px;color:var(--ink-faint)}
.back{border:0;background:none;color:var(--accent);font-weight:600;padding:0;min-height:36px;text-align:left;align-self:flex-start}
.link{border:0;background:none;color:var(--accent);font-weight:600;padding:0;min-height:36px;text-decoration:underline}
.drow{display:flex;align-items:center;gap:12px;padding:10px 4px;border-bottom:1px solid var(--border);flex-wrap:wrap}.drow:last-child{border:0}
.drow .g{flex:1;min-width:160px}.drow .g b{display:block}.drow .g small{color:var(--ink-faint);font-size:12px}
.ck{display:flex;gap:10px;align-items:flex-start;padding:8px 0}.ck .i{flex:none;width:22px;height:22px;border-radius:50%;display:grid;place-items:center;font-size:12px;font-weight:700}
.i-ok{background:var(--success-bg);color:var(--success-ink)}.i-bad{background:var(--danger-bg);color:var(--danger-ink)}.i-n{background:var(--neutral-bg);color:var(--neutral-ink)}
.bar{position:sticky;bottom:0;display:flex;flex-wrap:wrap;gap:10px;align-items:center;padding:12px 16px;border-radius:12px}
.sk{height:48px;border-radius:8px;margin:6px 0;background:linear-gradient(90deg,var(--neutral-bg) 30%,var(--shimmer-hi) 50%,var(--neutral-bg) 70%);background-size:200% 100%;animation:sh 1.4s infinite}@keyframes sh{to{background-position:-200% 0}}
.empty{text-align:center;padding:40px 16px;color:var(--ink-faint)}.empty h3{font-family:var(--font-h);color:var(--ink);margin:8px 0 4px}.empty .em{font-size:26px}
.scrim{position:absolute;inset:0;background:var(--overlay-bg);display:grid;place-items:center;padding:16px;z-index:9}
.dlg{background:var(--dialog-bg);border:1px solid var(--border);border-radius:16px;padding:20px;max-width:460px;width:100%;display:flex;flex-direction:column;gap:12px;box-shadow:var(--sh-overlay)}
.dlg h2{margin:0;font-family:var(--font-h);font-size:17px}.dlg ul{margin:0;padding-left:18px;display:flex;flex-direction:column;gap:6px}
.dlg textarea{background:var(--surface);border:1px solid var(--border);border-radius:8px;min-height:90px;padding:10px;color:var(--ink);resize:vertical}
.dlg .chk{display:flex;gap:8px;align-items:center;font-size:13px}.dlg .chk input{width:18px;height:18px;accent-color:var(--accent)}
.toast{position:absolute;left:50%;bottom:20px;transform:translateX(-50%);background:var(--dialog-bg);border:1px solid var(--border);border-radius:12px;padding:10px 16px;font-weight:600;box-shadow:var(--sh-overlay);z-index:10;max-width:calc(100% - 32px);animation:pop .25s}@keyframes pop{from{opacity:0;transform:translate(-50%,8px)}}
.drawer{position:absolute;left:0;top:0;bottom:0;width:260px;background:var(--dialog-bg);border-right:1px solid var(--border);padding:16px 10px;display:flex;flex-direction:column;gap:2px;z-index:11}
.cards{display:none;flex-direction:column;gap:8px}
.rc{border:1px solid var(--border);background:var(--surface);border-radius:12px;padding:14px;display:flex;flex-direction:column;gap:8px;text-align:left;width:100%}
.rc .l{display:flex;justify-content:space-between;gap:10px;align-items:center;font-size:13px}.rc .l span:first-child{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;color:var(--ink-faint)}
.sortsel{background:var(--surface);border:1px solid var(--border);border-radius:8px;min-height:36px;padding:0 8px}
@container app (max-width:760px){.btn.sm,.fbtn,.nav,.sortsel,.nt,.link{min-height:44px}.fbtn{min-width:44px}.side{display:none}.burger{display:block}.main{padding:14px}.tw{display:none}.cards{display:flex}.only-d{display:none}.pop{right:8px}}
@container app (min-width:761px){.only-m{display:none}}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style></head><body>
<div class="mock-bar"><b>Mockup · Solicitudes de ingreso (Preceptor y Administrativo)</b>
<label>Rol <select id="rol"><option value="Preceptor">Preceptor</option><option value="Administrativo">Administrativo</option></select></label>
<label>Escenario <select id="sc"><option value="ok">Con solicitudes</option><option value="load">Cargando</option><option value="empty">Sin pendientes</option><option value="err">Error de carga</option></select></label>
<label>Ancho <select id="wd"><option value="100%">1440 (completo)</option><option value="390px">390 (móvil)</option></select></label>
<button class="btn sm outline" id="th">Claro / oscuro</button></div>
<div class="frame" id="frame"><div class="appbg" id="app"></div></div>
<script>
const NAVS={Preceptor:['Inicio','Alumnos','Solicitudes de ingreso','Oferta académica','Mesas de examen','Solicitudes de asistencia','Períodos'],
Administrativo:['Inicio','Alumnos','Personal','Solicitudes de ingreso','Facturación','Descuentos','Precios','Aprobaciones','Egresos por verificar','Financiero','Constancias','Solicitudes de asistencia','Gestión académica','Períodos','Feriados']};
const ON='Solicitudes de ingreso';
const TA='Tecnicatura en Administración',PI='Profesorado de Inglés',TS='Tecnicatura en Seguridad e Higiene';
const DOCS=['DNI (frente)','DNI (dorso)','Analítico'];
let A=[
{id:51,n:'Valentina Suárez',e:'valentina.suarez@correo.com',dni:'41.234.567',c:TA,co:'Cohorte 2027',d:'05/11/2026',age:'hace 3 días',ts:1,miss:[],st:'PENDING',mode:'ok',up:['04/11','04/11','04/11']},
{id:52,n:'Joaquín Benítez',e:'joaquin.benitez@correo.com',dni:'40.118.902',c:PI,co:'Cohorte 2027',d:'06/11/2026',age:'hace 2 días',ts:2,miss:[2],st:'PENDING',mode:'ok',up:['06/11','06/11',null]},
{id:53,n:'Lucía Romero',e:'lucia.romero@correo.com',dni:'43.002.771',c:TA,co:'Cohorte 2027',d:'07/11/2026',age:'hace 1 día',ts:3,miss:[],st:'PENDING',mode:'debt',up:['07/11','07/11','07/11']},
{id:54,n:'Martín Acosta',e:'martin.acosta@correo.com',dni:'39.876.543',c:PI,co:'Cohorte 2027',d:'08/11/2026',age:'hoy',ts:4,miss:[1,2],st:'PENDING',mode:'ok',up:['08/11',null,null]},
{id:55,n:'Camila Ibarra',e:'camila.ibarra@correo.com',dni:'42.550.318',c:TS,co:'Cohorte 2027',d:'08/11/2026',age:'hoy',ts:5,miss:[],st:'PENDING',mode:'ok',up:['08/11','08/11','08/11']},
{id:56,n:'Agustín Ferreyra',e:'agustin.ferreyra@correo.com',dni:'38.920.114',c:TS,co:'Cohorte 2027',d:'04/11/2026',age:'hace 4 días',ts:0,miss:[],st:'PENDING',mode:'taken',up:['04/11','04/11','04/11']},
{id:41,n:'Sofía Peralta',e:'sofia.peralta@correo.com',dni:'42.071.665',c:PI,co:'Cohorte 2027',d:'30/10/2026',ts:-8,miss:[],st:'REJECTED',by:'Marcela Díaz (Preceptora)',dd:'02/11/2026',why:'El analítico está cortado y no se lee la fecha de egreso. Subí una copia completa y nítida y volvé a solicitar.',up:['30/10','30/10','30/10']},
{id:38,n:'Nicolás Giménez',e:'nicolas.gimenez@correo.com',dni:'40.553.209',c:TA,co:'Cohorte 2027',d:'28/10/2026',ts:-9,miss:[],st:'APPROVED',by:'Ariel Gómez (Administrativo)',dd:'29/10/2026',inv:'Matrícula de ingreso · $45.000 · vence 13/11',up:['28/10','28/10','28/10']},
{id:33,n:'Brenda Molina',e:'brenda.molina@correo.com',dni:'41.887.430',c:TS,co:'Cohorte 2026',d:'02/10/2026',ts:-10,miss:[],st:'EXPIRED',by:'Marcela Díaz (Preceptora)',dd:'03/10/2026',inv:'Matrícula de ingreso sin pagar: la aprobación venció',up:['02/10','02/10','02/10']}];
const ST={PENDING:['p-warn','Pendiente'],APPROVED:['p-ok','Aprobada'],REJECTED:['p-bad','Rechazada'],EXPIRED:['p-n','Vencida']};
let s={v:'list',tab:'pend',cur:null,sort:'asc',q:'',f:{},fo:null,modal:null,busy:false,res:null,toast:null,menu:false,bell:false,next:true,read:false};
const $=i=>document.getElementById(i);const sc=()=>$('sc').value;
const nav=()=>NAVS[$('rol').value];
const pend=()=>A.filter(a=>a.st=='PENDING');
const docPill=a=>a.miss.length?`<span class="pill p-warn">Falta ${a.miss.map(i=>['DNI frente','DNI dorso','analítico'][i]).join(' y ')}</span>`:'<span class="pill p-ok">Completa</span>';
function side(){return ''+nav().map(n=>`<button class="nav${n==ON?' on':''}" data-nav>${n}</button>`).join('')+'<button class="nav out">Cerrar sesión</button>'}
function bell(){const n=s.read?0:2;return `<header class="hdr"><button class="burger" data-burger aria-label="Abrir menú">☰</button><div class="logo"><i>●</i> Instituto</div><span class="sp"></span><button class="iconbtn" data-bell aria-label="Notificaciones${n?`, ${n} sin leer`:''}">🔔${n?`<span class="dot">${n}</span>`:''}</button>${s.bell?`<div class="pop" role="dialog" aria-label="Notificaciones"><h4>Notificaciones</h4><button class="nt${s.read?'':' unread'}" data-open="55"><b>Nueva solicitud de ingreso</b><small>Camila Ibarra · ${TS} · hoy</small></button><button class="nt${s.read?'':' unread'}" data-open="54"><b>Nueva solicitud de ingreso</b><small>Martín Acosta · ${PI} · hoy</small></button><button class="nt" data-open="52"><b>Nueva solicitud de ingreso</b><small>Joaquín Benítez · ${PI} · hace 2 días</small></button></div>`:''}</header>`}
function filt(rows){return rows.filter(a=>Object.entries(s.f).every(([k,v])=>!v||v.includes(key(a,k))))}
function key(a,k){return k=='c'?a.c:k=='doc'?(a.miss.length?'Incompleta':'Completa'):ST[a.st][1]}
function opts(rows,k){const m={};rows.forEach(a=>{const v=key(a,k);m[v]=(m[v]||0)+1});return Object.entries(m).sort((x,y)=>x[0].localeCompare(y[0],'es'))}
function th(label,k,rows,sortable){const o=opts(rows,k);const act=s.f[k]&&s.f[k].length<o.length;const sel=s.f[k]||o.map(x=>x[0]);
 const pop=s.fo==k?`<div class="fpop" role="dialog" aria-label="Filtrar ${label}"><label><input type="checkbox" data-fall="${k}" ${sel.length==o.length?'checked':''}> <b>Seleccionar todo</b></label><div class="sep">${o.map(([v,n])=>`<label><input type="checkbox" data-fopt="${k}" value="${v}" ${sel.includes(v)?'checked':''}> ${v}<span class="n">${n}</span></label>`).join('')}</div>${act?`<button class="link" data-fclr="${k}" style="margin-left:8px">Limpiar filtro</button>`:''}</div>`:'';
 return `<th><div class="h">${label}${o.length>1?`<button class="fbtn${act?' act':''}" data-f="${k}" aria-label="Filtrar por ${label}">⏷</button>`:''}</div>${pop}</th>`}
function dateHead(){return `<th aria-sort="${s.sort=='asc'?'ascending':'descending'}"><div class="h"><button class="sortb" data-sort>Solicitada ${s.sort=='asc'?'▲':'▼'}</button></div></th>`}
function rowsData(){let r=s.tab=='pend'?pend():A.filter(a=>a.st!='PENDING');
 if(s.tab=='hist'&&s.q){const t=s.q.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g,'');r=r.filter(a=>(a.n+a.dni).toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g,'').includes(t))}
 return r}
function sorted(r){return r.slice().sort((a,b)=>s.sort=='asc'?a.ts-b.ts:b.ts-a.ts)}
function listBody(){
 if(sc()=='load')return '<div aria-busy="true" aria-label="Cargando">'+[1,2,3,4].map(()=>'<div class="sk"></div>').join('')+'</div>';
 if(sc()=='err')return '<div class="empty" role="alert"><div class="em">⚠️</div><h3>No pudimos cargar las solicitudes</h3><p>Es un problema de conexión o del servidor. Podés reintentar en un momento.</p><button class="btn outline sm" data-retry>Reintentar</button></div>';
 const base=rowsData();const none=sc()=='empty'&&s.tab=='pend';
 if(none||!base.length){if(s.tab=='hist'&&!s.q)return '<div class="empty"><h3>Todavía no hay solicitudes resueltas</h3><p>Las aprobadas, rechazadas y vencidas quedan acá.</p></div>';
 return s.tab=='pend'?'<div class="empty"><div class="em">📥</div><h3>No hay solicitudes por revisar</h3><p>Cuando alguien solicite inscribirse a una carrera, la vas a ver acá y en tus notificaciones.</p></div>':'<div class="empty"><h3>Ninguna solicitud coincide</h3><p>Probá con otro nombre o DNI.</p></div>';}
 const rows=sorted(filt(base));
 if(!rows.length)return '<div class="empty"><h3>Ningún resultado con estos filtros</h3><p>Probá quitar algún filtro para ver más filas.</p><button class="btn outline sm" data-fclrall>Limpiar filtros</button></div>';
 const P=s.tab=='pend';
 const table=`<div class="tw"><table><thead><tr><th>Alumno</th>${th('Carrera','c',base)}${dateHead()}${P?th('Documentación','doc',base):th('Estado','st',base)}${P?'':'<th>Resuelta por</th>'}<th><span style="position:absolute;left:-9999px">Acciones</span></th></tr></thead><tbody>${rows.map(a=>`<tr data-open="${a.id}"><td class="who"><b>${a.n}</b><small>${a.e}</small></td><td class="two">${a.c}<small>${a.co}</small></td><td class="two">${a.d}<small>${a.age||''}</small></td><td>${P?docPill(a):`<span class="pill ${ST[a.st][0]}">${ST[a.st][1]}</span>`}</td>${P?'':`<td class="two">${a.by.split(' (')[0]}<small>${a.dd}</small></td>`}<td><button class="btn outline sm" data-open="${a.id}" aria-label="Revisar la solicitud de ${a.n}">Revisar</button></td></tr>`).join('')}</tbody></table></div>`;
 const cards=`<div class="cards"><div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center;position:relative">${['c',P?'doc':'st'].map(k=>`<span class="two" style="position:relative;font-size:12px;font-weight:700">${th(k=='c'?'Carrera':k=='doc'?'Documentación':'Estado',k,base).replace(/<th>|<\/th>/g,'')}</span>`).join('')}<select class="sortsel" data-sortsel aria-label="Ordenar por"><option value="asc" ${s.sort=='asc'?'selected':''}>Solicitada (más antigua primero)</option><option value="desc" ${s.sort=='desc'?'selected':''}>Solicitada (más reciente primero)</option></select></div>${rows.map(a=>`<button class="rc" data-open="${a.id}"><div class="who"><b>${a.n}</b><small>${a.e}</small></div><div class="l"><span>Carrera</span><span>${a.c}</span></div><div class="l"><span>Solicitada</span><span>${a.d}${a.age?' · '+a.age:''}</span></div><div class="l"><span>${P?'Documentación':'Estado'}</span>${P?docPill(a):`<span class="pill ${ST[a.st][0]}">${ST[a.st][1]}</span>`}</div></button>`).join('')}</div>`;
 return table+cards}
function listView(){const n=sc()=='empty'?0:pend().length;
 return `<div><h1>Solicitudes de ingreso</h1><div class="sub">Personas que pidieron inscribirse a una carrera. Revisá la documentación y aprobá o rechazá: al aprobar se genera su matrícula de ingreso y obtiene acceso como alumno.</div></div>
<div style="display:flex;gap:12px;flex-wrap:wrap;align-items:center"><div class="seg" role="group" aria-label="Bandeja"><span class="ind" aria-hidden="true"></span><button aria-pressed="${s.tab=='pend'}" data-tab="pend">Pendientes ${n?`<span class="cnt">${n}</span>`:''}</button><button aria-pressed="${s.tab=='hist'}" data-tab="hist">Historial</button></div>${s.tab=='hist'?`<input class="search" type="search" placeholder="Buscar por alumno o DNI" aria-label="Buscar por alumno o DNI" value="${s.q}" data-q>`:''}</div>
<div class="flat card" style="padding:12px 14px">${listBody()}</div>`}
function detail(){const a=A.find(x=>x.id==s.cur);const P=a.st=='PENDING';const debt=a.mode=='debt';const dm=a.miss.length>0;const block=dm||debt;
 let alert='';
 
 if(s.res=='taken')alert=`<div class="alert a-warn" role="alert"><span><b>Otra persona ya resolvió esta solicitud</b> (Marcela Díaz, hace un momento: aprobada). No se hizo ningún cambio.</span><button class="btn outline sm" data-back>Volver a la bandeja</button></div>`;
 const top=`<button class="back" data-back>← Volver a Solicitudes de ingreso</button>
<div style="display:flex;flex-wrap:wrap;gap:12px;align-items:flex-start;justify-content:space-between"><div><h1>${a.n}</h1><div class="sub">${a.c} · ${a.co}</div></div><span class="pill ${ST[a.st][0]}">${ST[a.st][1]}</span></div><div role="status" aria-live="polite">${alert}</div>`;
 const fields=`<div class="flat card"><div class="fields"><label>Alumno<input readonly value="${a.n}"></label><label>DNI<input readonly value="${a.dni}"></label><label>Email<input readonly value="${a.e}"></label><label>Carrera<input readonly value="${a.c}"></label><label>Cohorte<input readonly value="${a.co}"></label><label>Solicitada<input readonly value="${a.d}${a.age?' · '+a.age:''}"></label></div><div style="margin-top:8px"><button class="link" data-toast="Abre el legajo del alumno">Ver legajo del alumno</button></div></div>`;
 const docs=`<div class="flat card"><h2>Documentación ${dm?`<span class="pill p-warn">Incompleta</span>`:'<span class="pill p-ok">Completa</span>'}</h2>${DOCS.map((d,i)=>{const m=a.miss.includes(i);return `<div class="drow"><div class="g"><b>${d}</b><small>${m?'Todavía no la subió':'Subido el '+a.up[i]+'/2026'}</small></div>${m?'<span class="pill p-warn">Falta</span>':`<span class="pill p-ok">Cargado</span><button class="btn outline sm" data-toast="Abre ${d} en una pestaña nueva" aria-label="Ver ${d}">Ver</button>`}</div>`}).join('')}</div>`;
 let cond='';
 if(P){cond=`<div class="flat card"><h2>Antes de aprobar</h2><div class="ck"><span class="i ${dm?'i-bad':'i-ok'}">${dm?'!':'✓'}</span><div><b>Documentación obligatoria</b><div class="micro">${dm?`Falta ${a.miss.map(i=>DOCS[i]).join(' y ')}. Hasta que la suba no se puede aprobar.`:'DNI (frente y dorso) y analítico cargados.'}</div>${dm?'<button class="link" data-toast="Abre el legajo para cargar el documento en mostrador">Cargarlo en mostrador desde el legajo</button>':''}</div></div><div class="ck"><span class="i ${debt?'i-bad':'i-ok'}">${debt?'!':'✓'}</span><div><b>Deuda del alumno</b><div class="micro">${debt?'Tiene 2 cuotas vencidas ($30.000). Tiene que regularizarlas antes de que se apruebe el ingreso.':'Sin cuotas vencidas ni impagas.'}</div>${debt?'<button class="link" data-toast="Abre el Financiero del alumno">Ir al Financiero del alumno</button>':''}</div></div></div>`}
 else{cond=`<div class="flat card"><h2>Resolución</h2><div class="fields"><label>Resuelta por<input readonly value="${a.by}"></label><label>Fecha<input readonly value="${a.dd}"></label></div>${a.why?`<div class="alert a-bad" style="margin-top:12px"><span><b>Motivo del rechazo (lo ve el alumno):</b> ${a.why}</span></div>`:''}${a.inv?`<div class="alert ${a.st=='EXPIRED'?'a-n':'a-ok'}" style="margin-top:12px"><span>${a.inv}</span></div>`:''}</div>`}
 const bar=P?`<div class="flat bar"><button class="btn gradient" data-ask="approve" ${s.busy?'disabled':''} ${block?'aria-disabled="true" aria-describedby="why"':''}>${s.busy?'<span class="spin"></span> Aprobando…':'Aprobar solicitud'}</button><button class="btn destructive" data-ask="reject" ${s.busy?'disabled':''}>Rechazar</button><span class="micro" id="why">${block?'Aprobar está deshabilitado: hay condiciones sin cumplir (ver arriba).':'Aprobar no se puede deshacer.'}</span></div>`:'';
 return top+fields+docs+cond+bar}
function modal(){if(!s.modal)return '';const a=A.find(x=>x.id==s.cur);
 if(s.modal=='approve')return `<div class="scrim"><div class="dlg" role="alertdialog" aria-modal="true" aria-label="Aprobar solicitud"><h2>¿Aprobar la solicitud de ${a.n}?</h2><div class="micro" style="font-size:13px">Esta acción no se puede deshacer. Al confirmar:</div><ul><li>Se genera la factura de matrícula de ingreso de ${a.c}.</li><li>${a.n.split(' ')[0]} obtiene acceso como alumno y ve su carrera en “Mis carreras”.</li><li>Recibe un aviso de la aprobación.</li></ul>${pend().length>1?`<label class="chk"><input type="checkbox" data-next ${s.next?'checked':''}> Abrir la siguiente solicitud pendiente</label>`:''}<div class="actions" style="justify-content:flex-end"><button class="btn outline sm" data-cancel>Cancelar</button><button class="btn gradient sm" data-conf="approve">Aprobar</button></div></div></div>`;
 return `<div class="scrim"><div class="dlg" role="dialog" aria-modal="true" aria-label="Rechazar solicitud"><h2>Rechazar solicitud</h2><div class="micro" style="font-size:13px">${a.n.split(' ')[0]} va a ver este motivo en “Mis solicitudes” y podrá volver a solicitar. Es obligatorio.</div><textarea id="mt" aria-label="Motivo del rechazo" maxlength="500" placeholder="Motivo del rechazo" oninput="document.getElementById('cf').disabled=this.value.trim().length<10"></textarea><div class="micro">Mínimo 10 caracteres.</div><div class="actions" style="justify-content:flex-end"><button class="btn outline sm" data-cancel>Cancelar</button><button class="btn destructive sm" id="cf" data-conf="reject" disabled>Rechazar</button></div></div></div>`}
function render(){render0();seg()}
function render0(){
 const body=s.v=='list'?listView():detail();
 const d=s.menu?`<div class="scrim" data-menu style="z-index:10"></div><aside class="drawer" role="dialog" aria-modal="true" aria-label="Menú"><div style="display:flex;justify-content:space-between;padding:4px 6px 12px"><div class="logo" style="padding:0"><i>●</i> Instituto<div style="font-size:12px;font-weight:600;color:var(--ink-faint);margin-top:8px">${$('rol').value}</div></div><button data-menu aria-label="Cerrar menú" style="border:0;background:none;width:44px;height:44px;font-size:22px;color:var(--ink-faint)">×</button></div>${nav().map(n=>`<button class="nav${n==ON?' on':''}" data-nav>${n}</button>`).join('')}<button class="nav out" style="border-top:1px solid var(--border);border-radius:0 0 12px 12px">Cerrar sesión</button></aside>`:'';
 $('app').innerHTML=`${bell()}<div class="shell"><aside class="side only-d">${side()}</aside><main class="main">${body}</main></div>${d}${modal()}${s.toast?'<div class="toast" role="status">'+s.toast+'</div>':''}`}
function seg(){const s2=document.querySelector&&document.querySelector('.seg');if(!s2)return;const on=s2.querySelector('[aria-pressed=true]'),i=s2.querySelector('.ind');if(on&&i){i.style.width=on.offsetWidth+'px';i.style.transform='translateX('+(on.offsetLeft-3)+'px)'}}
function toast(t){s.toast=t;render();clearTimeout(toast.t);toast.t=setTimeout(()=>{s.toast=null;render()},2800)}
function nextId(cur){const p=pend().filter(x=>x.id!=cur);return p.length?sorted(p)[0].id:null}
function decide(kind,reason){const a=A.find(x=>x.id==s.cur);s.modal=null;s.busy=true;render();
 setTimeout(()=>{s.busy=false;
  if(kind=='approve'&&a.mode=='debt'){s.res='debt';render();return}
  if(kind=='approve'&&a.mode=='taken'){a.st='APPROVED';a.by='Marcela Díaz (Preceptora)';a.dd='08/11/2026';a.inv='Matrícula de ingreso · $45.000 · vence 13/11';a.mode='ok';s.res='taken';render();return}
  const nx=kind=='approve'&&s.next?nextId(a.id):null;
  a.st=kind=='approve'?'APPROVED':'REJECTED';a.by=$('rol').value=='Preceptor'?'Marcela Díaz (Preceptora)':'Ariel Gómez (Administrativo)';a.dd='08/11/2026';a.ts=-1;
  if(kind=='reject')a.why=reason;else a.inv='Matrícula de ingreso · $45.000 · vence 13/11';
  s.res=null;
  if(nx){s.cur=nx;toast('Solicitud aprobada. Abrimos la siguiente.')}else{s.v='list';s.tab='pend';toast(kind=='approve'?'Solicitud aprobada. Se generó la matrícula de ingreso.':'Solicitud rechazada. El alumno verá el motivo.')}
 },900)}
$('app').addEventListener('click',e=>{
 if(s.fo&&!e.target.closest('.fpop,[data-f]')){s.fo=null}
 const t=e.target.closest('[data-open],[data-tab],[data-back],[data-ask],[data-cancel],[data-conf],[data-burger],[data-menu],[data-nav],[data-toast],[data-sort],[data-f],[data-fclr],[data-fclrall],[data-retry],[data-bell]');
 if(t&&t.dataset.ask&&t.getAttribute('aria-disabled')=='true')return;
 if(!t){if(s.bell){s.bell=false}render();return}const d=t.dataset;
 if(s.bell&&!('bell' in d)&&!d.open)s.bell=false;
 if(d.open){s.cur=+d.open;s.v='det';s.res=null;s.bell=false;if(t.closest('.pop'))s.read=true}
 else if(d.tab){s.tab=d.tab;s.fo=null}
 else if('back' in d){s.v='list';s.res=null}
 else if(d.ask)s.modal=d.ask;else if('cancel' in d)s.modal=null;
 else if(d.conf){const r=d.conf=='reject'?document.getElementById('mt').value.trim():null;decide(d.conf,r);return}
 else if('burger' in d)s.menu=true;else if('menu' in d||'nav' in d)s.menu=false;
 else if(d.toast){toast(d.toast);return}
 else if('sort' in d)s.sort=s.sort=='asc'?'desc':'asc';
 else if(d.f)s.fo=s.fo==d.f?null:d.f;
 else if(d.fclr){delete s.f[d.fclr]}
 else if('fclrall' in d)s.f={};
 else if('retry' in d){}
 else if('bell' in d)s.bell=!s.bell;
 render()});
$('app').addEventListener('change',e=>{const t=e.target;
 if(t.dataset.next!==undefined){s.next=t.checked;return}
 if(t.dataset.sortsel!==undefined){s.sort=t.value;render();return}
 const base=rowsData();
 if(t.dataset.fall){const k=t.dataset.fall;s.f[k]=t.checked?undefined:[]}
 if(t.dataset.fopt){const k=t.dataset.fopt;const all=opts(base,k).map(x=>x[0]);let cur=s.f[k]||all.slice();cur=t.checked?[...cur,t.value]:cur.filter(v=>v!=t.value);s.f[k]=cur.length==all.length?undefined:cur}
 render()});
$('app').addEventListener('input',e=>{if(e.target.dataset.q!==undefined){s.q=e.target.value;const p=e.target.selectionStart;render();const i=document.querySelector('[data-q]');i.focus();i.setSelectionRange(p,p)}});
$('app').addEventListener('keydown',e=>{if(e.key=='Escape'){s.modal=null;s.fo=null;s.bell=false;s.menu=false;render()}if(e.key=='Enter'&&e.target.matches('tr[data-open]')){s.cur=+e.target.dataset.open;s.v='det';render()}});
$('sc').onchange=()=>{s.v='list';render()};$('rol').onchange=()=>render();
$('wd').onchange=()=>{$('frame').style.width=$('wd').value;render()};
$('th').onclick=()=>{const r=document.documentElement;r.dataset.theme=(r.dataset.theme=='dark'||(!r.dataset.theme&&matchMedia('(prefers-color-scheme:dark)').matches))?'light':'dark'};
render();if(document.fonts&&document.fonts.ready)document.fonts.ready.then(seg);
</script>
</body></html>
```
