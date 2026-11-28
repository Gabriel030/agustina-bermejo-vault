---
proyecto: tribu
tipo: brief de agentes
estado: vigente (27-nov-2026)
---

# Brief común: pasar el relevamiento detallado a las specs de Tribu

Cada agente recibe **uno o dos archivos de spec** para editar. Otros agentes editan otras specs en paralelo, así que **no se toca ningún otro archivo**: ni el Índice, ni el Plan de implementación, ni el Sistema de diseño.

Vault: `~/Documentos No SYNC/Obsidian-vault/tribu/` (las rutas tienen espacios, siempre entre comillas).

## Fuentes

En `Relevamiento detallado/`:
- `Relevamiento detallado - Editor.md`
- `Relevamiento detallado - En vivo.md`
- `Relevamiento detallado - App (home, biblioteca, resultados, cuenta).md`

Se leen las secciones que corresponden a tu spec. Cada archivo cierra con "Hallazgos para Tribu". Como apoyo: `docs/research/mentimeter/notes.md` en la worktree `/Users/gabriel/Documentos No SYNC/proyectos/agustina-bermejo-app/.claude/worktrees/mentimeter-quiz-app-281e5f`, y `Sistema de diseño y biblioteca de componentes.md` (tokens y componentes de Tribu: **mandan sobre los de Mentimeter**).

## Qué hay que lograr

Que cada pantalla y cada feature de tu spec quede descrita con **nivel de detalle minucioso**, para que un equipo la construya sin adivinar:

1. **Una sección "Pantallas en detalle"** dentro de la spec, después de los flujos. Lleva una subsección por pantalla, panel, menú o modal, con tres partes:
   - **Mapa de zonas**: qué hay arriba, a la izquierda, en el centro y a la derecha. Tamaños y posiciones relativos (por ejemplo, "rail izquierdo de 240 px"). Comportamiento responsive: escritorio, y móvil cuando aplica.
   - **Tabla de controles**: `| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |`. Los estados son normal, hover, focus, disabled, cargando y seleccionado.
   - **Estados de la pantalla**: vacía, cargando, error, sin permiso y límite del plan, con el texto de cada mensaje.
2. **Criterios de aceptación nuevos** (Dado / Cuando / Entonces, con nivel U/I/E y nombre de test) para todo comportamiento relevado que la spec todavía no cubre. Ejemplos:
   - qué pasa al hacer clic en cada opción;
   - validaciones con sus mensajes;
   - auto-ocultado de barras;
   - atajos de teclado;
   - tiempos y animaciones;
   - sincronización entre presentador y participante, con su latencia esperada.

   Van en una sección nueva `#### Fx.y — Pantallas en detalle (relevamiento 27-nov)`, al final de "### Criterios de aceptación". La numeración sigue después del máximo actual de la spec.
3. **Corregir o completar** criterios existentes que el relevamiento contradice o deja incompletos. Si cambias uno, lo anotas en el reporte.

## Reglas de identidad propia (obligatorias)

Tribu tiene identidad propia: se toma el **comportamiento, la estructura y la completitud** de la referencia, nunca su marca.
- **Estilos**: se usan los tokens y componentes del Sistema de diseño de Tribu (color, tipografía, radios, sombras, `motion.*`). Las medidas de la referencia solo sirven para proporciones y tamaños razonables. Si el DS no tiene un componente que hace falta, escribes "componente nuevo: X" y lo justificas en una línea.
- **Textos**: siempre propios, en español latinoamericano neutro con "tú", **nunca voseo** ("Ingresa", no "Ingresá"). No se copian textos de la referencia, salvo términos genéricos ("Votar", "Siguiente").
- **Decisiones**: las del `Indice.md` (P-1 a P-101) son ley. Si la referencia hace algo distinto a una decisión, gana la decisión, y en el reporte anotas que la referencia lo hace de otra forma.
- Lo que la referencia tiene y Tribu **no** decidió incluir no se agrega como funcionalidad nueva. Va a una sección "Visto en la referencia, sin decidir" al final de tu spec, para que Gabriel lo decida.

## Cómo editar

Con Python y el helper `specedit.py`, que está en `docs/research/mentimeter/` de la worktree de arriba. Se usa con `sys.path.insert(0, "<esa carpeta>")` y la clase `Doc(rutaRelativaAlVault)`:
- `rep(a, b)`: reemplazo exacto; aborta si no encuentra `a`.
- `row(id, *cols)`: reemplaza la fila de un criterio.
- `add(título, filas)`: agrega una sección de criterios al final de "### Criterios de aceptación".
- `sub(regex, reemplazo)`: reemplazo con expresión regular.
- `save()`: guarda e imprime la cantidad de criterios.

Para insertar la sección "Pantallas en detalle", usa `rep` sobre el encabezado que va justo después. Los identificadores de código van en inglés. Mantén el estilo del documento y no reescribas lo que no hace falta.

## Reporte final (máximo 200 palabras)

- Pantallas detalladas.
- Rango de criterios nuevos y total final.
- Criterios existentes corregidos.
- Ítems de "Visto en la referencia, sin decidir".
- Choques con decisiones del Índice.
- Componentes nuevos que pediste al DS.
