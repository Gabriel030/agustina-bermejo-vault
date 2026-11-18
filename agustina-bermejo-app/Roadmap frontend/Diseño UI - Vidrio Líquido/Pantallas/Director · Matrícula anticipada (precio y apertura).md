---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Años lectivos · Precios · Estado de cuenta (staff)
rol: Director, Administrativo
archivo original: MatriculaAnticipadaDirector.html
artifact: https://claude.ai/artifact/Gx52qVJqYX8Hi8aVMUD9Cq
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (Gabriel, 2026-11-08)
---

# Director · Matrícula anticipada (precio y apertura)

Paquete V2-20d de [[Fase V2-20 - Matrícula del año siguiente anticipada]] (D-523, D-526, D-528 a D-532): lado Director y staff de la matrícula anticipada. Complementa a [[Alumno y staff · Matrícula anticipada]] (lado alumno, aprobado). Hecho el 07/11/2026. Extiende `AniosLectivosSection.jsx`, la pantalla Precios ([[Gestión · Precios]]) y el estado de cuenta de `AdministrativoFacturacion.jsx`; no se tocó código.

## Qué muestra

- **Años lectivos (Director)**: por año, una línea "Matrícula anticipada: abre el 01/11/2026" (solo lo que importa). Alerta roja "Falta el precio de la matrícula 2027" con "Cargar el precio" que lleva a Nueva versión con el año 2027 preseleccionado. Alerta amarilla si la apertura es posterior a la emisión regular (Q12). Escenarios: todo en orden, falta el precio, apertura tardía, apertura congelada.
- **Configurar cobro (página de 2 pasos, reemplaza al Dialog actual)**: paso Cambios con el campo nuevo "Matrícula anticipada · Abre" (Con la inscripción / Desde una fecha, máximo el cierre de la ventana; congelada como `Input readOnly` con candado cuando ya hay anticipadas emitidas) más los campos que ya existían; paso Confirmar con tabla Hoy / Nuevo y solo los campos que cambian.
- **Precios**: la matrícula 2027 es una línea "Anticipada 2027 · $52.000 desde 01/01/2027" bajo el concepto Matrícula (no una fila propia) con pill Programado o "Sin precio 2027"; la falta cuenta en el StatCard "Conceptos sin precio". En móvil, cards con el nombre de la carrera.
- **Nueva versión**: campo opcional "Año lectivo al que aplica" (Select con Ninguno / 2027; 2028 deshabilitado porque no tiene año lectivo cargado) con tooltip "Se usa para la matrícula que se paga por adelantado". Validación en vivo `ADVANCE_PRICE_STARTS_AFTER_REGULAR_EMISSION` si la vigencia es posterior al 01/01/2027. Director "Publicar cambio", administrativo "Enviar propuesta" (D-119).
- **Estado de cuenta (staff)**: botón outline "Generar matrícula 2027" en la tarjeta de la inscripción, con el motivo visible si no está disponible (cuotas vencidas, sin precio, todavía no abrió); Dialog breve de confirmación (importe, vencimiento, no se devuelve). La fila "Matrícula 2027 · anticipada" se expande con detalle y acciones inline: Anular factura (Dialog con motivo, justificación obligatoria y efectos; administrativo con factura pagada ve "Enviar a autorización" y queda la pill "Anulación pendiente") y Ver factura. El cobro usa el botón existente "Cobrar en efectivo" (se aplica primero a lo más vencido).
- Mockbar: pantalla, escenario del año 2027, estado de la alumna, rol. Responsive verificado a 1440 y 390 px, claro y oscuro, sin scroll horizontal.

## Componentes a usar

Existentes: `PageContainer`, `GlassCard`, `Table`/`DataTable`, `StatusPill`, `StatCard`, `Stepper`, `Select`, `Input` (`readOnly`), `Textarea`, `Switch`/`Checkbox`, `RadioGroup`, `Button` (`gradient`/`outline`/`destructive`), `Dialog`, `Breadcrumb`, `InfoTip`, toast `sonner`; de billing, `CancelInvoiceDialog` (con `executesImmediately`), `PendingRequestActions`, `InvoiceActions`/`invoiceActionsOf`, `CashPaymentDialog` y `ViolationList` (de la nota de Precios). Patrón de confirmación Hoy / Nuevo de `ReminderConfirmStep`.

Cambios sobre lo existente (no son componentes nuevos):
- `ConfigurarAnioDialog` pasa a página de 2 pasos (decisión pendiente, Q-A).
- `CashPaymentDialog` hoy no recibe una factura puntual: el mockup no pone cobro por fila (Q-B).
- "Generar matrícula" no existe en el estado de cuenta: botón nuevo sobre componentes existentes.

## Revisión ux-advisor

**Previa (aplicada):** reusar `CancelInvoiceDialog` y `invoiceActionsOf` en vez de un Dialog y un menú nuevos; sin cobro por fila; no extender el Dialog de 10 campos; alerta de falta de precio solo en Años lectivos y contada en el StatCard de Precios; la anticipada como línea bajo Matrícula; apertura congelada readOnly; confirmación breve al generar y botón en la tarjeta de la inscripción.
**Posterior (corregido):** la confirmación ahora compara todos los campos cambiados (no solo la apertura) y se deshabilita sin cambios; el efecto de la anulación con autorización es condicional y deja pill de pedido pendiente; el agrupador de carrera en cards móviles; nombre de usuario del drawer; control muerto en Precios; "Publicar cambio" para el director; fecha de apertura coherente entre pantallas; cobro con cuota vencida incluida.
**Descartado:** mostrar 2028 deshabilitado con leyenda (no omitirlo): se deja para que el Director vea por qué no puede; decidir en la revisión.

## Iteración 2 (7-nov): impacto de cada decisión

Feedback del usuario: "que se entienda mejor el impacto de cada decisión". Aplicado:
- **Configurar cobro, paso Confirmar:** línea de tiempo "Qué va a pasar con 2027" (apertura, emisión regular, vencimiento y cierre de ventana, anulación automática del 01/03) que se recalcula con la fecha elegida, y "Para tener en cuenta" con números del ejemplo (187 de 214 alumnas habilitadas, precio congelado, no reserva banca, impaga se anula sola, pagada no se devuelve). Sin cambios no se muestra impacto.
- **Nueva versión:** panel "Qué va a pasar" en vivo (cambia con precio, fecha y año): quién paga qué y desde cuándo, diferencia contra 2026, "se destraba" cuando faltaba el precio, y que lo ya generado conserva su precio.
- **Años lectivos y Precios:** la alerta dice la consecuencia ("hoy 214 alumnas no ven la matrícula anticipada; al cargar el precio, 187 podrán generarla desde el 01/11/2026").
- **Staff:** ficha "Qué cambia" antes de Generar y de Anular. Regla corregida (decisión 7-nov): el administrativo propone y el Director aprueba también las impagas; la pagada no se anula por esta vía, se pide reembolso (D-159); el cobro usa "Cobrar en efectivo" (FIFO).
- **Apertura por defecto:** el default pasa a una fecha explícita (01/11/2026). "Con la inscripción" (01/02/2027) queda con tooltip de que es posterior a la emisión regular de enero (Q12). Una sola fuente de la fecha en todas las pantallas.

**Revisión ux-advisor (iteración 2), descartado:** pasar la anulación a 2 pasos (se mantiene `CancelInvoiceDialog` existente, acción irreversible y único caso legítimo de Dialog); derivar la apertura de `meses de anticipación` (cambia el modelo de V2-20a, decisión del usuario). Aplicado: texto del diálogo de Generar recortado a lo propio del acto, resto a tooltip; sin duplicados en detalle de fila.

## Iteración 3 (7-nov): cada campo explicado

Feedback del usuario: no se entendía "Meses de anticipación a la inscripción"; pidió asterisco, explicación con número y entender el efecto de todos los campos.

**Qué es `enrollmentFeeLeadMonths` (verificado en `EnrollmentFeeSlotDueThisMonthSpecification.emissionMonth` y `ReenrollmentFeeDueDateStrategy`):** el mes de emisión de la matrícula regular es el mes en que abre la ventana de inscripción menos N meses (default 1; rango 0 a 6). Con N=1 e inscripción abriendo el 01/02/2027, la factura se genera en enero 2027 (entre el 1 y el 5). **El vencimiento no es "a los 10 días":** es el cierre de la ventana (28/02/2027). Los "días de vencimiento fuera de ventana" (default 10) solo aplican si la matrícula se genera cuando la ventana ya cerró (emisión + N días).

**Configurar cobro:** dos columnas; a la derecha "Así queda el año 2027" (línea de tiempo en vivo con el mes de emisión, apertura, inicio de inscripción, vencimiento y anulación automática; con 2 matrículas suma la de julio). Cada campo no obvio lleva asterisco y su explicación con ejemplo numérico justo debajo, que se recalcula al escribir: * apertura de la anticipada, ** mes de la matrícula, *** meses de anticipación, **** días de vencimiento fuera de ventana. La cantidad de matrículas y los bloqueos se aclaran con su propio texto ("Si la matrícula está impaga, la alumna no puede…").
**Nueva versión:** notas * año lectivo al que aplica y ** desde cuándo rige, con ejemplo en vivo (cuánto paga quien adelanta y quien espera a la emisión).
**Precios y estado de cuenta:** nota * de "Anticipada" con los números del caso; tooltips en Generar matrícula, Anular y apertura; Pedir reembolso ya con tooltip.

**Revisión ux-advisor (iteración 3), aplicado:** asteriscos en orden de lectura, notas pegadas al campo (no en un bloque lejano), "opcional" fuera del label, desempate estable en la línea de tiempo, la cantidad de matrículas se refleja en la línea de tiempo. **Descartado:** índices numéricos en vez de asteriscos (el usuario pidió asterisco). **Limitación:** cambiar "Mes de la matrícula" o "Días de vencimiento" solo actualiza su nota, no la línea de tiempo.

## Preguntas abiertas

Ver el reporte de la sesión y [[Fase V2-20 - Matrícula del año siguiente anticipada]] §15.

Ver el reporte de la sesión (Q-A a Q-F) y [[Fase V2-20 - Matrícula del año siguiente anticipada]] §15.

## Código fuente

Copia standalone en `html/Director · Matrícula anticipada (precio y apertura).html`.

```html
<title>Matrícula anticipada · Director</title>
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
.yblock { padding: 18px 22px; display: flex; flex-direction: column; gap: 2px; }
.yrow { display: flex; gap: 16px; align-items: center; flex-wrap: wrap; padding: 12px 0; }
.yrow + .yrow { border-top: 1px solid var(--border); }
.yrow .ico { width: 42px; height: 42px; border-radius: 13px; background: var(--accent-soft); color: var(--accent); display: grid; place-items: center; flex-shrink: 0; }
.yrow .ico svg { width: 20px; height: 20px; }
.yrow.blocked .ico { background: var(--neutral-bg); color: var(--ink-faint); }
.yrow .txt { flex: 1; min-width: 220px; }
.yrow .txt b { font-weight: 700; font-size: 14.5px; }
.yrow .txt p { margin: 3px 0 0; color: var(--ink-soft); font-size: 13px; }
.yrow .txt .why { display: block; margin-top: 3px; font-size: 13px; color: var(--ink); font-weight: 600; }
.how { margin: 0; padding: 0; list-style: none; display: flex; flex-direction: column; gap: 12px; counter-reset: n; }
.how li { display: grid; grid-template-columns: 24px minmax(0, 1fr); gap: 10px; font-size: 13.5px; counter-increment: n; }
.how li::before { content: counter(n); width: 24px; height: 24px; border-radius: 50%; background: var(--neutral-bg); color: var(--neutral-ink); display: grid; place-items: center; font-size: 12px; font-weight: 700; }
.how small { display: block; color: var(--ink-faint); font-size: 12.5px; margin-top: 2px; }
.okhead { display: flex; gap: 14px; align-items: center; }
.okhead .eico { width: 48px; height: 48px; border-radius: 16px; background: var(--success-bg); color: var(--success); display: grid; place-items: center; flex-shrink: 0; }
.okhead .eico svg { width: 22px; height: 22px; }
.okhead b { font-family: var(--font-head); font-size: 17px; display: block; }
.okhead small { color: var(--ink-faint); font-size: 13px; }
@media (max-width: 640px) { .yrow .btn { width: 100%; } .okactions .btn { width: 100%; } }
.okactions { display: flex; gap: 10px; flex-wrap: wrap; }

.affix { position: relative; display: flex; align-items: center; }
.affix > span { position: absolute; left: 12px; color: var(--ink-faint); font-weight: 600; pointer-events: none; }
.affix .input { padding-left: 28px; }
.optblock { border: 1px solid var(--border); border-radius: 14px; padding: 12px 14px; }
.checkrow { display: flex; gap: 10px; align-items: flex-start; font-size: 13.5px; cursor: pointer; }
.checkrow small { display: block; color: var(--ink-faint); font-size: 12px; margin-top: 2px; }
.field-group { display: flex; flex-direction: column; gap: 12px; }
.field-group > .gtitle { font-size: 11px; font-weight: 700; letter-spacing: .08em; text-transform: uppercase; color: var(--ink-faint); }
.yearcard { padding: 18px 20px; display: flex; flex-direction: column; gap: 12px; }
.yearcard .yhead { display: flex; justify-content: space-between; gap: 12px; flex-wrap: wrap; align-items: flex-start; }
.yearcard .yhead b { font-family: var(--font-head); font-size: 16px; font-weight: 600; }
.yearcard .yhead small { display: block; color: var(--ink-faint); font-size: 12.5px; margin-top: 2px; }
.yline { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; font-size: 13px; color: var(--ink-soft); }
.yline svg { width: 15px; height: 15px; color: var(--ink-faint); flex-shrink: 0; }
.subline { display: block; margin-top: 3px; font-size: 12px; color: var(--ink-soft); }
.reasonlist { display: flex; flex-direction: column; gap: 8px; }
.reasonlist label { display: flex; gap: 10px; align-items: flex-start; padding: 10px 12px; border: 1px solid var(--border); border-radius: 12px; cursor: pointer; background: var(--surface); font-size: 13.5px; font-weight: 600; }
.reasonlist label small { display: block; font-weight: 400; color: var(--ink-faint); font-size: 12px; }
.reasonlist label:has(input:checked) { border-color: var(--accent); background: var(--accent-soft); }
.invact { display: flex; gap: 8px; flex-wrap: wrap; padding-top: 12px; align-items: center; }
.frozen { display: flex; gap: 8px; align-items: center; color: var(--ink-faint); font-size: 12.5px; }
.frozen svg { width: 14px; height: 14px; }
.enrollcard { padding: 16px 20px; display: flex; gap: 14px; justify-content: space-between; align-items: center; flex-wrap: wrap; }
.enrollcard .why { display: flex; gap: 6px; align-items: center; font-size: 12.5px; color: var(--ink-soft); margin-top: 4px; }
.enrollcard .why svg { width: 14px; height: 14px; color: var(--warning); }
.card-only { display: none; }
@media (max-width: 640px) { .btn.block-sm { width: 100%; } .dlg .dfoot .btn { flex: 1; } }
.fnotes { display: flex; flex-direction: column; gap: 8px; font-size: 12.5px; color: var(--ink-soft); line-height: 1.45; }
.fnotes p { margin: 0; }
.fnotes b, sup.ast { color: var(--accent); font-weight: 800; }
sup.ast { font-size: 15px; line-height: 0; margin-left: 2px; vertical-align: baseline; position: relative; top: 2px; }
.fnotes .ex { color: var(--ink); }
.grid-aside .sticky { position: sticky; top: 20px; }
.small.fn, small.fn { display: block; color: var(--ink-soft); font-size: 12.5px; line-height: 1.45; margin-top: 2px; }
small.fn b { color: var(--accent); font-weight: 800; }
small.fn .ex { color: var(--ink); }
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
function sidebarHtml(items, activeId, counts = {}, drawer = false) {
  const list = items.map(i => i.group ? `<div class="navgroup">${i.group}</div>` : `<button class="navitem ${i.id === activeId ? 'active' : ''}" data-nav="${i.id}" ${i.id === activeId ? 'aria-current="page"' : ''}>${svg(i.icon)}<span>${i.label}</span>${i.pill ? `<span class="tag acc" style="margin-left:auto">${i.pill}</span>` : ''}${counts[i.id] ? `<span class="ncount">${counts[i.id]}</span>` : ''}</button>`).join('');
  const who = isStaff() ? USER[S.staffRole] : 'Valentina Suárez';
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


const NAVD = [
  { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'alumnos', label: 'Alumnos', icon: 'users' },
  { id: 'personal', label: 'Personal', icon: 'usercog' }, { id: 'aprobaciones', label: 'Aprobaciones', icon: 'checkc' },
  { id: 'banco', label: 'Banco de materias', icon: 'book' }, { id: 'esquemas', label: 'Esquemas de evaluación', icon: 'clip' },
  { id: 'facturacion', label: 'Facturación', icon: 'receipt' }, { id: 'financiero', label: 'Financiero', icon: 'chart' }
];
const NAVAD = [
  { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'alumnos', label: 'Alumnos', icon: 'users' },
  { id: 'personal', label: 'Personal', icon: 'usercog' }, { id: 'facturacion', label: 'Facturación', icon: 'receipt' },
  { id: 'constancias', label: 'Constancias', icon: 'file' }, { id: 'asistencia', label: 'Solicitudes de asistencia', icon: 'calcheck' }
];
const USER = { administrativo: 'Marcos Ledesma', director: 'Inés Carbone' };
const CAREER = 'Tecnicatura en Enfermería', FEE27 = 52000, FEE26 = 45000, DUE = '28/02/2027', INV = 'A-0001-00004812';
const SCREENS = [['anios', 'Director · Años lectivos'], ['config', 'Director · Configurar cobro'], ['precios', 'Precios'], ['form', 'Precios · Nueva versión'], ['staff', 'Staff · Estado de cuenta']];
const YSCN = { ok: 'Todo en orden', missing: 'Falta el precio 2027', late: 'Apertura posterior a la emisión', frozen: 'Apertura congelada' };
const SSCN = { offer: 'Disponible', debt: 'Con cuotas vencidas', nofee: 'Sin precio 2027', early: 'Todavía no abre', issued: 'Emitida, impaga', paid: 'Pagada por adelantado' };
const S = { annulPending: false, staffRole: 'director',
  screen: 'anios', role: 'director', yscn: 'ok', sscn: 'offer', step: 0, open: true,
  cfg: { opens: 'date', date: '2026-11-01', count: '1', month: '1', lead: '1', late: '10', bEnr: true, bExam: true, bCert: true },
  form: { list: '52000', eff: 'date', date: '2027-01-01', year: '2027', why: '' }
};

const tl = (items) => `<ul class="timeline">${items.slice().sort((a, b) => a.iso < b.iso ? -1 : a.iso > b.iso ? 1 : 0).map(i => `<li><span class="tdot ${i.tone || ''}"><i></i></span><div class="tbody"><span class="tt"><b>${i.label || dmy(i.iso)}</b>${i.pill || ''}</span><small>${i.text}</small></div></li>`).join('')}</ul>`;
const outc = (lines) => `<div class="outcome">${lines.map(l => `<div class="ln"><i class="${l[0]}"></i><span>${l[1]}</span></div>`).join('')}</div>`;
const openIso = () => S.yscn === 'frozen' ? '2026-09-01' : S.cfg.opens === 'window' ? '2027-02-01' : S.cfg.date;
const ENR = 214, ELIG = 187;
const MESES = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
const emisIso = () => { const lead = Math.max(0, Number(S.cfg.lead) || 0); const d = new Date(2027, 1 - lead, 1); return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-01'; };
const mesAnio = (iso) => MESES[Number(iso.slice(5, 7)) - 1] + ' ' + iso.slice(0, 4);
const daysBetween = (a, b) => Math.round((new Date(b) - new Date(a)) / 86400000);
const ast = (n) => `<sup class="ast" aria-label="Ver nota ${n}">${'*'.repeat(n)}</sup>`;
const fnotes = (items) => `<div class="fnotes">${items.map(i => `<p><b>${'*'.repeat(i[0])}</b> ${i[1]}</p>`).join('')}</div>`;
function yearTimeline() {
  const o = openIso(), e = emisIso(), late = o >= e;
  return tl([
    { iso: o, tone: 'success', text: `Las ${ELIG} alumnas sin cuotas vencidas pueden generar la matrícula 2027`, pill: pill('success', 'Abre la anticipada', false) },
    { iso: e, label: mesAnio(e) + ' (1 al 5)', tone: late ? 'warning' : 'neutral', pill: pill(late ? 'warning' : 'neutral', 'Emisión regular', false), text: late ? 'Se genera la matrícula de todas antes de que abra la anticipada: nadie alcanza a adelantarse' : `Se genera la matrícula de las ${ENR} alumnas activas que no la pagaron antes` },
    ...(S.cfg.count === '2' ? [{ iso: '2027-07-01', label: 'julio 2027 (1 al 5)', tone: 'neutral', pill: pill('neutral', 'Segunda matrícula', false), text: 'Se genera la matrícula del segundo cuatrimestre' }] : []),
    { iso: '2027-02-01', tone: 'neutral', text: 'Abre la inscripción del año' },
    { iso: '2027-02-28', tone: 'warning', text: 'Vence la matrícula y cierra la inscripción' },
    { iso: '2027-03-01', tone: 'danger', text: 'Se anulan solas las anticipadas impagas, con nota de crédito' }
  ]);
}
function cfgNotes() {
  const c = S.cfg, o = openIso(), e = emisIso(), lead = Math.max(0, Number(c.lead) || 0), late = Math.max(1, Number(c.late) || 1);
  const gap = daysBetween(o, e), mes = MESES[Number(c.month) - 1];
  const issued = '2027-03-05', dueLate = new Date(new Date(issued).getTime() + late * 86400000).toISOString().slice(0, 10);
  return {
    open: `<b>*</b> Desde esa fecha las alumnas pueden generar y pagar la matrícula 2027 por adelantado. <span class="ex">Con apertura el ${dmy(o)} y la emisión regular en ${mesAnio(e)}, ${gap > 0 ? `tienen ${gap} días para adelantarse` : 'nadie alcanza a adelantarse'}.</span>`,
    count: c.count === '2' ? 'Una matrícula por cuatrimestre: la segunda se genera en julio.' : 'Una sola matrícula cubre los dos cuatrimestres.',
    month: `<b>**</b> Mes al que corresponde la matrícula. Solo decide cuándo se genera si el año no tiene fechas de inscripción cargadas. <span class="ex">Con ${mes} y sin fechas cargadas, se genera en ${mes} 2027.</span>`,
    lead: `<b>***</b> Cuántos meses antes de que abra la inscripción se genera la factura de matrícula de todas las alumnas activas (entre el 1 y el 5 de ese mes). <span class="ex">Con ${lead} ${lead === 1 ? 'mes' : 'meses'} y la inscripción abriendo el 01/02/2027, se genera en ${mesAnio(e)} y vence el 28/02/2027, cuando cierra la inscripción.</span>`,
    late: `<b>****</b> Si la matrícula se genera cuando la inscripción ya cerró, vence a esos días de generada. <span class="ex">Con ${late} días y generada el ${dmy(issued)}, vence el ${dmy(dueLate)}.</span>`
  };
}
function updateCfgLive() { const a = document.getElementById('tl-area'); if (a) a.innerHTML = yearTimeline(); const H = cfgNotes(); [['h-open', 'open'], ['h-c-count', 'count'], ['h-c-month', 'month'], ['h-c-lead', 'lead'], ['h-c-late', 'late']].forEach(([id, k]) => { const el = document.getElementById(id); if (el) el.innerHTML = H[k]; }); }
const money = (n) => '$' + Number(n).toLocaleString('es-AR');
const dmy = (iso) => iso ? iso.split('-').reverse().join('/') : '';
const hasPrice = () => S.yscn !== 'missing';
const crumb = (...p) => `<nav class="crumb" aria-label="Ubicación">${p.map((x, i) => i === p.length - 1 ? `<span aria-current="page" style="color:var(--ink)">${x[0]}</span>` : `<button data-go="${x[1]}">${x[0]}</button><span>›</span>`).join('')}</nav>`;
const kv = (rows) => `<dl class="kv">${rows.map(r => `<dt>${r[0]}</dt><dd>${r[1]}</dd>`).join('')}</dl>`;
const stepper = (cur, labels) => `<div class="stepper" role="list">${labels.map((l, k) => `${k ? '<span class="bar"></span>' : ''}<span class="st ${k < cur ? 'done' : k === cur ? 'active' : ''}" role="listitem" ${k === cur ? 'aria-current="step"' : ''}><i>${k < cur ? svg('check') : k + 1}</i>${l}</span>`).join('')}</div>`;
const selectHtml = (id, opts, val, extra = '') => `<div class="select-wrap"><select class="select" id="${id}" style="width:100%" ${extra}>${opts.map(o => `<option value="${o[0]}" ${String(o[0]) === String(val) ? 'selected' : ''} ${o[2] ? 'disabled' : ''}>${o[1]}</option>`).join('')}</select>${svg('chev')}</div>`;
const alertHtml = (tone, title, body, actions = '') => `<div class="alert ${tone}" role="alert"><div class="aico">${svg('warn')}</div><div class="atxt"><b>${title}</b>${body}</div>${actions ? `<div class="aact">${actions}</div>` : ''}</div>`;
const violations = (v) => v.length ? `<ul class="violations" role="alert">${v.map(x => `<li>${x.message}<span class="vcode">${x.code}</span></li>`).join('')}</ul>` : '';

function formViolations() {
  const v = [];
  if (S.form.year && S.form.eff === 'date' && S.form.date > emisIso()) v.push({ code: 'ADVANCE_PRICE_STARTS_AFTER_REGULAR_EMISSION', message: `La versión rige después de la emisión regular de la matrícula 2027 (${dmy(emisIso())}). Quien espere a la emisión pagaría distinto de quien adelantó.` });
  if (!S.form.list || Number(S.form.list) <= 0) v.push({ code: 'PRICE_AMOUNT_REQUIRED', message: 'Ingresá un precio de lista mayor a cero.' });
  return v;
}

function aniosView() {
  const miss = S.yscn === 'missing', late = S.yscn === 'late', frozen = S.yscn === 'frozen';
  const opens = dmy(openIso());
  const card = (year, n, extra, adv) => `<div class="glass yearcard"><div class="yhead"><div><b>Año lectivo ${year} — ${n} cuotas</b><small>1 matrícula por año · ${year === 2027 ? 'se genera en ' + MESES[Number(emisIso().slice(5, 7)) - 1] : 'se generó en enero'}</small></div><button class="btn outline sm" data-go="config" aria-label="Configurar cobro de ${year}">${svg('sliders')}Configurar cobro</button></div>${adv}${extra}</div>`;
  const adv27 = `<div class="yline">${svg('calcheck')}<span>Matrícula anticipada: ${frozen ? 'abrió el 01/09/2026' : 'abre el ' + opens}</span>${tip('Desde esa fecha las alumnas pueden generar y pagar la matrícula 2027 antes de la emisión regular. Se cambia en Configurar cobro.', 'right')}${frozen ? pill('neutral', 'Fecha congelada', false) : ''}</div>`;
  const a1 = miss ? alertHtml('danger', 'Falta el precio de la matrícula 2027', `Hoy las ${ENR} alumnas activas no ven la matrícula anticipada. Al cargar el precio, ${ELIG} podrán generarla desde el ${dmy(openIso())}.`, `<button class="btn outline sm" data-go="form" data-year="2027">Cargar el precio</button>`) : '';
  const a2 = late ? alertHtml('warning', 'La apertura es posterior a la emisión regular', 'La matrícula 2027 se emite el 01/01/2027 y la anticipada abre el 15/01/2027: ninguna alumna llegaría a pagarla antes.', `<button class="btn outline sm" data-go="config">Cambiar la apertura</button>`) : '';
  return `<div class="stack" style="gap:16px">${crumb(['Financiero', 'anios'], ['Años lectivos'])}
  <div class="field" style="max-width:420px"><label for="car">Carrera</label>${selectHtml('car', [['1', CAREER]], '1')}</div>
  ${a1}${a2}
  ${card(2027, 10, '', adv27)}
  ${card(2026, 10, '', `<div class="yline">${svg('check')}<span>Matrícula anticipada: no aplica a este año</span></div>`)}
  </div>`;
}

function configView() {
  const c = S.cfg, frozen = S.yscn === 'frozen', H = cfgNotes();
  const viol = [];
  if (!frozen && c.opens === 'date' && c.date > '2027-02-28') viol.push({ code: 'ADVANCE_OPENING_AFTER_WINDOW_CLOSE', message: 'La apertura no puede ser posterior al cierre de la ventana de inscripción (28/02/2027).' });
  const fld = (id, label, inner, hint = '') => `<div class="field"><label for="${id}">${label}</label>${inner}${hint ? `<small class="fn" id="h-${id}">${hint}</small>` : ''}</div>`;
  const chk = (id, label, v) => `<label class="checkrow"><input type="checkbox" class="check" id="${id}" ${v ? 'checked' : ''}><span>${label}</span></label>`;
  const months = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'].map((m, i) => [i + 1, m]);
  if (S.step === 1) {
    const B = { opens: 'date', date: '2026-11-01', count: '1', month: '1', lead: '1', late: '10', bEnr: true, bExam: true, bCert: true };
    const yn = (v) => v ? 'Sí' : 'No';
    const openTxt = (o, d) => o === 'window' ? 'Con la inscripción (01/02/2027)' : dmy(d);
    const diffs = [];
    if (!frozen && (c.opens !== B.opens || (c.opens === 'date' && c.date !== B.date))) diffs.push(['Apertura de la matrícula anticipada', openTxt(B.opens, B.date), openTxt(c.opens, c.date)]);
    if (c.count !== B.count) diffs.push(['Matrículas por año', B.count, c.count]);
    if (c.month !== B.month) diffs.push(['Mes de la matrícula', months[B.month - 1][1], months[c.month - 1][1]]);
    if (c.lead !== B.lead) diffs.push(['Meses de anticipación', B.lead, c.lead]);
    if (c.late !== B.late) diffs.push(['Días de vencimiento fuera de ventana', B.late, c.late]);
    if (c.bEnr !== B.bEnr) diffs.push(['Bloquea inscripción a materias', yn(B.bEnr), yn(c.bEnr)]);
    if (c.bExam !== B.bExam) diffs.push(['Bloquea mesas de examen', yn(B.bExam), yn(c.bExam)]);
    if (c.bCert !== B.bCert) diffs.push(['Bloquea certificados', yn(B.bCert), yn(c.bCert)]);
    const rowsH = diffs.map(d => `<span class="clabel">${d[0]}</span><span class="cv hide-sm">${d[1]}</span><span class="cv"><span class="changed">${d[2]}</span></span>`).join('');
    return `<div class="stack" style="gap:16px">${crumb(['Años lectivos', 'anios'], ['Configurar cobro 2027'])}${stepper(1, ['Cambios', 'Confirmar'])}
    <div class="glass panel"><h2>Revisá los cambios</h2>
      ${diffs.length ? `<div class="cmp"><span class="ch">Campo</span><span class="ch hide-sm">Hoy</span><span class="ch hide-sm">Nuevo</span>${rowsH}</div>
      ${diffs.some(d => d[0].startsWith('Apertura')) ? '<div class="notice neutral">Desde esa fecha las alumnas activas y sin cuotas vencidas pueden generar la matrícula 2027. No cambia lo ya emitido ni la emisión regular de enero.</div>' : ''}` : '<div class="notice neutral">No hay cambios para guardar.</div>'}
    </div>
    ${diffs.length ? `<div class="grid2"><div class="glass panel"><h2>Qué va a pasar con 2027</h2>${yearTimeline()}</div>
    <div class="glass panel"><h2>Para tener en cuenta</h2>${outc([
      ['success', `<b>${ELIG} de ${ENR}</b> alumnas activas podrán generarla; las otras ${ENR - ELIG} tienen cuotas vencidas y primero las regularizan.`],
      ['neutral', `Cada factura queda con el precio de la versión 2027 (<b>${money(FEE27)}</b>) aunque el precio cambie después.`],
      ['neutral', 'Pagarla cumple el requisito de matrícula pero no reserva banca en una comisión.'],
      ['warning', 'Si queda impaga, se anula sola el 01/03/2027. Si ya está pagada, no se devuelve.']])}</div></div>` : ''}
    <div class="row-between" style="justify-content:flex-end"><button class="btn outline" data-step="0">Volver</button><button class="btn gradient" id="cfg-save" ${diffs.length ? '' : 'disabled'}>Guardar configuración</button></div></div>`;
  }
  return `<div class="stack" style="gap:16px">${crumb(['Años lectivos', 'anios'], ['Configurar cobro 2027'])}
  <div class="topbar-lite"><span class="hint">${CAREER} · Año lectivo 2027</span></div>${stepper(0, ['Cambios', 'Confirmar'])}
  <div class="grid-aside"><div class="stack" style="gap:16px">
  <div class="glass panel"><div class="field-group"><div class="gtitle">Matrícula anticipada ${tip('Desde esta fecha la alumna puede pagar la matrícula del año siguiente por adelantado. Pagarla no garantiza banca en una comisión.', 'right')}</div>
    <div class="field"><label for="c-frozen">Abre la matrícula anticipada${ast(1)}</label>
    ${frozen ? `<input class="input" id="c-frozen" readonly value="01/09/2026" style="max-width:220px" aria-describedby="c-frozen-n"><div class="frozen" id="c-frozen-n">${svg('lock')}<span>Congelada: ya hay matrículas anticipadas emitidas para 2027.</span></div>` : `<div class="radio-row"><label><input type="radio" name="opens" value="window" ${c.opens === 'window' ? 'checked' : ''}> Con la inscripción (01/02/2027) ${tip('Es posterior a la emisión regular de enero: casi nadie alcanzaría a adelantarse. Conviene una fecha anterior.', 'right')}</label><label><input type="radio" name="opens" value="date" ${c.opens === 'date' ? 'checked' : ''}> Desde una fecha</label></div>
    ${c.opens === 'date' ? `<input class="input" type="date" id="c-date" value="${c.date}" max="2027-02-28" style="max-width:200px" aria-label="Fecha de apertura">` : ''}<small>Hasta el cierre de la ventana (28/02/2027).</small>`}</div>
    <small class="fn" id="h-open">${H.open}</small>${violations(viol)}</div></div>
  <div class="glass panel"><div class="field-group"><div class="gtitle">Cuándo se cobra</div><div class="fields">
    ${fld('c-count', 'Cantidad de matrículas por año', selectHtml('c-count', [['1', '1 por año (cubre los dos cuatrimestres)'], ['2', '2 por año (una por cuatrimestre)']], c.count), H.count)}
    ${fld('c-month', 'Mes de la matrícula' + ast(2), selectHtml('c-month', months, c.month), H.month)}
    ${fld('c-lead', 'Meses de anticipación a la inscripción' + ast(3), `<input class="input" id="c-lead" type="number" min="0" max="6" value="${c.lead}">`, H.lead)}
    ${fld('c-late', 'Días de vencimiento si se genera fuera de ventana' + ast(4), `<input class="input" id="c-late" type="number" min="1" max="60" value="${c.late}">`, H.late)}
  </div></div></div>
  <div class="glass panel"><div class="field-group"><div class="gtitle">Si la matrícula está impaga, la alumna no puede</div>
    ${chk('b1', 'Inscribirse a materias', c.bEnr)}${chk('b2', 'Inscribirse a mesas de examen', c.bExam)}${chk('b3', 'Pedir certificados', c.bCert)}</div></div>
  </div><div class="stack sticky" style="gap:16px"><div class="glass panel" aria-live="polite"><h2>Así queda el año 2027</h2><div id="tl-area">${yearTimeline()}</div></div></div></div>
  <div class="row-between" style="justify-content:flex-end"><button class="btn outline" data-go="anios">Cancelar</button><button class="btn gradient" data-step="1" ${viol.length ? 'disabled' : ''}>Revisar cambios</button></div></div>`;
}

function preciosView() {
  const miss = S.yscn === 'missing', ok = S.yscn !== 'missing';
  const advLine = miss ? `<span class="subline" style="color:var(--danger)">Anticipada 2027<sup class="ast">*</sup> · sin precio: las alumnas no la ven</span>` : `<span class="subline">Anticipada 2027<sup class="ast">*</sup> · ${money(FEE27)} desde 01/01/2027</span>`;
  const advPill = miss ? pill('danger', 'Sin precio 2027') : pill('accent', 'Programado');
  const rows = [
    ['g', 'Tecnicatura en Enfermería', 'Carrera · 214 alumnos activos'],
    ['r', 'Matrícula', money(FEE26), money(FEE26), '01/02/2026', pill('success', 'Vigente'), advLine, advPill, true],
    ['r', 'Cuota mensual', money(80000), money(80000), '01/03/2026', pill('success', 'Vigente'), '', '', false],
    ['g', 'Tecnicatura en Seguridad e Higiene', 'Carrera · 96 alumnos activos'],
    ['r', 'Matrícula', money(42000), money(42000), '01/02/2026', pill('success', 'Vigente'), '', '', false],
    ['r', 'Cuota mensual', money(70000), money(70000), '01/03/2026', pill('success', 'Vigente'), '', '', false]
  ];
  const body = rows.map(r => r[0] === 'g' ? `<tr class="group-row"><td colspan="6" class="c-pl">${r[1]} <span class="muted" style="font-weight:500">· ${r[2]}</span></td></tr>`
    : `<tr class="row"><td class="c-pl"><div class="concept"><b>${r[1]}</b>${r[6]}</div></td><td class="num amt">${r[2]}</td><td class="num amt">${r[3]}</td><td>${r[4]}</td><td><div style="display:flex;gap:6px;flex-wrap:wrap">${r[5]}${r[7] || ''}</div></td><td class="c-pr"><div class="actions">${r[8] ? `<button class="btn outline xs" data-go="form" data-year="${miss ? '2027' : ''}">${miss ? 'Cargar el precio 2027' : (S.role === 'director' ? 'Publicar cambio' : 'Proponer cambio')}</button>` : ''}</div></td></tr>`).join('');
  let gname = ''; const cards = rows.map(r => { if (r[0] === 'g') { gname = r[1]; return ''; } return `<div class="mcard"><div class="top"><div class="concept"><small>${gname}</small><b>${r[1]}</b>${r[6]}</div><span class="amt">${r[3]}</span></div><div class="bot"><span>Desde ${r[4]}</span><span style="display:flex;gap:6px;flex-wrap:wrap">${r[5]}${r[7] || ''}</span></div>${r[8] ? `<div><button class="btn outline sm" data-go="form" data-year="${miss ? '2027' : ''}">${miss ? 'Cargar el precio 2027' : (S.role === 'director' ? 'Publicar cambio' : 'Proponer cambio')}</button></div>` : ''}</div>`; }).join('');
  return `<div class="stack" style="gap:16px">
  <div class="stats"><div class="glass stat"><span class="slabel">Propuestas pendientes</span><span class="sval">0</span></div><div class="glass stat"><span class="slabel">Aumentos programados</span><span class="sval ${ok ? 'warning' : ''}">${ok ? 1 : 0}</span></div><button class="glass stat" aria-pressed="false"><span class="slabel">Conceptos sin precio</span><span class="sval ${miss ? 'danger' : ''}">${miss ? 1 : 0}</span>${miss ? '<small>Incluye la matrícula 2027: las alumnas no la ven</small>' : ''}</button></div>
  <div class="glass tablecard wide"><div class="tscroll"><table><thead><tr><th class="c-pl">Oferta y concepto</th><th class="num">Precio de lista</th><th class="num">Precio final</th><th>Vigente desde</th><th>Estado</th><th class="c-pr"></th></tr></thead><tbody>${body}</tbody></table></div><div class="cards">${cards}</div></div>
  ${fnotes([[1, `Anticipada: el precio que pagan las alumnas que generan la matrícula 2027 antes de la emisión regular. <span class="ex">${miss ? 'Sin precio cargado, las ' + ENR + ' alumnas activas no la ven.' : 'Con ' + money(FEE27) + ', las ' + ELIG + ' alumnas habilitadas pagan eso aunque la versión rija desde enero.'}</span>`]])}</div>`;
}

function formNotes() {
  const f = S.form, p = Number(f.list || 0), start = f.eff === 'today' ? '2026-11-07' : f.date, e = emisIso();
  return fnotes([
    [1, `Opcional. Marca esta versión como el precio de la matrícula de ese año; sin año es una versión común. <span class="ex">Con 2027, quien genere la matrícula anticipada paga ${money(p)} aunque la versión rija recién desde el ${dmy(start)}; lo ya generado no cambia.</span>`],
    [2, `Fecha desde la que se usa como precio general. <span class="ex">La emisión regular es en ${mesAnio(e)}: si rige hasta el ${dmy(e)}, quien espera paga ${money(p)} igual que quien adelantó; si rige después, pagarían distinto y no se puede guardar.</span>`]
  ]);
}
function updateFormLive() { const a = document.getElementById('impact-area'), b = document.getElementById('fn-area'); if (a) a.innerHTML = formImpact(); if (b) b.innerHTML = formNotes(); }
function formImpact() {
  const f = S.form, p = Number(f.list || 0), dir = S.role === 'director', start = f.eff === 'today' ? '2026-11-07' : f.date;
  const delta = p - FEE26, pct = FEE26 ? (delta / FEE26 * 100).toFixed(1).replace('.', ',') : '0';
  const head = `<h2>Qué va a pasar</h2>`;
  if (!f.year) return head + outc([['neutral', `Es una versión común: rige desde el <b>${dmy(start)}</b> para toda matrícula que se emita desde ahí (${delta >= 0 ? '+' : '−'}${money(Math.abs(delta))} respecto de hoy).`], ['neutral', 'No cambia la matrícula anticipada ni lo ya emitido.']]);
  const late = start > emisIso();
  const items = [
    { iso: start < openIso() ? openIso() : start, tone: dir ? 'success' : 'warning', text: dir ? 'La versión rige: queda lista para la matrícula anticipada' : 'La propone el administrativo; hasta que la apruebes las alumnas no ven la matrícula', pill: pill(dir ? 'success' : 'warning', dir ? 'Publicada' : 'Propuesta', false) },
    { iso: openIso(), tone: 'success', text: `Desde la apertura, quien la genera paga <b>${money(p)}</b>, congelado en su factura${start > openIso() ? ' aunque la versión todavía no rija' : ''}` },
    { iso: emisIso(), label: mesAnio(emisIso()), tone: late ? 'danger' : 'neutral', text: late ? 'La versión rige después de la emisión regular: quien espere pagaría otro precio que quien adelantó' : `Emisión regular: quien espera paga lo mismo, <b>${money(p)}</b>` }
  ];
  const un = S.yscn === 'missing';
  return head + tl(items) + outc([
    un ? ['success', `Se destraba: hoy ${ENR} alumnas no ven la matrícula 2027; ${ELIG} podrían generarla desde la apertura.`] : ['neutral', 'Reemplaza a la versión 2027 anterior. Las facturas ya generadas conservan su precio.'],
    ['neutral', `${delta >= 0 ? '+' : '−'}${money(Math.abs(delta))} (${delta >= 0 ? '+' : '−'}${pct.replace('-', '')} %) respecto de la matrícula 2026 (${money(FEE26)}).`],
    ['neutral', 'Si más adelante cargás otra versión 2027, lo ya generado o pagado no cambia.']]);
}
function formView() {
  const f = S.form, dir = S.role === 'director', v = formViolations();
  const today = '07/11/2026';
  return `<div class="stack" style="gap:16px">${crumb(['Precios', 'precios'], ['Nueva versión'])}
  ${dir ? '' : '<div class="notice neutral">El director decide la propuesta. Si no la aprueba antes de la fecha de inicio, vence y hay que volver a cargarla.</div>'}
  <div class="glass panel"><h2>Precio de la matrícula</h2><div class="fields">
    <div class="field"><label for="f-list">Precio de lista</label><div class="affix"><span>$</span><input class="input" id="f-list" inputmode="numeric" value="${esc(f.list)}"></div><small>Hoy: ${money(FEE26)} sin descuento (desde 01/02/2026)</small></div>
    <div class="field"><label for="f-final">Precio final</label><div class="affix"><span>$</span><input class="input" id="f-final" readonly tabindex="-1" value="${Number(f.list || 0).toLocaleString('es-AR')}" style="font-weight:700"></div><small>Se calcula solo: lista menos descuento.</small></div>
    <div class="field"><label>Desde cuándo rige${ast(2)}</label><div class="radio-row"><label><input type="radio" name="eff" value="today" ${f.eff === 'today' ? 'checked' : ''}> Desde hoy (${today})</label><label><input type="radio" name="eff" value="date" ${f.eff === 'date' ? 'checked' : ''}> Desde una fecha</label></div>
      ${f.eff === 'date' ? `<input class="input" type="date" id="f-date" min="2026-11-07" value="${f.date}" style="max-width:200px" aria-label="Fecha de inicio">` : ''}<small>Lo ya emitido conserva su precio.</small></div>
    <div class="field"><label for="f-year">Año lectivo al que aplica${ast(1)}</label>
      ${selectHtml('f-year', [['', 'Ninguno'], ['2027', '2027'], ['2028', '2028 — todavía sin año lectivo cargado', true]], f.year)}
      <small>${f.year ? `Es el precio de la matrícula ${f.year}.` : 'Es una versión común del precio.'}</small></div>
    <div class="field full"><label for="f-why">Motivo del cambio</label><textarea class="textarea" id="f-why" placeholder="Ej.: precio de la matrícula 2027.">${esc(f.why)}</textarea></div>
  </div></div>
  <div class="glass panel" id="impact-area" aria-live="polite">${formImpact()}</div>
  <div class="glass panel"><div id="fn-area">${formNotes()}</div></div>
  <div id="viol-area">${violations(v)}</div>
  <div class="row-between" style="justify-content:flex-end"><button class="btn outline" data-go="precios">Cancelar</button><button class="btn gradient" id="f-send" ${v.length ? 'aria-disabled="true"' : ''}>${dir ? 'Publicar cambio' : 'Enviar propuesta'}</button></div></div>`;
}

function reasonOf() {
  const sc = S.sscn;
  if (sc === 'debt') return 'Tiene cuotas vencidas: se regularizan primero';
  if (sc === 'nofee') return 'Falta cargar el precio de la matrícula 2027';
  if (sc === 'early') return 'Todavía no abrió la matrícula anticipada 2027';
  return '';
}
function staffRows() {
  const debt = S.sscn === 'debt';
  const out = [['Cuota septiembre 2026', '10/09/2026', 80000, 'paid', '08/09/2026'], ['Cuota octubre 2026', '10/10/2026', 80000, debt ? 'overdue' : 'paid', debt ? '' : '09/10/2026'], ['Cuota noviembre 2026', '10/11/2026', 80000, 'pending', '']];
  if (S.sscn === 'issued') out.push(['Matrícula 2027 · anticipada*', DUE, FEE27, 'pending', '', true]);
  if (S.sscn === 'paid') out.push(['Matrícula 2027 · anticipada*', DUE, FEE27, 'paid', '18/09/2026', true]);
  return out;
}
const spill = (st) => ({ paid: pill('success', 'Pagada'), pending: pill('warning', 'Pendiente'), overdue: pill('danger', 'Vencida') }[st]);
function staffView() {
  if (S.sscn !== 'issued') S.annulPending = false;
  const dir = S.role === 'director', sc = S.sscn, has = sc === 'issued' || sc === 'paid';
  const reason = reasonOf();
  const gen = has ? '' : `<button class="btn outline block-sm" id="gen" ${reason ? 'disabled' : ''}>${svg('plus')}Generar matrícula 2027</button>${tip('Genera la factura de la matrícula 2027 a nombre de la alumna, con el precio de la versión 2027 (' + money(FEE27) + '). No reserva banca en una comisión.', 'left')}`;
  const status = has ? (sc === 'paid' ? pill('success', 'Matrícula 2027 cubierta') : pill('warning', 'Matrícula 2027 pendiente')) : '';
  const rows = staffRows();
  const actions = (r) => {
    if (!r[5]) return '';
    const paid = r[3] === 'paid';
    const main = paid ? `<button class="btn outline sm" data-msg="Abre el flujo de reembolsos existente (D-159). El director lo aprueba.">${svg('refresh')}Pedir reembolso</button>${tip('Una matrícula pagada no se anula: si hay que devolver el dinero, se pide un reembolso y lo aprueba el director.', 'left')}`
      : S.annulPending ? pill('warning', 'Anulación pendiente de autorización')
      : `<button class="btn outline sm danger-text" id="anul">${svg('x')}${dir ? 'Anular factura' : 'Pedir anulación'}</button>${tip('Deja la factura sin efecto y sin deuda. Solo si no tiene pagos. La autoriza el director.', 'left')}`;
    return `<div class="invact">${main}<button class="btn ghost sm" data-msg="Abre el detalle de factura existente.">${svg('file')}Ver factura</button>${r[3] === 'pending' ? `<span class="hint">Para cobrarla usá "Cobrar en efectivo" ${tip('El cobro se aplica primero a la deuda más vencida (D-089, D-128).', 'left')}</span>` : ''}</div>`;
  };
  const det = (r) => r[3] === 'paid' ? kv([['Pagada el', '18/09/2026'], ['Medio', 'Efectivo · caja'], ['Importe', money(FEE27)], ['Factura', INV], ['Generada por', USER[S.role] + ', a pedido de la alumna']]) : kv([['Emitida el', '07/11/2026'], ['Importe', money(FEE27) + ' · precio de la matrícula 2027'], ['Factura', INV], ['Generada por', USER[S.role] + ', a pedido de la alumna'], ['Vence', DUE + ' · si sigue impaga se anula sola']]);
  const body = rows.map(r => `<tr class="row"><td class="c-pl"><div class="concept"><b>${r[0]}</b></div></td><td>${r[1]}</td><td class="num amt">${money(r[2])}</td><td class="muted">${r[4] || '—'}</td><td>${spill(r[3])}</td><td class="c-pr"><div class="actions">${r[5] ? `<button class="chev" data-act="open" aria-expanded="${S.open}" aria-label="Ver detalle">${svg('chev')}</button>` : ''}</div></td></tr>${r[5] && S.open ? `<tr class="detail"><td colspan="6">${det(r)}${actions(r)}</td></tr>` : ''}`).join('');
  const cards = rows.map(r => `<div class="mcard"><div class="top"><b>${r[0]}</b><span class="amt">${money(r[2])}</span></div><div class="bot"><span>Vence ${r[1]}</span>${spill(r[3])}</div>${r[5] ? `<div>${det(r)}${actions(r)}</div>` : ''}</div>`).join('');
  return `<div class="stack" style="gap:16px">${crumb(['Facturación', 'staff'], ['Estado de cuenta'])}
  <section class="glass panel"><div class="row-between"><div class="person"><b>Valentina Suárez</b><small>DNI 41.256.390</small></div><button class="btn gradient block-sm" data-act="cash">${svg('wallet')}Cobrar en efectivo</button></div></section>
  <section class="glass enrollcard"><div><div class="person"><b>${CAREER}</b><small>Inscripción activa</small></div>${reason ? `<div class="why">${svg('info')}<span>${reason}</span></div>` : ''}</div><div style="display:flex;gap:10px;align-items:center;flex-wrap:wrap;width:auto" class="enr-act">${status}${gen}</div></section>
  <div class="glass tablecard wide"><div class="row-between" style="padding:16px 20px 8px"><div class="section-title">Estado de cuenta</div></div><div class="tscroll"><table><thead><tr><th class="c-pl">Concepto</th><th>Vencimiento</th><th class="num">Importe</th><th>Pagada el</th><th>Estado</th><th class="c-pr"></th></tr></thead><tbody>${body}</tbody></table></div><div class="cards">${cards}</div></div>
  ${has ? fnotes([[1, 'Anticipada: la matrícula del año siguiente pagada antes de la emisión regular. Pagarla no reserva banca en una comisión; si queda impaga, se anula sola el 01/03/2027.']]) : ''}
  </div>`;
}

function dialog(html) { closeOverlays(); const bg = document.createElement('div'); bg.className = 'dlg-bg'; bg.innerHTML = `<div class="dlg" role="dialog" aria-modal="true">${html}</div>`; bg.addEventListener('click', e => { if (e.target === bg) bg.remove(); }); document.body.appendChild(bg); const b = bg.querySelector('input,textarea,button'); if (b) b.focus(); return bg; }
function genDialog() {
  dialog(`<h3>Generar la matrícula 2027</h3>${kv([['Alumna', 'Valentina Suárez'], ['Carrera', CAREER], ['Importe', money(FEE27) + ' · precio 2027 congelado'], ['Vence', DUE]])}
  <div class="field-group"><div class="gtitle">Qué cambia ${tip('Pagarla no reserva banca en una comisión. Si queda impaga se anula sola el 01/03/2027; si se paga, no se devuelve.', 'right')}</div>${outc([
    ['success', `En su cuenta aparece una deuda de <b>${money(FEE27)}</b> a vencer el ${DUE}; no afecta sus cuotas 2026.`],
    ['danger', 'No se puede deshacer desde acá: anularla requiere la autorización del director.']])}</div>
  <div class="dfoot"><button class="btn outline" data-close>Cancelar</button><button class="btn gradient" id="gen-ok">Generar matrícula</button></div>`);
}
function cancelDialog() {
  const dir = S.role === 'director';
  dialog(`<h3>${dir ? 'Anular la matrícula 2027' : 'Pedir la anulación de la matrícula 2027'}</h3>
  <div class="reasonlist" role="radiogroup" aria-label="Motivo"><label><input type="radio" name="reason" value="err" checked><span>Se generó por error<small>Factura creada sin que la alumna lo pidiera.</small></span></label><label><input type="radio" name="reason" value="other"><span>Otro motivo<small>Explicalo abajo.</small></span></label></div>
  <div class="field"><label for="why">Justificación</label><textarea class="textarea" id="why" placeholder="Obligatoria"></textarea></div>
  <div class="field-group"><div class="gtitle">${dir ? 'Qué cambia' : 'Qué pasa si lo enviás'}</div>${outc(dir ? [
    ['success', `La factura de <b>${money(FEE27)}</b> se anula con nota de crédito y la alumna queda sin deuda por la matrícula 2027.`],
    ['neutral', 'Enero no la vuelve a emitir sola; si se inscribe a algo, se emite a demanda.'],
    ['danger', 'No se puede deshacer: para tenerla de nuevo hay que generarla otra vez.'] ] : [
    ['neutral', 'La factura queda como está hasta que el director decida; la alumna puede seguir pagándola.'],
    ['success', `Si la aprueba, se anula con nota de crédito por <b>${money(FEE27)}</b> y la alumna queda sin deuda.`],
    ['warning', 'Si ya hay un pago en revisión, el pedido espera a que se resuelva.']])}</div>
  <div class="dfoot"><button class="btn outline" data-close>Volver</button><button class="btn destructive" id="anul-ok">${dir ? 'Anular factura' : 'Enviar a autorización'}</button></div>`);
}
function cashDialog() {
  const sc = S.sscn, rows = sc === 'issued' ? [['Cuota noviembre 2026', 80000], ['Matrícula 2027 · anticipada', FEE27]] : sc === 'debt' ? [['Cuota octubre 2026 · vencida', 80000], ['Cuota noviembre 2026', 80000]] : [['Cuota noviembre 2026', 80000]];
  const tot = rows.reduce((a, r) => a + r[1], 0);
  dialog(`<h3>Cobrar en efectivo</h3><div class="field"><label>Importe</label><div class="affix"><span>$</span><input class="input" readonly value="${tot.toLocaleString('es-AR')}"></div></div><div class="sumlist">${rows.map(r => `<div class="sumrow"><span>${r[0]}</span><span class="amt">${money(r[1])}</span></div>`).join('')}</div><div class="notice neutral">Se aplica primero a lo más vencido. Es el mismo cobro en caja de siempre.</div><div class="dfoot"><button class="btn outline" data-close>Cancelar</button><button class="btn gradient" id="cash-ok">Registrar cobro</button></div>`);
}

function render() {
  const sc = S.screen, dir = S.role === 'director';
  const nav = (sc === 'anios' || sc === 'config' || dir) ? NAVD : NAVAD;
  const active = sc === 'anios' || sc === 'config' ? 'financiero' : 'facturacion';
  const roleScreen = ['precios', 'form', 'staff'].includes(sc);
  if (!roleScreen && S.role !== 'director') S.role = 'director';
  const titles = { anios: ['Años lectivos', ''], config: ['Configurar cobro — Año lectivo 2027', ''], precios: ['Precios', 'Precio de lista, descuento y precio final de cada carrera y curso.'], form: [dir ? 'Publicar cambio de precio' : 'Proponer cambio de precio', 'Matrícula · ' + CAREER], staff: ['Facturación', ''] }[sc];
  const main = { anios: aniosView, config: configView, precios: preciosView, form: formView, staff: staffView }[sc]();
  const bar = `<div class="mockbar"><b>Mockup</b>${SCREENS.map(([id, l]) => `<button class="chip" data-screen="${id}" aria-pressed="${sc === id}">${l}</button>`).join('')}</div>`;
  const ys = ['anios', 'config', 'precios', 'form'].includes(sc) ? `<div class="mockbar"><b>Año 2027</b>${Object.entries(YSCN).map(([k, l]) => `<button class="chip" data-yscn="${k}" aria-pressed="${S.yscn === k}">${l}</button>`).join('')}</div>` : '';
  const ss = sc === 'staff' ? `<div class="mockbar"><b>Estado</b>${Object.entries(SSCN).map(([k, l]) => `<button class="chip" data-sscn="${k}" aria-pressed="${S.sscn === k}">${l}</button>`).join('')}</div>` : '';
  const rs = roleScreen ? `<div class="mockbar"><b>Rol</b>${['administrativo', 'director'].map(r => `<button class="chip" data-role="${r}" aria-pressed="${S.role === r}">${r === 'administrativo' ? 'Administrativo' : 'Director'}</button>`).join('')}</div>` : '';
  document.getElementById('app').innerHTML = `<div class="shell"><aside class="sidebar glass">${sidebarHtml(nav, active)}</aside><main class="main">${bar}${ys}${ss}${rs}${topbarHtml(titles[0], titles[1])}${main}</main></div>`;
}
const isStaff = () => true;
function go(s, year) { if (s === 'config') S.step = 0; if (s === 'form' && year !== undefined) S.form.year = year; S.screen = s; render(); window.scrollTo({ top: 0 }); }

document.addEventListener('click', e => {
  const t = e.target; let el;
  if (t.closest('.dlg-bg') && !t.closest('[data-close],#gen-ok,#anul-ok,#cash-ok')) return;
  if ((el = t.closest('[data-close]'))) { closeOverlays(); return; }
  if (t.closest('#gen-ok')) { closeOverlays(); S.sscn = 'issued'; S.open = true; render(); toast('Matrícula 2027 generada. Vence el ' + DUE + '.'); return; }
  if (t.closest('#anul-ok')) { const why = document.getElementById('why'); if (!why.value.trim()) { why.style.borderColor = 'var(--danger)'; why.placeholder = 'La justificación es obligatoria'; why.focus(); return; } const needs = S.role !== 'director'; closeOverlays(); if (!needs) S.sscn = 'offer'; else S.annulPending = true; render(); toast(needs ? 'Pedido enviado al director. La factura sigue vigente hasta que lo decida.' : 'Factura anulada.'); return; }
  if (t.closest('#cash-ok')) { closeOverlays(); if (S.sscn === 'issued') S.sscn = 'paid'; render(); toast('Cobro registrado.'); return; }
  if ((el = t.closest('[data-screen]'))) { go(el.dataset.screen); return; }
  if ((el = t.closest('[data-yscn]'))) { S.yscn = el.dataset.yscn; if (S.yscn === 'late') { S.cfg.opens = 'date'; S.cfg.date = '2027-01-15'; } else if (S.cfg.date === '2027-01-15') { S.cfg.date = '2026-11-01'; } render(); return; }
  if ((el = t.closest('[data-sscn]'))) { S.sscn = el.dataset.sscn; render(); return; }
  if ((el = t.closest('[data-role]'))) { S.role = el.dataset.role; render(); return; }
  if ((el = t.closest('[data-go]'))) { go(el.dataset.go, el.dataset.year); return; }
  if ((el = t.closest('[data-step]'))) { S.step = Number(el.dataset.step); render(); window.scrollTo({ top: 0 }); return; }
  if (t.closest('[data-act="open"]')) { S.open = !S.open; render(); return; }
  if ((el = t.closest('[data-msg]'))) { toast(el.dataset.msg); return; }
  if (t.closest('#gen')) { genDialog(); return; }
  if (t.closest('#anul')) { cancelDialog(); return; }
  if (t.closest('[data-act="cash"]')) { cashDialog(); return; }
  if (t.closest('#cfg-save')) { S.screen = 'anios'; S.step = 0; render(); toast('Configuración del año lectivo guardada.'); return; }
  if (t.closest('#f-send')) { if (formViolations().length) { document.getElementById('viol-area').scrollIntoView({ block: 'center' }); return; } const dir = S.role === 'director'; S.screen = 'precios'; if (S.form.year === '2027') S.yscn = 'ok'; render(); toast(dir ? 'Precio publicado. Se usa en la matrícula 2027 anticipada.' : 'Propuesta enviada. La decide el director.'); return; }
  if (t.closest('#theme')) { toggleTheme(); return render(); }
  if (t.closest('#burger')) { openDrawer(sidebarHtml(S.role === 'director' || ['anios', 'config'].includes(S.screen) ? NAVD : NAVAD, 'facturacion', {}, true)); return; }
  if ((el = t.closest('[data-nav]')) && !el.closest('.drawer')) return toast('Fuera del alcance de este mockup.');
});
document.addEventListener('input', e => {
  const t = e.target;
  if (t.id === 'c-lead' || t.id === 'c-late') { S.cfg[t.id === 'c-lead' ? 'lead' : 'late'] = t.value; updateCfgLive(); }
  if (t.id === 'f-list') { S.form.list = t.value.replace(/\D/g, ''); document.getElementById('f-final').value = Number(S.form.list || 0).toLocaleString('es-AR'); document.getElementById('viol-area').innerHTML = violations(formViolations()); updateFormLive(); }
  if (t.id === 'f-why') S.form.why = t.value;
  if (t.id === 'f-date') { S.form.date = t.value; document.getElementById('viol-area').innerHTML = violations(formViolations()); updateFormLive(); }
});
document.addEventListener('change', e => {
  const t = e.target;
  if (t.name === 'eff') { S.form.eff = t.value; render(); }
  if (t.id === 'f-year') { S.form.year = t.value; render(); }
  if (t.name === 'opens') { S.cfg.opens = t.value; render(); }
  if (t.id === 'c-date') { S.cfg.date = t.value; render(); }
  const m = { 'c-count': 'count', 'c-month': 'month', 'c-lead': 'lead', 'c-late': 'late' }[t.id]; if (m) { S.cfg[m] = t.value; updateCfgLive(); }
  const b = { b1: 'bEnr', b2: 'bExam', b3: 'bCert' }[t.id]; if (b) S.cfg[b] = t.checked;
});
render();
</script>

```
