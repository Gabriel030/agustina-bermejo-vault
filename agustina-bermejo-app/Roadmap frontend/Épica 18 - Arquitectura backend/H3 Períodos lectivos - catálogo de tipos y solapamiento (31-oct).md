---
proyecto: agustina-bermejo-app
tipo: análisis (solo lectura, sin cambios al repo)
fecha: 2026-10-31
hueco: H3 Períodos lectivos
rama analizada: refactor/o5a-announcement-uses-evaluation-api (backend/src/main; fetch de origin hecho)
---

# H3 Períodos lectivos: catálogo de tipos y solapamiento con "Años lectivos"

Decisión de Gabriel (31-oct): catálogo cerrado de tipos y verificar el solapamiento con "Años lectivos" del Director antes de codificar. Este documento responde las dos cosas con evidencia. Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` (abreviado `BE/`) y `frontend/src/` (abreviado `FE/`).

## 1. Modelo real

### 1.1 Una sola entidad: `Term` (tabla `term`)

No existe `AcademicYear`, `LectiveYear` ni "Periodo" como entidad. Hay una sola tabla, `term`.

| Campo | Columna | Fuente |
|---|---|---|
| `year` | `year_number integer` (nullable) | `BE/academicstructure/entity/Term.java:23-24` |
| `description` | `description varchar(255)` | `Term.java:26-27` |
| `type` | `type varchar(255)`, **String libre, nullable** | `Term.java:29-30`, `V1__baseline.sql:28` |
| `startDate` / `endDate` | `timestamp` | `Term.java:32-36` |
| `status` | `StatusType` (ACTIVE/INACTIVE), V6 lo pasó a `varchar(20)` | `Term.java:38-40` |
| `enrollmentStart` / `enrollmentEnd` | `timestamp` (V15) | `Term.java:42-46` |
| `enrollmentOverride` | enum `TermEnrollmentOverride` (V21) | `Term.java:48-50` |

Constraints reales en la base: solo `chk_term_end_not_before_start` (V75, `end_date >= start_date`). **No hay unicidad** (`year` + `type`), **no hay validación de solapamiento** entre términos, **no hay `NOT NULL`** en `type` ni `year`. Validaciones en Java: `Term.reschedule` (fin no anterior a inicio, `Term.java:52-60`), `EnrollmentWindow` (ventana válida), `BillingTermScheduleChangeValidator` al cambiar fechas (`billing/configuration/service/BillingTermScheduleChangeValidator.java`, exige coherencia y que la configuración del año no esté congelada).

El `type` **solo se escribe en el alta** (`usecase/term/CreateTermService.java:25`) y **solo se devuelve** en `TermResponse` (`dto/TermResponse.java:14`). `UpdateTermRequest` no tiene `type` ni `year` (`dto/UpdateTermRequest.java`): después de crear es inmutable por API. `git grep` de `getType()` sobre términos en `backend/src/main` devuelve solo `TermResponse`. **Ningún consumidor del backend lee el tipo.**

### 1.2 Endpoints y roles (`TermController`, `@RequestMapping("/terms")`)

| Método y ruta | Rol | Línea |
|---|---|---|
| `POST /terms` | PRECEPTOR, ADMINISTRATIVO | `TermController.java:63-66` |
| `PUT /terms/{id}` | PRECEPTOR, ADMINISTRATIVO | `:70-72` |
| `POST /terms/{id}/deactivate` y `/activate` | PRECEPTOR, ADMINISTRATIVO | `:76-86` |
| `GET /terms?status=` y `GET /terms/{id}` | cualquier autenticado (sin `@PreAuthorize`) | `:90-96` |
| `POST /terms/{id}/enrollment/open`, `/close`, `/clear-override` | PRECEPTOR, ADMINISTRATIVO | `:100-117` |

El DIRECTOR **no** puede crear ni editar términos (el `hasRole` no lo incluye).

### 1.3 Quién consume el término

- **academicstructure:** `CourseSection.term`, `SubjectSection.term` (FK a `term` desde V1), `Course.canBill`/`term.contains(period)` (`Course.java:123`), fecha límite de lista de espera (`Course.java:131`), conflicto de horarios (`SectionConflictChecker.java:45`), ventanas de inscripción (`api/TermEnrollmentWindowFinder`, usado por `enrollment/service/SubjectSectionEnrollmentService.java:22`).
- **evaluation:** `ExamBoard`, `SectionEvaluationConfigDateValidator`, `SectionEvaluationConfigReminderJob` usan el término; la excepción dice "fuera del rango del cuatrimestre" (`evaluation/exception/EvaluationDateOutsideTermException.java:7`). Es decir: el término se piensa como cuatrimestre.
- **billing:** `ProgramYearBillingTemplate` = (programa, término), `uniqueConstraint(program_id, term_id)` (`billing/entity/ProgramYearBillingTemplate.java:16`, `V43__billing_nucleo_facturacion.sql:35`). `YearCycle` deriva todo de `termStartDate`/`termEndDate`/`termYear` (`billing/planning/domain/YearCycle.java:31-32`); nunca del tipo. `EnrollmentFeeRequirementService`, `RecurringFeeWindowService`, `InvoicePlanningContextLoader` usan `Term`.
- **attendance:** no importa `Term` directamente (sin referencias en `attendance` a `entity.Term`).

### 1.4 "Años lectivos" del Director vs "Períodos" del preceptor: ¿mismo concepto?

**Misma tabla de fondo, pero la pantalla del Director no administra términos: administra la configuración de cobro de un término.**

- `FE/features/academic-structure/pages/DirectorAniosLectivos.jsx:10-35`: elige una carrera y renderiza `AniosLectivosSection` con `canEdit`.
- `AniosLectivosSection.jsx` usa `GET /programs/{id}/year-billing-templates` (`hooks/useCohorts.js:7`), `PATCH /year-billing-templates/{id}/configuration` (`useCohorts.js:16`, solo DIRECTOR, `ProgramYearBillingTemplateController.java:100-101`) y `GET /billing/configuration-alerts` (`useCohorts.js:27`). Solo **lee** `GET /terms?status=ACTIVE` para poner el título (`AniosLectivosSection.jsx:166-174`: `Año lectivo ${term.year}`).
- La alta de la plantilla del año (`POST /programs/{id}/year-billing-templates`, DIRECTOR, `ProgramYearBillingTemplateController.java:74-76`) toma un `termId` que **debe existir previamente**: `CreateProgramYearBillingTemplateService.java:73` hace `termRepository.findById(termId)` y falla con `TermNotFoundException`.
- Cuando un Term no existe o está inactivo (`GET /terms?status=ACTIVE`), el Director no puede dar de alta el año lectivo de su carrera. Hoy, sin pantalla de períodos, los términos solo se crean por API/seed/test.

Relación: `Term` (fechas, ventana de inscripción, activo; lo carga preceptor/administrativo) 1 — N `ProgramYearBillingTemplate` (cuotas, matrículas, mora; una por carrera y término; lo configura el Director). Son dos capas de un mismo recorrido: primero existe el período, después la carrera le cuelga su configuración de cobro.

Ambigüedad detectada: el título de la pantalla del Director es `Año lectivo {term.year}`. Si existen dos términos del mismo año (`1C` y `2C`, como en `EnrollmentFeeGateTest.java:76-77`), la carrera mostraría dos tarjetas con el mismo título "Año lectivo 2027" y sin forma de distinguirlas. Esto no se rompe hoy porque nadie crea términos desde UI, pero lo hará en cuanto exista H3.

## 2. Valores reales del campo `type`

Búsqueda exhaustiva (`git grep` de `setType(`, `insert into term`, `newCuatrimestre(`, JSON de tests, seeds, enums, DTOs, migraciones, front):

| Valor | Dónde | Evidencia |
|---|---|---|
| `"1C"` | tests de academicstructure, billing, evaluation | `AcademicStructureControllerTest.java:323,379,402,501,544`; `CourseSectionControllerTest.java:104,128`; `SubjectSectionControllerTest.java:141,237`; `EnrollmentFeeGateTest.java:76,192,332`; `InvoiceSequenceWindowAndFleetTest.java:35` y más |
| `"2C"` | tests | `SubjectSectionControllerTest.java:173`; `EnrollmentFeeGateTest.java:77` |
| `"ANUAL"` | tests | `CycleTestFixtures.java:64`; `EnrollmentFeeGateTest.java:133` (decisión D-011: materia anual) |
| `null` / ausente | tests de migración y carga | `insert into term (year_number, status[, start_date, end_date])` en 10+ tests (`AttendancePercentageMigrationTest.java:27`, `ConfigurationMigrationTest.java:28`, `LoadTestSeedConfiguration.java:223-228`) |
| "Anual" (texto del mockup) | mockup H3 (7 apariciones; con 1C/2C) | nota `Pantallas/Preceptor · Períodos lectivos.md` |

No hay en `backend/src/main`: enum, constante, validación `@Pattern`/`@Size`, seed Flyway ni `LocalSeedRunner` que cree términos con tipo (el seed de términos de la demo vive en la rama `demo/seed-data`, que no se mergea; no pude leerla desde esta rama, **no verificado**). Los datos de producción: ninguno (decisión del 9-oct, todo local/demo).

Otra señal de dominio: el código habla de "cuatrimestre" (`ProgramSubject` tiene `curricularTerm varchar(30)` y `EvaluationDateOutsideTermException` dice "cuatrimestre"), y `ProgramSubjectService.java:218` menciona "cuatrimestre ni año de cursada". Verificar si `curricularTerm` ya es un enum con valores (`CurricularTerm.java` en `academicstructure/domain`): conviene alinear el catálogo con ese enum para no tener dos vocabularios.

### 2.1 Catálogo cerrado propuesto

Enum `TermType` (valores en inglés por la regla de código; etiquetas en castellano en el front):

| Valor | Etiqueta UI | Respaldo |
|---|---|---|
| `ANNUAL` | Anual | `"ANUAL"` en tests y mockup |
| `FIRST_SEMESTER` | 1.er cuatrimestre | `"1C"` |
| `SECOND_SEMESTER` | 2.º cuatrimestre | `"2C"` |

Dejar fuera trimestres, bimestres, verano u "otro": ninguno aparece en código, tests ni mockup. Si el negocio los necesita se agrega un valor, que es una migración trivial (columna varchar con CHECK).
Nombre: usar `FIRST_SEMESTER`/`SECOND_SEMESTER` (aunque la etiqueta sea cuatrimestre) alinea con `CurricularTerm` si ese enum usa ese vocabulario; **confirmar leyendo `CurricularTerm.java` antes de codificar** (no lo abrí).

### 2.2 Estrategia de migración sin romper nada

1. Migración Flyway (mirar el último número en `origin/develop` y `origin/master`; hoy el máximo visible es V153 y hay más): normalizar `UPDATE term SET type = 'ANNUAL' WHERE upper(trim(type)) IN ('ANUAL','ANNUAL','A')`, `'FIRST_SEMESTER'` para `1C/1ER/PRIMER...`, `'SECOND_SEMESTER'` para `2C/...`.
2. Valores no reconocibles y `NULL`: deducir del rango de fechas (dura ~12 meses: `ANNUAL`; arranca antes de julio y termina antes de enero siguiente a mitad de año: `FIRST_SEMESTER`; si no, `SECOND_SEMESTER`) o, más conservador, asignar `ANNUAL` y registrar la fila afectada en el log de la migración. Como no hay datos productivos, alcanza con regla + test de migración (patrón `*MigrationTest` ya usado).
3. Después de normalizar: `ALTER COLUMN type SET NOT NULL` + `CHECK (type IN (...))`. Riesgo: los 10+ tests que insertan `term` sin `type` por SQL directo fallarían con NOT NULL. Opciones: (a) no poner NOT NULL, solo CHECK (los NULL pasan el CHECK) y exigir el tipo en el DTO de alta, que es la puerta real; (b) `DEFAULT 'ANNUAL'`. Recomiendo (b): cero tests rotos y no cambia el significado hoy (nadie lee el tipo).
4. Entidad: `@Enumerated(EnumType.STRING) private TermType type;` Mapeo de los fixtures de tests: `setType("1C")` en ~12 archivos se actualiza a `TermType.FIRST_SEMESTER` (cambio mecánico, haiku-able). `AbstractInvoiceSequenceTest.newCuatrimestre(..., String type)` pasa a recibir `TermType`.
5. DTO: `CreateTermRequest.type` de `String` a `TermType` (Jackson rechaza valores fuera del catálogo con 400). `TermResponse.type` devuelve el enum. Contrato del front: hoy nadie lo consume, ningún cliente se rompe.
6. Validación de dominio nueva sobre el catálogo (propuesta, ver preguntas): unicidad `(year, type)` y coherencia fechas/tipo; sin eso el catálogo cerrado no previene los duplicados que el título "Año lectivo {year}" del Director vuelve confusos.

## 3. Veredicto del solapamiento

**Mantener dos pantallas con roles distintos, enlazadas, y corregir la ambigüedad del título.** No unificar.

Razones:
- Los dueños y los permisos son distintos y el backend ya los separa: alta/edición de períodos = PRECEPTOR/ADMINISTRATIVO (`TermController`), configuración de cobro por carrera = DIRECTOR (`ProgramYearBillingTemplateController.java:74,100`). Unificar obligaría a una pantalla con permisos mixtos por sección.
- Los grados son distintos: el período es global de la institución (1 por año y tipo); "Año lectivo" del Director es por carrera (N carreras por período). Una pantalla única mezclaría un listado global con un selector de carrera.
- Pero son dependientes (el Director no puede crear el año lectivo sin período, `CreateProgramYearBillingTemplateService.java:73`) y hoy el vacío se nota: "Sin años lectivos" (`AniosLectivosSection.jsx:~200`) no dice que primero tiene que existir el período.

Qué cambia para el mockup H3 (nota `Pantallas/Preceptor · Períodos lectivos.md`):
1. El campo **Tipo** pasa de texto libre a `Select` con las 3 opciones del catálogo (en alta; en edición se muestra solo lectura, ya que el tipo es inmutable por API).
2. El título "Año lectivo {year}" de la pantalla del Director debe incluir el tipo cuando haya más de un término del mismo año (cambio chico en `AniosLectivosSection.jsx:170-173`, fuera del alcance del mockup H3 pero necesario).
3. Agregar en la tabla de períodos una columna o chip "Carreras configuradas: N de M" con enlace a Años lectivos (solo si ya se sabe que el rol puede ver el dato; el preceptor no ve `year-billing-templates`: `GET` requiere ADMINISTRATIVO o DIRECTOR, `:94-95`). Alternativa más barata: texto de ayuda "La configuración de cobro por carrera la hace Dirección en Años lectivos".
4. En Años lectivos (Director), el estado vacío agrega "Primero Preceptoría tiene que crear el período lectivo" cuando `GET /terms?status=ACTIVE` viene vacío.
5. Reglas visibles en el alta: error si ya existe (año, tipo); aviso si el rango pisa otro término del mismo tipo (ver preguntas).
6. Roles de la pantalla: ya definido por el backend, preceptor y administrativo. Falta que la pantalla exista también en la navegación del administrativo (hoy solo el preceptor tiene `periodos`: `FE/routes/roleConfig.js:18`, `FE/layouts/PreceptorLayout.jsx:10`); verificar `roleConfig` del administrativo.

## 4. Alcance y estimación (tokens de plataforma)

Backend (~60k):
- Enum `TermType` + `@Enumerated` + DTOs (`CreateTermRequest`, `TermResponse`): ~10k.
- Migración Flyway de normalización + CHECK + DEFAULT + `TermTypeMigrationTest`: ~15k.
- Validación de unicidad `(year, type)` (política + excepción + índice único parcial para términos activos) y tests del controller (matriz de roles ya existe en `AcademicStructureControllerTest.java:379,402`): ~20k.
- Actualizar ~12 archivos de test que hacen `setType("1C")`: ~10k (mecánico, haiku).
- Endpoint que falte: ninguno estrictamente. Opcional: `GET /terms` con `?year=`; hoy filtrar en el cliente alcanza.
- Opcional (si se elige validar solapamiento): política `TermsOfSameTypeCannotOverlap` + IT: +25k.

Frontend (~140k, el ~200k del hueco H3 en el listado de huecos incluye backend + front):
- Hooks `useTerminos` ampliado (listar todos, crear, editar, activar/desactivar, abrir/cerrar/limpiar override): ~25k.
- Pantalla `PreceptorPeriodos` (DataTable con filtros Tipo/Estado, dos pills, DropdownMenu, páginas alta/edición, paso Hoy/Nuevo/Diferencia, Dialogs de acción, estados vacío/carga/error) + tests Vitest + ruta en preceptor y administrativo: ~90k.
- Ajustes en Años lectivos (título con tipo, estado vacío): ~15k.
- Etiquetas en castellano del enum (`lib/enumLabels`): ~5k.

Total H3 con esta decisión: ~200k, consistente con lo ya estimado. Se pueden partir en dos PRs con valor observable cada uno: (1) backend catálogo + migración + pantalla de solo lectura/alta; (2) edición, activación e inscripción. Cada uno ≤100k.

## 5. Preguntas de producto para Gabriel

**P1. ¿Qué tipos de período existen realmente en el instituto?**
- Qué es: el catálogo cerrado se arma con lo que el código ya usa (Anual, 1.er cuatrimestre, 2.º cuatrimestre). Pero eso sale de tests, no del negocio.
- Por qué importa: una vez cerrado el catálogo, agregar uno es una migración, no un tipeo del preceptor.
- Opciones: (a) 3 valores; (b) sumar Trimestral/Verano/Intensivo/Otro.
- Recomendación: (a). Sumar después si aparece un caso real.

**P2. ¿Se permiten dos períodos del mismo año y tipo (por ejemplo dos "Anual 2027")?**
- Qué es: hoy la base lo permite y nadie lo valida.
- Por qué importa: el Director vería dos "Año lectivo 2027" idénticos; la facturación crea una plantilla por (carrera, período) y duplicaría matrícula y cuotas.
- Opciones: (a) prohibir (único por año+tipo); (b) permitir (para reaperturas/cohortes de otoño).
- Recomendación: (a), con el período desactivado excluido de la unicidad.

**P3. ¿Se valida el solapamiento de fechas?**
- Qué es: un 1.er cuatrimestre no debería pisar al 2.º, y un Anual sí abarca a ambos.
- Por qué importa: el cobro y la inscripción usan el rango; un error de fechas pisa las cuotas de otro período.
- Opciones: (a) sin validación (como hoy); (b) advertencia en la pantalla sin bloquear; (c) bloqueo en el backend entre períodos del mismo tipo; Anual vs cuatrimestres se permite.
- Recomendación: (b) para el primer PR y (c) si ves que se repiten errores; bloquear de más rompería carga de instituto con calendarios raros.

**P4. ¿Cambiar el tipo o el año de un período ya creado?**
- Qué es: hoy el API no lo permite (`UpdateTermRequest`).
- Por qué importa: un error de carga obliga a desactivar y recrear, y si ya hay secciones o plantillas de cobro no se puede.
- Opciones: (a) inmutable (como hoy, mockup ya lo refleja); (b) editable mientras no tenga secciones ni plantillas de cobro.
- Recomendación: (a) por ahora, y agregar (b) solo si pasa en la práctica.

**P5. ¿Quién crea los períodos: preceptor y administrativo, o también Dirección?**
- Qué es: el backend permite PRECEPTOR y ADMINISTRATIVO y excluye al DIRECTOR (ya figura como pregunta de la nota de huecos).
- Por qué importa: el Director es quien depende del período para crear Años lectivos; si Preceptoría no lo cargó, queda bloqueado.
- Opciones: (a) mantener; (b) sumar DIRECTOR (un cambio de `@PreAuthorize` en 6 endpoints y su matriz de tests).
- Recomendación: (a) y el aviso cruzado de la sección 3 punto 4. Evalúa (b) si en el instituto no hay preceptor que cargue calendarios.

**P6. ¿Se mantienen los valores en base como inglés (`ANNUAL`, `FIRST_SEMESTER`, `SECOND_SEMESTER`) con etiquetas en castellano en pantalla?**
- Qué es: convención de identificadores del repo.
- Por qué importa: si algún reporte externo lee la tabla directamente, cambia el texto.
- Recomendación: sí, valores en inglés (regla de código nuevo) y etiqueta en el front.

## Limitaciones

No leí `CurricularTerm.java`, `LocalSeedRunner` en detalle ni la rama `demo/seed-data`. No ejecuté tests ni la app. La búsqueda de usos del `type` fue por `git grep` sobre `backend/src` y `frontend/src` (sin resultados de lectura del tipo fuera de `TermResponse`).
