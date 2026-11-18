---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase 4 — M5.attendance

Parte de [[Plan de implementación - M4.academicstructure y M5 educativos]]. Presupuesto ~33k tokens (+3k: `ClassSessionUpserter` pasa a ids y `getReference`). **Ganancia exacta: 79 violaciones** (`attendance.txt` queda sin líneas hacia academicstructure; el 1 restante depende de la fase 1 según la previsión, no confirmada en #397: medir).

**Errata 30-oct-2026 (tras M4.a1, #397):** los puertos `*Queries` están en `academicstructure.api` (no en `usecase`); los records, en `academicstructure.dto`; los enums, en `academicstructure.domain`. Si el consumidor necesita más de lo que expone el puerto, se agrega el método mínimo al puerto (record + adaptador en `service` + test); no se acepta una excepción a ArchUnit.

## Depende de

[[Fase 1 - M4.a1 Puertos de comisión y modelo]]. Paralelizable con las fases 2, 3, 5 y 6 (no usa `getEvaluationScheme()`). **Queda sin resolver:** `COUNT enrollment 42` de `attendance.txt` (otra spec).

## Flujo de usuario (funcional)

Sin cambio visible. Aceptación: un docente que no integra la comisión recibe el mismo 403 con el mismo mensaje; una fecha feriada sigue devolviendo `ClassOnHolidayException`; una comisión inexistente sigue devolviendo `SectionNotFoundException`; `characterization/coursework/Attendance*` en verde sin modificar.

## Patrón de diseño usado

Reutiliza **Ports and Adapters** de la fase 1 (nombres `*Queries` de la decisión 4): el consumidor depende de `SectionTeachingQueries`, `SectionQueries`, `HolidayQueries` e `InstructorQueries`. `AttendanceSectionAccess` queda como **fachada delgada** que conserva los métodos `...IfInstructorGiven` (admin sin docente) y delega la pregunta de pertenencia al puerto.

## Cambios

| Clase (attendance) | Cambio | Violaciones |
|---|---|---|
| `service/AttendanceSectionAccess.java:26-61` | usa `SectionTeachingQueries` e `InstructorQueries`; `resolveInstructor` delega | 13 |
| `usecase/attendancechangerequest/RequestAttendanceChangeService.java:42-47` | `requireTeaches(kind, sectionId, requestedById)` | 8 |
| `usecase/attendance/Load{Program,Course}SectionAttendanceService.java` (`:58-65`) y `service/ClassSessionUpserter.java:30-69` | `SectionQueries.requireExists` + `HolidayQueries.isHoliday`; el upserter recibe `sectionId` e `instructorId` y asigna con `entityManager.getReference(SubjectSection\|CourseSubjectSection\|Instructor.class, id)` (solo asigna la relación y llama `getId()`: no necesita la entidad). Mismo patrón para `setRecordedBy(instructor)` (`:~77`) | 9 + 9 |
| `usecase/attendance/Cancel{Program,Course}SectionClassSessionService.java` (`:37-40`) | `SectionQueries.requireExists` + `InstructorQueries.requireExists`; `findOrCreateFor...Section(sectionId, date, instructorId)` | 5 + 5 |
| `usecase/attendance/Get{Program,Course}Section{Roster,AttendanceHistory,AbsenceReport}Service.java` | `SectionQueries.requireExists(kind, id)` | 30 |

Detalle importante: hoy esas 6 clases lanzan `SectionNotFoundException` (no pública). Para no importarla, usar `SectionQueries.requireExists(SectionKind, Long)`, que lanza adentro (ya incluido en el contrato de la fase 1, aditivo y sin riesgo).

Patrón de reemplazo único (no es política duplicada, es solo la llamada): `sectionQueries.requireExists(SectionKind.PROGRAM, command.sectionId())`.

**Casos de entidad completa:** ninguno (verificado en `LoadProgramSectionAttendanceService.java:58-82`, `ClassSessionUpserter.java:30-69`, `CancelProgramSectionClassSessionService.java:36-48`: la comisión y el instructor solo se asignan a relaciones o se leen por `getId()`). `AttendanceRiskCalculator.java:34,47`, `SectionRosterBuilder.java:51,62` y `AttendanceChangeRequestController.java:98-104` navegan relaciones de `enrollment` hacia tipos `model` y no pasan por puertos.

## Servicios / repositorios / migración

Ninguno nuevo en attendance; se borran los campos de repositorios de academicstructure. Sin migración.

## Tests

Migrar `attendance/usecase/attendance/AttendanceUseCaseTest.java` (único test con imports de academicstructure) a mockear los puertos; casos: `requireExistsThrowsWhenMissing`, `holidayQueriesBlockLoad`, `notOwnProgramSectionRejected`, `adminWithoutInstructorBypassesMembership`. Correr sin editar `characterization/coursework/Attendance*Test`.

## Verificación

`ModularityTest` (diff `attendance.txt` solo borrados), CI local completo, `grep -r "academicstructure\.\(repository\|exception\)" backend/src/main/java/com/red_escuela/backend/attendance` sin resultados.
