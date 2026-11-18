# Análisis - Seguridad de endpoints, roles y errores (8-nov)

> Revisión defensiva, solo lectura, de la propia app. No se ejecutó nada contra servidores, no se corrió Maven, no se hizo checkout.
> **Base analizada:** `origin/develop` @ `8f1136f08` (extraído con `git archive` a un directorio temporal, sin tocar el repo). El checkout local (`refactor/cycle-identity-api`) está **602 commits atrás** de develop: ahí faltan SEC-1 a SEC-6 (CSP, JwtSecretPolicy, claims iss/jti, reuso de refresh, timing de login, frescura del webhook MP). Se leyó el árbol local solo para contrastar; los hallazgos de abajo están confirmados contra develop salvo donde se indica.
> **Alcance de la evidencia:** lectura estática de código. Todo lo marcado "no ejecutado" es inferencia del código, no una prueba en vivo.

## Resumen ejecutivo

- Críticas: **ninguna** encontrada.
- Altas: **1** (A1: carga de notas por mesa sin atar la mesa a la inscripción).
- Medias: **5** (M1 a M5).
- Bajas e informativas: 9.
- El diseño base es sólido: `anyRequest()` autenticado (excepto PLATFORM_ADMIN, que solo entra a `/platform/**` y `/me`), `@PreAuthorize` en 425 endpoints o en su use case, propiedad de recursos del alumno con 404 uniforme, scoping del docente por comisión, módulo de facturación forzado por interceptor, manejador global sin stacktraces ni SQL, rate limit, lockout, rotación de refresh, firma HMAC del webhook de Mercado Pago, subidas con tipo y firma de archivo.

## 1. Inventario de endpoints

Método: script de lectura que parseó los 101 controllers de `backend/src/main/java/**/controller` y cruzó con `@PreAuthorize` de método, de clase y de use case (516 ocurrencias de `@PreAuthorize` en el backend). 471 endpoints mapeados en develop.

### 1.1 Reglas globales (`config/SecurityConfig.java`, develop)

| Regla | Efecto |
|---|---|
| `/auth/**` permitAll | login, register, google, refresh, logout, forgot/verify/reset (todos con rate limit) |
| POST `/prospects` permitAll | alta pública de prospecto (ver M1) |
| GET `/institutions`, `/public/modules`, `/verify-email`, `/public/certificates/*` permitAll | catálogo de institutos, módulos, verificación de mail y de certificado (verificación con rate limit propio y `no-store`) |
| POST `/payments/mp-webhook` permitAll | firmado por HMAC; sin secreto se rechaza salvo perfil `local` (`MpWebhookSignatureVerifier`) |
| `/platform/**` hasRole PLATFORM_ADMIN | única superficie del admin de plataforma |
| `/me`, `/me/modules` authenticated | |
| resto | autenticado y **no** PLATFORM_ADMIN |

Actuator: cadena propia (`ActuatorSecurityConfig.java:47-60`), `health` público, el resto con basic auth y credencial de entorno; sin variables no existe usuario. Swagger y api-docs deshabilitados (`application.properties` springdoc.*=false). Exposición limitada a `health,info,metrics,prometheus`.

### 1.2 Endpoints sin `@PreAuthorize` visible en el controller

Resultado del cruce (develop): ninguno queda realmente sin autorización explícita salvo los esperados.

| Grupo | Rutas | Cómo se protege |
|---|---|---|
| Públicos (permitAll) | `/auth/*`, `POST /prospects`, `GET /institutions`, `/public/modules`, `/verify-email`, `/public/certificates/{code}`, `/payments/mp-webhook` | rate limit / firma / token |
| `/me/**` (alumno) unas 60 rutas | `MeAcademicRecordController`, `MeEnrollmentController`, `MeInvoiceController`, `MeCertificateController`, etc. | no tienen rol, dependen de `CurrentStudentService.resolveCurrentStudent()` (devuelve 404 si la persona no tiene `Student`) y de chequeo de propiedad en el use case, ver 1.3 |
| Staff billing sin anotación en controller | `CurrentAccountAllocationController:21`, `AnnualUpfrontQuoteController:25`, `AnnualUpfrontRequestViewController:41,46,51`, `CreditNoteController:45`, `InvoiceCancellationController:34,40` | `@PreAuthorize` en el use case (ej. `AllocateAccountCreditService:36`, `QuoteAnnualUpfrontService:25`) |
| `AnnualUpfrontTermsController` (develop) | GET current/versions, POST versions | `@PreAuthorize` en el service (`PublishAnnualUpfrontTermsService:17` DIRECTOR, `ViewAnnualUpfrontTermsService:19` ALUMNO/ADMIN/DIRECTOR) |
| Catálogo académico GET | `/courses`, `/programs`, `/subjects`, `/terms`, `/holidays`, `/course-sections/{id}`, `/program-sections/{id}/instructors`, pricing, etc. | cualquier usuario autenticado no PLATFORM_ADMIN. Es por diseño (el alumno navega el catálogo). Ver B3 |
| `/payment-config`, `/payment-config/qr-image` GET | | cualquier autenticado; expone alias, CBU y titular (los datos que el alumno necesita para transferir). Ver B3 |

Lo que **no** encontré: ningún POST/PUT/DELETE de mutación sin rol en controller o use case.

### 1.3 IDOR (ids de path/body sin pertenencia)

Verificados como **correctos** (con evidencia):

| Caso | Evidencia |
|---|---|
| Alumno lee asistencia/notas/inscripción de otro | `AcademicRecordEnrollmentOwnership` → `SectionEnrollmentFinder.requireProgramEnrollmentOf` lanza `SectionEnrollmentNotFoundException` (404) si el dueño no coincide (`enrollment/api/SectionEnrollmentFinder.java:72-85`) |
| Alumno adjunta comprobante a asistencia ajena | `StudentAttendanceReader.requireAttendanceOwnedBy` → 404 (`attendance/api/StudentAttendanceReader.java:33-41`) |
| Alumno paga/sube comprobante de factura ajena | `CreateMpPreferenceService:66` y `PaymentReceiptPersister.validateOwnership` → `InvoiceNotFoundException` (404) |
| Comprobante con `invoiceIds` ajenos | `SelectedInvoicesBelongToAccountPolicy` en `SubmitBankTransferReceiptOperation` |
| Alumno elige plan de pago de inscripción ajena | `PaymentPlanSelectionGuard.validateOwnershipIfStudent` (ver B1: devuelve 403) |
| Retiro/cambio de comisión, mesas, certificados, solicitud de egreso, documentos | `requireOwner(...)` en `MeEnrollmentController`, `MeExamBoardRegistrationController`, `MeCertificateController`, `ProgramEnrollmentApplicationController` |
| Sesiones propias | `RevokeSessionByIdService:21-24` filtra por persona |
| Docente carga/lee asistencia, roster, grilla de notas, anuncios de comisión ajena | `AttendanceSectionAccess.requireOwn*Section`, `SectionTeachingFinder.teaches`, `SectionMembership` |
| Docente ve mesas ajenas | `ExamBoardController`: `requireTribunalMemberIfTeacher` y `listForTribunalMember` (develop) |
| Docente ve asignaciones de otro staff | `StaffAssignmentLister.list` → `StaffRecordAccessChecker.requireCanView` (propio o jerarquía de visibilidad) |
| Staff de otro instituto | no aplica: la venta es infra separada por instituto, un solo tenant por despliegue |

### 1.4 Hallazgo de IDOR (ver A1)

La carga de notas por mesa de examen no ata la mesa a la inscripción.

## 2. Roles

Roles reales en código: `ALUMNO`, `DOCENTE`, `PRECEPTOR`, `ADMINISTRATIVO`, `DIRECTOR`, `PLATFORM_ADMIN` (`StaffRoleAssignmentPolicy.STAFF_ROLES` = DOCENTE, PRECEPTOR, ADMINISTRATIVO).

### 2.1 Matriz rol x recurso (según los `@PreAuthorize` reales)

| Recurso | ALUMNO | DOCENTE | PRECEPTOR | ADMINISTRATIVO | DIRECTOR |
|---|---|---|---|---|---|
| Propio (`/me/**`) | todo | `/me/teaching-sections`, `/me/section-evaluation-configs`, `/me/attendance-change-requests` | solo perfil | solo perfil | solo perfil |
| Catálogo (GET) | lee | lee | lee | lee | lee |
| ABM carreras/cursos/materias/feriados | no | no | no | **sí** | aprueba materias/ciclos |
| Ciclos y comisiones (alta, instructores, aulas) | no | no | **sí** | **sí** | aprueba/rechaza |
| Períodos (`/terms`) | no | no | sí | sí | sí |
| Padrón alumnos (lista, ficha, documentos) | no | no | sí | sí | sí |
| Alta de prospecto, inscripciones, bajas de comisión | no | no | sí | sí | lee |
| Baja de alumno (`/students/{id}/withdraw`) | no | no | no | sí | sí |
| Reset de clave de alumno | no | no | sí | sí | no |
| Gestión de staff (alta/edición/baja/reset) | no | no | no | DOCENTE, PRECEPTOR | ADMINISTRATIVO (+ visibilidad de todos) |
| Asistencia: cargar | no | sí (su comisión) | no | no | no |
| Asistencia: ver historial, reportes, export | no | sí (su comisión) | sí | sí | sí |
| Asistencia: aprobar/rechazar justificación y cambios | no | pide cambio | sí | sí | no |
| Notas: cargar | no | sí (su comisión o tribunal) | no | no | no |
| Notas: leer por inscripción | propias | grilla propia | sí | sí | sí |
| Corregir nota publicada y ver auditoría | no | no | no | no | **solo DIRECTOR** (`GradeCorrectionController:38,45`) |
| Facturación: cobros, comprobantes, notas de crédito, anulaciones | paga lo suyo | no | no | sí | sí |
| Facturación: config, precios, descuentos, reversos, refunds finales | no | no | no | parte | DIRECTOR en: payment-config, billing-periods, late-payment, plan options, promociones, reversión de aprobación, ejecución de corridas, aprobar autorizaciones |
| Módulos / features / provisión | no | no | no | no | no (solo PLATFORM_ADMIN) |

### 2.2 Contraste con docs y memoria

- "Solo el director corrige notas publicadas" (memoria `project_correccion_notas_publicadas`): **coincide** con el código.
- "Prender/apagar módulos lo hace el dueño, no el director" (`project_modulos_solo_platform_admin`): **coincide**, `/platform/**` hasRole PLATFORM_ADMIN y PLATFORM_ADMIN no accede al resto.
- "Docente solo ve sus mesas" (`project_reglas_negocio_asistencia_mesas`): **coincide en develop** (`ExamBoardController`), **no** en el checkout local viejo donde cualquier DOCENTE listaba todas las mesas.
- Jerarquía de staff (ADMINISTRATIVO crea DOCENTE/PRECEPTOR; DIRECTOR crea ADMINISTRATIVO): aplicada en `StaffRoleAssignmentPolicy.requireCanAssign` para alta, edición, baja, reactivación y reset. No encontré escalada de privilegios: reset/baja de un DIRECTOR devuelve `PersonNotFound` porque `resolveStaffRole` no lo incluye.
- Desvío a revisar con el equipo: ADMINISTRATIVO puede alta/edición de carreras, cursos y materias; el flujo de aprobación de materias es del DIRECTOR (`SubjectController:55`), pero carreras/cursos/planes no pasan por aprobación. Es una decisión de producto, no un bug.
- Multi-rol: `resolveStaffRole` toma `findFirst` sobre un Set de roles (`StaffRoleAssignmentPolicy.resolveStaffRole`); si una persona tuviera dos roles de staff el resultado sería no determinista. Hoy el alta crea un solo rol de staff; hallazgo informativo (B7).
- `attendance`: `resolveInstructorIdIfTeacher()` (`AttendanceController`) restringe al docente aunque tenga además rol de preceptor: falla del lado seguro.

### 2.3 Módulos apagados (feature flags)

- `@RequiresModule` se aplica con `RequiresModuleInterceptor` registrado en `ModuleGuardWebConfiguration:addInterceptors` (sin patrón, o sea todas las rutas MVC) y devuelve 404 (`NoResourceFoundException`) si el modo no alcanza.
- Hoy el único módulo guardado es `BILLING` (`ModuleGuard.permits` lanza `UnknownGuardedModuleException` para otro). Verifiqué que todos los controllers bajo `billing/**` llevan `@RequiresModule` (script: lista de excepciones vacía).
- `EnrollmentFeeController` (matrícula/arancel de inscripción, paquete `enrollment`) **no** lleva `@RequiresModule`; sus endpoints de exención y estado quedan accesibles con facturación apagada. Probablemente intencional (la matrícula existe sin motor) pero confirmarlo (B6).
- Los services con `@RequiresModule` fuera de controllers se saltean (devuelven `null`) vía `ModuleGuardAspect`: ojo si algún caller espera valor no nulo.

## 3. Errores y respuestas

`shared/exception/GlobalExceptionHandler.java` (develop) + `server.error.include-stacktrace|message|binding-errors=never`.

| Estado | Qué devuelve | Evaluación |
|---|---|---|
| 400 validación | `{code:"VALIDATION_FAILED"}` sin campos, sin mensaje | bien: no filtra nombres de campos ni valores |
| 400 JSON roto / tipo de parámetro | códigos genéricos | bien |
| 401 | `UNAUTHENTICATED` o `TOKEN_EXPIRED` (distingue token vencido/rechazado) | aceptable |
| 403 | `FORBIDDEN` o código de la excepción (ver abajo) | ver B1 |
| 404 | **sin cuerpo** salvo excepciones que reportan código | bien; no filtra tipo de entidad |
| 409 | código + `violations[]` (códigos de políticas) | contrato intencional |
| 500 | `INTERNAL_ERROR` + `requestId`; stacktrace solo al log | bien |
| `DataIntegrityViolationException` | 409 `DATA_INTEGRITY_VIOLATION` sin SQL | bien para SQL, pero ver M1 |

- El campo `code` se deriva del nombre de clase de la excepción (`ErrorCodeResponse.codeOf`, líneas 39-48): no hay nombres de tablas ni SQL, pero sí nombres internos de clases convertidos a mayúsculas (ej. `NOT_OWN_ENROLLMENT`). Informativo, es parte del contrato del front.
- Login: `InvalidCredentialsException` único para usuario inexistente, bloqueado, inactivo, sin password o clave errónea; en develop se ejecuta un `matches` contra un hash ficticio (`DummyPasswordHash`, `LoginService:55,64`), por lo que el timing está parejo. El identificador acepta username, email o DNI.
- Forgot-password: responde 202 exista o no el mail; `verify-reset-code` y `reset-password` responden el mismo error para mail inexistente, código errado o vencido.
- Registro público: `UsernameAlreadyExistsException` (409) revela si un username existe. Es difícil de evitar en un registro con username; mitigado por el rate limit de 20 por minuto por IP (B4 sobre la IP).
- Logs: se registran personId/tokenId/IP en eventos de refresh; los mails simulados enmascaran la dirección (`MaskedEmailAddress`); no vi códigos de reset, contraseñas ni tokens en `log.*`.

## 4. Autenticación y sesión

| Tema | Estado | Evidencia |
|---|---|---|
| Firma JWT | HS256, clave derivada con SHA-256 del secreto; secreto obligatorio y mínimo 32 caracteres (develop) | `JwtService.deriveSigningKey`, `JwtSecretPolicy:9-13`; sin default en `application.properties:31` |
| Claims | `sub`, `roles`, `iat`, `exp` 15 min; en develop `iss` y `jti` | `application.properties:32-33` |
| Revocación del access | **no hay**: el filtro solo verifica firma y expiración y toma los roles del token | `AccessTokenVerifier.verify`, `JwtAuthenticationFilter:36-48` (M2) |
| Refresh | 7 días, hash SHA-256 en base, rotación atómica (`revokeIfActive`), exige persona ACTIVE; en develop reuso revoca todas las sesiones y hay ventana de gracia | `RefreshTokenService`, `RefreshTokenRotator:73-80` |
| Cambio/reset de clave | revoca todas las sesiones | `ResetPasswordService`, `WithdrawStaffService` |
| Almacenamiento en el front | access en memoria; **refresh token en `localStorage`** | `frontend/src/context/AuthContext.jsx:18,25,45,64,80,95,108,127`, `api/client.js:125,136` (M3) |
| CORS | lista de orígenes por variable, `allowCredentials=true`, métodos y cabeceras acotados; default `http://localhost:5173` | `SecurityConfig:65-77` |
| CSRF | deshabilitado: válido porque la auth es Bearer en cabecera, sin cookies de sesión | `SecurityConfig:81` |
| Cabeceras (develop) | HSTS 1 año, nosniff, X-Frame-Options DENY, Referrer-Policy no-referrer, CSP `default-src 'none'; frame-ancestors 'none'`, Permissions-Policy, filtro `no-store` | `SecurityConfig:86-94,111` |
| CSP del front | `frontend/csp.js` y test `csp.test.js` (develop); el index del checkout viejo no la tenía | develop |
| Rate limit | login 10/min, forgot 5/min, register 20/min, refresh 30/min, reset 10/min, prospects 10/min por IP, 600 lecturas y 120 escrituras por minuto por usuario | `application.properties`, `RequestRateLimitFilter` |
| Lockout | 5 intentos fallidos, 15 minutos | `LoginService` |
| Subida de archivos | solo PDF/JPG/PNG por Content-Type declarado **más** verificación de firma del contenido; nombre generado `carpeta_UUID.ext` bajo `students/{id}/`; tamaño máx 5MB por archivo, 10MB por request; el adjunto de justificación se valida con regex `students/\d+/[A-Za-z0-9_-]+\.(pdf|jpg|png)` (sin traversal) | `FileStorageService.store`, `UploadedFileSignature`, `JustificarAsistenciaRequest` |
| Descarga de archivos | solo bajo rol: comprobantes (`/bank-transfer-receipts/{id}/file`, ADMIN/DIRECTOR), justificaciones (PRECEPTOR/ADMIN). Documentos de alumno: solo metadatos, sin descarga | `BankTransferReceiptController:61`, `AttendanceJustificationController:38` |
| Webhook MP | HMAC-SHA256 con `MessageDigest.isEqual`; en develop frescura de firma y dedup por request-id (SEC-3) | `MpWebhookSignatureVerifier` |
| SQL | JPQL y native con parámetros nombrados; sin concatenación de entrada de usuario en los `@Query` revisados; SEC-4 escapó los `LIKE` | grep de `@Query` |
| Deserialización | Jackson sin default typing; `sectionOverrides` se parsea a `Map<Long,Long>` tipado | `MeEnrollmentController.deserializarOverrides` |
| Secretos en repo | `application.properties` sin secretos (todo por `${ENV}`); `.github` trae gitleaks y dependency-check nocturno (SEC-6) | `.github/workflows/security-nightly.yml` |
| Dependencias | Spring Boot 4.1.2, jjwt 0.12.6, google-api-client 2.9.2, React 19.1, Vite 7; Dependabot configurado. No auditado contra CVE (sin red) | `backend/pom.xml`, `frontend/package.json` |

## 5. Auditoría

- Existe auditoría de dominio solo en: correcciones de nota publicada (`GradeItemAudit`, `ListGradeItemAuditService`), versiones de configuración y precios de facturación con autor, términos de pago anual (`AuditedAnnualUpfrontTermsResponse`), `PlatformProvisioningLog`, `LoginAttempt` y `ContactChangeLog`.
- **Sin registro persistente** (solo `log.info`, que se pierde con la rotación de logs): alta, edición, baja y reactivación de staff (`WithdrawStaffService`, `ReactivateStaffService`), reset de clave de alumno o staff (`ResetStaffPasswordService`, `ResetStudentPasswordService`), baja de alumno, cambio de justificaciones y asistencia aprobadas, inscripciones y bajas manuales, carga inicial de notas (la auditoría arranca en la corrección), aprobación de comprobantes (cubierta por el pago, no por un audit genérico), cambios de rol. No hay una tabla `audit_log` general ni quién-cuándo-qué-antes/después uniforme (B8).

## Hallazgos

### A1 [ALTA] Carga de notas por mesa: la mesa no se ata a la inscripción ni a la materia

- **Dónde:** `evaluation/specialist/GradeItemRecorder.java:88-103` y `152-167` (carga), `218-235` (`validateGradeSource`), `254` (`applyData`).
- **Qué pasa:** `POST /section-enrollments/{id}/grade-items` y `/course-section-enrollments/{id}/grade-items` (DOCENTE). Si el body trae `examBoardId`, el único chequeo es que la mesa esté `SCHEDULED` y que el docente figure en su tribunal (`existsByExamBoardIdAndInstructorId`). No se verifica que la mesa sea de la misma materia/comisión que la inscripción, ni que esa inscripción esté inscripta en la mesa, ni se limita el `type` a `FINAL`.
- **Escenario:** un docente que integra el tribunal de una mesa programada de la materia X puede mandar `examBoardId` de esa mesa con el `{id}` de la inscripción de **cualquier** alumno de **cualquier** comisión, con cualquier tipo (`EXAM`, `TP`, `FINAL`), y fijar la nota; `applyProgramEnrollmentCondition` recalcula condición y puede disparar `requestGraduationIfEligible`. Los ids son secuenciales.
- **Verificación pendiente:** leí el recorder; no confirmé si `ExamBoardRegistration` o un listener lo bloquea más adelante (no lo vi). Escribirlo como test negativo lo confirma o descarta.
- **Arreglo:** si hay `examBoardId`: exigir `examBoard.subject == enrollment.subject` y registro de la inscripción en esa mesa (`ExamBoardRegistration`), forzar `type == FINAL`, responder 404 en vez de `NotOwnSectionException` (403) para no enumerar. Test de integración con docente tribunal contra inscripción de otra materia.

### M1 [MEDIA] `POST /prospects` público: enumeración de mails, mails a terceros y alta masiva

- **Dónde:** `SecurityConfig` (`permitAll`), `enrollment/service/ProspectService.java:72-77` (`createProspect` envía mail de verificación), `identity/api/BasePersonCreator.createBasePerson`, `GlobalExceptionHandler:170-176`.
- **Escenario:** sin autenticación, `{email: victima@x.com}`: si el mail ya existe, la unicidad (`uk_person_email_normalized`, migración V79) hace fallar el insert y la respuesta es 409 `DATA_INTEGRITY_VIOLATION`; si no existe, 201 con `studentId`, `personId`, y se envía un mail de verificación a esa dirección. Sirve para (a) comprobar si un mail está registrado, (b) hacer que la app mande mails a direcciones arbitrarias, (c) crear personas basura. Límite: 10 por minuto por IP (ver M4 sobre cómo se calcula la IP). No ejecutado.
- **Arreglo:** respuesta uniforme (202 sin cuerpo) exista o no el mail; mail de verificación sin revelar si ya había cuenta; límite adicional por dirección de mail y por institución; captcha o verificación previa antes de crear la `Person` (crear al confirmar el mail).

### M2 [MEDIA] El access token no se revalida: bajas y cambios de rol demoran hasta 15 minutos

- **Dónde:** `identity/api/AccessTokenVerifier.java:verify`, `config/JwtAuthenticationFilter.java:36-48`.
- **Escenario:** se da de baja a un administrativo (`WithdrawStaffService` pone INACTIVE y revoca refresh), pero su access token sigue válido hasta 15 minutos con todos sus roles; igual si se le quita un rol. Con tokens robados el margen se mantiene.
- **Arreglo:** mantener 15 min si es la decisión; o agregar `tokenVersion` en `Person` incrementado en baja/cambio de rol/reset y chequeado en el filtro con una caché corta; para acciones sensibles (billing, bajas) revalidar estado.

### M3 [MEDIA] Refresh token de 7 días en `localStorage`

- **Dónde:** `frontend/src/context/AuthContext.jsx:18,25,45,64,80,95,108,127`, `frontend/src/api/client.js:125,136`.
- **Escenario:** cualquier XSS (dependencia comprometida, contenido inyectado) lee `localStorage.refreshToken` y obtiene sesión persistente de 7 días. Mitigantes: no hay `dangerouslySetInnerHTML`/`innerHTML` en `src` (grep), y develop agrega CSP.
- **Arreglo:** refresh en cookie `HttpOnly; Secure; SameSite=Strict; Path=/auth`, y `/auth/refresh` leyendo la cookie; CORS ya tiene `allowCredentials`. Esto reintroduce CSRF en `/auth/refresh` y `/auth/logout`: exigir cabecera personalizada. Ligado a la decisión de proxy mismo origen del análisis de PWA/proxy.

### M4 [MEDIA, operativa] Rate limit y lockout dependen de `request.getRemoteAddr()`

- **Dónde:** `identity/controller/AuthController.java:74,83,93,103` y `RequestRateLimitFilter.decide` (`request.getRemoteAddr()`), `application.properties:111-115` (`forward-headers-strategy` default `none`, `internal-proxies` solo loopback).
- **Escenario:** detrás de un reverse proxy no loopback todos los usuarios comparten IP, así que 10 logins por minuto en total para todo el instituto (autoDoS) o, si se afloja `TRUSTED_PROXIES_REGEX` de más, `X-Forwarded-For` se vuelve falsificable y el límite se evade. No ejecutado.
- **Arreglo:** documentar y testear la configuración de despliegue (proxy de confianza explícito); sumar límite por identificador (username/mail) además de por IP.

### M5 [MEDIA-BAJA] Código de recuperación de 6 dígitos: superficie de fuerza bruta distribuida

- **Dónde:** `PasswordResetCodeIssuer.generateResetCode`, `VerifyResetCodeService:46,61-63`; `AuthController.verifyResetCode` comparte el balde `forgot-password` (5/min por IP).
- **Escenario:** 5 intentos por código, el atacante pide otro código y reintenta; la ventana de 15 min y 1.000.000 posibilidades hacen caro el ataque desde una sola IP (decenas de intentos por hora) pero escala linealmente con IPs. La comparación del hash usa `String.equals` (no constante, riesgo teórico). Tras acertar, el token de intercambio dura 5 min.
- **Arreglo:** contador de intentos fallidos por **cuenta** a lo largo de varios códigos (bloqueo temporal tras N), invalidar códigos previos al emitir uno nuevo, comparación con `MessageDigest.isEqual`.

### Bajas / informativas

- **B1** 403 vs 404 distinguen existencia: `NotOwnEnrollmentException` (`PaymentPlanSelectionGuard:32-37`, 403), `NotOwnSectionException` (docente), `NotSectionInstructorException`, `OwnAuthorizationRequestDecisionException`. El resto del sistema responde 404 uniforme. Unificar a 404.
- **B2** Un token de acceso con rol `ALUMNO` y persona no-alumno no existe; `resolveCurrentStudent()` en `/me/**` devuelve 404, no 403: correcto y sin fuga.
- **B3** Catálogo y `/payment-config` (alias, CBU, titular) accesibles a cualquier autenticado, incluido DOCENTE. Aceptable (info del instituto); decidir si el docente debe verlo. `/program-sections/{id}/instructors` expone nombres de docentes a alumnos.
- **B4** Registro público muestra `UsernameAlreadyExists` (409): enumeración de usernames; acotado por rate limit.
- **B5** Lockout por cuenta: 5 intentos con DNI/mail/username de la víctima la bloquean 15 min; un atacante que conozca DNIs puede mantener cuentas bloqueadas (DoS dirigido). Compensar con desbloqueo por mail o límite por IP+cuenta.
- **B6** `EnrollmentFeeController` sin `@RequiresModule`: confirmar que debe funcionar con facturación apagada.
- **B7** `resolveStaffRole` con `findFirst` sobre Set: no determinista si hubiera roles de staff múltiples; hoy no se generan.
- **B8** Falta un audit log uniforme para acciones sensibles (sección 5).
- **B9** JWT: HS256 con un solo secreto compartido sin `kid`/rotación; la rotación implicaría cortar todas las sesiones. Y `ReactivateStaffService` ya no usa `ResponseStatusException` con mensaje en develop (bien).
- Cierre de superficie en el checkout local viejo (no en develop): CSP del front ausente, `JwtSecretPolicy` ausente, timing de login desparejo, reuso de refresh sin revocación en cadena, webhook MP sin frescura. Ya resueltos en develop (SEC-1/2/3/4/6).

## Backlog priorizado (endpoints primero, paquetes ≤100k tokens)

| # | Paquete | Alcance | Severidad | Estimado |
|---|---|---|---|---|
| P1 | **Mesa ↔ inscripción en la carga de notas** | `GradeItemRecorder` (ambos métodos): validar materia/comisión de la mesa, registro de la inscripción en la mesa, forzar `FINAL`, 404 uniforme; tests de integración negativos (docente tribunal vs inscripción ajena, vs otra materia, tipo EXAM) | Alta | ≤60k |
| P2 | **`POST /prospects` público** | respuesta uniforme 202, no revelar duplicado, límite por mail, diferir creación de `Person` hasta verificar mail; tests de enumeración | Media | ≤60k |
| P3 | **403 → 404 uniforme en excepciones de pertenencia** | `NotOwnEnrollment`, `NotOwnSection`, `NotSectionInstructor`, `OwnAuthorizationRequestDecision`; barrer endpoints con test parametrizado por rol (alumno A contra recurso de alumno B, docente A contra comisión de B) | Baja | ≤40k |
| P4 | **Revalidación del access token y recuperación** | `tokenVersion`/estado en filtro con caché corta; contador de fallos por cuenta en reset de clave; `MessageDigest.isEqual`; mail de desbloqueo | Media | ≤80k |
| P5 | **Refresh en cookie HttpOnly** | cambios en `AuthController`, CORS y front (`AuthContext`, `client.js`), contramedida CSRF; depende de la decisión de mismo origen/proxy | Media | ≤100k, partir en back y front |
| P6 | **Despliegue: IP real y límites** | documentar y testear `FORWARD_HEADERS_STRATEGY`/`TRUSTED_PROXIES_REGEX`; límite por identificador; test de perfil de producción (ya hay uno en SEC-6, extender) | Media | ≤40k |
| P7 | **Audit log uniforme** | tabla `audit_log` (actor, acción, entidad, antes/después, request id), aspecto sobre use cases sensibles: staff, resets, bajas, justificaciones, inscripciones manuales, notas iniciales | Baja (cumplimiento) | ≤100k, por etapas |
| P8 | **Matriz de roles como test** | test que recorre todos los endpoints de `RequestMappingHandlerMapping` y exige que el rol permitido coincida con una tabla versionada (`docs/context`), para que un endpoint nuevo sin autorización falle en CI | Preventiva | ≤60k |
| P9 | **Decisiones de producto** | B3 (docente y datos bancarios, nombres de docentes para alumnos), B6 (matrícula con facturación apagada), ADMINISTRATIVO y ABM de carreras sin aprobación del DIRECTOR | Informativa | sin código |

## Límites de esta revisión

- Solo lectura estática; no se ejecutó la app, ni tests, ni escaneos de dependencias (sin red). El estado de CVE de librerías no se evaluó, solo las versiones.
- Los 471 endpoints se cruzaron con un script; los casos "sin `@PreAuthorize` visible" se revisaron uno a uno hasta su use case, pero los `/me/**` (unas 60 rutas) se verificaron por muestreo representativo (académico, inscripciones, facturación, certificados, exámenes, notificaciones, sesiones), no uno por uno.
- No se revisó el contenido de cada migración Flyway ni los roles de la base ni el despliegue real (proxy, TLS, permisos del directorio `uploads`).
- No leí las especificaciones de Obsidian punto por punto; la comparación con docs usó `docs/context`, `CLAUDE.md` y la memoria del proyecto.
