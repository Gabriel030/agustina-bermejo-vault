---
proyecto: agustina-bermejo-app
tipo: fase de épica
estado: spec escrita, no implementada
---

# Fase 22.1 — Lecturas de academicstructure, announcement y enrollment

**Depende de:** [[Fase 22.0 - Preparación: plantilla de compositor y soporte de pruebas de atomicidad]] (plantilla y soporte de pruebas de atomicidad). Orden por riesgo: no empezar un nivel sin haber cerrado el anterior en el mismo módulo. Compuerta de módulo: antes de lanzar, `gh pr list` y revisar que ningún PR abierto toque `<modulo>/usecase/**` o `<modulo>/service/**` de esta fase (los PRs de consumidores de academicstructure migran attendance, announcement, evaluation y enrollment).

**Tamaño estimado:** ≤45k tokens de trabajo real (un PR). **Casos de uso: 15. Líneas que baja R10: 17.**

**Nivel de riesgo:** 1 · lecturas.

## Qué cambia (flujo funcional y criterios de aceptación)

Casos de uso de solo lectura: se retira `@Transactional(readOnly=true)` del caso de uso. Si hace una sola consulta, no hace falta nada más (los métodos de Spring Data ya corren en transacción de solo lectura). Si hace dos o más consultas o recorre relaciones perezosas (señal `nav`), se crea un lector `XxxReader` en `service/` con `@Transactional(readOnly = true)` que devuelve records/DTO ya resueltos.

Criterios de aceptación (Dado/Cuando/Entonces):
- Dado el almacén de R10 antes de la fase, cuando la fase se mergea, entonces el almacén pierde exactamente las 17 líneas de esta fase y no gana ninguna.
- Dado un caso de uso de la fase que falla a mitad del flujo, cuando se ejecuta, entonces no queda ninguna escritura parcial (mismo comportamiento que antes).
- Dado el contrato HTTP, cuando se corren los tests de contrato, entonces no hay diferencias (la fase no cambia rutas ni respuestas).

## Patrón de diseño usado

Specialist (ADR 0002): el lector es un especialista de `service/`; el caso de uso lo llama y mapea. Para consultas de una sola llamada, "código directo sin patrón".

## Entidades / especialistas y contrato

Sin cambios de entidades, DTO ni endpoints. Se agregan solo especialistas en `service/` del mismo subdominio (nombres con acción + objeto, sin `process`/`apply` sueltos). Los especialistas son clases concretas, sin interfaz (ADR 0002 D1). El caso de uso conserva su interfaz `XxxUseCase` y su `XxxService`, sin `@Transactional`.

## Servicios de dominio

Sin cambios de lógica de negocio. Solo cambia dónde se abre la transacción.

## Repositorios / excepciones

Sin cambios. Las excepciones siguen lanzándose desde las mismas políticas.

## Migración

Ninguna (no hay cambios de base de datos).

## Tests

Test existente del caso de uso sigue verde; para cada lector nuevo, un test de integración que verifica que el DTO devuelto no dispara `LazyInitializationException` (se invoca fuera de transacción de test); test negativo de R10 ya cubre la regla.

Tests que dependen de la transacción del caso de uso: antes de cambiar, `git grep -l '@Transactional' backend/src/test` en los paquetes de la fase (hay 71 archivos de test con `@Transactional` en el repo): un test con `@Transactional` envuelve al caso de uso y esconde la falta de transacción; los tests de rollback de esta fase se escriben SIN `@Transactional` de test.

## Verificación

- [ ] Compilar y correr los tests del módulo tocado y `ArchitectureTest` (R10 pierde 17 líneas).
- [ ] CI local completa antes de abrir el PR (regla del repo).
- [ ] Test de rollback verde sin `@Transactional` de test.
- [ ] Ningún `@Transactional` queda en las clases de la lista.
- [ ] Una sola migración Flyway: no aplica.

## Casos de uso de la fase (15)

| Caso de uso | Subdominio | Tipo | Esc. directas | Colab. de escritura | readOnly | Señales |
|---|---|---|---|---|---|---|
| `GetClassroomAvailabilityService` | academicstructure | a | 0 | — | 1/1 | @Transactional de clase |
| `ListClassroomsService` | academicstructure | a | 0 | — | 1/1 | @Transactional de clase |
| `GetAcademicOfferingCycleService` | academicstructure | a | 0 | — | 1/1 | @Transactional de clase |
| `GetCycleSectionsService` | academicstructure | a | 0 | — | 1/1 | @Transactional de clase |
| `ListAcademicOfferingCyclesService` | academicstructure | a | 0 | — | 1/1 | @Transactional de clase |
| `ListAnnouncementRecipientsService` | announcement | a | 0 | currentInstructorService.resolveCurrentInstructor | 1/1 | — |
| `ListMyAnnouncementsService` | announcement | a | 0 | currentPersonService.resolveCurrentPerson | 1/1 | — |
| `ListSectionAnnouncementsService` | announcement | a | 0 | currentInstructorService.resolveCurrentInstructor | 1/1 | — |
| `ListAudienceSegmentsService` | announcement | a | 0 | audienceService.snapshotOf, currentInstructorService.resolveCurrentInstructor | 1/1 | — |
| `PreviewAudienceService` | announcement | a | 0 | audienceService.resolve, audienceService.snapshotOf, currentInstructorService.resolveCurrentInstructor | 1/1 | — |
| `EnrollmentLifecycleQueryService` | enrollment | a | 0 | — | 2/2 | — |
| `OnlineOnlyEnrollmentLookupService` | enrollment | a | 0 | — | 2/2 | — |
| `GetEnrollmentFeeStatusService` | enrollment | a | 0 | — | 1/1 | — |
| `ListEnrollmentFeeExemptionsService` | enrollment | a | 0 | — | 1/1 | — |
| `RejectProgramEnrollmentApplicationService` | enrollment | a | 0 | — | 0/1 | — |

La clasificación es heurística (ver [[Inventario de casos de uso transaccionales]]): antes de implementar, el agente confirma cada caso leyendo el código y reclasifica si hace falta, anotando el cambio en el PR.
