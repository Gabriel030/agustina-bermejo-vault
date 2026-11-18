---
proyecto: agustina-bermejo-app
tipo: reporte de QA
fase: Épica 17 · Fase 1
estado: cerrado
---

# QA — Fase 1 · Instrumentación con Micrometer y Actuator

Spec: [[Spec - Instrumentación con Micrometer y Actuator]].

Probado contra el backend local real (`spring-boot:run`, perfil `local`,
Postgres de `docker-compose`), no solo con tests de contexto.

## Endpoints

| Endpoint | Caso probado | Cómo se probó | Resultado |
|---|---|---|---|
| `GET /actuator/health` | Público, sin credenciales | `curl` + Bruno | `200 {"status":"UP","groups":[...]}` |
| `GET /actuator/health` | No filtra detalle interno | Bruno, asersión sobre `components` | Ausente ✅ |
| `GET /actuator/prometheus` | Sin credenciales | `curl` + Bruno | `401` con `WWW-Authenticate: Basic` |
| `GET /actuator/prometheus` | Con Basic válido | `curl` + Bruno | `200`, `text/plain;version=0.0.4` |
| `GET /actuator/prometheus` | Familias esperadas | Bruno | `http_server_requests_seconds_count`, `jvm_memory_used_bytes`, `hikaricp_connections_active` ✅ |
| `GET /actuator/prometheus` | URIs templatizadas | Bruno (regex contra `uri="/x/123"`) y JUnit | `uri="/students/{id}/program-enrollments"`, sin ids concretos ✅ |

`bru run "Observabilidad" -r --env Local` → **3 requests, 9/9 tests en verde**.

JUnit: `ActuatorEndpointsTest` (4) + `UriCardinalityCeilingTest` (2) → 6/6.
Suite completa del backend en verde.

## El número medido — entregable de la fase

La spec pedía medir cuántas series emite la app de verdad. Medido sobre el
scrape real:

| Momento | Series |
|---|---|
| App recién levantada, sin tráfico | **193** |
| Después de ejercitar 12 URIs distintas | **271** |

Desglose del scrape ejercitado, por familia (top):

| Familia | Series |
|---|---|
| `spring_data_repository_invocations` (count/sum/max) | 48 |
| `http_server_requests` (count/sum/max) | 48 |
| `jvm_*` (memoria, threads, GC) | ~60 |
| `logback_events_total` | 5 |
| `spring_security_authorizations` | 12 |

Medido: **3,7 series de HTTP por URI distinta** (48 series / 13 URIs).

### Extrapolación a la app entera, anclada en lo medido

| Componente | Series | Cómo sale |
|---|---|---|
| Base sin tráfico | ~145 | medido (193 menos las 48 de HTTP del arranque) |
| `http_server_requests` | ~1.965 | 262 mappings × 3 líneas × ~2,5 status por URI |
| `spring_data_repository_invocations` | ~1.590 | ~530 métodos de repo (254 propios + ~4 heredados × 69 repos) × 3 |
| **Total** | **~3.700** | |

## Hallazgo: la estimación de la spec se quedaba corta, y por una familia que no contemplaba

La spec estimaba **~2.500 series** contando solo HTTP más las métricas default
de Actuator. No contemplaba **`spring_data_repository_invocations`**, que Spring
Boot registra por **método de repositorio** y que en esta app aporta ~1.590
series: el 43 % del total.

Sigue entrando cómodo en las 10.000 del free tier de Grafana Cloud, pero el
margen real es menor que el supuesto: **~37 % de la cuota, no ~25 %**. Eso
importa para la Fase 2, que además tiene que mantener el scrape en 60s.

Si el margen llegara a hacer falta, la palanca más barata es desactivar esa
familia (`management.metrics.enable.spring.data.repository=false`): recupera
~1.590 series de una. No se hizo acá porque la decisión corresponde a la Fase 2,
con el número ya medido sobre la mesa.

## Bugs y trampas encontradas en el camino

Cuatro, todas con causa raíz distinta y todas corregidas en esta fase.

### 1. `/actuator/health` devolvía 503 por el indicador de `mail`

- **Causa raíz**: `db`, `diskSpace`, `ping`, `ssl`, liveness y readiness estaban
  todos `UP`; el único `DOWN` era `mail`
  (`jakarta.mail.AuthenticationFailedException: failed to connect, no password
  specified?`), y el agregado toma el peor.
- **Por qué importa más de lo que parece**: este endpoint existe justamente para
  que un chequeo de uptime externo sepa si la app está viva. Con el indicador
  de mail adentro, **cada hipo de Brevo haría que el monitor reporte la API
  caída con la API sirviendo perfecto**.
- **Fix**: `management.health.mail.enabled=false`.
- **Caso que lo atrapa**: `ActuatorEndpointsTest.healthIsPublicAndHidesComponentDetails`
  y el request 1 de Bruno.

### 2. `/actuator/prometheus` devolvía 403 sin `WWW-Authenticate`

- **Causa raíz**: `httpBasic()` registra el `BasicAuthenticationFilter` pero no
  deja su `BasicAuthenticationEntryPoint` como entry point de la cadena, así que
  `ExceptionTranslationFilter` caía en el `Http403ForbiddenEntryPoint` por
  defecto. Confirmado en el log con `logging.level.org.springframework.security=TRACE`:
  `Http403ForbiddenEntryPoint - Pre-authenticated entry point called`.
- **Fix**: declarar el entry point explícito, en `httpBasic` y en
  `exceptionHandling`.
- **Caso que lo atrapa**: `prometheusRequiresCredentials` + request 2 de Bruno,
  que además asersiona el header `WWW-Authenticate`.

### 3. En tests, el endpoint `prometheus` no existía

- **Causa raíz**: no es un bug de la app. `spring-boot-test-autoconfigure`
  agrega un property source llamado `test` que pone
  `management.defaults.metrics.export.enabled=false` **a propósito**, para que
  una suite no empuje métricas a un backend real. Sin registry no hay endpoint,
  así que `EndpointRequest.toAnyEndpoint()` no matcheaba `/actuator/prometheus`
  y lo atendía la cadena de negocio, devolviendo su 403 habitual.
- **Cómo se diagnosticó**: informe de condiciones (`debug=true`) →
  `PrometheusMetricsExportAutoConfiguration: Did not match:
  @ConditionalOnEnabledMetricsExport ... is considered false`, y después
  preguntándole al `Environment` qué property source lo definía.
- **Fix**: `@AutoConfigureObservability` en el test.
- **Por qué la cobertura existente no lo atrapaba**: es el primer test del repo
  que toca actuator.

### 4. Basic fallaba con las credenciales correctas

- **Causa raíz**: la app declara `PasswordEncoder` como `BCryptPasswordEncoder`
  puro, no un `DelegatingPasswordEncoder`. El prefijo `{noop}` del usuario en
  memoria no se interpreta: BCrypt comparaba la password cruda contra el string
  literal `{noop}...`.
- **Fix**: encodear con el `PasswordEncoder` de la app.
- **Caso que lo atrapa**: `prometheusWithCredentialsExposesTheExpectedMeterFamilies`.

## Gaps — qué NO se probó

- **El techo de cardinalidad en caliente**: `UriCardinalityCeilingTest` lo
  verifica contra un `SimpleMeterRegistry` en memoria, no pegándole 300 URIs
  distintas al servidor real.
- **El valor medido es de una sola corrida local**, con la base sembrada por
  `LocalSeedRunner` y 12 URIs ejercitadas. La extrapolación a ~3.700 es una
  cuenta, no una medición; el número exacto en producción depende de cuántas
  combinaciones `uri × status` ocurran de verdad.
- **Nada sobre persistencia de métricas**: esta fase deja el endpoint expuesto,
  nadie guarda nada todavía. Si la JVM se reinicia, se pierde. Es alcance de las
  Fases 2 y 4.
- **No se probó el comportamiento sin `ACTUATOR_USER`/`ACTUATOR_PASSWORD`**
  seteadas más allá de razonar el código: no existe usuario y el endpoint
  responde 401 siempre, que es el default seguro.
- **`management.metrics.distribution.expiry.all=2m` no se verificó empíricamente**
  (haría falta un scrape espaciado más de 2 minutos para ver el `_max` decaer).
