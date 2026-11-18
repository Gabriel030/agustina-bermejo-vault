---
proyecto: agustina-bermejo-app
tipo: spec de implementación (ejecutable por un agente)
alcance: Épica 23 (certificado de alumno regular) + Épica 21 (certificados de egreso con QR)
estado: redactada 5-nov-2026 contra `origin/develop` (última migración V179); no implementada
---

# 23-21 Certificados — spec de implementación

Complementa (no reemplaza) [[Plan de implementación - Certificado de alumno regular]] y [[Plan de implementación - Certificados de egreso]]: esos planes tienen el detalle funcional y las decisiones; **este documento fija el orden, los esqueletos y las trampas**. Si algo contradice a un plan de fase, gana este documento (ya incorpora D-L1-08 del 4-nov).

Reglas que valen en todos los paquetes: identificadores y nombres de tests en inglés; textos al usuario en castellano; **cero comentarios y cero javadoc**; ADR 0002 (`docs/context/modules.md`); coordinador → caso de uso (`@UseCase`, **sin `@Transactional`**, R10) → especialista (el `@Transactional` va acá) → herramienta; `Clock` inyectado, nunca `LocalDateTime.now()`; rama `feat/<paquete>` desde `origin/develop` recién fetcheado; PR con `--base develop`; CI local completo antes de abrir el PR; aprobación explícita antes de cada commit y push.

## 0. Estado real del código (verificado 5-nov, citas archivo:línea)

| Hecho | Evidencia |
|---|---|
| `CertificateService` emite la constancia de regular **sin mirar asistencia**: solo exige inscripción `ENROLLED` (l.67), `hasActiveEnrollment` (l.71, existe alguna cursada `ENROLLED/IN_PROGRESS/REGULAR`, `ProgramProgressReader.java:91-95`) y `invoiceQueryService.hasOverdueDebt` (l.75) y matrícula (l.66). El PDF es texto plano sin código, QR ni vencimiento (l.120-161) y no se guarda | `backend/src/main/java/com/red_escuela/backend/graduation/service/CertificateService.java` |
| El único endpoint es `GET /me/program-enrollments/{id}/certificates/{regular,approved-subjects}`; genera al vuelo y registra `CertificateIssuance` | `graduation/controller/MeCertificateController.java:32-42`; matriz `authorization-matrix.csv:204-205` |
| `CertificateIssuance` es solo un registro (tipo, inscripción, fecha, persona); `CertificateType` = `REGULAR_STUDENT`, `APPROVED_SUBJECTS` | `graduation/entity/CertificateIssuance.java`, `CertificateType.java` |
| La asistencia ya sabe calcular "libre" por cursada: `AttendanceRiskReader.readProgramEnrollmentRisk(sectionEnrollmentId)` / `readCourseEnrollmentRisk(...)` devuelven `AttendanceRiskView(calculable, libre, absencePercent, maxAbsencePercent)`. **El parámetro se llama `enrollmentId` pero es el id de la inscripción a la cursada (`SubjectSectionEnrollment` / `CourseSubjectSectionEnrollment`), no de `ProgramEnrollment`** | `attendance/api/AttendanceRiskReader.java:27-40,60-70` |
| Comisión sin `maxAbsenceRate` → `calculable=false, libre=false` (no se controla asistencia) | `AttendanceRiskReader.java:76-78` |
| `SubjectSectionEnrollmentRepository.findByProgramEnrollmentId` y `existsByProgramEnrollmentIdAndStatusIn` existen; **no hay** `findByProgramEnrollmentIdAndStatusIn` | `enrollment/repository/SubjectSectionEnrollmentRepository.java:17,71` |
| Modo de facturación: `BillingModeGate.currentMode()` → `BillingMode {OFF, MIRROR, FULL}`. `GraduationDebtGate.mustCheckDebt()` usa `allows(MIRROR)` (**verdadero en MIRROR y FULL**) | `platform/api/BillingModeGate.java`, `graduation/service/GraduationDebtGate.java:16-18` |
| **No existe** `GraduationDebtQuery` (Épica 19 C3b1) ni `AttendanceStandingFinder`. `billing.api` no tiene consulta de deuda vencida por alumno (`EnrollmentDebtGuard.verifyNoOutstandingDebt` lanza, no devuelve boolean). `hasOverdueDebt(Long studentId)` vive en `billing.service.InvoiceQueryService:159` | `billing/api/*`, `billing/service/InvoiceQueryService.java:159` |
| `FileStorageService.store(studentId, carpeta, MultipartFile)` solo acepta imágenes/tipos de `ALLOWED_CONTENT_TYPES`: **no sirve para guardar PDFs generados** | `shared/storage/FileStorageService.java:26-33` |
| PDFBox está en el `pom.xml` (l.173); ZXing/QR no | `backend/pom.xml:173` |
| Código de error = nombre de la excepción sin `Exception`, en `UPPER_SNAKE` (`NotRegularException` → `NOT_REGULAR`). `ErrorCodeResponse` **no admite campos extra** (solo `code, retryable, requestId, violations`) | `shared/exception/ErrorCodeResponse.java:40-48` |
| Base de las excepciones: `BadRequestException`→400, `ConflictException`→409, `NotFoundException`→404, `ForbiddenException`→403 | `shared/exception/` |
| Última migración en `origin/develop`: `V179__section_shift_and_code.sql` | `git ls-tree origin/develop backend/src/main/resources/db/migration/` |
| Facturación pausada (memoria `project_ci_sin_minutos_actions`, `project_definicion_alumno_regular`): el modo real hoy es `OFF` | memoria |

## 1. Decisiones de esta spec (aplican D-L1-08 y el pedido de Gabriel)

1. **Regular = asistencia al día Y pagos al día** (D-L1-08, 4-nov). **La asistencia se aplica ya** (Paquete P1). **Los pagos** tienen dos ramas que se implementan ambas ahora y quedan inertes hasta que billing vuelva: `FULL` → automático (deuda vencida + matrícula); `OFF` y `MIRROR` → casilla manual "al día verificado fuera del sistema" con evidencia. El "gancho" es el puerto `OverdueDebtProbe` (P3): hoy lo implementa un adaptador sobre `InvoiceQueryService`; cuando llegue `GraduationDebtQuery` (Épica 19 C3b1) se reemplaza **un solo adaptador**.
2. El módulo es `graduation`; el motor compartido (código, QR, almacén de PDF, render) vive en `graduation.certificate.engine` (P2) y lo usan ambas épicas. **P2 va primero** (recomendación a la pregunta 14 del plan 23).
3. Orden de migraciones: P2 = V180, P3 = V181, P4 = ninguna, P6 = V182, P7 = V183, P8 = V184, P9 = V185, P10 = V186. **Antes de crear cada una** correr `git fetch && git ls-tree --name-only origin/develop backend/src/main/resources/db/migration/ | sort -V | tail -3` y también `origin/master`; si hay números más altos, renumerar (Flyway exige crecientes al mergear).

## 2. Mapa de paquetes (≤100k tokens cada uno)

| Paquete | Contenido | ~tokens | Depende de | Migración |
|---|---|---|---|---|
| **P1** | Regla de regularidad por asistencia (`RegularityEvaluator`) + endpoint `eligibility` | 55k | — | — |
| **P2** | Motor: `CertificateCode`, QR, almacén de PDF, render integrado + emisión de egreso (21.1) | 100k | 21.7 opcional (carga horaria) | V180 |
| **P3** | Constancia de regular nueva: dominio, gate de al día por modo, emisión por staff, registro de pedidos (23.2) | 100k | P1, P2 | V181 |
| **P4** | Verificación pública `/public/...` + página pública front (21.2 + 21.F1) | 70k | P2 (y P3 para variante regular) | — |
| **P5** | Autoservicio del alumno, descarga, deprecación del endpoint viejo, front alumno (23.4 + 23.F2) | 80k | P3, P4 | — |
| **P6** | Egresados elegibles, vista previa, lote (21.3) | 70k | P2 | V182 (si hay tabla de lote) |
| **P7** | Revocación, reemisión, aviso, "Mis certificados" (21.4 + 21.F3) | 80k | P2, P4 | V183 |
| **P8** | Plantillas, versionado, imágenes, render con marcadores (21.5 + 21.6) | 2 × 100k (dividir) | P2 | V184 |
| **P9** | Excepción por reclamo ante organismo + configuración de vigencia (23.3 + 23.5) | 90k | P3 | V185 |
| **P10** | Front staff de regular (23.F1) y fronts de egreso (21.F2, 21.F4, 21.F5) | 100k c/u | backend de cada uno + **diseño aprobado por `ux-advisor` y mockup Artifact** | — |

Dependencias en paralelo: P1 ∥ P2. Luego P3 → (P4 ∥ P9) → P5. P6/P7/P8 salen de P2 y no bloquean a la Épica 23.

**Alcance de detalle de este documento:** P1 a P5 llevan esqueleto completo (son lo que el pedido nombra: regla de asistencia ahora, gancho de pagos, QR + verificación). P6 a P10 llevan checklist, rutas, tests y trampas; su especificación fina de campos y textos está en el documento de fase citado y **no se duplica acá** (el implementador abre ese documento como complemento obligatorio).

---

# P1 — Regla de regularidad por asistencia (23.1)

## 1. Objetivo y "terminado"
Dado un alumno y una inscripción (carrera o curso) el backend responde `regular` + razones, aplicando la regla de asistencia de D1/D-L1-08; la regla vive **solo** en `RegularityEvaluator`.
Terminado: `GET /regular-certificates/eligibility` devuelve veredicto correcto para los 8 casos de test, `ArchitectureTest` y `ModularityTest` sin violaciones nuevas, `AuthorizationMatrixTest` verde con las filas nuevas.
No cambia `CertificateService` todavía (eso es P3/P5).

## 2. Prerrequisitos
Ninguno. Sin migración. Ramas: `feat/cert-regular-p1-regularity`.

## 3. Checklist de pasos

**3.1** CREAR `backend/src/main/java/com/red_escuela/backend/attendance/api/AttendanceStandingFinder.java`
```java
package com.red_escuela.backend.attendance.api;

import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
@Transactional(readOnly = true)
public class AttendanceStandingFinder {

    private final AttendanceRiskReader attendanceRiskReader;

    public AttendanceStandingFinder(AttendanceRiskReader attendanceRiskReader) {
        this.attendanceRiskReader = attendanceRiskReader;
    }

    public AttendanceStandingView ofProgramSectionEnrollment(Long subjectSectionEnrollmentId) {
        return toView(attendanceRiskReader.readProgramEnrollmentRisk(subjectSectionEnrollmentId));
    }

    public AttendanceStandingView ofCourseSectionEnrollment(Long courseSectionEnrollmentId) {
        return toView(attendanceRiskReader.readCourseEnrollmentRisk(courseSectionEnrollmentId));
    }

    private AttendanceStandingView toView(AttendanceRiskView view) {
        return new AttendanceStandingView(view.calculable(), view.libre());
    }
}
```
**3.2** CREAR `.../attendance/api/AttendanceStandingView.java`: `public record AttendanceStandingView(boolean calculable, boolean free) {}`.

**3.3** CREAR `.../enrollment/api/ActiveSectionEnrollmentFinder.java`
```java
@Component
@Transactional(readOnly = true)
public class ActiveSectionEnrollmentFinder {
    public ActiveSectionEnrollmentFinder(SubjectSectionEnrollmentRepository programRepository,
                                         CourseSubjectSectionEnrollmentRepository courseRepository) {}
    public List<Long> activeProgramSectionEnrollmentIds(Long programEnrollmentId);
    public List<Long> activeCourseSectionEnrollmentIds(Long courseEnrollmentId);
}
```
Estados activos: `List.of(EnrollmentStatus.ENROLLED, EnrollmentStatus.IN_PROGRESS, EnrollmentStatus.REGULAR)` (los mismos de `ProgramProgressReader.java:91-95`).
**3.4** MODIFICAR `enrollment/repository/SubjectSectionEnrollmentRepository.java` (junto a l.71): `List<SubjectSectionEnrollment> findByProgramEnrollmentIdAndStatusIn(Long programEnrollmentId, List<EnrollmentStatus> statuses);`. Para curso: `grep -n "findBy\|existsBy" enrollment/repository/CourseSubjectSectionEnrollmentRepository.java`; si no hay `findByCourseEnrollmentIdAndStatusIn`, agregarlo igual.

**3.5** CREAR `.../enrollment/api/CourseEnrollmentTermFinder.java` + record `CourseEnrollmentTermView(EnrollmentStatus status, java.time.LocalDate termEndDate)`. Discovery obligatoria antes de codificar: `grep -rn "findCourseEnrollmentEndDate\|endDate\|EndDate" backend/src/main/java --include=*.java | grep -i "course"`; `CourseEnrollment` (`enrollment/entity/CourseEnrollment.java:43`) tiene `status` pero no fecha de fin; el fin sale del término de la cursada del curso. Si el fin de término no se puede obtener por `api`, **STOP y preguntar** (pregunta abierta 4).

**3.6** CREAR los tipos del dominio en `backend/src/main/java/com/red_escuela/backend/graduation/certificate/regular/`:
- `entity/RegularityKind.java`: `public enum RegularityKind { PROGRAM, COURSE }`
- `dto/RegularityReason.java`: `public enum RegularityReason { PROGRAM_NOT_ENROLLED, NO_ACTIVE_SECTION, ALL_SECTIONS_FREE, NOT_ENROLLED, COURSE_FINISHED }`
- `dto/RegularityVerdict.java`: `public record RegularityVerdict(RegularityKind kind, boolean regular, List<RegularityReason> reasons, boolean attendanceControlled, java.time.Instant evaluatedAt) {}`
- `dto/RegularityResponse.java`: `public record RegularityResponse(RegularityKind kind, Long enrollmentId, boolean regular, List<RegularityReason> reasons, boolean attendanceControlled, String billingMode) {}`
**3.7** CREAR `service/RegularityRule.java` (interfaz Strategy): `RegularityKind kind(); RegularityVerdict evaluate(Long enrollmentId);`
**3.8** CREAR `service/ProgramRegularityRule.java` (`@Component`): lógica exacta:
```
enrollment = programEnrollmentFinder.requireById(id)
if enrollment.getStatus() != ProgramEnrollmentStatus.ENROLLED -> reasons=[PROGRAM_NOT_ENROLLED]
ids = activeSectionEnrollmentFinder.activeProgramSectionEnrollmentIds(id)
if ids.isEmpty() -> [NO_ACTIVE_SECTION]
views = ids.map(attendanceStandingFinder::ofProgramSectionEnrollment)
attendanceControlled = views.anyMatch(calculable)
regular = views.anyMatch(v -> !v.free())      // D1: una materia libre no quita regularidad si hay otra vigente no libre
if !regular -> [ALL_SECTIONS_FREE]
```
**3.9** CREAR `service/CourseRegularityRule.java`: `status ∈ {ENROLLED, IN_PROGRESS, REGULAR}` si no → `NOT_ENROLLED`; `termEndDate` anterior a `LocalDate.now(clock)` → `COURSE_FINISHED` (el día del fin **sigue siendo regular**); sin cursadas activas → `NO_ACTIVE_SECTION`; todas libres → `ALL_SECTIONS_FREE`.
**3.10** CREAR `service/RegularityEvaluator.java` (`@Service`, **sin `@Transactional`**): `public RegularityVerdict evaluate(RegularityKind kind, Long enrollmentId)`; resuelve la `RegularityRule` por `kind` con un `Map<RegularityKind, RegularityRule>` armado en el constructor desde `List<RegularityRule>`.
**3.11** CREAR `usecase/CheckRegularityUseCase.java` (`RegularityResponse check(RegularityKind kind, Long enrollmentId)`) y `usecase/CheckRegularityService.java` (`@UseCase`; llama `RegularityEvaluator` y `BillingModeGate.currentMode().name()`).
**3.12** CREAR `controller/RegularCertificateController.java`:
```java
@RestController
@RequestMapping("/regular-certificates")
public class RegularCertificateController {
    @GetMapping("/eligibility")
    public RegularityResponse eligibility(@RequestParam RegularityKind kind, @RequestParam Long enrollmentId)
}
```
**3.13** MODIFICAR `backend/src/main/java/com/red_escuela/backend/config/SecurityConfig.java`: agregar el matcher por roles `ADMINISTRATIVO`, `DIRECTOR` para `/regular-certificates/**`, copiando el estilo de las líneas vecinas (`grep -n "hasAnyRole" config/SecurityConfig.java | head`).
**3.14** MODIFICAR `backend/src/test/resources/security/authorization-matrix.csv` (agregar al final, mismo orden de columnas: `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,PLATFORM_ADMIN,ownership,body`):
```
GET,/regular-certificates/eligibility,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,
```
**3.15** Contrato: `contracts/openapi.json` se regenera (ver trampas) y **solo agrega** la ruta.

JSON de respuesta (200):
```json
{ "kind": "PROGRAM", "enrollmentId": 17, "regular": false, "reasons": ["ALL_SECTIONS_FREE"], "attendanceControlled": true, "billingMode": "OFF" }
```
Errores: 400 `VALIDATION_FAILED` (kind inválido); 404 de la inscripción (excepción existente de `ProgramEnrollmentFinder.requireById`).

## 4. Tests (nombres exactos)
Unitarios sin DB, `Clock` fijo, mocks de `AttendanceStandingFinder`/finders — `ProgramRegularityRuleTest`:
- `enrolledProgramWithNonFreeSectionIsRegular`
- `programWithOneFreeAndOneNonFreeSectionIsRegular` (D1)
- `programWithAllSectionsFreeIsNotRegularWithAllSectionsFreeReason`
- `pausedWithdrawnOrCompletedProgramIsNotRegular`
- `programWithoutActiveSectionsIsNotRegular`
- `sectionWithoutAbsenceLimitIsNotControlledAndDoesNotBlock` (calculable=false → `attendanceControlled=false`, `regular=true`)

`CourseRegularityRuleTest`: `courseFinishedYesterdayIsNotRegular`, `courseEndingTodayIsStillRegular`, `waitlistedOrWithdrawnCourseIsNotRegular`, `courseWithAllSectionsFreeIsNotRegular`.
Integración (Testcontainers, patrón de `docs/context/testing.md`): `RegularityIntegrationTest.justifiedAbsencesDoNotMakeSectionFree` (asistencias `JUSTIFIED` no cuentan como falta — `AttendanceStatus.absenceStatuses()`), `RegularityIntegrationTest.absencesAboveLimitMakeSectionFree`.
**Sabotaje obligatorio** (documentar en el PR): (a) invertir el filtro `!v.free()` rompe `programWithAllSectionsFreeIsNotRegular...`; (b) quitar el chequeo de `status` rompe `pausedWithdrawnOrCompletedProgramIsNotRegular`.
`AuthorizationMatrixTest` con la fila nueva (ALUMNO/DOCENTE/PRECEPTOR → 403, anónimo → 401).
ArchUnit: `RegularityEvaluator` no depende de `attendance.service`/`entity` (solo `attendance.api`).

## 5. Comandos
```
cd backend && ./mvnw -q test -Dtest='ProgramRegularityRuleTest,CourseRegularityRuleTest,RegularityIntegrationTest,AuthorizationMatrixTest,ArchitectureTest,ModularityTest'
./mvnw -q test -Dtest=ErrorCatalogTest
```
Después el CI local completo de `docs/context/workflow.md`.

## 6. Archivos que toca
Crea: los de 3.1-3.12. Modifica: `SubjectSectionEnrollmentRepository.java`, repo de curso, `SecurityConfig.java`, `authorization-matrix.csv`, `contracts/openapi.json`.

## 7. Trampas
- `readProgramEnrollmentRisk(Long enrollmentId)` recibe el id de la **cursada** (`SubjectSectionEnrollment`), no de `ProgramEnrollment`. Pasar el id equivocado da `NotFound` o, peor, el de otra cursada.
- La comisión sin `maxAbsenceRate` **no** es libre. No convertir `calculable=false` en "no regular".
- Una `api` nueva debe devolver records, no entidades (R5/R6): ArchUnit lo exige.
- No tocar `ProgramProgressReader.hasActiveEnrollment` (otros lo usan).
- `lateral`: `ProgramProgressReader.java:62` (`esRegular` de "Mis carreras") sigue siendo solo "tiene inscripción activa"; su corrección (etiqueta "No estás cursando", D-L1-08) se hace en P5 usando `RegularityEvaluator`, no copiando la regla.

---

# P2 — Motor de certificados + emisión de egreso (21.1)

## 1. Objetivo y "terminado"
Existe un motor reutilizable (código Crockford 16, QR vectorial, almacén de PDF con hash, render de plantilla integrada) y staff emite/descarga el certificado de egreso de una carrera o curso.
Terminado: `POST /graduation-certificates` crea el certificado `VALID` con PDF guardado cuyo SHA-256 coincide; el QR decodifica a `<base-url>/verificar/<código>`; una segunda emisión del mismo egreso da 409; el nombre cambiado después no altera el PDF.

## 2. Prerrequisitos
Sin P1. Opcional: 21.7 (carga horaria `durationHours` en carrera/curso); si no está mergeada, el campo del snapshot queda `Integer hours = null` y el render lo omite. Migración **V180**.

## 3. Checklist
Paquete base: `backend/src/main/java/com/red_escuela/backend/graduation/certificate/`.

**3.1** MODIFICAR `backend/pom.xml`: dependencia `com.google.zxing:core` (versión estable ≥2 semanas, ver `docs/context/workflow.md` y Q11 de dependencias); luego `./mvnw -P security org.owasp:dependency-check-maven:check`.
**3.2** CREAR `backend/src/main/resources/db/migration/V180__graduation_certificate.sql`:
```sql
CREATE TABLE graduation_certificate (
    id BIGSERIAL PRIMARY KEY,
    version BIGINT NOT NULL DEFAULT 0,
    code VARCHAR(16) NOT NULL,
    kind VARCHAR(20) NOT NULL,
    program_enrollment_id BIGINT REFERENCES program_enrollment(id),
    course_enrollment_id BIGINT REFERENCES course_enrollment(id),
    student_id BIGINT NOT NULL REFERENCES student(id),
    status VARCHAR(20) NOT NULL,
    graduation_date DATE NOT NULL,
    issued_at TIMESTAMP NOT NULL,
    issued_by_id BIGINT NOT NULL REFERENCES person(id),
    snapshot JSONB NOT NULL,
    template_ref VARCHAR(40) NOT NULL,
    pdf_sha256 CHAR(64) NOT NULL,
    pdf_path VARCHAR(300) NOT NULL,
    registry_number VARCHAR(20),
    revoked_at TIMESTAMP,
    revoked_by_id BIGINT REFERENCES person(id),
    revocation_reason VARCHAR(500),
    CONSTRAINT ck_graduation_certificate_one_enrollment
        CHECK ((program_enrollment_id IS NULL) <> (course_enrollment_id IS NULL)),
    CONSTRAINT uq_graduation_certificate_code UNIQUE (code)
);
CREATE UNIQUE INDEX uq_graduation_certificate_program_valid ON graduation_certificate (program_enrollment_id) WHERE status = 'VALID';
CREATE UNIQUE INDEX uq_graduation_certificate_course_valid ON graduation_certificate (course_enrollment_id) WHERE status = 'VALID';
CREATE INDEX ix_graduation_certificate_student ON graduation_certificate (student_id);
```
(Verificar nombres reales de tablas padre con `grep -n "@Table" enrollment/entity/ProgramEnrollment.java enrollment/entity/CourseEnrollment.java identity/entity/Student.java identity/entity/Person.java`.)
**3.3** CREAR `engine/CertificateCode.java` (VO, `record CertificateCode(String value)`): `static CertificateCode generate(java.security.SecureRandom random)` (16 caracteres del alfabeto Crockford sin `I L O U`, ver tests), `static CertificateCode parse(String raw)` (quita `-`/espacios, mayúsculas; lanza `InvalidCertificateCodeException` si longitud ≠ 16 o caracter fuera del alfabeto), `String formatted()` → `XXXX-XXXX-XXXX-XXXX`.
**3.4** CREAR `engine/CertificateSnapshot.java`:
```java
public record CertificateSnapshot(
    String holderFullName, String documentTypeLabel, String documentNumber,
    String titleKind, String titleName, String programLevel, Integer hours,
    java.time.LocalDate graduationDate, java.time.LocalDate issuedOn,
    String institutionName, List<SignatorySnapshot> signatories, String templateRef) {}
public record SignatorySnapshot(String name, String title) {}
```
**3.5** CREAR `engine/CertificateFileStore.java` (puerto) `String save(String code, byte[] pdf); Optional<byte[]> load(String path); void deleteIfRolledBack(String path);` y `engine/LocalCertificateFileStore.java` (`@Component`; directorio `${app.certificates.directory}` agregado a `application.yml`, **no** usa `FileStorageService.store`: solo admite imágenes). Nombre del archivo = `<código>.pdf`; nunca el nombre de la persona.
**3.6** CREAR `engine/QrMatrixFactory.java`: `boolean[][] create(String text)` con `com.google.zxing.qrcode.QRCodeWriter`, corrección `ErrorCorrectionLevel.M`, sin margen (el render pone la zona silenciosa).
**3.7** CREAR `engine/CertificateTemplateDefinition.java` (record inmutable: `PageFormat pageFormat, String backgroundRef, List<ImageElement> images, String bodyTemplate, List<SignatoryElement> signatories, Rect qrRect, Rect codeRect`), `engine/CertificateTemplateResolver.java` (puerto `CertificateTemplateDefinition resolve(CertificateKind kind, Long titleId)`) y `engine/BuiltInCertificateTemplate.java` (`BUILT_IN_V1`, A4 apaisado, **sin logo, sello ni resolución de terceros**; un firmante tomado de `app.certificate.default-signer-name` / `app.certificate.default-signer-title`).
**3.8** CREAR `engine/CertificatePdfRenderer.java` (`@Component`): `byte[] render(CertificateTemplateDefinition definition, CertificateSnapshot snapshot, CertificateCode code, String verificationUrl)`; PDFBox, QR dibujado como rectángulos vectoriales, fuentes `fonts/NotoSans-Regular.ttf` / `NotoSans-Bold.ttf` (OFL) en `src/main/resources/fonts/` (los Standard14 de `CertificateService.java:124-125` no cubren tildes/ñ de forma robusta con nombres no latinos).
**3.9** CREAR `entity/GraduationCertificate.java` (`@Entity @Table(name="graduation_certificate")`, `@Getter @Builder @NoArgsConstructor @AllArgsConstructor`, `@Version Long version`, snapshot con `@JdbcTypeCode(SqlTypes.JSON)`), `entity/GraduationCertificateKind {PROGRAM, COURSE}`, `entity/GraduationCertificateStatus {VALID, REVOKED}`; fábrica estática `GraduationCertificate.issue(kind, enrollmentRef, student, code, snapshot, sha256, path, now, issuer)` que deja `status = VALID`.
**3.10** CREAR `repository/GraduationCertificateRepository.java`: `Optional<GraduationCertificate> findByCode(String code); boolean existsByProgramEnrollmentIdAndStatus(Long id, GraduationCertificateStatus status); boolean existsByCourseEnrollmentIdAndStatus(Long id, GraduationCertificateStatus status);`
**3.11** CREAR excepciones en `exception/`: `GraduationCertificateAlreadyIssuedException extends ConflictException`, `GraduationCertificateNotEligibleException extends ConflictException` (mensaje con el motivo), `GraduationCertificateNotFoundException extends NotFoundException`, `InvalidCertificateCodeException extends BadRequestException`.
**3.12** CREAR `source/GraduationSource.java` (Strategy): `GraduationCertificateKind kind(); void requireEligible(Long enrollmentId); CertificateSnapshot snapshotOf(Long enrollmentId, CertificateCode code); Long studentIdOf(Long enrollmentId);` + `ProgramGraduationSource` (inscripción `COMPLETED`, `graduationDate = completionDate`) + `CourseGraduationSource` (término finalizado y módulos activos aprobados; deuda por `OverdueDebtProbe` de P3 → **en P2 usar el puerto `GraduationDebtCheck`** nuevo `boolean hasDebt(Long studentId)` con adaptador `InvoiceDebtCheck` sobre `InvoiceQueryService.hasDebt` y modo apagado = false vía `BillingModeGate`; no llamar a `EnrollmentFeeRequirementService`, D-015).
**3.13** CREAR `service/GraduationCertificateIssuer.java` (`@Service`, `@Transactional public GraduationCertificateResponse issue(GraduationCertificateKind kind, Long enrollmentId)`); flujo:
```
source = sources.get(kind); source.requireEligible(enrollmentId)
if repository.exists...Status(enrollmentId, VALID) -> throw GraduationCertificateAlreadyIssuedException
code = CertificateCode.generate(random)   // reintentar 3 veces ante choque del índice único de code
pdf = renderer.render(templateResolver.resolve(kind, titleId), snapshot, code, verificationUrl)
path = fileStore.save(code.value(), pdf)
try { repository.saveAndFlush(GraduationCertificate.issue(...)) }
catch (DataIntegrityViolationException e) { fileStore.deleteIfRolledBack(path); throw new GraduationCertificateAlreadyIssuedException() }
```
`verificationUrl = frontendBaseUrl + "/verificar/" + code.value()` con `@Value("${app.frontend.base-url}")`.
**3.14** CREAR `service/GraduationCertificatePdfProvider.java`: `byte[] pdfOf(Long id)`; si el archivo falta o el SHA-256 no coincide → regenera desde el snapshot, actualiza hash, `log.warn`.
**3.15** CREAR `dto/IssueGraduationCertificateRequest.java`: `public record IssueGraduationCertificateRequest(@NotNull GraduationCertificateKind kind, @NotNull Long enrollmentId) {}` y `dto/GraduationCertificateResponse.java`: `public record GraduationCertificateResponse(Long id, String code, GraduationCertificateKind kind, GraduationCertificateStatus status, String holderFullName, String titleName, java.time.LocalDate graduationDate, java.time.LocalDateTime issuedAt, String verificationUrl) {}`.
**3.16** CREAR `usecase/IssueGraduationCertificateUseCase` + `...Service` (`@UseCase`, sin `@Transactional`) y `usecase/GetGraduationCertificatePdfUseCase` + `...Service`.
**3.17** CREAR `controller/GraduationCertificateController.java`:
```java
@RestController @RequestMapping("/graduation-certificates")
@PostMapping @ResponseStatus(HttpStatus.CREATED)
GraduationCertificateResponse issue(@Valid @RequestBody IssueGraduationCertificateRequest request)
@GetMapping("/{id}/pdf") ResponseEntity<byte[]> pdf(@PathVariable Long id)   // attachment certificado-egreso-<code>.pdf, application/pdf
```
**3.18** MODIFICAR `config/SecurityConfig.java` (roles `ADMINISTRATIVO`, `DIRECTOR` en `/graduation-certificates/**`) y `application.yml`/`application-test.yml` (`app.certificates.directory`, `app.certificate.default-signer-name`, `app.certificate.default-signer-title`, `app.frontend.base-url` si no existe: `grep -rn "frontend.base-url" backend/src/main/resources`).
**3.19** MODIFICAR `authorization-matrix.csv`:
```
POST,/graduation-certificates,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,{"kind":"PROGRAM","enrollmentId":1}
GET,/graduation-certificates/{id}/pdf,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,
```
(Para el campo `body` copiar el formato de otra fila POST: `grep -n "^POST" backend/src/test/resources/security/authorization-matrix.csv | head -3`.)

Request/response:
```json
POST /graduation-certificates
{ "kind": "PROGRAM", "enrollmentId": 42 }
201 { "id": 7, "code": "7QK3M9XH2VBN4T8R", "kind": "PROGRAM", "status": "VALID", "holderFullName": "PÉREZ, ANA", "titleName": "Tecnicatura en Enfermería", "graduationDate": "2026-07-15", "issuedAt": "2026-11-05T10:20:00", "verificationUrl": "https://app.example/verificar/7QK3M9XH2VBN4T8R" }
```
Errores: 409 `GRADUATION_CERTIFICATE_ALREADY_ISSUED`, 409 `GRADUATION_CERTIFICATE_NOT_ELIGIBLE`, 404 `GRADUATION_CERTIFICATE_NOT_FOUND`, 400 `INVALID_CERTIFICATE_CODE`, 400 `VALIDATION_FAILED`.

## 4. Tests (nombres exactos)
Unitarios: `CertificateCodeTest` (`generatedCodeHasSixteenCrockfordCharacters`, `normalizationIgnoresHyphensAndCase`, `ambiguousCharactersAreNeverGenerated`, `invalidLengthIsRejected`); `CertificateSnapshotTest.snapshotKeepsValuesAfterSourceChanges`; `CertificatePdfRendererTest` (`pdfContainsHolderNameAndCode`, `qrEncodesVerificationUrl` decodificando la matriz con ZXing `QRCodeReader`, `nonLatinNameDoesNotFail`); `GraduationCertificateTest.issuedCertificateIsValid`; `ProgramGraduationSourceTest` (`notCompletedEnrollmentIsNotEligible`, `completedEnrollmentWithDebtIsNotEligible`); `CourseGraduationSourceTest` (`courseWithoutActiveModulesIsNotEligible`, `courseBeforeTermEndIsNotEligible`, `withdrawnEnrollmentIsNotEligible`).
Integración (Testcontainers) `IssueGraduationCertificateIntegrationTest`: `issuesProgramCertificateAndStoresPdfWithMatchingHash`, `secondIssueForSameEnrollmentFails`, `concurrentIssuesCreateOnlyOneValidCertificate` (2 hilos, una gana), `issuesCourseCertificateWithBillingDisabled`, `downloadRegeneratesMissingFile`, `editingProgramNameDoesNotChangeIssuedCertificate`. `AuthorizationMatrixTest` con las 2 filas.
Sabotaje: quitar `WHERE status='VALID'` del índice → `concurrentIssuesCreateOnlyOneValidCertificate` debe fallar; no hash en `pdfOf` → `downloadRegeneratesMissingFile` debe fallar.

## 5. Comandos
```
cd backend && ./mvnw -q test -Dtest='CertificateCodeTest,CertificatePdfRendererTest,GraduationCertificateTest,*GraduationSourceTest,IssueGraduationCertificateIntegrationTest,AuthorizationMatrixTest,ArchitectureTest,ModularityTest,ErrorCatalogTest'
./mvnw test -Dtest=ErrorCatalogTest -Derror-catalog.write=true      # regenera docs/api/error-catalog.md
./mvnw -P security org.owasp:dependency-check-maven:check
```
Verificación manual: abrir el PDF y **escanear el QR con un celular** (apunta a `/verificar/<código>`).

## 6. Archivos que toca
Crea: todo bajo `graduation/certificate/{engine,entity,repository,exception,source,service,usecase,controller,dto}`, `V180__graduation_certificate.sql`, `resources/fonts/*`. Modifica: `pom.xml`, `SecurityConfig.java`, `application*.yml`, `authorization-matrix.csv`, `docs/api/error-catalog.md` (generado), `contracts/openapi.json`.

## 7. Trampas
- `graduation/service/CertificateService` y `MeCertificateController` **no se tocan** en este paquete (las constancias viejas siguen funcionando).
- `ErrorCodeResponse` no lleva campos extra: no prometer `{ "id": ... }` en el 409.
- El PDF y el snapshot **no** se recalculan desde datos vivos al descargar (el nombre de la carrera cambia, el certificado no).
- Hay un baseline congelado de ArchUnit (`backend/src/test/resources/archunit-frozen/`): no agregarle violaciones; si `ModularityTest` falla por `graduation → billing.service`, usar un puerto en `billing.api` (P3 crea `StudentOverdueDebtQuery`; P2 puede crear el suyo mínimo).
- Los dos `@Table` referencian nombres reales: chequear que `student`, `person`, `program_enrollment`, `course_enrollment` existan con esos nombres (Flyway rompe en el arranque si no).
- Ni logo, ni sello, ni resolución de la Cámara Argentina ni su numeración: ni en la plantilla integrada, ni en datos de prueba, ni en `DemoEducationalSeedRunner`.

---

# P3 — Constancia de alumno regular nueva (23.2, mínimo viable por staff)

## 1. Objetivo y "terminado"
Staff emite una constancia de regular con código, QR, vencimiento (`validityDays`, default 30), PDF guardado y registro del pedido; el "al día" se resuelve por modo de facturación; la regla de asistencia (P1) es obligatoria.
Terminado: con modo `OFF`, emitir exige `standingConfirmed=true` + evidencia; con `FULL`, deuda vencida bloquea; un segundo pedido con uno vigente da `ALREADY_ISSUED`; un alumno no regular por asistencia da `NOT_REGULAR`.

## 2. Prerrequisitos
P1 y P2 mergeados. Migración **V181**. Excepción (23.3) y configuración editable (23.5) **no** están en este paquete: `validityDays` sale de la propiedad `app.certificate.regular.validity-days` (default 30) y `standingEvidenceRequired=true` fijo; P9 lo vuelve configurable.

## 3. Checklist
Paquete base: `.../graduation/certificate/regular/`.

**3.1** CREAR `backend/src/main/resources/db/migration/V181__regular_student_certificate.sql`:
```sql
CREATE TABLE regular_certificate_request (
    id BIGSERIAL PRIMARY KEY,
    version BIGINT NOT NULL DEFAULT 0,
    student_id BIGINT NOT NULL REFERENCES student(id),
    kind VARCHAR(20) NOT NULL,
    program_enrollment_id BIGINT REFERENCES program_enrollment(id),
    course_enrollment_id BIGINT REFERENCES course_enrollment(id),
    requested_by_id BIGINT NOT NULL REFERENCES person(id),
    requested_at TIMESTAMP NOT NULL,
    channel VARCHAR(20) NOT NULL,
    outcome VARCHAR(20) NOT NULL,
    reasons JSONB NOT NULL DEFAULT '[]'::jsonb,
    certificate_id BIGINT,
    CONSTRAINT ck_regular_request_one_enrollment CHECK ((program_enrollment_id IS NULL) <> (course_enrollment_id IS NULL))
);
CREATE TABLE regular_student_certificate (
    id BIGSERIAL PRIMARY KEY,
    version BIGINT NOT NULL DEFAULT 0,
    code VARCHAR(16) NOT NULL UNIQUE,
    kind VARCHAR(20) NOT NULL,
    program_enrollment_id BIGINT REFERENCES program_enrollment(id),
    course_enrollment_id BIGINT REFERENCES course_enrollment(id),
    student_id BIGINT NOT NULL REFERENCES student(id),
    status VARCHAR(20) NOT NULL,
    issued_at TIMESTAMP NOT NULL,
    expires_at TIMESTAMP NOT NULL,
    validity_days INT NOT NULL,
    issued_by_id BIGINT NOT NULL REFERENCES person(id),
    issue_channel VARCHAR(20) NOT NULL,
    request_id BIGINT NOT NULL REFERENCES regular_certificate_request(id),
    billing_mode_at_issue VARCHAR(10) NOT NULL,
    standing_basis VARCHAR(30) NOT NULL,
    standing_confirmed_by_id BIGINT REFERENCES person(id),
    standing_confirmed_at TIMESTAMP,
    standing_evidence VARCHAR(500),
    exception_id BIGINT,
    snapshot JSONB NOT NULL,
    template_ref VARCHAR(40) NOT NULL,
    registry_number VARCHAR(20),
    pdf_sha256 CHAR(64) NOT NULL,
    pdf_path VARCHAR(300) NOT NULL,
    revoked_at TIMESTAMP,
    revoked_by_id BIGINT REFERENCES person(id),
    revocation_reason VARCHAR(500),
    CONSTRAINT ck_regular_cert_one_enrollment CHECK ((program_enrollment_id IS NULL) <> (course_enrollment_id IS NULL)),
    CONSTRAINT ck_regular_cert_manual_has_evidence CHECK (standing_basis <> 'MANUALLY_CONFIRMED' OR (standing_confirmed_by_id IS NOT NULL AND standing_confirmed_at IS NOT NULL AND standing_evidence IS NOT NULL))
);
ALTER TABLE regular_certificate_request ADD CONSTRAINT fk_regular_request_certificate FOREIGN KEY (certificate_id) REFERENCES regular_student_certificate(id);
CREATE UNIQUE INDEX uq_regular_cert_program_valid ON regular_student_certificate (program_enrollment_id) WHERE status = 'VALID';
CREATE UNIQUE INDEX uq_regular_cert_course_valid ON regular_student_certificate (course_enrollment_id) WHERE status = 'VALID';
CREATE INDEX ix_regular_cert_student ON regular_student_certificate (student_id);
CREATE INDEX ix_regular_request_student ON regular_certificate_request (student_id);
```
**3.2** CREAR `backend/src/main/java/com/red_escuela/backend/billing/api/StudentOverdueDebtQuery.java`: `public interface StudentOverdueDebtQuery { boolean hasOverdueDebt(Long studentId); }` y `billing/service/InvoiceStudentOverdueDebtQuery.java` (`@Component` que delega a `InvoiceQueryService.hasOverdueDebt`, l.159). Y `billing/api/CertificateEnrollmentFeeCheck.java` (interfaz) `void requireForProgramEnrollment(Long programEnrollmentId)` con adaptador sobre `EnrollmentFeeRequirementService.requireForCurrentPeriod(enrollment, EnrollmentFeeRequirementScope.CERTIFICATE)` (usado hoy en `CertificateService.java:66`; si el servicio recibe la entidad, el adaptador la busca con `ProgramEnrollmentFinder`; una inscripción a curso no tiene matrícula de carrera: para `COURSE` el gate no la exige).
**3.3** CREAR (gancho de pagos) `service/OverdueDebtProbe.java`: `public interface OverdueDebtProbe { boolean hasOverdueDebt(Long studentId); void requireEnrollmentFeePaid(RegularityKind kind, Long enrollmentId); }` y `service/BillingOverdueDebtProbe.java` (`@Component`) que usa los dos puertos de 3.2. **Cuando exista `GraduationDebtQuery` (Épica 19 C3b1) se reemplaza solo este adaptador.**
**3.4** CREAR enums en `entity/`: `RegularCertificateStatus {VALID, EXPIRED, REVOKED}`, `RegularCertificateChannel {STAFF, STUDENT_PORTAL}`, `RegularRequestOutcome {PENDING_STAFF, ISSUED, NOT_REGULAR, ALREADY_ISSUED, REJECTED}`, `StandingBasis {BILLING_VERIFIED, MANUALLY_CONFIRMED, EXCEPTION_APPROVED}`; entidades `RegularStudentCertificate` y `RegularCertificateRequest` (`@Builder @NoArgsConstructor @AllArgsConstructor @Getter`, `@Version`, mismo patrón que P2). `RegularStudentCertificate.expire(LocalDateTime now)` y `isExpiredAt(LocalDateTime now)`.
**3.5** CREAR `repository/RegularStudentCertificateRepository.java`: `Optional<RegularStudentCertificate> findByCode(String code); Optional<RegularStudentCertificate> findByProgramEnrollmentIdAndStatus(Long id, RegularCertificateStatus status); Optional<RegularStudentCertificate> findByCourseEnrollmentIdAndStatus(Long id, RegularCertificateStatus status); List<RegularStudentCertificate> findByStudentIdOrderByIssuedAtDesc(Long studentId); @Modifying @Query("update RegularStudentCertificate c set c.status = 'EXPIRED' where c.status = 'VALID' and c.expiresAt < :now") int expireAllBefore(@Param("now") LocalDateTime now);` y `RegularCertificateRequestRepository` (`findByOutcomeOrderByRequestedAtDesc`, `findByStudentId...`).
**3.6** CREAR el gate `service/RegularStandingGate.java` (`@Service`, sin `@Transactional`):
```java
public StandingResolution resolve(Long studentId, RegularityKind kind, Long enrollmentId, StandingConfirmation confirmation)
public record StandingConfirmation(boolean confirmed, String evidence) {}
public record StandingResolution(StandingBasis basis, BillingMode mode, Long confirmedById, java.time.LocalDateTime confirmedAt, String evidence) {}
```
Lógica exacta (el modo lo lee **el servidor**, nunca el cliente):
```
mode = billingModeGate.currentMode()
if mode == FULL:
    overdueDebtProbe.requireEnrollmentFeePaid(kind, enrollmentId)
    if overdueDebtProbe.hasOverdueDebt(studentId) throw StudentHasDebtException
    return BILLING_VERIFIED
// OFF y MIRROR (MIRROR se trata como OFF hasta que la Épica 19 C5 defina el estado espejo)
if !confirmation.confirmed() throw StandingNotConfirmedException
validate evidence length 10..500 else throw StandingEvidenceInvalidException
return MANUALLY_CONFIRMED (confirmedBy = persona actual, confirmedAt = now(clock))
```
**No** usar `GraduationDebtGate.mustCheckDebt()` (es verdadero en MIRROR).
**3.7** CREAR excepciones en `exception/`: `NotRegularException extends ConflictException` (code `NOT_REGULAR`), `StudentHasDebtException extends ConflictException` (`STUDENT_HAS_DEBT`), `StandingNotConfirmedException extends BadRequestException` (`STANDING_NOT_CONFIRMED`), `StandingEvidenceInvalidException extends BadRequestException` (`STANDING_EVIDENCE_INVALID`), `RegularCertificateAlreadyIssuedException extends ConflictException` (`REGULAR_CERTIFICATE_ALREADY_ISSUED`), `RegularCertificateNotFoundException extends NotFoundException` (`REGULAR_CERTIFICATE_NOT_FOUND`).
**3.8** CREAR `service/RegularCertificateIssuer.java` (`@Service`, `@Transactional`):
```java
public RegularCertificateResponse issue(IssueRegularCertificateCommand command)
public record IssueRegularCertificateCommand(RegularityKind kind, Long enrollmentId, boolean standingConfirmed, String standingEvidence, RegularCertificateChannel channel) {}
```
Pasos: (1) cargar inscripción y `studentId`; (2) `expireAllBefore(now)` perezoso del vigente vencido de esa inscripción; (3) si hay `VALID` → registrar request `ALREADY_ISSUED` y lanzar `RegularCertificateAlreadyIssuedException`; (4) `RegularityEvaluator.evaluate` → si no regular: registrar request `NOT_REGULAR` con `reasons` y lanzar `NotRegularException`; (5) `RegularStandingGate.resolve`; si lanza `StudentHasDebtException`/`StandingNotConfirmedException` hay que **persistir el request antes de relanzar** (el request queda aunque falle: usar `@Transactional(noRollbackFor = {...})` solo para esos dos tipos y comprobar con test) ; (6) `CertificateCode.generate`; (7) render con `CertificatePdfRenderer` y plantilla `RegularBuiltInTemplate` (P2 `BuiltInCertificateTemplate` extendida: título "Constancia de alumno regular", texto "Se certifica que {alumno}, {tipo y nro de documento}, es alumno/a regular de {carrera|curso} de {institución} al {fecha de emisión}. Válido hasta {vencimiento}."); (8) `CertificateFileStore.save`; (9) guardar certificado + request `ISSUED` con `certificate_id`; (10) publicar `RegularCertificateIssuedEvent(Long certificateId, Long studentId)` en `graduation/events/` (ids planos); (11) `log.info` (`certificateId, kind, standingBasis, billingMode, channel`) sin DNI ni nombre; métrica `regular_certificate_issued_total{basis}`.
`expires_at = issued_at + validityDays` (propiedad `app.certificate.regular.validity-days`, VO `ValidityDays` 1..365 en `.../shared/domain` o local).
**3.9** CREAR `service/RegularCertificateExpirer.java` (`@Service @Transactional`, `int expireDue()`) y `job/ExpireRegularCertificatesJob.java` (`@Scheduled(cron = "0 15 3 * * *")` — mirar cómo registra los jobs `billing.authorization` `ExpireAuthorizationRequestsJob` y copiar la convención de `ShedLock`/`@Profile` si existe).
**3.10** CREAR `dto/`: 
```java
public record IssueRegularCertificateRequest(@NotNull RegularityKind kind, @NotNull Long enrollmentId, boolean standingConfirmed, @Size(max = 500) String standingEvidence) {}
public record RegularCertificateResponse(Long id, String code, RegularityKind kind, Long enrollmentId, RegularCertificateStatus status, java.time.LocalDateTime issuedAt, java.time.LocalDateTime expiresAt, StandingBasis standingBasis, String billingModeAtIssue, String verificationUrl) {}
public record RegularCertificateRequestResponse(Long id, Long studentId, RegularityKind kind, Long enrollmentId, RegularCertificateChannel channel, RegularRequestOutcome outcome, List<String> reasons, java.time.LocalDateTime requestedAt, Long certificateId) {}
```
**3.11** CREAR casos de uso + servicios (`@UseCase`, sin `@Transactional`): `IssueRegularCertificateUseCase`, `GetRegularCertificatePdfUseCase`, `ListRegularCertificatesUseCase`, `ListRegularCertificateRequestsUseCase`.
**3.12** MODIFICAR `controller/RegularCertificateController.java` (de P1): 
```java
@PostMapping @ResponseStatus(CREATED) RegularCertificateResponse issue(@Valid @RequestBody IssueRegularCertificateRequest request)
@GetMapping List<RegularCertificateResponse> list(@RequestParam(required=false) Long studentId, @RequestParam(required=false) RegularCertificateStatus status)
@GetMapping("/{id}") RegularCertificateResponse get(@PathVariable Long id)
@GetMapping("/{id}/pdf") ResponseEntity<byte[]> pdf(@PathVariable Long id)
```
y crear `RegularCertificateRequestController` (`GET /regular-certificate-requests`). La revocación (`POST /regular-certificates/{id}/revoke`, solo `DIRECTOR`) entra en P7 para ambos tipos; **en P3 queda fuera**.
**3.13** MODIFICAR `authorization-matrix.csv`:
```
POST,/regular-certificates,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,{"kind":"PROGRAM","enrollmentId":1,"standingConfirmed":true,"standingEvidence":"recibo 1234 verificado"}
GET,/regular-certificates,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,
GET,/regular-certificates/{id},DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,
GET,/regular-certificates/{id}/pdf,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,
GET,/regular-certificate-requests,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,
```
**3.14** MODIFICAR `SecurityConfig.java` (`/regular-certificate-requests/**`) y `application.yml` (`app.certificate.regular.validity-days: 30`).

Request/response (emisión por staff, modo `OFF`):
```json
POST /regular-certificates
{ "kind": "PROGRAM", "enrollmentId": 42, "standingConfirmed": true, "standingEvidence": "Recibo 1234 en el sistema contable" }
201 { "id": 3, "code": "K2M8Q4RZ7W5T9HXE", "kind": "PROGRAM", "enrollmentId": 42, "status": "VALID", "issuedAt": "2026-11-05T10:20:00", "expiresAt": "2026-12-05T10:20:00", "standingBasis": "MANUALLY_CONFIRMED", "billingModeAtIssue": "OFF", "verificationUrl": "https://app.example/verificar/K2M8Q4RZ7W5T9HXE" }
```

**Entradas del error-catalog** (se generan con `ErrorCatalogTest`, no se editan a mano; deben aparecer):
| Código | HTTP | Cuándo |
|---|---|---|
| `NOT_REGULAR` | 409 | `RegularityEvaluator` devuelve `regular=false` |
| `STUDENT_HAS_DEBT` | 409 | modo `FULL` con deuda vencida o matrícula impaga |
| `STANDING_NOT_CONFIRMED` | 400 | modo `OFF/MIRROR` sin casilla |
| `STANDING_EVIDENCE_INVALID` | 400 | evidencia fuera de 10..500 caracteres |
| `REGULAR_CERTIFICATE_ALREADY_ISSUED` | 409 | hay uno `VALID` para la inscripción (el front obtiene el id con `GET /regular-certificates?studentId=`) |
| `REGULAR_CERTIFICATE_NOT_FOUND` | 404 | id inexistente |

## 4. Tests (nombres exactos)
`RegularStandingGateTest`: `fullModeWithoutOverdueDebtReturnsBillingVerified`, `fullModeWithOverdueDebtThrowsStudentHasDebt`, `fullModeWithUnpaidEnrollmentFeeThrowsStudentHasDebt`, `offModeWithoutConfirmationThrowsStandingNotConfirmed`, `offModeWithConfirmationAndEvidenceReturnsManuallyConfirmed`, `offModeNeverCallsBilling` (verify zero interactions con `OverdueDebtProbe`), `mirrorModeBehavesAsOff`, `evidenceShorterThanTenCharactersIsRejected`.
`RegularCertificateIssuerTest` (Mockito + `Clock` fijo): `notRegularStudentIsRejectedAndRequestIsRecorded`, `expiresAtIsIssuedAtPlusValidityDays`, `existingValidCertificateReturnsAlreadyIssued`, `expiredCertificateIsReplacedByNewIssue`, `snapshotKeepsStudentDataAtIssueTime`.
Integración `IssueRegularCertificateIntegrationTest` (Testcontainers): `issuesInOffModeWithManualConfirmationAndStoresPdf`, `studentWithAbsencesAboveLimitCannotGetCertificate` (arma asistencias reales: es **el** test de la regla de asistencia), `fullModeWithOverdueInvoiceIsBlocked`, `blockedAttemptsStayRecordedAsRequests`, `concurrentRequestsCreateOnlyOneValidCertificate`, `expireJobMarksOverdueCertificatesExpired` (avanzando el `Clock`), `issuesEndToEndWithBillingOff` (T4 de la Épica 19: el certificado completo con billing apagado). `AuthorizationMatrixTest` con las 5 filas.
Sabotaje: hacer que el gate ignore el modo (siempre automático) debe romper `offModeWithoutConfirmationThrowsStandingNotConfirmed`; saltear `RegularityEvaluator` debe romper `studentWithAbsencesAboveLimitCannotGetCertificate`.

## 5. Comandos
```
cd backend && ./mvnw -q test -Dtest='RegularStandingGateTest,RegularCertificateIssuerTest,IssueRegularCertificateIntegrationTest,AuthorizationMatrixTest,ArchitectureTest,ModularityTest,ErrorCatalogTest'
./mvnw test -Dtest=ErrorCatalogTest -Derror-catalog.write=true
```

## 6. Archivos que toca
Crea: `graduation/certificate/regular/**`, `graduation/events/RegularCertificateIssuedEvent.java`, `billing/api/StudentOverdueDebtQuery.java`, `billing/api/CertificateEnrollmentFeeCheck.java`, sus dos adaptadores en `billing/service/`, `V181__regular_student_certificate.sql`. Modifica: `SecurityConfig.java`, `application.yml`, `authorization-matrix.csv`, `docs/api/error-catalog.md`, `contracts/openapi.json`.

## 7. Trampas
- `GraduationDebtGate.mustCheckDebt()` (`GraduationDebtGate.java:16`) incluye MIRROR: no reutilizarlo.
- `@Transactional` con rollback por defecto borraría el `RegularCertificateRequest` de un intento bloqueado; el registro del intento es requisito (regla f). Usar `noRollbackFor` y testearlo, o grabar el request en `REQUIRES_NEW` desde un especialista aparte.
- Una carrera `PAUSED` no es regular; el índice único parcial solo evita dos `VALID`, no valida regularidad.
- `EnrollmentFeeRequirementService` espera `ProgramEnrollment` (l.66 de `CertificateService`); no inyectar entidades en la `api`.
- Las constancias de `APPROVED_SUBJECTS` **siguen** por `CertificateService` (fuera de alcance).
- OpenAPI aditivo: no cambiar el contrato del endpoint viejo en este paquete.
- Con billing apagado, no debe ejecutarse ninguna consulta a facturas (test `offModeNeverCallsBilling`).

---

# P4 — Verificación pública y página `/verificar/<código>` (21.2 + 21.F1)

## 1. Objetivo y "terminado"
Cualquiera abre el link del QR y ve si el certificado (egreso o regular) es auténtico, vigente o revocado, con DNI enmascarado y sin login.
Terminado: `GET /public/certificates/{code}` responde sin autenticación; códigos inválidos/inexistentes dan respuesta idéntica; límite de tasa con 429; la página React `/verificar/:code` pinta los 4 estados.

## 2. Prerrequisitos
P2 mergeado (y P3 para la variante regular). Sin migración. **Decisión de ruta:** la 21.2 original usa `GET /public/graduation-certificates/{code}`; para servir ambos tipos con un solo QR esta spec define **`GET /public/certificates/{code}`** (la matriz del plan 23 dice `/verificar/{code}` para la página, que es de front). Registrar el cambio en el PR.

## 3. Checklist
**3.1** CREAR en `graduation/certificate/verification/`:
```java
public interface CertificateVerificationSource { CertificateKindOfDocument documentKind(); Optional<PublicCertificateView> findByCode(CertificateCode code); }
public record PublicCertificateView(String documentKind, String status, String holderFullName, String maskedDocument, String titleKind, String titleName, java.time.LocalDate graduationDate, java.time.LocalDateTime issuedAt, java.time.LocalDateTime expiresAt, String registryNumber, Integer hours) {}
```
`status` ∈ `VALID | EXPIRED | REVOKED` (EXPIRED se calcula por `expires_at < now(clock)`, no por el flag). Implementaciones: `GraduationVerificationSource` (P2) y `RegularVerificationSource` (P3). `PublicCertificateLookup` itera las fuentes; el primer hallazgo gana (los códigos son únicos globalmente: **el generador debe comprobar contra ambas tablas** o aceptar la probabilidad 32^16; documentarlo).
**3.2** CREAR `DocumentMasker.java`: `static String mask(String document)` → todo menos los últimos 3 caracteres como `*` (`"12345678"` → `"*****678"`).
**3.3** CREAR `PublicVerificationRateLimiter.java` (bucket por IP; propiedades `certificate.verification.rate-limit.capacity=20`, `refill-per-minute=10`, `miss-cost=3`; fallos cuestan 3 tokens). Reutilizar la implementación de `RequestRateLimitExceededException`/`TooManyRequestsException` (`shared/exception/`): `grep -rn "TooManyRequests" backend/src/main/java | head`.
**3.4** CREAR `controller/PublicCertificateController.java`:
```java
@RestController @RequestMapping("/public/certificates")
@GetMapping("/{code}") ResponseEntity<PublicCertificateView> verify(@PathVariable String code, HttpServletRequest request)
```
Cabeceras `Cache-Control: no-store`. Código mal formado y no encontrado → **el mismo** 404 `{ "code": "CERTIFICATE_NOT_FOUND" }` (no distinguir; excepción `PublicCertificateNotFoundException extends NotFoundException`).
**3.5** MODIFICAR `SecurityConfig.java` junto a las líneas 90-94: `.requestMatchers(HttpMethod.GET, "/public/certificates/**").permitAll()`.
**3.6** MODIFICAR `authorization-matrix.csv`:
```
GET,/public/certificates/{code},ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,,
```
**3.7** Métrica Micrometer `certificate.verification{result=valid|expired|revoked|not_found|limited}`; `WARN public_verification_rate_limited` (sin IP completa en el log si hay política de privacidad: usar prefijo).

Front (`frontend/`): CREAR `src/pages/PublicVerificationPage.jsx` (ruta pública `/verificar/:code`, fuera de `ProtectedRoute`; agregar en el router `grep -n "createBrowserRouter\|<Route" frontend/src/App.jsx frontend/src/router* 2>/dev/null | head`), `src/api/publicCertificates.js` (`getPublicCertificate(code)` con `fetch` sin token), hook `usePublicCertificate(code)` (TanStack Query, `retry: false`, `staleTime: 0`). Estados: `loading`, `VALID`, `EXPIRED` ("Vencido el {fecha}"), `REVOKED` ("Revocado", sin motivo), `not_found`, `limited` ("Demasiadas consultas, esperá un momento"). Variantes por `documentKind`: egreso ("Certificado de egreso") y regular ("Constancia de alumno regular"). Copy en castellano; DNI ya viene enmascarado. **Antes de codificar:** leer `docs/context/frontend.md` y `components.md`, usar componentes existentes; la pantalla pasa por `ux-advisor` y mockup Artifact (`vidrio-liquido-mockup`) **sin aprobación no se codifica**.

## 4. Tests
Backend `PublicCertificateControllerTest` (MockMvc): `validCertificateReturnsPublicView`, `revokedCertificateReturnsRevokedWithoutReason`, `expiredRegularCertificateReturnsExpired`, `unknownMalformedAndWrongLengthCodesReturnIdenticalResponses`, `lowercaseHyphenatedCodeIsAccepted`, `responseIsNotCacheable`, `rateLimitedIpGets429`, `noAuthenticationRequired`, `responseNeverContainsFullDocumentNumber`; `DocumentMaskerTest.masksAllButLastThreeCharacters`. `AuthorizationMatrixTest` con la fila.
Front (Vitest + Testing Library, `docs/context/testing.md`): `PublicVerificationPage.test.jsx`: `showsValidState`, `showsExpiredState`, `showsRevokedState`, `showsNotFoundForUnknownCode`, `showsRateLimitMessage`, `doesNotRenderFullDocument`.

## 5. Comandos
```
cd backend && ./mvnw -q test -Dtest='PublicCertificateControllerTest,DocumentMaskerTest,AuthorizationMatrixTest,ArchitectureTest,ModularityTest'
cd ../frontend && npx vitest run src/pages/PublicVerificationPage.test.jsx && npm run lint && npm run build
```

## 6. Archivos que toca
Crea: `graduation/certificate/verification/**`, controller público, `PublicVerificationPage.jsx` + test, `publicCertificates.js`, hook. Modifica: `SecurityConfig.java`, `authorization-matrix.csv`, router del front, `application.yml`, `contracts/openapi.json`.

## 7. Trampas
- Sin `server.forward-headers-strategy` todas las IPs detrás del proxy parecen una sola: documentarlo en el PR y verificarlo al desplegar.
- El front consume una API **pública**: no usar el cliente axios/fetch con interceptor de token que redirige a login ante 401.
- El estado "vencido" se calcula por fecha, no por el flag `EXPIRED` (el job corre de noche).
- No exponer nunca nombre de quien emitió, evidencia manual ni motivo de revocación.
- Contract test del front (`frontend/src/test/contract/`): la ruta nueva debe estar en `contracts/openapi.json`; la línea base `contract-baseline.json` no se empeora.

---

# P5 — Autoservicio del alumno y corrección de "Mis carreras" (23.4 + 23.F2)

## 1. Objetivo y "terminado"
El alumno pide su constancia de regular, la descarga si está emitida y ve el estado; el endpoint viejo queda `deprecated`; "Mis carreras" deja de decir "No estás cursando" a quien sí cursa y usa la definición D-L1-08.
Terminado: `POST /me/regular-certificates` emite al instante solo en `FULL` sin deuda y regular; en el resto crea pedido `PENDING_STAFF`; `GET /me/regular-certificates/{id}/pdf` solo del dueño y vigente.

## 2. Prerrequisitos
P3 y P4 mergeados. Sin migración (usa `PENDING_STAFF` de V181). Diseño R5 aprobado (`ux-advisor`).

## 3. Checklist
**3.1** CREAR `service/RegularCertificateSelfRequester.java` (`@Service`, `@Transactional`): `public SelfRequestResult request(Long studentId, RegularityKind kind, Long enrollmentId)`:
```
verificar propiedad: ProgramEnrollmentFinder.requireOwnedBy(id, studentId) / CourseEnrollmentFinder
verdict = regularityEvaluator.evaluate(...)  ; !regular -> request NOT_REGULAR + NotRegularException
if billingModeGate.currentMode() == FULL:
    intentar RegularCertificateIssuer.issue(..., channel = STUDENT_PORTAL); si lanza StudentHasDebtException -> request PENDING_STAFF reasons=[STUDENT_HAS_DEBT] y devolver Pending
else:   // OFF/MIRROR: staff tiene que confirmar el al día
    request PENDING_STAFF reasons=[STANDING_NOT_CONFIRMED]
```
`public record SelfRequestResult(RegularCertificateResponse certificate, RegularCertificateRequestResponse request)` (uno de los dos viene null). Respuesta HTTP: `201` si emitido, `202` si queda pendiente.
**3.2** CREAR `service/RegularCertificateRequestResolver.java` (`@Transactional`) con `confirm(Long requestId, String evidence)` (emite con `StandingBasis.MANUALLY_CONFIRMED`) y `reject(Long requestId, String reason)`; `outcome` pasa a `ISSUED`/`REJECTED`; evento `RegularCertificateRejectedEvent`. Controller staff: `POST /regular-certificate-requests/{id}/confirm` body `{ "evidence": "..." }` → 201; `POST /regular-certificate-requests/{id}/reject` body `{ "reason": "..." }` → 200. Con `FULL` y deuda, `confirm` lanza `StudentHasDebtException` (solo la excepción de P9 lo habilita).
**3.3** CREAR `controller/MeRegularCertificateController.java`:
```java
@RestController @RequestMapping("/me/regular-certificates")
@PostMapping ResponseEntity<?> request(@Valid @RequestBody SelfRequestRegularCertificateRequest body)  // 201/202
@GetMapping List<OwnRegularCertificateResponse> list()
@GetMapping("/{id}/pdf") ResponseEntity<byte[]> pdf(@PathVariable Long id)
```
DTOs: `public record SelfRequestRegularCertificateRequest(@NotNull RegularityKind kind, @NotNull Long enrollmentId) {}`; `public record OwnRegularCertificateResponse(Long id, String code, RegularityKind kind, Long enrollmentId, String titleName, RegularCertificateStatus status, java.time.LocalDateTime issuedAt, java.time.LocalDateTime expiresAt, String verificationUrl, boolean downloadable)`. Vencido: `downloadable=false` y `/pdf` → 409 `REGULAR_CERTIFICATE_EXPIRED` (recomendación pregunta 10 del plan). Propiedad: `CurrentStudentService.resolveCurrentStudent()` (patrón de `MeCertificateController.java:44-47`); ajeno → 403/404 igual que el patrón vigente.
**3.4** MODIFICAR `graduation/controller/MeCertificateController.java:32`: `@Deprecated` + `@io.swagger.v3.oas.annotations.Operation(deprecated = true)` en `regularCertificate`; **no cambia su contrato**. Se retira en un PR posterior cuando el front deje de llamarlo (`grep -rn "certificates/regular" frontend/src`).
**3.5** MODIFICAR `enrollment/api/ProgramProgressReader.java:62` (etiqueta de "Mis carreras"): la lectura "regular" para el alumno viene de `RegularityEvaluator` (el módulo `enrollment` no puede depender de `graduation`: **exponer el dato desde el controlador/usecase de `graduation` y que el front combine**, o crear un puerto en `enrollment.api` implementado en `graduation`; elegir el segundo si `ModularityTest` lo permite). Definición: regular = `RegularityEvaluator.regular` (asistencia) **y**, en `FULL`, sin deuda vencida; en `OFF` solo asistencia con el aviso "La administración confirma tus pagos al emitir la constancia".
**3.6** Eventos `RegularCertificateIssuedEvent` y `RegularCertificateRejectedEvent` → `notification` escucha y crea aviso en campana (patrón de `GraduationRequestApprovedEvent`; ver `notification/` listeners existentes). Sin mail.
**3.7** MODIFICAR `authorization-matrix.csv` (copiar el patrón de celdas de la fila existente `/me/graduation-requests`: `grep -n "/me/graduation-requests" backend/src/test/resources/security/authorization-matrix.csv`, ownership nuevo `regular-certificate`; **registrar ese ownership en el test** `grep -rn "program-enrollment" backend/src/test/java | head`):
```
POST,/me/regular-certificates,DENY,OWNER,<celdas como /me/graduation-requests>,DENY,program-enrollment,{"kind":"PROGRAM","enrollmentId":1}
GET,/me/regular-certificates,DENY,ALLOW,<idem>,DENY,,
GET,/me/regular-certificates/{id}/pdf,DENY,OWNER,<idem>,DENY,regular-certificate,
POST,/regular-certificate-requests/{id}/confirm,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,{"evidence":"recibo 1234 verificado"}
POST,/regular-certificate-requests/{id}/reject,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,{"reason":"no cumple"}
```

Front (`frontend/`; hooks y páginas según `docs/context/frontend.md`; montos no aplican):
- CREAR `src/api/regularCertificates.js`: `requestRegularCertificate({kind, enrollmentId})`, `listOwnRegularCertificates()`, `downloadOwnRegularCertificatePdf(id)`.
- CREAR `src/hooks/useRegularCertificates.js` (queries + mutación, invalida `['me','regular-certificates']`).
- CREAR `src/pages/student/MyRegularCertificatesPage.jsx` (R5): estados `puede pedir`, `no regular` (razones en lenguaje claro: `ALL_SECTIONS_FREE` → "Superaste el máximo de inasistencias en todas tus cursadas"), `pendiente de administración` (202), `emitido/vigente` (descargar, copiar link `verificationUrl`), `vencido` (historial, sin descarga), `rechazado` (motivo). Sin detalle contable (solo "pendiente de administración").
- MODIFICAR la pantalla "Mis carreras" (`grep -rln "No estás cursando" frontend/src`): reemplazar etiqueta y sumar botón "Constancia de alumno regular".
- Ruta nueva en el router + enlace en el menú del alumno. Copy en castellano; enums traducidos en el front.

## 4. Tests
Backend: `RegularCertificateSelfRequesterTest`: `fullModeWithoutDebtIssuesImmediately`, `fullModeWithOverdueDebtCreatesPendingStaffRequest`, `offModeCreatesPendingStaffRequest`, `notRegularStudentGetsNotRegular`, `studentCannotRequestForAnotherStudentsEnrollment`. `RegularCertificateRequestResolverTest`: `confirmIssuesCertificateWithManualBasis`, `confirmInFullModeWithDebtIsRejected`, `rejectStoresReasonAndNotifies`. `MeRegularCertificateIntegrationTest`: `studentDownloadsOwnValidCertificate`, `studentCannotDownloadAnotherStudentsCertificate`, `expiredCertificateIsNotDownloadable`, `oldRegularEndpointStillWorks`. Matriz con las 5 filas. Front: `MyRegularCertificatesPage.test.jsx`: `showsRequestButtonWhenRegular`, `showsPendingMessageOn202`, `showsExpiredWithoutDownload`, `translatesNotRegularReasons`, `copiesVerificationLink`.
Sabotaje: omitir la verificación de propiedad rompe `studentCannotRequestForAnotherStudentsEnrollment`.

## 5. Comandos
```
cd backend && ./mvnw -q test -Dtest='RegularCertificateSelfRequesterTest,RegularCertificateRequestResolverTest,MeRegularCertificateIntegrationTest,AuthorizationMatrixTest,ArchitectureTest,ModularityTest,ErrorCatalogTest'
cd ../frontend && npx vitest run src/pages/student && npm run lint && npm run build
```

## 6. Archivos que toca
Backend: `graduation/certificate/regular/{service,controller,dto}/**`, `MeCertificateController.java`, `ProgramProgressReader.java` (o puerto nuevo), listeners en `notification/`, `authorization-matrix.csv`, `error-catalog.md`, `openapi.json`. Front: archivos listados arriba.

## 7. Trampas
- `ErrorCodeResponse` no lleva `id`: ante `REGULAR_CERTIFICATE_ALREADY_ISSUED` el front vuelve a listar con `GET /me/regular-certificates` y muestra el vigente.
- El endpoint viejo `GET /me/program-enrollments/{id}/certificates/regular` **no cambia contrato** (OpenAPI aditivo); recién se retira con aviso.
- `ProgramProgressReader` está en `enrollment`, que está por debajo de `graduation`: no importar `graduation` desde ahí.
- El ownership `regular-certificate` hay que registrarlo en la infraestructura del `AuthorizationMatrixTest` o el test falla con "ownership desconocido".
- Un alumno nunca ve evidencia manual ni quién confirmó.

---

# P6 a P10 — resumen ejecutable (detalle fino en el documento de fase)

Cada uno sigue la estructura de los paquetes anteriores. Se listan pasos, rutas, endpoints, filas de matriz, tests y trampas; los campos exhaustivos y textos están en el documento de fase citado, **de lectura obligatoria antes de codificar**.

## P6 — Egresados elegibles, vista previa y lote ([[Fase 21.3 - Egresados elegibles, vista previa y lote]])
1. Objetivo: staff lista egresados sin certificado, previsualiza y emite en lote; terminado cuando el lote emite N y reporta fallos por ítem sin abortar los demás.
2. Prerrequisito: P2. Migración V182 solo si el lote se persiste (`graduation_certificate_batch`); si es síncrono ≤50 ítems, sin tabla.
3. Pasos: `GET /graduation-certificates/eligible?kind=&programId=&from=&to=` (`ListEligibleGraduatesUseCase`); `POST /graduation-certificates/preview` body `{kind, enrollmentId}` → `application/pdf` con marca de agua "VISTA PREVIA" y **sin** guardar ni consumir código; `POST /graduation-certificates/batch` body `{kind, enrollmentIds:[...]}` (máx 50, `@Size(max=50)`) → `{ issued:[id], failed:[{enrollmentId, code}] }`. Cada ítem en transacción propia (`GraduationCertificateIssuer` por ítem, el coordinador sin `@Transactional`).
4. Matriz: `GET /graduation-certificates/eligible`, `POST .../preview`, `POST .../batch` → ADMINISTRATIVO/DIRECTOR `ALLOW`, resto `DENY`.
5. Tests: `eligibleListExcludesAlreadyIssued`, `batchContinuesAfterOneItemFails`, `batchOverFiftyItemsIsRejected`, `previewDoesNotPersistAnything`.
6. Trampas: lista paginada (el repo ya tiene un patrón de `Pageable`); el lote no puede superar el timeout (R de `overload-protection.md`: leerlo).

## P7 — Revocación, reemisión, aviso y "Mis certificados" ([[Fase 21.4 - Revocación, reemisión, aviso y Mis certificados]] + [[Fase 21.F3 - Front Mis certificados]])
1. Objetivo: Director revoca (egreso y regular) con motivo; la verificación pública lo muestra revocado; el alumno ve sus certificados y se le avisa.
2. Prerrequisito: P2, P4. V183: `graduation_certificate_registry_sequence` (número de registro correlativo `NNNNNNN/AAAA`, separado carreras/cursos y por tipo) **solo si** la pregunta abierta 6 se resuelve a favor del número.
3. Pasos: `POST /graduation-certificates/{id}/revoke` y `POST /regular-certificates/{id}/revoke`, body `{ "reason": "..." }` (10..500), solo `DIRECTOR`; `GraduationCertificate.revoke(reason, by, now)` y análogo; reemisión = revocar + emitir (libera el índice único parcial); `GET /me/graduation-certificates` + `/{id}/pdf` (propietario); evento `GraduationCertificateIssuedEvent` → campana; front `MyCertificatesPage` que unifica egreso y regular.
4. Matriz: `POST /graduation-certificates/{id}/revoke` y `POST /regular-certificates/{id}/revoke`: `DENY,DENY,DENY,DENY,DENY,ALLOW,DENY`; `GET /me/graduation-certificates*`: patrón `/me/...`, ownership `graduation-certificate`.
5. Tests: `revokeFreesUniqueIndexAndAllowsReissue`, `administrativeCannotRevoke`, `revokedCertificateIsShownAsRevokedInPublicVerification`, `revokedCertificatePdfIsNotDownloadableByStudent`.
6. Trampas: la revocación no borra el PDF ni el registro (auditoría); el motivo nunca es público.

## P8 — Plantillas, versionado, imágenes y editor ([[Fase 21.5 - Plantillas, versionado e imágenes]], [[Fase 21.6 - Render con marcadores y vista previa]], [[Fase 21.F4 - Front plantillas, imágenes y firmantes]], [[Fase 21.F5 - Front editor de texto y vista previa en vivo]])
Dividir en dos PRs: **P8a** backend 21.5 (V184 `certificate_template`, `certificate_template_version`, `certificate_image`; `CertificateTemplateResolver` real con adaptador que lee la versión activa por tipo carrera/curso/`REGULAR_STUDENT`; subida de fondo/logo/sellos/firmas con `FileStorageService.store` — **acá sí sirve** porque son imágenes —, límite de tamaño y tipos `png/jpeg`); **P8b** 21.6 (marcadores `{{holderFullName}}`, `{{titleName}}`, `{{hours}}`, `{{graduationDate:long}}`, `{{registryNumber}}`, validados contra una lista blanca; preview con datos de ejemplo **inventados**, nunca de la Cámara). Endpoints (`DIRECTOR` escribe, `ADMINISTRATIVO` lee): `GET/POST /certificate-templates`, `POST /certificate-templates/{id}/versions`, `POST /certificate-templates/{id}/publish`, `POST /certificate-images`, `POST /certificate-templates/preview`. Tests: `publishedVersionIsImmutable`, `issuedCertificateKeepsItsTemplateVersion`, `unknownPlaceholderIsRejected`, `oversizedImageIsRejected`, `templateWithThirdPartyLogoIsNotShippedByDefault`. Trampa: el snapshot guarda `templateRef` (`builtin:1` o `custom:<id>:<version>`), el re-render usa esa versión congelada. Fronts F4/F5 solo con diseño aprobado.

## P9 — Excepción por reclamo ante organismo + configuración ([[Fase 23.3 - Excepción por reclamo ante organismo]], [[Fase 23.5 - Configuración y plantilla]])
1. Objetivo: con deuda (o sin poder verificar), el Director puede autorizar de a una sola vez la emisión; vigencia configurable.
2. Prerrequisito: P3 (y P5 para que `confirm` use la excepción). V185: `certificate_exception_approval` (columnas del plan 23, `CHECK (decided_by_id IS NULL OR decided_by_id <> requested_by_id)`), `certificate_exception_status_change`, `regular_certificate_settings` (una fila: `validity_days` 1..180, `evidence_required`).
3. Pasos: entidad con máquina de estados `PENDING→APPROVED|REJECTED|WITHDRAWN|EXPIRED→CONSUMED`; `CertificateExceptionDecider` (`@Transactional`, lanza `OwnExceptionDecisionException` si decide quien pidió); `RegularStandingGate` acepta una aprobación vigente de ese alumno/inscripción y la **consume** (`EXCEPTION_APPROVED`, `exception_id`), vigencia 7 días; endpoints `POST /certificate-exceptions` (body `{kind, enrollmentId, organismKind, organismReference, reason}`, ADMINISTRATIVO/DIRECTOR), `GET /certificate-exceptions[/{id}]`, `POST /certificate-exceptions/{id}/approve|reject` (solo DIRECTOR, body `{ "reason": "..." }`), `POST .../withdraw` (el autor); `GET/PUT /certificate-settings/regular` (GET: ADMINISTRATIVO/DIRECTOR; PUT: DIRECTOR); `ExpireCertificateExceptionsJob`; eventos a `notification`.
4. Error-catalog: `OWN_EXCEPTION_DECISION` (403), `EXCEPTION_NOT_APPROVED` (409), `EXCEPTION_ALREADY_CONSUMED` (409).
5. Tests: `directorCannotApproveOwnException`, `approvedExceptionAllowsIssueDespiteDebt`, `exceptionIsConsumedByFirstIssue`, `expiredExceptionCannotBeUsed`, `changingValidityDoesNotAlterIssuedCertificates`, `administrativeCannotApproveException`.
6. Trampa: **no reutilizar** `billing.authorization.AuthorizationRequest` (vive en billing, módulo apagable); replicar el patrón. La bandeja "Aprobaciones" del Director (Épica 3 Fase 4) suma un tipo.

## P10 — Front staff de regular (23.F1) y fronts de egreso (21.F2)
([[Fase 23.F1 - Front staff]], [[Fase 21.F2 - Front pantalla de staff]]). Pantallas R1 (emisión), R2 (registro), R3/R4 (excepción, bandeja del Director), R6 (configuración), R9 (bandeja de pedidos pendientes) y la pantalla de egreso. **Prerrequisito duro: mockup Artifact aprobado por `ux-advisor` y por Gabriel** (`CLAUDE.md`: no se codifica sin aprobación). Estructura por pantalla: `src/pages/staff/<Nombre>Page.jsx`, `src/api/<recurso>.js`, `src/hooks/use<Recurso>.js`, tests Vitest nombrados en inglés; tablas con TanStack v8, sin `font-mono` en montos, textos cortos, explicaciones en tooltip. R1 muestra el bloque "al día" según `billingMode` que devuelve `GET /regular-certificates/eligibility`: `FULL` → resultado automático; `OFF/MIRROR` → casilla "Confirmo que el alumno está al día (verificado fuera del sistema)" + campo evidencia (10..500). Trampa: el modo lo manda el servidor, la casilla no se envía si el modo es `FULL`.

---

# Authorization-matrix: resumen de filas nuevas (para auditar)

| Fila | Paquete |
|---|---|
| `GET /regular-certificates/eligibility` | P1 |
| `POST/GET /graduation-certificates`, `GET /graduation-certificates/{id}/pdf` | P2 |
| `POST/GET /regular-certificates`, `GET /regular-certificates/{id}`, `/{id}/pdf`, `GET /regular-certificate-requests` | P3 |
| `GET /public/certificates/{code}` (anónimo ALLOW) | P4 |
| `POST/GET /me/regular-certificates`, `GET /me/regular-certificates/{id}/pdf`, `POST /regular-certificate-requests/{id}/confirm|reject` | P5 |
| eligible/preview/batch | P6 |
| revoke (2), `GET /me/graduation-certificates*` | P7 |
| `/certificate-templates*`, `/certificate-images` | P8 |
| `/certificate-exceptions*`, `/certificate-settings/regular` | P9 |

# Error-catalog: códigos nuevos (se generan, no se editan)
`NOT_REGULAR` 409, `STUDENT_HAS_DEBT` 409, `STANDING_NOT_CONFIRMED` 400, `STANDING_EVIDENCE_INVALID` 400, `REGULAR_CERTIFICATE_ALREADY_ISSUED` 409, `REGULAR_CERTIFICATE_NOT_FOUND` 404, `REGULAR_CERTIFICATE_EXPIRED` 409, `GRADUATION_CERTIFICATE_ALREADY_ISSUED` 409, `GRADUATION_CERTIFICATE_NOT_ELIGIBLE` 409, `GRADUATION_CERTIFICATE_NOT_FOUND` 404, `INVALID_CERTIFICATE_CODE` 400, `CERTIFICATE_NOT_FOUND` 404 (público), `OWN_EXCEPTION_DECISION` 403, `EXCEPTION_NOT_APPROVED` 409, `EXCEPTION_ALREADY_CONSUMED` 409. Regenerar con `./mvnw test -Dtest=ErrorCatalogTest -Derror-catalog.write=true` y commitear `docs/api/error-catalog.md`.

# Preguntas abiertas (con recomendación)

1. **Ruta pública única.** El plan 21.2 dice `/public/graduation-certificates/{code}`; esta spec usa `/public/certificates/{code}` para servir ambos tipos con el mismo QR. *Recomendación:* ruta única (P4).
2. **¿Ejecutar P2 antes que P3?** Sí: evita +30k de retrabajo (pregunta 14 del plan 23). *Recomendación:* P1 ∥ P2, luego P3.
3. **MIRROR se trata como OFF** hasta que la Épica 19 C5 defina el estado espejo. *Recomendación:* confirmar (ya era la recomendación del plan 23, pregunta 6).
4. **Fin de término del curso.** No pude confirmar con el código leído de qué entidad sale `termEndDate` para `CourseRegularityRule` (`CourseEnrollment` no lo trae, `CourseEnrollment.java:26-61`). *Recomendación:* el implementador busca `findCourseEnrollmentEndDate` (Épica 21) o la fecha de fin de la cursada del curso; si no existe una `api`, crear `CourseEnrollmentTermFinder` en `enrollment.api` y avisar.
5. **Evidencia del "al día" manual:** obligatoria 10..500 caracteres (pregunta 9 del plan). *Recomendación:* obligatoria.
6. **Número de registro correlativo `NNNNNNN/AAAA`** para egreso (separado carreras/cursos) y para regular (pregunta 8). Gabriel dijo sí para egreso; para regular no está decidido. *Recomendación:* sí, con secuencia propia por tipo (V183).
7. **Descarga de regular vencida:** historial sin descarga (pregunta 10). *Recomendación:* sí.
8. **Aviso al alumno:** solo campana, sin mail. *Recomendación:* sí.
9. **Datos que faltan de Gabriel para el PDF real de egreso:** leyenda propia al pie, sello opcional, firmantes con firma escaneada, número de registro/libro/folio del instituto (memoria 30-oct). *Recomendación:* arrancar con `BUILT_IN_V1` sin esos elementos; se cargan por plantilla en P8.
10. **Política de retención por deuda.** No hay verificación legal de la norma sobre retener constancias por deuda en institutos (nota de la investigación de la Épica 23). *Recomendación:* validar con un abogado antes de fijar textos de motivo y de la excepción (P9), no bloquea P1-P5.
11. **Ownership `regular-certificate` y celdas `/me`:** la fila existente `authorization-matrix.csv:204` muestra `ALLOW` para DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR en rutas `/me`; el implementador debe copiar el patrón de una fila `/me` reciente en vez de asumir `DENY`. *Recomendación:* copiar la de `/me/graduation-requests`.
12. **Pagos de matrícula en `COURSE`.** `EnrollmentFeeRequirementScope.CERTIFICATE` hoy se exige por inscripción a carrera; no está decidido si aplica a cursos. *Recomendación:* solo `PROGRAM`.

# Orden de ejecución sugerido (con el reparto de agentes)
1. P1 y P2 en paralelo (no comparten archivos salvo `SecurityConfig.java` y `authorization-matrix.csv`: mergear uno, rebasar el otro).
2. P3 (depende de ambos).
3. P4 y P9 en paralelo.
4. P5.
5. P6, P7, P8a, P8b a demanda (Épica 21).
6. P10 en cuanto haya mockups aprobados.

Concurrencia: máximo 2 agentes con Maven a la vez; `uptime` antes de lanzar; tope de 100k tokens por agente.
