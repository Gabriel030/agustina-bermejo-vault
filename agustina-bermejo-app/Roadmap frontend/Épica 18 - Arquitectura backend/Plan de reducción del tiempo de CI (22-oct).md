# Plan de reducción del tiempo de CI (22-oct-2026)

Origen: pedido de Gabriel («quiero 4 agentes con propuestas para disminuir drásticamente esos minutos»). Cinco informes de solo lectura (A PIT, B ejecución interna, C pipeline, D suite, general). Datos de 43 corridas (21-22 oct). El repo es PÚBLICO: los runners estándar no cobran minutos (4 vCPU); el costo real es espera y el tope de 20 jobs concurrentes del plan Free.

## Situación medida
| | PR | Push a develop |
|---|---|---|
| Wall medio | 295 s (213-476) | 1073 s (813-1349) + cola de 0 a 17 min por `concurrency` |
| Cómputo | 18,2 min | 37,7 min |
| Camino crítico | shard más lento (~200 s) | PIT en frío 1059 s |
| Rojos | — | 4 de 10 por «Enforce the time budget of the shard», ningún test |

Causas: (1) PIT en frío siempre en develop (`ci.yml:190`); (2) frontend completo en cada push (14 de 14, solo 1 tocó frontend); (3) `cancel-in-progress:false` en push: cada merge espera al anterior; (4) el presupuesto de shard suma tiempos de las 2 JVM (`test-budget.py:89`), no reloj: falsos rojos, y si falla en develop no se publica el baseline (círculo vicioso); (5) el push repite lo que ya pasó en el PR (mismo árbol en 12 de 12 merges); (6) warm-up de Postgres/Flyway en la JVM de Maven (~11 s/shard, bug); (7) 19 tests de migración con un Postgres por método (173 s); (8) 24 contextos Spring (38 arranques, ~267 s); (9) mora: `BillingInvariantChecker` (hipótesis ~1 s por test); (10) `ModuleDocumentationTest` 55-67 s en cada push.

## Hoja de ruta
**Ola 1 (CI, bajo riesgo, mayor efecto sobre el push)**
1. PIT incremental también en push a develop (`ci.yml:190,197`) + workflow nocturno `mutation-full` en frío (`schedule` solo corre desde master: se dispara a mano hasta el próximo release) + `concurrency` propia de PIT.
2. Presupuesto sin falsos rojos: en push el tope de shard pasa a advertencia (`continue-on-error` en push) y el baseline siempre se publica; el tope por clase sigue bloqueando; si se mantiene tope de shard, medir reloj (`SHARD_END-SHARD_START`), no suma de JVMs. Reemplaza la subida a 300 s de #268.
3. Detección de cambios también en push (diff contra el último push verde de develop): salta frontend/backend/PIT cuando no hay cambios.
4. Frontend: `npm ci --no-audit --no-fund --prefer-offline`; `audit:prod` solo si cambia `package-lock.json`.
5. Warm-up solo dentro de los forks (`SharedInfrastructureWarmUp`: propiedad `test.fork` por surefire), pre-pull de Docker, `~/.m2/wrapper` en cache, `spring.flyway.enabled=false` en test, poll de Awaitility 10-20 ms, Mockito como `-javaagent`.
Resultado esperado: push de ~18-36 min a ~4 min de wall, sin cola; cómputo de push de ~38 a ~19 min; shards −20%.

**Ola 2 (suite, con regla de decisiones)**
6. `@Tag("migration")`: en PR solo si el diff toca `db/migration/**`; siempre en push, nightly y PR a master (−173 s).
7. `ModuleDocumentationTest` a nightly (−67 s por push); filtro de Karate para PRs que solo tocan billing (−41 s).
8. Tier de exploración `-Dtest.exploration=pr|nightly` (secuencias aleatorias, jqwik `tries.default` 200 en PR) y `@NightlyTest` para volumen. Regla obligatoria en `BillingDecisionCoverageTest`: ≥1 test de tier PR por cada D-xxx vigente.
9. Cache de `JavaClasses`/`ApplicationModules` en los tests estáticos (−35 s).

**Ola 3 (más esfuerzo / medir antes)**
10. `BillingInvariantChecker` set-based (confirmar con timer; ~−100 s en mora).
11. Consolidar contextos Spring (24 → ~12), reset de tablas sucias, InvoiceSequence a tests puros, reparto de shards ponderado por reloj y contextos.
12. Dedupe por árbol en push (saltar tests si el árbol coincide con el del PR verde; primero solo registrar «se habría saltado» 1-2 días).
13. Experimento `forkCount` 3-4 con 3 shards; jqwik `tries` reducidos bajo PIT (medir mutantes muertos).
14. Frontend: `css:false`, partir `AdministrativoFacturacion.test.jsx`.

## Descartado (con motivo)
Compilar una vez (suma 20-25 s de wall); 7 u 8 shards (colas, rendimiento decreciente); JUnit paralelo; `lazy-initialization`; AOT/AppCDS; runners grandes (se pagan); PIT por clases cambiadas (peor que el historial); recortar mutators.

## Riesgos a vigilar
Falsos verdes de PIT incremental hasta el nightly; tests movidos a nightly sin cobertura de tier PR (regla D-xxx); estado compartido al unificar contextos; flakiness con más forks.
