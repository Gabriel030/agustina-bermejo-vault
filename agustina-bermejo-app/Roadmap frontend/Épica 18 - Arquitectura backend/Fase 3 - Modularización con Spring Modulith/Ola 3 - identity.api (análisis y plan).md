---
proyecto: agustina-bermejo-app
tipo: plan
estado: propuesto
fecha: 2026-10-30
fuente: origin/develop (lectura de código, sin correr ModularityTest)
---

# Ola 3 - identity.api (análisis y plan)

Patrón: ADR 0002. `identity` es la capa más baja (shared < identity < ...). Hacia abajo: especialistas concretos en `identity.api`. Hacia arriba: eventos o `*Port`.

## 1. Inventario medido

Método: `git grep` sobre `origin/develop` de las menciones (import + uso por nombre) a tipos de identity que NO están expuestos. Ya expuestos (no cuentan como violación): `Person`, `Student`, `Institution` (`@NamedInterface("model")`), `InstitutionRepository`, `CurrentPersonService`, `CurrentStudentService` (tipo con `@NamedInterface("api")`), paquetes `identity.api`, `identity.events` y `identity.usecase` (solo ese paquete, no sus subpaquetes `auth`, `emailverification`).

Nominal (línea base): enrollment 70, config 17, notification 12, billing 10, announcement 4, evaluation 2 = 115. Medido por menciones: enrollment 74, config 14, notification 11, billing 10, announcement 3, evaluation 3 = 115. Billing coincide exacto (6 + 4). Enrollment sobra 4 y config falta 3 (el detalle de Modulith cuenta alguna forma que el grep no ve; las líneas de billing y enrollment de la línea base son solo `COUNT`, sin detalle, así que no se puede cruzar línea por línea). No encontré entradas obsoletas evidentes; no pude correr ModularityTest para confirmar "stale". Los nominales NO sobreestiman en este caso.

Baseline de todo lo demás que importa identity pero que ya es legal: 279 imports de otros módulos hacia identity (billing 87, enrollment 73, notification 50, attendance 14, announcement 13, graduation 12, evaluation 9, academicstructure 9, config 6, shared 4, academicrecord 2), de los cuales ~164 son `Person`/`Student`/`Institution`/`api.*` (legales) y 39 archivos de `usecase` + 24 de `controller` los usan.

### Por consumidor y tipo (solo no expuestos)

| Consumidor | Tipo identity | Menciones | Ejemplos |
|---|---|---|---|
| enrollment | StudentRepository | 12 | `enrollment/service/CourseEnrollmentService.java:46`, `ProgramEnrollmentService.java:57`, `CourseEnrollmentApplicationService.java:39` |
| enrollment | StudentNotFoundException | 8 | `CourseEnrollmentService.java:87`, `ProgramEnrollmentService.java:116`, `ProspectService.java:194` |
| enrollment | StudentOnboardingStatus | 10 | `CourseEnrollmentService.java:283`, `ProgramEnrollmentService.java:324`, `SubjectSectionEnrollmentService.java:308` |
| enrollment | StudentNotActive/NotConfirmedException | 6 + 6 | mismos tres métodos `validateStudentEligible` (código duplicado 3 veces) |
| enrollment | PersonRoleGranter | 6 | `CourseEnrollmentService.java:50,80`, `ApproveProgramEnrollmentApplicationService.java:22,52` (usecase) |
| enrollment | ProspectService: PersonFactory 3, RoleRepository 3, Role 2, DniAlreadyExists 3, InstitutionNotFound 2, RoleNotFound 2, RequestPasswordResetUseCase 3, SendEmailVerificationUseCase 3 | 21 | `enrollment/service/ProspectService.java:47,46,120,78,176,50,51` |
| enrollment | dto.StudentResponse | 5 | `enrollment/controller/ProspectController.java:39,40,68,69` |
| config | JwtService | 3 | `config/JwtAuthenticationFilter.java:2,26,40` |
| config | LocalSeedRunner: PersonRepository 3, RoleRepository 3, PersonFactory 3, Role 2 | 11 | `config/LocalSeedRunner.java:54,57,62,65` |
| notification | PersonRepository (pasado como argumento a `resolve`) | 11 | `notification/NotificationDispatcher.java:13,16,24`, `RoleRecipient.java:11` (único uso real: `findByRolesName`) |
| billing | StudentRepository 6 + StudentNotFoundException 4 | 10 | `billing/service/PaymentReceiptPersister.java:22,46` (`findById().getPerson()`), `usecase/invoice/GetStudentBillingOverviewService.java:33` (`existsById`) |
| announcement | StudentRepository | 3 | `announcement/usecase/announcement/ListMyAnnouncementsService.java:20,35` (`findByPerson_Id`) |
| evaluation | StudentNotRegularException | 3 | `evaluation/service/ExamBoardRegistrationService.java:92,154` |

Dato clave: `StudentNotRegularException(enrollmentId)` es de inscripción, está mal ubicada en identity; solo la usa evaluation.

### Usos legales hoy (no suman, pero hay que reubicar)

- `CurrentPersonService`: 40 imports (billing 16, enrollment 7, academicstructure 5, attendance 4, graduation 4, otros 4). `CurrentStudentService`: 18 (billing 10, enrollment 4, graduation 2, evaluation 1, academicrecord 1). Viven en `identity.service` con anotación a nivel de tipo.
- Solo hay 3 métodos en total: `resolveCurrentPerson()`, `resolveCurrentStudent()`, `findCurrentStudent()`.

## 2. Interfaces que ya existen en identity.api

| Interfaz | Implementa | Consume | Veredicto |
|---|---|---|---|
| StudentExistenceLookup | `identity.service.RepositoryStudentExistenceLookup` (único) | billing 7 clases, enrollment `StudentDocumentController` | colapsar |
| PersonNameLookup | `RepositoryPersonNameLookup` (único) | billing 6 clases + 2 tests con mock | colapsar |
| StudentNameLookup | `RepositoryStudentNameLookup` (único) | billing 3 + 1 test | colapsar |
| PersonRoleNamesLookup | `RepositoryPersonRoleNamesLookup` (único) | billing 2 | colapsar |
| EmailRecipientLookup (+ record `EmailRecipient`) | `RepositoryEmailRecipientLookup` (único) | notification 2 clases + 2 IT | colapsar |
| NotificationPreferenceQuery | `RepositoryNotificationPreferenceQuery` (único) | notification 3 clases + 3 tests | colapsar |
| StudentEnrollmentActivityLookup | `enrollment.service.EnrollmentActivityLookup` (otro módulo) | `identity.domain.StudentWithdrawalGuard` | puerto invertido legítimo (identity pregunta hacia arriba): renombrar `StudentEnrollmentActivityPort` |

El almacén congelado de R7 ya lista 5 de estas como "api interface not named *Port" (`archunit-frozen/0cd8ebc6...:23-29`). Los dirigidos a billing y notification son hacia abajo, así que no son puertos invertidos.

## 3. Diseño de identity.api (clases concretas, sin interfaz)

Todas `@Component`, `@Transactional(readOnly = true)` salvo indicación (D2 lo permite en `..api..`). Los records de lectura solo si el consumidor no puede usar el `model`.

1. `StudentFinder`
   - `Student requireById(Long id)`; `Student requireByIdForUpdate(Long id)` (`@Transactional(propagation = MANDATORY)`, porque es `FOR UPDATE` y debe correr dentro de la transacción del caso de uso, no abrir la suya); `Optional<Student> findByPersonId(Long personId)`; `void requireExists(Long studentId)`.
   - Lanza `StudentNotFoundException` (queda interna, el consumidor ya no la importa).
   - Elimina: StudentRepository (enrollment 9 sin ProspectService, billing 6, announcement 3) y StudentNotFoundException (enrollment 6, billing 4). Total ~28. Absorbe `StudentExistenceLookup` (8 consumidores, 0 violaciones, solo R7).
2. `StudentEnrollmentEligibility`
   - `void requireConfirmedAndActive(Student student)`: encapsula `getOnboardingStatus() != CONFIRMADO` y `getPerson().getStatus() != ACTIVE` (hoy copiado en `CourseEnrollmentService.java:282`, `ProgramEnrollmentService.java:323`, `SubjectSectionEnrollmentService.java:307`).
   - Elimina StudentOnboardingStatus (~6 sin prospect) + NotActive 6 + NotConfirmed 6 = ~18.
3. `StudentRoleGranter` (mover `PersonRoleGranter`): `void grantStudentRoleIfMissing(Person person)`. Elimina 6. Detalle: `ApproveProgramEnrollmentApplicationService` es un caso de uso, así que debe llamarlo a través de un especialista propio de enrollment (no directo).
4. `StudentOnboarding` (decisión Q1): `Student registerProspect(NewProspect)` y `Student confirmProspect(Long studentId, ConfirmedProspect data)`, con records `NewProspect(firstName, lastName, email, institutionId, ...)` en la api. Internamente usa `PersonFactory`, `RoleRepository`, `Institution`, y llama a `RequestPasswordResetService` y `SendEmailVerificationService` (hoy ProspectService los invoca como usecases de otro módulo). Elimina ~35 de enrollment (todas las de ProspectService + `StudentResponse` 5 si el controller devuelve un record local).
5. `PersonRecipientFinder`: `List<Person> findByRoleName(String role)`. Cambia `NotificationRecipient.resolve(PersonRepository)` por `resolve(PersonRecipientFinder)`. Elimina 11 de notification.
6. `PersonNameFinder`: `findFullNamesByPersonId(Collection<Long>)`, `findFullNamesByStudentId(Collection<Long>)` (une `PersonNameLookup` y `StudentNameLookup`); `PersonRoleFinder.findRoleNamesByPersonId`; `PersonContactFinder`: `findEmailRecipient(Long)` + `isPreDueReminderEmailEnabled(Long)` (une EmailRecipientLookup y NotificationPreferenceQuery). 0 violaciones, quita 6 interfaces de R7.
7. `AccessTokenVerifier`: `Optional<AuthenticatedPrincipal> verify(String bearerToken)` con `record AuthenticatedPrincipal(String personId, List<String> roles)`. `JwtAuthenticationFilter` deja de ver `Claims`/`JwtService`. Elimina 3.
8. `CurrentPersonService`, `CurrentStudentService`: mover a `identity.api` sin renombrar. 0 violaciones, ~58 imports a cambiar.
9. `StudentEnrollmentActivityPort`: renombre del puerto invertido (1 consumidor, 1 implementador).

Fuera de api: `LocalSeedRunner` (perfil `local`, `config/LocalSeedRunner.java:19-20`) se mueve a `identity.service` (solo crea cuentas identity): elimina 11 sin superficie nueva. `StudentNotRegularException` se mueve a `evaluation.exception`: elimina 3 (el test `ExamBoardRegistrationServiceTest.java:30` cambia import).

### Lo que NO se resuelve sin decisión o cambio de modelo

- `Student.courseEnrollments` / `programEnrollments` (`identity/entity/Student.java:29-33`) son `@OneToMany(cascade = ALL, orphanRemoval = true)` hacia enrollment: son las "enrollment 2" de identity.txt (identity -> enrollment). No encontré ningún `getCourseEnrollments()`/`getProgramEnrollments()` en el código, así que se pueden quitar, pero pierden el cascade al borrar un Student y el orphanRemoval: hay que verificar con tests de integración y FK. Cambio de modelo JPA.
- `CreateStaffService` (identity.usecase.staff, líneas 4, 15, 74-76) crea `Instructor` con `InstructorRepository` de academicstructure (identity -> arriba). Se resuelve con un evento `StaffCreated` que escucha academicstructure, o un puerto invertido. Es decisión de diseño, no entra en las 115 que entran a identity.
- `Student.getOnboardingStatus()` público devuelve `StudentOnboardingStatus` (entidad no expuesta): R6 lo marcará para toda la api que devuelva `Student`; hay que decidir si el enum pasa a `model` o se congela.
- 39 archivos de `usecase` y 24 `controller` ya llaman a `Current*Service`: mover esas clases no cambia la violación de R1/R4 (congeladas), pero el texto cambia (ver riesgos).

## 4. Plan de paquetes (cada uno <= 60k tokens de trabajo)

| # | Paquete | Consumidores | Ganancia medida (menciones) | Tamaño |
|---|---|---|---|---|
| P0 | Mover `CurrentPersonService`/`CurrentStudentService` a `identity.api` (mecánico, haiku) | 58 imports + tests | 0 (conformidad) | ~25k |
| P1 | `StudentFinder`, `StudentEnrollmentEligibility`, `StudentRoleGranter`; migrar los 5 servicios de enrollment, `StudentDocumentController` y `ApproveProgramEnrollmentApplicationService` vía especialista propio | enrollment (sin Prospect) | ~39 de 74 | ~50k |
| P2 | `StudentOnboarding` + records; reescribir `ProspectService`, `ProspectController`, response local | enrollment Prospect | ~35 (enrollment 70 -> 0) | ~55k |
| P3 | `PersonRecipientFinder` y `PersonContactFinder`; migrar notification (7 archivos + 3 IT/tests) | notification | 11 de 12 | ~35k |
| P4 | `AccessTokenVerifier`, mover `LocalSeedRunner`, mover `StudentNotRegularException` a evaluation | config, evaluation | 14 de 17 + 3 | ~30k |
| P5 | `StudentFinder` en announcement y billing; colapsar los 4 lookups de billing (`PersonNameFinder`, `PersonRoleFinder`, `StudentFinder.requireExists`) y renombrar `StudentEnrollmentActivityPort` | announcement, billing | 3 + 10 | ~45k (billing en pausa: va último) |

Orden: P0 primero y se mergea de inmediato (toca ~55 archivos de todos los módulos y conflictaría con todo lo demás). Luego P1 -> P2 (comparten `ProspectService`/servicios de enrollment, mismo agente), P3 y P4 en paralelo (archivos disjuntos), P5 al final por billing. Total estimado ~240k tokens. Ganancia final: 115 -> 0 de lo que entra a identity (estimada con grep, no medida con ModularityTest; el cierre se mide re-corriendo ModularityTest tras cada paquete).

## 5. Riesgos

- Línea base congelada: Modulith y ArchUnit guardan el texto de cada violación. Cambiar una clase de paquete (P0) cambia el texto de las ~39 violaciones R1 de usecases hacia `Current*Service`: aparecerán como nuevas y las viejas como obsoletas; hay que regenerar el almacén `archunit-frozen` por paquete, no a mano.
- R1: un caso de uso no importa nada de otro módulo, ni `model`. Hoy 39 usecases importan identity (frozen). Los usecases tocados en P1/P5 (`ApproveProgramEnrollmentApplicationService`, `GetStudentBillingOverviewService`, `ListMyAnnouncementsService`) deben pasar por un especialista local del propio módulo que llame a `identity.api`, o la migración agrega una violación nueva.
- R3/R5/R6: la api no puede depender de `usecase` ni de controllers; `StudentOnboarding` llama a `RequestPasswordResetService`/`SendEmailVerificationService`, que son internos de identity (aceptable, mismo módulo). R6: records y firmas no pueden mencionar `Role` ni `StudentOnboardingStatus`; por eso `NewProspect` usa tipos primitivos.
- R7: tras P5 no queda ninguna interfaz sin implementador externo; el único `*Port` es `StudentEnrollmentActivityPort`.
- R10: `@Transactional` en `..api..` permitido por D2, pero el `FOR UPDATE` de `requireByIdForUpdate` debe usar `MANDATORY` (si abre su propia transacción, el bloqueo se libera antes de que el caso de uso termine).
- Ciclos: ya existe identity <-> enrollment por `Student.courseEnrollments` (JPA). `identity.api` no debe importar enrollment (salvo el Port, que es interfaz propia). `shared` es módulo OPEN y no cuenta. `StudentWithdrawalGuard` sigue dependiendo del Port.
- Tests: `PersonNameLookup`, `StudentNameLookup`, `EmailRecipientLookup`, `NotificationPreferenceQuery` se mockean con `mock(Interface.class)`; con clase concreta funciona con Mockito inline pero hay que verificar la versión. No medí cuántos tests de enrollment/billing mockean `StudentRepository` (hay 837 líneas en tests que importan tipos de identity, la mayoría `Person`/`Student`).
- Billing: motor en pausa; P5 es el último y cada cambio ahí necesita revisión de plata/contrato por regla vigente.
- Contrato HTTP: `StudentResponse` (identity.dto) se usa como respuesta de prospectos; si se reemplaza por un record local debe serializar idéntico (hay que comparar JSON).

## 6. Preguntas para Gabriel

1. ¿Dónde vive el flujo de prospectos (`ProspectService`, 35 de las 74 menciones de enrollment)? (a) Se queda en enrollment y consume `identity.api.StudentOnboarding`; (b) se mueve entero a identity (controller + servicio + rutas `/prospects`, sin cambiar la URL); (c) no se toca ahora, queda congelado. Recomendación: (a), baja la deuda sin mover rutas ni responsabilidades.
2. Los 24 controllers que usan `CurrentPersonService`/`CurrentStudentService`: ¿se permite que un controller llame a `identity.api.Current*Service` (resolver el usuario autenticado es transversal), o se obliga a que el controller pase el id al caso de uso? (a) permitir y declarar excepción en R4; (b) obligar a pasar el id (~24 controllers y ~39 usecases); (c) permitir ahora y revisar luego. Recomendación: (a).
3. `Student.courseEnrollments`/`programEnrollments` (la única dependencia identity -> enrollment): ¿se eliminan en esta ola, con prueba de integración del cascade/orphanRemoval? (a) sí en un paquete aparte P6 (~30k); (b) no, se deja congelada y se atiende con la ola de enrollment; (c) reemplazar por un evento de borrado. Recomendación: (b), no pertenece a los consumidores entrantes y el riesgo de datos es mayor que el beneficio ahora.
4. Nombres y alcance de P0: ¿se renombra `CurrentPersonService` -> p. ej. `AuthenticatedPersonResolver` al moverlo, o solo se mueve de paquete? (a) solo mover (58 imports, diff mecánico); (b) mover y renombrar a la vez (mismos archivos, más nombres a revisar). Recomendación: (a).
