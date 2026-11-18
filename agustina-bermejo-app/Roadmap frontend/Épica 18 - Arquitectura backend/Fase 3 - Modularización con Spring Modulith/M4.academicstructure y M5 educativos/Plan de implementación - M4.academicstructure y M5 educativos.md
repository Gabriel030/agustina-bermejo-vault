---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: fase 1 implementada (PR #397, mergeada); fases 2 a 8 diseñadas, no implementadas (30-oct-2026). Ver Errata 30-oct-2026. Las 5 preguntas abiertas están decididas; la decisión 4 y la regla estricta de ArchUnit (sin excepciones ni almacenes nuevos) se confirmaron el mismo día.
---

# Plan de implementación — M4.academicstructure + M5 de los consumidores educativos

## Errata 30-oct-2026 (tras M4.a1, #397)

La fase 1 quedó mergeada en PR #397 (puertos en `academicstructure.api`, adaptadores en `academicstructure.service`). El código mergeado desmiente los puntos de abajo. Esta errata prevalece sobre el cuerpo del plan y de las fases; los documentos ya están corregidos donde aplica.

1. **Ubicación.** Los puertos `*Queries` viven en `academicstructure.api` (no en `usecase`). Los records, en `academicstructure.dto` (`@NamedInterface("api")`). Los enums `CurricularTerm`, `InstructorRole`, `RequirementType` y `SectionKind`, en `academicstructure.domain` (`@NamedInterface("model")`), no en `model`, `dto` ni `entity`. Los adaptadores `Repository*Queries` van en `academicstructure.service`, con `@Transactional(readOnly = true)` y `Propagation.MANDATORY` en los `lock*`. Motivo: es el precedente de enrollment, billing y academicstructure (`OfferingCurrencyLookup` en `api`, `RepositoryOfferingCurrencyLookup` en `service`) y evita tres choques con reglas de ArchUnit encontrados al implementar: (a) ciclo de slices dto<->entity si los enums van a `dto`; (b) ciclo service<->usecase si los puertos viven en `usecase` y sus adaptadores en `service` (`QualityRulesTest.featureSubpackagesAreFreeOfCycles`); (c) la regla `QualityRules.transactionsAreDeclaredOnlyInServicesAndUseCases` si los adaptadores van a un paquete nuevo `adapter`. La afirmación de la spec de que "no hay regla que prohíba `entity -> dto`" era falsa.
2. **Enums.** La fase 1 los movió a `domain`, no a `model`. `SectionKind` también va a `domain`, porque `api` no puede depender de `usecase`.
3. **Records de lectura por id.** `findEvaluationSchemeId` se resuelve con un `@Query` que devuelve solo el id, sin tipar `EvaluationScheme`, precedido de `existsById` (que lanza `SectionNotFoundException`). No navega `section.getEvaluationScheme()`.
4. **Almacenes (tabla real del PR #397).** `modulith-baseline/evaluation.txt`: 5 reescrituras por cambio de paquete del enum (`entity.InstructorRole` -> `domain.InstructorRole`), conteo igual. `archunit-frozen/6c808b55-...`: 2 líneas borradas. Resto sin cambios. No hubo ganancia directa de violaciones en la fase 1, salvo lo que lista el PR. La previsión original de bajar 36 (34 evaluation, 1 attendance, 1 announcement) más las cifras estimadas de enrollment y billing no está confirmada por el PR: se mide en cada fase.
5. **Fases 4 a 8.** Los nombres de puertos son `academicstructure.api`, no `academicstructure.usecase`. Regla que aplica a todas las fases: si el consumidor necesita más de lo que expone el puerto, se agrega el método mínimo al puerto (record + adaptador en `service` + test). No se acepta una excepción a ArchUnit.
6. **Registro.** Se agrega la fila 6, "Decisión 4 (final, 30-oct-2026): api + service", en la sección 6. La fila 4 queda superada por ella.

Documentos corregidos por esta errata: este plan (encabezado de estado, sección "Conflicto resuelto", convenciones, tabla de fases, sección 2 y registro) y las fases 1 a 8.

Refina [[Fase M4 - APIs públicas por módulo]] (sección M4.academicstructure) y [[Fase M5 - Corte de dependencias por módulo]] para los módulos educativos. Decisión de producto del 30-oct-2026: el motor de facturación se cierra y se pausa, así que **billing queda fuera** (sus 81 violaciones hacia academicstructure se resuelven después con los mismos puertos, ver sección 3). `academicrecord` es módulo de composición: hoy tiene 0 violaciones hacia academicstructure y no necesita puertos propios.

**Método.** Cada fase de abajo es autocontenida: un agente implementador lee solo su documento más las "Convenciones compartidas" de esta nota. Orden por dependencia real.

Todos los datos salen de `origin/develop` (línea base `backend/src/test/resources/modulith-baseline/*.txt`, `docs/context/modules.md` y el código en esa rama). Los números marcados "exacto" salen de las líneas detalladas de la línea base; los marcados "estimado" salen de contar referencias en el código, porque `enrollment.txt` y `billing.txt` guardan solo `COUNT academicstructure N`, sin detalle por clase.

## Conflicto resuelto 30-oct-2026 (decisión 4 y regla estricta de ArchUnit)

> Superado en su parte de ubicación por la decisión 4 final (api + service), ver la Errata. La regla estricta de ArchUnit y la prohibición de almacenes nuevos siguen vigentes.

Gabriel confirmó el 30-oct-2026: los puertos iban en `academicstructure.usecase` con nombres `*Queries` (superado: ahora `academicstructure.api`) (`docs/context/modules.md`, "Agregar una consulta pública"), y **no se relaja ninguna regla ni se re-congela ningún almacén** ("vamos con la regla más estricta"). Verificación (lectura de código; no se ejecutó `QualityRulesTest`):

- Spring Modulith lo permite: `academicstructure/usecase/package-info.java:1` ya es `@NamedInterface("api")` (solo el paquete raíz, no los subpaquetes `usecase/term`, `usecase/cycle`, `usecase/classroom`) y los consumidores declaran `academicstructure :: *` (línea 1 de cada `package-info.java`). Precedente de consumo: `billing/collections/service/LateFeeFreezeResolver.java` -> `enrollment.usecase`, y D-185 de `modules.md`.
- `ArchitectureRules.java:230-239` queda igual: una clase de `academicstructure.usecase..` solo puede depender de `repository`, `policy`, `domain`, `service`, `dto`, `usecase`, `shared`, `billing.operation`, `java`, `org.springframework`, `jakarta.transaction`, `org.slf4j`. Store congelado `archunit-frozen/6d7c0bc0-...` (183 entradas) con `allowStoreUpdates=false` (`archunit.properties:3-4`). Un puerto no puede nombrar ningún tipo de `entity` ni de `exception` en su firma.
- **Reglas de diseño que salen de eso (obligatorias en todas las fases):**
  1. Los puertos devuelven **solo records de lectura** (nunca entidades) y reciben/devuelven ids, `java.*` o enums de `domain`/`dto`. Los records viven en `academicstructure.dto` (paquete permitido y existente) y llevan `@NamedInterface("api")` a nivel de tipo para que otros módulos los vean. El enum `SectionKind` vive en `domain`.
  2. Los **enums** `CurricularTerm`, `InstructorRole` y `RequirementType` hoy están en `academicstructure.entity` (verificado). Ubicación mínima: **mover a `academicstructure.domain`** (decisión final: no `dto`, porque dto<->entity cierra un ciclo de slices). Mantienen `@NamedInterface("model")` a nivel de tipo. Costo: 45 archivos de `main` y `test` con imports a actualizar (mecánico); sin JPQL con el nombre completo de estos tres enums (el único JPQL con FQN es `TeachingMode`, que no se mueve); Hibernate no depende del paquete del enum. Efecto en almacenes según el PR #397: 2 líneas borradas de `archunit-frozen/6c808b55` y 5 reescrituras de `evaluation.txt` (ver Errata, punto 4). Se hace en la fase 1.
  3. Cuando el consumidor necesita **asignar una relación JPA** (anuncio, sesión de clase, mesa de examen, inscripción), valida con el puerto (`requireExists`/`exists`, que lanza adentro la excepción de no encontrado) y asigna `entityManager.getReference(Tipo.class, id)` con el `Tipo` ya `model` (Program, Course, Subject, SubjectSection, CourseSubjectSection, Instructor, Term, CourseSubject), igual que hoy con `Person`/`Student`. No cambia el modelo JPA ni la base.
  4. **Locks**: ningún consumidor usa el retorno de `findByIdForUpdate` (verificado en `CourseEnrollmentService.java:190,201,248,259`, `CourseSectionEnrollmentService.java:49`, `SubjectSectionEnrollmentService.java:235,246`), así que `lock*` devuelve `void` y es `MANDATORY`.
  5. **Comportamiento de entidad que se consume**: se mueve a un record de `dto` que contiene la lógica (la entidad delega en él, una sola fuente) o el puerto responde la pregunta. Ver casos abajo.

**Casos donde el consumidor hoy usa la entidad completa (y solución estricta).** Revisados en el código de la rama actual; el agente de cada fase los reconfirma.

| # | Caso (archivo:línea) | Por qué necesita la entidad | Solución estricta | Fase |
|---|---|---|---|---|
| C1 | `enrollment/service/SubjectSectionEnrollmentService.java:290-305` (`Term.isEnrollmentClosedByOverride`, `isEnrollmentOpenAt`, `InvalidDateRangeException`) | comportamiento de dominio | `TermQueries.findEnrollmentWindow(termId)` -> record `TermEnrollmentWindow` en `dto` con `closedByOverride()`, `isOpenAt(now)` y la validación de rango (la lógica se mueve al record; `Term` delega). El caller ya no recibe `Term` | 3, 8 |
| C2 | `enrollment/service/CourseEnrollmentService.java:124-132` (`Course.isRegistrationOpenAt`, ventana mal configurada), `:192` (`hasCapacityFor`), `CourseEnrollmentWaitlistExpiryJob.java:37-38` (`waitlistDeadlineHasPassed`), `:147` (`course.getTerm().getId()`) | comportamiento de dominio | record `CourseRegistrationWindow` (start, end, `isOpenAt`, `isMisconfigured`) y `CourseQueries.hasCapacityFor(courseId, occupied)`; `findCourseIdsWithWaitlistDeadlinePassed(today)` devuelve ids; `termId` en `CourseView`. La entidad `Course` delega en esos records/métodos | 3, 7 |
| C3 | `SubjectSectionEnrollmentService.java:96-205,261` y `CourseEnrollmentService.java:143-170,199-205` (`section.getSubject().getId()`, `getTerm().getId()`, `getCapacity()`, `calculateStatusByCapacity(section)`) | datos de la comisión | `SectionQueries.findProgramSection(id)` -> `ProgramSectionView(id, subjectId, termId, capacity, name)` y `findCourseSection(id)` -> `CourseSectionView(id, courseSubjectId, courseId, termId, capacity, name)`; el método privado recibe la vista | 1, 7, 8 |
| C4 | `evaluation/usecase/sectionevaluationconfig/ApproveSectionEvaluationConfigService.java:76` y `SectionEvaluationConfigInstructorAccess.java:49-52` (`leadInstructorPerson` devuelve `Person`, que viaja dentro de `SectionEvaluationConfigApprovedEvent`, clase en `notification`) | entidad `Person` en un evento | el puerto devuelve `personId` (`findProgramSectionLeadPersonId`); evaluation arma `Person` con `getReference`. **A verificar en la fase 6:** que el listener del evento sea síncrono (misma transacción); si no, usar un lookup de identity (`identity.api`) que devuelva los datos | 6 |
| C5 | `enrollment/dto/SectionEnrollmentResponse.java:50-58` (`getSubjectSection().getInstructors()`: colección lazy de `SubjectSectionInstructor`) | lazy loading | `SectionInstructorQueries.findProgramSectionInstructors(ids)` por lote (R6) | 8 |
| C6 | `announcement/service/audience/SectionSnapshotLoader.java:69-70,91-92` (`section.getEvaluationScheme()`) | navegación de relación hacia evaluation | `SectionQueries.findEvaluationSchemeId(kind, id)` -> `Optional<Long>`; announcement resuelve el esquema por la vía que hoy usa para `EvaluationScheme` (no exportada por evaluation: ver el `COUNT`/líneas de evaluation en `announcement.txt`, fuera de esta spec) | 5 |
| C7 | `academicstructure/entity/SubjectSection.java:13` y `CourseSubjectSection.java:13` (`@ManyToOne EvaluationScheme`) | relación JPA | **BLOQUEADO: requiere cambio de diseño.** Eliminar esas 2 líneas exige cambiar la relación por `evaluationSchemeId`, que está prohibido (no se cambia el modelo JPA). Quedan 2 líneas en `academicstructure.txt` y el par de `cycles.txt`; los 5 usos de servicio sí se cortan (fase 2) | 2 |

Asignaciones de relación que usan `getReference` (C-ref, sin entidad completa): `announcement/usecase/announcement/CreateAnnouncementService.java:96-101`, `attendance/service/ClassSessionUpserter.java:37-69` y `Load*SectionAttendanceService.java:~77` (`setRecordedBy`, `setCreatedBy`: `Instructor`), `evaluation/service/ExamBoardService.java:85-124` (`Term`, `Subject`, `CourseSubject`, `Instructor`), `enrollment/.../ProgramEnrollmentService.java:125-148` y `RequestProgramEnrollmentApplicationService.java:54` (`Program`), `RequestDirectorApprovalService.java:55-62` (`Subject`), `CourseEnrollmentService.java:182` y `SubjectSectionEnrollmentService.java:121` (comisión).

**Resumen por puerto (11):** 6 entran sin excepciones (`SectionTeachingQueries`, `HolidayQueries`, `InstructorQueries`, `SectionScheduleQueries`, `ProgramQueries`, `SubjectQueries`); 2 requieren mover un enum de `entity` a `domain` (`SectionInstructorQueries` por `InstructorRole`, `ProgramCurriculumQueries` por `CurricularTerm` y `RequirementType`); 3 requieren records con comportamiento o vistas (`SectionQueries` C3/C6, `TermQueries` C1, `CourseQueries` C2). Ninguno de los 11 queda bloqueado; sí queda bloqueado un punto fuera de los puertos: C7.

## Tabla de fases

La antigua fase 1 se partió en 1 y 2 (decisión 5); las demás se renumeraron (+1).

| Fase | Contenido | Documento | Ganancia en violaciones | Tokens de trabajo |
|---|---|---|---|---|
| 1 | M4.a1: `model` (Term, CourseSubject) + enums a `domain` + puertos de comisión, docente, feriado (solo records) | [[Fase 1 - M4.a1 Puertos de comisión y modelo]] | Sin confirmar en #397: el PR reporta 5 reescrituras en `evaluation.txt` y 2 líneas borradas en `archunit-frozen` (Errata, punto 4). Previsión original: 36 exacto (evaluation 34, attendance 1, announcement 1) + ~30 enrollment estimado + ~24 billing estimado | ~50k |
| 2 | M4.a2: salidas de academicstructure (servicios hacia evaluation, COUNT enrollment 1, COUNT billing 2) e identity -> `InstructorRepository`; sin tocar el modelo JPA | [[Fase 2 - M4.a2 Salidas de academicstructure e identity]] | de las 6 (7 medidas hoy) líneas hacia evaluation bajan las 4 o 5 de servicios; las 2 de entidades quedan (C7, bloqueado: exige cambiar el modelo JPA); + 3 por COUNT (enrollment 1, billing 2) + 1 identity (`InstructorRepository`; `identity.txt` trae además la de `Instructor` por `model`, medir). Son salientes: no entran en las 457 entrantes | ~35k |
| 3 | M4.b: puertos de catálogo y plan de estudios | [[Fase 3 - M4.b Puertos de catálogo y plan]] | 0 (aditiva) | ~40k |
| 4 | M5.attendance | [[Fase 4 - M5.attendance]] | 79 exacto (queda en 0) | ~33k |
| 5 | M5.announcement | [[Fase 5 - M5.announcement]] | 24 exacto (queda en 0) | ~27k |
| 6 | M5.evaluation | [[Fase 6 - M5.evaluation]] | 80 exacto (queda en 0) | ~55k |
| 7 | M5.enrollment-a: catálogo, comisiones y locks | [[Fase 7 - M5.enrollment-a Catálogo y comisiones]] | ~50 estimado | ~45k |
| 8 | M5.enrollment-b: plan de estudios, correlatividades, instructores (+ graduation) | [[Fase 8 - M5.enrollment-b Plan de estudios]] | ~75 estimado (+1 graduation exacto) | ~55k |

Total educativos entrantes: 219 exactas + ~155 estimadas = ~374 de las 457. Quedan: billing 81 (la baja de ~24 prevista para la fase 1 no se confirmó en #397), identity 1 y 2 más no atribuidas en los `.txt` (ver sección 4, R7). La fase 2 baja además 10 salientes (6 + 3 de academicstructure, 1 de identity). Total de trabajo: ~340k tokens en 8 paquetes, ninguno sobre 55k (la fase 1 sube a ~50k justos con el traslado de 3 enums; si la medición supera 50k, partir el traslado de enums como primer commit de la misma rama). Las ganancias de violaciones no cambian.

**Orden y paralelismo.**
- 1 primero y en solitario (crea `SectionQueries` y el paquete de puertos, y marca `model`).
- Después, en paralelo: **2** (servicios de comisión, controllers de academicstructure y `CreateStaffService`; ya no toca entidades), **3** (solo archivos nuevos de puertos y records), **4** (attendance), **5** (announcement) y **6** (evaluation, además necesita 3). Como no se cambia el modelo JPA, 5 y 6 ya no dependen de la fase 2 (R10 eliminado). Cada una tiene su propio archivo de línea base (2: `academicstructure.txt`, `identity.txt`; 4, 5, 6: el suyo).
- **7 y 8 comparten la línea `COUNT academicstructure N` de `enrollment.txt`**: van en serie (7 y después 8). Ambos necesitan 1 y 3; 8 usa además `SectionInstructorQueries` (fase 1). La fase 6 conviene que vaya antes que la 8 solo si se quiere reutilizar `SectionInstructorQueries` ya probado en evaluation; no hay dependencia dura.
- Camino crítico: 1 -> 3 -> 6 (~145k); el resto cuelga en paralelo.

## Convenciones compartidas

- **Ubicación y nombres (decisión 4 final, 30-oct-2026: api + service).** Los puertos viven en el paquete raíz `academicstructure/api/` (`@NamedInterface("api")`); la ubicación previa en `usecase` queda superada. Interfaz con nombre de dominio terminada en `Queries`, parámetros y retornos con ids, `java.*`, enums de `academicstructure.domain` y **solo records de lectura** de `academicstructure.dto` (anotados `@NamedInterface("api")` a nivel de tipo); `Map<Long,...>` por lote. Adaptador en `academicstructure/service/Repository<Nombre>Queries.java` anotada `@Service`, `@Transactional(readOnly = true)` salvo los locks (`MANDATORY`, devuelven `void`). Los puertos salientes de la fase 2 (implementados por otro módulo) terminan en `Port`. Los `*Service` de `usecase` siguen llevando `@UseCase`; los puertos no.
- Nota: identity, enrollment y billing siguen con `api` + `*Lookup`/`*Query`; no se tocan acá. `modules.md` anota que difieren (fase 1).
- Identificadores en inglés, cero comentarios ni javadoc, tests en inglés (CLAUDE.md del repo).
- **Decisión 2 (reformulada el 30-oct-2026): solo records.** Ningún puerto devuelve ni recibe una entidad ni un tipo de `entity`/`exception`. Para asignar una relación JPA el consumidor valida con el puerto y usa `entityManager.getReference(Tipo.class, id)` de un tipo `model`. Los enums `CurricularTerm`, `InstructorRole` y `RequirementType` se mueven a `academicstructure.domain` (fase 1). Los casos que hoy usan la entidad completa están en la tabla C1-C7 de "Conflicto resuelto".
- La implementación de un puerto usa solo repositorios propios de academicstructure. Nunca puede depender de enrollment, evaluation ni billing (ver R1); los puertos salientes de la fase 2 son la excepción de dirección (los implementa el módulo de arriba).
- **Regla de cierre de cada fase:** `QualityRulesTest` y `ModularityTest` sin tocar `archunit-frozen/` ni `archunit.properties`; el diff de las líneas base es solo de borrado. Si una fase no puede cumplirlo, se marca "bloqueada: requiere cambio de diseño" con la causa, no se relaja la regla.
- Cada PR regenera la línea base con `./mvnw -f backend/pom.xml test -Dtest=ModularityTest -DargLine=-Dmodulith.baseline.update=true` y commitea solo los archivos de línea base que bajan; el diff de cada `.txt` debe tener únicamente líneas borradas (o un `COUNT` más chico).
- Rama base `origin/develop`, PR contra `develop`, CI local completo antes de abrir el PR (workflow del repo).

## 1. Inventario de puntos de acceso

### 1.1 Qué clases de academicstructure entran, por consumidor

Línea base: `evaluation.txt` 114, `attendance.txt` 80, `announcement.txt` 25 (todos exactos, tipo "non-exposed type"); `enrollment.txt` 154 y `billing.txt` 81 (solo `COUNT`); `graduation.txt` 1, `identity.txt` 1. Cada violación es una referencia (campo, parámetro de constructor, llamada, retorno), por eso un repositorio inyectado cuenta 4 veces.

| Clase destino | evaluation | attendance | announcement | Punto de acceso |
|---|---|---|---|---|
| `SubjectSectionInstructorRepository` | 15 | 8 | 4 | PA-1 pertenencia / PA-2 instructores |
| `CourseSubjectSectionInstructorRepository` | 4 | 8 | 4 | PA-1 |
| `SubjectSectionRepository` | 4 | 20 | 8 | PA-3 cargar o validar comisión |
| `CourseSubjectSectionRepository` | 4 | 20 | 8 | PA-3 |
| `SectionNotFoundException` | 0 | 10 | 0 | PA-3 |
| `HolidayRepository` | 8 | 8 | 0 | PA-4 feriado |
| `InstructorRepository` / `InstructorNotFoundException` | 4 / 1 | 4 / 1 | 0 | PA-5 resolver docente |
| `Term` | 19 | 0 | 0 | model |
| `CourseSubject` | 11 | 1 | 1 | model |
| `SubjectSectionInstructor` | 8 | 0 | 0 | PA-2 |
| `InstructorRole` | 4 | 0 | 0 | model |
| `SectionScheduleSlot` + `...Repository` + `Classroom` | 8 + 4 + 1 | 0 | 0 | PA-6 horario de comisión |
| `InstructorSummaryResponse` (DTO) | 4 | 0 | 0 | mover al `api` |
| `TermRepository`, `SubjectRepository`, `CourseSubjectRepository` + 4 excepciones de no encontrado | 4+4+4+4 | 0 | 0 | PA-7 catálogo |

En enrollment (estimado por conteo de referencias en 9 clases) y billing: `Course/Program/Subject Repository` y sus `*NotFoundException` (PA-7), `ProgramSubject`, `ProgramSubjectRepository`, `ProgramSubjectPrerequisite(+Repository)`, `ProgramElectiveGroup(+Repository)` (PA-8 plan de estudios), `CourseSubjectRepository` (PA-8), `CourseSubjectSectionRepository`/`SubjectSectionRepository` incluidos `findByIdForUpdate` (PA-3 con lock), `Term`/`TermRepository` (model / PA-7), `CurricularTerm`, `InstructorRole`, `RequirementType`, `SubjectSectionInstructor` (model / PA-2).

### 1.2 Puntos de acceso con ejemplos archivo:línea

(Rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.)

- **PA-1 Pertenencia de un docente a una comisión.** `attendance/service/AttendanceSectionAccess.java:26-31`; `attendance/usecase/attendancechangerequest/RequestAttendanceChangeService.java:42-47`; `evaluation/service/SectionEvaluationConfigInstructorAccess.java:23-26`; `evaluation/service/GradeItemService.java:88-92` y `:156-160` (dos copias inline) más `:225-232`; `announcement/service/SectionMembership.java:40-46` (usada desde 6 use cases, p. ej. `announcement/usecase/announcement/CreateAnnouncementService.java:55`).
- **PA-2 Instructores de una comisión y titular.** `evaluation/service/SectionEvaluationConfigInstructorAccess.java:29-52`; `evaluation/service/SectionEvaluationConfigReminderJob.java:76-80`; `evaluation/dto/SectionInstructorSummary.java`; `enrollment/dto/SectionEnrollmentResponse.java:50-58` (recorre `getSubjectSection().getInstructors()`).
- **PA-3 Cargar o validar una comisión.** `attendance/usecase/attendance/GetProgramSectionRosterService.java:29-30` (8 servicios con el mismo patrón `existsById` / `findById` + `SectionNotFoundException`); `announcement/usecase/announcement/CreateAnnouncementService.java:97-100`; `announcement/service/audience/SectionSnapshotLoader.java:69,91`; `evaluation/service/EvaluationSchemeService.java:56-57` (`existsByEvaluationSchemeId`); `enrollment/service/CourseEnrollmentService.java:201,259` y `SubjectSectionEnrollmentService.java:235,246` (`findByIdForUpdate`).
- **PA-4 Feriado.** `attendance/usecase/attendance/LoadProgramSectionAttendanceService.java:64`; `evaluation/service/ExamBoardService.java:87`; `evaluation/.../SaveSectionEvaluationConfigDraftService.java:78`. No sirve `BusinessDayCalendar.isBusinessDay` (`academicstructure/service/HolidayBusinessDayCalendar.java`) porque además descarta fines de semana y estos chequeos solo rechazan feriados.
- **PA-5 Resolver docente.** `attendance/service/AttendanceSectionAccess.java:59`; `evaluation/service/ExamBoardService.java:117`.
- **PA-6 Horario y aula de una comisión.** `evaluation/usecase/sectionevaluationconfig/ApproveSectionEvaluationConfigService.java:70,87`.
- **PA-7 Catálogo por id con excepción.** `evaluation/service/ExamBoardService.java:85-99`; `enrollment/service/CourseEnrollmentService.java:96`, `CourseEnrollmentApplicationService.java:74`, `ProgramEnrollmentService.java:125`, `usecase/programenrollmentapplication/RequestProgramEnrollmentApplicationService.java:54`, `usecase/directorapproval/RequestDirectorApprovalService.java:55`; `enrollment/service/CourseEnrollmentWaitlistExpiryJob.java:37`; billing `usecase/cohort/CreateProgramYearBillingTemplateService.java` y `usecase/paymentplan/CreatePaymentPlanOptionFor{Program,Course}Service.java`.
- **PA-8 Plan de estudios y correlatividades.** `enrollment/service/ProgramEnrollmentService.java:188,199,233,242,278` (entradas del plan, créditos, grupos electivos); `enrollment/service/SubjectSectionEnrollmentService.java:217-228,257-278` (año/cuatrimestre curricular y prerrequisitos); `enrollment/usecase/directorapproval/RequestDirectorApprovalService.java:78`; `enrollment/service/CourseEnrollmentService.java:102`; `graduation/service/CertificateService.java:94-103` (consume `List<ProgramSubject>` que sale de `ProgramEnrollmentService.listApprovedSubjects`).
- **Lógica de dominio en la entidad.** `Term.isEnrollmentOpenAt` y `isEnrollmentClosedByOverride` se llaman desde `enrollment/service/SubjectSectionEnrollmentService.java:290-305`: `Term` se expone como `model` para las relaciones JPA, pero el consumidor de enrollment recibe la ventana como record con la lógica (C1), no la entidad.

### 1.3 Política de pertenencia a comisión: copias reales y unificación

El documento M4 dice 4 lugares; en el código hay **5 clases y 7 sitios**, y una de las 5 devuelve otra excepción:

| # | Lugar | Qué hace | Excepción |
|---|---|---|---|
| 1 | `attendance/service/AttendanceSectionAccess.java:26-57` | exists por tipo de comisión + 4 variantes `require...` | `NotOwnSectionException` |
| 2 | `attendance/usecase/attendancechangerequest/RequestAttendanceChangeService.java:42-47` | mismo exists inline con `if` por tipo | `NotOwnSectionException` |
| 3 | `evaluation/service/GradeItemService.java:88-92`, `:156-160` | exists inline pasado como `BooleanSupplier` a `validateGradeSource` (`:225-232`) | `NotOwnSectionException` |
| 4 | `evaluation/service/SectionEvaluationConfigInstructorAccess.java:23-26` y `isLeadInstructor :36-38` | exists (solo comisiones de programa) + variante con rol LEAD | `NotOwnSectionException`; `NotSectionLeadInstructorException` queda en evaluation |
| 5 | `announcement/service/SectionMembership.java:40-46` (no figura en el doc M4) | exists por `SectionType` | `NotSectionInstructorException` (mensaje distinto, también 403) |

Todas son la misma pregunta: "¿el docente X integra la comisión Y (de programa o de curso)?". Unificación: un único puerto `SectionTeachingQueries` (paquete de puertos, ver "Conflicto detectado") con `teaches(kind, sectionId, instructorId)`, `requireTeaches(...)` (lanza `NotOwnSectionException`, ya público con `@NamedInterface("api")`) e `isLead(...)`. La implementación llama a los dos repositorios de instructores, que dejan de ser visibles. Cada consumidor conserva solo su excepción propia si la tiene. **Decidida el 30-oct-2026 (pregunta 3):** se conserva `NotSectionInstructorException` con su mensaje en announcement; announcement usa solo `teaches(...)` y lanza su excepción; el 403 no cambia. El caso `...IfInstructorGiven` de attendance (admin sin docente) se queda en `AttendanceSectionAccess` como una línea que decide si llamar al puerto. La relación inversa, listar comisiones de un docente, ya vive en `academicstructure/service/TeachingSectionService.java:22-32` y no se toca.

### 1.4 Entidades compartidas: Person, Student, Institution, Program

Verificado: ya son `@NamedInterface("model")` a nivel de tipo (`identity/entity/Person.java`, `Student.java`, `Institution.java`, `academicstructure/entity/Program.java`). También `Course`, `Subject`, `SubjectSection`, `CourseSubjectSection`, `Instructor`. No hay nada que mover para ellas. **Decidida el 30-oct-2026 (pregunta 1, opción A):** `Term` y `CourseSubject` pasan a `model` (`@NamedInterface("model")` a nivel de tipo, siguen en `entity`). Los enums `CurricularTerm`, `InstructorRole` y `RequirementType` también son `model` pero se mueven a `academicstructure.domain` para que los records de los puertos puedan usarlos (regla estricta). Resto de las entidades que otros módulos tocan:

| Entidad / tipo | Quién la toca | Propuesta | Por qué |
|---|---|---|---|
| `Term` | `ExamBoard` (JPA `@ManyToOne`, `evaluation/entity/ExamBoard.java:37`), `ProgramYearBillingTemplate` (billing), getters de `SubjectSection`/`Course`, lógica `isEnrollmentOpenAt` | `model` (decidido) | la regla del doc M2 (modules.md): se referencia por relación JPA y tiene comportamiento; cambiarla por id obliga a perder joins |
| `CourseSubject` | `ExamBoard.courseSubject`, `CourseSubjectSection.getCourseSubject()` (11 + 1 + 1 usos) | `model` (decidido) | mismo criterio |
| `CurricularTerm`, `InstructorRole`, `RequirementType` (enums) | DTOs de enrollment y evaluation, records de los puertos | `model` a nivel de tipo, **movidos de `entity` a `domain`** | los records de `dto` no pueden depender de `entity` sin cerrar el ciclo dto<->entity; 45 archivos de imports |
| `ProgramSubject`, `ProgramSubjectPrerequisite`, `ProgramElectiveGroup`, `SubjectSectionInstructor`, `CourseSubjectSectionInstructor`, `SectionScheduleSlot`, `Classroom`, `Holiday` | nadie las referencia por relación JPA desde otro módulo | no se exponen; salen vistas (records) por puerto | evitan acoplar el esquema interno |

## 2. Diseño de la API (resumen)

Detalle de firmas y records en el documento de cada fase. Paquete de puertos: `academicstructure.api` (decisión 4 final: api + service).

| Puerto (nombre nuevo; nombre anterior entre paréntesis) | Fase | Elimina |
|---|---|---|
| `SectionTeachingQueries` (`SectionInstructorAccess`) | 1 | PA-1: 39 exactas (evaluation 15, attendance 16, announcement 8) |
| `SectionInstructorQueries` + `SectionInstructorView` (`SectionInstructorQuery`) | 1 | PA-2: 12 exactas evaluation, ~12 estimadas enrollment |
| `SectionQueries` (`SectionLookup`; vistas de comisión, existir, lock `void`, id del esquema, esquema asignado) | 1 | PA-3: 74 exactas (attendance 50, announcement 16, evaluation 8), ~30 estimadas enrollment |
| `HolidayQueries` (`HolidayLookup`) | 1 | PA-4: 16 exactas (evaluation 8, attendance 8) |
| `InstructorQueries` (`InstructorLookup`) | 1 | PA-5: 10 exactas (evaluation 5, attendance 5) |
| `SectionScheduleQueries` + `SectionSlotView` (`SectionScheduleQuery`) | 1 | PA-6: 13 exactas |
| `InstructorSummaryResponse` (queda en `dto`, anotado `@NamedInterface("api")` a nivel de tipo, mismo nombre) | 1 | 4 exactas evaluation |
| `@NamedInterface("model")` en `Term` y `CourseSubject`; los 3 enums pasan de `entity` a `domain` con `@NamedInterface("model")` | 1 | Sin confirmar en #397 (ver Errata, punto 4) |
| `SectionEvaluationSetupPort` (saliente, lo implementa evaluation) y evento `StaffMemberCreated` (identity) | 2 | servicios hacia evaluation + 3 salientes de academicstructure, 1 de identity (las 2 de entidades quedan: C7) |
| `ProgramQueries`, `CourseQueries`, `SubjectQueries`, `TermQueries` (`*Lookup`) | 3 | PA-7: 15 exactas evaluation, ~25 estimadas enrollment, ~35 billing |
| `ProgramCurriculumQueries` + `ProgramSubjectView`, `PrerequisiteView`, `ElectiveGroupRequirementView` (`ProgramCurriculumQuery`) | 3 | PA-8: ~50 estimadas enrollment + 1 graduation |

## 3. Billing (fuera de alcance, pero preparado)

Las 81 violaciones de billing son PA-7 (`TermRepository`, `ProgramRepository`, `CourseRepository`, `SubjectRepository` en 6 clases) y `Term` (5 imports, 1 entidad `ProgramYearBillingTemplate`). Con `TermQueries`, `ProgramQueries`, `CourseQueries`, `SubjectQueries` y `Term` en `model` queda cubierto: es un paquete de ~10k tokens que se puede agregar cuando se reabra el motor. La fase 2 ya mueve los dos endpoints de precio (`CoursePricingResponse`, `ProgramPricingResponse`) fuera de los controllers de academicstructure.

## 4. Riesgos y mitigación

| # | Riesgo | Mitigación |
|---|---|---|
| R1 | Ciclo nuevo. Hoy `cycles.txt` ya trae `academicstructure<->attendance/billing/enrollment/evaluation/graduation/identity/...`. Un puerto cuya implementación toque enrollment/evaluation agrandaría el ciclo | Las implementaciones usan solo repositorios propios; `ModularityTest` falla si aparece un par `a<->b` nuevo; `announcement` no está en ningún par con academicstructure y no debe entrar. Las 3 salidas de academicstructure se cortan en la fase 2 con puertos salientes y eventos, que reducen el ciclo en lugar de agrandarlo |
| R2 | El almacén ArchUnit solo puede perder líneas: un puerto mal diseñado que exponga un tipo interno (p. ej. retornar `Term` antes de la fase 1) genera líneas nuevas que rompen el test | Fase 1 expone antes de publicar; cada PR corre `ModularityTest` sin flag y recién después regenera; el diff del `.txt` debe ser solo borrados. En `enrollment.txt` y `billing.txt` (formato `COUNT`) además verificar que el número nunca sube |
| R3 | OpenAPI. `ExamBoardResponse.tribunal` usa `InstructorSummaryResponse`; moverlo cambia el paquete pero springdoc nombra el esquema por el nombre simple. La fase 2 además mueve controllers de paquete (cambia el tag implícito si no se fija) | Se mueve **conservando el nombre `InstructorSummaryResponse`**; `OpenApiSnapshotTest` (`backend/src/test/java/.../config/OpenApiSnapshotTest.java`) debe pasar sin regenerar snapshot. Ningún DTO público cambia de campos; los controllers movidos conservan ruta, método HTTP, `@Tag` y nombre de operación |
| R4 | Tests de caracterización y unitarios que mockean los repositorios reemplazados | Hay carpeta `characterization/{academicorg,coursework,access}`. Se corren antes y después de cada fase sin modificarlos. Unitarios afectados: evaluation 2, attendance 1, enrollment 6, announcement 0; se migran a mockear el puerto, no se borran aserciones |
| R5 | Locks pesimistas. `findByIdForUpdate` en `CourseEnrollmentService.java:190,201,248,259` y `SubjectSectionEnrollmentService.java:235,246` exigen la transacción del llamador | `SectionQueries.lock...` y `CourseQueries.lockCourse` se anotan `@Transactional(propagation = MANDATORY)`; el test de integración de cupo/lista de espera existente debe seguir verde |
| R6 | N+1: `SectionEnrollmentResponse` consulta instructores por inscripción | `SectionInstructorQueries` ofrece variante por lote `Map<Long, List<SectionInstructorView>>`; el consumidor la usa donde hoy arma listas |
| R7 | La cifra 457 no se reconcilia del todo con los `.txt`: 154+114+81+80+25 = 454, más graduation 1 e identity 1 = 456. Además `academicstructure.txt` lista hoy 7 líneas hacia evaluation (no 6) e `identity.txt` 2 líneas hacia academicstructure (no 1); las cifras del plan no se cambiaron | Se informa; el agente de la fase 1 mide con `ModularityTest` antes de tocar. Las cifras de enrollment y billing son estimadas hasta ese momento |
| R8 | (Resuelto) Mensaje de la excepción de announcement | Decisión 3: se conserva `NotSectionInstructorException`; cero cambio observable |
| R9 | (Pasó a la fase 2) `identity.CreateStaffService -> academicstructure.InstructorRepository` es una dependencia hacia arriba que no se arregla con un puerto de lectura | Evento síncrono `StaffMemberCreated` publicado por identity y escuchado por academicstructure (misma transacción); ver fase 2 |
| R10 | (Eliminado) La relación `evaluationScheme` NO cambia a id: el modelo JPA no se toca | Las 2 líneas de entidad quedan (C7) |
| R11 | (Resuelto) Conflicto de la decisión 4 con `ArchitectureRules.java:230-239` | Puertos solo-records, enums a `domain`, sin cambios a la regla ni al almacén |
| R12 | Un puerto que por descuido nombra un tipo de `entity`/`exception` rompe `QualityRulesTest` (el store no se actualiza) | Revisar cada firma antes de compilar; mapear en el adaptador (`service`, no sujeto a la regla). Ver C1-C7 |
| R13 | Mover los 3 enums toca 45 archivos y puede sumar conflictos de rebase con otras ramas | Es el primer commit de la fase 1, mecánico; avisar a las ramas abiertas que toquen esos enums |
| R14 | `getReference` no valida existencia ni inicializa el objeto | Siempre se llama antes a `requireExists`/`exists` del puerto en la misma transacción |

## 5. Plan de verificación común

- `./mvnw -f backend/pom.xml test -Dtest=ModularityTest,OpenApiSnapshotTest` sin flag antes de regenerar; luego con `-Dmodulith.baseline.update=true` y revisar que el diff de la línea base sea solo de borrado.
- Suite completa de CI local (la que corre el workflow) antes del PR; incluye los tests de `characterization/` y `QualityRulesTest` (las reglas congeladas no deben ganar entradas).
- Contar en `git diff` que el número de imports `academicstructure.(repository|exception|dto|service|entity)` no expuestos en el módulo consumidor llegó a 0 para lo que la fase declara.

## 6. Registro de decisiones (Gabriel, 30-oct-2026)

Registro de este plan, separado del registro de decisiones de facturación (D-xxx).

| # | Pregunta | Decisión | Dónde se refleja |
|---|---|---|---|
| 1 | `Term` y `CourseSubject`: `model` o id | **Decidida el 30-oct-2026: opción A.** `Term` y `CourseSubject` pasan al `model` (`@NamedInterface("model")` a nivel de tipo) para las relaciones JPA de `ExamBoard` y billing; los 3 enums quedan `model` pero en `domain` (decisión 4 final). | Sección 1.4, fase 1 |
| 2 | Qué devuelven los puertos de carga | **Decidida el 30-oct-2026: solo records (reemplaza al "mixto" anterior).** Los puertos nunca devuelven entidades; el consumidor asigna relaciones con id + `getReference` de tipos `model`. | Convenciones, tabla C1-C7, fases 1, 3, 4, 5, 6, 7, 8 |
| 3 | Excepción de no pertenencia en announcement | **Decidida el 30-oct-2026: se conserva la propia.** `NotSectionInstructorException` con su mensaje; `SectionTeachingQueries` responde `teaches` y announcement lanza su excepción; el 403 no cambia. | Sección 1.3, fase 5 |
| 4 | Ubicación y nombre de los puertos | **Superada por la fila 6 (decisión final)**. Versión original del 30-oct-2026: `academicstructure.usecase` con nombres `*Queries`. Sin relajar `ArchitectureRules.java:230-239` y sin tocar el almacén congelado ("regla más estricta"). Los enums `CurricularTerm`, `InstructorRole`, `RequirementType` pasan a `academicstructure.domain` (en la versión original decía `dto`; ver fila 6). | Conflicto resuelto, convenciones, todas las fases |
| 5 | Salidas de academicstructure e identity -> `InstructorRepository` | **Decidida el 30-oct-2026: en la fase 1.** Como la fase 1 crecía sobre sus ~50k, se partió en fase 1 (M4.a1, ~50k) y fase 2 (M4.a2, ~40k) y se renumeraron las demás. | Tabla de fases, fase 2 |
| 6 | Decisión 4 (final, 30-oct-2026): api + service | Puertos `*Queries` en `academicstructure.api`; records en `academicstructure.dto` (`@NamedInterface("api")`); enums `CurricularTerm`, `InstructorRole`, `RequirementType` y `SectionKind` en `academicstructure.domain`; adaptadores `Repository*Queries` en `academicstructure.service` (`readOnly`; `MANDATORY` en los `lock*`). Verificada en PR #397. | Errata 30-oct-2026, todas las fases |
