---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase 1 — M4.a1 Puertos de comisión, docente y feriado + `model`

Parte de [[Plan de implementación - M4.academicstructure y M5 educativos]]., sus "Convenciones compartidas" y la sección "Conflicto resuelto" (tabla C1-C7). Presupuesto ~50k tokens. (Es la mitad de la antigua fase 1; la otra mitad es [[Fase 2 - M4.a2 Salidas de academicstructure e identity]].)

## Depende de

- Nada anterior de esta spec. Requiere M3 mergeada (ya está: `Institution` vive en `identity`).
- **Queda sin resolver:** los consumidores todavía usan los repositorios. La fase 3 agrega el resto de los puertos; las fases 4 a 8 migran consumidores.

## Flujo de usuario (funcional)

Ninguno visible. Criterios de aceptación:
- Dado el backend con la fase aplicada, cuando se corre la suite de caracterización y la completa, entonces todo pasa sin tocar un test.
- Dado `OpenApiSnapshotTest`, cuando corre, entonces pasa sin regenerar el snapshot (en particular `ExamBoardResponse.tribunal`).
- Dado `ModularityTest` sin flag, cuando corre, entonces no hay violaciones nuevas ni ciclos nuevos; con el flag, el diff de `evaluation.txt`, `attendance.txt` y `announcement.txt` es solo de borrado y `enrollment.txt`/`billing.txt` solo bajan su `COUNT academicstructure`.
- Dado `QualityRulesTest`, cuando corre, entonces el store `archunit-frozen` y `archunit.properties` quedan sin cambios y no aparecen violaciones nuevas de `useCasesDependOnlyOnPortsRepositoriesAndPolicies`.

## Patrón de diseño usado

**Puerto de lectura (Ports and Adapters, hexagonal) con implementación Repository-backed**: la interfaz `*Queries` en `academicstructure.api` es el puerto y `Repository<Nombre>Queries` en `academicstructure.service` es el adaptador, igual que `StudentExistenceLookup` / `RepositoryStudentExistenceLookup` (identity) y `BillingEnrollmentLookup` / `RepositoryBillingEnrollmentLookup` (enrollment). Elegido porque el consumidor solo necesita la respuesta, no el repositorio. `SectionTeachingQueries` además es una **Specification** mínima (la política "docente integra comisión" definida una sola vez). Los records son **Value Objects** de solo lectura.

## Contrato

Paquete de puertos `academicstructure.api` (decisión 4 final: api + service; raíz del paquete, nada en subpaquetes). Los records viven en `academicstructure.dto` con `@NamedInterface("api")`; los enums (`CurricularTerm`, `InstructorRole`, `RequirementType`, `SectionKind`) viven en `academicstructure.domain` con `@NamedInterface("model")`, a nivel de tipo. **Ninguna firma nombra un tipo de `entity` ni de `exception`** (`ArchitectureRules.java:230-239` queda igual y el almacén `archunit-frozen` no se toca). Todo nuevo, sin comentarios:

```java
// academicstructure.domain
public enum SectionKind { PROGRAM, COURSE }

// academicstructure.api
public interface SectionTeachingQueries {
    boolean teaches(SectionKind kind, Long sectionId, Long instructorId);
    void requireTeaches(SectionKind kind, Long sectionId, Long instructorId);
    boolean isLead(Long programSectionId, Long instructorId);
}

public interface SectionInstructorQueries {
    List<SectionInstructorView> findProgramSectionInstructors(Long programSectionId);
    Map<Long, List<SectionInstructorView>> findProgramSectionInstructors(Collection<Long> programSectionIds);
    Optional<Long> findProgramSectionLeadPersonId(Long programSectionId);
}

public interface SectionQueries {
    ProgramSectionView findProgramSection(Long id);
    CourseSectionView findCourseSection(Long id);
    boolean exists(SectionKind kind, Long id);
    void requireExists(SectionKind kind, Long id);
    void lockProgramSection(Long id);
    void lockCourseSection(Long id);
    Optional<Long> findEvaluationSchemeId(SectionKind kind, Long id);
    boolean isEvaluationSchemeAssigned(Long schemeId);
}

public interface HolidayQueries { boolean isHoliday(LocalDate date); }

public interface InstructorQueries { void requireExists(Long instructorId); }

public interface SectionScheduleQueries { List<SectionSlotView> findProgramSectionSlots(Long programSectionId); }

// dto
public record SectionInstructorView(Long instructorId, Long personId, String fullName, InstructorRole role) {}
public record ProgramSectionView(Long id, Long subjectId, Long termId, Integer capacity, String name) {}
public record CourseSectionView(Long id, Long courseSubjectId, Long courseId, Long termId, Integer capacity, String name) {}
public record SectionSlotView(DayOfWeek dayOfWeek, LocalTime startTime, LocalTime endTime, String classroomName) {}
```

(Los tipos exactos de `capacity` y `name` se copian de `SubjectSection` y `CourseSubjectSection`; si la comisión de curso no tiene `capacity`, se omite del record.)

- **Cómo asigna cada consumidor.** `requireExists(...)` y después `entityManager.getReference(SubjectSection.class | CourseSubjectSection.class | Instructor.class, id)` donde hoy se hace `setSubjectSection(...)`, `setCourseSubjectSection(...)`, `setRecordedBy(...)`, `setCreatedBy(...)` (casos C-ref del plan). Los datos que hoy se leen de la entidad (`getSubject().getId()`, `getTerm().getId()`, `getCapacity()`) vienen de `ProgramSectionView`/`CourseSectionView` (C3).
- **Decisión 3.** `requireTeaches` lanza `NotOwnSectionException(instructorId, sectionId)` desde el adaptador (attendance y evaluation). Announcement llama a `teaches(...)` y lanza su propia `NotSectionInstructorException` (fase 5); el 403 no cambia.
- `findProgramSection`/`findCourseSection`/`requireExists`/`lock*` lanzan `SectionNotFoundException` desde el adaptador; `InstructorQueries.requireExists` lanza `InstructorNotFoundException`.
- `lock*` devuelven `void` y van `@Transactional(propagation = MANDATORY)` (R5; ningún consumidor usa el retorno de `findByIdForUpdate`); el resto `@Transactional(readOnly = true)`.
- Adaptadores (`academicstructure/service/`, no sujetos a la regla): `RepositorySectionTeachingQueries`, `RepositorySectionInstructorQueries` (`findBySectionId`, arma `SectionInstructorView`), `RepositorySectionQueries` (arma las vistas; `findEvaluationSchemeId` usa un `@Query` que devuelve solo el id, sin tipar `EvaluationScheme`, precedido de `existsById`, que lanza `SectionNotFoundException`), `RepositoryHolidayQueries`, `RepositoryInstructorQueries`, `RepositorySectionScheduleQueries`.
- **`model` y enums.** `@NamedInterface("model")` a nivel de tipo en `Term` y `CourseSubject` (siguen en `entity`). **Primer commit:** mover `CurricularTerm`, `InstructorRole` y `RequirementType` de `academicstructure.entity` a `academicstructure.domain` (mantienen `@NamedInterface("model")`), actualizando los ~45 archivos con imports de `main` y `test`. Verificado: no hay JPQL con su nombre completo. La versión previa de esta nota decía que no había regla que prohibiera `entity -> dto`; era falsa, y por eso van a `domain` (ciclo de slices dto<->entity). En #397 el efecto en almacenes fue 2 líneas borradas de `archunit-frozen/6c808b55` y 5 reescrituras de `evaluation.txt` (ver Errata, punto 4).
- `InstructorSummaryResponse` NO se mueve: queda en `academicstructure/dto` (no sujeto a la regla, aunque `from(Instructor)` use `entity`) con `@NamedInterface("api")` a nivel de tipo, mismo nombre (R3).
- **`docs/context/modules.md`.** Anotar en "Agregar una consulta pública" que los puertos de academicstructure van en `api` con sufijo `Queries`, los adaptadores en `service`, solo devuelven records de `dto` y no nombran tipos de `entity`/`exception` (por `ArchitectureRules.java:230-239`); que identity, enrollment y billing difieren (siguen en `api` con `*Lookup`/`*Query`); agregar `Term` y `CourseSubject` a la lista de entidades `model` y los 3 enums como `model` en `domain` (y `SectionKind` en `domain`).
- Línea base (tabla real del PR #397): `evaluation.txt` con 5 reescrituras por cambio de paquete del enum (conteo igual) y `archunit-frozen/6c808b55` con 2 líneas borradas; resto sin cambios. La previsión original (evaluation -34, attendance -1, announcement -1, `COUNT` de enrollment y billing) no está confirmada en el PR: medir antes y después en cada fase.

## Servicios de dominio / migración

Sin servicios de dominio nuevos (los puertos delegan en repositorios). Sin migración Flyway.

## Tests

- Unit (Mockito) por adaptador: `RepositorySectionTeachingQueriesTest` (`teachesReturnsTrueForProgramLink`, `teachesReturnsFalseForCourseLinkWithProgramKind`, `requireTeachesThrowsNotOwnSection`, `isLeadOnlyForLeadRole`), `RepositorySectionQueriesTest` (`findProgramSectionThrowsWhenMissing`, `findProgramSectionExposesSubjectTermAndCapacity`, `existsByKind`, `isEvaluationSchemeAssignedChecksBothTypes`), `RepositorySectionInstructorQueriesTest` (`batchGroupsBySectionId`, `leadPersonIdEmptyWithoutLead`), `RepositoryHolidayQueriesTest`, `RepositorySectionScheduleQueriesTest`.
- Integración (Testcontainers como el resto): `findByIdForUpdate` desde `lockProgramSection` dentro y fuera de transacción (`lockWithoutTransactionFails`).
- Sin tests nuevos de modularidad: lo cubre `ModularityTest`; `QualityRulesTest` debe seguir verde sin tocar el store.

## Verificación

`ModularityTest` + `OpenApiSnapshotTest` + `QualityRulesTest` + `characterization/**` + CI local completo; diff de línea base solo borrados; en el PR, tabla antes/después por módulo.
