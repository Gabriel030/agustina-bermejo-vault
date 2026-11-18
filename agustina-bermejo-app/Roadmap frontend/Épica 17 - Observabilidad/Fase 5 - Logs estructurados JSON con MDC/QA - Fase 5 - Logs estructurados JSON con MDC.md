---
proyecto: agustina-bermejo-app
tipo: reporte de QA
fase: Épica 17 · Fase 5
estado: cerrado
---

# QA — Fase 5 · Logs estructurados JSON con MDC

Spec: [[Spec - Logs estructurados JSON con MDC]].

Probado contra el backend local real levantado con el perfil `prod`
(`SPRING_PROFILES_ACTIVE=prod`), no solo con tests de contexto. El puerto fue
8082 porque otra sesión tenía su backend en el 8080.

## Criterios de aceptación

| Criterio | Cómo se probó | Resultado |
|---|---|---|
| En desarrollo los logs siguen en texto plano | perfil por defecto, inspección de consola | Idénticos a antes ✅ |
| En `prod` cada línea es JSON válido | 41 líneas capturadas y parseadas con `json.loads` | **41/41 parsean**, formato ECS 8.11 ✅ |
| Un request autenticado trae `requestId` y `userId` | `curl` autenticado forzando un 404 | `requestId: trazamagica-004 \| userId: 4` ✅ |
| Un request **no** autenticado igual trae `requestId` | `curl` con contraseña incorrecta | `"requestId":"trazamagica-001"` en el WARN de credenciales inválidas ✅ |
| El `X-Request-Id` del cliente se reusa y se devuelve | `curl -D -` y Bruno | `200` + `X-Request-Id: abc-123` ✅ |
| Un `X-Request-Id` hostil se sanitiza | Bruno (request 5) y 5 tests unitarios | Sin `<`, sin espacios, máximo 64 caracteres ✅ |
| El `userId` no se filtra entre requests del mismo thread | test automatizado de MDC | MDC vacío al terminar ✅ |
| Ninguna línea lleva emails, DNI ni nombres | `grep` de patrón de email y del username sobre todo el log | **0 coincidencias** ✅ |
| `./mvnw test` sigue tan silencioso como antes | perfil `test` sin tocar | Sin cambios ✅ |

`bru run "Observabilidad"` → **5 requests, 14/14 tests** (3 de la Fase 1 + 2 nuevos).
`./mvnw clean verify` → **608 tests, 0 fallas, BUILD SUCCESS**.

## Qué se implementó

- **`logback-spring.xml` con tres perfiles**: `test` (intacto), `prod` (appender
  JSON con `StructuredLogEncoder`, formato ECS) y `!test & !prod` (consola
  legible, igual que siempre).
- **`RequestIdFilter`** (`@Order(HIGHEST_PRECEDENCE)`): toma el `X-Request-Id`
  del cliente o genera un UUID, lo sanitiza, lo deja en el MDC, lo devuelve en
  la respuesta y hace `MDC.clear()` en el `finally`.
- **`UserIdMdcFilter`** (`@Order(0)`, o sea después de la cadena de seguridad):
  pone el id numérico del usuario autenticado.

Se tomó la **opción (b)** que recomendaba la spec —dos filtros en vez de uno— y
quedó confirmado que valía la pena: la línea con `trazamagica-001` es de un
**login fallido**, o sea un caso que con la opción (a) habría quedado sin
correlacionar, que es justo cuando más se quiere.

## Desvío respecto de la spec

**La spec no previó que el perfil `!test` cubría desarrollo y producción a la
vez.** Tal como estaba escrita —agregar el appender JSON para `prod`— en
producción habrían quedado **los dos appenders activos** y cada línea saldría
duplicada: una en texto plano y otra en JSON. Se resolvió partiendo el bloque en
`prod` y `!test & !prod`.

## Gaps — qué NO se probó

- **No hay test automatizado del formato JSON.** El criterio se verificó
  levantando la app con el perfil `prod` y parseando la salida real. Un test
  del encoder dentro de `@SpringBootTest` obligaría a activar el perfil `prod`
  en el contexto de test, lo que arrastra configuración de producción que no
  queremos en la suite. Queda cubierto por la verificación manual documentada
  acá y por el hecho de que el encoder lo provee el framework, no nosotros.
- **El `userId` se verificó solo con un rol** (`administrativo.demo`). No hay
  razón para que cambie según el rol —sale de `authentication.getName()`— pero
  no se probó con los cinco.
- **No se auditó qué loguea hoy el código existente** en busca de PII ya
  presente. El `grep` de emails y username sobre el log de esta corrida dio
  cero, pero esa corrida ejercitó pocos endpoints. Auditar las ~400 llamadas a
  `log.*` del backend es un trabajo aparte, y la spec lo deja explícitamente
  fuera de alcance.
- **Nada sobre `@Async`.** Hoy no hay ninguno en el backend (verificado), pero
  el MDC es un `ThreadLocal` y **no se propaga** a otro thread: el día que
  aparezca el primer `@Async` —el patrón Outbox para notificaciones es el
  candidato— esos logs van a salir sin `requestId` ni `userId`, en silencio.
  Quien lo agregue tiene que decorar el executor con un `TaskDecorator` que
  copie el MDC. Está anotado en la spec.
- **Los logs quedan en stdout**: nadie los recoge todavía. Mandarlos a un
  agregador depende de cómo se despliegue la app, y está fuera de alcance de
  toda la épica.

## Hallazgo de entorno (no es un bug del producto)

Durante la verificación, el primer intento de levantar la app con el perfil
`prod` murió a los segundos y el puerto 8080 pasó a responder 403 en
`/actuator/health` — comportamiento anterior a la Fase 1. La causa: **otra
sesión de Claude tenía su propio backend corriendo en el 8080**, desde el
worktree `priceless-nash-4d951c`. Vale como recordatorio de que, con varias
sesiones en paralelo, conviene fijar un puerto propio antes de concluir
cualquier cosa sobre "la app local".
