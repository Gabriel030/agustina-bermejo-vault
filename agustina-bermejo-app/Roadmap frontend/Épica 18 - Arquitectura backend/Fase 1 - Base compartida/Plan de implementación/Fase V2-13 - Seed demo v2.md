---
proyecto: agustina-bermejo-app
tipo: fase
estado: lista para 13a; 13b-13d con dependencias (ver "Depende de")
actualizada: 2026-11-07
---

# Fase V2-13 — Seed demo v2 mantenido en develop

Parte de [[Plan de implementación - Base compartida]] y fase V2-13 del [[Tablero de ejecución]]. **Lectura obligatoria antes de implementar:** [[Arquitectura y patrones - Motor de facturación v2]], [[Estrategia de pruebas - Motor de facturación v2]] y [[Definition of Ready del motor (7-nov)]]. Decisiones: [[Registro de decisiones de facturación]] (D-056, D-226, D-449, D-474/D-475, D-512 a D-519). **Nunca se contradicen.**

**Qué cambió el 7-nov (esta reescritura):**
- **Q13-1 decidida por Gabriel: sí.** El seed rico (hoy solo en `origin/demo/seed-data-v2`, último commit `f5ab185f`) se trae a develop como paquete `config/demo/` con `@Profile("demo")`. Deja de ser cierto "la rama nunca se mergea" de la memoria `project_entorno_demo` (hay que actualizarla al mergear 13a).
- La spec anterior ignoraba que develop ya tiene `config/DemoEducationalSeedRunner` (perfil `local & demo`, orden 20, siembra **por API HTTP** con `config/infrastructure/DemoApiClient`, arreglado en #723 para reutilizar el ciclo activo). Se decide su destino abajo.
- Los jobs legados que usa `DemoBillingSeeder` de la rama (`MonthlyInstallmentIssuanceJob`, `InvoiceOverdueSweepService`) están borrados por V2-11 (D-449). Hay que reemplazarlos por `NightlyBillingRunner.runNightlyBillingSteps(date, trigger)` y `MonthlyInvoiceRunExecutor` (lo que dispara `MonthlyInvoiceIssuanceJob`).

**Verificación:** leí con `git show`/`git grep` la rama y `origin/develop` (`4338f547`, #723). **No corrí Maven ni el seed**; los tiempos (6–11 min académico + 2–3 min facturación) salen del `demo.md` de la rama y no están medidos por mí. Rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

**Valor que entrega:** un comando levanta una institución completa y coherente, cada perfil ve datos de facturación generados por el motor v2 real, y un test avisa el mismo día en que un cambio rompe el seed (hoy se descubre semanas después, al rebasear la rama).

## Entregas (4 paquetes, cada uno ≤100k tokens y con algo observable)

| # | Paquete | Qué se ve al mergear | ~tokens |
|---|---|---|---|
| 1 | **13a** Seed académico + reloj + humo en develop | `SPRING_PROFILES_ACTIVE=local,demo` levanta 7 carreras, 7 cursos, comisiones, alumnos, docentes, inscripciones, notas, asistencia; los 5 `.demo` entran con `Test1234`; un test falla si el seed se rompe | 70k |
| 2 | **13b** Línea de tiempo de facturación por el motor v2 | Cuotas de marzo a hoy emitidas por la corrida mensual real y la noche real; pagos en efectivo; facturas PAID/PENDING/OVERDUE/PARTIALLY_PAID y recargos | 75k |
| 3 | **13c** Escenarios de plata | Transferencias, reembolsos, contracargos, descuentos/becas, baja con deuda, avisos; los disponibles al mergear (Q13-6) | 60k |
| 4 | **13d** Auditoría SQL, guía de demo, arranque documentado | `demo-auditoria.sql` en develop corrida por un test; `docs/context/demo.md` con guion por rol | 30k |

Si 13a o 13b midiendo superan 100k, se parten antes de lanzar (no se acepta pasar el corte: tope duro 150k, regla de `feedback_limites_tokens_28oct`). Reglas de código del `CLAUDE.md`: identificadores en inglés, **cero comentarios/javadoc**, tests en inglés; strings de log y nombres visibles de escenarios en castellano.

## Depende de

| Paquete | Necesita | Estado al 7-nov |
|---|---|---|
| 13a | nada de V2 | listo |
| 13b | V2-11a (`NightlyBillingRunner`) y V2-11b (`MonthlyInvoiceRunExecutor`, modo REVIEW con aprobación de borradores #664/#712) | mergeado en develop (verificado: `NightlyBillingRunner.java:38`, `MonthlyRunDraftReviewer.approveDraftsOfRun`, `MonthlyInvoiceRunController` `POST /{id}/draft-invoices/approvals`). Listo |
| 13c | 13b; V2-04c (comprobantes, reembolsos, contracargos); V2-07 (descuentos/becas); V2-08c-pago (anual, **falta** según DoR del motor); V2-18 (avisos) | cada escenario se activa por flag de disponibilidad (Q13-6) |
| 13d | 13a, 13b, 13c | |

Orden: 13a → 13b → 13c → 13d. 13a y 13b se pueden lanzar ya.

## Decisiones de esta spec (técnicas, no contradicen el Registro)

1. **El seed no inserta facturas, pagos ni recargos con SQL**: todo estado de plata lo produce el motor. Única excepción: `price`/`price_version` si el servicio de precios no ofrece caso de uso (se anota en la nota del paquete).
2. Todo usuario `.demo` conserva `Test1234` (memoria `reference_usuarios_prueba`).
3. El reloj del seed es `ApplicationTime` (nunca `LocalDate.now()`).
4. Idempotente: segundo arranque no duplica (guard por marcador, ver D1).
5. Pasarelas: solo pagos simulados, nunca llamadas reales (D-226).

### D1. Destino de `DemoEducationalSeedRunner`: CONVIVIR (recomendado), absorber como fallback

Hechos verificados en develop: el runner siembra por API (valida contratos HTTP reales) un caso mínimo con nombres "(Demo)": carrera "Tecnicatura en Gestión Cultural (Demo)", "Tecnicatura en Producción Escénica (Demo)", curso "Taller de Fotografía Digital (Demo)", ciclo "Ciclo lectivo 2026 (Demo)". **Dependen de esos nombres**: `docs/context/test-users.md:37-48`, `e2e/fixtures/academic.js:3`, `e2e/specs/demo/enrollment.spec.js:79`, `DemoEducationalSeedIT`, `DemoEducationalSeedRunnerTest`, y las cuentas `alumno.egreso.demo`/`alumno.cursos.demo` creadas por `identity/service/DemoLearnerAccountsSeeder` (orden 10).

| Opción | Costo | Riesgo |
|---|---|---|
| **Convivir** (recomendada): el runner API queda **intacto**; el seed rico corre después (orden 100) y reemplaza su guard `institutionRepository.count() > 0` por un marcador propio (existe la carrera "Profesorado de Educación Inicial" del catálogo rico) | mínimo: 0 cambios al runner, e2e y test-users siguen válidos | colisión de personas/ciclo entre ambos (ver abajo) |
| Absorber: borrar el runner y portar sus 3 escenarios al seed rico | rehacer e2e/fixtures/test-users y perder la validación por API | alto, ya hay e2e apoyados en eso |

Justificación: es lo más simple porque no rompe a nadie que ya depende del runner. Condiciones que 13a debe cumplir (con test):
- `DemoPeopleSeeder` pasa a **find-or-create por `username`** (hoy el seed de la rama asume base vacía; `LocalSeedRunner` y `DemoLearnerAccountsSeeder` ya crean `alumno.demo`, `docente.demo`, etc.). Es también la respuesta a Q13-9: una sola contraseña `Test1234` (constante compartida), sin `username` duplicado.
- El ciclo: si ya existe un ciclo activo (el del runner o el de #723), el seed rico lo **reutiliza**, no abre otro.
- **Primera tarea de 13a (spike ≤10k tokens, antes de portar nada):** arrancar sobre base vacía con `local,demo`, con el runner API + el rico, y verificar que no hay violaciones de unicidad. Si el spike muestra que la convivencia no es viable, se vuelve a esta tabla y se pregunta a Gabriel (no se absorbe por cuenta propia).

### D2. Reemplazo de los jobs legados (13b)

`DemoBillingTimelineSeeder` reemplaza a `DemoBillingSeeder`. Llama a los **mismos puntos de entrada que el cron**:

```
travel(anchorStart): publica configuración (mora, avisos, calendario por carrera, issuanceMode)
for month in FIRST_MONTH..lastMonthOfAnchor:
    for day in month:
        clock.travelTo(day, 03:00)
        nightlyBillingRunner.runNightlyBillingSteps(day, NightlyBillingTrigger.MANUAL)
        if day == issuanceDay(month):
            monthlyInvoiceRunExecutor.runMonthlyInvoicesOnIssuanceDay(day, MonthlyInvoiceRunTrigger.MANUAL)
            if run.status == AWAITING_REVIEW: approve drafts (D3)
        if day == paymentDay(month): payments via BillingOperationPipeline
```

- `MonthlyInvoiceIssuanceJob.run()` es solo el `@Scheduled` (cron `0 0 4 1 * *`); el seed llama a `MonthlyInvoiceRunExecutor` (que es lo que el job invoca) porque el job no recibe la fecha. Verificar al implementar si `MANUAL` es el trigger correcto o hay uno de seed (no verificado el enum completo).
- `NightlyBillingRunner.runNightlyBillingSteps` devuelve `Optional<Long>` vacío si la fecha ya está registrada: eso hace al seed idempotente por noche.
- Noches: no se simulan las ~300 de 10 meses en el dataset de CI (Q13-4); en la demo completa, una por día solo entre días 1-25 y desde el día 20 (mora) si la medición lo exige. Medir primero (primer entregable de 13b: tiempo de una noche contra la base sembrada; si >2 s se decide el muestreo con Gabriel).
- Se reutiliza de la rama: `Behavior` (6 conductas de pago), `assignBehaviors`, `payOnTime`, `studentsOf`, `publish(...)` de configuración, lógica de planes de pago y cohortes. Se descarta todo uso de `MonthlyInstallmentIssuanceJob` e `InvoiceOverdueSweepService`.

### D3. Borradores con REVIEW vigente (#712, #664, D-512 a D-519)

Con la configuración en modo REVIEW la corrida termina en `AWAITING_REVIEW` con facturas en borrador, no emitidas. Decisión: **el seed configura DIRECT por defecto** para la línea de tiempo masiva (menos pasos, más barato) **y siembra 1 o 2 meses (los últimos) en REVIEW** para que el director vea el flujo de revisión. Para esos meses el seed aprueba **por el mismo camino que el endpoint**: `MonthlyRunDraftReviewer.approveDraftsOfRun(monthlyRunId, invoiceIds, idempotencyKey, actor)` (con `DraftInvoiceApprovalOperation` por el pipeline), con un actor DIRECTOR/ADMINISTRATIVO; el último mes se deja **en borrador sin aprobar** para que se vea la pantalla de borradores pendientes. El `idempotencyKey` es determinístico (`seed-{period}`). Si el resolvedor `EffectiveMonthlyInvoiceIssuanceModeResolver` exige configuración publicada (fail-closed a REVIEW sin config, fix `043ca470`), el seed la publica antes de la primera corrida.

### D4. Reloj `DemoClock` y colisión con `ClockConfig`

Hecho: `shared/time/ClockConfig` (`@Profile("!test")`) ya define el bean `clock`; el `DemoClock` de la rama también se llama `clock` bajo `@Profile("demo")` → colisión de bean. Solución mínima: `DemoClock` se registra con nombre propio y `@Primary` en `DemoClockConfig` (`@Profile("demo")`), y `ClockConfig` queda como está (el `ApplicationTime.useClock` lo llama el último en registrarse; el test lo verifica). Alternativa si el orden no es determinista: cambiar `ClockConfig` a `@Profile("!test & !demo")` (toca `shared`, 1 línea; se avisa en el PR). Test obligatorio `demoClockIsNotLoadedWithoutDemoProfile` (contexto sin `demo`: no existe bean `DemoClock` y `ApplicationTime.today()` sigue la hora real) y su inverso `demoClockIsLoadedWithDemoProfile`.
Seguridad de producción: `@Profile("demo")` solo; el humo arranca además un contexto con perfil `prod`/sin `demo` y falla si existe cualquier bean `Demo*` (test `noDemoBeanIsLoadedWithoutDemoProfile`).

### D5. Dataset reducido (CI) vs completo (nocturno)

Propiedad `demo.dataset` = `full` (default con perfil `local,demo`) | `ci` (la fija el test). El `ci` = 2 carreras, 1 curso, 12 alumnos, 3 meses de facturación (últimos del ancla), cohorte y 4 conductas de pago. Objetivo ≤3 min (a medir, no verificado). El `full` = el de la rama (7 carreras, 7 cursos, ~38 alumnos, historia 2023, 22 comisiones del docente, marzo a la fecha). Mismo código, solo cambia el `DemoCatalog` y el rango de meses; el humo prueba los mismos puntos de entrada en ambos. El "nocturno" no existe como CI hoy (GitHub no arranca jobs, `project_ci_sin_minutos_actions`): se corre `-Dtest=DemoFullSeedIT` (tag `demo-full`, excluido del build normal) a mano antes de cada PR `release/*` y se registra el resultado en el handoff del release. Decisión Q13-2.

### D6. Spring Modulith: violaciones esperadas

Hecho: el seed de la rama importa clases internas (entity/repository) de casi todos los módulos. Conteo de imports de la rama por paquete destino (todos `config.demo -> módulo.paquete`): `academicstructure.entity` 58, `enrollment.entity` 33, `academicstructure.repository` 24, `evaluation.entity` 19, `billing.payment` 17, `identity.entity` 15, `billing.configuration` 12, `billing.operation` 11, `enrollment.repository` 10, `identity.repository` 8, `evaluation.repository` 8, `billing.discount` 7, `announcement.entity` 7, `graduation.entity` 6, `billing.entity` 6, `attendance.entity` 6, `billing.note` 5, `billing.repository` 4, más `notification`, `billing.usecase/service/invoice/collections`, `evaluation.service/dto`, `enrollment.service`, `identity.service`.
`config` no tiene restricción de salida (`docs/context/modules.md`), pero depende de "non-exposed type" internos: `ModularityTest` + `ViolationSnapshotTest` comparan contra la línea base congelada (`backend/src/test/resources/archunit-frozen/`, 39 archivos) y **fallan por violaciones nuevas**.
Estrategia de menor costo, en orden:
1. **Preferir `api`/`model`/`events`** ya expuestos (entidades `model`: `Person`, `Student`, `Institution`, `Program`, `Course`, `Subject`, `SubjectSection`, `Term`, etc. son legales). Los casos de uso del seed usan los especialistas de `api`.
2. Para lo que no está expuesto (repositorios de `enrollment`, `evaluation`, `billing`, `attendance`, `graduation`, `announcement`): **sembrar por los servicios públicos que usa el controller** (como ya hace `GradeItemService.loadProgramEnrollmentGrade`) o por `BillingOperationPipeline`; no por repositorios.
3. Lo que no se pueda, se **cuenta** y se informa al usuario. **Subir la línea base requiere autorización explícita de Gabriel (pregunta Q13-11); este documento NO la asume.** Si no hay autorización, 13a-13c no mergean con violaciones nuevas y el trabajo extra de la estrategia 2 entra en el presupuesto del paquete.
Tarea de 13a: correr `ModularityTest` con el seed portado y listar el diff exacto de violaciones nuevas **antes** de tocar nada; ese listado se pega en el PR y es lo que se pide a Gabriel.
Alternativa a plantear si el diff es grande: mover el seed a un módulo propio `demo` declarado en la capa más alta (como `academicrecord`, "módulo de composición que puede usar a todos"), con dependencias declaradas: evita violaciones sin subir la línea base, pero cambia `modules.md` y ADR 0002 (decisión de Gabriel).

### D7. Fallos y observabilidad

Un paso o escenario que falla **no se traga**: acumula el error y el runner lanza excepción al final (la aplicación no levanta en `demo`). Logs: un `INFO` por paso `Seed demo: <paso> ok en <ms>`, un `WARN` por escenario fallido con causa, resumen final con conteos (facturas por estado, comprobantes, reembolsos). Sin métricas.

## Flujos y criterios de aceptación

- **F1 Levantar la demo:** un comando, base vacía → carga todo; entra con los 5 `.demo` o `nombre.apellido`/`Test1234`; segundo arranque: log "ya hay datos", sin duplicados.
- **F2 Facturación por perfil:** Director (tablero, deuda, recargos, borradores pendientes, aprobaciones), Administrativo (comprobantes pendientes, "Mis pedidos"), Alumno (estado de cuenta según su conducta), Docente/Preceptor (sin plata, con comisiones/notas/asistencia).
- **F3 Detección temprana:** un PR que cambia una firma usada por el seed falla en el test de humo ese mismo día.
- Aceptación: facturas en `PAID`, `PENDING`, `OVERDUE`, `PARTIALLY_PAID`; ≥1 nota de débito de recargo; descuento y beca (si V2-07); cada mes sembrado con su `MonthlyInvoiceRun` y cada noche con su registro; `demo-auditoria.sql` todo en 0; ningún `Demo*` bean sin perfil `demo`.

## Patrones

- **Pipeline de pasos ordenados**: cada `Demo*Seeder` implementa `DemoSeedStep` (`order()`, `seed(DemoDataset)`); `DemoSeedRunner` los ejecuta. Reemplaza los dos runners con `@Order` 100/200 que dependen del orden de beans.
- **Command sobre el pipeline existente** para escenarios de plata (mismo `*Command` que un controller, por `BillingOperationPipeline`).
- **Reloj inyectable** (`DemoClock`) hasta que V2-12 traiga el suyo (Q13-7).
- **Builder de dataset** (`DemoDataset`) reutilizado.
- Naming descriptivo (`feedback_naming_descriptivo`): `DemoMonthlyBillingTimelineSeeder`, `DemoCashPaymentScenario`, nada de `process/apply` sueltos.

## Contenido por paquete

### 13a — Académico, reloj, usuarios, humo (≈70k)
1. Spike de convivencia (D1) y diff Modulith (D6) **primero**.
2. Copiar (no cherry-pick: la rama mezcla épocas) a develop: `DemoSeedRunner`, `DemoPeopleSeeder`, `DemoAcademicOfferSeeder`, `DemoEnrollmentSeeder`, `DemoEvaluationSeeder`, `DemoAttendanceSeeder`, `DemoAnnouncementSeeder`, `DemoApprovalSeeder`, `DemoEdgeCaseSeeder`, `DemoCatalog`, `DemoOutcome`, `DemoDataset`, `DemoClock`, `application-demo.properties`, servicio `postgres-demo` en compose (develop solo trae `docker-compose.yml` y `docker-compose.qa.yml`; hoy no hay `postgres-demo`) y adaptarlos a las clases de develop.
3. `DemoSeedStep` + registro; perfil `demo` (no `local & demo`); dataset `ci`/`full`.
4. Unificar creación de usuarios (find-or-create, constante compartida).
5. Excluido de 13a: nada de facturación (el `DemoBillingSeeder` no se copia).

### 13b — Línea de tiempo (≈75k)
D2 + D3. Publicación de configuración con `ConfigurationVersion.publish`; precios; 6 conductas de pago; efectivo por pipeline con `CashPaymentPreviewService`. Reescribe, no copia, `DemoBillingSeeder`.

### 13c — Escenarios (≈60k)
`DemoScenario` (nombre, rol actor, `requires` disponible?). Mapa:

| Escenario | Requiere | Disponible hoy |
|---|---|---|
| Transferencia pendiente/aprobada/rechazada; reembolsos en 4 estados; contracargo abierto y revertido | V2-04c | verificar al abrir |
| Cancelación y nota de crédito pedida/emitida | V2-04 | sí |
| Descuento por cohorte con cupo, beca 50 % | V2-07 | verificar |
| Pago anual | V2-08c-pago | **no** (falta) |
| Baja con deuda | existente | sí |
| Avisos de cobranza simulados | V2-18 | verificar |
| Recargo y pago parcial | V2-09 | verificar |
Cada escenario no disponible se omite con log y se agrega en un mini-paquete cuando mergee su fase (Q13-6). El de pasarela registra el pago de forma simulada.

### 13d — Auditoría y guía (≈30k)
`demo-auditoria.sql` a `backend/src/test/resources/`; el test la ejecuta con `JdbcTemplate` y afirma 0 por regla (contar las reglas al portar: la rama dice 33 en `demo.md`; la memoria dice 37; el archivo tiene 33 consultas aproximadas por grep, **a confirmar contando**). Reglas que dependan de tablas v1 se reescriben. `docs/context/demo.md` con comandos exactos, guion por rol y nota "la rama `demo/seed-data-v2` queda obsoleta".

## Tests (Definition of Ready: casos concretos y tamaño por paquete)

Convenciones: `docs/context/testing.md`. Una sola `@SpringBootTest` con Postgres real y `demo.dataset=ci` por paquete; los tests leen su resultado (no re-siembran).

### 13a (paquete `config.demo`)
| Test | Nivel | Verifica |
|---|---|---|
| `seedCreatesInstitutionWithPlannedProgramsAndCourses` | integración | cantidades del dataset `ci` |
| `seedCreatesAllFiveDemoUsersWithKnownPassword` | integración | login de los 5 con `Test1234` |
| `seedRunsOnlyOnceWhenMarkerAlreadyExists` | integración | segundo `run` no cambia conteos |
| `everySeedStepIsRegisteredInRunner` | unitario | cada `DemoSeedStep` está en la lista |
| `demoUsersAreNotDuplicatedWithLocalSeedRunner` | integración | con `local,demo` no hay `username` duplicado |
| `richSeedCoexistsWithEducationalSeedRunner` | integración | con ambos activos: sin violación de unicidad y ciclo reutilizado |
| `academicStatesComeFromEvaluationEngineNotFixedByHand` | integración | condición académica = motor |
| `demoClockIsNotLoadedWithoutDemoProfile` / `demoClockIsLoadedWithDemoProfile` | integración (contexto) | D4 |
| `noDemoBeanIsLoadedWithoutDemoProfile` | integración | ningún bean `Demo*` sin perfil |
| `modularityViolationsDoNotGrowBeyondBaseline` | arquitectura | `ModularityTest`/`ViolationSnapshotTest` en verde (o diff autorizado, Q13-11) |

### 13b (paquete `config.demo.billing`)
| Test | Nivel | Verifica |
|---|---|---|
| `seededMonthsHaveOneMonthlyInvoiceRunEach` | integración | un `MonthlyInvoiceRun` por mes |
| `seededNightsHaveOneNightlyRunEach` | integración | un registro de noche por fecha |
| `invoicesAppearInPaidPendingOverduePartiallyPaid` | integración | los 4 estados |
| `lateFeeDebitNotesAreGeneratedByNightlyRun` | integración | notas de débito por el motor |
| `neverPayerAccumulatesOverdueAndLateFees` / `alwaysOnTimeStudentHasNoLateFees` | integración | patrón por conducta |
| `noInvoiceIsInsertedOutsideTheEngine` | integración | toda `invoice` referencia una corrida u operación |
| `reviewModeMonthsEndApprovedAndLastMonthStaysInDraft` | integración | D3 |
| `draftApprovalUsesDeterministicIdempotencyKey` | integración | reintento no duplica |
| `seedIsReproducibleWithSameAnchorDate` | integración | mismos conteos |
| `seedFailsFastWhenNightlyRunEndsWithErrors` | integración | D7 |
| `seedDoesNotReferenceRemovedLegacyJobs` | arquitectura (ArchUnit) | ningún `Demo*` depende de clases borradas por V2-11 |
Cada test de plata lleva `@Tag("D-xxx")` con su decisión.

### 13c
| Test | Nivel | Verifica |
|---|---|---|
| `transferReceiptsExistPendingApprovedRejected` | integración | 3 estados |
| `refundsExistInEveryLifecycleState` | integración | 4 estados |
| `chargebackRevertedAndChargebackOpenBothExist` | integración | ambos |
| `scholarshipLowersInstallmentAmounts` / `cohortPromotionConsumesQuota` | integración | si V2-07 |
| `annualPaymentInvoiceExists` | integración | solo si V2-08c-pago mergeó |
| `collectionReminderDeliveriesAreCreated` | integración | si V2-18 |
| `failedScenarioFailsTheSeed` | unitario | acumula error y falla |
| `unavailableScenarioIsSkippedWithLog` | unitario | Q13-6 |
| `scenariosActAsTheirRole` | integración | `created_by` del rol esperado |

### 13d
| Test | Nivel | Verifica |
|---|---|---|
| `auditQueriesAllReturnZero` | integración | cada regla da 0 |
| `auditFileIsLoadedFromClasspath` | unitario | existe y no está vacío |
| `auditRuleCountMatchesDocumentedCount` | unitario | el número de reglas coincide con `demo.md` |

## Verificación manual (no la corre el agente salvo lo indicado)
1. Base vacía: `docker compose --profile demo up -d postgres-demo`, arrancar `local,demo`; log `Seed demo listo`.
2. Login por API de los 5 `.demo`. 3. Segundo arranque sin duplicados. 4. `demo-auditoria.sql` todo 0. 5. En navegador (no verificable por el agente): director en `/director/financiero`, administrativo en comprobantes, alumno en su estado de cuenta. 6. CI local completo antes del PR (Actions no arranca).

## Definición de hecho
- CI local en verde incluyendo `ModularityTest`; migraciones no tocadas (el seed no agrega tablas).
- `docs/context/demo.md` actualizado; memoria `project_entorno_demo` actualizada por el orquestador al mergear 13a (rama obsoleta; ver Q13-10).
- Obsidian: Tablero y "Deuda técnica" con lo que quedó fuera. Cada PR dice qué mide (tiempos de seed) y qué no pudo verificar.

## Riesgos y mitigaciones
| Riesgo | Mitigación |
|---|---|
| Convivencia con `DemoEducationalSeedRunner` choca (personas, ciclo) | Spike inicial de 13a + find-or-create + test `richSeedCoexistsWithEducationalSeedRunner` |
| Spring Modulith: decenas de violaciones nuevas desde `config.demo` | D6: usar `api`/servicios, diff exacto antes de codear, autorización explícita (Q13-11), alternativa de módulo propio |
| Seed académico 6–11 min inviable en CI | Dataset `ci` (D5), medir antes de fijar |
| `DemoClock` filtrado a producción | `@Profile("demo")` solo, tests D4, nunca `prod,demo` |
| Colisión de bean `clock` con `ClockConfig` | D4 |
| Las fases V2 siguen cambiando firmas | Es lo que el humo detecta; el seed llama los puntos de entrada del cron |
| Datos ricos tapan un bug del motor | Tests afirman estado del motor; noche con errores hace fallar el seed |
| 13b supera 100k | Se parte antes de lanzar (13b-1 timeline sin REVIEW, 13b-2 REVIEW/borradores) |

## Preguntas para Gabriel

**Cerradas (7-nov):** Q13-1 = sí (`config/demo/`, `@Profile("demo")`).

**Requieren tu decisión (opciones cerradas):**
- **Q13-2 ¿El humo corre en cada PR?** (a) dataset `ci` en la CI local de cada PR de backend + `full` a mano antes de cada release **[recomendada]**; (b) `ci` solo cuando el PR toca `billing/` o `config/demo/`; (c) nunca en PR, solo a mano. 
- **Q13-4 Tamaño de la demo completa.** (a) mantener el de la rama (7 carreras, 7 cursos, ~38 alumnos, desde 2023) **[recomendada]**; (b) achicarlo a la mitad para bajar de 6–11 min.
- **Q13-11 Modulith.** (a) no subir la línea base: se usan `api`/servicios (más costo en 13a) **[recomendada]**; (b) autorizás subir la línea base con el diff que muestre 13a; (c) módulo propio `demo` de composición (cambia `modules.md`/ADR 0002).
- **Q13-12 Destino del runner por API.** (a) convivir, runner intacto **[recomendada]**; (b) absorberlo y rehacer e2e/test-users.
- **Q13-5 Alcance de facturación.** (a) solo carreras 2026 como hoy; cursos con cuotas y alertas de configuración en un paquete 13e aparte **[recomendada]**; (b) todo dentro de 13b.

**Recomendación mía, sigo salvo que digas lo contrario:**
- Q13-3 Fecha ancla: fija (2026-10-31) para el humo y "hoy" real para la demo manual.
- Q13-6 13c se mergea con los escenarios disponibles; los demás van como mini-paquetes cuando mergee su fase (no bloquea).
- Q13-7 Reutilizar `DemoClock`; migrar cuando exista el reloj de V2-12.
- Q13-8 Escenario fallido aborta el seed siempre (D7).
- Q13-9 Unificar usuarios por find-or-create con constante compartida (D1).
- Q13-10 Al mergear 13a: crear tag `archive/demo-seed-data-v2` y borrar la rama; contar las reglas de auditoría al portar (33 vs 37).

## Brief para el agente de 13a
Ver la nota hermana en el handoff del orquestador (10 líneas); resumen: copiar `config/demo/` de `origin/demo/seed-data-v2` a develop adaptado, sin facturación, `@Profile("demo")`, spike de convivencia y diff Modulith primero, tests de la tabla 13a.

## Hallazgos de 13a-1 para 13a-2 (PR #729, 7-nov)
- **Contraseña de docentes extra:** los docentes creados por `POST /staff` tienen `username=DNI` y no `Test1234` (la API solo envía un código de reseteo por email). Solo `docente.demo` puede loguearse. Decidir en 13a-2 si alcanza con `docente.demo` o se amplía `LocalSeedRunner`.
- **Listado de alumnos:** los alumnos de `/auth/register` no tienen el rol ALUMNO hasta que se los inscribe (`StudentRoleGranter`), y `GET /students` solo lista los que lo tienen. 13a-1 resuelve ids recorriendo `GET /students/{id}` desde el mayor id listado; alternativa: un filtro en el listado (cambia contrato).
