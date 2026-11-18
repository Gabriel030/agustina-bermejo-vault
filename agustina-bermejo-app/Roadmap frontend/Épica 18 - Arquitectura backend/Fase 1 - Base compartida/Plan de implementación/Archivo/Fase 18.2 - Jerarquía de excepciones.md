---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.2 — Jerarquía de excepciones

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones
compartidas".

## Depende de

- Nada de esta épica. **Coordinar con `fix/backend-hardening`** (sesión de Roadmap): ese PR
  toma B10, que es mapear `IllegalStateException` a 409 y loguear en el handler. Si ya
  mergeó, esta fase parte de ahí. Si no, esta fase lo absorbe y hay que avisarle a Roadmap
  para no duplicar.
- **Queda sin resolver al terminar:** nada. Las excepciones de la Fase 18.1 pasan a
  extender `BadRequestException`.

## Qué resuelve (funcional)

Nada visible para el usuario: los status HTTP y los `code` de error no cambian. Para quien
mantiene el sistema: hoy `GlobalExceptionHandler` tiene 399 líneas y lista a mano cada una
de las 156 excepciones en el grupo de su status. Agregar una excepción obliga a tocarlo, y
olvidarse da un 500. Además ningún handler loguea: un 409 por concurrencia o por
integridad de datos no deja rastro.

Criterios de aceptación:

- Dada cualquier excepción de dominio existente, cuando se lanza, entonces el status HTTP y
  el body (`{ code }` o vacío) son exactamente los mismos que antes de esta fase.
- Dada una excepción nueva que extiende `NotFoundException`, cuando se lanza, entonces
  responde 404 sin registrarla en el handler.
- Dado un 409 o un 5xx, cuando ocurre, entonces queda un log con el `code`, el `requestId`
  y el `userId` del MDC (Épica 17 Fase 5).
- Dado un `IllegalStateException` (por ejemplo `Invoice.cancel` en un estado inválido),
  cuando se lanza, entonces responde 409 en vez de 500.

## Patrón de diseño usado

- **Jerarquía de tipos por categoría de error.** No es un patrón GoF: es usar la herencia
  para que el handler dependa de 7 tipos base en vez de 156 concretos. El handler queda
  cerrado a modificación (Open/Closed): una excepción nueva se agrega sin tocarlo.
- Se conserva la regla del repo de "una excepción de dominio por caso", con nombre
  descriptivo. Las bases son abstractas para que nadie lance un `ConflictException`
  genérico con un texto.

## Tipos

Paquete `com.red_escuela.backend.shared.exception`, todas `abstract`:

| Base | Status | Body | Hoy mapeado en |
|---|---|---|---|
| `BadRequestException` | 400 | `{ code }` | `handleBadRequest` (`GlobalExceptionHandler:255`) |
| `UnauthorizedException` | 401 | vacío | `handleInvalidCredentials` y siguientes (`:161-182`) |
| `ForbiddenException` | 403 | vacío | `handleForbidden` (`:376`) |
| `NotFoundException` | 404 | vacío | `handleNotFound` (`:306`) |
| `ConflictException` | 409 | `{ code }` | `handleConflict` (`:363`) |
| `TooManyRequestsException` | 429 | vacío | `handleTooManyRequests` (`:381`) |
| `ExternalServiceException` | 502 | vacío | `handleMercadoPagoGateway` (`:386`) |

Hay casos que hoy no siguen la regla de su grupo y **se conservan tal cual**: por ejemplo,
`InvalidEmailVerificationToken` es 400 sin body (`:176`) y `GoogleAccountNotLinked` es 404
dentro del bloque de autenticación (`:186`). Antes de mover cada excepción, mirar en qué
handler está hoy y conservar status y body. Si una no encaja, queda con su handler
explícito; no se fuerza.

El `code` lo arma `ErrorCodeResponse.of(exception)` a partir del nombre de la clase
concreta, así que la herencia no lo cambia.

## Handler

- Un `@ExceptionHandler` por base. Los handlers explícitos que queden son excepciones
  documentadas.
- Los de 409 y 5xx reciben la excepción y loguean en `warn` (409) o `error` (5xx), con el
  `code`. Los 400 y 404 no loguean (son errores del cliente y harían ruido).
- `IllegalStateException` → 409 con log `warn`.
- `IllegalArgumentException`: hoy es 400 global (`:238` según la revisión). Se mantiene,
  pero con log `warn`, porque también puede ser un bug interno.
- `DataIntegrityViolationException` y `ObjectOptimisticLockingFailureException`: siguen en
  409, ahora con log.
- Corregir `docs/context/backend.md`, sección "Excepciones": hoy dice que los handlers no
  devuelven body, y desde #123 los 400 y 409 devuelven `{ code }`.

## Migración

Ninguna.

## Tests

- Un test parametrizado de contrato que, para cada excepción concreta que extiende una
  base, arma el handler con MockMvc standalone o con un controller de test y verifica
  status y body. La lista sale por reflexión del classpath, para que una excepción nueva
  quede cubierta sola.
- Los tests de status existentes (22 de 403 en Java, más los de Karate) tienen que seguir
  en verde sin cambios.
- `IllegalStateException` → 409.
- Un test que capture el log (`OutputCaptureExtension`) y verifique que un 409 loguea el
  `code`.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde, incluido Karate.
- [ ] `GlobalExceptionHandler` sin imports de excepciones concretas de features, salvo las
      excepciones documentadas.
- [ ] Ninguna excepción de dominio extiende `RuntimeException` directo
      (`grep -rl "extends RuntimeException" backend/src/main` solo devuelve las bases).
- [ ] `docs/context/backend.md` actualizado.
