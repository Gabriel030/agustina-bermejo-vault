---
proyecto: tribu
tipo: spec técnica transversal
estado: diseño
rama base: develop
---

# Sistema de diseño y biblioteca de componentes

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

## Qué resuelve

Tribu tiene que **sentirse como la referencia**: fluido, moderno, con microanimaciones con rebote y transiciones suaves. Además, **el mismo componente tiene que comportarse igual en todas las pantallas**. Para eso:

1. Los **tokens** (color, tipografía, espacio, radio, sombra y **motion**) son la única fuente de valores visuales.
2. La **biblioteca de componentes** `packages/ui` define el aspecto, los estados, la animación, el teclado y la accesibilidad de cada componente **una sola vez**.
3. **Las pantallas no definen estilos ni animaciones propias**: solo combinan componentes. Un lint lo hace cumplir.

Identidad propia, decisión P-5: se toma la *sensación*, con valores de motion medidos, pero no los assets, la tipografía, los colores ni la marca de la referencia.

## Origen de los valores

La **pasada de motion** del 27-nov midió la referencia con `document.getAnimations()` y observando los cambios de `style` y de atributos SVG frame por frame, en el editor, la presentación, el quiz (presentador y celular), las respuestas abiertas y la nube. Las mediciones crudas están en `docs/research/mentimeter/notes.md`, sección "Pasada de motion". Los tokens de abajo son **nuestros**, calibrados con esas mediciones.

## Tokens

### Motion

| Token | Valor | Para qué | Medido en la referencia |
|---|---|---|---|
| `motion.duration.instant` | 0 ms | Cambios que no deben distraer: selección de slide en el editor y cambio de pestaña | Cambio de slide en el editor: instantáneo |
| `motion.duration.fast` | 150 ms | Hover, press, foco, color, borde, aparición de texto chico | Botones: 150 ms |
| `motion.duration.base` | 250 ms | Popovers, menús, rotación de íconos, colapso de paneles | Menú de nueva slide: 250 ms; panel QR: 235–250 ms |
| `motion.duration.moderate` | 400 ms | Odómetro de contadores, barras de progreso, aparición de columnas | Contador "N of M": ~380 ms; progreso: ~400 ms |
| `motion.duration.slow` | 500 ms | Entrada de tarjetas y textos de estado grandes | Tarjetas de respuestas abiertas: ~500 ms; textos: ~490 ms |
| `motion.duration.chart` | 750 ms | Crecimiento de barras y del ranking | Ranking y barra de puntos: 750 ms |
| `motion.duration.layout` | 250 ms | Desplazamientos de layout chicos (`layoutShift`): marcador de promedio, indicador de tabs, pantalla en blanco, barra de progreso | Panel QR: 235–250 ms |
| `motion.duration.reorder` | 600 ms | Re-layout de la nube y reordenamiento de listas (`listReorder`) | Nube: 600–1000 ms |
| `motion.ease.standard` | `cubic-bezier(0.2, 0, 0, 1)` | Por defecto para UI | Botones y paneles |
| `motion.ease.decelerate` | `cubic-bezier(0.4, 0, 0.2, 1)` | Lo que entra a la escena (overlays, tarjetas) | Overlays: 200 ms |
| `motion.ease.bounce` | `cubic-bezier(0.34, 1.56, 0.64, 1)` | Microinteracciones con rebote (íconos, toggles) | Íconos 1→1.15→1, rotación del "+" |
| `motion.ease.panel` | `cubic-bezier(0.23, 1, 0.32, 1)` | Paneles flotantes grandes | Menús del sitio: 120/180 ms |
| `motion.ease.chart` | `ease` | Barras | Ranking |
| `motion.spring.pop` | Spring de Motion calibrado: escala 0→1 con **pico de 1,15–1,20 entre 250 y 320 ms, asentado (±0,01) antes de 950 ms** | Avatares que entran, resultados, "¡Respondieron todos!", contadores | Escala 0,026 → 1,17 a ~280 ms → 1,00 a ~900 ms |
| `motion.distance.popover` | 10 px | Desplazamiento de entrada de menús | translateY(-10px) |
| `motion.scale.popover` | 0,9 | Escala inicial de menús | scale(0.9) |
| `motion.distance.card` | 50 px | Entrada lateral de tarjetas | translateX(-52px) |
| `motion.scale.intro` | 0,77 | Escala inicial del bloque de intro del quiz | scale(0.77) |
| `motion.distance.intro` | 48 px | Desplazamiento del bloque de intro del quiz | translateX(48px) |
| `motion.stagger.list` | 40 ms | Entrada escalonada de ítems de lista | No medido: definido por nosotros |

**Reducción de movimiento** (regla por propiedad, P-177): con `prefers-reduced-motion: reduce` **o con la preferencia "Reducir movimiento" de la cuenta**, la regla se aplica por propiedad animada, no por duración:
- `transform` (traslación, escala, rotación), resortes (`motion.spring.*`) y animaciones de layout (alto, ancho, posición, `layoutShift`, `listReorder`) **no se animan a ninguna duración**, tampoco las de `fast`: el rebote del `Checkbox`, el thumb del `Slider` a 1,1, el press 0,96/0,98, el pop de `IconButton` y la rotación de los chevrons pasan a su estado final al instante.
- `opacity` es lo único que se anima, con un fade ≤ 150 ms (`motion.duration.fast`); lo que entraba o salía con movimiento entra o sale solo con ese fade.
- Color, borde y sombra no desplazan nada y siguen en `fast` (≤ 150 ms); `colorShift` baja a 150 ms.
- Barras, rellenos, contadores (`OdometerNumber`) y la nube muestran el valor final sin animar.

Es una regla global de `MotionProvider`, no algo que decida cada pantalla. Cada ficha cuyo motion usa `transform`, resortes o layout la declara en su línea **Motion** con "Con reducción de movimiento: …" (DS-08, DS-103).

### Color, tipografía, espacio, radio y sombra

| Grupo | Tokens | Decisión |
|---|---|---|
| Color | `bg`, `surface`, `surface-sunken`, `fg`, `fg-muted`, `border`, `primary`, `primary-fg`, `success`, `danger`, `warning`, `option-1…6` | Paleta propia que se define en el mockup de la Fase 1, con temas claro y oscuro. Las 6 de opción cumplen contraste ≥ 3:1 sobre `surface`, y correcto/incorrecto se distinguen también por ícono ✓/✗ |
| Tipografía | `font-display` (comprimida, para títulos grandes), `font-body`, `font-mono` (códigos) | Google Fonts libres, a elegir en el mockup. Escala: 12 / 14 / 16 / 20 / 24 / 32 / 48 / 72 |
| Espacio | 4 · 8 · 12 · 16 · 24 · 32 · 48 · 64 | Gap con flex o grid, sin márgenes sueltos |
| Radio | `radius-sm` 8 · `radius-md` 12 (inputs) · `radius-lg` 16 (paneles) · `radius-xl` 24 (tarjetas de opción) · `radius-pill` 9999 (botones) | Tomado de las proporciones medidas |
| Sombra | `shadow-panel` (1 px de borde suave + sombra difusa de 36 px al 4 %), `shadow-pop` | Paneles flotantes |
| Borde de input | `inset 0 0 0 2px var(--border)` | Mismo recurso que la referencia, con color propio |

Los tokens viven en `packages/ui/tokens.css` como variables CSS de Tailwind v4 (`@theme`) y se exportan tipados en `packages/ui/tokens.ts` para Motion.

## Reglas de uso (obligatorias)

1. **Ninguna pantalla define animaciones propias.** Las duraciones y curvas se usan solo a través de componentes de `packages/ui` o de los presets de `@tribu/ui/motion` (`popIn`, `fadeIn`, `slideIn`, `chartGrow`, `layoutShift` (250 ms), `listReorder` (600 ms), `colorShift` (250 ms, interpolación de colores al aplicar un tema), `odometer`, `revealOnScroll` (fade + translateY 16 px con `motion.duration.slow`/`motion.ease.decelerate`, una sola vez por sección; solo para el sitio de marketing, con estado de reposo visible sin JS)).
2. **Lint**: fuera de `packages/ui`, ESLint rechaza `transition-*`, `duration-*` y `ease-*` de Tailwind, props `transition` literales de Motion y `style={{ transition }}`. Si una pantalla necesita una variante nueva, se agrega a la biblioteca, no a la pantalla.
3. **Un componente por concepto.** Antes de crear uno, se busca en el catálogo de abajo y en Storybook. Uno nuevo entra con su ficha (estados, motion, teclado, accesibilidad) en este documento y su story.
4. **Mismos estados en todos lados**: default, hover, focus-visible, active, disabled, loading y error donde aplique, con los mismos tokens.
5. **Storybook** publica cada componente con todas sus variantes y estados, en claro, oscuro y con reducción de movimiento.

## Catálogo de componentes (`packages/ui`)

Cada ficha indica variantes, estados, motion, teclado y accesibilidad, y en qué fases se usa.

### Base

| Componente | Variantes y estados | Motion | Teclado y accesibilidad | Fases |
|---|---|---|---|---|
| `Button` | primary, secondary (borde 2 px), ghost, destructive, dark; tamaños sm, md, lg (píldora); estados de la regla 4 + `loading` (spinner, ancho fijo) | Color y borde `fast`/`standard`; press opacity 0,6 (P-28); disabled opacity 0,4 | Enter y Space; `aria-busy` mientras carga | Todas |
| `IconButton` | ghost, filled; con tooltip obligatorio | Hover `fast`; al activarse, pop 1→1,15→1 `base`/`bounce` (sin pop con reducción de movimiento) | `aria-label` obligatorio | Todas |
| `Input`, `Textarea` | default, error, disabled, readonly; con `CharCounterRing` opcional; variante `search` de `Input` (lupa a la izquierda, × para limpiar, spinner en lugar de la lupa mientras busca); `NumberInput` para números con rango (ajuste al salir del campo, P-114; ver la ficha) | Foco: borde 2 px `fast` | Label asociado; error con `aria-describedby` | 1, 2, 3, 4, 5, 6, 9 |
| `CharCounterRing` | normal, warning (≤ 10 %), limit (0) | Arco `fast`; en 0, pulso de 1 vez | Lectura "Quedan N caracteres" | 2, 5, 9 |
| `Select`, `Combobox` | simple, con búsqueda | Popover `base` (ver `Popover`) | Flechas, Enter, Esc, escribir para buscar | 2, 3, 8, 9 |
| `Toggle` | on/off/disabled, con estrella de pago | Thumb `base`/`bounce` | Space; `role=switch` | 2, 3, 6, 8.1 |
| `SegmentedTabs` | 2–5 segmentos | Indicador que se desliza con `layoutShift` (`base`) | Flechas; `role=tablist` | 7, 8, 10 |
| `Chip`, `EmailChip` | neutral, error; removible; `filter` (seleccionable, dentro de `Chip.Group`; ver la ficha) | Entra `popIn` reducido (pico 1,05), sale con fade `fast`; `filter`: borde y fondo `fast` | Backspace borra el último; `filter`: `role=radiogroup`/`radio` (o `group` + `aria-pressed` si es múltiple) | 9, 10 |
| `Badge` | plan (Free/Básico/Pro), plan en prueba ("Completo · prueba: N días"), estado (Pendiente/Comentar), `PaidFeatureBadge` (estrella; ver la ficha) | — | Texto accesible "Función paga: Pro" | 7, 8, 8.1, 9, 10, 10.1 |
| `Avatar`, `AvatarStack` | tamaños; propio, invitado pendiente (borde punteado), +N | Entra con `popIn` | Nombre en el `alt` | 1, 4, 9 |
| `Tooltip` | arriba, abajo, izquierda, derecha | Aparece a los 400 ms de hover, fade `fast` | Se abre también con foco; Esc lo cierra | Todas |
| `Skeleton` | línea, bloque, miniatura | Shimmer `slow` en loop (sin shimmer con reducción de movimiento) | `aria-busy` en el contenedor | 2, 7, 10 |
| `EmptyState` | ilustración + título + texto + acción | Fade `slow` | — | 6, 7, 9, 10 |
| `Toast` | info, success, error, con acción; preset `UndoToast` (acción "Deshacer", P-115; ver la ficha de `UndoRedoButtons`) | Entra desde abajo 16 px `base`/`decelerate`; se va solo a los 5 s (el `UndoToast` de acciones masivas, a los 15 s, P-176) | `role=status`; pausa con hover o foco; la acción es un botón alcanzable con Tab y no roba el foco al aparecer | 2, 5, 7, 8, 9, 10 |

### Superficies

`ConnectionBanner`: preset de `Banner` (ver la ficha) con el texto "Reconectando…", que aparece cuando el cliente de tiempo real pierde la conexión y se va al recuperarla; `role=status`; lo usan el celular, la vista de presentación y el editor (Fases 1–6 y 12). Tiene la prioridad más alta en el `BannerSlot`.

| Componente | Motion | Comportamiento único | Fases |
|---|---|---|---|
| `Popover`, `Menu`, `ContextMenu` | Entra con translateY(−10px→0) + scale(0,9→1) `base` + fade `fast`; sale con el inverso | Se posiciona con floating-ui, se ancla y se recoloca en scroll. Se cierra con Esc, clic afuera o al elegir. Ítems con atajo a la derecha (⌘D) | 2, 3, 9, 10 |
| `Dialog` (modal) | Overlay con fade 200 ms `decelerate`; panel scale(0,97→1) + fade `panel` 180 ms al abrir y 120 ms al cerrar; `size="fullscreen"` entra solo con fade `layout` | Atrapa el foco, Esc cierra, devuelve el foco al disparador. Tamaños sm (480), md (640), lg (880–1080) y `fullscreen` (vista previa, instrucciones a pantalla completa, `BlankScreen`; los demás tamaños pasan a `fullscreen` en < 768 px) | Todas |
| `ConfirmDialog` (dos pasos) | Igual que `Dialog`; el paso 2 entra con translateX 16 px `base` | Paso 1: tabla Hoy / Nuevo / Diferencia o qué se borra. Paso 2: confirmación (escribir el nombre si es destructivo) | 2, 7, 8, 8.1 |
| `Sheet` (hoja inferior en el celular) | translateY(100%→0) `base`/`decelerate`; `side="left"`: translateX(−100%→0) `base`/`decelerate` | Se arrastra para cerrar. `side="bottom"` (default) o `"left"` (cajón lateral); `size="auto"` (hasta 80 % del alto), `"lg"` (90 %) o `"full"` (pantalla completa). Presets `ActionSheet` y, aparte, `PersistentSheet` no modal (ver las fichas) | 2, 3, 6, 9, 10, 10.1 |
| `SidePanel` (panel derecho del editor) | Contenido con fade `fast` al cambiar de pestaña | Una sola pestaña activa; recuerda la última | 2, 3, 9, 10 |
| `UpgradeDialog` (preset de `Dialog` que monta `UpsellContent`) | Como `Dialog` | Badge del plan mínimo desde `EntitlementPolicy`, frase de valor y "Ver planes"; variante sin plan que lo incluya. Ver la ficha | 2, 3, 7, 8, 8.1, 10 |

### Presentación en vivo

| Componente | Motion | Comportamiento | Fases |
|---|---|---|---|
| `SlideCanvas` | Entre slides en presentación: crossfade de 250 ms `standard`; en el editor, `instant` | El **mismo renderizador** en el editor, la presentación, las miniaturas, el PDF y la vista previa | 2, 3, 7 |
| `AutoFitText` | Sin animación; el ajuste termina en < 60 ms | Busca el font-size máximo que entra en su caja, entre un mínimo y un máximo, y se recalcula al redimensionar | 2, 3, 4 |
| `JoinCodeDisplay` | Cambio de variante con fade `fast` | "#### ####" en `font-mono`, con el QR. Variantes `panel`, `bar` y `fullscreen` (ver la ficha) | 1, 3, 4, 12 |
| `PresenterBar` | Aparece y desaparece con fade `fast`; se oculta a los 3 s sin movimiento del mouse | Command bus para botones y atajos | 3 |
| `CountdownRing` | Arco lineal sincronizado con `endsAt` del servidor (rAF); cambio a `warning` con `base`; en 0, pop del ícono de cierre con `bounce` | Con 5 s o menos, el color pasa a `warning`. Tamaños `lg` (96 px, presentador, con × para cancelar) y `compact` (40 px, celular). Ver la ficha | 3, 4 |
| `OdometerNumber` | El dígito viejo sale hacia arriba (−100 %) y el nuevo entra desde abajo (+100 %), `moderate`/`decelerate` | Para contadores en vivo ("N de M respondieron", puntos) | 1, 2, 4, 6 |
| `ProgressBar` | Ancho `moderate`/`decelerate` | Respondieron/total; progreso de slides en el celular | 2, 3 |
| `PopIn` | `motion.spring.pop` | Envoltorio para avatares, ✓/✗, "¡Respondieron todos!" | 1, 4 |
| `FadeInText` | Opacity 450–600 ms (`slow`, P-28) con `decelerate` | Textos de estado del quiz y del celular | 4 |
| `ChoiceResults` | Barras con altura `chart`/`ease` desde 0; números con `OdometerNumber` | Variantes barras, dona, torta y puntos; "Ver como tabla" | 2, 4, 7 |
| `RevealMarks` | ✓/✗ con `PopIn` escalonado 40 ms | Correcta en `success` con ícono, incorrecta en `danger` con ícono | 4 |
| `Leaderboard` | Barras con ancho `chart`/`ease`; reordenamiento con `listReorder` (`reorder` 600 ms); delta "+862" con fade `fast`; ganador con zoom (scale 1→1,6 + `spring.pop`) | Orden y desempate desde el backend | 4 |
| `PointsBar` | Lineal sincronizado con el servidor, 1000 → 500 | Se detiene al responder | 4 |
| `WordResults` `view="cloud"` | Re-layout `layout` 600 ms (posición, tamaño y opacidad); palabra nueva con fade + scale 0,6→1 (con reducción de movimiento, solo fade ≤ 150 ms y sin re-layout animado) | Layout en un Web Worker; "Ver como tabla" compartido con `view="tiered"`, la vista de Resultados (P-142, P-177; ver la ficha) | 5, 7 |
| `ResponseCard`, `ResponseWall` | Tarjeta nueva con translateX(−50px→0) + fade `slow`/`decelerate`, escalonado 40 ms | Masonry; autoscroll opcional; modo foco con `ResponseFocusView` (P-133, ver la ficha) | 5 |
| `ReactionBurst` | Burbujas que suben 120 px con fade-out en 2 s, con leve deriva horizontal aleatoria; máximo 20 | — | 3 |
| `ScaleChart` | Relleno hasta el promedio con `chart`/`ease`; badge del promedio con `layoutShift`; curva de distribución que interpola su forma en `chart` | Línea hasta el promedio, curva de distribución y "N saltos" por afirmación (P-139; ver la ficha) | 3, 6, 7 |
| `RankingBars` | Barras `chart` | — | 6 |
| `QaQuestionCard` | Entra con `slideIn`; votos con `OdometerNumber`; al marcar respondida, colapsa con altura `base` | — | 6 |

### Participante (celular)

| Componente | Motion | Comportamiento | Fases |
|---|---|---|---|
| `ParticipantShell` | Cambio de slide con fade `base`; barra de progreso superior `slow`/`decelerate` | Logo, contenido centrado de ~480 px, pie "Compartir código" | 1–6 |
| `ChoiceCard` | Selección: borde y fondo `fast`; press scale 0,98 (sin escala con reducción de movimiento) | Radio o checkbox; en el quiz, un toque envía | 2, 4 |
| `SubmitConfirmation` | `PopIn` del ícono + `FadeInText` | "¡Gracias! Recibimos tu respuesta" | 2, 5, 6 |
| `QuizCountdown` (3·2·1) | Cada número con `PopIn`, 1 s cada uno | — | 4 |
| `PersonalResult` | Avatar `PopIn` (~950 ms) + texto `slow` | Correcto o incorrecto, puntos, puesto | 4 |

### Editor y app

| Componente | Motion | Comportamiento | Fases |
|---|---|---|---|
| `SlideRail`, `SlideThumbnail` | Selección `instant`; arrastre con sombra `shadow-pop` y reacomodo de los demás con `listReorder` | dnd-kit; menú contextual. `layout="list"` (riel), `layout="grid"` (vista de grilla; reemplaza a `SlideGrid`, ver la ficha) o `layout="stack"` (lista vertical táctil del editor móvil, ver la ficha) | 2 |
| `FloatingToolbar` | Aparece bajo el elemento con fade + translateY 4 px `fast` | Se ancla al elemento en edición | 2 |
| `SlideTypeCatalog` | Es un `Popover` | Grupos; los tipos no disponibles muestran "Pronto" | 2 |
| `AutosaveIndicator` | Cambio de texto con crossfade `fast` | Guardando… / Guardado / Sin conexión / Error; variante `compact` (solo ícono, ver la ficha) | 2 |
| `ResultsLockNotice` | Entra con altura `base` (solo fade con reducción de movimiento) | Preset de `InlineNotice` (tono `warning`, con acción); no es un componente aparte | 2, 4 |
| `PlanGridEditor` (admin) | Celda modificada: fondo `warning` suave con fade `fast` | — | 8.1 |
| `LockedContent` | Desenfoque 6 px con fade `base` + CTA | Paywall de resultados | 8 |
| `OnboardingWizard` | Paso nuevo con translateX 24 px + fade `base`; barra de progreso `moderate` | Pasos dinámicos según el segmento | 10 |
| `PresentationCard`, `TemplateCard` | Hover: elevación con sombra `fast`; carga con `Skeleton` | Menú "…" con `Menu` | 10 |

### Evaluaciones y tablas de datos

Componentes que suma la [[Spec - Evaluaciones|Fase 12]]. `DataTable` también la usa la matriz de participantes de la Fase 7.

| Componente | Variantes y estados | Motion | Teclado y accesibilidad | Fases |
|---|---|---|---|---|
| `DateTimeRangeField` | apertura, cierre y entregas tarde (opcional); con la etiqueta del huso ("hora de Buenos Aires"); default, error, disabled | El calendario se abre como `Popover` (`base`); foco con borde 2 px `fast` | Label asociado a cada campo; el huso forma parte del nombre accesible; fecha y hora se pueden escribir sin abrir el calendario; error con `aria-describedby` | 12 |
| `AttemptTimer` | normal, `warning` (5 minutos o menos), vencido | Los dígitos cambian sin animación; el paso a `warning` es un cambio de color `fast` | mm:ss desde `deadlineAt − serverNow`; se anuncia solo a los 5 y a 1 minuto con `aria-live="polite"`, nunca cada segundo | 12 |
| `QuestionNavigator` | pregunta actual, respondida, sin responder | El indicador de la pregunta actual se desliza con `layoutShift` (`base`); el cambio de estado, fade `fast` | `role=navigation`; flechas para moverse y Enter para ir; `aria-current` en la actual; el estado se lee como texto ("Pregunta 3, sin responder"), no solo por color | 12 |
| `GradeBadge` | Aprobado, Desaprobado; con la marca "Ajustada" | Entra con fade `slow`/`decelerate` | Nota + estado con ícono y texto (no depende solo del color); "Ajustada" con texto accesible | 12 |
| `StudentStatusChip` | variante de `Chip` para los 5 estados del alumno | Cambio de estado con crossfade `fast` | El estado se lee como texto; ícono y color son refuerzo | 12 |
| `DataTable` | con orden, filtro y columnas fijas; carga, vacía (`EmptyState`) | Carga con `Skeleton`; reordenar y filtrar son `instant` | TanStack Table v8; encabezados con `scope` y `aria-sort`; orden con Enter o Space sobre el encabezado; scroll horizontal sin perder las columnas fijas | 7, 12 |
| `GradeDistributionChart` | histograma de notas | Barras desde 0 con `motion.duration.chart`/`ease` | Recharts; "Ver como tabla" con la misma información; resumen accesible del gráfico | 12 |
| `TextAnswerReviewList` | respuestas distintas con su conteo; estado correcta, incorrecta o sin revisar | El cambio de estado se ve con fade `fast` del ícono y el color | Acciones "Marcar como correcta", "Marcar como incorrecta" y "Restablecer" con nombre accesible que incluye la respuesta; el estado se lee como texto | 12 |

### Componentes del relevamiento detallado (27-nov)

Las secciones "Pantallas en detalle" de las specs pidieron estos componentes. Se unificaron los duplicados (ver [[#Alias de componentes en las specs]]) y quedan estos nombres canónicos. Valen las reglas de arriba: estados de la regla 4, motion solo con tokens `motion.*`, Storybook en claro, oscuro y con reducción de movimiento, y axe sin violaciones (DS-10, DS-19). Ninguno copia el aspecto de la referencia: solo se toma el comportamiento y la estructura.

**Convenciones comunes de las fichas**
- **Foco**: anillo de 2 px en `primary` con 2 px de separación en `surface`, que aparece con `focus-visible` en `fast`. Nunca queda tapado por barras fijas ni por el teclado del celular (WCAG 2.4.11).
- **Tamaño de toque**: mínimo 24 × 24 px en escritorio (WCAG 2.5.8) y 44 × 44 px en las vistas del participante y con `pointer: coarse`.
- **Arrastre**: todo lo que se arrastra tiene una alternativa con un solo toque o clic, sin arrastrar (WCAG 2.5.7).
- **"Suave"**: "fondo `primary` suave" es el mismo token con opacidad baja, definido una vez en `tokens.css`; no es un color nuevo.
- **Proyección** (P-177): todo lo que se ve en la pantalla de presentación (`size="stage"`) se mide en coordenadas de diseño de la slide (1920 × 1080), como `ResponseFocusView`, nunca con breakpoints CSS; ningún texto proyectado baja de 24 px de diseño (≈ 2,5 % del alto).
- **Elegido ≠ foco** (P-177): lo elegido nunca se dibuja igual que el anillo de foco; lleva ✓ o borde interior y los dos pueden verse a la vez (lo resuelve `OptionGroup`).
- **Cargando ≠ deshabilitado** (P-177): un control que espera al servidor sigue enfocable, con `aria-busy=true` y feedback visible; `disabled` queda para lo que no se puede usar.
- **Sin interactivos anidados**: un elemento interactivo nunca contiene otro; las acciones secundarias son hermanas con su propio lugar en el orden de foco (como el "…" de `ThemeCard`).

| Componente | Grupo | Absorbe | Specs |
|---|---|---|---|
| `Checkbox` | Base | — | 7, 10 |
| `Slider` | Base | — | 6 |
| `Kbd` | Base | — | 2, 3 |
| `SplitButton` | Base | — | 2, 3 |
| `OptionGroup` (primitiva) | Base | — | 1, 2, 3, 4, 7, 10 |
| `OtpInput` | Base | — | 10 |
| `QrCode` | Base | — | 1, 3, 10 |
| `JoinCodeInput` | Base | — | 1 |
| `ColorPicker` | Base | — | 2, 10 |
| `FileDropzone` | Base | — | 2, 10 |
| `Chip` variante `filter` | Base (ampliado) | `FilterChip` | 10 |
| `Accordion` | Superficies | `MetricAccordion`, `FaqAccordion` | 7, 8, 10, 10.1 |
| `Carousel` | Superficies | `TemplateCarousel` | 10, 10.1 |
| `InlineNotice` | Superficies | preset `ResultsLockNotice` | 2, 3, 4 |
| `Banner` + `BannerSlot` | Superficies | presets `ConnectionBanner` y `PlanBanner`; `ExpiryBanner`, `EnvironmentBanner` | 1–6, 8, 8.2, 10, 12 |
| `BlankScreen` | Superficies (preset de `Dialog` `fullscreen`) | — | 3 |
| `JoinCodeDisplay` (variantes) | Presentación en vivo (ampliado) | — | 1, 3, 4, 12 |
| `CountdownRing` (tamaños) | Presentación en vivo (ampliado) | — | 3, 4 |
| `ResponseStatusCard` | Presentación en vivo | — | 2–6 |
| `AvatarPicker` | Participante | — | 1 |
| `ReactionPicker` | Participante | — | 3 |
| `VoteButton` | Participante | — | 5, 6 |
| `SortableList` | Participante | — | 6 |
| `SlideRail` `layout="grid"` | Editor y app (ampliado) | `SlideGrid` | 2 |
| `DevicePreview` | Editor y app | `DeviceMockup` | 2, 10, 10.1 |
| `SidebarNav` | Editor y app | — | 8, 9, 10 |
| `FolderTree` | Editor y app | — | 10 |
| `ThemeCard` | Editor y app | — | 10 |
| `PlanCard` | Planes | — | 8, 10 |
| `UpsellContent` + preset `UpgradeDialog` | Planes | `UpsellPanel`, `UpgradeModal` | 2, 3, 7, 8, 10 |
| `PaidFeatureBadge` | Planes (variante de `Badge`) | `UpgradeBadge` | 2, 3, 7, 8, 10 |

#### Base

##### `Checkbox`
- **Para qué**: casilla suelta para selección múltiple (filas de la biblioteca, filtros de la matriz de participantes). No reemplaza a `ChoiceCard` en modo checkbox, que es la tarjeta de opción del celular.
- **Anatomía**: caja de 20 px con `radius-sm` y borde 2 px `border`; ✓ o — adentro; label opcional a la derecha en `font-body` 14.
- **Variantes y tamaños**: sola (con `aria-label`), con label, dentro de un ítem de `Menu`; `revealOnHover` (oculta hasta el hover o el foco de la fila). Tamaño único; área de toque de 24 px (44 px en táctil).
- **Estados**: sin marcar, marcada (fondo `primary`, ✓ en `primary-fg`), indeterminada (—), hover (borde `primary`), focus-visible, disabled (opacidad 0,4), error (borde `danger`).
- **Motion**: el ✓ se dibuja con el trazo en `fast`/`standard`; la caja hace 0,9→1 con `bounce` en `fast`. Con reducción de movimiento: sin escala; el ✓ aparece con fade ≤ 150 ms.
- **Tokens**: `border`, `primary`, `primary-fg`, `danger`, `radius-sm`, `motion.duration.fast`, `motion.ease.standard`, `motion.ease.bounce`.
- **Accesibilidad**: primitiva de Radix (`role=checkbox`), `aria-checked="mixed"` en indeterminada; Space alterna; nombre accesible obligatorio ("Seleccionar «{nombre}»"). Con `revealOnHover` sigue en el orden de tabulación y se ve al recibir foco; si hay al menos una fila marcada, se ven todas.
- **Responsive**: con `pointer: coarse` siempre visible.
- **Specs**: Fase 10 (selección en la biblioteca), Fase 7 (filtro de la matriz).

##### `Slider`
- **Para qué**: elegir un entero dentro de un rango (escalas).
- **Anatomía**: pista de 8 px `radius-pill` en `surface-sunken`; relleno `primary` hasta el thumb; thumb de 32 px con el valor adentro (`font-body` 14/600 en `primary-fg` sobre `primary`); marcas por valor y etiquetas de los extremos opcionales.
- **Variantes y tamaños**: con o sin marcas; con o sin etiquetas de extremos. Alto táctil de 40 px.
- **Estados**: default, hover (thumb con `shadow-pop`), focus-visible (anillo alrededor del thumb), arrastrando (thumb 1,1 con `bounce` en `fast`), disabled, **saltada** (opacidad 0,4, sin el número en el thumb y fuera del orden de foco; conserva el valor anterior para cuando se vuelve a "Responder").
- **Motion**: mientras se arrastra, el thumb sigue al puntero sin transición; con teclado o con un toque en la pista se mueve con `layoutShift`. El número cambia sin animación. Con reducción de movimiento: el thumb no escala al arrastrar y, con teclado o toque, salta a su posición sin `layoutShift`.
- **Tokens**: `surface-sunken`, `primary`, `primary-fg`, `shadow-pop`, `radius-pill`, `font-body`, `motion.duration.fast`, `motion.duration.layout`.
- **Accesibilidad**: Radix Slider (`role=slider`), `aria-valuemin/max/now` y `aria-valuetext` con la etiqueta del valor si existe ("4 de 5, muy de acuerdo"); ← y ↓ restan 1, → y ↑ suman 1, Inicio y Fin van a los extremos. Tocar la pista es la alternativa al arrastre. El estado saltada lo controla un botón aparte con `aria-pressed`, y el grupo se lee "Saltada".
- **Responsive**: ancho del contenedor; en < 360 px las etiquetas de extremo pasan a 12 px y hacen wrap.
- **Specs**: Fase 6 (P6.3).

##### `Kbd`
- **Para qué**: dibujar una tecla o combinación en tooltips, menús y el modal de atajos.
- **Anatomía**: caja inline en `font-mono` 12, padding 2 × 6 px, `radius-sm`, fondo `surface-sunken`, borde 1 px `border`. Una combinación se pasa como `keys={["mod", "D"]}` y se dibuja como varias teclas.
- **Variantes y tamaños**: sm (en `Tooltip` y `Menu`) y md (modal de atajos); `mod` se resuelve a ⌘ en macOS y Ctrl en el resto.
- **Estados**: no es interactivo; solo default.
- **Motion**: ninguna.
- **Tokens**: `font-mono`, `surface-sunken`, `border`, `fg`, `radius-sm`.
- **Accesibilidad**: elemento `<kbd>` con texto oculto legible ("Comando D", "Control D", "Escape"); el disparador que tiene el atajo declara `aria-keyshortcuts`. Contraste del texto ≥ 4,5:1 también dentro de un `Tooltip`.
- **Responsive**: sin teclado físico probable (`pointer: coarse` y sin `hover`), los `Kbd` de los tooltips no se muestran; el modal de atajos sí.
- **Specs**: Fase 3 (barra, menú de cuenta regresiva, modal de atajos), Fase 2 (atajos en `Menu`, tooltips de deshacer y rehacer, `ShortcutsDialog`).

##### `SplitButton`
- **Para qué**: una acción principal más un menú con alternativas de la misma acción ("Presentar" / "Vista del presentador").
- **Anatomía**: píldora con dos partes: la acción (texto e ícono opcional) y un chevron separado por una línea de 1 px; el chevron abre un `Menu`.
- **Variantes y tamaños**: primary y secondary; sm, md y lg como `Button`.
- **Estados**: hover, focus y active por separado en cada parte; disabled (las dos); loading (spinner en la acción, ancho fijo, chevron deshabilitado); abierto (chevron rota 180°).
- **Motion**: los de `Button`; el chevron rota con `base`/`bounce`; el menú, como `Popover`. Con reducción de movimiento: el chevron cambia de orientación sin rotar y el menú entra solo con fade ≤ 150 ms.
- **Tokens**: los de `Button` y `Popover`, `radius-pill`.
- **Accesibilidad**: `role=group` con `aria-label`; son dos botones en el orden de Tab (acción → chevron). El chevron tiene `aria-haspopup="menu"`, `aria-expanded` y `aria-label` "Más opciones de {acción}"; Alt + ↓ sobre la acción también abre el menú; Esc lo cierra y devuelve el foco al chevron.
- **Responsive**: en < 480 px la acción puede quedar solo con ícono (con `Tooltip` y `aria-label`).
- **Specs**: Fase 2 (barra superior del editor), Fase 3 (F3-63).

##### `JoinCodeInput`
- **Para qué**: escribir el código de unión de 8 dígitos.
- **Anatomía**: `Input` lg con el texto centrado en `font-mono` 24 y máscara "#### ####".
- **Comportamiento**: solo entran dígitos; agrupa mientras se escribe sin mover el cursor; al pegar normaliza "1234-5678", "1234 5678" o un link que termina en el código; máximo 8; avisa con `onComplete` al llegar a 8.
- **Estados**: default, hover, focus (borde 2 px `primary`), error (borde `danger` y mensaje debajo), **validando** (spinner dentro del campo y `aria-busy=true`; no se deshabilita: sigue enfocable y editable, y un cambio cancela la validación en curso), disabled (solo si la unión no está disponible).
- **Tokens**: los de `Input`, `font-mono`, `danger`.
- **Accesibilidad**: label visible "Código", pista "8 dígitos" en `aria-describedby`, `inputmode="numeric"`, `autocomplete="off"`; el error también por `aria-describedby`. El autofoco solo se usa en la página de unión.
- **Responsive**: ancho completo hasta 320 px; el tamaño ≥ 16 px evita el zoom automático del celular.
- **Specs**: Fase 1.

##### `ColorPicker`
- **Para qué**: elegir un color del tema (se guarda como referencia al token) o uno libre en HEX.
- **Anatomía**: disparador con una muestra de 20 px y chevron; `Popover` de ~244 px con "Colores del tema" (Fondo, Texto, Opción 1 a 6), "Más colores" y la vista libre: área de saturación y brillo, slider de tono, `Input` HEX, copiar, cuentagotas y "←" para volver.
- **Variantes y tamaños**: `swatches` (solo el tema), `full` (tema + libre), `inline` (sin popover, en el editor de temas).
- **Estados**: muestra normal, hover, focus, seleccionada (✓ centrado en la muestra, en `fg` o `primary-fg` según el contraste con el color, y borde interior de 2 px en `surface`; distinto del anillo de foco y compatible con él); HEX con error ("Usa un color HEX, por ejemplo #1A2B3C"); cuentagotas oculto si el navegador no lo soporta; "Más colores" con `PaidFeatureBadge` si falta la feature; disabled.
- **Motion**: el popover es `Popover`; el cambio entre vistas, fade `fast`.
- **Tokens**: `border` (borde de 1 px en cada muestra para que el blanco se vea sobre `surface`), `primary`, `surface`, `danger`, `radius-pill`, `motion.duration.fast`.
- **Accesibilidad**: las muestras son un `OptionGroup` `grid` (`radiogroup` con flechas en 2D y un solo tab stop); cada una se lee con su nombre y valor ("Opción 3, #1A2B3C"). El área de saturación se maneja con flechas; el campo HEX es la alternativa exacta al arrastre. El aviso de contraste es el de DS-21.
- **Responsive**: en < 768 px se abre como `Sheet`.
- **Specs**: Fase 2 (P2.9, barra de formato, opción, panel Diseño), Fase 10 (editor de temas).

##### `FileDropzone`
- **Para qué**: subir un archivo arrastrándolo o eligiéndolo.
- **Anatomía**: zona con borde punteado de 2 px `border` y `radius-lg`; ícono, "Arrastra una imagen o elige un archivo" y una línea con formatos y tamaño máximo. Con archivo: miniatura, nombre, "Reemplazar" y "Quitar".
- **Variantes y tamaños**: una sola, `panel` (ancho completo). Es una primitiva: la montan la pestaña "Subir" del `ImagePicker` y el editor de temas. No hay variante `compact`: la imagen de una opción se elige siempre con `ImagePicker` `target="option"` (P-177).
- **Estados**: default, hover, focus-visible, arrastrando encima (borde `primary` y fondo `primary` suave), cargando (`ProgressBar` y "Cancelar"), con archivo, error (texto `danger` debajo: 413, 415 o red), disabled.
- **Motion**: borde y fondo en `fast`; progreso con `moderate`.
- **Tokens**: `border`, `primary`, `danger`, `fg-muted`, `radius-lg`, `motion.duration.fast`, `motion.duration.moderate`.
- **Accesibilidad**: toda la zona es un botón que abre el selector del sistema (Enter o Space), así que arrastrar nunca es la única vía; formatos y error en `aria-describedby`; al terminar se anuncia "Imagen subida" o el error con `aria-live="polite"`.
- **Responsive**: en táctil el texto es "Elige un archivo".
- **Specs**: Fase 2 (vía `ImagePicker`, para la slide y para la opción), Fase 10 (logo, imagen de perfil y temas).

##### `Chip` variante `filter`
- **Para qué**: filtrar por categoría con chips seleccionables. Reemplaza al `FilterChip` de la Fase 10.
- **Anatomía**: `Chip` con borde 1 px `border`, texto y ✓ opcional al seleccionarse, dentro de `Chip.Group`.
- **Variantes**: selección única (`role=radiogroup`) o múltiple (`role=group` con `aria-pressed`).
- **Estados**: normal, hover (borde `primary`), focus-visible, seleccionado (fondo `primary` suave + borde `primary`), disabled.
- **Motion**: borde y fondo en `fast`/`standard`.
- **Accesibilidad**: `Chip.Group` usa `OptionGroup` horizontal; en selección única, ←/→ mueven y seleccionan dentro del grupo con un solo tab stop; el estado también se indica con ✓, no solo con color.
- **Responsive**: la fila hace wrap; "Más categorías" pliega las que sobran.
- **Specs**: Fase 10 (galería de plantillas).

##### `OptionGroup`
- **Para qué**: la primitiva de "elegir entre opciones" (P-177). Resuelve una sola vez el foco, el teclado y cómo se dibuja lo elegido, para que todos los selectores se comporten igual. La usan `AvatarPicker`, `LayoutPicker`, `ColorPicker`, `ThemeCard`, `ResultsModePicker`, `StarRating` y `Chip.Group`; no tiene aspecto propio: cada consumidor pone el suyo.
- **Anatomía**: `OptionGroup.Root` (con nombre visible o `aria-label`), `OptionGroup.Item` (cualquier contenido) y `OptionGroup.Indicator`, que dibuja lo elegido como ✓ en una esquina o borde interior de 2 px, según el consumidor.
- **Variantes y props**: `selection="single" | "multiple"`; `semantics="radio"` (default: `radiogroup`/`radio`) o `"pressed"` (botones con `aria-pressed`, para ítems con acciones hermanas como el "…" de `ThemeCard`); `orientation="horizontal" | "vertical" | "grid"` con `columns` (en `grid`, flechas en 2D; las columnas se leen del layout real); `loop` (default `false`); `selectOnFocus` (default `true` en `single` + `radio`, como un radiogroup nativo; `false` donde elegir tiene un efecto caro, como `LayoutPicker` o `ThemeCard`, que eligen con Enter o Space).
- **Comportamiento**: roving tabindex: un solo tab stop, que cae en el elegido o, si no hay, en el primero. ←/→ (y ↑/↓ en 1D) mueven; en `grid`, las cuatro flechas se mueven por fila y columna; Inicio y Fin van al primero y al último; escribir una letra salta al siguiente cuyo nombre empieza con ella. Los ítems deshabilitados reciben foco (con su motivo en `aria-describedby`) pero no se eligen.
- **Estados** de cada ítem: normal, hover, focus-visible, elegido, elegido con foco, disabled. Lo elegido (✓ o borde interior) y el foco (anillo de la convención, por fuera) se distinguen y pueden verse a la vez.
- **Motion**: el indicador aparece con fade `fast`; ninguna otra propia (cada consumidor agrega la suya).
- **Tokens**: `primary`, `primary-fg`, `surface`, `motion.duration.fast`.
- **Accesibilidad**: `radiogroup` + `radio` con `aria-checked`, o `group` + botones con `aria-pressed`; `aria-orientation` en 1D. Lo elegido se comunica por el rol y por el ✓ o el borde, no solo por color (1.4.1).
- **Responsive**: no cambia; `columns` se recalcula al cambiar el ancho.
- **Specs**: Fases 1, 2, 3, 4, 7 y 10 (a través de sus consumidores).

##### `OtpInput`
- **Para qué**: escribir el código de 6 dígitos de la verificación en dos pasos (P-171, P-172): alta de TOTP, inicio de sesión con 2FA y confirmaciones sensibles.
- **Anatomía**: label visible ("Código de verificación"), 6 casillas de 48 × 56 px en `font-mono` 24 separadas 8 px (con un espacio mayor entre la 3.ª y la 4.ª), pista "6 dígitos de tu app de autenticación" y la línea de error debajo. Es **un solo** `<input>` real de 6 caracteres; las casillas son su dibujo, así que el lector de pantalla, el autocompletado y el pegado ven un único campo.
- **Variantes y tamaños**: `length` (default 6); md y lg (celular); `autoSubmit` (default `true`: avisa con `onComplete` al llegar al 6.º dígito).
- **Comportamiento**: solo entran dígitos; cada dígito avanza el cursor visual a la casilla siguiente y Backspace borra el anterior; ← y → mueven el cursor entre casillas. Pegar el código completo ("123456", "123 456" o "123-456") lo reparte en las 6 casillas y dispara `onComplete`; un pegado con menos dígitos llena desde la casilla actual. `autocomplete="one-time-code"` permite el autocompletado del SMS o del gestor de contraseñas, que también reparte.
- **Estados**: vacío, escribiendo (casilla actual con borde 2 px `primary`), completo, **verificando** (spinner al lado y `aria-busy=true`; el campo no se deshabilita ni pierde el foco, y escribir cancela la verificación), **error** (borde `danger` en las 6 casillas y mensaje "El código no es correcto" o "El código venció"; el foco queda en el campo y el contenido se selecciona para reescribirlo de una), bloqueado por intentos (mensaje con el tiempo de espera; aquí sí `disabled`, con el motivo legible), disabled.
- **Motion**: borde de la casilla actual en `fast`; el error no sacude el campo (sin `transform`): solo cambia el color en `fast`. Con reducción de movimiento: igual, porque no usa `transform`.
- **Tokens**: los de `Input`, `font-mono`, `primary`, `danger`, `radius-md`, `motion.duration.fast`.
- **Accesibilidad**: un solo campo con label, `inputmode="numeric"`, `pattern="[0-9]*"`, `autocomplete="one-time-code"` y `maxlength` igual a `length`; la pista y el error van en `aria-describedby`. El error se anuncia una vez con `role=alert` ("El código no es correcto. Escribe el código nuevo"); "verificando" se anuncia en `aria-live="polite"` solo si tarda más de 1 s. No hay límite de tiempo para escribir más allá de la validez del código, que se dice en la pista (2.2.1).
- **Responsive**: en el celular abre el teclado numérico; en < 360 px las casillas bajan a 40 × 48 px con el texto en 20 (≥ 16 px, sin zoom automático).
- **Specs**: Fase 10 (Mi cuenta, 2FA, P-171 y P-172).

##### `QrCode`
- **Para qué**: mostrar un código QR con su alternativa legible. Lo usan el alta de TOTP de la 2FA (P-171, P-172) y `JoinCodeDisplay`.
- **Anatomía**: el QR en SVG sobre fondo blanco con 4 módulos de margen (para que lo lea cualquier cámara, también en tema oscuro) y, al lado, la **alternativa manual**: en el alta de TOTP, la clave en `font-mono` 16 agrupada de a 4 caracteres ("JBSW Y3DP EHPK 3PXP") con `Button` ghost sm "Copiar clave"; en `JoinCodeDisplay`, el dominio y el código.
- **Variantes y tamaños**: `size` en px (mínimo 160; 220 en el alta de TOTP); `layout="side"` (clave a la derecha) o `"stacked"` (clave debajo); `secret` (oculta la clave tras "Mostrar clave" hasta que se pide, para no exponerla en una pantalla compartida).
- **Estados**: generando (`Skeleton` cuadrado del mismo tamaño), listo, clave oculta o visible, copiada ("Copiar clave" pasa a "Copiada" con ✓ por 2 s), error al generar ("No pudimos generar el código" + "Reintentar"), vencido (en el alta de TOTP: QR atenuado con "Generar otro").
- **Motion**: aparece con fade `fast`; "Copiada" con crossfade `fast`. Sin `transform`.
- **Tokens**: `surface`, `fg`, `font-mono`, `radius-md`, `border`, `motion.duration.fast`; el QR usa negro sobre blanco fijo, no tokens de tema.
- **Accesibilidad**: el QR es `role=img` con texto alternativo que dice para qué es ("Código QR para agregar Tribu a tu app de autenticación"; en la unión, "Código QR para unirse"); la clave manual es el equivalente accesible y se lee de a un carácter. "Copiar clave" anuncia "Clave copiada" en `aria-live="polite"`. Con `secret`, "Mostrar clave" tiene `aria-expanded`.
- **Responsive**: en < 480 px pasa a `stacked` y el QR ocupa hasta el 70 % del ancho; en el celular la clave manual va primero, porque no se puede escanear la propia pantalla.
- **Specs**: Fase 10 (2FA, P-171 y P-172), Fase 1 y Fase 3 (vía `JoinCodeDisplay`).

#### Superficies

##### `Accordion`
- **Para qué**: secciones plegables con encabezado y, si hace falta, un resumen visible cuando están cerradas. Un solo acordeón para métricas, configuración y FAQ.
- **Anatomía**: ítems con encabezado (título, resumen de una línea en `fg-muted`, adorno a la derecha como un número o un `Badge`, chevron) y contenido.
- **Variantes**: `type="single"` (uno abierto por vez; métricas de resultados) o `type="multiple"` (FAQ, Mi cuenta). Aspecto `plain` (separadores `border`; FAQ), `card` (cada ítem en `surface` con `radius-lg`; Mi cuenta) y `metric` (encabezado alto con el número en `font-display` 48 y su etiqueta).
- **Estados**: cerrado, abierto, hover (fondo `surface-sunken` en `fast`), focus-visible, disabled.
- **Motion**: alto con `base`/`standard` y fade `fast` del contenido; el chevron rota 180° con `base`/`standard`. Reemplaza los valores literales del `FaqAccordion` de la Fase 10.1. Con reducción de movimiento: el alto cambia sin animar, el contenido entra con fade ≤ 150 ms y el chevron cambia sin rotar.
- **Tokens**: `surface`, `surface-sunken`, `border`, `fg-muted`, `font-display`, `radius-lg`, `motion.duration.base`, `motion.duration.fast`, `motion.ease.standard`.
- **Accesibilidad**: Radix Accordion: cada encabezado es un `<h3>` con un botón que lleva `aria-expanded` y `aria-controls`; Enter o Space; ↑/↓, Inicio y Fin entre encabezados. El contenido cerrado queda en el HTML con `hidden="until-found"`, así el FAQ es indexable y la búsqueda del navegador lo encuentra y lo abre.
- **Responsive**: ancho del contenedor; en `metric`, el número baja a 32 px y la fila a 96 px en < 768 px.
- **Specs**: Fase 7 (métricas), Fase 8 (FAQ de `/planes`), Fase 10 (Mi cuenta), Fase 10.1 (FAQ, `MobileNav` y `SiteFooter` en móvil).

##### `Carousel`
- **Para qué**: fila horizontal de tarjetas que se recorre con flechas o con swipe.
- **Anatomía**: viewport con scroll-snap, tarjetas, "Anterior" y "Siguiente" (`IconButton`) y paginación opcional ("3 de 8").
- **Variantes**: `peek` (se ve parte de la tarjeta siguiente); el ancho de tarjeta lo da el slot.
- **Estados**: flechas deshabilitadas en los extremos (no hace loop); focus; **actual** (la primera tarjeta completamente visible: `aria-current="true"` y su punto de la paginación activo en `primary`, más ancho, además del "3 de 8"); cargando (`Skeleton` de tarjetas); vacío (sin tarjetas no se renderiza y la pantalla decide si muestra un `EmptyState`).
- **Motion**: desplazamiento de una tarjeta con `slow`/`panel` (reemplaza los ~850 ms del `TemplateCarousel` de la Fase 10.1); flechas con el pop de `IconButton`; con reducción de movimiento, salto sin animar. Nunca avanza solo.
- **Tokens**: `motion.duration.slow`, `motion.ease.panel` y los de `IconButton`.
- **Accesibilidad**: `role=region` con `aria-roledescription="carrusel"` y `aria-label`; cada tarjeta es `role=group` con "3 de 8" y la actual lleva `aria-current="true"`; ←/→ con el foco dentro; al tabular a una tarjeta fuera de la vista, se desplaza para mostrarla (2.4.11). Las flechas son la alternativa al swipe.
- **Responsive**: en < 768 px se ocultan las flechas y queda el scroll con snap y la paginación.
- **Specs**: Fase 10 (Plantillas populares), Fase 10.1 (plantillas en las páginas de función).

##### `InlineNotice`
- **Para qué**: aviso dentro del contenido de una pantalla o de un panel. No flota (eso es `Toast`) ni ocupa el ancho de la página (eso es `Banner`).
- **Anatomía**: ícono, título opcional, texto y acción opcional (`Button` ghost sm o link); × opcional.
- **Variantes**: tono info, success, warning o danger; `dismissible`. Presets: `ResultsLockNotice` (warning con acción) y `A11yNotice` (P-121; ver su ficha).
- **Estados**: visible, cerrándose; la acción con sus propios estados.
- **Motion**: entra con alto `base` + fade `fast` y sale al revés. Con reducción de movimiento: aparece y se va solo con fade ≤ 150 ms, sin animar el alto.
- **Tokens**: fondo suave del tono, borde de 1 px del tono, ícono en el tono, texto `fg`, `radius-md`, `motion.duration.base`, `motion.duration.fast`.
- **Accesibilidad**: si aparece por un cambio de estado, `role=status` (o `role=alert` en danger), anunciado una sola vez; si está desde la carga, sin región viva. El tono se lee por el ícono y el texto, no solo por el color.
- **Responsive**: ancho del contenedor; en < 480 px la acción baja debajo del texto.
- **Specs**: Fase 3 (respuestas en pausa), Fase 2 (resultados bloqueados y aviso de la vista previa), Fase 4.

##### `Banner` y `BannerSlot`
- **Para qué**: franja a todo el ancho, arriba de la página, para una situación que afecta a toda la pantalla. Hay una sola de estado a la vez, más el aviso de entorno si corresponde.
- **Anatomía**: franja de 48 px con ícono, una línea de texto y una acción a la derecha.
- **Variantes**: tono info, warning, danger o neutral. Presets con texto y reglas propias: `ConnectionBanner` (reconexión, prioridad 1), `PlanBanner` (pago vencido, prueba o beneficio por vencer; absorbe el `ExpiryBanner` de la Fase 8.1; prioridad 2, con su orden interno de la Fase 8) y el aviso de entorno de la consola (staging o sombra, Fase 8.2; va en su carril propio y no compite por prioridad).
- **Comportamiento**: el `BannerSlot` del layout tiene dos carriles (P-177). El **carril de entorno** es propio y siempre visible: el aviso de staging o de modo sombra (franja de 32 px, tono warning, sin acción ni ×) nunca se oculta ni cede su lugar a otro banner. El **carril de estado** muestra solo el de mayor prioridad (`ConnectionBanner`, después `PlanBanner`); los demás esperan. `PlanBanner` no se cierra mientras dure la situación; `ConnectionBanner` se va solo al reconectar.
- **Estados**: visible, entrando, saliendo; la acción con sus estados; sin acción para quien no puede actuar (Miembro).
- **Motion**: entra con alto `base` + fade `fast` (el contenido baja con `layoutShift`) y sale con fade `fast` y alto `base`. Con reducción de movimiento: aparece y se va con fade ≤ 150 ms y el contenido se acomoda sin animar.
- **Tokens**: fondo suave del tono, `fg`, `motion.duration.base`, `motion.duration.fast`, `motion.duration.layout`.
- **Accesibilidad**: `role=status` en el carril de estado (el aviso de entorno está desde la carga y no es región viva); va primero en el orden de foco, antes de la navegación; el tono se lee por el ícono y el texto.
- **Responsive**: en < 768 px el texto puede ocupar 2 líneas (alto automático) y la acción pasa a link.
- **Specs**: Fases 1–6 y 12 (conexión), Fases 8 y 10 (plan), Fase 8.2 (entorno).

##### `BlankScreen`
- **Para qué**: tapar la pantalla de la presentación (tecla B) sin que los participantes vean cambios.
- **Anatomía**: preset de `Dialog` `size="fullscreen"`: capa del color `bg` del tema oscuro (o el fondo del tema si ya es oscuro). La pantalla proyectada no muestra texto (P-177): "Presiona B para volver" (14 px `fg-muted`, al centro) y el `IconButton` ghost × (arriba a la derecha) se ven siempre en la vista del presentador y, en la ventana proyectada, solo al mover el mouse o al recibir foco; se van con fade `fast` tras 2 s sin movimiento.
- **Estados**: visible, entrando, saliendo. Mientras está visible, la barra del presentador no aparece aunque se mueva el mouse.
- **Motion**: fade de `layout` (250 ms) al entrar y salir, sin escala. Con reducción de movimiento: fade de 150 ms.
- **Tokens**: `bg` (oscuro), `fg-muted`, `motion.duration.layout`.
- **Accesibilidad**: `role=dialog` con `aria-modal` y `aria-label` "Pantalla en blanco"; el foco va a la ×; B, Esc o × la quitan y el foco vuelve a donde estaba. El texto usa `fg-muted` sin opacidad extra para llegar a 4,5:1.
- **Specs**: Fase 3 (P3.5).

#### Presentación en vivo

##### `JoinCodeDisplay` (variantes)
- **Para qué**: mostrar cómo unirse: dominio, código y QR.
- **Variantes**: `panel` (tarjeta **no interactiva** de 280 px: `QrCode` ≥ 220 px, "tribu.app/join" y el código ≥ 40 px en `font-mono`; al pie, `Button` ghost sm "Copiar link" y, arriba a la derecha, `IconButton` × "Ocultar panel de unión": los dos son hermanos, nunca anidados, con su propio lugar en el orden de foco, "Copiar link" → ×, P-177); `bar` (una línea "Entra en tribu.app/join · 7755 5238" con el chip de participantes, cuando el panel está oculto); `fullscreen` (`Dialog` `fullscreen`: dominio en 32 px, código en `font-mono` 72 px y QR al ~50 % del alto).
- **Estados**: normal; hover y focus solo en "Copiar link" y en la × (la tarjeta no tiene estados propios); código vencido ("El código venció" + "Renovar"; el QR sigue funcionando).
- **Motion**: cambio entre `panel` y `bar` con fade `fast`; el panel se oculta con `layoutShift`. Con reducción de movimiento: el panel se oculta con fade ≤ 150 ms, sin `layoutShift`.
- **Tokens**: `surface`, `radius-lg`, `font-mono`, `font-display`, `fg`, `fg-muted`.
- **Accesibilidad**: en `panel`, la tarjeta es una `region` "Cómo unirse"; el código se lee dígito por dígito ("Código 7 7 5 5 5 2 3 8"); el QR tiene `alt` "Código QR para unirse"; la acción de copiar avisa con `Toast` "Link copiado".
- **Responsive**: en coordenadas de diseño de la slide (convención de proyección); el código nunca baja de 40 px de diseño en `panel`.
- **Specs**: Fase 1, Fase 3 (P3.1 y P3.6), Fase 4 (lobby), Fase 12 (en vivo).

##### `CountdownRing` (tamaños)
- **Tamaños**: `lg` 96 px (presentador: mm:ss al centro; con hover o foco aparece una × para cancelar) y `compact` 40 px (celular: solo mm:ss, sin cancelar).
- **Estados**: corriendo, `warning` (5 s o menos: color `warning` y número en 600), terminado (ícono de cierre con pop y se va con fade `fast` a los 2 s), cancelado.
- **Motion**: el anillo se vacía de forma continua; al terminar, el ícono hace pop con `base`/`bounce`. Con reducción de movimiento: el anillo avanza a saltos de 1 s y el ícono aparece con fade ≤ 150 ms.
- **Tokens**: `primary`, `warning`, `surface`, `font-mono`, `motion.duration.base`, `motion.ease.bounce`, `motion.duration.fast`.
- **Accesibilidad**: `role=timer` sin anuncio por segundo; se anuncia solo a los 10 s, a los 5 s y al terminar ("Se cerraron las respuestas"). La × tiene `aria-label` "Cancelar cuenta regresiva" (equivale a la tecla 0).
- **Specs**: Fase 3 (P3.4 y P3.9), Fase 4 (lectura y respuesta del quiz).

##### `ResponseStatusCard`
- **Para qué**: decirle al presentador cuántos respondieron o se unieron.
- **Anatomía**: superficie `surface` con `radius-lg` y `shadow-panel`: texto de estado, `OdometerNumber` y `ProgressBar`.
- **Variantes**: `waiting` ("Esperando respuestas"), `responses` ("N de M respondieron" con barra), `joined` ("N unidos", sin barra), `complete` ("¡Respondieron todos!" con `PopIn`). Tamaños md (dentro del panel de unión) y sm (junto a la barra de unión).
- **Estados**: los de las variantes; **sin conexión** (el número queda en el último valor, con ícono de nube tachada y el texto "Sin conexión"; al reconectar se actualiza desde el snapshot); **error** al cargar el conteo ("—" en lugar del número, sin barra).
- **Motion**: cambio de texto con crossfade `fast`; número con `OdometerNumber`; barra con `ProgressBar`. Con reducción de movimiento: número y barra saltan al valor final y "¡Respondieron todos!" aparece con fade ≤ 150 ms, sin `PopIn`.
- **Tokens**: `surface`, `shadow-panel`, `radius-lg`, `primary`, `fg-muted`, `motion.duration.moderate`, `motion.spring.pop`.
- **Accesibilidad**: `role=status` con anuncios espaciados: como máximo uno cada 5 s, nunca uno por respuesta; el valor accesible del número es el final (DS-06).
- **Responsive**: en coordenadas de diseño de la slide (convención de proyección), no con breakpoints CSS: `md` dentro del panel de unión y `sm` junto a la barra de unión, al mismo tamaño relativo en cualquier ventana; el texto nunca baja de 24 px de diseño (≈ 2,5 % del alto).
- **Specs**: Fase 3 (la define), Fases 2, 4, 5 y 6 (la usan).

#### Participante (celular)

##### `AvatarPicker`
- **Para qué**: elegir un avatar del catálogo.
- **Anatomía**: grilla de avatares de 56 px, dentro de un `Sheet`.
- **Variantes**: 4 columnas a 375 px y 6 desde 480 px.
- **Estados**: normal, hover, focus-visible, seleccionado (borde interior de 2 px `primary` y ✓, distinto del anillo de foco); cargando el catálogo (`Skeleton` de 12 círculos); error del catálogo ("No pudimos cargar los avatares" + "Reintentar"; se puede seguir con el avatar por defecto).
- **Motion**: el anillo aparece en `fast`; el avatar elegido hace un pop 1→1,15→1 con `bounce`. Con reducción de movimiento: sin pop; el borde y el ✓ aparecen con fade ≤ 150 ms.
- **Tokens**: `primary`, `surface`, `radius-pill`, `motion.duration.fast`, `motion.ease.bounce`.
- **Accesibilidad**: `OptionGroup` `grid` (`role=radiogroup`) con un solo tab stop; flechas en las 4 direcciones; Enter o Space eligen; cada opción con el nombre del avatar.
- **Responsive**: el `Sheet` ocupa hasta el 80 % del alto con scroll propio.
- **Specs**: Fase 1.

##### `ReactionPicker`
- **Para qué**: enviar una reacción desde el celular.
- **Anatomía**: botón flotante de 52 px (`radius-pill`, `shadow-pop`); si hay más de una reacción habilitada, abre un `Popover` arriba con una fila de botones de 44 px. Lo que se ve en la pantalla del presentador es `ReactionBurst`.
- **Estados**: normal, presionado (opacidad 0,6, P-28), abierto, disabled durante 1 s después de un 429 (con `Tooltip` "Espera un momento").
- **Motion**: al enviar, pop del ícono 1→1,15→1 con `bounce` en `base`; el popover, como `Popover`. Con reducción de movimiento: sin pop; el envío se confirma con un fade ≤ 150 ms del ícono.
- **Tokens**: `surface`, `shadow-pop`, `radius-pill`, `motion.duration.base`, `motion.ease.bounce`.
- **Accesibilidad**: con una reacción, `aria-label` "Enviar reacción: {nombre}"; con varias, "Reacciones" con `aria-haspopup` y `aria-expanded`, y las opciones como botones con nombre; Esc cierra. No anuncia cada envío.
- **Responsive**: fijo abajo a la derecha a 16 px, respetando el área segura; el contenido deja espacio abajo para que nunca tape "Enviar".
- **Specs**: Fase 3 (P3.9).

##### `VoteButton`
- **Para qué**: votar o quitar el voto de una pregunta o una respuesta.
- **Anatomía**: ícono propio (pulgar en preguntas de la audiencia, corazón en respuestas abiertas; no son emojis del sistema, para que se vean igual en todos los dispositivos) y el conteo con `OdometerNumber`.
- **Variantes**: `icon="thumb" | "heart"`.
- **Estados**: normal, hover, focus-visible, activo (`aria-pressed=true`, ícono relleno en `primary`), disabled sin conexión, pendiente (cambia al instante; si el servidor rechaza, vuelve atrás y muestra un `Toast`).
- **Motion**: color en `fast`; pop del ícono 1→1,15→1 con `bounce`; número con `OdometerNumber`. Con reducción de movimiento: sin pop y el conteo cambia sin odómetro.
- **Tokens**: `primary`, `fg-muted`, `motion.duration.fast`, `motion.ease.bounce`, `motion.duration.moderate`.
- **Accesibilidad**: `button` con `aria-pressed` y nombre fijo ("Votar «{inicio del texto}»"); el conteo va en `aria-describedby`; área de 44 px.
- **Specs**: Fase 5 (corazón), Fase 6 (pulgar).

##### `SortableList`
- **Para qué**: ordenar una lista arrastrando, con botones o con el teclado.
- **Anatomía**: filas con el número de posición, un asa, el contenido, ↑ y ↓ (`IconButton` de 48 px) y × opcional para quitar; zona vacía con borde punteado y texto de ayuda.
- **Estados**: normal, focus, tomada (con teclado), arrastrando (`shadow-pop` y escala 1,02), soltando, disabled; ↑ deshabilitado en la primera fila y ↓ en la última.
- **Motion**: el resto se reacomoda con `listReorder` (`reorder`); al soltar, la fila se asienta con `base`/`decelerate`. Con reducción de movimiento: la fila no escala, las demás saltan a su lugar y al soltar no hay asentamiento.
- **Tokens**: `surface`, `shadow-pop`, `border`, `radius-xl`, `motion.duration.reorder`, `motion.duration.base`, `motion.ease.decelerate`.
- **Accesibilidad**: dnd-kit con sensor de teclado: Space toma, ↑/↓ mueven, Space suelta y Esc cancela. Los botones ↑ y ↓ son la alternativa sin arrastre. Anuncios `aria-live`: "Tomaste Calidad, posición 2 de 4", "Calidad, posición 3 de 4", "Soltaste Calidad en la posición 3 de 4", "Se canceló".
- **Responsive**: en táctil el arrastre empieza al mantener 150 ms; un toque más corto sigue haciendo scroll.
- **Specs**: Fase 6 (ranking en el celular).

#### Editor y app

##### `SlideRail` con `layout="grid"`
- **Para qué**: vista de grilla de las slides del editor. Reemplaza al `SlideGrid` de la Fase 2: es el mismo componente, con el mismo dnd-kit, la misma selección y el mismo menú contextual.
- **Anatomía**: grilla de `SlideThumbnail` con columnas que se ajustan a un mínimo de 160 px.
- **Estados**: los del riel (normal, hover, focus, seleccionada, arrastrando).
- **Accesibilidad**: flechas en las 4 direcciones para moverse; Space + flechas para reordenar; el menú contextual ofrece "Mover antes" y "Mover después" como alternativa al arrastre.
- **Specs**: Fase 2.

##### `DevicePreview`
- **Para qué**: mostrar la experiencia del participante (o del producto) dentro de un marco de dispositivo.
- **Anatomía**: marco de celular (390 × 844) o de laptop (16:10) que se escala para entrar en su contenedor, con el contenido montado adentro (`ParticipantShell` o `SlideCanvas`).
- **Variantes**: `device="phone" | "laptop"`; `mode="interactive"` (vista previa del editor: se puede votar y nada se guarda), `"demo"` (loop con datos guionados para el onboarding y el marketing; reemplaza a `DeviceMockup`) y `"static"`.
- **Estados**: cargando (`Skeleton` dentro del marco), en pausa (demo fuera de pantalla), estado final estático (con reducción de movimiento), error al montar el contenido ("No pudimos cargar la vista previa" + "Reintentar" dentro del marco), sin conexión en `interactive` (`ConnectionBanner` dentro del marco).
- **Motion**: la escala no se anima; el contenido usa los presets de los componentes que monta.
- **Tokens**: `surface`, `border`, `shadow-panel`, `radius-xl`.
- **Accesibilidad**: el marco es decorativo (`aria-hidden`). En `interactive`, el contenido es accesible dentro de una región "Vista previa del participante". En `demo`, el contenido es `aria-hidden`, lleva una descripción en texto y un botón de pausa visible (WCAG 2.2.2).
- **Responsive**: escala con `ResizeObserver` sin scroll interno; en < 768 px el marketing usa `phone`.
- **Specs**: Fase 2 (P2.16), Fase 10 (onboarding), Fase 10.1 (héroe de funciones).

##### `SidebarNav`
- **Para qué**: navegación lateral de la app y de la configuración.
- **Anatomía**: `SidebarNav.Root` (`<nav>`), `SidebarNav.Group` (rótulo opcional) y `SidebarNav.Item` (ícono de 20 px, texto y adorno a la derecha: `PaidFeatureBadge` o contador). Los ítems secundarios van sin ícono. `SidebarNav.Header` (marca o selector de espacio) y `SidebarNav.Footer` (cuenta y ayuda) quedan fijos; la zona de grupos tiene **scroll propio**, con una sombra de borde cuando hay más contenido arriba o abajo, y el ítem enfocado se desplaza a la vista. Tope documentado: hasta 4 grupos y 12 ítems de primer nivel; más que eso obliga a reagrupar.
- **Variantes**: `expanded` (264 px), `rail` (72 px, solo íconos con `Tooltip`) y `drawer` (cajón lateral sobre `Sheet`).
- **Estados**: normal, hover (fondo `surface-sunken` en `fast`), focus-visible, seleccionado (barra vertical de 2 × 16 px en `primary`, texto en 600, `aria-current="page"`), disabled; vacío (un grupo sin ítems habilitados para el rol no se renderiza; si no queda ninguno, solo encabezado y pie).
- **Motion**: el indicador de seleccionado se desliza con `layoutShift`; el paso a riel anima el ancho con `base`/`standard` y los textos con fade `fast`. Con reducción de movimiento: el indicador salta sin deslizarse y el ancho cambia sin animar.
- **Tokens**: `surface`, `surface-sunken`, `primary`, `fg`, `fg-muted`, `motion.duration.layout`, `motion.duration.base`, `motion.duration.fast`.
- **Accesibilidad**: `<nav aria-label>` con una lista de links (Tab recorre los ítems); en `rail`, cada ítem tiene `aria-label` y `Tooltip`; el `drawer` atrapa el foco y se cierra con Esc, al tocar afuera o al navegar.
- **Responsive**: ≥ 1024 px `expanded`, de 768 a 1023 px `rail`, < 768 px `drawer`.
- **Specs**: Fase 10 (shell y configuración); los layouts de configuración de las Fases 8 y 9 lo heredan.

##### `FolderTree`
- **Para qué**: navegar carpetas y elegir una como destino ("Mover a…").
- **Anatomía**: filas con 24 px de sangría por nivel, chevron, ícono de carpeta, nombre y chip opcional ("Ubicación actual").
- **Estados**: normal, hover, focus, seleccionada (fondo `primary` suave), expandida o colapsada, disabled (con el motivo en `Tooltip`), cargando hijos (`Skeleton` de filas), error al cargar hijos (fila "No pudimos cargar las carpetas" con "Reintentar", dentro del nivel), vacío (raíz sin carpetas: "Todavía no hay carpetas"; una carpeta sin hijos no muestra chevron).
- **Motion**: el alto se expande con `base`; el chevron rota 90° con `base`/`standard`. Con reducción de movimiento: el alto cambia sin animar y el chevron sin rotar.
- **Tokens**: `primary`, `surface-sunken`, `fg-muted`, `motion.duration.base`, `motion.ease.standard`.
- **Accesibilidad**: `role=tree` con `treeitem` (`aria-level`, `aria-expanded`, `aria-selected`, `aria-disabled`); un solo tab stop; ↑/↓ se mueven, → expande o baja al primer hijo, ← colapsa o sube al padre, Inicio/Fin, y escribir salta por nombre; Enter elige. Una fila deshabilitada recibe foco pero no se puede elegir y se lee su motivo.
- **Responsive**: scroll propio hasta 360 px; filas de 44 px en táctil.
- **Specs**: Fase 10.

##### `ThemeCard`
- **Para qué**: elegir el tema de la presentación.
- **Anatomía**: tarjeta de 128 × 92 px con `radius-md`, el fondo del tema, el nombre, el logo si tiene y un mini gráfico de 3 barras con colores de su paleta; "…" aparece con hover o foco en los temas propios.
- **Estados**: normal, hover (`shadow-panel` en `fast`), focus-visible, seleccionada (`aria-pressed=true`, anillo interior de 4 px en `surface` y borde 2 px `primary`), disabled, cargando (`Skeleton`), error de miniatura (fondo `surface-sunken` con el nombre y un ícono de imagen rota; el tema se puede elegir igual), error al cargar la lista (`InlineNotice` danger + "Reintentar" en el panel).
- **Motion**: elevación en `fast`; al aplicar el tema, `colorShift`.
- **Tokens**: `surface`, `primary`, `shadow-panel`, `radius-md`, `motion.duration.fast`.
- **Accesibilidad**: `button` con `aria-pressed` y nombre "Tema {nombre}", dentro de un `OptionGroup` `grid` con `semantics="pressed"` y `selectOnFocus` apagado (un solo tab stop para las tarjetas); la grilla tiene nombre; el botón "…" es hermano de la tarjeta (nunca anidado) y tiene su propio lugar en el orden de foco.
- **Responsive**: 2 columnas en el `SidePanel`; 3 o 4 en pantallas más anchas.
- **Specs**: Fase 10 (panel Temas).

#### Planes

##### `PlanCard`
- **Para qué**: presentar un plan con su precio y sus diferenciales.
- **Anatomía**: nombre, frase de una línea, precio por licencia por mes en `font-display` 40 con `OdometerNumber`, leyenda de impuestos, `Badge` opcional ("Estás probando Completo"), CTA a todo el ancho y lista de 4 a 6 diferenciales con ✓.
- **Variantes**: `default`; `featured` (borde 2 px `primary` y fondo `primary` suave); `current` (CTA deshabilitado "Tu plan"); `compact` (onboarding: sin lista larga). Sin precio vigente muestra "Consultar".
- **Estados**: hover (elevación `shadow-panel`), focus en el CTA, cargando (`Skeleton`), CTA en carga.
- **Motion**: precio con `OdometerNumber` al cambiar línea o período; elevación en `fast`.
- **Tokens**: `surface`, `border`, `primary`, `font-display`, `radius-lg`, `shadow-panel`, `motion.duration.moderate`.
- **Accesibilidad**: `article` con `aria-labelledby` al nombre; el precio tiene un texto accesible completo ("12.000 pesos por licencia por mes, más impuestos"); los diferenciales son una lista y el ✓ es decorativo.
- **Responsive**: en fila de hasta 3 con el mismo alto; en < 1024 px se apilan y la destacada va primero.
- **Specs**: Fase 8 (`/planes`), Fase 10 (onboarding, paso 2).

##### `UpsellContent` y preset `UpgradeDialog`
- **Para qué**: un solo contenido para explicar una función paga (P-177; nombres anteriores en [[#Alias de componentes en las specs]]). Se monta como sección entera cuando toda la sección es paga (`EmptyState` no alcanza porque no tiene badge de plan ni beneficios), dentro de una pestaña, o en el `UpgradeDialog` cuando alguien usa una función paga o la API responde 402.
- **Anatomía**: ilustración propia, `PaidFeatureBadge` `labeled` con el plan mínimo, título "{Función} es parte de {plan}", hasta 3 beneficios con ícono y "Ver planes" (primary, a `/planes?from={featureKey}`).
- **Variantes**: `container="page"` (dos columnas: ilustración | contenido), `"inline"` (dentro de una pestaña o un panel, ilustración chica arriba) y `"dialog"`, que monta el preset `UpgradeDialog`: `Dialog` de 520 px con ilustración chica, una frase de valor en lugar de la lista de beneficios y, al pie, "Ahora no" (ghost) y "Ver planes". `requiredPlan` nulable: sin plan que incluya la función, título "No disponible en tu plan", sin badge ni "Ver planes"; en `dialog`, un solo botón "Entendido".
- **Estados**: cargando el plan mínimo (`Skeleton` del badge y del título; "Ver planes" visible y habilitado, lleva a `/planes` sin `from` hasta que cargue), con plan, sin plan (`requiredPlan` nulo), error al consultar `EntitlementPolicy` ("Esta función es parte de un plan pago" con "Ver planes", sin badge; nunca impide cerrar), y "Ver planes" con los estados de `Button`.
- **Motion**: `page` e `inline` entran con fade `slow`/`decelerate`, como `EmptyState`; `dialog`, la del `Dialog`. Con reducción de movimiento: fade ≤ 150 ms y el `Dialog` sin escala.
- **Tokens**: `surface`, `fg`, `fg-muted`, `primary`, `motion.duration.slow`, `motion.ease.decelerate` y, en `dialog`, los de `Dialog`.
- **Accesibilidad**: `page` e `inline` son una región con encabezado; la ilustración es decorativa (`alt=""`). En el `UpgradeDialog`, los de `Dialog`: el foco inicial va al título y, al cerrar, vuelve al control que lo abrió.
- **Responsive**: en < 768 px, `page` pasa a una columna con la ilustración arriba y más chica, y el `UpgradeDialog` a `fullscreen`, como todo `Dialog`.
- **Specs**: Fase 8 (piezas 3 y 4 del patrón de función paga), Fase 10 (Plantillas del equipo, pestaña "Del equipo") y toda fase con funciones pagas (2, 3, 7, 10).

##### `PaidFeatureBadge`
- **Para qué**: marcar un control pago sin deshabilitarlo, para que siga descubrible. Reemplaza al `UpgradeBadge` de la Fase 2.
- **Anatomía**: estrella de 12 o 16 px en `primary`; con etiqueta, estrella + nombre del plan dentro de un `Badge` de plan.
- **Variantes**: `icon` (junto al control) y `labeled` (títulos de sección, `UpsellContent`).
- **Estados**: solo se renderiza cuando falta la feature; el hover o el foco del control muestran el `Tooltip` "Función de {plan}".
- **Motion**: ninguna propia.
- **Tokens**: `primary`, los de `Badge`.
- **Accesibilidad**: la estrella es `aria-hidden` y se suma al nombre del control un texto "(función de {plan})"; el control nunca lleva `disabled` y, al usarse, abre el `UpgradeDialog`.
- **Specs**: Fases 2, 3, 7, 8 y 10.

#### Decisiones P-102 a P-128 (27-nov)

Componentes que piden las decisiones de Gabriel sobre el relevamiento detallado (ver [[Indice]], P-102 a P-128). Lo que es de una sola pantalla (unión, final del quiz, banner de resultados) va en su spec; acá queda solo lo transversal. Valen las convenciones comunes de las fichas de arriba.

| Componente | Grupo | Decisión | Specs |
|---|---|---|---|
| `NumberInput` (con `steppers`; absorbe `QuantityStepper`) | Base | P-114, P-177 | 2, 3, 4, 6, 8 |
| `StarRating` | Base | P-128 | 3, 4, 7 |
| `UndoRedoButtons` + preset `UndoToast` | Editor y app | P-115 | 2, 5, 10 |
| `ImagePicker` | Editor y app | P-117 | 2, 10 |
| `ImageCropper` | Editor y app | P-117 | 2, 10 |
| `LayoutPicker` | Editor y app | P-117 | 2 |
| `ResultsModePicker` | Editor y app | P-110 | 2, 3 |
| `A11yNotice` (preset de `InlineNotice`) | Editor y app | P-121 | 2, 10 |
| `HelpMenu`, `ShortcutsDialog` | Editor y app | P-119, P-177 | 2, 3, 10 |
| `ParticipantViewPanel` | Presentación en vivo | P-109 | 3 |

##### `NumberInput`
- **Para qué**: la regla única de los campos numéricos con rango (P-114): un valor fuera de rango no se rechaza ni se ajusta en silencio, se ajusta al salir del campo y se explica. La usan el tiempo del quiz (5 a 300 s), "Máximo de selecciones" (P-113), los límites de la escala, las licencias y cualquier campo numérico nuevo. Con `steppers` cubre también el entero con − y + (P-177): una sola pieza para todo entero con rango.
- **Anatomía**: `Input` con `inputmode="numeric"` (o `decimal`), sufijo opcional ("s", "%"), y debajo una línea de ayuda en `font-body` 12 `fg-muted` que solo aparece después de un ajuste.
- **Variantes y tamaños**: sm y md como `Input`; `integer` (default) o `decimal` con `precision`; `step` opcional (por ejemplo, de a 5 s en la cuenta regresiva "Personalizado" de 5 a 600 s, P-108); `allowEmpty` (para "sin límite", con placeholder "Sin límite"); `steppers`: `IconButton` − · campo centrado con cifras tabulares · `IconButton` +, sufijo opcional ("licencias"); − se deshabilita en el mínimo y + en el máximo; md, y lg en celular.
- **Comportamiento**:
  - Mientras se escribe no se ajusta nada (escribir "10" con mínimo 5 no salta a 5 después del "1").
  - Al salir del campo o con Enter: por encima del máximo queda el máximo y aparece "El máximo es {max}{sufijo}"; por debajo del mínimo, "El mínimo es {min}{sufijo}"; un decimal en un campo entero se redondea ("Solo números enteros"); fuera del paso, al múltiplo más cercano ("Se ajusta de a {step}").
  - Vacío sin `allowEmpty`: vuelve al último valor válido, con la ayuda "Escribe un número entre {min} y {max}".
  - Solo entran dígitos, el separador decimal del idioma y el signo si `min` < 0; pegar "1.000" o "300 s" se normaliza.
  - El valor se emite una sola vez, ya ajustado. La ayuda se va al volver a editar el campo o a los 8 s, lo que pase después de que la persona la vea (no se va mientras el campo tiene foco).
  - ↑/↓ suman o restan `step` sin pasarse del rango (ahí no hay ajuste ni ayuda).
- **Estados**: default, hover, focus-visible, ajustado (borde 2 px `warning` en `fast` durante 1,5 s + ayuda visible), disabled, readonly, error (solo para errores del servidor, no por rango); con `steppers`, **recotizando** (cuando un precio depende del valor: el campo y los botones siguen habilitados y enfocables, el contenedor tiene `aria-busy=true` y el total muestra un spinner con "Actualizando precio…"; solo el botón de pago del diálogo espera).
- **Motion**: la ayuda entra con alto `base` + fade `fast`; al escribir, el número no se anima; con `steppers`, − y + lo cambian con `OdometerNumber` y los botones tienen el pop de `IconButton`. Con reducción de movimiento: la ayuda aparece con fade ≤ 150 ms sin animar el alto, el número cambia sin odómetro y los botones sin pop.
- **Tokens**: los de `Input` e `IconButton`, `fg-muted`, `warning`, `motion.duration.fast`, `motion.duration.base`, `motion.duration.moderate`.
- **Accesibilidad**: `role=spinbutton` con `aria-valuemin/max/now`; el rango se dice antes de escribir con una pista en `aria-describedby` ("Entre 5 y 300 segundos"); la ayuda del ajuste se asocia por `aria-describedby` y se anuncia una vez en una región `aria-live="polite"` ("Se ajustó a 300. El máximo es 300 segundos"). El ajuste no se comunica solo con color (3.3.1, 1.4.1). Con `steppers`, Re Pág/Av Pág suman o restan 10 pasos, Inicio/Fin van a los extremos y los botones tienen `aria-label` ("Quitar una licencia", "Agregar una licencia") y `aria-controls`, con 44 px en táctil. El tamaño de texto ≥ 16 px en celular evita el zoom automático.
- **Responsive**: ancho por el contenido esperado (mínimo 88 px); en < 480 px, ancho completo.
- **Specs**: Fase 2 (P2.9, máximo de selecciones, límites de P-116), Fase 3 (cuenta regresiva personalizada, P-108), Fase 4 (tiempo del quiz), Fase 6 (rango de la escala), Fase 8 (comprar licencias, con `steppers`).

##### `StarRating`
- **Para qué**: calificar de 1 a 5 estrellas (P-128: el participante califica la presentación al terminar; el presentador ve el promedio en Resultados).
- **Anatomía**: pregunta como `legend` ("¿Qué te pareció?"), 5 estrellas de 40 px (44 px de área de toque), y debajo la etiqueta del valor elegido ("4 de 5 · Muy buena"). Modo `readonly`: estrellas de 16 px con media estrella y el número ("4,3 de 5 · 28 calificaciones").
- **Variantes y tamaños**: `input` (celular, lg) y `readonly` (sm, Resultados).
- **Estados**: sin valor (ninguna marcada, la calificación es opcional), hover o foco (vista previa hasta esa estrella, sin cambiar el valor), elegida, enviando, enviada (se reemplaza por `SubmitConfirmation` "¡Gracias!"), disabled.
- **Motion**: al elegir, la estrella hace el pop de `IconButton` (`base`/`bounce`) y las anteriores se rellenan con fade `fast` escalonado 40 ms; con reducción de movimiento, solo el relleno.
- **Tokens**: `primary` (relleno), `fg-muted` (contorno de la vacía, ≥ 3:1 sobre `surface`, WCAG 1.4.11), `surface`, `motion.duration.fast`, `motion.duration.base`, `motion.ease.bounce`.
- **Accesibilidad**: `fieldset` + `OptionGroup` horizontal (`radiogroup` de 5 `radio` nativos visualmente ocultos); un solo tab stop; ←/→ (y ↑/↓) cambian el valor; Space o Enter confirman; cada radio se lee "3 de 5 estrellas, Buena". El valor no se comunica solo por el relleno: la etiqueta de texto lo repite. En `readonly` es una imagen con `role=img` y `aria-label` "4,3 de 5 estrellas, 28 calificaciones".
- **Responsive**: las 5 estrellas siempre en una fila; en < 360 px bajan a 36 px con el área de toque en 44 px.
- **Specs**: Fase 3 y Fase 4 (pantalla final del celular), Fase 7 (promedio en Resultados).

##### `UndoRedoButtons` y `UndoToast`
- **Para qué**: el historial global de deshacer y rehacer del editor (P-115). El historial y los comandos son del editor (`apps/web`, patrón Command); el DS define cómo se muestran y se anuncian.
- **Anatomía**: dos `IconButton` ghost, visibles en los tres layouts del editor y con cualquier puntero (P-176; dónde van: ver **Responsive**): "Deshacer" (flecha curva a la izquierda) y "Rehacer". Su `Tooltip` dice la acción y el atajo con `Kbd`: "Deshacer: Borrar opción «Rojo»" + `Kbd keys={["mod","Z"]}`; "Rehacer" + `Kbd keys={["mod","shift","Z"]}`. El preset `UndoToast` es un `Toast` con texto "Se borró la opción «Rojo»" y la acción "Deshacer".
- **Variantes**: `UndoRedoButtons` tiene tamaño sm (32 × 32 px), que pasa a 44 × 44 px con `pointer: coarse` y siempre en el layout móvil. El mismo estado (habilitado y nombre de la acción) alimenta los ítems "Deshacer «acción»" y "Rehacer «acción»" del ⋯ superior del layout móvil. `UndoToast` aparece en acciones destructivas sin confirmación (borrar opción, borrar slide sin resultados, ocultar palabra en la Fase 5, mover o eliminar una presentación en la biblioteca de la Fase 10). **Acciones masivas** (P-176: "Aplicar a todas", mover o mandar a la papelera varias presentaciones de la biblioteca): `UndoToast` de **15 s** con el conteo en el texto ("Se movieron 8 presentaciones a «Clases»") si se pueden deshacer, o `ConfirmDialog` con el conteo ("Eliminar 8 presentaciones para siempre") si no.
- **Comportamiento**: ⌘Z / Ctrl+Z deshace y ⌘⇧Z / Ctrl+Shift+Z rehace (en Windows y Linux también Ctrl+Y). Con el foco dentro de un campo de texto, el atajo deshace el tipeo de ese campo (nativo); al salir del campo, el tipeo entra al historial como un solo paso. La acción "Deshacer" del `Toast` hace lo mismo que ⌘Z sobre esa acción.
- **Estados**: los dos botones deshabilitados con el historial vacío (Deshacer) o sin pasos para rehacer (Rehacer), con `aria-disabled` y el `Tooltip` "Nada para deshacer"; hover, focus-visible, active; durante el guardado no se bloquean.
- **Motion**: el `IconButton` hace su pop al activarse con el botón o con el atajo (así se ve qué pasó); el `UndoToast` es el `Toast` normal. El elemento afectado en el canvas o en el riel recibe el foco y se destaca con un fondo `primary` suave que se va en `slow`. Con reducción de movimiento: el `IconButton` no hace pop y el destacado se va sin fade.
- **Tokens**: los de `IconButton`, `Tooltip`, `Kbd` y `Toast`, `primary`, `motion.duration.slow`.
- **Accesibilidad**: los dos botones declaran `aria-keyshortcuts` ("Meta+Z Control+Z", "Meta+Shift+Z Control+Shift+Z"). Cada deshacer o rehacer se anuncia una vez en una región `aria-live="polite"` del editor: "Se deshizo: Borrar opción «Rojo»" / "Se rehizo: …". El `UndoToast` no roba el foco; su acción es alcanzable con Tab y ⌘Z cubre el mismo caso, así que el tiempo de 5 s (15 s en acciones masivas) no es una barrera (2.2.1). El foco, después de deshacer, va al elemento restaurado; si ya no existe, a la slide.
- **Responsive**: el editor funciona en todos los anchos (P-118) y **no existe** un aviso de "usa una pantalla más grande". Ubicación en los tres layouts de la Fase 2 (P2.22):
  - **Completo (≥ 960 px)**: **visibles** en la barra superior, a la derecha del `AutosaveIndicator` `full` (P-176, resuelve P2.21); además, ⌘Z / ⌘⇧Z (Ctrl+Z, Ctrl+Shift+Z o Ctrl+Y), la acción del `UndoToast` y el `ShortcutsDialog`, que lista los dos comandos.
  - **Compacto (600 a 959 px)**: en la barra superior, a la derecha del `AutosaveIndicator` `compact` y antes del ⚙ (P2.24).
  - **Móvil (≤ 599 px)**: en el encabezado de la pantalla de edición, a la derecha, a 44 × 44 px (P2.25d); en la lista de slides, como los dos primeros ítems del ⋯ superior (P2.25e). Si la acción deshecha es de otra slide, la pantalla de edición cambia a esa slide antes de restaurarla. El `UndoToast` se ubica sobre la barra inferior flotante, sin taparla.
  - Al cambiar de layout (girar la tablet o redimensionar), el historial se conserva: vive por encima de los shells del editor.
- **Specs**: Fase 2 (barra superior del editor, F2-101), Fase 5 (ocultar palabra), Fase 10 (biblioteca y acciones masivas).

##### `ImagePicker`
- **Para qué**: elegir la imagen de una slide o de una opción (P-117): subir, buscar en un banco de fotos, ilustraciones o GIFs.
- **Anatomía**: `Dialog` lg con título "Agregar imagen", `SegmentedTabs` "Subir · Fotos · Ilustraciones · GIFs", y el contenido de la pestaña. "Subir" usa `FileDropzone` `panel` (formatos PNG, JPG, GIF, SVG, WebP, AVIF y HEIC/HEIF; máximo 15 MB, P-116). "Fotos", "Ilustraciones" y "GIFs" tienen `Input` `search` arriba, chips de sugerencias y una grilla de miniaturas (4 columnas en el diálogo, 2 en el panel) con scroll infinito; cada miniatura muestra la atribución del autor al hover o foco y el pie dice el proveedor. Al elegir, la imagen se aplica, el diálogo se cierra y se abre la `FloatingToolbar` de la imagen (Layout, Recortar, Cambiar, Texto alternativo, Borrar).
- **Variantes**: `dialog` (default) y `panel` (subpanel del `SidePanel` del editor, con "←" para volver, como la referencia); `target="slide" | "option"` (la imagen por opción no tiene layout; es la única vía para elegirla, P-177).
- **Estados**: pestaña vacía antes de buscar (sugerencias), buscando (`Skeleton` de miniaturas), resultados, sin resultados (`EmptyState` "No encontramos imágenes para «{búsqueda}»"), error del proveedor ("No pudimos cargar las imágenes" + "Reintentar"), subiendo (`ProgressBar`), error de subida (413 "La imagen supera 15 MB", 415 "Ese formato no está permitido"), función paga con `PaidFeatureBadge` si el plan la limita.
- **Motion**: el cambio de pestaña es el de `SegmentedTabs` y el contenido entra con fade `fast`; las miniaturas aparecen con fade `fast` al cargar, sin escalonar. Los GIFs no se reproducen en la grilla: muestran el primer cuadro y se animan con hover o foco; con reducción de movimiento, nunca.
- **Tokens**: los de `Dialog`, `SegmentedTabs`, `FileDropzone`, `Input`; `surface-sunken` (fondo de miniatura), `radius-md`, `fg-muted` (atribución), `motion.duration.fast`.
- **Accesibilidad**: la grilla es un `listbox` con un solo tab stop y flechas en las 4 direcciones; Enter elige. Cada miniatura se lee con el texto alternativo del proveedor y el autor ("Estantería con libros, foto de {autor}"). La búsqueda espera 300 ms sin tipeo y anuncia "{N} resultados" en `aria-live="polite"`. El texto alternativo se precarga desde el proveedor y se puede editar; al subir, queda vacío y se muestra el `A11yNotice` de falta de texto alternativo. Los GIFs se pueden pausar (WCAG 2.2.2). El scroll infinito tiene además un botón "Cargar más" para teclado.
- **Responsive**: en < 768 px el `Dialog` pasa a `fullscreen` y la grilla a 2 columnas.
- **Specs**: Fase 2 (panel Diseño e imagen por opción, R2.8), Fase 10 (editor de temas: imagen de fondo, solo "Subir" y "Fotos").

##### `ImageCropper`
- **Para qué**: recortar la imagen elegida dentro del área que le da el layout.
- **Anatomía**: `Dialog` md con la imagen, un marco de recorte con 4 manijas en las esquinas y la zona de afuera oscurecida, `Slider` de zoom (100 a 400 %), proporciones ("Libre", "Del layout", 16:9, 4:3, 1:1) como `Chip.Group` `filter`, campos numéricos X, Y, ancho y alto (`NumberInput`, en %), "Restablecer", "Cancelar" y "Aplicar".
- **Variantes**: `aspect` fijo (la proporción del layout) o libre.
- **Estados**: default, arrastrando el marco o una manija (cursor y sombra `shadow-pop`), con foco en el marco o en una manija, cargando la imagen (`Skeleton`), error al cargar la imagen ("No pudimos cargar la imagen" + "Reintentar"; "Aplicar" deshabilitado y se conserva el recorte anterior), aplicando (`Button` en `loading`).
- **Motion**: el marco sigue al puntero sin transición; con teclado se mueve con `layoutShift`; "Restablecer" vuelve con `layoutShift`. Con reducción de movimiento: el marco salta sin `layoutShift`.
- **Tokens**: `surface`, `primary` (marco y manijas), `fg` con opacidad para la zona oscurecida (token "suave"), `shadow-pop`, `radius-sm`, `motion.duration.layout`.
- **Accesibilidad**: el marco y cada manija son enfocables; flechas mueven 1 % y Shift + flechas 10 %; sobre una manija, las flechas cambian el tamaño. Los campos numéricos son la alternativa exacta al arrastre (WCAG 2.5.7) y aplican la regla de `NumberInput`. Cada cambio se anuncia en `aria-live="polite"` con un retraso de 500 ms ("Recorte: 60 % por 40 %"). Esc cancela y devuelve el foco a "Recortar" de la barra; Enter aplica.
- **Responsive**: en < 768 px el `Dialog` pasa a `fullscreen`; las manijas tienen 44 px de área de toque y el zoom también se hace con pellizco.
- **Specs**: Fase 2 (barra flotante de la imagen), Fase 10 (imagen de fondo del tema).

##### `LayoutPicker`
- **Para qué**: elegir cómo se ubica la imagen en la slide (P-117: 8 layouts).
- **Anatomía**: `Popover` con una grilla de 2 filas × 4 columnas de miniaturas de 72 × 40 px que dibujan el layout con bloques de `surface-sunken` y `fg-muted`, cada una con su nombre debajo en 12 px. Los 8 layouts: Predeterminado, Imagen completa, Lado a lado (izquierda), Lado a lado (derecha), Imagen a la izquierda, Imagen a la derecha, Imagen grande a la izquierda, Imagen grande a la derecha. El default al agregar una imagen es "Imagen a la derecha".
- **Variantes**: `popover` (barra flotante de la imagen) e `inline` (fila "Layout" del panel Edit).
- **Estados**: normal, hover (borde `primary`), focus-visible, elegido (borde 2 px `primary` + ✓), deshabilitado por tipo de slide (con `Tooltip` del motivo).
- **Motion**: al elegir, el `SlideCanvas` reacomoda imagen y texto con `layoutShift`; con reducción de movimiento, sin animar.
- **Tokens**: `surface`, `surface-sunken`, `fg-muted`, `primary`, `radius-sm`, `motion.duration.layout`.
- **Accesibilidad**: `OptionGroup` `grid` (`radiogroup`, `selectOnFocus` apagado) con nombre "Layout de la imagen" y un solo tab stop; las flechas se mueven en las 2 dimensiones; cada radio se lee con su nombre ("Imagen grande a la izquierda") y la miniatura es decorativa.
- **Responsive**: en el `Sheet` de < 768 px, grilla de 4 × 2.
- **Specs**: Fase 2 (panel Diseño, `SlideCanvas`).

##### `ResultsModePicker`
- **Para qué**: elegir cómo se muestran las respuestas de una slide (P-110): "En vivo", "Al hacer clic" (default, con `Badge` "Recomendado") y "Privadas".
- **Anatomía**: grupo de 3 opciones tipo radio, cada una con título y una línea de descripción en `fg-muted` ("Se ven mientras llegan", "Aparecen cuando las muestras", "Solo las ves tú"); debajo, `Button` ghost sm "Aplicar a todas".
- **Variantes**: `panel` (radios con descripción, panel de configuración de la slide) y `compact` (`Select` sin descripciones, para el menú del presentador en la Fase 3).
- **Comportamiento**: "Aplicar a todas" copia el modo a todas las slides compatibles (el quiz revela por su cuenta y queda afuera) y muestra un `UndoToast` de 15 s (acción masiva, P-176) "Se aplicó «Al hacer clic» a 12 slides" con "Deshacer". Si todas ya tienen ese modo, el botón queda deshabilitado con el `Tooltip` "Todas las slides ya usan este modo".
- **Estados**: cada opción: normal, hover, focus-visible, elegida; el botón con sus estados; deshabilitado para tipos sin resultados.
- **Motion**: selección con borde y fondo en `fast`; ninguna otra.
- **Tokens**: los de `ChoiceCard` en tamaño sm (`border`, `primary`, `radius-md`), `fg-muted`, los de `Badge` y `Button`.
- **Accesibilidad**: `OptionGroup` vertical (`radiogroup`) con nombre "Mostrar respuestas", flechas y un solo tab stop; la descripción de cada opción va en `aria-describedby`; el `Badge` "Recomendado" es parte del nombre accesible. "Aplicar a todas" tiene nombre completo ("Aplicar «Al hacer clic» a todas las slides").
- **Responsive**: ancho del `SidePanel`; las descripciones hacen wrap.
- **Specs**: Fase 2 (panel de configuración de la slide), Fase 3 (comportamiento en vivo y menú del presentador).

##### `A11yNotice`
- **Para qué**: avisos puntuales de accesibilidad en el editor (P-121): imagen sin texto alternativo o color sin contraste suficiente. Es un preset de `InlineNotice`, no un componente nuevo, y nunca bloquea guardar ni presentar.
- **Anatomía**: `InlineNotice` tono warning con ícono de accesibilidad, texto corto y una acción: "Esta imagen no tiene texto alternativo" + "Agregar texto alternativo" (y un link "Es decorativa", que guarda `alt=""`); "El contraste es bajo (X:1). Puede costar leerlo" + "Ver colores con buen contraste" (mismo texto que DS-21).
- **Variantes**: `missing-alt` y `low-contrast`. Aparece junto al control que lo causa (fila de imagen del panel Diseño, `ColorPicker`) y como punto `warning` en la `SlideThumbnail` del riel, con nombre accesible "Tiene avisos de accesibilidad".
- **Estados**: visible, resuelto (se va solo al resolverse), cerrado por la persona para esa imagen o ese color (no vuelve a aparecer para ese mismo elemento).
- **Motion**: la del `InlineNotice`.
- **Tokens**: los del `InlineNotice` en tono warning.
- **Accesibilidad**: `role=status` y un solo anuncio cuando aparece por un cambio (subir una imagen, elegir un color); la acción lleva el foco al campo de texto alternativo o al `ColorPicker`. El aviso no depende del color: ícono + texto.
- **Specs**: Fase 2 (panel Diseño, imagen, color), Fase 10 (editor de temas).

##### `HelpMenu` y `ShortcutsDialog`
- **Para qué**: la ayuda del editor y de la app (P-119): un "?" que abre un menú y un diálogo con los atajos de teclado. El centro de ayuda con videos (`HelpCenterDialog`) es una composición de `apps/web`, no del DS (P-177): ver [[#Composiciones de pantalla que no son del DS]].
- **Anatomía**:
  - `HelpMenu`: `IconButton` filled de 40 px (44 px con `pointer: coarse`) con "?" fijo en la esquina inferior derecha del editor, dentro de una **zona reservada** de 72 × 72 px: `Toast`, `UndoToast`, barras flotantes y `ReactionPicker` se ubican fuera de ella y nunca la tapan (P-177) (y como ítem "Ayuda" del `SidebarNav`), que abre un `Menu` con "Centro de ayuda", "Ver tutoriales", "Atajos de teclado" (con `Kbd` "?" a la derecha) y "Novedades".
  - `ShortcutsDialog`: `Dialog` md con `Input` `search` ("Buscar atajo"), y grupos ("General", "Slides", "Edición", "Presentación") con filas acción | `Kbd`. Las filas salen del mismo registro de comandos que el command bus (una sola fuente), así que un atajo nuevo aparece solo.
- **Variantes**: el `ShortcutsDialog` filtra por contexto (`editor` o `presenter`; el de la Fase 3 es este mismo con `context="presenter"`). "Centro de ayuda" y "Ver tutoriales" abren el `HelpCenterDialog` (el segundo, en la categoría de videos).
- **Estados**: menú abierto o cerrado; diálogo de atajos con búsqueda sin coincidencias ("No hay atajos para «{búsqueda}»").
- **Motion**: las de `Menu` y `Dialog`.
- **Tokens**: los de `IconButton`, `Menu`, `Dialog` y `Kbd`.
- **Accesibilidad**: el "?" tiene `aria-label` "Ayuda" y `aria-haspopup="menu"`. El `ShortcutsDialog` se abre también con "?" (Shift + /) cuando el foco no está en un campo de texto. Los atajos de una sola tecla ("?", B, flechas sin modificador) se pueden apagar desde la preferencia "Atajos de una tecla" de la cuenta (WCAG 2.1.4); el diálogo muestra ese interruptor al pie. Al cerrar el menú o el diálogo, el foco vuelve al "?" o a donde estaba.
- **Responsive**: en < 768 px el `ShortcutsDialog` pasa a `fullscreen`; en el layout compacto del editor el "?" queda en la misma esquina, con la misma zona reservada, y en el móvil pasa al ítem "Ayuda" del ⋯ superior, que abre los mismos tres ítems en un `Sheet` (P2.20, P2.25e). El editor nunca muestra un aviso de pantalla chica (P-118).
- **Specs**: Fase 2 (P2.1, esquina del editor), Fase 3 (modal de atajos del presentador), Fase 10 (barra lateral de la app; contenidos del centro de ayuda en R4b).

#### Presentación en vivo (decisiones del 27-nov)

##### `ParticipantViewPanel`
- **Para qué**: ver la experiencia del participante mientras se presenta (P-109), como panel dentro de la presentación o en una ventana aparte, a elección, y ampliar cualquiera de los dos.
- **Anatomía**: en modo `panel`, una columna de 400 px a la derecha con la vista real del participante (la misma `ParticipantShell` en un marco de `DevicePreview` `phone` `interactive`, con otro código de prueba que no suma resultados) y la slide que se achica a la izquierda sin recortarse. Arriba del panel: "Ampliar" (intercambia: la vista del participante pasa a ocupar el área grande y la slide queda en la columna de 400 px), "Abrir en ventana aparte" y ×. En modo `window`, una ventana del navegador con la misma vista y el mismo "Ampliar" (la ventana ocupa su pantalla).
- **Variantes**: `mode="panel" | "window"`; `enlarged="slide" | "participant"`.
- **Estados**: cerrado, abierto, ampliado, cargando (`Skeleton` dentro del marco), sin conexión (`ConnectionBanner` adentro), ventana bloqueada por el navegador (`Toast` "Tu navegador bloqueó la ventana" con "Abrir como panel").
- **Motion**: abrir y cerrar el panel con ancho `layout` + fade `fast`; "Ampliar" intercambia los tamaños con `layoutShift`; con reducción de movimiento, solo fade ≤ 150 ms. La slide escala sin animar su contenido.
- **Tokens**: `surface`, `border`, `shadow-panel`, `radius-lg`, `motion.duration.layout`, `motion.duration.fast`, y los de `DevicePreview`.
- **Accesibilidad**: el panel es una `region` "Vista del participante"; el botón que lo abre en la `PresenterBar` tiene `aria-pressed`. "Ampliar" es un `Toggle` con `aria-pressed` y nombre "Ampliar la vista del participante"; el cambio se anuncia ("Vista del participante ampliada"). Los atajos del presentador siguen funcionando con el foco en el panel, salvo cuando el foco está en un campo del participante. La preferencia (modo y ampliación) se recuerda por persona.
- **Responsive**: el modo `panel` necesita ≥ 1024 px de ancho; por debajo, el botón abre la ventana aparte.
- **Specs**: Fase 3 (F3-32 y layout de la vista de presentación).

#### Editor en pantallas chicas, presentación y resultados (P-118, P-133, P-139, P-142)

Componentes que piden el editor en tres layouts (P-118, Fase 2 P2.22 a P2.26), el modo foco de las respuestas abiertas (P-133), la escala en vivo como la referencia (P-139) y la nube por niveles en Resultados (P-142). Valen las convenciones comunes de las fichas de arriba: en el layout móvil del editor todo control mide ≥ 44 × 44 px y todo gesto (arrastrar, deslizar, mantener presionado) tiene una alternativa de un toque o de teclado (WCAG 2.5.7, 2.5.8).

| Componente | Grupo | Decisión | Specs |
|---|---|---|---|
| `ActionSheet` (preset de `Sheet`) | Superficies | P-118 | 2 |
| `PersistentSheet` | Superficies | P-118 | 2 |
| `Sheet` `size="full"` y `side="left"` | Superficies (ampliado) | P-118 | 2, 9, 10, 10.1 |
| `SlideRail` `layout="stack"` | Editor y app (ampliado) | P-118 | 2 |
| `AutosaveIndicator` `compact` | Editor y app (ampliado) | P-118 | 2 |
| `ResponseFocusView` | Presentación en vivo | P-133 | 3, 5 |
| `ScaleChart` | Presentación en vivo (ampliado) | P-139 | 3, 6, 7 |
| `WordResults` (`view="cloud"` o `"tiered"`; absorbe `WordCloud` y `TieredWordList`) + `TieredWordChip` | Presentación en vivo y Resultados | P-142, P-177 | 5, 7 |

##### `ActionSheet`
- **Para qué**: la lista de acciones sobre un elemento en el celular (P-118): la hoja de acciones de la slide del layout móvil (P2.25b) y los menús ⋯ del mismo layout (P2.25e). Es un preset de `Sheet` inferior: en los layouts con mouse la misma lista de acciones es un `Menu` o un `ContextMenu`, y los tres leen el mismo registro de acciones del editor.
- **Anatomía**: `Sheet` inferior con `radius-xl` arriba y asa centrada (barra de 36 × 4 px en `border`, con un área de 44 px de alto). Encabezado con el contexto (14/600, "Slide 3 · Opción múltiple", no interactivo) y, a la derecha, el botón "Cerrar" **siempre visible** (`IconButton` × de 44 × 44 px, P-177). Debajo, los ítems; al pie, una ayuda opcional (12, `fg-muted`, "Mantén presionada una slide para moverla"). Respeta el área segura inferior.
- **Variantes**: `layout="grid"` (default: 4 columnas de ítems de 72 × 72 px con ícono de 24 px y texto de 12 debajo, hasta dos líneas con elipsis; 3 columnas en < 360 px; **hasta 8 ítems**: con 9 o más, el preset pasa solo a `list` con encabezados de sección) y `layout="list"` (filas de 48 px con ícono y texto, separadores y encabezados de sección; la usan los ⋯ de P2.25e). Cada ítem: `tone="default" | "primary" | "danger"` (`primary`: fondo `primary` suave, va primero; `danger`: texto e ícono `danger`, va último), `disabled` con `disabledReason`, adorno opcional (`Badge` con número o `PaidFeatureBadge`).
- **Comportamiento**: las acciones locales o de navegación ("Editar", "Copiar") cierran la hoja al instante y después corren. Las que llaman al servidor ponen el ítem en `loading` y cierran la hoja al confirmar; si fallan, la hoja queda abierta y aparece el `Toast` de error de la acción. Un ítem deshabilitado se puede enfocar y, al tocarlo, muestra su motivo en un `Toast` ("No puedes ocultar todas las slides"). Se cierra deslizando hacia abajo, tocando fuera, con Esc, con el botón "Cerrar" o con Atrás del navegador.
- **Estados**: cerrada, abierta, vacía (sin acciones para el elemento no se abre: aparece un `Toast` "No hay acciones para esta slide"; nunca una hoja sin ítems); ítem normal, pressed (scale 0,96 `fast`), focus-visible, disabled, loading.
- **Motion**: la de `Sheet` (translateY `base`/`decelerate` y overlay del `Dialog`). Con reducción de movimiento: solo fade ≤ 150 ms y el press de los ítems sin escala (opacidad 0,6).
- **Tokens**: `surface`, `fg`, `fg-muted`, `primary`, `danger`, `border`, `radius-xl`, `radius-md`, `shadow-pop`, `motion.duration.fast`, `motion.duration.base`, `motion.ease.decelerate`.
- **Accesibilidad**: `role=dialog` modal con `aria-labelledby` al encabezado; atrapa el foco y el foco inicial va al primer ítem habilitado. Los ítems forman un `role=menu` con un solo tab stop: en `grid` las flechas se mueven en las 4 direcciones; en `list`, ↑/↓. Los deshabilitados tienen `aria-disabled` y su motivo por `aria-describedby`. El botón "Cerrar" del encabezado está siempre visible y es la alternativa para quien no puede tocar fuera ni deslizar (2.5.7). Al cerrar, el foco vuelve al disparador (la tarjeta de la slide). Ítems ≥ 44 × 44 px (los de la grilla miden 72).
- **Responsive**: solo se monta en el layout móvil del editor (≤ 599 px). Alto máximo del 80 % con scroll propio; ancho completo.
- **Specs**: Fase 2 (P2.25b, P2.25e).

##### `PersistentSheet`
- **Para qué**: el panel de edición del layout móvil (P2.25d): una hoja inferior **persistente y no modal** que se queda en una de tres alturas y deja usar lo que está detrás (la vista previa de la slide). No reemplaza a `Sheet`, que es modal y se cierra al arrastrar.
- **Anatomía**: superficie `surface` con `radius-xl` arriba y `shadow-panel`; asa a todo el ancho de 44 px de alto (barra visual de 36 × 4 px en `border`); ranura de encabezado (ahí va `SegmentedTabs` "Texto" / "Ajustes" / "Diseño"); contenido con scroll propio.
- **Variantes y props**: `snapPoints` (default `[0.4, 0.6, 0.9]` del alto del viewport), `defaultSnap` (0,6), `snap` y `onSnapChange` para usarlo controlado, `persistKey` (recuerda la altura por usuario) y `onHeightChange` (para reescalar lo de atrás). No tiene punto 0: nunca se cierra.
- **Comportamiento**: el arrastre empieza solo desde el asa, nunca desde el contenido, para no pelear con el scroll. Al soltar va al punto más cercano, o al siguiente en la dirección del gesto si la velocidad supera 0,5 px/ms. Tocar el asa pasa al punto siguiente (40 → 60 → 90 → 40 %). Al abrirse el teclado en pantalla sube a 90 % y, con `visualViewport`, mantiene el campo enfocado por encima del teclado; al cerrarse el teclado vuelve a la altura anterior. Con un viewport de menos de 480 px de alto (celular apaisado) usa solo 60 y 90 %.
- **Estados**: en una altura, arrastrando, animando, asa con focus-visible.
- **Motion**: se mueve con `transform` (no con `height`) en `base`/`decelerate`; durante el arrastre sigue al dedo sin transición. Con reducción de movimiento cambia de altura sin animar.
- **Tokens**: `surface`, `border`, `shadow-panel`, `radius-xl`, `motion.duration.base`, `motion.ease.decelerate`.
- **Accesibilidad**: no modal: sin overlay, sin `aria-modal` y sin atrapar el foco; es una `region` con `aria-label` ("Panel de edición"). El asa es `role=slider` vertical con `aria-label` "Alto del panel", `aria-valuemin`, `aria-valuemax` y `aria-valuenow` derivados de los `snapPoints` en uso (40 y 90 por defecto; 60 y 90 con menos de 480 px de alto) y `aria-valuetext` "60 % del alto"; ↑/↓ pasan al punto siguiente o anterior e Inicio/Fin van a los extremos; el cambio se anuncia en `aria-live="polite"`. Tocar el asa y el teclado son la alternativa al arrastre (2.5.7). El contenido enfocado nunca queda tapado por el teclado (2.4.11).
- **Responsive**: solo en el layout móvil del editor (≤ 599 px).
- **Specs**: Fase 2 (P2.25d).

##### `Sheet` (variantes `size="full"` y `side="left"`)
- **Para qué**: ampliar la hoja del celular para dos usos del editor en pantallas chicas: el catálogo de slides a pantalla completa (P2.25c) y el cajón de slides del layout compacto (P2.24). Es la misma base del `drawer` de `SidebarNav` y del `MobileNav` del sitio.
- **Anatomía**: `side="bottom"` (default) y `size="auto"` (hasta el 80 % del alto, con asa) quedan como estaban. `size="lg"`: 90 % del alto, con asa (comentarios de la Fase 9 y paneles de P2.25e). `size="full"`: 100 `dvh` con las áreas seguras, sin asa ni radio, encabezado fijo de 56 px con título (16/600) y × de 44 × 44 px a la derecha, contenido con scroll. `side="left"`: cajón de `width` px (default 280, máximo 85 % del ancho; el cajón de slides usa 232), alto completo o, con `inset="belowHeader"`, debajo de la barra superior; `shadow-panel`.
- **Comportamiento**: `size="full"` **no** se cierra deslizando (el contenido tiene su propio scroll); se cierra con ×, Esc o Atrás del navegador (abre una entrada de historial). `side="left"` se cierra al tocar fuera, con Esc, deslizando hacia la izquierda o con su disparador; al elegir un ítem que navega, se cierra solo.
- **Estados**: cerrada, abierta; en `side="left"`, el disparador muestra su estado abierto (`aria-expanded=true`).
- **Motion**: `bottom` y `full` entran con translateY(100%→0) `base`/`decelerate`; `left`, con translateX(−100%→0) `base`/`decelerate`; salen con el inverso en `fast`. Overlay del `Dialog`. Con reducción de movimiento, solo fade ≤ 150 ms.
- **Tokens**: `surface`, `border`, `shadow-panel`, `radius-xl` (solo `bottom`), `motion.duration.base`, `motion.duration.fast`, `motion.ease.decelerate`.
- **Accesibilidad**: `role=dialog` con `aria-modal` y `aria-labelledby`; atrapa el foco. En `side="left"` el foco inicial va al ítem seleccionado (la slide actual en el cajón) o, si no hay, al primer enfocable; al cerrar vuelve al disparador (el chip "n / N"). En `full`, el foco inicial va al título. Deslizar siempre tiene alternativa: ×, Esc, tocar fuera o el disparador (2.5.7).
- **Responsive**: `full` se usa en < 768 px; desde 768 px el mismo contenido va en un `Dialog`. `left` sirve en cualquier ancho.
- **Specs**: Fase 2 (P2.24, P2.25c, P2.25e), Fase 9 (comentarios en `lg`), Fase 10 (`SidebarNav` `drawer`), Fase 10.1 (`MobileNav`).

##### `SlideRail` con `layout="stack"`
- **Para qué**: la lista de slides del layout móvil del editor (P2.25a), pensada para el tacto. Mismo componente que el riel y la grilla: mismos datos, selección y reordenamiento con dnd-kit.
- **Anatomía**: tarjetas a todo el ancho (menos 16 px de cada lado) separadas 12 px: número arriba a la izquierda (12/600, `fg-muted`), `SlideThumbnail` 16:9 y, debajo, el ícono y el nombre del tipo (14). Margen inferior configurable (`bottomInset`) para que la barra flotante no tape la última tarjeta.
- **Comportamiento**: un toque corto selecciona la slide y llama a `onActivate` (abre el `ActionSheet`). Mantener presionado 200 ms sin moverse más de 5 px toma la tarjeta; un deslizamiento antes de eso hace scroll. Mientras se arrastra, la lista hace autoscroll a menos de 64 px de los bordes y el destino se marca con una línea `primary` de 2 px. Al soltar se emite un solo `onReorder`. No hay menú contextual: las acciones están en el `ActionSheet`. La vista de grilla del móvil (P2.25f) es `layout="grid"` con `columns={2}` fijas y el mismo gesto.
- **Estados**: normal, pressed, seleccionada (outline `primary` 2 px), oculta (miniatura atenuada con ojo tachado y el texto "Oculta"), arrastrando (`shadow-pop` y escala 1,02), con aviso de accesibilidad (punto del `A11yNotice`), cargando (`Skeleton` miniatura).
- **Motion**: tomar la tarjeta escala en `fast`; los demás se reacomodan con `listReorder`. Con reducción de movimiento, sin escala y los demás saltan a su lugar.
- **Tokens**: los de `SlideRail`, `primary`, `fg-muted`, `shadow-pop`, `motion.duration.fast`, `motion.duration.reorder`.
- **Accesibilidad**: `<ol>` con cada tarjeta como `button` de nombre "Slide 3 de 12, Opción múltiple: ¿Qué color prefieres?" (más ", oculta" si corresponde) y `aria-current="true"` en la seleccionada. Alternativa sin arrastre: "Mover arriba" y "Mover abajo" del `ActionSheet` (2.5.7). Con teclado físico, el sensor de teclado de dnd-kit: Space toma, ↑/↓ mueven, Space suelta y Esc cancela. Los movimientos se anuncian como en `SortableList` ("Soltaste la slide 3 en la posición 5 de 12").
- **Responsive**: solo en el layout móvil del editor (≤ 599 px); toda la tarjeta es el área de toque.
- **Specs**: Fase 2 (P2.25a, P2.25f).

##### `AutosaveIndicator` (variante `compact`)
- **Para qué**: el indicador de guardado solo con ícono para las barras angostas (P2.24 y P2.25a). La variante `full` (ícono y texto, P2.3) no cambia.
- **Anatomía**: `IconButton` ghost de 32 × 32 px (44 × 44 con `pointer: coarse` y en el layout móvil) con un ícono de 20 px por estado, de forma distinta en cada uno: Guardando (arco que gira), Guardado (nube con ✓), Sin conexión (nube tachada) y Error (nube con ! en `danger`).
- **Variantes**: `feedback="tooltip"` (layout compacto: hover o foco muestran el `Tooltip` con el texto del estado) y `feedback="toast"` (layout móvil, sin hover: el toque muestra el estado en un `Toast`).
- **Comportamiento**: los estados y umbrales son los de la variante `full` ("Guardando…" solo si el guardado tarda más de 300 ms). En Error, el toque reintenta la cola con `feedback="tooltip"`; con `feedback="toast"`, el `Toast` trae la acción "Reintentar".
- **Estados**: Guardando…, Guardado, Sin conexión, Error; hover, focus-visible, active.
- **Motion**: cambio de ícono con crossfade `fast`; el arco gira en loop. Con reducción de movimiento, el arco no gira y se muestra un ícono estático de tres puntos.
- **Tokens**: los de `IconButton` y `Tooltip`, `fg-muted`, `danger`, `motion.duration.fast`.
- **Accesibilidad**: el nombre accesible es el texto del estado ("Guardado. Todos los cambios están guardados"; en Error, "No pudimos guardar. Reintentar"). Sin conexión y Error se anuncian una vez en `role=status`; Guardando y Guardado no se anuncian, para no hacer ruido. El estado no depende del color: cada uno tiene su forma de ícono (1.4.1) y los íconos tienen contraste ≥ 3:1 (1.4.11).
- **Responsive**: `compact` en los layouts compacto y móvil del editor; `full` en el completo.
- **Specs**: Fase 2 (P2.3, P2.17, P2.24, P2.25a).

##### `ResponseFocusView`
- **Para qué**: el modo foco de las respuestas abiertas (P-133): una respuesta agrandada sobre el muro, para leerla y comentarla en voz alta, con navegación a la anterior y la siguiente.
- **Anatomía**: ocupa el área del muro dentro de la slide (el título sigue arriba). Arriba al centro, el rótulo "N de M" (`font-display` 20, `fg-muted`). En el centro, una `ResponseCard` agrandada al 70 % del ancho de la slide, con `AutoFitText` entre 32 y 72 px de diseño y, con votación, el corazón y su `OdometerNumber` abajo a la derecha. A los costados, `IconButton` lg "Respuesta anterior" y "Respuesta siguiente". Arriba a la derecha, ⋯ (`Menu` con "Ocultar respuesta") y × "Volver al muro". Detrás, el muro atenuado con el overlay del `Dialog`.
- **Variantes y props**: `responses` (el orden actual del muro), `index` y `onIndexChange` (controlado), `onHide`, `onClose`, `canModerate` (sin permiso no hay ⋯), `sample` (respuestas de ejemplo).
- **Comportamiento**: "N de M" es la posición en el orden actual del muro sobre el total visible; si llegan u ocultan respuestas, M cambia sin mover la tarjeta actual. "Ocultar respuesta" pasa a la siguiente, o a la anterior si era la última; si no queda ninguna, vuelve al muro. Lo mismo pasa si la respuesta se oculta desde otra ventana. El índice abierto se sincroniza por el canal de tiempo real con la ventana de la vista del presentador (Fase 3): abrir, navegar, ocultar o cerrar en una se refleja en la otra en < 1 s. Cambiar de slide o activar "Ocultar respuestas" (H) lo cierra.
- **Estados**: cerrado, abierto, cambiando de respuesta, primera (anterior deshabilitada), última (siguiente deshabilitada), ejemplo, sin conexión (`ConnectionBanner`; la tarjeta actual queda visible).
- **Motion**: abrir con el panel del `Dialog` (scale 0,97→1 + fade `panel`); al cambiar, la tarjeta saliente se va con fade `fast` y la nueva entra con `layoutShift`; con reducción de movimiento, solo fade ≤ 150 ms.
- **Tokens**: los de `ResponseCard` y `Dialog`, `fg-muted`, `font-display`, `shadow-pop`, `radius-xl`, `motion.duration.layout`, `motion.duration.fast`.
- **Accesibilidad**: `role=dialog` con `aria-modal` y nombre "Respuesta 3 de 12"; el muro de atrás es `inert`. El foco inicial va a la tarjeta (`tabindex=-1`), que se lee con su texto y sus votos. ← y → mueven entre respuestas (no entre slides) y Esc cierra primero el modo foco, sin salir de la presentación; los botones son la alternativa sin teclado. Cada cambio actualiza "N de M" en `aria-live="polite"`. Al cerrar, el foco vuelve a la tarjeta de origen en el muro. Flechas, ⋯ y × miden ≥ 44 × 44 px.
- **Responsive**: escala con la slide (coordenadas de diseño); en la vista previa del editor y en el `ParticipantViewPanel` se ve igual, reducido.
- **Specs**: Fase 5 (P5.8, F5-28, F5-67), Fase 3 (vista del presentador y atajos).

##### `ScaleChart`
- **Para qué**: los resultados de una escala (P-139, como la referencia): por afirmación, una línea pintada hasta el promedio, una curva de distribución y "N saltos". Reemplaza la visualización de puntos y marcador de la Fase 6.
- **Anatomía**: una fila por afirmación (de 1 a 10) que reparte el alto disponible; en `size="stage"`, **como máximo 6 filas por página** (P-177). A la izquierda (~30 %), el texto de la afirmación. A la derecha, una pista de 4 px en `border` con una marca por valor y las etiquetas debajo (mínimo, máximo e intermedias si entran). Sobre la pista: el **relleno** desde el mínimo hasta el promedio en el color de la afirmación (`option-1…6`, que se repiten desde la séptima); el **badge** circular del promedio (32 px; 40 en `size="stage"`) con el valor con un decimal en el formato del idioma ("4,0"), fondo del color de la afirmación y texto `fg` o `primary-fg`, el que dé contraste ≥ 4,5:1; la **curva de distribución**, un área suavizada (núcleo gaussiano con ancho de banda de 0,5 unidades) sobre la pista, en el color de la afirmación al 24 % con un borde de 1,5 px del mismo color. Todas las filas usan la misma escala vertical (la densidad más alta de la slide llega al alto máximo de la curva, el 40 % de la fila) para que se puedan comparar. A la derecha de la pista, "N saltos" (12 en `compact` y 24 px de diseño en `stage`, `fg-muted`; "1 salto", "0 saltos"). Opcional, "Promedio general X,X" arriba a la derecha.
- **Variantes y props**: `size="stage"` (presentación) o `"compact"` (Resultados, PDF y vista previa); `data` por afirmación (conteos por valor, n, saltos y promedio calculados en el backend); `showSkips` (solo si "Se pueden saltar afirmaciones" está activado); `overallAverage` opcional. En `stage`, con 7 a 10 afirmaciones se pagina de a 6, con "Afirmaciones 1–6 de 10" arriba a la derecha; el presentador pasa de página con → o con "Página siguiente" de la `PresenterBar`, y en la última página → va a la slide siguiente.
- **Estados**: sin respuestas (pistas grises, sin relleno, badge ni curva, "0 saltos"), con respuestas, resultados ocultos (pistas grises y el texto "Resultados ocultos"), datos de ejemplo (chip "Datos de ejemplo", F2-102), cargando (`Skeleton` bloque), error al cargar ("No pudimos cargar los resultados" + "Reintentar"), sin conexión (queda el último dato, con `ConnectionBanner`; no se vacía).
- **Motion**: el relleno crece en `chart`/`ease` desde su valor actual (scaleX, sin saltos si llegan dos actualizaciones seguidas, como DS-07); el badge se desliza con `layoutShift`; la curva interpola su forma en `chart`; los saltos cambian con `OdometerNumber`. La primera vez, el relleno sale del mínimo. Con reducción de movimiento, todo se muestra en su valor final.
- **Tokens**: `option-1…6`, `border`, `fg`, `fg-muted`, `primary-fg`, `surface`, `motion.duration.chart`, `motion.ease.chart`, `motion.duration.layout`.
- **Accesibilidad**: el SVG es `aria-hidden`; cada fila tiene un texto accesible ("Calidad: promedio 4,0 de 5, 12 respuestas, 2 saltos") y "Ver como tabla" muestra la tabla afirmación × valor con conteos, promedio y saltos. En vivo no anuncia cada voto: el texto se actualiza sin región viva. El promedio se lee como número en el badge, no solo por la posición o el color (1.4.1); pista, relleno y borde de la curva tienen contraste ≥ 3:1 con `surface` (1.4.11). El área translúcida es de apoyo: lo que dice está en la tabla.
- **Responsive**: en `size="stage"` todo se mide en coordenadas de diseño de la slide (convención de proyección), no con breakpoints CSS: ningún texto (afirmación, etiquetas, badge, saltos) baja de 24 px de diseño (≈ 2,5 % del alto) y lo que no entra se pagina. En `compact`, en < 600 px el texto de la afirmación pasa arriba de la pista, a todo el ancho, y se ocultan las etiquetas intermedias (quedan mínimo y máximo); el badge nunca se sale de la pista (se acomoda adentro en los extremos).
- **Specs**: Fase 6 (pantalla de la escala, F6-08, F6-33, F6-60), Fase 3 (presentación), Fase 7 (Resultados y PDF).

##### `WordResults` y `TieredWordChip`
- **Para qué**: una sola pieza para los resultados de la nube de palabras (P-177), con dos vistas de la misma data: `view="cloud"` (la nube en vivo; su motion y su layout son los de la fila `WordResults` del catálogo de presentación) y `view="tiered"` (ranking por niveles con conteo, en Resultados, P-142). Las dos comparten el mismo "Ver como tabla" (palabra, conteo y nivel) y las mismas palabras agrupadas y ocultas. `TieredWordChip` es cada palabra de `tiered`.
- **Anatomía** (`tiered`): hasta tres secciones con encabezado (`h3`, 14/600): "Más popular", "También destacadas" y "Otras respuestas"; dentro, chips que se acomodan en filas (gap 8). Cada `TieredWordChip` muestra la palabra y su conteo ("energía · 12") en `radius-pill`. Una sección sin palabras no se muestra. "Ver como tabla" va al pie, igual en las dos vistas.
- **Regla de niveles** (P7.4a): "Más popular" son las palabras con la frecuencia máxima; "También destacadas", las que tienen frecuencia ≥ ⌈50 % de la máxima⌉ y ≥ 2; el resto va a "Otras respuestas", donde las de frecuencia 1 se ven atenuadas. Dentro de cada nivel, por conteo descendente y después alfabético según el idioma. Se usan las mismas palabras agrupadas y ocultas que la nube en vivo (Fase 5): una palabra oculta no aparece.
- **Variantes**: `TieredWordChip` `size="lg"` (nivel 1: texto 24/600, alto 48, fondo `primary` suave), `"md"` (nivel 2: 16, alto 36, `surface-sunken`) y `"sm"` (nivel 3: 14, alto 28, `surface-sunken`); `dimmed` (frecuencia 1: texto `fg-muted`, que mantiene contraste ≥ 4,5:1; no se usa opacidad). `WordResults` `view="cloud" | "tiered"`; en `tiered`, `pageSize` (default 30) y `density="print"` (PDF: sin "Mostrar más"; lista hasta 100 palabras y cierra con "y N más").
- **Comportamiento**: "Otras respuestas" muestra 30 palabras y "Mostrar más" agrega 30 por vez hasta terminar. Una palabra más larga que la fila se corta con elipsis; el chip cortado se vuelve enfocable y muestra el texto completo en un `Tooltip` con hover o foco, y en táctil un toque lo expande en varias líneas (otro toque lo vuelve a cortar); el nombre accesible lleva siempre el texto completo. Los chips no son interactivos; si la pantalla agrega una acción (por ejemplo, ocultar), el chip pasa a `button` con un `Menu`.
- **Estados**: cargando (`Skeleton` de chips), vacío (`EmptyState` "Todavía no hay palabras"), error al cargar ("No pudimos cargar las palabras" + "Reintentar"), con datos; chip normal o `dimmed` (y, si es interactivo, hover, focus-visible y active).
- **Motion**: cada sección entra con fade `fast`, sin escalonar las palabras (puede haber cientos); "Mostrar más" agrega las nuevas con alto `base` + fade `fast`. Con reducción de movimiento: solo fade ≤ 150 ms, sin animar el alto; en `cloud`, las palabras se ubican sin re-layout animado.
- **Tokens**: `primary` (suave), `surface-sunken`, `fg`, `fg-muted`, `radius-pill`, `motion.duration.fast`, `motion.duration.base`.
- **Accesibilidad**: cada nivel es una `section` con su encabezado y una lista (`ul`/`li`); cada chip se lee "energía, 12 respuestas". El nivel no se comunica solo con tamaño o color: lo dicen el encabezado y el conteo (1.4.1). "Mostrar más" tiene `aria-expanded`, conserva el foco y anuncia "Se muestran 30 palabras más". Si el chip es interactivo, mide ≥ 24 × 24 px (≥ 44 × 44 con `pointer: coarse`).
- **Responsive**: los chips bajan de línea sin scroll horizontal; en < 600 px el nivel 1 baja a 20 px.
- **Specs**: Fase 5 (`cloud` en vivo, agrupación y palabras ocultas), Fase 7 (`tiered`, P7.4a, Resultados y PDF).

#### Composiciones de pantalla que no son del DS

Estos nombres aparecen en las specs pero son **composiciones de una pantalla o de una feature** en `apps/web`, no componentes de `packages/ui`: combinan componentes del catálogo y no definen estilos ni motion propios (aplican el lint DS-01, DS-02 y DS-17). No llevan ficha acá.

| Nombre | Spec | Se arma con |
|---|---|---|
| `AppShell` | 10 | `SidebarNav`, `BannerSlot`, `Input` `search`, `Badge`, `IconButton`, `Avatar` |
| `TemplatesModal` | 10 | `Dialog`, `SegmentedTabs`, `Chip` `filter`, `TemplateCard`, `SlideCanvas`, `UpsellContent` |
| `HelpCenterDialog` | 2, 10 | `Dialog` lg (`fullscreen` en < 768 px), `Input` `search`, `SidebarNav` compacto (`Select` en < 768 px), tarjetas de video y de artículo, `Skeleton`, `EmptyState`, `InlineNotice`. Salió de `packages/ui` (P-177) y conserva sus estados (cargando, sin resultados, error con "Abrir el centro de ayuda", video en pausa o reproduciendo) y sus videos sin reproducción automática, con subtítulos en español, transcripción y controles de teclado (WCAG 1.2.2) |
| `ThemesPanel` | 10 | `SidePanel`, `ThemeCard`, `Menu`, `ConfirmDialog` |
| `BuySeatsDialog` | 8 | `Dialog`, `NumberInput` con `steppers`, `OdometerNumber`, `Button` |
| `AuthModal`, `AccessRevokedOverlay` | 9 | `Dialog`, `Avatar`, `Button`, `EmptyState` |
| `ParticipantStage`, `PresenterShell`, `QuizStage`, `QaPanel` | 3, 4, 6 | `ParticipantShell`, `PresenterBar`, `CountdownRing`, `ReactionPicker`, `InlineNotice`, `VoteButton` |
| `ScaleSliders`, `RankingSorter` | 6 | `Slider`, `SortableList`, `ChoiceCard` |
| `ParticipantMatrix` | 7 | `DataTable`, `Checkbox` |
| `SiteHeader`, `MegaMenu` (`MegaMenuPanel`, `MegaMenuColumn`, `MegaMenuItem`, `MegaMenuToolCard`), `MobileNav`, `SiteFooter` | 10.1 | `Popover` (sobre `NavigationMenu` de Radix), `Sheet`, `Accordion`, `Button`, `IconButton` |
| `FeaturePageTemplate`, `FeatureHero`, `FeatureIntro`, `FeatureShowcase`, `HowItWorks`, `RelatedFeatures`, `FinalCta`, `ArticleLayout`, `HelpSearch` | 10.1 | `DevicePreview` `demo`, `Carousel`, `Accordion`, `Button`, `Input` `search`; la entrada al hacer scroll usa el preset `revealOnScroll` |

## Patrones de diseño usados

- **Design tokens (Single Source of Truth)**: un solo archivo de tokens que consumen Tailwind (CSS) y Motion (TS).
- **Composite y compound components**: `Menu.Root/Trigger/Content/Item`, `Dialog.*` y `Leaderboard.*` sobre primitivas de Radix (las que trae shadcn), para reusar el comportamiento accesible.
- **Decorator / HOC de motion**: `PopIn`, `FadeInText` y `ChartGrow` envuelven contenido y aplican el preset. `MotionProvider` decora todo el árbol con la política de reducción de movimiento.
- **Strategy para visualizaciones**: `ChoiceResults` elige el renderer (barras, dona, torta, puntos) por la prop `visualization`.

## Criterios de aceptación

Niveles: U unitario · I integración (render con Testing Library) · E E2E/visual (Playwright) · NF no funcional.

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| DS-01 | Un archivo de `apps/web` fuera de `packages/ui` | Usa `duration-300`, `transition-all`, `ease-in` o un `transition` literal de Motion | ESLint falla con "Usa un componente o un preset de @tribu/ui/motion" | U (lint) | `lint › motion-tokens` |
| DS-02 | Un color hex o rgb literal en un componente de pantalla | Corre el lint | Falla: los colores salen de los tokens | U (lint) | `lint › color-tokens` |
| DS-03 | El `Popover` | Se abre | Durante la animación de entrada, `transform` va de translateY(−10px) scale(0,9) a none en 250 ms ±20 y la opacidad de 0 a 1 en 150 ms ±20 | E | `motion.e2e › popover enter` |
| DS-04 | El `Popover` | Se cierra | Sale con la inversa en 150 ms `motion.ease.standard` (opacity 1→0, scale 1→0,9) y se desmonta al terminar (0 nodos invisibles en el DOM) | E | `motion.e2e › popover exit` |
| DS-05 | `PopIn` | Se monta | La escala muestreada llega a un pico de 1,15–1,20 entre 250 y 320 ms y queda en 1 ± 0,01 antes de 950 ms | E | `motion.e2e › spring pop` |
| DS-06 | `OdometerNumber` de 4 a 5 | Cambia | El dígito saliente termina en −100 % y el entrante en 0 en 400 ms ±40; el valor accesible pasa a "5" al instante | E, U | `odometer.spec`, `motion.e2e › odometer` |
| DS-07 | `ChoiceResults` en barras | Llegan conteos nuevos | Cada barra anima su altura al valor proporcional en 750 ms ±50 con `ease`, sin saltos al recibir dos actualizaciones seguidas (retoma desde el valor actual) | E | `motion.e2e › bars` |
| DS-08 | `prefers-reduced-motion: reduce` o la preferencia "Reducir movimiento" de la cuenta | Se monta o se activa cualquier componente con motion, incluidos los de duración `fast` | Ningún `transform`, escala, rotación, resorte ni animación de layout corre, a ninguna duración (tampoco el rebote del `Checkbox`, el thumb del `Slider`, el press 0,96/0,98 ni el pop de `IconButton`); solo se animan opacity y color, ≤ 150 ms. Barras, rellenos y contadores muestran el valor final sin animar (regla por propiedad, P-177) | E | `motion.e2e › reduced` |
| DS-09 | `Dialog` | Se abre con el teclado | El foco va al primer elemento enfocable; Tab no sale del diálogo; Esc cierra y el foco vuelve al disparador | E | `a11y.e2e › dialog` |
| DS-10 | Cada componente del catálogo | Corre axe en Storybook | Sin violaciones serias ni críticas, en claro y en oscuro | E | `storybook-a11y` |
| DS-11 | Cada componente del catálogo | Corre la regresión visual | Captura por variante y estado en claro, oscuro y con reducción de movimiento; un cambio no aprobado falla CI | E | `storybook-visual` |
| DS-12 | `Button` | Está en `loading` | Mantiene su ancho, muestra el spinner, tiene `aria-busy=true` y no dispara `onClick` | U | `button.spec › loading` |
| DS-13 | `Tooltip` | Hover de 400 ms o foco con el teclado | Aparece; con hover < 400 ms no aparece; Esc lo cierra | E | `tooltip.e2e` |
| DS-14 | `Toast` | Se muestra | Entra con `slideIn` 250 ms y sale con fade 150 ms; se cierra solo a los 5.000 ms ±100; con hover o foco se pausa; tiene `role=status` (o `alert` si es error) | U, E | `toast.spec` |
| DS-15 | `AutoFitText` con un texto largo en una caja de 400 × 100 | Se monta | Elige el mayor tamaño entre su mínimo y su máximo que no desborda; termina en < 60 ms | U, NF | `auto-fit-text.spec` |
| DS-16 | `SlideCanvas` de la misma slide | Se renderiza en el editor, la presentación, la miniatura y el PDF | Mismo layout (diff visual < 0,5 % escalado) | E | `slide-canvas.visual` |
| DS-17 | Una pantalla nueva | Corre el lint en CI | 0 imports de `@radix-ui/*` o `motion` fuera de `packages/ui`; un import prohibido hace fallar CI (`no-restricted-imports`) | U (lint) | `lint › ui-imports` |
| DS-18 | Chrome con CPU throttling 4× en la máquina de CI | Se anima el ranking con 50 filas o la nube con 100 palabras | p95 de duración de frame ≤ 32 ms y 0 long tasks > 100 ms (solo transform y opacity en el hilo de composición) | NF | `perf › motion-heavy` |
| DS-19 | Tema oscuro | Se renderiza cada componente | Usa tokens oscuros; contraste de texto ≥ 4,5:1 | E | `storybook-a11y › dark` |
| DS-20 | Un criterio de aceptación que cita un `ErrorCode` | Corre CI | Falla si el código no está en el registro central de `ErrorCode` del Plan (código → HTTP → mensaje es/en) | U (script) | `ci › error-codes-registered` |
| DS-21 | El editor de temas con un color de texto de contraste < 4,5:1 sobre el fondo | Se elige | Aviso inline "El contraste es bajo (X:1). Puede costar leerlo"; se permite guardar | U, E | `theme-contrast.spec` |
| DS-22 | El cliente de tiempo real desconectado | Pasan 1 s sin reconectar | Aparece `ConnectionBanner` "Reconectando…"; al reconectar se va y se resincroniza con el snapshot | E | `connection-banner.e2e` |
| DS-23 | El preset `colorShift` | Se aplica un tema | Fondo, texto y opciones interpolan su color en 250 ms, sin parpadeo | E | `motion.e2e › color shift` |
| DS-24 | Un `Checkbox` de "seleccionar todo" con 3 de 10 filas marcadas | Se renderiza y se presiona Space | Primero tiene `aria-checked="mixed"` y muestra —; con Space pasa a marcado y quedan seleccionadas las 10 | U | `checkbox.spec › indeterminate` |
| DS-25 | Un `Checkbox` con `revealOnHover` en una fila sin hover | Se llega a la fila con Tab, y luego con `pointer: coarse` | Con Tab la casilla se ve, recibe foco y no queda tapada; con `pointer: coarse` siempre se ve | E | `checkbox.e2e › reveal` |
| DS-26 | Un `Slider` de 1 a 5 con etiquetas | Se usan ←, →, Inicio y Fin | Cambia de a 1 y va a los extremos; `aria-valuetext` incluye la etiqueta ("5 de 5, muy de acuerdo"); el thumb muestra el número | U | `slider.spec › keyboard` |
| DS-27 | Un `Slider` en 3 | Se marca "Saltar" y después "Responder" | Saltada: opacidad 0,4, sin número y fuera del orden de foco, y el grupo se lee "Saltada"; al responder vuelve a 3 | U | `slider.spec › skipped` |
| DS-28 | `Kbd` con `keys={["mod","D"]}` | Se renderiza en macOS y en Windows | Muestra ⌘ D y Ctrl D; el nombre accesible es "Comando D" o "Control D"; el disparador tiene `aria-keyshortcuts` | U | `kbd.spec` |
| DS-29 | Un `SplitButton` | Se recorre con Tab y se presiona Alt + ↓ sobre la acción | Tab pasa de la acción al chevron; Alt + ↓ abre el menú con foco en el primer ítem; Esc lo cierra y devuelve el foco al chevron; en `loading`, la acción tiene `aria-busy=true` y el chevron está deshabilitado | E | `split-button.e2e` |
| DS-30 | Un `NumberInput` con `steppers` de 1 a 500 en 1 | Se mira, se presiona ↑, se escribe 600 y se sale del campo | − está deshabilitado; ↑ suma 1 con `OdometerNumber`; mientras se escribe 600 no se ajusta; al salir queda 500, aparece "El máximo es 500" asociado por `aria-describedby` y se emite 500 (P-114) | U | `number-input.spec › steppers` |
| DS-31 | Un `JoinCodeInput` vacío | Se pega "tribu.app/join/1234-5678 " y luego se escriben letras | El valor queda "1234 5678" y se emite `onComplete("12345678")`; las letras no entran y el cursor no salta | U | `join-code-input.spec` |
| DS-32 | Un `ColorPicker` `full` abierto | Se elige una muestra con flechas y Enter, y después se escribe "#12" en HEX | La muestra se guarda como referencia al token, no como HEX; "#12" muestra "Usa un color HEX, por ejemplo #1A2B3C"; sin EyeDropper no se renderiza el cuentagotas | U, E | `color-picker.spec` |
| DS-33 | Un `FileDropzone` | Se arrastra un archivo encima, se presiona Enter y la subida responde 415 | El borde pasa a `primary` en ≤ 150 ms; Enter abre el selector del sistema; el 415 muestra el mensaje en `danger` asociado con `aria-describedby` y se anuncia | E | `file-dropzone.e2e` |
| DS-34 | Un `Accordion` `single` con el ítem 1 abierto | Se abre el ítem 2 | El 1 se cierra y el 2 se abre en 250 ms ±20 con `aria-expanded` correcto; con reducción de movimiento, solo fade ≤ 150 ms | E | `accordion.e2e › single` |
| DS-35 | Un `Accordion` de FAQ renderizado en el servidor | Se pide sin JS y se busca con la búsqueda del navegador un texto de una respuesta cerrada | El texto está en el HTML (`hidden="until-found"`); la búsqueda lo encuentra y abre su ítem | E | `accordion.e2e › ssr` |
| DS-36 | Un `Carousel` de 8 tarjetas en la primera | Se mira, se presiona "Siguiente" y se llega a la última | "Anterior" está deshabilitado; "Siguiente" avanza una tarjeta en 500 ms ±50; en la última, "Siguiente" se deshabilita; nunca avanza solo | E | `carousel.e2e` |
| DS-37 | Un `InlineNotice` | Aparece por un cambio de estado (tono warning) y otro está desde la carga | El primero se anuncia una vez con `role=status`; el segundo no tiene región viva; los dos muestran ícono y texto del tono | U | `inline-notice.spec` |
| DS-38 | Un `ConnectionBanner` y un `PlanBanner` activos a la vez | Se renderiza el `BannerSlot` y luego se reconecta | Solo se ve el `ConnectionBanner`; al reconectar entra el `PlanBanner` con alto `base`; el `PlanBanner` no tiene × | I | `banner-slot.spec` |
| DS-39 | Un `PlanBanner` con pago vencido y prueba que vence mañana | Lo ven un Admin y un Miembro | Solo se ve el de pago vencido; el Admin ve "Actualizar medio de pago" y el Miembro, el texto sin botón | U | `plan-banner.spec` |
| DS-40 | La vista de presentación con la vista del presentador en otra ventana | Se presiona B, se espera 3 s sin mover el mouse, se mueve el mouse y se presiona Esc | La `BlankScreen` entra con fade de 250 ms ±20 y el foco va a la ×; sin mover el mouse, la pantalla proyectada no muestra texto ni × y la vista del presentador muestra "Presiona B para volver"; al mover el mouse aparecen el texto y la × y se van tras 2 s quietos; la barra no aparece; Esc la quita en 250 ms ±20 y el foco vuelve | E | `blank-screen.e2e` |
| DS-41 | El `SidebarNav` | Se mira a 1440, 900 y 375 px | 264 px con textos; riel de 72 px con `Tooltip` y `aria-label`; cajón que atrapa el foco y se cierra con Esc o al navegar; el ítem actual tiene `aria-current="page"` | E | `sidebar-nav.e2e` |
| DS-42 | Un `FolderTree` con una carpeta deshabilitada | Se navega con ↑/↓/→/← y se presiona Enter sobre la deshabilitada | Expande y colapsa con →/←; la deshabilitada recibe foco, se lee su motivo y Enter no la elige; hay un solo tab stop | U | `folder-tree.spec` |
| DS-43 | Una grilla de `ThemeCard` | Se elige un tema | Esa tarjeta pasa a `aria-pressed=true` y las demás a `false`; su "…" es un botón hermano con su propio lugar en el orden de foco | U | `theme-card.spec` |
| DS-44 | Un `DevicePreview` `demo` | Sale del viewport, y aparte se monta con reducción de movimiento | Fuera del viewport se pausa; con reducción de movimiento muestra el estado final estático; siempre hay un botón de pausa visible | E | `device-preview.e2e` |
| DS-45 | Un `DevicePreview` `phone` en un contenedor de 300 px de ancho | Se redimensiona | El marco mantiene la proporción 390 × 844 sin scroll interno ni recorte | U | `device-preview.spec › scale` |
| DS-46 | Una fila de 3 `PlanCard` con una `featured` | Se cambia el período | Las 3 tienen el mismo alto; la destacada tiene borde 2 px `primary`; el precio cambia con `OdometerNumber` y su texto accesible es la frase completa | E | `plan-card.e2e` |
| DS-47 | `UpsellContent` con `requiredPlan` nulo en `page`, en `inline` y en el `UpgradeDialog` | Se renderiza | Los tres muestran "No disponible en tu plan" sin badge ni "Ver planes"; el `UpgradeDialog` tiene un solo botón "Entendido" | U | `upsell-content.spec › sin plan` |
| DS-48 | Un control con `PaidFeatureBadge` | Se enfoca y se activa con Enter, y luego se presiona Esc | El control no tiene `disabled` y su nombre incluye "(función de {plan})"; Enter abre el `UpgradeDialog`; Esc lo cierra y el foco vuelve al control | E | `paid-feature.e2e` |
| DS-49 | Un `AvatarPicker` a 375 px | Se recorre con flechas y se presiona Enter | 4 columnas; las flechas se mueven en las 4 direcciones con un solo tab stop; Enter marca el avatar con `aria-checked=true` | U | `avatar-picker.spec` |
| DS-50 | Un `ReactionPicker` | Hay una reacción habilitada, luego tres, y llega un 429 | Con una, un toque la envía sin popover; con tres, abre el popover; tras el 429 queda deshabilitado 1.000 ms ±100 | U, E | `reaction-picker.spec` |
| DS-51 | Un `VoteButton` en 4 | Se toca y el servidor rechaza el voto | Pasa a `aria-pressed=true` y 5 al instante con `OdometerNumber`; al rechazo vuelve a 4 sin votar y aparece un `Toast` | U | `vote-button.spec` |
| DS-52 | Una `SortableList` de 4 filas | Con el foco en la 2: Space, ↓, Space; y en otra prueba Space, ↓, Esc | Queda en la posición 3 y se anuncia "Soltaste Calidad en la posición 3 de 4"; con Esc vuelve a la 2 y se anuncia "Se canceló" | U, E | `sortable-list.spec` |
| DS-53 | Una `SortableList` en táctil | Se mantiene una fila 100 ms y se desliza, y luego 200 ms | A los 100 ms la página hace scroll; a los 200 ms la fila se arrastra; los botones ↑/↓ mueven sin arrastre | E | `sortable-list.e2e › touch` |
| DS-54 | Una `ResponseStatusCard` en `responses` | Llegan 30 respuestas en 2 s | El número llega a 30 con `OdometerNumber` y se hace un solo anuncio en esos 2 s (máximo uno cada 5 s) | U | `response-status-card.spec` |
| DS-55 | `JoinCodeDisplay` en `panel`, `bar` y `fullscreen` con un código vencido | Se renderiza | Las tres leen el código dígito por dígito; con el código vencido muestran "El código venció" y "Renovar", y el QR sigue visible | U | `join-code-display.spec` |
| DS-56 | Un `CountdownRing` `lg` y uno `compact` | Corren hasta 0 | `role=timer` sin anuncios por segundo, solo a los 10 s, a los 5 s y en 0; el `lg` muestra la × con hover o foco y el `compact` no | U, E | `countdown-ring.spec` |
| DS-57 | `SlideRail` con `layout="grid"` | Se navega con las flechas y se reordena con Space + flechas | Las 4 flechas mueven la selección; Space + flechas reordena; el menú contextual es el mismo del riel e incluye "Mover antes" y "Mover después" | E | `slide-rail.e2e › grid` |
| DS-58 | `Chip.Group` de selección única con 6 chips `filter` | Se usan ←/→ | La selección se mueve con un solo tab stop; el elegido tiene `aria-checked=true` y ✓ | U | `chip.spec › filter` |
| DS-59 | Cada componente de las fichas del 27-nov | Corre la prueba de tamaño de toque | Todo control mide ≥ 24 × 24 px y, en las vistas del participante, ≥ 44 × 44 px (WCAG 2.5.8) | E | `a11y.e2e › target-size` |
| DS-60 | `SortableList`, `SlideRail`, `Slider`, `FileDropzone`, `ColorPicker` y `Carousel` | Se usan sin arrastrar | Cada uno se puede operar con un solo toque, clic o el teclado, sin gestos de arrastre (WCAG 2.5.7) | E | `a11y.e2e › dragging` |
| DS-61 | Un `NumberInput` de 5 a 300 s con valor 30 | Se escribe 999 y se sale del campo | Mientras se escribe no se ajusta; al salir queda 300, el borde pasa a `warning` 1,5 s, aparece "El máximo es 300 s" asociado por `aria-describedby`, se anuncia una vez "Se ajustó a 300. El máximo es 300 segundos" y se emite un solo `onChange(300)` (P-114) | U, E | `number-input.spec › clamp max` |
| DS-62 | El mismo `NumberInput` | Se escribe 2 y Enter; luego se borra todo y se sale; luego se escribe 12,5 y se sale | 2 → 5 con "El mínimo es 5 s"; vacío → vuelve al último valor válido con "Escribe un número entre 5 y 300"; 12,5 → 13 con "Solo números enteros" | U | `number-input.spec › clamp min, empty, integer` |
| DS-63 | Un `NumberInput` con ayuda de ajuste visible | Se sigue con el foco en el campo 10 s y después se vuelve a escribir | La ayuda no se va mientras el campo tiene foco; desaparece al volver a editar; ↑/↓ en el máximo no lo pasan ni muestran ayuda | U | `number-input.spec › helper lifecycle` |
| DS-64 | Un `NumberInput` con `steppers` de 5 a 600 con `step` 5 | Se escribe 47 y se sale del campo | Queda 45 con "Se ajusta de a 5"; + en 600 está deshabilitado | U | `number-input.spec › steppers step` |
| DS-65 | El editor en el layout compacto (800 px) con el historial vacío y luego tras borrar la opción «Rojo» | Se mira la barra; se presiona ⌘Z (Ctrl+Z) fuera de un campo y después ⌘⇧Z (Ctrl+Y en Windows) | Vacío: los dos botones con `aria-disabled` y `Tooltip` "Nada para deshacer"; ⌘Z restaura «Rojo», el foco va a la opción y se anuncia "Se deshizo: Borrar opción «Rojo»"; ⌘⇧Z la vuelve a borrar y se anuncia "Se rehizo: …"; el `Tooltip` muestra el `Kbd` según el sistema | E | `undo-redo.e2e` |
| DS-66 | El foco en el título de una slide con tipeo nuevo | Se presiona ⌘Z dentro del campo y después se sale del campo y se presiona ⌘Z | Dentro del campo deshace solo el tipeo (nativo); fuera, todo el tipeo de esa edición se deshace como un solo paso | E | `undo-redo.e2e › text field` |
| DS-67 | Un `UndoToast` "Se borró la slide 4" | Aparece mientras el foco está en el riel; se llega a "Deshacer" con Tab y se presiona Enter | El foco no se mueve al aparecer; con hover o foco no se cierra; Enter restaura la slide en su lugar y el `Toast` se cierra; sin tocarlo se cierra a los 5.000 ms ±100 | U, E | `toast.spec › undo` |
| DS-68 | Un `ImagePicker` en la pestaña "Fotos" | Se escribe "biblioteca", se recorre la grilla con flechas y se presiona Enter | La búsqueda sale tras 300 ms sin tipeo y anuncia "{N} resultados"; un solo tab stop en la grilla; cada miniatura se lee con su alt y su autor; Enter aplica la imagen con el alt precargado, cierra el diálogo y devuelve el foco a la `FloatingToolbar` | E | `image-picker.e2e › search` |
| DS-69 | La pestaña "Subir" | Se sube una imagen de 16 MB, después un .bmp y después un .heic de 3 MB | 16 MB: "La imagen supera 15 MB" sin subir; .bmp: "Ese formato no está permitido"; .heic: se sube, se aplica y aparece el `A11yNotice` "Esta imagen no tiene texto alternativo" | E | `image-picker.e2e › upload` |
| DS-70 | La pestaña "GIFs" con y sin reducción de movimiento | Se renderiza la grilla y se enfoca una miniatura | Ningún GIF se anima solo en la grilla; con foco o hover se anima y hay control de pausa; con reducción de movimiento nunca se anima | E | `image-picker.e2e › gifs` |
| DS-71 | Un `ImageCropper` con proporción "Del layout" | Se mueve el marco con → (×3) y Shift + → sobre una manija; se escribe ancho 150 % en el campo; se presiona Esc | El marco se mueve 3 % y la manija agranda 10 % manteniendo la proporción; 150 % se ajusta a 100 % con "El máximo es 100 %"; Esc descarta el recorte y el foco vuelve a "Recortar" | U, E | `image-cropper.spec` |
| DS-72 | Un `LayoutPicker` abierto al agregar la primera imagen | Se mira y se navega con flechas y Enter | "Imagen a la derecha" está elegida; un solo tab stop; las flechas se mueven en la grilla de 2 × 4; cada opción se lee con su nombre; al elegir, el `SlideCanvas` reacomoda con `layoutShift` 250 ms ±20 (sin animación con reducción de movimiento) | U, E | `layout-picker.spec` |
| DS-73 | Un `ResultsModePicker` de una slide nueva | Se mira y se presiona "Aplicar a todas" en una presentación de 12 slides con 1 quiz | "Al hacer clic" está elegida con "Recomendado" en el nombre accesible; se aplica a las 11 compatibles (el quiz no cambia) y aparece un `UndoToast` de 15.000 ms ±100 con el conteo ("… a 11 slides") cuyo "Deshacer" devuelve los modos anteriores | U, E | `results-mode-picker.spec` |
| DS-74 | El "?" del editor | Se abre "Centro de ayuda", se elige una categoría y un video, y se presiona Esc dos veces | El `HelpCenterDialog` abre con foco en la búsqueda; el video no arranca solo y tiene subtítulos y transcripción; el primer Esc vuelve a la lista o cierra según el foco, y al cerrar el foco vuelve al "?" | E | `help-center.e2e` |
| DS-75 | El editor con el foco en el canvas y luego en un campo de texto | Se presiona "?" (Shift + /) | Con foco fuera de un campo abre el `ShortcutsDialog`; dentro de un campo escribe "?" y no abre nada; el diálogo lista todos los comandos del registro con atajo, con `Kbd` del sistema, y la búsqueda filtra | U, E | `shortcuts-dialog.spec` |
| DS-76 | La preferencia "Atajos de una tecla" apagada | Se presionan "?" y B en el editor y en la presentación, y ⌘Z | "?" y B no hacen nada; ⌘Z sigue funcionando (WCAG 2.1.4) | E | `shortcuts.e2e › single key off` |
| DS-77 | Una presentación a 1440 px con el `ParticipantViewPanel` | Se abre el panel, se presiona "Ampliar" y se recarga | El panel mide 400 px y la slide se achica sin recorte ni scroll; "Ampliar" intercambia las áreas con `layoutShift`, tiene `aria-pressed=true` y se anuncia; tras recargar se recuerda el modo y la ampliación; las respuestas de prueba del panel no suman resultados | E | `participant-view.e2e` |
| DS-78 | Un `StarRating` `input` sin valor | Se llega con Tab, se usan → (×3) y Space, y en otra prueba se toca la 5.ª estrella en táctil | Un solo tab stop; queda en 3 con "3 de 5 estrellas, Buena" leído y la etiqueta visible; el toque elige 5; cada estrella tiene ≥ 44 × 44 px; la vacía tiene contraste ≥ 3:1; se puede no calificar | U, E | `star-rating.spec` |
| DS-79 | Una imagen sin texto alternativo y un color de texto con contraste 2,8:1 | Se suben y se eligen en el editor | Aparece un `A11yNotice` por cada uno, anunciado una sola vez; "Agregar texto alternativo" lleva el foco al campo y "Es decorativa" guarda `alt=""` y cierra el aviso; la miniatura del riel muestra el punto de aviso; guardar y presentar no se bloquean | E | `a11y-notice.e2e` |
| DS-80 | `NumberInput`, `StarRating`, `UndoRedoButtons`, `ImagePicker`, `ImageCropper`, `LayoutPicker`, `ResultsModePicker`, `HelpMenu`, `ShortcutsDialog` y `ParticipantViewPanel` | Corren axe, la prueba de tamaño de toque y la de arrastre | Sin violaciones serias en claro y oscuro; todo control ≥ 24 × 24 px (≥ 44 × 44 en el celular); el recorte se puede hacer sin arrastrar (WCAG 2.5.7, 2.5.8) | E | `a11y.e2e › decisiones 27-nov` |
| DS-81 | Un `ActionSheet` `grid` de 8 ítems con "Ocultar" deshabilitado, abierto desde la tarjeta de la slide 3 | Se recorre con flechas, se toca "Ocultar" y se presiona Esc | El foco inicial está en "Editar"; las flechas se mueven en las 4 direcciones con un solo tab stop; "Ocultar" se enfoca, tiene `aria-disabled` y al tocarlo muestra un `Toast` con su motivo; Esc cierra y el foco vuelve a la tarjeta; cada ítem mide ≥ 44 × 44 px | U, E | `action-sheet.spec` |
| DS-82 | Un `ActionSheet` con "Duplicar" cuyo PUT responde 500 | Se toca "Duplicar"; en otra prueba, se usa solo un lector de pantalla | El ítem pasa a `loading`, la hoja queda abierta y aparece el `Toast` de error; el botón "Cerrar" está visible en el encabezado desde que se abre, mide 44 × 44 px y cierra sin deslizar | E | `action-sheet.e2e › failure` |
| DS-83 | Un `PersistentSheet` en 60 % a 375 × 812 | Se toca el asa tres veces; luego, con el foco en el asa, ↑, Fin y ↓; luego se recarga | 40 → 60 → 90 → 40 %; ↑ pasa al siguiente, Fin a 90 % y ↓ a 60 %; el asa es `role=slider` con `aria-valuetext` "60 % del alto" y el cambio se anuncia; tras recargar se recuerda la última altura; la vista previa se reescala sin recorte | U, E | `persistent-sheet.spec` |
| DS-84 | Un `PersistentSheet` en 40 % sobre la vista previa | Se toca un elemento de la vista previa y después se enfoca un campo del panel con el teclado en pantalla | Lo de atrás responde al toque (sin overlay ni foco atrapado); con el teclado el panel sube a 90 % y el campo enfocado queda visible por encima; al cerrar el teclado vuelve a 40 %; arrastrar el contenido hace scroll y no mueve el panel | E | `persistent-sheet.e2e › keyboard` |
| DS-85 | Un `Sheet` `size="full"` con el catálogo de slides a 375 px | Se desliza hacia abajo sobre la grilla, se presiona Atrás del navegador y se vuelve a abrir y se presiona Esc | Deslizar hace scroll y no cierra; Atrás y Esc cierran y el foco vuelve al "+"; ocupa 100 `dvh` con las áreas seguras y la × mide 44 × 44 px | E | `sheet.e2e › full` |
| DS-86 | Un `Sheet` `side="left"` de 232 px abierto desde el chip "3 / 12" a 800 px | Se mira el foco; se presiona Esc; se vuelve a abrir y se toca fuera; se vuelve a abrir y se desliza a la izquierda | El foco inicial está en la slide 3; el chip tiene `aria-expanded=true` mientras está abierto; las tres formas cierran sin cambiar la selección y el foco vuelve al chip; entra con translateX en `base` (solo fade con reducción de movimiento) | E | `sheet.e2e › left` |
| DS-87 | Un `SlideRail` `layout="stack"` de 12 slides en táctil | Se toca una tarjeta; se desliza sin esperar; se mantiene 200 ms y se arrastra la 3 hasta el borde inferior y se suelta en la posición 9 | El toque selecciona y llama a `onActivate`; deslizar hace scroll; el arrastre empieza a los 200 ms, hace autoscroll cerca del borde, marca el destino con una línea `primary`, emite un solo `onReorder` y anuncia "Soltaste la slide 3 en la posición 9 de 12" | E | `slide-rail.e2e › stack touch` |
| DS-88 | Un `SlideRail` `layout="stack"` con teclado físico y con lector de pantalla | Con el foco en la slide 2: Space, ↓, Space; y por separado "Mover abajo" en el `ActionSheet` | Las dos formas dejan la slide en la posición 3 sin arrastrar (WCAG 2.5.7); cada tarjeta se lee "Slide 2 de 12, {tipo}: {título}" y la seleccionada tiene `aria-current="true"` | U, E | `slide-rail.spec › stack keyboard` |
| DS-89 | Un `AutosaveIndicator` `compact` con `feedback="toast"` y otro con `feedback="tooltip"` | Pasa a Guardando… por 200 ms, después a Error y se toca cada uno | Con 200 ms no se muestra Guardando…; Error cambia el ícono (no solo el color) y se anuncia una vez; `toast` muestra un `Toast` con "Reintentar"; `tooltip` reintenta la cola al toque; el nombre accesible es el texto del estado; mide 44 × 44 px con `pointer: coarse` | U, E | `autosave-indicator.spec › compact` |
| DS-90 | El editor a 1280, 800 y 375 px | Se mira la pantalla y se busca `UndoRedoButtons` | Ningún ancho muestra un aviso de "usa una pantalla más grande"; a 1280 están visibles en la barra superior, a la derecha del `AutosaveIndicator` `full`, y ⌘Z también funciona (P-176); a 800 están en la barra a la derecha del `AutosaveIndicator` `compact`; a 375 están en el encabezado de la pantalla de edición (44 × 44 px) y como primeros ítems del ⋯ superior de la lista; al redimensionar de 1280 a 375 el historial se conserva | E | `undo-redo.e2e › layouts` |
| DS-91 | Un `ScaleChart` de 1 a 5 con la afirmación A: respuestas 5, 4, 4, 3 y 2 saltos, y la B con 1 salto, con "Se pueden saltar" activado | Se renderiza en español | El relleno de A llega a 4,0 y el badge dice "4,0"; la curva de A tiene su pico en 4; A muestra "2 saltos" y B "1 salto"; las curvas usan la misma escala vertical; el texto accesible de A es "…: promedio 4,0 de 5, 4 respuestas, 2 saltos"; con "Se pueden saltar" apagado no hay contador | U | `scale-chart.spec` |
| DS-92 | Un `ScaleChart` en vivo con promedio 3,0 | Llegan dos actualizaciones seguidas (3,5 y 4,0); en otra prueba, con reducción de movimiento; y se presiona "Ver como tabla" | El relleno crece en 750 ms ±50 desde su valor actual sin saltos y el badge se desliza con `layoutShift`; con reducción de movimiento se ve el valor final sin animar; no hay anuncios por cada voto; la tabla muestra conteos por valor, promedio y saltos | E | `scale-chart.e2e › live` |
| DS-93 | Un `WordResults` `view="tiered"` con energía ×10, foco ×6, calma ×5, paz ×4, sol ×2 y 40 palabras ×1 | Se renderiza y se presiona "Mostrar más" | "Más popular": energía (`TieredWordChip` `lg`); "También destacadas": foco y calma (≥ 5 = ⌈50 % de 10⌉, `md`); "Otras respuestas": paz, sol y las de ×1 (`sm`, las de ×1 `dimmed`), 30 visibles; "Mostrar más" muestra las 12 restantes, tiene `aria-expanded` y se anuncia | U | `word-results.spec › tiered` |
| DS-94 | Un `WordResults` `view="tiered"` donde todas las palabras tienen frecuencia 1, y otro con una palabra oculta en la Fase 5 | Se renderiza y corre axe | Con frecuencia máxima 1, "Más popular" contiene esas palabras y no hay sección vacía visible; la oculta no aparece; cada chip se lee "{palabra}, N respuestas"; las `dimmed` tienen contraste ≥ 4,5:1; cada nivel tiene encabezado y lista | U, E | `word-results.spec › tiered a11y` |
| DS-95 | `ActionSheet`, `PersistentSheet`, `ResponseFocusView`, `Sheet` (`full`, `left`), `SlideRail` `stack`, `AutosaveIndicator` `compact`, `ScaleChart`, `WordResults` y `TieredWordChip` | Corren axe, la prueba de tamaño de toque y la de arrastre, a 320 px y en claro y oscuro | Sin violaciones serias; todo control ≥ 44 × 44 px en el layout móvil del editor; todo gesto tiene alternativa de un toque o de teclado (WCAG 2.5.7, 2.5.8); sin scroll horizontal de la página a 320 px | E | `a11y.e2e › editor pantallas chicas` |
| DS-96 | Un `ResponseFocusView` abierto en la respuesta 3 de 12, con la vista del presentador en otra ventana | Se presiona →, se elige "Ocultar respuesta" en el ⋯ y se presiona Esc | → pasa a "4 de 12" y se anuncia; la otra ventana muestra la misma respuesta en < 1 s; ocultar pasa a la siguiente y el rótulo dice "4 de 11"; Esc cierra el modo foco sin salir de la presentación y el foco vuelve a la tarjeta de origen | E | `response-focus-view.e2e` |
| DS-97 | Un `ResponseFocusView` en la última respuesta, que es la única visible | Se mira, se presiona → y se oculta desde otra ventana | "Siguiente" está deshabilitado y → no hace nada; al ocultarse, el modo foco se cierra y se ve el muro vacío; el muro estuvo `inert` mientras estaba abierto; con reducción de movimiento, los cambios son solo fade ≤ 150 ms | U, E | `response-focus-view.spec › edges` |


#### Revisión UX (27-nov, P-177)

Criterios de la revisión UX aprobada en P-176 y P-177 y de los componentes de 2FA de la Fase 10 (P-171, P-172).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| DS-98 | Un `JoinCodeDisplay` `panel` | Se recorre con Tab, se presiona Enter en "Copiar link" y corre axe | La tarjeta no es un botón ni tiene `tabindex`; Tab pasa por "Copiar link" y después por la × (botones hermanos, ninguno dentro de otro); Enter copia el link y muestra el `Toast` "Link copiado"; axe no reporta `nested-interactive` | U, E | `join-code-display.spec › panel` |
| DS-99 | Un `ScaleChart` `size="stage"` con 10 afirmaciones | Se proyecta en ventanas de 1920 × 1080 y de 1280 × 720, y se presiona → | Las dos ventanas muestran el mismo layout escalado (sin breakpoints CSS); ningún texto mide menos del 2,5 % del alto (24 px a 1080); la primera página tiene 6 filas y "Afirmaciones 1–6 de 10"; → muestra las 4 restantes y, en la última página, → va a la slide siguiente | E | `scale-chart.e2e › stage` |
| DS-100 | Una `ResponseStatusCard` en `responses` con 12 de 30, proyectada | Se renderiza a 1920 × 1080 y a 800 × 450, y luego se corta la conexión | Mismo layout en coordenadas de diseño en las dos ventanas (no cambia de tamaño por breakpoint) y texto ≥ 2,5 % del alto; sin conexión el número queda en 12 con "Sin conexión" e ícono, y al reconectar se actualiza desde el snapshot | U, E | `response-status-card.spec › stage offline` |
| DS-101 | La biblioteca con 8 presentaciones seleccionadas | Se mueven a «Clases»; en otra prueba, se eliminan para siempre desde la papelera | Mover muestra un `UndoToast` "Se movieron 8 presentaciones a «Clases»" que dura 15.000 ms ±100 y cuyo "Deshacer" las devuelve; eliminar para siempre pide un `ConfirmDialog` con el conteo ("Eliminar 8 presentaciones para siempre") y no muestra `UndoToast` (P-176) | U, E | `undo-toast.spec › bulk` |
| DS-102 | Un `ActionSheet` con 9 acciones disponibles, y otro para un elemento sin acciones | Se abre | Con 9 se muestra en `list` con encabezados de sección, no en `grid`; sin acciones no se abre ninguna hoja y aparece el `Toast` "No hay acciones para esta slide"; "Cerrar" está visible desde que se abre | U | `action-sheet.spec › layout and empty` |
| DS-103 | Reducción de movimiento activa | Se marca un `Checkbox`, se arrastra el `Slider`, se presionan una `ChoiceCard` y un ítem de `ActionSheet`, se activa un `IconButton`, se abre un `Accordion` y se elige un avatar | `getAnimations()` no registra animaciones de `transform`, escala, rotación ni alto a ninguna duración, solo opacity y color ≤ 150 ms; cada ficha con transform tiene su story con reducción de movimiento | E | `motion.e2e › reduced by property` |
| DS-104 | Un `UpsellContent` `page` mientras carga el plan mínimo, y otro cuya consulta del plan falla | Se renderiza; después se abre el `UpgradeDialog` en los dos casos y se presiona Esc | Cargando: `Skeleton` en el badge y el título, con "Ver planes" habilitado; error: "Esta función es parte de un plan pago" con "Ver planes" y sin badge; el `UpgradeDialog` se cierra con Esc en los dos casos | U | `upsell-content.spec › states` |
| DS-105 | Un `NumberInput` con `steppers` en el diálogo de comprar licencias | Se presiona + mientras el precio se recotiza | El campo y los botones siguen habilitados y enfocables; el contenedor tiene `aria-busy=true` y el total muestra "Actualizando precio…"; solo el botón de pago espera; al llegar el precio, `aria-busy` vuelve a `false` | U | `number-input.spec › steppers busy` |
| DS-106 | Un `OptionGroup` `grid` de 3 columnas con 8 ítems, el 5 elegido y el 7 deshabilitado | Se llega con Tab y se usan ↓, →, Fin, Inicio y la inicial de un ítem | Un solo tab stop, que cae en el 5; ↓ va al 8; las flechas se mueven por fila y columna; Fin e Inicio van a los extremos; la letra salta por nombre; el 7 recibe foco y lee su motivo pero Enter no lo elige; sin `loop`, → en el último no hace nada | U | `option-group.spec › keyboard` |
| DS-107 | `AvatarPicker`, `LayoutPicker`, `ColorPicker`, `ThemeCard`, `ResultsModePicker`, `StarRating` y `Chip.Group` con un ítem elegido | Se enfoca otro ítem y después el elegido | Los siete usan `OptionGroup`; el elegido muestra ✓ o borde interior y el enfocado el anillo de foco por fuera, distintos en la captura; el elegido con foco muestra los dos; en `ColorPicker` el ✓ tiene contraste ≥ 3:1 con el color de la muestra | E | `option-group.visual › selected vs focus` |
| DS-108 | Un `PersistentSheet` con los `snapPoints` por defecto | Se renderiza a 375 × 812 y a 812 × 375 | A 812 de alto el asa tiene `aria-valuemin` 40 y `aria-valuemax` 90; a 375 de alto, `aria-valuemin` 60 y `aria-valuemax` 90, e Inicio lleva a 60 | U | `persistent-sheet.spec › aria from snap points` |
| DS-109 | La consola en staging con el tiempo real desconectado y un pago vencido | Se renderiza el `BannerSlot` y luego se reconecta | El aviso de entorno se ve siempre en su carril; en el carril de estado se ve solo el `ConnectionBanner` y, al reconectar, el `PlanBanner`; el aviso de entorno nunca se oculta ni cambia de lugar | I | `banner-slot.spec › environment lane` |
| DS-110 | Un `WordResults` con la misma data en `view="cloud"` y en `view="tiered"`, con una palabra de 60 caracteres | Se presiona "Ver como tabla" en cada vista; se enfoca el chip cortado; en táctil se lo toca dos veces | Las dos tablas son idénticas (palabra, conteo y nivel); el chip cortado es enfocable y su `Tooltip` muestra el texto completo; el primer toque lo expande en varias líneas y el segundo lo vuelve a cortar; el nombre accesible tiene el texto completo | U, E | `word-results.spec › views and truncation` |
| DS-111 | Un `SidebarNav` `expanded` con 4 grupos y 12 ítems en una ventana de 600 px de alto, y otro para un rol sin ítems habilitados en un grupo | Se hace scroll y se tabula hasta el último ítem | El encabezado y el pie quedan fijos y solo la zona de grupos hace scroll; el ítem enfocado se desplaza a la vista; el grupo sin ítems habilitados no se renderiza | E | `sidebar-nav.e2e › overflow and empty` |
| DS-112 | El editor completo con un `UndoToast` visible, con mouse y con `pointer: coarse` | Se mira la esquina inferior derecha | El `Toast` y las barras flotantes no se superponen con la zona reservada del "?"; el "?" mide 40 × 40 px con mouse y 44 × 44 px con `pointer: coarse` | E | `help-menu.e2e › reserved zone` |
| DS-113 | Un `JoinCodeInput` con 8 dígitos que está validando | Se mira el estado y se presiona Backspace | El campo no tiene `disabled`, sigue enfocado y tiene `aria-busy=true` con un spinner; Backspace borra un dígito y cancela la validación en curso | U | `join-code-input.spec › validating` |
| DS-114 | Un `Carousel` de 8 tarjetas | Se presiona "Siguiente" dos veces | La tarjeta 3 tiene `aria-current="true"` y las demás no; la paginación dice "3 de 8" y el punto 3 está activo; con 0 tarjetas el carrusel no se renderiza | U | `carousel.spec › current` |
| DS-115 | Un `FolderTree` sin carpetas, y otro donde falla la carga de los hijos de una carpeta | Se renderiza y se expande la carpeta | Sin carpetas se ve "Todavía no hay carpetas"; al fallar, dentro del nivel aparece "No pudimos cargar las carpetas" con "Reintentar", que vuelve a pedir los hijos; el árbol sigue navegable con el teclado | U | `folder-tree.spec › empty and error` |
| DS-116 | `DevicePreview`, la lista de `ThemeCard`, el catálogo de `AvatarPicker` y la imagen de un `ImageCropper` | Falla la carga de cada uno | Ninguno queda en `Skeleton` infinito: cada uno muestra su error con "Reintentar"; el `AvatarPicker` deja seguir con el avatar por defecto y el `ImageCropper` deshabilita "Aplicar" y conserva el recorte anterior | U | `error-states.spec › 27-nov` |
| DS-117 | Una opción de una slide de opción múltiple | Se agrega una imagen a la opción | Se abre el `ImagePicker` con `target="option"` (sin layout) y su pestaña "Subir" usa `FileDropzone` `panel`; ningún componente renderiza un `FileDropzone` `compact` | U, I | `image-picker.spec › option target` |
| DS-118 | Un `OtpInput` vacío con el foco | Se pega "123 456"; en otra prueba se escriben 6 dígitos y el servidor responde que el código no es correcto | El pegado reparte los 6 dígitos y dispara un solo `onComplete("123456")`; mientras verifica, el campo sigue enfocado, sin `disabled` y con `aria-busy=true`; ante el error, las 6 casillas pasan a `danger`, se anuncia una vez "El código no es correcto" con `role=alert`, el foco sigue en el campo y el contenido queda seleccionado para reescribirlo | U | `otp-input.spec` |
| DS-119 | Un `OtpInput` en un celular | Se enfoca y el sistema ofrece el código recibido | Es un único `input` con `inputmode="numeric"`, `autocomplete="one-time-code"` y `maxlength` 6; se abre el teclado numérico; el autocompletado llena las 6 casillas; el texto mide ≥ 16 px; axe sin violaciones | E | `otp-input.e2e › mobile` |
| DS-120 | Un `QrCode` del alta de TOTP con `secret` | Se renderiza en tema oscuro, se presiona "Mostrar clave" y después "Copiar clave" | El QR es negro sobre blanco con margen de 4 módulos y tiene `role=img` con el texto alternativo de su uso; la clave está oculta hasta "Mostrar clave" (`aria-expanded`), se ve agrupada de a 4 en `font-mono` y "Copiar clave" la copia sin espacios, pasa a "Copiada" por 2 s y anuncia "Clave copiada"; a 375 px la clave va antes que el QR | U, E | `qr-code.spec` |

## Alias de componentes en las specs

Nombres que usan las specs y que no son canónicos en este documento. Una pasada posterior los renombra en las specs; hasta entonces, el nombre de la derecha es el que se implementa. Además, las marcas "componente nuevo" de las tablas de controles ya no aplican: todos esos componentes están en el catálogo.

| Nombre en la spec | Dónde aparece | Nombre canónico | Nota |
|---|---|---|---|
| `MetricAccordion` | Fase 7 (P7, fila de métrica) | `Accordion` con `type="single"` y aspecto `metric` | Mismo acordeón que FAQ y Mi cuenta |
| `FaqAccordion` | Fase 10.1 | `Accordion` con `type="multiple"` y aspecto `plain` | Su motion literal (200 ms `cubic-bezier(0,0,0.2,1)`, chevron 150 ms) se reemplaza por los tokens del `Accordion` |
| `TemplateCarousel` | Fase 10.1 | `Carousel` con `TemplateCard` | Los ~850 ms con resorte pasan a `motion.duration.slow` + `motion.ease.panel` |
| `DeviceMockup` | Fase 10.1 | `DevicePreview` con `mode="demo"` | Laptop o celular con `device` |
| `SlideGrid` | Fase 2 (vista de grilla) | `SlideRail` con `layout="grid"` | Mismo dnd-kit y menú contextual |
| `ScalesChart` | Fase 6 (arquitectura del frontend) | `ScaleChart` | Con la visualización de P-139, no puntos |
| `FilterChip` | Fase 10 (galería de plantillas) | `Chip` variante `filter` dentro de `Chip.Group` | — |
| `UpgradeBadge` | Fase 2 (F2-64, F2-67, F2-68) | `PaidFeatureBadge` | — |
| `Badge` + `PaidFeatureBadge` juntos | Fase 10 (estrella de Plantillas del equipo) | `PaidFeatureBadge` | Es una variante de `Badge`; basta con el nombre canónico |
| `ExpiryBanner` | Fase 8 (franja de plan), Fase 8.1 | `PlanBanner` (prioridad 3) | `PlanBanner` es un preset de `Banner` |
| `EnvironmentBanner` | Fase 8.2 | `Banner` (tono warning, aviso de entorno) | — |
| `TrialCountdownChip` | Fase 10.1 | `Badge` de plan en prueba | Mismo chip que la barra superior de la app (Fase 8) |
| "selector de color con HEX" | Fase 10 (editor de temas) | `ColorPicker` `inline` | Texto suelto, sin nombre de componente |
| "zona de carga" | Fase 10 (editor de temas, Mi cuenta) | `FileDropzone` | Texto suelto, sin nombre de componente |
| "barra `warning` suave" de la vista previa | Fase 2 (P2.16) | `InlineNotice` tono warning | — |
| "chip con estrella" / "★" en textos | Fases 2, 3, 7, 10 | `PaidFeatureBadge` | — |
| `QuantityStepper` | Fase 8 (comprar licencias), Fase 3 (P-108) | `NumberInput` con `steppers` | Fusión de P-177; misma regla de ajuste (P-114) |
| `UpsellPanel` | Fases 8 y 10 | `UpsellContent` con `container="page"` o `"inline"` | Fusión de P-177 |
| `UpgradeModal` | Fases 2, 3, 7, 8, 8.1 y 10 | `UpgradeDialog` (preset de `Dialog` que monta `UpsellContent` `container="dialog"`) | Fusión y renombre de P-177 |
| `HelpCenterModal` | Fases 2 y 10 | `HelpCenterDialog` | Renombre de P-177; sale de `packages/ui` a las composiciones de pantalla |
| `ResizableSheet` | Fase 2 (P2.25d) | `PersistentSheet` | Renombre de P-177 |
| `WordCloud` | Fases 5 y 7 | `WordResults` con `view="cloud"` | Fusión de P-177 |
| `TieredWordList` | Fase 7 (P7.4a) | `WordResults` con `view="tiered"` | Fusión de P-177 |
| `RankedWordChip` | Fase 7 | `TieredWordChip` | Renombre de P-177 |
| `ResultsLockBanner` | Fases 2, 3 y 4 | `ResultsLockNotice` (preset de `InlineNotice`) | Renombre de P-177 |
| `ResultsModeSelector` | Fases 2 y 3 | `ResultsModePicker` | Renombre de P-177 |
| `revealOnRowHover` (prop de `Checkbox`) | Fases 7 y 10 | `revealOnHover` | Renombre de P-177 |
| `FileDropzone` `compact` (imagen por opción) | Fase 2 | `ImagePicker` con `target="option"` | P-177: la variante se elimina |

Nombres que **no** son alias y se mantienen: `ConnectionBanner` y `PlanBanner` (presets de `Banner`), `ResultsLockNotice` (preset de `InlineNotice`) y `BlankScreen` (preset de `Dialog` `fullscreen`). Las composiciones de pantalla (`AppShell`, `TemplatesModal`, `BuySeatsDialog`, el header y las secciones del sitio de marketing, entre otras) no son del DS: ver [[#Composiciones de pantalla que no son del DS]].

## Verificación

- [ ] Storybook publicado con todo el catálogo y las tres condiciones (claro, oscuro, reducción de movimiento).
- [ ] Comparar en video, lado a lado, la referencia y Tribu en cuatro momentos: menú de nueva slide, unión de un avatar, reveal del quiz y ranking. La sensación debe ser equivalente; los números de DS-03 a DS-07, iguales.
- [ ] Correr el lint sobre una pantalla con `transition-all` para ver que falla.
- [ ] Revisar con `ux-advisor` las fichas del 27-nov (DS-24 a DS-60) sobre el mockup de la Fase 1 antes de implementarlas.
- [ ] Revisar con `ux-advisor` las fichas de las decisiones P-102 a P-128 (DS-61 a DS-80): `ImagePicker`, `ImageCropper` y `LayoutPicker` sobre el mockup del editor, y `StarRating` sobre la pantalla final del celular.
- [ ] Revisar con `ux-advisor` las fichas de P-118, P-139 y P-142 (DS-81 a DS-97): `ActionSheet`, `PersistentSheet` y `SlideRail` `stack` sobre un mockup del editor a 375 px, `ScaleChart` sobre la slide de escala, `ResponseFocusView` sobre el muro de respuestas abiertas y `WordResults` sobre Resultados.
- [ ] Revisar con `ux-advisor` los cambios de la revisión UX del 27-nov (P-176, P-177; DS-98 a DS-117) y las fichas de `OtpInput` y `QrCode` (DS-118 a DS-120) sobre el mockup de Mi cuenta de la Fase 10.
