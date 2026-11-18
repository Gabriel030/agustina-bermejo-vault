---
proyecto: agustina-bermejo-app
tipo: análisis (solo lectura, agente 1 de 3)
fecha: 2026-11-07
fuente: origin/develop @ 8883f6e5 (git ls-tree / git grep, sin tocar el repo)
relacionado: "Backlog - Reorganización de carpetas y naming del backend (7-nov)"
---

# Análisis 1 - Inventario y anomalías del backend

Todos los números salen de `git ls-tree -r origin/develop backend/src/main/java/com/red_escuela/backend/` y `git grep` sobre ese mismo árbol. Los conteos por sufijo son por nombre de archivo (`*Service.java`, etc.), no por análisis de AST.

## 1. Números clave

| Dato | Valor |
|---|---|
| Archivos `.java` en main (sin `package-info`) | 3.928 |
| `package-info.java` | 36 |
| Carpetas con al menos una clase | 304 |
| Módulos de primer nivel | 13 (`academicrecord`, `academicstructure`, `announcement`, `attendance`, `billing`, `config`, `enrollment`, `evaluation`, `graduation`, `identity`, `notification`, `platform`, `shared`) más `BackendApplication.java` suelta |
| Raíz `repository/` | Existe, pero no es código: contiene un solo archivo `repository/der/DDL-v2.png` dentro del árbol de fuentes Java |
| `billing` | 2.064 clases (52,5 % del backend) |
| Interfaces `*UseCase` | 301 interfaces, más la anotación `shared/UseCase.java` (302 archivos con ese sufijo) |
| Clases `@UseCase` (impl) | 304, todas en carpetas `usecase`; 3 no tienen interfaz propia: `enrollment/usecase/EnrollmentLifecycleQueryService`, `enrollment/usecase/OnlineOnlyEnrollmentLookupService`, `identity/usecase/student/WithdrawStudentWithEnrollmentGuardService` |
| Archivos `*Service.java` | 381: 304 en `usecase` (casos de uso), 72 en `service/` (especialistas que se llaman "Service"), el resto en `infrastructure`/`shared` (`JwtService`, `GoogleIdTokenService`, `EmailService`, `BrevoEmailService`, `FileStorageService`) |
| Clases con `@Service`/`@Component` | 755 |
| Controladores (`@RestController`/`@Controller`) | 112; todos viven en carpetas `controller`, salvo `shared/exception/GlobalExceptionHandler` (que es un `@ControllerAdvice`, no un controlador de negocio) |
| Entidades `@Entity` | 122; en `entity/` salvo billing (en `<subdominio>/domain`) y `graduation/certificate/regular` |
| Repositorios Spring Data | 98, todos en carpetas `repository` |
| Archivos de `api` (con `package-info`) | 173; se reparten en 7 módulos: academicstructure 28, attendance 11, billing 26, enrollment 30, evaluation 9, identity 34, platform 4 |
| Archivos de `api` que mencionan `@Transactional` | 60 |
| Casos de uso con `@Transactional` | 52 (el ADR decía ~100; el almacén R10 tiene 55 líneas) |
| Archivos de `service/` con `@Transactional` | 250 |
| Controladores que importan algo de `*.service.*` | 50 (R4 congelada con 265 líneas; parte son los 3 colaboradores permitidos) |
| Controladores que importan `*.repository.*` | 6 |
| Tests (archivos en `src/test/java`) | 1.269 |

## 2. Árbol real por módulo (hasta profundidad 3, cantidad de clases por carpeta)

Notación: `carpeta (n)`. No incluye `package-info`.

### academicrecord (33 clases)
`controller (2)`, `dto (6)`, `service (5)`, `usecase/studentrecord (20)`, raíz (0 salvo `package-info`).
Sin `entity`, `repository`, `events` ni `api`: es el módulo de composición.

### academicstructure (330)
`api (28)`, `controller (16)`, `domain (7)`, `dto (58)`, `entity (33, incluye 22 @Entity y enums)`, `events (1)`, `exception (53)`, `repository (21)`, `service (44)`, `usecase (4 en la raíz)`, `usecase/classroom (10)`, `usecase/cycle (22)`, `usecase/holiday (8)`, `usecase/shift (4)`, `usecase/staffassignment (2)`, `usecase/term (19)`.

### announcement (93)
`controller (2)`, `dto (9)`, `entity (8)`, `events (3)`, `exception (8)`, `repository (2)`, `service (18)`, `service/audience (13)`, `usecase/announcement (25)`, `usecase/audience (5)`. No tiene `api`.

### attendance (162)
`api (11)`, `controller (3)`, `domain (1)`, `dto (15)`, `entity (7)`, `events (7)`, `exception (11)`, `repository (5)`, `service (21)`, `usecase/attendance (70)`, `usecase/attendancechangerequest (11)`.

### billing (2.064)
Capas planas en la raíz (legado, 327 clases): `api (26)`, `controller (12)`, `dto (43)`, `entity (15)`, `events (49)`, `exception (30)`, `infrastructure (4)`, `operation (43)`, `repository (9)`, `service (29)`, `usecase/{billingperiod 4, cohort 14, dashboard 4, invoice 10, latepaymentsettings 4, paymentgateway 10, paymentplan 8, paymentreceipt 13}` (= 67, más 4 en `gateway/exception`).
Subdominios (1.737 clases): `account (52)`, `annualupfront (79)`, `authorization (50)`, `collections (181)`, `configuration (188)`, `discount (211)`, `invoice (137)`, `note (109)`, `payment (349)`, `planning (69)`, `pricing (84)`, `reporting (60)`, `run (167)`. Detalle por capa en la sección 5.

### config (27)
Plano: filtros, `SecurityConfig`, `OpenApiConfig`, 5 customizers de schema de Swagger, `DemoEducationalSeedRunner`, `MetricsConfig`, etc. Más `config/infrastructure (1)` = `DemoApiClient`. No tiene capas.

### enrollment (260)
`api (30)`, `controller (15)`, `dto (39)`, `entity (17)`, `events (9)`, `exception (43)`, `policy (2)`, `repository (11)`, `service (40)`, `usecase (4 en la raíz)`, `usecase/courseenrollment (4)`, `usecase/directorapproval (11)`, `usecase/enrollmentfee (8)`, `usecase/occupancy (2)`, `usecase/programenrollmentapplication (21)`, `usecase/prospect (4)`.

### evaluation (161)
`api (9)`, `controller (10)`, `domain (1)`, `dto (23)`, `entity (12)`, `events (6)`, `exception (32)`, `policy (2)`, `repository (7)`, `service (22)`, `usecase/examboard (6)`, `usecase/gradegrid (5)`, `usecase/gradepublication (5)`, `usecase/sectionevaluationconfig (21)`.

### graduation (153)
Dos niveles de feature: raíz `controller (3)`, `dto (5)`, `entity (4)`, `events (6)`, `exception (6)`, `repository (2)`, `service (14)`, `usecase/graduationrequest (21)`; y sub-feature `certificate/` con sus propias capas: `controller (1)`, `dto (3)`, `engine (12)`, `entity (3)`, `exception (4)`, `repository (1)`, `service (4)`, `source (5)`, `usecase (4)`, y otra sub-sub-feature `certificate/regular (55)` con `controller/dto/entity/exception/repository/service/usecase` propios. No tiene `api`.

### identity (252)
`api (34)`, `controller (7)`, `domain (4)`, `dto (32)`, `entity (18)`, `events (3)`, `exception (26)`, `infrastructure (6)`, `policy (4)`, `repository (15)`, `service (29)`, `util (1)`, `usecase/auth (22)`, `usecase/emailverification (2)`, `usecase/institution (4)`, `usecase/person (18)`, `usecase/staff (17)`, `usecase/student (11)`.

### notification (137)
Raíz con 73 clases planas (listeners, eventos `*Notification`, composers, canales, recipients), más `controller (1)`, `dto (1)`, `entity (2)`, `exception (1)`, `repository (1)`, `service (1)`; sub-features `delivery/` (controller 1, domain 16, dto 2, entity 1, exception 2, policy 3, repository 1, service 11, usecase 2) y `reporting/` (controller 1, domain 12, dto 1, exception 1, service 1, usecase 2).

### platform (133)
`api (4)`, `controller (5)`, `domain (25)`, `dto (18)`, `entity (5)`, `events (1)`, `exception (13)`, `guard (4)`, `infrastructure (4)`, `model (4)`, `repository (5)`, `service (20)`, `usecase (12 en la raíz)`, `usecase/modules (4)`, `usecase/settings (10)`.

### shared (123)
`billingterms (3)`, `domain (28)` + `domain/policy (7)` + `domain/statemachine (3)`, `event (9)`, `exception (21)`, `logging (1)`, `mail (13)`, `module (4)`, `pagination (1)`, `persistence (6)`, `pricing (3)`, `ratelimit (1)`, `resilience (4)`, `scheduling (3)`, `serialization (1)`, `storage (4)`, `time (2)`, `validation (6)`, raíz (3).

## 3. Conteo por rol y dónde vive cada uno

### 3.1 Conteo por sufijo y módulo (archivos)

| Sufijo | acadrec | acadstr | annou | attend | billing | config | enroll | eval | grad | ident | notif | platf | shared | TOTAL |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `*UseCase` | 10 | 34 | 13 | 31 | 112 | 0 | 22 | 14 | 18 | 32 | 2 | 13 | 1 | 302 |
| `*Service` | 10 | 44 | 14 | 32 | 155 | 0 | 31 | 18 | 19 | 37 | 5 | 13 | 3 | 381 |
| `*Reader` | 0 | 3 | 3 | 3 | 38 | 0 | 4 | 0 | 2 | 1 | 1 | 8 | 0 | 63 |
| `*Finder` | 3 | 13 | 0 | 4 | 8 | 0 | 13 | 5 | 2 | 9 | 1 | 1 | 0 | 59 |
| `*Writer` | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 1 | 0 | 1 | 0 | 3 |
| `*Port` | 0 | 1 | 0 | 0 | 8 | 0 | 6 | 1 | 0 | 2 | 0 | 0 | 4 | 22 |
| `*Handler` | 0 | 0 | 0 | 0 | 15 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 17 |
| `*Policy` | 0 | 0 | 0 | 2 | 192 | 0 | 1 | 1 | 0 | 5 | 2 | 1 | 1 | 205 |
| `*Operation` | 0 | 0 | 0 | 0 | 33 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 33 |
| `*Query` / `*Queries` | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | ver 3.2 |
| `*Lookup` | 0 | 0 | 0 | 0 | 11 | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 15 |
| `*Controller` | 2 | 16 | 2 | 3 | 42 | 0 | 15 | 10 | 6 | 7 | 3 | 5 | 0 | 111 |
| `*Response` | 6 | 26 | 6 | 7 | 110 | 0 | 19 | 11 | 7 | 14 | 4 | 15 | 2 | 227 |
| `*Request` | 0 | 32 | 3 | 5 | 55 | 0 | 19 | 11 | 5 | 16 | 1 | 4 | 1 | 152 |
| `*Command` | 0 | 1 | 3 | 19 | 31 | 0 | 6 | 9 | 2 | 8 | 0 | 1 | 0 | 80 |
| `*Listener` | 0 | 0 | 0 | 0 | 10 | 0 | 2 | 0 | 0 | 0 | 27 | 0 | 0 | 39 |
| `*Repository` | 0 | 21 | 2 | 4 | 46 | 0 | 9 | 7 | 5 | 12 | 2 | 5 | 0 | 113 (98 son interfaces JPA) |
| `*Exception` | 0 | 53 | 8 | 11 | 214 | 0 | 43 | 32 | 17 | 26 | 4 | 13 | 29 | 450 |
| `*Event` | 0 | 1 | 3 | 5 | 67 | 0 | 9 | 6 | 6 | 4 | 2 | 0 | 2 | 105 |
| `@Entity` (122) | 0 | 22 | 2 | 4 | 54 | 0 | 9 | 7 | 5 | 11 | 2 | 5 | 1 | 122 |

### 3.2 En qué carpeta vive cada rol (todo el backend)

| Rol | Dónde vive (n) | Lectura |
|---|---|---|
| `*UseCase` + `*Service` `@UseCase` | `usecase` (302 + 304) | Consistente en todo el repo |
| `*Service` que NO es caso de uso | `service` (72: billing 43, academicstructure 10, enrollment 7, evaluation 4, notification 3, identity 2, attendance 1, graduation 1), más `infrastructure`/`shared` (5) | Son especialistas llamados "Service": el nombre no distingue caso de uso de especialista |
| `*Reader` | `service` (57), `api` (6) | Mismo sufijo en interno y expuesto |
| `*Finder` | `api` (35), `service` (22), `operation` (2) | Idem |
| `*Query` | `service` (19), `api` (9), `repository` (4), `usecase` (1), `domain` (1); `*Queries`: `service` (1) | Sufijo de billing, convive con Finder/Reader |
| `*Lookup` | `service` (6), `operation` (3), `api` (3), `shared/billingterms` (2), `usecase` (1) | Idem |
| `*Port` | `api` (9), `operation` (7), `service` (2), `domain` (2), `shared/module` (2) | Los puertos están repartidos en 5 carpetas distintas |
| `*Handler` | `service` (12), `operation` (3), `exception` (1), `config` (1) | |
| `*Operation` | `operation` (22), `service` (11) | 11 `*Operation` viven en `service` de billing (ej. `billing/note/service/CancelInvoiceOperation`) |
| `*Policy` | `policy` (199), `service` (3), `api` (2), `infrastructure` (1) | Casi todo en billing (192) |
| `*Listener` | `notification` raíz (27), `service` (12) | |
| `*Job` | `service` (14), `operation` (6), `shared/event` (1) | |
| `*Resolver` | `service` (26), otros (4) | |
| `*Guard` | `service` (11), `guard` (1), `domain` (1), `api` (1), `shared/event` (1) | |
| `*Writer` | `service` (2), `config` (1) | Sufijo casi sin uso (3) |

## 4. Anomalías (priorizadas)

Prioridad: A = rompe el modelo mental que Gabriel pidió entender (impacta propuesta de vocabulario); B = inconsistencia estructural entre módulos; C = limpieza menor.

| # | Prio | Anomalía | Evidencia (archivo / dato) |
|---|---|---|---|
| 1 | A | **`usecase/<subdominio>` agrega un nivel que `service`, `entity`, `repository`, `dto` no tienen.** Solo los casos de uso se agrupan por subdominio; el resto de las capas es plano. Es lo que Gabriel ve raro en `usecase/studentrecord`. | `academicrecord/usecase/studentrecord (20)`, `announcement/usecase/announcement (25)`, `attendance/usecase/attendance (70)`, `graduation/usecase/graduationrequest (21)`, `platform/usecase/settings (10)`. En 4 módulos el subdominio repite el nombre del módulo o del agregado y no agrega información. Excepción: `announcement/service/audience (13)` es el único `service/<sub>` fuera de billing. |
| 2 | A | **Especialistas llamados `*Service`.** El ADR define caso de uso = `XxxUseCase` + `XxxService`, y especialista = colaborador de `service/`. Hay 72 `*Service` en `service/` que son especialistas, con el mismo sufijo que los 304 `*Service` de caso de uso. Billing concentra 43. | `billing/payment/service/StudentPaymentQueryService`, `billing/invoice/service/InvoiceIssuingService`, `billing/collections/service` (34, varios `*Service`), `billing/payment/service/*QueryService`, `academicstructure/service` (10), `enrollment/service/EnrollmentFeeRequirementService`, `identity/service/CurrentPersonService`, `identity/service/CurrentStudentService`, `notification/service/NotificationService` |
| 3 | A | **Los especialistas expuestos viven en `api` y los internos en `service`, con el mismo vocabulario de sufijos.** `Finder` (35 en `api`, 22 en `service`), `Reader` (6 en `api`, 57 en `service`), `Checker/Creator/Provisioner/Recorder/Granter/Sender/Issuer` solo en `api`. No hay forma de saber por el nombre si una clase es pública. Ejemplos del mismo rol en carpetas distintas: `academicstructure/api/SectionFinder` vs `academicstructure/service/TermFinder`; `attendance/api/StudentAttendanceReader` vs `attendance/service/AttendanceFinder`. | ver 3.2 |
| 4 | A | **`api` mezcla contrato público con tipos de datos y con interfaces que no son puertos.** Por módulo: academicstructure 11 records, 14 clases, 3 interfaces; billing 10 records, 7 clases, 9 interfaces; enrollment 11/14/4 (+1 enum); identity 12/20/2; platform 0/4/0. Las interfaces que no se llaman `*Port` (R7 las congela): `academicstructure/api/BusinessDayCalendar`, `academicstructure/api/TermScheduleChangeValidator`, y 8 de billing: `AdmissionReceiptLookup`, `CollectionReminderApplicabilityQuery`, `CollectionReminderEmailSettingsQuery`, `CollectionReminderEmailsQuery`, `EnrollmentDebtGuard`, `EnrollmentPaymentStandingQuery`, `PaymentFactsQuery`, `ReminderPaymentGoalQuery`, `StudentSegment`. | R7 almacén `0cd8ebc6...`: 13 líneas |
| 5 | A | **`usecase/package-info.java` marca `@NamedInterface("api")` sobre la carpeta de casos de uso**, contradiciendo el ADR ("los casos de uso no se exponen"). Existe en 7 módulos: `academicstructure`, `announcement`, `attendance`, `enrollment`, `evaluation`, `graduation`, `identity`. En 5 de ellos la raíz de `usecase` no tiene clases (solo el `package-info`), así que la anotación no hace nada hoy; en `academicstructure` (4 clases) y `enrollment` (4) sí cubre clases reales. | `enrollment/usecase/EnrollmentLifecycleQuery(.java|Service.java)`, `enrollment/usecase/OnlineOnlyEnrollmentLookup(.java|Service.java)`: se consultan como API desde afuera. |
| 6 | A | **Clases en la raíz de `usecase` que no siguen la convención `usecase/<sub>`** y/o no son casos de uso con interfaz. | `platform/usecase` (12 clases en la raíz, mientras que existen `usecase/modules` y `usecase/settings`), `academicstructure/usecase` (4: `SetCourse/ProgramCatalogVisibility*`), `enrollment/usecase/EnrollmentLifecycleQueryService` y `OnlineOnlyEnrollmentLookupService` (`@UseCase` sin interfaz `*UseCase`, nombres `*Query`/`*Lookup`), `identity/usecase/student/WithdrawStudentWithEnrollmentGuardService` (sin interfaz). |
| 7 | B | **Billing tiene dos organizaciones superpuestas.** 327 clases en capas planas (`billing/service (29)`, `billing/operation (43)`, `billing/entity (15)`, `billing/events (49)`, `billing/dto (43)`, `billing/exception (30)`, `billing/controller (12)`, `billing/usecase/<8 subs> (67)`) conviven con 13 subdominios que repiten las mismas capas (D-173). Además los casos de uso están en dos lugares: `billing/usecase/<x>` (67) y `billing/<sub>/usecase` (9 subdominios, 159 aprox.). | Ej.: `billing/usecase/invoice (10)` pero el subdominio `billing/invoice` no tiene `usecase`; `billing/usecase/paymentreceipt` convive con `billing/payment/usecase (32)`. |
| 8 | B | **Entidades JPA: `entity` en los demás módulos, `<sub>/domain` en billing.** 54 `@Entity` de billing viven en `billing/<sub>/domain` (ej. `billing/payment/domain (10)`, `billing/run/domain (8)`) y 9 siguen en `billing/entity`; `graduation/certificate/regular/entity` y `.../domain` (VOs) se usan de otra forma. En el resto, `domain` contiene enums y VOs (`academicstructure/domain (7)`, `identity/domain (4)`) y `entity` las entidades. | `git grep '^@Entity'` por carpeta |
| 9 | B | **Dos nombres para "tipo expuesto del modelo": `entity` y `model`.** `@NamedInterface("model")` se pone a nivel de tipo en 29 clases (13 academicstructure, 7 enrollment, 6 identity, 3 platform). Pero `platform/model (4)` es además una carpeta real que contiene los códigos (`FeatureCode`, `InstituteSettingCode`, `PaymentMethodCode`, `FeatureChangeActorKind`); en `identity/entity` hay enums marcados `model` (`NotificationChannel`, `NotificationEvent`, `StudentOnboardingStatus`) y en `notification/` hay otra `NotificationChannel` distinta. | `identity/entity/NotificationChannel.java` vs `notification/NotificationChannel.java` (mismo nombre simple, módulos distintos) |
| 10 | B | **`notification` no sigue la estructura de los demás módulos.** 73 clases planas en la raíz (27 `*Listener`, 29 `*Notification`, composers, recipients, canales), `service` con 1 clase (`NotificationService`), `controller/dto/entity/exception/repository` con 1 o 2 clases, y sub-features `delivery/` y `reporting/` con sus propias capas (varias de 1 clase). No tiene `api` ni `events`. | `notification/*.java` (73), `notification/service/NotificationService.java` |
| 11 | B | **`graduation` anida features dentro de features.** `graduation/certificate/` (engine, source, service, usecase...) y `graduation/certificate/regular/` (55 clases con sus propias 8 capas) repiten el patrón de capas a 3 niveles; `graduation/usecase` tiene subdominio (`graduationrequest`) pero `graduation/certificate/usecase` no. `graduation/certificate/regular/service` contiene `*Job`, `*Rule`, `*Gate`, `*Command` en la capa `service`. | `graduation/certificate/regular/service/ExpireRegularCertificatesJob.java`, `.../IssueRegularCertificateCommand.java` |
| 12 | B | **`*Port` repartidos en 5 carpetas** (`api` 9, `operation` 7, `service` 2, `domain` 2, `shared/module` 2). Los de billing en `billing/operation` son puertos internos entre subdominios (`ApprovedPaymentRegistrationPort`, `AuthorizationRequestPort`...), no puertos invertidos entre módulos como pide el ADR. Los 2 de `enrollment/service` (`RepositoryAdmissionApplicationExpiryPort`, `RepositoryCourseEnrollmentApplicationCancellationPort`) son las implementaciones del puerto de la propia `enrollment/api`, con prefijo `Repository` y sufijo `Port` (no `Adapter`). | ver 3.2 |
| 13 | B | **Controladores que dependen de `service`/`repository`.** 50 controladores importan algo de `*.service.*` (3 son los colaboradores permitidos por R4: `CurrentPersonService`, `CurrentStudentService`, `CurrentInstructorService`) y 6 importan `*.repository.*`. R4 está congelada con 265 líneas (almacén `6f93d0ad...`). | `git grep` sobre `controller/` |
| 14 | C | **`operation` es una capa exclusiva de billing** (150 clases en 9 sitios) que no existe en ningún otro módulo y que el ADR no nombra; 11 `*Operation` viven en `service` y no en `operation`. | `billing/note/service/CancelInvoiceOperation`, `billing/pricing/service/ChangePriceOperation` |
| 15 | C | **Carpetas con una sola clase (sin contar `package-info`): 43 de 304.** Por módulo: billing 19, notification 13, shared 4, graduation 2, y 1 en academicstructure, attendance, config, evaluation e identity. | `attendance/domain`, `evaluation/domain`, `identity/util` (`TokenHashUtil`), `academicstructure/events`, `config/infrastructure`, `notification/reporting/service`, `shared/logging`, `shared/pagination`, `shared/ratelimit`, `shared/serialization` |
| 16 | C | **`infrastructure`, `guard`, `gateway`, `adapter`, `engine`, `source` como capas técnicas sin convención.** `identity/infrastructure (6)`, `platform/infrastructure (4)`, `platform/guard (4)`, `billing/infrastructure (4)`, `billing/payment/gateway (12)`, `graduation/certificate/engine (12)`, `graduation/certificate/source (5)`, `config/infrastructure (1)`. La regla ArchUnit de HTTP/mail permite `..adapter..`, `..infrastructure..`, `..gateway..` y `shared.mail`; `adapter` no existe en el código. | |
| 17 | C | **Residuos de naming de la era previa al ADR.** `*Queries` (1 en billing), `*Lookup` (15), `*Query` (28), `*Guard` (15) conviven con `*Finder`/`*Reader`. Los `*Writer` son 3. El sufijo `*Describer`, `*Runner`, `*Loader`, `*Assembler`, `*Strategy`, `*Planner`, `*Observer` aparece en billing (10/8/8/7/5/5/5) sin definición en los docs. | `billing/*/service` |
| 18 | C | **`repository/der/DDL-v2.png` en `src/main/java`.** Una imagen del diagrama ER bajo una carpeta llamada `repository` en la raíz del paquete; no es código y confunde con la capa `repository`. | `backend/src/main/java/com/red_escuela/backend/repository/der/DDL-v2.png` |
| 19 | C | **`util` y `domain` con un solo contenido.** `identity/util/TokenHashUtil.java` (único `util` del repo), `attendance/domain (1)`, `evaluation/domain (1)`. | |
| 20 | C | **`DemoEducationalSeedRunner` y `DemoApiClient` en `config`.** Código de la rama demo (`config/DemoEducationalSeedRunner.java`, `config/infrastructure/DemoApiClient.java`) vive en `config` en `develop`. | |

## 5. Billing vs el resto (D-173 y subdominios)

| Aspecto | Billing | Resto |
|---|---|---|
| Nivel de agrupación | 13 subdominios (`billing/<sub>/…`) con las capas repetidas, más 327 clases en capas planas heredadas | Capas directamente bajo el módulo; subdominio solo dentro de `usecase` (y `announcement/service/audience`) |
| Casos de uso | Dos sitios: `billing/usecase/<x>` (67 clases) y `billing/<sub>/usecase` (9 subdominios) | Siempre `<modulo>/usecase/<sub>` |
| Especialistas | `billing/<sub>/service` (D-173), 363 clases en carpetas `service`; sufijos: Reader 38, Service 32, Query 18, Resolver 15, Handler 12, Operation 11, Describer 10 | `<modulo>/service`, sufijos Finder/Reader/Service |
| Capa `operation` | Existe (150 clases en 9 sitios) | No existe |
| Capa `policy` | 291 clases en 11 subdominios | enrollment 2, evaluation 2, identity 4, notification 3 |
| Entidades | `<sub>/domain` (54) y `billing/entity` (9) | `entity` |
| Interfaz pública | `billing/api` (26) + `billing/events` (49) | `api` solo en 7 módulos |
| Capa `domain` | VOs, enums, estados y entidades en el mismo paquete (por ejemplo `billing/collections/domain` 71, `billing/payment/domain` 63) | VOs y enums (1 a 7 clases) |
| Excepciones | `billing/<sub>/exception`: 205 | `exception` por módulo (4 a 53) |
| Reglas ArchUnit | Rutas propias: R1 de billing admite `billing.*.service..` (almacén `4b3f107a...`, 281 líneas, el más grande); ciclos entre subdominios: slices de 8 subpaquetes (`66144943...`, 147 líneas) | R1 por módulo con `usecase -> {repository, policy, domain, service, dto, usecase, events, shared}` |
| Planning | `billing/planning` solo tiene `domain (17)`, `policy (34)`, `service (18)` (sin controller ni usecase) | |

## 6. `package-info.java`: cantidad y contenido

36 en total.

| Tipo | Cantidad | Qué dice hoy |
|---|---|---|
| Módulo (`<modulo>/package-info.java`) | 13 | Solo `@ApplicationModule(displayName = "...", allowedDependencies = {...})`. Para `shared` agrega `type = OPEN`; para `config` solo el `displayName`. |
| `<modulo>/api/package-info.java` | 7 (academicstructure, attendance, billing, enrollment, evaluation, identity, platform) | Solo `@NamedInterface("api")` |
| `<modulo>/events/package-info.java` | 9 (academicstructure, announcement, attendance, billing, enrollment, evaluation, graduation, identity, platform) | Solo `@NamedInterface("events")` |
| `<modulo>/usecase/package-info.java` | 7 (academicstructure, announcement, attendance, enrollment, evaluation, graduation, identity) | Solo `@NamedInterface("api")` (ver anomalía 5) |

Ninguno contiene Javadoc: son 36 archivos con una anotación y un import, 0 líneas de texto explicativo. No hay `package-info` en ninguna otra carpeta (`service`, `usecase/<sub>`, `controller`, `entity`, `repository`, `dto`, `policy`, `operation`, subdominios de billing, `graduation/certificate/*`, `notification/*`): solo 36 carpetas tienen `package-info` frente a 304 con clases (aprox. 88 % sin él).

## 7. Estado de los almacenes congelados relacionados (líneas por almacén)

| Regla | Líneas |
|---|---|
| R1 (casos de uso dependen solo de su subdominio), por módulo | billing 281, identity 178, enrollment 131, announcement 118, academicstructure 107, evaluation 31, graduation 27, attendance 45, platform y academicrecord/notification: no medidos (almacenes de menos de 4 líneas o no ubicados) |
| R2 (caso de uso no depende de otro `*UseCase`) | 16 |
| R3 (`service` no depende de `usecase`) | 11 |
| R4 (controller no depende de service/repository/usecase ajenos) | 265 |
| R6 (api sin entidades no `model`) | 6 |
| R7 (interfaz en `api` es `*Port` con implementador en otro módulo) | 13 |
| R10 (`@Transactional` fuera de service/operation/repository/api) | 55 |
| Ciclos entre subpaquetes de billing | 147 |

(Conteo de líneas no vacías del archivo del almacén; el número de violaciones puede diferir ligeramente.)

## 8. Qué NO verifiqué

- No compilé ni corrí ArchUnit/`ModularityTest`: los números de almacenes son líneas de los archivos congelados, no violaciones recalculadas.
- No leí el contenido de las clases salvo anotaciones, imports y firmas de nivel de tipo (`class`/`record`/`interface`/`enum`); la clasificación "especialista" vs "caso de uso" se basa en carpeta, sufijo y `@UseCase`.
- "Controladores que importan service/repository" cuenta imports, no usos efectivos ni la lista de colaboradores permitidos por R4 (hay 3 permitidos).
- El conteo por sufijo es por nombre de archivo: puede incluir records/DTOs con el mismo sufijo y no distingue interfaz de implementación salvo `UseCase`/`@UseCase`.
- Mapeo de cada almacén congelado a su regla: inferido del texto en `stored.rules`; verificar antes de usarlo en la propuesta.
- No miré `src/test` más allá de contar archivos y localizar los tests de arquitectura, ni `docs/architecture/`, ni el frontend.
- No revisé worktrees ni ramas abiertas: puede haber PRs que muevan clases (ver impacto en el Análisis 3).
