---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Nube de palabras y respuestas abiertas (Fase 5)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

## Depende de

[[Spec - Modo presentación]]: navegación, controles de sesión y `ResultsPublisher`. Es independiente de las Fases 4, 6 y 7.

**Introduce** el puerto `ContentModerator` y relaja la unicidad de `response` para admitir varias entradas por persona.

## Flujos de usuario

**F5.1 — Nube de palabras (editor).** Se configura con:
- "Respuestas por persona": 1, 2, 3, 5, 10 o Ilimitadas (por defecto **Ilimitadas**, P-27). En la abierta, "Varias respuestas por persona" viene activado (P-27).
- **Bajar el límite con respuestas ya enviadas** (P-134): se guarda **sin diálogo de confirmación**. Debajo del control aparece el texto de ayuda "Las respuestas ya enviadas se conservan"; el límite nuevo aplica a los envíos siguientes. Vale igual para apagar "Varias respuestas por persona" en la abierta.
- "Mostrar respuestas" con los tres modos de la Fase 2 (P-110, R2.12): "En vivo", "Al hacer clic" (por defecto) y "Privadas", guardado en `config.responsesVisibility` (`LIVE` | `ON_CLICK` | `PRIVATE`). Reemplaza al antiguo "Mostrar resultados en vivo".
- **Lienzo con datos de ejemplo** (P-132): mientras la slide no tiene resultados, el lienzo del editor dibuja una nube (o, en la abierta, un muro de tarjetas) con datos de ejemplo **atenuados** y el `Chip` "Ejemplo". Son los mismos datos que genera la tecla T en vivo (`SampleResultsDecorator` de la Fase 3, semilla = `questionId`), así el docente ve cómo va a quedar antes de presentar. Nunca se guardan (R3.4).
- El filtro de lenguaje ofensivo **no** está en este panel: es un ajuste de la presentación, en Interactividad (P-27). Esta fase suma el toggle "Filtrar lenguaje ofensivo" al panel Interactividad de la Fase 3 (F3.8), guardado en `presentation.interactivity.profanityFilter`, apagado por defecto (como la referencia, sin filtros elegidos).

**F5.2 — Nube de palabras (participante).**
1. Un campo "Escribe una palabra" con contador (máximo 25). Debajo, "Puedes enviar varias respuestas" si el límite es Ilimitadas, o "Te quedan N respuestas" si es un número mayor a 1.
2. Al enviar, el campo se limpia y aparece "¡Gracias! Recibimos tu respuesta".
3. Con el campo vacío, "Enviar" está deshabilitado (P-25); no hay modal. Al llegar al límite: "Ya enviaste todas tus respuestas".

**F5.3 — Nube de palabras (pantalla).**
- Cada palabra nueva aparece con fade y escala.
- Ante cada cambio, la nube completa se reacomoda con una animación de 600 ms.
- Las palabras más repetidas crecen siguiendo una **escala logarítmica**, y la nube entera se ajusta para llenar el área.

**F5.4 — Respuestas abiertas.**
- **Editor**: "Varias respuestas por persona", "Desplazamiento automático a las nuevas", "Votar respuestas". El filtro de lenguaje ofensivo es de la presentación, en Interactividad (P-27).
- **Participante**: textarea de 200 caracteres ("Se recomiendan respuestas cortas. Te quedan N caracteres").
- **Pantalla**: tarjetas en grilla tipo mosaico. Con votación activa, el participante ve las respuestas de los demás y marca favoritas, y el presentador puede ordenar por votos.
- **Modo foco** (P-133): un clic (o Enter) en una tarjeta la agranda al centro de la slide con "N de M" arriba; ← y → pasan a la anterior y a la siguiente en el orden actual del muro, y Esc (o "Volver al muro") regresa al mosaico. Sirve para comentar una respuesta frente a la sala. Ocultar una respuesta pasa al menú "⋯" de la tarjeta y a la barra del modo foco.

**F5.5 — Moderación en vivo.** El presentador puede ocultar una palabra o una respuesta desde la pantalla (menú contextual: "Ocultar"). Desaparece para todos y no cuenta en los resultados.

### Reglas de negocio

- **Normalización de la nube** (mejora sobre la referencia, que no unifica tildes ni guiones):
  - minúsculas y trim;
  - colapsar espacios;
  - quitar la puntuación al principio y al final;
  - **la clave de agrupación ignora tildes** (NFD sin diacríticos) **y trata guiones y espacios como iguales**;
  - se muestra la **variante más frecuente** del grupo ("pasión" si es la más enviada, aunque también lleguen "pasion").
- **Frases**: una frase de varias palabras es un solo término. Se aceptan emojis.
- **Tamaño de fuente**: `fontSize = floor(10 + 40 × ln(n) / ln(max))` px, con n = ocurrencias del grupo y max = las del más repetido. Si max = 1, todas van a 10. Después se escala la nube completa para llenar el área.
  - Medido en la referencia con dos distribuciones (máx. 8 y máx. 18).
- **Límite visible**: las 100 palabras más frecuentes. El resto cuenta en resultados pero no se dibuja.
- **Color**: rota por la paleta del tema según el orden de aparición. No depende del conteo.
- **Datos de ejemplo en el editor** (P-132): se muestran solo si la slide no tiene ninguna respuesta guardada en ninguna sesión. Apenas existe un resultado, el lienzo muestra el banner de resultados de la Fase 2 y deja de mostrar el ejemplo. Los datos se calculan en el navegador con el mismo generador determinista de la tecla T; no hay endpoint nuevo.
- **Cambiar el límite por persona con respuestas** (P-134): nunca bloquea ni pide confirmación, porque no se pierde nada. Las entradas ya guardadas (con su `entryIndex`) se conservan y siguen contando; `SubmitResponse` compara la cantidad previa del participante contra el límite vigente en el momento del envío.
- **Modo foco** (P-133): es un estado de la vista del presentador, no de la sesión. No cambia nada en los celulares ni en los resultados. Se sincroniza entre la ventana de presentación y la "Vista del presentador" (F3.9) con el evento de canal de host `openEnded.focused`.
- **Lenguaje ofensivo**: si el filtro está activo, la respuesta **se acepta y se guarda marcada** como `moderated`, pero no se muestra ni cuenta en vivo. El presentador la puede ver en los resultados.

### Pantallas en detalle (relevamiento 27-nov)

Fuente: `Relevamiento detallado - Editor.md` (§7, §9) y `Relevamiento detallado - En vivo.md` (A7, A8, B3, B4, D). Las medidas de la referencia solo dan proporciones; colores, radios, tipografía y motion salen de [[Sistema de diseño y biblioteca de componentes]]. El cascarón común (barra del presentador, panel de unión, tarjeta "N de M respondieron", `ParticipantShell`, bloques comunes del panel Editar) está en las Fases 2 y 3; aquí solo se detalla lo propio de la nube y de la abierta.

#### P5.1 — Panel "Editar" de la nube de palabras

**Mapa de zonas.** Panel derecho del editor (`SidePanel` de la Fase 2, ~300 px de ancho, con scroll interno). De arriba hacia abajo: encabezado "Editar" con ×; sección **Pregunta** (tipo de slide); sección **Respuestas** (propia de la nube); después, los bloques comunes de la Fase 2 (Diseño, Instrucciones de unión, Más ajustes). En pantallas de menos de 1024 px, el panel se superpone al lienzo en vez de empujarlo (regla de la Fase 2).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Tipo de slide | Sección Pregunta, ancho completo | `Combobox` | normal, hover, focus, disabled (con resultados y tipo incompatible, R2.4), seleccionado | Elegir otro tipo | Cambia el tipo si es compatible (R2.7); si no, tooltip "Borra los resultados para hacer este cambio" | Flechas, Enter, Esc |
| Respuestas por persona | Sección Respuestas, fila con label a la izquierda y control a la derecha | `Select` | normal, hover, focus, seleccionado | Elegir 1, 2, 3, 5, 10 o Ilimitadas | Se guarda con el debounce de 500 ms (R2.3), sin diálogo aunque haya respuestas (P-134); el texto de ayuda del celular se actualiza en la próxima apertura de la slide | Flechas, Enter, Esc |
| Ayuda del límite | Debajo de "Respuestas por persona", solo si la slide tiene resultados | Texto 12 px `fg-muted` | visible, oculta | — | "Las respuestas ya enviadas se conservan" (P-134) | — |
| Mostrar respuestas + Aplicar a todas | Sección propia "Mostrar respuestas", debajo de Respuestas | `RadioGroup` (3) + `Button` ghost sm (los de la Fase 2) | normal, hover, focus, seleccionado | Elegir | "En vivo", "Al hacer clic" (por defecto, `Badge` "Recomendado") o "Privadas", con las ayudas de la Fase 2; guarda `responsesVisibility` (P-110, R2.12, F5-16) | Flechas |
| Filtrar lenguaje ofensivo | **Panel Interactividad**, no en este panel (P-27) | `Toggle` | off (default), on, focus | Activar o desactivar | `PATCH /api/presentations/:id/interactivity` con `profanityFilter`; aplica a nube, abierta y Q&A de toda la presentación | Space |

**Estados del panel.**
- **Cargando:** `Skeleton` de 3 líneas en cada sección.
- **Error al guardar:** el `AutosaveIndicator` de la Fase 2 pasa a "Error" y el control vuelve al último valor guardado.
- **Con resultados:** "Respuestas por persona" se puede cambiar **sin diálogo**; debajo aparece "Las respuestas ya enviadas se conservan" y el límite nuevo aplica a los envíos siguientes (P-134).
- **Sin permiso** (rol de solo lectura, Fase 9): todos los controles en disabled con tooltip "No tienes permiso para editar".
- **Límite del plan:** no aplica.

#### P5.2 — Lienzo de la nube en el editor

**Mapa de zonas.** `SlideCanvas` 16:9. Arriba a la izquierda, la etiqueta de encabezado (si hay) y el título editable (barra flotante y límite de la Fase 2). Debajo del título, el área de la nube ocupa todo el ancho y el resto del alto. A la derecha o abajo, las instrucciones de unión según la configuración de la Fase 2.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Título | Arriba a la izquierda | `AutoFitText` editable + `FloatingToolbar` | normal, hover (borde punteado), focus (borde 2 px), placeholder | Clic o Enter | Edita el título; placeholder "¿Qué palabra se te viene a la mente?" | Enter entra, Esc sale |
| Área de la nube | Centro | `WordResults` (`view="cloud"`) en modo estático, opacidad 0,5 | ejemplo, con resultados | — | Sin resultados: nube de ejemplo atenuada (los datos de la tecla T, P-132); no es interactiva ni enfocable | — |
| Chip "Ejemplo" | Abajo a la derecha del área de la nube | `Chip` neutral | visible solo con datos de ejemplo | — | Tooltip "Así se verá con las respuestas de tu audiencia" | — |

**Estados.** Sin resultados: la nube de ejemplo atenuada con el `Chip` "Ejemplo" (P-132; antes era un `EmptyState`). Con resultados de una sesión: el banner de resultados de la Fase 2 y sin ejemplo. Cargando: `Skeleton` del área. Error y sin permiso: los de la Fase 2.

#### P5.3 — Celular: nube de palabras

**Mapa de zonas.** `ParticipantShell` (Fase 1): barra de progreso arriba, contenido en una columna de hasta 480 px centrada, con márgenes laterales de 24 px en el celular. Orden vertical: etiqueta de encabezado (si hay), título (24 px), información para participantes (si hay, 16 px `fg-muted`), campo de texto de ancho completo, texto de ayuda, botón "Enviar" centrado, mensaje de confirmación inline. En escritorio, la misma columna centrada.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Campo de palabra | Debajo del título, ancho completo, alto 52 px | `Input` con `CharCounterRing` a la derecha | normal, focus (borde 2 px), disabled (cerrada o pausada), readonly mientras envía, error | Escribir | Placeholder "Escribe una palabra"; no deja pasar de 25 caracteres; el anillo lee "Quedan N caracteres" | — |
| Texto de ayuda | Debajo del campo | Texto 14 px `fg-muted` | — | — | Ilimitadas: "Puedes enviar varias respuestas". Límite N > 1: "Te quedan N respuestas" (singular "Te queda 1 respuesta"). Límite 1: sin texto | — |
| Enviar | Centrado debajo de la ayuda | `Button` primary lg | normal, hover, focus, disabled (campo vacío o solo espacios, P-25), cargando | Tocar | Envía; mientras espera, spinner y campo readonly | Enter en el campo |
| Confirmación inline | Debajo de Enviar | `FadeInText` | visible, oculta | — | "¡Gracias! Recibimos tu respuesta"; se oculta al volver a escribir | — |

**Estados de la pantalla.**
- **Vacía:** el formulario.
- **Cargando** (snapshot inicial): `Skeleton` del título y del campo.
- **Límite alcanzado:** el formulario se reemplaza por `SubmitConfirmation` con "Ya enviaste todas tus respuestas" y "Esperando la próxima pregunta".
- **Límite 1, después de enviar:** `SubmitConfirmation` "¡Gracias! Recibimos tu respuesta".
- **Pregunta cerrada** (C o cuenta regresiva, Fase 3): campo y Enviar en disabled, texto "Se cerraron las respuestas" arriba del campo; lo escrito queda visible.
- **Respuestas pausadas** (`RESPONDING_OFF`): banner arriba del título "El presentador pausó las respuestas" y Enviar en disabled.
- **Error de red:** `ConnectionBanner` "Reconectando…"; lo escrito no se borra y se reintenta con la misma clave de idempotencia.
- **Demasiados envíos** (429 `TOO_MANY_ATTEMPTS`): texto inline "Espera un momento antes de volver a intentarlo".
- **Sin permiso:** no aplica (cualquiera con el código participa). **Límite del plan:** no aplica (P-4).

#### P5.4 — Pantalla del presentador: nube de palabras

**Mapa de zonas.** Cascarón de la Fase 3 (fondo, barra superior e inferior que se ocultan solas, panel de unión y tarjeta de estado a la derecha). Dentro de la slide: título arriba a la izquierda; la nube ocupa el área restante, centrada, con un margen interno de 4 % del ancho. Si el panel de unión está oculto, la nube usa todo el ancho de la slide.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Palabra | Dentro de la nube | `WordResults` (`view="cloud"`) (texto SVG enfocable) | normal, hover (cursor de mano y opacidad 0,8), focus (anillo), oculta | Clic o Enter sobre la palabra | Abre un `Menu` anclado con "Ocultar «palabra» (n)" | Tab recorre las palabras, Enter abre el menú |
| Ocultar | Menú de la palabra | `Menu` item destructivo | normal, hover, focus, cargando | Elegir | F5-28: sale de todas las pantallas en < 1 s | Enter; Esc cierra sin hacer nada |
| Ver como tabla | Tabla oculta accesible | Tabla "Palabra, Ocurrencias" | — | Lector de pantalla | Lista todos los grupos, no solo los 100 visibles (F5-12) | — |
| Tarjeta "N de M respondieron" | Columna derecha (Fase 3) | `OdometerNumber` + `ProgressBar` | — | — | N cuenta **participantes** con al menos una palabra, no envíos | — |

**Estados de la pantalla.**
- **Vacía:** título y, en el área de la nube, el texto tenue "Las palabras aparecerán aquí a medida que lleguen"; tarjeta en "0 de M respondieron".
- **Cargando** (reconexión del presentador): la última nube conocida queda visible y se actualiza con el snapshot.
- **Respuestas ocultas** (H): la nube se reemplaza por un ícono de ojo tachado y "Respuestas ocultas"; la tarjeta sigue contando.
- **Respuestas de ejemplo** (T): palabras de ejemplo con el `Chip` "Ejemplo" abajo a la derecha.
- **`responsesVisibility` = `ON_CLICK`:** la nube se dibuja solo después de "Revelar" (Fase 2). **`PRIVATE`:** la pantalla dice "Respuestas privadas" y solo cuenta (F3, P-110).
- **Error:** `ConnectionBanner` de la Fase 3.
- **Sin permiso:** quien no tiene `PRESENT` no llega a esta vista (R3.1). **Límite del plan:** no aplica.

#### P5.5 — Panel "Editar" de la respuesta abierta

**Mapa de zonas.** Igual que P5.1, con la sección **Respuestas** propia de la abierta.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Varias respuestas por persona | Sección Respuestas | `Toggle` | on (default, P-27), off, focus | Activar o desactivar | Apagado: el segundo envío da 409 (F5-18). Con resultados se apaga sin diálogo y aparece debajo "Las respuestas ya enviadas se conservan" (P-134) | Space |
| Desplazar a las respuestas nuevas | Sección Respuestas | `Toggle` | off (default), on, focus | Activar o desactivar | Con autoscroll, el muro baja hasta la tarjeta nueva (F5-19) | Space |
| Votar respuestas | Sección Respuestas | `Toggle` | off (default), on, focus | Activar o desactivar | Activa la lista pública y los corazones (F5-20) | Space |
| Mostrar respuestas + Aplicar a todas | Sección "Mostrar respuestas" | Los de P5.1 | ídem | ídem | Guarda `responsesVisibility` (P-110) | Flechas |

**Estados del panel.** Los mismos de P5.1.

**Lienzo de la abierta en el editor** (P-132). Título arriba; debajo, un muro de 4 tarjetas de ejemplo atenuadas (opacidad 0,5) con el mismo `ResponseCard` del vivo y el `Chip` "Ejemplo" abajo a la derecha. Los textos salen del generador de la tecla T (son propios de Tribu, por ejemplo "Me sirvió trabajar en grupo"). Con resultados: el banner de resultados de la Fase 2 y sin ejemplo.

#### P5.6 — Celular: respuesta abierta

**Mapa de zonas.** Como P5.3, con un `Textarea` en lugar del campo de una línea y, si la votación está activa, un enlace "Ver respuestas (N)" debajo del formulario que abre la lista de votación.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Respuesta | Debajo del título, ancho completo, alto 138 px | `Textarea` con `CharCounterRing` | normal, focus, disabled, readonly mientras envía, error | Escribir | Placeholder "Escribe tu respuesta"; no pasa de 200 caracteres; el anillo pasa a `warning` con 20 o menos | — |
| Texto de ayuda | Debajo del campo | Texto 14 px `fg-muted` | — | — | "Se recomiendan respuestas cortas" y, con varias respuestas, "Puedes enviar varias respuestas" | — |
| Enviar | Centrado | `Button` primary lg | normal, hover, focus, disabled (vacío o solo espacios), cargando | Tocar | Envía | ⌘/Ctrl + Enter; Enter solo agrega un salto de línea |
| Ver respuestas (N) | Debajo de Enviar, solo con votación | `Button` ghost | normal, hover, focus | Tocar | Abre la lista de votación como `Sheet` en el celular o `Dialog` de 480 px en escritorio | — |
| Corazón de una respuesta | A la derecha de cada tarjeta de la lista | componente nuevo `VoteButton` | normal, hover, focus, activo (`aria-pressed`), disabled sin conexión | Tocar | Suma o quita el voto (F5-21); el conteo cambia con `OdometerNumber` | Space o Enter |
| Cargar más | Al final de la lista | `Button` secondary | normal, cargando, oculto si no hay más | Tocar | Trae la página siguiente (20 por página) | — |

**Estados de la pantalla.**
- **Formulario:** como P5.3.
- **Después de enviar, una sola respuesta:** `SubmitConfirmation` "¡Gracias! Recibimos tu respuesta" y "Esperando la próxima pregunta".
- **Después de enviar, varias respuestas:** el campo se limpia y aparece la confirmación inline.
- **Lista vacía:** "Todavía no hay respuestas de otras personas".
- **Lista cargando:** 3 `Skeleton` de tarjeta.
- **Respuesta propia en la lista:** etiqueta "Tuya" y sin corazón.
- **Cerrada, pausada, error de red y 429:** como P5.3.
- **Sin permiso:** con la votación apagada no aparece "Ver respuestas" (la API da 403, F5-24). **Límite del plan:** no aplica.

#### P5.7 — Pantalla del presentador: muro de respuestas abiertas

**Mapa de zonas.** Título arriba a la izquierda. A su derecha, en la misma fila y solo con votación, el selector de orden. Debajo, el muro en mosaico ocupa el resto de la slide: columnas con ancho mínimo de 280 px en unidades de diseño de la slide (4 columnas en la slide completa, 3 con el panel de unión visible). Las tarjetas se llenan de izquierda a derecha y de arriba hacia abajo. Si el muro desborda, se desplaza verticalmente dentro de la slide.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Orden | Arriba a la derecha de la slide, solo con votación | `SegmentedTabs` "Recientes" / "Más votadas" | Recientes (default), Más votadas, hover, focus | Elegir | Reordena con `listReorder` (F5-23) | Flechas dentro del control |
| Tarjeta de respuesta | Muro | `ResponseCard` | normal, hover (elevación), focus, oculta | Clic o Enter | Abre el modo foco en esa tarjeta (P5.8, P-133) | Tab, Enter |
| Más opciones (⋯) | Arriba a la derecha de la tarjeta, visible en hover o foco | `IconButton` + `Menu` | normal, hover, focus | Clic | `Menu` con "Ocultar respuesta" (F5-67) | Tab hasta el botón, Enter |
| Votos de la tarjeta | Abajo a la derecha de la tarjeta, solo con votación | Ícono de corazón + `OdometerNumber` | — | — | Se actualiza en < 1 s después de cada voto | — |
| Muro | Centro | `ResponseWall` | con autoscroll, sin autoscroll | Rueda o trackpad | Con autoscroll, baja sola a la tarjeta nueva; sin él, la tarjeta nueva se agrega al final sin mover la vista | — |

El texto de cada tarjeta usa `AutoFitText` entre 16 y 32 px de diseño, así respuestas largas y cortas entran sin recortarse.

**Estados de la pantalla.**
- **Vacía:** título y el texto tenue "Las respuestas aparecerán aquí".
- **Ocultas (H), ejemplo (T), `ON_CLICK`, `PRIVATE`, error y sin permiso:** como P5.4.
- **Límite del plan:** no aplica.

#### P5.8 — Modo foco de la respuesta abierta (P-133)

**Mapa de zonas.** Ocupa el área del muro, dentro de la slide (el título sigue arriba). Arriba al centro, el rótulo "N de M" (posición en el orden actual del muro sobre el total visible). En el centro, la tarjeta agrandada: ancho de 70 % de la slide, texto con `AutoFitText` entre 32 y 72 px de diseño y, con votación, el corazón con su conteo abajo a la derecha. A los costados de la tarjeta, las flechas anterior y siguiente. Arriba a la derecha, "Volver al muro" (×) y el menú ⋯. El muro queda detrás atenuado (`overlay`) y no recibe foco.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Rótulo "N de M" | Arriba al centro | Texto `font-display` 20 px `fg-muted` | — | — | Se actualiza si llegan u ocultan respuestas, sin mover la tarjeta actual | — |
| Tarjeta enfocada | Centro | componente nuevo `ResponseFocusView` (envuelve `ResponseCard`) | normal, cambiando | — | Muestra el texto completo de la respuesta | — |
| Anterior | Izquierda de la tarjeta | `IconButton` lg con tooltip "Respuesta anterior" | normal, hover, focus, disabled en la primera | Clic | Pasa a la anterior | ← |
| Siguiente | Derecha de la tarjeta | `IconButton` lg con tooltip "Respuesta siguiente" | normal, hover, focus, disabled en la última | Clic | Pasa a la siguiente | → |
| Volver al muro | Arriba a la derecha | `IconButton` × con tooltip "Volver al muro" | normal, hover, focus | Clic | Cierra el modo foco; el foco vuelve a la tarjeta de origen | Esc |
| Más opciones (⋯) | Al lado de × | `IconButton` + `Menu` | normal, hover, focus | Clic | "Ocultar respuesta": aplica F5-28 y pasa a la siguiente (o a la anterior si era la última; si no queda ninguna, vuelve al muro) | — |

Mientras el modo foco está abierto, ← y → mueven entre respuestas y no entre slides; Esc cierra primero el modo foco y no sale de la presentación (mismo criterio que los paneles de la Fase 3). Cambiar de slide con la barra cierra el modo foco.

**Estados.**
- **Cambiando de respuesta:** la tarjeta sale con fade y la nueva entra con `layoutShift` (250 ms); con movimiento reducido, solo fade ≤ 150 ms.
- **Respuesta enfocada ocultada desde otra ventana:** salta a la siguiente con el mismo criterio que "Ocultar respuesta".
- **H (ocultar respuestas):** el modo foco se cierra y se ve "Respuestas ocultas".
- **Ejemplo (T):** funciona igual sobre las respuestas de ejemplo.
- **Error:** `ConnectionBanner` de la Fase 3; la tarjeta actual queda visible.
- **Sin permiso y límite del plan:** no aplican.

### Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional. La normalización, la escala, el límite visible y la moderación están en la sección "Reglas de negocio" de arriba.

#### F5.1 a F5.3 — Nube de palabras

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F5-01 | "Respuestas por persona" = 1 | El participante envía una palabra | Se acepta y el campo queda reemplazado por "¡Gracias! Recibimos tu respuesta" | E | `wordcloud.e2e › una` |
| F5-02 | Límite 3 | El cuarto envío | 409 `RESPONSE_LIMIT_REACHED` y "Ya enviaste todas tus respuestas" | I, E | `wordcloud-handler.spec › límite` |
| F5-03 | Ilimitadas | Se envían 50 | Se aceptan todas, cada una con su `entryIndex` | I | `wordcloud.int › ilimitadas` |
| F5-04 | Un envío vacío o de solo espacios | Se intenta | El botón queda deshabilitado; por API, 400 | E, I | `wordcloud.int › vacío` |
| F5-05 | 26 caracteres | Se intenta | El input no deja escribir más de 25; por API, 400 | E, I | `wordcloud.int › largo` |
| F5-06 | "Pasión", "pasion", "PASIÓN!" | Se agrupan | Un grupo "pasión" con n = 3 | U | `term-normalizer.spec › tildes` |
| F5-07 | "trabajo-en-equipo" y "trabajo en equipo" | Se agrupan | Un solo grupo | U | `term-normalizer.spec › guiones` |
| F5-08 | "pasion" ×3 y "pasión" ×2 (o ×3 y ×3) | Se muestra | "pasion", la variante más frecuente; en empate gana la primera variante recibida | U | `wordcloud-handler.spec › variante` |
| F5-09 | Emojis y frases ("🚀", "muy buena clase") | Se envían | Se aceptan como términos completos | U | `term-normalizer.spec › emoji y frases` |
| F5-10 | max = 8 y max = 18 | Se calcula `wordCloudFontSize` | Coincide con las tablas medidas (1→10, 2→23, 3→31, 4→36, 8→50; 2→19, 3→25, 4→29, 7→36, 18→50) | U | `wordcloud-font-size.spec` |
| F5-11 | max = 1 | Se calcula | Todas las palabras a 10 | U | `wordcloud-font-size.spec › uniforme` |
| F5-12 | 150 grupos | Se dibuja | 100 palabras en el SVG y 150 filas en la tabla accesible | E | `wordcloud.e2e › top 100` |
| F5-13 | La nube con muchas palabras | Se mide | El grupo `scale(k)` ajusta todo al contenedor sin recortar palabras | E | `wordcloud.e2e › ajuste` |
| F5-14 | 100 envíos en 10 s | Se mira la pantalla | 34 re-layouts o menos y ningún frame > 32 ms (el layout corre en un Web Worker) | NF | `perf › wordcloud-relayout` |
| F5-15 | `prefers-reduced-motion` (o la preferencia de la cuenta de reducir movimiento) | Llegan palabras nuevas | Se actualiza con un fade de `motion.duration.fast`, sin escala ni reacomodo animado (DS-08) | E | `wordcloud.e2e › reduced motion` |
| F5-16 | `responsesVisibility` = `ON_CLICK` (P-110; antes "Mostrar resultados en vivo" apagado) | Se envían palabras | El público no ve la nube hasta "Revelar"; con `PRIVATE` nunca la ve y la pantalla dice "Respuestas privadas"; con `LIVE` la ve a medida que llegan (corregido 27-nov, P-110) | I | `results-publisher.int › wordcloud visibilidad` |

#### F5.4 — Respuestas abiertas

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F5-17 | Una respuesta de 200 caracteres | Se envía | Se acepta. Con 201, el textarea no deja escribir y la API devuelve 400 | E, I | `open-ended.int › largo` |
| F5-18 | "Varias respuestas por persona" apagado | Se envía una segunda | 409 `RESPONSE_LIMIT_REACHED` | I | `open-ended.int › una` |
| F5-19 | Respuestas nuevas | Llegan a la pantalla | Aparecen como tarjetas con animación de entrada; con autoscroll activado, la vista baja hasta la nueva | E | `open-ended.e2e › muro` |
| F5-20 | Votación activa | El participante abre la lista | Ve las respuestas de los demás (paginadas, sin nombres si "Mostrar nombres" está apagado) y marca ❤️ | E | `open-ended-voting.e2e` |
| F5-21 | Un participante | Vota dos veces la misma respuesta | El segundo voto no suma; tocar de nuevo quita el voto | I | `response-vote.int` |
| F5-22 | Un participante | Intenta votar su propia respuesta | 409 `CANNOT_VOTE_OWN` | I | `response-vote.int › propia` |
| F5-23 | Votación activa | El presentador elige "Más votadas" en el selector de orden | El muro se reordena con `listReorder` (600 ms); "Recientes" vuelve al orden de llegada | E | `open-ended.e2e › ordenar` |
| F5-24 | Votación apagada | Se pide la lista pública por API | 403 | I | `open-ended.int › lista sin voting` |

#### F5.5 — Moderación

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F5-25 | Filtro activo y una palabra de la lista ofensiva | Se envía | Se guarda con `moderated = true`, no entra al agregado ni a la pantalla, y el participante ve el mismo "¡Gracias!" (no se le avisa) | I | `moderation.int › filtra` |
| F5-26 | Filtro activo y una variante con tildes o mayúsculas de una palabra de la lista | Se envía | También se filtra (se compara normalizado) | U | `word-list-moderator.spec` |
| F5-27 | Filtro apagado | Se envía la misma palabra | Se muestra | I | `moderation.int › sin filtro` |
| F5-28 | Una palabra o un grupo de variantes en la nube | El presentador elige "Ocultar" | `POST …/groups/:groupingKey/hide` oculta todas las respuestas de ese `groupingKey`; desaparece de todas las pantallas en < 1 s y se resta del agregado | I, E | `hide-response.int` |
| F5-29 | Una respuesta oculta o moderada | Se mira Resultados (Fase 7) | Aparece marcada como "Oculta" o "Filtrada", visible solo para el presentador | I | `results.int › moderadas` |
| F5-30 | Los adapters `WordListModerator` y `OpenAiModerator` | Corre la suite de contrato | Pasan: detectan el set de prueba, no marcan el set limpio y responden en < 500 ms | C | `content-moderator.contract` |
| F5-31 | El moderador externo caído o que tarda más de 2 s | Se envía una palabra | Se acepta y cuenta en vivo (fail-open), WARN `moderation.unavailable` y `moderationPending=true`; el host la ve con la marca "Sin moderar" | I | `moderation.int › fail-open` |


#### Motion y comportamiento visual

Valores de [[Sistema de diseño y biblioteca de componentes]]: las tolerancias son ±10 % salvo que se indique otra cosa. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F5-32 | Una palabra nueva | Llega | Entra con fade + scale 0,6→1 (`motion.duration.base`) y la nube completa se reacomoda con el preset `listReorder` (600 ms; posición, tamaño y opacidad interpolados) sin cortes | E | `wordcloud.motion.e2e › nueva` |
| F5-33 | Una palabra que sube de conteo | Llega un envío | Su font-size se interpola al nuevo valor de la fórmula en 600 ms | E | `wordcloud.motion.e2e › crece` |
| F5-34 | Una respuesta abierta nueva | Llega | La tarjeta entra con translateX −50 px→0 + fade en 500 ms `decelerate`; varias juntas se escalonan 40 ms | E | `open-ended.motion.e2e › tarjeta` |
| F5-35 | "N de M respondieron" | Cambia | Odómetro: el dígito viejo sale hacia −100 % y el nuevo entra desde +100 % en 400 ms; la barra de progreso en 400 ms | E | `open-ended.motion.e2e › contador` |
| F5-36 | Ocultar una palabra o tarjeta | Se oculta | Sale con fade + scale 0,9 en 150 ms y el resto se reacomoda con `listReorder` (600 ms) | E | `hide.motion.e2e` |


#### F5.6 — Cobertura de la revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F5-37 | Una nube nueva | Se crea | "Respuestas por persona" = Ilimitadas; una abierta nueva trae "Varias respuestas por persona" activado (P-27) | I | `wordcloud.int › defaults` |
| F5-38 | Una nube con límite finito mayor a 1 (por ejemplo, 3), y otra con Ilimitadas | El participante abre cada una y envía una palabra | Con límite 3 ve "Te quedan 3 respuestas" y, después de enviar, "Te quedan 2 respuestas"; con Ilimitadas ve "Puedes enviar varias respuestas" (corregido 27-nov: texto con tú y distingue los dos casos) | E | `wordcloud.e2e › varias` |
| F5-39 | Una abierta | El participante la abre | El campo muestra el placeholder "Escribe tu respuesta", el `CharCounterRing` "Quedan 200 caracteres" y la ayuda "Se recomiendan respuestas cortas" | E | `open-ended.e2e › placeholder` |
| F5-40 | El campo de la nube vacío o con espacios | Se mira el botón | "Enviar" está deshabilitado y no se abre ningún modal (P-25) | E | `wordcloud.e2e › enviar deshabilitado` |


#### F5.7 — Pantallas en detalle (relevamiento 27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F5-41 | El panel de una nube | Se abre "Respuestas por persona" | Ofrece 1, 2, 3, 5, 10 e Ilimitadas; elegir un valor lo guarda con debounce de 500 ms y el `AutosaveIndicator` pasa a "Guardado" | I, E | `wordcloud-panel.e2e › límite` |
| F5-42 | Una nube con límite 3 y 2 respuestas ya enviadas | El presentador baja el límite a 1 | Se guarda **sin diálogo**; debajo del control aparece "Las respuestas ya enviadas se conservan"; las 2 respuestas se conservan y el participante ve "Ya enviaste todas tus respuestas" en su próximo intento (corregido 27-nov, P-134) | I, E | `wordcloud.int › bajar límite con respuestas` |
| F5-43 | Una nube con varias respuestas | El participante envía una palabra | El campo se limpia, conserva el foco y aparece "¡Gracias! Recibimos tu respuesta" con `FadeInText`; el mensaje se oculta al volver a escribir | E | `wordcloud.e2e › confirmación inline` |
| F5-44 | El campo de la nube con texto | Se presiona Enter | Envía igual que el botón; con el campo vacío, Enter no hace nada | E | `wordcloud.e2e › enter` |
| F5-45 | Un envío en curso | El participante toca Enviar dos veces | El botón pasa a `loading` y el campo a readonly; se guarda **una** sola respuesta (misma clave de idempotencia) | I, E | `wordcloud.int › doble toque` |
| F5-46 | Un participante que envió 2 de 3 palabras | Recarga la página | Ve el formulario con "Te queda 1 respuesta"; si ya había llegado al límite, ve "Ya enviaste todas tus respuestas" (el snapshot trae la cantidad enviada) | I, E | `snapshot.int › entradas de la nube` |
| F5-47 | Un participante escribiendo en la nube o en la abierta | El presentador cierra la pregunta (C o cuenta regresiva) | En < 1 s el campo y Enviar pasan a disabled con "Se cerraron las respuestas"; lo escrito sigue visible. Al reabrir, se habilitan en < 1 s sin recargar | E | `wordcloud.e2e › cerrada` |
| F5-48 | "Desactivar respuestas" activado (R3.7) | El participante mira la nube o la abierta | Ve el banner "El presentador pausó las respuestas" arriba del título y Enviar en disabled; al reactivarlas, el banner se va en < 1 s sin recargar (la referencia tarda ≈2,5 s) | E | `wordcloud.e2e › pausadas` |
| F5-49 | Un participante que llegó al límite | El presentador borra los resultados de esta slide (Fase 3) | En < 2 s, sin recargar, vuelve el formulario con el contador completo | I, E | `wordcloud.e2e › borrar resultados` |
| F5-50 | Una palabra enviada | Se mide hasta que aparece en la pantalla del presentador | p95 < 1 s, incluido el throttle de 300 ms de `ResultsPublisher` (la referencia mide 1,26 s) | NF | `perf › wordcloud-latency` |
| F5-51 | Una nube sin respuestas en vivo | Se mira la pantalla | Título, el texto tenue "Las palabras aparecerán aquí a medida que lleguen" y "0 de M respondieron" | E | `wordcloud.e2e › vacía` |
| F5-52 | Una nube con palabras | El presentador hace clic en una palabra o la enfoca con Tab y presiona Enter | Se abre un `Menu` anclado con "Ocultar «palabra» (n)"; Esc lo cierra sin hacer nada y no sale de la presentación | E | `wordcloud.e2e › menú de palabra` |
| F5-53 | Una nube con palabras | El presentador presiona H | La nube se reemplaza por "Respuestas ocultas"; la tarjeta "N de M respondieron" sigue contando. Con H de nuevo, la nube vuelve con `listReorder` | E | `wordcloud.e2e › ocultas` |
| F5-54 | Una nube | El presentador activa respuestas de ejemplo (T) | Se dibujan palabras de ejemplo con el `Chip` "Ejemplo"; no se guarda nada y el celular no cambia | I, E | `wordcloud.e2e › ejemplo` |
| F5-55 | 3 participantes que enviaron 2, 1 y 0 palabras | Se mira la tarjeta de estado | "2 de 3 respondieron" (cuenta participantes, no envíos); la tabla accesible suma 3 ocurrencias | U, I | `wordcloud-handler.spec › respondieron` |
| F5-56 | El lienzo del editor de una nube o una abierta sin resultados | Se mira | Muestra datos de ejemplo atenuados (opacidad 0,5) con el `Chip` "Ejemplo": una nube en la nube y 4 tarjetas en la abierta, generados con la misma semilla que la tecla T (corregido 27-nov, P-132; antes era un `EmptyState`) | E | `editor.e2e › lienzo nube y abierta` |
| F5-57 | Una abierta nueva | Se abre su panel | "Varias respuestas por persona" activado, "Desplazar a las respuestas nuevas" y "Votar respuestas" apagados; cada cambio se guarda con debounce de 500 ms | I | `open-ended.int › defaults del panel` |
| F5-58 | La abierta con el campo vacío o con solo espacios | Se mira el botón | "Enviar" está deshabilitado y no se abre ningún modal (mismo criterio que P-25) | E | `open-ended.e2e › enviar deshabilitado` |
| F5-59 | La abierta en escritorio | Se presiona Enter y después ⌘/Ctrl + Enter | Enter agrega un salto de línea; ⌘/Ctrl + Enter envía | E | `open-ended.e2e › teclado` |
| F5-60 | La abierta con 180 caracteres | Se mira el anillo | El `CharCounterRing` pasa a `warning` (quedan 20, ≤ 10 %) y lee "Quedan 20 caracteres"; en 0 pulsa una vez | E | `open-ended.e2e › contador` |
| F5-61 | "Varias respuestas por persona" apagado | El participante envía | Ve `SubmitConfirmation` "¡Gracias! Recibimos tu respuesta" y "Esperando la próxima pregunta" | E | `open-ended.e2e › una respuesta` |
| F5-62 | Votación activa y 45 respuestas de otras personas | El participante toca "Ver respuestas (45)" | Se abre un `Sheet` en el celular (o un `Dialog` de 480 px en escritorio) con 20 respuestas y "Cargar más"; sus propias respuestas llevan la etiqueta "Tuya" y no tienen corazón | E | `open-ended-voting.e2e › lista` |
| F5-63 | La lista de votación | El participante toca un corazón | El `VoteButton` pasa a activo (`aria-pressed=true`, color `primary` en `fast`, pop del ícono) y el conteo sube con `OdometerNumber`; en la pantalla, el voto se ve en < 1 s | E | `open-ended-voting.e2e › votar` |
| F5-64 | El muro en la slide completa y con el panel de unión visible | Se mira | 4 columnas en la slide completa y 3 con el panel; el texto de cada tarjeta entra con `AutoFitText` entre 16 y 32 px de diseño, sin recortarse | E | `open-ended.e2e › mosaico` |
| F5-65 | El muro sin autoscroll y desbordado | Llega una respuesta | La tarjeta se agrega al final sin mover la vista; con autoscroll, la vista baja hasta ella con un desplazamiento suave | E | `open-ended.e2e › autoscroll` |
| F5-66 | Una respuesta abierta enviada | Se mide hasta que aparece en el muro | p95 < 1 s | NF | `perf › open-ended-latency` |
| F5-67 | El muro con respuestas | El presentador abre el menú ⋯ de una tarjeta | Se abre un `Menu` con "Ocultar respuesta"; elegirlo aplica F5-28 sobre esa respuesta. El clic en el cuerpo de la tarjeta abre el modo foco (F5-73) (corregido 27-nov, P-133) | E | `open-ended.e2e › menú de tarjeta` |
| F5-68 | Una abierta sin respuestas en vivo | Se mira la pantalla | Título y el texto tenue "Las respuestas aparecerán aquí" | E | `open-ended.e2e › vacía` |


#### F5.8 — Decisiones P-132 a P-134 y modo de respuestas (27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F5-69 | Una nube sin resultados en el editor | Se mira el lienzo y se recarga la página | La misma nube de ejemplo atenuada (determinista con semilla `questionId`), con el `Chip` "Ejemplo" y su tooltip "Así se verá con las respuestas de tu audiencia"; las palabras no son enfocables ni abren menú (P-132) | U, E | `editor-sample.spec › determinista` |
| F5-70 | Una nube o una abierta con datos de ejemplo en el lienzo | Se presenta, llega una respuesta real y se vuelve al editor | El lienzo deja de mostrar el ejemplo y muestra el banner de resultados de la Fase 2; ningún dato de ejemplo se guardó (R3.4) | I, E | `editor-sample.int › desaparece con resultados` |
| F5-71 | Una abierta con "Varias respuestas por persona" y un participante con 2 respuestas | El presentador apaga el toggle | Se guarda sin diálogo, aparece "Las respuestas ya enviadas se conservan" debajo y las 2 respuestas siguen en el muro; el próximo envío de ese participante da 409 `RESPONSE_LIMIT_REACHED` (P-134) | I, E | `open-ended.int › apagar varias con respuestas` |
| F5-72 | Una nube sin resultados | Se mira el panel | No aparece el texto "Las respuestas ya enviadas se conservan"; aparece recién cuando la slide tiene resultados (P-134) | E | `wordcloud-panel.e2e › ayuda del límite` |
| F5-73 | El muro con 5 respuestas en "Recientes" | El presentador hace clic en la tercera tarjeta (o la enfoca y presiona Enter) | Se abre el modo foco con "3 de 5" y la tarjeta agrandada al 70 % del ancho; el muro queda atenuado detrás y los celulares no cambian (P-133) | E | `open-ended-focus.e2e › abrir` |
| F5-74 | El modo foco en "3 de 5" | Se presiona → dos veces y después ← | Pasa a "4 de 5", "5 de 5" (Siguiente en disabled) y vuelve a "4 de 5"; las flechas no cambian de slide. En "1 de 5", Anterior está en disabled | E | `open-ended-focus.e2e › navegar` |
| F5-75 | El modo foco abierto | Se presiona Esc o se hace clic en "Volver al muro" | Vuelve el muro y el foco del teclado queda en la tarjeta de origen; un segundo Esc sigue la regla de la Fase 3 y no sale de la presentación sin pasar por ella | E | `open-ended-focus.e2e › volver` |
| F5-76 | El modo foco en "2 de 5" con el orden "Más votadas" | Llegan 2 respuestas y cambian los votos | El rótulo pasa a "N de 7" según el orden actual sin cambiar la tarjeta enfocada; ← y → siguen el orden actual del muro | E | `open-ended-focus.e2e › llegan respuestas` |
| F5-77 | El modo foco en la última respuesta | El presentador elige ⋯ → "Ocultar respuesta" | Se oculta (F5-28) y se enfoca la anterior; si era la única, vuelve al muro vacío | E | `open-ended-focus.e2e › ocultar` |
| F5-78 | El modo foco abierto en la ventana de presentación y la "Vista del presentador" abierta | Se navega a otra respuesta en cualquiera de las dos | La otra ventana muestra la misma respuesta en < 1 s (evento de host `openEnded.focused`); los participantes no reciben el evento | I, E | `open-ended-focus.int › sincroniza ventanas` |
| F5-79 | El modo foco abierto | El presentador presiona H o cambia de slide | Con H se cierra y se ve "Respuestas ocultas"; al cambiar de slide se cierra y, al volver, se ve el muro | E | `open-ended-focus.e2e › cierre` |
| F5-80 | `prefers-reduced-motion` | Se pasa de una respuesta a otra en el modo foco | Cambia con fade ≤ 150 ms, sin `layoutShift` (DS-08) | E | `open-ended-focus.e2e › reduced motion` |
| F5-81 | Una nube o una abierta nueva | Se crea | `config.responsesVisibility` = `ON_CLICK` y el panel muestra "Mostrar respuestas" con "Al hacer clic" seleccionado; "Aplicar a todas" la copia a las demás slides de pregunta que no son de quiz (P-110, R2.12) | I, E | `wordcloud.int › modo de respuestas` |

## Patrones de diseño usados

- **Strategy (reutiliza la Fase 2)**: `WordCloudHandler` y `OpenEndedHandler` en `QuestionTypeRegistry`.
- **Pipeline / Chain of Responsibility**: `TermNormalizer` como cadena de pasos puros (`lowercase → trim → collapseSpaces → stripEdgePunctuation`) más `groupingKey` (sin diacríticos, guion = espacio). Cada paso se testea por separado.
- **Ports & Adapters, puerto nuevo**: `ContentModerator`, con `check(text, locale): Promise<{ flagged: boolean; reason?: string }>`. El default es `WordListModerator` (listas por idioma versionadas en el repo; usa la del `participantLocale` de la presentación o, si es `auto`, las de todos los idiomas activos, I18N-35) y está previsto `OpenAiModerator`. Tiene suite de contrato.
- **Pure function para la escala**: `wordCloudFontSize(n, max)` vive en `packages/contracts`, así el servidor (exportaciones, Fase 7) y el navegador usan exactamente la misma fórmula.

## Contratos

```ts
export const WordCloudConfig = z.object({ maxEntriesPerParticipant: z.union([z.literal(1), z.literal(2), z.literal(3), z.literal(5), z.literal(10), z.null()]), responsesVisibility: ResponsesVisibility.default('ON_CLICK') })
export const WordCloudResponse = z.object({ text: z.string().trim().min(1).max(25) })
export const WordCloudAggregate = z.object({ groups: z.array(z.object({ key: z.string(), display: z.string(), count: z.number().int() })), total: z.number().int() })
export const OpenEndedConfig = z.object({ multipleResponses: z.boolean(), autoScroll: z.boolean(), voting: z.boolean(), responsesVisibility: ResponsesVisibility.default('ON_CLICK') })
export const OpenEndedResponse = z.object({ text: z.string().trim().min(1).max(200) })
export const LiveHostEventsF5 = { 'openEnded.focused': z.object({ questionId: z.string().uuid(), responseId: z.string().uuid().nullable() }) }
export const wordCloudFontSize = (n: number, max: number) => max <= 1 ? 10 : Math.floor(10 + 40 * Math.log(n) / Math.log(max))
```

`ResponsesVisibility` es el enum de la Fase 2 (P-110); reemplaza al antiguo `showResultsLive`. `openEnded.focused` viaja solo por el canal del host (`responseId` null = modo foco cerrado).

El filtro de lenguaje no está en `WordCloudConfig` ni en `OpenEndedConfig`: es de la presentación (P-27) y vive en `presentation.interactivity` de la Fase 3, que esta fase extiende con `profanityFilter: boolean` (lo acepta `PATCH /api/presentations/:id/interactivity`).

## Backend

### Schema (migración `0005_wordcloud_open_ended`)

```ts
presentation.interactivity += profanityFilter boolean (default false; la migración lo agrega al jsonb existente)
response +=  entryIndex int default 0, moderated boolean default false, hidden boolean default false
             drop unique (sessionId, questionId, participantId); unique (sessionId, questionId, participantId, entryIndex)
responseVote: responseId → response (cascade), participantId → participant (cascade); pk (responseId, participantId)
```

`resultAggregate.data` de la nube guarda los grupos (`key → { variants: { display: count }, count }`). Así se recalcula la "variante más frecuente" sin releer todas las respuestas.

### Endpoints

| Método | Ruta | Use case |
|---|---|---|
| POST | `/api/v/:voteKey/questions/:questionId/responses` | `SubmitResponse` (la nube asigna `entryIndex` = cantidad previa y valida el límite) |
| POST / DELETE | `/api/v/:voteKey/responses/:responseId/vote` | `VoteResponse`, `UnvoteResponse` |
| GET | `/api/v/:voteKey/questions/:questionId/responses` | `ListPublicResponses` (paginado, solo si `voting`) |
| POST | `/api/live/sessions/:id/responses/:responseId/hide` | `HideResponse` (recalcula el agregado) |

### Lógica

- `SubmitResponse` para la nube:
  1. normaliza el texto;
  2. si `presentation.interactivity.profanityFilter` está activo, llama a `contentModerator.check`;
  3. guarda la respuesta;
  4. si no está moderada, actualiza el grupo en el agregado.
- `ResultsPublisher` publica la lista `top 100` ya ordenada. El front no recalcula los grupos.

## Frontend

- **`WordResults`** (`view="cloud"`, P-177):
  - layout con `d3-cloud` (espiral arquimediana, rotación 0, padding 2), calculado en un **Web Worker** para no trabar la animación;
  - render en SVG con Motion (posición, `font-size` y opacidad interpoladas en 600 ms);
  - un `<g>` con `transform scale(k)` ajusta la nube al contenedor;
  - tabla oculta y accesible "Palabra | Ocurrencias".
- **`OpenEndedWall`**: grilla tipo mosaico, entrada animada de las tarjetas nuevas, autoscroll opcional, orden por votos y modo foco (`ResponseFocusView`, P-133).
- **Lienzo del editor** (P-132): `WordResults` (`view="cloud"`) y `OpenEndedWall` en modo estático con los datos de `SampleResultsDecorator` y opacidad 0,5.
- **Participante**: `WordInput` (contador, se limpia al enviar, mensaje inline) y `OpenEndedInput`; `OpenEndedVoting` con lista y corazón para votar.

## Observabilidad

- **Logs INFO**: `response.moderated` (`sessionId`, `questionId`, adapter usado, **sin el texto**).
- **Métricas**:
  - `tribu.moderation.latency` y `tribu.moderation.flagged` (counters por adapter);
  - `tribu.wordcloud.groups` (gauge por pregunta activa).

## Tests

- **Unitarios**:
  - `TermNormalizer` y `groupingKey` (CA1 y CA2, emoji, frases, puntuación);
  - `wordCloudFontSize` con las dos tablas medidas (CA3) y max = 1;
  - `WordCloudHandler`: límite por persona y variante más frecuente.
- **Contrato**: `contentModeratorContract` contra `WordListModerator` (y contra `OpenAiModerator` en el job nocturno).
- **Integración**:
  - cuarto envío con límite 3 da 409;
  - una respuesta moderada no entra al agregado;
  - `HideResponse` recalcula el agregado;
  - votar dos veces la misma respuesta no duplica.
- **E2E**: 30 palabras desde 3 participantes. La nube muestra las variantes correctas y la tabla accesible coincide con los conteos.

## Verificación

- [ ] Script de 300 envíos con distribución Zipf: la nube queda fluida y los tamaños medidos en el DOM cumplen la fórmula.
- [ ] Probar con una palabra larga (25 caracteres), emojis y frases de 4 palabras.
- [ ] Ocultar una palabra en vivo y confirmar que desaparece en todas las pantallas.

## Visto en la referencia, sin decidir

Lo que la referencia tiene y Tribu todavía no decidió incluir. No se implementa hasta que Gabriel lo apruebe.

- **Datos de ejemplo en el editor.** Decidido: P-132 (datos de ejemplo atenuados con "Ejemplo", reusando los de la tecla T; F5-56, F5-69, F5-70).
- **Modo foco de la abierta.** Decidido: P-133 (P5.8, F5-73 a F5-80).
- **Diálogo al bajar "Respuestas por persona".** Decidido: P-134 (sin diálogo, con texto de ayuda; F5-42, F5-71).
- **Agrupar respuestas abiertas.** La referencia sugiere agruparlas cuando hay más de 10. El Plan deja "agrupar respuestas con IA" fuera del MVP.
- **Deshacer al ocultar.** Un `Toast` "Palabra oculta · Deshacer" durante 5 s. La referencia no lo tiene (el hallazgo 5 del editor lo propone en general).
- **Valores de "Respuestas por persona".** La referencia ofrece Ilimitadas y de 1 a 5; Tribu ofrece 1, 2, 3, 5 y 10. Se mantiene lo de Tribu salvo que se decida otra cosa.
