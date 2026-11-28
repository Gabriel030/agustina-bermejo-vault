---
proyecto: tribu
tipo: relevamiento
estado: vigente (2026-11-27)
---

# Relevamiento detallado — En vivo (presentador + participante)

Relevamiento de Mentimeter en modo **en vivo**, hecho el 2026-11-27 en Chrome real con la cuenta Free de Gabriel. Sirve como referencia para que las specs de Tribu describan cada pantalla en vivo con precisión. **No es para copiar**: Tribu tiene identidad propia; lo que importa es el comportamiento, la jerarquía y los tiempos.

## Contexto del relevamiento

- **Presentación de prueba creada:** `[Relevamiento En vivo]` (Mis Mentis), código de participación `5189 4771`. Queda creada y con resultados (se borraron solo los de la diapositiva 1 con "Clear results → This slide only").
- **Diapositivas (orden real):** 1 Multiple Choice "¿Qué color prefieres?" (Rojo/Azul/Verde) · 2 Word Cloud "Una palabra para hoy" · 3 Open Ended "¿Qué esperas de hoy?" · 4 Scales "Evalúa la sesión" (3 afirmaciones sin texto) · 5 Ranking "Ordena por prioridad" (Calidad/Precio/Plazo/Soporte) · 6 Q&A "Ask me anything!" · 7 Quiz Select Answer "¿Capital de Francia?" (París ✓/Lyon/Niza, 30 s) · 8 Quiz leaderboard (auto) · 9 Quiz Type Answer "¿Capital de Italia?" (Roma, 20 s) · 10 Texto "Gracias por participar" · 11 Quiz leaderboard final (auto). Mentimeter inserta un leaderboard después de cada pregunta de quiz y mantiene uno al final aunque agregues slides de contenido después.
- **Viewports:** presentador en una pestaña de **1600×770 px CSS** (la ventana se compartía con otros agentes y osciló entre 1512 y 1600 px de ancho). Participante desktop en **1440×693**. Participante "móvil" medido en un **iframe same-origin de 375×812** dentro de menti.com (el DOM es el real del participante, solo cambia el ancho). No se redimensionó la ventana para no afectar a los otros agentes.
- **Participantes:** 3 identidades distintas en total (el plan Free contabiliza; el contador del mes quedó en 1/50 al cierre). La identidad del participante vive en cookies `identifier1`/`identifierjwt` (+ `blidentifier*`); todas las pestañas del mismo navegador comparten identidad, así que para simular un segundo participante hubo que borrar esas cookies y recargar.
- **Tiempo real:** el participante usa **Ably** (clave `ably-transport-preference` en localStorage). Las latencias se midieron con `Date.now()` en ambas pestañas (mismo reloj) + `MutationObserver` en el presentador. Incluyen el overhead del puerto de automatización (≈100–300 ms), así que la latencia real es algo menor.
- **Tipografías:** `MentiDisplay` (títulos de slide) y `MentiText` (todo lo demás). Color de texto base `rgb(22,22,23)`; azul primario `rgb(87,105,231)`; lavanda de acentos `rgb(221,225,250)`.

---

# PARTE A — Presentador

## A1. Vista de presentación (cascarón común a todas las slides)

**Cómo llegar:** editor → botón "Start presentation" (o su menú ▾: "Start presentation", "Present in Teams", "Open Mentimote" — este último con badge de upgrade). También navegando a `/app/presentation/<id>/present` (así no se dispara fullscreen). Atajo `P` entra/sale.

**Propósito:** proyectar la slide con resultados en vivo y dar al presentador controles mínimos que se esconden solos.

**Layout (1600×770):**

| Zona | Posición | Contenido |
|---|---|---|
| Fondo | 0,0 → 1600×770 | negro `rgb(0,0,0)`; la slide se dibuja 16:9 centrada (letterbox), área útil x=116 → 1485 (1369 px) |
| Barra superior izquierda | x 133–218, y 17 | "Exit presentation" (×) y "Enter fullscreen" (⤢, con texto "Enter fullscreen" visible al lado en el primer render) |
| Logo marca | arriba a la derecha | logo Menti + botón circular "Open participation view" (icono panel) |
| Título de slide | x 177, y 162 | `MentiDisplay` 64 px nominal (la slide se escala con transform; en pantalla ≈42 px de alto) |
| Panel de instrucciones (derecha) | x 1200, y 172, 267×370 | tarjeta `rgba(0,0,0,0.05)`, radio 16 px; QR 221×221 sobre blanco radio 8; "menti.com" 40 px `rgba(0,0,0,.75)` y código "5189 4771" 40 px; botón × de 23×23 arriba a la derecha (cierra el panel). Toda la tarjeta es un botón "Copy participation link" |
| Tarjeta de estado | x 1200, y 559, 267×70 | "Waiting for participants" (24 px, `rgba(0,0,0,.55)`) → luego "**1** of **1** responded" + barra de progreso azul que crece (`width` 500 ms `cubic-bezier(.4,0,.2,1)`); en slides sin respuesta (Q&A, contenido) muestra "**2** joined" |
| Barra inferior izquierda | x 134–265, y 713 | ← "Previous slide", → "Next slide" (40×40, radio 9999), 💡 "Live insights" (40×40, radio 4) |
| Barra inferior central (pastilla) | x 697–903, y 713 | Q&A, Countdown, Joining instructions, Hide responses, ⋮ Session tools — botones de 40×40 sobre una pastilla gris clara |
| Barra de progreso de la presentación | borde inferior, alto ≈6 px | lavanda; avanza por slide (≈9 % por slide en 11 slides) |
| Contador oculto | abajo a la derecha | "0 / 1" (respuestas / participantes) en texto accesible |

**Controles**

| Control | Ubicación (zona, x/y/w/h) | Estilo | Estados | Acción | Resultado observado | Atajo |
|---|---|---|---|---|---|---|
| Exit presentation | sup. izq., 133/17/40/40 | ícono ×, fondo transparente, hover gris claro circular | normal / hover | sale del modo presentación | vuelve al editor con banner "You have results from N participants. View results · Clear results"; **los participantes siguen pudiendo votar** | `Esc` |
| Enter fullscreen | sup. izq., 178/17/40/40 | ícono ⤢ | normal / hover | pantalla completa del navegador | no probado (afectaba la ventana compartida) | `F` |
| Open participation view | sup. der., ~1416/33 | círculo gris claro con ícono panel | normal / activo | abre a la derecha un iframe de 400×738 con la vista del participante; la slide se achica (main pasa a 1152×648 en x=16) con bordes redondeados | se cierra con el mismo botón | — |
| Previous slide | inf. izq., 134/713/40/40 | círculo transparente, ícono ← | disabled en slide 1 | slide anterior | | `←` |
| Next slide | inf. izq., 180/713/40/40 | círculo, ícono → | en quiz cambia a **pastilla con texto** ("Start quiz", "Leaderboard", "End presentation") | slide siguiente o siguiente fase del quiz | ver flujo de quiz | `→` |
| Live insights | inf. izq., 225/713/40/40 | ícono 💡, radio 4 | tooltip "Explore responses in more detail" | abre popover "Actions" | "Add follow-up question", "Segmentation" | — |
| Turn on Q&A | pastilla, 697/713/40/40 | ícono globos | tooltip "Turn on Q&A"; en slide Q&A muestra badge con número de preguntas | activa Q&A global | no probado a fondo | `Q` (mostrar preguntas) |
| Set countdown | pastilla, 743/713/40/40 | ícono cronómetro | tooltip "Countdown timer"; **disabled** en lobby/pregunta de quiz | abre widget de cuenta regresiva | ver A3 | `1`–`5` (min), `8` (30 s), `9` (10 s), `0` (cancelar) |
| Show joining instructions | pastilla, 783/713/40/40 | ícono QR, con punto azul debajo cuando está activo | tooltip "Show joining instructions" + tecla `I` | muestra/oculta el panel QR | al ocultarlo la slide ocupa todo el ancho y aparece abajo a la der. una barra "Join at menti.com 5189 4771" + chip lavanda de participantes "👥 2/3"; transición `grid-template-columns` 0.3 s ease | `I` |
| Hide responses | pastilla, 823/713/40/40 | ícono ojo tachado | tooltip "Hide responses" + `H`; disabled durante quiz | oculta resultados | debajo del título aparece "👁 Responses are hidden"; las barras pasan a líneas finas en pastel y desaparecen los números | `H` |
| Session tools | pastilla, 863/713/40/40 | ⋮ | — | abre menú | ver A2 | — |
| Tarjeta QR / código | panel derecho | ver layout | — | copia el link de participación | — | `L` muestra el código (barra inferior) |
| Cerrar panel QR | 1445/172/23/23 | × pequeño | — | oculta panel | igual a `I` | — |

**Auto-ocultado:** las barras superior e inferior (salvo ←/→/💡) desaparecen **≈2 s después del último movimiento del mouse** (opacidad 1 → 0 medida entre 2.0 y 2.25 s, sin fundido largo). Reaparecen al mover el mouse. Los botones ocultos quedan en el DOM con `opacity 0`.

**Tooltips:** pastilla negra con texto blanco ≈14 px, radio ≈10 px, flecha hacia abajo; algunas incluyen la tecla en un cuadradito blanco (`I`, `H`).

**Transiciones medidas (getAnimations / computed):** cambio de slide: `width 750 ms ease` (barra de progreso inferior), `opacity 150 ms cubic-bezier(.2,0,0,1)` (botones), un elemento con spring `250 ms cubic-bezier(.34,1.56,.64,1)` (rebote); fondo del `main` `background .75s`; tooltips/botones `.15s`.

## A2. Menú "Session tools"

**Cómo llegar:** ⋮ de la pastilla inferior.

**Layout:** diálogo flotante encima de la pastilla (≈230×300 en pantalla), fondo blanco, radio ≈12, sombra suave, botón × arriba a la derecha.

| Control | Estilo | Estados | Acción | Resultado observado | Atajo |
|---|---|---|---|---|---|
| Título "Session tools" | 14–16 px | — | — | — | — |
| Sección "Test this Menti" | rótulo 12 px | — | — | — | — |
| Show example responses (switch) | toggle gris → activo | off/on | muestra respuestas de ejemplo | barras de ejemplo (2/1/3) + chip "Showing examples ×" abajo a la derecha | `T` |
| Open participation link | ícono ↗, 14 px | — | abre menti.com con el código en pestaña nueva | (no ejecutado) | — |
| Show history | ícono reloj, 14 px | **disabled** (gris `rgb(197,195,193)`) hasta que exista un reset; luego habilitado | abre submenú lateral | lista "Current", "Session 1" (con ícono de borrar) | — |
| Clear results | ícono reset, 14 px, **rojo** | disabled sin resultados | abre modal de confirmación | ver abajo | — |
| Turn off responding | ícono 🚫, rojo | toggle | cierra/abre la votación | ver A4 | `C` |
| Keyboard shortcuts | ícono teclado | — | abre modal de atajos | ver A5 | — |

**Modal "Clear results to start fresh?"** (custom, no `confirm()` nativo): radios "All slides" (por defecto) / "This slide only"; tres tarjetas resumen grises "Participants 3", "Q&A 1", "Reactions 1"; link "Learn more"; botones "Cancel" (texto) y "Confirm" (pastilla roja). Al confirmar "This slide only": la slide vuelve a 0, el contador a "0/3" y **los participantes vuelven a ver el formulario de voto sin recargar**.

## A3. Cuenta regresiva (countdown)

- **Widget:** pastilla lavanda `rgb(221,225,250)` de 247×68, radio 16, arriba a la derecha (x 1220, y 87, encima del panel QR). Contenido: botón "−" (23×23 blanco), "01:00" en 48 px nominal (dígitos en spans separados), botón "+", botón ▶ "Start timer" (azul `rgb(87,105,231)`), × "Close timer".
- **Con tecla `9`:** arranca directo en 00:10 y corre sin controles visibles (pastilla compacta "00:09").
- **Al terminar:** la pastilla muestra "**Time's up!**" con × para cerrar. **No cierra la votación** y **el participante no ve ninguna cuenta regresiva** (su pantalla no cambió).
- `0` cancela el timer.

## A4. Estados de votación

| Estado | Presentador | Participante |
|---|---|---|
| Abierta (default) | normal | formulario |
| Cerrada (`C` o "Turn off responding") | chip "Responding off ×" abajo a la derecha, junto a la tarjeta de estado | banner gris arriba del título "Responding is turned off / Please wait or ask the presenter to allow new responses."; opciones visibles pero botón Submit **deshabilitado** (gris) |
| Reabierta | chip desaparece | el banner se va solo en **≈2.5 s** (medido desde la orden; incluye ≈1 s de overhead de la herramienta) |
| Respuestas ocultas (`H`) | ver A1 | sin cambios |
| Pantalla en negro (`B`) | todo negro con texto tenue centrado "Press B to hide the blank screen" y × arriba a la derecha | sin cambios |

## A5. Atajos de teclado (modal "Keyboard shortcuts")

Modal blanco grande (≈1200×690), radio ≈16, × arriba a la derecha ("Close hotkeys modal"), 4 columnas con la tecla en cuadradito negro:

| Presenting | Participation | Q&A | Countdown |
|---|---|---|---|
| → siguiente slide | C desactivar respuestas | Q mostrar preguntas | 1 → 1 min |
| ← slide anterior | H ocultar/mostrar respuestas | ENTER marcar como respondida | 2 → 2 min |
| P entrar/salir de presentación | D ocultar/mostrar tendencias | ↓ siguiente pregunta | 3 → 3 min |
| ESC salir | E activar/desactivar comentarios | ↑ pregunta anterior | 4 → 4 min |
| F pantalla completa | L mostrar código | | 5 → 5 min |
| B pantalla en negro | I instrucciones + QR | | 8 → 30 s |
| | T respuestas de ejemplo | | 9 → 10 s · 0 cancelar |

Nota: `Esc` dentro de un menú abierto **también sale de la presentación** (lo comprobé: cerró el menú y salió al editor). Riesgo de UX.

## A6. Multiple Choice — resultados

- **Vacío:** tres columnas con "0" (48 px) sobre una línea de 4 px del color de cada opción (azul `rgb(87,105,231)`, coral `rgb(255,116,113)`, azul marino), etiqueta debajo (40 px nominal). Columnas de ≈275 px.
- **Con votos:** la columna votada se convierte en **barra sólida** con radio superior ≈16 px; la altura es proporcional al máximo (la opción con más votos llega al tope). El número queda encima.
- **Accesibilidad:** cada gráfico incluye una tabla oculta "Results / Option / Score" para lectores de pantalla.
- **Latencia voto → barra:** **1.18 s** y **1.08 s** (dos mediciones). La tarjeta "N of M responded" actualiza en el mismo frame.
- **Animación:** la barra de progreso de "responded" usa `width 500 ms cubic-bezier(.4,0,.2,1)`; la barra del gráfico no expone animación CSS (se dibuja con springs JS / SVG).

## A7. Word Cloud — resultados

- **Vacío:** solo el título; área blanca.
- **Con palabras:** nube SVG; la palabra más repetida es la más grande ("energia" ×2 en azul primario, 204 px de alto en pantalla), las demás más chicas y en otros colores del tema ("foco" en rojo `rgb(199,78,76)`). Latencia **1.26 s**.
- Tabla oculta accesible con las palabras.

## A8. Open Ended — resultados

- **Vacío:** solo el título (en el editor dice "Responses can be up to 200 characters and will appear here").
- **Con respuestas:** grilla de tarjetas (botones) de 309×62, fondo `rgb(236,236,237)`, radio 24, padding 40 nominal, texto 28 px nominal (≈12 px en pantalla con 2 respuestas). Se agregan de izquierda a derecha.
- **Click en tarjeta → modo foco:** tarjeta grande centrada con "2 of 2" arriba, × "Go back to all answers", flechas ↑ "Show previous answer" / ↓ "Show next answer" (disabled en el extremo).

## A9. Scales — resultados

- **Vacío:** una línea gris por afirmación, rótulos "Strongly disagree" / "Strongly agree" debajo, "0 skips".
- **Con respuestas:** cada línea se pinta hasta el promedio con el color de la afirmación, con un **badge circular con el promedio** ("4.0") y una **curva de distribución** (campana translúcida) sobre la línea. Contador "N skips" a la derecha.

## A10. Ranking — resultados

- **Vacío:** lista vertical con el nombre de cada ítem encima de una barra gris clara con borde izquierdo de color.
- **Con respuestas:** se reordena por puntaje, con numeral "1." "2." a la izquierda; barras horizontales de color proporcionales (el primero al 100 %). Los no rankeados quedan con barra vacía.

## A11. Q&A — presentador

- **Vacío:** "No questions from the audience!" (título) + "Incoming questions will show up here so that you can answer them one by one." La tarjeta derecha dice "2 joined".
- **Con pregunta:** rótulo "0/1 answered", pregunta grande (`MentiDisplay`), 👍 + contador de upvotes; ayuda en pastilla gris "Press [ENTER] to mark as answered"; el botón Q&A de la pastilla muestra badge negro con "1".
- **Latencia pregunta enviada → visible:** **0.39 s**. **Upvote → contador:** ≈1.5 s (incluye click).
- **Marcar como respondida (`Enter`):** rótulo pasa a "All questions answered!" y aparece chip negro "✓ Answered".
- **Moderación:** en la configuración por defecto **no hay moderación**: la pregunta aparece directo en pantalla. (No cambié la configuración para probar moderación.)

## A12. Slide de contenido (Texto)

- Texto grande a la izquierda; abajo a la derecha barra "Join at menti.com **5189 4771**" + chip de participantes "👥 3". El participante ve el mismo texto como título.

---

# PARTE B — Participante (menti.com)

Medidas a 375×812 salvo que se indique. Estructura común: barra de progreso superior de 6 px (lavanda `rgb(221,225,250)` sobre gris, refleja posición de la slide), logo "Menti" centrado arriba, contenido en columna con **márgenes de 24 px**, título 28 px `MentiText` 400, botón 👍 "Send a Thumbs Up reaction to the presenter!" (52×52 circular, borde 2 px azul marino `rgb(50,60,124)`), luego "Share code" y "Change appearance" (pastillas de texto 14 px 600), "Create your own Menti at mentimeter.com" y aviso legal en franja gris.

## B1. Ingreso del código

**Cómo llegar:** `menti.com`.

| Elemento | Posición (1440×693) | Estilo |
|---|---|---|
| "Sign up" | sup. der., 1346/16/78/32 | pastilla con borde, 14 px 600 |
| Logo "Mentimeter" | centrado, y≈150 | |
| H1 "Enter the code to join" | 591/204, 28 px 400 | |
| Ayuda "It's on the screen in front of you" | gris, 14 px | |
| Input código | 560/298/320/52, radio 12 | placeholder "1234 5678", `inputmode=numeric`, `maxlength=12`, autofoco; foco: anillo interior 2 px `rgb(94,89,179)` + outline 4 px `rgba(142,142,234,.5)` |
| Botón "Join" | 673/390/94/52, radio 9999 | fondo `rgb(48,46,44)`, texto blanco 16 px 600 |
| Franja legal | abajo | "By using Mentimeter you accept our terms of use and policies." |

**Comportamiento:** el input **formatea solo** "12345678" → "1234 5678". `Enter` envía.

**Errores:**

| Caso | Mensaje (bajo el input, rojo `rgb(128,46,45)` 14 px) | Input |
|---|---|---|
| Vacío | "You must enter a code to continue." | anillo rojo 2 px `rgb(199,78,76)` |
| Código inexistente | "Code 0000 0000 could not be found. Please try again." | igual |
| Código incompleto (3 dígitos) | "Code 123 could not be found. Please try again." | igual |

Al validar un código correcto: spinner breve, la URL pasa a `menti.com/<voteKey>?source=voteCode` y se carga la slide actual. **No hay pantalla de nombre** en presentaciones normales (es una opción del presentador que no activé); el nombre solo se pide al entrar a un **quiz**.

## B2. Multiple Choice

- **Layout:** título (24/106), opciones como tarjetas `label` de 312×78 separadas 16 px, borde 1 px gris redondeado completo, texto 14 px 600 a la izquierda y **radio circular de 28×28 a la derecha** (borde 1 px `rgb(148,148,148)`). Botón "Submit" 114×52 azul `rgb(87,105,231)` centrado debajo.
- **Hover:** el borde de la tarjeta y del radio toman el **color de esa opción** (coral para Azul).
- **Seleccionada:** fondo tintado del color de la opción (rosa claro), doble anillo, radio relleno con punto blanco.
- **Submit sin elegir:** modal custom "You don't seem to have made a choice / Do you want to continue without voting?" con "Cancel" (gris claro) y "OK" (negro). En móvil los botones se apilan a lo ancho (OK arriba).
- **Después de votar:** pantalla "Thanks for your response / Waiting for the presenter to continue." con ilustración de línea (persona paseando perro) y 👍.
- **Recarga después de votar:** vuelve a mostrar el formulario vacío; al reenviar responde "Please wait – you've already responded to this question." + link "Skip question", y marca la opción en lavanda. (El servidor no duplica el voto.)

## B3. Word Cloud

- Input de 327×52 radio 12, placeholder "Enter a word", contador a la derecha "25" (máx. **25 caracteres**; texto accesible "25 characters left"). Debajo "You may submit multiple responses" (gris `rgb(118,118,118)` 16 px). Submit azul.
- Foco: anillo interior 1 px gris oscuro.
- Vacío + Submit: modal "You don't seem to have given any input / Do you want to continue without voting?" (OK / Cancel).
- Tras enviar: **se queda en el formulario**, limpia el input y agrega "Thanks, we received your input!" (permite varias respuestas).

## B4. Open Ended

- `textarea` de 327×138 radio 12, placeholder "Short responses are recommended. You have 200 characters left." (máx. **200**). "You may submit multiple responses". Submit azul. Tras enviar, igual que B3 ("Thanks, we received your input!").

## B5. Scales

- Rótulos de extremos arriba ("Strongly disagree" / "Strongly agree", 12 px). Por afirmación: botón "Skip" (59×32, fondo `rgb(236,236,237)`, radio 9999) a la derecha y un `input range` 1–5 de 312×40 con thumb circular del color de la afirmación que **muestra el valor dentro** ("1", "4"). `aria-valuetext`: "4 in a scale from Strongly disagree to Strongly agree".
- "Skip" deshabilita el slider (gris) y cambia el botón a "Unskip".
- Submit → "Thanks for your response".

## B6. Ranking

- Sección "Your ranking" con zona punteada gris "Click or drop options"; sección "Unranked options" con tarjetas-botón de 312×80, radio 32, borde gris. El **orden se aleatoriza** por participante.
- Click en una opción → pasa a "Your ranking" como fila numerada ("1  Plazo") con flechas ↑ ↓ de 48×48 para reordenar y separador inferior.
- **Se puede enviar un ranking parcial** (envié 2 de 4 y se aceptó).

## B7. Q&A

- Fondo: "Click the button to participate!" + botón "Open Q&A" (pastilla gris 327×52).
- Se abre como **bottom sheet** en móvil / modal centrado en desktop: título "Q&A", × de 40×40.
  - Vacío: "Any questions? Be the first to ask." + ilustración + "Ask new question" (pastilla negra `rgb(48,46,44)` 188×52).
  - Con preguntas: selector "Recent" (fondo gris, ancho completo), lista con la pregunta y botón 👍 (pastilla) con contador debajo; el upvote activo se ve lavanda con borde violeta.
  - "Ask new question" → "← Back", label "New question" 20 px, `textarea` 307×120 placeholder "Your question to the presenter", Submit negro.
  - Tras enviar: tarjeta "Thanks for asking / Your question was sent to the presenter." con ilustración.

## B8. Reacción 👍

- Botón circular presente en todas las pantallas. Al tocarlo: animación de `background-color` 150 ms. En el presentador **no vi nada en pantalla**, pero el modal de reset contó "Reactions 1", o sea que se registra.

## B9. Quiz — participante

| Paso | Pantalla |
|---|---|
| Lobby | avatar emoji grande en círculo de color (130 px), label "Enter your name", input 312×52 con **placeholder sugerido** (ej. "Sebastian", "Metal"), contador 30, botón "Join quiz" azul 126×52 |
| Nombre vacío + Join | **usa el nombre sugerido** del placeholder (y su avatar asociado, ej. 🤘 "Metal") |
| Listo | "Question 1 of 2 / Get ready to play Ana! / Respond quickly to get more points!" (en Type Answer: "All correct responses give max points") |
| Cuenta 3-2-1 | título + número grande "3", "2", "1" (1 s cada uno) |
| Pregunta (Select Answer) | barra de puntos que decrece de **1,000p a 500p** (gris con relleno azul), opciones como botones de 312×80 radio 32; **un toque envía** (no hay Submit) |
| Pregunta (Type Answer) | barra "1,000p", input de texto (200 caracteres) + Submit |
| Enviada | "Let's see your results / ⏱ 9.04 Seconds to respond" |
| Segundo intento (otra pestaña misma identidad) | "You've already answered / Your first answer counts." |
| Reveal | ✓ verde "Correct" (o ✗) bajo el avatar |
| Leaderboard | "Loading result …" (con reloj) → "You are in 1st place / 849 points in total" |
| Final | "You are the winner Metal! / 1,849 points in total / Finish >" |
| Finish | "Thanks for joining!" + "Sign up for Mentimeter" + "View the results", con modal inferior "Rate this Menti" (5 estrellas, "Help your presenter improve by rating their Menti.") |

**Puntaje medido:** respuesta correcta a los 9.04 s de 30 s → **849 pts**, coincide con `1000 − 500 × t/T`. En Type Answer acertó "roma" en minúscula (el chequeo **no distingue mayúsculas**) y sumó +974.

## B10. Reconexión

- Recargar en cualquier momento restaura el estado actual (slide activa, identidad, nombre de quiz y avatar). En quiz, tras recargar mostró "Get ready to play Ana!" sin pedir nombre.
- Recargar el presentador mantiene resultados y contadores ("2 of 3 responded").
- Tras salir el presentador de la presentación, el participante **sigue viendo la última slide y puede votar**.

---

# PARTE C — Flujo del quiz (timeline medido)

Pregunta 1 (Select Answer, 30 s). t=0 es el click en "Start quiz". Presentador vía `MutationObserver`; participante en otra pestaña con el mismo reloj.

| t (s) | Presentador | Participante |
|---|---|---|
| −∞ (lobby) | "Question **1** of **2**", avatares de los que se unieron (el primero grande, los demás como mini-badge), botón inferior izquierdo en pastilla "→ Start quiz"; countdown y hide deshabilitados | lobby de nombre / "Get ready to play…" |
| 0.0 | "🕒 Answer quickly to get more points!" (reloj azul grande), barra "Join at menti.com 5189 4771" abajo | +0.2 s: "Respond quickly to get more points!" |
| 3.0 | "Look at your device" | +3.0 s: "3" → "2" (4.0) → "1" (5.0) con el título arriba |
| 6.0 | título + cronómetro **00:30** + círculo azul con número de respuestas + columnas en 0 | +6.0 s: barra 1,000p→500p y opciones (aparecen 150 ms después) |
| 6–36 | cronómetro baja de a 1 s; el círculo suma respuestas en vivo | al responder: "Let's see your results / N Seconds to respond" |
| 36.0 | **reveal**: barras de resultado con chip ✓ verde en la correcta y × rojo en las incorrectas; botón inferior cambia a "→ Leaderboard" | +0.48 s: "Correct" / ✗ |
| click Leaderboard | slide "Quiz leaderboard" a los 0.56 s | "Loading result …" |
| +0.57 | barra horizontal del jugador con avatar a la derecha, "0 p" a la izquierda, nombre y subtítulo itálico "fastest" | |
| +1.3 → +5.0 | el puntaje de la ronda aparece como "+849" dentro de la barra y **se transfiere contando** al total (actualización por frame ≈17 ms), la barra crece | "You are in 1st place / 849 points in total" |

Pregunta 2 (Type Answer): mismo flujo; pulsar "Next" **durante** el cronómetro corta la pregunta y revela al instante (en mi caso además avanzó una slide; tuve que volver con ←). Reveal de Type Answer: tarjetas de respuestas (verde claro con ✓ si es correcta) + "The correct answer is: Roma" abajo.

Leaderboard final: primero el conteo de puntos (≈5 s, 849 → 1849), luego **podio**: nombre grande arriba, avatar grande centrado sobre una barra lavanda, puntaje "1849 p" debajo. Botón inferior: "→ End presentation".

---

# PARTE D — Sincronía presentador ↔ participante

| Acción | Lado | Qué ve el otro lado | Demora medida |
|---|---|---|---|
| Votar MC | participante | barra crece + "N of M responded" | 1.18 s / 1.08 s |
| Enviar palabra (Word Cloud) | participante | palabra aparece en la nube | 1.26 s |
| Enviar pregunta Q&A | participante | pregunta en pantalla, badge en Q&A | 0.39 s |
| Upvote Q&A | participante | contador 👍 | ≈1.5 s (incluye click) |
| Avanzar slide (→) | presentador | participante cambia de pregunta | 0.35 s |
| Cerrar votación (C) | presentador | banner "Responding is turned off" + Submit deshabilitado | (visto tras recargar) |
| Reabrir votación (C) | presentador | banner desaparece | ≈2.5 s (incluye overhead) |
| Hide responses (H) | presentador | nada | — |
| Countdown | presentador | nada | — |
| Blank screen (B) | presentador | nada | — |
| Example responses (T) | presentador | nada | — |
| Clear results (esta slide) | presentador | vuelve el formulario de voto | <2 s |
| Start quiz | presentador | "Respond quickly…" | ≈0.2 s |
| Fin del cronómetro de quiz | servidor | "Correct"/✗ | +0.48 s vs presentador |
| Leaderboard | presentador | "Loading result …" → posición y puntos | ≈1–2 s |
| Unirse un participante | participante | "N joined" / avatar en lobby | ≈1 s |
| Salir de la presentación (Esc) | presentador | nada; la última slide sigue votable | — |

---

# Hallazgos para Tribu

1. **Controles que se esconden a los 2 s** sin mover el mouse, salvo ←/→. Tribu debería replicar el auto-ocultado, pero con un fundido corto (Mentimeter corta casi de golpe) y nunca esconder la navegación.
2. **La flecha "siguiente" cambia de función y de forma** en el quiz ("Start quiz", "Leaderboard", "End presentation"). Es una gran idea: un solo control principal que dice qué va a pasar. Conviene adoptarla para todo flujo con fases.
3. **`Esc` sale de la presentación incluso con un menú abierto.** En Tribu, `Esc` primero debe cerrar el popover y recién un segundo `Esc` salir (o pedir confirmación).
4. **El countdown no llega al participante ni cierra la votación.** Para Tribu es una oportunidad: mostrar el timer en el teléfono y ofrecer "cerrar votación al terminar".
5. **Panel QR + tarjeta de estado** a la derecha con "N of M responded" y barra de progreso: muy legible a distancia; replicar la jerarquía (código ≥40 px, QR ≥220 px).
6. **Los participantes votan sin nombre**; el nombre solo se pide en quiz, con **nombre + avatar sugeridos** que se aceptan con un toque. Bajar la fricción así es clave para la audiencia.
7. **Un toque responde en quiz** (sin Submit) y el puntaje es lineal `1000 − 500·t/T`; simple de explicar. Type Answer no distingue mayúsculas.
8. **Validación con modales "¿continuar sin votar?"** en lugar de deshabilitar Submit. Discutible: en Tribu preferimos Submit deshabilitado hasta que haya selección, con texto de ayuda.
9. **Reconexión transparente** por cookie de identidad + Ably; recargar no pierde el estado ni duplica votos ("you've already responded"). Tribu necesita lo mismo: identidad anónima persistente por dispositivo y reintento idempotente.
10. **Reset con alcance** ("All slides" / "This slide only") y resumen de lo que se borra (participantes, Q&A, reacciones) + **historial de sesiones**. Patrón de doble paso coherente con nuestra regla de "pantallas de cambio".
11. **Tabla accesible oculta** en cada gráfico: replicarla en Tribu (Recharts + "Ver como tabla").
12. **Q&A sin moderación por defecto**: para entornos educativos, Tribu debería traer moderación activada por defecto o, al menos, ofrecerla al crear la slide.
13. **Reacciones invisibles para el presentador** (se cuentan pero no se muestran en pantalla en esta configuración): si Tribu tiene reacciones, deben verse (burbujas efímeras) o no ofrecerse.
14. **Leaderboard animado en dos fases** (+ronda → total, ≈4 s) y podio final: el momento "show" del quiz; mantener duración corta (≤5 s) y saltable.
15. **Ranking parcial permitido** y orden aleatorio por participante: evita sesgo por posición.
16. **Al salir el presentador la votación sigue abierta**: en Tribu conviene cerrar la sesión o avisar "la presentación terminó".

# No relevado

- **Pantalla completa (`F`)**: no se probó para no afectar la ventana compartida con otros agentes.
- **Viewport móvil real**: no se redimensionó la ventana; el móvil se midió con un iframe de 375×812 dentro de menti.com (DOM real, sin UA móvil ni teclado virtual).
- **Name entry fuera del quiz**, **moderación de Q&A**, **Q&A global** ("Turn on Q&A" fuera de la slide Q&A), **comentarios (`E`)** y **tendencias (`D`)**: requieren cambiar configuraciones o no se llegaron a probar.
- **Quiz con 2+ jugadores compitiendo en la misma ronda**: las pestañas comparten identidad; el leaderboard quedó con 1 jugador ("Metal"), así que no vi el ordenamiento con varios jugadores ni el podio de 3 puestos.
- **Present in Teams**, **Mentimote** (upgrade) y **Live insights → Segmentation / Add follow-up question** (solo se vio el menú).
- **Desconexión de red real** (modo offline) y su mensaje de error: solo se probó recarga.
- **Duraciones exactas de las animaciones de barras y nube** (se dibujan con JS/SVG y no exponen `getAnimations`); se registraron solo las transiciones CSS.
- **Pantalla "View the results"** del participante al final.
