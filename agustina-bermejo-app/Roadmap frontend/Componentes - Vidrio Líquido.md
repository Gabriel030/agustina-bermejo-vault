---
proyecto: agustina-bermejo-app
tipo: catálogo de componentes
estado: vigente — extraído del código real
---

# Componentes — Vidrio Líquido

Catálogo de los componentes reutilizables que **ya existen implementados**
en `frontend/src/components/`, más los patrones que aparecen en mockups
aprobados pero **todavía no tienen componente real** (marcados como gap
explícito, no inventados acá). Linkeado desde [[Documento maestro - Stack y
sistema de diseño]], que sigue siendo la referencia de tokens/reglas —
este documento es el detalle de componente por componente.

> **Fuente de verdad: el código de `frontend/src/components/`, no los
> `.dc.html` de [[Diseño UI - Vidrio Líquido]].** Los mockups fijaron el
> lenguaje visual antes de implementar, pero varias pantallas ya
> implementadas evolucionaron el patrón al construirlo de verdad (ej. el
> menú mobile terminó siendo un drawer con radix-ui Dialog, no lo que
> mostraba el mockup estático) — donde un mockup y el código difieran, gana
> el código. Extraído leyendo `develop` el 2026-09-03.

## Mapeo de tokens → clases Tailwind

Los 16 tokens OKLCH de [[Documento maestro - Stack y sistema de diseño]]
viven en `frontend/src/theme/tokens.css` como variables CSS puras. `frontend/src/index.css`
los mapea a dos cosas a la vez, vía `@theme inline`: las variables que
esperan las primitivas de shadcn/ui (`--color-primary`, `--color-card`,
etc. — así `<Button variant="default">` ya sale con el acento correcto sin
tocarlo) y clases utilitarias propias expuestas directo
(`bg-surface`, `text-ink`, `text-ink-soft`, `text-ink-faint`, `bg-success-bg`/`text-success`,
`bg-warning-bg`/`text-warning`, `bg-danger-bg`/`text-danger`, `bg-neutral-bg`/`text-neutral-ink`,
`bg-accent`/`text-accent`, `border-border`). **Ningún componente nuevo
declara `oklch(...)` inline ni un color hex suelto** — siempre una de estas
clases o, si hace falta un caso no cubierto, un token nuevo agregado a
`tokens.css`+`index.css` primero, nunca un valor ad-hoc en el componente.

`--radius-sm/md/lg/xl` (0.75rem/1rem/1.375rem/1.75rem) son los redondeos
disponibles — `GlassCard` usa `rounded-xl` (1.75rem/28px, el más grande,
mismo `22px` del mockup original redondeado a la escala real).

## Componentes base

### Botón — `components/ui/button.jsx` (`Button`)

shadcn/ui + `cva`, variantes ya existentes — **no crear un botón nuevo con
estilos inline, usar `variant`/`size`**:

| `variant` | Uso |
|---|---|
| `default` | Acción primaria (`bg-primary` = `--accent`) — una sola por pantalla/sección, mismo criterio que "Nueva factura" en el mockup de Facturación. |
| `outline` | Acción secundaria con borde. |
| `secondary` | Acción secundaria sin borde, fondo neutral. |
| `ghost` | Acción terciaria, sin fondo hasta hover. |
| `destructive` | Acción peligrosa (rechazar, dar de baja, condonar) — nunca `default` para esto. |
| `link` | Texto con apariencia de link. |

`size`: `default`/`xs`/`sm`/`lg`/`icon`/`icon-xs`/`icon-sm`/`icon-lg` (los
`icon-*` son cuadrados, solo ícono, con `aria-label` obligatorio).

### Badge de estado — `components/ui/badge.jsx` (`Badge`) + patrón `EstadoXBadge`

`Badge` es la primitiva genérica (`variant`: `default`/`secondary`/`destructive`/`outline`/`ghost`/`link`).
Para un **estado de dominio** (no un badge decorativo cualquiera) el
patrón real es un componente propio chico que mapea el enum del backend a
`{label, bg, text}` usando los tokens semánticos — ver
`components/EstadoSolicitudBadge.jsx` como ejemplo a copiar tal cual:

```jsx
const ESTADOS = {
  PENDING: { label: 'Pendiente', bg: 'bg-warning-bg', text: 'text-warning' },
  APPROVED: { label: 'Aprobada', bg: 'bg-success-bg', text: 'text-success' },
  REJECTED: { label: 'Rechazada', bg: 'bg-danger-bg', text: 'text-danger' },
};
// fallback si el status no está mapeado: { label: status, bg: 'bg-surface', text: 'text-ink-faint' }
```

**Para Facturación** (Fase 6 del roadmap backend): cada estado nuevo
(`InvoiceStatus`: `PENDING`/`OVERDUE`/`PAID`/`WAIVED`/`CANCELLED`;
`PaymentReceiptStatus`: `PENDING_REVIEW`/`APPROVED`/`REJECTED`;
`EnrollmentBillingStanding`: `UP_TO_DATE`/`OVERDUE`/`SUSPENDED`/`WITHDRAWN_FOR_NONPAYMENT`)
se mapea a uno de los 4 pares semánticos existentes — **nunca se inventa
un color nuevo por estado**. Sugerido: `PAID`/`UP_TO_DATE`/`APPROVED` →
success; `PENDING`/`PENDING_REVIEW` → warning; `OVERDUE`/`SUSPENDED`/`REJECTED` → danger;
`CANCELLED`/`WAIVED`/`WITHDRAWN_FOR_NONPAYMENT` → neutral (`bg-neutral-bg`/`text-neutral-ink`,
mismo criterio que "Cerrada"/inactivo en el resto del sistema).

### Superficie de vidrio — `components/GlassCard.jsx` (`GlassCard`)

**Este es el `.card` real del sistema** — no la `Card` de shadcn (esa queda
como primitiva de bajo nivel sin usar directo en pantallas de este
proyecto). Blur + borde + sombra doble, sin parámetros de color propios:

```jsx
<GlassCard className="p-5 ...">...</GlassCard>
```

`className` agrega padding/layout/ancho — nunca sobreescribe `background`/
`backdrop-filter`/`box-shadow`, esos son fijos.

### Fondo — `components/MeshBackground.jsx`

Un solo `<MeshBackground />` por layout de rol (no por pantalla) — gradiente
de 3 tonos + 2 manchas radiales fijas (`accent`/`accent-2` desenfocados),
`fixed inset-0 -z-10`. No se reposicionan las manchas por pantalla en el
código real (a diferencia de los mockups estáticos, que sí variaban la
posición) — es un fondo de layout compartido, no de pantalla individual.

### Input — `components/ui/input.jsx` (`Input`) y `components/ui/password-input.jsx` (`PasswordInput`)

`Input` es la primitiva de texto estándar. `PasswordInput` la envuelve con
el ícono de ojo mostrar/ocultar — usar esta variante en cualquier campo de
contraseña nuevo (reset, cambio en Opciones), no reimplementar el toggle.

### Tabs — `components/ui/tabs.jsx`

Para conjuntos **chicos y estables** (2-5 opciones, ej. Carreras/Cursos en
el Catálogo) — regla ya fijada en el Documento maestro. Para listas que
escalan, usar `Buscador` (abajo), no Tabs.

### Diálogo — `components/ui/dialog.jsx` (`Dialog`)

> ⚠️ **El `Dialog` es demasiado translúcido, y afecta a toda la app.** Usa `bg-popover`
> (= `--surface`, con alpha) sobre un overlay `bg-black/10`: el contenido de atrás se ve a
> través del formulario, y en modo oscuro es directamente difícil de leer. Afecta a
> `AltaPersonalModal`, `DarDeBajaModal`, los diálogos de asistencia y cualquier otro.
> **Arreglo sin salirse de los tokens** — componer la superficie sobre el fondo base, así
> el modo oscuro sigue saliendo solo:
> ```css
> background-color: var(--bg1);
> background-image: linear-gradient(var(--surface), var(--surface));
> ```
> Y subir el overlay a `oklch(0% 0 0 / .38)` con `blur(4px)`. El footer también necesita
> `--neutral-bg` sólido, no al 50%.

**Solo para confirmaciones puntuales sí/no y consultas de un paso** (regla no
negociable del Documento maestro) — nunca para un flujo de alta/edición/detalle
completo, eso es una página propia con `PageContainer`.

> **Criterio, después de que la Épica 5 lo pusiera a prueba.** La spec de la
> [[Fase 5.5 - Frontend, alta y edición]] había puesto el alta de un aviso en un
> `Dialog`, apoyándose en que `AltaPersonalModal` mete diez campos en un modal.
> Eso es un precedente, no un principio, y el usuario lo zanjó: *«si es para
> confirmación, modal; para flujos largos quiero el wizard»*. En concreto:
> - **Modal**: confirmar/cancelar algo (borrar un aviso), o una consulta de ida y
>   vuelta que no modifica nada (ver los destinatarios de un aviso).
> - **Página propia**: cualquier alta o edición. Con `Stepper` si hay pasos
>   (`NuevoAlumno`, `CursoWizard`, `AvisoWizard`), plana si es edición
>   (`CursoEditarDatos`, `AvisoEditar`) — el que edita llega con un objetivo
>   puntual, no con una decisión por tomar.
>
> Dos razones que no son de gusto: a 375px con el teclado virtual abierto el modal
> es el peor contenedor para un formulario largo, y un modal no tiene URL propia,
> así que no se puede compartir ni recargar a mitad de carga.
>
> `AltaPersonalModal` queda como deuda: hoy es el único alta que sigue en modal. `MobileMenu` usa el
`DialogPrimitive` de radix-ui directo (no este wrapper) porque necesita
posicionarse pegado al borde en vez de centrado — es la única excepción
documentada al wrapper genérico.

## Componentes de layout

### `Sidebar` (`components/Sidebar.jsx`) + `MobileMenu` (`components/MobileMenu.jsx`)

Par obligatorio — nunca uno sin el otro. `Sidebar` (`hidden ... lg:flex`)
para desktop, `MobileMenu` (drawer izquierdo, `lg:hidden` implícito en su
botón trigger) para `base`/`md`. Ambos reciben los mismos `items` (array
`{to, label}`) desde el layout del rol — la lista de navegación es una sola
fuente, nunca duplicada entre los dos componentes. `titulo` + nombre del
usuario logueado arriba, "Cerrar sesión" siempre al fondo.

**Para una pantalla nueva de un rol existente** (ej. cualquier pantalla de
Fase 6.11 para Administrativo/Director): agregar el item a la lista de
`items` que ya arma el layout de ese rol — nunca crear un sidebar nuevo
por pantalla.

### `PageContainer` (`components/PageContainer.jsx`)

Ancho máximo único (`max-w-[960px]`) para **todo** el contenido dentro de
`<main>` — corrige el problema real detectado ("cada pantalla tenía su
propio max-width, se sentía como si la app se achicara" al navegar). Toda
pantalla de contenido (no los placeholders) envuelve su contenido en
`<PageContainer>`, sin excepciones sin justificar.

## Componentes de listado

### `Buscador` (`components/catalogo/Buscador.jsx`)

Genérico pese al nombre de carpeta (`catalogo/`) — ya está marcado en su
propio comentario como reusable por Épica 8 (ahora Fase 6). El estado del
valor de búsqueda vive en la URL (`?search=`) de quien lo usa, no en el
componente. Para la grilla de Fase 6.11 (búsqueda de alumno/invoices), este
es el componente a reusar, no un input nuevo.

### `Paginador` (`components/catalogo/Paginador.jsx`)

Genérico, mismo criterio — `totalPages` ya calculado por quien lo llama
(`Math.ceil(total/porPágina)`), no acoplado a un tamaño de página fijo.
Se oculta solo si `totalPages <= 1`.

### `Stepper` (`components/catalogo/Stepper.jsx`)

Barra de progreso de wizard multi-paso, clickeable hacia pasos ya
visitados (adelante y atrás), nunca hacia uno no visitado. Si Fase 6
termina necesitando un wizard (ej. alta de `Promotion` con varios
beneficios, o el flujo de cobro manual por posnet), este es el componente
a reusar.

## Patrones nuevos — Avisos del docente (Épica 5 Fase 1)

> ⚠️ **Este archivo está desactualizado respecto del código.** Dice que `StatCard` no
> existe (existe), que `PageContainer` es `max-w-[960px]` (es `max-w-[1200px]`) y que
> `Dialog` nunca se usa para alta/edición (`AltaPersonalModal` es un Dialog con 10 campos).
> El inventario vigente es `docs/context/components.md` en `develop`. Lo de abajo sí está
> verificado contra el código de `develop` a 2026-09-26.

Patrones que nacen en [[Docente · Avisos]] y todavía no existen en `frontend/src/`.
Ninguno necesita una primitiva nueva de shadcn: todos se componen con lo que ya hay.
**Los colores van siempre por token**, así que la versión clara y la oscura salen solas;
abajo se listan los dos valores solo para poder revisarlos sin levantar la app.

### Tabla de filas expandibles — `TablaAvisos`

`Table` dentro de `GlassCard`, envuelta en `<div className="overflow-x-auto">` con
`min-w-[720px]` en la tabla (convención de tablas densas de `frontend.md`).
Cada aviso son **dos `<tr>`**: la fila de datos y una fila de detalle con `hidden`.

Columnas, en orden: **Aviso · Categoría · Audiencia · Estado · Creado · Envío · Vence**.

- **La fila entera despliega, pero no es `role="button"`.** Eso importa: la celda de
  Audiencia contiene un botón propio, y un botón dentro de un `role="button"` es anidamiento
  inválido. El patrón es: `<tr>` con `onClick` (el catálogo lo habilita para `TableRow`), un
  **botón de disclosure real** en la primera celda que envuelve el caret y el título —ese es
  el control accesible, con su `aria-expanded`—, y en el handler de la fila la regla
  *"un click nacido en un control propio pertenece a ese control"*:
  ```js
  if (e.target.closest('button') && !e.target.closest('.disclose')) return;
  ```
- El pill de Audiencia es un `<button>` que abre la tabla de investigación.
- Caret que rota 90° al expandir.
- Header: `text-[10.5px] font-bold uppercase tracking-[.04em] text-ink-faint`, sticky.
- Fechas con `font-variant-numeric: tabular-nums` y la hora en un `<small>` debajo del día.
- La fila de detalle lleva `colspan` completo y padding a la izquierda alineado con el título.

| Token | Claro | Oscuro |
|---|---|---|
| Fondo de fila al hover y abierta | `--accent-soft` `oklch(87% 0.05 225)` | `oklch(30% 0.06 225)` |
| Borde entre filas | `--border` al 55% `oklch(80% 0.02 240 / 0.65)` | `oklch(38% 0.02 260 / 0.55)` |
| Texto de fecha | `--ink-soft` `oklch(40% 0.03 260)` | `oklch(80% 0.015 260)` |
| Hora (segunda línea) y celdas vacías | `--ink-faint` `oklch(55% 0.025 260)` | `oklch(60% 0.02 260)` |

### Regla de capas — cuántos fondos se pueden apilar

**Un relleno por capa.** Un bloque con `background` propio no va dentro de otro bloque que
ya tiene `background` propio: los dos rellenos compiten y el de adentro se lee como una
mancha, no como una jerarquía. Es el error que apareció al expandir una fila de la tabla de
avisos, donde un `banner` relleno caía sobre una fila ya tintada.

| Contexto | Qué usar |
|---|---|
| Superficie plana (formulario, `Dialog`, encabezado de pantalla) | `banner` con relleno (`--neutral-bg` / `--warning-bg`) |
| **Dentro de una fila expandida, una card tintada o cualquier superficie que ya tiene fondo** | **`nota-fila`: sin relleno, regla lateral de 3px + texto** |

```
┃ Todavía no se envió. El grupo de destinatarios se calcula
┃ en el momento del envío, así que puede no coincidir con el de hoy.
```

| Token | Claro | Oscuro |
|---|---|---|
| Regla lateral e ícono | `--accent-2` `oklch(48% 0.15 292)` | `oklch(76% 0.12 292)` |
| Texto | `--ink-soft` `oklch(40% 0.03 260)` | `oklch(80% 0.015 260)` |
| Énfasis (`<b>`) | `--ink` | `oklch(95% 0.01 260)` |

### Estado abierto vs. hover en una fila expandible

No pueden usar el mismo color: si la fila abierta se pinta con el mismo `--accent-soft` del
hover, pasar el mouse por encima no comunica nada y el color de acento termina compitiendo
con el contenido de adentro.

- **Hover** → `--accent-soft`.
- **Abierta** → tinte neutro (`--neutral-bg` al 42%) **compartido con su fila de detalle**,
  más un riel de `--accent` de 3px (`box-shadow: inset 3px 0 0`) en la primera celda de las
  dos filas. Así el bloque expandido se lee como una unidad y no como dos filas sueltas.
- **Abierta + hover** → el mismo tinte neutro, un poco más denso (55%).

### Selector de audiencia — `SelectorDeAudiencia`

Tres piezas apiladas dentro del `Dialog` de alta, **arriba del título** (modelo del correo:
Para → Asunto → Cuerpo):

1. `Select` con `<optgroup>` por dimensión (Estado de cursada / Parciales / Trabajos
   prácticos / El final / Asistencia). Las opciones sin parámetros muestran su conteo
   entre paréntesis; las que piden parámetros terminan en `…`.
2. **Fila de parámetros**, que cambia según el segmento:
   - instancias → `Select` de cuantificador (`alguno` / `todos`) + chips multi-select
     (`Button variant={activo ? 'gradient' : 'outline'} size="sm"`, `role="group"` +
     `aria-pressed`). La cantidad de chips sale del `EvaluationScheme` de la comisión.
   - umbral → `Input type="number"` embebido en una frase.
3. **Caja de conteo**, con la frase armada en castellano, el conteo `N de M alumnos`,
   los tres primeros nombres y el link "investigar quiénes son".

Estados del conteo: `0` deshabilita Publicar; `1` nombra al alumno y sugiere hablarlo
directo; mientras recalcula, el número anterior baja a `opacity: .5` (nunca un spinner).

| Token | Claro | Oscuro |
|---|---|---|
| Fondo de la caja de conteo | `--neutral-bg` al 55% `oklch(87% 0.014 260)` | `oklch(30% 0.012 260)` |
| Conteo | `--ink` `oklch(22% 0.035 260)` | `oklch(95% 0.01 260)` |
| Conteo en cero | `--danger` `oklch(56% 0.17 25)` | `oklch(70% 0.17 25)` |
| Nombres y frase | `--ink-faint` / `--ink-soft` | idem oscuro |
| Chip de instancia activo | gradiente `--accent` → `--accent-2` + `#fff` | idem (ver deuda de contraste) |

### Tabla de investigación del segmento — `RosterDelSegmento`

`Dialog` con una `Table` scrolleable (`max-height: 320px`) que muestra **los datos que
metieron a cada alumno en el segmento**, no solo los nombres: notas por parcial, por TP,
por llamado a final, o inasistencias y % de asistencia.

Primera columna: **Legajo**, en negrita y alineado a la izquierda. El nombre sirve para
reconocer a la persona; el legajo es lo que se copia y lo que se cruza con otros sistemas.

> ⚠️ Hoy hay **dos fuentes para el legajo** y hay que unificarlas: `perfil.legajo`
> (`MiPerfil.jsx`, se renderiza `#1234`) y `standing.studentId` (`AlumnoInicio.jsx:65`,
> se renderiza «Legajo N° …»). `Student` no tiene columna de matrícula. Para persistir
> destinatarios hay que usar el id interno, no el legajo: el legajo es una convención
> administrativa que puede cambiar.

- Nota por debajo del mínimo → `--danger`, en negrita.
- Instancia sin corregir → `—` en `--warning` con `title="Sin corregir"`.
- TP no entregado → texto "no entregó" en `--warning`.
- Si hay instancias sin corregir, un banner arriba avisa que esos alumnos **quedan fuera
  del filtro** aunque después desaprueben. Es el punto ciego del segmento.

### Bloque de fechas del aviso

Fila de etiquetas en mayúsculas + valor, con el chip de zona al final.
`CREADO 23/09/2026 14:32 · ENVIADO 23/09/2026 14:32 · EDITADO 26/09/2026 11:04 · UTC−3`

| Token | Claro | Oscuro |
|---|---|---|
| Etiqueta (mayúsculas, 10.5px) | `--ink-soft` | `oklch(80% 0.015 260)` |
| Valor | `--ink-faint` | `oklch(60% 0.02 260)` |
| Chip de zona | `--neutral-bg` / `--neutral-ink` | `oklch(30% 0.012 260)` / `oklch(78% 0.01 260)` |

El chip de zona va **por aviso**, no una vez por pantalla: si algún día se muestra la zona
del usuario, el dato tiene que viajar pegado a la hora.

### Marca de urgente

`StatusPill tone="danger"` con el texto `Urgente`, al lado del título en la tabla y en el
ítem de Novedades del alumno. **Es una prioridad, no una categoría** — por eso convive con
la categoría en vez de reemplazarla, y por eso usa color semántico mientras la categoría
va como texto plano en su columna.

### Selector de momento de envío

Dos chips (`Ahora` / `Programar…`) que revelan `Input type="date"` + `Input type="time"` +
chip `UTC−3`. El label del botón de confirmación cambia solo: `Publicar aviso` →
`Programar envío`. Debajo, la frase resuelta: *"Se envía el martes 30 de septiembre a las
08:00 (UTC−3). El grupo de destinatarios se calcula recién en ese momento."*


## Componentes de formulario nuevos — introducidos en Fase 10.2

### `RadioChips` (`components/RadioChips.jsx`)

Selector de opción única con chips visuales. **No confundir con el `RadioGroup` de shadcn** (que usa `input[type=radio]` nativos) — este usa divs clickeables para formularios donde 2–4 opciones cortas van en línea.

```jsx
<RadioChips
  options={[
    { value: 'NUMERIC', label: 'Numérica (1–10)' },
    { value: 'PASS_FAIL', label: 'Aprobado / Desaprobado' },
  ]}
  value={field.value}
  onChange={field.onChange}
/>
```

Estilo del chip base: `text-sm font-medium text-ink-soft px-3 py-1.5 rounded-lg border border-border cursor-pointer transition`. Seleccionado: `border-accent bg-accent-soft text-accent font-semibold`. Hover (no seleccionado): `border-accent text-ink`.

Cuándo usar `RadioChips` vs `Select`: ≤ 4 opciones estables que caben en una fila → `RadioChips`. Más de 4 o opciones dinámicas → `Select`.

### `CheckboxChips` (`components/CheckboxChips.jsx`)

Selector múltiple con chips — mismo estilo visual que `RadioChips` pero cada chip se activa/desactiva de forma independiente. Componente controlado.

```jsx
<CheckboxChips
  options={[
    { value: 'THEORY', label: 'Teóricas' },
    { value: 'PRACTICAL', label: 'Prácticas' },
    { value: 'LAB', label: 'Laboratorio' },
    { value: 'WORKSHOP', label: 'Taller' },
    { value: 'VIRTUAL', label: 'Virtual' },
  ]}
  value={field.value}   // string[]
  onChange={field.onChange}
/>
```

### Patrón: `ToggleWithBlock`

Toggle que revela un bloque colapsable. No requiere componente propio — basta con `useState` + transición CSS:

```jsx
const [open, setOpen] = useState(false)
<div className="flex items-start gap-3 px-4 py-3 border-t border-border">
  <Switch checked={open} onCheckedChange={setOpen} />
  <div>
    <p className="text-sm font-semibold">Habilitar X</p>
    <p className="text-xs text-ink-faint">Descripción...</p>
  </div>
</div>
<div className={cn("overflow-hidden transition-all duration-200 ease-spring",
  open ? "max-h-96" : "max-h-0")}>
  {/* contenido condicional */}
</div>
```

`Switch` de shadcn no está instalado — instalarlo con `npx shadcn add switch`.

### Patrón: `FormSectionCard`

GlassCard con múltiples secciones separadas por borde. No requiere componente propio:

```jsx
<GlassCard className="divide-y divide-border p-0">
  <div className="px-6 py-5 flex flex-col gap-4">
    <div>
      <p className="font-heading text-sm font-bold">Identificación</p>
      <p className="text-xs text-ink-faint">Descripción de la sección</p>
    </div>
    {/* campos */}
  </div>
  {/* más secciones con la misma estructura */}
  <div className="px-6 py-4 flex justify-end gap-2">
    <Button variant="ghost">Cancelar</Button>
    <Button variant="gradient">Guardar</Button>
  </div>
</GlassCard>
```

## Gaps — patrones sin componente real todavía

Estos aparecen en mockups **aprobados** (`Administrativo · Facturación` en
particular) pero **no tienen implementación real en `frontend/src/`** —
`git grep` sobre `develop` no encuentra ningún componente de tabla/grilla
densa ni de fila de stats. No asumir que existen; hay que diseñarlos la
primera vez que una pantalla real los necesite (candidato fuerte: las
pantallas de reporting de [[Fase 6.11 - Productos, cobro manual y
observabilidad]]) y agregarlos a este catálogo recién ahí, con su
implementación real, no antes.

- **Tabla/grilla densa** (filas de datos con columnas fijas, ej. la grilla
  de facturas del mockup) — hoy cada pantalla con grid usa `grid-cols-*`
  ad-hoc para grillas de **cards** (Catálogo), no para **filas de tabla**
  con header. Falta un componente `DataTable`/`DataGrid` genérico
  (columnas configurables, fila clickeable, patrón mobile "card por fila"
  ya descripto en el Documento maestro pero sin implementar).
- **Fila de stat-cards** (ej. "Facturas pendientes: 37") — patrón visual
  repetible (label mayúsculas + cifra grande `font-heading`), pero sin
  componente `StatCard` propio todavía.
- **Ficha de detalle de solo lectura densa** — `PageContainer` fija el
  ancho, pero no hay un patrón de "sección de datos + label" reutilizable
  todavía (cada página arma su propio layout de detalle).

## Responsive — confirmado en código

- Sidebar/MobileMenu: breakpoint `lg` (1024px) es el corte real, no un
  valor aproximado — `Sidebar` es `hidden ... lg:flex`, el trigger de
  `MobileMenu` es `lg:hidden`.
- `PageContainer` no cambia de ancho máximo por breakpoint — el
  `max-w-[960px]` es fijo, el padding lateral/wrap del contenido interno es
  responsabilidad de cada pantalla.
- Ningún patrón de tabla responsive ("card por fila" en mobile) está
  implementado todavía — ver gap arriba.
