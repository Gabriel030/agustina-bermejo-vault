---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop
---

# Spec — Dashboards y alertas

**Solo diseño, todavía no implementado.** Índice de la épica:
[[Épica 17 - Observabilidad]].

## Depende de

[[Spec - Publicación a Grafana Cloud]] (o alternativamente
[[Spec - Stack local Prometheus y Grafana]] — las queries de abajo son PromQL
estándar y corren igual contra Mimir o contra un Prometheus propio).

**Queda sin resolver al terminar**: las alertas detectan que algo anda mal pero
no dicen *qué* excepción se lanzó. Eso es [[Spec - Sentry para errores]].

## Contexto verificado antes de diseñar

- Los 4 jobs `@Scheduled` reales del backend, con sus crons:
  `CourseEnrollmentWaitlistExpiryJob` (`0 0 8 * * *`),
  `SectionEvaluationConfigReminderJob` (`0 0 8 * * *`),
  `InvoiceOverdueSweepService` (`0 0 3 * * *`),
  `EnrollmentBillingComplianceSweepService` (`0 1 3 * * *`).
- **Ya existe `billing/entity/BatchExecutionLog`**, que persiste por cada
  corrida: `jobName`, `ranAt`, `durationMs`, `candidateCount`,
  `processedCount`, `failedCount`, `status` (`BatchExecutionStatus`) y
  `errors`. Con su repositorio (`billing/repository/BatchExecutionLogRepository`).
  Esto cambia el diseño: **no hace falta instrumentar los jobs uno por uno**,
  la información ya está en la base.
- El free tier de Grafana Cloud permite hasta 1.000 dashboards y **3 usuarios
  activos** — este último es el límite que importa para decidir quién recibe
  alertas.
- `management.metrics.distribution.percentiles-histogram.all=false` (Fase 1):
  **no hay buckets de latencia**, así que `histogram_quantile()` no está
  disponible. Las queries de abajo usan el promedio (`_sum / _count`) y el
  `_max` de la ventana, que es lo que sí existe.

## Decisiones tomadas

1. **Dos dashboards, no uno.** "Salud" (¿el proceso está sano?) y "Tráfico"
   (¿qué está pasando con la API?) responden preguntas distintas en momentos
   distintos: el primero se mira cuando algo falla, el segundo cuando se quiere
   entender el uso. Un dashboard único de 20 paneles no se mira nunca.

2. **Latencia por promedio y máximo, no por percentiles.** Es consecuencia
   directa de no tener histogramas (Fase 1). El promedio esconde la cola, así
   que se acompaña siempre con `_max`, que en Micrometer es el máximo de la
   ventana deslizante de 2 minutos. Si más adelante se decide que hacen falta
   percentiles reales, hay que volver a la Fase 1 y activar SLO buckets
   acotados con un `MeterFilter` — **no** activando
   `percentiles-histogram.all=true`, que multiplica la cardinalidad por veinte.

3. **Las métricas de los jobs batch salen de `BatchExecutionLog`, vía un
   `MeterBinder`.** No se toca ni una línea de los 4 jobs. Ver el patrón abajo.

4. **Los dashboards se versionan como JSON en el repo.** Grafana permite
   exportarlos; un dashboard que solo existe en la consola se pierde con la
   cuenta y no se puede revisar en un PR. Van en `ops/grafana/dashboards/`.

5. **Pocas alertas y accionables.** Cinco, no quince. Una alerta que se dispara
   seguido y no se actúa entrena a ignorarlas, y con 3 usuarios en el plan free
   no hay guardia rotativa que absorba ruido.

## Diseño técnico

### `MeterBinder` de jobs batch (única pieza de código de esta fase)

Una clase nueva en `billing/` (donde vive la entidad — ver
`docs/context/backend.md`, package-by-feature) que implementa
`MeterBinder` y registra, por cada `jobName` distinto:

- `batch_job_last_success_age_seconds{job="..."}` — gauge: segundos desde la
  última corrida con `status` exitoso. Es **la** métrica para alertar "el job
  no corrió".
- `batch_job_last_failed_count{job="..."}` — gauge con el `failedCount` de la
  última corrida.
- `batch_job_last_duration_ms{job="..."}` — gauge con el `durationMs` de la
  última corrida.

Cardinalidad: 3 series × 4 jobs = **12 series**. Irrelevante para la cuota.

Los gauges consultan el repositorio de forma perezosa (Micrometer evalúa la
función del gauge en cada scrape, una vez por minuto). Hay que usar una query
que traiga solo la última fila por `jobName`, no cargar la tabla entera.

### Dashboard 1 — Salud

| Panel | Query |
|---|---|
| Uptime del proceso | `process_uptime_seconds` |
| Heap usado vs. máximo | `jvm_memory_used_bytes{area="heap"}` / `jvm_memory_max_bytes{area="heap"}` |
| Tiempo en GC | `rate(jvm_gc_pause_seconds_sum[5m])` |
| Threads vivos | `jvm_threads_live_threads` |
| **Saturación del pool de conexiones** | `hikaricp_connections_active / hikaricp_connections_max` |
| Esperas por conexión | `rate(hikaricp_connections_timeout_total[5m])` |
| Errores logueados | `rate(logback_events_total{level="error"}[5m])` |
| Antigüedad de cada job batch | `batch_job_last_success_age_seconds` |

El de Hikari es el que más vale en esta app: los 4 jobs batch corren de
madrugada y barren facturas, así que la competencia por conexiones entre un
sweep y el tráfico normal es un modo de falla real, no teórico.

### Dashboard 2 — Tráfico

| Panel | Query |
|---|---|
| Requests por segundo | `sum(rate(http_server_requests_seconds_count[5m]))` |
| RPS por endpoint (top 10) | `topk(10, sum by (uri) (rate(http_server_requests_seconds_count[5m])))` |
| Tasa de error 5xx | `sum(rate(http_server_requests_seconds_count{status=~"5.."}[5m])) / sum(rate(http_server_requests_seconds_count[5m]))` |
| Tasa de 4xx por endpoint | `topk(10, sum by (uri) (rate(http_server_requests_seconds_count{status=~"4.."}[5m])))` |
| Latencia promedio | `sum(rate(http_server_requests_seconds_sum[5m])) / sum(rate(http_server_requests_seconds_count[5m]))` |
| Latencia máxima por endpoint | `topk(10, http_server_requests_seconds_max)` |
| Endpoints más lentos (promedio) | `topk(10, sum by (uri) (rate(http_server_requests_seconds_sum[5m])) / sum by (uri) (rate(http_server_requests_seconds_count[5m])))` |

**Ventana de `rate()` fija en `[5m]`** en todas las queries: con scrape de 60s
(Fase 2) son 5 muestras por ventana, que es el mínimo recomendado para
sobrevivir a un scrape perdido. Bajarla a `[1m]` con scrape de 60s produce
gráficos con huecos.

El panel de 4xx por endpoint no es decorativo: un pico de 401 en `/auth/**` es
la señal de fuerza bruta, y un pico de 403 en un endpoint concreto suele ser un
bug de permisos recién desplegado, no un ataque.

### Alertas

| Alerta | Condición | `for` | Por qué importa |
|---|---|:---:|---|
| API caída | depende del backend, ver abajo | 10m | Lo más básico. **Con la limitación de abajo.** |
| Tasa de 5xx alta | ratio de 5xx > 5% | 10m | El síntoma más directo de que algo se rompió |
| Latencia degradada | promedio global > 2s | 10m | Captura degradación general (base lenta, pool saturado) |
| Pool de conexiones saturado | `hikaricp_connections_active / hikaricp_connections_max > 0.9` | 5m | Preludio de timeouts en cascada |
| Job batch no corrió | `batch_job_last_success_age_seconds > 93600` (26hs) | 1h | Los 4 jobs son diarios; 26hs da margen para un reintento |

**La alerta "API caída" se escribe distinto según de dónde vengan los datos, y
esto es fácil de equivocar**:

- **Con la Fase 4 (Prometheus scrapeando)** existe la métrica sintética `up`,
  que Prometheus genera él mismo por cada target: la condición es `up{job="agustina-bermejo-backend"} == 0`.
- **Con la Fase 2 (push por OTLP a Grafana Cloud) no existe `up` en absoluto.**
  Nadie scrapea, así que nadie la sintetiza. La condición tiene que ser ausencia
  de datos:
  `absent_over_time(http_server_requests_seconds_count[10m])`.

Copiar la primera forma a un stack que recibe por push da una alerta que **no
dispara nunca** y que parece configurada. Si se hacen las dos fases, van las dos
reglas, cada una contra su datasource.

**Limitación honesta, en los dos casos**: si el proceso muere, lo que se detecta
es ausencia de datos, y eso no distingue "la app murió" de "se cortó internet en
el servidor", de "el token de Grafana venció" o de "el container de Prometheus
está caído". Un monitor externo que pingea `/actuator/health` desde afuera es la
forma correcta, y está **fuera de alcance de la épica** por decisión explícita
(ver el índice) — con la salvedad de que el plan free de Sentry incluye uno, ver
[[Spec - Sentry para errores]]. Hasta que exista, esta alerta es una
aproximación, no una garantía.

La ventana de 10m (en vez de los 5m del resto) es a propósito: con scrape/step
de 60s, 5 minutos es demasiado ajustado y un reinicio normal de la app dispararía
falsos positivos.

Los umbrales de 5% y 2s son **puntos de partida sin dato que los respalde**:
no hay historia de producción todavía. Se ajustan después de dos semanas de
datos reales — dejar una nota en esta spec cuando se calibren.

## Criterios de aceptación

- **Dado** el dashboard de Tráfico abierto, **cuando** genero 20 requests
  contra 3 endpoints distintos, **entonces** los tres aparecen en el panel de
  top 10 por RPS con la URI **templatizada**.
- **Dado** que fuerzo un 500 en un endpoint, **cuando** pasan 5 minutos,
  **entonces** el panel de tasa de 5xx lo refleja y la alerta entra en estado
  `pending`.
- **Dado** que ningún job corrió en 27 horas, **cuando** se evalúa la regla,
  **entonces** la alerta de job batch dispara e identifica **cuál** job por el
  label `job`.
- **Dado** un dashboard modificado en la consola de Grafana, **cuando** lo
  exporto, **entonces** el JSON resultante queda versionado en
  `ops/grafana/dashboards/` en el mismo PR.
- **Dado** el `MeterBinder` nuevo, **cuando** scrapeo `/actuator/prometheus`,
  **entonces** aparecen exactamente 12 series `batch_job_*` (3 × 4 jobs).

## Patrón de diseño usado

**`MeterBinder` de Micrometer — Adapter.**

`MeterBinder` es la interfaz que Micrometer define para que una fuente de datos
cualquiera se exponga como métricas: se implementa `bindTo(MeterRegistry)` y
adentro se registran los meters. Es un **Adapter** en el sentido clásico de
GoF: adapta una interfaz existente y ajena al propósito (un repositorio JPA que
devuelve filas de `BatchExecutionLog`) a la interfaz que el cliente espera
(gauges de Micrometer), sin que ninguno de los dos lados se entere del otro.

Es la elección correcta acá precisamente por eso: la alternativa sería
inyectar un `MeterRegistry` en los 4 jobs y que cada uno incremente sus propios
contadores, lo que ensucia 4 servicios de dominio con una dependencia de
infraestructura de monitoreo, y encima duplica información que la tabla
`batch_execution_log` **ya guarda**. El Adapter deja los jobs intactos y
concentra el conocimiento de "cómo se ve esto como métrica" en un solo archivo.

Contrapartida, que hay que tener presente: los gauges se evalúan en cada
scrape, o sea que el `MeterBinder` genera una query a Postgres por minuto. Con
4 jobs y una query que trae la última fila por `jobName` es despreciable, pero
no es gratis — si algún día se agregan 50 jobs, hay que cachear.

## Alcance

- `backend/src/main/java/com/red_escuela/backend/billing/` — el `MeterBinder`
  nuevo y, si hace falta, un método de query nuevo en
  `BatchExecutionLogRepository` (última corrida exitosa por `jobName`).
- `ops/grafana/dashboards/salud.json` y `ops/grafana/dashboards/trafico.json` —
  carpeta nueva en la raíz del repo.
- Las 5 reglas de alerta, configuradas en Grafana Alerting y exportadas al
  mismo directorio.
- Notificación: canal de email a las casillas del plan free (3 usuarios).

Fuera: percentiles reales de latencia (requiere volver a la Fase 1), monitor
de uptime externo (fuera de alcance de la épica), alertas sobre métricas de
negocio.

## Tests

1. **Test de integración del `MeterBinder`** — con `@DataJpaTest` o
   `@SpringBootTest`: insertar tres `BatchExecutionLog` del mismo `jobName` con
   `ranAt` distintos, uno fallido y dos exitosos, y verificar que
   `batch_job_last_success_age_seconds` se calcula contra **la última exitosa**
   y no contra la última corrida a secas.
2. **Test de cardinalidad del binder** — con N jobs distintos en la tabla, el
   registry expone exactamente 3N series.
3. **Test de tabla vacía** — sin ninguna fila en `batch_execution_log`, el
   binder no explota y no registra gauges basura (o registra `NaN`, pero
   definido: decidir cuál y dejarlo testeado).

Los dashboards y las alertas **no tienen test automatizado**; se verifican a
mano con el checklist de abajo. Decirlo explícito es mejor que simular
cobertura.

### Cierre de fase

Del *Checklist de QA obligatorio* (`docs/context/testing.md`): **no aplican**
los ítems 1 y 2 (Bruno) — el `MeterBinder` no expone ningún endpoint nuevo, sus
series salen por el `/actuator/prometheus` que ya cubrió la Fase 1. **Sí
aplican** el reporte `QA - Fase 3 - Dashboards y alertas.md` en esta carpeta
(con una fila por panel y por alerta: qué se probó, cómo se forzó la condición,
qué pasó) y `./mvnw test` completo por el binder nuevo.

## Verificación

```bash
./mvnw clean verify
```

```bash
# Las 12 series del binder aparecen en el scrape
curl -s -u scraper:local http://localhost:8080/actuator/prometheus | grep batch_job_
```

A mano, en Grafana:

1. Importar los dos dashboards desde el JSON y confirmar que todos los paneles
   muestran datos (ningún "No data").
2. Generar tráfico contra 3 endpoints y confirmar que aparecen en el top 10 con
   URI templatizada.
3. Forzar un 500 y confirmar que el panel de 5xx lo levanta dentro de los 5
   minutos.
4. Bajar el umbral de la alerta de job batch a un valor que dispare con los
   datos actuales, confirmar que llega el mail, y volver a subirlo.
5. Exportar los dashboards ya ajustados y commitear el JSON.
