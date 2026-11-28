---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Resultados, historial y exportación (Fase 7)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

## Depende de

[[Spec - Editor y opción múltiple en vivo]]: respuestas y agregados. Cada tipo que se sume en las Fases 4, 5 y 6 aporta su propio "renderer de resultados" (ver el patrón). Si esta fase se implementa antes que alguna de ellas, ese tipo simplemente todavía no aparece.

**Introduce** los puertos `BlobStorage`, `DocumentRenderer` y `OutboxDispatcher` (camino durable de eventos).

**Queda sin resolver al terminar**: el límite de resultados del plan Free. La vista de esta fase muestra todo; en la Fase 8 se aplica `EntitlementPolicy` sobre estos mismos endpoints.

## Flujos de usuario

**F7.1 — Pestaña "Resultados"** de una presentación, con tres vistas y un selector de sesión ("Todas las sesiones" o una sesión puntual, con fecha, duración y participantes). Las sesiones vinculadas a una evaluación (Fase 12) muestran "Ver evaluación", que lleva a la evaluación. Las respuestas de prueba de la vista previa (P-112) **nunca** aparecen: ni en el selector, ni en los totales, ni en el número de la pestaña, ni en las exportaciones, ni en el historial.
- **Resumen**: tarjetas de un vistazo.
  - "Participación" (% de participantes que respondieron o preguntaron, con semáforo bajo/medio/alto y el detalle por pregunta al expandir).
  - "Respuestas correctas del quiz" (% y ranking del quiz).
  - "Aportes" (total, desglosado por respuestas, preguntas y votos).
  - "Calificación" (promedio de las estrellas que dieron los participantes al terminar y su distribución de 5 a 1, P-128); solo si hubo al menos una calificación.
  - Botón "Compartir resumen" (link de solo lectura).
- **Preguntas**: una fila por pregunta con su visualización final (la misma que en vivo, estática, con dos excepciones: la nube de palabras se muestra como **ranking por niveles**, P-142, P7.4a, y la escala con la línea hasta el promedio, la curva de distribución y "N saltos", P-139, P7.4b), "N/M respondieron", "% correctas" en el quiz, y descarga por pregunta: **XLSX y PNG solo en planes pagos** (features `results.export.xlsx` y `results.export.image`, P-22; Free no las tiene según la [[Spec - Grilla de planes, promociones y beneficios|Grilla]]). Cada pregunta tiene un deep link (`/app/results/:presentationId?q=:questionId`). Las preguntas en modo "Privadas" (P-110) se ven completas para quien presenta, con la marca "Privada": el modo solo decide qué ve la audiencia.
- **Participantes**: tabla participante × pregunta con su respuesta (✓/✗ en el quiz), barra de participación por persona y la marca "Sesión anónima" si no se pidieron nombres. Se puede filtrar y ordenar (`DataTable`, sobre TanStack Table v8).

**F7.2 — Exportar.** Botón "Exportar" con:
- "Excel (todas las respuestas)": una hoja por pregunta y una por participante.
- "PDF de las slides con resultados" (todas o elegir slides).

El mismo PDF se pide también desde el menú "Opciones de la presentación" del editor (Fase 2, P2.3a) (P-143): un solo servicio (`POST /api/presentations/:id/exports` con `format = PDF`), el mismo entitlement (`results.export.pdf`), el mismo diálogo "Elegir slides" (P7.7) y el mismo progreso (P7.6). Desde el editor siempre se exporta "Todas las sesiones" (`sessionId = null`); desde Resultados, la sesión elegida en el selector.

La exportación se genera en segundo plano. Mientras tanto se ve "Estamos preparando tu archivo…" y al terminar aparece una notificación con un link de descarga que vence en 7 días.

Encabezados, nombres de hoja y nombre de archivo salen en el idioma efectivo de quien exporta y las fechas en su huso horario; el título de la presentación y las respuestas no se traducen (I18N-39).

**F7.3 — Historial en vivo.** En Herramientas de sesión, "Historial" muestra las sesiones anteriores de la misma presentación para compararlas.

**F7.4 — Borrar resultados.** Borrar resultados y compartir el resumen requieren "Puede editar" o ser el dueño (P-148; matriz en [[Spec - Colaboración y comentarios]], F9.4). Se borran por sesión o todos, con una pantalla de confirmación de dos pasos: qué se borra (N sesiones, M respuestas) y escribir el nombre de la presentación para confirmar. Se borran también las calificaciones de esas sesiones (P-128). El mismo diálogo se abre desde el banner del editor al volver de presentar (P-111, Fase 2): "Borrar resultados" del banner abre P7.8 con la sesión que acaba de terminar como alcance.

**F7.5 — Retención de datos de participantes (P-13).**
- Las respuestas de los participantes anónimos se guardan mientras exista la presentación.
- Borrar la presentación (después de los 30 días de papelera, Fase 10) o borrar sus resultados elimina todo.
- A los **12 meses** de terminada una sesión, el job diario `anonymize-participants` reemplaza cada nickname por "Participante N" y borra el `avatarKey`. Las respuestas y los agregados quedan intactos. Las sesiones vinculadas a una evaluación (Fase 12) quedan excluidas: siguen la retención de notas (R12.17).
- El límite `results.history_sessions` (P-8) no cuenta ni oculta las sesiones vinculadas a una evaluación.

**F7.8 — Resultados para participantes ("Ver los resultados", P-128).** Al terminar la sesión, el celular ofrece "Ver los resultados" (Fase 4, P4.11). Abre `/v/{voteKey}/results?session={sessionId}`, una página de solo lectura con los resultados finales de **esa sesión**, que respeta la privacidad que eligió quien presenta:
- Solo existe si el link de resultados es "Público" (Fase 3, R3.10). Con "Privado", el celular no muestra el botón y la página exige sesión con acceso a la presentación (F3-62).
- Las slides en modo "Privadas" (P-110) no aparecen. Si todas las slides con preguntas son privadas, el celular no muestra el botón.
- Muestra la visualización final de cada pregunta visible (la misma que se vio en vivo, estática), sin nombres. En el quiz marca la correcta y "Tu respuesta" de quien mira; al final, el ranking final del quiz con el top 10 (ya se proyectó en la sala, P-126) y la posición propia.
- No muestra la calificación, ni la matriz de participantes, ni respuestas moderadas.

**F7.9 — Calificación de la sesión (P-128).** Cada participante puede dar de 1 a 5 estrellas al terminar (Fase 4, P4.11, y la pantalla final de la Fase 3). Se guarda una por participante y sesión (si vuelve a calificar, queda la última), se acepta hasta 1 hora después de terminada la sesión y **solo se muestra agregada**: promedio, cantidad y distribución. Nunca se muestra quién calificó qué, ni en la matriz de participantes ni en el resumen público (confirmado, P-175).

### Pantallas en detalle

Relevamiento del 27-nov (ver [[Relevamiento detallado - App (home, biblioteca, resultados, cuenta)]], sección 12). Se toma el comportamiento y la estructura de la referencia; colores, radios, tipografía y motion salen de [[Sistema de diseño y biblioteca de componentes]]. Las medidas en px son proporciones de referencia, no valores a copiar. A diferencia de la referencia, que lleva los resultados a otro dominio sin la barra lateral, Tribu los muestra dentro del mismo shell de la app.

#### P7.1 — Marco de la página de Resultados

**Mapa de zonas**
- **Arriba, encabezado de la presentación (64 px, `surface`, borde inferior `border`)**: el mismo de la Fase 2.
  - Izquierda: botón volver y nombre de la presentación (14 px, truncado).
  - Centro: pestañas "Crear" y "Resultados"; "Resultados" lleva un `Badge` neutral con los **participantes sumados de todas las sesiones** terminadas (P-120, igual que F2-83); con 0, en `fg-muted`. Las sesiones de vista previa no cuentan (P-112).
  - Derecha: selector de sesión (220 px), menú ⋯ de resultados y botón "Exportar".
- **Debajo, barra de vistas (48 px)**: `SegmentedTabs` centrado con "Resumen", "Preguntas" y "Participantes · N".
- **Centro, contenido**: fondo `surface-sunken`; panel `surface` con `radius-lg` y 16 px de margen.
  - Resumen y Preguntas: columna de lectura de 880 px como máximo, centrada.
  - Participantes: ocupa todo el ancho del panel.
- **Escritorio (≥ 1024 px)**: como arriba.
- **Tablet (768–1023 px)**: el selector de sesión baja a una fila propia, debajo de `SegmentedTabs`.
- **Móvil (< 768 px)**:
  - el encabezado deja solo volver, el nombre truncado y un `IconButton` ⋯ con "Exportar", "Borrar resultados" y "Compartir resumen";
  - `SegmentedTabs` ocupa el ancho completo y el selector de sesión va en una fila propia de ancho completo.

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Volver | Encabezado, izquierda | `IconButton` ghost, tooltip "Volver a Mis presentaciones" | normal, hover, focus | Clic | Va a Mis presentaciones (Fase 10) | — |
| Pestaña "Crear" | Encabezado, centro | Pestañas del encabezado (Fase 2) | normal, hover, focus | Clic | Abre el editor en la última slide editada | — |
| Pestaña "Resultados" + `Badge` | Encabezado, centro | Pestañas del encabezado (Fase 2) + `Badge` | seleccionado | — | Es la página actual; el número son los participantes de todas las sesiones (P-120) y no abre nada | — |
| Selector de sesión | Encabezado, derecha | `Select` | normal, hover, focus, abierto, disabled (sin sesiones) | Elegir "Todas las sesiones" o una sesión | Recarga las tres vistas y escribe `?session=` en la URL; cada sesión muestra fecha, hora, duración y participantes (F7-01); las bloqueadas por P-8 llevan un candado | — |
| "Ver evaluación" | Al lado del selector, solo si la sesión elegida está vinculada a una evaluación | `Button` ghost sm | normal, hover, focus | Clic | Abre la evaluación (Fase 12) | — |
| Menú ⋯ de resultados | Encabezado, derecha | `IconButton` + `Menu` | normal, hover, focus, abierto | Clic | Ítems "Borrar resultados de esta sesión" (solo con una sesión elegida) y "Borrar todos los resultados", en `danger`. Solo con la acción EDIT | — |
| "Exportar" | Encabezado, extremo derecho | `Button` dark sm con ícono de descarga | normal, hover, focus, disabled (sin sesiones), cargando (mientras se pide) | Clic | Abre el menú P7.6 | — |
| Vistas | Debajo del encabezado | `SegmentedTabs` | normal, hover, focus, seleccionado | Clic o flechas | Cambia la vista y escribe `?tab=` en la URL (`summary`, `questions` o `participants`) | ← / → con foco en las pestañas |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando | `Skeleton` en las tarjetas y en la matriz (F7-34) | — |
| Vacía (sin sesiones terminadas) | `EmptyState` con ilustración; "Exportar", el menú ⋯ y el selector quedan deshabilitados; la acción "Presentar" se deshabilita si no hay slides (P-20) | Título "Todavía no hay resultados" · texto "Presenta y aquí verás lo que respondió tu audiencia." · acción "Presentar" |
| Sesión en curso | Banner `info` arriba del contenido; la sesión LOBBY o LIVE no aparece en el selector | "Hay una sesión en curso. Sus resultados aparecen aquí cuando termine." |
| Error | `EmptyState` de error dentro del panel | "No pudimos cargar los resultados." · acción "Reintentar" |
| Sin permiso | Página 404 de la app (F7-14), sin revelar que la presentación existe | "No encontramos esta presentación." · acción "Ir a Mis presentaciones" |
| Límite del plan (P-8) | Resumen visible. En Preguntas y Participantes de una sesión fuera de las 3 más recientes: `LockedContent` (F8-06, F8-45) | "Desbloquea todos los resultados" · acción "Ver planes" |

#### P7.2 — Vista Resumen

**Mapa de zonas**
- **Arriba**: título "Resumen" (`font-display`, 20 px) a la izquierda y "Compartir resumen" a la derecha.
- **Centro**: acordeón de métricas a lo ancho de la columna de lectura. Cada fila mide unos 128 px de alto y tiene:
  - la etiqueta (16 px/600, `fg-muted`) con un `Tooltip` "?" que explica el cálculo;
  - el número grande (`font-display`, 48 px);
  - un `Badge` a la derecha y un chevron.
- **Las filas**:
  - "Participación", con badge semáforo "Bajo" (`danger`), "Medio" (`warning`) o "Alto" (`success`), con ícono además del color;
  - "Respuestas correctas del quiz", con badge "N jugadores" y solo si hubo quiz (F7-03);
  - "Aportes", sin badge;
  - "Calificación" (P-128), con badge "N calificaciones" y el número como promedio con un decimal y un ícono de estrella ("4,3 ★"); solo aparece si hubo al menos una calificación.
- **Una sola fila expandida a la vez.** La expandida toma el fondo de selección (`primary` suave).
- **Contenido al expandir**:
  - Participación: gráfico "Participación por pregunta · N participantes", con una barra por pregunta numerada 1…N. Cada barra es un botón "Ir a la pregunta N". Lleva "Ver como tabla".
  - Respuestas correctas: `Leaderboard` estático, "Ranking del quiz · por puntaje", con los 10 primeros y "Ver todos".
  - Aportes: desglose "Respuestas", "Preguntas" y "Votos", cada uno con su número y su porcentaje del total.
  - Calificación: distribución de 5 a 1 estrellas, una barra horizontal por nivel con su cantidad y su porcentaje, y "Ver como tabla". No hay nombres.
- **Móvil**: las filas bajan a 96 px y el número a 32 px; el gráfico por pregunta scrollea horizontal.

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Fila de métrica | Acordeón | componente nuevo: `Accordion` (el DS no tiene acordeón; hace falta uno con un solo ítem abierto y resumen visible en colapsado) | normal, hover, focus, seleccionado (expandida) | Clic, Enter o Espacio | Expande esa fila y colapsa la otra; `aria-expanded` cambia | Enter / Espacio |
| Barra de una pregunta | Participación expandida | `ChoiceResults` variante barras, estático | normal, hover (`Tooltip` "Pregunta N · X %"), focus | Clic | Pasa a Preguntas con esa pregunta en foco (`?tab=questions&q=`) | Enter |
| "Ver como tabla" | Pie del gráfico | `Button` ghost sm | normal, hover, focus | Clic | Alterna gráfico y tabla con la misma información | — |
| "Ver todos" | Pie del ranking | `Button` ghost sm | normal, hover, focus | Clic | Pasa a Participantes ordenado por puntaje | — |
| "Compartir resumen" | Arriba, derecha | `Button` dark sm | normal, hover, focus, cargando | Clic | Abre el diálogo P7.3 | — |
| "?" de cada métrica | Al lado de la etiqueta | `Tooltip` | hover, focus | Hover o foco | Explica el cálculo (por ejemplo: "Personas que respondieron o preguntaron, sobre las que se unieron"; en Calificación: "Promedio de las estrellas que dieron los participantes al terminar, de 1 a 5") | Esc lo cierra |
| Barras de la distribución | Calificación expandida | `ChoiceResults` variante barras, estático | normal, hover (`Tooltip` "{k} estrellas · N (X %)") | — | — | — |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando | `Skeleton` de tres filas | — |
| Sin participantes | Las filas muestran 0 y no se expanden | Debajo del acordeón: "Nadie se unió a esta sesión." |
| Sin quiz | No aparece "Respuestas correctas del quiz" (F7-03) | — |
| Sin calificaciones | No aparece "Calificación" (F7-79) | — |
| Error | Igual que P7.1 | "No pudimos cargar el resumen." · "Reintentar" |

#### P7.3 — Diálogo "Compartir resumen"

**Mapa de zonas**: `Dialog` de 480 px de ancho. Arriba, el título "Compartir resumen" y el botón cerrar. En el centro, una línea de explicación y una fila con el link de solo lectura (`Input` readonly con ícono de enlace) y "Copiar". Abajo, "Dejar de compartir" a la izquierda y "Listo" a la derecha. En móvil ocupa la pantalla completa.

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Link | Centro | `Input` readonly | normal, focus (selecciona todo) | Foco | Selecciona el link completo | — |
| "Copiar" | A la derecha del link | `Button` dark sm | normal, hover, focus, cargando (creando el link) | Clic | Copia `/r/{token}` y muestra el `Toast` "Link copiado" | — |
| "Dejar de compartir" | Pie, izquierda | `Button` ghost destructive | normal, hover, focus, cargando | Clic → confirmación en el mismo diálogo ("¿Dejar de compartir? Quien tenga el link ya no verá el resumen.") | Revoca el link (F7-27); el diálogo pasa a "Crear link nuevo" | — |
| "Listo" | Pie, derecha | `Button` secondary | normal, hover, focus | Clic | Cierra | Esc |

**Estados**:
- **Cargando**: el link es un `Skeleton` mientras se crea; si ya había un link activo, se reutiliza (no se crea otro).
- **Error**: "No pudimos crear el link. Inténtalo de nuevo."
- **Sin permiso**: solo quien tiene la acción SHARE (Fase 9) ve el botón.
- **Límite del plan**: no aplica, porque `results.share_link` está en todos los planes.

#### P7.4 — Vista Preguntas

**Mapa de zonas**
- **Arriba**: título "Preguntas".
- **Centro**: una tarjeta por pregunta, en el orden de las slides. Las slides de contenido sin pregunta no aparecen.
- **Encabezado de cada tarjeta**:
  - a la izquierda, el ícono del tipo, el número y el título (2 líneas como máximo, con `Tooltip` si se corta);
  - a la derecha, el `Chip` "N/M" (respondieron sobre participantes), en el quiz el `Chip` `success` "X % correctas" y, si la slide está en modo "Privadas" (P-110), el `Chip` neutral "Privada" con ícono de candado (`responsesVisibility = PRIVATE`).
- **Columna de acciones** pegada al borde derecho, con tres `IconButton` de 40 px apilados:
  - "Ver como tabla";
  - "Descargar Excel de esta pregunta";
  - "Descargar imagen (PNG)", con `PaidFeatureBadge` si falta `results.export.image`.
- **Cuerpo**: la visualización final estática de cada handler (F7-07, F7-08); la nube como ranking por niveles (P7.4a) y la escala como en P7.4b. En opción múltiple y quiz son barras horizontales; cada opción lleva ✓ (`success`) o ✗ (`danger`) con ícono y su conteo. Las respuestas moderadas aparecen marcadas (F7-12).
- **Deep link** (`?q=`): la tarjeta se desplaza a la vista y queda con foco y un anillo `primary` de 2 px (F7-43).
- **Móvil**: la columna de acciones pasa a un `IconButton` ⋯ con `Menu` en el encabezado de la tarjeta.

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Chip "N/M" | Encabezado de la tarjeta | `Chip` neutral con ícono de persona + `Tooltip` "N de M participantes respondieron" | normal, hover | — | — | — |
| Chip "Privada" | Encabezado de la tarjeta, solo en modo "Privadas" | `Chip` neutral con ícono de candado + `Tooltip` "La audiencia no vio estas respuestas" | normal, hover | — | — | — |
| "Ver como tabla" | Columna de acciones | `IconButton` | normal, hover, focus, seleccionado | Clic | Alterna la visualización y una tabla accesible con las mismas cifras | — |
| "Descargar Excel de esta pregunta" | Columna de acciones | `IconButton` | normal, hover, focus, cargando | Clic | Pide una exportación XLSX con `slideIds = [esa slide]` y el aviso de P7.6; respeta `results.export.xlsx` | — |
| "Descargar imagen (PNG)" | Columna de acciones | `IconButton` + `PaidFeatureBadge` | normal, hover, focus, cargando, disabled visual (sin entitlement) | Clic | Con entitlement: descarga el PNG (F7-42). Sin entitlement: abre `UpgradeDialog` (F7-41) | — |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando | Tres `Skeleton` de tarjeta | — |
| Sin preguntas | `EmptyState` | "Esta presentación no tiene preguntas." |
| Pregunta sin respuestas | La tarjeta sin visualización | "Nadie respondió esta pregunta." |
| Tipo sin renderer | La tarjeta con el mensaje (F7-08) | "Sin vista disponible" |
| Límite del plan | `LockedContent` (P7.1) | — |

#### P7.4a — Nube de palabras como ranking por niveles (P-142)

En Resultados, la tarjeta de una nube de palabras no dibuja la nube: muestra un **ranking por niveles** para leer y contar. En vivo (Fase 5), en el Historial en vivo (P7.9) y en los resultados para participantes (P7.11) sigue la nube. Se construye en **P1**, junto con la nube (Fase 5); hasta entonces el tipo no aparece en Resultados (ver "Depende de").

**Regla de niveles** (función pura `rankWordCloudTiers`, la misma para la tarjeta, el Excel, el PDF y el PNG). Se calcula sobre los **grupos** de la Fase 5 (un grupo cuenta la suma de sus variantes), sin las respuestas ocultas o filtradas (F7-12). Sea `max` el conteo más alto:
- **"Más popular"**: los grupos con conteo = `max`.
- **"También destacadas"**: conteo ≥ `ceil(max × 0,5)`, menor que `max` y ≥ 2.
- **"Otras respuestas"**: el resto.
- Si `max` = 1 (nadie repitió), hay un solo nivel, "Todas las respuestas", sin atenuar.
- Un nivel sin grupos no se muestra. Dentro de cada nivel: conteo descendente y, ante un empate, orden alfabético del idioma (sin distinguir mayúsculas ni tildes).

**Mapa de zonas** (cuerpo de la tarjeta de P7.4)
- **Tres bloques apilados**, cada uno con su título (14, `fg-muted`) y el total del nivel ("Más popular · 2"). Los chips se acomodan en filas que se cortan (`flex-wrap`), con 8 px de separación.
- **Chip del ranking** (componente nuevo: `TieredWordChip`; el `Chip` del DS no tiene tamaños ni el segmento de conteo): la palabra a la izquierda y el conteo en un segmento a la derecha separado por un borde de 1 px.
  - "Más popular": texto 32, fondo `primary` suave.
  - "También destacadas": texto 24, mismo fondo.
  - "Otras respuestas": texto 16, fondo `surface-sunken`.
  - Los de conteo 1 van atenuados (`fg-muted`, opacidad 0,6), salvo en el nivel único.
- **Límite visible**: "Más popular" y "También destacadas" se ven completos. "Otras respuestas" muestra 30 chips y debajo "Mostrar más (N)", que suma 30 por vez; al ver todos, el botón pasa a "Mostrar menos".
- **Moderadas**: si hay grupos ocultos o filtrados, al final una línea "N respuestas moderadas" (`Accordion` de una fila) que los lista con su marca; no cuentan para `max` ni para los niveles.
- **Móvil**: los tamaños bajan a 24 / 20 / 14.

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Chip de un grupo | Cualquier nivel | `TieredWordChip` (nuevo) + `Tooltip` | normal, hover, focus | Hover o foco | Tooltip con las variantes del grupo y su conteo ("hola (3), Hola! (1)"); el lector anuncia "palabra, N respuestas" | Tab |
| "Mostrar más (N)" | Debajo de "Otras respuestas" | `Button` ghost sm | normal, hover, focus, oculto (sin más) | Clic | Suma 30 chips y el foco pasa al primero nuevo | Enter |
| "Mostrar menos" | Mismo lugar, con todo visible | `Button` ghost sm | normal, hover, focus | Clic | Vuelve a 30 chips y desplaza la tarjeta a la vista | Enter |
| "N respuestas moderadas" | Pie del ranking | `Accordion` | colapsado, expandido, focus | Clic | Muestra u oculta los grupos moderados | Enter / Espacio |
| "Ver como tabla" | Columna de acciones (P7.4) | `IconButton` | normal, hover, focus, seleccionado | Clic | Tabla "Palabra, Respuestas, Nivel, Variantes" con todos los grupos, sin límite | — |

**Estados**

| Estado | Qué se ve | Texto |
|---|---|---|
| Sin respuestas | La tarjeta sin ranking | "Nadie respondió esta pregunta." |
| Todas moderadas | Solo la línea de moderadas | "Todas las respuestas de esta pregunta están moderadas." |
| Nivel único (`max` = 1) | Un bloque, sin atenuar | Título "Todas las respuestas" |

**Exportación**
- **Excel**: la hoja de la pregunta trae las respuestas en crudo (F7-16) y, al lado, la tabla "Palabra, Respuestas, Nivel, Variantes" ordenada como en la tarjeta, con todos los grupos y el nivel escrito en el idioma de quien exporta.
- **PDF y PNG**: la página de la slide muestra el ranking con la misma regla y los mismos tamaños. "Más popular" y "También destacadas" van completos; "Otras respuestas" llena el espacio que queda y cierra con "y N respuestas más" si no entran. Sin "Mostrar más" ni moderadas.

#### P7.4b — Escala en Resultados (P-139)

La tarjeta de la escala usa la misma visualización que en vivo (Fase 6, P-139), estática y en su valor final:
- **Una fila por afirmación**: el texto a la izquierda (~30 %) y el eje a la derecha, con las marcas de cada valor y las etiquetas de mínimo y máximo debajo.
- **Línea hasta el promedio**: una barra de 4 px en `primary` desde el mínimo del eje hasta el promedio, que termina en un marcador con el valor ("4,0", un decimal, formato del idioma; F6-60).
- **Curva de distribución**: sobre el eje, un área translúcida (`primary` al 20 %) que une los conteos de cada valor, con la altura relativa al valor más votado de esa afirmación.
- **Pie de la fila**: "N respuestas" y, si hubo, "N saltos" (`fg-muted`); con 1, "1 salto".
- **Promedio general**: si la slide lo tiene activo, "Promedio general X,X" arriba a la derecha de la tarjeta.
- "Ver como tabla": "Afirmación, Promedio, Respuestas, Saltos" y una columna por valor con su conteo. El Excel trae esas mismas columnas; el PDF y el PNG dibujan la visualización igual que la tarjeta.

| Estado | Qué se ve | Texto |
|---|---|---|
| Afirmación sin respuestas | La fila sin línea ni curva | "Sin respuestas" |
| Solo saltos | La fila sin línea ni curva y el pie | "Sin respuestas · N saltos" |

#### P7.5 — Vista Participantes

**Mapa de zonas**
- **Arriba, a la izquierda**: título "Participantes" y, si `requireNames=false`, el `Chip` "Sesión anónima".
- **Arriba, a la derecha**:
  - `Input` de búsqueda "Buscar participante" (240 px);
  - `Select` "Ordenar por": "Participante (A–Z)" por defecto, "Más participativos" y "Puntaje" (solo con quiz);
  - "Filtrar" (`Menu`): por pregunta y resultado ("Respondió", "No respondió", "Correcta", "Incorrecta").
- **Centro**: `DataTable` (F7-09).
  - **Columnas fijas**: "Participante" (`Avatar` + nickname) y "Participación" (columna resaltada con fondo de selección suave, mini `ProgressBar` y %).
  - **Una columna de unos 200 px por pregunta**: el encabezado lleva el ícono, "P{n}" y el título truncado con `Tooltip`.
  - **Celdas**: en el quiz, `Chip` ✓ (`success`) o ✗ (`danger`) con la respuesta; en las abiertas, hasta 3 respuestas y "+N"; "—" si no respondió.
- **Abajo**: fila fija de totales (F7-44): "N participantes", "X % promedio" y, por pregunta, "Y % respondió".
- **Paginación**: "Cargar más" al final (cursor, de a 50).
- **Móvil**: solo "Participante" queda fija; la búsqueda ocupa una fila propia, y "Ordenar" y "Filtrar" se vuelven `IconButton`.

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Buscar participante | Arriba, derecha | `Input` con ícono de lupa | normal, focus, con texto (muestra ×) | Escribir | Filtra por nickname, sin distinguir mayúsculas ni tildes, con espera de 250 ms | Esc borra |
| Ordenar por | Arriba, derecha | `Select` | normal, hover, focus, abierto | Elegir | Reordena (`instant`, DS) | — |
| Filtrar | Arriba, derecha | `Button` secondary sm + `Menu` con componente nuevo: `Checkbox` (el DS no tiene una casilla suelta, fuera de `ChoiceCard`) | normal, hover, focus, abierto; con filtros activos muestra "Filtrar · N" | Elegir pregunta y resultado | Aplica el filtro (F7-11) | — |
| Encabezado de columna | Tabla | `DataTable` | normal, hover, focus, ordenado (`aria-sort`) | Clic, Enter o Espacio | Ordena por esa columna | Enter / Espacio |
| "Cargar más" | Pie de la tabla | `Button` secondary | normal, hover, focus, cargando, oculto si no hay más | Clic | Trae la página siguiente | — |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando | `Skeleton` de 8 filas | — |
| Sin participantes | `EmptyState` | "Nadie participó en esta sesión." |
| Filtro sin resultados | `EmptyState` chico dentro de la tabla | "Ningún participante coincide con el filtro." · acción "Limpiar filtros" |
| Error | Igual que P7.1 | "No pudimos cargar los participantes." · "Reintentar" |
| Límite del plan | `LockedContent` (P7.1) | — |

#### P7.6 — Menú "Exportar" y progreso de la exportación

**Mapa de zonas**: `Menu` de 280 px alineado al borde derecho del botón.
- **Ítems**:
  - "Excel (todas las respuestas)" (`results.export.xlsx`);
  - "PDF de las slides con resultados", con un submenú "Todas las slides" y "Elegir slides…" (`results.export.pdf`).
- **Pie del menú**, en texto `fg-muted`: "Se exporta: {sesión elegida o Todas las sesiones}".
- **Progreso**: no bloquea la página. Se ve un `Toast` info con spinner, "Estamos preparando tu archivo…". Después llega un `Toast` success "Tu archivo está listo" con la acción "Descargar" (F7-37) o un `Toast` error "No pudimos generar el archivo." con "Reintentar" (F7-20). La campana recibe `results.export_ready` (Notificaciones).

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Excel (todas las respuestas)" | Menú | Ítem de `Menu` (+ `PaidFeatureBadge` sin entitlement) | normal, hover, focus, disabled visual | Clic o Enter | Con entitlement: `POST /exports` (XLSX) y el toast de progreso. Sin entitlement: `UpgradeDialog`, sin request | ↑ / ↓ / Enter |
| "PDF de las slides con resultados" | Menú | Ítem con submenú | normal, hover, focus, abierto | Hover, → o Enter | Abre el submenú | → |
| "Todas las slides" | Submenú | Ítem de `Menu` | normal, hover, focus | Clic | Pide el PDF con `slideIds = null` | Enter |
| "Elegir slides…" | Submenú | Ítem de `Menu` | normal, hover, focus | Clic | Abre el diálogo P7.7 | Enter |
| "Descargar" | `Toast` de éxito | Acción del `Toast` | normal, hover, focus | Clic | Abre `GET /api/exports/:id/download` | — |
| "Reintentar" | `Toast` de error | Acción del `Toast` | normal, hover, focus, cargando | Clic | Crea un intento nuevo (F7-38) | — |

**Desde el editor (P-143)**: el menú "Opciones de la presentación" (Fase 2, P2.3a) tiene "PDF de las slides con resultados" y "Elegir slides…". Usan el mismo `POST /api/presentations/:id/exports` (`format = PDF`, `sessionId = null`), el mismo `PaidFeatureBadge` y `UpgradeDialog` sin `results.export.pdf`, el diálogo P7.7 y los mismos `Toast` de progreso, listo y error. Si la presentación no tiene sesiones, el PDF sale igual, con las slides y "Sin respuestas todavía" en cada pregunta. Se exige la acción VIEW, como aquí.

**Estados**:
- **Cargando**: mientras el `POST` está en vuelo, el ítem queda deshabilitado con spinner (no hay doble pedido por doble clic).
- **Límite del plan**: los ítems sin entitlement llevan la estrella y abren `UpgradeDialog`.
- **Sin permiso**: el botón "Exportar" requiere la acción VIEW; un VIEW sin acceso a la presentación no llega a la página (404).

#### P7.7 — Diálogo "Elegir slides"

**Mapa de zonas**: `Dialog` de 720 px. Arriba, "Elegir slides para el PDF" y el contador "N seleccionadas". En el centro, una grilla de `SlideThumbnail` de 3 columnas (2 en móvil), cada una con un `Checkbox` en la esquina superior izquierda y su número debajo; las slides saltadas se ven atenuadas pero se pueden elegir. Abajo, "Seleccionar todas" / "Quitar todas" a la izquierda y "Cancelar" + "Exportar PDF" a la derecha.

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Miniatura | Grilla | `SlideThumbnail` + `Checkbox` (nuevo) | normal, hover, focus, seleccionado (borde `primary` 2 px) | Clic o Espacio | Marca o desmarca la slide | Espacio |
| "Seleccionar todas" / "Quitar todas" | Pie, izquierda | `Button` ghost sm | normal, hover, focus | Clic | Marca o desmarca todas | — |
| "Exportar PDF" | Pie, derecha | `Button` primary | normal, hover, focus, disabled (0 seleccionadas), cargando | Clic | Pide el PDF con esos `slideIds` (F7-18) y cierra | ⌘Enter |
| "Cancelar" | Pie, derecha | `Button` ghost | normal, hover, focus | Clic | Cierra sin pedir nada | Esc |

**Estados**: cargando (`Skeleton` de miniaturas); sin slides, que no ocurre porque la página ya exige sesiones.

#### P7.8 — Borrar resultados (`ConfirmDialog` de dos pasos, F7.4)

**Mapa de zonas**
- **Paso 1**: título "Borrar resultados". Tabla con "Sesiones: N", "Respuestas: M", "Participantes: P" y, si las hay, "Calificaciones: C". Texto "Esto no se puede deshacer." Botones "Cancelar" y "Continuar".
- **Paso 2**: entra con translateX 16 px. Texto "Escribe «{nombre de la presentación}» para confirmar.", un `Input` y los botones "Volver" y "Borrar" (`destructive`).

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Continuar" | Paso 1, pie | `Button` primary | normal, hover, focus | Clic | Pasa al paso 2 | Enter |
| Campo de confirmación | Paso 2 | `Input` | normal, focus, error | Escribir | Compara exacto, sin espacios al inicio ni al final | — |
| "Borrar" | Paso 2, pie | `Button` destructive | disabled hasta que el nombre coincide (F7-29), hover, focus, cargando | Clic | `DELETE /results`; cierra, `Toast` "Resultados borrados" y vuelve a cargar la página | Enter (solo habilitado) |
| "Volver" / "Cancelar" | Pie | `Button` ghost | normal, hover, focus | Clic | Vuelve al paso 1 / cierra | Esc cierra |

**Desde el banner del editor (P-111)**: la Fase 2 muestra el banner al volver de presentar y su "Borrar resultados" abre **este mismo diálogo** (mismo componente, mismo `DELETE /results`), con `sessionId` = la sesión que acaba de terminar. Al confirmar, el banner desaparece, el número de la pestaña se recalcula y se ve el `Toast` "Resultados borrados"; el editor no se recarga. Sin la acción EDIT, el banner solo ofrece "Ver resultados".

**Estados**:
- **Sesión en curso**: error inline "Termina la sesión para borrar los resultados" (409 `SESSION_LIVE`, F7-30).
- **Error**: "No pudimos borrar los resultados. Inténtalo de nuevo."
- **Sin permiso**: sin la acción EDIT no se ve el menú ⋯.

#### P7.9 — Historial en vivo (F7.3)

En Herramientas de sesión de la Fase 3, "Historial" abre un `SidePanel` de 360 px a la derecha, sin tapar la slide. Tiene la lista de sesiones anteriores (fecha, duración y participantes, de la más reciente a la más vieja). Al elegir una, se ve la visualización estática de la slide actual en esa sesión, con "Volver a la sesión actual". Con una sola sesión, "Historial" aparece deshabilitado con el `Tooltip` "Todavía no hay sesiones anteriores". Como el historial se ve en la pantalla que se proyecta, una slide en modo "Privadas" (P-110) muestra solo el aviso "Resultados privados" sin datos. Lo que dice la Fase 3 sobre ese menú tiene prioridad.

#### P7.10 — Resumen compartido público (`/r/{token}`)

**Mapa de zonas**
- **Arriba**: logo de Tribu, título de la presentación y fecha de la sesión, o "Todas las sesiones".
- **Centro**: las tres métricas de P7.2 en solo lectura. "Respuestas correctas del quiz" muestra solo el porcentaje, sin ranking ni nombres (F7-26). La calificación no aparece: es una señal para quien presenta (P-128).
- **Abajo**: "Crea tu propia presentación interactiva", que lleva al registro.
- **Móvil**: una columna.

**Estados**:
- **Link revocado o inválido**: 404 con "Este link ya no está disponible." (F7-27).
- **Cargando**: SSR, así que no hay estado de carga visible.

#### P7.11 — Resultados para participantes (`/v/{voteKey}/results`, P-128)

**Mapa de zonas** (pensada para el celular, 375 px, `ParticipantShell`; en escritorio, columna centrada de 640 px):
- Arriba: título de la presentación, fecha de la sesión y "Resultados".
- Centro: una tarjeta por pregunta visible, en el orden de las slides, con el título y la visualización final estática (F7-36). En el quiz, ✓ en la correcta y debajo "Tu respuesta: {respuesta}" con ✓ o ✗ (o "No respondiste").
- Al final, si hubo quiz: "Ranking final" con el top 10 y, si quien mira está fuera, una fila extra "Tú · Puesto X de N · P pts".
- Pie: "Crea tu propia presentación interactiva", que lleva al registro.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Ver como tabla" | Pie de cada tarjeta | `Button` ghost sm | normal, focus, seleccionado | Toque | Alterna la visualización y una tabla accesible con las mismas cifras | — |
| "Volver" | Arriba a la izquierda | `IconButton` ghost | normal, focus | Toque | Vuelve a la pantalla de fin (P4.11 de la Fase 4) | — |

**Estados**:

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando | `Skeleton` de tres tarjetas | — |
| Todas privadas | `EmptyState` (solo si se llega por URL) | "Quien presenta eligió no compartir los resultados de esta sesión." |
| Link "Privado" sin acceso | 404 de la app | "No encontramos estos resultados." |
| Resultados borrados | 404 de la app | "Estos resultados ya no están disponibles." |
| Error | `EmptyState` de error | "No pudimos cargar los resultados." · "Reintentar" |
| Límite del plan | No aplica: la página no depende de P-8 porque es de una sola sesión | — |

### Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional.

#### F7.1 — Resumen, preguntas y participantes

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F7-01 | Una presentación con 3 sesiones | Se abre Resultados | El selector muestra "Todas las sesiones" y las 3, con fecha, duración y cantidad de participantes, de la más reciente a la más vieja | I, E | `results.e2e › selector` |
| F7-02 | 9 participantes con al menos un aporte sobre 100 unidos | Se calcula la participación | "9 %" con semáforo "bajo" (< 30 % bajo, 30–60 % medio, > 60 % alto) | U | `engagement.spec` |
| F7-03 | Una sesión sin preguntas de quiz | Se mira el Resumen | No aparece la tarjeta "Respuestas correctas" | E | `results.e2e › sin quiz` |
| F7-04 | Un quiz | Se mira el Resumen | % de correctas = respuestas correctas ÷ respuestas de quiz, con el ranking final | U, I | `quiz-summary.spec` |
| F7-05 | Aportes | Se calcula | Respuestas + preguntas de Q&A + votos (reacciones aparte), desglosados | U | `contributions.spec` |
| F7-06 | "Todas las sesiones" | Se mira el Resumen | Los totales suman todas las sesiones y la participación es el promedio ponderado por participantes | U | `summary-all.spec` |
| F7-07 | La vista Preguntas | Se abre | Una tarjeta por pregunta con su visualización final estática, "N/M respondieron" y "Ver como tabla". Es la misma que en vivo salvo la nube, que se muestra como ranking por niveles (P-142, P7.4a), y la escala, con línea hasta el promedio, curva y "N saltos" (P-139, P7.4b). La nube se construye en P1, con la Fase 5 | E | `results.e2e › preguntas` |
| F7-08 | Una pregunta de cada tipo existente | Se renderiza en Resultados | Cada handler aporta su `summary` y su visualización. Un tipo sin renderer muestra "Sin vista disponible" sin romper la página | U, E | `result-renderers.spec` |
| F7-09 | La vista Participantes con 500 filas | Se scrollea | Paginación por cursor; columnas fijas (participante, participación) y scroll horizontal por pregunta | E, NF | `participant-matrix.e2e` |
| F7-10 | Una sesión con `requireNames=false` | Se mira Participantes | Muestra el nickname elegido y la marca "Sesión anónima"; "Participante N" aparece solo después de anonimizar (F7-31) | E | `participant-matrix.e2e › anónima` |
| F7-11 | La matriz | Se filtra por "respondió mal la pregunta 2" | Muestra solo esas filas | E | `participant-matrix.e2e › filtro` |
| F7-12 | Respuestas ocultas o filtradas (Fase 5) | Se miran | Aparecen marcadas y no cuentan en los agregados | I | `results.int › moderadas` |
| F7-13 | El resumen precalculado (`sessionSummary`) | Termina una sesión | El job lo calcula; al visitar Resumen se lee sin agregaciones pesadas (< 200 ms con 5.000 respuestas) | I, NF | `session-summary.int` |
| F7-14 | Un usuario sin acceso a la presentación | Pide cualquier endpoint de resultados | 404 | I | `results-access.int` |

#### F7.2 — Exportar

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F7-15 | "Exportar → Excel" | Se pide | 202 con `exportId`; aparece "Estamos preparando tu archivo…" y, al terminar, un toast con el link (evento `export.ready` en el canal del usuario) | I, E | `export.int › xlsx` |
| F7-16 | El Excel generado | Se abre | Hoja "Resumen", hoja "Participantes" (una columna por pregunta) y una hoja por pregunta con las respuestas en crudo; la nube incluye la variante original y el grupo; tildes y emojis correctos | U, E | `xlsx-model.spec`, `export.e2e › abrir` |
| F7-17 | "PDF de las slides" con 20 slides | Se pide | Se genera en segundo plano en < 30 s, con las visualizaciones finales | I, NF | `export.int › pdf` |
| F7-18 | "Elegir slides" | Se eligen 3 | El PDF tiene exactamente esas 3 | I | `export.int › pdf parcial` |
| F7-19 | El worker que muere a mitad de una exportación | Se reintenta | Termina, sin generar dos archivos (idempotencia por `exportId`) | I | `export.int › reintento idempotente` |
| F7-20 | Una exportación que falla 3 veces | Se agotan los reintentos | Estado FAILED y toast "No pudimos generar el archivo. Reintentar" | I | `export.int › fallida` |
| F7-21 | Una exportación READY | Se pide `GET /api/exports/:id/download` antes y después de los 7 días | Antes: 302 a una URL firmada de 5 min. Después: 410 `EXPORT_EXPIRED` y `status=EXPIRED`. Una URL firmada vencida da 4xx (contrato de `BlobStorage`) | C, I | `blob-storage.contract › vencimiento`, `export.int › vencido` |
| F7-22 | Los adapters MinIO y disco local | Corre la suite de contrato de `BlobStorage` | Pasan put, signedUrl, vencimiento y delete | C | `blob-storage.contract` |
| F7-23 | Un evento en el outbox sin despachar hace más de 60 s | Se mide | `tribu.outbox.lag_seconds` lo refleja, se loguea WARN `outbox.lag` y la alerta se dispara | I | `outbox.int › lag` |
| F7-24 | El dispatcher que entrega dos veces el mismo evento | Se consume | El consumidor lo procesa una sola vez (`eventId`) | C | `outbox-dispatcher.contract` |

#### F7.3 — Historial y compartir

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F7-25 | En vivo, Herramientas → Historial | Se abre | Lista las sesiones anteriores y permite ver los resultados de cada pregunta sin salir de la presentación | E | `history.e2e` |
| F7-26 | "Compartir resumen" | Se crea un link | Abre `/r/{token}` sin login: solo el Resumen, sin nombres de participantes, con `noindex` | I, E | `share-link.int`, `share-link.e2e` |
| F7-27 | Un link compartido revocado | Se abre | 404 | I | `share-link.int › revocado` |

#### F7.4 — Borrar resultados

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F7-28 | "Borrar resultados" de una sesión | Se confirma en dos pasos (resumen + escribir el nombre) | Se borran respuestas, agregados, puntajes, calificaciones (P-128) y el resumen de esa sesión; las demás quedan intactas | I, E | `clear-results.int › por sesión` |
| F7-29 | La confirmación | Se escribe mal el nombre | El botón "Borrar" sigue deshabilitado | E | `clear-results.e2e › confirmación` |
| F7-30 | Una sesión LOBBY o LIVE | Se intenta borrar desde la página de Resultados | 409 `SESSION_LIVE` "Termina la sesión para borrar los resultados" | I | `clear-results.int › sesión en vivo` |

#### F7.5 — Retención (P-13)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F7-31 | Una sesión terminada hace 12 meses y 1 día, y otra igual vinculada a una evaluación | Corre `anonymize-participants` | En la primera: nicknames a "Participante N" (N según `joinedAt`, empezando en 1) y `avatarKey` borrado; resumen y conteos sin cambios. La vinculada a una evaluación no se toca (R12.17) | I (FakeClock) | `retention.int › anonimiza` |
| F7-32 | El job | Corre dos veces | No renumera ni cambia nada la segunda vez | I | `retention.int › idempotente` |
| F7-33 | Una sesión de 11 meses | Corre el job | No la toca | I | `retention.int › antes de plazo` |


#### Motion y comportamiento visual

Valores de [[Sistema de diseño y biblioteca de componentes]]: las tolerancias son ±10 % salvo que se indique otra cosa. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F7-34 | La página de Resultados | Carga | `Skeleton` en las tarjetas del resumen y en la matriz; las tarjetas aparecen con fade `slow` escalonado 40 ms | E | `results.motion.e2e › carga` |
| F7-35 | Cambio de pestaña Resumen / Preguntas / Participantes | Se cambia | El indicador de `SegmentedTabs` se desliza (250 ms); el contenido cambia con fade 150 ms | E | `results.motion.e2e › tabs` |
| F7-36 | Las visualizaciones de Resultados | Se muestran | Son estáticas: se ven en su valor final sin animación de crecimiento (no es en vivo) | E | `results.motion.e2e › estático` |
| F7-37 | Una exportación lista | Llega `export.ready` | `Toast` de éxito desde abajo (250 ms) con la acción "Descargar"; se cierra a los 5 s salvo hover | E | `export.motion.e2e › toast` |


#### F7.6 — Correcciones y cobertura de la revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F7-38 | Una exportación FAILED | El usuario toca "Reintentar" | Se crea un intento nuevo en PENDING con los mismos parámetros; la FAILED queda en el historial | I, E | `export.int › reintentar` |
| F7-39 | Una exportación de otro usuario sin acceso a la presentación | Se pide su descarga o estado | 404 `NOT_FOUND` | I | `export.int › ajena` |
| F7-40 | Una exportación READY de hace 7 días | Corre el job de vencimiento | Pasa a EXPIRED y su blob se borra de `BlobStorage` | I (FakeClock) | `export.int › expira` |
| F7-41 | Free sin `results.export.image` | Pide la descarga PNG de una pregunta | Por API: 402 `UPGRADE_REQUIRED` con `feature='results.export.image'` y el plan mínimo. En la UI, el botón lleva `PaidFeatureBadge` y al tocarlo abre `UpgradeDialog`, nunca un toast de error (P-22) | I, E | `export.int › png pago` |
| F7-42 | Un plan con `results.export.image` | Pide la PNG de una pregunta | Recibe un PNG de la visualización final con el tema de la presentación | I | `export.int › png` |
| F7-43 | Un deep link a una pregunta | Se abre | La página de Resultados abre con esa pregunta desplegada y en foco | E | `results.e2e › deep link` |
| F7-44 | La tabla de participantes | Se mira el pie | Muestra los totales: participantes, respuestas y promedio de puntaje (si hubo quiz) | E | `participant-matrix.e2e › totales` |
| F7-45 | Una presentación con una sesión vinculada a una evaluación (Fase 12) | Se abre la página de Resultados | Esa sesión muestra "Ver evaluación", que lleva a la evaluación; las demás no lo muestran | E | `results.e2e › ver evaluación` |


#### F7.7 — Pantallas en detalle (relevamiento 27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F7-46 | La página de Resultados | Se cambia de vista o de sesión | La URL cambia a `?tab=` (`summary`, `questions` o `participants`) y `?session=`; recargar conserva la vista y la sesión, y "Atrás" vuelve a la anterior | E | `results.e2e › estado en la url` |
| F7-47 | Una presentación sin sesiones terminadas | Se abre Resultados | `EmptyState` "Todavía no hay resultados" con "Presentar"; "Exportar", el menú ⋯ y el selector de sesión deshabilitados | E | `results.e2e › vacío` |
| F7-48 | Una sesión LIVE de la presentación | Se abre Resultados | La sesión en curso no está en el selector y arriba se ve "Hay una sesión en curso. Sus resultados aparecen aquí cuando termine." | E | `results.e2e › sesión en curso` |
| F7-49 | El acordeón del Resumen con "Participación" expandida | Se expande "Aportes" con clic, Enter o Espacio | "Participación" se colapsa: solo una fila abierta a la vez, con `aria-expanded` correcto en cada una | E | `summary-accordion.e2e` |
| F7-50 | "Participación" expandida | Se toca la barra de la pregunta 3 | Pasa a Preguntas con la pregunta 3 en foco (`?tab=questions&q=`) | E | `summary-accordion.e2e › ir a pregunta` |
| F7-51 | "Respuestas correctas del quiz" expandida con 25 jugadores | Se mira y se toca "Ver todos" | Muestra los 10 primeros por puntaje; "Ver todos" lleva a Participantes ordenado por puntaje | E | `summary-accordion.e2e › ranking` |
| F7-52 | Aportes con 7 respuestas, 2 preguntas y 1 voto | Se expande | Muestra 70 %, 20 % y 10 %, enteros que suman 100 (el resto del redondeo va al mayor) | U | `contributions.spec › porcentajes` |
| F7-53 | El badge de participación | Se renderiza en cada nivel | "Bajo", "Medio" o "Alto" con ícono y texto, además del color (`danger`, `warning`, `success`) | U, E | `engagement-badge.spec` |
| F7-54 | "Compartir resumen" con un link activo ya creado | Se abre el diálogo y se toca "Copiar" | Reutiliza ese link (no crea otro), lo copia y muestra el `Toast` "Link copiado" | I, E | `share-link.e2e › reutiliza` |
| F7-55 | El diálogo con un link activo | Se elige "Dejar de compartir" y se confirma | El link queda revocado (abrirlo da 404) y el diálogo ofrece "Crear link nuevo" | I, E | `share-link.e2e › dejar de compartir` |
| F7-56 | Un usuario con VIEW o COMMENT (Fase 9) | Abre Resultados | No ve "Compartir resumen" ni el menú ⋯ de borrar; por API, crear un link o borrar resultados da 403 | I, E | `results-access.int › por rol` |
| F7-57 | Una pregunta de quiz en la vista Preguntas | Se mira el encabezado de su tarjeta | `Chip` "N/M" con el tooltip "N de M participantes respondieron" y `Chip` "X % correctas"; en una pregunta que no es de quiz, solo "N/M" | E | `results.e2e › chips de pregunta` |
| F7-58 | "Descargar Excel de esta pregunta" | Se pide | Se crea una exportación XLSX con `slideIds = [esa slide]`; el Excel trae la hoja "Resumen" y la hoja de esa pregunta, y respeta `results.export.xlsx` | I | `export.int › xlsx por pregunta` |
| F7-59 | La vista Preguntas en un ancho de 375 px | Se mira una tarjeta | Las acciones pasan a un menú ⋯ en el encabezado y la visualización ocupa todo el ancho, sin scroll horizontal de la página | E | `results.e2e › móvil` |
| F7-60 | La matriz de participantes | Se busca "jose" | Encuentra a "José" y a "JOSEFINA" (sin distinguir mayúsculas ni tildes); Esc borra la búsqueda | U, E | `participant-matrix.e2e › buscar` |
| F7-61 | La matriz | Se ordena por "Más participativos" | Las filas quedan por participación descendente y, ante un empate, por nickname A–Z | U | `participant-sort.spec` |
| F7-62 | Un filtro sin coincidencias | Se aplica | "Ningún participante coincide con el filtro." con "Limpiar filtros", que restaura la tabla completa; el botón muestra "Filtrar · N" mientras haya filtros activos | E | `participant-matrix.e2e › filtro vacío` |
| F7-63 | Una celda de una pregunta no respondida | Se mira con lector de pantalla | Muestra "—" y se anuncia "Sin respuesta" | E | `participant-matrix.e2e › a11y` |
| F7-64 | Un plan sin `results.export.xlsx` o sin `results.export.pdf` | Abre "Exportar" y toca ese ítem | El ítem lleva `PaidFeatureBadge`, abre `UpgradeDialog` con el plan mínimo y no se hace ningún `POST /exports` | E | `export.e2e › paywall` |
| F7-65 | "Exportar → Excel" | Se hace doble clic | Sale un solo `POST /exports`: el ítem queda deshabilitado con spinner hasta la respuesta | E | `export.e2e › doble clic` |
| F7-66 | El diálogo "Elegir slides" | Se quitan todas | "Exportar PDF" queda deshabilitado y el contador dice "0 seleccionadas"; con "Seleccionar todas" vuelve a habilitarse y cuenta todas, incluidas las saltadas | E | `export.e2e › elegir slides` |
| F7-67 | Una sesión fuera de las 3 más recientes en Free (P-8) | Se abre el selector | Esa sesión lleva un candado; al elegirla, el Resumen se ve y Preguntas y Participantes muestran `LockedContent` (F8-06) | E | `locked-results.e2e › selector` |
| F7-68 | Un error 500 al cargar la vista Preguntas | Se toca "Reintentar" | Se vuelve a pedir solo esa vista; el selector y las otras vistas no se recargan | E | `results.e2e › reintentar` |
| F7-69 | "Borrar resultados" en el paso 2 | Se escribe el nombre con espacios al final | Se acepta (se recortan los espacios al inicio y al final); otra diferencia mantiene "Borrar" deshabilitado (F7-29) | U, E | `clear-results.e2e › recorte` |
| F7-70 | Herramientas de sesión con una sola sesión de la presentación | Se mira "Historial" | Aparece deshabilitado con el tooltip "Todavía no hay sesiones anteriores" | E | `history.e2e › una sesión` |
| F7-71 | El resumen público `/r/{token}` de una sesión con quiz | Se abre | "Respuestas correctas del quiz" muestra solo el porcentaje, sin ranking ni nombres; el pie lleva "Crea tu propia presentación interactiva" | E | `share-link.e2e › público` |


#### F7.8 — Decisiones del 27-nov (P-110 a P-128)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F7-72 | Una presentación con 2 sesiones de 4 y 6 participantes y una vista previa con 3 respuestas de prueba | Se mira la pestaña "Resultados" (editor y página de Resultados) | El badge dice 10 (participantes de todas las sesiones, P-120); sin sesiones, 0 en `fg-muted`. Coincide con F2-83 | I, E | `results-tab-badge.e2e` |
| F7-73 | Respuestas de prueba hechas en la vista previa (P-112) | Se piden las sesiones, el resumen, las preguntas, los participantes, una exportación y el historial | Ninguno las incluye: no hay sesión de prueba en el selector ni en el historial, y no suman en totales, porcentajes, Excel ni PDF | I | `results.int › sin respuestas de prueba` |
| F7-74 | Una slide en modo "Privadas" (P-110) con respuestas | Quien presenta abre Preguntas y Participantes, y exporta | La tarjeta muestra la visualización completa con el `Chip` "Privada"; la matriz y el Excel/PDF la incluyen como cualquier otra | E | `results.e2e › slide privada` |
| F7-75 | Una slide en modo "Privadas" | Se abre en el Historial en vivo (P7.9) | Se ve "Resultados privados" sin datos; las slides en otros modos se ven normal | E | `history.e2e › privada` |
| F7-76 | El banner del editor tras presentar (P-111) | Se toca "Borrar resultados" y se confirma en dos pasos | Se abre P7.8 con la sesión recién terminada como alcance; al confirmar se borra solo esa sesión con el mismo `DELETE /results`, el banner desaparece, el badge se recalcula y aparece "Resultados borrados"; las sesiones anteriores quedan intactas | I, E | `clear-results.e2e › desde el banner` |
| F7-77 | Un usuario sin la acción EDIT | Vuelve al editor después de presentar | El banner solo ofrece "Ver resultados"; por API, borrar da 403 | I, E | `clear-results.int › banner sin permiso` |
| F7-78 | Una sesión con 3 calificaciones: 5, 4 y 4 | Se mira el Resumen y se expande "Calificación" | Muestra "4,3 ★" con el badge "3 calificaciones" y la distribución 5: 1 (33 %), 4: 2 (67 %), 3 a 1: 0 (0 %); los porcentajes suman 100 (el resto del redondeo va al mayor) (P-128) | U, E | `rating-summary.spec` |
| F7-79 | Una sesión sin calificaciones | Se mira el Resumen | No aparece la fila "Calificación" | E | `results.e2e › sin calificaciones` |
| F7-80 | "Todas las sesiones" con una sesión de 2 calificaciones (5 y 5) y otra de 8 (todas 3) | Se calcula la calificación | Promedio 3,4: suma de estrellas sobre el total de calificaciones, no promedio de promedios | U | `rating-summary.spec › todas las sesiones` |
| F7-81 | Una sesión con calificaciones | Se miran la matriz de participantes, su API, el Excel y el resumen público `/r/{token}` | Ninguno muestra la calificación de un participante; el resumen público no muestra la calificación; el Excel solo la trae agregada en la hoja "Resumen" (promedio, cantidad y distribución) | I, E | `rating-privacy.int` |
| F7-82 | Un participante de una sesión | Envía `stars` = 4 en vivo, después 2, y otra vez 3 a los 61 min de terminada la sesión | Las dos primeras responden 204 y queda 2 (la última); la tercera da 409 `RATING_CLOSED`. `stars` = 0 o 6 da 400. En una vista previa no se guarda nada (P-112) | I (FakeClock) | `session-rating.int` |
| F7-83 | Link de resultados "Público", una slide en "Al hacer clic", otra en "Privadas" y un quiz | El participante abre "Ver los resultados" | Ve la primera y el quiz con la correcta marcada, "Tu respuesta" con ✓/✗ y el ranking final (top 10 + su posición); la slide privada no aparece; las respuestas moderadas no se ven (P-110, P-128) | E | `participant-results.e2e` |
| F7-84 | Link de resultados "Privado" / todas las slides con preguntas en "Privadas" | Se abre `/v/{voteKey}/results` sin sesión con acceso / con link "Público" | 404 "No encontramos estos resultados." / `EmptyState` "Quien presenta eligió no compartir los resultados de esta sesión." | I, E | `participant-results.int › privacidad` |
| F7-85 | La respuesta de `GET /api/v/:voteKey/results` | Se inspecciona | No trae nombres salvo el top 10 del ranking del quiz, ni respuestas individuales de otros participantes, ni la calificación, ni datos de slides privadas | I | `participant-results.int › sin datos de otros` |
| F7-86 | La página de resultados para participantes abierta | Quien presenta borra los resultados de esa sesión | Al recargar: 404 "Estos resultados ya no están disponibles." | I | `participant-results.int › borrados` |


#### F7.9 — Decisiones del 27-nov (P-139, P-142 y P-143)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F7-87 | Grupos con conteos 8, 8, 5, 4, 3, 1 y 1 | Se calculan los niveles | "Más popular": los dos de 8. "También destacadas": 5 y 4 (≥ `ceil(8 × 0,5)` = 4). "Otras respuestas": 3, 1 y 1, con los de 1 atenuados | U | `word-cloud-tiers.spec › umbrales` |
| F7-88 | Grupos con conteo 1 solamente / un solo grupo con conteo 3 | Se calculan los niveles | Un solo nivel "Todas las respuestas" sin atenuar / solo "Más popular"; los niveles vacíos no se muestran | U | `word-cloud-tiers.spec › bordes` |
| F7-89 | Conteo máximo 3 y un grupo con 2 | Se calculan los niveles | El de 2 va a "También destacadas" (≥ `ceil(1,5)` = 2); con máximo 2, un grupo de 1 nunca entra en ese nivel (mínimo 2) | U | `word-cloud-tiers.spec › mínimo` |
| F7-90 | Un empate de conteo entre "árbol", "Arco" y "zorro" | Se ordena el nivel | Queda "Arco", "árbol", "zorro": orden alfabético del idioma sin distinguir mayúsculas ni tildes | U | `word-cloud-tiers.spec › orden` |
| F7-91 | El grupo "hola" con las variantes "hola" (3) y "Hola!" (1), y una respuesta oculta por moderación | Se mira la tarjeta | El chip dice "hola" con 4 y su tooltip lista las dos variantes; la oculta no cuenta para el máximo ni los niveles y aparece en "1 respuesta moderada" | I, E | `results.e2e › nube grupos y moderadas` |
| F7-92 | "Otras respuestas" con 75 grupos | Se toca "Mostrar más (45)" dos veces | Se ven 30, después 60 y después 75; el botón pasa a "Mostrar menos", que vuelve a 30. El foco va al primer chip nuevo en cada paso | E | `results.e2e › nube mostrar más` |
| F7-93 | Una nube en Resultados, en el Historial en vivo y en los resultados para participantes | Se miran las tres | Resultados muestra el ranking por niveles; el Historial en vivo (P7.9) y `/v/{voteKey}/results` (P7.11) muestran la nube, igual que en vivo | E | `results.e2e › nube por contexto` |
| F7-94 | Una nube con respuestas | Se exporta a Excel | La hoja de la pregunta trae las respuestas en crudo y la tabla "Palabra, Respuestas, Nivel, Variantes" con todos los grupos, en el orden de la tarjeta y con el nivel en el idioma de quien exporta | U, I | `xlsx-model.spec › nube por niveles` |
| F7-95 | Una nube con 120 grupos | Se exporta a PDF y a PNG | La página muestra "Más popular" y "También destacadas" completos y "Otras respuestas" hasta llenar el espacio, con "y N respuestas más"; los niveles coinciden con la tarjeta (`rankWordCloudTiers`) | I | `export.int › pdf nube` |
| F7-96 | Una escala 1–5 con la afirmación A respondida 5, 4 y 3, y un salto | Se mira su tarjeta en Preguntas | Fila de A con la línea hasta "4,0", la curva de distribución sobre el eje y el pie "3 respuestas · 1 salto"; sin animación (F7-36) | E | `results.e2e › escala` |
| F7-97 | Una afirmación sin respuestas y otra solo con 2 saltos | Se miran sus filas | "Sin respuestas" / "Sin respuestas · 2 saltos", sin línea ni curva | E | `results.e2e › escala sin respuestas` |
| F7-98 | Una escala con respuestas | Se exporta a Excel y se pide "Ver como tabla" | Las dos traen "Afirmación, Promedio, Respuestas, Saltos" y una columna por valor con su conteo; las cifras coinciden con la tarjeta | U, E | `xlsx-model.spec › escala` |
| F7-99 | Un plan con `results.export.pdf` en el editor y en Resultados de la misma presentación | Se pide el PDF desde cada lugar | Los dos hacen `POST /api/presentations/:id/exports` con `format = PDF`; el del editor con `sessionId = null` y el de Resultados con la sesión elegida. Los dos muestran "Estamos preparando tu archivo…" y el `Toast` "Tu archivo está listo" con "Descargar", y llega `results.export_ready` a la campana | I, E | `export.e2e › pdf desde editor y resultados` |
| F7-100 | Free sin `results.export.pdf` | Toca el PDF en el menú del editor o en "Exportar" de Resultados | En los dos se abre `UpgradeDialog` con el plan mínimo y no hay `POST`; por API, 402 `UPGRADE_REQUIRED` con `feature='results.export.pdf'` (coincide con F2-194) | I, E | `export.e2e › paywall pdf ambos` |
| F7-101 | Una presentación sin sesiones | Se pide el PDF desde el editor | Se genera con todas las slides y "Sin respuestas todavía" en cada pregunta; en Resultados "Exportar" sigue deshabilitado (F7-47) | I | `export.int › pdf sin sesiones` |

## Patrones de diseño usados

- **Strategy (extiende `QuestionTypeHandler`)**: cada handler agrega `toResultRows(aggregate, responses)` (filas para Excel y tabla) y `summary(aggregate)` (lo que muestra la vista "Preguntas"). Las Fases 4–6 los implementan para sus tipos.
- **Ports & Adapters, puertos nuevos**:
  - `BlobStorage`: `put(key, stream, contentType)`, `signedUrl(key, ttl)`, `delete(key)`. El default es `S3BlobStorage` apuntando a MinIO (en desarrollo y producción autoalojada), con `LocalDiskBlobStorage` para tests. Cambiar a S3 o R2 es solo cambiar la URL y las credenciales.
  - `DocumentRenderer`: `renderXlsx(model)` y `renderPdf(html)`. Los defaults son `ExcelJsRenderer` y `PlaywrightPdfRenderer` (Chromium headless sobre una ruta interna `/render/slides/:sessionId` que usa el mismo `SlideCanvas`).
  - `OutboxDispatcher`: el camino durable de eventos. `outbox_event` se escribe en la misma transacción y `PgBossOutboxDispatcher` lo entrega con reintentos.
- **Transactional Outbox**: `ExportRequested` se guarda en el outbox junto con la fila de `export`. El consumidor genera el archivo y emite `ExportReady` (de nuevo por el outbox), que dispara la notificación en tiempo real al usuario.
- **Read model / CQRS liviano**: `session_summary` (participantes, aportes, % de participación, % correctas, calificación agregada) se calcula al terminar la sesión (`SessionEnded` → job) y se recalcula si se borran resultados, para que el Resumen no agregue miles de filas en cada visita.

## Contratos

```ts
export const SessionSummaryDto = z.object({ sessionId: z.string().uuid(), startedAt: z.string().datetime(), durationSeconds: z.number().int(), participants: z.number().int(), engagementRate: Percentage, quizCorrectRate: Percentage.nullable(), contributions: z.object({ responses: z.number().int(), questions: z.number().int(), votes: z.number().int() }), perQuestionEngagement: z.array(z.object({ questionId: z.string().uuid(), rate: Percentage })), rating: SessionRatingSummary })
export const SessionRatingSummary = z.object({ average: z.number().min(1).max(5).nullable(), count: z.number().int(), distribution: z.array(z.number().int()).length(5) })
export const SessionRatingRequest = z.object({ stars: z.number().int().min(1).max(5) })
export const ParticipantResultsDto = z.object({ sessionId: z.string().uuid(), presentationTitle: z.string(), startedAt: z.string().datetime(), questions: z.array(z.object({ questionId: z.string().uuid(), type: z.string(), title: z.string(), summary: z.unknown(), ownAnswer: z.object({ value: z.unknown(), correct: z.boolean().nullable() }).nullable() })), quizLeaderboard: z.object({ entries: z.array(z.object({ nickname: z.string(), avatarKey: z.string().nullable(), score: z.number().int(), rank: z.number().int() })).max(10), ownRank: z.number().int().nullable(), ownScore: z.number().int().nullable(), totalPlayers: z.number().int() }).nullable() })
export const ExportRequest = z.object({ format: z.enum(['XLSX', 'PDF']), sessionId: z.string().uuid().nullable(), slideIds: z.array(z.string().uuid()).nullable() })
export const ExportDto = z.object({ id: z.string().uuid(), status: z.enum(['PENDING', 'READY', 'FAILED', 'EXPIRED']), downloadUrl: z.string().url().nullable(), expiresAt: z.string().datetime().nullable() })
```

`summary` de cada pregunta es el del handler (Strategy). `distribution` va de 5 a 1 estrellas. `ParticipantResultsDto` solo trae las preguntas con `responsesVisibility` distinto de `PRIVATE` (P-110; valores `LIVE` | `ON_CLICK` | `PRIVATE`, default `ON_CLICK`). Errores nuevos: 409 `RATING_CLOSED` "Ya no se puede calificar esta sesión".

## Backend

### Schema (migración `0007_results_exports`)

```ts
sessionSummary: sessionId pk → liveSession (cascade), data jsonb, computedAt
export:         id uuid pk, presentationId → presentation (cascade), requestedBy → user, format varchar(4), params jsonb (con `kind`; la Fase 12 suma `ASSESSMENT_GRADES`), status varchar(8), blobKey varchar(200) null, expiresAt null, createdAt
outboxEvent:    id uuid pk, type varchar(60), payload jsonb, occurredAt, dispatchedAt null, attempts int default 0; index (dispatchedAt) where dispatchedAt is null
resultShareLink: token varchar(32) pk, presentationId → presentation (cascade), sessionId null, createdBy → user, createdAt, revokedAt null
sessionRating:  sessionId → liveSession (cascade), participantId → participant (cascade), stars smallint check (stars between 1 and 5), createdAt, updatedAt; pk (sessionId, participantId)
```

### Endpoints

| Método | Ruta | Use case |
|---|---|---|
| GET | `/api/presentations/:id/results/sessions` | `ListSessionsWithSummary` (excluye las sesiones de vista previa, P-112; devuelve también `totalParticipants` para el badge, P-120) |
| GET | `/api/presentations/:id/results/summary?sessionId=` | `GetResultsSummary` |
| GET | `/api/presentations/:id/results/questions?sessionId=` | `GetQuestionResults` |
| GET | `/api/presentations/:id/results/participants?sessionId=&cursor=` | `GetParticipantMatrix` (paginado) |
| POST | `/api/presentations/:id/exports` · GET `/api/exports/:id` | `RequestExport`, `GetExport` |
| POST / DELETE | `/api/presentations/:id/results/share-links` | `CreateResultsShareLink`, `RevokeResultsShareLink` |
| GET | `/api/public/results/:token` | `GetSharedSummary` (sin login, sin nombres) |
| DELETE | `/api/presentations/:id/results?sessionId=` | `ClearResults` (amplía el de la Fase 2: borra resúmenes, calificaciones y recalcula; lo usa también el banner del editor, P-111) |
| PUT | `/api/v/:voteKey/sessions/:sessionId/rating` | `RateSession` (upsert; LIVE o hasta 1 h después de ENDED; P-128) |
| GET | `/api/v/:voteKey/results?sessionId=` | `GetParticipantResults` (sin login si el link es "Público"; excluye `responsesVisibility = PRIVATE`; P-110, P-128) |

## Frontend

- **Ruta**: `(app)/app/p/[presentationKey]/results`, con pestañas segmentadas Resumen / Preguntas / Participantes y el selector de sesión.
- **Componentes**:
  - `SummaryCards`: número grande, ícono y explicación en tooltip.
  - `QuestionResultCard`: reusa los renderizadores en vivo en modo estático, con "Ver como tabla"; la nube usa `WordResults` (`view="tiered"`) (P7.4a, con `TieredWordChip`) y la escala `ScaleResultChart` (P7.4b).
  - `rankWordCloudTiers`: función pura de dominio compartida por la tarjeta, el Excel, el PDF y el PNG (P-142).
  - `ParticipantMatrix`: `DataTable` del sistema de diseño (TanStack Table v8) con columnas fijas y scroll horizontal.
  - `ExportMenu` y `ExportToast` (el editor de la Fase 2 reusa `ExportToast`, el diálogo P7.7 y el mismo pedido de PDF, P-143) (escucha `export.ready` en el canal privado del usuario, `user.{userId}`, que el `RealtimeTokenIssuer` agrega para el presentador).
- **Ruta pública**: `(marketing)/r/[token]`, resumen compartido, SSR y `noindex`.
- **Ruta del participante**: `(participant)/v/[voteKey]/results`, resultados de una sesión para participantes (P7.11), `noindex`; reusa los renderizadores estáticos de `QuestionResultCard`.
- **`RatingSummary`**: fila "Calificación" del acordeón con la distribución (P-128).
- **`ClearResultsDialog`**: se exporta para que el banner del editor (Fase 2) lo abra con un `sessionId` (P-111).

## Observabilidad

- **Logs INFO**: `export.requested` / `ready` / `failed` (con formato, duración y tamaño) y `outbox.dispatched` (con tipo e intentos).
- **Logs WARN**: un evento del outbox con más de 5 intentos.
- **Métricas**:
  - `tribu.exports.duration` (histograma por formato);
  - `tribu.outbox.lag_seconds` (antigüedad del evento sin despachar más viejo; alerta si pasa de 60 s);
  - `tribu.blob.put.latency`.

## Tests

- **Unitarios**: cálculo de participación y del semáforo (CA1); `toResultRows` de cada handler existente; armado del modelo del Excel (CA2).
- **Contrato**:
  - `blobStorageContract` contra MinIO (Testcontainers) y disco local: put, signedUrl que vence, delete;
  - `outboxDispatcherContract`: entrega al menos una vez, reintenta y el consumidor idempotente ignora duplicados.
- **Integración**:
  - `RequestExport` → job → archivo en MinIO → `ExportReady`;
  - matar el worker a mitad de camino y reintentar no produce un archivo duplicado (CA3);
  - link vencido da 410 (CA4);
  - el resumen compartido no trae nombres (CA5);
  - borrar resultados de una sesión no afecta a las otras (CA6).
- **E2E**: correr una sesión con 3 tipos de pregunta, ir a Resultados, exportar el Excel y abrirlo. Las hojas y los conteos coinciden.

## Verificación

- [ ] Exportar a PDF una presentación de 20 slides en menos de 30 s.
- [ ] Revisar el Excel en Excel y en Google Sheets (tildes y emojis bien).
- [ ] Simular un evento del outbox atascado y ver la alerta de lag.

## Visto en la referencia, sin decidir

Lo tiene la referencia y Tribu no lo decidió. No se especifica como funcionalidad hasta que Gabriel lo apruebe:

- **Comparar una pregunta con otra** ("Beta" en la referencia): un popover en cada tarjeta de Preguntas con un combobox "Elegir una pregunta para comparar". El editor de la referencia tiene además "Comparar slides" en el menú contextual de la miniatura.
- **Nube de palabras en Resultados como ranking por niveles** en vez de la nube estática. → **Decidido: P-142** (P7.4a, F7-07 y F7-87 a F7-95; en vivo sigue la nube; se construye en P1).
- **PDF solo desde el editor**: la referencia sacó el PDF de Resultados y lo dejó en el menú de la presentación del editor. → **Decidido: P-143** (en los dos lugares con el mismo servicio, entitlement y progreso; P7.6, F7-99 a F7-101).
- **Visualización de la escala** (línea hasta el promedio, curva de distribución y "N saltos"). → **Decidido: P-139** (P7.4b, F7-96 a F7-98).
- **Contador del tab Resultados**: en la referencia el número junto a "Resultados" no abre nada. Tribu lo usaba como cantidad de sesiones y elige la sesión con el selector. → **Decidido: P-120** (cuenta participantes sumados de todas las sesiones y no abre nada; alineado con F2-83).
