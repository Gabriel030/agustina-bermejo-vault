---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Escalas, ranking y preguntas de la audiencia (Fase 6)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

## Depende de

[[Spec - Modo presentación]]: navegación, controles y el botón "Activar preguntas de la audiencia" que la Fase 3 dejó deshabilitado. Para filtrar preguntas ofensivas reutiliza `ContentModerator`, **si** la [[Spec - Nube de palabras y respuestas abiertas]] ya está mergeada. Si no lo está, se usa el `NoopModerator` y el filtro queda deshabilitado en la UI.

## Flujos de usuario

**F6.1 — Escalas.**
- **Editor**: lista de afirmaciones (de 1 a 10), rango (de 1 a 5 por defecto, configurable entre 1 y 10), etiquetas de mínimo, máximo e intermedias, "Se pueden saltar afirmaciones" y "Mostrar promedio general".
- **Participante**: un slider por afirmación, con "Saltar" si está permitido.
- **Pantalla** (P-139, como la referencia): una fila por afirmación con una línea gris de eje; con respuestas, la línea se **pinta con el color de la afirmación desde el mínimo hasta el promedio**, termina en un **badge circular con el promedio** ("4,0") y sobre ella se dibuja una **curva de distribución translúcida** del mismo color. A la derecha de cada fila, el contador **"N saltos"**. Opcionalmente, el promedio general.

**F6.2 — Ranking.**
- **Editor**: ítems (de 2 a 10); un ranking nuevo **arranca con 4 ítems** (P-136).
- **Participante**: zona "Tu ranking" y lista "Sin ordenar". Se toca o se arrastra para ordenar, y se envía **solo cuando están todos ordenados** (P-137: no hay ranking parcial). Cada participante ve "Sin ordenar" en un **orden aleatorio propio** (P-138), para evitar el sesgo por posición.
- **Pantalla**: ranking agregado por **puntaje Borda** (posición 1 de N vale N, la última vale 1), con barras horizontales que se reordenan animadas.

**F6.3 — Preguntas de la audiencia (Q&A).**
- **Configuración** (slide de Q&A o toggle de la barra para toda la presentación):
  - "Permitir preguntas": solo en slides de Q&A o en toda la presentación;
  - "Los participantes ven y votan las preguntas";
  - "Moderar antes de mostrar" (función paga, Fase 8). **Prendida por defecto en la línea educativa** si la organización tiene `qa.moderation` en su plan (P-140; ver "Reglas de negocio");
  - "Pedir nombre" (opcional, si no es anónimo).
- **Participante**: botón "Hacer una pregunta" (máximo 160 caracteres), lista de preguntas con 👍 para votar, y pestañas "Populares" / "Recientes". En la slide de Q&A la lista se ve **directo**, sin un botón intermedio (P-141); en otras slides (Q&A en toda la presentación) se abre con el botón flotante "Preguntas".
- **Presentador**:
  - una pregunta destacada a la vez, más una lista lateral;
  - Q muestra u oculta las preguntas, Enter marca como respondida y ↑/↓ navega;
  - con moderación: bandeja "Pendientes" con Aprobar / Descartar.
- **Respondidas**: pasan a una sección colapsada "Respondidas".

**Mostrar respuestas en escala y ranking (P-110).** La escala y el ranking tienen la sección "Mostrar respuestas" de la Fase 2 (P-110, R2.12): "En vivo", "Al hacer clic" (por defecto) y "Privadas", en `config.responsesVisibility` (`LIVE` | `ON_CLICK` | `PRIVATE`). La slide de Q&A no la tiene: las preguntas siempre se ven en vivo.

### Reglas de negocio

- **Bloqueo con resultados** (P-135, igual que R2.4): si la slide tiene resultados, no se puede cambiar "Desde" ni "Hasta" de la escala, ni borrar una afirmación, ni borrar o agregar un ítem del ranking (agregar también se bloquea porque P-137 exige que cada envío ordene todos los ítems; confirmado, P-175). En la UI, el control queda en disabled con el tooltip "Borra los resultados para hacer este cambio"; por API, 409 `RESULTS_LOCK`. Editar textos y etiquetas siempre se permite.
- **Orden aleatorio del ranking** (P-138): la lista "Sin ordenar" de cada participante se mezcla con Fisher-Yates usando una semilla derivada de (`participantId`, `questionId`). Es estable para ese participante (no cambia al recargar ni al reconectar) y distinta entre participantes. Se calcula en el navegador; el servidor no guarda el orden mostrado y la agregación Borda no depende de él.
- **Ranking completo** (P-137): `RankingResponse.order` debe contener **todos** los ítems de la config, sin repetidos ni ajenos; si no, 400 `VALIDATION_ERROR`.
- **Visualización de la escala** (P-139): el largo pintado de la línea es `(promedio − min) / (max − min)` del eje. La curva de distribución es una estimación de densidad (kernel gaussiano, ancho de banda = 0,5 unidades del rango) sobre los valores de esa afirmación, escalada a una altura máxima de 40 % de la fila; con 1 sola respuesta se dibuja un pico angosto sobre su valor. "N saltos" cuenta las respuestas con esa afirmación saltada; si la escala no permite saltar, el contador no aparece.
- **Moderación por defecto de Q&A** (P-140): `qaSettings.moderation` se resuelve **una sola vez**, en el servidor, al crear la primera slide de Q&A de la presentación o al activar las preguntas en toda la presentación desde Interactividad, lo que ocurra primero (`qaSettings.defaultsResolved` pasa a `true`). Regla: `moderation = (línea de la organización = EDUCATION) ∧ EntitlementPolicy concede qa.moderation`. La línea de la organización es la de su suscripción vigente (`subscription.line`); sin suscripción vigente, EDUCATION si tiene una `educationVerification` aprobada y BUSINESS si no. Después de resolverse, el valor solo cambia por acción de quien edita: no se recalcula al crear otra slide de Q&A ni si cambia el plan o la línea. Si más tarde la organización pierde `qa.moderation`, rige lo de la Fase 8 (el toggle queda bloqueado y la moderación no se aplica).

### Pantallas en detalle (relevamiento 27-nov)

Fuente: `Relevamiento detallado - Editor.md` (§7.3, §8.3, §9) y `Relevamiento detallado - En vivo.md` (A1, A5, A9–A11, B5–B7, D). Las medidas de la referencia solo dan proporciones; colores, radios, tipografía y motion salen de [[Sistema de diseño y biblioteca de componentes]]. El cascarón común (barra del presentador, panel de unión, tarjeta "N de M respondieron", `ParticipantShell`, bloques comunes del panel Editar) está en las Fases 2 y 3; aquí solo se detalla lo propio de cada tipo.

#### P6.1 — Panel "Editar" de la escala

**Mapa de zonas.** Panel derecho del editor (`SidePanel` de la Fase 2, ~300 px, scroll interno). De arriba hacia abajo: Pregunta (tipo de slide), **Escala** (rango y etiquetas), **Respuestas** (saltar y promedio general) y los bloques comunes de la Fase 2.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Desde | Sección Escala, mitad izquierda de la fila "Rango" | `Select` (0 a 9) | normal, hover, focus, disabled con resultados | Elegir | Las opciones de "Hasta" menores o iguales quedan deshabilitadas; no hay estado inválido posible en la UI | Flechas, Enter, Esc |
| Hasta | Sección Escala, mitad derecha | `Select` (1 a 10) | ídem | Elegir | Ídem al revés; el eje del lienzo se redibuja | Flechas, Enter, Esc |
| Etiquetas de la escala | Sección Escala, acordeón cerrado por defecto | Un `Input` por valor del rango, con `CharCounterRing` (30) | normal, focus, disabled sin permiso | Escribir | Se guardan con debounce de 500 ms; las de los extremos son las mismas que se editan en el lienzo | — |
| Se pueden saltar afirmaciones | Sección Respuestas | `Toggle` | on (default), off, focus | Activar o desactivar | Apagado: el celular no muestra "Saltar" | Space |
| Mostrar promedio general | Sección Respuestas | `Toggle` | off (default), on, focus | Activar o desactivar | Encendido: la pantalla muestra "Promedio general X,X" | Space |
| Mostrar respuestas + Aplicar a todas | Sección "Mostrar respuestas", debajo de Respuestas | `RadioGroup` (3) + `Button` ghost sm (los de la Fase 2) | normal, hover, focus, seleccionado | Elegir | "En vivo", "Al hacer clic" (por defecto) o "Privadas"; guarda `responsesVisibility` (P-110, R2.12) | Flechas |

**Estados del panel.**
- **Cargando y error al guardar:** como la Fase 2.
- **Con resultados:** "Desde", "Hasta" y borrar una afirmación quedan bloqueados con el tooltip "Borra los resultados para hacer este cambio" (P-135, mismo criterio que R2.4; por API, 409 `RESULTS_LOCK`); el texto de las afirmaciones y las etiquetas se puede editar.
- **Al cambiar el rango:** se descartan las etiquetas de valores que quedan fuera; los valores nuevos arrancan sin etiqueta.
- **Sin permiso:** controles en disabled con "No tienes permiso para editar". **Límite del plan:** no aplica.

#### P6.2 — Lienzo de la escala en el editor

**Mapa de zonas.** Título arriba. Debajo, una fila por afirmación: texto editable a la izquierda (~40 % del ancho) y el eje a la derecha, con las etiquetas de los extremos debajo del eje. Debajo de la última fila, "+ Agregar afirmación".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Afirmación | Fila, a la izquierda | Texto editable + `FloatingToolbar` | normal, hover, focus, placeholder "Afirmación N" | Clic o Enter | Barra con ↑, ↓, Borrar y `CharCounterRing` (80) | Enter entra, Esc sale |
| ↑ / ↓ | Barra flotante | `IconButton` | normal, hover, focus, disabled en el extremo | Clic | Mueve la afirmación con `listReorder` | — |
| Borrar | Barra flotante | `IconButton` destructivo | normal, hover, focus, disabled si queda 1 o hay resultados | Clic | La borra al instante y las demás se reacomodan | Supr |
| + Agregar afirmación | Debajo de la última fila | `Button` ghost | normal, hover, focus, disabled con 10 (tooltip "Máximo 10 afirmaciones") | Clic | Agrega una fila al final con el foco en su texto | — |
| Etiqueta de extremo | Debajo del eje, a izquierda y derecha | Texto editable | normal, focus | Clic | Edita la etiqueta del mínimo o del máximo (máximo 30) | Enter, Esc |

**Estados.** Vacío no aplica (siempre hay al menos 1 afirmación). Error y sin permiso: los de la Fase 2.

#### P6.3 — Celular: escala

**Mapa de zonas.** `ParticipantShell`. Título; debajo, las etiquetas de los extremos en 12 px a izquierda y derecha; después, un bloque por afirmación con su texto (16 px), a la derecha el botón "Saltar" y debajo el control deslizante de ancho completo (alto táctil de 40 px). Al final, "Enviar" centrado.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Deslizador | Bloque de cada afirmación, ancho completo | componente nuevo `Slider` | normal, hover, focus (anillo en el thumb), arrastrando, disabled (saltada) | Arrastrar o tocar sobre la pista | El thumb muestra el valor adentro; arranca en el mínimo (F6-49) | ← → ±1; Inicio y Fin |
| Saltar | Arriba a la derecha del bloque, solo si `skippable` | `Button` secondary sm (píldora) | normal, hover, focus, activo | Tocar | El deslizador pasa a disabled (opacidad 0,4) y el botón dice "Responder"; al tocarlo de nuevo vuelve al valor anterior | Space o Enter |
| Enviar | Al final | `Button` primary lg | normal, hover, focus, cargando | Tocar | Envía; siempre habilitado, porque cada afirmación tiene valor o está saltada | — |

**Estados de la pantalla.**
- **Cargando:** `Skeleton` de 3 bloques.
- **Después de enviar:** `SubmitConfirmation` "¡Gracias! Recibimos tu respuesta" y "Esperando la próxima pregunta".
- **Cerrada, pausada, error de red y 429:** los mismos textos que la Fase 5 (P5.3).
- **Sin permiso y límite del plan:** no aplican.

#### P6.4 — Pantalla del presentador: escala

**Mapa de zonas** (P-139). Título arriba a la izquierda y, si está activo, "Promedio general X,X" arriba a la derecha de la slide. Debajo, una fila por afirmación que reparte el alto disponible:
- a la izquierda (~30 %), el texto de la afirmación;
- en el centro (~60 %), el eje: una línea de 4 px en `border` con las etiquetas de los extremos debajo. Con respuestas, el tramo desde el mínimo hasta el promedio se pinta con el color de la afirmación (`option-1…6`, rotando), termina en un **badge circular** de 40 px de diseño con el promedio adentro ("4,0", un decimal con el formato del idioma) y, encima del eje, una **curva de distribución** rellena del mismo color con opacidad 0,25;
- a la derecha (~10 %), el contador "N saltos" en `fg-muted` (solo si la escala permite saltar).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Gráfico de escala | Centro de la slide | `ScaleChart` (cambia de variante: línea hasta el promedio, badge y curva; la variante de puntos sale del MVP) | sin respuestas, con respuestas, ocultas, ejemplo | — | Se actualiza en vivo (F6-08, F6-33) | — |
| Badge del promedio | Al final del tramo pintado | Parte de `ScaleChart` | — | — | Se desliza con `layoutShift` al cambiar el promedio; el número cambia con `OdometerNumber` | — |
| Contador "N saltos" | Derecha de cada fila | Texto 16 px de diseño `fg-muted` | — | — | "0 saltos", "1 salto", "N saltos"; se actualiza en vivo | — |
| Ver como tabla | Tabla accesible oculta | Tabla "Afirmación, Promedio, Respuestas, Saltos" | — | Lector de pantalla | Lee los mismos datos del gráfico | — |

**Estados de la pantalla.**
- **Vacía:** líneas grises en `border`, sin tramo pintado, badge ni curva, "0 saltos" en cada fila y "Sin respuestas todavía" en `fg-muted` sobre la primera fila.
- **Ocultas (H):** líneas grises sin tramo, badge ni curva y "Respuestas ocultas"; la tarjeta "N de M respondieron" sigue contando.
- **`ON_CLICK` sin revelar y `PRIVATE`:** como la Fase 3 (P-110).
- **Ejemplo (T):** datos de ejemplo con el `Chip` "Ejemplo".
- **Error y sin permiso:** como la Fase 3. **Límite del plan:** no aplica.

#### P6.5 — Panel y lienzo del ranking en el editor

**Mapa de zonas.** El panel tiene la sección Pregunta, la sección "Mostrar respuestas" (P-110, como P6.1) y los bloques comunes de la Fase 2: el ranking no tiene otras opciones propias. Un ranking nuevo trae 4 ítems (P-136). En el lienzo, debajo del título, una fila por ítem con una barra de color a la izquierda (`option-1…6`, rotando) y el texto editable. Debajo, "+ Agregar ítem".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Ítem | Fila del lienzo | Texto editable + `FloatingToolbar` | normal, hover, focus, placeholder "Ítem N" | Clic o Enter | Barra con ↑, ↓, Borrar y `CharCounterRing` (60, igual que una opción, R2.1) | Enter entra, Esc sale |
| ↑ / ↓ | Barra flotante | `IconButton` | normal, focus, disabled en el extremo | Clic | Reordena con `listReorder` | — |
| Borrar | Barra flotante | `IconButton` destructivo | disabled con 2 ítems o con resultados | Clic | Lo borra al instante | Supr |
| + Agregar ítem | Debajo del último | `Button` ghost | disabled con 10 (tooltip "Máximo 10 ítems") | Clic | Agrega un ítem al final con el foco en su texto | — |

**Estados.** Con resultados: borrar o agregar ítems queda bloqueado con "Borra los resultados para hacer este cambio" (P-135; por API, 409 `RESULTS_LOCK`); renombrar se permite. Error y sin permiso: como la Fase 2.

#### P6.6 — Celular: ranking

**Mapa de zonas.** `ParticipantShell`. Título; sección **"Tu ranking"** (zona punteada con el placeholder "Toca o arrastra opciones" mientras está vacía); sección **"Sin ordenar"** con una tarjeta por ítem (alto 80 px, `radius-xl`) en el orden aleatorio propio de ese participante (P-138); al final, el texto de ayuda y "Enviar".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Ítem sin ordenar | Sección "Sin ordenar" | `ChoiceCard` | normal, hover, focus, presionado | Tocar | Pasa al final de "Tu ranking" con su número | Enter o Space |
| Fila ordenada | Sección "Tu ranking" | componente nuevo `SortableList` | normal, focus, arrastrando (`shadow-pop`), soltando | Arrastrar (en táctil, mantener 150 ms) | Cambia de posición; las demás se reacomodan con `listReorder` | Space toma, ↑/↓ mueve, Space suelta, Esc cancela |
| ↑ / ↓ de la fila | A la derecha de la fila, 48 × 48 | `IconButton` | normal, focus, disabled en el extremo | Tocar | Sube o baja una posición | — |
| Quitar (×) | A la derecha de ↑/↓ | `IconButton` | normal, focus | Tocar | Vuelve a "Sin ordenar" en su lugar del orden aleatorio de ese participante | — |
| Enviar | Al final | `Button` primary lg | disabled mientras falten ítems (P-137), normal, cargando | Tocar | Envía el orden | — |

El texto de ayuda dice "Ordena todas las opciones para enviar (faltan N)" y desaparece cuando N = 0. Los anuncios para lector de pantalla siguen el patrón "Calidad, posición 2 de 4".

**Estados de la pantalla.** Cargando: `Skeleton` de 4 tarjetas. Después de enviar: `SubmitConfirmation` "¡Gracias! Recibimos tu respuesta" y "Esperando la próxima pregunta". Cerrada, pausada, error de red y 429: como P5.3 de la Fase 5. Sin permiso y límite del plan: no aplican.

#### P6.7 — Pantalla del presentador: ranking

**Mapa de zonas.** Título arriba. Debajo, una fila por ítem que reparte el alto: a la izquierda el puesto ("1.", "2."…), después el texto del ítem y debajo una barra horizontal del color del ítem. La barra del primero ocupa el 100 % del ancho disponible y las demás son proporcionales a su puntaje Borda.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Barras de ranking | Centro | `RankingBars` | sin respuestas, con respuestas, ocultas, ejemplo | — | Se reordenan con `listReorder` y su largo cambia con `chart` (F6-34) | — |
| Ver como tabla | Tabla accesible oculta | Tabla "Ítem, Puntos, Primeros puestos" | — | Lector de pantalla | Mismos datos del gráfico | — |

**Estados de la pantalla.** Vacía: los ítems en el orden del editor, barras vacías en `surface-sunken` con el borde izquierdo de su color y sin número de puesto. Ocultas (H), ejemplo (T), error y sin permiso: como P6.4. Límite del plan: no aplica.

#### P6.8 — Panel "Editar" de la slide de preguntas de la audiencia

**Mapa de zonas.** Sección Pregunta (tipo de slide) y sección **Preguntas de la audiencia**, con la leyenda "Estos ajustes valen para toda la presentación" (viven en `qaSettings`). No tiene la sección "Mostrar respuestas" (P-110): las preguntas se ven siempre en vivo. Los mismos controles aparecen en el panel **Interactividad** para activar las preguntas sin tener una slide de Q&A.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Permitir preguntas | Primera fila | `Select` "Solo en slides de preguntas" (default, P-27) / "En toda la presentación" | normal, hover, focus | Elegir | Cambia `scope` (F6-27, F6-28) | Flechas, Enter, Esc |
| Los participantes ven y votan las preguntas | Segunda fila | `Toggle` | on (default), off, focus | Activar o desactivar | Apagado: cada participante ve solo las suyas (F6-21) | Space |
| Moderar antes de mostrar | Tercera fila, con `PaidFeatureBadge` | `Toggle` | on por defecto en la línea educativa con `qa.moderation`, off en el resto (P-140); focus; bloqueado sin el entitlement | Activar o desactivar | Sin `qa.moderation`: abre `UpgradeDialog` y el toggle sigue apagado (F6-30). Con el default prendido, debajo se lee "Viene activada para cuentas educativas" en 12 px `fg-muted` hasta que alguien lo cambia | Space |
| Pedir nombre | Cuarta fila | `Toggle` | off (default), on, focus | Activar o desactivar | Encendido: el formulario del celular suma "Tu nombre" (F6-29) | Space |

**Lienzo.** Título con el placeholder "Pregúntame lo que quieras" y, debajo, el `EmptyState` "Todavía no hay preguntas · Las preguntas de tu audiencia aparecerán aquí para responderlas una por una".

**Estados del panel.** Cargando y error al guardar: como la Fase 2. Sin permiso: disabled con "No tienes permiso para editar". Límite del plan: el toggle de moderación con `PaidFeatureBadge`.

#### P6.9 — Pantalla del presentador: preguntas de la audiencia

**Mapa de zonas.**
- **Arriba a la izquierda:** el rótulo "N de M respondidas" (respondidas sobre visibles).
- **Centro-izquierda (~65 %):** la pregunta destacada en `font-display` con `AutoFitText`, debajo el autor ("Anónimo" si no hay nombre) y el 👍 con su conteo; más abajo, la pastilla de ayuda "Presiona Enter para marcar como respondida".
- **Columna derecha (~35 %):** la lista de las demás preguntas ordenadas por votos y, al final, "Respondidas (N)" colapsada. Con moderación, arriba de la lista hay un `SegmentedTabs` "Visibles" / "Pendientes (N)".
- **Barra inferior (Fase 3):** el botón de preguntas de la audiencia con un `Badge` de pendientes por responder.
- **Q&A en toda la presentación, en otra slide:** Q abre el mismo contenido como `SidePanel` de 35 % a la derecha, encima de la slide, y Q lo cierra.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Preguntas de la audiencia | Barra inferior | `IconButton` con `Badge` | normal, hover, focus, activo, con badge | Clic | Muestra u oculta el panel; tooltip "Preguntas de la audiencia (Q)". El badge cuenta las VISIBLE sin responder y suma un punto `warning` si hay PENDING | Q |
| Pregunta de la lista | Columna derecha | `QaQuestionCard` | normal, hover, focus, destacada | Clic o Enter | Pasa a ser la destacada y se publica `qa.highlighted` | ↑ / ↓ |
| Marcar como respondida | Pastilla bajo la destacada | `Button` secondary sm | normal, hover, focus, cargando | Clic | F6-25 | Enter |
| Respondidas (N) | Al final de la lista | Acordeón | colapsado (default), abierto | Clic | Muestra las respondidas con el `Chip` "Respondida" | — |
| Visibles / Pendientes | Arriba de la lista, solo con moderación | `SegmentedTabs` | Visibles (default), Pendientes | Elegir | Cambia la lista | Flechas |
| Aprobar | En cada tarjeta pendiente | `Button` primary sm | normal, hover, focus, cargando | Clic | F6-19; la tarjeta pasa a Visibles con `listReorder` | — |
| Descartar | En cada tarjeta pendiente | `Button` ghost sm | normal, hover, focus, cargando | Clic | F6-20 | — |

**Estados de la pantalla.**
- **Vacía:** "Todavía no hay preguntas" (F6-47) y debajo "Las preguntas aparecerán aquí para que las respondas una por una".
- **Todas respondidas:** "Respondiste todas las preguntas" en el centro y la última con el `Chip` "Respondida".
- **Cargando:** `Skeleton` de la destacada y de 3 tarjetas.
- **Error:** `ConnectionBanner`.
- **Sin permiso:** quien no tiene `PRESENT` no llega (R3.1).
- **Límite del plan:** sin el entitlement de moderación no aparece la pestaña "Pendientes".

#### P6.10 — Celular: preguntas de la audiencia

**Mapa de zonas.** En la slide de Q&A, todo va dentro de la página y la lista se ve **directo**, sin botón intermedio (P-141): título, botón "Hacer una pregunta" a lo ancho, `SegmentedTabs` "Populares" / "Recientes" y la lista. En otra slide con Q&A en toda la presentación, un botón flotante "Preguntas" abre lo mismo como `Sheet` en el celular y como `Dialog` de 480 px en escritorio (≥ 768 px). El formulario reemplaza a la lista dentro del mismo contenedor, con "← Volver" arriba.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Hacer una pregunta | Arriba de la lista | `Button` dark lg, ancho completo | normal, hover, focus, disabled durante el rate limit | Tocar | Abre el formulario | — |
| Pregunta | Formulario | `Textarea` con `CharCounterRing` (160) | normal, focus, error | Escribir | Placeholder "Escribe tu pregunta para el presentador" | — |
| Tu nombre | Formulario, solo con "Pedir nombre" | `Input` (máximo 30) | normal, focus, error | Escribir | Opcional; vacío se muestra "Anónimo" | — |
| Enviar | Formulario | `Button` primary lg | disabled con la pregunta vacía, normal, cargando | Tocar | Envía (F6-15 o F6-18) | ⌘/Ctrl + Enter |
| ← Volver | Arriba del formulario | `Button` ghost | normal, focus | Tocar | Vuelve a la lista sin perder lo escrito | Esc |
| Populares / Recientes | Arriba de la lista | `SegmentedTabs` | Populares (default), Recientes | Elegir | Cambia el orden (F6-23) | Flechas |
| Votar | A la derecha de cada pregunta ajena | componente nuevo `VoteButton` (👍 + `OdometerNumber`) | normal, hover, focus, activo (`aria-pressed`), disabled sin conexión | Tocar | Suma o quita el voto (F6-22) | Space o Enter |
| Menú de mi pregunta | A la derecha de una pregunta propia, en lugar de Votar | `IconButton` + `Menu` "Retirar pregunta" | normal, focus; sin menú si está ANSWERED | Elegir | Abre un `Dialog` "¿Retirar tu pregunta? Dejará de verse para todos" con "Cancelar" y "Retirar" (destructivo) | — |

**Estados de la pantalla.**
- **Vacía:** "¿Alguna pregunta? Sé el primero" y "Hacer una pregunta" (F6-47).
- **Cargando:** 3 `Skeleton` de tarjeta.
- **Después de enviar, sin moderación:** vuelve a la lista con la pregunta propia arriba, etiquetada "Tu pregunta", y un `Toast` "¡Gracias por preguntar!".
- **Después de enviar, con moderación:** la pregunta propia aparece con el `Chip` "En revisión" y el texto "Tu pregunta está en revisión" (F6-18). Si se descarta: "Tu pregunta no se publicó" (F6-20).
- **Visibilidad apagada:** el encabezado de la lista dice "Tus preguntas" y no hay pestañas.
- **Rate limit:** "Hacer una pregunta" en disabled con "Podrás preguntar de nuevo en N s" durante 10 s.
- **Sesión terminada:** "Esta presentación ya terminó" y sin formulario (F6-42).
- **Q&A no disponible en esta slide:** sin botón flotante; por API, `QA_NOT_AVAILABLE` "Las preguntas no están disponibles ahora".
- **Error de red:** `ConnectionBanner` y botones de voto en disabled.
- **Límite del plan:** no aplica al participante.

### Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional.

#### F6.1 — Escalas

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F6-01 | El editor | Se crea una escala | Queda con 3 afirmaciones (placeholder "Afirmación N"), rango 1–5, etiquetas "Muy en desacuerdo", "En desacuerdo", "Neutral", "De acuerdo" y "Muy de acuerdo" en los valores 1 a 5, "Se pueden saltar afirmaciones" activado y "Mostrar promedio general" apagado (completado 27-nov con las etiquetas intermedias y el promedio) | I | `scales.int › defaults` |
| F6-02 | 11 afirmaciones, o un rango con mínimo ≥ máximo, o fuera de 0–10 | Se guarda | 400 | U | `contracts › ScalesConfig` |
| F6-03 | Etiquetas intermedias | Se configuran (por ejemplo, 3 = "Neutral") | Se ven en el slider del celular y en el eje de la pantalla | E | `scales.e2e › etiquetas` |
| F6-04 | Rango 1–5 con respuestas 5, 4 y 3 y un salteo en A | Se agrega | Promedio de A = 4,0, con n = 3 | U | `scales-handler.spec › promedio` |
| F6-05 | "Se pueden saltar" apagado | Se envía sin una afirmación | 400 | U, I | `scales-handler.spec › obligatorias` |
| F6-06 | Un valor fuera del rango (por ejemplo, 7 en 1–5) | Se envía | 400 | U | `scales-handler.spec › rango` |
| F6-07 | "Mostrar promedio general" | Hay respuestas | Se ve el promedio de los promedios por afirmación, con un decimal | U, E | `scales-handler.spec › general` |
| F6-08 | Nuevas respuestas | Llegan | El tramo pintado y el badge del promedio se deslizan a la nueva posición, la curva de distribución se redibuja interpolada y el contador "N saltos" se actualiza (corregido 27-nov, P-139; antes eran puntos) | E | `scales.e2e › vivo` |

#### F6.2 — Ranking

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F6-09 | 3 ítems y los rankings [A,B,C] y [B,A,C] | Se agrega con Borda | A = 5, B = 5, C = 2 | U | `ranking-handler.spec › borda` |
| F6-10 | Ese empate | Se ordena | Gana el que tiene más primeros puestos; si siguen empatados, orden alfabético del texto del ítem (`localeCompare` con el `participantLocale` de la presentación o, si es `auto`, con el idioma efectivo del dueño) | U | `ranking-handler.spec › desempate` |
| F6-11 | Un orden con ítems faltantes, repetidos o ajenos | Se envía | 400 `VALIDATION_ERROR`: hay que ordenar todos los ítems (P-137, sin ranking parcial) | U | `ranking-handler.spec › inválido` |
| F6-12 | El celular | Se ordenan los ítems | Tocar un ítem de "Sin ordenar" lo agrega al final de "Tu ranking"; se reordena arrastrando o con los botones ↑/↓ de cada fila, y × lo devuelve. "Enviar" se habilita solo con todos ordenados. Alternativa accesible: teclado (Space, ↑/↓, Space) y los botones ↑/↓, con anuncios para lector de pantalla | E | `ranking.e2e › ordenar` |
| F6-13 | Nuevos rankings | Llegan | Las barras de la pantalla se reordenan con animación | E | `ranking.e2e › vivo` |
| F6-14 | 10 ítems en un celular de 360 px | Se ordena | Usable sin scroll horizontal | E (mobile) | `ranking.e2e › mobile` |

#### F6.3 — Preguntas de la audiencia (Q&A)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F6-15 | Una slide de Q&A sin moderación | El participante pregunta (≤ 160 caracteres) | Aparece en la pantalla y en los otros celulares en < 1 s, con 0 votos | I, E | `qa.e2e › preguntar` |
| F6-16 | 161 caracteres o vacía | Se envía | 400 | U, I | `contracts › AskQuestion` |
| F6-17 | Dos preguntas en menos de 10 s del mismo participante | La segunda | 429 (rate limit) | I | `qa.int › rate limit` |
| F6-18 | Moderación activa | Se pregunta | Queda en PENDING, solo la ve el presentador en "Pendientes" y el participante ve "Tu pregunta está en revisión" | I, E | `qa.int › pending` |
| F6-19 | Una pregunta PENDING | Se aprueba | Pasa a VISIBLE y se publica al canal público | I | `qa.int › aprobar` |
| F6-20 | Una pregunta PENDING | Se descarta | Pasa a DISMISSED y el autor ve "Tu pregunta no se publicó" | I | `qa.int › descartar` |
| F6-21 | "Los participantes ven y votan" apagado | Un participante mira la lista | Ve solo sus propias preguntas | I | `qa-visibility-policy.spec` |
| F6-22 | Votar una pregunta | Se toca 👍 dos veces | El primer toque suma y el segundo quita | I | `qa.int › votar` |
| F6-23 | Votos que cambian el orden | Se mira "Populares" | Se reordena en vivo; "Recientes" no cambia | E | `qa.e2e › orden` |
| F6-24 | El autor | Borra su pregunta VISIBLE | Desaparece de todas las pantallas. Si ya estaba ANSWERED, da 409 | I | `qa.int › retirar` |
| F6-25 | La pantalla con la pregunta destacada | Se presiona Enter | Pasa a ANSWERED (sección "Respondidas", colapsada) y se destaca la siguiente por votos | E | `qa.e2e › responder` |
| F6-26 | La pantalla | Se usan ↑/↓ y Q | ↑/↓ cambian la destacada; Q muestra u oculta el panel de preguntas | E | `qa.e2e › atajos` |
| F6-27 | Q&A en "toda la presentación" | El participante está en otra slide | Ve la pestaña "Preguntas" como hoja inferior y puede preguntar | E | `qa.e2e › whole presentation` |
| F6-28 | Q&A solo en slides de Q&A | Se pregunta por API desde otra slide | 409 `QA_NOT_AVAILABLE` | I | `qa.int › scope` |
| F6-29 | "Pedir nombre" en Q&A | Se pregunta | El nombre se muestra junto a la pregunta; si no se pide, aparece "Anónimo" | E | `qa.e2e › nombre` |
| F6-30 | Moderación sin el entitlement `qa.moderation` | Se intenta activar | 402 con el paywall (cuando exista la Fase 8.1) | I | `qa-settings.int › entitlement` |
| F6-31 | Filtro de lenguaje de la presentación activo (P-27) y `ContentModerator` disponible | Llega una pregunta ofensiva | Queda en PENDING aunque no haya moderación manual, con la marca "Filtrada automáticamente" | I | `qa.int › auto-moderación` |
| F6-32 | 100 preguntas y 500 votos en 1 minuto | Se compara entre clientes | Todos convergen al mismo orden "Populares" en < 2 s | NF | `load › qa-votes` |


#### Motion y comportamiento visual

Valores de [[Sistema de diseño y biblioteca de componentes]]: las tolerancias son ±10 % salvo que se indique otra cosa. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F6-33 | Escalas con respuestas nuevas | Llegan | El tramo pintado y el badge se deslizan con `layoutShift` (250 ms), el número del badge cambia con `OdometerNumber` y la curva interpola su forma en `motion.duration.base` (corregido 27-nov, P-139; antes `PopIn` de puntos) | E | `scales.motion.e2e` |
| F6-34 | Ranking con cambio de orden | Llegan respuestas | Las barras se reordenan con `listReorder` (600 ms) y su largo con `chart` (750 ms) | E | `ranking.motion.e2e` |
| F6-35 | Una pregunta de Q&A nueva | Aparece | Entra con `slideIn` desde abajo + fade en `motion.duration.layout` (250 ms); los votos con `OdometerNumber`; si sube en "Populares", se reacomoda con `listReorder` (600 ms) | E | `qa.motion.e2e › nueva` |
| F6-36 | Marcar respondida | Se marca | La tarjeta colapsa su altura en 250 ms y pasa a "Respondidas"; la siguiente destacada entra con fade `slow` | E | `qa.motion.e2e › respondida` |
| F6-37 | El panel Q&A en el celular (toda la presentación) | Se abre | Es un `Sheet`: translateY 100 %→0 en 250 ms `decelerate`; se cierra arrastrando hacia abajo | E | `qa.motion.e2e › sheet` |


#### F6.4 — Correcciones y cobertura de la revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F6-38 | Una pregunta de Q&A propia | Su autor la vota | 409 `CANNOT_VOTE_OWN` "No puedes votar tu propia pregunta" | I | `qa.int › voto propio` |
| F6-39 | Una pregunta ANSWERED | Se intenta pasarla a PENDING | 409 `INVALID_QA_TRANSITION` | U, I | `qa-question.spec › transiciones` |
| F6-40 | Una pregunta PENDING (moderada) | Un participante la vota | 404 `NOT_FOUND`: las pendientes no son visibles | I | `qa.int › votar pendiente` |
| F6-41 | Una pregunta de otro participante | Se intenta retirarla | 404 `NOT_FOUND` | I | `qa.int › retirar ajena` |
| F6-42 | Una sesión ENDED | Un participante pregunta | 410 `SESSION_ENDED` "Esta presentación ya terminó" | I | `qa.int › ended` |
| F6-43 | Un token de participante | Llama a moderar, destacar o marcar respondida | 401 `UNAUTHENTICATED` | I | `qa.int › endpoints host` |
| F6-44 | Un participante que vota dos veces la misma pregunta y después quita el voto | `POST …/votes` ×2 y `DELETE …/votes` | Los dos POST dan 200 y el conteo queda en 1; el DELETE lo deja en 0 | I | `qa.int › votos idempotentes` |
| F6-45 | Escalas con min 5 y max 5, o min 10 | Se guarda | 400 `VALIDATION_ERROR` (min 0–9, max 1–10, min < max) | U | `contracts › ScalesConfig` |
| F6-46 | `presentation.interactivity.profanityFilter` activo (filtro de la presentación, P-27; no es parte de `qaSettings`) | Llega una pregunta con una grosería | Se guarda con `autoFlagged=true` y queda PENDING para el host | U, I | `qa.int › filtro` |
| F6-47 | Q&A sin preguntas | Se mira la pantalla y el celular | La pantalla muestra "Todavía no hay preguntas"; el celular, "¿Alguna pregunta? Sé el primero" y "Hacer una pregunta" | E | `qa.e2e › vacío` |
| F6-48 | Un ranking | El participante lo abre | Ve el placeholder "Toca o arrastra opciones" | E | `ranking.e2e › placeholder` |
| F6-49 | Una escala de 1 a 5 | El participante la abre | Cada deslizador arranca en el mínimo (1) y "Saltar" está disponible si `skippable` | E | `scales.e2e › inicio` |
| F6-50 | Una presentación nueva | Se mira el alcance de Q&A | Por defecto `QA_SLIDES_ONLY` y solo la reacción 👍 activa (P-27) | I | `qa.int › defaults` |


#### F6.5 — Pantallas en detalle (relevamiento 27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F6-51 | El panel de una escala | Se elige "Desde" = 3 | En "Hasta" quedan deshabilitados los valores 1 a 3; no se puede llegar a un rango inválido desde la UI | E | `scales-panel.e2e › rango` |
| F6-52 | Una escala de 1 a 5 con etiquetas en 1, 3 y 5 | Se cambia el rango a 1–3 | Se conservan las etiquetas de 1 y 3, se descarta la de 5 y el valor 2 queda sin etiqueta; el eje del lienzo se redibuja | U, E | `scales-config.spec › cambio de rango` |
| F6-53 | El acordeón "Etiquetas de la escala" | Se escribe la etiqueta del valor máximo | El lienzo muestra la misma etiqueta debajo del extremo derecho; más de 30 caracteres no se pueden escribir | E | `scales-panel.e2e › etiquetas` |
| F6-54 | Una escala o un ranking con resultados | Se intenta cambiar el rango, borrar una afirmación o borrar o agregar un ítem | El control queda en disabled con el tooltip "Borra los resultados para hacer este cambio"; por API, 409 `RESULTS_LOCK`. Editar el texto se permite (confirmado 27-nov, P-135 y P-175) | I, E | `scales.int › bloqueo con resultados` |
| F6-55 | El lienzo de una escala | Se hace clic en una afirmación | Aparece la `FloatingToolbar` con ↑, ↓, Borrar y el anillo de 80 caracteres; Borrar queda en disabled si hay 1 sola y "+ Agregar afirmación" en disabled con 10 ("Máximo 10 afirmaciones") | E | `scales-editor.e2e › barra` |
| F6-56 | Un deslizador de escala 1–5 con etiqueta en 4 | El participante lo enfoca y presiona → | Sube a 2; Inicio y Fin van a 1 y 5; el thumb muestra el valor y `aria-valuetext` lee "4 de 5, De acuerdo" cuando está en 4 | E | `scales.e2e › teclado` |
| F6-57 | Una afirmación en 4 y `skippable` | El participante toca "Saltar" y después "Responder" | Con Saltar, el deslizador pasa a disabled y el botón dice "Responder"; al tocarlo, vuelve a 4 | E | `scales.e2e › saltar` |
| F6-58 | Una escala en el celular | El participante toca Enviar | Siempre está habilitado; después ve `SubmitConfirmation` "¡Gracias! Recibimos tu respuesta" y "Esperando la próxima pregunta" | E | `scales.e2e › enviar` |
| F6-59 | Una escala sin respuestas en vivo | Se mira la pantalla | Líneas grises sin tramo pintado, badge ni curva, "0 saltos" en cada fila y "Sin respuestas todavía"; con H, "Respuestas ocultas" y la tarjeta sigue contando (corregido 27-nov, P-139) | E | `scales.e2e › vacía y oculta` |
| F6-60 | Promedios 4 y 3,75 con la presentación en español | Se dibujan | Los badges dicen "4,0" y "3,8" (un decimal, HALF_UP, formato del idioma); con "Mostrar promedio general" aparece "Promedio general 3,9" arriba a la derecha (corregido 27-nov, P-139: badge en lugar de marcador) | U, E | `scales-chart.spec › formato` |
| F6-61 | Una respuesta de escala o de ranking enviada | Se mide hasta que cambia la pantalla | p95 < 1 s, incluido el throttle de 300 ms (la referencia mide ≈1,1 s en opción múltiple) | NF | `perf › scales-ranking-latency` |
| F6-62 | El editor | Se crea un ranking | Queda con 4 ítems (P-136) con el placeholder "Ítem N" y una barra de color a la izquierda de cada uno; "+ Agregar ítem" llega hasta 10 ("Máximo 10 ítems") y Borrar queda en disabled con 2 | I, E | `ranking.int › defaults` |
| F6-63 | Un ítem de ranking | Se escriben 61 caracteres | No se pueden escribir más de 60 (mismo límite que una opción, R2.1); por API, 400 `VALIDATION_ERROR`. Un ítem vacío se muestra como "Ítem N" | U, E | `contracts › RankingConfig` |
| F6-64 | Un ranking de 4 ítems en el celular | El participante toca Calidad y después Plazo | Quedan "1 Calidad" y "2 Plazo" en "Tu ranking"; ↑ de la primera y ↓ de la última están en disabled; la ayuda dice "Ordena todas las opciones para enviar (faltan 2)" | E | `ranking.e2e › tocar` |
| F6-65 | Un ítem en "Tu ranking" | El participante toca × | Vuelve a "Sin ordenar" en su posición original y los números de los demás se recalculan | E | `ranking.e2e › quitar` |
| F6-66 | "Tu ranking" con 3 ítems en un celular táctil | El participante mantiene 150 ms y arrastra el tercero arriba de todo | La fila se levanta con `shadow-pop`, las demás se corren con `listReorder` y el lector anuncia "Soporte, posición 1 de 3" | E (mobile) | `ranking.e2e › arrastrar` |
| F6-67 | Un ranking con respuestas | Se mira la pantalla | Cada fila tiene su puesto ("1.", "2."…), la barra del primero ocupa el 100 % y las demás son proporcionales al puntaje Borda; sin respuestas, barras vacías sin puesto en el orden del editor | E | `ranking.e2e › pantalla` |
| F6-68 | La slide de Q&A en el editor de una organización de línea Business | Se abre su panel | Muestra "Permitir preguntas" (Solo en slides de preguntas), "Los participantes ven y votan" (activado), "Moderar antes de mostrar" (apagado, con `PaidFeatureBadge`) y "Pedir nombre" (apagado), con la leyenda "Estos ajustes valen para toda la presentación"; sin la sección "Mostrar respuestas" (para la línea educativa ver F6-91) | E | `qa-panel.e2e › defaults` |
| F6-69 | Una cuenta sin `qa.moderation` | Toca "Moderar antes de mostrar" | Se abre `UpgradeDialog` con el plan mínimo y el toggle sigue apagado | E | `qa-panel.e2e › paywall` |
| F6-70 | Una sesión con 3 preguntas VISIBLE sin responder y 1 PENDING | Se mira el botón de preguntas de la barra | Tiene un `Badge` "3" y un punto `warning`; el tooltip dice "Preguntas de la audiencia (Q)" | E | `qa.e2e › badge` |
| F6-71 | La pantalla de Q&A con 4 preguntas visibles y 1 respondida | Se mira el rótulo | "1 de 4 respondidas"; al responder la última, el centro dice "Respondiste todas las preguntas" | E | `qa.e2e › rótulo` |
| F6-72 | Una pregunta destacada | Se mira la pantalla | Debajo está la pastilla "Presiona Enter para marcar como respondida"; el autor aparece como su nombre o "Anónimo" | E | `qa.e2e › destacada` |
| F6-73 | La lista lateral | El presentador hace clic en otra pregunta | Pasa a destacada, se publica `qa.highlighted` y la anterior vuelve a la lista con `listReorder` | I, E | `qa.e2e › destacar con clic` |
| F6-74 | Moderación activa con 2 PENDING | El presentador abre la pestaña "Pendientes (2)" y aprueba una | Queda "Pendientes (1)", la aprobada aparece en Visibles y en los celulares en < 1 s | E | `qa.e2e › aprobar` |
| F6-75 | Q&A en toda la presentación y el presentador en una slide de opción múltiple | Presiona Q | Se abre el panel de preguntas a la derecha (35 %) encima de la slide; Q lo cierra y Esc primero cierra el panel sin salir de la presentación | E | `qa.e2e › panel global` |
| F6-76 | Un participante en escritorio (≥ 768 px) con Q&A en toda la presentación | Toca "Preguntas" | Se abre un `Dialog` de 480 px en vez del `Sheet` | E | `qa.e2e › desktop` |
| F6-77 | El formulario de pregunta con "Pedir nombre" | Se mira | Hay un `Textarea` de 160 con el placeholder "Escribe tu pregunta para el presentador" y un `Input` "Tu nombre" opcional de hasta 30; con la pregunta vacía, Enviar está en disabled | E | `qa.e2e › formulario` |
| F6-78 | Una pregunta enviada sin moderación | Termina el envío | Vuelve la lista con la pregunta arriba de "Recientes", etiquetada "Tu pregunta" y sin botón de voto, y aparece el `Toast` "¡Gracias por preguntar!" | E | `qa.e2e › enviada` |
| F6-79 | Un participante que acaba de preguntar | Mira el botón | "Hacer una pregunta" queda en disabled 10 s con "Podrás preguntar de nuevo en N s"; por API, 429 `TOO_MANY_ATTEMPTS` (F6-17) | E | `qa.e2e › rate limit` |
| F6-80 | Una pregunta ajena | El participante toca 👍 | El `VoteButton` pasa a activo (`aria-pressed=true`) y el conteo sube con `OdometerNumber` | E | `qa.e2e › votar` |
| F6-81 | Una pregunta propia VISIBLE | El autor elige "Retirar pregunta" | Se abre un `Dialog` "¿Retirar tu pregunta? Dejará de verse para todos"; con "Retirar" se aplica F6-24 y con "Cancelar" no pasa nada | E | `qa.e2e › retirar` |
| F6-82 | Una pregunta o un voto enviados | Se mide hasta que se ven en la pantalla del presentador | p95 < 1 s en los dos casos (la referencia mide 0,39 s la pregunta y ≈1,5 s el voto) | NF | `perf › qa-latency` |
| F6-83 | La lista de preguntas del celular | Se pierde la conexión | Aparece `ConnectionBanner` y los botones de voto pasan a disabled; al reconectar se resincroniza con el snapshot | E | `qa.e2e › sin conexión` |


#### F6.6 — Decisiones P-135 a P-141 (27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F6-84 | Un ranking de 6 ítems y dos participantes | Cada uno abre la slide | Cada uno ve "Sin ordenar" en un orden aleatorio; con 6 ítems, en el set de prueba de 20 participantes aparecen al menos 10 órdenes distintos (P-138) | U, E | `ranking-shuffle.spec › distinto por participante` |
| F6-85 | Un participante que ya vio su orden aleatorio | Recarga la página o se reconecta | Ve exactamente el mismo orden (semilla = `participantId` + `questionId`) | U, E | `ranking-shuffle.spec › estable` |
| F6-86 | Un ítem en "Tu ranking" | El participante toca × | Vuelve a "Sin ordenar" en su posición del orden aleatorio de ese participante, no en la del editor (P-138) | E | `ranking.e2e › quitar con orden aleatorio` |
| F6-87 | Un ranking de 4 ítems con 3 ordenados | El participante intenta enviar, y por API se envía un orden de 3 | "Enviar" está en disabled con "Ordena todas las opciones para enviar (faltan 1)"; la API devuelve 400 `VALIDATION_ERROR` (P-137) | E, I | `ranking.e2e › todos obligatorios` |
| F6-88 | Una escala de 1 a 5 con respuestas 5, 4, 3 y un salteo en la afirmación A | Se mira la pantalla | La línea de A está pintada con su color hasta el 75 % del eje (promedio 4,0), termina en el badge "4,0", tiene la curva translúcida con su pico cerca de 4 y a la derecha dice "1 salto" (P-139) | U, E | `scales-chart.e2e › referencia` |
| F6-89 | Una escala con "Se pueden saltar afirmaciones" apagado | Se mira la pantalla | No aparece el contador "N saltos" y el eje ocupa ese espacio | E | `scales-chart.e2e › sin saltos` |
| F6-90 | La función de densidad de la curva con valores [1, 1, 5] en 1–5 | Se calcula | Tiene dos picos (cerca de 1 y de 5), el de 1 más alto, y la altura máxima escala al 40 % de la fila; con un solo valor, un pico angosto sobre ese valor | U | `scale-distribution.spec` |
| F6-91 | Una organización de línea EDUCATION con `qa.moderation` | Crea la primera slide de Q&A de una presentación | `qaSettings.moderation = true` y `defaultsResolved = true`; el panel muestra el toggle prendido con "Viene activada para cuentas educativas" (P-140) | I, E | `qa-settings.int › default educativo` |
| F6-92 | Una organización EDUCATION sin `qa.moderation` (por ejemplo, Gratis) y una BUSINESS con `qa.moderation` | Cada una crea su primera slide de Q&A | En las dos, `moderation = false` (P-140) | U, I | `qa-default-policy.spec › línea y entitlement` |
| F6-93 | Una presentación EDUCATION con la moderación resuelta en `true` y apagada a mano | Se crea una segunda slide de Q&A o cambia el plan de la organización | Sigue en `false`: el default se resuelve una sola vez y no pisa la elección de quien edita | I | `qa-settings.int › no recalcula` |
| F6-94 | Una organización EDUCATION con `qa.moderation` y una presentación sin slides de Q&A | Activa las preguntas en toda la presentación desde Interactividad | Se aplica la misma resolución (`moderation = true`) en ese momento | I | `qa-settings.int › default desde interactividad` |
| F6-95 | Una organización sin suscripción vigente y con `educationVerification` aprobada que tiene `qa.moderation` por un beneficio | Crea la primera slide de Q&A | La línea se lee como EDUCATION y `moderation = true` | U | `organization-line-resolver.spec` |
| F6-96 | Un participante en la slide de Q&A | La abre | Ve directo el título, "Hacer una pregunta", las pestañas y la lista, sin un botón "Abrir preguntas" (P-141) | E | `qa.e2e › lista directa` |
| F6-97 | Una escala o un ranking nuevos | Se crean | `config.responsesVisibility` = `ON_CLICK` y el panel muestra "Mostrar respuestas" con "Al hacer clic" seleccionado; con `PRIVATE`, la pantalla dice "Respuestas privadas" (P-110, R2.12) | I, E | `scales.int › modo de respuestas` |

## Patrones de diseño usados

- **Strategy (reutiliza la Fase 2)**: `ScalesHandler` y `RankingHandler`, con agregación incremental (sumas y conteos por afirmación; puntaje Borda por ítem).
- **State**: `AudienceQuestion` con estados `PENDING → VISIBLE → ANSWERED`, o `PENDING → DISMISSED`. Las transiciones se validan en el dominio.
- **Specification**: `QaVisibilityPolicy`. Decide qué ve cada rol según la moderación y la configuración de visibilidad; el presentador ve todo.
- **Reutiliza**: `ContentModerator` (Fase 5), `RateLimiter` (Fase 1: 1 pregunta cada 10 s por participante) y el relay de tiempo real.

## Contratos

```ts
export const ScalesConfig = z.object({ statements: z.array(z.object({ id: z.string().uuid(), label: z.string().max(80) })).min(1).max(10), min: z.number().int().min(0).max(9), max: z.number().int().min(1).max(10), labels: z.record(z.string(), z.string().max(30)), skippable: z.boolean(), showOverallAverage: z.boolean(), responsesVisibility: ResponsesVisibility.default('ON_CLICK') }).refine(c => c.min < c.max, { path: ['max'] })
export const ScalesResponse = z.object({ values: z.record(z.string().uuid(), z.number().int().nullable()) })
export const RankingConfig = z.object({ items: z.array(z.object({ id: z.string().uuid(), label: z.string().max(60) })).min(2).max(10), responsesVisibility: ResponsesVisibility.default('ON_CLICK') })
export const RankingResponse = z.object({ order: z.array(z.string().uuid()).min(2) })
export const QaSettings = z.object({ scope: z.enum(['QA_SLIDES_ONLY', 'WHOLE_PRESENTATION']), publicVisibility: z.boolean(), moderation: z.boolean(), askName: z.boolean(), defaultsResolved: z.boolean() })
export const ScaleStatementAggregate = z.object({ statementId: z.string().uuid(), average: z.number().nullable(), count: z.number().int(), skips: z.number().int(), histogram: z.record(z.string(), z.number().int()) })
export const AudienceQuestionDto = z.object({ id: z.string().uuid(), text: z.string(), authorNickname: z.string().nullable(), upvotes: z.number().int(), state: z.enum(['PENDING', 'VISIBLE', 'ANSWERED', 'DISMISSED']), autoFlagged: z.boolean(), createdAt: z.string().datetime() })
export const LiveEvents = { ...LiveEventsF5, 'qa.question.added': AudienceQuestionDto, 'qa.question.updated': AudienceQuestionDto, 'qa.question.removed': z.object({ id: z.string().uuid() }), 'qa.highlighted': z.object({ id: z.string().uuid().nullable() }) }
```

`ResponsesVisibility` es el enum de la Fase 2 (P-110). `RankingResponse.order` se valida en el handler contra los ítems de la config: debe tenerlos **todos** (P-137). `ScaleStatementAggregate.histogram` (valor → cantidad) alimenta la curva de distribución (P-139); la curva se calcula en el navegador con la misma función pura `scaleDistribution(histogram, min, max)` de `packages/contracts`, que usan también las exportaciones de la Fase 7. Errores: 409 `RESULTS_LOCK` (ya está en el registro del Plan) para P-135.

## Backend

### Schema (migración `0006_scales_ranking_qa`)

```ts
presentation += qaSettings jsonb default '{"scope":"QA_SLIDES_ONLY","publicVisibility":true,"moderation":false,"askName":false,"defaultsResolved":false}'
audienceQuestion:     id uuid pk, sessionId → liveSession (cascade), participantId → participant (set null), text varchar(160), state varchar(10), autoFlagged boolean default false, upvotes int default 0, createdAt, answeredAt null
audienceQuestionVote: questionId → audienceQuestion (cascade), participantId → participant (cascade); pk (questionId, participantId)
index audienceQuestion(sessionId, state, upvotes desc)
```

### Endpoints

| Método | Ruta | Use case |
|---|---|---|
| POST | `/api/v/:voteKey/qa` | `AskQuestion` (rate limit y moderación) |
| DELETE | `/api/v/:voteKey/qa/:id` | `WithdrawQuestion` (solo el autor, mientras no esté respondida) |
| POST / DELETE | `/api/v/:voteKey/qa/:id/vote` | `UpvoteQuestion`, `RemoveUpvote` |
| GET | `/api/live/sessions/:id/qa` | `ListAudienceQuestions` (filtrado por `QaVisibilityPolicy`) |
| POST | `/api/live/sessions/:id/qa/:id/approve` · `/dismiss` · `/answer` · `/highlight` | `ModerateQuestion`, `MarkAnswered`, `HighlightQuestion` |
| PATCH | `/api/presentations/:id/qa-settings` | `UpdateQaSettings` (la moderación pasa por `EntitlementPolicy` cuando exista la Fase 8) |

Las preguntas en estado `PENDING` solo se publican en el canal del host. Al aprobarse, salen al canal público.

**Default de moderación (P-140).** `CreateSlide` (tipo Q&A) y `UpdateQaSettings` (al pasar `scope` a `WHOLE_PRESENTATION`) llaman a `QaDefaultsPolicy.resolve(organizationId)` si `qaSettings.defaultsResolved` es `false`, en la misma transacción. La política usa `OrganizationLineResolver` (suscripción vigente → `subscription.line`; si no hay, EDUCATION con `educationVerification` aprobada, si no BUSINESS) y `EntitlementPolicy.has(qa.moderation)`. Un cambio manual del toggle también deja `defaultsResolved = true`.

**Bloqueo con resultados (P-135).** `UpdateSlideConfig` compara la config nueva con la guardada: si cambian `min` o `max`, desaparece una afirmación, o cambia el conjunto de ítems del ranking, y la pregunta tiene `resultAggregate` con respuestas, responde 409 `RESULTS_LOCK`.

## Frontend

- **Editor**: `StatementsEditor`, `ScaleLabelsEditor`, `RankingItemsEditor` y `QaSettingsPanel`.
- **Presentación**:
  - `ScalesChart` (P-139): línea pintada hasta el promedio, badge con el promedio, curva de distribución translúcida (`scaleDistribution`) y contador "N saltos".
  - `RankingBars`: reordenamiento con layout animation de Motion.
  - `QaStage`: pregunta destacada grande, lista lateral, contador de votos animado y bandeja "Pendientes" si hay moderación.
- **Participante**: `ScaleSliders`, `RankingSorter` (dnd-kit con soporte táctil, más "tocar para mover" como alternativa accesible; mezcla "Sin ordenar" con `seededShuffle(items, participantId + questionId)`, P-138) y `QaPanel` (pestañas Populares/Recientes, formulario y votos), disponible como hoja inferior en cualquier slide si `scope = WHOLE_PRESENTATION`.

## Observabilidad

- **Logs INFO**: `qa.question.asked` / `approved` / `answered` (`sessionId`, `questionId`, sin el texto) y `qa.question.moderated` (flag automático).
- **Métricas**: `tribu.qa.questions` (counter por estado) y `tribu.qa.time_to_answer` (histograma).

## Tests

- **Unitarios**:
  - agregación de `ScalesHandler` con salteos (CA1) y validación de "no se puede saltar" (CA2);
  - puntaje Borda y desempate de `RankingHandler` (CA3);
  - transiciones de `AudienceQuestion`;
  - `QaVisibilityPolicy` por rol y moderación.
- **Integración**:
  - una pregunta `PENDING` no sale por el canal público;
  - aprobarla la publica;
  - voto duplicado no suma;
  - rate limit de preguntas;
  - borrar una pregunta respondida da 409.
- **E2E**: Q&A con moderación activa. El participante pregunta, el presentador aprueba, otro participante vota y el presentador marca respondida y destaca la siguiente.

## Verificación

- [ ] Ranking táctil en un celular real con 10 ítems.
- [ ] Q&A con 100 preguntas y 500 votos simulados: el orden "Populares" se mantiene consistente entre clientes.
- [ ] Atajos Q, Enter y ↑/↓ funcionando en la presentación.

## Visto en la referencia, sin decidir

Lo que la referencia tiene y Tribu todavía no decidió incluir. No se implementa hasta que Gabriel lo apruebe.

- **Ranking parcial.** Decidido: P-137 (hay que ordenar todos; F6-11, F6-87).
- **Orden aleatorio por participante en el ranking.** Decidido: P-138 (F6-84 a F6-86).
- **Visualización de la escala.** Decidido: P-139 (como la referencia; P6.4, F6-88 a F6-90).
- **Bloqueo del rango y de borrar ítems con resultados.** Decidido: P-135 (F6-54).
- **Ranking con 4 ítems al crearlo.** Decidido: P-136 (F6-62).
- **Escala fija de 5 puntos.** La referencia no tiene control de rango numérico; Tribu lo hace configurable (0–10). Se mantiene lo de Tribu.
- **Moderación activada por defecto en Q&A** para entornos educativos. Decidido: P-140 (prendida en la línea educativa con `qa.moderation`; F6-91 a F6-95).
- **Q&A detrás de un botón.** Decidido: P-141 (la lista se ve directo; F6-96).
- **Chat en vivo** (panel Interactividad de la referencia). Fuera del MVP según el Plan.
- **Tipos relacionados, fuera del MVP según el Plan:**
  - **100 puntos:** 4 ítems; el participante reparte 100 puntos; sin opciones propias en el panel.
  - **Matriz 2 × 2:** ejes editables (Impacto y Esfuerzo) y 4 ítems; "Se pueden saltar" activado.
  - **Pin en imagen:** zona para soltar una imagen en el centro del lienzo; el participante marca un punto.
  - **Adivina el número:** tolerancia ±, incremento (1, 2, 5, 10, 100, 1000), respuesta correcta y rango; aviso bajo el lienzo si la respuesta no se puede mostrar con ese incremento.
  - **Formulario rápido** (pago en la referencia): varias preguntas en una slide.
