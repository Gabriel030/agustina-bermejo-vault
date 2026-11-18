---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: refactor/domain-model-decisions (sin PR abierta todavía — verificado con `gh pr list`)
---

# Spec — Gestión de personas

**Este documento es solo diseño — todavía no se implementó nada de lo que describe.** Está escrito para que lo pueda tomar y ejecutar un agente o desarrollador que **no participó de la conversación donde se decidió** — todas las decisiones de diseño están explicadas con su motivo, no solo enunciadas, y cada pieza técnica nombra el archivo/paquete exacto donde va.

## Contexto

Con la autenticación JWT completa (`Spec - JWT y login.md`, Fases 1-6) y la Fase 0 de infraestructura cerrada (PostgreSQL real, Testcontainers, CI), el sistema de auth funciona pero no es usable de punta a punta: no existe ningún flujo para dar de alta una persona con usuario y contraseña. Hoy la única forma es un insert directo por SQL/`EntityManager` — así se prueba `AuthService` en los tests existentes.

## Estado de QA (backfill)

| Fecha | Karate | Bruno | Estado | PR |
|---|---|---|---|---|
| 2026-08-27 | ✅ completo | ✅ completo | ✅ Cubierto | [#17](https://github.com/Gabriel030/agustina-bermejo-app/pull/17) |

**Deuda técnica relacionada** (ver [[Deuda técnica y gaps de QA]]): entrada 1
— DNI duplicado da `400`, no `409` (inconsistencia real con el resto del
sistema, documentada y aceptada por ahora).

Documentos de referencia:

- Spec funcional (roles, permisos, procesos punta a punta, plan de fases): `https://docs.google.com/document/d/10PnhREbZvgq3ptXgaq5H1uyh6W19qp51v1Odrl8_hPY`
- `Spec - JWT y login.md` (carpeta raíz del vault de este proyecto) — de ahí viene toda la infraestructura de auth que esta spec reusa: `AuthService`, `PasswordResetToken`, `JwtAuthenticationFilter`.

### Por qué esta fase y no otra

La spec funcional (sección 8) pone "Fase 2 — Servicios core de dominio" justo después de Fase 1 (auth), arrancando con *"CRUD de Person/Student/Instructor"*. El proceso de matriculación (sección 5 de esa spec) tiene la alta de alumno como su paso 4 de 9 — es un prerrequisito literal del resto del proceso (inscripción, pago, cursada), no una alternativa.

## Decisiones tomadas (resuelven las preguntas abiertas de la v1 de este documento)

1. **Username: se mantiene tal cual está implementado, autogenerado desde el DNI.** Se planteó volver a login por email, pero eso significa revertir código ya hecho y probado en la spec de JWT (`Person.username`, `AuthService.login(username, ...)`, `LoginRequest.username`, y los tests que dependen de eso) — no es un cambio de esta spec, es una reversión de otra ya implementada. Se descartó. El username se autogenera como el DNI tal cual (string de solo dígitos) al confirmar el alta — no requiere que el Preceptor/Admin lo tipee, y como el DNI ya es único en el modelo (`uk_person_dni`, migración `V2`), no puede colisionar salvo un caso ya cubierto por esa misma constraint.
2. **`Institution` se pasa explícita en el request, no se asume la única existente.** Aunque hoy solo hay una fila esperada (modelo singular, sin multi-sede — hallazgo del análisis de integridad original), no se hardcodea esa asunción en el código: los DTOs de alta piden `institutionId` explícito, validado contra `InstitutionRepository`.
3. **Motivo de baja: enum acotado + detalle libre opcional.** `WithdrawalReason { ABANDONO, CAMBIO_CARRERA, OTRO }` más un campo de texto libre opcional — permite reportes agregados sin perder contexto puntual.
4. **Rama: se sigue en `refactor/domain-model-decisions`.** Verificado con `gh pr list --state all`: la rama no tiene ninguna PR abierta todavía (las únicas PRs del repo, #1/#2/#3, son de otras ramas y ya están mergeadas), así que no hay conflicto en seguir apilando commits ahí.
5. **Documentos (DNI, analítico, foto): filesystem local, no Docker volume.** Corrección importante respecto de la v1 de este documento: `docker-compose.yml` **solo tiene el servicio de Postgres**, no hay ningún servicio de la app backend containerizado — hoy corre directo en el host vía `mvn spring-boot:run`. No existe ningún "volumen de la app" al que montarle nada. Para dev, los archivos van a un directorio local configurable (`app.uploads.directory`, default `./data/uploads` relativo al working dir de `backend/`), sin Docker de por medio. Ver sección 8 (Deuda técnica) para cuándo esto necesita cambiar.
6. **Límites de archivo: 5MB máx, solo `application/pdf`, `image/jpeg`, `image/png`.**

## Alcance

- **RF-PR-01** — Alta de alumno, modelada como el proceso de la sección 5 de la spec funcional: preinscripción pública → prospecto → verificación de documentación → alta definitiva.
- **RF-PR-03** — Baja de alumno (baja lógica, con motivo).
- **RF-PR-13 / RF-AUTH-09** — Reset de contraseña de un alumno a pedido de Preceptor/Admin.
- **RF-AD-05** — Alta de personal (Docente/Preceptor).
- Lectura de legajos (`GET /students`, `GET /students/{id}`) para Preceptor/Administrativo.
- Edición de personal por Administrativo (`PUT /staff/{id}`) — la matriz de permisos documenta `CRU`, no solo `C`.
- **RF-AL-13** — Edición de datos propios (cualquier rol autenticado, incluye email y domicilio, no DNI).

**Explícitamente fuera de esta spec:**

- **RF-DI-04** — Alta/baja de Administrativo por el Director. Mismo patrón que RF-AD-05, extensión barata de `StaffService` después.
- **Cambio de rol de un Docente/Preceptor ya creado** (ej. de Docente a Preceptor). `PUT /staff/{id}` no permite tocar el rol en v1 — es un caso raro y con implicancias (¿qué pasa con el `Instructor` ya creado?) que no vale la pena resolver sin un caso real.
- **Verificación de deuda antes de la baja** (spec funcional, sección 6.b, paso 3) — depende de `Payment`, que no existe (Fase 4 de la spec funcional).
- **Egreso/título** (sección 6.a completa) — depende de `ProgramEnrollment`/aprobación del Director.
- **Inscripción a carrera/curso** (RF-PR-02) y **pago de matrícula** — pasos 5 y 6 del proceso de matriculación, pertenecen a Fase 2 (enrollment) y Fase 4 (pagos).

## Diseño técnico

### 1. Estado actual relevante (verificado leyendo el código, no asumido)

- `Student` (`entity/Student.java`) ya existe: `id`, `person` (`@OneToOne`, `nullable=false`), `courseEnrollments`, `programEnrollments`, `institution` (`@ManyToOne`, `nullable=false` — ya viene así desde `V2__critical_integrity.sql`), `grantFinalExamSignUp`, `defaulter`.
- `Instructor` (`entity/Instructor.java`) ya existe: `id`, `person` (`@OneToOne`, `nullable=false`). No tiene más campos.
- `Institution` (`entity/Institution.java`) ya existe con todos sus campos institucionales — no necesita cambios.
- `Role` (`entity/Role.java`) ya existe: `id`, `name` (unique), `description`. **No es un enum Java** — es una tabla real (`V5__role_entity.sql`) con 5 filas ya insertadas: `ALUMNO`, `DOCENTE`, `PRECEPTOR`, `ADMINISTRATIVO`, `DIRECTOR`. Cualquier asignación de rol se hace buscando la fila por `name`, no comparando un enum.
- `StudentRepository` (`repository/StudentRepository.java`) **ya existe**, pero su método `logicalDeleteById` está roto — hace `UPDATE person SET status = false`, y `person.status` dejó de ser `boolean` desde `V2__critical_integrity.sql` (ahora es `StatusType`, un varchar: `ACTIVE`/`INACTIVE`/`DELETED`). Ese `UPDATE` fallaría en Postgres real (error de tipo, no se puede asignar `false` a una columna `varchar`). **No reusar ese método** — la baja de esta spec escribe su propia query/lógica usando `StatusType.DELETED` correctamente.
- No existen `RoleRepository` ni `InstitutionRepository` — hay que crearlos.
- `docker-compose.yml` (raíz del repo) solo define el servicio `postgres` — no hay servicio de la app.

### 2. Entidades nuevas / modificadas

**Nuevo enum** `entity/StudentOnboardingStatus.java`:
```java
package com.red_escuela.backend.entity;

public enum StudentOnboardingStatus {
    PROSPECTO,
    CONFIRMADO
}
```

**Nuevo enum** `entity/DocumentType.java`:
```java
package com.red_escuela.backend.entity;

public enum DocumentType {
    DNI,
    ANALITICO_SECUNDARIO,
    FOTO
}
```

**Nuevo enum** `entity/WithdrawalReason.java`:
```java
package com.red_escuela.backend.entity;

public enum WithdrawalReason {
    ABANDONO,
    CAMBIO_CARRERA,
    OTRO
}
```

**`Student.java` — agregar tres campos:**
```java
@Enumerated(EnumType.STRING)
@Column(name = "onboarding_status", nullable = false)
private StudentOnboardingStatus onboardingStatus = StudentOnboardingStatus.CONFIRMADO;

@Enumerated(EnumType.STRING)
@Column(name = "withdrawal_reason")
private WithdrawalReason withdrawalReason;

@Column(name = "withdrawal_detail")
private String withdrawalDetail;
```
Default `CONFIRMADO` en el campo Java para que cualquier `Student` insertado directo (como en tests existentes) no rompa `ddl-auto=validate` ni quede en un estado ambiguo.

**Nueva entidad** `entity/StudentDocument.java` (mismo patrón `@OnDelete(CASCADE)` que `RefreshToken`/`PasswordResetToken` de la spec de auth):
```java
package com.red_escuela.backend.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import org.hibernate.annotations.OnDelete;
import org.hibernate.annotations.OnDeleteAction;

import java.time.LocalDateTime;

@Getter
@Setter
@Entity
@Table(name = "student_document")
public class StudentDocument {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "student_id", nullable = false)
    @OnDelete(action = OnDeleteAction.CASCADE)
    private Student student;

    @Enumerated(EnumType.STRING)
    @Column(name = "type", nullable = false)
    private DocumentType type;

    @Column(name = "file_path", nullable = false)
    private String filePath;

    @Column(name = "uploaded_at", nullable = false)
    private LocalDateTime uploadedAt;
}
```

### 3. Migraciones nuevas

`db/migration/V12__student_onboarding_and_withdrawal.sql`:
```sql
-- Spec Gestión de personas. onboarding_status distingue "prospecto" (preinscripción
-- pública, sin documentación verificada) de "confirmado" (alta definitiva). Default
-- CONFIRMADO para que los Student ya existentes (insertados antes de esta spec) no
-- queden en un estado que no les corresponde.
alter table student add column onboarding_status varchar(20) not null default 'CONFIRMADO';

-- Motivo de baja (RF-PR-03): enum acotado + detalle libre, ambos nullable porque solo
-- se completan cuando el alumno efectivamente causa baja.
alter table student add column withdrawal_reason varchar(20);
alter table student add column withdrawal_detail varchar(500);
```

`db/migration/V13__student_document.sql`:
```sql
create table student_document (
    id bigint generated by default as identity,
    student_id bigint not null,
    type varchar(30) not null,
    file_path varchar(500) not null,
    uploaded_at timestamp not null,
    primary key (id),
    constraint fk_student_document_student foreign key (student_id) references student on delete cascade
);
```

(Sin necesidad de tocar `institution_id` en `student` — ya es `not null` desde `V2`.)

### 4. Repositorios nuevos

`repository/RoleRepository.java`:
```java
public interface RoleRepository extends JpaRepository<Role, Long> {
    Optional<Role> findByName(String name);
}
```

`repository/InstitutionRepository.java`:
```java
public interface InstitutionRepository extends JpaRepository<Institution, Long> {
}
```

`repository/StudentDocumentRepository.java`:
```java
public interface StudentDocumentRepository extends JpaRepository<StudentDocument, Long> {
    List<StudentDocument> findByStudentId(Long studentId);
}
```

`StudentRepository` ya existe — agregarle lo que haga falta (ej. `findByOnboardingStatus`), pero **no tocar ni reusar `logicalDeleteById`** (ver sección 1).

### 5. Almacenamiento de archivos

`application.properties` — agregar:
```properties
app.uploads.directory=${UPLOADS_DIR:./data/uploads}
spring.servlet.multipart.max-file-size=5MB
spring.servlet.multipart.max-request-size=5MB
```

Agregar `backend/data/` a `.gitignore` (los archivos subidos no van al repo).

`service/FileStorageService.java` (nuevo) — responsabilidad única: validar y persistir un `MultipartFile` a disco, devolver la ruta relativa guardada.
- Valida `contentType` contra la whitelist (`application/pdf`, `image/jpeg`, `image/png`) → si no matchea, `UnsupportedFileTypeException` (mapear a 400).
- El límite de tamaño (5MB) ya lo aplica Spring vía `multipart.max-file-size` antes de que la request llegue al controller (Spring tira `MaxUploadSizeExceededException` → mapear a 400 en `GlobalExceptionHandler`, mensaje genérico).
- Guarda en `{app.uploads.directory}/students/{studentId}/{type}_{epochMillis}.{ext}`, crea los directorios intermedios si no existen (`Files.createDirectories`).

### 6. Servicios propuestos

- **`PersonFactory`** (`service/PersonFactory.java`, patrón Factory): `crearPersonBase(String nombre, String apellido, String email)` → crea y persiste un `Address` vacío (todos los campos null, se completan después) y un `Person` con esos datos, `authProvider = LOCAL`, `password = null`, `username = null` todavía. Reusado por `ProspectService.confirmarAlta` y `StaffService.altaPersonal`.
- **`ProspectService`** (`service/ProspectService.java`):
  - `crearProspecto(CreateProspectRequest)`: usa `PersonFactory`, crea `Student` con `onboardingStatus = PROSPECTO`, `institution` resuelto por `institutionId` (404 si no existe). Sin `dni`, sin `username`, sin rol asignado todavía.
  - `agregarDocumento(Long studentId, DocumentType type, MultipartFile file)`: valida que el `Student` exista y esté en `PROSPECTO` (si ya está `CONFIRMADO`, `409 ProspectAlreadyConfirmedException`), usa `FileStorageService`, persiste `StudentDocument`.
  - `listarDocumentos(Long studentId)`.
  - `confirmarAlta(Long studentId, ConfirmProspectRequest)`: valida `PROSPECTO` (409 si no), setea `dni` en el `Person` (400 si ya existe otro `Person` con ese DNI — lo captura la constraint `uk_person_dni`, envolver en una excepción clara), completa el `Address` con los datos del request, `username = dni`, `onboardingStatus = CONFIRMADO`, asigna `Role` `ALUMNO` (vía `RoleRepository.findByName("ALUMNO")`), dispara `AuthService.requestPasswordReset(person.getEmail())` para activar la cuenta.
- **`StudentService`** (`service/StudentService.java`):
  - `listar(StatusType statusFilter)`, `verLegajo(Long id)` (404 si no existe).
  - `bajaAlumno(Long id, WithdrawStudentRequest)`: `person.status = StatusType.DELETED`, `student.withdrawalReason`/`withdrawalDetail` seteados. **No** hace ningún chequeo de deuda (fuera de alcance, ver sección de alcance).
  - `resetearPassword(Long id)`: delega en `AuthService.requestPasswordReset(person.getEmail())`.
- **`StaffService`** (`service/StaffService.java`):
  - `altaPersonal(CreateStaffRequest)`: usa `PersonFactory`, `dni`+`username=dni` seteados de una (a diferencia del alumno, no hay flujo de prospecto para personal — RF-AD-05 no lo describe así), asigna `Role` `DOCENTE` o `PRECEPTOR` según `request.role()` (valida que sea uno de esos dos — cualquier otro valor, 400), crea `Instructor` únicamente si `role == "DOCENTE"`, dispara `AuthService.requestPasswordReset`.
  - `editarPersonal(Long id, UpdateStaffRequest)`: no permite tocar `dni` ni el rol, solo datos de contacto/domicilio.
- **`PersonProfileService`** (`service/PersonProfileService.java`): `actualizarDatosPropios(UpdateOwnProfileRequest)` — resuelve el `Person` desde `SecurityContextHolder.getContext().getAuthentication().getName()` (ese `name` es el `sub` del JWT = `person.id`, ver `JwtAuthenticationFilter` de la spec de auth), nunca desde un id de la URL. Actualiza `email`, `telefono` (**el `Person` actual no tiene campo teléfono** — ver pregunta abierta 1 abajo) y los campos de `Address`. Nunca toca `dni`.

### 7. DTOs propuestos (`dto/`, records con `jakarta.validation`, mismo estilo que la spec de auth)

```java
public record CreateProspectRequest(
        @NotBlank String nombre,
        @NotBlank String apellido,
        @NotBlank @Email String email,
        String telefono,
        @NotNull Long institutionId) {}

public record ConfirmProspectRequest(
        @NotBlank String dni,
        @NotBlank String street,
        String number,
        String floor,
        @NotBlank String city,
        String state,
        String postalCode,
        String country) {}

public record StudentResponse(
        Long id, Long personId, String nombre, String apellido, String dni,
        String username, String email, StudentOnboardingStatus onboardingStatus,
        String status) {}

public record StudentDocumentResponse(Long id, DocumentType type, LocalDateTime uploadedAt) {}

public record WithdrawStudentRequest(@NotNull WithdrawalReason reason, String detail) {}

public record CreateStaffRequest(
        @NotBlank String nombre, @NotBlank String apellido, @NotBlank @Email String email,
        @NotBlank String dni, String street, String number, String floor, String city,
        String state, String postalCode, String country,
        @NotBlank String role) {}   // "DOCENTE" | "PRECEPTOR", validado en el servicio

public record UpdateStaffRequest(
        @Email String email, String telefono, String street, String number, String floor,
        String city, String state, String postalCode, String country) {}

public record UpdateOwnProfileRequest(
        @Email String email, String telefono, String street, String number, String floor,
        String city, String state, String postalCode, String country) {}
```

### 8. Endpoints y autorización

```
POST   /prospects                         CreateProspectRequest    -> 201 StudentResponse   público, sin auth
POST   /prospects/{id}/documents          multipart (type, file)   -> 201 StudentDocumentResponse   PRECEPTOR|ADMINISTRATIVO
GET    /prospects/{id}/documents                                    -> 200 List<StudentDocumentResponse>  PRECEPTOR|ADMINISTRATIVO
POST   /prospects/{id}/confirm            ConfirmProspectRequest   -> 200 StudentResponse   PRECEPTOR|ADMINISTRATIVO
GET    /students                          ?status= (opcional)      -> 200 List<StudentResponse>  PRECEPTOR|ADMINISTRATIVO
GET    /students/{id}                                                -> 200 StudentResponse   PRECEPTOR|ADMINISTRATIVO
POST   /students/{id}/withdraw            WithdrawStudentRequest   -> 204   PRECEPTOR|ADMINISTRATIVO
POST   /students/{id}/reset-password                                 -> 202   PRECEPTOR|ADMINISTRATIVO
POST   /staff                             CreateStaffRequest       -> 201 StaffResponse   ADMINISTRATIVO
PUT    /staff/{id}                        UpdateStaffRequest       -> 200 StaffResponse   ADMINISTRATIVO
PUT    /me                                UpdateOwnProfileRequest  -> 200 PersonResponse   cualquier rol autenticado
```

Nota de diseño: la baja es `POST /students/{id}/withdraw`, no `DELETE /students/{id}`, porque necesita body (`WithdrawStudentRequest`) y un `DELETE` con body es semánticamente ambiguo en REST — mejor un verbo explícito.

**Autorización** (`config/SecurityConfig.java`, cambios sobre lo que ya existe):
- Agregar `@EnableMethodSecurity` a la clase (import `org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity`) — **hoy no está**, sin esto ningún `@PreAuthorize` se aplica aunque esté escrito.
- Cambiar la regla catch-all: hoy es `.anyRequest().permitAll()`. Pasa a:
  ```java
  .authorizeHttpRequests(auth -> auth
      .requestMatchers("/auth/**").permitAll()
      .requestMatchers(HttpMethod.POST, "/prospects").permitAll()
      .anyRequest().authenticated())
  ```
  Es el primer cambio real de comportamiento de la security chain desde que se armó en la spec de auth — hasta ahora todo pasaba, de acá en adelante todo lo que no sea login o `POST /prospects` exige un JWT válido.
- Cada controller usa `@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")` o `@PreAuthorize("hasRole('ADMINISTRATIVO')")` según corresponda (las authorities ya vienen como `ROLE_<nombre>` desde `JwtAuthenticationFilter`, `hasRole('X')` matchea contra `ROLE_X` automáticamente — comportamiento estándar de Spring Security, no hace falta ningún cambio ahí).

## Preguntas abiertas (nuevas, aparecidas al detallar el diseño)

1. **`Person` no tiene campo de teléfono.** RF-AL-13 pide poder editar "teléfono, email, domicilio", pero la entidad `Person` actual no tiene ningún campo `phoneNumber`/`telefono`. Hace falta agregarlo (migración + campo nuevo) para poder cumplir ese RF tal cual está escrito — o confirmar que el teléfono se deja fuera de esta spec todavía.
2. **¿`POST /prospects/{id}/documents` acepta subir documentos de un `Student` ya `CONFIRMADO`?** El diseño actual lo bloquea (409) asumiendo que la verificación de documentos es exclusiva de la etapa prospecto — pero podría hacer falta re-subir un documento vencido o corregido después de confirmado. A confirmar.
3. **¿Hay un máximo de documentos por tipo?** Hoy no hay restricción — un prospecto podría subir 10 fotos y el diseño lo permite sin límite. Definir si hace falta un máximo (ej. 1 vigente por tipo, los anteriores se reemplazan o se conservan como historial).
4. **`GET /students` sin filtro — ¿trae también los `PROSPECTO`, o solo `CONFIRMADO`?** El endpoint de listado no debería mezclar alumnos confirmados con prospectos en preinscripción salvo que se pida explícito — a definir el default y si hace falta un endpoint de listado de prospectos separado (`GET /prospects`).

## Deuda técnica

- **Filesystem local para documentos no es la solución de producción**, y hoy directamente no hay dónde ponerlo en Docker porque **la app no está containerizada** (`docker-compose.yml` solo tiene Postgres). El día que se agregue un servicio de app al compose (o se despliegue en un entorno real), esto necesita: (a) un volumen Docker montado en ese servicio, o (b) migrar a object storage (S3-compatible/MinIO) — cualquiera de las dos, sin romper la interfaz de `FileStorageService` si se diseña bien (que devuelva una referencia opaca, no asuma que es siempre una ruta de filesystem).
- **Sin rate limiting ni CAPTCHA en `POST /prospects`** (único endpoint público de negocio del sistema). Objetivo típico de spam/abuso. La spec funcional lo prevé recién en su Fase 5 ("Hardening y despliegue") — no se adelanta acá.
- `StudentRepository.logicalDeleteById`/`hardDeleteById` (métodos ya existentes, ver sección 1) quedan sin usar por esta spec — el primero está roto (tipo incorrecto), y ninguno de los dos maneja `withdrawalReason`. Vale la pena, en algún momento, borrarlos o arreglarlos para que no queden como código muerto/engañoso en el repo — no es parte de esta spec pero se señala.
- Los ítems ya marcados fuera de alcance (RF-DI-04, verificación de deuda en la baja, egreso/título) quedan para cuando existan sus dependencias.

## Verificación (cuando se implemente)

Mismo criterio que toda la spec de auth: cada caso de uso con un test real, contra Postgres vía Testcontainers (ya configurado, `AbstractIntegrationTest`).

- `POST /prospects` sin auth → 201, `Student` en `PROSPECTO`, sin `username`/`dni`.
- `POST /prospects/{id}/documents` con un PDF de 6MB → 400. Con un `.exe` → 400. Con un PDF de 2MB → 201, `StudentDocument` persistido, archivo en disco en la ruta esperada.
- `POST /prospects/{id}/confirm` → transiciona a `CONFIRMADO`, `dni`/`username` seteados, rol `ALUMNO` asignado, se genera un `PasswordResetToken` (mismo patrón que `PasswordResetTest` de la spec de auth) — login posterior con la password seteada vía ese token funciona.
- `POST /prospects/{id}/confirm` sobre un `Student` ya `CONFIRMADO` → 409.
- `GET /students` sin rol Preceptor/Admin → 403 (primer test real de `@PreAuthorize` en todo el proyecto).
- `POST /students/{id}/withdraw` → `Person.status = DELETED`, `withdrawalReason` guardado, login posterior falla igual que hoy falla para `grant_system_access = false`.
- `POST /students/{id}/reset-password` → genera un `PasswordResetToken`, nunca expone la password.
- Alta de personal `DOCENTE` → `Person`+`Instructor`, rol `DOCENTE`. Alta `PRECEPTOR` → sin `Instructor`. Alta con `role` inválido → 400.
- `PUT /staff/{id}` → solo Administrativo (403 para los demás roles), edita datos de contacto, no permite tocar `dni`.
- `PUT /me` → un usuario autenticado solo modifica su propio `Person` — test que intenta afectar a otra persona (vía cualquier vector, ya que el endpoint no toma id) y confirma que estructuralmente no puede.
