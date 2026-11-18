---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 21.3 — Egresados elegibles, vista previa y lote

Parte de [[Plan de implementación - Certificados de egreso]]. ~80k tokens.

## 1. Depende de

[[Fase 21.1 - Dominio, PDF con QR y emisión individual]]. Sin resolver al terminar: revocación (21.4) y pantallas (21.F2). Completa lo que 21.1 dejó abierto: cómo sabe staff **a quién** emitirle.

**Valor:** staff consulta la lista de egresados de carreras y de cursos terminados con el estado de su certificado, ve la vista previa y emite varios de una vez.

## 2. Flujos (funcional)

- **Lista**: staff filtra por tipo (carrera / curso), carrera o curso, rango de fecha de egreso, estado del certificado (Pendiente / Emitido / Revocado / Bloqueado por deuda) y búsqueda por nombre o documento. Paginada.
- **Vista previa**: PDF con marca de agua "VISTA PREVIA" para cualquier fila elegible; no crea nada.
- **Lote**: staff tilda filas y emite. Cada ítem se procesa por separado y el resultado dice qué pasó con cada uno.

Criterios de aceptación:

- Dado un `ProgramEnrollment` `COMPLETED` sin certificado `VALID`, entonces aparece como `PENDING`; con uno `VALID`, `ISSUED`; con solo uno `REVOKED`, `REVOKED` (y elegible para reemitir en 21.4).
- Dado un curso con el término finalizado y todos los módulos activos aprobados, aparece; un curso con módulos pendientes o sin término finalizado **no aparece**; uno sin módulos activos **no aparece**; un `WITHDRAWN`, `WAITLISTED` o `WAITLIST_EXPIRED` **no aparece**.
- Dado un egresado con deuda, aparece como `BLOCKED_BY_DEBT` y no se puede emitir. Con facturación apagada nunca aparece así.
- Dado un lote de N ítems con uno ya emitido y uno bloqueado, entonces el resultado es `ISSUED` para los demás, `ALREADY_ISSUED` y `NOT_ELIGIBLE` para esos dos, **sin** revertir los emitidos; máximo 50 ítems por lote (más: 400).
- Dado el mismo lote enviado dos veces, entonces la segunda vez todos son `ALREADY_ISSUED` y no se crea ninguna fila nueva.
- La vista previa no crea fila, no guarda archivo y no usa un código real.
- `ADMINISTRATIVO` y `DIRECTOR` pueden; el resto 403. Filas de matriz para los tres endpoints.

## 3. Patrones de diseño usados

- **Strategy** `GraduationSource` de 21.1: ahora además aporta `findEligible(filter, pageable)`; reutiliza tal cual la interfaz de 21.1 (declarado acá porque la fase se lee sola).
- **Specification** (filtros): `EligibleGraduateSpecification` compone filtros en una consulta JPA con paginación; evita N+1 llamando a `calculateProgress` por fila. La condición "todos los módulos activos aprobados y al menos uno" se expresa como **consulta SQL/JPQL de agregación** (módulos activos del curso vs. aprobados del alumno), no iterando entidades. Riesgo: duplicar la regla de `CourseEnrollmentService.calculateProgress`; mitigación: un test de paridad que compara ambas sobre los mismos datos.
- **Command + resultado por ítem** para el lote: `IssueGraduationCertificatesBatchService` invoca `IssueGraduationCertificateService.issue` con transacción `REQUIRES_NEW` por ítem; fallos aislados.
- **Use Case** por operación (`ListEligibleGraduatesUseCase`, `PreviewGraduationCertificateUseCase`, `IssueGraduationCertificatesBatchUseCase`).

## 4. Contrato

- `GET /graduation-certificates/eligible?kind=&programId=&courseId=&from=&to=&status=&q=&page=&size=` → página de `EligibleGraduateResponse(kind, enrollmentId, studentId, holderFullName, maskedDocument?, titleName, graduationDate, certificateStatus: PENDING|ISSUED|REVOKED|BLOCKED_BY_DEBT, certificateId?)` (a staff se le muestra el documento completo; ver DTO real).
- `GET /graduation-certificates/preview?kind=&enrollmentId=` → PDF con marca de agua.
- `POST /graduation-certificates/batch` body `{ items: [{kind, enrollmentId}] }` → `{ results: [{kind, enrollmentId, outcome: ISSUED|ALREADY_ISSUED|NOT_ELIGIBLE, certificateId?, reason?}] }`.
- `GET /graduation-certificates?...` listado de emitidos (para la pestaña "Emitidos").

## 5. Servicios

Fecha de egreso por tipo: carrera `completionDate`; curso `EnrollmentLifecycleQuery.findCourseEnrollmentEndDate` (consulta batch equivalente para la lista). Estado de deuda por alumno resuelto en lote vía `GraduationDebtCheck.hasDebt(Collection<Long>)` (método en el puerto, para no consultar uno a uno).

## 6. Repositorios

Consultas paginadas en `ProgramEnrollmentRepository` y `CourseEnrollmentRepository` (módulo `enrollment`: exponer vía puerto/consulta pública según `docs/context/modules.md`, no por acceso directo a repos ajenos) y en `GraduationCertificateRepository`.

## 7. Migración

Ninguna; índices de apoyo si el plan de ejecución lo pide (por ejemplo sobre `graduation_certificate(status, graduation_date)`).

## 8. Observabilidad

`INFO` por lote: `graduation_certificate_batch size, issued, alreadyIssued, notEligible, issuedBy`. Duración del lote en log.

## 9. Tests

Unitarios: `EligibleGraduateSpecificationTest`, `BatchOutcomeMappingTest` (`alreadyIssuedMapsToAlreadyIssuedOutcome`).
Integración: `ListEligibleGraduatesIntegrationTest` (`listsCompletedProgramEnrollments`, `listsOnlyCoursesWithAllModulesApprovedAndTermEnded`, `excludesCoursesWithoutActiveModules`, `excludesWithdrawnAndWaitlisted`, `marksDebtorsAsBlocked`, `billingDisabledNeverBlocks`, `filtersByDateRangeAndName`), `CourseProgressParityTest` (`eligibleQueryAgreesWithCalculateProgress`), `BatchIssuanceIntegrationTest` (`oneFailureDoesNotRollbackOthers`, `resubmittingSameBatchIssuesNothingNew`, `rejectsMoreThanFiftyItems`), `PreviewIntegrationTest` (`previewDoesNotPersistAnything`). Matriz.

## 10. Verificación

- [ ] Con datos demo (`demo/seed-data`): una carrera egresada y un curso terminado aparecen y se emiten; el lote de 3 devuelve resultados por ítem.
- [ ] Revisar el plan de ejecución de la consulta de elegibles con un volumen razonable (mil inscripciones).
- [ ] CI local completo.
- [x] DoR resuelto el 29-oct (preguntas 2, 3, 7 y 8: aceptado el default).
- La vista previa usa la plantilla vigente que resuelve `CertificateTemplateResolver` (ver 21.5 y 21.6); hasta entonces, la integrada.
