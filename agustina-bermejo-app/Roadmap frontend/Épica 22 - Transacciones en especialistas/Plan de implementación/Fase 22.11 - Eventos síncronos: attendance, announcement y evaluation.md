---
proyecto: agustina-bermejo-app
tipo: fase de épica
estado: spec escrita, no implementada
---

# Fase 22.11 — Eventos síncronos: attendance, announcement y evaluation

**Depende de:** [[Fase 22.0 - Preparación: plantilla de compositor y soporte de pruebas de atomicidad]] (plantilla y soporte de pruebas de atomicidad). Orden por riesgo: no empezar un nivel sin haber cerrado el anterior en el mismo módulo. Compuerta de módulo: antes de lanzar, `gh pr list` y revisar que ningún PR abierto toque `<modulo>/usecase/**` o `<modulo>/service/**` de esta fase (los PRs de consumidores de academicstructure migran attendance, announcement, evaluation y enrollment).

**Tamaño estimado:** ≤60k tokens de trabajo real (un PR). **Casos de uso: 10. Líneas que baja R10: 10.**

**Nivel de riesgo:** 4 · eventos y locks.

## Qué cambia (flujo funcional y criterios de aceptación)

Casos de uso que publican `ApplicationEventPublisher`. El repositorio no usa `@TransactionalEventListener` (0 usos), solo `@EventListener` síncrono (22 usos), así que los oyentes corren dentro de la transacción de quien publica. Al mover la transacción, la publicación debe ocurrir DENTRO del compositor (si no, los oyentes correrían fuera de transacción y sus escrituras perderían atomicidad con el caso de uso).

Criterios de aceptación (Dado/Cuando/Entonces):
- Dado el almacén de R10 antes de la fase, cuando la fase se mergea, entonces el almacén pierde exactamente las 10 líneas de esta fase y no gana ninguna.
- Dado un caso de uso de la fase que falla a mitad del flujo, cuando se ejecuta, entonces no queda ninguna escritura parcial (mismo comportamiento que antes).
- Dado el contrato HTTP, cuando se corren los tests de contrato, entonces no hay diferencias (la fase no cambia rutas ni respuestas).

## Patrón de diseño usado

Especialista compositor que publica el evento. Mantiene el contrato actual (oyente síncrono en la misma transacción); cambiar a Outbox es otra decisión (fuera de alcance).

## Entidades / especialistas y contrato

Sin cambios de entidades, DTO ni endpoints. Se agregan solo especialistas en `service/` del mismo subdominio (nombres con acción + objeto, sin `process`/`apply` sueltos). Los especialistas son clases concretas, sin interfaz (ADR 0002 D1). El caso de uso conserva su interfaz `XxxUseCase` y su `XxxService`, sin `@Transactional`.

## Servicios de dominio

Sin cambios de lógica de negocio. Solo cambia dónde se abre la transacción.

## Repositorios / excepciones

Sin cambios. Las excepciones siguen lanzándose desde las mismas políticas.

## Migración

Ninguna (no hay cambios de base de datos).

## Tests

Por caso de uso: (1) el oyente lanza excepción → rollback de la escritura del caso de uso (hoy ocurre; debe seguir ocurriendo); (2) el evento no se publica si la escritura falla.

Tests que dependen de la transacción del caso de uso: antes de cambiar, `git grep -l '@Transactional' backend/src/test` en los paquetes de la fase (hay 71 archivos de test con `@Transactional` en el repo): un test con `@Transactional` envuelve al caso de uso y esconde la falta de transacción; los tests de rollback de esta fase se escriben SIN `@Transactional` de test.

## Verificación

- [ ] Compilar y correr los tests del módulo tocado y `ArchitectureTest` (R10 pierde 10 líneas).
- [ ] CI local completa antes de abrir el PR (regla del repo).
- [ ] Test de rollback verde sin `@Transactional` de test.
- [ ] Ningún `@Transactional` queda en las clases de la lista.
- [ ] Una sola migración Flyway: no aplica.

## Casos de uso de la fase (10)

| Caso de uso | Subdominio | Tipo | Esc. directas | Colab. de escritura | readOnly | Señales |
|---|---|---|---|---|---|---|
| `UpdateAnnouncementService` | announcement | e-events | 1 | currentInstructorService.resolveCurrentInstructor, eventPublisher.publishEvent | 0/1 | publica eventos |
| `ApproveAttendanceJustificationService` | attendance | e-events | 1 | currentPersonService.resolveCurrentPerson, eventPublisher.publishEvent | 0/1 | publica eventos |
| `JustifyAttendanceService` | attendance | e-events | 1 | currentPersonService.resolveCurrentPerson, eventPublisher.publishEvent | 0/1 | publica eventos |
| `LoadCourseSectionAttendanceService` | attendance | e-events | 1 | eventPublisher.publishEvent, sectionAccess.resolveInstructor | 0/1 | publica eventos |
| `LoadProgramSectionAttendanceService` | attendance | e-events | 1 | eventPublisher.publishEvent, sectionAccess.resolveInstructor | 0/1 | publica eventos |
| `ApproveAttendanceChangeRequestService` | attendance | e-events | 2 | currentPersonService.resolveCurrentPerson, eventPublisher.publishEvent | 0/1 | publica eventos |
| `RejectAttendanceChangeRequestService` | attendance | e-events | 1 | currentPersonService.resolveCurrentPerson, eventPublisher.publishEvent | 0/1 | publica eventos |
| `ApproveSectionEvaluationConfigService` | evaluation | e-events | 1 | eventPublisher.publishEvent, examBoardService.create | 0/1 | publica eventos; lazy? nav=2 |
| `RejectSectionEvaluationConfigService` | evaluation | e-events | 1 | eventPublisher.publishEvent | 0/1 | publica eventos |
| `SubmitSectionEvaluationConfigForApprovalService` | evaluation | e-events | 1 | eventPublisher.publishEvent | 0/1 | publica eventos |

La clasificación es heurística (ver [[Inventario de casos de uso transaccionales]]): antes de implementar, el agente confirma cada caso leyendo el código y reclasifica si hace falta, anotando el cambio en el PR.
