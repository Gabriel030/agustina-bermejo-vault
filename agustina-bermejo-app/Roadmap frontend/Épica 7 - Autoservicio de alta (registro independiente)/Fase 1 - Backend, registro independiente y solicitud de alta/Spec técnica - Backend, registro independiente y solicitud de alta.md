---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: implementada
rama base: develop
---

# Spec técnica — Backend, registro independiente y solicitud de alta

## Nota de implementación (2026-08-27)

Implementada en la rama `feature/registro-independiente`, 184 tests en verde
(177 preexistentes + 7 nuevos en `RegistrationFlowTest`). Diferencias reales
contra lo diseñado acá, todas por motivos concretos encontrados al programar:

- **La entidad se llama `ProgramEnrollmentApplication`, no
  `ProgramEnrollmentRequest`** — ya existía un DTO real
  `CreateProgramEnrollmentRequest` (alta directa por staff) y mantener el
  mismo nombre generaba una colisión conceptual confusa entre "el DTO de
  crear una matrícula" y "la entidad de solicitud pendiente".
- **Sí se agregó el endpoint de listado para staff**
  (`GET /program-enrollment-applications`, `PRECEPTOR`/`ADMINISTRATIVO`) —
  la spec funcional lo había dejado como pregunta abierta, se resolvió que
  sí hace falta (sin él, staff no tiene forma de encontrar las solicitudes
  pendientes salvo por id).
- **Rate limiting nuevo en `/auth/register`** (no estaba en el alcance
  original, se agregó por consistencia — es un endpoint público como
  login/forgot-password, mismo mecanismo `LoginRateLimiter` extendido con
  un tercer bucket).
- **`PersonRoleGranter`** (servicio nuevo, no estaba en el diseño original):
  "otorgar rol ALUMNO si todavía no lo tiene" lo necesitan tanto la
  aprobación de carrera como la inscripción a curso — se extrajo a un
  servicio compartido en vez de duplicarlo.
- **`AuthService.issueTokens`/`validarPoliticaDePassword` pasaron de
  `private` a package-private** para que `RegistrationService` los reuse
  sin duplicar lógica de emisión de tokens ni de política de contraseña.

**Solo diseño, todavía no implementado.** Ver
[[Épica 7 - Autoservicio de alta (registro independiente)]] para el contexto
completo de por qué existe esta épica y qué se descartó (`DirectorApprovalRequest`
no sirve tal cual, `ProgramEnrollmentStatus` no tiene estado pendiente).

## Contexto verificado

- `POST /prospects` (`ProspectController.java:35`, público) crea `Person` +
  `Student(onboardingStatus=PROSPECTO)` **sin credenciales**. Documentos vía
  `POST /prospects/{id}/documents` (`DocumentType`: `DNI`,
  `ANALITICO_SECUNDARIO`, `FOTO`), solo `PRECEPTOR`/`ADMINISTRATIVO`.
  Confirmación (`POST /prospects/{id}/confirm`, mismo rol) setea
  `username=dni`, agrega rol `ALUMNO`, dispara
  `AuthService.requestPasswordReset`.
- `Student.institution` es `nullable=false` — toda alta de Student necesita
  una `Institution` real, sin excepción (`Student.java:31`).
- `ProgramEnrollmentService.matricular(Long studentId, ...)` y
  `CourseEnrollmentService.matricular(Long studentId, ...)` son **staff-driven
  hoy**: reciben el `studentId` como parámetro de la request, no lo resuelven
  del JWT. `CourseEnrollmentService.matricular` ya tiene el chequeo de cupo
  concurrency-safe sobre `CourseSubjectSection.capacity`
  (`CourseSubjectSection.java:47`) y las validaciones de ventana de
  inscripción — no se reescribe, se reusa.
- El patrón de autoservicio bajo `/me/...` ya existe:
  `MeEnrollmentController.java:67` (`POST /me/section-enrollments`) resuelve
  el `Student` del actor autenticado antes de delegar al service — mismo
  mecanismo que se necesita acá.
- `CurrentPersonService.resolveCurrentPerson()` resuelve la `Person`
  autenticada por el `sub` del JWT — reusable tal cual para resolver quién
  está pidiendo el registro/la solicitud.
- `ProgramEnrollmentStatus` (`ENROLLED, PAUSED, COMPLETED, WITHDRAWN`) no
  tiene estado pendiente — confirma que hace falta una entidad de solicitud
  separada, no un valor de enum nuevo ahí (evita que un `ProgramEnrollment`
  "pendiente" aparezca en queries que ya asumen que todo `ProgramEnrollment`
  existente está activo o fue baja).

## Decisiones tomadas

1. **Endpoint de registro público, separado de `/prospects`**: `POST
   /auth/register` (vive en `AuthController`, mismo lugar que login/refresh —
   es parte del ciclo de autenticación, no de la gestión de alumnos). Crea
   `Person` con `username`/`password` elegidos por el usuario en el momento
   (bcrypt vía el mismo `PasswordEncoder` que ya usa `AuthService`), sin
   ningún rol todavía. Requiere `institutionId` (igual que Prospect hoy — no
   hay alta de `Person` sin institución).
2. **Se crea `Student(onboardingStatus=CONFIRMADO)` en el mismo momento del
   registro**, no como Prospect — la persona ya tiene credenciales y puede
   operar, no hace falta un paso de confirmación de staff para la cuenta en
   sí (eso solo aplica a la solicitud de carrera). Sin rol `ALUMNO` todavía:
   se agrega recién cuando se aprueba la primera solicitud de carrera, o
   nunca si solo hace cursos sueltos — ver punto 5.
3. **`ProgramEnrollmentRequest` es una entidad nueva**, no un estado nuevo de
   `ProgramEnrollmentStatus` — mismo motivo que `Prospect` es una entidad
   separada de `Student`: mantiene "todo `ProgramEnrollment` existente está
   activo" como invariante simple, sin ensuciar queries/reportes existentes
   sobre matrículas reales con filas pendientes/rechazadas.
4. **Aprobador: Preceptor o Administrativo** (mismo rol que
   `ProspectService.confirmarAlta`) — `@PreAuthorize` idéntico al de
   `ProspectController`.
5. **El rol `ALUMNO` se agrega recién en la primera aprobación** (de una
   `ProgramEnrollmentRequest` o de la primera inscripción a curso) — una
   `Person` registrada que todavía no tiene nada aprobado no tiene rol, y
   `ProtectedRoute` del frontend la trata como "sin rol asignado" (pantalla
   de catálogo, ver Fase 2). Evita dar el rol `ALUMNO` a alguien que
   `Person`-only, todavía sin ningún vínculo académico real.
6. **Inscripción a curso con cupo: se extiende `MeEnrollmentController`**, no
   se crea un controller nuevo — mismo patrón que ya existe para
   `section-enrollments`, análogo para `course-enrollments`.

## Patrones de implementación

- **Factory** (táctico): `PersonFactory.crearPersonBase` no se reutiliza tal
  cual (deja username/password en null a propósito) — se agrega un método
  nuevo en el mismo `PersonFactory` (`crearPersonConCredenciales(nombre,
  apellido, email, username, passwordHasheada)`), manteniendo la
  responsabilidad de "crear Person + su Address vacía" centralizada en un
  solo lugar en vez de duplicar esa secuencia de dos pasos en
  `AuthService`/el nuevo `RegistrationService`.
- **Entity + estado propio** (táctico): `ProgramEnrollmentRequest` encapsula
  su propia transición de estado (`aprobar()`/`rechazar()` como métodos de la
  entidad, no lógica desparramada en el service) — mismo criterio que ya
  aplica el proyecto en otras entidades con status.
- No aplica Strategy/State GoF acá — son 3 estados simples sin comportamiento
  que varíe por estado, alcanza con el enum + los métodos de transición.

## Diseño técnico

### Entidad nueva: `ProgramEnrollmentRequest`

```java
@Entity
@Table(name = "program_enrollment_request")
public class ProgramEnrollmentRequest {
    Long id;
    @Version Long version;
    @ManyToOne Student student;          // not-null
    @ManyToOne Program program;          // not-null
    @Enumerated(STRING) ProgramEnrollmentRequestStatus status; // PENDING/APPROVED/REJECTED
    LocalDateTime requestedAt;
    @ManyToOne Person decidedBy;          // nullable — quién aprobó/rechazó
    LocalDateTime decidedAt;              // nullable
    String rejectionReason;               // nullable, solo si REJECTED
}
```

Migración `V22__program_enrollment_request.sql`: tabla nueva + índice único
parcial `(student_id, program_id) WHERE status = 'PENDING'` — mismo patrón de
"solo una solicitud en curso a la vez" que ya usa el proyecto en otros lados
(evita que la misma persona spamee solicitudes a la misma carrera).

### Endpoints nuevos

```
POST   /auth/register                         público
  body: { nombre, apellido, email, username, password, institutionId }
  -> crea Person + Student(CONFIRMADO), sin rol. 201, mismo AuthResponse
     que /auth/login (loguea directo, no hace falta un segundo paso).

POST   /me/program-enrollment-requests         rol: ninguno requerido (autenticado)
  body: { programId }
  -> crea ProgramEnrollmentRequest(PENDING) para el Student del actor.
     409 si ya hay una PENDING a esa misma carrera.

GET    /me/program-enrollment-requests         autenticado
  -> lista las solicitudes propias con su estado (la "bandeja").

POST   /me/program-enrollment-requests/{id}/documents   autenticado, dueño de la solicitud
  -> sube uno de los 3 DocumentType, reusa FileStorageService/StudentDocument
     tal cual (el document ya se asocia por studentId, no por request — no
     hace falta duplicar el modelo de documentos).

POST   /program-enrollment-requests/{id}/approve         PRECEPTOR|ADMINISTRATIVO
POST   /program-enrollment-requests/{id}/reject          PRECEPTOR|ADMINISTRATIVO
  body (reject): { reason }
  -> approve: status=APPROVED, crea el ProgramEnrollment real (ENROLLED) +
     agrega rol ALUMNO si el Person todavía no lo tenía.

POST   /me/course-enrollments                  autenticado (Student ya existe
                                                 por ser Person registrado)
  body: { courseId }
  -> delega a CourseEnrollmentService.matricular(studentId-del-actor, ...)
     tal cual, sin aprobación. Agrega rol ALUMNO si no lo tenía (mismo
     criterio que el approve de carrera).

GET    /programs, GET /courses                  público o autenticado
  -> catálogo — confirmar si estos listados ya existen (ProgramController/
     CourseController) antes de asumir que hace falta un endpoint nuevo acá;
     grep pendiente al implementar, no confirmado en esta spec.
```

### `RegistrationService` (nuevo, no mezclado con `AuthService`)

Responsabilidad única: registro independiente. `AuthService` sigue siendo
solo login/refresh/logout/reset — no se le agregan responsabilidades de alta
de cuenta.

## Observabilidad

Un log a nivel `INFO` en cada transición de `ProgramEnrollmentRequest`
(creada, aprobada, rechazada) con `requestId`, `studentId`, `programId` y
(en aprobación/rechazo) `decidedBy` — mismo nivel de detalle que ya deja
`AuthService` en sus operaciones sensibles (ver logs de
`requestPasswordReset`). Sin métricas nuevas (no hay infra de métricas en el
proyecto todavía) — si en el futuro se agrega, el conteo de solicitudes
pendientes por institución es el primer candidato útil para un dashboard del
Director.

## Tests

Integración real contra Postgres (`AbstractIntegrationTest`, ver
[docs/context/testing.md](../../../../../proyectos/agustina-bermejo-app/docs/context/testing.md)
— nunca mocks de repository), casos concretos:

- Registro exitoso → devuelve tokens válidos, el Person puede loguearse
  inmediato con las credenciales elegidas.
- Registro con username ya existente → 409 (mismo criterio que
  `DniAlreadyExistsException`/`uk_person_username` si existe esa constraint).
- Solicitar alta en carrera → `PENDING`; segunda solicitud a la misma carrera
  mientras la primera sigue `PENDING` → 409.
- Aprobar solicitud → crea `ProgramEnrollment(ENROLLED)`, agrega rol `ALUMNO`
  si no lo tenía, `GET /me/program-enrollment-requests` refleja `APPROVED`.
- Rechazar solicitud → no crea `ProgramEnrollment`, no agrega rol, motivo
  queda registrado.
- Inscripción a curso con cupo lleno → mismo error que ya lanza
  `CourseEnrollmentService` hoy (no se reescribe la lógica, el test confirma
  que el nuevo endpoint de autoservicio la respeta).
- Un Alumno no puede aprobar su propia solicitud (`@PreAuthorize` rechaza) —
  ni pedir documentos de una solicitud que no es suya (dueño verificado por
  `studentId` del JWT, no por id de la URL — mismo patrón que
  `PersonProfileService`).

## Alcance

**Entra**: los 3 endpoints de arriba, la entidad `ProgramEnrollmentRequest`,
extender `MeEnrollmentController` (o un `MeCourseEnrollmentController` si el
existente crece demasiado — decidir al implementar), reusar
`StudentDocument`/`FileStorageService` sin cambios.

**Explícitamente fuera**: pantallas de frontend (Fase 2), verificación de
email en el registro (no se pidió, no se asume), pago/facturación asociada a
la inscripción a un curso (Épica de Procesos administrativos ya cubre
facturación por separado, no se mezcla acá).

## Verificación

- `./mvnw test` en verde, incluyendo los casos nuevos de arriba.
- Manual: `POST /auth/register` → loguearse con esas credenciales → `POST
  /me/program-enrollment-requests` → como Preceptor, `GET` la lista de
  pendientes (confirmar que existe o hay que agregar un endpoint de listado
  para staff, no asumido en esta spec) → aprobar → el Alumno ve
  `ProgramEnrollment` real en `GET /me/program-enrollments` (endpoint ya
  existente).
