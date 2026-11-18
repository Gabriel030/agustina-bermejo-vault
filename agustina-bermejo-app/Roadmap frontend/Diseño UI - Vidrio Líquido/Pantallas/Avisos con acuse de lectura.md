---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Avisos
rol: Docente, Alumno, Preceptor, Director
archivo original: AvisosConAcuseDeLectura.html
artifact: https://claude.ai/artifact/LyignJ55VmpoJGQwwcTT8P
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (6-nov-2026, Gabriel)
---

# Avisos con acuse de lectura

Resuelve AV-02 (acuse de lectura, paquete 28A-8, D-L2-06), V-15 (casilla "Avisar a los alumnos de este cambio", 28A-9, D-L2-08) y AV-07 (email para urgentes, 28A-10, D-L2-09). Spec: `Specs de implementación (5-nov)/28-A D-L2 académico.md`.

Cuatro pantallas con switcher de estado (datos, vacío, cargando, error) y de tema: Docente · Avisos, Docente · Editar / nuevo, Alumno · Novedades, Preceptor · Quién lo leyó.

## Decisiones

- El docente ve solo contadores: columna "Leído por" con barra fina y "18 de 25" (sin chip duplicado). Los avisos anteriores a la función muestran "Sin registro".
- La lista nominal vive en una pantalla de lectura para Preceptoría y Dirección, a la que se llega desde la fila del aviso en la comisión (sin ítem nuevo de menú).
- V-15: la casilla arranca destildada y se tilda sola si cambia título, urgencia o vencimiento; si el usuario la toca, se respeta. El botón pasa de "Guardar cambios" a "Guardar y avisar" y la tira de consecuencias cambia con la casilla.
- AV-07: la tira dice "También por email" si el aviso es urgente (obligatorio) y "Solo por campana" si no, mientras el instituto no active el interruptor.
- El alumno queda registrado como leído al abrir el aviso (optimista). Sin botón "Entendido".
- Tabla de lectura: orden por columna, filtro Excel en Estado, paginada de 10, tarjetas bajo 768px. Un solo gradient por vista.
- Recordatorio a quienes no lo abrieron: **propuesto**, fuera de 28A-8 (Q-A7, depende del canal de 28A-10). Dialog de confirmación por ser irreversible.

## Preguntas abiertas

1. ¿Qué pasa con la lectura cuando se edita y re-notifica: se conserva o se reinicia `readAt`?
2. Entrada de Preceptor/Director: el mockup supone un link "Ver quién lo leyó" en la fila del aviso dentro de la comisión; hoy esos roles no tienen pantalla de avisos.
3. El mockup tomó el código del repo principal, donde `AvisoEditar.jsx:42` ya tiene la casilla `notificar`; el worktree consultado por ux-advisor no la tenía (revisar qué rama manda).

## Componentes a usar

- `GlassCard`, `Table` manual de `TablaAvisos`/`FilaAviso` (lista del docente), `StatusPill`, `ProgressBar` (label "18 de 25", precedente Mis descuentos), `Button` gradient/outline/destructive, `Checkbox`, `Switch`, `Input`, `Textarea`, `Dialog`, `EmptyState`, `Skeleton`, `Breadcrumb`, `Paginador`, toasts, `TiraDeConsecuencias` (textos nuevos).
- `DataTable` + `ColumnFilter` para la tabla de lectura (filtro Excel, cards bajo 768px).
- Componente nuevo a crear: ninguno. Recomendación: migrar `TablaAvisos` a `DataTable` con `renderExpanded` para no mantener dos patrones de tabla en la feature.

## Revisión ux-advisor

Primera pasada, incorporado: columna "Leído por" solo barra + texto; casilla V-15 con CTA y tira condicionados (el texto "Guardar y volver a notificar" dejaba de ser cierto); aviso explícito "solo por campana"; rótulos "recibieron" vs "abrieron"; sin botón "Entendido"; recordatorio marcado "Propuesto"; entrada desde la fila del aviso.
Descartado: paginar solo con más de 50 filas (el pedido fue tabla paginada); se paginó en 10.

Segunda pasada, incorporado: botón "Ver los 25 destinatarios" en el formulario (no insinúa lectura por alumno); un solo popover de filtro (antes se abrían dos); chevron como botón con `aria-expanded`; sin `aria-live` en toda la pantalla; sin toast en cada lectura (alcanza la nota inline); copy de la casilla.
Descartado o pendiente: confirmación y deshacer para "Eliminar" (ya existe en el código real, fuera de este alcance); mover "Creado" al detalle; separar los dos vacíos de la pantalla de lectura; bajar el recordatorio a `outline` (se mantuvo gradient como única acción principal de la vista, marcada "Propuesto"); tabs con indicador deslizante en la lista.

## Código fuente

```html
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Avisos con acuse de lectura</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700;800&display=swap">
<style>
/* Vidrio Líquido 2.0 — color literal de theme/tokens.css, radios y fuentes
   literales del @theme de index.css. Ningún valor recalculado. */
:root {
  --bg1: oklch(88% 0.02 240); --bg2: oklch(83% 0.035 255); --bg3: oklch(85% 0.035 200);
  --surface: oklch(96% 0.006 240 / 0.7); --border: oklch(80% 0.02 240 / 0.65);
  --ink: oklch(22% 0.035 260); --ink-soft: oklch(40% 0.03 260); --ink-faint: oklch(55% 0.025 260);
  --accent: oklch(46% 0.16 225); --accent-2: oklch(48% 0.15 292); --accent-soft: oklch(87% 0.05 225);
  --success: oklch(58% 0.13 155); --success-bg: oklch(88% 0.06 155);
  --warning: oklch(66% 0.15 78); --warning-bg: oklch(89% 0.07 78);
  --danger: oklch(56% 0.17 25); --danger-bg: oklch(88% 0.07 25);
  --neutral-bg: oklch(87% 0.014 260); --neutral-ink: oklch(40% 0.01 260);
  --shimmer-hi: oklch(99% 0.01 240 / 0.9);
  --radius-sm: 0.75rem; --radius-md: 1rem; --radius-lg: 1.375rem; --radius-xl: 1.75rem; --radius-2xl: 1rem;
  --font-sans: 'Manrope', system-ui, sans-serif; --font-heading: 'Sora', system-ui, sans-serif;
  --spring: cubic-bezier(0.22, 1, 0.36, 1);
  --chrome-bg: oklch(96% 0.004 260); --chrome-ink: oklch(38% 0.015 260); --chrome-border: oklch(84% 0.012 260);
  color-scheme: light;
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme='light']) {
    --bg1: oklch(20% 0.025 260); --bg2: oklch(16% 0.03 270); --bg3: oklch(18% 0.03 245);
    --surface: oklch(26% 0.02 260 / 0.55); --border: oklch(38% 0.02 260 / 0.55);
    --ink: oklch(95% 0.01 260); --ink-soft: oklch(80% 0.015 260); --ink-faint: oklch(60% 0.02 260);
    --accent: oklch(74% 0.13 225); --accent-2: oklch(76% 0.12 292); --accent-soft: oklch(30% 0.06 225);
    --success: oklch(70% 0.14 155); --success-bg: oklch(28% 0.06 155);
    --warning: oklch(76% 0.15 78); --warning-bg: oklch(30% 0.07 78);
    --danger: oklch(70% 0.17 25); --danger-bg: oklch(30% 0.08 25);
    --neutral-bg: oklch(30% 0.012 260); --neutral-ink: oklch(78% 0.01 260);
    --shimmer-hi: oklch(50% 0.02 260 / 0.9);
    --chrome-bg: oklch(17% 0.012 260); --chrome-ink: oklch(72% 0.015 260); --chrome-border: oklch(30% 0.015 260);
    color-scheme: dark;
  }
}
:root[data-theme='dark'] {
  --bg1: oklch(20% 0.025 260); --bg2: oklch(16% 0.03 270); --bg3: oklch(18% 0.03 245);
  --surface: oklch(26% 0.02 260 / 0.55); --border: oklch(38% 0.02 260 / 0.55);
  --ink: oklch(95% 0.01 260); --ink-soft: oklch(80% 0.015 260); --ink-faint: oklch(60% 0.02 260);
  --accent: oklch(74% 0.13 225); --accent-2: oklch(76% 0.12 292); --accent-soft: oklch(30% 0.06 225);
  --success: oklch(70% 0.14 155); --success-bg: oklch(28% 0.06 155);
  --warning: oklch(76% 0.15 78); --warning-bg: oklch(30% 0.07 78);
  --danger: oklch(70% 0.17 25); --danger-bg: oklch(30% 0.08 25);
  --neutral-bg: oklch(30% 0.012 260); --neutral-ink: oklch(78% 0.01 260);
  --shimmer-hi: oklch(50% 0.02 260 / 0.9);
  --chrome-bg: oklch(17% 0.012 260); --chrome-ink: oklch(72% 0.015 260); --chrome-border: oklch(30% 0.015 260);
  color-scheme: dark;
}

* { box-sizing: border-box; }
/* Los <button> sin color explícito toman `buttontext` del sistema, que sigue al
   color-scheme del host y no a los tokens — por eso en tema claro forzado los
   títulos quedaban blancos. */
button { color: inherit; }
/* `hidden` es display:none en el UA, pero cualquier regla propia con display
   lo pisa (.stack es flex). Sin esto, el archivo abierto suelto muestra los
   cuatro estados apilados. */
[hidden] { display: none !important; }
body { margin: 0; background: var(--chrome-bg); color: var(--ink); font-family: var(--font-sans); font-size: 14px; -webkit-font-smoothing: antialiased; overflow-x: hidden; }
:where(button, a, input, textarea, select, [tabindex]):focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

@keyframes tab-in { from { opacity: 0; transform: translateY(8px); } to { opacity: 1; transform: none; } }
@keyframes shimmer { 100% { transform: translateX(100%); } }
@keyframes stagger-in { from { opacity: 0; transform: translateY(10px); } to { opacity: 1; transform: none; } }
@keyframes badge-pulse { 0%,100% { box-shadow: 0 0 0 0 color-mix(in oklch, var(--danger) 45%, transparent); } 50% { box-shadow: 0 0 0 5px transparent; } }
@keyframes zoomin { from { opacity: 0; transform: scale(0.95); } to { opacity: 1; transform: none; } }
@keyframes spin { to { transform: rotate(360deg); } }
@media (prefers-reduced-motion: reduce) { *, *::before, *::after { animation-duration: .01ms !important; animation-iteration-count: 1 !important; transition-duration: .01ms !important; } }

.chrome { position: sticky; top: env(safe-area-inset-top, 0px); z-index: 50; display: flex; flex-wrap: wrap; align-items: center; gap: 10px 16px; padding-block: 10px; padding-inline: 16px; background: var(--chrome-bg); border-bottom: 1px solid var(--chrome-border); }
.chrome-tag { font-family: ui-monospace, Menlo, monospace; font-size: 10px; font-weight: 700; letter-spacing: .12em; text-transform: uppercase; color: var(--chrome-ink); opacity: .75; }
.chrome-group { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; min-width: 0; }
.chrome-label { font-size: 10.5px; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; color: var(--chrome-ink); opacity: .7; }
.chrome-btn { font: inherit; font-size: 12px; font-weight: 600; color: var(--chrome-ink); background: transparent; border: 1px solid var(--chrome-border); border-radius: 8px; padding: 5px 10px; cursor: pointer; transition: background .2s, color .2s, border-color .2s; }
.chrome-btn:hover { background: var(--neutral-bg); }
.chrome-btn[aria-pressed='true'] { background: var(--ink); border-color: var(--ink); color: var(--chrome-bg); }
.chrome-note { padding-block: 8px; padding-inline: 16px; background: var(--chrome-bg); border-bottom: 1px solid var(--chrome-border); font-family: ui-monospace, Menlo, monospace; font-size: 11px; line-height: 1.6; color: var(--chrome-ink); opacity: .85; }

.viewport { position: relative; min-height: 100vh; overflow: hidden; isolation: isolate; }
.mesh { position: absolute; inset: 0; z-index: 0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); }
.blob { position: absolute; border-radius: 50%; filter: blur(10px); z-index: 0; pointer-events: none; }
.blob-a { top: -170px; right: -130px; width: 560px; height: 560px; background: radial-gradient(circle, oklch(70% .12 290 / .32), transparent 70%); }
.blob-b { bottom: -220px; left: 180px; width: 640px; height: 640px; background: radial-gradient(circle, oklch(75% .1 200 / .28), transparent 70%); }
.shell { position: relative; z-index: 1; display: flex; gap: 20px; padding-block: 20px; padding-inline: 16px; min-height: 100vh; }

.card { background: var(--surface); border: 1px solid var(--border); border-radius: var(--radius-xl); backdrop-filter: blur(28px) saturate(1.6); -webkit-backdrop-filter: blur(28px) saturate(1.6); box-shadow: 0 1px 2px oklch(30% .03 260 / .04), 0 24px 60px -20px oklch(30% .08 260 / .28); }

.sidebar { width: 256px; flex-shrink: 0; display: none; flex-direction: column; gap: 24px; padding: 20px; }
@media (min-width: 1024px) { .sidebar { display: flex; } }
.brand { display: flex; align-items: center; gap: 10px; }
.brand-mark { width: 34px; height: 34px; border-radius: var(--radius-sm); background: linear-gradient(135deg, var(--accent), var(--accent-2)); display: grid; place-items: center; color: #fff; font-family: var(--font-heading); font-weight: 700; font-size: 14px; }
.brand-name { font-family: var(--font-heading); font-weight: 600; font-size: 14.5px; letter-spacing: -.01em; }
.sidebar-rol { margin-top: 16px; font-size: 13px; font-weight: 600; color: var(--ink-faint); }
.sidebar-user { margin-top: 3px; font-family: var(--font-heading); font-size: 15px; font-weight: 600; }
.nav { position: relative; display: flex; flex-direction: column; gap: 4px; flex: 1; }
.nav-ind { position: absolute; left: 0; z-index: 0; border-radius: var(--radius-lg); background: linear-gradient(135deg, var(--accent), var(--accent-2)); transition: transform .3s var(--spring), width .3s var(--spring), height .3s var(--spring); }
.nav-item { position: relative; z-index: 1; display: flex; align-items: center; gap: 10px; padding: 10px 12px; border-radius: var(--radius-lg); font-size: 14px; font-weight: 500; color: var(--ink-soft); background: transparent; border: 0; font-family: inherit; text-align: left; cursor: pointer; transition: background .3s var(--spring), color .3s var(--spring), transform .3s var(--spring); }
.nav-item:hover { background: var(--neutral-bg); color: var(--ink); transform: translateX(3px); }
.nav-item[aria-current='page'] { color: #fff; font-weight: 600; }
.nav-item[aria-current='page']:hover { background: transparent; color: #fff; }
.sidebar-foot { border-top: 1px solid var(--border); padding-top: 12px; }
.logout { display: flex; width: 100%; align-items: center; gap: 10px; padding: 10px 12px; border: 0; background: transparent; border-radius: var(--radius-lg); font: inherit; font-size: 14px; font-weight: 500; color: var(--ink-faint); cursor: pointer; }
.logout:hover { color: var(--danger); }

.main { flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 20px; }
.topheader { width: 100%; max-width: 1200px; margin-inline: auto; display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 12px 16px; }
.th-left { display: flex; min-width: 0; align-items: center; gap: 12px; }
.th-right { display: flex; flex-shrink: 0; align-items: center; gap: 12px; }
.th-titulo { font-family: var(--font-heading); font-size: 16px; font-weight: 700; }
@media (min-width: 1024px) { .th-titulo { display: none; } }
.burger { display: grid; place-items: center; width: 36px; height: 36px; border-radius: var(--radius-lg); background: transparent; border: 1px solid var(--border); color: var(--ink); cursor: pointer; flex-shrink: 0; }
@media (min-width: 1024px) { .burger { display: none; } }
.perfil { display: flex; align-items: center; gap: 10px; text-decoration: none; color: inherit; }
.perfil:hover { opacity: .8; }
.avatar { width: 36px; height: 36px; border-radius: var(--radius-sm); flex-shrink: 0; background: linear-gradient(135deg, var(--accent), var(--accent-2)); display: grid; place-items: center; color: #fff; font-family: var(--font-heading); font-weight: 700; font-size: 13px; }
.perfil-datos { display: none; }
@media (min-width: 640px) { .perfil-datos { display: block; } }
.perfil-nombre { font-size: 13px; font-weight: 700; line-height: 1.25; }
.perfil-rol { font-size: 11px; line-height: 1.25; color: var(--ink-faint); }
.theme-toggle { position: relative; height: 32px; width: 56px; flex-shrink: 0; border-radius: 999px; border: 1px solid var(--border); background: var(--neutral-bg); cursor: pointer; padding: 0; transition: background .3s; }
.theme-toggle[aria-pressed='true'] { background: linear-gradient(135deg, var(--accent), var(--accent-2)); }
.theme-knob { position: absolute; top: 3px; left: 3px; display: grid; place-items: center; height: 24px; width: 24px; border-radius: 999px; background: var(--surface); box-shadow: 0 1px 2px oklch(30% .03 260 / .14); transition: transform .3s cubic-bezier(.34,1.56,.64,1); color: var(--ink-faint); }
.theme-toggle[aria-pressed='true'] .theme-knob { transform: translateX(24px); color: var(--accent); }
.bell { position: relative; display: grid; place-items: center; width: 36px; height: 36px; border-radius: var(--radius-lg); background: transparent; border: 1px solid var(--border); color: var(--ink); cursor: pointer; transition: transform .25s var(--spring); }
.bell:hover { transform: scale(1.06); }
.bell-badge { position: absolute; top: -5px; right: -5px; min-width: 17px; height: 17px; padding: 0 4px; border-radius: 999px; background: var(--danger); color: #fff; font-size: 9.5px; font-weight: 800; display: grid; place-items: center; border: 2px solid var(--bg1); animation: badge-pulse 2.4s ease-in-out infinite; }

.page { width: 100%; max-width: 1200px; margin-inline: auto; display: flex; flex-direction: column; gap: 24px; }
h1.title { font-family: var(--font-heading); font-size: 24px; font-weight: 700; letter-spacing: -.015em; margin: 0; text-wrap: balance; }
.subtitle { margin-top: 2px; font-size: 14px; color: var(--ink-soft); }
h2.section-title { font-family: var(--font-heading); font-size: 15px; font-weight: 600; margin: 0; }
.page-head { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 12px; }
.crumbs { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; font-size: 13px; }
.crumb { font-weight: 500; color: var(--ink-faint); background: none; border: 0; font-family: inherit; font-size: 13px; padding: 0; cursor: pointer; }
.crumb:hover { color: var(--accent); }
.crumb-actual { font-weight: 600; color: var(--ink); }
.crumbs svg { color: var(--ink-faint); }
.route { font-family: ui-monospace, Menlo, monospace; font-size: 11px; color: var(--ink-faint); background: var(--neutral-bg); border-radius: 8px; padding: 4px 8px; width: fit-content; max-width: 100%; overflow-wrap: anywhere; }

.pill { display: inline-flex; width: fit-content; align-items: center; gap: 6px; border-radius: 999px; padding: 4px 12px; font-size: 11px; font-weight: 700; white-space: nowrap; }
.pill-success { background: var(--success-bg); color: var(--success); }
.pill-warning { background: var(--warning-bg); color: var(--warning); }
.pill-danger { background: var(--danger-bg); color: var(--danger); }
.pill-accent { background: var(--accent-soft); color: var(--accent); }
.pill-neutral { background: var(--neutral-bg); color: var(--neutral-ink); }
.pill-dot { width: 8px; height: 8px; border-radius: 50%; background: currentColor; }
.pill-trunc { max-width: 14rem; overflow: hidden; text-overflow: ellipsis; display: inline-block; }

.tabs-list { position: relative; display: inline-flex; width: fit-content; max-width: 100%; align-items: center; justify-content: center; gap: 2px; height: 32px; padding: 3px; border-radius: var(--radius-lg); background: var(--neutral-bg); }
.tabs-ind { position: absolute; inset-block: 3px; left: 0; z-index: 0; border-radius: var(--radius-md); background: linear-gradient(135deg, var(--accent), var(--accent-2)); box-shadow: 0 4px 16px -4px color-mix(in oklch, var(--accent) 65%, transparent); transition: transform .3s var(--spring), width .3s var(--spring); }
.tab { position: relative; z-index: 10; display: inline-flex; height: calc(100% - 1px); flex: 1; align-items: center; justify-content: center; padding: 2px 12px; border: 1px solid transparent; border-radius: var(--radius-md); background: transparent; font: inherit; font-size: 14px; font-weight: 500; white-space: nowrap; color: var(--ink-faint); cursor: pointer; transition: color .2s; }
.tab:hover { color: var(--ink); }
.tab[aria-selected='true'] { color: #fff; }
.tab-panel { animation: tab-in .28s var(--spring) both; }

.btn { display: inline-flex; flex-shrink: 0; align-items: center; justify-content: center; gap: 6px; height: 32px; padding-inline: 10px; border: 1px solid transparent; border-radius: var(--radius-lg); font: inherit; font-size: 14px; font-weight: 500; white-space: nowrap; cursor: pointer; transition: background .2s, transform .2s var(--spring), box-shadow .2s var(--spring), color .2s, opacity .2s; }
.btn:active { transform: translateY(1px); }
.btn[disabled] { pointer-events: none; opacity: .5; }
.btn-gradient { border-radius: var(--radius-xl); font-weight: 600; color: #fff; background: linear-gradient(135deg, var(--accent), var(--accent-2)); box-shadow: 0 10px 24px -8px color-mix(in oklch, var(--accent) 60%, transparent); }
.btn-gradient:hover { transform: translateY(-2px); box-shadow: 0 16px 34px -8px color-mix(in oklch, var(--accent) 65%, transparent); }
.btn-outline { border-color: var(--border); background: transparent; color: var(--ink); }
.btn-outline:hover { background: var(--neutral-bg); }
.btn-destructive { background: color-mix(in oklch, var(--danger) 12%, transparent); color: var(--danger); }
.btn-destructive:hover { background: color-mix(in oklch, var(--danger) 22%, transparent); }
.btn-sm { height: 28px; padding-inline: 10px; border-radius: 12px; font-size: 12.8px; }
.btn-sm.btn-gradient { border-radius: var(--radius-lg); }
.spinner { animation: spin .9s linear infinite; }
.btn-link { background: transparent; border: 0; font: inherit; font-size: 12px; font-weight: 700; color: var(--accent); cursor: pointer; padding: 0; }
.btn-link:hover { text-decoration: underline; }

.field { display: flex; flex-direction: column; gap: 6px; }
.field-head { display: flex; align-items: baseline; justify-content: space-between; gap: 12px; }
.lbl { font-size: 12px; font-weight: 700; color: var(--ink-soft); }
.counter { font-size: 11px; color: var(--ink-faint); font-variant-numeric: tabular-nums; }
.counter.cerca { color: var(--warning); font-weight: 700; }
.input, .textarea, .select { width: 100%; font: inherit; font-size: 14px; color: var(--ink); background: transparent; border: 1px solid var(--border); border-radius: var(--radius-lg); padding: 7px 10px; transition: border-color .2s, box-shadow .2s; }
.input, .select { height: 32px; }
.select { appearance: none; background-image: linear-gradient(45deg, transparent 50%, var(--ink-faint) 50%), linear-gradient(135deg, var(--ink-faint) 50%, transparent 50%); background-position: calc(100% - 16px) 14px, calc(100% - 11px) 14px; background-size: 5px 5px, 5px 5px; background-repeat: no-repeat; padding-right: 30px; }
.input::placeholder, .textarea::placeholder { color: var(--ink-faint); }
.input:focus, .textarea:focus, .select:focus { border-color: var(--accent); box-shadow: 0 0 0 3px color-mix(in oklch, var(--accent) 22%, transparent); }
.input[readonly] { cursor: default; color: var(--ink-soft); }
.textarea { min-height: 96px; resize: vertical; line-height: 1.55; padding: 9px 10px; }
.hint { font-size: 12px; color: var(--ink-faint); line-height: 1.5; }
.hint-aviso { color: var(--ink-soft); }
fieldset.chips-set { border: 0; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 6px; }
legend.lbl { padding: 0; }
.chips { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
.select-inline { width: auto; min-width: 104px; }

.banner { display: flex; gap: 10px; align-items: flex-start; border-radius: var(--radius-md); padding: 10px 12px; font-size: 12.5px; line-height: 1.5; }
.banner-neutral { background: var(--neutral-bg); color: var(--ink); }
.banner b { font-weight: 800; }
.banner svg { flex-shrink: 0; margin-top: 1px; color: var(--ink-faint); }

/* ===== Audiencia ===== */
.aud-box { display: flex; flex-direction: column; gap: 8px; border-radius: var(--radius-md); background: color-mix(in oklch, var(--neutral-bg) 55%, transparent); padding: 10px 12px; }
.aud-linea { font-size: 12.5px; color: var(--ink-soft); line-height: 1.5; }
.aud-conteo { font-size: 13px; font-weight: 700; color: var(--ink); font-variant-numeric: tabular-nums; transition: opacity .2s; }
.aud-conteo.calculando { opacity: .5; }
.aud-cero { color: var(--danger); font-weight: 600; }
.aud-nombres { font-size: 12px; color: var(--ink-faint); }

/* ===== Fila de aviso, colapsable ===== */
.avisos { display: flex; flex-direction: column; gap: 2px; padding: 0 4px 8px; }
.aviso { border-radius: var(--radius-2xl); }
.aviso-fila { display: flex; align-items: center; gap: 10px; width: 100%; padding: 11px 12px; border: 0; border-radius: var(--radius-2xl); background: transparent; font: inherit; text-align: left; cursor: pointer; transition: background .25s; }
.aviso-fila:hover { background: color-mix(in oklch, var(--neutral-bg) 60%, transparent); }
.caret { flex-shrink: 0; color: var(--ink-faint); transition: transform .25s var(--spring); }
.aviso[data-abierto='true'] .caret { transform: rotate(90deg); }
.aviso[data-abierto='true'] > .aviso-fila { background: color-mix(in oklch, var(--neutral-bg) 60%, transparent); }
.aviso-titulo { font-family: var(--font-heading); font-size: 13.8px; font-weight: 600; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.aviso-cuando { margin-left: auto; flex-shrink: 0; font-size: 11.5px; color: var(--ink-faint); }
.aviso-detalle { display: flex; flex-direction: column; gap: 10px; padding: 4px 12px 14px 34px; }
.aviso-cuerpo { font-size: 13px; color: var(--ink-soft); line-height: 1.6; max-width: 68ch; }
.aviso-meta { font-size: 12px; color: var(--ink-faint); display: flex; flex-wrap: wrap; align-items: center; gap: 6px; }
.aviso-fechas { display: flex; flex-wrap: wrap; align-items: center; gap: 6px 16px; font-size: 11.5px; color: var(--ink-faint); font-variant-numeric: tabular-nums; }
.aviso-fechas b { font-weight: 700; color: var(--ink-soft); font-size: 10.5px; letter-spacing: .03em; text-transform: uppercase; margin-right: 4px; }
.aviso-tz { margin-left: auto; padding: 2px 8px; border-radius: 999px; background: var(--neutral-bg); color: var(--neutral-ink); font-size: 10px; font-weight: 700; }
.aviso-pie { display: flex; flex-wrap: wrap; align-items: center; gap: 10px; }
/* Sin `margin-left:auto`: la fila de detalle vive dentro de una tabla con
   min-width, así que empujar a la derecha deja las acciones fuera del viewport
   y obliga a scrollear en horizontal para llegar a Eliminar. */
.aviso-acciones { display: flex; gap: 8px; }
/* Una card con tabla de columna fija va con base sólida: la celda fija necesita
   fondo opaco sí o sí, y si la card sigue translúcida la celda se recorta contra
   ella y se lee como un panel flotante. Los dos usan exactamente la misma
   composición de tokens, así que no hay borde visible entre una y otra. */
.card-tabla {
  background-color: var(--bg1);
  background-image: linear-gradient(var(--surface), var(--surface));
}
.tabla-wrap { overflow-x: auto; }
.tavisos { width: 100%; min-width: 880px; border-collapse: collapse; }
.tavisos th {
  text-align: left; font-size: 10.5px; font-weight: 700; letter-spacing: .04em; text-transform: uppercase;
  color: var(--ink-faint); padding: 10px 12px; border-bottom: 1px solid var(--border); white-space: nowrap;
}
.tavisos th.num, .tavisos td.num { text-align: left; font-variant-numeric: tabular-nums; }
.tavisos td { padding: 11px 12px; border-bottom: 1px solid color-mix(in oklch, var(--border) 55%, transparent); vertical-align: middle; font-size: 12.5px; color: var(--ink-soft); }
.tavisos tr.fila-aviso { cursor: pointer; transition: background .2s; }
.tavisos tr.fila-aviso:hover > td:not(.col-aviso) { background: var(--accent-soft); }
.tavisos tr.fila-aviso:hover > td.col-aviso { --capa-fila: linear-gradient(var(--accent-soft), var(--accent-soft)); }
/* Abierta: tinte neutro compartido con la fila de detalle + riel de acento,
   para que el bloque expandido se lea como una unidad y no compita con los
   rellenos de lo que va adentro (banners, pills). El celeste queda para hover. */
.tavisos tr.fila-aviso[data-abierto='true'] > td:not(.col-aviso),
.tavisos tr.detalle > td { background: color-mix(in oklch, var(--neutral-bg) 42%, transparent); }
.tavisos tr.fila-aviso[data-abierto='true'] > td { border-bottom-color: transparent; }
.tavisos tr.fila-aviso[data-abierto='true']:hover > td:not(.col-aviso) { background: color-mix(in oklch, var(--neutral-bg) 55%, transparent); }
.tavisos tr.fila-aviso[data-abierto='true'] > td.col-aviso {
  --capa-fila: linear-gradient(color-mix(in oklch, var(--neutral-bg) 42%, transparent), color-mix(in oklch, var(--neutral-bg) 42%, transparent));
}
.tavisos tr.fila-aviso[data-abierto='true']:hover > td.col-aviso {
  --capa-fila: linear-gradient(color-mix(in oklch, var(--neutral-bg) 55%, transparent), color-mix(in oklch, var(--neutral-bg) 55%, transparent));
}
.tavisos tr.fila-aviso[data-abierto='true'] > td:first-child {
  box-shadow: inset 3px 0 0 var(--accent);
}
.tavisos tr.detalle > td:first-child { box-shadow: inset 3px 0 0 var(--accent); }
.disclose[aria-expanded='true'] .caret { transform: rotate(90deg); }
/* La columna que da identidad queda fija: con 7 columnas siempre hay scroll
   horizontal, y sin esto ves "Evaluación · Vigente · 23/09" sin saber de qué
   aviso es. Las celdas sticky necesitan fondo opaco, así que se compone
   --surface sobre --bg1 (mismos tokens, el oscuro sale solo) y el tinte de
   estado de la fila se apila como una capa más. */
.tavisos .col-aviso,
.tavisos thead th:first-child {
  position: sticky; left: 0; z-index: 2;
  background-color: var(--bg1);
  background-image: var(--capa-fila, linear-gradient(transparent, transparent)),
                    linear-gradient(var(--surface), var(--surface));
  border-right: 1px solid color-mix(in oklch, var(--border) 50%, transparent);
}
.tavisos .col-aviso { font-family: var(--font-heading); font-size: 14px; font-weight: 500; color: var(--ink); min-width: 280px; line-height: 1.4; letter-spacing: -0.005em; }
.tavisos .col-cat { white-space: nowrap; }
.tavisos .celda-aviso { display: flex; align-items: center; gap: 8px; }
.disclose {
  display: inline-flex; align-items: center; gap: 8px; min-width: 0;
  background: transparent; border: 0; padding: 0; margin: 0;
  font: inherit; color: inherit; text-align: left; cursor: pointer;
}

.disclose > span { text-wrap: balance; }
.pill-inline { vertical-align: 2px; margin-left: 2px; }
.pill-boton { border: 0; cursor: pointer; font-family: inherit; transition: filter .2s, box-shadow .2s; }
.pill-boton:hover { filter: brightness(1.06); box-shadow: 0 0 0 2px color-mix(in oklch, var(--accent) 35%, transparent); }
.tavisos .fecha { font-size: 12px; color: var(--ink-faint); white-space: nowrap; }
.tavisos .fecha small { display: block; font-size: 10.5px; color: var(--ink-faint); opacity: .85; }
.tavisos .vacio { color: var(--ink-faint); }
.tavisos tr.detalle > td { padding: 0 12px 16px 16px; }
.tavisos tr.detalle .detalle-caja { position: sticky; left: 16px; }
.detalle-caja { display: flex; flex-direction: column; gap: 12px; max-width: 78ch; }
/* Nota dentro de una fila expandida: sin relleno propio, para no apilar fondos
   sobre el tinte de la fila. Solo una regla lateral y texto. */
.nota-fila { display: flex; gap: 10px; align-items: flex-start; padding: 2px 0 2px 12px; border-left: 3px solid var(--accent-2); font-size: 12.5px; line-height: 1.5; color: var(--ink-soft); }
.nota-fila svg { flex-shrink: 0; margin-top: 2px; color: var(--accent-2); }
.nota-fila b { font-weight: 800; color: var(--ink); }
.detalle-bloque { display: flex; flex-direction: column; gap: 5px; }
.detalle-titulo { font-size: 10.5px; font-weight: 700; letter-spacing: .04em; text-transform: uppercase; color: var(--ink-faint); }
.tabla-nota { padding: 10px 16px 0; font-size: 11px; color: var(--ink-faint); }
.list-head { display: flex; align-items: center; gap: 8px; padding: 16px 20px 8px; font-family: var(--font-heading); font-size: 14px; font-weight: 600; }
.list-head .count { font-family: var(--font-sans); font-size: 12px; font-weight: 600; color: var(--ink-faint); }
.list-head.apagada { color: var(--ink-soft); }

.empty { display: flex; flex: 1; flex-direction: column; align-items: center; justify-content: center; gap: 8px; padding: 32px 16px; text-align: center; }
.empty-icon { font-size: 24px; }
.empty-title { font-family: var(--font-heading); font-size: 15px; font-weight: 600; }
.empty-desc { font-size: 13px; color: var(--ink-faint); max-width: 24rem; }

.sk { position: relative; overflow: hidden; border-radius: var(--radius-lg); background: var(--neutral-bg); }
.sk::after { content: ''; position: absolute; inset: 0; transform: translateX(-100%); background: linear-gradient(90deg, transparent, var(--shimmer-hi), transparent); animation: shimmer 1.6s ease-in-out infinite; }

.grid-inicio { display: grid; grid-template-columns: 1fr; gap: 20px; }
@media (min-width: 1024px) { .grid-inicio { grid-template-columns: 2fr 1fr; } }
.nov { display: flex; flex-direction: column; gap: 5px; padding: 12px 0; }
.nov + .nov, #nov-extra .nov:first-child { border-top: 1px solid var(--border); }
.nov-head { display: flex; flex-wrap: wrap; align-items: baseline; gap: 8px; }
.nov-materia { font-size: 12px; font-weight: 700; color: var(--ink-soft); }
.nov-docente, .nov-editado { font-size: 11.5px; color: var(--ink-faint); }
.nov-cat { font-size: 11.5px; color: var(--ink-faint); }
.nov-cat::before { content: '· '; }
.nov-time { font-size: 11.5px; color: var(--ink-faint); margin-left: auto; }
.nov-title { font-family: var(--font-heading); font-size: 14px; font-weight: 600; }
.nov-body { font-size: 13px; color: var(--ink-soft); line-height: 1.6; }
.nov-body.clamp { display: -webkit-box; -webkit-line-clamp: 6; line-clamp: 6; -webkit-box-orient: vertical; overflow: hidden; }
.banda { display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 12px; }
.stagger > * { animation: stagger-in .4s var(--spring) both; }

.pop-wrap { position: relative; }
.pop { position: absolute; top: calc(100% + 8px); right: 0; z-index: 30; width: min(330px, calc(100vw - 48px)); border-radius: var(--radius-xl); overflow: hidden; background: var(--surface); border: 1px solid var(--border); backdrop-filter: blur(28px) saturate(1.6); -webkit-backdrop-filter: blur(28px) saturate(1.6); box-shadow: 0 1px 2px oklch(30% .03 260 / .04), 0 24px 60px -20px oklch(30% .08 260 / .28); }
.pop-head { display: flex; align-items: center; justify-content: space-between; padding: 12px 14px; border-bottom: 1px solid var(--border); font-family: var(--font-heading); font-size: 13px; font-weight: 600; }
.noti { display: flex; flex-direction: column; gap: 2px; width: 100%; padding: 10px 14px; border: 0; border-bottom: 1px solid var(--border); border-left: 4px solid transparent; background: transparent; font: inherit; text-align: left; cursor: pointer; transition: background .2s; }
.noti:last-child { border-bottom: 0; }
.noti:hover { background: var(--accent-soft); }
.noti-unread { background: color-mix(in oklch, var(--accent-soft) 45%, transparent); }
.noti-accent2 { border-left-color: var(--accent-2); }
.noti-success { border-left-color: var(--success); }
.noti-tipo { font-size: 12px; font-weight: 800; }
.noti-accent2 .noti-tipo { color: var(--accent-2); }
.noti-success .noti-tipo { color: var(--success); }
.noti-msg { font-size: 12px; color: var(--ink-soft); }
.noti-time { font-size: 10.5px; color: var(--ink-faint); }
.noti-dot { width: 6px; height: 6px; border-radius: 50%; background: var(--accent); flex-shrink: 0; }
.noti-row { display: flex; align-items: center; gap: 7px; }
.noti-go { font-size: 10.5px; font-weight: 700; color: var(--accent); }

.fila { display: flex; align-items: center; justify-content: space-between; gap: 16px; padding: 12px 16px; border-radius: var(--radius-2xl); cursor: pointer; background: transparent; border: 0; width: 100%; font: inherit; text-align: left; transition: background .25s; }
.fila:hover { background: color-mix(in oklch, var(--neutral-bg) 60%, transparent); }
.fila:hover .chev { transform: translateX(3px); }
.chev { transition: transform .25s; color: var(--ink-faint); flex-shrink: 0; }
.fila-nombre { font-family: var(--font-heading); font-size: 13.5px; font-weight: 600; }
.fila-sub { margin-top: 2px; font-size: 11px; color: var(--ink-faint); }
.fila-izq { display: flex; align-items: center; gap: 10px; min-width: 0; }
.fila-right { display: flex; align-items: center; gap: 10px; flex-shrink: 0; }
.fila-avisos { font-size: 12px; color: var(--ink-faint); }
@media (max-width: 720px) { .fila-avisos { display: none; } }
.filas { display: flex; flex-direction: column; gap: 4px; padding: 0 4px 8px; }

.overlay { position: fixed; inset: 0; z-index: 60; display: grid; place-items: center; padding: 16px; background: oklch(0% 0 0 / .38); backdrop-filter: blur(4px); -webkit-backdrop-filter: blur(4px); }
/* El vidrio del sistema es translúcido a propósito, pero un Dialog necesita
   base opaca o el contenido de atrás compite con el formulario — sobre todo
   en oscuro. Se compone --surface SOBRE --bg1, los dos tokens, así que el
   modo oscuro sale solo y no se hardcodea ningún color. */
.dialog {
  width: 100%; max-width: 512px; max-height: calc(100vh - 32px); overflow-y: auto;
  border-radius: var(--radius-xl); padding: 16px; display: grid; gap: 16px;
  background-color: var(--bg1);
  background-image: linear-gradient(var(--surface), var(--surface));
  box-shadow: 0 0 0 1px color-mix(in oklch, var(--ink) 14%, transparent), 0 32px 80px -20px oklch(20% .1 260 / .55);
  backdrop-filter: blur(28px) saturate(1.6); -webkit-backdrop-filter: blur(28px) saturate(1.6);
  animation: zoomin .12s ease-out;
}
.dialog-sm { max-width: 384px; }
.dialog h3 { font-family: var(--font-heading); font-size: 16px; font-weight: 700; margin: 0; text-wrap: balance; }
.dialog p { margin: 0; font-size: 13px; color: var(--ink-soft); line-height: 1.6; }
.dialog-body { display: flex; flex-direction: column; gap: 16px; }
.dialog-footer { margin: 0 -16px -16px; padding: 16px; border-top: 1px solid var(--border); background: var(--neutral-bg); border-radius: 0 0 var(--radius-xl) var(--radius-xl); display: flex; flex-direction: column-reverse; gap: 8px; }
@media (min-width: 640px) { .dialog-footer { flex-direction: row; justify-content: flex-end; } }

/* Tabla de investigación del segmento */
.roster { width: 100%; border-collapse: collapse; font-size: 12.5px; }
.roster th { text-align: left; font-size: 10.5px; font-weight: 700; letter-spacing: .04em; text-transform: uppercase; color: var(--ink-faint); padding: 6px 8px; border-bottom: 1px solid var(--border); position: sticky; top: 0; background: var(--surface); }
.roster td { padding: 7px 8px; border-bottom: 1px solid color-mix(in oklch, var(--border) 60%, transparent); }
.roster tr:hover td { background: var(--accent-soft); }
.roster .num { font-variant-numeric: tabular-nums; text-align: center; }
.roster .leg { font-weight: 700; color: var(--ink); text-align: left; }
.roster .mal { color: var(--danger); font-weight: 700; }
.roster .falta { color: var(--warning); font-weight: 700; }
.roster-wrap { max-height: 320px; overflow-y: auto; overflow-x: auto; border-radius: var(--radius-md); border: 1px solid var(--border); }

.toasts { position: fixed; z-index: 70; right: 16px; bottom: calc(16px + env(safe-area-inset-bottom, 0px)); display: flex; flex-direction: column; gap: 8px; max-width: min(400px, calc(100vw - 32px)); }
.toast { display: flex; align-items: flex-start; gap: 9px; border-radius: var(--radius-lg); padding: 11px 14px; background: var(--surface); border: 1px solid var(--border); backdrop-filter: blur(28px) saturate(1.6); -webkit-backdrop-filter: blur(28px) saturate(1.6); box-shadow: 0 14px 40px -12px oklch(20% .06 260 / .4); font-size: 12.5px; color: var(--ink); line-height: 1.5; animation: stagger-in .28s var(--spring); }
.toast-ok { color: var(--success); flex-shrink: 0; }

.drawer-overlay { position: fixed; inset: 0; z-index: 55; background: oklch(0% 0 0 / .2); backdrop-filter: blur(2px); }
.drawer { position: fixed; inset-block: 0; left: 0; z-index: 56; width: min(288px, 80vw); padding: 20px; display: flex; flex-direction: column; gap: 24px; background: var(--surface); backdrop-filter: blur(28px) saturate(1.6); -webkit-backdrop-filter: blur(28px) saturate(1.6); border-right: 1px solid var(--border); animation: slidein-x .24s var(--spring); }
@keyframes slidein-x { from { transform: translateX(-100%); } to { transform: none; } }
.drawer-close { position: absolute; top: 16px; right: 16px; display: grid; place-items: center; width: 32px; height: 32px; border-radius: var(--radius-lg); background: transparent; border: 1px solid var(--border); color: var(--ink); cursor: pointer; }

.stack { display: flex; flex-direction: column; gap: 16px; }
.p20 { padding: 20px; }
.p0 { padding: 0 0 8px; }
.gap8 { display: flex; flex-direction: column; gap: 8px; }
.rowgap { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
.muted { color: var(--ink-faint); font-size: 12px; }

.meter { display: flex; align-items: center; gap: 8px; min-width: 150px; }
.meter-bar { position: relative; flex: 1; height: 6px; border-radius: 999px; background: var(--neutral-bg); overflow: hidden; min-width: 56px; }
.meter-bar > i { position: absolute; inset: 0 auto 0 0; border-radius: 999px; background: var(--success); transition: width .5s var(--spring); }
.meter-bar.warn > i { background: var(--warning); }
.meter-txt { font-size: 12px; font-weight: 600; color: var(--ink-soft); white-space: nowrap; font-variant-numeric: tabular-nums; }
.tlect { width: 100%; min-width: 560px; border-collapse: collapse; }
.tlect th { text-align: left; font-size: 10.5px; font-weight: 700; letter-spacing: .04em; text-transform: uppercase; color: var(--ink-faint); padding: 10px 12px; border-bottom: 1px solid var(--border); white-space: nowrap; position: sticky; top: 0; }
.tlect td { padding: 10px 12px; border-bottom: 1px solid color-mix(in oklch, var(--border) 55%, transparent); font-size: 12.5px; color: var(--ink-soft); font-variant-numeric: tabular-nums; }
.tlect tbody tr:hover td { background: var(--accent-soft); }
.tlect td.who { font-family: var(--font-heading); font-size: 13.5px; font-weight: 500; color: var(--ink); }
.th-btn { display: inline-flex; align-items: center; gap: 4px; font: inherit; font-size: inherit; font-weight: inherit; letter-spacing: inherit; text-transform: inherit; color: inherit; background: none; border: 0; padding: 0; cursor: pointer; }
.th-btn:hover { color: var(--ink); }
.th-btn[data-on='true'] { color: var(--accent); }
.filt-wrap { position: relative; display: inline-block; }
.filt-pop { position: absolute; z-index: 20; top: calc(100% + 6px); left: 0; min-width: 190px; padding: 8px; border-radius: var(--radius-md); background: var(--dialog-bg, var(--surface)); border: 1px solid var(--border); box-shadow: 0 14px 40px -12px oklch(20% .06 260 / .4); text-transform: none; letter-spacing: 0; display: flex; flex-direction: column; gap: 2px; }
.filt-opt { display: flex; align-items: center; gap: 8px; padding: 6px 8px; border-radius: 10px; font-size: 13px; font-weight: 500; color: var(--ink); cursor: pointer; }
.filt-opt:hover { background: var(--neutral-bg); }
.filt-opt input { accent-color: var(--accent); width: 15px; height: 15px; }
.pager { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 8px; padding: 12px 16px; }
.pager-pages { display: flex; align-items: center; gap: 4px; }
.pg { min-width: 32px; height: 32px; padding-inline: 8px; border-radius: var(--radius-md); border: 1px solid transparent; background: transparent; font: inherit; font-size: 13px; font-weight: 600; color: var(--ink-soft); cursor: pointer; }
.pg:hover:not([disabled]) { background: var(--neutral-bg); }
.pg[aria-current='page'] { background: var(--accent-soft); color: var(--accent); border-color: var(--border); }
.pg[disabled] { opacity: .45; cursor: default; }
.sw { position: relative; width: 38px; height: 22px; border-radius: 999px; border: 1px solid var(--border); background: var(--neutral-bg); cursor: pointer; padding: 0; flex-shrink: 0; transition: background .2s; }
.sw::after { content: ''; position: absolute; top: 2px; left: 2px; width: 16px; height: 16px; border-radius: 50%; background: var(--surface); box-shadow: 0 1px 2px oklch(30% .03 260 / .4); transition: transform .2s var(--spring); }
.sw[aria-checked='true'] { background: var(--danger); border-color: transparent; }
.sw[aria-checked='true']::after { transform: translateX(16px); background: #fff; }
.cb-row { display: flex; align-items: flex-start; gap: 10px; font-size: 14px; font-weight: 500; color: var(--ink); cursor: pointer; }
.cb-row input { accent-color: var(--accent); width: 16px; height: 16px; margin-top: 2px; }
.tira { display: flex; flex-direction: column; gap: 6px; padding: 12px 14px; border-radius: var(--radius-md); background: var(--neutral-bg); font-size: 13px; line-height: 1.5; color: var(--ink); }
.tira-line { display: flex; gap: 9px; align-items: flex-start; }
.tira-line svg { flex-shrink: 0; margin-top: 2px; color: var(--ink-faint); }
.tira-line.mail svg { color: var(--danger); }
.form-grid { display: grid; gap: 16px; grid-template-columns: 1fr; }
@media (min-width: 720px) { .form-grid.two { grid-template-columns: 1fr 1fr; } }
.acciones { display: flex; flex-wrap: wrap; align-items: center; justify-content: flex-end; gap: 10px; }
.acciones .mr-auto { margin-right: auto; }
.nov-card { cursor: pointer; transition: transform .2s var(--spring), box-shadow .2s; }
.nov-card:hover { transform: translateY(-2px); }
.nov-top { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
.nov-dot { width: 9px; height: 9px; border-radius: 50%; background: var(--accent); flex-shrink: 0; }
.nov-unread { box-shadow: inset 3px 0 0 var(--accent), 0 8px 30px -14px oklch(20% .06 260 / .35); }
.nov-t { font-family: var(--font-heading); font-size: 15px; font-weight: 600; text-wrap: balance; }
.nov-unread .nov-t { font-weight: 700; }
.nov-read-note { display: inline-flex; align-items: center; gap: 5px; font-size: 12px; color: var(--success-ink, var(--success)); font-weight: 600; }
.estado-wrap { display: flex; flex-direction: column; align-items: center; padding: 24px 16px; }
.proposed { font-size: 10px; font-weight: 800; letter-spacing: .06em; text-transform: uppercase; padding: 2px 7px; border-radius: 999px; background: var(--warning-bg); color: var(--warning-ink, var(--warning)); }
.resumen { display: grid; gap: 14px; grid-template-columns: 1fr; align-items: center; }
@media (min-width: 720px) { .resumen { grid-template-columns: auto 1fr auto; gap: 24px; } }
.big { font-family: var(--font-heading); font-size: 34px; font-weight: 700; line-height: 1; letter-spacing: -.02em; font-variant-numeric: tabular-nums; }
.big small { font-size: 15px; font-weight: 600; color: var(--ink-faint); }
.meter-lg .meter-bar { height: 10px; }
.detalle-aviso { display: flex; flex-direction: column; gap: 12px; padding: 4px 16px 16px; max-width: 78ch; }
.lbl-up { font-size: 10.5px; font-weight: 700; letter-spacing: .04em; text-transform: uppercase; color: var(--ink-faint); }
.card-row { background: var(--surface); }
@media (max-width: 767px) {
  .tlect { min-width: 0; }
  .tlect thead { display: none; }
  .tlect, .tlect tbody, .tlect tr, .tlect td { display: block; width: 100%; }
  .tlect tr { padding: 10px 14px; border-bottom: 1px solid color-mix(in oklch, var(--border) 55%, transparent); display: grid; grid-template-columns: 1fr auto; gap: 2px 10px; }
  .tlect td { border: 0; padding: 0; width: auto; }
  .tlect td.who { grid-column: 1; }
  .tlect td.est { grid-column: 2; grid-row: 1; justify-self: end; }
  .tlect td.leg { grid-column: 1; font-size: 11.5px; color: var(--ink-faint); }
  .tlect td.cuando { grid-column: 2; justify-self: end; font-size: 11.5px; color: var(--ink-faint); }
  .tlect tbody tr:hover td { background: transparent; }
  .mfilter { display: flex !important; }
  .tavisos { min-width: 760px; }
}
.mfilter { display: none; align-items: center; gap: 8px; padding: 0 16px 8px; flex-wrap: wrap; }
.tbar { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 8px; padding: 16px 20px 8px; }
</style>
<div class="chrome">
  <span class="chrome-tag">Mockup · Vidrio Líquido 2.0</span>
  <div class="chrome-group" role="group" aria-label="Pantalla">
    <span class="chrome-label">Pantalla</span>
    <button class="chrome-btn" type="button" data-screen-btn="lista" aria-pressed="true">Docente · Avisos</button>
    <button class="chrome-btn" type="button" data-screen-btn="form" aria-pressed="false">Docente · Editar / nuevo</button>
    <button class="chrome-btn" type="button" data-screen-btn="alumno" aria-pressed="false">Alumno · Novedades</button>
    <button class="chrome-btn" type="button" data-screen-btn="lectura" aria-pressed="false">Preceptor · Quién lo leyó</button>
  </div>
  <div class="chrome-group" role="group" aria-label="Estado">
    <span class="chrome-label">Estado</span>
    <button class="chrome-btn" type="button" data-state-btn="datos" aria-pressed="true">Con datos</button>
    <button class="chrome-btn" type="button" data-state-btn="vacio" aria-pressed="false">Vacío</button>
    <button class="chrome-btn" type="button" data-state-btn="cargando" aria-pressed="false">Cargando</button>
    <button class="chrome-btn" type="button" data-state-btn="error" aria-pressed="false">Error</button>
  </div>
  <div class="chrome-group" role="group" aria-label="Tema">
    <span class="chrome-label">Tema</span>
    <button class="chrome-btn" type="button" data-tema-btn="claro" aria-pressed="false">Claro</button>
    <button class="chrome-btn" type="button" data-tema-btn="oscuro" aria-pressed="false">Oscuro</button>
    <button class="chrome-btn" type="button" data-tema-btn="sistema" aria-pressed="true">Sistema</button>
  </div>
</div>
<div class="chrome-note" id="chrome-note"></div>

<div class="viewport">
  <div class="mesh"></div><div class="blob blob-a"></div><div class="blob blob-b"></div>
  <div class="shell">
    <aside class="card sidebar">
      <div>
        <div class="brand"><div class="brand-mark" aria-hidden="true">AB</div><div class="brand-name">Agustina Bermejo</div></div>
        <div class="sidebar-rol" data-rol-label>Docente</div>
        <div class="sidebar-user" data-user-label>Marina Fernández</div>
      </div>
      <nav class="nav" data-nav><span class="nav-ind" aria-hidden="true"></span></nav>
      <div class="sidebar-foot">
        <button class="logout" type="button">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5M21 12H9"/></svg>
          Cerrar sesión
        </button>
      </div>
    </aside>
    <div class="main">
      <div class="card topheader">
        <div class="th-left">
          <button class="burger" type="button" id="burger" aria-label="Abrir menú" aria-expanded="false">
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M4 7h16M4 12h16M4 17h16"/></svg>
          </button>
          <div class="th-titulo" data-rol-label>Docente</div>
        </div>
        <div class="th-right">
          <span class="perfil">
            <span class="avatar" data-avatar>MF</span>
            <span class="perfil-datos"><span class="perfil-nombre" data-who-name>Marina Fernández</span><br><span class="perfil-rol" data-rol-label>Docente</span></span>
          </span>
          <button class="bell" type="button" aria-label="Notificaciones">
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.7 21a2 2 0 0 1-3.4 0"/></svg>
            <span class="bell-badge" id="bell-count">2</span>
          </button>
        </div>
      </div>
      <section class="page" id="screen"></section>
    </div>
  </div>
</div>
<div class="toasts" id="toasts" aria-live="polite"></div>
<div id="dlg-root"></div>

<script>
(function () {
  'use strict';
  var root = document.documentElement;
  var $ = function (s, c) { return (c || document).querySelector(s); };
  var ICO = {
    chev: '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><path d="M9 6l6 6-6 6"/></svg>',
    bell: '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.7 21a2 2 0 0 1-3.4 0"/></svg>',
    mail: '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="14" rx="3"/><path d="m3 8 9 6 9-6"/></svg>',
    info: '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/></svg>',
    ok: '<svg class="toast-ok" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg>',
    check: '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg>',
    filter: '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M3 5h18l-7 8v6l-4-2v-4z"/></svg>',
    alert: '<svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v6M12 16.5h.01"/></svg>',
    inbox: '<svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M22 12h-6l-2 3h-4l-2-3H2"/><path d="M5.5 5h13l3.5 7v6a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-6z"/></svg>'
  };
  var ICONOS = {
    inicio: '<path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/>',
    comisiones: '<path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5"/><path d="M4 5.5v15A2.5 2.5 0 0 0 6.5 23H20"/>',
    asistencia: '<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18"/><path d="M9 13.2l1.7 1.7L14.5 11"/>',
    cursos: '<rect x="3" y="4" width="18" height="16" rx="3"/><path d="M8 3v3M16 3v3"/>',
    carreras: '<path d="M12 4 2 9l10 5 10-5-10-5z"/><path d="M6 11.5V16c0 1.7 2.7 3 6 3s6-1.3 6-3v-4.5"/>',
    pagos: '<rect x="2.5" y="5.5" width="19" height="13" rx="3"/><path d="M2.5 10h19"/>',
    opciones: '<circle cx="12" cy="12" r="3.2"/><path d="M12 2.5v2.2M12 19.3v2.2M4.2 4.2l1.6 1.6M18.2 18.2l1.6 1.6M2.5 12h2.2M19.3 12h2.2M4.2 19.8l1.6-1.6M18.2 5.8l1.6-1.6"/>',
    alumnos: '<circle cx="9" cy="8" r="3.2"/><path d="M3 20c0-3.3 2.7-5.5 6-5.5s6 2.2 6 5.5"/><path d="M16 5a3 3 0 0 1 0 6M18 14.8c1.9.7 3 2.4 3 5.2"/>',
    oferta: '<path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5"/><path d="M8 7h8"/>',
    mesas: '<rect x="4" y="3" width="16" height="18" rx="3"/><path d="M8 12l2.5 2.5L16 9"/>',
    solic: '<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18"/>',
    periodos: '<rect x="3" y="4" width="18" height="16" rx="3"/><path d="M3 10h18M8 3v3M16 3v3"/>'
  };
  var NAV = {
    docente: { rol: 'Docente', usuario: 'Marina Fernández', ini: 'MF', items: [['Inicio', 'inicio'], ['Mis comisiones', 'comisiones', 1], ['Tomar asistencia', 'asistencia']] },
    alumno: { rol: 'Alumno', usuario: 'Valentina Suárez', ini: 'VS', items: [['Inicio', 'inicio', 1], ['Mis cursos', 'cursos'], ['Mis carreras', 'carreras'], ['Pagos', 'pagos'], ['Opciones', 'opciones']] },
    preceptor: { rol: 'Preceptor', usuario: 'Esteban Roldán', ini: 'ER', items: [['Inicio', 'inicio'], ['Alumnos', 'alumnos'], ['Oferta académica', 'oferta', 1], ['Mesas de examen', 'mesas'], ['Solicitudes de asistencia', 'solic'], ['Períodos', 'periodos']] }
  };
  function moverInd(nav) {
    var ind = $('.nav-ind', nav), act = $('[aria-current="page"]', nav);
    if (!ind || !act) return;
    ind.style.transform = 'translateY(' + act.offsetTop + 'px)'; ind.style.width = act.offsetWidth + 'px'; ind.style.height = act.offsetHeight + 'px';
  }
  function pintarNav(k) {
    var p = NAV[k];
    var html = '<span class="nav-ind" aria-hidden="true"></span>' + p.items.map(function (it) {
      return '<button class="nav-item" type="button"' + (it[2] ? ' aria-current="page"' : '') + '><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + ICONOS[it[1]] + '</svg>' + it[0] + '</button>';
    }).join('');
    document.querySelectorAll('[data-nav]').forEach(function (n) { n.innerHTML = html; moverInd(n); });
    document.querySelectorAll('[data-rol-label]').forEach(function (n) { n.textContent = p.rol; });
    $('[data-user-label]').textContent = p.usuario; $('[data-avatar]').textContent = p.ini; $('[data-who-name]').textContent = p.usuario;
  }
  function toast(t) {
    var el = document.createElement('div'); el.className = 'toast'; el.innerHTML = ICO.ok + '<span>' + t + '</span>';
    $('#toasts').appendChild(el); setTimeout(function () { el.remove(); }, 4200);
  }
  function esc(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;'); }

  var MESES = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
  var COMISION = 'Análisis Matemático I · C1';

  var AVISOS = [
    { id: 1, t: 'Cambio de aula para el parcial del jueves', urg: true, cat: 'Evaluación', est: ['danger', 'Vigente'], creado: '3 nov', envio: '3 nov', vence: '12 nov', leidos: 18, total: 25,
      body: 'El parcial del jueves 6 de noviembre se rinde en el Aula 4 (planta alta), no en el Aula 2. Llegá 10 minutos antes con DNI y lapicera azul o negra.' },
    { id: 2, t: 'Material de repaso de la unidad 3', urg: false, cat: 'Contenido', est: ['success', 'Vigente'], creado: '28 oct', envio: '28 oct', vence: '30 nov', leidos: 22, total: 25,
      body: 'Subí a la carpeta compartida la guía de ejercicios resueltos de límites y continuidad. Las consultas, el martes en el horario de clase.' },
    { id: 3, t: 'Cierre de carga de trabajos prácticos', urg: false, cat: 'Administrativo', est: ['accent', 'Programado'], creado: '4 nov', envio: '10 nov', vence: '—', leidos: null, total: 25, prog: true,
      body: 'La carga de los TP 2 y 3 cierra el viernes 14 de noviembre a las 23:59.' },
    { id: 4, t: 'Feriado del lunes 20 de octubre', urg: false, cat: 'Administrativo', est: ['neutral', 'Vencido'], creado: '16 oct', envio: '16 oct', vence: '21 oct', leidos: 25, total: 25,
      body: 'El lunes 20 no hay clases por el feriado puente. La clase se recupera el sábado 25 de 9 a 11.' },
    { id: 5, t: 'Bienvenida a la cursada', urg: false, cat: 'General', est: ['neutral', 'Vencido'], creado: '11 ago', envio: '11 ago', vence: '15 ago', leidos: null, total: 25, viejo: true,
      body: 'Bienvenidos a Análisis Matemático I. El programa y el cronograma están en la carpeta compartida.' }
  ];

  var NOMBRES = ['Valentina Suárez', 'Bruno Caselli', 'Julieta Medina', 'Nahuel Ríos', 'Camila Ferrari', 'Tomás Leiva', 'Agustina Pérez', 'Martín Sosa', 'Lucía Benegas', 'Iván Quiroga', 'Sofía Arana', 'Federico Núñez', 'Valeria Ocampo', 'Joaquín Vera', 'Micaela Duarte', 'Gonzalo Peralta', 'Rocío Alcaraz', 'Emiliano Cabrera', 'Delfina Roldán', 'Santiago Ibarra', 'Abril Montenegro', 'Lautaro Giménez', 'Antonella Pizarro', 'Matías Coronel', 'Florencia Herrera'];
  var SIN_LEER = { 3: 1, 9: 1, 11: 1, 13: 1, 16: 1, 20: 1, 23: 1 };
  var HORAS = ['09:42', '10:05', '11:20', '13:08', '14:31', '16:47', '19:12', '21:03'];
  var ALUMNOS = NOMBRES.map(function (n, i) {
    var leyo = !SIN_LEER[i];
    return { n: n, leg: String(4702 + i * 3), leyo: leyo, ts: leyo ? (3 + (i % 3 === 0 ? 1 : 0)) * 100 + i : 0, cuando: leyo ? ((i % 3 === 0 ? 4 : 3) + ' nov · ' + HORAS[i % 8]) : '—', ord: leyo ? (i % 3 === 0 ? 4 : 3) * 10000 + (i % 8) * 100 + i : 0 };
  });

  var S = { pantalla: 'lista', estado: 'datos', abierto: null, form: null, formModo: 'editar', fSort: { k: 'n', dir: 1 }, fEstado: { leyo: true, no: true }, pag: 1, filtroAbierto: false, novLeidos: {}, novAbierto: null };

  function pillEstado(t) { return '<span class="pill pill-' + t[0] + '">' + t[1] + '</span>'; }
  function meter(a, total, lg) {
    var pct = total ? Math.round(a / total * 100) : 0;
    return '<div class="meter' + (lg ? ' meter-lg' : '') + '"><div class="meter-bar' + (pct < 50 ? ' warn' : '') + '" role="progressbar" aria-valuenow="' + a + '" aria-valuemin="0" aria-valuemax="' + total + '" aria-label="Leído por ' + a + ' de ' + total + '"><i style="width:' + pct + '%"></i></div><span class="meter-txt">' + a + ' de ' + total + '</span></div>';
  }
  function estadoVista(kind, onRetry) {
    if (kind === 'vacio') return '<div class="empty"><div class="empty-icon" style="color:var(--ink-faint)">' + ICO.inbox + '</div><div class="empty-title">' + onRetry.titulo + '</div><div class="empty-desc">' + onRetry.desc + '</div></div>';
    return '<div class="empty"><div class="empty-icon" style="color:var(--danger)">' + ICO.alert + '</div><div class="empty-title">No pudimos cargar ' + onRetry.que + '</div><div class="empty-desc">Revisá tu conexión e intentá de nuevo. Si sigue fallando, avisale a Dirección.</div><button class="btn btn-outline btn-sm" type="button" data-retry>Reintentar</button></div>';
  }
  function crumbs(arr) {
    return '<nav class="crumbs" aria-label="Breadcrumb">' + arr.map(function (c, i) {
      return i === arr.length - 1 ? '<span class="crumb-actual">' + c + '</span>' : '<button class="crumb" type="button">' + c + '</button>' + ICO.chev;
    }).join('') + '</nav>';
  }
  function skRows(n) { var h = ''; for (var i = 0; i < n; i++) h += '<div style="padding:12px 16px;display:flex;gap:14px;align-items:center"><div class="sk" style="height:14px;flex:1"></div><div class="sk" style="height:14px;width:90px"></div><div class="sk" style="height:14px;width:70px"></div></div>'; return h; }

  /* ---------- 1. Docente · lista ---------- */
  function vistaLista() {
    var head = '<div class="stack" style="gap:10px">' + crumbs(['Mis comisiones', COMISION, 'Avisos']) +
      '<div class="page-head"><div class="rowgap"><h1 class="title">' + COMISION + '</h1><span class="pill pill-success">Aprobado</span></div>' +
      '<button class="btn btn-gradient" type="button" data-go="form-nuevo">+ Nuevo aviso</button></div></div>' +
      '<div class="tabs-list" role="tablist" aria-label="Secciones"><button class="tab" type="button" role="tab" aria-selected="false">Evaluación</button><button class="tab" type="button" role="tab" aria-selected="true" style="background:var(--accent);color:#fff">Avisos</button></div>';
    var cuerpo;
    if (S.estado === 'cargando') cuerpo = '<div class="list-head"><div class="sk" style="height:14px;width:110px"></div></div>' + skRows(5);
    else if (S.estado === 'vacio') cuerpo = estadoVista('vacio', { titulo: 'Todavía no enviaste avisos', desc: 'Los avisos que publiques llegan a los alumnos de esta comisión y los ves acá con su lectura.' });
    else if (S.estado === 'error') cuerpo = estadoVista('error', { que: 'los avisos' });
    else {
      var rows = AVISOS.map(function (a) {
        var ab = S.abierto === a.id;
        var lect = a.prog ? '<span class="muted">Sin enviar</span>' : a.viejo ? '<span class="muted" title="Es anterior al registro de lectura">Sin registro</span>' : meter(a.leidos, a.total);
        var tr = '<tr class="fila-aviso" data-abierto="' + ab + '" data-toggle="' + a.id + '"><td class="col-aviso"><span class="celda-aviso"><button class="th-btn" type="button" aria-expanded="' + ab + '" aria-label="Ver detalle del aviso" style="transition:transform .2s;' + (ab ? 'transform:rotate(90deg)' : '') + '">' + ICO.chev + '</button><span>' + esc(a.t) + (a.urg ? ' <span class="pill pill-danger pill-inline" style="padding:2px 8px;font-size:10px">Urgente</span>' : '') + '</span></span></td>' +
          '<td class="col-cat">' + a.cat + '</td><td>' + pillEstado(a.est) + '</td><td class="num">' + lect + '</td><td class="fecha">' + a.creado + '</td><td class="fecha">' + a.envio + (a.prog ? '<small>programado</small>' : '') + '</td><td class="fecha">' + a.vence + '</td></tr>';
        if (ab) {
          var nota = a.prog ? 'Todavía no se envió. No hay lectura para mostrar.' : a.viejo ? 'Este aviso es anterior al registro de lectura, por eso no tiene contadores.' : 'Recibieron el aviso 25 alumnos y lo abrieron ' + a.leidos + '. El detalle de quién lo abrió lo ven Preceptoría y Dirección.';
          tr += '<tr class="detalle"><td colspan="7"><div class="detalle-aviso"><div><div class="lbl-up">Mensaje</div><p style="margin:4px 0 0;font-size:13px;line-height:1.6;color:var(--ink-soft)">' + esc(a.body) + '</p></div>' +
            '<div class="tira-line" style="font-size:12.5px;color:var(--ink-soft)">' + ICO.info + '<span>' + nota + '</span></div>' +
            '<div class="rowgap"><button class="btn btn-outline btn-sm" type="button" data-go="form-editar">Editar</button><button class="btn btn-destructive btn-sm" type="button">Eliminar</button></div></div></td></tr>';
        }
        return tr;
      }).join('');
      cuerpo = '<div class="list-head">Avisos <span class="count">· ' + AVISOS.length + '</span></div><div class="tabla-wrap"><table class="tavisos"><thead><tr><th>Aviso</th><th>Categoría</th><th>Estado</th><th>Leído por</th><th>Creado</th><th>Envío</th><th>Vence</th></tr></thead><tbody>' + rows + '</tbody></table></div>';
    }
    return head + '<div class="card card-tabla p0" data-state="' + S.estado + '">' + cuerpo + '</div>';
  }

  /* ---------- 2. Docente · formulario ---------- */
  var ORIGINAL = { title: 'Cambio de aula para el parcial del jueves', body: AVISOS[0].body, urgent: false, expires: '2025-11-12' };
  function iniciarForm(modo) {
    S.formModo = modo;
    S.form = modo === 'editar'
      ? { title: ORIGINAL.title, body: ORIGINAL.body, urgent: ORIGINAL.urgent, expires: ORIGINAL.expires, manual: null }
      : { title: '', body: '', urgent: false, expires: '', manual: null };
  }
  function cambios() {
    var f = S.form, c = [];
    if (f.title.trim() !== ORIGINAL.title.trim()) c.push('el título');
    if (f.urgent !== ORIGINAL.urgent) c.push('la urgencia');
    if (f.expires !== ORIGINAL.expires) c.push('la fecha de vencimiento');
    return c;
  }
  function notificar() { var c = cambios(); return S.form.manual !== null ? S.form.manual : c.length > 0; }
  function tiraHtml() {
    var f = S.form, edit = S.formModo === 'editar', avisa = edit ? notificar() : true;
    if (!avisa) return '<div class="tira"><div class="tira-line">' + ICO.info + '<span><b>Nadie recibe una notificación.</b> Los 25 alumnos ven el cambio cuando vuelvan a abrir el aviso.</span></div></div>';
    var h = '<div class="tira"><div class="tira-line">' + ICO.bell + '<span>' + (edit ? 'Los 25 alumnos reciben una notificación del cambio en la campana.' : 'Los 25 alumnos reciben el aviso en la campana.') + '</span></div>';
    if (f.urgent) h += '<div class="tira-line mail">' + ICO.mail + '<span><b>También por email.</b> Los avisos urgentes siempre salen por email a quienes tienen el correo verificado.</span></div>';
    else h += '<div class="tira-line">' + ICO.mail + '<span>Solo por campana: tu instituto no envía por email los avisos que no son urgentes.</span></div>';
    return h + '</div>';
  }
  function ctaTexto() {
    if (S.formModo === 'nuevo') return 'Publicar aviso';
    return notificar() ? 'Guardar y avisar' : 'Guardar cambios';
  }
  function vistaForm() {
    var f = S.form, edit = S.formModo === 'editar';
    var c = cambios();
    var casilla = edit ? '<div class="field"><label class="cb-row" for="f-notify"><input type="checkbox" id="f-notify" ' + (notificar() ? 'checked' : '') + '><span>Avisar a los alumnos de este cambio<br><span class="hint" id="f-notify-hint">' +
      (f.manual !== null ? 'Elegiste ' + (f.manual ? 'avisar' : 'no avisar') + ' a mano.' : c.length ? 'Se tildó solo porque cambiaste ' + c.join(' y ') + '.' : 'Viene destildada: los cambios de texto o categoría no generan notificación.') + '</span></span></label></div>' : '';
    return '<div class="stack" style="gap:10px">' + crumbs(['Mis comisiones', COMISION, 'Avisos', edit ? 'Editar aviso' : 'Nuevo aviso']) +
      '<h1 class="title">' + (edit ? 'Editar aviso' : 'Nuevo aviso') + '</h1></div>' +
      '<div class="card p20 stack" style="gap:10px"><h2 class="section-title">Destinatarios</h2><input class="input" readonly value="Toda la comisión · 25 alumnos" aria-label="Destinatarios">' +
      '<span class="hint">' + (edit ? 'Un aviso ya enviado no cambia de destinatarios: la lista quedó congelada en el momento del envío.' : 'Podés limitarlo a un grupo de alumnos en el paso siguiente.') + '</span>' +
      (edit ? '<button class="btn-link" type="button" style="width:fit-content">Ver los 25 destinatarios</button>' : '') + '</div>' +
      '<div class="card p20 stack"><h2 class="section-title">Mensaje</h2>' +
      '<div class="field"><div class="field-head"><label class="lbl" for="f-title">Título</label><span class="counter muted">' + f.title.length + '/120</span></div><input class="input" id="f-title" maxlength="120" value="' + esc(f.title).replace(/"/g, '&quot;') + '" placeholder="Ej.: Cambio de aula para el parcial"></div>' +
      '<div class="field"><label class="lbl" for="f-body">Mensaje</label><textarea class="textarea" id="f-body" rows="4">' + esc(f.body) + '</textarea></div>' +
      '<div class="form-grid two"><div class="field"><span class="lbl" id="lbl-urg">Urgente</span><div class="rowgap" style="gap:10px;height:32px"><button class="sw" type="button" id="f-urg" role="switch" aria-checked="' + f.urgent + '" aria-labelledby="lbl-urg"></button><span class="hint">' + (f.urgent ? 'Sale con etiqueta roja y por email.' : 'Aviso común.') + '</span></div></div>' +
      '<div class="field"><label class="lbl" for="f-exp">Vence</label><input class="input" id="f-exp" type="date" value="' + f.expires + '"></div></div>' +
      '<div class="h-sep" style="height:1px;background:var(--border)"></div>' + casilla + tiraHtml() + '</div>' +
      '<div class="acciones"><button class="btn btn-outline mr-auto" type="button" data-go="lista">Cancelar</button><button class="btn btn-gradient" type="button" id="f-save"' + (!f.title.trim() || !f.body.trim() ? ' disabled' : '') + '>' + ctaTexto() + '</button></div>';
  }

  /* ---------- 3. Alumno · novedades ---------- */
  var NOV = [
    { id: 11, t: 'Cambio de aula para el parcial del jueves', materia: COMISION, docente: 'Marina Fernández', urg: true, cuando: 'hoy 09:15', body: AVISOS[0].body, leido: false },
    { id: 12, t: 'Material de repaso de la unidad 3', materia: COMISION, docente: 'Marina Fernández', urg: false, cuando: '28 oct', body: AVISOS[1].body, leido: false },
    { id: 13, t: 'Feriado del lunes 20 de octubre', materia: COMISION, docente: 'Marina Fernández', urg: false, cuando: '16 oct', body: AVISOS[3].body, leido: true, leidoEl: '16 oct · 18:40' }
  ];
  function vistaAlumno() {
    var sin = NOV.filter(function (n) { return !n.leido; }).length;
    var head = '<div class="page-head"><div><h1 class="title">Inicio</h1><div class="subtitle">Hola, Valentina.</div></div></div>';
    var cab = '<div class="rowgap" style="justify-content:space-between"><h2 class="section-title">Novedades de tus cursos</h2>' + (S.estado === 'datos' && sin ? '<span class="pill pill-accent">' + sin + ' sin leer</span>' : '') + '</div>';
    var cuerpo;
    if (S.estado === 'cargando') cuerpo = '<div class="stack">' + [1, 2, 3].map(function () { return '<div class="card p20 stack" style="gap:10px"><div class="sk" style="height:14px;width:55%"></div><div class="sk" style="height:12px;width:90%"></div><div class="sk" style="height:12px;width:70%"></div></div>'; }).join('') + '</div>';
    else if (S.estado === 'vacio') cuerpo = '<div class="card">' + estadoVista('vacio', { titulo: 'No tenés novedades', desc: 'Cuando tus docentes publiquen avisos, los vas a ver acá y en la campana.' }) + '</div>';
    else if (S.estado === 'error') cuerpo = '<div class="card">' + estadoVista('error', { que: 'tus novedades' }) + '</div>';
    else cuerpo = '<div class="stack stagger">' + NOV.map(function (n) {
      var ab = S.novAbierto === n.id;
      return '<article class="card p20 nov-card ' + (n.leido ? '' : 'nov-unread') + '" data-nov="' + n.id + '" tabindex="0" role="button" aria-expanded="' + ab + '"><div class="stack" style="gap:8px">' +
        '<div class="nov-top">' + (n.leido ? '' : '<span class="nov-dot" aria-label="Sin leer"></span>') + '<span class="nov-t">' + esc(n.t) + '</span>' + (n.urg ? '<span class="pill pill-danger" style="padding:2px 8px;font-size:10px">Urgente</span>' : '') + '</div>' +
        '<div class="muted">' + n.materia + ' · ' + n.docente + ' · ' + n.cuando + '</div>' +
        (ab ? '<p style="margin:0;font-size:13.5px;line-height:1.65;color:var(--ink-soft)">' + esc(n.body) + '</p>' : '<p style="margin:0;font-size:13px;color:var(--ink-faint);overflow:hidden;text-overflow:ellipsis;white-space:nowrap">' + esc(n.body) + '</p>') +
        (n.leido && ab ? '<span class="nov-read-note">' + ICO.check + ' Lectura registrada · ' + (n.leidoEl || 'hoy') + '</span>' : '') + '</div></article>';
    }).join('') + '</div>';
    return head + '<div class="stack">' + cab + cuerpo + '</div>';
  }

  /* ---------- 4. Preceptor · quién lo leyó ---------- */
  var PAGE = 10;
  function listaFiltrada() {
    var l = ALUMNOS.filter(function (a) { return a.leyo ? S.fEstado.leyo : S.fEstado.no; });
    var k = S.fSort.k, d = S.fSort.dir;
    return l.slice().sort(function (a, b) {
      var x = k === 'n' ? a.n : k === 'leg' ? +a.leg : a.ord, y = k === 'n' ? b.n : k === 'leg' ? +b.leg : b.ord;
      return (x < y ? -1 : x > y ? 1 : 0) * d;
    });
  }
  function thSort(k, label) {
    var on = S.fSort.k === k;
    return '<button class="th-btn" type="button" data-sort="' + k + '" data-on="' + on + '">' + label + (on ? (S.fSort.dir > 0 ? ' ▲' : ' ▼') : '') + '</button>';
  }
  var mq = window.matchMedia("(max-width: 767px)");
  function filtroEstado(movil) {
    var conPop = movil === mq.matches;
    var activo = !(S.fEstado.leyo && S.fEstado.no);
    return '<span class="filt-wrap"><button class="th-btn" type="button" data-filt-open data-on="' + activo + '" aria-haspopup="true" aria-expanded="' + (S.filtroAbierto && conPop) + '">Estado ' + ICO.filter + '</button>' +
      (S.filtroAbierto && conPop ? '<div class="filt-pop" role="group" aria-label="Filtrar por estado"><label class="filt-opt"><input type="checkbox" data-filt="all" ' + (!activo ? 'checked' : '') + '>Seleccionar todo</label><label class="filt-opt"><input type="checkbox" data-filt="leyo" ' + (S.fEstado.leyo ? 'checked' : '') + '>Leyó (18)</label><label class="filt-opt"><input type="checkbox" data-filt="no" ' + (S.fEstado.no ? 'checked' : '') + '>Sin leer (7)</label></div>' : '') + '</span>';
  }
  function vistaLectura() {
    var a = AVISOS[0];
    var head = '<div class="stack" style="gap:10px">' + crumbs(['Oferta académica', COMISION, 'Avisos', 'Lectura']) +
      '<div class="page-head"><div class="rowgap"><h1 class="title">' + esc(a.t) + '</h1><span class="pill pill-danger">Urgente</span></div></div></div>';
    if (S.estado === 'cargando') return head + '<div class="card p20 stack"><div class="sk" style="height:34px;width:140px"></div><div class="sk" style="height:10px"></div></div><div class="card p0">' + skRows(6) + '</div>';
    if (S.estado === 'error') return head + '<div class="card">' + estadoVista('error', { que: 'la lectura del aviso' }) + '</div>';
    if (S.estado === 'vacio') return head + '<div class="card">' + estadoVista('vacio', { titulo: 'Este aviso no tiene destinatarios', desc: 'Los avisos enviados antes de esta función no registran lectura por alumno.' }) + '</div>';
    var sinLeer = ALUMNOS.filter(function (x) { return !x.leyo; }).length;
    var resumen = '<div class="card p20 resumen"><div class="big">18 <small>de 25 lo leyeron</small></div>' + meter(18, 25, true) +
      '<div class="rowgap" style="justify-content:flex-end"><button class="btn btn-gradient" type="button" data-remind>Enviar recordatorio a ' + sinLeer + '</button><span class="proposed" title="Fuera de 28A-8: depende del canal de 28A-10">Propuesto</span></div></div>';
    var l = listaFiltrada(), tp = Math.max(1, Math.ceil(l.length / PAGE));
    if (S.pag > tp) S.pag = tp;
    var pagina = l.slice((S.pag - 1) * PAGE, S.pag * PAGE);
    var filas = pagina.length ? pagina.map(function (x) {
      return '<tr><td class="who">' + x.n + '</td><td class="leg">Leg. ' + x.leg + '</td><td class="est"><span class="pill pill-' + (x.leyo ? 'success' : 'warning') + '">' + (x.leyo ? 'Leyó' : 'Sin leer') + '</span></td><td class="cuando">' + x.cuando + '</td></tr>';
    }).join('') : '<tr><td colspan="4" style="text-align:center;padding:28px">Ningún alumno coincide con el filtro.</td></tr>';
    var pags = ''; for (var i = 1; i <= tp; i++) pags += '<button class="pg" type="button" data-pg="' + i + '"' + (i === S.pag ? ' aria-current="page"' : '') + '>' + i + '</button>';
    var tabla = '<div class="card card-tabla p0"><div class="tbar"><h2 class="section-title">Destinatarios <span class="count muted">· ' + l.length + ' de 25</span></h2></div><div class="mfilter"><span class="muted">Filtrar</span>' + filtroEstado(true) + '</div>' +
      '<div class="tabla-wrap"><table class="tlect"><thead><tr><th>' + thSort('n', 'Alumno') + '</th><th>' + thSort('leg', 'Legajo') + '</th><th>' + filtroEstado(false) + '</th><th>' + thSort('ord', 'Leído el') + '</th></tr></thead><tbody>' + filas + '</tbody></table></div>' +
      '<div class="pager"><span class="muted">' + (l.length ? ((S.pag - 1) * PAGE + 1) + '–' + Math.min(S.pag * PAGE, l.length) + ' de ' + l.length : '0 resultados') + '</span><div class="pager-pages"><button class="pg" type="button" data-pg="' + (S.pag - 1) + '"' + (S.pag === 1 ? ' disabled' : '') + '>Anterior</button>' + pags + '<button class="pg" type="button" data-pg="' + (S.pag + 1) + '"' + (S.pag === tp ? ' disabled' : '') + '>Siguiente</button></div></div></div>';
    return head + resumen + tabla;
  }

  /* ---------- render ---------- */
  var NOTAS = {
    lista: '<code>/docente/mis-comisiones/482?tab=avisos</code> · AV-02 / D-L2-06: el docente ve <b>solo contadores</b> (columna «Leído por», barra + «18 de 25», sin chip duplicado). Los avisos anteriores a la función muestran «Sin registro». Click en una fila para ver el detalle.',
    form: '<code>/docente/mis-comisiones/482/avisos/1/editar</code> · V-15 / D-L2-08 y AV-07: cambiá el título, la urgencia o el vencimiento y la casilla se tilda sola; tocala a mano y se respeta. El botón y la tira cambian con la casilla. Modo «Nuevo aviso» abajo a la izquierda del botón de pantalla.  <button class="chrome-btn" type="button" data-modo="editar">Editar</button> <button class="chrome-btn" type="button" data-modo="nuevo">Nuevo</button>',
    alumno: '<code>/alumno/inicio</code> · Al abrir un aviso queda registrada la lectura (optimista, sin botón extra) y aparece «Lectura registrada». Probá abrir el primero.',
    lectura: '<code>/preceptor/…/avisos/1/lectura</code> · Solo Preceptoría y Dirección. Se llega desde la fila del aviso dentro de la comisión. Tabla paginada (10), filtro Excel en Estado, orden por columna; bajo 768px las filas pasan a tarjeta. El recordatorio está <b>propuesto</b> y fuera de 28A-8.'
  };
  function render() {
    var k = S.pantalla;
    var perfil = k === 'alumno' ? 'alumno' : k === 'lectura' ? 'preceptor' : 'docente';
    pintarNav(perfil);
    $('#bell-count').textContent = perfil === 'alumno' ? String(NOV.filter(function (n) { return !n.leido; }).length) : '2';
    $('#screen').innerHTML = k === 'lista' ? vistaLista() : k === 'form' ? vistaForm() : k === 'alumno' ? vistaAlumno() : vistaLectura();
    $('#chrome-note').innerHTML = NOTAS[k] + (k === 'form' ? '' : '') ;
    var foco = S._foco; S._foco = null;
    if (foco && $(foco)) { var e = $(foco); e.focus(); if (e.setSelectionRange && e.type === 'text') { var n = e.value.length; e.setSelectionRange(n, n); } }
  }
  function ir(destino) {
    if (destino === 'lista') S.pantalla = 'lista';
    else if (destino === 'form-nuevo') { iniciarForm('nuevo'); S.pantalla = 'form'; }
    else if (destino === 'form-editar') { iniciarForm('editar'); S.pantalla = 'form'; }
    syncChrome(); render();
  }
  function syncChrome() {
    document.querySelectorAll('[data-screen-btn]').forEach(function (b) { b.setAttribute('aria-pressed', String(b.getAttribute('data-screen-btn') === S.pantalla)); });
    document.querySelectorAll('[data-state-btn]').forEach(function (b) { b.setAttribute('aria-pressed', String(b.getAttribute('data-state-btn') === S.estado)); });
  }
  function dialogRecordatorio() {
    var n = ALUMNOS.filter(function (x) { return !x.leyo; }).length;
    var o = document.createElement('div'); o.className = 'overlay';
    o.innerHTML = '<div class="card dialog dialog-sm" role="dialog" aria-modal="true" aria-labelledby="dl-t" style="background:var(--dialog-bg);padding:16px;display:flex;flex-direction:column;gap:12px"><div class="dialog-body"><h3 id="dl-t">Enviar recordatorio a ' + n + ' alumnos</h3><p>Reciben una notificación en la campana y un email, porque el aviso es urgente. Los ' + (25 - n) + ' que ya lo leyeron no reciben nada. No se puede deshacer.</p></div><div class="dialog-footer"><button class="btn btn-gradient" type="button" data-ok>Enviar a ' + n + '</button><button class="btn btn-outline" type="button" data-no>Cancelar</button></div></div>';
    $('#dlg-root').appendChild(o);
    function cerrar() { o.remove(); }
    $('[data-no]', o).addEventListener('click', cerrar);
    o.addEventListener('click', function (e) { if (e.target === o) cerrar(); });
    $('[data-ok]', o).addEventListener('click', function () { cerrar(); toast('Recordatorio enviado a ' + n + ' alumnos.'); });
    $('[data-ok]', o).focus();
  }

  document.addEventListener('click', function (e) {
    var t = e.target;
    var go = t.closest('[data-go]'); if (go) { ir(go.getAttribute('data-go')); return; }
    var tg = t.closest('[data-toggle]'); if (tg) { var id = +tg.getAttribute('data-toggle'); S.abierto = S.abierto === id ? null : id; render(); return; }
    var nv = t.closest('[data-nov]');
    if (nv) { var nid = +nv.getAttribute('data-nov'); S.novAbierto = S.novAbierto === nid ? null : nid; var n = NOV.filter(function (x) { return x.id === nid; })[0];
      if (S.novAbierto === nid && !n.leido) { n.leido = true; n.leidoEl = 'hoy · 10:42'; render(); } else render(); return; }
    if (t.closest('[data-retry]')) { S.estado = 'datos'; syncChrome(); render(); return; }
    var so = t.closest('[data-sort]'); if (so) { var k = so.getAttribute('data-sort'); S.fSort = { k: k, dir: S.fSort.k === k ? -S.fSort.dir : 1 }; S.pag = 1; render(); return; }
    var fo = t.closest('[data-filt-open]'); if (fo) { S.filtroAbierto = !S.filtroAbierto; render(); return; }
    var pg = t.closest('[data-pg]'); if (pg && !pg.disabled) { S.pag = +pg.getAttribute('data-pg'); render(); return; }
    if (t.closest('[data-remind]')) { dialogRecordatorio(); return; }
    var md = t.closest('[data-modo]'); if (md) { iniciarForm(md.getAttribute('data-modo')); render(); return; }
    var sw = t.closest('#f-urg'); if (sw) { S.form.urgent = !S.form.urgent; S._foco = '#f-urg'; render(); return; }
    if (t.closest('#f-save')) { var avisa = S.formModo === 'nuevo' || notificar(); toast(S.formModo === 'nuevo' ? 'Aviso publicado. Llegó a 25 alumnos.' : avisa ? 'Cambios guardados. Los 25 alumnos recibieron la notificación.' : 'Cambios guardados. No se notificó a nadie.'); return; }
    if (S.filtroAbierto && !t.closest('.filt-wrap')) { S.filtroAbierto = false; render(); }
  });
  document.addEventListener('change', function (e) {
    var t = e.target;
    if (t.id === 'f-notify') { S.form.manual = t.checked; S._foco = '#f-notify'; render(); }
    else if (t.id === 'f-exp') { S.form.expires = t.value; S._foco = '#f-exp'; render(); }
    else if (t.hasAttribute('data-filt')) {
      var v = t.getAttribute('data-filt');
      if (v === 'all') S.fEstado = { leyo: true, no: true }; else { S.fEstado[v] = t.checked; if (!S.fEstado.leyo && !S.fEstado.no) S.fEstado[v] = true; }
      S.pag = 1; render();
    }
  });
  document.addEventListener('input', function (e) {
    var t = e.target;
    if (t.id === 'f-title') { S.form.title = t.value; S._foco = '#f-title'; render(); }
    else if (t.id === 'f-body') { S.form.body = t.value; var pos = t.selectionStart; S._foco = '#f-body'; render(); var b = $('#f-body'); if (b) b.setSelectionRange(pos, pos); }
  });
  document.addEventListener('keydown', function (e) {
    if (e.key === 'Escape') { if (S.filtroAbierto) { S.filtroAbierto = false; render(); } var d = $('.overlay'); if (d) d.remove(); closeDrawer(); }
    if ((e.key === 'Enter' || e.key === ' ') && e.target.matches && e.target.matches('[data-toggle],[data-nov]')) { e.preventDefault(); e.target.click(); }
  });
  document.querySelectorAll('[data-screen-btn]').forEach(function (b) { b.addEventListener('click', function () {
    S.pantalla = b.getAttribute('data-screen-btn'); S.abierto = null; if (S.pantalla === 'form') iniciarForm('editar'); S.filtroAbierto = false; syncChrome(); render(); }); });
  document.querySelectorAll('[data-state-btn]').forEach(function (b) { b.addEventListener('click', function () { S.estado = b.getAttribute('data-state-btn'); syncChrome(); render(); }); });
  document.querySelectorAll('[data-tema-btn]').forEach(function (b) { b.addEventListener('click', function () {
    var v = b.getAttribute('data-tema-btn');
    if (v === 'sistema') root.removeAttribute('data-theme'); else root.setAttribute('data-theme', v === 'oscuro' ? 'dark' : 'light');
    document.querySelectorAll('[data-tema-btn]').forEach(function (o) { o.setAttribute('aria-pressed', String(o === b)); }); }); });

  var dOv = null, burger = $('#burger');
  function closeDrawer() { if (dOv) { dOv.remove(); dOv = null; burger.setAttribute('aria-expanded', 'false'); } }
  burger.addEventListener('click', function () {
    dOv = document.createElement('div'); dOv.className = 'drawer-overlay';
    var p = document.createElement('div'); p.className = 'drawer'; p.setAttribute('role', 'dialog'); p.setAttribute('aria-modal', 'true'); p.setAttribute('aria-label', 'Menú');
    p.innerHTML = '<button class="drawer-close" type="button" aria-label="Cerrar menú"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><path d="M18 6 6 18M6 6l12 12"/></svg></button><div class="brand"><div class="brand-mark" aria-hidden="true">AB</div><div class="brand-name">Agustina Bermejo</div></div><nav class="nav" data-nav></nav><div class="sidebar-foot"><button class="logout" type="button">Cerrar sesión</button></div>';
    dOv.appendChild(p); document.body.appendChild(dOv); burger.setAttribute('aria-expanded', 'true');
    var k = S.pantalla; pintarNav(k === 'alumno' ? 'alumno' : k === 'lectura' ? 'preceptor' : 'docente');
    $('.drawer-close', p).addEventListener('click', closeDrawer);
    dOv.addEventListener('click', function (e) { if (e.target === dOv) closeDrawer(); });
  });
  mq.addEventListener('change', render);
  window.addEventListener('resize', function () { document.querySelectorAll('[data-nav]').forEach(moverInd); });
  iniciarForm('editar'); syncChrome(); render();
})();
</script>

```
