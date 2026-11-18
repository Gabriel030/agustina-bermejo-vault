---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: borrador para revisión de Gabriel (13-nov-2026); bloqueada por las preguntas de la spec funcional (Definition of Ready)
fecha: 2026-11-13
---

# Importación inicial de datos del instituto — spec técnica

Funcional: [[Importación inicial de datos del instituto - funcional]].

## 1. Contexto verificado (leído en el repo, rama del worktree, último Flyway local V222)

Verificado leyendo código (rutas bajo `backend/src/main/java/com/red_escuela/backend/`):

- **No existe carga masiva.** El único cargador de datos es `demo/` (`DemoSeedRunner`, steps `Demo*SeedStep`): solo perfil `demo`, habla **por HTTP** con la propia app (módulo de composición que depende solo de `shared`), y usa `shared/time/ApplicationTime` con un `DemoClock` mutable global (`demo/DemoClock.java`, `travelTo`). No sirve para producción: pasa por todas las reglas y efectos del flujo vivo y manipula un reloj estático.
- **Reloj:** `shared/time/ApplicationTime` (`now()`, `today()`, reloj estático `useClock`); hay `Clock` inyectado solo en puntos como `attendance/api/JustificationDeadlinePolicy` y `SectionAttendanceRecorder`. Las entidades reciben las fechas desde el código que las crea (ej. `StudentOnboarding.registerProspect` usa `ApplicationTime.now()`); las fechas históricas se pasan explícitas.
- **Personas:** `identity/entity/Person.java` (`dni`, `documentType`, `email` **unique**, `file`=legajo, `password`, `grantSystemAccess`, `emailVerified`, roles, `username` unique, `authProvider`), `Student` (`onboardingStatus` PROSPECTO|CONFIRMADO, tutor y contacto de emergencia, `registeredAt`, `withdrawnAt`), `Instructor` (→ `Person`). Creación base en `identity/api/BasePersonCreator`; `identity/api/StudentOnboarding` crea prospectos con rol alumno. Existe `DniAlreadyExistsException`. *No verificado*: si `dni` tiene unique en la base (en la entidad no figura `unique`), si `email` admite null y la forma exacta de `Address`.
- **Estructura:** `academicstructure/entity/`: `Program` (`listPrice`, `listEnrollmentFee` Money, `totalYears`, `totalCreditsRequired`, `level`, `teachingMode`, `status`), `Subject` (`code`, `name`, `gradeMode`, `status` DRAFT|…, `maxFinalExamAttempts`), `ProgramSubject` (año/cuatrimestre curricular, créditos, categoría, recurrencia), `ProgramSubjectPrerequisite` (`requirementType` **APPROVED | PASSED_COURSEWORK**, `minGrade`), `Term` (`year`, `type`, fechas, `status`), `AcademicOfferingCycle` (term+program|course, estados DRAFT, PENDING_APPROVAL, APPROVED, REJECTED…), `SubjectSection` (`code`, `subject`, `term`, `evaluationScheme`, `capacity`, `shift`, `pendingApproval`, `academicOfferingCycle`), `SubjectSectionInstructor`.
- **Inscripciones:** `enrollment/entity/ProgramEnrollment` (`status` ENROLLED|PAUSED|COMPLETED|WITHDRAWN, `enrollmentDate`, `completionDate`, `programCohort`, `currentBillingTemplate`, `admissionApplication`, `pendingGraduationEvent`), `SubjectSectionEnrollment` (`status` ENROLLED, IN_PROGRESS, REGULAR, APPROVED, FAILED, WITHDRAWN, WAITLISTED, WAITLIST_EXPIRED; `attemptNumber`, `finalScore` Grade, `finalGradeType` FINAL_EXAM|PROMOTION). `CourseEnrollment`/`CourseSubjectSectionEnrollment` para cursos.
- **Evaluación:** `GradeItem` (tipo EXAM|TP|FINAL, `sequenceNumber`, `date`, `score` Grade), `ExamBoard`+`ExamBoardRegistration` (mesas de final), `CommissionClosure` (`status` DRAFT_AVAILABLE|TEACHER_CONFIRMED|CLOSED|REOPENED, `reportNumber`, `book`, `folio`, `closedAt`, `closedWithoutTeacherConfirmation`) y `CommissionClosureStudent` (`finalCondition`, `promotionGrade`, tildes de requisitos). Hay `ClosureConfirmationReminderJob`/`SectionEvaluationConfigReminderJob` (recordatorios programados).
- **Asistencia:** `Attendance` es **por fecha y por cursada** (`classDate`, `status` PRESENT|ABSENT|LATE|JUSTIFICATION_PENDING|JUSTIFIED); `ClassSession` por clase. No existe un resumen agregado: importar «solo el resumen» requeriría tabla nueva.
- **Egreso:** `graduation/entity/GraduationRequest` (REQUESTED→ADMIN_VERIFIED→APPROVED|REJECTED), `graduation/certificate/entity/GraduationCertificate` (`code`, `kind` PROGRAM|COURSE, `status` VALID|REVOKED, `registryNumber`, `graduationDate`, `snapshot`, `pdfPath`). `GraduationRequestAutoRequester` crea trámites solos al aprobarse una materia (deuda declarada). `ProgramEnrollment.pendingGraduationEvent` sugiere un evento de egreso ligado a la entidad: **riesgo a verificar** (evitar que `status=COMPLETED` publique `ProgramEnrollmentGraduatedEvent`).
- **Facturación:** `shared/module/BillingMode` = OFF|MIRROR|FULL; `application.properties:218` `platform.provisioning.initial-billing-mode=OFF`; máquina de estados en `platform/domain/BillingModeStateMachine`. La cuenta corriente (`billing/account/domain/CurrentAccountEntryType`: INVOICE_ISSUED, DEBIT_NOTE_ISSUED, PAYMENT_RECEIVED, CREDIT_NOTE_ISSUED, PAYMENT_REVERSED, REFUND_PAID) **no tiene un tipo «saldo de apertura»**. ADR 0006: el modo espejo está decidido pero «el formato de importación externa no está definido y su implementación está bloqueada» (esta spec puede definirlo, ver §9).
- **Reglas de arquitectura** (`docs/context/backend.md`, `modules.md`): capas `shared < identity < academicstructure < enrollment < attendance < evaluation < billing < graduation < announcement < notification`; `academicrecord` y `demo` son módulos de composición; un módulo expone solo `api` (especialistas concretos), `events`, `model`; coordinador → caso de uso → especialista → herramienta; un caso de uso nunca llama a otro; casos de uso nuevos no declaran `@Transactional` (R10, lo abre el especialista/compositor); controllers solo dependen de casos de uso de su módulo (R4); ArchUnit con almacenes congelados (`archunit-frozen/`, `allowStoreUpdates=false`: una violación nueva **rompe el build**). Excepciones de dominio por caso, base según status (`BadRequestException`/`ConflictException` con `{code}`); `@UseCase`; nombres en inglés, sin comentarios/javadoc salvo `package-info.java`.
- **Decisiones de facturación** (`docs/billing/decision-registry.md`): **D-457** orden único de locks del pipeline nocturno (inscripción → cuenta corriente → facturas por id ascendente → descuentos, vía `SubjectLockSequence`); **D-536** (línea 516) precio de lista de carreras/cursos siempre > 0, error `OFFERING_LIST_PRICE_NOT_POSITIVE`; el precio ahora sale de `price_version` (commits `d78bf7cd`, `d09f04ca`). La carga **no contradice** ninguna decisión: no escribe nada de facturación. Ver también `Épica 19/Spec funcional - Proceso de corte de facturación` (saldo de apertura 0, sin backfill).
- **Dependencias:** `poi-ooxml` ya está en `pom.xml:182` (XLSX); para CSV no se verificó librería (usar la que ya haya o `commons-csv`, verificar en el primer paquete).
- **No verificado y a confirmar en el primer paquete:** si `SubjectSection.evaluationScheme` admite null; qué `@PrePersist`/auditoría automática tocan las entidades; qué listeners reaccionan a la mera persistencia (no a eventos de casos de uso); cómo escribe precio el alta de carrera tras `price_version`; límites de `lock_timeout` (10 s, `application.properties:151`) frente a tandas grandes.

## 2. Decisiones tomadas (con motivo)

| # | Decisión | Motivo |
|---|---|---|
| T1 | **Módulo nuevo `dataimport`** (composición, en la capa de `academicrecord`: puede usar `api` de todos) | No pertenece a un dominio; orquesta. `import` es palabra reservada, de ahí el nombre. Declarado con `package-info.java` (Qué es / Expone / No hacer / Ejemplo) |
| T2 | **Cada módulo de dominio expone en su `api` un especialista de carga histórica** (`XxxHistoricalRecorder`, concreto, sin interfaz) que escribe con sus propios repositorios y **no publica eventos ni llama a casos de uso** | Respeta Modulith y el almacén congelado (ningún acceso a repositorios ajenos, cero violaciones nuevas) y evita todos los efectos laterales por construcción |
| T3 | **No usar HTTP ni los casos de uso vivos** (descarta el camino del seed demo) | Los casos de uso aplican reglas vivas (ventanas, cupos, correlativas) y publican eventos (avisos, trámite de egreso automático); además fijan fechas con `ApplicationTime.now()` |
| T4 | **Staging en tablas propias** (`import_row` con `payload jsonb`) y validación en dos etapas: formato por fila, luego referencias/consistencia contra staging+base | El dry-run no toca tablas de negocio; permite reporte completo y reintento |
| T5 | **Trazabilidad por tabla aparte** `import_created_entity` (batch, tipo, id, clave natural), **sin columnas nuevas en las tablas de dominio** | Rollback y auditoría sin migrar ~15 tablas calientes |
| T6 | **Idempotencia por clave natural + hash de contenido** de la fila; nunca sobrescribir (conflicto si difiere) | Re-ejecución segura; el dato académico no se pisa en silencio |
| T7 | **Commit por tandas** (200 filas por transacción, por bloque en orden de dependencias); fallo ⇒ rollback de la tanda, lote PARTIAL, reintento reanuda por filas pendientes | Evita transacciones gigantes y bloqueos largos (`lock_timeout` 10 s); un solo compositor transaccional por tanda (R10) |
| T8 | **Historial cerrado = filas reales en estado terminal + comisión cerrada** (`CommissionClosure` CLOSED con libro/folio/número), no un modelo paralelo | Reutiliza regularidad, correlativas y pantallas existentes sin duplicar lectura; ver riesgos |
| T9 | **Sin reloj estático**: los recorders reciben fechas del archivo; ArchUnit (regla nueva y congelada solo si hay violaciones previas, que no habrá) prohíbe `ApplicationTime` y `Clock.now` dentro de `*HistoricalRecorder` | Fechas históricas reales y sin `DemoClock` en producción |
| T10 | **Importación exige `BillingMode.OFF`** (lectura vía `api` de `platform`) y no hay pipeline nocturno corriendo | Seguro de que no nace deuda; evita choque con D-457 |
| T11 | **Cuentas sin acceso**: `grantSystemAccess=false`, `password=null`, `emailVerified=false`, `onboardingStatus=CONFIRMADO`; la activación es un paso aparte (`Invite`) | Cero mails en la carga, activación controlada por oleadas |
| T12 | **Solo roles alumno y docente importables** | Un archivo erróneo nunca otorga permisos |
| T13 | **Saldos fuera de la primera entrega** (paquete bloqueado hasta nueva decisión D-xxx) | No existe tipo de asiento «apertura»; D-479/Épica 19 dicen saldo 0 |
| T14 | **Asistencia y notas por examen opcionales y por defecto fuera** (según respuestas) | Volumen y valor bajos; el resultado final ya resume la regularidad |
| T15 | **Parser en streaming** (CSV UTF-8 con o sin BOM; XLSX por SAX), validación por fila sin cargar el archivo entero | Miles de filas sin presión de memoria |

## 3. Patrones de implementación

- **Strategy + Registry** (GoF): una `EntityImportDefinition` por bloque (columnas, parser de fila, validador, clave natural, recorder) registrada en `ImportDefinitionRegistry`. Agregar un bloque nuevo no toca el pipeline.
- **Template Method** (GoF): `ImportPipeline` fija el esqueleto (parsear → validar formato → resolver referencias → clasificar → confirmar por tandas → reportar); cada definición rellena los pasos.
- **Anti-corruption layer / Port-Adapter** (DDD táctico): `api` de cada módulo es el puerto por el que `dataimport` escribe; el módulo traduce la fila a sus invariantes. `dataimport` jamás ve entidades ajenas.
- **Value Objects existentes** (`Money`, `Grade`, `Percentage`, `EmailAddress`): el parser construye estos tipos; los errores de formato salen de ahí.
- **Unit of Work por tanda** (compositor transaccional `CommitImportChunkTransaction`): un `@Transactional` por tanda, como pide la plantilla de R10.
- **Idempotent Receiver** por clave natural, análogo a `ProcessedEffectGuard` pero para filas.
- **Sin patrón** en: reporte final (lectura directa) y plantillas (generación directa desde `columns()`).

## 4. Formato de entrada

- **Archivos:** uno por bloque, CSV (UTF-8, con o sin BOM, separador `;` o `,` autodetectado por cabecera, comillas dobles estándar) o XLSX (primera hoja). Nombres fijos de plantilla: `01_personas`, `02_programas`, `03_materias`, `04_plan_estudios`, `05_correlativas`, `06_ciclos`, `07_comisiones`, `08_inscripciones_carrera`, `09_cursadas`, `10_notas_detalle` (opcional), `11_asistencia` (opcional), `12_egresos`, `13_saldos` (bloqueado).
- **Cabecera obligatoria y exacta** (columna por nombre, orden libre; columnas desconocidas → rechazo del archivo).
- **Fechas:** `yyyy-MM-dd` (ISO) o `dd/MM/yyyy`; Excel con celdas de fecha se lee como fecha. Fechas con horas no se aceptan en estos archivos (se asume 12:00 local para columnas `LocalDateTime`, documentado en la plantilla).
- **Números:** nota con punto o coma decimal; montos como número sin símbolo. Se parsean a `Money`/`Grade`.
- **DNI:** se normaliza quitando puntos y espacios; solo dígitos (7–9 para DNI); `documentType` por defecto DNI. Clave natural de persona: `documentType+dni`.
- **Texto:** trim, colapso de espacios, mayúsculas/minúsculas respetadas (los nombres se guardan como vienen).
- **Booleanos:** `SI|NO`. **Enums:** el nombre canónico en inglés del enum (`APPROVED`), con equivalentes en castellano aceptados en la plantilla y listados en la hoja de instrucciones (`aprobada`→`APPROVED`).

### 4.1 Columnas por plantilla (propuesta; las marcadas «verificar» dependen de §1)

**01_personas** (clave: `documentType`+`dni`)
`documentType, dni, firstName, lastName, role(STUDENT|INSTRUCTOR), sex, birthDate, email*, phone, nationality, street, city, province, postalCode, legajo, registeredAt (fecha de ingreso, solo STUDENT), status(ACTIVE|INACTIVE|WITHDRAWN), withdrawalDate, guardianFirstName, guardianLastName, guardianDocumentType, guardianDni, guardianRelationship, guardianPhone, guardianEmail, emergencyContactFirstName, emergencyContactLastName, emergencyContactRelationship, emergencyContactPhone`
Columnas separadas (decisión 14-nov): nombre y apellido; tipo y número de documento (`documentType`: DNI `^\d{7,8}$`, PASSPORT y OTHER `^[A-Za-z0-9]{4,20}$`, verificado en `shared/domain/DocumentType.java`). Hoy `Student` guarda un solo campo `guardianFullName` y un solo `emergencyContactName`, y `guardianDni` sin tipo (se valida siempre como DNI en `StudentOnboarding.applyGuardianDraft`): el importador une «nombre apellido» al guardar y valida el documento del tutor como DNI; guardar el tipo del tutor o separar nombre y apellido en la base exige un cambio de modelo (a decidir). En todos los archivos que identifican al alumno la clave son dos columnas: `documentType` + `dni`. Reglas: `email` obligatorio y único (formato `EmailAddress`); menor de 18 exige tutor (existe `GuardianRequiredForMinorException`, verificar el umbral). Dirección: campos opcionales, verificar `Address`.

**02_programas** (clave: `programName`) — `programName, level, totalYears, totalCreditsRequired, totalHours, teachingMode, status(ACTIVE|INACTIVE), listPrice, listEnrollmentFee, currency(ARS), graduationProfile`
`listPrice` y `listEnrollmentFee` obligatorios > 0 (D-536); el recorder usa el mecanismo vigente de precio (`price_version`), a verificar.

**03_materias** (clave: `subjectCode`) — `subjectCode, name, weeklyHours, gradeMode, maxFinalExamAttempts, status(ACTIVE|INACTIVE)`. Código único verificar en base.

**04_plan_estudios** (clave: `programName`+`subjectCode`) — `programName, subjectCode, curricularYear, curricularTerm, credits, category(MANDATORY|…), recurrence, sortOrder`

**05_correlativas** (clave: `programName`+`subjectCode`+`prerequisiteCode`) — `programName, subjectCode, prerequisiteCode, requirementType(APPROVED|PASSED_COURSEWORK), minGrade`. Validación de ciclos (DFS) por plan.

**06_ciclos** (clave: `year`+`termType`) — `year, termType, description, startDate, endDate, programName` (genera Term + `AcademicOfferingCycle` APPROVED por programa; verificar estados válidos para historial: el ciclo nace cerrado/inactivo).

**07_comisiones** (clave: `sectionCode`) — `sectionCode, subjectCode, year, termType, name, shift, instructorDni, closedOn, actaNumber, actaBook, actaFolio`. Genera `SubjectSection` + asignación docente + `CommissionClosure` CLOSED con `closedWithoutTeacherConfirmation=true`, sin recordatorios (verificar jobs).

**08_inscripciones_carrera** (clave: `dni`+`programName`) — `documentType, dni, programName, enrollmentDate, status(ENROLLED|PAUSED|COMPLETED|WITHDRAWN), completionDate, withdrawalDate, cohortYear, intake(FIRST|SECOND, obligatoria si hay cohortYear)`

**09_cursadas** (clave: `dni`+`programName`+`sectionCode`+`attemptNumber`) — `documentType, dni, programName, sectionCode, attemptNumber, status(REGULAR|APPROVED|FAILED|WITHDRAWN), finalScore, finalGradeType(FINAL_EXAM|PROMOTION), finalDate`
(Estados `ENROLLED/IN_PROGRESS/WAITLISTED` **no se aceptan**: son del flujo vivo.)

**10_notas_detalle** (opcional; clave: `dni`+`sectionCode`+`type`+`sequenceNumber`) — `dni, sectionCode, type(EXAM|TP|FINAL), sequenceNumber, date, score`. Entra como `GradeItem` publicado.

**11_asistencia** (opcional) — detalle: `dni, sectionCode, classDate, status(PRESENT|ABSENT|LATE|JUSTIFIED)`. (Resumen agregado: requiere tabla nueva, solo si la respuesta de Gabriel lo pide.)

**12_egresos** (clave: `dni`+`programName`) — `documentType, dni, programName, graduationDate, registryNumber, legacyTitleNumber`. Crea `GraduationRequest` APPROVED histórica y marca la inscripción COMPLETED; certificado `GraduationCertificate` solo si se decide (pregunta 8).

**13_saldos** — **no se implementa** hasta decisión (ver §9).

## 5. Efectos colaterales: cómo se evitan

| Riesgo | Control |
|---|---|
| Notificaciones, mails, eventos | Los recorders no usan casos de uso ni `ApplicationEventPublisher`; no hay `@EventListener` que reaccione a persistir entidades (**a verificar**: grep de `@PostPersist`, `AbstractAggregateRoot`, en `ProgramEnrollment` en particular). Red de seguridad: test que cuenta filas en `notification`, `notification_delivery`, `event_publication` (Modulith outbox), `processed_effect`, `email_verification_token`, `password_reset_token` antes y después |
| Facturación | `BillingMode.OFF` obligatorio (T10); recorders no importan nada de `billing`; el test de sabotaje cuenta `invoice`, `payment`, `current_account_entry`, `payment_allocation`, `payment_plan_selection` = sin cambios |
| Correlativas | Las cursadas históricas se cargan en estado terminal sin pasar por el chequeo de inscripción; las correlativas se validan en la **carga de datos** (coherencia), no al guardar |
| Egreso automático | El recorder de cursadas **no** invoca `GraduationRequestAutoRequester`; los egresos entran por su propio bloque |
| Recordatorios de cierre | Comisiones históricas nacen `CLOSED`; el job de recordatorio filtra por estado (verificar) y se agrega test |
| Reloj | T9; fechas del archivo; las columnas de auditoría automática registran el momento real de importación (verdadero) |
| Cuentas | T11/T12; contraseña nula; sin tokens; invitación aparte reutilizando `PasswordResetCodeRequester`/flujo de «olvidé mi contraseña» |
| Concurrencia con pipeline nocturno (D-457) | OFF ⇒ el pipeline no emite; igualmente la tanda toma el lock por alumno en el orden inscripción→cuenta, y se verifica con un test concurrente |
| Doble importación | Índice único parcial en `import_batch` (un lote activo por instituto) |

## 6. Flujo técnico y estados

`import_batch.status`: `DRAFT` → `FILES_UPLOADED` → `VALIDATING` → `VALIDATED` | `VALIDATION_FAILED` → `COMMITTING` → `COMMITTED` | `PARTIAL` | `FAILED` → `SEALED`; `ROLLING_BACK` → `ROLLED_BACK`. Validación y commit corren **asíncronos** (`@Async` con executor dedicado de 1 hilo, estado consultable por polling) para no atar un request HTTP; el commit toma un lock de aplicación por lote.

Dry-run: parsea → `import_row` (PENDING) → valida formato (V1) → resuelve referencias contra base+staging (V2: existe la materia, existe el alumno, ciclo, ciclos de correlativas, precios, fechas coherentes) → clasifica cada fila: `VALID`, `ERROR`, `UNCHANGED` (clave existente e igual), `CONFLICT` (clave existente distinta). Solo escribe tablas `import_*`.

Commit: por bloque en orden `personas → programas → materias → plan → correlativas → ciclos → comisiones → inscripciones → cursadas → [notas → asistencia] → egresos`; dentro del bloque, tandas de 200; cada tanda: relee las filas `VALID` pendientes, vuelve a chequear claves (carrera con otra importación o alta manual), llama al recorder del módulo, registra `import_created_entity`, marca `COMMITTED`. Fallo de la tanda ⇒ rollback de la tanda, filas `FAILED` con error, batch `PARTIAL`. `POST retry` retoma `VALID/FAILED` pendientes.

Rollback: orden inverso por `import_created_entity`, con chequeo de **dependientes ajenos** (por ejemplo, sesiones de login, filas de `SubjectSectionEnrollment` no creadas por el lote que referencian a la persona). Si hay, `409 IMPORT_ROLLBACK_BLOCKED` con la lista. `seal` fija el lote y desactiva rollback.

## 7. Diseño técnico

### 7.1 Esquema (migración propuesta; tomar el siguiente número libre de `origin/develop` y `origin/master` al abrir el PR: hoy el último local es V222)

- `import_batch(id, name, status, institution_id, created_by_person_id, created_at, validated_at, committed_at, sealed_at, sealed_by_person_id, billing_mode_at_commit, summary jsonb, version)`; índice único parcial `(institution_id) where status in ('VALIDATING','COMMITTING','ROLLING_BACK')`.
- `import_file(id, batch_id, entity_type, original_name, sha256, size_bytes, row_count, storage_path, uploaded_at)`; único `(batch_id, entity_type)`.
- `import_row(id, batch_id, entity_type, row_number, natural_key, content_hash, payload jsonb, status, errors jsonb, committed_entity_id)`; índices `(batch_id, entity_type, status)` y `(batch_id, entity_type, natural_key)` único.
- `import_created_entity(id, batch_id, entity_type, entity_id, natural_key, created_at)`; índice `(batch_id, id desc)`.
- `import_batch_event(id, batch_id, type, actor_person_id, at, detail jsonb)` (auditoría: creado, archivo subido, validado, importado, reintento, rollback, sellado).
- CHECK por enum persistido como STRING (`import_batch_status_enum`, etc.), exigido por `EnumCheckConstraintsTest`; agregar las entradas al bloque de `docs/release/pre-migration-checks.sql` si corresponde. Las tablas `import_*` son nuevas y chicas: no aplican los cuidados de `NOT VALID`/`VALIDATE`.
- Sin cambios en tablas de dominio salvo lo que descubra el paquete de personas/estructura (p. ej. si `SubjectSection.evaluationScheme` fuera obligatorio, se crea un esquema histórico «Sin esquema (histórico)» como dato, no un cambio de DDL).

### 7.2 Paquetes y clases

```
dataimport/
  package-info.java            composición; Expone: nada hacia otros módulos
  controller/DataImportController
  usecase/batch/    CreateImportBatchUseCase, UploadImportFileUseCase, GetImportBatchUseCase, ListImportBatchesUseCase, DownloadImportTemplateUseCase
  usecase/validation/ ValidateImportBatchUseCase
  usecase/commit/   CommitImportBatchUseCase, RetryImportBatchUseCase
  usecase/rollback/ RollbackImportBatchUseCase, SealImportBatchUseCase
  usecase/report/   DownloadImportErrorsReportUseCase, DownloadImportFinalReportUseCase
  specialist/       ImportFileParser (CSV/XLSX streaming), ImportTemplateWriter, ImportRowValidator, ImportReferenceResolver, ImportRowClassifier,
                    CommitImportChunkTransaction (@Transactional, compositor), ImportRollbackExecutor, ImportReportWriter, ImportBatchGuard (rol, billing OFF, un lote activo)
  importer/<bloque>/ <Bloque>ImportDefinition (columns, parse, validate, naturalKey, recorder call)
  entity/ repository/ dto/ exception/
```

Cada módulo de dominio agrega en su `api/` (concreto, sin interfaz, sin `@Transactional` propio: lo abre el compositor de `dataimport`... **ojo**: R10 exige que el especialista más externo declare la transacción; aquí `CommitImportChunkTransaction` (en `dataimport/specialist`) es ese compositor, y los recorders llevan propagación por defecto):

- `identity/api`: `HistoricalPersonRecorder` (persona, `Student`/`Instructor`, rol, sin acceso).
- `academicstructure/api`: `HistoricalStructureRecorder` (programa, materia, plan, correlativas, `Term`+ciclo, `SubjectSection`+docente), `PrerequisiteCycleChecker`.
- `enrollment/api`: `HistoricalEnrollmentRecorder` (`ProgramEnrollment`, `SubjectSectionEnrollment` terminales).
- `evaluation/api`: `HistoricalClosureRecorder` (cierre CLOSED con acta), `HistoricalGradeRecorder` (opcional, `GradeItem`).
- `attendance/api`: `HistoricalAttendanceRecorder` (opcional).
- `graduation/api`: `HistoricalGraduationRecorder`.
- `platform/api`: lectura del `BillingMode` (ya existe superficie en `platform/api`; verificar).

Nombres con sustantivo de rol (ADR 0007). Capa: `dataimport` sobre todos; no hace falta declarar excepciones al `ModularityTest` si `dataimport` se declara módulo de composición como `academicrecord`.

### 7.3 Endpoints y contrato (todos `@PreAuthorize("hasAnyRole('DIRECTOR','PLATFORM_ADMIN')")`; verificar los nombres exactos de rol en `Role`)

| Método y ruta | Descripción | Respuestas |
|---|---|---|
| `GET /data-imports/templates/{entityType}?format=csv|xlsx` | Plantilla vacía con cabecera y fila de ejemplo + hoja de instrucciones | 200 archivo |
| `POST /data-imports` `{name}` | Crea lote | 201 `{id,status}`; 409 `IMPORT_ALREADY_RUNNING`, `BILLING_MODE_NOT_OFF` |
| `POST /data-imports/{id}/files/{entityType}` multipart | Sube archivo (reemplaza el anterior del mismo tipo) | 200 resumen; 400 `IMPORT_FILE_INVALID_HEADER`, `IMPORT_FILE_TOO_LARGE`, `IMPORT_TOO_MANY_ROWS` |
| `POST /data-imports/{id}/validate` | Dispara validación (202) | 202; 409 estado inválido |
| `GET /data-imports/{id}` | Estado, progreso, contadores por bloque | 200 |
| `GET /data-imports/{id}/errors?entityType=&page=&size=` / `.../errors.csv` | Errores por fila | 200 |
| `POST /data-imports/{id}/commit` `{onlyValidRows?:false}` | Dispara importación (202) | 202; 409 `IMPORT_NOT_VALIDATED`, `BILLING_MODE_NOT_OFF` |
| `POST /data-imports/{id}/retry` | Reintenta tandas fallidas | 202 |
| `POST /data-imports/{id}/rollback` | Deshace lote | 202; 409 `IMPORT_ROLLBACK_BLOCKED` (con detalle) |
| `POST /data-imports/{id}/seal` | Sella | 200; 409 |
| `GET /data-imports/{id}/report.csv` | Reporte final | 200 |
| `GET /data-imports` | Lista de lotes | 200 |

Errores de fila: `{entityType,rowNumber,column,code,message}` con códigos estables (`DNI_DUPLICATED_IN_FILE`, `EMAIL_ALREADY_REGISTERED`, `SUBJECT_NOT_FOUND`, `PREREQUISITE_CYCLE`, `PRICE_NOT_POSITIVE`, `FINAL_SCORE_REQUIRED`, `DATE_BEFORE_ENROLLMENT`, etc.). El contrato HTTP de los 400/409 sigue `{code}` (no cambiar el formato de `ErrorCodeResponse`).

### 7.4 Límites

- Archivo: 10 MB; 50.000 filas por archivo; 300.000 filas por lote (a recalibrar con la respuesta sobre volumen). Multipart máximo declarado en `application.properties` solo para estas rutas (verificar cómo se limita hoy).
- Tanda de commit: 200 filas; `flush/clear` del `EntityManager` por tanda; `lock_timeout` 10 s respetado (si una tanda excede, falla y se reintenta).

### 7.5 Seguridad y auditoría

Rol exacto a verificar; autoría desde `CurrentPersonService.resolveCurrentPerson()` (nunca de un id de URL). Todo evento relevante se guarda en `import_batch_event`; los archivos conservan hash; los datos personales del archivo no se loguean (solo `batchId`, tipo, número de fila). Los archivos subidos se guardan vía `shared/storage/FileStorageService` y se eliminan al sellar + N días (política a definir; los datos personales de staging también se purgan al sellar, dejando solo conteos y errores sin PII).

## 8. Observabilidad

`MDC: importBatchId`. Logs INFO por transición de estado y por bloque (conteos), WARN por conflictos/tandas fallidas, ERROR por falla inesperada con `batchId` y `entityType` (sin PII). Contadores Micrometer si ya hay registro (verificar): `import_rows_total{entityType,result}`, `import_chunk_duration`. El reporte final es la herramienta de soporte principal: cualquier fila se puede rastrear hasta su entidad creada vía `import_created_entity`.

## 9. Saldos y modo espejo (no implementar sin decisión)

Para que una deuda vieja aparezca en la cuenta corriente hace falta un tipo de movimiento de apertura (hoy no existe en `CurrentAccountEntryType`), una decisión D-xxx en el registro de facturación (reabre el choque D-479 vs. 31-oct ya documentado en la spec de corte) y su validación por el motor (D-457). Alternativa sin tocar el motor: **modo espejo** (ADR 0006), donde la deuda previa se importa como dato informativo sin generar cobranza; el formato de ese archivo (`13_saldos`: `dni, concept, amount, dueDate, note`) lo define esta spec solo como borrador. Ambas variantes quedan bloqueadas hasta la respuesta de Gabriel.

## 10. Tests

Niveles según `docs/context/testing.md` (leer antes de implementar; no releído aquí).

- **Unitarios:** parser (BOM, `;`/`,`, comas decimales, fechas dd/MM y ISO, celdas Excel de fecha), normalizador de DNI, cada validador (un test por código de error), detección de ciclos de correlativas, clasificador (VALID/UNCHANGED/CONFLICT), hash de fila.
- **Integración (Postgres real):** `importsStudentsWithoutAccessOrNotifications`, `dryRunWritesNothingToBusinessTables` (conteo de todas las tablas de negocio antes/después), `commitIsIdempotentOnSecondRun`, `chunkFailureRollsBackOnlyThatChunkAndRetryResumes` (usando `AtomicityTestSupport`/`FailingStep` en la tanda N), `rollbackRemovesOnlyBatchRows`, `rollbackBlockedWhenForeignActivityExists`, `sealedBatchCannotBeRolledBack`, `billingNotOffRejectsImport`, `onlyOneActiveBatchPerInstitution`, `historicalDatesArePreserved`, `importedApprovalSatisfiesPrerequisiteOfNextSubject`, `importedGraduatedStudentGetsNoNewGraduationRequest`, `closedHistoricalSectionIsNotRemindedNorEditable`.
- **Tests con sabotaje** (verifican que el test detecta la falla, patrón del repo): (1) `noSideEffectsAfterImport` cuenta `notification`, `notification_delivery`, `event_publication`, `processed_effect`, `invoice`, `payment`, `current_account_entry`, tokens de mail y mocks del gateway de mail = 0 cambios; **sabotaje:** un fixture reemplaza el recorder por una versión que llama al caso de uso vivo y se verifica que el test **falla**; (2) regla ArchUnit «`*HistoricalRecorder` no usa `ApplicationTime`, `ApplicationEventPublisher` ni `usecase`» con test negativo de fixture; (3) sabotaje de idempotencia (clave natural alterada ⇒ duplicados detectados); (4) sabotaje de rollback (borrar fuera de orden ⇒ violación de FK detectada).
- **Concurrencia (D-457):** `importWhileNightlyPipelineRunsDoesNotDeadlock` (timeout de lock corto, mismo patrón que la decisión).
- **Volumen:** 10.000 personas y 100.000 cursadas sintéticas con relaciones plausibles; límites de tiempo y de memoria declarados en el test (por ejemplo, heap acotado y sin crecimiento lineal del contexto de persistencia); se mide y se reporta, sin números inventados de antemano.
- **Seguridad:** Preceptor/Docente/Alumno → 403 en cada endpoint; Director del instituto A no ve lotes del B (si aplica multi-instituto).
- **Front (al llegar):** Vitest de las pantallas y pruebas Playwright de un flujo selectivo (subir, validar con errores, corregir, importar).
- **Mutación:** PIT no aplica (no es dominio puro de facturación).

## 11. Alcance explícito

Entra: módulo `dataimport`, tablas `import_*`, bloques 01–09 y 12, validación/commit/reintento/rollback/sello, reporte, plantillas, pantalla del asistente, tests anteriores. Opcionales según preguntas: 10, 11. No entra: saldos, cursos cortos, conectores, mapeo configurable de columnas, adjuntos, staff con permisos.

## 12. Plan de paquetes (≤100.000 tokens c/u; orden por dependencia)

Orden de lanzamiento: ninguno se lanza antes de responder las preguntas de la spec funcional (Definition of Ready). Estimaciones orientativas, no medidas.

| Paquete | Contenido | Depende de | Revisión |
|---|---|---|---|
| A. Mockup del asistente | Diseño de pantalla Importación inicial (lista de lotes, subida por bloque, validar, errores por fila, importar, rollback/sellar) pasando por `ux-advisor`; Artifact (skill del mockup) | — | UX, aprobación de Gabriel (front primero) |
| B. Fundaciones | Módulo `dataimport` + `package-info`, migración `import_*`, entidades/repos, parser CSV/XLSX streaming, plantillas descargables, crear lote/subir/estado, seguridad por rol, `ImportBatchGuard`, auditoría, tests unitarios y de seguridad; verificar los «no verificados» de §1 | A (opcional en paralelo: backend puede ir antes si el contrato está fijo) | Sí: seguridad y arquitectura (ModularityTest/ArchUnit) |
| C. Personas | `HistoricalPersonRecorder`, definición 01, validadores, dry-run + commit de personas, test de sin acceso y sin mails | B | **Sí**: identidad, duplicados, datos personales |
| D. Estructura | Definiciones 02–05 (programas con D-536, materias, plan, correlativas con ciclos), recorders en `academicstructure/api` | B | **Sí**: precios (plata) y correlativas |
| E. Ciclos y comisiones históricas | Definiciones 06–07, cierres CLOSED con acta, docentes | C, D | Sí: datos académicos |
| F. Inscripciones y cursadas | Definiciones 08–09, recorders de `enrollment`, test de correlativas satisfechas, sin egreso automático | C–E | **Sí: el más delicado** (historial) |
| G. Egresos | Definición 12, `HistoricalGraduationRecorder`, (certificado según respuesta) | F | Sí |
| H. Commit robusto, reintento, rollback y sello | Tandas, `FailingStep`, `ImportRollbackExecutor`, `seal`, reporte final | B–G | **Sí**: borrado de datos |
| I. Volumen y red de seguridad global | Test de efectos laterales con sabotaje, concurrencia D-457, volumen, ArchUnit de recorders | H | Sí |
| J. Pantalla del asistente | Front según el mockup aprobado (React/shadcn/TanStack, textos en castellano) | A, H | UX |
| K. Notas detalladas y asistencia (solo si se piden) | Definiciones 10 y 11 | F | Sí |
| L. Invitaciones por oleadas | Acción «Invitar» (reutiliza el flujo de «olvidé mi contraseña»; límites de envío; mock/real del gateway de mail) | C | Sí: envía mails |
| M. Saldos / modo espejo | **Bloqueado**: requiere nueva decisión D-xxx y revisión de billing | decisión de Gabriel | Obligatoria (plata) |

Riesgos: (datos académicos) una cursada mal importada altera correlativas y regularidad de por vida: de ahí la validación en dos etapas, reporte previo y rollback antes de sellar; (plata) cualquier fuga hacia billing se evita por construcción + el seguro de modo OFF + test de sabotaje; (operativo) tandas largas contra `lock_timeout` de 10 s; (arquitectura) la regla R4/R10 y los almacenes congelados no admiten atajos de acceso a repositorios de otro módulo; (datos) mails faltantes o duplicados en el origen; (plan de estudios) precios obligatorios en programas sin vigencia.

## 13. Verificación (cuando se implemente)

- `./mvnw clean verify` completo en local antes de abrir cada PR (CI local; GitHub Actions sin minutos).
- Migración: `git fetch`, último `V*.sql` en `origin/develop` y `origin/master`; probar sobre una base con datos reales de ensayo.
- Prueba general con el archivo real del instituto en un entorno de ensayo (no en producción) y comparar conteos fuente vs. base; informe de discrepancias firmado por el Director antes del sellado.
- Revisar manualmente: login de un alumno importado falla; un alumno importado ve su historial; inscribir a uno en una materia con correlativa cumplida funciona.
- Confirmar que `notification*`, `event_publication`, `invoice`, `payment`, `current_account_entry` no cambiaron de conteo.
