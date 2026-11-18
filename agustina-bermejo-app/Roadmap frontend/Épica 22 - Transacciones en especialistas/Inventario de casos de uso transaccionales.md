---
proyecto: agustina-bermejo-app
tipo: inventario
estado: medido el 30-oct-2026 sobre origin/develop d91864b5 y el almacén de #399
---

# Inventario de casos de uso transaccionales

Entrada de [[Épica 22 - Transacciones en especialistas]]. Fuente: `git grep -l '@Transactional' origin/develop -- 'backend/src/main/java/**/usecase/**'` (131 archivos) y el almacén congelado de R10 en el PR #399 (`archunit-frozen/ae28e3d3-...`, 146 líneas).

## Qué está MEDIDO y qué está ESTIMADO

| Dato | Estado |
|---|---|
| 146 líneas de R10 = 133 clases: 131 casos de uso + `LocalSeedRunner` + `ProcessedEffectGuard` | **Medido** (conteo del almacén) |
| 8 clases con `@Transactional` de clase; el resto de método | **Medido** (almacén: "on the class") |
| Casos de uso con `@Transactional(readOnly = true)` en todas sus anotaciones | **Medido**: 46 |
| Casos de uso que inyectan `ApplicationEventPublisher` | **Medido**: 19 archivos de usecase usan el publicador (18 están entre los 131 transaccionales) |
| Casos de uso que llaman a un método de repositorio con `@Lock` | **Medido**: 1 (`UpdateYearBillingConfigurationService`); los demás locks viven detrás de colaboradores MANDATORY |
| Casos de uso con `rollbackFor`/`noRollbackFor` | **Medido**: 3 |
| Casos de uso con colaborador `Propagation.MANDATORY` | **Medido**: 2 (los `CreateAdHocInvoice...`) |
| Separación (a) lectura / (b) una escritura / (c) varias escrituras | **Estimado por heurística**: se cuentan llamadas `repo.save/delete/...` directas y llamadas a colaboradores con verbo de escritura (create, update, record, cancel...). Un colaborador "de escritura" puede ser de solo lectura y un `save` puede ser el mismo registro dos veces |
| (d) lazy loading | **Estimado**: cadenas `.getX().getY()` dentro del caso de uso (9 candidatos fuera de (e)). No medido con sesión cerrada; se verifica en cada fase probando fuera de transacción |

## Conteos por tipo (131 casos de uso + 2 clases)

| Tipo | Clases | Líneas R10 | Medido/Estimado |
|---|---|---|---|
| (a) solo lectura | 47 | 57 | Estimado (46 de 47 en (a) son readOnly medido) |
| (b) una escritura | 30 | 31 | Estimado |
| (c) varias escrituras atómicas | 32 | 32 | Estimado |
| (e) publican eventos | 18 | 18 | Medido |
| (e) lock o MANDATORY | 3 | 5 | Medido |
| (f) reglas de rollback | 3 | 3 | Medido |
| **Total** | 133 | 146 | Medido |

Categoría (d) lazy loading: 9 candidatos (superpuestos con a/b/c): `ApproveCycleService`, `CreateAcademicOfferingCycleService`, `RequestAttendanceChangeService`, `ListDebtorsService`, `SelectPaymentPlanForCourseService`, `SelectPaymentPlanForProgramService`, `RequestDirectorApprovalService`, `RequestProgramEnrollmentApplicationService`, `VerifyEmailService`

## Por módulo y subdominio

| Subdominio | a | b | c | e | f | Total |
|---|---|---|---|---|---|---|
| academicstructure | 5 | 10 | 5 | 0 | 0 | 20 |
| announcement | 5 | 0 | 2 | 1 | 0 | 8 |
| attendance | 0 | 3 | 2 | 6 | 0 | 11 |
| billing | 5 | 3 | 6 | 4 | 1 | 19 |
| billing/annualupfront | 1 | 0 | 0 | 0 | 0 | 1 |
| billing/collections | 2 | 0 | 0 | 0 | 0 | 2 |
| billing/configuration | 1 | 0 | 0 | 0 | 0 | 1 |
| billing/discount | 9 | 2 | 0 | 0 | 0 | 11 |
| billing/note | 3 | 0 | 0 | 0 | 0 | 3 |
| billing/payment | 4 | 0 | 0 | 0 | 0 | 4 |
| billing/pricing | 3 | 0 | 0 | 0 | 0 | 3 |
| billing/run | 3 | 0 | 0 | 0 | 0 | 3 |
| enrollment | 5 | 3 | 2 | 3 | 0 | 13 |
| evaluation | 0 | 1 | 0 | 3 | 0 | 4 |
| graduation | 0 | 1 | 1 | 2 | 0 | 4 |
| identity | 0 | 6 | 13 | 2 | 2 | 23 |
| notification/delivery | 1 | 0 | 0 | 0 | 0 | 1 |
| other | 0 | 1 | 1 | 0 | 0 | 2 |

## Hallazgos que cambian el plan

- **Los colaboradores `MANDATORY` dependen de que alguien abra la transacción.** Hay 21 especialistas con `Propagation.MANDATORY` (billing: `CashPaymentPlanner`, `InvoiceIssuingService`, `DiscountConsumptionService`, etc.; enrollment, academicstructure). Hoy la abre el caso de uso. Si se retira la anotación sin un compositor, fallan en ejecución con `IllegalTransactionStateException`.
- **Eventos síncronos.** 0 usos de `@TransactionalEventListener`, 22 de `@EventListener`: los oyentes corren dentro de la transacción del publicador. Mover la transacción sin mover la publicación cambia el comportamiento.
- **Reglas de rollback.** `LoginService` y `VerifyResetCodeService` usan `noRollbackFor` (persisten el intento fallido aunque se lance la excepción); no se pueden resolver con un simple 'sacar la anotación'.
- **Tests.** 71 archivos de test usan `@Transactional`; 164 usan `@SpringBootTest` o `@DataJpaTest`. Un test con transacción de test oculta la ausencia de transacción real.
- **Open-in-view.** `spring.jpa.open-in-view` no figura en `backend/src/main/resources`: rige el valor por defecto (activo). Eso tapa los `LazyInitializationException` en controllers y hay que verificarlo antes de la 22.1 (tarea de la 22.0).

## Listado completo (133 clases)

Todas las clases, con el tipo estimado, están en las notas de cada fase. Índice: [[Fase 22.1 - Lecturas de academicstructure, announcement y enrollment|22.1]], [[Fase 22.2 - Lecturas de billing: descuentos, pago anual, cobranza y configuración|22.2]], [[Fase 22.3 - Lecturas de billing: notas, pagos, precios, corridas y notification|22.3]], [[Fase 22.4 - Una escritura en academicstructure|22.4]], [[Fase 22.5 - Una escritura en identity, enrollment, graduation y evaluation|22.5]], [[Fase 22.6 - Una escritura en attendance y billing|22.6]], [[Fase 22.7 - Varias escrituras atómicas en identity: autenticación y registro|22.7]], [[Fase 22.8 - Varias escrituras atómicas en identity: perfil y personal|22.8]], [[Fase 22.9 - Varias escrituras atómicas en academicstructure, announcement, attendance, enrollment y graduation|22.9]], [[Fase 22.10 - Varias escrituras atómicas en billing|22.10]], [[Fase 22.11 - Eventos síncronos: attendance, announcement y evaluation|22.11]], [[Fase 22.12 - Eventos síncronos: enrollment, graduation e identity|22.12]], [[Fase 22.13 - Locks, colaboradores MANDATORY y reglas de rollback (billing e identity)|22.13]], [[Fase 22.14 - Cierre: clases fuera de casos de uso, descongelar R10 y actualizar el ADR|22.14]].
