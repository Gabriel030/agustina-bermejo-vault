---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en cola con avance parcial (50 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 17 — Observabilidad

Poder responder tres preguntas distintas sobre la API en producción sin tener
que entrar por SSH a leer logs: **¿está viva?**, **¿cuánto tráfico tiene y qué
tan rápido responde?** y **¿qué se rompió exactamente?**. Hoy no se puede
responder ninguna de las tres — hay `spring-boot-starter-actuator` en el
`pom.xml` pero ningún registry que saque las métricas del proceso, así que todo
lo que Micrometer mide muere cuando la JVM se reinicia.

Es transversal: no pertenece a ningún rol ni pantalla, y no bloquea ninguna
épica de producto.

## Fases de esta épica

| # | Fase | Qué agrega | Depende de |
|---|---|---|---|
| 1 | [[Spec - Instrumentación con Micrometer y Actuator]] ✅ | Registry de Prometheus, config de `management.*`, endpoint protegido, control de cardinalidad, **medición real** de cuántas series emite la app | — |
| 2 | [[Spec - Publicación a Grafana Cloud]] | Registry OTLP que empuja métricas al free tier, credenciales por variable de entorno, step de 60s | Fase 1 |
| 3 | [[Spec - Dashboards y alertas]] | Dashboard de salud + dashboard de tráfico, reglas de alerta sobre tasa de 5xx, latencia y jobs batch | Fase 2 |
| 4 | [[Spec - Stack local Prometheus y Grafana]] ✅ | Prometheus + Grafana en `docker-compose`, retención larga para el histórico que el free tier borra a los 14 días | Fase 1 |
| 5 | [[Spec - Logs estructurados JSON con MDC]] ✅ | Logback a JSON con `requestId`/`userId` correlacionables, sin romper la consola legible en dev | — |
| 6 | [[Spec - Sentry para errores]] | SDK de Sentry: excepción con stack trace, request y usuario | — |

Las Fases 2 y 4 **no son alternativas excluyentes**: las dos consumen la misma
instrumentación de la Fase 1. La 2 te da dashboards sin mantener infra; la 4 te
da retención larga sin pagar. Se pueden hacer las dos, una sola, o en cualquier
orden entre sí.

## Convenciones compartidas

Para no repetirlas en cada fase:

- **Idioma**: identificadores en inglés (nombres de métricas, tags, beans).
  Los títulos de dashboards y los textos de alertas que lea una persona van en
  castellano.
- **Sin comentarios en el código nuevo** (Java y config de Spring por igual).
  Las propiedades de `application.properties` son la excepción existente del
  repo: ese archivo ya está comentado de punta a punta y romper esa convención
  ahí sería peor que seguirla.
- **Rama base**: `develop`.
- **Nada de credenciales en el repo.** Todo lo que sea token de Grafana Cloud,
  DSN de Sentry o password de Basic Auth va por variable de entorno con default
  vacío, con el mismo criterio ya usado para `BREVO_SMTP_KEY` y
  `MP_ACCESS_TOKEN` en `application.properties`.
- **Ninguna fase agrega entidades, migraciones Flyway ni endpoints de negocio.**
  Toda la épica es configuración, dependencias e infraestructura.
- **Cierre de fase**: aplica el *Checklist de QA obligatorio al cerrar una fase*
  de `docs/context/testing.md`. Cada fase de abajo dice qué ítems del checklist
  le aplican y cuáles no, porque no todas agregan superficie HTTP. Lo que **no**
  varía: el reporte `QA - <nombre de la fase>.md` en la carpeta de la fase,
  linkeado desde su spec, y `./mvnw test` completo en verde.

## La restricción que condiciona todo el diseño: cardinalidad

Verificado sobre el código real (`grep` sobre `backend/src/main/java`):

```
58 controllers
113 @GetMapping · 127 @PostMapping · 17 @PutMapping · 5 @DeleteMapping
≈ 262 mappings de método
```

La métrica `http.server.requests` genera una serie por combinación de
`uri × method × status × outcome × exception`, y el registry de Prometheus
publica 3 series por timer (`_count`, `_sum`, `_max`). Con ~262 URIs × 2-3
status observados salen **~2.000-2.400 series de HTTP**, más ~300-500 de las
métricas default de Actuator (JVM, GC, HikariCP, Tomcat, Logback). Total
estimado: **~2.500 series activas**.

Eso entra cómodo en las 10.000 del free tier de Grafana Cloud, **pero solo si
el scrape es de 60 segundos**: Grafana Cloud incluye 1 DPM (data point per
minute) por serie activa, así que un scrape de 15s cuenta como 4 DPM por serie
y las mismas 2.500 series pasarían a consumir 10.000 unidades de cuota — la
cuota entera. Por eso **60s es un requisito duro de la Fase 2, no una
preferencia**.

El riesgo real no es el volumen de tráfico (unos miles de alumnos que no
entran todos los días generan la misma cantidad de bytes que uno solo: el TSDB
escribe una muestra por serie por scrape, se haya movido el contador o no).
El riesgo es **activar histogramas de percentiles sin acotar**:
`management.metrics.distribution.percentiles-histogram.http.server.requests=true`
genera ~65 buckets por combinación y multiplica la cardinalidad por veinte,
llevando las ~2.500 series a ~53.000 y reventando el free tier. La Fase 1
define la alternativa acotada (SLO buckets).

## Fuera de alcance de toda la épica

- **Monitoreo de uptime externo** (UptimeRobot, Better Stack pingeando
  `/actuator/health` desde afuera). Decidido explícitamente. Es la única capa
  que detecta que el proceso murió — si la JVM no está, no hay quien empuje
  métricas — pero requiere que la app esté publicada en una URL accesible
  desde internet, y hoy no hay despliegue definido. Retomar cuando exista.
- **Tracing distribuido** (Tempo, spans). La app es un monolito con una sola
  base: el costo de instrumentar no se paga hasta que haya más de un servicio.
- **Envío de logs a Loki / agregador remoto.** La Fase 5 deja los logs en JSON
  estructurado sobre stdout, que es el prerrequisito. Embarcarlos a algún lado
  depende de cómo se despliegue.
- **Profiling continuo** (Pyroscope), aunque el free tier lo incluya.
- **Métricas de negocio** (inscripciones por día, morosidad, facturas
  emitidas). Son valiosas y van a querer su propia épica, pero se miden mejor
  con queries a Postgres que con un TSDB, y mezclarlas acá confunde
  observabilidad técnica con analytics de producto (eso es la Épica 15).

## Discrepancia detectada entre el vault y el código

El `Indice.md` del roadmap marca **Épica 6 · Fase 1 (Dockerizar backend y
frontend) como ✅**, pero verificado el 2026-09-23 no existe ningún
`Dockerfile` en el working tree ni en `origin/develop` ni en `origin/master`, y
la propia `[[Spec - Dockerizar backend y frontend]]` sigue diciendo "Solo
diseño, todavía no implementado". El `docker-compose.yml` de la raíz sigue
teniendo únicamente Postgres. La Fase 2 de esa épica (CI) sí está bien marcada:
`.github/workflows/ci.yml` existe.

Consecuencia concreta para esta épica: la Fase 4 no puede asumir que el backend
corre en un container de la red de compose. Ver esa fase para cómo se resuelve.

## Próximos pasos

La Fase 1 es el prerrequisito de todo y vale la pena por sí sola aunque no se
haga ninguna otra: deja `/actuator/prometheus` funcionando y, sobre todo,
**mide el número real de series**, que hoy es una estimación. Con ese número
medido se decide si conviene ir a Grafana Cloud (Fase 2) o directo al stack
local (Fase 4).
