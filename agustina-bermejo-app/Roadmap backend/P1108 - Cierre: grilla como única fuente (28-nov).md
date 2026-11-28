---
proyecto: agustina-bermejo-app
tipo: spec
epica: P1108
fecha: 2026-11-28
estado: borrador para revisión de Gabriel; sin código
base: origin/develop (28-nov, noche)
---

# P1108 — Cierre: la grilla de permisos como única fuente

Épica: #1108 «Roles y permisos». Decisión de Gabriel del 28-nov: la épica termina con la grilla como **única** fuente de autorización, **antes del primer despliegue**. El orden decidido es: (1) bloqueantes #1216, #1228, #1246 y #1254 (ya en curso con otros agentes; esta spec no los diseña, solo depende de ellos); (2) test de paridad de toda la matriz en lugar de observar en SHADOW, porque no hay tráfico real; (3) #1217 y #1247; (4) ENFORCE por defecto en todos los módulos; (5) borrado de `legacyRoles` y de los `@PreAuthorize` viejos, módulo por módulo, con revisión Opus.

## 0. Punto de partida verificado en el código

Todo lo de esta sección sale de `origin/develop`; al lado va cómo se obtuvo.

- **La compuerta** (`shared/permission/PermissionGate`) decide por cada rol del token: busca el modo de `(rol, módulo)` en el snapshot; en LEGACY usa la lista `legacyRoles` de la anotación, en SHADOW usa `legacyRoles` y registra la discrepancia con la grilla, en ENFORCE usa la grilla. El módulo es el prefijo del código del permiso (`attendance.record` → `attendance`). Lectura directa del archivo.
- **El default es LEGACY**: `PermissionSnapshot.modeOf` hace `getOrDefault(..., PermissionMode.LEGACY)`, y la columna `permission_module_mode.mode` tiene `default 'LEGACY'` (V285). Hoy la única fila sembrada por migración es `SUBDIRECTOR|document = ENFORCE` (V455). Verificado con `git grep -n "permission_module_mode" origin/develop -- backend/src/main/resources/db/migration`.
- **El bypass del Director**: `PermissionSnapshot.grants` devuelve `allCodes.contains(permission)` para `DIRECTOR`. Es lo que #1216 saca.
- **Uso de la compuerta**: 501 anotaciones `@RequiresPermission` en 133 archivos (`git grep -c "@RequiresPermission" origin/develop -- backend/src/main`), repartidas en billing 118, academicstructure 81, graduation 73, enrollment 56, evaluation 55, attendance 31, notification 31, identity 22, announcement 13, dataimport 13, platform 6. Además hay 3 llamadas programáticas a `permissionGate.allows(...)` (en `AnnouncementController`, `AttendanceChangeRequestScopeResolver` e `InvitationWaveController`) y 2 usos de `@RequiresPermissionWithoutInheritance`.
- **`@PreAuthorize` por rol fuera de la compuerta**: 60 (68 menos 8 `isAuthenticated()`). Los grupos: 30 `hasRole('ALUMNO')` de autoservicio de billing (varios en clases `*Service` de caso de uso, no en el controller), 9 `hasRole('DOCENTE')` (`MeSectionEvaluationConfigController`, `MeTeachingSectionController`), 4 `hasRole('DIRECTOR')` de `DirectorApprovalRequestController`, 6 de `PermissionController`, 2 condicionales de vista previa de plantillas de constancias, y sueltos en platform y billing. Comando: `git grep -n "@PreAuthorize" origin/develop -- backend/src/main | grep -v "permissionGate\|isAuthenticated()"`.
- **Las excepciones a mano**: `PermissionGateCoverageTest` mantiene 13 listas de exentos (`CONTROLLERS_FIXED_BY_ROLE`, `BILLING_ENDPOINTS_WITHOUT_GRID_RULE`, etc.). Son exactamente lo que el cierre tiene que vaciar.
- **La infraestructura de tests que ya existe**: `AuthorizationMatrixSupport` (contexto completo, MockMvc, tokens por `MatrixRole`, fixtures de ownership), `MappedEndpointCatalog.listApplicationEndpoints(RequestMappingHandlerMapping)` (enumera los endpoints de la aplicación), `authorization-matrix.csv` (701 filas: la verdad esperada por endpoint y rol, con columna de ownership), `AuthorizationMatrixCompletenessTest` (cada mapping tiene exactamente una fila) y 15 `*PermissionComparisonIT` (uno por módulo o tanda), que comparan LEGACY, SHADOW y ENFORCE **contra el CSV**, con filtro por paquete y conteo de filas fijo.
- **Frontend**: `features/permissions` tiene el diálogo de modos (`PermissionModeDialog`), la leyenda «Legado, Sombra y Activo» (`PermissionModeLegend`), la pestaña de discrepancias (`PermissionDiscrepanciesTab`) y sus hooks (`useChangePermissionMode`, `usePermissionDiscrepancies`); `permissionGrid.js` exporta `MODE_OPTIONS = ['LEGACY', 'SHADOW', 'ENFORCE']`.

## 1. Diseño del test de paridad

### 1.1 Qué pregunta responde

La pregunta es una sola: **con la semilla de la grilla tal como queda después de Flyway, ¿la aplicación toma exactamente las mismas decisiones de autorización en ENFORCE que en LEGACY, para todo endpoint y todo rol?** Si la respuesta es sí, pasar a ENFORCE por defecto no cambia el comportamiento de nadie, y borrar `legacyRoles` después tampoco. Por eso reemplaza a la observación en SHADOW: SHADOW mide lo mismo, pero con tráfico real, y no lo tenemos.

Importa la diferencia con los `*PermissionComparisonIT` actuales: esos comparan cada modo contra el CSV escrito a mano y filtran por paquete con un conteo de filas fijo (`assertThat(rows).hasSize(31)`). El test nuevo compara **LEGACY contra ENFORCE entre sí**, sin oráculo escrito a mano, y la población de endpoints y roles sale del código. El CSV no se toca: sigue siendo el oráculo de `AuthorizationMatrixTest`, y cuando el default pase a ENFORCE ese test va a estar verificando la grilla sin que nadie haga nada.

### 1.2 Dos niveles, porque miden cosas distintas

**Nivel 1, la decisión de la compuerta (rápido, sin HTTP).** Para cada método handler que lleva la compuerta y para cada rol, se evalúa `PermissionGate` dos veces sobre la misma autenticación: una con un snapshot en que todos los módulos están en LEGACY y otra con todos en ENFORCE. Responde «¿la semilla replica a `legacyRoles`?» de forma exhaustiva y en milisegundos: 501 anotaciones por 7 roles son unas 3.500 evaluaciones.

- *Enumeración de endpoints*: `MappedEndpointCatalog.listApplicationEndpoints(handlerMapping)` sobre el `RequestMappingHandlerMapping` del contexto. Para cada `HandlerMethod` se busca `AnnotatedElementUtils.findMergedAnnotation(method, RequiresPermission.class)` y la variante sin herencia (también a nivel de clase). Los atributos `code` y `legacyRoles` se leen de la anotación, no del SpEL ya resuelto, así no hay que parsear expresiones.
- *Enumeración de roles*: desde la tabla de roles que siembra Flyway (`RoleRepository.findAll()`), no desde `MatrixRole`. Si mañana aparece un rol nuevo, entra solo.
- *La autenticación*: se arma con las mismas autoridades que produce el login real para ese rol (mismo camino que `AuthorizationMatrixFixtures.tokenFor`, que hoy pasa por `JwtService`). Esto importa por el SUBDIRECTOR, que hereda ADMINISTRATIVO por autoridades, y por los dos usos de `WithoutInheritance`.
- *Los snapshots*: se cargan con `TablePermissionPolicyStore.load()` sobre la base recién migrada (la semilla real) y se derivan dos copias que solo cambian `modeByRoleAndModule` (todo LEGACY, todo ENFORCE). La compuerta se instancia con un `PermissionSnapshotCache` que devuelve el snapshot elegido, sin tocar la base.
- *Salida*: la lista de discrepancias `rol × endpoint × (legacy, enforce)` ordenada; el test falla si no coincide con las aceptadas (sección 1.4).
- Nombre propuesto: `GridSeedParityTest` en `security/`, con `everyGateDecisionInEnforceMatchesLegacyForEveryRole`.

**Nivel 2, el endpoint de punta a punta (lento, por HTTP).** Para cada endpoint mapeado, cada rol y el anónimo, se hace el request con MockMvc dos veces: todos los módulos en LEGACY y todos en ENFORCE. Responde lo que el Nivel 1 no ve: los `@PreAuthorize` puestos en clases `*Service` de caso de uso (no aparecen en el handler), las 3 llamadas programáticas a la compuerta, y el efecto real de ownership y de las ramas por rol cuando cambian el status.

- *Enumeración*: la misma `MappedEndpointCatalog`, **todos** los endpoints, no solo los que tienen anotación. Un endpoint sin regla tiene que dar lo mismo en los dos modos, y comprobarlo es barato.
- *Cuerpo y fixtures*: se reutiliza `AuthorizationMatrixSupport` (`MatrixRequestFactory`, `MinimalRequestBodies`, `OwnershipFixtures`). El cuerpo del CSV se usa solo como insumo para armar un request válido, no como expectativa.
- *Qué se compara*: el **resultado de autorización**, en tres clases: `DENIED` (401 o 403), `NOT_FOUND` (404, que es como responde el ownership) y `PASSED` (cualquier otro). No se compara el status exacto porque un 400 o un 409 dependen del estado de los datos y no de la autorización. Para no contaminar el segundo modo con escrituras del primero, cada par de requests corre dentro de una transacción que se descarta, igual que `AuthorizationMatrixTest`.
- *Cambio de modo*: un helper que inserta las filas de `permission_module_mode` para todos los pares `(rol, módulo)` que salen de `select distinct module from permission` cruzado con los roles, e invalida el cache. Sin listas a mano.
- Nombre propuesto: `PermissionParityIT` (marcado `@SlowTest`, como los comparison actuales), con `everyEndpointHasTheSameAuthorizationOutcomeInLegacyAndEnforce`.

Lo que **ningún** nivel ve: una rama por rol que no cambia el status sino el contenido de la respuesta (por ejemplo, el motivo de baja de #1228 o la bandeja completa de #1254). Eso es justamente lo que resuelven los bloqueantes, cada uno con sus tests por rol en LEGACY y ENFORCE; no se intenta detectarlo genéricamente.

### 1.3 Por qué no se observa en SHADOW

SHADOW necesita tráfico que recorra los endpoints con todos los roles; antes del primer despliegue no lo hay. Los dos niveles recorren el espacio entero de forma determinista, y además corren en CI en cada PR, cosa que SHADOW nunca haría. Consecuencia: SHADOW deja de tener uso en el cierre, y desaparece junto con LEGACY (sección 3.5).

### 1.4 Discrepancias aceptadas

La meta es **ninguna**. Si hace falta declarar alguna (por ejemplo, porque un bloqueante todavía no mergeó y se quiere tener el test en CI antes), va en un solo archivo, `backend/src/test/resources/security/permission-parity-exceptions.csv`, con columnas `role,endpoint,legacy,enforce,issue`. Reglas del archivo:

- Cada línea lleva un número de issue abierto; sin issue no se acepta.
- El test falla en las dos direcciones: si aparece una discrepancia que no está en el archivo, y si una línea del archivo **ya no ocurre** (excepción vencida, como hace `FreezingArchRule`). Así el archivo solo puede achicarse.
- ENFORCE por defecto (rebanada R4) exige el archivo **vacío**. Lo verifica un test explícito, no una revisión.

Las discrepancias esperables hoy, todas cubiertas por bloqueantes: el Director en endpoints que LEGACY le niega (attendance de escritura, `POST /students/{id}/reset-password`; #1216, cuya semilla replica a LEGACY), y lo que surja de las ramas por rol si alguna cambia el status (#1228, #1246, #1254). Los `*PermissionComparisonIT` hoy aceptan la del Director con un `if ("ENFORCE".equals(mode) && role == MatrixRole.DIRECTOR)`; cuando #1216 mergee, ese `if` desaparece.

### 1.5 Qué pasa con los `*PermissionComparisonIT`

Quedan redundantes con `PermissionParityIT` más `AuthorizationMatrixTest` en ENFORCE. Se borran todos juntos en la rebanada R4, cuando el default pasa a ENFORCE, porque sus pruebas de LEGACY dependen de «sin fila = LEGACY». Los casos de sabotaje útiles («en ENFORCE, conceder `attendance.read_section` al ALUMNO le abre el historial») se conservan en un único test de sabotaje genérico de la grilla dentro de `PermissionParityIT`, que concede y revoca un permiso elegido de la semilla y comprueba que el resultado cambia.

## 2. ENFORCE por defecto

### 2.1 Las dos opciones

**A. Cambiar el default** (`modeOf` devuelve ENFORCE cuando no hay fila) y en la misma migración borrar las filas existentes de `permission_module_mode`. **B. Sembrar filas**: una migración inserta `ENFORCE` para cada par `(rol, módulo)`, hoy 7 roles por 15 módulos de permisos = 105 filas, y deja el default en LEGACY.

**Recomiendo A.** El razonamiento:

- Con B, un módulo o un rol que se agregue después sin fila queda en LEGACY en silencio, es decir, decidido por `legacyRoles`: exactamente lo contrario de «la grilla como única fuente». Habría que acordarse de sembrar filas en cada migración nueva; con A el comportamiento correcto es el que pasa cuando nadie hace nada.
- Las dos son igual de reversibles mientras exista el concepto de modo: con A, volver un módulo atrás es poner LEGACY desde la pantalla (`PUT /permissions/modes` inserta la fila); con B es lo mismo. El rollback de A completo es revertir un commit de una línea más la migración, que solo borró filas sin información (no hay datos de producción).
- A es además el paso natural hacia el estado final, donde los modos desaparecen (sección 3.5): el default ENFORCE es lo que queda cuando se borra la tabla.

### 2.2 Qué hace la migración y qué pasa con los ambientes existentes

No hay producción; los ambientes existentes son las bases locales, la del demo y la de CI. La migración (número con `scripts/next-migration.sh`, revalidado con `--check` antes de mergear) hace `delete from permission_module_mode;`. Eso deja todo en ENFORCE, incluida la fila `SUBDIRECTOR|document` de V455, que ya era ENFORCE. No toca `role_permission` ni `permission`: la semilla es la que el test de paridad ya validó. En el demo, si alguien había puesto un módulo en SHADOW desde la pantalla, pasa a ENFORCE; con el archivo de excepciones vacío eso no cambia ninguna decisión.

Los contadores de `permission_discrepancy_counter` quedan como están hasta R-final; no se generan nuevos porque ya no hay SHADOW.

### 2.3 Tests afectados

Las pruebas que asumen «sin fila = LEGACY» (los `legacyMode...` de los comparison IT) se borran con esos IT en esta misma rebanada (1.5). `AuthorizationMatrixTest`, `AuthorizationMatrixOwnershipTest` y el resto de la suite pasan a correr en ENFORCE sin cambios: ese es el control de que la grilla reproduce el CSV.

## 3. Plan de borrado por módulo

### 3.1 Qué se borra

En cada módulo: (a) el atributo `legacyRoles` de cada `@RequiresPermission` y de las llamadas programáticas a la compuerta; (b) cada `@PreAuthorize("hasRole…")` o `hasAnyRole` del módulo, que se convierte en `@RequiresPermission(code = …)` con un código de la grilla sembrado para los mismos roles (migración que replica la regla actual; ver pregunta P2 sobre el autoservicio del ALUMNO); (c) las entradas del módulo en las listas de exentos de `PermissionGateCoverageTest`; (d) las constantes `LEGACY_ROLES` que queden sin uso (`InformativeSessionController`, `PreceptorAssignmentController`, `AttendanceChangeRequestScopeResolver`, etc.). `isAuthenticated()` **no** se borra: es autenticación, no autorización por rol.

### 3.2 El paso estructural previo (R5)

Para poder borrar módulo por módulo sin romper la compilación, primero `legacyRoles` pasa a tener `default ""` en `@RequiresPermission` y en `@RequiresPermissionWithoutInheritance`, y la compuerta acepta llamarse sin roles legacy. Es un commit estructural (`Refactor:`) sin cambio de comportamiento: con el default ENFORCE ya activo, `legacyRoles` no se lee salvo que alguien ponga un módulo en LEGACY desde la pantalla.

En la misma rebanada entra la regla que congela la deuda (3.4), con su línea base completa.

### 3.3 Orden de los módulos

De menor a mayor riesgo, dejando para el final lo que dependía de bloqueantes y la plata:

1. **R6** — announcement, dataimport, platform y notification (63 anotaciones, 2 llamadas programáticas, `BackupStatusController` y `MyPaymentMethodsController`).
2. **R7** — attendance y academicstructure (112 anotaciones, la llamada de `AttendanceChangeRequestScopeResolver`, `MeTeachingSectionController`).
3. **R8** — enrollment (56 anotaciones, `DirectorApprovalRequestController` con 4 `hasRole('DIRECTOR')`, `MeWaitlistController`).
4. **R9** — evaluation (55 anotaciones, `MeSectionEvaluationConfigController` con 8 `hasRole('DOCENTE')`; después de #1246).
5. **R10** — graduation, con constancias y documentos (73 anotaciones, las 2 vistas previas condicionales de plantillas).
6. **R11** — identity (22 anotaciones; después de #1228) y `PermissionController` si #1216 no lo dejó ya en códigos fijos.
7. **R12** — billing autoservicio y lecturas: los 30 `hasRole('ALUMNO')` (controllers y `*Service`) y las tandas A1/A2.
8. **R13** — billing de plata: tandas B1/B2 (después de #1254). Es la última porque es la de mayor radio.

Todas llevan revisión de negocio con `reviewer` en Opus (regla 23: permisos y seguridad), como pidió Gabriel.

### 3.4 Cómo se verifica (ArchUnit)

Dos reglas nuevas en `architecture/`, congeladas con `FreezingArchRule` en R5 y que cada rebanada de módulo achica borrando sus líneas del almacén `archunit-frozen/` (solo borrados; según la célula, tocar ese directorio requiere la frase de Gabriel en la sesión ejecutora):

- `noPreAuthorizeDecidesByRole`: ningún método ni clase lleva un `@PreAuthorize` cuyo valor contenga `hasRole(`, `hasAnyRole(`, `hasAuthority(` o `hasAnyAuthority(`. Se evalúa sobre la anotación fusionada, así que también ve las meta-anotaciones.
- `noPermissionGateCallCarriesLegacyRoles`: ningún `@RequiresPermission` ni `@RequiresPermissionWithoutInheritance` tiene `legacyRoles` distinto de vacío, y nadie llama a la sobrecarga de `PermissionGate.allows` con roles legacy.

Cuando el almacén de las dos reglas queda vacío (después de R13), en R-final las reglas dejan de estar congeladas, `legacyRoles` desaparece de las anotaciones (y la segunda regla pasa a ser un error de compilación), y `PermissionGateCoverageTest` queda con una sola afirmación: todo endpoint lleva la compuerta o `isAuthenticated()`, o es público según `SecurityConfig`. Sus 13 listas de exentos se borran.

Una tercera verificación, de fuente y no de bytecode: ningún literal `"ROLE_` fuera de `identity/security` y `shared/permission`. Es la que atrapa las ramas por rol tipo #1228 o #1254 si reaparecen. Propongo agregarla también congelada en R5 (pregunta P5).

### 3.5 Qué pasa con `PermissionMode` cuando no queda LEGACY (R-final)

Sin `legacyRoles`, LEGACY no tiene con qué decidir y SHADOW no tiene con qué comparar; dejar el enum con un solo valor sería mentir sobre el diseño. R-final borra el concepto entero:

- Backend: `PermissionMode`, `PermissionDiscrepancySink` y su implementación `PermissionDiscrepancyAccumulator`, el mapa `modeByRoleAndModule` de `PermissionSnapshot`, la rama de modos de `PermissionGate.decide` (queda `allowed |= snapshot.grants(role, permission)`), `UpdatePermissionModesUseCase`, `ListPermissionDiscrepanciesUseCase`, `GetPermissionDiscrepancySummaryUseCase` y los endpoints `PUT /permissions/modes`, `GET /permissions/discrepancies` y `GET /permissions/discrepancies/summary`.
- Migración: `drop table permission_discrepancy_counter; drop table permission_module_mode;`. Los valores de auditoría ya registrados (`PERMISSION_GRID_CHANGED`, etc.) se quedan en el check de `audit_log` porque hay filas históricas.
- Contrato: quitar tres endpoints rompe contrato; lleva `contract-break-approved`, que requiere autorización de Gabriel.
- `package-info.java` de `shared/permission`: hoy dice que la compuerta «convive con los `@PreAuthorize` históricos mientras cada módulo migra» y el ejemplo usa `legacyRoles`; se actualiza porque quedaría mintiendo.
- Frontend (rebanada aparte, R-final-front): se borran `PermissionModeDialog`, `PermissionModeLegend`, `PermissionDiscrepanciesTab`, `useChangePermissionMode`, `usePermissionDiscrepancies`, `MODE_OPTIONS`/`PERMISSION_MODES` y la lógica de `ReviewChangesDialog` que pregunta si el módulo está activo. Es quitar UI, no diseñar; igual pasa por `ux-advisor` una captura del antes y el después para confirmar que la pantalla no queda con huecos.

## 4. #1217 y #1247: ownership asimétrico

Lo que dicen los issues hoy, verificado: los dos ya tienen un comentario de Gabriel que concluye «no es un hueco de pertenencia», y el CSV de `develop` ya marca OWNER en casi todas las filas que nombraban. Comparé todas las filas `program-sections` contra su gemela `course-sections` en `authorization-matrix.csv` (script ad hoc sobre `git show origin/develop:backend/src/test/resources/security/authorization-matrix.csv`) y quedan **dos** asimetrías, una por issue y en sentidos opuestos:

| Issue | Endpoint | program-sections | course-sections | Código |
|---|---|---|---|---|
| #1217 | `POST /{id}/attendance` | DOCENTE ALLOW, sin ownership | DOCENTE OWNER (`course-section-instructor`) | `SectionAttendanceLoader` llama `requireOwnProgramSection` y `requireOwnCourseSection`: simétrico |
| #1247 | `GET /{id}/closure-sheet` | DOCENTE OWNER (`section-instructor`) | DOCENTE ALLOW, sin ownership | Los dos handlers van a `readSheet` → `CommissionClosureSheetReader.readSheet`, que hace `requireTeaches(kind, …)`: simétrico |

**La decisión de ownership que implican.** Las dos son la misma: la pertenencia del docente a su comisión es una **regla fija en código**, no un permiso de la grilla (coherente con «ownership fijo en código», #1135, y con el «No hacer: decidir propiedad de recursos» del `package-info` de `shared/permission`). La grilla dice *qué acción* puede hacer un rol; el especialista dice *sobre qué comisión*. Ninguno de los dos issues pide mover el ownership a la grilla ni crear un permiso de alcance.

**Propuesta.** Una sola rebanada chica (R3) que: marca OWNER con `section-instructor` en `POST /program-sections/{id}/attendance` y OWNER con `course-section-instructor` en `GET /course-sections/{id}/closure-sheet`; deja que `AuthorizationMatrixOwnershipTest` las tome solo (lee el CSV: docente propio pasa, ajeno 404); y agrega un test de simetría generado, `programAndCourseSectionTwinsShareTheirOwnership`, que recorre el CSV y exige que toda fila `program-sections` con gemela `course-sections` tenga la misma expectativa por rol y el mismo tipo de ownership. Ese test es el que evita un tercer issue del mismo patrón. Cierra #1217 y #1247. Es solo test, así que no lleva revisión (regla 23); va antes de R4 porque ENFORCE por defecto descansa en que la matriz ejerza el ownership.

Riesgo a confirmar al implementar: el cuerpo del `POST /program-sections/{id}/attendance` en el CSV tiene que ser válido para la comisión del fixture de ownership (fecha de clase dentro del ciclo, sin feriado); si no, el «propio» da 400 y el test no prueba nada. El test de ownership lo detecta porque exige que el propio pase.

## 5. Rebanadas

Bloqueantes (ya en el tablero, en curso, no se diseñan acá): #1216, #1228, #1246, #1254. Las rebanadas nuevas:

**R1 — Paridad, nivel 1: decisión de la compuerta.** Alcance: `GridSeedParityTest` y `permission-parity-exceptions.csv` (1.2, 1.4). Tamaño: S. Depende de: nada (puede arrancar con las discrepancias de los bloqueantes declaradas con su issue). Revisión: ninguna (solo tests), lectura del diff de la sesión principal.
- Given la semilla de Flyway y todos los módulos en LEGACY y en ENFORCE, When se evalúa la compuerta para cada handler con `@RequiresPermission` y cada rol de la tabla de roles, Then las decisiones coinciden salvo las líneas del archivo de excepciones.
- Given una línea del archivo de excepciones que ya no ocurre, When corre el test, Then falla nombrando la excepción vencida.
- Given un endpoint nuevo con `@RequiresPermission(code = "x.y", legacyRoles = "ROLE_DOCENTE")` cuyo código no se sembró al DOCENTE, When corre el test, Then falla con `DOCENTE <endpoint> legacy=true enforce=false`.

**R2 — Paridad, nivel 2: punta a punta.** Alcance: `PermissionParityIT` con el sabotaje genérico (1.2, 1.5). Tamaño: M. Depende de: R1. Revisión: Opus (seguridad).
- Given todos los endpoints de `RequestMappingHandlerMapping`, When se hace cada request con cada rol y anónimo en LEGACY y en ENFORCE, Then el resultado (`DENIED`, `NOT_FOUND`, `PASSED`) es el mismo, salvo excepciones declaradas.
- Given un `@PreAuthorize("hasRole('ALUMNO')")` en una clase `*Service` de billing, When un DOCENTE llama al endpoint, Then los dos modos dan `DENIED` (cubre lo que el nivel 1 no ve).
- Given ENFORCE y un permiso de la semilla concedido a un rol que no lo tenía, When ese rol llama al endpoint, Then el resultado deja de ser `DENIED`.

**R3 — Simetría de ownership program/course (#1217 y #1247).** Alcance: sección 4. Tamaño: S. Depende de: nada. Revisión: ninguna.
- Given un docente que dicta la comisión de programa, When registra asistencia, Then pasa; Given un docente de otra comisión, Then 404.
- Given un docente ajeno a la comisión de curso, When pide `GET /course-sections/{id}/closure-sheet`, Then 404.
- Given una fila `program-sections` del CSV cuya gemela `course-sections` tiene otra expectativa u otro ownership, When corre el test de simetría, Then falla nombrando el par.

**R4 — ENFORCE por defecto.** Alcance: sección 2 (default en `modeOf`, migración que vacía `permission_module_mode`, borrado de los 15 `*PermissionComparisonIT`, test que exige el archivo de excepciones vacío). Tamaño: S. Depende de: R1, R2, R3 y los cuatro bloqueantes mergeados. Revisión: Opus (permisos y migración).
- Given una base migrada sin filas en `permission_module_mode`, When el Director quita un permiso a un rol desde la grilla, Then ese rol recibe 403 en el endpoint (la grilla manda sin tocar modos).
- Given `permission-parity-exceptions.csv` con una línea, When corre la suite, Then falla.
- Given la suite completa, When corre `AuthorizationMatrixTest`, Then pasa en ENFORCE sin cambios en el CSV.

**R5 — Estructural: `legacyRoles` opcional y reglas congeladas.** Alcance: 3.2 y 3.4. Tamaño: S. Depende de: R4. Revisión: ninguna (refactor sin cambio de comportamiento), commit `Refactor:` separado del de las reglas.
- Given `@RequiresPermission(code = "attendance.record")` sin `legacyRoles`, When un DOCENTE con el permiso llama, Then pasa.
- Given un `@PreAuthorize("hasRole('DOCENTE')")` nuevo fuera de la línea base, When corre ArchUnit, Then falla `noPreAuthorizeDecidesByRole`.

**R6 a R13 — Borrado por módulo** (orden y contenido en 3.3). Tamaño: R6 M, R7 M, R8 S, R9 S, R10 M, R11 S, R12 M, R13 M. Dependen de: R5 y entre sí en orden (para no pelear por el almacén congelado); R9 de #1246, R11 de #1228 y #1216, R13 de #1254. Revisión: Opus cada una. Criterios comunes, que cada rebanada instancia con sus endpoints:
- Given el módulo migrado, When corre ArchUnit, Then el almacén congelado ya no tiene líneas del módulo y no hay `legacyRoles` ni `hasRole` en su paquete.
- Given los `hasRole` convertidos a códigos nuevos, When corren `GridSeedParityTest` y `AuthorizationMatrixTest`, Then pasan sin excepciones (la semilla replica la regla vieja).
- Given `PermissionGateCoverageTest`, When corre, Then las listas de exentos ya no nombran endpoints del módulo.

**R14 — Fin de los modos, backend.** Alcance: 3.5 (backend, migración de drop, `package-info`, `PermissionGateCoverageTest` reducido a una regla, reglas ArchUnit sin congelar). Tamaño: M. Depende de: R13. Revisión: Opus. Etiqueta `contract-break-approved` (autorización de Gabriel).
- Given la aplicación, When se llama `PUT /permissions/modes`, Then 404 (el endpoint no existe).
- Given la grilla, When el Director concede un permiso, Then el rol pasa en el próximo request tras invalidar el cache, sin ningún modo de por medio.
- Given el almacén `archunit-frozen` de las dos reglas, Then está vacío y las reglas corren sin congelar.

**R15 — Fin de los modos, frontend.** Alcance: 3.5 (frontend). Tamaño: S. Depende de: R14. Revisión: Sonnet si el diff es mediano; captura por `ux-advisor`.
- Given la pantalla de permisos, When la abre el Director, Then no hay selector de modo, ni leyenda de «Legado, Sombra y Activo», ni pestaña de discrepancias.
- Given el Director guarda cambios en la grilla, When se abre el diálogo de revisión, Then no pregunta por el modo del módulo.

**Total para `.github/epic-board.json`.** Hoy P1108 tiene `total: 42` (`git show origin/develop:.github/epic-board.json`), que ya cuenta los bloqueantes, #1217 y #1247. Esta spec agrega 14 rebanadas nuevas (R1, R2, R4 a R15; R3 cierra #1217 y #1247, que ya están contados). **Total propuesto: 56.** Si en el tablero #1217 y #1247 cuentan como dos ítems y R3 los cierra en un solo PR, el total no cambia: se marcan los dos hechos con ese PR.

## 6. Preguntas para Gabriel

**P1. ¿R1 puede arrancar antes de que mergeen los bloqueantes, con sus discrepancias declaradas en el archivo de excepciones?** Recomiendo que sí: el test sirve a los propios bloqueantes como verificación (cada uno borra sus líneas al mergear), y R4 igual exige el archivo vacío, así que no se adelanta nada del orden que decidiste.

**P2. ¿El autoservicio del ALUMNO (los 30 `hasRole('ALUMNO')` de billing y el resto de `/me` por rol) pasa a la grilla con códigos propios, o queda como regla fija fuera de la grilla?** Recomiendo pasarlo a la grilla con códigos sembrados al ALUMNO (por ejemplo `billing.request_own_refund`): es la única forma de que la regla ArchUnit diga «ningún `hasRole`» sin excepciones y de que la grilla sea de verdad la única fuente. El ownership (que cada alumno vea lo suyo) sigue en código.

**P3. ¿Los modos desaparecen del todo en R14 (enum, tablas, endpoints y pantalla), con `contract-break-approved`?** Recomiendo que sí: sin `legacyRoles` no queda nada que comparar, y un enum de un solo valor es diseño muerto. La alternativa de dejar la pestaña de discrepancias «por si acaso» no tiene con qué alimentarse.

**P4. ¿Se borran los 15 `*PermissionComparisonIT` en R4, reemplazados por la paridad y el sabotaje genérico?** Recomiendo que sí: comparan contra el CSV con conteos fijos y su prueba de LEGACY depende de «sin fila = LEGACY», que R4 elimina. Mantenerlos obliga a reescribirlos para algo que la paridad ya cubre.

**P5. ¿Se agrega en R5 la verificación de fuente «ningún literal `"ROLE_` fuera de `identity/security` y `shared/permission`», congelada?** Recomiendo que sí: es la única red contra las ramas por rol que cambian el contenido y no el status (el patrón de #1228, #1246 y #1254), que ninguno de los dos niveles de paridad detecta.

**P6. Para R5 a R14 hay que tocar `archunit-frozen/` (solo borrados después de R5). ¿Autorizás de una vez la frase para toda la secuencia, o rebanada por rebanada?** Recomiendo una sola autorización para la secuencia, acotada a «solo borrar líneas del almacén de estas dos reglas», porque cada rebanada ya lleva revisión Opus que verifica exactamente eso.

## Relacionado

- [[P1108 - Catálogo de permisos (28-nov)]]: relevamiento completo de códigos, endpoints, chequeos por rol y huecos.
