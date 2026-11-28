---
proyecto: agustina-bermejo-app
tipo: spec
epica: E36
fecha: 2026-11-28
estado: propuesta para aprobar por Gabriel; parte de la auditoría E36-A (`docs/cell/handoffs/2026-11-28/restyling-auditoria-etiquetas.md` y `restyling-auditoria-reglas-movimiento.md`) y de las decisiones del 28-nov
relacionado: "Issue #1724; notas Brecha y rebanadas (28-nov) de las épicas 25, 26 y 27"
---

# Épica 36: orden de rebanadas propuesto (28-nov)

## 1. De dónde sale

- **Decisiones aprobadas por Gabriel el 28-nov:** paleta A «Petróleo y coral» con tonos de estado cerrados (neutro, acento, éxito, aviso, peligro); movimiento sobrio con `prefers-reduced-motion` y sin interruptor propio; Inicio «lo más urgente» para los roles con pendientes, empezando por el Director; orden por familia y por impacto de rol; **piso tipográfico de 12 px, duraciones de 120, 200 y 300 ms, sin hover con escala ni rebote, radios unificados por tokens y GlassCard reemplazado por Card.**
- **Hallazgos de la auditoría que cambian el plan:** el problema de color no es color crudo (hay cero) sino tonos asignados de forma inconsistente (33 etiquetas en conflicto, 770 mapeos); no existe un sistema de movimiento sino cinco, sin variables; la escala de radios está invertida (`--r-2xl` 0,5 rem y `--r-xl` 0,75 rem); hay dos escalas tipográficas paralelas; y un posible defecto de accesibilidad (M9, abajo) que conviene arreglar antes que cualquier otra cosa.
- **Verificado hoy en el repo:** `theme/tokens.css` no tiene ninguna variable `--dur-*` ni `--ease-*`; el bloque `prefers-reduced-motion` de `index.css` (líneas 122 a 128) fija `animation-duration` pero no `animation-delay`; `GlassCard` se usa en 249 archivos y `components/ui/card.jsx` (el `Card` de shadcn) solo lo importa `pages/DesignCatalog.jsx`, así que el renombre a `Card` no tiene colisión real: `ui/card.jsx` se absorbe.

## 2. Principio de orden

1. **Lo que no depende de decisiones y arregla un defecto, primero** (E36-0).
2. **Una sola vez en tokens, después en componentes, después en pantallas.** Los tokens se parten en dos (escalas, y paleta) porque las escalas se pueden mergear rápido y desbloquean los componentes, mientras que la paleta cambia lo visible en toda la app y necesita medir contraste.
3. **El renombre masivo (GlassCard a Card) va en un PR estructural propio, antes de que los PR de familia toquen esos archivos.** Si se hiciera al final, cada PR de familia tendría que resolver conflictos con 249 archivos. Es el principio de Tidy First: estructural y comportamiento nunca en el mismo commit.
4. **Máximo 3 PRs de front a la vez** (restricción de máquina de la célula) y baselines una sola vez por tanda, dispara Gabriel.
5. **Billing queda fuera:** hereda tokens y componentes, sin tocar pantallas.

## 3. Orden de rebanadas

La numeración extiende la del Issue #1724 (A a J) sin cambiarla: B se parte en B1 y B2, C en C0 a C3, D en D1 y D2, E a G en familias.

### Tanda 1: fundamentos (E36-A ya hecha, hasta E36-D)

| Orden | Rebanada | Qué hace | Tipo | Tamaño | Depende de |
|---|---|---|---|---|---|
| 1 | **E36-0** Reducción de movimiento sin contenido oculto | Verificar en navegador con `prefers-reduced-motion` activo si `Stagger` deja hijos en opacidad 0 durante la demora (M9) y, si se confirma, agregar `animation-delay: 0s !important` al bloque global y ampliar `reducedMotion.test.js` | A | S | nada; puede salir hoy |
| 2 | **E36-B1** Tokens de escala | Movimiento (`--dur-fast` 120, `--dur-base` 200, `--dur-slow` 300, `--ease-out`, mapeo en `@theme` como `duration-fast` y `ease-out`); radios corregidos (`control`, `card`, `dialog`, `full`, sin la inversión); escala tipográfica con piso de 12 px; `--border-w-strong`, `--z-*`, `--sh-knob` | A | M | nada; paralelo con D1 |
| 3 | **E36-D1** Guardas que no dependen de la paleta | Prohibir `text-xs/sm/base/lg/xl/2xl`, `<h1>` fuera de `PageContainer` y `AuthCardTitle`, `transition-all`, `duration-[` y `ease-[` literales, `whileHover` con desplazamiento o escala, `shadow-(sm\|md\|lg\|xl)`, y que `--r-xl` supere a `--r-2xl`; cada una con su lista de excepciones por archivo que solo puede achicarse | A | M | nada (corre en paralelo con B1) |
| 4 | **E36-C0** Renombre `GlassCard` a `Card` | Un PR estructural y mecánico (codemod): `GlassCard` pasa a `Card` y absorbe `ui/card.jsx`; sin cambio de comportamiento. Mergear cuando no haya otro PR de front abierto | A | S (mecánico, 249 archivos) | B1 mergeada |
| 5 | **E36-B2** Paleta A y tonos cerrados | Colores de `tokens.css` en claro y oscuro; unificar los alias (el acento hoy tiene 3 nombres y el peligro 2 con 4 tintas); medir con `TEXT_PAIRS` y `NON_TEXT_PAIRS` | A | M | B1; en paralelo con C1 |
| 6 | **E36-C1** Componentes de formulario y feedback | `Button` de 40 px con área de 44, foco visible único, `Spinner` con tamaños (M11), `StatusPill` con ícono y texto, un solo `Notice` (hoy hay 123 cajas hechas a mano frente a 71 usos) | A | M | C0, B1 |
| 7 | **E36-C2** Componentes de movimiento | `animate-enter` única, `Stagger` con tope de 6 elementos, `SegmentedFilter` con indicador, `DisclosureChevron`; retirar `pop-in`, `pulse-ring` y el rebote; tiempos de overlays (M7) y `transition-all` en `ui/` (M8) | A | M | C0, B1 |
| 8 | **E36-C3** Componentes de página y tabla | `PageContainer` y `AuthCardTitle` como únicos títulos (V2), `Card` con `padding` (V9), tabla con modo lista de tarjetas en 390 px, botón de ayuda con tooltip, `StackedBar` y `DonutChart` (V7) | B (cambia la forma de componentes: mockup de Gabriel como base, `ux-advisor` y OK) | M a L | C1, C2 |
| 9 | **E36-D2** Guardas con paleta y tonos | Falla ante tonos fuera del conjunto cerrado, targets menores a 44 px en pilotos (Playwright), `<button>` crudo a error, axe en pilotos | A | M | B2, C3 |
| 10 | **Baselines, tanda 1** | `update_baselines` desde la rama de la tanda (lo dispara Gabriel) y resolución de #1707 | A (proceso) | S | 1 a 9 |

Notas de la tanda 1:
- **B1 cambia lo visible de forma controlada:** subir a 12 px lo que hoy es 10 a 11 px (181 usos, la mayoría en estructura académica y evaluación) cambia la densidad en grillas de notas, asistencia y calendario. El PR trae capturas antes y después de esas tres. Si la grilla de notas no entra a 12 px, la excepción se decide con la captura delante, no antes.
- **B2 es el cambio más visible de toda la épica.** Si no queda listo para mergear, C1 a C3 igual avanzan porque trabajan con nombres de variables que B1 ya fijó.
- **C0 va antes de C1 a C3 porque los tres tocan archivos de `components/`**; mergear C0 al final obligaría a rebasar tres PRs sobre un renombre de 249 archivos.

### Tanda 2: pantallas, por familia y por impacto de rol (E36-E a E36-I)

Reglas: el primer PR de cada patrón nuevo lleva mockup, `ux-advisor` y OK de Gabriel; los siguientes que reusan el patrón aprobado solo corrigen violaciones y no necesitan mockup. Antes de cada PR de familia se cruzan los hallazgos abiertos de E27 y E28 (ver E27-R3).

| Ola | Rebanada | Pantallas | Tipo | Tamaño | Depende de |
|---|---|---|---|---|---|
| 2a | **E36-F1** Cierres de comisión | Listado con filtro segmentado, fila clicable, fechas relativas, lista de tarjetas en 390 px (mockup de Gabriel como base); además resuelve el header móvil de #1317 | B | M | C3 |
| 2a | **E36-E1** Inicio del Director | Saludo, resumen «N pendientes · lo más antiguo espera hace X días», «Empezar por lo más urgente», tarjetas con número grande (mockup de Gabriel); cada dato sale de un endpoint existente | B | M | C3 |
| 2b | **E36-F2** Personas | Alumnos, Personal, Invitaciones | B (reusa el patrón de F1; sin mockup nuevo) | M | F1 aprobada |
| 2b | **E36-F3** Inscripciones | Solicitudes de ingreso, Listas de espera | B | M | F1 |
| 2b | **E36-G1** Ajustes y configuración | Ajustes del instituto, Esquemas de evaluación, Importación inicial, Plantilla de certificados, Firmantes | B | M | C1; E27-R1 hecho |
| 2b | **E36-H1** Diálogos, hojas y confirmaciones | Los de administrativo y director primero | B | S a M | C1 |
| 2c | **E36-E2** Inicio de Subdirector, Administrativo y Preceptor | Mismo patrón que E1 | B | M | E1 aprobada |
| 2c | **E36-F4** Cursada | Mesas de examen, Solicitudes de asistencia, Períodos, Feriados | B | M | F1 |
| 2c | **E36-F5** Egresos y certificados; oferta y gestión académica; auditoría y backups | Una familia por PR | B | M cada una | F1 |
| 2c | **E36-G2** Altas, wizards y formularios de personas | Alta y edición de personas, Subject wizard, Primer director | B | M | C1 |
| 2d | **E36-I1** Alumno | Detalle de materia, Mis carreras, Calendario, Mis cursos, Mis certificados, Reuniones; sin Pagos; incluye los hallazgos bajos de #1317 de notas | B | M | C3 |
| 2d | **E36-I2** Docente y preceptor | Tomar asistencia (pestañas de #1317), Mis comisiones | B | M | C3 |
| 2d | **E36-I3** Admin de plataforma | Módulos, Primer director | B | S | C3 |

Cantidad de pantallas por rol (de `roleMenu.js`): administrativo 28, subdirector 28, director 31, alumno 8, docente 4, preceptor 8, admin de plataforma 4. Por eso administrativo y director van en las olas 2a a 2c, alumno en 2d.

### Tanda 3: cierre

| Rebanada | Qué hace | Tipo | Tamaño |
|---|---|---|---|
| **E36-J** Cierre | Un piloto visual por familia (listado, formulario, diálogo, inicio), `update_baselines` de Gabriel, listas de excepciones de las guardas vacías o justificadas, aviso a E35 de que ya se pueden sacar las capturas del manual | A | S |

## 4. Criterios de aceptación de las rebanadas nuevas o modificadas respecto del Issue

### E36-0
1. Given `prefers-reduced-motion: reduce` activo y una lista con `Stagger` de 10 elementos, When carga la pantalla, Then todos los elementos son visibles sin demora.
2. Given el bloque global de reducción de movimiento, When se ejecuta `reducedMotion.test.js`, Then falla si falta `animation-delay` en 0.
3. Given la verificación en navegador, When el defecto no se reproduce, Then el PR lo documenta y solo agrega el test.

### E36-B1
1. Given `tokens.css`, When se lee, Then hay `--dur-fast` de 120 ms, `--dur-base` de 200 ms, `--dur-slow` de 300 ms y `--ease-out`, y `rounded-xl` nunca se ve más chico que `rounded-2xl`.
2. Given la escala tipográfica, When se busca un tamaño menor a 12 px, Then no existe ni como token ni como valor literal (`text-[7.5px]` y `text-[0.6875rem]` retirados).
3. Given las pantallas de notas, asistencia y calendario, When se comparan capturas antes y después a 1280 y 390 px, Then no hay texto cortado ni scroll horizontal nuevo.

### E36-C0
1. Given el repo, When se corre `grep -rn "GlassCard" frontend/src`, Then no hay resultados.
2. Given los tests, When corren antes y después, Then el resultado es idéntico (cambio estructural, commit separado, `Refactor:` en el mensaje).
3. Given `ui/card.jsx`, When se mira el árbol, Then no existe: el `Card` es uno solo.

### E36-C2
1. Given una lista de 20 filas con `Stagger`, When aparece, Then solo los primeros 6 elementos llevan demora.
2. Given el `ThemeToggle` y el `Stepper`, When cambian de estado, Then no hay sobreimpulso ni animación infinita.
3. Given un filtro segmentado, When el usuario cambia de opción, Then el indicador se desliza en `--dur-base` y con movimiento reducido salta sin animación.

(Los criterios de B2, C1, C3, D, E a J son los del Issue #1724 y no se repiten.)

## 5. Preguntas para Gabriel

1. **Escala tipográfica concreta.** La auditoría propone 12, 13, 14, 16, 20 y 24; tu mockup propone hero 36, página 28 y encabezado 20. **Recomendación:** 12 (caption), 13 (label), 14 (body), 16 (subtitle), 20 (encabezado), 28 en escritorio y 24 en móvil para el título de página, y 36 solo para el saludo del Inicio; el 24 actual de los títulos de página (41 de los 83 `<h1>`) pasa a 28 en escritorio. Lo valida `ux-advisor` con capturas.
2. **Grilla de notas a 12 px.** Si al subir a 12 px no entra, ¿se acepta una excepción puntual? **Recomendación:** no decidirlo ahora; se prueba primero y la excepción, si hace falta, se aprueba con la captura delante.
3. **Mapeo de estados a tonos.** La auditoría propone: aviso para pendiente, en revisión y lista de espera; acento para en curso, inscripto y programada; éxito para activo, aprobado y pagado; neutro para borrador, de baja y cerrado; peligro para rechazado, ausente, vencida y suspendido (hoy «vencida» es neutro en 7 mapeos y peligro en 4). **Recomendación:** aprobarlo tal cual, con «vencida con consecuencia» en peligro, y que lo apliquen B2 y C1 sobre el `StatusPill` para que ninguna pantalla decida el tono.
4. **¿Dividimos E36-B en B1 (escalas) y B2 (paleta) y E36-C en C0 a C3?** **Recomendación:** sí; B1 y C0 desbloquean todo y se pueden mergear sin esperar la medición de contraste de la paleta, y C0 conviene hacerlo antes que cualquier PR de familia.
5. **¿E36-0 (reducción de movimiento) sale ya, antes de la tanda 1?** **Recomendación:** sí. Es chico, independiente de las decisiones, y si el defecto se confirma hay contenido oculto para quien pide menos movimiento.
6. **¿Pagos del alumno entra en E36-I1?** **Recomendación:** no; el Issue ya lo deja con el rediseño de billing.
7. **¿Mantenemos el límite de 3 PRs de front simultáneos en la tanda 2?** **Recomendación:** sí; son las olas de arriba (2a a 2d) las que lo respetan.

## 6. Qué absorbe E36 de E25, E26 y E27

| Épica | Lo que pasa a E36 | Lo que no |
|---|---|---|
| E26 | Escala tipográfica, radios, movimiento, contraste con la paleta nueva, `GlassCard`, baselines y #1707, hallazgos bajos de #1317, principios 2, 4, 6 y 8 | La densidad de tabla seleccionable (se recomienda descartar) |
| E25 | C1 (auditoría heurística de experiencia), C3 (plan de mejoras) y el remanente de accesibilidad transversal (44 px, foco) | Rendimiento, concurrencia, PWA y diferidos |
| E27 | Nada: es auditoría funcional. Sí hay que cruzar sus hallazgos abiertos con las familias de E36 (E27-R3) | Todo lo demás |

## 7. No verificado

No se corrió la app ni el frontend. Los conteos (249 archivos con `GlassCard`, 0 variables de movimiento, líneas del bloque de movimiento reducido) se leyeron en el repo en develop; el resto de los números son de la auditoría E36-A y llevan sus comandos en la sección 8 de ese documento. La hipótesis de M9 (contenido oculto con movimiento reducido) sigue sin comprobar en navegador: es exactamente lo que verifica E36-0.
