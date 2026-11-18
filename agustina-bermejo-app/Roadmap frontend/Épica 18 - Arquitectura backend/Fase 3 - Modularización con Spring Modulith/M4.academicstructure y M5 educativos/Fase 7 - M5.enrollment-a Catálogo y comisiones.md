---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase 7 — M5.enrollment-a: catálogo, comisiones y locks

Parte de [[Plan de implementación - M4.academicstructure y M5 educativos]]. Presupuesto ~45k tokens (+5k: records con comportamiento C2/C3). **Ganancia estimada ~50 violaciones** (referencias contadas; `enrollment.txt` solo guarda `COUNT academicstructure 154`, el agente mide antes y después).

**Errata 30-oct-2026 (tras M4.a1, #397):** los puertos `*Queries` están en `academicstructure.api` (no en `usecase`); los records, en `academicstructure.dto`; los enums, en `academicstructure.domain`. Si el consumidor necesita más de lo que expone el puerto, se agrega el método mínimo al puerto (record + adaptador en `service` + test); no se acepta una excepción a ArchUnit.

## Depende de

Fases 1 y 3 (la fase 2 no es requisito). Va **antes** de la fase 8 (comparten la línea `COUNT` de `enrollment.txt`). **Queda sin resolver:** plan de estudios, correlatividades e instructores (fase 8) y los destinos billing, identity, attendance, notification.

## Flujo de usuario (funcional)

Sin cambio visible. Aceptación: inscripción a curso con cupo y lista de espera, vencimiento de lista de espera, solicitud de alta a programa/curso y pedido de aprobación del director se comportan igual (mismos códigos y mensajes); `characterization/academicorg/**` y `coursework/GradeProgressionAndGraduation...` en verde.

## Patrón de diseño usado

Reutiliza los puertos de las fases 1 y 3 (nombres `*Queries`, decisión 4). Decisión 2 (solo records): ningún puerto devuelve entidad. Los locks son `void` (los resultados de `findByIdForUpdate` se descartan hoy: `CourseEnrollmentService.java:190,201,248,259`, `CourseSectionEnrollmentService.java:49`). Las relaciones se asignan con `getReference`. El comportamiento de `Course` (`isRegistrationOpenAt`, `hasCapacityFor`, `waitlistDeadlineHasPassed`) pasa a `CourseRegistrationWindow`/`CourseQueries.hasCapacityFor`/`findCourseIdsWithWaitlistDeadlinePassed` (caso C2); los datos de comisión (`getCapacity`, `getTerm().getId()`) vienen de `CourseSectionView` (caso C3). Las cargas con lock mantienen el patrón de **bloqueo pesimista en la transacción del llamador** (R5): los métodos `lock*` de los puertos exigen `MANDATORY`.

## Cambios

| Clase (enrollment) | Cambio | Estimado |
|---|---|---|
| `service/CourseEnrollmentService.java:96,102,121-132,143-192,248-259` | `CourseQueries.requireExists`/`findCourse`/`findRegistrationWindow`/`hasCapacityFor`/`lockCourse`/`findActiveCourseSubjects` (vistas), `SectionQueries.findCourseSection`/`lockCourseSection`; `resolveSection` y `calculateStatusByCapacity` reciben `CourseSectionView`; `nueva.setCourseSubjectSection(...)` (`:182`) con `getReference` | ~32 |
| `service/CourseEnrollmentApplicationService.java:72-77` | `CourseQueries.requireExists` + `getReference(Course.class, id)` | ~6 |
| `service/CourseSectionEnrollmentService.java:49` | `SectionQueries.lockCourseSection` | ~6 |
| `service/CourseEnrollmentWaitlistExpiryJob.java:37-47` | `CourseQueries.findCourseIdsWithWaitlistDeadlinePassed(today)` y `courseWaitlistExpiration.expire(id)` | ~4 |
| `usecase/programenrollmentapplication/RequestProgramEnrollmentApplicationService.java:54` | `ProgramQueries.requireExists` + `getReference(Program.class, id)` | ~6 |
| `usecase/directorapproval/RequestDirectorApprovalService.java:53-62,78` | `SubjectQueries.requireExists` + `getReference(Subject.class, id)` para `DirectorApprovalRequest.open(...)`; `ProgramQueries.existsSubjectInProgram` | ~10 |

(El resto de los ~50 es el solape con tipos ya expuestos en la fase 1; el agente corrige el reparto con la medición.)

## Servicios / migración

Sin servicios nuevos, sin migración.

## Tests

Los 6 tests de enrollment con imports de academicstructure migran a mockear puertos; casos a asegurar: `waitlistExpiryUsesCourseQueries`, `courseLockRequiresTransaction`, `directorApprovalRejectsSubjectOutsideProgram`, `programApplicationFailsForUnknownProgram`. Correr el test de integración de cupo/lista de espera existente sin editar.

## Verificación

`ModularityTest` (el `COUNT academicstructure` de `enrollment.txt` baja y no sube), CI local completo, sin imports de `academicstructure.repository`/`exception` en las 6 clases de arriba.
