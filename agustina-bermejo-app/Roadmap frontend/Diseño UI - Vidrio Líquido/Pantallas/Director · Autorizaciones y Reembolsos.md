---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Aprobaciones (director) · Autorizaciones (administrativo) · Ficha del alumno › Reembolsos
rol: Director, Administrativo
archivo original: DirectorAutorizacionesYReembolsos.html
artifact: https://claude.ai/artifact/BdZpTUPAvkkKmkGDo49Adn
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Director · Autorizaciones y Reembolsos

Resuelve la bandeja única de `AuthorizationRequest` (cualquier operación de facturación que pida autorización: reembolsos, cancelación de facturas, contracargos, cobros con fecha anterior, descuentos, cambios de precio, notas de crédito) y el flujo de **reembolsos** (fase 04c2 del motor de facturación v2: pedir desde la ficha, seguir el estado de cada parte, marcar como hecho o fallido). Extiende [[Gestión · Cobranza y corridas]] (cuya tabla "Aprobaciones" pasa a ser solo un acceso). Hecho el 24/10/2026. **No está aprobado: lo decide Gabriel.**

## Qué muestra

Un solo Artifact con un switch de mockup (rol, pantalla, escenario de deuda vencida; no son UI real).

1. **Bandeja (director, `Aprobaciones`)**: 2 `StatCard` (Vencen en 7 días, A devolver; el contador de pendientes vive solo en el tab y el sidebar), tira de alerta si hay autorizaciones aprobadas que no se pudieron aplicar, tabs `Pendientes (n)` / `Historial`. `Table` dentro de `GlassCard` (fila clickeable y alcanzable por teclado, sin botón duplicado) con filtro estilo Excel en `Tipo` (por familia: Reembolsos, Facturas y notas, Pagos y contracargos, Descuentos y precios, Configuración; solo familias presentes), `Pedido por` y `Estado` (en historial), orden por `Vence` (default, sin vencimiento al final) o `Recibido`, búsqueda por alumno y conteo en el Historial, estados de carga (Skeleton), error con reintento y vacío (switch `Tablas` del mockup) (guión si no expira). Fila clickeable -> detalle. En mobile cada fila es una card.
2. **Bandeja (administrativo, `Autorizaciones`)**: tabs `Por decidir` (pedidos `DIRECTOR_OR_ADMINISTRATIVE` de otros, nunca los propios) / `Mis pedidos` (con `Retirar`) / `Historial`.
3. **Detalle del pedido** (página propia): bloque `Qué se pide` (alumno, datos del tipo, quién y cuándo, motivo), bloque por tipo (`Reparto por pago` para reembolsos, `Qué cambia` Hoy/Nuevo/Diferencia para cambio de precio, ninguno para el resto), `Si aprobás` con el efecto, `Rechazar` (outline, abre motivo obligatorio) y `Aprobar` (gradient, lleva el monto) sin Dialog: barra inferior fija con el monto, `Nota (opcional)` guardada como motivo de la decisión y, para tipos que no son reembolso, segundo clic de confirmación ('Confirmar aprobación'). `Historial de este pedido` (línea de tiempo). Estados de solo lectura: Aprobada, Rechazada, Retirada, Expirada y **Aprobada, no se pudo ejecutar** (`resumeOutcome = REJECTED_ON_RESUME`; probar aprobando la nota de crédito de Suárez, Valentina: el detalle se queda y muestra el estado con el motivo).
4. **Ficha del alumno › Financiero › Reembolsos**: pestañas de la ficha (Datos / Académico / Financiero) y 2 `StatCard` (Saldo a favor con lo reservado en tooltip, Reembolsable ahora = el único tope que usa también el formulario), sección con botón `Pedir reembolso` (único gradient), tabla agrupada por pedido (estado agregado: Pendiente de aprobación / Aprobado / En curso · n de m hechas / Hecho / No se pudo / Rechazado, con filtro Excel) y filas expandibles a las partes con `Marcar como hecho` (Dialog: fecha, método del pago original en solo lectura, referencia ≤120) y `No se pudo` (Dialog con motivo ≤500). Si no se puede pedir (deuda vencida D-264 o sin saldo) el botón queda deshabilitado, con `aria-describedby` a una alerta persistente con la causa y su acción. Estados de parte: Pendiente de aprobación, Listo para transferir, Hecho, No se pudo, Rechazado.
5. **Pedir reembolso** (página propia): monto con tope visible, CBU/alias (≤50) y titular (≤120) con contadores, validación inline por regla (excede saldo / excede lo devolvible por pagos manuales / destino requerido), a la derecha `Cómo se reparte` en vivo (partes por pago más nuevo primero, método, destino por parte) y `Quién lo aprueba` (administrativo: queda pendiente; director: se aprueba ahora). La plata queda reservada desde el pedido.

Patrón responsive: sidebar -> drawer bajo 900px, tabla -> cards por fila bajo 768px, grilla de 2 columnas -> 1 columna bajo 900px, tabs con scroll horizontal. Probado a 1440 y 390.

## Componentes a usar

- `PageContainer`, `Sidebar`/`MobileMenu` (ítem existente `aprobaciones`; el administrativo suma `Autorizaciones` en el grupo Facturación), `TopHeader`, `Breadcrumb`, `ThemeToggle`, `NotificationBell`.
- `GlassCard`, `StatCard`, `Tabs`/`TabsList variant="segmented"` (contador en el label), `Table` (+ `SortableColumnHeader`), `StatusPill` (Pendiente warning, Aprobada success, Rechazada danger, Retirada/Expirada neutral, "No se pudo ejecutar" danger; partes: Aprobado accent, Hecho success, No se pudo danger, Rechazado neutral), `EmptyState` (vacío distinto de "nada coincide con el filtro"), `Skeleton`, `Stagger`, `Paginador`, `StablePageHeight`.
- `Button` (`gradient` único por vista, `outline`, `destructive`, `ghost`, `loading`), `Input`, `Textarea`, `Label`, `Dialog`, `toast`, `InfoTip` (explicaciones en tooltip), `UnavailableRequestState` (pedido inexistente).
- `ModalMotivo` (rechazar y "No se pudo"): **modificar** para aceptar título, descripción y variante de botón (hoy tiene "Rechazar trámite" fijo y el botón gradient).
- Filtros de columna estilo Excel: `AnioColumnFilter`/`EstadoColumnFilter` hoy son de dominio alumno y de selección única -> **componente nuevo compartido** `ColumnFilter` multi-selección con valores presentes en los datos (en `components/table/`).
- **Componente nuevo:** `AuthorizationRequestDetail` (cáscara genérica con slot por tipo de bloque), `RefundPartsTable` (compartida entre el detalle y la ficha, va a `components/billing/`), `RefundSplitPreview` (vista previa del reparto), `CompleteRefundDialog`, `Timeline` de historial del pedido (ya previsto como `CollectionStatusTimeline` en el mockup de Cobranza: unificar).
- Dependencia: **`@tanstack/react-table` v8 no está en `package.json`** (hoy los filtros y el orden son a mano). El pedido de usar TanStack v8 implica agregarla; requiere aprobación aparte.
- `src/lib/aprobaciones.js`: sumar el `displayStatus` derivado (Aprobada, Rechazada, Retirada, Expirada, Aprobada no se pudo ejecutar) y los códigos de error de billing.

## Endpoints que consume

Existen (verificado en `origin/develop`):
- `POST /authorization-requests/{id}/approve` y `/reject` (cuerpo opcional `{decisionReason}`) y `POST /authorization-requests/{id}/withdraw`. Respuesta: `{id, operationType, status, resumeOutcome}`.
- `POST /me/refund-requests` (alumno, siempre pendiente) y `POST /students/{id}/refund-requests` (`{amount, destinationAccount, destinationHolder}`; 201 si director, 202 con `authorizationRequestId` si administrativo).
- `POST /refunds/{id}/completion` (`{completedOn, reference, methodType}`) y `/failure` (`{reason}`); `GET /students/{id}/refunds` y `GET /me/refunds` (una fila por **parte**: `refundRequestId`, `paymentId`, `status`, `methodType`, `amount`, `destinationAccount`, `destinationHolder`, `authorizationRequestId`, fechas, `completionReference`, `failureReason`, `rejectionReason`).

**Endpoint a crear (no existen, el mockup los supone):**
- `GET /authorization-requests` con filtros (`status`, `operationType`/familia, `requestedBy`, `mine`, `decidable`) y paginación: **no hay listado** (el controller solo tiene approve/reject/withdraw; el repositorio solo `findByStatusAndExpiresOnLessThanEqual`).
- `GET /authorization-requests/{id}`: detalle con descriptor ya armado por el backend (`requestLines`, `effectLines`, `detailBlock` con `REFUND_PARTS`/`CHANGE`/`NONE`, `requestedBy` y rol, `decidedBy/At/Reason`, `expiresOn`, `requiredRole`, `resumeOutcome`, `statusChanges`). `operationPayload` es jsonb: el front no debe parsear 29 formas.
- Vista previa del reparto de un reembolso (pagos devolvibles por alumno, con método, devolvible y cuenta registrada) o endpoint de pagos devolvibles; sin eso la previa en vivo no se puede calcular en el front.
- Agrupación de partes por `refundRequestId` (hoy el listado devuelve filas sueltas; se agrupa en el front o se expone el pedido).
- Saldo a favor, reservado y disponible para reembolsar por alumno (tarjetas de la ficha) y la causa del bloqueo D-264 con el monto vencido.
- Gap de backend detectado (fuera del diseño): `AuthorizationRequestDecider.requireAuthorizedDecider` no valida que quien decide sea distinto de quien pidió; en el mockup el administrativo nunca ve sus propios pedidos en "Por decidir".

## Preguntas abiertas para Gabriel

1. ¿La bandeja única va bajo `Aprobaciones` (hub existente con una 4ª sección "Operaciones de facturación") y la tabla de Aprobaciones del mockup de Cobranza se degrada a una `StatCard` con link? Es un cambio a un mockup ya aprobado.
2. Aprobar sin confirmación extra (el detalle y el monto en el botón son la confirmación): ¿te sirve, o preferís Dialog para todos los tipos?
3. ¿Aprobamos agregar `@tanstack/react-table` v8 (hoy no está instalada) para estas tablas con filtros en el encabezado?
4. ¿El administrativo puede decidir pedidos `DIRECTOR_OR_ADMINISTRATIVE` de otros administrativos desde "Por decidir"? Hoy el backend lo permite.
5. ¿Y el alumno? Existen `POST /me/refund-requests` y `GET /me/refunds`: ¿mockeo su versión en "Cuenta corriente" del alumno como pantalla aparte?
6. Reembolso hecho por pasarela (Mercado Pago/dLocal) queda fuera de 04c2a: ¿el diseño lo anticipa (parte "Pendiente de pasarela") o se deja para 04c2b?
7. Expiración: el mockup muestra "En N días" desde `expiresOn`. ¿Qué plazo real tienen los pedidos (el de 7 días del mockup es un supuesto)?
8. ¿Se quiere "Aprobar y ver el siguiente" en el detalle para recorrer la cola?
9. `<input type="date">` nativo o un `DatePicker` nuevo para la fecha de "Marcar como hecho" (no hay uno en `ui/`).
10. TanStack: ¿agregamos `@tanstack/react-table` junto con un `DataTable` compartido (migrando las tablas actuales en fases) o entregamos esta pantalla con `ColumnFilter` + `useOrdenamiento` y dejamos TanStack como deuda técnica?
11. `--danger-ink` no existe en `tokens.css`: `--danger` sobre `--danger-bg` da ~4,2:1; ¿se agrega el token?
12. En "Aprobar": ¿alcanza la confirmación en dos pasos y la nota, o se quiere un "Deshacer" por tipo reversible?


## Revisión ux-advisor

Se hicieron dos pasadas: una previa (antes de construir) y una sobre el mockup terminado.

### Pasada previa

Incorporado:
- Un solo Artifact con switch de rol y de pantalla (separado visualmente de la app).
- Una sola bandeja bajo `Aprobaciones` (4ª sección "Operaciones de facturación" del hub existente); la tabla de Aprobaciones del mockup de Cobranza se degrada a una `StatCard` con link. **Cambio a un mockup ya aprobado: pendiente de tu OK.**
- Aprobar sin Dialog (el detalle es la confirmación); sin botón Aprobar en las filas; sin decisiones masivas (no hay volumen y mueven plata).
- Cáscara genérica + 3 bloques tipados (`REFUND_PARTS`, `CHANGE` Hoy/Nuevo/Diferencia, `NONE`); el texto del detalle lo arma el backend (el front no parsea `operationPayload`).
- `displayStatus` derivado con "Aprobada, no se pudo ejecutar" (`REJECTED_ON_RESUME`) como estado propio: tira de alerta en la bandeja y el detalle se queda en pantalla con el motivo (no navega).
- Administrativo: tabs `Por decidir` / `Mis pedidos` / `Historial`; en "Por decidir" nunca aparecen los propios.
- Filtro `Tipo` por 5 familias con valores presentes en los datos (no el enum completo).
- Reembolso: destino por parte con label condicional del CBU, vista previa de reparto, tope visible, "Marcar como hecho" en Dialog y "No se pudo" con motivo, deshabilitado con causa visible (no solo tooltip), historial del pedido (línea de tiempo), estados vacíos diferenciados, mobile en cards.

Descartado o diferido:
- Reusar `BandejaTramites` (filas-link con toolbar): se eligió `Table` con filtros en el encabezado porque esta cola tiene columnas (Monto, Vence, Pedido por) y tipos heterogéneos; queda anotado como decisión explícita para la spec.
- Filtro Tipo multi-select de 2 niveles (tipos exactos dentro de cada familia): evolución futura, hoy filtra por familia.

### Pasada sobre el mockup terminado

Incorporado:
- Un solo tope de dinero ("Reembolsable ahora" = mínimo entre saldo sin reservar y lo devolvible por pagos manuales) en tarjeta, subtítulo, ayuda del campo y error.
- Texto de estados con tokens `--warning-ink` / `--success-ink` (contraste); sin token `--danger-ink` en el repo (anotado abajo).
- Estados de carga (Skeleton) y error con reintento en ambas tablas.
- Aprobación con `Nota (opcional)` y confirmación en dos pasos para tipos que no son reembolso; se eliminó el Dialog de aprobar.
- Chevron de expandir que no funcionaba; filtros calculados sobre el mismo conjunto que se muestra; encabezado de tabla opaco; fila accesible por teclado (Enter) y `aria-sort`; Escape cierra el popover de filtro.
- Se quitó el contador de pendientes duplicado (StatCard, campana); "Monto en juego" pasó a "A devolver" (solo reembolsos).
- Estado de la parte "Aprobado" renombrado a "Listo para transferir" (no choca con "Aprobada" del pedido).
- Barra inferior fija (`paybar`) con las acciones en el detalle y en "Pedir reembolso" (la previa ya no queda después del botón en mobile).
- Cards mobile con los mismos datos y la acción Retirar; búsqueda y conteo en Historial; método de la parte en solo lectura (se quitó el select validado); "Ver pedido" también para quien lo pidió; "No se pudo aplicar" con salida ("Cargar el pedido de nuevo"); explicación de por qué el administrativo puede decidir algunos pedidos; pestañas de la ficha para no perder contexto.

Descartado o diferido (a decidir en la spec):
- Reemplazar el pill, el tooltip (`.tip`) y el botón de volver propios del mockup por `StatusPill`, `InfoTip` y `Breadcrumb`: son réplicas del mockup, la implementación usa los reales.
- Deshacer tras aprobar: no se ofrece (la operación se ejecuta); se compensa con confirmación en dos pasos y nota.
- Limpiar CSS heredado del mockup de Cobranza (clases sin uso) y unificar los dos breakpoints de cards: son del archivo del mockup, no de la implementación.
- `<input type="date">` nativo en "Marcar como hecho": no hay `DatePicker` en `ui/`; decisión pendiente (pregunta 9).
- `ColumnFilter` multi-selección necesita `Popover` (portal) y el `checkbox` de shadcn (`npx shadcn add checkbox`, no existe hoy en `ui/`); el popover del mockup es absoluto y se recortaría dentro de `overflow-x`.
- Retorno de foco al cerrar Dialog/popover: criterio de aceptación de la implementación (con `Dialog` [ui] viene gratis).
- Decisión sobre TanStack v8: la dependencia es defendible solo junto con un `DataTable` compartido que migre las tablas existentes; alternativa sin dependencia: `ColumnFilter` + `useOrdenamiento`.

## Código fuente

```html
<title>Aprobaciones y reembolsos</title>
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

:root { --font-mono: var(--font-body); }
.amt { font-weight: 700; }
.tip { position: relative; display: inline-grid; place-items: center; width: 16px; height: 16px; color: var(--ink-faint); cursor: help; vertical-align: middle; margin-left: 4px; }
.tip svg { width: 15px; height: 15px; }
.tip::after { content: attr(data-tip); position: absolute; left: 50%; bottom: calc(100% + 8px); transform: translateX(-50%); width: max-content; max-width: 260px; padding: 8px 11px; border-radius: 11px; background: var(--dialog-bg); border: 1px solid var(--border); box-shadow: 0 16px 40px -14px oklch(20% 0.05 260 / 0.45); color: var(--ink); font-size: 12.5px; font-weight: 500; line-height: 1.4; text-transform: none; letter-spacing: 0; white-space: normal; text-align: left; opacity: 0; pointer-events: none; transition: opacity .15s ease; z-index: 30; }
.tip:hover::after, .tip:focus-visible::after { opacity: 1; }
.rowlink { cursor: pointer; }
.sortbtn { display: inline-flex; align-items: center; gap: 4px; background: none; border: 0; padding: 0; font: inherit; color: inherit; letter-spacing: inherit; text-transform: inherit; cursor: pointer; }
.sortbtn svg { width: 12px; height: 12px; }
.sortbtn.on { color: var(--accent); }
.stack-sm { display: flex; flex-direction: column; gap: 2px; }
.famtag { font-size: 11px; color: var(--ink-faint); font-weight: 600; }
.sub-table { width: 100%; }
.partsbox { padding: 4px 20px 16px 44px; background: color-mix(in oklch, var(--neutral-bg) 45%, transparent); }
.partsbox table { font-size: 13px; }
.partsbox thead th { background: transparent; position: static; padding: 8px 10px; }
.partsbox tbody td { padding: 10px; }
.countline { display: flex; justify-content: space-between; align-items: center; gap: 8px; }
.countline small { color: var(--ink-faint); font-size: 11.5px; }
.countline small.bad { color: var(--danger); font-weight: 700; }
.input.bad { border-color: var(--danger); }
.errmsg { color: var(--danger); font-size: 12.5px; font-weight: 600; min-height: 0; }
.errmsg code { font-size: 11px; color: var(--ink-faint); font-weight: 500; margin-left: 4px; }
.part { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 4px 14px; padding: 12px 14px; border-radius: 14px; background: var(--neutral-bg); }
.part .pn { font-weight: 700; font-size: 13.5px; }
.part .pd { grid-column: 1 / -1; color: var(--ink-soft); font-size: 12.5px; }
.part .pamt { font-weight: 700; text-align: right; font-variant-numeric: tabular-nums; }
.part small { color: var(--ink-faint); font-size: 12px; }
.approver { display: flex; gap: 12px; align-items: center; padding: 12px 14px; border-radius: 14px; border: 1px solid var(--border); }
.approver .aic { width: 34px; height: 34px; border-radius: 11px; display: grid; place-items: center; background: var(--warning-bg); color: var(--warning); flex-shrink: 0; }
.approver.direct .aic { background: var(--success-bg); color: var(--success); }
.approver .aic svg { width: 18px; height: 18px; }
.approver b { display: block; font-size: 13.5px; }
.approver small { color: var(--ink-faint); font-size: 12.5px; }
.strip { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 12px; }
.dlg .sumbox { padding: 10px 12px; border-radius: 12px; background: var(--neutral-bg); font-size: 13px; display: flex; flex-direction: column; gap: 4px; }
.dlg .sumbox span { display: flex; justify-content: space-between; gap: 12px; }
.dlg .sumbox span b { font-variant-numeric: tabular-nums; }
.dlg select.input { appearance: none; }
.main { padding-bottom: 4px; }
.sticky-actions { display: flex; justify-content: flex-end; gap: 8px; flex-wrap: wrap; }
.statuswrap { display: inline-flex; align-items: center; gap: 4px; }
.mockbar .grp { display: inline-flex; align-items: center; gap: 6px; flex-wrap: wrap; }
.sec-head { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; padding: 16px 20px; border-bottom: 1px solid var(--border); }
.sec-head h2 { margin: 0; font-family: var(--font-head); font-size: 16px; font-weight: 600; }
.sec-head small { display: block; color: var(--ink-faint); font-size: 12.5px; margin-top: 2px; font-weight: 500; font-family: var(--font-body); }
.empty .eico.neutral { background: var(--neutral-bg); color: var(--ink-faint); }
.numcol { text-align: right; }
.disabled-wrap { display: inline-flex; }
.fa { font-variant-numeric: tabular-nums; }
@media (prefers-reduced-motion: reduce) { * { animation: none !important; transition: none !important; } }
html, body { overflow-x: clip; }
:root { --warning-ink: oklch(40% 0.1 78); --success-ink: oklch(36% 0.09 155); }
@media (prefers-color-scheme: dark) { :root:not([data-theme='light']) { --warning-ink: oklch(82% 0.13 78); --success-ink: oklch(80% 0.14 155); } }
:root[data-theme='dark'] { --warning-ink: oklch(82% 0.13 78); --success-ink: oklch(80% 0.14 155); }
.pill.warning { color: var(--warning-ink); }
.pill.success { color: var(--success-ink); }
.stat .sval.warning { color: var(--warning-ink); }
.stat .sval.success { color: var(--success-ink); }
thead th { background: var(--dialog-bg) !important; }
.rowlink:focus-visible { outline: 2px solid var(--accent); outline-offset: -2px; }
.rowchev { color: var(--ink-faint); display: inline-grid; }
.rowchev svg { width: 16px; height: 16px; transform: rotate(-90deg); }
.paybar .grow { flex: 1; min-width: 160px; }
.paybar .grow b { font-size: 15px; font-variant-numeric: tabular-nums; }
.paybar .grow small { display: block; color: var(--ink-faint); font-size: 12px; }
.noteinput { width: 100%; }
.stats2 { grid-template-columns: repeat(2, minmax(0, 1fr)); }
.strip2 { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px; }
.fakeTabs { opacity: .9; }
@media (max-width: 640px) { .strip2, .stats2 { grid-template-columns: minmax(0, 1fr); } }
@media (max-width: 640px) {
  .tip::after { left: auto; right: -10px; transform: none; max-width: 220px; }
  .strip { grid-template-columns: minmax(0, 1fr); }
  .partsbox { padding: 4px 12px 14px 12px; }
  .sec-head .btn { width: 100%; }
}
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
  back: '<path d="M19 12H5"/><path d="M12 19l-7-7 7-7"/>',
  info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  check: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16 10"/>',
  warn: '<path d="M12 3l9.5 17h-19z"/><path d="M12 10v4M12 17h.01"/>',
  x: '<circle cx="12" cy="12" r="9"/><path d="M9 9l6 6M15 9l-6 6"/>',
  search: '<circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/>',
  filter: '<path d="M3 5h18l-7 8v6l-4 2v-8z"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  sort: '<path d="M8 4v16M8 4L4 8M8 4l4 4M16 20V4M16 20l-4-4M16 20l4-4"/>',
  inbox: '<path d="M3 13l3-8h12l3 8"/><path d="M3 13v6a1 1 0 0 0 1 1h16a1 1 0 0 0 1-1v-6h-5l-1.5 2.5h-5L8 13z"/>',
  list: '<path d="M8 6h13M8 12h13M8 18h13M3.5 6h.01M3.5 12h.01M3.5 18h.01"/>',
  shield: '<path d="M12 3l8 4v5c0 5-3.4 8.4-8 9-4.6-.6-8-4-8-9V7z"/>',
  receipt: '<path d="M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2z"/><path d="M9 8h6M9 12h6"/>'
};
const svg = (n, extra = '') => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" ${extra}>${ICONS[n]}</svg>`;
const money = (n) => '$' + Math.abs(n).toLocaleString('es-AR', { maximumFractionDigits: 0 });
const pill = (tone, label, dot = true) => `<span class="pill ${tone}">${dot ? '<span class="dot"></span>' : ''}${label}</span>`;
const esc = (s) => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const tip = (t) => `<span class="tip" tabindex="0" role="img" aria-label="${esc(t)}" data-tip="${esc(t)}">${svg('info')}</span>`;
const TODAY = '24/10/2026';

const TYPES = {
  ISSUE_REFUND: ['Reembolso', 'Reembolsos'], COMPLETE_REFUND: ['Reembolso hecho', 'Reembolsos'], FAIL_REFUND: ['Reembolso fallido', 'Reembolsos'],
  CANCEL_INVOICE: ['Cancelar factura', 'Facturas y notas'], CANCEL_INVOICES_AFTER_WITHDRAWAL: ['Cancelar facturas por baja', 'Facturas y notas'], ISSUE_CREDIT_NOTE: ['Nota de crédito', 'Facturas y notas'],
  ISSUE_LATE_FEE_DEBIT_NOTE: ['Nota de débito por mora', 'Facturas y notas'], ISSUE_LATE_FEE_CORRECTION_CREDIT_NOTE: ['Corrección de mora', 'Facturas y notas'], ISSUE_INVOICE: ['Emitir factura', 'Facturas y notas'],
  REGISTER_PAYMENT: ['Cobro con fecha anterior', 'Pagos y contracargos'], REGISTER_CHARGEBACK: ['Contracargo', 'Pagos y contracargos'], REVERSE_CHARGEBACK: ['Revertir contracargo', 'Pagos y contracargos'],
  REVOKE_BANK_TRANSFER_APPROVAL: ['Anular aprobación de transferencia', 'Pagos y contracargos'], ALLOCATE_ACCOUNT_CREDIT: ['Imputar saldo a favor', 'Pagos y contracargos'],
  GRANT_STUDENT_DISCOUNT: ['Beca o descuento', 'Descuentos y precios'], REVOKE_STUDENT_DISCOUNT: ['Quitar descuento', 'Descuentos y precios'], CREATE_DISCOUNT_DEFINITION: ['Nuevo descuento', 'Descuentos y precios'],
  CHANGE_PRICE: ['Cambio de precio', 'Descuentos y precios'], CANCEL_PRICE_VERSION: ['Cancelar precio', 'Descuentos y precios'],
  CHANGE_BILLING_CONFIGURATION: ['Cambio de configuración', 'Configuración'], CREATE_LATE_PAYMENT_SETTINGS: ['Reglas de mora', 'Configuración']
};
const STATUS = {
  PENDING: ['warning', 'Pendiente'], APPROVED: ['success', 'Aprobada'], REJECTED: ['danger', 'Rechazada'], WITHDRAWN: ['neutral', 'Retirada'], EXPIRED: ['neutral', 'Expirada'], FAILED_ON_RESUME: ['danger', 'No se pudo ejecutar']
};
const statusKey = (r) => r.status === 'APPROVED' && r.resume === 'REJECTED_ON_RESUME' ? 'FAILED_ON_RESUME' : r.status;
const statusPill = (r) => { const [t, l] = STATUS[statusKey(r)]; return pill(t, l); };

const REQUESTS = [
  { id: 'a1', type: 'ISSUE_REFUND', student: 'Ledesma, Florencia', summary: 'Devolver saldo a favor, 2 pagos', amount: 120000, by: 'Romina Castro', byRole: 'Administrativa', when: '22/10/2026', whenN: 20261022, left: 5, reason: 'La alumna dejó la carrera y pidió que le devuelvan el saldo a favor. Trajo el pedido firmado.', status: 'PENDING',
    facts: [['Alumno', 'Ledesma, Florencia · DNI 43.051.776'], ['Pedido', 'Reembolso de $120.000 sobre un saldo a favor de $310.000'], ['Destino', 'CBU 0170099220000067890123 · Florencia Ledesma']],
    parts: [{ pay: '20/10 · Transferencia', method: 'Transferencia', amount: 50000, dest: 'Cuenta del comprobante · ••••4521' }, { pay: '08/10 · Efectivo', method: 'Efectivo', amount: 40000, dest: 'CBU 0170…0123 · Florencia Ledesma' }, { pay: '03/09 · Transferencia', method: 'Transferencia', amount: 30000, dest: 'Cuenta del comprobante · ••••4521' }],
    effects: [['success', 'Las 3 partes pasan a <b>Aprobado</b> y quedan listas para transferir.'], ['neutral', 'La plata ya está reservada desde el pedido: el saldo disponible no cambia.'], ['neutral', 'Si rechazás, los $120.000 vuelven a estar disponibles.']] },
  { id: 'a2', type: 'CANCEL_INVOICE', student: 'Benítez, Joaquín', summary: 'Cuota octubre 2026 · Radiología', amount: 520000, by: 'Romina Castro', byRole: 'Administrativa', when: '21/10/2026', whenN: 20261021, left: 4, reason: 'La cuota se emitió con la carrera equivocada. El alumno cursa Enfermería y ya tiene su cuota correcta.', status: 'PENDING',
    facts: [['Alumno', 'Benítez, Joaquín · DNI 39.874.006'], ['Factura', 'F-00002201 · cuota octubre 2026 · Radiología'], ['Estado', 'Vencida el 10/10/2026'], ['Importe', '$520.000']],
    effects: [['success', 'La factura queda <b>Cancelada</b> y deja de contar como deuda.'], ['neutral', 'El saldo de Joaquín pasa de Debe $1.040.000 a Debe $520.000.'], ['neutral', 'Se frena el recargo por mora de esta cuota.']] },
  { id: 'a3', type: 'REGISTER_CHARGEBACK', student: 'Gómez, Martín', summary: 'Pago de Mercado Pago del 12/10', amount: 260000, by: 'Hernán Ruiz', byRole: 'Administrativo', when: '20/10/2026', whenN: 20261020, left: null, reason: 'Mercado Pago avisó la devolución del cobro por desconocimiento del titular de la tarjeta.', status: 'PENDING',
    facts: [['Alumno', 'Gómez, Martín · DNI 41.902.554'], ['Pago', 'Mercado Pago · 12/10/2026'], ['Importe', '$260.000'], ['Cubría', 'Cuota septiembre y octubre 2026']],
    effects: [['warning', 'El pago se <b>revierte</b> y las 2 cuotas vuelven a estar impagas con su vencimiento original.'], ['neutral', 'Martín pasa a Debe $1.150.000, con $600.000 vencidos.']] },
  { id: 'a4', type: 'REGISTER_PAYMENT', student: 'Fernández, Lucía', summary: 'Cobro en efectivo del 03/10', amount: 180000, by: 'Romina Castro', byRole: 'Administrativa', when: '19/10/2026', whenN: 20261019, left: 2, reason: 'Pagó en mostrador el 3/10 y el recibo se cargó recién hoy. Adjunto el recibo 0042.', status: 'PENDING',
    facts: [['Alumno', 'Fernández, Lucía · DNI 43.770.120'], ['Cobro', 'Efectivo · recibo 0042'], ['Fecha del cobro', '03/10/2026 (21 días atrás)'], ['Importe', '$180.000']],
    effects: [['success', 'El cobro se registra con fecha <b>03/10/2026</b> y salda la cuota de septiembre.'], ['neutral', 'Se anula el recargo por mora generado entre el 03/10 y hoy.']] },
  { id: 'a5', role: 'DIRECTOR_OR_ADMINISTRATIVE', type: 'GRANT_STUDENT_DISCOUNT', student: 'Medina, Sofía', summary: 'Beca 50% · Enfermería', amount: null, by: 'Hernán Ruiz', byRole: 'Administrativo', when: '18/10/2026', whenN: 20261018, left: null, reason: 'Resolución de becas 14/2026. Corresponde desde la cuota de noviembre.', status: 'PENDING',
    facts: [['Alumna', 'Medina, Sofía · DNI 42.660.418'], ['Descuento', 'Beca 50%'], ['Desde', 'Cuota noviembre 2026'], ['Cuota actual', '$467.500']],
    effects: [['success', 'Las cuotas desde noviembre se emiten a <b>$233.750</b>.'], ['neutral', 'Las cuotas ya emitidas no cambian.']] },
  { id: 'a6', type: 'CHANGE_PRICE', student: 'Todos los inscriptos', summary: 'Cuota Radiología 2027', amount: null, by: 'Laura Vega', byRole: 'Administrativa', when: '17/10/2026', whenN: 20261017, left: 12, reason: 'Aumento anual acordado con la dirección en la reunión del 10/10.', status: 'PENDING',
    facts: [['Concepto', 'Cuota mensual · Radiología'], ['Vigente desde', '01/01/2027']], change: [['Precio de la cuota', '$520.000', '$585.000', '+$65.000 (+12,5%)'], ['Alumnos alcanzados', '84', '84', 'Sin cambio']],
    effects: [['warning', 'Las cuotas de 2027 de <b>84 alumnos</b> se emiten con el precio nuevo.'], ['neutral', 'Las facturas ya emitidas no cambian.']] },
  { id: 'a7', failOnApprove: true, type: 'ISSUE_CREDIT_NOTE', student: 'Suárez, Valentina', summary: 'Error de facturación · cuota octubre', amount: 467500, by: 'Romina Castro', byRole: 'Administrativa', when: '16/10/2026', whenN: 20261016, left: null, reason: 'Se emitió la cuota a una alumna suspendida desde el 10/10.', status: 'PENDING',
    facts: [['Alumna', 'Suárez, Valentina · DNI 42.318.907'], ['Factura', 'F-00002104 · cuota octubre 2026'], ['Motivo', 'Error de facturación'], ['Importe', '$467.500']],
    effects: [['success', 'Se emite la nota de crédito y la factura queda <b>Cancelada</b>.'], ['neutral', 'El saldo de Valentina pasa de Debe $1.567.500 a Debe $1.100.000.']] },
  { id: 'h1', type: 'ISSUE_REFUND', student: 'Acosta, Nicolás', summary: 'Devolver saldo a favor, 1 pago', amount: 35000, by: 'Romina Castro', byRole: 'Administrativa', when: '09/10/2026', whenN: 20261009, left: null, reason: 'Pagó de más una cuota y pidió la devolución.', status: 'APPROVED', resume: 'PROCESSED', decBy: 'Agustina Bermejo', decAt: '10/10/2026', decReason: '',
    facts: [['Alumno', 'Acosta, Nicolás · DNI 40.982.513'], ['Pedido', 'Reembolso de $35.000']], parts: [{ pay: '05/10 · Transferencia', amount: 35000, dest: 'Cuenta del comprobante · ••••7710' }], effects: [] },
  { id: 'h2', type: 'ISSUE_REFUND', student: 'Paz, Agustín', summary: 'Devolver saldo a favor, 1 pago', amount: 60000, by: 'Hernán Ruiz', byRole: 'Administrativo', when: '02/10/2026', whenN: 20261002, left: null, reason: 'El alumno pidió devolución por la reserva de lugar.', status: 'REJECTED', decBy: 'Agustina Bermejo', decAt: '03/10/2026', decReason: 'La reserva de lugar no es reembolsable según el reglamento.',
    facts: [['Alumno', 'Paz, Agustín · DNI 41.337.290'], ['Pedido', 'Reembolso de $60.000']], parts: [{ pay: '28/09 · Efectivo', amount: 60000, dest: 'CBU 0720…4410 · Agustín Paz' }], effects: [] },
  { id: 'h3', type: 'CANCEL_INVOICE', student: 'Herrera, Tomás', summary: 'Cuota septiembre 2026', amount: 467500, by: 'Romina Castro', byRole: 'Administrativa', when: '28/09/2026', whenN: 20260928, left: null, reason: 'Duplicada.', status: 'WITHDRAWN', decBy: 'Romina Castro', decAt: '28/09/2026', decReason: '',
    facts: [['Alumno', 'Herrera, Tomás · DNI 40.115.873'], ['Factura', 'F-00001988 · cuota septiembre 2026'], ['Importe', '$467.500']], effects: [] },
  { id: 'h4', type: 'ISSUE_REFUND', student: 'Ríos, Camila', summary: 'Devolver saldo a favor, 1 pago', amount: 100000, by: 'Romina Castro', byRole: 'Administrativa', when: '12/09/2026', whenN: 20260912, left: null, reason: 'Pidió el saldo a favor.', status: 'EXPIRED', decBy: 'Sistema', decAt: '19/09/2026', decReason: 'Venció el plazo de 7 días sin decisión.',
    facts: [['Alumna', 'Ríos, Camila · DNI 44.208.331'], ['Pedido', 'Reembolso de $100.000']], parts: [{ pay: '01/09 · Transferencia', amount: 100000, dest: 'Cuenta del comprobante · ••••3302' }], effects: [] },
  { id: 'h5', type: 'ISSUE_CREDIT_NOTE', student: 'Gómez, Martín', summary: 'Beca retroactiva', amount: 233750, by: 'Hernán Ruiz', byRole: 'Administrativo', when: '05/09/2026', whenN: 20260905, left: null, reason: 'Beca retroactiva de agosto.', status: 'APPROVED', resume: 'REJECTED_ON_RESUME', decBy: 'Agustina Bermejo', decAt: '06/09/2026', decReason: '', resumeMsg: 'La cuota ya estaba pagada cuando se aprobó, entonces no se pudo emitir la nota. Pedí una nueva sobre el pago.',
    facts: [['Alumno', 'Gómez, Martín · DNI 41.902.554'], ['Factura', 'F-00001903 · cuota agosto 2026'], ['Importe', '$233.750']], effects: [] }
];

const REFUNDS = [
  { id: 'R-0412', on: '22/10/2026', by: 'Romina Castro', total: 120000, auth: 'a1', parts: [
    { pay: '20/10 · Transferencia', method: 'Transferencia', amount: 50000, dest: '••••4521 · Florencia Ledesma', st: 'REQUESTED' },
    { pay: '08/10 · Efectivo', method: 'Efectivo', amount: 40000, dest: '0170…0123 · Florencia Ledesma', st: 'REQUESTED' },
    { pay: '03/09 · Transferencia', method: 'Transferencia', amount: 30000, dest: '••••4521 · Florencia Ledesma', st: 'REQUESTED' }] },
  { id: 'R-0398', on: '15/10/2026', by: 'Agustina Bermejo', total: 200000, parts: [
    { pay: '12/10 · Transferencia', method: 'Transferencia', amount: 150000, dest: '••••4521 · Florencia Ledesma', st: 'COMPLETED', done: '16/10/2026', ref: 'TRF-88213' },
    { pay: '30/09 · Efectivo', method: 'Efectivo', amount: 50000, dest: '0170…0123 · Florencia Ledesma', st: 'APPROVED' }] },
  { id: 'R-0361', on: '24/09/2026', by: 'Romina Castro', total: 40000, parts: [
    { pay: '10/09 · Transferencia', method: 'Transferencia', amount: 40000, dest: '0110…8890 · Florencia Ledesma', st: 'FAILED', why: 'El banco rechazó la transferencia: el CBU no existe.' }] },
  { id: 'R-0340', on: '10/09/2026', by: 'Hernán Ruiz', total: 30000, parts: [
    { pay: '28/08 · Efectivo', method: 'Efectivo', amount: 30000, dest: '0170…0123 · Florencia Ledesma', st: 'REJECTED', why: 'Pedido duplicado de R-0339.' }] }
];
const PART_ST = { REQUESTED: ['warning', 'Pendiente de aprobación'], APPROVED: ['accent', 'Listo para transferir'], COMPLETED: ['success', 'Hecho'], FAILED: ['danger', 'No se pudo'], REJECTED: ['neutral', 'Rechazado'] };
const refundAgg = (r) => {
  const sts = new Set(r.parts.map(p => p.st));
  if (sts.size === 1) { const k = r.parts[0].st; return { key: k, tone: PART_ST[k][0], label: PART_ST[k][1] }; }
  const done = r.parts.filter(p => p.st === 'COMPLETED').length;
  return { key: 'PROGRESS', tone: 'warning', label: `En curso · ${done} de ${r.parts.length} hechas` };
};
const AGG_LABELS = { REQUESTED: 'Pendiente de aprobación', APPROVED: 'Listo para transferir', PROGRESS: 'En curso', COMPLETED: 'Hecho', FAILED: 'No se pudo', REJECTED: 'Rechazado' };

const PAYMENTS = [
  { pay: '20/10 · Transferencia', method: 'Transferencia', avail: 50000, dest: 'Cuenta del comprobante · ••••4521', fromReceipt: true },
  { pay: '08/10 · Efectivo', method: 'Efectivo', avail: 40000, dest: null, fromReceipt: false },
  { pay: '03/09 · Transferencia', method: 'Transferencia', avail: 30000, dest: 'Cuenta del comprobante · ••••4521', fromReceipt: true }
];
const CREDIT = { favor: 310000, reserved: 170000, get free() { return this.favor - this.reserved; }, refundable: 120000 };

const state = { role: 'director', view: 'inbox', tab: 'pending', detail: null, sort: 'due', dir: 'asc', search: '', load: 'ok', confirmApprove: null, filters: { type: null, by: null, status: null }, filterOpen: null, drawer: false, dialog: null, overdue: false, expanded: new Set(['R-0398']), decided: {}, myName: 'Romina Castro' };
const DIRECTOR_NAME = 'Agustina Bermejo';

const NAV = {
  administrativo: [
    { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'alumnos', label: 'Alumnos', icon: 'users' }, { id: 'personal', label: 'Personal', icon: 'usercog' },
    { group: 'Facturación' }, { id: 'cobranza', label: 'Cobranza', icon: 'wallet' }, { id: 'pedidos', label: 'Autorizaciones', icon: 'inbox' }, { id: 'corridas', label: 'Corridas', icon: 'refresh' }, { id: 'configuracion', label: 'Configuración', icon: 'sliders' },
    { id: 'constancias', label: 'Constancias', icon: 'file' }, { id: 'asistencia', label: 'Solicitudes de asistencia', icon: 'calcheck' }, { id: 'banco', label: 'Banco de materias', icon: 'book' }
  ],
  director: [
    { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'alumnos', label: 'Alumnos', icon: 'users' }, { id: 'personal', label: 'Personal', icon: 'usercog' },
    { id: 'aprobaciones', label: 'Aprobaciones', icon: 'checkc' }, { id: 'banco', label: 'Banco de materias', icon: 'book' }, { id: 'esquemas', label: 'Esquemas de evaluación', icon: 'clip' }, { id: 'financiero', label: 'Financiero', icon: 'chart' },
    { group: 'Facturación' }, { id: 'cobranza', label: 'Cobranza', icon: 'wallet' }, { id: 'corridas', label: 'Corridas', icon: 'refresh' }, { id: 'configuracion', label: 'Configuración', icon: 'sliders' }
  ]
};
const isDir = () => state.role === 'director';
const toDecide = (r) => r.status === 'PENDING' && (isDir() || (r.role === 'DIRECTOR_OR_ADMINISTRATIVE' && r.by !== state.myName));
const mineOpen = (r) => r.status === 'PENDING' && r.by === state.myName;
const pendingFor = () => REQUESTS.filter(r => isDir() ? r.status === 'PENDING' : (toDecide(r) || mineOpen(r)));
const navActive = () => state.view === 'ficha' || state.view === 'request' ? 'alumnos' : (isDir() ? 'aprobaciones' : 'pedidos');

function renderSidebar(activeId) {
  const c = pendingFor().length;
  const items = NAV[state.role].map(i => i.group ? `<div class="navgroup">${i.group}</div>` : `<button class="navitem ${i.id === activeId ? 'active' : ''}" data-nav="${i.id}" ${i.id === activeId ? 'aria-current="page"' : ''}>${svg(i.icon)}<span>${i.label}</span>${(i.id === 'aprobaciones' || i.id === 'pedidos') && c ? `<span class="ncount">${c}</span>` : ''}</button>`).join('');
  return `<div class="brand"><div class="logo">AB</div><b>Agustina Bermejo</b></div><nav class="nav" aria-label="Principal">${items}</nav><div class="spacer"></div><button class="navitem">${svg('out')}<span>Cerrar sesión</span></button>`;
}
function renderTopbar(title, sub) {
  const dark = document.documentElement.dataset.theme === 'dark' || (!document.documentElement.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);
  return `<div class="topbar"><button class="iconbtn burger" id="burger" aria-label="Abrir menú">${svg('menu')}</button><div class="grow"><h1>${title}</h1>${sub ? `<div class="sub">${sub}</div>` : ''}</div><button class="iconbtn" aria-label="Notificaciones">${svg('bell')}</button><button class="iconbtn" id="theme" aria-label="Cambiar tema">${svg(dark ? 'sun' : 'moon')}</button></div>`;
}
function moveSlider(listId, sliderId) {
  const list = document.getElementById(listId), slider = document.getElementById(sliderId);
  if (!list || !slider) return;
  const a = list.querySelector('[aria-selected="true"]'); if (!a) return;
  slider.style.width = a.offsetWidth + 'px'; slider.style.transform = `translateX(${a.offsetLeft}px)`;
}
const moveAllSliders = () => document.querySelectorAll('.tabs[id]').forEach(t => moveSlider(t.id, t.id + '-s'));
const tabsHtml = (id, items, cur, attr) => `<div class="tabs" id="${id}" role="tablist"><span class="slider" id="${id}-s"></span>${items.map(t => `<button role="tab" aria-selected="${t.id === cur}" data-${attr}="${t.id}">${t.label}${t.count ? `<span class="count warning">${t.count}</span>` : ''}</button>`).join('')}</div>`;
function toast(msg, tone = 'success') {
  document.querySelectorAll('.toast').forEach(t => t.remove());
  const el = document.createElement('div'); el.className = 'toast'; el.setAttribute('role', 'status');
  el.innerHTML = (tone === 'error' ? svg('x', 'style="color:var(--danger)"') : svg('check')) + `<span>${msg}</span>`;
  document.body.appendChild(el); setTimeout(() => el.remove(), 3800);
}
function toggleTheme() {
  const root = document.documentElement;
  const dark = root.dataset.theme === 'dark' || (!root.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);
  root.dataset.theme = dark ? 'light' : 'dark';
}

function mockbar() {
  const ch = (a, v, l, on) => `<button class="chip" aria-pressed="${on}" data-${a}="${v}">${l}</button>`;
  return `<div class="mockbar"><b>Mockup</b><span class="grp">Rol ${ch('role', 'director', 'Director', isDir())}${ch('role', 'administrativo', 'Administrativo', !isDir())}</span>
  <span class="grp">Pantalla ${ch('screen', 'inbox', 'Bandeja', state.view === 'inbox' || state.view === 'detail')}${ch('screen', 'ficha', 'Ficha › Reembolsos', state.view === 'ficha')}${ch('screen', 'request', 'Pedir reembolso', state.view === 'request')}</span>
  <span class="grp">Escenario ${ch('overdue', '0', 'Sin deuda', !state.overdue)}${ch('overdue', '1', 'Con deuda vencida', state.overdue)}</span>
  <span class="grp">Tablas ${ch('load', 'ok', 'Con datos', state.load === 'ok')}${ch('load', 'loading', 'Cargando', state.load === 'loading')}${ch('load', 'error', 'Error', state.load === 'error')}</span></div>`;
}

function filterValues(col) {
  if (col === 'rstatus') return [...new Set(REFUNDS.map(r => refundAgg(r).key))];
  const all = REQUESTS.filter(r => isDir() || r.by === state.myName || r.role === 'DIRECTOR_OR_ADMINISTRATIVE');
  if (col === 'type') return [...new Set(all.map(r => TYPES[r.type][1]))];
  if (col === 'by') return [...new Set(all.map(r => r.by))];
  return [...new Set(all.filter(r => r.status !== 'PENDING').map(statusKey))];
}
function filterPop(col, values, labelOf) {
  const cur = state.filters[col];
  const all = !cur || cur.size === values.length;
  return `<div class="fpop" role="dialog" aria-label="Filtrar"><label><input type="checkbox" class="check" data-fall="${col}" ${all ? 'checked' : ''}> Seleccionar todo</label><hr>${values.map(v => `<label><input type="checkbox" class="check" data-fk="${col}" data-fv="${esc(v)}" ${!cur || cur.has(v) ? 'checked' : ''}> ${labelOf(v)}</label>`).join('')}</div>`;
}
function thFilter(col, label, values, labelOf) {
  const on = state.filters[col] && state.filters[col].size < values.length;
  return `<th class="th-rel ${col === 'type' ? 'c-pl' : ''}"><button class="thf ${on ? 'on' : ''}" data-fopen="${col}" aria-haspopup="dialog" aria-expanded="${state.filterOpen === col}">${label}${svg('filter')}</button>${state.filterOpen === col ? filterPop(col, values, labelOf) : ''}</th>`;
}
function listRows() {
  const hist = state.tab === 'history';
  let rows;
  if (isDir()) rows = REQUESTS.filter(r => hist ? r.status !== 'PENDING' : r.status === 'PENDING');
  else if (hist) rows = REQUESTS.filter(r => r.status !== 'PENDING' && r.by === state.myName);
  else rows = REQUESTS.filter(state.tab === 'decide' ? toDecide : mineOpen);
  const f = state.filters;
  if (f.type) rows = rows.filter(r => f.type.has(TYPES[r.type][1]));
  if (f.by && isDir()) rows = rows.filter(r => f.by.has(r.by));
  if (f.status && hist) rows = rows.filter(r => f.status.has(statusKey(r)));
  if (state.search) rows = rows.filter(r => (r.student + ' ' + r.summary).toLowerCase().includes(state.search.toLowerCase()));
  if (state.sort === 'due') rows.sort((a, b) => (a.left ?? 999) - (b.left ?? 999) || a.whenN - b.whenN);
  else rows.sort((a, b) => state.dir === 'asc' ? a.whenN - b.whenN : b.whenN - a.whenN);
  return rows;
}
const dueCell = (r) => r.left == null ? '<span class="muted">—</span>' : pill(r.left <= 3 ? 'warning' : 'neutral', r.left === 1 ? 'En 1 día' : `En ${r.left} días`, false);
const whoCell = (r) => `<div class="person"><b>${r.by}</b><small>${r.byRole}</small></div>`;
function skeletonRows(n = 5) { return `<div class="stack" style="padding:16px 20px">${Array.from({ length: n }, () => '<div class="skel" style="height:38px;border-radius:12px"></div>').join('')}</div>`; }
function errorBox(msg) { return `<div class="empty"><div class="eico" style="background:var(--danger-bg);color:var(--danger)">${svg('warn')}</div><b>${msg}</b><p>Revisá tu conexión y probá de nuevo.</p><button class="btn outline sm" data-retry="1">Reintentar</button></div>`; }
function viewInbox() {
  if (!isDir() && state.tab === 'pending') state.tab = 'mine';
  if (isDir() && (state.tab === 'mine' || state.tab === 'decide')) state.tab = 'pending';
  const hist = state.tab === 'history';
  const all = REQUESTS.filter(r => isDir() || r.by === state.myName || r.role === 'DIRECTOR_OR_ADMINISTRATIVE');
  const pend = all.filter(r => r.status === 'PENDING');
  const failed = REQUESTS.filter(r => r.resume === 'REJECTED_ON_RESUME' && (isDir() || r.by === state.myName)).length;
  const week = pend.filter(r => r.left != null && r.left <= 7).length;
  const toReturn = pend.filter(r => r.type === 'ISSUE_REFUND').reduce((s, r) => s + (r.amount || 0), 0);
  const rows = listRows();
  const sortAria = state.sort === 'due' ? 'none' : state.dir === 'asc' ? 'ascending' : 'descending';
  const head = `<tr>${thFilter('type', 'Tipo', filterValues('type'), v => v)}<th>Qué se pide</th><th class="num">Monto</th>${isDir() ? thFilter('by', 'Pedido por', filterValues('by'), v => v) : ''}<th aria-sort="${sortAria}"><button class="sortbtn ${state.sort === 'date' ? 'on' : ''}" data-sort="date" aria-label="Ordenar por fecha de recepción">Recibido${svg('sort')}</button></th>${hist ? thFilter('status', 'Estado', filterValues('status'), v => STATUS[v][1]) : `<th aria-sort="${state.sort === 'due' ? 'ascending' : 'none'}"><button class="sortbtn ${state.sort === 'due' ? 'on' : ''}" data-sort="due">Vence${svg('sort')}</button></th>`}<th class="c-pr"></th></tr>`;
  const trs = rows.map(r => `<tr class="row rowlink" tabindex="0" data-open="${r.id}"><td class="c-pl"><div class="stack-sm"><b>${TYPES[r.type][0]}</b><span class="famtag">${TYPES[r.type][1]}</span></div></td><td><div class="person"><b>${r.student}</b><small>${r.summary}</small></div></td><td class="num amt">${r.amount ? money(r.amount) : '<span class="muted">—</span>'}</td>${isDir() ? `<td>${whoCell(r)}</td>` : ''}<td class="fa">${r.when}</td><td>${hist ? `<div class="stack-sm">${statusPill(r)}<span class="famtag">${r.decAt}${r.status === 'APPROVED' || r.status === 'REJECTED' ? ' · ' + r.decBy : ''}</span></div>` : dueCell(r)}</td><td class="c-pr"><div class="actions">${state.tab === 'mine' ? `<button class="btn ghost sm" data-withdraw="${r.id}">Retirar</button>` : ''}<span class="rowchev" aria-hidden="true">${svg('chev')}</span></div></td></tr>`).join('');
  const cards = rows.map(r => `<div class="mcard rowlink" tabindex="0" data-open="${r.id}"><div class="top"><div class="person"><b>${r.student}</b><small>${TYPES[r.type][0]} · ${TYPES[r.type][1]}</small><small>${r.summary}</small></div>${r.amount ? `<span class="amt">${money(r.amount)}</span>` : ''}</div><div class="bot"><span>${isDir() ? r.by + ' · ' : ''}${hist ? r.decAt + (r.status === 'APPROVED' || r.status === 'REJECTED' ? ' · ' + r.decBy : '') : r.when}</span>${hist ? statusPill(r) : dueCell(r)}</div>${state.tab === 'mine' ? `<button class="btn outline sm" data-withdraw="${r.id}" style="align-self:flex-start">Retirar</button>` : ''}</div>`).join('');
  const filtered = Object.values(state.filters).some(Boolean) || state.search;
  const empty = `<div class="empty"><div class="eico ${hist || filtered ? 'neutral' : ''}">${svg(hist || filtered ? 'list' : 'check')}</div><b>${filtered ? 'Nada coincide con la búsqueda o el filtro' : hist ? 'Todavía no hay decisiones' : state.tab === 'decide' ? 'Nada para decidir' : isDir() ? 'Nada espera tu decisión' : 'No tenés pedidos pendientes'}</b><p>${filtered ? 'Sacá algún filtro de los encabezados o cambiá la búsqueda.' : hist ? 'Lo que se decida o se retire aparece acá.' : isDir() ? 'Cuando alguien pida algo que necesite tu aprobación, aparece acá.' : 'Los pedidos que mandes a la dirección se ven acá hasta que se decidan.'}</p></div>`;
  const body = state.load === 'loading' ? skeletonRows() : state.load === 'error' ? errorBox('No pudimos cargar los pedidos') : rows.length ? `<div class="tscroll"><table><thead>${head}</thead><tbody>${trs}</tbody></table></div><div class="cards">${cards}</div>` : empty;
  const helpTxt = isDir() ? 'Los borradores de la emisión mensual se aprueban en lote desde Corridas.' : state.tab === 'decide' ? 'Acá aparecen los pedidos que puede autorizar cualquier administrativo distinto de quien los pidió.' : 'Podés retirar tus pedidos mientras sigan pendientes.';
  return `${renderTopbar(isDir() ? 'Aprobaciones' : 'Autorizaciones', isDir() ? 'Todo lo de facturación que espera tu decisión' : 'Lo que podés decidir y lo que pediste')}
    <div class="stats stats2">
      <div class="glass stat"><span class="slabel">Vencen en 7 días${tip('Si nadie decide a tiempo el pedido expira y no se ejecuta.')}</span><span class="sval warning">${week}</span></div>
      <div class="glass stat"><span class="slabel">A devolver${tip('Reembolsos pendientes de aprobación.')}</span><span class="sval">${money(toReturn)}</span></div>
    </div>
    ${failed ? `<div class="alert warning"><div class="aico">${svg('warn')}</div><div class="atxt"><b>${failed} ${failed === 1 ? 'autorización aprobada no se pudo aplicar' : 'autorizaciones aprobadas no se pudieron aplicar'}</b>Volvé a cargar el pedido desde la ficha del alumno.</div><div class="aact"><button class="btn outline sm" data-failedlink="1">Verla en el historial</button></div></div>` : ''}
    ${tabsHtml('t-inbox', isDir() ? [{ id: 'pending', label: 'Pendientes', count: pend.length }, { id: 'history', label: 'Historial' }] : [{ id: 'decide', label: 'Por decidir', count: REQUESTS.filter(toDecide).length }, { id: 'mine', label: 'Mis pedidos', count: REQUESTS.filter(mineOpen).length }, { id: 'history', label: 'Historial' }], state.tab, 'tab')}
    ${hist ? `<div class="row-between"><div class="search">${svg('search')}<input class="input" id="hist-search" placeholder="Buscar por alumno" value="${esc(state.search)}" aria-label="Buscar por alumno"></div><span class="hint">${rows.length} pedidos</span></div>` : ''}
    <div class="glass tablecard wide">${body}
    <div class="help">${svg('info')}<span>${helpTxt}</span></div></div>`;
}

function partsTable(r) {
  if (!r.parts) return '';
  const tot = r.parts.reduce((s, p) => s + p.amount, 0);
  return `<div class="panel glass"><h2>Reparto por pago${tip('El monto se reparte entre los pagos más nuevos primero. Cada parte se devuelve por el mismo método del pago original.')}</h2>
  <div class="tscroll"><table><thead><tr><th>Pago de origen</th><th class="num">Monto</th><th>Destino</th></tr></thead><tbody>${r.parts.map(p => `<tr><td>${p.pay}</td><td class="num amt">${money(p.amount)}</td><td>${p.dest}</td></tr>`).join('')}<tr><td><b>Total</b></td><td class="num amt">${money(tot)}</td><td></td></tr></tbody></table></div></div>`;
}
function changeTable(r) {
  if (!r.change) return '';
  return `<div class="panel glass"><h2>Qué cambia</h2><div class="tscroll"><table><thead><tr><th>Concepto</th><th class="num">Hoy</th><th class="num">Nuevo</th><th class="num">Diferencia</th></tr></thead><tbody>${r.change.map(c => `<tr><td>${c[0]}</td><td class="num">${c[1]}</td><td class="num amt">${c[2]}</td><td class="num">${c[3]}</td></tr>`).join('')}</tbody></table></div></div>`;
}
function history(r) {
  const ev = [['neutral', `Pedido por ${r.by}`, r.when]];
  if (r.status === 'PENDING') ev.push(['warning', 'Esperando decisión' + (r.left != null ? ` · expira en ${r.left} días` : ''), 'ahora']);
  else {
    const lbl = { APPROVED: 'Aprobada por ' + r.decBy + (r.resume === 'PROCESSED' ? ' y aplicada' : ''), REJECTED: 'Rechazada por ' + r.decBy, WITHDRAWN: 'Retirada por ' + r.decBy, EXPIRED: 'Expiró sin decisión' }[r.status];
    ev.push([r.status === 'APPROVED' ? 'success' : r.status === 'REJECTED' ? 'danger' : 'neutral', lbl, r.decAt]);
    if (r.status === 'APPROVED' && r.resume === 'REJECTED_ON_RESUME') ev.push(['danger', 'No se pudo aplicar', r.decAt]);
  }
  return `<div class="glass panel"><h2>Historial de este pedido</h2><ul class="timeline">${ev.map(([t, l, d]) => `<li><span class="tdot ${t}"><i></i></span><div class="tbody"><div class="tt"><b>${l}</b></div><small>${d}</small></div></li>`).join('')}</ul></div>`;
}
function viewDetail() {
  const r = REQUESTS.find(x => x.id === state.detail);
  const pending = r.status === 'PENDING';
  const mine = r.by === state.myName;
  const canDecide = toDecide(r);
  const back = isDir() ? 'Aprobaciones' : 'Autorizaciones';
  const effects = r.effects && r.effects.length ? `<div class="outcome">${r.effects.map(([t, s]) => `<div class="ln"><i class="${t}"></i><span>${s}</span></div>`).join('')}</div>` : '';
  const irreversible = r.type !== 'ISSUE_REFUND';
  const confirming = state.confirmApprove === r.id;
  let bar = '';
  if (canDecide) bar = `<div class="glass paybar"><div class="grow"><b>${r.amount ? money(r.amount) : TYPES[r.type][0]}</b><small>${confirming ? 'Se ejecuta ahora y no se puede deshacer.' : r.student}</small></div><button class="btn outline danger-text" data-act="reject">Rechazar</button>${confirming ? '<button class="btn ghost" data-act="cancel-confirm">Volver</button>' : ''}<button class="btn gradient" data-act="approve">${confirming ? 'Confirmar aprobación' : r.amount ? 'Aprobar ' + money(r.amount) : 'Aprobar'}</button></div>`;
  if (pending && mine && !canDecide) bar = `<div class="glass paybar"><div class="grow"><b>Esperando a la dirección</b><small>Solo quien lo pidió puede retirarlo.</small></div><button class="btn outline danger-text" data-withdraw="${r.id}">Retirar pedido</button></div>`;
  const failedResume = r.resume === 'REJECTED_ON_RESUME';
  const decision = !pending ? `<div class="glass panel"><h2>Decisión</h2><dl class="kv"><dt>Estado</dt><dd>${statusPill(r)}</dd><dt>${r.status === 'WITHDRAWN' ? 'Retirada por' : r.status === 'EXPIRED' ? 'Cierre' : 'Decidió'}</dt><dd>${r.decBy} · ${r.decAt}</dd>${r.decReason ? `<dt>${r.status === 'APPROVED' ? 'Nota' : 'Motivo'}</dt><dd style="font-weight:500">${r.decReason}</dd>` : ''}</dl>${failedResume ? `<div class="notice warning"><b>Aprobada, pero no se pudo aplicar.</b> ${r.resumeMsg}</div><div class="sticky-actions"><button class="btn outline" data-screen="ficha">Cargar el pedido de nuevo</button></div>` : ''}</div>` : '';
  const side = pending ? `<div class="glass panel"><h2>${canDecide ? 'Si aprobás' : 'Si la dirección aprueba'}</h2>${effects}${canDecide ? `<div class="field"><label for="appr-note">Nota (opcional)</label><textarea class="textarea noteinput" id="appr-note" maxlength="500" placeholder="Ej.: Verificado con el comprobante."></textarea></div>` : ''}</div>` : failedResume ? '' : `<div class="glass panel"><h2>Resultado</h2><div class="hint">${r.status === 'APPROVED' ? 'Se ejecutó sin problemas.' : 'No se hizo ningún cambio en la cuenta.'}</div></div>`;
  return `<button class="back" data-view="inbox">${svg('back')}Volver a ${back}</button>
  ${renderTopbar(`${TYPES[r.type][0]} · ${r.student}`, `Pedido por ${r.by} el ${r.when}${r.left != null && pending ? ` · expira en ${r.left} días` : ''}`)}
  <div class="grid-aside"><div class="stack">
    <div class="glass panel"><div class="row-between"><h2>Qué se pide</h2>${statusPill(r)}</div>
      <dl class="kv">${r.facts.map(([k, v]) => `<dt>${k}</dt><dd>${v}</dd>`).join('')}<dt>Pedido por</dt><dd>${r.by} <span class="muted" style="font-weight:500">· ${r.byRole}</span></dd><dt>Motivo</dt><dd style="font-weight:500">${r.reason}</dd></dl></div>
    ${partsTable(r)}${changeTable(r)}${decision}${history(r)}</div>
    <div class="stack">${side}</div>
  </div>${bar}`;
}

function refundAvail() { return state.overdue ? { ok: false, tone: 'danger', title: 'Tiene $520.000 vencidos', why: 'Mientras haya deuda vencida no se puede pedir un reembolso.', act: 'Ver deuda vencida' } : CREDIT.free <= 0 ? { ok: false, tone: 'neutral', title: 'No tiene saldo a favor disponible', why: 'El saldo a favor está reservado o es cero.' } : { ok: true }; }
function viewFicha() {
  const av = refundAvail();
  const btn = av.ok ? `<button class="btn gradient" data-screen="request">${svg('plus')}Pedir reembolso</button>` : `<button class="btn outline" disabled aria-disabled="true" aria-describedby="refund-block">${svg('plus')}Pedir reembolso</button>`;
  const rows = state.load === 'ok' ? REFUNDS.filter(r => !state.filters.rstatus || state.filters.rstatus.has(refundAgg(r).key)) : [];
  const allKeys = [...new Set(REFUNDS.map(r => refundAgg(r).key))];
  const on = state.filters.rstatus && state.filters.rstatus.size < allKeys.length;
  const th = `<th class="th-rel"><button class="thf ${on ? 'on' : ''}" data-fopen="rstatus" aria-expanded="${state.filterOpen === 'rstatus'}">Estado${svg('filter')}</button>${state.filterOpen === 'rstatus' ? filterPop('rstatus', allKeys, v => AGG_LABELS[v]) : ''}</th>`;
  const partRows = (r) => `<div class="partsbox"><div class="tscroll"><table><thead><tr><th>Pago de origen</th><th class="num">Monto</th><th>Destino</th><th>Estado</th><th></th></tr></thead><tbody>${r.parts.map((p, i) => {
    const [t, l] = PART_ST[p.st];
    const extra = p.st === 'COMPLETED' ? `<span class="reason" style="color:var(--ink-faint)">${p.done} · ref. ${p.ref}</span>` : p.why ? `<span class="reason">${p.why}</span>` : '';
    const act = p.st === 'APPROVED' ? `<div class="actions"><button class="btn outline sm" data-complete="${r.id}:${i}">Marcar como hecho</button><button class="btn ghost sm" data-fail="${r.id}:${i}">No se pudo</button></div>` : '';
    return `<tr><td>${p.pay}</td><td class="num amt">${money(p.amount)}</td><td>${p.dest}</td><td>${pill(t, l)}${extra}</td><td>${act}</td></tr>`;
  }).join('')}</tbody></table></div></div>`;
  const body = rows.map(r => {
    const a = refundAgg(r), open = state.expanded.has(r.id);
    return `<tr class="row rowlink" tabindex="0" data-exp="${r.id}"><td class="c-pl"><div class="person"><b>${r.on}</b><small>${r.id}</small></div></td><td class="num amt">${money(r.total)}</td><td>${r.parts.length} ${r.parts.length === 1 ? 'pago' : 'pagos'}</td><td>${pill(a.tone, a.label)}</td><td>${r.by}</td><td class="c-pr"><div class="actions">${r.auth && (isDir() || r.by === state.myName) ? `<button class="btn ghost sm" data-open="${r.auth}">Ver pedido</button>` : ''}<button class="chev" data-exp="${r.id}" aria-expanded="${open}" aria-label="Ver partes">${svg('chev')}</button></div></td></tr>${open ? `<tr class="detail"><td colspan="6" style="padding:0">${partRows(r)}</td></tr>` : ''}`;
  }).join('');
  const cards = rows.map(r => { const a = refundAgg(r), open = state.expanded.has(r.id); return `<div class="mcard" data-exp="${r.id}"><div class="top"><div class="person"><b>${r.id} · ${r.on}</b><small>${r.parts.length} ${r.parts.length === 1 ? 'pago' : 'pagos'} · ${r.by}</small></div><span class="amt">${money(r.total)}</span></div><div class="bot">${pill(a.tone, a.label)}<button class="chev" data-exp="${r.id}" aria-expanded="${open}" aria-label="Ver partes">${svg('chev')}</button></div>${open ? r.parts.map((p, i) => { const [t, l] = PART_ST[p.st]; return `<div class="part"><span class="pn">${p.pay}</span><span class="pamt">${money(p.amount)}</span><span class="pd">${p.dest}</span><span>${pill(t, l)}</span>${p.st === 'APPROVED' ? `<span style="display:flex;gap:6px;justify-content:flex-end;grid-column:1/-1"><button class="btn outline sm" data-complete="${r.id}:${i}">Marcar como hecho</button><button class="btn ghost sm" data-fail="${r.id}:${i}">No se pudo</button></span>` : ''}${p.why ? `<small style="grid-column:1/-1;color:var(--danger)">${p.why}</small>` : ''}</div>`; }).join('') : ''}</div>`; }).join('');
  return `<button class="back" data-stub="Fuera del alcance de este mockup">${svg('back')}Volver a Alumnos</button>
  ${renderTopbar('Ledesma, Florencia', 'DNI 43.051.776 · Enfermería · Financiero')}
  ${!av.ok ? `<div class="alert ${av.tone}" id="refund-block"><div class="aico">${svg('warn')}</div><div class="atxt"><b>${av.title}</b>${av.why}</div>${av.act ? `<div class="aact"><button class="btn outline sm" data-stub="Fuera del alcance de este mockup">${av.act}</button></div>` : ''}</div>` : ''}
  ${tabsHtml('t-ficha', [{ id: 'datos', label: 'Datos' }, { id: 'acad', label: 'Académico' }, { id: 'fin', label: 'Financiero' }], 'fin', 'ftab')}
  <div class="strip2">
    <div class="glass stat"><span class="slabel">Saldo a favor${tip('Incluye ' + money(CREDIT.reserved) + ' reservados en reembolsos pedidos o aprobados que todavía no se transfirieron.')}</span><span class="sval success">${money(CREDIT.favor)}</span></div>
    <div class="glass stat"><span class="slabel">Reembolsable ahora${tip('Lo que se puede devolver hoy: saldo sin reservar, y solo de pagos en efectivo o transferencia.')}</span><span class="sval">${money(Math.min(CREDIT.free, CREDIT.refundable))}</span></div>
  </div>
  <div class="glass tablecard wide"><div class="sec-head"><h2>Reembolsos<small>${REFUNDS.length} pedidos</small></h2>${btn}</div>
  ${state.load === 'loading' ? skeletonRows(4) : state.load === 'error' ? errorBox('No pudimos cargar los reembolsos') : rows.length ? `<div class="tscroll"><table><thead><tr><th class="c-pl">Pedido</th><th class="num">Monto</th><th>Reparto</th>${th}<th>Pedido por</th><th class="c-pr"></th></tr></thead><tbody>${body}</tbody></table></div><div class="cards">${cards}</div>` : `<div class="empty"><div class="eico neutral">${svg('list')}</div><b>Sin reembolsos</b><p>Cuando pidas uno, lo ves acá con el estado de cada pago.</p></div>`}
  <div class="help">${svg('info')}<span>Cada reembolso se hace por el mismo método del pago original.</span></div></div>`;
}

function splitAmount(amount) {
  let left = amount; const parts = [];
  for (const p of PAYMENTS) { if (left <= 0) break; const take = Math.min(left, p.avail); parts.push({ ...p, amount: take }); left -= take; }
  return parts;
}
const parseAmt = (s) => parseInt(String(s).replace(/\D/g, ''), 10) || 0;
function requestErrors(f) {
  const e = {};
  const cap = Math.min(CREDIT.free, CREDIT.refundable);
  if (f.amount <= 0) e.amount = ['Ingresá un monto mayor a cero.', 'REFUND_AMOUNT_INVALID'];
  else if (f.amount > cap) e.amount = [`Se pueden devolver hasta ${money(cap)}. El resto sigue a favor.`, f.amount > CREDIT.free ? 'INSUFFICIENT_ACCOUNT_CREDIT' : 'REFUND_EXCEEDS_AVAILABLE_AMOUNT'];
  if (!f.account.trim()) e.account = ['Indicá el CBU o alias de destino.', 'REFUND_DESTINATION_REQUIRED'];
  else if (f.account.length > 50) e.account = ['Máximo 50 caracteres.', 'REFUND_DESTINATION_INVALID'];
  if (!f.holder.trim()) e.holder = ['Indicá el titular de la cuenta.', 'REFUND_DESTINATION_REQUIRED'];
  else if (f.holder.length > 120) e.holder = ['Máximo 120 caracteres.', 'REFUND_DESTINATION_INVALID'];
  return e;
}
const reqForm = { amount: '80.000', account: '0170099220000067890123', holder: 'Florencia Ledesma' };
function previewHtml() {
  const f = { amount: parseAmt(reqForm.amount), account: reqForm.account, holder: reqForm.holder };
  const errs = requestErrors(f);
  const ok = !Object.keys(errs).length;
  const parts = !errs.amount ? splitAmount(f.amount) : [];
  const dest = f.account.trim() ? `${f.account.slice(0, 4)}…${f.account.slice(-4)} · ${f.holder || '—'}` : 'Falta completar';
  const partsHtml = parts.length ? parts.map(p => `<div class="part"><span class="pn">${p.pay}</span><span class="pamt">${money(p.amount)}</span><span class="pd">Se devuelve por ${p.method.toLowerCase()} · ${p.fromReceipt ? p.dest : dest}</span></div>`).join('') : `<div class="hint">Ingresá un monto válido para ver cómo se reparte.</div>`;
  const approver = isDir() ? `<div class="approver direct"><div class="aic">${svg('check')}</div><div><b>Se aprueba ahora</b><small>Lo pedís como director, no necesita otra aprobación.</small></div></div>` : `<div class="approver"><div class="aic">${svg('clock')}</div><div><b>Lo aprueba la dirección</b><small>Queda pendiente y la plata se reserva desde ahora.</small></div></div>`;
  return { ok, errs, html: `<h2>Cómo se reparte${tip('Se devuelve primero lo pagado más recientemente. Si el pago original fue una transferencia con cuenta registrada, esa parte va a esa cuenta.')}</h2><div class="stack" style="gap:8px">${partsHtml}</div>${approver}` };
}
function viewRequest() {
  const pv = previewHtml();
  return `<button class="back" data-screen="ficha">${svg('back')}Volver a Ledesma, Florencia</button>
  ${renderTopbar('Pedir reembolso', 'Ledesma, Florencia · Reembolsable ahora ' + money(Math.min(CREDIT.free, CREDIT.refundable)))}
  <div class="grid2">
    <form class="glass panel" id="req-form" novalidate>
      <h2>Qué se devuelve</h2>
      <div class="field"><div class="countline"><label for="f-amount">Monto</label><small>Podés pedir hasta ${money(Math.min(CREDIT.free, CREDIT.refundable))}</small></div><input class="input" id="f-amount" inputmode="numeric" autocomplete="off" value="${reqForm.amount}"><div class="errmsg" id="e-amount"></div></div>
      <div class="field"><div class="countline"><label for="f-account" id="l-account">CBU o alias</label><small id="c-account"></small></div><input class="input" id="f-account" autocomplete="off" value="${esc(reqForm.account)}"><div class="errmsg" id="e-account"></div></div>
      <div class="field"><div class="countline"><label for="f-holder">Titular de la cuenta</label><small id="c-holder"></small></div><input class="input" id="f-holder" autocomplete="off" value="${esc(reqForm.holder)}"><div class="errmsg" id="e-holder"></div></div>
    </form>
    <div class="glass panel" id="preview">${pv.html}</div>
  </div>
  <div class="glass paybar"><div class="grow"><b id="bar-amt"></b><small>${isDir() ? 'Se aprueba ahora' : 'Queda pendiente de la dirección'}</small></div><button type="button" class="btn outline" data-screen="ficha">Cancelar</button><button type="submit" form="req-form" class="btn gradient" id="req-submit">${isDir() ? 'Registrar reembolso' : 'Pedir reembolso'}</button></div>`;
}
function updateRequest() {
  const f = { amount: parseAmt(reqForm.amount), account: reqForm.account, holder: reqForm.holder };
  const pv = previewHtml();
  document.getElementById('preview').innerHTML = pv.html;
  document.getElementById('bar-amt').textContent = f.amount > 0 ? money(f.amount) : 'Reembolso';
  for (const k of ['amount', 'account', 'holder']) {
    const el = document.getElementById('e-' + k), inp = document.getElementById('f-' + k);
    if (!el) return;
    const touched = reqForm['t_' + k];
    el.innerHTML = pv.errs[k] && touched ? pv.errs[k][0] : '';
    inp.classList.toggle('bad', !!(pv.errs[k] && touched));
  }
  const parts = !pv.errs.amount ? splitAmount(f.amount) : [];
  const la = document.getElementById('l-account');
  la.innerHTML = (parts.some(p => p.fromReceipt) ? 'CBU o alias para las partes sin cuenta registrada' : 'CBU o alias') + tip('Siempre es obligatorio. Las partes de pagos por transferencia con cuenta registrada van a esa cuenta.');
  const ca = document.getElementById('c-account'), ch = document.getElementById('c-holder');
  ca.textContent = `${f.account.length}/50`; ca.classList.toggle('bad', f.account.length > 50);
  ch.textContent = `${f.holder.length}/120`; ch.classList.toggle('bad', f.holder.length > 120);
}

function dialogHtml(d) {
  const shell = (title, body, foot) => `<div class="dlg-bg" id="dlg-bg"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dlg-t"><h3 id="dlg-t">${title}</h3>${body}<div class="dfoot">${foot}</div></div></div>`;
  const r = d.req ? REQUESTS.find(x => x.id === d.req) : null;
  if (d.kind === 'reject') return shell('Rechazar pedido', `<div class="field"><label for="dlg-reason">Motivo (lo ve quien lo pidió)</label><textarea class="textarea" id="dlg-reason" maxlength="500" placeholder="Ej.: No corresponde según el reglamento."></textarea><small id="dlg-err" class="errmsg"></small></div>`, `<button class="btn outline" data-dlg="cancel">Cancelar</button><button class="btn destructive" data-dlg="ok">Rechazar</button>`);
  if (d.kind === 'withdraw') return shell('Retirar pedido', `<div class="sumbox"><span>${TYPES[r.type][0]}<b>${r.student}</b></span>${r.amount ? `<span>Monto<b>${money(r.amount)}</b></span>` : ''}</div><div class="hint" style="font-size:13px;color:var(--ink-soft)">El pedido deja de esperar a la dirección y no se ejecuta. Para volver a pedirlo hay que cargarlo de nuevo.</div>`, `<button class="btn outline" data-dlg="cancel">Volver</button><button class="btn destructive" data-dlg="ok">Retirar pedido</button>`);
  const rf = REFUNDS.find(x => x.id === d.ref), p = rf && rf.parts[d.idx];
  if (d.kind === 'complete') return shell('Marcar como hecho', `<div class="sumbox"><span>Monto<b>${money(p.amount)}</b></span><span>Destino<b>${p.dest}</b></span><span>Pago original<b>${p.pay}</b></span></div>
    <div class="fields"><div class="field"><label for="c-date">Fecha</label><input class="input" id="c-date" type="date" value="2026-10-24" max="2026-10-24" min="2026-10-15"></div>
    <div class="field"><label for="c-method">Método${tip('Tiene que ser el mismo del pago original.')}</label><input class="input" id="c-method" readonly value="${p.method}" style="cursor:default"></div>
    <div class="field full"><div class="countline"><label for="c-ref">Referencia</label><small id="c-refc">0/120</small></div><input class="input" id="c-ref" maxlength="120" placeholder="Ej.: Nº de operación de la transferencia"><div class="errmsg" id="c-err"></div></div></div>
    <div class="hint" style="font-size:12.5px">Esto descuenta el monto del saldo a favor y no se puede deshacer.</div>`, `<button class="btn outline" data-dlg="cancel">Cancelar</button><button class="btn gradient" data-dlg="ok">Marcar como hecho</button>`);
  if (d.kind === 'fail') return shell('No se pudo transferir', `<div class="sumbox"><span>Monto<b>${money(p.amount)}</b></span><span>Destino<b>${p.dest}</b></span></div><div class="hint" style="font-size:13px;color:var(--ink-soft)">La plata vuelve a estar disponible como saldo a favor.</div><div class="field"><label for="dlg-reason">Motivo</label><textarea class="textarea" id="dlg-reason" maxlength="500" placeholder="Ej.: El banco rechazó la transferencia."></textarea><small id="dlg-err" class="errmsg"></small></div>`, `<button class="btn outline" data-dlg="cancel">Cancelar</button><button class="btn destructive" data-dlg="ok">Registrar fallo</button>`);
  return '';
}

function render() {
  const main = { inbox: viewInbox, detail: viewDetail, ficha: viewFicha, request: viewRequest }[state.view]();
  document.getElementById('sidebar').innerHTML = renderSidebar(navActive());
  document.getElementById('main').innerHTML = mockbar() + main;
  document.getElementById('overlay').innerHTML = (state.drawer ? `<div class="drawer-bg" id="drawer-bg"></div><aside class="drawer">${renderSidebar(navActive())}</aside>` : '') + (state.dialog ? dialogHtml(state.dialog) : '');
  if (state.view === 'request') updateRequest();
  if (state.dialog) { const f = document.getElementById('dlg-reason') || document.getElementById('c-ref'); f && f.focus(); }
  requestAnimationFrame(moveAllSliders);
}
const go = (v) => { state.confirmApprove = null; state.view = v; state.drawer = false; state.filterOpen = null; window.scrollTo(0, 0); render(); };

function closeRequest(id, status, extra) {
  const r = REQUESTS.find(x => x.id === id);
  Object.assign(r, { status, left: null, decAt: TODAY.slice(0, 10), resume: status === 'APPROVED' ? 'PROCESSED' : undefined }, extra);
}
document.addEventListener('click', (e) => {
  const t = e.target.closest('button, [data-open], [data-exp], input[type=checkbox], .rowlink');
  if (!t) {
    if (e.target.id === 'drawer-bg') { state.drawer = false; render(); }
    if (e.target.id === 'dlg-bg') { state.dialog = null; render(); }
    if (state.filterOpen && !e.target.closest('.fpop')) { state.filterOpen = null; render(); }
    return;
  }
  const d = t.dataset;
  if (t.id === 'theme') { toggleTheme(); return render(); }
  if (t.id === 'burger') { state.drawer = true; return render(); }
  if (d.role) { state.role = d.role; if (state.view === 'detail') state.view = 'inbox'; state.tab = state.role === 'director' ? 'pending' : 'mine'; state.filters = { type: null, by: null, status: null }; state.search = ''; return render(); }
  if (d.screen) return go(d.screen);
  if (d.overdue !== undefined) { state.overdue = d.overdue === '1'; if (state.overdue && state.view === 'request') state.view = 'ficha'; return render(); }
  if (d.nav) { if (d.nav === 'aprobaciones' || d.nav === 'pedidos') return go('inbox'); if (d.nav === 'alumnos') return go('ficha'); toast('Fuera del alcance de este mockup'); return; }
  if (d.view) return go(d.view);
  if (d.tab) { state.tab = d.tab; state.filterOpen = null; return render(); }
  if (d.sort) { if (d.sort === 'due') { state.sort = 'due'; } else { state.dir = state.sort === 'date' && state.dir === 'asc' ? 'desc' : 'asc'; state.sort = 'date'; } return render(); }
  if (d.stub) { toast(d.stub); return; }
  if (d.retry) { state.load = 'loading'; render(); setTimeout(() => { state.load = 'ok'; render(); }, 900); return; }
  if (d.load) { state.load = d.load; return render(); }
  if (d.failedlink) { state.tab = 'history'; state.filters = { type: null, by: null, status: new Set(['FAILED_ON_RESUME']) }; return render(); }
  if (d.fopen) { state.filterOpen = state.filterOpen === d.fopen ? null : d.fopen; return render(); }
  if (d.fall) {
    const col = d.fall; const vals = filterValues(col);
    state.filters[col] = (!state.filters[col] || state.filters[col].size === vals.length) ? new Set() : null; return render();
  }
  if (d.fk) {
    const col = d.fk; const vals = filterValues(col);
    const cur = state.filters[col] ? new Set(state.filters[col]) : new Set(vals);
    cur.has(d.fv) ? cur.delete(d.fv) : cur.add(d.fv); state.filters[col] = cur.size === vals.length ? null : cur; return render();
  }
  if (d.withdraw) { state.dialog = { kind: 'withdraw', req: d.withdraw }; return render(); }
  if (d.act === 'cancel-confirm') { state.confirmApprove = null; return render(); }
  if (d.act === 'approve') {
    const r = REQUESTS.find(x => x.id === state.detail);
    const noteEl = document.getElementById('appr-note'); const note = noteEl ? noteEl.value.trim() : '';
    if (r.type !== 'ISSUE_REFUND' && state.confirmApprove !== r.id) { state.confirmApprove = r.id; return render(); }
    state.confirmApprove = null;
    const who = isDir() ? DIRECTOR_NAME : state.myName;
    if (r.failOnApprove) { Object.assign(r, { status: 'APPROVED', resume: 'REJECTED_ON_RESUME', decBy: who, decAt: TODAY, left: null, decReason: note, resumeMsg: 'La factura ya estaba cancelada por otro pedido, entonces no se pudo emitir la nota.' }); render(); toast('Se aprobó, pero la operación no se pudo aplicar. Mirá el detalle.', 'error'); return; }
    closeRequest(r.id, 'APPROVED', { decBy: who, decReason: note }); go('inbox'); toast('Pedido aprobado. Se avisó a quien lo pidió.'); return;
  }
  if (d.act) { state.dialog = { kind: d.act, req: state.detail }; return render(); }
  if (d.complete) { const [ref, idx] = d.complete.split(':'); state.dialog = { kind: 'complete', ref, idx: +idx }; return render(); }
  if (d.fail) { const [ref, idx] = d.fail.split(':'); state.dialog = { kind: 'fail', ref, idx: +idx }; return render(); }
  if (d.dlg) return dialogAction(d.dlg);
  if (d.open) { state.detail = d.open; return go('detail'); }
  if (d.exp) { state.expanded.has(d.exp) ? state.expanded.delete(d.exp) : state.expanded.add(d.exp); return render(); }
});
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') { if (state.dialog) { state.dialog = null; render(); } else if (state.filterOpen) { state.filterOpen = null; render(); } }
  if ((e.key === 'Enter' || e.key === ' ') && e.target.matches && e.target.matches('tr.rowlink, .mcard.rowlink')) { e.preventDefault(); e.target.click(); }
});
document.addEventListener('input', (e) => {
  const id = e.target.id;
  if (id === 'f-amount' || id === 'f-account' || id === 'f-holder') {
    const k = id.slice(2); reqForm[k] = e.target.value; reqForm['t_' + k] = true;
    if (k === 'amount') { const n = parseAmt(e.target.value); reqForm.amount = n ? n.toLocaleString('es-AR') : ''; e.target.value = reqForm.amount; }
    updateRequest();
  }
  if (id === 'hist-search') { state.search = e.target.value; const pos = e.target.selectionStart; render(); const el = document.getElementById('hist-search'); el.focus(); el.setSelectionRange(pos, pos); }
  if (id === 'c-ref') document.getElementById('c-refc').textContent = e.target.value.length + '/120';
});
document.addEventListener('submit', (e) => {
  e.preventDefault();
  if (e.target.id !== 'req-form') return;
  ['amount', 'account', 'holder'].forEach(k => reqForm['t_' + k] = true);
  updateRequest();
  const pv = previewHtml(); if (!pv.ok) { toast('Revisá los campos marcados', 'error'); return; }
  const amount = parseAmt(reqForm.amount), parts = splitAmount(amount);
  const dir = isDir();
  const destShort = `${reqForm.account.slice(0, 4)}…${reqForm.account.slice(-4)} · ${reqForm.holder}`;
  const rf = { id: 'R-0430', on: TODAY, by: dir ? DIRECTOR_NAME : state.myName, total: amount, parts: parts.map(p => ({ pay: p.pay, method: p.method, amount: p.amount, dest: p.fromReceipt ? p.dest.replace('Cuenta del comprobante · ', '') : destShort, st: dir ? 'APPROVED' : 'REQUESTED' })) };
  if (!dir) {
    const id = 'a' + (REQUESTS.length + 1);
    rf.auth = id;
    REQUESTS.unshift({ id, type: 'ISSUE_REFUND', student: 'Ledesma, Florencia', summary: `Devolver saldo a favor, ${parts.length} ${parts.length === 1 ? 'pago' : 'pagos'}`, amount, by: state.myName, byRole: 'Administrativa', when: TODAY, whenN: 20261024, left: 7, reason: 'Pedido cargado desde la ficha.', status: 'PENDING', facts: [['Alumno', 'Ledesma, Florencia · DNI 43.051.776'], ['Pedido', `Reembolso de ${money(amount)}`], ['Destino', `CBU ${reqForm.account} · ${reqForm.holder}`]], parts: rf.parts.map(p => ({ pay: p.pay, amount: p.amount, dest: p.dest })), effects: [['success', `Las partes pasan a <b>Aprobado</b> y quedan listas para transferir.`], ['neutral', `${money(amount)} ya está reservado desde el pedido.`]] });
  }
  REFUNDS.unshift(rf); CREDIT.reserved += amount; state.expanded.add(rf.id);
  const oldFavor = CREDIT.favor;
  go('ficha');
  toast(dir ? 'Reembolso aprobado. Falta transferir cada parte.' : 'Pedido enviado a la dirección. Te avisamos cuando decida.');
});
function dialogAction(a) {
  const d = state.dialog;
  if (a === 'cancel') { state.dialog = null; return render(); }
  const reasonEl = document.getElementById('dlg-reason'); const reason = reasonEl ? reasonEl.value.trim() : '';
  if (d.kind === 'reject') { if (!reason) { document.getElementById('dlg-err').textContent = 'Escribí el motivo del rechazo.'; return; } closeRequest(d.req, 'REJECTED', { decBy: DIRECTOR_NAME, decReason: reason }); state.dialog = null; go('inbox'); toast('Pedido rechazado. Se avisó a quien lo pidió.'); return; }
  if (d.kind === 'withdraw') { closeRequest(d.req, 'WITHDRAWN', { decBy: state.myName, decReason: '' }); state.dialog = null; go('inbox'); toast('Pedido retirado.'); return; }
  const rf = REFUNDS.find(x => x.id === d.ref), p = rf.parts[d.idx];
  if (d.kind === 'complete') {
    const ref = document.getElementById('c-ref').value.trim();
    if (!ref) { document.getElementById('c-err').textContent = 'Indicá la referencia del movimiento.'; return; }
    p.st = 'COMPLETED'; p.done = TODAY; p.ref = ref; CREDIT.favor -= p.amount; CREDIT.reserved -= p.amount; state.dialog = null; render(); toast('Parte marcada como hecha. Se descontó del saldo a favor.'); return;
  }
  if (d.kind === 'fail') { if (!reason) { document.getElementById('dlg-err').textContent = 'Escribí el motivo.'; return; } p.st = 'FAILED'; p.why = reason; CREDIT.reserved -= p.amount; state.dialog = null; render(); toast('Parte registrada como fallida. La plata vuelve a estar disponible.'); }
}
window.addEventListener('resize', moveAllSliders);
render();
</script>

```
