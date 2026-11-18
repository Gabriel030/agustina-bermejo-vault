---
proyecto: agustina-bermejo-app
tipo: fase de épica
estado: spec escrita, no implementada
---

# Fase 22.10 — Varias escrituras atómicas en billing

**Depende de:** [[Fase 22.0 - Preparación: plantilla de compositor y soporte de pruebas de atomicidad]] (plantilla y soporte de pruebas de atomicidad). Orden por riesgo: no empezar un nivel sin haber cerrado el anterior en el mismo módulo. Compuerta de módulo: antes de lanzar, `gh pr list` y revisar que ningún PR abierto toque `<modulo>/usecase/**` o `<modulo>/service/**` de esta fase (los PRs de consumidores de academicstructure migran attendance, announcement, evaluation y enrollment).

**Tamaño estimado:** ≤60k tokens de trabajo real (un PR). **Casos de uso: 6. Líneas que baja R10: 6.**

**Nivel de riesgo:** 3 · compositores.

## Qué cambia (flujo funcional y criterios de aceptación)

Igual que 22.7 en billing (períodos, cohortes, QR, pasarela, plan de pago por curso/carrera). Riesgo adicional: tablas de dinero; el registro de decisiones D-xxx es entrada obligatoria de tests.

Criterios de aceptación (Dado/Cuando/Entonces):
- Dado el almacén de R10 antes de la fase, cuando la fase se mergea, entonces el almacén pierde exactamente las 6 líneas de esta fase y no gana ninguna.
- Dado un caso de uso de la fase que falla a mitad del flujo, cuando se ejecuta, entonces no queda ninguna escritura parcial (mismo comportamiento que antes).
- Dado el contrato HTTP, cuando se corren los tests de contrato, entonces no hay diferencias (la fase no cambia rutas ni respuestas).

## Patrón de diseño usado

Igual que 22.7.

## Entidades / especialistas y contrato

Sin cambios de entidades, DTO ni endpoints. Se agregan solo especialistas en `service/` del mismo subdominio (nombres con acción + objeto, sin `process`/`apply` sueltos). Los especialistas son clases concretas, sin interfaz (ADR 0002 D1). El caso de uso conserva su interfaz `XxxUseCase` y su `XxxService`, sin `@Transactional`.

## Servicios de dominio

Sin cambios de lógica de negocio. Solo cambia dónde se abre la transacción.

## Repositorios / excepciones

Sin cambios. Las excepciones siguen lanzándose desde las mismas políticas.

## Migración

Ninguna (no hay cambios de base de datos).

## Tests

Igual que 22.7 más un escenario de integración por caso de uso con dos escrituras de dinero: falla a mitad y las cuentas siguen cuadrando (chequeo de consistencia de cuentas V2-11a-3).

Tests que dependen de la transacción del caso de uso: antes de cambiar, `git grep -l '@Transactional' backend/src/test` en los paquetes de la fase (hay 71 archivos de test con `@Transactional` en el repo): un test con `@Transactional` envuelve al caso de uso y esconde la falta de transacción; los tests de rollback de esta fase se escriben SIN `@Transactional` de test.

## Verificación

- [ ] Compilar y correr los tests del módulo tocado y `ArchitectureTest` (R10 pierde 6 líneas).
- [ ] CI local completa antes de abrir el PR (regla del repo).
- [ ] Test de rollback verde sin `@Transactional` de test.
- [ ] Ningún `@Transactional` queda en las clases de la lista.
- [ ] Una sola migración Flyway: no aplica.

## Casos de uso de la fase (6)

| Caso de uso | Subdominio | Tipo | Esc. directas | Colab. de escritura | readOnly | Señales |
|---|---|---|---|---|---|---|
| `CreateBillingPeriodService` | billing | c | 1 | currentPersonService.resolveCurrentPerson | 0/1 | — |
| `CreateProgramCohortService` | billing | c | 1 | currentPersonService.resolveCurrentPerson, pipeline.runOperation, publisher.publishVersion | 0/1 | — |
| `UpdatePaymentGatewayConfigService` | billing | c | 1 | changeRecordingPort.recordChangeIfDifferent | 0/1 | — |
| `UploadQrImageService` | billing | c | 1 | changeRecordingPort.recordChangeIfDifferent, transactionBoundFileCleanup.deleteAfterCommit, transactionBoundFileCleanup.deleteIfRolledBack | 0/1 | — |
| `SelectPaymentPlanForCourseService` | billing | c | 1 | currentPersonService.resolveCurrentPerson | 0/1 | lazy? nav=3 |
| `SelectPaymentPlanForProgramService` | billing | c | 2 | currentPersonService.resolveCurrentPerson, invoiceGenerationService.issueInvoicesForNewPaymentPlan, programEnrollmentBillingSetup.assignTemplateIfMissing | 0/1 | lazy? nav=3 |

La clasificación es heurística (ver [[Inventario de casos de uso transaccionales]]): antes de implementar, el agente confirma cada caso leyendo el código y reclasifica si hace falta, anotando el cambio en el PR.
