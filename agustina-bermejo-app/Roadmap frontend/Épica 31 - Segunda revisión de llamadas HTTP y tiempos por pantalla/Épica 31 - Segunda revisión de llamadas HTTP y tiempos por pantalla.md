---
proyecto: agustina-bermejo-app
tipo: épica (medición + implementación)
estado: anotada el 14-nov-2026; para después del MVP
fecha: 2026-11-14
origen: pedido de Gabriel del 14-nov: segunda revisión de rendimiento cuando el MVP esté en marcha
relacionado: "[[Épica 32 - Complejidad algorítmica por pantalla (Big O)]], [[Épica 33 - Base de datos: índices, consultas y paralelización]], [[Análisis - Performance, índices y requests por pantalla (8-nov)]], [[Análisis - Robustez del front y consistencia de interacción (8-nov)]], [[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]], [[Épica 29 - Salida a producción y operación real]]"
---

# Épica 31: Segunda revisión de llamadas HTTP y tiempos por pantalla

## 1. Objetivo

Saber, con números y no con intuición, **cuánto tarda cada pantalla, cada botón y cada acción, y qué proceso es el que demora**, y reducir las llamadas HTTP que no hacen falta.

Es la segunda vuelta: la primera (análisis del 8-nov y las mejoras posteriores, como deudores en SQL, padrón y notificaciones paginados) se hizo sobre datos de demostración. Esta se hace con el MVP funcionando y con volumen parecido al real.

## 2. Qué se mide

| Qué | Cómo | Resultado esperado |
|---|---|---|
| **Llamadas HTTP por pantalla** | Para cada pantalla de cada rol, cuántas peticiones se disparan al abrirla, cuáles son en paralelo y cuáles en cascada (una espera a la otra), cuáles se repiten y cuáles traen más de lo que se muestra | Tabla pantalla → peticiones, con duplicadas y en cascada marcadas |
| **Tiempo de cada pantalla** | Tiempo hasta primer contenido útil y hasta pantalla completa, con red y CPU limitadas (móvil de gama media) | Presupuesto por pantalla y lista de las que lo superan |
| **Tiempo de cada botón y acción** | Desde el clic hasta que el usuario ve el resultado: guardar, aprobar, importar, cerrar comisión, tomar asistencia, etc. | Tabla acción → milisegundos, con desglose red / servidor / consultas a la base / render |
| **Qué proceso demora** | Por cada endpoint lento: tiempo en el servidor, en la base, en serialización y en serialización del front; consultas por petición | Para cada lento, el proceso culpable nombrado |
| **Payload** | Bytes por respuesta y campos que el front no usa | Respuestas recortadas o paginadas |

## 3. Herramientas que ya existen

- `perf/measure.py` y el seed `perf/` (694 alumnos y 5.000 notificaciones en las últimas mediciones); mide p50 y p95, bytes y cantidad de consultas.
- `EducationListQueryCountTest` y los tests de conteo de consultas.
- Registro de latencia del backend (observabilidad de la [[Épica 17 - Observabilidad]]).
- Límite de lectura de 600 peticiones por minuto por usuario: una pantalla que dispara muchas lecturas concurrentes puede toparse con 429 (ya pasó en la grilla de notas).

Falta: un recorrido automatizado por pantallas con trazas de red (Playwright con HAR) para generar la tabla del punto 2 sin hacerlo a mano.

## 4. Pasos

1. **Línea base automatizada.** Un recorrido por todas las pantallas de todos los roles que guarde las peticiones, tiempos y bytes en un informe versionado, con el mismo seed `perf/` para poder comparar entre ejecuciones.
2. **Informe de cascadas y duplicadas.** Detectar peticiones en serie evitables, la misma petición repetida entre componentes y datos pedidos que no se muestran.
3. **Medición de acciones.** Lista de las acciones principales por rol y su tiempo desde el clic hasta el resultado visible.
4. **Atribución del tiempo.** Para cada endpoint o acción sobre el presupuesto: cuánto es base de datos, cuánto aplicación, cuánto red y cuánto render.
5. **Correcciones priorizadas.** Por impacto (frecuencia × lo que se gana): agrupar peticiones, paginar, recortar respuestas, precargar, caché del lado del cliente con claves correctas.
6. **Presupuestos y vigilancia.** Presupuesto por pantalla y por acción, con un test o un informe nocturno que avise si se pasa.

## 5. Presupuestos de partida (a confirmar)

| Indicador | Presupuesto |
|---|---|
| Pantalla de lista, contenido útil | menos de 1,5 s en red 4G |
| Acción de guardado, resultado visible | menos de 500 ms |
| Respuesta de un endpoint de lectura típico (p95) | menos de 200 ms |
| Peticiones al abrir una pantalla | las mínimas necesarias; ninguna duplicada |

Se calibran con las primeras mediciones reales.

## 6. Qué NO entra

- Caché del backend y vistas materializadas: quedaron descartadas hasta que haya una medición que las justifique (decisión vigente).
- Rediseño visual de las pantallas.
- La algoritmia por pantalla ([[Épica 32 - Complejidad algorítmica por pantalla (Big O)]]) y la base de datos ([[Épica 33 - Base de datos: índices, consultas y paralelización]]) van en sus propias épicas, pero esta les da la lista de lo más lento.

## 7. Definición de cumplida

1. Existe el informe automatizado de todas las pantallas y se ejecuta con un comando.
2. Cada pantalla y acción por encima del presupuesto tiene su causa nombrada y corregida o aceptada por escrito.
3. No quedan peticiones duplicadas ni en cascada evitables en las pantallas más usadas.
4. Hay un aviso automático cuando una pantalla o acción pasa su presupuesto.
