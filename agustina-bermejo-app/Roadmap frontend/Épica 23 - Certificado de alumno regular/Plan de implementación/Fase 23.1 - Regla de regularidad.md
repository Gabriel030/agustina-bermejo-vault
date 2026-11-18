---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 23.1 — Regla de regularidad

Convenciones: [[Plan de implementación - Certificado de alumno regular]]. Definición: [[Investigación - Definición de alumno regular]].

## Depende de
Nada nuevo. Deja sin resolver: el control de deuda y el dominio del certificado (23.2).

## Flujo (funcional)
Dado un alumno e inscripción (carrera o curso), el sistema responde si es regular y, si no, por qué.
- **Dado** una inscripción `ENROLLED` con una cursada `IN_PROGRESS` y asistencia dentro del límite, **cuando** se consulta, **entonces** `regular = true`.
- **Dado** una carrera con una cursada libre y otra vigente no libre, **entonces** `regular = true` (D1: una materia libre no quita la regularidad si hay otra vigente no libre).
- **Dado** una inscripción `PAUSED`/`WITHDRAWN`/`COMPLETED`, **entonces** `regular = false` con `PROGRAM_NOT_ENROLLED`.
- **Dado** que todas sus cursadas vigentes son `libre()`, **entonces** `ALL_SECTIONS_FREE`.
- **Dado** un curso cuyo fin de término ya pasó, **entonces** `COURSE_FINISHED`; **dado** `WAITLISTED`/`WAITLIST_EXPIRED`/`WITHDRAWN`, **entonces** `NOT_ENROLLED`.
- **Dado** una comisión sin `maxAbsenceRate`, **entonces** no se evalúa asistencia y el veredicto lo anota (`ATTENDANCE_NOT_CONTROLLED`).

## Patrón de diseño usado
**Strategy** por tipo (`ProgramRegularityRule`, `CourseRegularityRule`) detrás de `RegularityEvaluator`: las reglas por tipo son distintas y una tercera (otro tipo de certificado) se agrega sin tocar las otras. Resultado como **Value Object** inmutable (`RegularityVerdict`). Sin patrón adicional.

## Diseño técnico
- `attendance.api.AttendanceStandingFinder.isFree(Long sectionEnrollmentId, EnrollmentKind)` → envuelve `AttendanceRiskCalculator` (R5/R6: devuelve records, no entidades). Hereda el cambio de redondeo de la Épica 18.5 sin tocarse.
- `enrollment.api`: lectura de las cursadas vigentes de una inscripción (`SectionEnrollmentFinder` existe) y, para curso, estado y fin de término (`CourseEnrollmentTermFinder`, nuevo, record `CourseEnrollmentTermView(status, endDate)`); reutiliza `findCourseEnrollmentEndDate` de la Épica 21 si ya mergeó.
- `graduation.certificate.regular.service.RegularityEvaluator.evaluate(kind, enrollmentId): RegularityVerdict` (especialista, solo lecturas, sin `@Transactional`). Es el único lugar donde vive la regla (D1): ningún otro componente reimplementa el criterio.
- `record RegularityVerdict(Kind kind, boolean regular, List<RegularityReason> reasons, Instant evaluatedAt)`.
- Caso de uso `CheckRegularityUseCase` + `Service`; endpoint `GET /regular-certificates/eligibility?kind=&enrollmentId=` (devuelve veredicto + modo de billing + si hay vigente).

## Tests
Unitarios por regla (sin DB, `Clock` fijo): un test por razón; estados límite (fin de curso = hoy). Integración: carrera real con asistencias `JUSTIFIED` (no cuenta como falta). **Sabotaje:** invertir el filtro `libre()` y quitar el chequeo de `status` deben hacer fallar al menos un test cada uno. Matriz: filas de `eligibility`. ArchUnit: R5/R6 sobre las `api` nuevas.

## Verificación
`ArchitectureTest` y `ModularityTest` sin violaciones nuevas; OpenAPI solo agrega.
