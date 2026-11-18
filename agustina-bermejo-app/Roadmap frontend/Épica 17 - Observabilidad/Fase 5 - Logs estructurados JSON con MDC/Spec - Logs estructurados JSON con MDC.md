---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: implementado
rama base: develop
---

# Spec — Logs estructurados JSON con MDC

**Implementado.** Reporte de cierre:
[[QA - Fase 5 - Logs estructurados JSON con MDC]].

Índice de la épica: [[Épica 17 - Observabilidad]].

**Desvío respecto de lo diseñado**: la spec proponía agregar el appender JSON
para `prod` dejando el resto igual, pero el bloque existente era `!test`, que
cubre desarrollo **y** producción a la vez — así habrían quedado los dos
appenders activos en prod y cada línea saldría duplicada. Se partió en `prod` y
`!test & !prod`.

Se tomó la **opción (b)** (dos filtros) y quedó confirmado que valía la pena: en
la verificación, la línea correlacionada de un login fallido es justamente la
que con la opción (a) habría quedado sin `requestId`.

## Depende de

Nada. Es independiente de las Fases 1 a 4: las métricas te dicen *que* subieron
los 500, los logs te dicen *qué pasó en ese request puntual*. Se puede hacer
antes, después o en paralelo.

**Queda sin resolver al terminar**: los logs quedan en JSON sobre stdout, que
es el prerrequisito para mandarlos a un agregador (Loki, Axiom, Better Stack),
pero **embarcarlos a algún lado queda fuera de alcance de la épica** — depende
de cómo se despliegue la app, que hoy no está definido.

## Contexto verificado antes de diseñar

- `backend/src/main/resources/logback-spring.xml` tiene **un solo appender**,
  `CONSOLE`, con un pattern de texto plano
  (`%d{...} %-5level [%thread] %logger{36} - %msg%n`) y dos perfiles: `test`
  (root en `WARN`, con `com.red_escuela.backend` en `INFO`, para no inundar la
  salida de `mvn test`) y `!test` (root en `INFO`).
- El propio archivo documenta que es **solo consola, a propósito**, siguiendo
  12-factor, porque el despliegue en Docker está pendiente.
- **Spring Boot 3.5.7** (`backend/pom.xml`). Relevante: Spring Boot **3.4
  incorporó structured logging nativo** (`logging.structured.format.*`), así
  que **no hace falta la dependencia `logstash-logback-encoder`** que se
  usaba antes para esto.
- `config/JwtAuthenticationFilter.java` es el único filtro propio, montado en
  `SecurityConfig.java:94` con
  `.addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class)`.
  Es el que deja la `Authentication` en el `SecurityContext`.
- **No hay `@Async`, `@EnableAsync` ni `CompletableFuture` en todo
  `backend/src/main/java`** (verificado con `grep`). Esto importa: el MDC es un
  `ThreadLocal` y **no se propaga** a otro thread. Hoy todo el procesamiento de
  un request ocurre en el thread de Tomcat, así que el diseño de abajo alcanza.
  El día que aparezca el primer `@Async` — el patrón Outbox para notificaciones
  es un candidato claro — esos logs van a salir **sin** `requestId` y sin
  `userId`, silenciosamente. Dejarlo anotado acá para que quien lo agregue sepa
  que tiene que decorar el executor (`TaskDecorator` que copia el MDC).

## Decisiones tomadas

1. **JSON solo fuera de desarrollo.** El pattern de texto legible se mantiene
   para el perfil de desarrollo local: leer JSON crudo en la terminal mientras
   se programa es un retroceso. Se agrega un appender JSON que se activa por
   perfil (`prod`, o el que se defina cuando haya despliegue). El perfil `test`
   se deja exactamente como está.

2. **Structured logging nativo de Spring Boot, sin dependencia extra.** Con
   3.5.7 alcanza con el `StructuredLogEncoder` que trae el framework. Una
   dependencia menos que mantener y actualizar.

3. **Formato ECS** (Elastic Common Schema) en vez de `logstash` o `gelf`. Es el
   más ampliamente entendido por agregadores distintos, lo que importa porque
   todavía no está decidido a dónde van a ir los logs. Si mañana se elige Loki,
   ECS se parsea igual.

4. **Dos claves de correlación en el MDC: `requestId` y `userId`.** Con eso
   alcanza para reconstruir "qué hizo este usuario en este request" grepeando
   por una sola clave. Más claves (IP, user agent, sesión) se pueden agregar
   después; arrancar con dos evita inflar cada línea de log desde el día uno.

5. **`requestId` se acepta del header `X-Request-Id` si viene, y se genera si
   no.** Aceptarlo del cliente permite correlacionar frontend con backend el
   día que el frontend lo mande. Hay que **sanitizarlo** (longitud máxima,
   caracteres permitidos): es input del usuario que va a terminar en cada línea
   de log, y un valor de 10 KB o con saltos de línea es una vía de log
   injection.

6. **`userId` es el identificador numérico, nunca el email ni el nombre.** Esta
   app maneja datos de alumnos, potencialmente menores de edad. Un log que
   incluye emails es un log que no se puede mandar a un servicio externo sin
   pensarlo dos veces. El id no dice nada fuera del contexto de la base.

## Diseño técnico

### `logback-spring.xml` — appender nuevo

Se agrega un appender JSON usando el encoder del framework, y se lo asocia al
perfil que corresponda, dejando los bloques `test` y el de desarrollo intactos:

```xml
<appender name="JSON" class="ch.qos.logback.core.ConsoleAppender">
    <encoder class="org.springframework.boot.logging.logback.StructuredLogEncoder">
        <format>ecs</format>
    </encoder>
</appender>
```

**Detalle que importa**: la propiedad `logging.structured.format.console` de
`application.properties` funciona con la configuración por defecto de Spring
Boot, pero este proyecto **tiene un `logback-spring.xml` propio**, así que la
autoconfiguración no aplica y hay que declarar el encoder explícitamente como
arriba. Si se intenta por propiedad y no pasa nada, es por esto.

### Filtro de MDC (clase nueva)

Un `OncePerRequestFilter` en `config/`:

- Al entrar: genera o toma el `requestId`, lo pone en el MDC, y lo devuelve
  también como header `X-Request-Id` en la respuesta (para que quien reporte un
  error pueda pasar ese id).
- Lee el `userId` del `SecurityContextHolder` y lo pone en el MDC si hay
  autenticación.
- En un bloque `finally`: **`MDC.clear()`**. Sin esto, con un pool de threads
  como el de Tomcat, el `userId` de un request se filtra al siguiente que use
  el mismo thread — y aparecen logs atribuidos al usuario equivocado, que es
  peor que no tener `userId`.

**Orden de registro, que es la parte delicada**: para que el `userId` esté
disponible el filtro tiene que correr **después** de
`JwtAuthenticationFilter` (`SecurityConfig.java:94`), que es el que puebla el
`SecurityContext`. Pero el `requestId` conviene tenerlo **antes**, para que un
fallo de autenticación también quede correlacionado. Dos formas de resolverlo,
a decidir al implementar:

- **(a)** Un solo filtro registrado después del de JWT — simple, pero los logs
  del propio proceso de autenticación quedan sin `requestId`.
- **(b)** Dos filtros: uno de `requestId` bien temprano en la cadena y otro que
  agrega `userId` después del JWT. Más partes, cobertura completa.

Recomendación: **(b)**, porque los errores de autenticación son justamente uno
de los casos donde más se quiere correlacionar.

### Lo que NO se toca

Ni los niveles de log existentes, ni el perfil `test`, ni ninguna llamada a
`log.info(...)` del código actual. Esta fase cambia **el formato y el contexto**
de los logs, no lo que se loguea.

## Criterios de aceptación

- **Dado** el backend corriendo en desarrollo, **cuando** miro la consola,
  **entonces** los logs siguen en texto plano legible, idénticos a hoy.
- **Dado** el backend corriendo con el perfil de producción, **cuando** miro la
  salida, **entonces** cada línea es un JSON válido con las claves de ECS.
- **Dado** un request autenticado, **cuando** el backend loguea algo durante
  ese request, **entonces** la línea JSON incluye `requestId` y `userId`.
- **Dado** un request **no** autenticado que falla con 401, **cuando** reviso
  los logs, **entonces** igual traen `requestId` (con la opción (b)).
- **Dado** que el frontend manda `X-Request-Id: abc-123`, **cuando** el backend
  responde, **entonces** los logs usan `abc-123` y la respuesta trae el mismo
  header.
- **Dado** un `X-Request-Id` de 5.000 caracteres o con un `\n` adentro,
  **cuando** llega, **entonces** se descarta o se trunca — nunca se escribe
  crudo en el log.
- **Dado** dos requests consecutivos de usuarios distintos servidos por el
  mismo thread, **cuando** reviso los logs, **entonces** ninguna línea del
  segundo request lleva el `userId` del primero.
- **Dado** cualquier línea de log, **cuando** la reviso, **entonces** no
  contiene emails, DNI ni nombres de alumnos.
- **Dado** `./mvnw test`, **cuando** corre, **entonces** la salida sigue tan
  silenciosa como hoy (el perfil `test` no cambió).

## Patrón de diseño usado

**`OncePerRequestFilter` de Spring — Decorator sobre el procesamiento del
request.**

Un filtro de servlet envuelve la ejecución de la cadena (`doFilter`) agregando
comportamiento antes y después sin que el código envuelto se entere: es un
**Decorator** en el sentido estricto, y el hecho de que el `MDC.clear()` vaya en
el `finally` es exactamente la parte "después" del decorador. `OncePerRequestFilter`
es la variante de Spring que garantiza una sola ejecución por request aunque
haya forwards o includes internos — relevante porque una doble ejecución
generaría dos `requestId` distintos para el mismo request.

Se elige esto en vez de, por ejemplo, un aspecto AOP sobre los controllers,
porque el MDC tiene que estar poblado para **todo** lo que loguee durante el
request, incluyendo Spring Security, Hibernate y el manejo de excepciones — no
solo el código de los controllers.

El MDC en sí es un **ThreadLocal**, y de ahí sale la advertencia del
`MDC.clear()`: es estado por thread en un pool de threads reutilizados.

## Alcance

- `backend/src/main/resources/logback-spring.xml` — el appender JSON y su
  asociación por perfil.
- `backend/src/main/java/com/red_escuela/backend/config/` — uno o dos filtros
  nuevos según la opción elegida.
- Tests (abajo).

Fuera: mandar los logs a un agregador remoto, cambiar los niveles de log,
auditar qué se loguea hoy en busca de PII ya existente (vale la pena, pero es
un trabajo aparte), y logs de acceso de Tomcat.

## Tests

1. **Test del filtro de MDC** — con `MockMvc`, un request autenticado deja
   `requestId` y `userId` en el MDC durante la ejecución (verificable con un
   appender de captura en memoria).
2. **Test de limpieza del MDC** — después de que el request termina, el MDC del
   thread queda vacío. Es el test que previene la fuga entre usuarios.
3. **Test de propagación del header** — mandar `X-Request-Id` y verificar que
   la respuesta devuelve el mismo valor.
4. **Test de sanitización** — mandar un `X-Request-Id` demasiado largo y con
   salto de línea, y verificar que lo que queda en el MDC está truncado y sin
   caracteres de control.
5. **Test de formato** — con el perfil de producción activo, capturar una línea
   y verificar que parsea como JSON y tiene las claves esperadas.

Siguiendo `docs/context/testing.md`.

### Cierre de fase

Del *Checklist de QA obligatorio* (`docs/context/testing.md`): **sí aplican**
los ítems 1 y 2, aunque esta fase no agregue endpoints. El header
`X-Request-Id` de ida y de vuelta **es contrato HTTP**, y es exactamente el tipo
de cosa que un test de JUnit con `MockMvc` puede dar por buena y fallar contra
el servidor real. Un request en `qa/bruno/Observabilidad/` (la carpeta que crea
la Fase 1) que manda el header y verifica que vuelve el mismo valor.

También el reporte `QA - Fase 5 - Logs estructurados JSON con MDC.md` en esta
carpeta y `./mvnw test` completo — este último no es opcional acá: tocar
`logback-spring.xml` puede cambiar el nivel de log del perfil `test` sin
querer, y la suite es lo que lo detecta.

## Verificación

```bash
./mvnw clean verify
```

```bash
# Desarrollo: los logs siguen legibles como hoy
JWT_SECRET=dev-secret ./mvnw spring-boot:run
```

```bash
# Producción: cada línea es JSON válido (si algo no parsea, jq falla)
SPRING_PROFILES_ACTIVE=prod JWT_SECRET=dev-secret ./mvnw spring-boot:run 2>&1 | jq -c .
```

```bash
# El requestId viaja de ida y de vuelta
curl -s -D - -o /dev/null -H 'X-Request-Id: abc-123' http://localhost:8080/actuator/health | grep -i x-request-id
```

```bash
# Ninguna línea de log lleva un email (debe no devolver nada)
SPRING_PROFILES_ACTIVE=prod JWT_SECRET=dev-secret ./mvnw spring-boot:run 2>&1 | grep -E '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'
```

```bash
# El perfil test sigue igual de silencioso
./mvnw test 2>&1 | wc -l
```
