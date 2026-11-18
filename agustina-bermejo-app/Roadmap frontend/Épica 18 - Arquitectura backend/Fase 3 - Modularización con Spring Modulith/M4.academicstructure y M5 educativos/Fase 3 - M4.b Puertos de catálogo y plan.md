---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase 3 — M4.b Puertos de catálogo y plan de estudios

Parte de [[Plan de implementación - M4.academicstructure y M5 educativos]]. Presupuesto ~40k tokens (+5k: records con comportamiento C1/C2). Paralelizable con las fases 2, 4 y 5 (solo agrega archivos nuevos).

## Depende de

[[Fase 1 - M4.a1 Puertos de comisión y modelo]] mergeada (`Term` y `CourseSubject` son `model`; los enums están en `domain`). **Queda sin resolver:** consumidores sin migrar; la línea base no baja en esta fase.

## Flujo de usuario (funcional)

Ninguno visible. Aceptación: suite completa, `ModularityTest` y `OpenApiSnapshotTest` en verde, línea base sin cambios.

## Patrón de diseño usado

Mismo **puerto de lectura + adaptador Repository** de la fase 1 (reutiliza tal cual). Para el plan de estudios, **Value Object / DTO de lectura** (records) en lugar de exponer `ProgramSubject`, `ProgramSubjectPrerequisite` y `ProgramElectiveGroup`, porque ningún otro módulo los referencia por relación JPA.

## Contrato (paquete de puertos `academicstructure.api`; records en `academicstructure.dto`; enums en `academicstructure.domain`)

Mismas reglas que la fase 1: solo records, enums de `domain`, ninguna firma nombra `entity` ni `exception`.

```java
// academicstructure.api
public interface ProgramQueries { void requireExists(Long programId); boolean existsSubjectInProgram(Long programId, Long subjectId); }

public interface CourseQueries {
    CourseView findCourse(Long id);
    CourseRegistrationWindow findRegistrationWindow(Long courseId);
    boolean hasCapacityFor(Long courseId, int occupiedSeats);
    void lockCourse(Long id);
    List<Long> findCourseIdsWithWaitlistDeadlinePassed(LocalDate today);
    List<CourseSubjectView> findActiveCourseSubjects(Long courseId);
    void requireCourseSubjectExists(Long courseSubjectId);
}

public interface SubjectQueries { void requireExists(Long subjectId); }

public interface TermQueries { void requireExists(Long termId); TermEnrollmentWindow findEnrollmentWindow(Long termId); }

public interface ProgramCurriculumQueries {
    List<ProgramSubjectView> findProgramSubjects(Long programId);
    Optional<ProgramSubjectView> findProgramSubject(Long programId, Long subjectId);
    List<PrerequisiteView> findPrerequisites(Long programSubjectId);
    List<ElectiveGroupRequirementView> findElectiveGroups(Long programId);
}

// dto
public record CourseView(Long id, Long termId, Integer capacity) {}
public record CourseSubjectView(Long id, String name, Integer sortOrder) {}
public record CourseRegistrationWindow(LocalDateTime start, LocalDateTime end) { boolean isMisconfigured(); boolean isOpenAt(LocalDateTime now); }
public record TermEnrollmentWindow(Long termId, boolean closedByOverride, LocalDateTime start, LocalDateTime end) { boolean isOpenAt(LocalDateTime now); }
public record ProgramSubjectView(Long id, Long subjectId, String subjectName, Integer credits, Integer curricularYear,
                                 CurricularTerm curricularTerm, Long electiveGroupId) {}
public record PrerequisiteView(Long prerequisiteSubjectId, String prerequisiteSubjectName, RequirementType requirementType) {}
public record ElectiveGroupRequirementView(Long electiveGroupId, String name, int minRequired, Integer maxAllowed) {}
```

(Los tipos exactos de `credits`, `maxAllowed`, `curricularYear`, `capacity`, `start`/`end` salen de las entidades `ProgramSubject`, `ProgramElectiveGroup`, `Course` y `Term`: verificar antes de escribir y copiar tal cual. El nombre y campos de `CourseSubjectView` salen de lo que `CourseEnrollmentService.java:102-165` consume de `CourseSubject`.)

- **Decisión 2 reformulada (solo records).** `requireExists` lanza adentro `ProgramNotFoundException`/`SubjectNotFoundException`/`TermNotFoundException`/`CourseNotFoundException`; el consumidor asigna la relación con `entityManager.getReference(Program|Subject|Term|Course|CourseSubject.class, id)` (todos `model`).
- **Casos con comportamiento (C1, C2 del plan).** `Term.isEnrollmentOpenAt`/`isEnrollmentClosedByOverride` y `Course.isRegistrationOpenAt`/`hasCapacityFor`/`waitlistDeadlineHasPassed` se mueven a los records (o a `hasCapacityFor`/`findCourseIdsWithWaitlistDeadlinePassed` en el adaptador, que usa la entidad) y la entidad delega: una sola fuente de la regla. `InvalidDateRangeException` se lanza desde el record/adaptador como hoy. Cubrir con los tests de ventana que ya existen (`enrollmentOutsideWindowRejected`, `enrollmentClosedByOverrideRejected`).
- `lockCourse` usa `CourseRepository.findByIdForUpdate` con `MANDATORY` y devuelve `void`.
- `CurricularTerm` y `RequirementType` ya son `domain` + `model` desde la fase 1.
- Adaptadores `Repository<Nombre>` (`RepositoryProgramQueries`, `RepositoryCourseQueries`, `RepositorySubjectQueries`, `RepositoryTermQueries`, `RepositoryProgramCurriculumQueries`) en `academicstructure/service/`, solo con repositorios propios (R1).

## Migración

Ninguna.

## Tests

- `RepositoryProgramQueriesTest` (`requireExistsThrowsWhenProgramMissing`, `existsSubjectInProgramFalseWhenAbsent`), `RepositoryCourseQueriesTest` (`lockCourseWithoutTransactionFails`, `waitlistCourseIdsFilterNullAndFutureDeadline`, `activeCourseSubjectsOrderedBySortOrder`, `termWindowDelegatesToEntityRule`, `courseRegistrationWindowClosedOutsideRange`), `RepositoryProgramCurriculumQueriesTest` (`prerequisitesMapRequirementType`, `electiveGroupsExposeBounds`, `programSubjectsIncludeElectiveGroupId`).

## Verificación

CI local completo; `git diff` de la línea base vacío.
