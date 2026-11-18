---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Administrativo / Director · Facturación
rol: Administrativo, Director
archivo original: Facturacion-Contracargo-y-Revocacion.html
artifact: https://claude.ai/artifact/MbUApGzuTas1MNo1PvEx9u
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Administrativo · Facturación — Contracargo y revocación de pagos

Fase V2-04c2 (billing). Desde la ficha de Facturación del alumno, el staff registra un contracargo, lo revierte, o (solo el director) revoca la aprobación de una transferencia. Extiende `AdministrativoFacturacion.jsx`: card nueva "Pagos del alumno" debajo de las inscripciones, con un menú de acciones por fila y un Dialog por acción.

## Qué muestra
- Tabla de pagos (Fecha ordenable, Método, Monto con "Devuelto" debajo, Estado con filtro estilo Excel) y menú por fila agrupado en "Movimiento del banco" (registrar / revertir contracargo) y "Corrección interna" (revocar aprobación, solo director y solo transferencias).
- Dialog con bloque de identidad del pago, campos (fecha y referencia del banco; motivo en la revocación), vista previa del impacto (facturas que se reabren con antes/después, recargos por mora repuestos, fecha de vigencia), callout de irreversibilidad y botón de confirmar deshabilitado hasta que cargue la vista previa.
- Bloqueo por `PAYMENT_HAS_PENDING_REFUND`: lista las partes de reembolso pendientes con monto y fecha y ofrece "Ir a reembolsos". También `PAYMENT_ALREADY_REFUNDED`.
- Resultados simulables desde el "Panel de diseño" (esquina inferior izquierda): éxito inmediato, 202 pendiente de autorización, y los 409/400. Éxito = toast con conteo + fila y cuotas actualizadas.
- Responsive: tabla a cards por fila bajo 720px, sidebar a drawer bajo 1024px. Claro/oscuro con el switch.

## Roles (verificado en `PaymentReversalController`)
| Acción | Endpoint | Rol |
|---|---|---|
| Registrar contracargo | `POST /payments/{id}/chargebacks` | ADMINISTRATIVO, DIRECTOR |
| Revertir contracargo | `POST /chargebacks/{id}/reversal` | ADMINISTRATIVO, DIRECTOR |
| Revocar aprobación | `POST /payments/{id}/approval-revocation` | DIRECTOR |

## Componentes a usar
- `PageContainer`, `Tabs` segmented, `GlassCard`, `Button` (`gradient` único: "Cobrar en efectivo"; `destructive` para confirmar contracargo y revocación; `outline`), `StatusPill`, `Skeleton`, `EmptyState`, `toast` (sonner), `Dialog` (único Dialog por acción irreversible), `Input` (readOnly para el monto), `Textarea`, `Label`, `Table` de `ui/table`.
- Filtro Excel de Estado: patrón de `EstadoColumnFilter` (hoy en `components/alumno/`, subirlo a shared porque lo usarían dos dominios).
- **Componente nuevo: `ui/dropdown-menu`** (`npx shadcn add dropdown-menu`) para el menú por fila: flechas, foco, `disabled` real y colisión. No existe hoy.
- **Componente nuevo: card "Pagos del alumno"** (feature billing) y bloque de vista previa de impacto.
- Fecha: `Input type="date"` con `min` = fecha del pago y `max` = hoy; no hay date picker en el catálogo.
- `@tanstack/react-table` no está instalado en `package.json`: el mockup usa `ui/table` plano. Ver preguntas.

## Endpoints que consume
Existentes (leídos en el backend):
- `GET /students/{id}/payments` (id, monto, aprobado, devuelto, estado, pasarela, método, fecha).
- `GET /students/{id}/refunds` (PR #310, develop) para las partes de reembolso por `paymentId` y estado `REQUESTED`/`APPROVED`.
- `POST /payments/{id}/chargebacks` (body `amount`, `chargedBackOn`, `reference`; responde 201 con `paymentId`, `chargebackId`, `paymentStatus`, `reopenedInvoiceIds`, `settledInvoiceIds`).
- `POST /chargebacks/{id}/reversal` (200), `POST /payments/{id}/approval-revocation` (200, body `reason`).
- Errores: 400 `CHARGEBACK_REFERENCE_INVALID`, `CHARGEBACK_DATE_INVALID`, `PAYMENT_REJECTION_REASON_REQUIRED/TOO_LONG`; 404 `PAYMENT_NOT_FOUND`, `CHARGEBACK_NOT_FOUND`; 409 `ILLEGAL_PAYMENT_STATUS_TRANSITION`, `CHARGEBACK_MUST_BE_FOR_THE_FULL_AMOUNT`, `PAYMENT_ALREADY_REFUNDED`, `INSUFFICIENT_ACCOUNT_CREDIT`, `CHARGEBACK_ALREADY_REVERSED`.

Faltantes (marcados en el mockup):
- **Endpoint de vista previa del impacto (a crear)** para contracargo, revocación y reversión: facturas que se reabren/saldan con estado nuevo, recargos repuestos (días e importe), crédito reimputado y bloqueos anticipables.
- **`PAYMENT_HAS_PENDING_REFUND` (409)**: decidido el 24-oct, no existe en `backend/src/main` al día de hoy.
- **Campos en `GET /students/{id}/payments`**: `chargebackId` (+ fecha y referencia del contracargo) y cantidad/estado de reembolsos pendientes, para no cruzar con la lista de reembolsos.
- **202 en reversiones**: `PaymentReversalController` solo devuelve 201/200; el 202 existe únicamente en reembolsos y cancelación de cuotas.

## Revisión ux-advisor
Primera pasada (antes de construir). Incorporado:
- Card "Pagos" como única superficie con acciones; ubicación en Estado de cuenta (no tercera pestaña).
- Menú agrupado por naturaleza (movimiento del banco vs corrección interna) y verbos explícitos.
- Revocar oculto al administrativo (rol permanente) con una sola nota al pie; deshabilitado con motivo visible solo por estado del pago. Motivo como texto del ítem, no solo tooltip.
- Bloque de identidad del pago en el Dialog; "aprobada por X el día Y" en la revocación.
- Confirmar deshabilitado hasta que cargue la vista previa; toast con conteo en vez de triple feedback; columna Devuelto fusionada en Monto; solo filtro de Estado.
- Pills: Contracargado y Rechazado en `danger`; el 202 como `warning`.
Descartado: Dialog de dos pasos (la vista previa cabe en pocas filas; pasar a ruta dedicada si supera ~8 líneas); tipear la referencia para confirmar (queda como pregunta de umbral de monto); instalar `@tanstack/react-table` solo para ~10 filas (pregunta).

Segunda pasada (mockup terminado). Incorporado: botón de confirmar `gradient` en la reversión (acción de recuperación, no destructiva); footer del Dialog pegajoso en móvil; un solo pill de estado con las banderas como línea secundaria; ícono de candado y texto distinto para el bloqueo navegable por reembolsos; reglas de negocio como línea visible (no tooltip) por falta de hover en touch; fecha del banco declarada informativa; referencia del banco en el toast; filtro "Reembolsado" eliminado (no coincide con el modelo); cabecera de tabla con fondo.
Pendiente / no resuelto en el mockup:
- Duplicación con `InvoiceDetail` (que ya lista los pagos de cada cuota): el advisor recomienda sacar `PaymentBlock` del detalle de cuota y dejar solo un enlace "ver en Pagos". El mockup no lo decide; la tabla de cuotas se dibuja sin chevron de expansión por simplicidad, no porque se quite la función.
- Vista previa vs fecha del contracargo: si el endpoint recibe `chargebackDate`, la vista previa debe recalcularse; si no, vale la línea informativa actual.
- Usar `ui/dialog` de Radix en la implementación (el mockup arma scrim y foco a mano).
- "Pendiente de autorización" sin salida (no enlaza a la solicitud); sacarlo si el 202 queda fuera de alcance.
- El estado `result` del Dialog quedó como código muerto en el HTML (el feedback es toast); no copiar.
- Referencia del banco: trim y largo mínimo a definir.

## Preguntas abiertas para Gabriel
1. ¿Qué pantalla de reembolsos existe o se va a diseñar? Hoy no hay UI de reembolsos en `frontend/src`; el botón "Ir a reembolsos" no tiene destino.
2. ¿El 202 (pendiente de autorización) entra en esta fase? El backend de reversiones no lo devuelve; si entra hay un sexto estado de pago.
3. ¿`@tanstack/react-table` + filtros Excel reales, o `ui/table` plano con el patrón de `EstadoColumnFilter`? ¿Y `dropdown-menu` de shadcn?
4. ¿Los pagos se ven solo en la card nueva (y `InvoiceDetail` enlaza) o en ambos lugares?
5. ¿Hay un umbral de monto que justifique fricción extra (tipear la referencia) en el contracargo?
6. D-417 habla de "ND en revisión rechaza toda la cancelación" con código `LATE_FEE_UNDER_PAYMENT_REVIEW`: ¿aplica también a contracargo y revocación, con ese código? En `docs/billing/decision-registry.md` del repo D-417 a D-424 no figuran (solo en el Registro de Obsidian); el mockup lo muestra como error 409 con código a confirmar.
7. ¿La referencia del banco es obligatoria siempre o depende de la pasarela (`ChargebackReferenceRequiredPolicy`)? ¿Largo máximo del motivo de la revocación?
8. Reversión del contracargo: el backend reimputa el crédito a las cuotas más antiguas abiertas (puede saldar otras cuotas, no necesariamente la original). ¿Se acepta ese comportamiento tal cual en la vista previa?

## Código fuente
Ver `html/Administrativo · Facturación — Contracargo y revocación de pagos.html` y el Artifact.

```html
<title>Contracargo y revocación de pagos</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@500;600;700&display=swap">
<style>
/* Layout: sidebar 232px + contenido; ficha de pagos del alumno con tabla y un único Dialog por acción irreversible. Tokens literales de frontend/src/theme/tokens.css */
:root {
  --bg1: oklch(88% 0.02 240); --bg2: oklch(83% 0.035 255); --bg3: oklch(85% 0.035 200);
  --surface: oklch(96% 0.006 240 / 0.7); --border: oklch(80% 0.02 240 / 0.65);
  --ink: oklch(22% 0.035 260); --ink-soft: oklch(40% 0.03 260); --ink-faint: oklch(55% 0.025 260);
  --accent: oklch(46% 0.16 225); --accent-2: oklch(48% 0.15 292); --accent-soft: oklch(87% 0.05 225);
  --success: oklch(58% 0.13 155); --success-bg: oklch(88% 0.06 155);
  --warning: oklch(66% 0.15 78); --warning-bg: oklch(89% 0.07 78); --warning-ink: oklch(40% 0.1 78);
  --success-ink: oklch(36% 0.09 155);
  --danger: oklch(56% 0.17 25); --danger-bg: oklch(88% 0.07 25);
  --neutral-bg: oklch(87% 0.014 260); --neutral-ink: oklch(40% 0.01 260);
  --dialog-bg: oklch(97% 0.004 245); --shimmer-hi: oklch(99% 0.01 240 / 0.9);
  --shadow: 0 1px 0 oklch(100% 0 0 / 0.5) inset, 0 10px 30px -14px oklch(30% 0.05 260 / 0.35);
  --font-display: 'Sora', system-ui, sans-serif; --font-text: 'Manrope', system-ui, sans-serif;
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme='light']) {
    --bg1: oklch(20% 0.025 260); --bg2: oklch(16% 0.03 270); --bg3: oklch(18% 0.03 245);
    --surface: oklch(26% 0.02 260 / 0.55); --border: oklch(38% 0.02 260 / 0.55);
    --ink: oklch(95% 0.01 260); --ink-soft: oklch(80% 0.015 260); --ink-faint: oklch(60% 0.02 260);
    --accent: oklch(74% 0.13 225); --accent-2: oklch(76% 0.12 292); --accent-soft: oklch(30% 0.06 225);
    --success: oklch(70% 0.14 155); --success-bg: oklch(28% 0.06 155);
    --warning: oklch(76% 0.15 78); --warning-bg: oklch(30% 0.07 78); --warning-ink: oklch(82% 0.13 78);
    --success-ink: oklch(80% 0.14 155);
    --danger: oklch(70% 0.17 25); --danger-bg: oklch(30% 0.08 25);
    --neutral-bg: oklch(30% 0.012 260); --neutral-ink: oklch(78% 0.01 260);
    --shimmer-hi: oklch(50% 0.02 260 / 0.9); --dialog-bg: oklch(24% 0.022 260);
    --shadow: 0 1px 0 oklch(100% 0 0 / 0.06) inset, 0 10px 30px -14px oklch(0% 0 0 / 0.6);
    color-scheme: dark;
  }
}
:root[data-theme='dark'] {
  --bg1: oklch(20% 0.025 260); --bg2: oklch(16% 0.03 270); --bg3: oklch(18% 0.03 245);
  --surface: oklch(26% 0.02 260 / 0.55); --border: oklch(38% 0.02 260 / 0.55);
  --ink: oklch(95% 0.01 260); --ink-soft: oklch(80% 0.015 260); --ink-faint: oklch(60% 0.02 260);
  --accent: oklch(74% 0.13 225); --accent-2: oklch(76% 0.12 292); --accent-soft: oklch(30% 0.06 225);
  --success: oklch(70% 0.14 155); --success-bg: oklch(28% 0.06 155);
  --warning: oklch(76% 0.15 78); --warning-bg: oklch(30% 0.07 78); --warning-ink: oklch(82% 0.13 78);
  --success-ink: oklch(80% 0.14 155);
  --danger: oklch(70% 0.17 25); --danger-bg: oklch(30% 0.08 25);
  --neutral-bg: oklch(30% 0.012 260); --neutral-ink: oklch(78% 0.01 260);
  --shimmer-hi: oklch(50% 0.02 260 / 0.9); --dialog-bg: oklch(24% 0.022 260);
  --shadow: 0 1px 0 oklch(100% 0 0 / 0.06) inset, 0 10px 30px -14px oklch(0% 0 0 / 0.6);
  color-scheme: dark;
}
* { box-sizing: border-box; }
body { margin: 0; font-family: var(--font-text); font-size: 14px; color: var(--ink); background: var(--bg1); min-height: 100vh; }
body::before { content: ''; position: fixed; inset: 0; z-index: -1; background:
  radial-gradient(60% 50% at 10% 0%, var(--bg3), transparent 70%),
  radial-gradient(55% 55% at 100% 10%, var(--bg2), transparent 70%), var(--bg1); }
h1, h2, h3 { font-family: var(--font-display); margin: 0; text-wrap: balance; }
button { font: inherit; color: inherit; cursor: pointer; }
svg.i { width: 16px; height: 16px; fill: none; stroke: currentColor; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; flex-shrink: 0; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
.num { font-variant-numeric: tabular-nums; }

.shell { display: grid; grid-template-columns: 232px minmax(0, 1fr); min-height: 100vh; }
.sidebar { position: sticky; top: 0; height: 100vh; padding: 20px 14px; display: flex; flex-direction: column; gap: 6px; border-right: 1px solid var(--border); background: var(--surface); backdrop-filter: blur(18px); }
.logo { font-family: var(--font-display); font-weight: 700; font-size: 17px; padding: 6px 10px 16px; display: flex; align-items: center; gap: 8px; }
.logo b { width: 26px; height: 26px; border-radius: 9px; background: linear-gradient(135deg, var(--accent), var(--accent-2)); display: inline-block; }
.nav { display: flex; flex-direction: column; gap: 2px; }
.nav a { display: block; padding: 9px 12px; border-radius: 12px; color: var(--ink-soft); text-decoration: none; font-weight: 600; }
.nav a:hover { background: var(--accent-soft); }
.nav a[aria-current='page'] { color: #fff; background: linear-gradient(135deg, var(--accent), var(--accent-2)); }
.sidebar .logout { margin-top: auto; background: none; border: 0; text-align: left; padding: 9px 12px; color: var(--ink-faint); font-weight: 600; border-radius: 12px; }
.main { padding: 22px 28px 90px; min-width: 0; }
.topbar { display: none; align-items: center; justify-content: space-between; gap: 12px; padding: 12px 16px; position: sticky; top: 0; z-index: 20; background: var(--surface); backdrop-filter: blur(18px); border-bottom: 1px solid var(--border); }
.iconbtn { width: 36px; height: 36px; display: inline-grid; place-items: center; border-radius: 12px; border: 1px solid var(--border); background: var(--surface); }
.iconbtn:hover { background: var(--accent-soft); }
.drawer-scrim { position: fixed; inset: 0; background: oklch(20% 0.03 260 / 0.45); z-index: 40; }
.drawer { position: fixed; inset: 0 auto 0 0; width: 260px; z-index: 41; padding: 20px 14px; background: var(--dialog-bg); display: flex; flex-direction: column; gap: 6px; }
.head { display: flex; align-items: center; justify-content: space-between; gap: 12px; margin-bottom: 16px; flex-wrap: wrap; }
.head h1 { font-size: 26px; }
.who { display: flex; align-items: center; gap: 10px; color: var(--ink-soft); font-weight: 600; }

.glass { background: var(--surface); backdrop-filter: blur(18px); border: 1px solid var(--border); border-radius: 20px; box-shadow: var(--shadow); }
.btn { display: inline-flex; align-items: center; justify-content: center; gap: 6px; height: 36px; padding: 0 14px; border-radius: 12px; border: 1px solid transparent; font-weight: 600; transition: transform .15s, box-shadow .15s, background .15s; white-space: nowrap; }
.btn:disabled { opacity: .5; pointer-events: none; }
.btn.gradient { color: #fff; background: linear-gradient(135deg, var(--accent), var(--accent-2)); box-shadow: 0 10px 24px -8px color-mix(in oklch, var(--accent) 60%, transparent); }
.btn.gradient:hover { transform: translateY(-2px); box-shadow: 0 16px 34px -8px color-mix(in oklch, var(--accent) 65%, transparent); }
.btn.outline { border-color: var(--border); background: transparent; }
.btn.outline:hover { background: var(--accent-soft); }
.btn.destructive { background: var(--danger-bg); color: var(--danger); border-color: color-mix(in oklch, var(--danger) 40%, transparent); }
.btn.destructive:hover { background: color-mix(in oklch, var(--danger) 22%, var(--danger-bg)); }
.btn.loading::before { content: ''; width: 14px; height: 14px; border-radius: 50%; border: 2px solid currentColor; border-right-color: transparent; animation: spin .7s linear infinite; }
@keyframes spin { to { transform: rotate(360deg); } }

.pill { display: inline-flex; align-items: center; gap: 6px; width: fit-content; padding: 4px 12px; border-radius: 999px; font-size: 11px; font-weight: 700; white-space: nowrap; }
.pill.success { background: var(--success-bg); color: var(--success-ink); }
.pill.warning { background: var(--warning-bg); color: var(--warning-ink); }
.pill.danger { background: var(--danger-bg); color: var(--danger); }
.pill.accent { background: var(--accent-soft); color: var(--accent); }
.pill.neutral { background: var(--neutral-bg); color: var(--neutral-ink); }
.pill .dot { width: 7px; height: 7px; border-radius: 50%; background: currentColor; }

.tabs { position: relative; display: inline-flex; gap: 2px; padding: 4px; border-radius: 16px; background: var(--neutral-bg); margin-bottom: 18px; }
.tabs button { position: relative; z-index: 1; border: 0; background: none; padding: 8px 16px; border-radius: 12px; font-weight: 600; color: var(--ink-soft); }
.tabs button[aria-selected='true'] { color: #fff; background: linear-gradient(135deg, var(--accent), var(--accent-2)); }

.stack { display: flex; flex-direction: column; gap: 16px; }
.student { padding: 16px 18px; display: flex; gap: 16px; align-items: center; justify-content: space-between; flex-wrap: wrap; }
.student .debt { text-align: right; }
.label { font-size: 11px; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-faint); }
.big { font-size: 20px; font-weight: 700; font-family: var(--font-display); }
.cta-row { display: flex; gap: 10px; align-items: center; flex-wrap: wrap; }
.enroll { padding: 0; overflow: hidden; }
.enroll > button { width: 100%; display: flex; align-items: center; gap: 12px; padding: 14px 18px; background: none; border: 0; text-align: left; }
.enroll .body { border-top: 1px solid var(--border); padding: 8px 12px 12px; }

.card-head { display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 16px 18px 6px; flex-wrap: wrap; }
.card-head h2 { font-size: 17px; display: flex; align-items: center; gap: 8px; }
.tablewrap { overflow-x: auto; padding: 4px 8px 12px; }
table { width: 100%; border-collapse: collapse; min-width: 760px; }
thead th { position: sticky; top: 0; background: var(--dialog-bg); text-align: left; font-size: 11px; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-faint); padding: 10px 12px; font-weight: 700; white-space: nowrap; }
tbody td { padding: 12px; border-top: 1px solid var(--border); vertical-align: middle; }
tbody tr:hover { background: var(--accent-soft); }
td.r, th.r { text-align: right; }
.colhead { display: inline-flex; align-items: center; gap: 4px; background: none; border: 0; padding: 2px 4px; margin: -2px -4px; border-radius: 8px; text-transform: inherit; letter-spacing: inherit; font-weight: inherit; color: inherit; }
.colhead:hover, .colhead[aria-expanded='true'] { background: var(--neutral-bg); color: var(--ink); }
.colhead.active { color: var(--accent); }
.popover { position: absolute; z-index: 30; min-width: 220px; padding: 8px; border-radius: 16px; background: var(--dialog-bg); border: 1px solid var(--border); box-shadow: 0 18px 40px -12px oklch(20% 0.05 260 / 0.45); text-transform: none; letter-spacing: 0; color: var(--ink); font-size: 13px; font-weight: 500; }
.popover label { display: flex; align-items: center; gap: 8px; padding: 7px 8px; border-radius: 10px; cursor: pointer; }
.popover label:hover { background: var(--accent-soft); }
.popover hr { border: 0; border-top: 1px solid var(--border); margin: 4px 0; }
.menuitem { display: flex; flex-direction: column; align-items: flex-start; gap: 2px; width: 100%; padding: 9px 10px; border-radius: 12px; border: 0; background: none; text-align: left; }
.menuitem:hover:not([aria-disabled='true']) { background: var(--accent-soft); }
.menuitem .t { display: flex; align-items: center; gap: 8px; font-weight: 600; }
.menuitem .why { font-size: 12px; color: var(--ink-faint); padding-left: 24px; }
.menuitem[aria-disabled='true'] { cursor: not-allowed; }
.menuitem[aria-disabled='true'] .t { color: var(--ink-faint); }
.menuitem.danger .t { color: var(--danger); }
.menuitem.danger[aria-disabled='true'] .t { color: var(--ink-faint); }
.sep-title { font-size: 11px; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-faint); padding: 6px 10px 2px; }
.cellflags { display: flex; flex-wrap: wrap; gap: 6px; }
.muted { color: var(--ink-faint); }
.empty { padding: 36px 16px; text-align: center; color: var(--ink-faint); }

.scrim { position: fixed; inset: 0; z-index: 60; background: oklch(20% 0.03 260 / 0.5); backdrop-filter: blur(3px); display: grid; place-items: center; padding: 16px; }
.dialog { width: min(560px, 100%); max-height: calc(100vh - 32px); overflow: auto; background: var(--dialog-bg); border: 1px solid var(--border); border-radius: 24px; padding: 22px; box-shadow: 0 30px 80px -20px oklch(10% 0.05 260 / 0.6); animation: pop .18s ease-out; display: flex; flex-direction: column; gap: 16px; }
@keyframes pop { from { transform: scale(.96); opacity: 0; } }
.dialog h2 { font-size: 19px; }
.dialog .sub { color: var(--ink-soft); margin-top: 4px; }
.dialog footer { position: sticky; bottom: -22px; margin: 0 -22px -22px; padding: 14px 22px; background: var(--dialog-bg); border-top: 1px solid var(--border); display: flex; gap: 10px; justify-content: flex-end; flex-wrap: wrap; }
.field { display: flex; flex-direction: column; gap: 6px; }
.field .fl { display: flex; align-items: center; gap: 6px; }
.input, .select { width: 100%; padding: 9px 12px; border-radius: 12px; border: 1px solid var(--border); background: var(--surface); color: var(--ink); font: inherit; }
.input[readonly] { cursor: default; background: var(--neutral-bg); }
.input.bad { border-color: var(--danger); }
.err { color: var(--danger); font-size: 12px; min-height: 0; }
.grid2 { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
.callout { display: flex; gap: 10px; padding: 12px 14px; border-radius: 14px; font-size: 13px; }
.callout.warning { background: var(--warning-bg); color: var(--warning-ink); }
.callout.danger { background: var(--danger-bg); color: var(--danger); }
.callout.success { background: var(--success-bg); color: var(--success-ink); }
.callout.accent { background: var(--accent-soft); color: var(--accent); }
.callout b { font-weight: 700; }
.impact { border: 1px solid var(--border); border-radius: 16px; padding: 12px 14px; display: flex; flex-direction: column; gap: 10px; background: var(--surface); }
.impact h3 { font-size: 13px; display: flex; align-items: center; gap: 6px; }
.irow { display: flex; justify-content: space-between; align-items: center; gap: 10px; flex-wrap: wrap; }
.irow .arrow { display: inline-flex; align-items: center; gap: 6px; color: var(--ink-faint); }
.igroup { display: flex; flex-direction: column; gap: 6px; }
.igroup + .igroup { border-top: 1px solid var(--border); padding-top: 10px; }
.skel { height: 14px; border-radius: 8px; background: var(--neutral-bg); position: relative; overflow: hidden; }
.skel::after { content: ''; position: absolute; inset: 0; background: linear-gradient(90deg, transparent, var(--shimmer-hi), transparent); animation: shimmer 1.2s infinite; transform: translateX(-100%); }
@keyframes shimmer { to { transform: translateX(100%); } }
.tip { position: relative; display: inline-grid; place-items: center; color: var(--ink-faint); cursor: help; border: 0; background: none; padding: 0; }
.tip:hover, .tip:focus-visible { color: var(--ink); }
.tip::after { content: attr(data-tip); position: absolute; top: calc(100% + 6px); left: 50%; transform: translateX(-30%); width: max-content; max-width: 240px; padding: 8px 10px; border-radius: 10px; background: var(--ink); color: var(--bg1); font-size: 12px; font-weight: 500; text-transform: none; letter-spacing: 0; opacity: 0; pointer-events: none; transition: opacity .12s; z-index: 80; text-align: left; line-height: 1.35; }
.tip:hover::after, .tip:focus-visible::after { opacity: 1; }
.result-icon { width: 44px; height: 44px; border-radius: 50%; display: grid; place-items: center; }
.result-icon.success { background: var(--success-bg); color: var(--success); }
.result-icon.accent { background: var(--accent-soft); color: var(--accent); }
.result-icon.danger { background: var(--danger-bg); color: var(--danger); }

.toasts { position: fixed; right: 16px; bottom: 16px; z-index: 90; display: flex; flex-direction: column; gap: 8px; max-width: min(380px, calc(100vw - 32px)); }
.toast { padding: 12px 14px; border-radius: 14px; background: var(--dialog-bg); border: 1px solid var(--border); box-shadow: 0 14px 34px -10px oklch(20% 0.05 260 / 0.5); display: flex; gap: 10px; animation: pop .18s ease-out; }
.toast.ok { border-left: 4px solid var(--success); }
.toast.bad { border-left: 4px solid var(--danger); }
.toast.info { border-left: 4px solid var(--accent); }

.designpanel { position: fixed; left: 16px; bottom: 16px; z-index: 50; }
.designpanel .panel { margin-bottom: 8px; width: min(320px, calc(100vw - 32px)); padding: 14px; display: flex; flex-direction: column; gap: 12px; background: var(--dialog-bg); }
.seg { display: inline-flex; padding: 3px; gap: 2px; border-radius: 12px; background: var(--neutral-bg); }
.seg button { border: 0; background: none; padding: 6px 12px; border-radius: 10px; font-weight: 600; color: var(--ink-soft); }
.seg button[aria-pressed='true'] { color: #fff; background: linear-gradient(135deg, var(--accent), var(--accent-2)); }
.note { display: inline-flex; align-items: center; gap: 6px; padding: 3px 9px; border-radius: 8px; border: 1px dashed var(--warning); color: var(--warning-ink); background: var(--warning-bg); font-size: 11px; font-weight: 700; }
body.hide-notes .note { display: none; }
.legend { padding: 12px 18px; display: flex; gap: 14px; align-items: center; flex-wrap: wrap; font-size: 13px; color: var(--ink-soft); }

@media (max-width: 1023px) {
  .shell { grid-template-columns: minmax(0, 1fr); }
  .sidebar { display: none; }
  .topbar { display: flex; }
  .main { padding: 18px 16px 100px; }
}
@media (max-width: 719px) {
  table { min-width: 0; }
  thead { display: none; }
  tbody tr { display: grid; grid-template-columns: 1fr auto; gap: 4px 10px; padding: 12px 14px; border-top: 1px solid var(--border); }
  tbody td { border: 0; padding: 0; }
  tbody td[data-l]::before { content: attr(data-l); display: block; font-size: 10px; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; color: var(--ink-faint); }
  tbody td.actions { grid-column: 2; grid-row: 1; justify-self: end; }
  .tablewrap { padding: 0 0 8px; }
  .grid2 { grid-template-columns: 1fr; }
  .student .debt { text-align: left; }
  .designpanel { bottom: 76px; }
}
@media (prefers-reduced-motion: reduce) { * { animation: none !important; transition: none !important; } }
</style>

<div class="shell" id="shell">
  <aside class="sidebar" id="sidebar"></aside>
  <div style="min-width:0">
    <div class="topbar">
      <button class="iconbtn" id="burger" aria-label="Abrir menú"></button>
      <b style="font-family:var(--font-display)">Facturación</b>
      <button class="iconbtn" data-act="theme" aria-label="Cambiar tema"></button>
    </div>
    <main class="main" id="main"></main>
  </div>
</div>
<div id="drawerHost"></div>
<div id="dialogHost"></div>
<div class="toasts" id="toasts" aria-live="polite"></div>
<div class="designpanel" id="designPanel"></div>

<script>
(function () {
  var TODAY = new Date(2026, 9, 24);
  var ICONS = {
    more: '<circle cx="5" cy="12" r="1"/><circle cx="12" cy="12" r="1"/><circle cx="19" cy="12" r="1"/>',
    down: '<path d="m6 9 6 6 6-6"/>', up: '<path d="m18 15-6-6-6 6"/>',
    check: '<path d="M20 6 9 17l-5-5"/>', x: '<path d="M18 6 6 18M6 6l12 12"/>',
    alert: '<path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3M12 9v4M12 17h.01"/>',
    info: '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4M12 8h.01"/>',
    menu: '<path d="M4 12h16M4 6h16M4 18h16"/>',
    search: '<circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/>',
    filter: '<path d="M22 3H2l8 9.46V19l4 2v-8.54z"/>',
    undo: '<path d="M3 7v6h6M21 17a9 9 0 0 0-9-9 9 9 0 0 0-6 2.3L3 13"/>',
    ban: '<circle cx="12" cy="12" r="10"/><path d="m4.9 4.9 14.2 14.2"/>',
    out: '<path d="M15 3h6v6M10 14 21 3M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/>',
    card: '<rect x="2" y="5" width="20" height="14" rx="2"/><path d="M2 10h20"/>',
    lock: '<rect x="3" y="11" width="18" height="11" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
    sort: '<path d="m21 16-4 4-4-4M17 20V4M3 8l4-4 4 4M7 4v16"/>',
    moon: '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
    wrench: '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94z"/>',
    clock: '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>'
  };
  function ico(n, s) { return '<svg class="i" viewBox="0 0 24 24" aria-hidden="true"' + (s ? ' style="width:' + s + 'px;height:' + s + 'px"' : '') + '>' + ICONS[n] + '</svg>'; }
  function tip(text) { return '<button type="button" class="tip" data-tip="' + text + '" aria-label="' + text + '">' + ico('info', 14) + '</button>'; }
  function money(n) { return '$' + Math.round(n).toLocaleString('es-AR'); }
  function fmt(d) { return ('0' + d.getDate()).slice(-2) + '/' + ('0' + (d.getMonth() + 1)).slice(-2) + '/' + d.getFullYear(); }
  function D(d, m) { return new Date(2026, m - 1, d); }
  function iso(d) { return d.getFullYear() + '-' + ('0' + (d.getMonth() + 1)).slice(-2) + '-' + ('0' + d.getDate()).slice(-2); }

  var NAV = {
    administrativo: ['Inicio', 'Alumnos', 'Personal', 'Facturación', 'Financiero', 'Constancias', 'Solicitudes de asistencia', 'Gestión académica'],
    director: ['Inicio', 'Alumnos', 'Personal', 'Aprobaciones', 'Gestión académica', 'Esquemas de evaluación', 'Facturación', 'Financiero']
  };
  var USERS = { administrativo: 'Marcos Ledesma · Administrativo', director: 'Inés Carbone · Director' };
  var METHOD = { TRANSFER: 'Transferencia', CASH: 'Efectivo', CARD: 'Tarjeta (Mercado Pago)' };
  var STATUS = {
    APPROVED: { l: 'Aprobado', t: 'success' }, CHARGED_BACK: { l: 'Contracargado', t: 'danger' },
    REJECTED: { l: 'Rechazado', t: 'danger' }, REFUNDED: { l: 'Reembolsado', t: 'neutral' }
  };
  var INV_STATUS = { PAID: { l: 'Pagada', t: 'success' }, OVERDUE: { l: 'Vencida', t: 'danger' }, PENDING: { l: 'Pendiente', t: 'warning' } };
  var REFUND_STATUS = { REQUESTED: 'Pedido', APPROVED: 'Aprobado' };

  function seed() {
    return {
      invoices: [
        { id: 'jun', name: 'Cuota junio', due: D(10, 6), amount: 85000, status: 'PAID' },
        { id: 'jul', name: 'Cuota julio', due: D(10, 7), amount: 85000, status: 'OVERDUE' },
        { id: 'ago', name: 'Cuota agosto', due: D(10, 8), amount: 85000, status: 'PAID' },
        { id: 'sep', name: 'Cuota septiembre', due: D(10, 9), amount: 85000, status: 'PAID' },
        { id: 'oct', name: 'Cuota octubre', due: D(10, 10), amount: 85000, status: 'PAID' },
        { id: 'nov', name: 'Cuota noviembre', due: D(10, 11), amount: 85000, status: 'PENDING' }
      ],
      payments: [
        { id: 502, date: D(3, 10), method: 'TRANSFER', amount: 85000, refunded: 0, status: 'APPROVED', invoices: ['oct'], refunds: [
          { id: 71, status: 'REQUESTED', amount: 25000, on: D(20, 10) }, { id: 72, status: 'APPROVED', amount: 10000, on: D(22, 10) }] },
        { id: 501, date: D(12, 9), method: 'TRANSFER', amount: 85000, refunded: 0, status: 'APPROVED', invoices: ['sep'], refunds: [],
          reopen: [{ id: 'sep', to: 'OVERDUE' }], fees: [{ inv: 'Cuota septiembre', days: 2, amount: 1700 }], settle: [] },
        { id: 503, date: D(5, 8), method: 'CASH', amount: 85000, refunded: 0, status: 'APPROVED', invoices: ['ago'], refunds: [],
          reopen: [{ id: 'ago', to: 'OVERDUE' }], fees: [], settle: [] },
        { id: 504, date: D(15, 7), method: 'CARD', amount: 85000, refunded: 0, status: 'CHARGED_BACK', invoices: ['jul'], refunds: [],
          chargeback: { id: 31, on: D(2, 10), ref: 'CBK-88213' }, reopen: [], fees: [], settle: [{ id: 'jul', to: 'PAID' }] },
        { id: 505, date: D(10, 6), method: 'TRANSFER', amount: 85000, refunded: 30000, status: 'APPROVED', invoices: ['jun'], refunds: [] },
        { id: 506, date: D(14, 5), method: 'TRANSFER', amount: 85000, refunded: 0, status: 'REJECTED', invoices: [], refunds: [],
          reason: 'Transferencia acreditada por error: el banco no registra el ingreso.' }
      ]
    };
  }

  var S = {
    role: 'director', theme: null, data: seed(), enrollOpen: true, menu: null, filterOpen: null, sortDir: 'desc',
    filters: { method: null, status: null }, dialog: null, panelOpen: false, outcome: 'ok', notes: true, drawer: false
  };

  function payment(id) { return S.data.payments.filter(function (p) { return p.id === id; })[0]; }
  function inv(id) { return S.data.invoices.filter(function (i) { return i.id === id; })[0]; }
  function pendingRefunds(p) { return p.refunds.filter(function (r) { return r.status === 'REQUESTED' || r.status === 'APPROVED'; }); }
  function debtOf() { return S.data.invoices.filter(function (i) { return i.status !== 'PAID'; }).reduce(function (a, i) { return a + i.amount; }, 0); }

  function actionsFor(p) {
    var out = [];
    var director = S.role === 'director';
    var pend = pendingRefunds(p);
    function reasonFor(kind) {
      if (p.awaiting) return 'Hay una solicitud pendiente de autorización.';
      if (pend.length) return 'Primero hay que cerrar los reembolsos pendientes. Tocá para ver cuáles.';
      if (p.refunded > 0) return 'Ya tiene dinero devuelto (' + money(p.refunded) + ').';
      if (kind === 'revoke' && !director) return 'Solo el director puede revocar.';
      return null;
    }
    if (p.status === 'APPROVED') {
      out.push({ key: 'chargeback', label: 'Registrar contracargo del banco', icon: 'undo', why: reasonFor('chargeback'), refundBlock: !!pend.length });
      if (p.method === 'TRANSFER' && director) out.push({ key: 'revoke', label: 'Revocar aprobación por error', icon: 'ban', danger: true, why: reasonFor('revoke'), refundBlock: !!pend.length });
    }
    if (p.status === 'CHARGED_BACK') out.push({ key: 'reverse', label: 'Revertir contracargo del banco', icon: 'undo', why: p.awaiting ? 'Hay una solicitud pendiente de autorización.' : null });
    return out;
  }

  function sidebarHtml() {
    return '<div class="logo"><b></b>Instituto Bermejo</div><nav class="nav" aria-label="Principal">' +
      NAV[S.role].map(function (n) { return '<a href="#" ' + (n === 'Facturación' ? 'aria-current="page"' : '') + '>' + n + '</a>'; }).join('') +
      '</nav><button class="logout">Cerrar sesión</button>';
  }

  function filteredPayments() {
    var rows = S.data.payments.slice();
    if (S.filters.method) rows = rows.filter(function (p) { return S.filters.method.indexOf(p.method) >= 0; });
    if (S.filters.status) rows = rows.filter(function (p) { return S.filters.status.indexOf(p.status) >= 0; });
    rows.sort(function (a, b) { return S.sortDir === 'desc' ? b.date - a.date : a.date - b.date; });
    return rows;
  }

  function colFilter(key, label, options) {
    var sel = S.filters[key];
    var active = sel && sel.length !== options.length;
    var open = S.filterOpen === key;
    var h = '<span style="position:relative;display:inline-block"><button class="colhead' + (active ? ' active' : '') + '" data-act="filter" data-key="' + key + '" aria-expanded="' + open + '">' + label + ' ' + ico('filter', 12) + '</button>';
    if (open) {
      h += '<div class="popover" style="top:calc(100% + 6px);left:0" role="group" aria-label="Filtrar ' + label + '"><label><input type="checkbox" data-act="filter-all" data-key="' + key + '"' + (!sel ? ' checked' : '') + '> Seleccionar todo</label><hr>';
      options.forEach(function (o) {
        h += '<label><input type="checkbox" data-act="filter-opt" data-key="' + key + '" value="' + o.v + '"' + (!sel || sel.indexOf(o.v) >= 0 ? ' checked' : '') + '> ' + o.l + '</label>';
      });
      h += '</div>';
    }
    return h + '</span>';
  }

  function paymentRow(p) {
    var st = STATUS[p.status];
    var pend = pendingRefunds(p);
    var acts = actionsFor(p);
    var flags = '<div class="cellflags" style="flex-direction:column;gap:4px"><span class="pill ' + (p.awaiting ? 'warning' : st.t) + '"><span class="dot"></span>' + (p.awaiting ? 'Pendiente de autorización' : st.l) + '</span>';
    if (pend.length) flags += '<span class="muted" style="font-size:12px;display:inline-flex;gap:4px;align-items:center">' + ico('clock', 12) + 'Reembolso en curso (' + pend.length + ')</span>';
    if (p.refunded > 0 && p.status === 'APPROVED') flags += '<span class="muted" style="font-size:12px">Con devolución parcial</span>';
    flags += '</div>';
    var menu = '';
    if (acts.length) {
      menu = '<span style="position:relative;display:inline-block"><button class="iconbtn" data-act="menu" data-id="' + p.id + '" aria-haspopup="menu" aria-expanded="' + (S.menu === p.id) + '" aria-label="Acciones del pago ' + p.id + '">' + ico('more') + '</button>';
      if (S.menu === p.id) {
        menu += '<div class="popover" role="menu" style="top:calc(100% + 6px);right:0;width:300px">';
        acts.forEach(function (a) {
          menu += '<div class="sep-title">' + (a.key === 'revoke' ? 'Corrección interna' : 'Movimiento del banco') + '</div>';
          menu += '<button class="menuitem' + (a.danger ? ' danger' : '') + '" role="menuitem" data-act="open-dialog" data-kind="' + a.key + '" data-id="' + p.id + '"' + ((a.why && !a.refundBlock) ? ' aria-disabled="true"' : '') + '><span class="t">' + ico(a.refundBlock ? 'lock' : a.icon) + a.label + '</span>' + (a.why ? '<span class="why">' + a.why + '</span>' : '') + '</button>';
        });
        menu += '</div>';
      }
      menu += '</span>';
    } else menu = '<span class="muted" aria-label="Sin acciones disponibles">—</span>';
    return '<tr><td data-l="Fecha" class="num">' + fmt(p.date) + '</td><td data-l="Método">' + METHOD[p.method] + '</td><td data-l="Monto" class="r num"><b>' + money(p.amount) + '</b>' + (p.refunded ? '<div class="muted" style="font-size:12px">Devuelto ' + money(p.refunded) + '</div>' : '') + '</td><td data-l="Estado">' + flags + '</td><td class="actions r">' + menu + '</td></tr>';
  }

  function render() {
    var rows = filteredPayments();
    var anyOverdue = S.data.invoices.some(function (i) { return i.status === 'OVERDUE'; });
    var debt = debtOf();
    var h = '<div class="head"><h1>Facturación</h1><div class="who">' + USERS[S.role] + ' <button class="iconbtn" data-act="theme" aria-label="Cambiar tema">' + ico(S.theme === 'dark' ? 'sun' : 'moon') + '</button></div></div>';
    h += '<div class="tabs" role="tablist"><button role="tab" aria-selected="true">Estado de cuenta</button><button role="tab" aria-selected="false">Comprobantes · 2</button></div>';
    h += '<div class="stack">';
    h += '<section class="glass student"><div><div class="big" style="font-size:17px">Suárez, Valentina</div><div class="muted">DNI 41.256.903</div></div><div class="cta-row"><div class="debt"><div class="muted" style="font-size:12px">Deuda</div><div class="big num">' + money(debt) + '</div></div><button class="btn gradient">' + ico('card') + 'Cobrar en efectivo</button><button class="btn outline">Cambiar alumno</button></div></section>';
    h += '<section class="glass enroll"><button data-act="enroll" aria-expanded="' + S.enrollOpen + '"><div style="flex:1;min-width:0"><b>Carrera: Tecnicatura en Enfermería</b><div class="muted" style="font-size:12px">Desde 14/03/2026</div></div><span class="pill ' + (anyOverdue ? 'danger' : 'success') + '">' + (anyOverdue ? 'En mora' : 'Al día') + '</span>' + ico(S.enrollOpen ? 'up' : 'down') + '</button>';
    if (S.enrollOpen) {
      h += '<div class="body"><div class="tablewrap"><table style="min-width:520px"><thead><tr><th>Concepto</th><th>Vencimiento</th><th class="r">Importe</th><th>Estado</th></tr></thead><tbody>';
      S.data.invoices.forEach(function (i) {
        var s = INV_STATUS[i.status];
        h += '<tr><td data-l="Concepto"><b>' + i.name + '</b></td><td data-l="Vencimiento" class="num muted">' + fmt(i.due) + '</td><td data-l="Importe" class="r num">' + money(i.amount) + '</td><td data-l="Estado"><span class="pill ' + s.t + '">' + s.l + '</span></td></tr>';
      });
      h += '</tbody></table></div></div>';
    }
    h += '</section>';

    h += '<section class="glass"><div class="card-head"><h2>Pagos del alumno ' + tip('Contracargos y revocaciones se hacen desde acá. Las cuotas se actualizan solas.') + '</h2><span class="note">' + ico('wrench', 12) + 'Campo a crear: chargebackId y reembolsos pendientes en GET /students/{id}/payments</span></div>';
    h += '<div class="tablewrap"><table><thead><tr><th><button class="colhead" data-act="sort" aria-label="Ordenar por fecha">Fecha ' + ico('sort', 12) + '</button></th><th>Método</th><th class="r">Monto</th><th>' +
      colFilter('status', 'Estado', [{ v: 'APPROVED', l: 'Aprobado' }, { v: 'CHARGED_BACK', l: 'Contracargado' }, { v: 'REJECTED', l: 'Rechazado' }]) +
      '</th><th class="r"><span class="sr" style="position:absolute;left:-9999px">Acciones</span></th></tr></thead><tbody>';
    if (!rows.length) h += '<tr><td colspan="5"><div class="empty">Ningún pago coincide con los filtros.</div></td></tr>';
    rows.forEach(function (p) { h += paymentRow(p); });
    h += '</tbody></table></div>' + (S.role === 'administrativo' ? '<div class="legend">' + ico('lock', 14) + 'La revocación de aprobaciones la hace el director.</div>' : '') + '</section></div>';
    document.getElementById('main').innerHTML = h;
    document.getElementById('sidebar').innerHTML = sidebarHtml();
    document.getElementById('burger').innerHTML = ico('menu');
    document.querySelectorAll('.topbar [data-act=theme]').forEach(function (b) { b.innerHTML = ico(S.theme === 'dark' ? 'sun' : 'moon'); });
    renderPanel();
    renderDrawer();
  }

  function renderDrawer() {
    document.getElementById('drawerHost').innerHTML = S.drawer ? '<div class="drawer-scrim" data-act="close-drawer"></div><aside class="drawer">' + sidebarHtml() + '</aside>' : '';
  }

  var OUTCOMES = [
    ['ok', 'Éxito inmediato (201 / 200)'], ['202', 'Pendiente de autorización (202)'],
    ['PAYMENT_HAS_PENDING_REFUND', '409 PAYMENT_HAS_PENDING_REFUND'], ['PAYMENT_ALREADY_REFUNDED', '409 PAYMENT_ALREADY_REFUNDED'],
    ['ILLEGAL_PAYMENT_STATUS_TRANSITION', '409 ILLEGAL_PAYMENT_STATUS_TRANSITION'], ['INSUFFICIENT_ACCOUNT_CREDIT', '409 INSUFFICIENT_ACCOUNT_CREDIT'],
    ['CHARGEBACK_ALREADY_REVERSED', '409 CHARGEBACK_ALREADY_REVERSED'], ['LATE_FEE_NOTE_UNDER_REVIEW', '409 ND de recargo en revisión (D-417, código a confirmar)'],
    ['CHARGEBACK_DATE_INVALID', '400 CHARGEBACK_DATE_INVALID']
  ];
  function renderPanel() {
    var h = '';
    if (S.panelOpen) {
      h += '<div class="glass panel"><div class="label">Panel de diseño (no es parte de la pantalla)</div>' +
        '<div class="field"><span class="fl">Rol</span><div class="seg"><button data-act="role" data-v="administrativo" aria-pressed="' + (S.role === 'administrativo') + '">Administrativo</button><button data-act="role" data-v="director" aria-pressed="' + (S.role === 'director') + '">Director</button></div></div>' +
        '<div class="field"><label class="fl" for="outcome">Respuesta del servidor al confirmar</label><select class="select" id="outcome">' +
        OUTCOMES.map(function (o) { return '<option value="' + o[0] + '"' + (S.outcome === o[0] ? ' selected' : '') + '>' + o[1] + '</option>'; }).join('') + '</select></div>' +
        '<label style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="notesToggle"' + (S.notes ? ' checked' : '') + '> Mostrar notas de diseño</label>' +
        '<button class="btn outline" data-act="reset">Restablecer datos</button></div>';
    }
    h += '<button class="btn outline" style="background:var(--dialog-bg)" data-act="panel" aria-expanded="' + S.panelOpen + '">' + ico('wrench') + 'Panel de diseño</button>';
    document.getElementById('designPanel').innerHTML = h;
    document.body.classList.toggle('hide-notes', !S.notes);
  }

  var DIALOG_META = {
    chargeback: { title: 'Registrar contracargo', cta: 'Registrar contracargo', done: 'Contracargo registrado' },
    revoke: { title: 'Revocar aprobación', cta: 'Revocar aprobación', done: 'Aprobación revocada' },
    reverse: { title: 'Revertir contracargo', cta: 'Revertir contracargo', done: 'Contracargo revertido' }
  };

  function previewHtml(p, kind) {
    var rows = [];
    var h = '<section class="impact" aria-label="Vista previa del impacto"><h3>Qué va a pasar ' + tip('Es una simulación. No cambia nada hasta que confirmes.') + '<span class="note" style="margin-left:auto">' + ico('wrench', 12) + 'Endpoint a crear</span></h3>';
    if (S.dialog.loadingPreview) return h + '<div class="skel" style="width:70%"></div><div class="skel" style="width:90%"></div><div class="skel" style="width:55%"></div></section>';
    if (kind === 'reverse') {
      h += '<div class="igroup"><div class="label">Se acredita al alumno</div><div class="irow"><span>Crédito del pago</span><b class="num">' + money(p.amount) + '</b></div></div>';
      h += '<div class="igroup"><div class="label">Facturas que se saldan</div><div class="muted" style="font-size:12px">El crédito se aplica a las cuotas abiertas más antiguas.</div>';
      h += '<div class="irow"><span>Cuota julio</span><span class="arrow"><span class="pill danger">Vencida</span>' + ico('out', 12).replace(/<svg/, '<svg style="transform:rotate(45deg)"') + '<span class="pill success">Pagada</span></span></div></div>';
      return h + '</section>';
    }
    h += '<div class="igroup"><div class="label">Facturas que se reabren</div>';
    p.reopen.forEach(function (r) {
      var i = inv(r.id);
      h += '<div class="irow"><span><b>' + i.name + '</b> <span class="muted num">' + money(i.amount) + '</span></span><span class="arrow"><span class="pill success">Pagada</span>' + ico('down', 12).replace(/<svg/, '<svg style="transform:rotate(-90deg)"') + '<span class="pill ' + INV_STATUS[r.to].t + '">' + INV_STATUS[r.to].l + '</span></span></div>';
    });
    h += '</div>';
    h += '<div class="igroup"><div class="label">Recargos por mora que se reponen ' + tip('Este pago había anulado recargos. Se emite una nota de débito de reposición por esos días.') + '</div>';
    if (p.fees.length) p.fees.forEach(function (f) { h += '<div class="irow"><span>' + f.inv + ' <span class="muted">· ' + f.days + ' días</span></span><b class="num">' + money(f.amount) + '</b></div>'; });
    else h += '<div class="muted">Ninguno.</div>';
    h += '</div>';
    h += '<div class="igroup"><div class="irow"><span>Rige desde</span><b class="num">' + fmt(TODAY) + '</b></div><div class="muted" style="font-size:12px">La fecha del banco es informativa: los movimientos se registran hoy.</div></div></section>';
    return h;
  }

  function blockedHtml(p, kind) {
    var pend = pendingRefunds(p);
    var title = kind === 'revoke' ? 'revocar la aprobación' : 'registrar el contracargo';
    var h = '<div class="callout warning" role="alert">' + ico('alert') + '<div><b>No se puede ' + title + ' todavía.</b><br>Este pago tiene ' + (pend.length === 1 ? 'una parte de reembolso pendiente' : pend.length + ' partes de reembolso pendientes') + '. Cerralas primero (completarlas, rechazarlas o marcarlas como fallidas).</div></div>';
    h += '<div class="impact"><h3>Reembolsos pendientes de este pago</h3>';
    pend.forEach(function (r) { h += '<div class="irow"><span>Reembolso #' + r.id + ' <span class="muted num">· ' + fmt(r.on) + '</span></span><span class="cellflags"><b class="num">' + money(r.amount) + '</b><span class="pill warning">' + REFUND_STATUS[r.status] + '</span></span></div>'; });
    return h + '</div>';
  }

  function openDialog(kind, id) {
    var p = payment(id);
    S.menu = null;
    var blocked = (kind !== 'reverse') && pendingRefunds(p).length > 0;
    S.dialog = { kind: kind, id: id, stage: blocked ? 'blocked' : 'form', loadingPreview: !blocked, form: { date: '', ref: '', reason: '' }, touched: false };
    render(); renderDialog();
    if (!blocked) setTimeout(function () { if (S.dialog && S.dialog.id === id) { S.dialog.loadingPreview = false; renderDialog(true); } }, 700);
  }

  function renderDialog(keepFocus) {
    var host = document.getElementById('dialogHost');
    var d = S.dialog;
    if (!d) { host.innerHTML = ''; return; }
    var p = payment(d.id), m = DIALOG_META[d.kind];
    var h = '<div class="scrim" data-act="scrim"><div class="dialog" role="dialog" aria-modal="true" aria-labelledby="dlgTitle">';
    if (d.stage === 'result') {
      var r = d.result;
      var pend = r.pending;
      h += '<div style="display:flex;gap:14px;align-items:flex-start"><div class="result-icon ' + (pend ? 'accent' : 'success') + '">' + ico(pend ? 'clock' : 'check', 22) + '</div><div><h2 id="dlgTitle">' + (pend ? 'Enviado a Aprobaciones' : m.done) + '</h2><div class="sub">' + (pend ? 'Se aplica cuando el director lo autorice. Mientras tanto el pago queda bloqueado.' : 'Pago #' + p.id + ' · ' + money(p.amount) + '. Rige desde ' + fmt(TODAY) + '.') + '</div></div></div>';
      if (pend) h += '<div class="callout accent">' + ico('info') + '<div>Hoy el backend de reversiones no responde 202: pantalla sujeta a confirmación (ver preguntas abiertas).</div></div>';
      else {
        h += '<div class="impact"><div class="igroup"><div class="label">Facturas reabiertas</div>' + (r.reopened.length ? r.reopened.map(function (n) { return '<div class="irow"><span>' + n + '</span><span class="pill danger">Vencida</span></div>'; }).join('') : '<div class="muted">Ninguna.</div>') + '</div>' +
          '<div class="igroup"><div class="label">Facturas saldadas con el crédito</div>' + (r.settled.length ? r.settled.map(function (n) { return '<div class="irow"><span>' + n + '</span><span class="pill success">Pagada</span></div>'; }).join('') : '<div class="muted">Ninguna.</div>') + '</div>' +
          (r.fees ? '<div class="igroup"><div class="label">Recargos repuestos</div><div class="irow"><span>Nota de débito de reposición</span><b class="num">' + money(r.fees) + '</b></div></div>' : '') + '</div>';
      }
      h += '<footer><button class="btn outline" data-act="close-dialog" id="dlgFocus">Cerrar</button></footer>';
    } else if (d.stage === 'blocked') {
      h += '<div><h2 id="dlgTitle">' + m.title + '</h2><div class="sub">Pago #' + p.id + ' · ' + METHOD[p.method] + ' · ' + money(p.amount) + '</div></div>';
      if (d.errorCode === 'PAYMENT_ALREADY_REFUNDED') h += '<div class="callout warning" role="alert">' + ico('alert') + '<div><b>El pago ya tiene dinero devuelto.</b><br>No se puede ' + (d.kind === 'revoke' ? 'revocar la aprobación' : 'registrar un contracargo') + ' cuando se devolvió parte del importe. Resolvelo por fuera de la aplicación.</div></div>';
      else h += blockedHtml(p, d.kind);
      h += '<footer><button class="btn outline" data-act="close-dialog" id="dlgFocus">Cerrar</button>' + (d.errorCode === 'PAYMENT_ALREADY_REFUNDED' ? '' : '<span class="note">' + ico('wrench', 12) + 'Destino a definir: no existe pantalla de reembolsos</span><button class="btn outline" data-act="go-refunds">Ir a reembolsos ' + ico('out') + '</button>') + '</footer>';
    } else {
      h += '<div><h2 id="dlgTitle">' + m.title + '</h2></div>';
      h += '<div class="impact"><div class="irow"><span class="label">Pago #' + p.id + '</span><span>' + METHOD[p.method] + '</span><b class="num">' + money(p.amount) + '</b></div>' + (d.kind === 'revoke' ? '<div class="muted">Aprobada por Marcos Ledesma el ' + fmt(p.date) + '</div>' : '') + '</div>';
      if (d.kind === 'chargeback') {
        h += '<div class="field"><span class="fl"><label for="fAmount">Monto</label>' + tip('El contracargo siempre es por el total del pago.') + '</span><input class="input num" id="fAmount" value="' + money(p.amount) + '" readonly></div>';
        h += '<div class="grid2"><div class="field"><label for="fDate">Fecha del contracargo</label><input class="input" type="date" id="fDate" min="' + iso(p.date) + '" max="' + iso(TODAY) + '" value="' + d.form.date + '"><span class="err" id="eDate"></span></div>' +
          '<div class="field"><label for="fRef">Referencia del banco</label><input class="input" id="fRef" placeholder="Ej. CBK-88213" value="' + d.form.ref + '"><span class="err" id="eRef"></span></div></div>';
      } else if (d.kind === 'revoke') {
        h += '<div class="field"><label for="fReason">Motivo</label><textarea class="input" id="fReason" rows="3" placeholder="Por qué se revoca la aprobación">' + d.form.reason + '</textarea><span class="err" id="eReason"></span></div>';
      } else {
        var cb = p.chargeback;
        h += '<div class="grid2"><div class="field"><span class="label">Contracargo del</span><b class="num">' + fmt(cb.on) + '</b></div><div class="field"><span class="label">Referencia</span><b>' + cb.ref + '</b></div></div>';
      }
      h += previewHtml(p, d.kind);
      if (d.kind !== 'reverse') h += '<div class="callout danger">' + ico('alert') + '<div>Esta acción no se puede deshacer desde acá.' + (d.kind === 'chargeback' ? ' Si el banco devuelve el contracargo, se revierte aparte.' : '') + '</div></div>';
      h += '<footer><button class="btn outline" data-act="close-dialog">Cancelar</button><button class="btn ' + (d.kind === 'reverse' ? 'gradient' : 'destructive') + (d.submitting ? ' loading' : '') + '" data-act="confirm" id="confirmBtn"' + (d.loadingPreview ? ' disabled' : '') + '>' + (d.submitting ? 'Procesando…' : m.cta) + '</button></footer>';
    }
    h += '</div></div>';
    host.innerHTML = h;
    var f = document.getElementById('dlgFocus') || document.getElementById('fDate') || document.getElementById('fReason') || document.getElementById('confirmBtn');
    if (f && !keepFocus) f.focus();
    if (d.stage === 'form') validate(false);
  }

  function validate(show) {
    var d = S.dialog; if (!d || d.stage !== 'form') return false;
    var ok = true, p = payment(d.id);
    function set(id, msg, inputId) { var e = document.getElementById(id); if (e) e.textContent = show && msg ? msg : ''; var i = document.getElementById(inputId); if (i) i.classList.toggle('bad', !!(show && msg)); }
    if (d.kind === 'chargeback') {
      var dv = d.form.date, msg = '';
      if (!dv) msg = 'Elegí la fecha del contracargo.'; else if (dv < iso(p.date)) msg = 'No puede ser anterior al pago (' + fmt(p.date) + ').'; else if (dv > iso(TODAY)) msg = 'No puede ser futura.';
      set('eDate', msg, 'fDate'); if (msg) ok = false;
      var rm = d.form.ref.trim() ? '' : 'Ingresá la referencia que informa el banco.';
      set('eRef', rm, 'fRef'); if (rm) ok = false;
    }
    if (d.kind === 'revoke') { var mm = d.form.reason.trim() ? '' : 'El motivo es obligatorio.'; set('eReason', mm, 'fReason'); if (mm) ok = false; }
    return ok;
  }

  function toast(kind, text) {
    var el = document.createElement('div');
    el.className = 'toast ' + kind;
    el.setAttribute('role', kind === 'bad' ? 'alert' : 'status');
    el.innerHTML = (kind === 'ok' ? ico('check') : kind === 'bad' ? ico('alert') : ico('info')) + '<span>' + text + '</span>';
    document.getElementById('toasts').appendChild(el);
    setTimeout(function () { el.remove(); }, 5200);
  }

  var ERR_TEXT = {
    ILLEGAL_PAYMENT_STATUS_TRANSITION: 'El estado del pago cambió. Actualizá la lista.',
    INSUFFICIENT_ACCOUNT_CREDIT: 'La cuenta no tiene crédito suficiente para revertir este pago.',
    CHARGEBACK_ALREADY_REVERSED: 'Este contracargo ya fue revertido.',
    LATE_FEE_NOTE_UNDER_REVIEW: 'Hay una nota de débito de recargo en revisión. No se aplicó ningún cambio.',
    CHARGEBACK_DATE_INVALID: 'La fecha del contracargo no es válida.'
  };

  function confirm() {
    var d = S.dialog; if (!d || d.submitting) return;
    if (!validate(true)) return;
    d.submitting = true; renderDialog(true);
    setTimeout(function () {
      var d2 = S.dialog; if (!d2) return;
      d2.submitting = false;
      var p = payment(d2.id), o = S.outcome;
      if (o === 'PAYMENT_HAS_PENDING_REFUND') {
        if (!p.refunds.some(function (r) { return r.status === 'REQUESTED'; })) p.refunds.push({ id: 73, status: 'REQUESTED', amount: 15000, on: TODAY });
        d2.stage = 'blocked'; d2.errorCode = o; toast('bad', 'El pago tiene reembolsos pendientes. Cerralos primero.'); render(); renderDialog(); return;
      }
      if (o === 'PAYMENT_ALREADY_REFUNDED') { d2.stage = 'blocked'; d2.errorCode = o; toast('bad', 'El pago ya tiene dinero devuelto.'); renderDialog(); return; }
      if (o === 'CHARGEBACK_DATE_INVALID') {
        if (d2.kind === 'chargeback') { renderDialog(true); var e = document.getElementById('eDate'); if (e) e.textContent = ERR_TEXT[o]; document.getElementById('fDate').classList.add('bad'); toast('bad', ERR_TEXT[o]); return; }
        o = 'ok';
      }
      if (ERR_TEXT[o]) { toast('bad', ERR_TEXT[o]); renderDialog(true); return; }
      if (o === '202') { p.awaiting = true; S.dialog = null; toast('info', 'Enviado a Aprobaciones. El pago queda bloqueado hasta que se resuelva (202: hoy no lo devuelve el backend).'); render(); renderDialog(); return; }
      var res = { reopened: [], settled: [], fees: 0 };
      if (d2.kind === 'reverse') {
        p.status = 'APPROVED'; var cb = p.chargeback; p.chargeback = null; p.revertedCb = cb;
        p.settle.forEach(function (s) { inv(s.id).status = s.to; res.settled.push(inv(s.id).name); });
      } else {
        p.reopen.forEach(function (r) { inv(r.id).status = r.to; res.reopened.push(inv(r.id).name); });
        p.fees.forEach(function (f) { res.fees += f.amount; });
        if (d2.kind === 'chargeback') { p.status = 'CHARGED_BACK'; p.chargeback = { id: 32, on: new Date(d2.form.date + 'T00:00:00'), ref: d2.form.ref.trim() }; p.settle = [{ id: p.invoices[0], to: 'PAID' }]; }
        else { p.status = 'REJECTED'; p.reason = d2.form.reason.trim(); }
      }
      var msg = d2.kind === 'reverse' ? 'Contracargo revertido. ' + res.settled.length + ' cuota saldada.' : (d2.kind === 'chargeback' ? 'Contracargo ' + d2.form.ref.trim() + ' registrado. ' : 'Aprobación revocada. ') + res.reopened.length + ' cuota reabierta' + (res.fees ? ', recargo repuesto ' + money(res.fees) + '.' : '.');
      S.dialog = null; toast('ok', msg); render(); renderDialog();
    }, 900);
  }

  document.addEventListener('click', function (e) {
    var t = e.target.closest('[data-act]');
    var inMenu = e.target.closest('.popover');
    if (!t) { if (!inMenu && (S.menu || S.filterOpen)) { S.menu = null; S.filterOpen = null; render(); } return; }
    var a = t.getAttribute('data-act');
    if (a === 'scrim') { if (e.target === t && S.dialog && !S.dialog.submitting) { S.dialog = null; renderDialog(); } return; }
    if (a === 'menu') { var id = +t.getAttribute('data-id'); S.menu = S.menu === id ? null : id; S.filterOpen = null; render(); return; }
    if (a === 'filter') { var k = t.getAttribute('data-key'); S.filterOpen = S.filterOpen === k ? null : k; S.menu = null; render(); return; }
    if (a === 'sort') { S.sortDir = S.sortDir === 'desc' ? 'asc' : 'desc'; render(); return; }
    if (a === 'enroll') { S.enrollOpen = !S.enrollOpen; render(); return; }
    if (a === 'theme') { S.theme = S.theme === 'dark' ? 'light' : 'dark'; document.documentElement.setAttribute('data-theme', S.theme); render(); return; }
    if (a === 'panel') { S.panelOpen = !S.panelOpen; renderPanel(); return; }
    if (a === 'role') { S.role = t.getAttribute('data-v'); render(); return; }
    if (a === 'reset') { S.data = seed(); S.dialog = null; S.menu = null; render(); renderDialog(); return; }
    if (a === 'close-dialog') { S.dialog = null; renderDialog(); return; }
    if (a === 'confirm') { confirm(); return; }
    if (a === 'go-refunds') { toast('info', 'Acá se abre la lista de reembolsos del alumno (pantalla aún sin diseñar).'); return; }
    if (a === 'close-drawer') { S.drawer = false; renderDrawer(); return; }
    if (a === 'open-dialog') {
      if (t.getAttribute('aria-disabled') === 'true') return;
      openDialog(t.getAttribute('data-kind'), +t.getAttribute('data-id')); return;
    }
  });
  document.addEventListener('change', function (e) {
    var t = e.target, a = t.getAttribute && t.getAttribute('data-act');
    if (t.id === 'outcome') { S.outcome = t.value; return; }
    if (t.id === 'notesToggle') { S.notes = t.checked; renderPanel(); return; }
    if (a === 'filter-all') { S.filters[t.getAttribute('data-key')] = null; render(); return; }
    if (a === 'filter-opt') {
      var key = t.getAttribute('data-key'), all = key === 'method' ? ['TRANSFER', 'CASH', 'CARD'] : ['APPROVED', 'CHARGED_BACK', 'REJECTED', 'REFUNDED'];
      var cur = S.filters[key] ? S.filters[key].slice() : all.slice();
      var i = cur.indexOf(t.value); if (t.checked && i < 0) cur.push(t.value); if (!t.checked && i >= 0) cur.splice(i, 1);
      S.filters[key] = cur.length === all.length ? null : cur; render(); S.filterOpen = key; render();
    }
  });
  document.addEventListener('input', function (e) {
    var d = S.dialog; if (!d) return;
    var id = e.target.id;
    if (id === 'fDate') d.form.date = e.target.value;
    if (id === 'fRef') d.form.ref = e.target.value;
    if (id === 'fReason') d.form.reason = e.target.value;
    if (d.touched) validate(true);
  });
  document.addEventListener('focusout', function (e) { if (S.dialog && S.dialog.stage === 'form' && /^f(Date|Ref|Reason)$/.test(e.target.id)) { S.dialog.touched = true; validate(true); } });
  document.addEventListener('keydown', function (e) {
    if (e.key === 'Escape') {
      if (S.dialog && !S.dialog.submitting) { S.dialog = null; renderDialog(); }
      else if (S.menu || S.filterOpen) { S.menu = null; S.filterOpen = null; render(); }
      else if (S.drawer) { S.drawer = false; renderDrawer(); }
    }
    if (e.key === 'Tab' && S.dialog) {
      var els = document.querySelectorAll('.dialog button:not([disabled]), .dialog input:not([readonly]), .dialog textarea');
      if (!els.length) return;
      var first = els[0], last = els[els.length - 1];
      if (e.shiftKey && document.activeElement === first) { e.preventDefault(); last.focus(); }
      else if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first.focus(); }
    }
  });
  document.getElementById('burger').addEventListener('click', function () { S.drawer = true; renderDrawer(); });

  render();
})();
</script>

```
