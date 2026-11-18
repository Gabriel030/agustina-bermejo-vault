---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop (PR #4 Gestión de personas y PR #5 Estructura académica ya mergeados)
---

# Spec — Inscripciones académicas

**Este documento es solo diseño — todavía no se implementó nada de lo que describe.** Está escrito para que lo pueda tomar y ejecutar un agente o desarrollador que **no participó de la conversación donde se decidió** — todas las decisiones de diseño están explicadas con su motivo, no solo enunciadas, y cada pieza técnica nombra el archivo/paquete exacto donde va.

## Estado de QA (backfill)

| Fecha | Karate | Bruno | Estado | PR |
|---|---|---|---|---|
| 2026-08-28 | ✅ completo | 🟡 casi completo | ✅ Cubierto | [#21](https://github.com/Gabriel030/agustina-bermejo-app/pull/21) |

`MeAcademicRecordController` tiene Karate completo pero sin Bruno (ver
deuda técnica abajo) — el resto de los 4 controllers del dominio está
completo en ambas herramientas.

**Deuda técnica relacionada** (ver [[Deuda técnica y gaps de QA]]):
- Entrada 5 — no hay endpoint para crear un `EvaluationScheme`, por eso
  `MeAcademicRecordController` no tiene datos reales que mostrar sin un
  fixture Java.
- Entrada 6 — nota operativa sobre el rate limiter de `/auth/register`
  compartido por toda la suite de Karate (no bloqueante, ya corregido).

## Contexto

Cierra la Fase 2 del plan de fases de la spec funcional (sección 8). Ya están implementadas: `Spec - Gestión de personas.md` (alta/baja de alumnos y personal, [PR #4](https://github.com/Gabriel030/agustina-bermejo-app/pull/4)) y `Spec - Estructura académica.md` (carreras, cursos, materias, correlatividades, créditos, comisiones, [PR #5](https://github.com/Gabriel030/agustina-bermejo-app/pull/5)). Falta lo último que el plan de fases pone en Fase 2: *"Servicio de inscripción a carrera/curso [...] Servicio de inscripción a comisión, validando correlatividades y cupo"*.

Verificado contra el código real (rama `develop` actualizada): las 4 entidades de inscripción (`ProgramEnrollment`, `CourseEnrollment`, `ProgramSubjectSectionEnrollment`, `CourseSubjectSectionEnrollment`) **ya existen en el modelo y en el esquema de base** — con FKs, unique constraints y cascadas ya definidas desde la spec de integridad original — pero **no tienen ninguna capa de repositorio, servicio ni controller**. Es terreno libre: esta spec no inventa un modelo de datos nuevo, diseña el comportamiento sobre el que ya está.

Un hallazgo concreto de esa verificación que condiciona todo el diseño de la baja/alta de comisión: la tabla `program_section_enrollment` tiene `UNIQUE (student_id, program_section_id)` — o sea que un alumno **no puede tener dos filas** para la misma comisión. Dar de baja y volver a anotarse a la misma comisión no puede ser "borrar e insertar de nuevo": tiene que ser **actualizar el estado de la misma fila**. Esto aparece explicado en detalle en la decisión 6.

## Decisiones tomadas

Resueltas con el dueño del producto, más varias decisiones de diseño de sentido común (documentadas igual, con su motivo, para que no queden implícitas) donde no había ambigüedad real que valiera la pena preguntar.

1. **Un alumno puede tener más de una carrera (`Program`) activa a la vez.** No se bloquea la matriculación a una segunda carrera mientras la primera sigue `ENROLLED`/`PAUSED` — caso real: alguien cursando dos tecnicaturas en simultáneo. Sí se bloquea (ver decisión 9) tener **dos matriculaciones activas a la misma carrera** al mismo tiempo — eso no es "más de una carrera", es un duplicado sin sentido.
2. **Cupo lleno → lista de espera automática, no rechazo.** Se agrega `EnrollmentStatus.WAITLISTED`. Cuando una comisión (`SubjectSection`/`CourseSubjectSection`) llega a su `capacity`, la siguiente inscripción no se rechaza: queda en `WAITLISTED`. Si más adelante alguien con una plaza ocupada (`ENROLLED`/`IN_PROGRESS`/`REGULAR`) se da de baja, el sistema promueve automáticamente — en la misma transacción de la baja, sin proceso en background — al `WAITLISTED` más antiguo (FIFO por `enrolledAt`) a `ENROLLED`.
3. **Cambiar de comisión (misma materia, mismo período) es una operación neutra, no un intento nuevo.** "Pasarme de Comisión A a Comisión B" no incrementa `attemptNumber` — sigue siendo el mismo intento de cursada, solo cambió el horario. Se modela como una operación explícita (`cambiarComision`), no como baja+alta genérico.
4. **La baja voluntaria de una materia solo es posible mientras la cursada está en curso (`ENROLLED`/`IN_PROGRESS`).** Una vez que hay resultado final (`REGULAR`, `APPROVED`, `FAILED`), dar de baja ya no tiene sentido de negocio — se rechaza. Evita "borrar" un resultado ya asentado pasándolo a `WITHDRAWN`.
5. **`ProgramSubjectSectionEnrollment` se renombra a `SubjectSectionEnrollment`.** La spec de Estructura académica ya lo dejó sugerido (no obligatorio) al renombrar `ProgramSubjectSection`→`SubjectSection`: la clase vieja quedó con un nombre que ya no tiene sentido ("no hay ningún `ProgramSubjectSection`"). Se hace acá porque es en esta spec donde la clase por fin tiene lógica de negocio real, y vale la pena que el nombre sea correcto desde el principio. Mismo criterio de siempre: la tabla física sigue siendo `program_section_enrollment` y la columna `program_section_id`, no se renombra nada a nivel de base.
6. **La inscripción a una comisión requiere indicar explícitamente `programEnrollmentId`, no solo `studentId`.** Como una `Subject` puede compartirse entre carreras (decisión 3 de Estructura académica), un alumno matriculado en dos carreras que ambas incluyen la misma materia podría, en teoría, querer cursarla "por" cualquiera de las dos. La FK `SubjectSectionEnrollment.programEnrollment` ya es obligatoria en el modelo — esta spec solo hace explícito en la API lo que el modelo ya exige: el caller (alumno o Preceptor) tiene que decir bajo qué matriculación de carrera se cursa esa materia.
7. **Baja de una comisión = actualizar el `status` de la fila existente a `WITHDRAWN`, nunca borrarla ni insertar una nueva.** Consecuencia directa del unique constraint `(student_id, program_section_id)` explicado en "Contexto". Volver a anotarse a la **misma** comisión después de una baja (dentro de la ventana de inscripción) reactiva esa misma fila (`WITHDRAWN`→`ENROLLED`), no crea una fila nueva — el intento (`attemptNumber`) no cambia, es literalmente deshacer la baja.
8. **Un intento nuevo (`attemptNumber` incrementado) solo ocurre al anotarse a una comisión de un `Term` distinto para la misma materia**, después de que el intento anterior haya terminado en `FAILED` o `WITHDRAWN`. Cursar de nuevo "Análisis I" el cuatrimestre siguiente porque se reprobó es un intento nuevo; cambiar de comisión en el mismo cuatrimestre (decisión 3) o deshacer una baja (decisión 7) no lo son.
9. **No se permite tener dos `ProgramEnrollment`/`CourseEnrollment` simultáneamente activos (`ENROLLED`/`PAUSED`) para la misma `Program`/`Course`.** Es una regla de sentido común sobre duplicados, no una decisión de negocio que hiciera falta consultar — matricularse dos veces a la misma carrera al mismo tiempo no representa ningún caso de uso real. Si la matriculación anterior ya está `WITHDRAWN`/`COMPLETED`, sí se puede crear una nueva (re-matriculación tras abandono, caso real y explícitamente soportado).
10. **No se permite estar inscripto a dos comisiones distintas de la misma materia al mismo tiempo** (ej. Comisión A y Comisión B de "Inglés I" el mismo cuatrimestre). El unique constraint de base es por `(student, section)`, no por `(student, subject)` — nada lo impide a nivel de tabla. Se agrega la validación a nivel de servicio porque cursar la misma materia dos veces en paralelo no es un caso de uso real; el caso real ("me cambio de horario") ya está cubierto por la decisión 3.
11. **El cupo cuenta las filas en `ENROLLED`, `IN_PROGRESS` y `REGULAR`.** No cuenta `WAITLISTED` (todavía no ocupan una plaza real), ni `WITHDRAWN`/`APPROVED`/`FAILED` (ya liberaron la plaza o la cursada ya terminó).
12. **La inscripción a comisión (RF de "anotarse a cursar") es autoservicio del alumno, más CRUD completo de Preceptor/Administrativo — la matriculación a carrera/curso (RF-PR-02) es exclusiva de Preceptor/Administrativo.** Esto no se preguntó porque ya está resuelto por la matriz de permisos de la spec funcional (sección 3: fila "Inscripción a materia/comisión" = `CD (propia)` para Alumno; el proceso de matriculación, sección 5 paso 5, es explícitamente accionado por el Preceptor). Un alumno elige qué cursar cada cuatrimestre por su cuenta, pero no se auto-matricula a una carrera — eso es un trámite administrativo.
13. **El alumno tiene que estar `CONFIRMADO`** (`Student.onboardingStatus`, de la spec de Gestión de personas) **y su `Person.status` tiene que ser `ACTIVE`** para cualquier alta de inscripción. Un `PROSPECTO` todavía no tiene ni username ni rol asignado (spec de Gestión de personas); un alumno dado de baja (`Person.status = DELETED`) no tiene por qué poder seguir anotándose a materias.
14. **El cálculo de progreso/egreso es de solo lectura — no dispara ningún cambio de estado automático.** `GET .../progress` devuelve créditos acumulados, materias obligatorias pendientes, y el estado de cada grupo electivo, pero **no** cambia `ProgramEnrollment.status` a `COMPLETED` por su cuenta. El cierre real del título (RF-DI-05, aprobación del Director) es Fase 4 de la spec funcional (sección 6.a, depende de `ProgramEnrollment.status = COMPLETED` pero el trámite en sí no es parte de esta spec) — alcanza con que el dato de progreso esté disponible para consultarlo.
15. **Alta de `Course` (curso corto): sigue siendo una sola operación que inscribe al alumno en todos sus módulos** (decisión 8 de Estructura académica), creando automáticamente una `CourseSubjectSectionEnrollment` por cada `CourseSubject` del curso. Si algún módulo **no tiene ninguna comisión creada** en el `Term` del curso, la matriculación al curso completo se rechaza (409) — es una falla de configuración del Preceptor, no algo que el alumno pueda resolver, y dejar al alumno "a medias" en algunos módulos sí y otros no sería peor. Si un módulo tiene **más de una comisión** en ese `Term` (dos turnos, por ejemplo), la request de alta puede indicar explícitamente qué comisión elegir para ese módulo (`sectionOverrides`); si no la indica y hay ambigüedad, también se rechaza (400) pidiendo que se aclare — no se elige una al azar.

## Alcance

- **RF-PR-02** — Alta y baja de matriculación a `Program` (carrera) y a `Course` (curso corto).
- Alta, baja, y cambio de comisión de inscripción a `SubjectSection` (materia de una carrera) — autoservicio del alumno + gestión por Preceptor/Administrativo.
- Alta automática (y su baja en cascada) de `CourseSubjectSectionEnrollment` al matricularse a un `Course`.
- **Validación de correlatividades** al intentar anotarse a una comisión de materia de una carrera (`ProgramSubjectPrerequisite`, ya modelado en Estructura académica).
- **Validación de cupo con lista de espera automática** (`capacity` de la comisión, con promoción FIFO al liberarse una plaza).
- **Validación de ventana de inscripción** (`Term.enrollmentStart`/`enrollmentEnd` para comisiones; `Program.admissionStart`/`admissionEnd` y `Course.registrationStart`/`registrationEnd` para matriculación a carrera/curso).
- **Cálculo de progreso/egreso de una carrera** (créditos acumulados, obligatorias pendientes, estado de grupos electivos) y de un curso (módulos pendientes) — de solo lectura.

**Explícitamente fuera de esta spec:**

- El trámite de emisión de título/egreso en sí (RF-DI-05, aprobación del Director, sección 6.a de la spec funcional) — Fase 4.
- Pago de matrícula/cuotas (`Payment`, sección 5 paso 6 de la spec funcional) — Fase 4. Esta spec no chequea deuda antes de matricular ni antes de inscribir a una comisión.
- Todo lo de Fase 3: asistencia, carga de notas (`GradeItem`), mesas de examen. El estado `EnrollmentStatus.APPROVED`/`REGULAR`/`FAILED` que esta spec **lee** para validar correlatividades tiene que poder llegar a existir por algún otro medio (hoy no hay ningún servicio que cargue una nota o cierre una cursada) — se documenta como deuda técnica, no se resuelve acá.
- Tamaño máximo de la lista de espera, o notificaciones al alumno cuando es promovido — el mecanismo de promoción es síncrono e inmediato (decisión 2), sin límite de cola ni sistema de avisos.

## Diseño técnico

### 1. Estado actual relevante (verificado leyendo el código, no asumido)

- Las 4 entidades de enrollment (`entity/ProgramEnrollment.java`, `entity/CourseEnrollment.java`, `entity/ProgramSubjectSectionEnrollment.java`, `entity/CourseSubjectSectionEnrollment.java`) existen con sus campos, FKs, `@Version` (optimistic locking) y cascadas ya definidas desde `V1`-`V4`. **Cero repositorios, servicios o controllers las usan** — confirmado por grep en todo `repository/`, `service/`, `controller/`.
- `ProgramSubjectSectionEnrollment.subjectSection` (`entity/ProgramSubjectSectionEnrollment.java`) ya es de tipo `SubjectSection` (renombrado en la spec de Estructura académica, cambio mecánico sin lógica) — columna física sigue siendo `program_section_id`.
- `program_section_enrollment` tiene `UNIQUE (student_id, program_section_id)`; `course_section_enrollment` tiene `UNIQUE (student_id, course_section_id)` — ambas ya existen, no se tocan.
- `EnrollmentStatus` (`ENROLLED, IN_PROGRESS, REGULAR, APPROVED, FAILED, WITHDRAWN`) se persiste como `varchar` libre (`@Enumerated(STRING)`), sin `CHECK` de valores en base — agregar `WAITLISTED` no requiere migración.
- `ProgramEnrollmentStatus` (`ENROLLED, PAUSED, COMPLETED, WITHDRAWN`) es un enum aparte, usado solo por `ProgramEnrollment` — no necesita `WAITLISTED` (`Program` no tiene concepto de cupo).
- `Program.admissionStart`/`admissionEnd`, `Course.registrationStart`/`registrationEnd`, `Term.enrollmentStart`/`enrollmentEnd` ya existen (Estructura académica) — esta spec es la primera en leerlos para bloquear algo de verdad.
- `ProgramSubject` (entrada de plan Program×Subject) ya tiene `credits`, `electiveGroup` (nullable = obligatoria) — `ProgramSubjectRepository.findByProgramIdAndSubjectId` ya existe y es la pieza clave para resolver "qué exige esta carrera para esta materia" a partir de una `SubjectSection` (que solo conoce su `Subject`, no la `Program`).
- `Student.onboardingStatus` (`PROSPECTO`/`CONFIRMADO`) y `Person.status` (`StatusType`) ya existen (Gestión de personas) — se usan para la validación de la decisión 13.
- No existe ningún unique constraint `(student, program)` en `program_enrollment` ni `(student, course)` en `course_enrollment` — la validación de "no duplicar matriculación activa" (decisión 9) es responsabilidad del servicio, no de la base.

### 2. Entidades nuevas / modificadas

**`EnrollmentStatus.java` — agregar `WAITLISTED`:**
```java
public enum EnrollmentStatus {
    ENROLLED, IN_PROGRESS, REGULAR, APPROVED, FAILED, WITHDRAWN, WAITLISTED
}
```
Sin migración (ver "Estado actual relevante").

**`ProgramSubjectSectionEnrollment.java` renombrada a `entity/SubjectSectionEnrollment.java`** (decisión 5) — mismos campos, mismo `@Table`/`@JoinColumn` físicos, javadoc actualizado explicando que ahora sí tiene lógica de negocio real. El campo `subjectSection` no cambia de nombre (ya se había renombrado en la spec anterior).

Cascada de referencias a actualizar por el rename (mecánico, sin cambio de comportamiento):
- `GradeItem.programSubjectSectionEnrollment` — el campo puede quedarse con ese nombre (pertenece a `GradeItem`, de Fase 3, fuera de esta spec) pero su tipo pasa a `SubjectSectionEnrollment`.

**Sin nuevos campos en ninguna entidad** — no hace falta un campo de "posición en la cola" para la lista de espera: se ordena por `enrolledAt` (ya existe), que representa el momento en que se creó la fila, sea cual sea el estado inicial (`ENROLLED` o `WAITLISTED`). Al promover de `WAITLISTED` a `ENROLLED` **no se actualiza `enrolledAt`** — sigue representando cuándo se anotó, no cuándo consiguió la plaza; es un dato más honesto para reportes.

### 3. Migraciones

**Ninguna.** El enum nuevo (`WAITLISTED`) no tiene `CHECK` que actualizar, y el rename de entidad no toca nombres físicos. Esta es la primera spec de esta serie sin ningún archivo en `db/migration/`.

### 4. Repositorios nuevos (`repository/`)

- **`ProgramEnrollmentRepository`**: `findByStudentId(Long)`, `findByStudentIdAndProgramIdAndStatusIn(Long, Long, List<ProgramEnrollmentStatus>)` (para la validación de duplicado activo, decisión 9).
- **`CourseEnrollmentRepository`**: `findByStudentId(Long)`, `findByStudentIdAndCourseIdAndStatusIn(Long, Long, List<EnrollmentStatus>)`.
- **`SubjectSectionEnrollmentRepository`**: `findByProgramEnrollmentId(Long)`, `findBySubjectSectionIdAndStatusIn(Long, List<EnrollmentStatus>)` (cupo ocupado, decisión 11), `findFirstBySubjectSectionIdAndStatusOrderByEnrolledAtAsc(Long, EnrollmentStatus)` (siguiente en la lista de espera, decisión 2), `findByProgramEnrollmentIdAndSubjectSection_Subject_IdAndStatusIn(Long, Long, List<EnrollmentStatus>)` (chequeo de "misma materia, otra comisión", decisión 10, y de historial para correlatividades), `findByStudentIdAndSubjectSectionId(Long, Long)` (resolver la fila existente al reactivar tras una baja, decisión 7).
- **`CourseSubjectSectionEnrollmentRepository`**: mismo patrón que el anterior, sobre `CourseEnrollment`/`CourseSubjectSection`.

### 5. Excepciones de dominio nuevas (`exception/`)

| Excepción | HTTP | Cuándo |
|---|---|---|
| `ProgramEnrollmentNotFoundException` | 404 | id de matriculación a carrera inexistente |
| `CourseEnrollmentNotFoundException` | 404 | id de matriculación a curso inexistente |
| `SectionEnrollmentNotFoundException` | 404 | id de inscripción a comisión inexistente (ambos lados, program/course) |
| `StudentNotConfirmedException` | 400 | `Student.onboardingStatus != CONFIRMADO` (decisión 13) |
| `StudentNotActiveException` | 400 | `Person.status != ACTIVE` (decisión 13) |
| `AlreadyEnrolledInProgramException` | 409 | ya existe una matriculación activa a esa `Program` (decisión 9) |
| `AlreadyEnrolledInCourseException` | 409 | ídem para `Course` |
| `AdmissionWindowClosedException` | 400 | fuera de `Program.admissionStart`/`admissionEnd` o `Course.registrationStart`/`registrationEnd` |
| `EnrollmentWindowClosedException` | 400 | fuera de `Term.enrollmentStart`/`enrollmentEnd` al anotarse a una comisión |
| `ProgramEnrollmentRequiredException` | 400 | se intenta inscribir a una comisión con un `programEnrollmentId` que no está `ENROLLED`/`PAUSED` |
| `PrerequisiteNotMetException` | 400 | el alumno no cumple una correlatividad de la materia (a diferencia de `InvalidPrerequisiteException`/`CircularPrerequisiteException` de Estructura académica, que son errores de *configuración* de la correlatividad, esta es sobre el *alumno puntual*) |
| `AlreadyEnrolledInSubjectException` | 409 | ya tiene una fila activa en OTRA comisión de la misma materia (decisión 10) |
| `CannotWithdrawException` | 409 | se intenta dar de baja una inscripción que ya no está `ENROLLED`/`IN_PROGRESS` (decisión 4), o una matriculación a carrera/curso que ya está `WITHDRAWN`/`COMPLETED` |
| `IncompleteSectionSetupException` | 409 | al matricular a un `Course`, algún `CourseSubject` no tiene ninguna comisión en el `Term` del curso (decisión 15) |
| `AmbiguousSectionException` | 400 | al matricular a un `Course`, algún `CourseSubject` tiene más de una comisión en el `Term` y no se indicó cuál elegir (decisión 15) |

Todas agregadas a `GlobalExceptionHandler` agrupadas por status, mismo patrón que las specs anteriores.

### 6. Servicios propuestos (`service/`)

- **`ProgramEnrollmentService`**:
  - `matricular(Long studentId, CreateProgramEnrollmentRequest)`: valida `Student` `CONFIRMADO`+`ACTIVE` (400 si no), valida `Program` existe, valida ventana de admisión (`admissionStart`/`admissionEnd`, si están seteados), valida que no haya ya una matriculación activa a esa `Program` (409 `AlreadyEnrolledInProgramException`), crea `ProgramEnrollment` con `status=ENROLLED`, `enrollmentDate=now()`.
  - `darDeBaja(Long id, motivo opcional)`: valida que `status` sea `ENROLLED`/`PAUSED` (409 si no), pasa a `WITHDRAWN`. **No** da de baja en cascada las `SubjectSectionEnrollment` asociadas — eso lo maneja el alumno/Preceptor por separado si corresponde (una baja de carrera no borra el historial de cursadas).
  - `verDetalle(Long id)`, `listarPorAlumno(Long studentId)`.
  - `calcularProgreso(Long id)`: ver algoritmo abajo — el corazón de la decisión 14.
- **`CourseEnrollmentService`**:
  - `matricular(Long studentId, CreateCourseEnrollmentRequest)`: valida `Student`, valida ventana (`Course.registrationStart`/`registrationEnd`), valida no-duplicado (409 `AlreadyEnrolledInCourseException`), y **resuelve automáticamente una comisión por cada `CourseSubject`** del curso en el `Term` del curso:
    ```
    para cada courseSubject en Course.courseSubjectList (status ACTIVE):
        secciones := CourseSubjectSectionRepository.findByCourseSubjectIdAndStatus(courseSubject.id, ACTIVE)
                        .filter(term == course.term)
        si secciones está vacío:
            lanzar IncompleteSectionSetupException
        si secciones tiene más de una:
            elegida := request.sectionOverrides.get(courseSubject.id)
            si elegida es null:
                lanzar AmbiguousSectionException
        si no:
            elegida := secciones[0]
        crear CourseSubjectSectionEnrollment(courseEnrollment, elegida, status=ENROLLED o WAITLISTED según cupo)
    ```
    Todo dentro de la misma transacción que crea el `CourseEnrollment` — si cualquier módulo falla la validación, se aborta todo (no queda un alumno matriculado "a medias").
  - `darDeBaja(Long id)`: pasa `CourseEnrollment.status` a `WITHDRAWN`. Tampoco da de baja en cascada las sub-inscripciones (mismo criterio que `ProgramEnrollmentService`).
  - `verDetalle`, `listarPorAlumno`, `calcularProgreso` (más simple que el de `Program`: todos los `CourseSubject` `APPROVED`, sin créditos ni electivas — decisión 7 de Estructura académica).
- **`SubjectSectionEnrollmentService`** (la pieza más grande de esta spec):
  - `inscribir(Long programEnrollmentId, CreateSectionEnrollmentRequest)`:
    1. Valida `ProgramEnrollment` existe y está `ENROLLED`/`PAUSED` (400 `ProgramEnrollmentRequiredException` si no).
    2. Valida `Student` `CONFIRMADO`+`ACTIVE`.
    3. Valida ventana de inscripción del `Term` de la `SubjectSection` (`EnrollmentWindowClosedException` si está fuera de `enrollmentStart`/`enrollmentEnd`, cuando están seteados).
    4. Valida que no haya ya una fila **activa** (`ENROLLED`/`IN_PROGRESS`/`WAITLISTED`) para esa `(programEnrollment, subject)` en otra comisión (409 `AlreadyEnrolledInSubjectException` — decisión 10). Si ya existe una fila para **esta misma** comisión en `WITHDRAWN`, la reactiva (decisión 7) en vez de crear una nueva.
    5. **Valida correlatividades** — algoritmo abajo. 400 `PrerequisiteNotMetException` si falta alguna.
    6. Calcula cupo: cuenta filas `ENROLLED`/`IN_PROGRESS`/`REGULAR` de esa `SubjectSection` (decisión 11); si `capacity` es `null` o el conteo es menor, `status=ENROLLED`; si no, `status=WAITLISTED`.
    7. Persiste (o reactiva) con `attemptNumber` calculado (decisión 8: cuenta cuántos intentos previos `FAILED`/`WITHDRAWN` tiene el alumno para ese `Subject` bajo esa `Program`, +1).
  - `darDeBaja(Long id)`: valida `status` `ENROLLED`/`IN_PROGRESS` (409 `CannotWithdrawException` si no — decisión 4), pasa a `WITHDRAWN`, `droppedAt=now()`, y **si el estado anterior era `ENROLLED`/`IN_PROGRESS`** (liberó una plaza real, no una waitlist) dispara la promoción:
    ```
    función promoverSiguienteEnListaDeEspera(sectionId):
        siguiente := repo.findFirstBySubjectSectionIdAndStatusOrderByEnrolledAtAsc(sectionId, WAITLISTED)
        si siguiente existe:
            siguiente.status := ENROLLED
            guardar(siguiente)
    ```
    Se corre en la misma transacción de la baja — sin job en background, sin polling (decisión 2).
  - `cambiarComision(Long id, ChangeSectionRequest)` (decisión 3): valida `status` `ENROLLED`/`IN_PROGRESS` de la fila origen, valida que la comisión destino sea de la **misma** `Subject` (si no, 400 — esto no es "cambiar de comisión", es inscribirse a otra materia, usa `inscribir`), da de baja la fila origen (dispara promoción de lista de espera igual que cualquier baja) **sin** cambiar `attemptNumber`, e inscribe (o reactiva) en la comisión destino **reusando el mismo `attemptNumber`** de la fila origen — no se recalcula como si fuera un intento nuevo.
  - `listarPorMatriculacion(Long programEnrollmentId)`.
- **`CourseSectionEnrollmentService`**: expone solo lectura (`listarPorMatriculacion`) y `darDeBaja` de un módulo puntual (por si el alumno reprueba un módulo del curso y hay que sacarlo de ese módulo sin afectar el resto) — el alta es exclusivamente automática desde `CourseEnrollmentService.matricular`, no hay un endpoint de alta manual por módulo (decisión 15, coherencia con "una sola alta, todos los módulos incluidos" de Estructura académica).

  **Algoritmo de validación de correlatividades** (usa lo ya modelado en Estructura académica — `ProgramSubjectPrerequisite`, `RequirementType`):
  ```
  función validarCorrelatividades(programEnrollment, subjectSection):
      programSubject := ProgramSubjectRepository.findByProgramIdAndSubjectId(
                             programEnrollment.program.id, subjectSection.subject.id)
      si programSubject no existe:
          // la Subject de esta comisión no está en el plan de ESTA carrera — no debería
          // pasar si la UI arma bien las opciones, pero se rechaza igual, no es un 500.
          lanzar PrerequisiteNotMetException
      para cada prereq en ProgramSubjectPrerequisiteRepository.findByProgramSubjectId(programSubject.id):
          estadosQueSirven := si prereq.requirementType == APPROVED: [APPROVED]
                              si no (PASSED_COURSEWORK): [REGULAR, APPROVED]
          cumplida := SubjectSectionEnrollmentRepository
                          .findByProgramEnrollmentIdAndSubjectSection_Subject_IdAndStatusIn(
                              programEnrollment.id, prereq.prerequisiteProgramSubject.subject.id, estadosQueSirven)
                          .noEstaVacío()
          si no cumplida:
              lanzar PrerequisiteNotMetException
  ```
  Nota importante de diseño: la búsqueda de "¿el alumno ya cumplió esto?" está **scopeada a la misma `programEnrollment`** (la misma carrera), no a cualquier cursada del alumno en cualquier carrera — coherente con la decisión 16 de Estructura académica ("correlatividades solo dentro de la misma carrera"): si la Carrera B exige "Física I aprobada" y el alumno la aprobó cursándola por la Carrera A (mismo `Subject` compartido), **no cuenta** para la Carrera B a menos que también la haya cursado con una `SubjectSectionEnrollment` bajo su `ProgramEnrollment` de la Carrera B. Es una decisión deliberada, no un descuido: cada carrera es responsable de certificar su propio recorrido, aunque el contenido de la materia sea el mismo.

  **Algoritmo de cálculo de progreso** (`ProgramEnrollmentService.calcularProgreso`, decisión 14):
  ```
  función calcularProgreso(programEnrollment):
      entradas := ProgramSubjectRepository.findByProgramId(programEnrollment.program.id)
      aprobadas := para cada entrada, ¿existe SubjectSectionEnrollment con
                   programEnrollment=este y subjectSection.subject=entrada.subject y status=APPROVED?

      obligatoriasPendientes := entradas donde electiveGroup == null y NO está en aprobadas
      creditosAcumulados := suma de entrada.credits para cada entrada en aprobadas

      gruposElectivos := para cada ProgramElectiveGroup de esta Program:
          aprobadasDelGrupo := aprobadas.filter(entrada.electiveGroup == este grupo)
          { grupo, cantidadAprobada: |aprobadasDelGrupo|, minRequired, maxAllowed,
            cumplido: |aprobadasDelGrupo| >= minRequired }

      devolver {
          creditosAcumulados, creditosRequeridos: programEnrollment.program.totalCreditsRequired,
          obligatoriasPendientes (lista de Subject.name),
          gruposElectivos (lista de estado por grupo),
          elegibleParaCompletar: obligatoriasPendientes.vacío()
                                 AND creditosAcumulados >= creditosRequeridos
                                 AND todos los gruposElectivos.cumplido
      }
  ```
  `elegibleParaCompletar` es informativo (decisión 14) — no cambia ningún estado.

### 7. DTOs propuestos (`dto/`)

```java
public record CreateProgramEnrollmentRequest(@NotNull Long programId) {}

public record CreateCourseEnrollmentRequest(
        @NotNull Long courseId,
        Map<Long, Long> sectionOverrides) {} // courseSubjectId -> sectionId, solo si hace falta desambiguar

public record CreateSectionEnrollmentRequest(@NotNull Long sectionId) {}

public record ChangeSectionRequest(@NotNull Long newSectionId) {}

public record ProgramEnrollmentResponse(
        Long id, Long studentId, Long programId, String status,
        LocalDateTime enrollmentDate, LocalDateTime completionDate) {}

public record CourseEnrollmentResponse(
        Long id, Long studentId, Long courseId, String status,
        LocalDateTime enrollmentDate, LocalDateTime completionDate) {}

public record SectionEnrollmentResponse(
        Long id, Long programEnrollmentId, Long sectionId, String subjectName,
        String status, Integer attemptNumber, LocalDateTime enrolledAt, LocalDateTime droppedAt) {}

public record ElectiveGroupProgressResponse(
        Long electiveGroupId, String electiveGroupName,
        Integer cantidadAprobada, Integer minRequired, Integer maxAllowed, boolean cumplido) {}

public record ProgramProgressResponse(
        Long programEnrollmentId, Integer creditosAcumulados, Integer creditosRequeridos,
        List<String> obligatoriasPendientes, List<ElectiveGroupProgressResponse> gruposElectivos,
        boolean elegibleParaCompletar) {}

public record CourseProgressResponse(
        Long courseEnrollmentId, List<String> modulosPendientes, boolean elegibleParaCompletar) {}
```

### 8. Endpoints y autorización

Según decisión 12: matriculación a carrera/curso es exclusiva de Preceptor/Administrativo; inscripción a comisión es autoservicio del alumno (bajo `/me/...`) además de gestión completa por Preceptor/Administrativo (bajo las rutas directas). El patrón `/me/...` ya lo estableció `PUT /me` en la spec de Gestión de personas — mismo mecanismo: resolver el `Student` desde el `sub` del JWT, nunca desde un id de la URL.

```
POST   /students/{id}/program-enrollments      CreateProgramEnrollmentRequest   -> 201  PRECEPTOR|ADMINISTRATIVO
POST   /program-enrollments/{id}/withdraw                                       -> 204  PRECEPTOR|ADMINISTRATIVO
GET    /students/{id}/program-enrollments                                       -> 200  PRECEPTOR|ADMINISTRATIVO|DIRECTOR
GET    /program-enrollments/{id}                                                -> 200  PRECEPTOR|ADMINISTRATIVO|DIRECTOR
GET    /program-enrollments/{id}/progress                                       -> 200  PRECEPTOR|ADMINISTRATIVO|DIRECTOR

POST   /students/{id}/course-enrollments       CreateCourseEnrollmentRequest    -> 201  PRECEPTOR|ADMINISTRATIVO
POST   /course-enrollments/{id}/withdraw                                        -> 204  PRECEPTOR|ADMINISTRATIVO
GET    /course-enrollments/{id}                                                 -> 200  PRECEPTOR|ADMINISTRATIVO|DIRECTOR
GET    /course-enrollments/{id}/progress                                        -> 200  PRECEPTOR|ADMINISTRATIVO|DIRECTOR

POST   /program-enrollments/{id}/section-enrollments  CreateSectionEnrollmentRequest -> 201  PRECEPTOR|ADMINISTRATIVO
POST   /section-enrollments/{id}/withdraw                                       -> 204  PRECEPTOR|ADMINISTRATIVO
POST   /section-enrollments/{id}/change-section       ChangeSectionRequest      -> 200  PRECEPTOR|ADMINISTRATIVO
GET    /program-enrollments/{id}/section-enrollments                            -> 200  PRECEPTOR|ADMINISTRATIVO|DIRECTOR

-- Autoservicio del alumno (resuelve su propio Student desde el JWT, igual que PUT /me) --
GET    /me/program-enrollments                                                  -> 200  cualquier rol autenticado (solo trae lo propio)
GET    /me/program-enrollments/{id}/progress                                    -> 200  ídem, 404 si el enrollment no es del alumno autenticado
POST   /me/section-enrollments                 CreateSectionEnrollmentRequest   -> 201  cualquier rol autenticado
POST   /me/section-enrollments/{id}/withdraw                                    -> 204  ídem
POST   /me/section-enrollments/{id}/change-section  ChangeSectionRequest        -> 200  ídem
GET    /me/section-enrollments                                                  -> 200  ídem
```

Nota sobre `GET /me/program-enrollments/{id}/progress`: si el `programEnrollmentId` de la URL no pertenece al alumno autenticado, se devuelve 404 (no 403) — mismo criterio de no confirmar por otra vía que el id existe, ya usado en la spec de Gestión de personas para `PUT /me`.

## Preguntas abiertas (menores, no bloquean el arranque)

1. **¿Hace falta un tope de reintentos** (cursar la misma materia más de N veces)? No se pidió, se deja sin límite — `attemptNumber` queda como dato informativo/de reporte, no como una validación bloqueante.
2. **¿La promoción desde lista de espera debería notificar al alumno** (email, push)? No hay ningún mecanismo de notificaciones en el sistema todavía (ni siquiera el de recuperación de contraseña envía emails reales, solo loguea el token) — queda fuera hasta que exista esa infraestructura.
3. **¿`PAUSED` (`ProgramEnrollmentStatus`) se usa en algún flujo de esta spec?** El enum ya lo tenía desde antes de esta spec, pero ningún caso de uso descripto acá lo dispara (no hay "pausar matriculación" en el alcance) — queda el valor en el enum sin una acción que lo setee, listo para cuando haga falta.

## Deuda técnica

- El estado `EnrollmentStatus.APPROVED`/`REGULAR`/`FAILED` que esta spec **usa** para validar correlatividades y progreso no tiene ningún mecanismo que lo **produzca** todavía — hace falta Fase 3 (carga de notas/cierre de cursada) para que estos estados dejen de ser solo alcanzables insertando filas a mano en un test. Documentado para que quien encare Fase 3 sepa que estos varios lugares ya *leen* ese estado.
- Tope de lista de espera y notificaciones (ver preguntas abiertas 1-2).
- `GradeItem` sigue con su diseño de dos mecanismos de notas conviviendo (`EvaluationScheme` plano + `GradeItem` relacional) — deuda ya señalada en Estructura académica, sigue sin tocarse.

## Verificación (cuando se implemente)

Cada caso de uso con un test de integración real, contra Postgres vía Testcontainers.

- Matricular a un alumno `PROSPECTO` (no `CONFIRMADO`) → 400. Matricular dos veces a la misma `Program` sin dar de baja la primera → 409.
- Matricular fuera de la ventana de admisión (`admissionStart`/`admissionEnd` seteados y "ahora" fuera de rango) → 400.
- Inscribir a una comisión sin `programEnrollmentId` `ENROLLED` → 400.
- Inscribir a una comisión sin cumplir una correlatividad `APPROVED` → 400. Con la correlatividad cumplida **en otra carrera** (mismo `Subject` compartido, pero bajo otro `ProgramEnrollment`) → sigue en 400 (verifica el scope-por-carrera explícito en el algoritmo).
- Inscribir a dos comisiones distintas de la misma materia en simultáneo → 409. Cambiar de comisión de la misma materia → 200, mismo `attemptNumber`.
- Llenar el cupo de una comisión y anotar uno más → `status=WAITLISTED`. Dar de baja a alguien `ENROLLED` → el `WAITLISTED` más antiguo pasa a `ENROLLED` automáticamente, en la misma request.
- Dar de baja una materia con nota final ya cargada (`APPROVED`/`FAILED`) → 409.
- Dar de baja y volver a anotarse a la **misma** comisión dentro de la ventana → reactiva la misma fila (mismo `id`, mismo `attemptNumber`), no crea una fila nueva (verificable por el unique constraint: un segundo insert real fallaría).
- Matricular a un `Course` cuyo `CourseSubject` no tiene ninguna comisión en el `Term` del curso → 409, y **no** queda ninguna fila de `CourseEnrollment` creada (todo o nada, misma transacción).
- Matricular a un `Course` con un `CourseSubject` que tiene 2 comisiones, sin `sectionOverrides` → 400. Con `sectionOverrides` indicando cuál → 201, cada módulo con la comisión correcta.
- `GET .../progress` de una carrera con todas las obligatorias aprobadas y créditos suficientes → `elegibleParaCompletar=true`, sin que `ProgramEnrollment.status` haya cambiado solo.
- `GET /me/program-enrollments/{id}/progress` con el id de la matriculación de OTRO alumno → 404.
- Todos los endpoints de matriculación a carrera/curso sin rol Preceptor/Administrativo → 403. Los de `/me/...` con cualquier rol autenticado → 200/201, pero solo devuelven/afectan lo propio del alumno del token.
