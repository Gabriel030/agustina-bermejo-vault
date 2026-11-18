---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Facturación · Estado de cuenta / Cargar comprobante
rol: Administrativo
archivo original: AdministrativoCargaComprobantePorElAlumno.html
artifact: https://claude.ai/artifact/L5YhG6rVnBTpB5hqrZoVf6
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (28-oct-2026, con las 5 decisiones recomendadas)
---

# Administrativo · Carga de comprobante por el alumno

Resuelve D-270 (V2-04): administrativo y director cargan el comprobante de transferencia en nombre del alumno con `POST /students/{id}/bank-transfer-receipts` (mismas reglas que el alumno, Idempotency-Key, 201 con comprobante, pago `PENDING` y cuotas protegidas). El comprobante queda **pendiente** en la bandeja (no se aprueba solo) y quien lo cargó puede aprobarlo, auditado. Preceptor y docente reciben 403: el botón no se muestra.

## Dónde vive y por qué

Botón `outline` "Cargar comprobante" en la tarjeta del alumno de **Estado de cuenta** (`AdministrativoFacturacion.jsx`), junto a "Cobrar en efectivo" (único `gradient`). Ahí el alumno ya está elegido y la deuda está a la vista; en la pestaña Comprobantes habría que volver a buscar al alumno. Al abrirlo es una **página** (no `Dialog`) con breadcrumb, encabezado del alumno con pill "Carga por secretaría" y stepper de 2 pasos: Datos del comprobante, Revisar y confirmar (evita cargarlo al alumno equivocado). Sin cuotas pendientes el botón va deshabilitado con tooltip.

## Qué muestra

- Estado de cuenta con el botón nuevo; alumno al día (deshabilitado); rol preceptor (sin botón).
- Formulario idéntico al del alumno (lista de cuotas en orden, dropzone, operación, monto, origen, titular, banco opcional, "Qué va a pasar"), errores por campo y duplicado 409 inline.
- Revisar y confirmar, con estado "sin confirmar" (5xx/timeout) y reintento con la misma Idempotency-Key.
- Resultado por cuota (protegida / sigue vencida) con dos salidas, sin redirección automática.
- Bandeja de Comprobantes con columna "Origen" (Subido por el alumno / Carga interna · quién) y vacío con acción.
- Panel de mockup arriba para alternar pantallas, rol y estados (no es parte de la pantalla).

## Componentes a usar

`PageContainer`, `Breadcrumb`, `GlassCard`, `Stepper`, `Tabs` segmented, `StatusPill` (accent para "Carga por secretaría"), `Button` (`gradient` único por vista, `outline`, `ghost`), `Input`, `Tooltip`/InfoTip, `EmptyState` (con `action`), `Skeleton`, `toast`, tablas con card por fila en móvil, `Sidebar`/`MobileMenu` del administrativo.
- Reutiliza **`BankTransferReceiptForm`** e **`InvoiceCoverageList`** (componentes nuevos ya definidos en el mockup del alumno); solo agrega prop `onBehalfOf` (encabezado + paso de revisión).
- **Campo a crear/confirmar:** `uploadedBy` (rol y nombre) en `GET /bank-transfer-receipts` para la columna Origen.

## Revisión ux-advisor

**Previa, incorporado:** ubicación en Estado de cuenta (no en Comprobantes); página con breadcrumb y stepper de 2 pasos en vez de modal; "en nombre de" como encabezado fijo con pill y tooltip, no como campo; paso "Revisar y confirmar" contra el alumno equivocado; sin redirección automática (pantalla de resultado con dos salidas); "Cambiar alumno" baja a `ghost`; botón deshabilitado con tooltip si no hay cuotas; estado "sin confirmar" (5xx) con reintento; autoaprobación visible, nunca bloqueada ni `danger`. **Descartado:** fila resaltada en la bandeja (componente nuevo por poco valor).
**Posterior, incorporado:** Agosto (en revisión) primero en la lista, "Carga interna · vos" en la fila propia, "Cobrar en efectivo" oculto también para preceptor, montos sin mono en cards y barra, pill de mockup fuera del texto de producto, aria-live en el resumen, aria-label en tips y en "Revisar", `aria-current="step"`, paybar del paso 2 solo con CTA, breadcrumb "Comprobante cargado", código muerto fuera.
**Posterior, descartado:** quitar el selector de cuotas a favor del monto único (D-153 y el mockup aprobado del alumno dejan elegir cuotas; se mantiene la paridad con el alumno).
**Posterior, pendiente:** 409 y 5xx en pasos distintos (confirmar si hay pre-chequeo del duplicado); prefill del monto (invita a no leer el comprobante); excedente sin salida real; "Revisar" deshabilitado si se exigiera otra persona (hoy D-270 permite aprobar lo propio).

## Decisiones de producto

Aprobadas por Gabriel el 28-oct-2026 (D-461 a D-465 del [[Registro de decisiones de facturación]]): la fecha de la transferencia queda fija en hoy; al autoaprobar se muestra una advertencia sin bloquear; el excedente queda como saldo a favor con aviso; `uploadedBy` viaja en el listado de comprobantes para la columna Origen; "Cobrar en efectivo" se oculta también al preceptor.

## Código fuente

```html
<title>Cargar comprobante · Secretaría</title>
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700;800&display=swap">
<style>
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
  --font-mono: ui-monospace, 'SF Mono', Menlo, Consolas, monospace;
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
.violations .vcode { font-family: var(--font-mono); font-size: 11px; color: var(--ink-faint); margin-left: 6px; }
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

/* ===== Avisos de cobranza: sin font-mono en montos, componentes nuevos ===== */
.mono, .amt, .cmp .cv, .topic .tvals span:nth-child(even), .lines, .hero .breakdown span b { font-family: var(--font-body); font-variant-numeric: tabular-nums; }
.tnum { font-variant-numeric: tabular-nums; }
.sr { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); white-space: nowrap; }
.mockbar .sep { width: 1px; height: 18px; background: var(--border); margin: 0 4px; }
.navgroup:first-child { margin-top: 0; }
.tip { position: relative; display: inline-grid; place-items: center; width: 18px; height: 18px; border-radius: 50%; color: var(--ink-faint); background: none; border: 0; padding: 0; cursor: help; vertical-align: middle; }
.tip svg { width: 15px; height: 15px; }
.tip .tipbox { position: absolute; z-index: 30; left: 50%; bottom: calc(100% + 8px); transform: translateX(-50%); width: max-content; max-width: 260px; padding: 9px 12px; border-radius: 12px; background: var(--dialog-bg); color: var(--ink); border: 1px solid var(--border); box-shadow: 0 14px 34px -14px oklch(20% 0.05 260 / 0.5); font-size: 12.5px; font-weight: 500; line-height: 1.4; text-align: left; text-transform: none; letter-spacing: 0; display: none; pointer-events: none; }
.tip:hover .tipbox, .tip:focus-visible .tipbox, .tip.open .tipbox { display: block; }
.tip.below .tipbox { bottom: auto; top: calc(100% + 8px); }
.tip.left .tipbox { left: 0; transform: none; }
.tip.right .tipbox { left: auto; right: 0; transform: none; }
.switch { position: relative; width: 40px; height: 22px; border-radius: 100px; border: 0; padding: 0; background: var(--neutral-bg); cursor: pointer; flex-shrink: 0; transition: background .25s ease; }
.switch::after { content: ''; position: absolute; top: 3px; left: 3px; width: 16px; height: 16px; border-radius: 50%; background: var(--dialog-bg); box-shadow: 0 1px 3px oklch(20% 0.05 260 / 0.4); transition: transform .3s cubic-bezier(.22,1,.36,1); }
.switch[aria-checked='true'] { background: linear-gradient(135deg, var(--accent), var(--accent-2)); }
.switch[aria-checked='true']::after { transform: translateX(18px); }
.switch[disabled] { opacity: .5; cursor: not-allowed; }
.sheet-bg { position: fixed; inset: 0; background: oklch(20% 0.03 260 / 0.45); z-index: 60; animation: fade-in .2s ease; }
.sheet { position: fixed; top: 0; right: 0; bottom: 0; width: min(560px, 100%); z-index: 61; background: var(--dialog-bg); border-left: 1px solid var(--border); padding: calc(20px + env(safe-area-inset-top, 0px)) 22px 20px; display: flex; flex-direction: column; gap: 14px; overflow-y: auto; animation: sheet-in .35s cubic-bezier(.22,1,.36,1); }
@keyframes sheet-in { from { transform: translateX(100%); } to { transform: none; } }
@keyframes fade-in { from { opacity: 0; } to { opacity: 1; } }
.sheet h3 { margin: 0; font-family: var(--font-head); font-size: 18px; }
.sheet .shead { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; }
.stepper { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
.stepper .st { display: inline-flex; align-items: center; gap: 8px; padding: 6px 14px 6px 6px; border-radius: 100px; font-weight: 600; font-size: 13px; color: var(--ink-faint); background: var(--surface); border: 1px solid var(--border); cursor: default; }
.stepper .st i { width: 24px; height: 24px; border-radius: 50%; display: grid; place-items: center; font-style: normal; font-size: 12px; font-weight: 700; background: var(--neutral-bg); color: var(--neutral-ink); }
.stepper .st.active { color: var(--ink); border-color: var(--accent); }
.stepper .st.active i { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); animation: pulse-ring 2s ease-out infinite; }
.stepper .st.done { color: var(--success); cursor: pointer; }
.stepper .st.done i { background: var(--success-bg); color: var(--success); }
.stepper .st i svg { width: 14px; height: 14px; }
.stepper .bar { width: 28px; height: 2px; background: var(--border); border-radius: 2px; }
@keyframes pulse-ring { 0% { box-shadow: 0 0 0 0 color-mix(in oklch, var(--accent) 45%, transparent); } 70%, 100% { box-shadow: 0 0 0 8px transparent; } }
@media (prefers-reduced-motion: reduce) { *, *::before, *::after { animation: none !important; transition: none !important; } }
.cmp-table td.chg, .cmp-table th.chg { background: color-mix(in oklch, var(--accent-soft) 60%, transparent); }
.diffpos { color: var(--warning); font-weight: 700; }
.diffadd { color: var(--success); font-weight: 700; }
.diffdel { color: var(--danger); font-weight: 700; }
.struck { color: var(--ink-faint); text-decoration: line-through; }
.chips { display: flex; flex-wrap: wrap; gap: 10px; }
.pchip { display: flex; align-items: center; gap: 10px; padding: 11px 14px; border-radius: 16px; border: 1px solid var(--border); background: var(--surface); cursor: pointer; text-align: left; min-width: 0; transition: transform .25s cubic-bezier(.22,1,.36,1), border-color .25s ease; }
.pchip:hover { transform: translateY(-2px); }
.pchip[aria-pressed='true'] { border-color: var(--accent); background: var(--accent-soft); }
.pchip .pico { width: 34px; height: 34px; border-radius: 11px; display: grid; place-items: center; background: var(--neutral-bg); color: var(--ink-soft); flex-shrink: 0; }
.pchip[aria-pressed='true'] .pico { background: linear-gradient(135deg, var(--accent), var(--accent-2)); color: var(--on-accent); }
.pchip .pico svg { width: 17px; height: 17px; }
.pchip b { display: block; font-size: 13.5px; font-weight: 700; }
.pchip small { display: block; font-size: 11.5px; color: var(--ink-faint); }
.pchip.disabled { border-style: dashed; opacity: .65; cursor: not-allowed; }
.pchip.disabled:hover { transform: none; }
.tag { display: inline-flex; align-items: center; gap: 4px; padding: 1px 8px; border-radius: 100px; font-size: 10.5px; font-weight: 700; text-transform: uppercase; letter-spacing: .05em; }
.tag.warn { background: var(--warning-bg); color: var(--warning); }
.tag.acc { background: var(--accent-soft); color: var(--accent); }
.tag.neu { background: var(--neutral-bg); color: var(--neutral-ink); }
.tl { position: relative; display: grid; gap: 0; }
.tl-group { display: grid; grid-template-columns: 150px minmax(0, 1fr); gap: 14px; padding: 14px 0; border-top: 1px dashed var(--border); }
.tl-group:first-child { border-top: 0; padding-top: 0; }
.tl-ms { display: flex; flex-direction: column; gap: 2px; padding-top: 6px; }
.tl-ms b { font-family: var(--font-head); font-size: 14px; }
.tl-ms small { color: var(--ink-faint); font-size: 12px; }
.tl-ms .dot3 { width: 12px; height: 12px; border-radius: 50%; background: linear-gradient(135deg, var(--accent), var(--accent-2)); margin-bottom: 4px; }
.notices { display: flex; flex-wrap: wrap; gap: 10px; min-width: 0; }
.notice-card { display: flex; flex-direction: column; gap: 6px; padding: 12px 14px; border-radius: 16px; border: 1px solid var(--border); background: var(--surface); min-width: 190px; flex: 1 1 210px; max-width: 320px; position: relative; text-align: left; cursor: pointer; transition: transform .25s cubic-bezier(.22,1,.36,1), border-color .25s ease; }
.notice-card:hover { transform: translateY(-2px); border-color: color-mix(in oklch, var(--accent) 45%, var(--border)); }
.notice-card .nt { display: flex; justify-content: space-between; gap: 8px; align-items: center; }
.notice-card .nt b { font-size: 13.5px; font-weight: 700; }
.notice-card .nd { font-family: var(--font-head); font-weight: 700; font-size: 17px; font-variant-numeric: tabular-nums; }
.notice-card .nm { display: flex; gap: 8px; align-items: center; color: var(--ink-soft); font-size: 12px; flex-wrap: wrap; }
.notice-card .nm svg { width: 14px; height: 14px; }
.notice-card.added { border-color: var(--success); }
.notice-card.edited { border-color: var(--warning); }
.notice-card.removed { opacity: .55; border-style: dashed; }
.notice-card.removed .nd, .notice-card.removed b { text-decoration: line-through; }
.notice-card .nact { display: flex; gap: 2px; margin-left: -6px; }
.icon-ghost { width: 28px; height: 28px; display: grid; place-items: center; border-radius: 9px; border: 0; background: none; color: var(--ink-faint); cursor: pointer; }
.icon-ghost:hover { background: var(--neutral-bg); color: var(--ink); }
.icon-ghost svg { width: 15px; height: 15px; }
.fixedbar { position: sticky; bottom: calc(14px + env(safe-area-inset-bottom, 0px)); z-index: 5; padding: 12px 18px; display: flex; align-items: center; gap: 14px; flex-wrap: wrap; justify-content: space-between; background: var(--dialog-bg); animation: pop-in .35s cubic-bezier(.22,1,.36,1); }
.setgroups { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 22px; }
.setgroup h4 { margin: 0 0 8px; font-size: 11px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.setrow { display: flex; flex-direction: column; gap: 4px; padding: 8px 12px; border-radius: 12px; background: color-mix(in oklch, var(--neutral-bg) 55%, transparent); margin-bottom: 6px; }
.setrow.changed { background: var(--accent-soft); }
.setrow .sr1 { display: flex; justify-content: space-between; align-items: center; gap: 10px; min-height: 32px; }
.setrow .sr1 > span:first-child { color: var(--ink-soft); font-size: 13px; display: flex; align-items: center; gap: 4px; min-width: 0; }
.setrow .inherit { font-size: 11.5px; color: var(--ink-faint); display: flex; justify-content: space-between; gap: 8px; align-items: center; }
.setrow .err { color: var(--danger); font-size: 12px; font-weight: 600; }
.input.sm { padding: 6px 10px; width: 84px; text-align: right; font-weight: 700; font-variant-numeric: tabular-nums; border-radius: 10px; }
.input.bad { border-color: var(--danger); }
.hours { display: flex; align-items: center; gap: 6px; }
.hours .select { padding: 6px 28px 6px 10px; font-variant-numeric: tabular-nums; }
.collapse-h { display: flex; width: 100%; align-items: center; justify-content: space-between; background: none; border: 0; cursor: pointer; padding: 2px 0; font-family: var(--font-head); font-weight: 600; font-size: 15px; color: var(--ink); text-align: left; gap: 10px; }
.collapse-h svg { width: 16px; height: 16px; color: var(--ink-faint); transition: transform .25s ease; flex-shrink: 0; }
.collapse-h[aria-expanded='true'] svg { transform: rotate(180deg); }
.count-pill { display: inline-grid; place-items: center; min-width: 20px; height: 18px; padding: 0 6px; border-radius: 100px; background: var(--neutral-bg); color: var(--ink-soft); font-size: 11px; font-weight: 700; margin-left: 6px; }
.count-pill.acc { background: var(--accent-soft); color: var(--accent); }
.impact { display: flex; align-items: center; gap: 14px; }
.impact .ibig { font-family: var(--font-head); font-weight: 700; font-size: 38px; line-height: 1; font-variant-numeric: tabular-nums; }
.impact .iico { width: 44px; height: 44px; border-radius: 14px; display: grid; place-items: center; background: var(--accent-soft); color: var(--accent); }
.impact .iico svg { width: 21px; height: 21px; }
.label-up { font-size: 11px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.result { padding: 36px 24px; display: flex; flex-direction: column; align-items: center; text-align: center; gap: 12px; }
.result .rico { width: 56px; height: 56px; border-radius: 18px; display: grid; place-items: center; }
.result .rico svg { width: 26px; height: 26px; }
.result .rico.success { background: var(--success-bg); color: var(--success); }
.result .rico.warning { background: var(--warning-bg); color: var(--warning); }
.result h2 { margin: 0; font-family: var(--font-head); font-size: 20px; }
.result p { margin: 0; color: var(--ink-soft); max-width: 52ch; }
.field-err { color: var(--danger); font-size: 12px; font-weight: 600; }
.strip { display: flex; align-items: center; gap: 12px; padding: 12px 16px; border-radius: 18px; border: 1px solid var(--warning); background: color-mix(in oklch, var(--warning-bg) 70%, transparent); flex-wrap: wrap; }
.strip .grow { flex: 1; min-width: 200px; }
.strip b { display: block; font-size: 14px; }
.strip small { color: var(--ink-soft); font-size: 12.5px; }
.datatable-cards { display: none; padding: 12px; gap: 10px; flex-direction: column; }
.rowcard { display: flex; flex-direction: column; gap: 8px; border: 1px solid var(--border); background: var(--surface); border-radius: 16px; padding: 14px; text-align: left; cursor: pointer; }
.rowcard .rc { display: flex; justify-content: space-between; gap: 10px; align-items: center; font-size: 13px; }
.rowcard .rc > span:first-child { font-size: 11px; font-weight: 700; text-transform: uppercase; letter-spacing: .06em; color: var(--ink-faint); }
.pager { display: flex; align-items: center; justify-content: space-between; gap: 10px; padding: 12px 18px; border-top: 1px solid var(--border); flex-wrap: wrap; color: var(--ink-faint); font-size: 12.5px; }
.pager .pbtns { display: flex; gap: 6px; align-items: center; }
.pager .pbtns .btn { min-width: 34px; }
th .thwrap { display: inline-flex; align-items: center; gap: 4px; }
.fbtn { width: 24px; height: 24px; display: inline-grid; place-items: center; border-radius: 7px; border: 0; background: none; color: var(--ink-faint); cursor: pointer; padding: 0; }
.fbtn:hover { background: var(--neutral-bg); color: var(--ink); }
.fbtn.on { background: var(--accent-soft); color: var(--accent); }
.fbtn svg { width: 13px; height: 13px; }
.sortbtn { display: inline-flex; align-items: center; gap: 4px; background: none; border: 0; padding: 0; font: inherit; color: inherit; letter-spacing: inherit; text-transform: inherit; cursor: pointer; }
.sortbtn svg { width: 12px; height: 12px; }
.fpop .fclear { margin-top: 4px; }
.fpop .fcount { margin-left: auto; color: var(--ink-faint); font-variant-numeric: tabular-nums; font-size: 12px; }
.mail { border: 1px solid var(--border); border-radius: 16px; background: var(--dialog-bg); overflow: hidden; }
.mail .mh { padding: 14px 16px; border-bottom: 1px solid var(--border); display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 4px 12px; font-size: 13px; }
.mail .mh dt { color: var(--ink-faint); }
.mail .mh dd { margin: 0; font-weight: 600; overflow-wrap: anywhere; }
.mail .mb { padding: 16px; white-space: pre-wrap; font-size: 14px; line-height: 1.55; font-family: var(--font-body); overflow-wrap: anywhere; }
.pilltabs { display: flex; gap: 8px; flex-wrap: wrap; }
.bellitem { display: flex; gap: 12px; padding: 12px 14px; border-radius: 14px; background: var(--surface); border: 1px solid var(--border); }
.bellitem .bico { width: 34px; height: 34px; border-radius: 11px; display: grid; place-items: center; background: var(--accent-soft); color: var(--accent); flex-shrink: 0; }
.bellitem .bico svg { width: 17px; height: 17px; }
.bellitem p { margin: 0; font-size: 13.5px; line-height: 1.45; }
.bellitem small { color: var(--ink-faint); font-size: 12px; }
.locklist { list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 8px; }
.locklist li { display: flex; gap: 10px; align-items: center; padding: 10px 12px; border-radius: 12px; background: color-mix(in oklch, var(--neutral-bg) 55%, transparent); font-size: 13.5px; }
.locklist li svg { width: 15px; height: 15px; color: var(--ink-faint); flex-shrink: 0; }
.locklist li span { flex: 1; min-width: 0; }
.prefrow { display: flex; align-items: center; justify-content: space-between; gap: 16px; padding: 14px 16px; border-radius: 16px; background: var(--accent-soft); }
.prefrow b { display: block; font-size: 14.5px; }
.prefrow small { color: var(--ink-soft); font-size: 12.5px; }
.shake { animation: none; }
@media (max-width: 900px) {
  .setgroups { grid-template-columns: minmax(0, 1fr); }
  .tl-group { grid-template-columns: minmax(0, 1fr); gap: 8px; }
  .tl-ms { flex-direction: row; align-items: center; gap: 8px; padding-top: 0; flex-wrap: wrap; }
  .tl-ms .dot3 { margin-bottom: 0; }
  .notice-card { max-width: none; }
}
@media (max-width: 767px) {
  .cmp-wrap { display: none; }
  .datatable-cards.cmp { display: flex; }
  .fixedbar .btn { flex: 1; }
}

/* ===== Comprobante de transferencia (V2-04b1c) ===== */
.mono, .amt { font-family: var(--font-body); font-variant-numeric: tabular-nums; }
.page { max-width: 640px; width: 100%; margin: 0 auto; display: flex; flex-direction: column; gap: 16px; }
.page.wide { max-width: 720px; }
.ctx { padding: 16px 18px; display: flex; flex-direction: column; gap: 10px; }
.ctx .chiprow { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
.datechip { display: inline-flex; align-items: center; gap: 6px; background: var(--neutral-bg); border-radius: 100px; padding: 5px 12px; font-size: 12.5px; font-weight: 600; color: var(--ink-soft); }
.datechip svg { width: 14px; height: 14px; }
.invlist { display: flex; flex-direction: column; gap: 6px; }
.invrow { display: grid; grid-template-columns: 22px minmax(0,1fr) auto; gap: 12px; align-items: center; padding: 11px 14px; border-radius: 14px; border: 1px solid var(--border); background: var(--surface); cursor: pointer; text-align: left; width: 100%; transition: background .2s ease, border-color .2s ease; }
.invrow:hover { background: var(--accent-soft); }
.invrow .box { width: 20px; height: 20px; border-radius: 7px; border: 1.5px solid var(--border); display: grid; place-items: center; color: var(--on-accent); }
.invrow .box svg { width: 13px; height: 13px; opacity: 0; }
.invrow.sel { border-color: var(--accent); background: color-mix(in oklch, var(--accent-soft) 55%, transparent); }
.invrow.sel .box { background: linear-gradient(135deg, var(--accent), var(--accent-2)); border-color: transparent; }
.invrow.sel .box svg { opacity: 1; }
.invrow.covered { border-color: var(--success); background: color-mix(in oklch, var(--success-bg) 60%, transparent); }
.invrow.covered .box { background: var(--success); border-color: transparent; }
.invrow.short { border-color: var(--warning); background: color-mix(in oklch, var(--warning-bg) 60%, transparent); }
.invrow.short .box { background: var(--warning); border-color: transparent; }
.invrow.info { cursor: default; opacity: .85; border-style: dashed; }
.invrow.info:hover { background: var(--surface); }
.invrow .t b { font-weight: 600; display: block; font-size: 14px; }
.invrow .t small { color: var(--ink-faint); font-size: 12px; }
.invrow .t small.warn { color: var(--warning); font-weight: 700; }
.invrow .a { text-align: right; display: flex; flex-direction: column; gap: 4px; align-items: flex-end; }
.invrow .a .amt { font-size: 14px; }
.legend { font-size: 12.5px; color: var(--ink-faint); display: flex; gap: 8px; align-items: center; }
.legend svg { width: 14px; height: 14px; flex-shrink: 0; }
.drop { display: flex; flex-direction: column; align-items: center; gap: 4px; }
.drop svg { width: 22px; height: 22px; }
.drop.has { border-style: solid; border-color: var(--success); background: var(--success-bg); color: var(--ink); }
.drop.has .fn { font-weight: 700; }
.drop.bad { border-color: var(--danger); }
.field.err .input { border-color: var(--danger); }
.ferr { color: var(--danger); font-size: 12px; font-weight: 600; }
.addlink { align-self: flex-start; }
.what { display: flex; flex-direction: column; gap: 8px; }
.sumline { display: flex; justify-content: space-between; gap: 12px; font-size: 13.5px; }
.sumline b { font-weight: 700; }
.pending-q { margin-left: 6px; }
.status-hero { display: flex; gap: 14px; align-items: flex-start; padding: 20px 22px; }
.status-hero .big { width: 44px; height: 44px; border-radius: 14px; display: grid; place-items: center; flex-shrink: 0; }
.status-hero .big svg { width: 22px; height: 22px; }
.status-hero .big.warning { background: var(--warning-bg); color: var(--warning); }
.status-hero .big.success { background: var(--success-bg); color: var(--success); }
.status-hero .big.danger { background: var(--danger-bg); color: var(--danger); }
.status-hero h2 { margin: 0; font-family: var(--font-head); font-size: 17px; }
.status-hero p { margin: 4px 0 0; color: var(--ink-soft); font-size: 13.5px; }
.quote { border-left: 3px solid var(--danger); padding: 6px 12px; margin: 8px 0 0; color: var(--ink); background: color-mix(in oklch, var(--danger-bg) 50%, transparent); border-radius: 0 10px 10px 0; font-size: 13.5px; }
.spin { width: 14px; height: 14px; border-radius: 50%; border: 2px solid currentColor; border-right-color: transparent; animation: spin .7s linear infinite; }
@keyframes spin { to { transform: rotate(360deg); } }
.stepper-wrap { overflow-x: auto; }
.paybar { margin-top: 4px; }
@media (max-width: 640px) { .invrow { padding: 10px 12px; gap: 10px; } .stepper .st { font-size: 12.5px; padding-right: 10px; } .stepper .bar { width: 12px; } }
@media (prefers-reduced-motion: reduce) { * { animation-duration: .01ms !important; transition-duration: .01ms !important; } }

.invrow.cov-none { }
.t small.ok { color: var(--success); font-weight: 700; }
@media (max-width: 768px) { .tablecard.wide table { display: none; } .tablecard.wide .mcard .btn { align-self: flex-start; } }
.sep { flex: 1; }
.mcard .amt, .tablecard.wide .mcard .amt, .paybar .sum b { font-family: var(--font-body); }
</style>
<div id="app"></div>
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
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  flask: '<path d="M9 3h6M10 3v6L4.5 18.5A2 2 0 0 0 6.2 21.5h11.6a2 2 0 0 0 1.7-3L14 9V3"/><path d="M7.5 15h9"/>',
  cap: '<path d="M22 10L12 5 2 10l10 5 10-5z"/><path d="M6 12v5c3 2 9 2 12 0v-5"/>',
  lock: '<rect x="5" y="11" width="14" height="10" rx="2.5"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  mail: '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="M3.5 7l8.5 6 8.5-6"/>',
  trash: '<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/>',
  pencil: '<path d="M4 20l1-4L16.5 4.5a2.1 2.1 0 0 1 3 3L8 19z"/>',
  copy: '<rect x="8" y="8" width="12" height="12" rx="2.5"/><path d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/>',
  repeat: '<path d="M17 2l3 3-3 3"/><path d="M4 11V9a4 4 0 0 1 4-4h12"/><path d="M7 22l-3-3 3-3"/><path d="M20 13v2a4 4 0 0 1-4 4H4"/>',
  phone: '<path d="M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2z"/>',
  branch: '<circle cx="6" cy="5" r="2"/><circle cx="6" cy="19" r="2"/><circle cx="18" cy="9" r="2"/><path d="M6 7v10M18 11c0 4-12 2-12 6"/>',
  graduation: '<path d="M22 10L12 5 2 10l10 5 10-5z"/><path d="M6 12v5c3 2 9 2 12 0v-5"/>',
  belloff: '<path d="M9 4.5A5 5 0 0 1 17 8v3.4c0 .6.2 1.2.6 1.7l1.4 2.3M7 8c0 3-1 4.5-2 6.5V17h11"/><path d="M10 20a2 2 0 0 0 4 0M3 3l18 18"/>',
  usersgroup: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5s5.7 2 6.5 5.5"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.8c1.8.8 3 2.6 3.5 5.2"/>',
  sort: '<path d="M8 9l4-4 4 4M8 15l4 4 4-4"/>',
  sortup: '<path d="M8 14l4-4 4 4"/>',
  sortdown: '<path d="M8 10l4 4 4-4"/>',
  listfilter: '<path d="M3 6h18M7 12h10M10 18h4"/>',
  arrowr: '<path d="M5 12h14M13 6l6 6-6 6"/>',
  eye: '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
  inbox: '<path d="M3 13l3-8h12l3 8v6a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"/><path d="M3 13h5l1 2h6l1-2h5"/>',
  shield: '<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/>',
  user: '<circle cx="12" cy="8" r="4"/><path d="M4 21c1-4 4-6 8-6s7 2 8 6"/>',
  pin: '<path d="M12 21s7-6.2 7-11a7 7 0 0 0-14 0c0 4.8 7 11 7 11z"/><circle cx="12" cy="10" r="2.5"/>',
  send: '<path d="M21 3L10 14"/><path d="M21 3l-7 18-4-7-7-4z"/>',
  layers: '<path d="M12 3l9 5-9 5-9-5z"/><path d="M3 13l9 5 9-5"/>'
};
const svg = (n, extra = '') => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" ${extra}>${ICONS[n]}</svg>`;
const esc = (s) => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const pill = (tone, label, dot = true) => `<span class="pill ${tone}">${dot ? '<span class="dot"></span>' : ''}${label}</span>`;
const fmtMoney = (n, cur = 'ARS') => (cur === 'USD' ? 'USD ' : 'ARS ') + n.toLocaleString('es-AR', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const tip = (text, pos = '') => `<button type="button" class="tip ${pos}" aria-label="Más información">${svg('info')}<span class="tipbox" role="tooltip">${esc(text)}</span></button>`;
const isDark = () => { const r = document.documentElement; return r.dataset.theme === 'dark' || (!r.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches); };
function toggleTheme() { document.documentElement.dataset.theme = isDark() ? 'light' : 'dark'; }
function toast(msg, tone = 'success') {
  document.querySelectorAll('.toast').forEach(t => t.remove());
  const el = document.createElement('div');
  el.className = 'toast'; el.setAttribute('role', 'status');
  el.innerHTML = (tone === 'error' ? svg('x', 'style="color:var(--danger)"') : svg('check')) + `<span>${msg}</span>`;
  document.body.appendChild(el);
  setTimeout(() => el.remove(), 4200);
}
function moveSlider(listId) {
  const list = document.getElementById(listId), slider = document.getElementById(listId + '-s');
  if (!list || !slider) return;
  const active = list.querySelector('[aria-selected="true"]');
  if (!active) return;
  slider.style.width = active.offsetWidth + 'px';
  if (list.scrollWidth > list.clientWidth) list.scrollLeft = Math.max(0, active.offsetLeft - 24);
  slider.style.transform = `translateX(${active.offsetLeft}px)`;
}
const moveAllSliders = () => document.querySelectorAll('.tabs[id]').forEach(t => moveSlider(t.id));
function tabs(id, items, current, attr) {
  return `<div class="tabs" id="${id}" role="tablist"><span class="slider" id="${id}-s"></span>${items.map(t => `<button role="tab" aria-selected="${t.id === current}" data-${attr}="${t.id}">${t.label}${t.count != null ? `<span class="count-pill" style="${t.id === current ? 'background:color-mix(in oklch, var(--on-accent) 25%, transparent);color:var(--on-accent)' : ''}">${t.count}</span>` : ''}</button>`).join('')}</div>`;
}
function sidebarHtml(items, activeId, counts = {}) {
  const list = items.map(i => i.group ? `<div class="navgroup">${i.group}</div>` : `<button class="navitem ${i.id === activeId ? 'active' : ''}" data-nav="${i.id}" ${i.id === activeId ? 'aria-current="page"' : ''}>${svg(i.icon)}<span>${i.label}</span>${i.pill ? `<span class="tag acc" style="margin-left:auto">${i.pill}</span>` : ''}${counts[i.id] ? `<span class="ncount">${counts[i.id]}</span>` : ''}</button>`).join('');
  return `<div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b></div><nav class="nav" aria-label="Principal">${list}</nav><div class="spacer"></div><button class="navitem">${svg('out')}<span>Cerrar sesión</span></button>`;
}
function topbarHtml(title, sub) {
  return `<div class="topbar"><button class="iconbtn burger" id="burger" aria-label="Abrir menú">${svg('menu')}</button><div class="grow"><h1>${title}</h1>${sub ? `<div class="sub">${sub}</div>` : ''}</div><button class="iconbtn" aria-label="Notificaciones">${svg('bell')}<span class="badge">2</span></button><button class="iconbtn" id="theme" aria-label="Cambiar tema">${svg(isDark() ? 'sun' : 'moon')}</button></div>`;
}
function openDrawer(html) {
  const bg = document.createElement('div'); bg.className = 'drawer-bg';
  const d = document.createElement('div'); d.className = 'drawer glass'; d.innerHTML = html;
  bg.addEventListener('click', () => { bg.remove(); d.remove(); });
  d.addEventListener('click', e => { if (e.target.closest('[data-nav]')) { bg.remove(); d.remove(); } });
  document.body.append(bg, d);
  return d;
}
function closeOverlays() { document.querySelectorAll('.sheet, .sheet-bg, .dlg-bg').forEach(n => n.remove()); }
document.addEventListener('keydown', e => { if (e.key === 'Escape') { closeOverlays(); document.querySelectorAll('.fpop').forEach(n => n.remove()); } });
document.addEventListener('click', e => {
  if (e.target.closest('.tip')) { const t = e.target.closest('.tip'); document.querySelectorAll('.tip.open').forEach(x => x !== t && x.classList.remove('open')); t.classList.toggle('open'); return; }
  document.querySelectorAll('.tip.open').forEach(x => x.classList.remove('open'));
});
addEventListener('resize', moveAllSliders);
addEventListener('load', () => { moveAllSliders(); setTimeout(moveAllSliders, 300); });
const NAVS = [
  { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'alumnos', label: 'Alumnos', icon: 'users' },
  { id: 'personal', label: 'Personal', icon: 'usercog' }, { id: 'facturacion', label: 'Facturación', icon: 'receipt' },
  { id: 'financiero', label: 'Financiero', icon: 'chart' }, { id: 'constancias', label: 'Constancias', icon: 'file' },
  { id: 'asistencia', label: 'Solicitudes de asistencia', icon: 'calcheck' }, { id: 'gestion', label: 'Gestión académica', icon: 'cap' }
];
const TODAY = '28/10/2026';
const USER = { administrativo: 'Marcos Ledesma', director: 'Inés Carbone', preceptor: 'Lucas Ferrero' };
const INVS = [
  { id: 1, name: 'Cuota mensual · Septiembre 2026', due: 'Venció el 10/09/2026', amount: 100000, state: 'OVERDUE' },
  { id: 2, name: 'Cuota mensual · Octubre 2026', due: 'Venció el 10/10/2026', amount: 100000, state: 'OVERDUE' },
  { id: 3, name: 'Cuota mensual · Noviembre 2026', due: 'Vence el 10/11/2026', amount: 100000, state: 'PENDING' }
];
const S = {
  view: 'account', step: 'datos', role: 'administrativo', clear: false, tab: 'account',
  count: 2, amount: 200000, amountTouched: false,
  file: false, opnum: '', origin: '', holder: 'Valentina Suárez', bank: '', showBank: false,
  showErr: false, dup: false, unknown: false, sending: false, sent: false, bandeja: false
};
const money = (n) => fmtMoney(n);
const selSum = () => INVS.slice(0, S.count).reduce((a, i) => a + i.amount, 0);
const canLoad = () => S.role !== 'preceptor';
function coverage() {
  let left = S.amount; const rows = [];
  INVS.forEach((inv, idx) => {
    if (idx >= S.count) { rows.push('none'); return; }
    if (left >= inv.amount) { rows.push('covered'); left -= inv.amount; }
    else { rows.push(left >= 0 && !rows.includes('short') ? 'short' : 'none'); }
  });
  return rows;
}
function errors() {
  const e = {};
  if (!S.file) e.file = 'Subí el comprobante para poder cargarlo.';
  if (!S.opnum.trim()) e.opnum = 'Ingresá el número de operación que figura en el comprobante.';
  if (!S.origin.trim()) e.origin = 'Ingresá el CBU o alias de la cuenta de origen.';
  else if (!/^(\d{22}|[a-zA-Z0-9.\-]{6,20})$/.test(S.origin.trim())) e.origin = 'Revisá el CBU (22 números) o el alias (6 a 20 caracteres).';
  if (!S.holder.trim()) e.holder = 'Ingresá el titular de la cuenta de origen.';
  if (!(S.amount > 0)) e.amount = 'Ingresá un monto mayor a cero.';
  return e;
}
const field = (id, label, val, ph, err, extra = '') => `<div class="field ${err ? 'err' : ''}"><label for="${id}">${label}</label><input class="input" id="${id}" value="${esc(val)}" placeholder="${ph}" autocomplete="off" ${extra}>${err ? `<span class="ferr" role="alert">${esc(err)}</span>` : ''}</div>`;
function stepperHtml(steps, doneUpTo) {
  return `<div class="stepper-wrap"><div class="stepper">${steps.map((s, i) => {
    const done = i < doneUpTo; const active = i === doneUpTo;
    return `${i ? '<span class="bar"></span>' : ''}<div ${active ? 'aria-current="step"' : ''} class="st ${active ? 'active' : ''} ${done ? 'done' : ''}" ${done ? `data-step="${s.id}"` : ''}><i>${done ? svg('check') : i + 1}</i>${s.label}</div>`;
  }).join('')}</div></div>`;
}
const crumb = (...p) => `<nav class="crumb" aria-label="Ubicación">${p.map((x, i) => i === p.length - 1 ? `<span aria-current="page" style="color:var(--ink)">${x[0]}</span>` : `<button data-crumb="${x[1]}">${x[0]}</button><span>›</span>`).join('')}</nav>`;

function invoiceList() {
  const cov = coverage();
  const rows = INVS.map((inv, i) => {
    const sel = i < S.count; const c = cov[i];
    const cls = sel ? (c === 'covered' ? 'covered' : c === 'short' ? 'short' : S.amount < selSum() ? '' : 'sel') : '';
    const left = Math.max(0, inv.amount - Math.max(0, S.amount - INVS.slice(0, i).reduce((a, x) => a + x.amount, 0)));
    const note = sel && c === 'short' ? `<small class="warn">Faltan ${money(left)} para cubrirla</small>` : `<small>${inv.due}</small>`;
    const pl = sel && c === 'none' && S.amount < selSum() ? pill('neutral', 'No se cubre', false) : sel && c === 'covered' ? pill('success', 'Cubierta', false) : inv.state === 'OVERDUE' ? pill('danger', 'Vencida', false) : pill('neutral', 'Por vencer', false);
    return `<button type="button" class="invrow ${cls}" data-pick="${i + 1}" aria-pressed="${sel}"><span class="box">${svg('check')}</span><span class="t"><b>${inv.name}</b>${note}</span><span class="a"><span class="amt">${money(inv.amount)}</span>${pl}</span></button>`;
  }).join('');
  const info = `<div class="invrow info"><span class="box" style="border-style:dashed"></span><span class="t"><b>Cuota mensual · Agosto 2026</b><small>Ya está en un comprobante en revisión</small></span><span class="a">${pill('warning', 'En revisión')}</span></div>`;
  return `<div class="invlist">${info}${rows}</div><div class="legend">${svg('info')}<span>Se pagan en orden, de la más vieja a la más nueva. Tocá hasta qué cuota cubre el comprobante.</span></div>`;
}
function whatHappens() {
  const cov = coverage(); const total = selSum(); const lines = [];
  if (S.amount < total) {
    const full = cov.filter(c => c === 'covered').length;
    lines.push(['warning', full ? `<b>${full} de ${S.count} cuotas</b> quedan cubiertas. Las demás siguen pendientes.` : `El monto no alcanza a cubrir la primera cuota. <b>Corregí el monto.</b>`]);
  } else if (S.amount > total) {
    lines.push(['warning', `<b>Se transfirieron ${money(S.amount - total)} de más.</b>`]);
  } else lines.push(['success', `<b>${S.count === 1 ? 'La cuota' : 'Las ' + S.count + ' cuotas'}</b> quedan en revisión.`]);
  if (cov.some((c, i) => c === 'covered' && INVS[i].state === 'PENDING')) lines.push(['success', '<b>Cargado a tiempo:</b> la cuota de noviembre no genera recargo mientras se revisa.']);
  if (cov.some((c, i) => c === 'covered' && INVS[i].state === 'OVERDUE')) lines.push(['neutral', 'Las cuotas ya vencidas siguen vencidas y con recargo hasta que se apruebe.']);
  lines.push(['neutral', 'El comprobante queda <b>pendiente</b> en la pestaña Comprobantes. No se aprueba solo.']);
  return `<div class="what outcome" aria-live="polite">${lines.map(([t, h]) => `<div class="ln"><i class="${t}"></i><span>${h}</span></div>`).join('')}</div>`;
}
function studentBar() {
  return `<div class="glass ctx" style="padding:14px 18px"><div class="row-between"><div><b style="font-size:15px">Suárez, Valentina</b><div class="hint">DNI 41.256.903 · Tecnicatura en Enfermería</div></div><span style="display:inline-flex;gap:6px;align-items:center">${pill('accent', 'Carga por secretaría', false)}${tip('Lo cargás en nombre del alumno. Queda registrado quién lo carga y quién lo aprueba.', 'left')}</span></div></div>`;
}
function formStep() {
  const e = S.showErr ? errors() : {};
  const drop = S.file
    ? `<label class="drop has"><span style="display:inline-flex;gap:6px;align-items:center">${svg('check')}<span class="fn">comprobante-transferencia.pdf</span></span><small>245 KB · tocá para cambiarlo</small><input type="file" id="file" class="sr"></label>`
    : `<label class="drop ${e.file ? 'bad' : ''}">${svg('plus')}<span style="font-weight:600">Subí el comprobante del alumno</span><small>PDF, JPG o PNG · máximo 5 MB</small><input type="file" id="file" class="sr" accept=".pdf,.jpg,.jpeg,.png"></label>${e.file ? `<span class="ferr" role="alert">${e.file}</span>` : ''}`;
  const bank = S.showBank ? field('f-bank', 'Banco de origen (opcional)', S.bank, 'Ej. Banco Nación') : `<button type="button" class="link addlink" id="add-bank">+ Agregar banco (opcional)</button>`;
  const dup = S.dup ? `<div class="alert warning" role="alert"><span class="aico">${svg('warn')}</span><div class="atxt"><b>Esa transferencia ya está registrada</b>Mismo número de operación, fecha y monto. No hace falta cargarla de nuevo.</div><div class="aact"><button class="btn outline sm" data-go="receipts">Ver en Comprobantes</button><button class="btn ghost sm" id="dup-fix">Revisar los datos</button></div></div>` : '';
  return `<div class="glass ctx"><div class="row-between"><div class="section-title">Cuotas que cubre</div><span class="datechip">${svg('clock')}Transferencia de hoy, ${TODAY} ${tip('La fecha de la transferencia es la de hoy, igual que en la app del alumno.', 'left')}</span></div><div id="invs">${invoiceList()}</div></div>
  <div class="glass panel"><h2>Datos del comprobante</h2>${drop}<div class="fields">
    ${field('f-op', 'Número de operación', S.opnum, 'Ej. 4821937', e.opnum, 'inputmode="numeric"')}
    ${field('f-amount', 'Monto transferido', S.amount.toLocaleString('es-AR', { minimumFractionDigits: 2, maximumFractionDigits: 2 }), '0,00', e.amount, 'inputmode="decimal"')}
    ${field('f-origin', 'CBU o alias de origen', S.origin, 'CBU de 22 números o alias', e.origin)}
    ${field('f-holder', 'Titular de la cuenta de origen', S.holder, 'Nombre completo', e.holder)}
    <div class="full">${bank}</div></div>
    <div class="hint">El titular viene con el nombre del alumno; cambialo si transfirió otra persona.</div>
    <div id="cov-what"><div class="section-title" style="font-size:14px;margin-bottom:8px">Qué va a pasar</div>${whatHappens()}</div>${dup}</div>
  <div class="glass paybar"><div class="sum" aria-live="polite"><b id="sum-amt">${money(S.amount)}</b><small id="sum-sub">${S.count === 1 ? '1 cuota' : S.count + ' cuotas'} · total elegido ${money(selSum())}</small></div><button class="btn outline" data-crumb="account">Cancelar</button><button class="btn gradient" id="to-review">Revisar y confirmar</button></div>`;
}
function reviewStep() {
  const cov = coverage();
  const lines = INVS.slice(0, S.count).map((inv, i) => `<div class="sumrow"><span>${inv.name}<small>${inv.due}</small></span><span style="text-align:right"><span class="amt">${money(inv.amount)}</span><br>${cov[i] === 'covered' ? pill('success', 'Cubierta', false) : pill('warning', 'Parcial', false)}</span></div>`).join('');
  const unk = S.unknown ? `<div class="alert danger" role="alert"><span class="aico">${svg('warn')}</span><div class="atxt"><b>No pudimos confirmar si se cargó</b>Reintentar no lo duplica: es el mismo envío. Antes de reintentar podés mirar la pestaña Comprobantes.</div><div class="aact"><button class="btn outline sm" data-go="receipts">Ver Comprobantes</button></div></div>` : '';
  return `<div class="glass panel"><h2>Revisá antes de cargar</h2>
    <div class="sumlist"><div class="sumrow"><span>Alumno<small>DNI 41.256.903</small></span><b>Suárez, Valentina</b></div>${lines}
    <div class="sumrow"><span>Operación<small>${esc(S.origin)} · ${esc(S.holder)}</small></span><span class="amt">Nº ${esc(S.opnum)}</span></div>
    <div class="sumrow"><span>Archivo<small>245 KB</small></span><span>comprobante-transferencia.pdf</span></div>
    <div class="sumtot"><span>Monto transferido</span><span class="amt">${money(S.amount)}</span></div></div>
    <div class="notice neutral">Lo cargás ${USER[S.role]}. Queda registrado como carga de secretaría y pendiente de revisión.</div>${unk}</div>
  <div class="glass paybar"><div class="sum"></div><button class="btn ghost" data-step="datos" ${S.sending ? 'disabled' : ''}>Volver a editar</button><button class="btn gradient" id="send" ${S.sending ? 'disabled' : ''}>${S.sending ? '<span class="spin"></span> Cargando…' : S.unknown ? 'Reintentar' : 'Cargar comprobante'}</button></div>`;
}
function formView() {
  const steps = [{ id: 'datos', label: 'Datos del comprobante' }, { id: 'review', label: 'Revisar y confirmar' }];
  if (S.clear) return `<div class="page">${crumb(['Facturación', 'account'], ['Suárez, Valentina', 'account'], ['Cargar comprobante'])}${studentBar()}<div class="glass empty"><div class="eico">${svg('check')}</div><b>No tiene cuotas pendientes</b><p>No hay nada para cubrir con un comprobante.</p><button class="btn outline" data-crumb="account">Volver al estado de cuenta</button></div></div>`;
  return `<div class="page wide">${crumb(['Facturación', 'account'], ['Suárez, Valentina', 'account'], ['Cargar comprobante'])}${studentBar()}${stepperHtml(steps, S.step === 'datos' ? 0 : 1)}${S.step === 'datos' ? formStep() : reviewStep()}</div>`;
}
function resultView() {
  const cov = coverage();
  const rows = INVS.slice(0, S.count).map((inv, i) => {
    const prot = inv.state === 'PENDING' && cov[i] === 'covered';
    return `<div class="invrow info" style="opacity:1"><span class="box" style="border:0"></span><span class="t"><b>${inv.name}</b><small class="${prot ? 'ok' : ''}">${prot ? 'Protegida: sin recargo mientras se revisa' : 'Sigue vencida, el recargo corre hasta la aprobación'}</small></span><span class="a">${prot ? pill('warning', 'En revisión') : pill('danger', 'Vencida')}</span></div>`;
  }).join('');
  return `<div class="page">${crumb(['Facturación', 'account'], ['Suárez, Valentina', 'account'], ['Comprobante cargado'])}
  <div class="glass status-hero"><div class="big success">${svg('check')}</div><div><h2>Comprobante cargado para Valentina Suárez</h2><p>${money(S.amount)} · Nº ${esc(S.opnum)}. Quedó pendiente de revisión; no se aprueba solo.</p><p style="color:var(--ink-faint);font-size:12.5px">Cargado por ${USER[S.role]} el ${TODAY}, 14:32. Queda registrado.</p></div></div>
  <div class="glass panel"><h2>Qué pasó con cada cuota</h2><div class="invlist">${rows}</div></div>
  <div class="row-between"><button class="btn outline" data-crumb="account">Volver al estado de cuenta</button><button class="btn gradient" data-crumb="receipts">Ir a Comprobantes</button></div></div>`;
}

function accountView() {
  const clear = S.clear, debt = clear ? 0 : 300000;
  const rows = clear ? [] : [['Cuota mensual · Agosto 2026', '10/08/2026', 100000, ['warning', 'En revisión']], ...INVS.map((inv, i) => [inv.name, inv.due.replace(/^\D+/, ''), inv.amount, S.sent && cov3(i) ? ['warning', 'En revisión'] : inv.state === 'OVERDUE' ? ['danger', 'Vencida'] : ['neutral', 'Pendiente']])];
  const load = canLoad() ? (clear ? `<span style="display:inline-flex;gap:4px;align-items:center"><button class="btn outline" disabled>${svg('receipt')}Cargar comprobante</button>${tip('No tiene cuotas pendientes.', 'left')}</span>` : `<button class="btn outline" id="open-form">${svg('receipt')}Cargar comprobante</button>`) : '';
  const table = rows.length ? `<div class="tscroll tablecard wide"><table><thead><tr><th class="c-pl">Concepto</th><th>Vencimiento</th><th class="num">Importe</th><th class="c-pr">Estado</th></tr></thead><tbody>${rows.map(r => `<tr class="row"><td class="c-pl"><b style="font-weight:600">${r[0]}</b></td><td class="muted">${r[1]}</td><td class="num"><span class="amt">${money(r[2])}</span></td><td class="c-pr">${pill(r[3][0], r[3][1], false)}</td></tr>`).join('')}</tbody></table><div class="cards">${rows.map(r => `<div class="mcard"><div class="top"><b>${r[0]}</b>${pill(r[3][0], r[3][1], false)}</div><div class="bot"><span>Vence ${r[1]}</span><span class="amt">${money(r[2])}</span></div></div>`).join('')}</div></div>` : `<div class="empty"><div class="eico">${svg('check')}</div><b>Está al día</b><p>No tiene cuotas pendientes.</p></div>`;
  return `<div class="stack">
  <div class="glass ctx"><div class="row-between"><div><b style="font-size:17px">Suárez, Valentina</b><div class="hint">DNI 41.256.903</div></div>
    <div style="display:flex;gap:16px;align-items:center;flex-wrap:wrap"><div class="bal"><small>Deuda</small><b class="amt" style="font-size:18px">${money(debt)}</b></div>
    <div style="display:flex;gap:8px;flex-wrap:wrap">${canLoad() ? `<button class="btn gradient" ${clear ? 'disabled' : ''}>${svg('wallet')}Cobrar en efectivo</button>` : ''}${load}<button class="btn ghost" data-nav="x">Cambiar alumno</button></div></div></div></div>
  <div class="glass tablecard"><div class="row-between" style="padding:16px 20px 8px"><div class="section-title">Tecnicatura en Enfermería</div>${pill(clear ? 'success' : 'danger', clear ? 'Al día' : 'En mora', false)}</div>${table}</div></div>`;
}
const cov3 = (i) => { const c = coverage(); return i < S.count && c[i] === 'covered' && INVS[i].state === 'PENDING'; };

function receiptsView() {
  const R = [
    { n: 'Gómez, Tomás', c: '1 cuota', a: 100000, age: '3 días hábiles', tone: 'warning', by: ['neutral', 'Subido por el alumno'] },
    { n: 'Peralta, Lucía', c: '2 cuotas', a: 180000, age: '1 día hábil', tone: 'neutral', by: ['accent', 'Carga interna · Marcos Ledesma'] }
  ];
  if (S.sent) R.unshift({ n: 'Suárez, Valentina', c: S.count + (S.count === 1 ? ' cuota' : ' cuotas'), a: S.amount, age: 'Hoy', tone: 'neutral', by: ['accent', 'Carga interna · vos'], mine: true });
  const row = (r) => `<tr class="row"><td class="c-pl"><b style="font-weight:600">${r.n}</b></td><td>${r.c}</td><td class="num"><span class="amt">${money(r.a)}</span></td><td>${pill(r.tone, r.age, false)}</td><td>${pill(r.by[0], r.by[1], false)}</td><td class="c-pr num"><button class="btn outline sm" data-review="${r.mine ? 1 : 0}" aria-label="Revisar comprobante de ${r.n}">Revisar</button></td></tr>`;
  const card = (r) => `<div class="mcard"><div class="top"><b>${r.n}</b>${pill(r.tone, r.age, false)}</div><div class="bot"><span>${r.c}</span><span class="amt">${money(r.a)}</span></div><div>${pill(r.by[0], r.by[1], false)}</div><button class="btn outline sm" data-review="${r.mine ? 1 : 0}">Revisar</button></div>`;
  if (S.bandeja) return `<div class="glass empty"><div class="eico">${svg('inbox')}</div><b>No hay comprobantes pendientes</b><p>Cuando alguien cargue uno, aparece acá.</p><button class="btn outline" data-crumb="account">Cargar un comprobante</button></div>`;
  return `<div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Alumno</th><th>Cuotas</th><th class="num">Monto</th><th>Antigüedad</th><th>Origen</th><th class="c-pr"></th></tr></thead><tbody>${R.map(row).join('')}</tbody></table><div class="cards">${R.map(card).join('')}</div></div><div class="help">${svg('info')}<span>Podés revisar un comprobante que cargaste vos; queda registrado quién lo cargó y quién lo aprobó.</span></div></div>`;
}
function facturacion() {
  const rc = 2 + (S.sent ? 1 : 0);
  const t = [{ id: 'account', label: 'Estado de cuenta' }, { id: 'receipts', label: 'Comprobantes', count: S.bandeja ? null : rc }, { id: 'contact', label: 'Para contactar', count: 4 }];
  return `${tabs('mt', t, S.tab, 'tab')}<div class="tabpanel" style="margin-top:18px">${S.tab === 'account' ? accountView() : S.tab === 'receipts' ? receiptsView() : `<div class="glass empty"><b>Para contactar</b><p>Fuera del alcance de este mockup.</p></div>`}</div>`;
}
const SCREENS = [['account', 'Estado de cuenta'], ['datos', 'Formulario'], ['review', 'Revisar y confirmar'], ['result', 'Resultado'], ['receipts', 'Bandeja']];
function curScreen() { return S.view === 'form' ? S.step : S.view === 'result' ? 'result' : S.tab === 'receipts' ? 'receipts' : 'account'; }
function render() {
  const cur = curScreen();
  const title = S.view === 'form' || S.view === 'result' ? 'Cargar comprobante' : 'Facturación';
  const main = S.view === 'form' ? formView() : S.view === 'result' ? resultView() : facturacion();
  document.getElementById('app').innerHTML = `<div class="shell"><aside class="sidebar glass">${sidebarHtml(NAVS, 'facturacion')}</aside><main class="main">
  <div class="mockbar"><b>Mockup</b>${SCREENS.map(([id, l]) => `<button class="chip" data-screen="${id}" aria-pressed="${cur === id}">${l}</button>`).join('')}<span class="sep"></span>
  ${['administrativo', 'director', 'preceptor'].map(r => `<button class="chip" data-role="${r}" aria-pressed="${S.role === r}">${r[0].toUpperCase() + r.slice(1)}</button>`).join('')}
  <button class="chip" id="d-clear" aria-pressed="${S.clear}">Alumno al día</button><button class="chip" id="d-err" aria-pressed="${S.showErr}">Errores de campo</button><button class="chip" id="d-dup" aria-pressed="${S.dup}">Duplicada (409)</button><button class="chip" id="d-unk" aria-pressed="${S.unknown}">Sin confirmar (5xx)</button><button class="chip" id="d-short" aria-pressed="${S.amount < selSum()}">Monto menor</button><button class="chip" id="d-empty" aria-pressed="${S.bandeja}">Bandeja vacía</button></div>
  ${topbarHtml(title, S.view === 'account' || S.view === 'form' ? '' : '')}${main}</main></div>`;
  moveAllSliders();
}
function partial() {
  const i = document.getElementById('invs'), w = document.getElementById('cov-what');
  if (i) i.innerHTML = invoiceList();
  if (w) w.innerHTML = `<div class="section-title" style="font-size:14px;margin-bottom:8px">Qué va a pasar</div>${whatHappens()}`;
  const a = document.getElementById('sum-amt'), s = document.getElementById('sum-sub');
  if (a) a.textContent = money(S.amount);
  if (s) s.textContent = `${S.count === 1 ? '1 cuota' : S.count + ' cuotas'} · total elegido ${money(selSum())}`;
}
function go(view, step) { S.view = view; if (step) S.step = step; S.dup = false; S.sending = false; render(); window.scrollTo({ top: 0 }); }
function toReview() {
  const e = errors();
  if (Object.keys(e).length) {
    S.showErr = true; render();
    const f = document.querySelector('.field.err input, .drop.bad');
    if (f) { f.scrollIntoView({ block: 'center', behavior: 'smooth' }); if (f.focus) f.focus({ preventScroll: true }); }
    return;
  }
  if (S.dup) { render(); const a = document.querySelector('.alert'); if (a) a.scrollIntoView({ block: 'center' }); return; }
  S.showErr = false; go('form', 'review');
}
function send() {
  S.sending = true; render();
  setTimeout(() => {
    S.sending = false;
    if (S.unknown) { render(); return; }
    S.sent = true; S.bandeja = false; go('result'); toast('Comprobante cargado.');
  }, 800);
}
function fillDemo() { S.file = true; S.opnum = S.opnum || '4821937'; S.origin = S.origin || 'valentina.suarez.mp'; S.showErr = false; }
document.addEventListener('input', e => {
  const id = e.target.id;
  if (id === 'f-op') S.opnum = e.target.value;
  else if (id === 'f-origin') S.origin = e.target.value;
  else if (id === 'f-holder') S.holder = e.target.value;
  else if (id === 'f-bank') S.bank = e.target.value;
  else if (id === 'f-amount') { S.amountTouched = true; S.amount = parseFloat(e.target.value.replace(/\./g, '').replace(',', '.')) || 0; partial(); }
});
document.addEventListener('change', e => { if (e.target.id === 'file') { S.file = !!e.target.files.length; render(); } });
document.addEventListener('click', e => {
  const t = e.target; let el;
  if ((el = t.closest('[data-screen]'))) {
    const id = el.dataset.screen; S.unknown = false;
    if (id === 'account') { S.tab = 'account'; return go('account'); }
    if (id === 'receipts') { S.tab = 'receipts'; return go('account'); }
    if (id === 'result') { fillDemo(); S.sent = true; return go('result'); }
    if (id === 'review') { fillDemo(); return go('form', 'review'); }
    return go('form', 'datos');
  }
  if ((el = t.closest('[data-role]'))) { S.role = el.dataset.role; return render(); }
  if ((el = t.closest('[data-tab]'))) { S.tab = el.dataset.tab; return render(); }
  if ((el = t.closest('[data-crumb]'))) { S.tab = el.dataset.crumb === 'receipts' ? 'receipts' : 'account'; return go('account'); }
  if ((el = t.closest('[data-go]'))) { S.tab = 'receipts'; return go('account'); }
  if (t.closest('#open-form')) { S.step = 'datos'; return go('form'); }
  if ((el = t.closest('[data-pick]'))) { const n = +el.dataset.pick; S.count = (n === S.count) ? Math.max(1, n - 1) : n; if (!S.amountTouched || S.amount <= 0) S.amount = selSum(); S.dup = false; return partial(); }
  if ((el = t.closest('[data-step]'))) { S.step = el.dataset.step === 'review' ? 'review' : 'datos'; return render(); }
  if (t.closest('#to-review')) return toReview();
  if (t.closest('#send')) return send();
  if (t.closest('#add-bank')) { S.showBank = true; return render(); }
  if (t.closest('#dup-fix')) { S.dup = false; return render(); }
  if (t.closest('#d-clear')) { S.clear = !S.clear; return render(); }
  if (t.closest('#d-err')) { S.showErr = !S.showErr; if (S.view !== 'form' || S.step !== 'datos') { S.step = 'datos'; S.view = 'form'; } return render(); }
  if (t.closest('#d-dup')) { S.dup = !S.dup; if (S.dup) { fillDemo(); S.view = 'form'; S.step = 'datos'; } return render(); }
  if (t.closest('#d-unk')) { S.unknown = !S.unknown; if (S.unknown) { fillDemo(); S.view = 'form'; S.step = 'review'; } return render(); }
  if (t.closest('#d-short')) { S.amount = INVS[0].amount + 40000; S.count = 2; S.amountTouched = true; S.view = 'form'; S.step = 'datos'; return render(); }
  if (t.closest('#d-empty')) { S.bandeja = !S.bandeja; S.tab = 'receipts'; S.view = 'account'; return render(); }
  if ((el = t.closest('[data-review]'))) return toast(el.dataset.review === '1' ? 'Abre la revisión. Vas a aprobar un comprobante que cargaste vos; queda registrado.' : 'Abre la pantalla de revisión (mockup aparte).');
  if (t.closest('#theme')) { toggleTheme(); return render(); }
  if (t.closest('#burger')) { openDrawer(sidebarHtml(NAVS, 'facturacion')); return; }
  if ((el = t.closest('[data-nav]')) && !el.closest('.drawer')) return toast('Fuera del alcance de este mockup.');
});
S.amount = selSum();
render();
if (document.fonts && document.fonts.ready) document.fonts.ready.then(() => moveAllSliders());
</script>

```
