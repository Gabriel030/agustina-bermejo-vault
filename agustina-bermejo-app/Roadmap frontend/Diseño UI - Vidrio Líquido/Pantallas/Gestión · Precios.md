---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Facturación · Precios
rol: Director, Administrativo
archivo original: GestionPrecios.html
artifact: https://claude.ai/artifact/CoUtsZ8swJsfGPk9gQyoaA
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Gestión · Precios

Backoffice de precios versionados de [[Fase V2-06 - Configuración versionada]] (V2-06b/V2-06c; D-214, D-215, D-221, D-225, D-272…D-281, D-297): el precio deja de ser un tema de la configuración y pasa a ser un agregado propio (`Price` + `PriceVersion`) con su propia pantalla. Mismo sistema y shell que [[Gestión · Configuración y descuentos]]; la decisión del director vive solo en [[Director · Aprobaciones]]. Hecho el 09/10/2026 a partir del brief de ux-advisor del 09/10.

## Qué muestra

- **Navegación**: ítem propio **Precios** en el grupo Facturación del sidebar (Cobranza · Corridas · Precios · Configuración), para director y administrativo. Rutas `/{rol}/precios` → `/{rol}/precios/:priceId` → `/{rol}/precios/:priceId/nueva-version`, con breadcrumb.
- **Lista**: `PageContainer` "Precios" sin CTA en cabecera (los precios nacen con la oferta, D-215). Tres StatCards-filtro (Propuestas pendientes · Aumentos programados · Conceptos sin precio) que escriben el filtro de la columna Estado, visible como chip y limpiable. Tabla densa agrupada por oferta (fila de grupo con tipo Carrera/Curso y alumnos activos): Concepto · Precio de lista · Descuento · **Precio final** · Vigente desde · Estado (un solo `StatusPill` + una línea) · chevron. Filtros Excel en Oferta y concepto (tipo de oferta + concepto), Descuento (con/sin) y Estado; orden en lista, final y vigente desde; solo el Buscador por oferta fuera de la tabla. Sin paginador (12 filas). Estados: con datos, cargando (skeleton), sin precios, sin coincidencias, error. En < 768px, cards por concepto agrupadas por oferta.
- **Estados de un concepto**: Vigente (success) · Aumento programado (accent, "Rige desde el 01/11/2026") · Propuesta pendiente (warning, "La decide el director · vence el …") · Sin precio vigente (danger, "No se factura y la oferta no aparece en el catálogo" o "La propuesta venció el 01/10 sin decisión") · Gratuito (neutral, "La emisión omite este concepto").
- **Detalle** (scroll, sin tabs): hero con precio final y desglose "Precio de lista − Descuento de marketing = Precio final", versión, fecha y quién publicó (banda danger si no hay vigente); franja de estado con una acción contextual (Retirar propuesta / Ver en Aprobaciones / Cancelar antes de regir con motivo); "Qué viene" (línea de tiempo solo con lo abierto o futuro); CTA único "Proponer cambio de precio" / "Publicar cambio de precio" ("Cargar el primer precio" si no hay vigente), visible y deshabilitado con el motivo si hay una propuesta abierta; "Historial completo" (Versión · Lista · Descuento · Final · Vigente desde · Estado · Propuso · Decidió · Motivo en la fila) con Propuesta, Aprobada · programada, Vigente, Reemplazada, Rechazada, Retirada, Vencida y Cancelada antes de regir.
- **Nueva versión** (página, no modal): precio de lista con prefijo de moneda fijo, descuento de marketing (Sin descuento / Porcentaje / Monto fijo), precio final readOnly calculado en vivo, vigencia Desde hoy / Desde una fecha (min = hoy), motivo obligatorio, `ViolationList` inline con código y validación en vivo con debounce. En cuota de curso, bloque opcional "Plazo de vencimiento de la cuota" como propuesta aparte. Botonera: "Enviar propuesta" / "Publicar cambio" + Cancelar; la vista previa de impacto hace de confirmación.
- **PriceImpactPreview**: alumnos alcanzados, ingreso mensual estimado (hoy y diferencia), hasta diciembre (cuotas que todavía no se emitieron), lo que se resigna por el descuento de marketing, aviso siempre visible de desde cuándo aplica. Estados: calculado, cargando (skeleton de alto fijo), error no bloqueante, cero alumnos, concepto gratuito.
- **Aprobaciones (director)**: bandeja con la fila del cambio de precio y página de decisión con vigente vs propuesto resaltado, motivo del administrativo, el mismo PriceImpactPreview, "Si aprobás" y Aprobar / Rechazar con motivo; el 409 muestra la ViolationList y "No se pudo aprobar. La propuesta sigue pendiente…".
- **Flujos con toast**: enviar propuesta (con el aviso de vencimiento), retirar (Dialog de un paso), publicar directo del director, aprobar, rechazar, cancelar antes de regir.
- **Mockbar**: rol, pantalla, escenario de lista, concepto del detalle (propuesta pendiente, aumento programado, programado + propuesta, propuesta vencida, sin precio vigente, gratuito, sin cambios), estado del impacto, descuento de marketing, concepto de curso, carga con errores y aprobación con conflicto.

## Componentes a usar

Existentes (contra `components.md`):

- `PageContainer`, `Sidebar`/`MobileMenu` (grupo Facturación con el ítem Precios), `TopHeader`, `Breadcrumb` + `useBreadcrumb`.
- `GlassCard`, `Table*`, `SortableColumnHeader` + `useOrdenamiento`, patrón `AnioColumnFilter`/`EstadoColumnFilter` para los filtros Excel, `Buscador`, `Paginador` (solo si hay más de ~25 filas), `StablePageHeight`.
- `StatusPill`, `Skeleton`, `EmptyState`, `StatCard` + `Stagger`.
- `Button` (`gradient` / `outline` / `destructive`), `Input`, `Select`, `Textarea`, `ModalMotivo` (rechazar, cancelar antes de regir), `Dialog` (retirar propuesta), toast `sonner`.
- `ConfigurationVersionComparison` (previsto en Configuración y descuentos) para vigente vs propuesto en Aprobaciones.
- `AmountBreakdown` promovido de `components/alumno` a `components/billing` para el desglose del hero.

Componentes nuevos (4):

- **`PriceImpactPreview`**: el mismo bloque en el formulario y en Aprobaciones.
- **`PriceVersionTimeline`**: "Qué viene".
- **`ViolationList`**: compartido (hoy inline en `AniosLectivosSection`).
- **`OfferingGroupHeaderRow`**: fila de grupo por oferta, estilo `AnioGroupHeaderRow`.

No se crean `PriceVersionHistoryTable` ni `MarketingDiscountField`: el historial es un `Table` y el descuento es un `Select` + `Input`.

## Revisión ux-advisor

**Previa:** brief del 09/10 (navegación con ítem propio, decisión solo en Aprobaciones con el mismo impacto, StatCards que escriben el filtro de Estado, timeline + historial completo), aplicado completo.
**Posterior, aplicado:** los KPIs y el filtro de Estado cuentan y filtran por presencia (un concepto con aumento programado y propuesta abierta entra en las dos tarjetas, aunque la fila muestre un solo pill); header renombrado a "Oferta y concepto" porque el filtro Carrera/Curso vive en ese popover; "Cancelar antes de regir" solo en la franja de estado (con programado + propuesta, la franja nombra las dos y el director tiene "Ver en Aprobaciones" y "Cancelar el aumento del 01/11"); copy de "Hasta diciembre" según el año real; precio final $0 por descuento entra en "queda gratuito"; CTA "Cargar el primer precio" sin vigente; la franja de propuesta ajena explica quién la cargó; `aria-label` en el orden de "Vigente desde".
**Pendiente:** el filtro de tipo de oferta en la fila de grupo (como pide el brief) queda dentro del popover "Oferta y concepto", porque una fila de grupo repetida por oferta no es un buen lugar para un control global. Lo decide Gabriel.

## Código fuente

Copia standalone en `html/Gestión · Precios.html`.

```html
<meta charset="utf-8">
<title>Gestión · Precios</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700;800&display=swap">
<style>
/* Layout: sidebar 232px + contenido (PageContainer); < 900px sidebar pasa a drawer y las tablas a cards */
:root {
  --bg1: oklch(88% 0.02 240);
  --bg2: oklch(83% 0.035 255);
  --bg3: oklch(85% 0.035 200);
  --surface: oklch(96% 0.006 240 / 0.7);
  --border: oklch(80% 0.02 240 / 0.65);
  --ink: oklch(22% 0.035 260);
  --ink-soft: oklch(40% 0.03 260);
  --ink-faint: oklch(55% 0.025 260);
  --accent: oklch(46% 0.16 225);
  --accent-2: oklch(48% 0.15 292);
  --accent-soft: oklch(87% 0.05 225);
  --success: oklch(58% 0.13 155);
  --success-bg: oklch(88% 0.06 155);
  --warning: oklch(66% 0.15 78);
  --warning-bg: oklch(89% 0.07 78);
  --danger: oklch(56% 0.17 25);
  --danger-bg: oklch(88% 0.07 25);
  --neutral-bg: oklch(87% 0.014 260);
  --neutral-ink: oklch(40% 0.01 260);
  --dialog-bg: oklch(97% 0.004 245);
  --shimmer-hi: oklch(99% 0.01 240 / 0.9);
  --on-accent: oklch(99% 0 0);
  --font-head: 'Sora', 'Segoe UI', system-ui, sans-serif;
  --font-body: 'Manrope', 'Segoe UI', system-ui, sans-serif;
  --font-mono: 'Manrope', 'Segoe UI', system-ui, sans-serif;
  --font-code: ui-monospace, 'SF Mono', Menlo, Consolas, monospace;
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
    --shimmer-hi: oklch(50% 0.02 260 / 0.9); --dialog-bg: oklch(24% 0.022 260);
    --on-accent: oklch(15% 0.02 260);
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
  --shimmer-hi: oklch(50% 0.02 260 / 0.9); --dialog-bg: oklch(24% 0.022 260);
  --on-accent: oklch(15% 0.02 260);
  color-scheme: dark;
}
* { box-sizing: border-box; }
html, body { min-height: 100%; }
body { margin: 0; font-family: var(--font-body); color: var(--ink); background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)) fixed; background-color: var(--bg1); font-size: 14px; }
button, input, select { font: inherit; color: inherit; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
.mono { font-family: var(--font-mono); font-variant-numeric: tabular-nums; }

.shell { display: flex; gap: 20px; padding-block: 20px; padding-inline: 20px; min-height: 100vh; }
.glass { background: var(--surface); backdrop-filter: blur(22px) saturate(160%); -webkit-backdrop-filter: blur(22px) saturate(160%); border: 1px solid var(--border); border-radius: 22px; box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 12px 32px -12px oklch(30% 0.05 260 / 0.18); }

.sidebar { width: 232px; flex-shrink: 0; display: flex; flex-direction: column; padding: 24px 18px; position: sticky; top: 20px; height: calc(100vh - 40px); }
.brand { display: flex; align-items: center; gap: 10px; padding: 0 8px 24px; }
.logo { width: 34px; height: 34px; border-radius: 11px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); display: grid; place-items: center; color: var(--on-accent); font-family: var(--font-head); font-weight: 700; font-size: 15px; }
.brand b { font-family: var(--font-head); font-weight: 600; font-size: 15px; }
.nav { display: flex; flex-direction: column; gap: 2px; position: relative; }
.navitem { display: flex; align-items: center; gap: 12px; padding: 11px 14px; border-radius: 14px; color: var(--ink-soft); font-weight: 500; font-size: 14px; cursor: pointer; border: 0; background: none; text-align: left; transition: transform .35s cubic-bezier(.22,1,.36,1); }
.navitem:hover { transform: translateX(3px); }
.navitem.active { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); font-weight: 600; }
.navitem svg { width: 18px; height: 18px; flex-shrink: 0; }
.spacer { flex: 1; }

.main { flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 18px; }
.topbar { display: flex; align-items: center; gap: 12px; }
.topbar h1 { font-family: var(--font-head); font-weight: 700; font-size: 24px; letter-spacing: -0.015em; margin: 0; text-wrap: balance; }
.topbar .sub { color: var(--ink-soft); font-size: 13.5px; margin-top: 2px; }
.topbar .grow { flex: 1; min-width: 0; }
.iconbtn { width: 42px; height: 42px; border-radius: 14px; background: var(--surface); border: 1px solid var(--border); display: grid; place-items: center; cursor: pointer; flex-shrink: 0; transition: transform .25s cubic-bezier(.22,1,.36,1); position: relative; }
.iconbtn:hover { transform: scale(1.06); }
.iconbtn svg { width: 17px; height: 17px; }
.burger { display: none; }
.badge { position: absolute; top: -3px; right: -3px; width: 16px; height: 16px; border-radius: 50%; background: var(--danger); color: var(--on-accent); font-size: 9px; font-weight: 700; display: grid; place-items: center; }

.mockbar { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 10px 14px; border-radius: 16px; border: 1px dashed var(--border); color: var(--ink-faint); font-size: 12.5px; }
.mockbar b { color: var(--ink-soft); font-weight: 700; text-transform: uppercase; letter-spacing: .06em; font-size: 11px; }
.chip { border: 1px solid var(--border); background: var(--surface); border-radius: 100px; padding: 5px 12px; cursor: pointer; font-size: 12.5px; font-weight: 600; color: var(--ink-soft); }
.chip[aria-pressed='true'] { background: var(--accent-soft); color: var(--accent); border-color: transparent; }

.pill { display: inline-flex; align-items: center; gap: 6px; font-size: 11.5px; font-weight: 700; padding: 4px 11px; border-radius: 100px; white-space: nowrap; }
.pill.success { background: var(--success-bg); color: var(--success); }
.pill.warning { background: var(--warning-bg); color: var(--warning); }
.pill.danger { background: var(--danger-bg); color: var(--danger); }
.pill.neutral { background: var(--neutral-bg); color: var(--neutral-ink); }
.pill.accent { background: var(--accent-soft); color: var(--accent); }
.pill .dot { width: 6px; height: 6px; border-radius: 50%; background: currentColor; }

.btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; border-radius: 12px; padding: 9px 16px; font-weight: 700; font-size: 13.5px; cursor: pointer; border: 1px solid transparent; white-space: nowrap; transition: transform .2s ease, box-shadow .3s ease, background .2s ease; }
.btn:active { transform: scale(.98); }
.btn.gradient { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); box-shadow: 0 8px 22px -8px var(--accent); }
.btn.gradient:hover { box-shadow: 0 10px 28px -6px var(--accent); }
.btn.outline { background: var(--surface); border-color: var(--border); color: var(--ink); }
.btn.outline:hover { background: var(--accent-soft); }
.btn.ghost { background: none; color: var(--ink-soft); }
.btn.ghost:hover { background: var(--neutral-bg); }
.btn.sm { padding: 6px 12px; font-size: 12.5px; border-radius: 10px; }
.btn[disabled] { opacity: .5; cursor: not-allowed; }
.link { background: none; border: 0; padding: 0; color: var(--accent); font-weight: 600; cursor: pointer; }
.link:hover { text-decoration: underline; }

.select-wrap { position: relative; }
.select { appearance: none; border: 1px solid var(--border); background: var(--surface); border-radius: 12px; padding: 9px 36px 9px 14px; font-size: 13.5px; font-weight: 600; cursor: pointer; max-width: 100%; }
.select-wrap svg { position: absolute; right: 12px; top: 50%; transform: translateY(-50%); width: 14px; height: 14px; pointer-events: none; color: var(--ink-faint); }

.hero { padding: 22px 24px; display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 18px 28px; align-items: center; }
.hero .label { font-size: 11px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.hero .verdict { font-family: var(--font-head); font-weight: 700; font-size: 34px; letter-spacing: -0.02em; margin-top: 6px; display: flex; flex-wrap: wrap; align-items: baseline; gap: 4px 12px; }
.hero .verdict .word { font-size: 18px; font-weight: 600; }
.hero .verdict.owes { color: var(--danger); }
.hero .verdict.favor { color: var(--success); }
.hero .verdict.zero { color: var(--ink); }
.hero .breakdown { display: flex; flex-wrap: wrap; gap: 6px 18px; margin-top: 10px; color: var(--ink-soft); font-size: 13px; }
.hero .breakdown span b { color: var(--ink); font-family: var(--font-mono); font-variant-numeric: tabular-nums; font-weight: 600; }
.hero .breakdown .over b { color: var(--danger); }
.hero .note { margin-top: 10px; font-size: 12.5px; color: var(--ink-faint); max-width: 62ch; }
.enrolls { display: flex; flex-direction: column; gap: 8px; min-width: 240px; }
.enroll { display: flex; justify-content: space-between; align-items: center; gap: 12px; font-size: 13px; padding: 8px 12px; border-radius: 12px; background: var(--neutral-bg); }
.enroll span:first-child { font-weight: 600; min-width: 0; }

.annual { padding: 18px 22px; display: flex; gap: 16px; align-items: center; flex-wrap: wrap; }
.annual .ico { width: 42px; height: 42px; border-radius: 13px; background: var(--accent-soft); color: var(--accent); display: grid; place-items: center; flex-shrink: 0; }
.annual .ico svg { width: 20px; height: 20px; }
.annual .txt { flex: 1; min-width: 220px; }
.annual .txt b { font-weight: 700; font-size: 14.5px; }
.annual .txt p { margin: 3px 0 0; color: var(--ink-soft); font-size: 13px; }
.annual.blocked .ico { background: var(--neutral-bg); color: var(--ink-faint); }
.countdown { font-family: var(--font-mono); font-weight: 700; color: var(--warning); }

.tabs { display: inline-flex; position: relative; padding: 4px; border-radius: 14px; background: var(--neutral-bg); gap: 2px; max-width: 100%; overflow-x: auto; }
.tabs .slider { position: absolute; top: 4px; bottom: 4px; left: 0; border-radius: 10px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); transition: transform .4s cubic-bezier(.22,1,.36,1), width .4s cubic-bezier(.22,1,.36,1); z-index: 0; }
.tabs button { position: relative; z-index: 1; border: 0; background: none; padding: 8px 16px; border-radius: 10px; font-weight: 600; font-size: 13.5px; color: var(--ink-soft); cursor: pointer; white-space: nowrap; transition: color .3s ease; }
.tabs button[aria-selected='true'] { color: var(--on-accent); }
.tabs .count { display: inline-grid; place-items: center; min-width: 20px; height: 18px; padding: 0 6px; margin-left: 6px; border-radius: 100px; font-size: 11px; font-weight: 700; }
.tabs .count.danger { background: var(--danger); color: var(--on-accent); }
.tabs .count.warning { background: var(--warning-bg); color: var(--warning); }
.incl { display: block; margin-top: 4px; font-size: 11.5px; font-weight: 700; color: var(--accent); }
.byorder { display: block; margin-top: 2px; font-size: 11.5px; color: var(--accent); font-weight: 600; }
.outcome { display: flex; flex-direction: column; gap: 8px; }
.outcome .ln { display: grid; grid-template-columns: 8px minmax(0, 1fr); gap: 10px; font-size: 12.5px; line-height: 1.45; align-items: start; }
.outcome .ln i { width: 8px; height: 8px; border-radius: 50%; margin-top: 5px; }
.outcome .ln i.success { background: var(--success); }
.outcome .ln i.warning { background: var(--warning); }
.outcome .ln i.neutral { background: var(--ink-faint); }
.outcome .ln b { font-weight: 700; }
.field small { color: var(--ink-faint); font-size: 12px; }
.tabpanel { animation: tab-in .35s cubic-bezier(.22,1,.36,1); }
@keyframes tab-in { from { opacity: .4; transform: translateY(4px); } to { opacity: 1; transform: none; } }

.tablecard { padding: 0; overflow: hidden; }
.tscroll { overflow-x: auto; }
table { width: 100%; border-collapse: collapse; font-size: 13.5px; }
thead th { position: sticky; top: 0; text-align: left; font-size: 11px; text-transform: uppercase; letter-spacing: .07em; color: var(--ink-faint); font-weight: 700; padding: 12px 14px; border-bottom: 1px solid var(--border); background: var(--surface); white-space: nowrap; }
tbody td { padding: 13px 14px; border-bottom: 1px solid var(--border); vertical-align: middle; }
tbody tr:last-child td { border-bottom: 0; }
tbody tr.row:hover { background: var(--accent-soft); }
.num { text-align: right; white-space: nowrap; }
td.num, th.num { font-variant-numeric: tabular-nums; }
.c-pl { padding-left: 20px !important; }
.c-pr { padding-right: 20px !important; }
.concept b { font-weight: 600; display: block; }
.concept small { color: var(--ink-faint); font-size: 12px; }
.sub-row td:first-child { padding-left: 44px !important; position: relative; }
.sub-row td:first-child::before { content: ''; position: absolute; left: 26px; top: 0; bottom: 50%; width: 10px; border-left: 1.5px solid var(--border); border-bottom: 1.5px solid var(--border); border-bottom-left-radius: 6px; }
tr.in-sel td { background: color-mix(in oklch, var(--accent-soft) 55%, transparent); }
tr.preview td { background: color-mix(in oklch, var(--accent-soft) 35%, transparent); }
.chev { border: 0; background: none; color: var(--ink-faint); padding: 4px; border-radius: 8px; cursor: pointer; display: inline-grid; }
.chev svg { width: 16px; height: 16px; transition: transform .25s ease; }
.chev[aria-expanded='true'] svg { transform: rotate(180deg); }
.actions { display: flex; justify-content: flex-end; align-items: center; gap: 6px; }
.detail td { background: color-mix(in oklch, var(--neutral-bg) 45%, transparent); padding: 4px 20px 16px 44px; }
.lines { max-width: 480px; display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 7px 24px; padding-top: 12px; font-size: 13px; }
.lines .minus { color: var(--success); }
.lines .tot { border-top: 1px solid var(--border); padding-top: 8px; font-weight: 700; }
.lines .meta { grid-column: 1 / -1; color: var(--ink-faint); font-size: 12px; }
.debit { color: var(--ink); }
.credit { color: var(--success); }
.bal-neg { color: var(--danger); }
.bal-pos { color: var(--success); }
.muted { color: var(--ink-faint); }
.help { display: flex; gap: 8px; align-items: center; padding: 12px 20px; border-top: 1px solid var(--border); color: var(--ink-faint); font-size: 12.5px; }
.help svg { width: 15px; height: 15px; flex-shrink: 0; }
.reason { display: block; margin-top: 4px; font-size: 12px; color: var(--danger); max-width: 34ch; }

.paybar { position: sticky; bottom: calc(14px + env(safe-area-inset-bottom, 0px)); z-index: 5; padding: 14px 18px; display: flex; align-items: center; gap: 14px; flex-wrap: wrap; animation: pop-in .35s cubic-bezier(.22,1,.36,1); }
.paybar .sum { flex: 1; min-width: 180px; }
.paybar .sum b { font-family: var(--font-mono); font-variant-numeric: tabular-nums; font-size: 18px; }
.paybar .sum small { display: block; color: var(--ink-faint); font-size: 12px; }
@keyframes pop-in { from { opacity: 0; transform: translateY(8px) scale(.98); } to { opacity: 1; transform: none; } }

.empty { padding: 44px 20px; text-align: center; display: flex; flex-direction: column; align-items: center; gap: 8px; }
.empty .eico { width: 48px; height: 48px; border-radius: 16px; background: var(--success-bg); color: var(--success); display: grid; place-items: center; }
.empty .eico svg { width: 22px; height: 22px; }
.empty b { font-family: var(--font-head); font-size: 16px; }
.empty p { margin: 0; color: var(--ink-faint); font-size: 13px; max-width: 46ch; }
.loadmore { display: flex; justify-content: center; padding: 12px; border-top: 1px solid var(--border); }

.skel { border-radius: 8px; height: 14px; background: linear-gradient(90deg, var(--neutral-bg) 25%, var(--shimmer-hi) 50%, var(--neutral-bg) 75%); background-size: 200% 100%; animation: shimmer 1.4s linear infinite; }
@keyframes shimmer { from { background-position: 200% 0; } to { background-position: -200% 0; } }

.cards { display: none; }

.pay-grid { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1.25fr); gap: 18px; align-items: start; }
.panel { padding: 20px 22px; display: flex; flex-direction: column; gap: 14px; }
.panel h2 { font-family: var(--font-head); font-size: 16px; margin: 0; font-weight: 600; }
.sumlist { display: flex; flex-direction: column; gap: 10px; }
.sumrow { display: flex; justify-content: space-between; gap: 12px; font-size: 13.5px; align-items: flex-start; }
.sumrow small { display: block; color: var(--ink-faint); font-size: 12px; }
.sumtot { border-top: 1px solid var(--border); padding-top: 12px; display: flex; justify-content: space-between; font-weight: 700; font-size: 15px; }
.back { display: inline-flex; align-items: center; gap: 6px; color: var(--ink-faint); font-size: 13.5px; background: none; border: 0; cursor: pointer; padding: 0; align-self: flex-start; }
.back:hover { color: var(--ink); }
.back svg { width: 16px; height: 16px; }
.field { display: flex; flex-direction: column; gap: 6px; }
.field label { font-size: 12.5px; font-weight: 600; color: var(--ink-soft); }
.input { border: 1px solid var(--border); background: var(--surface); border-radius: 12px; padding: 10px 12px; font-size: 14px; width: 100%; outline: none; }
.input:focus { border-color: var(--accent); }
.input[readonly] { cursor: default; }
.fields { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px; }
.fields .full { grid-column: 1 / -1; }
.bank { display: grid; grid-template-columns: auto minmax(0, 1fr) auto; gap: 8px 14px; align-items: center; font-size: 13px; padding: 14px; border-radius: 14px; background: var(--neutral-bg); }
.bank span:nth-child(3n+1) { color: var(--ink-faint); }
.bank .mono { overflow-wrap: anywhere; }
.drop { border: 1.5px dashed var(--border); border-radius: 14px; padding: 18px; text-align: center; color: var(--ink-faint); font-size: 13px; cursor: pointer; }
.drop:hover { border-color: var(--accent); color: var(--accent); }
.notice { border-radius: 12px; padding: 10px 12px; font-size: 12.5px; line-height: 1.45; }
.notice.warning { background: var(--warning-bg); color: var(--ink); }
.notice.warning b { color: var(--warning); }
.notice.success { background: var(--success-bg); color: var(--ink); }
.notice.success b { color: var(--success); }
.notice.neutral { background: var(--neutral-bg); color: var(--ink-soft); }

.toast { position: fixed; right: 20px; bottom: calc(20px + env(safe-area-inset-bottom, 0px)); z-index: 50; background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 14px; padding: 12px 16px; box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); display: flex; gap: 10px; align-items: center; font-weight: 600; font-size: 13.5px; animation: pop-in .3s ease; max-width: calc(100vw - 40px); }
.toast svg { width: 18px; height: 18px; color: var(--success); flex-shrink: 0; }

.drawer-bg { position: fixed; inset: 0; background: oklch(20% 0.03 260 / 0.4); z-index: 40; }
.drawer { position: fixed; top: 0; bottom: 0; left: 0; width: 264px; z-index: 41; border-radius: 0 22px 22px 0; padding: calc(20px + env(safe-area-inset-top, 0px)) 16px 20px; display: flex; flex-direction: column; background: var(--dialog-bg); border: 1px solid var(--border); animation: drawer-in .3s cubic-bezier(.22,1,.36,1); }
@keyframes drawer-in { from { transform: translateX(-100%); } to { transform: none; } }

@media (max-width: 900px) {
  .shell { padding-inline: 16px; padding-block: 16px; }
  .sidebar { display: none; }
  .burger { display: grid; }
  .hero { grid-template-columns: minmax(0, 1fr); }
  .enrolls { min-width: 0; }
  .pay-grid { grid-template-columns: minmax(0, 1fr); }
}
@media (max-width: 640px) {
  .topbar h1 { font-size: 20px; }
  .topbar .sub { display: none; }
  .hero .verdict { font-size: 28px; }
  .tablecard table { display: none; }
  .cards { display: flex; flex-direction: column; }
  .mcard { padding: 14px 16px; border-bottom: 1px solid var(--border); display: flex; flex-direction: column; gap: 8px; }
  .mcard:last-child { border-bottom: 0; }
  .mcard.sub { padding-left: 34px; position: relative; }
  .mcard.sub::before { content: ''; position: absolute; left: 16px; top: 0; height: 26px; width: 10px; border-left: 1.5px solid var(--border); border-bottom: 1.5px solid var(--border); border-bottom-left-radius: 6px; }
  .mcard.in-sel { background: color-mix(in oklch, var(--accent-soft) 55%, transparent); }
  .mcard .top { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; }
  .mcard .bot { display: flex; justify-content: space-between; gap: 10px; align-items: center; flex-wrap: wrap; font-size: 12.5px; color: var(--ink-faint); }
  .mcard .amt { font-family: var(--font-mono); font-variant-numeric: tabular-nums; font-weight: 700; font-size: 15px; white-space: nowrap; }
  .fields { grid-template-columns: minmax(0, 1fr); }
  .paybar .btn.gradient { width: 100%; }
  .paybar #clear-sel { order: 3; width: 100%; }
  .tabs button { padding: 8px 12px; }
  .toast { right: 16px; left: 16px; bottom: calc(150px + env(safe-area-inset-bottom, 0px)); }
}
@media (max-width: 768px) {
  .tablecard.wide table { display: none; }
  .tablecard.wide .cards { display: flex; flex-direction: column; }
  .tablecard.wide .mcard { padding: 14px 16px; border-bottom: 1px solid var(--border); display: flex; flex-direction: column; gap: 8px; }
  .tablecard.wide .mcard .top { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; }
  .tablecard.wide .mcard .bot { display: flex; justify-content: space-between; gap: 10px; align-items: center; flex-wrap: wrap; font-size: 12.5px; color: var(--ink-faint); }
  .tablecard.wide .mcard .amt { font-family: var(--font-mono); font-variant-numeric: tabular-nums; font-weight: 700; font-size: 15px; white-space: nowrap; }
}

.navgroup { margin-top: 10px; padding: 8px 14px 4px; font-size: 10.5px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.navitem .ncount { margin-left: auto; min-width: 20px; height: 18px; padding: 0 6px; border-radius: 100px; font-size: 11px; font-weight: 700; display: inline-grid; place-items: center; background: var(--danger); color: var(--on-accent); }
.navitem.active .ncount { background: var(--on-accent); color: var(--accent); }
.stack { display: flex; flex-direction: column; gap: 14px; }
.row-between { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
.section-title { font-family: var(--font-head); font-size: 16px; font-weight: 600; margin: 0; }
.hint { color: var(--ink-faint); font-size: 12.5px; }
.crumb { display: flex; gap: 6px; align-items: center; color: var(--ink-faint); font-size: 13px; flex-wrap: wrap; }
.crumb button { background: none; border: 0; padding: 0; color: var(--ink-faint); cursor: pointer; font: inherit; }
.crumb button:hover { color: var(--ink); text-decoration: underline; }
.alert { display: flex; gap: 12px; align-items: flex-start; padding: 14px 18px; border-radius: 18px; border: 1px solid var(--border); }
.alert.danger { background: color-mix(in oklch, var(--danger-bg) 75%, transparent); }
.alert.warning { background: color-mix(in oklch, var(--warning-bg) 75%, transparent); }
.alert.neutral { background: var(--surface); }
.alert .aico { width: 34px; height: 34px; border-radius: 11px; display: grid; place-items: center; flex-shrink: 0; background: var(--surface); }
.alert.danger .aico { color: var(--danger); }
.alert.warning .aico { color: var(--warning); }
.alert .aico svg { width: 18px; height: 18px; }
.alert .atxt { flex: 1; min-width: 0; font-size: 13px; line-height: 1.45; }
.alert .atxt b { display: block; font-size: 14px; margin-bottom: 2px; }
.alert .aact { display: flex; gap: 8px; flex-wrap: wrap; align-self: center; }
.stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(150px, 1fr)); gap: 12px; }
.stat { padding: 14px 16px; display: flex; flex-direction: column; gap: 4px; text-align: left; cursor: default; font: inherit; color: inherit; }
button.stat { cursor: pointer; transition: transform .25s cubic-bezier(.22,1,.36,1); }
button.stat:hover { transform: translateY(-2px); }
.stat[aria-pressed='true'] { outline: 2px solid var(--accent); outline-offset: -2px; }
.stat .slabel { font-size: 10.5px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.stat .sval { font-family: var(--font-head); font-size: 24px; font-weight: 700; font-variant-numeric: tabular-nums; }
.stat .sval.success { color: var(--success); }
.stat .sval.warning { color: var(--warning); }
.stat .sval.danger { color: var(--danger); }
.stat small { color: var(--ink-faint); font-size: 12px; }
.search { position: relative; flex: 1; min-width: 200px; }
.search svg { position: absolute; left: 12px; top: 50%; transform: translateY(-50%); width: 15px; height: 15px; color: var(--ink-faint); }
.search .input { padding-left: 34px; }
.thf { display: inline-flex; align-items: center; gap: 4px; background: none; border: 0; padding: 0; font: inherit; color: inherit; letter-spacing: inherit; text-transform: inherit; cursor: pointer; }
.thf svg { width: 12px; height: 12px; }
.thf.on { color: var(--accent); }
.fpop { position: absolute; z-index: 20; margin-top: 8px; min-width: 220px; padding: 10px; background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 14px; box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); text-transform: none; letter-spacing: 0; font-size: 13px; color: var(--ink); font-weight: 500; animation: pop-in .2s ease; }
.fpop label { display: flex; gap: 8px; align-items: center; padding: 6px 4px; cursor: pointer; }
.fpop hr { border: 0; border-top: 1px solid var(--border); margin: 4px 0; }
.th-rel { position: relative; }
.person b { font-weight: 600; display: block; }
.person small { color: var(--ink-faint); font-size: 12px; }
.amt { font-family: var(--font-mono); font-variant-numeric: tabular-nums; font-weight: 600; white-space: nowrap; }
.amt.danger { color: var(--danger); }
.amt.success { color: var(--success); }
.amt.muted { color: var(--ink-faint); font-weight: 500; }
.bal { display: flex; flex-direction: column; align-items: flex-end; gap: 2px; }
.bal small { font-size: 11.5px; color: var(--ink-faint); }
.timeline { list-style: none; margin: 0; padding: 4px 0 0; display: flex; flex-direction: column; }
.timeline li { display: grid; grid-template-columns: 22px minmax(0, 1fr); gap: 12px; position: relative; padding-bottom: 18px; }
.timeline li:last-child { padding-bottom: 0; }
.timeline li::before { content: ''; position: absolute; left: 10px; top: 20px; bottom: 0; width: 1.5px; background: var(--border); }
.timeline li:last-child::before { display: none; }
.timeline .tdot { width: 22px; height: 22px; border-radius: 50%; display: grid; place-items: center; background: var(--neutral-bg); color: var(--neutral-ink); }
.timeline .tdot.success { background: var(--success-bg); color: var(--success); }
.timeline .tdot.warning { background: var(--warning-bg); color: var(--warning); }
.timeline .tdot.danger { background: var(--danger-bg); color: var(--danger); }
.timeline .tdot i { width: 8px; height: 8px; border-radius: 50%; background: currentColor; }
.timeline .tbody { display: flex; flex-direction: column; gap: 3px; font-size: 13px; }
.timeline .tbody .tt { display: flex; gap: 8px; flex-wrap: wrap; align-items: center; }
.timeline .tbody small { color: var(--ink-faint); font-size: 12.5px; }
.receipt { aspect-ratio: 3 / 4; max-width: 100%; border-radius: 16px; border: 1px solid var(--border); background: var(--dialog-bg); padding: 22px; display: flex; flex-direction: column; gap: 10px; font-size: 12.5px; color: var(--ink-soft); }
.receipt .rhead { display: flex; justify-content: space-between; align-items: center; padding-bottom: 12px; border-bottom: 1px dashed var(--border); }
.receipt .rhead b { font-family: var(--font-head); font-size: 15px; color: var(--ink); }
.receipt .rrow { display: flex; justify-content: space-between; gap: 10px; }
.receipt .rrow span:last-child { font-family: var(--font-mono); color: var(--ink); text-align: right; overflow-wrap: anywhere; }
.receipt .rbig { font-family: var(--font-mono); font-size: 26px; font-weight: 700; color: var(--ink); text-align: center; padding: 12px 0; }
.kv { display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 8px 16px; font-size: 13px; }
.kv dt { color: var(--ink-faint); }
.kv dd { margin: 0; font-weight: 600; }
.kv dd.mono { font-weight: 500; }
.violations { margin: 0; padding: 12px 14px 12px 32px; border-radius: 12px; background: color-mix(in oklch, var(--danger-bg) 70%, transparent); color: var(--danger); font-size: 13px; display: flex; flex-direction: column; gap: 4px; }
.violations b { color: var(--ink); }
.violations .vcode { font-family: var(--font-code); font-size: 11px; color: var(--ink-faint); margin-left: 6px; }
.btn.destructive { background: var(--danger); color: var(--on-accent); }
.btn.destructive:hover { filter: brightness(1.05); }
.btn.outline.danger-text { color: var(--danger); }
.btn.outline.success-text { color: var(--success); }
.btn.xs { padding: 4px 10px; font-size: 12px; border-radius: 9px; }
.textarea { border: 1px solid var(--border); background: var(--surface); border-radius: 12px; padding: 10px 12px; font-size: 14px; width: 100%; min-height: 84px; resize: vertical; outline: none; font: inherit; }
.textarea:focus { border-color: var(--accent); }
.dlg-bg { position: fixed; inset: 0; background: oklch(20% 0.03 260 / 0.45); z-index: 60; display: grid; place-items: center; padding: 16px; animation: pop-in .2s ease; }
.dlg { background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 20px; padding: 22px; width: min(460px, 100%); display: flex; flex-direction: column; gap: 14px; box-shadow: 0 24px 60px -20px oklch(20% 0.05 260 / 0.5); }
.dlg h3 { margin: 0; font-family: var(--font-head); font-size: 17px; }
.dlg .dfoot { display: flex; justify-content: flex-end; gap: 8px; flex-wrap: wrap; }
.group-row td { background: color-mix(in oklch, var(--neutral-bg) 55%, transparent); font-weight: 700; font-size: 12.5px; color: var(--ink-soft); padding-top: 9px !important; padding-bottom: 9px !important; }
.diff-up { color: var(--warning); font-weight: 700; }
.diff-eq { color: var(--ink-faint); }
.check { width: 16px; height: 16px; accent-color: var(--accent); }
.topic-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); gap: 14px; }
.topic { padding: 18px 20px; display: flex; flex-direction: column; gap: 12px; }
.topic.interactive { cursor: pointer; transition: transform .3s cubic-bezier(.22,1,.36,1), border-color .3s ease, box-shadow .3s ease; }
.topic.interactive:hover { transform: translateY(-3px); border-color: color-mix(in oklch, var(--accent) 45%, var(--border)); }
.topic .thead { display: flex; justify-content: space-between; align-items: flex-start; gap: 10px; }
.topic .thead b { font-family: var(--font-head); font-size: 15.5px; font-weight: 600; }
.topic .thead small { display: block; color: var(--ink-faint); font-size: 12px; margin-top: 2px; }
.topic .tvals { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 6px 14px; font-size: 13px; }
.topic .tvals span:nth-child(odd) { color: var(--ink-soft); }
.topic .tvals span:nth-child(even) { font-family: var(--font-mono); font-variant-numeric: tabular-nums; font-weight: 600; text-align: right; }
.topic .tnext { border-top: 1px solid var(--border); padding-top: 10px; display: flex; flex-direction: column; gap: 6px; font-size: 12.5px; }
.topic .tnext .ln { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
.cmp { display: grid; grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr) minmax(0, 1fr); gap: 10px 16px; align-items: center; font-size: 13.5px; }
.cmp .ch { font-size: 11px; font-weight: 700; letter-spacing: .07em; text-transform: uppercase; color: var(--ink-faint); }
.cmp .cv { font-family: var(--font-mono); font-variant-numeric: tabular-nums; }
.cmp .changed { background: var(--accent-soft); border-radius: 8px; padding: 2px 8px; justify-self: start; color: var(--ink); font-weight: 600; }
.cmp .input { padding: 8px 10px; }
.cmp .input.bad { border-color: var(--danger); }
.cmpt-wrap { overflow-x: auto; margin: 0 -4px; }
.cmpt { width: 100%; min-width: 520px; border-collapse: separate; border-spacing: 0; font-size: 14px; }
.cmpt th, .cmpt td { padding: 14px 16px; text-align: right; vertical-align: top; border-bottom: 1px solid var(--border); }
.cmpt thead th { border-bottom: 1.5px solid var(--border); background: none; position: static; text-transform: none; letter-spacing: 0; color: var(--ink); padding-top: 4px; }
.cmpt thead .chd { display: block; font-size: 11px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.cmpt thead .prop .chd { color: var(--accent); }
.cmpt thead small { display: block; font-size: 12.5px; font-weight: 600; color: var(--ink-soft); margin-top: 3px; white-space: nowrap; }
.cmpt tbody th { text-align: left; font-weight: 600; color: var(--ink-soft); width: 34%; }
.cmpt tbody th small, .cmpt td small { display: block; font-size: 12px; font-weight: 500; color: var(--ink-faint); margin-top: 3px; }
.cmpt .prop { background: color-mix(in oklch, var(--accent-soft) 45%, transparent); }
.cmpt thead .prop { border-radius: 12px 12px 0 0; }
.cmpt tbody tr:last-child .prop { border-radius: 0 0 12px 12px; }
.cmpt .camt { font-variant-numeric: tabular-nums; font-weight: 600; font-size: 15px; white-space: nowrap; }
.cmpt .camt.muted { color: var(--ink-faint); }
.cmpt tr.total th, .cmpt tr.total td { border-bottom: 0; padding-top: 16px; }
.cmpt tr.total th { color: var(--ink); font-size: 15px; }
.cmpt tr.total .camt { font-family: var(--font-head); font-size: 20px; font-weight: 700; }
.cmpt .cdiff { font-variant-numeric: tabular-nums; font-weight: 700; white-space: nowrap; }
.cmpt .cdiff small { display: inline; font-size: 12px; font-weight: 600; margin: 0; color: inherit; opacity: .8; }
.cmpt .cdiff.up { color: var(--warning); }
.cmpt .cdiff.down { color: var(--success); }
.cmpt .cdiff.neutral { color: var(--ink-soft); font-weight: 600; }
.cmpt .cdiff.eq { color: var(--ink-faint); font-weight: 500; }
.sr { position: absolute; left: -9999px; }
.radio-row { display: flex; gap: 8px; flex-wrap: wrap; }
.radio-row label { display: inline-flex; align-items: center; gap: 8px; padding: 8px 12px; border: 1px solid var(--border); border-radius: 12px; cursor: pointer; background: var(--surface); font-weight: 600; font-size: 13px; }
.radio-row label:has(input:checked) { border-color: var(--accent); background: var(--accent-soft); }
.grid2 { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); gap: 18px; align-items: start; }
.grid-aside { display: grid; grid-template-columns: minmax(0, 1.6fr) minmax(0, 1fr); gap: 18px; align-items: start; }
.legend-line { display: flex; gap: 14px; flex-wrap: wrap; font-size: 12px; color: var(--ink-faint); }
@media (max-width: 900px) {
  .grid2, .grid-aside { grid-template-columns: minmax(0, 1fr); }
  .cmp { grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); }
  .cmp .clabel { grid-column: 1 / -1; font-weight: 700; margin-top: 6px; }
  .cmp .ch.hide-sm { display: none; }
}
@media (max-width: 768px) {
  .alert { flex-wrap: wrap; }
  .alert .aact { width: 100%; }
}
.timeline .tdot.accent { background: var(--accent-soft); color: var(--accent); }
.affix { position: relative; }
.affix > span { position: absolute; left: 12px; top: 50%; transform: translateY(-50%); color: var(--ink-faint); font-weight: 700; pointer-events: none; }
.affix .input { padding-left: 26px; }
.affix.suffix > span { left: auto; right: 12px; }
.affix.suffix .input { padding-left: 12px; padding-right: 34px; }
.fchips { display: flex; gap: 8px; flex-wrap: wrap; align-items: center; font-size: 12.5px; color: var(--ink-faint); }
.fchip { display: inline-flex; gap: 4px; align-items: center; border-radius: 100px; padding: 4px 6px 4px 12px; background: var(--accent-soft); color: var(--accent); font-weight: 600; font-size: 12.5px; border: 0; cursor: pointer; }
.fchip svg { width: 14px; height: 14px; }
.stl { display: block; margin-top: 5px; font-size: 12px; color: var(--ink-faint); white-space: normal; max-width: 32ch; line-height: 1.35; }
.ktag { display: inline-block; margin-left: 8px; padding: 2px 8px; border-radius: 100px; background: var(--surface); border: 1px solid var(--border); font-size: 11px; font-weight: 700; color: var(--ink-faint); }
.mgroup { padding: 10px 16px; background: color-mix(in oklch, var(--neutral-bg) 55%, transparent); font-weight: 700; font-size: 12.5px; color: var(--ink-soft); border-bottom: 1px solid var(--border); }
.final { font-weight: 700; }
tr.row { cursor: pointer; }
.ctabox { display: flex; flex-direction: column; gap: 8px; align-items: flex-end; max-width: 300px; }
.ctabox small { color: var(--ink-faint); font-size: 12px; text-align: right; line-height: 1.4; }
.empty .eico.neutral { background: var(--neutral-bg); color: var(--neutral-ink); }
.empty .eico.danger { background: var(--danger-bg); color: var(--danger); }
.fpop .fsec { font-size: 10.5px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); padding: 6px 4px 2px; }
.fpop .ffoot { display: flex; justify-content: flex-end; padding-top: 6px; }
th .fpop { left: 0; top: 100%; }
th.num .fpop { left: auto; right: 0; }
.thf .sarr { width: 12px; height: 12px; opacity: .45; transition: transform .2s ease; }
.thf.on .sarr { opacity: 1; }
.thf.asc .sarr { transform: rotate(180deg); }
.impact-head { display: flex; justify-content: space-between; align-items: baseline; gap: 10px; flex-wrap: wrap; }
.impact-stats .stat { background: color-mix(in oklch, var(--neutral-bg) 40%, transparent); border-radius: 16px; border: 1px solid var(--border); }
.impact-stats .sval { font-size: 22px; }
.lost { display: flex; gap: 8px; align-items: center; font-size: 13px; color: var(--ink-soft); }
.lost b { font-family: var(--font-mono); font-variant-numeric: tabular-nums; color: var(--ink); }
.optblock { border-top: 1px solid var(--border); padding-top: 14px; display: flex; flex-direction: column; gap: 12px; }
.checkrow { display: flex; gap: 10px; align-items: flex-start; font-weight: 600; font-size: 13.5px; cursor: pointer; }
.checkrow small { display: block; font-weight: 500; color: var(--ink-faint); font-size: 12.5px; margin-top: 2px; }
.stagger > * { animation: pop-in .45s cubic-bezier(.22,1,.36,1) both; }
body.settled .stagger > * { animation: none; }
.fchips-slot { min-height: 30px; display: flex; align-items: center; }
.ptable { table-layout: fixed; }
.stagger > *:nth-child(2) { animation-delay: .05s; }
.stagger > *:nth-child(3) { animation-delay: .1s; }
.stagger > *:nth-child(4) { animation-delay: .15s; }
.qrow td { font-size: 13px; }
@media (max-width: 900px) {
  .ctabox { align-items: stretch; max-width: none; }
  .ctabox small { text-align: left; }
}
@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after { animation-duration: .01ms !important; animation-delay: 0s !important; transition-duration: .01ms !important; }
}
</style>
<div class="shell"><aside class="sidebar glass" id="sidebar"></aside><main class="main" id="main"></main></div><div id="overlay"></div>
<script>
const ICONS = {
  home: '<path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/>',
  users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5s5.7 2 6.5 5.5"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.8c1.8.8 3 2.6 3.5 5.2"/>',
  usercog: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5 1.3 0 2.5.3 3.5 1"/><circle cx="18" cy="17" r="2.5"/><path d="M18 13v1.5M18 19.5V21M14 17h1.5M20.5 17H22"/>',
  receipt: '<path d="M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2z"/><path d="M9 8h6M9 12h6"/>',
  file: '<path d="M14 3H6a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9z"/><path d="M14 3v6h6"/>',
  calcheck: '<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18M8 3v3M16 3v3"/><path d="M9 15l2 2 4-4"/>',
  book: '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V3H6.5A2.5 2.5 0 0 0 4 5.5z"/><path d="M4 19.5A2.5 2.5 0 0 0 6.5 22H20v-5"/>',
  checkc: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16 10"/>',
  clip: '<rect x="5" y="4" width="14" height="17" rx="2"/><path d="M9 4V3h6v1"/><path d="M9 11l2 2 4-4M9 17h6"/>',
  chart: '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
  wallet: '<path d="M3 7a2 2 0 0 1 2-2h13v4"/><rect x="3" y="7" width="18" height="13" rx="2.5"/><path d="M16 13.5h2"/>',
  refresh: '<path d="M20 11a8 8 0 0 0-14.5-4.5L3 9"/><path d="M3 4v5h5"/><path d="M4 13a8 8 0 0 0 14.5 4.5L21 15"/><path d="M21 20v-5h-5"/>',
  sliders: '<path d="M4 6h10M18 6h2M4 12h4M12 12h8M4 18h12M20 18h0"/><circle cx="16" cy="6" r="2"/><circle cx="10" cy="12" r="2"/><circle cx="18" cy="18" r="2"/>',
  out: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/>',
  bell: '<path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
  moon: '<path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/>',
  menu: '<path d="M4 6h16M4 12h16M4 18h16"/>',
  chev: '<path d="M6 9l6 6 6-6"/>',
  back: '<path d="M19 12H5"/><path d="M12 19l-7-7 7-7"/>',
  info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  check: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16 10"/>',
  warn: '<path d="M12 3l9.5 17h-19z"/><path d="M12 10v4M12 17h.01"/>',
  x: '<circle cx="12" cy="12" r="9"/><path d="M9 9l6 6M15 9l-6 6"/>',
  search: '<circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/>',
  filter: '<path d="M3 5h18l-7 8v6l-4 2v-8z"/>',
  cal: '<rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18M8 3v3M16 3v3"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  flask: '<path d="M9 3h6M10 3v6L4.5 18.5A2 2 0 0 0 6.2 21.5h11.6a2 2 0 0 0 1.7-3L14 9V3"/><path d="M7.5 15h9"/>',
  tag: '<path d="M3 12V4a1 1 0 0 1 1-1h8l9 9-9 9z"/><circle cx="7.5" cy="7.5" r="1.5"/>',
  cap: '<path d="M22 10L12 5 2 10l10 5 10-5z"/><path d="M6 12v5c3 2 9 2 12 0v-5"/>',
  history: '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/><path d="M12 7v5l3 2"/>'
};
const svg = (n, extra = '') => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" ${extra}>${ICONS[n]}</svg>`;
const money = (n) => '$' + Math.abs(n).toLocaleString('es-AR', { maximumFractionDigits: 0 });
const pill = (tone, label, dot = true) => `<span class="pill ${tone}">${dot ? '<span class="dot"></span>' : ''}${label}</span>`;
const esc = (s) => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

const NAV = {
  administrativo: [
    { id: 'inicio', label: 'Inicio', icon: 'home' },
    { id: 'alumnos', label: 'Alumnos', icon: 'users' },
    { id: 'personal', label: 'Personal', icon: 'usercog' },
    { id: 'facturacion', label: 'Facturación', icon: 'receipt' },
    { id: 'constancias', label: 'Constancias', icon: 'file' },
    { id: 'asistencia', label: 'Solicitudes de asistencia', icon: 'calcheck' },
    { id: 'banco', label: 'Banco de materias', icon: 'book' }
  ],
  director: [
    { id: 'inicio', label: 'Inicio', icon: 'home' },
    { id: 'alumnos', label: 'Alumnos', icon: 'users' },
    { id: 'personal', label: 'Personal', icon: 'usercog' },
    { id: 'aprobaciones', label: 'Aprobaciones', icon: 'checkc' },
    { id: 'banco', label: 'Banco de materias', icon: 'book' },
    { id: 'esquemas', label: 'Esquemas de evaluación', icon: 'clip' },
    { id: 'facturacion', label: 'Facturación', icon: 'receipt' },
    { id: 'financiero', label: 'Financiero', icon: 'chart' }
  ]
};

function renderSidebar(role, activeId, counts = {}) {
  const items = NAV[role].map(i => `<button class="navitem ${i.id === activeId ? 'active' : ''}" data-nav="${i.id}" ${i.id === activeId ? 'aria-current="page"' : ''}>${svg(i.icon)}<span>${i.label}</span>${counts[i.id] ? `<span class="ncount">${counts[i.id]}</span>` : ''}</button>`).join('');
  return `<div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b></div><nav class="nav" aria-label="Principal">${items}</nav><div class="spacer"></div><button class="navitem">${svg('out')}<span>Cerrar sesión</span></button>`;
}

function renderTopbar(title, sub, role) {
  const dark = document.documentElement.dataset.theme === 'dark' || (!document.documentElement.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);
  return `<div class="topbar">
    <button class="iconbtn burger" id="burger" aria-label="Abrir menú">${svg('menu')}</button>
    <div class="grow"><h1>${title}</h1>${sub ? `<div class="sub">${sub}</div>` : ''}</div>
    <button class="iconbtn" aria-label="Notificaciones">${svg('bell')}<span class="badge">3</span></button>
    <button class="iconbtn" id="theme" aria-label="Cambiar tema">${svg(dark ? 'sun' : 'moon')}</button>
  </div>`;
}

function moveSlider(listId, sliderId) {
  const list = document.getElementById(listId);
  const slider = document.getElementById(sliderId);
  if (!list || !slider) return;
  const active = list.querySelector('[aria-selected="true"]');
  if (!active) return;
  slider.style.width = active.offsetWidth + 'px';
  slider.style.transform = `translateX(${active.offsetLeft}px)`;
}
function moveAllSliders() { document.querySelectorAll('.tabs[id]').forEach(t => moveSlider(t.id, t.id + '-s')); }

function tabs(id, items, current, attr) {
  return `<div class="tabs" id="${id}" role="tablist"><span class="slider" id="${id}-s"></span>${items.map(t => `<button role="tab" aria-selected="${t.id === current}" data-${attr}="${t.id}">${t.label}${t.count ? `<span class="count ${t.tone || 'warning'}">${t.count}</span>` : ''}</button>`).join('')}</div>`;
}

function toast(msg, tone = 'success') {
  document.querySelectorAll('.toast').forEach(t => t.remove());
  const el = document.createElement('div');
  el.className = 'toast';
  el.setAttribute('role', 'status');
  el.innerHTML = (tone === 'error' ? svg('x', 'style="color:var(--danger)"') : svg('check')) + `<span>${msg}</span>`;
  document.body.appendChild(el);
  setTimeout(() => el.remove(), 3600);
}

function toggleTheme() {
  const root = document.documentElement;
  const dark = root.dataset.theme === 'dark' || (!root.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);
  root.dataset.theme = dark ? 'light' : 'dark';
}

function reasonDialog({ title, body, label, placeholder, confirm, tone = 'destructive', required = true }) {
  return `<div class="dlg-bg" id="dlg-bg"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dlg-t">
    <h3 id="dlg-t">${title}</h3>${body ? `<div class="hint" style="font-size:13px;color:var(--ink-soft)">${body}</div>` : ''}
    <div class="field"><label for="dlg-reason">${label}${required ? '' : ' (opcional)'}</label><textarea class="textarea" id="dlg-reason" placeholder="${placeholder}"></textarea><small id="dlg-err" style="color:var(--danger)"></small></div>
    <div class="dfoot"><button class="btn outline" data-dlg="cancel">Cancelar</button><button class="btn ${tone}" data-dlg="ok" data-required="${required}">${confirm}</button></div>
  </div></div>`;
}

NAV.administrativo.splice(3, 1,
  { group: 'Facturación' },
  { id: 'cobranza', label: 'Cobranza', icon: 'wallet' },
  { id: 'corridas', label: 'Corridas', icon: 'refresh' },
  { id: 'precios', label: 'Precios', icon: 'tag' },
  { id: 'configuracion', label: 'Configuración', icon: 'sliders' });
NAV.director.splice(6, 2,
  { id: 'financiero', label: 'Financiero', icon: 'chart' },
  { group: 'Facturación' },
  { id: 'cobranza', label: 'Cobranza', icon: 'wallet' },
  { id: 'corridas', label: 'Corridas', icon: 'refresh' },
  { id: 'precios', label: 'Precios', icon: 'tag' },
  { id: 'configuracion', label: 'Configuración', icon: 'sliders' });
renderSidebar = function (role, activeId, counts) {
  const items = NAV[role].map(i => i.group ? `<div class="navgroup">${i.group}</div>` : `<button class="navitem ${i.id === activeId ? 'active' : ''}" data-nav="${i.id}" ${i.id === activeId ? 'aria-current="page"' : ''}>${svg(i.icon)}<span>${i.label}</span>${counts && counts[i.id] ? `<span class="ncount">${counts[i.id]}</span>` : ''}</button>`).join('');
  return `<div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b></div><nav class="nav" aria-label="Principal">${items}</nav><div class="spacer"></div><button class="navitem">${svg('out')}<span>Cerrar sesión</span></button>`;
};

const TODAY = '09/10/2026';
const TODAY_ISO = '2026-10-09';
const ME = 'Romina Castro';
const MONTHS = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
const d2n = (s) => { const [d, m, y] = s.split('/'); return +(y + m + d); };
const iso2d = (s) => s.split('-').reverse().join('/');
const signed = (n) => (n < 0 ? '−' : '+') + money(n);
const pctFmt = (n) => (n > 0 ? '+' : n < 0 ? '−' : '') + Math.abs(n).toLocaleString('es-AR', { maximumFractionDigits: 1 }) + ' %';
const discAmt = (v) => !v || !v.disc ? 0 : v.disc.t === 'pct' ? Math.round(v.list * v.disc.v / 100) : v.disc.v;
const finalOf = (v) => v ? Math.max(0, v.list - discAmt(v)) : null;
const discLabel = (v) => !v || !v.disc ? '—' : v.disc.t === 'pct' ? `−${v.disc.v} % (${money(discAmt(v))})` : `−${money(v.disc.v)}`;
const discShort = (v) => !v || !v.disc ? 'Sin descuento' : v.disc.t === 'pct' ? `${v.disc.v} %` : 'Monto fijo';
const discLong = (v) => !v.disc ? 'Sin descuento de marketing' : v.disc.t === 'pct' ? `Descuento de marketing ${v.disc.v} %` : 'Descuento de marketing fijo';
function dayBefore(s) { const [d, m, y] = s.split('/').map(Number); const dt = new Date(y, m - 1, d - 1); return String(dt.getDate()).padStart(2, '0') + '/' + String(dt.getMonth() + 1).padStart(2, '0'); }

const OFFERS = [
  { name: 'Enfermería', kind: 'Carrera', students: 40 },
  { name: 'Radiología', kind: 'Carrera', students: 28 },
  { name: 'Acompañante Terapéutico', kind: 'Carrera', students: 22 },
  { name: 'Instrumentación Quirúrgica', kind: 'Carrera', students: 31 },
  { name: 'Primeros Auxilios', kind: 'Curso', students: 18 },
  { name: 'Extraccionista', kind: 'Curso', students: 0 }
];
const offerOf = (p) => OFFERS.find(o => o.name === p.off);

const PRICES = [
  { id: 'enf-cuota', off: 'Enfermería', concept: 'Cuota mensual',
    cur: { list: 120000, disc: { t: 'pct', v: 20 }, from: '01/03/2026', ver: 4, by: 'Romina Castro · 10/02/2026', dec: 'Lic. Andrea Molina · 14/02/2026', pub: 'Lic. Andrea Molina', why: 'Actualización anual 2026 con campaña de inscripción.' },
    pending: { list: 140000, disc: { t: 'pct', v: 20 }, from: '01/11/2026', by: 'Romina Castro', sent: '05/10/2026', why: 'Ajuste por la paritaria docente de octubre (+16 %). Mantenemos el 20 % de campaña hasta fin de año.' },
    past: [
      { v: '—', list: 130000, disc: { t: 'pct', v: 20 }, from: '01/03/2026', st: 'rejected', by: 'Romina Castro · 05/02/2026', dec: 'Lic. Andrea Molina · 09/02/2026', why: 'Un aumento del 30 % frena la reinscripción. Cargá uno menor.' },
      { v: '—', list: 118000, disc: null, from: '01/01/2026', st: 'expired', by: 'Romina Castro · 10/12/2025', dec: '—', why: 'Llegó al 01/01/2026 sin decisión.' },
      { v: '—', list: 112000, disc: null, from: '01/12/2025', st: 'cancelled', by: 'Lic. Andrea Molina · 03/11/2025', dec: 'Lic. Andrea Molina · 25/11/2025', why: 'Se postergó al año lectivo 2026.' },
      { v: '—', list: 108000, disc: null, from: '01/10/2025', st: 'withdrawn', by: 'Romina Castro · 12/09/2025', dec: '—', why: 'Retirada por Romina Castro: el monto estaba mal cargado.' },
      { v: 'v3', list: 100000, disc: { t: 'pct', v: 10 }, from: '01/08/2025', st: 'replaced', by: 'Romina Castro · 15/07/2025', dec: 'Lic. Andrea Molina · 18/07/2025', why: 'Campaña de inscripción de agosto.' },
      { v: 'v2', list: 95000, disc: null, from: '01/03/2025', st: 'replaced', by: 'Lic. Andrea Molina · 20/02/2025', dec: 'Publicada por el director', why: 'Actualización anual 2025.' }
    ] },
  { id: 'enf-mat', off: 'Enfermería', concept: 'Matrícula',
    cur: { list: 320000, disc: null, from: '01/12/2025', ver: 2, by: 'Lic. Andrea Molina · 20/11/2025', dec: 'Publicada por el director', pub: 'Lic. Andrea Molina', why: 'Matrícula 2026.' } },
  { id: 'rad-cuota', off: 'Radiología', concept: 'Cuota mensual',
    cur: { list: 110000, disc: { t: 'fixed', v: 10000 }, from: '01/03/2026', ver: 3, by: 'Romina Castro · 12/02/2026', dec: 'Lic. Andrea Molina · 16/02/2026', pub: 'Lic. Andrea Molina', why: 'Actualización anual 2026.' },
    scheduled: { list: 125000, disc: { t: 'fixed', v: 10000 }, from: '01/11/2026', by: 'Romina Castro · 25/09/2026', dec: 'Lic. Andrea Molina · 02/10/2026', why: 'Aumento del equipamiento de prácticas en el hospital.' } },
  { id: 'rad-mat', off: 'Radiología', concept: 'Matrícula',
    cur: { list: 300000, disc: null, from: '01/12/2025', ver: 2, by: 'Lic. Andrea Molina · 20/11/2025', dec: 'Publicada por el director', pub: 'Lic. Andrea Molina', why: 'Matrícula 2026.' } },
  { id: 'at-cuota', off: 'Acompañante Terapéutico', concept: 'Cuota mensual',
    cur: { list: 90000, disc: { t: 'pct', v: 15 }, from: '01/03/2026', ver: 2, by: 'Romina Castro · 11/02/2026', dec: 'Lic. Andrea Molina · 13/02/2026', pub: 'Lic. Andrea Molina', why: 'Actualización anual 2026.' },
    scheduled: { list: 100000, disc: { t: 'pct', v: 15 }, from: '01/11/2026', by: 'Romina Castro · 24/09/2026', dec: 'Lic. Andrea Molina · 30/09/2026', why: 'Ajuste por paritaria docente.' },
    pending: { list: 105000, disc: { t: 'pct', v: 15 }, from: '01/03/2027', by: 'Romina Castro', sent: '07/10/2026', why: 'Precio del año lectivo 2027, para publicarlo en el catálogo de inscripción.' } },
  { id: 'at-mat', off: 'Acompañante Terapéutico', concept: 'Matrícula', cur: null, expired: { on: '01/10/2026' },
    past: [{ v: '—', list: 280000, disc: null, from: '01/10/2026', st: 'expired', by: 'Romina Castro · 22/09/2026', dec: '—', why: 'Primera versión, cargada al dar de alta la carrera. Llegó al 01/10/2026 sin decisión.' }] },
  { id: 'iq-cuota', off: 'Instrumentación Quirúrgica', concept: 'Cuota mensual', expired: { on: '01/10/2026' },
    cur: { list: 115000, disc: null, from: '01/03/2026', ver: 3, by: 'Romina Castro · 09/02/2026', dec: 'Lic. Andrea Molina · 12/02/2026', pub: 'Lic. Andrea Molina', why: 'Actualización anual 2026.' },
    past: [
      { v: '—', list: 130000, disc: null, from: '01/10/2026', st: 'expired', by: 'Romina Castro · 20/09/2026', dec: '—', why: 'Llegó al 01/10/2026 sin decisión.' },
      { v: 'v2', list: 98000, disc: null, from: '01/03/2025', st: 'replaced', by: 'Lic. Andrea Molina · 18/02/2025', dec: 'Publicada por el director', why: 'Actualización anual 2025.' }
    ] },
  { id: 'iq-mat', off: 'Instrumentación Quirúrgica', concept: 'Matrícula',
    cur: { list: 310000, disc: null, from: '01/12/2025', ver: 2, by: 'Lic. Andrea Molina · 20/11/2025', dec: 'Publicada por el director', pub: 'Lic. Andrea Molina', why: 'Matrícula 2026.' } },
  { id: 'pa-cuota', off: 'Primeros Auxilios', concept: 'Cuota de curso',
    cur: { list: 45000, disc: null, from: '01/08/2026', ver: 1, by: 'Romina Castro · 14/07/2026', dec: 'Lic. Andrea Molina · 16/07/2026', pub: 'Lic. Andrea Molina', why: 'Primera versión, cargada al dar de alta el curso.' }, dueDays: 10 },
  { id: 'pa-mat', off: 'Primeros Auxilios', concept: 'Matrícula',
    cur: { list: 0, disc: null, from: '01/08/2026', ver: 1, by: 'Lic. Andrea Molina · 14/07/2026', dec: 'Publicada por el director', pub: 'Lic. Andrea Molina', why: 'Curso sin matrícula.' } },
  { id: 'ext-cuota', off: 'Extraccionista', concept: 'Cuota de curso', cur: null, dueDays: 10,
    past: [{ v: '—', list: 60000, disc: null, from: '01/10/2026', st: 'rejected', by: 'Romina Castro · 25/09/2026', dec: 'Lic. Andrea Molina · 29/09/2026', why: 'Falta definir la carga horaria del curso antes de fijar el precio.' }] },
  { id: 'ext-mat', off: 'Extraccionista', concept: 'Matrícula',
    cur: { list: 0, disc: null, from: '01/10/2026', ver: 1, by: 'Lic. Andrea Molina · 25/09/2026', dec: 'Publicada por el director', pub: 'Lic. Andrea Molina', why: 'Curso sin matrícula.' } }
];
const priceById = (id) => PRICES.find(p => p.id === id);

const ST = {
  ok: ['success', 'Vigente'], scheduled: ['accent', 'Aumento programado'], pending: ['warning', 'Propuesta pendiente'],
  none: ['danger', 'Sin precio vigente'], free: ['neutral', 'Gratuito']
};
const HST = {
  proposed: ['warning', 'Propuesta'], scheduled: ['accent', 'Aprobada · programada'], current: ['success', 'Vigente'], replaced: ['neutral', 'Reemplazada'],
  rejected: ['danger', 'Rechazada'], withdrawn: ['neutral', 'Retirada'], expired: ['neutral', 'Vencida'], cancelled: ['neutral', 'Cancelada antes de regir']
};
function statusOf(p) {
  if (!p.cur) return 'none';
  if (p.pending) return 'pending';
  if (p.scheduled) return 'scheduled';
  if (finalOf(p.cur) === 0) return 'free';
  return 'ok';
}
function lineOf(p) {
  const s = statusOf(p);
  if (s === 'none') return p.expired ? `La propuesta venció el ${p.expired.on.slice(0, 5)} sin decisión` : 'No se factura y la oferta no aparece en el catálogo';
  if (s === 'pending') return `La decide el director · vence el ${p.pending.from}`;
  if (s === 'scheduled') return `Rige desde el ${p.scheduled.from}`;
  if (s === 'free') return 'La emisión omite este concepto';
  if (p.expired) return state.role === 'director' ? `La propuesta venció el ${p.expired.on.slice(0, 5)} sin decisión` : `Tu propuesta venció el ${p.expired.on.slice(0, 5)} sin decisión`;
  return '';
}
function historyOf(p) {
  const rows = [];
  if (p.pending) rows.push({ v: 'Propuesta', ...p.pending, st: 'proposed', by: `${p.pending.by} · ${p.pending.sent}`, dec: '—' });
  if (p.scheduled) rows.push({ v: 'v' + ((p.cur ? p.cur.ver : 0) + 1), ...p.scheduled, st: 'scheduled' });
  if (p.cur) rows.push({ v: 'v' + p.cur.ver, ...p.cur, st: 'current' });
  return rows.concat(p.extra || [], p.past || []);
}

const state = {
  role: 'administrativo', view: 'list', drawer: false, dialog: null, pop: null,
  listScn: 'data', search: '', sort: { key: null, dir: 'asc' },
  f: { kind: new Set(), concept: new Set(), disc: new Set(), estado: new Set() },
  priceId: 'enf-cuota', impact: 'ok', conflict: false, decideViol: [],
  form: null, formViol: [], focus: null
};

function newForm(p, overrides = {}) {
  const base = p.cur || { list: 0, disc: null };
  const bumped = p.cur ? Math.round(base.list * 1.17 / 5000) * 5000 : (p.past && p.past[0] ? p.past[0].list : 50000);
  return {
    priceId: p.id, list: String(bumped), dt: base.disc ? base.disc.t : 'none', dv: base.disc ? String(base.disc.v) : '',
    eff: 'date', date: '2026-11-01', why: p.id === 'iq-cuota' ? 'Actualización por la paritaria docente de octubre. La propuesta anterior venció sin decisión.' : '',
    dueOn: false, due: String((p.dueDays || 10) + 5), ...overrides
  };
}

function proposedVersion(fm) {
  const list = Math.round(+String(fm.list).replace(/\./g, '') || 0);
  const disc = fm.dt === 'none' ? null : { t: fm.dt, v: Math.round(+String(fm.dv).replace(/\./g, '') || 0) };
  return { list, disc };
}
function effLabel(fm) { return fm.eff === 'today' ? 'hoy' : iso2d(fm.date); }

function impactData(p, prop, eff) {
  const students = state.impact === 'zero' ? 0 : offerOf(p).students;
  const curFinal = p.cur ? finalOf(p.cur) : 0;
  const newFinal = finalOf(prop);
  let start = 11;
  let year = 2026;
  if (eff.mode === 'date') {
    const [y, m, d] = eff.date.split('-').map(Number);
    year = y; start = Math.max(d === 1 ? m : m + 1, 11);
  }
  const months = year > 2026 ? [] : MONTHS.slice(start - 1, 12).map(m => m.slice(0, 3));
  const curMonthly = curFinal * students;
  const newMonthly = newFinal * students;
  return {
    students, curFinal, newFinal, curMonthly, newMonthly, delta: newMonthly - curMonthly,
    deltaPct: curMonthly ? (newMonthly - curMonthly) / curMonthly * 100 : 0,
    months, untilDec: (newMonthly - curMonthly) * months.length,
    lost: discAmt(prop) * students, lostPct: prop.disc ? (prop.disc.t === 'pct' ? prop.disc.v : Math.round(prop.disc.v / prop.list * 1000) / 10) : 0,
    effText: eff.mode === 'today' ? 'Aplica a las cuotas que se emitan desde hoy. Las de este mes ya emitidas no cambian.' : `Aplica a las cuotas que se emitan desde el ${iso2d(eff.date)}. Las cuotas ya emitidas no cambian.`
  };
}

function impactBlock(p, prop, eff, mode) {
  const head = `<div class="impact-head"><h2>Impacto estimado</h2><span class="hint">Con las inscripciones activas al ${TODAY}. Es informativo: no frena el envío.</span></div>`;
  if (mode === 'loading') {
    return `${head}<div class="stats impact-stats" aria-busy="true" aria-label="Calculando el impacto">${[1, 2, 3].map(() => `<div class="stat" style="height:96px;gap:10px"><div class="skel" style="width:55%;height:10px"></div><div class="skel" style="width:70%;height:22px"></div><div class="skel" style="width:85%;height:10px"></div></div>`).join('')}</div><div class="skel" style="height:36px;border-radius:12px"></div>`;
  }
  const d = impactData(p, prop, eff);
  if (mode === 'error') {
    return `${head}<div class="notice neutral" role="status"><b>No pudimos calcular el impacto ahora.</b> Podés enviar el cambio igual; el cálculo es solo informativo.</div><div class="notice neutral">${d.effText}</div>`;
  }
  if (d.newFinal === 0) {
    return `${head}<div class="notice neutral"><b>Este concepto queda gratuito:</b> la emisión lo omite.</div><div class="notice neutral">${d.effText}</div>`;
  }
  if (d.students === 0) {
    return `${head}<div class="notice neutral"><b>Ningún alumno con inscripción activa queda alcanzado hoy.</b> El precio aplica a quienes se inscriban desde la fecha de inicio.</div><div class="notice neutral">${d.effText}</div>`;
  }
  const until = d.months.length ? `<div class="stat"><span class="slabel">Hasta diciembre</span><span class="sval">${signed(d.untilDec)}</span><small>${d.months.length === 1 ? '1 cuota que todavía no se emitió' : d.months.length + ' cuotas que todavía no se emitieron'} (${d.months.join(', ')})</small></div>`
    : `<div class="stat"><span class="slabel">Hasta diciembre</span><span class="sval">$0</span><small>${eff.mode === 'date' && eff.date.startsWith('2027') ? 'Rige desde 2027: no toca cuotas de este año' : 'No quedan cuotas por emitir este año'}</small></div>`;
  return `${head}<div class="stats impact-stats stagger">
      <div class="stat"><span class="slabel">Alumnos alcanzados</span><span class="sval">${d.students}</span><small>con inscripción activa al ${TODAY}</small></div>
      <div class="stat"><span class="slabel">Ingreso mensual estimado</span><span class="sval">${money(d.newMonthly)}</span><small>${d.curMonthly ? `hoy ${money(d.curMonthly)} · ${signed(d.delta)} (${pctFmt(d.deltaPct)})` : 'hoy no se factura: no tiene precio vigente'}</small></div>
      ${until}</div>
    ${prop.disc && d.lost ? `<div class="lost">${svg('tag', 'style="width:15px;height:15px;color:var(--ink-faint)"')}<span>Lo que se resigna por el descuento de marketing: <b>${money(d.lost)}</b> por mes (${d.lostPct.toLocaleString('es-AR')} % de la lista)</span></div>` : ''}
    <div class="notice neutral">${d.effText}</div>`;
}

function violationList(v) {
  return v.length ? `<ul class="violations" role="alert">${v.map(x => `<li>${x.message}<span class="vcode">${x.code}</span></li>`).join('')}</ul>` : '';
}

function emptyState(icon, tone, title, text, action = '') {
  return `<div class="empty"><div class="eico ${tone}">${svg(icon)}</div><b>${title}</b><p>${text}</p>${action}</div>`;
}

const FILTER_OPTS = {
  kind: [['Carrera', 'Carrera'], ['Curso', 'Curso']],
  concept: [['Cuota mensual', 'Cuota mensual'], ['Matrícula', 'Matrícula'], ['Cuota de curso', 'Cuota de curso']],
  disc: [['con', 'Con descuento'], ['sin', 'Sin descuento']],
  estado: Object.keys(ST).map(k => [k, ST[k][1]])
};
const FILTER_NAMES = { kind: 'Tipo de oferta', concept: 'Concepto', disc: 'Descuento', estado: 'Estado' };

function matches(p) {
  const f = state.f;
  if (state.search && !p.off.toLowerCase().includes(state.search.toLowerCase())) return false;
  if (f.kind.size && !f.kind.has(offerOf(p).kind)) return false;
  if (f.concept.size && !f.concept.has(p.concept)) return false;
  if (f.disc.size && !f.disc.has(p.cur && p.cur.disc ? 'con' : 'sin')) return false;
  if (f.estado.size && ![...f.estado].some(k => hasState(p, k))) return false;
  return true;
}
function hasState(p, k) { return statusOf(p) === k || (k === 'scheduled' && !!p.scheduled) || (k === 'pending' && !!p.pending); }
const anyFilter = () => state.search || Object.values(state.f).some(s => s.size);

function sortKey(p, k) {
  if (!p.cur) return -1;
  if (k === 'list') return p.cur.list;
  if (k === 'final') return finalOf(p.cur);
  return d2n(p.cur.from);
}
function groupedRows() {
  const rows = PRICES.filter(matches);
  return OFFERS.map(o => {
    let r = rows.filter(p => p.off === o.name);
    if (state.sort.key) r = r.slice().sort((a, b) => (sortKey(a, state.sort.key) - sortKey(b, state.sort.key)) * (state.sort.dir === 'asc' ? 1 : -1));
    return { o, rows: r };
  }).filter(g => g.rows.length);
}

function filterPop(key) {
  const sections = key === 'concept' ? ['kind', 'concept'] : [key];
  return `<div class="fpop" role="dialog" aria-label="Filtrar ${FILTER_NAMES[key]}">${sections.map(s => `${sections.length > 1 ? `<div class="fsec">${FILTER_NAMES[s]}</div>` : ''}${FILTER_OPTS[s].map(([v, l]) => `<label><input type="checkbox" class="check" data-fk="${s}" value="${v}" ${!state.f[s].size || state.f[s].has(v) ? 'checked' : ''}> ${l}</label>`).join('')}`).join('<hr>')}
    <div class="ffoot"><button class="btn ghost xs" data-fclear="${sections.join(',')}">Limpiar</button></div></div>`;
}
function thFilter(key, label, extraClass = '') {
  const on = key === 'concept' ? state.f.kind.size || state.f.concept.size : state.f[key].size;
  return `<th class="th-rel ${extraClass}"><button class="thf ${on ? 'on' : ''}" data-pop="${key}" aria-expanded="${state.pop === key}">${label}${svg('filter')}</button>${state.pop === key ? filterPop(key) : ''}</th>`;
}
function thSort(key, label) {
  const on = state.sort.key === key;
  return `<th class="num"><button class="thf ${on ? 'on' : ''} ${on && state.sort.dir === 'asc' ? 'asc' : ''}" data-sort="${key}" aria-label="Ordenar por ${label}">${label}${svg('chev', 'class="sarr"')}</button></th>`;
}

function activeChips() {
  if (!anyFilter()) return '';
  const chips = Object.keys(state.f).filter(k => state.f[k].size).map(k => `<button class="fchip" data-fclear="${k}" aria-label="Quitar filtro ${FILTER_NAMES[k]}">${FILTER_NAMES[k]}: ${[...state.f[k]].map(v => FILTER_OPTS[k].find(o => o[0] === v)[1]).join(', ')} ${svg('x')}</button>`);
  if (state.search) chips.unshift(`<button class="fchip" data-fclear="search">Oferta: “${esc(state.search)}” ${svg('x')}</button>`);
  return `<div class="fchips"><span>Filtrando por</span>${chips.join('')}<button class="link" data-fclear="all" style="font-size:12.5px">Quitar filtros</button></div>`;
}

function statCards() {
  const n = (s) => PRICES.filter(p => hasState(p, s)).length;
  const only = (s) => state.f.estado.size === 1 && state.f.estado.has(s);
  const card = (s, label, tone, hint) => `<button class="glass stat" data-stat="${s}" aria-pressed="${only(s)}"><span class="slabel">${label}</span><span class="sval ${tone}">${n(s)}</span><small>${hint}</small></button>`;
  const dir = state.role === 'director';
  return `<div class="stats stagger">
    ${card('pending', 'Propuestas pendientes', n('pending') ? 'warning' : '', dir ? 'Se deciden en Aprobaciones' : 'Esperan la decisión del director')}
    ${card('scheduled', 'Aumentos programados', '', 'Aprobados, todavía no rigen')}
    ${card('none', 'Conceptos sin precio', n('none') ? 'danger' : '', 'No se facturan hasta tener precio')}
  </div>`;
}

function rowCells(p) {
  const s = statusOf(p);
  const c = p.cur;
  const line = lineOf(p);
  return {
    list: c ? money(c.list) : '—', disc: c ? discLabel(c) : '—', final: c ? money(finalOf(c)) : '—', from: c ? c.from : '—',
    st: `${pill(ST[s][0], ST[s][1])}${line ? `<span class="stl">${line}</span>` : ''}`
  };
}

function viewList() {
  const dir = state.role === 'director';
  const head = `${renderTopbar('Precios', 'Precio de lista, descuento y precio final de cada carrera y curso. Cada cambio es una versión nueva con fecha de inicio.')}`;
  const search = `<div class="row-between"><div class="search" style="max-width:360px">${svg('search')}<input class="input" id="search" placeholder="Buscar carrera o curso" value="${esc(state.search)}" aria-label="Buscar oferta"></div><span class="hint">${dir ? 'Publicás cambios directo. Las propuestas del administrativo se deciden en Aprobaciones.' : 'Cada cambio que cargás lo aprueba el director antes de que rija.'}</span></div>`;
  if (state.listScn === 'loading') {
    return `${head}<div class="stats">${[1, 2, 3].map(() => `<div class="glass stat" style="height:92px;gap:10px"><div class="skel" style="width:60%;height:10px"></div><div class="skel" style="width:30%;height:22px"></div><div class="skel" style="width:75%;height:10px"></div></div>`).join('')}</div>${search}
      <div class="glass tablecard" aria-busy="true"><div style="padding:18px 20px;display:flex;flex-direction:column;gap:16px">${[1, 2, 3, 4, 5, 6, 7].map((i) => `<div style="display:grid;grid-template-columns:2fr 1fr 1fr 1fr 1fr 1.6fr;gap:18px"><div class="skel" style="width:${i % 3 ? 70 : 45}%"></div><div class="skel"></div><div class="skel" style="width:60%"></div><div class="skel"></div><div class="skel" style="width:80%"></div><div class="skel" style="width:70%;height:20px;border-radius:100px"></div></div>`).join('')}</div></div>`;
  }
  if (state.listScn === 'error') {
    return `${head}<div class="glass">${emptyState('warn', 'danger', 'No pudimos cargar los precios', 'Probá recargar la página en un momento.', '<button class="btn outline" data-list="data">Reintentar</button>')}</div>`;
  }
  if (state.listScn === 'empty') {
    return `${head}<div class="glass">${emptyState('tag', 'neutral', 'Todavía no hay precios cargados', 'Los precios se crean al dar de alta una carrera o un curso.')}</div>`;
  }
  const groups = groupedRows();
  const table = groups.length ? `<div class="glass tablecard wide"><div class="tscroll"><table class="ptable" style="min-width:920px"><colgroup><col style="width:22%"><col style="width:12%"><col style="width:15%"><col style="width:12%"><col style="width:11%"><col style="width:24%"><col style="width:4%"></colgroup><thead><tr>
      ${thFilter('concept', 'Oferta y concepto', 'c-pl')}${thSort('list', 'Precio de lista')}${thFilter('disc', 'Descuento', 'num')}${thSort('final', 'Precio final')}
      <th><button class="thf ${state.sort.key === 'from' ? 'on' : ''} ${state.sort.key === 'from' && state.sort.dir === 'asc' ? 'asc' : ''}" data-sort="from" aria-label="Ordenar por Vigente desde">Vigente desde${svg('chev', 'class="sarr"')}</button></th>
      ${thFilter('estado', 'Estado')}<th class="c-pr" style="width:40px"><span style="position:absolute;left:-9999px">Abrir</span></th></tr></thead>
      <tbody>${groups.map(g => `<tr class="group-row"><td colspan="7" class="c-pl">${g.o.name}<span class="ktag">${g.o.kind}</span><span class="hint" style="font-weight:500;margin-left:10px">${g.o.students ? g.o.students + ' alumnos con inscripción activa' : 'Sin inscripciones activas'}</span></td></tr>
        ${g.rows.map(p => { const c = rowCells(p); return `<tr class="row" data-price="${p.id}" tabindex="0"><td class="c-pl"><b style="font-weight:600">${p.concept}</b></td><td class="num amt">${c.list}</td><td class="num mono">${c.disc}</td><td class="num amt final">${c.final}</td><td class="mono">${c.from}</td><td>${c.st}</td><td class="c-pr"><span class="chev">${svg('chev', 'style="transform:rotate(-90deg)"')}</span></td></tr>`; }).join('')}`).join('')}</tbody></table></div>
      <div class="cards">${groups.map(g => `<div class="mgroup">${g.o.name} · ${g.o.kind}</div>${g.rows.map(p => { const c = rowCells(p); return `<div class="mcard" data-price="${p.id}" role="button" tabindex="0"><div class="top"><div class="person"><b>${p.concept}</b><small>${p.cur ? `Lista ${c.list} · descuento ${c.disc} · desde ${c.from}` : 'Sin versión vigente'}</small></div><span class="amt">${c.final}</span></div><div>${c.st}</div></div>`; }).join('')}`).join('')}</div>
      <div class="help">${svg('info')}<span>Montos en pesos. Lo ya emitido nunca cambia: cada cuota guarda la versión de precio con la que salió.</span></div></div>`
    : `<div class="glass">${emptyState('search', 'neutral', 'Nada coincide con los filtros', 'Probá con otra carrera o curso, o quitá algún filtro.', '<button class="btn outline" data-fclear="all">Quitar filtros</button>')}</div>`;
  return `${head}${statCards()}${search}<div class="fchips-slot">${activeChips() || '<span class="hint">Filtrá desde el encabezado de cada columna.</span>'}</div>${table}`;
}

function crumb(items) {
  return `<div class="crumb">${items.map((it, i) => i < items.length - 1 ? `<button data-go="${it[1]}">${it[0]}</button><span>›</span>` : `<span>${it[0]}</span>`).join('')}</div>`;
}

function statusStrip(p) {
  const dir = state.role === 'director';
  const s = statusOf(p);
  if (s === 'pending') {
    const own = p.pending.by === ME;
    return `<div class="alert warning"><div class="aico">${svg('clock')}</div><div class="atxt"><b>Propuesta pendiente del director: ${money(finalOf(p.cur))} → ${money(finalOf(p.pending))} desde ${p.pending.from}</b>${dir ? `Enviada por ${p.pending.by} el ${p.pending.sent}.` : `La enviaste el ${p.pending.sent}.`} Si llega al ${p.pending.from} sin decisión, vence sola y hay que volver a cargarla. Mientras esté abierta no se puede cargar otro cambio de este concepto.</div>
      ${p.scheduled ? `<div style="margin-top:6px">Además hay un aumento aprobado a <b style="display:inline;font-size:13px">${money(finalOf(p.scheduled))}</b> que rige desde el ${p.scheduled.from}.</div>` : ''}${!dir && !own ? `<div style="margin-top:6px">La cargó ${p.pending.by}; la decide el director.</div>` : ''}</div>
      <div class="aact">${dir ? '<button class="btn outline" data-go="decide">Ver en Aprobaciones</button>' : own ? '<button class="btn outline" id="withdraw">Retirar propuesta</button>' : ''}${dir && p.scheduled ? `<button class="btn outline danger-text" id="cancel-scheduled">Cancelar el aumento del ${p.scheduled.from.slice(0, 5)}</button>` : ''}</div></div>`;
  }
  if (s === 'scheduled') {
    return `<div class="alert neutral"><div class="aico" style="color:var(--accent)">${svg('cal')}</div><div class="atxt"><b>Aumento aprobado: ${money(finalOf(p.scheduled))} desde ${p.scheduled.from}</b>Las cuotas que se emitan desde esa fecha salen a ${money(finalOf(p.scheduled))}. Las ya emitidas no cambian.${dir ? ` Lo podés cancelar con motivo hasta el ${dayBefore(p.scheduled.from)}.` : ' Solo el director puede cancelarlo antes de que rija.'}</div>
      ${dir ? '<div class="aact"><button class="btn outline danger-text" id="cancel-scheduled">Cancelar antes de regir</button></div>' : ''}</div>`;
  }
  if (s === 'free') {
    return `<div class="alert neutral"><div class="aico">${svg('info')}</div><div class="atxt"><b>Gratuito ($0)</b>La emisión omite este concepto: no se genera ninguna factura por él.</div></div>`;
  }
  if (s === 'ok' && p.expired) {
    return `<div class="alert neutral"><div class="aico">${svg('history')}</div><div class="atxt"><b>${dir ? `La propuesta de ${ME} venció sin decisión el ${p.expired.on.slice(0, 5)}.` : `Tu propuesta venció sin decisión el ${p.expired.on.slice(0, 5)}. Volvé a cargarla.`}</b>Quedó en el historial como Vencida. El precio vigente no cambió.</div></div>`;
  }
  return '';
}

function whatsNext(p) {
  const dir = state.role === 'director';
  const items = [];
  if (p.cur) items.push({ tone: 'success', n: 0, title: `Hoy rige ${money(finalOf(p.cur))}`, meta: `Versión ${p.cur.ver} · vigente desde ${p.cur.from}` });
  else items.push({ tone: 'danger', n: 0, title: 'Hoy no hay precio vigente', meta: 'No se emiten cuotas de este concepto.' });
  if (p.scheduled) items.push({ tone: 'accent', n: d2n(p.scheduled.from), title: `Desde el ${p.scheduled.from}: ${money(finalOf(p.scheduled))}`, meta: `Aprobado por ${p.scheduled.dec}`, pillTxt: ['accent', 'Aprobada · programada'] });
  if (p.pending) items.push({ tone: 'warning', n: d2n(p.pending.from), title: `Desde el ${p.pending.from}: ${money(finalOf(p.pending))}`, meta: `Propuesta de ${p.pending.by} · la decide el director · vence el ${p.pending.from} si no se decide`, pillTxt: ['warning', 'Propuesta'] });
  items.sort((a, b) => a.n - b.n);
  const body = items.length > 1 ? `<ol class="timeline">${items.map(i => `<li><span class="tdot ${i.tone}"><i></i></span><div class="tbody"><div class="tt"><b>${i.title}</b>${i.pillTxt ? pill(i.pillTxt[0], i.pillTxt[1]) : ''}${i.act || ''}</div><small>${i.meta}</small></div></li>`).join('')}</ol>`
    : `<ol class="timeline">${items.map(i => `<li><span class="tdot ${i.tone}"><i></i></span><div class="tbody"><div class="tt"><b>${i.title}</b></div><small>${i.meta}</small></div></li>`).join('')}</ol><div class="hint">No hay cambios programados ni propuestas abiertas.</div>`;
  return `<div class="glass panel"><h2>Qué viene</h2>${body}</div>`;
}

function historyTable(p) {
  const rows = historyOf(p);
  if (!rows.length) return `<div class="glass">${emptyState('history', 'neutral', 'Todavía no hay versiones', 'La primera versión se carga desde el botón de arriba.')}</div>`;
  return `<div class="glass tablecard wide"><div class="tscroll"><table style="min-width:1000px"><thead><tr><th class="c-pl">Versión</th><th class="num">Lista</th><th class="num">Descuento</th><th class="num">Final</th><th>Vigente desde</th><th>Estado</th><th>Propuso</th><th>Decidió</th><th class="c-pr">Motivo</th></tr></thead>
    <tbody>${rows.map(h => `<tr class="qrow"><td class="c-pl mono">${h.v}</td><td class="num amt">${money(h.list)}</td><td class="num mono">${discLabel(h)}</td><td class="num amt final">${money(finalOf(h))}</td><td class="mono">${h.from}</td><td>${pill(HST[h.st][0], HST[h.st][1])}</td><td style="font-size:12.5px">${h.by}</td><td style="font-size:12.5px" class="${h.dec === '—' ? 'hint' : ''}">${h.dec}</td><td class="c-pr" style="font-size:12.5px;max-width:280px;${h.st === 'rejected' || h.st === 'cancelled' ? '' : 'color:var(--ink-soft)'}">${h.why}</td></tr>`).join('')}</tbody></table></div>
    <div class="cards">${rows.map(h => `<div class="mcard"><div class="top"><div class="person"><b>${h.v === 'Propuesta' ? 'Propuesta' : h.v === '—' ? 'Sin número' : 'Versión ' + h.v.slice(1)} · desde ${h.from}</b><small>Lista ${money(h.list)} · ${discLabel(h)}</small></div><span class="amt">${money(finalOf(h))}</span></div><div class="bot">${pill(HST[h.st][0], HST[h.st][1])}<span>${h.by}</span></div><small class="hint">${h.why}</small></div>`).join('')}</div></div>`;
}

function viewDetail() {
  const p = priceById(state.priceId);
  const o = offerOf(p);
  const dir = state.role === 'director';
  const s = statusOf(p);
  const ctaLabel = !p.cur ? (dir ? 'Publicar el primer precio' : 'Cargar el primer precio') : dir ? 'Publicar cambio de precio' : 'Proponer cambio de precio';
  const blocked = !!p.pending;
  const cta = `<div class="ctabox"><button class="btn gradient" ${blocked ? 'disabled aria-describedby="cta-why"' : 'data-go="form"'}>${svg('plus', 'style="width:15px;height:15px"')}${ctaLabel}</button>${blocked ? `<small id="cta-why">Ya hay una propuesta pendiente para este concepto. ${dir ? 'Decidila en Aprobaciones.' : 'Retirala o esperá la decisión del director.'}</small>` : `<small>${dir ? 'Se publica directo, con inicio hoy o en una fecha futura.' : 'La aprueba el director antes de que rija.'}</small>`}</div>`;
  const label = `<span class="label">${p.concept} · ${p.off} · ${o.kind} · pesos (ARS)</span>`;
  const hero = p.cur
    ? `<div class="glass hero"><div style="min-width:0">${label}
        <div class="verdict zero">${money(finalOf(p.cur))}<span class="word" style="color:var(--ink-soft)">precio final${finalOf(p.cur) === 0 ? ' · gratuito' : ''}</span></div>
        <div class="breakdown">${p.cur.disc ? `<span>Precio de lista <b>${money(p.cur.list)}</b></span><span>− ${discLong(p.cur)} <b>${p.cur.disc.t === 'pct' ? '(' + money(discAmt(p.cur)) + ')' : money(discAmt(p.cur))}</b></span><span>= Precio final <b>${money(finalOf(p.cur))}</b></span>` : `<span>Precio de lista <b>${money(p.cur.list)}</b></span><span>Sin descuento de marketing</span>`}</div>
        <div class="note">Vigente desde ${p.cur.from} · versión ${p.cur.ver} · publicada por ${p.cur.pub}</div></div>${cta}</div>`
    : `<div class="glass hero"><div style="min-width:0">${label}
        <div class="verdict owes" style="font-size:28px">Sin precio vigente</div>
        <div class="note" style="color:var(--ink-soft)">Sin precio vigente: no se emiten cuotas de este concepto y la oferta no aparece en el catálogo.${p.expired ? ` La primera versión venció el ${p.expired.on} sin decisión del director.` : ''}</div></div>${cta}</div>`;
  return `${crumb([['Precios', 'list'], [`${p.off} · ${p.concept}`]])}
    ${renderTopbar(`${p.concept} · ${p.off}`, `${o.kind} · ${o.students ? o.students + ' alumnos con inscripción activa' : 'sin inscripciones activas'}`)}
    ${hero}${statusStrip(p)}${whatsNext(p)}
    <div class="stack" style="gap:10px"><h2 class="section-title">Historial completo</h2>${historyTable(p)}</div>`;
}

function validateForm(fm, onSubmit) {
  const p = priceById(fm.priceId);
  const v = [];
  const prop = proposedVersion(fm);
  if (String(fm.list).trim() === '' || isNaN(+String(fm.list).replace(/\./g, '')) || prop.list < 0) v.push({ code: 'PRICE_AMOUNT_REQUIRED', message: 'Cargá el precio de lista. Puede ser $0 si el concepto es gratuito.' });
  if (fm.dt === 'pct' && (prop.disc.v < 1 || prop.disc.v > 100)) v.push({ code: 'MARKETING_DISCOUNT_PERCENTAGE_OUT_OF_RANGE', message: 'El descuento tiene que estar entre 1 % y 100 %.' });
  if (fm.dt === 'fixed' && (prop.disc.v <= 0 || prop.disc.v > prop.list)) v.push({ code: 'MARKETING_DISCOUNT_EXCEEDS_LIST_PRICE', message: `El descuento fijo tiene que ser mayor a $0 y no puede superar el precio de lista (${money(prop.list)}).` });
  if (fm.eff === 'date' && (!fm.date || fm.date < TODAY_ISO)) v.push({ code: 'RETROACTIVE_EFFECTIVE_DATE', message: `La vigencia no puede ser anterior a hoy (${TODAY}).` });
  if (p.cur && prop.list === p.cur.list && discLabel(prop) === discLabel(p.cur)) v.push({ code: 'NO_CHANGES', message: `El precio y el descuento son iguales a los vigentes desde el ${p.cur.from}.` });
  if (fm.dueOn && !(+fm.due >= 1 && +fm.due <= 60)) v.push({ code: 'DUE_DAYS_OUT_OF_RANGE', message: 'El plazo de vencimiento tiene que ser de 1 a 60 días.' });
  if (onSubmit && !fm.why.trim()) v.push({ code: 'CHANGE_REASON_REQUIRED', message: 'Contá el motivo del cambio: lo ven el director y el historial.' });
  return v;
}

function viewForm() {
  const fm = state.form;
  const p = priceById(fm.priceId);
  const o = offerOf(p);
  const dir = state.role === 'director';
  const prop = proposedVersion(fm);
  const isCourse = o.kind === 'Curso' && p.concept === 'Cuota de curso';
  const today = `Desde hoy (${TODAY})`;
  return `${crumb([['Precios', 'list'], [`${p.off} · ${p.concept}`, 'detail'], ['Nueva versión']])}
    ${renderTopbar(dir ? 'Publicar cambio de precio' : 'Proponer cambio de precio', `${p.concept} · ${p.off}`)}
    ${dir ? '' : `<div class="notice neutral">El director decide la propuesta. Si no la aprueba antes de la fecha de inicio, vence y hay que volver a cargarla.</div>`}
    <div class="glass panel">
      <h2>Precio</h2>
      <div class="fields">
        <div class="field"><label for="f-list">Precio de lista</label><div class="affix"><span>$</span><input class="input mono" id="f-list" inputmode="numeric" value="${esc(fm.list)}"></div>
          <small>${p.cur ? `Hoy: ${money(p.cur.list)} ${p.cur.disc ? discLabel(p.cur) : 'sin descuento'} (versión ${p.cur.ver}, desde ${p.cur.from})` : 'Hoy no tiene precio vigente.'}</small></div>
        <div class="field"><label for="f-dt">Descuento de marketing (opcional)</label>
          <div style="display:flex;gap:8px"><div class="select-wrap" style="flex:1"><select class="select" id="f-dt" style="width:100%"><option value="none" ${fm.dt === 'none' ? 'selected' : ''}>Sin descuento</option><option value="pct" ${fm.dt === 'pct' ? 'selected' : ''}>Porcentaje</option><option value="fixed" ${fm.dt === 'fixed' ? 'selected' : ''}>Monto fijo</option></select>${svg('chev')}</div>
          ${fm.dt === 'pct' ? `<div class="affix suffix" style="width:110px"><span>%</span><input class="input mono" id="f-dv" inputmode="numeric" value="${esc(fm.dv)}" aria-label="Porcentaje de descuento"></div>` : fm.dt === 'fixed' ? `<div class="affix" style="width:140px"><span>$</span><input class="input mono" id="f-dv" inputmode="numeric" value="${esc(fm.dv)}" aria-label="Monto del descuento"></div>` : ''}</div>
          <small>Descuento de publicidad, igual para todos. Queda registrado en cada cuota para medir cuánto se resigna. Becas, pago anual y promociones no se cargan acá.</small></div>
        <div class="field"><label for="f-final">Precio final</label><div class="affix"><span>$</span><input class="input mono" id="f-final" readonly tabindex="-1" value="${finalOf(prop).toLocaleString('es-AR')}" style="font-weight:700"></div><small>Se calcula solo: lista menos descuento.</small></div>
        <div class="field"><label>Desde cuándo rige</label><div class="radio-row"><label><input type="radio" name="eff" value="today" ${fm.eff === 'today' ? 'checked' : ''}> ${today}</label><label><input type="radio" name="eff" value="date" ${fm.eff === 'date' ? 'checked' : ''}> Desde una fecha</label></div>
          ${fm.eff === 'date' ? `<input class="input" type="date" id="f-date" min="${TODAY_ISO}" value="${fm.date}" style="max-width:200px" aria-label="Fecha de inicio">` : ''}<small>Nunca una fecha pasada. Lo ya emitido conserva su precio.</small></div>
        <div class="field full"><label for="f-why">Motivo del cambio</label><textarea class="textarea" id="f-why" placeholder="Ej.: ajuste por la paritaria docente de octubre.">${esc(fm.why)}</textarea></div>
      </div>
      ${isCourse ? `<div class="optblock"><label class="checkrow"><input type="checkbox" class="check" id="f-dueon" ${fm.dueOn ? 'checked' : ''}><span>Cambiar también el plazo de vencimiento de la cuota<small>Se envía como una propuesta aparte del precio; el director puede aprobar una y rechazar la otra.</small></span></label>
        ${fm.dueOn ? `<div class="field" style="max-width:220px"><label for="f-due">Plazo de vencimiento</label><div class="affix suffix"><span>días</span><input class="input mono" id="f-due" inputmode="numeric" value="${esc(fm.due)}" style="padding-right:48px"></div><small>Hoy: ${p.dueDays} días desde la emisión.</small></div>` : ''}</div>` : ''}
    </div>
    <div class="glass panel" id="impact-area" aria-live="polite">${impactBlock(p, prop, { mode: fm.eff, date: fm.date }, state.impact === 'zero' ? 'ok' : state.impact)}</div>
    <div id="viol-area">${violationList(state.formViol)}</div>
    <div class="row-between" style="justify-content:flex-end"><button class="btn outline" data-go="detail">Cancelar</button><button class="btn gradient" id="f-send">${dir ? 'Publicar cambio' : 'Enviar propuesta'}</button></div>`;
}

function viewApprovals() {
  const pend = PRICES.filter(p => p.pending);
  const rows = pend.map(p => ({ id: p.id, type: 'Cambio de precio', what: `${p.concept} · ${p.off}: ${money(finalOf(p.cur))} → ${money(finalOf(p.pending))} desde ${p.pending.from}`, by: `${p.pending.by} · ${p.pending.sent}`, due: p.pending.from }))
    .concat([
      { type: 'Cambio de mora', what: 'Recargo mensual 5 % → 6 % desde 01/11/2026', by: 'Romina Castro · 05/10/2026', due: '01/11/2026' },
      { type: 'Egreso', what: 'Suárez, Valentina · Enfermería (título en trámite)', by: 'Secretaría · 02/10/2026', due: '—' }
    ]);
  return `${renderTopbar('Aprobaciones', 'Todo lo que espera tu decisión, en una sola bandeja')}
    <div class="glass tablecard wide"><div class="tscroll"><table style="min-width:760px"><thead><tr><th class="c-pl">Tipo</th><th>Qué pide</th><th>Pidió</th><th>Vence</th><th class="c-pr"></th></tr></thead>
    <tbody>${rows.map(r => `<tr class="row" ${r.id ? `data-decide="${r.id}"` : 'data-other="1"'} tabindex="0"><td class="c-pl"><b style="font-weight:600">${r.type}</b></td><td>${r.what}</td><td style="font-size:12.5px">${r.by}</td><td class="mono">${r.due}</td><td class="c-pr"><button class="btn outline sm" ${r.id ? `data-decide="${r.id}"` : 'data-other="1"'}>Revisar</button></td></tr>`).join('')}</tbody></table></div>
    <div class="cards">${rows.map(r => `<div class="mcard" ${r.id ? `data-decide="${r.id}"` : 'data-other="1"'} role="button" tabindex="0"><div class="top"><div class="person"><b>${r.type}</b><small>${r.what}</small></div></div><div class="bot"><span>${r.by}</span><span>vence ${r.due}</span></div></div>`).join('')}</div></div>`;
}

function viewDecide() {
  const p = priceById(state.priceId);
  if (!p.pending) return viewApprovals();
  const c = p.cur;
  const n = p.pending;
  const diff = (a, b) => { const d = b - a; if (!d) return '<span class="cdiff eq">Sin cambio</span>'; const pc = a ? ` <small>(${pctFmt(d / a * 100)})</small>` : ''; return `<span class="cdiff ${d > 0 ? 'up' : 'down'}">${d > 0 ? '▲' : '▼'} ${money(d)}${pc}</span>`; };
  const discCell = (v) => v.disc ? `<span class="camt">−${money(discAmt(v))}</span><small>${discShort(v)} de la lista</small>` : '<span class="camt muted">$0</span><small>Sin descuento</small>';
  const cmpTable = `<div class="cmpt-wrap"><table class="cmpt"><thead><tr><th scope="col"><span class="sr">Concepto</span></th>
      <th scope="col"><span class="chd">Hoy</span><small>vigente desde ${c.from}</small></th>
      <th scope="col" class="prop"><span class="chd">Propuesto</span><small>desde ${n.from}</small></th>
      <th scope="col"><span class="chd">Diferencia</span><small>por alumno, por mes</small></th></tr></thead>
    <tbody>
      <tr><th scope="row">Precio de lista</th><td><span class="camt">${money(c.list)}</span></td><td class="prop"><span class="camt">${money(n.list)}</span></td><td>${diff(c.list, n.list)}</td></tr>
      <tr><th scope="row">Descuento de marketing</th><td>${discCell(c)}</td><td class="prop">${discCell(n)}</td><td>${diff(discAmt(c), discAmt(n)).replace('▲', '▲ más descuento').replace('▼', '▼ menos descuento').replace(/cdiff (up|down)/, 'cdiff neutral')}</td></tr>
      <tr class="total"><th scope="row">Precio final<small>lo que paga el alumno</small></th><td><span class="camt">${money(finalOf(c))}</span></td><td class="prop"><span class="camt">${money(finalOf(n))}</span></td><td>${diff(finalOf(c), finalOf(n))}</td></tr>
    </tbody></table></div>`;
  return `${crumb([['Aprobaciones', 'approvals'], ['Cambio de precio']])}
    ${renderTopbar(`Cambio de precio · ${p.concept} ${p.off}`, `Propuesta de ${n.by} el ${n.sent} · vence el ${n.from} si no se decide`)}
    <div class="glass panel"><h2>Qué cambia</h2>
        ${cmpTable}
        <dl class="kv"><dt>Motivo</dt><dd style="font-weight:500">${n.why}</dd><dt>Versión vigente</dt><dd style="font-weight:500">v${c.ver} · publicada por ${c.pub}</dd></dl></div>
    <div class="grid-aside"><div class="glass panel" aria-live="polite">${impactBlock(p, n, { mode: 'date', date: n.from.split('/').reverse().join('-') }, state.impact === 'zero' ? 'ok' : state.impact)}</div>
    <div class="glass panel"><h2>Si aprobás</h2>
      <div class="outcome"><div class="ln"><i class="success"></i><span>Las cuotas que se emitan desde el <b>${n.from.slice(0, 5)}</b> salen a <b>${money(finalOf(n))}</b>.</span></div>
        <div class="ln"><i class="neutral"></i><span>Las ya emitidas no cambian.</span></div>
        <div class="ln"><i class="neutral"></i><span>Podés cancelar el cambio hasta el ${dayBefore(n.from)}.</span></div>
        ${p.scheduled ? `<div class="ln"><i class="warning"></i><span>Ya hay un aumento aprobado a ${money(finalOf(p.scheduled))} desde el ${p.scheduled.from}; este lo sigue.</span></div>` : ''}</div>
      ${state.decideViol.length ? `${violationList(state.decideViol)}<div class="notice warning"><b>No se pudo aprobar.</b> La propuesta sigue pendiente: podés rechazarla o pedirle al administrativo que la retire.</div>` : ''}
      <div class="row-between" style="justify-content:flex-end"><button class="btn outline danger-text" id="reject">Rechazar</button><button class="btn gradient" id="approve">Aprobar</button></div></div></div>`;
}

const DETAIL_SCN = [
  ['enf-cuota', 'Propuesta pendiente'], ['rad-cuota', 'Aumento programado'], ['at-cuota', 'Programado + propuesta'],
  ['iq-cuota', 'Propuesta vencida'], ['ext-cuota', 'Sin precio vigente'], ['pa-mat', 'Gratuito'], ['enf-mat', 'Sin cambios']
];
function mockbar() {
  const chip = (attr, val, label, on) => `<button class="chip" data-${attr}="${val}" aria-pressed="${on}">${label}</button>`;
  let ctx = '';
  if (state.view === 'list') ctx = `<b style="margin-left:8px">Lista</b>${[['data', 'Con datos'], ['loading', 'Cargando'], ['empty', 'Sin precios'], ['nomatch', 'Sin coincidencias'], ['error', 'Error']].map(([v, l]) => chip('list', v, l, state.listScn === v || (v === 'nomatch' && state.listScn === 'data' && !groupedRows().length))).join('')}`;
  if (state.view === 'detail') ctx = `<b style="margin-left:8px">Concepto</b>${DETAIL_SCN.map(([id, l]) => chip('scn', id, l, state.priceId === id)).join('')}`;
  if (state.view === 'form' || state.view === 'decide') {
    ctx = `<b style="margin-left:8px">Impacto</b>${[['ok', 'Calculado'], ['loading', 'Cargando'], ['error', 'Error'], ['zero', 'Cero alumnos']].map(([v, l]) => chip('impact', v, l, state.impact === v)).join('')}`;
    if (state.view === 'form') ctx += `<b style="margin-left:8px">Formulario</b>${chip('fscn', 'mkt', 'Con descuento de marketing', state.form.dt !== 'none')}${chip('fscn', 'course', 'Concepto de curso', state.form.priceId === 'pa-cuota')}${chip('fscn', 'bad', 'Cargar con errores', false)}`;
    if (state.view === 'decide') ctx += `<b style="margin-left:8px">Al aprobar</b>${chip('conflict', '0', 'Sale bien', !state.conflict)}${chip('conflict', '1', 'Conflicto (409)', state.conflict)}`;
  }
  const screens = [['list', 'Lista'], ['detail', 'Detalle'], ['form', 'Nueva versión'], ['decide', 'Aprobaciones (director)']];
  return `<div class="mockbar"><b>Mockup · rol</b>${chip('role', 'administrativo', 'Administrativo', state.role === 'administrativo')}${chip('role', 'director', 'Director', state.role === 'director')}
    <b style="margin-left:8px">Pantalla</b>${screens.map(([v, l]) => chip('screen', v, l, state.view === v || (v === 'decide' && state.view === 'approvals'))).join('')}${ctx}</div>`;
}

function dialogHtml(d) {
  if (d.kind === 'confirm') return `<div class="dlg-bg" id="dlg-bg"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dlg-t"><h3 id="dlg-t">${d.title}</h3><div style="font-size:13px;color:var(--ink-soft)">${d.body}</div><div class="dfoot"><button class="btn outline" data-dlg="cancel">Cancelar</button><button class="btn destructive" data-dlg="ok">${d.confirm}</button></div></div></div>`;
  return reasonDialog(d);
}

function render() {
  const sy = window.scrollY;
  const views = { list: viewList, detail: viewDetail, form: viewForm, approvals: viewApprovals, decide: viewDecide };
  const main = views[state.view]();
  const counts = state.role === 'director' ? { aprobaciones: PRICES.filter(p => p.pending).length + 2 } : {};
  const active = state.view === 'approvals' || state.view === 'decide' ? 'aprobaciones' : 'precios';
  document.getElementById('sidebar').innerHTML = renderSidebar(state.role, active, counts);
  document.getElementById('main').innerHTML = mockbar() + main;
  document.getElementById('overlay').innerHTML = (state.drawer ? `<div class="drawer-bg" id="drawer-bg"></div><aside class="drawer">${renderSidebar(state.role, active, counts)}</aside>` : '') + (state.dialog ? dialogHtml(state.dialog) : '');
  if (state.focus) { const el = document.getElementById(state.focus); if (el) { el.focus(); const l = el.value.length; try { el.setSelectionRange(l, l); } catch (e) {} } state.focus = null; }
  if (state.dialog && state.dialog.kind !== 'confirm') { const r = document.getElementById('dlg-reason'); if (r) r.focus(); }
  if (!state.keepScroll) { state.keepScroll = true; } else { window.scrollTo(0, sy); }
  requestAnimationFrame(() => document.body.classList.add('settled'));
}
const go = (v) => { state.view = v; state.drawer = false; state.pop = null; document.body.classList.remove('settled'); window.scrollTo(0, 0); render(); };

function openForm(id, overrides) {
  state.priceId = id; state.form = newForm(priceById(id), overrides); state.formViol = []; go('form');
}

let liveTimer = null;
function liveUpdate() {
  const fm = state.form;
  const p = priceById(fm.priceId);
  const prop = proposedVersion(fm);
  const fin = document.getElementById('f-final');
  if (fin) fin.value = finalOf(prop).toLocaleString('es-AR');
  const area = document.getElementById('impact-area');
  const mode = state.impact === 'zero' ? 'ok' : state.impact;
  if (area && mode === 'ok') area.innerHTML = impactBlock(p, prop, { mode: fm.eff, date: fm.date }, 'loading');
  clearTimeout(liveTimer);
  liveTimer = setTimeout(() => {
    state.formViol = validateForm(fm, false);
    const va = document.getElementById('viol-area');
    if (va) va.innerHTML = violationList(state.formViol);
    const a = document.getElementById('impact-area');
    if (a) a.innerHTML = impactBlock(p, proposedVersion(fm), { mode: fm.eff, date: fm.date }, mode);
  }, 550);
}

function submitForm() {
  const fm = state.form;
  state.formViol = validateForm(fm, true);
  if (state.formViol.length) { document.getElementById('viol-area').innerHTML = violationList(state.formViol); document.getElementById('viol-area').scrollIntoView({ block: 'center', behavior: 'smooth' }); return; }
  const p = priceById(fm.priceId);
  const prop = proposedVersion(fm);
  const from = fm.eff === 'today' ? TODAY : iso2d(fm.date);
  const extra = fm.dueOn ? ' El plazo de vencimiento va como una propuesta aparte.' : '';
  if (state.role === 'director') {
    if (fm.eff === 'today') {
      if (p.cur) (p.past = p.past || []).unshift({ v: 'v' + p.cur.ver, ...p.cur, st: 'replaced' });
      p.cur = { ...prop, from, ver: p.cur ? p.cur.ver + 1 : 1, by: `Lic. Andrea Molina · ${TODAY}`, dec: 'Publicada por el director', pub: 'Lic. Andrea Molina', why: fm.why };
    } else {
      p.scheduled = { ...prop, from, by: `Lic. Andrea Molina · ${TODAY}`, dec: `Lic. Andrea Molina · ${TODAY}`, why: fm.why };
    }
    p.expired = null;
    state.priceId = p.id; go('detail');
    toast(fm.eff === 'today' ? `Precio actualizado. Rige desde hoy.${extra}` : `Precio actualizado. Rige desde el ${from}.${extra}`);
    return;
  }
  p.pending = { ...prop, from, by: ME, sent: TODAY, why: fm.why };
  p.expired = null;
  state.priceId = p.id; go('detail');
  toast(fm.eff === 'today' ? `Propuesta enviada. La decide el director. Si no se aprueba hoy, vence esta noche y hay que volver a cargarla.${extra}` : `Propuesta enviada. La decide el director. Si no se aprueba antes del ${from}, vence y hay que volver a cargarla.${extra}`);
}

document.addEventListener('click', (e) => {
  if (state.pop && !e.target.closest('.fpop') && !e.target.closest('[data-pop]')) { state.pop = null; render(); if (!e.target.closest('button, [data-price]')) return; }
  if (e.target.id === 'drawer-bg') { state.drawer = false; return render(); }
  if (e.target.id === 'dlg-bg') { state.dialog = null; return render(); }
  const t = e.target.closest('button, [data-price], [data-decide], [data-other]');
  if (!t) return;
  const d = t.dataset;
  if (t.id === 'theme') { toggleTheme(); return render(); }
  if (t.id === 'burger') { state.drawer = true; return render(); }
  if (d.role) { state.role = d.role; if ((state.view === 'decide' || state.view === 'approvals') && d.role !== 'director') state.view = 'list'; state.decideViol = []; return render(); }
  if (d.screen) {
    if (d.screen === 'decide') { state.role = 'director'; state.decideViol = []; const p = PRICES.find(x => x.pending); if (p) state.priceId = p.id; return go(p ? 'decide' : 'approvals'); }
    if (d.screen === 'form') { const id = priceById(state.priceId).pending ? 'iq-cuota' : state.priceId; return openForm(id); }
    if (d.screen === 'detail' && !state.priceId) state.priceId = 'enf-cuota';
    return go(d.screen);
  }
  if (d.list) { state.listScn = d.list === 'nomatch' ? 'data' : d.list; if (d.list === 'nomatch') { state.search = 'Kinesiología'; } else if (d.list === 'data') { state.search = ''; Object.values(state.f).forEach(s => s.clear()); } return render(); }
  if (d.scn) { state.priceId = d.scn; return render(); }
  if (d.impact) { state.impact = d.impact; return render(); }
  if (d.conflict) { state.conflict = d.conflict === '1'; state.decideViol = []; return render(); }
  if (d.fscn) {
    if (d.fscn === 'mkt') { state.form.dt = 'pct'; state.form.dv = '20'; state.formViol = []; return render(); }
    if (d.fscn === 'course') return openForm('pa-cuota', { dueOn: true, why: 'Suben los insumos de práctica del curso.' });
    if (d.fscn === 'bad') { Object.assign(state.form, { list: '', dt: 'pct', dv: '120', eff: 'date', date: '2026-10-01' }); state.formViol = validateForm(state.form, false); return render(); }
  }
  if (d.nav) {
    if (d.nav === 'precios') return go('list');
    if (d.nav === 'aprobaciones') return go('approvals');
    toast('Fuera del alcance de este mockup'); return;
  }
  if (d.go) {
    if (d.go === 'form') return openForm(state.priceId);
    if (d.go === 'decide') return go('decide');
    return go(d.go);
  }
  if (d.pop) { state.pop = state.pop === d.pop ? null : d.pop; return render(); }
  if (d.sort) { state.sort = state.sort.key === d.sort ? { key: d.sort, dir: state.sort.dir === 'asc' ? 'desc' : 'asc' } : { key: d.sort, dir: 'desc' }; return render(); }
  if (d.stat) { const only = state.f.estado.size === 1 && state.f.estado.has(d.stat); state.f.estado = only ? new Set() : new Set([d.stat]); return render(); }
  if (d.fclear) {
    if (d.fclear === 'all') { state.search = ''; Object.values(state.f).forEach(s => s.clear()); }
    else if (d.fclear === 'search') state.search = '';
    else d.fclear.split(',').forEach(k => state.f[k].clear());
    state.pop = null; return render();
  }
  if (d.price) { state.priceId = d.price; return go('detail'); }
  if (d.decide) { state.priceId = d.decide; state.decideViol = []; return go('decide'); }
  if (d.other) { toast('Mismo patrón de decisión; fuera del alcance de este mockup'); return; }
  if (t.id === 'f-send') return submitForm();
  if (t.id === 'withdraw') { state.dialog = { kind: 'confirm', title: '¿Retirás la propuesta?', body: 'El concepto queda libre para cargar otra.', confirm: 'Retirar propuesta', action: 'withdraw' }; return render(); }
  if (t.id === 'cancel-scheduled') { state.dialog = { title: 'Cancelar antes de regir', body: 'El precio vigente sigue igual. El cambio queda en el historial como "Cancelada antes de regir" con tu motivo.', label: 'Motivo', placeholder: 'Ej.: lo revisamos con el presupuesto 2027.', confirm: 'Cancelar el cambio', action: 'cancel' }; return render(); }
  if (t.id === 'reject') { state.dialog = { title: 'Rechazar cambio de precio', label: 'Motivo (lo ve el administrativo)', placeholder: 'Ej.: preferimos esperar a la reinscripción de marzo.', confirm: 'Rechazar', action: 'reject' }; return render(); }
  if (t.id === 'approve') {
    const p = priceById(state.priceId);
    if (state.conflict) { state.decideViol = [{ code: 'PRICE_VERSION_EFFECTIVE_DATE_TAKEN', message: `Mientras la revisabas, se publicó otra versión de este concepto con inicio el ${p.pending.from}. No puede haber dos versiones que empiecen el mismo día.` }]; return render(); }
    p.scheduled = { ...p.pending, by: `${p.pending.by} · ${p.pending.sent}`, dec: `Lic. Andrea Molina · ${TODAY}` };
    p.pending = null; go('approvals'); toast(`Aprobado. Rige desde el ${p.scheduled.from}. Avisamos a ${p.scheduled.by.split(' · ')[0]}.`); return;
  }
  if (d.dlg === 'cancel') { state.dialog = null; return render(); }
  if (d.dlg === 'ok') {
    const dlg = state.dialog;
    let reason = '';
    if (dlg.kind !== 'confirm') { reason = document.getElementById('dlg-reason').value.trim(); if (!reason) { document.getElementById('dlg-err').textContent = 'El motivo es obligatorio.'; return; } }
    const p = priceById(state.priceId);
    state.dialog = null;
    if (dlg.action === 'withdraw') { (p.extra = p.extra || []).unshift({ v: '—', ...p.pending, st: 'withdrawn', by: `${ME} · ${p.pending.sent}`, dec: '—', why: `Retirada por ${ME} el ${TODAY}.` }); p.pending = null; render(); toast('Propuesta retirada. Ya podés cargar otra.'); return; }
    if (dlg.action === 'cancel') { (p.extra = p.extra || []).unshift({ v: '—', ...p.scheduled, st: 'cancelled', dec: `Lic. Andrea Molina · ${TODAY}`, why: reason }); p.scheduled = null; render(); toast('Cambio cancelado antes de regir. El precio vigente sigue igual.'); return; }
    if (dlg.action === 'reject') { (p.extra = p.extra || []).unshift({ v: '—', ...p.pending, st: 'rejected', by: `${p.pending.by} · ${p.pending.sent}`, dec: `Lic. Andrea Molina · ${TODAY}`, why: reason }); const who = p.pending.by; p.pending = null; go('approvals'); toast(`Propuesta rechazada. Avisamos a ${who}.`); return; }
  }
});

document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') { if (state.dialog) { state.dialog = null; render(); } else if (state.pop) { state.pop = null; render(); } else if (state.drawer) { state.drawer = false; render(); } }
  if (e.key === 'Enter' && e.target.matches('[data-price], [data-decide], [data-other]') && e.target.tagName !== 'BUTTON') e.target.click();
});

let searchTimer = null;
document.addEventListener('input', (e) => {
  const id = e.target.id;
  if (id === 'search') { clearTimeout(searchTimer); const v = e.target.value; searchTimer = setTimeout(() => { state.search = v; state.focus = 'search'; render(); }, 200); return; }
  if (!state.form) return;
  const map = { 'f-list': 'list', 'f-dv': 'dv', 'f-why': 'why', 'f-due': 'due', 'f-date': 'date' };
  if (map[id]) { state.form[map[id]] = e.target.value; if (id !== 'f-why') liveUpdate(); }
});
document.addEventListener('change', (e) => {
  const t = e.target;
  if (t.dataset.fk) {
    const k = t.dataset.fk; const all = FILTER_OPTS[k].map(o => o[0]);
    const set = state.f[k].size ? state.f[k] : new Set(all);
    if (t.checked) set.add(t.value); else set.delete(t.value);
    state.f[k] = set.size === all.length ? new Set() : set;
    return render();
  }
  if (!state.form) return;
  if (t.id === 'f-dt') { state.form.dt = t.value; state.form.dv = t.value === 'pct' ? '20' : t.value === 'fixed' ? '10000' : ''; state.formViol = validateForm(state.form, false); return render(); }
  if (t.name === 'eff') { state.form.eff = t.value; state.formViol = validateForm(state.form, false); return render(); }
  if (t.id === 'f-dueon') { state.form.dueOn = t.checked; return render(); }
});
render();
</script>
```
