---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Quiz competitivo (Fase 4)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

## Depende de

[[Spec - Modo presentación]]: navegación, cuenta regresiva y el puerto `JobScheduler`, que acá cierra cada pregunta por tiempo.

**Queda sin resolver al terminar**: el ranking acumulado entre varias sesiones y la exportación del quiz. Ambos van en la Fase 7.

## Flujos de usuario

**F4.1 — Armar un quiz en el editor.**
- Tipos nuevos: **Elegir respuesta** (opciones con una o varias correctas) y **Escribir respuesta** (lista de respuestas aceptadas).
- Ajustes de la pregunta:
  - "Tiempo para responder" (de 5 a 300 s, 30 por defecto; P-116);
  - "Puntaje": por velocidad o fijo (por velocidad es el default en Elegir y fijo en Escribir);
  - "Agregar ranking": inserta automáticamente una slide "Ranking del quiz" después de la pregunta;
  - "Música del quiz": "Sin música" (default) o uno de **tres temas propios**, "Animado", "Suspenso" y "Tranquilo" (P-127). Cada tema es una pista **CC0 o de dominio público**, servida desde Tribu, con procedencia verificada y registrada en `assets/audio/quiz/LICENSES.md` (título, autor, fuente, licencia y fecha de verificación); nunca se usan los de la referencia (P-5, P-174);
  - "Explicación (opcional)": hasta 500 caracteres, en Elegir respuesta y Escribir respuesta; la usan las evaluaciones (Fase 12) para mostrársela al alumno.
- En el lienzo, cada opción tiene "Marcar como correcta" / "Marcar como incorrecta".
- Límites (P-116): hasta 150 caracteres por respuesta aceptada y hasta 200 en la respuesta que escribe el participante.
- El quiz no usa `responsesVisibility` (P-110: `LIVE`, `ON_CLICK`, `PRIVATE`): siempre oculta los resultados hasta la revelación.

**F4.2 — Jugar (lobby + 6 fases).** Cada estado tiene su vista en la pantalla grande y en el celular.

| # | Estado | Pantalla grande | Celular |
|---|---|---|---|
| 1 | Lobby | "Pregunta 1 de N", "Esperando jugadores…", QR, código, "N unidos" con avatares, botón "Empezar quiz" | Nombre (obligatorio en el quiz, sin "Saltar", P-102) y avatar → "Pregunta 1 de N · ¡Prepárate para jugar, {nombre}!" + "Cuanto más rápido respondas, más puntos ganas" (por velocidad) o "Toda respuesta correcta suma 1.000 puntos" (fijo) |
| 2 | Intro (3 s) | Reloj + "¡Responde rápido para sumar más puntos!" y barra "Únete con el código" | Igual |
| 3 | Lectura (3 s) | Pregunta + anillo de progreso + "Mira tu celular" | Pregunta + 3 · 2 · 1 (1 s cada número), todavía sin opciones |
| 4 | Respuesta | Timer mm:ss, círculo con la cantidad de respuestas, opciones con barras en 0 (resultados ocultos) | Barra de puntos que baja de 1.000 a 500, opciones como tarjetas; un toque responde |
| 5 | Respondido (2 s) | "¡Respondieron todos!" o "¡Se terminó el tiempo!"; el timer se detiene y a los 2 s se revela solo (P-124) | "Veamos tus resultados · 8,24 s para responder" |
| 6 | Revelación (automática, P-124) | Barras animadas, ✓ verde en la correcta y ✗ en las otras | "¡Correcto! +862" o "Incorrecto" |
| 7 | Ranking | Top 10 (P-126): barras horizontales que crecen desde 0, delta "+862", etiqueta "el más rápido"; en el ranking final, podio de 3 con zoom al ganador. La animación no se puede saltar (P-125) | "Cargando resultado…" → "Puesto 3 de 20 · 1.720 pts" (tu posición, aunque estés fuera del top 10) o "¡Ganaste, {nombre}!" |
| 8 | Fin | La sesión termina | "¡Gracias por participar!", calificación de 5 estrellas y "Ver los resultados" (P-128) |

**F4.3 — Escribir respuesta.** El participante escribe en un campo y la comparación es tolerante (ver reglas). En la revelación se muestran las respuestas aceptadas y las más frecuentes.

**F4.4 — Llegar tarde a un quiz.** Quien entra en medio del quiz juega desde la pregunta actual, con 0 puntos en las anteriores. En una sesión con `accountRequired` (evaluación en vivo, Fase 12), las preguntas anteriores a su llegada quedan "Sin responder", no como incorrectas con 0 puntos.

**F4.5 — Nombre obligatorio en el quiz (P-102).** En el resto de la presentación el participante puede tocar "Saltar" y quedar anónimo (Fase 1). En el quiz no: si llega al lobby o a cualquier slide del quiz sin nombre, el celular le pide uno antes de dejarlo jugar ("Elige un nombre para jugar"); el avatar sigue siendo opcional. Si se une cuando la slide actual ya es del quiz, la pantalla de nombre no tiene "Saltar". Con `accountRequired` (Fase 12) se usa el nombre de la cuenta y no se pide nada.

**F4.6 — Al terminar (P-128).** Cuando la sesión termina, el celular muestra "¡Gracias por participar!" con una hoja inferior para calificar la presentación de 1 a 5 estrellas (opcional, "Ahora no" la cierra) y el botón "Ver los resultados", que abre la página de resultados para participantes de la Fase 7 (P7.11). El botón respeta la privacidad que eligió quien presenta: no aparece si el link de resultados es "Privado" (Fase 3, R3.10) ni si todas las slides con preguntas tienen `responsesVisibility = PRIVATE` (P-110). Quien presenta ve el promedio y la distribución de las estrellas en Resultados (Fase 7).

### Reglas de negocio

- **Puntaje por velocidad**: `floor(1000 − 500 × t / T)`, donde `t` es el tiempo medido **en el servidor** desde que empieza el estado de respuesta hasta que llega la respuesta, y `T` es el tiempo límite. Una respuesta correcta en el instante final vale 500 y una incorrecta, 0.
  - Verificado contra la referencia: 8,24 s sobre 30 s da 862.
- **Puntaje fijo**: 1.000 por respuesta correcta.
- **Varias correctas** (P-35): configurable por pregunta con `multiCorrectScoring: 'ALL_OR_NOTHING' | 'PROPORTIONAL'`, por defecto `ALL_OR_NOTHING` (acierta solo quien elige exactamente las correctas). En `PROPORTIONAL`, la fracción = (correctas elegidas − incorrectas elegidas) / total de correctas, sin bajar de 0; el puntaje del quiz se multiplica por esa fracción.
- **Escribir respuesta**: la comparación ignora mayúsculas, tildes, espacios repetidos y puntuación final, y acepta distancia **Damerau-Levenshtein restringida (OSA) ≤ 1** (una transposición cuenta 1) solo si la respuesta **aceptada normalizada** tiene 6 caracteres o más. Con 0 respuestas aceptadas la pregunta no tiene respuesta correcta: nadie acierta y se muestra "Esta pregunta no tiene respuesta correcta".
- **Más rápido** (`fastest`): el participante con menor latencia entre los que acertaron esa pregunta.
- Cada pregunta arranca en INTRO. Volver a una pregunta ya jugada la muestra en REVEAL, sin volver a jugarla.
- **Una sola respuesta por pregunta** (F4-13): no se puede cambiar una vez enviada. Aplica al modo en vivo; en una evaluación a ritmo propio rige R12.9 de la Fase 12 (se puede cambiar hasta entregar).
- **Desempate del ranking**: más puntos; después, menor tiempo total de respuesta en las correctas; después, quién se unió primero.
- **El servidor no envía `correct` al celular ni a la pantalla antes de la revelación.**
- **Revelado automático (P-124)**: la ronda pasa a ANSWERED cuando se acaba el tiempo, cuando respondieron todos los presentes o cuando quien presenta toca "Cerrar respuestas". En los tres casos, **2 s después** pasa sola a REVEAL (job `quiz.reveal.auto`). Quien presenta puede adelantarla con "Mostrar respuesta"; la revelación es idempotente, así que el job y el botón nunca revelan dos veces. Pasar al ranking sigue siendo manual.
- **Ranking (P-126)**: la pantalla muestra como máximo los **10 primeros**. Cada celular muestra su propia posición, aunque esté fuera del top 10. El ranking final termina en un **podio de 3** (con 1 o 2 jugadores, solo los que hay).
- **Animación del ranking (P-125)**: no se puede saltar. Mientras corre, el botón principal está deshabilitado y → no hace nada.
- **Nombre (P-102)**: un participante con `nickname` null (anónimo de la Fase 1) no puede responder una pregunta de quiz (409 `QUIZ_NAME_REQUIRED`).
- **Límites (P-116)**: tiempo para responder de 5 a 300 s; respuesta aceptada hasta 150 caracteres; respuesta escrita del participante hasta 200.
- **Calificación (P-128)**: una por participante y sesión, de 1 a 5 estrellas; si vuelve a calificar, queda la última. Se acepta mientras la sesión está en vivo y hasta 1 hora después de terminada, y se muestra solo agregada (confirmado, P-175). Las de la vista previa no se guardan (P-112). El almacenamiento y el endpoint son de la Fase 7.

### Pantallas en detalle

Relevamiento del 27-nov ([[Relevamiento detallado - En vivo]] partes A1, B9, C y D; [[Relevamiento detallado - Editor]] tipos de quiz). Estilos y componentes de [[Sistema de diseño y biblioteca de componentes]]; las medidas de la referencia solo dan proporciones. El cascarón de la presentación (barra del presentador, auto-ocultado, atajos generales) es de [[Spec - Modo presentación]]; acá solo lo que cambia en el quiz.

#### P4.1 — Editor: panel "Quiz" de Elegir respuesta

**Mapa de zonas** (escritorio; el editor no tiene versión móvil):
- Centro: `SlideCanvas` con el título y 3 opciones en columnas; la opción correcta lleva ✓ `success` sobre la columna.
- Debajo de cada opción en edición: `FloatingToolbar` con "Marcar como correcta" / "Marcar como incorrecta", color, imagen y borrar.
- Derecha: `SidePanel` de ~320 px, pestaña "Contenido", sección "Quiz" debajo de las opciones. No tiene "Mostrar respuestas" ni los modos de P-110: el quiz siempre oculta resultados hasta la revelación.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Tiempo para responder (s) | Panel, sección Quiz, 1.ª fila | `Input` numérico con botones − / + | normal, hover, focus, error, disabled (con resultados no se bloquea) | Escribir o usar − / + (paso 5 s) | Guarda 5–300 s (P-116); fuera de rango se ajusta al salir del campo y aparece la ayuda "Ajustamos el tiempo a {valor} s (entre 5 y 300)" (P-114) | ↑ / ↓ con foco suma o resta 1 |
| Puntaje | Panel, 2.ª fila | `SegmentedTabs` "Por velocidad" / "Fijo" | normal, hover, focus, seleccionado | Elegir segmento | Cambia `scoring`; tooltip (?) "Por velocidad: de 1.000 a 500 según lo rápido. Fijo: 1.000 por acierto" | ← / → |
| Varias correctas | Panel, 3.ª fila; visible solo con 2+ correctas | `SegmentedTabs` "Todo o nada" / "Proporcional" | normal, focus, seleccionado | Elegir | Cambia `multiCorrectScoring` (P-35) | ← / → |
| Agregar ranking | Panel, 4.ª fila | `Toggle` | on (default), off, focus | Cambiar | On inserta la slide "Ranking del quiz" después; off la borra si no tiene otro uso (F4-03) | Space |
| Música del quiz | Panel, 5.ª fila | `Select` "Sin música" (default) / "Animado" / "Suspenso" / "Tranquilo" | normal, hover, focus, abierto | Elegir | Guarda `music` (P-127); el tema elegido suena en la pantalla grande durante la ronda (F4-40) | ↑ / ↓ con el menú abierto |
| Escuchar tema | A la derecha del `Select`; oculto con "Sin música" | `IconButton` ▶ con tooltip "Escuchar" | normal, hover, focus, reproduciendo (■ "Detener") | Clic | Reproduce 10 s del tema en el editor; ■ lo corta. Cambiar de tema corta el anterior (F4-86) | — |
| Explicación (opcional) | Panel, 6.ª fila | `Textarea` + `CharCounterRing` (500) | normal, focus, warning (≤ 50), limit | Escribir | Guarda `explanation`; no acepta más de 500 | — |
| Marcar como correcta | `FloatingToolbar` de la opción | `IconButton` ✓ con tooltip | normal, hover, focus, seleccionado (✓ relleno), disabled con resultados | Clic | Alterna `correct` de la opción; con resultados da 409 `RESULTS_LOCK` (F4-07) | — |

**Estados de la pantalla**:
- Vacía: no aplica (la slide nace con 3 opciones y la primera correcta, F4-01).
- Sin ninguna correcta: pill `warning` bajo el lienzo "Marca al menos una respuesta correcta para que alguien sume puntos" (no bloquea presentar, F4-06).
- Cargando: `Skeleton` del panel.
- Error al guardar: `AutosaveIndicator` en "Error" y `Toast` error "No pudimos guardar el cambio. Reintentando…".
- Sin permiso (lector): controles en `disabled` y tooltip "Solo lectura".
- Con resultados: `InlineNotice` (preset `ResultsLockNotice`) "Esta pregunta ya tiene respuestas: no puedes cambiar la correcta".
- Límite del plan: no aplica a esta fase (el quiz no tiene controles pagos).

#### P4.2 — Editor: Escribir respuesta

**Mapa de zonas**: centro, `SlideCanvas` con el título y la caja "Respuestas aceptadas"; sin respuestas, el lienzo muestra "No hay respuesta correcta". Derecha, `SidePanel` con la sección "Respuestas correctas" arriba y "Quiz" (igual que P4.1, sin "Varias correctas", con "Fijo" por defecto) debajo.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Respuesta aceptada | Panel, una fila por respuesta | `Input` (placeholder "Escribe una respuesta aceptada") + `CharCounterRing` (150, P-116) | normal, focus, warning, limit | Escribir | Guarda al salir; las vacías se descartan y se deduplican (F4-08) | Enter pasa a una fila nueva |
| Borrar respuesta | Derecha de cada fila | `IconButton` tacho con tooltip "Quitar respuesta" | normal, hover, focus, disabled si hay una sola fila | Clic | Quita la fila | — |
| "+ Agregar respuesta" | Debajo de la lista | `Button` ghost sm | normal, hover, focus, oculto con 10 | Clic | Agrega una fila vacía con foco (F4-57) | — |

**Estados de la pantalla**: vacía = una fila vacía con el tacho deshabilitado y el lienzo con "No hay respuesta correcta"; error, sin permiso y con resultados como P4.1.

#### P4.3 — Editor: slide "Ranking del quiz"

**Mapa de zonas**: el lienzo muestra el título "Ranking del quiz" y un `EmptyState` "Todavía no hay resultados" / "Aquí aparecerán los mejores jugadores cuando haya respuestas". El `SidePanel` solo tiene Diseño e Instrucciones para unirse (por defecto, apagadas); no tiene contenido editable.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Miniatura en el rail | `SlideRail` | `SlideThumbnail` con ícono de trofeo | normal, seleccionado | Clic | Muestra la vista vacía | ↑ / ↓ |
| Borrar | Menú contextual | `ContextMenu` | normal, disabled si es el ranking final con preguntas antes | Clic | Apaga "Agregar ranking" en su pregunta | Delete |

#### P4.4 — Presentación: lobby del quiz

**Mapa de zonas** (16:9, letterbox):
- Centro-izquierda: "Pregunta 1 de N" chico arriba y "Esperando jugadores…" grande (`font-display`).
- Centro: `AvatarStack`; el primero en tamaño grande y los demás como insignias chicas con "+N".
- Derecha: panel de unión (`JoinCodeDisplay` con QR ≥ 220 px y código ≥ 40 px, Fase 3) y tarjeta "N unidos" con `OdometerNumber`.
- Abajo a la izquierda: botón principal de fase en píldora; abajo al centro, `PresenterBar` (Fase 3).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Botón principal de fase | Abajo a la izquierda | `Button` primary lg con flecha | normal, hover, focus, cargando, disabled durante INTRO y READING | Clic | Ejecuta la acción de la fase (F4-59) | → |
| Cuenta regresiva | `PresenterBar` | `IconButton` | disabled con tooltip "No disponible durante el quiz" | — | Nada | `1`–`5`, `8`, `9` ignorados |
| Ocultar respuestas | `PresenterBar` | `IconButton` | disabled, mismo tooltip | — | Nada | `H` ignorado |

**Estados**: sin jugadores = "Esperando jugadores…" con "0 unidos"; error de conexión = `ConnectionBanner` "Reconectando…"; límite del plan = el tope de participantes es de la Fase 8 (aviso "Llegaste al máximo de participantes de tu plan" en la tarjeta de unidos).

#### P4.5 — Presentación: intro, lectura y respuesta

**Mapa de zonas**:
- INTRO (0–3 s): reloj grande centrado (`PopIn`) + "¡Responde rápido para sumar más puntos!"; abajo a la derecha, barra "Únete con el código {código}".
- READING (3–6 s): título de la pregunta arriba (`AutoFitText`), `CountdownRing` de lectura a la derecha y "Mira tu celular".
- ANSWERING (6 s → fin): título arriba; a la derecha, `CountdownRing` mm:ss y círculo con la cantidad de respuestas (`OdometerNumber`); centro, `ChoiceResults` con todas las barras en 0 y sin números.
- ANSWERED (2 s): "¡Respondieron todos!" o "¡Se terminó el tiempo!" con `PopIn`; el timer se detiene y a los 2 s la pantalla pasa sola a REVEAL (P-124).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Botón principal "Cerrar respuestas" | Abajo a la izquierda, en ANSWERING | `Button` primary lg | normal, hover, focus, cargando | Clic | Pasa a ANSWERED al instante; las respuestas posteriores dan 409 | → |
| Botón principal "Mostrar respuesta" | Abajo a la izquierda, en ANSWERED | `Button` primary lg | normal, hover, focus, cargando | Clic (opcional) | Revela sin esperar los 2 s; si el job ya reveló, no hace nada (F4-17, F4-78) | → |
| Slide anterior | `PresenterBar` | `IconButton` ← | normal, disabled en la 1.ª slide | Clic | Sale de la ronda (F4-50) | ← |

**Estados**: sin respuesta correcta = pill `warning` "Esta pregunta no tiene respuesta correcta" (F4-06); recarga = snapshot con el timer correcto (F4-23); `CountdownRing` en `warning` con 5 s o menos.

#### P4.6 — Presentación: revelación

**Mapa de zonas**: llega sola, 2 s después de cerrarse las respuestas (P-124). Elegir respuesta = `ChoiceResults` con barras desde 0 y `RevealMarks` (✓ `success` en las correctas, ✗ `danger` en las otras). Escribir respuesta = hasta 5 tarjetas `ResponseCard` con su conteo (las aceptadas con ✓) y abajo "Respuesta correcta: …". Si hay explicación, no se muestra en vivo (es para la Fase 12).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Botón principal "Ranking" o "Siguiente" | Abajo a la izquierda | `Button` primary lg | normal, hover, focus, cargando | Clic | Va a la slide de ranking (o a la siguiente si "Agregar ranking" está apagado) | → |

**Estados**: nadie respondió = barras en 0 con ✓/✗ igual y "Nadie respondió esta pregunta".

#### P4.7 — Presentación: ranking y podio

**Mapa de zonas**:
- Ranking intermedio: título "Ranking"; hasta **10 filas** `Leaderboard` a lo ancho (top 10, P-126; puntos a la izquierda, barra, nombre y avatar a la derecha). Quien queda fuera del top 10 no aparece en pantalla y ve su posición en el celular. Debajo del nombre del más rápido, "el más rápido" en itálica `fg-muted`.
- Ranking final: primero el mismo conteo del top 10; después, **podio de 3 escalones** (P-126): 2.º a la izquierda, 1.º al centro y más alto, 3.º a la derecha. Cada escalón lleva el nombre arriba, el avatar grande sobre una barra `primary` suave y "{puntos} pts" debajo; el 1.º recibe el zoom de F4-48. Con 1 o 2 jugadores, solo los escalones que hay.
- Toda la animación (conteo y podio) se ve completa: no se puede saltar (P-125).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Botón principal "Siguiente" / "Terminar" | Abajo a la izquierda | `Button` primary lg | disabled mientras corre la animación (P-125), normal, hover, focus, cargando | Clic | Siguiente slide; en la última, termina la sesión (F4-56) | → (ignorado durante la animación) |

**Estados**: sin puntos = `EmptyState` "Todavía nadie sumó puntos" (F4-70); cargando = `Skeleton` de filas hasta recibir `LeaderboardPayload`; animando = botón principal deshabilitado y → ignorado hasta que termina (F4-79).

#### P4.8 — Celular: unión y espera

**Mapa de zonas** (375 px, `ParticipantShell`, márgenes de 24 px): avatar grande (~130 px) en círculo de color, nombre y avatar propuestos y editables (Fase 1, F1-29), botón "Unirme al quiz" a lo ancho. **Sin "Saltar"**: en el quiz el nombre es obligatorio (P-102). Si el participante se había unido como anónimo (`nickname` null, Fase 1), la misma pantalla aparece al llegar el lobby o cualquier slide del quiz, con el título "Elige un nombre para jugar" y el botón "Jugar". Luego: "Pregunta 1 de N", "¡Prepárate para jugar, {nombre}!" y el texto según el puntaje.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Nombre | Centro | `Input` + `CharCounterRing` (30) | normal, focus, error | Escribir | Valida R1.3 de la Fase 1 | Enter envía |
| "Unirme al quiz" / "Jugar" | Debajo | `Button` primary lg | disabled con el nombre vacío, normal, focus, cargando | Toque | Une (o guarda el nombre del anónimo) y muestra la fase actual del quiz | — |

**Estados**: error de nombre = "Escribe un nombre de 1 a 30 caracteres"; sin conexión = `ConnectionBanner`; anónimo que llega en ANSWERING = la pregunta sigue corriendo y, al confirmar el nombre, entra con el tiempo que queda (F4-83).

#### P4.9 — Celular: 3·2·1 y respuesta

**Mapa de zonas**: arriba, "Pregunta k de N" y el título; READING, número grande centrado (`QuizCountdown`). ANSWERING, `PointsBar` arriba con "1.000 pts" que baja a 500 (solo con puntaje por velocidad; con fijo, "1.000 pts" quieto) y, debajo, las opciones como `ChoiceCard` a lo ancho (radio `radius-xl`, separación 16 px) o, en Escribir respuesta, `Input` + botón "Enviar".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Opción | Lista | `ChoiceCard` | normal, press (0,98), focus, disabled tras responder | Toque | Envía al instante (F4-12) | — |
| Respuesta escrita | Centro | `Input` + `CharCounterRing` (200, P-116) | normal, focus, disabled tras enviar | Escribir | — | Enter envía |
| "Enviar" | Debajo del campo | `Button` primary lg | disabled vacío, normal, cargando | Toque | Envía y pasa a "Veamos tus resultados" | — |

**Estados**: error de red al enviar = reintento idempotente y `Toast` "No pudimos enviar tu respuesta. Reintentando…"; tarde = "Se terminó el tiempo" (409).

#### P4.10 — Celular: respondido, resultado y final

**Mapa de zonas**: respondido = "Veamos tus resultados" + "⏱ {X,XX} s para responder". Revelación = avatar (`PersonalResult`) con "¡Correcto! +{puntos}" o "Incorrecto" (o "No respondiste"); en Escribir respuesta, debajo, "Respuesta correcta: …". Ranking = "Cargando resultado…" con reloj → "Puesto X de N · P pts" (de `quiz.personal`, aunque esté fuera del top 10, P-126). Final = "¡Ganaste, {nombre}!" o "Puesto X de N", "{P} pts en total" y botón "Terminar"; luego la pantalla de fin (P4.11).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Terminar" | Abajo, a lo ancho | `Button` primary lg | normal, focus | Toque | Muestra la pantalla de fin (P4.11) | — |

**Estados**: ya respondió desde otra pestaña = "Ya respondiste · Cuenta tu primera respuesta" (F4-65); recarga = vuelve a la fase actual sin pedir el nombre (F4-66).

#### P4.11 — Celular: fin, calificación y "Ver los resultados" (P-128)

**Mapa de zonas** (375 px, `ParticipantShell`):
- Centro: avatar del participante, "¡Gracias por participar!" (`font-display`) y, debajo, el botón "Ver los resultados" a lo ancho (solo si corresponde, ver estados).
- Abajo: hoja inferior (`BottomSheet`) "¿Qué te pareció esta presentación?" con 5 estrellas grandes (≥ 44 px de área táctil cada una), el texto "Tu calificación ayuda a quien presenta a mejorar" en `fg-muted` y "Ahora no". Entra desde abajo con `motion.duration.layout` 1 s después de mostrarse la pantalla.
- Componente nuevo: `StarRating` (el DS no tiene un control de calificación; hace falta un grupo de 5 estrellas accesible como `radiogroup`).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Estrellas 1–5 | Hoja inferior | componente nuevo: `StarRating` | normal, press (0,95), focus, seleccionado (rellenas hasta la elegida, `warning`), cargando | Toque en la estrella k | Envía `stars = k`; la hoja muestra "¡Gracias por tu calificación!" y se cierra a los 1,5 s (F4-88) | ← / → cambian la selección, Enter envía |
| "Ahora no" | Hoja inferior, abajo | `Button` ghost | normal, focus | Toque | Cierra la hoja sin enviar nada; no vuelve a aparecer en esta sesión | Esc |
| "Ver los resultados" | Centro | `Button` secondary lg | normal, focus, cargando | Toque | Abre la página de resultados para participantes (Fase 7, P7.11) de esta sesión | — |

**Estados**:
- Link de resultados "Privado" (Fase 3, R3.10) o todas las slides con preguntas en modo "Privadas" (P-110): no se muestra "Ver los resultados".
- Ya calificó (o tocó "Ahora no") y recarga: la hoja no vuelve a aparecer.
- Error al enviar la calificación: `Toast` "No pudimos enviar tu calificación. Inténtalo de nuevo." y las estrellas quedan seleccionables.
- Calificación cerrada (más de 1 hora después de terminar): la hoja no aparece.
- Vista previa (P-112): la hoja aparece pero no envía nada; "Ver los resultados" queda deshabilitado con el tooltip "No disponible en la vista previa".

### Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional. Las reglas de puntaje, comparación de texto y desempate están en la sección "Reglas de negocio" de arriba.

#### F4.1 — Armar el quiz

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F4-01 | El catálogo de slides | Se crea "Elegir respuesta" | Queda con 3 opciones y **la primera marcada como correcta** (igual que la referencia), 30 s, puntaje por velocidad y ranking activado; se inserta sola la slide "Ranking del quiz" | I | `quiz-editor.int › defaults select` |
| F4-02 | Se crea "Escribir respuesta" | — | Queda con la lista de respuestas aceptadas vacía, 30 s y puntaje fijo. El lienzo muestra "No hay respuesta correcta" | I, E | `quiz-editor.int › defaults type` |
| F4-03 | "Agregar ranking" activado | Se guarda | Se inserta la slide "Ranking del quiz" después de la pregunta, con `leaderboardForQuestionId` = esa pregunta. Al desactivarlo, se borra si no tiene otro uso | I | `quiz-editor.int › leaderboard slide` |
| F4-04 | Varias preguntas de quiz seguidas con ranking | Se mira el editor | Hay una slide de ranking después de **cada** pregunta (P-17), cada una con su `leaderboardForQuestionId`; la de la última tiene `final=true` (zoom al ganador) | I | `quiz-editor.int › ranking por pregunta` |
| F4-05 | Tiempo para responder de 4 s o de 301 s | Se guarda | 400 (el máximo es 300 s, P-116) | U | `contracts › QuizConfig` |
| F4-06 | "Elegir respuesta" sin ninguna correcta | Se presenta | El presentador ve el aviso "Esta pregunta no tiene respuesta correcta" y puede continuar; nadie suma puntos | E, I | `quiz.int › sin correcta` |
| F4-07 | Una pregunta con respuestas | Se intenta cambiar cuál es la correcta | 409 `RESULTS_LOCK` (ResultsLockPolicy) | I | `results-lock-policy.spec › correcta` |
| F4-08 | Respuestas aceptadas repetidas o vacías | Se guardan | Se descartan las vacías y se deduplican por clave normalizada | U | `type-answer-config.spec` |

#### F4.2 — Lobby + 6 fases

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F4-09 | Un quiz en lobby | Se unen participantes | La pantalla muestra "Pregunta 1 de N", "Esperando jugadores…" y "N unidos" con avatares. Con `accountRequired` (evaluación en vivo), el nombre es el de la cuenta y no se pide avatar obligatorio | E | `quiz.e2e › lobby` |
| F4-10 | "Empezar quiz" | Se toca | INTRO (3 s) → READING (3 s) → ANSWERING (a los 6 s del toque), por jobs, cada uno con `quiz.phase` y `startsAt`/`endsAt` del servidor. Corregido el 27-nov: la referencia mide 3 s de intro, no 2 | I (FakeClock) | `quiz-round.int › secuencia` |
| F4-11 | READING | El participante mira el celular | Ve la pregunta y 3 · 2 · 1, sin opciones. Una respuesta enviada por API da 409 | E, I | `quiz-round.int › no responde en lectura` |
| F4-12 | ANSWERING | El participante responde | Un toque envía (sin botón Enviar) y ve "Veamos tus resultados · X s" | E | `quiz.e2e › responder` |
| F4-13 | ANSWERING | Se intenta responder dos veces | La segunda da 409 (una respuesta por pregunta, aunque `allowResponseChange` esté activo) | I | `quiz.int › una sola` |
| F4-14 | Todos los participantes **presentes** respondieron | La última respuesta | Pasa a ANSWERED de inmediato: "¡Respondieron todos!" y el timer se corta | I | `quiz-round.int › todos respondieron` |
| F4-15 | Un participante unido pero desconectado (sin presencia hace 30 s) | Todos los demás responden | Igual pasa a ANSWERED (cuenta la presencia, no los unidos) | I | `quiz-round.int › presencia` |
| F4-16 | Termina el tiempo | Corre el job | Pasa a ANSWERED aunque falten respuestas y, 2 s después, a REVEAL sin intervención del presentador (P-124) | I | `quiz-round.int › timeout` |
| F4-17 | ANSWERED | Pasan 2 s (job `quiz.reveal.auto`) o el presentador toca "Mostrar respuesta" | REVEAL: `quiz.revealed` público con las correctas y los conteos, y `quiz.personal` a cada participante | I | `quiz-reveal.int` |
| F4-18 | REVEAL | Se mira la pantalla | Barras animadas, ✓ verde en las correctas y ✗ en el resto | E | `quiz.e2e › reveal` |
| F4-19 | REVEAL | El participante mira el celular | Ve "¡Correcto! +862" o "Incorrecto", y quien no respondió, "No respondiste" | E | `quiz.e2e › resultado personal` |
| F4-20 | El ranking siguiente | Se avanza | LEADERBOARD con el top 10, los deltas, "el más rápido" y, en el final, podio de 3 con zoom al ganador (P-126) | E | `quiz.e2e › ranking` |
| F4-21 | El ranking final | El participante mira el celular | "Puesto X de N · P pts" o "¡Ganaste, {nombre}!" con "Terminar" | E | `quiz.e2e › final participante` |
| F4-22 | Una transición inválida (por ejemplo REVEAL antes de ANSWERED) | Se intenta por API | 409 `INVALID_QUIZ_TRANSITION` "Esa acción no corresponde en este momento del quiz" | U, I | `quiz-round.spec › transiciones` |
| F4-23 | El presentador recarga en cualquier estado | Vuelve | Retoma el estado actual con el timer correcto (snapshot) | E | `quiz.e2e › recarga presentador` |

#### F4.3 — Puntaje y comparación

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F4-24 | Puntaje por velocidad, T = 30 s | Correcta en 0 s / 8,24 s / 30 s | 1000 / 862 / 500 | U | `time-based-scoring.spec` |
| F4-25 | Respuesta incorrecta | Cualquier tiempo | 0 | U | `time-based-scoring.spec › incorrecta` |
| F4-26 | Puntaje fijo | Correcta en cualquier tiempo | 1000 | U | `fixed-scoring.spec` |
| F4-27 | Varias correctas (A y C) | Se elige solo A / A y C / A, B y C | 0 / puntaje completo / 0 | U | `choice-matcher.spec` |
| F4-28 | El reloj del cliente adelantado 5 s | Responde | El puntaje se calcula con el reloj del servidor; el reloj del cliente no influye | I | `quiz.int › reloj del servidor` |
| F4-29 | Respuestas aceptadas ["Buenos Aires"] | Se envían "buenos aires", "Buenos Aires.", "buenos aries" y "Rosario" | Las tres primeras aceptan ("aries" es una transposición: OSA = 1); "Rosario" no | U | `text-answer-matcher.spec` |
| F4-30 | Una respuesta aceptada de 4 caracteres ("Lima") | Se envía "Lina" | No se acepta (Levenshtein solo para 6 caracteres o más) | U | `text-answer-matcher.spec › cortas` |
| F4-31 | Escribir respuesta, en la revelación | Se mira la pantalla | Muestra las 5 respuestas más frecuentes como tarjetas con su conteo (las aceptadas con fondo `success` suave y ✓) y, debajo, "Respuesta correcta: {aceptadas separadas por coma}" | E | `type-answer.e2e › reveal` |

#### F4.4 — Ranking y llegada tarde

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F4-32 | Dos jugadores con los mismos puntos | Se arma el ranking | Gana el de menor tiempo total en sus respuestas correctas; si siguen empatados, el que se unió primero | U | `leaderboard.spec › desempate` |
| F4-33 | Un participante que entra en la pregunta 3 | Juega | Suma desde la 3, con 0 en las anteriores, y aparece en el ranking. Si la sesión tiene `accountRequired` (evaluación en vivo), las preguntas 1 y 2 quedan "Sin responder", no como incorrectas con 0 puntos | I | `quiz.int › tardío` |
| F4-34 | 200 jugadores | Se calcula el ranking | Correcto y en < 200 ms | I, NF | `leaderboard.int › 200` |
| F4-35 | Un quiz repetido en una sesión nueva | Se juega | El ranking es por sesión: no arrastra puntos de sesiones anteriores | I | `leaderboard.int › por sesión` |

#### F4.5 — Seguridad y sincronización

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F4-36 | Antes de REVEAL | Se inspeccionan todos los eventos públicos, el snapshot y `slide.changed` | Ninguno contiene `correct`, `acceptedAnswers` ni el puntaje de otro | I | `quiz-leak.int` |
| F4-37 | `quiz.personal` | Se publica | Solo lo recibe el canal `session.{id}.p.{participantId}` de ese participante | C, I | `realtime-gateway.contract › canal personal` |
| F4-38 | La barra de puntos del celular | Se mide contra el servidor | Desfasaje < 200 ms con `serverTimeOffset` | E, NF | `points-bar.e2e › sync` |
| F4-39 | 200 jugadores en REVEAL | Se envían los `quiz.personal` | Todos llegan en < 2 s (lotes de 200) | NF | `load › reveal-200` |
| F4-40 | Un tema de música elegido (P-127) | El presentador interactúa | Suena ese tema en la pantalla grande (nunca en el celular) y se puede silenciar | E (manual) | `checklist › música` |


#### Motion y comportamiento visual

Valores de [[Sistema de diseño y biblioteca de componentes]]: las tolerancias son ±10 % salvo que se indique otra cosa. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F4-41 | INTRO | Empieza | El ícono de reloj entra con `PopIn` y el texto con `FadeInText` (500 ms); en el celular, igual | E | `quiz.motion.e2e › intro` |
| F4-42 | INTRO → READING | Cambia | El bloque de intro escala `motion.scale.intro` (0,77)→1 con translateX `motion.distance.intro` (48 px)→0 en `motion.duration.layout` `ease-in-out`; la pregunta aparece con fade `motion.duration.fast`; el anillo "Mira tu celular" y el timer "00:30" con `FadeInText` | E | `quiz.motion.e2e › lectura` |
| F4-43 | READING en el celular | Cuenta 3·2·1 | Cada número entra con `PopIn` y dura 1 s | E | `quiz.motion.e2e › 321` |
| F4-44 | ANSWERING | Avanza el tiempo | `PointsBar` baja lineal de 1000 a 500 sincronizada con el servidor; las tarjetas de opción hacen press scale 0,98 | E | `quiz.motion.e2e › puntos` |
| F4-45 | Todos respondieron | Pasa a ANSWERED | "¡Respondieron todos!" entra con `PopIn`; el contador de respuestas con `OdometerNumber` | E | `quiz.motion.e2e › todos` |
| F4-46 | REVEAL | Se revela | Barras con `ChoiceResults` (750 ms) y ✓/✗ con `RevealMarks` escalonados 40 ms; en el celular, avatar `PopIn` (~950 ms) + "¡Correcto! +862" con `FadeInText` | E | `quiz.motion.e2e › reveal` |
| F4-47 | LEADERBOARD | Se muestra | Las barras crecen en 750 ms `ease`; si cambia el orden, las filas se reacomodan con el preset `listReorder` (600 ms); el delta "+N" aparece con fade 150 ms y se suma al total con `OdometerNumber` | E | `quiz.motion.e2e › ranking` |
| F4-48 | El ranking final | Se muestra | Después de las barras, zoom al ganador (escala 1→1,6 con `spring.pop`) y su nombre con `FadeInText` | E | `quiz.motion.e2e › ganador` |


#### F4.6 — Correcciones y cobertura de la revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F4-49 | Una pregunta de Escribir respuesta con 0 respuestas aceptadas | Se juega | Se muestra "Esta pregunta no tiene respuesta correcta"; todas las respuestas quedan `correct=false` y suman 0 puntos | U, I | `text-answer-matcher.spec › sin aceptadas` |
| F4-50 | Una pregunta en READING o ANSWERING | El presentador hace `go-to` a otra slide | La ronda se cierra (ANSWERED), se cancelan sus jobs y queda revelada (REVEAL) sin mostrarse ni enviar `quiz.personal`; no se otorgan puntos a respuestas posteriores. Al volver se ve en REVEAL (F4-53) | I | `quiz-round.int › salir a mitad` |
| F4-51 | Un quiz de 3 preguntas | Se llega a cada una | Cada pregunta arranca en INTRO | I | `quiz-round.int › intro por pregunta` |
| F4-52 | Una ronda ya iniciada | Se llama a `start` otra vez | 409 `INVALID_QUIZ_TRANSITION`; no se reinicia el tiempo | I | `quiz-round.int › start doble` |
| F4-53 | Una pregunta ya jugada | El presentador vuelve a ella | Se muestra en REVEAL con los mismos conteos; no acepta respuestas | I, E | `quiz-round.int › volver` |
| F4-54 | El editor de una pregunta de quiz | Se marcan varias correctas desde la barra | Se guardan todas. Con `ALL_OR_NOTHING` (default) acierta solo quien elige exactamente esas; con `PROPORTIONAL`, 2 de 3 correctas y 0 incorrectas da 2/3 del puntaje, y 1 correcta + 1 incorrecta de 3 da 0 (P-35) | U, I, E | `quiz-scoring.spec › varias correctas` |
| F4-55 | Un participante en un quiz de N preguntas | Mira el celular | Ve "Pregunta k de N" | E | `quiz-participant.e2e › progreso` |
| F4-56 | La última slide del quiz | El presentador toca "Terminar" | La sesión termina y los celulares muestran la pantalla de fin: "¡Gracias por participar!", la calificación y "Ver los resultados" cuando corresponde (P4.11, P-128) | E | `quiz.e2e › terminar` |
| F4-57 | El editor de Escribir respuesta | Se usa "+ Agregar respuesta" y el tacho | Agrega hasta 10 respuestas aceptadas y borra la elegida; con 10, el botón se oculta | E | `quiz-editor.e2e › respuestas aceptadas` |
| F4-58 | Una pregunta de quiz con resultados | Se abre el selector de tipo | Solo los tipos de quiz quedan habilitados (R2.7, 409 `RESULTS_LOCK` para el resto) | E, I | `quiz-editor.e2e › tipos con resultados` |


#### F4.7 — Pantallas en detalle (relevamiento 27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F4-59 | Un quiz en vivo | El presentador mira el botón principal en cada fase | Dice "Empezar quiz" (lobby), está deshabilitado en INTRO y READING, dice "Cerrar respuestas" (ANSWERING), "Mostrar respuesta" (ANSWERED, opcional porque a los 2 s se revela solo, P-124), "Ranking" o "Siguiente" (REVEAL) y "Terminar" en el ranking final, deshabilitado mientras corre la animación del ranking (P-125); → ejecuta lo mismo | E | `quiz-presenter.e2e › botón de fase` |
| F4-60 | ANSWERING con 20 s restantes | El presentador toca "Cerrar respuestas" o → | La ronda pasa a ANSWERED de inmediato, se cancela el job de fin y una respuesta posterior da 409; no avanza de slide | I, E | `quiz-round.int › cerrar antes` |
| F4-61 | Lobby o pregunta de quiz | El presentador pulsa `1`–`5`, `8`, `9` o `H` | No pasa nada; los botones de cuenta regresiva y ocultar respuestas están deshabilitados con el tooltip "No disponible durante el quiz" | E | `quiz-presenter.e2e › atajos deshabilitados` |
| F4-62 | READING en el celular | Pasan los 3 s | Los números 3, 2 y 1 aparecen a 1 s ±100 ms de distancia y las opciones entran con fade `motion.duration.fast` (150 ms) al empezar ANSWERING | E | `quiz-participant.e2e › cuenta y opciones` |
| F4-63 | El presentador toca "Empezar quiz" / termina el tiempo / se revela (sola o con "Mostrar respuesta") | Se mide en el celular | INTRO llega en ≤ 500 ms p95, ANSWERED en ≤ 500 ms p95 y el resultado personal en ≤ 1 s p95 (la referencia mide 0,2 s, 0,48 s y 1–2 s) | NF | `load › quiz-phase-latency` |
| F4-64 | Elegir respuesta en el editor | Se escribe 400 o 2 en "Tiempo para responder" y se sale del campo | Se ajusta a 300 o a 5 y aparece la ayuda "Ajustamos el tiempo a {valor} s (entre 5 y 300)" (P-114, P-116); la API sigue rechazando con 400 un valor fuera de rango (F4-05) | U, E | `quiz-editor.e2e › ajuste de tiempo` |
| F4-65 | Un participante que ya respondió | Responde otra vez desde otra pestaña con la misma identidad | La API da 409 y el celular muestra "Ya respondiste · Cuenta tu primera respuesta" | E | `quiz-participant.e2e › segunda pestaña` |
| F4-66 | Un participante en ANSWERING sin responder | Recarga la página | Vuelve a la misma pregunta sin pedir el nombre, con la `PointsBar` en el valor que corresponde al reloj del servidor; si ya había respondido, ve "Veamos tus resultados" | E | `quiz-participant.e2e › recarga` |
| F4-67 | Una pregunta con puntaje fijo | El celular muestra la espera y la respuesta | Dice "Toda respuesta correcta suma 1.000 puntos" y la `PointsBar` queda quieta en 1.000; con puntaje por velocidad dice "Cuanto más rápido respondas, más puntos ganas" | E | `quiz-participant.e2e › texto por puntaje` |
| F4-68 | Escribir respuesta en el celular | El campo está vacío / se escribe y se pulsa Enter | "Enviar" está deshabilitado / se envía igual que con el botón; el campo no acepta más de 200 caracteres (P-116) | E | `type-answer.e2e › enviar` |
| F4-69 | Escribir respuesta, en la revelación | El participante mira el celular | Ve "¡Correcto! +N" o "Incorrecto" y, debajo, "Respuesta correcta: {aceptadas}" | E | `type-answer.e2e › resultado personal` |
| F4-70 | Un ranking sin nadie con puntos (nadie respondió o nadie acertó) | Se muestra en vivo | `EmptyState` "Todavía nadie sumó puntos"; en el editor, la slide muestra "Todavía no hay resultados" | E | `quiz.e2e › ranking vacío` |
| F4-71 | Un ranking intermedio | Se muestra | Las barras parten del total anterior; a los 0,7 s ±100 ms aparece "+N" dentro de la barra y se transfiere al total con `OdometerNumber`; toda la animación termina en ≤ 5 s y no se puede saltar (P-125). Mientras tanto, el celular muestra "Cargando resultado…" y después "Puesto X de N · P pts" | E | `quiz.motion.e2e › transferencia` |
| F4-72 | El ranking final | Se muestra | Primero el conteo de puntos del top 10 (≤ 5 s) y después el podio de 3 escalones (2.º, 1.º, 3.º): nombre arriba, avatar grande sobre la barra y "{P} pts" debajo, con el zoom de F4-48 sobre el 1.º (P-126) | E | `quiz.motion.e2e › podio` |
| F4-73 | La slide "Ranking del quiz" en el editor | Se abre el panel | Solo tiene Diseño e Instrucciones para unirse (apagadas por defecto); no tiene ajustes de quiz | E | `quiz-editor.e2e › panel ranking` |
| F4-74 | Escribir respuesta en el editor | Hay una sola fila de respuesta aceptada | El tacho está deshabilitado; con dos o más, se habilita. Cada fila tiene `CharCounterRing` de 150 (P-116) | E | `quiz-editor.e2e › tacho` |
| F4-75 | Una pregunta nueva de Elegir respuesta | Se mira el panel | "Música del quiz" dice "Sin música", sin el botón "Escuchar", y "Varias correctas" no se ve hasta marcar una segunda correcta | E | `quiz-editor.e2e › defaults panel` |
| F4-76 | Una pregunta de Elegir respuesta sin ninguna correcta | Se mira el editor | Aparece bajo el lienzo el aviso "Marca al menos una respuesta correcta para que alguien sume puntos"; se puede presentar igual (F4-06) | E | `quiz-editor.e2e › sin correcta` |


#### F4.8 — Decisiones del 27-nov (P-102 a P-128)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F4-77 | Una ronda en ANSWERING | Termina por tiempo, porque respondieron todos o porque el presentador toca "Cerrar respuestas" | Pasa a ANSWERED y, a los 2 s ±100 ms, el job `quiz.reveal.auto` la pasa a REVEAL: publica `quiz.revealed` y los `quiz.personal` sin que el presentador haga nada (P-124) | I (FakeClock), E | `quiz-round.int › revelado automático` |
| F4-78 | Una ronda en ANSWERED | El presentador toca "Mostrar respuesta" antes de los 2 s, o justo cuando el job ya reveló | En el primer caso revela al instante y cancela el job; en el segundo, responde 200 sin efecto. Siempre sale un solo `quiz.revealed` por pregunta | I | `quiz-round.int › revelado idempotente` |
| F4-79 | Un ranking intermedio o final animándose | El presentador pulsa → o toca el botón principal | No pasa nada: el botón está deshabilitado y → se ignora hasta que termina la animación (en el final, también el podio); después se habilita (P-125) | E | `quiz-presenter.e2e › ranking sin saltar` |
| F4-80 | Un quiz con 25 jugadores | Se muestra un ranking intermedio | La pantalla muestra 10 filas; `LeaderboardPayload.entries` trae como máximo 10 y `totalPlayers = 25`. El jugador 14.º ve en su celular "Puesto 14 de 25 · P pts" (P-126) | I, E | `leaderboard.int › top 10` |
| F4-81 | Un ranking final con 5, 2 y 1 jugadores | Se muestra el podio | Con 5: tres escalones (2.º a la izquierda, 1.º al centro y más alto, 3.º a la derecha). Con 2: solo 1.º y 2.º. Con 1: solo el 1.º (P-126) | E | `quiz.motion.e2e › podio por cantidad` |
| F4-82 | Un participante que se unió con "Saltar" (anónimo) | El presentador llega al lobby del quiz | El celular muestra "Elige un nombre para jugar", sin "Saltar" y con "Jugar" deshabilitado mientras el nombre está vacío. Hasta que elige nombre, responder por API da 409 `QUIZ_NAME_REQUIRED` (P-102) | I, E | `quiz-participant.e2e › nombre obligatorio` |
| F4-83 | Un anónimo que llega a una pregunta en ANSWERING | Elige su nombre a los 10 s de una pregunta de 30 s | Entra a la pregunta con 20 s restantes y la `PointsBar` en el valor que marca el reloj del servidor; la latencia se mide desde el inicio de ANSWERING, no desde que eligió el nombre | E | `quiz-participant.e2e › nombre en mitad de pregunta` |
| F4-84 | La slide actual es del quiz / no es del quiz | Alguien se une con el código | La pantalla de nombre no tiene "Saltar" / tiene "Saltar" como en la Fase 1 (P-102) | E | `quiz-participant.e2e › unirse con quiz` |
| F4-85 | Una respuesta aceptada de 150 y otra de 151 caracteres; una respuesta escrita de 200 y otra de 201 | Se guardan o se envían | Las de 150 y 200 se aceptan; las de 151 y 201 dan 400 (P-116) | U, C | `contracts › límites del quiz` |
| F4-86 | El panel Quiz de una pregunta | Se elige "Suspenso" en "Música del quiz" y se toca ▶ | Suenan 10 s del tema en el editor y ■ lo corta; cambiar de tema corta el anterior. Al presentar, suena "Suspenso" en la pantalla grande (P-127) | E | `quiz-editor.e2e › música` |
| F4-87 | Los tres temas de música del repositorio | Se revisa antes de publicar | Cada archivo tiene su entrada en `assets/audio/quiz/LICENSES.md` con licencia CC0 o dominio público y la fuente verificada; ninguno viene de la referencia (P-5, P-174) | E (manual) | `checklist › licencias de música` |
| F4-88 | La sesión terminó y el celular muestra "¡Gracias por participar!" | Pasa 1 s y el participante toca la 4.ª estrella | Sube la hoja de calificación; al tocar se envía `stars = 4`, la hoja dice "¡Gracias por tu calificación!" y se cierra a los 1,5 s. Al recargar no vuelve a aparecer (P-128) | E | `quiz-participant.e2e › calificar` |
| F4-89 | La hoja de calificación abierta | Se toca "Ahora no" o Esc | Se cierra sin enviar nada y no vuelve a aparecer en esa sesión | E | `quiz-participant.e2e › no calificar` |
| F4-90 | La pantalla de fin | El link de resultados es "Público" y hay al menos una slide con preguntas que no está en "Privadas" / el link es "Privado" / todas están en "Privadas" | Se ve "Ver los resultados" y abre P7.11 de la Fase 7 / no se ve / no se ve (P-110, P-128) | E | `quiz-participant.e2e › ver resultados` |
| F4-91 | La vista previa con respuestas de prueba (P-112) | Se llega a la pantalla de fin y se califica | La hoja aparece pero no hace ningún request; "Ver los resultados" está deshabilitado con el tooltip "No disponible en la vista previa" | E | `preview.e2e › fin del quiz` |


#### Decisiones 27-nov (P-171 a P-177)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F4-92 | Un archivo de audio en `assets/audio/quiz/` sin entrada en `LICENSES.md`, o con una entrada sin título, autor, fuente, licencia o fecha de verificación | Corre el build | El chequeo `check-audio-licenses` falla nombrando el archivo y el campo que falta; con las tres entradas completas, pasa (P-174) | I | `check-audio-licenses.spec › falta licencia` |
| F4-93 | Una entrada de `LICENSES.md` con una licencia distinta de `CC0-1.0` o `Public Domain` | Corre el build | El chequeo falla con "Licencia no permitida para la música del quiz" (P-174) | I | `check-audio-licenses.spec › licencia no permitida` |
| F4-94 | La presentación de un quiz con "Suspenso" | La pantalla grande reproduce el tema | El audio se pide al origen de Tribu (`assets/audio/quiz/`), nunca a un dominio externo (P-174) | E | `quiz-music.e2e › origen propio` |

## Patrones de diseño usados

- **State Machine**: `QuizRound`, con estados `INTRO → READING → ANSWERING → ANSWERED → REVEAL → LEADERBOARD`. Las transiciones las disparan el presentador o jobs programados (`quiz.reading.end`, `quiz.answering.end` y `quiz.reveal.auto`, este último a 2 s de entrar en ANSWERED, P-124) en el `JobScheduler`. ANSWERED → REVEAL es automática; REVEAL → LEADERBOARD sigue siendo manual. Cada transición emite `quiz.phase` con `startsAt` y `endsAt`.
- **Strategy (dos ejes)**:
  - `ScoringStrategy`: `TimeBasedScoring` y `FixedScoring`.
  - `AnswerMatcher`: `ChoiceMatcher` y `TextAnswerMatcher`, con normalización y Damerau-Levenshtein restringida (OSA).
- **Reutiliza**: `QuestionTypeHandler` (dos handlers nuevos: `SelectAnswerHandler` y `TypeAnswerHandler`), el `JobScheduler` de la Fase 3 y `ResultsLockPolicy` de la Fase 2 (con respuestas, la correcta no se puede cambiar).
- **Value Objects**: `Score` (entero ≥ 0) y `ResponseLatency` (ms medidos por el servidor).

## Contratos

```ts
export const QuizMusic = z.enum(['NONE', 'UPBEAT', 'SUSPENSE', 'CALM'])
export const QuizConfig = z.object({ timeLimitSeconds: z.number().int().min(5).max(300), scoring: z.enum(['TIME_BASED', 'FIXED']), leaderboard: z.boolean(), music: QuizMusic.default('NONE'), explanation: z.string().max(500).nullable() })
export const TypeAnswerConfig = QuizConfig.extend({ acceptedAnswers: z.array(z.string().min(1).max(150)).min(0).max(10) })
export const TypeAnswerResponse = z.object({ text: z.string().trim().min(1).max(200) })
export const QuizPhasePayload = z.object({ questionId: z.string().uuid(), phase: z.enum(['INTRO', 'READING', 'ANSWERING', 'ANSWERED', 'REVEAL', 'LEADERBOARD']), startsAt: z.string().datetime(), endsAt: z.string().datetime().nullable(), serverNow: z.string().datetime() })
export const QuizRevealPayload = z.object({ questionId: z.string().uuid(), correctChoiceIds: z.array(z.string().uuid()), acceptedAnswers: z.array(z.string()).optional(), counts: z.record(z.string(), z.number()) })
export const PersonalResultPayload = z.object({ correct: z.boolean(), points: z.number().int(), totalPoints: z.number().int(), rank: z.number().int(), of: z.number().int(), latencyMs: z.number().int() })
export const LeaderboardPayload = z.object({ entries: z.array(z.object({ participantId: z.string().uuid(), nickname: z.string(), avatarKey: z.string(), score: z.number().int(), delta: z.number().int(), rank: z.number().int(), fastest: z.boolean() })).max(10), totalPlayers: z.number().int(), final: z.boolean() })
```

`quiz.personal` se publica en un canal por participante, `session.{id}.p.{participantId}`. El `RealtimeTokenIssuer` agrega ese canal al token del participante. Su `rank` y `of` son los que muestra el celular en el ranking, porque `LeaderboardPayload` solo trae el top 10 (P-126); en el final, el podio son las 3 primeras `entries`.

Errores nuevos: 409 `QUIZ_NAME_REQUIRED` "Elige un nombre para jugar" (P-102). La calificación de la sesión (`SessionRatingRequest`) y la página de resultados para participantes son contratos de la Fase 7.

## Backend

### Schema (migración `0004_quiz`)

```ts
quizRound: sessionId + questionId pk, phase varchar(12), answeringStartedAt timestamptz null, answeringEndsAt timestamptz null, revealedAt timestamptz null
quizScore: sessionId → liveSession, participantId → participant, questionId → question, points int, latencyMs int, correct boolean; pk (sessionId, participantId, questionId)
choice +=  correct boolean default false
index quizScore(sessionId, participantId)
```

### Endpoints

| Método | Ruta | Use case |
|---|---|---|
| POST | `/api/live/sessions/:id/quiz/:questionId/start` | `StartQuizRound` (INTRO → READING → ANSWERING, programado) |
| POST | `/api/live/sessions/:id/quiz/:questionId/reveal` | `RevealQuizRound` (manual; el job `quiz.reveal.auto` usa el mismo use case; idempotente por `revealedAt`) |
| GET | `/api/live/sessions/:id/leaderboard` | `GetLeaderboard` |
| POST | `/api/v/:voteKey/questions/:questionId/responses` | `SubmitResponse` (sin cambios de firma; el handler del quiz calcula `latencyMs` con `clock.now() - answeringStartedAt`) |

### Lógica

- **`SubmitResponse`, para tipos de quiz**:
  1. rechaza si la ronda no está en `ANSWERING` o si `now > answeringEndsAt`, y con 409 `QUIZ_NAME_REQUIRED` si el participante tiene `nickname` null (P-102);
  2. calcula el puntaje con la estrategia y guarda `quizScore` en la misma transacción;
  3. si `respondedCount == presenceCount`, programa la transición a `ANSWERED` de inmediato;
  4. toda entrada a `ANSWERED` (tiempo, todos o manual) programa `quiz.reveal.auto` a +2 s (P-124);
  5. si la sesión pertenece a una evaluación (Fase 12), también escribe `assessmentAnswer` a partir del snapshot.
- **`RevealQuizRound`**: si `revealedAt` ya tiene valor, no hace nada; si no, lo marca, cancela el job pendiente y publica `quiz.revealed` en el canal público y `quiz.personal` a cada participante (en lotes de 200 para no saturar).
- **`GetLeaderboard`**: suma por participante con `rank() over (order by score desc, totalLatency asc, joinedAt asc)` y devuelve el top 10 con `totalPlayers` (P-126).
- La presencia la mantiene `KeyValueStore` (Fase 1), que es lo que permite saber si respondieron todos.

## Frontend

- **Editor**: ajustes del quiz en el panel, marca de correcta en la barra de cada opción y lista de respuestas aceptadas para Escribir respuesta.
- **Presentación**:
  - `QuizStage`: renderiza según `quiz.phase`.
  - `AnswerTimer`, `ResponseCounter` y `RevealBars`.
  - `Leaderboard`: layout animation de Motion para el reordenamiento, contador numérico animado y zoom al ganador en el ranking final.
  - Música opcional con `<audio>` que arranca tras la interacción del presentador, con el tema elegido (`music`, P-127). Los tres archivos (CC0 o dominio público, P-174) viven en `assets/audio/quiz/`, servidos desde Tribu, con su entrada en `assets/audio/quiz/LICENSES.md`; un chequeo del build (`check-audio-licenses`) falla si falta alguna (F4-92).
  - El botón principal queda deshabilitado mientras corre la animación del ranking (P-125).
- **Participante**:
  - `QuizCountdown` (3 · 2 · 1), `PointsBar` (requestAnimationFrame sincronizado con `endsAt` y el offset del servidor), `QuizChoiceCards` y `TypeAnswerInput`.
  - `PersonalResult`, con vibración (`navigator.vibrate`) si está disponible.
  - `QuizNameGate`: pide el nombre al anónimo antes de cualquier slide del quiz (P-102).
  - `SessionEndScreen` con `StarRating` en un `BottomSheet` y "Ver los resultados" (P-128).
- **`serverTimeOffset`**: se calcula con cada `quiz.phase` (`serverNow` comparado con `Date.now()`) y se suaviza con una media móvil.

## Observabilidad

- **Logs INFO**: `quiz.phase` (`sessionId`, `questionId`, fase y causa: timer, todos respondieron, manual o automática) y `quiz.revealed` (correctas, total y mediana de latencia).
- **Métricas**:
  - `tribu.quiz.answer_latency_ms` (histograma);
  - `tribu.quiz.late_responses_rejected` (counter);
  - `tribu.quiz.personal_fanout_ms` (histograma).

## Tests

- **Unitarios**:
  - `TimeBasedScoring` en 0 s (1000), en el límite (500), a 8,24/30 s (862) y con respuesta incorrecta (0).
  - `FixedScoring`.
  - `TextAnswerMatcher` con los casos de CA6 y "Rosario".
  - `QuizRound`: transiciones válidas e inválidas.
  - Desempate del ranking.
- **Integración**:
  - una respuesta 1 ms tarde da 409;
  - con todos respondidos, la ronda pasa a `ANSWERED` antes del timer;
  - los payloads previos a la revelación no contienen `correct` (inspección del `InMemoryRealtimeGateway`);
  - una carga de 200 jugadores da un ranking correcto.
- **E2E**: un quiz de 2 preguntas con 2 participantes; uno responde rápido y bien, el otro mal. El ranking final muestra al ganador correcto y los deltas.

## Verificación

- [ ] Correr el quiz con 50 participantes simulados y medir el desfasaje de la barra de puntos (CA7).
- [ ] Revisar en las DevTools que ningún evento previo a la revelación revela la respuesta correcta (CA3).
- [ ] Probar la música y la vibración en un celular real.
- [ ] Verificar la procedencia CC0 o de dominio público de los tres temas y registrarla en `assets/audio/quiz/LICENSES.md` antes de publicar (P-5, P-127, P-174).

## Visto en la referencia, sin decidir

Para que Gabriel lo decida; no se implementa hasta que haya una decisión.

- **Tiempo de hasta 300 s** (Tribu: 120 s) con ajuste silencioso al máximo. → **Decidido: P-116** (hasta 300 s; el ajuste se muestra con texto de ayuda, P-114).
- **Respuestas aceptadas de hasta 150 caracteres** (Tribu: 60) y respuesta del participante de hasta 200. → **Decidido: P-116**.
- **Revelación automática al terminar el tiempo**: la referencia revela sola; Tribu pasaba a ANSWERED y revelaba el presentador. → **Decidido: P-124** (revela sola a los 2 s).
- **Tres temas de música** a elegir; Tribu solo tenía música sí/no. → **Decidido: P-127** (tres temas propios o licenciados, P-5); procedencia: **Decidido: P-174** (pistas CC0 o de dominio público con registro de licencias).
- **Calificar la presentación** (5 estrellas) en el celular al terminar. → **Decidido: P-128**.
- **"Ver los resultados"** desde el celular al terminar el quiz. → **Decidido: P-128** (respeta el link "Privado" y el modo "Privadas", P-110).
- **Saltar la animación del ranking** con → (hallazgo 14 del relevamiento). → **Decidido: P-125** (no se puede saltar).
- **Cuántas filas muestra el ranking intermedio y cómo es el podio con 3 jugadores**: no se pudo relevar (había un solo jugador). → **Decidido: P-126** (top 10, posición propia en el celular, podio de 3).
