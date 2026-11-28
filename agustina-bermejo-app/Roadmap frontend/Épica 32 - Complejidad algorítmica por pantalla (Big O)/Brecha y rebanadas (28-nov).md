---
proyecto: agustina-bermejo-app
tipo: spec
epica: E32
fecha: 2026-11-28
estado: propuesta para aprobación de Gabriel (solo lectura sobre develop c4bf330eb)
relacionado: "[[Épica 32 - Complejidad algorítmica por pantalla (Big O)]], [[Épica 31 - Segunda revisión de llamadas HTTP y tiempos por pantalla]], [[Épica 33 - Base de datos: índices, consultas y paralelización]]"
---

# E32 Complejidad algorítmica por pantalla (Big O): brecha y rebanadas (28-nov)

## 1. Resumen

El tablero dice «2/?» y 0 % en la lista de estados. Contra develop el avance real es **cerca del 45-50 %**: el inventario del backend y el del front están hechos y medidos, y ya se corrigieron los hallazgos más claros. Lo que falta es lo que convierte el análisis en una garantía: los benchmarks como informe periódico (cuarto punto de la «definición de cumplida»), el mapa pantalla por pantalla, los casos extremos con base real y los hallazgos de front que siguen abiertos.

## 2. Paquetes hechos y pendientes

| Paquete | Estado | Evidencia |
|---|---|---|
| Inventario backend con benchmarks 1x/10x/100x | HECHO | `perf/complexity-report.md`, `backend/src/test/.../perf/AlgorithmicComplexityBenchmarkTest.java` (apagado salvo `-Dperf.benchmark=true`); #966 y #1566 (E32-B, actualizado contra el camino actual con B2/B3 reescritos y B9/B10 nuevos). |
| Inventario de listas y tablas del front | HECHO | `perf/complexity-report-front.md` (#1473, E32-C): 150 endpoints de colección, 16 paginados y 134 completos, 11 pantallas de mayor volumen, mediciones en jsdom de `GradeGridTable` y `RosterSegmento`. |
| Hallazgos backend 1, 2, 3 (`contains` sobre `List` en progreso de plan y módulos) | HECHO | Corregidos por #973 (`Set` y una consulta por lote). |
| Hallazgo backend 4 (`PendingTransferApprovalOutcome`, O(S·R)) | HECHO | #1562 y E32-A (#965): después 0,07 / 0,14 / 1,0 ms, lineal. |
| Hallazgos backend 5, 6, 7 | SIN PROBLEMA | Lineales o `T ≤ 5`. El 5 tenía una consulta dentro del bucle, ya resuelta en #990 (E33). El 8 se descartó como ruido de JIT. |
| Front H1 (hover de la matriz de asistencia re-renderiza R×D celdas) | HECHO | #1502. |
| Front H2 (`find` por celda en la grilla) y H4 (resumen de borradores sin memo) | HECHO | #1500. |
| Front H6 (`/prospects` sin paginar) | HECHO | #1498 (#1494 D-C), paginado con búsqueda en servidor. |
| Front H3 (render completo de grilla y roster sin ventana) | FALTA | 3.278 nodos a 1x y 323.675 a 100x; 1x aceptable, 10x «inusable». El hallazgo más importante que queda. |
| Front H5 (una petición `grade-items` por fila en `TabNotas`) | FALTA | Cambio de contrato; solapa con E31/E33. Ver recomendación en 32-D. |
| Front H7 (destinatarios completos de un aviso) | FALTA | `useAvisos.js:20`. |
| Front H8 y H9 (memoización de ganancia despreciable) | FALTA, no vale la pena | 0,02 ms a 133 filas. |
| Backend: ciclos de correlativas O(R·(V+E)) en importación | FALTA (oportunista) | `dataimport/importer/PrerequisiteImportDefinition.java:77-90,122-135`; B9 medido: 0,9 ms (50 filas) → 3.253 ms (5.000), x108 cada x10. Una carrera real tiene ~40 materias, donde cuesta milisegundos, pero la importación acepta lotes grandes. |
| Mapa por pantalla (variable de tamaño y complejidad de cada pantalla, criterio 1) | PARCIAL | Existe para las 11 pantallas de mayor volumen del front y para ~20 funciones del backend; no hay una tabla única pantalla → casos de uso → complejidad confirmada. |
| Casos extremos con base real (5.000 alumnos, 30 comisiones, 100.000 asistencias, 50.000 notas) | PARCIAL | `perf/seed-large.sql` y `perf/budget.json` existen y E29 D8 (#913) probó importación a 10.000 personas / 200.000 cursadas, pero los benchmarks de E32 son **en memoria con mocks**; el propio informe admite que no se midió contra la base. |
| Benchmarks como informe periódico (criterio 4) | FALTA | El benchmark está apagado en el CI normal y no corre en `nightly-tests.yml` ni compara contra una línea base. |

## 3. Rebanadas propuestas

Tipo: A = sin pantalla, B = cambia una pantalla, C = pantalla nueva.

### 32-D Virtualización de la grilla de notas y del roster de avisos (front H3)

- **Alcance:** ventana de filas (virtualización) para `GradeGridTable` y `RosterSegmento`, con prueba de caracterización previa del comportamiento actual (foco de teclado, columnas fijas, inputs con borrador). Sin cambio visual intencional. Si el volumen real de una comisión (~133 inscriptos) no justifica el riesgo, la alternativa es dejarlo en el informe: 447 ms en jsdom a 1x es aceptable.
- **Tipo / tamaño:** B (sin cambio visual; el `ux-advisor` revisa solo foco y teclado) / L. **Depende de:** nada; conviene después de E36, que reescribe estilos de estas dos tablas.
- **Aceptación:**
  - Given una comisión con 1.330 inscriptos (10x), When se abre la grilla, Then el DOM renderiza solo la ventana visible más un margen y el render inicial no crece linealmente con las filas.
  - Given una celda con borrador sin guardar, When se desplaza la lista fuera y dentro de la ventana, Then el borrador no se pierde.
  - Given navegación con teclado, When se pasa de celda en celda cruzando el borde de la ventana, Then el foco sigue a la celda correcta.
  - Given una comisión de 133 inscriptos, When se abre, Then el aspecto es idéntico al de hoy (comparación con captura).
- **Seguridad:** no.

### 32-E Detección de ciclos de correlativas en una pasada (backend B9)

- **Alcance:** reemplazar la búsqueda en profundidad por fila por una sola pasada con coloreo (O(V+E)) en `PrerequisiteImportDefinition`, con prueba de caracterización previa que fije los mensajes de error actuales. El benchmark B9 pasa a ser el test de regresión.
- **Tipo / tamaño:** A / S. **Depende de:** nada. Fuera del perímetro estricto de E32 por tocar `main`; se hace porque es chica.
- **Aceptación:**
  - Given un archivo de correlativas con un ciclo A→B→C→A, When se valida, Then el error de fila es idéntico al actual.
  - Given una cadena de 5.000 filas sin ciclos, When se valida, Then el tiempo crece de forma lineal (factor 10x ≤ 20) y no cuadrática.
  - Given una carrera real de ~40 materias, When se importa, Then el resultado es el mismo que antes del cambio.
- **Seguridad:** no.

### 32-F Destinatarios de un aviso paginados (front H7)

- **Alcance:** paginar `GET /announcements/{id}/recipients` y la tabla de destinatarios. Cambio de contrato aditivo (`page`/`size` con default compatible).
- **Tipo / tamaño:** B / M. **Depende de:** nada. Marcada C de contrato: pasa por la revisión de contrato de la célula.
- **Aceptación:**
  - Given un aviso con 5.000 destinatarios, When se abre el detalle, Then la primera respuesta trae una página y el tamaño del payload no crece con el total.
  - Given un cliente viejo que no manda `page`, When consulta, Then recibe la primera página con el mismo formato (no se rompe).
  - Given la tabla, When se busca un destinatario, Then la búsqueda va al servidor.
- **Seguridad:** no (verificar que el alcance por comisión no cambia).

### 32-G Mapa único pantalla → complejidad (informe, criterio 1)

- **Alcance:** una tabla en `perf/` que, por cada pantalla de la Épica 31, diga qué datos carga, la variable de tamaño (n = alumnos, c = comisiones…) y la complejidad con la medición que la respalda (enlace al benchmark). Reutiliza los dos informes existentes; solo falta cruzar con las 20 pantallas de `perf/budget.json`.
- **Tipo / tamaño:** A / S. **Depende de:** nada.
- **Aceptación:**
  - Given una pantalla del presupuesto de E31, When se busca en el mapa, Then aparece con su variable de tamaño y su complejidad, estimada o medida (marcada cuál).
  - Given una fila «estimada», When se lee, Then dice qué benchmark falta para confirmarla.
- **Seguridad:** no.

### 32-H Benchmarks de complejidad como informe periódico (criterio 4)

- **Alcance:** un job en `nightly-tests.yml` que corre `AlgorithmicComplexityBenchmarkTest` (y los benchmarks de front de Vitest que el informe de E32-C usó) con `-Dperf.benchmark=true`, guarda el resultado como artefacto y **falla solo si un factor 10x supera un umbral** (p. ej. 25 en lo que debe ser lineal), no por tiempos absolutos, que en un runner compartido son ruido. Corregir antes el ruido de JIT del hallazgo 8 subiendo las repeticiones.
- **Tipo / tamaño:** A / M. **Depende de:** 32-E (para que B9 no nazca fallando) y de que el nightly esté verde (#1695 y #1707 siguen abiertos).
- **Aceptación:**
  - Given el nightly, When corre, Then publica un resumen con los factores 10x y 100x de cada benchmark.
  - Given un cambio que vuelve cuadrático un cálculo lineal, When corre el nightly, Then el job falla y nombra el benchmark.
  - Given una máquina más lenta, When corre, Then no falla por tiempos absolutos.
- **Seguridad:** no.

### 32-I Casos extremos contra la base (criterio 2)

- **Alcance:** medir con `perf/seed-large.sql` (5.000 alumnos, 300 comisiones, 40.000 inscripciones) los cálculos que el informe dejó «estimados»: cierre de comisión completo, lista de espera, mora, regularidad y riesgo de inasistencia, y la validación de importación con 50.000 filas. Cada resultado, con su comando, en `perf/complexity-report.md`.
- **Tipo / tamaño:** A / M. **Depende de:** seed de rendimiento funcionando (hoy cubierto por #1474 y #1701) y de coordinar con E33, que comparte seed y benchmark.
- **Aceptación:**
  - Given el seed grande cargado, When se ejecuta el cierre de una comisión de ~133 inscriptos, Then el informe registra tiempo y cantidad de consultas, con el comando.
  - Given la validación de un lote de 50.000 filas, When se mide, Then el informe dice si el crecimiento es lineal.
  - Given un resultado peor que lineal, When aparece, Then se abre un hallazgo con archivo y línea.
- **Seguridad:** no.

### 32-J Endpoint agregado de notas por comisión (front H5)

- **Alcance:** reemplazar N peticiones `grade-items` por una agregada. **Recomiendo no hacerla ahora:** el §4 de la Épica 29 descartó los endpoints agregados por pantalla «hasta que una medición a volumen real los justifique», y es de E31/E33. Se anota como diferida con el criterio de reabrirla si 32-I muestra que duele.

## 4. Orden sugerido

32-G, 32-E y 32-I son independientes y chicas o medianas. 32-H va después de 32-E. 32-D y 32-F son las dos que tocan pantallas: coordinar con E36 antes de empezar 32-D. Total: seis rebanadas reales (D, E, F, G, H, I) y una diferida (J).

## 5. Lo que requiere a Gabriel (fuera del código)

Nada fuera del código: la épica es de análisis y corrección sobre el repo. Lo único que depende de otra persona es la secuencia con E36 (diseño aprobado) y con el nightly roto (#1695, #1707).

## 6. Qué puede hacer un agente

Todas las rebanadas, incluida la medición contra base (Docker local con `perf/docker-compose.perf.yml`). Las de pantalla (32-D, 32-F) pasan por el mockup o la verificación del `ux-advisor` solo si cambia algo visible.

## 7. Preguntas para Gabriel

1. **¿Corremos 32-D (virtualización) o la dejamos en el informe?** Recomiendo dejarla diferida hasta ver el volumen real del primer instituto: ~133 inscriptos por comisión rinde bien hoy y la virtualización arriesga el foco de teclado y los borradores de la grilla de notas.
2. **¿Diferimos 32-J (endpoint agregado de notas)?** Recomiendo que sí, de acuerdo con lo que ya decidiste en E29 §4: se reabre solo si 32-I demuestra un problema.
3. **¿El nightly debe fallar por regresión de complejidad (32-H) o solo informar?** Recomiendo que falle por factor 10x y no por tiempos, y que arranque «solo informar» las primeras dos semanas para calibrar el umbral.
4. **¿Hacemos 32-E aunque toque `main` en una épica de análisis?** Recomiendo que sí, es una sola clase con prueba de caracterización y el peor caso es una importación grande.
