---
proyecto: agustina-bermejo-app
tipo: backlog (para disparar 2 o 3 agentes de análisis)
estado: en backlog, sin lanzar
pedido: 7-nov, Gabriel
prioridad: modularización/arquitectura (cola de refactors, después del 60% gestión y 40% motor)
---

# Reorganización de carpetas y naming del backend

## Qué pidió Gabriel (7-nov)
Analizar TODO el árbol de carpetas del repo (backend primero) y traer propuestas para ordenar carpetas y naming. Lo que ve raro, en sus palabras:
- Carpetas como `usecase/studentrecord` (un subpaquete dentro de `usecase` que parece de otro nivel).
- Todavía hay clases que son `Service` donde el patrón dice que deberían ser otra cosa.
- Si se sigue con el patrón, ¿no convendría una carpeta `specialist` con adentro todas las clases que para nosotros son especialistas? Hoy los especialistas se ven dentro de `api`, y por eso no termina de entender el modelo.
- Falta documentación que explique el patrón y qué hay en cada carpeta ("deberían tener algún javadoc que explique esto"): en general no se entiende bien cada módulo.
- No entiende por qué siguen existiendo `api` y `service`: unos son el puerto para exponer hacia afuera y otros son especialistas internos, pero con esos nombres no está claro. `api` podría quedar, pero ¿`service` podría ser `specialist`? Dentro de `api`, quizás las clases deberían terminar en `Port` o `Adapter`.
- Necesita **propuestas** para ordenar carpetas y naming (no cambios todavía).

## Contexto que los agentes tienen que leer primero
- ADR 0002 'patrón de módulos' (`docs/adr/0002-patron-de-modulos.md`), `docs/context/modules.md` y `docs/context/backend.md`.
- Reglas congeladas: `ModularityTest` (línea base de violaciones), `ArchitectureTest`/`QualityRulesTest`/`ModulePatternRulesTest`, `backend/src/test/resources/archunit-frozen/` (las tiendas solo pueden achicarse), D-173 (clases nuevas de billing viven en `billing/<subdominio>/service`), D-457, R10/Épica 22 (use cases finos sin `@Transactional`, especialistas con `@Transactional`).
- Memorias del proyecto: refactor package-by-feature + Use Case (completo 11-sep), refactor de idioma (completo 18-sep), patrón de módulos ADR 0002, naming descriptivo (clase con dominio explícito, método acción+objeto; prohibido `issue/apply/process` sueltos).
- Estado actual de módulos: `academicrecord`, `academicstructure`, `announcement`, `attendance`, `billing`, `enrollment`, `evaluation`, `graduation`, `identity`, `notification`, `platform`, `shared`, `config`, `repository` (verificar si esa última raíz sigue existiendo y qué tiene).

## Cómo dividir el trabajo (3 agentes, solo lectura, sin Maven ni tests pesados)
1. **Inventario y anomalías (mapeo con datos).** Por cada módulo: árbol real de paquetes, cantidad de clases por sufijo (`*Service`, `*UseCase`, `*Reader`, `*Finder`, `*Port`, `*Specialist`…), en qué carpeta vive cada tipo, y la lista de anomalías con archivo (por ejemplo `usecase/studentrecord`, `Service` fuera de lo que el patrón llama especialista o caso de uso, `api` con clases que no son contrato público, controladores fuera de `controller`, subpaquetes sin convención). Entregable: tabla por módulo + lista priorizada de anomalías.
2. **Semántica del patrón y vocabulario.** Qué significa hoy cada carpeta según el ADR 0002 y el código real (api / events / model / usecase / service / controller / dto / domain / policy / entity / repository): ¿qué es un puerto, qué es un adaptador, qué es un especialista, qué es un caso de uso?, dónde el código no cumple lo que el ADR dice y dónde el ADR es ambiguo. Propuesta de vocabulario único (con 2 o 3 alternativas de nombres: p. ej. `api` + sufijo `Port`, o `port`/`adapter`; `service` → `specialist`; `reader`/`finder`/`writer`) con ejemplos reales de 5 clases por alternativa y su efecto sobre las reglas ArchUnit y sobre Spring Modulith (`@NamedInterface`, paquetes `api`/`events`/`model` que Modulith expone).
3. **Propuesta de estructura objetivo, documentación y migración.** Con los dos análisis anteriores: estructura de carpetas objetivo (1 recomendada + 1 alternativa), naming de clases por rol, y cómo documentar: `package-info.java` por paquete y por módulo (qué es, qué expone, qué NO hacer) y/o `docs/context/modules.md` ampliado con un diagrama por módulo. OJO: la regla del repo es CERO comentarios/javadoc en código nuevo; la documentación pedida por Gabriel sería una EXCEPCIÓN explícita para `package-info.java`: dejarla planteada como pregunta cerrada (recomendar que sí, solo `package-info`). Estrategia de migración incremental: en qué orden, tamaño en paquetes de ≤100k tokens, riesgos (renames masivos de ~cientos de archivos, conflictos con PRs abiertos, frozen stores de ArchUnit que se rompen al mover clases, Spring Modulith, nombres en tests), cómo mitigarlos (mover por módulo, un PR por módulo, herramientas de rename automático, ventana sin PRs abiertos), y qué reglas ArchUnit nuevas fijarían la convención para que no se rompa de nuevo.

## Entregables
- Una nota por agente en Obsidian + un resumen único con: la propuesta recomendada, las alternativas, las preguntas cerradas para Gabriel (con recomendación) y el costo estimado en paquetes.
- Sin cambios en el repo de código: es solo análisis y propuesta. Si Gabriel aprueba una opción, se abre la épica de migración por módulo.

## Cuándo lanzarlo
En cuanto la carga de la máquina baje de 8 y haya plazas libres (son agentes de solo lectura: no compiten por Maven, pero sí por tokens y CPU de lectura/grep). Lanzar los 3 en paralelo, con tope de 100k tokens cada uno.
