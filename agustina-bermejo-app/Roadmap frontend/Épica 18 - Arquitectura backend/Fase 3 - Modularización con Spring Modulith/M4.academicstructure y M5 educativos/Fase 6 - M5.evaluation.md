---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase 6 — M5.evaluation

Parte de [[Plan de implementación - M4.academicstructure y M5 educativos]]. Presupuesto ~55k tokens (+5k: `getReference` en `ExamBoardService`, personId en el evento). **Ganancia exacta: 80 violaciones** (más las 34 previstas para la fase 1, no confirmadas en #397; `evaluation.txt` queda sin líneas hacia academicstructure).

**Errata 30-oct-2026 (tras M4.a1, #397):** los puertos `*Queries` están en `academicstructure.api` (no en `usecase`); los records, en `academicstructure.dto`; los enums, en `academicstructure.domain`. Si el consumidor necesita más de lo que expone el puerto, se agrega el método mínimo al puerto (record + adaptador en `service` + test); no se acepta una excepción a ArchUnit.

## Depende de

Fases 1 y 3. La 1 aporta los puertos de comisión; la 3 aporta `TermQueries`, `SubjectQueries` y `CourseQueries` para `ExamBoardService`. El modelo JPA no cambia: los 7 usos de `getEvaluationScheme()` (`GradeItemService` 6, `SectionEvaluationConfigResponse` 1) navegan relaciones de tipos `model` y quedan como están. Paralelizable con 2, 4 y 5. **Queda sin resolver:** `COUNT enrollment 67`, `COUNT billing 2` y la línea evaluation -> graduation de `evaluation.txt`.

## Flujo de usuario (funcional)

Sin cambio visible. Aceptación: mismos errores al cargar notas en comisión ajena (`NotOwnSectionException`), distinto error para no titular (`NotSectionLeadInstructorException`), misma validación de fecha de examen en feriado o fuera del término, mesa de examen con el mismo `tribunal` en el JSON (`OpenApiSnapshotTest` sin regenerar); `characterization/coursework/SectionEvaluationConfigCharacterizationTest` y `FinalExamRegularStudentRuleTest` en verde.

## Patrón de diseño usado

Reutiliza los puertos de las fases 1 y 3. `SectionEvaluationConfigInstructorAccess` y `GradeItemService.validateGradeSource` pasan a llamar a **la** política `SectionTeachingQueries` (se elimina la duplicación #3 y #4 del plan). `requireLeadInstructor` sigue en evaluation: compone `requireTeaches` + `isLead` y lanza su propia `NotSectionLeadInstructorException`. Decisión 2 (solo records): los puertos no devuelven entidades; ver `getReference` en la tabla. **Caso C4:** `leadInstructorPerson` devuelve hoy `Person` y viaja en `SectionSnapshotConfigApprovedEvent`/`SectionEvaluationConfigApprovedEvent` (`ApproveSectionEvaluationConfigService.java:76`); pasa a `findProgramSectionLeadPersonId` + `getReference(Person.class, id)`. Verificar antes que el listener del evento (módulo `notification`) corra en la misma transacción; si no, resolver los datos de la persona con un lookup de `identity.api`.

## Cambios

| Clase (evaluation) | Cambio | Violaciones |
|---|---|---|
| `service/ExamBoardService.java:85-124` | `TermQueries.requireExists`, `SubjectQueries.requireExists`, `CourseQueries.requireCourseSubjectExists`, `InstructorQueries.requireExists` y `HolidayQueries`; las relaciones `examBoard.setTerm/setSubject/setCourseSubject` y `assignment.setInstructor` se asignan con `entityManager.getReference(Term\|Subject\|CourseSubject\|Instructor.class, id)` (no necesita la entidad) | 24 |
| `usecase/sectionevaluationconfig/ApproveSectionEvaluationConfigService.java:70-96` | `SectionScheduleQueries.findProgramSectionSlots`; `slotFor` trabaja con `SectionSlotView` | 13 |
| `service/SectionEvaluationConfigInstructorAccess.java` | `requireAssignedToSection` -> `requireTeaches(PROGRAM,...)`; `listInstructors` -> `SectionInstructorQueries` (mapear a `SectionInstructorSummary`, que deja de depender de `SubjectSectionInstructor`); `leadInstructorPerson` -> `findProgramSectionLeadPersonId` + `identity.api` para la `Person` si hace falta | 9 + 4 (`SectionInstructorSummary`) |
| `service/GradeItemService.java:88-92,156-160,225-232` | `BooleanSupplier` -> `() -> access.teaches(kind, sectionId, instructorId)` | 8 |
| `service/SectionEvaluationConfigReminderJob.java:76-80` | `findProgramSectionLeadPersonId` | 6 |
| `.../SaveSectionEvaluationConfigDraftService.java:78` | `HolidayQueries.isHoliday` | 4 |
| `service/EvaluationSchemeService.java:56-57` | `SectionQueries.isEvaluationSchemeAssigned(id)` | 8 |
| `dto/ExamBoardResponse.java` | importar `InstructorSummaryResponse` desde el paquete de puertos de academicstructure (mismo nombre) | 4 |

## Servicios / migración

Sin nuevos servicios ni migración.

## Tests

Migrar `evaluation/usecase/sectionevaluationconfig/SectionEvaluationConfigUseCaseTest.java` y `evaluation/service/GradeItemServiceTest.java` a puertos. Casos: `loadGradeRejectedWhenNotOwnSection`, `examBoardRejectsHolidayDate`, `leadInstructorRequiredForApproval`, `approvalPicksFirstSlotByDayAndTime`, `schemeInUseDelegatesToSectionQueries`, `listInstructorsMapsFullNameAndRole`.

## Verificación

`ModularityTest`, `OpenApiSnapshotTest`, caracterización, CI local completo; `evaluation.txt` sin ninguna línea con `academicstructure`.
