---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Facturación · Configuración
rol: Director, Administrativo
archivo original: GestionConfiguracionYDescuentos.html
artifact: https://claude.ai/artifact/3wTdvVfTu5xtKySA8dfqyA
diseño: Vidrio Líquido 2.0
estado: mockup aprobado, corregido 2026-10-09 (D-238), pendiente de revisión
---

# Gestión · Configuración y descuentos

Resuelve **V2-16** del [[Propuesta - Motor de facturación v2|Motor de facturación v2]] (18.14b + descuentos y becas; D-095, D-096, D-111, D-114–D-120, D-129, D-130, D-157, D-158, D-176, D-180, D-182): configuración versionada por tema con propuesta del administrativo y aprobación del director, historial de versiones, catálogo de descuentos y otorgamiento de becas. Mismo sistema que [[Gestión · Cobranza y corridas]] y [[Alumno · Cuenta corriente]]. Hecho el 07/10/2026.

## Qué muestra

- **Configuración de facturación** con tabs *Políticas* · *Descuentos* · *Becas*.
- **Políticas**: una card-botón por tema (Precios, Mora, Emisión, Imputación, Pago anual) con versión vigente, 2–3 valores clave y **una sola franja** de estado (punto + texto): "Aumento aprobado: rige desde 01/11" (accent), "Propuesta pendiente del director · vence 01/11" (warning), "Tu propuesta venció sin decisión" (neutral).
- **Detalle de tema (Mora)**: aviso de estado (propuesta pendiente con "Retirar propuesta" para el administrativo o "Ver en Aprobaciones" para el director; cambio aprobado con **Cancelar antes de regir** con motivo para el director), comparación vigente vs propuesto, CTA "Proponer cambio" / "Cambiar política" (deshabilitado con motivo si ya hay una propuesta abierta: una por tema), formulario con vigencia **Desde hoy / Desde una fecha** (nunca pasada), justificación, **`violations[]` listadas inline** con código, e **historial de versiones** (Pendiente / Vigente / Aprobada · programada / Cancelada antes de regir / Rechazada con motivo / Vencida / Reemplazada).
- **Decisión del director** (desde Aprobaciones): qué cambia, vigencia, justificación, "Si aprobás" (las cuotas ya vencidas siguen con su porcentaje, D-182; se puede cancelar antes de regir) y Aprobar / Rechazar con motivo.
- **Descuentos**: catálogo (nombre, aplica a: cuota mensual / matrícula / pago anual, tipo, cálculo fijo o %, cuotas, prioridad, tope, estado). **Nuevo descuento** en página propia con ejemplo calculado, cantidad de cuotas deshabilitada si no es cuota mensual, disponible desde, justificación y violaciones inline (beca solo a cuotas, porcentaje fuera de rango, prioridad).
- **Becas**: otorgadas (porcentaje, desde/hasta, quién, estado: Vigente · Pendiente del director · Vencida · Finalizada). **Otorgar beca**: alumno con pago anual confirmado deshabilitado antes de enviar con el motivo (D-158); "Qué pasa": solo cuotas, no alcanza la matrícula, sin pago anual mientras esté vigente (D-130), **se aplica desde la próxima cuota a emitir y no genera notas de crédito por cuotas ya emitidas; si el director no la aprueba antes del período de inicio, la propuesta vence (D-238)**.
- Switches de mockup: rol, escenario de Mora (con propuesta pendiente / proponer cambio), escenario de beca (pendiente / vencida), "Cargar con errores", "Descuento con errores" y "Beca con errores" para ver las violaciones.

## Componentes a usar

- `PageContainer`, `Sidebar`/`MobileMenu` (grupo Facturación), `TopHeader`, `Breadcrumb`, `Tabs` `segmented`, `GlassCard interactive` (card de tema), `Table` (cards < 768px), `StatusPill`, `Button`, `Input`, `Select`, `Textarea`, `toast`, `EmptyState`.
- `ModalMotivo` para rechazar propuesta y cancelar antes de regir.
- Lista de `violations[]` con el patrón de `AniosLectivosSection.jsx` (`ul role="alert"` con `violation.message`), ahora en página propia en vez de `Dialog`.
- **Componente nuevo:** `ConfigurationTopicCard` (vigente + franja de estado); `ConfigurationVersionComparison` (vigente vs propuesto con cambios resaltados); `ConfigurationVersionHistoryTable`.
- **Componente nuevo:** `ViolationList` compartido (hoy está inline en `AniosLectivosSection`), para que configuración, descuentos y becas lo usen igual.

## Revisión ux-advisor

**Previa — aplicado:** grupo "Facturación" en el sidebar con tres ítems (Cobranza, Corridas, Configuración), nunca tabs dentro de tabs; Aprobaciones como única superficie de decisión del director (la card de tema es read-only con "Ver en Aprobaciones"); los borradores de la emisión se aprueban en Corridas, no en Aprobaciones; procesos nocturnos como tab secundaria; tabla (no cards) para transferencias con pill corta y explicación en la página de revisión; card de tema con una sola franja de estado; legajo Financiero = hero + extracto + "Historial de cobranza" colapsable (sin tercer nivel de tabs); saldo siempre con monto; `violations[]` solo inline; beca con pago anual deshabilitada antes de enviar; EmptyStates.
**Previa — descartado:** "tabs `line` vs `segmented`": el advisor leyó un worktree desactualizado; en `origin/develop` `components.md` dice `segmented` (nunca `line`), igual que el mockup aprobado de Cuenta corriente. "Padrón es una lista, no Table": se mockea como `Table` con filtro Excel en Saldo (opción A del advisor), queda como decisión de Gabriel.
**Posterior — aplicado:** CTA "Proponer cambio" / "Cambiar política" siempre visible en el detalle (deshabilitado con motivo si hay propuesta abierta); franja con punto + texto en vez de pill larga; tab renombrada a "Políticas"; cards de tema como `<button>`; quitado el ícono de filtro sin comportamiento; cuotas deshabilitadas cuando el descuento no es de cuota mensual; justificación y vigencia también en descuentos; "Hasta" explícito en becas; chip de mockup movido a la barra superior.
**Posterior — pendiente:** EmptyState de Descuentos y Becas para un instituto nuevo (se resuelve en la implementación con `EmptyState`).

## Aprobado por Gabriel 2026-10-07

- **Descuentos y becas con el mismo circuito que la configuración (decisión 1):** el administrativo propone y el director aprueba; el director los carga directo. Vale para el catálogo de descuentos y para el otorgamiento de becas. Registrado como **D-217** (bitácora B-222). Relacionadas del mismo día: el descuento de ingreso de cohorte también pasa por propuesta, como ámbito propio (D-212); los tipos de período irregular son una lista global (D-213).
- **Impacto en el tema Precios (D-214, D-215, D-211), a reflejar en la próxima iteración del mockup:** el precio es un objeto propio por oferta + concepto con versiones inmutables (Propuesta · Aprobada/programada · Vigente · Reemplazada · Rechazada · Retirada · Vencida · Cancelada antes de regir); una propuesta abierta por precio, así que la cuota y la matrícula de la misma carrera se proponen por separado; al crear una carrera o un curso, el precio del director queda vigente y el del administrativo queda propuesto y sin facturar hasta la aprobación. El detalle de Precios necesita un nivel por concepto que Mora no tiene: por eso se mockea aparte (D-224). La primera versión que carga el administrativo lleva la fecha de inicio que él elige y vence si el director no la aprueba antes (D-218).

**Segunda tanda (2026-10-07): mockup aprobado, sin implementar.** Gabriel aprobó el resto:
- **Publicación directa del director (decisión 2, D-223):** el director publica directo sus cambios de configuración, versionados y auditados.
- **Detalle de los temas (decisión 4, D-224):** Emisión, Imputación y Pago anual reusan el diseño de Mora; **Precios**, por ser objeto propio con versiones (D-214), se mockea aparte en su fase.
- **Aprobaciones como bandeja única** del director para todo, incluidas las propuestas de configuración y precios, descuentos y becas (D-221).
- **Retirar una propuesta propia (decisión 3):** aprobada con el mockup completo; no se preguntó por separado y coincide con D-116.

## Correcciones 2026-10-09 (D-238)

D-238 reemplaza a D-078: las becas **ya no son retroactivas**. Se aplican desde la próxima cuota a emitir, nunca generan nota de crédito por cuotas ya emitidas y, si el director no aprueba la propuesta antes del período de inicio, vence. Cambios en el mockup:

- **Tabla de Becas:** la fila de Benítez, Joaquín pasa a empezar en noviembre de 2026 con el detalle "Vence el 01/11/2026 si el director no la decide antes"; se sacó el texto que decía que la beca generaba nota de crédito por la cuota de octubre ya emitida. Fila nueva **Suárez, Mía · Vencida** (nadie la decidió antes del 01/10). La nota pasó de estar debajo del nombre a una columna propia **Detalle**.
- **Aviso arriba de la tabla** solo en el escenario de beca vencida: "1 beca venció sin decisión del director" (agregado, no narra un caso), con "Volver a cargar" para administrativo y director, que abre Otorgar beca precargada desde la próxima cuota. Con beca pendiente no hay aviso: la columna Detalle es la única fuente.
- **Otorgar beca → "Desde la cuota de":** arranca en la próxima cuota a emitir (noviembre de 2026), con el helper "La beca puede empezar desde la próxima cuota a emitir."; violación de respaldo `SCHOLARSHIP_START_BEFORE_NEXT_INVOICE` ("Beca con errores" en la barra de mockup la muestra).
- **"Qué pasa":** se borró la línea condicional de beca retroactiva y la variable que la disparaba; ahora son líneas fijas (descuento por cuota desde la cuota de inicio, no alcanza la matrícula, sin pago anual, se aplica desde la próxima cuota sin notas de crédito —lo emitido se corrige con nota de crédito por error de facturación que aprueba el director— y, solo para el administrativo, el aviso de vencimiento de la propuesta).
- **Barra de mockup:** switch "Escenario de beca: Pendiente / Vencida".
- La violación `RETROACTIVE_EFFECTIVE_DATE` de Mora **no se tocó**: es la vigencia de una política (no puede ser anterior a hoy), no tiene relación con becas.

**Revisión ux-advisor de la corrección — aplicado:** sin aviso para la beca pendiente (repetía la columna Detalle), aviso de vencida agregado en vez de narrar un caso, "Volver a cargar" también para el director, hint de la pestaña sin repetir la regla. **Descartado (los textos y tonos vienen fijados por el brief de D-238, quedan para que decida Gabriel):** pasar "Vencida" a warning, pasar la línea de nota de crédito de "Qué pasa" a neutral, nombrar el mes en el helper de "Desde", mover el detalle bajo el nombre en vez de columna propia, acciones "Ver en Aprobaciones" / "Retirar propuesta" en la beca pendiente, y agregar una factura con beca en Cuenta corriente para que la nota se vea.

## Decisiones que requieren aprobación de Gabriel

1. **Aprobada 2026-10-07 (D-217).** **Descuentos y becas** también siguen "el administrativo propone, el director aprueba" (D-114 solo nombra precios, mora, emisión, imputación y pago anual).
2. **Aprobada 2026-10-07 (D-223).** El director **publica directo** sus cambios de configuración (D-095/D-113) sin pasar por la bandeja.
3. **Aprobada 2026-10-07 con el mockup completo (D-116).** Retirar una propuesta propia la cierra sin decisión y libera el tema (D-116 dice "se retira la abierta").
4. **Aprobada 2026-10-07 (D-224), con Precios mockeado aparte en su fase.** Precios, Emisión, Imputación y Pago anual reusan el mismo detalle que Mora (solo Mora está mockeada completa).

## Código fuente

```html
<title>Configuración y descuentos</title>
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
renderSidebar = function (role, activeId, counts) {
  const items = NAV[role].map(i => i.group ? `<div class="navgroup">${i.group}</div>` : `<button class="navitem ${i.id === activeId ? 'active' : ''}" data-nav="${i.id}" ${i.id === activeId ? 'aria-current="page"' : ''}>${svg(i.icon)}<span>${i.label}</span>${counts && counts[i.id] ? `<span class="ncount">${counts[i.id]}</span>` : ''}</button>`).join('');
  return `<div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b></div><nav class="nav" aria-label="Principal">${items}</nav><div class="spacer"></div><button class="navitem">${svg('out')}<span>Cerrar sesión</span></button>`;
};

const TOPICS = [
  { id: 'prices', name: 'Precios', version: 'v7 · desde 01/10/2026', vals: [['Cuota Enfermería', '$550.000'], ['Cuota Radiología', '$520.000'], ['Matrícula', '$320.000']], strip: { tone: 'accent', text: 'Aumento aprobado: rige desde 01/11/2026', kind: 'scheduled' } },
  { id: 'late', name: 'Mora', version: 'v3 · desde 01/03/2026', vals: [['Días de gracia', '30'], ['Recargo mensual', '5%'], ['Tope', '3 meses']], strip: { tone: 'warning', text: 'Propuesta pendiente del director · vence 01/11', kind: 'pending' } },
  { id: 'issuance', name: 'Emisión', version: 'v2 · desde 01/09/2026', vals: [['Modo', 'Revisión'], ['Vencimiento', '10 días'], ['Reintentos', '5']] },
  { id: 'allocation', name: 'Imputación', version: 'v1 · desde 01/03/2026', vals: [['Aplicar saldo a favor solo', 'Sí'], ['Orden', 'Más vencida primero']] },
  { id: 'annual', name: 'Pago anual', version: 'v2 · desde 01/09/2026', vals: [['Plazo para pagar', '48 h'], ['Fecha límite 2027', '15/02/2027'], ['Descuento', '15%']], strip: { tone: 'neutral', text: 'Tu propuesta venció sin decisión el 01/10', kind: 'expired' } }
];

const LATE_FIELDS = [
  { id: 'grace', label: 'Días de gracia antes de suspender', cur: '30', prop: '30', unit: 'días' },
  { id: 'pct', label: 'Recargo mensual (sobre precio de lista)', cur: '5', prop: '6', unit: '%' },
  { id: 'cap', label: 'Tope de recargos por cuota', cur: '3', prop: '3', unit: 'meses' }
];

const LATE_HISTORY = [
  { v: 'Propuesta', what: 'Recargo 5% → 6%', from: '01/11/2026', by: 'Romina Castro · 05/10/2026', dec: '—', st: ['warning', 'Pendiente'] },
  { v: 'v3', what: 'Gracia 20 → 30 días', from: '01/03/2026', by: 'Romina Castro · 12/02/2026', dec: 'Lic. Andrea Molina · 20/02/2026', st: ['success', 'Vigente'] },
  { v: '—', what: 'Tope 3 → 2 meses', from: '01/12/2025', by: 'Lic. Andrea Molina · 03/11/2025', dec: 'Cancelada el 25/11/2025: se decidió esperar al año lectivo nuevo', st: ['neutral', 'Cancelada antes de regir'] },
  { v: '—', what: 'Gracia 20 → 15 días', from: '01/09/2025', by: 'Romina Castro · 10/08/2025', dec: 'Rechazada: 15 días no alcanza para los que cobran a mes vencido', st: ['danger', 'Rechazada'] },
  { v: '—', what: 'Recargo 5% → 4%', from: '01/07/2025', by: 'Romina Castro · 20/06/2025', dec: 'Llegó al 01/07 sin decisión', st: ['neutral', 'Vencida'] },
  { v: 'v2', what: 'Recargo 4% → 5%', from: '01/03/2025', by: 'Lic. Andrea Molina · 15/02/2025', dec: 'Publicada por el director', st: ['neutral', 'Reemplazada'] }
];

const DISCOUNTS = [
  { name: 'Beca', kind: 'Beca', applies: 'Cuota mensual', calc: '% por alumno', inst: 'Todo el año lectivo', prio: 1, cap: '100%', st: ['success', 'Activo'] },
  { name: 'Promoción reinscripción', kind: 'Promoción', applies: 'Cuota mensual', calc: '15%', inst: '3 cuotas', prio: 2, cap: '—', st: ['success', 'Activo'] },
  { name: 'Hermanos', kind: 'Manual', applies: 'Cuota mensual', calc: '$50.000 fijo', inst: 'Ilimitadas', prio: 3, cap: '$50.000', st: ['neutral', 'Inactivo'] },
  { name: 'Matrícula ingresantes de agosto', kind: 'Cohorte', applies: 'Matrícula', calc: '30%', inst: '1 matrícula', prio: 1, cap: '—', st: ['success', 'Activo'] },
  { name: 'Pago anual anticipado', kind: 'Pago anual', applies: 'Pago anual', calc: '15%', inst: '1 factura', prio: 1, cap: '—', st: ['success', 'Activo'] },
  { name: 'Promoción Día del Enfermero', kind: 'Promoción', applies: 'Cuota mensual', calc: '20%', inst: '2 cuotas', prio: 2, cap: '$120.000', st: ['warning', 'Pendiente del director'] }
];

const SCHOLARSHIPS = [
  { student: 'Medina, Sofía', enr: 'Enfermería', pct: '50%', from: 'mar 2026', to: 'dic 2026', by: 'Lic. Andrea Molina', st: ['success', 'Vigente'] },
  { student: 'Ríos, Camila', enr: 'Acompañante Terapéutico', pct: '100%', from: 'jun 2026', to: 'dic 2026', by: 'Lic. Andrea Molina', st: ['success', 'Vigente'] },
  { student: 'Benítez, Joaquín', enr: 'Radiología', pct: '25%', from: 'nov 2026', to: 'dic 2026', by: 'Romina Castro', st: ['warning', 'Pendiente del director'], note: 'Vence el 01/11/2026 si el director no la decide antes: la beca empieza con la cuota de noviembre.' },
  { student: 'Suárez, Mía', enr: 'Enfermería', pct: '50%', from: 'oct 2026', to: 'dic 2026', by: 'Romina Castro', st: ['neutral', 'Vencida'], note: 'Nadie la decidió antes del 01/10. Hay que volver a cargarla desde la próxima cuota.' },
  { student: 'Herrera, Tomás', enr: 'Enfermería', pct: '50%', from: 'mar 2025', to: 'dic 2025', by: 'Lic. Andrea Molina', st: ['neutral', 'Finalizada'] }
];

const SCH_STUDENTS = [
  { id: 'p1', label: 'Suárez, Valentina · Enfermería', ok: true },
  { id: 'p2', label: 'Gómez, Martín · Enfermería', ok: true },
  { id: 'p3', label: 'Ledesma, Florencia · Enfermería', ok: false, why: 'Tiene el pago anual 2026 confirmado: no se le puede otorgar una beca este año lectivo. Sí desde 2027.' },
  { id: 'p4', label: 'Paz, Agustín · Primeros Auxilios', ok: true },
  { id: 'p5', label: 'Suárez, Mía · Enfermería', ok: true }
];

const NEXT_INVOICE = '2026-11';
const MONTHS = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
const monthName = (ym) => `${MONTHS[+ym.split('-')[1] - 1]} de ${ym.split('-')[0]}`;
const firstDay = (ym) => `01/${ym.split('-')[1]}/${ym.split('-')[0]}`;

const state = {
  role: 'administrativo', view: 'config', tab: 'topics', drawer: false, lateScn: 'pending',
  form: { grace: '30', pct: '6', cap: '3' }, eff: 'date', effDate: '2026-11-01', violations: [], proposalSent: false, decided: false, scheduledCancelled: false,
  dForm: { kind: 'Promoción', applies: 'Cuota mensual', calc: 'pct', value: '20', inst: '2', prio: '2', cap: '120000' }, dViolations: [],
  schStudent: 'p1', schPct: '25', schFrom: '2026-11', schScn: 'pending', schViolations: [], dialog: null
};

function strip(s) {
  if (!s) return '<div class="tnext"><div class="ln hint">Sin cambios programados ni propuestas.</div></div>';
  const color = { accent: 'var(--accent)', warning: 'var(--warning)', neutral: 'var(--ink-faint)', danger: 'var(--danger)' }[s.tone];
  return `<div class="tnext"><div class="ln"><span style="width:8px;height:8px;border-radius:50%;background:${color};flex-shrink:0"></span><span style="font-weight:600">${s.text}</span></div></div>`;
}

function currentTopics() {
  return TOPICS.map(t => {
    if (t.id === 'late') {
      if (state.decided) return { ...t, strip: { tone: 'accent', text: 'Aprobado: 6% rige desde 01/11/2026' } };
      if (state.lateScn === 'propose' && !state.proposalSent) return { ...t, strip: null };
    }
    if (t.id === 'prices' && state.scheduledCancelled) return { ...t, strip: null };
    return t;
  });
}

function viewConfig() {
  const dir = state.role === 'director';
  const t = [{ id: 'topics', label: 'Políticas' }, { id: 'discounts', label: 'Descuentos' }, { id: 'scholarships', label: 'Becas' }];
  let body;
  if (state.tab === 'topics') {
    body = `<div class="notice neutral">${dir ? 'Tus cambios se publican directo con vigencia hoy o futura. Las propuestas del administrativo se deciden en Aprobaciones.' : 'Proponés un cambio con vigencia hoy o futura y el director lo aprueba antes de que rija. Una propuesta abierta por tema.'} Lo ya emitido nunca cambia.</div>
      <div class="topic-grid">${currentTopics().map(tp => `<button class="glass topic interactive" data-topic="${tp.id}" style="font:inherit;color:inherit;text-align:left">
        <div class="thead"><div><b>${tp.name}</b><small>Vigente ${tp.version}</small></div><span class="chev">${svg('chev', 'style="transform:rotate(-90deg)"')}</span></div>
        <div class="tvals">${tp.vals.map(v => `<span>${v[0]}</span><span>${v[1]}</span>`).join('')}</div>
        ${strip(tp.strip)}</button>`).join('')}</div>`;
  } else if (state.tab === 'discounts') {
    body = `<div class="row-between"><span class="hint">Cada descuento aplica a un solo tipo de factura. Si un alumno tiene varios para el mismo tipo, se aplica solo el mayor; la prioridad desempata.</span><button class="btn gradient sm" data-view="discount-new">${svg('plus', 'style="width:14px;height:14px"')}Nuevo descuento</button></div>
      <div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Nombre</th><th>Aplica a</th><th>Tipo</th><th>Cálculo</th><th>Cuotas</th><th class="num">Prioridad</th><th class="num">Tope</th><th class="c-pr">Estado</th></tr></thead>
      <tbody>${DISCOUNTS.map(d => `<tr class="row"><td class="c-pl"><b style="font-weight:600">${d.name}</b></td><td>${d.applies}</td><td>${d.kind}</td><td class="mono">${d.calc}</td><td>${d.inst}</td><td class="num mono">${d.prio}</td><td class="num mono">${d.cap}</td><td class="c-pr">${pill(d.st[0], d.st[1])}</td></tr>`).join('')}</tbody></table></div>
      <div class="cards">${DISCOUNTS.map(d => `<div class="mcard"><div class="top"><div class="person"><b>${d.name}</b><small>${d.applies} · ${d.kind}</small></div>${pill(d.st[0], d.st[1])}</div><div class="bot"><span class="mono">${d.calc} · ${d.inst} · prioridad ${d.prio} · tope ${d.cap}</span></div></div>`).join('')}</div></div>`;
  } else {
    const schAlert = state.schScn === 'expired'
      ? `<div class="alert neutral"><div class="aico">${svg('clock')}</div><div class="atxt"><b>1 beca venció sin decisión del director</b>No se aplicó a ninguna cuota. Si sigue correspondiendo, hay que volver a cargarla desde la próxima cuota a emitir (noviembre de 2026).</div><div class="aact"><button class="btn outline" id="sch-reload">Volver a cargar</button></div></div>`
      : '';
    body = `${schAlert}<div class="row-between"><span class="hint">Una beca descuenta solo cuotas mensuales. Mientras esté vigente, el alumno no puede elegir el pago anual.</span><button class="btn gradient sm" data-view="scholarship-new">${svg('plus', 'style="width:14px;height:14px"')}Otorgar beca</button></div>
      <div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Alumno</th><th>Inscripción</th><th class="num">Porcentaje</th><th>Desde</th><th>Hasta</th><th style="white-space:nowrap">Otorgada por</th><th>Detalle</th><th class="c-pr">Estado</th></tr></thead>
      <tbody>${SCHOLARSHIPS.map(s => `<tr class="row"><td class="c-pl"><b style="font-weight:600">${s.student}</b></td><td>${s.enr}</td><td class="num mono">${s.pct}</td><td>${s.from}</td><td>${s.to}</td><td>${s.by}</td><td style="min-width:260px;white-space:normal"><span class="hint">${s.note || '—'}</span></td><td class="c-pr">${pill(s.st[0], s.st[1])}</td></tr>`).join('')}</tbody></table></div>
      <div class="cards">${SCHOLARSHIPS.map(s => `<div class="mcard"><div class="top"><div class="person"><b>${s.student}</b><small>${s.enr} · ${s.from} a ${s.to}</small></div><span class="amt">${s.pct}</span></div><div class="bot"><span>${s.by}</span>${pill(s.st[0], s.st[1])}</div>${s.note ? `<small class="hint">${s.note}</small>` : ''}</div>`).join('')}</div></div>`;
  }
  return `${renderTopbar('Configuración de facturación', 'Precios, mora, emisión, imputación, pago anual y descuentos')}
    ${tabs('ctabs', t, state.tab, 'tab')}<div class="tabpanel stack">${body}</div>`;
}

function lateStatusBlock() {
  const dir = state.role === 'director';
  if (state.decided) return `<div class="alert neutral"><div class="aico" style="color:var(--accent)">${svg('cal')}</div><div class="atxt"><b>Aprobado: recargo 6% desde 01/11/2026</b>Las cuotas que venzan desde esa fecha usan 6%; las que ya vencieron siguen con 5% en todos sus recargos.</div>${dir ? `<div class="aact"><button class="btn outline danger-text" id="cancel-scheduled">Cancelar antes de regir</button></div>` : ''}</div>`;
  if (state.lateScn === 'pending' || state.proposalSent) return `<div class="alert warning"><div class="aico">${svg('clock')}</div><div class="atxt"><b>Propuesta pendiente del director: recargo 5% → 6% desde 01/11/2026</b>Enviada por Romina Castro el 05/10/2026. Si llega al 01/11 sin decisión, vence sola y hay que cargarla de nuevo. Mientras esté abierta no se puede proponer otro cambio de mora.</div><div class="aact">${dir ? '<button class="btn outline" data-view="decide">Ver en Aprobaciones</button>' : '<button class="btn outline" id="withdraw">Retirar propuesta</button>'}</div></div>`;
  return '';
}

function viewTopic() {
  const dir = state.role === 'director';
  const editing = state.lateScn === 'propose' && state.editing && !state.proposalSent && !state.decided;
  const bad = new Set(state.violations.map(v => v.field));
  const cmp = `<div class="cmp"><span class="ch">Valor</span><span class="ch hide-sm">Vigente</span><span class="ch hide-sm">${editing ? (dir ? 'Nuevo' : 'Propuesto') : 'Propuesto'}</span>
    ${LATE_FIELDS.map(f => {
      const prop = editing ? state.form[f.id] : f.prop;
      return `<span class="clabel">${f.label}</span><span class="cv">${f.cur} ${f.unit}</span>${editing ? `<span style="display:flex;gap:6px;align-items:center"><input class="input mono ${bad.has(f.id) ? 'bad' : ''}" id="f-${f.id}" value="${prop}" inputmode="decimal" style="max-width:110px" aria-label="${f.label}"><span class="hint">${f.unit}</span></span>` : `<span class="cv ${prop !== f.cur ? 'changed' : ''}">${prop} ${f.unit}</span>`}`;
    }).join('')}</div>`;
  const form = editing ? `<div class="field"><label>Desde cuándo rige</label><div class="radio-row"><label><input type="radio" name="eff" value="today" ${state.eff === 'today' ? 'checked' : ''}> Desde hoy (07/10/2026)</label><label><input type="radio" name="eff" value="date" ${state.eff === 'date' ? 'checked' : ''}> Desde una fecha</label></div>
      ${state.eff === 'date' ? `<input class="input ${bad.has('eff') ? 'bad' : ''}" type="date" id="eff-date" value="${state.effDate}" style="max-width:200px">` : ''}<small class="hint">Nunca una fecha pasada. Cada cuota atrasada sigue con el porcentaje vigente cuando venció.</small></div>
      ${state.violations.length ? `<ul class="violations" role="alert">${state.violations.map(v => `<li>${v.message}<span class="vcode">${v.code}</span></li>`).join('')}</ul>` : ''}
      <div class="field"><label for="why">Justificación</label><textarea class="textarea" id="why" placeholder="Ej.: el 5% no cubre el costo financiero del atraso."></textarea></div>
      <div class="row-between" style="justify-content:flex-end"><button class="btn outline" id="stop-edit">Cancelar</button><button class="btn gradient" id="send-proposal">${dir ? 'Publicar cambio' : 'Enviar al director'}</button></div>` : '';
  return `<div class="crumb"><button data-view="config">Configuración de facturación</button><span>›</span><span>Mora</span></div>
    ${renderTopbar('Mora', 'Una sola política para todo el instituto · vigente v3 desde 01/03/2026')}
    ${lateStatusBlock()}
    <div class="glass panel"><div class="row-between"><h2>${editing ? (dir ? 'Cambiar la política' : 'Proponer un cambio') : 'Valores'}</h2>${editing ? '' : (state.lateScn === 'pending' || state.proposalSent) ? `<span style="display:flex;gap:8px;align-items:center;flex-wrap:wrap"><span class="hint">Ya hay una propuesta abierta sobre mora</span><button class="btn gradient sm" disabled>${dir ? 'Cambiar política' : 'Proponer cambio'}</button></span>` : `<button class="btn gradient sm" id="start-edit">${dir ? 'Cambiar política' : 'Proponer cambio'}</button>`}</div>
      ${cmp}${form}</div>
    <div class="stack" style="gap:10px"><h2 class="section-title">Historial de versiones</h2>
    <div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Versión</th><th>Cambio</th><th>Rige desde</th><th>Propuesto por</th><th>Decisión</th><th class="c-pr">Estado</th></tr></thead>
    <tbody>${LATE_HISTORY.filter(h => !(h.v === 'Propuesta' && state.lateScn === 'propose' && !state.proposalSent)).map(h => { const st = h.v === 'Propuesta' && state.decided ? ['accent', 'Aprobada · programada'] : h.st; return `<tr class="row"><td class="c-pl mono">${h.v}</td><td>${h.what}</td><td class="mono">${h.from}</td><td style="font-size:12.5px">${h.by}</td><td style="font-size:12.5px;max-width:280px" class="${h.st[1] === 'Rechazada' ? '' : 'hint'}">${h.v === 'Propuesta' && state.decided ? 'Lic. Andrea Molina · 07/10/2026' : h.dec}</td><td class="c-pr">${pill(st[0], st[1])}</td></tr>`; }).join('')}</tbody></table></div>
    <div class="cards">${LATE_HISTORY.map(h => `<div class="mcard"><div class="top"><div class="person"><b>${h.what}</b><small>${h.v} · rige desde ${h.from}</small></div>${pill(h.st[0], h.st[1])}</div><small class="hint">${h.by} · ${h.dec}</small></div>`).join('')}</div></div></div>`;
}

function viewDecide() {
  return `<button class="back" data-view="topic">${svg('back')}Volver a Mora</button>
    ${renderTopbar('Propuesta de mora', 'Enviada por Romina Castro el 05/10/2026 · vence el 01/11/2026 si no se decide')}
    <div class="grid-aside">
      <div class="glass panel"><h2>Qué cambia</h2>
        <div class="cmp"><span class="ch">Valor</span><span class="ch hide-sm">Vigente</span><span class="ch hide-sm">Propuesto</span>${LATE_FIELDS.map(f => `<span class="clabel">${f.label}</span><span class="cv">${f.cur} ${f.unit}</span><span class="cv ${f.prop !== f.cur ? 'changed' : ''}">${f.prop} ${f.unit}</span>`).join('')}</div>
        <dl class="kv"><dt>Rige desde</dt><dd>01/11/2026</dd><dt>Justificación</dt><dd style="font-weight:500">La inflación de los últimos meses hace que el 5% no cubra el costo financiero del atraso.</dd></dl></div>
      <div class="glass panel"><h2>Si aprobás</h2>
        <div class="outcome"><div class="ln"><i class="success"></i><span>Las cuotas que venzan desde el <b>01/11/2026</b> suman 6% por mes de atraso.</span></div>
        <div class="ln"><i class="neutral"></i><span>Las 41 cuotas hoy vencidas siguen con 5% en todos sus recargos. Los recargos emitidos no cambian.</span></div>
        <div class="ln"><i class="neutral"></i><span>Hasta el 31/10 lo podés cancelar con motivo.</span></div></div>
        <div class="row-between" style="justify-content:flex-end"><button class="btn outline danger-text" id="reject-proposal">Rechazar</button><button class="btn gradient" id="approve-proposal">Aprobar</button></div></div>
    </div>`;
}

function validateDiscount() {
  const f = state.dForm; const v = [];
  if (f.kind === 'Beca' && f.applies !== 'Cuota mensual') v.push({ code: 'SCHOLARSHIP_ONLY_FOR_MONTHLY_INSTALLMENTS', message: 'Una beca solo puede aplicarse a cuotas mensuales. Para bonificar la matrícula, creá un descuento de tipo matrícula.' });
  if (f.calc === 'pct' && (+f.value <= 0 || +f.value > 100)) v.push({ code: 'DISCOUNT_PERCENTAGE_OUT_OF_RANGE', message: 'El porcentaje tiene que estar entre 1% y 100%.' });
  if (false) v.push({ code: 'INSTALLMENT_COUNT_ONLY_FOR_MONTHLY', message: 'La cantidad de cuotas solo aplica a descuentos de cuota mensual.' });
  if (!f.prio || +f.prio < 1) v.push({ code: 'DISCOUNT_PRIORITY_REQUIRED', message: 'La prioridad es obligatoria (1 es la más alta).' });
  return v;
}

function viewDiscountNew() {
  const f = state.dForm; const dir = state.role === 'director';
  const radio = (name, opts, cur) => `<div class="radio-row">${opts.map(o => `<label><input type="radio" name="${name}" value="${o[0]}" ${cur === o[0] ? 'checked' : ''}> ${o[1]}</label>`).join('')}</div>`;
  return `<button class="back" data-view="config">${svg('back')}Volver a Descuentos</button>
    ${renderTopbar('Nuevo descuento', '')}
    <div class="grid-aside"><div class="glass panel">
      <div class="field"><label for="d-name">Nombre</label><input class="input" id="d-name" value="Promoción Día del Enfermero"></div>
      <div class="field"><label>Tipo</label>${radio('d-kind', [['Promoción', 'Promoción'], ['Beca', 'Beca'], ['Cohorte', 'Cohorte'], ['Manual', 'Manual']], f.kind)}</div>
      <div class="field"><label>Aplica a</label>${radio('d-applies', [['Cuota mensual', 'Cuota mensual'], ['Matrícula', 'Matrícula'], ['Pago anual', 'Pago anual']], f.applies)}<small class="hint">Un descuento aplica a un solo tipo de factura.</small></div>
      <div class="fields"><div class="field"><label>Cálculo</label>${radio('d-calc', [['pct', 'Porcentaje'], ['fixed', 'Monto fijo']], f.calc)}</div>
        <div class="field"><label for="d-value">${f.calc === 'pct' ? 'Porcentaje' : 'Monto'}</label><input class="input mono" id="d-value" value="${f.value}"></div>
        <div class="field"><label for="d-inst">Cantidad de cuotas</label><input class="input mono" id="d-inst" value="${f.applies === 'Cuota mensual' ? f.inst : '1'}" ${f.applies === 'Cuota mensual' ? '' : 'disabled'}><small>${f.applies === 'Cuota mensual' ? 'Vacío = todas las del año lectivo.' : 'Se aplica una vez: es una sola factura.'}</small></div>
        <div class="field"><label for="d-prio">Prioridad</label><input class="input mono" id="d-prio" value="${f.prio}"><small>Desempata entre descuentos del mismo monto.</small></div>
        <div class="field"><label for="d-cap">Tope por factura (opcional)</label><input class="input mono" id="d-cap" value="${f.cap}"></div>
        <div class="field"><label for="d-from">Disponible desde</label><input class="input" type="date" id="d-from" value="2026-11-01" min="2026-10-07"></div></div>
      <div class="field"><label for="d-why">Justificación</label><textarea class="textarea" id="d-why">Campaña por el Día del Enfermero (21/11) para reinscripción 2027.</textarea></div>
      ${state.dViolations.length ? `<ul class="violations" role="alert">${state.dViolations.map(v => `<li>${v.message}<span class="vcode">${v.code}</span></li>`).join('')}</ul>` : ''}
      <div class="row-between" style="justify-content:flex-end"><button class="btn outline" data-view="config">Cancelar</button><button class="btn gradient" id="d-save">${dir ? 'Crear descuento' : 'Enviar al director'}</button></div>
    </div>
    <div class="glass panel"><h2>Ejemplo</h2><div class="sumlist"><div class="sumrow"><span>Cuota mensual Enfermería</span><span class="mono">$550.000</span></div><div class="sumrow"><span>${esc(f.kind)} ${f.calc === 'pct' ? f.value + '%' : money(+f.value)} · cuota 1 de ${f.inst || 'todas'}</span><span class="mono credit">−${money(Math.min(f.calc === 'pct' ? 550000 * (+f.value || 0) / 100 : +f.value || 0, +f.cap || Infinity))}</span></div></div>
      <div class="sumtot"><span>Total</span><span class="mono">${money(Math.max(550000 - Math.min(f.calc === 'pct' ? 550000 * (+f.value || 0) / 100 : +f.value || 0, +f.cap || Infinity), 0))}</span></div>
      <div class="hint">Si el alumno tiene otro descuento de cuota mayor, este no se aplica y su cuenta de cuotas no avanza.</div></div></div>`;
}

function viewScholarshipNew() {
  const st = SCH_STUDENTS.find(s => s.id === state.schStudent);
  const dir = state.role === 'director';
  return `<button class="back" data-view="config">${svg('back')}Volver a Becas</button>
    ${renderTopbar('Otorgar beca', 'Descuenta solo cuotas mensuales')}
    <div class="grid-aside"><div class="glass panel">
      <div class="field"><label for="s-student">Alumno e inscripción</label><div class="select-wrap"><select class="select" id="s-student" style="width:100%">${SCH_STUDENTS.map(s => `<option value="${s.id}" ${s.id === state.schStudent ? 'selected' : ''}>${s.label}${s.ok ? '' : ' · no disponible'}</option>`).join('')}</select>${svg('chev')}</div>
        ${st.ok ? '' : `<div class="notice warning" role="alert"><b>No se puede otorgar.</b> ${st.why}</div>`}</div>
      <fieldset style="border:0;padding:0;margin:0;display:flex;flex-direction:column;gap:14px" ${st.ok ? '' : 'disabled'}>
      <div class="fields"><div class="field"><label for="s-pct">Porcentaje</label><input class="input mono" id="s-pct" value="${state.schPct}"></div>
        <div class="field"><label for="s-from">Desde la cuota de</label><input class="input" type="month" id="s-from" value="${state.schFrom}" min="${NEXT_INVOICE}" max="2026-12"><small>La beca puede empezar desde la próxima cuota a emitir.</small></div>
        <div class="field"><label for="s-to">Hasta la cuota de</label><input class="input" type="month" id="s-to" value="2026-12" min="${NEXT_INVOICE}" max="2026-12"><small>Por defecto, fin del año lectivo 2026.</small></div></div>
      <div class="field"><label for="s-why">Motivo</label><textarea class="textarea" id="s-why">Beca por rendimiento académico, resolución interna 14/2026.</textarea></div>
      </fieldset>
      ${state.schViolations.length ? `<ul class="violations" role="alert">${state.schViolations.map(v => `<li>${v.message}<span class="vcode">${v.code}</span></li>`).join('')}</ul>` : ''}
      <div class="row-between" style="justify-content:flex-end"><button class="btn outline" data-view="config">Cancelar</button><button class="btn gradient" id="s-save" ${st.ok ? '' : 'disabled'}>${dir ? 'Otorgar beca' : 'Enviar al director'}</button></div>
    </div>
    <div class="glass panel"><h2>Qué pasa</h2><div class="outcome">
      <div class="ln"><i class="success"></i><span>Cada cuota mensual desde ${monthName(state.schFrom)} hasta la de diciembre lleva un descuento del ${state.schPct} % sobre el precio de lista.</span></div>
      <div class="ln"><i class="neutral"></i><span>No alcanza la matrícula. Para bonificarla, usá un descuento de tipo matrícula.</span></div>
      <div class="ln"><i class="neutral"></i><span>Mientras la beca esté vigente no se le ofrece el pago anual.</span></div>
      <div class="ln"><i class="warning"></i><span>Se aplica desde la próxima cuota a emitir: las cuotas ya emitidas no cambian y no se genera ninguna nota de crédito. Si hay que devolver algo de una cuota emitida, se hace con una nota de crédito por error de facturación que aprueba el director.</span></div>
      ${dir ? '' : `<div class="ln"><i class="warning"></i><span>Si el director no la aprueba antes del ${firstDay(state.schFrom)}, la propuesta vence y hay que volver a cargarla.</span></div>`}
    </div></div></div>`;
}

function mockbar() {
  return `<div class="mockbar"><b>Mockup · rol</b>
    <button class="chip" data-role="administrativo" aria-pressed="${state.role === 'administrativo'}">Administrativo</button>
    <button class="chip" data-role="director" aria-pressed="${state.role === 'director'}">Director</button>
    <b style="margin-left:8px">Mora</b>
    <button class="chip" data-late="pending" aria-pressed="${state.lateScn === 'pending'}">Con propuesta pendiente</button>
    <button class="chip" data-late="propose" aria-pressed="${state.lateScn === 'propose'}">Proponer cambio</button>
    <b style="margin-left:8px">Escenario de beca</b>
    <button class="chip" data-sch="pending" aria-pressed="${state.schScn === 'pending'}">Pendiente</button>
    <button class="chip" data-sch="expired" aria-pressed="${state.schScn === 'expired'}">Vencida</button>
    ${state.view === 'topic' && state.lateScn === 'propose' && !state.proposalSent ? '<button class="chip" id="break">Cargar con errores</button>' : ''}${state.view === 'discount-new' ? '<button class="chip" id="d-break">Descuento con errores</button>' : ''}${state.view === 'scholarship-new' ? '<button class="chip" id="s-break">Beca con errores</button>' : ''}</div>`;
}

function render() {
  const main = { config: viewConfig, topic: viewTopic, decide: viewDecide, 'discount-new': viewDiscountNew, 'scholarship-new': viewScholarshipNew }[state.view]();
  const c = state.role === 'director' && state.lateScn === 'pending' && !state.decided ? { aprobaciones: 1 } : {};
  const active = state.view === 'decide' ? 'aprobaciones' : 'configuracion';
  document.getElementById('sidebar').innerHTML = renderSidebar(state.role, active, c);
  document.getElementById('main').innerHTML = mockbar() + main;
  document.getElementById('overlay').innerHTML = (state.drawer ? `<div class="drawer-bg" id="drawer-bg"></div><aside class="drawer">${renderSidebar(state.role, active, c)}</aside>` : '') + (state.dialog ? reasonDialog(state.dialog) : '');
  requestAnimationFrame(moveAllSliders);
}
const go = (v) => { state.view = v; state.drawer = false; window.scrollTo(0, 0); render(); };

function validateLate() {
  const v = [];
  const f = state.form;
  if (!(+f.pct > 0 && +f.pct <= 10)) v.push({ field: 'pct', code: 'LATE_FEE_PERCENTAGE_OUT_OF_RANGE', message: 'El recargo mensual tiene que ser mayor a 0% y como máximo 10%.' });
  if (!(+f.cap >= 1)) v.push({ field: 'cap', code: 'LATE_FEE_CAP_REQUIRED', message: 'El tope tiene que ser de al menos 1 mes.' });
  if (!(+f.grace >= 0)) v.push({ field: 'grace', code: 'GRACE_DAYS_INVALID', message: 'Los días de gracia no pueden ser negativos.' });
  if (state.eff === 'date' && state.effDate < '2026-10-07') v.push({ field: 'eff', code: 'RETROACTIVE_EFFECTIVE_DATE', message: 'La vigencia no puede ser anterior a hoy (07/10/2026).' });
  if (f.pct === '5' && f.cap === '3' && f.grace === '30') v.push({ field: 'pct', code: 'NO_CHANGES', message: 'La propuesta es igual a la versión vigente.' });
  return v;
}

document.addEventListener('click', (e) => {
  const t = e.target.closest('button, [data-topic], input[type=radio]');
  if (!t) { if (e.target.id === 'drawer-bg') { state.drawer = false; render(); } if (e.target.id === 'dlg-bg') { state.dialog = null; render(); } return; }
  const d = t.dataset;
  if (t.id === 'theme') { toggleTheme(); return render(); }
  if (t.id === 'burger') { state.drawer = true; return render(); }
  if (d.role) { state.role = d.role; if (state.view === 'decide' && d.role !== 'director') state.view = 'topic'; return render(); }
  if (d.late) { state.editing = d.late === 'propose'; state.lateScn = d.late; state.proposalSent = false; state.decided = false; state.violations = []; state.form = { grace: '30', pct: '6', cap: '3' }; state.effDate = '2026-11-01'; state.eff = 'date'; return go('topic'); }
  if (d.nav) { if (d.nav === 'configuracion') return go('config'); if (d.nav === 'aprobaciones' && state.lateScn === 'pending' && !state.decided) return go('decide'); toast('Fuera del alcance de este mockup (ver V2-15)'); return; }
  if (d.sch) { state.schScn = d.sch; state.tab = 'scholarships'; return go('config'); }
  if (t.id === 'sch-reload') { state.schStudent = 'p5'; state.schPct = '50'; state.schFrom = NEXT_INVOICE; state.schViolations = []; return go('scholarship-new'); }
  if (t.id === 's-break') { state.schFrom = '2026-10'; state.schViolations = []; return render(); }
  if (d.view) { if (d.view === 'scholarship-new') state.schViolations = []; return go(d.view); }
  if (d.tab) { state.tab = d.tab; return render(); }
  if (d.topic) { if (d.topic === 'late') return go('topic'); toast('Mismo patrón que Mora: valores vigentes, propuesta y versiones.'); return; }
  if (t.name === 'eff') { state.eff = t.value; return render(); }
  if (t.id === 'start-edit') { state.lateScn = 'propose'; state.editing = true; state.violations = []; return render(); }
  if (t.id === 'stop-edit') { state.editing = false; state.violations = []; return render(); }
  if (t.id === 'break') { state.editing = true; state.form = { grace: '30', pct: '0', cap: '0' }; state.eff = 'date'; state.effDate = '2026-10-01'; state.violations = []; return render(); }
  if (t.id === 'send-proposal') {
    LATE_FIELDS.forEach(f => { state.form[f.id] = document.getElementById('f-' + f.id).value.trim(); });
    const ed = document.getElementById('eff-date'); if (ed) state.effDate = ed.value;
    state.violations = validateLate();
    if (state.violations.length) return render();
    if (state.role === 'director') { state.decided = true; render(); toast('Cambio publicado. Rige desde la fecha elegida.'); return; }
    state.proposalSent = true; render(); toast('Propuesta enviada. Avisamos al director.'); return;
  }
  if (t.id === 'withdraw') { state.lateScn = 'propose'; state.editing = false; state.proposalSent = false; render(); toast('Propuesta retirada. Ya podés cargar otra.'); return; }
  if (t.id === 'approve-proposal') { state.decided = true; go('topic'); toast('Aprobada. Avisamos a Romina Castro.'); return; }
  if (t.id === 'reject-proposal') { state.dialog = { title: 'Rechazar propuesta de mora', label: 'Motivo (lo ve el administrativo)', placeholder: 'Ej.: preferimos esperar al año lectivo 2027.', confirm: 'Rechazar', action: 'reject' }; return render(); }
  if (t.id === 'cancel-scheduled') { state.dialog = { title: 'Cancelar antes de regir', body: 'El 5% sigue vigente. Queda en el historial como "Cancelada antes de regir" con tu motivo.', label: 'Motivo', placeholder: 'Ej.: lo revisamos con el presupuesto 2027.', confirm: 'Cancelar el cambio', action: 'cancel' }; return render(); }
  if (t.name === 'd-kind' || t.name === 'd-applies' || t.name === 'd-calc') { const k = { 'd-kind': 'kind', 'd-applies': 'applies', 'd-calc': 'calc' }[t.name]; state.dForm[k] = t.value; if (k === 'applies' && t.value !== 'Cuota mensual') state.dForm.inst = '1'; state.dViolations = []; return render(); }
  if (t.id === 'd-break') { state.dForm = { kind: 'Beca', applies: 'Matrícula', calc: 'pct', value: '120', inst: '3', prio: '', cap: '' }; state.dViolations = []; return render(); }
  if (t.id === 'd-save') { state.dViolations = validateDiscount(); if (state.dViolations.length) return render(); state.tab = 'discounts'; go('config'); toast(state.role === 'director' ? 'Descuento creado.' : 'Descuento enviado al director.'); return; }
  if (t.id === 's-save') { state.schViolations = state.schFrom < NEXT_INVOICE ? [{ code: 'SCHOLARSHIP_START_BEFORE_NEXT_INVOICE', message: 'La beca puede empezar desde la próxima cuota a emitir (noviembre de 2026).' }] : []; if (state.schViolations.length) return render(); state.tab = 'scholarships'; go('config'); toast(state.role === 'director' ? 'Beca otorgada.' : 'Beca enviada al director para su aprobación.'); return; }
  if (d.dlg === 'cancel') { state.dialog = null; return render(); }
  if (d.dlg === 'ok') {
    const v = document.getElementById('dlg-reason').value.trim();
    if (!v) { document.getElementById('dlg-err').textContent = 'El motivo es obligatorio.'; return; }
    const a = state.dialog.action; state.dialog = null;
    if (a === 'reject') { state.lateScn = 'propose'; state.proposalSent = false; go('topic'); toast('Propuesta rechazada. Avisamos a Romina Castro.'); }
    if (a === 'cancel') { state.decided = false; state.lateScn = 'propose'; render(); toast('Cambio cancelado antes de regir.'); }
  }
});
document.addEventListener('keydown', (e) => { if (e.key === 'Enter' && e.target.dataset && e.target.dataset.topic) e.target.click(); });
document.addEventListener('input', (e) => {
  const map = { 'd-value': 'value', 'd-inst': 'inst', 'd-prio': 'prio', 'd-cap': 'cap' };
  if (map[e.target.id]) { state.dForm[map[e.target.id]] = e.target.value; }
  if (e.target.id === 's-pct') state.schPct = e.target.value;
});
document.addEventListener('change', (e) => {
  if (e.target.id === 's-student') { state.schStudent = e.target.value; render(); }
  if (e.target.id === 's-from') { state.schFrom = e.target.value; render(); }
  if (['d-value', 'd-inst', 'd-prio', 'd-cap', 's-pct'].includes(e.target.id)) render();
});
window.addEventListener('resize', moveAllSliders);
render();
</script>

```
