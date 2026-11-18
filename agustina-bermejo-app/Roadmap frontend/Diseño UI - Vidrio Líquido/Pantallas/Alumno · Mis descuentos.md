---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Pagos › Mis descuentos
rol: Alumno
archivo original: AlumnoMisDescuentos.html
artifact: https://claude.ai/artifact/Can4sUXoHwKDss9J3nPinA
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Alumno · Mis descuentos

Resuelve (D) del paquete de descuentos: el alumno ve sus descuentos (`GET /me/student-discounts`) y entiende por qué su cuota baja o no. La regla de D-282 (los meses perdidos no se corren) se explica en esta pantalla. Pareja de [[Gestión · Descuentos y promociones]].

## Qué muestra

- **Pagos con 2 pestañas segmented: Cuotas · Mis descuentos** (el alumno ya tiene 5 ítems de menú; esta consulta es episódica, por eso no es un ítem propio). La pestaña Cuotas es la pantalla de Pagos que ya existe y no cambia; solo suma el enlace "¿Por qué este descuento?" en el desglose de la cuota, que lleva a la tarjeta del descuento aplicado y la resalta.
- **Mis descuentos**: una línea fija con la regla ("si dos descuentos coinciden, se aplica el que más te ahorra") más tooltip con el detalle; cards en dos grupos, Vigentes e Historial. Cada card: tipo, estado (Vigente, Usado completo, Finalizado, Revocado), valor grande, a qué aplica y período, barra de avance "5 de 10" (única superficie donde se usa `ProgressBar`), meses perdidos con tooltip y nota (por ejemplo "Se aplica cuando se emita la matrícula 2027").
- Estados: con descuentos, sin descuentos (vacío con una línea de cómo se obtienen), cargando (skeleton de cards) y error con "Reintentar".
- Responsive: sidebar de 232px y hamburguesa con drawer bajo 900px; grilla de cards que pasa a una columna; sin scroll horizontal.

## Componentes a usar

`PageContainer`, `Sidebar`/`MobileMenu` del alumno, `Tabs` `segmented`, `GlassCard`, `StatusPill`, `ProgressBar` (con `label` accesible), `InfoTip`/`Tooltip`, `Skeleton`, `EmptyState`, `Button`, `AmountBreakdown` (existente: se le agrega el enlace). Sin componentes nuevos; la card de descuento es una composición local de la feature billing.

## Endpoints que consume

- `GET /me/student-discounts` (solo Alumno): tipo, valor, período, estado, cuotas aplicadas ("N de M"), meses perdidos.
  - **Falta en la respuesta**: nombre de la inscripción (hoy solo `programEnrollmentId`/`courseEnrollmentId`) y nombre de la definición. El mockup supone ambos; hay que agregarlos o resolverlos con otra llamada.
- `GET /me/invoices/{id}/price-breakdown` (ya existe): el enlace del desglose necesita el id del descuento aplicado a esa factura para resaltar la card correcta.

## Revisión ux-advisor

**Previa — aplicado:** tab dentro de Pagos y no ítem de menú (Hick); enlace desde el desglose; ProgressBar solo aquí; vocabulario único; estados cargando, vacío y error.
**Posterior — aplicado:** el enlace resalta el descuento realmente aplicado a la cuota (antes resaltaba otro); la pestaña Cuotas se declara "sin cambios" en vez de reinventar Pagos (sin segundo gradient); nombre único "Promoción de cohorte" en todas las superficies (la distinción con el contrato legacy desaparece al deprecarlo); regla visible como línea fija además del tooltip; agrupación Vigentes/Historial; `aria-label` en la barra de avance; se quitó el título redundante "Tus descuentos".
**Posterior — descartado:** ninguno.

## Preguntas abiertas para Gabriel

1. ¿Se muestra al alumno el motivo de una revocación (`revocationReason`) o solo "Dejó de aplicarse desde X"? El mockup muestra solo lo segundo.
2. ¿Se agregan al DTO el nombre de la inscripción y de la definición?
3. ¿El alumno ve el descuento individual de matrícula antes de que se emita la matrícula (como en el mockup)?

## Código fuente

```html
<title>Mis descuentos</title>
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700;800&display=swap">
<style>
/* Alumno: Pagos con tabs Cuotas y Mis descuentos. Sidebar 232px + contenido; hamburguesa bajo 900px. */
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
.mono { font-variant-numeric: tabular-nums; }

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
.hero .breakdown span b { color: var(--ink); font-variant-numeric: tabular-nums; font-weight: 600; }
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
.countdown { font-weight: 700; color: var(--warning); }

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
.paybar .sum b { font-variant-numeric: tabular-nums; font-size: 18px; }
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
  .mcard .amt { font-variant-numeric: tabular-nums; font-weight: 700; font-size: 15px; white-space: nowrap; }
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
  .tablecard.wide .mcard .amt { font-variant-numeric: tabular-nums; font-weight: 700; font-size: 15px; white-space: nowrap; }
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
.amt { font-variant-numeric: tabular-nums; font-weight: 600; white-space: nowrap; }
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
.receipt .rrow span:last-child { color: var(--ink); text-align: right; overflow-wrap: anywhere; }
.receipt .rbig { font-size: 26px; font-weight: 700; color: var(--ink); text-align: center; padding: 12px 0; }
.kv { display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 8px 16px; font-size: 13px; }
.kv dt { color: var(--ink-faint); }
.kv dd { margin: 0; font-weight: 600; }
.kv dd.mono { font-weight: 500; }
.violations { margin: 0; padding: 12px 14px 12px 32px; border-radius: 12px; background: color-mix(in oklch, var(--danger-bg) 70%, transparent); color: var(--danger); font-size: 13px; display: flex; flex-direction: column; gap: 4px; }
.violations b { color: var(--ink); }
.violations .vcode { font-size: 11px; color: var(--ink-faint); margin-left: 6px; }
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
.topic .tvals span:nth-child(even) { font-variant-numeric: tabular-nums; font-weight: 600; text-align: right; }
.topic .tnext { border-top: 1px solid var(--border); padding-top: 10px; display: flex; flex-direction: column; gap: 6px; font-size: 12.5px; }
.topic .tnext .ln { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
.cmp { display: grid; grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr) minmax(0, 1fr); gap: 10px 16px; align-items: center; font-size: 13.5px; }
.cmp .ch { font-size: 11px; font-weight: 700; letter-spacing: .07em; text-transform: uppercase; color: var(--ink-faint); }
.cmp .cv { font-variant-numeric: tabular-nums; }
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
:root { --warning-ink: oklch(40% 0.1 78); --success-ink: oklch(36% 0.09 155); }
@media (prefers-color-scheme: dark) { :root:not([data-theme='light']) { --warning-ink: oklch(82% 0.13 78); --success-ink: oklch(80% 0.14 155); } }
:root[data-theme='dark'] { --warning-ink: oklch(82% 0.13 78); --success-ink: oklch(80% 0.14 155); }
.pill.success { color: var(--success-ink); }
.pill.warning { color: var(--warning-ink); }
.shell { max-width: 1440px; margin-inline: auto; }
.amt { font-weight: 600; }
.tip { position: relative; display: inline-grid; place-items: center; width: 18px; height: 18px; border-radius: 50%; border: 0; background: var(--neutral-bg); color: var(--ink-soft); cursor: help; padding: 0; vertical-align: middle; }
.tip svg { width: 12px; height: 12px; }
.tip .tipbox { display: none; position: absolute; z-index: 30; left: 50%; bottom: calc(100% + 8px); transform: translateX(-50%); width: max-content; max-width: min(280px, 70vw); padding: 10px 12px; border-radius: 12px; background: var(--dialog-bg); border: 1px solid var(--border); box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); color: var(--ink); font-size: 12.5px; font-weight: 500; line-height: 1.45; text-align: left; letter-spacing: 0; text-transform: none; }
.tip:hover .tipbox, .tip:focus-visible .tipbox { display: block; }
.progress { height: 8px; border-radius: 100px; background: var(--neutral-bg); overflow: hidden; }
.progress > span { display: block; height: 100%; border-radius: 100px; background: linear-gradient(90deg, var(--accent), var(--accent-2)); transition: width .6s cubic-bezier(.22,1,.36,1); }
.dgrid { display: grid; grid-template-columns: repeat(auto-fill, minmax(320px, 1fr)); gap: 14px; }
.dcard { padding: 18px 20px; display: flex; flex-direction: column; gap: 12px; }
.dcard .dtop { display: flex; justify-content: space-between; align-items: flex-start; gap: 10px; }
.dcard .dtop b { font-family: var(--font-head); font-size: 16px; font-weight: 600; }
.dcard .dval { font-family: var(--font-head); font-size: 26px; font-weight: 700; letter-spacing: -.01em; }
.dcard small { color: var(--ink-faint); font-size: 12.5px; }
.dlost { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; font-size: 12.5px; color: var(--warning-ink); background: var(--warning-bg); padding: 7px 10px; border-radius: 10px; }
.dcard.off { opacity: .8; }
.vstate { display: flex; gap: 10px; align-items: flex-start; padding: 12px 14px; border-radius: 14px; font-size: 13px; line-height: 1.45; }
.vstate.neutral { background: var(--neutral-bg); color: var(--ink-soft); }
.vstate.ok { background: var(--success-bg); color: var(--ink); }
.vstate.bad { background: color-mix(in oklch, var(--danger-bg) 70%, transparent); color: var(--ink); }
.vstate.stale { background: var(--warning-bg); color: var(--ink); }
.vstate svg { width: 18px; height: 18px; flex-shrink: 0; margin-top: 1px; }
.vstate.ok svg { color: var(--success); } .vstate.bad svg { color: var(--danger); } .vstate.stale svg { color: var(--warning); }
.vstate ul { margin: 4px 0 0; padding-left: 18px; display: flex; flex-direction: column; gap: 3px; }
.ferr { color: var(--danger); font-size: 12px; font-weight: 600; }
.input.bad { border-color: var(--danger); }
.input:disabled, .select:disabled { opacity: .55; cursor: not-allowed; }
.ctrl-sm { width: 100%; }
.ptable-benefits { display: flex; flex-direction: column; gap: 4px; }
.ptable-benefits span { font-size: 13px; }
.ptable-benefits small { color: var(--ink-faint); }
.positive { background: var(--success-bg); color: var(--ink); border-radius: 14px; padding: 18px; display: flex; gap: 12px; align-items: center; font-size: 13.5px; }
.positive svg { width: 22px; height: 22px; color: var(--success); flex-shrink: 0; }
.devcard { padding: 14px 18px; font-size: 12.5px; color: var(--ink-soft); }
.devcard summary { cursor: pointer; font-weight: 700; color: var(--ink); font-size: 13px; }
.devcard table { font-size: 12.5px; margin-top: 10px; }
.devcard td, .devcard th { padding: 6px 10px; border-bottom: 1px solid var(--border); text-align: left; vertical-align: top; }
.devcard th { font-size: 10.5px; text-transform: uppercase; letter-spacing: .07em; color: var(--ink-faint); position: static; background: none; }
.gap { color: var(--warning-ink); font-weight: 700; }
.seg-mobile { display: none; }
@media (max-width: 640px) { .seg-mobile { display: block; } .thide-m { display: none; } }
.legajo-head { display: flex; align-items: center; gap: 12px; flex-wrap: wrap; }
.legajo-head h2 { margin: 0; font-family: var(--font-head); font-size: 20px; }
.enr-select { display: flex; gap: 10px; align-items: center; flex-wrap: wrap; }
.block-title { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
.hover-chev td { cursor: pointer; }
.subd { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 18px; padding-top: 10px; }
.subd h4 { margin: 0 0 6px; font-size: 11px; text-transform: uppercase; letter-spacing: .07em; color: var(--ink-faint); }
.subd ul { margin: 0; padding: 0; list-style: none; display: flex; flex-direction: column; gap: 4px; font-size: 13px; }
.tablecard .tscroll { overflow-x: auto; }
@media (max-width: 640px) { .tablecard table.hide-m { display: none; } }
.cardsm { display: none; }
@media (max-width: 640px) { .cardsm { display: flex; flex-direction: column; } .cardsm .mcard { padding: 14px 16px; border-bottom: 1px solid var(--border); display: flex; flex-direction: column; gap: 8px; } .cardsm .mcard:last-child { border-bottom: 0; } .cardsm .top { display: flex; justify-content: space-between; gap: 10px; align-items: flex-start; } .cardsm .bot { display: flex; justify-content: space-between; gap: 10px; align-items: center; flex-wrap: wrap; font-size: 12.5px; color: var(--ink-faint); } }

.tip.open .tipbox { display: block; }
button.link[data-act] { font-family: inherit; font-size: inherit; }
</style>
<div class="shell"><aside class="sidebar glass" id="sidebar"></aside><main class="main" id="main"></main></div><div id="overlay"></div>
<script>
const ICONS = {
  home: '<path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/>',
  book: '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V3H6.5A2.5 2.5 0 0 0 4 5.5z"/><path d="M4 19.5A2.5 2.5 0 0 0 6.5 22H20v-5"/>',
  cap: '<path d="M22 10L12 5 2 10l10 5 10-5z"/><path d="M6 12v5c3 2 9 2 12 0v-5"/>',
  card: '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="M3 10h18M7 15h3"/>',
  gear: '<circle cx="12" cy="12" r="3"/><path d="M12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6L7 7M17 17l1.4 1.4M5.6 18.4L7 17M17 7l1.4-1.4"/>',
  out: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/>',
  bell: '<path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
  moon: '<path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/>',
  menu: '<path d="M4 6h16M4 12h16M4 18h16"/>',
  info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  check: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16 10"/>',
  x: '<circle cx="12" cy="12" r="9"/><path d="M9 9l6 6M15 9l-6 6"/>',
  warn: '<path d="M12 3l9.5 17h-19z"/><path d="M12 10v4M12 17h.01"/>',
  gift: '<rect x="3" y="8" width="18" height="4" rx="1"/><path d="M5 12v8h14v-8M12 8v12M12 8c-2 0-4-1-4-2.5S9.5 3 12 8c2.5-5 4-3.5 4-2.5S14 8 12 8z"/>'
};
const svg = (n, extra = '') => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" ${extra}>${ICONS[n]}</svg>`;
const money = (n) => '$' + Math.abs(n).toLocaleString('es-AR', { maximumFractionDigits: 0 });
const pill = (tone, label, dot = true) => `<span class="pill ${tone}">${dot ? '<span class="dot"></span>' : ''}${label}</span>`;
const tip = (text) => `<button type="button" class="tip" aria-label="Más información">${svg('info')}<span class="tipbox" role="tooltip">${text}</span></button>`;
const $ = (s) => document.querySelector(s);
const isDark = () => document.documentElement.dataset.theme === 'dark' || (!document.documentElement.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);

const MY = [
  { id: 1, kind: 'Beca', enr: 'Enfermería · carrera', value: '15 %', applies: 'Cuotas mensuales', range: 'mar 2026 – dic 2026', applied: 5, total: 10, unit: 'cuotas', status: 'ACTIVE', lost: ['ago 2026', 'sep 2026', 'oct 2026'], note: '' },
  { id: 4, kind: 'Promoción de cohorte', enr: 'Primeros Auxilios · curso', value: '10 %', applies: 'Cuotas mensuales', range: 'oct 2026 – nov 2026', applied: 1, total: 2, unit: 'cuotas', status: 'ACTIVE', lost: [], note: '' },
  { id: 3, kind: 'Descuento individual', enr: 'Enfermería · carrera', value: '$50.000', applies: 'Matrícula 2027', range: 'Año lectivo 2027', applied: 0, total: 1, unit: 'matrícula', status: 'ACTIVE', lost: [], note: 'Se aplica cuando se emita la matrícula 2027.' },
  { id: 2, kind: 'Promoción de cohorte', enr: 'Enfermería · carrera', value: '20 %', applies: 'Cuotas mensuales', range: 'ago 2026 – oct 2026', applied: 3, total: 3, unit: 'cuotas', status: 'EXHAUSTED', lost: [], note: '' },
  { id: 5, kind: 'Descuento individual', enr: 'Enfermería · carrera', value: '$20.000', applies: 'Cuotas mensuales', range: 'mar 2026 – oct 2026', applied: 3, total: 8, unit: 'cuotas', status: 'REVOKED', lost: [], note: 'Dejó de aplicarse desde junio 2026.' }
];
const ST = { ACTIVE: ['success', 'Vigente'], EXHAUSTED: ['neutral', 'Usado completo'], ENDED: ['neutral', 'Finalizado'], REVOKED: ['danger', 'Revocado'] };
const state = { tab: 'discounts', data: 'data', drawer: false, hl: 0 };
const NAVI = [['home', 'Inicio'], ['book', 'Mis cursos'], ['cap', 'Mis carreras'], ['card', 'Pagos', true], ['gear', 'Opciones']];

function sidebar() {
  return `<div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b></div><nav class="nav" aria-label="Principal">${NAVI.map(([i, l, a]) => `<button class="navitem ${a ? 'active' : ''}" ${a ? 'aria-current="page"' : ''} data-act="toast" data-val="Esa pantalla no cambia en este diseño">${svg(i)}<span>${l}</span></button>`).join('')}</nav><div class="spacer"></div><button class="navitem">${svg('out')}<span>Cerrar sesión</span></button>`;
}
function topbar() {
  return `<div class="topbar"><button class="iconbtn burger" data-act="drawer" aria-label="Abrir menú">${svg('menu')}</button><div class="grow"><h1>Pagos</h1><div class="sub">Tus cuotas y los descuentos que se te aplican</div></div><button class="iconbtn" aria-label="Notificaciones">${svg('bell')}</button><button class="iconbtn" data-act="theme" aria-label="Cambiar tema">${svg(isDark() ? 'sun' : 'moon')}</button></div>`;
}
const chip = (act, val, label, on) => `<button class="chip" data-act="${act}" data-val="${val}" aria-pressed="${on}">${label}</button>`;
function mockbar() { return `<div class="mockbar"><b>Mockup</b><span>Datos</span>${[['data', 'Con descuentos'], ['empty', 'Sin descuentos'], ['loading', 'Cargando'], ['error', 'Error']].map(([k, l]) => chip('data', k, l, state.data === k)).join('')}</div>`; }
function tabsHtml() {
  return `<div class="tabs" id="pg-tabs" role="tablist"><span class="slider" id="pg-tabs-s"></span>${[['quotas', 'Cuotas'], ['discounts', 'Mis descuentos']].map(([id, l]) => `<button role="tab" aria-selected="${state.tab === id}" data-tab="${id}">${l}</button>`).join('')}</div>`;
}
function moveSliders() { const t = $('#pg-tabs'), s = $('#pg-tabs-s'); if (!t || !s) return; const a = t.querySelector('[aria-selected="true"]'); s.style.width = a.offsetWidth + 'px'; s.style.transform = `translateX(${a.offsetLeft}px)`; }

function quotasTab() {
  return `<div class="glass panel"><div class="row-between"><div><h2>Cuota de octubre 2026</h2><small class="hint">Enfermería · vence el 10/11/2026</small></div>${pill('warning', 'Pendiente')}</div>
  <div class="sumlist"><div class="sumrow"><span>Cuota mensual</span><span>${money(550000)}</span></div>
  <div class="sumrow"><span>Promoción de cohorte 20 % <small>Cuota 3 de 3</small></span><span style="color:var(--success)">−${money(110000)}</span></div></div>
  <div class="sumtot"><span>Total a pagar</span><span>${money(440000)}</span></div>
  <div><button class="link" data-act="why" data-val="2">¿Por qué este descuento?</button></div></div>
  <div class="notice neutral">Esta pestaña es la pantalla de Pagos que ya existe y no cambia. Solo se suma el enlace "¿Por qué este descuento?" en el desglose de la cuota.</div>`;
}
function dcard(d) {
  const st = ST[d.status], off = d.status !== 'ACTIVE', pct = Math.round(d.applied / d.total * 100);
  return `<article class="glass dcard ${off ? 'off' : ''}" ${state.hl === d.id ? 'style="outline:2px solid var(--accent);outline-offset:-2px"' : ''}>
    <div class="dtop"><div><b>${d.kind}</b><br><small>${d.enr}</small></div>${pill(st[0], st[1])}</div>
    <div><div class="dval">${d.value} <span style="font-size:14px;font-weight:600;color:var(--ink-soft)">de descuento</span></div><small>${d.applies} · ${d.range}</small></div>
    ${d.total > 1 || d.applied ? `<div><div class="row-between" style="margin-bottom:6px"><small>${d.unit === 'matrícula' ? 'Matrícula' : 'Cuotas con descuento'}</small><b style="font-size:13px">${d.applied} de ${d.total}</b></div><div class="progress" role="progressbar" aria-label="${d.unit === 'matrícula' ? 'Matrícula' : 'Cuotas con descuento'}: ${d.applied} de ${d.total}" aria-valuenow="${pct}" aria-valuemin="0" aria-valuemax="100"><span style="width:${pct}%"></span></div></div>` : ''}
    ${d.lost.length ? `<div class="dlost"><span>${d.lost.length} meses perdidos: ${d.lost.join(', ')}</span>${tip('En esos meses otro descuento te ahorraba más y se aplicó ese. Un mes perdido no se corre al siguiente.')}</div>` : ''}
    ${d.note ? `<small>${d.note}</small>` : ''}</article>`;
}
function discountsTab() {
  if (state.data === 'loading') return `<div class="dgrid">${[1, 2, 3].map(() => `<div class="glass dcard"><div class="skel" style="width:60%"></div><div class="skel" style="height:28px;width:40%"></div><div class="skel"></div></div>`).join('')}</div>`;
  if (state.data === 'error') return `<div class="glass"><div class="empty"><div class="eico" style="background:var(--neutral-bg);color:var(--ink-faint)">${svg('warn')}</div><b>No pudimos cargar tus descuentos</b><p>Revisá tu conexión e intentá de nuevo.</p><button class="btn outline sm" data-act="data" data-val="data">Reintentar</button></div></div>`;
  if (state.data === 'empty') return `<div class="glass"><div class="empty"><div class="eico" style="background:var(--neutral-bg);color:var(--ink-faint)">${svg('gift')}</div><b>No tenés descuentos</b><p>Cuando te otorguen una beca o te inscribas con una promoción, la vas a ver acá.</p></div></div>`;
  const live = MY.filter(d => d.status === 'ACTIVE'), past = MY.filter(d => d.status !== 'ACTIVE');
  return `<div class="row-between" style="gap:8px"><span class="hint">Si dos descuentos coinciden, se aplica el que más te ahorra.</span>${tip('Los descuentos no se suman. En cada cuota se aplica el que deja el menor precio. Si en un mes gana otro, ese mes se pierde y no se corre al siguiente.')}</div>
  <h2 class="section-title">Vigentes</h2><div class="dgrid">${live.map(dcard).join('')}</div>
  ${past.length ? `<h2 class="section-title">Historial</h2><div class="dgrid">${past.map(dcard).join('')}</div>` : ''}`;
}
function devCard() {
  const rows = [['GET /me/student-discounts', 'Solo Alumno', 'Devuelve tipo, valor, período, estado, cuotas aplicadas ("N de M") y meses perdidos. <span class="gap">Falta en la respuesta</span>: nombre de la inscripción (hoy solo trae el id) y nombre de la definición. ¿Mostrar el motivo de una revocación al alumno?'], ['GET /me/invoices/{id}/price-breakdown', 'Alumno', 'Ya existe (pantalla de pago). Se le suma el enlace "¿Por qué este descuento?".']];
  return `<details class="glass devcard" open><summary>Endpoints que consume esta pantalla</summary><div class="tscroll"><table style="min-width:560px"><thead><tr><th>Endpoint</th><th>Rol</th><th>Nota</th></tr></thead><tbody>${rows.map(r => `<tr>${r.map(c => `<td>${c}</td>`).join('')}</tr>`).join('')}</tbody></table></div></details>`;
}
function toast(msg) { document.querySelectorAll('.toast').forEach(t => t.remove()); const el = document.createElement('div'); el.className = 'toast'; el.setAttribute('role', 'status'); el.innerHTML = svg('check') + `<span>${msg}</span>`; document.body.appendChild(el); setTimeout(() => el.remove(), 3500); }
function render() {
  $('#sidebar').innerHTML = sidebar();
  $('#main').innerHTML = `${topbar()}${mockbar()}<div>${tabsHtml()}</div><div class="tabpanel stack">${state.tab === 'quotas' ? quotasTab() : discountsTab()}</div>${devCard()}`;
  $('#overlay').innerHTML = state.drawer ? `<div class="drawer-bg" data-act="drawer"></div><aside class="drawer">${sidebar()}</aside>` : '';
  requestAnimationFrame(moveSliders);
}
document.addEventListener('click', (e) => {
  const t = e.target.closest('[data-tab]'); if (t) { state.tab = t.dataset.tab; state.hl = 0; return render(); }
  const a = e.target.closest('[data-act]'); if (!a) return; const v = a.dataset.val;
  if (a.dataset.act === 'theme') { document.documentElement.dataset.theme = isDark() ? 'light' : 'dark'; return render(); }
  if (a.dataset.act === 'drawer') { state.drawer = !state.drawer; return render(); }
  if (a.dataset.act === 'data') { state.data = v; state.tab = 'discounts'; return render(); }
  if (a.dataset.act === 'toast') { state.drawer = false; render(); return toast(v); }
  if (a.dataset.act === 'why') { state.tab = 'discounts'; state.hl = +v; return render(); }
});
window.addEventListener('resize', moveSliders);
render();

document.addEventListener('click', (e) => {
  const t = e.target.closest('.tip');
  document.querySelectorAll('.tip.open').forEach(x => { if (x !== t) x.classList.remove('open'); });
  if (t) t.classList.toggle('open');
});
if (document.fonts && document.fonts.ready) document.fonts.ready.then(moveSliders);
</script>

```
