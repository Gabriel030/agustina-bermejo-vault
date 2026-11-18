# Análisis - Cobertura real de tests y puntos ciegos (8-nov)

Alcance: solo lectura sobre `origin/develop` @ `013400594` (`git archive` a un directorio temporal; el checkout local está ~600 commits atrás y no se tocó). No se corrió Maven, Vitest, Playwright ni PIT: todo lo de abajo sale de leer archivos y de recuentos con scripts sobre el código fuente. Rutas relativas a `backend/src/test/java/com/red_escuela/backend/` salvo que diga otra cosa. Lo no verificado está en la sección 7.

## 0. Veredicto corto

La suite es más profunda de lo que suele ser en un proyecto de este tamaño: 1349 clases de test de backend, 253 escenarios Karate en 40 features, 271 archivos / 2027 casos de Vitest, matriz de autorización de 473 endpoints × 8 identidades, validación de los mocks del front contra `contracts/openapi.json`, concurrencia con hilos reales en billing y matrícula, PIT con umbral 90 % en el dominio de billing. Los puntos ciegos no están en la cantidad sino en cuatro lugares concretos:

1. **La matriz de autorización prueba "no es 403", no "funciona"**: una celda ALLOW pasa con un 500 o un 404 (sección 2.1).
2. **Los flujos de punta a punta con navegador y la app completa en perfil demo no corren en el CI**; el smoke por rol existente es local, no cubre PLATFORM_ADMIN y solo verifica login + una ruta ajena (sección 4).
3. **Hay ~70 endpoints sin ninguna referencia HTTP en tests** (heurística, sección 2.2), con huecos que importan al dueño: sesiones del usuario, mesas del alumno, emisión de certificado de egreso, asistencia de cursos, descarga de comprobantes, notificaciones.
4. **PIT solo mira billing, `shared.domain` y `notification.delivery`**: las reglas de asistencia, notas, cupos/correlativas, regularidad y bloqueo de login no tienen mutación (sección 3.3).

## 1. Matriz flujo × tipo de test

Leyenda: `●` cubierto con evidencia concreta, `◐` parcial (detalle en la celda), `○` no encontré nada, `n/a` no aplica. "Matriz rol" = `security/AuthorizationMatrixTest` + `AuthorizationMatrixOwnershipTest`. "PIT" = perfil `mutation` del `pom.xml`. "Smoke app" = arranque completo + login por rol en CI.

| Flujo | Unit / dominio | Integración controller→Postgres (MockMvc) | Karate HTTP | Concurrencia | Matriz rol | PIT | Vitest (pantalla) | Playwright (local) |
|---|---|---|---|---|---|---|---|---|
| Inscripción a carrera / materia / curso, lista de espera | ◐ `enrollment/usecase/*`, reglas con mocks (`ProgramEnrollmentRulesTest` 13 mocks) | ● `EnrollmentControllerTest`, `ProspectByStaffIT`, `ReenrollmentControllerTest` | ● `autoservicio/inscribirse-a-un-curso`, `inscripciones-academicas/*` (24 escenarios) | ● `SectionEnrollmentConcurrencyIT`, `CourseEnrollmentLastSeatConcurrencyIT`, `EnrollmentConcurrencyTest` | ◐ 10 filas `program-enrollment`, 4 `section-enrollment`; el cambio de comisión y `payment-plan` sin fila de ownership | ○ | ● | ● `enrollment.spec.js` (3 tests) |
| Cursada y asistencia (carreras) | ◐ 20 de 28 clases de `attendance/` son solo mocks | ◐ solo `characterization/coursework/Attendance*` y `AttendanceStaffRulesIT` | ● `asistencia-y-notas.feature` | ○ (ni doble carga ni carga sobre clase cancelada) | ◐ 7 filas `section-instructor` solo de `program-sections`; `POST /program-sections/{id}/attendance` y `/export` sin fila | ○ | ● pero 2 pantallas sin error-path (ver 5) | ● `attendance-justification`, `attendance-risk` |
| Cursada y asistencia (cursos) | ◐ `CourseSectionAttendanceServicesTest` es 100 % mocks (`:67`, `:97-106`) | ○ | ○ | ○ | ○ (9 filas `course-sections/*` sin ownership) | ○ | ◐ | ○ |
| Notas | ◐ | ● `TeacherGradeGridCharacterizationTest`, `GradeCorrectionCharacterizationTest` | ● | ● `GradeItemConcurrencyIT` | ◐ `grade-grid`, `publish` de program-sections con ownership; `POST /section-enrollments/{id}/grade-items` y el equivalente de cursos sin | ○ | ● salvo `DirectorSectionGrades` (sin test) | ● `grades.spec.js` (alta, corrección, docente ajeno) |
| Mesas de examen | ● `RegularStudentForFinalExamPolicy`, `FinalExamRegularStudentRuleTest` | ◐ `MeExamBoardRegistrationControllerTest` usa mocks | ● `mesas-de-examen.feature` (10 escenarios: tribunal, ventana, regular, ajeno) | ○ | ◐ `withdraw` cubierto por Karate (404 ajeno); `GET /me/exam-boards` sin ninguna referencia | ○ | ◐ solo `PreceptorMesaExamen` | ○ |
| Certificados (regular, egreso, público) | ● `RegularityEvaluatorTest`, `CertificatePdfRendererTest` | ◐ regular: `IssueRegularCertificateIntegrationTest` (MockMvc real). Egreso: `IssueGraduationCertificateIT` llama al caso de uso, no al endpoint. Público: `PublicCertificateControllerIT` | ◐ `graduacion-y-excepciones.feature` | ◐ solo regular | ◐ `GET /me/program-enrollments/{id}/certificates/regular` con ownership; `POST /graduation-certificates`, `GET /graduation-certificates/{id}/pdf`, `GET /regular-certificates/eligibility` sin referencia | ○ | ◐ `DirectorAprobacionesEgresos` sin test | ○ |
| Alta de usuarios y roles | ● `identity/policy|domain` (10 clases) | ● `StaffCreationCharacterizationTest`, `ProspectByStaffIT` | ● `personas/staff`, `prospecto-y-alumno` | ○ | ● | ○ | ● `GestionPersonal`, `NuevoAlumno` | ○ |
| Login / refresh / recuperación | ● `JwtServiceTest`, `RefreshTokenReuseTest` | ● `AuthControllerTest`, `PasswordRecoveryCharacterizationTest`, `LoginAndLockoutCharacterizationTest` | ● `auth/*` (23 escenarios) | ● `RefreshTokenConcurrencyIT` | ● | ○ (el bloqueo de cuenta y el reuso de refresh no están en el alcance de PIT) | ● `Login`, `ForgotPassword`, `login.integration` | ◐ `session.spec.js` (recarga, refresh); `/me/sessions` ○ |
| Subida y revisión de comprobantes | ● | ● `BankTransferReceiptSubmissionEndpointIT`, `CourseReceiptReviewIT`, `LeftOutInvoice…IT` | ● `bank-transfer-receipts.feature` | ● billing (57 clases con hilos) | ◐ `POST /me/invoices/{id}/bank-transfer-receipts` y `GET /bank-transfer-receipts/{id}/file` sin referencia | ◐ billing sí; `shared.storage` no | ● | ● `bank-transfer-receipt.spec.js` (aprobado y rechazado) |
| Billing (cuotas, notas de crédito, mora, MP) | ● | ● (77 clases con MockMvc) | ● 70 escenarios | ● | ● | ● 90 % (último dato registrado 92 %) | ● 68 componentes sin test propio, cubiertos por páginas | ◐ solo comprobantes |

## 2. Autorización: huecos en la matriz

### 2.1 (alta) La matriz no distingue "autorizado y funcionando" de "autorizado y roto"

`security/AccessExpectation.java:19-23`: para ALLOW, PUBLIC y OWNER la única condición de fallo es `status == 403`. Un 500, un 404 o un 401 con token válido pasan. Además `MinimalRequestBodies` manda cuerpos mínimos, así que la mayoría de las celdas ALLOW de escritura terminan en 400 por validación y se consideran verdes. Consecuencia: los 2256 requests del test dan evidencia fuerte de los DENY (si el DENY devuelve 400 el propio test lo marca "no concluyente", bien) y evidencia casi nula de que el endpoint permitido responde.

La mitad que sí está bien: `AuthorizationMatrixCompletenessTest` obliga a que todo handler tenga una fila y toda fila un handler; el CSV tiene 473 filas (228 GET, 208 POST, 26 PUT, 2 PATCH, 9 DELETE).

### 2.2 (alta) Ownership: solo 29 de 473 filas

Columna `ownership` del CSV: 29 filas (`program-enrollment` 10, `section-instructor` 7, `section-enrollment` 4, `course-section-enrollment` 4, `annual-upfront-request` 2, `attendance-section-instructor` 1, `staff-record` 1). Hay 71 filas con variable de ruta donde ALUMNO o DOCENTE tienen ALLOW y no hay ownership. Las que más duelen (por estar en flujos críticos) y para las que **no encontré un test que use el recurso de otra persona** (ver la salvedad de la sección 7):

| Endpoint | Riesgo |
|---|---|
| `POST /course-sections/{id}/attendance`, `GET …/roster`, `…/attendance/history`, `…/absence-report`, `…/attendance/export`, `…/class-sessions/{date}`, `POST …/cancel`, `GET …/grade-grid`, `POST …/grade-items/publish` (9 filas de cursos) | Las equivalentes de `program-sections` sí tienen fila `section-instructor`; las de cursos no. La verificación existe en el código (`AttendanceSectionAccessChecker.requireOwnCourseSection`) pero solo se ejercita con mocks (`CourseSectionAttendanceServicesTest:102-106`) |
| `POST /program-sections/{id}/attendance`, `GET /program-sections/{id}/attendance/export` | Escritura de asistencia y exportación sin ownership en la matriz (las otras 7 de la misma comisión sí) |
| `POST /section-enrollments/{id}/grade-items`, `POST /course-section-enrollments/{id}/grade-items` | Carga de nota por docente; el test e2e `grades.spec.js:52` cubre "docente fuera de la comisión" solo para el camino de carreras |
| `PUT/DELETE /announcements/{id}`, `GET /announcements/{id}/recipients`, `POST /course-sections/{sectionId}/announcements` | Aviso de otra comisión |
| `POST /me/attendance/{id}/justify`, `POST /attendance/{id}/change-requests` | Justificar la ausencia de otro alumno |
| `POST /me/invoices/{id}/bank-transfer-receipts`, `POST /me/invoices/{id}/mp-preference`, `GET /me/invoices/{id}/price-breakdown`, `GET /me/course-enrollments/{id}/invoices` | Cuota de otro alumno (plata) |
| `POST /me/notifications/{id}/read`, `POST /me/announcements/{id}/read`, `DELETE /me/sessions/{id}` | Menor gravedad, pero `/me/sessions` completo está sin tests (2.3) |

Esto se solapa con el hallazgo C-1 de la nota de concurrencia (el `enrollmentId` del body de asistencia no se valida contra la comisión): hoy ningún test lo detectaría, porque no hay un test HTTP de asistencia con matrícula de otra comisión.

### 2.3 (alta) Endpoints sin ninguna referencia en tests Java ni Karate

Heurística: por cada fila del CSV busqué la ruta (con `{x}` como comodín, unida con las formas de concatenación de Java y de `path 'a', x, 'b'` de Karate) en `backend/src/test`, excluyendo los archivos de la propia matriz. 94 filas sin coincidencia; después de revisar a mano las dudosas (por ejemplo `staff/{id}/withdraw` sí tiene `WithdrawStaffServiceTest`, pero a nivel servicio, sin HTTP), quedan estas con impacto funcional:

- **Sesiones del usuario:** `GET /me/sessions`, `DELETE /me/sessions`, `DELETE /me/sessions/{id}` (0 coincidencias en Java y Karate; el revoke existe solo a nivel especialista: `IdentitySpecialistsTransactionIT:70-85`).
- **Mesas del alumno:** `GET /me/exam-boards`.
- **Certificados de egreso:** `POST /graduation-certificates`, `GET /graduation-certificates/{id}/pdf`, `GET /regular-certificates/eligibility`.
- **Asistencia de cursos:** 8 endpoints de `course-sections/{id}/attendance*` y `class-sessions`, `GET /course-sections/{id}/roster`, `GET /course-section-enrollments/{id}/attendance`, `GET /me/course-section-enrollments/{id}/attendance`.
- **Asistencia de carreras sin HTTP:** `GET /program-sections/{id}/attendance/history|absence-report|export`, `POST …/class-sessions/{date}/cancel`, `GET /program-enrollments/{id}/attendance-summary`.
- **Comprobantes:** `GET /bank-transfer-receipts/{id}/file` (descarga), `POST /me/invoices/{id}/bank-transfer-receipts` (la ruta que usa Karate es `/me/bank-transfer-receipts`).
- **Notificaciones:** `GET/PUT /me/notification-preferences` (solo aparece en `ManagementRequestLimitsTest`), `POST /me/notifications/{id}/read`.
- **Estructura académica:** `POST /subject-sections/{id}/modification-request` + `approve` + `reject`, `GET/POST /program-subjects/{id}/corequisites`, `DELETE /program-subjects/corequisites/{id}`, `GET/PUT /shift-ranges`, `POST /classrooms/{id}/deactivate`, `GET /classrooms/{id}/occupancy`, `PUT /evaluation-schemes/{id}`.
- **Altas por Google:** `POST /auth/google`, `POST /auth/google/register` (hay `RegisterWithGoogleServiceTest` y `GoogleIdTokenServiceCircuitTest`, sin HTTP).
- **Billing administrativo:** `GET/POST /billing-runs*` (7), `POST /monthly-invoice-runs/simulations|manual-issuances|…/retries`, `GET /financial-dashboard/debtors` y `/debtors/page`, `GET /course-enrollments|program-enrollments/{id}/payment-standing*`, `POST /program-enrollments/{id}/advance-billing-year|advance-enrollment-fee|payment-plan`, `GET /invoices/{id}/price-breakdown`, `GET /payment-config/qr-image`. (`DebtorsQueryCountTest` y `MetricsAccessAndPerformanceIT` cubren la capa de servicio.)

Los de billing están más protegidos que el resto por `BillingInvariantChecker`, PIT y los escenarios temporales; los de arriba de esa lista no tienen red equivalente.

## 3. Calidad de los tests que sí existen

### 3.1 Aserciones débiles

78 clases usan `MockMvc`: 1457 aserciones de status contra 1413 de cuerpo/headers (relación global sana). Las que tienen relación muy baja (≥5 status):

| Clase | status / cuerpo |
|---|---|
| `billing/discount/controller/StudentDiscountRoleMatrixTest` | 21 / 0 |
| `billing/payment/operation/BankTransferReceiptSubmissionAuthorizationTest` | 6 / 0 |
| `characterization/coursework/MeScheduleIntegrationTest` | 6 / 0 |
| `billing/reporting/service/MetricsAccessAndPerformanceIT` | 7 / 0 |
| `identity/controller/VerifyEmailControllerTest` | 9 / 1 |
| `characterization/access/PasswordRecoveryCharacterizationTest` | 17 / 2 |
| `billing/annualupfront/controller/AnnualUpfrontCashPaymentIT` | 15 / 2 |
| `characterization/access/OwnProfileCharacterizationTest` | 14 / 2 |

No leí cada una: pueden verificar el efecto vía repositorio (por ejemplo `PasswordRecoveryCharacterizationTest` sí prueba reuso del token, quemado a la 5ª clave errónea y política de contraseña por nombre de método). Son candidatas a revisar, no fallas confirmadas.

### 3.2 Mocks que reemplazan lo que importa

- **Casos de uso con solo Mockito (sin Spring ni Postgres):** `attendance/` 20 de 28 clases, `graduation/` 13 de 26, `enrollment/` 24 de 60, `identity/` 26 de 64, `announcement/` 10 de 14, `academicstructure/` 28 de 69, `evaluation/` 7 de 25. Esto contradice el principio de `docs/context/testing.md` ("no se mockea la base"): no mockean el repository, mockean al colaborador (especialistas), pero el resultado es el mismo para la pregunta de riesgo "¿funciona de verdad contra la base?". El ejemplo más claro es `attendance/usecase/record/CourseSectionAttendanceServicesTest.java`: `mock(Instructor.class)`, `sectionAccess` simulado, y es la única prueba de toda la asistencia de cursos.
- `evaluation/…/MeExamBoardRegistrationControllerTest` es un test de controller con mocks (4); el flujo real de mesas lo cubre Karate, pero `GET /me/exam-boards` no.
- `@SharedMockBeans` (`testsupport/SharedMockBeans.java:22`) reemplaza `EmailService`, `GoogleIdTokenService`, `AllocateAccountCreditUseCase`, `LateFeeAccrualStep` y `LateFeeOnOverdueInvoiceListener` en 9 clases (`NightlyBillingRunnerIT`, `PasswordResetTest`, `CurrentAccountAllocationErrorResponsesTest`…). Que `NightlyBillingRunnerIT` corra con la imputación de crédito y la mora simuladas significa que el runner nocturno completo no se prueba con esos pasos reales en esa clase (otras clases de billing sí los usan).
- **Front:** 64 archivos con `vi.mock`, pero 39 son `@/context/AuthContext` (inyectar rol, razonable) y 24 `sonner`; solo 5 mockean `@/api/client`. El resto del front usa MSW, que es la decisión correcta.

### 3.3 PIT: alcance y sobrevivientes

- `backend/pom.xml:487-517` (targetClasses): `shared.domain.*`, `billing.*` (configuración, operación, invoice, account, note, planning, pricing, discount, collections, reporting, payment, gateway), `notification.delivery.*`, `MaskedEmailAddress`. **No entra ninguna clase de `attendance`, `evaluation`, `enrollment`, `graduation`, `identity`, `academicstructure`.** Existen clases de política/dominio puro ahí: `attendance` (`AttendanceSameDayCorrectionPolicy`, 4 clases policy/domain), `evaluation` (`RegularStudentForFinalExamPolicy`, `WithdrawalDateWithinAllowedRangePolicy`), `identity` (10), `academicstructure` (7), `enrollment` (2).
- `docs/billing/mutation-exclusions.md` declara cero exclusiones y 100 % en `shared.domain`. El log local `docs/testing/local-test-log.md` (fila del 14-oct, #216) deja constancia de sobrevivientes en `LateFeeAccrualPlanner:27,45` y `LateFeeCharge:105-108` (collections.domain 88 %). Si están resueltos hoy no lo verifiqué (no corrí PIT); el umbral es global 90 %, así que un paquete crítico puede estar bajo 90 % sin que el job falle.
- PIT corre con 1000 intentos de jqwik, no con los 200 del tier `pr`; los sobrevivientes que aparecen solo con 200 no se detectarían, pero es el sentido seguro.

### 3.4 Reloj real y orden

- Buenas noticias: `Thread.sleep` aparece solo 7 veces (4 en archivos de test reales: `TestDatabaseIsolation`, `ProcessedEffectGuardIntegrationTest:131` con 200 ms, `IdempotencyKeyHandlerIT:358` con polling y deadline de 30 s, dos tests de concurrencia de billing), y `TestSuiteRules.testsDoNotSleep()` lo impide en lo nuevo (regla congelada con `FreezingArchRule`). Hay 108 archivos con Awaitility y 146 con `MutableClock`. `@Disabled` real: solo fixtures de reglas. El front tiene 0 `skip/todo` y 0 `waitForTimeout`; `fixedClock` en 23 archivos.
- Riesgo sin red: **503 llamadas a `LocalDate/LocalDateTime/Instant.now()` en 121 archivos de test** (`service` 31, `specialist` 14, `usecase` 12, `controller` 9…). `RawNowInBillingTest` solo cuida billing. Ejemplos con dependencia de fecha real en flujos de inscripción: `enrollment/controller/EnrollmentControllerTest.java:164` (`cursadaStart = LocalDate.now()`), `:332`, `ReenrollmentControllerTest.java:155` (`YearMonth.now().minusMonths(3)`), `ProspectByStaffIT.java:194` (`LocalDate.now().minusYears(10)`). Candidatos a fallar en fin de mes, 31-dic, cambio de ciclo lectivo o fin de semana. No encontré ningún job que corra la suite con una fecha distinta a la real.
- Karate corre en el CI salvo cuando el diff es solo lógica de billing (`docs/context/testing.md`, tabla de grupos), lo que es razonable; `retries: 1` de Playwright está solo con `CI`, y no hay job de E2E.

### 3.5 Contrato front-back

- `docs/context/testing.md` dice "falta la validación de los mocks del front (Q13b)", pero ya está implementada: `frontend/src/test/setup.js:8-9,85` valida cada respuesta de cada handler MSW contra `contracts/openapi.json` y falla el test si hay desvío fuera del baseline. El documento quedó desactualizado.
- `frontend/src/test/contract/contract-baseline.json`: **83 operaciones silenciadas** (79 `test-handlers`, 3 `default-handlers`, 1 `app-request`). Cada entrada silencia además la validación de la respuesta de esa operación para siempre. Dentro del baseline están operaciones críticas: `POST /me/course-enrollments`, `POST /me/program-enrollment-applications`, `POST /me/exam-board-registrations`, `POST /program-sections/{id}/attendance`, `PUT /me/section-evaluation-configs/{sectionId}`, `POST /prospects/{id}/confirm`, `POST /me/bank-transfer-receipts`, `POST /students/{id}/cash-payments`, `GET /program-enrollments/{id}/progress`, `GET /programs/{id}/subjects`, `PUT /me` (la app manda null en campos que el contrato declara no-nulos).
- 23 entradas dicen "Money.amount: el backend serializa string decimal y el contrato declara number". Ese era un bug de contrato; hay `MoneyWireSchemaCustomizerTest` y `PercentageWireSchemaCustomizerTest` que sugieren que se corrigió, pero el baseline no se vació (no lo verifiqué contra el `openapi.json` actual).
- `frontend/src/test/unhandled-baseline.json`: 44 líneas de requests sin handler que se toleran (ej. `AdministrativoFacturacion.test.jsx` hace 171 `GET /collection-reminders/contact-list` no mockeados, `DocenteComisionDetalle.test.jsx` 23). Son pantallas que disparan llamadas cuya respuesta nunca se ve.
- Lado backend: `OpenApiSnapshotTest` + `oasdiff` (`scripts/oasdiff-breaking.sh`, job `backend-contract` del CI) detectan cambios de forma. Lo que nadie valida es la **respuesta real contra el esquema**: Karate usa `match` manuales, no el `openapi.json`.

## 4. Smoke de la app completa

Lo que existe:
- `demo/DemoSeedIT.java` (CI, `@ActiveProfiles({"test","demo"})`): arranca la app con el seed demo y comprueba que los 5 usuarios demo existen y loguean (`:120`, `:160`), que hay matrículas, notas y asistencia (`:151`, `:168`). Es lo más cercano a un smoke: **no llama ningún GET de ningún rol más allá de `/me/program-enrollments`**.
- `e2e/specs/smoke/role-access.spec.js` (Playwright): por cada rol (alumno, docente, preceptor, administrativo, director) login → aterriza en su home → una ruta de otro rol redirige a `/no-autorizado`; más cierre de sesión y recarga/refresh (`session.spec.js`). **No cubre PLATFORM_ADMIN** (`e2e/fixtures/accounts.js` no lo tiene) ni abre ninguna pantalla con datos.
- `e2e/specs/demo/*` y `flows/bank-transfer-receipt.spec.js`: 9 tests de flujo real (asistencia, inscripción, notas, comprobante).
- Dónde corren: `e2e/README.md` ("No hay job de E2E en el workflow") y `docs/context/testing.md` ("solo local: `scripts/system-tests.sh`"). En `docs/testing/local-test-log.md` no hay ninguna fila de Playwright, así que no hay registro verificable de la última corrida. Los smokes previos a release están hechos a mano (directorios `smoke7`…`smoke9` en `/tmp`, sin script versionado).

## 5. Pantallas del front sin recorrido

- De 84 archivos en `pages/`: 13 no los referencia ningún test: `DirectorSectionGrades`, `DirectorAprobacionesEgresos`, `DirectorAprobacionesConfigEvaluacion`, `PreceptorOfertaAcademica`, `PanelModulo`, `PanelAgregarMateria`, `AdministrativoHolidays`, `tabs/AcademicoTab`, `tabs/EvaluacionTab` y 4 utilitarias (`CargaInicial`, `ModuleDisabled`, `NoAutorizado`, `Placeholder`). Las tres de "Director" son pantallas de aprobación: es donde el director decide egresos y configuración de evaluación.
- Con test pero sin ninguna señal de camino de error (sin respuesta 4xx/5xx, `HttpResponse.error` ni alert): `AlumnoPagarOnline`, `AlumnoPagoEstado` (pantallas de vuelta de MercadoPago), `AlumnoMateriaDetalle`, `Catalogo`, `DatosPersonalesTab`, `DirectorAniosLectivos`, `DirectorSubjectReview`, `FinancieroTab`, `PreceptorDetalleCarrera`, `PreceptorDetalleCurso`, `StaffAnnouncementReaders`, `StaffSectionRoster`.
- Sin interacción de usuario (solo render): `AlumnoMateriaDetalle`, `AlumnoPagarOnline`, `AlumnoPagoEstado`, `DatosPersonalesTab`, `DocenteMisComisiones`, `PreceptorDetalleCurso`, `VerificacionEmail`.
- Solo 2 tests de flujo multi-pantalla (`test/flows/login.integration.test.jsx`, `registro.integration.test.jsx`). Rutas y menús por rol están bien cubiertos (`routes/routeTable.test.jsx`, `roleMenu.test.jsx`, `ModuleGate.test.jsx`).
- Sin umbral de cobertura: `frontend/vite.config.js:83-87` define el provider v8 y reportes pero ningún `thresholds`; no hay forma automática de saber cuánto del front se ejerce. (La métrica "hook/componente nunca nombrado en un test" que calculé da 81 de 100 hooks y 169 de 297 componentes, pero la descarto como evidencia: casi todo se ejerce indirectamente por las páginas.)

## 6. Estrategia mínima propuesta

### 6.1 Smoke de humo por rol (el de mayor retorno)

Una sola clase de backend, **`RoleSmokeIT`**, en el CI (no Playwright), reutilizando lo que ya existe:
- Base: `DemoSeedIT` (perfil `test,demo`, `RANDOM_PORT`, `DemoHttpClient`). Roles: los 5 demo + PLATFORM_ADMIN (sembrar uno; hoy `AuthorizationMatrixFixtures` ya crea identidades para la matriz).
- Por rol: login real (`POST /auth/login`), `GET /me`, y recorrer **todas las filas GET sin variable de ruta que el CSV marca ALLOW/OWNER/PUBLIC para ese rol** (en `authorization-matrix.csv`: ALUMNO 44, DOCENTE 40, PRECEPTOR 43, ADMINISTRATIVO 72, DIRECTOR 74, PLATFORM_ADMIN 8, de 91 GET sin path vars). Aserción: status 2xx (o un 4xx esperado y listado explícitamente) y **nunca 5xx**; cuerpo validado contra el esquema de `contracts/openapi.json` con el mismo validador que ya usa el front (portar `validateAgainstContract` o usar `swagger-request-validator`).
- Costo: ~1 contexto de Spring extra (el de `DemoSeedIT` se puede compartir), unos pocos segundos por rol. Cierra de un golpe el hueco 2.1 para los GET y detecta 500 por seed/migraciones/serialización.
- Segunda mitad, barata: **un recorrido por rol con ids reales** tomados del seed (`/me/program-enrollments` → `/me/program-enrollments/{id}/progress`…, y para staff el listado → detalle), que además ejerce las filas con `{id}`.

Complemento de navegador (nightly, no por PR): extender `role-access.spec.js` para que cada rol abra cada ítem de su menú (`routes/roleMenu.js`), con un `page.on('response')` que falle ante cualquier respuesta ≥ 500, un `console.error` o el `ErrorBoundary` visible; agregar PLATFORM_ADMIN. Sumar el job `e2e` al workflow como `nightly-tests.yml` (la infraestructura de Docker y `system-tests.sh` ya está). No bloquea PRs, avisa en la mañana.

### 6.2 Contratos por flujo

Hoy los flujos tienen Karate (con `match` manual) y MSW (validado contra el contrato, con 83 excepciones). Propuesta en tres movimientos, de menor a mayor costo:
1. **Validar todas las llamadas de Karate contra `openapi.json`**: un `karate-config.js` hook (`karate.configure('afterScenario'…)` o un proxy/filtro en el servidor de test) que valide cada request/response del run. Los 253 escenarios pasan a ser contratos gratis, sin escribir uno nuevo.
2. **Un archivo Karate por flujo crítico con 1 camino feliz + 1 negativo de dueño ajeno**, dentro del mismo run: inscripción (programa y curso), asistencia de cursos, notas con publicación, mesa, emisión de certificado de egreso, comprobante, sesiones. Los de carreras ya existen; faltan asistencia de cursos, certificado de egreso, `/me/sessions`, `/me/exam-boards`.
3. **Vaciar el baseline del front** con un presupuesto: cada PR que toca una operación del baseline la saca. Empezar por las 11 operaciones críticas listadas en 3.5. Si las 23 de `Money.amount` ya están corregidas en el contrato, eliminarlas en un solo PR (mecánico).

### 6.3 Reglas baratas que evitan regresión

- Extender `AccessExpectation` para que ALLOW de GET (no solo DENY) falle con 5xx.
- Extender `RawNowInBillingTest`/regla ArchUnit a todo `src/test` con baseline congelado (como ya hace `raw-now-baseline.txt`) para que no crezcan las 503.
- Una corrida nightly extra con `-Duser.timezone` y reloj de sistema fijado a un día malo (31-dic, 29-feb, domingo). Si no se puede mover el reloj del contenedor, al menos una regla que prohíba `now()` sin reloj inyectado en tests de `enrollment` y `academicstructure`.
- Agregar al PIT los paquetes de política de `attendance`, `evaluation`, `identity` y `enrollment` (ver T-4 abajo) con el filtro de `detect-changes.sh`.

## 7. Lo no verificado

- **Nada se ejecutó.** Las cifras de tests salen de leer archivos y contar con scripts; no sé cuántos tests pasan hoy, cuánto tardan ni si algún `*IT` está roto en `develop`.
- La heurística de "endpoint sin referencia en tests" busca la ruta como texto. Puede dar falso positivo si un test arma la ruta con constantes o helpers que mi normalización no entendió, y falso negativo si la cadena aparece pero en un contexto no relacionado (por ejemplo un comentario). Revisé a mano `/me/sessions`, `billing-runs`, `graduation-certificates`, `shift-ranges`, `me/exam-boards`, asistencia de cursos, `auth/google`, `corequisites`, `modification-request` y las confirmé. El resto de la lista de 2.3 no la revisé una por una.
- La extracción de `git archive` tuvo colisiones de mayúsculas/minúsculas en el sistema de archivos (varios archivos de `backend/src/main` no se escribieron). Los tests, `.github`, `docs`, `e2e`, `frontend/src` y `contracts` sí se extrajeron completos (1349 clases de test y 271 de front, coherente con el recuento previo). Cualquier cifra sobre `src/main` (cantidad de clases por módulo) es aproximada.
- Los tests de la lista 3.1 pueden verificar el efecto contra repositorios y no solo el status; no abrí cada uno.
- No sé si el código de ownership de los endpoints de 2.2 está bien implementado: solo afirmo que la matriz y los tests no lo comprueban con el recurso de otra persona. Sí sé que `AttendanceSectionAccessChecker` existe y que `Attendance*` lo usa; no lo auditó nadie en esta nota.
- El estado de los sobrevivientes de PIT (`LateFeeAccrualPlanner`, `LateFeeCharge`) viene del log local del 14-oct; no corrí PIT ni miré artifacts del CI.
- No sé si `mutation-develop-cold.yml` o `nightly-tests.yml` están verdes ni si el nightly se está ejecutando (los `schedule` no corren hasta el próximo release a `master`, según `docs/context/testing.md`).
- No medí flakiness real (no hay historial de corridas del CI en esta lectura); los riesgos de la sección 3.4 son por inspección del código.
- Si los Playwright pasan hoy: no consta. No hay fila en el log local.
- Nada sobre rendimiento (k6 y presupuestos) más allá de lo declarado en `testing.md`.

## 8. Hallazgos priorizados

| # | Sev. | Hallazgo | Evidencia | Paquete |
|---|---|---|---|---|
| T-1 | Alta | La matriz acepta cualquier cosa menos 403 en ALLOW/PUBLIC/OWNER | `security/AccessExpectation.java:19-23` | P1 |
| T-2 | Alta | Sin smoke de humo por rol en CI (ni PLATFORM_ADMIN en Playwright); E2E solo local y sin rastro de última corrida | `e2e/README.md`, `e2e/fixtures/accounts.js`, `.github/workflows/ci.yml` sin job E2E, `docs/testing/local-test-log.md` | P1, P7 |
| T-3 | Alta | Ownership sin prueba de "recurso ajeno" en asistencia/notas de cursos, carga de notas, justificar, cuotas del alumno, avisos | `authorization-matrix.csv` (29/473 con ownership), sección 2.2 | P2 |
| T-4 | Alta | PIT excluye asistencia, notas, cupos/correlativas, regularidad, identity | `backend/pom.xml:487-517` | P6 |
| T-5 | Alta | Endpoints sin HTTP: sesiones, mesas del alumno, emisión y PDF de certificado de egreso, asistencia de cursos, descarga de comprobante | sección 2.3 | P3, P4 |
| T-6 | Media | Asistencia de cursos solo con mocks y sin concurrencia; sin test de carga sobre clase cancelada ni de `enrollmentId` ajeno | `attendance/usecase/record/CourseSectionAttendanceServicesTest.java:67,97-106`; C-1 y C-2 de la nota de concurrencia | P3 |
| T-7 | Media | Baseline de contrato front con 83 operaciones silenciadas, incluyendo inscripción, asistencia y comprobantes; 23 por `Money.amount` | `frontend/src/test/contract/contract-baseline.json` | P5 |
| T-8 | Media | 503 `now()` reales en 121 tests; solo billing tiene regla | sección 3.4 | P8 |
| T-9 | Media | Pantallas de aprobación del director sin test (egresos, configuración de evaluación, notas de comisión); retorno de MercadoPago sin camino de error | sección 5 | P9 |
| T-10 | Baja | `testing.md` desactualizado: dice que falta Q13b (la validación de mocks ya existe) | `frontend/src/test/setup.js:8-9,85` | P10 |
| T-11 | Baja | Aserciones solo de status en ~8 clases | sección 3.1 | P10 |
| T-12 | Baja | Sin umbral de cobertura en el front | `frontend/vite.config.js:83-87` | P10 |

## 9. Backlog de paquetes (≤100k tokens cada uno)

Orden sugerido por valor / costo. Cada paquete entrega algo observable y se prueba solo; ninguno requiere migraciones.

| Paquete | Qué entrega | Archivos concretos | Tamaño | Tests propios |
|---|---|---|---|---|
| **P1** Smoke de humo por rol + matriz sin falsos verdes | `RoleSmokeIT` (6 roles, GETs sin path var del CSV, status < 500, cuerpo contra `openapi.json`); `AccessExpectation` falla ALLOW con 5xx (GET) | `demo/DemoSeedIT.java` (base), `security/AuthorizationMatrixSupport.java`, `AccessExpectation.java`, `contracts/openapi.json`, `frontend/src/test/contract/validateAgainstContract.js` (portar) | ~80k | La propia clase; se rompe a propósito un endpoint para ver rojo |
| **P2** Ownership de recurso ajeno | Filas `ownership` nuevas en el CSV y `OwnershipKind` para: `course-sections` (9), `program-sections/{id}/attendance` POST y export, `grade-items` de docente (2), `announcements/{id}`, `/me/attendance/{id}/justify`, `/me/invoices/{id}/*` (3), `/me/course-enrollments/{id}/invoices`, `/me/notifications/{id}/read`, `/me/sessions/{id}` | `security/OwnershipKind.java`, `OwnershipFixtures.java`, `authorization-matrix.csv` | ~70k | `AuthorizationMatrixOwnershipTest` ya parametriza |
| **P3** Asistencia de cursos y de carreras por HTTP | MockMvc o Karate: tomar asistencia (curso y carrera), `enrollmentId` de otra comisión (debe rechazar: ver C-1), carga sobre clase cancelada (C-2), roster, historial, exportación, cancelar clase, concurrencia de doble carga | `attendance/usecase/record/CourseSectionAttendanceServicesTest.java` (hoy 100 % mocks), `resources/karate/evaluacion-y-asistencia/asistencia-y-notas.feature`, `AttendanceCharacterizationTest` | ~90k | Es el paquete de pruebas |
| **P4** Sesiones, mesas del alumno, certificado de egreso y comprobantes | Karate o MockMvc de: `GET/DELETE /me/sessions`, `GET /me/exam-boards`, `POST /graduation-certificates` + `/pdf` + `/regular-certificates/eligibility`, `GET /bank-transfer-receipts/{id}/file`, `POST /me/invoices/{id}/bank-transfer-receipts`, `/me/notification-preferences`, `auth/google` con `GoogleIdTokenService` simulado | `resources/karate/auth/`, `autoservicio/`, `procesos-administrativos/bank-transfer-receipts.feature`, `graduation/certificate/usecase/IssueGraduationCertificateIT.java` | ~90k | Los propios |
| **P5** Contrato de Karate y poda del baseline del front | Validar cada llamada de Karate contra `openapi.json`; sacar del baseline las 11 operaciones críticas (inscripción, asistencia, comprobante, mesas, prospect) y las 23 de `Money.amount` si el contrato ya está corregido | `karate/KarateSuiteTest.java`, `resources/karate-config.js`, `frontend/src/test/contract/contract-baseline.json`, handlers de `frontend/src/test/mocks/handlers.js` | ~100k (partir en 5a Karate y 5b baseline si pasa) | Los existentes más el nuevo |
| **P6** PIT en asistencia, evaluación, identity y enrollment | Sumar los paquetes `*.policy`/`*.domain` de esos módulos a `targetClasses`/`targetTests` y a `detect-changes.sh` y `mutation-develop-cold.yml`; matar sobrevivientes con tests puros | `backend/pom.xml:487-540`, `.github/scripts/detect-changes.sh`, `attendance/policy/*`, `evaluation/policy/*`, `identity/*` | ~100k (medir el primer baseline antes de fijar umbral por paquete) | PIT mismo |
| **P7** Playwright por rol en nightly | Menú completo por rol + PLATFORM_ADMIN, falla ante ≥ 500/`console.error`/ErrorBoundary; job `e2e` en `nightly-tests.yml` | `e2e/specs/smoke/role-access.spec.js`, `e2e/fixtures/accounts.js`, `.github/workflows/nightly-tests.yml`, `frontend/src/routes/roleMenu.js` | ~70k | Es el test |
| **P8** Reloj y fecha | Regla ArchUnit congelada contra `now()` crudo en todo `src/test`, y arreglo de los 4 usos más expuestos (`EnrollmentControllerTest:164,332`, `ReenrollmentControllerTest:155`, `ProspectByStaffIT:194`) con `MutableClock`; corrida nightly con fecha borde | `architecture/RawNowInBillingTest.java`, `resources/raw-now-baseline.txt`, `.github/workflows/nightly-tests.yml` | ~60k | La regla |
| **P9** Front: pantallas sin red | Tests de render + interacción + error para `DirectorAprobacionesEgresos`, `DirectorAprobacionesConfigEvaluacion`, `DirectorSectionGrades`, `AlumnoPagarOnline`, `AlumnoPagoEstado`, `PreceptorOfertaAcademica`; un flujo integrado de inscripción como `login.integration.test.jsx` | `frontend/src/features/{graduation,evaluation}/pages`, `frontend/src/pages/Alumno*`, `frontend/src/test/flows/` | ~90k | Los propios |
| **P10** Higiene | Actualizar `docs/context/testing.md` (Q13b ya implementado, ubicar PIT y smoke); revisar las 8 clases de 3.1; umbral de cobertura del front en `vite.config.js` calculado a partir de una corrida real | `docs/context/testing.md`, `frontend/vite.config.js`, clases de 3.1 | ~40k | Cada una |

Orden recomendado: **P1 → P2 → P3** primero (cierran la mayor parte del riesgo de "funciona / pertenece a quien corresponde" con tests que corren en el CI actual), luego P4 y P5 en paralelo, P6 cuando termine la ronda de billing, P7 y P8 como nightly, P9 y P10 al final.
