---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Facturación · Cobranza y corridas
rol: Administrativo, Director
archivo original: GestionCobranzaYCorridas.html
artifact: https://claude.ai/artifact/KVoqkJQgV9smcjkeZ1dLoF
diseño: Vidrio Líquido 2.0
estado: mockup aprobado, sin implementar
---

# Gestión · Cobranza y corridas

Resuelve **V2-15** del [[Propuesta - Motor de facturación v2|Motor de facturación v2]] (§8.4, §8.13, §9.2–9.7, D-122, D-127, D-154, D-160, D-165, D-169, D-181): saldo en el padrón y en el legajo, revisión de transferencias, pagos pendientes de pasarela, contracargos y devoluciones, notas de crédito con aprobación del director, historial de cobranza y corridas de facturación. Extiende el lenguaje de [[Alumno · Cuenta corriente]]. Hecho el 07/10/2026.

## Qué muestra

- **Padrón de alumnos**: columna **Saldo** siempre con monto ("Debe $1.567.500" danger con "$600.000 vencido" debajo; "Debe" neutro sin vencido; "A favor" success; "Al día $0"), filtro Excel en el encabezado (Con deuda vencida / Debe sin vencido / Al día / A favor), columna "Estado de pago", carga progresiva.
- **Legajo › Financiero**: hero de saldo (palabra primero, vencido / por vencer / en revisión, estado por inscripción), **extracto** con saldo corrido y "Nota de crédito" en facturas impagas, y sección colapsable **Historial de cobranza** (D-122): por inscripción, cada cambio Al día → Con deuda vencida → Suspendida con fecha, quién y motivo.
- **Cobranza** (reemplaza Facturación): tabs *Transferencias* · *Pagos de pasarela* · *Contracargos y devoluciones* · *Notas de crédito*.
  - Transferencias: tabla más vieja primero (monto declarado, fecha de transferencia, n.º de operación, subido, **Plazo**: A tiempo / Parcialmente a tiempo / Cubre vencidas / Subido tarde). "Revisar" abre página propia: comprobante + datos declarados a la izquierda; monto acreditado y fecha verificada a la derecha, bloque **"Qué pasa al aprobar"** calculado en vivo (documentos completos del más vencido al más nuevo, lo que no alcanza sigue impago y sale de revisión, sobrante a favor), Aprobar deshabilitado sin monto o con fecha futura, Rechazar con motivo.
  - Pasarela: pagos de Mercado Pago sin confirmar, horas desde el inicio y "Consultar estado".
  - Contracargos y devoluciones: contracargo (pago revertido, la deuda vuelve con su vencimiento original), disputa (N7: el pago sigue aprobado), devolución de saldo a favor pendiente del director / devuelta.
  - Notas de crédito: lista con estado y motivo de rechazo; **Nueva nota de crédito** (página propia): factura (pagadas y con comprobante en revisión deshabilitadas con motivo), motivo Error de facturación / Cancelación / Beca retroactiva (% sobre el precio de lista de la cuota elegida; solo cuotas), justificación, resultado "queda Cancelada" o "queda Pagada" (D-127, D-167) y violación inline si supera el saldo.
- **Aprobaciones** (director): bandeja única de `AuthorizationRequest` (notas de crédito, devoluciones, propuestas de configuración, más los trámites existentes) con "Ver y decidir"; la de nota de crédito muestra el efecto en el saldo y Aprobar / Rechazar con motivo.
- **Corridas de facturación**: alertas arriba (reintentos agotados con causa y acción; fallidos que se reintentan solos; vigía "la emisión no corrió" con simulación obligatoria para el director; borradores esperando revisión). Tabs *Emisión mensual* (corridas reales y simulaciones) · *Procesos nocturnos* (9 pasos por noche con procesados / omitidos / con error).
  - Detalle de corrida: contadores que filtran (Todos / Emitida / No corresponde / Ya emitida / Fallida / Reintentos agotados), tabla por alumno con motivo legible + código, intentos "2 de 5", próximo reintento y **Reintentar** por ítem.
  - Modo revisión: borradores agrupados por carrera/curso y tipo con diferencia contra el mes anterior, selección por grupo, barra sticky con totales de la selección, **Aprobar y emitir N** con confirmación (resumen de monto y vencimiento, comentario opcional) y Descartar con motivo.
  - Simulación: misma tabla sin selección, alertas (año sin vencimiento → fila "No se emite" fuera del total; aumento atípico), y para el director en el escenario "no corrió", **Emitir octubre**.
- Switches de mockup (no son UI real): rol Administrativo/Director, pantalla, escenario de octubre (con fallos / modo revisión / no corrió).

## Componentes a usar

- `PageContainer`, `Sidebar`/`MobileMenu` (grupo "Facturación" con Cobranza, Corridas, Configuración), `TopHeader`, `Breadcrumb` (legajo), `ThemeToggle`, `NotificationBell`.
- `GlassCard` + `Table` (cards por fila < 768px), `StatusPill` (Vencida/Suspendida/Reintentos agotados danger; Pendiente/Fallida/Pendiente del director warning; Emitida/Aprobado/Al día success; En revisión/No corresponde/Ya emitida/Cancelada neutral), `Tabs` `segmented`, `StatCard` (contadores clickeables), `Button` (`gradient` único por vista, `outline`, `ghost`, `destructive`), `Input`, `Select`, `Textarea`, `toast`, `Skeleton`, `EmptyState`.
- `ModalMotivo` para rechazar transferencia, rechazar nota de crédito y descartar borradores; `Dialog` de confirmación para emitir borradores en lote.
- `AnioColumnFilter`/`EstadoColumnFilter`/`SortableColumnHeader` (hoy dominio alumno) → **subir a `components/table/`** porque los usan Padrón, Cobranza y Corridas; el popover se renderiza con `ui/popover` (portal), no dentro del contenedor con scroll.
- **Componente nuevo:** `CurrentAccountBalance` (ya previsto en V2-14, se reusa en el legajo) y `CurrentAccountStatementTable` con columna de acción.
- **Componente nuevo:** `CollectionStatusTimeline` (historial de cobranza): no hay línea de tiempo en el catálogo.
- **Componente nuevo:** `PaymentAllocationPreview` ("Qué pasa al aprobar"), pariente de `TransferOutcomeList` de V2-14.
- **Componente nuevo:** `MonthlyInvoiceRunItemsTable` + `DraftInvoiceBatchBar` (selección por grupo con barra sticky).
- Se elimina `AdministrativoFacturacion.jsx` y sus modales hechos a mano (migran a `ModalMotivo`).

## Revisión ux-advisor

**Previa — aplicado:** grupo "Facturación" en el sidebar con tres ítems (Cobranza, Corridas, Configuración), nunca tabs dentro de tabs; Aprobaciones como única superficie de decisión del director (la card de tema es read-only con "Ver en Aprobaciones"); los borradores de la emisión se aprueban en Corridas, no en Aprobaciones; procesos nocturnos como tab secundaria; tabla (no cards) para transferencias con pill corta y explicación en la página de revisión; card de tema con una sola franja de estado; legajo Financiero = hero + extracto + "Historial de cobranza" colapsable (sin tercer nivel de tabs); saldo siempre con monto; `violations[]` solo inline; beca con pago anual deshabilitada antes de enviar; EmptyStates.
**Previa — descartado:** "tabs `line` vs `segmented`": el advisor leyó un worktree desactualizado; en `origin/develop` `components.md` dice `segmented` (nunca `line`), igual que el mockup aprobado de Cuenta corriente. "Padrón es una lista, no Table": se mockea como `Table` con filtro Excel en Saldo (opción A del advisor), queda como decisión de Gabriel.
**Posterior — aplicado:** confirmación antes de emitir borradores en lote; selección real de borradores (checkboxes con estado, CTA y totales de la selección, "Deseleccionar todo"); popover del filtro fuera del contenedor con scroll; quitados los íconos de filtro sin comportamiento; carga progresiva en el padrón; Aprobar pago deshabilitado sin monto o con fecha futura; beca retroactiva calculada sobre el precio de lista de la cuota elegida y solo cuotas; legajo con `TopHeader` (burger y campana) en vez de controles dentro de la card; fila de simulación "No se emite" fuera del total; badge de nocturnos fijo por noches con error; contador "Todos" con `aria-pressed`.
**Posterior — pendiente:** estados de error con reintento por tab (patrón React Query en la implementación).

## Aprobado por Gabriel 2026-10-07

- **Notas de crédito y devoluciones según quién las crea (decisión 3):** las que crea el director se emiten directo; las del administrativo van a Aprobaciones y no tienen efecto hasta que el director las aprueba. Registrado como **D-216** (bitácora B-221). Relacionadas del mismo día que esta pantalla ya refleja o debe reflejar: NC de la baja automática (D-203); cuotas de meses posteriores a la baja canceladas con NC aprobada por el director (D-204); revocar una aprobación de pago, solo el director (D-206); efectivo sin elegir facturas, con vista previa de lo que cubre antes de confirmar (D-207); devolución de un saldo de varios pagos repartida del más nuevo al más viejo, cada parte por su medio (D-209).

**Segunda tanda (2026-10-07): mockup aprobado, sin implementar.** Gabriel aprobó el resto:
- **Sidebar (decisión 1, D-219):** grupo "Facturación" con Cobranza, Corridas y Configuración; "Facturación" del administrativo pasa a "Cobranza".
- **Padrón (decisión 2, D-220):** tabla con filtro tipo Excel por saldo; los filtros de columna se suben a `components/` como reutilizables.
- **Borradores (decisión 4, D-222):** los del modo revisión se aprueban en lote desde Corridas, no por Aprobaciones.
- **Aprobaciones (decisión 5, D-221):** bandeja única del director para todo (NC, devoluciones, propuestas de configuración y precios, descuentos y becas).

## Decisiones que requieren aprobación de Gabriel

1. **Aprobada 2026-10-07 (D-219).** Sidebar: grupo "Facturación" con **Cobranza / Corridas / Configuración** en los dos roles; "Facturación" del administrativo pasa a ser Cobranza.
2. **Aprobada 2026-10-07 (D-220).** Padrón migra a `Table` con filtro Excel en Saldo (hoy es lista) y los filtros de columna se suben a `components/`.
3. **Aprobada 2026-10-07 (D-216).** Las notas de crédito y devoluciones que crea **el director** se emiten directo; las del administrativo van a Aprobaciones.
4. **Aprobada 2026-10-07 (D-222).** Los borradores **no** pasan por Aprobaciones: los aprueban en lote director o administrativo desde Corridas (D-110).
5. **Aprobada 2026-10-07 (D-221).** Aprobaciones del director pasa a ser una bandeja única (tabla con tipo) que reemplaza las secciones con StatCards de hoy.

## Código fuente

```html
<title>Cobranza y corridas</title>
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
  { id: 'configuracion', label: 'Configuración', icon: 'sliders' });
NAV.director.splice(6, 2,
  { id: 'financiero', label: 'Financiero', icon: 'chart' },
  { group: 'Facturación' },
  { id: 'cobranza', label: 'Cobranza', icon: 'wallet' },
  { id: 'corridas', label: 'Corridas', icon: 'refresh' },
  { id: 'configuracion', label: 'Configuración', icon: 'sliders' });
const _renderSidebar = renderSidebar;
renderSidebar = function (role, activeId, counts) {
  const items = NAV[role].map(i => i.group ? `<div class="navgroup">${i.group}</div>` : `<button class="navitem ${i.id === activeId ? 'active' : ''}" data-nav="${i.id}" ${i.id === activeId ? 'aria-current="page"' : ''}>${svg(i.icon)}<span>${i.label}</span>${counts && counts[i.id] ? `<span class="ncount">${counts[i.id]}</span>` : ''}</button>`).join('');
  return `<div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b></div><nav class="nav" aria-label="Principal">${items}</nav><div class="spacer"></div><button class="navitem">${svg('out')}<span>Cerrar sesión</span></button>`;
};

const STUDENTS = [
  { id: 's1', name: 'Suárez, Valentina', dni: '42.318.907', enr: 'Enfermería · Primeros Auxilios', balance: -1567500, overdue: 600000, standing: 'Suspendida' },
  { id: 's2', name: 'Gómez, Martín', dni: '41.902.554', enr: 'Enfermería', balance: -1150000, overdue: 600000, standing: 'Con deuda vencida', review: 1150000 },
  { id: 's3', name: 'Fernández, Lucía', dni: '43.770.120', enr: 'Radiología', balance: -520000, overdue: 0 },
  { id: 's4', name: 'Herrera, Tomás', dni: '40.115.873', enr: 'Enfermería', balance: 0, overdue: 0 },
  { id: 's5', name: 'Ríos, Camila', dni: '44.208.331', enr: 'Acompañante Terapéutico', balance: 100000, overdue: 0 },
  { id: 's6', name: 'Benítez, Joaquín', dni: '39.874.006', enr: 'Radiología', balance: -1040000, overdue: 520000, standing: 'Con deuda vencida' },
  { id: 's7', name: 'Medina, Sofía', dni: '42.660.418', enr: 'Enfermería · beca 50%', balance: 0, overdue: 0 },
  { id: 's8', name: 'Paz, Agustín', dni: '41.337.290', enr: 'Primeros Auxilios', balance: -180000, overdue: 0 },
  { id: 's9', name: 'Ledesma, Florencia', dni: '43.051.776', enr: 'Enfermería · pago anual', balance: 0, overdue: 0 },
  { id: 's10', name: 'Acosta, Nicolás', dni: '40.982.513', enr: 'Radiología', balance: 35000, overdue: 0 }
];
const saldoKind = (s) => s.balance < 0 ? (s.overdue > 0 ? 'OVERDUE' : 'OWES') : s.balance > 0 ? 'FAVOR' : 'ZERO';
const SALDO_KINDS = { OVERDUE: 'Con deuda vencida', OWES: 'Debe (sin vencido)', ZERO: 'Al día', FAVOR: 'A favor' };
function saldoCell(s) {
  const k = saldoKind(s);
  if (k === 'OVERDUE') return `<div class="bal"><span class="amt danger">Debe ${money(s.balance)}</span><small>${money(s.overdue)} vencido</small></div>`;
  if (k === 'OWES') return `<div class="bal"><span class="amt">Debe ${money(s.balance)}</span><small>nada vencido</small></div>`;
  if (k === 'FAVOR') return `<div class="bal"><span class="amt success">A favor ${money(s.balance)}</span></div>`;
  return `<div class="bal"><span class="amt muted">Al día $0</span></div>`;
}

const TRANSFERS = [
  { id: 't1', student: 'Gómez, Martín', dni: '41.902.554', docs: 'Cuota sep + recargo + cuota oct', amount: 1150000, date: '08/10/2026', op: '000184467231', uploaded: '08/10/2026 21:14', plazo: 'MIXED' },
  { id: 't2', student: 'Fernández, Lucía', dni: '43.770.120', docs: 'Cuota oct 2026', amount: 520000, date: '07/10/2026', op: '30-7781-2201', uploaded: '07/10/2026 10:02', plazo: 'ON_TIME' },
  { id: 't3', student: 'Benítez, Joaquín', dni: '39.874.006', docs: 'Cuota sep 2026', amount: 300000, date: '05/10/2026', op: '000183990418', uploaded: '06/10/2026 18:40', plazo: 'OVERDUE' },
  { id: 't4', student: 'Paz, Agustín', dni: '41.337.290', docs: 'Cuota sep 2026 (curso)', amount: 180000, date: '09/09/2026', op: '000179002655', uploaded: '12/09/2026 09:31', plazo: 'LATE' }
];
const PLAZO = {
  ON_TIME: { label: 'A tiempo', tone: 'success' },
  MIXED: { label: 'Parcialmente a tiempo', tone: 'warning' },
  OVERDUE: { label: 'Cubre vencidas', tone: 'danger' },
  LATE: { label: 'Subido tarde', tone: 'danger' }
};

const GATEWAY = [
  { student: 'Ríos, Camila', docs: 'Matrícula 2027', amount: 500000, started: '06/10/2026 23:48', raw: 'in_process', hours: 33 },
  { student: 'Herrera, Tomás', docs: 'Cuota oct 2026', amount: 550000, started: '07/10/2026 02:10', raw: 'pending', hours: 7 }
];
const REVERSALS = [
  { kind: 'Contracargo', student: 'Acosta, Nicolás', ref: 'Mercado Pago 88120934 · cuota ago', amount: 520000, date: '28/09/2026', status: ['danger', 'Revertido'], note: 'La cuota de agosto volvió a Vencida con su fecha original (10/08).' },
  { kind: 'Disputa', student: 'Medina, Sofía', ref: 'Mercado Pago 88433102 · cuota sep', amount: 275000, date: '03/10/2026', status: ['neutral', 'En disputa'], note: 'El pago sigue aprobado hasta que Mercado Pago resuelva.' },
  { kind: 'Devolución', student: 'Ríos, Camila', ref: 'Saldo a favor de la cuenta', amount: 100000, date: '06/10/2026', status: ['warning', 'Pendiente del director'], note: 'Pedida en Secretaría. Se transfiere a la cuenta del alumno.' },
  { kind: 'Devolución', student: 'Acosta, Nicolás', ref: 'Sobrepago transferencia sep', amount: 35000, date: '15/09/2026', status: ['success', 'Devuelta'], note: 'Transferida el 18/09/2026, op. 000180113244.' }
];
const CREDIT_NOTES = [
  { num: 'Sin número', student: 'Suárez, Valentina', invoice: 'F-00002104 · cuota oct', reason: 'Error de facturación', amount: 467500, by: 'Romina Castro (Adm.)', status: ['warning', 'Pendiente del director'] },
  { num: 'Sin número', student: 'Medina, Sofía', invoice: 'F-00002088 · cuota oct', reason: 'Beca retroactiva 50%', amount: 275000, by: 'Romina Castro (Adm.)', status: ['warning', 'Pendiente del director'] },
  { num: 'NC-00000031', student: 'Benítez, Joaquín', invoice: 'ND-00000198 · recargo ago', reason: 'Recargo anulado por fecha de pago', amount: 52000, by: 'Automática', status: ['success', 'Emitida'] },
  { num: 'NC-00000029', student: 'Herrera, Tomás', invoice: 'F-00001871 · cuota sep', reason: 'Cancelación', amount: 550000, by: 'Lic. Andrea Molina (Dir.)', status: ['success', 'Emitida'] },
  { num: 'Sin número', student: 'Paz, Agustín', invoice: 'F-00001990 · cuota sep', reason: 'Error de facturación', amount: 180000, by: 'Romina Castro (Adm.)', status: ['danger', 'Rechazada'], rej: 'El curso se cursó completo en septiembre; la cuota corresponde.' }
];

const EXTRACT = [
  { date: '07/10/2026', concept: 'Nota de débito ND-00000214 · recargo por mora', sub: 'Recargo de la cuota de sep (1 mes)', debit: 50000, bal: -1567500, inv: { id: 'ND-00000214', status: ['danger', 'Vencida'] } },
  { date: '01/10/2026', concept: 'Factura F-00002104 · cuota oct 2026', sub: 'Enfermería · promoción reinscripción 15% · cuota 1 de 3', debit: 467500, bal: -1517500, inv: { id: 'F-00002104', status: ['warning', 'Pendiente'], nc: true } },
  { date: '01/10/2026', concept: 'Factura F-00002105 · cuota oct 2026', sub: 'Primeros Auxilios', debit: 180000, bal: -1050000, inv: { id: 'F-00002105', status: ['warning', 'Pendiente'] } },
  { date: '22/09/2026', concept: 'Pago aprobado · transferencia', sub: 'Pagado el 19/09 · registrado el 22/09 · op. 000180554120', credit: 180000, bal: -870000 },
  { date: '10/09/2026', concept: 'Factura F-00001977 · cuota sep 2026', sub: 'Enfermería', debit: 550000, bal: -1050000, inv: { id: 'F-00001977', status: ['danger', 'Vencida'] } },
  { date: '01/09/2026', concept: 'Factura F-00001978 · cuota sep 2026', sub: 'Primeros Auxilios', debit: 180000, bal: -500000, inv: { id: 'F-00001978', status: ['success', 'Pagada'] } },
  { date: '18/08/2026', concept: 'Nota de crédito NC-00000022 · error de facturación', sub: 'Sobre F-00001850 (matrícula duplicada)', credit: 320000, bal: -320000 },
  { date: '10/08/2026', concept: 'Factura F-00001850 · matrícula 2.º cuatrimestre', sub: 'Enfermería · cancelada por nota de crédito', debit: 320000, bal: -640000, inv: { id: 'F-00001850', status: ['neutral', 'Cancelada'] } }
];

const HISTORY = [
  { enr: 'Tecnicatura Superior en Enfermería', current: ['danger', 'Suspendida'], events: [
    { tone: 'danger', label: 'Suspendida', date: '10/10/2026', who: 'Proceso nocturno', why: 'Cuota de septiembre con 30 días de atraso (gracia de la política de mora vigente: 30 días). Bloquea inscripción a materias y mesas.' },
    { tone: 'warning', label: 'Con deuda vencida', date: '11/09/2026', who: 'Proceso nocturno', why: 'Venció la cuota de septiembre (F-00001977) sin pago.' },
    { tone: 'success', label: 'Al día', date: '04/03/2026', who: 'Alta de inscripción', why: 'Inscripción 2026 confirmada.' }
  ]},
  { enr: 'Curso de Primeros Auxilios', current: ['success', 'Al día'], events: [
    { tone: 'success', label: 'Al día', date: '22/09/2026', who: 'Aprobación de transferencia (R. Castro)', why: 'Se pagó la cuota de septiembre.' },
    { tone: 'warning', label: 'Con deuda vencida', date: '11/09/2026', who: 'Proceso nocturno', why: 'Venció la cuota de septiembre del curso.' },
    { tone: 'success', label: 'Al día', date: '03/08/2026', who: 'Alta de inscripción', why: 'Inscripción al curso confirmada.' }
  ]}
];

const RESULT = {
  ISSUED: { label: 'Emitida', tone: 'success' },
  NOT_APPLICABLE: { label: 'No corresponde', tone: 'neutral' },
  ALREADY_ISSUED: { label: 'Ya emitida', tone: 'neutral' },
  FAILED: { label: 'Fallida', tone: 'warning' },
  RETRIES_EXHAUSTED: { label: 'Reintentos agotados', tone: 'danger' }
};
const RUN_ITEMS = [
  { id: 'i1', student: 'Benítez, Joaquín', enr: 'Tecnicatura en Radiología', result: 'RETRIES_EXHAUSTED', detail: 'No hay precio de cuota de Radiología para octubre 2026.', code: 'PRICE_NOT_CONFIGURED', tries: '5 de 5', next: '—' },
  { id: 'i2', student: 'Fernández, Lucía', enr: 'Tecnicatura en Radiología', result: 'FAILED', detail: 'Se cortó la conexión con la base durante la emisión.', code: 'TRANSIENT_DATABASE_ERROR', tries: '2 de 5', next: 'hoy 14:30' },
  { id: 'i3', student: 'Ríos, Camila', enr: 'Acompañante Terapéutico', result: 'FAILED', detail: 'El año lectivo 2026 no tiene vencimiento de cuota configurado.', code: 'TERM_NOT_CONFIGURED', tries: '1 de 5', next: 'hoy 15:00' },
  { id: 'i4', student: 'Suárez, Valentina', enr: 'Tecnicatura Superior en Enfermería', result: 'NOT_APPLICABLE', detail: 'Inscripción suspendida: no recibe cargos nuevos.', code: 'SUSPENDED_OR_WITHDRAWN', tries: '—', next: '—' },
  { id: 'i5', student: 'Ledesma, Florencia', enr: 'Tecnicatura Superior en Enfermería', result: 'NOT_APPLICABLE', detail: 'Tiene el pago anual 2026 confirmado.', code: 'ANNUAL_UPFRONT_CONFIRMED', tries: '—', next: '—' },
  { id: 'i6', student: 'Herrera, Tomás', enr: 'Tecnicatura Superior en Enfermería', result: 'ALREADY_ISSUED', detail: 'La cuota de octubre ya se había emitido en el alta tardía (F-00002090).', code: 'ALREADY_ISSUED', tries: '—', next: '—' },
  { id: 'i7', student: 'Gómez, Martín', enr: 'Tecnicatura Superior en Enfermería', result: 'ISSUED', detail: 'F-00002101 · cuota oct 2026 · $550.000', tries: '1', next: '—' },
  { id: 'i8', student: 'Medina, Sofía', enr: 'Tecnicatura Superior en Enfermería', result: 'ISSUED', detail: 'F-00002088 · cuota oct 2026 · $275.000 (beca 50%)', tries: '1', next: '—' },
  { id: 'i9', student: 'Paz, Agustín', enr: 'Curso de Primeros Auxilios', result: 'NOT_APPLICABLE', detail: 'Alcanzó el tope de 4 cuotas del curso.', code: 'INSTALLMENT_CAP_REACHED', tries: '—', next: '—' },
  { id: 'i10', student: 'Acosta, Nicolás', enr: 'Tecnicatura en Radiología', result: 'ISSUED', detail: 'F-00002111 · cuota oct 2026 · $520.000', tries: '1', next: '—' }
];
const RUN_TOTALS = { ISSUED: 412, NOT_APPLICABLE: 37, ALREADY_ISSUED: 5, FAILED: 2, RETRIES_EXHAUSTED: 1 };

const DRAFT_GROUPS = [
  { id: 'g1', name: 'Tecnicatura Superior en Enfermería', type: 'Cuota mensual', count: 212, unit: 550000, prev: 550000, total: 112475000, note: 'Incluye 14 con descuento' },
  { id: 'g2', name: 'Tecnicatura Superior en Enfermería', type: 'Matrícula 2.º cuatrimestre', count: 9, unit: 320000, prev: null, total: 2880000, note: 'Ingresantes de agosto' },
  { id: 'g3', name: 'Tecnicatura en Radiología', type: 'Cuota mensual', count: 98, unit: 520000, prev: 480000, total: 50960000, note: 'Aumento vigente desde 01/10/2026' },
  { id: 'g4', name: 'Acompañante Terapéutico', type: 'Cuota mensual', count: 61, unit: 410000, prev: 410000, total: 25010000, note: '' },
  { id: 'g5', name: 'Curso de Primeros Auxilios', type: 'Cuota mensual', count: 66, unit: 180000, prev: 180000, total: 11880000, note: '' }
];

const NIGHTS = [
  { date: '07/10/2026', status: ['success', 'Completado'], dur: '4 min 12 s' },
  { date: '06/10/2026', status: ['warning', 'Completado con errores'], dur: '4 min 40 s' },
  { date: '05/10/2026', status: ['success', 'Completado'], dur: '3 min 58 s' }
];
const STEPS = [
  ['Consistencia de cuentas', 1204, 0, 1, 'Cuenta de Acosta, Nicolás: el saldo no coincide con los movimientos (diferencia $35.000). Quedó fuera de los pasos siguientes.'],
  ['Sincronización con pasarelas', 3, 0, 0, ''],
  ['Vencimiento de pagos anuales', 2, 0, 0, ''],
  ['Detección de facturas vencidas', 41, 6, 0, '6 en revisión de comprobante: no se vencen.'],
  ['Recargos por mora', 38, 0, 0, ''],
  ['Estado de pago de inscripciones', 52, 1, 0, ''],
  ['Bajas al cierre de ciclo', 0, 0, 0, ''],
  ['Imputación del saldo a favor', 7, 1, 0, ''],
  ['Avisos', 64, 0, 0, '']
];

const INBOX = [
  { id: 'a1', type: 'Nota de crédito', what: 'Suárez, Valentina · F-00002104 cuota oct · error de facturación', by: 'Romina Castro', amount: 467500, when: '07/10/2026', go: 'decide-nc' },
  { id: 'a2', type: 'Nota de crédito', what: 'Medina, Sofía · F-00002088 cuota oct · beca retroactiva 50%', by: 'Romina Castro', amount: 275000, when: '06/10/2026', go: 'decide-nc' },
  { id: 'a3', type: 'Devolución', what: 'Ríos, Camila · saldo a favor', by: 'Romina Castro', amount: 100000, when: '06/10/2026', go: 'decide-nc' },
  { id: 'a4', type: 'Configuración · Mora', what: 'Recargo mensual de 5% a 6% desde 01/11/2026', by: 'Romina Castro', amount: null, when: '05/10/2026', go: 'config', expires: 'Vence 01/11' },
  { id: 'a5', type: 'Egreso', what: 'Herrera, Tomás · Tecnicatura Superior en Enfermería', by: 'Secretaría', amount: null, when: '02/10/2026', go: 'other' }
];

const state = {
  role: 'administrativo', view: 'padron', drawer: false,
  saldoFilter: new Set(Object.keys(SALDO_KINDS)), filterOpen: false, search: '',
  cobTab: 'transfers', transfer: 't1', verified: '1150000', verifiedDate: '2026-10-08', handled: new Set(),
  runScn: 'failed', runTab: 'monthly', resultFilter: 'ALL', retried: new Set(), discarded: new Set(), approvedDrafts: false, simulated: false,
  historyOpen: true, selDrafts: new Set(['g1','g2','g3','g4','g5']), ncReason: 'BILLING_ERROR', ncInvoice: 'F-00002104', ncPct: '50', night: 1, decided: new Set(), dialog: null
};

function counts() {
  const c = { cobranza: TRANSFERS.filter(t => !state.handled.has(t.id)).length };
  if (state.role === 'director') c.aprobaciones = INBOX.filter(a => !state.decided.has(a.id)).length;
  if (state.runScn !== 'review' || !state.approvedDrafts) c.corridas = state.runScn === 'failed' ? RUN_ITEMS.filter(i => i.result === 'RETRIES_EXHAUSTED' && !state.retried.has(i.id)).length || '' : '1';
  return c;
}
const navActive = () => ({ padron: 'alumnos', legajo: 'alumnos', cobranza: 'cobranza', review: 'cobranza', 'nc-new': 'cobranza', corridas: 'corridas', run: 'corridas', drafts: 'corridas', sim: 'corridas', inbox: 'aprobaciones', 'decide-nc': 'aprobaciones' }[state.view]);

function mockbar() {
  const v = (id, l) => `<button class="chip" data-view="${id}" aria-pressed="${state.view === id}">${l}</button>`;
  return `<div class="mockbar"><b>Mockup · rol</b>
    <button class="chip" data-role="administrativo" aria-pressed="${state.role === 'administrativo'}">Administrativo</button>
    <button class="chip" data-role="director" aria-pressed="${state.role === 'director'}">Director</button>
    <b style="margin-left:8px">Pantalla</b>${v('padron', 'Padrón')}${v('legajo', 'Legajo')}${v('cobranza', 'Cobranza')}${v('corridas', 'Corridas')}${state.role === 'director' ? v('inbox', 'Aprobaciones') : ''}
  </div>`;
}

function viewPadron() {
  const list = STUDENTS.filter(s => state.saldoFilter.has(saldoKind(s)) && (!state.search || (s.name + s.dni).toLowerCase().includes(state.search.toLowerCase())));
  const filtered = state.saldoFilter.size < 4;
  const pop = state.filterOpen ? `<div class="fpop" role="dialog" aria-label="Filtrar por saldo">
      <label><input type="checkbox" class="check" data-fall ${state.saldoFilter.size === 4 ? 'checked' : ''}> Seleccionar todo</label><hr>
      ${Object.entries(SALDO_KINDS).map(([k, l]) => `<label><input type="checkbox" class="check" data-fk="${k}" ${state.saldoFilter.has(k) ? 'checked' : ''}> ${l}</label>`).join('')}
    </div>` : '';
  const rows = list.map(s => `<tr class="row" data-open-legajo="${s.id}" style="cursor:pointer">
      <td class="c-pl person"><b>${s.name}</b><small>DNI ${s.dni}</small></td>
      <td>${s.enr}</td>
      <td>${s.standing ? pill(s.standing === 'Suspendida' ? 'danger' : 'warning', s.standing) : pill('success', 'Al día')}</td>
      <td class="num c-pr">${saldoCell(s)}</td></tr>`).join('');
  const cards = list.map(s => `<div class="mcard" data-open-legajo="${s.id}"><div class="top"><div class="person"><b>${s.name}</b><small>${s.enr}</small></div>${saldoCell(s)}</div><div class="bot"><span>DNI ${s.dni}</span>${s.standing ? pill(s.standing === 'Suspendida' ? 'danger' : 'warning', s.standing) : pill('success', 'Al día')}</div></div>`).join('');
  return `${renderTopbar('Padrón de alumnos', '1.204 alumnos activos')}
    <div class="glass" style="padding:16px;display:flex;flex-direction:column;gap:12px">
      <div class="row-between"><div class="search">${svg('search')}<input class="input" id="pad-search" placeholder="Buscar por nombre, apellido, DNI o legajo…" value="${esc(state.search)}"></div>
      ${state.role === 'administrativo' ? '<button class="btn gradient">Nuevo alumno</button>' : ''}</div>
      ${tabs('ptabs', [{ id: 'a', label: 'Activos' }, { id: 'e', label: 'Egresados' }, { id: 'b', label: 'Bajas' }], 'a', 'ptab')}
    </div>
    <div style="position:relative"><div style="position:absolute;right:14px;top:34px;z-index:20">${pop}</div><div class="glass tablecard wide"><div class="tscroll"><table>
      <thead><tr><th class="c-pl">Alumno</th><th>Inscripciones</th><th>Estado de pago</th><th class="num c-pr th-rel"><button class="thf ${filtered ? 'on' : ''}" id="saldo-filter" aria-expanded="${state.filterOpen}">Saldo ${svg('filter')}</button></th></tr></thead>
      <tbody>${rows || `<tr><td colspan="4"><div class="empty"><div class="eico">${svg('search')}</div><b>Ningún alumno con ese saldo</b><p>Cambiá el filtro de la columna Saldo.</p></div></td></tr>`}</tbody></table></div>
      <div class="cards">${cards}</div>
      <div class="loadmore"><button class="btn ghost sm">Mostrando ${list.length} de 1.204 · Ver más</button></div>
      <div class="help">${svg('info')}<span>El saldo es por persona (todas sus inscripciones). "Vencido" es lo que pasó su fecha de vencimiento sin pago.</span></div>
    </div></div>`;
}

function viewLegajo() {
  const rows = EXTRACT.map(e => `<tr class="row"><td class="c-pl mono">${e.date}</td>
      <td class="concept"><b>${e.concept}</b><small>${e.sub}</small></td>
      <td>${e.inv ? pill(e.inv.status[0], e.inv.status[1]) : ''}</td>
      <td class="num mono">${e.debit ? money(e.debit) : ''}</td>
      <td class="num mono credit">${e.credit ? money(e.credit) : ''}</td>
      <td class="num mono ${e.bal < 0 ? 'bal-neg' : 'bal-pos'}">${e.bal < 0 ? '−' : ''}${money(e.bal)}</td>
      <td class="c-pr"><div class="actions">${e.inv && ['Pendiente', 'Vencida'].includes(e.inv.status[1]) ? `<button class="btn ghost xs" data-nc="${e.inv.id}">Nota de crédito</button>` : ''}</div></td></tr>`).join('');
  const cards = EXTRACT.map(e => `<div class="mcard"><div class="top"><div class="concept"><b>${e.concept}</b><small>${e.date} · ${e.sub}</small></div><span class="amt ${e.credit ? 'success' : ''}">${e.credit ? '+' : '−'}${money(e.debit || e.credit)}</span></div><div class="bot"><span>Saldo ${e.bal < 0 ? '−' : ''}${money(e.bal)}</span>${e.inv ? pill(e.inv.status[0], e.inv.status[1]) : ''}</div>${e.inv && ['Pendiente', 'Vencida'].includes(e.inv.status[1]) ? `<button class="btn outline xs" data-nc="${e.inv.id}" style="align-self:flex-start">Nota de crédito</button>` : ''}</div>`).join('');
  const hist = HISTORY.map(h => `<div class="stack" style="gap:10px"><div class="row-between"><b style="font-size:14px">${h.enr}</b>${pill(h.current[0], 'Hoy: ' + h.current[1])}</div>
      <ol class="timeline">${h.events.map(ev => `<li><span class="tdot ${ev.tone}"><i></i></span><div class="tbody"><div class="tt">${pill(ev.tone, ev.label, false)}<span class="mono" style="font-size:12.5px">${ev.date}</span><span class="hint">· ${ev.who}</span></div><small>${ev.why}</small></div></li>`).join('')}</ol></div>`).join('<hr style="border:0;border-top:1px solid var(--border);margin:4px 0">');
  return `<div class="crumb"><button data-view="padron">Alumnos</button><span>›</span><span>Suárez, Valentina</span></div>
    ${renderTopbar('Suárez, Valentina ' + pill('success', 'Activo'), 'DNI 42.318.907 · Legajo 2024-0317')}
    <div class="glass" style="padding:20px;display:flex;flex-direction:column;gap:16px">
      ${tabs('ltabs', [{ id: 'dp', label: 'Datos personales' }, { id: 'ac', label: 'Académico' }, { id: 'ev', label: 'Evaluación' }, { id: 'fi', label: 'Financiero' }], 'fi', 'ltab')}
      <div class="tabpanel stack" style="gap:16px">
        <div class="hero" style="padding:4px 0 0">
          <div><div class="label">Saldo de la cuenta corriente</div>
            <div class="verdict owes"><span class="word">Debe</span>${money(1567500)}</div>
            <div class="breakdown"><span class="over">Vencido <b>${money(600000)}</b></span><span>Por vencer <b>${money(967500)}</b></span><span>En revisión <b>$0</b></span></div></div>
          <div class="enrolls"><div class="enroll"><span>Enfermería</span>${pill('danger', 'Suspendida')}</div><div class="enroll"><span>Primeros Auxilios</span>${pill('success', 'Al día')}</div></div>
        </div>
        <div class="row-between"><h2 class="section-title">Extracto</h2><div class="select-wrap"><select class="select" id="ext-enr" aria-label="Filtrar por inscripción"><option>Todas las inscripciones</option><option>Enfermería</option><option>Primeros Auxilios</option></select>${svg('chev')}</div></div>
        <div class="glass tablecard wide" style="box-shadow:none"><div class="tscroll"><table>
          <thead><tr><th class="c-pl">Fecha</th><th>Concepto</th><th>Estado</th><th class="num">Débito</th><th class="num">Crédito</th><th class="num">Saldo</th><th class="c-pr"></th></tr></thead>
          <tbody>${rows}</tbody></table></div><div class="cards">${cards}</div>
          <div class="loadmore"><button class="btn ghost sm">Ver movimientos anteriores</button></div></div>
        <div class="glass" style="padding:0;box-shadow:none">
          <button class="row-between" id="hist-toggle" aria-expanded="${state.historyOpen}" style="width:100%;background:none;border:0;padding:16px 20px;cursor:pointer;text-align:left">
            <span><span class="section-title" style="display:block">Historial de cobranza</span><span class="hint">Cada cambio del estado de pago por inscripción, con fecha y motivo</span></span>
            <span class="chev" aria-expanded="${state.historyOpen}">${svg('chev')}</span></button>
          ${state.historyOpen ? `<div style="padding:0 20px 20px" class="stack">${hist}</div>` : ''}
        </div>
      </div>
    </div>`;
}

function viewCobranza() {
  const pending = TRANSFERS.filter(t => !state.handled.has(t.id));
  const t = [
    { id: 'transfers', label: 'Transferencias', count: pending.length || '', tone: 'warning' },
    { id: 'gateway', label: 'Pagos de pasarela', count: GATEWAY.length, tone: 'warning' },
    { id: 'reversals', label: 'Contracargos y devoluciones' },
    { id: 'notes', label: 'Notas de crédito' }
  ];
  let body = '';
  if (state.cobTab === 'transfers') {
    body = pending.length ? `<div class="glass tablecard wide"><div class="tscroll"><table>
      <thead><tr><th class="c-pl">Alumno</th><th>Qué paga</th><th class="num">Monto declarado</th><th>Fecha transf.</th><th>N.º de operación</th><th>Subido</th><th>Plazo</th><th class="c-pr"></th></tr></thead>
      <tbody>${pending.map(r => `<tr class="row"><td class="c-pl person"><b>${r.student}</b><small>DNI ${r.dni}</small></td><td>${r.docs}</td><td class="num amt">${money(r.amount)}</td><td class="mono">${r.date}</td><td class="mono">${r.op}</td><td class="mono" style="font-size:12.5px">${r.uploaded}</td><td>${pill(PLAZO[r.plazo].tone, PLAZO[r.plazo].label)}</td><td class="c-pr"><div class="actions"><button class="btn outline sm" data-review="${r.id}">Revisar</button></div></td></tr>`).join('')}</tbody></table></div>
      <div class="cards">${pending.map(r => `<div class="mcard"><div class="top"><div class="person"><b>${r.student}</b><small>${r.docs}</small></div><span class="amt">${money(r.amount)}</span></div><div class="bot"><span>Transf. ${r.date} · op. ${r.op}</span>${pill(PLAZO[r.plazo].tone, PLAZO[r.plazo].label)}</div><button class="btn outline sm" data-review="${r.id}" style="align-self:flex-start">Revisar</button></div>`).join('')}</div>
      <div class="help">${svg('info')}<span>Más viejo primero. "A tiempo": subido hasta el vencimiento con transferencia dentro del plazo, la factura no vence mientras se revisa. "Subido tarde": no evita el recargo.</span></div></div>`
      : `<div class="glass"><div class="empty"><div class="eico">${svg('check')}</div><b>No hay transferencias para revisar</b><p>Cuando un alumno suba un comprobante, aparece acá.</p></div></div>`;
  } else if (state.cobTab === 'gateway') {
    body = `<div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Alumno</th><th>Qué paga</th><th class="num">Monto</th><th>Iniciado</th><th>Estado en Mercado Pago</th><th class="c-pr"></th></tr></thead>
      <tbody>${GATEWAY.map((g, i) => `<tr class="row"><td class="c-pl person"><b>${g.student}</b></td><td>${g.docs}</td><td class="num amt">${money(g.amount)}</td><td class="mono">${g.started}</td><td>${pill(g.hours > 24 ? 'warning' : 'neutral', g.raw === 'in_process' ? 'En proceso' : 'Pendiente')} <span class="hint">hace ${g.hours} h</span></td><td class="c-pr"><div class="actions"><button class="btn outline sm" data-sync="${i}">Consultar estado</button></div></td></tr>`).join('')}</tbody></table></div>
      <div class="cards">${GATEWAY.map((g, i) => `<div class="mcard"><div class="top"><div class="person"><b>${g.student}</b><small>${g.docs}</small></div><span class="amt">${money(g.amount)}</span></div><div class="bot"><span>Iniciado ${g.started}</span>${pill('neutral', g.raw === 'in_process' ? 'En proceso' : 'Pendiente')}</div><button class="btn outline sm" data-sync="${i}" style="align-self:flex-start">Consultar estado</button></div>`).join('')}</div>
      <div class="help">${svg('info')}<span>Pagos iniciados en la pasarela que todavía no se confirmaron. El proceso nocturno los consulta solo; los que pasan el plazo se cancelan y las facturas siguen impagas.</span></div></div>`;
  } else if (state.cobTab === 'reversals') {
    body = `<div class="row-between"><span class="hint">Un contracargo anula el pago: la deuda vuelve. Una devolución sale del saldo a favor y la aprueba el director.</span><button class="btn outline sm">${svg('plus', 'style="width:14px;height:14px"')}Nueva devolución</button></div>
      <div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Tipo</th><th>Alumno</th><th>Sobre</th><th class="num">Monto</th><th>Fecha</th><th class="c-pr">Estado</th></tr></thead>
      <tbody>${REVERSALS.map(r => `<tr class="row"><td class="c-pl"><b>${r.kind}</b></td><td>${r.student}</td><td class="concept"><b style="font-weight:500">${r.ref}</b><small>${r.note}</small></td><td class="num amt">${money(r.amount)}</td><td class="mono">${r.date}</td><td class="c-pr">${pill(r.status[0], r.status[1])}</td></tr>`).join('')}</tbody></table></div>
      <div class="cards">${REVERSALS.map(r => `<div class="mcard"><div class="top"><div class="person"><b>${r.kind} · ${r.student}</b><small>${r.ref}</small></div><span class="amt">${money(r.amount)}</span></div><div class="bot"><span>${r.date}</span>${pill(r.status[0], r.status[1])}</div><small class="hint">${r.note}</small></div>`).join('')}</div></div>`;
  } else {
    body = `<div class="row-between"><span class="hint">Toda reducción de deuda es una nota de crédito aprobada por el director. La factura no se edita.</span><button class="btn gradient sm" data-nc="">${svg('plus', 'style="width:14px;height:14px"')}Nueva nota de crédito</button></div>
      <div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Número</th><th>Alumno</th><th>Sobre</th><th>Motivo</th><th class="num">Monto</th><th>Pedida por</th><th class="c-pr">Estado</th></tr></thead>
      <tbody>${CREDIT_NOTES.map(n => `<tr class="row"><td class="c-pl mono">${n.num}</td><td>${n.student}</td><td class="mono" style="font-size:12.5px">${n.invoice}</td><td>${n.reason}</td><td class="num amt">${money(n.amount)}</td><td>${n.by}</td><td class="c-pr">${pill(n.status[0], n.status[1])}${n.rej ? `<span class="reason">${n.rej}</span>` : ''}</td></tr>`).join('')}</tbody></table></div>
      <div class="cards">${CREDIT_NOTES.map(n => `<div class="mcard"><div class="top"><div class="person"><b>${n.student}</b><small>${n.invoice} · ${n.reason}</small></div><span class="amt">${money(n.amount)}</span></div><div class="bot"><span>${n.num} · ${n.by}</span>${pill(n.status[0], n.status[1])}</div>${n.rej ? `<span class="reason">${n.rej}</span>` : ''}</div>`).join('')}</div></div>`;
  }
  return `${renderTopbar('Cobranza', 'Pagos para revisar, correcciones y devoluciones')}
    ${tabs('ctabs', t, state.cobTab, 'cob')}
    <div class="tabpanel stack">${body}</div>`;
}

function allocation() {
  const v = parseFloat(String(state.verified).replace(/\./g, '').replace(',', '.')) || 0;
  const docs = [
    { label: 'Cuota sep 2026 · F-00001977', amount: 550000, due: '2026-09-10', dueTxt: '10/09' },
    { label: 'Recargo sep · ND-00000214', amount: 50000, due: '2026-09-21', dueTxt: '21/09' },
    { label: 'Cuota oct 2026 · F-00002101', amount: 550000, due: '2026-10-10', dueTxt: '10/10' }
  ];
  let left = v; const out = []; let stop = false;
  docs.forEach(d => {
    if (!stop && left >= d.amount) { left -= d.amount; out.push(`<div class="ln"><i class="success"></i><span><b>${d.label}:</b> queda Pagada (${money(d.amount)}).${d.due < state.verifiedDate ? ' No cuenta como pago a tiempo: venció el ' + d.dueTxt + '.' : ' Pago a tiempo.'}</span></div>`); }
    else { stop = true; out.push(`<div class="ln"><i class="warning"></i><span><b>${d.label}:</b> no se cubre completa, sigue impaga${d.due >= '2026-10-08' ? ' y sale de revisión: vence el ' + d.dueTxt + ' con su fecha original' : ''}.</span></div>`); }
  });
  if (left > 0) out.push(`<div class="ln"><i class="neutral"></i><span><b>${money(left)} quedan a favor</b> en la cuenta y se usan para la deuda más vencida.</span></div>`);
  if (!v) return `<div class="ln"><i class="neutral"></i><span>Cargá el monto que ves acreditado en el banco.</span></div>`;
  return out.join('');
}

function verifiedOk() { const v = parseFloat(String(state.verified).replace(/\./g, '').replace(',', '.')) || 0; return v > 0 && state.verifiedDate && state.verifiedDate <= '2026-10-07'; }
function viewReview() {
  const r = TRANSFERS.find(t => t.id === state.transfer);
  return `<button class="back" data-view="cobranza">${svg('back')}Volver a Cobranza</button>
    ${renderTopbar('Revisar transferencia', `${r.student} · subida el ${r.uploaded}`)}
    <div class="grid2">
      <div class="glass panel"><div class="row-between"><h2>Comprobante</h2><button class="link">Abrir en tamaño real</button></div>
        <div class="receipt"><div class="rhead"><b>Banco Nación</b><span>Comprobante de transferencia</span></div>
          <div class="rbig">${money(r.amount)}</div>
          <div class="rrow"><span>Fecha</span><span>${r.date} 20:57</span></div>
          <div class="rrow"><span>Operación</span><span>${r.op}</span></div>
          <div class="rrow"><span>Origen</span><span>Gómez Martín Ezequiel · CBU …4471</span></div>
          <div class="rrow"><span>Destino</span><span>Instituto Agustina Bermejo · alias AB.INSTITUTO.COBROS</span></div>
          <div class="rrow"><span>Concepto</span><span>Varios</span></div></div>
        <dl class="kv"><dt>Declaró</dt><dd class="mono">${money(r.amount)} · ${r.date} · op. ${r.op}</dd><dt>Qué paga</dt><dd>${r.docs}</dd><dt>Plazo</dt><dd>${pill(PLAZO[r.plazo].tone, PLAZO[r.plazo].label)}</dd></dl>
        <div class="notice neutral">Octubre se subió antes de su vencimiento (10/10) con transferencia del 08/10: mientras se revisa no vence ni suma recargo. Septiembre y su recargo ya estaban vencidos.</div>
      </div>
      <div class="glass panel"><h2>Lo que ves en el banco</h2>
        <div class="fields"><div class="field"><label for="ver-amt">Monto acreditado</label><input class="input mono" id="ver-amt" inputmode="decimal" value="${state.verified}" placeholder="Ej.: 1.150.000"><small>Puede diferir de lo declarado; se usa este.</small></div>
        <div class="field"><label for="ver-date">Fecha de la transferencia</label><input class="input" type="date" id="ver-date" value="${state.verifiedDate}" max="2026-10-07"><small>Es la que cuenta para la mora.</small></div></div>
        <div class="stack" style="gap:8px"><b style="font-size:13.5px">Qué pasa al aprobar</b><div class="outcome" id="alloc">${allocation()}</div></div>
        <div class="row-between" style="justify-content:flex-end"><button class="btn outline danger-text" id="rej-transfer">Rechazar</button><button class="btn gradient" id="ok-transfer" ${verifiedOk() ? '' : 'disabled'}>Aprobar pago</button></div>
        <div class="hint">Se paga documento completo por documento completo, del más vencido al más nuevo. Al rechazar, las facturas en revisión vencen con su fecha original.</div>
      </div>
    </div>`;
}

function viewNcNew() {
  const invs = [
    { id: 'F-00002104', label: 'F-00002104 · cuota oct 2026 · Enfermería · $467.500', ok: true, amount: 467500, list: 550000 },
    { id: 'ND-00000214', label: 'ND-00000214 · recargo sep · $50.000', ok: true, amount: 50000, list: null },
    { id: 'F-00001977', label: 'F-00001977 · cuota sep 2026 · $550.000', ok: true, amount: 550000, list: 550000 },
    { id: 'F-00001978', label: 'F-00001978 · cuota sep (curso) · Pagada: no se cancela', ok: false },
    { id: 'F-00002105', label: 'F-00002105 · cuota oct (curso) · comprobante en revisión', ok: false }
  ];
  const isSch = state.ncReason === 'RETRO_SCHOLARSHIP';
  if (isSch) invs.forEach(i => { if (i.ok && !i.list) { i.ok = false; i.label = i.label.replace(/ · \$[\d.]+$/, '') + ' · una beca solo aplica a cuotas'; } });
  let inv = invs.find(i => i.id === state.ncInvoice && i.ok) || invs[0];
  const amount = isSch ? Math.round(inv.list * (parseFloat(state.ncPct) || 0) / 100) : inv.amount;
  const over = isSch && amount > inv.amount;
  const director = state.role === 'director';
  return `<button class="back" data-view="legajo">${svg('back')}Volver al legajo</button>
    ${renderTopbar('Nueva nota de crédito', 'Suárez, Valentina · DNI 42.318.907')}
    <div class="grid-aside">
      <div class="glass panel">
        <div class="field"><label for="nc-inv">Factura</label><div class="select-wrap"><select class="select" id="nc-inv" style="width:100%">${invs.map(i => `<option value="${i.id}" ${i.id === inv.id ? 'selected' : ''} ${i.ok ? '' : 'disabled'}>${i.label}</option>`).join('')}</select>${svg('chev')}</div><small class="hint">Solo facturas impagas sin pagos en revisión.</small></div>
        <div class="field"><label>Motivo</label><div class="radio-row">
          ${[['BILLING_ERROR', 'Error de facturación'], ['CANCELLATION', 'Cancelación'], ['RETRO_SCHOLARSHIP', 'Beca retroactiva']].map(([k, l]) => `<label><input type="radio" name="ncr" value="${k}" ${state.ncReason === k ? 'checked' : ''}> ${l}</label>`).join('')}</div></div>
        ${isSch ? `<div class="field"><label for="nc-pct">Porcentaje de la beca</label><input class="input mono" id="nc-pct" value="${state.ncPct}" style="max-width:140px"><small>Sobre el precio de lista de la cuota elegida (${money(inv.list)}).</small></div>` : ''}
        <div class="field"><label for="nc-why">Justificación</label><textarea class="textarea" id="nc-why" placeholder="Ej.: se facturó la promoción equivocada; correspondía 30%.">Se emitió la cuota de octubre a una alumna suspendida desde el 10/10 por un alta manual previa.</textarea></div>
        ${over ? `<ul class="violations" role="alert"><li>La nota de crédito supera el saldo impago de la factura (${money(inv.amount)}).<span class="vcode">CREDIT_NOTE_EXCEEDS_OUTSTANDING</span></li></ul>` : ''}
        <div class="row-between" style="justify-content:flex-end"><button class="btn outline" data-view="legajo">Cancelar</button><button class="btn gradient" id="nc-send" ${over ? 'disabled' : ''}>${director ? 'Emitir nota de crédito' : 'Enviar al director'}</button></div>
      </div>
      <div class="glass panel"><h2>Resultado</h2>
        <div class="sumlist"><div class="sumrow"><span>Saldo impago de la factura</span><span class="mono">${money(inv.amount)}</span></div>
        <div class="sumrow"><span>Nota de crédito</span><span class="mono credit">−${money(amount)}</span></div></div>
        <div class="sumtot"><span>Queda</span><span class="mono">${money(Math.max(inv.amount - amount, 0))}</span></div>
        <div class="notice ${isSch ? 'success' : 'neutral'}">${isSch ? (amount >= inv.amount ? '<b>La factura queda Pagada</b> sin imputaciones.' : 'La factura sigue impaga por la diferencia.') : '<b>La factura queda Cancelada.</b> Sus renglones, total y fechas no cambian; la nota se ve en el extracto como crédito.'}</div>
        ${director ? '' : '<div class="hint">La nota no se emite hasta que el director la apruebe. Te avisamos cuando decida.</div>'}
      </div>
    </div>`;
}

function viewInbox() {
  const list = INBOX.filter(a => !state.decided.has(a.id));
  return `${renderTopbar('Aprobaciones', 'Todo lo que espera tu decisión, en un solo lugar')}
    <div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Tipo</th><th>Qué se pide</th><th>Pedido por</th><th class="num">Monto</th><th>Recibido</th><th class="c-pr"></th></tr></thead>
    <tbody>${list.map(a => `<tr class="row"><td class="c-pl">${pill('neutral', a.type, false)}</td><td>${a.what}${a.expires ? `<span class="byorder" style="color:var(--warning)">${a.expires} si no se decide</span>` : ''}</td><td>${a.by}</td><td class="num amt">${a.amount ? money(a.amount) : '<span class="muted">—</span>'}</td><td class="mono">${a.when}</td><td class="c-pr"><div class="actions"><button class="btn outline sm" data-decide="${a.id}" data-go="${a.go}">Ver y decidir</button></div></td></tr>`).join('')}</tbody></table></div>
    <div class="cards">${list.map(a => `<div class="mcard"><div class="top"><div class="person"><b>${a.type}</b><small>${a.what}</small></div>${a.amount ? `<span class="amt">${money(a.amount)}</span>` : ''}</div><div class="bot"><span>${a.by} · ${a.when}</span>${a.expires ? pill('warning', a.expires) : ''}</div><button class="btn outline sm" data-decide="${a.id}" data-go="${a.go}" style="align-self:flex-start">Ver y decidir</button></div>`).join('')}</div>
    <div class="help">${svg('info')}<span>Los borradores de la emisión mensual no están acá: se aprueban en lote desde Corridas.</span></div></div>`;
}

function viewDecideNc() {
  return `<button class="back" data-view="inbox">${svg('back')}Volver a Aprobaciones</button>
    ${renderTopbar('Nota de crédito por error de facturación', 'Pedida por Romina Castro el 07/10/2026')}
    <div class="grid-aside">
      <div class="glass panel"><h2>Qué se pide</h2>
        <dl class="kv"><dt>Alumno</dt><dd>Suárez, Valentina · DNI 42.318.907</dd><dt>Factura</dt><dd class="mono">F-00002104 · cuota oct 2026 · Enfermería</dd><dt>Estado</dt><dd>${pill('warning', 'Pendiente')} vence 10/10/2026</dd><dt>Monto</dt><dd class="mono">${money(467500)} (total impago)</dd><dt>Motivo</dt><dd>Error de facturación</dd><dt>Justificación</dt><dd style="font-weight:500">Se emitió la cuota de octubre a una alumna suspendida desde el 10/10 por un alta manual previa.</dd></dl>
      </div>
      <div class="glass panel"><h2>Si aprobás</h2>
        <div class="outcome"><div class="ln"><i class="success"></i><span>Se emite <b>NC-00000032</b> por ${money(467500)} y la factura queda <b>Cancelada</b>.</span></div><div class="ln"><i class="neutral"></i><span>El saldo de la alumna pasa de Debe ${money(1567500)} a Debe ${money(1100000)}.</span></div></div>
        <div class="row-between" style="justify-content:flex-end"><button class="btn outline danger-text" id="nc-reject">Rechazar</button><button class="btn gradient" id="nc-approve">Aprobar</button></div>
      </div>
    </div>`;
}

function runAlerts() {
  const dir = state.role === 'director';
  if (state.runScn === 'missed') return `<div class="alert danger" role="alert"><div class="aico">${svg('warn')}</div><div class="atxt"><b>La emisión de octubre no corrió el 1/10</b>El servidor estuvo caído entre las 03:40 y las 05:10. No se emitió ninguna cuota de octubre. ${dir ? 'Para emitir a mano primero hay que simular con la fecha de hoy.' : 'Ya se avisó al director, que es quien la dispara.'}</div>${dir ? `<div class="aact"><button class="btn outline" data-view="sim">Simular emisión de octubre</button></div>` : ''}</div>`;
  if (state.runScn === 'review') return state.approvedDrafts ? '' : `<div class="alert warning"><div class="aico">${svg('clock')}</div><div class="atxt"><b>446 borradores de octubre esperan revisión</b>Los alumnos no los ven hasta que se aprueben. Si el 5/10 siguen sin aprobar, se avisa al director.</div><div class="aact"><button class="btn outline" data-view="drafts">Revisar borradores</button></div></div>`;
  const ex = RUN_ITEMS.filter(i => i.result === 'RETRIES_EXHAUSTED' && !state.retried.has(i.id)).length;
  return (ex ? `<div class="alert danger"><div class="aico">${svg('warn')}</div><div class="atxt"><b>${ex} alumno sin cuota de octubre: se agotaron los reintentos</b>Benítez, Joaquín: no hay precio de cuota de Radiología para octubre. Cargalo en Configuración y reintentá.</div><div class="aact"><button class="btn outline" data-run-filter="RETRIES_EXHAUSTED">Ver</button></div></div>` : '') +
    `<div class="alert neutral"><div class="aico">${svg('refresh')}</div><div class="atxt"><b>2 fallidos se reintentan solos</b>Próximo intento hoy 14:30. Cada 30 minutos entre las 06:00 y las 22:00, hasta 5 veces.</div></div>`;
}

function viewCorridas() {
  const runs = [
    { p: 'Octubre 2026', kind: 'Real', mode: state.runScn === 'review' ? 'Revisión' : 'Directa', started: state.runScn === 'missed' ? '—' : '01/10/2026 04:00', st: state.runScn === 'missed' ? ['danger', 'No corrió'] : state.runScn === 'review' ? (state.approvedDrafts ? ['success', 'Completada'] : ['warning', 'Esperando revisión']) : ['warning', 'Con fallos'], c: state.runScn === 'missed' ? '—' : '457 alumnos', go: state.runScn === 'review' ? 'drafts' : state.runScn === 'missed' ? null : 'run' },
    { p: 'Octubre 2026', kind: 'Simulación', mode: '—', started: '25/09/2026 04:00', st: ['neutral', 'Simulación'], c: '2 alertas', go: 'sim' },
    { p: 'Septiembre 2026', kind: 'Real', mode: 'Directa', started: '01/09/2026 04:00', st: ['success', 'Completada'], c: '449 alumnos', go: 'run' },
    { p: 'Agosto 2026', kind: 'Real', mode: 'Directa', started: '01/08/2026 04:00', st: ['success', 'Completada'], c: '451 alumnos', go: 'run' }
  ];
  let body;
  if (state.runTab === 'monthly') {
    body = `<div class="row-between"><span class="hint">La emisión corre el día 1 a las 04:00. La simulación del día 25 calcula sin emitir.</span><button class="btn outline sm" data-view="sim">${svg('flask', 'style="width:14px;height:14px"')}Simular próxima emisión</button></div>
    <div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Período</th><th>Tipo</th><th>Modo</th><th>Inició</th><th>Alcance</th><th>Estado</th><th class="c-pr"></th></tr></thead>
    <tbody>${runs.map(r => `<tr class="row"><td class="c-pl"><b>${r.p}</b></td><td>${r.kind}</td><td>${r.mode}</td><td class="mono">${r.started}</td><td>${r.c}</td><td>${pill(r.st[0], r.st[1])}</td><td class="c-pr"><div class="actions">${r.go ? `<button class="btn ghost sm" data-view="${r.go}">Ver</button>` : ''}</div></td></tr>`).join('')}</tbody></table></div>
    <div class="cards">${runs.map(r => `<div class="mcard"><div class="top"><div class="person"><b>${r.p}</b><small>${r.kind} · ${r.mode} · ${r.started}</small></div>${pill(r.st[0], r.st[1])}</div><div class="bot"><span>${r.c}</span>${r.go ? `<button class="btn ghost sm" data-view="${r.go}">Ver</button>` : ''}</div></div>`).join('')}</div></div>`;
  } else {
    const n = NIGHTS[state.night];
    body = `<div class="row-between"><span class="hint">Corre todos los días a las 03:00: vencimientos, recargos, estado de pago e imputación del saldo a favor. Lo que falla se reprocesa la noche siguiente.</span>
      <div class="select-wrap"><select class="select" id="night-sel" aria-label="Noche">${NIGHTS.map((x, i) => `<option value="${i}" ${i === state.night ? 'selected' : ''}>${x.date} · ${x.status[1]}</option>`).join('')}</select>${svg('chev')}</div></div>
      <div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">#</th><th>Paso</th><th class="num">Procesados</th><th class="num">Omitidos</th><th class="num">Con error</th><th class="c-pr">Detalle</th></tr></thead>
      <tbody>${STEPS.map((s, i) => { const err = state.night === 1 ? s[3] : 0; return `<tr class="row"><td class="c-pl mono">${i + 1}</td><td><b style="font-weight:600">${s[0]}</b></td><td class="num mono">${s[1]}</td><td class="num mono">${s[2]}</td><td class="num">${err ? `<span class="amt danger">${err}</span>` : '<span class="mono muted">0</span>'}</td><td class="c-pr hint" style="max-width:340px">${state.night === 1 || !s[3] ? s[4] : ''}</td></tr>`; }).join('')}</tbody></table></div>
      <div class="cards">${STEPS.map((s, i) => `<div class="mcard"><div class="top"><b>${i + 1}. ${s[0]}</b>${state.night === 1 && s[3] ? pill('danger', s[3] + ' con error') : pill('success', 'OK')}</div><div class="bot"><span>${s[1]} procesados · ${s[2]} omitidos</span></div>${state.night === 1 && s[4] ? `<small class="hint">${s[4]}</small>` : ''}</div>`).join('')}</div>
      <div class="help">${svg('clock')}<span>${n.date} · duró ${n.dur} · ${n.status[1]}</span></div></div>`;
  }
  return `${renderTopbar('Corridas de facturación', 'Emisión mensual, reintentos y procesos nocturnos')}
    ${runAlerts()}
    ${tabs('rtabs', [{ id: 'monthly', label: 'Emisión mensual' }, { id: 'nightly', label: 'Procesos nocturnos', count: '1', tone: 'danger' }], state.runTab, 'rtab')}
    <div class="tabpanel stack">${body}</div>`;
}

function viewRun() {
  const items = RUN_ITEMS.map(i => state.retried.has(i.id) ? { ...i, result: 'ISSUED', detail: 'F-0000212' + i.id.slice(1) + ' · cuota oct 2026 · emitida en el reintento manual', tries: i.tries.split(' ')[0] * 1 + 1 + '', next: '—' } : i);
  const tot = { ...RUN_TOTALS };
  state.retried.forEach(id => { const o = RUN_ITEMS.find(i => i.id === id); tot[o.result]--; tot.ISSUED++; });
  const shown = items.filter(i => state.resultFilter === 'ALL' || i.result === state.resultFilter);
  const statBtn = (k) => `<button class="glass stat" data-run-filter="${k}" aria-pressed="${state.resultFilter === k}"><span class="slabel">${RESULT[k].label}</span><span class="sval ${k === 'ISSUED' ? 'success' : k === 'FAILED' && tot[k] ? 'warning' : k === 'RETRIES_EXHAUSTED' && tot[k] ? 'danger' : ''}">${tot[k]}</span></button>`;
  const act = (i) => ['FAILED', 'RETRIES_EXHAUSTED'].includes(i.result) ? `<button class="btn outline sm" data-retry="${i.id}">Reintentar</button>` : '';
  return `<button class="back" data-view="corridas">${svg('back')}Volver a Corridas</button>
    ${renderTopbar('Emisión de octubre 2026', 'Real · directa · 01/10/2026 04:00 · precios del 01/10')}
    <div class="stats"><button class="glass stat" data-run-filter="ALL" aria-pressed="${state.resultFilter === 'ALL'}"><span class="slabel">Todos</span><span class="sval">457</span></button>${Object.keys(RESULT).map(statBtn).join('')}</div>
    <div class="row-between"><span class="hint">${state.resultFilter === 'ALL' ? 'Mostrando una muestra de los 457 alumnos. Tocá un contador para filtrar.' : `Filtrado por <b>${RESULT[state.resultFilter].label}</b>.`}</span>${state.resultFilter !== 'ALL' ? '<button class="link" data-run-filter="ALL">Ver todos</button>' : ''}</div>
    <div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Alumno</th><th>Inscripción</th><th>Resultado</th><th>Detalle</th><th>Intentos</th><th>Próximo</th><th class="c-pr"></th></tr></thead>
    <tbody>${shown.map(i => `<tr class="row"><td class="c-pl"><b style="font-weight:600">${i.student}</b></td><td>${i.enr}</td><td>${pill(RESULT[i.result].tone, RESULT[i.result].label)}</td><td style="max-width:320px">${i.detail}${i.code && ['FAILED', 'RETRIES_EXHAUSTED'].includes(i.result) ? `<span class="vcode" style="display:block;font-family:var(--font-mono);font-size:11px;color:var(--ink-faint)">${i.code}</span>` : ''}</td><td class="mono">${i.tries}</td><td class="mono">${i.next}</td><td class="c-pr"><div class="actions">${act(i)}</div></td></tr>`).join('') || `<tr><td colspan="7"><div class="empty"><div class="eico">${svg('check')}</div><b>No quedan ítems con este resultado</b><p>Todos se resolvieron.</p></div></td></tr>`}</tbody></table></div>
    <div class="cards">${shown.map(i => `<div class="mcard"><div class="top"><div class="person"><b>${i.student}</b><small>${i.enr}</small></div>${pill(RESULT[i.result].tone, RESULT[i.result].label)}</div><small class="hint">${i.detail}</small><div class="bot"><span>Intentos ${i.tries} · próximo ${i.next}</span>${act(i)}</div></div>`).join('')}</div>
    <div class="help">${svg('info')}<span>Reintentar usa el mismo camino que el job y el precio del 01/10. Si otro proceso ya la emitió, queda "Ya emitida": nunca se duplica.</span></div></div>`;
}

function draftsTable(selectable) {
  const groups = DRAFT_GROUPS.filter(g => !state.discarded.has(g.id));
  const sel = (g) => state.selDrafts.has(g.id);
  const skip = (g) => !selectable && g.id === 'g4';
  const pct = (g) => g.prev ? ((g.unit - g.prev) / g.prev * 100) : null;
  const diff = (g) => g.prev === null ? '<span class="diff-eq">nuevo este mes</span>' : pct(g) ? `<span class="diff-up">+${pct(g).toFixed(1).replace('.', ',')}%</span>` : '<span class="diff-eq">igual</span>';
  return `<div class="glass tablecard wide"><div class="tscroll"><table><thead><tr>${selectable ? `<th class="c-pl"><input type="checkbox" class="check" data-dall ${groups.every(sel) ? 'checked' : ''} aria-label="Seleccionar todos"></th>` : ''}<th class="${selectable ? '' : 'c-pl'}">Carrera o curso</th><th>Tipo</th><th class="num">Cantidad</th><th class="num">Monto de lista</th><th class="num">vs. mes anterior</th><th class="num c-pr">Total</th></tr></thead>
    <tbody>${groups.map(g => `<tr class="row">${selectable ? `<td class="c-pl"><input type="checkbox" class="check" data-dsel="${g.id}" ${sel(g) ? 'checked' : ''} aria-label="Seleccionar ${g.name}"></td>` : ''}<td class="concept ${selectable ? '' : 'c-pl'}"><b>${g.name}</b><small>${skip(g) ? pill('danger', 'No se emite: falta el vencimiento de cuota', false) : g.note}</small></td><td>${g.type}</td><td class="num mono">${g.count}</td><td class="num mono">${money(g.unit)}</td><td class="num">${diff(g)}</td><td class="num mono c-pr ${skip(g) ? 'muted' : ''}">${skip(g) ? '—' : money(g.total)}</td></tr>`).join('')}</tbody></table></div>
    <div class="cards">${groups.map(g => `<div class="mcard"><div class="top"><div class="person"><b>${g.name}</b><small>${g.type} · ${g.count} facturas</small></div><span class="amt">${money(g.total)}</span></div><div class="bot"><span>${money(g.unit)} c/u</span>${diff(g)}</div></div>`).join('')}</div></div>`;
}

function viewDrafts() {
  const chosen = DRAFT_GROUPS.filter(g => !state.discarded.has(g.id) && state.selDrafts.has(g.id));
  const n = state.approvedDrafts ? state.approvedCount : chosen.reduce((a, g) => a + g.count, 0);
  if (state.approvedDrafts) return `<button class="back" data-view="corridas">${svg('back')}Volver a Corridas</button>${renderTopbar('Borradores de octubre 2026', '')}<div class="glass"><div class="empty"><div class="eico">${svg('check')}</div><b>Se emitieron ${n} facturas</b><p>Fecha de emisión 07/10/2026, vencen el 17/10/2026. Los alumnos ya las ven en su cuenta corriente.</p></div></div>`;
  return `<button class="back" data-view="corridas">${svg('back')}Volver a Corridas</button>
    ${renderTopbar('Borradores de octubre 2026', 'Modo revisión · generados el 01/10/2026 04:00')}
    <div class="notice neutral">Se emiten con la fecha del día en que se aprueban y vencen 10 días después. El precio queda el del 01/10 aunque cambie antes de aprobar.</div>
    ${draftsTable(true)}
    <div class="glass paybar"><div class="sum"><b>${n} borradores seleccionados</b><small>${money(chosen.reduce((a, g) => a + g.total, 0))} · ${chosen.length} de ${DRAFT_GROUPS.filter(g => !state.discarded.has(g.id)).length} grupos</small></div>
      <button class="btn ghost" id="drafts-clear" ${n ? '' : 'disabled'}>Deseleccionar todo</button><button class="btn outline" id="drafts-discard" ${n ? '' : 'disabled'}>Descartar seleccionados</button><button class="btn gradient" id="drafts-approve" ${n ? '' : 'disabled'}>Aprobar y emitir ${n}</button></div>`;
}

function viewSim() {
  const missed = state.runScn === 'missed';
  const dir = state.role === 'director';
  return `<button class="back" data-view="corridas">${svg('back')}Volver a Corridas</button>
    ${renderTopbar(missed ? 'Simulación de octubre 2026' : 'Simulación de noviembre 2026', missed ? 'Con fecha de hoy, 07/10/2026 · precios del 01/10' : 'Corrida el 25/09/2026 · no emite nada')}
    <div class="alert warning"><div class="aico">${svg('warn')}</div><div class="atxt"><b>2 cosas para revisar antes de emitir</b>Acompañante Terapéutico: el año lectivo 2026 no tiene vencimiento de cuota (61 alumnos sin emitir). Radiología: la cuota sube 8,3% contra el mes anterior.</div></div>
    ${draftsTable(false)}
    ${missed && dir ? `<div class="glass paybar"><div class="sum"><b>446 facturas</b><small>Se emiten ahora con los precios del 01/10/2026. Solo vale para el mes en curso.</small></div><button class="btn gradient" id="manual-run">Emitir octubre</button></div>` : ''}`;
}

function render() {
  const main = { padron: viewPadron, legajo: viewLegajo, cobranza: viewCobranza, review: viewReview, 'nc-new': viewNcNew, inbox: viewInbox, 'decide-nc': viewDecideNc, corridas: viewCorridas, run: viewRun, drafts: viewDrafts, sim: viewSim }[state.view]();
  const c = counts();
  document.getElementById('sidebar').innerHTML = renderSidebar(state.role, navActive(), c);
  document.getElementById('main').innerHTML = mockbar() + (state.view === 'corridas' || state.view === 'run' || state.view === 'drafts' ? `<div class="mockbar"><b>Mockup · escenario de octubre</b>${[['failed', 'Con fallos'], ['review', 'Modo revisión'], ['missed', 'No corrió']].map(([k, l]) => `<button class="chip" data-scn="${k}" aria-pressed="${state.runScn === k}">${l}</button>`).join('')}</div>` : '') + main;
  document.getElementById('overlay').innerHTML = (state.drawer ? `<div class="drawer-bg" id="drawer-bg"></div><aside class="drawer">${renderSidebar(state.role, navActive(), c)}</aside>` : '') + (state.dialog ? reasonDialog(state.dialog) : '');
  requestAnimationFrame(moveAllSliders);
}

const go = (v) => { state.view = v; state.drawer = false; state.filterOpen = false; window.scrollTo(0, 0); render(); };
const NAV_TO_VIEW = { alumnos: 'padron', cobranza: 'cobranza', corridas: 'corridas', aprobaciones: 'inbox' };

document.addEventListener('click', (e) => {
  const t = e.target.closest('button, [data-open-legajo], input[type=checkbox], input[type=radio]');
  if (!t) { if (e.target.id === 'drawer-bg') { state.drawer = false; render(); } if (e.target.id === 'dlg-bg') { state.dialog = null; render(); } if (state.filterOpen && !e.target.closest('.fpop')) { state.filterOpen = false; render(); } return; }
  const d = t.dataset;
  if (t.id === 'theme') { toggleTheme(); return render(); }
  if (t.id === 'burger') { state.drawer = true; return render(); }
  if (d.role) { state.role = d.role; if (state.view === 'inbox' || state.view === 'decide-nc') state.view = 'padron'; return render(); }
  if (d.nav) { if (NAV_TO_VIEW[d.nav]) return go(NAV_TO_VIEW[d.nav]); toast(d.nav === 'configuracion' ? 'Configuración está en el mockup V2-16' : 'Fuera del alcance de este mockup'); return; }
  if (d.view) return go(d.view);
  if (d.openLegajo) return go('legajo');
  if (t.id === 'saldo-filter') { state.filterOpen = !state.filterOpen; return render(); }
  if (d.fk) { state.saldoFilter.has(d.fk) ? state.saldoFilter.delete(d.fk) : state.saldoFilter.add(d.fk); return render(); }
  if (t.hasAttribute('data-fall')) { state.saldoFilter = state.saldoFilter.size === 4 ? new Set() : new Set(Object.keys(SALDO_KINDS)); return render(); }
  if (t.id === 'hist-toggle') { state.historyOpen = !state.historyOpen; return render(); }
  if (d.cob) { state.cobTab = d.cob; return render(); }
  if (d.review) { state.transfer = d.review; const r = TRANSFERS.find(x => x.id === d.review); state.verified = r.amount.toLocaleString('es-AR'); return go('review'); }
  if (t.id === 'ok-transfer') { state.handled.add(state.transfer); state.cobTab = 'transfers'; go('cobranza'); toast('Pago aprobado. Se aplicó a las facturas más vencidas y se avisó al alumno.'); return; }
  if (t.id === 'rej-transfer') { state.dialog = { title: 'Rechazar transferencia', body: 'Las facturas en revisión vuelven a su vencimiento original y corre el recargo si ya venció.', label: 'Motivo del rechazo (lo ve el alumno)', placeholder: 'Ej.: el monto no figura acreditado en la cuenta del instituto.', confirm: 'Rechazar', action: 'rej-transfer' }; return render(); }
  if (d.sync !== undefined) { toast(d.sync === '0' ? 'Mercado Pago lo informa aprobado: se registró el pago.' : 'Sigue pendiente en Mercado Pago. Se vuelve a consultar esta noche.', 'success'); return; }
  if (d.nc !== undefined) { if (d.nc) state.ncInvoice = d.nc; return go('nc-new'); }
  if (t.name === 'ncr') { state.ncReason = t.value; return render(); }
  if (t.id === 'nc-send') { go('cobranza'); state.cobTab = 'notes'; render(); toast(state.role === 'director' ? 'Nota de crédito emitida.' : 'Se envió al director para su aprobación.'); return; }
  if (d.decide) { if (d.go === 'decide-nc') return go('decide-nc'); toast(d.go === 'config' ? 'Las propuestas de configuración se deciden en su propia pantalla (mockup V2-16).' : 'Pantalla existente de egresos.'); return; }
  if (t.id === 'nc-approve') { state.decided.add('a1'); go('inbox'); toast('Nota de crédito aprobada. Se avisó a Romina Castro.'); return; }
  if (t.id === 'nc-reject') { state.dialog = { title: 'Rechazar nota de crédito', label: 'Motivo', placeholder: 'Ej.: la alumna estaba activa el 1/10; la cuota corresponde.', confirm: 'Rechazar', action: 'nc-reject' }; return render(); }
  if (d.rtab) { state.runTab = d.rtab; return render(); }
  if (d.scn) { state.runScn = d.scn; state.approvedDrafts = false; state.discarded = new Set(); if (state.view !== 'corridas') state.view = 'corridas'; return render(); }
  if (d.runFilter) { state.resultFilter = d.runFilter; if (state.view !== 'run') return go('run'); return render(); }
  if (d.retry) { state.retried.add(d.retry); render(); toast('Reintento correcto: la factura se emitió.'); return; }
  if (d.dsel) { state.selDrafts.has(d.dsel) ? state.selDrafts.delete(d.dsel) : state.selDrafts.add(d.dsel); return render(); }
  if (t.hasAttribute('data-dall')) { const all = DRAFT_GROUPS.filter(g => !state.discarded.has(g.id)); state.selDrafts = all.every(g => state.selDrafts.has(g.id)) ? new Set() : new Set(all.map(g => g.id)); return render(); }
  if (t.id === 'drafts-clear') { state.selDrafts = new Set(); return render(); }
  if (t.id === 'drafts-approve') { const ch = DRAFT_GROUPS.filter(g => !state.discarded.has(g.id) && state.selDrafts.has(g.id)); state.pendingApprove = ch.reduce((a, g) => a + g.count, 0); state.dialog = { title: `Emitir ${state.pendingApprove} facturas`, body: `${money(ch.reduce((a, g) => a + g.total, 0))} en total. Se emiten hoy 07/10/2026 y vencen el 17/10/2026. Los alumnos las ven en su cuenta corriente y no se pueden deshacer: una corrección después es una nota de crédito.`, label: 'Comentario', placeholder: 'Ej.: revisado el aumento de Radiología.', confirm: 'Emitir', tone: 'gradient', required: false, action: 'approve-drafts' }; return render(); }
  if (t.id === 'drafts-discard') { state.dialog = { title: 'Descartar borradores seleccionados', body: 'No se emiten. Se pueden volver a generar con un reintento manual.', label: 'Motivo', placeholder: 'Ej.: el precio de Radiología está mal cargado.', confirm: 'Descartar', action: 'discard' }; return render(); }
  if (t.id === 'manual-run') { state.runScn = 'failed'; go('run'); toast('Emisión manual de octubre en curso.'); return; }
  if (d.dlg === 'cancel') { state.dialog = null; return render(); }
  if (d.dlg === 'ok') {
    const v = document.getElementById('dlg-reason').value.trim();
    if (!v && state.dialog.required !== false) { document.getElementById('dlg-err').textContent = 'El motivo es obligatorio.'; return; }
    const a = state.dialog.action; state.dialog = null;
    if (a === 'approve-drafts') { state.approvedDrafts = true; state.approvedCount = state.pendingApprove; render(); toast('Facturas emitidas y avisadas a los alumnos.'); }
    if (a === 'rej-transfer') { state.handled.add(state.transfer); go('cobranza'); toast('Transferencia rechazada. Se avisó al alumno con el motivo.'); }
    if (a === 'nc-reject') { state.decided.add('a1'); go('inbox'); toast('Nota de crédito rechazada.'); }
    if (a === 'discard') { const ids = [...state.selDrafts]; const c = DRAFT_GROUPS.filter(g => ids.includes(g.id)).reduce((x, g) => x + g.count, 0); ids.forEach(id => state.discarded.add(id)); state.selDrafts = new Set(); render(); toast(`Se descartaron ${c} borradores.`); }
  }
});
document.addEventListener('input', (e) => {
  if (e.target.id === 'pad-search') { state.search = e.target.value; const pos = e.target.selectionStart; render(); const el = document.getElementById('pad-search'); el.focus(); el.setSelectionRange(pos, pos); }
  if (e.target.id === 'ver-amt') { state.verified = e.target.value; document.getElementById('alloc').innerHTML = allocation(); document.getElementById('ok-transfer').disabled = !verifiedOk(); }
  if (e.target.id === 'nc-pct') { state.ncPct = e.target.value; const pos = e.target.selectionStart; render(); const el = document.getElementById('nc-pct'); el.focus(); el.setSelectionRange(pos, pos); }
});
document.addEventListener('change', (e) => {
  if (e.target.id === 'ver-date') { state.verifiedDate = e.target.value; document.getElementById('alloc').innerHTML = allocation(); document.getElementById('ok-transfer').disabled = !verifiedOk(); }
  if (e.target.id === 'nc-inv') { state.ncInvoice = e.target.value; render(); }
  if (e.target.id === 'night-sel') { state.night = +e.target.value; render(); }
});
window.addEventListener('resize', moveAllSliders);
render();
</script>

```
