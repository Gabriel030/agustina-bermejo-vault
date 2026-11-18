---
proyecto: agustina-bermejo-app
tipo: Definition of Ready (solo lectura)
fecha: 2026-11-06
base: origin/develop @ cd7bd63e (incluye #549 personas P1 = V182, #554, #555 modularización P3)
---

# Readiness de paquetes (6-nov)

Contrastado con `git fetch` + `git show/grep origin/develop`. No se corrió Maven. Última migración en develop: **V182** (`V182__student_lifecycle.sql`); V180 y V181 ya están tomadas (feriados, mesas). **Todas las specs que dicen V180/V181 deben renumerar a V183 en adelante.** PRs abiertos hoy: #556 (campana), #552 (inicio), #117 (Prometheus): ninguno toca estos paquetes.

## Tabla resumen

| # | Paquete | ¿Ya en develop? | Veredicto | Maven | Tokens | Archivos que chocan |
|---|---|---|---|---|---|---|
| 1a | 28-B P4a (menores, tutor, datos del alta) | No | LISTO CON AJUSTES | Sí | ~60k | `ProspectService`, `StudentOnboarding`, `ConfirmProspectRequest`, `ConfirmedProspect`, `Student`, `StudentRecordResponse` |
| 1b | 28-B P4b (Director en alta, `by-staff`, `GET /prospects`) | No | LISTO CON AJUSTES (tras P4a) | Sí | ~60k | `ProspectController`, `ProspectService`, `RequestRateLimitFilter`, `StudentFinder`, matriz CSV |
| 2 | 23-21 Certificados P3 | No | BLOQUEADO (falta P2) | Sí | ~100k (+100k de P2) | `graduation/certificate/regular/**`, `billing/api`, migración |
| 3 | 24-B Resiliencia A | No | LISTO | Sí | ~55k | `billing/infrastructure`, `CreateMpPreferenceService`, `GoogleIdTokenService`, `SecurityConfig:70`, `application.properties` |
| 4a | 25-A P0 (medición) | No | LISTO | No (JVM local para medir) | ~40k | `perf/**`, `load/**`, `application-perf.properties` |
| 4b | 25-A P1 (`debtors`) | No | LISTO CON AJUSTES (+ OK de Gabriel, + P0) | Sí | ~85k | `InvoiceViewLoader`, `ListDebtors*`, `FinancialDashboardController`, repos de inscripción, front dashboard |
| 5a | 18 P4 (announcement sin instructor) | No | LISTO CON AJUSTES | Sí | ~55k | `announcement/usecase/**`, `SectionMembership`, nuevo en `academicstructure/api` |
| 5b | 18 P5 (`ProspectService` sin casos de uso) | No | LISTO CON AJUSTES | Sí | ~40k | `ProspectService`, `identity/api` (nuevo), `SendEmailVerificationService` |
| 6 | Épica 22 fase 22.2 | No (13 clases siguen con `@Transactional`) | LISTO CON AJUSTES | Sí | ~40k | 13 casos de uso de billing, store `ae28e3d3` |
| 7 | 28-C P1 (modalidad) | No | LISTO CON AJUSTES | Sí | ~80k | `SectionScheduleSlot`, `ProposedSlot`, `AcademicOfferingCycle`, `CycleSectionResponse`, `ScheduleSlotRequest`, `SectionConflictChecker`, repo de franjas |
| 8 | E19-01 (`GET /platform/features`) | No | LISTO CON AJUSTES | Sí | ~50k | `platform/**`, matriz CSV, openapi |

## Detalle por paquete

### 1a. 28-B P4a
- **Hecho**: no. `ConfirmedProspect` y `ConfirmProspectRequest` no tienen fecha de nacimiento, tutor ni emergencia (`identity/api/ConfirmedProspect.java`, `enrollment/dto/ConfirmProspectRequest.java`). No existe `LegalAge`.
- **Supuestos que no se cumplen**: (1) la spec dice "Sin migración" porque P1 crearía las columnas de tutor/emergencia en V180. P1 salió como **V182 sin esas 6 columnas** (solo `person.birth_date`, `registered_at`, `registered_by_person_id`, `withdrawn_at`, tabla de historial; `Student.java` no tiene campos de tutor). **P4a necesita su propia migración (V183)** y los 6 campos en `Student`. (2) `Person.birthDate` ya existe (V182) y `StudentRecordResponse` ya trae `birthDate`: no duplicar. (3) El test se llama `StudentOnboardingTest` (no `StudentOnboardingConfirmProspectTest`); los `new ConfirmProspectRequest(`/`new ConfirmedProspect(` a actualizar están en `ProspectControllerTest` y `StudentOnboardingTest`. (4) `ApplicationTime.today()` existe (`shared/time/ApplicationTime.java:28`).
- **Prerrequisitos faltantes**: P1 hecho (#549). Ninguno más. Revisar seeds que confirmen alumnos (`birthDate @NotNull` los rompe).
- **Verdicto**: LISTO CON AJUSTES (agregar migración V183 al alcance).

### 1b. 28-B P4b
- **Hecho**: no. `ProspectController` solo autoriza PRECEPTOR/ADMINISTRATIVO (`ProspectController.java:45,54,61,67,74`), sin `by-staff` ni `GET /prospects`; `StudentFinder` no tiene `listProspects` (`identity/api/StudentFinder.java`). `NewProspect` ya trae `registeredByPersonId` (de P1).
- **Ajustes**: las filas de la matriz están en `authorization-matrix.csv:322-327` (la spec cita 321-324). `RequestRateLimitFilter` tiene dos constructores (`:43` y `:61`) y `RequestRateLimitFilterTest:21` construye uno: actualizar ambos. No necesita migración.
- **Prerrequisitos**: P4a mergeado (comparten `ProspectService`; P4b borra el `instanceof AnonymousAuthenticationToken` de `createProspect`).
- **Verdicto**: LISTO CON AJUSTES, solo después de P4a y de 18-P5.

### 2. Certificados P3 (23-21)
- **Hecho**: no. P1 sí está (`graduation/certificate/regular/service/RegularityEvaluator.java`, `usecase/CheckRegularityService.java`, `RegularCertificateController`). **P2 (motor) no existe**: no hay `graduation/certificate/engine`, ni `CertificateCode`, ni ZXing en el `pom.xml`.
- **Supuestos que no se cumplen**: migraciones V180/V181 de la spec (P2/P3) están tomadas; P3 sería V183+ y P2 la anterior. `OverdueDebtProbe` y los puertos de `billing.api` tampoco existen (los crea P3).
- **Prerrequisito faltante**: P2 (100k tokens, con migración). Sin P2 no hay almacén de PDF ni código/QR.
- **Verdicto**: BLOQUEADO hasta mergear P2. Billing está pausado (rama `FULL` inerte), eso no bloquea pero sí exige no tocar semántica de deuda.

### 3. 24-B Resiliencia A
- **Hecho**: no (`MercadoPagoCircuit`/`GoogleCircuit` no existen; `SecurityConfig.java:70` expone solo `X-Total-Count`; `GoogleIdTokenService.verify` convierte `IOException` en `InvalidGoogleTokenException`).
- **Supuestos**: todos se cumplen (existen `CircuitBreakerFactory`, `ExternalServiceException`, `SdkMercadoPagoPaymentFetcher`, `CreateMpPreferenceService`, `application.properties:190-193`).
- **Prerrequisitos**: ninguno. Sin migración. Regenerar `docs/api/error-catalog.md` (el `ErrorCatalogTest` lo exige).
- **Verdicto**: LISTO.

### 4a. 25-A P0
- **Hecho**: no. Existen `perf/measure.py`, `perf/load.py`, `perf/seed.sql`, `load/q15a.js`; faltan `budget.json`, `check_budget.py`, `application-perf.properties`, `docker-compose.perf.yml`, `read-hotspots.js`.
- **Prerrequisitos**: Docker; levantar el backend con perfil `perf` solo para medir (no es Maven de tests, pero consume memoria: contar como un slot pesado). Puerto 8461/5461, no pisar 5433 de demo.
- **Verdicto**: LISTO.

### 4b. 25-A P1
- **Hecho**: no. `InvoiceViewLoader.java:44,47` sigue con `findAllById`; el endpoint devuelve lista.
- **Supuestos que no se cumplen**: (1) **`shared/pagination/PageResponse` no existe** (solo `*PageResponse` por feature): crearlo. (2) El controller está en `FinancialDashboardController.java:36` (no 41-45). (3) El consumidor es `FinancialDashboardPage.jsx:156` con `useDebtors(sortBy)` posicional (no `CollectionsStockPanel`); `useFinancialDashboard.js:11`.
- **Prerrequisitos**: 25-A P0 mergeado; **OK explícito de Gabriel** (billing pausado, cambio de contrato; el cambio dispara front en CI).
- **Verdicto**: LISTO CON AJUSTES; no lanzar sin el OK.

### 5a. 18 P4
- **Hecho**: no. `CurrentInstructorIdFinder` no existe; siguen importando `CurrentInstructorService` los 7 casos de uso (`CreateAnnouncementService`, `DeleteAnnouncementService`, `ListAnnouncementRecipientsService`, `ListSectionAnnouncementsService`, `UpdateAnnouncementService`, `ListAudienceSegmentsService`, `PreviewAudienceService`).
- **Supuestos**: las ramas en curso ya no estorban: `refactor/cycle-identity-api` (f5d60a85) y O5a (48aa81c4) están dentro de develop. #555 (P3) ya movió el store `c9c4ecf1`; P4 toca `ffe8da79`. Medir el store antes de borrar líneas.
- **Prerrequisitos**: ninguno.
- **Verdicto**: LISTO CON AJUSTES (re-medir líneas del almacén).

### 5b. 18 P5
- **Hecho**: no. `ProspectService.java:3-4` importa `RequestPasswordResetUseCase` y `SendEmailVerificationUseCase`; `EmailVerificationSender` no existe; `PasswordResetCodeIssuer` sí (`identity/api`).
- **Choque**: toca el constructor de `ProspectService` igual que P4a/P4b. Hacerlo **primero** (es el más chico) o los otros dos rebasan sobre él.
- **Verdicto**: LISTO CON AJUSTES (solo orden).

### 6. Épica 22 fase 22.2
- **Hecho**: no. Las 13 clases siguen con `@Transactional` (verificado una por una). Store R10 `ae28e3d3-...` = 123 líneas.
- **Supuestos que no se cumplen**: `billing/collections/service/EnrollmentPaymentStandingReader` **ya existe** y `GetEnrollmentPaymentStandingService` ya delega en él: solo falta quitar las 2 anotaciones (acción A). Hay que crear un Reader, no dos (`AnnualUpfrontQuoteReader`). `PreviewStudentDiscountGrantService` delega en `StudentDiscountOperationRunner`: verificar `MANDATORY` en `DiscountConsumptionService:50`/`AnnualUpfrontDiscountReservationService:48,53,71` antes de borrar.
- **Prerrequisitos**: compuerta de billing: sin PRs abiertos sobre esas carpetas (verificado hoy: ninguno).
- **Verdicto**: LISTO CON AJUSTES.

### 7. 28-C P1 (modalidad)
- **Hecho**: no (`SlotDelivery` no existe; `SectionScheduleSlot.java` mantiene `classroom_id nullable=false`; `ScheduleSlotRequest.classroomId` sigue `@NotNull`; `AcademicOfferingCycle` sin `teachingMode`).
- **Supuestos**: el prerrequisito (rama `refactor/cycle-identity-api`) **se cumple**: está en develop. Las líneas citadas (`CreateAcademicOfferingCycleService:65,75`, `SectionModificationRequester:76`) coinciden. Falla el número de migración: V180 está tomada, usar **V183 o la siguiente libre**.
- **Prerrequisitos**: ninguno más. Backfill a `IN_PERSON` de carreras/cursos con `teaching_mode` null.
- **Verdicto**: LISTO CON AJUSTES (renumerar migración; coordinar el orden con P4a que también migra).

### 8. E19-01
- **Hecho**: no. `PlatformFeatureController` solo tiene `PUT /platform/features/{code}` (`:38`) y `.../preview` (`:33`).
- **Supuestos**: se cumplen casi todos. `/platform/**` ya exige PLATFORM_ADMIN (`SecurityConfig.java:97`). `identity/api/PersonNameFinder.findFullNamesByPersonId` **ya existe**: no hay que crear finder nuevo (paso 6). `FeatureCode` está en `platform/model`. Sin migración.
- **Ajustes de la auditoría P-L6-1**: L6A-09 pide que el historial filtre por `actorId`, `from`, `to` además de `code` y tamaño 25 (la spec solo filtra por `code`, tamaño 20): decidir antes. L6A-04: `If-Match` sigue opcional (`PlatformFeatureController.java:41` y `PlatformFeatureChanger.java:64`); decidir si se hace obligatorio en este paquete. L6A-05: el mensaje 409 debe incluir quién/cuándo (el cuerpo de error no admite campos extra).
- **Verdicto**: LISTO CON AJUSTES (dos decisiones menores de contrato).

## Orden recomendado para 2 backend en paralelo (sin colisión)

Dos carriles; los paquetes de cada carril son disjuntos de los del otro. El número de migración se asigna al abrir el PR (V183 la toma quien mergee primero; el siguiente V184).

| Ola | Carril A (identity / enrollment / prospectos) | Carril B (billing / platform / academicstructure) |
|---|---|---|
| 1 | 18 P5 (~40k) | 24-B A (~55k) |
| 2 | 28-B P4a (~60k, V183) | E19-01 (~50k) |
| 3 | 28-B P4b (~60k) | 22.2 (~40k) |
| 4 | 18 P4 (~55k) | 28-C P1 (~80k, V184) |
| 5 | (libre; fronts P5 de 28-B, sin Maven) | 25-A P1 (~85k, solo con OK de Gabriel y tras P0) |

Notas:
- 25-A P0 no usa Maven de tests: correrlo en cualquier hueco (necesita backend + Docker, cuenta como carga alta; mirar `uptime`).
- Certificados P3 queda fuera hasta que exista P2; P2 podría ocupar el carril A en la ola 4 en lugar de 18 P4 si se quiere avanzar la Épica 23.
- Choques residuales a resolver al rebasar: `authorization-matrix.csv` (P4b, E19-01), `contracts/openapi.json` (E19-01, 25-A P1, 28-C P1), `docs/api/error-catalog.md` (se regenera, no se edita a mano), stores de ArchUnit (P5, P4, 22.2: solo se borran líneas, conflicto trivial).
- 18 P5 antes que P4a/P4b: los tres tocan el constructor de `ProspectService`.

---

# Readiness 2 (6-nov tarde)

Base: `origin/develop` @ cad94f03 (#570). Contrastado con `git show/grep origin/develop`; no se corrió Maven. Última migración mergeada: **V182**; **V183 está tomada por el PR abierto #561** (certificados P2). Ningún paquete de esta tanda necesita migración **excepto SEC-3** (y SEC-8 si un hallazgo lo pide): esos van BLOQUEADOS por el congelamiento. Carga de la máquina al medir: 6.2.

## Tabla resumen

| Paquete | ¿Ya en develop? | Veredicto | Maven | Tokens | Choca con |
|---|---|---|---|---|---|
| SEC-2 auth (refresh reuse, timing, iss/jti) | No | LISTO CON AJUSTES (tras SEC-1) | Sí | ~60k | SEC-1 (`JwtService`), 18-P2 (mueve `AuthTokens`, toca `ResetPasswordService`), 22.5 (`LogoutService`), 22.7/22.13 |
| SEC-3 webhook MP | No | BLOQUEADO (migración) | Sí | ~60k | `billing/infrastructure`, `billing/payment`; PR #561 por número de V |
| SEC-4 LIKE, A6, A4 | No | LISTO CON AJUSTES (recortar alcance) | Sí | ~45k | 18-P2 y 22.5 (servicios de staff), 22.8 |
| SEC-5 ownership + ArchUnit | No | LISTO CON AJUSTES (tras SEC-4) | Sí (matrices lentas) | ~70k | cualquier PR que agregue endpoints (CSV de matriz) |
| SEC-6 CI/seguridad | No | LISTO CON AJUSTES | Mínimo (un IT) | ~50k | SEC-8 (`ci.yml`), `LocalSeedRunner` |
| SEC-7 pentest interno | No | NO LANZAR (necesita SEC-1..6) | Sí + Docker/ZAP | ~100k | todo el backend |
| SEC-8 remediación | No | NO LANZAR (necesita reporte SEC-7) | Según hallazgos | variable | `ci.yml` |
| 22.3 lecturas billing | No | LISTO CON AJUSTES | Sí | ~55k | store `ae28e3d3`; billing pausado |
| 22.4 escrituras academicstructure | No | LISTO | Sí | ~45k | store `ae28e3d3`, `academicstructure/usecase/**` |
| 22.5 escrituras identity/enrollment/graduation/evaluation | No | LISTO CON AJUSTES (ordenar con 18-P2) | Sí | ~50k | 18-P2 (`SessionRevoker`), 18-P7, SEC-2, SEC-4 |
| 18-P2 identity sin casos de uso cruzados | No | LISTO CON AJUSTES | Sí | ~70k | SEC-2, SEC-4, 22.5 |
| 18-P6 attendance | No (P4 finder sí existe) | LISTO CON AJUSTES | Sí | ~70k | ninguno de esta tanda (22.6/22.9/22.11 después) |
| 18-P7 evaluation/graduation/enrollment | No | LISTO CON AJUSTES (después de 22.5) | Sí | ~70k (partir en 7a/7b/7c si pasa) | 22.5 (`RequestProgramEnrollmentApplicationService`) |
| 24-B Resiliencia B (observabilidad) | No | LISTO CON AJUSTES | Sí | ~45k | `GlobalExceptionHandler`, `ScheduledJobFailureAspect` |
| 24-B Resiliencia C (front) | **SÍ, ya hecho** (commit 48b5adee) | DESCARTAR | No | 0 | - |

## Detalle y choques spec-vs-código

### SEC-2
- Premisa cierta: `RefreshTokenService.refresh` hoy filtra `!revoked` y usa `revokeIfActive` (`:33`); `revokeAllActiveOf` no existe; `JwtService` no tiene `iss`/`jti`; `LoginService.login` solo hace `matches` cuando la persona existe (`:62`).
- Choques: (1) `RefreshTokenService` hoy tiene `@Transactional` simple; la spec exige `noRollbackFor` (trampa correcta). (2) `findByTokenHash` ya existe (`:18`). (3) Logout, reset de contraseña y baja también revocan tokens: presentar un token cerrado por logout en otro dispositivo revoca TODAS las sesiones (la spec lo acepta; confirmar con Gabriel, es comportamiento visible). (4) El constructor de `JwtService` cambia: `JwtServiceTest` y todos los `new JwtService(` de tests hay que ajustarlos. (5) SEC-1 (en curso) también toca `JwtService`: lanzar después de que SEC-1 mergee. (6) `AuthTokens` se mueve de paquete en 18-P2 (14 archivos main importan `AuthTokens`, incluyen `LoginService` y `RefreshTokenService`): SEC-2 y 18-P2 no van en paralelo.
- Sin migración. ArchUnit: crear `DummyPasswordHash` en `identity/infrastructure` es válido; `ModulePatternRulesTest` a correr.

### SEC-3 (BLOQUEADO)
- Necesita migración (índice único). Choques: la columna se llama **`x_request_id varchar(200) not null`** (V169), no `request_id`; el índice parcial `where request_id is not null` de la spec no aplica: `create unique index ... on mp_webhook_received_event (x_request_id)`. Puede fallar si ya hay duplicados en bases con datos: la migración debe tolerar o limpiar duplicados (hoy todo es demo). El número no es V180/V181: será V184 o la siguiente libre tras #561.
- Existen 17 usos de `new MpWebhookSignatureVerifier(secret, bool)` en tests: conservar el constructor de 2 argumentos (la spec ya lo prevé). Recorder: `recordVerifiedEvent(xSignature, xRequestId, mpPaymentId, billingMode)`.

### SEC-4
- Choques: (1) La spec dice "~20 archivos sin revisar" con `like`: en main solo hay **2 archivos** con `.like(` (`PersonSpecifications`, `StudentSpecifications`, 7 llamadas) más 2 SQL nativos con patrón fijo (no vienen del usuario): alcance real, chico. (2) `HeldAccountLookup` está en `billing/run/operation`, el método `findHeldAmong(String table, ...)` es **privado** y solo recibe literales (`"invoice"`, `"late_fee_charge"`): no es explotable; el enum es higiene opcional (billing pausado; sugiero diferirlo y no tocar billing). El test de reflexión "ningún método público recibe String table" ya pasaría sin cambios. (3) **A4 ya está hecho en lo esencial**: `UpdateStaffService` delega en `EmailChangeRequester.requestStaffChange`, que publica `EmailChangeRequestedEvent` con `previousEmail` (`EmailChangeRequester:93-96`), consumido por `IdentityEmailDispatcher:61`. Falta verificar si el dispatcher avisa a la dirección anterior; si sí, descartar A4 y su test. (4) A6 es real: `NotificationService.markAsRead` lanza `NotificationNotFoundException` o `NotOwnNotificationException` (status distinto); `WithdrawStaffService` usa `PersonNotFoundException` para "no es staff" pero `requireCanAssign` para rol no asignable (otro status).
- Sin migración. Toca `WithdrawStaffService`/`ReactivateStaffService`: choca con 18-P2 y 22.5.

### SEC-5
- Choques: (1) `archunit-frozen` está en `backend/src/test/resources/archunit-frozen/` (nombres UUID + `stored.rules`), no se arma a mano: se genera corriendo la regla nueva con `allowStoreUpdate`; en CI va `=false`. (2) La columna `ownership` es la **10ª** del CSV (no la octava) y hoy hay **27** filas con ownership (no 26). (3) `OwnershipKind` es enum package-private en `com.red_escuela.backend.security`; el test nuevo debe vivir en ese paquete. (4) `strangerStatus` de `INVOICE`/`NOTIFICATION` sin verificar: la spec lo reconoce; depende del resultado de A6 (SEC-4).
- Cuidado: cualquier PR que agregue endpoints al CSV choca con este (conflicto de líneas). Hacerlo en una ventana corta.

### SEC-6
- Choques: (1) `LocalSeedRunner` está en `identity/service/` (no `config/`); el log de la contraseña es real (`:65-66`). (2) Swagger y api-docs ya están apagados por defecto (`application.properties:183-184`) y el actuator solo expone `health,info,metrics,prometheus` (`:143`): dos de los asserts del IT ya pasan; `heapdump`/`env` no están expuestos. (3) No hay que "agregar el IT a un archivo de shards": `test-shards.py` reparte solo las clases que no están en `timings.txt`. (4) Existen `audit:prod` y `audit:all` y el perfil `dependency-check` (`pom.xml:565`): premisa cierta. No existe `.github/dependabot.yml`, `.gitleaks.toml` ni `security-nightly.yml`.
- Sin minutos de Actions: se valida local; no se pueden probar los workflows. Sin migración.

### SEC-7 / SEC-8
- No lanzar: dependen de SEC-1..6 y del reporte. SEC-7 necesita Docker (`docker-compose.qa.yml`, backend en 8080, ZAP): ocupa un slot pesado y no se debe correr junto a otro Maven. Presupuesto realista 100k+ (partir en harness JUnit / script ZAP / reporte).

### 22.3
- Premisa cierta: las clases listadas siguen con `@Transactional` (p. ej. `PreviewRefundService` 4, `PreviewPaymentReversalService` 3, `DescribeStudentCreditBalanceService` 2); `ListDebtorsService` sigue con la anotación; no existen `DebtorsReader`, `RefundPreviewReader`, `PaymentReversalPreviewReader`, `CreditBalanceReader`. El store `ae28e3d3` hoy tiene **107 líneas** (la spec dice 108 -> 83): medir con `scripts/r10-progress` antes de lanzar. Hay 20 archivos de `billing/run` + dashboard + `notification/delivery` con `@Transactional`; no todos están en la lista de 19: respetar la lista. Sin migración. Billing pausado: no cambiar semántica. No hay PRs abiertos sobre estas carpetas hoy (#561 toca `graduation`).

### 22.4
- Premisa cierta: las 8 clases siguen con una `@Transactional`; la rama `refactor/cycle-identity-api` ya está en develop. Sin migración. Único riesgo: store `ae28e3d3` (conflicto trivial con 22.3, el segundo en mergear borra líneas).

### 22.5
- Premisa cierta para las 10 clases (todas con `@Transactional`). **Choque spec-vs-spec**: 22.5 crea `identity/service/SessionRevoker` con `revokeAll(Person)` y 18-P2 crea la misma clase con `revokeAllSessions(Person)`. Decidir un solo nombre y que lo cree quien salga primero (recomiendo 18-P2 primero; 22.5 lo reutiliza o le agrega solo `revokeById`). La spec ya avisa que `WithdrawStudentWithEnrollmentGuardService` pasa a 22.8 (10 casos, no 11). Choca además con 18-P7 (`RequestProgramEnrollmentApplicationService`) y SEC-4 (`ReactivateStaffService`). Sin migración.

### 18-P2
- Premisa cierta: `SessionRevoker` no existe; `PasswordResetCodeRequester` sí; `AuthTokens` sigue en `identity/usecase/auth`; los 13 consumidores de `RevokeAllSessionsUseCase`/`RequestPasswordResetUseCase` coinciden (incluye `AuthController` y `PersonController`, que quedan). Stores: `f83657a7` tiene 37 líneas (21 de identity), `c9c4ecf1` 13, `84a37be8` 58. Es el paquete más ancho en identity: lanzarlo primero en su carril. Sin migración.

### 18-P6
- Premisa cierta con matiz: `CurrentInstructorIdFinder`, `CurrentActorFinder` y `AttendanceSectionAccess` existen; 103 líneas en el store `69e301af`, todas de `attendance.usecase`. La spec no menciona `RequestAttendanceChangeCommand` (importa `Instructor`) y lista `RejectAttendanceJustificationService`, que hoy no importa identity/academicstructure: ajustar la lista a lo que ArchUnit reporta. Sin migración.

### 18-P7
- Premisa cierta: los comandos `Approve/RejectSectionEvaluationConfigCommand` siguen con actor; `CurrentPersonService` sigue en 3 casos de graduation y 3 de enrollment (`RequestDirectorApprovalService`, `GrantEnrollmentFeeExemptionService`, `RevokeEnrollmentFeeExemptionService`). El test de evaluation vive en `usecase/sectionevaluationconfig/SectionEvaluationConfigUseCaseTest`. Después de 22.5. Partir en 7a/7b/7c. Sin migración.

### 24-B B
- Premisa cierta: no existen `ApiErrorCounter` ni `ScheduledJobRunRecorder`; `ScheduledJobFailureAspect` tiene solo ctor `(MeterRegistry)`; los handlers del `GlobalExceptionHandler` tienen los nombres que cita la spec. No hay `ObservabilityConfig` (crear `ApiErrorCounterConfig`). Hay 5 tests con `new GlobalExceptionHandler()` (la spec dice 6): usar setter, como indica. Hay 21 `@Scheduled` y 20 archivos con `@SchedulerLock`: el test de cobertura necesitará la lista de excepciones. Sin migración. Libre de colisiones.

### 24-B C
- **Ya implementado**: `ApiError`, `describeError` (+ test), `ErrorBoundary` raíz y por pantalla, `ErrorFallback`, `reportClientError`, timeout en `client.js`, `unhandledrejection` en `main.jsx` y tests (`client.apiError.test.jsx`, `RoleShell.errorBoundary.test.jsx`), todo en commit 48b5adee. Resto trivial: el comentario obsoleto de `client.js:30-31` ("el backend responde con body vacío") y la sección "Manejo de errores" de `docs/context/frontend.md` (verificar). Tampoco falta A: `MercadoPagoCircuit` y `GoogleCircuit` existen.

## Orden recomendado en dos carriles (sin colisión)

Carril A = identity / seguridad; carril B = billing / observabilidad / attendance / academicstructure. Un solo Maven pesado por carril.

| Ola | Carril A | Carril B |
|---|---|---|
| 1 | 18-P2 (~70k) | 24-B B (~45k) |
| 2 | SEC-2 (~60k, tras SEC-1 mergeado) | 22.3 (~55k) |
| 3 | 22.5 (~50k, reutiliza `SessionRevoker`) | 22.4 (~45k) |
| 4 | SEC-4 (~45k, recortado) | 18-P6 (~70k) |
| 5 | 18-P7 (~70k, en 3 partes) | SEC-6 (~50k, casi sin Maven) |
| 6 | SEC-5 (~70k, ventana corta por el CSV) | SEC-3 (~60k) **solo tras descongelar** |
| 7 | SEC-7 (solo con SEC-1..6, slot pesado con Docker) | SEC-8 según hallazgos |

Notas: 22.3 y 22.4 comparten el store `ae28e3d3` (el segundo en mergear resuelve borrando líneas). 18-P2 antes que SEC-2/SEC-4/22.5 evita rebases sobre `AuthTokens` y los servicios de staff. SEC-6 puede correr en cualquier hueco (casi no usa Maven). 24-B C se descarta; sacarlo del tablero.

## Necesito de Gabriel
1. SEC-2: ¿aceptás que presentar un refresh token cerrado por logout revoque todas las sesiones de esa persona?
2. SEC-4: ¿descartamos A4 (ya existe el aviso por evento) y diferimos el enum de `HeldAccountLookup` (billing, no explotable)?
3. SEC-3: queda bloqueado hasta descongelar; ¿lo dejamos para después del release?
4. Dónde nace `SessionRevoker` (18-P2) y cómo se llama su método (`revokeAllSessions` vs `revokeAll`).


---

# Readiness 3 (6-nov noche) — paquetes de FRONTEND

Base: `origin/develop` @ 027ff599 (#588). Contrastado con `git show/grep` sobre el código; no se corrió Vitest. Develop congelado sin migraciones y billing pausado: solo se listan paquetes que no necesitan backend, migración ni mockup nuevo. Los hallazgos de las auditorías se contrastaron con el código: varios ya están hechos.

## Ya hecho en develop (descartar del tablero)

| Hallazgo / paquete | Evidencia |
|---|---|
| Barrido de error de carga (L5A-01, L5B-01/02, L5C-01/02, legajos, catálogo, período) | `LoadErrorState` en CarreraEditarDatos/Detalle, CursoEditarDatos/Detalle/Wizard, AdministrativoSubjects (6 usos); #575, #576, #578; 38320276 |
| P-L6-2 Primer director, P-L6-4 campana, P-L6-5 detalle de solicitud, P-L6-6 catálogo F1/F2, P-L6-7 constancias, hub de aprobaciones | #559, #556, #560, #573, #579, #581, #557 |
| T01-01/T01-04/T01-05 (Inicio e ítems sin pantalla, Próximamente) | #552, 399400d7 |
| 27-B P0 (`useMyOpenInvoices`, AL-08) | `hooks/useBilling.js:66` ya aplana `invoices` (8dc00328) |
| 25-B PKG-01 (a11y transversal) y PKG-03 (manifest/íconos) | 0f63b344, effa34cd; `public/icons`, `src/pwa/*.test.js` |
| 28A-0 DC-09, 28A-6a front, 28-B P9 parcial (períodos Admin/Director D-L3-18), Feriados | e84ef98d, #553, #532, #544 |
| 24-B C | 48b5adee |
| L5A-12 (htmlFor) solo en el wizard de materias | `AdministrativoSubjectWizard.jsx` tiene 9 `htmlFor` |

## Paquetes front LISTOS (sin mockup, sin backend, sin migración)

Todos: identificadores/tests en inglés, cero comentarios, rama propia, `npx vitest run <ruta> --maxWorkers=2` + lint.

| Id | Alcance | Archivos (dirs `frontend/src/`) | Presupuesto | Tests |
|---|---|---|---|---|
| FE-A1 | Confirmación al desactivar/retirar (L5A-11, L5B-04, L5C-06): diálogo con consecuencias, error visible (no tragado); crear `ConfirmActionDialog` reutilizable (no hay uno genérico; existe `ManualIssuanceConfirmDialog` en billing, no sirve tal cual) | `features/academic-structure/pages/{AdministrativoSubjects,CarreraDetalle,CursoDetalle}.jsx` + componente nuevo en `features/academic-structure/components/` | ~45k | Test de cada acción: abre diálogo, cancelar no llama, confirmar sí, error 4xx visible; axe |
| FE-A2 | Formularios de carrera y curso: `htmlFor`/`id` (L5B-11, L5C-11), `grid-cols-1 sm:grid-cols-2` (L5B-12, L5C-12), errores del backend por campo en vez de `catch` mudo (L5B-06, L5C-05), campo inválido marcado y Guardar con motivo (L5B-07, L5C-10), vaciar precio/modalidad (L5C-07) | `CarreraWizard`, `CarreraEditarDatos`, `CursoWizard`, `CursoEditarDatos` (`.jsx` + tests) | ~60k | Tests de wizard existentes + `getByLabelText`, axe, error 409/400 mapeado; L5B-08 (créditos vacíos) solo si `UpdateProgramRequest` acepta null: si no, backend, dejarlo fuera |
| FE-A3 | Stepper sin saltarse validaciones (L5B-05, L5C-04), protección de salida con datos sin guardar (L5B-14, L5C-15), `TEACHING_MODE_LABELS`/opciones únicas (L5A-16, L5B-13, L5C-13), `RejectionReasonNotice` reusado (L5A-15), `?tab=` en URL (L5A-10, L5B-10) | mismos 4 wizards + `AdministrativoSubjectWizard.jsx` + `lib/` nuevo de etiquetas | ~50k | Stepper con nombre vacío bloquea; navegar con cambios pide confirmar; tab sobrevive recarga |
| FE-A4 | Banco de materias: búsqueda sin tildes (L5A-08), paginación/orden/filtros Excel (L5A-09), estados del wizard INACTIVE/PENDING_APPROVAL y Guardar con motivo (L5A-04/05/06), `useDeactivate` sin consumidor (L5A-02: conectar pestaña Inactivas) | `AdministrativoSubjects.jsx`, `AdministrativoSubjectWizard.jsx`, `hooks/useSubjects.js` | ~70k | Búsqueda "matematica" encuentra "Matemática"; paginación; reactivar. Alcance real de L5A-09 solo si el listado ya viene completo del backend (ver "Decidir") |
| FE-M1 | Gating por módulos (T01-02, L6A-02): `useMyModules` sobre `/me/modules` (endpoint existe, `ModulesController:21`) y menú/rutas de facturación ocultos con módulo OFF | `routes/roleConfig.js`, `layouts/*Layout.jsx`, `hooks/` nuevo, `AppRouter.jsx`, `routes/billingAccess.test.jsx` | ~55k | Matriz módulo x rol del menú; ruta directa con módulo OFF redirige; handler MSW de `/me/modules` en `AppRouter.test.jsx` |
| FE-M2 | Menú por rol coherente (T01-03, T01-07..T01-11 solo lo que ya tiene ruta+endpoint): fuente única menú/rutas, "Banco de materias" renombrado, feriados/mesas en lectura para roles con permiso en la matriz | `routes/roleConfig.js`, `layouts/*`, `routes.jsx` de feature | ~45k | `billingAccess.test.jsx` ampliado; cada ítem tiene pantalla |
| FE-PWA-04a | PKG-04 parte front: `sw.js` hoy tiene 4 líneas; shell offline + estado de conexión + aviso de actualización. El aviso/banner necesita mockup según la spec, por eso solo se lanza la mitad sin UI visual (precache, `NavigationRoute`, `skipWaiting` controlado) | `src/sw.js`, `vite.config.js`, `main.jsx` | ~40k | Test de registro del SW, precache; el resto con PKG-08 |

Nota de auditoría: la spec 25-B pone Mockup = Sí para PKG-04 (banner, aviso). Si Gabriel considera el banner un componente existente (`BannerCarousel`/alert), puede soltarse completo (~80k).

## BLOQUEADOS

| Paquete | Motivo |
|---|---|
| 27-B P2/P3 (resumen de deuda e historial en Pagos, FA-01/FA-02/FA-06) | Falta backend P1 (`GET /me/billing-overview`, `suspendedSince`) + mockup aprobado; billing pausado |
| 28-B P5 (front de personas: reactivar, editar, alta, Director) | Depende de BE P2, P3, P4a, P4b (ninguno mergeado; P4a/P4b exigen migración V183) |
| 28-B P9 resto (alerta oferta sin ciclo, cierre/borrado de período) | Depende de BE P6 y P8 (P8 con V181/migración) |
| 28-B P10 y unificación de detalle carrera/curso (D-L3-14, L5C-16) | Mockup aprobado + BE P7. Además **colisiona** con FE-A1/FE-A2/FE-A3 en `CarreraDetalle`/`CursoDetalle`: lanzar A1..A3 antes y avisar que P10 los reescribe |
| 28-C P6/P7/P8-FE (calendario, modalidad, configuración) | BE P1/P2/P5 (migración V183+), mockup |
| 28-C P9 (ocultar eventos sin emisor en `NotificationMatrix`) | Parte BE (`GetNotificationPreferencesService`) primero; sin migración, pero es BE (Maven) |
| 28A-1, 28A-4, 28A-5, 28A-8, 28A-9 (V-16), 28A-10, 28A-11 | Requieren BE nuevo, mockup liviano o dependen de MD-01 |
| 28A-2 (DC-05 pestaña Alumnos, DC-06 riesgo gradual) y 28A-3 (motivo de rechazo / revertir) | Mezclan BE (`RosterEntryResponse`, `AttendanceChangeRequest*`); no verificado si el front puede ir solo: mirar si DC-06 usa el DTO actual antes de lanzar |
| L6A-01/03..12 (consola de módulos del PLATFORM_ADMIN, Épica 19) | BE E19-01 (`GET /platform/features`) pendiente + mockup (v7) + decisiones If-Match/filtros de auditoría |
| 25-B PKG-05 (lectura offline) | Depende de PKG-04 completo y de decisión Q1 de Gabriel |
| 25-B PKG-06/07 (push) | PKG-06 BE con V180 (ocupada, migración); PKG-07 con mockup |
| 25-B PKG-08 (pruebas PWA) | Depende de PKG-04; Playwright en CI sin minutos de Actions |
| 26-B P0..P12 (migración a dirección B) | Depende de 26.A/26.B mergeadas; no verificado el estado de 26-A en develop. No lanzar en paralelo con paquetes A/M por colisiones en layouts |
| L5B-09, L5C-08, L5C-09, L5A-14 (campos nuevos en detalle, reordenar módulos) | Necesitan decisión de producto/mockup (agregar contenido al detalle que P10 va a rediseñar) |
| SEC-3, 27-B P4/P5 (auditorías L7/L8) | Migración / son documentos, no front |

## Decidir con Gabriel antes de lanzar
1. FE-A4: ¿el listado de materias viene paginado del backend? No lo verifiqué; si no, la paginación es del lado cliente y el alcance baja (~50k).
2. FE-M1: ¿qué se muestra con módulo OFF en una URL directa: redirigir a Inicio o pantalla "módulo no disponible"? (billing está fuera del MVP).
3. FE-PWA-04a: ¿el banner de "hay nueva versión" necesita mockup o se reutiliza un componente existente?

## Orden recomendado: 3 carriles Vitest sin colisión

Archivos disjuntos entre carriles. Un Vitest por carril (2 workers).

| Ola | Carril 1 (academic-structure: confirmaciones y formularios) | Carril 2 (academic-structure: banco de materias) | Carril 3 (chrome / PWA) |
|---|---|---|---|
| 1 | FE-A1 (~45k): `CarreraDetalle`, `CursoDetalle`, `AdministrativoSubjects` solo handlers de desactivar/retirar | FE-A4 (~70k) sobre `AdministrativoSubjects`/`Wizard`/`useSubjects`. **Choca con FE-A1 en `AdministrativoSubjects.jsx`**: A4 después de A1 (ola 2) | FE-M1 (~55k): `roleConfig.js`, layouts, `AppRouter.jsx` |
| 2 | FE-A2 (~60k): 4 wizards/edit de carrera y curso | FE-A4 (tras A1) | FE-M2 (~45k, tras M1: mismos layouts y `roleConfig.js`) |
| 3 | FE-A3 (~50k, tras A2: mismos archivos) | (libre) | FE-PWA-04a (~40k): `sw.js`, `vite.config.js`, `main.jsx` |

Choques a vigilar: FE-A1 y FE-A4 (`AdministrativoSubjects.jsx`), FE-A2 y FE-A3 (4 wizards), FE-M1 y FE-M2 (`roleConfig.js`, layouts), FE-M1 con `routes/billingAccess.test.jsx`. Carriles 1 y 3 son disjuntos; el carril 2 solo espera a FE-A1. Total listo: ~365k tokens en 7 paquetes (presupuesto por agente ≤100k respetado).


---

# Readiness 4 (6-nov noche, mockups aprobados)

Base: `origin/develop` @ 027ff599 (#588). Contrastado con `git grep/show` sobre develop; no se corrió Maven ni Vitest. Última migración mergeada: **V182**; V183 la reserva el PR abierto #561 (certificados P2), así que cualquier migración nueva es **V184+** (se asigna al abrir el PR). Develop congelado: todo lo que migra queda BLOQUEADO. "Publicar notas" no entra (en rediseño). Nombres de pantalla = notas de `Diseño UI - Vidrio Líquido/Pantallas/`.

## Resumen por mockup

| Mockup | Listo ya (sin migración) | BLOQUEADO (migración o dependencia) |
|---|---|---|
| Avisos con acuse de lectura | 28A-9 V-15 (casilla), solo FE | 28A-8 (BE `read_at` + FE), 28A-10 (BE email, migra) y V-16 (requiere 28A-1, migra) |
| Docente · Detalle de comisión y asistencia | 28A-2 (BE chico + FE) | 28A-4 depende de 28A-1 (migra) |
| Staff · Alta de alumno | P4b (BE), S3 inscripción por staff (FE, a verificar) | P4a (migra: columnas de tutor), P5-alta FE (necesita P4a y P4b) |
| PWA · Piezas visibles | PKG-04 (04a + 04b), fuentes autoalojadas, PKG-05, instalar (07a) | PKG-06 (push BE, migra) y PKG-07 push (tarjeta, columna Push, handler `push`) |
| Plataforma · Módulos v7 | E19-07 (= FE-M1), E19-01b (BE chico), E19-08a/08b | E19-09 (Director) por E19-02 (migra) y mockup M3 |

## Paquetes

| Id | Qué | Lado | Migración | Depende de | Pres. | Archivos principales | Colisiones |
|---|---|---|---|---|---|---|---|
| AV-9 | 28A-9 solo V-15: casilla destildada que se tilda sola si cambia título, urgencia, caducidad o envío programado; el botón pasa a "Guardar y avisar" y la tira de consecuencias cambia con la casilla. Sin V-16 | FE | no | nada. La casilla ya existe (`AvisoEditar.jsx:43,169`), solo falta la lógica | ~35k | `announcements/lib/formularioDeAviso.js` (`cambioQueMerecenAviso`), `pages/AvisoEditar.jsx`, `components/TiraDeConsecuencias.jsx` | AV-8c y AV-10 (mismos archivos): AV-9 primero |
| AV-8a | 28A-8 BE: `read_at`, `POST /me/announcements/{id}/read`, contadores `recipientCount/readCount`, `readAt` en la lista nominal para PRECEPTOR/DIRECTOR | BE | **sí (V184+): BLOQUEADO** | ventana de migraciones | ~55k | `announcement/**`, matriz CSV, openapi | `NotificationType` no; carril Maven propio |
| AV-8b | FE docente: columna "Leído por" (barra + "18 de 25", "Sin registro" en avisos viejos), `TablaAvisos` migrada a `DataTable` con `renderExpanded` | FE | no | AV-8a mergeado | ~45k | `TablaAvisos.jsx`, `FilaAviso.jsx`, `useAvisos.js` | AV-9 |
| AV-8c | FE alumno marca leído al abrir (optimista) + pantalla "Quién lo leyó" para Preceptor/Director (tabla de 10, filtro Excel en Estado, cards <768px, ruta nueva desde la fila del aviso, hoy esos roles no tienen pantalla de avisos) | FE | no | AV-8a; la ruta nueva exige fila de matriz para PRECEPTOR/DIRECTOR | ~55k | `useNovedades.js`, nueva página en `announcements/pages`, `routes.jsx`, `roleConfig.js` | `roleConfig.js` con FE-M1/M2 |
| AV-10 | 28A-10 email para urgentes (BE) + leyenda "También por email"/"Solo por campana" en la tira | BE+FE | **sí: BLOQUEADO** (constraint `category` + `announcement_email_enabled`, que a su vez vive en 28A-1) | 28A-1 | ~70k | `notification/delivery/**`, `NotificationType`, `UserPreferenceEventResolver` | choca con cualquier paquete que toque `NotificationType` |
| AT-2a | 28A-2 BE: `RosterEntryResponse` + `classesHeld`, `maxAbsenceRate`, `remainingAbsences` (hoy no existen: respuesta a la duda de Readiness 3, el front **no** puede ir solo) | BE | no | nada | ~35k | `attendance/dto/RosterEntryResponse.java`, `SectionRosterBuilder.java`, `AttendanceExportService`, openapi | ninguno |
| AT-2b | 28A-2 FE: pestaña "Alumnos" (3 StatCard, tabla de solo lectura), `attendanceRisk.js`, "X de Y faltas permitidas" en Tomar asistencia | FE | no | AT-2a | ~65k | `DocenteComisionDetalle.jsx`, `DocenteTomarAsistencia.jsx`, `TabAlumnos.jsx`, `lib/attendanceRisk.js` | `DocenteTomarAsistencia.jsx` en serie: AT-2b -> AT-4b |
| AT-4a | 28A-4 BE: plazo en días hábiles (`nthBusinessDayAfter`, `JustificationDeadlinePolicy`), `POST /attendance/{id}/justification-proof`, docente deja `JUSTIFICATION_PENDING`, motivo de excepción del preceptor, `justificationDeadline`/`justifiable` en `AttendanceResponse` | BE | el paquete no migra, pero depende de 28A-1 (migra): **BLOQUEADO salvo decisión 2** | 28A-1 o decisión 2 | ~55k | `attendance/{api,service,usecase,controller,dto}`, `BusinessDayCalendar`, matriz | `AttendanceController`, matriz CSV |
| AT-4b | 28A-4 FE: diálogo Justificar con comprobante (promover `ReceiptDropzone` de `components/billing` a `components/`), estados pendiente/rechazada/aprobada/vencida, recuadro del preceptor con "Motivo de la excepción" | FE | no | AT-4a, AT-2b | ~55k | `JustificarAusenciaDialog.jsx`, `DocenteTomarAsistencia.jsx`, `SolicitudesAsistencia.jsx`, `SeccionAsistencia.jsx`, `ReceiptDropzone` | billing (mueve un componente) |
| ST-4b | 28-B P4b BE: Director en `/prospects/**`, `POST /prospects/by-staff` con límite por usuario y auditoría, `GET /prospects` (el front ya lo llama y no existe) | BE | no | ninguna real: la "dependencia" de P4a es solo el constructor de `ProspectService`; recomiendo **adelantarlo a P4a** | ~60k | `ProspectController`, `ProspectService`, `RequestRateLimitFilter` (dos constructores), `StudentFinder`, matriz | P4a (constructor); `RequestRateLimitFilterTest` |
| ST-4a | 28-B P4a BE: `LegalAge`, fecha de nacimiento/sexo/nacionalidad en la confirmación, tutor y emergencia obligatorios si es menor (`person.birth_date` ya existe por V182) | BE | **sí (V184+, columnas de tutor y emergencia en `Student`): BLOQUEADO** | ventana de migraciones, decisión 3 | ~60k | `ConfirmProspectRequest`, `ConfirmedProspect`, `StudentOnboarding`, `StudentRecordResponse`, seeds que confirman alumnos | ST-4b |
| ST-5a | P5-alta FE: `NuevoAlumno` con paso condicional `GuardianStep` (<18), confirmación pasa al paso "Revisar y confirmar", estado final con "Inscribir ahora / Ir al legajo / Dar de alta a otro", "Nuevo alumno" y ruta para Director, `useCrearProspecto` -> `by-staff`, bloque persistente de DNI duplicado, tab Prospectos | FE | no | ST-4a y ST-4b mergeados | ~75k | `NuevoAlumno.jsx`, `steps/*`, `PadronAlumnos.jsx:95,117`, `routes.jsx`, `roleConfig.js`, `useProspectos.js` | `roleConfig.js` (FE-M1/M2) |
| ST-3 | S3 inscripción por staff: página `InscribirAlumno` (tabs Carrera/Curso, radio-cards de comisión con barra de ocupación, comisión llena deshabilitada, barra fija en móvil). Existen `POST /students/{id}/program-enrollments` y `/course-enrollments`, pero la primera es solo PRECEPTOR/ADMINISTRATIVO (`ProgramEnrollmentController.java:44`), sin DIRECTOR | FE (+ BE mínimo para Director) | no | **no verificado** si hay un endpoint que dé ocupación por comisión al staff (P7 BE de 28-B es "ocupación para el preceptor"); verificar antes de lanzar | ~60k | página nueva en `features/identity` o `enrollment`, `AcademicoTab`, `EnrollmentPicker` | ST-5a (enlace "Inscribir ahora") |
| PW-4a | PKG-04 sin UI: `sw.js` con `NavigationRoute`, `SKIP_WAITING` controlado, sin ruta para la API (hoy `sw.js` tiene 4 líneas; `vite-plugin-pwa` injectManifest ya está) | FE | no | PKG-03 hecho | ~40k | `sw.js`, `vite.config.js`, `main.jsx` | ninguno |
| PW-4b | PKG-04 piezas visibles: slot de barra de sistema bajo `TopHeader` (offline con prioridad sobre "versión nueva", `role="status"` vacíos en el DOM), `useOnlineStatus`, página "Sin conexión" (`EmptyState` + Reintentar), mutaciones sin conexión fallan rápido (`networkMode`) | FE | no | PW-4a, FE-M1 (layouts) | ~55k | `TopHeader`, layouts, `queryClient.js`, `src/pwa/*` | FE-M1/M2 (layouts) |
| PW-FONT | X2: autoalojar Sora/Manrope, quitar `fonts.googleapis`/`gstatic` del CSP | FE | no | nada | ~25k | `index.html`, `public/fonts`, `index.css` | `index.html` con PW-4a |
| PW-5 | PKG-05 lectura offline persistida (X1: notificaciones, horarios de hoy, avisos), sello "Hace 3 h" solo en Notificaciones, purga en logout, 24 h; solo Cuenta corriente muestra "necesita conexión" | FE | no | PW-4a (y PW-4b para el aviso coherente) | ~70k | `api/offlinePersistence.js`, `main.jsx`/`App`, `AuthContext.jsx`, hooks de notificaciones/avisos/horarios, `package.json` | AV-8b/8c (`useAvisos`, `useNovedades`) |
| PW-7a | PKG-07 parte sin push: `InstallPrompt` (desde la segunda sesión, fijo en Mi perfil, iOS con instrucciones) | FE | no | PW-4b | ~35k | `MiPerfil.jsx`, componente nuevo | PW-7b |
| PW-6 / PW-7b | Push BE (V-nueva, claves VAPID en el entorno) y push FE (`PushDeviceCard` en 3 formas, columna Push en `NotificationMatrix`, handler `push` en `sw.js`) | BE / FE | **PW-6 sí: BLOQUEADO** (V180 de la spec está ocupada); PW-7b depende de PW-6 | PW-6, VAPID | 90k / 70k | `notification/push/*`; `NotificationMatrix.jsx`, `sw.js` | `sw.js` |
| E19-07 | = **FE-M1** de Readiness 3 (`useMyModules` sobre `/me/modules`, que existe): requisito de E19-08 (`MY_MODULES_KEY`) | FE | no | decisión de Readiness 3 (qué se ve con módulo OFF) | ~55k | ver FE-M1 | FE-M2, PW-4b |
| E19-01b | Lo que falta de E19-01 (mergeado parcial en #567: `GET /platform/features`, `/changes`, `/preview`, `PUT` y matriz están): `StaleFeatureVersionException` con quién y cuándo (hoy solo `code/expected/actual`) y filtros de la auditoría por actor, tipo de cambio y fecha (`FeatureChangeFilter` solo tiene `code`; v7 filtra por módulo, actor y cambio) | BE | no | nada | ~35k | `platform/{domain,repository,service,exception,controller}`, `ActorSummaryFinder`, openapi | ninguno |
| E19-08a | Consola v7: lista de 8 features en 2 grupos, interruptor con diálogo Hoy/Nuevo/Diferencia + motivo 5-500 + `PUT` con `If-Match`, 409 "Ver estado actual" conservando el motivo, Facturación en 3 modos (Apagada / Calcula sin cobrar / Completa, esta última deshabilitada con "Requiere el proceso de corte"), ruta y menú | FE | no | E19-07 (FE-M1); el 409 con actor depende de E19-01b (sin él se muestra el mensaje actual) | ~60k | `features/platform/{hooks,pages,components,routes.jsx}`, `PlatformLayout.jsx`, snapshot `routeTable` | FE-M1 (`roleConfig.js`) |
| E19-08b | Asistente de 2 pasos de Completa hacia abajo (preflight con tarjetas de impacto, token de 15 min, recálculo al vencer) + historial paginado (25 filas) con filtros estilo Excel, filtro de Fecha, un único botón "Filtros" en móvil, countdown vivo | FE | no | E19-08a, E19-01b (filtros reales) | ~60k | mismos directorios | E19-08a (serie) |
| E19-09 | Sección del Director "Medios de pago y avisos" | FE (+E19-02/03 BE) | **sí por E19-02 (V180 de la spec -> V184+): BLOQUEADO** | E19-02, E19-03; la nota v7 solo menciona "dos niveles", no hay pantalla del Director (mockup M3 pendiente) | 60k | `features/billing` | `billingAccess.test.jsx` |

## Hechos verificados en develop que cambian el alcance

- v7 se apoya en lo que ya existe: `FeatureCode` de 8 códigos, los 4 endpoints de `/platform/features`, matriz con las 4 filas, `/me/modules` y `/public/modules`. Falta en front todo `features/platform` salvo Primer Director, y no hay `useMyModules`.
- Los nombres de los modos de facturación son traducciones del front sobre el enum del backend (la nota dice "la spec se actualiza"): no hay cambio de API.
- El front de PWA: `public/icons`, manifest y `sw.js` mínimo están (PKG-01/03); no hay `useOnlineStatus`, ni banner, ni persistencia, ni push, ni `beforeinstallprompt`. `index.html` sigue con Google Fonts.
- No hay tokens de dirección B en develop (26-A no está mergeada, no verificado en detalle): el mockup PWA y el de v7 usan dirección B, así que las piezas nuevas deben salir con tokens semánticos del sistema actual y migrarse en 26-B.
- `ProspectController` no tiene `GET /prospects` (el front lo llama), no tiene `by-staff` ni Director; `Student` no tiene tutor ni emergencia (V182 trajo solo fechas e historial).
- AV-9: `AvisoEditar.jsx` de develop ya tiene `notificar` y envía `notify` (#518): la pregunta 3 de la nota queda resuelta, manda develop.

## Decisiones de Gabriel (con recomendación)

1. **Ventana de migraciones**: AV-8a, ST-4a, 28A-1 (y con él AV-10 y AT-4a) y PW-6 migran. Recomiendo abrirla después del corte de release y mergear en este orden: AV-8a, ST-4a, 28A-1, PW-6. Mientras tanto no se pierde nada porque hay trabajo sin migración para llenar los carriles.
2. **AT-4a sin esperar 28A-1**: constante de 5 días hábiles (default D-L2-13) en `JustificationDeadlinePolicy`, y cuando llegue 28A-1 se lee del ajuste. Recomiendo sí: no migra y desbloquea el mockup completo de asistencia.
3. **Tutor y emergencia (Q2)**: el mockup agrega DNI del tutor y parentesco del contacto de emergencia, que la spec P4a no tiene. Recomiendo adoptar el mockup (se suman dos columnas a la misma migración de P4a).
4. **Re-notificar un aviso (pregunta 1 de la nota)**: recomiendo conservar `readAt`; reiniciarlo borra la evidencia del acuse y la nueva notificación ya llega igual.
5. **Alta**: confirmar en el paso final, paso "Responsables" aparte, documentos opcionales y comisión llena deshabilitada son lo que muestra el mockup aprobado. Falta confirmar que el backend permite confirmar sin documentos (verificar al lanzar ST-5a).
6. **Director inscribe alumnos**: `ProgramEnrollmentController.enroll` excluye al Director y el mockup lo incluye. Recomiendo sumar DIRECTOR (más fila de matriz) dentro de ST-3.
7. **Adelantar ST-4b a ST-4a**: es el único de los dos que no migra; el costo es un conflicto trivial en el constructor de `ProspectService`. Recomiendo sí.
8. **E19-09**: pedir un mockup chico M3 del lado del Director, o aceptar que se construya con los componentes de v7. Recomiendo mockup chico (la nota v7 no lo cubre).
9. **Q-A9** ("fecha" en la casilla): AV-9 la interpreta como caducidad y envío programado. Confirmar.
10. **Tokens de dirección B en PWA/v7**: no esperar a 26-A. Recomiendo construir con los tokens actuales.

## Orden recomendado

**Maven (máx 2), solo lo que no migra, a intercalar con la cola de Readiness 1-2:**

| Ola | Carril A | Carril B |
|---|---|---|
| 1 | AT-2a (~35k) | E19-01b (~35k) |
| 2 | ST-4b (~60k, tras decisión 7) | AT-4a (~55k, solo con decisión 2) |
| Tras la ventana | AV-8a, luego ST-4a | 28A-1, luego AV-10 / PW-6 |

**Vitest (máx 3). Prioridad a lo que tiene mockup aprobado; FE-A1..A4 y FE-M2 de Readiness 3 se corren después o en los huecos:**

| Ola | Carril 1 (attendance / announcements / identity) | Carril 2 (plataforma) | Carril 3 (chrome / PWA) |
|---|---|---|---|
| 1 | AV-9 (~35k) | FE-M1 = E19-07 (~55k) | PW-4a (~40k) y PW-FONT (~25k), en serie por `index.html` |
| 2 | AT-2b (~65k, tras AT-2a mergeado) | E19-08a (~60k, tras M1) | PW-4b (~55k, tras M1 por los layouts) |
| 3 | AT-4b (~55k, tras AT-4a y AT-2b) | E19-08b (~60k, tras E19-01b) | PW-5 (~70k) |
| 4 | ST-5a (tras ST-4a y ST-4b) | ST-3 (~60k) | PW-7a (~35k) |
| Después | AV-8b, AV-8c (tras AV-8a) | FE-M2 | PW-7b (tras PW-6) |

Colisiones a vigilar: `DocenteTomarAsistencia.jsx` (AT-2b -> AT-4b en serie); `roleConfig.js` y layouts (FE-M1, FE-M2, AV-8c, ST-5a, PW-4b); `index.html` (PW-FONT, PW-4a); `useAvisos.js`/`useNovedades.js` (PW-5 vs AV-8b/8c); matriz CSV y openapi en AT-4a, ST-4b, E19-01b (conflicto trivial al rebasar); `NotificationType`/`UserPreferenceEventResolver` si AV-10 corre junto a otro paquete de notificaciones.

Total listo hoy sin migración ni decisión pendiente: AV-9, AT-2a, AT-2b, E19-01b, ST-4b, PW-4a, PW-4b, PW-FONT, PW-5, PW-7a, E19-07, E19-08a/b, ~690k tokens en 13 paquetes (todos ≤100k). Con decisiones 2 y 6 se suman AT-4a, AT-4b y ST-3 (~170k).
