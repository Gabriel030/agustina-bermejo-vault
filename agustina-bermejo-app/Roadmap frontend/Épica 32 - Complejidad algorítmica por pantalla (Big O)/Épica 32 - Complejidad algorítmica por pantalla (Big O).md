---
proyecto: agustina-bermejo-app
tipo: épica (análisis + implementación)
estado: anotada el 14-nov-2026; para después del MVP
fecha: 2026-11-14
origen: pedido de Gabriel del 14-nov
relacionado: "[[Épica 31 - Segunda revisión de llamadas HTTP y tiempos por pantalla]], [[Épica 33 - Base de datos: índices, consultas y paralelización]], [[Análisis - Performance, índices y requests por pantalla (8-nov)]]"
---

# Épica 32: Complejidad algorítmica por pantalla (Big O)

## 1. Objetivo

Para cada pantalla, saber **cómo crece el tiempo de trabajo cuando crecen los datos** (alumnos, comisiones, notas, cuotas), y detectar algoritmos o búsquedas mal planteados: recorridos anidados, búsquedas lineales dentro de bucles, ordenamientos repetidos, filtros en memoria que deberían estar en la base.

No es un ejercicio teórico: el objetivo es encontrar lo que hoy anda bien con 700 alumnos y se rompe con 7.000.

## 2. Qué se analiza

| Capa | Qué se busca |
|---|---|
| **Backend, casos de uso y servicios** | Bucles anidados sobre colecciones (O(n²)), consultas dentro de bucles (N+1), `list.contains`/`stream().filter` sobre listas grandes donde correspondería un mapa o un conjunto, ordenar o filtrar en memoria lo que la base ya sabe hacer, cargar todo y paginar después |
| **Backend, cálculos de dominio** | Regularidad, correlativas, promedios, riesgo de inasistencias, mora y cierres de comisión: cómo crece su costo con la cantidad de alumnos, materias y cursadas |
| **Frontend, componentes** | Derivados recalculados en cada render, filtros y ordenamientos de tablas grandes, `find` dentro de `map`, listas sin virtualización, estado global que re-renderiza todo |
| **Importación** | Validación entre filas, detección de ciclos de correlativas, resolución de referencias: cuánto cuesta con 50.000 filas |

## 3. Método

1. **Inventario por pantalla.** Para cada pantalla de la Épica 31, qué datos carga, qué cálculo hace con ellos y la variable que determina su tamaño (n = alumnos, c = comisiones, ...).
2. **Estimación y confirmación.** Cada cálculo con su complejidad estimada, y confirmado con un benchmark a tamaños crecientes (1×, 10×, 100×) en el seed de rendimiento; si el tiempo no crece como se estimó, se investiga.
3. **Casos extremos.** Un instituto grande: 5.000 alumnos activos, 30 comisiones por cuatrimestre, 100.000 asistencias, 50.000 notas.
4. **Lista de hallazgos.** Cada uno con: ubicación (archivo:línea), complejidad actual, complejidad posible, esfuerzo y riesgo, y si afecta la corrección o solo el tiempo.
5. **Corrección y prueba.** Cada arreglo con un test que fije el comportamiento anterior (caracterización) antes de cambiarlo y un benchmark que demuestre la mejora.

## 4. Qué NO entra

- Microoptimizaciones sin impacto medible.
- Reescrituras de módulos enteros: los hallazgos se corrigen de a uno, con su prueba.
- Las consultas a la base y los índices: van en la [[Épica 33 - Base de datos: índices, consultas y paralelización]], aunque comparten el seed y el benchmark.

## 5. Definición de cumplida

1. Hay una tabla de pantallas y casos de uso con su complejidad documentada y confirmada por benchmark.
2. Ningún cálculo habitual crece peor que lo razonable (casi lineal, o n log n donde hay ordenamiento) en un instituto grande.
3. Los hallazgos con impacto están corregidos, con prueba de caracterización y benchmark antes/después.
4. Los benchmarks quedan como parte del informe periódico para detectar regresiones.
