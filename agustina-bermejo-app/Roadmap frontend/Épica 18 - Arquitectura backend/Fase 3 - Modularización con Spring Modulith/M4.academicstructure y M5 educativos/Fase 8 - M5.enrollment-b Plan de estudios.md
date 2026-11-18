---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase 8 — M5.enrollment-b: plan de estudios, correlatividades e instructores (+ graduation)

Parte de [[Plan de implementación - M4.academicstructure y M5 educativos]]. Presupuesto ~55k tokens. **Ganancia estimada ~75 violaciones en enrollment + 1 exacta en graduation** (`graduation.txt`: `ProgramSubject` en `CertificateService`).

**Errata 30-oct-2026 (tras M4.a1, #397):** los puertos `*Queries` están en `academicstructure.api` (no en `usecase`); los records, en `academicstructure.dto`; los enums, en `academicstructure.domain`. Si el consumidor necesita más de lo que expone el puerto, se agrega el método mínimo al puerto (record + adaptador en `service` + test); no se acepta una excepción a ArchUnit.

## Depende de

Fases 1, 3 y 7 (misma línea `COUNT` de `enrollment.txt`; va en serie después de la 7). **Queda sin resolver:** los destinos de `enrollment.txt` distintos de academicstructure.

## Flujo de usuario (funcional)

Sin cambio visible. Aceptación: inscripción a materia valida ventana del término, correlatividades (`APPROVED` vs `COURSED`) y créditos igual que hoy; progreso de plan, materias aprobadas y certificado de materias aprobadas devuelven los mismos datos; el DTO `SectionEnrollmentResponse` conserva titular y adjunto. `characterization/academicorg/SubjectApprovalAndPlanCharacterizationTest` y `coursework/GradeProgressionAndGraduation...` en verde.

## Patrón de diseño usado

Reutiliza `ProgramCurriculumQueries` y sus records (fase 3) y `SectionInstructorQueries` (fase 1) como **DTO de lectura**: `ProgramEnrollmentService` deja de manejar la entidad `ProgramSubject` y trabaja con `ProgramSubjectView`. Decisión 1 (30-oct-2026): `Term` es `model` solo para relaciones JPA; la validación de ventana usa `TermEnrollmentWindow` (caso C1) (la validación de ventana de inscripción es comportamiento de la entidad: `isEnrollmentOpenAt`, `isEnrollmentClosedByOverride`).

## Cambios

| Clase | Cambio | Estimado |
|---|---|---|
| `enrollment/service/ProgramEnrollmentService.java:188-290` | entradas, grupos electivos, créditos y `isCoursed/isApproved` sobre `ProgramSubjectView`/`ElectiveGroupRequirementView`; `listApprovedSubjects` devuelve `List<ProgramSubjectView>` | ~35 |
| `enrollment/service/SubjectSectionEnrollmentService.java:217-278` | `findProgramSubject(programId, subjectId)` para año/cuatrimestre curricular, `findPrerequisites` para correlatividades, `TermQueries.findEnrollmentWindow` (C1), `SectionQueries.findProgramSection` (C3) y `lockProgramSection` (`void`); `calculateStatusByCapacity`, `calculateAttemptNumber` y `changeSection` trabajan con `ProgramSectionView`; la asignación `nueva.setSubjectSection(...)` (`:26,106`) con `getReference` | ~35 |
| `enrollment/dto/SectionEnrollmentResponse.java:50-58` | titular/adjunto con `SectionInstructorQueries` (variante por lote para listados, R6) | ~5 |
| `graduation/service/CertificateService.java:94-103` | consume `ProgramSubjectView` (cambia el tipo del retorno de `listApprovedSubjects`) | 1 exacta |

## Servicios / migración

Sin servicios nuevos ni migración. Cuidado con el cambio de tipo público de `ProgramEnrollmentService.listApprovedSubjects`: buscar todos sus llamadores antes de tocarlo (`graduation` y posiblemente `academicrecord`, que es de composición y no debería quedar con dependencia de entidades internas).

## Tests

Migrar los tests de enrollment que mockean `ProgramSubjectRepository` y `ProgramSubjectPrerequisiteRepository` a `ProgramCurriculumQueries`. Casos: `prerequisiteApprovedRequiresApprovedStatus`, `prerequisiteCoursedAcceptsRegular`, `electiveGroupMinRequiredNotMet`, `creditsAccumulatedFromApprovedSubjects`, `enrollmentOutsideWindowRejected`, `enrollmentClosedByOverrideRejected`, `sectionEnrollmentResponseNamesLeadAndAssistant`, `certificateListsApprovedSubjects`.

## Verificación

`ModularityTest` (`COUNT academicstructure` de `enrollment.txt` baja a 0 o al remanente medido y documentado; `graduation.txt` sin línea de `ProgramSubject`), CI local completo, `OpenApiSnapshotTest` sin regenerar.
