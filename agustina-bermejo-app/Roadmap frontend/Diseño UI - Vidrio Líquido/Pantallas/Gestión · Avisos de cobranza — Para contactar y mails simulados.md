---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Facturación · Cobranza · Para contactar / Mails simulados
rol: Administrativo, Director
archivo original: GestionAvisosCobranzaOperacion.html
artifact: https://claude.ai/artifact/6yyNLDvAsxpmJ3qt6axkQN
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Gestión · Avisos de cobranza — Para contactar y mails simulados

Resuelve **V2-18g2** (lista "Para contactar", F8, D-339) y la parte de buzón de **V2-18g1** (F9, D-343) de [[Fase V2-18 - Avisos de cobranza]].

## Qué muestra

- **Cobranza › Para contactar** (última pestaña, con el total): barra con el criterio vigente y "Cambiar criterio", búsqueda por nombre o DNI, `DataTable` con Alumno (nombre y DNI), Vencida hace (pill por severidad, orden), Cuotas vencidas, Deuda vencida (una línea por moneda, sin sumar), Último aviso (fecha o "Nunca") y la acción "Cuenta corriente"; filtros Excel en cuatro encabezados; estados vacío, cargando, error, sin resultados con filtros y "más de 100" (con paginador del servidor).
- **Mails simulados** (solo local y demo): tabla con fecha, tipo, destinatario enmascarado, asunto y estado con el motivo en tooltip; filtros Excel por tipo y estado; el mail en texto plano en un `Sheet`; paginado de servidor; en producción, pantalla "no existe" (404).
- Switches de mockup: rol, pantalla, estado de la lista, perfil (demo / producción).

## Componentes a usar

- `PageContainer`, `Sidebar` / `MobileMenu`, `TopHeader`, `Breadcrumb`, `Tabs` `segmented` (pestañas de Cobranza; "Para contactar" es la última).
- **`DataTable` y `ColumnFilter`** (`components/table/`, ya en `origin/develop`): columnas TanStack v8, orden por encabezado, filtro Excel con checkboxes, `EmptyState`, `Skeleton`, error con Reintentar. **Hace falta una prop para no pasar a cards bajo 768 px** (en cards se pierden los filtros del encabezado).
- `Buscador` (hoy de dominio catálogo: subir a `components/`), `Paginador` (ídem) para el paginado de servidor.
- `StatusPill` (días de atraso: danger 60+, warning 30+, neutral; estados del mail), `GlassCard`, `Sheet` (`ui/sheet.jsx`) para leer el mail, `Tooltip` para el motivo del estado, `EmptyState` ("Nadie para contactar hoy"), `toast`.
- Montos con la tipografía del cuerpo y `tabular-nums`, una línea por moneda, sin sumar ARS y USD.
- Sin componentes nuevos.

## Revisión ux-advisor

**Previa (sobre el plan, antes de construir) — aplicado:**
- "Mails simulados" **sin ítem de menú**: enlace al pie de Configuración › Avisos de cobranza, solo en perfiles local y demo; en producción la ruta da 404 (se ve en el mockup con el switch de perfil).
- El aviso se edita **en la propia lista** (panel inline sobre la línea de tiempo), sin Dialog; "Eliminar" no pide confirmación porque es reversible hasta publicar (Deshacer).
- **Un solo `gradient` por vista**: "Revisar cambios" (paso 1), "Enviar propuesta" / "Publicar" (paso 2), "Guardar" (Mi perfil); "Agregar aviso", "Aplicar al borrador" y las acciones por fila son `outline`/`ghost`.
- Chips **fijos** (Carreras, Cursos con pago mensual, General) y las excepciones en una **tabla** con "Hereda de" (no escala como chips); el chip deshabilitado de cursos de pago único pasó a un tooltip.
- **Ajustes de envío**: resumen de una línea "Hereda del general" + botón "Personalizar" (nunca 7 inputs grises); al personalizar, los campos propios llevan la etiqueta "Propio" y el valor general debajo; "Volver a heredar todo".
- Paso 2: **una fila por aviso** (Aviso nuevo / editado / eliminado) con el detalle dentro de la fila; impacto = número grande + "Alumnos afectados" + tooltip; el **error de impacto no bloquea** ("Podés enviar el cambio igual"); la vigencia muestra la fecha resuelta ("Rige desde el 28/10/2026"); los códigos del servidor van en letra chica bajo un mensaje en castellano.
- **Un solo slot de aviso** por pantalla: con propuesta pendiente, la franja reemplaza a la barra de cambios, la política queda en solo lectura y el título lleva la pill "Pendiente de aprobación".
- Mi perfil: **una sola matriz evento × canal** con celdas bloqueadas (candado + tooltip) en lugar de una card aparte; así hay un único modelo mental. En móvil las columnas se compactan para que el interruptor siga visible.
- Listas con filtros: **tabla con scroll horizontal en móvil** (no cards), porque en cards los filtros del encabezado desaparecen; buckets (checkboxes) en lugar de un filtro de rango; estado "Ningún resultado con estos filtros" distinto de "Nadie para contactar hoy".
- Estados cubiertos: lista vacía, cargando, error con Reintentar, política sin avisos, propuesta pendiente, impacto cargando/error, servidor rechaza (400 con `violations[]`).
**Previa — descartado o pospuesto (decide Gabriel):**
- Renombrar "Avisos de cobranza" a "Recordatorios de pago" (el advisor marca choque con los "Avisos" del docente): el tema se llama así en D-351 y en el mockup aprobado. Queda como pregunta 1.
- Reemplazar el grupo "Facturación" del sidebar por un solo ítem Cobranza con tabs: el grupo (Cobranza, Corridas, Configuración) lo aprobó Gabriel en D-219; el Sidebar real hoy es plano, queda como pregunta 2.
- Sacar los umbrales de "Para contactar" de los ajustes por política: D-369 los hace personalizables; se mantienen, queda como pregunta 4.
- Timeline de tres hitos con fichas como "componente nuevo" discutible: ya estaba en el mockup aprobado; se mantiene.
- El advisor leyó un worktree viejo (sin `components/table/`) y condicionó lo del DataTable; en `origin/develop` sí existe (`DataTable.jsx`, `ColumnFilter.jsx`).

**Posterior (sobre los mockups terminados):**
- **Aplicado:** filtros y orden del Historial conectados y con estado conservado; teclado (Enter en filas de excepciones, botón "Editar" real en cada ficha, sin `role=button` con hijos interactivos); vacíos con mensaje (Historial, Mails); paginar mails ya no borra filtros; sin jerga HTTP en el resultado ("Pedido de autorización n.° 1287") y encabezado "No pudimos guardar el cambio"; "Descartar" con **Deshacer** (8 s); la acción por fila de Para contactar dejó de parecer botón; fila de excepción seleccionada resaltada y nombre como link; "Motivo (obligatorio)"; el criterio de Para contactar aclara que una carrera o curso puede tener su umbral; stepper solo cuando hay cambios; `aria-current` en lugar de `aria-pressed` en los chips.
- **Descartado o pospuesto, con motivo:**
  - Filtros sobre datos parciales (100 de 142): el mockup lo avisa en el pie; la solución real (filtros de servidor) depende de la pregunta 8.
  - Móvil sin cards: es decisión del mockup para no perder filtros; el `DataTable` real necesita una prop `mobile="scroll"` (pregunta 8).
  - Diálogo para crear excepción: es una selección de un solo campo; se mantiene como Dialog corto (precedente del mockup aprobado); alternativa inline anotada.
  - Targets táctiles de 24 px o menos y contraste de `--warning` / `--success` en texto chico: son tamaños del sistema vigente; medir en la implementación.
  - Estado de carga y error de la propia configuración en config, `aria-controls` de las pestañas, candado repetido por fila, impacto fijo y sin hora de cálculo: se resuelven en la implementación (React Query, `Tabs` de shadcn); el impacto "40" es dato de ejemplo.


## Endpoints que consume

| Pantalla | Método y ruta | Rol (verificado) | Notas |
|---|---|---|---|
| Para contactar | `GET /collection-reminders/contact-list?page=&size=&currency=` | `@PreAuthorize ADMINISTRATIVO, DIRECTOR` | `{items:[{studentId, studentName, dni, oldestDaysOverdue, overdueInstallments, overdueAmounts:[Money], lastReminderDate?}], page, size, totalElements}`; **solo filtra por moneda**; sin motivo de ingreso ni "nuevo" (preguntas 8 y 11) |
| Cuenta corriente del alumno | ruta existente del legajo financiero (`/…/alumnos/:id`) | — | navegación, sin endpoint nuevo |
| Mails simulados | `GET /notification-deliveries/simulated?page=&size=` (máx. 100) | `@PreAuthorize ADMINISTRATIVO, DIRECTOR` y `@Profile({"local","demo"})` (404 en producción) | `{items:[{id, kind, status, statusReason, maskedRecipient, subject, bodyText, scheduledFor, sentAt}]}`; sin filtros de servidor (el estado y el tipo se filtran sobre la página cargada) |
| **Falta** | filtros de servidor (días, cuotas, último aviso, estado, tipo); dato "nuevo" | — | endpoint a crear si se rechaza filtrar sobre lo cargado |


## Preguntas abiertas para Gabriel

1. **Nombre.** ¿"Avisos de cobranza" o "Recordatorios de pago"? En el producto "Avisos" ya son los mensajes del docente a la comisión (`features/announcements`). Cuesta solo cambiar texto ahora.
2. **Sidebar.** El Sidebar y el MobileMenu reales son una lista plana (sin grupos); el grupo "Facturación" (D-219) obliga a extenderlos para los 5 layouts. ¿Se hace en este paquete, en uno aparte, o Cobranza y Configuración entran como ítems planos mientras tanto?
3. **Mails simulados** sin ítem de menú, con enlace al pie de Configuración solo en local/demo. ¿Te sirve?
4. **Umbrales de "Para contactar"** (días y cuotas): D-369 los hace personalizables por política y excepción (el backend los acepta en `sendingOverrides`). El advisor sugiere dejarlos solo globales y editarlos desde el encabezado de la lista. ¿Cuál preferís?
5. **Editar un aviso en la lista (inline)** en vez del Dialog que tenía el mockup aprobado. ¿Conforme?
6. **Preferencia del alumno**: pediste "un interruptor"; el mockup lo muestra dentro de la matriz existente con los avisos obligatorios bloqueados. La alternativa es una card aparte "Avisos de cobranza". ¿Cuál?
7. **Texto de los mails** (hoy sale del backend): el resumen tras la baja no nombra la inscripción dada de baja, no lleva el nombre del alumno ni dice dónde subir el comprobante ("desde la plataforma"). El Artifact del alumno tiene un switch con la propuesta de mejora. ¿La pedimos al backend?
8. **Filtros Excel en listas paginadas.** `contact-list` solo filtra por moneda y pagina en el servidor; el `DataTable` filtra del lado del cliente y bajo 768 px pasa a cards sin filtros. El mockup asume cargar hasta 100 y filtrar sobre lo cargado (y avisa cuando hay más), y deja tabla con scroll en móvil. ¿Aceptás eso, o querés filtros de servidor (endpoint a crear)? También hace falta una prop de `DataTable` para no pasar a cards.
9. **Impacto de ajustes generales**: `POST /collection-reminders/impact` exige `group` y `schedule`; para un cambio que solo toca ajustes globales no hay cálculo. El mockup muestra "Todos los alumnos con cuotas abiertas". ¿Alcanza?
10. **Historial de versiones**: el backend devuelve `proposedById` y `decidedById`, no nombres. El mockup muestra nombres. Hay que resolverlos (endpoint a crear o campo nuevo).
11. **"Nuevo" y motivo de ingreso** en Para contactar: D-339 habla de "3 nuevos" solo para la notificación a Secretaría; `OverdueContactResponse` no los trae. No están en el mockup. ¿Los querés (campo nuevo)?
12. **Acciones de la lista**: solo "Cuenta corriente" (las campañas son Épica 12/13). ¿Agregamos acceso al legajo o un "Generar campaña" deshabilitado?
13. **Preferencias del alumno sin 2 pasos**: la regla de cambios en dos pasos (Hoy/Nuevo/Diferencia) se aplicó a la configuración institucional; en la preferencia personal hay un aviso inline y Guardar/Cancelar. ¿Está bien esa excepción?
14. **Componentes que faltan en `components/ui`**: `Switch` (`npx shadcn add switch`; hoy el de Mi perfil está hecho a mano) y calendario (el mockup usa `<input type="date">` con `min` = mañana).
15. **Destinatario enmascarado** (`va***@gmail.com`): el backend lo enmascara siempre, también en demo. ¿Lo dejamos?
16. **Perfil de producción**: `GET /notification-deliveries/simulated` responde 404; el mockup muestra una pantalla "no existe". En producción el front directamente no debería ofrecer el enlace (¿se sabe el perfil desde el front?).


## Código fuente

```html
<title>Avisos de cobranza · Operación</title>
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
const tip = (text, pos = '') => `<button type="button" class="tip ${pos}" aria-label="${esc(text)}">${svg('info')}<span class="tipbox" role="tooltip">${esc(text)}</span></button>`;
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

const DT = {};
let DT_POP = null;
function dtInit(id, cfg) {
  DT[id] = Object.assign({ sort: cfg.sort || null, filters: {}, search: '', rowClick: null }, cfg);
  return DT[id];
}
function dtRows(t) {
  let rows = t.data.slice();
  if (t.search) {
    const q = t.search.toLowerCase();
    rows = rows.filter(r => t.searchText(r).toLowerCase().includes(q));
  }
  Object.entries(t.filters).forEach(([cid, set]) => {
    if (!set) return;
    const col = t.cols.find(c => c.id === cid);
    rows = rows.filter(r => { const v = col.value(r); return (Array.isArray(v) ? v : [v]).some(x => set.includes(x)); });
  });
  if (t.sort) {
    const col = t.cols.find(c => c.id === t.sort.id);
    const f = col.sortValue || col.value;
    rows.sort((a, b) => { const x = f(a), y = f(b); return (x > y ? 1 : x < y ? -1 : 0) * (t.sort.dir === 'asc' ? 1 : -1); });
  }
  return rows;
}
function dtOptions(t, col) {
  const counts = new Map();
  t.data.forEach(r => { const v = col.value(r); (Array.isArray(v) ? v : [v]).forEach(x => counts.set(x, (counts.get(x) || 0) + 1)); });
  const order = col.order;
  return [...counts.entries()].map(([value, count]) => ({ value, count, label: col.filter.label ? col.filter.label(value) : String(value) }))
    .sort((a, b) => order ? order.indexOf(a.value) - order.indexOf(b.value) : a.label.localeCompare(b.label, 'es'));
}
function dtHtml(id) {
  const t = DT[id];
  const rows = dtRows(t);
  const head = t.cols.map(c => {
    const s = t.sort && t.sort.id === c.id ? t.sort.dir : null;
    const f = t.filters[c.id];
    const label = c.sortable ? `<button type="button" class="sortbtn" data-dt="sort" data-t="${id}" data-c="${c.id}">${c.label}${svg(s === 'asc' ? 'sortup' : s === 'desc' ? 'sortdown' : 'sort', s ? 'style="color:var(--accent)"' : 'style="opacity:.4"')}</button>` : c.label;
    const fbtn = c.filter ? `<button type="button" class="fbtn ${f ? 'on' : ''}" aria-label="Filtrar por ${esc(c.label)}" data-dt="filter" data-t="${id}" data-c="${c.id}">${svg('listfilter')}</button>` : '';
    return `<th scope="col" ${s ? `aria-sort="${s === 'asc' ? 'ascending' : 'descending'}"` : ''} class="${c.align === 'right' ? 'num' : ''} ${c.cls || ''}" ${c.width ? `style="width:${c.width}px"` : ''}><span class="thwrap" style="${c.align === 'right' ? 'justify-content:flex-end' : ''}">${label}${fbtn}</span></th>`;
  }).join('');
  const empty = t.empty ? t.empty(rows.length === 0 && t.data.length > 0) : '';
  let body, cards;
  if (!rows.length) {
    const filtered = t.data.length > 0;
    body = `<tr><td colspan="${t.cols.length}" style="padding:0">${filtered ? `<div class="empty"><div class="eico" style="background:var(--neutral-bg);color:var(--ink-faint)">${svg('filter')}</div><b>Ningún resultado con estos filtros</b><p>Probá quitar algún filtro para ver más filas.</p><button class="btn outline sm" data-dt="reset" data-t="${id}">Limpiar filtros</button></div>` : t.emptyHtml}</td></tr>`;
    cards = body;
  } else {
    body = rows.map(r => `<tr class="row" tabindex="0" data-dt="row" data-t="${id}" data-r="${t.rowId(r)}" style="cursor:pointer">${t.cols.map(c => `<td class="${c.align === 'right' ? 'num' : ''} ${c.cls || ''}">${c.render(r)}</td>`).join('')}</tr>`).join('');
    cards = rows.map(r => `<div class="rowcard" tabindex="0" data-dt="row" data-t="${id}" data-r="${t.rowId(r)}">${t.cols.filter(c => !c.hideInCard).map(c => `<div class="rc"><span>${c.label}</span><span style="text-align:right;min-width:0">${c.render(r)}</span></div>`).join('')}</div>`).join('');
  }
  return `<div class="tscroll dt-table"><table style="min-width:${t.minWidth || 640}px"><thead><tr>${head}</tr></thead><tbody>${body}</tbody></table></div>`;
}
function dtClosePop() { if (DT_POP) { DT_POP.remove(); DT_POP = null; } }
function dtOpenFilter(btn, tid, cid, rerender) {
  dtClosePop();
  const t = DT[tid], col = t.cols.find(c => c.id === cid);
  const opts = dtOptions(t, col);
  const all = opts.map(o => o.value);
  const sel = t.filters[cid] || all;
  const pop = document.createElement('div');
  pop.className = 'fpop';
  pop.setAttribute('role', 'dialog');
  pop.setAttribute('aria-label', 'Filtrar por ' + col.label);
  const draw = () => {
    const cur = t.filters[cid] || all;
    pop.innerHTML = `<label><input type="checkbox" class="check" data-all ${cur.length === all.length ? 'checked' : ''}> <b>Seleccionar todo</b></label><hr>` +
      opts.map(o => `<label><input type="checkbox" class="check" data-v="${esc(o.value)}" ${cur.includes(o.value) ? 'checked' : ''}> <span>${esc(o.label)}</span><span class="fcount">${o.count}</span></label>`).join('') +
      (t.filters[cid] ? `<button class="btn ghost xs fclear" data-clear>Limpiar filtro</button>` : '');
  };
  draw();
  pop.addEventListener('change', e => {
    const cur = t.filters[cid] || all;
    let next;
    if (e.target.matches('[data-all]')) next = e.target.checked ? all : [];
    else { const v = opts.find(o => String(o.value) === e.target.dataset.v).value; next = e.target.checked ? all.filter(x => cur.includes(x) || x === v) : cur.filter(x => x !== v); }
    t.filters[cid] = next.length === all.length ? undefined : next;
    draw(); rerender();
    const nb = document.querySelector(`[data-dt="filter"][data-t="${tid}"][data-c="${cid}"]`);
    if (nb) { const r = nb.getBoundingClientRect(); place(r); }
  });
  pop.addEventListener('click', e => { if (e.target.matches('[data-clear]')) { t.filters[cid] = undefined; draw(); rerender(); } e.stopPropagation(); });
  document.body.appendChild(pop);
  const place = (r) => {
    const w = pop.offsetWidth;
    pop.style.position = 'fixed';
    pop.style.top = Math.min(r.bottom + 6, innerHeight - pop.offsetHeight - 10) + 'px';
    pop.style.left = Math.max(10, Math.min(r.left, innerWidth - w - 10)) + 'px';
  };
  place(btn.getBoundingClientRect());
  DT_POP = pop;
}
document.addEventListener('click', e => { if (DT_POP && !e.target.closest('.fpop') && !e.target.closest('[data-dt="filter"]')) dtClosePop(); });

const NAVS = {
  administrativo: [
    { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'alumnos', label: 'Alumnos', icon: 'users' }, { id: 'personal', label: 'Personal', icon: 'usercog' },
    { group: 'Facturación' }, { id: 'cobranza', label: 'Cobranza', icon: 'wallet' }, { id: 'corridas', label: 'Corridas', icon: 'refresh' }, { id: 'configuracion', label: 'Configuración', icon: 'sliders' },
    { group: ' ' }, { id: 'aprobaciones', label: 'Aprobaciones', icon: 'checkc' }, { id: 'financiero', label: 'Financiero', icon: 'chart' }, { id: 'constancias', label: 'Constancias', icon: 'file' },
    { id: 'asistencia', label: 'Solicitudes de asistencia', icon: 'calcheck' }, { id: 'banco', label: 'Banco de materias', icon: 'book' }
  ],
  director: [
    { id: 'inicio', label: 'Inicio', icon: 'home' }, { id: 'alumnos', label: 'Alumnos', icon: 'users' }, { id: 'personal', label: 'Personal', icon: 'usercog' },
    { id: 'aprobaciones', label: 'Aprobaciones', icon: 'checkc' }, { id: 'banco', label: 'Banco de materias', icon: 'book' }, { id: 'esquemas', label: 'Esquemas de evaluación', icon: 'clip' },
    { group: 'Facturación' }, { id: 'cobranza', label: 'Cobranza', icon: 'wallet' }, { id: 'corridas', label: 'Corridas', icon: 'refresh' }, { id: 'configuracion', label: 'Configuración', icon: 'sliders' },
    { group: ' ' }, { id: 'financiero', label: 'Financiero', icon: 'chart' }
  ]
};
function shell(role, active, mockbar, title, sub, content, counts) {
  return `<div class="shell"><aside class="sidebar glass">${sidebarHtml(NAVS[role], active, counts || { aprobaciones: role === 'director' ? 3 : 0 })}</aside>
  <main class="main"><div class="mockbar"><b>Mockup</b>${mockbar}</div>${topbarHtml(title, sub)}${content}</main></div>`;
}
const chip = (attr, val, label, on) => `<button class="chip" data-${attr}="${val}" aria-pressed="${on}">${label}</button>`;
const crumb = (items) => `<nav class="crumb" aria-label="Ruta">${items.map((it, i) => i === items.length - 1 ? `<span aria-current="page" style="color:var(--ink)">${it.label}</span>` : `<button data-crumb="${it.to || ''}">${it.label}</button><span>›</span>`).join(' ')}</nav>`;
function openApprovalsToast() { toast('Abre Aprobaciones (otro paquete). Ahí se decide con la tabla Hoy / Nuevo / Diferencia.'); }

const TODAY0 = new Date(2026, 9, 27);
const dd = (n) => { const x = new Date(TODAY0); x.setDate(x.getDate() - n); return x; };
const f2 = (d) => String(d.getDate()).padStart(2, '0') + '/' + String(d.getMonth() + 1).padStart(2, '0') + '/' + d.getFullYear();
const f2s = (d) => String(d.getDate()).padStart(2, '0') + '/' + String(d.getMonth() + 1);
const A = (n, cur = 'ARS') => ({ currency: cur, amount: n });
const CONTACTS = [
  [4512, 'Benítez, Camila', '38.412.907', 72, 3, [A(301450.5)], 26],
  [4378, 'Gómez, Matías', '41.220.318', 28, 1, [A(101632)], 36],
  [4621, 'Ledesma, Sofía', '40.118.552', 9, 2, [A(184000), A(120, 'USD')], 26],
  [4410, 'Ortiz, Julián', '39.874.610', 15, 1, [A(96000)], 19],
  [4299, 'Paz, Agustina', '42.005.731', 41, 1, [A(85, 'USD')], 47],
  [4555, 'Quiroga, Tomás', '37.640.229', 39, 2, [A(199872.4)], 28],
  [4602, 'Ríos, Valentina', '43.310.884', 18, 1, [A(98448)], 22],
  [4337, 'Sosa, Franco', '40.552.176', 12, 2, [A(192000)], 26],
  [4488, 'Torres, Milagros', '36.918.340', 103, 4, [A(412310.75)], 26],
  [4519, 'Vega, Lautaro', '42.771.095', 21, 1, [A(100512)], 27],
  [4644, 'Acosta, Rocío', '44.102.673', 16, 1, [A(85, 'USD')], 20],
  [4471, 'Méndez, Ignacio', '39.466.201', 33, 1, [A(103168)], 40],
  [4690, 'Suárez, Valentina', '43.887.512', 14, 1, [A(98448)], null],
  [4702, 'Domínguez, Bruno', '41.907.466', 6, 2, [A(196896)], null],
  [4388, 'Herrera, Julieta', '38.223.904', 55, 2, [A(204320)], 33],
  [4425, 'Navarro, Emiliano', '40.730.118', 19, 1, [A(101000)], 21],
  [4590, 'Cabrera, Luz', '42.456.337', 64, 3, [A(298200), A(240, 'USD')], 26],
  [4611, 'Molina, Santiago', '41.098.775', 24, 1, [A(99744)], 5]
].map(r => ({ studentId: r[0], studentName: r[1], dni: r[2], oldestDaysOverdue: r[3], overdueInstallments: r[4], overdueAmounts: r[5], lastReminderDate: r[6] === null ? null : dd(r[6]) }));
const daysB = (n) => n < 14 ? 'Hasta 13 días' : n < 30 ? '14 a 29 días' : n < 60 ? '30 a 59 días' : '60 días o más';
const instB = (n) => n >= 4 ? '4 o más' : n + (n === 1 ? ' cuota' : ' cuotas');
const lastB = (d) => { if (!d) return 'Nunca'; const n = Math.round((TODAY0 - d) / 864e5); return n <= 7 ? 'En los últimos 7 días' : n <= 14 ? 'Hace 8 a 14 días' : 'Hace más de 14 días'; };
function manyContacts() {
  const out = [];
  for (let i = 0; i < 100; i++) { const b = CONTACTS[i % CONTACTS.length]; out.push({ ...b, studentId: 5000 + i, studentName: i < CONTACTS.length ? b.studentName : b.studentName.split(',')[0] + ' ' + String.fromCharCode(65 + (i % 20)) + ', ' + b.studentName.split(', ')[1], oldestDaysOverdue: Math.max(6, b.oldestDaysOverdue - (i % 7)) }); }
  return out;
}
const O = { role: 'administrativo', screen: 'cobranza', list: 'ok', profile: 'demo', mailPage: 0, mail: null, ctPage: 0 };
const sevTone = (n) => n >= 60 ? 'danger' : n >= 30 ? 'warning' : 'neutral';
function contactDt() {
  const data = O.list === 'many' ? manyContacts() : CONTACTS;
  const prev = DT['contact'];
  const t = dtInit('contact', { data, rowId: r => r.studentId, minWidth: 780, sort: prev ? prev.sort : { id: 'days', dir: 'desc' }, searchText: r => r.studentName + ' ' + r.dni,
    emptyHtml: '',
    cols: [
      { id: 'name', label: 'Alumno', value: r => r.studentName, render: r => `<div class="person" style="white-space:nowrap"><b>${esc(r.studentName)}</b><small class="tnum">DNI ${r.dni}</small></div>`, cls: 'c-pl' },
      { id: 'days', label: 'Vencida hace', sortable: true, value: r => daysB(r.oldestDaysOverdue), sortValue: r => r.oldestDaysOverdue, filter: { label: v => v }, order: ['Hasta 13 días', '14 a 29 días', '30 a 59 días', '60 días o más'], render: r => pill(sevTone(r.oldestDaysOverdue), `${r.oldestDaysOverdue} días`), width: 150 },
      { id: 'inst', label: 'Cuotas vencidas', sortable: true, align: 'right', value: r => instB(r.overdueInstallments), sortValue: r => r.overdueInstallments, filter: { label: v => v }, order: ['1 cuota', '2 cuotas', '3 cuotas', '4 o más'], render: r => `<span class="tnum" style="font-weight:700">${r.overdueInstallments}</span>`, width: 150 },
      { id: 'debt', label: 'Deuda vencida', align: 'right', value: r => r.overdueAmounts.map(a => a.currency), filter: { label: v => v === 'ARS' ? 'Pesos (ARS)' : 'Dólares (USD)' }, order: ['ARS', 'USD'], render: r => `<div style="display:flex;flex-direction:column;align-items:flex-end">${r.overdueAmounts.map(a => `<span class="tnum" style="font-weight:700">${fmtMoney(a.amount, a.currency)}</span>`).join('')}</div>`, width: 190 },
      { id: 'last', label: 'Último aviso', sortable: true, value: r => lastB(r.lastReminderDate), sortValue: r => r.lastReminderDate ? r.lastReminderDate.getTime() : 0, filter: { label: v => v }, order: ['Nunca', 'En los últimos 7 días', 'Hace 8 a 14 días', 'Hace más de 14 días'], render: r => r.lastReminderDate ? `<span class="tnum">${f2(r.lastReminderDate)}</span>` : '<span class="muted">Nunca</span>', width: 150 },
      { id: 'go', label: '', value: r => '', render: r => `<span style="color:var(--accent);font-weight:600;display:inline-flex;gap:4px;align-items:center">Cuenta corriente ${svg('arrowr', 'style="width:14px;height:14px"')}</span>`, width: 170, align: 'right', hideInCard: true, cls: 'c-pr' }
    ] });
  if (prev) { t.filters = prev.filters; t.search = prev.search; }
  return t;
}
function cobranzaView() {
  const total = O.list === 'many' ? 142 : O.list === 'empty' ? 0 : CONTACTS.length;
  const tabsHtml = tabs('cotabs', [{ id: 'trf', label: 'Transferencias', count: 3 }, { id: 'pas', label: 'Pasarela' }, { id: 'con', label: 'Contracargos y devoluciones' }, { id: 'nc', label: 'Notas de crédito' }, { id: 'ctc', label: 'Para contactar', count: total }], 'ctc', 'cotab');
  let body;
  if (O.list === 'loading') body = `<div class="glass" style="padding:20px;display:flex;flex-direction:column;gap:16px" aria-busy="true" aria-label="Cargando la lista">${Array.from({ length: 6 }).map(() => '<div style="display:grid;grid-template-columns:2fr 1fr .6fr 1fr 1fr;gap:20px"><div class="skel"></div><div class="skel"></div><div class="skel"></div><div class="skel"></div><div class="skel"></div></div>').join('')}</div>`;
  else if (O.list === 'error') body = `<div class="glass empty"><div class="eico" style="background:var(--danger-bg);color:var(--danger)">${svg('warn')}</div><b>No pudimos cargar la lista</b><p>Revisá tu conexión e intentá de nuevo.</p><button class="btn outline" data-oact="retry">Reintentar</button></div>`;
  else if (O.list === 'empty') body = `<div class="glass empty"><div class="eico">${svg('check')}</div><b>Nadie para contactar hoy</b><p>Ningún alumno cumple el criterio. La lista se actualiza sola cada día.</p></div>`;
  else {
    const t = contactDt();
    const shown = dtRows(t).length;
    body = `<div class="glass tablecard"><div class="row-between" style="padding:14px 20px"><div class="search" style="max-width:340px"><label class="sr" for="ct-search">Buscar alumno</label>${svg('search')}<input class="input" id="ct-search" placeholder="Buscar por nombre o DNI" value="${esc(t.search)}"></div><span class="hint tnum">${shown === t.data.length ? `${total} ${total === 1 ? 'alumno' : 'alumnos'}` : `${shown} de ${t.data.length} cargados`}</span></div>
      <div id="dt-contact">${dtHtml('contact')}</div>
      ${O.list === 'many' ? `<div class="pager"><span class="tnum">Se cargaron 100 de 142. Los filtros y el orden aplican a los cargados.</span><span class="pbtns"><button class="btn outline sm" disabled>Anterior</button><span class="tnum">1 de 2</span><button class="btn outline sm" data-oact="next">Siguiente</button></span></div>` : ''}</div>`;
  }
  return `<div class="stack" style="gap:16px">${crumb([{ label: 'Cobranza' }, { label: 'Para contactar' }])}
    <div class="row-between"><div style="overflow-x:auto;max-width:100%">${tabsHtml}</div></div>
    <div class="alert neutral" style="align-items:center"><span class="aico">${svg('phone')}</span><div class="atxt"><b style="font-size:13.5px;margin-bottom:0">Criterio de la lista</b>Criterio general: vencida hace 14 días o más sin pago ni comprobante en revisión, o con 2 o más cuotas vencidas. Una carrera o curso puede tener su propio umbral. ${tip('Es una vista viva: el alumno sale de la lista apenas deja de cumplir el criterio. El contacto se hace por fuera de la app.', 'below')}</div><div class="aact"><button class="btn outline sm" data-oact="criteria">Cambiar criterio</button></div></div>
    ${body}</div>`;
}

/* ===== Mails simulados ===== */
const KINDS = {
  'OWN_NOTICE:AFTER_ISSUE_REMINDER': ['Recordatorio', 'Recordatorio de tu cuota pendiente', 'Te recordamos que tenés una cuota emitida pendiente de pago.'],
  'OWN_NOTICE:BEFORE_DUE_REMINDER': ['Por vencer', 'Se acerca el vencimiento de tu cuota', 'Se acerca el vencimiento de una de tus cuotas.'],
  'OWN_NOTICE:AFTER_DUE_REMINDER': ['Vencida', 'Tenés una cuota vencida', 'Tenés una cuota vencida.'],
  'OWN_NOTICE:BEFORE_SUSPENSION_REMINDER': ['Antes de suspender', 'Tenés cuotas impagas en tu inscripción', 'Tenés cuotas impagas en tu inscripción. Regularizar tu situación te permite mantenerla al día.'],
  'DEBT_SUMMARY:ISSUANCE_NOTICE': ['Resumen de deuda', 'Resumen de tu deuda', 'Este es el resumen de tu deuda.'],
  'POST_WITHDRAWAL_SUMMARY': ['Resumen tras la baja', 'Resumen de tu deuda pendiente', 'Este es el resumen mensual de la deuda pendiente de tus inscripciones dadas de baja.']
};
const STAT = { QUEUED: ['neutral', 'En cola'], SENT: ['success', 'Enviado'], SENT_SIMULATED: ['success', 'Enviado (simulado)'], SUPPRESSED: ['neutral', 'Suprimido'], DEFERRED: ['warning', 'Diferido'], DISCARDED: ['neutral', 'Descartado'], FAILED: ['danger', 'Falló'] };
const REASON = { OPTED_OUT: 'El alumno apagó los mails previos al vencimiento.', NO_VERIFIED_EMAIL: 'El alumno no tiene un mail verificado.', PROVIDER_ERROR: 'Error del proveedor de mail.', NO_LONGER_TIMELY: 'Ya no corresponde enviarlo: pasó la fecha en que tenía sentido.', NO_LONGER_APPLICABLE: 'Ya no aplica: la cuota se pagó o quedó en revisión.', DAILY_CAP_REACHED: 'Se alcanzó el tope diario de mails.' };
function mailBody(kind, amount, dueTxt) {
  const t = KINDS[kind];
  const amt = fmtMoney(amount);
  if (kind === 'POST_WITHDRAWAL_SUMMARY') return `Hola,\n\n${t[2]}\n\n- Cuota mensual: venció el 11/03/2026, ${amt}\nTotal adeudado en ARS: ${amt}\n\nSi ya realizaste el pago, subí el comprobante desde la plataforma.\n`;
  return `Hola,\n\n${t[2]}\n- Cuota mensual: ${dueTxt}, ${amt} (aviso de hoy)\nTotal adeudado en ARS: ${amt}\n\n${kind.includes('BEFORE_DUE') || kind.includes('AFTER_DUE') ? 'Cuota mensual: corre un recargo de 0,17 % por día desde el vencimiento (ARS 170,00 por día).\n\n' : ''}Los pagos se aplican primero a lo más vencido.\nSi ya realizaste el pago, subí el comprobante desde la plataforma.\n`;
}
const MAILS = (() => {
  const kinds = Object.keys(KINDS);
  const st = ['SENT_SIMULATED', 'SENT_SIMULATED', 'SENT_SIMULATED', 'SUPPRESSED', 'SENT_SIMULATED', 'DEFERRED', 'SENT_SIMULATED', 'DISCARDED', 'SENT_SIMULATED', 'SUPPRESSED', 'SENT_SIMULATED', 'QUEUED'];
  const rs = { SUPPRESSED: ['OPTED_OUT', 'NO_VERIFIED_EMAIL', 'NO_LONGER_APPLICABLE'], DEFERRED: ['DAILY_CAP_REACHED'], DISCARDED: ['NO_LONGER_TIMELY'] };
  const rcp = ['va***@gmail.com', 'ma***@hotmail.com', 'so***@gmail.com', 'ju***@outlook.com', 'ca***@gmail.com', 'ag***@yahoo.com.ar', 'lu***@gmail.com', 'ro***@gmail.com'];
  const out = [];
  for (let i = 0; i < 47; i++) {
    const kind = kinds[(i * 5 + (i >> 2)) % kinds.length];
    let status = st[i % st.length];
    if (kind.includes('BEFORE_DUE') && i % 6 === 3) status = 'SUPPRESSED';
    const reason = rs[status] ? (status === 'SUPPRESSED' && kind.includes('BEFORE_DUE') ? 'OPTED_OUT' : rs[status][i % rs[status].length]) : null;
    const day = Math.floor(i / 3.2);
    const date = dd(day);
    const amount = [100000, 98448, 101632, 45000, 199872.4, 96000][i % 6];
    const dueTxt = (kind.includes('BEFORE') || kind.includes('AFTER_ISSUE')) ? 'vence el 11/11/2026' : 'venció el 11/10/2026';
    out.push({ id: 900 - i, kind, status, statusReason: reason, maskedRecipient: rcp[i % rcp.length], subject: KINDS[kind][1], bodyText: mailBody(kind, amount, dueTxt), scheduledFor: date, sentAt: status === 'SENT_SIMULATED' ? new Date(date.getFullYear(), date.getMonth(), date.getDate(), 9, 4 + (i * 7) % 50) : null });
  }
  return out;
})();
function mailDt() {
  const prev = DT['mails'];
  const size = 20, slice = MAILS.slice(O.mailPage * size, O.mailPage * size + size);
  const t = dtInit('mails', { data: slice, rowId: r => r.id, minWidth: 880, sort: prev ? prev.sort : { id: 'when', dir: 'desc' }, searchText: r => '', emptyHtml: '<div class="empty"><b>Todavía no se simuló ningún envío</b></div>',
    cols: [
      { id: 'when', label: 'Fecha', sortable: true, value: r => f2(r.scheduledFor), sortValue: r => r.scheduledFor.getTime() * 10 + (r.sentAt ? 1 : 0), render: r => `<span class="tnum">${f2s(r.scheduledFor)}${r.sentAt ? ` <span class="muted">${String(r.sentAt.getHours()).padStart(2, '0')}:${String(r.sentAt.getMinutes()).padStart(2, '0')}</span>` : ''}</span>`, width: 120, cls: 'c-pl' },
      { id: 'kind', label: 'Tipo', value: r => KINDS[r.kind][0], filter: { label: v => v }, render: r => `<b>${KINDS[r.kind][0]}</b>`, width: 170 },
      { id: 'to', label: 'Para', value: r => r.maskedRecipient, render: r => `<span class="muted">${r.maskedRecipient}</span>`, width: 170 },
      { id: 'subject', label: 'Asunto', value: r => r.subject, render: r => esc(r.subject) },
      { id: 'status', label: 'Estado', value: r => STAT[r.status][1], filter: { label: v => v }, render: r => `<span style="display:inline-flex;gap:4px;align-items:center">${pill(STAT[r.status][0], STAT[r.status][1])}${r.statusReason ? tip(REASON[r.statusReason], 'right') : ''}</span>`, width: 190 }
    ] });
  if (prev) t.filters = prev.filters;
  return t;
}
function mailsView() {
  if (O.profile === 'prod') return `<div class="stack" style="gap:16px">${crumb([{ label: 'Configuración' }, { label: 'Mails simulados' }])}<div class="glass empty"><div class="eico" style="background:var(--neutral-bg);color:var(--ink-faint)">${svg('flask')}</div><b>Esta pantalla no existe en producción</b><p>El servidor responde 404 fuera de los perfiles local y demo. En producción los mails los envía el proveedor real.</p></div></div>`;
  const t = mailDt();
  const pages = Math.ceil(MAILS.length / 20);
  return `<div class="stack" style="gap:16px">${crumb([{ label: 'Configuración' }, { label: 'Mails simulados' }])}
    <div class="alert neutral" style="align-items:center"><span class="aico">${svg('flask')}</span><div class="atxt"><b style="font-size:13.5px;margin-bottom:0">Buzón de pruebas</b>Muestra lo que se enviaría. Nadie recibe estos mails.</div></div>
    <div class="glass tablecard"><div id="dt-mails">${dtHtml('mails')}</div>
      <div class="pager"><span class="tnum">${MAILS.length} mails · página ${O.mailPage + 1} de ${pages}</span><span class="pbtns"><button class="btn outline sm" data-oact="mprev" ${O.mailPage === 0 ? 'disabled' : ''}>Anterior</button><button class="btn outline sm" data-oact="mnext" ${O.mailPage >= pages - 1 ? 'disabled' : ''}>Siguiente</button></span></div></div></div>`;
}
function mailSheet(m) {
  const bg = document.createElement('div'); bg.className = 'sheet-bg';
  const sh = document.createElement('div'); sh.className = 'sheet'; sh.setAttribute('role', 'dialog'); sh.setAttribute('aria-modal', 'true'); sh.setAttribute('aria-labelledby', 'sh-t');
  sh.innerHTML = `<div class="shead"><div><h3 id="sh-t">${esc(KINDS[m.kind][0])}</h3><div style="margin-top:6px;display:flex;gap:8px;align-items:center;flex-wrap:wrap">${pill(STAT[m.status][0], STAT[m.status][1])}${m.statusReason ? `<span class="hint">${REASON[m.statusReason]}</span>` : ''}</div></div><button class="icon-ghost" data-close aria-label="Cerrar">${svg('x')}</button></div>
    <div class="mail"><dl class="mh"><dt>Asunto</dt><dd>${esc(m.subject)}</dd><dt>Para</dt><dd>${m.maskedRecipient}</dd><dt>Programado</dt><dd class="tnum">${f2(m.scheduledFor)}</dd><dt>Enviado</dt><dd class="tnum">${m.sentAt ? f2(m.sentAt) + ' ' + String(m.sentAt.getHours()).padStart(2, '0') + ':' + String(m.sentAt.getMinutes()).padStart(2, '0') : '—'}</dd></dl><div class="mb">${esc(m.bodyText)}</div></div>
    <div class="hint">Así sale el mail: texto plano, sin botones ni nombre del alumno.</div>`;
  const close = () => { bg.remove(); sh.remove(); };
  bg.addEventListener('click', close); sh.addEventListener('click', e => { if (e.target.closest('[data-close]')) close(); });
  document.body.append(bg, sh);
  sh.querySelector('[data-close]').focus();
}

function renderAll() {
  const mb = [
    '<span>Rol</span>', chip('orole', 'administrativo', 'Administrativo', O.role === 'administrativo'), chip('orole', 'director', 'Director', O.role === 'director'), '<span class="sep"></span>',
    '<span>Pantalla</span>', chip('oscr', 'cobranza', 'Cobranza · Para contactar', O.screen === 'cobranza'), chip('oscr', 'mails', 'Mails simulados', O.screen === 'mails'), '<span class="sep"></span>',
    ...(O.screen === 'cobranza' ? ['<span>Lista</span>', chip('olist', 'ok', 'Con alumnos', O.list === 'ok'), chip('olist', 'many', 'Más de 100 (142)', O.list === 'many'), chip('olist', 'empty', 'Vacía', O.list === 'empty'), chip('olist', 'loading', 'Cargando', O.list === 'loading'), chip('olist', 'error', 'Error', O.list === 'error')] : ['<span>Perfil</span>', chip('oprof', 'demo', 'Demo', O.profile === 'demo'), chip('oprof', 'prod', 'Producción', O.profile === 'prod')])
  ].join('');
  const active = O.screen === 'cobranza' ? 'cobranza' : 'configuracion';
  const title = O.screen === 'cobranza' ? 'Cobranza' : 'Mails simulados';
  const sub = O.screen === 'cobranza' ? 'Transferencias, pagos y alumnos con deuda vencida.' : 'Qué se enviaría, sin enviar nada.';
  const content = O.screen === 'cobranza' ? cobranzaView() : mailsView();
  const ks = document.activeElement && document.activeElement.id, pos = document.activeElement && document.activeElement.selectionStart;
  const y = scrollY;
  document.getElementById('app').innerHTML = shell(O.role, active, mb, title, sub, content);
  moveAllSliders();
  if (ks) { const e = document.getElementById(ks); if (e) { e.focus(); try { e.setSelectionRange(pos, pos); } catch (x) {} } }
  scrollTo(0, y);
}
function rerenderTables() { renderAll(); }
document.addEventListener('click', e => {
  const t = e.target, q = s => t.closest(s);
  let el;
  if ((el = q('[data-orole]'))) { O.role = el.dataset.orole; return renderAll(); }
  if ((el = q('[data-oscr]'))) { O.screen = el.dataset.oscr; return renderAll(); }
  if ((el = q('[data-olist]'))) { O.list = el.dataset.olist; return renderAll(); }
  if ((el = q('[data-oprof]'))) { O.profile = el.dataset.oprof; return renderAll(); }
  if (q('#theme')) { toggleTheme(); return renderAll(); }
  if (q('#burger')) { openDrawer(sidebarHtml(NAVS[O.role], 'cobranza', {})); return; }
  if ((el = q('[data-nav]'))) { if (el.dataset.nav === 'cobranza') { O.screen = 'cobranza'; return renderAll(); } return toast('Fuera del alcance de este mockup.'); }
  if ((el = q('[data-cotab]'))) { if (el.dataset.cotab !== 'ctc') toast('Otras pestañas de Cobranza: fuera del alcance de este mockup.'); return; }
  if ((el = q('[data-crumb]'))) return toast('Fuera del alcance de este mockup.');
  if ((el = q('[data-oact]'))) {
    const a = el.dataset.oact;
    if (a === 'retry') { O.list = 'ok'; return renderAll(); }
    if (a === 'criteria') return toast('Abre Configuración › Avisos de cobranza › General (otro Artifact).');
    if (a === 'next') return toast('Pasa a la página 2 (pide los siguientes 42 alumnos).');
    if (a === 'mnext') { O.mailPage++; return renderAll(); }
    if (a === 'mprev') { O.mailPage--; return renderAll(); }
  }
  if ((el = q('[data-dt]'))) {
    const k = el.dataset.dt, tid = el.dataset.t, tb = DT[tid];
    if (k === 'sort') { const c = el.dataset.c; tb.sort = tb.sort && tb.sort.id === c ? (tb.sort.dir === 'desc' ? { id: c, dir: 'asc' } : null) : { id: c, dir: 'desc' }; return rerenderTables(); }
    if (k === 'filter') { if (DT_POP) { dtClosePop(); return; } return dtOpenFilter(el, tid, el.dataset.c, rerenderTables); }
    if (k === 'reset') { tb.filters = {}; tb.search = ''; return renderAll(); }
    if (k === 'row') {
      const row = tb.data.find(r => String(tb.rowId(r)) === el.dataset.r);
      if (tid === 'contact') return toast(`Abre la cuenta corriente de ${row.studentName}.`);
      if (tid === 'mails') return mailSheet(row);
    }
  }
});
document.addEventListener('keydown', e => { if (e.key === 'Enter' && e.target.matches('[data-dt="row"]')) e.target.click(); });
document.addEventListener('input', e => { if (e.target.id === 'ct-search') { DT.contact.search = e.target.value; renderAll(); } });
renderAll();

if (document.fonts && document.fonts.ready) document.fonts.ready.then(() => { moveAllSliders(); setTimeout(moveAllSliders, 300); });
</script>

```
