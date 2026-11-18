---
proyecto: agustina-bermejo-app
tipo: lecciones para agentes
actualizado: 2026-10-15
---

# Errores recurrentes de los agentes y checklist previo

Salen de las revisiones de #216, #217, #218, #219, #220 y #222 (14 y 15-oct-2026). Cada punto cita el caso real. **El orquestador pega la sección "Checklist" en el pedido de todo agente implementador** y el agente `epica18-implementer` la lee como parte de su definición.

## 1. Qué falló, por categoría

### A. Decisión o spec leída pero no aplicada
- #220: `estimateQuotaCost` devolvía "sin límite" para promociones de un solo cargo, contra **D-326** (marcada implementada). La decisión estaba en el registro y no se contrastó con el código.
- #216: la fecha de emisión de la nota final ante una reentrega tardía (**D-325**) se resolvió sola, sin frenar.
- #218: el recorte por tope de mails calculó el plazo por aviso y no por fecha de cada repetición, contra **D-372**.
- #222: la spec asignaba Karate a 18b2b y el PR no lo traía; se advirtió recién en la revisión.
- #218 y #220: desvíos de la spec (una violación por policy, enum extra, code inventado) decididos sin preguntar.
- #216: los tests citaban D-308, que no existe en el registro del repo.

### B. Tests que no prueban lo que dicen
- #216: los ITs tomaban la línea base de invariantes al final del escenario (`startingNow`), así que **no verificaban nada**. Lo descubrió el propio agente al corregir.
- #216: un test que fallaba por un timeout sin explicar se reescribió para evitar el síntoma, sin entender la causa.
- #217: los 5 tests de wrappers de gráficos solo comprobaban `role="img"` del marco; con el stub de `ResizeObserver` Recharts nunca dibuja.
- #217: el test de tokens contaba apariciones con `>= 2` y pasaba aunque faltara el modo claro.
- #222: el `try/finally` faltaba en el test que deshabilita un trigger (queda deshabilitado si el test falla).

### C. Borde entre capas: la policy dice una cosa y la base otra
- #220: la policy aceptaba motivos de 1000 caracteres y `authorization_request.reason` es `varchar(500)` → 500 en producción.
- #220: no se comparaba la moneda del monto con la del tope sin alcance de oferta; fallaba recién al emitir.
- #220: cerrar una promoción ya cerrada abría un pedido de aprobación inútil.
- #222: el DTO ignoraba en silencio `followsGroupSchedule` del cliente.
- #218: `ResolvedReminderSchedule` exponía un solo id de versión cuando los ajustes vienen de tres.

### D. Granularidad: se calcula por el conjunto y debía ser por elemento
- #218: plazo y "previo al vencimiento" por aviso en vez de por cada fecha de repetición (la causa del bloqueante B-1).
- #216: el timeline del corte por pago y el exceso en días calendario en vez de días cobrados.

### E. Guardarraíles de arquitectura descubiertos tarde
- #216: una dependencia nueva `account→invoice` dentro de un ciclo congelado rompió `QualityRulesTest` en la CI.
- #218, #220, #222: usar repositorios de otro módulo directamente hacía fallar `ModularityTest`; hubo que crear puertos (`OfferingCurrencyLookup`, `TeachingTargetLookup`).
- #219: `allowStoreUpdates` (con "s") nunca fue una propiedad real de ArchUnit; la correcta es `allowStoreUpdate`. Estaba mal desde antes y nadie lo había verificado.

### F. Hechos desactualizados o afirmados sin verificar
- Tres agentes dijeron que "GitHub Actions no arranca jobs / no hay checks" cuando sí corría (viene de una memoria vieja del 9-oct y de consultar antes de que aparecieran los checks).
- El agente de #219 dijo que el PR estaba en borrador cuando estaba listo.
- Un revisor pidió "correr la CI local completa" por la misma memoria vieja.
- #216: la nota de PIT atribuía los sobrevivientes a clases equivocadas ("parseo poco fiable del reporte").

### G. Alcance y presupuesto
- **Todos** los paquetes superaron 100k tokens (rango 130k a 430k); la mayoría pasó el corte de 250k. Causas: lectura de billing completa, rondas de corrección, esperas de Maven con la máquina saturada, suites completas repetidas.
- Esperar la CI con monitores propios dejó agentes inactivos con el contexto cargado durante horas.
- Los tiempos por clase (30 s) fallaron por el arranque en frío del contexto de Spring, sin que el agente lo reconociera como causa.

## 2. Checklist previo (pegar en cada pedido)

1. **Antes de escribir código**, listá las D-xxx que tocan tu paquete (buscá por palabra clave en el registro del repo `docs/billing/decision-registry.md` y en Obsidian) y escribí en una línea cómo las cumple tu diseño. Si el registro del repo no tiene la fila que necesitás citar, no la inventes: pedila.
2. **Cada requisito de la spec = un test con su id** (p. ej. `a08`, `b2-05`). Al terminar, recorré la tabla de la spec y confirmá que cada fila tiene test; si algo queda fuera (Karate, un endpoint), escribilo en el PR como diferido **antes** de abrirlo.
3. **Todo cálculo con repeticiones o colecciones se hace por elemento**, no por el conjunto. Escribí un test con un caso que cruce el borde (la repetición que pasa el vencimiento, el período que cruza fin de mes).
4. **Cada policy que valida un valor se contrasta con la columna de la base** (largo, nulabilidad, CHECK, moneda, estado). Corré la validación con el valor máximo permitido y comprobá que no da 500.
5. **Un test no vale si no puede fallar.** Antes de darlo por bueno, rompé a propósito el código y comprobá que el test falla (sabotaje). Los asserts de invariantes se toman *antes* de ejecutar el escenario. Nunca reescribas un test para esquivar una falla que no entendés: reportala.
6. **Arquitectura:** nada de repositorios de otro módulo (usá o creá un puerto en `<modulo>.api`); nada de dependencias nuevas dentro de un ciclo congelado; nunca regeneres un almacén de ArchUnit para tapar una violación. Corré `ArchitectureTest`, `QualityRulesTest` y `ModularityTest` antes de abrir el PR.
7. **Tests con efectos globales** (triggers, datos compartidos): limpieza en `finally`/`@AfterEach`.
8. **Verificá los hechos antes de afirmarlos.** Estado de un PR o de la CI: `gh pr view`/`gh run list`, esperando a que los checks existan. No te fíes de memoria ni de lo que dijo otro agente. La CI de GitHub SÍ corre en este repo.
9. **Un desvío de la spec se pregunta, no se decide.** Si encontrás una ambigüedad o una contradicción con una D-xxx, frená y preguntá al orquestador.
10. **Presupuesto:** leé solo tu fase, el resumen de facturación y los archivos que tocás; usá el índice `ab-backend-develop` (MCP codebase-memory) en vez de leer paquetes enteros; corré local solo compilar y tests focalizados. No esperes la CI: abrí el PR, reportá y frená. Al pasar 100k, avisá; al llegar a 250k, handoff.

## 3. Cómo se usa
- El orquestador pega la sección 2 al lanzar o reanudar cualquier agente implementador.
- Cada revisión (Opus/Sonnet) usa la sección 1 como lista de verificación: para cada categoría A–G pregunta si el diff repite el patrón.
- Se agrega acá cada patrón nuevo que aparezca en una revisión.

## Adenda 15-oct (noche)

- **H. Un trigger o constraint nuevo rompe a todos los que siembran esa tabla.** Antes de empujar, buscar con grep e índice de código todos los sembradores (`save`, `insert into`, fixtures compartidos como `BillingTestFixtures`) y correr esas clases. Caso #236: 27 errores en 9 clases tras el trigger de fuentes de V117.
- **I. Correr TODO el paquete `architecture/` en local,** no solo `ArchitectureTest`: `TestSuiteRulesTest`, `QualityRulesTest`, `SurefireDiscoversEveryTestClassTest`, `StateTransitionCoverageTest`, con `allowStoreUpdate=false`. Caso #237: tests nuevos con procesos globales sin acotar rompen `testsDoNotRunGlobalProcessesUnscoped` solo en CI.
- **J. Clases nuevas de operación/policy/evento regeneran `docs/billing/policy-catalog.md`** y métodos públicos nuevos en `Invoice` chocan con `IssuedInvoiceImmutabilityTest`. Antes de empujar correr `billing/catalog/` y `billing/invoice/domain/` completos. Caso #240: 3 tests rojos solo en CI.
