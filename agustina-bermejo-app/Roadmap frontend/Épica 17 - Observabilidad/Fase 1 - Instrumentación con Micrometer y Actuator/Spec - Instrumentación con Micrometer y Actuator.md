---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: implementado
rama base: develop
---

# Spec — Instrumentación con Micrometer y Actuator

**Implementado.** Reporte de cierre:
[[QA - Fase 1 - Instrumentación con Micrometer y Actuator]].

Escrito originalmente para que lo tome un agente que no participó de la
conversación donde se pidió ("qué herramientas gratis puedo usar para ver
métricas de salud y tráfico de mi API", 2026-09-23).

Índice de la épica: [[Épica 17 - Observabilidad]].

## Depende de

Nada. Es la fase raíz: las Fases 2 (Grafana Cloud) y 4 (stack local) consumen
lo que ésta produce, y ninguna de las dos se puede empezar antes.

**Queda sin resolver al terminar esta fase**: las métricas quedan expuestas en
un endpoint HTTP del propio proceso, pero nadie las guarda todavía — si la JVM
se reinicia, se pierden. Eso lo resuelven la Fase 2 o la Fase 4.

## Contexto verificado antes de diseñar

- `backend/pom.xml:35` ya declara **`spring-boot-starter-actuator`**, pero
  **no hay ningún registry de Micrometer** en el `pom.xml` (ni
  `micrometer-registry-prometheus` ni `-otlp`). Sin registry, Micrometer mide
  en memoria y no hay forma de leer los valores desde afuera.
- `backend/src/main/resources/application.properties` **no tiene una sola
  propiedad `management.*`**. Con el default de Spring Boot 3, eso significa
  que por web solo está expuesto `/actuator/health`, y sin detalles.
- Spring Boot **3.5.7**, Java **21** (`backend/pom.xml:30`).
- `SecurityConfig.java:70-93`: la cadena actual lista `permitAll()` para
  `/auth/**`, `POST /prospects`, `GET /verify-email`, `GET /institutions`,
  `/error` y `POST /payments/mp-webhook`, y cierra con
  `anyRequest().authenticated()`. Consecuencia: **hoy `/actuator/**` ya exige
  JWT válido** — no está abierto, pero tampoco es scrapeable por un agente
  externo, que no tiene cómo obtener un JWT.
- Los roles **no son un enum**: `identity/entity/Role.java` es una entidad JPA
  con la columna `name` en la tabla `role`. Atar el acceso a actuator a un rol
  de negocio implicaría crear un usuario de servicio en la base.
- Superficie HTTP medida con `grep` sobre `backend/src/main/java`: **58
  controllers**, 113 `@GetMapping`, 127 `@PostMapping`, 17 `@PutMapping`, 5
  `@DeleteMapping` ≈ **262 mappings**.
- **4 jobs `@Scheduled`** reales:
  `CourseEnrollmentWaitlistExpiryJob` (`0 0 8 * * *`),
  `SectionEvaluationConfigReminderJob` (`0 0 8 * * *`),
  `InvoiceOverdueSweepService` (`0 0 3 * * *`),
  `EnrollmentBillingComplianceSweepService` (`0 1 3 * * *`).

## Flujo funcional

No hay pantalla ni rol de negocio involucrado. Los "usuarios" de esta fase son
dos, los dos técnicos:

1. **Un agente de scraping** (Prometheus local o el de Grafana Cloud) hace
   `GET /actuator/prometheus` con credenciales de servicio y recibe el registro
   completo en formato texto de exposición de Prometheus.
2. **Un operador** (hoy, el desarrollador) hace `GET /actuator/health` sin
   credenciales y recibe `UP`/`DOWN` sin detalles internos, para poder engancharle
   un chequeo externo el día que la app esté desplegada.

### Criterios de aceptación

- **Dado** el backend levantado, **cuando** hago `GET /actuator/health` sin
  ninguna credencial, **entonces** responde `200` con `{"status":"UP"}` y
  **sin** el detalle de componentes (nada de versión de Postgres, ni estado de
  Flyway, ni espacio en disco).
- **Dado** el backend levantado, **cuando** hago `GET /actuator/prometheus`
  **sin** credenciales, **entonces** responde `401`.
- **Dado** el backend levantado, **cuando** hago `GET /actuator/prometheus`
  **con** las credenciales de servicio, **entonces** responde `200` con
  `Content-Type: text/plain` y el cuerpo incluye al menos las familias
  `http_server_requests_seconds_count`, `jvm_memory_used_bytes` y
  `hikaricp_connections_active`.
- **Dado** que pegué a tres endpoints distintos de la API, **cuando** scrapeo
  `/actuator/prometheus`, **entonces** las series de `http_server_requests`
  traen la **URI templatizada** (`/sections/{id}`), no la URI concreta
  (`/sections/42`).
- **Dado** el registro completo scrapeado después de ejercitar la app,
  **cuando** cuento las líneas de métrica, **entonces** el total de series está
  **por debajo de 10.000** (el límite del free tier de Grafana Cloud) y el
  número real queda anotado en esta spec.
- **Dado** un endpoint que no existe, **cuando** le pego 50 veces con paths
  distintos (`/no-existe/1`, `/no-existe/2`...), **entonces** no se crean 50
  series nuevas.

## Patrón de diseño usado

**`MeterFilter` de Micrometer — interceptor sobre el registro de métricas.**

Micrometer expone `MeterFilter` como su punto de extensión: el registry aplica
una cadena de filtros a cada meter *en el momento de registrarlo*, y cada filtro
puede aceptarlo, rechazarlo, renombrarlo, agregarle tags comunes o modificar su
configuración de distribución. Es el mismo esquema de interceptores encadenados
que Spring usa en el `FilterChain` de Security.

Se elige este mecanismo en vez de configurar todo por `application.properties`
por una limitación concreta: las propiedades
`management.metrics.distribution.*` se indexan **por nombre de métrica**, no por
tag. No existe forma declarativa de decir "quiero buckets de latencia solo para
`/auth/login` y `/payments/**`" — o se los das a las 262 URIs o a ninguna. Un
`MeterFilter` sí puede mirar los tags y decidir por URI.

Además se usa para el **corta-fuegos de cardinalidad**:
`MeterFilter.maximumAllowableTags(...)` corta el registro de series nuevas
cuando una etiqueta supera un techo, que es lo único que evita que un bug meta
un `id` en un tag y reviente la cuota en una tarde.

No se aplica ningún patrón GoF ni táctico de DDD acá: no hay dominio, no hay
entidades, no hay reglas de negocio. Es configuración de infraestructura.

## Diseño técnico

### Dependencia nueva (`backend/pom.xml`)

```xml
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-prometheus</artifactId>
    <scope>runtime</scope>
</dependency>
```

Sin `<version>`: la maneja el BOM de `spring-boot-starter-parent`. Scope
`runtime` porque ninguna clase del proyecto la importa — Spring Boot la
autoconfigura por presencia en el classpath.

### Propiedades nuevas (`application.properties`)

```properties
management.endpoints.web.exposure.include=health,info,metrics,prometheus
management.endpoint.health.show-details=never
management.endpoint.health.probes.enabled=true

management.metrics.tags.application=${spring.application.name}
management.metrics.tags.env=${APP_ENV:local}

management.metrics.distribution.percentiles-histogram.all=false
management.metrics.distribution.expiry.all=2m
```

Notas sobre cada bloque:

- **`show-details=never`** en vez de `when_authorized`: el health va a quedar
  público (ver abajo) y el detalle expone versión de Postgres, estado de Flyway
  y paths del filesystem. `probes.enabled=true` agrega
  `/actuator/health/liveness` y `/readiness`, que son los que va a querer
  cualquier orquestador el día que haya despliegue.
- **`tags.application` y `tags.env`**: dos tags comunes a todas las series.
  Cuestan dos etiquetas y permiten que el mismo Grafana distinga local de
  producción sin montar dos stacks. `APP_ENV` con default `local`, mismo
  criterio que el resto de las variables del archivo.
- **`percentiles-histogram.all=false`** es explícito a propósito aunque ya sea
  el default. Es la línea que evita las ~53.000 series: activarla en
  `http.server.requests` genera ~65 buckets por combinación `uri`/`status` y
  multiplica la cardinalidad por veinte. Dejarla escrita con su comentario es
  más barato que descubrir el problema con la cuota agotada.
- **`expiry.all=2m`** es el default de Micrometer y se deja explícito porque
  **acopla con el scrape interval**: el `_max` de un timer es un máximo sobre
  ventana deslizante, no histórico. Si el scrape llega a ser más largo que este
  expiry, la ventana vence entre scrape y scrape y `http_server_requests_seconds_max`
  devuelve valores decaídos o cero. Cualquier cambio de scrape interval por
  arriba de 2 minutos obliga a tocar esta propiedad también.

### `MeterFilter` de cardinalidad (bean nuevo)

Una clase nueva en `config/` (paquete transversal, no es una feature de
dominio — ver `docs/context/backend.md`, sección "Estructura"), con un `@Bean`
que devuelve el filtro:

- `MeterFilter.maximumAllowableTags("http.server.requests", "uri", 300, MeterFilter.deny())`
  — techo de 300 URIs distintas (los 262 mappings reales más margen). Pasado
  ese número, deja de registrar series nuevas en vez de crecer sin límite.
- `MeterFilter.deny(id -> id.getName().startsWith("jvm.buffer"))` y equivalentes
  para las familias que no se van a mirar nunca, si la medición del número real
  de series lo justifica. **Decidir esto después de medir**, no antes.

### Seguridad: `SecurityFilterChain` separado para actuator

Se agrega un **segundo** `SecurityFilterChain` con `@Order(1)` que matchea
`EndpointRequest.toAnyEndpoint()`, dejando la cadena de negocio existente
(`SecurityConfig.java:59`) intacta. Dentro de esa cadena:

- `EndpointRequest.to(HealthEndpoint.class)` → `permitAll()`.
- Todo el resto → `httpBasic()` contra un único usuario en memoria
  (`InMemoryUserDetailsManager`), con credenciales de
  `${ACTUATOR_USER:}` / `${ACTUATOR_PASSWORD:}`.
- `csrf().disable()` en esa cadena: es scraping con GET, no hay formularios.

**Por qué esto no rompe la cadena existente**: Spring Security ordena los
beans `SecurityFilterChain` con `AnnotationAwareOrderComparator`, y un bean sin
`@Order` queda en `LOWEST_PRECEDENCE`. El bean actual de `SecurityConfig` no
declara orden, así que la cadena nueva con `@Order(1)` se evalúa primero y se
queda con todo lo que matchee `EndpointRequest.toAnyEndpoint()`; el resto del
tráfico cae en la cadena de negocio exactamente como hoy. **Esto hay que
verificarlo, no asumirlo**: el test 1 de abajo (health sin autenticar da 200)
falla si el orden quedó al revés, porque `anyRequest().authenticated()` de la
cadena vieja lo interceptaría primero.

**Por qué HTTP Basic en memoria y no un rol de negocio**: los roles viven en la
tabla `role` (verificado arriba), así que usar uno implicaría crear un usuario
de servicio en la base de producción, darle un `Person`, y que un agente de
scraping haga login por JWT y renueve el token cada 15 minutos
(`jwt.access-token-expiration-minutes=15`). Es desproporcionado para un
endpoint de texto plano de solo lectura. Basic con credencial dedicada aísla
por completo el acceso de monitoreo del modelo de identidad de la app.

**Por qué no se usa `management.server.port` (puerto separado)**: es la otra
opción razonable y sería más limpia el día que haya despliegue con red privada,
pero hoy la app corre directo en el host sin containerizar (no hay `Dockerfile`
en ninguna rama, verificado) y un segundo puerto abierto en la misma máquina no
agrega aislamiento real. Se deja anotado como mejora para cuando exista
despliegue.

### Lo que esta fase NO agrega

Sin entidades, sin DTOs, sin repositorios, sin excepciones nuevas, sin
migración Flyway, sin endpoints de negocio. El único "endpoint" nuevo lo
autoconfigura Actuator.

## Alcance

- `backend/pom.xml` — una dependencia.
- `backend/src/main/resources/application.properties` — el bloque
  `management.*` de arriba.
- `backend/src/main/java/com/red_escuela/backend/config/` — dos archivos
  nuevos: la config de seguridad de actuator y el `MeterFilter`.
- Un test de integración (abajo).
- Esta spec, actualizada con el **número real de series medido**.

Queda afuera: publicar las métricas a cualquier lado (Fases 2 y 4), dashboards
(Fase 3), logs (Fase 5), Sentry (Fase 6) y métricas de negocio (fuera de
alcance de la épica entera).

## Tests

Siguiendo `docs/context/testing.md`:

1. **`@SpringBootTest` + `MockMvc`** — `GET /actuator/health` sin autenticar
   devuelve 200 y el body **no** contiene la clave `components`.
2. **`@SpringBootTest` + `MockMvc`** — `GET /actuator/prometheus` sin
   autenticar devuelve 401.
3. **`@SpringBootTest` + `MockMvc`** — `GET /actuator/prometheus` con Basic
   válido devuelve 200 y el body contiene `http_server_requests_seconds_count`.
4. **Test de templatización de URI** — pegarle a un endpoint con path variable
   dos veces con IDs distintos y verificar que el scrape trae **una** serie con
   `uri="/..."` templatizada, no dos.
5. **Test del techo de cardinalidad** — registrar más de 300 URIs distintas
   contra un `SimpleMeterRegistry` con el filtro aplicado y verificar que el
   conteo de meters se estabiliza en el techo.

### Bruno — sí hace falta, aunque no haya endpoints de negocio

Esta fase **sí agrega superficie HTTP**: `/actuator/health` público y
`/actuator/prometheus` protegido. El checklist de QA de
`docs/context/testing.md` pide justamente esto para los casos de "status code
exacto, público vs. protegido" — y es un caso donde los tests de JUnit no
alcanzan, porque corren con el contexto de test y no con la cadena de filtros
real levantada contra el servidor.

Carpeta nueva `qa/bruno/Observabilidad/` con tres requests:

1. `GET /actuator/health` sin auth → 200, body sin `components`.
2. `GET /actuator/prometheus` sin auth → 401.
3. `GET /actuator/prometheus` con Basic → 200, `Content-Type: text/plain`.

Karate no se toca.

### Cierre de fase

Aplica el *Checklist de QA obligatorio al cerrar una fase*
(`docs/context/testing.md`): `bru run` de la carpeta nueva en verde contra el
backend local real, reporte `QA - Fase 1 - Instrumentación con Micrometer y
Actuator.md` en esta misma carpeta linkeado desde esta spec, y `./mvnw test`
completo.

## Verificación

```bash
# 1. La suite completa sigue verde (el filter chain nuevo no rompe la existente)
./mvnw clean verify

# 2. Levantar y ejercitar la app
docker compose up -d postgres
JWT_SECRET=dev-secret ACTUATOR_USER=scraper ACTUATOR_PASSWORD=local ./mvnw spring-boot:run
```

```bash
# 3. Health público, sin detalles
curl -s http://localhost:8080/actuator/health
```

```bash
# 4. Prometheus cerrado sin credenciales (debe dar 401)
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:8080/actuator/prometheus
```

```bash
# 5. EL NÚMERO QUE IMPORTA: cuántas series emite la app de verdad
curl -s -u scraper:local http://localhost:8080/actuator/prometheus | grep -vc '^#'
```

El paso 5 es el entregable real de esta fase. Hay que correrlo **después** de
ejercitar la app (login, listados, un par de POST), porque las series solo
existen cuando la combinación ocurrió al menos una vez — un endpoint que nadie
llamó no aparece. La estimación de diseño es **~2.500**; si el número medido se
acerca a 10.000 hay que revisar qué familia está inflando antes de encarar la
Fase 2, con:

```bash
curl -s -u scraper:local http://localhost:8080/actuator/prometheus | grep -v '^#' | cut -d'{' -f1 | sort | uniq -c | sort -rn | head -20
```

### Número medido (2026-10-03)

| Momento | Series |
|---|---|
| App levantada, sin tráfico | **193** |
| Después de ejercitar 12 URIs | **271** |
| **Extrapolado a la app entera** | **~3.700** |

Desglose de la extrapolación, anclado en lo medido (3,7 series de HTTP por URI):
~145 de base + ~1.965 de `http_server_requests` (262 mappings × 3 × ~2,5 status)
+ ~1.590 de `spring_data_repository_invocations` (~530 métodos de repo × 3).

**La estimación de diseño (~2.500) se quedaba corta porque no contemplaba
`spring_data_repository_invocations`**, que Spring Boot registra por método de
repositorio y aporta el 43 % del total. Sigue entrando en las 10.000 del free
tier, pero el margen real es **~37 % de la cuota, no ~25 %**.

Palanca disponible si la Fase 2 necesita margen:
`management.metrics.enable.spring.data.repository=false` recupera ~1.590 series.

### Desvíos respecto de lo diseñado

Cuatro cosas que la spec no previó, todas con su causa raíz en el reporte de QA:

1. **`management.health.mail.enabled=false`** (propiedad que la spec no listaba):
   sin esto el health devuelve 503 cuando el SMTP no responde, convirtiendo cada
   hipo de Brevo en una falsa alarma del monitor externo.
2. **El `BasicAuthenticationEntryPoint` hay que declararlo explícito**: `httpBasic()`
   registra el filtro pero no deja su entry point, y la cadena caía en
   `Http403ForbiddenEntryPoint` (403 sin `WWW-Authenticate`).
3. **Los tests necesitan `@AutoConfigureObservability`**: Spring Boot desactiva la
   exportación de métricas en tests a propósito, así que sin eso el endpoint
   `prometheus` ni siquiera existe en el contexto.
4. **El usuario en memoria se encodea con el `PasswordEncoder` de la app**: como es
   `BCryptPasswordEncoder` puro y no un `DelegatingPasswordEncoder`, el prefijo
   `{noop}` no se interpreta.
