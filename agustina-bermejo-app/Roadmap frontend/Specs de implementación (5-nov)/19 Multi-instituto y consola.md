---
proyecto: agustina-bermejo-app
tipo: spec de implementación
epica: 19
fecha: 2026-11-05
base: origin/develop 7711e138 (verificado con git; no corrí Maven ni la app)
estado: lista para implementar salvo los paquetes marcados BLOQUEADO
---

# 19 Multi-instituto y consola — spec de implementación

Contexto de decisiones: [[Épica 19 - Venta multi-instituto]], [[Decisiones del apagado de billing (31-oct)]], [[Plan de implementación - Consola de features]], [[Spec técnica - Proceso de corte de facturación]], mockup [[Plataforma · Módulos]]. Reglas del repo: identificadores y tests en inglés, cero comentarios/javadoc en código nuevo, UI en castellano, ADR 0002 (`docs/context/modules.md`), CI local antes de PR (`cd backend && ./mvnw clean verify`; `cd frontend && npm ci && npm run lint && npm run build && npm run test`), PR contra `develop`.

## 0. Estado real del código (medido) — qué NO hay que construir

Rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

| Pieza | Estado | Evidencia |
|---|---|---|
| Rol `PLATFORM_ADMIN`, tablas `platform_feature` y `feature_change_log`, 8 features sembradas | HECHO | `db/migration/V165__platform_features_and_platform_admin_role.sql` |
| `BillingMode` OFF/MIRROR/FULL, `@RequiresModule(value, minMode)`, `CurrentBillingModePort` | HECHO | `shared/module/*.java` |
| Guarda en controllers: 80 endpoints `minMode=FULL`, 41 `MIRROR`, 1 `OFF` (webhook); los 42 controllers de billing están cubiertos | HECHO | `git grep "RequiresModule("` |
| Jobs y listeners de billing con `minMode=FULL` (28 métodos) | HECHO | PR #467, test `billing/guard/BillingJobsAndListenersGuardTest` |
| Webhook MP con billing OFF/MIRROR: 200 y guarda evento crudo | HECHO | V169, PR #468 |
| Snapshot en memoria + `FeatureQuery` + `BillingModeGate` | HECHO | `platform/infrastructure/FeatureSnapshotHolder.java`, `platform/api/*` |
| `GET /me/modules`, `GET /public/modules` (solo `billingEnabled`) | HECHO | `platform/controller/ModulesController.java` |
| `PUT /platform/features/{code}` (If-Match, motivo, auditoría) y `GET /platform/features/{code}/preview` (token HMAC 15 min) | HECHO | `platform/controller/PlatformFeatureController.java` |
| `BillingModeStateMachine` (OFF→FULL = NONE, MIRROR→FULL = exige corte, FULL→MIRROR/OFF = exige preflight) | HECHO | `platform/domain/BillingModeStateMachine.java` |
| Primer director (`/platform/provisioning/first-director[/status]`) + pantalla `PrimerDirector` | HECHO | `platform/controller/PlatformProvisioningController.java`, `frontend/src/features/platform/` |
| `PUT /payment-config` solo DIRECTOR (hueco de ADMINISTRATIVO corregido) | HECHO | `billing/controller/PaymentGatewayConfigController.java` (`@PreAuthorize("hasRole('DIRECTOR')")`) |
| Egreso consulta deuda solo si billing ≥ MIRROR | HECHO | `graduation/service/GraduationDebtGate.java` |
| Columna `PLATFORM_ADMIN` en `authorization-matrix.csv` | HECHO | cabecera `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,PLATFORM_ADMIN,ownership,body` |

Faltante verificado (esto es lo que cubre esta spec):

1. No hay lectura de estado de features con versión/quién/cuándo, ni listado de auditoría (`GET /platform/features`, `GET /platform/features/changes`). El 409 de versión no dice quién/cuándo (`platform/exception/StaleFeatureVersionException.java`).
2. No existe `institute_setting`; los flags `PAYMENT_METHOD_*` de plataforma no los lee nadie fuera de `platform` (`git grep FeatureQuery` fuera de platform = 0). `PaymentGatewayRegistry.isEnabledByConfiguration` sigue leyendo `mp_enabled` (`billing/payment/gateway/PaymentGatewayRegistry.java`, método `isEnabledByConfiguration`).
3. Notificaciones: no hay `family()` en `NotificationType` (`notification/entity/NotificationType.java`) ni supresión (`notification/NotificationDispatcher.java` despacha todo).
4. El catálogo público no oculta precios/CBU con billing apagado (el único consumidor del gate fuera de billing/platform es `GraduationDebtGate`).
5. `ProgramCohort` sigue en billing (`billing/entity/ProgramCohort.java`, `billing/service/ProgramCohortService.java`, `billing/usecase/cohort/*`); enrollment tiene 23 archivos con imports de billing (5 `EnrollmentFeeRequirementService`, 4 `ProgramCohort`, 4 `ProgramYearBillingTemplate`, 4 `Invoice`, 3 `InvoiceQueryService`, 3 `AdmissionInvoicePaidEvent`…).
6. Frontend: nadie consume `/me/modules` (`git grep me/modules frontend/src` = 0 fuera de tests), no existe la pantalla Módulos; `PlatformLayout.jsx` solo tiene "Primer Director"; `DirectorLayout.jsx` muestra Facturación/Descuentos/etc. siempre.
7. El controller pasa `BillingModeChangeClearance.NONE` siempre (`PlatformFeatureController.java`, método `changeFeature`): MIRROR→FULL es inalcanzable hasta que exista el corte.
8. No hay Dockerfile ni artefactos de despliegue por instituto (`git ls-tree` sin `Dockerfile`).
9. Siguiente migración libre: `develop` llega a **V179** (hay hueco en V175), `master` a V110. Usar **V180** y **V181**; antes de crear: `git fetch && git ls-tree --name-only origin/develop backend/src/main/resources/db/migration/ | sort -V | tail -3` y lo mismo con `origin/master`.

## 1. Mapa de paquetes (≤100k tokens cada uno)

| Paquete | Qué entrega (observable) | Est. | Depende de | Migración |
|---|---|---|---|---|
| E19-01 | `GET /platform/features`, `GET /platform/features/changes`, 409 con quién/cuándo | 55k | — | no |
| E19-02 | Medios de pago por instituto: rechazo en backend + API del director | 85k | — | V180 |
| E19-03 | Notificaciones de facturación suprimidas por familia | 55k | E19-02 (setting) | no |
| E19-04 | Catálogo público sin precios/CBU/avisos con billing apagado | 35k | — | no |
| E19-05 | Cohortes pasan al lado académico (billing OFF no impide inscribir a carreras) | 80k | cierre de PRs de billing en vuelo | no |
| E19-06 | Enrollment funciona con billing OFF (puertos hacia billing) | 100k | E19-05 | no |
| E19-07 | Front: `useMyModules` + menús/rutas ocultos por módulo | 60k | — | no |
| E19-08 | Front: consola "Plataforma · Módulos" + Auditoría | 90k | E19-01, E19-07, mockup aprobado | no |
| E19-09 | Front: sección del director "Medios de pago y avisos" | 60k | E19-02, E19-03, E19-07 | no |
| E19-10 | Corte de facturación (MIRROR/OFF→FULL) | CUT-1..4 ≈ 350k | E19-01, Q-A | V181 |
| E19-11 | Operación por instituto (Docker, versión, provisión) | 70k | Q-H | no |
| — | Importación externa / espejo C5a–C5d | — | BLOQUEADO (formato del proveedor sin definir) | — |

Orden recomendado: (E19-01 ∥ E19-02 ∥ E19-07 ∥ E19-04) → (E19-03 ∥ E19-08 ∥ E19-09) → E19-05 → E19-06 → E19-11; E19-10 queda diferido (billing fuera del MVP, §E19-10). Máximo 2 agentes con Maven a la vez.

Decisiones nuevas a registrar en `docs/billing/decision-registry.md` (numeración: siguiente libre al implementar; el vault tiene propuestas D-477..D-488 sin registrar): ver §9.

---

## E19-01 — Estado y auditoría de features (backend)

**1. Objetivo y terminado.** La consola puede leer el estado de cada feature (enabled, modo, versión, último cambio con nombre del actor y motivo) y paginar la auditoría. El 409 de versión desactualizada informa quién y cuándo cambió. Terminado = los 3 ITs de abajo en verde y las 2 filas en la matriz.

**2. Prerrequisitos.** Ninguno. Sin migración (`feature_change_log` e índice `ix_feature_change_log_changed_at` ya existen).

**3. Pasos** (rutas bajo `backend/src/main/java/com/red_escuela/backend/platform/`).

1. MODIFICAR `repository/FeatureChangeLogRepository.java`: agregar
```java
Page<FeatureChangeLog> findAllByOrderByChangedAtDescIdDesc(Pageable pageable);
Page<FeatureChangeLog> findAllByCodeOrderByChangedAtDescIdDesc(FeatureCode code, Pageable pageable);
Optional<FeatureChangeLog> findFirstByCodeOrderByChangedAtDescIdDesc(FeatureCode code);
```
2. CREAR `domain/ActorSummary.java`: `public record ActorSummary(Long id, String fullName) {}`
3. CREAR `domain/FeatureDetail.java`: `public record FeatureDetail(FeatureCode code, boolean enabled, BillingMode mode, long version, LocalDateTime updatedAt, ActorSummary updatedBy, String lastReason) {}`
4. CREAR `domain/FeatureChangeEntry.java`: `public record FeatureChangeEntry(Long id, FeatureCode code, FeatureStateView before, FeatureStateView after, ActorSummary actor, FeatureChangeActorKind actorKind, String reason, LocalDateTime changedAt) { public record FeatureStateView(boolean enabled, BillingMode mode) {} }`
5. CREAR `service/FeatureChangeJsonReader.java` (`@Component`): `FeatureChangeEntry.FeatureStateView read(String json)`; leer primero `service/FeatureChangeJsonWriter.java` y espejar su formato exacto (devuelve `null` si `json == null`).
6. CREAR `service/ActorSummaryFinder.java` (`@Service`): `ActorSummary find(Long personId)` y `Map<Long, ActorSummary> findAll(Collection<Long> personIds)`; resolver nombres por la `api` de identity (buscar el especialista existente: `git grep -l "class .*PersonNameFinder\|class .*PersonFinder" backend/src/main/java/com/red_escuela/backend/identity/api`; si no hay uno que devuelva nombre completo, crear en `identity/api/PersonNameFinder.java` un especialista concreto `Map<Long,String> findFullNamesByIds(Collection<Long> ids)`). `null` si el id es null.
7. CREAR `usecase/ListPlatformFeaturesUseCase.java` (`List<FeatureDetail> list();`) y `usecase/ListPlatformFeaturesService.java` (`@UseCase`, `@Transactional(readOnly = true)` NO va en el caso de uso: ponerlo en un especialista `service/FeatureDetailReader.java` con `@Transactional(readOnly = true) public List<FeatureDetail> readAll()` que une `PlatformFeatureRepository.findAll()` ordenado por `FeatureCode.ordinal()` con el último log por código y `ActorSummaryFinder`).
8. CREAR `usecase/ListFeatureChangesUseCase.java` (`Page<FeatureChangeEntry> list(FeatureCode code, Pageable pageable);`) + `usecase/ListFeatureChangesService.java` delegando en `service/FeatureChangeEntryReader.java` (`@Transactional(readOnly = true)`).
9. CREAR DTOs en `dto/`: `FeatureDetailResponse(FeatureCode code, boolean enabled, BillingMode mode, long version, LocalDateTime updatedAt, ActorSummaryResponse updatedBy, String lastReason)` con `static of(FeatureDetail)`; `ActorSummaryResponse(Long id, String fullName)`; `FeatureChangeResponse(Long id, FeatureCode code, FeatureStateView before, FeatureStateView after, ActorSummaryResponse actor, FeatureChangeActorKind actorKind, String reason, LocalDateTime changedAt)`.
10. MODIFICAR `controller/PlatformFeatureController.java`: inyectar los dos casos de uso nuevos y agregar
```java
@GetMapping("/platform/features")
public List<FeatureDetailResponse> listFeatures()

@GetMapping("/platform/features/changes")
public Page<FeatureChangeResponse> listFeatureChanges(@RequestParam(required = false) FeatureCode code, @PageableDefault(size = 20) Pageable pageable)
```
La ruta `/platform/features/changes` no choca con `/platform/features/{code}/preview`. Verificar en `config/SecurityConfig.java` que `/platform/**` exige `PLATFORM_ADMIN` (grep `PLATFORM_ADMIN`); si no, agregarlo.
11. MODIFICAR `exception/StaleFeatureVersionException.java`: nuevo constructor `(FeatureCode code, long expected, long actual, ActorSummary changedBy, LocalDateTime changedAt)` y en `service/PlatformFeatureChanger.java` (método `changeFeature`, bloque `expectedVersion != feature.getVersion()`) cargarlos desde `feature.getUpdatedById()` / `feature.getUpdatedAt()` vía `ActorSummaryFinder`. Leer `shared/exception/GlobalExceptionHandler.java` y `ErrorCodeResponse.java` para ver si el cuerpo admite `details`; si no admite, NO extender el contrato global: incluir quién/cuándo en el `message` (`"... cambiado por {fullName} el {changedAt:yyyy-MM-dd HH:mm}"`) y dejarlo anotado como deuda.
12. MODIFICAR `backend/src/test/resources/security/authorization-matrix.csv` (agregar al final, mantener 11 columnas):
```
GET,/platform/features,DENY,DENY,DENY,DENY,DENY,DENY,ALLOW,,
GET,/platform/features/changes,DENY,DENY,DENY,DENY,DENY,DENY,ALLOW,,
```
13. MODIFICAR `contracts/openapi.json` (se regenera con el comando del repo; si es manual, agregar los dos paths con tag `platform`; cambio aditivo, NO lleva `contract-break-approved`).

**4. Tests** (`backend/src/test/java/com/red_escuela/backend/platform/`).
- `controller/PlatformFeatureReadIT.listFeaturesReturnsEightFeaturesWithVersionAndLastReason`: arrange `PLATFORM_ADMIN` + un `PUT` de ANALYTICS; act `GET /platform/features`; assert 8 elementos en orden del enum, ANALYTICS con `version=1`, `lastReason` y `updatedBy.fullName`.
- `controller/PlatformFeatureReadIT.listChangesIsPagedNewestFirstAndFiltersByCode`: 3 cambios; `?code=ANALYTICS&size=1` → 1 elemento y `totalElements` correcto.
- `controller/PlatformFeatureReadIT.staleVersionConflictNamesWhoAndWhen`: dos `PUT` con `If-Match: 0` → 409 `STALE_FEATURE_VERSION` cuyo mensaje contiene el nombre del actor.
- `security`: la matriz existente (`PlatformAdminIsolationTest`, test de matriz) debe pasar con las 2 filas; `directorCannotReadPlatformFeatures` → 403.

**5. Comandos.** `cd backend && ./mvnw -q -Dtest='PlatformFeatureReadIT,PlatformModulesControllerIT,PlatformFeatureChangeIT,PlatformAdminIsolationTest' test` (necesita Docker); luego `./mvnw clean verify`.

**6. Archivos que toca.** `platform/{repository,domain,service,usecase,dto,controller,exception}`, `identity/api` (solo si falta el finder), `authorization-matrix.csv`, `contracts/openapi.json`.

**7. Trampas.** (a) `@Transactional` va en el especialista, no en el caso de uso (D4, regla R10). (b) El código de error sale del nombre de la clase (`StaleFeatureVersionException` → `STALE_FEATURE_VERSION`); no cambiar el nombre o se rompe el catálogo. (c) `FeatureChangeLog.actorPersonId` puede ser `null` (actor `SERVICE`). (d) `ErrorCatalogTest` falla si `docs/api/error-catalog.md` queda desfasado: no hay códigos nuevos acá, pero verificar.

---

## E19-02 — Medios de pago por instituto (backend)

**1. Objetivo y terminado.** El director prende/apaga efectivo, transferencia y pasarela dentro de lo que la plataforma habilitó; el backend rechaza (409) usar un medio apagado. Efectivo = `billing FULL` ∧ `platform_feature` ∧ `institute_setting`. Terminado = IT de rechazo por cada medio + auditoría + matriz.

**2. Prerrequisitos.** Ninguno de código. Migración **V180** (verificar el número, §0.9). Defaults (confirmados por Gabriel 28-oct): efectivo y transferencia prendidos, MP según `payment_gateway_config.mp_enabled` actual (D-226: apagado).

**3. Pasos.**

1. CREAR `backend/src/main/resources/db/migration/V180__institute_setting.sql`:
```sql
create table institute_setting (
    code varchar(40) primary key,
    enabled boolean not null,
    version bigint not null default 0,
    updated_at timestamp(6) not null,
    updated_by_id bigint references person
);

create table institute_setting_change_log (
    id bigint generated by default as identity primary key,
    code varchar(40) not null,
    before_enabled boolean,
    after_enabled boolean not null,
    actor_person_id bigint references person,
    reason varchar(500) not null,
    changed_at timestamp(6) not null
);

create index ix_institute_setting_change_log_changed_at on institute_setting_change_log (changed_at desc, id desc);

insert into institute_setting (code, enabled, version, updated_at) values
    ('PAYMENT_METHOD_CASH', true, 0, now()),
    ('PAYMENT_METHOD_BANK_TRANSFER', true, 0, now()),
    ('PAYMENT_METHOD_GATEWAY', coalesce((select mp_enabled from payment_gateway_config order by id limit 1), false), 0, now()),
    ('BILLING_NOTIFICATIONS', true, 0, now());
```
(`payment_gateway_config.mp_enabled` NO se borra ni se vuelve a leer; la baja de la columna va en una migración posterior.)
2. CREAR `platform/model/InstituteSettingCode.java`: `@NamedInterface("model") public enum InstituteSettingCode { PAYMENT_METHOD_CASH, PAYMENT_METHOD_BANK_TRANSFER, PAYMENT_METHOD_GATEWAY, BILLING_NOTIFICATIONS; public FeatureCode platformFeature() {...} }` (mapea cada uno al `FeatureCode` homónimo).
3. CREAR `platform/model/PaymentMethodCode.java`: `@NamedInterface("model") public enum PaymentMethodCode { CASH, BANK_TRANSFER, GATEWAY }` con `settingCode()` y `featureCode()`.
4. CREAR entidades `platform/entity/InstituteSetting.java` (`@Entity @Table(name="institute_setting")`, `@Id @Enumerated(STRING) InstituteSettingCode code`, `boolean enabled`, `@Version`-NO: usar `long version` manual igual que `PlatformFeature.java`—copiar su patrón), `platform/entity/InstituteSettingChangeLog.java`; repos `platform/repository/InstituteSettingRepository.java` (`@Lock(PESSIMISTIC_WRITE) @Query("select s from InstituteSetting s where s.code = :code") Optional<InstituteSetting> findByCodeForUpdate(InstituteSettingCode code)`) y `InstituteSettingChangeLogRepository.java` (`Page<InstituteSettingChangeLog> findAllByOrderByChangedAtDescIdDesc(Pageable)`). Usar `@Builder + @NoArgsConstructor + @AllArgsConstructor` (regla de entidades JPA del repo).
5. CREAR `platform/domain/InstituteSettingsSnapshot.java` (record inmutable `Map<InstituteSettingCode, Boolean>`; `boolean isEnabled(InstituteSettingCode)`), y `platform/infrastructure/InstituteSettingsSnapshotHolder.java` espejando `FeatureSnapshotHolder.java`/`FeatureSnapshotLoader.java` (AtomicReference, carga al arrancar, refresh `afterCommit`, TTL 30 s como red ante réplicas). Leer esos dos archivos antes y copiar el mecanismo.
6. CREAR `platform/api/PaymentMethodAvailability.java` (`@Component`):
```java
public boolean isAvailable(PaymentMethodCode code)
public List<PaymentMethodStatus> statusOfAll()
public record PaymentMethodStatus(PaymentMethodCode code, boolean platformEnabled, boolean instituteEnabled, boolean effective) {}
```
`effective = billingMode == FULL && featureSnapshot.isEnabled(code.featureCode()) && instituteSnapshot.isEnabled(code.settingCode())`. (Pagar requiere FULL; en MIRROR no hay pago.)
7. CREAR `platform/api/BillingNotificationsPolicy.java` (`@Component`): `boolean areBillingNotificationsEffective()` = FULL ∧ `FeatureCode.BILLING_NOTIFICATIONS` ∧ `InstituteSettingCode.BILLING_NOTIFICATIONS`. (Lo consume E19-03.)
8. CREAR `platform/service/InstituteSettingChanger.java` (`@Service`, `@Transactional`) copiando la estructura de `PlatformFeatureChanger.java`: `InstituteSettingState change(InstituteSettingCode code, boolean enabled, Long expectedVersion, String reason)`; valida motivo con `FeatureChangeReasonValidator`; `findByCodeForUpdate`; `StaleFeatureVersionException`-equivalente → reutilizar `StaleFeatureVersionException` NO (tipo `FeatureCode`): crear `exception/StaleInstituteSettingVersionException extends ConflictException`; no-op → `exception/InstituteSettingAlreadyInRequestedStateException extends ConflictException`; escribe `InstituteSettingChangeLog`; refresh del snapshot afterCommit.
   Regla D-481 dentro del changer, solo al apagar un medio digital (`BANK_TRANSFER` o `GATEWAY`): si tras apagar no queda ningún medio digital efectivo y `OnlinePaymentDependencyPort.countOpenOnlineDependencies() > 0` → `exception/LastDigitalPaymentMethodRequiredException extends ConflictException` (código `LAST_DIGITAL_PAYMENT_METHOD_REQUIRED`).
9. CREAR `shared/module/OnlinePaymentDependencyPort.java`: `public interface OnlinePaymentDependencyPort { long countOpenOnlineDependencies(); }` (R7: la implementa billing). Implementación `billing/api/OpenOnlineInvoicesCounter.java` (`@Component implements OnlinePaymentDependencyPort`): cuenta facturas abiertas con pasarela/transferencia pendiente (consulta a `InvoiceRepository`; localizar el estado "abierta online" leyendo `billing/invoice/domain/Invoice.java` y D-254/D-317 en `docs/billing/decision-registry.md`).
10. CREAR use cases en `platform/usecase/settings/`: `GetInstituteSettingsUseCase/Service`, `ChangePaymentMethodSettingUseCase/Service`, `ChangeBillingNotificationsSettingUseCase/Service`, `ListInstituteSettingChangesUseCase/Service`, `GetMyPaymentMethodsUseCase/Service`.
11. CREAR DTOs en `platform/dto/`:
```java
public record InstituteSettingsResponse(List<PaymentMethodSettingResponse> paymentMethods, BillingNotificationsSettingResponse billingNotifications) {}
public record PaymentMethodSettingResponse(PaymentMethodCode code, boolean platformEnabled, boolean enabled, boolean effective, long version) {}
public record BillingNotificationsSettingResponse(boolean platformEnabled, boolean enabled, boolean effective, long version) {}
public record ChangeInstituteSettingRequest(@NotNull Boolean enabled, @NotBlank @Size(min = FeatureChangeReasonValidator.MIN_LENGTH, max = FeatureChangeReasonValidator.MAX_LENGTH) String reason) {}
public record MyPaymentMethodResponse(PaymentMethodCode code, boolean available) {}
public record InstituteSettingChangeResponse(Long id, InstituteSettingCode code, Boolean before, boolean after, ActorSummaryResponse actor, String reason, LocalDateTime changedAt) {}
```
`ActorSummaryResponse` viene de E19-01; si E19-01 no entró aún, crearlo igual en este paquete (idéntico) y que el segundo en mergear resuelva el conflicto.
12. CREAR `platform/controller/InstituteSettingsController.java`:
```
GET  /institute-settings                                  -> InstituteSettingsResponse        @PreAuthorize("hasAnyRole('ADMINISTRATIVO','DIRECTOR')")
PUT  /institute-settings/payment-methods/{code}           -> PaymentMethodSettingResponse     @PreAuthorize("hasRole('DIRECTOR')")  header If-Match opcional
PUT  /institute-settings/billing-notifications            -> BillingNotificationsSettingResponse @PreAuthorize("hasRole('DIRECTOR')")
GET  /institute-settings/audit                            -> Page<InstituteSettingChangeResponse> @PreAuthorize("hasRole('DIRECTOR')")
```
y `platform/controller/MyPaymentMethodsController.java`: `GET /me/payment-methods -> List<MyPaymentMethodResponse>` (cualquier autenticado salvo `PLATFORM_ADMIN`, D-484: `@PreAuthorize("hasAnyRole('ALUMNO','DOCENTE','PRECEPTOR','ADMINISTRATIVO','DIRECTOR')")`).
13. CREAR `billing/exception/PaymentMethodUnavailableException.java` (`extends ConflictException`, mensaje `"El medio de pago " + code + " no está disponible"`; código `PAYMENT_METHOD_UNAVAILABLE`).
14. MODIFICAR puntos de aplicación en billing (inyectar `PaymentMethodAvailability`, lanzar `PaymentMethodUnavailableException` si `!isAvailable(...)` al inicio):
    - efectivo: el caso de uso detrás de `POST /students/{id}/cash-payments` (`billing/payment/controller/StudentPaymentController.java`) → `PaymentMethodCode.CASH`;
    - transferencia: casos de uso detrás de `POST /me/bank-transfer-receipts` y `POST /students/{id}/bank-transfer-receipts` (`billing/payment/controller/BankTransferReceiptSubmissionController.java`) → `BANK_TRANSFER`. NO tocar aprobar/rechazar comprobantes ya presentados (D-480: lo en curso se termina de procesar);
    - pasarela: `PaymentGatewayRegistry.isEnabledByConfiguration` → `return code == PaymentGatewayCode.MERCADO_PAGO && paymentMethodAvailability.isAvailable(PaymentMethodCode.GATEWAY);` (quitar la dependencia de `PaymentGatewayConfigRepository` de ese método; el constructor conserva el repo solo si otro método lo usa). `POST /me/invoices/{id}/mp-preference` ya cae en `PaymentGatewayUnavailableException` por la política D-226; NO tocar el webhook (`MpWebhookController`, excepción D-485).
15. MODIFICAR `billing/usecase/paymentgateway/UpdatePaymentGatewayConfigService.java`: eliminar el bloque `if (request.mpEnabled() != null) { config.setMpEnabled(...) }`; `UpdatePaymentGatewayConfigRequest.mpEnabled` queda en el DTO marcado `@Deprecated` (se ignora); `PaymentGatewayConfigResponse.mpEnabled` se llena desde `PaymentMethodAvailability` (`GATEWAY` → `instituteEnabled`). Ajustar `PaymentGatewayConfigChangeRecorder` si lee `mpEnabled` del snapshot (`billing/operation/PaymentGatewayConfigSnapshot.java`): grabar el valor actual sin cambio.
16. Matriz `authorization-matrix.csv` (agregar):
```
GET,/institute-settings,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,
PUT,/institute-settings/payment-methods/{code},DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,
PUT,/institute-settings/billing-notifications,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,
GET,/institute-settings/audit,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,
GET,/me/payment-methods,DENY,ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,DENY,,
```
(Para `PLATFORM_ADMIN`: DENY — recibe la configuración por `GET /platform/features`; ver Q-B.)
17. Catálogo de errores: ejecutar `ErrorCatalogTest` y copiar al final de la sección correspondiente de `docs/api/error-catalog.md` las filas (formato `| CODE | retryable | Clase | módulo |`):
```
| `PAYMENT_METHOD_UNAVAILABLE` | no | `PaymentMethodUnavailableException` | billing |
| `LAST_DIGITAL_PAYMENT_METHOD_REQUIRED` | no | `LastDigitalPaymentMethodRequiredException` | platform |
| `STALE_INSTITUTE_SETTING_VERSION` | no | `StaleInstituteSettingVersionException` | platform |
| `INSTITUTE_SETTING_ALREADY_IN_REQUESTED_STATE` | no | `InstituteSettingAlreadyInRequestedStateException` | platform |
```
18. Request/response ejemplo `PUT /institute-settings/payment-methods/BANK_TRANSFER`: `{"enabled": false, "reason": "El instituto solo cobra en efectivo"}` → 200 `{"code":"BANK_TRANSFER","platformEnabled":true,"enabled":false,"effective":false,"version":1}`; con medio digital único y facturas online abiertas → 409 `LAST_DIGITAL_PAYMENT_METHOD_REQUIRED`.

**4. Tests** (nombres exactos).
- `platform/service/InstituteSettingChangerIT`: `directorDisablesBankTransferAndAuditRowIsWritten`, `disablingLastDigitalMethodWithOpenOnlineInvoicesIsRejected`, `staleVersionIsRejected`, `reasonShorterThanMinimumIsRejected`.
- `platform/api/PaymentMethodAvailabilityTest`: `methodIsEffectiveOnlyWhenBillingFullAndPlatformAndInstituteEnabled` (tabla de 3 modos × 2 × 2).
- `billing/payment/PaymentMethodEnforcementIT`: `cashPaymentIsRejectedWhenCashMethodIsDisabled`, `bankTransferReceiptSubmissionIsRejectedWhenTransferIsDisabled`, `staffBankTransferSubmissionIsRejectedWhenTransferIsDisabled`, `pendingReceiptCanStillBeApprovedAfterTransferIsDisabled`, `mpPreferenceIsRejectedWhenGatewayIsDisabledByInstitute`, `mpWebhookStillStoresEventWhenGatewayIsDisabled`.
- `billing/controller/PaymentGatewayConfigIgnoresMpEnabledIT.putPaymentConfigDoesNotChangeGatewayAvailability`.
- `platform/controller/InstituteSettingsControllerIT`: `administrativoReadsButCannotWrite`, `alumnoGetsMyPaymentMethodsFromEffectiveState`, `platformAdminGets403OnInstituteSettings`.
- Matriz de autorización pasa con las 5 filas.

**5. Comandos.** `cd backend && ./mvnw -q -Dtest='InstituteSettingChangerIT,PaymentMethodAvailabilityTest,PaymentMethodEnforcementIT,InstituteSettingsControllerIT,ErrorCatalogTest,ModularityTest' test`; después `./mvnw clean verify`.

**6. Archivos que toca.** `platform/*` (model, entity, repository, domain, infrastructure, api, service, usecase, dto, controller, exception), `shared/module/OnlinePaymentDependencyPort.java`, `billing/api/OpenOnlineInvoicesCounter.java`, `billing/payment/gateway/PaymentGatewayRegistry.java`, casos de uso de efectivo y transferencia, `billing/usecase/paymentgateway/UpdatePaymentGatewayConfigService.java`, DTOs de payment-config, `V180__institute_setting.sql`, matriz, `docs/api/error-catalog.md`, `contracts/openapi.json`.

**7. Trampas.** (a) `platform` no puede importar `billing`: por eso el puerto invertido en `shared.module`. (b) `billing` importa `platform.api` y `platform.model` (ambos `@NamedInterface`): confirmar con `ModularityTest` que billing > platform en las capas; si el test marca violación nueva, NO congelarla: mover los tipos a `shared.module`. (c) `mp_enabled` hoy puede estar en `true` en el demo: la migración lo copia, por eso el `coalesce`. (d) La baja del hueco de `ADMINISTRATIVO` ya está hecha; no reintroducirla. (e) `contract` OpenAPI: `mpEnabled` sigue en el request (deprecado) para no romper.

---

## E19-03 — Notificaciones de facturación por familia (backend)

**1. Objetivo y terminado.** Con billing ≠ FULL, o con el switch del director apagado, no se genera ninguna notificación de la familia BILLING (in-app ni mail); las académicas siguen siempre. Terminado = test parametrizado sobre los 37 `NotificationType` y 2 ITs de despacho.

**2. Prerrequisitos.** E19-02 (usa `BillingNotificationsPolicy`). Sin migración.

**3. Pasos** (`notification/`).
1. CREAR `notification/entity/NotificationFamily.java`: `public enum NotificationFamily { ACADEMIC, BILLING }`.
2. MODIFICAR `notification/entity/NotificationType.java`: cada constante recibe familia; agregar `public NotificationFamily family()`. Clasificación (medida el 31-oct por productor/listener): BILLING = `SUSPENSION_LIFTED`, `PAYMENT_RECEIPT_APPROVED`, `PAYMENT_RECEIPT_REJECTED`, `ENROLLMENT_FEE_EXEMPTION_GRANTED`, `ENROLLMENT_FEE_EXEMPTION_REVOKED`, `LATE_PAYMENT_SETTINGS_CREATED`, `AUTHORIZATION_REQUESTED`, `AUTHORIZATION_REQUEST_EXPIRED`, `CONFIGURATION_CHANGE_APPROVED`, `CONFIGURATION_CHANGE_REJECTED`, `CONFIGURATION_VERSION_CANCELLED`, `PROGRAM_ENROLLMENT_STALLED`, `PAYMENT_LEFT_AS_ACCOUNT_CREDIT`, `GATEWAY_PAYMENT_WITH_GATEWAY_OFF`, `PAYMENT_RECEIPT_APPLIED_TO_OLDER_DEBT`, `PAYMENT_CHARGED_BACK` y todo valor restante cuyo único productor esté en `billing/` (listar con `git grep -n "NotificationType\.<VALOR>" backend/src/main`). ACADEMIC = `SECTION_EVAL_CONFIG_*`, `ATTENDANCE_CHANGE_REQUEST_*`, `GRADUATION_REQUEST_*`, `DIRECTOR_APPROVAL_REQUEST_*`, `COURSE_WAITLIST_EXPIRED`, `ANNOUNCEMENT_*`, `PROGRAM_APPLICATION_APPROVED`. Los 37 valores tienen que quedar clasificados (el enum no tiene default).
3. MODIFICAR `notification/delivery/domain/DeliveryCategory.java`: `COLLECTION_REMINDER` → familia BILLING (`family()`).
4. CREAR `notification/service/NotificationFamilyGate.java` (`@Service`): `boolean isAllowed(NotificationFamily family)` → `family == ACADEMIC || billingNotificationsPolicy.areBillingNotificationsEffective()`; registra `Counter notification_suppressed_total{family,type}` (Micrometer `MeterRegistry`) y log `INFO notification_suppressed family=… type=…` en `boolean allowOrSuppress(NotificationType type)`.
5. MODIFICAR puntos de corte: (a) `notification/NotificationDispatcher.java` método `onDomainNotificationEvent`: `if (!familyGate.allowOrSuppress(event.type())) return;` (leer `DomainNotificationEvent` para el accesor real del tipo); (b) los dos productores de mail `CollectionReminderNotificationListener` (`:68`) y `PostWithdrawalSummaryNotificationListener` (`:42`): antes de armar el `DeliveryEnvelope` consultar `allowOrSuppress`/`isAllowed(DeliveryCategory.family())`; (c) `EmailDispatchPlanningService` (`:131`, conteo por categoría): excluir categorías de familia suprimida.
6. Sin cola diferida: lo suprimido se descarta (D-482). Documentar en la nota de Épica 19, no en código.

**4. Tests.** `notification/entity/NotificationTypeFamilyTest.everyNotificationTypeDeclaresAFamily`, `billingFamilyTypesAreExactlyThoseProducedByBillingModule` (lista fija esperada); `notification/NotificationFamilyGateIT`: `billingNotificationIsSuppressedWhenBillingModeIsMirror`, `billingNotificationIsSuppressedWhenDirectorSwitchIsOff`, `academicNotificationIsDeliveredWhenBillingIsOff`, `suppressionIncrementsCounterWithFamilyAndType`; `notification/CollectionReminderSuppressionIT.noEnvelopeIsPlannedWhenBillingNotificationsAreOff`.

**5. Comandos.** `cd backend && ./mvnw -q -Dtest='NotificationTypeFamilyTest,NotificationFamilyGateIT,CollectionReminderSuppressionIT,ModularityTest' test`; `./mvnw clean verify`.

**6. Archivos que toca.** `notification/{entity,delivery,service}`, `NotificationDispatcher.java`, 2 listeners, `EmailDispatchPlanningService.java`.

**7. Trampas.** `PROGRAM_APPLICATION_APPROVED` es ACADEMIC pero su texto menciona el pago: con billing ≠ FULL el párrafo de pago no debe aparecer (localizar en el productor y condicionarlo con `BillingModeGate`). `ENROLLMENT_FEE_EXEMPTION_*` lo emite enrollment pero es de matrícula (BILLING). `notification` está sobre `platform` en capas: la dependencia a `platform.api` va hacia abajo (válida).

---

## E19-04 — Catálogo público sin precios con billing apagado (backend)

**1. Objetivo y terminado.** Con billing en `OFF` (y `MIRROR`, ver Q-E) los endpoints públicos de catálogo no devuelven precios, CBU/alias ni avisos de cuotas/mora. Terminado = IT por modo.

**2. Prerrequisitos.** Ninguno. Sin migración.

**3. Pasos.**
1. Localizar: `git grep -ln "/public/" backend/src/main/java | grep controller` y `git grep -n "price\|cbu\|alias" backend/src/main/java/com/red_escuela/backend/*/dto/*Public*` para listar los DTOs públicos con campos monetarios/bancarios (catálogo de ofertas; datos de pago del instituto).
2. En cada caso de uso/ensamblador del catálogo, inyectar `BillingModeGate` (`platform.api`) y, si `!allows(BillingMode.FULL)`, devolver los campos como `null` (los DTOs deben declarar esos campos `@Schema(nullable = true)`; el frontend ya debe tolerar `null`) — NO filtrar en el controller.
3. Contrato: los campos pasan a nullable en `contracts/openapi.json` (cambio de nulabilidad = revisar `frontend/src/test/contract/contract-baseline.json`; si el verificador marca ruptura, pedir autorización explícita del usuario para `contract-break-approved`).
4. Frontend: las tarjetas del catálogo (`frontend/src/features/enrollment/...` o `workspace`; localizar con `git grep -ln "usePublic\|/public/" frontend/src`) ocultan el bloque de precio si `price == null`.

**4. Tests.** `PublicCatalogBillingModeIT`: `catalogHidesPricesWhenBillingIsOff`, `catalogHidesBankDataWhenBillingIsOff`, `catalogShowsPricesWhenBillingIsFull`, `publicModulesStillReportsBillingEnabledFlag`. Front: `PublicCatalog.test.jsx` — `doesNotRenderPriceWhenPriceIsNull`.

**5. Comandos.** `./mvnw -q -Dtest='PublicCatalogBillingModeIT' test`; `npm run test -- PublicCatalog`.

**6. Archivos que toca.** Los controllers/casos de uso públicos hallados en el paso 1, sus DTOs, `contracts/openapi.json`, 1–2 componentes de front.

**7. Trampas.** El gate lee snapshot en memoria: en ITs forzar el modo con el helper que usa `PlatformFeatureChangeIT` (no escribir la tabla a mano sin refrescar el holder). Los endpoints públicos no tienen sesión: no usar `CurrentPersonService`.

---

## E19-05 — Cohortes al lado académico (backend, refactor)

**1. Objetivo y terminado.** `ProgramCohort` y su alta/listado salen de `billing` a `academicstructure`; con billing OFF se pueden crear/listar cohortes y inscribirse a carreras; en billing queda `ProgramYearBillingTemplate`. Terminado = `ModularityTest` con menos violaciones que antes (línea base reducida) y IT con billing OFF en verde.

**2. Prerrequisitos.** Que los PRs de billing en vuelo estén mergeados (decisión 31-oct, Q8). Sin migración (los nombres de tabla no cambian). Destino recomendado: `academicstructure` (Q-C).

**3. Pasos** (comando base: `git mv`, luego ajustar `package` e imports; sin cambiar comportamiento).
1. `git mv billing/entity/ProgramCohort.java academicstructure/entity/ProgramCohort.java` y anotarla `@NamedInterface("model")` (la referencian enrollment y billing por relación JPA).
2. `billing/repository/ProgramCohortRepository.java` → `academicstructure/repository/`; `billing/service/ProgramCohortService.java` → `academicstructure/service/`; exponer lo que enrollment/billing necesiten por `academicstructure/api/ProgramCohortFinder.java` (especialista concreto, sin interfaz; ADR 0002) devolviendo `ProgramCohortView(Long id, Long programId, Integer year, LocalDate admissionOpensOn, LocalDate admissionClosesOn)` (ajustar campos a la entidad real).
3. `billing/usecase/cohort/{CreateProgramCohort,ListProgramCohortsForProgram,ListProgramCohortsForTemplate}{UseCase,Service}.java` → `academicstructure/usecase/cohort/` (`ListProgramCohortsForTemplate` depende de `ProgramYearBillingTemplate`: queda en billing como `billing/usecase/cohort/ListProgramCohortsForTemplate*` y usa `ProgramCohortFinder`).
4. DTOs `CreateProgramCohortRequest`, `ProgramCohortCatalogResponse`, `ProgramCohortResponse` y `ProgramCohortNotFoundException` → `academicstructure/dto|exception/`. Código de error `PROGRAM_COHORT_NOT_FOUND` no cambia (se deriva del nombre de clase); actualizar la columna de módulo en `docs/api/error-catalog.md` (`billing` → `academicstructure`).
5. Controller de cohortes: localizar con `git grep -ln "ProgramCohort" backend/src/main/java | grep controller`; moverlo a `academicstructure/controller/`, mantener las rutas, quitar `@RequiresModule` de los endpoints de cohorte (siguen con sus `@PreAuthorize`). Filas de la matriz: mismas rutas, sin cambios.
6. Actualizar imports en enrollment (4 usos de `ProgramCohort`, 1 de `ProgramCohortService`, 1 de `ProgramCohortRepository`, `CohortAdmissionWindowClosedException`) y en `billing/discount` (`CohortEntry*`, `CohortPromotion*`).
7. `backend/src/test/resources/modulith-baseline/`: regenerar con el procedimiento de `docs/context/modules.md` (sección "Línea base y ModularityTest"); la línea base solo puede **bajar**.
8. Tests existentes: mover `billing/service/ProgramCohortBillingTest.java` a `academicstructure/service/` si su cuerpo no usa billing; si usa plantillas, queda en billing.

**4. Tests.** `academicstructure/controller/ProgramCohortBillingOffIT`: `cohortCanBeCreatedWhenBillingIsOff`, `cohortsAreListedWhenBillingIsOff`, `programEnrollmentDoesNotRequireBillingTemplateWhenBillingIsOff` (este último puede fallar hasta E19-06: marcarlo ahí). Más `ModularityTest` y `ViolationSnapshotTest`.

**5. Comandos.** `cd backend && ./mvnw -q -Dtest='ProgramCohort*,ModularityTest,ViolationSnapshotTest' test`; `./mvnw clean verify`.

**6. Archivos que toca.** ~20 archivos movidos (lista exacta con `git grep -l "ProgramCohort" backend/src`), baseline de Modulith, `error-catalog.md`.

**7. Trampas.** Hacerlo en un solo commit de "mover + imports" separado de cualquier cambio de lógica. `ProgramYearBillingTemplate` NO se mueve. `ProgramCohort` tiene relaciones con billing (descuentos de cohorte): si la entidad referencia tipos de billing, la dependencia queda invertida → cortarla con id plano (cambia mapping, no tabla) y reportar; si excede 100k tokens, parar y reportar.

---

## E19-06 — Enrollment funciona con billing OFF (backend)

**1. Objetivo y terminado.** Con billing en `OFF`, inscribirse a cursos y carreras, bajas y lista de espera funcionan sin tocar ningún servicio de billing. Terminado = IT `EnrollmentWithBillingOffIT` en verde y los imports `billing.*` de enrollment reducidos a `billing.api`/`billing.events`.

**2. Prerrequisitos.** E19-05. Sin migración.

**3. Pasos (guiados por test).**
1. CREAR primero `enrollment/EnrollmentWithBillingOffIT` (nombres abajo) forzando modo OFF; correrlo y anotar qué rompe. El inventario de acoplamientos (imports `billing.*` en enrollment, medido): `EnrollmentFeeRequirementService` (5) + `EnrollmentFeeRequirementScope` + `InvalidEnrollmentFeeConfigurationException`; `ProgramYearBillingTemplate` (4) + repo (2) + `ProgramYearBillingTemplateNotFoundException`/`MismatchException` (2+2) + `ProgramEnrollmentBillingSetup` + `AdvanceBillingYearRequest`; `Invoice` (4), `InvoiceQueryService` (3), `InvoiceRepository` (2), `InvoiceResponse` (2), `CreateAdHocInvoiceRequest` (2) + dos `CreateAdHocInvoiceFor*EnrollmentUseCase`, `InvoiceIssuingService`, `InvoiceIssuingRequestFactory`, `InvoiceIssuingResult`, `ProgramAdmissionInvoiceIssuer`, `FeeType`; `AdmissionInvoicePaidEvent` (3); `BankTransferReceipt(Status)` (3) + `SubmitCourseAdmissionReceiptUseCase`; `PendingDebtException` (2), `ChargeRejectedException`, `EnrollmentPaymentStatus`, y los ya portados `EnrollmentDebtGuard`, `EnrollmentPaymentStandingQuery/View`, `AdmissionReceiptLookup/Summary`.
2. Patrón (ADR 0002): enrollment está debajo de billing en las capas, así que lo que enrollment necesita de billing se declara como `*Port` en `enrollment/api/` (R7) y lo implementa billing en `billing/api/` consultando `BillingModeGate`; con modo < FULL la implementación devuelve el valor neutro (Null Object). Puertos a crear (firmas a ajustar leyendo el call site real; son la forma mínima, no inventan comportamiento):
```java
package com.red_escuela.backend.enrollment.api;
public interface EnrollmentFeePort {
    void requireFeeCoverage(Long studentId, EnrollmentFeeTarget target);
}
public interface ProgramEnrollmentBillingPort {
    void setUpBillingForProgramEnrollment(Long programEnrollmentId, Long cohortId);
    void advanceBillingYear(Long programEnrollmentId, Integer year);
}
public interface AdmissionChargePort {
    Optional<Long> issueAdmissionCharge(Long enrollmentId, EnrollmentFeeTarget target);
}
public record EnrollmentFeeTarget(String kind, Long targetId) {}
```
   Implementaciones: `billing/api/BillingEnrollmentFeeAdapter.java`, `BillingProgramEnrollmentAdapter.java`, `BillingAdmissionChargeAdapter.java` (`@Component implements …Port`); con `!billingModeGate.allows(BillingMode.FULL)`: `requireFeeCoverage` no hace nada (matrícula no exigida: D-479/Q2 31-oct), `setUpBillingForProgramEnrollment`/`advanceBillingYear` no hacen nada, `issueAdmissionCharge` devuelve `Optional.empty()`.
3. Sustituir en los servicios de enrollment cada llamada directa por el puerto; mover `AdmissionInvoicePaidEvent` a `billing/events/` (`@NamedInterface("events")`) con ids planos si hoy lleva entidades.
4. Los servicios de enrollment que escuchan eventos de billing (`CourseEnrollmentAdmissionPaymentListener`, `ProgramEnrollmentAdmissionPaymentListener`) siguen igual: sin billing no hay evento.
5. `AdmissionEnrollmentStalledJob` (`enrollment/service/`): con billing ≠ FULL no avisa "espera de pago"; condicionar con `BillingModeGate`. `CourseEnrollmentWaitlistExpiryJob` sigue corriendo sin reembolso (decisión 28-oct).
6. Regenerar línea base Modulith (solo baja). Agregar ArchUnit negativo: `enrollmentDoesNotImportBillingInternalTypes` (con `FreezingArchRule`, como R1–R10 de `docs/context/modules.md`), con fixture negativo.

**4. Tests** (`enrollment/EnrollmentWithBillingOffIT`): `courseEnrollmentSucceedsWithoutFeeWhenBillingIsOff`, `programEnrollmentSucceedsWithoutBillingTemplateWhenBillingIsOff`, `programWithdrawalDoesNotTouchBillingWhenBillingIsOff`, `admissionStalledJobDoesNotNotifyWhenBillingIsOff`, `waitlistExpiryRunsWithoutRefundWhenBillingIsOff`, `enrollmentFeeIsRequiredAgainWhenBillingIsFull`; adaptadores: `BillingEnrollmentFeeAdapterTest.returnsNeutralValueWhenBillingIsNotFull`.

**5. Comandos.** `cd backend && ./mvnw -q -Dtest='EnrollmentWithBillingOffIT,BillingEnrollmentFeeAdapterTest,ModularityTest,CourseEnrollment*,ProgramEnrollment*' test`; `./mvnw clean verify`.

**6. Archivos que toca.** `enrollment/service/*`, `enrollment/usecase/*`, `enrollment/api/*Port.java` (nuevos), `billing/api/*Adapter.java` (nuevos), `billing/events/AdmissionInvoicePaidEvent.java`, baseline Modulith, ArchUnit.

**7. Trampas.** Tope 100k: si los puertos no entran, entregar primero `EnrollmentFeePort` + test y reportar el resto como E19-06b. No cambiar comportamiento en FULL (los ITs de billing existentes tienen que seguir pasando sin tocarse). Graduation ya está cubierto por `GraduationDebtGate`; sus 3 imports de billing van hacia arriba en capas (billing < graduation), son válidos.

---

## E19-07 — Front: `useMyModules` y ocultamiento por módulo

**1. Objetivo y terminado.** Menús y rutas de billing/analytics se ocultan según `GET /me/modules`; una ruta oculta redirige al inicio del rol; el backend sigue siendo el control real. Terminado = tests de gating y de `billingAccess` actualizados en verde.

**2. Prerrequisitos.** Ninguno. Sin migración.

**3. Pasos** (`frontend/src/`).
1. CREAR `hooks/useMyModules.js`:
```js
import { useQuery } from '@tanstack/react-query';
import { apiFetch } from '@/api/client';

export const MY_MODULES_KEY = ['me', 'modules'];

export function useMyModules() {
  return useQuery({
    queryKey: MY_MODULES_KEY,
    queryFn: () => apiFetch('/me/modules'),
    staleTime: 60_000,
    refetchOnWindowFocus: true,
  });
}
```
2. CREAR `lib/modules.js`:
```js
const ORDER = { OFF: 0, MIRROR: 1, FULL: 2 };
export const modeAtLeast = (mode, minMode) => (ORDER[mode] ?? 0) >= ORDER[minMode];
export const isModuleVisible = (modules, gate) => {
  if (!modules || !gate) return true;
  if (gate.module === 'billing') return modeAtLeast(modules.billing.mode, gate.minMode ?? 'MIRROR');
  if (gate.module === 'analytics') return modules.analytics.enabled;
  if (gate.module === 'fiscalInvoicing') return modules.fiscalInvoicing.enabled;
  return true;
};
```
   (mientras `modules` carga: visible=true para no parpadear; si la query falla: visible=true y el backend decide.)
3. CREAR `routes/moduleGating.js`: `export const PAGE_GATES = { facturacion: { module: 'billing', minMode: 'MIRROR' }, financiero: { module: 'billing', minMode: 'MIRROR' }, descuentos: { module: 'billing', minMode: 'FULL' }, 'recordatorios-de-pago': { module: 'billing', minMode: 'FULL' }, 'emision-mensual': { module: 'billing', minMode: 'FULL' }, 'corridas-de-facturacion': { module: 'billing', minMode: 'FULL' } };` y completar con las páginas de alumno (Pagos) y analytics: `git grep -n "'pagos'\|analytics\|'mis-pagos'" frontend/src/routes/roleConfig.js frontend/src/layouts`; el `minMode` de cada página = el mínimo de su `GET` principal según `@RequiresModule` en backend (comprobar con `git grep -n "RequiresModule" backend/.../<Controller>.java`).
4. CREAR `routes/ModuleGate.jsx`: `export function ModuleGate({ gate, home, children })` usa `useMyModules`; si `!isModuleVisible(...)` → `<Navigate to={home} replace />`.
5. MODIFICAR `routes/AppRouter.jsx`: al montar rutas de rol, si `PAGE_GATES[route.path]` existe, envolver `route.element` con `<ModuleGate gate=… home={`/${role}/inicio`} />` (leer el archivo primero; las rutas están en `featureRoutes.jsx` como `{ roles, path, element }`).
6. MODIFICAR `layouts/DirectorLayout.jsx`, `AdministrativoLayout.jsx`, `AlumnoLayout.jsx` (+ `components/Sidebar.jsx`/`TopHeader.jsx` si el filtrado conviene ahí): `const visibleItems = ITEMS.filter(i => isModuleVisible(modules, PAGE_GATES[i.to.split('/').pop()]));` pasando `visibleItems` a `RoleShell`.
7. Invalidar al cambiar el modo: en `features/platform/hooks/` (E19-08) las mutaciones llaman `queryClient.invalidateQueries({ queryKey: MY_MODULES_KEY })`. En `PlatformLayout.jsx` NO se usa el gating (el admin de plataforma no tiene `/me/modules`, D-484).
8. Bloques dentro de pantallas (botones de pago, "Pagos" del alumno): usar `useMyModules().data.paymentMethods` para armar botones; el backend rechaza igual (E19-02).

**4. Tests** (Vitest).
- `lib/modules.test.js`: `modeAtLeastOrdersOffMirrorFull`, `moduleIsVisibleWhileModulesAreLoading`, `analyticsFollowsEnabledFlag`.
- `routes/moduleGating.test.jsx`: `directorMenuHidesBillingPagesWhenModeIsOff`, `directorMenuShowsReadPagesWhenModeIsMirror`, `directorMenuShowsEmissionPageWhenModeIsFull`, `hiddenRouteRedirectsToRoleHome`.
- MODIFICAR `routes/billingAccess.test.jsx` para fijar `useMyModules` en FULL (MSW `HttpResponse.json` para `/me/modules`) y mantener el orden del menú administrativo.
- Cuidar `routes/__snapshots__/routeTable.test.jsx.snap` (no cambia: el gating es de render, no de tabla).

**5. Comandos.** `cd frontend && npm run lint && npm run test -- moduleGating modules billingAccess AppRouter && npm run build`.

**6. Archivos que toca.** `hooks/useMyModules.js`, `lib/modules.js`, `routes/{moduleGating.js,ModuleGate.jsx,AppRouter.jsx}`, 3 layouts, 3 tests.

**7. Trampas.** `AppRouter.test.jsx` hace MSW de `/auth/me` (línea ~63): agregar el handler de `/me/modules` a su setup compartido o todos los tests de router fallan por request sin handler. Cumplir `docs/context/frontend.md` y `components.md` (leer páginas similares antes de escribir; UI en castellano).

---

## E19-08 — Front: consola "Plataforma · Módulos" y Auditoría

**1. Objetivo y terminado.** `PLATFORM_ADMIN` ve cada módulo/feature con su estado, cambia el modo de facturación con asistente de 2 pasos (Impacto, Confirmar) y consulta la auditoría. Terminado = pantalla igual al mockup aprobado, tests de hooks/página en verde.

**2. Prerrequisitos.** E19-01 (endpoints de lectura), E19-07 (`MY_MODULES_KEY`), **mockup [[Plataforma · Módulos]] aprobado por Gabriel y revisado por `ux-advisor`** (hoy "en revisión": no codificar antes). Reglas: poco texto, explicaciones en tooltip, tabla Hoy/Nuevo/Diferencia, montos sin `font-mono`, shadcn por CLI (`npx shadcn add <componente>`), componentes reales (`docs/context/components.md`).

**3. Pasos** (`frontend/src/features/platform/`).
1. CREAR `hooks/usePlatformFeatures.js`: `PLATFORM_FEATURES_KEY = ['platform','features']`; `useQuery(() => apiFetch('/platform/features'))`.
2. CREAR `hooks/useFeatureChanges.js`: `useQuery` con `queryKey: ['platform','feature-changes', {code, page}]`, `apiFetch(`/platform/features/changes?${params}`)`.
3. CREAR `hooks/useBillingTransitionPreview.js`: `useMutation(({ target }) => apiFetch(`/platform/features/BILLING/preview?target=${target}`))` (el preview es `GET`; usar `useQuery` con `enabled` si el asistente lo dispara al elegir destino). Respuesta: `{code,currentMode,targetMode,currentVersion,impact:{openInvoices,overdueInvoices,pendingDraftInvoices,invoicesAwaitingPayment,invoicesUnderPaymentReview,paymentsPendingReconciliation,refundsInProgress,runsInProgress,scheduledJobs[]},confirmationToken,confirmationExpiresAt}`.
4. CREAR `hooks/useChangeFeature.js` (`useMutation`): `apiFetch(`/platform/features/${code}`, { method: 'PUT', headers: { 'If-Match': String(version) }, body: JSON.stringify({ enabled, mode, reason, previewConfirmationToken }) })`; `onSuccess` invalida `PLATFORM_FEATURES_KEY`, `['platform','feature-changes']` y `MY_MODULES_KEY`. Manejo de 409: `STALE_FEATURE_VERSION` → botón "Ver estado actual" (refetch + conserva el motivo); `INVALID_TRANSITION_CONFIRMATION` / token vencido → vuelve al paso Impacto conservando el motivo; `INVALID_BILLING_MODE_TRANSITION` / `FEATURE_ALREADY_IN_REQUESTED_STATE` → toast.
5. CREAR `pages/Modulos.jsx` (+ `components/FeatureCard.jsx`, `BillingModeWizard.jsx`, `ImpactTiles.jsx`, `TodayNewDiffTable.jsx`, `AuditTable.jsx`): tarjetas de BILLING (modo), FISCAL_INVOICING, ANALYTICS, medios de pago (CASH/BANK_TRANSFER/GATEWAY), BILLING_NOTIFICATIONS, EXTERNAL_BILLING; ceros de `impact` colapsados; contador regresivo solo bajo 3 min; la opción "Completa" desde `MIRROR`/`OFF` aparece **deshabilitada** con tooltip "Requiere el proceso de corte" hasta E19-10 (hoy el backend responde 409); botón de acción fijo en móvil; textos en castellano: `OFF` "Apagada", `MIRROR` "Solo lectura", `FULL` "Completa".
6. CREAR `pages/Auditoria.jsx` con `AuditTable` (columnas: fecha, módulo, actor, antes → después, motivo; paginado).
7. MODIFICAR `routes.jsx` (platform): reemplazar el redirect de `inicio` por `/platform_admin/modulos` y agregar `{ roles: ['platform_admin'], path: 'modulos', element: <Modulos /> }`, `{ ..., path: 'auditoria', element: <Auditoria /> }`; mantener `primer-director`.
8. MODIFICAR `layouts/PlatformLayout.jsx`: `ITEMS = [{ to: '/platform_admin/modulos', label: 'Módulos', icon: Blocks }, { to: '/platform_admin/auditoria', label: 'Auditoría', icon: ScrollText }, { to: '/platform_admin/primer-director', label: 'Primer Director', icon: UserPlus }]`.
9. `routes/__snapshots__/routeTable.test.jsx.snap`: actualizar (`npm run test -- routeTable -u` y revisar el diff a mano).

**4. Tests.** `pages/Modulos.test.jsx`: `rendersOneCardPerFeature`, `billingWizardShowsImpactThenConfirm`, `fullTargetIsDisabledFromMirror`, `staleVersionShowsViewCurrentStateAndKeepsReason`, `expiredTokenReturnsToImpactStepKeepingReason`, `successInvalidatesMyModules`; `pages/Auditoria.test.jsx`: `listsChangesNewestFirstWithActorAndReason`; `hooks/useChangeFeature.test.jsx`: `sendsIfMatchAndConfirmationToken`.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- platform routeTable && npm run build`; verificación visual con `npm run dev` + backend local (perfil `local`), usuario `PLATFORM_ADMIN` de `docs/context/test-users.md`.

**6. Archivos que toca.** `features/platform/{hooks,pages,components,routes.jsx}`, `layouts/PlatformLayout.jsx`, snapshot de rutas.

**7. Trampas.** `If-Match` va como string de entero. El preview devuelve `confirmationToken` atado a code+from+to+version: si la versión cambia hay que repetir el preview. `PrimerDirector.jsx` tiene su propia key de query (`FIRST_DIRECTOR_STATUS_KEY`): no mezclar.

---

## E19-09 — Front: sección del director "Medios de pago y avisos"

**1. Objetivo y terminado.** El director prende/apaga cada medio de pago y los avisos de facturación dentro de lo habilitado por plataforma; lo deshabilitado por plataforma se ve inactivo con tooltip. NO activa módulos. Terminado = tests y revisión visual.

**2. Prerrequisitos.** E19-02, E19-03, E19-07; mockup M3 aprobado (`vidrio-liquido-mockup` + `ux-advisor`). Poco texto.

**3. Pasos** (`frontend/src/features/billing/`).
1. CREAR `hooks/useInstituteSettings.js` (`['institute-settings']`, `GET /institute-settings`), `hooks/useChangePaymentMethodSetting.js` (`PUT /institute-settings/payment-methods/${code}` body `{enabled, reason}`), `hooks/useChangeBillingNotificationsSetting.js` (`PUT /institute-settings/billing-notifications`), `hooks/useInstituteSettingsAudit.js`. Invalidan `['institute-settings']`, `MY_MODULES_KEY` y `['me','payment-methods']`.
2. CREAR `pages/MediosDePagoYAvisos.jsx`: un `Switch` por medio (`platformEnabled=false` → `disabled` + `InfoTip` "El instituto no tiene este medio habilitado"), motivo obligatorio en diálogo (5–500 caracteres), tabla Hoy/Nuevo/Diferencia antes de confirmar; error `LAST_DIGITAL_PAYMENT_METHOD_REQUIRED` → mensaje "No se puede apagar el último medio digital mientras haya cobros online abiertos". Pestaña Auditoría con `GET /institute-settings/audit`.
3. MODIFICAR `features/billing/routes.jsx`: `{ roles: ['director'], path: 'medios-de-pago', element: <MediosDePagoYAvisos /> }`; `roleConfig.js` `director.pages` agregar `'medios-de-pago'`; `DirectorLayout.jsx` ítem `{ to: '/director/medios-de-pago', label: 'Medios de pago', icon: Wallet }`; `PAGE_GATES['medios-de-pago'] = { module: 'billing', minMode: 'FULL' }`.
4. La pantalla de payment-config existente deja de mostrar el switch de MP (ahora es de este módulo); localizar `git grep -n "mpEnabled" frontend/src`.
5. Botones de pago del alumno y registro de pagos de staff: construir desde `GET /me/payment-methods` (nuevo hook `useMyPaymentMethods`), no hardcodear.

**4. Tests.** `MediosDePagoYAvisos.test.jsx`: `disablesSwitchWhenPlatformDisabledTheMethod`, `requiresReasonBeforeSaving`, `showsLastDigitalMethodError`, `administrativoSeesReadOnlySwitches` (si se muestra a ese rol); `billingAccess.test.jsx`: agregar `medios-de-pago` solo para director.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- MediosDePago billingAccess && npm run build`.

**6. Archivos que toca.** `features/billing/{hooks,pages,routes.jsx}`, `routes/roleConfig.js`, `routes/moduleGating.js`, `layouts/DirectorLayout.jsx`, pantalla de payment-config.

**7. Trampas.** `billingAccess.test.jsx` fija el orden exacto del menú administrativo: no tocarlo para ese rol. Montos sin `font-mono`.

---

## E19-10 — Corte de facturación (BLOQUEADO / diferido)

**Por qué diferido.** Billing queda fuera del MVP y Gabriel priorizó la gestión educativa (3-nov). Además falta definir el **segundo aprobador** (Q-A), que cambia el diseño. Esta sección fija lo ya verificado para no rehacer análisis; el detalle completo está en [[Spec técnica - Proceso de corte de facturación]] y [[Spec funcional - Proceso de corte de facturación]].

**Decididas (3-nov):** OFF→FULL también exige corte; fecha no retroactiva, día 1, ejecución inmediata con fecha futura; preflight bloquea lo crítico y advierte el resto (advertencias reconocidas y auditadas); saldo de apertura 0; matrícula del ciclo en curso de migrados se da por cubierta; la deuda de un FULL anterior sigue exigible sin mora por el período apagado; FULL→MIRROR permitido como freno de emergencia con preview; volver a FULL exige corte nuevo; el corte necesita **segundo aprobador**.

**Paquetes (cuando se desbloquee):**

| Paquete | Alcance | Migración |
|---|---|---|
| CUT-1 | Tabla `billing_cutover`, `OFF→FULL = Requirement.CUTOVER` en `BillingModeStateMachine` (y actualizar `BillingModeStateMachineTest`), errores nuevos, `BillingCutoverService` | V181 |
| CUT-2 | `BillingCutoverReadinessPort` (shared) + checks en billing + simulación + token; `GET /platform/features/BILLING/cutover/preflight?cutoverDate=` | no |
| CUT-3 | `BillingCutoverExecutionPort` (abre `EnrollmentPaymentStanding`), `BillingActivationGuard` en planificadores y excepción de matrícula previa | no |
| CUT-4 | Escenarios temporales 1–4 de la spec técnica §4, concurrencia, idempotencia, matriz | no |
| CUT-5 | Asistente de corte en front (extiende E19-08) | no |

Esqueleto verificado para CUT-1 (SQL de la spec técnica §2.1, con la columna de aprobador agregada si Q-A lo resuelve):
```sql
create table billing_cutover (
    id bigint generated by default as identity primary key,
    feature_code varchar(40) not null,
    from_mode varchar(10) not null,
    cutover_date date not null,
    base_feature_version bigint not null,
    reason varchar(500) not null,
    idempotency_key varchar(64) not null,
    request_fingerprint varchar(64) not null,
    preflight_json text not null,
    acknowledged_warnings text not null default '[]',
    standings_opened int not null,
    executed_by_id bigint references person,
    approved_by_id bigint references person,
    executed_at timestamp(6) not null,
    change_log_id bigint not null references feature_change_log(id),
    constraint uq_billing_cutover_idempotency unique (feature_code, idempotency_key),
    constraint ck_billing_cutover_first_of_month check (extract(day from cutover_date) = 1)
);
create index ix_billing_cutover_executed_at on billing_cutover (feature_code, executed_at desc);
```
Endpoints (todos solo `PLATFORM_ADMIN`; filas de matriz con `ALLOW` solo en esa columna): `GET /platform/features/BILLING/cutover/preflight`, `POST /platform/features/BILLING/cutover` (`Idempotency-Key` e `If-Match` obligatorios; body `{"cutoverDate":"2027-01-01","reason":"…","confirmationToken":"…","acknowledgedWarnings":["NO_PLAN_ENROLLMENTS"]}`). Errores nuevos: `CUTOVER_PREFLIGHT_FAILED`, `CUTOVER_ALREADY_EXECUTED`, `CUTOVER_DATE_INVALID` (400), `CUTOVER_WARNINGS_NOT_ACKNOWLEDGED`. Invariantes a respetar: `platform` no importa `billing` (puertos en `shared.domain`), un único `@Transactional` en el especialista que orquesta (preflight revalidado + apertura de estados + cambio de modo + logs), D-165 (el corte no condona ni crea notas de crédito masivas).

---

## E19-11 — Operación por instituto (Docker, versión, provisión)

**1. Objetivo y terminado.** Cada instituto se despliega con la misma imagen (un solo código), reporta qué versión corre y se provisiona con un script que crea el primer director por la API ya existente. Terminado = `docker compose` local levanta backend+frontend+Postgres y `GET /actuator/info` muestra la versión.

**2. Prerrequisitos.** Q-H (dónde se hospeda). La Épica 6 Fase 1 figura como hecha pero **no existe ningún Dockerfile** (`git ls-tree origin/develop` sin resultados): corregir el índice. Sin migración.

**3. Pasos.**
1. CREAR `backend/Dockerfile` (multi-stage: `maven:3.9-eclipse-temurin-21` → `./mvnw -q -DskipTests package` → `eclipse-temurin:21-jre`, usuario no root, `EXPOSE 8080`, `ENTRYPOINT ["java","-jar","/app/app.jar"]`).
2. CREAR `frontend/Dockerfile` (`node:22` build `npm ci && npm run build` → `nginx:1.27-alpine` con `frontend/nginx.conf`: SPA fallback a `/index.html`, proxy `/api` al backend).
3. CREAR `deploy/docker-compose.instance.yml` parametrizado por `.env` (`INSTITUTE_SLUG`, `DB_PASSWORD`, `JWT_SECRET`, `MP_ACCESS_TOKEN`, `PLATFORM_ADMIN_EMAIL`, `PLATFORM_ADMIN_PASSWORD` → leer `identity/service/PlatformAdminProvisioner.java` para los nombres reales de propiedades) con volumen propio de Postgres: una base y un dominio por instituto (decisión 3-oct, opción A).
4. MODIFICAR `backend/pom.xml`: `spring-boot-maven-plugin` con goal `build-info`; `application.yml`: `management.endpoint.info.access`/exposición de `info` (verificar la propiedad vigente de la versión de Boot) y `management.info.build.enabled=true`, `management.info.git.mode=simple` con `git-commit-id-maven-plugin` (si no se quiere el plugin, `BUILD_VERSION` por variable de entorno en `info.app.version`).
5. CREAR `deploy/provision-institute.sh`: espera `GET /actuator/health`, ejecuta `POST /platform/provisioning/first-director` con `Idempotency-Key` fija por slug y el cuerpo `{"institutionName","firstName","lastName","email","documentType","documentNumber","reason"}` (`ProvisionFirstDirectorRequest`), luego `PUT /platform/features/BILLING` con `{"mode":"OFF","reason":"Instituto nuevo nace en OFF"}` si el seed no lo dejó así (decisión 31-oct: nuevos nacen en OFF, el demo en FULL; el arranque ya lo resuelve `InitialBillingModeProvisioner`, **verificar** su variable antes de duplicar).
6. CREAR `.github/workflows/docker-build.yml`: build de ambas imágenes en PR a `develop` con etiqueta `sha-<commit>` (no push a registro sin decisión del usuario; costo de minutos de Actions: ver memoria `project_ci_sin_minutos_actions`).

**4. Tests / verificación.** Backend: `ApplicationInfoIT.infoEndpointExposesVersion`. Manual: `docker compose -f deploy/docker-compose.instance.yml --env-file deploy/.env.example up --build` y `curl localhost:8080/actuator/info`.

**5. Comandos.** `cd backend && ./mvnw -q -Dtest='ApplicationInfoIT' test`; `docker build -t instituto-backend:test backend && docker build -t instituto-frontend:test frontend`.

**6. Archivos que toca.** `backend/Dockerfile`, `frontend/Dockerfile`, `frontend/nginx.conf`, `deploy/*`, `backend/pom.xml`, `application.yml`, workflow.

**7. Trampas.** Rollout escalonado: el reporte de versión es lo que lo habilita. `SecurityConfig` ya permite públicos selectivos; `/actuator/info` debe quedar autenticado o limitado a red interna (decidir en Q-H). Backups con restore probado y Sentry/alertas son Épica 17/Q7; fuera de este paquete.

---

## 2. Authorization-matrix: resumen de filas nuevas (todas con 11 columnas; las filas existentes ya tienen `PLATFORM_ADMIN` = `DENY`)

```
GET,/platform/features,DENY,DENY,DENY,DENY,DENY,DENY,ALLOW,,
GET,/platform/features/changes,DENY,DENY,DENY,DENY,DENY,DENY,ALLOW,,
GET,/institute-settings,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,
PUT,/institute-settings/payment-methods/{code},DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,
PUT,/institute-settings/billing-notifications,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,
GET,/institute-settings/audit,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,
GET,/me/payment-methods,DENY,ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,DENY,,
GET,/platform/features/BILLING/cutover/preflight,DENY,DENY,DENY,DENY,DENY,DENY,ALLOW,,      (E19-10)
POST,/platform/features/BILLING/cutover,DENY,DENY,DENY,DENY,DENY,DENY,ALLOW,,                (E19-10)
```

## 3. Error-catalog: entradas nuevas por paquete

| Paquete | Código | HTTP | Clase |
|---|---|---|---|
| E19-02 | `PAYMENT_METHOD_UNAVAILABLE` | 409 | `billing.exception.PaymentMethodUnavailableException` |
| E19-02 | `LAST_DIGITAL_PAYMENT_METHOD_REQUIRED` | 409 | `platform.exception.LastDigitalPaymentMethodRequiredException` |
| E19-02 | `STALE_INSTITUTE_SETTING_VERSION` | 409 | `platform.exception.StaleInstituteSettingVersionException` |
| E19-02 | `INSTITUTE_SETTING_ALREADY_IN_REQUESTED_STATE` | 409 | `platform.exception.InstituteSettingAlreadyInRequestedStateException` |
| E19-05 | `PROGRAM_COHORT_NOT_FOUND` (cambia el módulo en la tabla) | 404 | `academicstructure.exception.ProgramCohortNotFoundException` |
| E19-10 | `CUTOVER_PREFLIGHT_FAILED`, `CUTOVER_ALREADY_EXECUTED`, `CUTOVER_WARNINGS_NOT_ACKNOWLEDGED` | 409 | `platform.exception.*` |
| E19-10 | `CUTOVER_DATE_INVALID` | 400 | `platform.exception.CutoverDateInvalidException` |

Existentes que la consola reutiliza (ya en el catálogo): `STALE_FEATURE_VERSION`, `INVALID_BILLING_MODE_TRANSITION`, `INVALID_TRANSITION_CONFIRMATION`, `FEATURE_ALREADY_IN_REQUESTED_STATE`, `FEATURE_CHANGE_REASON_INVALID`, `FEATURE_VALUE_INVALID`, `FEATURE_NOT_PROVISIONED`, `IDEMPOTENCY_KEY_REUSED`, `UNKNOWN_GUARDED_MODULE`.

## 4. Invariantes transversales (revisar en cada PR)

1. Con billing OFF no se escribe ninguna tabla de billing, salvo el evento crudo del webhook (excepción D-485). El test de la garantía es `billing/guard/BillingJobsAndListenersModeIT`; no relajarlo.
2. `PLATFORM_ADMIN` nunca accede a datos de alumnos ni pagos (D-484): toda fila de matriz de datos de alumnos queda `DENY` en su columna; `security/PlatformAdminIsolationTest` lo verifica.
3. El director configura dentro de módulos habilitados; solo `PLATFORM_ADMIN` activa/desactiva módulos (D-477).
4. Los switches no pasan por pedidos de cambio V2-14a (D-483): preflight + motivo (5–500) + auditoría.
5. Lectura de features por snapshot en memoria (sin base por request); refresh `afterCommit` + TTL 30 s.
6. Desactivar un módulo no borra datos.

## 5. Preguntas abiertas (con recomendación)

| # | Pregunta | Recomendación | Bloquea |
|---|---|---|---|
| Q-A | ¿Quién es el segundo aprobador del corte (y del freno FULL→MIRROR)? Gabriel dijo "sí, hace falta" el 3-nov sin definir quién | El DIRECTOR del instituto aprueba (flujo solicitar→aprobar; no prende nada, solo da el segundo OK) y el freno de emergencia NO requiere segundo aprobador (es para frenar rápido). Distinto de la decisión "director no activa módulos": acá aprueba, no activa | E19-10 |
| Q-B | ¿`PLATFORM_ADMIN` puede llamar `GET /me/modules`? Hoy la matriz lo deja en `DENY` (línea 192) | Mantener DENY; la consola usa `GET /platform/features` | E19-07/08 (decisión de gating) |
| Q-C | ¿A qué módulo van las cohortes? | `academicstructure` (debajo de enrollment y billing: ambos pueden usarlas sin violaciones nuevas) | E19-05 |
| Q-D | Apagar el último medio digital (D-481): ¿bloqueo duro o advertencia? Sin responder (pregunta 9 del plan) | Bloqueo duro solo si hay facturas online abiertas; si no hay, permitido | E19-02 |
| Q-E | Catálogo público con billing en `MIRROR`: ¿se ocultan precios? | Sí: MIRROR no cobra, mostrar precios engaña. Ocultar en OFF y MIRROR | E19-04 |
| Q-F | Si la plataforma deshabilita un medio, ¿el backend rechaza el `PUT` del director sobre ese medio o lo guarda inoperante? | Guardarlo inoperante (como decía el plan) y la UI lo muestra deshabilitado | E19-02 |
| Q-G | Una sola cuenta `PLATFORM_ADMIN` y sin MFA (respuesta parcial 28-oct) | Confirmar una sola cuenta; revisar MFA antes del primer cliente externo | E19-11 |
| Q-H | Hospedaje por instituto (VPS por cliente, compose, Kubernetes) y exposición de `/actuator/info` | Compose por instituto en un VPS propio; `/actuator/info` solo desde la red interna o con rol `PLATFORM_ADMIN` | E19-11 |
| Q-I | Formato del proveedor externo de facturación (API/CSV/base) | Sin definirlo no se puede escribir C5a–C5d; pedirle a Gabriel un export real de ejemplo | MIRROR con datos importados |
| Q-J | Corte: configuración mínima exacta del preflight (pregunta 7 funcional) | Año lectivo, precios, plan de pago, mora, modo de emisión y medio de cobro; fiscal solo con `FISCAL_INVOICING` | E19-10 |

## 6. Orden de ejecución y paralelismo

Ola 1 (en paralelo, 2 Maven como máximo): E19-01, E19-02, E19-07 (front, sin Maven), E19-04.
Ola 2: E19-03, E19-08 (necesita mockup aprobado), E19-09.
Ola 3: E19-05 → E19-06.
Ola 4: E19-11.
Diferido: E19-10 (y C5 importación).

## 7. Decisiones D-xxx a registrar (siguiente número libre; no escribir en el registro desde esta carpeta)

Medios de pago apagados se rechazan en backend y lo en curso se termina (D-480); último medio digital (D-481); notificaciones por familia sin cola diferida (D-482); switches sin V2-14a (D-483); `PLATFORM_ADMIN` sin acceso a datos de alumnos (D-484); webhook guarda evento (D-485, ya implementado, pendiente de registrar); auditoría de cambios (D-487); suspensiones congeladas al pasar a MIRROR/OFF (D-488). Cohortes académicas (nueva). OFF→FULL exige corte (nueva, choca con la implementación actual de `BillingModeStateMachine`: se corrige en CUT-1).

## 8. Verificación global antes de cada PR

`cd backend && ./mvnw clean verify` y `cd frontend && npm ci && npm run lint && npm run build && npm run test`; contar `target/surefire-reports/*.txt` con 0 failures; `ModularityTest` sin violaciones nuevas; `ErrorCatalogTest` y el test de matriz en verde. Un PR por paquete, rama propia, PR contra `develop`, aprobación explícita antes de commit/push.

## 9. Lo que no verifiqué

No corrí Maven, Vitest ni la app. No leí `AppRouter.jsx`, `roleConfig.js`, `Sidebar.jsx`, `GlobalExceptionHandler.java`, `FeatureSnapshotHolder.java`/`FeatureChangeJsonWriter.java` ni los controllers de catálogo público: los pasos que dependen de ellos dicen "leer primero" y dan la forma esperada. Las firmas de los puertos de E19-06 son la forma mínima y deben ajustarse al call site real. La numeración de migración (V180/V181) se confirma al implementar.
