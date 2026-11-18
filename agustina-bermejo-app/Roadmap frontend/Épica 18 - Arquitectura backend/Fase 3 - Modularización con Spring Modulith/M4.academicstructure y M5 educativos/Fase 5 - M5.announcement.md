---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase 5 — M5.announcement

Parte de [[Plan de implementación - M4.academicstructure y M5 educativos]]. Presupuesto ~27k tokens. **Ganancia exacta: 24 violaciones** (`announcement.txt` queda sin líneas hacia academicstructure; la restante dependía de la fase 1 según la previsión, no confirmada en #397: medir).

**Errata 30-oct-2026 (tras M4.a1, #397):** los puertos `*Queries` están en `academicstructure.api` (no en `usecase`); los records, en `academicstructure.dto`; los enums, en `academicstructure.domain`. Si el consumidor necesita más de lo que expone el puerto, se agrega el método mínimo al puerto (record + adaptador en `service` + test); no se acepta una excepción a ArchUnit.

## Depende de

[[Fase 1 - M4.a1 Puertos de comisión y modelo]]. Decisión 3 del plan ya tomada. El modelo JPA no cambia, así que no depende de la fase 2. Paralelizable con 2, 3, 4 y 6. **Queda sin resolver:** `COUNT enrollment 33` y `COUNT billing 8` de `announcement.txt`.

## Flujo de usuario (funcional)

Sin cambio visible. Aceptación: un docente ajeno a la comisión sigue recibiendo 403 al crear, editar, borrar, listar anuncios y audiencias; el mensaje queda idéntico (**decidida el 30-oct-2026, pregunta 3:** se conserva `NotSectionInstructorException` con su mensaje); `AnnouncementServiceTest` en verde.

## Patrón de diseño usado

Reutiliza el puerto `SectionTeachingQueries` (fase 1). `SectionMembership` queda como **adaptador local**: `requireInstructorOf(SectionType, ...)` traduce `SectionType` a `SectionKind`, llama a `teaches(...)` y, si da `false`, lanza `NotSectionInstructorException` (política única, excepción propia; announcement no usa `requireTeaches`). `studentsOf(...)` no cambia (depende de enrollment, otra spec).

## Cambios

| Clase | Cambio | Violaciones |
|---|---|---|
| `service/SectionMembership.java:40-46` | usa `SectionTeachingQueries.teaches`; se borran los dos repositorios de instructores | 8 |
| `service/audience/SectionSnapshotLoader.java:69-70,91-92` | `SectionQueries.findEvaluationSchemeId(kind, id)` en lugar de `findById(...).map(getEvaluationScheme)` (caso C6; el `null` por comisión inexistente se conserva con `Optional.empty()`, test `snapshotWithoutSectionHasNullScheme`); el esquema se sigue resolviendo por la vía que announcement usa hoy hacia evaluation, fuera de esta spec | 8 |
| `usecase/announcement/CreateAnnouncementService.java:96-101` | `SectionQueries.requireExists(kind, id)` y `entityManager.getReference(SubjectSection\|CourseSubjectSection.class, id)` para `setSubjectSection`/`setCourseSubjectSection` (no necesita la entidad) | 8 |

`AnnouncementSectionNames.java:13-17` ya queda resuelto por la exposición de `CourseSubject` en la fase 1.

## Servicios / migración

Ninguno nuevo; sin migración.

## Tests

`announcement/AnnouncementServiceTest.java` migra a mockear `SectionTeachingQueries` y `SectionQueries`. Casos: `createRejectedWhenInstructorDoesNotTeach`, `createAttachesProgramSection`, `snapshotWithoutSectionHasNullScheme` (fija el comportamiento `orElse(null)` actual), `courseKindMapsToCourseSection`.

## Verificación

`ModularityTest` (diff `announcement.txt` solo borrados), CI local completo, sin imports de `academicstructure.repository` en announcement.
