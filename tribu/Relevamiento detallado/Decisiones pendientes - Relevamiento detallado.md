---
proyecto: tribu
tipo: decisiones pendientes
estado: vigente (27-nov-2026)
---

# Decisiones pendientes — Relevamiento detallado

Al pasar el relevamiento detallado de la referencia a las specs, cada fase dejó una sección "Visto en la referencia, sin decidir" y algunos agentes tomaron supuestos propios para no frenar la escritura. Este documento junta todo eso en preguntas para ti, sin repetir lo que el [[Indice]] ya decidió (P-1 a P-101).

Cómo leerlo:
- Las preguntas van en **tandas** según cuándo se construye lo que tocan: la tanda 1 bloquea R0a a R2a; la 3 puede esperar.
- Cada ítem trae opciones y una marcada como **Recomendado**. Si estás de acuerdo con la recomendación, alcanza con un "ok DP-xx".
- El esfuerzo es aproximado: **S** (horas a 1 día), **M** (2 a 4 días), **L** (más de una semana).
- Donde una spec tomó un supuesto, la opción A es ese supuesto ("lo que dice hoy la spec").
- Las respuestas se pueden contrastar con las 5 entrevistas a docentes (P-40) antes de implementar.

---

## Tanda 1 — Fases 1 a 4 (R0a a R2a: unión, editor y presentación en vivo)

### DP-01 — ¿El participante tiene que poner nombre y avatar siempre para unirse?
- **Contexto**: la referencia lleva directo a la slide actual y pide nombre solo en el quiz o si el presentador lo exige. Tribu pide nombre y avatar siempre (Fase 1, F1.3; "Visto en la referencia", punto 1).
- **Opciones**:
  - A. Siempre nombre y avatar (lo que dice hoy la spec).
  - B. Sin pantalla de nombre; se pide recién en el quiz (Fase 4) o si el presentador activa "Pedir nombre".
  - C. Pantalla de nombre con "Saltar" (queda como anónimo) y obligatoria solo en el quiz. **(Recomendado: baja la fricción de entrada, que es la métrica clave de R0a, sin perder el nombre donde importa, en el quiz y en Q&A).**
- **Impacto**: F1.3 y sus criterios de unión, pantalla `/join` → nombre, Fase 4 (pedido de nombre al empezar el quiz). Esfuerzo M. R0a.

### DP-02 — ¿Cómo se muestran los errores al unirse con un código?
- **Contexto**: la referencia valida el campo vacío con un mensaje y, si el código no existe, lo repite en el error ("No encontramos el código 1234 5678"). Tribu deshabilita el botón con el campo vacío (F1-24, hallazgo 8 del relevamiento) (Fase 1, punto 2).
- **Opciones**:
  - A. Botón deshabilitado con el campo vacío y error genérico (spec actual).
  - B. Botón deshabilitado con el campo vacío y, si el código no existe, el error repite el código escrito. **(Recomendado: el participante ve al instante si se equivocó de dígito; es solo un texto).**
  - C. Botón siempre habilitado y validación con mensaje, como la referencia.
- **Impacto**: F1-24 y el texto del error de `/join`. Esfuerzo S. R0a.

### DP-03 — ¿Ponemos "Crear cuenta" arriba a la derecha en `/join`?
- **Contexto**: la referencia lo tiene arriba y en el pie; Tribu solo en el pie (F1-84) (Fase 1, punto 3).
- **Opciones**:
  - A. Solo en el pie. **(Recomendado: `/join` es para participantes, con la atención en el código; el pie alcanza para quien quiera registrarse).**
  - B. Arriba y en el pie.
- **Impacto**: F1-84. Esfuerzo S. R0a.

### DP-04 — ¿Registramos por dónde entró cada participante (código, QR o link)?
- **Contexto**: la referencia agrega `?source=…` a la URL de unión para medir el canal (Fase 1, punto 5).
- **Opciones**:
  - A. No se mide.
  - B. Se agrega `source` (código, QR, link, embebido) y se guarda en el evento de producto de unión. **(Recomendado: es un dato barato que sirve para el tablero de pilotos de R1a y para decidir dónde poner esfuerzo).**
- **Impacto**: catálogo de eventos de producto (C12), F1 unión por link y QR. Esfuerzo S. R0b.

### DP-05 — ¿Qué ve el participante si el presentador se va de la presentación?
- **Contexto**: la referencia deja votar la última slide sin avisar. Tribu mantiene la sesión (R1.12) sin mostrar nada; el hallazgo 16 sugiere avisar (Fase 1, punto 6).
- **Opciones**:
  - A. Nada; sigue la última slide (spec actual).
  - B. Un aviso suave "El presentador no está en este momento. Tus respuestas igual se guardan", que se va solo cuando vuelve. **(Recomendado: evita que el participante crea que se colgó la app, sin cortar nada).**
  - C. Bloquear las respuestas hasta que vuelva.
- **Impacto**: R1.12, estado de presencia del presentador en el canal en vivo, pantalla del celular. Esfuerzo S–M. R0a (o R0b si R0a pasa de 100 puntos).

### DP-06 — ¿"Terminar" la presentación pide confirmación?
- **Contexto**: la Fase 3 (P3.10) abre un diálogo "¿Terminar la presentación?" antes de terminar. La referencia no lo tiene: es un supuesto del agente.
- **Opciones**:
  - A. Diálogo de confirmación (spec actual). **(Recomendado: terminar corta a todos los participantes y no se deshace; un clic de más en la última slide frente a una sala es caro).**
  - B. Sin diálogo, como la referencia.
  - C. Sin diálogo, con `Toast` "Presentación terminada · Deshacer" durante 5 s.
- **Impacto**: P3.10 y su criterio. Esfuerzo S. R1a.

### DP-07 — ¿La cuenta regresiva admite cualquier duración?
- **Contexto**: la referencia abre un widget con − / + y ▶. Tribu ofrece valores fijos (P3.2), aunque R3.3 admite de 5 a 600 s (Fase 3, punto 1).
- **Opciones**:
  - A. Solo valores fijos (spec actual).
  - B. Valores fijos más "Personalizado" con − / + en pasos de 5 s (de 5 a 600 s). **(Recomendado: cubre el caso docente de "tienen 3 minutos y medio" sin perder la rapidez de los valores fijos; la regla R3.3 ya existe).**
  - C. Solo el widget libre, como la referencia.
- **Impacto**: P3.2, R3.3. Esfuerzo S. R1b.

### DP-08 — ¿La vista del participante se abre como panel dentro de la presentación?
- **Contexto**: la referencia la muestra como panel de ≈ 400 px a la derecha (la slide se achica). Tribu la abre en una ventana aparte (F3-32) (Fase 3, punto 2).
- **Opciones**:
  - A. Ventana aparte (spec actual). **(Recomendado: funciona con dos pantallas, que es el caso del aula con proyector, y no cambia el layout de la slide proyectada).**
  - B. Panel dentro de la presentación.
  - C. Las dos, a elección.
- **Impacto**: F3-32, layout de la vista de presentación. Esfuerzo M (B o C). R1b.

### DP-09 — ¿Qué modos de mostrar respuestas hay y cuál es el de por defecto?
- **Contexto**: la referencia tiene tres modos por slide (instantáneas, al hacer clic y privadas), con "Aplicar a todas", y recomienda "al hacer clic". Tribu tiene "Mostrar resultados en vivo" y revelar al hacer clic, sin default explícito (Fase 2, punto 3; Fase 3, punto 8).
- **Opciones**:
  - A. Dos modos (en vivo y al hacer clic), default "en vivo".
  - B. Dos modos, default "al hacer clic", con "Aplicar a todas". **(Recomendado: en clase evita el efecto manada, que la gente vote lo que ya va ganando; el modo "privadas" se puede sumar después sin cambiar el modelo).**
  - C. Los tres modos, como la referencia.
- **Impacto**: panel de configuración de la slide (Fase 2), comportamiento en vivo (Fase 3), Fase 4 (el quiz ya revela por su cuenta). Esfuerzo S (B), M (C). R1a.

### DP-10 — ¿Cómo limpia el presentador los resultados de un ensayo?
- **Contexto**: la referencia permite borrar los resultados de todas las slides desde la presentación en vivo (con resumen de participantes, preguntas y reacciones) y muestra un banner en el editor al salir: "Tienes resultados de N participantes · Ver resultados · Borrar resultados". Tribu en vivo borra solo la pregunta actual y lo demás se hace desde la Fase 7 (Fase 3, puntos 5 y 7).
- **Opciones**:
  - A. Como está: en vivo solo la actual; el resto desde Resultados.
  - B. Banner en el editor al volver de presentar, con "Ver resultados" y "Borrar resultados" (con confirmación). **(Recomendado: resuelve el caso típico, probar antes de la clase, en el lugar donde el docente está parado; reusa el borrado de la Fase 7).**
  - C. B más "Borrar todo" dentro de la presentación en vivo.
- **Impacto**: editor (Fase 2), borrado de resultados (Fase 7), permisos de borrar (ver DP-44). Esfuerzo S–M. R1a para el banner; el borrado de la Fase 7 llega en R2a, así que antes de R2a el banner solo ofrece "Ver resultados" o se construye junto con R2a.

### DP-11 — ¿La vista previa muestra la pantalla del presentador y el celular a la vez?
- **Contexto**: la referencia tiene vista previa en doble pantalla con un switch de "respuestas de prueba" y un código de prueba distinto del real. Tribu muestra solo el celular (F2-65) (Fase 2, punto 7; Fase 3, punto 10).
- **Opciones**:
  - A. Solo el celular (spec actual).
  - B. Doble pantalla sin respuestas de prueba.
  - C. Doble pantalla con respuestas de prueba que no se guardan como resultados. **(Recomendado: es la forma de ensayar sin ensuciar resultados, y con DP-10 cubre el ciclo completo de preparación; dejarla para R1b).**
- **Impacto**: F2-65, P2.16, sesión de prueba en el módulo en vivo. Esfuerzo M (B), L (C). R1b.

### DP-12 — ¿Hay límite de selecciones cuando se permite elegir varias opciones?
- **Contexto**: en opción múltiple con "Permitir elegir varias", la referencia deja fijar un máximo (mínimo 2, máximo la cantidad de opciones) (Fase 2, punto 1).
- **Opciones**:
  - A. Sin límite: se pueden marcar todas.
  - B. Campo "Máximo de selecciones" (por defecto, sin límite). **(Recomendado: es el caso "elige tus 3 favoritas", muy común en clase y en empresas; es un campo y una validación).**
- **Impacto**: panel de la slide de opción múltiple, validación del voto, celular ("Elige hasta N"). Esfuerzo S. R1a o R1b.

### DP-13 — Si alguien escribe un número fuera de rango, ¿se ajusta en silencio o se muestra un error?
- **Contexto**: la referencia ajusta en silencio al mínimo o al máximo (por ejemplo, el tiempo del quiz a 300 s). Hace falta una regla única para todos los campos numéricos de Tribu (Fase 2, punto 1; Fase 4).
- **Opciones**:
  - A. Ajuste silencioso.
  - B. Ajuste al salir del campo con un texto de ayuda visible ("El máximo es 120 s"). **(Recomendado: no bloquea a nadie y la persona entiende por qué cambió el número; se resuelve una vez en el componente del sistema de diseño).**
  - C. Error en rojo sin ajustar, hasta que lo corrija.
- **Impacto**: componente numérico del sistema de diseño; todas las fases con campos numéricos. Esfuerzo S. R1a.

### DP-14 — ¿Hasta dónde llega "Deshacer"?
- **Contexto**: la referencia borra opciones y slides sin confirmación y sin deshacer. Tribu hoy solo deshace el tipeo dentro de un campo (F2-101). Lo mismo aparece en la Fase 5 ("Deshacer" al ocultar una palabra) y en la Fase 10 ("Deshacer" en el `Toast` de eliminar o mover). El alcance del deshacer de la Fase 2 fue un supuesto del agente (Fase 2, punto 4; Fase 5; Fase 10).
- **Opciones**:
  - A. Solo deshacer de tipeo por campo (spec actual).
  - B. `Toast` "Deshacer" de 5 s en toda acción destructiva sin confirmación: borrar opción, borrar slide sin resultados, ocultar palabra, mover o eliminar en la biblioteca. **(Recomendado: un solo patrón para toda la app, barato porque cada acción ya tiene su inversa, y permite sacar diálogos de confirmación).**
  - C. Historial global con ⌘Z / ⌘⇧Z en el editor.
- **Impacto**: componente `Toast` con acción, editor (Fase 2), en vivo (Fase 5), biblioteca (Fase 10); ver también DP-50. Esfuerzo M (B), L (C). R1a para el patrón; cada fase lo aplica en su release.

### DP-15 — ¿Mantenemos los límites de texto, imagen y tiempo de Tribu o los de la referencia?
- **Contexto**: el agente de la Fase 2 mantuvo los de Tribu. Comparación:

  | Campo | Tribu | Referencia |
  |---|---|---|
  | Título de slide | 150 | 250 |
  | Opción | 60 | 150 |
  | Imagen | 5 MB | 15 MB |
  | Respuesta aceptada del quiz | 60 | 150 |
  | Respuesta del participante en el quiz | 60 | 200 |
  | Tiempo por pregunta del quiz | hasta 120 s | hasta 300 s |
- **Opciones**:
  - A. Los de Tribu en todo. **(Recomendado: textos cortos se leen mejor proyectados y en el celular; subirlos después es un cambio de esquema sin migración, bajarlos no).**
  - B. Los de la referencia en todo.
  - C. Mixto: Tribu en textos, 10 MB en imagen y 300 s en el quiz.
- **Impacto**: R2.1, R2.8, F2-08, F2-22, criterios de la Fase 4; esquemas zod en `contracts`. Esfuerzo S. R1a (Fase 2) y R2a (Fase 4).

### DP-16 — ¿Ampliamos las imágenes (banco de fotos, GIF, layouts)?
- **Contexto**: la referencia tiene Unsplash, ilustraciones y GIFs, más formatos (GIF, AVIF, HEIC), 15 MB, recorte y 8 layouts. Tribu: subida propia, PNG/JPG/WebP/SVG, 5 MB y un solo layout a la derecha (Fase 2, punto 5).
- **Opciones**:
  - A. Como está en el MVP.
  - B. Sumar 3 layouts (completa, izquierda, lado a lado) y GIF; el banco de fotos después del MVP. **(Recomendado: los layouts y el GIF son lo que más cambia cómo se ve una clase; el banco de fotos suma una integración con licencia y un puerto nuevo).**
  - C. Todo lo de la referencia.
- **Impacto**: panel Diseño, `SlideCanvas`, R2.8, `BlobStorage`. Esfuerzo M (B), L (C). R1b.

### DP-17 — ¿Qué pasa con el editor en pantallas de menos de 1024 px?
- **Contexto**: la referencia no lo resuelve. La Fase 2 propone un aviso "El editor funciona mejor en una pantalla más grande" con acceso a Vista previa y Presentar (Fase 2, punto 10).
- **Opciones**:
  - A. El aviso propuesto, con Vista previa, Presentar y Resultados accesibles. **(Recomendado: el docente que abre el link desde el celular puede presentar o ver resultados igual, sin construir un editor móvil).**
  - B. Editor adaptado a tablet (768 a 1023 px).
  - C. No se hace nada.
- **Impacto**: P2.1 (responsive). Esfuerzo S (A), L (B). R1a.

### DP-18 — ¿Ponemos un menú de ayuda "?" y un diálogo de atajos en el editor?
- **Contexto**: la referencia tiene "?" en la esquina del editor (centro de ayuda, tutoriales, soporte, novedades), pero no un diálogo de atajos del editor (la Fase 3 sí tiene el suyo). En la Fase 10 el agente asumió que "Ayuda" abre el centro de ayuda en una pestaña nueva; la referencia lo abre en un modal con videos. El Plan deja fuera el chat de soporte ("Ayuda" abre el centro de ayuda) (Fase 2, punto 9; Fase 10).
- **Opciones**:
  - A. "?" con "Centro de ayuda" (pestaña nueva) y "Atajos de teclado" (diálogo); lo mismo en la barra lateral de la app. **(Recomendado: es coherente con el Plan, el diálogo de atajos ya existe en la Fase 3 y abrir en pestaña nueva no hace perder lo que se está editando).**
  - B. Ayuda en modal con videos y categorías, como la referencia.
  - C. Sin menú de ayuda en el editor.
- **Impacto**: P2.1 (esquina del editor), Fase 10 (barra lateral), centro de ayuda (R4b). Esfuerzo S. R1b (atajos); el link al centro de ayuda se activa en R4b.

### DP-19 — ¿El número junto a la pestaña "Resultados" cuenta participantes o sesiones?
- **Contexto**: hay una contradicción entre specs. La Fase 2 (F2-83) dice que el badge muestra los participantes sumados de todas las sesiones; la Fase 7 lo usa como cantidad de sesiones. En la referencia el número no abre nada (Fase 7, punto 4).
- **Opciones**:
  - A. Participantes sumados de todas las sesiones (F2-83). **(Recomendado: es el número que le importa al docente, "cuánta gente respondió"; las sesiones se eligen con el selector de la Fase 7).**
  - B. Cantidad de sesiones (Fase 7).
  - C. Sin número.
- **Impacto**: F2-83, P2.3 y la sección equivalente de la Fase 7; hay que corregir la spec que pierda. Esfuerzo S. R1a.

### DP-20 — ¿Revisión de accesibilidad con puntaje desde la configuración?
- **Contexto**: la referencia revisa contraste, texto alternativo y otros avisos, y da un puntaje (Fase 2, punto 6).
- **Opciones**:
  - A. No en el MVP; los temas de Tribu ya cumplen contraste AA (C4).
  - B. Avisos puntuales en el editor: falta texto alternativo en una imagen o el color elegido no tiene contraste. **(Recomendado: lo más útil del puntaje con un tercio del trabajo, y suma a la línea educativa).**
  - C. Panel completo con puntaje.
- **Impacto**: panel Diseño, subida de imágenes. Esfuerzo S (B), M (C). R1b o R4a.

### DP-21 — ¿La slide de Texto suma columnas y animar ítems de lista?
- **Contexto**: la referencia tiene varias columnas y "Animar ítems de la lista" (Fase 2, punto 8).
- **Opciones**:
  - A. No en el MVP. **(Recomendado: la slide de Texto es de apoyo; el valor de Tribu está en la interacción).**
  - B. Solo "Animar ítems de la lista" (un ítem por clic).
  - C. Las dos.
- **Impacto**: slide de Texto, modo presentación (avance por ítem). Esfuerzo S (B), M (C). R1b.

### DP-22 — ¿La opción múltiple puede tener respuesta correcta fuera del quiz?
- **Contexto**: la referencia deja marcar ✓/✗ por opción en una opción múltiple común, sin puntaje (Fase 2, punto 2).
- **Opciones**:
  - A. No; la respuesta correcta es solo del quiz (Fase 4) y de las evaluaciones (Fase 12). **(Recomendado: evita dos maneras de hacer lo mismo y simplifica el modelo de la pregunta).**
  - B. Sí, con revelado de la correcta al mostrar resultados.
- **Impacto**: modelo de la pregunta, resultados en vivo. Esfuerzo M. R1b.

### DP-23 — ¿El quiz revela la respuesta solo al terminar el tiempo?
- **Contexto**: la referencia revela automáticamente. Tribu pasa a ANSWERED y revela el presentador (Fase 4).
- **Opciones**:
  - A. Revela el presentador (spec actual). **(Recomendado: le da al docente el momento de comentar antes del ranking; con DP-24 el ritmo no se vuelve lento).**
  - B. Revelado automático.
  - C. Configurable por quiz, por defecto el presentador.
- **Impacto**: máquina de estados del quiz (Fase 4). Esfuerzo S (B), M (C). R2a.

### DP-24 — ¿Se puede saltar la animación del ranking con →?
- **Contexto**: hallazgo 14 del relevamiento; la referencia no deja saltarla (Fase 4).
- **Opciones**:
  - A. Sí, → la completa al instante. **(Recomendado: en clases con poco tiempo la animación molesta a la tercera pregunta).**
  - B. No.
- **Impacto**: pantalla del ranking (Fase 4). Esfuerzo S. R2a.

### DP-25 — ¿Cuántas filas muestra el ranking intermedio y cómo es el podio?
- **Contexto**: no se pudo relevar (había un solo jugador) (Fase 4).
- **Opciones**:
  - A. Pantalla: top 5 con puntaje y cambio de posición; celular: tu posición. Podio con 3 escalones; con 1 o 2 jugadores, solo los que hay. **(Recomendado: entra legible en un proyector y cada participante igual sabe dónde está).**
  - B. Top 10 en pantalla.
- **Impacto**: pantallas de ranking y podio (Fase 4). Esfuerzo S. R2a.

### DP-26 — ¿Música del quiz con tres temas a elegir?
- **Contexto**: la referencia tiene tres temas; Tribu solo música sí/no (Fase 4).
- **Opciones**:
  - A. Sí/no con un solo tema propio. **(Recomendado: cada tema necesita licencia o composición propia, P-5).**
  - B. Tres temas.
- **Impacto**: configuración del quiz, assets de audio. Esfuerzo S (con los audios). R2a.

### DP-27 — ¿El participante califica la presentación y ve los resultados al terminar?
- **Contexto**: la referencia pide 5 estrellas y ofrece "Ver los resultados" en el celular al terminar (Fase 3, punto 9; Fase 4).
- **Opciones**:
  - A. Ninguna de las dos en el MVP.
  - B. Solo la calificación de 5 estrellas, opcional, que ve el presentador en Resultados. **(Recomendado: le da al docente una señal de cómo le fue y a Tribu un dato de satisfacción; "Ver los resultados" choca con la privacidad que el docente elige).**
  - C. Las dos.
- **Impacto**: pantalla final del celular, Resultados (Fase 7). Esfuerzo M. R2a.

---

## Tanda 2 — Fases 5 a 7 (R2a, R2b, P1 y P2)

### DP-28 — ¿El editor muestra datos de ejemplo en la nube y en la abierta?
- **Contexto**: la referencia dibuja una nube falsa en el lienzo y, en la abierta, tres tarjetas de ayuda. Tribu muestra un `EmptyState` (F5-56) y usa los datos de ejemplo solo con la tecla T en vivo (Fase 5).
- **Opciones**:
  - A. `EmptyState` (spec actual).
  - B. Datos de ejemplo atenuados con la etiqueta "Ejemplo", reusando los de la tecla T. **(Recomendado: el docente ve cómo va a quedar antes de presentar y los datos ya existen).**
- **Impacto**: F5-56, lienzo del editor para nube y abierta. Esfuerzo S. P1.

### DP-29 — ¿Agregamos el modo foco en las respuestas abiertas?
- **Contexto**: en la referencia, un clic en una tarjeta la agranda con "N de M", anterior y siguiente. Tribu solo abre el menú "Ocultar" (Fase 5).
- **Opciones**:
  - A. No.
  - B. Sí, con ← / → y Esc para volver al muro. **(Recomendado: es como el docente comenta una respuesta frente a la sala; entra al ranking de recortes de P-101 como candidato a quedarse).**
- **Impacto**: pantalla de la abierta en vivo. Esfuerzo M. P1.

### DP-30 — Si bajas "Respuestas por persona" con respuestas ya enviadas, ¿se pide confirmación?
- **Contexto**: la spec dice que el límite nuevo aplica a los envíos siguientes y que lo enviado se conserva; el agente asumió además un diálogo de confirmación al bajarlo (Fases 5 y 6).
- **Opciones**:
  - A. Diálogo de confirmación (supuesto del agente).
  - B. Sin diálogo, con un texto bajo el control: "Las respuestas ya enviadas se conservan". **(Recomendado: no se pierde nada, así que un diálogo solo agrega fricción).**
- **Impacto**: panel de la nube y la abierta. Esfuerzo S. P1.

### DP-31 — Con resultados, ¿se bloquea cambiar el rango de la escala y borrar ítems?
- **Contexto**: la Fase 6 bloquea "Desde", "Hasta" y borrar afirmaciones o ítems con el tooltip "Borra los resultados para hacer este cambio" (F6-54, 409 `RESULTS_LOCK`), igual que R2.4. Es un supuesto del agente.
- **Opciones**:
  - A. Bloqueo con tooltip (spec actual). **(Recomendado: es la misma regla que la opción múltiple y evita resultados que no se pueden interpretar).**
  - B. Permitirlo con un diálogo que borra los resultados de esa slide.
- **Impacto**: F6-54. Esfuerzo S. P2.

### DP-32 — ¿El ranking arranca con 4 ítems?
- **Contexto**: F6-62 crea el ranking con 4 ítems ("Ítem N"), de 2 a 10. Supuesto del agente.
- **Opciones**:
  - A. 4 ítems. **(Recomendado: es lo que usa la referencia en los tipos parecidos y deja ver cómo funciona sin agregar nada).**
  - B. 3 ítems.
- **Impacto**: F6-62. Esfuerzo S. P2.

### DP-33 — ¿El participante puede ordenar solo algunos ítems del ranking?
- **Contexto**: la referencia acepta 2 de 4; Tribu exige ordenar todos (F6-11, F6-12) (Fase 6).
- **Opciones**:
  - A. Hay que ordenar todos (spec actual). **(Recomendado: el resultado es más fácil de leer y de calcular).**
  - B. Ranking parcial; los ítems sin ordenar no suman.
- **Impacto**: F6-11, F6-12, cálculo de resultados. Esfuerzo M. P2.

### DP-34 — ¿Cada participante ve los ítems del ranking en orden aleatorio?
- **Contexto**: la referencia mezcla "Sin ordenar" para evitar el sesgo por posición (hallazgo 15 de En vivo) (Fase 6).
- **Opciones**:
  - A. Sí, orden aleatorio por participante. **(Recomendado: resultados más honestos, con muy poco trabajo).**
  - B. Mismo orden para todos.
- **Impacto**: celular del ranking. Esfuerzo S. P2.

### DP-35 — ¿Cambiamos la visualización de la escala?
- **Contexto**: la referencia pinta la línea hasta el promedio, una curva de distribución translúcida y "N saltos" por afirmación. Tribu usa puntos con marcador de promedio (Fase 6).
- **Opciones**:
  - A. Puntos y promedio (spec actual). **(Recomendado: legible en un proyector; la distribución se puede sumar en Resultados más adelante).**
  - B. La de la referencia.
- **Impacto**: componente de gráfico de escala. Esfuerzo M (B). P2.

### DP-36 — ¿La moderación de Q&A viene prendida en la línea educativa?
- **Contexto**: hallazgo 12 de En vivo. Hoy viene apagada y es paga (`qa.moderation`, Fase 8) (Fase 6).
- **Opciones**:
  - A. Apagada para todos (spec actual). **(Recomendado: es una función paga; prenderla por defecto confunde a quien está en Gratis y no la puede usar).**
  - B. Prendida por defecto para cuentas de la línea educativa que la tengan en su plan.
- **Impacto**: panel de Q&A, resolución de defaults por línea. Esfuerzo S. P2.

### DP-37 — En la slide de Q&A, ¿la lista de preguntas se ve directo o detrás de un botón?
- **Contexto**: en la referencia el participante toca "Abrir preguntas" incluso en la slide de Q&A; Tribu muestra la lista directo (Fase 6).
- **Opciones**:
  - A. Directo (spec actual). **(Recomendado: un toque menos en el único lugar donde el Q&A es el protagonista).**
  - B. Detrás de un botón, como la referencia.
- **Impacto**: celular de Q&A. Esfuerzo S. P2.

### DP-38 — En Resultados, ¿la nube se muestra como ranking por niveles?
- **Contexto**: la referencia muestra "Más popular", "También destacadas" y "Otras respuestas" con chips de tres tamaños y conteo, con las palabras de frecuencia 1 atenuadas y "Mostrar más". Hoy F7-07 pide la misma nube que en vivo (Fase 7).
- **Opciones**:
  - A. La misma nube que en vivo (F7-07).
  - B. Ranking por niveles en Resultados; la nube sigue en vivo. **(Recomendado: después de la sesión importa leer y contar, no el efecto visual; además se exporta mejor).**
- **Impacto**: F7-07, tarjeta de la nube en Resultados. Esfuerzo M. Como la nube llega en P1, la vista por niveles se construye en P1, no en R2a.

### DP-39 — ¿El PDF se descarga desde Resultados, desde el editor o desde los dos?
- **Contexto**: la referencia sacó el PDF de Resultados y lo dejó en el menú de la presentación del editor. Tribu lo tiene en Resultados (F7.2) y la Fase 2 ya lo puso en el menú del editor (P2.3a, "Descargar: PDF ★") (Fase 7, punto 3).
- **Opciones**:
  - A. En los dos lugares, con el mismo endpoint. **(Recomendado: cada uno lo busca donde está; el costo es un ítem de menú).**
  - B. Solo en Resultados (y se saca de P2.3a).
  - C. Solo en el editor.
- **Impacto**: P2.3a, F7.2. Esfuerzo S. R2b.

---

## Tanda 3 — Fases 8, 9, 10 y el resto (R4a en adelante)

### DP-40 — ¿Mostramos funciones Enterprise que no existen, con "Contactar ventas"?
- **Contexto**: la referencia pone un badge "Enterprise" con "Contactar ventas" en SSO, SCIM, dominios y grupos, dentro de la configuración del workspace. SSO, SCIM y grupos están fuera del MVP según el Plan. Falta definir qué lleva la página "Seguridad" (Fase 8; Fase 9).
- **Opciones**:
  - A. No se muestran; la página "Seguridad" no existe en el MVP o solo tiene lo que ya funciona (2FA, sesiones abiertas). **(Recomendado: P-70, no prometer lo que no existe).**
  - B. Se muestran con badge y "Contactar ventas" para medir interés.
- **Impacto**: configuración del workspace (Fase 9), `/planes` (Fase 8). Esfuerzo S. R6.

### DP-41 — ¿Mostramos un contador de uso en la franja superior?
- **Contexto**: la referencia muestra participantes del mes con barra de progreso. En Tribu no hay límite de participantes (P-4); queda abierto si se muestra otro uso (Fase 8).
- **Opciones**:
  - A. Sin contador global; el límite de P-8 (últimas 3 sesiones) se avisa en Resultados, donde se siente. **(Recomendado: un contador sin límite real confunde, y el aviso en contexto convierte mejor).**
  - B. Contador de colaboradores (P-21) en la franja.
- **Impacto**: franja superior de la app, Resultados. Esfuerzo S. R4b.

### DP-42 — ¿`/planes` tiene el encabezado del sitio con "Ir a la app" para quien tiene sesión?
- **Contexto**: la referencia lo hace; depende de la Fase 10.1 (Fase 8).
- **Opciones**:
  - A. Sí. **(Recomendado: es el mismo encabezado del sitio con un botón distinto según la sesión).**
  - B. `/planes` dentro de la app, sin encabezado de marketing.
- **Impacto**: `/planes`, Fase 10.1. Esfuerzo S. R4b.

### DP-43 — ¿`/planes` abre en el período Anual?
- **Contexto**: supuesto del agente de la Fase 10.
- **Opciones**:
  - A. Anual por defecto. **(Recomendado: muestra el descuento de ~20 % de P-11 y empuja el ingreso anticipado).**
  - B. Mensual por defecto (P-11 dice que el mensual baja la barrera en Argentina).
- **Impacto**: `/planes`. Esfuerzo S. R4b.

### DP-44 — ¿Qué permisos hacen falta para borrar resultados y compartir el resumen?
- **Contexto**: el agente de la Fase 9 asumió que borrar resultados requiere `EDIT` y compartir el resumen requiere `SHARE`. Hoy `EDIT` ya incluye `SHARE` en la matriz.
- **Opciones**:
  - A. Como está (supuesto del agente). **(Recomendado: quien edita la presentación es coautor y tiene que poder limpiar un ensayo, ver DP-10).**
  - B. Borrar resultados solo el dueño.
- **Impacto**: matriz de permisos de la Fase 9, Fase 7. Esfuerzo S. R6.

### DP-45 — ¿Qué rol trae por defecto una invitación?
- **Contexto**: el agente asumió el mayor rol disponible: "Puede editar" si el plan tiene `collab.edit`, si no "Puede comentar".
- **Opciones**:
  - A. El mayor disponible (supuesto del agente). **(Recomendado: quien invita a un colega casi siempre quiere coeditar, y el rol se cambia en el mismo diálogo).**
  - B. "Puede ver" (el mínimo privilegio).
  - C. "Puede comentar".
- **Impacto**: diálogo de invitación (Fase 9). Esfuerzo S. R6.

### DP-46 — ¿Un miembro común ve la lista de miembros del workspace?
- **Contexto**: el agente asumió que la ve en solo lectura.
- **Opciones**:
  - A. Sí, en solo lectura. **(Recomendado: sirve para saber con quién compartir y no expone nada sensible dentro de una misma organización).**
  - B. Solo la ven los Admin.
- **Impacto**: pantalla de miembros (Fase 9). Esfuerzo S. R6.

### DP-47 — ¿Link de invitación al workspace?
- **Contexto**: la referencia tiene un link que se activa desde Permisos, apagado por defecto (Fase 9).
- **Opciones**:
  - A. Sí, apagado por defecto y solo para Admin, con opción de regenerarlo. **(Recomendado: es como un docente suma a su cátedra sin cargar emails uno por uno).**
  - B. No en el MVP.
- **Impacto**: Permisos del workspace, unión al workspace. Esfuerzo M. R6.

### DP-48 — ¿Los que tienen el dominio de email del workspace se pueden unir solos?
- **Contexto**: descubrimiento del workspace por dominio, con o sin aprobación de un Admin (Fase 9).
- **Opciones**:
  - A. No en el MVP; se evalúa con el plan institucional (P-36). **(Recomendado: requiere verificar el dominio, que es parte de lo Enterprise que el Plan deja fuera).**
  - B. Sí, con aprobación de un Admin.
- **Impacto**: alta de miembros, verificación de dominio. Esfuerzo L. R6 o después.

### DP-49 — ¿Temas compartidos con el workspace y tema por defecto del workspace?
- **Contexto**: la referencia deja compartir un tema con el workspace (con "Dejar de compartir") y fijar un tema por defecto (pago) (Fase 9; Fase 10).
- **Opciones**:
  - A. Ninguno de los dos en el MVP.
  - B. Solo compartir un tema con el workspace, en Completo. **(Recomendado: una institución quiere su marca en todas las presentaciones; el tema por defecto se suma después).**
  - C. Los dos.
- **Impacto**: panel Temas (Fase 10), configuración del workspace (Fase 9), grilla de planes. Esfuerzo M. R4a (compartir) o R6.

### DP-50 — ¿Eliminar una presentación la manda a la papelera sin confirmación?
- **Contexto**: supuesto del agente de la Fase 10; la papelera guarda 30 días. Relacionado con DP-14.
- **Opciones**:
  - A. Sin confirmación, con `Toast` "Deshacer". **(Recomendado: se recupera de la papelera y el "Deshacer" cubre el error inmediato).**
  - B. Con confirmación siempre.
- **Impacto**: biblioteca (Fase 10). Esfuerzo S. R4a.

### DP-51 — ¿Validas estos supuestos menores de la Fase 10?
- **Contexto**: (1) la biblioteca abre en vista de grilla, ordenada por "Última edición"; (2) anotarse dos veces en la lista de espera muestra el mismo mensaje (no revela si el email ya estaba).
- **Opciones**:
  - A. Validar los dos. **(Recomendado: la grilla es lo que muestra la referencia y el mensaje igual protege la privacidad del email).**
  - B. Cambiar alguno (indica cuál).
- **Impacto**: F10-14, lista de espera. Esfuerzo S. R4a y R4b.

### DP-52 — ¿Recientes y resultados nuevos en la home?
- **Contexto**: la referencia tiene un carrusel "Vistas recientemente" y una sección de resultados nuevos. Tribu tiene Recientes solo en la barra lateral (Fase 10).
- **Opciones**:
  - A. Solo en la barra lateral (spec actual).
  - B. Carrusel de recientes en la home; resultados nuevos después. **(Recomendado: es el atajo más usado al volver a la app y reusa la consulta de Recientes).**
  - C. Las dos secciones.
- **Impacto**: home (Fase 10). Esfuerzo S (B), M (C). R4a.

### DP-53 — ¿Se puede compartir una carpeta?
- **Contexto**: la referencia lo permite desde el menú "…" (Fase 10).
- **Opciones**:
  - A. No en el MVP; se comparte por presentación y con el workspace (P-24). **(Recomendado: compartir una carpeta exige herencia de permisos, un cambio grande en la matriz de la Fase 9).**
  - B. Sí.
- **Impacto**: modelo de permisos (Fase 9), biblioteca. Esfuerzo L. Después de R6.

### DP-54 — ¿Se permiten carpetas con el mismo nombre en el mismo nivel?
- **Contexto**: la referencia no lo impide; Tribu no lo definió (Fase 10).
- **Opciones**:
  - A. Se permiten. **(Recomendado: como Drive; evita errores al mover o restaurar).**
  - B. Se impiden con el error "Ya existe una carpeta con ese nombre".
- **Impacto**: crear, renombrar y mover carpetas. Esfuerzo S. R4a.

### DP-55 — Al restaurar una presentación cuya carpeta se borró, ¿a dónde vuelve?
- **Contexto**: sin definir (Fase 10).
- **Opciones**:
  - A. A "Mis presentaciones", con `Toast` "Restaurada en Mis presentaciones porque su carpeta ya no existe". **(Recomendado: simple y explícito).**
  - B. Se recrea la carpeta original.
- **Impacto**: papelera. Esfuerzo S. R4a.

### DP-56 — ¿Se puede eliminar definitivamente desde la papelera antes de los 30 días?
- **Contexto**: la referencia lo permite (Fase 10).
- **Opciones**:
  - A. Sí, con confirmación ("No se puede deshacer"). **(Recomendado: la persona controla sus datos y los de sus participantes, en línea con P-13).**
  - B. No; se borra sola a los 30 días.
- **Impacto**: papelera, borrado en cascada de resultados. Esfuerzo S. R4a.

### DP-57 — ¿Se pueden insertar las slides de una plantilla en la presentación actual?
- **Contexto**: hoy "Usar plantilla" siempre crea una copia (Fase 10).
- **Opciones**:
  - A. No en el MVP. **(Recomendado: copiar y pegar slides, F2-71, ya cubre el caso).**
  - B. Sí, desde el editor.
- **Impacto**: modal de plantillas, editor. Esfuerzo M. R4a.

### DP-58 — ¿La persona elige la apariencia de la app (claro, oscuro o según el sistema)?
- **Contexto**: el sistema de diseño tiene los dos temas, pero no hay decisión sobre la preferencia del usuario (Fase 10). No es lo mismo que la apariencia del participante, que está fuera del MVP.
- **Opciones**:
  - A. "Según el sistema" por defecto, con selector en "Mi cuenta". **(Recomendado: los temas ya existen; es guardar una preferencia).**
  - B. Solo claro.
- **Impacto**: "Mi cuenta", perfil. Esfuerzo S. R4a.

### DP-59 — ¿"Cerrar sesión en los demás dispositivos" y "Eliminar cuenta" en "Mi cuenta"?
- **Contexto**: la referencia tiene las dos (Fase 10). Ninguna spec define hoy la baja de cuenta.
- **Opciones**:
  - A. Las dos. **(Recomendado: la baja de cuenta es un derecho de la Ley 25.326 y conviene que salga del mismo flujo de datos personales de R2b, C15; cerrar las demás sesiones es una medida básica de seguridad).**
  - B. Solo "Cerrar sesión en los demás dispositivos"; la baja, por soporte.
- **Impacto**: "Mi cuenta", datos personales (C15), Better Auth. Esfuerzo M. R2b (baja) y R4a.

### DP-60 — ¿Columna "Herramienta" en la lista de la biblioteca?
- **Contexto**: la referencia la tiene; sirve cuando hay más de un tipo (Fase 10).
- **Opciones**:
  - A. Sumarla cuando las evaluaciones (Fase 12) aparezcan como tipo propio en la biblioteca. **(Recomendado: antes de eso la columna diría lo mismo en todas las filas).**
  - B. No.
- **Impacto**: lista de la biblioteca. Esfuerzo S. R4a.

### DP-61 — ¿Sumamos interruptores de notificaciones por tipo en la cuenta?
- **Contexto**: la referencia tiene "Cambios y pedidos del workspace", "Comentarios y respuestas", "Resultados de presentaciones" y "Cambios en mis accesos". En Tribu las define [[Spec - Notificaciones]] por categoría (Fase 9).
- **Opciones**:
  - A. Solo las categorías de la spec de Notificaciones. **(Recomendado: una sola fuente; si falta algún tipo, se agrega como categoría ahí).**
  - B. Sumar los de la referencia.
- **Impacto**: preferencias de notificaciones. Esfuerzo S. R6.

### DP-62 — ¿Se puede exportar la lista de miembros?
- **Contexto**: pago en la referencia (Fase 9).
- **Opciones**:
  - A. No en el MVP. **(Recomendado: nadie lo pidió todavía; un CSV se agrega en un día si aparece en las entrevistas o en los pilotos).**
  - B. CSV en Completo.
- **Impacto**: pantalla de miembros. Esfuerzo S. R6.

---

## Solo para informar

En estos casos el [[Indice]] ya decidió y la referencia hace otra cosa. No hace falta responder, salvo que quieras reabrir alguno.

| Tema | Tribu (decidido) | Referencia |
|---|---|---|
| Vencimiento del código (P-19) | 1, 2 (defecto), 7 o 30 días + "Extender"; el link no vence | 2, 7 o 14 días |
| Borrar la última slide (P-20) | Se permite; el editor vuelve al estado vacío | Lo impide |
| Reacciones (P-27) | Solo 👍 | Varias |
| Recientes (Fase 10, F10-12) | Las últimas 20 abiertas | Las de los últimos 6 meses |
| Temas propios (Fase 10) | 6 | 12 |
| Rango de la escala (Fase 6) | Configurable de 0 a 10 | Fija de 5 puntos |
| "Respuestas por persona" en la nube (P-27) | 1, 2, 3, 5, 10 o Ilimitadas, por defecto Ilimitadas | Ilimitadas o de 1 a 5 |
| "Mover a…" (P-24) | El workspace se comparte, no es un destino | Destinos "Workspace" y "Compartidas conmigo" |

Inconsistencias encontradas de paso (para que las corrija quien edita cada spec):
- La sección "Visto en la referencia" de la Fase 5 dice que Tribu ofrece 1, 2, 3, 5 y 10, pero la propia spec (y P-27) incluye "Ilimitadas" como default.
- El contador de la pestaña "Resultados" se contradice entre la Fase 2 y la Fase 7 (ver DP-19).

## Fuera del MVP (no se pregunta)

Aparecen en las specs como vistos en la referencia, pero el Plan ("Fuera del MVP") ya los excluye:
- Generación con IA: atajos en la home, panel Asistente y agrupar respuestas abiertas con IA.
- Importar PowerPoint, Keynote o PDF.
- Comparar slides y comparar una pregunta con otra en Resultados.
- Presentar dentro de Microsoft Teams y control remoto desde el celular.
- "Live insights": pregunta de seguimiento y segmentación de respuestas.
- Atajo D para tendencias.
- Chat en vivo (panel Interactividad) y chat de soporte flotante.
- Integraciones y Tutoriales en la barra lateral.
- "Cambiar apariencia" en el celular del participante (Fases 1 y 3).
- Tipos de slide: 100 puntos, Matriz 2 × 2, Pin en imagen, Adivina el número, Formulario rápido, Video, Imagen y Embed.
- Otros productos en "Nueva presentación" (formularios y encuestas recurrentes, modo encuesta asincrónica).
- Grupos de miembros, SSO del workspace y de participantes, SCIM y control de dominio.

Validaciones pendientes que viven en otras specs y no se repiten acá: D12-1 a D12-17 en [[Spec - Evaluaciones]] (varias ya cubiertas por P-58) y CD-3, CD-9, CD-10, CD-12, CD-14, CD-17 y CD-18 en [[Spec - Consola de administración]].

## Agregadas por la pasada de consistencia (27-nov)

| # | Pregunta | Contexto | Opciones |
|---|---|---|---|
| DP-63 | ¿En qué plan está la integración con IA (MCP)? | Fase 11 usa `ai.mcp`, `ai.mcp.results` y `ai.mcp.calls_per_day`, que la Grilla no tiene | a) **Completo, con límite diario de llamadas configurable (Recomendado: es la función que diferencia, y el límite controla el costo)** · b) Todos los planes, con un límite bajo en Gratis · c) Ninguno hasta R7 |
| DP-64 | ¿Se agrega `billing.checkout_early_access` a la Grilla como feature "en ningún plan"? | Fase 8 y 8.2 la usan para cuentas internas | a) **Sí, en ningún plan, solo por beneficio (Recomendado: P-62 lo permite y deja trazabilidad)** · b) Dejarla fuera de la Grilla como flag técnico |
| DP-65 | ¿Qué tokens usan las animaciones del sitio de marketing que hoy no tienen token (columnas del menú 200 ms, carrusel ~850 ms)? | Fase 10.1 | a) **Usar los tokens existentes más cercanos (Recomendado: un solo sistema de motion)** · b) Crear tokens `motion.marketing.*` |
| DP-66 | ¿Dónde se dibuja la pantalla "Mi cuenta" que la Fase 1 necesita para cambiar la contraseña (F1-81)? | Hoy solo está dibujada en la Fase 10 | a) **Versión mínima en la Fase 1 (nombre, email, contraseña) y la Fase 10 la completa (Recomendado: R0b la necesita)** · b) Adelantar la pantalla completa de la Fase 10 |
