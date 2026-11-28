---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Editor y opción múltiple en vivo (Fase 2)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

## Depende de

[[Spec - Sesión en vivo y unión por código]]: presentación, sesión, participante, puertos `RealtimeGateway`/`RealtimeClient`/`KeyValueStore`/`RateLimiter` y el relay después del commit.

**Queda sin resolver al terminar**: la navegación entre slides en vivo. En esta fase la sesión muestra la slide desde la que se presentó; el ritmo completo llega en la Fase 3.

## Flujos de usuario

**F2.1 — Editor.** Tiene tres zonas:
- **Miniaturas** a la izquierda, con "+ Nueva slide", lista numerada y botón de grilla.
- **Lienzo** central, editable directamente sobre la slide.
- **Panel** derecho, con "Editar" y "Diseño".

En la esquina inferior derecha está el botón de ayuda "?", con videos y guías, el diálogo de atajos y el centro de ayuda (P-119, P2.20). Todo cambio de contenido o estructura se puede deshacer y rehacer con ⌘Z y ⌘⇧Z desde un historial global del editor (P-115, R2.11, P2.21).

"+ Nueva slide" abre un catálogo agrupado ("Preguntas", "Quiz", "Contenido"); los tipos de fases futuras aparecen deshabilitados con "Pronto". En esta fase se pueden crear **Opción múltiple** y **Texto**.

**F2.2 — Edición sobre el lienzo.**
- **Título**: al hacer clic aparece una barra flotante con tamaño (Grande/Normal/Chico), negrita, cursiva, subrayado, link, color del tema y un anillo de caracteres restantes (máximo 250, P-116).
- **Opción**: al hacer clic aparece una barra con reordenar (← →), marcar como correcta (si la slide tiene respuestas correctas, P-123), borrar y caracteres restantes (máximo 150, P-116). Un "+" en el borde agrega una opción (mínimo 2, máximo 10).
- El guardado es automático, con un debounce de 500 ms, y el indicador muestra "Guardado".

**F2.3 — Panel de opción múltiple.**
- Visualización: barras, dona, torta o puntos.
- "Permitir elegir varias" y, debajo, "Máximo de selecciones" (por defecto, sin límite; P-113).
- "Mostrar porcentajes".
- "Marcar respuestas correctas": sin puntaje; la correcta se revela al mostrar los resultados (P-123).
- **"Mostrar respuestas"** con tres modos (P-110): **En vivo** (los resultados se ven en la pantalla compartida a medida que llegan), **Al hacer clic** (por defecto: el presentador los revela) y **Privadas** (solo los ve el presentador, nunca la pantalla compartida). Tiene "Aplicar a todas".
- **Diseño**: imagen de contenido (subida propia, banco de fotos, ilustraciones o GIFs, con recorte y 8 diseños; P-117), color de fondo, color del texto y logo. Los avisos de accesibilidad aparecen en el punto donde se edita: falta de texto alternativo y color sin contraste (P-121).
- **Instrucciones de unión**: mostrar código, tipo QR o barra, y aplicar a todas las slides.

**F2.4 — Orden y gestión de slides.**
- Arrastrar miniaturas para reordenar.
- Clic derecho: Duplicar (⌘D), Copiar, Pegar, Eliminar, Ocultar al presentar y Nueva slide.
- Vista de grilla con zoom.

**F2.5 — Votar en vivo.**
- El participante ve las opciones como tarjetas (radio o checkbox), toca "Enviar" y recibe "¡Gracias! Recibimos tu respuesta". Con un máximo de selecciones, ve "Elige hasta N opciones" y no puede marcar más (P-113).
- En la pantalla del presentador las barras crecen animadas y se ve "N de M respondieron".

**F2.6 — Reglas cuando hay resultados.**
- Al volver de presentar, y cada vez que se abre el editor de una presentación con resultados, aparece el banner "Tienes resultados de N participantes · Ver resultados · Borrar resultados" (P-111, P2.19). N cuenta participantes sumados de todas las sesiones, igual que el número de la pestaña "Resultados" (P-120). "Borrar resultados" pide confirmación y reusa el borrado de la Fase 7.
- No se puede borrar una opción ni cambiar a un tipo incompatible. El tooltip dice "Borra los resultados para hacer este cambio".
- Editar el texto de una opción sí se permite.

### Pantallas en detalle

Sale del [[Relevamiento detallado - Editor]] (27-nov). Se toma el comportamiento y la estructura de la referencia; los estilos salen del [[Sistema de diseño y biblioteca de componentes]] y los textos son propios. Las medidas son proporciones para un viewport de escritorio de 1440 × 900; los criterios que las fijan están en F2.8. Los paneles por tipo de Nube, Abierta, Escalas, Ranking y Q&A están en las Fases 5 y 6; los del quiz, en la 4; Temas y Plantillas, en la 10; Comentarios y Compartir, en la 9.

**Atajos**: donde dice ⌘, en Windows y Linux es Ctrl. Los tooltips y menús muestran la tecla que corresponde a la plataforma.

#### P2.1 — Marco del editor (mapa general)

**Mapa de zonas** (escritorio ≥ 1280 px):

| Zona | Posición y tamaño | Contenido |
|---|---|---|
| Barra superior | Arriba, todo el ancho, 64 px de alto, `surface` con borde inferior `border` | Ver P2.3 |
| Banner de plan | Encima de la barra superior, solo cuando la Fase 8 lo pide | Fuera de esta spec (Fase 8) |
| Fondo de trabajo | Debajo de la barra, `bg`, con 16 px de margen | Contiene rail, lienzo y paneles |
| Rail de slides | Izquierda, 184 px de ancho, alto completo, scroll propio | Ver P2.4 |
| Lienzo | Centro, 16:9, el mayor tamaño que entra entre el rail y el panel con 16 px de margen | `SlideCanvas` editable (P2.7 y P2.8) |
| Pie del lienzo | Debajo del lienzo, centrado | Asa "Notas del orador" (P2.15) y, a la derecha, botón QR (F2-73) |
| Panel derecho | 328 px de ancho, entre el lienzo y el riel de paneles; oculto por defecto | `SidePanel` (P2.10 a P2.13) |
| Riel de paneles | Derecha, 56 px de ancho; íconos de 48 × 48 | Ver P2.10 |
| Esquina inferior izquierda | 32 × 32, debajo del rail | Botón de vista de grilla (P2.5) |
| Esquina inferior derecha | 32 × 32, debajo del riel de paneles | Botón de ayuda "?" (P2.20) |
| Banner de resultados | Arriba del lienzo, con el ancho del lienzo, solo si la presentación tiene resultados | `InlineNotice` preset `ResultsLockNotice` (P2.19) |

- Al abrir o cerrar el panel derecho, el lienzo se reacomoda con `layoutShift` (`motion.duration.base`, `motion.ease.standard`) y `AutoFitText` recalcula.
- **Escritorio angosto (960–1279 px)**: el panel derecho se superpone al lienzo en lugar de empujarlo, con `shadow-panel`; el rail mantiene 184 px (P2.23).
- **Menos de 960 px** (P-118, R2.14): el editor nunca se bloquea. De 600 a 959 px se usa el layout compacto (P2.24) y hasta 599 px, el layout móvil (P2.25). La tabla de paridad de acciones está en P2.22.

**Estados de la pantalla**:

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando | `Skeleton` en rail (5 miniaturas), lienzo (bloque 16:9) y barra superior (nombre) (F2-56) | — |
| Vacía (0 slides) | P2.2 | "¿Qué quieres crear?" |
| Error al cargar (5xx o red) | `EmptyState` centrado en el fondo de trabajo, sin rail ni panel | "No pudimos abrir la presentación" · "Revisa tu conexión e inténtalo de nuevo." · Botón "Reintentar" |
| Sin permiso o inexistente (404, F2-05) | `EmptyState` | "Esta presentación no existe o no tienes acceso" · Botón "Ir al inicio" |
| Solo lectura (rol de la Fase 9) | Lo define F9.4 | — |
| Sin conexión | `ConnectionBanner` arriba del lienzo e indicador "Sin conexión" (P2.17) | "Reconectando…" |
| Límite del plan | Cada control pago muestra `PaidFeatureBadge` y abre `UpgradeDialog` (F2-68, F2-123) | Lo define la Fase 8 |
| Límite de slides (100) | "+ Nueva slide" deshabilitado con tooltip (F2-04, F2-121) | "Llegaste al máximo de 100 slides" |

#### P2.2 — Estado vacío (presentación sin slides, P-20)

**Mapa de zonas**: el lienzo muestra un `EmptyState` centrado: título arriba al centro (`font-display` 24), botón principal debajo. El rail muestra una sola miniatura en blanco sin número. El riel de paneles queda con Editar, Diseño, Interactividad y Comentarios deshabilitados; Temas y Plantillas, activos.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Título "¿Qué quieres crear?" | Centro del lienzo, tercio superior | `EmptyState` | — | — | — | — |
| "Empezar de cero" | Debajo del título, centrado | `Button` secondary lg con ícono de lápiz | normal, hover, focus, cargando | Clic | Abre el catálogo (P2.6) anclado al botón (F2-79) | Enter |
| "Usar una plantilla" | A la derecha de "Empezar de cero" | `Button` secondary lg | normal, hover, focus | Clic | Abre el modal de plantillas de la Fase 10 (F10.5). Hasta que exista la Fase 10, no se muestra | — |
| Vista previa / Presentar | Barra superior | `Button` / `SplitButton` | disabled | — | Tooltip "Agrega una slide para continuar" (F2-78) | — |

**Estados**: cargando y error como en P2.1. No aplica límite del plan.

#### P2.3 — Barra superior

**Mapa de zonas**: izquierda: volver, nombre con ubicación debajo, chevron de opciones y configuración. Centro: pestañas "Editar" y "Resultados". Derecha: indicador de guardado, Deshacer y Rehacer (P-176), colaboradores (Fase 9), compartir con participantes, Vista previa y Presentar.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Volver | Izquierda, 32 × 32 | `IconButton` ghost, tooltip "Volver al inicio" | normal, hover, focus | Clic | Va a `/app` después de vaciar la cola de guardado (F2-82) | — |
| Nombre de la presentación | Junto a Volver | `Input` variante inline (sin borde hasta el foco; anillo de foco 2 px) | normal, hover (fondo `surface-sunken`), focus, error | Clic, escribir | Renombra; Enter o blur guardan, Esc revierte; actualiza el `<title>` de la pestaña (F2-80). Máximo 150; vacío repone "Presentación sin título" (F2-81) | Enter, Esc |
| Ubicación | Debajo del nombre, texto 12 `fg-muted` con ícono de carpeta | `Button` ghost sm | normal, hover, focus | Clic | Abre la carpeta en la biblioteca (Fase 10); antes de la Fase 10, muestra "Mis presentaciones" sin acción | — |
| Opciones de la presentación (chevron) | Junto al nombre | `IconButton` + `Menu` | normal, hover, focus, abierto | Clic | Menú de F2-64 (P2.3a) | — |
| Configuración (⚙) | Junto al chevron | `IconButton` filled + `Popover` | normal, hover, focus, abierto | Clic | Popover P2.3b | — |
| Pestaña "Editar" | Centro | `SegmentedTabs` (2 segmentos) | seleccionado | — | Vista del editor | — |
| Pestaña "Resultados" | Centro | `SegmentedTabs` + `Badge` con el número | normal, hover, focus | Clic | Abre los resultados de la presentación (Fase 7). El badge muestra participantes sumados de todas las sesiones; con 0, en `fg-muted` (F2-83) | — |
| Indicador de guardado | Derecha, antes de los avatares | `AutosaveIndicator` | Guardando…, Guardado, Sin conexión, Error | Clic en "Reintentar" (solo en Error) | Reintenta la cola (F2-17, P2.17) | — |
| Deshacer / Rehacer | Derecha, después del indicador de guardado | `UndoRedoButtons` (`IconButton` ×2 con `Tooltip` "Deshacer «acción» (⌘Z)" / "Rehacer «acción» (⌘⇧Z)") | normal, hover, focus, disabled (pila vacía) | Clic | Igual que ⌘Z / ⌘⇧Z (P2.21, P-176, F2-203) | ⌘Z / ⌘⇧Z |
| Colaboradores y "+" | Derecha | `AvatarStack` + `IconButton` | Fase 9 | Clic | Diálogo de la Fase 9 (F9.1) | — |
| Compartir con participantes | Derecha | `IconButton`, tooltip "Compartir con participantes" | normal, hover, focus | Clic | Diálogo de R3.10 (Fase 3); antes de la Fase 3, muestra el código y el link de la Fase 1 | — |
| Vista previa | Derecha | `Button` secondary sm | normal, hover, focus, disabled (0 slides) | Clic | P2.16 (F2-65) | — |
| Presentar | Derecha, al final | componente nuevo `SplitButton` (primary) | normal, hover, focus, disabled (0 slides), cargando | Clic en la parte principal | Presenta desde la slide seleccionada (F2-57) | — |
| Chevron de Presentar | Mitad derecha del `SplitButton` | `SplitButton` + `Menu` | normal, hover, focus, abierto | Clic | "Presentar" y "Vista del presentador" (F3-63) | — |

En el layout compacto la barra se reduce y las acciones secundarias pasan a un menú ⋯ (P2.24); en el móvil, a la barra de P2.25a.

**P2.3a — Menú "Opciones de la presentación"**: `Menu` de 264 px, ítems de 36 px con ícono: Renombrar (pone el foco en el nombre) · Mover… · Duplicar · separador · sección "Descargar": PDF ★ · Elegir slides ★ · separador · Eliminar (`danger`, abre `ConfirmDialog` "Eliminar presentación" con el nombre). Los ★ muestran `PaidFeatureBadge` en Free y abren `UpgradeDialog` (F2-64).

**PDF desde el editor (P-143)**: "PDF" y "Elegir slides" son el mismo PDF de Resultados (Fase 7, F7.2 y P7.6): `POST /api/presentations/:id/exports` con `format = PDF` y `sessionId = null` (todas las sesiones), el mismo entitlement `results.export.pdf`, el diálogo "Elegir slides" de la Fase 7 (P7.7) y el mismo progreso: `Toast` "Estamos preparando tu archivo…", después "Tu archivo está listo" con "Descargar" o "No pudimos generar el archivo." con "Reintentar", y el aviso `results.export_ready` en la campana. Sin sesiones, el PDF sale con las slides y "Sin respuestas todavía" en cada pregunta. Se exige la acción VIEW.

**P2.3b — Popover "Configuración"** (`Popover` de ~320 px anclado al ⚙):

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Idioma de los participantes" | Primera fila, con `Tooltip` (?) "El idioma de los botones y mensajes que ven en el celular" | `Select` | normal, focus, abierto, guardando | Elegir "Automático (idioma de cada participante)" o un idioma activo | Guarda `participantLocale` (F3-64) y muestra "Guardado" (F2-84) | Flechas, Enter |
| Cerrar | Clic afuera o Esc | `Popover` | — | — | Cierra y devuelve el foco al ⚙ | Esc |

El filtro de lenguaje vive en el panel Interactividad (P-27, F5). **Estados**: si el guardado falla, el `Select` vuelve al valor anterior y aparece `Toast` error "No pudimos cambiar el idioma. Inténtalo de nuevo".

#### P2.4 — Rail de slides

**Mapa de zonas**: arriba, "+ Nueva slide" a lo ancho (152 × 40). Debajo, la lista con scroll propio: cada ítem mide 68 px de alto, con el número (12, `fg-muted`) a la izquierda y la miniatura 16:9 de 100 × 56 (`radius-sm`). Con muchas slides el rail hace scroll; la seleccionada siempre se trae a la vista.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "+ Nueva slide" | Arriba del rail | `Button` dark md con ícono "+" | normal, hover, focus, abierto (el "+" rota a "×", F2-49), disabled (100 slides) | Clic | Abre o cierra el catálogo (P2.6) | — |
| Miniatura | Lista | `SlideThumbnail` (renderiza `SlideCanvas`) | normal, hover (borde `border`), focus (anillo 2 px), seleccionado (outline `primary` 2 px), oculta (atenuada con ícono de ojo tachado, F2-30), arrastrando (`shadow-pop`) | Clic | Selecciona la slide, `?slide=` cambia, el lienzo cambia al instante (F2-50) | ↑ / ↓ (F2-85) |
| Arrastrar | Miniatura | `SlideRail` (dnd-kit) | arrastrando, destino marcado con línea `primary` | Arrastrar y soltar | Reordena con un único PUT (F2-24) | Espacio + flechas + Espacio; Esc cancela (F2-87) |
| Menú contextual | Miniatura | `ContextMenu` | — | Clic derecho, Shift+F10 o tecla de menú | P2.4a | — |
| Eliminar con teclado | Miniatura enfocada | — | — | Supr o Retroceso | Igual que Eliminar del menú (F2-86) | Supr |

**P2.4a — Menú contextual de la miniatura** (`ContextMenu` de 264 px; atajos alineados a la derecha):

| Ítem | Atajo | Estado | Resultado |
|---|---|---|---|
| Copiar | ⌘C | — | Copia la slide al portapapeles de slides (F2-71) |
| Duplicar | ⌘D | — | Copia inmediatamente después, seleccionada, sin resultados (F2-26) |
| Pegar | ⌘V | disabled si el portapapeles está vacío (F2-71) | Inserta después de la seleccionada |
| Eliminar | Supr | — | Sin resultados, borra al instante; con resultados, `ConfirmDialog` (F2-28) |
| — separador — | | | |
| Nueva slide | — | disabled con 100 slides | Abre el catálogo e inserta después de esta slide |
| Ocultar al presentar / Mostrar al presentar | — | disabled si es la única visible: "No puedes ocultar todas las slides" (F2-88) | Alterna `hidden` (F2-30) |
| Comentar | — | Solo desde la Fase 9 | Abre el panel Comentarios en esta slide |

En el layout compacto el rail se pliega en un chip "n / N" que abre un cajón superpuesto (P2.24); en el móvil se reemplaza por la lista vertical y la hoja de acciones (P2.25a y P2.25b).

**Estados del rail**: cargando con `Skeleton` miniatura ×5; vacío como en P2.2; si un reordenamiento falla, la lista vuelve al orden anterior con `listReorder` y aparece `Toast` error "No pudimos mover la slide. Inténtalo de nuevo".

#### P2.5 — Vista de grilla

**Mapa de zonas**: reemplaza al rail y al lienzo. Grilla de miniaturas grandes con el número debajo de cada una, con scroll vertical. Abajo a la izquierda, una barra con "Vista de lista", "Alejar" (−) y "Acercar" (+).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Botón de grilla | Esquina inferior izquierda del editor | `IconButton` filled, tooltip "Vista de grilla" | normal, hover, focus | Clic | Abre la grilla (F2-31) | — |
| Miniatura | Grilla | componente nuevo `SlideRail` `layout="grid"` (variante del `SlideRail` en grilla; mismo dnd-kit y menú contextual) | como en P2.4 | Clic | Selecciona | Flechas en las 4 direcciones |
| Abrir slide | Miniatura | — | — | Doble clic o Enter | Vuelve al editor con esa slide seleccionada (F2-91) | Enter |
| Arrastrar | Miniatura | `SlideRail` `layout="grid"` | como en P2.4 | Arrastrar | Reordena (F2-31) | Espacio + flechas |
| "Alejar" / "Acercar" | Barra inferior | `IconButton` ×2 | disabled en 6 y en 2 columnas | Clic | Cambia de 2 a 6 columnas (por defecto 4); se recuerda por usuario (F2-91) | ⌘− / ⌘+ no se capturan (son del navegador) |
| "Vista de lista" | Barra inferior | `IconButton`, tooltip "Vista de lista" | normal, hover, focus | Clic | Vuelve al editor | Esc |

**Estados**: cargando con `Skeleton` miniatura; los demás heredan P2.1. En el layout compacto el botón de grilla está al pie del cajón de slides (P2.24); en el móvil, la grilla tiene 2 columnas fijas y sin zoom (P2.25f).

#### P2.6 — Catálogo "+ Nueva slide"

**Mapa de zonas**: `Popover` de 416 × hasta 614 px anclado debajo de "+ Nueva slide", con scroll interno y × arriba a la derecha. Grupos con encabezado (14, `fg-muted`) y un (?) con tooltip: "Preguntas", "Quiz" y "Contenido". Cada grupo es una grilla de 2 columnas de botones de 184 × 48 con ícono de color de 32 px y nombre. Mientras el puntero o el foco está sobre un tipo habilitado, el lienzo muestra a la derecha una vista previa grande de ese tipo con datos de ejemplo y una burbuja con la descripción (F2-92).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Tipo habilitado (Opción múltiple, Texto) | Grilla | `SlideTypeCatalog` (ítem) | normal, hover (`surface-sunken`), focus, cargando | Clic o Enter | Crea la slide después de la seleccionada (o la primera si no hay), la selecciona y cierra el catálogo (F2-03) | Flechas, Enter |
| Tipo de una fase futura | Grilla | ítem con `Badge` "Pronto" | disabled (`aria-disabled`, enfocable) | Clic | No hace nada; tooltip "Llega pronto" (F2-02, F2-94) | — |
| (?) del grupo | Encabezado | `Tooltip` | hover, focus | — | Explica el grupo (F2-75) | — |
| Cerrar (×) | Arriba a la derecha | `IconButton` | normal, hover, focus | Clic | Cierra sin crear y devuelve el foco (F2-93) | Esc |

Descripciones de cada tipo (propias): Opción múltiple "Ofrece opciones y mira cómo vota la sala"; Texto "Muestra un título y un texto para acompañar tu charla". Las de los tipos de las Fases 4 a 6 las escribe cada fase. **Estados**: si crear falla, `Toast` error "No pudimos crear la slide. Inténtalo de nuevo" y el catálogo sigue abierto; con 100 slides el catálogo no abre (F2-121).

#### P2.7 — Lienzo: título y barra de formato

**Mapa de zonas**: arriba del lienzo, la etiqueta del encabezado (si existe, F2-70) en texto chico; debajo, el título con `AutoFitText`. Al seleccionarlo, un recuadro `primary` de 2 px lo rodea y la `FloatingToolbar` aparece 8 px debajo (≈ 400 × 48, `radius-sm`, `shadow-panel`). Si no entra debajo, se ubica arriba.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Título | Lienzo | `AutoFitText` editable (`contenteditable`, `aria-label` "Título de la slide") | normal, hover (borde punteado), seleccionado, editando, error (límite) | Clic o Enter | Entra en edición; placeholder "¿Cuál de estas…?" en opción múltiple, "Escribe un título" en Texto | Enter entra, Esc sale (F2-95) |
| Tamaño | Barra, primer control | `Select` (96 px) | normal, abierto | Elegir | Grande / Normal / Chico, cada uno mostrado en su tamaño (F2-96) | — |
| Negrita, Cursiva, Subrayado, Tachado | Barra | `IconButton` toggle ×4 | normal, hover, focus, seleccionado | Clic | Aplica la marca al texto seleccionado (F2-07, F2-67) | ⌘B, ⌘I, ⌘U, ⌘⇧X |
| Enlace | Barra | `IconButton` + `Popover` con `Input` | normal, seleccionado, error | Clic con texto seleccionado | Popover "Pega o escribe un enlace" + "Aplicar" (F2-97) | ⌘K |
| Color | Barra | componente nuevo `ColorPicker` (P2.9) | normal, abierto | Clic | Abre el selector | — |
| Caracteres | Barra, al final | `CharCounterRing` (máximo 250, P-116) | normal, warning (≤ 25 restantes), limit | — | "Quedan N caracteres" (F2-08) | — |

**Estados**: con 250 caracteres, el anillo queda en `danger` y aparece "Máximo 250 caracteres" debajo de la barra; un pegado que excede se recorta a 250 con ese mismo aviso. Si el color elegido no tiene contraste suficiente con el fondo, el botón Color muestra un punto `warning` y aparece el aviso de P-121 (F2-158).

#### P2.8 — Lienzo: opciones de opción múltiple y barra de la opción

**Mapa de zonas**: las opciones ocupan la mitad inferior del lienzo como columnas de igual ancho, cada una con su barra (color `option-N`) y su etiqueta debajo. Al seleccionar una opción, un borde `primary` redondeado rodea toda la columna, aparece un botón "+" circular de 32 px en su borde derecho y la `FloatingToolbar` de la opción debajo.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Etiqueta de la opción | Debajo de cada barra | texto editable (`aria-label` "Opción N") | normal, hover, seleccionado, editando, vacía ("Opción N" en `fg-muted`) | Clic o Enter | Edita; Enter no crea otra opción ni salto de línea (F2-98) | Tab pasa a la siguiente |
| "+" del borde | Borde derecho de la columna seleccionada | `IconButton` filled primary 32 px, tooltip "Agregar opción después" | oculto con 10 opciones (F2-12), hover, focus | Clic | Inserta una opción vacía a continuación y la pone en edición (F2-99) | — |
| Color de la opción ★ | Barra de la opción | `ColorPicker` + `PaidFeatureBadge` | normal, disabled en Free (abre `UpgradeDialog`) | Clic | Color propio de la opción (F2-68) | — |
| Imagen de la opción | Barra de la opción | `IconButton` + `ImagePicker target="option"` en `Popover` | normal, cargando, con imagen | Clic | Sube o elige del banco y asigna la imagen (F2-62, F2-208) | — |
| Mover a la izquierda / derecha | Barra de la opción | `IconButton` ×2 | disabled en los extremos (F2-11) | Clic | Reordena y persiste | — |
| Respuesta correcta | Barra de la opción, solo con "Marcar respuestas correctas" activo | `IconButton` toggle (✓), tooltip "Marcar como correcta" / "Marcar como incorrecta" | normal, hover, focus, seleccionado (✓ en `success`) | Clic | Alterna `isCorrect`; la columna muestra un `Badge` ✓ (correcta) o × (incorrecta) junto a la etiqueta (F2-162) | — |
| Borrar | Barra de la opción | `IconButton` destructive | disabled con 2 opciones ("Mínimo 2 opciones", F2-13) o con resultados (F2-45) | Clic | Borra al instante, sin confirmación (F2-100) | — |
| Caracteres | Barra, al final | `CharCounterRing` (máximo 150, P-116) | normal, warning (≤ 15), limit | — | "Quedan N caracteres" | — |

**Estados**: con resultados, aparece arriba el banner de resultados (P2.19, F2-44) y los controles bloqueados llevan tooltip "Borra los resultados para hacer este cambio". Sin votos, la visualización de barras muestra 0; dona, torta y puntos muestran datos de ejemplo con el chip "Datos de ejemplo" (F2-102). Borrar una opción sin resultados no pide confirmación porque se puede deshacer con ⌘Z (P2.21).

#### P2.9 — Selector de color

**Mapa de zonas**: `Popover` de ~244 px. Arriba, "Colores del tema": 8 muestras de 24 px (Fondo, Texto, Opción 1 a 6) en una fila que hace wrap. Abajo, "Más colores ★". En el plan pago, "Más colores" abre una segunda vista con área de saturación y brillo, slider de tono, campo HEX, botón copiar y cuentagotas.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Muestra del tema | Fila superior | `ColorPicker` (muestra, con `Tooltip` del nombre) | normal, hover, focus, seleccionado (anillo 2 px) | Clic | Aplica el color como referencia al token del tema (F2-106) | Flechas, Enter |
| "Más colores ★" | Debajo | `Button` ghost + `PaidFeatureBadge` | normal; en Free abre `UpgradeDialog` | Clic | Abre la vista libre (F2-67) | — |
| Campo HEX | Vista libre | `Input` | normal, focus, error | Escribir | Aplica en vivo un HEX válido de 3 o 6 dígitos; inválido: "Usa un color HEX, por ejemplo #1A2B3C" (F2-105) | Enter |
| Cuentagotas | Vista libre | `IconButton` | oculto si el navegador no tiene EyeDropper | Clic | Toma un color de la pantalla | — |
| Volver | Vista libre, arriba | `IconButton` "←" | — | Clic | Vuelve a los colores del tema | — |

Componente nuevo `ColorPicker`: el DS no tiene selector de color y lo usan la barra de formato, la opción, el panel Diseño y el editor de temas de la Fase 10.

#### P2.10 — Riel de paneles y panel derecho

**Mapa de zonas**: riel vertical de 56 px a la derecha, íconos de 48 × 48 (`radius-sm`), con un separador entre el grupo de la slide y el de la presentación. El panel abierto mide 328 px, `surface`, `radius-sm`, con encabezado (título 16 + × "Cerrar") y scroll propio. Las secciones se separan con una línea `border`; los encabezados de sección van en 14/600.

| Ícono (tooltip) | Panel | Grupo | Desde |
|---|---|---|---|
| Lápiz ("Editar") | P2.11 / P2.12 | Slide | Fase 2 |
| Paleta ("Diseño") | P2.13 | Slide | Fase 2 |
| Burbuja ("Comentarios") | F9.5 | Slide | Fase 9 |
| — separador — | | | |
| Mano ("Interactividad") | F3.8 | Presentación | Fase 3 |
| Rodillo ("Temas") | F10.6 | Presentación | Fase 10 |
| Diseños ("Plantillas") | Modal F10.5 | Presentación | Fase 10 |

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Ícono del riel | Riel | `IconButton` con `Tooltip` | normal, hover, focus, seleccionado (fondo `primary` suave e ícono `primary`), disabled (0 slides) | Clic | Abre su panel; si ya estaba abierto, lo cierra (F2-107) | — |
| Cerrar (×) | Encabezado del panel | `IconButton` | normal, hover, focus | Clic | Cierra el panel y el lienzo se agranda | Esc con el foco en el panel |

El panel abierto se mantiene al cambiar de slide y la última pestaña se recuerda por usuario (`SidePanel`). Al crear la primera slide desde el estado vacío, se abre "Editar" (F2-108). **Estados**: cargando con `Skeleton` línea ×6 dentro del panel; un error al guardar un campo deja el campo con su valor anterior y `Toast` "No pudimos guardar el cambio. Inténtalo de nuevo".

#### P2.11 — Panel Editar: opción múltiple

**Mapa de zonas**: secciones en este orden, de arriba abajo: Pregunta · Respuestas · Instrucciones de unión · Más ajustes (acordeón cerrado).

| Control | Sección | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Tipo de slide | Pregunta | `Combobox` con ícono de color por tipo | normal, abierto, opciones incompatibles disabled con resultados (F2-47) | Elegir | Cambio compatible al instante (F2-63); incompatible sin resultados pide confirmación (F2-109) | Flechas, Enter |
| Visualización | Pregunta | `SegmentedTabs` (4: Barras, Dona, Torta, Puntos, con ícono y `Tooltip`) | normal, hover, focus, seleccionado | Clic | Cambia el gráfico del lienzo al instante (F2-18) | Flechas |
| "Permitir elegir varias" | Respuestas | `Toggle` | on/off | Clic | El celular muestra checkboxes y "Puedes elegir varias opciones" (F2-110) | Espacio |
| "Máximo de selecciones" | Respuestas, debajo de "Permitir elegir varias"; solo visible con ese toggle activo | `NumberInput` con `steppers` (mínimo 2, máximo = cantidad de opciones; vacío = "Sin límite") | normal, focus, ajustado (texto de ayuda visible), disabled | Escribir o usar − / + | Guarda `maxSelections`; vacío guarda `null` (sin límite). Un valor fuera de rango se ajusta al salir del campo con ayuda visible (R2.10, F2-139, F2-142) | ↑ / ↓ |
| "Mostrar porcentajes" | Respuestas | `Toggle` | on/off | Clic | Los números del lienzo pasan a "0 %" (F2-19) | Espacio |
| "Marcar respuestas correctas" | Respuestas | `Toggle` | on/off | Clic | Activa los badges ✓ / × en las opciones del lienzo y el botón "Respuesta correcta" en la barra de cada opción (R2.13, F2-162) | Espacio |
| "Mostrar respuestas" + "Aplicar a todas" | Sección propia "Mostrar respuestas", debajo de Respuestas | `RadioGroup` (3) + `Button` ghost sm | normal, hover, focus, seleccionado | Elegir | "En vivo", "Al hacer clic" (seleccionado por defecto, con `Badge` "Recomendado") o "Privadas", cada uno con una línea de ayuda (R2.12, F2-131); "Aplicar a todas" pide confirmación (F2-72, F2-112, F2-133) | Flechas |
| "Mostrar instrucciones de unión" + "Aplicar a todas" | Instrucciones de unión | `Toggle` + `Button` ghost sm | on/off | Clic | Muestra u oculta el bloque de unión al presentar (F3-67) | Espacio |
| Tipo de instrucciones | Instrucciones de unión | `Select` | QR (defecto en preguntas) / Barra (defecto en contenido) | Elegir | QR: botón QR en el pie del lienzo; Barra: franja "Entra en tribu.app/join · código" abajo a la derecha del lienzo (F2-111) | — |
| "Etiqueta del encabezado" | Más ajustes | `Input` + `CharCounterRing` (80) | normal, focus, limit | Escribir | Placeholder "Tema de la slide"; aparece chica arriba del título (F2-70, F2-113) | — |
| "Información para participantes" | Más ajustes | `Textarea` + `CharCounterRing` (300) | normal, focus, limit | Escribir | Ayuda "Solo se ve en los celulares"; placeholder "Agrega contexto o instrucciones" (F2-70, F2-113) | — |

Ayudas de "Mostrar respuestas" (textos propios): En vivo "Todos ven los resultados a medida que llegan"; Al hacer clic "Tú decides cuándo mostrarlos"; Privadas "Solo tú los ves, en la vista del presentador". Con "En vivo" y respuestas correctas marcadas, aparece debajo el `InlineNotice` warning "Con respuestas en vivo, la correcta se ve desde el primer voto" con la acción "Cambiar a Al hacer clic" (F2-164). Con "Marcar respuestas correctas" activo y ninguna opción marcada, `InlineNotice` info "Marca al menos una respuesta correcta" (no bloquea).

**Estados**: con resultados, el `Combobox` de tipo muestra los incompatibles deshabilitados con el tooltip de F2-47; el resto del panel sigue editable (R2.4), incluido marcar correctas (R2.13).

#### P2.12 — Panel Editar: slide de Texto (contenido)

**Mapa de zonas**: Pregunta → "Tipo de slide" (mismo `Combobox`); Presentación → "Animar ítems de la lista" (P-122); Instrucciones de unión (por defecto Barra); Más ajustes (solo "Etiqueta del encabezado"). No tiene sección Respuestas. En el lienzo, título arriba y cuerpo debajo, dividido en 0 a 3 columnas de igual ancho (P-122, P-175). Con 0 columnas la slide muestra solo el título y, en el editor (no al presentar ni en el celular), un `Button` ghost "Agregar columna" debajo del título. Cada columna tiene su propia `FloatingToolbar`:

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Cuerpo | Lienzo, debajo del título | texto enriquecido editable (`aria-label` "Texto de la slide") | normal, vacío ("Haz clic para agregar texto"), editando, limit | Clic o Enter | Edita (F2-127) | Enter, Esc |
| Estilo de bloque | Barra del cuerpo | `Select` | Título, Encabezado 1, 2, 3, Cuerpo | Elegir | Cambia el bloque actual | `# `, `## `, `### ` al inicio de línea |
| Negrita, Cursiva, Tachado | Barra | `IconButton` toggle ×3 | seleccionado | Clic | Marca | ⌘B, ⌘I, ⌘⇧X |
| Color | Barra | `ColorPicker` | — | Clic | P2.9 | — |
| Alineación | Barra | `IconButton` + `Menu` (izquierda, centro, derecha) | seleccionado | Elegir | Alinea el bloque | — |
| Listas | Barra | `IconButton` + `Menu` (viñetas, numerada) | seleccionado | Elegir | Convierte el bloque | `- ` y `1. ` al inicio de línea |
| Enlace | Barra | como en P2.7 | | | F2-97 | ⌘K |
| Caracteres | Barra, al final | `CharCounterRing` (800 por columna) | normal, warning (≤ 80), limit | — | F2-128 | — |
| "+" del borde | Borde derecho de la columna seleccionada | `IconButton` filled primary 32 px, tooltip "Agregar columna después" | oculto con 3 columnas | Clic | Inserta una columna vacía a continuación y la pone en edición (F2-160) | — |
| Mover columna ← / → | Barra de la columna | `IconButton` ×2 | disabled en los extremos | Clic | Reordena las columnas | — |
| Borrar columna | Barra de la columna | `IconButton` destructive | normal, hover, focus (también con una sola columna: deja la slide solo con título, P-175) | Clic | Borra al instante; se deshace con ⌘Z (P2.21, F2-207) | — |
| "Animar ítems de la lista" | Panel Editar, sección Presentación | `Toggle` | on/off, disabled sin listas en el cuerpo (tooltip "Agrega una lista para animarla") | Clic | Al presentar, cada avance muestra el siguiente ítem de lista (F2-161) | Espacio |

La slide Instrucciones (P-26) se crea desde la Fase 3 (F3-71) y aparece "Pronto" en el catálogo de esta fase.

#### P2.13 — Panel Diseño

**Mapa de zonas**: secciones Imagen de contenido · Colores · Logo, y al final el enlace "Volver a colores del tema".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Imagen de contenido" (+) | Imagen | `IconButton` | normal; con imagen: miniatura + "Cambiar" + papelera "Quitar imagen" | Clic | Abre el subpanel P2.14 | — |
| "Imagen de fondo ★" | Colores | `Button` ghost + `PaidFeatureBadge` | en Free abre `UpgradeDialog` (F2-68) | Clic | Plan pago: abre P2.14 en modo fondo | — |
| "Color de fondo", "Color del texto" | Colores | `ColorPicker` | normal, abierto | Elegir | Aplica a la slide; contraste < 4,5:1 muestra aviso sin bloquear (F2-21) | — |
| "Mostrar logo ★" | Logo | `Toggle` con estrella | on y disabled en Free (F2-68) | Clic | Plan pago: oculta el logo | — |
| "Volver a colores del tema" | Al final | `Button` ghost sm | disabled si la slide no tiene colores propios (F2-114) | Clic | F2-69 | — |

**Estados**: aviso de contraste inline debajo del selector: "El contraste es bajo (X:1). Puede costar leerlo" (mismo texto que DS-21). Avisos puntuales de accesibilidad (P-121, F2-158, F2-159): la fila "Imagen de contenido" muestra un ícono `warning` con tooltip "Falta el texto alternativo" si la imagen no lo tiene; el mismo aviso de contraste aparece junto a cualquier `ColorPicker` del editor (título, cuerpo, opción) cuyo color no alcance 4,5:1 sobre el fondo para texto o 3:1 para barras y gráficos. Ningún aviso bloquea ni se acumula en un puntaje.

#### P2.14 — Subpanel "Imagen de contenido" y barra de la imagen

Sale de P-117: imágenes como la referencia.

**Mapa de zonas**: reemplaza el contenido del panel con encabezado "← Imagen de contenido ×". Debajo, `Tabs` subrayadas: **Subir · Fotos · Ilustraciones · GIFs**.
- **Subir**: zona de carga punteada a lo ancho del panel (~200 px de alto) con la ayuda debajo.
- **Fotos, Ilustraciones y GIFs**: `Input` de búsqueda arriba (placeholder "Busca fotos", "Busca ilustraciones", "Busca GIFs") y una grilla de 2 columnas con scroll infinito; sin búsqueda muestra una selección inicial del proveedor. En Fotos, cada resultado lleva el crédito del autor al pasar el puntero o con el foco (y siempre visible con `pointer: coarse`); las ilustraciones no llevan crédito.
- **Proveedores (P-173)**: Fotos sale de **Unsplash** y GIFs de **GIPHY**; Tenor no se usa. Atribución de Unsplash: "Foto de {autor} en Unsplash", con link al perfil del autor y a Unsplash (ambos con `utm_source=tribu&utm_medium=referral`), en el ítem de la grilla y en el crédito de la slide (F2-196, F2-197). La pestaña GIFs muestra al pie el logo "Powered by GIPHY" (F2-199). Al insertar una foto de Unsplash, el backend llama una sola vez a su endpoint de descarga (`download_location`); buscar o pasar el puntero no lo llama (F2-198). GIPHY se consulta siempre con `rating=pg` (solo `g` o `pg`, F2-154).
- **Ilustraciones (P-178)**: set propio curado de fuentes CC0 o de dominio público (Open Peeps, Humaaans, Open Doodles u otras CC0 verificadas), de ~150 a 300 piezas SVG o PNG servidas desde el storage de Tribu (el deploy las publica en `BlobStorage` bajo el prefijo `illustrations/`). No hay proveedor externo, ni claves, ni límite de tasa, ni atribución obligatoria en la UI. El catálogo está versionado en el repo: `assets/illustrations/catalog.json` (por pieza: `id`, `file`, `tags.es`, `tags.en`, `source`, `license`) y `assets/illustrations/LICENSES.md` con la procedencia de cada fuente, como la música (P-174). El build falla si una pieza no tiene licencia `CC0` o `public-domain` registrada en el manifiesto y en `LICENSES.md`, si le faltan etiquetas en español o en inglés, si el archivo no existe o si un `id` se repite (F2-209). La búsqueda es local, sin red externa: normaliza mayúsculas y tildes ("Árbol", "arbol" y "ARBOL" dan lo mismo) y busca por prefijo de palabra en las etiquetas de los dos idiomas (F2-210). Sin búsqueda muestra las piezas en el orden del catálogo. Sin resultados, la grilla muestra "No encontramos ilustraciones para «{búsqueda}». Prueba con otra palabra, por ejemplo «persona» o «idea»" (F2-211). Al elegir una, la slide referencia el archivo del storage sin copiarlo y el texto alternativo se prellena con la primera etiqueta en español (F2-212).
- **Crédito en la slide**: una foto de Unsplash aplicada muestra en la esquina inferior del lienzo, la miniatura grande, la presentación y el celular el texto 12 "Foto: {autor} / Unsplash" con los dos links (no clicables en la presentación proyectada). Un GIF de GIPHY no lleva crédito por autor en la slide.
- **Búsqueda, caché y límites**: debounce de 300 ms en el navegador; el backend guarda en caché cada página por (proveedor, tipo, búsqueda, página) durante 1 h y sirve de la caché sin llamar al proveedor (F2-200). Si el proveedor agota su límite de tasa (Unsplash 403 con `X-Ratelimit-Remaining: 0`, GIPHY 429), la API responde 503 `STOCK_PROVIDER_RATE_LIMITED` con `Retry-After` y la grilla muestra "El banco de imágenes no responde, prueba en unos minutos" (F2-201); las búsquedas ya cacheadas siguen respondiendo y Subir sigue funcionando.
- **En el lienzo**: el diseño por defecto es "Imagen a la derecha": la imagen a sangre ocupando un cuarto del ancho.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Pestañas | Debajo del encabezado | `Tabs` | normal, hover, focus, seleccionado | Clic | Cambia la fuente; recuerda la última por usuario | Flechas |
| Zona de carga | Subir | componente nuevo `FileDropzone` | normal, arrastrando encima (borde `primary`), cargando (barra de progreso), error | Arrastrar o clic | Sube por `POST /api/assets` (R2.8) y aplica la imagen (F2-115, F2-149) | Enter abre el selector |
| Ayuda | Debajo de la zona | texto `fg-muted` | — | — | "PNG, JPG, WebP, SVG, GIF, AVIF o HEIC · hasta 15 MB" | — |
| Búsqueda | Fotos, Ilustraciones, GIFs | `Input` `search` | normal, focus, cargando (spinner a la derecha) | Escribir | Busca con debounce de 300 ms por `GET /api/stock-media` (F2-150); en Ilustraciones, sobre el catálogo local, sin importar mayúsculas ni tildes (F2-210) | Enter busca sin esperar |
| Resultado | Grilla | componente nuevo `StockMediaGrid` (ítem con `Skeleton` mientras carga) | normal, hover o focus (crédito "Foto de {autor} en Unsplash" con links, F2-196; en Ilustraciones sin crédito), focus, cargando, aplicado (anillo `primary`) | Clic o Enter | Aplica la imagen al instante con el diseño actual y el texto alternativo que da el proveedor o, en Ilustraciones, la primera etiqueta en español (F2-150, F2-212) | Flechas, Enter |
| Estado vacío | Grilla de Ilustraciones | `EmptyState` | — | — | "No encontramos ilustraciones para «{búsqueda}». Prueba con otra palabra, por ejemplo «persona» o «idea»" (F2-211) | — |
| Volver (←) | Encabezado | `IconButton` | — | Clic | Vuelve al panel Diseño | Esc |
| Imagen en el lienzo | Lienzo | `SlideCanvas` | normal, seleccionada | Clic | Muestra la `FloatingToolbar` de imagen | — |
| "Diseño" | Barra de la imagen | `IconButton` + `Popover` con componente nuevo `LayoutPicker` (grilla 2 × 4 de miniaturas con nombre) | normal, abierto, seleccionado | Elegir | Cambia el diseño de la imagen en el lienzo, la miniatura, la presentación y el celular (F2-152) | Flechas, Enter |
| "Recortar" | Barra de la imagen | `IconButton` que abre componente nuevo `ImageCropper` en `Dialog` | normal, deshabilitado en GIF animado y SVG (tooltip "Esta imagen no se puede recortar") | Clic | Recorte no destructivo con "Restablecer", "Cancelar" y "Aplicar" (F2-153) | Esc cancela, Enter aplica |
| "Cambiar" | Barra de la imagen | `Button` ghost sm | — | Clic | Abre el subpanel para reemplazarla | — |
| "Texto alternativo" | Barra de la imagen | `Popover` con `Input` (máx. 250) + "Guardar" | vacío con aviso (P-121), prellenado desde el proveedor | Escribir y guardar | Guarda el `alt` (F2-116) | Enter |
| Crédito de la foto | Lienzo, esquina inferior de la imagen | texto 12 con dos `Link` (autor y Unsplash) | visible siempre con una foto de Unsplash | Clic | Abre el perfil o Unsplash en una pestaña nueva (F2-197) | — |
| "Powered by GIPHY" | Pie de la pestaña GIFs | logo oficial de GIPHY (imagen, `alt` "Powered by GIPHY") | siempre visible | — | Atribución que exige GIPHY (F2-199) | — |
| "Quitar" | Barra de la imagen | `IconButton` destructive | — | Clic | Quita la imagen de la slide (el asset queda para limpieza); se deshace con ⌘Z | Supr con la imagen seleccionada |

**Los 8 diseños** (`ImageLayout`), con nombres propios:

| Valor | Nombre | Cómo se ve en el lienzo 16:9 |
|---|---|---|
| `DEFAULT` | Dentro del contenido | La imagen dentro del área de contenido, debajo del título, sin sangrar |
| `FULL` | Imagen completa | De fondo a sangre total, con una capa `scrim` que asegura el contraste del texto |
| `SIDE_BY_SIDE_LEFT` | Mitad izquierda | La mitad izquierda a sangre; el contenido ocupa la mitad derecha |
| `SIDE_BY_SIDE_RIGHT` | Mitad derecha | La mitad derecha a sangre; el contenido ocupa la mitad izquierda |
| `LEFT` | A la izquierda | Un cuarto del ancho a sangre, a la izquierda |
| `RIGHT` | A la derecha (por defecto) | Un cuarto del ancho a sangre, a la derecha |
| `LEFT_LARGE` | Grande a la izquierda | Un tercio del ancho a sangre, a la izquierda |
| `RIGHT_LARGE` | Grande a la derecha | Un tercio del ancho a sangre, a la derecha |

La imagen por opción (P2.8, F2-62) usa siempre `ImagePicker target="option"` (P-177): las mismas cuatro pestañas y la misma atribución, sin diseño ni recorte.

Componentes nuevos: `FileDropzone` (el DS no tiene zona de carga; la usan esta pantalla, la imagen por opción y el logo y los temas de la Fase 10), `StockMediaGrid` (grilla de resultados del banco con crédito y carga infinita; no hay un equivalente en el DS), `LayoutPicker` (selector visual de 8 diseños; ningún componente del DS elige entre miniaturas) e `ImageCropper` (recorte con asas y teclado; el DS no tiene edición de imagen).

**Estados**:

| Estado | Texto |
|---|---|
| Error 413 / 415 (Subir) | El texto de R2.8, debajo de la zona, en `danger` |
| Error de red al subir | "No pudimos subir la imagen. Inténtalo de nuevo" |
| Banco cargando | `Skeleton` de 6 miniaturas en la grilla |
| Banco sin resultados | `EmptyState` chico: "No encontramos resultados para «{búsqueda}». Prueba con otra palabra" |
| Banco caído o tarda más de 5 s | `EmptyState` chico: "No pudimos cargar las imágenes. Inténtalo de nuevo" con "Reintentar"; la pestaña Subir sigue funcionando (F2-151) |

#### P2.15 — Notas del orador

**Mapa de zonas**: un asa horizontal centrada debajo del lienzo (48 × 6 px) con tooltip "Mostrar notas del orador". Al abrirla, aparece un área de 120 px de alto con el ancho del lienzo, `surface-sunken`, `radius-md`, y el lienzo se achica para dejarle lugar.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Asa | Debajo del lienzo | `IconButton` ghost (asa) | normal, hover, focus, abierto | Clic | Abre o cierra las notas con altura `base` (F2-118) | Enter |
| Notas | Área inferior | `Textarea` + `CharCounterRing` (5.000, visible desde 4.500) | normal, focus, limit | Escribir | Placeholder "Escribe notas para ti. Solo tú las ves al presentar"; se guardan con el autosave (F2-76) | — |

El estado abierto o cerrado se recuerda por usuario. Las notas se ven en la vista del presentador (F3.9). En el layout compacto el asa sigue debajo del lienzo; en el móvil, las notas son la última sección de la pestaña "Texto" (P2.25d).

#### P2.16 — Vista previa (doble pantalla)

Sale de P-112: doble pantalla con respuestas de prueba que no se guardan como resultados.

**Mapa de zonas**: pantalla completa sobre el editor (`Dialog` de tamaño completo) con un marco `warning` de 2 px.
- **Arriba**: una barra `warning` suave con el `Switch` "Mostrar respuestas de prueba" a la izquierda, "Vista previa: las respuestas no se guardan" al centro y × a la derecha.
- **Columna izquierda, "Tu pantalla"** (con `Tooltip` (?) "Lo que ve la sala en la pantalla compartida"): la slide con `SlideCanvas` en 16:9, tal como se presenta, con su barra inferior de controles (← →, "Mostrar respuestas" y el contador de participantes "N"), las instrucciones de unión con un **código de prueba** ficticio marcado "De prueba" y ocupando unos dos tercios del ancho.
- **Columna derecha, "Celular"** (con `Tooltip` (?) "Lo que ve cada participante"): `DevicePreview` con el `ParticipantShell` interactivo.
- **Abajo**, centrado: "← Anterior", "Slide N de M" y "Siguiente →".
- **Menos de 1100 px de ancho**: las dos columnas se reemplazan por `SegmentedTabs` "Tu pantalla" / "Celular" y se ve una a la vez. Así funciona también en los layouts compacto y móvil, donde la vista previa se abre desde el menú ⋯ (P2.26).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Mostrar respuestas de prueba" | Barra superior, izquierda | `Switch` | on/off | Clic | Con on, "Tu pantalla" suma datos de ejemplo al gráfico y muestra el chip "Mostrando ejemplos ×" (F2-137) | Espacio |
| Celular | Columna derecha | `DevicePreview` + `ParticipantShell` + `ChoiceCard` | interactivo | Votar | Muestra "¡Gracias! Recibimos tu respuesta" y el voto aparece en "Tu pantalla"; nada se envía al servidor (F2-65, F2-136) | — |
| "Mostrar respuestas" | Barra de "Tu pantalla" | `IconButton` toggle | normal, seleccionado; oculto en "En vivo" | Clic | Revela u oculta las respuestas de prueba según el modo de la slide (F2-138) | H |
| Chip "Mostrando ejemplos ×" | "Tu pantalla", abajo a la derecha | `Chip` con ×  | — | Clic en × | Apaga el switch | — |
| Anterior / Siguiente | Abajo, centrado | `Button` secondary sm ×2 | disabled en los extremos | Clic | Cambia de slide en las dos columnas a la vez (F2-119) | ← / → |
| Cerrar (×) | Barra superior | `IconButton` | — | Clic | Descarta todas las respuestas de prueba y vuelve al editor con la slide que estaba en la vista previa | Esc |

La vista previa es solo del navegador: un `PreviewSessionStore` en memoria hace de sesión, recibe los votos del celular y los pasa a "Tu pantalla" con los mismos componentes de resultados que la presentación. No crea `liveSession`, `participant`, `response` ni `resultAggregate`, no aparece en Resultados ni en el badge, y se vacía al cerrar. Los datos de ejemplo salen del mismo generador determinista de la Fase 3 (F3-27). El código de prueba no sirve para unirse: así nadie entra a la presentación real durante el ensayo.

Usa `DevicePreview` del DS. **Estados**: cargando con `Skeleton` bloque en las dos columnas; con 0 slides no se abre (botón deshabilitado).

#### P2.17 — Indicador de guardado y cola de autosave

| Estado | Cuándo | Texto | Componente |
|---|---|---|---|
| Guardando | Hay un PATCH en vuelo hace más de 300 ms (antes no se muestra, para no parpadear) | "Guardando…" | `AutosaveIndicator` |
| Guardado | La cola quedó vacía | "Guardado", con tooltip "Todos los cambios están guardados" | `AutosaveIndicator` |
| Sin conexión | El navegador está offline o el socket se cayó | "Sin conexión" | `AutosaveIndicator` + `ConnectionBanner` |
| Error | Se agotaron los 3 reintentos (F2-17) | "No pudimos guardar. Reintentar" | `AutosaveIndicator` con acción |

Con cambios pendientes, cerrar la pestaña dispara el aviso nativo del navegador (F2-82).

#### P2.18 — Atajos del editor

| Atajo | Contexto | Efecto | Criterio |
|---|---|---|---|
| ↑ / ↓ | Foco fuera de un campo de texto | Slide anterior / siguiente | F2-85 |
| ⌘C / ⌘D / ⌘V | Foco en el rail o en el lienzo sin campo en edición | Copiar / duplicar / pegar slide | F2-71, F2-26, F2-120 |
| Supr / Retroceso | Miniatura enfocada | Eliminar slide | F2-86 |
| Espacio + flechas + Espacio | Miniatura enfocada | Reordenar con teclado; Esc cancela | F2-87 |
| Enter / Esc | Elemento del lienzo | Entrar a editar / salir | F2-95 |
| Tab / Shift+Tab | Lienzo | Elemento siguiente / anterior | F2-95 |
| ⌘B, ⌘I, ⌘U, ⌘⇧X, ⌘K | Texto en edición | Negrita, cursiva, subrayado, tachado, enlace | F2-07, F2-97 |
| ⌘Z / ⌘⇧Z | Dentro de un campo en edición | Deshacer / rehacer el tipeo de ese campo | F2-101, F2-145 |
| ⌘Z / ⌘⇧Z (y Ctrl+Y en Windows y Linux) | Fuera de un campo en edición | Deshacer / rehacer en el historial global del editor (P2.21) | F2-143, F2-144 |
| ⌘/ o ? | Foco fuera de un campo de texto | Abre el diálogo "Atajos de teclado" (P2.20) | F2-157 |
| `#`, `##`, `###`, `-`, `1.` + espacio | Cuerpo de Texto | Estilo de bloque y listas | F2-127 |
| Shift+F10 o tecla de menú | Miniatura enfocada | Menú contextual | F2-89 |
| Esc | Catálogo, popover, panel, grilla o vista previa | Cierra | F2-93 |

#### P2.19 — Banner de resultados

Sale de P-111 y P-120.

**Mapa de zonas**: `InlineNotice` info (preset `ResultsLockNotice`) arriba del lienzo, con el ancho del lienzo y 48 px de alto. A la izquierda, ícono de gráfico y el texto; a la derecha, las acciones y ×. Empuja el lienzo hacia abajo con `layoutShift`; no tapa la barra superior.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Texto | Izquierda | `InlineNotice` | — | — | "Tienes resultados de N participantes"; N es el mismo número del badge de "Resultados" (participantes sumados de todas las sesiones, P-120, F2-83) | — |
| "Ver resultados" | Derecha | `Button` ghost sm | normal, hover, focus | Clic | Abre los resultados de la presentación (Fase 7) en la última sesión (F2-74) | — |
| "Borrar resultados" | Derecha, después de "Ver resultados" | `Button` ghost sm `danger` | normal, hover, focus, disabled con sesión `LOBBY` o `LIVE` (tooltip "Termina la sesión para borrar los resultados", F2-59) | Clic | Abre `ClearResultsDialog` de la Fase 7 (P7.8) con alcance **la última sesión** (P-175); al confirmar, `ClearResults` con `sessionId` de esa sesión (F2-135, F2-206) | — |
| Cerrar (×) | Derecha, al final | `IconButton` ghost, tooltip "Ocultar aviso" | normal, hover, focus | Clic | Oculta el banner en esta visita; los bloqueos de R2.4 siguen (F2-134) | — |

**Dependencia de release**: el banner y "Ver resultados" salen con esta fase; "Borrar resultados" reusa el diálogo P7.8 y el `ClearResults` ampliado de la Fase 7, que llegan en R2a. Hasta entonces el botón no se muestra (DP-10). **Estados**: sin la acción EDIT (Fase 9), "Borrar resultados" no se muestra; si el borrado falla, `Toast` error "No pudimos borrar los resultados. Inténtalo de nuevo" y el banner sigue.

#### P2.20 — Ayuda "?" y diálogo de atajos

Sale de P-119.

**Mapa de zonas**: botón redondo de 32 px en la esquina inferior derecha del editor, debajo del riel de paneles. Abre un `Menu` hacia arriba de 240 px.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "?" | Esquina inferior derecha | `IconButton` filled, tooltip "Ayuda" | normal, hover, focus, abierto | Clic | Abre el menú (F2-155) | — |
| "Videos y guías" | Menú | `Menu` ítem con ícono de video | normal, hover, focus | Clic | Abre el modal de ayuda (F2-156) | — |
| "Atajos de teclado" | Menú | `Menu` ítem con `Kbd` ⌘/ a la derecha | normal, hover, focus | Clic | Abre el diálogo de atajos (F2-157) | ⌘/ o ? |
| "Centro de ayuda" | Menú | `Menu` ítem con ícono de salida | normal, hover, focus | Clic | Abre el centro de ayuda en una pestaña nueva, para no perder lo que se está editando | — |

**Modal "Ayuda"** (componente nuevo `HelpCenterDialog`: el DS no tiene un visor de contenidos de ayuda con video): `Dialog` de 880 px máx. y 80 % del alto. A la izquierda, una lista de categorías de 200 px ("Primeros pasos", "Crear slides", "Presentar", "Resultados", "Tu cuenta"); a la derecha, una grilla de 2 columnas de tarjetas de video (miniatura 16:9, título y duración). Al tocar una tarjeta, el video se reproduce dentro del modal con controles nativos, subtítulos en español y "← Volver". El contenido es propio de Tribu y se versiona como datos estáticos (no hace falta un puerto). Sin conexión o si el video no carga: "No pudimos cargar el video. Inténtalo de nuevo".

**Diálogo "Atajos de teclado"**: el mismo componente que P3.7 de la Fase 3, generado desde el mapa de comandos del editor, con las columnas "Slides" (↑ ↓, ⌘C, ⌘D, ⌘V, Supr, Espacio + flechas), "Texto" (⌘B, ⌘I, ⌘U, ⌘⇧X, ⌘K, `#`, `-`, `1.`), "Edición" (⌘Z, ⌘⇧Z, Enter, Esc, Tab) y "Ayuda" (⌘/). ⌘/, ?, Esc o × lo cierran y el foco vuelve a donde estaba.

En el layout compacto el "?" queda en la misma esquina; en el móvil, la ayuda es el ítem "Ayuda" del ⋯ superior, que abre los mismos tres ítems en un `Sheet` (P2.25e).

**Dependencia**: el ítem "Centro de ayuda" se muestra cuando exista el centro de ayuda (Fase 10.1); antes, el menú tiene solo los otros dos ítems.

#### P2.21 — Historial de deshacer y rehacer

Sale de P-115 y P-176. Se usa con ⌘Z y ⌘⇧Z (Ctrl+Z, Ctrl+Shift+Z o Ctrl+Y en Windows y Linux) y con `UndoRedoButtons`, **visibles siempre en la barra superior** en los tres layouts (P2.3, P2.24, P2.25a) y con cualquier puntero: nunca aparecen solo al pasar el puntero, miden 44 × 44 con `pointer: coarse` y se alcanzan con Tab. Sin pasos, cada botón queda disabled con su tooltip. Cada deshacer o rehacer selecciona el elemento afectado, cambia de slide si hace falta, lo trae a la vista y lo anuncia en una región `aria-live` polite: "Deshecho: {acción}" o "Rehecho: {acción}".

| Entra al historial (una entrada cada una) | No entra |
|---|---|
| Una edición completa de un campo de texto (título, opción, cuerpo, etiqueta, información, notas, nombre de la presentación), desde que se entra al campo hasta que se sale | El tipeo mientras el campo está en edición: lo deshace el propio campo (F2-145) |
| Agregar, borrar, mover y marcar como correcta una opción | Borrar resultados (de la presentación o de una pregunta) |
| Crear, duplicar, pegar, borrar (sin resultados), reordenar, ocultar y mostrar slides | Borrar una slide con resultados: se confirma con `ConfirmDialog` y no se deshace |
| Cambios del panel Editar (visualización, toggles, máximo de selecciones, modo de respuestas, tipo de slide compatible) | Subir un archivo (sí entra aplicar o quitar la imagen) |
| Cambios del panel Diseño (colores, imagen, diseño, recorte, texto alternativo) | Cambios hechos por otras personas (Fase 9): el historial es por pestaña y solo tiene los propios |
| "Aplicar a todas" (una sola entrada que restaura el valor anterior de cada slide) | Cambios de configuración de la presentación (⚙) |

R2.11 fija el tamaño y la persistencia. **Estados**: si un deshacer choca con el servidor (409 `RESULTS_LOCK`, o el elemento ya no existe o lo cambió otra persona), la entrada se descarta, aparece `Toast` "No se puede deshacer este cambio" y el historial sigue con la anterior.

#### P2.22 — Layouts por ancho y paridad de acciones (P-118)

Sale de P-118 y de "Editor en pantallas chicas" del [[Relevamiento detallado - Editor]]. El editor **nunca** se bloquea por el ancho: no existe un aviso de "usa una pantalla más grande". Hay tres layouts con dos cortes (R2.14):

| Layout | Ancho del viewport | Qué cambia | Sección |
|---|---|---|---|
| Completo | ≥ 960 px | El marco de P2.1. De 960 a 1279 px el panel derecho se superpone al lienzo | P2.1 a P2.21 y P2.23 |
| Compacto | 600 a 959 px | Barra superior reducida con menú ⋯; rail de slides plegado en un chip "n / N" que abre un cajón superpuesto; panel derecho superpuesto; el lienzo se edita igual que en escritorio | P2.24 |
| Móvil | ≤ 599 px | Otra estructura, pensada para el tacto: lista vertical de slides, barra inferior flotante, hoja de acciones por slide y pantalla de edición con vista previa y panel de pestañas "Texto" / "Ajustes" / "Diseño" | P2.25 |

- **Cómo se resuelve**: el hook `useEditorLayout()` evalúa `matchMedia('(min-width: 960px)')` y `matchMedia('(min-width: 600px)')` y monta `EditorShellFull`, `EditorShellCompact` o `EditorShellMobile`. No es solo CSS, porque el móvil cambia la estructura. El estado del editor (presentación, slide seleccionada, cola de autosave, historial de P2.21 y portapapeles de slides) vive por encima de los shells: cambiar de layout (girar la tablet o redimensionar la ventana) no recarga ni pierde nada.
- **Al cambiar de layout** se conserva la slide seleccionada (`?slide=`). Al pasar a compacto, el panel derecho arranca cerrado aunque estuviera abierto. Al pasar a móvil, se ve la lista con la slide seleccionada traída a la vista. Al salir del móvil desde la pantalla de edición, se ve el editor con esa slide seleccionada y el panel Editar abierto.
- **Tamaño de toque**: con `pointer: coarse`, y siempre en el layout móvil, todo control mide 44 × 44 px como mínimo (DS, WCAG 2.5.8).
- **Atajos**: los de P2.18 funcionan en los tres layouts si hay teclado físico.
- **Sin scroll horizontal** de la página en ningún ancho desde 320 px.

**Paridad de acciones**: toda acción del escritorio existe en los tres layouts; solo cambia dónde está.

| Acción | Completo (≥ 960) | Compacto (600–959) | Móvil (≤ 599) |
|---|---|---|---|
| Volver al inicio | Volver (P2.3) | Volver | Logo de Tribu, arriba a la izquierda |
| Renombrar | Nombre inline | Nombre inline, truncado | Tocar el nombre en el encabezado de la lista, o ⋯ superior → "Renombrar" |
| Ver la ubicación y mover | Ubicación bajo el nombre; menú de opciones → "Mover…" | ⋯ → "Mover…" (la ubicación se ve como encabezado del menú) | ⋯ superior → "Mover…" (ídem) |
| Duplicar, descargar y eliminar la presentación | Menú de opciones (P2.3a) | ⋯ | ⋯ superior |
| Configuración (idioma de los participantes) | ⚙ | ⚙ | ⋯ superior → "Configuración" |
| Resultados | Pestaña con `Badge` | ⋯ → "Resultados" con `Badge` | ⋯ superior → "Ver resultados" con `Badge` |
| Colaborar (Fase 9) | `AvatarStack` y "+" | ⋯ → "Invitar a colaborar" | ⋯ superior → "Invitar a colaborar" |
| Compartir con participantes | Ícono en la barra | ⋯ → "Compartir con participantes" | ⋯ superior → "Compartir con participantes" (deja lugar a Deshacer y Rehacer, P-176) |
| Vista previa | Botón | ⋯ → "Vista previa" | ⋯ superior → "Vista previa" (la referencia no la tiene en móvil; Tribu la incluye) |
| Presentar y Vista del presentador | `SplitButton` | `SplitButton` | `SplitButton` compacto |
| Deshacer y rehacer (P-176) | `UndoRedoButtons` en la barra superior y ⌘Z / ⌘⇧Z (P2.21) | `UndoRedoButtons` en la barra y atajos | `UndoRedoButtons` en la barra superior de la lista y en el encabezado de la pantalla de edición, y `UndoToast` |
| Indicador de guardado | Barra superior | Barra superior, solo ícono | Barra superior, solo ícono |
| Nueva slide | "+ Nueva slide" y catálogo en `Popover` | Cajón de slides → "+ Nueva slide" | "+" de la barra inferior (catálogo a pantalla completa) y "Nueva slide" en la hoja de acciones |
| Seleccionar una slide | Rail o ↑ ↓ | Cajón de slides o ↑ ↓ | Tocar la slide; ‹ › en la pantalla de edición |
| Reordenar | Arrastrar o teclado | Arrastrar en el cajón o teclado | Mantener presionado y arrastrar; "Mover arriba" / "Mover abajo" en la hoja de acciones |
| Copiar, duplicar, pegar, eliminar, ocultar o mostrar, comentar una slide | Menú contextual (P2.4a) | Menú contextual (clic derecho o mantener presionado en el cajón) | Hoja de acciones (P2.25b) |
| Vista de grilla | Esquina inferior izquierda | Pie del cajón de slides | Ícono en la barra superior |
| Editar título, opciones, cuerpo y formato | Lienzo WYSIWYG | Lienzo WYSIWYG, igual | Pestaña "Texto" |
| Panel Editar | Riel → Editar | Riel → Editar (superpuesto) | Pestaña "Ajustes" |
| Panel Diseño, imagen y recorte | Riel → Diseño | Riel → Diseño (superpuesto) | Pestaña "Diseño" |
| Comentarios (Fase 9) | Riel | Riel | Hoja de acciones → "Comentar" |
| Interactividad, Temas y Plantillas | Riel | Riel | ⋯ de la barra inferior |
| Notas del orador | Asa bajo el lienzo | Asa bajo el lienzo | Última sección de la pestaña "Texto" |
| Bloque de unión (QR, F2-73) | Botón bajo el lienzo | Botón bajo el lienzo | Botón sobre la vista previa |
| Banner de resultados | Sobre el lienzo | Sobre el lienzo | Arriba de la lista |
| Ayuda | "?" en la esquina inferior derecha | "?" en la esquina inferior derecha | ⋯ superior → "Ayuda" |

#### P2.23 — Pantallas en detalle: layout completo (≥ 960 px)

**Mapa de zonas**: el de P2.1, sin cambios de estructura. Solo cambia el comportamiento del panel derecho según el ancho:

| Zona | ≥ 1280 px | 960 a 1279 px |
|---|---|---|
| Barra superior | Completa (P2.3) | Completa; el nombre se trunca con elipsis antes que ocultar controles |
| Rail de slides | 184 px | 184 px |
| Lienzo | Se achica al abrir el panel (`layoutShift`) | Mantiene su tamaño y posición al abrir el panel |
| Panel derecho | 328 px, empuja el lienzo | 328 px, superpuesto al lienzo con `shadow-panel`, a la izquierda del riel |
| Riel de paneles | 56 px | 56 px |

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Ícono del riel (960–1279 px) | Riel | `IconButton` con `Tooltip` | como en P2.10 | Clic | Abre el panel superpuesto; el lienzo no se mueve | — |
| Cerrar (×) del panel superpuesto | Encabezado del panel | `IconButton` | normal, hover, focus | Clic | Cierra el panel; un clic en el lienzo **no** lo cierra, para poder editar con los ajustes a la vista | Esc con el foco en el panel |

**Estados**: los de P2.1.

#### P2.24 — Pantallas en detalle: layout compacto (600 a 959 px)

**Mapa de zonas** (igual a 820 y a 768 px; solo cambia la escala del lienzo):

| Zona | Posición y tamaño | Contenido |
|---|---|---|
| Barra superior | Arriba, todo el ancho, 56 px de alto | Izquierda: Volver y nombre (truncado, hasta el 40 % del ancho). Derecha: indicador de guardado (solo ícono), `UndoRedoButtons`, ⚙, ⋯ y Presentar |
| Fondo de trabajo | Debajo de la barra, `bg`, 16 px de margen | Lienzo y riel de paneles |
| Chip de slides | Esquina superior izquierda del fondo de trabajo, sobre el lienzo | "n / N" |
| Lienzo | Todo el ancho menos el riel de paneles y los márgenes, 16:9 | `SlideCanvas` editable igual que en P2.7 y P2.8 (WYSIWYG, `FloatingToolbar`, barra de la opción) |
| Cajón de slides | Superpuesto a la izquierda, 232 px de ancho, alto completo debajo de la barra, `shadow-panel`; cerrado por defecto | "+ Nueva slide", la lista de P2.4 y, al pie, el botón de grilla |
| Riel de paneles | Derecha, 56 px, íconos de 48 × 48 | Igual que P2.10 |
| Panel derecho | 328 px, superpuesto al lienzo a la izquierda del riel, `shadow-panel`; cerrado por defecto | `SidePanel` (P2.10 a P2.14) |
| Pie del lienzo | Debajo del lienzo | Asa de notas (P2.15) y botón QR |
| Esquina inferior derecha | 32 × 32 (44 con `pointer: coarse`) | "?" (P2.20) |
| Banner de resultados | Arriba del lienzo | P2.19; si el texto y las acciones no entran en una línea, las acciones bajan a una segunda línea |

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Volver | Barra, izquierda | `IconButton` ghost | normal, hover, focus | Toque o clic | Igual que P2.3 (F2-82) | — |
| Nombre | Junto a Volver | `Input` inline, truncado con elipsis | normal, focus, error | Tocar y escribir | Igual que P2.3 (F2-80, F2-81); con el foco se expande hasta el ⚙ | Enter, Esc |
| Indicador de guardado | Barra, derecha | `AutosaveIndicator` variante solo ícono (componente nuevo: variante `compact`) con `Tooltip` del estado | Guardando…, Guardado, Sin conexión, Error | Toque en Error | Reintenta la cola (P2.17) | — |
| Deshacer / Rehacer | Barra, derecha | `UndoRedoButtons` | como en su ficha | Toque o clic | Igual que ⌘Z / ⌘⇧Z (P2.21) | ⌘Z / ⌘⇧Z |
| Configuración (⚙) | Barra, derecha | `IconButton` + `Popover` | normal, focus, abierto | Toque | Popover P2.3b | — |
| Más acciones (⋯) | Barra, antes de Presentar | `IconButton` + `Menu`, tooltip "Más acciones" | normal, focus, abierto | Toque | Menú P2.24a | — |
| Presentar | Barra, al final | `SplitButton` primary | como en P2.3 | Toque | Igual que P2.3 (F2-57, F3-63) | — |
| Chip "n / N" | Sobre el lienzo, arriba a la izquierda | `Button` secondary sm con ícono de miniaturas; `aria-label` "Slides: 3 de 12"; `aria-expanded` | normal, hover, focus, abierto (muestra × y `aria-label` "Cerrar slides") | Toque | Abre el cajón de slides; abierto, lo cierra | — |
| Cajón de slides | Izquierda, superpuesto | `Sheet` lateral (`side="left"`, la misma base del `drawer` de `SidebarNav`) con `SlideRail` `layout="list"` | abierto, cerrado | Tocar una miniatura | Selecciona la slide, cambia `?slide=`, cierra el cajón y el chip muestra el nuevo número. Tocar fuera del cajón lo cierra sin cambiar la selección | Esc cierra; ↑ ↓ con el foco adentro |
| Reordenar en el cajón | Miniatura | `SlideRail` (dnd-kit, sensor táctil) | arrastrando | Mantener presionado 200 ms y arrastrar | Reordena con un único PUT (F2-24); un toque corto sigue haciendo scroll | Espacio + flechas |
| Menú contextual en el cajón | Miniatura | `ContextMenu` | — | Clic derecho, o mantener presionado 500 ms sin mover | Menú de P2.4a | Shift+F10 |
| "+ Nueva slide" | Arriba del cajón | `Button` dark md | como en P2.4 | Toque | Abre el catálogo (P2.6) anclado al botón; al crear, el cajón se cierra | — |
| Vista de grilla | Pie del cajón | `IconButton` filled | normal, focus | Toque | Abre la grilla de P2.5 (columnas de 2 a 4) y cierra el cajón | — |
| Íconos del riel | Riel | `IconButton` | como en P2.10 | Toque | Abre el panel superpuesto; el lienzo no se mueve; si el cajón estaba abierto, se cierra | — |
| Cerrar el panel (×) | Encabezado del panel | `IconButton` | normal, focus | Toque | Cierra el panel; tocar el lienzo no lo cierra | Esc |

**P2.24a — Menú "Más acciones" (⋯)**: `Menu` de 264 px con ítems de 44 px. Encabezado no interactivo con la ubicación ("En: Mis presentaciones", 12, `fg-muted`). Ítems: Vista previa (disabled con 0 slides, "Agrega una slide para continuar") · Resultados (con `Badge` del número, F2-83) · Invitar a colaborar (desde la Fase 9) · Compartir con participantes · separador · Renombrar (pone el foco en el nombre) · Mover… · Duplicar · separador · sección "Descargar": PDF ★ · Elegir slides ★ · separador · Eliminar (`danger`). Cada ítem hace lo mismo que su par de P2.3 y P2.3a.

**Estados de la pantalla**:

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando | `Skeleton` en el nombre y en el lienzo; el chip muestra `Skeleton` línea | — |
| Vacía (0 slides) | P2.2 sobre el lienzo; el chip no se muestra; Presentar y Vista previa deshabilitados | "¿Qué quieres crear?" |
| Error, sin permiso, sin conexión y límite del plan | Igual que P2.1 | Los de P2.1 |
| Límite de slides (100) | "+ Nueva slide" del cajón deshabilitado | "Llegaste al máximo de 100 slides" |

#### P2.25 — Pantallas en detalle: layout móvil (≤ 599 px)

Es otra estructura, no una versión achicada. Se ve igual a 430 y a 375 px. La edición no se hace sobre el lienzo: se hace en un panel con campos, con la slide como vista previa arriba.

##### P2.25a — Lista de slides (pantalla principal)

**Mapa de zonas**:

| Zona | Posición y tamaño | Contenido |
|---|---|---|
| Barra superior | Arriba, todo el ancho, 56 px, `surface` con borde inferior | Izquierda: logo de Tribu (volver), indicador de guardado (solo ícono) y `UndoRedoButtons` (P-176). Derecha: ⋯ "Más acciones", Vista de grilla y Presentar (`SplitButton` compacto de solo ícono, 76 px). Botones de 44 × 44 sin separación entre ellos (el área táctil ya cumple la separación): a 375 px entran 6 × 44 + 76 = 340 px con 16 px de margen. Compartir con participantes pasa al ⋯ superior |
| Encabezado de la lista | Debajo de la barra, 16 px de margen | Nombre de la presentación (16/600, una línea con elipsis) y debajo "12 slides" (12, `fg-muted`) |
| Banner de resultados | Debajo del encabezado | P2.19 en dos líneas: texto arriba; "Ver resultados", "Borrar resultados" y × abajo |
| Lista | Todo el ancho menos 16 px de cada lado, scroll vertical | Una tarjeta por slide: número arriba a la izquierda, `SlideThumbnail` 16:9 a todo el ancho, debajo el ícono y el nombre del tipo; 12 px entre tarjetas |
| Barra inferior flotante | Centrada, 16 px sobre el borde inferior más el área segura, `surface`, `radius-pill`, `shadow-pop` | ⋯ "Opciones de la presentación" y "+" (primary). La lista deja abajo un margen igual al alto de la barra para que la última slide no quede tapada |

La referencia pone en la barra inferior un botón de asistente de IA; Tribu no lo incluye porque la generación con IA está fuera del MVP. Si una fase futura lo agrega, va a la izquierda de ⋯.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Logo (volver) | Barra, izquierda | `IconButton` ghost con el logo, `aria-label` "Volver al inicio" | normal, focus | Toque | Igual que Volver (F2-82) | — |
| Indicador de guardado | Junto al logo | `AutosaveIndicator` `compact` | Guardando…, Guardado, Sin conexión, Error | Toque | Muestra el estado en un `Toast`; en Error, con la acción "Reintentar" | — |
| Deshacer / Rehacer | Barra, izquierda, después del indicador | `UndoRedoButtons` | como en su ficha | Toque | Igual que P2.21; trae a la vista la slide afectada (F2-204) | ⌘Z / ⌘⇧Z |
| Más acciones (⋯) | Barra, derecha | `IconButton` | normal, focus, abierto | Toque | Abre P2.25e | — |
| Vista de grilla | Barra, derecha | `IconButton`, `aria-pressed` | normal, focus, seleccionado | Toque | Alterna lista y grilla (P2.25f) | — |
| Presentar | Barra, al final | `SplitButton` primary compacto (44 px de alto) | normal, focus, disabled (0 slides), cargando | Toque | Presenta desde la slide seleccionada (F2-57); el chevron ofrece "Presentar" y "Vista del presentador" | — |
| Nombre | Encabezado de la lista | `Button` ghost con el texto | normal, focus | Toque | Abre `Dialog` "Renombrar" con `Input` (máximo 150), "Cancelar" y "Guardar" (F2-80, F2-81) | Enter |
| Tarjeta de slide | Lista | `SlideRail` `layout="stack"` (componente nuevo: variante de lista vertical táctil a todo el ancho) con `SlideThumbnail` | normal, seleccionada (outline `primary` 2 px), oculta (atenuada con ojo tachado), arrastrando (`shadow-pop`, escala 1,02) | Toque | Selecciona la slide y abre la hoja de acciones (P2.25b) | — |
| Reordenar | Tarjeta | `SlideRail` `layout="stack"` (dnd-kit, sensor táctil) | arrastrando; destino marcado con línea `primary` | Mantener presionado 200 ms y arrastrar; la lista hace autoscroll cerca de los bordes | Reordena con un único PUT (F2-24) y lo anuncia en `aria-live`; un toque corto o un deslizamiento sin espera hacen scroll | — |
| Opciones de la presentación (⋯) | Barra inferior | `IconButton` | normal, focus, abierto | Toque | Abre P2.25e (menú inferior) | — |
| Agregar slide (+) | Barra inferior | `IconButton` filled primary, `aria-label` "Agregar slide" | normal, focus, disabled (100 slides) | Toque | Abre el catálogo a pantalla completa (P2.25c); deshabilitado, muestra `Toast` "Llegaste al máximo de 100 slides" | — |

**Estados de la pantalla**:

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando | `Skeleton` en el encabezado y 3 tarjetas `Skeleton` miniatura | — |
| Vacía (0 slides) | `EmptyState` centrado con "Empezar de cero" (abre P2.25c) y la barra inferior; Presentar deshabilitado (tocarlo muestra `Toast` "Agrega una slide para continuar") | "¿Qué quieres crear?" |
| Error al cargar | `EmptyState` con "Reintentar" | "No pudimos abrir la presentación" · "Revisa tu conexión e inténtalo de nuevo." |
| Sin permiso o inexistente | `EmptyState` con "Ir al inicio" | "Esta presentación no existe o no tienes acceso" |
| Sin conexión | `ConnectionBanner` arriba de la lista | "Reconectando…" |
| Límite del plan | Los ítems pagos muestran `PaidFeatureBadge` y abren `UpgradeDialog` (`fullscreen`) | Lo define la Fase 8 |
| Error al reordenar | La lista vuelve al orden anterior con `listReorder` | `Toast` "No pudimos mover la slide. Inténtalo de nuevo" |

##### P2.25b — Hoja de acciones de la slide

**Mapa de zonas**: componente nuevo `ActionSheet` (preset de `Sheet`: el DS tiene la hoja inferior pero no una hoja de acciones con encabezado y grilla de acciones). Entra desde abajo, `radius-xl` arriba, asa de arrastre centrada. Encabezado: "Slide 3 · Opción múltiple" (14/600). Debajo, una grilla de 4 columnas de botones de 72 × 72 px con ícono de 24 px y texto de 12 debajo, sin scroll horizontal. Al pie, la ayuda "Mantén presionada una slide para moverla" (12, `fg-muted`).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Editar" | Primera celda, destacada con fondo `primary` suave | `ActionSheet` (ítem) | normal, focus | Toque | Cierra la hoja y abre la pantalla de edición (P2.25d) | Enter |
| "Nueva slide" | Grilla | ítem | normal, disabled (100 slides) | Toque | Abre el catálogo (P2.25c) e inserta después de esta slide | — |
| "Ocultar" / "Mostrar" | Grilla | ítem | normal, disabled si es la única visible ("No puedes ocultar todas las slides") | Toque | Alterna `hidden` (F2-30) y muestra `UndoToast` | — |
| "Duplicar" | Grilla | ítem | normal, disabled (100 slides) | Toque | Igual que F2-26; la copia queda seleccionada | — |
| "Copiar" | Grilla | ítem | normal | Toque | Copia la slide al portapapeles de slides (F2-71) y muestra `Toast` "Slide copiada" | — |
| "Pegar" | Grilla | ítem | normal, disabled con el portapapeles vacío | Toque | Inserta después de esta slide (F2-120) | — |
| "Mover arriba" / "Mover abajo" | Grilla | ítem | disabled en la primera y en la última | Toque | Mueve una posición con un PUT; alternativa sin arrastre (WCAG 2.5.7) | — |
| "Comentar" | Grilla | ítem | solo desde la Fase 9 | Toque | Abre los comentarios de la slide en un `Sheet` al 90 % del alto (F9.5) | — |
| "Eliminar" | Última celda | ítem `danger` | normal | Toque | Sin resultados, borra y muestra `UndoToast`; con resultados, `ConfirmDialog` (F2-28) | — |
| Cerrar | Asa o fuera de la hoja | `Sheet` | — | Deslizar hacia abajo o tocar fuera | Cierra sin cambios; la slide queda seleccionada | Esc |

**Estados**: si una acción falla, la hoja queda abierta y aparece el `Toast` de error de la acción equivalente de P2.4.

##### P2.25c — Catálogo de slides a pantalla completa

**Mapa de zonas**: `Sheet` a pantalla completa (componente nuevo: variante `size="full"` de `Sheet`; hoy la hoja llega al 80 % del alto). Arriba, "Agregar slide" (16/600) y ×. Debajo, los grupos de P2.6 ("Preguntas", "Quiz", "Contenido") con su (?) y una grilla de 2 columnas de ítems de `SlideTypeCatalog` de al menos 64 px de alto: ícono de color, nombre y, debajo, la descripción del tipo (12, `fg-muted`), porque en táctil no hay vista previa por hover.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Tipo habilitado | Grilla | `SlideTypeCatalog` (ítem) | normal, focus, cargando | Toque | Crea la slide después de la seleccionada (o la primera si no hay), cierra el catálogo y abre la pantalla de edición de la nueva slide en la pestaña "Texto" (F2-03) | — |
| Tipo de una fase futura | Grilla | ítem con `Badge` "Pronto" | disabled (`aria-disabled`, enfocable) | Toque | `Toast` info "Llega pronto" (F2-94) | — |
| (?) del grupo | Encabezado del grupo | `IconButton` + `Popover` | normal, abierto | Toque | Muestra la explicación del grupo (F2-75) | — |
| Cerrar (×) | Arriba a la derecha | `IconButton` | normal, focus | Toque | Cierra sin crear | Esc |

**Estados**: si crear falla, `Toast` "No pudimos crear la slide. Inténtalo de nuevo" y el catálogo sigue abierto.

##### P2.25d — Pantalla de edición de la slide

Se llega desde "Editar" de la hoja de acciones o al crear una slide. La URL pasa a `?slide=<id>&view=edit`, así que el botón Atrás del navegador (o el gesto de volver) regresa a la lista.

**Mapa de zonas**:

| Zona | Posición y tamaño | Contenido |
|---|---|---|
| Encabezado | Arriba, 56 px | Izquierda: "← Todas las slides". Centro: ‹ "Slide 3 de 12" ›. Derecha: `UndoRedoButtons` |
| Vista previa | Debajo, todo el ancho menos 16 px de cada lado, 16:9 | `SlideCanvas` en modo solo lectura (sin edición sobre la slide). Abajo a la derecha, el botón QR (F2-73). Si hay resultados, el banner de P2.19 va arriba en una línea con "Ver" y × |
| Panel de edición | Desde abajo, con asa; alturas de 40 %, 60 % (por defecto) y 90 % del alto | `PersistentSheet` (P-177; hoja inferior persistente, que no se cierra al arrastrar y se queda en tres alturas; el `Sheet` del DS es modal). Arriba, `SegmentedTabs` "Texto" / "Ajustes" / "Diseño"; debajo, el contenido con scroll propio |

- **Texto**, en opción múltiple: "Pregunta" (`Textarea` de 250 con `CharCounterRing`; con el foco aparece la `FloatingToolbar` de P2.7 anclada encima del campo) y "Opciones" como `SortableList`: cada fila tiene asa, muestra de color (`ColorPicker`, que en < 768 px se abre como `Sheet`), `Input` de 150 con su contador, "Respuesta correcta" (✓, solo con "Marcar respuestas correctas" activo), ↑ ↓ y "Borrar opción" (×). Debajo, "Agregar opción". Al final, "Notas del orador" (`Textarea` de 5.000, P2.15).
- **Texto**, en slide de Texto: "Título" y el cuerpo; con más de una columna, `SegmentedTabs` "Columna 1" a "Columna 3" con "Agregar columna" y "Borrar columna" (P2.12, F2-160), cada una con su `Textarea` de 800 que acepta los atajos de bloque (F2-127). Al final, "Notas del orador".
- **Ajustes**: los mismos controles, en el mismo orden, que el panel Editar (P2.11 o P2.12).
- **Diseño**: los mismos controles que el panel Diseño y el subpanel de imagen (P2.13 y P2.14). "Recortar" abre `ImageCropper` en `Dialog` `fullscreen`.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "← Todas las slides" | Encabezado, izquierda | `Button` ghost sm | normal, focus | Toque | Vuelve a la lista con esta slide traída a la vista; no espera al autosave (la cola sigue en segundo plano) | Atrás del navegador |
| ‹ / › | Encabezado, a los lados de "Slide 3 de 12" | `IconButton` ×2 | disabled en la primera y en la última | Toque | Pasa a la slide anterior o siguiente sin salir de la pantalla y conserva la pestaña | ↑ / ↓ fuera de un campo |
| Deshacer / Rehacer | Encabezado, derecha | `UndoRedoButtons` | como en su ficha | Toque | Igual que P2.21; si la acción es de otra slide, la pantalla cambia a esa slide | ⌘Z / ⌘⇧Z |
| Elemento de la vista previa | Vista previa | `SlideCanvas` (solo lectura) | — | Toque en el título, una opción o una columna | Abre "Texto" y pone el foco en el campo de ese elemento | — |
| Botón QR | Vista previa, abajo a la derecha | `IconButton` | normal, seleccionado | Toque | Muestra el bloque de unión sobre la vista previa (F2-73) | — |
| Asa del panel | Borde superior del panel | `PersistentSheet` (asa de 44 px de alto) | 40 %, 60 %, 90 % | Arrastrar, o tocar para pasar a la altura siguiente | Cambia la altura; la vista previa se reescala en lo que queda; la altura elegida se recuerda por usuario | ↑ / ↓ con el foco en el asa |
| Pestañas | Arriba del panel | `SegmentedTabs` (3 segmentos) | seleccionado | Toque | Cambia el contenido con fade `fast`; se recuerda la última por usuario, como `SidePanel` | Flechas |
| Campos de "Texto" | Panel | `Textarea`, `Input`, `SortableList`, `ColorPicker`, `IconButton` | los de P2.7 y P2.8 | Escribir, tocar | Igual que en el lienzo: autosave con debounce de 500 ms (R2.3), límites de R2.1, bloqueos de R2.4 con `Toast` "Borra los resultados para hacer este cambio". La vista previa refleja cada cambio al instante | — |
| Teclado en pantalla | — | — | — | Se abre al enfocar un campo | El panel sube a 90 % y el campo enfocado queda visible por encima del teclado (`visualViewport`) | — |

**Estados**: cargando con `Skeleton` bloque en la vista previa y línea ×6 en el panel; si la slide deja de existir (la borró otra persona, Fase 9), se vuelve a la lista con `Toast` "Esta slide ya no existe"; un campo que no se guarda vuelve a su valor anterior con `Toast` "No pudimos guardar el cambio. Inténtalo de nuevo"; sin conexión, `ConnectionBanner` arriba de la vista previa.

##### P2.25e — Menús ⋯ del layout móvil

Los dos se abren como `Sheet` con ítems de 48 px.

- **⋯ superior "Más acciones"**: encabezado con la ubicación ("En: Mis presentaciones"). Ítems: Vista previa (disabled con 0 slides) · Ver resultados (con `Badge`) · Compartir con participantes (en `Dialog` `fullscreen`) · Invitar a colaborar (desde la Fase 9) · Configuración (abre el contenido de P2.3b en un `Sheet`) · separador · Renombrar · Mover… · Duplicar · Descargar PDF ★ · Elegir slides ★ · separador · Ayuda (abre en otro `Sheet` los ítems de P2.20) · Eliminar (`danger`). Cada ítem hace lo mismo que su par de escritorio.
- **⋯ inferior "Opciones de la presentación"**: los ítems del grupo "Presentación" del riel (P2.10), en el mismo orden y solo los de fases ya desplegadas: Interactividad (Fase 3), Temas (Fase 10) y Plantillas (Fase 10). Interactividad y Temas abren su panel en un `Sheet` al 90 % del alto; Plantillas abre su modal en `Dialog` `fullscreen`.

##### P2.25f — Grilla en el layout móvil

Grilla de 2 columnas fijas, sin zoom, con el número debajo de cada miniatura. Mientras se ve la grilla, la barra inferior se oculta. Tocar una miniatura abre la hoja de acciones (P2.25b) y mantener presionado reordena, igual que en la lista. El ícono de grilla de la barra superior (seleccionado) vuelve a la lista. **Estados**: los de P2.25a.

#### P2.26 — Presentar y vista previa en pantallas chicas

- **Presentar** está disponible en los tres layouts con el mismo efecto (F2-57, R2.9). La vista de presentación (Fase 3) muestra la slide 16:9 entera con letterbox: a 375 px ocupa todo el ancho y deja bandas de `bg` del tema arriba y abajo; no hay un modo de presentación distinto para el celular. "Vista del presentador" también se puede abrir desde el chevron en los tres layouts.
- **Vista previa**: en los layouts compacto y móvil se abre desde ⋯ y siempre usa `SegmentedTabs` "Tu pantalla" / "Celular" (P2.16, menos de 1100 px). La referencia no tiene vista previa en el celular; Tribu la incluye para mantener la paridad de acciones.

### Reglas que fijan estos criterios

- **R2.1**: Título de slide de 0 a 250 caracteres (vacío permitido: se muestra el placeholder). Opción de 0 a 150 caracteres en el editor (vacía = borrador; se muestra "Opción N"). De 2 a 10 opciones por pregunta. Son los límites de la referencia (P-116).
- **R2.2**: Una presentación tiene de 0 a 100 slides (P-20). La última se puede borrar y el editor vuelve al estado vacío "¿Qué quieres crear?". Vista previa y Presentar quedan deshabilitados con 0 slides.
- **R2.3**: El guardado automático hace debounce de 500 ms por campo y los PATCH de una misma slide se serializan.
- **R2.4**: Con resultados en cualquier sesión de la presentación se bloquean: borrar una opción, agregar una opción a un quiz con respuestas (Fase 4) y cambiar a un tipo incompatible. Renombrar opciones, cambiar la visualización, el diseño, el modo de respuestas y las respuestas correctas de una opción múltiple común siguen permitidos.
- **R2.5**: Votar de nuevo reemplaza la respuesta anterior solo si `allowResponseChange` está activo (Fase 3; hasta que exista, viene activo).
- **R2.6**: Rate limit de respuestas: 5 por segundo por participante.
- **R2.7**: Compatibilidad de tipos (`isCompatibleChange`): Opción múltiple ↔ Select Answer es compatible (conserva opciones); Opción múltiple ↔ Texto/abierta es incompatible. Un cambio compatible conserva título, opciones e imagen.
- **R2.8**: Archivos (`POST /api/assets`, puerto `BlobStorage`): imagen ≤ 15 MB (P-116), logo ≤ 2 MB; PNG, JPG, WebP, SVG, GIF, AVIF, HEIC o HEIF (P-117). El SVG se sanitiza; HEIC y HEIF se convierten a WebP con el puerto `ImageTranscoder`, porque la mayoría de los navegadores no los muestran; el GIF animado se guarda tal cual. Más grande → 413 `FILE_TOO_LARGE` "El archivo supera los 15 MB"; otro formato → 415 `UNSUPPORTED_FILE_TYPE` "Formato no soportado. Usa PNG, JPG, WebP, SVG, GIF, AVIF o HEIC". Las imágenes del banco (fotos, ilustraciones y GIFs) llegan por el puerto `StockMediaProvider`: cada adaptador decide, según la licencia del proveedor, si la imagen se copia a `BlobStorage` o se referencia en su origen, y guarda la atribución que el proveedor exige.
- **R2.10**: Campos numéricos (P-114): un valor fuera de rango **se ajusta al mínimo o al máximo al salir del campo** y aparece debajo un texto de ayuda visible ("El máximo es 3", "El mínimo es 2"), anunciado con `aria-live` polite, que queda hasta la próxima edición. No se muestra en rojo ni bloquea. Se resuelve una sola vez en `NumberInput` con `steppers` del DS (P-177). La API no ajusta: un valor fuera de rango da 400 `VALIDATION_ERROR`.
- **R2.11**: Historial de deshacer (P-115): global del editor, por pestaña, con **hasta 100 entradas** (la 101.ª descarta la más vieja). **No sobrevive a una recarga** ni a salir del editor. Una acción nueva vacía la pila de rehacer. Cada entrada guarda la acción y su inversa (patrón Command); deshacer y rehacer pasan por los mismos endpoints que la acción original, más `RestoreSlides` para devolver slides borradas con sus mismos IDs.
- **R2.12**: Modos de respuestas (P-110), en `config.responsesVisibility` de cada pregunta que no es de quiz: `LIVE` (los resultados se publican en el canal público a medida que llegan), `ON_CLICK` (por defecto: el público recibe solo `response.count` hasta que el presentador revela) y `PRIVATE` (el público nunca recibe resultados; solo el canal del host). "Aplicar a todas" lo copia a todas las slides de pregunta que no son de quiz; las preguntas del quiz (Fase 4) revelan por su cuenta y no muestran esta sección.
- **R2.13**: Respuestas correctas en opción múltiple común (P-123): `config.hasCorrectAnswers` y `choice.isCorrect`, sin puntaje ni ranking. Las correctas **no viajan al participante ni al canal público antes de revelar**: se envían en `results.revealed` (`correctChoiceIds`). Con `LIVE`, se revelan junto con los resultados desde el primer voto; con `PRIVATE`, solo se ven en la vista del presentador.
- **R2.14**: Layouts del editor por ancho del viewport (P-118): completo con 960 px o más, compacto de 600 a 959 px y móvil con 599 px o menos. El editor nunca se bloquea por el ancho y toda acción del escritorio está disponible en los tres layouts (P2.22). Cambiar de layout no recarga ni pierde la slide seleccionada, la cola de guardado ni el historial.
- **R2.9**: "Presentar" desde el editor crea o retoma la sesión directo en `LIVE`, con `currentSlideId` = slide seleccionada y su pregunta aceptando respuestas. En `LOBBY` no se aceptan respuestas.

### Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional.

#### F2.1 — Editor y catálogo de slides

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-01 | El dueño abre `/app/p/{key}/edit` | Carga | Ve miniaturas numeradas, el lienzo con la slide seleccionada y el panel Editar. La URL refleja la slide (`?slide=`) | E | `editor.e2e › carga` |
| F2-02 | El catálogo "+ Nueva slide" | Se abre | Muestra los grupos Preguntas, Quiz y Contenido. Opción múltiple y Texto están habilitadas; el resto aparece deshabilitado con "Pronto" | E | `editor.e2e › catálogo` |
| F2-03 | Una slide seleccionada | Se crea una opción múltiple | Se inserta después de la seleccionada con "¿Cuál de estas…?", 3 opciones vacías y queda seleccionada | I, E | `slides.int › crear después` |
| F2-04 | Una presentación con 100 slides | Se intenta crear otra | 409 `SLIDE_LIMIT` y aviso "Llegaste al máximo de 100 slides" | I | `slides.int › límite` |
| F2-05 | Un usuario sin acceso a la presentación | Llama a cualquier endpoint del editor | 404 | I | `editor-access.int` |
| F2-06 | La URL `?slide=` de una slide inexistente | Se abre | Selecciona la primera slide sin error | E | `editor.e2e › slide inexistente` |

#### F2.2 — Edición sobre el lienzo

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-07 | Clic en el título | Se edita | Aparece la barra con tamaño, B, I, U, link, color y anillo de caracteres; Esc sale de la edición | E | `canvas.e2e › barra título` |
| F2-08 | El título con 250 caracteres | Se escribe otro | No se agrega, el anillo se pone en rojo y aparece "Máximo 250 caracteres"; la API rechaza 251 con 400 `VALIDATION_ERROR` (P-116) | E, I | `canvas.e2e › límite título` |
| F2-09 | Texto con negrita y un link | Se guarda y se recarga | Se conserva como `StyledText`. Un link `javascript:` se descarta | U, I | `styled-text.spec`, `slides.int › styled title` |
| F2-10 | Clic en una opción | Se edita | Aparece la barra con ←, →, borrar y caracteres restantes | E | `canvas.e2e › barra opción` |
| F2-11 | Una opción en la primera posición | Se mira la barra | ← está deshabilitado; → mueve la opción y persiste el orden | E, I | `choices.int › reordenar` |
| F2-12 | Una pregunta con 10 opciones | Se mira el borde o se envía una 11.ª por API | El "+" está oculto; la API devuelve 400 `CHOICE_LIMIT` "Máximo 10 opciones" | E, I | `canvas.e2e › máximo opciones` |
| F2-13 | Una pregunta con 2 opciones | Se intenta borrar una | El botón está deshabilitado ("Mínimo 2 opciones") y la API devuelve 400 | E, I | `choice-set.spec › mínimo` |
| F2-14 | Una opción vacía | Se guarda | 200 con `label=''` (borrador). En la vista y al presentar se muestra "Opción N" | U, I, E | `choice-set.spec › vacías` |
| F2-15 | Dos opciones editadas en menos de 500 ms | Se recarga después de "Guardado" | Están las dos ediciones (R2.3) | E | `autosave.e2e › serial` |
| F2-16 | Se pierde la red mientras se edita | Vuelve | Los cambios pendientes se reenvían y el indicador pasa de "Sin conexión" a "Guardado" | E | `autosave.e2e › offline` |
| F2-17 | Un PATCH que falla con 5xx | Reintenta | 3 reintentos a 1, 2 y 4 s. Si fallan, "No pudimos guardar. Reintentar" sin perder el texto | U, E | `autosave-queue.spec` |

#### F2.3 — Panel de opción múltiple y diseño

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-18 | El panel | Se cambia la visualización a dona, torta o puntos | El lienzo cambia al instante y se persiste | E, I | `mc-config.int` |
| F2-19 | "Mostrar porcentajes" activo | Hay votos | Las etiquetas muestran % redondeado y la suma de todas da 100 (método del mayor resto) | U | `percentages.spec` |
| F2-20 | Una config inválida enviada por API (por ejemplo `visualization: 'X'`) | Se guarda | 400 con el campo marcado | I | `mc-config.int › inválida` |
| F2-21 | Diseño: color de fondo y del texto | Se cambian | El lienzo y la presentación los usan. Con contraste < 4,5:1 se muestra una advertencia, pero se permite | U, E | `contrast.spec`, `design.e2e` |
| F2-22 | Diseño: imagen de contenido | Se sube un archivo de > 15 MB o que no es imagen | 413/415 con el texto de R2.8 (P-116) | I | `asset.int › validación` |
| F2-23 | Instrucciones de unión: "Aplicar a todas" | Se confirma | Todas las slides toman esa configuración | I | `slides.int › aplicar a todas` |

#### F2.4 — Orden y gestión de slides

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-24 | 5 slides | Se arrastra la 2 a la posición 4 | Un único `PUT .../slide-order` y el orden persiste al recargar | I, E | `slides.int › reordenar` |
| F2-25 | Un `slide-order` con IDs faltantes, duplicados o de otra presentación | Se envía | 400 y el orden no cambia (transacción) | I | `slides.int › orden inválido` |
| F2-26 | Clic derecho en una miniatura | Se elige Duplicar (o ⌘D) | Aparece una copia inmediatamente después, con preguntas y opciones, **sin resultados**, y queda seleccionada | I, E | `slides.int › duplicar` |
| F2-27 | Copiar en la presentación A | Se pega en la presentación B | Se crea la slide en B, después de la seleccionada | E | `clipboard.e2e` |
| F2-28 | Clic derecho → Eliminar en una slide con resultados | Se confirma | Se pide confirmación "Esta slide tiene resultados que se van a borrar"; al confirmar se borran slide y resultados | E, I | `slides.int › borrar con resultados` |
| F2-29 | Una presentación con una sola slide | Se elimina | Se borra (P-20); el editor muestra el estado vacío "¿Qué quieres crear?" y Vista previa y Presentar quedan deshabilitados | I, E | `slides.int › última` |
| F2-30 | "Ocultar al presentar" | Se activa | La miniatura se ve atenuada con un ícono. Se respeta en la Fase 3 | E | `slides.e2e › oculta` |
| F2-31 | La vista de grilla | Se abre y se usa el zoom −/+ | Muestra todas las slides; el arrastre también reordena desde la grilla | E | `grid-view.e2e` |

#### F2.5 — Votar en vivo

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-32 | Una pregunta en vivo, sin selección múltiple | El participante elige una opción y toca Enviar | 201 y "¡Gracias! Recibimos tu respuesta"; el botón queda deshabilitado mientras viaja | E | `vote.e2e › simple` |
| F2-33 | Selección múltiple activa | Elige 2 opciones | Se acepta y suma en las dos | I | `mc-handler.spec › múltiple` |
| F2-34 | Sin selección múltiple | Llega una respuesta con 2 opciones por API | 400 `INVALID_RESPONSE` | U, I | `mc-handler.spec › rechaza múltiple` |
| F2-35 | Una `choiceId` que no pertenece a la pregunta | Llega | 400 `VALIDATION_ERROR` con `issues[].path=['choiceId']` | U, I | `mc-handler.spec › opción ajena` |
| F2-36 | Una pregunta que no es la actual de la sesión, o en `CLOSED` | Llega una respuesta | 409 `QUESTION_NOT_ACCEPTING` | I | `submit-response.int › no aceptando` |
| F2-37 | `allowResponseChange` activo (R2.5) | El participante vota A y después B | El agregado queda A=0, B=1; los encuestados siguen siendo 1 | U, I | `mc-handler.spec › reemplazo` |
| F2-38 | 5 votos | Se miran las pantallas | El presentador ve barras actualizadas y "5 de 5 respondieron" en menos de 1 s | E | `vote.e2e › en vivo` |
| F2-39 | `responsesVisibility` en `ON_CLICK` (R2.12) | Se vota | El canal público solo recibe `response.count`; el host recibe `results.updated`. Al revelar, el público recibe `results.revealed`. Con `LIVE`, el público recibe `results.updated` en cada lote | I | `results-publisher.int › al hacer clic` |
| F2-40 | 50 respuestas concurrentes a la misma pregunta | Se agregan | El agregado es exacto (lock optimista + reintento) | I | `submit-response.int › concurrencia` |
| F2-41 | 100 votos en 3 s | Se publica | 10 o menos `results.updated` (throttle de 300 ms) y el último refleja los 100 | I | `results-publisher.int › throttle` |
| F2-42 | Un participante que manda 6 respuestas en 1 s | La sexta | 429 (R2.6) | I | `submit-response.int › rate limit` |
| F2-43 | 300 participantes votando en 10 s | Se mide | Agregado exacto y p95 de commit → evento recibido < 300 ms | NF | `load › vote-burst-300` |

#### F2.6 — Reglas cuando hay resultados

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-44 | Una presentación con respuestas en cualquier sesión | Se vuelve de presentar o se abre el editor | Aparece el banner "Tienes resultados de N participantes · Ver resultados · Borrar resultados" arriba del lienzo, con N igual al badge de Resultados (P-111, P-120) | E | `results-lock.e2e › banner` |
| F2-45 | Ese mismo estado | Se intenta borrar una opción | Botón deshabilitado con tooltip; la API devuelve 409 `RESULTS_LOCK` | U, I, E | `results-lock-policy.spec`, `choices.int › lock` |
| F2-46 | Ese mismo estado | Se renombra una opción | Se permite; los resultados se mantienen asociados por `choiceId` | I | `choices.int › renombrar con resultados` |
| F2-47 | Ese mismo estado | Se intenta cambiar a un tipo incompatible (R2.7) | Los tipos incompatibles aparecen deshabilitados en el selector; la API devuelve 409 `RESULTS_LOCK` con `change:'TYPE'` | E, I | `question-type.int › lock` |
| F2-48 | Una presentación con resultados y sin sesiones LOBBY ni LIVE | Se confirma "Borrar resultados" en el diálogo de dos pasos (P7.8 de la Fase 7) | Se borran respuestas y agregados de todas las sesiones de la presentación, se levantan los bloqueos y se publica `results.cleared` | I, E | `clear-results.int` |


#### Motion y comportamiento visual

Valores de [[Sistema de diseño y biblioteca de componentes]]: las tolerancias son ±10 % salvo que se indique otra cosa. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-49 | El botón "+ Nueva slide" | Se abre el catálogo | Es un `Popover`: translateY −10→0 + scale 0,9→1 en 250 ms y fade 150 ms (DS-03); el "+" rota con `bounce`. Al cerrar, la inversa en 150 ms `motion.ease.exit` (DS-04) | E | `editor.motion.e2e › catálogo` |
| F2-50 | Clic en otra miniatura | Cambia la slide | Cambio **instantáneo** (`instant`), sin crossfade; la miniatura seleccionada muestra el outline de inmediato | E | `editor.motion.e2e › cambio instantáneo` |
| F2-51 | Un título largo | Se escribe | `AutoFitText` reduce el tamaño para que entre en su caja, sin animar y sin desbordar | U, E | `auto-fit-text.spec`, `canvas.e2e › autofit` |
| F2-52 | Clic en un título u opción | Aparece la `FloatingToolbar` | Fade + translateY 4 px en 150 ms, anclada debajo del elemento | E | `canvas.motion.e2e › toolbar` |
| F2-53 | Arrastre de una miniatura | Se arrastra | La miniatura levantada lleva `shadow-pop`; las demás se reacomodan con `layoutShift` (250 ms) | E | `rail.motion.e2e › drag` |
| F2-54 | Votos nuevos en vivo | Llegan | Las barras crecen en 750 ms `ease` desde el valor actual (DS-07); los números cambian con `OdometerNumber`; "N de M" con `ProgressBar` (400 ms) | E | `vote.motion.e2e › barras` |
| F2-55 | El indicador de guardado | Cambia de estado | Crossfade de texto `fast` entre "Guardando…", "Guardado", "Sin conexión" y "Error" | E | `autosave.motion.e2e` |
| F2-56 | La carga inicial del editor | Se abre | `Skeleton` en las tres zonas con preset `fadeIn` (`motion.duration.base`) hasta tener datos; sin parpadeo de contenido vacío | E | `editor.e2e › skeleton` |


#### F2.7 — Correcciones y cobertura de la revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-57 | Una presentación con slides y sin sesión activa | El dueño toca "Presentar" con la slide 3 seleccionada | Se crea la sesión directo en `LIVE` con `currentSlideId` = slide 3 y su pregunta aceptando respuestas (R2.9); si ya había una sesión activa, se retoma | I, E | `present.int › presentar desde editor` |
| F2-58 | Una sesión en `LOBBY` | Un participante envía una respuesta | 409 `QUESTION_NOT_ACCEPTING` "Esta pregunta no está recibiendo respuestas" | I | `submit-response.int › lobby` |
| F2-59 | Una presentación con una sesión LOBBY o LIVE | Se intenta "Borrar resultados" | 409 `SESSION_LIVE` "Termina la sesión para borrar los resultados"; la opción aparece deshabilitada con ese tooltip | I, E | `clear-results.int › sesión activa` |
| F2-60 | Una imagen de 16 MB o un archivo .exe renombrado a .png | Se sube a `POST /api/assets` | 413 `FILE_TOO_LARGE` o 415 `UNSUPPORTED_FILE_TYPE` con el texto de R2.8; el tipo se valida por contenido, no por extensión | U, I | `assets.int › validación` |
| F2-61 | Un SVG con `<script>` | Se sube | Se guarda sanitizado, sin scripts ni handlers `on*` | U | `svg-sanitizer.spec` |
| F2-62 | Una opción de opción múltiple | Se le agrega una imagen | La opción muestra la imagen en el lienzo, en el celular y en los resultados; quitarla la borra | I, E | `choices.e2e › imagen por opción` |
| F2-63 | Una slide de opción múltiple sin resultados | Se cambia a Select Answer y vuelve | Título, opciones e imagen se conservan (R2.7) | I | `question-type.int › cambio compatible` |
| F2-64 | El nombre de la presentación en el header | Se abre su chevron | Menú: Renombrar, Mover, Duplicar, Descargar PDF ★, Elegir slides ★, Eliminar. Los ★ muestran `PaidFeatureBadge` en Free | E | `editor-header.e2e › menú nombre` |
| F2-65 | El editor | Se toca "Vista previa" | Se abre la vista previa en doble pantalla: "Tu pantalla" y el celular interactivo, sin registrar respuestas reales (P-112, P2.16) | E | `preview.e2e › doble pantalla` |
| F2-66 | El header y el riel de paneles | Se pasa el mouse o el foco por cada botón de ícono | Cada uno tiene `Tooltip` con su nombre y, si tiene, el atajo | E | `editor.a11y.e2e › tooltips` |
| F2-67 | El texto del título seleccionado | Se usa la barra de formato | Hay negrita, cursiva, tachado y color; "Más colores" ★ abre el selector libre (Free ve `PaidFeatureBadge`) | E | `canvas.e2e › formato título` |
| F2-68 | El panel de diseño | Se usan color por opción ★, imagen de fondo ★ u ocultar logo ★ | En Free se ven con `PaidFeatureBadge` y abren el diálogo de upgrade (402 `UPGRADE_REQUIRED` en la API); en el plan pago se aplican | E, I | `design-panel.e2e › pagas` |
| F2-69 | Una slide con colores propios | Se toca "Volver a colores del tema" | La slide vuelve a heredar los colores del tema | E | `design-panel.e2e › volver al tema` |
| F2-70 | El panel de la slide | Se edita la etiqueta del encabezado y la información para participantes | Se guardan y se muestran arriba de la slide y en el celular | I, E | `slide-settings.e2e › encabezado` |
| F2-71 | El portapapeles de slides vacío | Se abre el menú de la miniatura | "Pegar" está deshabilitado; con algo copiado, `POST /api/presentations/:id/slides/paste` inserta después de la seleccionada (Ctrl/Cmd+C y Ctrl/Cmd+V) | I, E | `slides.e2e › pegar` |
| F2-72 | La sección "Mostrar respuestas" | Se elige "Aplicar a todas" | Se copia `responsesVisibility` a todas las slides de pregunta que no son de quiz, en una transacción (R2.12) | I | `slides.int › aplicar a todas` |
| F2-73 | El lienzo | Se toca el botón QR | Se previsualiza el bloque de unión (código y QR) sobre la slide | E | `canvas.e2e › qr` |
| F2-74 | El banner de resultados | Se toca "Ver resultados" | Abre la vista de resultados de esa pregunta (Fase 7) | E | `results-lock.e2e › ver resultados` |
| F2-75 | El catálogo de slides | Se pasa el mouse por un grupo | `Tooltip` que explica el grupo | E | `catalog.e2e › tooltip grupo` |
| F2-76 | Una slide | Se editan las notas del presentador | `PATCH /api/slides/:id` con `speakerNotes` (≤ 5.000 caracteres) se guarda con el autosave | I | `slides.int › notas` |
| F2-77 | Una pregunta con resultados | Se borra el resultado de esa sola pregunta | `DELETE /api/questions/:qid/results` borra solo esa pregunta y publica `results.cleared`; con sesión activa → 409 `SESSION_LIVE` | I | `clear-results.int › por pregunta` |


#### F2.8 — Pantallas en detalle (relevamiento 27-nov)

Cubre lo relevado en [[Relevamiento detallado - Editor]] que no estaba en F2.1 a F2.7. Las pantallas están en "Pantallas en detalle" (P2.1 a P2.18).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-78 | Una presentación sin slides | Se abre el editor | El lienzo muestra "¿Qué quieres crear?" con "Empezar de cero"; Vista previa y Presentar están deshabilitados con el tooltip "Agrega una slide para continuar"; en el riel, Editar, Diseño, Interactividad y Comentarios están deshabilitados y Temas y Plantillas activos | E | `editor.e2e › estado vacío` |
| F2-79 | El estado vacío | Se toca "Empezar de cero" | Se abre el catálogo (P2.6) anclado al botón; el tipo elegido crea la slide 1 y queda seleccionada. Desde esta fase reemplaza el atajo de la F1 que agregaba una slide de texto | E | `editor.e2e › empezar de cero` |
| F2-80 | El nombre de la presentación | Se edita y se presiona Enter o se sale del campo | Se guarda (máximo 150, el campo no acepta más) y el `<title>` de la pestaña pasa a "{nombre} · Tribu" al instante; Esc revierte al valor anterior | E, I | `editor-header.e2e › renombrar` |
| F2-81 | El nombre borrado por completo o solo con espacios | Se confirma | Se repone "Presentación sin título" (se guarda recortado); la API rechaza `name` vacío con 400 `VALIDATION_ERROR` | U, I, E | `presentation-name.spec`, `editor-header.e2e › nombre vacío` |
| F2-82 | Cambios en la cola de guardado | Se toca "Volver" o se cierra la pestaña | Volver espera a que la cola se vacíe (hasta 3 s) y navega a `/app`; si la cola falla, `Dialog` "Hay cambios sin guardar" con "Salir igual" y "Quedarme". Cerrar la pestaña con cambios pendientes dispara el aviso nativo (`beforeunload`) | E | `autosave.e2e › salir con pendientes` |
| F2-83 | Una presentación con 2 sesiones de 4 y 6 participantes | Se mira la pestaña Resultados | El badge muestra 10; sin resultados muestra 0 en `fg-muted`. Al tocarla se abre la vista de resultados de la Fase 7 | E | `editor-header.e2e › pestaña resultados` |
| F2-84 | El popover Configuración (⚙) | Se elige otro valor en "Idioma de los participantes" | Guarda `participantLocale` (el mismo campo de F3-64) y el indicador pasa a "Guardado"; si falla, vuelve al valor anterior con `Toast` "No pudimos cambiar el idioma. Inténtalo de nuevo" | E | `editor-settings.e2e › idioma` |
| F2-85 | El foco fuera de un campo de texto | Se presiona ↓ o ↑ | Se selecciona la slide siguiente o anterior, `?slide=` cambia y la miniatura se trae a la vista; en la primera, ↑ no hace nada, y en la última, ↓ tampoco. Con el foco en un campo, las flechas mueven el cursor | E | `rail.e2e › flechas` |
| F2-86 | Una miniatura enfocada sin resultados | Se presiona Supr o Retroceso | Se borra al instante y queda seleccionada la siguiente (o la anterior, si era la última); con resultados, abre el `ConfirmDialog` de F2-28 | E | `rail.e2e › supr` |
| F2-87 | Una miniatura enfocada | Se presiona Espacio, ↓ ↓ y Espacio | Se mueve dos posiciones con un único `PUT .../slide-order`; un anuncio `aria-live` dice "Slide 2 movida a la posición 4"; Esc antes del segundo Espacio cancela sin cambios | E | `rail.a11y.e2e › reordenar con teclado` |
| F2-88 | Una sola slide visible y el resto ocultas | Se abre su menú contextual | "Ocultar al presentar" está deshabilitado con el tooltip "No puedes ocultar todas las slides"; la API rechaza el PATCH con 400 `VALIDATION_ERROR` y ese texto | I, E | `slides.int › no ocultar todas` |
| F2-89 | Una miniatura | Se abre el menú con clic derecho, Shift+F10 o la tecla de menú | Ítems en orden: Copiar ⌘C, Duplicar ⌘D, Pegar ⌘V, Eliminar Supr, separador, Nueva slide, "Ocultar al presentar" (o "Mostrar al presentar" si ya está oculta) y, desde la Fase 9, Comentar. Los atajos se muestran con ⌘ en macOS y Ctrl en el resto | E | `slide-menu.e2e › ítems` |
| F2-90 | El menú contextual de la slide 4 con la slide 2 seleccionada | Se elige "Nueva slide" y un tipo | La nueva slide se inserta después de la 4 (la del menú) y queda seleccionada | E | `slide-menu.e2e › nueva después` |
| F2-91 | La vista de grilla | Se usan Alejar y Acercar, doble clic en una miniatura o Esc | El zoom va de 2 a 6 columnas (por defecto 4) y se recuerda por usuario; los botones se deshabilitan en los extremos. Doble clic o Enter vuelve al editor con esa slide; Esc o "Vista de lista" vuelve con la selección actual | E | `grid-view.e2e › zoom y salida` |
| F2-92 | El catálogo abierto | El puntero o el foco pasa por Opción múltiple | El lienzo muestra una vista previa grande del tipo con datos de ejemplo y una burbuja con su descripción; al salir, vuelve a la slide actual sin haber creado nada | E | `catalog.e2e › vista previa` |
| F2-93 | El catálogo abierto | Se presiona Esc, se hace clic afuera o se toca × | Se cierra sin crear (salida de F2-49) y el foco vuelve a "+ Nueva slide" | E | `catalog.e2e › cerrar` |
| F2-94 | El catálogo abierto con el teclado | Se navega con flechas | El foco recorre la grilla de 2 columnas; Enter crea el tipo; los "Pronto" son enfocables con `aria-disabled`, muestran el tooltip "Llega pronto" y Enter no hace nada | E | `catalog.a11y.e2e` |
| F2-95 | Un elemento del lienzo seleccionado | Se presiona Enter, Esc, Esc y Tab | Enter entra en edición con el cursor al final; el primer Esc sale de la edición y deja el elemento seleccionado; el segundo lo deselecciona; Tab pasa al siguiente elemento (título → opciones en orden) | E | `canvas.a11y.e2e › enter esc tab` |
| F2-96 | El título en edición | Se elige Grande, Normal o Chico | Cada opción del `Select` se muestra en su tamaño; `AutoFitText` usa el elegido como máximo; se persiste en `styledTitle.size` y se ve igual al presentar | E, I | `canvas.e2e › tamaño título` |
| F2-97 | Texto seleccionado en el título | Se toca Enlace (o ⌘K) y se escribe `tribu.app` | Se aplica `https://tribu.app`; un texto que no es URL muestra "Ingresa un enlace válido" y no aplica; `javascript:` y `data:` se rechazan (F2-09) | U, E | `link-input.spec`, `canvas.e2e › enlace` |
| F2-98 | Una opción en edición | Se presiona Enter | No se crea otra opción ni un salto de línea; la etiqueta queda en una sola línea | E | `canvas.e2e › enter en opción` |
| F2-99 | La opción 2 de 3 seleccionada | Se toca el "+" de su borde | Se inserta una opción vacía en la posición 3, queda en edición y la anterior 3 pasa a 4; el "+" no aparece con 10 opciones | E, I | `canvas.e2e › agregar después` |
| F2-100 | Una pregunta sin resultados y con 4 opciones | Se borra la opción 2 | Se borra al instante, sin confirmación; las columnas se redistribuyen con `layoutShift` y la selección pasa a la nueva opción 2 | E | `canvas.e2e › borrar opción` |
| F2-101 | Texto escrito en una opción en edición | Se presiona ⌘Z dentro del campo | Deshace el tipeo de ese campo; al agotarse lo tipeado no sale del campo. Fuera de un campo en edición, ⌘Z usa el historial global (F2-143) | E | `canvas.e2e › deshacer texto` |
| F2-102 | Una pregunta sin votos | Se elige dona, torta o puntos | El lienzo muestra datos de ejemplo con el chip "Datos de ejemplo"; en barras muestra todo en 0. Ni la presentación ni el celular muestran nunca datos de ejemplo | E | `canvas.e2e › datos de ejemplo` |
| F2-103 | Una pregunta con 10 opciones de 150 caracteres | Se mira el lienzo | Las etiquetas se ajustan con `AutoFitText` sin desbordar ni superponerse y las columnas tienen el mismo ancho | E | `canvas.visual › 10 opciones largas` |
| F2-104 | El selector de color | Se abre | Muestra "Colores del tema" con 8 muestras (Fondo, Texto, Opción 1 a 6), cada una con `Tooltip` de su nombre y la actual con anillo; "Más colores ★" en Free abre `UpgradeDialog` | E | `color-picker.e2e › muestras` |
| F2-105 | La vista "Más colores" en el plan pago | Se escribe `#12` y después `#1A2B3C` | Con `#12` aparece "Usa un color HEX, por ejemplo #1A2B3C" y no se aplica; `#1A2B3C` (o 3 dígitos) se aplica en vivo. El cuentagotas solo aparece si el navegador soporta EyeDropper | U, E | `color-picker.spec` |
| F2-106 | Un título con el color "Opción 2" del tema y otro con un HEX libre | Se aplica otro tema (Fase 10) | El primero toma el nuevo color del tema; el segundo conserva su HEX | U, I | `styled-text.spec › color de tema` |
| F2-107 | El riel de paneles | Se toca Editar, después Diseño y después Diseño otra vez | Se abre Editar; Diseño lo reemplaza; el segundo clic lo cierra y el lienzo se agranda. El panel abierto se mantiene al cambiar de slide y la última pestaña se recuerda por usuario | E | `side-panel.e2e › riel` |
| F2-108 | El estado vacío | Se crea la primera slide | Se abre el panel "Editar" de esa slide | E | `editor.e2e › primer panel` |
| F2-109 | Una opción múltiple sin resultados | Se cambia el tipo a Texto | `ConfirmDialog` "Vas a perder las opciones de esta slide" con "Cambiar tipo" y "Cancelar"; al confirmar se conservan título e imagen y se borran las opciones | E, I | `question-type.int › incompatible sin resultados` |
| F2-110 | "Permitir elegir varias" activo | El participante abre la pregunta | Ve las opciones con checkbox y la ayuda "Puedes elegir varias opciones"; apagado, ve radios | E | `vote.e2e › varias` |
| F2-111 | Las instrucciones de unión de una slide | Se cambia el tipo de QR a Barra | El botón QR del pie del lienzo desaparece y abajo a la derecha del lienzo aparece la franja "Entra en tribu.app/join · {código}"; por defecto, QR en preguntas y Barra en Texto | E | `canvas.e2e › instrucciones de unión` |
| F2-112 | "Aplicar a todas" en una sección del panel | Se toca | `ConfirmDialog` "¿Aplicar a las N slides?" con "Aplicar" y "Cancelar"; al confirmar, `Toast` "Se aplicó a N slides" | E | `edit-panel.e2e › aplicar a todas` |
| F2-113 | "Etiqueta del encabezado" e "Información para participantes" | Se escriben 81 y 301 caracteres | Los campos no aceptan más de 80 y 300 (el anillo llega a 0 en `danger`); la API rechaza el exceso con 400 `VALIDATION_ERROR` | E, I | `slide-settings.int › límites` |
| F2-114 | Una slide sin colores propios | Se mira el panel Diseño | "Volver a colores del tema" está deshabilitado; se habilita en cuanto se cambia un color | E | `design-panel.e2e › volver deshabilitado` |
| F2-115 | El subpanel "Imagen de contenido" | Se arrastra un PNG de 2 MB sobre la zona | La zona se resalta al arrastrar, muestra el progreso y, al terminar, la imagen aparece con el diseño "A la derecha" (un cuarto del ancho, a sangre); el panel Diseño muestra la miniatura con "Cambiar" y "Quitar imagen" | E | `content-image.e2e › subir` |
| F2-116 | Una imagen de contenido sin texto alternativo | Se selecciona en el lienzo | La barra de la imagen muestra "Texto alternativo" con el aviso "Agrega un texto alternativo para que todos entiendan la imagen" (no bloquea); se guarda con hasta 250 caracteres | E, I | `content-image.e2e › texto alternativo` |
| F2-117 | Una imagen con texto alternativo | Se presenta y se ve en el celular | El `<img>` lleva ese `alt` en la presentación, el celular y la miniatura; sin texto alternativo, `alt=""` | E | `content-image.e2e › alt en vivo` |
| F2-118 | El asa de notas del orador | Se toca | Las notas se abren con 120 px de alto (altura `motion.duration.base`), el lienzo se achica y `AutoFitText` recalcula; el estado abierto se recuerda por usuario; el contador aparece desde 4.500 caracteres | E | `speaker-notes.e2e` |
| F2-119 | La vista previa abierta en la slide 2 de 5 | Se presiona →, después Esc | Pasa a la slide 3 dentro del celular; Esc cierra y el editor queda en la slide 3 | E | `preview.e2e › navegar y cerrar` |
| F2-120 | Texto seleccionado dentro de un campo en edición | Se presiona ⌘C, ⌘V o ⌘D | ⌘C y ⌘V copian y pegan texto (no slides); ⌘D no duplica la slide. Fuera de un campo, actúan sobre la slide seleccionada | E | `shortcuts.e2e › contexto` |
| F2-121 | Una presentación con 100 slides | Se mira el rail | "+ Nueva slide" y "Nueva slide" del menú están deshabilitados con el tooltip "Llegaste al máximo de 100 slides" (F2-04) | E | `rail.e2e › límite` |
| F2-122 | Cualquier botón de ícono con atajo | Se muestra su tooltip en macOS y en Windows | En macOS dice ⌘; en Windows y Linux, Ctrl | U | `shortcut-label.spec` |
| F2-123 | Un control ★ en Free (Más colores, color de opción, imagen de fondo, ocultar logo, PDF) | Se toca | Se abre `UpgradeDialog` con el badge del plan mínimo; nunca un error inline ni un cambio aplicado; Esc lo cierra y el foco vuelve al control | E | `paywall.e2e › editor` |
| F2-124 | `GET /api/presentations/:id/editor` que responde 5xx | Se abre el editor | En lugar del skeleton aparece "No pudimos abrir la presentación" con "Reintentar"; reintentar vuelve a pedir los datos | E | `editor.e2e › error de carga` |
| F2-125 | Una presentación inexistente o sin acceso (404, F2-05) | Se abre su URL | "Esta presentación no existe o no tienes acceso" con "Ir al inicio"; no se filtra si existe | E | `editor.e2e › 404` |
| F2-126 | Un PATCH que tarda 200 ms y otro que tarda 900 ms | Se mira el indicador | Con el de 200 ms pasa directo a "Guardado" sin mostrar "Guardando…"; con el de 900 ms, "Guardando…" aparece a los 300 ms | U, E | `autosave-indicator.spec` |
| F2-127 | Una slide de Texto | Se escribe `## ` y después `- ` al inicio de una línea del cuerpo | La línea pasa a Encabezado 2 y la siguiente a lista con viñetas; la barra muestra estilo, negrita, cursiva, tachado, color, alineación, listas, enlace y el contador; todo se guarda como `StyledText` | U, E | `rich-text.spec › atajos`, `canvas.e2e › texto` |
| F2-128 | Una columna del cuerpo de una slide de Texto con 800 caracteres | Se escribe otro | No se agrega, el anillo queda en `danger` y aparece "Máximo 800 caracteres"; la API rechaza 801 en una columna con 400 `VALIDATION_ERROR` | E, I | `canvas.e2e › límite cuerpo` |
| F2-129 | El panel derecho | Se abre o se cierra | El lienzo se reacomoda con `layoutShift` en `motion.duration.base` `motion.ease.standard`, sin saltos; el contenido del panel cambia de pestaña con fade `fast` (`SidePanel`); con reducción de movimiento, fade ≤ 150 ms (DS-08) | E | `editor.motion.e2e › panel` |
| F2-130 | Una opción nueva o borrada | Cambia la cantidad de columnas | Las columnas existentes se reacomodan con `layoutShift` (250 ms) y la nueva entra con fade `fast`; el "+" del borde aparece con fade `fast` al seleccionar | E | `canvas.motion.e2e › columnas` |


#### F2.9 — Decisiones P-110 a P-123 (27-nov)

Aplica las respuestas de Gabriel a DP-09 a DP-22 del [[Decisiones pendientes - Relevamiento detallado]]. P-118 se resolvió después con el relevamiento del editor en pantallas chicas (P2.22 a P2.26, R2.14, F2.10); P-120 ya estaba en F2-83 y se usa también en el banner (F2-44).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-131 | Una slide de opción múltiple nueva | Se abre el panel Editar | La sección "Mostrar respuestas" tiene "En vivo", "Al hacer clic" (seleccionado, con `Badge` "Recomendado") y "Privadas", cada uno con su ayuda; la config guarda `responsesVisibility: 'ON_CLICK'` (P-110) | I, E | `mc-config.int › modo por defecto` |
| F2-132 | `responsesVisibility` en `PRIVATE` | Se vota y el presentador intenta revelar | El canal público nunca recibe `results.updated` ni `results.revealed`; el host sí recibe `results.updated`. `POST .../reveal` devuelve 409 `RESULTS_PRIVATE` | I | `results-publisher.int › privadas` |
| F2-133 | Una presentación con 3 opciones múltiples, 1 Texto y 2 preguntas de quiz | Se elige "Privadas" y "Aplicar a todas" en una de las opciones múltiples | El `ConfirmDialog` dice "¿Aplicar a las 3 slides?"; al confirmar, solo las 3 opciones múltiples cambian y `Toast` "Se aplicó a 3 slides" | I, E | `edit-panel.e2e › aplicar modo a todas` |
| F2-134 | El banner de resultados visible | Se toca × y después se intenta borrar una opción | El banner se oculta en esta visita (vuelve al abrir otra vez el editor o al volver de una sesión con resultados), y borrar la opción sigue bloqueado (R2.4) | E | `results-lock.e2e › ocultar banner` |
| F2-135 | El banner de resultados con la Fase 7 desplegada | Se toca "Borrar resultados" y se confirman los dos pasos | Se abre P7.8 con la última sesión como alcance (P-175); al confirmar se llama a `ClearResults?sessionId=`; si no quedan resultados de otras sesiones, el banner sale con fade `fast`, el badge pasa a 0 y se levantan los bloqueos (con otras sesiones, ver F2-206). Sin la Fase 7, el botón no está; con sesión activa, deshabilitado (F2-59) | I, E | `results-banner.e2e › borrar` |
| F2-136 | La vista previa abierta en una opción múltiple | Se vota la opción 2 en el celular | En menos de 300 ms la barra 2 de "Tu pantalla" sube a 1 y el contador pasa a 1; no sale ninguna llamada a `/responses` ni se crea sesión; al cerrar y reabrir, todo vuelve a 0. "Tu pantalla" muestra el código de prueba marcado "De prueba" | E | `preview.e2e › votos de prueba` |
| F2-137 | La vista previa | Se enciende "Mostrar respuestas de prueba" | "Tu pantalla" suma datos de ejemplo del generador de la Fase 3 (los mismos para la misma slide) con el chip "Mostrando ejemplos ×"; al apagar quedan solo los votos del celular. Nada llega a la base ni al badge de Resultados | U, E | `preview.e2e › ejemplos` |
| F2-138 | La vista previa de una slide en `ON_CLICK` y otra en `PRIVATE` | Se vota en el celular | En `ON_CLICK`, "Tu pantalla" muestra "Las respuestas están ocultas" debajo del título hasta tocar "Mostrar respuestas" (o H); en `PRIVATE`, "Respuestas privadas: solo tú las ves en la vista del presentador" y no hay botón para mostrarlas | E | `preview.e2e › modos` |
| F2-139 | Una opción múltiple con 5 opciones | Se activa "Permitir elegir varias" | Aparece "Máximo de selecciones" vacío con el placeholder "Sin límite" (`maxSelections: null`); se acepta de 2 a 5. Al apagar el toggle, el campo se oculta y vuelve a `null` (P-113) | E, I | `mc-config.int › máximo de selecciones` |
| F2-140 | `maxSelections` = 2 | El participante abre la pregunta y marca 2 opciones; y por API llegan 3 | Ve "Elige hasta 2 opciones"; al marcar 2, las demás quedan con `aria-disabled` y la ayuda "Ya elegiste 2. Desmarca una para cambiarla"; la API rechaza 3 con 400 `INVALID_RESPONSE` | U, I, E | `mc-handler.spec › máximo`, `vote.e2e › hasta N` |
| F2-141 | `maxSelections` = 4 con 4 opciones | Se borra una opción | `maxSelections` pasa a 3 en la misma escritura y el campo muestra "El máximo es 3" (R2.10); deshacer el borrado no devuelve el 4 (lo devuelve otro ⌘Z) | U, I | `choice-set.spec › ajusta máximo` |
| F2-142 | "Máximo de selecciones" con 3 opciones | Se escribe 9 y se sale del campo; después se escribe 1 y se sale | Queda 3 con la ayuda "El máximo es 3" debajo del campo; después queda 2 con "El mínimo es 2"; nunca en rojo, se guarda el valor ajustado y la ayuda se anuncia con `aria-live`; por API, 9 da 400 `VALIDATION_ERROR` (R2.10) | U, E | `number-input.spec › ajuste al salir`, `mc-config.e2e › ajuste` |
| F2-143 | Una pregunta sin resultados con 4 opciones | Se borra la opción 2, se presiona ⌘Z fuera de todo campo y después ⌘⇧Z | ⌘Z devuelve la opción a la posición 2 con su texto, color, imagen e ID, la selecciona y anuncia "Deshecho: borrar opción"; ⌘⇧Z la vuelve a borrar. En Windows, Ctrl+Y rehace igual | E, I | `editor-history.e2e › opción` |
| F2-144 | Una presentación de 5 slides | Se duplica la 2, se mueve la 5 al principio, se borra la 3 (sin resultados) y se presiona ⌘Z tres veces | Se deshace en orden inverso: vuelve la 3 con sus IDs (`RestoreSlides`), vuelve el orden y desaparece la copia; cada paso selecciona la slide afectada en el rail | E, I | `editor-history.e2e › slides` |
| F2-145 | El título editado de "Hola" a "Hola mundo" | Se sale del campo y se presiona ⌘Z | Vuelve "Hola" de una sola vez (toda la edición del campo es una entrada); dentro del campo en edición, ⌘Z deshace el tipeo carácter a carácter como un campo normal | E | `editor-history.e2e › texto` |
| F2-146 | 101 acciones seguidas en el editor | Se presiona ⌘Z 101 veces y después se recarga | Se deshacen 100 y la 101.ª no hace nada; después de recargar, ⌘Z no hace nada (el historial no persiste). Una acción nueva después de deshacer vacía la pila de rehacer (R2.11) | U | `editor-history.spec › tope y recarga` |
| F2-147 | Una opción agregada antes de presentar y una sesión que dejó resultados | Se vuelve al editor y se presiona ⌘Z | Deshacer "agregar opción" sería borrarla: la API devuelve 409 `RESULTS_LOCK`, aparece `Toast` "No se puede deshacer este cambio", la entrada se descarta y el siguiente ⌘Z sigue con la anterior. Borrar resultados nunca entra al historial | I, E | `editor-history.e2e › choque` |
| F2-148 | Una slide de opción múltiple con el título y una opción | Se cambian el color de fondo, la visualización y el modo de respuestas, y se presiona ⌘Z tres veces | Cada ⌘Z revierte un cambio de panel en orden inverso, con el panel correspondiente abierto y el control afectado enfocado | E | `editor-history.e2e › paneles` |
| F2-149 | El subpanel de imagen, pestaña Subir | Se suben un HEIC de 4 MB, un GIF animado de 10 MB y un AVIF | Los tres se aceptan (R2.8); el HEIC se ve en Chrome y Firefox (se convirtió a WebP), el GIF conserva la animación en el lienzo, la presentación y el celular | I, E | `assets.int › formatos`, `content-image.e2e › formatos` |
| F2-150 | La pestaña Fotos | Se escribe "biblioteca" y se toca el primer resultado | A los 300 ms se llama a `GET /api/stock-media?kind=PHOTO&q=biblioteca`; la grilla de 2 columnas carga más al hacer scroll; el clic aplica la foto al instante con el diseño actual, el texto alternativo del proveedor y la atribución que exige su licencia. La clave del proveedor nunca llega al navegador | I, E | `stock-media.int`, `content-image.e2e › banco` |
| F2-151 | El proveedor del banco caído o que tarda más de 5 s | Se busca | La grilla muestra "No pudimos cargar las imágenes. Inténtalo de nuevo" con "Reintentar"; sin resultados, "No encontramos resultados para «{búsqueda}». Prueba con otra palabra"; la pestaña Subir sigue funcionando | E | `content-image.e2e › banco caído` |
| F2-152 | Una imagen de contenido seleccionada en el lienzo | Se abre "Diseño" y se elige "Mitad izquierda" | El popover muestra los 8 diseños en 2 × 4 con el actual marcado; la imagen pasa a ocupar la mitad izquierda a sangre en el lienzo, la miniatura y la presentación; el valor se guarda en `contentImage.layout` | E, I | `content-image.e2e › diseño` |
| F2-153 | Una foto en el lienzo | Se toca "Recortar", se achica el recuadro y se aplica; después "Restablecer" | El recorte se guarda como fracciones (`crop`) sin modificar el archivo original y se ve igual en la presentación; "Restablecer" vuelve a la imagen completa; Esc cancela sin cambios. Con un GIF animado o un SVG, "Recortar" está deshabilitado | U, E | `image-crop.spec`, `content-image.e2e › recorte` |
| F2-154 | La pestaña GIFs | Se busca cualquier término | `GiphyStockMediaAdapter` llama a GIPHY con `rating=pg` (solo contenido `g` o `pg`, P-173) y el pie muestra "Powered by GIPHY" (F2-199) | I | `stock-media.int › filtro de contenido` |
| F2-155 | El editor | Se toca "?" en la esquina inferior derecha | Se abre un menú hacia arriba con "Videos y guías", "Atajos de teclado" (con ⌘/) y, si existe el centro de ayuda, "Centro de ayuda", que se abre en una pestaña nueva (P-119) | E | `help-menu.e2e` |
| F2-156 | El menú de ayuda | Se elige "Videos y guías", después una categoría y un video | Se abre el modal de ayuda con las categorías a la izquierda y las tarjetas a la derecha; el video se reproduce dentro del modal con subtítulos; Esc cierra y el foco vuelve a "?"; lo editado sigue igual | E | `help-modal.e2e` |
| F2-157 | El foco fuera de un campo de texto | Se presiona ⌘/ o ? | Se abre "Atajos de teclado" con las columnas Slides, Texto, Edición y Ayuda, generadas desde el mapa de comandos del editor y con ⌘ o Ctrl según la plataforma; con el foco en un campo, ? se escribe como texto | E | `shortcuts-dialog.e2e › editor` |
| F2-158 | Un fondo blanco | Se elige un amarillo claro para el título y otro para la barra de la opción 2 | Junto al `ColorPicker` aparece "El contraste es bajo (X:1). Puede costar leerlo" para el título (< 4,5:1) y para la barra (< 3:1); el cambio se aplica igual y el aviso desaparece al elegir un color con contraste (P-121) | U, E | `contrast.spec`, `a11y-warnings.e2e › contraste` |
| F2-159 | Una imagen subida en una opción y otra elegida del banco | Se seleccionan en el lienzo | La subida sin texto alternativo muestra el aviso de F2-116 en su barra y un ícono `warning` en su fila del panel; la del banco llega con el texto alternativo del proveedor y no muestra aviso. Ningún aviso bloquea | E | `a11y-warnings.e2e › texto alternativo` |
| F2-160 | Una slide de Texto con una columna | Se toca el "+" del borde dos veces y se intenta una cuarta | Hay 3 columnas de igual ancho, la nueva queda en edición y el "+" desaparece con 3; con 1 columna, "Borrar columna" sigue habilitado y deja 0 (F2-207, P-175); cada columna acepta hasta 800 caracteres y se guarda en `styledBody.columns` (P-122) | E, I | `canvas.e2e › columnas` |
| F2-161 | "Animar ítems de la lista" activo en una slide con 2 columnas y 4 ítems de lista | Se presenta y se presiona → cinco veces | Los ítems aparecen de a uno (fade + translateY 8 px en `motion.duration.base`), primero los de la columna izquierda; el quinto → pasa a la slide siguiente y ← oculta el último ítem mostrado. Con reducción de movimiento aparecen sin desplazamiento. La navegación por ítem la implementa la Fase 3 | E | `text-slide.e2e › animar ítems` |
| F2-162 | Una opción múltiple común | Se activa "Marcar respuestas correctas" y se marca la opción 2 | Cada opción del lienzo muestra ✓ o ×; la barra de la opción muestra "Respuesta correcta" seleccionado en la 2; se guardan `hasCorrectAnswers` y `isCorrect`. Sin ninguna marcada aparece "Marca al menos una respuesta correcta", que no bloquea. No se calcula puntaje (P-123) | E, I | `mc-correct.e2e › marcar` |
| F2-163 | Una opción múltiple con la 2 correcta, en `ON_CLICK` | Un participante vota y después el presentador revela | Antes de revelar, ni la respuesta de `GET` del participante ni ningún evento público incluye `isCorrect`; al revelar, `results.revealed` trae `correctChoiceIds`, la pantalla marca ✓ en la barra 2 y el celular marca ✓ en la opción 2. No hay puntaje ni ranking | I, E | `results-publisher.int › correctas`, `vote.e2e › correcta revelada` |
| F2-164 | Respuestas correctas marcadas | Se elige "En vivo" en "Mostrar respuestas" | Aparece "Con respuestas en vivo, la correcta se ve desde el primer voto" con la acción "Cambiar a Al hacer clic", que cambia el modo al tocarla; con `PRIVATE`, la correcta solo se ve en la vista del presentador | E | `mc-correct.e2e › aviso en vivo` |
| F2-165 | Una opción múltiple común con resultados | Se cambia cuál es la correcta | Se permite (R2.4, R2.13): `ResultsLockPolicy` acepta el cambio y los resultados no cambian | U | `results-lock-policy.spec › correctas` |


#### F2.10 — Editor en pantallas chicas (P-118, relevamiento 27-nov)

Cubre P2.22 a P2.26 y R2.14. Todos son E en Playwright con viewports de 1024, 820, 768, 430 y 375 px (alto de 768, 1180, 1024, 932 y 812 px respectivamente) y `hasTouch` en los tres más chicos.

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-166 | El editor de una presentación con 12 slides | Se abre a 1024, 820, 768, 430 y 375 px de ancho | Nunca aparece un aviso de pantalla chica. A 1024 se monta el layout completo, a 820 y 768 el compacto y a 430 y 375 el móvil. En los cinco anchos `scrollWidth` es igual a `innerWidth` (sin scroll horizontal) | E | `editor-responsive.e2e › layouts por ancho` |
| F2-167 | El editor abierto | Se cambia el viewport a 960, 959, 600 y 599 px | 960 es completo, 959 y 600 son compactos y 599 es móvil (R2.14); el cambio no recarga la página | E | `editor-responsive.e2e › cortes` |
| F2-168 | El editor a 1024 px | Se abre el panel Editar | El panel de 328 px se superpone al lienzo con `shadow-panel` y el lienzo no cambia de tamaño ni de posición; el rail mide 184 px; la barra superior está completa, con las pestañas y Vista previa. Un clic en el lienzo no cierra el panel; × y Esc sí | E | `editor-responsive.e2e › 1024 panel superpuesto` |
| F2-169 | El editor a 820 y a 768 px | Se mira la barra superior y se abre ⋯ | La barra tiene Volver, el nombre, el indicador de guardado (solo ícono), Deshacer, Rehacer, ⚙, ⋯ y Presentar; no están las pestañas, Compartir, los colaboradores ni Vista previa. El ⋯ muestra la ubicación y, en orden, Vista previa, Resultados con su número, Compartir con participantes, Renombrar, Mover…, Duplicar, PDF ★, Elegir slides ★ y Eliminar; cada ítem hace lo mismo que en escritorio | E | `editor-compact.e2e › barra y menú` |
| F2-170 | El editor a 768 px con la slide 3 de 12 seleccionada | Se toca el chip "3 / 12" y después la miniatura 5 | Se abre el cajón superpuesto (el lienzo no se mueve) con "+ Nueva slide", las 12 miniaturas con la 3 seleccionada y la grilla al pie; el chip pasa a ×. Al tocar la 5, `?slide=` cambia, el lienzo muestra la 5, el cajón se cierra y el chip dice "5 / 12" | E | `editor-compact.e2e › cajón de slides` |
| F2-171 | El cajón de slides abierto a 820 px | Se mantiene presionada una miniatura 200 ms y se arrastra; en otra prueba, se mantiene 500 ms sin mover | El arrastre reordena con un único PUT (F2-24) y un toque corto hace scroll; mantener sin mover abre el menú contextual de P2.4a | E | `editor-compact.e2e › reordenar y menú táctil` |
| F2-172 | El editor a 820 px | Se toca el título del lienzo, se escribe y se toca una opción | La edición es la misma que en escritorio: recuadro `primary`, `FloatingToolbar`, barra de la opción y guardado automático (F2-07, R2.3) | E | `editor-compact.e2e › lienzo editable` |
| F2-173 | El editor a 1024 px con el panel Editar abierto y cambios en la cola de guardado | Se achica la ventana a 820 px | El panel queda cerrado, la slide seleccionada es la misma y la cola de guardado termina sin perder cambios; al abrir Editar, se superpone al lienzo y tiene × | E | `editor-responsive.e2e › cambio de layout` |
| F2-174 | Una presentación con 12 slides y la 4 oculta, a 430 px | Se abre el editor | La barra superior tiene el logo, el indicador de guardado, Deshacer, Rehacer, ⋯, Grilla y Presentar, todos de 44 × 44 px o más (P-176); Compartir está en el ⋯ superior; el encabezado muestra el nombre y "12 slides"; la lista vertical muestra las 12 miniaturas 16:9 a todo el ancho, con la 4 atenuada y el ojo tachado; la barra inferior flotante tiene ⋯ y +, sin botón de IA, y no tapa la última slide | E | `editor-mobile.e2e › lista` |
| F2-175 | La lista a 375 px | Se toca la slide 2 | Se abre la hoja "Slide 2 · Opción múltiple" con Editar, Nueva slide, Ocultar, Duplicar, Copiar, Pegar (deshabilitado con el portapapeles vacío), Mover arriba, Mover abajo y Eliminar, sin scroll horizontal, y la ayuda "Mantén presionada una slide para moverla". Deslizar hacia abajo, tocar fuera o Esc la cierran | E | `editor-mobile.e2e › hoja de acciones` |
| F2-176 | La lista a 375 px | Se mantiene presionada la slide 5 200 ms y se suelta en la posición 2; en otra prueba, se usa "Mover arriba" de la hoja | Las dos reordenan con un único PUT y lo anuncian en `aria-live`; un deslizamiento sin espera hace scroll y no arrastra | E | `editor-mobile.e2e › reordenar` |
| F2-177 | La hoja de acciones a 430 px, en una presentación sin resultados | Se usan Duplicar, Ocultar, Copiar y Pegar, y Eliminar | Cada acción tiene el mismo efecto que en P2.4a (F2-26, F2-30, F2-71, F2-120, F2-28); Eliminar y Ocultar muestran `UndoToast`; con una sola slide visible, Ocultar está deshabilitado con "No puedes ocultar todas las slides" | E | `editor-mobile.e2e › acciones de slide` |
| F2-178 | La lista a 375 px con la slide 2 seleccionada | Se toca + y se elige Opción múltiple; en otra prueba se toca un tipo con "Pronto" | El catálogo ocupa toda la pantalla con los grupos en 2 columnas y la descripción de cada tipo; Opción múltiple crea la slide 3, cierra el catálogo y abre su pantalla de edición en "Texto". El tipo con "Pronto" muestra el `Toast` "Llega pronto" y no crea nada | E | `editor-mobile.e2e › catálogo` |
| F2-179 | La hoja de acciones de la slide 2 a 430 px | Se toca Editar y después Atrás del navegador | La URL tiene `?slide=<id>&view=edit`; se ven "← Todas las slides", ‹ "Slide 2 de 12" ›, Deshacer y Rehacer, la vista previa (no editable) y el panel al 60 % con "Texto" seleccionado, "Ajustes" y "Diseño". Atrás vuelve a la lista con la slide 2 a la vista | E | `editor-mobile.e2e › pantalla de edición` |
| F2-180 | La pantalla de edición de una opción múltiple a 375 px | Se edita la pregunta y la opción 2 en "Texto" | La vista previa refleja cada cambio al instante; se guarda con debounce de 500 ms (R2.3) y el indicador pasa a "Guardado"; los campos no aceptan más de 250 y 150 caracteres y muestran `CharCounterRing` (R2.1) | E | `editor-mobile.e2e › editar texto` |
| F2-181 | La pantalla de edición a 375 px con "Marcar respuestas correctas" activo y 3 opciones | Se marca ✓ en la opción 2, se agrega una opción, se mueve la 4 con ↑ y se borra la 3 | Los efectos son los del lienzo de escritorio (F2-162, R2.1): "Agregar opción" se deshabilita con 10 y "Borrar opción" con 2. Con resultados, borrar está bloqueado y tocarlo muestra "Borra los resultados para hacer este cambio" (R2.4) | E | `editor-mobile.e2e › opciones` |
| F2-182 | La pantalla de edición a 430 px con el panel al 40 % | Se toca el título en la vista previa | Se abre "Texto" con el foco en la pregunta; al aparecer el teclado, el panel sube al 90 % y el campo queda visible por encima del teclado | E | `editor-mobile.e2e › foco desde la vista previa` |
| F2-183 | La pantalla de edición a 375 px | Se abren "Ajustes" y "Diseño", se elige la visualización Dona y se recorta una imagen | "Ajustes" tiene los mismos controles y en el mismo orden que el panel Editar (P2.11) y "Diseño", los del panel Diseño (P2.13 y P2.14); la vista previa pasa a dona; "Recortar" abre `ImageCropper` a pantalla completa | E | `editor-mobile.e2e › ajustes y diseño` |
| F2-184 | La pantalla de edición a 430 px | Se arrastra el asa del panel y después se toca | El panel se queda en 40 %, 60 % o 90 % del alto; tocar el asa pasa a la altura siguiente; la vista previa se reescala sin recorte; al volver a abrir el editor se usa la última altura elegida | E | `editor-mobile.e2e › asa del panel` |
| F2-185 | La lista a 375 px | Se abre ⋯ superior y se tocan Vista previa y Renombrar | El menú tiene, en orden, Vista previa, Ver resultados con su número, Compartir con participantes, Configuración, Renombrar, Mover…, Duplicar, PDF ★, Elegir slides ★, Ayuda y Eliminar. Vista previa abre la doble pantalla con las pestañas "Tu pantalla" y "Celular" (P2.16); Renombrar abre el diálogo y guarda como F2-80 y F2-81 | E | `editor-mobile.e2e › más acciones` |
| F2-186 | La lista a 430 px con la Fase 3 desplegada | Se abre el ⋯ de la barra inferior y se toca Interactividad | El menú muestra los ítems del grupo "Presentación" del riel de las fases desplegadas, en el mismo orden; Interactividad abre su panel en un `Sheet` al 90 % del alto con los mismos controles que en escritorio | E | `editor-mobile.e2e › opciones de la presentación` |
| F2-187 | La lista a 375 px | Se toca Grilla, después una miniatura y después Grilla otra vez | La grilla tiene 2 columnas, sin zoom, y la barra inferior se oculta; tocar una miniatura abre la hoja de acciones; el segundo toque vuelve a la lista | E | `editor-mobile.e2e › grilla` |
| F2-188 | La slide 3 seleccionada, a 1024, 820, 768, 430 y 375 px | Se toca Presentar y, en otra prueba, el chevron → "Vista del presentador" | En los cinco anchos se crea o retoma la sesión en `LIVE` con la slide 3 (F2-57, R2.9) y la vista de presentación muestra la slide 16:9 entera con letterbox, sin recorte ni scroll; la vista del presentador también se abre en los cinco | E | `editor-responsive.e2e › presentar en cada ancho` |
| F2-189 | Una presentación sin slides a 375 px | Se abre el editor y se toca Presentar | Se ve "¿Qué quieres crear?" con "Empezar de cero", que abre el catálogo a pantalla completa; Presentar y la Vista previa del ⋯ están deshabilitados y tocar Presentar muestra "Agrega una slide para continuar" | E | `editor-mobile.e2e › estado vacío` |
| F2-190 | La pantalla de edición de la slide 3 a 430 px, con una opción recién editada | Se agranda la ventana a 1024 px y se presiona ⌘Z | Se ve el editor completo con la slide 3 seleccionada y el panel Editar abierto; ⌘Z deshace la edición hecha en el layout móvil (el historial es el mismo, R2.14) | E | `editor-responsive.e2e › historial entre layouts` |
| F2-191 | La lista a 430 px, en una presentación sin resultados | Se elimina la slide 4 desde la hoja y se toca "Deshacer" en el `UndoToast`; en otra prueba, se usa "Deshacer" de la barra superior (P-176) | La slide vuelve en su posición con sus mismos IDs (`RestoreSlides`, R2.11) y se anuncia "Se deshizo: Eliminar slide" | E | `editor-mobile.e2e › deshacer` |
| F2-192 | Una presentación con resultados a 375 px | Se abre el editor | Arriba de la lista aparece el banner "Tienes resultados de N participantes" con "Ver resultados", "Borrar resultados" y × en una segunda línea; se comporta como F2-134 y F2-135 | E | `editor-mobile.e2e › banner de resultados` |
| F2-193 | El editor a 768 y a 375 px, en claro y oscuro | Corren axe, la prueba de tamaño de toque y la de teclado | Sin violaciones serias; con `pointer: coarse` todo control mide 44 × 44 px o más; el cajón, las hojas y los menús atrapan el foco, se cierran con Esc y devuelven el foco al control que los abrió | E | `editor-responsive.e2e › accesibilidad` |


#### F2.11 — PDF desde el editor (P-143)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-194 | Un plan con `results.export.pdf` / Free sin él | Se toca "PDF" en el menú del nombre (o en el ⋯ a 375 px) | Con el entitlement: `POST /api/presentations/:id/exports` con `format = PDF` y `sessionId = null`, el `Toast` de progreso y después "Tu archivo está listo" con "Descargar", igual que en Resultados (F7-99). Sin él: `UpgradeDialog` y ningún `POST` (F7-100) | I, E | `editor-header.e2e › pdf` |
| F2-195 | "Elegir slides" en el menú del nombre | Se eligen 3 slides y se toca "Exportar PDF" | Se abre el diálogo de la Fase 7 (P7.7) y el PDF trae exactamente esas 3 (F7-18); doble clic no genera dos pedidos | E | `editor-header.e2e › pdf elegir slides` |


#### F2 — Decisiones 27-nov (P-173 a P-178)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F2-196 | La pestaña Fotos con resultados de Unsplash | Se pasa el puntero o el foco por un resultado; en otra prueba, con `pointer: coarse` | Se ve "Foto de {autor} en Unsplash" con link al perfil y a Unsplash, ambos con `utm_source=tribu&utm_medium=referral` y `target=_blank`; con `pointer: coarse` el crédito está visible sin hover (P-173) | E | `stock-media.e2e › atribución Unsplash` |
| F2-197 | Una foto de Unsplash aplicada a una slide | Se mira el lienzo, la miniatura grande, la presentación y el celular | En los cuatro aparece "Foto: {autor} / Unsplash" en la esquina inferior de la imagen; en el editor y el celular los links abren en otra pestaña; quitar la imagen quita el crédito | E | `content-image.e2e › crédito Unsplash` |
| F2-198 | El adaptador de Unsplash con un servidor simulado | Se busca, se pasa el puntero por 5 resultados y se inserta uno; después se inserta la misma foto en otra slide | `download_location` se llama exactamente 2 veces (una por inserción), desde el backend con la clave del servidor; buscar y el hover no lo llaman; si esa llamada falla, la imagen se inserta igual y se registra un warning | I | `stock-media.int › aviso de descarga Unsplash` |
| F2-199 | La pestaña GIFs | Se abre, con y sin búsqueda | El pie muestra el logo "Powered by GIPHY" con `alt`; la pestaña Fotos no lo muestra; ningún adaptador de Tenor está registrado | E, U | `stock-media.e2e › GIPHY`, `stock-media-config.spec › sin Tenor` |
| F2-200 | La pestaña Fotos | Se escribe "bib", "bibl" y "biblioteca" en menos de 300 ms; después otro usuario busca "biblioteca" en la página 1 dentro de la hora | El navegador hace una sola llamada a `GET /api/stock-media`; la segunda búsqueda se sirve de la caché sin llamar al proveedor; pasada 1 h se vuelve a consultar | U, I | `stock-media-search.spec › debounce`, `stock-media.int › caché` |
| F2-201 | El proveedor simulado responde 403 con `X-Ratelimit-Remaining: 0` (Unsplash) o 429 (GIPHY) | Se busca un término no cacheado y después uno cacheado | El primero da 503 `STOCK_PROVIDER_RATE_LIMITED` con `Retry-After` y la grilla muestra "El banco de imágenes no responde, prueba en unos minutos"; el cacheado responde 200; Subir sigue funcionando | I, E | `stock-media.int › límite de tasa`, `content-image.e2e › límite` |
| F2-202 | `TRIBU_STOCK_MEDIA_PROVIDER` | Vale `fake`, `unsplash-giphy` o un valor desconocido | Con `fake` se usa `FakeStockMediaProvider` (resultados fijos, sin red; es el valor de tests y CI); con `unsplash-giphy` se usan los dos adaptadores; con un valor desconocido la API no arranca y lo dice en el log | U, I | `stock-media-config.spec` |
| F2-203 | El editor a 1280 y a 960 px, con el historial vacío | Se mira la barra superior, se borra una opción y se hace clic en Deshacer y después en Rehacer | Deshacer y Rehacer están siempre visibles después del indicador de guardado; vacíos, están disabled; tras borrar, el tooltip dice "Deshacer «Borrar opción» (⌘Z)" y los clics hacen lo mismo que ⌘Z y ⌘⇧Z (F2-143) (P-176) | E | `editor-history.e2e › botones en la barra` |
| F2-204 | La lista a 375 px, en una presentación sin resultados | Se elimina la slide 4 desde la hoja y se toca Deshacer en la barra superior | La barra tiene logo, indicador, Deshacer, Rehacer, ⋯, Grilla y Presentar sin scroll horizontal; la slide vuelve con sus IDs y queda a la vista; Compartir con participantes está en el ⋯ superior (P-176) | E | `editor-mobile.e2e › deshacer en la barra` |
| F2-205 | El editor a 1280, 820 y 375 px con `pointer: coarse` y sin hover; en otra prueba, solo teclado | Se busca Deshacer y Rehacer | En los tres anchos se ven sin pasar el puntero, con área de 44 × 44 y `aria-label` "Deshacer" y "Rehacer"; con Tab se alcanzan en el orden de la barra | E | `editor-history.a11y.e2e › puntero y teclado` |
| F2-206 | Una presentación con resultados de 2 sesiones y la Fase 7 desplegada | Se toca "Borrar resultados" en el banner y se confirman los dos pasos | P7.8 muestra como alcance solo la última sesión; se llama a `DELETE /api/presentations/:id/results?sessionId=<última>`; los resultados de la primera sesión quedan, el banner sigue con el N recalculado y los bloqueos de R2.4 siguen (P-175) | I, E | `results-banner.e2e › solo la última sesión` |
| F2-207 | Una slide de Texto con una columna | Se toca "Borrar columna" y después "Agregar columna" | Queda una slide solo con título; el editor muestra "Agregar columna" debajo del título y la presentación y el celular no; la API guarda `columns: []`; "Agregar columna" crea una columna en edición; ⌘Z vuelve a dejar la columna borrada (P-175) | E, I | `canvas.e2e › cero columnas` |
| F2-208 | Una opción de opción múltiple | Se toca "Imagen de la opción" y se elige una foto de la pestaña Fotos | Se abre `ImagePicker target="option"` con Subir, Fotos, Ilustraciones y GIFs, sin diseño ni recorte; la foto queda en la opción con su texto alternativo y se dispara una vez `download_location` (P-173, P-177) | E | `choices.e2e › imagen por opción del banco` |
| F2-209 | Un `catalog.json` con una pieza de licencia `CC-BY`, otra sin `tags.es`, otra cuyo archivo no existe y dos con el mismo `id` | Se corre el build | El chequeo `IllustrationCatalogCheck` falla y lista cada pieza con su motivo; con el catálogo correcto (licencia `CC0` o `public-domain` registrada también en `LICENSES.md`, etiquetas en los dos idiomas) pasa (P-178) | U | `illustration-catalog.spec › licencias y etiquetas` |
| F2-210 | El catálogo con una pieza etiquetada "árbol" / "tree" y la red externa bloqueada | Se busca "ARBOL", "Árb" y "tree" en la pestaña Ilustraciones | Las tres búsquedas devuelven la pieza en la grilla de 2 columnas igual que Fotos; no sale ninguna llamada de red fuera de Tribu (P-178) | U, I | `illustration-search.spec › tildes y mayúsculas`, `stock-media.int › ilustraciones sin red` |
| F2-211 | La pestaña Ilustraciones | Se busca "zzzz" | La grilla muestra "No encontramos ilustraciones para «zzzz». Prueba con otra palabra, por ejemplo «persona» o «idea»"; borrar la búsqueda vuelve a las piezas en el orden del catálogo (P-178) | E | `content-image.e2e › ilustraciones vacío` |
| F2-212 | Una slide de opción múltiple sin imagen | Se elige una ilustración de la pestaña Ilustraciones | La imagen se aplica con el diseño actual, sin crédito en la grilla ni en la slide; el `alt` queda con la primera etiqueta en español; la slide referencia el archivo bajo `illustrations/` sin copia nueva en `BlobStorage` (P-178) | E, I | `content-image.e2e › ilustración`, `stock-media.int › select ilustración` |
| F2-213 | `TRIBU_STOCK_MEDIA_PROVIDER` en `unsplash-giphy` y en `fake` | Se llama a `GET /api/stock-media?kind=illustration&q=idea` | Con `unsplash-giphy` responde `IllustrationCatalogStockMediaAdapter` sin pasar por `CachingStockMediaProvider` ni llamar a Unsplash o GIPHY; con `fake` responde `FakeStockMediaProvider` con resultados fijos para los tres tipos (P-178) | U, I | `stock-media-config.spec › ilustraciones`, `stock-media.int › ruteo por tipo` |

## Patrones de diseño usados

- **Strategy por tipo de pregunta**: `QuestionTypeHandler<TConfig, TValue, TAggregate>`, con `configSchema`, `responseSchema` (zod), `validateResponse`, `aggregate(prev, response, previousResponse?)` e `isCompatibleChange`. El primero es `MultipleChoiceHandler`. Las fases siguientes registran nuevos handlers en `QuestionTypeRegistry` sin tocar `SubmitResponse`.
- **Specification**: `ResultsLockPolicy.canApply(change, question, hasResults)` centraliza qué cambios se permiten cuando hay resultados.
- **Value Objects**: `ChoiceSet` (de 2 a 10 opciones, posiciones contiguas) y `StyledText` (texto + marcas permitidas).
- **Throttle en el borde de publicación**: `ResultsPublisher` agrupa `results.updated` cada 300 ms por pregunta, usando `KeyValueStore` para saber qué hay pendiente. Así funciona igual con varias instancias.
- **Command + historial** (P-115): `EditorCommand { label, execute, undo }` y `EditorHistory` (dos pilas de hasta 100). Cada mutación del editor se expresa como un comando; deshacer ejecuta la inversa por los mismos endpoints. Las ediciones de texto se agrupan por sesión de foco del campo.
- **Puertos y adaptadores nuevos** (P-117): `StockMediaProvider` (`search(kind, query, page)` → resultados con URL, miniatura, autor, atribución, texto alternativo y política de licencia; `select(item)` → copia a `BlobStorage` o referencia, y avisa la descarga si el proveedor lo pide), con `UnsplashStockMediaAdapter` (fotos; llama a `download_location` en `select`) y `GiphyStockMediaAdapter` (GIF; `rating=pg`) detrás de un `CachingStockMediaProvider` (decorador, caché de 1 h por búsqueda y página), y `FakeStockMediaProvider` para tests (P-173). Las ilustraciones son un adaptador más, `IllustrationCatalogStockMediaAdapter` (`kind=illustration`, lee `catalog.json` en memoria al arrancar, no pasa por la caché), porque así reusan sin cambios el endpoint, la grilla y el contrato `search`/`select` (P-178); un `KindRoutingStockMediaProvider` envía cada `kind` a su adaptador. Con `fake`, `FakeStockMediaProvider` sigue respondiendo los tres tipos con resultados fijos (F2-213). Se elige con `TRIBU_STOCK_MEDIA_PROVIDER` (`unsplash-giphy` por defecto, `fake` en tests y CI); un valor desconocido hace fallar el arranque (F2-202). Tenor no se usa; `ImageTranscoder` (HEIC/HEIF → WebP). Las claves de los proveedores viven solo en el backend.
- **Reutiliza** de la Fase 1 tal cual: los puertos de tiempo real y cache, el relay después del commit y los use cases como clases con `execute`.

## Contratos (`packages/contracts`)

```ts
export const ResponsesVisibility = z.enum(['LIVE', 'ON_CLICK', 'PRIVATE'])
export const MultipleChoiceConfig = z.object({ multipleSelection: z.boolean(), maxSelections: z.number().int().min(2).max(10).nullable().default(null), showPercentage: z.boolean(), visualization: z.enum(['BARS', 'DONUT', 'PIE', 'DOTS']), responsesVisibility: ResponsesVisibility.default('ON_CLICK'), hasCorrectAnswers: z.boolean().default(false) })
export const Choice = z.object({ id: z.string().uuid(), position: z.number().int(), label: z.string().max(150), color: z.string().nullable(), isCorrect: z.boolean().default(false), image: ContentImage.omit({ layout: true, crop: true }).nullable() })
export const SlideTitle = StyledText.refine(maxChars(250))
export const MultipleChoiceResponse = z.object({ choiceIds: z.array(z.string().uuid()).min(1) })
export const ImageLayout = z.enum(['DEFAULT', 'FULL', 'SIDE_BY_SIDE_LEFT', 'SIDE_BY_SIDE_RIGHT', 'LEFT', 'RIGHT', 'LEFT_LARGE', 'RIGHT_LARGE'])
export const ImageCrop = z.object({ x: z.number().min(0).max(1), y: z.number().min(0).max(1), width: z.number().gt(0).max(1), height: z.number().gt(0).max(1) })
export const ImageSource = z.discriminatedUnion('kind', [z.object({ kind: z.literal('UPLOAD'), assetId: z.string().uuid() }), z.object({ kind: z.literal('STOCK'), provider: z.string(), externalId: z.string(), assetId: z.string().uuid().nullable(), url: z.string().url(), attribution: z.object({ author: z.string(), authorUrl: z.string().url().nullable(), providerLabel: z.string() }) })])
export const ContentImage = z.object({ source: ImageSource, alt: z.string().max(250), layout: ImageLayout.default('RIGHT'), crop: ImageCrop.nullable() })
export const StockMediaKind = z.enum(['PHOTO', 'ILLUSTRATION', 'GIF'])
export const StockMediaSearchQuery = z.object({ kind: StockMediaKind, q: z.string().max(100).optional(), page: z.number().int().min(1).default(1) })
export const StockMediaItem = z.object({ provider: z.string(), externalId: z.string(), thumbUrl: z.string().url(), width: z.number().int(), height: z.number().int(), alt: z.string().max(250), attribution: ImageSource.options[1].shape.attribution })
export const TextSlideBody = z.object({ columns: z.array(StyledText.refine(maxChars(800))).min(0).max(3), animateListItems: z.boolean().default(false) })
export const ApplyToAllRequest = z.object({ sourceSlideId: z.string().uuid(), section: z.enum(['RESPONSES_VISIBILITY', 'JOIN_INSTRUCTIONS']) })
export const RestoreSlidesRequest = z.object({ slides: z.array(SlideSnapshot).min(1), afterSlideId: z.string().uuid().nullable() })
export const ResultsRevealedPayload = ResultsUpdatedPayload.extend({ correctChoiceIds: z.array(z.string().uuid()).optional() })
export const ChoiceAggregate = z.object({ counts: z.record(z.string().uuid(), z.number().int()), respondents: z.number().int() })
export const SlideOrderRequest = z.object({ slideIds: z.array(z.string().uuid()).min(1) })
export const LiveEvents = { ...LiveEventsF1, 'response.count': ResponseCountPayload, 'results.updated': ResultsUpdatedPayload, 'results.revealed': ResultsRevealedPayload }
export const ErrorCode = z.enum([...ErrorCodeF1, 'RESULTS_LOCK', 'QUESTION_NOT_ACCEPTING', 'INVALID_RESPONSE', 'RESULTS_PRIVATE', 'STOCK_PROVIDER_UNAVAILABLE', 'STOCK_PROVIDER_RATE_LIMITED'])
```

`responsesVisibility` usa el mismo nombre y los mismos valores que la Fase 3 (P-110). El esquema de la pregunta que recibe el participante omite `isCorrect` y `hasCorrectAnswers` (R2.13).

## Backend (`apps/api`)

### Schema Drizzle (migración `0002_editor_multiple_choice`)

```ts
question:        id uuid pk, slideId → slide unique (cascade), type varchar(30), config jsonb, responseMode varchar(12) default 'ACCEPTING'
choice:          id uuid pk, questionId → question (cascade), position int, label varchar(150), color varchar(9) null, isCorrect boolean default false, image jsonb null
response:        id uuid pk, sessionId → liveSession (cascade), questionId → question (cascade), participantId → participant (cascade), value jsonb, submittedAt
                 unique (sessionId, questionId, participantId)
resultAggregate: sessionId + questionId pk, data jsonb, version bigint default 0
slide +=         design jsonb default '{}' (incluye contentImage: ContentImage con source, alt ≤ 250, layout y crop), hidden boolean default false, styledTitle jsonb null (≤ 250 caracteres, con size LARGE|NORMAL|SMALL), styledBody jsonb null (slide de Texto: TextSlideBody, de 0 a 3 columnas de ≤ 800 caracteres y animateListItems)
```

La restricción `unique` de `response` se relaja en las fases que admiten varias respuestas por persona (Word Cloud), con `entryIndex`. Ver la Fase 5.

### Endpoints

| Método | Ruta | Use case |
|---|---|---|
| GET | `/api/presentations/:id/editor` | `GetEditorPresentation` |
| POST | `/api/presentations/:id/slides` | `CreateSlide { type, afterSlideId? }` |
| PATCH | `/api/slides/:id` | `UpdateSlide` (título, cuerpo, diseño, oculta, `speakerNotes`; rechaza ocultar la última visible) |
| PUT | `/api/presentations/:id/slide-order` | `ReorderSlides` (una transacción, posiciones diferidas) |
| POST / DELETE | `/api/slides/:id/duplicate` · `/api/slides/:id` | `DuplicateSlide`, `DeleteSlide` |
| PUT | `/api/questions/:id/type` | `ChangeQuestionType` (consulta `ResultsLockPolicy`) |
| PATCH | `/api/questions/:id/config` | `UpdateQuestionConfig` (valida con `handler.configSchema`) |
| PUT | `/api/questions/:id/choices` | `UpsertChoices` (set completo; consulta `ResultsLockPolicy`) |
| DELETE | `/api/presentations/:id/results` | `ClearResults` |
| POST | `/api/v/:voteKey/questions/:questionId/responses` | `SubmitResponse` (participante, con rate limit de 5 por segundo) |
| POST | `/api/live/sessions/:id/questions/:questionId/reveal` | `RevealResults` |
| POST | `/api/assets` | `UploadAsset` (puerto `BlobStorage`; R2.8; movido desde la F10) |
| POST | `/api/presentations/:id/slides/paste` | `PasteSlides` |
| DELETE | `/api/questions/:qid/results` | `ClearQuestionResults` |
| POST | `/api/presentations/:id/apply-to-all` | `ApplySettingToAllSlides` (`ApplyToAllRequest`; una transacción; R2.12) |
| POST | `/api/presentations/:id/slides/restore` | `RestoreSlides` (deshacer de un borrado: recrea slides, preguntas y opciones con sus IDs; 409 si un ID ya existe) |
| GET | `/api/stock-media` | `SearchStockMedia` (puerto `StockMediaProvider`; rate limit por usuario; timeout de 5 s → 503 `STOCK_PROVIDER_UNAVAILABLE`; límite del proveedor agotado → 503 `STOCK_PROVIDER_RATE_LIMITED` con `Retry-After`; caché de 1 h, P-173) |
| POST | `/api/assets/stock` | `SelectStockMedia` (copia o referencia según la licencia; con Unsplash llama a `download_location` una vez por inserción; devuelve `ImageSource`, P-173) |

### `SubmitResponse`, paso a paso

1. Valida que la sesión esté `LIVE`, que la pregunta sea la actual y que esté en `ACCEPTING`. Si no, devuelve `QUESTION_NOT_ACCEPTING`.
2. Busca el handler y valida la respuesta con `handler.responseSchema` y `handler.validateResponse(config, value)`.
3. En una sola transacción:
   - hace el upsert de `response` por la clave única y guarda la respuesta anterior;
   - actualiza `resultAggregate` con `handler.aggregate(prev, value, previous)`, con lock optimista sobre `version` y hasta 3 reintentos.
4. Emite `ResponseSubmitted`. Después del commit, `ResultsPublisher` publica:
   - `response.count` en el canal público;
   - `results.updated` en el canal del host;
   - `results.updated` en el canal público, solo si `responsesVisibility` es `LIVE` (con `PRIVATE` nunca, R2.12).
5. `RevealResults` rechaza `PRIVATE` con 409 `RESULTS_PRIVATE` y, si `hasCorrectAnswers`, agrega `correctChoiceIds` a `results.revealed`.

`MultipleChoiceHandler.validateResponse` además rechaza con `INVALID_RESPONSE` más opciones que `maxSelections`.

## Frontend (`apps/web`)

- **Ruta**: `(app)/app/p/[presentationKey]/edit`, client component bajo un layout que se renderiza en el servidor.
- **Componentes** (en `packages/ui` cuando se comparten con la presentación):
  - `SlideRail`: dnd-kit para reordenar y `ContextMenu` de shadcn.
  - `SlideCanvas`: **el mismo renderizador que usa la vista de presentación**, para que el editor sea WYSIWYG.
  - `FloatingToolbar`, `EditPanel`, `InlineNotice` (preset `ResultsLockNotice`).
  - `ChoiceResults` en cuatro variantes: barras con Motion según DS-07 (750 ms `ease`), y dona, torta y puntos en SVG propio o con Recharts.
- **Layouts (P-118, R2.14)**: `useEditorLayout()` con `matchMedia` en 960 y 600 px monta `EditorShellFull`, `EditorShellCompact` o `EditorShellMobile`. El estado (`useEditorPresentation`, `EditorHistory`, cola de autosave, portapapeles de slides) vive en un `EditorProvider` por encima de los shells. La pantalla de edición móvil se refleja en la URL (`?view=edit`). Componentes nuevos que se piden al DS: `ActionSheet`, `PersistentSheet`, `Sheet` `size="full"` y `side="left"`, `SlideRail` `layout="stack"` y `AutosaveIndicator` `compact`.
- **Nuevos de esta fase**: `EditorHistory` (P2.21), `PreviewSessionStore` (P2.16, solo en memoria), `StockMediaGrid`, `LayoutPicker`, `ImageCropper` (P2.14) y `HelpCenterDialog` (P2.20).
- **Participante**: `MultipleChoiceInput` (con `maxSelections` y ✓ de la correcta al revelar).
- **Datos**: `useEditorPresentation` con TanStack Query, mutaciones optimistas y una cola serial por slide para el guardado automático. Los formularios validan con los mismos esquemas zod que el backend.

## Observabilidad

- **Logs**:
  - INFO `response.submitted`: `sessionId`, `questionId` y la latencia hasta la publicación, **sin el valor de la respuesta**;
  - WARN `RESULTS_LOCK` con el tipo de cambio rechazado;
  - WARN cuando se agotan los reintentos del lock optimista.
- **Métricas**:
  - `tribu.responses.submitted` (counter por tipo);
  - `tribu.results.publish.batch_size` (histograma);
  - `tribu.results.optimistic_retries` (counter).

## Tests

- **Unitarios**:
  - `MultipleChoiceHandler`: opción simple y múltiple, opción inexistente, agregación con reemplazo de una respuesta previa.
  - `ResultsLockPolicy`: borrar una opción con resultados no se permite; renombrarla sí.
  - `ChoiceSet`: mínimo 2 y máximo 10.
- **Integración** (Testcontainers Postgres + Redis):
  - `ReorderSlides` es atómico ante un error a mitad de camino;
  - el re-voto reemplaza la respuesta anterior;
  - dos opciones con `multipleSelection=false` dan 400;
  - 50 respuestas concurrentes dan un agregado exacto;
  - con `responsesVisibility` en `ON_CLICK` o `PRIVATE` no se publican resultados en el canal público, y con `PRIVATE` tampoco al revelar;
  - `isCorrect` no aparece en ningún payload del participante antes de revelar;
  - `RestoreSlides` devuelve una slide borrada con sus mismos IDs;
  - `SearchStockMedia` con un proveedor falso que tarda 6 s responde 503;
  - `SearchStockMedia` con el proveedor falso en límite de tasa responde 503 `STOCK_PROVIDER_RATE_LIMITED` y una búsqueda cacheada responde 200 sin llamar al proveedor;
  - el throttle agrupa 100 votos en 3 s en 10 publicaciones o menos.
- **Contrato**: el renderizador `SlideCanvas` tiene snapshot visual (Playwright) de las 4 visualizaciones, con 2 y con 10 opciones.
- **E2E**: crear una opción múltiple, presentar, votar desde 2 participantes y ver las barras; después intentar borrar una opción y comprobar que está bloqueada.

## Verificación

- [ ] Carga: 300 participantes simulados (script con `socket.io-client` + `fetch`) votando en 10 s. Agregado correcto y p95 de publicación por debajo de 300 ms (CA8).
- [ ] Recargar el editor después de reordenar y de ediciones rápidas: no se pierde nada.
- [ ] Las 4 visualizaciones se ven bien con 2 y con 10 opciones, en claro y oscuro.

## Visto en la referencia, sin decidir

Lo tiene la referencia y Tribu no lo decidió. No se construye hasta que Gabriel lo resuelva.

1. **Límite de selecciones por participante**. **Decidido: P-113** (campo "Máximo de selecciones", por defecto sin límite) y **P-114** (ajuste al salir del campo con ayuda visible, R2.10).
2. **Respuesta correcta en opción múltiple fuera del quiz**. **Decidido: P-123** (sin puntaje, revelada al mostrar resultados, R2.13).
3. **Tercer modo de mostrar respuestas, "Privadas"**. **Decidido: P-110** (tres modos, por defecto "Al hacer clic", con "Aplicar a todas", R2.12).
4. **Deshacer de estructura**. **Decidido: P-115** (historial global con ⌘Z / ⌘⇧Z, R2.11, P2.21). **Decidido: P-176** (botones Deshacer y Rehacer visibles siempre en la barra superior, en los tres layouts).
5. **Imágenes**: banco de fotos, ilustraciones y GIFs; formatos; 15 MB; recorte; 8 diseños. **Decidido: P-116 y P-117** (P2.14, R2.8). **Decidido: P-173** (Unsplash para fotos y GIPHY para GIF, con atribución, aviso de descarga, caché y filtro `g`/`pg`; sin Tenor). **Decidido: P-178** (Ilustraciones: set propio curado de fuentes CC0, ~150-300 piezas servidas desde Tribu, con catálogo y `LICENSES.md` en el repo y búsqueda local por etiquetas; sin proveedor externo).
6. **Revisión de accesibilidad**. **Decidido: P-121** (avisos puntuales, sin puntaje).
7. **Vista previa de doble pantalla**. **Decidido: P-112** (con respuestas de prueba que no se guardan, P2.16).
8. **Slide de Texto: columnas y "Animar ítems de la lista"**. **Decidido: P-122** (P2.12). **Decidido: P-175** (de 0 a 3 columnas).
9. **Menú de ayuda "?" y diálogo de atajos del editor**. **Decidido: P-119** (P2.20).
10. **Editor en pantallas chicas**. **Decidido: P-118** (igual que la referencia: tres layouts con cortes en 960 y 600 px, sin bloqueo). Relevado el 27-nov (DP-17): P2.22 a P2.26, R2.14 y F2.10. Tribu suma la Vista previa en el celular, que la referencia no tiene, y deja afuera el botón de IA de la barra inferior (fuera del MVP).
11. **Banner de resultados en el editor con "Borrar resultados"**. **Decidido: P-111** (P2.19); **Decidido: P-175** ("Borrar resultados" del banner borra solo la última sesión). **Número de la pestaña Resultados**. **Decidido: P-120** (participantes, F2-83).

Visto en la referencia y **ya excluido** por el Plan ("Fuera del MVP"): generación con IA (caja del estado vacío y panel Asistente), importar presentaciones, "Comparar slides" del menú contextual, Video e Imagen como tipos de slide, Embed e Integraciones (Google Slides, PowerPoint, Miro), Quick Form, Adivina el número, 100 puntos, Grilla 2×2, Pin en imagen, modo encuesta ("Tipo de presentación" en la configuración), segmentación de respuestas, Present in Teams y control remoto desde el celular.
