---
proyecto: agustina-bermejo-app
tipo: fase de épica
estado: spec escrita, no implementada
---

# Fase 22.3 — Lecturas de billing: notas, pagos, precios, corridas y notification

**Depende de:** [[Fase 22.0 - Preparación: plantilla de compositor y soporte de pruebas de atomicidad]] (plantilla y soporte de pruebas de atomicidad). Orden por riesgo: no empezar un nivel sin haber cerrado el anterior en el mismo módulo. Compuerta de módulo: antes de lanzar, `gh pr list` y revisar que ningún PR abierto toque `<modulo>/usecase/**` o `<modulo>/service/**` de esta fase (los PRs de consumidores de academicstructure migran attendance, announcement, evaluation y enrollment).

**Tamaño estimado:** ≤50k tokens de trabajo real (un PR). **Casos de uso: 19. Líneas que baja R10: 25.**

**Nivel de riesgo:** 1 · lecturas.

## Qué cambia (flujo funcional y criterios de aceptación)

Igual que 22.1 sobre `billing/note`, `billing/payment`, `billing/pricing`, `billing/run`, `billing/usecase` (lecturas) y `notification/delivery`.

Criterios de aceptación (Dado/Cuando/Entonces):
- Dado el almacén de R10 antes de la fase, cuando la fase se mergea, entonces el almacén pierde exactamente las 25 líneas de esta fase y no gana ninguna.
- Dado un caso de uso de la fase que falla a mitad del flujo, cuando se ejecuta, entonces no queda ninguna escritura parcial (mismo comportamiento que antes).
- Dado el contrato HTTP, cuando se corren los tests de contrato, entonces no hay diferencias (la fase no cambia rutas ni respuestas).

## Patrón de diseño usado

Igual que 22.1.

## Entidades / especialistas y contrato

Sin cambios de entidades, DTO ni endpoints. Se agregan solo especialistas en `service/` del mismo subdominio (nombres con acción + objeto, sin `process`/`apply` sueltos). Los especialistas son clases concretas, sin interfaz (ADR 0002 D1). El caso de uso conserva su interfaz `XxxUseCase` y su `XxxService`, sin `@Transactional`.

## Servicios de dominio

Sin cambios de lógica de negocio. Solo cambia dónde se abre la transacción.

## Repositorios / excepciones

Sin cambios. Las excepciones siguen lanzándose desde las mismas políticas.

## Migración

Ninguna (no hay cambios de base de datos).

## Tests

Igual que 22.1; las lecturas de corridas (`billing/run`) se prueban con la corrida en curso (fuera de transacción de test).

Tests que dependen de la transacción del caso de uso: antes de cambiar, `git grep -l '@Transactional' backend/src/test` en los paquetes de la fase (hay 71 archivos de test con `@Transactional` en el repo): un test con `@Transactional` envuelve al caso de uso y esconde la falta de transacción; los tests de rollback de esta fase se escriben SIN `@Transactional` de test.

## Verificación

- [ ] Compilar y correr los tests del módulo tocado y `ArchitectureTest` (R10 pierde 25 líneas).
- [ ] CI local completa antes de abrir el PR (regla del repo).
- [ ] Test de rollback verde sin `@Transactional` de test.
- [ ] Ningún `@Transactional` queda en las clases de la lista.
- [ ] Una sola migración Flyway: no aplica.

## Casos de uso de la fase (19)

| Caso de uso | Subdominio | Tipo | Esc. directas | Colab. de escritura | readOnly | Señales |
|---|---|---|---|---|---|---|
| `ListCreditNotesOfStudentService` | billing/note | a | 0 | — | 1/1 | — |
| `ListCreditNotesOfStudentWithAuthorshipService` | billing/note | a | 0 | — | 1/1 | — |
| `PreviewInvoiceCancellationService` | billing/note | a | 0 | — | 1/1 | — |
| `DescribeStudentCreditBalanceService` | billing/payment | a | 0 | — | 2/2 | — |
| `PreviewCashPaymentService` | billing/payment | a | 0 | — | 1/1 | — |
| `PreviewPaymentReversalService` | billing/payment | a | 0 | — | 3/3 | — |
| `PreviewRefundService` | billing/payment | a | 0 | — | 4/4 | — |
| `ListPriceVersionHistoryService` | billing/pricing | a | 0 | — | 1/1 | — |
| `ListPricesService` | billing/pricing | a | 0 | — | 1/1 | — |
| `ValidatePriceChangeService` | billing/pricing | a | 0 | — | 1/1 | — |
| `BillingRunAlertQueryService` | billing/run | a | 0 | — | 1/1 | @Transactional de clase |
| `BillingRunQueryService` | billing/run | a | 0 | — | 1/1 | @Transactional de clase |
| `MonthlyInvoiceRunQueryService` | billing/run | a | 0 | — | 1/1 | @Transactional de clase |
| `GetFinancialDashboardService` | billing | a | 0 | — | 1/1 | — |
| `ListDebtorsService` | billing | a | 0 | — | 1/1 | lazy? nav=2 |
| `GetOwnCourseEnrollmentBillingStatusService` | billing | a | 0 | — | 1/1 | — |
| `GetOwnProgramEnrollmentBillingStatusService` | billing | a | 0 | — | 1/1 | — |
| `GetStudentBillingOverviewService` | billing | a | 0 | — | 1/1 | — |
| `ListSimulatedEmailsService` | notification/delivery | a | 0 | — | 1/1 | — |

La clasificación es heurística (ver [[Inventario de casos de uso transaccionales]]): antes de implementar, el agente confirma cada caso leyendo el código y reclasifica si hace falta, anotando el cambio en el PR.
