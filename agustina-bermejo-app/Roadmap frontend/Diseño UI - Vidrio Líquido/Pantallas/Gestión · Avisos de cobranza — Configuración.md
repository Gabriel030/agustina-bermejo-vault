---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Facturación · Configuración · Avisos de cobranza
rol: Administrativo, Director
archivo original: GestionAvisosCobranzaConfiguracion.html
artifact: https://claude.ai/artifact/WVKmSo4cAXqTtosSVTH9Gu
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Gestión · Avisos de cobranza — Configuración

Resuelve **V2-18g1** (paquete de front de [[Fase V2-18 - Avisos de cobranza]], F1, G1 a G4, D-350, D-351, D-368, D-369, D-372) y **V2-18a** para esta parte: la configuración de avisos de cobranza en dos pasos.

## Qué muestra

- **Paso 1 · Cambios** (Configuración › Avisos de cobranza): chips fijos Carreras / Cursos con pago mensual / General, tabla de **Excepciones** (hereda de, lista, vigencia, estado) con "Agregar excepción"; línea de tiempo con los hitos Emisión, Vencimiento y Suspensión y los avisos como fichas (días, canales, repetición, fecha de ejemplo); editor de aviso inline; "Ajustes de envío" con herencia; tabs Avisos / Historial; barra fija "N cambios sin publicar" con Descartar y **Revisar cambios** (único gradient).
- **Paso 2 · Confirmar**: tabla **Hoy | Nuevo | Diferencia** (una fila por aviso o ajuste que cambia), vigencia (mañana por defecto, otra fecha desde mañana), motivo obligatorio, impacto, violaciones del servidor y el CTA según rol.
- **Resultado**: 202 "Propuesta enviada al director" (con el id del pedido y link a Aprobaciones) o 201 "Cambio publicado". Después la política queda con la franja "propuesta pendiente" y en solo lectura (administrativo) o con la versión nueva en el historial (director).
- Switches de mockup (no son UI real): rol (administrativo / director), estado (sin propuestas / propuesta pendiente en Carreras), impacto (listo / cargando / error), servidor (acepta / rechaza con 400).

Reglas que muestra: el aviso de emisión sale solo por la app y es único; dos avisos no pueden caer el mismo día respecto del mismo hito; días de 0 a 60; resumen tras la baja de 1 a 24 meses (D-373); vigencia mínima mañana (D-350); una propuesta abierta por política (409 si hay otra).

## Componentes a usar

- `PageContainer`, `Sidebar` / `MobileMenu` (grupo "Facturación" de D-219: **hoy el Sidebar es plano, ver pregunta 2**), `TopHeader`, `Breadcrumb`, `ThemeToggle`, `NotificationBell`.
- `Stepper` (`components/Stepper.jsx`) para los 2 pasos (completados en verde con tilde, el paso 1 clickeable al volver).
- `GlassCard`, `Tabs` `segmented` (Avisos / Historial), `Table` con `StatusPill` (Vigente success, Pendiente de aprobación warning), `Button` (`gradient` único por vista), `Input`, `Select`, `Textarea`, `Tooltip` (InfoTip de `components/charts`), `Skeleton` (impacto cargando), `EmptyState` (política sin avisos, sin excepciones), `toast`.
- Dialog corto solo para elegir la carrera o curso de una excepción (`Dialog` + `Select`); `Command` + `Popover` si la lista de carreras crece.
- **Componente nuevo `ReminderTimeline` + `ReminderNoticeCard`**: tres hitos con fichas (ya aprobado en el mockup previo; no hay línea de tiempo en el catálogo).
- **Componente nuevo `Switch`** (`npx shadcn add switch`): no existe en `components/ui`; hoy Mi perfil usa uno hecho a mano.
- **Reuso de V2-16**: comparación Hoy / Nuevo / Diferencia (`ConfigurationVersionComparison`) y `ViolationList` compartidos; no se duplican acá.
- Fecha de vigencia: `<input type="date">` con `min` = mañana (no hay calendario en el catálogo; ver pregunta 14).
- `Collapsible` no existe: el bloque "Ajustes de envío" es un botón con `aria-expanded` (patrón de `AdministrativoFacturacion.jsx`).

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

| Pantalla | Método y ruta | Rol (verificado en el controller) | Notas |
|---|---|---|---|
| Políticas (chips, tabla de excepciones) | `GET /billing-configuration/collection-reminder-schedules` | `@PreAuthorize ADMINISTRATIVO, DIRECTOR` (clase) | grupos `{group, versionId, effectiveFrom, noticeCount, hasOpenProposal}` y excepciones; **solo trae resumen**: la lista de avisos de la política sale de `…/{group}/versions` (la versión `EFFECTIVE`) |
| Lista de avisos y historial de una política | `GET …/collection-reminder-schedules/{group}/versions` y `…/{group}/exceptions/{targetId}/versions` | ídem | trae `proposedById` y `decidedById`, no nombres (pregunta 10) |
| Validación en vivo (paso 2) | `POST …/{group}/validation` y `…/{group}/exceptions/{targetId}/validation` | ídem | `{violations:[{code,message}]}`; con `followsGroupSchedule=true` responde 400 |
| Enviar o publicar | `POST …/{group}/changes` y `…/{group}/exceptions/{targetId}/changes` | ídem | **202** `{authorizationRequestId}` si propone el administrativo; **201** versión si publica el director |
| Quitar excepción | `POST …/{group}/exceptions/{targetId}/removal` `{effectiveFrom, changeReason}` | ídem | mismo 202/201 |
| Impacto (paso 2) | `POST /collection-reminders/impact` `{group, targetId?, schedule, effectiveFrom, globalSettings?}` | `@PreAuthorize ADMINISTRATIVO, DIRECTOR` | `{studentsWithChangedSchedule}`; no sirve para un cambio de solo ajustes globales (pregunta 9) |
| Ajustes generales: leer, validar, publicar | `GET /billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/versions`, `POST …/validation`, `POST …/changes` | ADMINISTRATIVO, DIRECTOR (por método) | valores: `suspensionNoticeEnabled`, `postWithdrawalSummaryMonths`, `emailWindowStart/End`, `dailyEmailCap`, `contactListDaysOverdue`, `contactListOverdueInstallments`, `dailyDigestEnabled` |
| Ajustes propios de una política | `sendingOverrides` dentro de `schedule` (mismas rutas de arriba) | ídem | 7 campos nulos = heredan; `dailyDigestEnabled` no se personaliza |
| Link a Aprobaciones | `GET /authorization-requests/{authorizationRequestId}` (bandeja ya mergeada) | solo lectura del paquete 14a-2 | la tabla Hoy/Nuevo/Diferencia de configuraciones en la bandeja es otro paquete |
| **Falta** | nombres de quién propuso y decidió; lista de carreras y cursos para elegir la excepción | — | endpoint a crear (o reusar catálogo de carreras y cursos existente) |

Seguridad real: los controllers de reminders usan `@PreAuthorize("hasAnyRole('ADMINISTRATIVO', 'DIRECTOR')")`. Aprobar o rechazar una propuesta es del director (circuito de autorización, `POST /authorization-requests/{id}/approve|reject`, 403 al administrativo). Preceptor, docente y alumno reciben 403.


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
<title>Avisos de cobranza · Configuración</title>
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

/* ===== Configuración de avisos ===== */
const TODAY = new Date(2026, 9, 27);
const addD = (d, n) => { const x = new Date(d); x.setDate(x.getDate() + n); return x; };
const fmtD = (d) => String(d.getDate()).padStart(2, '0') + '/' + String(d.getMonth() + 1).padStart(2, '0') + '/' + d.getFullYear();
const fmtDM = (d) => String(d.getDate()).padStart(2, '0') + '/' + String(d.getMonth() + 1).padStart(2, '0');
const isoD = (d) => d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
const TOMORROW = addD(TODAY, 1);
const EX = { ISSUANCE: new Date(2026, 10, 1), DUE_DATE: new Date(2026, 10, 11), SUSPENSION: new Date(2026, 10, 30) };
const MS = {
  ISSUANCE: { label: 'Emisión', sub: 'Se genera la cuota' },
  DUE_DATE: { label: 'Vencimiento', sub: 'Vence el pago' },
  SUSPENSION: { label: 'Suspensión', sub: 'Si sigue impaga' }
};
const MS_ORDER = ['ISSUANCE', 'DUE_DATE', 'SUSPENSION'];
const TYPES = {
  ISSUANCE_NOTICE: { label: 'Emisión', tip: 'Solo en la app, nunca por mail.' },
  AFTER_ISSUE_REMINDER: { label: 'Recordatorio', tip: 'El alumno puede apagar este mail si sale antes del vencimiento.' },
  BEFORE_DUE_REMINDER: { label: 'Por vencer', tip: 'Menciona el recargo diario. El alumno puede apagar este mail.' },
  AFTER_DUE_REMINDER: { label: 'Vencida', tip: 'Cuenta desde el vencimiento, no desde la gracia.' },
  BEFORE_SUSPENSION_REMINDER: { label: 'Antes de suspender', tip: 'Solo inscripciones con regla de suspensión.' }
};
const nid = (() => { let n = 100; return () => 'n' + (++n); })();
const N = (key, messageType, milestone, offsetDays, channels, repetition = null) => ({ noticeKey: key, messageType, milestone, offsetDays, channels, repetition });
const DEFAULT_NOTICES = () => [
  N('issuance', 'ISSUANCE_NOTICE', 'ISSUANCE', 0, ['IN_APP']),
  N('after-issue', 'AFTER_ISSUE_REMINDER', 'ISSUANCE', 5, ['IN_APP', 'EMAIL']),
  N('before-due', 'BEFORE_DUE_REMINDER', 'DUE_DATE', -1, ['IN_APP', 'EMAIL']),
  N('after-due', 'AFTER_DUE_REMINDER', 'DUE_DATE', 10, ['IN_APP', 'EMAIL']),
  N('before-suspension', 'BEFORE_SUSPENSION_REMINDER', 'SUSPENSION', -1, ['IN_APP', 'EMAIL'])
];
const GENERAL0 = { suspensionNoticeEnabled: true, postWithdrawalSummaryMonths: 6, emailWindowStart: '09:00', emailWindowEnd: '11:00', dailyEmailCap: 250, contactListDaysOverdue: 14, contactListOverdueInstallments: 2, dailyDigestEnabled: true };
const SET_FIELDS = [
  { key: 'emailWindow', label: 'Horario de mails', group: 'mails', tip: 'Solo días hábiles, hora de Argentina. La app no tiene horario.', keys: ['emailWindowStart', 'emailWindowEnd'], overridable: true },
  { key: 'dailyEmailCap', label: 'Tope diario', group: 'mails', kind: 'num', unit: ['mail', 'mails'], tip: 'Lo que no entra sale el próximo día hábil, por prioridad.', overridable: true },
  { key: 'dailyDigestEnabled', label: 'Resumen diario único', group: 'mails', kind: 'bool', tip: 'Un solo mail por alumno y día que reúne todo lo que vence o está vencido.', overridable: false },
  { key: 'suspensionNoticeEnabled', label: 'Aviso al suspender', group: 'baja', kind: 'bool', tip: 'Un solo aviso con cómo levantar la suspensión. Después, silencio.', overridable: true },
  { key: 'postWithdrawalSummaryMonths', label: 'Resumen tras la baja', group: 'baja', kind: 'num', unit: ['mes', 'meses'], min: 1, max: 24, tip: 'El día 1 de cada mes, hasta que el alumno salde. De 1 a 24.', overridable: true },
  { key: 'contactListDaysOverdue', label: 'Vencida hace', group: 'contactar', kind: 'num', unit: ['día', 'días'], tip: 'Sin pago ni comprobante en revisión. Entra a Para contactar.', overridable: true },
  { key: 'contactListOverdueInstallments', label: 'o cuotas vencidas', group: 'contactar', kind: 'num', unit: ['cuota', 'cuotas'], tip: 'Aunque ninguna llegue a los días de arriba.', overridable: true }
];
const GROUP_TITLES = { mails: ['Mails', 'mail'], baja: ['Suspensión y baja', 'shield'], contactar: ['Para contactar', 'phone'] };

const POLICIES = [
  { id: 'PROGRAMS', kind: 'GROUP', title: 'Carreras', sub: 'Todas las carreras', icon: 'graduation', scope: 'las carreras', version: 1, from: new Date(2026, 9, 1), notices: DEFAULT_NOTICES(), overrides: {}, pending: null,
    history: [{ label: 'v1', status: 'EFFECTIVE', from: new Date(2026, 9, 1), summary: ['Valores iniciales'], reason: 'Cadencia de cinco avisos acordada con Dirección.', by: 'Publicada al activar los avisos' }] },
  { id: 'MONTHLY_COURSES', kind: 'GROUP', title: 'Cursos con pago mensual', sub: 'Solo cursos que cobran por mes', icon: 'book', scope: 'los cursos con pago mensual', version: 1, from: new Date(2026, 9, 1), notices: DEFAULT_NOTICES(), overrides: {}, pending: null,
    history: [{ label: 'v1', status: 'EFFECTIVE', from: new Date(2026, 9, 1), summary: ['Valores iniciales'], reason: 'Misma cadencia que Carreras.', by: 'Publicada al activar los avisos' }] },
  { id: 'EXC_NURSING', kind: 'EXCEPTION', parent: 'PROGRAMS', targetId: 12, title: 'Tecnicatura en Enfermería', sub: 'Excepción de Carreras', icon: 'branch', scope: 'Tecnicatura en Enfermería', version: 1, from: new Date(2026, 9, 5),
    notices: [N('e1', 'ISSUANCE_NOTICE', 'ISSUANCE', 0, ['IN_APP']), N('e2', 'BEFORE_DUE_REMINDER', 'DUE_DATE', -3, ['IN_APP', 'EMAIL']), N('e3', 'AFTER_DUE_REMINDER', 'DUE_DATE', 5, ['IN_APP', 'EMAIL'], { everyDays: 7, until: 'SUSPENSION' }), N('e4', 'BEFORE_SUSPENSION_REMINDER', 'SUSPENSION', -2, ['IN_APP', 'EMAIL'])],
    overrides: { dailyEmailCap: 120 }, pending: null,
    history: [{ label: 'v1', status: 'EFFECTIVE', from: new Date(2026, 9, 5), summary: ['Excepción creada'], reason: 'Enfermería necesita más margen entre avisos.', by: 'Lic. Andrea Molina' }] }
];
const EXCEPTION_TARGETS = ['Tecnicatura en Radiología', 'Instrumentación Quirúrgica', 'Curso de RCP y primeros auxilios'];
const GENERAL = { id: 'GENERAL', kind: 'GENERAL', title: 'General', sub: 'Ajustes para todo el instituto', icon: 'sliders', version: 1, from: new Date(2026, 9, 1), values: { ...GENERAL0 }, pending: null,
  history: [{ label: 'v1', status: 'EFFECTIVE', from: new Date(2026, 9, 1), summary: ['Valores iniciales'], reason: 'Valores por defecto de la política.', by: 'Publicada al activar los avisos' }] };

const C = {
  role: 'administrativo',
  sel: 'PROGRAMS',
  tab: 'current',
  phase: 'edit',
  drafts: {},
  openSettings: false,
  custom: {},
  scen: { impact: 'ready', server: 'ok', pending: 'none' },
  startMode: 'tomorrow', startDate: isoD(TOMORROW), reason: '', reasonErr: false, violations: [], submitting: false,
  result: null
};
const pol = (id) => id === 'GENERAL' ? GENERAL : POLICIES.find(p => p.id === id);
const allPols = () => [...POLICIES];
const clone = (x) => JSON.parse(JSON.stringify(x));
function draftOf(id) {
  if (!C.drafts[id]) {
    const p = pol(id);
    C.drafts[id] = id === 'GENERAL' ? { values: clone(GENERAL.values), remove: false, created: false } : { notices: clone(p.notices), overrides: clone(p.overrides), remove: false, created: !!p.isNew };
  }
  return C.drafts[id];
}
const sameNotice = (a, b) => a.messageType === b.messageType && a.milestone === b.milestone && a.offsetDays === b.offsetDays && a.channels.slice().sort().join() === b.channels.slice().sort().join() && JSON.stringify(a.repetition) === JSON.stringify(b.repetition);
function noticeDiff(p, d) {
  const out = [];
  const byKey = new Map(p.notices.map(n => [n.noticeKey, n]));
  const keep = new Set();
  d.notices.forEach(n => {
    if (n._removed) return;
    keep.add(n.noticeKey);
    const b = byKey.get(n.noticeKey);
    if (!b) out.push({ change: 'ADDED', before: null, after: n });
    else if (!sameNotice(b, n)) out.push({ change: 'EDITED', before: b, after: n });
  });
  p.notices.forEach(n => { if (!keep.has(n.noticeKey)) out.push({ change: 'REMOVED', before: n, after: null }); });
  return out;
}
const effKey = (key, p, d) => (d.overrides && d.overrides[key] !== undefined) ? d.overrides[key] : GENERAL.values[key];
function settingChanges(id) {
  const d = draftOf(id), p = pol(id);
  const rows = [];
  if (id === 'GENERAL') {
    SET_FIELDS.forEach(f => {
      const keys = f.keys || [f.key];
      if (keys.some(k => d.values[k] !== GENERAL.values[k])) rows.push({ f, before: GENERAL.values, after: d.values, prefix: '' });
    });
  } else {
    SET_FIELDS.filter(f => f.overridable).forEach(f => {
      const keys = f.keys || [f.key];
      const bo = p.overrides, ao = d.overrides;
      if (keys.some(k => bo[k] !== ao[k])) {
        rows.push({ f, before: Object.fromEntries(keys.map(k => [k, bo[k] !== undefined ? bo[k] : GENERAL.values[k]])), after: Object.fromEntries(keys.map(k => [k, ao[k] !== undefined ? ao[k] : GENERAL.values[k]])), prefix: 'Propio · ', inheritB: keys.every(k => bo[k] === undefined), inheritA: keys.every(k => ao[k] === undefined) });
      }
    });
  }
  return rows;
}
const changeCount = (id) => { const d = C.drafts[id]; if (!d) return 0; const p = pol(id); return (id === 'GENERAL' ? 0 : noticeDiff(p, d).length) + settingChanges(id).length + (d.remove ? 1 : 0) + (d.created ? 1 : 0); };

/* --- textos --- */
const daysTxt = (n) => `${n} ${n === 1 ? 'día' : 'días'}`;
function offsetTxt(n, ms) { if (n === 0) return ms === 'ISSUANCE' ? 'Al emitir' : 'Mismo día'; return (n > 0 ? '+' : '−') + daysTxt(Math.abs(n)); }
function noticeDate(n) { return addD(EX[n.milestone], n.offsetDays); }
function chTxt(ch) { const a = ch.includes('IN_APP'), m = ch.includes('EMAIL'); return a && m ? 'App y mail' : m ? 'Solo mail' : 'Solo app'; }
function repTxt(n) { return n.repetition ? `Cada ${daysTxt(n.repetition.everyDays)} hasta ${n.repetition.until === 'DUE_DATE' ? 'el vencimiento' : 'la suspensión'}` : null; }
function setVal(f, v) {
  if (f.key === 'emailWindow') return `${v.emailWindowStart.slice(0, 2)}–${v.emailWindowEnd.slice(0, 2)} h`;
  if (f.kind === 'bool') return v[f.key] ? 'Activado' : 'Apagado';
  const x = v[f.key]; return `${x} ${x === 1 ? f.unit[0] : f.unit[1]}`;
}
function setDiff(f, b, a) {
  if (f.kind === 'bool') return `<span class="diffpos">${a[f.key] ? 'Se activa' : 'Se apaga'}</span>`;
  if (f.key === 'emailWindow') { const d = (Number(a.emailWindowEnd.slice(0, 2)) - Number(a.emailWindowStart.slice(0, 2))) - (Number(b.emailWindowEnd.slice(0, 2)) - Number(b.emailWindowStart.slice(0, 2))); return d === 0 ? '<span class="muted">Otro horario</span>' : `<span class="diffpos">${d > 0 ? '+' : '−'}${Math.abs(d)} h de franja</span>`; }
  const d = a[f.key] - b[f.key]; return `<span class="diffpos">${d > 0 ? '+' : '−'}${Math.abs(d)} ${Math.abs(d) === 1 ? f.unit[0] : f.unit[1]}</span>`;
}

/* --- validación (simula POST …/validation) --- */
function validate(id) {
  const d = draftOf(id), v = [];
  if (id === 'GENERAL') {
    const x = d.values;
    if (x.emailWindowEnd <= x.emailWindowStart) v.push({ code: 'INVALID_COLLECTION_REMINDER_SETTINGS', message: 'El horario de envío tiene que terminar después de empezar.' });
    if (!(x.dailyEmailCap >= 1)) v.push({ code: 'INVALID_COLLECTION_REMINDER_SETTINGS', message: 'El tope diario tiene que ser de al menos 1 mail.' });
    if (!(x.postWithdrawalSummaryMonths >= 1 && x.postWithdrawalSummaryMonths <= 24)) v.push({ code: 'INVALID_COLLECTION_REMINDER_SETTINGS', message: 'El resumen tras la baja va de 1 a 24 meses.' });
    if (!(x.contactListDaysOverdue >= 1) || !(x.contactListOverdueInstallments >= 1)) v.push({ code: 'INVALID_COLLECTION_REMINDER_SETTINGS', message: 'Los umbrales de Para contactar tienen que ser de al menos 1.' });
  } else {
    const live = d.notices.filter(n => !n._removed);
    if (live.length > 20) v.push({ code: 'INVALID_COLLECTION_REMINDER_SCHEDULE', message: 'Una lista puede tener hasta 20 avisos.' });
    const seen = new Set();
    live.forEach(n => { const k = n.milestone + n.offsetDays; if (seen.has(k)) v.push({ code: 'INVALID_COLLECTION_REMINDER_SCHEDULE', message: `Hay dos avisos el mismo día respecto de ${MS[n.milestone].label.toLowerCase()} (${offsetTxt(n.offsetDays, n.milestone)}).` }); seen.add(k); });
    const o = d.overrides;
    if (o.postWithdrawalSummaryMonths !== undefined && !(o.postWithdrawalSummaryMonths >= 1 && o.postWithdrawalSummaryMonths <= 24)) v.push({ code: 'INVALID_COLLECTION_REMINDER_SETTINGS', message: 'El resumen tras la baja va de 1 a 24 meses.' });
    if (o.dailyEmailCap !== undefined && !(o.dailyEmailCap >= 1)) v.push({ code: 'INVALID_COLLECTION_REMINDER_SETTINGS', message: 'El tope diario tiene que ser de al menos 1 mail.' });
  }
  if (C.startMode === 'date' && C.startDate < isoD(TOMORROW)) v.push({ code: 'EFFECTIVE_FROM_BEFORE_NEXT_DAY', message: `La vigencia es desde mañana (${fmtD(TOMORROW)}) como mínimo.` });
  if (C.scen.server === 'violations' && C.phase === 'confirm') {
    v.push({ code: 'INVALID_COLLECTION_REMINDER_SCHEDULE', message: 'Un aviso de emisión no puede salir por mail.' });
  }
  return v;
}

/* --- vistas --- */
function chipsView() {
  const base = [POLICIES[0], POLICIES[1], GENERAL];
  const mk = (p) => {
    const n = changeCount(p.id);
    return `<button type="button" class="pchip" data-pol="${p.id}" aria-pressed="${C.sel === p.id}"><span class="pico">${svg(p.icon)}</span><span style="min-width:0"><b>${p.title}</b><small>${p.kind === 'GENERAL' ? p.sub : `${p.notices.length} avisos · desde ${fmtDM(p.from)}`}</small>
      <span style="display:flex;gap:6px;flex-wrap:wrap;margin-top:2px">${p.pending ? '<span class="tag neu">Pendiente de aprobación</span>' : ''}${n ? `<span class="tag warn">${n} sin publicar</span>` : ''}</span></span></button>`;
  };
  const exc = POLICIES.filter(p => p.kind === 'EXCEPTION');
  const excRows = exc.map(p => `<tr class="row ${C.sel === p.id ? 'in-sel' : ''}" data-pol="${p.id}" style="cursor:pointer"><td class="c-pl"><button class="link" style="color:var(--ink);font-weight:700" data-pol="${p.id}">${p.title}</button>${p.isNew ? ' <span class="tag acc">Nueva</span>' : ''}</td><td>${POLICIES.find(x => x.id === p.parent).title}</td><td class="tnum">${p.notices.length} avisos</td><td class="tnum">${fmtD(p.from)}</td><td>${p.pending ? pill('warning', 'Pendiente de aprobación') : pill('success', 'Vigente')}</td><td class="c-pr num">${svg('arrowr', 'style="width:15px;height:15px;color:var(--ink-faint)"')}</td></tr>`).join('');
  return `<section aria-label="Políticas de avisos" class="stack" style="gap:14px">
    <div class="row-between"><h2 class="section-title" style="display:flex;align-items:center;gap:6px">Políticas ${tip('Cada grupo tiene su propia línea de tiempo. Los cursos de pago único no tienen cuotas que vencer, así que no reciben avisos de cobranza.', 'left')}</h2></div>
    <div class="chips">${base.map(mk).join('')}</div>
    <div class="glass tablecard"><div class="row-between" style="padding:14px 20px 8px"><h3 class="section-title" style="font-size:14.5px;display:flex;align-items:center;gap:6px">Excepciones <span class="count-pill">${exc.length}</span> ${tip('Una excepción pisa la política del grupo solo para esa carrera o curso.')}</h3><button class="btn outline sm" data-act="new-exc">${svg('plus', 'style="width:14px;height:14px"')} Agregar excepción</button></div>
    ${exc.length ? `<div class="tscroll"><table style="min-width:620px"><thead><tr><th class="c-pl">Carrera o curso</th><th>Hereda de</th><th>Lista</th><th>Rige desde</th><th>Estado</th><th></th></tr></thead><tbody>${excRows}</tbody></table></div>` : `<div class="empty"><b>Sin excepciones</b><p>Todas las carreras y cursos usan la política de su grupo.</p></div>`}</div></section>`;
}
function noticeCard(n, locked) {
  const state = n._state;
  const t = TYPES[n.messageType];
  return `<div class="notice-card ${state || ''}" ${locked ? '' : `data-edit="${n.noticeKey}"`}>
    <div class="nt"><b>${t.label}</b><span style="display:flex;gap:4px;align-items:center">${state === 'added' ? '<span class="tag" style="background:var(--success-bg);color:var(--success)">Nuevo</span>' : state === 'edited' ? '<span class="tag warn">Editado</span>' : state === 'removed' ? '<span class="tag neu">Se elimina</span>' : ''}${tip(t.tip, 'right')}</span></div>
    <div class="nd">${offsetTxt(n.offsetDays, n.milestone)}</div>
    <div class="nm"><span style="display:inline-flex;align-items:center;gap:4px">${n.channels.includes('EMAIL') ? svg('mail') : ''}${svg('bell')}</span><span>${chTxt(n.channels)}</span>${n.repetition ? `<span style="display:inline-flex;align-items:center;gap:4px">${svg('repeat')}${repTxt(n)}</span>` : ''}</div>
    <div class="nm tnum">Sale el ${fmtDM(noticeDate(n))}</div>
    ${locked ? '' : `<div class="nact">${state === 'removed' ? `<button class="btn ghost xs" data-restore="${n.noticeKey}">Deshacer</button>` : `<button class="icon-ghost" data-edit="${n.noticeKey}" aria-label="Editar aviso ${t.label}" title="Editar">${svg('pencil')}</button><button class="icon-ghost" data-dup="${n.noticeKey}" aria-label="Duplicar aviso ${t.label}" title="Duplicar">${svg('copy')}</button><button class="icon-ghost" data-del="${n.noticeKey}" aria-label="Eliminar aviso ${t.label}" title="Eliminar">${svg('trash')}</button>`}</div>`}
  </div>`;
}
function timelineView(p, locked) {
  const d = draftOf(p.id);
  const byKey = new Map(p.notices.map(n => [n.noticeKey, n]));
  const list = d.notices.map(n => {
    const b = byKey.get(n.noticeKey);
    const s = n._removed ? 'removed' : !b ? 'added' : sameNotice(b, n) ? '' : 'edited';
    return { ...n, _state: s };
  });
  const groups = MS_ORDER.map(m => {
    const items = list.filter(n => n.milestone === m).sort((a, b) => a.offsetDays - b.offsetDays);
    return `<div class="tl-group"><div class="tl-ms"><span class="dot3"></span><b>${MS[m].label}</b><small class="tnum">${fmtD(EX[m])}</small></div>
      <div class="notices">${items.length ? items.map(n => noticeCard(n, locked)).join('') : `<div class="hint" style="padding:10px 4px">Sin avisos en este hito.</div>`}</div></div>`;
  }).join('');
  return `<div class="tl">${groups}</div><div class="hint">Fechas de ejemplo: cuota emitida el ${fmtD(EX.ISSUANCE)}, vence el ${fmtD(EX.DUE_DATE)} y se suspende el ${fmtD(EX.SUSPENSION)}.</div>`;
}
function hoursSel(id, val) {
  const opts = Array.from({ length: 15 }, (_, i) => String(i + 6).padStart(2, '0') + ':00');
  return `<span class="select-wrap"><select class="select" id="${id}" aria-label="${id === 'win-s' ? 'Desde' : 'Hasta'}">${opts.map(o => `<option ${o === val ? 'selected' : ''}>${o}</option>`).join('')}</select>${svg('chev')}</span>`;
}
function settingsEditor(id, locked) {
  const d = draftOf(id), isG = id === 'GENERAL';
  const customizing = isG || C.custom[id] || Object.keys(d.overrides).length > 0;
  const valOf = (f) => isG ? d.values : Object.fromEntries((f.keys || [f.key]).map(k => [k, d.overrides[k] !== undefined ? d.overrides[k] : GENERAL.values[k]]));
  const overridden = (f) => !isG && (f.keys || [f.key]).some(k => d.overrides[k] !== undefined);
  const changed = (f) => { const keys = f.keys || [f.key]; return isG ? keys.some(k => d.values[k] !== GENERAL.values[k]) : keys.some(k => d.overrides[k] !== pol(id).overrides[k]); };
  const errOf = (f, v) => {
    if (f.key === 'emailWindow') return v.emailWindowEnd <= v.emailWindowStart ? 'Tiene que terminar después de empezar' : '';
    if (f.kind !== 'num') return '';
    const x = v[f.key]; if (!(x >= (f.min || 1))) return `Al menos ${f.min || 1}`; if (f.max && x > f.max) return `De ${f.min} a ${f.max}`; return '';
  };
  const ctrl = (f) => {
    const v = valOf(f);
    if (locked) return `<b class="tnum">${setVal(f, v)}</b>`;
    if (f.key === 'emailWindow') return `<span class="hours">${hoursSel('win-s', v.emailWindowStart)}<span class="muted">–</span>${hoursSel('win-e', v.emailWindowEnd)}</span>`;
    if (f.kind === 'bool') return switchBtn('s-' + f.key, v[f.key], f.label);
    return `<input class="input sm ${errOf(f, v) ? 'bad' : ''}" id="s-${f.key}" inputmode="numeric" value="${v[f.key]}" aria-label="${f.label}">`;
  };
  const fields = SET_FIELDS.filter(f => isG || f.overridable);
  if (!isG && !customizing) {
    const sum = fields.map(f => setVal(f, GENERAL.values).replace(/^Activado$/, f.label.toLowerCase() + ': sí').replace(/^Apagado$/, f.label.toLowerCase() + ': no')).join(' · ');
    return `<div class="setrow" style="grid-column:1/-1"><div class="sr1"><span style="flex-wrap:wrap">${svg('layers', 'style="width:14px;height:14px"')} Hereda del general:</span>${locked ? '' : '<button class="btn outline sm" data-act="customize">Personalizar</button>'}</div><div class="hint tnum" style="line-height:1.6">${sum}</div></div>`;
  }
  const groups = [['mails', 'Cuándo se envía'], ['baja', 'Suspensión y baja'], ['contactar', 'Para contactar']];
  const html = groups.map(([g, title]) => { const fs = fields.filter(f => f.group === g); if (!fs.length) return ''; return `<div class="setgroup"><h4 style="display:flex;align-items:center;gap:6px">${svg(GROUP_TITLES[g][1], 'style="width:14px;height:14px"')}${title}</h4>
    ${fs.map(f => { const v = valOf(f), er = errOf(f, v); return `<div class="setrow ${changed(f) ? 'changed' : ''}"><div class="sr1"><span>${f.label}${tip(f.tip, 'right')}${overridden(f) ? '<span class="tag acc" style="margin-left:4px">Propio</span>' : ''}</span>${ctrl(f)}</div>${er ? `<span class="err">${er}</span>` : ''}${overridden(f) ? `<div class="inherit"><span>General: <b class="tnum">${setVal(f, GENERAL.values)}</b></span></div>` : ''}</div>`; }).join('')}</div>`; }).join('');
  return html + (!isG && !locked ? `<div style="grid-column:1/-1"><button class="link" data-act="inherit-all">Volver a heredar todo del general</button></div>` : '');
}
function switchBtn(id, on, label) { return `<button type="button" class="switch" role="switch" id="${id}" aria-checked="${on}" aria-label="${esc(label)}"></button>`; }

function pendingStrip(p) {
  if (!p.pending) return '';
  return `<div class="strip" role="status"><span class="aico" style="width:36px;height:36px;border-radius:12px;display:grid;place-items:center;background:var(--warning-bg);color:var(--warning)">${svg('clock')}</span>
    <div class="grow"><b>Hay una propuesta pendiente en ${p.title} · ${p.pending.count} ${p.pending.count === 1 ? 'cambio' : 'cambios'}</b><small>Vence el ${fmtD(p.pending.expires)} si nadie la decide. Mientras tanto la política está en solo lectura.</small></div>
    ${C.role === 'administrativo' ? '<button class="btn outline sm" data-act="withdraw">Retirar propuesta</button>' : ''}<button class="btn outline sm" data-act="to-approvals">${C.role === 'director' ? 'Decidir en Aprobaciones' : 'Ver en Aprobaciones'}</button></div>`;
}
function historyView(p) {
  const labels = { EFFECTIVE: ['success', 'Vigente'], SCHEDULED: ['accent', 'Programada'], PENDING: ['warning', 'Pendiente'], REJECTED: ['danger', 'Rechazada'], EXPIRED: ['neutral', 'Venció'], REPLACED: ['neutral', 'Reemplazada'] };
  const rows = [...(p.pending ? [{ label: 'Propuesta', status: 'PENDING', from: p.pending.from, summary: [`${p.pending.count} cambios`], reason: p.pending.reason, by: 'Romina Castro' }] : []), ...p.history];
  const prevH = DT['hist-' + p.id];
  const t = dtInit('hist-' + p.id, { data: rows, rowId: r => r.label + r.status, minWidth: 700,
    emptyHtml: '<div class="empty"><b>Todavía no hay versiones</b><p>Cuando se publique el primer cambio, queda registrado acá.</p></div>', cols: [
      { id: 'label', label: 'Versión', value: r => r.label, render: r => `<b>${r.label}</b>`, width: 110 },
      { id: 'what', label: 'Qué cambió', value: r => r.summary.join(), render: r => `<span style="display:flex;gap:6px;flex-wrap:wrap;align-items:center">${r.summary.map(s => `<span class="tag neu" style="text-transform:none;letter-spacing:0;font-size:12px;font-weight:600">${esc(s)}</span>`).join('')}${tip(r.reason + (r.rejection ? ' · Rechazo: ' + r.rejection : ''), 'right')}</span>` },
      { id: 'from', label: 'Rige desde', sortable: true, value: r => isoD(r.from), render: r => `<span class="tnum">${fmtD(r.from)}</span>`, width: 130 },
      { id: 'status', label: 'Estado', value: r => r.status, filter: { label: v => labels[v][1] }, render: r => pill(labels[r.status][0], labels[r.status][1]), width: 150 },
      { id: 'by', label: 'Quién', value: r => r.by, render: r => `<span class="muted">${esc(r.by)}</span>`, hideInCard: true }
    ], sort: prevH ? prevH.sort : { id: 'from', dir: 'desc' } });
  if (prevH) t.filters = prevH.filters;
  return `<div class="glass tablecard" id="dt-hist">${dtHtml('hist-' + p.id)}</div>`;
}
function editorView() {
  const p = pol(C.sel);
  const locked = !!p.pending;
  const d = draftOf(p.id);
  const n = changeCount(p.id);
  const isG = p.kind === 'GENERAL';
  const stat = p.pending ? pill('warning', 'Pendiente de aprobación') : pill('success', `v${p.version} · desde ${fmtDM(p.from)}`);
  const customCount = isG ? 0 : Object.keys(d.overrides).length;
  const live = isG ? 1 : d.notices.filter(x => !x._removed).length;
  const body = isG ? `<div class="setgroups">${settingsEditor('GENERAL', locked)}</div>` :
    `${ND ? noticeEditor() : ''}${live || d.notices.length ? timelineView(p, locked) : `<div class="empty"><div class="eico" style="background:var(--neutral-bg);color:var(--ink-faint)">${svg('belloff')}</div><b>Esta política no tiene avisos</b><p>Los alumnos no recibirán recordatorios de cobranza.</p><button class="btn outline sm" data-act="add">Agregar el primer aviso</button></div>`}
    <div style="border-top:1px solid var(--border);padding-top:16px"><button class="collapse-h" data-act="toggle-settings" aria-expanded="${C.openSettings}"><span>Ajustes de envío<span class="count-pill ${customCount ? 'acc' : ''}">${customCount ? customCount + ' propios' : 'Hereda todo'}</span></span>${svg('chev')}</button>
    ${C.openSettings ? `<div class="setgroups" style="margin-top:14px">${settingsEditor(p.id, locked)}</div>` : ''}</div>`;
  const removeBtn = p.kind === 'EXCEPTION' && !locked ? `<button class="btn outline sm" data-act="remove-exc">Quitar excepción</button>` : '';
  const back = p.kind === 'EXCEPTION' ? `<button class="back" data-pol="PROGRAMS">${svg('back')} Volver a Carreras</button>` : '';
  return `${back}${pendingStrip(p)}
  <div class="row-between">${tabs('ctabs', [{ id: 'current', label: isG ? 'Ajustes' : 'Avisos' }, { id: 'history', label: 'Historial' }], C.tab, 'ctab')}${removeBtn}</div>
  ${C.tab === 'history' ? historyView(p) : `<div class="glass panel" style="gap:18px">
    <div class="row-between"><h2 style="display:flex;align-items:center;gap:6px">${p.title} ${isG ? tip('Valores del instituto. Cada política puede personalizar algunos.') : tip('Cada aviso sale solo si la cuota sigue impaga. Nada rige hasta que publicás o el director aprueba.')}</h2>
      <div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center">${isG ? '' : `<button class="btn outline sm" data-act="add" ${locked ? 'disabled' : ''}>${svg('plus', 'style="width:14px;height:14px"')} Agregar aviso</button>`}${stat}
      ${isG ? '' : `<span class="pill neutral" style="gap:6px">${svg('lock', 'style="width:12px;height:12px"')}El alumno apaga mails${tip('El alumno solo puede apagar los mails que salen antes del vencimiento. Con la inscripción suspendida no sale ningún aviso.', 'right')}</span>`}</div></div>
    ${body}</div>`}
  ${n && C.tab === 'current' && !locked ? `<div class="glass fixedbar" role="region" aria-label="Cambios sin publicar"><span style="display:flex;align-items:center;gap:8px;font-family:var(--font-head);font-weight:600"><span style="width:10px;height:10px;border-radius:50%;background:var(--warning)"></span>${n} ${n === 1 ? 'cambio' : 'cambios'} sin publicar</span><span style="display:flex;gap:8px"><button class="btn outline" data-act="discard">Descartar</button><button class="btn gradient" data-act="review">Revisar cambios</button></span></div>` : ''}`;
}
/* --- paso 2 --- */
function compareRows(p) {
  const d = draftOf(p.id), rows = [];
  if (d.remove) rows.push({ label: 'Excepción de ' + p.title, hoy: `${p.notices.length} avisos propios`, nuevo: 'Vuelve a la política de Carreras', diff: '<span class="diffdel">Se quita</span>' });
  if (d.created) rows.push({ label: 'Excepción de ' + p.title, hoy: 'Sigue a Carreras', nuevo: `${d.notices.filter(n => !n._removed).length} avisos propios`, diff: '<span class="diffadd">Se crea</span>' });
  if (p.id !== 'GENERAL' && !d.remove) noticeDiff(p, d).forEach(r => {
    const ref = r.after || r.before;
    const fmt = (n) => `${offsetTxt(n.offsetDays, n.milestone)} · ${MS[n.milestone].label.toLowerCase()}<br><span class="hint">${chTxt(n.channels)}${n.repetition ? ' · ' + repTxt(n) : ''}</span>`;
    let diff;
    if (r.change === 'ADDED') diff = '<span class="diffadd">Se agrega</span>';
    else if (r.change === 'REMOVED') diff = '<span class="diffdel">Se elimina</span>';
    else { const a = MS_ORDER.indexOf(r.before.milestone) * 1000 + r.before.offsetDays, b = MS_ORDER.indexOf(r.after.milestone) * 1000 + r.after.offsetDays; const dd = r.after.offsetDays - r.before.offsetDays; diff = r.before.milestone === r.after.milestone && dd ? `<span class="diffpos">${dd > 0 ? '+' : '−'}${daysTxt(Math.abs(dd))}</span>` : '<span class="muted">Otros valores</span>'; }
    rows.push({ label: `${r.change === 'ADDED' ? 'Aviso nuevo · ' : r.change === 'REMOVED' ? 'Aviso eliminado · ' : ''}${TYPES[ref.messageType].label}`, hoy: r.before ? fmt(r.before) : '—', nuevo: r.after ? fmt(r.after) : '—', diff });
  });
  if (!d.remove) settingChanges(p.id).forEach(r => rows.push({ label: r.prefix + r.f.label, hoy: (r.inheritB ? 'Hereda · ' : '') + setVal(r.f, r.before), nuevo: (r.inheritA ? 'Hereda · ' : '') + setVal(r.f, r.after), diff: setDiff(r.f, r.before, r.after) }));
  return rows;
}
function impactCard(p) {
  const s = C.scen.impact;
  let inner;
  if (p.id === 'GENERAL') inner = `<div class="impact"><span class="iico">${svg('users')}</span><div><div style="font-weight:700">Todos los alumnos con cuotas abiertas</div><div class="hint">Son ajustes del instituto: no mueven avisos ya programados.</div></div></div>`;
  else if (s === 'loading') inner = `<div aria-busy="true" aria-label="Calculando impacto" style="display:flex;flex-direction:column;gap:8px"><div class="skel" style="height:34px;width:90px"></div><div class="skel" style="width:60%"></div></div>`;
  else if (s === 'error') inner = `<div class="alert danger" style="padding:10px 14px"><div class="atxt"><b>No pudimos calcular el impacto</b>Podés enviar el cambio igual. <button class="link" data-act="retry-impact">Reintentar</button></div></div>`;
  else inner = `<div class="impact"><span class="iico">${svg('users')}</span><span class="ibig">40</span><div style="font-weight:600">Alumnos afectados</div></div>`;
  return `<div class="glass panel"><div class="label-up" style="display:flex;gap:6px;align-items:center">Impacto ${tip('Alumnos con un aviso programado que cambia: los que reciben un aviso en otra fecha, uno nuevo o dejan de recibir uno.', 'right')}</div>${inner}</div>`;
}
function confirmView() {
  const p = pol(C.sel), isDir = C.role === 'director';
  const rows = compareRows(p);
  const viol = C.violations;
  const dateOk = C.startMode === 'tomorrow' || C.startDate >= isoD(TOMORROW);
  const table = `<div class="tscroll cmp-wrap"><table class="cmp-table" style="min-width:640px"><thead><tr><th class="c-pl">Qué cambia</th><th>Hoy · v${p.version}</th><th class="chg">Nuevo</th><th class="num c-pr">Diferencia</th></tr></thead><tbody>${rows.map(r => `<tr><td class="c-pl"><b>${r.label}</b></td><td class="muted">${r.hoy}</td><td class="chg"><b>${r.nuevo}</b></td><td class="num c-pr">${r.diff}</td></tr>`).join('')}</tbody></table></div>
  <div class="datatable-cards cmp">${rows.map(r => `<div class="rowcard" style="cursor:default"><b>${r.label}</b><div class="rc"><span>Hoy</span><span class="struck">${r.hoy}</span></div><div class="rc"><span>Nuevo</span><b>${r.nuevo}</b></div><div class="rc"><span>Diferencia</span>${r.diff}</div></div>`).join('')}</div>`;
  return `<div class="stack" style="gap:18px">
    <div class="glass tablecard"><div style="padding:18px 22px 4px" class="row-between"><h2 class="section-title">Qué cambia en ${p.title}</h2><span class="hint">${rows.length} ${rows.length === 1 ? 'cambio' : 'cambios'}</span></div>${rows.length ? table : '<div class="empty"><b>No cambiaste ningún valor</b></div>'}</div>
    <div class="grid2">
      <div class="glass panel"><div class="field"><label>Vigencia</label>
        <div class="radio-row" role="radiogroup" aria-label="Vigencia"><label><input type="radio" name="start" value="tomorrow" ${C.startMode === 'tomorrow' ? 'checked' : ''}> Desde mañana (${fmtD(TOMORROW)})</label><label><input type="radio" name="start" value="date" ${C.startMode === 'date' ? 'checked' : ''}> Desde otra fecha</label></div>
        ${C.startMode === 'date' ? `<input type="date" class="input ${dateOk ? '' : 'bad'}" id="start-date" value="${C.startDate}" min="${isoD(TOMORROW)}" aria-label="Fecha de vigencia">${dateOk ? '' : `<span class="field-err">Elegí desde mañana (${fmtD(TOMORROW)}) en adelante.</span>`}` : ''}
        <small class="tnum">Rige desde el <b>${fmtD(C.startMode === 'tomorrow' ? TOMORROW : new Date(C.startDate + 'T00:00:00'))}</b> para ${p.scope ? 'las facturas abiertas de ' + p.scope : 'todas las facturas abiertas'}. Como mínimo desde mañana.</small></div>
        <div class="field"><label for="reason">Motivo (obligatorio)</label><textarea class="textarea ${C.reasonErr ? 'bad' : ''}" id="reason" placeholder="Ej.: el aviso previo pasa a dos días antes.">${esc(C.reason)}</textarea>${C.reasonErr ? '<span class="field-err">Contá el motivo del cambio.</span>' : ''}</div></div>
      ${impactCard(p)}
    </div>
    ${viol.length ? `<ul class="violations" role="alert"><b style="margin-left:-18px;margin-bottom:2px">No pudimos guardar el cambio:</b>${viol.map(v => `<li>${esc(v.message)}<span class="vcode">${v.code}</span></li>`).join('')}</ul>` : ''}
    <div class="notice neutral">${isDir ? 'Como director, publicás directo y los cambios rigen desde la vigencia elegida.' : 'Como administrativo, tu cambio queda como propuesta: el director la aprueba o la rechaza en Aprobaciones. Hasta entonces sigue rigiendo lo de hoy.'}</div>
    <div style="display:flex;justify-content:flex-end;gap:10px;flex-wrap:wrap"><button class="btn outline" data-act="back">${svg('back', 'style="width:15px;height:15px"')} Volver a editar</button><button class="btn gradient" data-act="submit" ${(!rows.length || !dateOk || C.submitting) ? 'disabled' : ''}>${C.submitting ? 'Enviando…' : isDir ? 'Publicar' : 'Enviar propuesta'}</button></div></div>`;
}
function resultView() {
  const r = C.result;
  const dir = r.status === 201;
  return `<div class="glass result"><span class="rico ${dir ? 'success' : 'warning'}">${svg(dir ? 'check' : 'clock')}</span>
    <h2>${dir ? 'Cambio publicado' : 'Propuesta enviada al director'}</h2>
    <p>${dir ? `Rige desde el ${fmtD(r.from)} para ${r.scope}. Quedó en el historial como v${r.version}.` : `Sigue rigiendo lo de hoy hasta que el director la apruebe. Si nadie la decide, vence el ${fmtD(r.expires)}.`}</p>
    <div class="hint tnum">${dir ? '' : `Pedido de autorización n.° ${r.requestId}`}</div>
    <div style="display:flex;gap:10px;flex-wrap:wrap;justify-content:center"><button class="btn outline" data-act="done">Volver a Avisos de cobranza</button>${dir ? '' : '<button class="btn outline" data-act="to-approvals">Ver en Aprobaciones</button>'}</div></div>`;
}

/* --- editor de aviso (en la propia lista, sin modal) --- */
let ND = null;
function openNotice(key, seed) {
  const d = draftOf(C.sel);
  const cur = key ? d.notices.find(n => n.noticeKey === key) : null;
  ND = { key, n: clone(cur || seed || { messageType: 'AFTER_DUE_REMINDER', milestone: 'DUE_DATE', offsetDays: 3, channels: ['IN_APP', 'EMAIL'], repetition: null }), err: '' };
  renderAll();
  document.getElementById('nd-type')?.focus();
}
function noticeEditor() {
  const n = ND.n;
  const dir = n.offsetDays === 0 ? 'same' : n.offsetDays < 0 ? 'before' : 'after';
  const emi = n.messageType === 'ISSUANCE_NOTICE';
  return `<div class="glass" style="padding:18px 20px;display:flex;flex-direction:column;gap:14px;border-color:var(--accent)" role="group" aria-labelledby="nd-t"><div class="row-between"><h3 id="nd-t" class="section-title">${ND.key ? 'Editar aviso' : 'Nuevo aviso'}</h3><span class="hint">Nada rige hasta publicar.</span></div>
    <div class="fields">
    <div class="field"><label for="nd-type">Mensaje</label><span class="select-wrap"><select class="select" id="nd-type" style="width:100%">${Object.entries(TYPES).map(([k, v]) => `<option value="${k}" ${k === n.messageType ? 'selected' : ''}>${v.label}</option>`).join('')}</select>${svg('chev')}</span><small>${TYPES[n.messageType].tip}</small></div>
    <div class="field"><label>Respecto de</label><div class="radio-row" role="radiogroup">${MS_ORDER.map(m => `<label><input type="radio" name="nd-ms" value="${m}" ${n.milestone === m ? 'checked' : ''}> ${MS[m].label}</label>`).join('')}</div></div>
    <div class="field"><label>Cuándo</label><div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center"><div class="radio-row" role="radiogroup">${[['before', 'Antes'], ['same', 'El mismo día'], ['after', 'Después']].map(([v, l]) => `<label><input type="radio" name="nd-dir" value="${v}" ${dir === v ? 'checked' : ''}> ${l}</label>`).join('')}</div>${dir === 'same' ? '' : `<input class="input sm" id="nd-days" inputmode="numeric" value="${Math.abs(n.offsetDays)}" aria-label="Cantidad de días"><span class="hint">días</span>`}</div>
      <small class="tnum">Sale el ${fmtD(noticeDate(n))} (cuota emitida el ${fmtDM(EX.ISSUANCE)}).</small></div>
    <div class="field"><label>Canales</label><div class="radio-row"><label><input type="checkbox" id="nd-app" ${n.channels.includes('IN_APP') ? 'checked' : ''}> App</label><label ${emi ? 'style="opacity:.5"' : ''}><input type="checkbox" id="nd-mail" ${n.channels.includes('EMAIL') ? 'checked' : ''} ${emi ? 'disabled' : ''}> Mail</label></div>${emi ? '<small>El aviso de emisión sale solo por la app.</small>' : ''}</div>
    <div class="field full"><label style="display:flex;align-items:center;gap:10px">${switchBtn('nd-rep', !!n.repetition, 'Repetir')} Repetir</label>${n.repetition ? `<div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap"><span class="hint">Cada</span><input class="input sm" id="nd-every" inputmode="numeric" value="${n.repetition.everyDays}" aria-label="Repetir cada cuántos días"><span class="hint">días hasta</span><span class="select-wrap"><select class="select" id="nd-until" aria-label="Repetir hasta"><option value="DUE_DATE" ${n.repetition.until === 'DUE_DATE' ? 'selected' : ''}>el vencimiento</option><option value="SUSPENSION" ${n.repetition.until === 'SUSPENSION' ? 'selected' : ''}>la suspensión</option></select>${svg('chev')}</span></div>` : ''}</div></div>
    ${ND.err ? `<div class="violations" role="alert" style="padding-left:14px">${ND.err}</div>` : ''}
    <div style="display:flex;justify-content:flex-end;gap:8px;flex-wrap:wrap"><button class="btn outline" data-nd="cancel">Cancelar</button><button class="btn outline" style="border-color:var(--accent);color:var(--accent)" data-nd="save">Aplicar al borrador</button></div></div>`;
}
function ndRead() {
  const n = ND.n;
  const g = (id) => document.getElementById(id);
  n.messageType = g('nd-type').value;
  n.milestone = document.querySelector('[name=nd-ms]:checked').value;
  const dir = document.querySelector('[name=nd-dir]:checked').value;
  const days = g('nd-days') ? Math.max(0, parseInt(g('nd-days').value || '0', 10) || 0) : 0;
  n.offsetDays = dir === 'same' ? 0 : dir === 'before' ? -days : days;
  n.channels = [g('nd-app').checked && 'IN_APP', g('nd-mail').checked && !g('nd-mail').disabled && 'EMAIL'].filter(Boolean);
  if (n.messageType === 'ISSUANCE_NOTICE') n.channels = n.channels.filter(c => c === 'IN_APP');
  const rep = g('nd-rep').getAttribute('aria-checked') === 'true';
  n.repetition = rep ? { everyDays: g('nd-every') ? Math.max(0, parseInt(g('nd-every').value, 10) || 0) : 7, until: g('nd-until') ? g('nd-until').value : 'SUSPENSION' } : null;
}
function ndSave() {
  ndRead();
  const n = ND.n, d = draftOf(C.sel);
  const errs = [];
  if (!n.channels.length) errs.push('Elegí al menos un canal.');
  if (n.milestone === 'ISSUANCE' && n.offsetDays < 0) errs.push('Un aviso de la emisión no puede salir antes de emitir.');
  if (n.milestone === 'SUSPENSION' && n.offsetDays > 0) errs.push('Un aviso de la suspensión no puede salir después de suspender.');
  if (Math.abs(n.offsetDays) > 60) errs.push('Los días van de 0 a 60.');
  if (n.repetition && n.repetition.everyDays < 1) errs.push('Repetir cada 1 día o más.');
  if (n.messageType === 'ISSUANCE_NOTICE' && d.notices.some(x => x.messageType === 'ISSUANCE_NOTICE' && !x._removed && x.noticeKey !== ND.key)) errs.push('Ya hay un aviso de emisión. Solo puede haber uno.');
  if (d.notices.some(x => !x._removed && x.noticeKey !== ND.key && x.milestone === n.milestone && x.offsetDays === n.offsetDays)) errs.push('Ya hay un aviso ese mismo día respecto del mismo hito.');
  if (errs.length) { ND.err = errs.join('<br>'); renderAll(); return; }
  if (ND.key) d.notices = d.notices.map(x => x.noticeKey === ND.key ? { ...n, noticeKey: ND.key } : x);
  else d.notices.push({ ...n, noticeKey: nid() });
  ND = null;
  renderAll();
}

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

function renderAll() {
  const p = pol(C.sel);
  const mb = [
    `<span>Rol</span>`, chip('role', 'administrativo', 'Administrativo', C.role === 'administrativo'), chip('role', 'director', 'Director', C.role === 'director'), '<span class="sep"></span>',
    `<span>Estado</span>`, chip('pend', 'none', 'Sin propuestas', C.scen.pending === 'none'), chip('pend', 'open', 'Propuesta pendiente en Carreras', C.scen.pending === 'open'), '<span class="sep"></span>',
    `<span>Impacto</span>`, chip('imp', 'ready', 'Listo', C.scen.impact === 'ready'), chip('imp', 'loading', 'Cargando', C.scen.impact === 'loading'), chip('imp', 'error', 'Error', C.scen.impact === 'error'), '<span class="sep"></span>',
    `<span>Servidor</span>`, chip('srv', 'ok', 'Acepta', C.scen.server === 'ok'), chip('srv', 'violations', 'Rechaza (400)', C.scen.server === 'violations')
  ].join('');
  const steps = `<div class="stepper" aria-label="Pasos"><span class="st ${C.phase === 'edit' ? 'active' : 'done'}" ${C.phase === 'confirm' ? 'data-act="back" role="button" tabindex="0"' : ''}><i>${C.phase === 'edit' ? '1' : svg('check')}</i>Cambios</span><span class="bar"></span><span class="st ${C.phase === 'confirm' ? 'active' : C.phase === 'result' ? 'done' : ''}"><i>${C.phase === 'result' ? svg('check') : '2'}</i>Confirmar</span></div>`;
  let content;
  if (C.phase === 'edit') content = `${chipsView()}${editorView()}`;
  else if (C.phase === 'confirm') content = `${steps}${confirmView()}`;
  else content = resultView();
  const head = crumb([{ label: 'Configuración', to: 'cfg' }, { label: 'Avisos de cobranza' }]);
  const demoLink = `<div class="hint" style="display:flex;gap:6px;align-items:center;justify-content:flex-end">${svg('flask', 'style="width:14px;height:14px"')} Herramientas de prueba (solo local y demo): <button class="link" data-crumb="mails">ver mails simulados</button></div>`;
  const pageTitle = 'Avisos de cobranza';
  const sub = C.phase === 'edit' ? 'Cuándo y cómo le avisamos al alumno que tiene algo para pagar.' : '';
  const y = scrollY;
  const keepFocus = document.activeElement && document.activeElement.id;
  document.getElementById('app').innerHTML = shell(C.role, 'configuracion', mb, pageTitle, sub, `${head}${C.phase === 'edit' && changeCount(C.sel) > 0 ? steps : ''}${content}${C.phase === 'edit' ? demoLink : ''}`);
  moveAllSliders();
  if (keepFocus) document.getElementById(keepFocus)?.focus();
  scrollTo(0, C.phase === 'edit' ? y : y);
}
function applyPending() { POLICIES[0].pending = C.scen.pending === 'open' ? { count: 2, from: addD(TODAY, 4), expires: addD(TODAY, 4), reason: 'Los que cobran a mes vencido piden el recordatorio con dos días de margen.' } : null; }
function applyDraftToBase(p, d, start) {
  if (p.id === 'GENERAL') { Object.assign(GENERAL.values, d.values); GENERAL.version++; GENERAL.from = start; GENERAL.history.unshift({ label: 'v' + GENERAL.version, status: 'SCHEDULED', from: start, summary: ['Ajustes generales'], reason: C.reason, by: 'Lic. Andrea Molina' }); return; }
  const summary = noticeDiff(p, d).map(r => `${r.change === 'ADDED' ? 'Aviso nuevo' : r.change === 'REMOVED' ? 'Aviso eliminado' : 'Aviso editado'}: ${TYPES[(r.after || r.before).messageType].label}`).concat(settingChanges(p.id).map(r => r.f.label));
  p.notices = d.notices.filter(n => !n._removed).map(({ _removed, _state, ...n }) => n); p.overrides = clone(d.overrides); p.version++; p.from = start; p.isNew = false;
  p.history.unshift({ label: 'v' + p.version, status: 'SCHEDULED', from: start, summary: summary.length ? summary : ['Excepción creada'], reason: C.reason, by: 'Lic. Andrea Molina' });
}
function submitChange() {
  const p = pol(C.sel), d = draftOf(p.id);
  C.reasonErr = !C.reason.trim();
  C.violations = validate(p.id);
  if (C.reasonErr || C.violations.length) return renderAll();
  C.submitting = true; renderAll();
  setTimeout(() => {
    C.submitting = false;
    const start = C.startMode === 'tomorrow' ? TOMORROW : new Date(C.startDate + 'T00:00:00');
    const count = compareRows(p).length;
    if (C.role === 'director') {
      C.result = { status: 201, from: start, scope: p.scope || 'todo el instituto', version: p.version + 1 };
      if (d.remove) { POLICIES.splice(POLICIES.indexOf(p), 1); C.sel = 'PROGRAMS'; } else applyDraftToBase(p, d, start);
    } else {
      C.result = { status: 202, requestId: 1287, expires: start, scope: p.scope };
      p.pending = { count, from: start, expires: start, reason: C.reason };
      if (p.isNew) { p.isNew = false; }
    }
    delete C.drafts[p.id]; C.phase = 'result'; renderAll(); scrollTo(0, 0);
  }, 700);
}
document.addEventListener('click', e => {
  const t = e.target, q = (s) => t.closest(s);
  let el;
  if ((el = q('[data-role]'))) { C.role = el.dataset.role; return renderAll(); }
  if ((el = q('[data-pend]'))) { C.scen.pending = el.dataset.pend; applyPending(); return renderAll(); }
  if ((el = q('[data-imp]'))) { C.scen.impact = el.dataset.imp; return renderAll(); }
  if ((el = q('[data-srv]'))) { C.scen.server = el.dataset.srv; C.violations = []; return renderAll(); }
  if (q('#theme')) { toggleTheme(); return renderAll(); }
  if (q('#burger')) { openDrawer(sidebarHtml(NAVS[C.role], 'configuracion', {})); return; }
  if ((el = q('[data-nav]'))) { if (el.dataset.nav !== 'configuracion') toast('Fuera del alcance de este mockup.'); return; }
  if ((el = q('[data-crumb]'))) { const v = el.dataset.crumb; if (v === 'mails') return toast('Es otro Artifact: «Avisos de cobranza · Operación».'); return toast('Vuelve a Configuración (fuera del alcance de este mockup).'); }
  if ((el = q('[data-dt]'))) { const k = el.dataset.dt, tid = el.dataset.t, tb = DT[tid]; if (k === 'sort') { const cc = el.dataset.c; tb.sort = tb.sort && tb.sort.id === cc ? (tb.sort.dir === 'desc' ? { id: cc, dir: 'asc' } : null) : { id: cc, dir: 'desc' }; return renderAll(); } if (k === 'filter') { if (DT_POP) return dtClosePop(); return dtOpenFilter(el, tid, el.dataset.c, renderAll); } if (k === 'reset') { tb.filters = {}; return renderAll(); } return; }
  if ((el = q('[data-pol]'))) { if (C.phase !== 'edit') return; if (ND) ND = null; C.sel = el.dataset.pol; C.tab = 'current'; return renderAll(); }
  if ((el = q('[data-ctab]'))) { C.tab = el.dataset.ctab; return renderAll(); }
  if ((el = q('[data-edit]'))) { if (q('[data-del],[data-dup],[data-restore],.tip')) return; return openNotice(el.dataset.edit); }
  if ((el = q('[data-dup]'))) { const n = draftOf(C.sel).notices.find(x => x.noticeKey === el.dataset.dup); return openNotice(null, { ...clone(n), offsetDays: n.offsetDays + (n.milestone === 'SUSPENSION' ? -1 : 1), repetition: null }); }
  if ((el = q('[data-del]'))) { const d = draftOf(C.sel); const n = d.notices.find(x => x.noticeKey === el.dataset.del); if (!pol(C.sel).notices.some(x => x.noticeKey === n.noticeKey)) d.notices = d.notices.filter(x => x !== n); else n._removed = true; return renderAll(); }
  if ((el = q('[data-restore]'))) { draftOf(C.sel).notices.find(x => x.noticeKey === el.dataset.restore)._removed = false; return renderAll(); }
  if ((el = q('[data-nd]'))) { if (el.dataset.nd === 'cancel') { ND = null; return renderAll(); } return ndSave(); }
  if (q('.switch')) {
    const sw = q('.switch');
    if (sw.id === 'nd-rep') { ndRead(); ND.n.repetition = ND.n.repetition ? null : { everyDays: 7, until: 'SUSPENSION' }; return renderAll(); }
    if (sw.id.startsWith('s-')) { const k = sw.id.slice(2); const d = draftOf(C.sel); const cur = sw.getAttribute('aria-checked') === 'true'; setSetting(d, k, !cur); return renderAll(); }
  }
  if ((el = q('[data-act]'))) {
    const a = el.dataset.act, p = pol(C.sel);
    if (a === 'add') return openNotice(null);
    if (a === 'toggle-settings') { C.openSettings = !C.openSettings; return renderAll(); }
    if (a === 'customize') { C.custom[C.sel] = true; return renderAll(); }
    if (a === 'inherit-all') { draftOf(C.sel).overrides = {}; C.custom[C.sel] = false; return renderAll(); }
    if (a === 'review') { ND = null; C.phase = 'confirm'; C.violations = []; C.reasonErr = false; renderAll(); return scrollTo(0, 0); }
    if (a === 'back') { C.phase = 'edit'; return renderAll(); }
    if (a === 'discard') { const sid = C.sel, back = C.drafts[sid], wasNew = p.isNew; if (wasNew) { POLICIES.splice(POLICIES.indexOf(p), 1); C.sel = 'PROGRAMS'; } delete C.drafts[sid]; ND = null; renderAll(); return toastUndo('Borrador descartado.', () => { if (wasNew) POLICIES.push(p); C.drafts[sid] = back; C.sel = sid; renderAll(); }); }
    if (a === 'submit') return submitChange();
    if (a === 'done') { C.phase = 'edit'; C.reason = ''; C.result = null; return renderAll(); }
    if (a === 'withdraw') { p.pending = null; toast('Propuesta retirada.'); return renderAll(); }
    if (a === 'to-approvals') return openApprovalsToast();
    if (a === 'retry-impact') { C.scen.impact = 'ready'; return renderAll(); }
    if (a === 'remove-exc') { const d = draftOf(C.sel); d.remove = true; ND = null; C.phase = 'confirm'; C.violations = []; renderAll(); return scrollTo(0, 0); }
    if (a === 'new-exc') return openExcDialog();
    return;
  }
});
function setSetting(d, k, v) {
  const f = SET_FIELDS.find(x => (x.keys || [x.key]).includes(k));
  if (C.sel === 'GENERAL') { d.values[k] = v; return; }
  if (GENERAL.values[k] === v) delete d.overrides[k]; else d.overrides[k] = v;
}
document.addEventListener('change', e => {
  const t = e.target, id = t.id || '';
  if (id.startsWith('nd-') && ND) { ndRead(); return renderAll(); }
  if (t.name === 'start') { C.startMode = t.value; return renderAll(); }
  if (id === 'start-date') { C.startDate = t.value; return renderAll(); }
  if (id === 'win-s' || id === 'win-e') { const d = draftOf(C.sel); const s = document.getElementById('win-s').value, en = document.getElementById('win-e').value; setSetting(d, 'emailWindowStart', s); setSetting(d, 'emailWindowEnd', en); return renderAll(); }
  if (id.startsWith('s-')) { const k = id.slice(2); const n = parseInt(t.value, 10); setSetting(draftOf(C.sel), k, isNaN(n) ? 0 : n); return renderAll(); }
});
document.addEventListener('input', e => { if (e.target.id === 'reason') { C.reason = e.target.value; C.reasonErr = false; } });
function openExcDialog() {
  const used = POLICIES.map(p => p.title);
  const opts = EXCEPTION_TARGETS.filter(x => !used.includes(x));
  const bg = document.createElement('div'); bg.className = 'dlg-bg';
  bg.innerHTML = `<div class="dlg" role="dialog" aria-modal="true" aria-labelledby="ex-t"><h3 id="ex-t">Excepción para una carrera o curso</h3><div class="hint" style="font-size:13px;color:var(--ink-soft)">Arranca con los avisos del grupo y los pisa solo para esta carrera o curso. Recién rige cuando se publica.</div>
    <div class="field"><label for="ex-sel">Carrera o curso</label><span class="select-wrap"><select class="select" id="ex-sel" style="width:100%" ${opts.length ? '' : 'disabled'}>${opts.length ? opts.map(o => `<option>${o}</option>`).join('') : '<option>Sin opciones</option>'}</select>${svg('chev')}</span></div>
    <div class="dfoot"><button class="btn outline" data-ex="cancel">Cancelar</button><button class="btn outline" style="border-color:var(--accent);color:var(--accent)" data-ex="ok" ${opts.length ? '' : 'disabled'}>Crear borrador</button></div></div>`;
  bg.addEventListener('click', e => {
    const b = e.target.closest('[data-ex]'); if (!b && e.target !== bg) return;
    if (!b || b.dataset.ex === 'cancel') return bg.remove();
    const target = document.getElementById('ex-sel').value;
    const isCourse = /Curso/.test(target), parent = pol(isCourse ? 'MONTHLY_COURSES' : 'PROGRAMS');
    const id = 'EXC_' + target.replace(/\W+/g, '_');
    POLICIES.push({ id, kind: 'EXCEPTION', parent: parent.id, targetId: 99, title: target, sub: 'Excepción de ' + parent.title, icon: 'branch', scope: target, version: 0, from: TOMORROW, notices: clone(parent.notices), overrides: {}, pending: null, isNew: true, history: [] });
    C.drafts[id] = { notices: clone(parent.notices), overrides: {}, remove: false, created: true };
    C.sel = id; C.tab = 'current'; bg.remove(); renderAll(); toast('Borrador de excepción creado. Falta publicarlo.');
  });
  document.body.appendChild(bg);
}
renderAll();

document.addEventListener('keydown', e => { if (e.key !== 'Enter') return; const el = e.target.closest && e.target.closest('tr[data-pol]'); if (el && e.target === el) el.click(); });
function toastUndo(msg, undo) {
  document.querySelectorAll('.toast').forEach(t => t.remove());
  const el = document.createElement('div'); el.className = 'toast'; el.setAttribute('role', 'status');
  el.innerHTML = svg('check') + `<span>${msg}</span><button class="link" style="margin-left:8px">Deshacer</button>`;
  el.querySelector('button').addEventListener('click', () => { el.remove(); undo(); });
  document.body.appendChild(el); setTimeout(() => el.remove(), 8000);
}

if (document.fonts && document.fonts.ready) document.fonts.ready.then(() => { moveAllSliders(); setTimeout(moveAllSliders, 300); });
</script>

```
