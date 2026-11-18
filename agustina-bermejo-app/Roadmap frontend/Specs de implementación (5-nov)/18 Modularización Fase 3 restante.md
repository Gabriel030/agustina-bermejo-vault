# 18 Modularización Fase 3 restante: plan de implementación (5-nov-2026)

> Medido sobre `origin/develop` @ `7711e138` (4-nov-2026), solo lectura: no se corrió Maven ni ningún test. Todo número de líneas de almacén sale de contar líneas de `backend/src/test/resources/archunit-frozen/*` y `modulith-baseline/*`; el almacén trae entradas obsoletas, así que cada paquete **mide antes y después** (paso 0 de cada checklist) y reporta la ganancia real. Patrón vigente: ADR 0002 y `docs/context/modules.md`. Manual de agentes: `~/.claude/epica18/instrucciones/modulith-playbook.txt` (pegarlo al lanzar).

## 0. Estado y alcance

| Fuera de este plan | Motivo |
|---|---|
| EN CURSO: ciclo `academicstructure<->identity` por `CreateAcademicOfferingCycleService` (rama `refactor/cycle-identity-api`: `ApproveCycleService`, `RejectCycleService`, `CreateAcademicOfferingCycleService`, `AcademicOfferingCycleDrafter`, `AcademicOfferingCycleReviewer`) | Otro agente. No tocar `academicstructure/usecase/cycle/**` ni `academicstructure/service/AcademicOfferingCycle*`. |
| Feriados (`Holiday*`, `BusinessDayCalendar`, `TermScheduleChangeValidator`, `HolidayFinder`) | Otro agente. Se omiten las 2 líneas R7 de academicstructure (`0cd8ebc6`). |
| Billing (461 R1, 147 slices, 15 R2, 8 R3, 6 R6, 11 R7, `COUNT billing` en 6 módulos) | Motor pausado (V2). Los consumidores de billing dentro de enrollment/graduation/announcement se listan en "Preguntas abiertas". |
| Reglas de calidad (Thread.sleep 5, tests con jobs globales 13, Money 20, clientes HTTP 23, `@Transactional` en listener 1, R10 123) | No son límites entre módulos. R10 es la Épica 22. |

### Inventario de lo que queda (educativo, sin billing)

| Almacén | Líneas hoy | Qué es | Paquete |
|---|---|---|---|
| `108fbb70` shared -> features | 18 | `shared.mail` usa `Person`/`InstitutionRepository` de identity; además causa los 7 pares `X<->shared` de `cycles.txt` | P1 |
| `f83657a7` R2 identity | 21 | 6 casos de uso llaman a `RevokeAllSessionsUseCase`/`RequestPasswordResetUseCase` | P2 |
| `c9c4ecf1` R3 identity | 2 | `AuthTokenIssuer` usa `AuthTokens` que vive en `usecase.auth` | P2 |
| `c9c4ecf1` R3 attendance | 16 | `AttendanceExportService` llama a 4 casos de uso | P3 |
| `6f93d0ad` R4 `AttendanceController` | 8 | el controller llama a un `service` | P3 |
| `ffe8da79` R1 announcement | 32 | `CurrentInstructorService`, `Instructor`, `CurrentPersonService`, `Person`, `Student` en casos de uso | P4 |
| `c9c4ecf1` R3 enrollment -> identity | 7 | `ProspectService` llama a casos de uso de identity | P5 |
| `69e301af` R1 attendance | 17 (cross-módulo) | `Instructor`, `SubjectSection`, `CourseSubjectSection`, `Person`, `CurrentPersonService` en casos de uso | P6 |
| `c31757ad` R1 evaluation | 8 | `Person` en `Approve/Reject...SectionEvaluationConfigCommand` | P7 |
| `79b65f22` R1 graduation | 14 (sin billing) | `CurrentPersonService`, `Person`, `Student` | P7 |
| `fc5d46d7` R1 enrollment | 28 (identity, sin billing) | `CurrentPersonService`, `Person`, `Student` | P7 |
| `6f93d0ad` R4 | academicstructure 91, enrollment 77, evaluation 46, identity 7, attendance 8, graduation 4, notification 4 | controllers que llaman a `service`/`repository` | P8 a P12 |
| `modulith-baseline/academicstructure.txt` | 4 líneas + `COUNT billing 2`, `COUNT enrollment 1` | `SubjectSection`/`CourseSubjectSection` -> `EvaluationScheme` | P13 (decisión) |
| `0cd8ebc6` R7 enrollment | 2 | `AdmissionApplicationExpiryPort`, `CourseEnrollmentApplicationCancellationPort` sin implementación en otro módulo | P14 (decisión) |
| R1 por entidad/excepción propia (`identity.entity` 204, `academicstructure.entity` 179, `announcement.entity` 141, `enrollment.entity` 88, `attendance.entity` 93, ...) | ~800 | Casos de uso que usan entidades propias: no es un límite entre módulos | Fuera de Fase 3 (ver Preguntas abiertas) |
| Slice cycles intramódulo (identity 58, attendance 50, academicstructure 25, enrollment 12, evaluation 12, announcement 8) | 165 | Efecto colateral de R2/R3/R4: bajan solos con P2, P3, P5, P8 a P12 | medir |

## 1. Orden y paralelismo

```
Ola 1 (en paralelo, archivos disjuntos):  P1  P2  P3  P4  P5  P7
Ola 2 (tras P3 y P2; en paralelo entre sí): P6  P8  P9  P10  P11  P12
Ola 3 (decisión previa):  P13  P14
```

| Paquete | Tokens est. | Toca (paquetes) | No correr en paralelo con |
|---|---|---|---|
| P1 | 40k | `shared/mail`, `identity/service/IdentityEmailDispatcher` | P2 (ambos tocan tests de identity que mockean `EmailService`: coordinar `SharedMockBeans`) |
| P2 | 70k | `identity/usecase/{auth,person,staff,student}`, `identity/service`, `identity/dto` | P1 (`SharedMockBeans`), P5 (identity/api) solo si P5 edita `SendEmailVerificationService` a la vez: P5 solo AGREGA un archivo en `identity/api` y delega desde `SendEmailVerificationService`, P2 no lo toca |
| P3 | 60k | `attendance/service/AttendanceExportService`, `attendance/usecase/attendance/Export*`, `attendance/controller/AttendanceController` | P6, P11 (mismo controller) |
| P4 | 60k | `announcement/**`, `academicstructure/api` (1 archivo nuevo) | P6 si ambos crean el mismo finder (ver P4 paso 1: lo crea P4; P6 lo consume) |
| P5 | 50k | `enrollment/service/ProspectService`, `identity/api` (1 archivo nuevo) | P8 a P12 de enrollment (P12 toca `ProspectController`) |
| P6 | 70k | `attendance/usecase/**`, `attendance/service/**` | P3, requiere P4 paso 1 |
| P7 | 70k | `evaluation/usecase/sectionevaluationconfig`, `graduation/usecase/graduationrequest`, `enrollment/usecase/{enrollmentfee,programenrollmentapplication}` | P12 (enrollment usecase) |
| P8 a P12 | 90k cada uno | controllers y usecase de un solo módulo | P12 con P5/P7 |

Los almacenes (`archunit-frozen/*`, `modulith-baseline/*`) los tocan todos los paquetes pero solo borrando líneas; el conflicto se resuelve con la INTERSECCIÓN de versiones (playbook sección 2).

---

## P1. `shared.mail` deja de depender de identity

**1. Objetivo y "terminado".** `EmailService` y `BrevoEmailService` reciben solo valores planos y el nombre de institución; `shared` no importa nada de `identity`. Elimina las 18 líneas de `108fbb70` (almacén queda vacío, borrar el archivo y su entrada en `stored.rules`) y los 7 pares `X<->shared` de `cycles.txt` (medir: puede haber otros caminos hacia `shared`).
**2. Prerrequisitos.** Ninguno. Verificar con `grep -rn "backend.identity" backend/src/main/java/com/red_escuela/backend/shared` que solo quedan `shared/mail/EmailService.java` y `BrevoEmailService.java` (el almacén no lista otros).
**3. Checklist.**
1. Medir: `./mvnw -f backend/pom.xml test -Dtest=ModularityTest`; anotar `now N` y el estado de `cycles`.
2. Crear `backend/src/main/java/com/red_escuela/backend/shared/mail/MailRecipient.java`:
```java
package com.red_escuela.backend.shared.mail;

import java.util.Objects;

public record MailRecipient(Long personId, String name, String email) {

    public MailRecipient {
        Objects.requireNonNull(personId, "personId");
        Objects.requireNonNull(name, "name");
        Objects.requireNonNull(email, "email");
    }
}
```
3. Modificar `shared/mail/EmailService.java` (quitar el import de `Person`):
```java
void sendPasswordResetCode(MailRecipient recipient, String institutionName, String code);

void sendEmailVerification(MailRecipient recipient, String institutionName, String verificationLink);
```
(`sendEmailChangeVerification` y `sendEmailChangeNotice` no cambian.)
4. Modificar `shared/mail/BrevoEmailService.java`: eliminar el campo y parámetro `InstitutionRepository`, los imports de `Institution`, `Person`, `InstitutionRepository`; constructor queda `BrevoEmailService(JavaMailSender mailSender, @Value("${app.mail.from-address}") String fromAddress)`; en los dos métodos usar `recipient.email()`, `recipient.name()`, `recipient.personId()` e `institutionName` recibido; borrar el bloque `institutionRepository.findAll()...orElse("Red Escuela")`.
5. Crear `backend/src/main/java/com/red_escuela/backend/identity/service/InstitutionNameResolver.java`:
```java
package com.red_escuela.backend.identity.service;

import com.red_escuela.backend.identity.entity.Institution;
import com.red_escuela.backend.identity.repository.InstitutionRepository;
import org.springframework.stereotype.Service;

@Service
public class InstitutionNameResolver {
    private static final String DEFAULT_NAME = "Red Escuela";

    private final InstitutionRepository institutionRepository;

    public InstitutionNameResolver(InstitutionRepository institutionRepository) {
        this.institutionRepository = institutionRepository;
    }

    public String resolveInstitutionName() {
        return institutionRepository.findAll().stream().findFirst().map(Institution::getName).orElse(DEFAULT_NAME);
    }
}
```
6. Modificar `identity/service/IdentityEmailDispatcher.java`: inyectar `InstitutionNameResolver`; en `onPasswordResetCodeIssued` y `onEmailVerificationIssued` construir `new MailRecipient(person.getId(), person.getName(), person.emailValue())` y llamar `emailService.sendPasswordResetCode(recipient, institutionNameResolver.resolveInstitutionName(), event.code())` (idem verificación). `onEmailChangeRequested` no cambia.
7. Modificar tests: `backend/src/test/java/com/red_escuela/backend/shared/mail/NoOpEmailService.java` (nuevas firmas), `shared/mail/BrevoEmailServiceCircuitTest.java:74` (constructor nuevo), `identity/IdentityEmailDispatcherDedupeIntegrationTest.java`, `identity/usecase/auth/PasswordResetEmailAfterCommitTest.java`, `identity/usecase/auth/ClockDrivenAuthFlowTest.java`, `service/PasswordResetTest.java`, `architecture/NotificationDeliveryBoundaryTest.java`, `testsupport/SharedMockBeans.java`, `shared/event/EventPublicationRegistryTest.java` (cada uno referencia `EmailService`: ajustar `verify(...)`).
8. Borrar `archunit-frozen/108fbb70-cf71-4546-aea8-c5746ae03c7c` y su línea en `stored.rules`; quitar de `modulith-baseline/cycles.txt` los pares `*<->shared` que `ModularityTest` ya no reporte.
**4. Tests.**
- `BrevoEmailServiceCircuitTest` (existente, ajustar constructor): sin cambios de aserción.
- Nuevo `identity/service/InstitutionNameResolverTest.returnsDefaultNameWhenNoInstitutionExists` (arrange: repo mock `findAll()` vacío; act: `resolveInstitutionName()`; assert: `"Red Escuela"`) y `returnsFirstInstitutionName`.
- `IdentityEmailDispatcherDedupeIntegrationTest` (existente): assert sigue contando un envío por evento.
**5. Comandos.**
```
backend/dev-test BrevoEmailServiceCircuitTest,InstitutionNameResolverTest,IdentityEmailDispatcherDedupeIntegrationTest,PasswordResetEmailAfterCommitTest,PasswordResetTest
backend/dev-test ModularityTest,ArchitectureTest,QualityRulesTest,ModulePatternRulesTest,ViolationSnapshotTest
```
**6. Archivos que toca.** `shared/mail/*`, `identity/service/IdentityEmailDispatcher`, tests de arriba.
**7. Riesgos.** (a) `ModularityTest` podría seguir mostrando `X<->shared` por otra arista que ArchUnit no ve (SQL, anotaciones): mitigar midiendo y dejando solo las líneas que persistan. (b) Perder el contenido de los mails: mitigar con una aserción de que el HTML contiene nombre de institución y de persona (test de `BrevoEmailService` con `JavaMailSender` mock capturando el `MimeMessage`).

---

## P2. identity: casos de uso dejan de llamarse entre sí; `AuthTokens` sale de `usecase`

**1. Objetivo y "terminado".** Ningún caso de uso de identity depende de otro; `AuthTokenIssuer` no depende de `usecase`. Elimina 21 líneas R2 (`f83657a7`, las de identity; el archivo queda con las 16 de billing) y 2 R3 (`c9c4ecf1`, las de `AuthTokenIssuer`); además baja parte de las 58 de slice cycles de identity (`84a37be8`: hoy 14 líneas mencionan `AuthTokens`/`AuthTokenIssuer`).
**2. Prerrequisitos.** Ninguno. Medir antes.
**3. Checklist.**
1. Crear `identity/service/SessionRevoker.java` (el cuerpo de `RevokeAllSessionsService`):
```java
package com.red_escuela.backend.identity.service;

import com.red_escuela.backend.identity.entity.Person;
import com.red_escuela.backend.identity.entity.RefreshToken;
import com.red_escuela.backend.identity.repository.RefreshTokenRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class SessionRevoker {
    private final RefreshTokenRepository refreshTokenRepository;

    public SessionRevoker(RefreshTokenRepository refreshTokenRepository) {
        this.refreshTokenRepository = refreshTokenRepository;
    }

    @Transactional
    public void revokeAllSessions(Person person) {
        List<RefreshToken> tokens = refreshTokenRepository.findByPerson(person);
        tokens.forEach(token -> token.setRevoked(true));
        refreshTokenRepository.saveAll(tokens);
    }
}
```
2. Modificar `identity/usecase/person/RevokeAllSessionsService.java`: inyecta `SessionRevoker` y su `revokeAll(Person)` hace `sessionRevoker.revokeAllSessions(person)`; quitar `@Transactional` y los imports de `RefreshToken`/`RefreshTokenRepository`.
3. Modificar los 4 consumidores de `RevokeAllSessionsUseCase` reemplazando campo, parámetro de constructor e invocación por `SessionRevoker sessionRevoker` / `sessionRevoker.revokeAllSessions(person)`: `identity/usecase/auth/ResetPasswordService.java:48`, `identity/usecase/person/ChangeOwnPasswordService.java`, `identity/usecase/staff/WithdrawStaffService.java:41`, `identity/usecase/student/WithdrawStudentService.java`.
4. Modificar los 3 consumidores de `RequestPasswordResetUseCase` para inyectar `PasswordResetCodeRequester` (ya existe en `identity/service`) y llamar `passwordResetCodeRequester.requestPasswordResetCode(email)`: `identity/usecase/staff/CreateStaffService.java:76`, `identity/usecase/staff/ResetStaffPasswordService.java:38`, `identity/usecase/student/ResetStudentPasswordService.java:24`.
5. Mover `identity/usecase/auth/AuthTokens.java` a `identity/dto/AuthTokens.java` (mismo record, paquete `com.red_escuela.backend.identity.dto`); actualizar imports en `AuthResponse`, `AuthController`, `AuthTokenIssuer`, `RegisterService`, `RegisterUseCase`, `RegisterWithGoogleService/UseCase`, `RefreshTokenService/UseCase`, `LoginService/UseCase`, `LoginWithGoogleService/UseCase`. Cuidado: no crear ciclo `dto` <-> `entity` (el record no importa entidades).
6. Actualizar tests que construyen estos servicios a mano (buscar `new ResetPasswordService(`, `new ChangeOwnPasswordService(`, `new WithdrawStaffService(`, `new WithdrawStudentService(`, `new CreateStaffService(`, `new ResetStaffPasswordService(`, `new ResetStudentPasswordService(` en `backend/src/test/java`) y los imports de `AuthTokens`.
7. Almacenes: borrar las 21 líneas identity de `f83657a7`; borrar las 2 líneas `AuthTokenIssuer` de `c9c4ecf1`; bajar a mano `84a37be8` solo las líneas que ArchUnit deje de reportar (regla "pares nuevos = 0").
**4. Tests.**
- Nuevo `identity/service/SessionRevokerTest.marksEveryRefreshTokenOfThePersonAsRevoked` (arrange: repo mock con 2 tokens; act: `revokeAllSessions(person)`; assert: ambos `isRevoked()` y `saveAll` invocado con la lista).
- Existentes ajustados (firmas): los tests de los 7 servicios del paso 6; sus aserciones no cambian salvo `verify(sessionRevoker).revokeAllSessions(person)` / `verify(passwordResetCodeRequester).requestPasswordResetCode(email)`.
**5. Comandos.**
```
backend/dev-test SessionRevokerTest,ResetPasswordServiceTest,WithdrawStaffServiceTest,WithdrawStudentServiceTest,CreateStaffServiceTest,ResetStaffPasswordServiceTest,ResetStudentPasswordServiceTest
backend/dev-test ModularityTest,ArchitectureTest,QualityRulesTest,ModulePatternRulesTest,ViolationSnapshotTest,OpenApiSnapshotTest
```
(los nombres de los tests existentes de servicios son los homónimos: confirmar con `ls backend/src/test/java/.../identity/usecase`.)
**6. Archivos que toca.** `identity/{usecase,service,dto,controller/AuthController}` y sus tests.
**7. Riesgos.** (a) `RevokeAllSessionsService` pierde `@Transactional` y los casos de uso que lo invocaban dependían de su transacción: `SessionRevoker` lleva su `@Transactional` (REQUIRED, se une a la del llamador). (b) Cambiar el paquete de `AuthTokens` rompe `OpenApiSnapshotTest` si el DTO aparece en la spec: correrlo; el snapshot usa el nombre simple, no debería cambiar. (c) `RevokeAllSessionsUseCase`/`RequestPasswordResetUseCase` siguen existiendo para sus controllers: no borrarlos.

---

## P3. attendance: exportación de asistencia sin servicio que llama casos de uso

**1. Objetivo y "terminado".** El controller llama a dos casos de uso de exportación nuevos; `AttendanceExportService` (renderizado PDF/XLSX) depende solo de especialistas. Elimina 16 líneas R3 (`c9c4ecf1`), 8 líneas R4 (`6f93d0ad`, las de `AttendanceController` hacia `AttendanceExportService`) y las 16 líneas de `45da8e85` que mencionan la clase (slice cycles).
**2. Prerrequisitos.** Ninguno. Medir antes.
**3. Checklist.**
1. Modificar `attendance/service/AttendanceExportService.java`: reemplazar los 4 campos `Get*UseCase` por `AttendanceSectionAccess sectionAccess`, `AttendanceHistoryBuilder historyBuilder`, `SectionRosterBuilder rosterBuilder`; borrar los 4 imports de `usecase.attendance`. Constructor: `AttendanceExportService(AttendanceSectionAccess sectionAccess, AttendanceHistoryBuilder historyBuilder, SectionRosterBuilder rosterBuilder)`. Cuerpo de los dos métodos públicos:
```java
public ExportedFile exportProgramSection(
        Long sectionId, Long instructorIdIfDocente, String scope, String format, LocalDate classDate) {
    sectionAccess.requireProgramSectionExists(sectionId);
    sectionAccess.requireOwnProgramSectionIfInstructorGiven(sectionId, instructorIdIfDocente);
    Table table = buildTable(scope, classDate,
            () -> historyBuilder.buildForProgramSection(sectionId),
            () -> rosterBuilder.sortByAbsences(rosterBuilder.buildForProgramSection(sectionId), null));
    return generate(table, scope, format);
}
```
y el espejo `exportCourseSection` con `requireCourseSectionExists`/`requireOwnCourseSectionIfInstructorGiven`/`buildForCourseSection` (confirmar los nombres exactos en `AttendanceSectionAccess` y `SectionRosterBuilder` antes de pegar: `GetCourseSectionAbsenceReportService` los usa).
2. Crear en `attendance/usecase/attendance/`: `ExportProgramSectionAttendanceCommand.java`, `ExportProgramSectionAttendanceUseCase.java`, `ExportProgramSectionAttendanceService.java` y el trío espejo `ExportCourseSectionAttendance*`:
```java
public record ExportProgramSectionAttendanceCommand(
        Long sectionId, Long instructorIdIfDocente, String scope, String format, LocalDate classDate) {
}

public interface ExportProgramSectionAttendanceUseCase {
    AttendanceExportService.ExportedFile export(ExportProgramSectionAttendanceCommand command);
}

@UseCase
public class ExportProgramSectionAttendanceService implements ExportProgramSectionAttendanceUseCase {
    private final AttendanceExportService exportService;

    public ExportProgramSectionAttendanceService(AttendanceExportService exportService) {
        this.exportService = exportService;
    }

    @Override
    public AttendanceExportService.ExportedFile export(ExportProgramSectionAttendanceCommand command) {
        return exportService.exportProgramSection(command.sectionId(), command.instructorIdIfDocente(),
                command.scope(), command.format(), command.classDate());
    }
}
```
3. Modificar `attendance/controller/AttendanceController.java:87,110,131,278,286`: reemplazar el campo `AttendanceExportService` por los dos `Export*UseCase`; `toPdfResponse` recibe `AttendanceExportService.ExportedFile` (tipo de `service`, ya lo usa; no es dependencia de `service` prohibida para R4 si se mueve el record: para dejar R4 en cero **mover** `ExportedFile` a `attendance/dto/ExportedAttendanceFile.java` con los mismos 3 campos y actualizar `AttendanceExportService`, los dos casos de uso, el controller y el test).
4. Modificar `backend/src/test/java/.../attendance/service/AttendanceExportServiceTest.java`: constructor `new AttendanceExportService(sectionAccess, historyBuilder, rosterBuilder)`; reemplazar los 4 `@Mock` de casos de uso por 3 mocks; los `when(programHistory.get(...))` pasan a `when(historyBuilder.buildForProgramSection(SECTION_ID))` y los reportes a `when(rosterBuilder.sortByAbsences(...))`.
5. Almacenes: borrar las 16 líneas de `c9c4ecf1`, las 8 de `6f93d0ad`, las de `45da8e85` que ArchUnit deje de reportar.
**4. Tests.**
- `AttendanceExportServiceTest.exportsProgramSectionAfterCheckingTheInstructorOwnsTheSection` (arrange: `sectionAccess` mock, `historyBuilder` devuelve historia de 2 alumnos; act: `exportProgramSection(5L, 9L, "history", "xlsx", null)`; assert: `verify(sectionAccess).requireOwnProgramSectionIfInstructorGiven(5L, 9L)` y el XLSX tiene 2 filas) y su espejo de comisión.
- `AttendanceExportServiceTest.rejectsUnknownScopeBeforeBuildingAnything` (existente en spirit: assert `IllegalArgumentException`, `verifyNoInteractions(rosterBuilder)`).
- Nuevo `ExportProgramSectionAttendanceServiceTest.delegatesTheCommandFieldsToTheExportService` (arrange: mock `exportService`; act: `export(command)`; assert: se invoca con los 5 argumentos del comando).
**5. Comandos.**
```
backend/dev-test AttendanceExportServiceTest,ExportProgramSectionAttendanceServiceTest,ExportCourseSectionAttendanceServiceTest
backend/dev-test ModularityTest,ArchitectureTest,QualityRulesTest,ModulePatternRulesTest,ViolationSnapshotTest,OpenApiSnapshotTest,AuthorizationMatrixTest
```
**6. Archivos que toca.** `attendance/controller/AttendanceController`, `attendance/service/AttendanceExportService`, `attendance/usecase/attendance/Export*` (6 archivos nuevos), `attendance/dto`. No correr con P6 ni con ningún paquete que edite `AttendanceController`.
**7. Riesgos.** (a) Se pierde la validación de acceso: hoy la hacen los `Get*Service`; mitigar copiándola al servicio de exportación (paso 1) y con el test de ownership. (b) El endpoint cambia de contrato si cambia el record: no cambia, `ExportedAttendanceFile` mantiene `content, filename, contentType`. (c) El `GetXxxUseCase` se sigue usando en otros controllers: no borrarlos.

---

## P4. announcement: casos de uso sin `CurrentInstructorService` ni entidades de otros módulos

**1. Objetivo y "terminado".** Los 7 casos de uso de announcement que hoy importan `academicstructure.service.CurrentInstructorService` y `academicstructure.entity.Instructor`, más los que importan `Person`/`Student`/`CurrentPersonService`, dejan de importar cualquier tipo de otro módulo. Elimina hasta 32 líneas R1 de `ffe8da79` (29 por `CurrentInstructorService`/`Instructor`, 3 por `CurrentPersonService`; medir).
**2. Prerrequisitos.** Ninguno. Medir antes. Este paquete **crea** `CurrentInstructorIdFinder` en `academicstructure.api` (lo reutiliza P6).
**3. Checklist.**
1. Crear `backend/src/main/java/com/red_escuela/backend/academicstructure/api/CurrentInstructorIdFinder.java`:
```java
package com.red_escuela.backend.academicstructure.api;

import com.red_escuela.backend.academicstructure.service.CurrentInstructorService;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
@Transactional(readOnly = true)
public class CurrentInstructorIdFinder {
    private final CurrentInstructorService currentInstructorService;

    public CurrentInstructorIdFinder(CurrentInstructorService currentInstructorService) {
        this.currentInstructorService = currentInstructorService;
    }

    public Long currentInstructorId() {
        return currentInstructorService.resolveCurrentInstructor().getId();
    }
}
```
(`api` puede depender de `service`; lo inverso no. Ver trampa de ciclos en el playbook.)
2. Modificar `announcement/service/SectionMembership.java`: inyectar `CurrentInstructorIdFinder` y agregar
```java
public void requireCurrentInstructorOf(SectionType sectionType, Long sectionId) {
    requireInstructorOf(sectionType, sectionId, currentInstructorIdFinder.currentInstructorId());
}
```
(usar el tipo real del primer parámetro de `requireInstructorOf`: leerlo en el archivo.)
3. En cada uno de estos casos de uso eliminar campo/constructor/import de `CurrentInstructorService` y `Instructor`, y reemplazar las dos líneas `Instructor instructor = ...; sectionMembership.requireInstructorOf(a, b, instructor.getId());` por `sectionMembership.requireCurrentInstructorOf(a, b);`: `announcement/usecase/announcement/CreateAnnouncementService.java:47`, `DeleteAnnouncementService.java:46`, `ListAnnouncementRecipientsService.java:38`, `ListSectionAnnouncementsService.java:30`, `UpdateAnnouncementService.java` (leer: usa `Student` además), `announcement/usecase/audience/ListAudienceSegmentsService.java:33`, `PreviewAudienceService.java:40`.
4. `ListMyAnnouncementsService` (usa `CurrentPersonService` + `Person`) y `UpdateAnnouncementService` (usa `Student`): leer el cuerpo; mover el acceso a un especialista de `announcement.service` (`AnnouncementViewer.currentPersonId()` apoyado en `identity.api.CurrentActorFinder.currentPersonId()` que ya existe; si necesita `Student`, usar `currentStudentId()`), y que el caso de uso reciba solo ids.
5. Actualizar tests que construyen estos servicios o mockean `CurrentInstructorService` (`grep -rln "CurrentInstructorService" backend/src/test/java/com/red_escuela/backend/announcement`).
6. Borrar de `ffe8da79` las líneas que ArchUnit deje de reportar; bajar `COUNT` si cambió `announcement.txt` (hoy `COUNT billing 8`, no es de este paquete).
**4. Tests.**
- Nuevo `announcement/service/SectionMembershipTest.requireCurrentInstructorOfDelegatesWithTheResolvedInstructorId` (arrange: finder devuelve 7L; act: `requireCurrentInstructorOf(type, 3L)`; assert: se valida membresía con instructorId 7L) y `rejectsWhenCurrentInstructorDoesNotTeachTheSection` (assert: propaga la excepción existente).
- Nuevo `academicstructure/api/CurrentInstructorIdFinderTest.returnsTheIdOfTheResolvedInstructor`.
- Existentes ajustados: tests unitarios de los 7 servicios (reemplazar mock de `CurrentInstructorService` por `SectionMembership`).
**5. Comandos.**
```
backend/dev-test SectionMembershipTest,CurrentInstructorIdFinderTest,CreateAnnouncementServiceTest,DeleteAnnouncementServiceTest
backend/dev-test ModularityTest,ArchitectureTest,QualityRulesTest,ModulePatternRulesTest,ViolationSnapshotTest
```
**6. Archivos que toca.** `announcement/**`, 1 archivo nuevo en `academicstructure/api` (no coincide con feriados ni ciclos).
**7. Riesgos.** (a) Cambio de comportamiento si el usuario no es instructor: la excepción sigue siendo `InstructorNotFoundException`; cubrir con test. (b) `academicstructure.api` -> `academicstructure.service` ya hay precedente; confirmar que `ArchitectureTest` no lo reporta. (c) Orden de validación: `requireInstructorOf` antes se evaluaba tras resolver el instructor; mantener el orden.

---

## P5. enrollment: `ProspectService` sin casos de uso de identity

**1. Objetivo y "terminado".** `ProspectService` usa solo especialistas de `identity.api`. Elimina 7 líneas R3 de `c9c4ecf1` (las de `ProspectService`; la línea de `CourseEnrollmentApplicationService` -> billing queda).
**2. Prerrequisitos.** Ninguno. Medir antes.
**3. Checklist.**
1. Crear `identity/api/EmailVerificationSender.java` con el cuerpo de `SendEmailVerificationService.sendVerification` (leer `identity/usecase/emailverification/SendEmailVerificationService.java:36-end` y moverlo tal cual):
```java
package com.red_escuela.backend.identity.api;

@Component
public class EmailVerificationSender {
    public EmailVerificationSender(StudentRepository studentRepository, EmailVerificationTokenRepository tokenRepository,
            ApplicationEventPublisher eventPublisher, @Value("${app.frontend.base-url}") String frontendBaseUrl) { ... }

    @Transactional
    public void sendVerificationToStudent(Long studentId) { ... }
}
```
2. Modificar `identity/usecase/emailverification/SendEmailVerificationService.java`: inyecta `EmailVerificationSender` y `sendVerification(Long)` delega (sin `@Transactional` propio, ver D4).
3. Modificar `enrollment/service/ProspectService.java:3-4,37-38,44-45,52-53,65,79,114`: reemplazar `RequestPasswordResetUseCase` por `com.red_escuela.backend.identity.api.PasswordResetCodeIssuer` (existe: `issuePasswordResetCode(String email)`) y `SendEmailVerificationUseCase` por `EmailVerificationSender`.
4. Ajustar `backend/src/test/java/.../enrollment/service/ProspectServiceTest*` (buscar con `grep -rln "ProspectService" backend/src/test/java`).
5. Almacén: borrar las 7 líneas.
**4. Tests.**
- Nuevo `identity/api/EmailVerificationSenderTest.publishesVerificationEventWithTokenForTheStudentPerson` y `throwsStudentNotFoundWhenStudentDoesNotExist` (arrange/act/assert espejo de lo que ya cubra el test de `SendEmailVerificationService`; moverlo).
- `ProspectServiceTest.createProspectSendsVerificationThroughTheIdentityApi`, `confirmRequestsPasswordResetCodeThroughTheIdentityApi`.
**5. Comandos.**
```
backend/dev-test EmailVerificationSenderTest,ProspectServiceTest,SendEmailVerificationServiceTest
backend/dev-test ModularityTest,ArchitectureTest,QualityRulesTest,ModulePatternRulesTest,ViolationSnapshotTest
```
**6. Archivos que toca.** `enrollment/service/ProspectService`, `identity/api/EmailVerificationSender` (nuevo), `identity/usecase/emailverification/SendEmailVerificationService`. No correr con P12 si éste cambia `ProspectController`.
**7. Riesgos.** (a) `@Transactional` y eventos: el envío publica `EmailVerificationIssuedEvent` (listener asíncrono); mantener la transacción en el especialista. (b) El método `issuePasswordResetCode` es silencioso si el mail no existe: igual que hoy.

---

## P6. attendance: casos de uso sin entidades de academicstructure ni identity

**1. Objetivo y "terminado".** Los casos de uso de attendance no importan `Instructor`, `SubjectSection`, `CourseSubjectSection`, `Person` ni `CurrentPersonService`. Elimina hasta 17 líneas de `69e301af` (medir).
**2. Prerrequisitos.** P4 paso 1 (`CurrentInstructorIdFinder`) mergeado; P3 mergeado (mismo paquete `attendance`).
**3. Checklist.**
1. Medir; `grep -n "academicstructure\|identity" backend/src/main/java/com/red_escuela/backend/attendance/usecase -r`.
2. Casos de uso con `Instructor`/`SubjectSection`/`CourseSubjectSection` (`CancelCourseSectionClassSessionService`, `CancelProgramSectionClassSessionService`, `LoadCourseSectionAttendanceService`, `LoadProgramSectionAttendanceService`): mover la resolución a `attendance/service/AttendanceSectionAccess` (ya existe) con métodos que reciben el id y devuelven valores planos; usar `CurrentInstructorIdFinder` donde el caso de uso hoy tiene `Instructor instructor` (el controller sigue resolviendo `Instructor` con `CurrentInstructorService`, permitido por la excepción de R4; el comando pasa `instructorId`).
3. `ApproveAttendanceJustificationService`, `JustifyAttendanceService:43`, `RejectAttendanceJustificationService`, `ApproveAttendanceChangeRequestService`, `RejectAttendanceChangeRequestService`: crear `attendance/service/AttendanceActorResolver`:
```java
@Service
public class AttendanceActorResolver {
    private final CurrentActorFinder currentActorFinder;

    public AttendanceActorResolver(CurrentActorFinder currentActorFinder) {
        this.currentActorFinder = currentActorFinder;
    }

    public Person currentActor() {
        return currentActorFinder.currentPerson();
    }
}
```
y reemplazar `currentPersonService.resolveCurrentPerson()` por `attendanceActorResolver.currentActor()`; el caso de uso asigna a una variable sin tipo importado solo si `Person` no hace falta: si el caso de uso hace `entity.setJustifiedBy(person)`, mover esa asignación a un especialista (`AttendanceJustificationRecorder.markJustifiedByCurrentActor(attendance)`).
4. Ajustar tests de esos 8 servicios.
5. Borrar de `69e301af` las líneas que dejen de reportarse.
**4. Tests.** `AttendanceActorResolverTest.returnsTheCurrentPersonFromTheIdentityApi`; en los servicios ajustados, `JustifyAttendanceServiceTest.recordsTheCurrentActorAsJustifier` (assert: `attendance.getJustifiedBy()` es la persona devuelta por el resolver).
**5. Comandos.**
```
backend/dev-test AttendanceActorResolverTest,JustifyAttendanceServiceTest,LoadProgramSectionAttendanceServiceTest,CancelCourseSectionClassSessionServiceTest
backend/dev-test ModularityTest,ArchitectureTest,QualityRulesTest,ModulePatternRulesTest,ViolationSnapshotTest,AuthorizationMatrixTest
```
**6. Archivos que toca.** `attendance/usecase/**`, `attendance/service/**`.
**7. Riesgos.** Cambio sutil de autoría (quién justifica): cubrir con IT existente de justificaciones (`grep -rl "Justif" backend/src/test`) corriéndola completa. Si un caso de uso necesita un `Instructor` para algo más que el id, parar y reportar (no inventar API).

---

## P7. evaluation, graduation y enrollment: actor actual sin `Person` en casos de uso

**1. Objetivo y "terminado".** `Approve/RejectSectionEvaluationConfigCommand` dejan de llevar `Person`; los casos de uso de graduation y enrollment (identity) dejan de importar `CurrentPersonService`/`Person`/`Student`. Elimina hasta 8 (evaluation, `c31757ad`) + 14 (graduation, `79b65f22`, sin las de billing) + 28 (enrollment, `fc5d46d7`, sin las de billing) líneas R1.
**2. Prerrequisitos.** Ninguno.
**3. Checklist.**
1. Medir.
2. evaluation: crear `evaluation/service/SectionEvaluationConfigReviewer.java`:
```java
@Service
public class SectionEvaluationConfigReviewer {
    private final CurrentActorFinder currentActorFinder;

    public SectionEvaluationConfigReviewer(CurrentActorFinder currentActorFinder) {
        this.currentActorFinder = currentActorFinder;
    }

    public void markReviewedByCurrentActor(SectionEvaluationConfig config, SectionEvaluationConfigStatus status) {
        config.setStatus(status);
        config.setReviewedBy(currentActorFinder.currentPerson());
        config.setReviewedAt(ApplicationTime.now());
    }
}
```
Modificar `ApproveSectionEvaluationConfigCommand`/`RejectSectionEvaluationConfigCommand` a `(Long sectionId)` / `(Long sectionId, String reason)` (leer el real), los dos servicios (`...:47-50` usan `command.actor()`) y los controllers `MeSectionEvaluationConfigController`/`SectionEvaluationConfigController` que construyen los comandos (quitan `actor`); los tests que usan `new ApproveSectionEvaluationConfigCommand(` (buscar con `grep -rn "SectionEvaluationConfigCommand(" backend/src`).
3. graduation: en `ApproveGraduationRequestService`, `RejectGraduationRequestService:47`, `VerifyGraduationRequestDebtService` reemplazar `currentPersonService.resolveCurrentPerson()` por un nuevo especialista `graduation/service/GraduationDecisionRecorder.recordDecision(request, status)` que usa `CurrentActorFinder`. No tocar lo de billing (`InvoiceQueryService`, `PendingDebtException`: ver Preguntas abiertas).
4. enrollment (identity): `GrantEnrollmentFeeExemptionService`, `RequestDirectorApprovalService`, `RevokeEnrollmentFeeExemptionService` (CurrentPersonService) y `Approve/Reject/RequestProgramEnrollmentApplication{Command,Service}` (Person/Student en comandos): mismo patrón; el comando pasa a llevar `Long studentId`/ids y un especialista de `enrollment.service` obtiene la `Person` con `CurrentActorFinder` y `identity.api.StudentFinder`. Dejar fuera las líneas de `GrantEnrollmentFeeExemptionService` por billing.
5. Ajustar tests. Borrar las líneas dejadas de reportar.
**4. Tests.** `SectionEvaluationConfigReviewerTest.stampsStatusReviewerAndTimestamp` (arrange: finder -> persona 3; clock fijo; act; assert los 3 campos); `ApproveSectionEvaluationConfigServiceTest.approvesPendingConfigAndPublishesTheApprovedEvent` (existente, ajustar); `GraduationDecisionRecorderTest.recordsTheCurrentActorAsDecider`.
**5. Comandos.**
```
backend/dev-test SectionEvaluationConfigReviewerTest,ApproveSectionEvaluationConfigServiceTest,GraduationDecisionRecorderTest
backend/dev-test ModularityTest,ArchitectureTest,QualityRulesTest,ModulePatternRulesTest,ViolationSnapshotTest,OpenApiSnapshotTest,AuthorizationMatrixTest
```
**6. Archivos que toca.** `evaluation/{usecase/sectionevaluationconfig,service,controller}`, `graduation/{usecase/graduationrequest,service}`, `enrollment/usecase/{enrollmentfee,programenrollmentapplication}`. No correr con P12 (enrollment usecase) ni P10 (controllers de evaluation).
**7. Riesgos.** (a) Tres módulos en un paquete: partir en P7a evaluation, P7b graduation, P7c enrollment si el implementador pasa de 100k. (b) Cambiar firmas de comandos rompe tests de controller: correr `AuthorizationMatrixTest` y el snapshot OpenAPI.

---

## P8 a P12. R4: controllers que llaman a `service` o `repository` (receta común)

**Objetivo común.** Cada controller depende solo de `*UseCase` de su módulo (más `CurrentPersonService`, `CurrentStudentService`, `CurrentInstructorService`). Cada método de controller que hoy llama a un `service`/`repository` pasa a llamar a un caso de uso nuevo que delega en ese `service`.

**Receta por método (pegar y repetir):**
1. Crear `<modulo>/usecase/<subdominio>/<Verbo><Objeto>UseCase.java`, `<Verbo><Objeto>Service.java` (`@UseCase`) y, si hay más de 1 parámetro, `<Verbo><Objeto>Command.java`:
```java
public interface SubmitSubjectForApprovalUseCase {
    Subject submitForApproval(Long subjectId);
}

@UseCase
public class SubmitSubjectForApprovalService implements SubmitSubjectForApprovalUseCase {
    private final SubjectService subjectService;

    public SubmitSubjectForApprovalService(SubjectService subjectService) {
        this.subjectService = subjectService;
    }

    @Override
    public Subject submitForApproval(Long subjectId) {
        return subjectService.submitForApproval(subjectId);
    }
}
```
Sin `@Transactional` (D4: lo declara el especialista; si el `service` no lo declara hoy, no agregarlo: comportamiento idéntico).
2. En el controller reemplazar `xxxService.metodo(...)` por `xxxUseCase.metodo(...)`, el campo y el constructor.
3. Agrupar casos de uso por subdominio en subpaquetes de `usecase` (`academicstructure/usecase/subject`, ...). R1 acepta `service`, `repository`, `dto`, `domain`, `policy`, `events`, `usecase`.
4. Test por caso de uso: `<Servicio>Test.delegatesToTheSpecialist` (arrange: mock del service; act; assert: mismo resultado y `verify`). Para evitar ~90 tests de una línea: **un solo test parametrizado por módulo** `<Modulo>PassThroughUseCasesTest` NO es admisible (oculta cobertura); en cambio el contrato de cada controller ya lo cubren los IT/Karate existentes: correrlos completos y exigir cero cambios en ellos. Agregar un test unitario solo donde el caso de uso aporte lógica (validación, mapeo de comando).
5. Si el controller usa `XRepository` directamente (`InstructorController`, `StudentDocumentController`, `InstitutionController`, `ProgramEnrollmentApplicationController`): crear primero un finder en `service/` (`InstructorLister`) y el caso de uso lo usa.

**Cantidad de métodos:** el almacén cuenta ~3 líneas por método (constructor, campo, llamada); el número de casos de uso nuevos es ~líneas/3 salvo constructor+campo compartidos. Medir con `grep -c "Service\." <Controller>.java`.

| Paquete | Controllers (líneas R4 en `6f93d0ad`) | Líneas | Prerrequisito | Conflicto |
|---|---|---|---|---|
| P8 academicstructure A | `SubjectController` 11, `SubjectSectionController` 11, `CourseSubjectController` 8, `ElectiveGroupController` 9, `ProgramSubjectController` 14 | 53 | ninguno (no tocan cycle ni Holiday) | P9 |
| P9 academicstructure B | `CourseController` 12 (incluye `CourseEnrollmentService` de enrollment y `billing.dto.CoursePricingResponse`: ver Preguntas abiertas), `CourseSectionController` 11, `ProgramController` 9, `InstructorController` 3, `MeTeachingSectionController` 3 | 38 | ninguno | P8 |
| P10 evaluation | `EvaluationSchemeController` 6, `ExamBoardController` 10, `ExamBoardRegistrationController` 5, `GradeItemController` 6, `MeExamBoardRegistrationController` 12, `MeSectionEvaluationConfigController` 4, `SectionEvaluationConfigController` 3 | 46 | P7 paso 2 (mismo controller de config) | P7 |
| P11 identity, notification, graduation, attendance | `InstitutionController` 3, `StaffController` 4, `MeNotificationController` 4, `MeCertificateController` 4, `AttendanceController` 8 (los 8 los resuelve P3) | 15 + 8 | P3 para attendance | P2, P3 |
| P12 enrollment | `CourseEnrollmentController` 12, `CourseSectionEnrollmentController` 4, `EnrollmentFeeController` 3, `MeEnrollmentController` 18, `ProgramEnrollmentApplicationController` 9, `ProgramEnrollmentController` 14, `ProspectController` 8, `StudentDocumentController` 3, `SubjectSectionEnrollmentController` 6 | 77 | P5, P7c | P5, P7 |

Cada paquete: medir, aplicar la receta controller a controller (un commit lógico por controller dentro del mismo PR), ajustar tests de controller (`@WebMvcTest` o `MockMvc`) que inyectan el `Service` mockeado, borrar de `6f93d0ad` las líneas dejadas de reportar. Comandos:
```
backend/dev-test <ControllerTest1>,<ControllerTest2>
backend/dev-test ModularityTest,ArchitectureTest,QualityRulesTest,ModulePatternRulesTest,ViolationSnapshotTest,OpenApiSnapshotTest,AuthorizationMatrixTest
```
(`OpenApiSnapshotTest` y `AuthorizationMatrixTest` obligatorios: se tocan controllers.) **Riesgo común:** un caso de uso que delega una llamada con múltiples argumentos puede reordenar parámetros: mitigar con comandos tipados y IT completos del controller. **Riesgo de volumen:** P12 supera 100k; partir en P12a (`MeEnrollmentController`, `StudentDocumentController`, `ProspectController`) y P12b (el resto).

---

## P13. academicstructure -> evaluation por `EvaluationScheme` (requiere decisión)

**1. Objetivo.** Eliminar las 4 líneas de `academicstructure.txt` y el par de ciclo `academicstructure<->evaluation`. Las referencias son `SubjectSection.evaluationScheme` y `CourseSubjectSection.evaluationScheme` (@ManyToOne a `evaluation.entity.EvaluationScheme`) y su uso en `CourseSectionService` y `SubjectSectionService`.
**2. Prerrequisito.** Decidir pregunta abierta 1 (cambiar el mapeo es tocar el modelo JPA, vetado por el playbook salvo decisión).
**3. Checklist (opción recomendada, sin migración).**
1. Medir; en `SubjectSection` y `CourseSubjectSection` reemplazar `@ManyToOne EvaluationScheme evaluationScheme` por `@Column(name = "<columna actual>") private Long evaluationSchemeId;` (leer el `@JoinColumn` real para conservar nombre; sin migración Flyway).
2. `CourseSectionService`/`SubjectSectionService`: reemplazar la carga de la entidad por `evaluation.api.SectionEvaluationSchemeFinder` (existe) o `EvaluationSchemeSummary`; revisar toda query JPQL/`join fetch` que navegue `evaluationScheme.` (`grep -rn "evaluationScheme" backend/src/main`).
3. Actualizar DTOs de respuesta que leen `section.getEvaluationScheme()`.
**4. Tests.** `SubjectSectionServiceTest.assignsEvaluationSchemeById` y su espejo; IT existente de secciones corriendo completo; `ModularityTest` debe mostrar 0 líneas academicstructure -> evaluation.
**5. Comandos.** Los de P8 más `backend/dev-test SubjectSectionServiceTest,CourseSectionServiceTest`.
**6. Toca.** `academicstructure/entity`, `academicstructure/service`: no correr con P8/P9.
**7. Riesgos.** Queries que navegan la relación se rompen en runtime, no en compilación: mitigar con `grep` + IT de todas las pantallas de oferta; plan B: exponer `EvaluationScheme` como `@NamedInterface("model")` (no elimina el ciclo, solo la violación de tipo no expuesto).

## P14. R7 enrollment: dos `*Port` sin implementación en otro módulo (requiere decisión)

`AdmissionApplicationExpiryPort` y `CourseEnrollmentApplicationCancellationPort` (`enrollment/api`) se implementan dentro de enrollment (`RepositoryAdmissionApplicationExpiryPort`, `RepositoryCourseEnrollmentApplicationCancellationPort`) y los consume billing (hacia abajo, dirección permitida). Recomendación: convertirlos en especialistas concretos de `api` (`AdmissionApplicationExpirer`, `CourseEnrollmentApplicationCanceller`), mover el cuerpo de las implementaciones a ellos, y borrar la interfaz y la clase `Repository*`; el consumidor en billing cambia el tipo inyectado (toca billing: depende de la pregunta 3). Elimina 2 líneas de `0cd8ebc6`. Tests: los de las clases `Repository*` se renombran. Riesgo: billing pausado, un cambio de import no justifica un PR aparte; agrupar con la primera ola que toque billing.

---

## Preguntas abiertas (con recomendación)

| # | Pregunta | Recomendación |
|---|---|---|
| 1 | P13: ¿se autoriza cambiar `@ManyToOne EvaluationScheme` por un `Long evaluationSchemeId` mapeado a la misma columna (sin migración)? | Sí, es la única forma de cortar el ciclo `academicstructure<->evaluation`; sin eso queda como deuda permanente. |
| 2 | R1 por entidades/excepciones propias en casos de uso (~800 líneas: `identity.entity` 204, `academicstructure.entity` 179, `announcement.entity` 141, ...): ¿entra en Fase 3? Es dominio rico/Épica 22, no límites entre módulos. | No en Fase 3: tratarlo como línea base separada con ratchet y migrar por módulo junto con R10. |
| 3 | Referencias a billing desde enrollment/graduation/announcement/academicstructure (enrollment 65, graduation 21, announcement 8, academicstructure 2, evaluation 2, `InvoiceQueryService`, `PendingDebtException`, `ProgramAdmissionInvoiceIssuer`, `CoursePricingResponse`): ¿se resuelven ahora? | Esperar al V2-09/M3b: ya está definido el puerto `EnrollmentPaymentEligibilityPort` y el motor está pausado; tocarlo antes duplica trabajo. |
| 4 | P8 a P12: ¿casos de uso de paso directo (delegan 1:1 al service)? Cumplen la regla pero agregan ~150 archivos. | Aceptarlos en Fase 3 (la regla es de cadena, no de valor) y fusionar `service` en `usecase` solo cuando se migre R10. Alternativa más barata: relajar R4 a "controller puede llamar a service de su módulo": requiere decisión de Gabriel, no la toma el agente. |
| 5 | Los tests existentes de controllers mockean `Service`: ¿se aceptan cambios mecánicos de inyección sin tocar aserciones? | Sí; es la excepción de "caracterización" del playbook. |
| 6 | P7: ¿una persona o tres PRs? | Tres PRs (evaluation, graduation, enrollment) por tope de 100k y para revisar plata/contrato por separado. |

## Riesgos transversales y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Entradas obsoletas en el almacén inflan la "ganancia" | Medir antes y después con `ModularityTest` (imprime `now N`); reportar ganancia real, no nominal |
| Conflicto de almacén entre PRs hermanos | Resolver por INTERSECCIÓN (playbook 2); traer `origin/develop` antes de pushear; script de pares origen/destino con "nuevos = 0" |
| Ciclo `service` <-> `api` al crear especialistas | `api` puede depender de `service`; el `service` nuevo depende de `api` de OTRO módulo, nunca de la propia; si la lógica es compartida, vive en la `api` y el `service` delega |
| Los agentes gastan el doble de lo declarado | Cada paquete ya está en <=100k; avisar al 40/70/100 %; partir si a la mitad no cierra |
| Cambios de comportamiento invisibles (transacciones, orden de validación) | Mantener `@Transactional` en el especialista, no en el caso de uso; correr ITs completos del módulo y `AuthorizationMatrixTest` si hay controllers |
| Colisión con agentes en curso (ciclo identity, feriados) | No tocar `academicstructure/usecase/cycle/**`, `AcademicOfferingCycle*`, `Holiday*`, `BusinessDayCalendar`, `TermScheduleChangeValidator`; antes de empezar P8/P9 hacer `git fetch` y revisar que sus ramas no hayan movido los mismos controllers |
| No pude verificar | No corrí Maven ni ArchUnit; los conteos son de texto sobre los almacenes; nombres exactos de métodos de `AttendanceSectionAccess`, `SectionMembership.requireInstructorOf` y los tests homónimos hay que confirmarlos con `grep` en el paso 1 de cada paquete |

## Ganancia esperada (nominal, a confirmar midiendo)

| Paquete | Frozen/baseline que se elimina |
|---|---|
| P1 | 18 (+ hasta 7 en `cycles.txt`) |
| P2 | 23 (+ slices) |
| P3 | 16 + 8 + hasta 16 slices = 40 |
| P4 | hasta 32 |
| P5 | 7 |
| P6 | hasta 17 |
| P7 | hasta 50 |
| P8 a P12 | hasta 272 (R4 educativo) |
| P13 | 4 (+1 ciclo) |
| P14 | 2 |
| **Total nominal** | **~480 líneas de los almacenes (suma de la columna); el resto del total es billing, calidad, R10 y R1 por entidad propia** |
