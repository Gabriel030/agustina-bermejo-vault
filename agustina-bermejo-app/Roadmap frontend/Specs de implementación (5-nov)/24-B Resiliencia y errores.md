---
proyecto: agustina-bermejo-app
tipo: spec de implementación
epica: 24 (resiliencia y errores; sin pentest)
fecha: 2026-11-05
base: origin/develop @ 7711e138 (última migración V179; este alcance no necesita migraciones)
---

# 24-B Resiliencia y errores — spec de implementación

Se leyó `origin/develop` (no el worktree, que está atrasado). Estado real vs. nota de la Épica 24:

| Ítem de la nota | Estado verificado en develop | Acción |
|---|---|---|
| 24.0, 24.1 (catálogo, `retryable`, `requestId`, 401/403, handler genérico, `Retry-After`) | HECHO. Catálogo generado: `docs/api/error-catalog.md` por `ErrorCatalogTest` (en vez del enum `ErrorCode` de la decisión 1; se mantiene así) | nada |
| 24.2 front (reintentos, circuito, single-flight) | HECHO: `frontend/src/api/retryPolicy.js`, `client.js` | completar timeouts y metadatos (C) |
| 24.3 rate limit, timeouts, dead letter, límites | HECHO (`docs/context/overload-protection.md`) | nada |
| 24.3 circuit breaker | Núcleo + mail HECHOS (`shared/resilience/*`, `CircuitBreakingMailSender`). **Faltan Mercado Pago y Google**; default `resilience.default.enabled=false` (`application.properties:190`) | Paquete A |
| 24.3 revisión de jobs | `ScheduledJobFailureAspect` cuenta fallos, pero no hay señal de "no corrió/atrasado" | Paquete B |
| Observabilidad de fallos (API) | No hay métrica de errores por código/status | Paquete B |
| Front: `ErrorBoundary` | **Pendiente** (`docs/context/frontend.md:188`); no hay `ErrorBoundary` ni `errorElement` en `frontend/src` | Paquete C |
| Front: mensajes por código | 35 usos ad hoc de `.code`; `client.js:23-33` mapea solo por status; `loginErrors.js` solo para login | Paquete C |
| Front: estados degradados | Sin banner de conexión/circuito; 85 archivos usan `isError` con texto propio | Paquete D |
| Hallazgo nuevo (verificado) | `SecurityConfig.java:70` expone solo `X-Total-Count`: el front cross-origin **no puede leer** `Retry-After` (lo usa `client.js` en 429), `X-Request-Id` ni `Content-Disposition` (`apiFetchBlob` cae a `'archivo'`) | Paquete A, paso A7 |

Orden: A ‖ C (independientes) → B (independiente de A) → D (depende de C). Ninguna toca `authorization-matrix.csv` (no hay endpoints nuevos).

---

## Paquete A — Circuit breaker de Mercado Pago y Google + CORS (backend, ~60k)

**1. Objetivo / terminado.** Mercado Pago y la verificación de Google quedan detrás de un `CircuitBreaker` con nombre propio; con el circuito abierto responden `503 EXTERNAL_SERVICE_UNAVAILABLE` + `Retry-After`; solo los fallos de proveedor (red/5xx/429) cuentan. El front puede leer `Retry-After`, `X-Request-Id` y `Content-Disposition`. `./mvnw` verde en los tests listados y `error-catalog.md` regenerado.

**2. Prerrequisitos.** Ninguno. Migración: ninguna (última V179). Rama propia desde `develop`.

**3. Pasos.**

- [ ] A1. CREAR `backend/src/main/java/com/red_escuela/backend/billing/infrastructure/MercadoPagoCircuit.java`
```java
package com.red_escuela.backend.billing.infrastructure;

import com.mercadopago.exceptions.MPApiException;
import com.mercadopago.exceptions.MPException;
import com.red_escuela.backend.billing.exception.MercadoPagoGatewayException;

public final class MercadoPagoCircuit {
    public static final String NAME = "mercadopago";
    private static final int TOO_MANY_REQUESTS = 429;
    private static final int SERVER_ERROR_FLOOR = 500;

    private MercadoPagoCircuit() {
    }

    public static boolean countsAsProviderFailure(Throwable failure) {
        Throwable cause = failure instanceof MercadoPagoGatewayException ? failure.getCause() : failure;
        if (cause instanceof MPApiException api) {
            int status = api.getStatusCode();
            return status >= SERVER_ERROR_FLOOR || status == TOO_MANY_REQUESTS;
        }
        return cause instanceof MPException;
    }
}
```
- [ ] A2. MODIFICAR `billing/infrastructure/SdkMercadoPagoPaymentFetcher.java` (hoy ctor de 1 arg en :27). Agregar ctor `@Autowired` y mantener el de 1 arg para los tests existentes (`SdkMercadoPagoPaymentFetcherTest.java:75,129,138` usan `new SdkMercadoPagoPaymentFetcher("token")` con `mockConstruction(PaymentClient)`):
```java
private final CircuitBreaker breaker;

@Autowired
public SdkMercadoPagoPaymentFetcher(@Value("${mercadopago.access-token:}") String accessToken, CircuitBreakerFactory circuitBreakerFactory) {
    this.accessToken = accessToken;
    this.breaker = circuitBreakerFactory.breakerNamed(MercadoPagoCircuit.NAME);
}

SdkMercadoPagoPaymentFetcher(String accessToken) {
    this.accessToken = accessToken;
    this.breaker = new CircuitBreaker(MercadoPagoCircuit.NAME, new CircuitBreakerSettings(false, 1, 1, Duration.ofSeconds(1)), Clock.systemUTC(), new SimpleMeterRegistry());
}
```
  y reemplazar el `try` de `fetchApproved` (:37-42) por:
```java
Payment payment = breaker.execute(() -> {
    try {
        return new PaymentClient().get(Long.parseLong(mpPaymentId));
    } catch (MPException | MPApiException e) {
        throw new MercadoPagoGatewayException("Error al consultar pago en Mercado Pago", e);
    }
}, MercadoPagoCircuit::countsAsProviderFailure);
```
- [ ] A3. MODIFICAR `billing/usecase/paymentgateway/CreateMpPreferenceService.java`: inyectar `CircuitBreakerFactory` (ctor :36-47; agregarlo como último parámetro), campo `private final CircuitBreaker breaker = factory.breakerNamed(MercadoPagoCircuit.NAME)` y envolver el bloque `try` de :96-103:
```java
return breaker.execute(() -> {
    try {
        Preference preference = new PreferenceClient().create(request);
        log.info("Preferencia de Mercado Pago creada: preferencia={}, factura={}, monto={}", preference.getId(), invoiceId, amount);
        return new MpPreferenceResponse(preference.getId(), preference.getInitPoint());
    } catch (MPException | MPApiException e) {
        log.error("Falló la creación de la preferencia de Mercado Pago: factura={}", invoiceId, e);
        throw new MercadoPagoGatewayException("Error al crear preferencia de pago", e);
    }
}, MercadoPagoCircuit::countsAsProviderFailure);
```
  (`request`, `amount` e `invoiceId` deben ser efectivamente finales; ya lo son.)
- [ ] A4. CREAR `backend/src/main/java/com/red_escuela/backend/identity/exception/GoogleServiceUnavailableException.java`: `public class GoogleServiceUnavailableException extends ExternalServiceException { public GoogleServiceUnavailableException(Throwable cause) { super("Google no respondió", cause); } }` (ctor `(String, Throwable)` de `ExternalServiceException`, igual que `MercadoPagoGatewayException`).
- [ ] A5. MODIFICAR `identity/infrastructure/GoogleIdTokenService.java` (`verify`, :27-42). Hoy `IOException` (Google caído) se convierte en `InvalidGoogleTokenException` (401). Cambiar a:
```java
private final CircuitBreaker breaker;

public GoogleIdTokenService(@Value("${google.oauth.client-id}") String clientId,
                            @Value("${google.oauth.http.connect-timeout:5s}") Duration connectTimeout,
                            @Value("${google.oauth.http.read-timeout:5s}") Duration readTimeout,
                            CircuitBreakerFactory circuitBreakerFactory) {
    ...
    this.breaker = circuitBreakerFactory.breakerNamed(GoogleCircuit.NAME);
}

public GoogleProfile verify(String idTokenString) {
    GoogleIdToken idToken = breaker.execute(() -> {
        try {
            return verifier.verify(idTokenString);
        } catch (IOException e) {
            throw new GoogleServiceUnavailableException(e);
        } catch (GeneralSecurityException | IllegalArgumentException e) {
            throw new InvalidGoogleTokenException();
        }
    }, failure -> failure instanceof GoogleServiceUnavailableException);
    ...resto igual
}
```
  CREAR `identity/infrastructure/GoogleCircuit.java` con `public static final String NAME = "google";` (clase final, ctor privado).
- [ ] A6. MODIFICAR `backend/src/main/resources/application.properties` (tras :193):
```
resilience.mercadopago.window=${RESILIENCE_MERCADOPAGO_WINDOW:10}
resilience.mercadopago.failure-threshold=${RESILIENCE_MERCADOPAGO_FAILURE_THRESHOLD:5}
resilience.mercadopago.wait-open=${RESILIENCE_MERCADOPAGO_WAIT_OPEN:30s}
resilience.google.window=${RESILIENCE_GOOGLE_WINDOW:10}
resilience.google.failure-threshold=${RESILIENCE_GOOGLE_FAILURE_THRESHOLD:5}
resilience.google.wait-open=${RESILIENCE_GOOGLE_WAIT_OPEN:30s}
```
  (`enabled` sigue heredando `resilience.default.enabled`; `CircuitBreakerFactory.property` cae a `default` por clave, `CircuitBreakerFactory.java` `property(...)`.) Agregar a `docs/context/overload-protection.md` la sección "Circuit breakers" (tabla nombre / propiedades / qué cuenta como fallo / qué responde abierto) y una línea: "en producción poner `RESILIENCE_ENABLED=true`".
- [ ] A7. MODIFICAR `config/SecurityConfig.java:70`: `configuration.setExposedHeaders(List.of("X-Total-Count", "Retry-After", "X-Request-Id", "Content-Disposition"));`
- [ ] A8. Regenerar catálogo: `cd backend && ./mvnw -o test -Dtest=ErrorCatalogTest -Derror-catalog.write=true` y commitear `docs/api/error-catalog.md` (entra `GOOGLE_SERVICE_UNAVAILABLE`, 502, reintentable).

**4. Tests (JUnit5 + AssertJ, patrón de `BrevoEmailServiceCircuitTest` con `MockEnvironment` y reloj fijo).**
- `billing/infrastructure/MercadoPagoCircuitTest`: `serverErrorsAndTimeoutsCountAsProviderFailures` (MPApiException 500/429 y MPException → true); `clientErrorsDoNotCountAsProviderFailures` (MPApiException 404/400 → false); `aGatewayExceptionIsUnwrappedBeforeClassifying`.
- `billing/infrastructure/SdkMercadoPagoPaymentFetcherCircuitTest` (con `mockConstruction(PaymentClient.class)` como el test existente): arrange `resilience.default.enabled=true, window=2, failure-threshold=2`, cliente lanza `MPException`; act: 2 llamadas → `MercadoPagoGatewayException`; 3ª → `CircuitOpenException` y `client.get` invocado solo 2 veces. `a404FromMercadoPagoNeverOpensTheCircuit`.
- `billing/usecase/paymentgateway/CreateMpPreferenceServiceCircuitTest`: mismo esquema con `mockConstruction(PreferenceClient.class)`; assert `CircuitOpenException` tras el umbral.
- `identity/infrastructure/GoogleIdTokenServiceCircuitTest`: verificador que lanza `IOException` x2 → `GoogleServiceUnavailableException`, 3ª `CircuitOpenException`; `GeneralSecurityException` nunca abre el circuito (devuelve `InvalidGoogleTokenException`). Para inyectar el verificador, extraer ctor package-private `(GoogleIdTokenVerifier verifier, CircuitBreaker breaker)` y que el público lo use.
- `config/CorsExposedHeadersIT` (`@SpringBootTest @AutoConfigureMockMvc @ActiveProfiles("test") extends AbstractIntegrationTest`, igual que `OverloadProtectionIT`): `OPTIONS`/`GET /institutions` con `Origin: http://localhost:5173` → `header().string("Access-Control-Expose-Headers", containsString("Retry-After"))`, idem `X-Request-Id`, `Content-Disposition`.
- Actualizar `ErrorCatalogTest` (ya generado) y correr `ExceptionHierarchyContractTest`.

**5. Verificar.**
```
cd backend && ./mvnw -o test -Dtest='MercadoPagoCircuitTest,SdkMercadoPagoPaymentFetcher*Test,CreateMpPreferenceServiceCircuitTest,GoogleIdTokenServiceCircuitTest,CorsExposedHeadersIT,ErrorCatalogTest,ExceptionHierarchyContractTest,LoginWithGoogleServiceTest,RegisterWithGoogleServiceTest' -Dsurefire.failIfNoSpecifiedTests=false -Darchunit.freeze.store.default.allowStoreUpdate=false
cd backend && ./mvnw -o test -Dtest='architecture.*' -Dsurefire.failIfNoSpecifiedTests=false
```
Antes del PR: CI local completo (`./mvnw clean verify`, con el semáforo de CI).

**6. Archivos que toca.** `billing/infrastructure/{MercadoPagoCircuit(nuevo),SdkMercadoPagoPaymentFetcher}`, `billing/usecase/paymentgateway/CreateMpPreferenceService`, `identity/exception/GoogleServiceUnavailableException(nuevo)`, `identity/infrastructure/{GoogleIdTokenService,GoogleCircuit(nuevo)}`, `config/SecurityConfig`, `application.properties`, `docs/context/overload-protection.md`, `docs/api/error-catalog.md`, los 5 tests nuevos.

**7. Trampas.**
- Los tests de `SdkMercadoPagoPaymentFetcherTest` construyen con 1 argumento: por eso se conserva ese ctor (package-private).
- `EmailNormalizationTest`, `LoginWithGoogleServiceTest`, `RegisterWithGoogleServiceTest` usan `GoogleIdTokenService.GoogleProfile`, no el ctor: no se rompen. Buscar otros `new GoogleIdTokenService(` con `git grep` antes de cambiar el ctor.
- `CircuitBreaker.execute` solo cuenta un fallo si el predicado lo dice; el `CircuitOpenException` propio no se re-cuenta (se lanza antes de `call.get()`).
- `ErrorCatalogTest` falla en CI si no se regenera el `.md`; `ExceptionHierarchyContractTest` exige que la nueva excepción herede de la base correcta.
- Cero comentarios y cero javadoc en código nuevo; identificadores en inglés; mensajes de log en castellano como el resto.
- ArchUnit/Modulith: `identity` no debe importar `billing`; `GoogleCircuit` vive en `identity`, `MercadoPagoCircuit` en `billing`; ambos usan `shared.resilience`.

---

## Paquete B — Observabilidad de fallos: errores de API y latido de jobs (backend, ~45k)

**1. Objetivo / terminado.** Micrometer expone `api.errors{status,code}` para 5xx y para los 409/400 que salen de `IllegalState/IllegalArgument` (sospechosos de enmascarar bugs), y `scheduled.job.last.success.epoch.seconds{job}` + `scheduled.job.duration{job,outcome}` por cada job con `@Scheduled`+`@SchedulerLock`. Se ven en `/actuator/prometheus`.

**2. Prerrequisitos.** Ninguno (independiente de A). Sin migración.

**3. Pasos.**
- [ ] B1. CREAR `backend/src/main/java/com/red_escuela/backend/shared/exception/ApiErrorCounter.java`
```java
package com.red_escuela.backend.shared.exception;

import io.micrometer.core.instrument.MeterRegistry;

public class ApiErrorCounter {
    public static final String METER_NAME = "api.errors";

    private final MeterRegistry meterRegistry;

    public ApiErrorCounter(MeterRegistry meterRegistry) {
        this.meterRegistry = meterRegistry;
    }

    public void record(int status, String code) {
        meterRegistry.counter(METER_NAME, "status", String.valueOf(status), "code", code).increment();
    }
}
```
  y un `@Component` que la exponga: en lugar de bean con ctor, registrar `@Bean ApiErrorCounter apiErrorCounter(MeterRegistry r)` en `config/ObservabilityConfig.java` (buscar la config de Micrometer existente con `git grep -l MeterRegistry backend/src/main/java/com/red_escuela/backend/config`; si no hay, CREAR `config/ApiErrorCounterConfig.java`).
- [ ] B2. MODIFICAR `shared/exception/GlobalExceptionHandler.java`. NO usar inyección por constructor: 6 tests hacen `new GlobalExceptionHandler()` (`GlobalExceptionHandlerTest:120`, `ExceptionHierarchyContractTest:50`, `BillingMoneyContractTest:58`, `ValueObjectExceptionHttpMappingTest:38`, `ManagementRequestLimitsTest:87`). Usar setter:
```java
private ApiErrorCounter apiErrorCounter;

@Autowired(required = false)
void setApiErrorCounter(ApiErrorCounter apiErrorCounter) {
    this.apiErrorCounter = apiErrorCounter;
}

private void count(HttpStatus status, String code) {
    if (apiErrorCounter != null) {
        apiErrorCounter.record(status.value(), code);
    }
}
```
  Llamar `count(...)` en: `handleExternalService` (502), `handleCircuitOpen` (503), `handleDataIntegrityBroken` (500, `INTERNAL_ERROR`), `handleUnexpected` (500, `INTERNAL_ERROR`), `handleIllegalState` (409, código de `response.code()`), `handleIllegalArgument` (400, `response.code()`), `handleOptimisticLockingFailure` (409). Cardinalidad acotada: el `code` sale de nombres de excepción.
- [ ] B3. CREAR `shared/scheduling/ScheduledJobRunRecorder.java`
```java
package com.red_escuela.backend.shared.scheduling;

public class ScheduledJobRunRecorder {
    public static final String LAST_SUCCESS_METER = "scheduled.job.last.success.epoch.seconds";
    public static final String DURATION_METER = "scheduled.job.duration";

    private final MeterRegistry meterRegistry;
    private final Clock clock;
    private final Map<String, AtomicLong> lastSuccess = new ConcurrentHashMap<>();

    public ScheduledJobRunRecorder(MeterRegistry meterRegistry, Clock clock) { ... }

    public void recordSuccess(String job, Duration elapsed) {
        lastSuccess.computeIfAbsent(job, name -> meterRegistry.gauge(LAST_SUCCESS_METER, Tags.of("job", name), new AtomicLong())).set(clock.instant().getEpochSecond());
        meterRegistry.timer(DURATION_METER, "job", job, "outcome", "success").record(elapsed);
    }

    public void recordFailure(String job, Duration elapsed) {
        meterRegistry.timer(DURATION_METER, "job", job, "outcome", "failure").record(elapsed);
    }
}
```
- [ ] B4. MODIFICAR `shared/scheduling/ScheduledJobFailureAspect.java`: ctor `(MeterRegistry meterRegistry, Clock clock)` (hay un bean `Clock`: lo usa `CircuitBreakerFactory`); en `countFailures` medir con `System.nanoTime()`, llamar `recordSuccess` tras `proceed()` y `recordFailure` en el `catch` (manteniendo `failureCounter.record` y el `log.error`).
- [ ] B5. Documentar en `docs/context/overload-protection.md` (sección "Señales de fallo"): `api.errors`, `scheduled.job.failures`, `scheduled.job.last.success.epoch.seconds`; regla de alerta sugerida `time() - scheduled_job_last_success_epoch_seconds{job="NightlyBillingJob"} > 90000`.

**4. Tests.**
- `shared/exception/GlobalExceptionHandlerTest` (existente) → AGREGAR `unexpectedExceptionIncrementsTheApiErrorCounterWithStatus500` (arrange: `handler.setApiErrorCounter(new ApiErrorCounter(registry))` con `SimpleMeterRegistry`; act: lanzar `RuntimeException` desde un controller de prueba por standalone MockMvc; assert: `registry.counter("api.errors","status","500","code","INTERNAL_ERROR").count()==1`), `illegalStateIsCountedAs409WithItsCode`, `aHandlerWithoutCounterStillAnswersNormally`.
- `shared/scheduling/ScheduledJobFailureAspectTest` (existente; AspectJProxyFactory): el test `aSuccessfulScheduledMethodIsNotCounted` afirma `registry.getMeters()).isEmpty()` y **se rompe**: cambiarlo a `aSuccessfulScheduledMethodDoesNotCountAFailure` (assert que no existe el counter `scheduled.job.failures`). Nuevos: `aSuccessfulRunPublishesTheLastSuccessGaugeWithTheClockTime` (reloj fijo `2026-11-05T03:00:00Z` → gauge igual a `Instant.parse(...).getEpochSecond()` calculado en el test), `aFailedRunDoesNotAdvanceTheLastSuccessGauge`, `durationTimerIsTaggedByOutcome`.
- `shared/scheduling/ScheduledJobCoverageTest` (ArchUnit o reflexión sobre el classpath): `everyScheduledMethodAlsoDeclaresASchedulerLock` — escanea clases de `com.red_escuela.backend` con métodos `@Scheduled` y exige `@SchedulerLock`, salvo la lista explícita `RequestRateLimitFilter.sweep` y `LoginRateLimiter.sweep` (barridos por instancia, `@Scheduled` sin lock a propósito). Detecta jobs nuevos que escapen a la métrica.

**5. Verificar.**
```
cd backend && ./mvnw -o test -Dtest='GlobalExceptionHandlerTest,ExceptionHierarchyContractTest,ScheduledJobFailureAspectTest,ScheduledJobCoverageTest,ValueObjectExceptionHttpMappingTest,ManagementRequestLimitsTest,BillingMoneyContractTest' -Dsurefire.failIfNoSpecifiedTests=false -Darchunit.freeze.store.default.allowStoreUpdate=false
```
Manual (perfil local, no obligatorio): `curl -s localhost:8080/actuator/prometheus -u actuator:… | grep -E 'api_errors|scheduled_job'`.

**6. Archivos que toca.** `shared/exception/{ApiErrorCounter(nuevo),GlobalExceptionHandler}`, `config/ObservabilityConfig` o `ApiErrorCounterConfig(nuevo)`, `shared/scheduling/{ScheduledJobRunRecorder(nuevo),ScheduledJobFailureAspect}`, tests listados, `docs/context/overload-protection.md`.

**7. Trampas.**
- `ScheduledJobFailureAspect` tiene `@Order(HIGHEST_PRECEDENCE)` y solo intercepta `@Scheduled` + `@SchedulerLock` (`aScheduledMethodWithoutALockIsLeftUntouched...` lo confirma): no ampliar el pointcut, un bean por instancia se proxearía.
- Un gauge de Micrometer guarda referencia débil: por eso el `AtomicLong` vive en el mapa del recorder.
- El job `EmailDeliveryDispatchJob` y `ScheduledAnnouncementDispatchJob` ya usan `ScheduledJobFailureCounter` a mano para fallos por ítem; no tocarlos.
- `new GlobalExceptionHandler()` en los 6 tests (ver B2); si se pasa a ctor se rompen todos.
- Mantener `@Autowired(required = false)` en método package-private: Spring lo invoca igual.
- Cero comentarios; nombres en inglés.

---

## Paquete C — Fundamentos de error en el front: `ApiError`, mensajes por código, timeouts y `ErrorBoundary` (~70k)

**1. Objetivo / terminado.** Todo error de `apiFetch` es un `ApiError` con `status, code, retryable, requestId, violations`; `describeError(error)` devuelve título/mensaje en castellano por código (con un test que garantiza cobertura del catálogo); cada pedido tiene timeout; un `ErrorBoundary` en la raíz y otro por pantalla (se resetea al navegar) muestran un fallback en vez de pantalla en blanco; los errores no capturados quedan reportados vía un hook.

**2. Prerrequisitos.** Ninguno de backend (el cuerpo ya trae `code/retryable/requestId`). Paquete A solo mejora (expone `Retry-After`). Sin migración.

**3. Pasos.**
- [ ] C1. CREAR `frontend/src/api/apiError.js`
```js
export class ApiError extends Error {
  constructor(message, { status, code = null, retryable = false, requestId = null, violations = [] }) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.code = code;
    this.retryable = retryable;
    this.requestId = requestId;
    this.violations = violations;
  }
}
```
- [ ] C2. MODIFICAR `frontend/src/api/client.js`: `readErrorBody` (:35-42) devuelve además `retryable: body?.retryable === true` y `requestId: body?.requestId ?? null`; el `throw` de :143-149 pasa a `throw new ApiError(messageForStatus(response.status), { status: response.status, ...body })`. Mantener los campos `.status/.code/.violations` (los 35 usos existentes siguen andando). Borrar el comentario viejo de :23-24 no hace falta (es preexistente; no se hace limpieza retroactiva). `export { ApiError } from '@/api/apiError'`.
- [ ] C3. Timeout. En `client.js` `rawFetch` (:60-71) agregar:
```js
const DEFAULT_TIMEOUT_MS = 30000;
...
const timeout = AbortSignal.timeout(options.timeoutMs ?? DEFAULT_TIMEOUT_MS);
const signal = options.signal ? AbortSignal.any([options.signal, timeout]) : timeout;
return fetch(`${API_BASE_URL}${path}`, { ...options, headers, signal });
```
  (`timeoutMs` se saca de `options` antes de pasarlo a `fetch`.) En `retryPolicy.js:runWithRetry` el `catch` ya re-lanza si `signal?.aborted || error.name === 'AbortError'`; un timeout lanza `TimeoutError` (no `AbortError`) y `signal.aborted` del llamador es `false`, por lo que se trata como fallo de red (reintento si es repetible, circuito suma). Subidas multipart: pasar `timeoutMs: 120000` en `useApplicationDocuments`/uploads (buscar con `git grep -n "FormData" frontend/src`) y en `apiFetchBlob`.
- [ ] C4. CREAR `frontend/src/api/describeError.js`
```js
import { CircuitOpenError, NetworkError, RateLimitedError } from '@/api/client';

export const ERROR_MESSAGES = {
  VALIDATION_FAILED: 'Revisá los datos ingresados.',
  MALFORMED_REQUEST_BODY: 'No pudimos procesar lo que enviaste. Recargá e intentá de nuevo.',
  INVALID_PARAMETER_TYPE: 'El enlace o el dato indicado no es válido.',
  MAX_UPLOAD_SIZE_EXCEEDED: 'El archivo supera el tamaño permitido.',
  TOKEN_EXPIRED: 'Tu sesión venció. Ingresá de nuevo.',
  UNAUTHENTICATED: 'Tenés que iniciar sesión para continuar.',
  FORBIDDEN: 'No tenés permiso para hacer esto.',
  CONCURRENT_MODIFICATION: 'Otra persona modificó este registro. Recargá y volvé a intentar.',
  DATA_INTEGRITY_VIOLATION: 'La operación choca con datos existentes.',
  ILLEGAL_STATE: 'La operación no es posible en el estado actual.',
  ILLEGAL_ARGUMENT: 'Algún dato no es válido.',
  INTERNAL_ERROR: 'Tuvimos un problema de nuestro lado. Probá de nuevo en unos minutos.',
  REQUEST_RATE_LIMIT_EXCEEDED: 'Demasiados pedidos seguidos. Esperá unos segundos.',
  EXTERNAL_SERVICE_UNAVAILABLE: 'Un servicio externo no está disponible. Probá en unos minutos.',
  MERCADO_PAGO_GATEWAY: 'Mercado Pago no respondió. Probá en unos minutos.',
  GOOGLE_SERVICE_UNAVAILABLE: 'Google no está disponible ahora. Probá más tarde.',
};

export function describeError(error, { fallback = 'Ocurrió un error inesperado. Probá de nuevo.' } = {}) {
  if (error instanceof NetworkError) return { kind: 'network', message: error.message, retryable: true, requestId: null };
  if (error instanceof CircuitOpenError) return { kind: 'circuit', message: error.message, retryable: true, requestId: null };
  if (error instanceof RateLimitedError) return { kind: 'rate-limit', message: error.message, retryable: true, requestId: null };
  const code = error?.code ?? null;
  return {
    kind: kindOf(error?.status),
    message: (code && ERROR_MESSAGES[code]) || (error?.message ?? fallback),
    retryable: error?.retryable === true,
    requestId: error?.requestId ?? null,
  };
}

function kindOf(status) {
  if (status === 401) return 'auth';
  if (status === 403) return 'forbidden';
  if (status === 404) return 'not-found';
  if (status === 409) return 'conflict';
  if (status >= 500) return 'server';
  if (status >= 400) return 'validation';
  return 'unknown';
}
```
  Los mensajes de dominio (`ACTIVE_TERM_ALREADY_EXISTS`, etc.) NO se enumeran acá: siguen en cada feature; `describeError` cae a `error.message` (mensaje por status de `client.js`). Prioridad: mensaje por código de la feature > `describeError`.
- [ ] C5. CREAR `frontend/src/lib/reportClientError.js`
```js
let reporter = (payload) => console.error('client_error', payload);

export function setClientErrorReporter(next) {
  reporter = next;
}

export function reportClientError(error, context = {}) {
  try {
    reporter({ name: error?.name, message: error?.message, stack: error?.stack, requestId: error?.requestId ?? null, ...context });
  } catch {
    return;
  }
}
```
- [ ] C6. CREAR `frontend/src/components/ErrorBoundary.jsx` (clase; React 19 sigue necesitando clase para `getDerivedStateFromError`)
```jsx
import { Component } from 'react';
import { reportClientError } from '@/lib/reportClientError';

export class ErrorBoundary extends Component {
  state = { error: null };

  static getDerivedStateFromError(error) {
    return { error };
  }

  componentDidCatch(error, info) {
    reportClientError(error, { componentStack: info.componentStack, scope: this.props.scope });
  }

  componentDidUpdate(previous) {
    if (this.state.error && previous.resetKey !== this.props.resetKey) this.setState({ error: null });
  }

  render() {
    if (!this.state.error) return this.props.children;
    return this.props.fallback({ error: this.state.error, reset: () => this.setState({ error: null }) });
  }
}
```
  CREAR `frontend/src/components/ErrorFallback.jsx`: `export function ErrorFallback({ reset, fullScreen = false })` usando `GlassCard` + `EmptyState` (`title="Algo salió mal"`, `description="Tuvimos un problema al mostrar esta pantalla. Podés reintentar o volver al inicio."`, `action` con dos `Button`: `Reintentar` (`onClick={reset}`) y `Volver al inicio` (`asChild` `<a href="/">`: enlace plano, no `Link`, para que funcione aunque el router haya fallado). Sin texto técnico. Usar `npx shadcn add` solo si faltara un `ui/` (no falta).
- [ ] C7. MODIFICAR `frontend/src/App.jsx`: envolver `<QueryClientProvider>…</QueryClientProvider>` (dentro de `ThemeProvider`) con `<ErrorBoundary scope="root" fallback={(props) => <ErrorFallback {...props} fullScreen />}>`.
- [ ] C8. MODIFICAR `frontend/src/layouts/RoleShell.jsx`: envolver `{element}` (:~78) con `<ErrorBoundary scope="screen" resetKey={location.pathname} fallback={(props) => <ErrorFallback {...props} />}>` (sigue dentro del `motion.div`).
- [ ] C9. MODIFICAR `frontend/src/main.jsx`: antes de `createRoot`: `window.addEventListener('unhandledrejection', (event) => reportClientError(event.reason, { scope: 'unhandledrejection' }));`
- [ ] C10. MODIFICAR `docs/context/frontend.md` (sección "Manejo de errores", :186-195): quitar "(pendiente de agregar" y los párrafos que dicen que el backend no manda body; documentar `ApiError`, `describeError`, `ErrorBoundary`, `reportClientError` y la regla "mutaciones: `toast.error(describeError(err).message)`".

**4. Tests (Vitest + RTL + MSW, `frontend/src/test/setup.js` ya instala MSW).**
- `api/client.apiError.test.jsx`: `apiFetchRejectsWithAnApiErrorCarryingCodeRetryableAndRequestId` (MSW 409 `errorBody('CONCURRENT_MODIFICATION', {requestId:'req-9'})` de `test/fixtures/errors.js`; assert `instanceof ApiError`, `.code`, `.requestId === 'req-9'`, `.retryable === false`); `apiFetchAbortsARequestThatExceedsTheTimeout` (`apiFetch('/x', { timeoutMs: 20 })` con handler `delay('infinite')` → rechaza con `NetworkError` y `setRetrySleep` no espera).
- `api/describeError.test.js`: `mapsEveryTransversalCodeOfTheBackendCatalog` (lee `../../../docs/api/error-catalog.md` con `node:fs`, extrae códigos de la tabla "Errores transversales" y exige `ERROR_MESSAGES[code]` para todos; fuerza actualizar el front al sumar un transversal), `networkErrorIsRetryableWithoutRequestId`, `unknownCodeFallsBackToTheStatusMessage`, `serverErrorKindIsServer`.
- `components/ErrorBoundary.test.jsx`: `rendersTheFallbackWhenAChildThrows` (hijo que lanza; silenciar `console.error` con `vi.spyOn`), `resetsWhenTheResetKeyChanges` (rerender con otro `resetKey` y hijo sano), `reportsTheErrorToTheClientReporter` (`setClientErrorReporter(vi.fn())`).
- `layouts/RoleShell.errorBoundary.test.jsx`: una ruta hija que lanza → se ve "Algo salió mal" y el Sidebar sigue montado; navegar a otra ruta limpia el fallback.

**5. Verificar.**
```
cd frontend && npx vitest run src/api src/components/ErrorBoundary.test.jsx src/layouts
cd frontend && npm run lint && npm run build
cd frontend && npx vitest run --shard=1/2   # y 2/2, como el CI
```

**6. Archivos que toca.** `frontend/src/api/{apiError.js,describeError.js}(nuevos)`, `api/client.js`, `api/retryPolicy.js` (solo si el test de timeout exige ajustar el `catch`), `lib/reportClientError.js(nuevo)`, `components/{ErrorBoundary,ErrorFallback}.jsx(nuevos)`, `App.jsx`, `main.jsx`, `layouts/RoleShell.jsx`, uploads con `timeoutMs`, `docs/context/frontend.md`.

**7. Trampas.**
- `AbortSignal.any` y `AbortSignal.timeout` existen en Node 20+/jsdom del repo; verificar con `node -v` y, si el entorno de Vitest no los trae, polyfill en `src/test/setup.js`.
- `setup.js` hace `setCircuitOptions({ threshold: Infinity })` y `setRetrySleep(() => Promise.resolve())`: los tests de timeout no esperan de verdad.
- MSW `onUnhandledRequest: 'error'` y `contracts/openapi.json`: los mocks de error deben respetar el contrato (`afterEach` lanza si hay desvíos); usar `errorBody(...)` de `test/fixtures/errors.js`.
- Un `ErrorBoundary` no atrapa errores en handlers de eventos ni async: por eso `unhandledrejection` y el toast en mutaciones.
- `RoleShell` anima con `AnimatePresence mode="popLayout"` y `key={location.pathname}`: poner el boundary DENTRO del `motion.div` para no romper la animación de salida.
- Textos en castellano (rioplatense, voseo), sin emojis nuevos; código y nombres en inglés; cero comentarios (no copiar el estilo de comentarios largos de `RoleShell`/`client.js`).
- No cambiar `loginErrors.js`: tiene sus propios mensajes por contexto (login) y sus tests.

---

## Paquete D — Estados degradados: conexión, circuito y errores de consulta (~55k)

**1. Objetivo / terminado.** Si el navegador está offline o el circuito del front está abierto, una franja arriba del contenido lo dice (con segundos restantes) y desaparece al recuperarse; las queries que fallaron se refrescan una sola vez al volver; hay un componente único `QueryErrorState` (mensaje por `describeError`, botón Reintentar, código de referencia) usado por `UnavailableRequestState` y listo para el resto.

**2. Prerrequisitos.** Paquete C mergeado (`describeError`, `ApiError`). Sin migración.

**3. Pasos.**
- [ ] D1. MODIFICAR `frontend/src/api/retryPolicy.js:createCircuitBreaker` para aceptar `onChange` y avisar al abrir/cerrar:
```js
export function createCircuitBreaker({ threshold = CIRCUIT_FAILURE_THRESHOLD, openMs = CIRCUIT_OPEN_MS, now = Date.now, onChange = () => {} } = {}) {
```
  llamar `onChange({ open: true, until: openUntil })` en `recordFailure` cuando cruza el umbral y `onChange({ open: false, until: 0 })` en `recordSuccess` si estaba abierto o con fallas acumuladas.
- [ ] D2. CREAR `frontend/src/api/connectivity.js`
```js
let snapshot = { online: typeof navigator === 'undefined' ? true : navigator.onLine, circuitUntil: 0 };
const listeners = new Set();

function publish(patch) {
  snapshot = { ...snapshot, ...patch };
  listeners.forEach((listener) => listener());
}

export function subscribeConnectivity(listener) {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function getConnectivitySnapshot() {
  return snapshot;
}

export function setCircuitState({ open, until }) {
  publish({ circuitUntil: open ? until : 0 });
}

export function setOnline(online) {
  publish({ online });
}

export function resetConnectivity() {
  snapshot = { online: true, circuitUntil: 0 };
  listeners.forEach((listener) => listener());
}
```
  En `client.js:circuitForHost` pasar `onChange: setCircuitState` a `createCircuitBreaker({ ...circuitOptions, onChange: setCircuitState })`. En `test/setup.js` `afterEach` llamar `resetConnectivity()`.
- [ ] D3. CREAR `frontend/src/hooks/useConnectivity.js`: `useSyncExternalStore(subscribeConnectivity, getConnectivitySnapshot)`, más un `useEffect` único (en el provider de D5) que escucha `window` `online`/`offline` y llama `setOnline`. Devuelve `{ online, circuitOpen, secondsLeft }` (con un `setInterval` de 1 s solo mientras `circuitUntil > Date.now()`).
- [ ] D4. CREAR `frontend/src/components/ConnectivityBanner.jsx`: `role="status"`, `aria-live="polite"`; offline → "Sin conexión. Los cambios no se guardan hasta que vuelva."; circuito → `` `El servicio no responde. Reintentamos en ${secondsLeft} s.` ``; sin nada → `null`. Estilo: franja plana (dirección B de la Épica 26: tokens de `index.css`, sin vidrio); mirar `PendingAuthorizationBanner.jsx`/`RunSupervisionBanner.jsx` como referencia de banners existentes y reutilizar su estructura. Tooltip/explicación larga: no (UI con poco texto).
- [ ] D5. MODIFICAR `frontend/src/layouts/RoleShell.jsx`: `<ConnectivityBanner />` justo antes del `Breadcrumb` dentro de `<main>`; también en `AutoservicioLayout.jsx` y `PublicLayout.jsx` si no usan `RoleShell` (verificar con `git grep -L RoleShell frontend/src/layouts`). CREAR `frontend/src/hooks/useRecoverFailedQueries.js` y llamarlo en `AppRouter`/`App`:
```js
export function useRecoverFailedQueries() {
  const queryClient = useQueryClient();
  const { online, circuitOpen } = useConnectivity();
  const previous = useRef({ online, circuitOpen });
  useEffect(() => {
    const recovered = (!previous.current.online && online) || (previous.current.circuitOpen && !circuitOpen);
    previous.current = { online, circuitOpen };
    if (recovered) queryClient.invalidateQueries({ predicate: (query) => query.state.status === 'error' });
  }, [online, circuitOpen, queryClient]);
}
```
  El listener de `online/offline` se registra en este mismo hook (un solo lugar).
- [ ] D6. CREAR `frontend/src/components/QueryErrorState.jsx`:
```jsx
export function QueryErrorState({ error, onRetry, className }) {
  const described = describeError(error);
  return (
    <EmptyState
      className={className}
      title={described.kind === 'not-found' ? 'No encontramos lo que buscabas' : 'No pudimos cargar esta información'}
      description={described.message}
      action={
        <div className="flex flex-col items-center gap-2">
          {described.kind !== 'not-found' && onRetry && <Button variant="outline" onClick={onRetry}>Reintentar</Button>}
          {described.requestId && <span className="text-xs text-ink-faint">Código de referencia: {described.requestId}</span>}
        </div>
      }
    />
  );
}
```
  Los tokens `text-ink-faint`/`EmptyState`/`Button` salen de `components/EmptyState.jsx` y `ui/button.jsx`.
- [ ] D7. MODIFICAR `frontend/src/components/director/UnavailableRequestState.jsx`: reemplazar el `EmptyState` interno por `QueryErrorState` pasando `error`; mantener el botón "Volver a {backLabel}" y la prop `onRetry` opcional. No migrar las otras 84 pantallas con `isError` en este paquete: regla para Épica 28 — al tocar una pantalla, reemplazar el texto inline por `<QueryErrorState error={query.error} onRetry={query.refetch} />` (sembrar en `docs/context/frontend.md`).

**4. Tests.**
- `api/connectivity.test.js`: `publishesCircuitOpenAndClosedToSubscribers`; `circuitBreakerNotifiesOnChangeWhenItOpensAndWhenItRecovers` (en `retryPolicy.test.js`, reloj inyectado).
- `components/ConnectivityBanner.test.jsx`: `showsTheOfflineMessageWhenTheBrowserGoesOffline` (`window.dispatchEvent(new Event('offline'))` con el hook montado), `showsTheRemainingSecondsWhileTheCircuitIsOpen` (`vi.useFakeTimers`), `rendersNothingWhenEverythingIsFine`.
- `hooks/useRecoverFailedQueries.test.jsx`: `refetchesOnlyFailedQueriesWhenTheConnectionReturns` (dos queries: una `error`, una `success`; solo la fallida se vuelve a pedir; un único pedido por query).
- `components/QueryErrorState.test.jsx`: `showsTheReferenceCodeAndRetryButtonForAServerError` (click llama `onRetry`), `hidesRetryForANotFoundError`, `showsTheNetworkMessageForANetworkError`.
- `components/director/UnavailableRequestState.test.jsx` (si existe un test previo, ajustarlo; si no, crear): conserva el enlace de vuelta.

**5. Verificar.**
```
cd frontend && npx vitest run src/api/connectivity.test.js src/api/retryPolicy.test.js src/components src/hooks src/layouts
cd frontend && npm run lint && npm run build
```
Visual (no se pudo ejecutar acá): `preview_start` del front con `VITE_API_BASE_URL` apuntando a un puerto muerto → debe verse la franja y, tras 5 fallos, el aviso de circuito. Si el implementador no puede correr la UI, lo declara en el PR.

**6. Archivos que toca.** `frontend/src/api/{retryPolicy.js,client.js,connectivity.js(nuevo)}`, `hooks/{useConnectivity.js,useRecoverFailedQueries.js}(nuevos)`, `components/{ConnectivityBanner,QueryErrorState}.jsx(nuevos)`, `components/director/UnavailableRequestState.jsx`, `layouts/{RoleShell,AutoservicioLayout,PublicLayout}.jsx`, `App.jsx` o `routes/AppRouter.jsx`, `test/setup.js`, `docs/context/frontend.md`.

**7. Trampas.**
- Diseño: la regla del repo exige pasar por el agente `ux-advisor` antes de codificar pantallas nuevas; el banner y `QueryErrorState` son componentes de chrome nuevos → mostrar un mockup (Artifact, skill `vidrio-liquido-mockup`) y pedir aprobación antes del paso D4/D6. Es una dependencia previa del paquete.
- `useSyncExternalStore` exige que `getConnectivitySnapshot` devuelva la MISMA referencia mientras no cambie (por eso se reasigna `snapshot` solo en `publish`).
- `setup.js` ya silencia el circuito con `threshold: Infinity`: el test del banner debe usar `setCircuitOptions({ threshold: 1, openMs: 5000 })` en su propio `beforeEach`, y `resetCircuits()` lo limpia el `afterEach` global.
- `invalidateQueries` con `predicate` sobre `status === 'error'` evita la avalancha que provocó el bucle de 481 pedidos; no usar `invalidateQueries()` a secas.
- Tailwind v4 + tokens de la dirección B: no inventar colores; mirar los banners existentes.
- Español rioplatense; identificadores en inglés; cero comentarios.

---

## Preguntas abiertas (con recomendación)

| # | Pregunta | Recomendación |
|---|---|---|
| 1 | `resilience.default.enabled=false` por defecto (`application.properties:190`). ¿Prenderlo en producción? | Sí: `RESILIENCE_ENABLED=true` en el despliegue (documentado en A6); en dev/test queda apagado para no ensuciar tests |
| 2 | Google caído hoy produce 401 `INVALID_GOOGLE_TOKEN`; A5 lo cambia a 502 `GOOGLE_SERVICE_UNAVAILABLE` | Aprobar: el front (`loginErrors.js:isGoogleUnavailable`) ya espera 502/503 |
| 3 | ¿Toast global de errores de mutación vía `MutationCache.onError`? | No: cada pantalla ya hace `toast.error`; dar `describeError` y dejar la decisión por pantalla (evita toasts dobles) |
| 4 | Reporte de errores del front al servidor | Esperar Sentry (Épica 17, Fase 6); `setClientErrorReporter` (C5) es el punto de enganche, sin endpoint nuevo |
| 5 | Página 404 propia para rutas desconocidas (hoy `AppRouter.jsx` redirige `*` a `/`) | Fuera de este alcance; proponerla en Épica 28 |
| 6 | Alertas Grafana sobre `scheduled.job.last.success…` y `api.errors` | Sí, en Épica 17 Fase 3, reutilizando las métricas del Paquete B |
| 7 | Reintentos de React Query (`retry:false`, `queryClient.js`) | Mantener: el reintento vive en `client.js`; sumar otro duplicaría intentos (3x3) |
| 8 | Bulkhead (límite de concurrencia por dependencia) | No agregar ahora: los timeouts de MP (3s/3s/10s) y el pool Hikari ya acotan; reevaluar con la medición de carga (`load/`) |

## Orden y presupuesto

A (~60k) y C (~70k) en paralelo → B (~45k) → D (~55k, tras aprobación de `ux-advisor`). Cada paquete ≤100k; un PR por paquete contra `develop` con CI local previo.
