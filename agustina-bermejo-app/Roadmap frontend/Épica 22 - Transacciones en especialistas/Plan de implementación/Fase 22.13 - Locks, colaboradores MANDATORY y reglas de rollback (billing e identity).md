---
proyecto: agustina-bermejo-app
tipo: fase de épica
estado: spec escrita, no implementada
---

# Fase 22.13 — Locks, colaboradores MANDATORY y reglas de rollback (billing e identity)

**Depende de:** [[Fase 22.0 - Preparación: plantilla de compositor y soporte de pruebas de atomicidad]] (plantilla y soporte de pruebas de atomicidad). Orden por riesgo: no empezar un nivel sin haber cerrado el anterior en el mismo módulo. Compuerta de módulo: antes de lanzar, `gh pr list` y revisar que ningún PR abierto toque `<modulo>/usecase/**` o `<modulo>/service/**` de esta fase (los PRs de consumidores de academicstructure migran attendance, announcement, evaluation y enrollment).

**Tamaño estimado:** ≤60k tokens de trabajo real (un PR). **Casos de uso: 7. Líneas que baja R10: 9.**

**Nivel de riesgo:** 4 · eventos y locks.

## Qué cambia (flujo funcional y criterios de aceptación)

(1) billing: `UpdateYearBillingConfiguration` (usa `findByIdForUpdate`), `CreateAdHocInvoiceForCourse/ProgramEnrollment` (colaborador `InvoiceIssuingService` es MANDATORY: exige una transacción abierta por quien lo llama), y `CreateProgramYearBillingTemplate` (eventos). (2) `UpdateCohortEntryFeeDiscount`, `LoginService`, `VerifyResetCodeService` usan `rollbackFor`/`noRollbackFor`: se preserva exactamente esa semántica en el compositor (por ejemplo, el intento fallido de login se persiste aunque se lance la excepción).

Criterios de aceptación (Dado/Cuando/Entonces):
- Dado el almacén de R10 antes de la fase, cuando la fase se mergea, entonces el almacén pierde exactamente las 9 líneas de esta fase y no gana ninguna.
- Dado un caso de uso de la fase que falla a mitad del flujo, cuando se ejecuta, entonces no queda ninguna escritura parcial (mismo comportamiento que antes).
- Dado el contrato HTTP, cuando se corren los tests de contrato, entonces no hay diferencias (la fase no cambia rutas ni respuestas).

## Patrón de diseño usado

Especialista compositor que abre la transacción ANTES de pedir el lock y contiene ambos (lock + escritura). Los colaboradores MANDATORY no se tocan: siguen exigiendo transacción y ahora la provee el compositor.

## Entidades / especialistas y contrato

Sin cambios de entidades, DTO ni endpoints. Se agregan solo especialistas en `service/` del mismo subdominio (nombres con acción + objeto, sin `process`/`apply` sueltos). Los especialistas son clases concretas, sin interfaz (ADR 0002 D1). El caso de uso conserva su interfaz `XxxUseCase` y su `XxxService`, sin `@Transactional`.

## Servicios de dominio

Sin cambios de lógica de negocio. Solo cambia dónde se abre la transacción.

## Repositorios / excepciones

Sin cambios. Las excepciones siguen lanzándose desde las mismas políticas.

## Migración

Ninguna (no hay cambios de base de datos).

## Tests

Carrera concurrente real (dos hilos, `CountDownLatch`) sobre el mismo registro: el segundo espera el lock y ve el estado del primero; test de que `noRollbackFor` persiste el contador de intentos; test de que un colaborador MANDATORY llamado sin compositor falla (`IllegalTransactionStateException`).

Tests que dependen de la transacción del caso de uso: antes de cambiar, `git grep -l '@Transactional' backend/src/test` en los paquetes de la fase (hay 71 archivos de test con `@Transactional` en el repo): un test con `@Transactional` envuelve al caso de uso y esconde la falta de transacción; los tests de rollback de esta fase se escriben SIN `@Transactional` de test.

## Verificación

- [ ] Compilar y correr los tests del módulo tocado y `ArchitectureTest` (R10 pierde 9 líneas).
- [ ] CI local completa antes de abrir el PR (regla del repo).
- [ ] Test de rollback verde sin `@Transactional` de test.
- [ ] Ningún `@Transactional` queda en las clases de la lista.
- [ ] Una sola migración Flyway: no aplica.

## Casos de uso de la fase (7)

| Caso de uso | Subdominio | Tipo | Esc. directas | Colab. de escritura | readOnly | Señales |
|---|---|---|---|---|---|---|
| `CreateProgramYearBillingTemplateService` | billing | e-events | 1 | configurationDefaults.completeForCreation, currentPersonService.resolveCurrentPerson, eventPublisher.publishEvent | 0/1 | publica eventos |
| `UpdateCohortEntryFeeDiscountService` | billing | f-rollback-rules | 0 | pipeline.runOperation | 0/1 | rollbackFor/noRollbackFor |
| `UpdateYearBillingConfigurationService` | billing | e-lock/mandatory | 0 | eventPublisher.publishEvent, pipeline.runOperation | 0/1 | lock:findByIdForUpdate; publica eventos; rollbackFor/noRollbackFor |
| `CreateAdHocInvoiceForCourseEnrollmentService` | billing | e-lock/mandatory | 0 | invoiceIssuingService.issueInvoiceInCallerTransaction, requestResolver.resolveExamBoardRegistration, requestResolver.resolveSubject | 0/2 | MANDATORY:InvoiceIssuingService; lazy? nav=2 |
| `CreateAdHocInvoiceForProgramEnrollmentService` | billing | e-lock/mandatory | 0 | invoiceIssuingService.issueInvoiceInCallerTransaction, requestResolver.resolveExamBoardRegistration, requestResolver.resolveSubject | 0/2 | MANDATORY:InvoiceIssuingService; lazy? nav=2 |
| `LoginService` | identity | f-rollback-rules | 3 | authTokenIssuer.issueTokens | 0/1 | rollbackFor/noRollbackFor |
| `VerifyResetCodeService` | identity | f-rollback-rules | 2 | secureTokenGenerator.generate | 0/1 | rollbackFor/noRollbackFor |

La clasificación es heurística (ver [[Inventario de casos de uso transaccionales]]): antes de implementar, el agente confirma cada caso leyendo el código y reclasifica si hace falta, anotando el cambio en el PR.
