---
proyecto: agustina-bermejo-app
tipo: épica (análisis + implementación)
estado: anotada el 14-nov-2026; para después del MVP
fecha: 2026-11-14
origen: pedido de Gabriel del 14-nov
relacionado: "[[Épica 31 - Segunda revisión de llamadas HTTP y tiempos por pantalla]], [[Épica 32 - Complejidad algorítmica por pantalla (Big O)]], [[Análisis - Normalización de base de datos y vistas materializadas (8-nov)]], [[Análisis - Performance, índices y requests por pantalla (8-nov)]], [[Análisis - Concurrencia, idempotencia e integridad (8-nov)]]"
---

# Épica 33: Base de datos: índices, consultas y paralelización

## 1. Objetivo

Que la base de datos responda rápido con el volumen real: **mejorar el indexado, reducir la cantidad de consultas por petición y paralelizar las que son independientes**, sin romper la consistencia que ya tenemos (locks de facturación, idempotencia, integridad).

## 2. Qué se analiza

| Frente | Qué se busca |
|---|---|
| **Índices** | Consultas que hacen lectura secuencial de tablas grandes, índices que faltan para los filtros y órdenes reales, índices compuestos con el orden de columnas incorrecto, índices parciales para estados frecuentes (como el de notificaciones no leídas), índices que nadie usa y encarecen las escrituras |
| **Cantidad de consultas** | Consultas por petición en cada endpoint (hoy se mide con los tests de conteo y con `perf/measure.py`), N+1 por relaciones `LAZY`, cargas duplicadas dentro de una misma petición, consultas de verificación que se pueden fusionar |
| **Forma de las consultas** | Proyecciones en lugar de entidades completas donde solo se leen unas columnas, agregaciones en SQL en lugar de en memoria, paginación y orden en la base, uso de `EXPLAIN (ANALYZE, BUFFERS)` sobre las más pesadas |
| **Paralelización** | Consultas independientes que hoy se ejecutan en serie dentro de una misma petición, y su ejecución concurrente sin perder la transacción ni la consistencia de lectura; también pantallas del front que podrían pedir varias cosas a la vez |
| **Pool y conexiones** | Tamaño del pool, tiempo de espera, y que paralelizar no agote conexiones |
| **Mantenimiento** | `VACUUM`/`ANALYZE`, estadísticas, tablas de crecimiento ilimitado (notificaciones, intentos de login, auditoría) y su política de purga |

## 3. Método

1. **Datos de prueba realistas.** Un seed del tamaño de un instituto grande, con distribución real (no uniforme), idéntico en cada ejecución para comparar.
2. **Captura de consultas.** Registrar todas las consultas de cada pantalla y acción de la [[Épica 31 - Segunda revisión de llamadas HTTP y tiempos por pantalla]] con su tiempo y plan de ejecución (`pg_stat_statements`).
3. **Lista de candidatas.** Las más lentas, las más frecuentes y las que más filas leen (tiempo total = frecuencia × duración).
4. **Cambios por tanda, cada uno con su medición.** Cada índice o reescritura con `EXPLAIN` antes/después y su efecto en las escrituras.
5. **Paralelización con cuidado.** Solo para consultas realmente independientes y de lectura; las transacciones de escritura y los locks de facturación (inscripción → cuenta corriente → factura) no se tocan sin una decisión explícita.
6. **Migraciones.** Los índices van con `CREATE INDEX CONCURRENTLY` fuera de la transacción si la tabla es grande, y probados con el smoke de migración de Postgres 16.

## 4. Reglas del proyecto que siguen vigentes

- Numeración de migraciones creciente, mirando `origin/develop` y `origin/master` antes de crear una.
- Cache de backend y vistas materializadas solo si hay una medición que lo justifique.
- Facturación apagada al migrar; el smoke de migración se corre antes de cada release que traiga migraciones.

## 5. Qué NO entra

- Cambios de modelo de datos o normalización profunda (se decide aparte con las conclusiones del análisis del 8-nov).
- Particionado de tablas, réplicas de lectura o cambio de motor: solo si las mediciones del volumen real lo piden.
- Los algoritmos en memoria: van en la [[Épica 32 - Complejidad algorítmica por pantalla (Big O)]].

## 6. Definición de cumplida

1. Las 20 consultas de mayor tiempo total están medidas y optimizadas o justificadas por escrito.
2. No hay endpoints de uso frecuente con N+1 ni lecturas secuenciales sobre tablas grandes.
3. Las consultas independientes de las pantallas más pesadas se ejecutan en paralelo, con la consistencia verificada.
4. Existe un informe de índices (usados, sin uso, faltantes) y una política de purga de las tablas que crecen sin límite.
5. Las mejoras quedan medidas en el informe periódico para detectar regresiones.

## Estado 18-nov

Todos los datos de esta sección son «según el coordinador 18-nov, sin verificar contra GitHub».

PRs mergeados desde el release 23 (según el coordinador 18-nov, sin verificar contra GitHub): #952 #957 #960 #966 #969 #970 #971 #973 #977 #983 #984 #987 #988 #990 #993 #1000 #1001.
- De esta épica (según el coordinador 18-nov, sin verificar contra GitHub): #990 mergeado; 33.5 y 33.6 en revisión en #978.
- Release 24: pendiente tras la cadena de PRs (según el coordinador 18-nov, sin verificar contra GitHub).
