# Propuestas para bajar el tiempo de las corridas locales (23-oct)

Investigación sobre `origin/develop` (migraciones hasta V136), en un worktree temporal ya borrado. Mac Intel 8 CPU, Docker Desktop (8 CPU / 7,75 GiB), con el semáforo de Maven. La máquina estaba siempre cargada por otros agentes (load average 10 a 50; se anota en cada medida), así que los segundos absolutos son pesimistas y ruidosos; lo que importa son las diferencias grandes y las causas.

## 1. Medidas

| # | Corrida (siempre `./mvnw -o`) | Load al inicio | Wall | Comentario |
|---|---|---|---|---|
| 1a | `-q test-compile` en frío (target recién creado) | 21 | 113 s | main + test completos |
| 1b | `-q test-compile` otra vez, sin cambios | 35 | **81 s** | debería ser ~7 s: ver hallazgo 1 |
| 1c | `-q validate` (solo arranque de Maven + toolchains + dependency:properties) | 39 | 5 s | piso de cualquier corrida |
| 2 | `-Dtest=GradeTest` (0,4 s de test) | 38 | 71 s (67 s Maven) | repetida: 71 s; todo es recompilación de tests |
| 3 | IT solo (`NonNegativeAmountConstraintTest`, 3 tests) | 51 / 42 | 131 s / 114 s | desglose abajo |
| 4a | shard `3 de 40` (12 clases, 94 tests) como está hoy | 22 | 236 s | |
| 5a | `test-compile` tras corregir el hallazgo 1 (una recompilación final) | 13 | 52 s | |
| 5b | `test-compile` en caliente tras la corrección | 16 | **7 s** | era 81 s |
| 5c | `-Dtest=GradeTest` tras la corrección | 15 | **13 s** | era 71 s |
| 5d | shard 3/40 tras la corrección | 20 | 189 s | -47 s (-20 %) con load comparable |
| 6 | IT con `-Dspring.main.lazy-initialization=true` | 15 | 78 s | contexto 20 s (vs 26-37 s) |
| 7a/7b | IT con Testcontainers reuse (1ª / 2ª vez) | 9 / 7 | 103 s / 68 s | Flyway se saltea (5 s a 1 s) |

Para dimensionar: `.github/test-shards/timings.txt` suma 1169 s serializados en 497 clases; la suite completa en local sigue siendo cosa de GitHub.

### Desglose de un IT solo (corrida 3, load 51 y 42)

| Tramo | Segundos | Fuente |
|---|---|---|
| Maven + toolchain + resolución offline (con `-o` no hay red) | ~5 | corrida 1c |
| Recompilación de los 684 tests (el defecto) | 55-80 | corridas 1b, 2 vs 5b, 5c |
| Arranque del fork surefire y carga de clases | ~10-15 | "process running for" menos el resto |
| Ryuk | 1,5 a 5 | log Testcontainers |
| Contenedor `postgres:16-alpine` (imagen ya descargada, tmpfs) | 3,6 a 4,6 | log (sin pull) |
| Flyway: 124 migraciones | 4,2 a 5,5 | log `DbMigrate` |
| Contexto de Spring (Hikari, JPA, Modulith, beans) | 26-37 con carga, ~20 con poca | "Started ... in" |
| Los tests en sí | <1 | |

Conclusión: en un IT corto ~50 % era recompilación evitable; del resto, el contexto de Spring domina (~50 %), Flyway + contenedor son ~10 %. Pull de imagen: no aparece (la imagen está en caché).

## 2. Hallazgo principal: los tests se recompilan completos en cada corrida

`backend/src/test/java/com/red_escuela/backend/shared/domain/policy/PolicyEvaluationResultTest.java` declara `class PolicyEvaluationTest` (línea 12). javac genera `PolicyEvaluationTest.class`, pero el detector de cambios de maven-compiler-plugin busca `PolicyEvaluationResultTest.class`, no lo encuentra y marca "Changes detected": recompila los 684 archivos de test en CADA `mvn test`, aunque no hayas tocado nada (main sí dice "Nothing to compile"). Confirmado con datos: es el único fuente de test sin `.class` homónimo, y al renombrar el archivo a `PolicyEvaluationTest.java` el `test-compile` en caliente pasó de 81 s a 7 s y un test de dominio de 71 s a 13 s.

Esto pega a todos los agentes en cada corrida: 45-65 s por invocación de Maven. El mismo problema aplica al CI (cada job de shard recompila de todas formas por ser `clean`, ahí no cambia nada).

## 3. Mejoras priorizadas

| # | Mejora | Ahorro (medido o estimado) | Esfuerzo | Riesgo |
|---|---|---|---|---|
| 1 | Renombrar `PolicyEvaluationResultTest.java` a `PolicyEvaluationTest.java` (y verificar que no haya otros desajustes nombre/clase) | **Medido: 45-65 s por invocación de Maven** (test de dominio 71 s a 13 s; shard 236 s a 189 s) | Minutos: un `git mv` | Nulo (mismo contenido). Sumar una guarda barata (test o paso de CI que compare nombre de archivo con clase) para que no reaparezca |
| 2 | Regla de proceso para agentes: UNA sola invocación de Maven por tanda (`-Dtest=A,B,C` con todo lo focalizado + `architecture/` + registro), nunca `test-compile` aparte antes de `test`, nunca `clean`, siempre `-o`, y soltar el semáforo al terminar | Estimado 15-25 s por invocación evitada (piso medido de una corrida: 13 s; un IT agrega ~45 s de contenedor + Flyway + contexto que se comparten dentro de la misma JVM) | Bajo: texto en `common-tail.txt` | Bajo |
| 3 | Script `dev-test <clase\|paquete\|rama>`: traduce nombres a `-Dtest`, agrega `-o`, `-Dsurefire.failIfNoSpecifiedTests=false` y `-Darchunit.freeze.store.default.allowStoreUpdate=false`, toma/suelta el semáforo (con `trap`), agrupa todo en una invocación; modo `--changed` que deduce las clases desde `git diff origin/develop` (tests tocados + tests del paquete + `architecture/` si hay clases nuevas) | Evita corridas de más y errores de tipeo; el ahorro real es el de la mejora 2 + no olvidarse flags | Medio (un script de ~60 líneas en `.github/scripts` o `~/.claude/epica18`) | Bajo; riesgo de elegir de menos: `--changed` solo sugiere y el agente decide |
| 4 | AppCDS para el fork de surefire: `-XX:+AutoCreateSharedArchive -XX:SharedArchiveFile=target/app.jsa` en el `argLine` (JDK 19+; el toolchain es 21) | Estimado 10-20 % del arranque de JVM + contexto (3-8 s por JVM). NO medido | Bajo (una línea en el pom, perfil local) | Medio: el archivo se invalida si cambia el classpath (se regenera solo); con 2 forks hay que darles archivos distintos o aceptar carreras de escritura. Probar antes de adoptar |
| 5 | Spring `lazy-initialization=true` solo en un perfil local para ITs | Medido: contexto 26-37 s a ~20 s (-6 a -17 s por contexto, ruidoso) | Bajo | **Medio-alto**: oculta errores de cableado y listeners/`@Scheduled` que arrancan eager (los tests de eventos asíncronos pueden cambiar de comportamiento). Solo para iterar, nunca como evidencia pre-PR. No recomendado como default |
| 6 | Testcontainers reuse (`testcontainers.reuse.enable=true` en `~/.testcontainers.properties` + `.withReuse(true)`) | Medido: Flyway 5 s a 1 s; el arranque del contenedor no mejoró (variación por carga). Neto ~4-5 s de ~65 s | Bajo | **Medio**: la base queda viva entre corridas con estado sucio si una corrida muere a mitad de un test (el aislamiento se apoya en `TestDatabaseIsolation` por clase); deja contenedores huérfanos que contradicen la regla "sin contenedores huérfanos". No vale la pena |
| 7 | mvnd / `-T 1C` | No medido (mvnd no está instalado). Estimado: mvnd ahorra ~3-4 s de los 5 s de arranque de Maven; `-T` no aplica (módulo único) | Medio (instalación + un daemon por agente, memoria) | Medio: con 3 slots y 8 CPU no hay CPU para paralelizar; daemons compartidos pueden cruzar estados entre worktrees. Descartar por ahora |
| 8 | Template DB / baseline de Flyway | Techo 5 s por JVM (Flyway tarda 4-5 s). No medido por separado | Alto | Medio (hay que mantener la plantilla sincronizada con las migraciones) | 
| 9 | `SharedInfrastructureWarmUp` también en local | Sin ahorro de wall en una corrida: solo mueve el arranque de Postgres antes de la primera clase; en corridas con solo unitarios sería un costo puro | Trivial | Bajo, pero sin beneficio. Descartar |
| 10 | `-Plocal-fast` (sin JaCoCo/PIT/checks) | Nulo: el pom de `develop` no tiene JaCoCo; PIT y dependency-check ya son perfiles aparte (`mutation`, `dependency-check`); las flags `-XX:TieredStopAtLevel=1`, `-Xshare:auto`, `ParallelGC` YA existen en `argLine` y `.mvn/jvm.config` | - | - | Descartar |
| 11 | Docker Desktop (recursos / VirtioFS) | No medido. El Postgres corre en tmpfs con `fsync=off`, así que el filesystem compartido casi no interviene; el cuello es la CPU compartida (load 20-50 sobre 8 núcleos) | - | - | Lo útil es regular la concurrencia (semáforo), no tocar Docker |
| 12 | PIT local incremental | No medido. En local la regla vigente es no correr PIT completo; si un agente corre PIT acotado a sus clases nuevas, `-DwithHistory` con el archivo en `backend/target/pit-history` (como en CI) evita remutar lo ya verificado entre rondas | Bajo | Bajo; el historial no debe commitearse |

Nota sobre la carga: casi toda la lentitud absoluta de las medidas viene de que corren 3 agentes con 2 forks y un Postgres por fork cada uno sobre 8 CPU. Bajar la cantidad de invocaciones de Maven por agente (mejoras 1 a 3) es la palanca más barata; reducir contextos de Spring distintos (hoy tope 24, ~25-40 s cada uno bajo carga) sigue siendo la palanca de fondo para la suite completa en CI.

## 4. Top 5 recomendado

1. Corregir el nombre de archivo de `PolicyEvaluationResultTest` (medido: -45 a -65 s por invocación, -20 % en un shard). Más una guarda para que no reaparezca.
2. Regla en el checklist de agentes: una sola invocación de Maven por tanda, offline, sin `clean`, sin `test-compile` previo, semáforo soltado al terminar.
3. Script `dev-test` que arma esa invocación única y toma/suelta el semáforo con `trap`.
4. Probar AppCDS en el `argLine` local (hipótesis a medir: 3-8 s por JVM).
5. PIT local acotado con historial incremental en `target/pit-history`.

No recomendados con datos: Testcontainers reuse (4-5 s, riesgo de estado sucio y huérfanos), lazy-init (riesgo de ocultar errores), mvnd/`-T`, `-Plocal-fast`, warm-up local.

## 5. Texto sugerido para `common-tail.txt` (checklist pre-PR de los agentes)

Agregar: "Corridas locales de Maven: siempre `./mvnw -o` desde `backend/`, sin `clean` (el incremental ya funciona una vez corregido el nombre de `PolicyEvaluationTest`), y UNA sola invocación por tanda con todas las clases focalizadas juntas (`-Dtest=A,B,C,...` más `architecture/`, `BillingDecision*`, etc.): una JVM comparte el Postgres, Flyway y los contextos de Spring entre clases, y cada invocación extra cuesta 13 s de piso más recompilación. No corras `test-compile` antes de `test` (lo incluye). Medí cada IT con su reporte surefire de esa misma corrida (punto 1 del checklist). Liberá el semáforo apenas termine la invocación."

## 6. Lo que no se midió (declarado)

mvnd, `-T`, AppCDS, PIT local, Docker Desktop (VirtioFS/recursos) y la suite completa no se corrieron: no hay mvnd instalado, y el presupuesto y la carga de la máquina lo impidieron. Las tres variaciones medidas (lazy-init, reuse, compilación) se hicieron sobre un solo IT y con carga distinta entre corridas, así que los ahorros de lazy y reuse tienen un margen de error de varios segundos.
