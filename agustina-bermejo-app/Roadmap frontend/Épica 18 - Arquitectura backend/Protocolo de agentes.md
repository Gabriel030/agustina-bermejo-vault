---
proyecto: agustina-bermejo-app
tipo: protocolo de ejecución
estado: vigente
---


> [!important] Reglas vigentes desde el 15-oct-2026 (autorizadas por Gabriel; PREVALECEN sobre cualquier regla de este documento que diga lo contrario)
> 1. **Local = compilar + tests focalizados del cambio** (más ArchitectureTest, QualityRulesTest y ModularityTest si se tocan paquetes). Ya no se corre en la Mac `clean verify` completo ni PIT: la suite completa (5 shards) y PIT corren en GitHub y son requisito de merge. Se anula "PIT también es solo local" y "CI local completa antes de mergear".
> 2. **Los agentes no esperan la CI.** Abren el PR (borrador mientras iteran; listo para disparar la CI), reportan y se detienen. El orquestador mira la CI y reanuda al agente solo si falla.
> 3. **Se revisa y se corrige hasta que la revisión no encuentre errores** (Gabriel, 15-oct): cada vuelta de correcciones va en un solo push y vuelve a revisarse (acotada al diff nuevo); recién cuando una revisión no encuentra bloqueantes ni "a corregir" se mergea. Sin pushes intermedios dentro de una vuelta.
> 4. **Paquetes ≤100k tokens**; si un paquete supera 250k se corta con handoff.
> 5. **Antes de mergear**, el orquestador actualiza la rama con develop (`gh pr update-branch`) para que corra la CI con las reglas vigentes.
> 6. **Guardarraíles de CI:** 5 shards, 240 s por shard, 30 s por clase (@SlowTest 90 s), ArchUnit congelado con `allowStoreUpdate=false`: una violación nueva se corrige, nunca se regenera el almacén.


> [!important] Mejoras de proceso aplicadas el 16-oct-2026 (Gabriel: «dale aplica las mejoras»)
> 7. **Revisión previa de la spec (Definition of Ready) ANTES de lanzar un paquete.** El orquestador lanza primero un agente de solo lectura (Explore/Sonnet, ≤40k tokens) que cruza la spec contra el registro de decisiones y el código real y devuelve: contradicciones con D-xxx, casos inalcanzables (p. ej. D-377: la NC que salda la cuota no tenía camino), consumidores y sembradores de las tablas que se tocan, estimación de tokens y corte propuesto. Solo se lanza el implementador con el paquete ya cortado a ≤100k y las preguntas de producto resueltas con Gabriel (cuestionario Artifact). Casos de 15-oct que esto habría evitado: D-322 vs D-384, R3 de 03c2, D-377/09b2d, el corte tardío de 04a2b2 y 07b.
> 8. **Paquetes más chicos desde el inicio:** si la estimación pasa de 100k, se parte antes de lanzar, no durante.
> 9. **Capacidad de Maven: 3 slots** (`ci-slots/max`), subido de 2 el 16-oct; si el load average pasa de ~14 sostenido, volver a 2.
> 10. Antes de empujar, los agentes corren además `billing/catalog/` (PolicyCatalogTest) y `billing/invoice/domain/` y toda la carpeta `architecture/` (lecciones H, I y J).

# Protocolo de agentes — Épica 18

Cómo trabajan los agentes que implementan la [[Épica 18 - Arquitectura backend]] y cómo los
coordina el orquestador. El estado en vivo está en [[Tablero de ejecución]].

## Roles

| Rol | Quién | Hace |
|---|---|---|
| Dueño del producto | Gabriel | Decide producto y alcance. Recibe escalamientos. No revisa cada PR |
| Orquestador | Sesión "Patrón arquitectura UseCase" | Asigna paquetes, controla CPU y memoria, ajusta el pool, revisa cada PR, aprueba y mergea o devuelve, mantiene el tablero |
| Implementador | Un agente por paquete (un documento de fase), en su propio worktree. Tipo de agente `epica18-implementer` (Sonnet, esfuerzo medio) | Implementa, testea, corre la CI local, abre el PR, reporta |

## Autoridad delegada (Gabriel, 3 de octubre de 2026)

Solo para los paquetes de la Épica 18, ejecutados según este protocolo:
- El implementador commitea, pushea y abre el PR contra `develop` sin pedir aprobación
  por cada commit.
- El orquestador revisa el PR. Si la CI pasa y cumple los criterios de aceptación de su
  spec más los transversales de abajo, lo mergea. Si no, se lo devuelve al agente.
- GitHub no deja aprobar un PR propio (es la misma cuenta), así que la aprobación queda
  como un comentario de revisión con el checklist, y después se mergea.

Fuera de la Épica 18 vale la regla de siempre: aprobación de Gabriel para cada commit,
push y merge.

## Ciclo de un paquete

1. **Asignación.** El orquestador lanza el agente con: el documento de fase, este
   protocolo, el modelo, el presupuesto de tokens y el nombre de la rama.
2. **Rama.** `git fetch origin` y `git checkout -b refactor/fase-<id>-<nombre> origin/develop`.
   Nunca trabajar sobre `develop` ni `master`.
3. **Implementación y tests**, según su documento de fase y nada más.
4. **CI local** con el semáforo (ver abajo). Exactamente lo que corre GitHub:
   `./mvnw clean verify` en `backend/` y `npm ci && npm run lint && npm run build && npm run test`
   en `frontend/`.
5. **Antes del PR**: merge de `origin/develop` en la rama **una sola vez**, justo antes de
   pedir el turno de CI, y se revalida el número de migración Flyway. Si `develop` avanza
   mientras el agente espera turno o mientras corre la CI, **no** se vuelve a mergear ni a
   correr la CI: el orquestador verifica conflictos y solapamiento al revisar el PR, y pide
   otra corrida solo si los cambios se tocan.
6. **PR** contra `develop` (`gh pr create --base develop`), con el reporte final como cuerpo.
7. **Revisión del orquestador**: espera la CI de GitHub, revisa el diff contra los criterios,
   y mergea o devuelve con observaciones concretas.
8. **Devuelto**: el agente corrige en la misma rama y vuelve al paso 4.
9. **Mergeado**: el orquestador lo anota en el tablero y asigna el siguiente paquete de la cola.

## Semáforo de CI

La máquina tiene 8 hilos y 16 GB, y cada `./mvnw clean verify` levanta Postgres en
Testcontainers. Para que dos CI no se ahoguen entre sí, se corre de a N a la vez:

```bash
SLOT=$(<orquestación>/ci-slot.sh acquire <paquete>)
# correr la CI completa
<orquestación>/ci-slot.sh release <paquete>
```

`acquire` espera hasta que haya un lugar libre. El orquestador sube o baja N según la
memoria y la CPU medidas. **El release se hace siempre, también si la CI falla.**

## Reportes de avance

En cada cambio de estado, el agente le manda al orquestador (`SendMessage` a `main`) una
línea con este formato:

```
[<paquete>] <ESTADO> · hecho: <qué terminó, concreto> · sigue: <próximo paso> · tokens: ~<usado>/<presupuesto> · bloqueos: <ninguno | cuál>
```

Estados: `ANALIZANDO`, `PROGRAMANDO`, `TESTEANDO`, `ESPERANDO CI`, `CI LOCAL`,
`PR ABIERTO`, `BLOQUEADO`.

Además reporta enseguida, sin esperar un cambio de estado, si:
- encuentra algo que la spec no contempla o que contradice el código real;
- va por la mitad del presupuesto sin haber terminado de programar;
- necesita tocar un archivo fuera del alcance de su paquete.

## Criterios transversales de aceptación

Valen para todo paquete, además de los criterios de su propio documento de fase. El
orquestador revisa cada uno. El agente declara en el reporte final cómo lo verificó.

| Criterio | Qué se exige | Cómo se verifica |
|---|---|---|
| **Naming y estilo** | Identificadores en inglés. Cero comentarios y cero javadoc en código nuevo. Métodos con nombre de dominio, sin `execute()` genérico. Package-by-feature + `@UseCase` (`docs/context/backend.md`). En el front, los textos en castellano y los enums traducidos | Lectura del diff |
| **Seguridad** | No se quita ni debilita ningún control de acceso (`@PreAuthorize`, chequeos de dueño, docente solo en sus mesas). Ningún DTO expone datos que antes no exponía. Sin secretos en código ni en logs. Los logs nuevos no imprimen datos personales completos | Diff de anotaciones y DTOs; tests de autorización existentes en verde |
| **No romper el front** | Lint, build y tests del front en verde. Si la spec cambia un contrato JSON, el front se adapta en el mismo PR y se prueba en el navegador el flujo afectado. Si no lo cambia, ningún JSON cambia de forma | CI del front; captura o descripción de la prueba en el navegador |
| **Retrocompatibilidad** | El contrato HTTP queda congelado salvo los cambios que declara la spec. Los códigos de error `{ code }` no cambian. Migraciones Flyway solo hacia adelante: nunca se edita una ya aplicada | Tests de integración y Karate existentes sin cambios; diff de `db/migration` |
| **Cohesión y acoplamiento** | El cambio queda en el módulo que dice la spec. No se agregan dependencias nuevas entre features ni ciclos. `shared` no importa ninguna feature. Si hay que tocar otro módulo, solo de forma aditiva y declarado en el reporte | Diff por paquete; ArchUnit cuando exista (18.9) |
| **Integridad de datos** | Migraciones con backfill de los datos existentes, sin pérdida de precisión, y con las restricciones que correspondan (`not null`, `check`, FK). Redondeo `HALF_UP` a 2 decimales por línea. Ningún dato existente queda inválido para un Value Object nuevo | Test de migración sobre datos existentes; consultas de verificación en el reporte |
| **Tests** | Los casos que nombra la spec, más toda la suite existente en verde. **Prohibido** borrar, deshabilitar (`@Disabled`) o aflojar un test existente; los tests de caracterización no se tocan | Conteo real de tests antes y después |
| **Alcance** | Solo lo que dice el documento de fase. Un bug encontrado de paso se reporta, no se arregla. Nada de refactors oportunistas | Diff contra la lista de archivos esperados |
| **Observabilidad** | Los logs que pide la spec, con nivel correcto y `correlationId` cuando exista | Lectura del diff |

## Reporte final

Va como cuerpo del PR y como último mensaje al orquestador:

```markdown
## Paquete <id> — <nombre>

**Resultado:** listo para revisión | bloqueado (motivo)
**Rama / PR:** refactor/fase-<id>-<nombre> / #<n>
**Base:** develop @ <sha>  ·  **Migración:** V<n> o ninguna
**Tokens:** ~<usado> de <presupuesto>

### Qué se hizo
- <cambio concreto, archivo:línea cuando aplique>

### Criterios de aceptación de la spec
- [x] <criterio> — <cómo se verificó>

### Criterios transversales
- [x] Naming y estilo — …
- [x] Seguridad — …
- [x] No romper el front — …
- [x] Retrocompatibilidad — …
- [x] Cohesión y acoplamiento — …
- [x] Integridad de datos — …
- [x] Tests — backend: <antes> → <después> tests, 0 fallas; front: <n> tests
- [x] Alcance — …
- [x] Observabilidad — …

### CI local
- `./mvnw clean verify`: <exit code, conteo, hora>
- front: lint / build / test: <resultado>

### Desvíos de la spec
- <qué no coincidió con la spec o el código y qué se decidió>

### Hallazgos fuera de alcance
- <bugs o deuda encontrados, sin arreglar>

🤖 Generated with [Claude Code](https://claude.com/claude-code)
```

## Revisión del orquestador

Checklist antes de mergear:
1. CI de GitHub en verde.
2. Reporte final completo, con datos reales (conteos, exit codes, horas).
3. Diff leído contra los criterios de la spec y los transversales.
4. Rama al día con `develop` y número de migración libre.
5. Comentario de revisión en el PR con el checklist, y `gh pr merge --merge`.

**Devolución:** un comentario en el PR con cada observación (archivo:línea y qué falta) y
un mensaje al agente. **Escalamiento a Gabriel** si:
- un PR se devuelve dos veces;
- el agente pasa el 150% del presupuesto;
- aparece una decisión de producto;
- la spec resulta contradictoria con el código.

## Presupuestos de tokens

Calibrados con los primeros 4 paquetes, que usaron entre 110k y 200k cada uno: lo que más
pesa es leer código y correr la CI, no escribir. Paquete chico: 100-150k; mediano: 200k;
grande (billing): 300k. El número que reporta el agente es aproximado; el orquestador
registra el consumo real.

### Ampliación de presupuesto

Cuando un agente llega a su presupuesto sin haber terminado, **frena y pide autorización**
antes de seguir, con un mensaje al orquestador:

```
[<paquete>] PIDE CUOTA · usado: ~<n>k de <presupuesto>k · hecho: <qué está terminado> · falta: <qué queda> · pide: +<n>k · motivo: <por qué no alcanzó>
```

- El orquestador responde si sigue, con cuánto más, o si cierra lo que tiene y abre el PR
  con el resto como pendiente.
- Hasta el 150% del presupuesto original decide el orquestador; más allá, le pregunta a
  Gabriel.
- Mientras espera respuesta, el agente no sigue programando.

## Lo que un agente nunca hace

- Mergear, o tocar `develop` o `master` directamente.
- Editar specs de Obsidian, el tablero o la configuración de Claude.
- Usar `git stash` sin etiqueta única.
- Saltar el semáforo de CI.
- Arreglar algo fuera de su paquete.

## Regla agregada 7-oct-2026: worktree propio obligatorio

Cada agente crea su PROPIO worktree con `git worktree add .claude/worktrees/<fase> -b <rama> origin/develop` y trabaja solo ahí. Nunca hace checkout de su rama en el worktree de otra sesión (incidente F0: dejó el worktree del orquestador en su rama). El orquestador lo verifica con `git worktree list` al revisar.

## Regla agregada 7-oct-2026: nunca matar procesos ajenos

Prohibido `pkill -f <patrón>` o `killall`: matan procesos de otros agentes. Cada agente guarda el PID de lo que levanta (`$!`) y detiene solo ese PID (`kill <pid>`). Para verificar limpieza, `pgrep` filtrando por la ruta de SU worktree.

## Regla agregada 8-oct-2026: un solo push por ronda (minutos de GitHub Actions)

El plan tiene un tope de minutos de Actions y cada push a un PR dispara el CI completo (~15 min de jobs). Por eso:

- Se commitea en local todo lo que haga falta, pero **se pushea una sola vez por ronda**: cuando la CI local completa está en verde. Nada de pushes intermedios "para guardar" (para eso, commit local o HANDOFF).
- Un WIP que hay que dejar a medias se pushea solo si el PR está **en borrador** (`gh pr ready --undo` o `gh pr create --draft`): los borradores no corren CI. Se marca listo (`gh pr ready`) recién con la CI local en verde.
- Ante una devolución del orquestador, todas las correcciones van juntas en un solo push.
- El CI de GitHub ya no corre en el push a `develop` después del merge: antes de mergear, el orquestador verifica que la rama tenga el `develop` vigente (`gh pr view --json mergeStateStatus` distinto de `BEHIND`); si no, el agente mergea `origin/develop`, corre la CI local y pushea.
- Las pruebas de sistema pesadas (Playwright, k6, OWASP Dependency-Check) corren **solo en local**, con el semáforo, nunca en Actions.
- **PIT también es solo local** (decisión de Gabriel, 8-oct): el agente corre `-P mutation` y las herramientas pesadas que pida el criterio de `docs/context/testing.md` mientras programa, y anota cada corrida en `docs/testing/local-test-log.md` (fecha, PR, commit, área, herramienta, comando, resultado) en el mismo push. Si el PR toca `billing/`, `shared/domain/` o el `pom.xml` sin fila nueva, el job `local-tests-log` del CI falla. Antes de modificar un área, buscar en ese registro qué corridas la cubren y repetirlas.

## Reglas agregadas 9-oct-2026: presupuesto y definición previa (decisión de Gabriel)

Motivo: el Motor v2 corre a ~140% del estimado en las fases sanas y hasta 500% en el corte, sobre todo por decisiones de negocio que aparecían recién en la revisión del código (D-227…D-234) y por rondas de corrección con agentes nuevos. Ver la sección 6 del [[Tablero de ejecución]].

1. **Revisión de la spec antes de programar (Definition of Ready).** Antes de lanzar el agente que implementa, el orquestador lanza una pasada (Opus) sobre la spec de la fase contra el código real y el registro de decisiones, que devuelve: preguntas de negocio abiertas, casos borde sin regla, contradicciones con decisiones vigentes y riesgos técnicos. El orquestador le hace todas las preguntas juntas a Gabriel, registra las respuestas (D-xxx) y recién ahí lanza la implementación.
2. **Tests definidos en la spec antes del código.** Cada fase lleva una tabla de tests `Dado / Cuando / Entonces` con su `D-xxx` y la herramienta según el criterio de `docs/context/testing.md` (tipo de cambio + señales de riesgo). La primera tarea del agente es completarla y mandarla al orquestador; no escribe código de producción hasta que el orquestador la valida.
3. **Paquetes de 150–200k como máximo.** Si la estimación ajustada de la spec supera eso, la fase se parte en paquetes antes de empezar (no a mitad de camino).
4. **Correcciones con el mismo agente.** Las devoluciones de revisión se mandan al agente que implementó (SendMessage) mientras tenga contexto disponible; un agente nuevo solo si el anterior superó ~300k o terminó.
5. **Presupuesto re-estimado con datos reales.** Presupuesto de un paquete = estimación de la spec × 1,5, más ~150k de revisión independiente si mueve plata. La alerta a Gabriel salta al 150% de ese presupuesto. Cada agente reporta su consumo real al terminar (sin excepción), y el orquestador lo anota en el tablero.
6. Cantidad de agentes en paralelo: **sin límite fijo** (decisión de Gabriel); se mantiene el semáforo de CI para las corridas completas.

## Regla agregada 9-oct-2026: sin minutos de GitHub Actions

Desde el 9-oct GitHub no arranca los jobs ("spending limit"). Decisión de Gabriel: **mientras no haya minutos, se mergea con la CI local completa** (`./mvnw clean verify`, PIT si corresponde, front lint/build/test), reportada con conteos y exit code en el PR y con su fila en `docs/testing/local-test-log.md`. Antes de mergear, el orquestador verifica que la rama incluya el `develop` vigente (`git merge-base --is-ancestor origin/develop <rama>`) y que la corrida local reportada sea sobre el HEAD que se mergea. Cuando vuelvan los minutos, se retoma el check de GitHub como requisito.

## Pruebas locales vs. GitHub Actions (desde 9-oct 23:30, aprobado por Gabriel)
Con el repo público, Actions corre gratis y la Mac (4 núcleos, 16 GB) se saturaba (carga >100, 4 GB de swap) con varios agentes corriendo el verify completo a la vez.
- **Mientras se programa:** solo los tests del área tocada (`-Dtest=...`, ITs del paquete), sin pedir turno de CI.
- **PIT (`-P mutation`)** sigue siendo local y obligatorio cuando el PR toca `targetClasses` o el `pom.xml`, con turno del semáforo; se anota en `docs/testing/local-test-log.md`. Si PIT ya corre el verify, es una sola corrida.
- **La suite completa** (backend verify, front lint/test/build) la corre **GitHub Actions** en el PR. Se abre el PR en draft mientras se itera y se pasa a "ready" cuando el agente terminó (los drafts no corren CI). El merge exige Actions en verde **y** la revisión.
- Si Actions falla, el agente lo reproduce local con el test puntual antes de corregir.
Esto reemplaza, solo para la Épica 18, la regla "CI local completa antes de abrir PR".

## Presupuesto: costo de lectura en billing (aprobado por Gabriel, 10-oct)
Las estimaciones de paquetes de facturación suman **+100k de lectura** (el código de billing es grande y cada agente nuevo lo recorre). Presupuesto = (estimación de la spec + 100k) × 1,5. El aviso a Gabriel sigue siendo al 150 % de ese presupuesto.

## Semáforo para TODA corrida Maven (10-oct)
Desde el 10-oct, cualquier corrida Maven o de tests del front (incluido `-Dtest`, PIT, dependency-check, vitest) se hace con turno del semáforo `ci-slot.sh` (2 turnos). Motivo: la Mac llegó a carga 643 con 6 Maven en paralelo. Agrupar los tests en una sola corrida, liberar el turno al terminar y no dejar procesos Maven en segundo plano al reportar.

## Eficiencia de tokens (desde 2026-10-12, aprobado por Gabriel)

La semana del 5 al 12-oct consumió ~590M tokens efectivos:
- El 86% fue de agentes.
- Lo que más pesó fue releer contextos de 300 a 460k en cada paso.

Reglas:
1. **Paquetes de ≤100k.** Corte duro a los **250k**: el agente escribe un handoff (qué está verde, qué falta, qué archivos) y frena. Menos pasos: juntar comandos y leer fragmentos en lugar de archivos enteros.
2. **Lectura acotada.** Los agentes de billing leen el **Resumen de facturación** (~10k) y buscan las decisiones D-xxx por número. El encargo dice qué archivos leer. Cuando esté instalado, se usa el índice de código (codebase-memory).
3. **Correcciones.** Van al mismo agente solo si tiene menos de 150k. Si no, a un agente nuevo que lee solo el handoff y el diff.
4. **Traer develop.** Primero `gh pr update-branch`. Los conflictos de docs y logs los resuelve el orquestador; se lanza un agente solo si hay conflictos de código.
5. **Modelo por tarea.**
   - Haiku: lo mecánico.
   - Sonnet: implementación y revisiones que no mueven plata.
   - Opus: specs de billing y revisiones de PRs que mueven plata, acotadas al diff.
6. **Máquina.** Máximo **2 agentes con Maven** a la vez: semáforo `zsh ~/.claude/epica18/ci-slot.sh`, max=2. PIT una sola vez por PR, al final, y solo en lógica de plata. La suite completa corre en Actions.
7. **Orquestador.** Una sesión nueva por día que arranca de `~/.claude/epica18/estado.md`, con respuestas cortas.
8. **Medición.** Cada agente reporta los tokens en cada hito, y Gabriel recibe un cuadro semanal de consumo por frente.

## Presupuestos de tokens (31-oct)

- Los agentes cuentan ~45 % de lo que cobra la plataforma (factor x2,2). Los topes se expresan en **tokens de plataforma**, la cifra que aparece en la cuenta. Un tope de 80k de plataforma equivale a ~36k de lo que el agente cuenta por sí mismo.
- Topes por tipo de paquete (tokens plataforma): migración de consumidor 120k · API nueva + consumidores 160k · motor con spec 200k · fix chico 80k · docs 100k · revisión 100k.
- Avisos: al 50 % del tope el agente reporta en la línea de estado (`tokens: ~usado/presupuesto`); al 80 % frena y pide cuota con el formato de "Ampliación de presupuesto". Más allá del 150 % lo decide Gabriel.
- El dato real de referencia es el `subagent_tokens` que reporta el cierre del agente; la estimación propia del agente no se usa para decidir.
