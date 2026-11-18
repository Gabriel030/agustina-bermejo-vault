# Propuestas CI GitHub (23-oct-2026)

Origen: pedido de Gabriel (CI de PR ≤5 min de punta a punta, PRs que no tarden horas). Investigación de solo lectura sobre `origin/develop`; datos de `gh run view --json jobs` de 11 corridas de PR exitosas del 22-oct (15:00-17:30 UTC) más los logs de un shard. Complementa [[Plan de reducción del tiempo de CI (22-oct)]]; no repropone lo descartado.

## 1. Medición

### Corridas de PR limpias (sin rerun): 11 corridas
Tiempo de pared (primer job que arranca → último que termina): **198-250 s, media ~225 s (3,75 min)**. El objetivo de ≤5 min ya se cumple cuando la corrida sale a la primera. La espera de runner es de 11-16 s (siempre ~12 s entre crear la corrida y arrancar los jobs), sin colas por el tope de 20 jobs en estas corridas.

### Camino crítico (corrida típica, shard más lento)
| Tramo | Segundos | Nota |
|---|---|---|
| `changes` (checkout fetch-depth 0 + detect-changes) | ~10 | todos los demás esperan a este job |
| arranque de runner de los shards | ~3-5 | |
| setup del shard (checkout 2, baseline 11, JDK ~3, caché Maven 4) | ~20 | la descarga del baseline son 11 s ×6 shards |
| compilación main (2422 fuentes) + test (687) | **38** (18+20) | repetida en cada uno de los 6 shards |
| tests (surefire, 2 forks) | ~100-110 | |
| **cuelgue de salida del fork** | **30** | ver P1 |
| `test-report` (checkout fetch-depth 0, unittest, download, agregar, comentar) + gate `backend` | 13-26 (media 17) + ~5 | serial después del último shard |

Shards de las 11 corridas: máximo medio 190 s, media del shard 158 s: **el desbalance (máx − media) es 33 s**. Rango de un mismo shard entre corridas: 115-181 s (ruido de runner + desbalance). El shard 1 es el más lento a menudo (contiene `KarateSuiteTest` 43 s, `CertificateServiceTest` 26 s, `OpenApiSnapshotTest` 19 s, `ModularityTest` ~17-20 s).

### Lo que NO está en el camino crítico
- Frontend: `frontend-tests` 65-84 s, `frontend-checks` 28-47 s (npm ci 5-7 s, lint 3 s, build 13 s); termina a ~90 s. Solo es crítico en PRs de solo frontend (~95 s de pared).
- PIT (`mutation`): 70-99 s con historial incremental (PIT en sí 54-63 s); termina a ~105 s.
- `backend-contract`: 6-10 s.
- Push a develop: 36-85 s cuando se reutiliza el árbol del PR, 211-313 s cuando corre (ya sin PIT en frío en el mismo workflow).

### Por qué un PR tarda más de 5 min o «horas»
1. **Fallos y reruns**: 12 de 61 corridas de PR (20 %) terminaron en `failure`; 10 de las últimas 12 fallaron en `Compile and run the shard` (fallo real de test: `BillingDecisionCoverageTest`, `ModularityTest`, un IT flaky con `ConditionTimeout` en `LateFeePaymentDateRecoveryIT`) y 3 en `Enforce the time budget`/contract. Un rerun manual tarda en empezar: ej. corrida 39814812048 (adm-expiry) tuvo un rerun lanzado 18 min después, 39795139827 22 min después; el CI del rerun fueron 4 min, el resto fue latencia humana/orquestador.
2. **Fallar rápido no existe**: con `fail-fast: false` y sin `skipAfterFailureCount`, un test roto a los ~60 s (BillingDecisionCoverageTest falló en el segundo 60 del shard) igual deja correr el shard completo (~190 s) y los otros 5.
3. **Latencia de merge**: de los últimos 12 PR mergeados, abrir → mergear va de 5 a 75 min (mediana ~35 min) con un CI de ~4 min. `develop` no tiene protección de rama, `allow_auto_merge=false`. Es latencia de revisión/orquestación, no de CI.

## 2. Tiempo muerto
- **30 s de cuelgue de salida en cada shard** (ver P1): 30 s de 190, el 16 % del job, sin ejecutar nada.
- Compilación ×6: 38 s por shard = 228 s de cómputo, pero **no se puede reducir el pared compilando una vez**: un job de compilación (38 s + subir/bajar `target/classes` ≥10 s) serializa antes de los shards. Neto ≈ 0. Se confirma el descarte del 22-oct con el dato de pasos.
- Descarga del baseline: 11 s ×6 shards, en serie antes de compilar.
- `test-report` serial: 13-26 s + `backend` 3 s + ~2 s de cola de runner, con `fetch-depth: 0` (2-4 s) y comentario de PR (9 s en la corrida con más cola) dentro del camino crítico.
- npm ci: 5-7 s con caché; no hay problema. Caché Maven: pega siempre (restore 4 s).
- Docker pull de Postgres: en background, el contenedor arranca en ~2,2 s: sin problema.
- 1.er arranque de contexto Spring: ~15 s por fork (CertificateServiceTest 15,5 s, OpenApiSnapshotTest 14,8 s, en paralelo).

## 3. Propuestas priorizadas

| # | Propuesta | Ahorro estimado | Esfuerzo | Riesgo |
|---|---|---|---|---|
| P1 | Acortar el cuelgue de salida del fork | **−30 s** pared (todas las corridas) | XS (1 línea de pom) | Bajo |
| P2 | Reintento automático de tests flaky + cortar el shard al primer fallo | −3 a −4 min por cada rerun evitado (20 % de las corridas); −100 s en corridas rojas | XS | Bajo-medio |
| P3 | Balance de shards real: dividir `KarateSuiteTest`, agrupar por contexto | −15 a −25 s | M | Bajo |
| P4 | Sacar `test-report` y el comentario del camino crítico | −10 a −15 s | S | Bajo |
| P5 | Auto-merge con ruleset (checks requeridos `backend` y `frontend`) | mediana abrir→merge de ~35 min a ~5 min en PRs sin revisión | S (config del repo, la hace Gabriel) | Medio (política) |
| P6 | Baseline descargado una vez / en paralelo a la compilación | −7 a −11 s | S | Bajo |
| P7 | Job «fast feedback» (compilar + tests sin Spring, <70 s) | −120 s solo en corridas rojas, nada en verdes | M | Bajo |

Ahorro combinado P1+P3+P4+P6 en corrida verde: **~65-80 s → ~150-160 s de pared (2,5-2,7 min)**.

### P1. El cuelgue de salida de 30 s (dato nuevo, no estaba en el plan del 22-oct)
Evidencia (job `backend-tests (1)`, run 39823039554): último test termina a 17:32:02,75 (`KarateSuiteTest`), luego `SpringApplicationShutdownHook … HikariPool-2 - Failed to validate connection` y recién a 17:32:32,76 aparece `[ERROR] Surefire is going to kill self fork JVM. The exit has elapsed 30 seconds after System.exit(0)`; BUILD SUCCESS a las 17:32:32,81. Se repite en los 6 shards de esa corrida (5 shards con los dos forks, el shard 1 con uno) y también en corridas rojas (39823228994, 39779648679). 30 s es el valor por defecto de `forkedProcessExitTimeoutInSeconds`.
- Causa probable (hipótesis, no verificada): el shutdown hook de Spring cierra el pool Hikari contra un contenedor Postgres que el cierre de Testcontainers ya detuvo (`TESTCONTAINERS_RYUK_DISABLED=true`), y la validación de conexiones se queda esperando.
- Cambio: en `backend/pom.xml`, plugin surefire, `<forkedProcessExitTimeoutInSeconds>3</forkedProcessExitTimeoutInSeconds>`. Causa raíz opcional: cerrar los contextos/pools antes de parar los contenedores (hook de JUnit `@AfterAll` global o `spring.datasource.hikari.connection-timeout` / `validation-timeout` más bajos en test).
- Verificar: un PR de prueba y comparar `Total time` del step; los reportes XML ya están escritos cuando se mata la JVM (no hay Jacoco en el pom), pero comprobar que la cantidad de tests por shard no cambia. Riesgo: si el fork aún está escribiendo algo al salir lo cortaría; subir a 5 s si pasa.

### P2. Reintentos de flaky y corte temprano
- `-Dsurefire.rerunFailingTestsCount=1` marca el test como «flaky» sin fallar el job; un IT con `ConditionTimeout` (visto en `LateFeePaymentDateRecoveryIT`, run 39779648679) cuesta +25 s en vez de un rerun completo del job (+3-4 min más la latencia de que alguien lo lance). Contra: puede esconder flakes; mitigar publicando la lista de flaky en el resumen del job.
- `-Dsurefire.skipAfterFailureCount=1` en PR: el shard se corta al primer fallo; el feedback pasa de ~190 s a ~70-110 s. Combinado con `fail-fast: true` en la matriz de backend-tests (cancela los otros 5 shards): también ahorra cómputo. Contra: se pierde ver todos los fallos en una pasada; usarlo solo en PR, no en nightly.

### P3. Balance de shards
- Dato: máx − media = 33 s (media de 11 corridas). Con balance perfecto el máximo bajaría hacia la media, pero parte del 33 s es ruido de runner (mismo shard varía 115-181 s). Estimo −15 a −25 s recuperables.
- Acciones: dividir `KarateSuiteTest` (43 s, 3 features) en una clase por feature para que el repartidor pueda separarlos; agrupar en el mismo shard las clases que comparten contexto Spring para evitar arranques repetidos (cada arranque de contexto frío son 7-15 s); verificar que el repartidor use el reloj por clase del baseline y no la suma de JVMs (ver `test-shards.py`). No agregar shards 7/8: el 50 % del tiempo del shard es fijo (setup 20 + compilación 38 + salida 30).

### P4. Cola del reporte
`test-report` hace `fetch-depth: 0`, self-test de scripts, descarga de 6 artifacts, agregación y comentario de PR, todo antes de que `backend` dé el verde. Dejar en el camino crítico solo la agregación del tope de contextos (lo que puede fallar) y mover el comentario de PR y el self-test (solo si cambió `.github/`) a un job aparte que no esté en `needs` de `backend`. Sin `fetch-depth: 0` (usa `git diff base HEAD`; para eso basta `fetch-depth: 1` más `git fetch` del base). Ahorro: 10-15 s.

### P5. Auto-merge
Hoy los PR esperan a una persona/orquestador, aunque el CI fue de 4 min. Pasos (los hace Gabriel): activar «Allow auto-merge», crear un ruleset sobre `develop` con checks requeridos `backend` y `frontend` (los jobs agregadores que siempre corren) y activar `gh pr merge --auto --squash` en los PR que ya no se revisan (regla del 22-oct para PR de CI). Merge queue no hace falta: los pushes a develop reutilizan el árbol del PR (36-85 s), y el rebase obligatorio («strict») no se recomienda porque dispararía un CI nuevo por cada merge.

### P6. Baseline
El step «Use the averaged timings» dura 11 s en cada shard (descarga `gh run download` de un artifact). Moverlo al job `changes` (que ya tiene el `baseline_run`) y pasar el archivo como output de ≤1 KB, o descargarlo en background mientras se compila. Ahorro 7-11 s.

### P7. Fast feedback
Un job con compilación (38 s) + tests sin contexto Spring (arquitectura, Modulith, BillingDecisionCoverage, unitarios) que corra en paralelo a los shards y cancele la corrida si falla. Solo mejora corridas rojas (~20 %); con P2 el beneficio extra es chico. Dejar para después de medir P2.

## 4. Evaluado con datos y descartado o sin efecto
| Idea | Veredicto con dato |
|---|---|
| Compilar una vez y pasar clases | Neto ≈ 0: compilación 38 s en cada shard contra job de compilación 38 s + artifact ≥10 s serial. Sigue descartado. |
| Caché de `target/` por hash de fuentes | Solo pegaría en reruns del mismo commit; el árbol cambia en cada push. Sin valor. |
| mvnd / `-T` / build cache de Maven | Un solo módulo, el CI arranca en frío: `-T` no paraleliza nada; mvnd ahorra ~2-3 s de JVM de Maven por invocación. Sin efecto medible. |
| `fetch-depth` | `changes` tarda 2 s en el checkout completo, `test-report` 2-4 s. Ahorro <5 s total (incluido en P4). |
| `concurrency` con cancel-in-progress | Ya está (PR: `true`, master: `false`). Ninguna corrida limpia vio cola de runner. |
| Frontend: `css:false`, partir tests, cache de node_modules | No está en el camino crítico (termina ~90 s). npm ci son 5-7 s. Solo afectaría a PRs solo-frontend (~95 s). |
| Playwright | No existe en el workflow. |
| Más shards (7-8) | Diminishing: tiempo fijo por shard ~88 s (setup+compilación+salida). |
| Runners más grandes | De pago, solo mencionado. Con 4 vCPU el cuello es compilación + arranque de contextos, y 2 forks ya usan los 4 núcleos. |

## 5. Orden sugerido
1. P1 + P2 (dos líneas de pom/ci.yml) en un PR de CI, medir 3 corridas.
2. P4 + P6 (ci.yml).
3. P3 (partir Karate, revisar el repartidor).
4. P5 (decisión de Gabriel, configuración del repo).
5. P7 solo si después de P2 las corridas rojas siguen siendo >20 %.

## 6. Salvedades
- Muestra: 11 corridas verdes de un solo día, con otros PR concurrentes; la varianza entre runners es de ±30 s por shard.
- La hipótesis de causa raíz de P1 no se verificó localmente; la medida de los 30 s sí está en los logs.
- La corrida 39803535302 muestra jobs terminando a los 220 s pero `updatedAt` 35 min después; no encontré el motivo (no es cola ni rerun: intento 1).
- No se tocó ningún archivo del repo; no hay PR.
