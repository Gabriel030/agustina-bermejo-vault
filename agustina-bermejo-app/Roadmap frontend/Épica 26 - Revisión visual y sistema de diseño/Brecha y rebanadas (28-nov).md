---
proyecto: agustina-bermejo-app
tipo: spec
epica: E26
fecha: 2026-11-28
estado: propuesta para aprobar por Gabriel; solo lectura del repo (develop al 28-nov) y de GitHub
relacionado: "[[Épica 26 - Revisión visual y sistema de diseño]], Épica 36 - Re-styling (nota Rebanadas propuestas 28-nov), issues #1124, #1317, #1407, #1589, #1724"
---

# Épica 26: brecha y rebanadas (28-nov)

## 1. Resumen

El Tablero dice 26/32 (estimado), y la nota de la épica (17-nov) todavía dice «en curso». Verificado contra `origin/develop`: **las cinco fases de la spec (26.A a 26.E) están mergeadas**, salvo restos chicos de 26.E. Del 32 estimado nadie puede listar los seis que faltan, porque el total nunca se midió (`total_estimated: true`).

- **% real de lo comprometido: ≈ 95 %.** Lo que falta no es trabajo de E26: son los baselines visuales (los dispara Gabriel) y tres hallazgos bajos de #1317 que son de pantalla.
- **Lo que E36 absorbe:** todo lo que quedaba abierto en el diagnóstico original de E26 (escala tipográfica, escala de radios, movimiento, paleta y contraste con la paleta nueva, baselines, GlassCard) y los hallazgos bajos de #1317. No queda ningún paquete de E26 que no sea de E36 o administrativo.
- **Propuesta:** cerrar E26 con el total real y mover lo demás a E36 (detalle en la sección 4). Una sola rebanada administrativa, de tamaño S.

Comprobaciones hechas en el repo (develop): cero usos de `variant="gradient"` y de `backdrop-` en `frontend/src` (fuera de tests), `MeshBackground` no existe, `docs/context/design-system.md` describe un solo diseño y hay 112 baselines según el Issue #1724 (3 archivos de baselines en el árbol, sin contar los PNG: no se recontaron).

## 2. Paquetes

La nota de la épica no trae lista numerada de paquetes; se arma con las fases de la spec (26.A a 26.E), los paquetes de 26-B (P1 a P13b) y los PRs.

| Paquete | Estado | Evidencia o qué falta |
|---|---|---|
| 26.A Tokens y fundamentos (P1 a P6) | HECHO | #753, #756, #759, #761, #768, #772 (flag, catálogo `/dev/catalog`, primitivos, shell, default a B). |
| 26.B Componentes base (REUSE-A, B, C) | HECHO | #774, #775, #818 (componentes compartidos de tablas, inputs, selects; botones crudos a `Button`; regla de lint `no-raw-elements`). |
| 26.B Retiro de `gradient` y de blur (P1 a P5 del Issue #1124) | HECHO | #1276, #1280, #1283, #1263; alias retirado de `button.jsx`; guardas `noGradientVariant.test.js` y `noLiteralBlur.test.js`; grep sin resultados. |
| 26.B P7 a P13b (deshabilitados por token, degradés por token, baselines, nightly) | HECHO | #1460, #1463, #1469, #1470, #1472, #1485. |
| 26.C Pantallas piloto por rol (con mockup) | HECHO | Alumno #1229 y #1235; docente #1256; administrativo #1259; director #1257; admin de plataforma #1260; inicios del Director y Administrativo #1000; Inicio de Gestión académica #1576. |
| 26.D Migración y dark mode | HECHO | #996 (retira `MeshBackground` y el oscuro duplicado), #1375, #1391, #1411, #1412, #1413, #1414, #1415, #1416, #1422 (un solo diseño, tokens unificados, `design.js` retirado). |
| 26.E Accesibilidad y pruebas visuales | PARCIAL, ABSORBIDO POR E36 | Guardas de contraste, foco y axe (#1569). Baselines: el nightly `visual-regression` está rojo (#1707) y `update_baselines` lo dispara Gabriel; E36 ya lo planifica en su tanda 1. |
| Navegación: barra superior (#1589) | HECHO (fuera de la spec original) | #1597, #1598, #1601, #1602, #1605, #1612, #1621, #1656. |
| #1317: Switch apagado casi invisible | HECHO | #1319 y `switch.test.jsx`. |
| #1317: barras pegajosas de acción en móvil | HECHO, sin verificar en navegador | `components/StickyActionBar.jsx` y `noStickyBottomOutsideActionBar.test.js`. |
| #1317: tablas con scroll cortan la última columna | HECHO | #1564 (pastilla «Más columnas»). |
| #1317: `AlumnoMateriaDetalle` crashea con estado desconocido | HECHO | `ESTADO_DESCONOCIDO` en `workspace/pages/AlumnoMateriaDetalle.jsx` (línea 32). |
| #1317: botón primario deshabilitado en oscuro | HECHO, sin verificar en navegador | `disabledStates.test.jsx` y #1413. |
| #1317: pestañas de Tomar asistencia cortan «Exportar», migas de notas en 3 líneas, header móvil de cierre dice «Director» | FALTA (sin verificar) → ABSORBIDO POR E36-I y E36-F | Son defectos de pantalla. «Cierres de comisión» es el primer PR de E36-F. |
| Principio 4 de la spec: escala tipográfica nombrada | PARCIAL → ABSORBIDO POR E36-B | Existen 15 tokens `text-size-*` pero conviven con la escala por defecto de Tailwind y con medios píxeles (auditoría E36, V1). |
| Principio 2: escala de radios corta y por rol | PARCIAL → ABSORBIDO POR E36-B | Verificado en `theme/tokens.css:42-47`: `--r-2xl` vale 0,5 rem y `--r-xl` 0,75 rem (invertidos). |
| Principio 6: movimiento de 120 a 200 ms | PARCIAL → ABSORBIDO POR E36-B y E36-C | Cero variables `--dur-*` y `--ease-*` en `tokens.css`; hoy hay cinco mecanismos de movimiento (auditoría E36, M1). |
| Principio 8: contraste AA medido por token | HECHO para la paleta actual | `tokens.test.js` (`TEXT_PAIRS` y `NON_TEXT_PAIRS`); se vuelve a medir con la paleta A en E36-B. |
| Principio 5: tablas con densidad seleccionable (Carbon, 32/40/48) | NO ENTRÓ en ninguna fase | `--row-h` es un valor único (48 px). Ver pregunta 2. |
| Decisiones abiertas de la nota (cuál es «la UM», manual de marca) | SUPERADAS | Dirección B elegida el 4-nov; paleta A «Petróleo y coral» decidida el 28-nov. |

## 3. Rebanadas propuestas

### E26-X1 · Cierre de E26
- **Tipo:** A (proceso). **Tamaño:** S. **Dependencias:** palabra de Gabriel; conviene antes del `update_baselines` de la tanda 1 de E36.
- **Alcance:** actualizar la nota de la épica a «cerrada, lo visual sigue en E36»; `.github/epic-board.json` con el total igual a lo contable y próximo paso «cerrada; continúa en E36»; pasar los tres hallazgos bajos de #1317 a E36-I y E36-F con un comentario; cerrar #1317 y #1124. No toca código.
- **Criterios:**
  1. Given el tablero con E26 en 26/32, When se aprueba el cierre, Then E26 muestra el total real y el próximo paso apunta a E36.
  2. Given #1317, When se cierra, Then cada hallazgo abierto figura en el Issue de E36 con la rebanada que lo atiende.
  3. Given la nota de E26, When se lee, Then lista qué principios quedan en E36 y cuáles se descartaron.

### E26-X2 · Densidad de tabla seleccionable (opcional, se recomienda descartar)
- **Tipo:** B (cambia una pantalla: agrega un control). **Tamaño:** M. **Dependencias:** E36-C (la tabla responsive) y mockup con `ux-advisor`.
- **Alcance:** variable `--row-h` con tres valores (compacta, normal, cómoda) y un control en las tablas más largas (padrón, personal, mesas).
- **Criterios:**
  1. Given una tabla con 50 filas, When el usuario elige «compacta», Then la altura de fila baja a la compacta y la elección se recuerda por usuario.
  2. Given el modo compacto, When se mide en 390 px, Then los targets interactivos siguen en 44 px o más.
- No se propone otra rebanada de E26: todo lo demás es de E36.

## 4. Qué absorbe E36 (para no duplicar)

| Pendiente de E26 | Rebanada de E36 que lo atiende |
|---|---|
| Escala tipográfica nombrada, piso 12 px | E36-B1 (tokens de escala) |
| Escala de radios coherente | E36-B1 |
| Sistema de movimiento (120, 200, 300 ms) | E36-B1 (tokens) y E36-C2 (componentes) |
| Contraste AA con la paleta nueva | E36-B2 |
| `GlassCard` a `Card` | E36-C0 (renombre estructural) |
| Baselines y nightly rojo #1707 | Tanda 1 de E36, `update_baselines` de Gabriel |
| #1317: pestañas de asistencia, migas de notas, header de cierre | E36-I (asistencia, notas) y E36-F1 (cierres de comisión) |
| Guardas contra regresión | E36-D1 y E36-D2 |

## 5. Preguntas para Gabriel

1. **¿Cerramos E26 con el total real y pasamos todo lo visual a E36?** Recomendación: sí. Las cinco fases están mergeadas y lo que queda ya está planificado en E36; dejar E26 abierta cuenta dos veces el mismo trabajo.
2. **¿La densidad de tabla seleccionable entra a E36-C o se descarta?** Recomendación: descartar. La lista de tarjetas en 390 px y el tamaño de fila único cubren lo que importa y evitan otro control por pantalla (regla de «una sola forma de hacer cada cosa»).
3. **¿Cerramos #1124 ya y #1317 cuando sus tres hallazgos bajos queden asignados a E36?** Recomendación: sí a las dos, con tu palabra (los Issues se cierran solo con ella).

## 6. No verificado

No se corrió la app ni los tests. Las capturas y el estado visual (barras pegajosas en 390 px, botón deshabilitado en oscuro) se infieren de tests y PRs, no de ver la pantalla. El conteo de baselines (112) viene del cuerpo del Issue #1724, no se recontó.
