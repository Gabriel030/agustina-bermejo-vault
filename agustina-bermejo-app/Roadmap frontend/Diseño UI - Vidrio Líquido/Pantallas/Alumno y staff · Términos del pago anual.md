---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Pagos · Pedir el año completo / Términos del pago anual / Ajustes del instituto
rol: Alumno, Administrativo, Director
archivo original: TerminosPagoAnual.html
artifact: https://claude.ai/artifact/DnYEWRx8NWyTr32gQbSza4
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (7-nov, el usuario aceptó las propuestas: Director edita el texto con versiones; baja por mora o expulsión no devuelve, a confirmar con revisión legal; cancelación institucional: reintegro proporcional, a validar con abogado; versión nueva rige al publicar con aviso a pedidos abiertos)
---

# Alumno y staff · Términos del pago anual

Aclaración del 7-nov a D-236: el alumno no ve la condición en la pantalla; marca una casilla cuyo enlace lleva a la página de términos. Cada aceptación guarda quién, cuándo y la versión. Extiende el mockup aprobado [[Alumno y staff · Pago anual a demanda]] (Artifact v5).

## Qué muestra (barra Mockup, Texto y Página)

- **Alumno · Pedir el año**: la casilla reemplaza al panel con texto. «Acepto los términos y condiciones del pago anual» con el enlace en pestaña nueva y la versión visible. El botón `gradient` queda `aria-disabled` hasta marcar; el motivo se ve junto a la casilla y la barra sigue diciendo «Ahora no pagás nada». Chip «Cambia mientras pide»: si se publica otra versión antes de confirmar, aviso en la pantalla, casilla desmarcada y enlace a la nueva.
- **Alumno / Staff · Términos y condiciones**: ruta propia; pill Vigente o Reemplazada, versión y fecha de vigencia, texto con títulos, «Volver» `outline`, estados cargando (Skeleton) y error (EmptyState con «Reintentar»). Una versión vieja muestra un aviso y el enlace a la vigente.
- **Fichas**: «Aceptó los términos v1 el 02/02/2027, 10:00» (con nombre en la vista de staff); «v1» enlaza a esa versión exacta aunque haya una v2.
- **Director · Administrar términos** (Ajustes del instituto): decisión aprobada el 7-nov. Paso 1 editar con Vista previa; paso 2 cuadro Hoy / Nuevo / Diferencia (versión, vigencia, palabras, secciones, pedidos abiertos afectados, aceptaciones que conservan su versión) y «Publicar nueva versión»; historial de versiones con pills Vigente/Reemplazada.

## Texto v1 (borrador, sujeto a revisión legal)

Secciones: condición de no devolución (texto del pedido del usuario), baja por cualquier causa (voluntaria, por mora o expulsión: no devuelve; borrador), cursos de pago único, **cancelación de la carrera o la comisión por la institución: SIN DEFINIR, pendiente de revisión legal** (marcador visible, no se inventa el texto), mi aceptación.

## Preguntas abiertas

1. Baja por mora o expulsión: borrador dice que tampoco devuelve. Pendiente de revisión legal.
2. Cancelación de la carrera o la comisión por la institución: sin definir. Recomendación: reintegro proporcional, a validar con abogado. El marcador no debería poder publicarse en una versión final: el paso 2 avisa «1 sección sin definir».
3. Vigencia de una versión nueva: el mockup rige al publicar. Recomendación: mantener, con aviso a los pedidos abiertos.
4. Pendiente de definir: enlace «Ver aceptaciones» desde el historial (hoy solo el número).

## Componentes a usar

`PageContainer`, `GlassCard`, `Stepper`, `StatusPill`, `Button` (`gradient` único por vista, `outline`), `Checkbox`, `Textarea`, `Tabs` `segmented`, `Skeleton`, `EmptyState`, `Breadcrumb`, `Table` (`VersionHistory` de recordatorios para el historial), `toast`, `Sidebar`/`MobileMenu`.
**Componentes nuevos a crear:** fila de aceptación (`TermsAcceptanceRow`: casilla, enlace externo, versión); `TermsDocument` (render de `## ` y marcador pendiente, sin librería de markdown).

## Revisión ux-advisor

Incorporado: enlace fuera del label del checkbox (y `aria-label` en el input); motivo visible con `aria-describedby` en el botón; «Ahora no pagás nada» se conserva en la barra; aviso en pantalla ante cambio de versión (409 en el producto, mandar `termsVersionId` en el POST); aceptación guarda la versión mostrada; cambio de configuración en 2 pasos con Hoy/Nuevo/Diferencia en vez de Dialog; Vista previa; pills Vigente/Reemplazada; nombre del aceptante en la ficha de staff; cuadro con secciones cambiadas y pedidos abiertos afectados; aviso de sección sin definir; copy según origen en versión vieja.
Descartado: Dialog de lectura en lugar de pestaña nueva (el usuario pidió otra página); mostrar el motivo solo tras el clic (el usuario pidió motivo visible); omitir la sección sin definir (el usuario pidió un marcador visible).
Diferido a la implementación: variante standalone en pestaña nueva (sin migas de retorno, «Cerrar esta pestaña» si hay `window.opener`) y ruta con permalink por versión; mover el foco al aviso tras el cambio de versión; «Volver» solo con historial.

## Código fuente

```html
<meta charset="utf-8">
<title>Pago anual · Términos</title>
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
.btn svg { width: 16px; height: 16px; flex-shrink: 0; }
.btn.sm svg, .btn.xs svg { width: 14px; height: 14px; }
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
.hero .breakdown span b { color: var(--ink); font-family: var(--font-body); font-variant-numeric: tabular-nums; font-weight: 600; }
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
.paybar .sum b { font-family: var(--font-body); font-variant-numeric: tabular-nums; font-size: 18px; }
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
  .mcard .amt { font-family: var(--font-body); font-variant-numeric: tabular-nums; font-weight: 700; font-size: 15px; white-space: nowrap; }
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
  .tablecard.wide .mcard .amt { font-family: var(--font-body); font-variant-numeric: tabular-nums; font-weight: 700; font-size: 15px; white-space: nowrap; }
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
.amt { font-family: var(--font-body); font-variant-numeric: tabular-nums; font-weight: 600; white-space: nowrap; }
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
.receipt .rrow span:last-child { font-family: var(--font-body); color: var(--ink); text-align: right; overflow-wrap: anywhere; }
.receipt .rbig { font-family: var(--font-body); font-size: 26px; font-weight: 700; color: var(--ink); text-align: center; padding: 12px 0; }
.kv { display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 8px 16px; font-size: 13px; }
.kv dt { color: var(--ink-faint); }
.kv dd { margin: 0; font-weight: 600; }
.kv dd.mono { font-weight: 500; }
.violations { margin: 0; padding: 12px 14px 12px 32px; border-radius: 12px; background: color-mix(in oklch, var(--danger-bg) 70%, transparent); color: var(--danger); font-size: 13px; display: flex; flex-direction: column; gap: 4px; }
.violations b { color: var(--ink); }
.violations .vcode { font-family: var(--font-body); font-size: 11px; color: var(--ink-faint); margin-left: 6px; }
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
.topic .tvals span:nth-child(even) { font-family: var(--font-body); font-variant-numeric: tabular-nums; font-weight: 600; text-align: right; }
.topic .tnext { border-top: 1px solid var(--border); padding-top: 10px; display: flex; flex-direction: column; gap: 6px; font-size: 12.5px; }
.topic .tnext .ln { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
.cmp { display: grid; grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr) minmax(0, 1fr); gap: 10px 16px; align-items: center; font-size: 13.5px; }
.cmp .ch { font-size: 11px; font-weight: 700; letter-spacing: .07em; text-transform: uppercase; color: var(--ink-faint); }
.cmp .cv { font-family: var(--font-body); font-variant-numeric: tabular-nums; }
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
.stepper .st.done { color: var(--success); }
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

.countdown { font-family: var(--font-body); font-variant-numeric: tabular-nums; }
.offer { padding: 20px 24px; display: flex; gap: 18px; align-items: center; flex-wrap: wrap; }
.offer .ico { width: 46px; height: 46px; border-radius: 14px; background: var(--accent-soft); color: var(--accent); display: grid; place-items: center; flex-shrink: 0; align-self: flex-start; }
.offer .ico.warning { background: var(--warning-bg); color: var(--warning); }
.offer .ico.success { background: var(--success-bg); color: var(--success); }
.offer .ico.danger { background: var(--danger-bg); color: var(--danger); }
.offer .ico.neutral { background: var(--neutral-bg); color: var(--ink-faint); }
.offer .ico svg { width: 22px; height: 22px; }
.ofr { flex: 1; min-width: 240px; display: flex; flex-direction: column; gap: 8px; align-items: flex-start; }
.label { font-size: 11px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.label.sml { font-size: 10.5px; }
.bigline { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 14px; }
.bignum { font-family: var(--font-head); font-weight: 700; font-size: 32px; letter-spacing: -0.02em; font-variant-numeric: tabular-nums; }
.bignum.xl { font-size: 40px; }
.was { color: var(--ink-faint); font-size: 15px; font-variant-numeric: tabular-nums; }
.ometa { display: flex; align-items: center; gap: 8px; color: var(--ink-soft); font-size: 13px; flex-wrap: nowrap; }
.ometa > span:not(.tip) { min-width: 0; flex: 1 1 auto; }
.ometa .tip { flex-shrink: 0; }
.ometa svg { width: 15px; height: 15px; flex-shrink: 0; }
.ometa.soon { padding: 10px 12px; border-radius: 12px; background: var(--neutral-bg); color: var(--ink-soft); }
.cuotas { width: 100%; max-width: 520px; display: flex; flex-direction: column; font-size: 13px; border: 1px solid var(--border); border-radius: 14px; overflow: hidden; background: var(--surface); }
.crow { display: grid; grid-template-columns: minmax(0, 1.4fr) repeat(3, minmax(0, 1fr)); gap: 8px; padding: 8px 12px; border-bottom: 1px solid var(--border); }
.crow:last-child { border-bottom: 0; }
.crow.chead { font-size: 10.5px; text-transform: uppercase; letter-spacing: .07em; color: var(--ink-faint); font-weight: 700; }
.crow.ctot { font-weight: 700; background: color-mix(in oklch, var(--neutral-bg) 50%, transparent); }
.crow .minus { color: var(--success); }
.crow .num { text-align: right; }
.termcheck { display: grid; grid-template-columns: 20px minmax(0, 1fr); gap: 12px; align-items: start; padding: 14px; border-radius: 14px; border: 1px solid var(--border); background: var(--surface); font-size: 14px; line-height: 1.5; cursor: pointer; }
.termcheck.err { border-color: var(--danger); }
.termcheck .check { margin-top: 3px; }
.mocknote { align-self: flex-start; border: 1px dashed var(--border); border-radius: 10px; padding: 5px 10px; font-size: 11.5px; color: var(--ink-faint); }
.field.err .input { border-color: var(--danger); }
.field.err .reason, .reason { color: var(--danger); }
.annual-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(190px, 1fr)); gap: 12px; padding: 12px 20px; }
.glass-flat { background: color-mix(in oklch, var(--neutral-bg) 45%, transparent); border-radius: 16px; }
.annual-meta { padding: 4px 20px 16px; }
.termsbox { margin-top: 10px; padding: 12px 14px; border-radius: 12px; background: var(--neutral-bg); color: var(--ink-soft); font-size: 13px; line-height: 1.5; }
.stack > .section-title { margin-top: 4px; }
.paybar .btn[aria-disabled='true'] { opacity: .5; cursor: not-allowed; }
.pay-grid .panel .bigline { margin-bottom: 2px; }
.status-hero b { font-variant-numeric: tabular-nums; }
.fpop { right: 0; }
@media (max-width: 640px) { .bignum { font-size: 28px; } .bignum.xl { font-size: 34px; } .offer { padding: 18px; } .offer > .btn { width: 100%; } .crow { grid-template-columns: minmax(0, 1.3fr) repeat(3, minmax(0, 1fr)); padding: 8px; font-size: 12px; } .tabs { max-width: 100%; } }
@media (prefers-reduced-motion: reduce) { * { animation: none !important; transition: none !important; } }

.stepper .st.fail { color: var(--danger); border-color: var(--danger); }
.stepper .st.fail i { background: var(--danger-bg); color: var(--danger); }
.bank .mono { font-family: var(--font-mono); }
@media (max-width: 640px) { .crow { grid-template-columns: minmax(0, 1fr) auto; } .crow > :not(:first-child):not(:last-child) { display: none; } }

.drawer-user { display: flex; flex-direction: column; gap: 2px; padding: 12px 14px; margin-bottom: 4px; border-top: 1px solid var(--border); }
.drawer-user small { color: var(--ink-faint); }
.paybar .sum { transition: none; }

.termrow { display: grid; grid-template-columns: 20px minmax(0, 1fr); gap: 12px; align-items: start; padding: 14px; border-radius: 14px; border: 1px solid var(--border); background: var(--surface); font-size: 14px; line-height: 1.6; }
.termrow.err { border-color: var(--danger); }
.termrow .check { margin-top: 4px; }
.termrow label { cursor: pointer; }
.termrow small { display: block; color: var(--ink-faint); font-size: 12px; line-height: 1.4; }
.extlink { color: var(--accent); font-weight: 600; text-decoration: underline; text-underline-offset: 3px; display: inline-flex; gap: 4px; align-items: center; min-height: 32px; }
.extlink svg { width: 13px; height: 13px; }
.extlink:hover { color: var(--ink); }
.reasonline { display: flex; gap: 6px; align-items: center; color: var(--ink-faint); font-size: 12.5px; }
.reasonline svg { width: 14px; height: 14px; flex-shrink: 0; }
.reasonline.err { color: var(--danger); }
.tdoc h3 { font-family: var(--font-head); font-size: 15px; margin: 20px 0 6px; font-weight: 600; }
.tdoc h3:first-child { margin-top: 0; }
.tdoc p { margin: 0; color: var(--ink-soft); font-size: 14px; line-height: 1.65; max-width: 68ch; }
.tdoc .notice { margin-top: 4px; }
.vhead { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
.vhead small { color: var(--ink-faint); font-size: 12.5px; }
.diff { width: 100%; border-collapse: collapse; font-size: 13px; }
.diff th { text-align: left; font-size: 11px; text-transform: uppercase; letter-spacing: .06em; color: var(--ink-faint); padding: 8px 10px; border-bottom: 1px solid var(--border); }
.diff td { padding: 10px; border-bottom: 1px solid var(--border); vertical-align: top; }
.diff td:first-child { color: var(--ink-faint); }
.diff td.new { font-weight: 700; }
@media (max-width: 720px) { .diff thead { display: none; } .diff tr { display: block; padding: 10px 0; border-bottom: 1px solid var(--border); } .diff td { display: block; border: 0; padding: 2px 0; } .diff td:first-child { font-size: 11px; text-transform: uppercase; letter-spacing: .06em; } .diff td[data-l]::before { content: attr(data-l) ' · '; color: var(--ink-faint); font-weight: 500; } }
.actions { display: flex; gap: 10px; justify-content: space-between; flex-wrap: wrap; }
@media (max-width: 720px) { .actions .btn { flex: 1 1 100%; } }
</style>
<div id="app"></div>
<script>
const ICONS = {
  ext: '<path d="M15 3h6v6"/><path d="M10 14 21 3"/><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/>',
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
function sidebarHtml(items, activeId, counts = {}, drawer = false) {
  const list = items.map(i => i.group ? `<div class="navgroup">${i.group}</div>` : `<button class="navitem ${i.id === activeId ? 'active' : ''}" data-nav="${i.id}" ${i.id === activeId ? 'aria-current="page"' : ''}>${svg(i.icon)}<span>${i.label}</span>${i.pill ? `<span class="tag acc" style="margin-left:auto">${i.pill}</span>` : ''}${counts[i.id] ? `<span class="ncount">${counts[i.id]}</span>` : ''}</button>`).join('');
  const who = isStaff() ? USER[S.screen[0] === 'd' || (isTerms() && S.termsBack === 'd-terminos') ? 'director' : S.staffRole] : 'Valentina Suárez';
  return `<div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b>${drawer ? `<button class="iconbtn drawer-close" aria-label="Cerrar menú" style="margin-left:auto">${svg('x')}</button>` : ''}</div><nav class="nav" aria-label="Principal">${list}</nav><div class="spacer"></div>${drawer ? `<div class="drawer-user"><b>${who}</b><small>${isStaff() ? 'Personal' : 'Alumna'}</small></div>` : ''}<button class="navitem">${svg('out')}<span>Cerrar sesión</span></button>`;
}
function topbarHtml(title, sub) {
  return `<div class="topbar"><button class="iconbtn burger" id="burger" aria-label="Abrir menú">${svg('menu')}</button><div class="grow"><h1>${title}</h1>${sub ? `<div class="sub">${sub}</div>` : ''}</div><button class="iconbtn" aria-label="Notificaciones">${svg('bell')}<span class="badge">2</span></button><button class="iconbtn" id="theme" aria-label="Cambiar tema">${svg(isDark() ? 'sun' : 'moon')}</button></div>`;
}
function openDrawer(html) {
  const bg = document.createElement('div'); bg.className = 'drawer-bg';
  const d = document.createElement('div'); d.className = 'drawer glass'; d.innerHTML = html;
  bg.addEventListener('click', () => { bg.remove(); d.remove(); });
  d.addEventListener('click', e => { if (e.target.closest('[data-nav], .drawer-close')) { bg.remove(); d.remove(); } });
  d.setAttribute('role', 'dialog'); d.setAttribute('aria-modal', 'true'); d.setAttribute('aria-label', 'Menú');
  const cb = d.querySelector('.drawer-close'); if (cb) cb.focus();
  document.body.append(bg, d);
  return d;
}
function closeOverlays() { document.querySelectorAll('.sheet, .sheet-bg, .dlg-bg, .drawer, .drawer-bg').forEach(n => n.remove()); }
document.addEventListener('keydown', e => { if (e.key === 'Escape') { closeOverlays(); document.querySelectorAll('.fpop').forEach(n => n.remove()); } });
document.addEventListener('click', e => {
  if (e.target.closest('.tip')) { const t = e.target.closest('.tip'); document.querySelectorAll('.tip.open').forEach(x => x !== t && x.classList.remove('open')); t.classList.toggle('open'); return; }
  document.querySelectorAll('.tip.open').forEach(x => x.classList.remove('open'));
});
addEventListener('resize', moveAllSliders);
addEventListener('load', () => { moveAllSliders(); setTimeout(moveAllSliders, 300); });

const NAVA = [
  { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'cursos', label: 'Mis cursos', icon: 'book' },
  { id: 'carreras', label: 'Mis carreras', icon: 'cap' }, { id: 'pagos', label: 'Pagos', icon: 'wallet' },
  { id: 'catalogo', label: 'Catálogo', icon: 'layers' }, { id: 'opciones', label: 'Opciones', icon: 'sliders' }
];
const NAVD_EXTRA = { id: 'ajustes', label: 'Ajustes del instituto', icon: 'sliders' };
const NAVS = [
  { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'alumnos', label: 'Alumnos', icon: 'users' },
  { id: 'personal', label: 'Personal', icon: 'usercog' }, { id: 'facturacion', label: 'Facturación', icon: 'receipt' },
  { id: 'financiero', label: 'Financiero', icon: 'chart' }, { id: 'constancias', label: 'Constancias', icon: 'file' },
  { id: 'asistencia', label: 'Solicitudes de asistencia', icon: 'calcheck' }, { id: 'gestion', label: 'Gestión académica', icon: 'cap' }
];
const MONTHS = ['Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];
const PRICE = 80000, DISC = 8000, DEADLINE_TXT = '04/02/2027 a las 10:00', REQUEST_BY = '10/02/2027';
const USER = { administrativo: 'Marcos Ledesma', director: 'Inés Carbone', preceptor: 'Lucas Ferrero' };
const T1 = [
  '## Condición de no devolución',
  'Si me doy de baja o egreso antes de diciembre, no se me devuelve ni acredita nada del año que pagué por adelantado: es un beneficio que ya usé.',
  '## Baja por cualquier causa',
  'Vale para toda baja, sea voluntaria, por mora o por expulsión.',
  '## Cursos de pago único',
  'En los cursos de pago único rige lo mismo con las cuotas pagadas.',
  '## Si la institución cancela la carrera o la comisión',
  '[[SIN DEFINIR · pendiente de revisión legal]]',
  '## Mi aceptación',
  'Acepto esta condición y queda registrada con mi nombre, la fecha y la versión del texto.'
].join('\n');
const T2 = T1.replace('antes de diciembre,', 'antes de diciembre de 2027,');
const V1 = { v: 'v1', from: '10/01/2027', by: 'Inés Carbone', acc: 12, text: T1 };
const V2 = { v: 'v2', from: '03/02/2027', by: 'Inés Carbone', acc: 0, text: T2 };
const cur = () => S.versions[S.versions.length - 1];
const verOf = (v) => S.versions.find(x => x.v === v) || cur();
const ACC = { v: 'v1', at: '02/02/2027, 10:00', who: 'Valentina Suárez' };
function renderTerms(text) {
  return text.split('\n').filter(l => l.trim()).map(l => l.startsWith('## ') ? `<h3>${esc(l.slice(3))}</h3>` : l.startsWith('[[') ? `<div class="notice warning" role="note"><b>Sin definir.</b> ${esc(l.slice(2, -2).replace('SIN DEFINIR · ', ''))}</div>` : `<p>${esc(l)}</p>`).join('');
}
const words = (t) => t.split(/\s+/).filter(Boolean).length;
const ELIG = ['offer', 'nodisc', 'scholarship', 'debt', 'closed', 'used'];
const PEDIDO = ['waiting', 'review', 'confirmed', 'expired', 'rejected', 'discarded'];
const SCN_LABEL = {
  offer: 'Puede pedirlo', nodisc: 'Sin promoción', scholarship: 'Con beca', debt: 'Con deuda', closed: 'Fuera de fecha', used: 'Ya no disponible',
  waiting: 'Esperando pago', review: 'Pago en revisión', confirmed: 'Confirmado', expired: 'Vencido', rejected: 'Rechazado', discarded: 'Descartado por el alumno'
};
const SCREENS = [['a-pagos', 'Alumno · Pagos'], ['a-pedir', 'Alumno · Pedir el año'], ['a-seguim', 'Alumno · Seguimiento'], ['s-cuenta', 'Staff · Estado de cuenta'], ['s-efectivo', 'Staff · Cobrar en efectivo'], ['a-terminos', 'Alumno · Términos'], ['d-terminos', 'Director · Administrar términos']];
const S = {
  screen: 'a-pagos', scn: 'offer', staffRole: 'administrativo', accepted: false, showCuotas: false,
  file: false, opnum: '', origin: '', holder: 'Valentina Suárez', showErr: false, sending: false,
  confirmDiscard: false, confirmCash: false, cashRef: '', cashDone: false, filter: ['AWAITING', 'REVIEW', 'CONFIRMED', 'DISCARDED'], fOpen: false, termsOpen: false, method: 'transfer', versions: [V1], loadedV: 'v1', race: false, raceNotice: false, termsVer: 'v1', termsBack: 'a-pedir', termsLoad: 'ok', adm: { step: 1, tab: 'edit', text: T1, err: false }
};
const money = (n) => '$' + n.toLocaleString('es-AR');
const isStaff = () => S.screen[0] === 's' || S.screen[0] === 'd';
const isTerms = () => S.screen.endsWith('terminos');
const hasPedido = () => PEDIDO.includes(S.scn);
const total = () => S.scn === 'nodisc' ? PRICE * 11 : (PRICE - DISC) * 11;
const hasDisc = () => S.scn !== 'nodisc';
const crumb = (...p) => `<nav class="crumb" aria-label="Ubicación">${p.map((x, i) => i === p.length - 1 ? `<span aria-current="page" style="color:var(--ink)">${x[0]}</span>` : `<button data-crumb="${x[1]}">${x[0]}</button><span>›</span>`).join('')}</nav>`;
const kv = (rows) => `<dl class="kv">${rows.map(r => `<dt>${r[0]}</dt><dd>${r[1]}</dd>`).join('')}</dl>`;

function cuotasList() {
  return `<div class="cuotas"><div class="crow chead"><span>Mes</span><span class="num">Precio</span>${hasDisc() ? '<span class="num">Descuento</span>' : ''}<span class="num">A pagar</span></div>${MONTHS.map(m => `<div class="crow"><span>${m} 2027</span><span class="num amt">${money(PRICE)}</span>${hasDisc() ? `<span class="num amt minus">−${money(DISC)}</span>` : ''}<span class="num amt">${money(hasDisc() ? PRICE - DISC : PRICE)}</span></div>`).join('')}<div class="crow ctot"><span>Total</span><span class="num amt">${money(PRICE * 11)}</span>${hasDisc() ? `<span class="num amt minus">−${money(DISC * 11)}</span>` : ''}<span class="num amt">${money(total())}</span></div></div>`;
}
const cuotasToggle = () => `<button class="link" id="t-cuotas" aria-expanded="${S.showCuotas}" style="display:inline-flex;gap:6px;align-items:center">${S.showCuotas ? 'Ocultar las 11 cuotas' : 'Ver las 11 cuotas'}<span class="chev" style="padding:0" aria-hidden="true">${svg('chev', S.showCuotas ? 'style="transform:rotate(180deg)"' : '')}</span></button>`;

function stateMeta(scn) {
  return {
    waiting: ['warning', 'Esperando tu pago'], review: ['warning', 'Pago en revisión'], confirmed: ['success', 'Plan anual confirmado'],
    expired: ['neutral', 'Vencido'], rejected: ['danger', 'Comprobante rechazado'], discarded: ['neutral', 'Descartado']
  }[scn];
}

function annualCard() {
  const s = S.scn;
  if (s === 'scholarship') return `<section class="glass annual blocked"><div class="ico">${svg('shield')}</div><div class="txt"><b>Pago anual no disponible</b><p>Tenés una beca activa. Seguís pagando mes a mes con tu beca.</p></div></section>`;
  if (s === 'debt') return `<section class="glass annual blocked"><div class="ico">${svg('lock')}</div><div class="txt"><b>Pago anual no disponible</b><p>Primero regularizá tus cuotas vencidas.</p></div><button class="btn outline sm" data-act="toast" data-msg="Va a la pestaña A pagar, filtrada por vencidas.">Ver mis cuotas vencidas</button></section>`;
  if (s === 'used') return `<section class="glass annual blocked"><div class="ico">${svg('check')}</div><div class="txt"><b>Pago anual ya no disponible</b><p>Pagaste una cuota: la opción de pagar el año es de una sola vez.</p></div></section>`;
  if (s === 'closed') return `<section class="glass annual blocked"><div class="ico">${svg('calcheck')}</div><div class="txt"><b>Pago anual no disponible</b><p>Ya pasó la fecha límite para pedirlo. Seguís con cuotas mensuales.</p></div></section>`;
  if (s === 'offer' || s === 'nodisc') {
    return `<section class="glass offer"><div class="ico">${svg('calcheck')}</div>
    <div class="ofr"><div class="label">Pagá el año completo · 2027</div>
      <div class="bigline"><span class="bignum">${money(total())}</span>${hasDisc() ? `<s class="was"><span class="sr">antes </span>${money(PRICE * 11)}</s>${pill('success', 'Ahorrás ' + money(DISC * 11), false)}` : pill('neutral', 'Sin descuento por ahora', false)}</div>
      <div class="ometa">${svg('clock')}<span>Podés elegirla una sola vez, hasta el ${REQUEST_BY}. Si pagás una cuota, ya no.</span>${tip('Pedir no cobra nada: reserva el precio de hoy' + (hasDisc() ? ' y tu lugar en la promoción' : '') + ' por 48 horas.', 'below')}</div>
      ${S.showCuotas ? cuotasList() : ''}${cuotasToggle()}</div>
    <button class="btn gradient" data-go="a-pedir">${svg('arrowr')}Pedir el año completo</button></section>`;
  }
  const [tone, label] = stateMeta(s);
  const line = {
    waiting: `Pagá hasta el <b>${DEADLINE_TXT}</b> · <span class="countdown">faltan 38 h</span>`,
    review: 'Recibimos tu comprobante. Lo estamos revisando.',
    confirmed: 'Pagado. Tu plan anual 2027 está vigente.',
    expired: 'El plazo venció sin pago. Seguís con cuotas mensuales.',
    rejected: 'Secretaría rechazó el comprobante. Seguís con cuotas mensuales.',
    discarded: 'Descartaste el pedido. Seguís con cuotas mensuales.'
  }[s];
  const cta = s === 'waiting' ? `<button class="btn gradient" data-go="a-seguim">${svg('receipt')}Subir comprobante</button>`
    : s === 'review' || s === 'confirmed' ? `<button class="btn outline" data-go="a-seguim">Ver mi pedido</button>`
      : `<button class="btn outline" data-go="a-pedir">Volver a pedirlo</button>`;
  return `<section class="glass offer"><div class="ico ${tone}">${svg(s === 'confirmed' ? 'check' : s === 'review' ? 'clock' : s === 'waiting' ? 'clock' : 'calcheck')}</div>
    <div class="ofr"><div class="label">Pago anual · 2027</div><div class="bigline"><span class="bignum">${money(total())}</span>${pill(tone, label, false)}</div><div class="ometa"><span>${line}</span></div></div>${cta}</section>`;
}

function upcomingRows() {
  const reserved = s => s === 'waiting' || s === 'review';
  const rows = [];
  if (S.scn === 'debt') rows.push(['Matrícula 2027', 'Venció el 20/01/2027', 60000, ['danger', 'Vencida']]);
  MONTHS.slice(0, 3).forEach((m, i) => {
    const st = reserved(S.scn) ? ['accent', 'Cubierta por el año'] : S.scn === 'confirmed' ? ['success', 'Cubierta por el año'] : S.scn === 'used' && i === 0 ? ['success', 'Pagada'] : i === 0 ? ['warning', 'Pendiente'] : ['neutral', 'Pendiente'];
    const emitted = !(reserved(S.scn) || S.scn === 'confirmed');
    rows.push(['Cuota mensual · ' + m + ' 2027', (emitted ? 'Vence el 10/' + String(i + 2).padStart(2, '0') + '/2027' : 'No se emite por separado'), emitted ? PRICE : null, st]);
  });
  return rows;
}

function pagosView() {
  const debt = S.scn === 'debt';
  const rows = upcomingRows();
  const table = `<div class="tscroll tablecard wide"><table><thead><tr><th class="c-pl">Concepto</th><th>Vencimiento</th><th class="num">Importe</th><th class="c-pr">Estado</th></tr></thead><tbody>${rows.map(r => `<tr class="row"><td class="c-pl"><b style="font-weight:600">${r[0]}</b></td><td class="muted">${r[1]}</td><td class="num"><span class="amt">${r[2] == null ? '—' : money(r[2])}</span></td><td class="c-pr">${pill(r[3][0], r[3][1], false)}</td></tr>`).join('')}</tbody></table><div class="cards">${rows.map(r => `<div class="mcard"><div class="top"><b>${r[0]}</b>${pill(r[3][0], r[3][1], false)}</div><div class="bot"><span>${r[1]}</span><span class="amt">${r[2] == null ? '—' : money(r[2])}</span></div></div>`).join('')}</div></div>`;
  return `<div class="stack">
  <section class="glass hero"><div><div class="label">Tu saldo</div><div class="verdict ${debt ? 'owes' : 'zero'}"><span class="word">${debt ? 'Debés' : 'Estás al día'}</span>${debt ? money(60000) : money(0)}</div></div>
    <div class="enrolls"><div class="enroll"><span>Tecnicatura en Enfermería</span>${pill(debt ? 'danger' : 'success', debt ? 'Con deuda vencida' : 'Al día', false)}</div></div></section>
  ${annualCard()}
  <div class="section-title" style="margin-top:4px">Próximas cuotas</div>
  <div class="glass tablecard">${table}</div></div>`;
}

function pedirView() {
  const nd = S.scn === 'nodisc';
  return `<div class="page wide">${crumb(['Pagos', 'a-pagos'], ['Pedir el año completo'])}
  <div class="stepper" role="list"><span class="st active" role="listitem" aria-current="step"><i>1</i>Pedido</span><span class="bar"></span><span class="st" role="listitem"><i>2</i>Pago</span><span class="bar"></span><span class="st" role="listitem"><i>3</i>Confirmado</span></div>
  <section class="glass panel"><div class="label sml">Tu pedido · Tecnicatura en Enfermería · 2027</div>
    <div class="bigline"><span class="bignum xl">${money(total())}</span>${nd ? pill('neutral', 'Sin descuento por ahora', false) : `<s class="was"><span class="sr">antes </span>${money(PRICE * 11)}</s>${pill('success', 'Ahorrás ' + money(DISC * 11), false)}`}</div>
    ${kv([['Cuotas', '11 · febrero a diciembre'], ['Precio de cada cuota', money(PRICE) + ' (el de hoy)' ], ...(nd ? [] : [['Descuento', 'Pago anual 10 %']]), ['Matrícula', 'Se factura aparte']])}
    ${cuotasToggle()}${S.showCuotas ? cuotasList() : ''}</section>
  <section class="glass panel"><h2>Cómo sigue</h2>
    <ol class="timeline"><li><span class="tdot success">${svg('check')}</span><div class="tbody"><span class="tt"><b>Hoy · Pedís el año</b></span><small>Reservamos el precio${nd ? '' : ' y tu lugar en la promoción'}. No se cobra nada.</small></div></li>
    <li><span class="tdot warning"><i></i></span><div class="tbody"><span class="tt"><b>Pagás en 48 h</b></span><small>Hasta el ${DEADLINE_TXT}, por transferencia, el total exacto.</small></div></li>
    <li><span class="tdot"><i></i></span><div class="tbody"><span class="tt"><b>Secretaría aprueba</b></span><small>Tu plan anual queda confirmado. Te avisamos 24 h antes del plazo. Si no pagás a tiempo, seguís con cuotas mensuales.</small></div></li></ol></section>
  <section class="glass panel terms"><h2>Antes de pedir</h2>
    ${S.raceNotice ? `<div class="notice warning" role="alert"><b>Se actualizaron los términos.</b> Mirá la ${cur().v} y volvé a marcar la casilla. <button class="link" data-terms="${cur().v}">Leer la ${cur().v}</button></div>` : ''}
    <div class="termrow ${S.showErr && !S.accepted ? 'err' : ''}"><input type="checkbox" id="accept" class="check" ${S.accepted ? 'checked' : ''} aria-label="Acepto los términos y condiciones del pago anual" ${S.accepted ? '' : 'aria-describedby="terms-note"'}><div><span><label for="accept">Acepto los</label> <a class="extlink" href="#terminos-pago-anual" target="_blank" rel="noopener" data-terms="${S.loadedV}" aria-label="Términos y condiciones del pago anual (se abre en una pestaña nueva)">términos y condiciones${svg('ext')}</a> <label for="accept">del pago anual</label></span><small>Versión ${S.loadedV} · vigente desde ${verOf(S.loadedV).from}</small></div></div>
    ${S.accepted ? '' : `<div class="reasonline ${S.showErr ? 'err' : ''}" id="terms-note" ${S.showErr ? 'role="alert"' : ''}>${svg('info')}<span>Marcá los términos para poder pedir el año.</span></div>`}
    <div class="mocknote">Mockup: el enlace se abre en una pestaña nueva; acá se simula y «Volver» conserva lo elegido. Texto ${S.loadedV}: borrador, sujeto a revisión legal.</div></section>
  <div class="glass paybar"><div class="sum" aria-live="polite"><b>${money(total())}</b><small>Ahora no pagás nada: reservás el precio${nd ? '' : ' y tu lugar en la promoción'}.</small></div><button class="btn outline" data-go="a-pagos">Cancelar</button><button class="btn gradient" id="do-request" ${S.sending ? 'disabled' : !S.accepted ? 'aria-disabled="true" aria-describedby="terms-note"' : ''}>${S.sending ? 'Pidiendo…' : 'Pedir el año completo'}</button></div></div>`;
}

function seguimView() {
  const s = PEDIDO.includes(S.scn) ? S.scn : 'waiting';
  const [tone, label] = stateMeta(s);
  const steps = s === 'waiting' ? [1, 0, 0] : s === 'review' ? [1, 1, 0] : s === 'confirmed' ? [1, 1, 1] : [1, 0, 0];
  const act = s === 'waiting' ? 1 : s === 'review' ? 2 : -1;
  const failed = ['expired', 'rejected'].includes(s);
  const stepper = `<div class="stepper" role="list">${['Pedido', 'Pago', 'Confirmado'].map((n, i) => `<span class="st ${failed && i === 1 ? 'fail' : steps[i] && i !== act ? 'done' : i === act ? 'active' : ''}" role="listitem" ${i === act ? 'aria-current="step"' : ''}><i>${failed && i === 1 ? svg('x') : steps[i] && i !== act ? svg('check') : i + 1}</i>${n}</span>${i < 2 ? '<span class="bar"></span>' : ''}`).join('')}</div>`;
  const hero = {
    waiting: ['warning', 'clock', 'Pagá el total antes del plazo', `Hasta el <b>${DEADLINE_TXT}</b> · <span class="countdown">faltan 38 h</span>`],
    review: ['warning', 'clock', 'Recibimos tu comprobante', 'Tu pago llegó a tiempo: el pedido ya no vence.'],
    confirmed: ['success', 'check', 'Tu plan anual 2027 está confirmado', 'Pagaste el año completo. No se emiten cuotas mensuales de febrero a diciembre.'],
    expired: ['neutral', 'clock', 'El plazo venció sin pago', 'Seguís con cuotas mensuales. Podés volver a pedir el año hasta el 10/02/2027.'],
    rejected: ['danger', 'x', 'Secretaría rechazó tu comprobante', 'Motivo: la transferencia es por un monto distinto al total. Seguís con cuotas mensuales; podés volver a pedir el año hasta el 10/02/2027.'],
    discarded: ['neutral', 'trash', 'Descartaste el pedido', 'Liberamos tus lugares. Seguís con cuotas mensuales; podés volver a pedir el año hasta el 10/02/2027.']
  }[s];
  const retry = ['expired', 'rejected', 'discarded'].includes(s) ? `<div class="row-between"><button class="btn outline" data-go="a-pagos">Volver a Pagos</button><button class="btn gradient" data-go="a-pedir">Volver a pedir el año</button></div>` : s === 'confirmed' ? `<div class="row-between"><button class="btn outline" data-go="a-pagos">Volver a Pagos</button></div>` : '';
  const summary = `<section class="glass panel"><div class="label sml">Tu pedido · 2027</div><div class="bigline"><span class="bignum xl">${money(total())}</span>${pill(tone, label, false)}</div>${kv([['Pedido', '02/02/2027, 10:00'], ['Términos', `Aceptaste los términos <button class="link" data-terms="${ACC.v}">${ACC.v}</button> el ${ACC.at}`], ['Cuotas', '11 · febrero a diciembre'], ['Descuento', hasDisc() ? 'Pago anual 10 % · ahorrás ' + money(DISC * 11) : 'Sin descuento']])}${cuotasToggle()}${S.showCuotas ? cuotasList() : ''}</section>`;
  let right = '';
  if (s === 'waiting') right = payPanel();
  else if (s === 'review') right = `<section class="glass panel"><h2>Tu comprobante</h2>
    <div class="invlist"><div class="invrow info"><span></span><div class="t"><b>Transferencia por ${money(total())}</b><small>Nº 4821937 · hecha el 02/02/2027 · enviada hoy 11:42</small></div><div class="a">${pill('warning', 'En revisión', false)}</div></div></div>
    <div class="ometa">${svg('info')}<span>Si Secretaría lo aprueba, el año queda confirmado.</span>${tip('Si lo rechaza, el pedido se descarta y seguís con cuotas mensuales. Podés volver a pedir el año mientras la fecha límite esté abierta.', 'below')}</div></section>`;
  else if (s === 'confirmed') right = `<section class="glass panel"><h2>Pago aprobado</h2>
    <div class="invlist"><div class="invrow info covered"><span></span><div class="t"><b>Transferencia por ${money(total())}</b><small>Aprobada el 03/02/2027 · factura emitida y pagada</small></div><div class="a">${pill('success', 'Aprobado', false)}</div></div></div>
    <div class="notice success"><b>Plan anual vigente.</b> Con el año pagado no se vuelve a mensual en 2027. Si te das de baja o egresás antes de diciembre, no se devuelve nada (lo aceptaste el 02/02/2027).</div></section>`;
  else right = `<section class="glass panel"><h2>Qué pasó</h2><ol class="timeline"><li><span class="tdot success">${svg('check')}</span><div class="tbody"><span class="tt"><b>Pediste el año</b></span><small>02/02/2027, 10:00</small></div></li>
    <li><span class="tdot ${tone}">${svg(s === 'rejected' ? 'x' : 'clock')}</span><div class="tbody"><span class="tt"><b>${s === 'expired' ? 'El plazo venció sin pago' : s === 'rejected' ? 'Comprobante rechazado' : 'Lo descartaste'}</b></span><small>${s === 'expired' ? '04/02/2027, 10:00' : s === 'rejected' ? '04/02/2027 · monto distinto al total' : '02/02/2027, 15:10'}</small></div></li></ol></section>`;
  return `${S.confirmDiscard ? discardDialog() : ''}<div class="page wide">${crumb(['Pagos', 'a-pagos'], ['Mi pedido de pago anual'])}
    ${stepper}
    <section class="glass status-hero"><div class="big ${hero[0]}">${svg(hero[1])}</div><div><h2>${hero[2]}</h2><p>${hero[3]}</p></div></section>
    <div class="pay-grid">${summary}${right}</div>${retry}</div>`;
}

function discardDialog() {
  return `<div class="dlg-bg" id="dlg-bg"><div class="dlg" role="alertdialog" aria-modal="true" aria-labelledby="dlg-t"><h3 id="dlg-t">¿Descartar el pedido?</h3><p style="margin:0;color:var(--ink-soft)">Liberamos los 11 meses${hasDisc() ? ' y tu lugar en la promoción. Si volvés a pedir, ese lugar puede no estar disponible' : ''}. Seguís con cuotas mensuales.</p><div class="dfoot"><button class="btn ghost" id="discard-no">Mantener el pedido</button><button class="btn destructive" id="discard-yes">Descartar pedido</button></div></div></div>`;
}
function payPanel() {
  const e = {};
  if (S.showErr) { if (!S.file) e.file = 'Subí el comprobante.'; if (!S.opnum.trim()) e.opnum = 'Falta el número de operación.'; if (!S.origin.trim()) e.origin = 'Falta el CBU o alias de origen.'; }
  const f = (id, label, val, err, extra = '') => `<div class="field ${err ? 'err' : ''}"><label for="${id}">${label}</label><input class="input" id="${id}" value="${esc(val)}" ${extra} ${err ? `aria-invalid="true"` : ''}>${err ? `<span class="reason">${err}</span>` : ''}</div>`;
  return `<section class="glass panel"><h2>Pagar ${money(total())}</h2>
    <div class="ometa soon">${svg('lock')}<span>El pago anual se abona solo por transferencia o en efectivo en Secretaría.</span>${tip('Mercado Pago sigue disponible para tus cuotas mensuales. Para el año completo todavía no.', 'below')}</div>
    <div class="bank"><span>Alias</span><span class="mono">ab.instituto.pagos</span><button class="btn ghost xs" data-act="toast" data-msg="Alias copiado.">${svg('copy')}Copiar</button>
      <span>CBU</span><span class="mono">0170099220000067890123</span><button class="btn ghost xs" data-act="toast" data-msg="CBU copiado.">${svg('copy')}Copiar</button></div>
    <div class="notice warning"><b>Pagá el total exacto, sin partirlo.</b> La transferencia tiene que ser de hoy o de un día dentro del plazo (hasta el 04/02/2027, 10:00).</div>
    <div class="drop ${S.file ? 'has' : ''} ${e.file ? 'bad' : ''}" id="dz" role="button" tabindex="0">${svg(S.file ? 'check' : 'plus')}${S.file ? '<span class="fn">comprobante-transferencia.pdf</span><span>Tocá para cambiarlo</span>' : '<span><b>Subí el comprobante</b></span><span>PDF o imagen, hasta 5 MB</span>'}</div>${e.file ? `<span class="reason">${e.file}</span>` : ''}
    <div class="fields">${f('opnum', 'Número de operación', S.opnum, e.opnum, 'inputmode="numeric" placeholder="Ej. 4821937"')}
      ${f('origin', 'CBU o alias de origen', S.origin, e.origin, 'placeholder="Tu CBU o alias"')}
      ${f('holder', 'Titular', S.holder, null)}</div>
    <button class="btn gradient" id="send" ${S.sending ? 'disabled' : ''}>${S.sending ? 'Enviando…' : 'Enviar comprobante'}</button>
    <button class="btn ghost danger-text" id="discard" style="align-self:flex-start">${svg('trash')}Descartar el pedido</button></section>`;
}

const REQUESTS = () => {
  const cur = { waiting: ['AWAITING', 'warning', 'Esperando pago'], review: ['REVIEW', 'warning', 'Pago en revisión'], confirmed: ['CONFIRMED', 'success', 'Confirmado'], expired: ['DISCARDED', 'neutral', 'Descartado · venció el plazo'], rejected: ['DISCARDED', 'danger', 'Descartado · comprobante rechazado'], discarded: ['DISCARDED', 'neutral', 'Descartado · por el alumno'] }[S.scn];
  const list = [];
  if (cur) list.push({ yr: '2027', at: '02/02/2027 10:00', total: total(), disc: hasDisc() ? 'Pago anual 10 %' : 'Sin descuento', st: cur, cur: true });
  list.push({ yr: '2027', at: '26/01/2027 18:20', total: 792000, disc: 'Pago anual 10 %', st: ['DISCARDED', 'neutral', 'Descartado · venció el plazo'] });
  return cur ? list : [];
};
const FILTERS = [['AWAITING', 'Esperando pago'], ['REVIEW', 'En revisión'], ['CONFIRMED', 'Confirmado'], ['DISCARDED', 'Descartado']];

function sectionAnnual() {
  const cur = hasPedido();
  const reqs = REQUESTS().filter(r => S.filter.includes(r.st[0]));
  if (!cur) {
    const why = { offer: ['success', 'Puede pedirlo'], nodisc: ['success', 'Puede pedirlo, sin descuento'], scholarship: ['neutral', 'No puede: beca activa'], debt: ['danger', 'No puede: deuda vencida'], closed: ['neutral', 'No puede: fuera de fecha'], used: ['neutral', 'No puede: ya pagó una cuota'] }[S.scn];
    return `<div class="glass tablecard"><div class="row-between" style="padding:16px 20px 8px"><div class="section-title">Pago anual 2027</div>${pill(why[0], why[1], false)}</div>
      <div class="empty" style="padding:28px 20px"><div class="eico" style="background:var(--neutral-bg);color:var(--ink-faint)">${svg('calcheck')}</div><b>Sin pedidos de pago anual</b><p>Solo el alumno puede pedir el año, desde su cuenta. Acá vas a ver el pedido y vas a poder cobrarlo en efectivo.</p></div></div>`;
  }
  const s = S.scn, [tone, label] = stateMeta(s);
  const open = s === 'waiting';
  const cashBtn = s === 'waiting' ? `<button class="btn outline" data-go="s-efectivo">${svg('wallet')}Cobrar el año en efectivo</button>`
    : `<span style="display:inline-flex;gap:4px;align-items:center"><button class="btn outline" disabled>${svg('wallet')}Cobrar el año en efectivo</button>${tip(s === 'review' ? 'Ya hay un comprobante en revisión. Resolvelo en Comprobantes.' : s === 'confirmed' ? 'El año ya está pagado.' : 'El pedido está descartado: el alumno tiene que pedirlo de nuevo.', 'left')}</span>`;
  const row = (r) => `<tr class="row"><td class="c-pl"><b style="font-weight:600">${r.yr}</b>${r.cur ? ' <span class="pill accent" style="margin-left:6px">Actual</span>' : ''}<small class="muted" style="display:block">Pedido ${r.at}</small></td><td class="num"><span class="amt">${money(r.total)}</span></td><td>${r.disc}</td><td class="c-pr">${pill(r.st[1], r.st[2], false)}</td></tr>`;
  const card = (r) => `<div class="mcard"><div class="top"><b>${r.yr}${r.cur ? ' · Actual' : ''}</b>${pill(r.st[1], r.st[2], false)}</div><div class="bot"><span>Pedido ${r.at}</span><span class="amt">${money(r.total)}</span></div><div class="muted" style="font-size:12.5px">${r.disc}</div></div>`;
  const fpop = S.fOpen ? `<div class="fpop" role="dialog" aria-label="Filtrar por estado">${FILTERS.map(f => `<label><input type="checkbox" class="check" data-f="${f[0]}" ${S.filter.includes(f[0]) ? 'checked' : ''}>${f[1]}</label>`).join('')}<hr><button class="link" id="f-all">Mostrar todos</button></div>` : '';
  return `<div class="glass tablecard"><div class="row-between" style="padding:16px 20px 4px"><div class="section-title">Pago anual 2027 · Tecnicatura en Enfermería</div><div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap">${pill(tone, label, false)}${cashBtn}</div></div>
    <div class="annual-grid">
      <div class="stat glass-flat"><span class="slabel">Total del año</span><span class="sval">${money(total())}</span><small>${hasDisc() ? 'Pago anual 10 % · ahorra ' + money(DISC * 11) : 'Sin descuento'}</small></div>
      <div class="stat glass-flat"><span class="slabel">Plazo para pagar</span><span class="sval ${s === 'waiting' ? 'warning' : ''}">${s === 'waiting' ? '38 h' : DEADLINE_TXT.split(' a las')[0]}</span><small>${s === 'waiting' ? 'Quedan, hasta el ' + DEADLINE_TXT.replace(' a las', ', ') : s === 'review' || s === 'confirmed' ? 'Pagó en plazo' : 'Venció'}</small></div>
      <div class="stat glass-flat"><span class="slabel">Cupo de la promoción</span><span class="sval">${hasDisc() ? (open || s === 'review' || s === 'confirmed' ? '1 de 30' : '0 de 30') : '—'}</span><small>${hasDisc() ? (open || s === 'review' || s === 'confirmed' ? 'Lugar reservado' : 'Lugar devuelto') : 'No hay promoción'}</small></div></div>
    <div class="annual-meta">${kv([['Pidió', 'Valentina Suárez · 02/02/2027, 10:00'], ['Condición de no devolución', `Aceptó los términos <button class="link" data-terms="${ACC.v}">${ACC.v}</button> el ${ACC.at} · ${ACC.who}`], ['Meses reservados', s === 'confirmed' ? '11 · cubiertos por el año pagado' : ['waiting', 'review'].includes(s) ? '11 · no se emiten por separado' : 'Ninguno · se emiten mensual']])}</div>
    ${s === 'review' ? `<div class="help">${svg('info')}<span>El comprobante está en la bandeja de Comprobantes. Allí se aprueba o se rechaza.</span><button class="link" data-act="toast" data-msg="Va a la pestaña Comprobantes.">Ir a Comprobantes</button></div>` : s === 'waiting' ? `<div class="help">${svg('info')}<span>El efectivo cobrado dentro del plazo paga y confirma el año en el momento. Si el alumno transfiere, el comprobante llega a Comprobantes.</span></div>` : ''}</div>
  <div class="glass tablecard wide"><div class="row-between" style="padding:16px 20px 8px"><div class="section-title">Pedidos de la inscripción</div></div><div class="tscroll"><table><thead><tr><th class="c-pl">Año</th><th class="num">Total</th><th>Descuento</th><th class="c-pr th-rel"><button class="thf ${S.filter.length < 4 ? 'on' : ''}" id="f-open" aria-haspopup="dialog" aria-expanded="${S.fOpen}">Estado ${svg('filter')}</button>${fpop}</th></tr></thead><tbody>${reqs.map(row).join('') || '<tr><td colspan="4"><div class="empty" style="padding:20px"><p>Ningún pedido con ese estado.</p></div></td></tr>'}</tbody></table><div class="cards">${reqs.map(card).join('')}</div></div></div>`;
}

function cuentaView() {
  const clearRole = S.staffRole === 'preceptor';
  const canCash = !clearRole;
  const debt = S.scn === 'debt';
  const rows = [['Cuota mensual · Febrero 2027', hasPedido() && ['waiting', 'review', 'confirmed'].includes(S.scn) ? '—' : '10/02/2027', ['waiting', 'review', 'confirmed'].includes(S.scn) ? null : PRICE, hasPedido() && ['waiting', 'review', 'confirmed'].includes(S.scn) ? ['accent', 'Cubierta por el año'] : S.scn === 'used' ? ['success', 'Pagada'] : ['warning', 'Pendiente']]];
  if (debt) rows.unshift(['Matrícula 2027', '20/01/2027', 60000, ['danger', 'Vencida']]);
  const table = `<div class="tscroll tablecard wide"><table><thead><tr><th class="c-pl">Concepto</th><th>Vencimiento</th><th class="num">Importe</th><th class="c-pr">Estado</th></tr></thead><tbody>${rows.map(r => `<tr class="row"><td class="c-pl"><b style="font-weight:600">${r[0]}</b></td><td class="muted">${r[1]}</td><td class="num"><span class="amt">${r[2] == null ? '—' : money(r[2])}</span></td><td class="c-pr">${pill(r[3][0], r[3][1], false)}</td></tr>`).join('')}</tbody></table><div class="cards">${rows.map(r => `<div class="mcard"><div class="top"><b>${r[0]}</b>${pill(r[3][0], r[3][1], false)}</div><div class="bot"><span>${r[1]}</span><span class="amt">${r[2] == null ? '—' : money(r[2])}</span></div></div>`).join('')}</div></div>`;
  return `<div class="stack">
  <div class="glass ctx"><div class="row-between"><div><b style="font-size:17px">Suárez, Valentina</b><div class="hint">DNI 41.256.903</div></div>
    <div style="display:flex;gap:16px;align-items:center;flex-wrap:wrap"><div class="bal"><small>Deuda</small><b class="amt" style="font-size:18px">${money(debt ? 60000 : 0)}</b></div>
    <div style="display:flex;gap:8px;flex-wrap:wrap">${canCash ? `<button class="btn gradient" data-act="toast" data-msg="Cobro de cuotas: flujo ya aprobado.">${svg('wallet')}Cobrar cuotas en efectivo</button><button class="btn outline" data-act="toast" data-msg="Carga de comprobante: flujo ya aprobado.">${svg('receipt')}Cargar comprobante</button>` : ''}<button class="btn ghost" data-act="toast" data-msg="Fuera del alcance de este mockup.">Cambiar alumno</button></div></div></div></div>
  <div class="glass tablecard"><div class="row-between" style="padding:16px 20px 8px"><div class="section-title">Tecnicatura en Enfermería</div>${pill(debt ? 'danger' : 'success', debt ? 'En mora' : 'Al día', false)}</div>${table}</div>
  ${clearRole ? `<div class="glass alert neutral"><span class="aico">${svg('lock')}</span><div class="atxt"><b>Pago anual</b>Tu rol no ve los pedidos de pago anual ni cobra. Solo administrativo y director.</div></div>` : sectionAnnual()}</div>`;
}

function cashDialog() {
  return `<div class="dlg-bg" id="dlg-bg"><div class="dlg" role="alertdialog" aria-modal="true" aria-labelledby="dlg-t"><h3 id="dlg-t">¿Confirmar el cobro del año?</h3><div class="sumlist"><div class="sumrow"><span>Total cobrado en efectivo</span><b class="amt">${money(total())}</b></div><div class="sumrow"><span>Recibo</span><b>${esc(S.cashRef)}</b></div></div><p style="margin:0;color:var(--ink-soft)">El año queda pagado y confirmado en el momento. No se puede deshacer desde acá.</p><div class="dfoot"><button class="btn ghost" id="cash-no">Volver</button><button class="btn gradient" id="cash-yes">Confirmar cobro</button></div></div></div>`;
}
function efectivoView() {
  const over = S.cashDone;
  const crumbs = crumb(['Facturación', 's-cuenta'], ['Suárez, Valentina', 's-cuenta'], [over ? 'Pago anual cobrado' : 'Cobrar el año en efectivo']);
  if (over) return `<div class="page">${crumbs}<div class="glass status-hero"><div class="big success">${svg('check')}</div><div><h2>Año 2027 cobrado y confirmado</h2><p>${money(total())} en efectivo · recibo ${esc(S.cashRef || '0001-00004521')}. La factura anual quedó emitida y pagada; el alumno tiene el plan anual.</p><p style="color:var(--ink-faint);font-size:12.5px">Registrado por ${USER[S.staffRole]} el 02/02/2027, 16:05.</p></div></div>
    <div class="row-between"><button class="btn outline" data-go="s-cuenta">Volver al estado de cuenta</button></div></div>`;
  const err = S.showErr && !S.cashRef.trim();
  return `${S.confirmCash ? cashDialog() : ''}<div class="page">${crumbs}
  <div class="glass ctx"><div class="row-between"><div><b style="font-size:17px">Suárez, Valentina</b><div class="hint">Tecnicatura en Enfermería · pedido de pago anual 2027</div></div>${pill('warning', 'Esperando pago · quedan 38 h', false)}</div></div>
  <section class="glass panel"><h2>Cobrar el año completo</h2>
    <div class="sumlist"><div class="sumrow"><span>11 cuotas, febrero a diciembre</span><b class="amt">${money(PRICE * 11)}</b></div>${hasDisc() ? `<div class="sumrow"><span>Pago anual 10 %</span><b class="amt" style="color:var(--success)">−${money(DISC * 11)}</b></div>` : ''}</div>
    <div class="sumtot"><span>Total a cobrar</span><span class="amt">${money(total())}</span></div>
    <div class="notice warning"><b>Se cobra el total exacto, sin partirlo.</b> Dentro del plazo (hasta el ${DEADLINE_TXT}) el efectivo paga y confirma el año en el momento.</div>
    <div class="field ${err ? 'err' : ''}"><label for="cashref">Número de recibo</label><input class="input" id="cashref" value="${esc(S.cashRef)}" placeholder="Ej. 0001-00004521" ${err ? 'aria-invalid="true"' : ''}>${err ? '<span class="reason">Falta el número de recibo.</span>' : ''}</div></section>
  <div class="glass paybar"><div class="sum"><b>${money(total())}</b><small>Queda registrado a tu nombre.</small></div><button class="btn outline" data-go="s-cuenta">Cancelar</button><button class="btn gradient" id="do-cash">Cobrar el año</button></div></div>`;
}

function termsView() {
  const back = S.termsBack;
  const staff = isStaff();
  const crumbs = back === 'd-terminos' ? crumb(['Ajustes del instituto', 'd-terminos'], ['Términos del pago anual']) : staff ? crumb(['Facturación', 's-cuenta'], ['Términos y condiciones del pago anual']) : crumb(['Pagos', 'a-pagos'], ['Términos y condiciones del pago anual']);
  const backLabel = back === 'a-pedir' ? 'Volver al pedido' : back === 'd-terminos' ? 'Volver a administrar' : staff ? 'Volver a la cuenta' : 'Volver';
  const backBtn = `<button class="btn outline" data-go="${back}">${svg('back')}${backLabel}</button>`;
  if (S.termsLoad === 'loading') return `<div class="page wide">${crumbs}<section class="glass panel" aria-busy="true" aria-label="Cargando los términos"><div class="skel" style="width:40%;height:22px"></div><div class="skel" style="width:90%"></div><div class="skel" style="width:80%"></div><div class="skel" style="width:60%;margin-top:14px"></div><div class="skel" style="width:85%"></div><div class="skel" style="width:70%"></div></section></div>`;
  if (S.termsLoad === 'error') return `<div class="page wide">${crumbs}<section class="glass panel"><div class="empty"><div class="eico" style="background:var(--danger-bg);color:var(--danger)">${svg('warn')}</div><b>No pudimos cargar los términos</b><p>Revisá tu conexión y probá de nuevo.</p><div style="display:flex;gap:8px;flex-wrap:wrap;justify-content:center;margin-top:6px"><button class="btn outline" id="t-retry">${svg('refresh')}Reintentar</button>${backBtn}</div></div></section></div>`;
  const ver = verOf(S.termsVer), isCur = ver.v === cur().v;
  return `<div class="page wide">${crumbs}
  <section class="glass panel"><div class="vhead">${pill(isCur ? 'success' : 'neutral', isCur ? 'Vigente' : 'Reemplazada', false)}<b style="font-family:var(--font-head);font-size:18px">${ver.v}</b><small>Rige desde el ${ver.from}${isCur ? '' : ` · reemplazada el ${cur().from}`}</small></div>
    ${isCur ? '' : `<div class="notice warning" role="note"><b>Esta es la ${ver.v}.</b> ${back === 'd-terminos' ? 'Es una versión anterior.' : 'Es la que aceptó el pedido.'} Hoy rige la ${cur().v}. <button class="link" data-terms="${cur().v}">Ver la ${cur().v}</button></div>`}
    <div class="tdoc">${renderTerms(ver.text)}</div>
    <div class="mocknote">Texto ${ver.v}: borrador, sujeto a revisión legal.</div>
    <div class="actions">${backBtn}</div></section></div>`;
}

function adminView() {
  const c = cur(), a = S.adm;
  const crumbs = crumb(['Ajustes del instituto', 'd-terminos'], ['Términos del pago anual']);
  const next = 'v' + (S.versions.length + 1);
  const changed = a.text.trim() !== c.text.trim();
  const stepper = `<div class="stepper" role="list">${['Texto', 'Confirmar'].map((n, i) => `<span class="st ${a.step === 2 && i === 0 ? 'done' : a.step - 1 === i ? 'active' : ''}" role="listitem" ${a.step - 1 === i ? 'aria-current="step"' : ''}><i>${a.step === 2 && i === 0 ? svg('check') : i + 1}</i>${n}</span>${i < 1 ? '<span class="bar"></span>' : ''}`).join('')}</div>`;
  const hist = [...S.versions].reverse();
  const hrow = (x) => `<tr class="row"><td class="c-pl">${pill(x.v === c.v ? 'success' : 'neutral', x.v === c.v ? 'Vigente' : 'Reemplazada', false)} <b style="margin-left:6px">${x.v}</b></td><td>${x.from}</td><td>${x.by}</td><td class="num">${x.acc}</td><td class="c-pr"><button class="link" data-terms="${x.v}" data-back="d-terminos">Ver</button></td></tr>`;
  const hcard = (x) => `<div class="mcard"><div class="top"><b>${x.v}</b>${pill(x.v === c.v ? 'success' : 'neutral', x.v === c.v ? 'Vigente' : 'Reemplazada', false)}</div><div class="bot"><span>Desde ${x.from} · ${x.by}</span><span>${x.acc} aceptaciones</span></div><div><button class="link" data-terms="${x.v}" data-back="d-terminos">Ver el texto</button></div></div>`;
  const history = `<div class="glass tablecard wide"><div class="row-between" style="padding:16px 20px 8px"><div class="section-title">Historial de versiones</div></div><div class="tscroll"><table><thead><tr><th class="c-pl">Versión</th><th>Rige desde</th><th>Publicó</th><th class="num">Aceptaciones</th><th class="c-pr"></th></tr></thead><tbody>${hist.map(hrow).join('')}</tbody></table><div class="cards">${hist.map(hcard).join('')}</div></div></div>`;
  if (a.step === 2) {
    const w0 = words(c.text), w1 = words(a.text), d = w1 - w0;
    const secs = (t) => { const m = {}; let k = ''; t.split('\n').forEach(l => { if (l.startsWith('## ')) { k = l.slice(3); m[k] = ''; } else if (k) m[k] += l; }); return m; };
    const A = secs(c.text), B = secs(a.text), changes = [...Object.keys(B).filter(k => !(k in A)).map(k => 'Agregada: ' + k), ...Object.keys(A).filter(k => !(k in B)).map(k => 'Quitada: ' + k), ...Object.keys(B).filter(k => k in A && A[k] !== B[k]).map(k => 'Modificada: ' + k)];
    const pending = (a.text.match(/\[\[/g) || []).length;
    return `<div class="page wide">${crumbs}${stepper}
    <section class="glass panel"><h2>Revisá el cambio</h2>
      <table class="diff"><thead><tr><th></th><th>Hoy</th><th>Nuevo</th><th>Diferencia</th></tr></thead><tbody>
        <tr><td>Versión</td><td data-l="Hoy">${c.v}</td><td data-l="Nuevo" class="new">${next}</td><td data-l="Diferencia">Versión nueva</td></tr>
        <tr><td>Rige desde</td><td data-l="Hoy">${c.from}</td><td data-l="Nuevo" class="new">Al publicar</td><td data-l="Diferencia">Los pedidos nuevos usan la ${next}</td></tr>
        <tr><td>Texto</td><td data-l="Hoy">${w0} palabras</td><td data-l="Nuevo" class="new">${w1} palabras</td><td data-l="Diferencia">${d === 0 ? 'Misma extensión' : (d > 0 ? '+' : '−') + Math.abs(d) + ' palabras'}</td></tr>
        <tr><td>Secciones</td><td data-l="Hoy">${Object.keys(A).length}</td><td data-l="Nuevo" class="new">${Object.keys(B).length}</td><td data-l="Diferencia">${changes.map(esc).join('<br>') || 'Sin cambios de sección'}</td></tr>
        <tr><td>Pedidos abiertos</td><td data-l="Hoy">3 con ${c.v}</td><td data-l="Nuevo" class="new">3 deberán aceptar la ${next}</td><td data-l="Diferencia">Verán un aviso al confirmar</td></tr>
        <tr><td>Aceptaciones</td><td data-l="Hoy">${c.acc} con ${c.v}</td><td data-l="Nuevo" class="new">0 con ${next}</td><td data-l="Diferencia">Las ${c.acc} conservan la ${c.v}</td></tr></tbody></table>
      ${pending ? `<div class="notice warning" role="alert"><b>${pending} sección sin definir.</b> Publicarla deja el texto incompleto para quien lo acepte.</div>` : ''}
      <div class="notice neutral" role="note">Una versión publicada no se edita ni se borra. Quien tenga un pedido abierto verá un aviso y tendrá que aceptar la ${next}.</div>
      <div class="actions"><button class="btn outline" id="adm-back">${svg('back')}Volver al texto</button><button class="btn gradient" id="adm-publish">Publicar nueva versión</button></div></section></div>`;
  }
  return `<div class="page wide">${crumbs}${stepper}
  <section class="glass panel"><div class="vhead"><h2>Texto de los términos</h2>${pill('success', 'Vigente', false)}<b>${c.v}</b><small>desde ${c.from} · ${c.acc} aceptaciones</small></div>
    ${tabs('admt', [{ id: 'edit', label: 'Editar' }, { id: 'prev', label: 'Vista previa' }], a.tab, 'admtab')}
    ${a.tab === 'edit' ? `<div class="field"><label for="adm-text">Texto de la nueva versión</label><textarea class="textarea" id="adm-text" rows="12">${esc(a.text)}</textarea><small>Los títulos empiezan con «## ». Un párrafo entre [[ ]] se muestra como pendiente.</small></div>` : `<div class="tdoc glass-flat" style="padding:16px 18px">${renderTerms(a.text)}</div>`}
    <div class="reasonline ${a.err ? 'err' : ''}" id="adm-reason" ${changed ? 'hidden' : ''}>${svg('info')}<span>Cambiá el texto para publicar una nueva versión.</span></div>
    <div class="actions"><span></span><button class="btn gradient" id="adm-next" ${changed ? '' : 'aria-disabled="true"'}>Revisar el cambio</button></div>
    <div class="mocknote">Preguntas abiertas para revisión legal: baja por mora o expulsión (borrador: no devuelve); cancelación de la carrera o la comisión por la institución (sin definir). Texto: borrador.</div></section>
  ${history}</div>`;
}

function chipsFor() {
  const sc = S.screen;
  const list = isTerms() || sc === 'd-terminos' ? [] : sc === 'a-pedir' ? ['offer', 'nodisc'] : sc === 'a-seguim' ? PEDIDO : sc === 's-efectivo' ? ['waiting', 'nodisc'].slice(0, 1) : [...ELIG, ...PEDIDO];
  return list;
}
function coerce() {
  const ok = chipsFor();
  if (!ok.length) return;
  if (!ok.includes(S.scn)) S.scn = ok[0];
}

function render() {
  coerce();
  const staff = isStaff();
  const dir = S.screen[0] === 'd' || (isTerms() && S.termsBack === 'd-terminos');
  const nav = dir ? [...NAVS, NAVD_EXTRA] : staff ? NAVS : NAVA, active = dir ? 'ajustes' : staff ? 'facturacion' : 'pagos';
  const titles = { 'a-pagos': ['Pagos', 'Tecnicatura en Enfermería · 2027'], 'a-pedir': ['Pedir el año completo', ''], 'a-seguim': ['Mi pedido', ''], 's-cuenta': ['Facturación', ''], 's-efectivo': ['Cobrar en efectivo', ''], 'a-terminos': ['Términos y condiciones', 'Pago anual'], 's-terminos': ['Términos y condiciones', 'Pago anual'], 'd-terminos': ['Ajustes del instituto', 'Términos del pago anual'] }[S.screen];
  const main = { 'a-pagos': pagosView, 'a-pedir': pedirView, 'a-seguim': seguimView, 's-cuenta': () => `${tabs('mt', [{ id: 'account', label: 'Estado de cuenta' }, { id: 'receipts', label: 'Comprobantes', count: 2 }, { id: 'contact', label: 'Para contactar', count: 4 }], 'account', 'tab')}<div class="tabpanel" style="margin-top:18px">${cuentaView()}</div>`, 's-efectivo': efectivoView, 'a-terminos': termsView, 's-terminos': termsView, 'd-terminos': adminView }[S.screen]();
  const chips = chipsFor();
  document.getElementById('app').innerHTML = `<div class="shell"><aside class="sidebar glass">${sidebarHtml(nav, active)}</aside><main class="main">
  <div class="mockbar"><b>Mockup</b>${SCREENS.map(([id, l]) => `<button class="chip" data-screen="${id}" aria-pressed="${S.screen === id}">${l}</button>`).join('')}</div>
  ${chips.length ? `<div class="mockbar"><b>Estado</b>${chips.map(c => `<button class="chip" data-scn="${c}" aria-pressed="${S.scn === c}">${SCN_LABEL[c]}</button>`).join('')}${S.screen[0] === 's' ? `<span class="sep"></span><b>Rol</b>${['administrativo', 'director', 'preceptor'].map(r => `<button class="chip" data-srole="${r}" aria-pressed="${S.staffRole === r}">${r[0].toUpperCase() + r.slice(1)}</button>`).join('')}` : ''}</div>` : ''}
  <div class="mockbar"><b>Texto</b><button class="chip" data-vers="1" aria-pressed="${S.versions.length === 1}">Solo v1</button><button class="chip" data-vers="2" aria-pressed="${S.versions.length > 1}">Hay v2 publicada</button>${S.screen === 'a-pedir' ? `<button class="chip" data-vers="race" aria-pressed="${S.race}">Cambia mientras pide</button>` : ''}${isTerms() ? `<span style="width:1px;height:18px;background:var(--border);margin:0 4px"></span><b>Página</b>${[['ok', 'Cargada'], ['loading', 'Cargando'], ['error', 'Error']].map(([k, l]) => `<button class="chip" data-tload="${k}" aria-pressed="${S.termsLoad === k}">${l}</button>`).join('')}` : ''}</div>
  ${topbarHtml(titles[0], titles[1])}${main}</main></div>`;
  const ta = document.getElementById('adm-text'); if (ta && S.admFocus) { ta.focus(); S.admFocus = false; }
  moveAllSliders();
}

function go(screen) { if (screen === 'a-pedir' && S.screen !== 'a-terminos') { S.loadedV = cur().v; S.raceNotice = false; S.accepted = false; } if (screen === 'd-terminos' && S.screen !== 'd-terminos') S.adm = { step: 1, tab: 'edit', text: cur().text, err: false }; S.termsLoad = 'ok'; S.screen = screen; S.showErr = false; S.sending = false; S.confirmDiscard = false; S.confirmCash = false; S.fOpen = false; S.cashDone = false; render(); window.scrollTo({ top: 0 }); }

document.addEventListener('input', e => {
  const t = e.target;
  if (t.id === 'opnum') S.opnum = t.value;
  if (t.id === 'origin') S.origin = t.value;
  if (t.id === 'holder') S.holder = t.value;
  if (t.id === 'cashref') S.cashRef = t.value;
  if (t.id === 'adm-text') { S.adm.text = t.value; const ch = t.value.trim() !== cur().text.trim(); const b = document.getElementById('adm-next'), r = document.getElementById('adm-reason'); if (b) { if (ch) b.removeAttribute('aria-disabled'); else b.setAttribute('aria-disabled', 'true'); } if (r) r.hidden = ch; }
});
document.addEventListener('change', e => {
  const t = e.target;
  if (t.id === 'accept') { S.accepted = t.checked; S.showErr = false; render(); const b = document.getElementById('accept'); if (b) b.focus(); }
  if (t.dataset && t.dataset.f) { const k = t.dataset.f; S.filter = t.checked ? [...S.filter, k] : S.filter.filter(x => x !== k); render(); }
});
document.addEventListener('click', e => {
  const t = e.target; let el;
  if ((el = t.closest('[data-terms]'))) { e.preventDefault(); const fromTerms = isTerms(); S.termsVer = el.dataset.terms; S.termsBack = el.dataset.back || (fromTerms ? S.termsBack : S.screen); S.termsLoad = 'ok'; S.screen = S.screen[0] === 'a' ? 'a-terminos' : 's-terminos'; render(); window.scrollTo({ top: 0 }); return; }
  if ((el = t.closest('[data-vers]'))) { const k = el.dataset.vers; if (k === 'race') S.race = !S.race; else { S.versions = k === '2' ? [V1, V2] : [V1]; S.adm = { step: 1, tab: 'edit', text: cur().text, err: false }; S.loadedV = cur().v; S.race = false; S.raceNotice = false; } render(); return; }
  if ((el = t.closest('[data-tload]'))) { S.termsLoad = el.dataset.tload; render(); return; }
  if (t.closest('#t-retry')) { S.termsLoad = 'loading'; render(); setTimeout(() => { S.termsLoad = 'ok'; render(); }, 700); return; }
  if ((el = t.closest('[data-admtab]'))) { S.adm.tab = el.dataset.admtab; render(); return; }
  if (t.closest('#adm-next')) { if (S.adm.text.trim() === cur().text.trim()) { S.adm.err = true; render(); const ta = document.getElementById('adm-text'); if (ta) ta.focus(); return; } S.adm.step = 2; render(); window.scrollTo({ top: 0 }); return; }
  if (t.closest('#adm-back')) { S.adm.step = 1; S.admFocus = true; render(); return; }
  if (t.closest('#adm-publish')) { const n = 'v' + (S.versions.length + 1); S.versions = [...S.versions, { v: n, from: '03/02/2027', by: 'Inés Carbone', acc: 0, text: S.adm.text }]; S.adm = { step: 1, tab: 'edit', text: S.adm.text, err: false }; render(); window.scrollTo({ top: 0 }); toast('Publicaste la ' + n + '. Las aceptaciones anteriores conservan su versión.'); return; }
  if ((el = t.closest('[data-screen]'))) { go(el.dataset.screen); return; }
  if ((el = t.closest('[data-scn]'))) { S.scn = el.dataset.scn; S.confirmDiscard = false; render(); return; }
  if ((el = t.closest('[data-srole]'))) { S.staffRole = el.dataset.srole; render(); return; }
  if ((el = t.closest('[data-go]'))) { go(el.dataset.go); return; }
  if ((el = t.closest('[data-crumb]'))) { go(el.dataset.crumb); return; }
  if ((el = t.closest('[data-act="toast"]'))) { toast(el.dataset.msg); return; }
  if (t.closest('#t-cuotas')) { S.showCuotas = !S.showCuotas; render(); return; }
  if (t.closest('#t-terms')) { S.termsOpen = !S.termsOpen; render(); return; }
  if (t.closest('#f-open')) { S.fOpen = !S.fOpen; render(); return; }
  if (t.closest('#f-all')) { S.filter = ['AWAITING', 'REVIEW', 'CONFIRMED', 'DISCARDED']; S.fOpen = false; render(); return; }
  if (S.fOpen && !t.closest('.fpop')) { S.fOpen = false; render(); }
  if (t.closest('#dz')) { S.file = !S.file; render(); return; }
  if (t.closest('#do-request')) {
    if (!S.accepted) { S.showErr = true; render(); const c = document.getElementById('accept'); if (c) { c.scrollIntoView({ block: 'center', behavior: 'smooth' }); c.focus({ preventScroll: true }); } return; }
    if (S.race) { if (S.versions.length === 1) S.versions = [V1, V2]; S.race = false; S.raceNotice = true; S.accepted = false; S.loadedV = cur().v; render(); const n = document.querySelector('.terms .notice'); if (n) n.scrollIntoView({ block: 'center', behavior: 'smooth' }); return; }
    S.sending = true; render();
    ACC.v = S.loadedV; setTimeout(() => { S.scn = 'waiting'; S.screen = 'a-seguim'; S.sending = false; S.accepted = false; render(); window.scrollTo({ top: 0 }); toast('Pedido reservado. Ahora subí el comprobante.'); }, 800);
    return;
  }
  if (t.closest('#send')) {
    if (!S.file || !S.opnum.trim() || !S.origin.trim()) { S.showErr = true; render(); const f = document.querySelector('.field.err input, .drop.bad'); if (f) { f.scrollIntoView({ block: 'center', behavior: 'smooth' }); if (f.focus) f.focus({ preventScroll: true }); } return; }
    S.sending = true; render();
    setTimeout(() => { S.sending = false; S.scn = 'review'; S.showErr = false; render(); window.scrollTo({ top: 0 }); toast('Comprobante enviado.'); }, 800);
    return;
  }
  if (t.closest('#discard')) { S.confirmDiscard = true; render(); const b = document.getElementById('discard-no'); if (b) b.focus(); return; }
  if (t.closest('#discard-no')) { S.confirmDiscard = false; render(); return; }
  if (t.closest('#discard-yes')) { S.scn = 'discarded'; S.confirmDiscard = false; render(); window.scrollTo({ top: 0 }); toast('Pedido descartado.'); return; }
  if (t.closest('#do-cash')) {
    if (!S.cashRef.trim()) { S.showErr = true; render(); const f = document.getElementById('cashref'); if (f) f.focus(); return; }
    S.confirmCash = true; render(); const b = document.getElementById('cash-no'); if (b) b.focus(); return;
  }
  if (t.closest('#cash-no')) { S.confirmCash = false; render(); return; }
  if (t.closest('#cash-yes')) { S.confirmCash = false; S.cashDone = true; S.scn = 'confirmed'; render(); window.scrollTo({ top: 0 }); toast('Año cobrado y confirmado.'); return; }
  if (t.closest('#theme')) { toggleTheme(); return render(); }
  if (t.closest('#burger')) { openDrawer(sidebarHtml(S.screen[0] === 'd' || (isTerms() && S.termsBack === 'd-terminos') ? [...NAVS, NAVD_EXTRA] : isStaff() ? NAVS : NAVA, S.screen[0] === 'd' || (isTerms() && S.termsBack === 'd-terminos') ? 'ajustes' : isStaff() ? 'facturacion' : 'pagos', {}, true)); return; }
  if ((el = t.closest('[data-nav]')) && !el.closest('.drawer')) return toast('Fuera del alcance de este mockup.');
  if ((el = t.closest('[data-tab]'))) { if (el.dataset.tab !== 'account') toast('Fuera del alcance de este mockup.'); return; }
});
document.addEventListener('keydown', e => { if (e.key === 'Escape' && S.confirmDiscard) { S.confirmDiscard = false; render(); } if (e.key === 'Enter' && e.target.id === 'dz') { S.file = !S.file; render(); } });
render();

</script>


```
