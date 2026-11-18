---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase 2 — M4.a2 Salidas de academicstructure e identity -> `InstructorRepository`

Parte de [[Plan de implementación - M4.academicstructure y M5 educativos]]. Resuelve la decisión 5 (30-oct-2026: las salidas van en la fase 1; la fase 1 se partió en dos paquetes). Presupuesto ~35k tokens. **Ganancia:** 6 líneas hacia evaluation según la medición del plan (al releer `academicstructure.txt` el 30-oct hay 7: 2 de entidades, 2 de `CourseSectionService`, 3 de `SubjectSectionService`; el agente mide y anota la cifra real) + `COUNT enrollment 1` + `COUNT billing 2` + 1 de identity (la de `InstructorRepository`; `identity.txt` trae además la de `Instructor` por `model`: medir y anotar). Son violaciones salientes, no entran en las 457 entrantes. No usa los puertos `*Queries`: es la dirección inversa. Los puertos salientes que sí declara van en `academicstructure.api` (decisión 4 final: api + service).

## Depende de

[[Fase 1 - M4.a1 Puertos de comisión y modelo]] mergeada (los controllers movidos obtienen `Course`/`Program` con los repositorios de su nuevo módulo: son entidades `model`). Paralelizable con las fases 3 a 6 (no cambia el modelo JPA, así que no condiciona a announcement ni a evaluation). **Queda sin resolver:** las violaciones entrantes (fases 4 a 8).

## Flujo de usuario (funcional)

Sin cambio visible. Aceptación: crear y editar comisiones (de programa y de curso) con y sin esquema de evaluación sigue funcionando igual, con el mismo error si el esquema no existe y con el borrador de configuración inicial creado al alta de una comisión de programa; `GET` de precio de curso y de programa devuelven el mismo JSON; el alta de personal docente sigue creando su `Instructor`; `OpenApiSnapshotTest` sin regenerar; `characterization/academicorg/**` en verde.

## Patrón de diseño usado

**Inversión de dependencia** (D-185 de `modules.md`): academicstructure está debajo de evaluation, enrollment y billing, así que declara lo que necesita y el módulo de arriba lo implementa. Dos formas:
- **Puerto saliente** para pedidos con respuesta en la misma transacción (`SectionEvaluationSetupPort`, sufijo `Port` como `AdmissionApplicationExpiryPort` de enrollment).
- **Evento síncrono** (`@EventListener`, misma transacción, ids y valores, nunca entidades) para "algo pasó" (`StaffMemberCreated`). Los nombres de eventos siguen la convención de `identity/events`.

## Cambios

| Origen | Violaciones | Cambio |
|---|---|---|
| `academicstructure/entity/SubjectSection.java:13` y `CourseSubjectSection.java:13` (`-> evaluation.entity.EvaluationScheme`) | 2 exactas | **BLOQUEADO: requiere cambio de diseño (caso C7 del plan).** Quitarlas exige cambiar `@ManyToOne EvaluationScheme` por un `evaluationSchemeId`, y Gabriel prohibió cambiar el modelo JPA y la base. Se dejan tal cual: esas 2 líneas de `academicstructure.txt` y el par `academicstructure<->evaluation` de `cycles.txt` siguen hasta que se decida el cambio de modelo |
| `academicstructure/service/SubjectSectionService.java:165-168,77-78,97-98` y `CourseSectionService.java:158-161,72-73,90-91` (`EvaluationScheme`, `EvaluationSchemeNotFoundException`; hoy `entityManager.find` + `section.setEvaluationScheme(scheme)`) | 4 exactas | Puerto saliente `SectionEvaluationSetupPort` declarado en `academicstructure.api` (sin tipos de `entity`/`exception`; el nombre termina en `Port`) con `void assignEvaluationScheme(SectionKind kind, Long sectionId, Long schemeId)` (lanza adentro `EvaluationSchemeNotFoundException`) e implementación `evaluation/service/EvaluationSectionSetup`, que usa `getReference`/`find` de `SubjectSection`/`CourseSubjectSection` (tipos `model`, evaluation -> academicstructure, dirección permitida) y hace el `set`. academicstructure ya no importa `EvaluationScheme` en servicios |
| `SubjectSectionService.java:81` (`SectionEvaluationConfigDraftInitializer.createInitialDraft(guardada)`) | 1 exacta | Mismo puerto: `void createInitialDraft(Long programSectionId)`; `evaluation` carga lo que necesite. Si prefiere evento, `ProgramSectionCreated(sectionId)` síncrono; decidir al implementar y cubrir con el test de borrador inicial |
| `academicstructure/controller/CourseController.java:3,11,89-91` y `ProgramController.java:3,86-88` (`billing.dto.CoursePricingResponse`, `ProgramPricingResponse`, `enrollment.service.CourseEnrollmentService`) | `COUNT billing 2`, `COUNT enrollment 1` | Mover los endpoints que usan esos tipos (`getPricing` de curso y de programa, y el que llama a `CourseEnrollmentService`) a controllers de billing y enrollment respectivamente (dirección permitida). Conservan ruta, verbo, `@Tag`, `operationId`, permisos y DTO (R3 del plan). Los controllers movidos obtienen `Course`/`Program` con los repositorios de su nuevo módulo (entidades `model`) |
| `identity/usecase/staff/CreateStaffService.java:4,15,23,74-76` (`Instructor`, `InstructorRepository`) | 1 identity (+1 por `Instructor`) | identity publica el evento síncrono `StaffMemberCreated(personId, roleNames)` en `identity.events` al crear al personal con rol docente; un listener en `academicstructure/service` (`InstructorProvisioningListener`, sin `@Transactional` propio: corre en la transacción del emisor) crea y guarda el `Instructor`. Si falla el listener, hace rollback del alta como hoy. Test: `staffWithInstructorRoleCreatesInstructor`, `staffWithoutInstructorRoleCreatesNone` |

(Los números de línea salen de la lectura del código de `origin/develop` del 30-oct-2026; verificarlos antes de editar.)

## Servicios / migración

Dos clases nuevas de infraestructura de integración (`EvaluationSectionSetup`, `InstructorProvisioningListener`). Sin migración Flyway ni cambio de entidades.

## Tests

- `SubjectSectionServiceTest` / `CourseSectionServiceTest` (si existen) migran a mockear `SectionEvaluationSetupPort`; casos: `createWithUnknownSchemeThrowsNotFound`, `createProgramSectionInitializesDraft`, `updateAssignsSchemeThroughPort`.
- `EvaluationSectionSetupTest` en evaluation: `assignEvaluationSchemeThrowsWhenMissing`, `createInitialDraftDelegatesToInitializer`.
- Integración: el alta de comisión con esquema y el JSON de `GET` de comisión (ver `characterization/academicorg/**` y `coursework/SectionEvaluationConfigCharacterizationTest`) siguen en verde sin editar.
- Controllers movidos: tests existentes de `CourseController`/`ProgramController` conservan las aserciones y se mueven de paquete.

## Verificación

`ModularityTest` (diff de `academicstructure.txt` e `identity.txt` solo borrados; `COUNT` de enrollment/billing de `academicstructure.txt` a 0; `cycles.txt` solo pierde pares), `OpenApiSnapshotTest` sin regenerar, `QualityRulesTest`, CI local completo. Las 2 líneas de entidad (C7) deben seguir en la línea base: es lo esperado, no un fallo.
