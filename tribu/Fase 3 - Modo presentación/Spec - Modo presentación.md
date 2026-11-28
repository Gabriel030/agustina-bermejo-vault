---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Modo presentación (Fase 3)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

## Depende de

[[Spec - Editor y opción múltiple en vivo]]: slides, preguntas, respuestas, agregados y `SlideCanvas` compartido.

**Completa** lo que quedó abierto en la Fase 2: navegar entre slides en vivo con el participante sincronizado. **Introduce** el puerto `JobScheduler`, que el quiz de la Fase 4 reutiliza para cerrar las preguntas por tiempo.

## Flujos de usuario

**F3.1 — Navegar.**
- El presentador avanza o retrocede con ←/→, con los botones de la barra inferior o con el clic.
- El celular del participante cambia a la slide nueva en menos de 1 s.
- Las slides marcadas como "ocultas" se saltean.
- El botón principal cambia de texto según lo que viene: "Siguiente", "Mostrar respuestas" (slide con respuestas "al hacer clic" todavía sin revelar, P-110), "Empezar quiz", "Ranking" o "Terminar". En el quiz no hay "Mostrar respuestas": la respuesta correcta se revela sola al terminar el tiempo (P-124, ver [[Spec - Quiz competitivo]]).
- "Terminar" siempre pide confirmación (P-107, P3.10).

**F3.1b — Modos de mostrar respuestas (P-110).** Cada slide con pregunta tiene uno de tres modos, que se elige en el panel de la slide del editor con "Aplicar a todas" ([[Spec - Editor y opción múltiple en vivo|Fase 2]]); el modo por defecto es "Al hacer clic". En vivo se comportan así (R3.12):
- **En vivo**: el gráfico crece a medida que llegan las respuestas.
- **Al hacer clic**: la pantalla muestra "Respuestas ocultas" y la tarjeta de estado cuenta; el primer → (o el botón "Mostrar respuestas") revela el gráfico y el siguiente → avanza.
- **Privadas**: el gráfico nunca se proyecta; la pantalla dice "Respuestas privadas" y solo cuenta. El presentador las ve en la "Vista del presentador" (F3.9) y en Resultados ([[Spec - Resultados, historial y exportación|Fase 7]]).

**F3.2 — Barra de presentación.** Aparece al mover el mouse y se oculta a los 3 s sin movimiento; Anterior y Siguiente quedan siempre visibles (detalle en P3.1). Tiene:
- Anterior y Siguiente/Terminar.
- Salir y Pantalla completa.
- Abrir vista del participante: en otra ventana o en un panel dentro de la presentación, a elección, y se puede ampliar uno u otro (P-109).
- Activar preguntas de la audiencia (se habilita en la Fase 6).
- Cuenta regresiva.
- Mostrar instrucciones de unión.
- Ocultar respuestas.
- Herramientas de sesión: respuestas de ejemplo, abrir link del participante, historial (Fase 7), borrar resultados, cerrar respuestas y atajos de teclado.

**F3.3 — Atajos de teclado** (modal "Atajos"):

| Tecla | Acción |
|---|---|
| → ← | Slide siguiente / anterior |
| P | Entrar y salir de la presentación |
| Esc | Cierra el menú, diálogo o pantalla en blanco abiertos; si no hay ninguno, sale |
| F | Pantalla completa |
| B | Pantalla en blanco |
| C | Cerrar respuestas |
| H | Ocultar o mostrar respuestas |
| L | Mostrar código |
| I | Instrucciones y QR |
| T | Respuestas de ejemplo |
| E | Mostrar u ocultar comentarios en pantalla |
| ? | Abrir el modal de atajos |
| 1–5 | Cuenta regresiva de 1 a 5 minutos |
| 8 / 9 | Cuenta regresiva de 30 s / 10 s |
| 0 | Cancelar la cuenta regresiva |

**F3.4 — Cuenta regresiva.**
- Valores fijos (10 s, 30 s, 1 a 5 min) o "Personalizado", que abre un selector con − / + en pasos de 5 s, de 0:05 a 10:00 (P-108, R3.3).
- Se ve un anillo con mm:ss en la pantalla y un contador en el celular.
- Al llegar a 0 la pregunta se cierra sola y el participante ve "Se cerraron las respuestas".

**F3.5 — Instrucciones de unión.** Según la configuración de la slide aparece un panel lateral con QR y código, o una barra inferior "Entra en tribu.app/join · 7755 5238". Con "I" se muestra a pantalla completa.

**F3.6a — Respuestas de ejemplo.**
- Activadas con "T", muestran datos ficticios para ensayar sin público.
- No se guardan.
- Se distinguen con la marca "Ejemplo".

**F3.7 — Participante tardío o que reconecta.** Entra directo a la slide actual. Si ya había respondido, ve su confirmación y no el formulario.

**F3.8 — Interactividad (panel del editor, a nivel presentación).**
- "Los participantes pueden cambiar su respuesta": viene apagado. Si está apagado, el re-voto de la Fase 2 se rechaza con 409 `RESPONSE_LOCKED`.
- "Reacciones": se eligen cuáles de las 5 propias se habilitan (👍 ❤️ 😂 ❓ 👎). El participante las ve en un botón flotante en cualquier slide. En la pantalla grande cada reacción sube flotando y se desvanece en unos 2 s, agrupadas si llegan muchas.
- "Pedir nombre a los participantes" (★ Pro, Fase 8): al entrar, el nombre es obligatorio y no se ofrece uno aleatorio. El presentador elige si los nombres se muestran durante la sesión.
- "Filtrar lenguaje ofensivo": lo suma la [[Spec - Nube de palabras y respuestas abiertas|Fase 5]] (P-27); es de la presentación y aplica a nube, abierta y Q&A.
- "Idioma de los participantes": por defecto, el idioma del presentador al crear la presentación; incluye la opción "Automático (idioma de cada participante)". Cada participante puede cambiarlo desde su menú (P-43, ver [[Spec - Multilenguaje (i18n)]]).

**F3.9 — Notas del orador.** Cada slide tiene notas, que se editan en el asa inferior del editor. Se ven en la "vista del presentador": una ventana aparte con la slide actual, la siguiente, las notas y un reloj.

### Pantallas en detalle

Fuente: [[Relevamiento detallado - En vivo]] (partes A, B y D) y, para el diálogo de compartir, [[Relevamiento detallado - App (home, biblioteca, resultados, cuenta)]] (sección 3). Las medidas de la referencia (vista de 1600 × 770) solo fijan proporciones; estilos, radios y motion salen de [[Sistema de diseño y biblioteca de componentes]]. Los textos son propios. El lobby y la unión están en [[Spec - Sesión en vivo y unión por código]] (P1.1 a P1.4). Lo propio de cada tipo de pregunta no está acá: opción múltiple en la Fase 2, quiz (lobby del quiz, 3·2·1, reveal, ranking y podio) en [[Spec - Quiz competitivo]], nube y abiertas en [[Spec - Nube de palabras y respuestas abiertas]], escalas, ranking y Q&A en [[Spec - Escalas, ranking y preguntas de la audiencia]].

#### P3.1 — Vista de presentación (cascarón común a todas las slides)

**Mapa de zonas**

| Zona | Posición y tamaño | Contenido | Se oculta sola |
|---|---|---|---|
| Fondo | Toda la ventana, fondo del tema | `SlideCanvas` 16:9 centrado (letterbox) | No |
| Arriba a la izquierda | Margen de 16 px, botones de 40 px | "Salir" (×) y "Pantalla completa" (⤢) | Sí |
| Arriba a la derecha | Margen de 16 px | "Vista del participante" (`SplitButton`, P-109); debajo, el `CountdownRing` cuando hay una cuenta activa | El botón sí; el anillo no |
| Panel del participante (P-109) | Solo en modo "En un panel": columna derecha de 400 px por defecto (entre 320 px y 60 % del ancho), alto completo con márgenes de 16 px, `surface`, `radius-lg`, `shadow-panel`; la slide se achica manteniendo 16:9 | Encabezado de 40 px con "Vista del participante", "Ampliar" / "Achicar" y ×; debajo, la vista del celular (`/v/{voteKey}?preview=1` en un iframe de proporción 9:19,5, centrado). Borde izquierdo arrastrable | No |
| Centro | Grilla de 2 columnas cuando hay panel de unión: slide + panel derecho de 280 px (≈ 18 % del ancho); sin panel, la slide ocupa todo | Slide | No |
| Panel derecho | 280 px, `surface`, `radius-lg`, alineado arriba con el título | `JoinCodeDisplay` variante panel (QR ≥ 220 px, "tribu.app/join" y código ≥ 40 px en `font-mono`, × para cerrar) y, debajo, la tarjeta de estado | No |
| Abajo a la izquierda | Margen de 16 px | Anterior y Siguiente | **No**: la navegación nunca se oculta |
| Abajo al centro | `PresenterBar`: píldora `surface` con `shadow-panel`, botones de 40 px | Preguntas de la audiencia (Fase 6), Cuenta regresiva, Instrucciones de unión, Ocultar respuestas, Herramientas de sesión (⋮) | Sí |
| Abajo a la derecha | Margen de 16 px | Chips de estado ("Respuestas desactivadas", "Mostrando ejemplos") y, con el panel oculto, `JoinCodeDisplay` variante barra ("Entra en tribu.app/join · 7755 5238") + chip de participantes | No |
| Capa de reacciones | Franja derecha, por encima de la barra | `ReactionBurst` | — |
| Borde inferior | 4 px de alto, ancho completo | `ProgressBar` de la presentación ((índice + 1) / N, F3-68) | No |

**Responsive**: con un ancho menor a 1024 px, el panel de unión se reemplaza solo por la variante barra. Con el panel del participante abierto, el panel de unión también pasa a la variante barra, para no achicar la slide dos veces. Con un ancho menor a 1024 px, "En un panel" se deshabilita con el tooltip "Necesitas una ventana más ancha" y la vista se abre en otra ventana. La vista no tiene versión de celular: en el celular el presentador usa la "Vista del presentador" (F3.9).

**Auto-ocultado**: lo marcado "Sí" se oculta con fade `fast` a los 3 s sin mover el mouse (la referencia lo hace a los 2 s y casi sin fundido). No se oculta mientras el puntero está sobre la barra, hay un menú o diálogo abierto o el foco del teclado está dentro de la barra. Tab muestra la barra.

**Controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Salir | Arriba a la izquierda | `IconButton` ghost, tooltip "Salir" + `Kbd` Esc | normal, hover, focus | Clic | Vuelve al editor; la sesión sigue `LIVE` (R1.12) | Esc (con nada abierto), P |
| Pantalla completa | Arriba a la izquierda | `IconButton` ghost, tooltip "Pantalla completa" + `Kbd` F | normal, hover, focus, seleccionado (en pantalla completa el ícono cambia a "Salir de pantalla completa") | Clic | API de pantalla completa (F3-15) | F |
| Vista del participante | Arriba a la derecha | `SplitButton` (acción principal + chevron) | normal, hover, focus, seleccionado (panel abierto), disabled en el ítem "En un panel" con ancho < 1024 px | Clic en la acción principal: abre en el último modo usado (por defecto "En otra ventana"). Chevron: `Menu` con "En otra ventana" y "En un panel" | Otra ventana: `/v/{voteKey}?preview=1` en una ventana de 420 × 820 que se puede maximizar (F3-32). Panel: P3.11. El modo elegido se recuerda en el navegador (P-109, F3-102) | — |
| Anterior | Abajo a la izquierda | `IconButton` ghost circular | normal, hover, focus, disabled (primera slide) | Clic | `go-to` a la slide anterior no oculta | ← |
| Siguiente | Abajo a la izquierda | `IconButton` circular cuando lo que viene es una slide común; `Button` primary sm (píldora con texto) cuando la acción tiene nombre: "Mostrar respuestas" (modo "Al hacer clic" sin revelar, P-110), "Empezar quiz", "Ranking" (Fase 4) o "Terminar" | normal, hover, focus, cargando (mientras responde `go-to` o `reveal`) | Clic | Avanza (F3.1); con "Mostrar respuestas", llama a `RevealResults` (Fase 2) y se queda en la slide; en la última slide, "Terminar" abre P3.10 | → |
| Preguntas de la audiencia | Barra central | `IconButton` con badge de cantidad | Oculto hasta la Fase 6 | — | Ver [[Spec - Escalas, ranking y preguntas de la audiencia]] | — |
| Cuenta regresiva | Barra central | `IconButton`, tooltip "Cuenta regresiva" | normal, hover, focus, disabled (lobby, slide sin pregunta, pregunta de quiz), seleccionado (cuenta activa) | Clic | Abre el menú P3.2 | 1–5, 8, 9, 0 |
| Instrucciones de unión | Barra central | `IconButton` con punto `primary` debajo cuando el panel está visible | normal, hover, focus, seleccionado | Clic | Muestra u oculta el panel de unión de la slide actual durante esta sesión, sin cambiar la configuración de la slide | — |
| Ocultar respuestas | Barra central | `IconButton`, tooltip "Ocultar respuestas" + `Kbd` H | normal, hover, focus, seleccionado, disabled (slide sin resultados, pregunta de quiz o slide con respuestas privadas, con el tooltip "Las respuestas de esta slide son privadas") | Clic | Activa `hideResponses` (F3-29, F3-83) | H |
| Herramientas de sesión | Barra central | `IconButton` ⋮ | normal, hover, focus, seleccionado (menú abierto) | Clic | Abre el menú P3.3 | — |
| Tarjeta del panel de unión | Panel derecho | `JoinCodeDisplay` variante panel; toda la tarjeta es un botón "Copiar link de participación" | normal, hover, focus | Clic | Copia `/v/{voteKey}` y muestra `Toast` "Link copiado" | — |
| Cerrar panel | Esquina del panel | `IconButton` ghost sm (×) | normal, hover, focus | Clic | Oculta el panel (F3-66) y aparece la variante barra | — |
| Barra de unión | Abajo a la derecha | `JoinCodeDisplay` variante barra | — | — | Visible con el panel oculto o con L | L |
| Tarjeta de estado | Bajo el panel o junto a la barra | Componente nuevo: `ResponseStatusCard` (`OdometerNumber` + `ProgressBar` en una superficie; lo usan las Fases 2 a 6 y no existe como pieza) | — | — | "Esperando respuestas" → "N de M respondieron" con barra; en slides sin pregunta, "N unidos" | — |
| Chip "Respuestas desactivadas" | Abajo a la derecha | `Chip` removible | visible, oculto | Clic en × | Vuelve a abrir las respuestas (`respondingOpen=true`) | — |
| Chip "Mostrando ejemplos" | Abajo a la derecha | `Chip` removible | visible, oculto | Clic en × | Apaga las respuestas de ejemplo | T |

Todos los tooltips usan `Tooltip` (aparecen a los 400 ms, DS-13) y muestran el atajo con el componente nuevo `Kbd` (tecla dibujada; lo usan los tooltips y el modal de atajos, y el catálogo no lo tiene).

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando | `Skeleton` de la slide y del panel mientras llega el snapshot | — |
| Sin respuestas | Gráfico vacío de la slide y la tarjeta de estado | "Esperando respuestas" |
| Respuestas ocultas | Debajo del título, una etiqueta con ícono de ojo tachado; el gráfico en su estado vacío, sin números; la tarjeta de estado sigue contando. Es también el estado inicial de una slide "Al hacer clic" (P-110) | "Respuestas ocultas" |
| Respuestas privadas (P-110) | Igual que "Respuestas ocultas", con ícono de candado; no se puede revelar | "Respuestas privadas" |
| Respuestas desactivadas | Chip abajo a la derecha | "Respuestas desactivadas" |
| Sin red | `ConnectionBanner` arriba (DS-22); los controles que llaman a la API quedan deshabilitados hasta reconectar | "Reconectando…" |
| Error de un comando (5xx o timeout) | `Toast` de error; el control vuelve a su estado anterior | "No se pudo aplicar el cambio. Vuelve a intentarlo" |
| Sin permiso | 404 o 403 según F3-05 | "No encontramos esta presentación" / "No tienes permiso para presentar" |
| Límite del plan | No corta la sesión en vivo (P-4); los controles pagos abren `UpgradeDialog` (R3.8) | — |

#### P3.2 — Menú "Cuenta regresiva" y anillo

- **Menú**: `Menu` anclado sobre el botón. Ítems "10 segundos" (`Kbd` 9), "30 segundos" (8), "1 minuto" a "5 minutos" (1–5), "Personalizado…" (P-108), separador y "Cancelar cuenta" (0), este último solo con una cuenta activa. Elegir un valor fijo cierra el menú y llama a `POST …/countdown`.
- **Personalizado** (P-108): el menú se reemplaza por un `Popover` de 280 px en el mismo lugar, con título "Cuenta regresiva" y ×. Contiene un `NumberInput` con `steppers` que muestra mm:ss en `font-mono` 32 px, con − y + que restan o suman 5 s, de 0:05 a 10:00 (R3.3); arranca en el último valor personalizado de la presentación o, la primera vez, en 1:00. − queda deshabilitado en 0:05 y + en 10:00. Se puede escribir mm:ss; un valor fuera de rango se ajusta al salir del campo con el texto de ayuda "Elige entre 0:05 y 10:00" (P-114, lo resuelve el componente). "Iniciar" (`Button` primary, cargando mientras responde) llama a `POST …/countdown` y cierra el popover; Enter equivale a "Iniciar" y Esc cierra sin iniciar.
- **Anillo**: `CountdownRing` de 96 px arriba a la derecha, encima del panel de unión, con mm:ss en el centro. Al pasar el puntero aparece una × para cancelar (igual que 0). Con 5 s o menos pasa a `warning` (F3-51). En 0 muestra el ícono de cierre con pop, la pregunta se cierra (F3-17) y el anillo se va con fade `fast` a los 2 s.
- **Estados**: deshabilitado en lobby, en slides sin pregunta (F3-55) y en preguntas de quiz (el quiz tiene su propio temporizador, Fase 4); con error de la API, `Toast` "No se pudo iniciar la cuenta regresiva".

#### P3.3 — Menú "Herramientas de sesión"

`Popover` de 280 px anclado sobre ⋮, con título "Herramientas de sesión" y × para cerrar.

| Control | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|
| Respuestas de ejemplo | `Toggle` | on, off, disabled (slide sin pregunta) | Cambiar | F3-27; aparece el chip "Mostrando ejemplos" | T |
| Abrir link de participación | Ítem de `Menu` con ícono ↗ | normal, hover, focus | Clic | `/v/{voteKey}` en una pestaña nueva (F3-70) | — |
| Historial | Ítem de `Menu` | disabled con tooltip "Todavía no hay sesiones anteriores" (F3-69), normal | Clic | Ver [[Spec - Resultados, historial y exportación]] (F7-25) | — |
| Borrar resultados de esta pregunta | Ítem de `Menu` en `danger` | normal, hover, focus, disabled (la pregunta no tiene respuestas en esta sesión) | Clic | Abre P3.4 | — |
| Desactivar respuestas | `Toggle` en `danger` | on, off | Cambiar | `respondingOpen=false` (R3.7, F3-58) y aparece el chip | — |
| Atajos de teclado | Ítem de `Menu` | normal, hover, focus | Clic | Abre P3.7 | ? |

#### P3.4 — Diálogo "Borrar resultados de esta pregunta"

`ConfirmDialog` de 440 px. Título "¿Borrar los resultados de esta pregunta?". Texto: "Se borran las respuestas de esta sesión para «{título}». Quienes ya respondieron podrán volver a hacerlo." Dos tarjetas de resumen en `surface-sunken`: "Respuestas: N" y "Reacciones: M". Botones "Cancelar" (ghost) y "Borrar" (destructive, cargando mientras responde). Esc cancela. Error: `Toast` "No se pudieron borrar los resultados. Vuelve a intentarlo" y el diálogo queda abierto. El borrado por sesión completa o de todo lo histórico está en la Fase 7 (F7-28).

#### P3.5 — Pantalla en blanco (B)

Componente nuevo: `BlankScreen` (capa a pantalla completa con su fade de `motion.duration.layout`, F3-53; no hay otra capa así en el catálogo). Fondo negro, o el fondo del tema si el tema es oscuro. En el centro, en 14 px `fg-muted` al 40 % de opacidad: "Presiona B para volver". Arriba a la derecha, `IconButton` ghost × con `aria-label` "Volver a la presentación". Mientras está activa no se muestra la barra aunque se mueva el mouse; B, × o Esc la quitan. Los participantes no ven ningún cambio.

#### P3.6 — Instrucciones a pantalla completa (I)

`Dialog` a pantalla completa sobre el fondo del tema: "Entra en tribu.app/join" (32 px), el código en `font-mono` 72 px, el QR a ≈ 50 % del alto disponible y "O escanea el código QR" (20 px). × arriba a la derecha. I, Esc o × lo cierran. Si el código venció, en su lugar dice "El código venció" con el botón "Renovar" (F1-22) y el QR sigue funcionando (P-19).

#### P3.7 — Modal de atajos (?)

`Dialog` de 880 px máx. con título "Atajos de teclado" y ×. Columnas generadas desde el mapa de comandos (F3-13), cada fila con `Kbd` + descripción:

| Presentar | Participación | Cuenta regresiva |
|---|---|---|
| → Siguiente slide | C Cerrar o reabrir la pregunta | 1–5 De 1 a 5 minutos |
| ← Slide anterior | H Ocultar o mostrar respuestas | 8 30 segundos |
| P Entrar o salir | L Mostrar el código | 9 10 segundos |
| Esc Salir | I Instrucciones y QR | 0 Cancelar |
| F Pantalla completa | T Respuestas de ejemplo | |
| B Pantalla en blanco | E Comentarios en pantalla | |
| ? Esta ayuda | | |

La columna de preguntas de la audiencia aparece cuando la Fase 6 registra sus atajos. En pantallas < 880 px las columnas se apilan. ?, Esc o × lo cierran.

#### P3.8 — Diálogo "Compartir con participantes" (R3.10)

Se abre desde la barra superior del editor. `Dialog` de 520 px con scroll interno.

| Sección | Controles (componente del DS) | Estados | Resultado esperado |
|---|---|---|---|
| Link de participación | `Input` de solo lectura con la URL (el link copiado lleva `?source=link`, P-105) + `Button` dark "Copiar" + `Button` ghost "Personalizar" | Copiar: normal, cargando; Personalizar abre la edición en línea del slug con "Guardar" y "Cancelar" | Copiar → `Toast` "Link copiado"; slug inválido → "Usa de 3 a 40 caracteres: minúsculas, números o guiones" (sin petición); 409 → "Ese link ya está en uso" |
| Código QR | Vista previa de 160 px + `Button` ghost "Descargar PNG" | normal, cargando | Descarga `tribu-{presentationKey}-qr.png`; el QR apunta a `/v/{voteKey}?source=qr` (P-105) |
| Código de acceso | Texto "El código 7755 5238 vence el {fecha y hora}" + `Select` de plazo (1, 2, 7 o 30 días, P-19) + `Button` secondary sm "Extender" | normal, cargando; vencido: "El código venció" + "Renovar" | Extender suma el plazo elegido (F1-76) y actualiza la fecha |
| Permitir participación | `Toggle` + ayuda "Cualquiera con el link, el código o el QR puede unirse" | on, off | Off → F3-60 |
| Insertar en una web | `Button` ghost "Copiar código" | normal | `Toast` "Código copiado"; el código embebido usa `?source=embed` (P-105) |
| Acceso a los resultados | `Select` "Público" / "Privado" con `PaidFeatureBadge` en Privado + "Copiar link" | normal, disabled | Privado sin el entitlement → `UpgradeDialog` (F3-62) |

Estados: cargando con `Skeleton` de cada sección; error al guardar con mensaje inline en la sección; sin permiso (share sin `PRESENT`): el diálogo se abre en solo lectura con "Solo quien presenta puede cambiar esto".

#### P3.9 — Participante durante la presentación (`ParticipantStage`)

**Mapa de zonas** (celular, 375 px de referencia; en escritorio, columna de 480 px centrada)

| Zona | Posición y tamaño | Contenido |
|---|---|---|
| Arriba | `ProgressBar` de 4 px pegada al borde; barra de 56 px con el logo centrado y el menú (☰) a la derecha | Progreso de la presentación |
| Avisos | Debajo de la barra, ancho completo | `ConnectionBanner`, el aviso de respuestas en pausa y el de presentador ausente (P-106, R1.13) (componente nuevo: `InlineNotice`, aviso informativo dentro del contenido que no es un `Toast` ni el banner de conexión) |
| Cuenta regresiva | Arriba a la derecha del contenido | `CountdownRing` variante compacta de 40 px con mm:ss |
| Centro | Columna con márgenes de 24 px | El formulario del tipo de slide (Fases 2, 4, 5 y 6) o uno de los estados de abajo |
| Flotante | Abajo a la derecha, a 16 px de los bordes | Botón de reacciones de 52 px (solo con al menos una reacción habilitada) |
| Pie | Debajo del contenido | "Compartir código" y "Crea tu propia presentación" (F3-72) |

**Controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Menú (☰) | Barra superior | `IconButton` + `Menu` | normal, focus, abierto | Tocar | Ofrece "Idioma" (F3-64) | — |
| Reacciones | Flotante | Componente nuevo: `ReactionPicker` (botón flotante que envía directo con una sola reacción o abre un popover con las habilitadas; el catálogo no tiene uno) | normal, pressed (opacidad 0,6, P-28), disabled 1 s después de un 429 | Tocar | Con una reacción habilitada, la envía; con más, abre el popover y tocar una la envía y lo cierra | — |
| Compartir código | Pie | `Button` ghost sm | normal, focus | Tocar | `Sheet` con el QR y el código, para mostrárselo a otra persona | — |
| Enviar (del formulario) | Centro | `Button` primary lg | disabled también con respuestas en pausa | — | Ver la fase de cada tipo | — |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Slide de contenido o de instrucciones | Título de la slide | "Mira la pantalla" |
| Esperando | Ilustración propia + texto con `FadeInText` | "Esperando la próxima pregunta" |
| Ya respondiste | `SubmitConfirmation` | "Ya respondiste" |
| Pregunta cerrada | Texto con ícono | "Se cerraron las respuestas" |
| Respuestas en pausa (`RESPONDING_OFF`) | `InlineNotice` arriba del título; las opciones se ven y "Enviar" está deshabilitado | "El presentador pausó las respuestas" / "Espera a que las vuelva a abrir" |
| Presentador ausente (P-106) | `InlineNotice` informativo arriba del título, a los 10 s de ausencia; el formulario sigue habilitado; se va solo al volver el presentador | "El presentador no está en este momento" / "Tus respuestas igual se guardan" |
| Participación cerrada | `EmptyState` | "La participación está cerrada" |
| Terminada | P3.12: `EmptyState` con "Ver los resultados" y la hoja de calificación (P-128); el botón de reacciones desaparece | "Esta presentación ya terminó" / "Gracias por participar" + "Ver los resultados" + "Crea tu propia presentación" |
| Sin red | `ConnectionBanner`; al volver, snapshot (F3-35) | "Reconectando…" |
| Cargando | `Skeleton` del contenido mientras llega el snapshot | — |
| Sin permiso / límite del plan | No aplica (P-4); token inválido → P1.2 | — |

#### P3.10 — Terminar y pantalla de fin

- **Confirmación** (P-107): "Terminar" (botón Siguiente en la última slide, o "Terminar" del lobby) abre un `Dialog`: "¿Terminar la presentación?" / "Las personas conectadas verán que terminó y ya no podrán responder." con "Cancelar" (ghost) y "Terminar" (destructive). Enter confirma, Esc cancela.
- **Presentador**: la vista muestra, centrado, "La presentación terminó", un resumen "N participantes · M respuestas" (con `OdometerNumber`) y dos botones: "Ver resultados" (primary, lleva a los resultados de la Fase 7) y "Volver al editor" (secondary). Esc vuelve al editor.
- **Participante**: estado "Terminada" de P3.9, detallado en P3.12.
- **Al volver al editor** con resultados en la sesión ("Volver al editor", Salir o Esc), el editor muestra el banner "Ver resultados" / "Borrar resultados" de la [[Spec - Editor y opción múltiple en vivo|Fase 2]] (P-111); esta spec no lo dibuja.

#### P3.11 — Panel "Vista del participante" (P-109)

**Mapa de zonas**: ver la fila "Panel del participante" de P3.1. Dos tamaños predefinidos: **normal** (panel de 400 px, la slide ocupa el resto) y **ampliado** (panel al 60 % del ancho útil, la slide se achica al 40 %). Arrastrar el borde izquierdo fija cualquier ancho entre 320 px y 60 %. El ancho se anima con grid-template-columns `motion.duration.layout` `standard`.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Ampliar / Achicar | Encabezado del panel | `IconButton` ghost sm, tooltip "Ampliar vista del participante" / "Ampliar la slide" | normal, hover, focus, seleccionado (ampliado) | Clic | Alterna entre normal y ampliado | — |
| Borde arrastrable | Borde izquierdo del panel, zona de 8 px | Componente nuevo: `ResizeHandle` (separador con `role=separator`, `aria-valuenow` y flechas; el catálogo no tiene uno) | normal, hover (cursor `col-resize` y línea `primary`), focus, arrastrando | Arrastrar o ←/→ con foco (±16 px) | Cambia el ancho entre 320 px y 60 % | ←/→ con foco |
| Cerrar | Encabezado del panel | `IconButton` ghost sm (×) | normal, hover, focus | Clic | Cierra el panel y la slide recupera el ancho | — |
| Vista del celular | Cuerpo del panel | iframe `/v/{voteKey}?preview=1` | cargando (`Skeleton`), normal, error | — | Sigue la slide actual como un participante, sin crear participante ni sumar al contador; se puede votar de prueba con respuestas que no se guardan (R3.4) | — |

**Estados**: cargando (`Skeleton` del celular); error al cargar ("No se pudo cargar la vista del participante" + "Reintentar"); ancho < 1024 px (el panel se cierra solo y aparece el `Toast` "La ventana es muy angosta para el panel"). En el modo "En otra ventana" no hay panel: la ventana se amplía o se achica con los controles del sistema.

#### P3.12 — Fin en el celular: calificación y "Ver los resultados" (P-128)

**Mapa de zonas** (celular): `ParticipantShell` sin barra de progreso. Centro: ilustración propia, "Esta presentación ya terminó" (24 px), "Gracias por participar" (16 px, `fg-muted`), "Ver los resultados" (`Button` primary lg, ancho completo) y "Crea tu propia presentación" (`Button` ghost). Hoja inferior: calificación.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Hoja de calificación | `Sheet` inferior, aparece 1 s después de entrar al estado | `Sheet` con título "¿Qué te pareció la presentación?" y ayuda "Tu calificación le sirve a quien presentó" | abierta, enviando, enviada | — | Se abre una sola vez por participante y sesión | Esc cierra |
| Estrellas | Centro de la hoja | Componente nuevo: `StarRating` (5 estrellas tocables de 44 px, `role=radiogroup`; el catálogo no tiene un control de calificación) | normal, hover, focus, seleccionado (relleno `warning`), disabled (enviando) | Tocar una estrella | `PUT /api/v/:voteKey/rating` con 1 a 5; la hoja muestra "¡Gracias por tu opinión!" y se cierra a los 1,5 s | Flechas y Enter |
| Ahora no | Pie de la hoja | `Button` ghost | normal, focus | Tocar | Cierra la hoja sin calificar; no vuelve a aparecer | — |
| Ver los resultados | Centro | `Button` primary lg | normal, cargando; oculto si el acceso a los resultados es "Privado" (P3.8) o si todas las preguntas tienen respuestas privadas | Tocar | Abre `/v/{voteKey}/results`: los resultados finales de cada pregunta, en solo lectura, en el orden de la presentación, sin las slides con respuestas privadas y sin nicknames si "Mostrar nombres" está apagado (R3.9) | — |

**Estados**: error al calificar (`Toast` "No se pudo enviar tu calificación. Vuelve a intentarlo", la hoja queda abierta); sin red (`ConnectionBanner`; las estrellas quedan deshabilitadas); token vencido (no se muestra la hoja ni "Ver los resultados", solo el `EmptyState`). El presentador ve el promedio y la cantidad de calificaciones en Resultados ([[Spec - Resultados, historial y exportación|Fase 7]]).

#### Sincronía presentador ↔ participante

| Acción | Lado | Qué ve el otro lado | Latencia esperada (p95, 200 participantes) | Referencia medida |
|---|---|---|---|---|
| Avanzar o retroceder | Presentador | La slide nueva | < 1 s (F3-07) | 0,35 s |
| Responder | Participante | Gráfico y "N de M respondieron" en el mismo frame | < 1 s | 1,1–1,2 s |
| Reaccionar | Participante | Burbuja en la pantalla | < 1 s | No se ve en pantalla |
| Cerrar o reabrir la pregunta (C) | Presentador | "Se cerraron las respuestas" o el formulario | < 1 s | Sin dato |
| Desactivar o reactivar respuestas | Presentador | Aviso de pausa y "Enviar" deshabilitado, o se van | < 1 s | ≈ 2,5 s al reabrir |
| Iniciar o cancelar la cuenta regresiva | Presentador | Contador con el mismo `endsAt` (desfase de lo mostrado ≤ 1 s), o desaparece | < 1 s | No llega al celular |
| Fin de la cuenta | Servidor | "Se cerraron las respuestas" | < 1 s después de `endsAt` | No cierra |
| Borrar resultados de la pregunta | Presentador | Vuelve el formulario a quien había respondido | < 1 s | < 2 s |
| Terminar | Presentador | "Esta presentación ya terminó" | < 1 s | — |
| Mostrar respuestas (modo "Al hacer clic") | Presentador | Nada en el celular; la pantalla revela el gráfico | — | — |
| Salir de la vista o perder la conexión | Presentador | A los 10 s, el aviso de presentador ausente (R1.13); se va al volver en < 1 s | 10 s ± 1 s | Nada |
| Ocultar respuestas, pantalla en blanco, ejemplos | Presentador | Nada | — | Nada |
| Calificar | Participante | Nada en vivo; el promedio aparece en Resultados | — | — |

### Reglas que fijan estos criterios

- **R3.1**: Solo el dueño (y, con la Fase 9, quien tenga `PRESENT`) controla la sesión.
- **R3.2**: Al cambiar de slide se cancela la cuenta regresiva activa. Una pregunta ya cerrada en esta sesión sigue cerrada al volver a ella, salvo "Reabrir respuestas".
- **R3.3**: Cuenta regresiva de 5 a 600 s. Su fin lo decide el servidor (`endsAt`). Valores fijos (10, 30, 60, 120, 180, 240 y 300 s) y "Personalizado" en pasos de 5 s (P-108); la API acepta cualquier entero de 5 a 600.
- **R3.4**: Las respuestas de ejemplo nunca se guardan.
- **R3.5**: Reacciones: máximo 3 por segundo por participante. En pantalla hay como máximo 20 burbujas a la vez.
- **R3.6**: `allowResponseChange` viene apagado (decisión F3.8). La migración deja `false` por defecto en las presentaciones existentes.
- **R3.7**: Dos controles distintos: **cerrar la pregunta** (C, por pregunta: `POST …/close` y `…/reopen`, eventos `question.closed` / `question.reopened`) y **"Desactivar respuestas"** en Herramientas de sesión (toggle de sesión `respondingOpen`; apagado → toda respuesta da 409 `RESPONDING_OFF` "El presentador pausó las respuestas").
- **R3.8**: Todo 402 lleva `code='UPGRADE_REQUIRED'`, `feature` y `requiredPlan`.
- **R3.9**: Con "Mostrar nombres" apagado, la API pública de pantalla devuelve `nickname=null` en ranking, Q&A y respuestas abiertas; la UI muestra "Jugador N" o "Anónimo".
- **R3.10**: Diálogo "Compartir con participantes": link con Copiar, QR descargable en PNG, código con su vencimiento (P-19) y "Extender", toggle "Permitir participación", link personalizado `/v/{slug}` (P-26), código para embeber y nivel de acceso del link de resultados (Público o Privado; Privado requiere `presentation.private`). Los links que entrega llevan su canal de unión (P-105, R1.14): `link`, `qr` o `embed`.
- **R3.11** (P-109): La vista del participante se abre "En otra ventana" o "En un panel", a elección; el último modo se guarda en `localStorage` (`tribu.presenter.participantView`, con try/catch; sin storage, "En otra ventana"). Ninguno de los dos crea participante ni suma al contador. El panel admite ampliar la vista del participante o la slide, y nunca se proyecta en la "Vista del presentador".
- **R3.12** (P-110): Cada slide con pregunta tiene `responsesVisibility` ∈ `LIVE`, `ON_CLICK` (por defecto), `PRIVATE`, definido en la Fase 2. `LIVE`: el canal público recibe `results.updated`. `ON_CLICK`: el canal público recibe solo `response.count` hasta `RevealResults`, que publica `results.revealed`; revelar dura toda la sesión (volver a la slide la muestra revelada). `PRIVATE`: el canal público nunca recibe resultados y `RevealResults` da 409 `RESULTS_PRIVATE`; el canal del host sí los recibe. "Ocultar respuestas" (H) se aplica encima de cualquier modo. Las preguntas de quiz no usan este campo: revelan solas al terminar el tiempo (P-124, Fase 4).
- **R3.13** (P-128): **Calificación.** Un participante califica de 1 a 5 estrellas una sesión `ENDED`, con su token vigente. Una sola por participante y sesión: volver a enviar reemplaza. Es opcional y no aparece en el canal en vivo. Se muestra solo agregada y se acepta hasta 1 h después de terminar (confirmado, P-175; detalle en la Fase 7, F7.9).


### Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional.

#### F3.1 — Navegación

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-01 | Una sesión en LOBBY | El presentador avanza | Pasa a `LIVE`, se muestra la primera slide no oculta y el participante la ve | I, E | `navigation.int › primer avance` |
| F3-02 | Las slides 1, 2 (oculta) y 3 | Se avanza desde la 1 | Va a la 3; el participante nunca recibe la 2 | U, E | `live-session.spec › saltea ocultas` |
| F3-03 | La última slide | Se mira la barra y se toca el botón | El botón dice "Terminar"; al tocarlo se abre la confirmación (P-107) y, al confirmar, la sesión pasa a `ENDED` | E | `navigation.e2e › terminar` |
| F3-04 | La primera slide | Se toca ← | No hace nada (el botón está deshabilitado) | E | `navigation.e2e › primera` |
| F3-05 | Un usuario sin share de la presentación, o con share sin `PRESENT` | Llama a `go-to` | Sin share → 404 `NOT_FOUND`; con share sin `PRESENT` → 403 `FORBIDDEN` (matriz de la F9) | I | `navigation.int › permiso` |
| F3-06 | `go-to` con una slide de otra presentación | Se llama | 400 | I | `navigation.int › slide ajena` |
| F3-07 | 200 participantes conectados | El presentador avanza | El 95 % ve la nueva slide en < 1 s | NF | `load › slide-fanout-200` |
| F3-08 | Volver a una pregunta que ya se había cerrado | Se navega | Sigue cerrada, con "Reabrir respuestas" disponible (R3.2) | I | `navigation.int › vuelve cerrada` |
| F3-09 | `slide.changed` | Llega al participante | Trae la vista pública de la slide sin datos privados (ni `correct` ni configuración interna) | I | `public-slide-view.int` |

#### F3.2 y F3.3 — Barra y atajos

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-10 | La vista de presentación | El mouse no se mueve durante 3 s | Se ocultan los botones de arriba y la barra central; Anterior, Siguiente, el panel de unión, la tarjeta de estado, los chips y la barra de progreso siguen visibles. Al mover el mouse, vuelven | E | `presenter-bar.e2e` |
| F3-11 | Cada atajo de la tabla F3.3 | Se presiona | Ejecuta el `PresenterCommand` correspondiente (mapa completo) | U | `command-bus.spec › atajos` |
| F3-12 | El foco en un input (por ejemplo, la respuesta de ejemplo) | Se presiona una letra | No se dispara el atajo | U | `use-hotkeys.spec › ignora inputs` |
| F3-13 | "?" o el botón Atajos | Se abre | El modal lista exactamente los atajos registrados (se genera del mapa, no está escrito a mano) | U, E | `shortcuts-modal.spec` |
| F3-14 | "B" | Se presiona | Pantalla en blanco en la vista del presentador con "Presiona B para volver" y una × (P3.5); mover el mouse no muestra la barra. Los participantes no cambian. B, × o Esc la vuelven a mostrar | E | `blank.e2e` |
| F3-15 | "F" | Se presiona | Pide la API de pantalla completa; si el navegador la rechaza, no rompe nada | E | `fullscreen.e2e` |

#### F3.4 — Cuenta regresiva

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-16 | Una pregunta aceptando respuestas | Se presiona "9" | Cuenta de 10 s: el anillo se ve en la pantalla y el contador en el celular, con el mismo `endsAt` | I, E | `countdown.int › iniciar` |
| F3-17 | Una cuenta en curso | Llega a 0 | El job cierra la pregunta, se publica `question.closed` y el celular muestra "Se cerraron las respuestas" | I (FakeClock + job) | `countdown.int › cierra` |
| F3-18 | Una cuenta en curso | El presentador cierra la pestaña | La pregunta se cierra igual a tiempo | I | `countdown.int › sin presentador` |
| F3-19 | Una respuesta que llega 1 ms después del cierre | Se procesa | 409 `QUESTION_NOT_ACCEPTING` | I | `countdown.int › tardía` |
| F3-20 | Una cuenta en curso | Se presiona "0" | Se cancela el job y la pregunta sigue abierta | I | `countdown.int › cancelar` |
| F3-21 | Una cuenta en curso | Se cambia de slide | Se cancela (R3.2) | I | `countdown.int › cambio de slide` |
| F3-22 | Un job `close-question` que corre dos veces | Corre | El cierre es idempotente: un solo `question.closed` | C, I | `job-scheduler.contract › una vez`, `close-question.int` |
| F3-23 | `countdown` con 4 s o 601 s | Se envía | 400 | U | `contracts › CountdownRequest` |
| F3-24 | Los adapters pg-boss e in-memory de `JobScheduler` | Corre la suite de contrato | Pasan: corre una vez, se cancela y se reintenta si falla | C | `job-scheduler.contract` |

#### F3.5 y F3.6a — Instrucciones y respuestas de ejemplo

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-25 | Una slide con instrucciones tipo QR | Se presenta | Panel lateral con QR y código; con tipo Barra, barra inferior | E | `join-instructions.e2e` |
| F3-26 | "I" | Se presiona | QR y código a pantalla completa; "I" o Esc lo cierra | E | `join-instructions.e2e › fullscreen` |
| F3-27 | "T" (ejemplo activado) | Se mira la slide | Datos ficticios estables con la marca "Ejemplo" | U, E | `sample-results.spec › determinista` |
| F3-28 | Ejemplo activado con votos reales llegando | Se vota | Los votos reales se guardan. Al apagar el ejemplo se ven los reales; el ejemplo nunca entra en la base (R3.4) | I | `sample-results.int › no persiste` |

#### F3.6b — Controles de sesión

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-29 | "H" (ocultar respuestas) | Se activa | El canal público deja de recibir `results.updated`; el host los sigue recibiendo | I | `controls.int › ocultar` |
| F3-30 | Una pregunta aceptando respuestas | Se presiona "C" y después "C" de nuevo | `POST …/close` la pasa a `CLOSED` y publica `question.closed` (el celular muestra "Se cerraron las respuestas"); `POST …/reopen` la reabre y publica `question.reopened` (el celular vuelve al formulario) | I, E | `controls.int › cerrar y reabrir` |
| F3-31 | Herramientas → Borrar resultados de esta pregunta | Se confirma en el diálogo P3.4 | Se borran los de esta sesión y pregunta; las barras vuelven a 0 en todas las pantallas y quienes habían respondido vuelven a ver el formulario sin recargar (p95 < 1 s) | I, E | `controls.int › borrar en vivo` |
| F3-32 | Vista del participante → "En otra ventana" | Se abre | Abre `/v/{voteKey}?preview=1` en una ventana aparte de 420 × 820, sin crear un participante ni sumar al contador; la ventana se puede maximizar (P-109) | E | `preview.e2e` |

#### F3.7 — Participante tardío y reconexión

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-33 | Una sesión en la slide 4 | Entra un participante nuevo | Ve la slide 4 | E | `late-join.e2e` |
| F3-34 | Un participante que ya respondió la slide actual | Recarga | Ve "Ya respondiste" y no el formulario | I, E | `snapshot.int › ya respondí` |
| F3-35 | Un participante sin red mientras cambian 2 slides | Vuelve | Muestra la slide actual (snapshot), sin pasar por las intermedias | E | `reconnect.e2e` |
| F3-36 | Una sesión ENDED | Un participante con la página abierta | Ve "Esta presentación ya terminó" | E | `ended.e2e` |

#### F3.8 — Interactividad

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-37 | `allowResponseChange` apagado (default) | Un participante responde dos veces la misma pregunta | La segunda da 409 `RESPONSE_LOCKED` y el celular muestra "Ya respondiste" | I | `interactivity.int › bloquea cambio` |
| F3-38 | `allowResponseChange` activo | Responde dos veces | Se reemplaza (F2-37) | I | `interactivity.int › permite cambio` |
| F3-39 | Reacciones habilitadas: 👍 y ❤️ | El participante abre el botón flotante | Ve solo esas dos; una reacción no habilitada enviada por API da 400 | E, I | `reactions.int › habilitadas` |
| F3-40 | 20 participantes que mandan en total 50 reacciones en 1 s (dentro de R3.5) | Llegan | En pantalla, como máximo 20 burbujas simultáneas; `reactionCount` suma 50; se publica `reaction.sent`; no se crean respuestas | I, E | `reactions.int › agrupa` |
| F3-41 | Un participante que manda 4 reacciones en 1 s | La cuarta | 429 (R3.5) | I | `reactions.int › rate limit` |
| F3-42 | "Pedir nombre" activo con el entitlement | Un participante intenta entrar sin nombre | No se le propone uno aleatorio y no puede entrar sin escribirlo | E | `require-names.e2e` |
| F3-43 | "Pedir nombre" sin el entitlement `live.participant_names_required` | Se intenta activar | 402 `UPGRADE_REQUIRED` con `feature` y `requiredPlan` (R3.8) y el paywall | I | `interactivity.int › entitlement` |
| F3-44 | "Mostrar nombres" apagado | Se mira la pantalla grande | No aparece ningún nickname: la API devuelve `nickname=null` también en ranking, Q&A y abiertas ("Jugador N", "Anónimo"); el host los sigue viendo en los resultados (R3.9) | I, E | `show-names.e2e` |

#### F3.9 — Notas del orador

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-45 | Notas escritas en el asa del editor | Se recarga | Persisten (guardado automático) | I | `speaker-notes.int` |
| F3-46 | "Vista del presentador" | Se abre en otra ventana | Muestra la slide actual, la siguiente, las notas y el reloj; avanzar desde cualquiera de las dos ventanas sincroniza ambas | E | `presenter-view.e2e` |
| F3-47 | La vista del participante y el canal público | Se inspeccionan | Nunca incluyen las notas | I | `public-slide-view.int › sin notas` |


#### Motion y comportamiento visual

Valores de [[Sistema de diseño y biblioteca de componentes]]: las tolerancias son ±10 % salvo que se indique otra cosa. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-48 | Un cambio de slide en la presentación | Se avanza | Crossfade de 250 ms `standard` en `SlideCanvas`; en el celular, fade `base` y la barra de progreso superior avanza en 500 ms | E | `present.motion.e2e › slide` |
| F3-49 | Una slide sin instrucciones de unión | Se pasa desde una que las tenía | El panel QR se colapsa con grid-template-columns 250 ms `standard` y translateX 100 %; al volver, se expande igual | E | `present.motion.e2e › panel qr` |
| F3-50 | La `PresenterBar` | No hay movimiento durante 3 s, o se mueve el mouse | Se oculta o aparece con fade 150 ms | E | `presenter-bar.motion.e2e` |
| F3-51 | Una cuenta regresiva | Corre | `CountdownRing` avanza lineal según `endsAt`; a los 5 s o menos pasa a `warning` (`motion.duration.base`); en 0 hay un pop del ícono de cierre con `bounce` | E | `countdown.motion.e2e` |
| F3-52 | Reacciones entrantes | Llegan | `ReactionBurst`: cada burbuja sube 120 px y se desvanece en 2 s con deriva horizontal; nunca más de 20 en pantalla | E | `reactions.motion.e2e` |
| F3-53 | Pantalla en blanco (B) | Se activa o desactiva | Fade a negro (o al fondo del tema) en `motion.duration.layout` (250 ms) | E | `blank.motion.e2e` |
| F3-54 | El modal de atajos o la pantalla completa de QR (I) | Se abre | Es un `Dialog`: overlay 200 ms `decelerate`, panel scale 0,97→1 en 180 ms (120 ms al cerrar) | E | `dialog.motion.e2e` |


#### F3.10 — Correcciones y cobertura de la revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-55 | Una slide sin pregunta (texto o Instrucciones) | Se presiona "9" | No inicia cuenta; 409 `QUESTION_NOT_ACCEPTING` y el control aparece deshabilitado | I, E | `countdown.int › sin pregunta` |
| F3-56 | Una pregunta `CLOSED` | Se inicia una cuenta regresiva | La pregunta se reabre y arranca la cuenta (un solo `question.reopened`) | I | `countdown.int › sobre cerrada` |
| F3-57 | Una cuenta de 60 s en curso | Se presiona "9" | Se cancela el job anterior y arranca una de 10 s con un `endsAt` nuevo | I | `countdown.int › reemplazo` |
| F3-58 | "Desactivar respuestas" activado | Un participante mira la pregunta o intenta responder | Ve arriba del título "El presentador pausó las respuestas", las opciones visibles y "Enviar" deshabilitado; si la respuesta llega igual por API, 409 `RESPONDING_OFF` (R3.7). Al reactivar, el aviso se va y "Enviar" se habilita sin recargar | I, E | `controls.int › responding off` |
| F3-59 | Una sesión | Se abre "Compartir con participantes" | Muestra link con Copiar (toast "Link copiado"), QR con "Descargar PNG", código con su vencimiento y "Extender", link personalizado, código para embeber y nivel de acceso de resultados (R3.10) | E | `share-dialog.e2e` |
| F3-60 | "Permitir participación" apagado | Alguien intenta unirse o responder | 409 `PARTICIPATION_DISABLED` y "La participación está cerrada" | I, E | `share.int › participación cerrada` |
| F3-61 | Un slug libre de 3 a 40 caracteres `[a-z0-9-]` | Se guarda el link personalizado | `/v/{slug}` une a la sesión activa; un slug ya usado → 409 `SLUG_TAKEN` "Ese link ya está en uso" (P-26) | U, I | `share.int › slug` |
| F3-62 | Free sin `presentation.private` | Elige "Privado" para el link de resultados | 402 `UPGRADE_REQUIRED`; con el plan, el link de resultados exige sesión con acceso a la presentación | I | `share.int › privado` |
| F3-63 | El botón Presentar | Se abre su chevron | Ofrece "Presentar" y "Vista del presentador" | E | `present.e2e › chevron` |
| F3-64 | El panel de la presentación | Se elige el idioma del participante: `participantLocale: 'auto' \| Locale`, por defecto el idioma efectivo del presentador al crear | Con un idioma fijo, toda la UI del participante de esa presentación sale en ese idioma, independiente del navegador; con "Automático (idioma de cada participante)", cada uno la ve en el suyo; el participante puede cambiarlo desde su menú (I18N-29 a I18N-33) | I, E | `participant-locale.e2e` |
| F3-65 | El botón de cuenta regresiva de la barra | Se abre | Menú con 10 s, 30 s, 1–5 min (iguales a los atajos), "Personalizado…" (P-108) y Cancelar | E | `countdown.e2e › menú` |
| F3-66 | El panel QR abierto | Se toca × | Se cierra el panel y la slide recupera el ancho | E | `join-panel.e2e › cerrar` |
| F3-67 | Una slide con el toggle de instrucciones apagado | Se presenta | No aparece ni panel ni barra de unión | E | `join-panel.e2e › apagado` |
| F3-68 | Una presentación de N slides | Se presenta | Una barra de progreso inferior avanza a (índice+1)/N con `motion.duration.layout` | E | `present.e2e › progreso` |
| F3-69 | Una presentación con una sola sesión | Se abren Herramientas de sesión | "Historial" está deshabilitado con tooltip "Todavía no hay sesiones anteriores" | E | `session-tools.e2e › historial` |
| F3-70 | Herramientas de sesión | Se toca "Abrir link de participación" | Abre `/v/{voteKey}` en una pestaña nueva | E | `session-tools.e2e › link` |
| F3-71 | Una slide "Instrucciones" (P-26) | Se presenta | Muestra a pantalla completa "Entra en tribu.app/join", el código y el QR; no acepta respuestas | I, E | `instructions-slide.e2e` |
| F3-72 | El celular del participante | Mira el pie | Ve "Compartir código" (abre el QR) y "Crea tu propia presentación" (lleva al registro) | E | `participant.e2e › pie` |
| F3-73 | El modal de atajos | Se presiona "?" | Se abre y lista todos los atajos de F3.3 | E | `shortcuts.e2e › ayuda` |


#### F3.11 — Pantallas en detalle (relevamiento 27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-74 | La barra central visible | El puntero está sobre ella, hay un menú o diálogo abierto o el foco del teclado está dentro, y pasan 3 s | La barra no se oculta; se oculta 3 s después de que se den las tres condiciones contrarias. Tab desde la página la muestra | E | `presenter-bar.e2e › no se oculta en uso` |
| F3-75 | Un menú, popover o diálogo abierto en la vista de presentación | Se presiona Esc | Se cierra solo ese elemento y el foco vuelve a su disparador; un segundo Esc sale de la presentación (la referencia sale con el primero) | E | `hotkeys.e2e › esc en capas` |
| F3-76 | La pantalla en blanco activa | Se presiona Esc | Se quita la pantalla en blanco y la presentación sigue abierta | E | `blank.e2e › esc` |
| F3-77 | Un botón de la barra con atajo | Se deja el puntero 400 ms encima o se enfoca con Tab | Aparece el tooltip con el nombre y el atajo en `Kbd` (por ejemplo, "Ocultar respuestas H") | E | `presenter-bar.e2e › tooltips` |
| F3-78 | Una presentación con una slide común, una de inicio de quiz y la última | Se recorren | El botón Siguiente es un `IconButton` circular en la común y una píldora con texto ("Empezar quiz", "Terminar") en las otras; el cambio de forma es un fade `fast` | E | `navigation.e2e › forma de siguiente` |
| F3-79 | El panel de unión | Se hace clic en la tarjeta | Se copia `/v/{voteKey}?source=link` (P-105) al portapapeles y aparece el `Toast` "Link copiado" | E | `join-panel.e2e › copiar` |
| F3-80 | Una slide con panel de unión | Se toca "Instrucciones de unión" en la barra | El panel se oculta y aparece abajo a la derecha la barra "Entra en tribu.app/join · #### ####" con el chip de participantes; el botón pierde el punto de activo. Al tocarlo otra vez, vuelve el panel. La configuración guardada de la slide no cambia | E | `join-panel.e2e › alternar` |
| F3-81 | Una slide sin instrucciones visibles | Se presiona L | Aparece la barra de unión con el código; L otra vez la oculta | E | `join-panel.e2e › tecla L` |
| F3-82 | Una pregunta con 0 respuestas y 3 unidos | Responden 2 | La tarjeta pasa de "Esperando respuestas" a "2 de 3 respondieron" con `OdometerNumber` y la barra al 67 % en `moderate`, en el mismo frame que el gráfico. En una slide sin pregunta dice "3 unidos" | E | `response-status-card.e2e` |
| F3-83 | "H" activo en una pregunta con respuestas | Se mira la pantalla y llegan respuestas nuevas | Se ve "Respuestas ocultas" bajo el título y el gráfico en su estado vacío, sin números; la tarjeta de estado sigue contando. Al volver a presionar H, el gráfico crece desde 0 con `chart` | E | `hide-responses.e2e › pantalla` |
| F3-84 | El lobby o una slide sin pregunta | Se mira la barra | "Cuenta regresiva" y "Ocultar respuestas" están deshabilitados con el tooltip "Disponible en preguntas"; sus atajos no hacen nada | E | `presenter-bar.e2e › deshabilitados` |
| F3-85 | Una cuenta regresiva activa | Se pasa el puntero por el anillo y se toca la ×; en otra cuenta, se deja llegar a 0 | La × cancela igual que 0. En 0, el anillo muestra el ícono de cierre y se va con fade `fast` a los 2 s | E | `countdown.e2e › anillo` |
| F3-86 | Una cuenta de 30 s iniciada y un celular con el reloj adelantado 5 s | Se comparan pantalla y celular | El celular muestra el contador compacto calculado con `endsAt` y el desfase del servidor; la diferencia entre lo que muestran las dos pantallas es ≤ 1 s. Con 5 s o menos pasa a `warning`; al cancelar, desaparece en < 1 s | E | `countdown.e2e › celular` |
| F3-87 | Respuestas desactivadas | El presentador toca la × del chip "Respuestas desactivadas" | `respondingOpen` vuelve a `true`, el chip desaparece y el toggle del menú queda apagado | E | `controls.e2e › chip responding` |
| F3-88 | Respuestas de ejemplo activas | Se toca la × del chip "Mostrando ejemplos" | Se apagan los ejemplos (igual que T) y se ven los resultados reales | E | `sample-results.e2e › chip` |
| F3-89 | Una pregunta sin respuestas en esta sesión | Se abre Herramientas de sesión | "Borrar resultados de esta pregunta" está deshabilitado. Con respuestas, abre el diálogo con "Respuestas: N" y "Reacciones: M"; Esc o Cancelar no borran nada | E | `clear-results.e2e › diálogo` |
| F3-90 | La última slide | Se toca "Terminar" y después "Cancelar"; otra vez, "Terminar" y se confirma | Con Cancelar la sesión sigue `LIVE`. Al confirmar, la vista muestra "La presentación terminó", "N participantes · M respuestas", "Ver resultados" y "Volver al editor" | E | `navigation.e2e › pantalla de fin` |
| F3-91 | Una sesión que termina | El participante mira su celular | Ve "Esta presentación ya terminó", "Gracias por participar" y "Crea tu propia presentación"; el botón de reacciones ya no está | E | `ended.e2e › participante` |
| F3-92 | Una sola reacción habilitada; después, tres | El participante toca el botón flotante | Con una, la envía al instante con la opacidad de press 0,6; con tres, abre un popover con esas tres y tocar una la envía y lo cierra. Tras un 429, el botón queda deshabilitado 1 s sin mensaje de error | E | `reactions.e2e › botón` |
| F3-93 | Una presentación nueva | Se mira `interactivity.reactions` | Es `["THUMBS_UP"]`: solo 👍 activo (P-27, igual que F6-50) | I | `interactivity.int › default reacciones` |
| F3-94 | 200 participantes conectados | El presentador cierra y reabre la pregunta, desactiva y reactiva las respuestas, inicia una cuenta regresiva y borra los resultados de la pregunta | Para cada evento, el p95 de participantes que ven el cambio está por debajo de 1 s | NF | `load › controls-fanout-200` |
| F3-95 | Una slide de contenido o de instrucciones | El participante la recibe | Ve el título y "Mira la pantalla", sin formulario ni "Enviar" | E | `participant.e2e › contenido` |
| F3-96 | El diálogo "Compartir con participantes" | Se escribe un slug "Mi Link" o de 2 caracteres y se toca Guardar | Se muestra "Usa de 3 a 40 caracteres: minúsculas, números o guiones" sin hacer la petición | U, E | `share-dialog.e2e › slug inválido` |
| F3-97 | El modal de atajos | Se abre en una vista de 1440 px y en una de 800 px | Muestra las columnas Presentar, Participación y Cuenta regresiva con cada tecla en `Kbd`; a 800 px las columnas se apilan; ?, Esc o × lo cierran | E | `shortcuts.e2e › layout` |
| F3-98 | Una vista de presentación de 900 px de ancho | Se presenta una slide con panel de unión | En lugar del panel se muestra la barra de unión, sin tapar la slide | E | `join-panel.e2e › responsive` |
| F3-99 | Un comando de la barra que falla con 5xx | Se toca el control | `Toast` "No se pudo aplicar el cambio. Vuelve a intentarlo" y el control vuelve a su estado anterior | E | `presenter-bar.e2e › error` |


#### F3.12 — Decisiones del 27-nov (P-106 a P-128)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F3-100 | Una pregunta aceptando respuestas | Se abre "Personalizado…", se toca + dos veces y "Iniciar" | El popover arranca en 1:00 (o en el último valor personalizado), muestra 1:10 y `POST …/countdown` va con `seconds: 70`; anillo y celular muestran el mismo `endsAt` (P-108) | E | `countdown.e2e › personalizado` |
| F3-101 | El popover "Personalizado" | Se baja a 0:05, se sube a 10:00 y se escribe "12:00" y se sale del campo | − se deshabilita en 0:05 y + en 10:00; "12:00" se ajusta a 10:00 con la ayuda "Elige entre 0:05 y 10:00" (P-114); Esc cierra sin iniciar ninguna cuenta | U, E | `countdown-custom.spec` |
| F3-102 | La vista de presentación sin preferencia guardada | Se toca la acción principal de "Vista del participante"; después se elige "En un panel" en el chevron, se cierra y se vuelve a tocar la acción principal | La primera vez abre otra ventana; después de elegir el panel, la acción principal abre el panel (el modo se recuerda en el navegador, R3.11, P-109) | E | `participant-view.e2e › modo recordado` |
| F3-103 | Una vista de 1600 × 900 con panel de unión | Se abre la vista del participante "En un panel" | Aparece a la derecha un panel de 400 px con la vista del celular; la slide se achica manteniendo 16:9 y el panel de unión pasa a la variante barra; no se crea participante y el contador no cambia; × cierra y la slide recupera el ancho con `motion.duration.layout` | E | `participant-view.e2e › panel` |
| F3-104 | El panel del participante abierto | Se toca "Ampliar", después "Achicar" y después se arrastra el borde hasta 200 px y hasta el 80 % | Ampliar lleva el panel al 60 % y la slide al resto; Achicar vuelve a 400 px; el arrastre se limita a 320 px y a 60 %; con foco en el borde, ←/→ mueven ±16 px (P-109) | E | `participant-view.e2e › ampliar` |
| F3-105 | El panel del participante abierto | El presentador avanza de slide y vota de prueba en el panel | El panel muestra la slide nueva en < 1 s; el voto de prueba no se guarda ni suma al gráfico real (R3.4) | E | `participant-view.e2e › sincronía` |
| F3-106 | Una vista de 900 px de ancho | Se abre el chevron de "Vista del participante" | "En un panel" está deshabilitado con el tooltip "Necesitas una ventana más ancha"; con el panel abierto, achicar la ventana por debajo de 1024 px lo cierra con el `Toast` "La ventana es muy angosta para el panel" | E | `participant-view.e2e › responsive` |
| F3-107 | Una slide en modo "Al hacer clic" con 3 respuestas | Se mira la pantalla y se presiona → dos veces | Se ve "Respuestas ocultas" con el gráfico vacío y la tarjeta "3 de N respondieron"; Siguiente es la píldora "Mostrar respuestas". El primer → llama a `RevealResults` y el gráfico crece desde 0 con `chart` sin cambiar de slide; el segundo → avanza (P-110, R3.12) | E | `responses-visibility.e2e › al hacer clic` |
| F3-108 | Una slide "Al hacer clic" ya revelada en esta sesión | Se avanza y se vuelve a ella | Sigue revelada y Siguiente vuelve a su forma normal | I, E | `responses-visibility.int › revelado persiste` |
| F3-109 | Una slide en modo "En vivo" | Llegan respuestas | El gráfico crece en el mismo frame que la tarjeta de estado y Siguiente no muestra "Mostrar respuestas" | E | `responses-visibility.e2e › en vivo` |
| F3-110 | Una slide en modo "Privadas" con respuestas | Se mira la pantalla, se presiona H y se llama a `RevealResults` por API | La pantalla dice "Respuestas privadas" y solo cuenta; H está deshabilitado con "Las respuestas de esta slide son privadas"; la API responde 409 `RESULTS_PRIVATE`; el canal público nunca recibe `results.updated` ni `results.revealed`, y el canal del host sí (R3.12) | I, E | `responses-visibility.int › privadas` |
| F3-111 | Una pregunta de quiz | Termina su tiempo | Siguiente nunca muestra "Mostrar respuestas": la revelación es automática (P-124) y el botón pasa a "Ranking" (detalle en la Fase 4) | E | `navigation.e2e › quiz sin mostrar respuestas` |
| F3-112 | Una pregunta en vivo con participantes respondiendo | El presentador sale de la vista con Esc | A los 10 s ± 1 s el celular muestra el `InlineNotice` "El presentador no está en este momento" / "Tus respuestas igual se guardan" arriba del título, con el formulario habilitado; una respuesta da 201; al volver el presentador, el aviso se va en < 1 s (P-106, R1.13) | E | `presenter-presence.e2e › en una pregunta` |
| F3-113 | Una sesión que termina con un participante conectado | El participante mira el celular | Ve "Esta presentación ya terminó", "Gracias por participar", "Ver los resultados" y "Crea tu propia presentación"; 1 s después se abre la hoja "¿Qué te pareció la presentación?" con 5 estrellas y "Ahora no" (P-128) | E | `ended.e2e › calificación` |
| F3-114 | La hoja de calificación abierta | Se tocan 4 estrellas | `PUT /api/v/:voteKey/rating` con `stars: 4` → 200; la hoja muestra "¡Gracias por tu opinión!" y se cierra a los 1,5 s; al recargar, la hoja no vuelve a abrirse (el snapshot trae `ratedAt`) | I, E | `rating.int › calificar` |
| F3-115 | Un participante que ya calificó con 4 | Envía 2 por API; aparte, se envían 0, 6 o 3,5; aparte, se califica una sesión `LIVE` | La calificación pasa a 2 (una por participante y sesión); 0, 6 y 3,5 dan 400 `VALIDATION_ERROR`; la sesión `LIVE` da 409 `SESSION_NOT_ENDED`; un token de otra sesión da 401 (R3.13) | I | `rating.int › reglas` |
| F3-116 | La hoja de calificación abierta | Se toca "Ahora no" | Se cierra sin petición y no vuelve a aparecer en ese navegador | E | `ended.e2e › ahora no` |
| F3-117 | Una presentación con una slide "En vivo", una "Privadas" y una de texto, con acceso a resultados "Público" | El participante toca "Ver los resultados" | Abre `/v/{voteKey}/results` con los resultados finales solo de la slide "En vivo", en solo lectura; sin nicknames si "Mostrar nombres" está apagado (R3.9) | I, E | `participant-results.e2e` |
| F3-118 | Acceso a resultados "Privado" (P3.8) o todas las preguntas con respuestas privadas | Termina la sesión | El celular no muestra "Ver los resultados" y `GET /api/v/:voteKey/results` da 403 `RESULTS_NOT_PUBLIC` | I, E | `participant-results.int › privado` |

## Patrones de diseño usados

- **State**: `PresentationRuntime` modela el estado de la sesión (`LOBBY`, `LIVE`, `ENDED`). `LiveSession.goTo(slideId)` valida la transición, saltea las slides ocultas y emite `SlideChanged`.
- **Command (en el front)**: cada atajo y cada botón de la barra disparan un `PresenterCommand` (`next`, `prev`, `toggleBlank`, `startCountdown(30)`…). Lo resuelve un `commandBus` único, para que teclado, barra y, en el futuro, el control remoto del celular usen la misma lógica.
- **Ports & Adapters, puerto nuevo**: `JobScheduler`, con `schedule(name, runAt, payload, { singletonKey })`, `cancel(singletonKey)` y `handle(name, fn)`. El adapter por defecto es `PgBossJobScheduler`. La suite de contrato verifica que el job corre una sola vez, que se puede cancelar y que se reintenta si falla.
- **Decorator (respuestas de ejemplo)**: `SampleResultsDecorator` envuelve el agregado real y lo reemplaza por datos sintéticos estables (con semilla = questionId) solo en la vista. Nunca toca la persistencia.
- **Reutiliza**: el relay después del commit y `ResultsPublisher` de la Fase 2 (ahora también lee `hideResponses` de la sesión).

## Contratos

```ts
export const GoToSlideRequest = z.object({ slideId: z.string().uuid() })
export const CountdownRequest = z.object({ seconds: z.number().int().min(5).max(600) })
export const ResponsesVisibility = z.enum(['LIVE', 'ON_CLICK', 'PRIVATE'])
export const RatingRequest = z.object({ stars: z.number().int().min(1).max(5) })
export const ParticipantResultsResponse = z.object({ slides: z.array(PublicSlideResults) })
export const SessionControls = z.object({ hideResponses: z.boolean(), blank: z.boolean(), sampleResults: z.boolean(), respondingOpen: z.boolean() })
export const LiveEvents = { ...LiveEventsF2, 'slide.changed': SlideChangedPayload, 'countdown.started': CountdownPayload, 'countdown.cancelled': z.object({}), 'question.closed': QuestionClosedPayload, 'controls.changed': SessionControls }
```

`SlideChangedPayload` incluye la vista pública de la slide (título, opciones y configuración visible). Así el participante no necesita otra petición para mostrarla.

`ResponsesVisibility` vive en la configuración de la pregunta (lo define la Fase 2); esta fase solo lo lee. El snapshot del host suma `resultsRevealed` por pregunta y el del participante, `ratedAt` (null hasta calificar). `ErrorCode` suma `RESULTS_PRIVATE`, `SESSION_NOT_ENDED` y `RESULTS_NOT_PUBLIC`.

## Backend

### Schema (migración `0003_presentation_mode`)

```ts
liveSession += controls jsonb default '{"hideResponses":false,"blank":false,"sampleResults":false,"respondingOpen":true}', countdownEndsAt timestamptz null
presentation += interactivity jsonb default '{"allowResponseChange":false,"reactions":["THUMBS_UP"],"requireNames":false,"showNames":true}', participantLocale varchar(10) not null ('auto' o un Locale, se fija al crear con el idioma efectivo del presentador)
slide += speakerNotes text null
reactionCount: sessionId → liveSession (cascade), slideId → slide, type varchar(12), count int; pk (sessionId, slideId, type)
liveSession += revealedQuestionIds uuid[] default '{}' (preguntas "al hacer clic" ya reveladas en esta sesión, R3.12)
presentationRating: id uuid pk, sessionId → liveSession (cascade), participantId → participant (cascade), stars smallint check (1..5), createdAt, updatedAt; unique (sessionId, participantId)
```

pg-boss crea su propio schema `pgboss` en la misma base.

### Endpoints

| Método | Ruta | Use case |
|---|---|---|
| POST | `/api/live/sessions/:id/go-to` | `GoToSlide` |
| POST | `/api/live/sessions/:id/countdown` · DELETE | `StartCountdown`, `CancelCountdown` |
| PATCH | `/api/live/sessions/:id/controls` | `UpdateSessionControls` |
| POST | `/api/live/sessions/:id/questions/:questionId/close` · `/reopen` | `CloseQuestion`, `ReopenQuestion` |
| PUT | `/api/presentations/:id/join-instructions` | `UpdateJoinInstructions` (panel, barra o apagado) |
| PATCH | `/api/presentations/:id/sharing` | `UpdateSharing` (`participationEnabled`, `slug`, `resultsAccess`; R3.10) |
| POST | `/api/live/sessions/:id/join-code/extend` | `ExtendJoinCode` (P-19) |
| PATCH | `/api/presentations/:id/interactivity` | `UpdateInteractivity` (`requireNames` pasa por `EntitlementPolicy` cuando exista la Fase 8) |
| PUT | `/api/v/:voteKey/rating` | `RatePresentation` (participante; solo con la sesión `ENDED`, R3.13) |
| GET | `/api/v/:voteKey/results` | `GetParticipantResults` (participante; sin slides privadas; 403 si el acceso a resultados es privado) |
| POST | `/api/v/:voteKey/reactions` | `SendReaction` (rate limit de 3 por segundo por participante; incrementa `reactionCount` y publica `reaction.sent` agrupado cada 200 ms) |

### Lógica

- **`GoToSlide`**:
  1. cambia `currentSlideId`;
  2. pone la pregunta nueva en `ACCEPTING`, salvo que ya tenga una respuesta cerrada en esta sesión;
  3. cancela la cuenta regresiva activa;
  4. emite `SlideChanged`.
- **`StartCountdown`**:
  1. guarda `countdownEndsAt`;
  2. programa `close-question` con `singletonKey = sessionId:questionId`;
  3. emite `countdown.started` con `endsAt` (hora del servidor, para que todos los relojes coincidan).
- **`RevealResults`** (de la Fase 2) se amplía: agrega la pregunta a `revealedQuestionIds` y rechaza con 409 `RESULTS_PRIVATE` las preguntas `PRIVATE` (R3.12). `ResultsPublisher` decide qué publicar en el canal público según `responsesVisibility` y `hideResponses`.
- **`RatePresentation`**: valida `ENDED` y el token; hace upsert por `(sessionId, participantId)`; registra el evento de producto `presentation_rated`.
- **El job `close-question`**: llama a `CloseQuestion`, que es idempotente (si ya estaba cerrada, no hace nada).
- **`GetLiveSnapshot`** (de la Fase 1) se amplía: incluye la slide actual, los controles, la cuenta regresiva y si el participante ya respondió.

## Frontend

- **`(app)/app/p/[presentationKey]/present`**:
  - `PresenterShell`: barra con autoocultado, `useHotkeys` → `commandBus`, modal de atajos, `CountdownRing`.
  - `JoinInstructions`: panel o barra según la slide.
  - `BlankScreen`.
- **Transiciones entre slides**: crossfade de 250 ms con Motion (`AnimatePresence`) y respeto de `prefers-reduced-motion`. Duraciones según los tokens del sistema de diseño.
- **`(join)/v/[voteKey]`**: `ParticipantStage`, que renderiza según `slide.changed`, más los estados "Ya respondiste", "Se cerraron las respuestas" y "Esperando la próxima pregunta".
- **"Abrir vista del participante"** (P-109): `ParticipantViewSplitButton`; "En otra ventana" abre `/v/{voteKey}?preview=1` con `window.open` (420 × 820); "En un panel" monta `ParticipantViewPanel` (iframe + `ResizeHandle`) dentro de `PresenterShell`. Los dos en modo previsualización y sin crear participante.
- **`CountdownCustomPopover`** (P-108) sobre `NumberInput` con `steppers` con `step=5`, `min=5`, `max=600` y formato mm:ss.
- **`(join)/v/[voteKey]`** suma `ParticipantEndScreen` (P3.12) con `StarRating` en un `Sheet` y la ruta `(join)/v/[voteKey]/results`.

## Observabilidad

- **Logs INFO**: `slide.changed` (`sessionId`, índice y latencia de publicación) y `countdown.started` / `question.closed` (con la causa: manual, cuenta regresiva o fin de sesión).
- **Métricas**:
  - `tribu.live.slide_change.fanout_latency` (histograma, medido con un ack de una muestra de clientes);
  - `tribu.jobs.executed` (counter por nombre y resultado).

## Tests

- **Unitarios**:
  - `LiveSession.goTo` saltea las slides ocultas y rechaza el cambio en `ENDED`;
  - el `commandBus` mapea cada atajo a su comando;
  - `SampleResultsDecorator` es determinista con la misma semilla.
- **Contrato**: `jobSchedulerContract` corre contra `PgBossJobScheduler` (Testcontainers) y contra `InMemoryJobScheduler`.
- **Integración**:
  - la cuenta regresiva cierra la pregunta aunque no haya clientes conectados;
  - cancelar la cuenta regresiva cancela el job;
  - con `hideResponses` no se publica nada en el canal público;
  - el snapshot de un participante tardío trae la slide actual y "ya respondí".
- **E2E**: presentar 3 slides con una oculta, avanzar y ver que el participante sigue el ritmo y nunca ve la oculta. Probar la cuenta regresiva de 10 s ("9") y confirmar que el voto tardío se rechaza.

## Verificación

- [ ] Fan-out con 200 participantes simulados: el p95 de cambio de slide está por debajo de 1 s (CA1).
- [ ] Probar todos los atajos a mano y en el modal.
- [ ] Cerrar la pestaña del presentador durante una cuenta regresiva y confirmar que la pregunta se cierra igual.

## Visto en la referencia, sin decidir

Para que Gabriel decida. No se agregó como funcionalidad.

1. **"Live insights"**: agregar una pregunta de seguimiento y segmentar respuestas desde la presentación.
2. **Presentar dentro de Microsoft Teams** y **control remoto desde el celular** (pago en la referencia). El `commandBus` ya lo dejaría posible.
3. **Tecla D para mostrar u ocultar tendencias** en los gráficos.
4. **"Cambiar apariencia"** en el celular del participante.

Ya decididos (27-nov), aplicados en esta spec o en la que corresponde:
- Cuenta regresiva con tiempo a elección: **Decidido: P-108** (P3.2, R3.3).
- Vista del participante como panel: **Decidido: P-109** (las dos, a elección; P3.11, R3.11).
- Borrar resultados de todas las slides en vivo: **Decidido: P-111** (no se agrega en vivo; el caso lo cubre el banner del editor de la Fase 2, que borra solo la última sesión: **Decidido: P-175**).
- Banner en el editor al salir: **Decidido: P-111** (vive en la Fase 2; referencia en P3.10).
- Modos de mostrar respuestas: **Decidido: P-110** (tres modos, R3.12).
- Calificar y "Ver los resultados": **Decidido: P-128** (P3.12, R3.13).
- Vista previa en doble pantalla: **Decidido: P-112** (vive en la Fase 2, con respuestas de prueba que no se guardan).
