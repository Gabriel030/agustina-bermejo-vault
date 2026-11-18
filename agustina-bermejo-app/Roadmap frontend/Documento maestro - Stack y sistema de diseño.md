---
proyecto: agustina-bermejo-app
tipo: documento maestro
estado: vigente
---

# Documento maestro — Stack y sistema de diseño

Referencia única de arranque para cualquier agente o desarrollador que tome una fase del [[Indice]]: qué stack se eligió y por qué, qué dirección visual se usa, y el sistema de diseño completo (paleta, tipografía, layout, movimiento, reglas de interacción). Todo lo de acá ya está decidido — no son opciones a evaluar de nuevo en cada fase, son la base sobre la que cada spec de [[Indice]] construye. El detalle pantalla por pantalla vive en [[Diseño UI - Vidrio Líquido]]; este documento es el resumen ejecutivo + la referencia técnica de tokens que cualquier fase necesita tener a mano.

## Stack elegido

| Capa | Elección | Por qué |
|---|---|---|
| Framework | React 19 + Vite | Ya es la base del `frontend/` existente del repo — no se reescribe el proyecto, se construye sobre el scaffold ya presente. |
| Estilos | Tailwind CSS | Traduce los tokens de diseño (ver abajo) a clases utilitarias, evita repetir CSS por pantalla como hacen los mockups `.dc.html` (cada uno es un artboard aislado, no una app real). |
| Componentes | shadcn/ui | Genera componentes propios editables en el repo, no una dependencia de UI cerrada — necesario para poder aplicarles el estilo Vidrio Líquido (blur, bordes translúcidos) directamente, cosa que una librería de componentes prearmada no deja hacer bien. |
| Animación | Motion (Framer Motion) | Las transiciones spring del sistema de diseño (`cubic-bezier(0.22,1,0.36,1)`) hoy están escritas a mano en CSS en cada mockup — Motion las centraliza. |
| Ruteo | React Router | Rutas por rol con layouts separados — ver [[Spec - Fundación técnica y login local]]. |
| Cliente HTTP | `fetch` nativo envuelto en un wrapper propio (`apiFetch`) | Sin Axios/React Query en el arranque — se evalúa sumar React Query recién si el volumen de fetching lo justifica, no antes de tener pantallas reales. |
| Empaquetado móvil | Capacitor (iOS + Android) | Envuelve el mismo código web sin duplicar lógica de negocio en Swift/Kotlin — se instala recién cuando haya pantallas reales que envolver, no en el arranque del proyecto. |

Ninguna de estas piezas está instalada todavía en `frontend/` — verificado, el `package.json` actual solo tiene `react`/`react-dom`. El detalle de instalación y estructura de carpetas está en [[Spec - Fundación técnica y login local]].

## Dirección visual elegida: Vidrio Líquido

Se evaluaron 3 direcciones — [[Dirección A · Vidrio Líquido]] (elegida), [[Dirección B · Claridad Operativa]] y [[Dirección C · Aula Cálida]] — antes de mockear el resto de las pantallas. Se validó la elección contra el caso más denso del sistema (grilla financiera de [[Administrativo · Facturación]]) y contra el flujo más largo (Alumno de punta a punta) antes de darla por buena, no solo contra una pantalla de ejemplo.

**Qué es**: glassmorphism evolucionado (tendencia 2026) — tarjetas traslúcidas con blur sobre un fondo con gradiente mesh, transiciones con easing tipo resorte. Se diferencia del glassmorphism genérico de hace unos años en tres cosas: paleta en OKLCH (no RGB/HSL, mejor consistencia perceptual entre tonos), semántica de color estrictamente separada del acento visual, y la regla no negociable de "sin modales" (ver abajo).

## Paleta — tokens OKLCH

Estas son las variables CSS que hoy están repetidas dentro de `.liquid-root` en cada uno de los 26 mockups `.dc.html`. La Fase 1 del roadmap ([[Spec - Fundación técnica y login local]]) las centraliza una sola vez en `src/theme/tokens.css` y las expone en `tailwind.config.js` — a partir de ahí, **ningún componente vuelve a declarar `oklch(...)` inline**.

```css
/* Fondo */
--bg1: oklch(96% 0.015 240);
--bg2: oklch(92% 0.03 255);
--bg3: oklch(94% 0.03 200);

/* Superficie y bordes */
--surface: oklch(99% 0.004 240 / 0.62);
--border: oklch(92% 0.015 240 / 0.7);

/* Texto */
--ink: oklch(26% 0.035 260);        /* texto principal */
--ink-soft: oklch(46% 0.025 260);   /* texto secundario */
--ink-faint: oklch(62% 0.02 260);   /* texto terciario / placeholders */

/* Acento (marca, nunca semántico) */
--accent: oklch(62% 0.135 225);
--accent-2: oklch(64% 0.13 292);
--accent-soft: oklch(93% 0.045 225);

/* Semántico — éxito */
--success: oklch(64% 0.12 155);
--success-bg: oklch(94% 0.05 155);

/* Semántico — advertencia */
--warning: oklch(72% 0.14 78);
--warning-bg: oklch(95% 0.06 78);

/* Semántico — peligro */
--danger: oklch(62% 0.16 25);
--danger-bg: oklch(94% 0.06 25);

/* Neutral (estados inactivos/cerrados, ej. WITHDRAWN, Cerrado) */
--neutral-bg: oklch(93% 0.008 260);
--neutral-ink: oklch(45% 0.008 260);
```

**Regla dura**: el acento (`--accent`/`--accent-2`) es exclusivamente de marca/navegación/foco — nunca comunica estado. Estado (éxito, advertencia, peligro, neutral) usa siempre los 4 pares semánticos de arriba, nunca el acento ni un color inventado ad-hoc. Esto ya se verificó y corrigió una vez durante el proceso de mockup (ver [[Diseño UI - Vidrio Líquido]], nota sobre `--neutral-bg`/`--neutral-ink` faltantes en algunas pantallas de rol).

## Tipografía

- **[Sora](https://fonts.google.com/specimen/Sora)** (pesos 500/600/700) — display: títulos de pantalla, ítem de navegación activo, cifras destacadas. Google Fonts.
- **[Manrope](https://fonts.google.com/specimen/Manrope)** (pesos 400–700) — texto general: cuerpo, labels, datos de tabla.

Nunca se usa una tercera familia. La jerarquía se construye con peso y tamaño dentro de estas dos, no agregando fuentes nuevas por pantalla.

## Superficie base — `.card`

El componente más repetido de todo el sistema (se centraliza como `GlassCard` en la fundación técnica):

```css
.card {
  background: var(--surface);
  backdrop-filter: blur(22px) saturate(160%);
  -webkit-backdrop-filter: blur(22px) saturate(160%);
  border: 1px solid var(--border);
  border-radius: 22px;
  box-shadow:
    0 1px 2px oklch(30% 0.03 260 / 0.04),   /* contacto sutil */
    0 12px 32px -12px oklch(30% 0.05 260 / 0.18); /* elevación difusa */
}
```

Nota de opacidad: la mayoría de las pantallas usa `--surface` a `0.62` de opacidad (superficies "de lista"), pero las pantallas de detalle/formulario (ej. [[Alumno · Detalle de materia]]) suben `--surface` a `0.86` — más opaco, para mejorar la legibilidad de texto denso sobre el fondo con gradiente. Es una excepción deliberada, documentada ahí, no un error de consistencia.

## Fondo — `MeshBackground`

Gradiente mesh de 3 tonos más dos manchas radiales grandes desenfocadas:

```css
background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3));
/* + 2 elementos posicionados en absoluto, radial-gradient con filter: blur(10px),
   reposicionados según el contenido de cada pantalla — nunca exactamente igual
   en dos pantallas distintas, para que el fondo no se sienta como una textura
   repetida sino como parte de la composición de cada una. */
```

## Movimiento

- Curva de easing estándar: `cubic-bezier(0.22,1,0.36,1)` (spring-like) — se usa en prácticamente toda transición del sistema, 250–350ms de duración.
- Botón primario en hover: `translateY(-2px) scale(1.02)`.
- Ítem de navegación en hover: `translateX(3px)`.
- Fila de lista clickeable: revela un chevron (`→`) en hover, con `translateX` sutil — señal visual de "esto te lleva a algo".
- Con Motion (Framer Motion) en la implementación real, estos valores se trasladan directo a `transition={{ ease: [0.22, 1, 0.36, 1], duration: 0.3 }}` — no hace falta reinventar la curva, solo portarla.

## Reglas de interacción — no negociables

1. **Sin modales para flujos de pantalla completa.** Toda pantalla de detalle, edición o alta es una página propia con su link "Volver a X" — nunca un diálogo superpuesto. Esta regla se corrigió activamente dos veces durante el proceso de mockup (se había vuelto a usar un modal por hábito en [[Alumno · Detalle de materia]] y en [[Preceptor · Nueva comisión (conflicto)]], ambas corregidas). La única excepción legítima es una **confirmación puntual de una acción** (ej. "¿Cerrar sesión?", "¿Dar de baja esta materia?") — eso sí puede usar el `Dialog` de shadcn, porque no es un flujo, es una pregunta de sí/no antes de una acción irreversible.
2. **Visualización y edición son pantallas separadas.** Una pantalla de detalle (ej. [[Preceptor · Detalle de carrera (materias)]]) es de **solo lectura** — nunca se edita inline en una tabla o lista. Editar dispara la navegación a un flow dedicado (a menudo el mismo wizard de alta, precargado). Esta distinción se estableció explícitamente durante el diseño de la Épica 4 del roadmap y aplica como precedente a cualquier pantalla de detalle futura.
3. **Semántica de color separada del acento** (ya mencionado arriba, se repite acá porque es una regla de interacción tanto como de paleta): un usuario nunca debe confundir "esto está seleccionado/es la marca" con "esto necesita tu atención".
4. **Filtros que escalan**: cuando una lista puede crecer más allá de un puñado de opciones (ej. aulas — ver [[Preceptor · Calendario (vista secundaria)]]), el filtro es una lista buscable, no una fila de tabs/chips — los tabs/chips se reservan para conjuntos chicos y estables (2–5 opciones, ej. Carreras/Cursos).

## Responsive — obligatorio, no opcional

Decisión (2026-08-27, pedida explícitamente por el usuario): el proyecto va
a terminar empaquetado en nativo vía Capacitor (ya elegido arriba) — **toda
pantalla nueva se implementa responsive desde el día 1**, no como un pase de
"adaptar a mobile" después. Esto se resuelve en el **código real
(React+Tailwind)**, no rehaciendo los 29 mockups `.dc.html` en múltiples
tamaños — los mockups documentan el lenguaje visual en un breakpoint de
referencia (desktop, 1440px), no cada variante de tamaño. La única excepción
es un mockup mobile de referencia por patrón de layout (ver abajo), para
fijar cómo se comporta la estructura, no para duplicar las 29 pantallas.

### Breakpoints (Tailwind default, sin extender)

`base` (<640px, el target real de la app nativa) · `md` (≥768px, tablet) ·
`lg` (≥1024px, desktop — el tamaño en el que están dibujados los 29 mockups
actuales). Mobile-first: las clases sin prefijo son la base para pantalla
chica, `md:`/`lg:` agregan el layout de pantallas más grandes — nunca al
revés.

### Cómo se adapta cada patrón estructural

- **Layouts por rol (sidebar + contenido)**: en `lg:` el sidebar fijo a la
  izquierda (`Sidebar.jsx`, ya implementado) se mantiene tal cual. En `base`/
  `md`, el sidebar **colapsa a un menú hamburguesa** (`MobileMenu.jsx`, ícono
  ☰ que abre un drawer lateral con los mismos ítems, cierra al elegir uno o
  al tocar el overlay). Decisión revisada durante Épica 7 Fase 3 (UX del
  wizard de inscripción, deuda técnica entrada 10): la convención original
  documentada acá pedía una bottom tab bar en su lugar — se descartó a
  pedido explícito del usuario en favor del hamburguesa.
- **Pantallas centradas sin sidebar** (Login, Registrarse): la `GlassCard`
  pasa de un ancho fijo (`436px`/`480px`) a `w-full` con padding lateral en
  `base`, y recupera el ancho fijo recién en `md:`+ — sin cambios
  estructurales, solo de dimensiones.
- **Grillas de cards** (ej. Catálogo): `grid-cols-1` en `base`,
  `grid-cols-2` en `md:`, `grid-cols-3` en `lg:` — nunca scroll horizontal
  de cards en mobile.
- **Tablas densas** (ej. Facturación, bandejas de Oferta Académica): en
  `base` se recomienda un patrón de "card por fila" en vez de una tabla con
  scroll horizontal — a resolver puntualmente en la fase de cada pantalla
  que tenga una tabla así, no una regla genérica forzada.

### Mockup mobile de referencia

[[Login (mobile)]] — mismo `.dc.html` que [[Login]] pero en un frame de
390×844 (iPhone estándar), fija el patrón de "card centrada full-width en
mobile" para que cualquier pantalla similar (Registrarse) lo replique sin
tener que rediseñarla aparte.

## Estándares de datos y pantallas de cambio (decididos 2026-10-10)

- **Montos:** siempre con la tipografía del cuerpo (Manrope) y `tabular-nums`, alineados a la derecha en tablas; el monto protagonista (precio final, total) en `font-heading` bold. **Nunca `font-mono`** para montos ni porcentajes: Gabriel lo rechazó por verse "como código". Deuda: migrar `InvoiceAmountCell` y Facturación (ver Deuda técnica #43).
- **Descuentos:** se muestran con su equivalente en pesos, no solo el porcentaje ("−20 % ($24.000)").
- **Tablas densas del backoffice:** **TanStack Table v8** (`@tanstack/react-table` 8.21.3) dentro de `ui/table` (`Table/TableHead/TableRow/TableCell`) con `table-fixed` + `<colgroup>` (la tabla no salta al filtrar), `SortableColumnHeader` para ordenar, un único `ColumnFilter` (menú con checkboxes) para filtrar por columna y `StablePageHeight`. Deuda: migrar las tablas existentes de a poco (Deuda técnica #43).
- **Pantallas de cambio** (precio, mora, descuentos, becas, configuración): siempre en **dos pasos** con el `Stepper` — 1 · Cambios (formulario) y 2 · Confirmar (tabla comparativa Hoy | Nuevo/Propuesto | Diferencia, efectos con ejemplo en pesos, motivo, botón de envío). Un único componente de comparación; el mismo se usa en Aprobaciones del director.
- **Mockups:** se arman con los componentes reales de la app (entrada `mockups.html` de Vite) y se publican como Artifact compilado, no como HTML a mano. Piloto: Precios y Mora (https://claude.ai/artifact/UL64oUfCYWqMB8X2jZxazE).
- Librerías sumadas en el piloto: `@tanstack/react-table` 8.21.3, `react-number-format` 5.4.5 (montos con formato mientras se tipea) y los componentes shadcn `calendar` (react-day-picker, locale es), `chart` (Recharts, solo donde muestre tendencias), `dropdown-menu`, `toggle-group`, `radio-group`, `checkbox`, `tooltip`, `alert` (con variantes `warning`/`accent`), `label`, `separator`.

## Referencias

- [[Diseño UI - Vidrio Líquido]] — índice de las 26 pantallas mockeadas, cada una con su `.dc.html` fuente completo.
- [[Indice]] — épicas y fases de implementación, cada spec de fase asume este documento como contexto ya conocido y no repite la paleta/reglas completas, solo referencia lo que le aplica puntualmente.
- Canvas interactivo (fuente visual navegable): [Gestión educativa · direcciones](https://claude.ai/code/artifact/07025c15-f92a-4dd4-89ae-2d2cf5cf23a3).
