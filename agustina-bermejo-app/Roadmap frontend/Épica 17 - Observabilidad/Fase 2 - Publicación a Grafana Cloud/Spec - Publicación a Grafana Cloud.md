---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop
---

# Spec — Publicación a Grafana Cloud

**Solo diseño, todavía no implementado.** Índice de la épica:
[[Épica 17 - Observabilidad]].

## Depende de

[[Spec - Instrumentación con Micrometer y Actuator]] — sin los meters
registrados y sin el número real de series medido, esta fase no se puede
dimensionar.

**Queda sin resolver al terminar**: las métricas llegan a Grafana Cloud pero
nadie las mira todavía — no hay dashboards ni alertas. Eso es la Fase 3. Y la
retención es de 14 días: el histórico largo es la Fase 4.

## Contexto verificado del free tier

Verificado contra la documentación de Grafana el 2026-09-23:

| Recurso | Límite del plan Free |
|---|---|
| Métricas | **10.000 series activas**, retención **14 días** |
| Logs | 50 GB/mes ingestados, 14 días |
| Traces | 50 GB/mes, 14 días |
| Profiles | 50 GB/mes, 14 días |
| Usuarios activos | **3** |
| Dashboards | 1.000 por stack (los stacks free están fijados en el default) |

Fuentes: [pricing](https://grafana.com/pricing/),
[usage limits](https://grafana.com/docs/grafana-cloud/platform/pricing-and-usage/usage-limits/),
[active series y DPM](https://grafana.com/docs/grafana-cloud/account-management/billing-and-usage/active-series-and-dpm/).

**El dato que condiciona el diseño**: se incluye **1 DPM (data point per
minute) por serie activa**. El intervalo de publicación multiplica el consumo
de cuota de forma directa — 15s son 4 DPM por serie, 30s son 2, 60s es 1. Con
las ~2.500 series estimadas en la Fase 1:

| Intervalo | DPM/serie | Consumo de cuota | ¿Entra en el free tier? |
|---|:---:|---|:---:|
| 15s | 4 | 10.000 | Justo en el límite |
| 30s | 2 | 5.000 | Sí, con la mitad usada |
| **60s** | **1** | **2.500** | **Sí, holgado** |

Por eso **60 segundos es requisito duro de esta fase**, no una preferencia de
performance.

Matiz que importa al implementar: `1m` **ya es el default** de
`micrometer-registry-otlp`, así que el riesgo no es olvidarse de subirlo — es
que alguien lo **baje** buscando gráficos más finos y reviente la cuota sin
entender por qué. Por eso la propiedad se deja escrita explícita en vez de
confiar en el default: una línea visible es más fácil de cuestionar en un PR
que una ausencia.

## Decisiones tomadas

1. **Push por OTLP, no scrape.** Se agrega `micrometer-registry-otlp` y la app
   empuja las métricas al endpoint OTLP de Grafana Cloud. La alternativa es
   correr Grafana Alloy al lado de la app para que scrapee
   `/actuator/prometheus` (Fase 1) y haga `remote_write`. Se descarta por ahora
   porque implica mantener un proceso más, y push funciona sin que Grafana
   pueda alcanzar la app — que es lo que hace falta hoy, sin despliegue
   definido ni IP fija. Si mañana hay varios servicios, Alloy pasa a convenir:
   un solo agente scrapea a todos.

2. **Los dos registries conviven.** No se saca el de Prometheus de la Fase 1.
   Micrometer arma un `CompositeMeterRegistry` con todos los que encuentre en
   el classpath, así que `/actuator/prometheus` sigue funcionando para el stack
   local (Fase 4) mientras OTLP empuja al cloud. Los meters se registran una
   sola vez; lo que se duplica es la exportación, no la medición.

3. **Temporalidad acumulativa (`cumulative`), no `delta`.** El backend de
   métricas de Grafana Cloud es Mimir, que es Prometheus: espera contadores
   monótonos. Es el default de `micrometer-registry-otlp`, pero se deja
   explícito porque un cambio a `delta` rompe todas las queries de `rate()` de
   forma silenciosa — los gráficos no fallan, dan números mal.

4. **Apagado por defecto.** `management.otlp.metrics.export.enabled` sale de
   una variable de entorno con default `false`. Un `./mvnw verify` o un
   `spring-boot:run` en la máquina de alguien no tiene por qué intentar hablar
   con Grafana Cloud, y menos ensuciar las series de producción con datos de
   la base de test. Mismo criterio que `google.oauth.client-id` y
   `MP_ACCESS_TOKEN` en `application.properties`: default inofensivo, sin
   romper el arranque.

5. **El tag `env` de la Fase 1 es el que separa ambientes**, no stacks
   distintos de Grafana. Con 3 usuarios y un solo stack gratis, montar uno por
   ambiente no es opción. `APP_ENV=prod` / `APP_ENV=local` y las queries
   filtran.

## Diseño técnico

### Dependencia nueva (`backend/pom.xml`)

```xml
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-otlp</artifactId>
    <scope>runtime</scope>
</dependency>
```

### Propiedades nuevas (`application.properties`)

```properties
management.otlp.metrics.export.enabled=${GRAFANA_CLOUD_METRICS_ENABLED:false}
management.otlp.metrics.export.url=${GRAFANA_CLOUD_OTLP_URL:}
management.otlp.metrics.export.step=60s
management.otlp.metrics.export.aggregation-temporality=cumulative
management.otlp.metrics.export.headers.Authorization=Basic ${GRAFANA_CLOUD_OTLP_TOKEN:}
management.otlp.metrics.export.resource-attributes.service.name=${spring.application.name}
management.otlp.metrics.export.resource-attributes.deployment.environment=${APP_ENV:local}
```

`GRAFANA_CLOUD_OTLP_TOKEN` es el `instanceID:apiToken` codificado en base64
que da la propia consola de Grafana Cloud al configurar el endpoint OTLP. **No
es el token crudo** — si se pega el token sin codificar, el push falla con 401
y Micrometer lo loguea a nivel WARN sin tirar la app abajo, que es fácil de no
ver. El paso 3 de Verificación existe justamente para atrapar eso.

### Alta de la cuenta (manual, una sola vez)

No es código, pero es parte del alcance y hay que dejarlo escrito porque lo va
a hacer una persona:

1. Crear cuenta free en `grafana.com` (no pide tarjeta).
2. En el stack creado, ir a la configuración de **OTLP** y generar un token con
   scope de escritura de métricas.
3. Guardar la URL del endpoint y el par `instanceID:token` ya codificado.
4. Cargar las tres variables (`GRAFANA_CLOUD_METRICS_ENABLED=true`,
   `GRAFANA_CLOUD_OTLP_URL`, `GRAFANA_CLOUD_OTLP_TOKEN`) donde corra la app.

**El token no va al repo bajo ninguna forma**, ni siquiera en un `.env`
commiteado. Hoy no existe `.env.example` en el repo (verificado); si esta fase
crea uno, va con los nombres de las variables y valores vacíos, y `.env` al
`.gitignore`.

### Qué NO se toca

Ni `SecurityConfig` (el push es saliente, no entrante), ni el `MeterFilter` de
la Fase 1, ni el CI (`.github/workflows/ci.yml` no setea las variables, así que
el exporter queda apagado solo).

## Criterios de aceptación

- **Dado** que no seteo ninguna variable de Grafana, **cuando** arranco el
  backend, **entonces** arranca normal, no intenta ninguna conexión saliente y
  no aparece ningún WARN de OTLP en el log.
- **Dado** que `./mvnw clean verify` corre en CI, **cuando** termina,
  **entonces** ninguna métrica de test llegó a Grafana Cloud.
- **Dado** el backend con las tres variables seteadas, **cuando** pasan 2
  minutos, **entonces** en el explorador de métricas de Grafana Cloud existe la
  serie `http_server_requests_seconds_count` con el tag
  `deployment_environment` correspondiente.
- **Dado** un push configurado con un token inválido, **cuando** arranco la
  app, **entonces** la app sigue funcionando y sirviendo tráfico normal (el
  fallo de exportación no puede tumbar la API).
- **Dado** el stack de Grafana Cloud después de 24hs de publicación, **cuando**
  miro el panel de facturación/uso, **entonces** las series activas están por
  debajo de 10.000 y el DPM promedio es ≈ 1.

## Patrón de diseño usado

Ninguno propio: se reutiliza el mismo mecanismo de registry de Micrometer de la
[[Spec - Instrumentación con Micrometer y Actuator]], con el
`CompositeMeterRegistry` que Spring Boot arma solo cuando hay más de un registry
en el classpath. Es el patrón **Composite** aplicado por el framework, no por
código nuestro: un registry que delega en N registries concretos y presenta la
misma interfaz que uno solo. Vale nombrarlo porque explica por qué agregar el
segundo exporter no requiere tocar nada de lo escrito en la Fase 1.

## Tests

El valor de esta fase es casi todo configuración y credenciales, así que los
tests automatizados cubren poco y hay que ser honesto sobre eso:

1. **`@SpringBootTest`** — con las propiedades por default (exporter apagado),
   el contexto levanta y **no** existe un bean `OtlpMeterRegistry` activo
   publicando.
2. **`@SpringBootTest` con `@TestPropertySource`** apuntando a un endpoint
   inalcanzable — la app levanta igual y sirve requests. Cubre el criterio de
   "un fallo de exportación no tumba la API".

Lo demás (que el dato llegue, que el token esté bien codificado, que la cuota
se respete) **solo se verifica a mano contra la consola de Grafana Cloud**, y
está en el checklist de abajo.

### Cierre de fase

Del *Checklist de QA obligatorio* (`docs/context/testing.md`): **no aplican**
los ítems 1 y 2 (Bruno), porque esta fase no agrega ni toca ningún endpoint —
el tráfico es saliente. **Sí aplican** el reporte
`QA - Fase 2 - Publicación a Grafana Cloud.md` en esta carpeta (con la tabla de
verificación manual contra la consola de Grafana, incluyendo el número de
series activas que reporta el panel de uso) y `./mvnw test` completo.

## Alcance

- `backend/pom.xml` — una dependencia.
- `application.properties` — el bloque `management.otlp.*`.
- `.env.example` nuevo (no existe hoy) + entrada en `.gitignore` si falta.
- Los dos tests de arriba.
- Alta manual de la cuenta y carga de credenciales.

Fuera: dashboards y alertas (Fase 3), logs a Loki (fuera de alcance de la
épica), traces.

## Verificación

```bash
# 1. Sin variables: arranca limpio y no habla con nadie
JWT_SECRET=dev-secret ./mvnw spring-boot:run
```

```bash
# 2. Con variables: arranca y empieza a empujar
GRAFANA_CLOUD_METRICS_ENABLED=true GRAFANA_CLOUD_OTLP_URL=... GRAFANA_CLOUD_OTLP_TOKEN=... JWT_SECRET=dev-secret ./mvnw spring-boot:run
```

```bash
# 3. Atrapar el 401 silencioso por token mal codificado
JWT_SECRET=dev-secret ./mvnw spring-boot:run 2>&1 | grep -i "otlp\|401\|unauthorized"
```

A mano, en la consola de Grafana Cloud:

4. Explore → seleccionar el datasource de métricas → query
   `http_server_requests_seconds_count` → confirmar que devuelve series.
5. Panel de uso/facturación → confirmar series activas < 10.000 y DPM ≈ 1
   después de al menos una hora de publicación.
6. Anotar el número real de series activas que reporta Grafana, y compararlo
   con el medido localmente en la Fase 1. Si difieren mucho, entender por qué
   antes de seguir con la Fase 3.
