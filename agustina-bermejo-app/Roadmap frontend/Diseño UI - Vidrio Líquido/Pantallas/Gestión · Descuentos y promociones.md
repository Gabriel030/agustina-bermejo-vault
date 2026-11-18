---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Facturación · Configuración (Becas y pago anual, Promociones de cohorte) y Legajo del alumno › Financiero (Descuentos)
rol: Administrativo, Director
archivo original: GestionDescuentosYPromociones.html
artifact: https://claude.ai/artifact/YYtwfcnMivFVZ9HedBMAvj
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Gestión · Descuentos y promociones

Resuelve la parte de staff de descuentos y promociones del motor de facturación v2 (V2-07, pantallas en V2-16): (A) definiciones de descuento, (B) otorgar, ver y revocar un descuento desde el legajo del alumno, (C) promociones de cohorte y reporte de beneficios perdidos. Lo que ve el alumno (D) está en [[Alumno · Mis descuentos]]. Extiende [[Gestión · Configuración y descuentos]] (sin la pestaña Becas, ver preguntas abiertas).

Decisiones del registro que sustentan el diseño: D-073, D-282, D-283, D-284, D-286, D-295, D-304, D-326, D-384, D-386, D-389, D-401, D-402, D-405.

## Decisiones de Gabriel registradas (27-oct)

1. **El Administrativo propone descuentos y promociones**: ve el CTA "Proponer promoción" y el cierre como propuesta; queda pendiente de autorización igual que los descuentos; el Director crea y cierra directo (201). Con esto el backend deja de ser DIRECTOR-only para promociones, porque el contrato nuevo ya devuelve 202.
2. **Un solo contrato para promociones de cohorte**: `/discount-definitions` con tipo COHORT_PROMOTION (admite cupo, cohorte, ventana de inscripción, prioridad y vigencia). El contrato legacy (`/courses|programs/{id}/promotions`, `/promotions/{id}/close`, `GET /promotions`) queda **deprecado** y la pantalla no lo usa. Delegado por Gabriel ("el mejor y más flexible"), decidido por el orquestador.

## Qué muestra

- **Configuración › 3 pestañas segmented**: Políticas (sin cambios, ya diseñada) · Becas y pago anual · Promociones de cohorte. Un aviso de pedidos pendientes, a nivel de página, arriba de las pestañas.
- **A. Becas y pago anual** (`GET /discount-definitions`, tipos SCHOLARSHIP y ANNUAL_UPFRONT): tabla de 5 columnas con filtro estilo Excel en Estado (el filtro no se dibuja si la columna tiene una sola opción); clic en el nombre abre el detalle. **Nuevo descuento** en página propia: tipo (Beca o Pago anual), "Aplica a" fijo, cálculo oculto en beca, prioridad, tope y vigencia; panel de Validación en vivo (consume `/validation`) y ejemplo calculado. **Cerrar** = Dialog con motivo.
- **C. Promociones de cohorte** (`GET /discount-definitions?type=COHORT_PROMOTION`): tabla (Promoción y alcance, Aplica a, Cálculo, Inscripción, Cupo, Estado) con filtros Excel en Aplica a y Estado; estado derivado de ventana de inscripción, cupo, vigencia y cierre: Próxima, Abierta, Cupo completo, Inscripción cerrada, Finalizada, Cerrada. **Nueva promoción** usa el mismo formulario de alta que los descuentos, con tipo fijo y los campos de cohorte: cargo (cuota mensual, matrícula o materia recursada), cálculo, cuotas, alcance carrera o curso, cohorte, cupo, ventana de inscripción obligatoria, vigencia, prioridad y tope. El detalle y el Dialog de cierre son los mismos de los descuentos, con copy por rol. Debajo, bloque **Beneficios perdidos** (alumno, promoción, cargo, usadas, restantes, corte) con filtro en columna, 5 filas y "Ver todos"; no se dibuja si no hay promociones.
- **Pedidos del Administrativo**: tras proponer, aparece una fila "Pendiente del director" en la tabla correspondiente (para el Director la misma fila dice "Esperando tu decisión"); el aviso de página es informativo para el Administrativo y enlaza a Aprobaciones para el Director.
- **B. Legajo › Financiero › Descuentos**: selector de inscripción (carrera o curso), bloque Matrícula (solo carrera) y tabla de descuentos con avance "N de M", meses perdidos y fila expandible. **Otorgar descuento** en página propia: Beca o descuento individual, valor % o monto, factura, mes mínimo igual a la próxima cuota, año lectivo 2026 deshabilitado si la matrícula ya se emitió, Beca deshabilitada con pago anual confirmado (con el motivo visible), panel "Qué pasa" de 2 a 3 líneas calculadas y violaciones cruzadas (superposición de becas). **Revocar** = Dialog con motivo.
- **Rol**: Administrativo ve y propone con copy "Proponer descuento / Proponer promoción / Enviar al director / Proponer cierre / Proponer revocar"; el Director crea, cierra y revoca directo. Toast distinto para 201 y 202.
- **Switches de mockup**: rol; datos (con datos, cargando, vacío, error); en legajo, "Matrícula 2026 emitida" y "Pago anual confirmado"; en el alta, "Cargar con errores".
- **Responsive**: sidebar de 232px, hamburguesa con drawer bajo 900px; las tablas pasan a card por fila bajo 640px, con segmented por estado como sustituto del filtro de columna; Beneficios perdidos mantiene tabla con scroll horizontal. Sin scroll horizontal de página a 390px (verificado).

## Seguridad real por rol (leída de los controllers)

| Acción | Endpoint | Roles |
|---|---|---|
| Listar definiciones y promociones | GET /discount-definitions (filtros type, status) | Administrativo, Director |
| Crear / validar / cerrar definición o promoción | POST /discount-definitions, /validation, /{id}/closure | Administrativo (202, pedido pendiente) y Director (201 directo) |
| Otorgar descuento a una inscripción | POST /program-enrollments/{id}/student-discounts, /course-enrollments/{id}/student-discounts | Administrativo (202) y Director (201) |
| Listar descuentos de una inscripción | GET (mismas rutas) | Administrativo, Director |
| Revocar | POST /student-discounts/{id}/revocation | Administrativo (202, vence a fin de mes) y Director (201) |
| Beneficios perdidos | GET /reports/billing/promotions/lost-benefits | Administrativo, Director |
| Mis descuentos | GET /me/student-discounts | Solo Alumno |
| **Deprecados (no se usan)** | POST /courses/{id}/promotions, /programs/{id}/promotions, /promotions/{id}/close (solo Director) y GET /promotions (solo activas) | Director / Administrativo, Director |

## Componentes a usar

- Existentes: `PageContainer`, `Sidebar`/`MobileMenu`, `TopHeader`, `GlassCard`, `Tabs` (`segmented`), `Table` dentro de `GlassCard`, `StatusPill`, `Button` (`gradient` un solo CTA por vista, `outline`, `default` para confirmar la propuesta del Administrativo, `destructive`), `Input`, `Select`, `Textarea`, `Dialog`, `Skeleton`, `EmptyState`, `toast`, `Tooltip`, `ProgressBar` (solo alumno), `MonthPicker` (en el mockup se dibuja como select de meses; en la implementación usar `MonthPicker` con mínimo igual a la próxima cuota).
- Reusos con movimiento: `ModalMotivo` (hoy en `components/director/`) pasa a `src/components/` porque lo usan Administrativo y Director; los Dialog de cierre y revocación lo reutilizan con copy por rol. `InfoTip` (hoy bajo `components/charts/`) también sube si lo usan estas pantallas (Popover por clic, accesible por toque).
- Filtros de columna: patrón `AnioColumnFilter`/`EstadoColumnFilter`; las opciones salen de los valores presentes en la tabla y el filtro no se dibuja con una sola opción.
- **Componente nuevo a crear (feature billing)**: `ViolationList` ya previsto en V2-16. El mapeo estado a tono (`DiscountStatusPill`, `PromotionStatusPill`) es una constante sobre `StatusPill`.
- Refactor pendiente: `FinancieroTab` hoy apila un bloque de matrícula por inscripción sin selector; para convivir con Descuentos necesita un selector de inscripción compartido.
- Bug vecino: `FinancieroTab.jsx` usa `StatusPill tone="info"`, tono que no existe.
- `components.md` está desactualizado: no lista `MonthPicker`, `DocumentField` ni `StablePageHeight`; actualizarlo en el PR de implementación.

## Endpoints que consume

Ver tabla de seguridad. Gaps marcados en el propio Artifact:

- **Endpoint a crear**: listado de descuentos por alumno (hoy inscripción por inscripción) y listado global por estado.
- **Endpoint a crear**: vista previa del impacto de un otorgamiento y validación previa del otorgamiento (solo existe `/validation` para definiciones; por eso "Otorgar descuento" valida al enviar).
- **Endpoint a crear**: "mis pedidos pendientes" del Administrativo. Un 202 no crea la definición ni aparece en `GET /discount-definitions`. El mockup dibuja la fila pendiente suponiendo ese endpoint.
- Resuelto con la decisión 2: el listado de promociones cerradas sale de `GET /discount-definitions?type=COHORT_PROMOTION&status=CLOSED`.
- Pedir que el servidor derive el estado que se muestra (Próxima, Abierta, Cupo completo, Inscripción cerrada, Finalizada) con su propia fecha de corte; el filtro `status` del backend solo conoce ACTIVE y CLOSED.
- `GET /reports/billing/promotions/lost-benefits` no tiene filtros ni paginación; el mockup supone filtro por promoción en cliente.
- Validaciones de DTO que el mockup supone para promociones: ventana de inscripción obligatoria, cupo mayor o igual a 1, "Aplica a" limitado a cuota mensual, matrícula o materia recursada.

## Revisión ux-advisor

**Previa (sobre la propuesta) — aplicado:** tabs de Configuración sin sub-tabs; sin pestaña Becas (se registra el gap); tabla de 6 columnas con detalle por clic; Beneficios perdidos como bloque debajo de Promociones; Descuentos dentro de Financiero con selector de inscripción compartido; copy por rol con CTA presente para el Administrativo; aviso de pendientes; validación inline y panel de reglas cruzadas; prevención de errores (mes mínimo, año lectivo, Beca con pago anual); copy por rol en los Dialog; "N de M" como texto en staff; pill de un solo eje; estados de carga, vacío, sin resultados y error; sin `font-mono`.
**Posterior (sobre el mockup) — aplicado:** un solo CTA gradient también en los estados vacíos; un solo nombre por concepto; filtros con estado propio por tabla y el segmented mobile escribe el mismo estado; botones focusables para el nombre y el chevron; tooltips que abren por toque; Matrícula solo para carreras; validación en vivo en el alta; opciones de filtro tomadas de los datos; filtro por promoción en Beneficios perdidos; botón de cierre `destructive` para el Director; limpieza de ruido de mockup.
**Tercera pasada (cambios de la decisión de Gabriel) — aplicado:** estado de la promoción derivado de ventana, cupo y vigencia (antes "Abierta" no significaba que se pudiera obtener) y el detalle usa la misma función; ventana de inscripción obligatoria y cohorte que se conserva en el alcance; copy en el vocabulario de promoción (Dialog, toast, hints) en lugar de "descuento"; pestaña renombrada a "Becas y pago anual" para que no solape con la taxonomía; universo de filtros sincronizado con la tabla y filtros que sobraban retirados; aviso de pendientes a nivel de página y fila "Pendiente del director" en la tabla (la fila supone el endpoint "mis pedidos"); "Aplica a" de una promoción limitado a cuota mensual, matrícula y materia recursada; "Cantidad de cuotas" se oculta cuando no aplica; segmented mobile de promociones con opciones fijas; vacío por filtro y bloque Beneficios perdidos oculto sin promociones; botón de confirmación del Administrativo en variante `default` y no `gradient`.
**Tercera pasada — descartado:** reordenar el alta para que "Quién puede obtenerlo" vaya primero; `Breadcrumb` en lugar del link "← Volver" (los mockups aprobados usan el link; pendiente de decidir); enlace de "Cupo 18 de 20" a quiénes la obtuvieron (necesita endpoint y pantalla nuevos, queda como pregunta); unificar la convención de nombres de las definiciones (es contenido del instituto, no del diseño).
**Bloqueante que el diseño no resuelve:** una promoción con varios cargos pasa a ser varias definiciones, pero un alumno solo puede tener una promoción de cohorte (D-386). Ver pregunta 1.

## Preguntas abiertas para Gabriel

Decisiones ya registradas arriba: el Administrativo propone promociones; un solo contrato (`/discount-definitions`). Siguen abiertas:

1. **Promoción con varios cargos y exclusividad (D-386)**: el contrato legacy permitía varios beneficios en una promoción; con una definición por cargo, el alumno recibiría solo una de ellas. Opciones: (A) exclusividad por cargo (una promoción de cohorte por tipo de factura); (B) agrupar definiciones hermanas con un identificador de paquete (la tabla agrupa, el alta agrega otro beneficio, el cierre cierra el grupo); (C) una promoción es un solo cargo y se documenta. El mockup implementa C y muestra el tooltip de D-386 tal cual.
2. **Pestaña Becas**: se quitó porque no hay listado global. ¿Se crea el endpoint (descuentos otorgados por alumno y estado) o el director audita legajo por legajo?
3. **"Mis pedidos pendientes" del Administrativo**: ¿endpoint y vista nuevos? Hoy el 202 no deja rastro consultable y el Administrativo no tiene Aprobaciones en su menú.
4. **Reporte de beneficios perdidos**: ¿se agregan filtros (promoción, corte) y paginación al endpoint, o el bloque pasa a Financiero como reporte?
5. **Nombres**: "meses perdidos" (`lostPeriods` de una beca que perdió contra otro descuento, D-282) y "beneficios perdidos" (cuotas de promoción sin usar al vencer) son conceptos distintos en el backend. ¿Se unifican los nombres o quedan dos?
6. **Motivo de revocación al alumno** (`revocationReason`): ¿se muestra o solo "Dejó de aplicarse desde X"?
7. **DTO del alumno** (`GET /me/student-discounts`): ¿se agregan el nombre de la inscripción y el de la definición?
8. **Estado derivado de la promoción**: ¿lo calcula el servidor (con su fecha de corte) y lo expone en la respuesta?
9. **Financiero del legajo**: agregar Descuentos obliga a refactorizar la matrícula ya mergeada con un selector de inscripción compartido. ¿Va en el mismo PR?
10. **Descuento de matrícula** (D-405): ¿alcanza la línea "Qué pasa" o se informa también en el formulario?
11. **Detalle de promoción**: ¿se necesita ver quiénes obtuvieron cada cupo?

## Código fuente

```html
<title>Descuentos y promociones</title>
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700;800&display=swap">
<style>
/* Staff: Configuración > Descuentos / Promociones de cohorte, y legajo > Financiero. Sidebar 232px + contenido. */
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
.concept .link { display: block; }
.btn.primary { background: var(--accent); color: var(--on-accent); }
</style>
<div class="shell"><aside class="sidebar glass" id="sidebar"></aside><main class="main" id="main"></main></div><div id="overlay"></div>
<script>
const ICONS = {
  home: '<path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/>',
  users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5s5.7 2 6.5 5.5"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.8c1.8.8 3 2.6 3.5 5.2"/>',
  usercog: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5 1.3 0 2.5.3 3.5 1"/><circle cx="18" cy="17" r="2.5"/><path d="M18 13v1.5M18 19.5V21M14 17h1.5M20.5 17H22"/>',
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
  chevr: '<path d="M9 6l6 6-6 6"/>',
  back: '<path d="M19 12H5"/><path d="M12 19l-7-7 7-7"/>',
  info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  check: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16 10"/>',
  warn: '<path d="M12 3l9.5 17h-19z"/><path d="M12 10v4M12 17h.01"/>',
  x: '<circle cx="12" cy="12" r="9"/><path d="M9 9l6 6M15 9l-6 6"/>',
  filter: '<path d="M3 5h18l-7 8v6l-4 2v-8z"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  trash: '<path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/>',
  gift: '<rect x="3" y="8" width="18" height="4" rx="1"/><path d="M5 12v8h14v-8M12 8v12M12 8c-2 0-4-1-4-2.5S9.5 3 12 8c2.5-5 4-3.5 4-2.5S14 8 12 8z"/>'
};
const svg = (n, extra = '') => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" ${extra}>${ICONS[n]}</svg>`;
const money = (n) => '$' + Math.abs(n).toLocaleString('es-AR', { maximumFractionDigits: 0 });
const pill = (tone, label, dot = true) => `<span class="pill ${tone}">${dot ? '<span class="dot"></span>' : ''}${label}</span>`;
const esc = (s) => String(s ?? '').replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const tip = (text) => `<button type="button" class="tip" aria-label="Más información">${svg('info')}<span class="tipbox" role="tooltip">${text}</span></button>`;
const $ = (s, r = document) => r.querySelector(s);

const NAV = {
  administrativo: [
    { id: 'inicio', label: 'Inicio', icon: 'home' },
    { id: 'alumnos', label: 'Alumnos', icon: 'users' },
    { id: 'personal', label: 'Personal', icon: 'usercog' },
    { group: 'Facturación' },
    { id: 'cobranza', label: 'Cobranza', icon: 'wallet' },
    { id: 'corridas', label: 'Corridas', icon: 'refresh' },
    { id: 'configuracion', label: 'Configuración', icon: 'sliders' },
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
    { id: 'financiero', label: 'Financiero', icon: 'chart' },
    { group: 'Facturación' },
    { id: 'cobranza', label: 'Cobranza', icon: 'wallet' },
    { id: 'corridas', label: 'Corridas', icon: 'refresh' },
    { id: 'configuracion', label: 'Configuración', icon: 'sliders' }
  ]
};
const ROLE_NAME = { administrativo: 'Romina Castro', director: 'Lic. Andrea Molina' };
const TODAY = '2026-10-24';
const iso = (d) => d.split('/').reverse().join('-');

const TYPE_LABEL = { SCHOLARSHIP: 'Beca', COHORT_PROMOTION: 'Promoción de cohorte', ANNUAL_UPFRONT: 'Pago anual' };
const APPLIES = ['Cuota mensual', 'Matrícula', 'Pago anual', 'Examen final', 'Materia recursada', 'Emisión de título', 'Trámite administrativo'];

const DEFS = [
  { id: 1, name: 'Beca', type: 'SCHOLARSHIP', applies: 'Cuota mensual', calc: 'Lo fija cada otorgamiento', from: '01/01/2026', until: null, prio: 1, cap: null, scope: 'Toda la institución', quota: null, by: 'Lic. Andrea Molina', direct: true },
  { id: 2, name: 'Pago anual anticipado 2027', type: 'ANNUAL_UPFRONT', applies: 'Pago anual', calc: '15 %', from: '01/10/2026', until: '15/02/2027', prio: 1, cap: null, scope: 'Toda la institución', quota: null, by: 'Lic. Andrea Molina', direct: true },
  { id: 3, name: 'Cohorte agosto 2026 · Enfermería', type: 'COHORT_PROMOTION', applies: 'Cuota mensual', calc: '20 % · 3 cuotas', from: '01/08/2026', until: '31/12/2026', prio: 1, cap: null, scope: 'Enfermería · Cohorte agosto 2026', win: '01/08/2026 – 30/09/2026', quota: { used: 18, total: 20 }, by: 'Lic. Andrea Molina', direct: true },
  { id: 4, name: 'Matrícula ingresantes 2027', type: 'COHORT_PROMOTION', applies: 'Matrícula', calc: '30 %', from: '01/12/2026', until: '31/03/2027', prio: 1, cap: null, scope: 'Radiología · Cohorte febrero 2027', win: '01/12/2026 – 28/02/2027', quota: { used: 0, total: 50 }, by: 'Romina Castro', direct: false },
  { id: 5, name: 'Reinscripción 2025', type: 'COHORT_PROMOTION', applies: 'Cuota mensual', calc: '10 % · 3 cuotas', from: '01/03/2025', until: '31/12/2025', prio: 2, cap: '$120.000', scope: 'Acompañante Terapéutico', win: '01/03/2025 – 30/11/2025', quota: { used: 12, total: 12 }, by: 'Lic. Andrea Molina', direct: true },
  { id: 7, name: 'Ingreso Primeros Auxilios 2026', type: 'COHORT_PROMOTION', applies: 'Cuota mensual', calc: '10 % · 2 cuotas', from: '15/10/2026', until: '31/03/2027', prio: 1, cap: null, scope: 'Primeros Auxilios', win: '15/10/2026 – 15/12/2026', quota: { used: 3, total: 15 }, by: 'Lic. Andrea Molina', direct: true },
  { id: 6, name: 'Hermanos 2026', type: 'COHORT_PROMOTION', applies: 'Cuota mensual', calc: '$50.000 fijo', from: '01/03/2026', until: null, prio: 3, cap: '$50.000', scope: 'Primeros Auxilios', win: '01/03/2026 – 31/08/2026', quota: { used: 4, total: 10 }, by: 'Romina Castro', direct: false, closed: { reason: 'Se reemplazó por la promoción de reinscripción 2027.', by: 'Lic. Andrea Molina', at: '05/10/2026' } }
];
const defStatus = (d) => {
  if (d.closed) return ['neutral', 'Cerrada'];
  if (iso(d.from) > TODAY) return ['accent', 'Próxima'];
  if (d.until && iso(d.until) < TODAY) return ['neutral', 'Vencida'];
  return ['success', 'Vigente'];
};

const LOST = [
  { student: 'Medina, Sofía', promo: 'Cohorte agosto 2026 · Enfermería', fee: 'Cuota mensual', used: 1, total: 3, cut: 'oct 2026' },
  { student: 'Ríos, Camila', promo: 'Cohorte agosto 2026 · Enfermería', fee: 'Cuota mensual', used: 2, total: 3, cut: 'oct 2026' },
  { student: 'Benítez, Joaquín', promo: 'Reinscripción 2025', fee: 'Cuota mensual', used: 0, total: 3, cut: 'dic 2025' },
  { student: 'Paz, Agustín', promo: 'Reinscripción 2025', fee: 'Cuota mensual', used: 1, total: 3, cut: 'dic 2025' },
  { student: 'Gómez, Martín', promo: 'Hermanos 2026', fee: 'Cuota mensual', used: 3, total: 6, cut: 'sep 2026' },
  { student: 'Ledesma, Florencia', promo: 'Hermanos 2026', fee: 'Cuota mensual', used: 4, total: 6, cut: 'sep 2026' },
  { student: 'Herrera, Tomás', promo: 'Reinscripción 2025', fee: 'Cuota mensual', used: 2, total: 3, cut: 'dic 2025' }
];

const ENROLLMENTS = {
  p1: { label: 'Enfermería · carrera', kind: 'program', price: 550000, discounts: [
    { id: 101, kind: 'Beca', applies: 'Cuota mensual', value: '15 %', pct: 15, range: 'mar 2026 – dic 2026', total: 10, status: 'ACTIVE', applied: [['mar 2026', 1], ['abr 2026', 2], ['may 2026', 3], ['jun 2026', 4], ['jul 2026', 5]], lost: ['ago 2026', 'sep 2026', 'oct 2026'], by: 'Lic. Andrea Molina · 20/02/2026' },
    { id: 102, kind: 'Promoción de cohorte', applies: 'Cuota mensual', value: '20 %', pct: 20, range: 'ago 2026 – oct 2026', total: 3, status: 'EXHAUSTED', applied: [['ago 2026', 1], ['sep 2026', 2], ['oct 2026', 3]], lost: [], by: 'Automático al inscribirse' },
    { id: 103, kind: 'Descuento individual', applies: 'Matrícula 2027', value: '$50.000', range: 'Año lectivo 2027', total: 1, status: 'ACTIVE', applied: [], lost: [], by: 'Romina Castro · aprobado el 12/10/2026' },
    { id: 104, kind: 'Descuento individual', applies: 'Cuota mensual', value: '$20.000', range: 'mar 2026 – oct 2026', total: 8, status: 'REVOKED', applied: [['mar 2026', 1], ['abr 2026', 2], ['may 2026', 3]], lost: [], revoked: 'Rige hasta may 2026. Motivo: la familia dejó de cumplir el requisito de hermanos.', by: 'Romina Castro · 03/03/2026' }
  ] },
  c1: { label: 'Primeros Auxilios · curso', kind: 'course', price: 90000, discounts: [
    { id: 201, kind: 'Promoción de cohorte', applies: 'Cuota mensual', value: '10 %', pct: 10, range: 'oct 2026 – nov 2026', total: 2, status: 'ACTIVE', applied: [['oct 2026', 1]], lost: [], by: 'Automático al inscribirse' }
  ] }
};
const DSTATUS = { ACTIVE: ['success', 'Vigente'], EXHAUSTED: ['neutral', 'Agotado'], ENDED: ['neutral', 'Finalizado'], REVOKED: ['danger', 'Revocado'] };

const state = {
  role: 'administrativo', view: 'config', tab: 'discounts', data: 'data', drawer: false, dialog: null,
  fopen: null, filters: { type: null, applies: null, status: null, lstatus: null, lpromo: null, papplies: null, pstatus: null },
  pending: 2, enr: 'p1', open: new Set(), lostAll: false,
  matIssued: true, annual: false,
  f: null, vstate: 'ok', violations: [], showErrors: false,
  g: null, gViol: [],
  mode: 'discount', selDef: null
};
const defaultDef = () => ({ name: 'Pago anual anticipado 2028', type: 'ANNUAL_UPFRONT', applies: 'Pago anual', calcKind: 'pct', value: '15', cuotas: '', from: '2027-10-01', until: '2028-02-15', prio: '1', cap: '', scopeKind: 'program', scopeId: 'Enfermería', cohort: 'Todas las cohortes', winFrom: '', winTo: '', quota: '' });
const defaultPromoDef = () => ({ name: 'Cohorte febrero 2027 · Enfermería', type: 'COHORT_PROMOTION', applies: 'Cuota mensual', calcKind: 'pct', value: '25', cuotas: '3', from: '2026-12-01', until: '2027-03-31', prio: '1', cap: '', scopeKind: 'program', scopeId: 'Enfermería', cohort: 'Cohorte febrero 2027', winFrom: '2026-12-01', winTo: '2027-02-28', quota: '30' });
const brokenDef = () => ({ ...(state.mode === 'promo' ? defaultPromoDef() : defaultDef()), name: '', value: '130', until: '2026-11-15', prio: '0', cap: '-5', ...(state.mode === 'promo' ? { cuotas: '0', winTo: '2026-11-20', quota: '0' } : {}) });
const defaultGrant = () => ({ type: 'INDIVIDUAL', defId: '1', calcKind: 'fixed', value: '20000', applies: 'Cuota mensual', from: '2026-11', to: '2027-03', year: '2027', cap: '', reason: '' });
const isDir = () => state.role === 'director';
const ctaWord = (dir, adm) => isDir() ? dir : adm;

function renderSidebar() {
  const items = NAV[state.role].map(i => i.group ? `<div class="navgroup">${i.group}</div>` :
    `<button class="navitem ${activeNav() === i.id ? 'active' : ''}" data-nav="${i.id}" ${activeNav() === i.id ? 'aria-current="page"' : ''}>${svg(i.icon)}<span>${i.label}</span>${i.id === 'aprobaciones' && state.pending ? `<span class="ncount">${state.pending}</span>` : ''}</button>`).join('');
  return `<div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b></div><nav class="nav" aria-label="Principal">${items}</nav><div class="spacer"></div><button class="navitem">${svg('out')}<span>Cerrar sesión</span></button>`;
}
const activeNav = () => state.view === 'legajo' || state.view === 'grantNew' ? 'alumnos' : 'configuracion';
const isDark = () => document.documentElement.dataset.theme === 'dark' || (!document.documentElement.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);

function topbar(title, sub) {
  return `<div class="topbar"><button class="iconbtn burger" id="burger" aria-label="Abrir menú">${svg('menu')}</button>
    <div class="grow"><h1>${title}</h1>${sub ? `<div class="sub">${sub}</div>` : ''}</div>
    <button class="iconbtn" aria-label="Notificaciones">${svg('bell')}</button>
    <button class="iconbtn" data-act="theme" aria-label="Cambiar tema">${svg(isDark() ? 'sun' : 'moon')}</button></div>`;
}
const chip = (act, val, label, pressed) => `<button class="chip" data-act="${act}" data-val="${val}" aria-pressed="${pressed}">${label}</button>`;
function mockbar() {
  const v = state.view;
  let h = `<div class="mockbar"><b>Mockup</b><span>Rol</span>${chip('role', 'administrativo', 'Administrativo', state.role === 'administrativo')}${chip('role', 'director', 'Director', isDir())}
   <span>Datos</span>${[['data', 'Con datos'], ['loading', 'Cargando'], ['empty', 'Vacío'], ['error', 'Error']].map(([k, l]) => chip('data', k, l, state.data === k)).join('')}`;
  if (v === 'legajo' || v === 'grantNew') h += `<span>Alumno</span>${chip('mat', 'toggle', 'Matrícula 2026 emitida', state.matIssued)}${chip('annual', 'toggle', 'Pago anual confirmado', state.annual)}`;
  if (v === 'defNew') h += `${chip('breakdef', '1', 'Cargar con errores', false)}`;
  return h + '</div>';
}

function tabsHtml(id, items, cur, attr) {
  return `<div class="tabs" id="${id}" role="tablist"><span class="slider" id="${id}-s"></span>${items.map(t => `<button role="tab" aria-selected="${t.id === cur}" data-${attr}="${t.id}">${t.label}</button>`).join('')}</div>`;
}
function moveSliders() {
  document.querySelectorAll('.tabs[id]').forEach(t => {
    const s = document.getElementById(t.id + '-s'), a = t.querySelector('[aria-selected="true"]');
    if (s && a) { s.style.width = a.offsetWidth + 'px'; s.style.transform = `translateX(${a.offsetLeft}px)`; }
  });
}

function thf(key, label, options) {
  if (options.length < 2) return label;
  const sel = state.filters[key];
  const on = sel && sel.size !== options.length;
  let pop = '';
  if (state.fopen === key) {
    const cur = sel || new Set(options);
    pop = `<div class="fpop" role="dialog" aria-label="Filtrar ${label}"><label><input type="checkbox" class="check" data-fall="${key}" ${cur.size === options.length ? 'checked' : ''}> Seleccionar todo</label><hr>${options.map(o => `<label><input type="checkbox" class="check" data-fkey="${key}" data-fval="${esc(o)}" ${cur.has(o) ? 'checked' : ''}> ${o}</label>`).join('')}</div>`;
  }
  return `<span class="th-rel"><button class="thf ${on ? 'on' : ''}" data-act="fopen" data-val="${key}" aria-label="Filtrar ${label}">${label}${svg('filter')}</button>${pop}</span>`;
}
const passes = (key, v) => !state.filters[key] || state.filters[key].has(v);

function skeletonRows(n, cols) {
  return Array.from({ length: n }, () => `<tr>${Array.from({ length: cols }, () => `<td><div class="skel" style="width:${50 + Math.random() * 40 | 0}%"></div></td>`).join('')}</tr>`).join('');
}
function emptyBlock(icon, title, text, action = '') {
  return `<div class="empty"><div class="eico" style="background:var(--neutral-bg);color:var(--ink-faint)">${svg(icon)}</div><b>${title}</b><p>${text}</p>${action}</div>`;
}
const errorBlock = () => emptyBlock('warn', 'No pudimos cargar los datos', 'Revisá tu conexión e intentá de nuevo.', `<button class="btn outline sm" data-act="data" data-val="data">Reintentar</button>`);

function pendingStrip() {
  if (!state.pending) return '';
  return isDir()
    ? `<div class="alert neutral"><div class="aico">${svg('checkc')}</div><div class="atxt"><b>${state.pending} pedidos de administrativos esperan tu decisión</b>Descuentos, cierres y revocaciones propuestas.</div><div class="aact"><button class="btn outline sm" data-act="toast" data-val="Se abre Aprobaciones (otra pantalla)">Ver en Aprobaciones</button></div></div>`
    : `<div class="alert neutral"><div class="aico">${svg('clock')}</div><div class="atxt"><b>Tenés ${state.pending} pedidos esperando al director</b>Aparecen en la lista cuando el director los aprueba.</div></div>`;
}
ICONS.clock = '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>';

function viewConfig() {
  const tabs = tabsHtml('cfg-tabs', [{ id: 'policies', label: 'Políticas' }, { id: 'discounts', label: 'Becas y pago anual' }, { id: 'promos', label: 'Promociones de cohorte' }], state.tab, 'tab');
  const body = state.tab === 'discounts' ? discountsTab() : state.tab === 'promos' ? promosTab() : policiesTab();
  return `${topbar('Configuración de facturación', 'Políticas, descuentos y promociones')}${mockbar()}${state.tab === 'policies' ? '' : pendingStrip()}<div>${tabs}</div><div class="tabpanel stack">${body}</div>${devCard()}`;
}
function policiesTab() {
  return `<div class="glass">${emptyBlock('sliders', 'Políticas de facturación', 'Esta pestaña ya está diseñada en el mockup "Configuración y descuentos" (V2-16). No cambia en este diseño.')}</div>`;
}

function discountsTab() {
  const cta = state.data === 'empty' ? '' : `<button class="btn gradient" data-act="go" data-val="defNew">${svg('plus', 'style="width:16px;height:16px"')}${ctaWord('Nuevo descuento', 'Proponer descuento')}</button>`;
  let inner;
  const base = DEFS.filter(x => x.type !== 'COHORT_PROMOTION');
  const types = [...new Set(base.map(d => TYPE_LABEL[d.type]))], statuses = [...new Set(base.map(d => defStatus(d)[1]))], appliesOpts = [...new Set(base.map(d => d.applies))];
  if (state.data === 'loading') inner = `<div class="tscroll"><table><tbody>${skeletonRows(5, 6)}</tbody></table></div>`;
  else if (state.data === 'error') inner = errorBlock();
  else if (state.data === 'empty') inner = emptyBlock('tag', 'Todavía no hay descuentos', isDir() ? 'Creá el primero para ofrecerlo a los alumnos.' : 'Proponé el primero y el director lo aprueba.', `<button class="btn gradient sm" data-act="go" data-val="defNew">${ctaWord('Nuevo descuento', 'Proponer descuento')}</button>`);
  else {
    
    const rows = base.filter(d => passes('type', TYPE_LABEL[d.type]) && passes('applies', d.applies) && passes('status', defStatus(d)[1]));
    const quota = (d) => d.quota ? `${d.quota.used} de ${d.quota.total}` : '<span class="muted">Sin cupo</span>';
    const vig = (d) => `${d.from} – ${d.until || 'sin fin'}`;
    const table = rows.length ? `<div class="tscroll"><table class="hide-m"><thead><tr><th class="c-pl">Descuento</th><th>Aplica a</th><th>Cálculo</th><th>Vigencia</th><th class="c-pr">${thf('status', 'Estado', statuses)}</th></tr></thead><tbody>
      ${rows.map(d => { const s = defStatus(d); return `<tr class="row" style="cursor:pointer" data-act="defopen" data-val="${d.id}"><td class="c-pl concept"><button class="link" style="font-weight:600;text-align:left" data-act="defopen" data-val="${d.id}">${d.name}</button><small>${TYPE_LABEL[d.type]}</small></td><td>${d.applies}</td><td>${d.calc}</td><td>${vig(d)}</td><td class="c-pr">${pill(s[0], s[1])}</td></tr>`; }).join('')}${(state.pendingDefs || []).filter(p => p.kind === 'discount').map(p => pendingRow(p, 5)).join('')}</tbody></table></div>
      <div class="cardsm">${rows.map(d => { const s = defStatus(d); return `<div class="mcard" data-act="defopen" data-val="${d.id}"><div class="top"><div class="concept"><b>${d.name}</b><small>${TYPE_LABEL[d.type]} · ${d.applies}</small></div>${pill(s[0], s[1])}</div><div class="bot"><span>${d.calc}</span><span>${d.quota ? 'Cupo ' + quota(d) : vig(d)}</span></div></div>`; }).join('')}</div>`
      : emptyBlock('filter', 'Ningún descuento coincide', 'Probá con otros filtros.', `<button class="btn outline sm" data-act="clearf">Limpiar filtros</button>`);
    inner = `<div class="seg-mobile" style="padding:12px 16px 0">${tabsHtml('m-st', [{ id: 'all', label: 'Todos' }, ...statuses.map(s => ({ id: s, label: s }))], (state.filters.status && state.filters.status.size === 1 ? [...state.filters.status][0] : 'all'), 'mst')}</div>${table}`;
  }
  return `<div class="row-between"><div class="row-between" style="gap:8px"><h2 class="section-title">Becas y pago anual</h2>${tip('Un descuento no se acumula con otros: en cada cuota se aplica el que deja el menor precio. Si empatan, gana beca, después promoción de cohorte, después pago anual.')}</div>${cta}</div><div class="glass tablecard">${inner}</div>`;
}

const promoStatus = (d) => {
  if (d.closed) return ['neutral', 'Cerrada'];
  const w = d.win.split(' – ').map(iso), full = d.quota.used >= d.quota.total;
  if (d.until && iso(d.until) < TODAY) return ['neutral', 'Finalizada'];
  if (w[0] > TODAY) return ['accent', 'Próxima'];
  if (w[1] < TODAY) return ['warning', 'Inscripción cerrada'];
  if (full) return ['warning', 'Cupo completo'];
  return ['success', 'Abierta'];
};
const PROMO_STATES = ['Próxima', 'Abierta', 'Cupo completo', 'Inscripción cerrada', 'Finalizada', 'Cerrada'];
state.pendingDefs = [{ kind: 'promo', name: 'Ingreso Acompañante Terapéutico 2027', applies: 'Cuota mensual', calc: '20 % · 3 cuotas', scope: 'Acompañante Terapéutico', win: '01/12/2026 – 28/02/2027', quota: '0 de 25' }];
const pendingRow = (p, cols) => `<tr class="row"><td class="c-pl concept"><b>${p.name}</b><small>${p.scope || 'Toda la institución'}</small></td><td>${p.applies}</td><td>${p.calc}</td>${cols === 6 ? `<td>${p.win || '—'}</td><td class="num">${p.quota || '—'}</td>` : '<td>—</td>'}<td class="c-pr">${pill('warning', isDir() ? 'Esperando tu decisión' : 'Pendiente del director')}</td></tr>`;
function promosTab() {
  const base = DEFS.filter(x => x.type === 'COHORT_PROMOTION');
  const cta = state.data === 'empty' ? '' : `<button class="btn gradient" data-act="go" data-val="promoNew">${svg('plus', 'style="width:16px;height:16px"')}${ctaWord('Nueva promoción', 'Proponer promoción')}</button>`;
  const statuses = [...new Set(base.map(d => promoStatus(d)[1]))], appliesOpts = [...new Set(base.map(d => d.applies))];
  let list;
  if (state.data === 'loading') list = `<div class="tscroll"><table><tbody>${skeletonRows(4, 6)}</tbody></table></div>`;
  else if (state.data === 'error') list = errorBlock();
  else if (state.data === 'empty') list = emptyBlock('gift', 'Todavía no hay promociones', isDir() ? 'Creá una para una carrera, una cohorte o un curso.' : 'Proponé la primera y el director la aprueba.', `<button class="btn gradient sm" data-act="go" data-val="promoNew">${ctaWord('Nueva promoción', 'Proponer promoción')}</button>`);
  else {
    const rows = base.filter(d => passes('papplies', d.applies) && passes('pstatus', promoStatus(d)[1]));
    const quota = (d) => `${d.quota.used} de ${d.quota.total}`;
    const table = rows.length ? `<div class="tscroll"><table class="hide-m"><thead><tr><th class="c-pl">Promoción</th><th>${thf('papplies', 'Aplica a', appliesOpts)}</th><th>Cálculo</th><th>Inscripción</th><th class="num">Cupo</th><th class="c-pr">${thf('pstatus', 'Estado', statuses)}</th></tr></thead><tbody>
      ${rows.map(d => { const st = promoStatus(d); return `<tr class="row" style="cursor:pointer" data-act="defopen" data-val="${d.id}"><td class="c-pl concept"><button class="link" style="font-weight:600;text-align:left" data-act="defopen" data-val="${d.id}">${d.name}</button><small>${d.scope}</small></td><td>${d.applies}</td><td>${d.calc}</td><td>${d.win}</td><td class="num">${quota(d)}${d.quota.used >= d.quota.total ? ' <small class="muted">completo</small>' : ''}</td><td class="c-pr">${pill(st[0], st[1])}</td></tr>`; }).join('')}${(state.pendingDefs || []).filter(p => p.kind === 'promo').map(p => pendingRow(p, 6)).join('')}</tbody></table></div>
      <div class="cardsm">${rows.map(d => { const st = promoStatus(d); return `<div class="mcard" data-act="defopen" data-val="${d.id}"><div class="top"><div class="concept"><b>${d.name}</b><small>${d.scope}</small></div>${pill(st[0], st[1])}</div><div class="bot"><span>${d.applies} · ${d.calc}</span><span>Cupo ${quota(d)}</span></div></div>`; }).join('')}</div>`
      : emptyBlock('filter', 'Ninguna promoción coincide', 'Probá con otros filtros.', `<button class="btn outline sm" data-act="clearf">Limpiar filtros</button>`);
    list = `<div class="seg-mobile" style="padding:12px 16px 0">${tabsHtml('m-pst', [{ id: 'all', label: 'Todas' }, { id: 'Abierta', label: 'Abiertas' }, { id: 'Cerrada', label: 'Cerradas' }], (state.filters.pstatus && state.filters.pstatus.size === 1 ? [...state.filters.pstatus][0] : 'all'), 'mpst')}</div>${table}`;
  }
  const lostRows = LOST.filter(r => passes('lpromo', r.promo)), shown = state.lostAll ? lostRows : lostRows.slice(0, 5), lostPromos = [...new Set(LOST.map(r => r.promo))];
  let lost;
  if (state.data === 'loading') lost = `<div class="tscroll"><table><tbody>${skeletonRows(3, 6)}</tbody></table></div>`;
  else if (state.data === 'error') lost = errorBlock();
  else if (state.data === 'empty') lost = '';
  else if (!lostRows.length) lost = emptyBlock('filter', 'Ningún beneficio coincide', 'Probá con otros filtros.', `<button class="btn outline sm" data-act="clearf">Limpiar filtros</button>`);
  else lost = `<div class="tscroll"><table style="min-width:640px"><thead><tr><th class="c-pl">Alumno</th><th>${thf('lpromo', 'Promoción', lostPromos)}</th><th>Cargo</th><th class="num">Usadas</th><th class="num">Restantes</th><th class="c-pr">Corte</th></tr></thead><tbody>${shown.map(r => `<tr class="row"><td class="c-pl"><b style="font-weight:600">${r.student}</b></td><td>${r.promo}</td><td>${r.fee}</td><td class="num">${r.used} de ${r.total}</td><td class="num">${pill('warning', String(r.total - r.used), false)}</td><td class="c-pr">${r.cut}</td></tr>`).join('')}</tbody></table></div>${lostRows.length > 5 ? `<div class="loadmore"><button class="btn ghost sm" data-act="lostall">${state.lostAll ? 'Ver menos' : `Ver todos (${lostRows.length})`}</button></div>` : ''}`;
  return `<div class="row-between"><div class="row-between" style="gap:8px"><h2 class="section-title">Promociones de cohorte</h2>${tip('Se aplica sola al inscribirse dentro de la ventana de inscripción y mientras haya cupo. Cada alumno puede tener una sola promoción de cohorte; si cumple varias, se le asigna la que más ahorra.')}</div>${cta}</div>
  <div class="glass tablecard">${list}</div>
  ${state.data === 'empty' ? '' : `<div class="row-between" style="margin-top:6px"><div class="row-between" style="gap:8px"><h2 class="section-title">Beneficios perdidos</h2>${tip('Cuotas de una promoción que el alumno no llegó a usar porque la promoción terminó o venció. Sirve para decidir si conviene extenderla.')}</div></div>
  <div class="glass tablecard">${lost}</div>`}`;
}

ICONS.tag = '<path d="M3 12V4a1 1 0 0 1 1-1h8l9 9-9 9z"/><circle cx="7.5" cy="7.5" r="1.5"/>';
const MONTHS = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
const monthOpts = (() => { const o = []; for (let y = 2026; y <= 2027; y++) for (let m = 1; m <= 12; m++) { if (y === 2026 && m < 11) continue; o.push({ v: `${y}-${String(m).padStart(2, '0')}`, l: `${MONTHS[m - 1]} ${y}` }); } return o; })();
const OFFERS = { program: ['Enfermería', 'Radiología', 'Acompañante Terapéutico'], course: ['Primeros Auxilios', 'Cuidados Paliativos'] };
const COHORTS = { 'Enfermería': ['Cohorte febrero 2027', 'Cohorte agosto 2027'], 'Radiología': ['Cohorte febrero 2027'], 'Acompañante Terapéutico': ['Cohorte marzo 2027'] };

const fld = (label, inner, err, hint, full) => `<div class="field ${full ? 'full' : ''}"><label>${label}</label>${inner}${err ? `<span class="ferr" role="alert">${err}</span>` : ''}${hint ? `<small>${hint}</small>` : ''}</div>`;
const opts = (list, cur, disabledFn) => list.map(o => { const v = typeof o === 'string' ? o : o.v, l = typeof o === 'string' ? o : o.l; return `<option value="${esc(v)}" ${v === cur ? 'selected' : ''} ${disabledFn && disabledFn(v) ? 'disabled' : ''}>${esc(l)}</option>`; }).join('');
const sel = (name, list, cur, st = 'f', disabled = false, disabledFn) => `<div class="select-wrap"><select class="select ctrl-sm" data-${st}="${name}" id="${st}-${name}" ${disabled ? 'disabled' : ''}>${opts(list, cur, disabledFn)}</select>${svg('chev')}</div>`;
const inp = (name, val, st = 'f', type = 'text', extra = '', bad = false) => `<input class="input ${bad ? 'bad' : ''}" id="${st}-${name}" data-${st}="${name}" type="${type}" value="${esc(val)}" ${extra}>`;

function validateDef(f) {
  const v = [], n = (x) => parseFloat(x);
  if (!f.name.trim() || f.name.length > 200) v.push({ field: 'name', msg: 'El nombre es obligatorio y admite hasta 200 caracteres.' });
  if (f.type !== 'SCHOLARSHIP') {
    if (!(n(f.value) > 0)) v.push({ field: 'value', msg: 'El porcentaje o el monto debe ser mayor a cero.' });
    else if (f.calcKind === 'pct' && n(f.value) > 100) v.push({ field: 'value', msg: 'El porcentaje va de 0 a 100.' });
  }
  if (f.applies === 'Cuota mensual' && f.type === 'COHORT_PROMOTION' && f.cuotas !== '' && !(parseInt(f.cuotas) >= 1)) v.push({ field: 'cuotas', msg: 'La cantidad de cuotas es de al menos 1.' });
  if (f.until && f.from && f.until < f.from) v.push({ field: 'until', msg: 'La disponibilidad hasta no puede ser anterior a la disponibilidad desde.' });
  if (!(parseInt(f.prio) >= 1)) v.push({ field: 'prio', msg: 'La prioridad empieza en 1.' });
  if (f.cap !== '' && !(n(f.cap) > 0)) v.push({ field: 'cap', msg: 'El tope por factura debe ser mayor a cero.' });
  if (f.type === 'COHORT_PROMOTION') {
    if (!f.winFrom || !f.winTo) v.push({ field: f.winFrom ? 'winTo' : 'winFrom', msg: 'La ventana de inscripción es obligatoria.' });
    if (f.winTo && f.winFrom && f.winTo < f.winFrom) v.push({ field: 'winTo', msg: 'La ventana de inscripción termina antes de empezar.' });
    if (!(parseInt(f.quota) >= 1)) v.push({ field: 'quota', msg: 'El cupo es de al menos una persona.' });
    if (f.winTo && f.until && f.winTo > f.until) v.push({ field: null, msg: 'La ventana de inscripción termina después de la disponibilidad de la promoción: los alumnos que se inscriban al final no llegarían a usarlo.' });
  }
  return v;
}
const fe = (field) => state.vstate === 'bad' ? (state.violations.find(x => x.field === field) || {}).msg : '';

function vpanel() {
  const cross = state.violations.filter(x => !x.field);
  const fieldCount = state.violations.length - cross.length;
  const st = state.vstate;
  if (st === 'loading') return `<div class="vstate neutral" aria-live="polite"><div class="skel" style="width:100%;height:36px"></div></div>`;
  if (st === 'ok') return `<div class="vstate ok">${svg('check')}<div><b>Sin problemas.</b> Las reglas del catálogo se cumplen.</div></div>`;
  return `<div class="vstate bad">${svg('x')}<div><b>${state.violations.length} ${state.violations.length === 1 ? 'problema' : 'problemas'}</b>${fieldCount ? ` · ${fieldCount} en campos marcados` : ''}${cross.length ? `<ul>${cross.map(c => `<li>${c.msg}</li>`).join('')}</ul>` : ''}</div></div>`;
}
function refreshSide() { const el = $('#vpanel'); if (el) el.innerHTML = vpanel(); const ex = $('#example'); if (ex) ex.innerHTML = exampleHtml(); }
function exampleHtml() {
  const f = state.f; if (f.type === 'SCHOLARSHIP') return `<div class="hint">El valor se fija en cada otorgamiento.</div>`;
  const price = f.applies === 'Matrícula' ? 320000 : f.applies === 'Pago anual' ? 6000000 : 550000, val = parseFloat(f.value);
  if (!(val > 0) || (f.calcKind === 'pct' && val > 100)) return `<div class="hint">Cargá un valor válido para ver el ejemplo.</div>`;
  const off = f.calcKind === 'pct' ? price * val / 100 : val, capv = f.cap ? parseFloat(f.cap) : null, eff = Math.min(off, capv || off, price);
  return `<div class="sumrow"><span>Precio de ejemplo</span><b>${money(price)}</b></div><div class="sumrow"><span>Descuento${capv && off > capv ? ' (con tope)' : ''}</span><b style="color:var(--success)">−${money(eff)}</b></div><div class="sumtot"><span>Paga</span><span>${money(price - eff)}</span></div>`;
}

function viewDefNew() {
  const f = state.f, T = f.type, promo = state.mode === 'promo';
  const appliesList = T === 'SCHOLARSHIP' ? ['Cuota mensual'] : T === 'ANNUAL_UPFRONT' ? ['Pago anual'] : ['Cuota mensual', 'Matrícula', 'Materia recursada'];
  const cuotasOn = T === 'COHORT_PROMOTION' && f.applies === 'Cuota mensual';
  const calcOn = T !== 'SCHOLARSHIP';
  const cohortOpts = COHORTS[f.scopeId] || [];
  return `${topbar(promo ? 'Nueva promoción de cohorte' : 'Nuevo descuento', '')}${mockbar()}<button class="back" data-act="go" data-val="config">${svg('back')}Volver a Configuración</button>
  <div class="grid-aside"><form class="glass panel" id="defform" novalidate>
    <div class="fields">
      ${fld('Nombre', inp('name', f.name, 'f', 'text', 'maxlength="200"', !!fe('name')), fe('name'), '', true)}
      ${promo ? '' : fld('Tipo', sel('type', Object.entries(TYPE_LABEL).filter(([k]) => k !== 'COHORT_PROMOTION').map(([k, l]) => ({ v: k, l })), T), '', T === 'COHORT_PROMOTION' ? 'Con cupo y alcance por carrera o curso. Se aplica solo al inscribirse.' : T === 'SCHOLARSHIP' ? 'Una plantilla: cada alumno recibe su propio porcentaje.' : 'Solo para la factura de pago anual.')}
      ${fld('Aplica a', sel('applies', appliesList, f.applies, 'f', appliesList.length === 1), '', appliesList.length === 1 ? 'Fijo para este tipo.' : promo ? 'Una promoción cubre un solo tipo de factura. Para otro cargo, creá otra promoción.' : 'Un descuento aplica a un solo tipo de factura.')}
      ${calcOn ? fld('Cálculo', `<div class="radio-row"><label><input type="radio" name="calcKind" data-f="calcKind" value="pct" ${f.calcKind === 'pct' ? 'checked' : ''}> Porcentaje</label><label><input type="radio" name="calcKind" data-f="calcKind" value="fixed" ${f.calcKind === 'fixed' ? 'checked' : ''}> Monto fijo</label></div>`, '', '') : ''}
      ${calcOn ? fld(f.calcKind === 'pct' ? 'Porcentaje' : 'Monto', inp('value', f.value, 'f', 'number', 'min="0" step="any" inputmode="decimal"', !!fe('value')), fe('value')) : fld('Cálculo', `<input class="input" value="Lo fija cada otorgamiento" readonly>`, '', 'Las becas no llevan valor propio.')}
      ${!cuotasOn ? '' : fld('Cantidad de cuotas', inp('cuotas', cuotasOn ? f.cuotas : '', 'f', 'number', `min="1" ${cuotasOn ? '' : 'disabled'} placeholder="${cuotasOn ? 'Todas' : '—'}"`, !!fe('cuotas')), fe('cuotas'), cuotasOn ? 'Vacío: sin límite de cuotas.' : 'Solo para descuentos de cuota mensual con cupo.')}
      ${fld('Disponible desde', inp('from', f.from, 'f', 'date'), '')}
      ${fld('Disponible hasta', inp('until', f.until, 'f', 'date', '', !!fe('until')), fe('until'), 'Las cuotas sin usar vencen ese día.')}
      ${fld('Prioridad', inp('prio', f.prio, 'f', 'number', 'min="1"', !!fe('prio')), fe('prio'), promo ? 'Desempata cuando dos promociones ahorran lo mismo.' : 'Desempata cuando dos descuentos ahorran lo mismo.')}
      ${fld('Tope por factura (opcional)', inp('cap', f.cap, 'f', 'number', 'min="0" step="any" placeholder="Sin tope"', !!fe('cap')), fe('cap'))}
    </div>
    ${T === 'COHORT_PROMOTION' ? `<hr style="border:0;border-top:1px solid var(--border);width:100%"><h3 class="section-title" style="font-size:14px">Quién puede obtenerlo</h3><div class="fields">
      ${fld('Alcance', `<div class="radio-row"><label><input type="radio" name="scopeKind" data-f="scopeKind" value="program" ${f.scopeKind === 'program' ? 'checked' : ''}> Carrera</label><label><input type="radio" name="scopeKind" data-f="scopeKind" value="course" ${f.scopeKind === 'course' ? 'checked' : ''}> Curso</label></div>`)}
      ${fld(f.scopeKind === 'program' ? 'Carrera' : 'Curso', sel('scopeId', OFFERS[f.scopeKind], f.scopeId))}
      ${f.scopeKind === 'program' ? fld('Cohorte (opcional)', sel('cohort', ['Todas las cohortes', ...cohortOpts], f.cohort), '', 'Solo muestra cohortes de la carrera elegida.') : ''}
      ${fld('Cupo', inp('quota', f.quota, 'f', 'number', 'min="1"', !!fe('quota')), fe('quota'), 'Cuenta a todos los alumnos que la obtuvieron, aunque ya la hayan usado.')}
      ${fld('Inscripción desde', inp('winFrom', f.winFrom, 'f', 'date', '', !!fe('winFrom')), fe('winFrom'))}
      ${fld('Inscripción hasta', inp('winTo', f.winTo, 'f', 'date', '', !!fe('winTo')), fe('winTo'))}
    </div>` : ''}
    <div class="row-between" style="justify-content:flex-end"><button type="button" class="btn outline" data-act="go" data-val="config">Cancelar</button><button type="button" class="btn gradient" data-act="submitdef">${promo ? ctaWord('Crear promoción', 'Enviar al director') : ctaWord('Crear descuento', 'Enviar al director')}</button></div>
  </form>
  <aside class="stack"><div class="glass panel"><div class="row-between" style="gap:8px"><h2>Validación</h2>${tip('Se revisa sola mientras completás, con las mismas reglas que al crear.')}</div><div id="vpanel" aria-live="polite">${vpanel()}</div></div>
  <div class="glass panel"><div class="row-between" style="gap:8px"><h2>Ejemplo</h2>${tip('Es una cuenta de referencia con un precio de muestra. El precio real depende de la oferta.')}</div><div class="sumlist" id="example">${exampleHtml()}</div></div>
  ${isDir() ? '' : `<div class="notice neutral">Tu propuesta queda pendiente hasta que el director la apruebe. No se publica antes.</div>`}</aside></div>${devCard()}`;
}

function viewDefDetail() {
  const d = DEFS.find(x => x.id === state.selDef), s = d.type === 'COHORT_PROMOTION' ? promoStatus(d) : defStatus(d);
  const ro = (l, v) => fld(l, `<input class="input" value="${esc(v)}" readonly style="cursor:default">`);
  return `${topbar(d.name, '')}${mockbar()}<button class="back" data-act="go" data-val="config">${svg('back')}Volver a Configuración</button>
  <div class="glass panel"><div class="row-between"><div style="display:flex;gap:10px;align-items:center;flex-wrap:wrap">${pill(s[0], s[1])}<span class="hint">${d.win ? 'Promoción de cohorte' : TYPE_LABEL[d.type]} · creado por ${d.by}${d.direct ? '' : ' · aprobado por el director'}</span></div>
    ${d.closed ? '' : `<button class="btn ${isDir() ? 'destructive' : 'outline'}" data-act="dialog" data-val="closeDef:${d.id}">${ctaWord(d.win ? 'Cerrar promoción' : 'Cerrar descuento', 'Proponer cierre')}</button>`}</div>
    <div class="fields">${ro('Aplica a', d.applies)}${ro('Cálculo', d.calc)}${ro('Disponible desde', d.from)}${ro('Disponible hasta', d.until || 'Sin fin')}${ro('Prioridad', d.prio)}${ro('Tope por factura', d.cap || 'Sin tope')}${ro('Alcance', d.scope)}${d.win ? ro('Ventana de inscripción', d.win) : ''}${ro('Cupo', d.quota ? `${d.quota.used} de ${d.quota.total} usados` : 'Sin cupo')}</div>
    ${d.closed ? `<div class="notice neutral"><b>Cerrada el ${d.closed.at} por ${d.closed.by}.</b> Motivo: ${d.closed.reason}</div>` : ''}</div>${devCard()}`;
}

function viewLegajo() {
  const e = ENROLLMENTS[state.enr];
  const tabsL = `<div class="tabs" id="leg-tabs" role="tablist"><span class="slider" id="leg-tabs-s"></span>${['Datos personales', 'Académico', 'Evaluación', 'Financiero'].map((t, i) => `<button role="tab" aria-selected="${i === 3}" data-act="${i === 3 ? 'noop' : 'toast'}" data-val="Esa pestaña no cambia en este diseño">${t}</button>`).join('')}</div>`;
  const matBlock = e.kind !== 'program' ? '' : `<div class="glass panel"><div class="row-between"><h2>Matrícula</h2>${state.matIssued ? pill('success', 'Emitida 2026') : pill('neutral', 'Sin emitir 2026')}</div><div class="sumrow"><span>Matrícula 2026 · ${e.label.split(' · ')[0]}</span><b>${money(320000)}</b></div></div>`;
  let dtable;
  const sts = [...new Set(e.discounts.map(d => DSTATUS[d.status][1]))];
  if (state.data === 'loading') dtable = `<div class="tscroll"><table><tbody>${skeletonRows(3, 6)}</tbody></table></div>`;
  else if (state.data === 'error') dtable = errorBlock();
  else if (state.data === 'empty') dtable = emptyBlock('gift', 'Sin descuentos', 'Esta inscripción no tiene descuentos todavía.');
  else {
    const rows = e.discounts.filter(d => passes('lstatus', DSTATUS[d.status][1]));
    const adv = (d) => d.applied.length ? `${d.applied.length} de ${d.total}` : d.status === 'ACTIVE' && d.applies.startsWith('Matrícula') ? 'Sin emitir' : '—';
    dtable = `<div class="tscroll"><table class="hide-m"><thead><tr><th class="c-pl">Descuento</th><th>Aplica a</th><th class="num">Valor</th><th>Período</th><th>Avance</th><th>${thf('lstatus', 'Estado', sts)}</th><th class="c-pr"></th></tr></thead><tbody>
      ${rows.map(d => { const st = DSTATUS[d.status], o = state.open.has(d.id); return `<tr class="row hover-chev" data-act="dopen" data-val="${d.id}"><td class="c-pl concept"><b>${d.kind}</b><small>${d.by}</small></td><td>${d.applies}</td><td class="num">${d.value}</td><td>${d.range}</td><td>${adv(d)}${d.lost.length ? `<span class="byorder" style="color:var(--warning-ink)">${d.lost.length} meses perdidos</span>` : ''}</td><td>${pill(st[0], st[1])}</td><td class="c-pr"><div class="actions">${d.status === 'ACTIVE' ? `<button class="btn outline xs" data-act="dialog" data-val="revoke:${d.id}">${ctaWord('Revocar', 'Proponer revocar')}</button>` : ''}<button type="button" class="chev" aria-expanded="${o}" aria-label="Ver detalle de ${d.kind}" data-act="dopen" data-val="${d.id}">${svg('chev')}</button></div></td></tr>${o ? detailRow(d) : ''}`; }).join('') || `<tr><td colspan="7">${emptyBlock('filter', 'Ningún descuento coincide', 'Probá con otros filtros.')}</td></tr>`}</tbody></table></div>
      <div class="cardsm">${rows.map(d => { const st = DSTATUS[d.status]; return `<div class="mcard"><div class="top"><div class="concept"><b>${d.kind}</b><small>${d.applies} · ${d.range}</small></div>${pill(st[0], st[1])}</div><div class="bot"><span><b style="color:var(--ink)">${d.value}</b> · ${adv(d)}</span>${d.status === 'ACTIVE' ? `<button class="btn outline xs" data-act="dialog" data-val="revoke:${d.id}">${ctaWord('Revocar', 'Proponer revocar')}</button>` : ''}</div>${d.lost.length ? `<div class="dlost">${d.lost.length} meses perdidos: ${d.lost.join(', ')}</div>` : ''}</div>`; }).join('')}</div>`;
  }
  const prop = (state.proposals || []).map(p => `<div class="alert neutral"><div class="aico">${svg('clock')}</div><div class="atxt"><b>Pendiente del director</b>${p}</div></div>`).join('');
  return `${topbar('Suárez, Valentina', 'Legajo del alumno')}${mockbar()}<button class="back" data-act="toast" data-val="Vuelve al padrón de alumnos">${svg('back')}Volver a Alumnos</button>
  <div class="glass panel"><div class="legajo-head">${pill('success', 'Activo')}<span class="hint">DNI 38.412.907</span></div>${tabsL}
    <div class="enr-select"><label for="enr" style="font-weight:600;font-size:13px">Inscripción</label><div class="select-wrap">${`<select class="select" id="enr" data-enr="1">${opts(Object.entries(ENROLLMENTS).map(([k, x]) => ({ v: k, l: x.label })), state.enr)}</select>`}${svg('chev')}</div></div>
    ${matBlock}
    <div class="stack"><div class="block-title"><div class="row-between" style="gap:8px"><h2 class="section-title">Descuentos</h2>${tip('No se acumulan: en cada cuota se aplica el descuento que deja el menor precio. Si uno pierde ese mes, no se corre al siguiente.')}</div><button class="btn gradient" data-act="go" data-val="grantNew">${svg('plus', 'style="width:16px;height:16px"')}${ctaWord('Otorgar descuento', 'Proponer descuento')}</button></div>
    ${prop}<div class="glass tablecard">${dtable}</div></div></div>${devCard()}`;
}
function detailRow(d) {
  return `<tr class="detail"><td colspan="7"><div class="subd">
   <div><h4>Cuotas con descuento</h4>${d.applied.length ? `<ul>${d.applied.map(a => `<li>${a[0]} · cuota ${a[1]} de ${d.total}</li>`).join('')}</ul>` : '<span class="hint">Todavía no se aplicó a ninguna factura.</span>'}</div>
   <div><h4>Meses perdidos</h4>${d.lost.length ? `<ul>${d.lost.map(a => `<li>${a}</li>`).join('')}</ul><span class="hint">Ese mes ganó otro descuento y no se corre.</span>` : '<span class="hint">Ninguno.</span>'}</div>
   <div><h4>Otorgado</h4><span style="font-size:13px">${d.by}</span>${d.revoked ? `<div class="hint" style="margin-top:6px">${d.revoked}</div>` : ''}</div></div></td></tr>`;
}
function grantEffect(g, e) {
  const val = parseFloat(g.value), lines = [];
  const ml = (v) => (monthOpts.find(m => m.v === v) || {}).l || v;
  if (g.applies === 'Cuota mensual') {
    lines.push(['success', `Rige desde la cuota de <b>${ml(g.from)}</b> hasta <b>${ml(g.to)}</b>. Las cuotas ya emitidas no cambian.`]);
    if (val > 0) { const off = g.calcKind === 'pct' ? e.price * Math.min(val, 100) / 100 : val; lines.push(['success', `Estimado: <b>−${money(Math.min(off, e.price))}</b> por cuota sobre ${money(e.price)}.`]); }
    lines.push(['warning', `Si en un mes otro descuento ahorra más, ese mes se pierde y no se corre.`]);
  } else if (g.applies === 'Matrícula') {
    lines.push(['success', `Solo la <b>primera matrícula ${g.year}</b> que se emita lleva el descuento. La segunda paga completa.`]);
    lines.push(['warning', `Si otro descuento gana esa matrícula, este no se usa ese año.`]);
  } else lines.push(['success', `Rige para <b>${g.applies.toLowerCase()}</b> del período <b>${ml(g.from)}</b>.`]);
  return lines;
}
function validateGrant(g) {
  const v = [], n = parseFloat(g.value);
  if (!(n > 0)) v.push({ field: 'value', msg: 'El porcentaje o el monto debe ser mayor a cero.' });
  else if (g.calcKind === 'pct' && n > 100) v.push({ field: 'value', msg: 'El porcentaje va de 0 a 100.' });
  if (g.cap !== '' && !(parseFloat(g.cap) > 0)) v.push({ field: 'cap', msg: 'El tope por factura debe ser mayor a cero.' });
  if (!g.reason.trim() || g.reason.length > 450) v.push({ field: 'reason', msg: 'El motivo es obligatorio y admite hasta 450 caracteres.' });
  if (g.applies === 'Cuota mensual' && g.to < g.from) v.push({ field: 'to', msg: 'La cuota final no puede ser anterior a la inicial.' });
  return v;
}
const ge = (f) => (state.gViol.find(x => x.field === f) || {}).msg || '';

function viewGrant() {
  const g = state.g, e = ENROLLMENTS[state.enr], isBeca = g.type === 'SCHOLARSHIP', mat = g.applies === 'Matrícula', monthly = g.applies === 'Cuota mensual';
  const crossViol = state.gViol.filter(x => !x.field);
  const appliesList = isBeca ? ['Cuota mensual'] : APPLIES;
  return `${topbar(ctaWord('Otorgar descuento', 'Proponer descuento'), 'Suárez, Valentina · ' + e.label)}${mockbar()}<button class="back" data-act="go" data-val="legajo">${svg('back')}Volver al legajo</button>
  <div class="grid-aside"><form class="glass panel" novalidate>
    ${fld('Inscripción', `<input class="input" value="${esc(e.label)}" readonly style="cursor:default">`)}
    ${fld('Tipo', `<div class="radio-row"><label><input type="radio" name="gtype" data-g="type" value="INDIVIDUAL" ${!isBeca ? 'checked' : ''}> Descuento individual</label><label style="${state.annual ? 'opacity:.55;cursor:not-allowed' : ''}"><input type="radio" name="gtype" data-g="type" value="SCHOLARSHIP" ${isBeca ? 'checked' : ''} ${state.annual ? 'disabled' : ''}> Beca</label></div>`, '', state.annual ? 'Con el pago anual confirmado no se puede otorgar una beca este año lectivo.' : isBeca ? 'Solo cuotas mensuales, por un rango de meses.' : 'Para cualquier factura salvo recargos.')}
    <div class="fields">
      ${isBeca ? fld('Beca del catálogo', sel('defId', DEFS.filter(d => d.type === 'SCHOLARSHIP' && !d.closed).map(d => ({ v: String(d.id), l: d.name })), g.defId, 'g')) : ''}
      ${fld('Aplica a', sel('applies', appliesList, g.applies, 'g', isBeca))}
      ${fld('Cálculo', `<div class="radio-row"><label><input type="radio" name="gcalc" data-g="calcKind" value="pct" ${g.calcKind === 'pct' ? 'checked' : ''}> Porcentaje</label><label><input type="radio" name="gcalc" data-g="calcKind" value="fixed" ${g.calcKind === 'fixed' ? 'checked' : ''}> Monto fijo</label></div>`)}
      ${fld(g.calcKind === 'pct' ? 'Porcentaje' : 'Monto', inp('value', g.value, 'g', 'number', 'min="0" step="any" inputmode="decimal"', !!ge('value')), ge('value'))}
      ${mat ? fld('Año lectivo', sel('year', [{ v: '2026', l: state.matIssued ? '2026 (matrícula ya emitida)' : '2026' }, { v: '2027', l: '2027' }], g.year, 'g', false, (v) => v === '2026' && state.matIssued), '', state.matIssued ? 'La matrícula 2026 ya se emitió: el descuento solo puede ser para 2027.' : '')
        : fld(monthly ? 'Desde la cuota' : 'Período', sel('from', monthOpts, g.from, 'g'), '', 'Empieza en la próxima cuota a emitir: no hay meses anteriores.')}
      ${monthly ? fld('Hasta la cuota', sel('to', monthOpts.filter(m => m.v >= g.from), g.to, 'g'), ge('to')) : ''}
      ${fld('Tope por factura (opcional)', inp('cap', g.cap, 'g', 'number', 'min="0" step="any" placeholder="Sin tope"', !!ge('cap')), ge('cap'))}
      ${fld('Motivo', `<textarea class="textarea ${ge('reason') ? 'bad' : ''}" id="g-reason" data-g="reason" maxlength="450" rows="3" placeholder="Por qué se otorga">${esc(g.reason)}</textarea>`, ge('reason'), '', true)}
    </div>
    ${crossViol.length ? `<ul class="violations" role="alert">${crossViol.map(c => `<li>${c.msg}<span class="vcode">${c.code || ''}</span></li>`).join('')}</ul>` : ''}
    <div class="row-between" style="justify-content:flex-end"><button type="button" class="btn outline" data-act="go" data-val="legajo">Cancelar</button><button type="button" class="btn gradient" data-act="submitgrant">${ctaWord('Otorgar descuento', 'Enviar al director')}</button></div>
  </form>
  <aside class="stack"><div class="glass panel"><div class="row-between" style="gap:8px"><h2>Qué pasa</h2>${tip('Estimado con el precio actual. La cuota real puede variar si cambia el precio o si otro descuento gana ese mes.')}</div><div class="outcome" id="outcome">${grantEffect(g, e).map(l => `<div class="ln"><i class="${l[0]}"></i><span>${l[1]}</span></div>`).join('')}</div></div>
  ${isDir() ? '' : `<div class="notice neutral">Queda pendiente hasta que el director lo apruebe. Si nadie decide antes del primer día del período de inicio, la propuesta vence.</div>`}</aside></div>${devCard()}`;
}

function devCard() {
  const rows = [
    ['Descuentos', 'GET /discount-definitions (filtros type y status)', 'Admin, Director', 'Descuentos = tipos BECA y PAGO ANUAL. Promociones = type COHORT_PROMOTION; el filtro status ACTIVE/CLOSED ya resuelve el listado de cerradas. Los estados que se muestran (Próxima, Abierta, Cupo completo, Inscripción cerrada, Finalizada) se derivan de ventana, cupo y vigencia: <span class="gap">pedir que los derive el servidor</span> con su fecha de corte, no el reloj del navegador.'],
    ['Descuentos y promociones', 'POST /discount-definitions · /validation · /{id}/closure', 'Admin (202, pedido pendiente), Director (201, directo)', 'Un solo flujo de alta para ambos, con cupo, cohorte, ventana, prioridad y vigencia. Un 202 no aparece en el listado. <span class="gap">Endpoint a crear</span>: "mis pedidos pendientes" del administrativo.'],
    ['Legajo', 'GET · POST /program-enrollments/{id}/student-discounts (y /course-enrollments)', 'Admin, Director', '<span class="gap">Endpoint a crear</span>: listado por alumno (hoy inscripción por inscripción) y listado global por estado.'],
    ['Legajo', 'POST /student-discounts/{id}/revocation', 'Admin (202, vence a fin de mes), Director (201)', '<span class="gap">Endpoint a crear</span>: vista previa del impacto y validación previa del otorgamiento (solo existe /validation para definiciones).'],
    ['Promociones', 'GET /reports/billing/promotions/lost-benefits', 'Admin, Director', 'Sin filtros ni paginación.'],
    ['Deprecado', '/courses|programs/{id}/promotions · /promotions/{id}/close · GET /promotions', '—', 'Contrato legacy: esta pantalla no lo usa. Una promoción con varios cargos pasa a ser varias definiciones (una por cargo): <span class="gap">decisión abierta</span> porque un alumno solo puede tener una promoción de cohorte (D-386).']
  ];
  return `<details class="glass devcard" open><summary>Endpoints que consume esta pantalla y quién puede usarlos</summary><div class="tscroll"><table style="min-width:640px"><thead><tr><th>Pantalla</th><th>Endpoint</th><th>Rol</th><th>Nota</th></tr></thead><tbody>${rows.map(r => `<tr>${r.map(c => `<td>${c}</td>`).join('')}</tr>`).join('')}</tbody></table></div></details>`;
}

function dialogHtml() {
  const [kind, id] = state.dialog.split(':');
  const cfg = {
    closeDef: () => { const d = DEFS.find(x => x.id == id), pr = d.type === 'COHORT_PROMOTION', n = pr ? 'promoción' : 'descuento', art = pr ? 'la' : 'el'; return { t: isDir() ? `Cerrar "${d.name}"` : `Proponer cerrar "${d.name}"`, b: isDir() ? `Deja de ofrecerse desde hoy. Los alumnos que ya ${pr ? 'la' : 'lo'} obtuvieron ${pr ? 'la' : 'lo'} conservan. No se puede reabrir.` : `El director decide. Mientras tanto ${art} ${n} sigue ${pr ? 'abierta' : 'vigente'}.`, c: isDir() ? `Cerrar ${n}` : 'Enviar al director' }; },
    revoke: () => { const d = ENROLLMENTS[state.enr].discounts.find(x => x.id == id); return { t: isDir() ? `Revocar ${d.kind.toLowerCase()} de ${d.value}` : `Proponer revocar ${d.kind.toLowerCase()} de ${d.value}`, b: isDir() ? 'Deja de aplicarse desde la próxima cuota a emitir (noviembre 2026). Las cuotas ya emitidas no cambian y no se devuelve dinero. No se puede deshacer.' : 'El director decide. Si nadie lo decide antes de fin de mes, la propuesta vence y el descuento sigue vigente.', c: isDir() ? 'Revocar descuento' : 'Enviar al director' }; }
  }[kind]();
  return `<div class="dlg-bg" data-dlg="bg"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dt"><h3 id="dt">${cfg.t}</h3><div style="font-size:13px;color:var(--ink-soft)">${cfg.b}</div><div class="field"><label for="dlg-reason">Motivo</label><textarea class="textarea" id="dlg-reason" maxlength="450" placeholder="Qué lo motiva (hasta 450 caracteres)"></textarea><small id="dlg-err" style="color:var(--danger)"></small></div><div class="dfoot"><button class="btn outline" data-dlg="cancel">Cancelar</button><button class="btn ${isDir() ? 'destructive' : 'primary'}" data-dlg="ok" data-reason="1">${cfg.c}</button></div></div></div>`;
}

function toast(msg, tone = 'success') {
  document.querySelectorAll('.toast').forEach(t => t.remove());
  const el = document.createElement('div'); el.className = 'toast'; el.setAttribute('role', 'status');
  el.innerHTML = (tone === 'error' ? svg('x', 'style="color:var(--danger)"') : svg('check')) + `<span>${msg}</span>`;
  document.body.appendChild(el); setTimeout(() => el.remove(), 3800);
}

function render() {
  $('#sidebar').innerHTML = renderSidebar();
  const v = state.view;
  $('#main').innerHTML = v === 'config' ? viewConfig() : v === 'defNew' ? viewDefNew() : v === 'defDetail' ? viewDefDetail() : v === 'legajo' ? viewLegajo() : v === 'grantNew' ? viewGrant() : viewGrant();
  $('#overlay').innerHTML = (state.drawer ? `<div class="drawer-bg" data-act="drawer"></div><aside class="drawer">${renderSidebar()}</aside>` : '') + (state.dialog ? dialogHtml() : '');
  requestAnimationFrame(moveSliders);
}
function go(view) {
  if (view === 'promoNew') { state.mode = 'promo'; view = 'defNew'; } else if (view === 'defNew') state.mode = 'discount';
  state.view = view; state.fopen = null; state.showErrors = false;
  if (view === 'defNew') { state.f = state.mode === 'promo' ? defaultPromoDef() : defaultDef(); state.violations = validateDef(state.f); state.vstate = 'ok'; }
  if (view === 'grantNew') { state.g = defaultGrant(); state.gViol = []; }
  if (view === 'config' || view === 'legajo') state.drawer = false;
  render(); window.scrollTo(0, 0);
}
function setF(name, val) {
  const f = state.f; f[name] = val;
  if (name === 'type') {
    f.applies = val === 'SCHOLARSHIP' ? 'Cuota mensual' : val === 'ANNUAL_UPFRONT' ? 'Pago anual' : (f.applies === 'Pago anual' ? 'Cuota mensual' : f.applies);
  }
  if (name === 'scopeKind') { f.scopeId = OFFERS[val][0]; f.cohort = 'Todas las cohortes'; }
  if (name === 'scopeId') f.cohort = 'Todas las cohortes';
  scheduleValidate();
}
let vtimer = null;
function scheduleValidate() {
  state.vstate = 'loading'; refreshSide();
  clearTimeout(vtimer);
  vtimer = setTimeout(() => { state.violations = validateDef(state.f); state.vstate = state.violations.length ? 'bad' : 'ok'; renderKeepFocus(); }, 450);
}
function renderKeepFocus() {
  const el = document.activeElement, id = el && el.id, pos = el && el.selectionStart;
  render();
  if (id) { const n = document.getElementById(id); if (n) { n.focus(); try { if (pos != null) n.setSelectionRange(pos, pos); } catch (_) {} } }
}
function setG(name, val) {
  const g = state.g; g[name] = val;
  if (name === 'type') { if (val === 'SCHOLARSHIP') g.applies = 'Cuota mensual'; }
  if (name === 'from' && g.to < val) g.to = val;
}
document.addEventListener('input', (e) => {
  const t = e.target;
  if (t.matches('input[type=text],input[type=number],input[type=date],textarea')) {
    if (t.dataset.f) { setF(t.dataset.f, t.value); refreshSide(); }
    else if (t.dataset.g) { setG(t.dataset.g, t.value); const o = $('#outcome'); if (o) o.innerHTML = grantEffect(state.g, ENROLLMENTS[state.enr]).map(l => `<div class="ln"><i class="${l[0]}"></i><span>${l[1]}</span></div>`).join(''); }
  }
});
document.addEventListener('change', (e) => {
  const t = e.target;
  if (t.dataset.enr) { state.enr = t.value; state.open = new Set(); return render(); }
  if (t.dataset.fall) { state.filters[t.dataset.fall] = t.checked ? null : new Set(); return render(); }
  if (t.dataset.fkey) {
    const k = t.dataset.fkey, e = ENROLLMENTS[state.enr];
    const coh = DEFS.filter(d => d.type === 'COHORT_PROMOTION'), nonc = DEFS.filter(d => d.type !== 'COHORT_PROMOTION');
    const all = k === 'papplies' ? [...new Set(coh.map(d => d.applies))] : k === 'pstatus' ? [...new Set(coh.map(d => promoStatus(d)[1]))] : k === 'type' ? [...new Set(nonc.map(d => TYPE_LABEL[d.type]))] : k === 'applies' ? [...new Set(nonc.map(d => d.applies))] : k === 'lstatus' ? [...new Set(e.discounts.map(d => DSTATUS[d.status][1]))] : k === 'lpromo' ? [...new Set(LOST.map(r => r.promo))] : [...new Set(nonc.map(d => defStatus(d)[1]))];
    const cur = new Set(state.filters[t.dataset.fkey] || all);
    t.checked ? cur.add(t.dataset.fval) : cur.delete(t.dataset.fval);
    state.filters[t.dataset.fkey] = cur.size === all.length ? null : cur; return render();
  }
  if (!(t.tagName === 'SELECT' || t.type === 'radio')) return;
  if (t.dataset.f) { setF(t.dataset.f, t.value); render(); }
  else if (t.dataset.g) { setG(t.dataset.g, t.value); render(); }
});
document.addEventListener('click', (e) => {
  const nav = e.target.closest('[data-nav]');
  if (nav) { const id = nav.dataset.nav; state.drawer = false; if (id === 'configuracion') return go('config'); if (id === 'alumnos') return go('legajo'); render(); return toast('Esa pantalla no cambia en este diseño'); }
  const tabEl = e.target.closest('[data-tab]'); if (tabEl) { state.tab = tabEl.dataset.tab; state.fopen = null; return render(); }
  const mpst = e.target.closest('[data-mpst]'); if (mpst) { state.filters.pstatus = mpst.dataset.mpst === 'all' ? null : new Set([mpst.dataset.mpst]); return render(); }
  const mst = e.target.closest('[data-mst]'); if (mst) { state.filters.status = mst.dataset.mst === 'all' ? null : new Set([mst.dataset.mst]); return render(); }
  const dl = e.target.closest('[data-dlg]');
  if (dl) return dialogAction(dl, e);
  const a = e.target.closest('[data-act]');
  if (!a) { if (state.fopen && !e.target.closest('.fpop')) { state.fopen = null; render(); } return; }
  const act = a.dataset.act, val = a.dataset.val;
  if (act === 'noop') return;
  if (act === 'theme') { document.documentElement.dataset.theme = isDark() ? 'light' : 'dark'; return render(); }
  if (act === 'burger' || act === 'drawer') { state.drawer = !state.drawer; return render(); }
  if (act === 'role') { state.role = val; return render(); }
  if (act === 'data') { state.data = val; return render(); }
  if (act === 'mat') { state.matIssued = !state.matIssued; return render(); }
  if (act === 'annual') { state.annual = !state.annual; if (state.annual && state.g && state.g.type === 'SCHOLARSHIP') state.g.type = 'INDIVIDUAL'; return render(); }
  if (act === 'breakdef') { state.f = brokenDef(); state.violations = validateDef(state.f); state.vstate = 'bad'; return render(); }
  if (act === 'go') return go(val);
  if (act === 'toast') return toast(val);
  if (act === 'fopen') { state.fopen = state.fopen === val ? null : val; return render(); }
  if (act === 'clearf') { state.filters = { type: null, applies: null, status: null, lstatus: null, lpromo: null, papplies: null, pstatus: null }; return render(); }
  if (act === 'defopen') { state.selDef = +val; return go('defDetail'); }
  if (act === 'dopen') { const id = +val; state.open.has(id) ? state.open.delete(id) : state.open.add(id); return render(); }
  if (act === 'dialog') { state.dialog = val; return render(); }
  if (act === 'lostall') { state.lostAll = !state.lostAll; return render(); }
  if (act === 'submitdef') {
    state.violations = validateDef(state.f);
    if (state.violations.length) { state.vstate = 'bad'; render(); return toast('Revisá los campos marcados', 'error'); }
    const f = state.f;
    if (isDir()) {
      DEFS.unshift({ id: 99, name: f.name, type: f.type, applies: f.applies, calc: f.type === 'SCHOLARSHIP' ? 'Lo fija cada otorgamiento' : (f.calcKind === 'pct' ? f.value + ' %' : money(+f.value) + ' fijo') + (f.cuotas && f.applies === 'Cuota mensual' && f.type === 'COHORT_PROMOTION' ? ' · ' + f.cuotas + ' cuotas' : ''), from: f.from.split('-').reverse().join('/'), until: f.until ? f.until.split('-').reverse().join('/') : null, prio: +f.prio, cap: f.cap ? money(+f.cap) : null, scope: f.type === 'COHORT_PROMOTION' ? (f.scopeKind === 'program' && f.cohort !== 'Todas las cohortes' ? f.scopeId + ' · ' + f.cohort : f.scopeId) : 'Toda la institución', win: f.type === 'COHORT_PROMOTION' ? f.winFrom.split('-').reverse().join('/') + ' – ' + f.winTo.split('-').reverse().join('/') : undefined, quota: f.type === 'COHORT_PROMOTION' ? { used: 0, total: +f.quota } : null, by: ROLE_NAME.director, direct: true });
      toast(state.mode === 'promo' ? 'Promoción creada' : 'Descuento creado'); state.tab = state.mode === 'promo' ? 'promos' : 'discounts'; return go('config');
    }
    state.pending++; state.pendingDefs.push({ kind: state.mode, name: f.name, applies: f.applies, calc: f.type === 'SCHOLARSHIP' ? 'Lo fija cada otorgamiento' : (f.calcKind === 'pct' ? f.value + ' %' : money(+f.value) + ' fijo'), scope: f.type === 'COHORT_PROMOTION' ? f.scopeId : null, win: f.winFrom ? f.winFrom.split('-').reverse().join('/') + ' – ' + f.winTo.split('-').reverse().join('/') : null, quota: f.quota ? '0 de ' + f.quota : null }); toast('Enviado al director para aprobación'); state.tab = state.mode === 'promo' ? 'promos' : 'discounts'; return go('config');
  }
  if (act === 'submitgrant') {
    const g = state.g, v = validateGrant(g);
    if (g.type === 'SCHOLARSHIP' && g.from <= '2026-12') v.push({ field: null, code: 'STUDENT_DISCOUNT_OVERLAP', msg: 'Ya hay una beca vigente de marzo a diciembre de 2026 sobre esta inscripción: los rangos de meses no pueden superponerse.' });
    state.gViol = v;
    if (v.length) { render(); return toast('Revisá los campos marcados', 'error'); }
    const e = ENROLLMENTS[state.enr], mat = g.applies === 'Matrícula';
    const value = g.calcKind === 'pct' ? g.value + ' %' : money(+g.value);
    if (isDir()) {
      e.discounts.unshift({ id: 300 + e.discounts.length, kind: g.type === 'SCHOLARSHIP' ? 'Beca' : 'Descuento individual', applies: mat ? 'Matrícula ' + g.year : g.applies, value, pct: g.calcKind === 'pct' ? +g.value : undefined, range: mat ? 'Año lectivo ' + g.year : g.applies === 'Cuota mensual' ? 'desde ' + monthOpts.find(m => m.v === g.from).l : monthOpts.find(m => m.v === g.from).l, total: 1, status: 'ACTIVE', applied: [], lost: [], by: ROLE_NAME.director + ' · hoy' });
      toast('Descuento otorgado');
    } else {
      state.pending++; (state.proposals = state.proposals || []).push(`${g.type === 'SCHOLARSHIP' ? 'Beca' : 'Descuento individual'} de ${value} sobre ${mat ? 'matrícula ' + g.year : g.applies.toLowerCase()}.`);
      toast('Enviado al director para aprobación');
    }
    return go('legajo');
  }
});
function dialogAction(el, e) {
  const k = el.dataset.dlg;
  if (k === 'bg' && e.target !== el) return;
  if (k === 'cancel' || k === 'bg') { state.dialog = null; return render(); }
  const [kind, id] = state.dialog.split(':');
  if (el.dataset.reason) {
    const r = $('#dlg-reason').value.trim();
    if (!r) { $('#dlg-err').textContent = 'El motivo es obligatorio.'; return; }
    if (kind === 'closeDef') {
      const d = DEFS.find(x => x.id == id);
      if (isDir()) { d.closed = { reason: r, by: ROLE_NAME.director, at: '24/10/2026' }; toast(d.type === 'COHORT_PROMOTION' ? 'Promoción cerrada' : 'Descuento cerrado'); } else { state.pending++; toast('Pedido de cierre enviado al director'); }
      state.dialog = null; return state.view === 'defDetail' ? go('config') : render();
    }
    if (kind === 'revoke') {
      const d = ENROLLMENTS[state.enr].discounts.find(x => x.id == id);
      if (isDir()) { d.status = 'REVOKED'; d.revoked = 'Rige hasta oct 2026. Motivo: ' + r; toast('Descuento revocado desde noviembre 2026'); }
      else { state.pending++; (state.proposals = state.proposals || []).push(`Revocar ${d.kind.toLowerCase()} de ${d.value}.`); toast('Pedido de revocación enviado al director'); }
      state.dialog = null; return render();
    }
  }
  state.dialog = null; render();
}
document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && state.dialog) { state.dialog = null; render(); } });
window.addEventListener('resize', moveSliders);
document.addEventListener('click', (e) => { if (e.target.id === 'burger' || e.target.closest('#burger')) { state.drawer = true; render(); } });
render();

document.addEventListener('click', (e) => {
  const t = e.target.closest('.tip');
  document.querySelectorAll('.tip.open').forEach(x => { if (x !== t) x.classList.remove('open'); });
  if (t) t.classList.toggle('open');
});
if (document.fonts && document.fonts.ready) document.fonts.ready.then(moveSliders);
</script>

```
