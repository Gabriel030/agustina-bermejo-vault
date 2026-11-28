---
proyecto: tribu
tipo: relevamiento
estado: vigente (2026-11-27)
---

# Relevamiento detallado - Editor (Mentimeter)

## Introducción

- **Fecha:** 2026-11-27.
- **Producto relevado:** editor de presentaciones "Live" de Mentimeter (`mentimeter.com/app/presentation/<id>/edit`).
- **Viewport:** 1600 × 770 px CSS (devicePixelRatio 1.8; las capturas salen a 1568 × 755). Todas las coordenadas `x/y/w/h` de este documento están en px CSS sobre ese viewport.
- **Plan de la cuenta:** Free. Lo delatan el banner negro superior ("Unlock unlimited participants…", botón verde **Upgrade**, contador **1/50 Participants this month**) y las insignias de estrella verde (★) en funciones pagas (Basic/Pro).
- **Tipografía global:** `MentiText, Arial, sans-serif` en toda la UI del editor.
- **Presentación de prueba creada:** `[Relevamiento Editor] Principal` (id `alkyttiuva2dwhaphm7sf9hjr8mw2u6t`, 21 slides, tema Menti Dark). Queda en *My Mentis*.
- **Método:** `getBoundingClientRect` + `getComputedStyle` vía JS, `document.getAnimations()` para motion, hover real para tooltips y capturas puntuales.
- **Nota de entorno:** otro agente creó en paralelo `[Relevamiento En vivo]`. No se tocó.

Convenciones de color frecuentes (valores medidos):

| Token observado | Valor | Uso |
|---|---|---|
| Fondo de app (main) | `rgb(242,241,240)` #F2F1F0 | Lienzo gris claro detrás del canvas y botones "pill" secundarios |
| Superficie | `#FFFFFF` | Barra superior, canvas, paneles, menús, modales |
| Texto principal | `rgb(23,23,23)` #171717 | Botones e íconos |
| Texto secundario | `rgba(0,0,0,0.55)` | Encabezados de sección del menú "New slide", "Located in" |
| Primario (acción) | `rgb(87,105,231)` #5769E7 | Start presentation, "+" de agregar columna |
| Acento / seleccionado | `rgb(94,89,179)` #5E59B3 | Subrayado de tab activo |
| Switch/radio activo | `rgb(108,103,207)` #6C67CF | Track de switch encendido, radio seleccionado |
| Botón oscuro | `#0B0B0B` → hover `#171717` | "New slide" |
| Upgrade | `rgb(59,133,82)` #3B8552 | Botón Upgrade, "See plans" |
| Deshabilitado | texto `rgb(197,195,193)` sobre `#F2F1F0` | Preview/Start sin contenido |
| Error suave | fondo `rgb(255,243,242)`, texto `rgb(128,46,45)` | Aviso de validación bajo el canvas |
| Borde sutil | `rgb(222,220,217)` 0.5 px | Botones "Start from scratch/Import slides" |

Escala de radios observada: 4 px (botones de texto), 8 px (inputs, menús, rail derecho, combobox), 12 px (speaker notes), 16 px (paneles flotantes y modales), 9999 px (pills y botones circulares).

---

## 1. Creación de una presentación nueva

- **Cómo se llega:** Home → "Or start from scratch" → **Live** (`aria-label="Create a new Menti Live"`), o el menú **New Menti +** (pill negra 134×40, `#302E2C`, 14 px/600, padding 12/24) → popover con *Live – Make a presentation*, *Form (Beta)*, *Pulse (Beta)* e *Import presentation ★*.
- **Resultado:** navega directo a `/app/presentation/<id>/edit` con nombre "Untitled presentation". No hay modal intermedio ni elección de tema.
- **Sorpresa:** el click crea la presentación al instante y la guarda. No hay paso de "confirmar".

## 2. Estado vacío del editor (presentación recién creada)

**Propósito:** ofrecer 3 caminos: generar con IA, empezar de cero o importar.

**Layout:** el canvas blanco (985×554 en x=348, y=152, radio 8, padding 32) muestra:

| Control | Ubicación | Estilo | Estados | Acción | Resultado observado | Atajo |
|---|---|---|---|---|---|---|
| Título "What would you like to create?" | centrado, y≈260 | 24 px/400, `rgba(0,0,0,.75)` | — | — | — | — |
| Textarea IA (`AI prompt input`) | x=620 y=365 w=442 h=70 | sin borde, dentro de una tarjeta blanca con sombra | El placeholder se tipea solo, letra por letra, y rota de idioma (inglés, sueco "Skriv ditt meddelande här…", portugués "Digite sua mensagem aqui…") | escribir prompt | genera slides con IA (no probado) | Enter para enviar (inferido, no probado) |
| Clip "Attach file" | x=620 y=447, 32×32 | ícono | — | adjuntar archivo | abre selector (no probado) | — |
| Enviar (`Send message`) | x=1022 y=443, 40×40 circular | `#F2F1F0`, ícono gris | **deshabilitado** sin texto | enviar | — | — |
| Franja "Attach your presentation and we'll make it interactive!" ★ | bajo la tarjeta, 14 px | ícono PowerPoint + insignia ★ | — | — | función paga | — |
| **Start from scratch** | x=643 y=573, 192×56 | blanco, borde 0.5 px `#DEDCD9`, radio 16, ícono lápiz, 14 px/700 | — | click | abre el menú **New slide** (sección 4) | — |
| **Import slides** ★ | x=847 y=573, 192×56 | ídem + insignia ★ verde arriba a la derecha | — | click | función paga | — |

- Fondo animado: dos animaciones de 12 s (`gradientPulse`, `gradientFade`) en un degradé sutil detrás de la tarjeta IA.
- **Mientras el canvas está vacío:** Preview y Start presentation están **deshabilitados**, y los tabs Edit/Comments/Interactivity/Themes del rail derecho también (`disabled`). Solo AI y Templates quedan activos.
- La miniatura 1 del rail muestra una slide en blanco con el avatar "GA".

## 3. Layout general del editor

| Zona | Posición | Tamaño | Notas |
|---|---|---|---|
| Banner de plan (solo Free) | y=0 | 1600×72 | Negro, texto `#F7F6F4` 16 px/600, botón Upgrade, contador de participantes con barra de progreso |
| Barra superior | y=72 | 1600×64 | Blanca, borde inferior `#EBEAE8`, padding 0/12/0/8 |
| `main` | y=136 | 1600×634 | Fondo `#F2F1F0`, padding 16/16/0/0 |
| Rail izquierdo ("Slide overview") | x=0 y=152 | 184×618 | Botón New slide + lista de miniaturas con scroll propio |
| Canvas | x=348 y=152 (sin panel) / x≈186 (con panel) | 985×554 (16:9) | Se reacomoda cuando abres o cierras un panel derecho (transición de 400 ms) |
| Panel derecho (Edit, Interactivity, etc.) | x=1188 y=152 | 328×602 | Blanco, radio 8, scroll interno propio |
| Rail derecho ("Sidebar") | x=1528 y=152 | 56 de ancho | Íconos de 48×48 radio 8; separador entre grupos |
| Pie del canvas | y≈711 | — | Asa "Show speaker notes" centrada; botón QR (40×40, `#E8E6E3`, radio 8) a la derecha |
| Esquina inferior izquierda | x=16 y≈720 | 32×32 | Grid view |
| Esquina inferior derecha | x=1556 | 32×32 | "?" ayuda (círculo negro) |

---

## 4. Barra superior

| Control | Ubicación (x/y/w/h) | Estilo | Estados | Acción | Resultado observado | Atajo |
|---|---|---|---|---|---|---|
| ← Back to Home | 8/87/32/32 | circular, ícono `#171717` | hover | click | vuelve a Home | — |
| Nombre (`Presentation name`, input) | 42/79/≈160–209/32 | 14 px/400, transparente, radio 8; al enfocar aparece un anillo violeta de 2 px | focus | click o triple click y escribir | renombra; el `<title>` de la pestaña se actualiza en vivo | Enter confirma |
| "Located in / My Mentis" | 42/107/83/24 | 12–16 px `rgba(0,0,0,.55)`, ícono de persona | — | click | ubicación de la carpeta (Move to) | — |
| ⌄ Presentation options | 202/87/32/32 | circular | — | click | menú (sección 4.1) | — |
| ⚙ Settings | 256/87/32/32 | circular, fondo `#F2F1F0` | — | click | popover (sección 4.2) | — |
| Tab **Create** | 726/72/44/62 | 16 px `#302E2C`, subrayado `inset 0 -3px 0 #5E59B3` | activo | — | vista editor | — |
| Tab **Results 0** | 792/72/78/62 | ídem + badge de conteo gris | — | click | resultados (fuera de alcance) | — |
| Avatar "GA" + **+** Invite to collaborate | 1251/87/32/32 | círculos `#F2F1F0` | tooltip "Invite user to collaborate" | click | invitar (no probado, por seguridad) | — |
| Participant sharing options | 1291/87/32/32 | circular | tooltip igual al label | click | modal (sección 4.3) | — |
| **Preview** | 1331/87/82/32 | pill `#F2F1F0`, 14 px/600, padding 8/16 | deshabilitado sin contenido (texto `#C5C3C1`) | click | pantalla de preview (sección 11) | — |
| **Start presentation** | 1421/87/137/32 | pill partida: izquierda `#5769E7` radio 9999/0/0/9999 | deshabilitado si está vacío | click | presentar (fuera de alcance) | — |
| ⌄ Open present options | 1556/87/32/32 | mitad derecha de la pill | — | click | menú (sección 4.4) | — |

**Validación del nombre:** se puede **borrar el nombre por completo** y confirmar con Enter: queda vacío y el `<title>` pasa a "Mentimeter". No hay mensaje de error ni se repone "Untitled". `maxlength=150`. (Lo restauré a mano).

### 4.1 Menú "Presentation options" (⌄)
Popover blanco 264×315, radio 8; ítems de 36 px de alto, 14 px, con íconos:
- Rename · Move to… · Duplicate
- separador · sección **Download**: Slides (PDF) ★ · Choose individual slides… ★
- separador · **Delete** (en rojo).

No ejecuté ninguno.

### 4.2 Popover "Settings" (⚙)
~333×420, anclado bajo el engranaje.
- **Type of Menti** (radio-cards con ícono, título y descripción; seleccionada con borde violeta y fondo lila):
  - **Presentation:** "Participants follow along and interact in a live presentation" (por defecto).
  - **Survey:** "Participants go through the Menti at their own pace".
- Aviso con ícono de Form: "Menti Form is now available for all your survey needs. Try it."
- **Language preferences** → modal 500×352, radio 16:
  - *Presentation language* (selector, "English"), con tooltip (?).
  - *Profanity filter* (dropdown "No language filters are selected").
  - *Always use the selected filters* (switch).
  - Botón **Done** (pill negra) y × arriba a la derecha.
- **Accessibility** → modal "Accessibility check":
  - *Overall accessibility score* con barra verde + estrella (100 %).
  - Acordeones con estado: *Text contrast* (All set, verde), *Alt text for images* (All set), *Other accessibility concerns* (**Attention**, amarillo). Al expandir: "Some visualizations have low contrast against the background…".
  - Switch *Show language tool when editing*.
  - Botones **Read more** y **Got it**.

### 4.3 Modal "Participant sharing options"
500×642, radio 16, scroll interno.
- **Participation link:** campo de solo lectura con ícono de link y la URL `menti.com/<slug>`, botón **Copy** (pill negra) y **Customize**.
- **QR code access:** "Download".
- **Set access code expiration:** dropdown con **2 days / 7 days / 14 days**. El texto muestra el código de 8 dígitos ("3106 0839") y cuándo vence.
- **Enable participation:** switch encendido.
- **Embed slides:** "Copy code".
- **Access level:** "Public (open for participants)" (dropdown con paywall) y "Copy link".

No copié ni compartí nada.

### 4.4 Menú "Open present options"
336×230: **Start presentation** · **Present in Teams** ("Open presentation in a Microsoft Teams meeting.") · **Open Mentimote** ★ ("turns your smartphone into a presentation remote").

---

## 5. Rail izquierdo (slides)

| Control | Ubicación | Estilo | Estados | Acción | Resultado observado | Atajo |
|---|---|---|---|---|---|---|
| **+ New slide** | 16/152/152/32 | pill `#0B0B0B`, texto blanco 14 px/600, padding 8/16 | hover `#171717`; abierto: el "+" rota a "×" (250 ms, spring) | click | abre el menú de tipos (sección 6) | — |
| Ítem de slide (`li`) | alto 68, padding 6/24/6/16 | número a la izquierda (12 px); miniatura 99×56, radio 4 | seleccionada: borde violeta 2 px; avatar "GA" del editor sobre la miniatura | click | selecciona y cambia `?question=<id>` en la URL | ↑/↓ navegan entre slides cuando el foco no está en un campo |
| Miniatura saltada | — | gris con ícono de "ojo tachado" al centro | — | — | — | — |
| Drag & drop | — | hint a11y: "To pick up a draggable item, press the space bar…" | — | arrastrar | reordenar (no probado) | Espacio + flechas |
| Grid view | 16/≈720/32/32 | circular `#E8E6E3` | — | click | grilla de miniaturas grandes con número debajo; abajo aparecen *Slide list view*, *Zoom out* y *Zoom in* | — |

### 5.1 Menú contextual de slide (click derecho sobre la miniatura)
264×335, radio 8:

| Ítem | Atajo mostrado | Estado |
|---|---|---|
| Copy | ⌘C | — |
| Duplicate | ⌘D | — |
| Paste | ⌘V | deshabilitado si el portapapeles está vacío |
| Delete | Delete | con 1 sola slide pasa a "**Can't delete all slides...**" (deshabilitado) |
| — separador — | | |
| New slide | | |
| Skip slide | | con 1 sola slide: "**Can't skip all slides...**" (deshabilitado) |
| Add comment | | |
| Compare slides | | |

- Duplicate crea la copia justo debajo y la selecciona.
- Skip marca la slide en gris con el ícono de ojo tachado. En la grilla también se ve así.

---

## 6. Menú "New slide" (Choose a slide type)

- **Cómo se llega:** botón **New slide**, *Start from scratch* o "New slide" del menú contextual.
- **Layout:** panel flotante 416×614 en x=16 y=190, blanco, radio 16, con scroll interno. × de cierre en 392/190 (40×40). Grilla de **2 columnas** de botones pill de 184×48 (padding 8/20/8/8, ícono de color 32 px, 14 px/600). Hover: fondo `#F2F1F0`. Pie fijo "Import slides ★" (416×64, fondo `#F8F8FE`).
- **Motion:** entra con `slideInDown` 250 ms + `fadeIn` 150 ms + `grow` 250 ms. Sale con `slideOutUp`/`shrink` 250 ms + `fadeOut` 150 ms.
- **Hover sobre un tipo:** el canvas muestra a la derecha una **vista previa grande del tipo** y una burbuja lila arriba a la derecha con la descripción.
- **Encabezados de sección:** H2 14 px `rgba(0,0,0,.55)` con un (?) que abre un tooltip.

| Sección (tooltip del ?) | Tipo | Descripción al hacer hover | Paga |
|---|---|---|---|
| **Interactive questions** ("Get real-time input from your audience with these question formats.") | Multiple Choice | "Get answers, thoughts, or feedback with a multiple choice question" | |
| | Word Cloud | "Participants' responses appear automatically in a word cloud" | |
| | Open Ended | "Participants can write a short answer to any question" | |
| | Scales | "Create statements to be rated on a scale with custom labels" | |
| | Ranking | "Create a list of items that need to be prioritized" | |
| | Q&A | "A dedicated space for participants to submit questions directly to you" | |
| | Guess the Number | "Challenge participants to guess a correct number of your choosing" | |
| | 100 Points | "Ask participants to distribute 100 points across multiple items" | |
| | 2 × 2 Grid | "Choose one or more items to rate on a custom scale with two axes" | |
| | Quick Form | "Learn about your participants and get more from the data you collect" | ★ Pro |
| | Pin on Image | "Upload an image for your participants to interact with" | |
| **Quiz competitions** ("Let your audience compete with one another in fun quizzes") | Select Answer | "Participants compete for points in a multiple choice quiz" | |
| | Type Answer | "Challenge participants to guess the correct answer and get points" | |
| **Content slides** ("Show content that your audience can react to and follow in their devices.") | Compare slides | "Show two slides next to each other to compare their results" | |
| | Text | (sin burbuja) | |
| | Image | (sin burbuja) | |
| | Video | (sin burbuja) | |
| | Instructions | "Instructions show participants how to quickly join a live presentation" | |
| **Embed** ("Show responses from a Menti") | Form | "Show one of your Menti Forms on this slide" | |
| **Integrations** ("Embed content from other platforms and services.") | Google Slides | "Embed Google Slides and control them during your presentation" | ★ |
| | Powerpoint | "Embed an entire PowerPoint and control it during your presentation" | ★ |
| | Miro | "Embed a Miro board and interact with it during your presentation" | ★ |

- **Comportamiento:** si la presentación tiene solo la slide vacía inicial, el primer tipo elegido la **reemplaza** (no queda una slide vacía extra). Después, cada tipo nuevo se inserta **a continuación de la slide actual** y queda seleccionado.
- **Tipos pagos (Quick Form):** no crean la slide. Abren un modal de upsell (~390×350, insignia "★ Pro", título, texto y botón verde **See plans**).

---

## 7. Edición directa en el canvas (WYSIWYG)

En el editor actual, el **título y las opciones se editan sobre el canvas**, no en el panel derecho. El hint a11y dice "Press Enter to type. Press Escape when you are done."

### 7.1 Título / pregunta
- Contenteditable (`aria-label="Question"`) a **64 px** en escala de diseño (el canvas se escala). Placeholder por tipo: "Which of these…", "What word comes to mind…", "How do you feel about…", "Rate the following statements…", "Rank the following items…", "Ask me anything!", "Guess how many…", "Drop a pin where…", "Write an answer to this question…".
- **Al enfocar:** recuadro violeta de 2 px alrededor del campo y una **barra de formato flotante** debajo (≈387×48, radio 8, sombra suave):

| Control | Tamaño | Acción | Resultado |
|---|---|---|---|
| Tamaño de texto ("Default" ⌄) | 96×32 | dropdown 240×142 | **Large / Default / Small**, cada opción mostrada en su tamaño real |
| Bold / Italics / Underline / Strikethrough | 32×32 c/u | toggle | formato inline |
| Add link | 32×32 | — | input "Enter link here" |
| Text color (círculo) | 32×32 | popover 243×214 | **Theme colors:** 9 muestras de 24 px (Background, Text, Visualization 0–6) · **More colors +** → picker con área de saturación/brillo, slider de tono vertical, campo HEX, botón copiar, cuentagotas y borrar (deshabilitado) |
| Contador circular | 32×32, `role=meter` | — | "30 of 250 characters": el anillo se llena según el uso. **Límite del título: 250** |

### 7.2 Opciones (Multiple Choice / Select Answer)
- Cada opción es una columna con su barra de color y una etiqueta editable (40 px, `aria-label="Option"`). Por defecto hay 3 opciones con el placeholder "Option".
- **Al seleccionar una columna:** borde violeta redondeado alrededor de toda la columna, un **"+" circular azul** (`#5769E7`, 30×30) en el borde derecho ("Add column after column N") y una **barra flotante** debajo:

| Control | Acción | Resultado observado |
|---|---|---|
| Visualization color ★ | color de la barra | pago |
| Upload image | imagen por opción | — |
| Set correct answers | popover con switch "Set correct answers" | al activarlo: "Set as correct" (check verde) y "Set as incorrect" (× rosa); **todas las opciones muestran un badge ✓ o ×** junto al número |
| Reorder | mover la opción | — |
| Delete | borra **al instante, sin confirmación** | las columnas restantes se redistribuyen |
| Contador | "4 of 150 characters" | **Límite por opción: 150** |

- **Enter** dentro de una opción **no** crea una nueva. Para agregar se usa el "+".
- **Undo/redo:** ⌘Z / ⌘⇧Z funcionan **solo a nivel de texto** dentro del campo enfocado (deshacer tipeo). **No** recuperan una opción borrada. No hay botones de undo/redo en la UI.

### 7.3 Otros elementos editables en canvas
- **Scales:** "Statement" (32 px) ×3; al seleccionar: color ★, reordenar, borrar, contador y "+ Add statement". Etiquetas de los extremos "Strongly disagree" / "Strongly agree" (28 px).
- **Ranking / 100 Points:** "Item" (40 px) ×4.
- **2 × 2 Grid:** ejes "Impact" (Y) y "Effort" (X) a 32 px + 4 "Item".
- **Guess the Number:** eje 0–10 con marca de la respuesta correcta (chip ✓ 7) y extremos editables.
- **Text:** "Click to add text" → barra con estilo (**Title, Heading 1 `#`, Heading 2 `##`, Heading 3 `###`, Body 1–3**: acepta atajos tipo Markdown), Text color, Text styling, Align text, Lists, Quote, Add link y contador "**N of 800 characters**". Admite varias columnas (+ "Add column", Reorder, Delete column).
- **Video:** caption "Add your caption here…".

---

## 8. Panel derecho: rail y panel **Edit**

### 8.1 Rail derecho
Íconos de 48×48, radio 8; activo con fondo lila y el ícono en violeta. Tooltip con el nombre al hacer hover.

| Ícono | Tooltip | Panel |
|---|---|---|
| ✦ (degradé) | AI Assistant | Chat de IA (8.5) |
| Lápiz | Edit | Edit (8.2) |
| Burbuja | Comments | Comments (8.6) |
| — separador — | | |
| Mano | Interactivity | Interactivity (8.3) |
| Rodillo | Themes | Themes (8.4) |
| Layout | Templates | Modal de plantillas (8.7) |

- **Motion de paneles:** abrir/cerrar mueve el canvas y el panel con `transform`/`max-width` en **400 ms `cubic-bezier(0.2,0,0,1)`**.
- Al crear la primera slide el panel Edit **no se abre solo**: hay que tocar el lápiz. Una vez abierto, queda abierto al cambiar de slide.
- Botones del editor: transición de color de 150 ms `cubic-bezier(0.2,0,0,1)` y `scale` de 250 ms `cubic-bezier(0.34,1.56,0.64,1)` (rebote).

### 8.2 Panel Edit (ejemplo: Multiple Choice)
Encabezado "Edit" (16 px) + × "Close Edit" (32×32). Las secciones se separan con líneas finas. Encabezados de sección en 14 px/600.

| Sección | Control | Ubicación (x/y/w/h) | Estilo | Valores / default | Efecto observado |
|---|---|---|---|---|---|
| **Question** | Slide type (combobox) | 1212/256/263/47 | `#F2F1F0`, radio 8, ícono de color del tipo | lista con los 12 tipos interactivos/quiz | cambia el tipo de la slide |
| | Visualización (radio-group de 4) | 1212/311, 4 × 64×40 | segmentado; el seleccionado con fondo lila | **Bars** (default) / **Donut** / **Pie** / **Dots** | cambia el gráfico; en Donut/Pie/Dots el canvas muestra **datos de ejemplo** con un chip "Showing examples" |
| **Response settings** | Multiple selection | switch 36×20 en 1437/453 | track `#6C67CF` encendido, knob blanco 14 px | off | al activarlo aparece **Selections per participant** (input number 84×40, min 2, max = n.º de opciones, default = n.º de opciones). Si pones 9 con 3 opciones, **se ajusta solo a 3 sin mensaje** |
| | Show results as percentage | switch | | off | los números del canvas pasan a "0%" |
| | Segment responses (?) ★ | fila con chevron | | — | abre un **modal upsell "Basic"** de 720×432 (imagen a la izquierda, "Understand responses and audiences better", **Learn more** y **See plans**). Overlay `rgba(0,0,0,.55)` |
| **Design** | Content image (+) | 1443/659/32/32 | | — | subpanel de imagen (8.2.1) |
| | Background image ★ | | deshabilitado | — | pago |
| | Background color ★ | | deshabilitado | — | pago |
| | Visualization text color ★ | | deshabilitado | — | pago |
| | Show logo ★ | switch | encendido y deshabilitado | on | el logo "Menti" no se puede quitar en Free |
| | Reset to theme colors | link 14 px | deshabilitado si no hay cambios | — | — |
| **Joining instructions** (+ "Apply to all") | Show joining information | switch | | on | — |
| | Type (combobox) | 1255/1004/224/40 | | **QR code** (default en slides de pregunta) / **Instructions bar** (default en contenido) | QR: botón QR en el pie del canvas ("QR code will be shown when presenting"). Bar: franja "Join at menti.com **3106 0839**" abajo a la derecha del canvas |
| **Show responses** (+ "Apply to all") | radios 20 px | 1212/1140… | radio activo `#6C67CF` | **Instant responses** (default) / **Responses on click** (badge "Recommended") / **Private responses** | en Preview, "Responses on click" muestra "Responses are hidden" bajo el título |
| **More settings** (acordeones) | Label for heading | input | `#F2F1F0`, radio 8 | placeholder "Topic of slide...", **máx. 80** | el texto aparece como **etiqueta pequeña encima del título** en el canvas |
| | Information for participants | textarea | ídem | "This will be shown in participant devices." · placeholder "Add context or instructions...", **máx. 300** | se ve solo en el celular del participante |

- **"Apply to all"** propaga la configuración de la sección a todas las slides.

#### 8.2.1 Subpanel "Content image"
- Reemplaza el panel Edit con "← Content image ×".
- Tabs: **Upload / Photos / Illustrations / GIFs** (subrayado violeta).
- **Upload:** zona dashed grande, "Drag and drop or click to upload image", "Maximum file size is 15 MB", formatos `png jpg jpeg gif svg webp avif heic heif`.
- **Photos:** buscador "Search photos from Unsplash" y grilla de 2 columnas. Click → la imagen se aplica al instante.
- **Layout por defecto:** "Image right", con la imagen a sangre ocupando ~1/4 del canvas.
- **Barra flotante de la imagen (sobre el canvas):**
  - **Layout:** popover 2×4 con Default, Full image, Side by side left, Side by side right, Image left, Image right, Image left large, Image right large.
  - **Crop.**
  - **Change.**
  - **Alt text:** input inline + **Save**. Viene **prellenado desde Unsplash** ("…stocked books in library").
  - **Delete.**
- **Después:** el panel Edit muestra "Content image" con miniatura + papelera ("Remove image"), "Update image" y una fila "Layout".

### 8.3 Panel Interactivity

| Sección | Control | Default | Notas |
|---|---|---|---|
| Participant names (badge **Pro**) | Participant names are required (switch) | off, deshabilitado | pago |
| Responses | Participants can change their responses | off | — |
| Reactions (?) "Use Reactions to let your audience interact with the slide." | 5 toggles en segmentado: Cat, Heart, Question, **Thumbs Up** (on por defecto), Thumbs Down | Thumbs Up | "You can select multiple reactions" |
| Q&A (?) | Enable Q&A | off | sub-switches: *Questions are visible to everyone* (on) y *Moderation* (off, deshabilitado/pago) |
| Live chat (?) | Enable live chat | off | — |

### 8.4 Panel Themes
- **My themes:** botón "+ Create" (pill `#F2F1F0`, insignia ★): crear temas es pago.
- **Default themes:** grilla de 2 columnas, tarjetas de 128×92, radio 8, con nombre, logo y un mini gráfico de barras en los colores del tema. Son 12: **Menti Dark, Menti Light (default), Rosehip, Pistachio, Vanilla Bean, Juniper, Edamame, Huckleberry, Artichoke, Beurre, Plumcot, Smultron**.
- **Seleccionada:** `aria-pressed=true`, `box-shadow: inset 0 0 0 4px #fff` + borde violeta.
- **Click:** aplica el tema **a toda la presentación al instante**, sin confirmación ni toast.
- **Hover:** aparece un botón "⋯" sobre la tarjeta → menú con **Unshare** (tema de workspace; no se ejecutó).

### 8.5 Panel AI Assistant (Beta)
- Encabezado "New chat ⌄" + "+" (chat nuevo) + ×.
- Aviso: "AI can make mistakes – always review the output. Your data is not used to train models."
- Mensaje inicial ("Want to make this even better?…") y una **lista de acciones numeradas, navegable con teclado**:
  1. Make it more interactive.
  2. Suggest improvements to content.
  3. Check if this Menti meets my goals.
  4. Help me get ready to present.
  
  Incluye el botón "Skip" y el hint "↑ ↓ to navigate · Enter to select · Esc to skip".
- Input "Start typing…" con "+" (adjuntar), micrófono y enviar (deshabilitado si está vacío).

### 8.6 Panel Comments
- **Estado vacío:** ilustración de dos burbujas y el texto "Write a note or @mention someone on this slide".
- Input "Enter your comment here…" (pill gris abajo).

### 8.7 Templates (modal)
- 1080×642, radio 16.
- Tabs **Mentimeter templates** / **Workspace templates (Pro)**.
- Chips de categoría (pill con borde; la activa con borde violeta): Check-ins & Icebreakers, Training & Evaluation, Workshop & Brainstorming, Feedback & Reflection, Plan & Prioritize, Events & Town Halls, More categories.
- Tarjetas con preview, nombre y "N slides".
- **Click en una tarjeta:** vista de detalle con "← Back", "5 slides", título, descripción con viñetas, botón **Use template** (pill negra) y las slides de la plantilla en scroll vertical a la derecha. No se usó.

---

## 9. Panel Edit por tipo de slide

Bloques comunes. Salvo que se indique otra cosa, cada tipo de pregunta también tiene:
- **Design:** Content image, Background image ★, Background color ★, Visualization text color ★, Show logo ★, Reset.
- **Joining instructions:** Show joining information + Type QR/Instructions bar.
- **Show responses:** Instant / On click / Private.
- **More settings:** Label for heading (80) e Information for participants (300).

| Tipo | Canvas por defecto | Opciones propias del panel (default) | Notas |
|---|---|---|---|
| **Multiple Choice** | "Which of these…" + 3 columnas "Option" | Visualización Bars/Donut/Pie/Dots; Multiple selection (off) → Selections per participant; Show results as percentage (off); Segment responses ★ | Respuesta correcta desde la barra flotante de la opción |
| **Word Cloud** | "What word comes to mind…" + nube de ejemplo (fast, creative, leader, bold, focus…) | **Number of responses:** Unlimited / 1 / 2 / 3 / 4 / 5 (default Unlimited) | — |
| **Open Ended** | "How do you feel about…" + 3 tarjetas de ayuda ("Responses can be up to 200 characters…", "You can group responses if you get more than 10.", "Turn on voting so people can flag their favorite responses.") | Multiple responses per person (**on**); Auto-scroll to new responses (off); Vote on responses (off) | Respuestas de hasta 200 caracteres |
| **Scales** | "Rate the following statements…" + 3 "Statement" + extremos | Statements can be skipped (**on**); Show average across statements (off); **Set mid-value labels** (acordeón con 5 inputs de **máx. 30**: Strongly disagree / Disagree / Neutral / Agree / Strongly agree) | No vi un control de rango numérico: la escala es de 5 puntos con etiquetas |
| **Ranking** | "Rank the following items…" + 4 "Item" con barra de color a la izquierda | Ninguna opción propia (solo bloques comunes) | — |
| **Q&A** | "Ask me anything!" + vacío "No questions from the audience! Incoming questions will show up here…" | **Allow Q&A:** On all slides / On Q&A slides only (default); Participants can see and upvote questions submitted (**on**); Moderate submitted questions (off) | Sin sección Show responses |
| **Guess the Number** | "Guess how many…" + eje 0–10 + chip ✓ 7 | Accept answers within… +/– (0, rango 0–10); **Scale increment:** 1 / 2 / 5 / 10 / 100 / 1000 (texto "Possible answers: 0, 1, 2..."); Correct answer (7); Allow answers between (0 – 10) | **Validación:** si el incremento no permite mostrar la respuesta, aparece bajo el canvas el aviso rosa "The correct answer can't be shown with this scale" (fondo `#FFF3F2`, texto `#802E2D` 14 px, radio 8, padding 8/12) |
| **100 Points** | "Item" ×4 | Ninguna propia | — |
| **2 × 2 Grid** | Ejes Impact/Effort + 4 Item | Statements can be skipped (**on**); sección "Main content" | — |
| **Quick Form** ★ | — | — | Modal upsell Pro; no crea la slide |
| **Pin on Image** | "Drop a pin where…" + zona dashed "Drop an image here" | Solo Design (sin Content image), Joining y Show responses | La imagen va en el área central |
| **Select Answer** (quiz) | Como MC, con 3 opciones | **Quiz settings:** Time to respond (seconds) (30, **min 5, max 300**; si escribes 999 **se ajusta a 300 sin aviso**); Score allocation: **Fixed points / Time-based** (default Time-based); Add leaderboard (**on**); Quiz music (off → 3 temas con radio: "A one way ticket too much", "Ladies on the loose", "Jumping cricket") | Al crearla se agrega **automáticamente una slide "Quiz leaderboard"**. Sin Show responses |
| **Type Answer** (quiz) | "Write an answer to this question…" + vacío "There's no correct answer!" | **Correct answer(s):** input "Enter an answer..." (**máx. 150**) con papelera (deshabilitada si hay una sola) + "+ Add answer"; Quiz settings igual que Select Answer, pero con default **Fixed points** | También agrega un leaderboard |
| **Quiz leaderboard** (automática) | "Quiz leaderboard" + "No results yet / Top Quiz participants will be displayed here once there are results!" | Solo Design, Joining (off por defecto) y More settings | — |
| **Compare slides** | Chip "Compare slides" + dos paneles "Slide 1 / Slide 2" con botones blancos "+ Select slide N" | Solo Design y Joining | "Select slide 1" activa un **modo de selección**: "Select the first slide in the timeline" y una flecha apuntando al rail. Esc cancela |
| **Text** | "Click to add text" | Design + **Animate list items** (off) + Joining (default Instructions bar) | Barra de texto rica (§7.3), límite de 800 |
| **Image** | Imagen + título | Design + Joining (Instructions bar) + Label for heading | — |
| **Video** | Placeholder con ▶ + caption "Add your caption here…" | **URL** (input, placeholder `https://youtube.com/video_id`, **máx. 500**) + "Supported platforms:" con íconos (YouTube, Vimeo, Google Drive, Panopto, OneDrive) | **Validación inline:** "Url is invalid" bajo el input |
| **Instructions** | "Instructions / Go to www.menti.com / Enter the code 3106 0839" + QR grande "Or use QR code" | Tarjeta lila: "The code 3106 0839 is valid now and expires in 2 days." + **Extend validity**; Design (Background ★, Background color ★, **Text color** ★, Show logo ★) | — |
| **Form** (Embed) | "Choose a Form to embed" | **Main content:** combobox "Search your Forms" + botón **Create new** | — |
| **Google Slides / Powerpoint / Miro** ★ | — | — | No probados (pagos; muy probablemente upsell) |

---

## 10. Speaker notes
- **Cómo se llega:** asa "Show speaker notes" centrada bajo el canvas (barrita gris).
- **Resultado:** se abre un textarea bajo el canvas (957×64, fondo `#E8E6E3`, radio 12, padding 16, 16 px, placeholder "Write some speaker notes...") y el canvas se achica. Sin límite de caracteres (`maxlength=-1`).

## 11. Preview (`/present-preview?question=<id>`)
- Overlay gris con un marco redondeado de borde amarillo.
- **Barra amarilla superior:** switch "Show test responses" a la izquierda, texto "Test your presentation – responses will not be saved." al centro y × a la derecha.
- **Columna izquierda "Your screen (?)":** la slide como la ve el presentador, con su barra inferior de controles (← →, reacciones, timer, QR, ocultar respuestas, ⋯), "Join at menti.com <código>" y un contador de participantes "0/1".
- **Columna derecha "Participant's screen (?)":** celular simulado e interactivo. Muestra la etiqueta, el título, "You may choose multiple responses." y las opciones como tarjetas con checkbox + **Submit**.
- Con "Show test responses" encendido aparece el chip "Showing examples ×".
- **Nota:** el preview usa **otro código de participación** (2366 4851) distinto del real. Se cierra con ×.

## 12. Ayuda "?" (esquina inferior derecha)
Menú: Help center · Watch tutorials · Contact support · Changelog. **No hay** diálogo de atajos de teclado.

## 13. Autosave
- **No hay indicador visible** ("Saving…", "Saved" ni similar). Revisé el DOM entero y no aparece ninguno.
- Todo se guarda solo y sin confirmación: recargué la página y estaban las 21 slides, el tema, la imagen, la etiqueta y las opciones.
- El estado de la slide activa vive en la URL (`?question=<id>`).

## 14. Atajos de teclado observados

| Atajo | Contexto | Efecto |
|---|---|---|
| ⌘C / ⌘D / ⌘V / Delete | slide seleccionada en el rail | copiar / duplicar / pegar / borrar (mostrados en el menú contextual) |
| ↑ / ↓ | foco fuera de un campo | slide anterior / siguiente |
| Enter / Escape | elementos del canvas | entrar a editar / salir de la edición |
| ⌘Z / ⌘⇧Z | dentro de un campo de texto | deshacer/rehacer **solo el texto** |
| `#`, `##`, `###` | slide Text | estilos de encabezado (atajos Markdown) |
| Espacio + flechas | rail | reordenar con teclado (hint a11y) |
| ↑ ↓ Enter Esc | AI Assistant | navegar las sugerencias |

---

## Hallazgos para Tribu

1. **Editar en el canvas, no en formularios.** Mentimeter abandonó el panel de "Question/Options" con inputs. Título, opciones, ítems y ejes se editan directo en la slide. Cada elemento seleccionado tiene su **barra flotante contextual** (color, imagen, correcta, reordenar, borrar, contador). Nuestra spec debe definir esa barra por tipo de elemento.
2. **Contadores de caracteres circulares (`role=meter`) con límites explícitos.** Título 250, opción 150, texto de slide 800, etiqueta 80, info para participantes 300, etiquetas de escala 30, respuesta correcta 150, URL de video 500, nombre de presentación 150, respuestas Open Ended 200. Hay que definir los nuestros.
3. **Validación silenciosa por clamp.** Los valores numéricos fuera de rango se ajustan solos sin mensaje (selecciones por participante, tiempo 5–300 s). Los avisos de validación aparecen inline bajo el campo ("Url is invalid") o como pill rosa bajo el canvas ("The correct answer can't be shown with this scale"). Hay que decidir si seguimos el clamp silencioso o mostramos un error.
4. **Gap a evitar:** el nombre de la presentación **puede quedar vacío** sin validación. Tribu debería reponer "Sin título" o bloquearlo.
5. **Sin undo/redo real** de estructura (borrar una opción o una slide es inmediato y sin confirmación). Es una oportunidad para diferenciarnos: undo global (⌘Z) o un toast "Deshacer" al borrar.
6. **Sin indicador de autosave.** Conviene definir uno discreto ("Guardado") para dar confianza, sobre todo con colaboración.
7. **Estado vacío con 3 caminos** (IA / desde cero / importar). La primera slide elegida reemplaza a la vacía y los controles que dependen de contenido (Preview, Start, tabs del panel) arrancan deshabilitados.
8. **Menú de tipos en 2 columnas con preview en vivo:** al hacer hover sobre un tipo, el canvas muestra un ejemplo grande y una descripción de una línea. Las secciones (Preguntas interactivas, Competencias de quiz, Contenido, Embed, Integraciones) llevan un tooltip (?).
9. **Datos de ejemplo en el editor:** las visualizaciones y la nube muestran datos falsos ("Showing examples") para que el autor vea el resultado. Hay que definirlo por tipo.
10. **Quiz:** crear una pregunta de quiz agrega sola una slide de leaderboard. La configuración incluye tiempo (5–300 s, default 30), puntaje Fijo/Por tiempo (default distinto según el tipo), leaderboard on, música opcional con 3 temas.
11. **Configuración "Apply to all"** por sección (instrucciones de unión, mostrar respuestas). La spec debería tener la noción de default de presentación vs. override por slide.
12. **Modos de mostrar respuestas:** Instantáneo / Al hacer click (recomendado) / Privado. Las instrucciones de unión pueden ser un QR (botón en el pie) o una barra "Join at … código".
13. **Código de participación de 8 dígitos con vencimiento** (2/7/14 días) y "Extend validity". El preview usa un código separado.
14. **Imágenes:** Upload (15 MB, formatos modernos incluidos HEIC/AVIF), Unsplash, ilustraciones y GIFs. Hay 8 layouts de imagen. El alt text se prellena desde la fuente y existe un "Accessibility check" con score.
15. **Temas:** 12 predefinidos que se aplican a toda la presentación al instante. Los temas propios son pagos. La paleta del tema alimenta el selector de color (fondo, texto y 7 colores de visualización) y luego "More colors" con HEX y cuentagotas.
16. **Motion de referencia:** micro-interacciones de 150 ms `cubic-bezier(0.2,0,0,1)`; paneles laterales de 400 ms con la misma curva; menú de tipos con slide+fade de 250/150 ms; rebote `cubic-bezier(0.34,1.56,0.64,1)` de 250 ms en el "+" que rota a "×".
17. **Paywall consistente:** insignia de estrella verde en cada control pago. Al clickearlo se abre un modal con el plan requerido (Basic/Pro), una explicación y "See plans"; nunca un error.
18. **Preview de doble pantalla** (presentador + celular interactivo) con respuestas de prueba que no se guardan. Es muy útil para nuestra fase de editor.
19. **Navegación por teclado** en el rail (↑/↓, ⌘D, Delete) y atajos mostrados en el menú contextual.

## No relevado

- **Start presentation / presentar en vivo, Present in Teams, Mentimote:** fuera de alcance (lo cubre otro agente).
- **Results, Home, biblioteca, settings de cuenta/workspace:** fuera de alcance.
- **Google Slides, Powerpoint, Miro, Import slides, Quick Form, Segment responses, colores de fondo y temas propios:** pagos en el plan Free; solo se vio el upsell (Quick Form, Segment responses).
- **Upload de imagen real, Crop, Change y búsqueda en Unsplash:** no ejecutados (sin archivos locales; se eligió una foto sugerida).
- **Invite to collaborate, Copy/Customize del link, Download, Move to, Delete y Rename desde el menú:** no ejecutados por seguridad (compartir/borrar).
- **Generación con IA (enviar un prompt o una acción del AI Assistant):** no ejecutada, para no consumir créditos ni modificar contenido de forma impredecible.
- **Reordenar slides/opciones con drag & drop** y la cantidad máxima de opciones de Multiple Choice: no medidos (el "+" solo aparece con hover y no lo pude automatizar de forma fiable).
- **Estados `:focus-visible` detallados** de cada control y **dark mode del editor:** no relevados.
- **Sombras de popovers y modales:** `getComputedStyle` devolvió `box-shadow: none` en los contenedores medidos. La sombra visible probablemente está en un wrapper; no lo confirmé.

## Editor en pantallas chicas (relevado 27-nov)

**Método:** el editor de "[Relevamiento Editor] Principal" se cargó dentro de un `<iframe>` del mismo origen (mentimeter.com permite el framing en su propio dominio), en una pestaña propia de Chrome, a 1023, 820, 768, 430 y 375 px de ancho. Se midió con `getBoundingClientRect` y se buscaron los cortes con barridos de 1 a 4 px. Los anchos citados son `innerWidth` del iframe (4 px menos que el ancho del marco, por el borde). No se modificó contenido: al cierre la presentación seguía con 21 slides. Un clic mal escalado abrió **Start presentation** un instante a 820 px; se usó para relevar el modo presentar y se volvió al editor sin avanzar slides.

**Hallazgo central:** Mentimeter **nunca** muestra "usa una pantalla más grande". Tiene **tres layouts** con dos cortes, que se resuelven en JS (la única media query de ancho en el CSS es `max-width: 599px`, pero el cambio de layout es por componente):

| Ancho | Layout | Corte medido |
|---|---|---|
| ≥ 960 px | **Escritorio completo** | full en 960, compacto en 959 |
| 600 a 959 px | **Tablet compacto** | compacto en 600, móvil en 599 |
| ≤ 599 px | **Móvil**: otra app, basada en listas y bottom sheets | — |

### 1023 px (escritorio completo, apenas por encima del corte)

- Todo igual que en escritorio: barra superior con nombre editable, ubicación, Presentation options, Settings, pestañas **Create / Results**, Invite, Participant sharing, **Preview** y **Start presentation** con su menú.
- Rail izquierdo de slides fijo (botón **New slide** de 152×32 y **Grid view** abajo).
- Canvas al centro, más angosto; el panel **Edit** (263 px de ancho) **empuja** el canvas: conviven lado a lado, no se superponen.
- Rail de íconos a la derecha (AI, Edit, Comments, Interactivity, Themes, Templates, de 48×48).
- No hay scroll horizontal (`scrollWidth` = `innerWidth`).

### 820 px y 768 px (tablet compacto, 600 a 959 px)

Mismo layout en los dos anchos; solo cambia la escala del canvas (opciones de 150×226 px a 820 y de 138×209 px a 768).

- **Barra superior compacta:** desaparecen las pestañas Create/Results, Presentation options, Invite, Participant sharing y Preview. Quedan Back, nombre, Settings, un botón **More (⋯)** y **Start presentation**. El menú **More** contiene: Preview, Results, Invite to collaborate, Participant sharing y Download (Slides PDF / Choose individual slides…).
- **Rail de slides colapsado** a un chip **"1 / 21"** (`Slide overview (slide 1 of 21)`, 74×32) en la esquina superior izquierda del canvas. Al tocarlo, el rail aparece como **drawer superpuesto** al canvas (no lo empuja), con New slide, la lista de miniaturas y Grid view; el chip pasa a ser una **×** para cerrarlo.
- **Canvas a casi todo el ancho**, con la misma edición WYSIWYG que en escritorio: la pregunta y las opciones siguen siendo `contenteditable` en el canvas.
- **Rail de íconos derecho intacto** (48×48). Al abrir **Edit**, el panel de 263 px **se superpone** al canvas (las opciones no cambian de posición) y tiene su botón **Close Edit**. Comments, Themes, etc. se comportan igual.
- El panel Edit arranca **cerrado** al pasar de escritorio a tablet, aunque estuviera abierto.

### 430 px y 375 px (móvil, ≤ 599 px)

Es un **editor distinto, pensado para el tacto**, no una versión achicada. Es igual en los dos anchos; a 375 la barra de IA se angosta (267 → 212 px). No hay scroll horizontal.

- **Barra superior:** solo el logo (Back to Home), **⋯ More**, **Grid view**, **Participant sharing** y **Present** (96×40). El nombre de la presentación **no se ve**. Todos los botones miden 40×40 (más grandes que los 32×32 de escritorio).
- **⋯ superior ("More actions"):** Open Mentimote, View results, File settings, Rename, Move to…, Duplicate, Invite to collaborate, Download (All slides PDF / Choose individual slides…) y Delete file. **No hay Preview** en móvil.
- **Cuerpo:** lista **vertical** de slides a todo el ancho (miniaturas 16:9 de 339×191 a 375 px); las saltadas se ven en gris con el ícono de ojo tachado. **Grid view** cambia a una grilla de 2 columnas y esconde la barra inferior.
- **Barra inferior flotante:** **AI assistant** (píldora ancha), **⋯** ("Presentation actions": Interactivity, Themes, Templates) y **+** (Add).
- **+** abre un **bottom sheet a pantalla completa** con el selector de tipo de slide en 2 columnas: Interactive questions, Quiz competitions, Content slides, Embed.
- **Tocar una slide** abre el bottom sheet **"Slide actions"**: New slide, Edit, Skip, Duplicate, Copy, Paste, Comments y Delete, en una fila con scroll horizontal, y la ayuda "Tap & hold to reorder slides" (reordenar con long-press).
- **Edit** abre una **pantalla de edición de la slide**:
  - Arriba, "← Back to all slides" y la **vista previa de la slide, que no se edita en el canvas** (sin WYSIWYG en móvil).
  - Abajo, un **panel redimensionable** (handle "Resize panel") con 3 pestañas: **Edit text** (pregunta como campo de texto; opciones con check de correcta, color, imagen, borrar, arrastrar y "Add option"), **Slide settings** (tipo de slide, Response settings, Joining instructions, Show responses, More settings) y **Design** (imagen, layout, fondo, colores, logo y "Reset to theme colors").
  - Es decir, el contenido del panel Edit de escritorio repartido en pestañas.

### Presentar desde pantallas chicas

- **Start presentation / Present** está disponible en los tres layouts. La vista de presentación (`/present`) se adapta haciendo **letterbox** de la slide 16:9: a 375 px la slide ocupa todo el ancho y deja bandas negras arriba y abajo; los controles quedan pequeños abajo. No existe un modo de presentación especial para móvil.
- **Preview** existe en escritorio (botón) y tablet (dentro de More), pero **no en móvil**.

### Qué debería hacer Tribu (P-118)

1. **No bloquear nunca** con "usa una pantalla más grande": el editor tiene que estar disponible en cualquier ancho.
2. **Tres layouts con los mismos cortes que la referencia:** escritorio a partir de 960 px, tablet entre 600 y 959 px, y móvil hasta 599 px. Conviene resolverlos con un hook de breakpoint (por ejemplo `useMediaQuery`) que monte componentes distintos, no solo con CSS, porque el móvil cambia la estructura.
3. **Tablet:** en la barra superior deja Back, nombre, Settings, ⋯ y Presentar; mueve Preview, Results, Invitar, Compartir y Descargar al ⋯. Colapsa el rail de slides a un chip "n / total" que abra un drawer **superpuesto**. Mantén el rail de íconos derecho y haz que el panel Edit se **superponga** al canvas en lugar de empujarlo. Conserva la edición WYSIWYG en el canvas.
4. **Móvil:** la pantalla principal es una lista vertical de slides con una barra inferior flotante (IA, ⋯ de presentación, +). Tocar una slide abre un bottom sheet de acciones; reordena con long-press. **Editar** lleva a una pantalla con la vista previa arriba (sin edición en el canvas) y un panel redimensionable con las pestañas Texto / Ajustes / Diseño, que reusan los mismos controles del panel Edit. El selector de tipo de slide es un bottom sheet a pantalla completa. Usa áreas táctiles de 40 px o más.
5. **Presentar** tiene que funcionar en todos los anchos con letterbox 16:9. Puedes tomar como mejora (no como requisito de paridad) mostrar Preview también en móvil, que la referencia omite.
6. **Paridad funcional:** todas las acciones de edición de escritorio tienen que poder hacerse en tablet y móvil, como pasa en la referencia (solo cambia dónde están, no si existen).
