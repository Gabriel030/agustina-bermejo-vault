---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase Q15 — Pruebas de carga y rendimiento (k6 + harness de batch)

Parte de [[Plan de implementación - Pruebas de sistema]]. Dos PRs, un agente por PR:
**Q15a** (seed volumétrico + escenarios HTTP con k6) y **Q15b** (corrida mensual y
pipeline nocturno medidos con un harness JUnit). Verificado en `origin/develop`
`b5ee88e2`.

## Depende de

- **Q15a:** [[Fase Q14 - E2E en navegador con Playwright]] Q14a (reutiliza
  `SystemTestApplication`, el reloj controlable y la API `/test-support`). Ya existen las
  piezas que mide: lock de cuenta corriente (V2-01b, `StudentCurrentAccountService.java:39`),
  métricas por use case (Q7).
- **Q15b:** Q15a + **V2-11a (pipeline nocturno) y V2-11b (emisión día 1 + reintentos)**.
  Medir hoy `MonthlyInstallmentIssuanceJob` sería medir el código que V2-11b reemplaza.
- **Queda sin resolver al terminar:** el dimensionamiento de producción (tamaño de la
  instancia y de Postgres) depende de dónde se despliegue ([[Épica 19 - Venta
  multi-instituto]]); estos umbrales son sobre el entorno de referencia definido abajo.

## Pregunta de riesgo que responde

¿Aguanta el volumen real? Los tests de concurrencia actuales prueban **corrección** con
pocos hilos (que dos pagos simultáneos no dupliquen nada), no **capacidad**: no dicen si
la emisión del día 1 con miles de alumnos termina antes de que ShedLock suelte el lock
(`lockAtMostFor = "PT30M"`, `MonthlyInstallmentIssuanceJob.java:73`), si el pool de
conexiones (Hikari, sin configurar: 10 por defecto) se agota en el pico de inscripción, ni
cuánto espera un pago detrás del `PESSIMISTIC_WRITE` de la cuenta corriente cuando el
alumno, el administrativo y el barrido nocturno tocan la misma cuenta.

## Elección: k6 (y no Gatling)

| Criterio | k6 | Gatling |
|---|---|---|
| Recursos en la máquina de desarrollo (8 hilos, 16 GB, semáforo de 1 CI) donde ya corren backend + Postgres | Binario Go, decenas de MB para cientos de usuarios virtuales | JVM aparte, compite por CPU y memoria con el backend medido |
| Umbrales como gate | `thresholds` declarativos, código de salida ≠ 0 si no se cumplen | Assertions en el DSL, también sirve |
| Lenguaje | JavaScript (el mismo del front y de Playwright) | Java/Kotlin/Scala DSL (el del backend) |
| Integración | Imagen Docker oficial `grafana/k6`, sin tocar el `pom` | Plugin Maven, suma al build |
| Reporte | Resumen JSON/texto; exporta a Prometheus (ya está el stack de Q7/Épica 17) | HTML muy bueno de serie |

**Se elige k6** porque el factor que más pesa en este proyecto es que el generador de
carga **no le robe recursos al backend que mide** en una máquina compartida con agentes y
un semáforo de CI; y porque los umbrales con código de salida encajan directo en un job.
Gatling sería la elección si el equipo prefiriera escribir escenarios en Java; no es el
caso porque los escenarios de batch (Q15b) no son HTTP y van en JUnit de todos modos.

**Los procesos batch no se prueban con k6**: la emisión mensual y el pipeline nocturno no
tienen endpoint HTTP (son `@Scheduled`), así que Q15b los mide con un harness JUnit que
llama al job directamente sobre una base sembrada.

## Contexto verificado

- `MonthlyInstallmentIssuanceJob`: cron `0 0 4 1-5 * *`, `PAGE_SIZE = 200`,
  `ISSUANCE_LAST_DAY = 5`, una transacción `REQUIRES_NEW` por fila
  (`MonthlyInstallmentRowProcessor.java:52,62`), registra `BatchExecutionLog` y los
  contadores `billing_monthly_installments_issued_total` / `_failed_total`.
- Barridos nocturnos con ShedLock: `ActivateDueConfigurationVersionsJob` 00:05,
  `ExpireAuthorizationRequestsJob` 00:15, `InvoiceOverdueSweepService` 03:00,
  `EnrollmentBillingComplianceSweepService` 03:01 (todos `lockAtMostFor = PT30M`).
- Locks pesimistas: `StudentCurrentAccountRepository:26`, `InvoiceRepository:88`,
  `CreditNoteRepository:25`, `ScholarshipRepository:27,31`,
  `PromotionRedemptionRepository:14`, `ProgramYearBillingTemplateRepository:21`, y en
  enrollment/academicstructure para el cupo de comisión.
- Rate limit de login por IP, 10/min: un generador de carga desde una IP lo agota en
  segundos.
- `application.properties` no configura Hikari ni `lock_timeout`.

## Escenarios (spec funcional)

Los volúmenes son **propuestas** hasta que Gabriel confirme el tamaño de un instituto
grande (pregunta abierta 10). Se parametrizan por variable de entorno.

### Q15a — HTTP con k6

**C1. Apertura de inscripción a materias (pico).** 1.000 alumnos con sesión; rampa a 200
usuarios virtuales en 1 min, meseta 5 min. Cada uno: `GET /me/program-enrollments`,
`GET /programs/{id}/subjects`, `GET /subjects/{id}/sections`, `POST
/me/section-enrollments` sobre **20 comisiones con cupo 40** (contención real sobre el
lock de cupo).

**C2. Días 1 a 5: alumnos mirando y pagando.** 2.000 alumnos con facturas del mes; 100
usuarios virtuales 10 min: `/me/program-enrollments/{id}/invoices`,
`/me/enrollment-payment-status`, `/me/invoices/{id}/price-breakdown`, y un 10 % sube
comprobante (`POST /me/invoices/{id}/bank-transfer-receipts`, PDF de 200 KB).

**C3. Misma cuenta corriente bajo contención.** 50 cuentas; por cuenta, 10 operaciones
simultáneas mezclando comprobante aprobado por el administrativo
(`POST /bank-transfer-receipts/{id}/approve`), pago registrado (`POST /payments`) y lectura
del alumno. Mide la espera en el lock, no solo la latencia.

**C4. Staff en hora pico.** 20 administrativos en `/administrativo/facturacion`
(listados de comprobantes y facturas) y 10 docentes con el roster de asistencia
(endpoint que Q2 dejó en ≤ 3 consultas) mientras corre C2.

### Q15b — batch con harness JUnit

**B1. Emisión mensual.** Base con **10.000 inscripciones activas con plan mensual**
(8.000 de carrera, 2.000 de curso), mezcla de becas, promociones y descuentos
representativa. Se fija el reloj en el día 1 y se ejecuta el job de V2-11b.

**B2. Emisión concurrente con uso.** B1 mientras C2 corre contra la misma base (el día 1
a las 4:00 casi no hay usuarios, pero los reintentos de V2-11b pueden caer en horario
diurno).

**B3. Pipeline nocturno.** Con 10.000 cuentas y 30 % de facturas vencidas, corre el
pipeline de V2-11a completo (activación de configuración, vencimientos, mora,
cumplimiento).

**B4. Segunda corrida.** B1 otra vez sobre el mismo mes: idempotencia a escala (0
emitidas nuevas).

## Umbrales de aceptación (propuestos, a confirmar)

| Escenario | Umbral |
|---|---|
| Todos los HTTP | tasa de error (5xx o timeouts) < 0,5 %; 0 deadlocks (delta de `pg_stat_database.deadlocks`) |
| C1 | p95 `POST /me/section-enrollments` < 1 s; **ninguna comisión supera su cupo** (verificación post-corrida por SQL) |
| C2 | p95 lecturas < 500 ms, p99 < 1,5 s; p95 subida de comprobante < 2 s |
| C3 | p95 de espera de lock en la cuenta corriente < 300 ms; saldo final de cada cuenta igual a la suma esperada; `BillingInvariantChecker` sin violaciones |
| C4 | p95 roster < 500 ms con C2 de fondo |
| Pool de conexiones | `hikaricp_connections_pending` p95 = 0 fuera del pico de C1; en C1 < 5 |
| B1 | termina en < 10 min (techo duro 30 min = `lockAtMostFor`); 0 filas fallidas; `BatchExecutionLog` `SUCCESS`; invariantes de billing sin violaciones |
| B2 | B1 sigue < 15 min y C2 no empeora su p95 más de 50 % |
| B3 | pipeline completo < 20 min; sin violaciones |
| B4 | 0 facturas nuevas; < 3 min |

La regla de fondo de los umbrales de tiempo: **el batch tiene que terminar con margen
amplio antes de `lockAtMostFor`**, porque si lo pasa ShedLock libera el lock y con más de
una instancia ([[Fase Q - Paquetes de calidad transversal]], Q10) otra instancia podría
arrancar la misma corrida.

## Patrón de diseño usado

- No aplica un patrón GoF. Los escenarios k6 son **módulos de escenario** (un archivo por
  escenario con `options.scenarios` y `thresholds`) que comparten `lib/auth.js` y
  `lib/data.js`.
- **Object Mother / Test Data Builder** para el seed volumétrico (`VolumeSeed`), mismo
  enfoque que el seed E2E de Q14a pero generando por lotes con `JdbcTemplate.batchUpdate`
  (o `COPY`) para las tablas grandes: sembrar 10.000 alumnos de a un `save()` llevaría
  más que la prueba. Los datos tienen que pasar las mismas Policies que en producción: el
  seed crea configuración y estructura por use cases y solo las filas masivas por lote.

## Diseño técnico

```
perf/
  k6/
    lib/auth.js            (tokens pre-emitidos por /test-support, no /auth/login)
    lib/data.js
    scenarios/c1-section-enrollment-peak.js
    scenarios/c2-payment-days.js
    scenarios/c3-current-account-contention.js
    scenarios/c4-staff-peak.js
backend/src/test/java/.../systemtest/perf/
  VolumeSeed.java
  MonthlyIssuanceLoadTest.java      (@Tag("performance"))
  NightlyPipelineLoadTest.java      (@Tag("performance"))
  PostgresLockStats.java
```

- Sin `README` en `perf/`: la documentación de cómo correrlo va a `docs/context/testing.md`.
- El backend medido es `SystemTestApplication` de Q14a con `POST
  /test-support/seed/volume?students=…` y `GET /test-support/tokens?role=…&count=…`
  (tokens firmados con `JwtService`, para no pasar por el rate limit de login).
- Postgres de Testcontainers con parámetros fijos (`shared_buffers`, `max_connections`)
  documentados como **entorno de referencia**, para que dos corridas sean comparables.
- Surefire excluye `@Tag("performance")` del `verify` normal; se corren con
  `./mvnw test -Dgroups=performance -DexcludedGroups=`.
- Los escenarios k6 corren con `docker run --network host grafana/k6:<versión fijada> run
  /scripts/<escenario>.js` y exportan resumen JSON (`--summary-export`).
- Métricas del lado del servidor: el backend expone `/actuator/prometheus` (Q7); el
  script de corrida lo raspa antes y después y calcula deltas de
  `usecase.duration` por use case (métrica de `UseCaseMetricsAspect`, Q7; en Prometheus `usecase_duration_seconds`) y de `hikaricp_*`. `PostgresLockStats` lee
  `pg_stat_database` y `pg_locks` durante la corrida.

### Cómo corre local

Una corrida ocupa **el turno del semáforo** y la máquina entera: no se corre mientras un
agente tiene CI en curso. Con el semáforo en N > 1, el orquestador lo baja a 1 durante la
corrida (los números con otra CI de fondo no valen).

```bash
SLOT=$(<orquestación>/ci-slot.sh acquire q15)
./mvnw -q spring-boot:test-run &                       (backend/)
curl -X POST "localhost:8080/test-support/seed/volume?students=10000"
docker run --rm --network host -v "$PWD/perf/k6:/scripts" grafana/k6:<versión> run /scripts/scenarios/c2-payment-days.js
./mvnw test -Dgroups=performance -DexcludedGroups=     (Q15b)
<orquestación>/ci-slot.sh release q15
```

### Cómo corre en CI

Workflow `perf.yml` solo con `workflow_dispatch` (parámetro: escenario y volumen),
**no** en PRs ni nocturno: el runner estándar de GitHub (2 vCPU compartidas) da números
ruidosos que harían saltar los umbrales sin causa. En CI sirve como "no se rompió el
arnés" con volumen chico; **los umbrales se validan en el entorno de referencia local**
(pregunta abierta 11 sobre si conviene un runner dedicado). Estimado: ~25 min por
corrida completa.

## Observabilidad

Es el paquete que más usa la observabilidad existente: métricas de duración por use case
(Q7), `hikaricp_*`, `billing_monthly_installments_*`, `BatchExecutionLog`. Agrega:
reporte de corrida en Obsidian (`Carga - <fecha>.md` en esta carpeta) con volumen,
entorno, resultado por umbral y comparación con la corrida anterior.

## Migración

No aplica. Si una corrida muestra que falta un índice, el índice es un hallazgo para otro
PR (con su número de migración verificado contra `origin/develop` y `origin/master`).

## Tests

Q15a: los cuatro escenarios con sus `thresholds`; `sectionCapacityNeverExceededAfterPeak`
(verificación SQL post-C1); `currentAccountBalancesMatchAfterContention` (post-C3).

Q15b: `monthlyIssuanceOfTenThousandEnrollmentsFinishesWithinTenMinutes`,
`monthlyIssuanceUnderConcurrentLoadKeepsInvariants`,
`nightlyPipelineFinishesWithinTwentyMinutes`, `secondIssuanceRunIsIdempotentAtScale`.

## Criterio: cuándo un PR tiene que correr o agregar carga

- Toca un job batch (emisión, barridos, pipeline nocturno), su paginación o su manejo de
  transacciones: corre B1/B3 local y pega el resultado en el PR.
- Agrega o cambia un `@Lock`/`PESSIMISTIC_WRITE`, o el orden en que se toman locks: corre
  C3.
- Cambia una consulta de un endpoint de C1, C2 o C4, o borra un índice: corre ese
  escenario.
- Agrega un endpoint que va a estar en un pico (inscripción, pagos): agrega su paso al
  escenario correspondiente.
- Los demás PRs no corren carga.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Números no comparables entre corridas | Entorno de referencia fijo, semáforo en 1 durante la corrida, reporte con versión y parámetros |
| El seed volumétrico tarda más que la prueba | Inserción por lotes; snapshot de la base sembrada reutilizable (volumen de Docker) entre escenarios de una misma sesión |
| El generador satura la máquina antes que el backend | k6 en Docker con límite de CPU; vigilar CPU del contenedor de k6 en el reporte |
| Rate limit de login | Tokens pre-emitidos por `/test-support/tokens` |
| Umbrales inventados | Marcados como propuesta; pregunta abierta 10 y 12 antes de convertirlos en gate |
| La máquina queda sin recursos para los agentes | Corridas solo con el pool de agentes en pausa, coordinado con el orquestador |
| Q15b medido sobre código que cambia | Arranca recién con V2-11a y V2-11b mergeados |

## Verificación

- [ ] Q15a: los 4 escenarios corren local con volumen por defecto; reporte en Obsidian con cada umbral.
- [ ] Q15a: `./mvnw clean verify` en verde y sin los tests `performance` (no alargan el CI).
- [ ] Q15a: `perf.yml` con `workflow_dispatch` y volumen chico en verde.
- [ ] Q15b: B1 a B4 local con 10.000 inscripciones; resultados contra umbrales en el reporte.
- [ ] `testing.md`: fila "Gatling o k6" pasa a "k6 — En uso" con la justificación corta.

**Estimado:** Q15a ~250k, Q15b ~250k tokens.

> [!warning] Cambio 8-oct-2026 (Gabriel)
> Por el tope de ~1000 min/mes de GitHub Actions, esta prueba corre **solo en local** (`scripts/system-tests.sh`, con el semáforo), nunca en Actions: ni nocturno, ni por etiqueta, ni `workflow_dispatch`. Donde este documento diga "nocturno" o "workflow", leer "corrida local obligatoria según el criterio de `docs/context/testing.md` y antes de cada release". Ver [[Plan de implementación - Pruebas de sistema]].
