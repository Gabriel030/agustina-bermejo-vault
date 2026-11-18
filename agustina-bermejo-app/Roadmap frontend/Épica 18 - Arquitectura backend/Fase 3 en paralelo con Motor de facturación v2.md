---
proyecto: agustina-bermejo-app
tipo: análisis de planificación
estado: propuesta (a aprobar por Gabriel)
fecha: 2026-10-07
---

# Fase 3 en paralelo con Motor de facturación v2

Pedido de Gabriel del 2026-10-07 (D-179, B-178): evaluar qué partes de la [[Plan de implementación - Modularización|Fase 3 (Spring Modulith)]] pueden avanzar en paralelo con el [[Propuesta - Motor de facturación v2|Motor de facturación v2]] sin chocar con billing, cuáles conviene esperar y cuáles conviene **adelantar** porque el v2 las necesita. Contexto: D-178 ya adelantó el registro de eventos de Spring Modulith a la V2-00c.

Fuentes: los nueve documentos de `Fase 3 - Modularización con Spring Modulith/Plan de implementación/`, [[Fase V2-00 - Registro de decisiones y validaciones de configuración]], [[Arquitectura y patrones - Motor de facturación v2]], §14 de la propuesta y `origin/develop` del 2026-10-07.

## Estado de partida (verificado)

- Requisitos de la Fase 3 ya cumplidos en `origin/develop`: 18.2 (#140) y 18.3 (#150) para M0; los Value Objects 18.1, 18.4 (#145), 18.5 (#147), 18.6 (#144) y 18.7 (#143) para M3; 18.4 y 18.5 para F1. Los paquetes de primer nivel ya son solo features más `config` y `shared`.
- No hay Outbox propio en el código: `git grep -i outbox origin/develop -- backend docs` no devuelve nada. Hoy hay cuatro `@TransactionalEventListener(AFTER_COMMIT)` en memoria (`identity/service/IdentityEmailDispatcher.java:16,21`, `billing/service/ChargesOnReactivationListener.java:26`, `billing/service/YearBillingConfiguredListener.java:34`) y dos `@EventListener` síncronos (`notification/NotificationDispatcher.java:21`, `evaluation/service/CourseworkConditionRecalculator.java:15`). El "Outbox" existía solo como diseño de la V2-00c, que D-178 reemplazó por el registro de Spring Modulith.
- V2 en curso: V2-00a programándose (toca `pom.xml`, `docs/context/backend.md`, `ArchitectureRules`/`ArchitectureTest`, V88). Próximas: V2-00b (V89, `billing.configuration`, puerto en `academicstructure`), V2-00c (V90, registro de eventos y pipeline), V2-01/V2-02 (recrean las tablas de facturación y renombran billing, §3.3 del glosario).
- Los documentos de la Fase 3 no tienen estimación de tokens. Las de la tabla son **del orquestador, sin medir**.

## Paso por paso

| Paso de la Fase 3 | Decisión | Motivo | Riesgo de choque | Mitigación | Estimación (sin medir) |
|---|---|---|---|---|---|
| **M0** Fundaciones (BOM, `package-info` por módulo, `ModularityTest` con línea base, `Documenter`, `modules.md`) | **Adelantar**, apenas mergea V2-00a | Sin `ModularityTest`, cada fase V2 puede agregar accesos nuevos de billing a internos de enrollment o identity que después M5 tiene que cortar; con la línea base, ninguna violación nueva entra. Además deja declarada la interfaz `billing.events` (API pública de billing, D-178) y habilita `@ApplicationModuleTest`/`Scenario` para los tests de la V2-00c | `backend/pom.xml` y `src/test/.../architecture/` los toca V2-00a; `modulith-baseline/billing.txt` cambiaría en cada PR de V2-01/V2-02, porque mover o renombrar una clase cambia el texto de sus violaciones y el test las leería como nuevas | Arrancar después del merge de V2-00a. Para billing (y enrollment, que V2 toca), `ModularityTest` compara **cantidad por módulo destino** (billing → enrollment ≤ N), no líneas exactas, hasta que mergee V2-02; los demás módulos, por línea. En billing, `@NamedInterface("api")` solo en `billing.events` (y `billing.api` cuando exista), no en `billing.usecase`, que V2-02 mueve. M0 **no** edita `backend.md` (es de V2-00a) | ~180k |
| **M1** Infraestructura de eventos | **Adelantada dentro de V2-00c** (D-178) | El registro de eventos es la etapa 4 del pipeline v2. En la 1.4 el registro intercepta todo `@TransactionalEventListener`, así que agregar la dependencia obliga a convertir en la misma fase los eventos de email de identity (paso 7 de M1) y `SuspensionLiftedEvent` | `pom.xml`, `application*.properties` y `shared/` son archivos calientes de M0/M1 | V2-00c pasa a ser dueño de esos archivos mientras corre. Opción recomendada: partir V2-00c en **V2-00c1 "Registro de eventos"** (= M1 completo, corre en paralelo con V2-00b) y **V2-00c2 "Pipeline de 4 etapas"**. De M1 no queda nada pendiente salvo el texto para `modules.md`, que incorpora M6 | V2-00c sube de ~230k a ~300k (c1 ~120k, c2 ~200k) |
| **M2** Tests de caracterización P1 (acceso), P3 (organización académica), P4 (cursada y evaluación) | **Paralelo**, después de M0 | Solo crean archivos nuevos en `src/test/.../characterization/<proceso>/` y no tocan facturación | P3 incluye "curso con precio → revisión de precio en billing" | Ese caso verifica solo por HTTP (respuesta del endpoint), sin leer tablas de billing, para no romperse con V2-01/V2-06 | ~100k cada uno |
| **M2** P2 (captación e inscripción con matrícula), P5 (cobranza), P6 (excepciones y egreso) | **Esperar** a V2-05 (P2) y a V2-11b (P5, P6) | Caracterizan comportamiento que el v2 cambia a propósito: tablas recreadas (V2-01), sin pagos parciales, `PAYMENT_UNDER_REVIEW`, fin de la baja directa por mora (V2-00b), deuda viva tras la baja (V2-03). La regla 6 de la Fase 3 los hace intocables, y cada fase V2 los tendría que reescribir | Escritos hoy, bloquean o se reescriben en cada PR de V2 | Escribirlos sobre el comportamiento v2 ya estable. Hasta entonces, la red de seguridad de billing son los tests del v2 (matriz D-xxx, `ChargeSequenceTest`, V2-12) | ~120k cada uno |
| **F0** Estructura base del front | **Paralelo, ya** | Solo front (`routes/`, ESLint, `package.json`, carpetas vacías). Depende de M0 solo por los nombres de módulos, que ya fija el plan | V2-00b cambia el área de error del formulario de años lectivos (`features/gestion-academica/`) | F0 no mueve páginas; se rebasa sin conflicto | ~100k |
| **M3a** Reubicación sin billing (filas 1, 4, 5, 6, 9, 11 y 12 de M3; eventos de `notification/` que publican módulos que no son billing) | **Paralelo** con V2-01/V2-02, después de M0 y de M2.P1/P3/P4 | No tocan clases de billing; Fowler Move Class guiado por la regla de capas | La fila 1 (`Institution` → identity) cambia imports en muchos archivos, quizás alguno de billing | Si un import de billing cambia, ese PR se mergea en una ventana sin PR de V2 abierto (lo coordina el orquestador); imports, no lógica | ~200k |
| **M3b** Reubicación con billing (filas 2, 3, 8 y 10; eventos que publica billing) | **Esperar** a V2-02 (renombres) y, para las filas 2 y 3, a V2-09 y V2-06 | V2-01/V2-02 recrean `Invoice` y renombran según el glosario; mover antes es hacer el trabajo dos veces | Contradicción de diseño en la fila 2 (ver "A resolver") | Lo que el v2 ya rehace (endpoints de facturas, eventos de billing) nace directamente en su lugar final dentro de cada fase V2; M3b queda para el remanente | ~120k |
| **M4** APIs públicas de identity, academicstructure, attendance, evaluation y graduation | **Paralelo**, después de M3a | Cada paquete solo crea contenido nuevo en `<módulo>/api` y `events` de su propio módulo | M4.graduation publica la verificación de deuda, que consulta billing | M4.graduation publica solo lo propio; la consulta de deuda (`DebtQueries`) la publica billing | ~100k cada uno |
| **M4.billing** y la parte de **M4.enrollment** que escribe el estado de cobranza | **Absorber en el v2** + remanente después de V2-09 | El v2 diseña la API pública de billing (eventos en `billing.events` desde V2-00c, consultas de deuda con la deuda viva de V2-03, estado de pago de la inscripción en V2-09) | Dos diseños paralelos de la misma API | Cada spec V2 que cree una consulta o evento usado por otro módulo lo pone en `billing.api`/`billing.events`; el remanente de M4.billing se re-especifica después de V2-09 | ~80k de remanente |
| **F1** Front por módulo, salvo billing | **Paralelo**, después de F0 | Solo front; 18.4 y 18.5 ya mergeadas | `useAlumno`/`useDirector` mezclan módulos | Convención existente de F1 (copiar, no borrar; F1.workspace borra) | ~60–120k cada uno |
| **F1.billing** | **Absorber en V2-14/15/16** | Esas fases rehacen las pantallas de pagos, facturación y finanzas; moverlas antes es churn | — | V2-14/15/16 nacen en `features/billing/` | 0 aparte |
| **M5** attendance y evaluation | **Paralelo**, después de M4 de sus proveedores | Según la matriz de la Fase 3 no usan billing | — | — | ~150k cada uno |
| **M5** identity, academicstructure, graduation, announcement, notification | **Esperar** el remanente de billing (M3b, M4.billing) | Todos tienen accesos a billing: identity 23, academicstructure 24, graduation 14, announcement 8, notification 21 | — | Cortar primero lo que no es billing en un PR y lo de billing después, si el orquestador quiere avanzar | ~150k cada uno |
| **M5** enrollment y billing | **Esperar** a V2-11b | Son los cortes grandes (enrollment → billing 175; billing → enrollment 334) y el v2 reescribe casi todo billing | Máximo | Con el v2 terminado, el corte se hace sobre el modelo nuevo | ~400k y ~350k |
| **M6** Cierre (`verify()` obligatorio, lint del front en error) | **Esperar** a todo lo anterior | Es el cierre | — | — | ~100k |

## A resolver con Gabriel antes de seguir

**Resueltos el 2026-10-07:** punto 1 (listeners async en billing) → D-183; punto 2 (notificaciones in-app) → D-184; punto 3 (ubicación de `EnrollmentPaymentStatus`, fila 2 de M3) → D-185. Ver [[Registro de decisiones de facturación]].

1. **Listeners async en billing.** M1 (regla 8) y M5 dicen "ningún `@ApplicationModuleListener` en billing ni en enrollment: plata e inscripción no se procesan async". La V2-00c, con D-178, pone los efectos de post de billing en listeners async; uno es la emisión de lo pendiente al configurar el año, que hoy ya corre después del commit (`YearBillingConfiguredListener.java:34`) y crea facturas. Propuesta: permitir `@ApplicationModuleListener` en billing **solo** para los listeners de post, que son idempotentes. Registrar un pago, imputar y levantar la suspensión siguen síncronos. En la spec quedó como regla 15 de [[Arquitectura y patrones - Motor de facturación v2]] §6, "a confirmar".
2. **Notificaciones in-app: ¿síncronas o en el post?** El plan de la Fase 3 dice "notificaciones in-app: evento síncrono, atómicas con el cambio de negocio", y la arquitectura v2 (§4, aprobada antes de D-178) las pone en la etapa de post, después del commit. Opciones: (a) para billing gana el v2: la in-app de facturación es un listener de post reintentable; (b) gana la Fase 3: la in-app de facturación es `@EventListener` síncrono dentro de la etapa de procesamiento, y solo email, WhatsApp, auditoría y AFIP van al post. Recomendación: (a), porque un fallo de notificación no debe revertir un cobro, y es lo que ya dice §4.
3. **Dónde vive el estado de cobranza de la inscripción.** La fila 2 de M3 mueve `EnrollmentBillingStanding` a `enrollment.entity`, mientras que la arquitectura v2 (§1) pone `EnrollmentPaymentStatus` en `billing.collections` (V2-09). Hay que elegir uno antes de escribir la spec de V2-09.

## Orden propuesto

Restricciones: un solo CI a la vez (semáforo), 2 o 3 agentes simultáneos, y el camino crítico del v2 (V2-01 → 02 → 03 → 04 → 05 → 11a → 11b → 12) siempre tiene prioridad en el semáforo.

| Tramo | Agente 1 (camino crítico v2) | Agente 2 | Agente 3 (front o tests, CI liviano) |
|---|---|---|---|
| Ahora | V2-00a (en curso) | — | **F0** |
| Tras V2-00a | V2-00b | **M0** | F0 (sigue) |
| Tras M0 | V2-00c1 (registro de eventos = M1) y después V2-00c2 (pipeline) | **M2.P1**, después **M2.P3** | **M2.P4** |
| Con V2-01 | V2-01 | **M3a** | **F1** (módulos sin billing, uno por vez) |
| Con V2-02 | V2-02 | **M4** identity, academicstructure, attendance, evaluation, graduation (uno por vez) | F1 (sigue) |
| Con V2-03 a V2-05 | V2-03 → 04 → 05 | **M5** attendance, evaluation; después M2.P2 (tras V2-05) | F1 (cierra, salvo billing) |
| Con V2-06 a V2-11b | V2-06, 09, 10, 11a, 11b (con V2-07/08 en el agente 2 cuando toque) | M3b y el remanente de M4.billing/M4.enrollment (tras V2-09) | — |
| Tras V2-11b | V2-12, V2-13 | M2.P5 y M2.P6; después M5 identity, academicstructure, graduation, announcement, notification | V2-14/15/16 (incluyen F1.billing) |
| Final | — | M5.enrollment → M5.billing (coordinación de su documento) | — |
| Cierre | **M6** | — | — |

Notas del orden:
- M0 antes que V2-00c, para que la V2-00c solo agregue `spring-modulith-starter-jdbc` sobre el BOM que ya puso M0 y pueda usar `@ApplicationModuleTest`/`Scenario`. Si M0 se demora, V2-00c agrega el BOM (está escrito así en su spec) y M0 lo reutiliza.
- V2-00c1 puede correr en paralelo con V2-00b: sus archivos no se pisan (pom, properties, `shared/event`, `config`, eventos de identity, `SuspensionLiftedEvent` contra `billing.configuration`, Policies y el puerto en academicstructure). Solo comparten la numeración de Flyway (V89/V90), que el orquestador asigna al mergear.
- Los paquetes de tests (M2) y de front (F0, F1) usan menos el semáforo de CI del backend, aunque cada uno corre `./mvnw verify` o el lint y los tests del front antes del PR.
- Fase 5: Q1 (pasarela USD) seguía esperando "M5 de billing"; con este orden queda detrás de V2-04/V2-05, que ya traen el puerto de pasarelas.

## Cambios que este análisis pide en otros documentos

No se aplicaron. Los hace el orquestador, que está reorganizando esos documentos:
- [[Tablero de ejecución]]: reflejar M1 como "adelantada en V2-00c (D-178)", V2-00c en ~300k (o partida en c1/c2), M0 y F0 como 🟢 cuando Gabriel apruebe este orden, y el tramo de la Fase 3 que corre en paralelo.
- [[Plan de implementación - Base compartida]]: si lista la V2-00c con "Outbox", pasa a "registro de eventos de Spring Modulith (D-178)".
- [[Plan de implementación - Modularización]]: tabla de olas (M1 absorbida, M3 partida en M3a/M3b, F1.billing absorbida por V2-14/15/16), la regla nueva de M1 sobre listeners async en billing (punto 1 de "A resolver") y la línea "Notificaciones in-app" (punto 2).
- [[Fase M0 - Fundaciones de Spring Modulith]]: comparación por cantidad para billing y enrollment hasta V2-02; `@NamedInterface("api")` de billing fuera de `billing.usecase`.
