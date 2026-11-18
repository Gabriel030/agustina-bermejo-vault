---
proyecto: agustina-bermejo-app
tipo: fase (spec técnica+funcional)
estado: borrador 7-nov-2026
tamaño: ~45k tokens, recurso Maven
---

# Fase C2 - Endpoint de horario (PW-5b)

Plan: [[Plan de implementación - Cifrado del cache offline]].

## 1. Depende de
Nada (paralela a C1). Resuelve: `/me/section-enrollments` mezcla horario con `finalScore`/`finalGradeType` (`StudentCourseSectionEnrollmentResponse.java:10-14`), por eso no puede persistirse.

## 2. Flujos y criterios
Alumno con comisiones activas abre la PWA sin red y ve a qué comisiones va y su horario.
1. Dado un alumno con 2 comisiones activas, cuando pide el endpoint, entonces recibe 2 ítems con nombres y horario, sin ningún campo de nota ni dinero.
2. Dado un alumno con comisiones dadas de baja, entonces no aparecen.
3. Dado otro alumno, entonces nunca ve ítems ajenos (el alumno sale del token).
4. Dado un usuario sin rol de alumno ni inscripciones, entonces responde lista vacía (no 500); validar contra `CurrentStudentService` (comportamiento no verificado).
5. Dado `PLATFORM_ADMIN` o anónimo, entonces 403/401.
Decisión abierta (pregunta 5 del plan): `schedule` es `String` libre, así que "de hoy" no se puede filtrar en servidor. Recomendado: nombrar `GET /me/schedule` y devolver todas las comisiones activas; si el usuario prefiere conservar `/today`, hace falta 28-C P1 (franjas estructuradas).

## 3. Patrón
Use case + DTO dedicado (patrón de `docs/context/backend.md`: package-by-feature, `...UseCase`, controller delgado). Naming descriptivo: `ListMyActiveSectionSchedulesUseCase`, `MyScheduleItemResponse`. Proyección explícita, no reutiliza el DTO grande: así no puede filtrarse una nota por agregar campos a futuro.

## 4. Contrato (aditivo)
`GET /me/schedule` (o `/me/schedule/today`) ->
`{ "generatedAt": "2026-11-07T10:00:00-03:00", "items": [ { "sectionEnrollmentId": 1, "courseName": "..", "sectionName": "..", "courseSubjectName": "..", "schedule": "Lun y Mié 18:00", "instructorTitular": ".." } ] }`.
Sin `finalScore`, `finalGradeType`, estados de pago, ids de factura. `generatedAt` alimenta el sello. Controller nuevo en `academicrecord/controller` junto a `MeAcademicRecordController`; no se modifica ningún endpoint existente.

## 5. Autorización
| Endpoint | anon | ALUMNO | DOCENTE | PRECEPTOR | ADMINISTRATIVO | DIRECTOR | PLATFORM_ADMIN | ownership |
|---|---|---|---|---|---|---|---|---|
| GET /me/schedule | DENY | ALLOW | ALLOW | ALLOW | ALLOW | ALLOW | DENY | (vacío: id del token) |
Misma fila que `GET,/me/section-enrollments`. Se agrega a `authorization-matrix.csv` y a openapi. `NoStoreResponseFilter` ya cubre `/me/*` (`NoStoreResponseFilter.java:36-41`).

## 6. Repos, excepciones, migración
Reutiliza el repositorio de inscripciones a comisión existente (no verificado cuál; buscar el que usa `/me/section-enrollments`). Sin excepciones nuevas ni migración Flyway.

## 7. Tests
`MeScheduleIntegrationTest`: `returnsOnlyOwnActiveSections`, `responseHasNoGradeOrMoneyFields` (compara el conjunto de claves JSON), `droppedSectionsAreExcluded`, `staffWithoutStudentRecordGetsEmptyList`, `platformAdminIsForbidden`. Matriz: `AuthorizationMatrixCompletenessTest` debe seguir verde con la fila nueva.

## 8. Verificación
`cd backend && mvn -q -Dtest=MeSchedule*,AuthorizationMatrix* test` (un solo Maven a la vez); curl con token de `alumno.demo` (ver `docs/context/test-users.md`).
