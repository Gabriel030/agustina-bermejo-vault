---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase M4 — APIs públicas por módulo

Parte de [[Plan de implementación - Modularización]] (ola 3). **Siete paquetes de trabajo
en paralelo**, uno por módulo **proveedor**: M4.identity, M4.academicstructure,
M4.enrollment, M4.attendance, M4.evaluation, M4.billing y M4.graduation. Cada agente lee
este documento y trabaja solo su sección.

## Depende de

- [[Fase M3 - Reubicación de clases]] mergeada.
- **Queda sin resolver al terminar:** los consumidores siguen usando el interior del
  módulo. M5 los cambia para que usen lo que esta fase publica.

## Archivos propios

Solo el módulo propio: `<módulo>/api/` (nuevo contenido), `<módulo>/events/`, las
anotaciones `@NamedInterface("model")` de sus entidades y las implementaciones de sus
APIs dentro del módulo. **No se tocan consumidores** ni la línea base (las violaciones no
bajan en esta ola).

## Qué resuelve (funcional)

Nada visible. Cada módulo pasa a ofrecer una puerta de entrada explícita para lo que
otros módulos necesitan de él, en vez de que entren a sus repositorios y services.
Hacerlo **por proveedor y antes que los consumidores** evita que dos agentes inventen dos
APIs distintas para la misma necesidad.

Criterios de aceptación:

- Dado el inventario de tipos internos que otros módulos usan hoy de este módulo
  (`modulith-baseline/*.txt` filtrado por "within module '<este módulo>'"), entonces cada
  necesidad **legítima** tiene un método equivalente en `api`.
- Legítima significa que viene de un módulo de capa **superior**. Las de módulos
  inferiores no se cubren: esas dependencias se cortan en M5 con eventos o puertos.
- Dada una consulta pública, entonces devuelve records de lectura o entidades `model`,
  nunca una entidad interna, y tiene variante por lote (`findByIds`) cuando el consumidor
  hoy itera.
- Dados los tests de M2 y Karate, entonces pasan sin cambios.

## Patrón de diseño usado

- **Facade** (GoF) por módulo: interfaces `*Queries` y los `*UseCase` existentes como
  única puerta de entrada.
- **Published Language / Read Model** (DDD estratégico): las consultas devuelven records
  pensados para quien consume, no la entidad JPA.
- **Dependency Inversion** para los casos en que un módulo inferior necesita algo del
  superior: el **inferior** define la interfaz en su `api` y el superior la implementa en
  M5. Esta fase solo define las interfaces de los puertos que su módulo va a necesitar.

## Forma

```java
package com.red_escuela.backend.academicstructure.api;

public interface SectionQueries {
    Optional<SectionSummary> findSection(Long sectionId);
    List<SectionSummary> findSections(Collection<Long> sectionIds);
    boolean isInstructorOf(Long sectionId, Long personId);
}

public record SectionSummary(Long id, Long subjectId, String subjectName, Long termId, ...) { }
```

La implementación (`SectionQueriesService`, anotada `@Service`) queda **dentro** del
módulo y no se expone.

## M4.identity

Tipos internos más usados desde afuera:
- `CurrentPersonService` (156) y `CurrentStudentService` (55): M0 ya los expuso.
- `StudentRepository` (35) y `PersonRepository` (12).
- `PersonRoleGranter` (8).
- `StudentResponse` (6).

Publicar `PersonQueries` y `StudentQueries` (por id y por lote, búsqueda por
institución) y el use case de otorgar rol, si un módulo superior lo necesita. Confirmar
la lista `model` (`Person`, `Student`, `Institution`).

## M4.academicstructure

Es el módulo con más superficie: 21 entidades distintas usadas desde afuera.
- `CourseSubjectSectionRepository` (42), `SubjectSectionRepository` (39),
  `SubjectSectionInstructorRepository` (27), `CourseRepository` (22),
  `ProgramRepository` (20), `HolidayRepository` (16),
  `CourseSubjectSectionInstructorRepository` (16), `ProgramSubjectRepository` (14).

Publicar `SectionQueries` (incluida la pertenencia de un docente a una comisión),
`ProgramQueries`, `CourseQueries`, `SubjectQueries`, `TermQueries` y `HolidayQueries`.
**Consolidar acá la política de pertenencia a comisión**, que hoy está implementada en 4
lugares (`AttendanceSectionAccess`, `SectionEvaluationConfigInstructorAccess`,
`GradeItemService`, `RequestAttendanceChangeService`). Esta fase crea la única versión;
M5 hace que los cuatro la usen. Decidir y documentar qué entidades quedan `model`.

## M4.enrollment

- `ProgramEnrollmentRepository` (60), `CourseEnrollmentRepository` (44),
  `SubjectSectionEnrollmentRepository` (34), `CourseSubjectSectionEnrollmentRepository` (34).
- `ProgramEnrollmentService` (33), `CourseEnrollmentService` (12).

Publicar `EnrollmentQueries` (inscripciones de un alumno, activas, por comisión, por lote)
y los use cases que billing necesita **para escribir el estado de cuenta**
(`UpdateBillingStandingUseCase` o similar), porque billing es superior y puede llamarlo.
Definir los puertos que enrollment necesita de billing para dejar de llamarlo en M5. Por
ejemplo, si al pedir el alta hace falta saber si hay deuda, `OutstandingDebtPort`, que
implementa billing.

## M4.attendance

`AttendanceRiskCalculator` (10), `AttendanceRiskResponse` (5), `AttendanceRepository`
(5). Publicar `AttendanceQueries` con el riesgo por inscripción a comisión. Lo que hoy
se pasa como `AttendanceRiskResponse` pasa a un record de `api`, con porcentajes como
`Percentage`.

## M4.evaluation

`GradeItemRepository` (5) y `ExamBoardRegistrationRepository` (4). Publicar
`GradeQueries` y `ExamBoardQueries` según el uso real. Definir el evento
`SubjectApprovedEvent(sectionEnrollmentId, programEnrollmentId, correlationId)` en
`evaluation.events`; M5.evaluation lo publica y M5.graduation lo escucha.

## M4.billing

`InvoiceQueryService` (17), `StudentDebtResolutionService` (13), `PriceRevisionService`
(12), `ScholarshipService` (8), `InvoiceFactory` (8), `EnrollmentWithdrawalCreditService`
(8), `InvoiceResponse` (6). La mayoría la usan módulos **inferiores** (enrollment,
academicstructure), y esas dependencias se cortan en M5 con eventos. Acá se publica solo
lo que usan los superiores: graduation (verificación de deuda), announcement y
notification. Por ejemplo `DebtQueries.hasUnpaidInvoices(programEnrollmentId)`, que
incluye pendientes y vencidas, según la regla de egreso.

## M4.graduation

`GraduationRequestAutoRequester` (4) lo usa evaluation, que es inferior. No se publica
como API: se reemplaza en M5 por el listener de `SubjectApprovedEvent`. Publicar solo lo
que usen announcement y notification.

## Migración

Ninguna.

## Tests

- Por cada interfaz `*Queries`, un test de integración del módulo con
  `@ApplicationModuleTest` (modo `DIRECT_DEPENDENCIES`) que cubra búsqueda por id, por
  lote y vacío.
- Los de M2 y Karate, sin cambios.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde.
- [ ] El PR incluye la tabla "necesidad hoy → método de la API" de su módulo, para que los
      agentes de M5 la usen.
