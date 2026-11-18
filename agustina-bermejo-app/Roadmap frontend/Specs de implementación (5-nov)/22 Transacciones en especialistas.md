---
proyecto: agustina-bermejo-app
tipo: spec de implementación
epica: 22
estado: lista para implementar (4-nov-2026); 22.0 y 22.1 ya mergeadas
---

# 22 Transacciones en especialistas — spec de implementación

Entradas: [[Épica 22 - Transacciones en especialistas]], [[Plan de implementación - Transacciones en especialistas]], [[Inventario de casos de uso transaccionales]], `docs/adr/0002-patron-de-modulos.md` (D4), `docs/context/backend.md` sección "Transacciones: del caso de uso al compositor". Decisiones E22-1 a E22-9 vigentes (compositor por caso de uso, compuerta por módulo, Reader solo si hace falta, billing con compuerta por PR abierto).

## 0. Estado medido el 4-nov-2026 (HEAD `7711e138`, = origin/develop)

| Dato | Valor | Cómo se midió |
|---|---|---|
| Almacén R10 | `backend/src/test/resources/archunit-frozen/ae28e3d3-02a9-49b9-a732-c16c7e2d02e1`, **123 líneas** | `wc -l`; `bash scripts/r10-progress` -> billing 58, identity 22, academicstructure 12, attendance 10, enrollment 8, graduation 4, evaluation 4, announcement 3, shared 1, notification 1 |
| Casos de uso con `@Transactional` | **111 archivos** + `shared/event/ProcessedEffectGuard` | `git grep -l '@Transactional' -- 'backend/src/main/java/**/usecase/**'` |
| 22.0 | Hecha (#428): `testsupport/AtomicityTestSupport` + `AtomicityTestSupportIT`, `scripts/r10-progress`, sección en `backend.md` | código |
| 22.1 | Hecha (#431): lectores `AcademicOfferingCycleReader`, `ClassroomAvailabilityReader`, `AnnouncementRecipientReader`, `EnrollmentFeeReader`; compositor `enrollment/service/ProgramEnrollmentApplicationRejection` | `git show a4db3485 --stat` |
| `open-in-view` | Sin definir, rige `true`; verificado por `AtomicityTestSupportIT.openInViewInterceptorIsRegisteredBecauseNoPropertyDisablesIt` | código |
| Regla | `QualityRules.java:52` `transactionsAreDeclaredOnlyInSpecialists`; `TRANSACTION_BOUNDARY_PACKAGES = {"..service..","..operation..","..repository..","..api.."}` (`QualityRules.java:23`); se congela en `QualityRulesTest.java:25` | código |
| `ArchUnit` store | `archunit.properties`: `allowStoreUpdates=false`, `refreeze=false`: ArchUnit NUNCA borra líneas solas; el implementador las borra a mano (así lo hizo 22.1) | `src/test/resources/archunit.properties` |

### Correcciones al plan viejo (el plan está desfasado respecto del código)

1. **`LocalSeedRunner` NO está en R10**: ya vive en `identity/service/LocalSeedRunner.java:20` (paquete `..service..`, permitido). Solo falta `ProcessedEffectGuard` (`shared/event/ProcessedEffectGuard.java`, `runEffectOnce` `@Transactional`). La 22.14 pasa a tener 1 clase.
2. **Ya no existen con `@Transactional`** (migrados por otras ramas): `ApproveSectionModificationService`, `RejectSectionModificationService`, `RequestSectionModificationService`, `RejectAttendanceJustificationService`, `RequestPasswordResetService` (delega en `PasswordResetCodeRequester`). No se tocan.
3. **Conteos reales por fase** (suman 111 + 1): 22.2=13, 22.3=19, 22.4=8, 22.5=11, 22.6=7, 22.7=6, 22.8=7, 22.9=11, 22.10=6, 22.11=10, 22.12=6, 22.13=7, 22.14=1.
4. **Trampa R2/R3 (no estaba en el plan)**: `ChangeOwnPasswordService`, `ResetPasswordService`, `WithdrawStaffService`, `WithdrawStudentService` llaman a `RevokeAllSessionsUseCase`; `CreateStaffService` llama a `RequestPasswordResetUseCase`; `WithdrawStudentWithEnrollmentGuardService` llama a `WithdrawStudentService` (caso de uso a caso de uso: R2 congelada). Un compositor en `service/` NO puede importar `usecase` (R3: violación nueva, no se congela). Solución en 22.7 y 22.8: extraer el especialista `SessionRevoker` y reutilizar `PasswordResetCodeRequester` (ya existe en `identity/service`).
5. **Árbol de trabajo de la raíz sucio**: `/Users/gabriel/Documentos No SYNC/proyectos/agustina-bermejo-app` está en la rama `refactor/cycle-identity-api` con `ApproveCycleService` y `CreateAcademicOfferingCycleService` modificados sin commitear. 22.4 y 22.9 (academicstructure) van DESPUÉS de que esa rama mergee o se descarte (compuerta).

## 1. Plantilla común (todas las fases la usan)

### 1.1 Reader (lecturas, tipo a)
```java
package com.red_escuela.backend.<module>.<sub>.service;

@Component
public class <Object>Reader {
    private final <Repo> repo;
    public <Object>Reader(<Repo> repo) { this.repo = repo; }

    @Transactional(readOnly = true)
    public <ResponseRecord> read<Object>(<Params>) { ... mapea a record/DTO adentro ... }
}
```
Regla E22-7: si el caso de uso hace UNA consulta con valores planos (sin `.getX().getY()` perezoso), solo se borra `@Transactional` y su `import`; sin Reader. Si hace 2+ consultas o navega relaciones, Reader que devuelve el DTO ya resuelto. El caso de uso queda `return reader.readX(...)`. Referencia real: `enrollment/service/EnrollmentFeeReader.java`.

### 1.2 Compositor (escrituras, tipos b, c, e, f)
```java
@Component
public class <Verb><Object>Transaction {
    private final <Deps> ...;
    public <Verb><Object>Transaction(<Deps>) { ... }

    @Transactional
    public <Result> <verb>(<Params>) { ...todos los pasos de escritura, en el orden original... }
}
```
Referencia real: `enrollment/service/ProgramEnrollmentApplicationRejection.java`. Reglas: clase concreta sin interfaz; bean distinto del caso de uso (nunca autoinvocación); parámetros = valores ya resueltos por el caso de uso (ids, records, `Person`), sin `usecase` en los imports; el caso de uso conserva `XxxUseCase`/`XxxService`, `@PreAuthorize` y validaciones; pierde `@Transactional` y su import. Nombre acción + objeto (nunca `process`/`apply`/`issue` solos). Cero comentarios.

### 1.3 Test de atomicidad (sin `@Transactional` de test)
Archivo: `backend/src/test/java/com/red_escuela/backend/<module>/service/<Compositor>IT.java`.
```java
@SpringBootTest
@ActiveProfiles("test")
class <Compositor>IT extends AbstractIntegrationTest {
    @Autowired JdbcTemplate jdbcTemplate;
    @MockitoSpyBean <SecondWriteCollaborator> secondWrite;
    @Autowired <UseCase> useCase;

    @Test
    void <useCase>RollsBackEveryWriteWhenSecondWriteFails() {
        AtomicityTestSupport support = AtomicityTestSupport.observing(jdbcTemplate, "<table1>", "<table2>");
        support.assertNothingPersistedWhenFailingAtStep(1, steps -> {
            doAnswer(call -> { steps.run(() -> { }); return call.callRealMethod(); }).when(secondWrite).<method>(any());
            useCase.<method>(<command>);
        });
    }
}
```
Arrange: datos con los helpers de fixtures del módulo (copiar de un IT vecino con `AbstractIntegrationTest`) ANTES del `assert...`, porque el soporte cuenta filas al entrar. Act: el caso de uso real. Assert: lo hace el soporte (conteos iguales + la falla inyectada fue alcanzada). `FailingStep.run` lanza `InjectedFailure` (package-private), por eso se inyecta vía `steps.run(...)` y no con `new`.
Verificación negativa obligatoria por compositor (una vez por PR): quitar `@Transactional` del compositor en local, ver el test ROJO ("the flow left partial writes"), volver a ponerlo.

### 1.4 Bajar el almacén (cada PR, a mano)
```bash
cd /Users/gabriel/Documentos\ No\ SYNC/proyectos/agustina-bermejo-app
STORE=backend/src/test/resources/archunit-frozen/ae28e3d3-02a9-49b9-a732-c16c7e2d02e1
bash scripts/r10-progress                       # antes
sed -i '' -E '/\.(ClassA|ClassB|ClassC)(\.| declares)/d' "$STORE"
bash scripts/r10-progress                       # después: tiene que bajar EXACTAMENTE lo esperado
git diff --stat -- "$STORE"                     # solo borrados, 0 líneas agregadas
```
Patrón de línea real: `…usecase.term.CreateTermService.create(…) declares @Transactional` y `…ListClassroomsService declares @Transactional on the class`. Una clase puede tener varias líneas (una por método): el `sed` las borra todas.

### 1.5 Comandos de verificación comunes
```bash
cd backend
./mvnw -q -Dtest='<Compositor>IT,<UseCase>*Test,QualityRulesTest,ArchitectureTest,ModularityTest' -Dsurefire.failIfNoSpecifiedTests=false test
echo "exit=$?"; ls -t target/surefire-reports/*.txt | head -5
cd .. && git grep -n '@Transactional' -- $(git diff --name-only | grep '/usecase/')   # debe no devolver nada
git grep -ln '@Transactional' -- 'backend/src/test/java/<paquetes de la fase>'          # auditar tests con tx de test
gh pr list --state open --json number,title,headRefName,files --jq '.[] | select(.files[]?.path | test("<module>/(usecase|service)/"))'
```
Antes del PR: `git fetch origin`, traer `origin/develop`, repetir; `cd backend && ./mvnw clean verify` (necesita Docker). Excepción vigente de `workflow.md` §3: alcanza con tests focalizados + ArchUnit/Modulith; la suite completa corre en GitHub. Aprobación explícita antes de cada commit y de cada push; PR `--base develop`; mensaje de commit en español; trailer `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`.

### 1.6 Trampas globales del repo
- `Modulith`/ArchUnit: el compositor va en `service/` del MISMO módulo; si necesita algo de otro módulo, solo su `api` (hacia abajo). No importar `usecase` (R3), ni `repository` de otro módulo (R9). `ModularityTest` no debe subir ningún conteo de `modulith-baseline/`.
- Tests con `@Transactional` de test (71 en el repo) esconden la falta de transacción: los de rollback no la llevan; `AtomicityTestSupport` lanza `AssertionError` si hay una activa.
- `open-in-view=true` tapa `LazyInitializationException` en HTTP: probar el lector/compositor desde el IT sin request.
- Contrato HTTP idéntico: correr `oasdiff` si existe cambio de firma de controller (no debe haberlo): `scripts/oasdiff-breaking.sh`.
- Propagaciones existentes NO se tocan (E22-4). Inventario real (`Propagation.`): MANDATORY en `identity/api/StudentFinder:30`, `enrollment/api/SectionEnrollmentFinder:40,45`, `academicstructure/api/CourseCatalogFinder:51`, `SectionFinder:64,69`, `billing/payment/service/{IdempotencyRecordService,RefundRequestRecorder,CashPaymentPlanner,RejectedCourseReceiptCancellation}`, `billing/discount/service/{AnnualUpfrontDiscountReservationService,DiscountConsumptionService}`, `billing/note/service/SystemAdmissionInvoiceCancellation`, `enrollment/service/Repository*Port`; REQUIRES_NEW en `BillingRunRecorder`, `InAppDeliveryChannel`, `EmailDeliveryChannel`, `ScheduledAnnouncementRowProcessor`; NOT_SUPPORTED en `NotificationDeliveryService`, `ConfiguredLectiveYearReader`.
- Test Testcontainers no corre sin Docker: si Docker no está, decirlo en el PR; no marcar como verde.
- Nunca `git stash` sin etiqueta; mirar `git worktree list` antes de empezar.

## 2. Grafo de paquetes (lanzamiento)

Todos requieren 22.0 y 22.1 (hechas). Una fase = un PR ≤100k tokens. No hay migraciones Flyway en ninguna (último número: **no aplica**). No hay filas de `authorization-matrix.csv` ni entradas de `error-catalog` (no cambian rutas, roles ni errores). No hay cambios de front.

| Fase | Casos | Líneas | Depende de (además de 22.0/22.1) | Compuerta de módulo | Tokens |
|---|---|---|---|---|---|
| 22.2 | 13 | 15 | ninguna | PRs abiertos sobre `billing/discount`, `annualupfront`, `collections`, `configuration` | ≤50k |
| 22.3 | 19 | 25 | ninguna (puede ir en paralelo con 22.2: archivos distintos) | `billing/note,payment,pricing,run,usecase`, `notification/delivery` | ≤55k |
| 22.4 | 8 | 8 | rama `refactor/cycle-identity-api` resuelta | `academicstructure/usecase/**` | ≤45k |
| 22.5 | 11 | 11 | ninguna | `identity`, `enrollment`, `graduation`, `evaluation` | ≤50k |
| 22.6 | 7 | 7 | 22.2 (descuentos) para `ClosePromotion`/`CreatePromotion` | `attendance`, `billing/discount`, `billing/usecase/paymentplan,paymentgateway` | ≤45k |
| 22.7 | 6 | 6 | 22.5 (mismo módulo identity: orden por riesgo) | `identity/usecase/auth` | ≤60k |
| 22.8 | 7 | 7 | 22.7 (`SessionRevoker` lo crea 22.7) | `identity/usecase/{person,staff,student}` | ≤60k |
| 22.9 | 11 | 11 | 22.4 | `academicstructure`, `announcement`, `attendance`, `enrollment`, `graduation` | ≤65k |
| 22.10 | 6 | 6 | 22.6 | `billing/usecase/{billingperiod,cohort,paymentgateway,paymentplan}`; motor v2 | ≤60k |
| 22.11 | 10 | 10 | 22.9 | `attendance`, `announcement`, `evaluation` | ≤60k |
| 22.12 | 6 | 6 | 22.5, 22.7 | `enrollment`, `graduation`, `identity/usecase/emailverification` | ≤55k |
| 22.13 | 7 | 9 | 22.10, 22.7 | `billing/usecase/{cohort,invoice}`, `identity/usecase/auth` | ≤65k |
| 22.14 | 1 | 1 | todas | `shared/event`, ~27 listeners | ≤40k |

Orden recomendado (pool de 2 agentes con Maven): {22.2, 22.5} -> {22.3, 22.4} -> {22.6, 22.7} -> {22.8, 22.9} -> {22.10, 22.11} -> {22.12, 22.13} -> 22.14. Total 111 clases = 13+19+8+11+7+6+7+11+6+10+6+7; más 22.14.

---

## FASE 22.2 — Lecturas de billing: descuentos, pago anual, cobranza, configuración

**(1) Objetivo.** Quitar `@Transactional(readOnly = true)` de 13 casos de uso de lectura de billing. Terminado = R10 baja 15 líneas (123 -> 108), contrato HTTP idéntico, los tests D-xxx del motor v2 siguen verdes. Sin cambios de dinero.
**(2) Prerrequisitos.** `gh pr list` sin PR abierto en las carpetas de la fase. Migración: no aplica.
**(3) Checklist.**
1. Crear rama: `git fetch origin && git checkout -b refactor/e22-2-billing-reads-discount origin/develop`.
2. Para CADA clase de la tabla, `Read` el archivo y contar consultas y navegación (`.getX().getY()`): si 1 consulta plana, acción A (solo borrar anotación); si no, acción R (Reader).

| Clase (en `backend/src/main/java/com/red_escuela/backend/billing/…`) | Acción esperada | Reader/ubicación si R |
|---|---|---|
| `annualupfront/usecase/QuoteAnnualUpfrontService` (2 anotaciones) | R | `annualupfront/service/AnnualUpfrontQuoteReader.readQuote(...)` |
| `collections/usecase/GetEnrollmentPaymentStandingService` (2) | R | `collections/service/EnrollmentPaymentStandingReader` |
| `collections/usecase/ListOverdueContactsService` | A | — |
| `configuration/usecase/ListConfigurationVersionHistoryService` | A | — |
| `discount/usecase/FindDiscountDefinitionService` | A | — |
| `discount/usecase/FindLostCohortPromotionBenefitsService` | A | — |
| `discount/usecase/ListActivePromotionsByLegacyContractService` | A | — |
| `discount/usecase/ListDiscountDefinitionsService` | A | — |
| `discount/usecase/ListMyStudentDiscountsService` | A | — |
| `discount/usecase/ListStudentDiscountsOfStudentService` | A | — |
| `discount/usecase/ListStudentDiscountsService` | A | — |
| `discount/usecase/PreviewStudentDiscountGrantService` | A | — |
| `discount/usecase/SearchStudentDiscountsService` | A | — |

3. Acción A: borrar `@Transactional(...)` (de método o de clase) y `import org.springframework.transaction.annotation.Transactional;`. Si el caso de uso arma el DTO desde entidades con relaciones perezosas, reclasificar a R y anotarlo en el PR.
4. Acción R: crear el Reader con la plantilla 1.1 en el `service/` del subdominio; mover la lógica de consulta/mapeo adentro; el caso de uso queda delegando.
5. Bajar el almacén (1.4) con las 13 clases.
6. Auditar tests: `git grep -ln '@Transactional' -- 'backend/src/test/java/com/red_escuela/backend/billing/discount' 'backend/src/test/java/com/red_escuela/backend/billing/collections' 'backend/src/test/java/com/red_escuela/backend/billing/annualupfront' 'backend/src/test/java/com/red_escuela/backend/billing/configuration'`. Los que dependan de la tx del caso de uso se ajustan; no se agregan `@Transactional` de test nuevos.
**(4) Tests.**
- `AnnualUpfrontQuoteReaderIT.readQuoteReturnsResolvedRecordOutsideAnyTransaction`: arrange cotización con datos de fixture; act llamar al Reader sin tx de test; assert campos del record sin `LazyInitializationException`.
- `EnrollmentPaymentStandingReaderIT.readStandingReturnsResolvedRecordOutsideAnyTransaction`: idem.
- Tests existentes de cada caso de uso (`*ServiceTest`/`*IT`) siguen verdes sin tocar asserts (si hay que tocarlos, es señal de cambio de comportamiento).
**(5) Comandos.** 1.5 con `-Dtest='*Discount*,*Collections*,*AnnualUpfront*,*ConfigurationVersion*,QualityRulesTest,ArchitectureTest,ModularityTest'`; `bash scripts/r10-progress` debe imprimir `total 108`.
**(6) Archivos que toca.** Los 13 `…Service.java`, 2 Readers nuevos, 2 ITs nuevos, el store `ae28e3d3-…`.
**(7) Trampas.** `PreviewStudentDiscountGrantService` consulta y calcula: si usa colaboradores `MANDATORY` (`DiscountConsumptionService:50`, `AnnualUpfrontDiscountReservationService:48,53,71`) NO es lectura pura: fallaría con `IllegalTransactionStateException` sin tx; verificar con `grep -n MANDATORY` sobre los colaboradores que llama y, si los usa, tratarlo como compositor de solo lectura (`@Transactional(readOnly = true)` en un Reader) en vez de acción A. Mismo cuidado con `QuoteAnnualUpfrontService`.

## FASE 22.3 — Lecturas de billing: notas, pagos, precios, corridas, dashboard, estado de inscripción y notification

**(1) Objetivo.** Quitar `@Transactional` de 19 lecturas. Terminado = R10 baja 25 líneas (108 -> 83), contrato idéntico.
**(2) Prerrequisitos.** Compuerta por carpeta. Migración: no aplica. Independiente de 22.2 (puede paralelizarse; ambas editan el mismo store: el segundo en mergear hace `git merge origin/develop` y resuelve borrando las líneas, sin agregar).
**(3) Checklist.**
1. Rama `refactor/e22-3-billing-reads-notes-payments`.
2. Mismo criterio A/R de la 22.2 para: `note/usecase/{ListCreditNotesOfStudentService, ListCreditNotesOfStudentWithAuthorshipService, PreviewInvoiceCancellationService}`, `payment/usecase/{DescribeStudentCreditBalanceService(2), PreviewCashPaymentService, PreviewPaymentReversalService(3), PreviewRefundService(4)}`, `pricing/usecase/{ListPriceVersionHistoryService, ListPricesService, ValidatePriceChangeService}`, `run/usecase/{BillingRunAlertQueryService, BillingRunQueryService, MonthlyInvoiceRunQueryService}` (las 3 con `@Transactional` de CLASE), `usecase/dashboard/{GetFinancialDashboardService, ListDebtorsService}`, `usecase/invoice/{GetOwnCourseEnrollmentBillingStatusService, GetOwnProgramEnrollmentBillingStatusService, GetStudentBillingOverviewService}` y `notification/delivery/usecase/ListSimulatedEmailsService`.
3. Reader obligatorio (R) esperado: `ListDebtorsService` (navegación, señal `nav=2`) -> `usecase/dashboard` usa `billing/service/DebtorsReader.listDebtors(...)`; `PreviewRefundService` y `PreviewPaymentReversalService` (3-4 consultas) -> `billing/payment/service/RefundPreviewReader` y `PaymentReversalPreviewReader`; `DescribeStudentCreditBalanceService` -> `CreditBalanceReader`. Los otros: leer y decidir.
4. Los 3 de `billing/run`: `@Transactional` de clase -> borrar la anotación de clase; verificar que ningún método llama a `BillingRunRecorder` (REQUIRES_NEW) esperando contexto.
5. Bajar el almacén (1.4) con las 19 clases. Líneas: 25 (los de clase y de varios métodos suman más de una).
**(4) Tests.** `DebtorsReaderIT.listDebtorsResolvesRelationsOutsideAnyTransaction`; `RefundPreviewReaderIT.previewRefundReturnsPlainRecordOutsideAnyTransaction`; `PaymentReversalPreviewReaderIT…` y `CreditBalanceReaderIT…` con el mismo patrón (arrange fixture, act sin tx, assert sin excepción perezosa y valores iguales al caso de uso previo). Tests existentes de corridas (`NightlyBillingRunnerIT` etc.) verdes.
**(5) Comandos.** 1.5 con `-Dtest='*Debtor*,*Refund*,*PaymentReversal*,*CreditBalance*,*BillingRun*,*MonthlyInvoiceRun*,*SimulatedEmail*,QualityRulesTest,ArchitectureTest,ModularityTest'`; `scripts/r10-progress` -> `total 83`.
**(6) Archivos.** 19 `…Service.java`, ~4-6 Readers, ITs, store.
**(7) Trampas.** `Preview*` que llaman a `CashPaymentPlanner` (MANDATORY, `billing/payment/service/CashPaymentPlanner.java:50,55`) o `RefundRequestRecorder` (`:64,75`): verificar con grep; si el método MANDATORY participa, el Reader necesita `@Transactional(readOnly = true)` y el test debe llamar al Reader, no al planner. `readOnly` no admite escrituras: si un preview persiste algo (idempotencia: `IdempotencyRecordService:37,55` MANDATORY), no es lectura -> reclasificar a la 22.10 y avisar en el PR.

## FASE 22.4 — Una escritura en academicstructure (ciclos y períodos)

**(1) Objetivo.** Mover la transacción de 8 casos de uso de una escritura a compositores. Terminado = R10 baja 8, tests de períodos/ciclo verdes, sin dos commits.
**(2) Prerrequisitos.** `refactor/cycle-identity-api` mergeada o descartada (`git -C <raíz> status` limpio en esos archivos); `gh pr list` sin PR sobre `academicstructure/usecase/**`/`service/**`. Migración: no aplica.
**(3) Checklist.** Rama `refactor/e22-4-academicstructure-single-write`. Por clase, compositor en `academicstructure/service/`:

| Caso de uso (`academicstructure/usecase/…`) | Compositor a crear | Método |
|---|---|---|
| `term/CreateTermService` (`create(CreateTermRequest)`, guardas `ActiveTermUniquenessGuard`, `HolidayYearGuard`, `termRepository.save`) | `TermCreation` | `Term create(CreateTermRequest request)` |
| `term/UpdateTermService` (`update(UpdateTermCommand)`) | `TermUpdate` | `Term update(UpdateTermCommand command)` |
| `term/ActivateTermService` | `TermActivation` | `Term activate(Long termId)` |
| `term/DeactivateTermService` | `TermDeactivation` | `Term deactivate(Long termId)` |
| `term/OpenTermEnrollmentService` | `TermEnrollmentOpening` | firma = la del caso de uso |
| `term/CloseTermEnrollmentService` | `TermEnrollmentClosing` | idem |
| `term/ClearTermEnrollmentOverrideService` | `TermEnrollmentOverrideClearing` | idem |
| `cycle/SubmitCycleForApprovalService` | `CycleSubmission` | idem |

1. Para cada uno: copiar el cuerpo del método (hoy `CreateTermService.java:~25-37` es el modelo) al compositor con `@Transactional`; el caso de uso inyecta el compositor y hace `return termCreation.create(request);`. Los colaboradores que ya eran beans de `service/` (`ActiveTermUniquenessGuard`, `HolidayYearGuard`) pasan al constructor del compositor, salen del caso de uso.
2. Borrar `@Transactional` + import en los 8 casos de uso.
3. Bajar el almacén con las 8 clases (`CreateTermService|UpdateTermService|ActivateTermService|DeactivateTermService|OpenTermEnrollmentService|CloseTermEnrollmentService|ClearTermEnrollmentOverrideService|SubmitCycleForApprovalService`).
**(4) Tests.** `TermCreationIT.createTermRollsBackWhenHolidayYearGuardFails`: arrange `@MockitoSpyBean HolidayYearGuard` que lanza en la llamada (usa `steps.run`), act `createTermUseCase.create(request)`, assert (soporte) `term` sin filas nuevas. Un test análogo por compositor con escritura en una tabla: `TermUpdateIT.updateTermLeavesTermUnchangedWhenGuardFails` (assert por consulta que `start_date` no cambió). Tests existentes de períodos intactos.
**(5) Comandos.** 1.5 con `-Dtest='*Term*,*Cycle*,TermCreationIT,QualityRulesTest,ArchitectureTest,ModularityTest'`.
**(6) Archivos.** 8 casos de uso, 8 compositores nuevos, ITs, store.
**(7) Trampas.** Las entidades modificadas por `term.reschedule(...)` son dirty checking: SIN transacción el cambio no se persiste (por eso el compositor es obligatorio incluso con 1 `save`). `HolidayYearGuard` lanza `D-L3-15` (bloqueo de períodos sin feriados, #534): el test no debe cambiar ese error.

## FASE 22.5 — Una escritura en identity, enrollment, graduation y evaluation

**(1) Objetivo.** 11 casos de uso a compositores/especialistas. Terminado = R10 baja 11 (acumulado 123 -> 112 antes de 22.2-22.4; verificar con `r10-progress` contra la cuenta de ese momento).
**(2) Prerrequisitos.** Compuerta `identity`, `enrollment`, `graduation`, `evaluation`. Migración: no aplica.
**(3) Checklist.** Rama `refactor/e22-5-single-write-identity-enrollment`. Compositores (en `service/` del módulo):

| Caso de uso | Compositor | Nota |
|---|---|---|
| `enrollment/usecase/directorapproval/ApproveDirectorApprovalRequestService` | `DirectorApprovalDecision` (`approve(...)`) | hoy delega en `decisionRecorder.record`; el compositor envuelve esa llamada |
| `enrollment/usecase/directorapproval/RejectDirectorApprovalRequestService` | mismo `DirectorApprovalDecision` (`reject(...)`) | un compositor con 2 métodos transaccionales, bean distinto del caso de uso |
| `enrollment/usecase/programenrollmentapplication/RequestProgramEnrollmentApplicationService` | `ProgramEnrollmentApplicationSubmission` | `lazy nav=2`: devolver ids/record, no entidad cruda |
| `evaluation/usecase/sectionevaluationconfig/SaveSectionEvaluationConfigDraftService` | `SectionEvaluationConfigDraftSaving` | |
| `graduation/usecase/graduationrequest/RequestGraduationService` | `GraduationRequestSubmission` | |
| `identity/usecase/auth/LogoutService` | `RefreshTokenRevocation` | |
| `identity/usecase/emailverification/VerifyEmailService` | `EmailVerificationConfirmation` | `lazy nav=2` |
| `identity/usecase/person/RevokeAllSessionsService` | `SessionRevoker` (en `identity/service`, método `void revokeAll(Person person)` con `@Transactional`) | LO REUTILIZAN 22.7 y 22.8; `RevokeAllSessionsService` delega en él |
| `identity/usecase/person/RevokeSessionByIdService` | `SessionRevoker.revokeById(...)` | misma clase |
| `identity/usecase/staff/ReactivateStaffService` | `StaffReactivation` | |
| `identity/usecase/student/WithdrawStudentWithEnrollmentGuardService` | **va a 22.8** (junto con `WithdrawStudentService`: llama a otro caso de uso) | no tocarlo acá; reclasificado |

Con la reclasificación, esta fase son **10 casos**; actualizar la tabla del §2 a 10 casos / líneas medidas con `grep -c` en el store antes de lanzar (y 22.8 pasa a 8).
1. `SessionRevoker` (esqueleto exacto):
```java
@Component
public class SessionRevoker {
    private final RefreshTokenRepository refreshTokenRepository;
    public SessionRevoker(RefreshTokenRepository refreshTokenRepository) { this.refreshTokenRepository = refreshTokenRepository; }

    @Transactional
    public void revokeAll(Person person) {
        List<RefreshToken> tokens = refreshTokenRepository.findByPerson(person);
        tokens.forEach(t -> t.setRevoked(true));
        refreshTokenRepository.saveAll(tokens);
    }
}
```
(El cuerpo es el de `identity/usecase/person/RevokeAllSessionsService.java` actual.) Como `@Transactional` por defecto es `REQUIRED`, al ser invocado desde otro compositor se une a su transacción.
2. Resto: patrón 1.2. 3. Borrar anotación en los casos de uso. 4. Bajar el almacén.
**(4) Tests.** `SessionRevokerIT.revokeAllMarksEveryRefreshTokenAsRevoked` (arrange 2 tokens, act, assert por consulta `revoked=true`); `DirectorApprovalDecisionIT.approveRollsBackWhenDecisionRecorderFails`; `EmailVerificationConfirmationIT.verifyEmailPersistsVerifiedFlagAndConsumesToken`; `GraduationRequestSubmissionIT.requestGraduationPersistsOneRequestRow`. Cada uno SIN `@Transactional` de test.
**(5) Comandos.** 1.5 con `-Dtest='*DirectorApproval*,*SessionRevoker*,*EmailVerification*,*Graduation*,*Logout*,*StaffReactivation*,*SectionEvaluationConfig*,QualityRulesTest,ArchitectureTest,ModularityTest'`.
**(6) Archivos.** 10 casos de uso, ~9 especialistas nuevos, ITs, store.
**(7) Trampas.** Compositor con dos métodos `@Transactional` en la misma clase: nunca llamar de uno a otro (autoinvocación). `VerifyEmailService` hoy depende de la transacción para el `lazy`: el compositor devuelve el resultado ya resuelto.

## FASE 22.6 — Una escritura en attendance y billing

**(1) Objetivo.** 7 casos de uso: `attendance` (2) y `billing` (5). Terminado = R10 baja 8 líneas (7 clases; `CreatePromotionByLegacyContractService` tiene 2 anotaciones).
**(2) Prerrequisitos.** 22.2 mergeada (para no pisar `billing/discount`); compuerta `attendance`, `billing/discount`, `billing/usecase/paymentplan`, `paymentgateway`.
**(3) Checklist.**

| Caso de uso | Compositor (en `service/` del subdominio) |
|---|---|
| `attendance/usecase/attendance/SubmitAttendanceProofService` | `attendance/service/AttendanceProofSubmission` |
| `attendance/usecase/attendancechangerequest/RequestAttendanceChangeService` (`nav=2`) | `attendance/service/AttendanceChangeRequestSubmission` |
| `billing/discount/usecase/ClosePromotionByLegacyContractService` | ya delega en `closer.closePromotionAndItsSiblings`: verificar si el `closer` ya es `@Transactional`; si sí, solo borrar anotación; si no, agregar `@Transactional` al `closer` (no cambiar propagación) |
| `billing/discount/usecase/CreatePromotionByLegacyContractService` (2 anotaciones) | idem con `operationRunner.runCreation` |
| `billing/usecase/paymentgateway/ProcessMpWebhookService` | compositor `billing/service/MercadoPagoWebhookRegistration` envolviendo `registrationPort.registerApprovedMercadoPagoPayment` |
| `billing/usecase/paymentplan/CreatePaymentPlanOptionForCourseService`, `…ForProgramService` | `billing/service/CoursePaymentPlanOptionCreation`, `ProgramPaymentPlanOptionCreation` |

1. Para cada colaborador que el caso de uso llama: `grep -n "Propagation" <colaborador>`; si es `MANDATORY` el compositor es obligatorio; si ya tiene `@Transactional` REQUIRED y es la única escritura, basta borrar la anotación del caso de uso (documentar en PR).
2. Compositores según 1.2; borrar anotaciones; bajar almacén.
**(4) Tests.** `MercadoPagoWebhookRegistrationIT.webhookRegistersApprovedPaymentExactlyOnceWhenReplayed` (arrange payload aprobado, act 2 veces, assert 1 fila de pago: idempotencia intacta); `AttendanceProofSubmissionIT.submitProofPersistsProofRow`; `AttendanceChangeRequestSubmissionIT…`; test negativo por MANDATORY: `PaymentRegistrationPortIT.registerWithoutTransactionFailsWithIllegalTransactionState` solo si el colaborador es MANDATORY. Insumo obligatorio: registro de decisiones D-xxx de billing (Obsidian) para el webhook.
**(5) Comandos.** 1.5 con `-Dtest='*Attendance*,*Promotion*,*MpWebhook*,*MercadoPagoWebhook*,*PaymentPlanOption*,QualityRulesTest,ArchitectureTest,ModularityTest'`.
**(6) Archivos.** 7 casos de uso, 3-6 especialistas, ITs, store.
**(7) Trampas.** `ProcessMpWebhookService`: el webhook puede reintentarse; la idempotencia vive en `IdempotencyRecordService` (MANDATORY, `:37,55`): el compositor debe abrir la tx ANTES de llamarlo. Dinero: no tocar cálculos.

## FASE 22.7 — Varias escrituras atómicas en identity: autenticación y registro

**(1) Objetivo.** 6 casos de uso `auth` con compositor. Terminado = R10 baja 6, y los 6 flujos fallan sin dejar filas a medias.
**(2) Prerrequisitos.** 22.5 mergeada (`SessionRevoker`). Compuerta `identity/usecase/auth`. Migración: no aplica.
**(3) Checklist.** Rama `refactor/e22-7-identity-auth-composers`. Tablas observadas: `person`, `refresh_token`, `email_verification_token`/(verificar nombre real con `\dt` o `@Table`), `login_attempt`.

| Caso de uso | Compositor (`identity/service/`) | Firma |
|---|---|---|
| `LoginWithGoogleService` | `GoogleLoginTransaction` | `AuthTokens login(GoogleIdentity identity)` (adaptar al tipo real del comando) |
| `RefreshTokenService` (`refresh(String rawRefreshToken)`) | `RefreshTokenRotation` | `AuthTokens rotate(String rawRefreshToken)`; cuerpo = `RefreshTokenService.java:25-38` incluyendo `revokeIfActive(hash) > 0` |
| `RegisterService` | `AccountRegistration` | `AuthTokens register(RegisterCommand command)`; envuelve `personFactory.createPersonWithCredentials` + `authTokenIssuer.issueTokens` |
| `RegisterWithGoogleService` | `GoogleAccountRegistration` | idem con `createPersonWithGoogle` |
| `ResetPasswordService` | `PasswordReset` | usa `SessionRevoker.revokeAll(person)` (NO `RevokeAllSessionsUseCase`) |
| `ChangeOwnPasswordService` (en `identity/usecase/person`) | `OwnPasswordChange` | idem `SessionRevoker` |

1. Cada compositor: constructor con las dependencias que hoy tiene el caso de uso para escribir; el caso de uso conserva la validación previa y el armado de la respuesta.
2. Reemplazar en los constructores `RevokeAllSessionsUseCase` por `SessionRevoker` dentro de los compositores; el caso de uso ya no lo inyecta.
3. Borrar anotaciones, bajar almacén.
**(4) Tests.** `AccountRegistrationIT.registerRollsBackPersonWhenTokenIssuingFails` (spy en `AuthTokenIssuer.issueTokens` con `steps.run`; tablas `person,refresh_token`); `GoogleAccountRegistrationIT.…`; `RefreshTokenRotationIT.rotateLeavesOldTokenActiveWhenIssuingNewTokenFails` (assert por consulta `revoked=false` del viejo); `PasswordResetIT.resetPasswordKeepsOldPasswordWhenRevokingSessionsFails`; `OwnPasswordChangeIT.changePasswordKeepsOldHashWhenRevokingSessionsFails`; `RefreshTokenRotationIT.concurrentRotationOfSameTokenSucceedsOnce` (2 hilos, `CountDownLatch`, 1 éxito + 1 `InvalidRefreshTokenException`).
**(5) Comandos.** 1.5 con `-Dtest='*Registration*,*RefreshToken*,*PasswordReset*,*OwnPasswordChange*,*GoogleLogin*,*Auth*IT,QualityRulesTest,ArchitectureTest,ModularityTest'`; además los features Karate de auth si corren local (`src/test/resources/karate/auth/`).
**(6) Archivos.** 6 casos de uso, 6 compositores, ITs, store.
**(7) Trampas.** `AuthTokenIssuer` escribe `refresh_token`: debe ejecutarse DENTRO del compositor (si queda afuera, se crea la persona y falla el token). `RefreshTokenService` usa `revokeIfActive` (UPDATE condicional): es el candado anti-replay; mantener el orden.

## FASE 22.8 — Varias escrituras atómicas en identity: perfil, personal y bajas

**(1) Objetivo.** 8 casos de uso (7 del plan + `WithdrawStudentWithEnrollmentGuardService`). Terminado = R10 baja 8; ningún compositor importa `usecase`.
**(2) Prerrequisitos.** 22.7 (usa `SessionRevoker` de 22.5). Compuerta `identity/usecase/{person,staff,student}`.
**(3) Checklist.**

| Caso de uso | Compositor (`identity/service/`) | Nota |
|---|---|---|
| `person/UpdateNotificationPreferencesService` | `NotificationPreferencesUpdate` | |
| `person/UpdateOwnProfileService` | `OwnProfileUpdate` | usa `ContactChangeRecorder` existente |
| `person/UploadAvatarService` | `AvatarUpload` | mantener `transactionBoundFileCleanup.deleteAfterCommit/deleteIfRolledBack` DENTRO del compositor (registran sincronización de tx) |
| `staff/CreateStaffService` (`create(CreateStaffRequest)`, `StaffUseCaseResult`) | `StaffCreation` | reemplazar `requestPasswordResetUseCase.requestReset(email)` por `PasswordResetCodeRequester.requestPasswordResetCode(email)` (el mismo que usa `RequestPasswordResetService`) |
| `staff/UpdateStaffService` | `StaffUpdate` | |
| `staff/WithdrawStaffService` | `StaffWithdrawal` | `SessionRevoker.revokeAll` |
| `student/WithdrawStudentService` + `student/WithdrawStudentWithEnrollmentGuardService` (`@Primary`) | `StudentWithdrawal` (un solo compositor) con `void withdraw(WithdrawStudentCommand command)`: `studentWithdrawalGuard.lockStudentAndRequireWithdrawable(command.studentId())`, luego el cuerpo de `WithdrawStudentService` (`:23-31`) con `SessionRevoker` | el wrapper `@Primary` deja de llamar a `WithdrawStudentService`: ambos casos de uso llaman al compositor; conservar el `@Primary` semántica (el que se inyecta por `WithdrawStudentUseCase` sigue aplicando la guarda) |

1. Compositores, 2. quitar anotaciones, 3. verificar con `git grep -n "usecase" backend/src/main/java/com/red_escuela/backend/identity/service` que no hay imports nuevos de `usecase`, 4. bajar almacén.
**(4) Tests.** `AvatarUploadIT.uploadAvatarDeletesNewFileWhenTransactionRollsBack` (spy sobre el segundo write; assert archivo borrado en `uploadsDirectory`); `StaffCreationIT.createStaffRollsBackPersonWhenPasswordResetRequestFails`; `StaffWithdrawalIT.withdrawStaffKeepsStaffActiveWhenRevokingSessionsFails`; `StudentWithdrawalIT.concurrentWithdrawalsOfSameStudentOneSucceeds` (2 hilos, el segundo recibe el error de dominio; la guarda toma lock); `StudentWithdrawalIT.withdrawFailsWhenStudentHasActiveEnrollment` (la guarda sigue activa); `NotificationPreferencesUpdateIT.updatePersistsPreferencesInOneRow`.
**(5) Comandos.** 1.5 con `-Dtest='*Avatar*,*Staff*,*StudentWithdrawal*,*OwnProfile*,*NotificationPreferences*,QualityRulesTest,ArchitectureTest,ModularityTest'`.
**(6) Archivos.** 8 casos de uso (2 de `student`), 7 compositores, ITs, store.
**(7) Trampas.** `WithdrawStudentWithEnrollmentGuardService` hoy es R2 (caso de uso -> caso de uso): al eliminar esa llamada la línea congelada de R2 desaparece; borrarla del almacén correspondiente (solo borrar) y declararlo en el PR. `CreateStaffService` hoy dispara un evento/email de reseteo: verificar que `PasswordResetCodeRequester` produce el mismo efecto (leerlo antes).

## FASE 22.9 — Varias escrituras atómicas: academicstructure, announcement, attendance, enrollment, graduation

**(1) Objetivo.** 11 compositores. Terminado = R10 baja 11.
**(2) Prerrequisitos.** 22.4 mergeada; compuerta 5 módulos.
**(3) Checklist.**

| Caso de uso | Compositor |
|---|---|
| `academicstructure/usecase/cycle/ApproveCycleService` (3 escrituras, `nav=2`) | `academicstructure/service/CycleApproval` |
| `…/CreateAcademicOfferingCycleService` | `AcademicOfferingCycleCreation` |
| `…/CreateCycleSectionService` (4 escrituras) | `CycleSectionCreation` |
| `…/RejectCycleService` | `CycleRejection` |
| `announcement/usecase/announcement/CreateAnnouncementService` (`dispatcher.publishNow`) | `announcement/service/AnnouncementCreation` |
| `…/DeleteAnnouncementService` (3 escrituras) | `AnnouncementDeletion` |
| `attendance/usecase/attendance/CancelCourseSectionClassSessionService` | `attendance/service/CourseSectionClassSessionCancellation` |
| `…/CancelProgramSectionClassSessionService` | `ProgramSectionClassSessionCancellation` |
| `enrollment/usecase/directorapproval/RequestDirectorApprovalService` | `enrollment/service/DirectorApprovalSubmission` |
| `enrollment/usecase/programenrollmentapplication/AddProgramEnrollmentApplicationDocumentService` | `ProgramEnrollmentApplicationDocumentAttachment` (mantiene `deleteAfterCommit/deleteIfRolledBack` dentro) |
| `graduation/usecase/graduationrequest/VerifyGraduationRequestDebtService` | `graduation/service/GraduationDebtVerification` |

Pasos: leer cada uno, 1.2, anotaciones fuera, almacén.
**(4) Tests.** `CycleApprovalIT.approveCycleRollsBackAllThreeWritesWhenSecondFails`; `CycleSectionCreationIT.createSectionRollsBackWhenFourthWriteFails` (assert por tablas de sección y asignaciones); `AnnouncementDeletionIT.deleteAnnouncementKeepsRowsWhenThirdWriteFails`; `AnnouncementCreationIT.createAnnouncementDoesNotDispatchWhenPersistingFails`; `ProgramEnrollmentApplicationDocumentAttachmentIT.attachDocumentDeletesStoredFileWhenRolledBack`; `CourseSectionClassSessionCancellationIT…`; una por compositor restante con el patrón 1.3.
**(5) Comandos.** 1.5 con `-Dtest='*Cycle*,*Announcement*,*ClassSession*,*DirectorApproval*,*ApplicationDocument*,*GraduationDebt*,QualityRulesTest,ArchitectureTest,ModularityTest'`.
**(6) Archivos.** 11 casos de uso, 11 compositores, ITs, store.
**(7) Trampas.** `ApproveCycleService` y `CreateAcademicOfferingCycleService` navegan relaciones: el compositor devuelve entidad solo si el controller no la recorre; si hoy el controller mapea la entidad, devolver un record resuelto o mapear dentro. `CreateAnnouncementService`: `dispatcher.publishNow` debe quedar dentro del compositor (si los oyentes de notificación corren fuera de tx pierden atomicidad). `ModularityTest`: `announcement -> academicstructure` solo por `api`.

## FASE 22.10 — Varias escrituras atómicas en billing

**(1) Objetivo.** 6 compositores. Terminado = R10 baja 6 y las cuentas de dinero cuadran tras un fallo a mitad.
**(2) Prerrequisitos.** 22.6; compuerta por PR abierto del motor v2 (`gh pr list` sobre `billing/**`); registro D-xxx leído.
**(3) Checklist.**

| Caso de uso | Compositor (`billing/service/` o subdominio) |
|---|---|
| `usecase/billingperiod/CreateBillingPeriodService` | `BillingPeriodCreation` |
| `usecase/cohort/CreateProgramCohortService` (`pipeline.runOperation`, `publisher.publishVersion`) | `ProgramCohortCreation` |
| `usecase/paymentgateway/UpdatePaymentGatewayConfigService` | `PaymentGatewayConfigUpdate` |
| `usecase/paymentgateway/UploadQrImageService` | `QrImageUpload` (cleanup `deleteAfterCommit/deleteIfRolledBack` adentro) |
| `usecase/paymentplan/SelectPaymentPlanForCourseService` (`nav=3`) | `CoursePaymentPlanSelection` |
| `usecase/paymentplan/SelectPaymentPlanForProgramService` (2 escrituras; `invoiceGenerationService.issueInvoicesForNewPaymentPlan`, `programEnrollmentBillingSetup.assignTemplateIfMissing`) | `ProgramPaymentPlanSelection` |

**(4) Tests.** `ProgramPaymentPlanSelectionIT.selectPlanRollsBackInvoicesWhenTemplateAssignmentFails` (tablas `invoice`, plan de pago; assert conteos + chequeo de consistencia de cuentas V2-11a-3); `QrImageUploadIT.uploadQrDeletesFileWhenConfigChangeRecordingFails`; `CoursePaymentPlanSelectionIT…`; `ProgramCohortCreationIT.createCohortRollsBackWhenPublishingVersionFails`; `PaymentGatewayConfigUpdateIT…`; `BillingPeriodCreationIT…`.
**(5) Comandos.** 1.5 con `-Dtest='*PaymentPlan*,*QrImage*,*ProgramCohort*,*PaymentGatewayConfig*,*BillingPeriod*,QualityRulesTest,ArchitectureTest,ModularityTest'` + el escenario de consistencia de cuentas existente.
**(6) Archivos.** 6 casos de uso, 6 compositores, ITs, store.
**(7) Trampas.** `pipeline.runOperation` abre su propia semántica (`BillingOperationPipeline`, `operation/`): no cambiar propagación; si devuelve "awaiting authorization" mantener el mismo manejo. Tablas de dinero: no reordenar escrituras.

## FASE 22.11 — Eventos síncronos: attendance, announcement, evaluation

**(1) Objetivo.** 10 compositores que publican el evento DENTRO de la transacción. Terminado = R10 baja 10; los oyentes siguen en la misma tx.
**(2) Prerrequisitos.** 22.9. Hecho: 0 `@TransactionalEventListener`, solo `@EventListener` síncronos (p. ej. `notification/AttendanceChangeRequestNotificationListener`, `SectionEvaluationConfigNotificationListener`, `AnnouncementEventsNotificationListener`, `evaluation/service/CourseworkConditionRecalculator`).
**(3) Checklist.**

| Caso de uso | Compositor |
|---|---|
| `announcement/usecase/announcement/UpdateAnnouncementService` | `AnnouncementUpdate` |
| `attendance/usecase/attendance/ApproveAttendanceJustificationService` | `AttendanceJustificationApproval` |
| `…/JustifyAttendanceService` | `AttendanceJustification` |
| `…/LoadCourseSectionAttendanceService` | `CourseSectionAttendanceLoading` |
| `…/LoadProgramSectionAttendanceService` | `ProgramSectionAttendanceLoading` |
| `attendance/usecase/attendancechangerequest/ApproveAttendanceChangeRequestService` | `AttendanceChangeRequestApproval` |
| `…/RejectAttendanceChangeRequestService` | `AttendanceChangeRequestRejection` |
| `evaluation/usecase/sectionevaluationconfig/ApproveSectionEvaluationConfigService` (`examBoardService.create`) | `SectionEvaluationConfigApproval` |
| `…/RejectSectionEvaluationConfigService` | `SectionEvaluationConfigRejection` |
| `…/SubmitSectionEvaluationConfigForApprovalService` | `SectionEvaluationConfigSubmission` |

1. El compositor inyecta `ApplicationEventPublisher` y publica DESPUÉS de la última escritura y dentro del método `@Transactional`; el caso de uso deja de inyectar el publicador.
2. Eventos con ids/valores planos (regla `domainEventsCarryNoEntities`); no cambiar clases de evento.
**(4) Tests.** Por compositor 2 tests: `<X>IT.<action>RollsBackWriteWhenListenerThrows` (`@MockitoSpyBean` del listener o `@TestConfiguration` con un `@EventListener` que lanza; assert tablas sin cambio) y `<X>IT.<action>PublishesNoEventWhenWriteFails` (spy del publicador `verify(never())` cuando falla la escritura con `steps.run`). Nombres: `ApproveSectionEvaluationConfig…` etc.
**(5) Comandos.** 1.5 con `-Dtest='*Attendance*,*SectionEvaluationConfig*,*AnnouncementUpdate*,*NotificationListener*,QualityRulesTest,ArchitectureTest,ModularityTest'`.
**(6) Archivos.** 10 casos de uso, 10 compositores, ITs, store.
**(7) Trampas.** Si el publicador queda en el caso de uso, el evento corre fuera de tx: `@EventListener` con escrituras (recalculador de condición, notificaciones in-app) se persisten en tx propia -> pérdida de atomicidad. `LoadCourseSectionAttendanceService` hace carga + evento: no mover lecturas largas a la tx.

## FASE 22.12 — Eventos síncronos: enrollment, graduation, identity

**(1) Objetivo.** 6 compositores. Terminado = R10 baja 6.
**(2) Prerrequisitos.** 22.5 y 22.7.
**(3) Checklist.**

| Caso de uso | Compositor |
|---|---|
| `enrollment/usecase/enrollmentfee/GrantEnrollmentFeeExemptionService` (`nav=3`) | `enrollment/service/EnrollmentFeeExemptionGrant` |
| `…/RevokeEnrollmentFeeExemptionService` | `EnrollmentFeeExemptionRevocation` |
| `enrollment/usecase/programenrollmentapplication/ApproveProgramEnrollmentApplicationService` (`personRoleGranter.grantStudentRoleIfMissing`, `programAdmissionInvoiceIssuer.issueAdmissionInvoice`, evento) | `ProgramEnrollmentApplicationApproval` |
| `graduation/usecase/graduationrequest/ApproveGraduationRequestService` (2 escrituras) | `graduation/service/GraduationRequestApproval` |
| `…/RejectGraduationRequestService` | `GraduationRequestRejection` |
| `identity/usecase/emailverification/SendEmailVerificationService` (2 escrituras + evento) | `identity/service/EmailVerificationDispatch` |

**(4) Tests.** `ProgramEnrollmentApplicationApprovalIT.approveRollsBackRoleAndInvoiceWhenListenerThrows`; `…ApproveKeepsApplicationPendingWhenInvoiceIssuingFails`; `EnrollmentFeeExemptionGrantIT.grantRollsBackExemptionWhenListenerThrows`; `GraduationRequestApprovalIT.approveRollsBackBothWritesWhenSecondFails`; `EmailVerificationDispatchIT.sendVerificationPublishesEventInsideTransaction` (el listener `IdentityEmailDispatcher`/`EnrollmentEventsNotificationListener` ve la tx activa: `TransactionSynchronizationManager.isActualTransactionActive()` true dentro del listener de prueba).
**(5) Comandos.** 1.5 con `-Dtest='*EnrollmentFeeExemption*,*ProgramEnrollmentApplication*,*GraduationRequest*,*EmailVerification*,QualityRulesTest,ArchitectureTest,ModularityTest'`.
**(6) Archivos.** 6 casos de uso, 6 compositores, ITs, store.
**(7) Trampas.** `ApproveProgramEnrollmentApplicationService` toca billing (`issueAdmissionInvoice`): línea de base `enrollment -> billing` NO debe subir; solo se mueve el código existente. El email real se manda por `IdentityEmailDispatcher` (async/ProcessedEffectGuard): no cambiar.

## FASE 22.13 — Locks, colaboradores MANDATORY y reglas de rollback

**(1) Objetivo.** 7 casos de uso / 9 líneas con semántica fina. Terminado = R10 baja 9; carrera concurrente verde; `noRollbackFor` preservado.
**(2) Prerrequisitos.** 22.10 y 22.7; compuerta billing + identity auth.
**(3) Checklist.**
1. `UpdateYearBillingConfigurationService` (`billing/usecase/cohort/…:~53-70`): crear `billing/service/YearBillingConfigurationUpdate`:
```java
@Component
public class YearBillingConfigurationUpdate {
    @Transactional(noRollbackFor = AuthorizationPendingException.class)
    public ProgramYearBillingTemplate update(Long templateId, YearBillingConfigurationRequest request) { ...cuerpo actual con findByIdForUpdate, overlay, pipeline.runOperation, publishEvent... }
}
```
El caso de uso conserva `@PreAuthorize("hasRole('DIRECTOR')")` y delega. El lock `findByIdForUpdate` y la escritura quedan en la MISMA tx.
2. `UpdateCohortEntryFeeDiscountService` (`rollbackFor/noRollbackFor`): `CohortEntryFeeDiscountUpdate` con la misma anotación copiada literal.
3. `CreateProgramYearBillingTemplateService` (evento): `ProgramYearBillingTemplateCreation`, publicación adentro.
4. `CreateAdHocInvoiceForCourseEnrollmentService` / `…ForProgramEnrollmentService`: compositores `AdHocCourseInvoiceCreation` / `AdHocProgramInvoiceCreation` con `@Transactional` y llamada a `invoiceIssuingService.issueInvoiceInCallerTransaction(...)` (MANDATORY, no se toca).
5. `LoginService` (`identity/usecase/auth`): compositor `LoginAttemptRecording`/`PasswordLogin` en `identity/service` con `@Transactional(noRollbackFor = InvalidCredentialsException.class)` y TODO el cuerpo (`LoginService.java:~39-71`: búsqueda, `recordAttempt`, `registerFailedAttempt`, `resetLockout`, `authTokenIssuer.issueTokens`); `@Value("${auth.lockout.max-attempts}")` y `duration-minutes` pasan al constructor del compositor. Firma: `AuthTokens login(LoginCommand command)`. El caso de uso solo delega.
6. `VerifyResetCodeService`: `ResetCodeVerification` con su `noRollbackFor` literal (ver anotación actual; copiar el atributo exacto).
**(4) Tests.**
- `YearBillingConfigurationUpdateIT.concurrentUpdatesOfSameTemplateSerializeOnRowLock`: 2 hilos + `CountDownLatch`; el segundo espera el lock y ve el estado del primero.
- `YearBillingConfigurationUpdateIT.authorizationPendingKeepsPersistedOperation` (noRollbackFor).
- `AdHocCourseInvoiceCreationIT.issueInvoiceInCallerTransactionFailsWithoutTransaction` (llamar directo a `InvoiceIssuingService` fuera de tx -> `IllegalTransactionStateException`) y `…createsInvoiceAndRollsBackOnLaterFailure`.
- `PasswordLoginIT.failedLoginPersistsAttemptAndIncrementsCounterEvenThoughInvalidCredentialsIsThrown` (assert por consulta `login_attempt` +1, `failed_login_attempts` +1) y `…lockoutAfterMaxAttemptsPersistsLockedUntil`, `…successfulLoginResetsCounterAndIssuesTokens`.
- `ResetCodeVerificationIT.wrongCodePersistsFailedAttemptDespiteException`.
**(5) Comandos.** 1.5 con `-Dtest='*YearBillingConfiguration*,*CohortEntryFeeDiscount*,*AdHoc*,*PasswordLogin*,*ResetCodeVerification*,*Login*IT,QualityRulesTest,ArchitectureTest,ModularityTest'` + features Karate `auth/login.feature` si hay entorno.
**(6) Archivos.** 7 casos de uso, 7 compositores, ITs, store.
**(7) Trampas.** Si el compositor de login lanza antes de grabar el intento, se pierde el contador de bloqueo (seguridad): el test de `noRollbackFor` es el bloqueo del PR. El lock debe pedirse con la tx ya abierta (`findByIdForUpdate` fuera de tx lanza `TransactionRequiredException`). Los `@Value` en el constructor del compositor requieren las mismas propiedades en perfiles de test.

## FASE 22.14 — Cierre: `ProcessedEffectGuard`, descongelar R10, actualizar docs

**(1) Objetivo.** R10 sin almacén y sin `freeze`. Terminado = `archunit-frozen/ae28e3d3-…` borrado, su línea de `stored.rules` borrada, `QualityRulesTest` sin `FreezingArchRule` para R10, ADR y docs actualizados.
**(2) Prerrequisitos.** 22.2-22.13 mergeadas; `bash scripts/r10-progress` imprime solo `shared 1` / `total 1`.
**(3) Checklist.**
1. `git mv backend/src/main/java/com/red_escuela/backend/shared/event/ProcessedEffectGuard.java backend/src/main/java/com/red_escuela/backend/shared/event/service/ProcessedEffectGuard.java` y cambiar el `package` a `com.red_escuela.backend.shared.event.service` (el paquete contiene `..service..`, queda permitido; decisión E22-9 A, sin tocar la regla).
2. Actualizar imports en los ~27 usuarios: `grep -rl "shared.event.ProcessedEffectGuard" backend/src | xargs sed -i '' 's/shared\.event\.ProcessedEffectGuard/shared.event.service.ProcessedEffectGuard/g'` (incluye `notification/*Listener`, `identity/service/IdentityEmailDispatcher`, `academicstructure/service/HolidaysMissingForNextYearReminderJob`, `billing/run/service/BillingRunAlertPublisher`, `billing/collections/service/*Listener`, tests); mover `ProcessedEffectGuardIntegrationTest` al paquete nuevo.
3. Borrar `backend/src/test/resources/archunit-frozen/ae28e3d3-02a9-49b9-a732-c16c7e2d02e1` y la línea de `stored.rules` que contiene `should not declare @Transactional on the class nor on its methods` (`sed 's/\\ / /g' stored.rules | grep -n` para ubicarla).
4. `QualityRulesTest.java:25`: `QualityRules.transactionsAreDeclaredOnlyInSpecialists().check(MAIN_CLASSES);` (sin `FreezingArchRule.freeze`).
5. Docs: `docs/adr/0002-patron-de-modulos.md` nota "R10 descongelada (fecha)"; `docs/context/modules.md` sección `@Transactional` y lista de reglas (R10 estricta, ya no "~100 existentes"); `docs/context/backend.md` línea "Progreso de R10" (script devuelve 0); Obsidian: épica 22 estado.
**(4) Tests.** `QualityRulesTest.transactionsAreDeclaredOnlyInSpecialists` verde sobre `MAIN_CLASSES` sin almacén; `QualityRulesTest.transactionRuleDetectsATransactionalControllerAndAllowsAService` (existente, intacto); `ProcessedEffectGuardIntegrationTest` verde en su nuevo paquete.
**(5) Comandos.** `cd backend && ./mvnw -q -Dtest='QualityRulesTest,ArchitectureTest,ModularityTest,ProcessedEffectGuardIntegrationTest,*NotificationListener*' test; echo exit=$?; git grep -n "shared.event.ProcessedEffectGuard"` (vacío) `; bash scripts/r10-progress` (debe decir "already unfrozen" / total 0). Luego `./mvnw clean verify`.
**(6) Archivos.** `ProcessedEffectGuard` (mover), ~27 imports, test movido, `QualityRulesTest.java`, `stored.rules`, store borrado, 3 docs.
**(7) Trampas.** `ArchitectureTest`/`ModularityTest` pueden listar `shared.event` en `package-info`/`@NamedInterface`: verificar que el paquete nuevo no rompa la exposición (ejecutar `ModularityTest`; si falla por "non-exposed type", agregar `@NamedInterface` al `package-info` del paquete nuevo). Si algún PR de otra épica agregó un listener que importa el viejo paquete, el PR de cierre rebasa y reemplaza. Verificar que ninguna fase dejó entradas sobrantes en el almacén (`sed` de más): el almacén debe ser exactamente `shared 1` antes de borrarlo.

---

## 3. Riesgos de consistencia y mitigación explícita

| Riesgo | Mitigación en esta spec |
|---|---|
| Dos commits (cadena de especialistas con tx separadas) | Todo caso (c/e/f) tiene compositor único + test `…RollsBack…` con falla inyectada en el segundo paso (§1.3) y verificación negativa (quitar `@Transactional` -> rojo) |
| Autoinvocación del proxy | Compositor siempre bean aparte; en compositores con 2 métodos (`DirectorApprovalDecision`, `SessionRevoker`) prohibido llamar de uno a otro |
| Lazy loading sin tx | Readers devuelven records; ITs sin tx de test; `open-in-view=true` documentado y no usado como apoyo |
| MANDATORY sin tx | Compositor abre la tx; test `IllegalTransactionStateException` sin compositor (22.13); grep de `Propagation.MANDATORY` por fase |
| Eventos síncronos fuera de tx | Publicación dentro del compositor (22.11, 22.12); test de listener lanzando excepción |
| `noRollbackFor`/`rollbackFor` perdidos | Copia literal de la anotación al compositor + test que lo demuestra (login, verify-reset-code, billing) |
| Lock fuera de tx | `findByIdForUpdate` dentro del compositor; carrera de 2 hilos |
| Violación nueva R2/R3/R9 | Compositores no importan `usecase`; `SessionRevoker`/`PasswordResetCodeRequester` reemplazan llamadas a casos de uso; `ArchitectureTest` + `ModularityTest` en cada PR |
| Almacén que gana líneas | Solo `sed` de borrado; `git diff` del store con 0 líneas `+`; `r10-progress` contra el número esperado |
| Plan desfasado del código | §0 con conteos reales; cada fase re-lista con `grep -c` del store antes de empezar |
| Solapamiento con otras ramas | Compuerta `gh pr list` + estado de la raíz (`refactor/cycle-identity-api`) |

## 4. Preguntas abiertas (con recomendación)

1. **`WithdrawStudentWithEnrollmentGuardService` a 22.8 (en vez de 22.5).** Recomendación: sí, porque necesita eliminar su llamada a otro caso de uso. Efecto: 22.5=10, 22.8=8 (ajustar tabla §2).
2. **Mover `ProcessedEffectGuard` a `shared.event.service` o agregar `..event..` a `TRANSACTION_BOUNDARY_PACKAGES`.** Recomendación: mover (E22-9 A, "cero sin excepciones"); costo: ~27 imports mecánicos.
3. **Un compositor con 2 métodos (`DirectorApprovalDecision`, `SessionRevoker`) vs. uno por caso de uso (E22-5).** Recomendación: aceptar 2 métodos solo cuando son hermanos exactos (aprobar/rechazar, revocar todas/una) y no se llaman entre sí; el resto, uno por caso.
4. **Los Readers para casos de uso con 2+ consultas planas** (E22-7). Recomendación: solo si hay navegación perezosa; confirmado en 22.1 con tres casos sin Reader.
5. **Tests Testcontainers locales**: si no hay Docker en la máquina del agente, ¿se acepta CI de GitHub como única verificación? Recomendación: sí (excepción vigente de `workflow.md` §3), declarándolo en el PR.
