---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase M3 — Reubicación de clases

Parte de [[Plan de implementación - Modularización]] (ola 2, **un solo agente**: toca
archivos de todos los módulos y no se puede paralelizar sin conflictos).

## Depende de

- [[Fase M1 - Infraestructura de eventos]] (tipo base `DomainEvent`) y
  [[Fase M2 - Tests de caracterización]] mergeadas.
- Fase 1 de la épica completa: los Value Objects (18.1, 18.4 a 18.7) ya mergeados.
- **Pregunta abierta de multi-tenancy respondida** (ver el plan).
- **Queda sin resolver al terminar:** las relaciones JPA y las llamadas que cruzan capas
  hacia arriba (las corta M5) y el uso de repositorios y services ajenos (M4 publica las
  APIs, M5 las consume).

## Qué resuelve (funcional)

Nada visible: cero cambios de comportamiento y de contrato HTTP. Hay clases que viven en
el módulo equivocado y generan ciclos o dependencias hacia arriba que no tienen ninguna
razón de ser. Moverlas al módulo dueño elimina de una vez una parte grande de las
violaciones, y deja a M4 y M5 trabajando sobre una base sin ciclos "de ubicación". Es la
única ola que necesita tocar todo a la vez; por eso va sola y antes de las paralelas.

Criterios de aceptación:

- Dados todos los tests de caracterización de M2 y los 33 `.feature` de Karate, entonces
  pasan **sin modificaciones**.
- Dada la línea base de Spring Modulith, entonces solo **pierde** líneas, y los ciclos
  listados abajo desaparecen de `cycles.txt`.
- Dado cualquier endpoint movido de controller, entonces conserva ruta, método, roles
  (`@PreAuthorize`) y JSON.

## Patrón de diseño usado

No aplica un patrón de diseño de código: es **Move Class** y **Move Method** (refactors
de Fowler), guiados por la regla de capas del plan. Los eventos aplican **Domain Event**
(DDD táctico): cada módulo es dueño de los eventos que publica.

## Movimientos

Cada fila está respaldada por el reporte de Spring Modulith sobre `develop` `089e0ae`.
Antes de mover, confirmar con grep que el uso sigue igual.

| # | Qué | De | A | Por qué (evidencia) |
|---|---|---|---|---|
| 1 | `Institution`, `InstitutionRepository`, `InstitutionNotFoundException`, `InstitutionController` | academicstructure | identity | identity la usa 13 veces (`RegisterService`, `CreateStaffService`) y es la raíz de todo. También es el concepto de "instituto cliente" si se va a multi-tenant |
| 2 | `EnrollmentBillingStanding` (enum) | billing.entity | enrollment.entity | Es un campo de la fila de inscripción. enrollment lo usa 23 veces |
| 3 | `ProgramCohort` | billing.entity | academicstructure.entity | Las cohortes de ingreso son oferta académica (Épica 10 Fase 6). enrollment las usa 19 veces. **Verificar:** si `ProgramCohort` tiene campos de precio, el precio queda en billing (en `ProgramYearBillingTemplate` o una entidad de precio por cohorte) y solo la cohorte se muda |
| 4 | `FinalGradeType` (enum) | evaluation.entity | enrollment.entity | Lo usan las entidades de inscripción a comisión (11 usos) |
| 5 | `NotOwnSectionException` | evaluation.exception | academicstructure.exception | La pertenencia de un docente a una comisión es de academicstructure; attendance la usa (5) |
| 6 | `AttendanceStatusChangedEvent` | attendance.service | attendance.events | evaluation lo escucha (6 usos) |
| 7 | Los eventos de la raíz de `notification/` (`GraduationRequestApprovedEvent`, `SuspensionLiftedEvent`, `SectionEvaluationConfigRejectedEvent`, etc.) | notification | `<módulo que publica>.events` | Hoy el consumidor define los eventos del productor y eso genera 4 ciclos. Se convierten a `DomainEvent` con **ids y valores planos**; los listeners de notification recargan lo que necesitan. Siguen siendo `@EventListener` **síncronos** (in-app atómico) |
| 8 | Endpoints de facturas, notas de crédito y estado de cuenta de `StudentController` | identity.controller | billing.controller | identity → billing (23). Misma ruta, mismos roles |
| 9 | Endpoints de documentos e inscripciones del alumno en `StudentController` | identity.controller | enrollment.controller | identity → enrollment (22). Misma ruta |
| 10 | Endpoints de precios de carreras y cursos (`CoursePricingResponse`, `ProgramPricingResponse` en `CourseController`/`ProgramController`) | academicstructure.controller | billing.controller | academicstructure → billing dto. Misma ruta |
| 11 | Endpoint de `CourseController` que usa `CourseEnrollmentService` | academicstructure.controller | enrollment.controller | academicstructure → enrollment (4). Misma ruta |
| 12 | Resumen de asistencia por materia de la carrera (`ProgramEnrollmentService.attendanceSummaryBySubject` y su endpoint) | enrollment | attendance | enrollment → attendance (5). Misma ruta |

Movimientos que **no** son de esta fase, porque requieren cambiar relaciones o lógica y
se hacen en M5:
- la relación `ProgramEnrollmentApplication → PaymentReceipt`;
- la relación `ProgramEnrollment → ProgramYearBillingTemplate`;
- `canEnrollInSubjects(Invoice)`;
- la relación `SubjectSection → EvaluationScheme`;
- las llamadas de `CourseService`/`ProgramService` a `PriceRevisionService`.

## Migración

Ninguna. Mover una entidad de paquete no cambia su tabla. Verificar que ningún
`@Table`/`@Entity(name=...)` dependa del paquete.

## Tests

- Los de M2 y Karate, sin cambios: son la prueba de esta fase.
- Para los eventos del punto 7, cada listener de notification tiene que seguir generando
  la misma notificación (texto, destinatario y entidad relacionada). Los tests de
  caracterización de P4 y P6 lo cubren.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde.
- [ ] El PR lista cuántas líneas perdió cada archivo de la línea base y qué ciclos se
      fueron.
- [ ] `git diff --stat` del PR sin cambios en `src/test/.../characterization/`.
