---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop (Fase 2 completa — PR #4, #5, #7)
---

# Spec técnica — Evaluación y asistencia (Fase 3)

**Este documento es solo diseño — todavía no se implementó nada de lo que describe.** Compañero de [[Spec funcional - Evaluación y asistencia]] (esa spec trae los casos de uso y reglas en lenguaje de producto; esta trae entidades, migraciones, servicios, algoritmos y endpoints). Escrito para que lo tome un agente o desarrollador que no participó del diseño — cada decisión está explicada con su motivo, cada pieza técnica nombra el archivo/paquete exacto.

## Estado de QA (backfill)

| Fecha | Karate | Bruno | Estado | PR |
|---|---|---|---|---|
| 2026-08-28 | ✅ completo | 🟡 parcial | ✅ Cubierto | [#22](https://github.com/Gabriel030/agustina-bermejo-app/pull/22) |

`AttendanceController` y `GradeItemController` quedan sin ninguna
cobertura Bruno — `ExamBoardController`/`ExamBoardRegistrationController`/
`MeExamBoardRegistrationController` sí están completos (el segundo y
tercero con Bruno parcial, ver `qa/bruno/BACKFILL.md`).

**Deuda técnica relacionada** (ver [[Deuda técnica y gaps de QA]]):
- Entrada 5 — no hay endpoint para crear un `EvaluationScheme`.
- Entrada 7 — no hay forma de obtener credenciales de Docente
  funcionales solo por HTTP (bloquea Bruno para `Attendance`/`GradeItem`
  por completo).
- Entrada 8 — `Subject.maxFinalExamAttempts` no es configurable por API.

## Contexto

Verificado leyendo el código real de la rama `develop` (no asumido):

- **`GradeItem`** (`entity/GradeItem.java`) ya existe completo desde `V1__baseline.sql`: `@Version`, CHECK XOR `course_section_enrollment_id`/`program_section_enrollment_id` (`V2__critical_integrity.sql` + `V4__numeric_ranges.sql`, que además valida `weight` entre 0 y 1), campos `type` (`GradeItemType`: `EXAM`/`TP`/`FINAL`), `sequenceNumber`, `weight`, `date`, `score`, `maxScore`, `comments`. **Cero repository/service/controller/DTO** — confirmado por grep exhaustivo en todo `src/`. Terreno libre a nivel de infraestructura, mismo punto de partida que tenían las entidades de Inscripciones académicas antes de esa spec.
- **`EvaluationScheme`** (`entity/EvaluationScheme.java`, desde `V1__baseline.sql`) es deuda técnica activa, ya señalada explícitamente en la spec de Estructura académica: mezcla la *definición* del esquema (`examCountExpected`, `tpCountExpected`, `hasFinal`, `finalWeight`, `aggregationMethod`) con un bloque de **11 campos `Double` sueltos** que parecen notas ya cargadas (`firstExam`, `firstExamRecovery`, `secondExam`, `secondExamRecovery`, `thirdExam`, `thirdExamRecovery`, `finalExam`, `finalExamRecoveryFirstAttempt/SecondAttempt/ThirdAttempt`, `generalAverage`) — sin ninguna relación a `GradeItem`. Grep confirma: **ninguno de esos 11 campos se lee ni se escribe en ningún service** — son código muerto desde que se creó la entidad. No hay `EvaluationSchemeRepository`; el único acceso hoy es `EntityManager.find` puntual desde `SubjectSectionService`/`CourseSectionService` al asignar un esquema (por ID ya existente en base) a una comisión.
- **`SubjectSectionEnrollment`/`CourseSubjectSectionEnrollment`** ya tienen `finalScore` (Double), `finalGradeType` (String) y `status` (`EnrollmentStatus`, incluye `REGULAR`/`APPROVED`/`FAILED`). Grep exhaustivo (`main/` y `test/`) confirma: **`finalScore`/`finalGradeType` no se leen ni se escriben en ningún lugar del código de producción**, y `REGULAR`/`APPROVED`/`FAILED` **nunca se asignan** en producción — solo se *leen* como filtro (correlatividades, cálculo de progreso) y se setean a mano en tests para simular datos.
- **`Instructor`** (`entity/Instructor.java`) existe: entidad mínima 1:1 con `Person`. **No existe ningún patrón `CurrentInstructorService`** (análogo a `CurrentStudentService`, ya usado por los endpoints `/me/...` de Inscripciones académicas) — hay que construirlo.
- **`SubjectSectionInstructor`/`CourseSubjectSectionInstructor`** (asignación docente↔comisión, con rol `InstructorRole`: `LEAD`/`ASSISTANT`/`PRACTICAL`/`LAB`/`GUEST`) ya existen con service/controller/DTO completos (`SubjectSectionService.asignarDocente`/`listarDocentes`, ídem `CourseSectionService`). Sus repositorios (`SubjectSectionInstructorRepository`/`CourseSubjectSectionInstructorRepository`) solo tienen `findBySectionId` — **no existe** ningún método para resolver "las comisiones de un instructor", necesario para validar "¿esta comisión es mía?".
- **`Attendance`, `ExamBoard`, `ExamSession`, `Payment`, `Invoice`** no existen en ningún lado (entidad, migración, test) — confirmado por grep. Terreno libre total.
- Última migración: `V18__section_cleanup_and_naming.sql`. Esta spec agrega `V19`.

## Decisiones tomadas

1. **`GradeItem` no cambia de estructura — solo se le construye la capa de infraestructura que falta.** Ya tiene todo lo necesario (XOR, `@Version`, tipo, secuencia, peso). No hace falta tocar el schema de esta entidad.

2. **Se resuelve la deuda técnica de `EvaluationScheme`: se eliminan los 11 campos planos sin uso y se agregan los umbrales que realmente hacen falta para calcular resultados.** Confirmado por grep que ningún service lee/escribe esos campos — no hay comportamiento que preservar. Se agregan `minRegularGrade` (Double, nullable) y `minApprovalGrade` (Double, nullable): el mínimo para quedar `REGULAR` tras la cursada y el mínimo para `APPROVED` (en el final, o en el promedio si `hasFinal=false`). Sin esto, el algoritmo de recálculo de resultado (decisión 6) no tiene con qué comparar — sería inventar un número institucional (ej. "6") sin que el doc funcional lo especifique, que es peor que dejarlo configurable y nulo hasta que el instituto lo defina explícitamente por comisión. Migración `V19` con `ALTER TABLE evaluation_scheme DROP COLUMN ...` (11 columnas) + `ADD COLUMN min_regular_grade`, `min_approval_grade`.

3. **`Attendance` referencia la fila de inscripción específica (`SubjectSectionEnrollment`/`CourseSubjectSectionEnrollment`), no `(student, section)` suelto.** Mismo criterio que `GradeItem`: como puede haber múltiples intentos (`attemptNumber`) de la misma materia en Terms distintos, atar la asistencia a la fila de inscripción (que ya identifica intento + comisión + alumno de forma unívoca) evita ambigüedad si un alumno recursa. XOR igual que `GradeItem` (CHECK + `@PrePersist`/`@PreUpdate`, mismo patrón, no hace falta inventar uno nuevo).

4. **Constraint de integridad central de esta spec: no se puede cargar asistencia duplicada para el mismo alumno, la misma comisión y la misma fecha de clase.** Con el XOR de la decisión 3, un unique constraint simple no alcanza (dos columnas nullable). Se resuelve con **dos índices únicos parciales** (`WHERE ... IS NOT NULL`), uno por cada lado del XOR — ver sección "Migraciones". Es la pieza de integridad de datos más importante de la spec: sin esto, un Docente que carga asistencia dos veces por error (doble click, recarga de página) duplica silenciosamente el historial y rompe cualquier cálculo de "% de inasistencias".

5. **"Libre por inasistencias" es un valor calculado en el momento de la consulta, nunca un campo persistido.** El propio doc funcional lo pide explícitamente (sección 7). El porcentaje máximo de ausentismo permitido se configura por comisión (`maxAbsencePercentage`, Double nullable, nuevo campo en `SubjectSection`/`CourseSubjectSection`) — el doc dice "definido por comisión", no por esquema de evaluación ni global.
    - **Efectos de "libre", confirmados por el usuario el 2026-10-03 (QA ronda 3, B-p4-26):** "libre" bloquea seguir con la materia, pero **nunca genera un estado definitivo**.
        - Mientras el alumno está libre, las notas no le dan REGULAR ni PROMOCIÓN: la inscripción queda como estaba (por ejemplo `IN_PROGRESS`). Nunca pasa a FAILED por faltas.
        - Mientras está libre no puede inscribirse a un final (409 `STUDENT_FREE_BY_ABSENCES`).
        - Si justifica inasistencias y baja del máximo, recupera lo que ganó por notas. Cuando una asistencia cambia de estado (justificación directa, aprobación de un comprobante, aprobación de una solicitud de cambio), se publica `AttendanceStatusChangedEvent` y `CourseworkConditionRecalculator` recalcula la condición de esa inscripción.
        - Un alumno que ya quedó REGULAR conserva la regularidad aunque después sume faltas, y puede rendir el final.
    - **Escala:** `maxAbsencePercentage` y el ausentismo calculado están en 0-100 (#124). `JUSTIFIED` no cuenta como inasistencia, `JUSTIFICATION_PENDING` sí (#130). El docente no puede cargar `JUSTIFIED` ni `JUSTIFICATION_PENDING` directo: eso pasa por el circuito de justificación.

6. **El resultado de la cursada (`REGULAR`/`APPROVED`/`FAILED`) se recalcula automáticamente y en la misma transacción cada vez que se carga o edita un `GradeItem`.** Nunca lo decide el Docente a mano tocando el `status` — se deriva de las notas cargadas + el esquema. Algoritmo completo en la sección de servicios. Esto es lo que resuelve la deuda técnica documentada en la spec de Inscripciones académicas.

7. **Mesas de examen (`ExamBoard`) se organizan por `Subject`/`CourseSubject` + `Term`, no por comisión.** Un alumno regular en una materia puede rendir en cualquier mesa de esa materia en ese período, sin importar en qué comisión cursó — coherente con que las materias ya se comparten entre carreras (Estructura académica, decisión 3) y con que la regularidad se valida contra la `SubjectSectionEnrollment` del alumno, no contra la comisión de la mesa.

8. **La inscripción a una mesa de examen (`ExamBoardRegistration`) referencia la `SubjectSectionEnrollment`/`CourseSubjectSectionEnrollment` puntual del alumno (no solo el `Student`), y valida que esté `REGULAR`.** Mismo criterio de scope-por-carrera que las correlatividades de Inscripciones académicas: si la materia se comparte entre dos carreras, hay que decir explícitamente por cuál se rinde.

9. **La nota final que carga el Docente vive únicamente en `GradeItem` (tipo `FINAL`) — `ExamBoardRegistration` NO duplica el puntaje.** Si `ExamBoardRegistration` tuviera su propio campo de nota, sería exactamente el mismo error que ya está documentado en `EvaluationScheme` (dos mecanismos de notas conviviendo). `ExamBoardRegistration.status` (`REGISTERED`/`WITHDRAWN`/`GRADED`) solo trackea el ciclo de vida de la anotación; el puntaje se consulta siempre desde `GradeItem`.

10. **Cerrar el acta de una mesa (`ExamBoard.status = CLOSED`) bloquea cualquier alta/edición de `GradeItem` asociado a esa mesa.** Se modela con un FK opcional `GradeItem.examBoard` (nullable — un `GradeItem` de parcial/TP no viene de ninguna mesa) para poder validar "¿la mesa de este GradeItem está cerrada?" antes de aceptar un alta/edición.

11. **Autorización de "comisión propia" del Docente: se agregan métodos de consulta por `instructorId` a los repositorios de asignación existentes, y un `CurrentInstructorService` nuevo, calcado de `CurrentStudentService`.** No se toca la infraestructura de `@PreAuthorize` por rol (sigue igual) — se suma una validación de pertenencia adentro del service, mismo patrón de capas que ya usa el resto del sistema (el rol lo valida el controller, la pertenencia al recurso la valida el service).

12. **Concurrencia: todo lock pesimista que ya se usó en Inscripciones académicas para evitar condiciones de carrera se reusa acá donde aplica.** Cargar asistencia es una operación bulk (toda la comisión, una transacción) — no hay condición de carrera de cupo como en comisiones, pero sí hace falta que el recálculo de `status` de la decisión 6 lea el conjunto de `GradeItem` más reciente dentro de la misma transacción que graba el nuevo item (no antes) para no perder una nota cargada en paralelo. Se documenta el caso puntual en el algoritmo.

## Alcance

- Servicio de carga de asistencia por clase (Docente), con corrección del mismo día (no duplica).
- Servicio de justificación de inasistencias (Preceptor/Administrativo).
- Reportes de asistencia por comisión y cálculo de "en riesgo de libre" (derivado).
- Servicio de carga de notas (`GradeItem`) respetando el `EvaluationScheme` de la comisión.
- Recálculo automático de `status`/`finalScore` de la cursada al cargar notas.
- Entidad y servicio de mesas de examen (`ExamBoard`), con tribunal, ventana de inscripción y cierre de acta.
- Inscripción/baja de alumno a mesa de examen, validando regularidad scopeada por carrera.
- Reportes de rendimiento por comisión (aprobados/en riesgo).
- Autorización de "comisión propia" para Docente.

**Explícitamente fuera de esta spec** (ver [[Spec funcional - Evaluación y asistencia]] para el detalle): emisión de constancias/PDF, aprobación de excepciones del Director (RF-DI-03), egreso/título, pagos, notificaciones.

## Diseño técnico

### 1. Entidades nuevas

**`entity/AttendanceStatus.java`** (enum nuevo):
```java
public enum AttendanceStatus { PRESENT, ABSENT, LATE, JUSTIFIED }
```

**`entity/Attendance.java`** (tabla nueva `attendance`):
```java
@Entity
@Table(name = "attendance")
public class Attendance {
    @Id @GeneratedValue(strategy = IDENTITY) private Long id;
    @Version private Long version;

    @ManyToOne(fetch = LAZY) @JoinColumn(name = "course_section_enrollment_id")
    private CourseSubjectSectionEnrollment courseSubjectSectionEnrollment;

    @ManyToOne(fetch = LAZY) @JoinColumn(name = "program_section_enrollment_id")
    private SubjectSectionEnrollment programSubjectSectionEnrollment;

    @Column(name = "class_date", nullable = false) private LocalDate classDate;
    @Enumerated(STRING) @Column(name = "status", nullable = false) private AttendanceStatus status;
    @ManyToOne(fetch = LAZY) @JoinColumn(name = "recorded_by_id", nullable = false) private Instructor recordedBy;

    @Column(name = "justification_reason", length = 500) private String justificationReason;
    @Column(name = "justification_attachment_url") private String justificationAttachmentUrl;
    @ManyToOne(fetch = LAZY) @JoinColumn(name = "justified_by_id") private Person justifiedBy;
    @Column(name = "justified_at") private LocalDateTime justifiedAt;

    @PrePersist @PreUpdate
    private void validateSingleEnrollmentTarget() {
        boolean hasCourse = this.courseSubjectSectionEnrollment != null;
        boolean hasProgram = this.programSubjectSectionEnrollment != null;
        if (hasCourse == hasProgram) {
            throw new IllegalStateException("Attendance must reference exactly one enrollment: course OR program.");
        }
    }
}
```
Mismo patrón exacto que `GradeItem` (`entity/GradeItem.java:59-67`) — no se reinventa nada.

**`entity/ExamBoardStatus.java`**: `enum { SCHEDULED, CLOSED }`

**`entity/ExamBoard.java`** (tabla nueva `exam_board`):
```java
@Entity
@Table(name = "exam_board")
public class ExamBoard {
    @Id @GeneratedValue(strategy = IDENTITY) private Long id;
    @Version private Long version;

    @ManyToOne(fetch = LAZY) @JoinColumn(name = "subject_id") private Subject subject;
    @ManyToOne(fetch = LAZY) @JoinColumn(name = "course_subject_id") private CourseSubject courseSubject;
    @ManyToOne(fetch = LAZY, optional = false) @JoinColumn(name = "term_id", nullable = false) private Term term;

    @Column(name = "exam_date", nullable = false) private LocalDateTime examDate;
    @Column(name = "registration_start") private LocalDateTime registrationStart;
    @Column(name = "registration_end") private LocalDateTime registrationEnd;
    @Enumerated(STRING) @Column(name = "status", nullable = false) private ExamBoardStatus status;

    @OneToMany(mappedBy = "examBoard", cascade = ALL, orphanRemoval = true)
    private List<ExamBoardInstructor> tribunal;
}
```
XOR `subject`/`courseSubject` con el mismo patrón `@PrePersist`/`@PreUpdate` (decisión 7: una mesa es de una materia de carrera O de un módulo de curso, nunca ambas — reusa la misma idea de `GradeItem`/`Attendance`, tercera aplicación del mismo patrón en el sistema).

**`entity/ExamBoardInstructor.java`** (tabla nueva `exam_board_instructor`, tribunal):
```java
@Entity
@Table(name = "exam_board_instructor")
public class ExamBoardInstructor {
    @Id @GeneratedValue(strategy = IDENTITY) private Long id;
    @ManyToOne(fetch = LAZY, optional = false) @JoinColumn(name = "exam_board_id", nullable = false)
    @OnDelete(action = CASCADE) private ExamBoard examBoard;
    @ManyToOne(fetch = LAZY, optional = false) @JoinColumn(name = "instructor_id", nullable = false) private Instructor instructor;
}
```

**`entity/ExamBoardRegistrationStatus.java`**: `enum { REGISTERED, WITHDRAWN, GRADED }`

**`entity/ExamBoardRegistration.java`** (tabla nueva `exam_board_registration`):
```java
@Entity
@Table(
    name = "exam_board_registration",
    uniqueConstraints = { @UniqueConstraint(columnNames = {"exam_board_id", "program_section_enrollment_id"}),
                           @UniqueConstraint(columnNames = {"exam_board_id", "course_section_enrollment_id"}) }
)
public class ExamBoardRegistration {
    @Id @GeneratedValue(strategy = IDENTITY) private Long id;
    @Version private Long version;

    @ManyToOne(fetch = LAZY, optional = false) @JoinColumn(name = "exam_board_id", nullable = false) private ExamBoard examBoard;
    @ManyToOne(fetch = LAZY) @JoinColumn(name = "program_section_enrollment_id") private SubjectSectionEnrollment programSubjectSectionEnrollment;
    @ManyToOne(fetch = LAZY) @JoinColumn(name = "course_section_enrollment_id") private CourseSubjectSectionEnrollment courseSubjectSectionEnrollment;
    @Enumerated(STRING) @Column(name = "status", nullable = false) private ExamBoardRegistrationStatus status;
    @Column(name = "registered_at", nullable = false) private LocalDateTime registeredAt;

    @PrePersist @PreUpdate
    private void validateSingleEnrollmentTarget() { /* mismo patrón XOR de siempre */ }
}
```
El unique constraint doble (uno por lado del XOR, ambos con columnas nullable) previene doble inscripción a la misma mesa a nivel de base — igual que el resto del sistema, la validación de negocio en el service es la primera línea de defensa, el constraint es la red de seguridad ante condiciones de carrera (mismo patrón `try/saveAndFlush/catch DataIntegrityViolationException` que usa `ProgramSubjectService`).

### 2. Entidades modificadas

**`entity/EvaluationScheme.java`**: se eliminan los 11 campos planos (`firstExam`, `firstExamRecovery`, `secondExam`, `secondExamRecovery`, `thirdExam`, `thirdExamRecovery`, `finalExam`, `finalExamRecoveryFirstAttempt`, `finalExamRecoverySecondAttempt`, `finalExamRecoveryThirdAttempt`, `generalAverage`). Se agregan:
```java
@Column(name = "min_regular_grade") private Double minRegularGrade;
@Column(name = "min_approval_grade") private Double minApprovalGrade;
```

**`entity/SubjectSection.java`** y **`entity/CourseSubjectSection.java`**: se agrega
```java
@Column(name = "max_absence_percentage") private Double maxAbsencePercentage;
```
Nullable — si no se configura, no se calcula "libre por inasistencias" para esa comisión (se documenta como pregunta abierta 1 de la spec funcional: no hay un piso institucional por defecto).

**`entity/GradeItem.java`**: se agrega
```java
@ManyToOne(fetch = LAZY) @JoinColumn(name = "exam_board_id") private ExamBoard examBoard;
```
Nullable — solo se completa cuando el `GradeItem` (tipo `FINAL`) viene de una mesa de examen.

### 3. Migraciones (`V19__evaluation_attendance_exam_boards.sql`)

```sql
-- EvaluationScheme: fuera los campos planos sin uso (confirmado por grep, ver Contexto), dentro los umbrales reales
alter table evaluation_scheme
    drop column first_exam, drop column first_exam_recovery,
    drop column second_exam, drop column second_exam_recovery,
    drop column third_exam, drop column third_exam_recovery,
    drop column final_exam,
    drop column final_exam_recovery_first_attempt,
    drop column final_exam_recovery_second_attempt,
    drop column final_exam_recovery_third_attempt,
    drop column general_average,
    add column min_regular_grade float(53),
    add column min_approval_grade float(53);

alter table program_section add column max_absence_percentage float(53);
alter table course_section add column max_absence_percentage float(53);

alter table grade_item add column exam_board_id bigint;

create table attendance (
    id bigint generated by default as identity, version bigint not null default 0,
    course_section_enrollment_id bigint, program_section_enrollment_id bigint,
    class_date date not null, status varchar(20) not null,
    recorded_by_id bigint not null,
    justification_reason varchar(500), justification_attachment_url varchar(255),
    justified_by_id bigint, justified_at timestamp(6),
    primary key (id),
    constraint chk_attendance_single_target check (
        (course_section_enrollment_id is not null and program_section_enrollment_id is null)
        or (course_section_enrollment_id is null and program_section_enrollment_id is not null)
    ),
    constraint fk_attendance_course_enr foreign key (course_section_enrollment_id) references course_section_enrollment,
    constraint fk_attendance_program_enr foreign key (program_section_enrollment_id) references program_section_enrollment,
    constraint fk_attendance_recorded_by foreign key (recorded_by_id) references instructor,
    constraint fk_attendance_justified_by foreign key (justified_by_id) references person
);

-- Sin duplicados: un registro por alumno+comisión+fecha, un índice único parcial por cada lado del XOR
-- (no se puede hacer un único constraint sobre columnas nullable con NULLs distintos sin esto).
create unique index uk_attendance_course_date on attendance (course_section_enrollment_id, class_date)
    where course_section_enrollment_id is not null;
create unique index uk_attendance_program_date on attendance (program_section_enrollment_id, class_date)
    where program_section_enrollment_id is not null;

create table exam_board (
    id bigint generated by default as identity, version bigint not null default 0,
    subject_id bigint, course_subject_id bigint, term_id bigint not null,
    exam_date timestamp(6) not null, registration_start timestamp(6), registration_end timestamp(6),
    status varchar(20) not null,
    primary key (id),
    constraint chk_exam_board_single_target check (
        (subject_id is not null and course_subject_id is null)
        or (subject_id is null and course_subject_id is not null)
    ),
    constraint fk_exam_board_subject foreign key (subject_id) references subject,
    constraint fk_exam_board_course_subject foreign key (course_subject_id) references course_subject,
    constraint fk_exam_board_term foreign key (term_id) references term
);

alter table grade_item add constraint fk_grade_item_exam_board foreign key (exam_board_id) references exam_board;

create table exam_board_instructor (
    id bigint generated by default as identity,
    exam_board_id bigint not null, instructor_id bigint not null,
    primary key (id),
    constraint fk_ebi_exam_board foreign key (exam_board_id) references exam_board on delete cascade,
    constraint fk_ebi_instructor foreign key (instructor_id) references instructor,
    constraint uk_ebi_board_instructor unique (exam_board_id, instructor_id)
);

create table exam_board_registration (
    id bigint generated by default as identity, version bigint not null default 0,
    exam_board_id bigint not null,
    program_section_enrollment_id bigint, course_section_enrollment_id bigint,
    status varchar(20) not null, registered_at timestamp(6) not null,
    primary key (id),
    constraint chk_ebr_single_target check (
        (program_section_enrollment_id is not null and course_section_enrollment_id is null)
        or (program_section_enrollment_id is null and course_section_enrollment_id is not null)
    ),
    constraint fk_ebr_exam_board foreign key (exam_board_id) references exam_board,
    constraint fk_ebr_program_enr foreign key (program_section_enrollment_id) references program_section_enrollment,
    constraint fk_ebr_course_enr foreign key (course_section_enrollment_id) references course_section_enrollment
);

create unique index uk_ebr_board_program_enr on exam_board_registration (exam_board_id, program_section_enrollment_id)
    where program_section_enrollment_id is not null;
create unique index uk_ebr_board_course_enr on exam_board_registration (exam_board_id, course_section_enrollment_id)
    where course_section_enrollment_id is not null;
```

### 4. Repositorios nuevos

- **`GradeItemRepository`**: `findByProgramSubjectSectionEnrollmentId(Long)`, `findByCourseSubjectSectionEnrollmentId(Long)`, `findByExamBoardId(Long)`.
- **`AttendanceRepository`**: `findByProgramSubjectSectionEnrollmentId(Long)`, `findByCourseSubjectSectionEnrollmentId(Long)`, `findByProgramSubjectSectionEnrollmentIdAndClassDate(Long, LocalDate)` (resolver fila existente para no duplicar), `countByProgramSubjectSectionEnrollmentIdAndStatus(Long, AttendanceStatus)` (para el cálculo derivado de libre), variantes `Course...` análogas.
- **`ExamBoardRepository`**: `findBySubjectIdAndTermId(Long, Long)`, `findByCourseSubjectIdAndTermId(Long, Long)`.
- **`ExamBoardInstructorRepository`**: `findByExamBoardId(Long)`, `existsByExamBoardIdAndInstructorId(Long, Long)` (para validar "¿este Docente integra el tribunal?", RF-DO-06).
- **`ExamBoardRegistrationRepository`**: `findByExamBoardId(Long)`, `findByProgramSubjectSectionEnrollmentId(Long)`, `findByCourseSubjectSectionEnrollmentId(Long)`.
- **Repos existentes, métodos nuevos** (gap detectado en el relevamiento — no existen hoy):
  - `SubjectSectionInstructorRepository.findByInstructorId(Long)` — resolver comisiones propias del Docente.
  - `CourseSubjectSectionInstructorRepository.findByInstructorId(Long)` — ídem.
  - `InstructorRepository.findByPerson_Id(Long)` — igual que `StudentRepository.findByPerson_Id`, necesario para `CurrentInstructorService`.

### 5. Excepciones de dominio nuevas

| Excepción | HTTP | Cuándo |
|---|---|---|
| `AttendanceNotFoundException` | 404 | id de asistencia inexistente |
| `ExamBoardNotFoundException` | 404 | id de mesa inexistente |
| `ExamBoardRegistrationNotFoundException` | 404 | id de inscripción a mesa inexistente |
| `GradeItemNotFoundException` | 404 | id de nota inexistente |
| `NotOwnSectionException` | 403 | el Docente intenta operar sobre una comisión que no es suya |
| `AttendanceAlreadyRecordedException` | 409 | violación defensiva del índice único (alta directa, no debería pasar si el service reactiva en vez de insertar) |
| `CannotJustifyException` | 409 | se intenta justificar una fila que no está `ABSENT` |
| `ExamBoardClosedException` | 409 | se intenta cargar/editar una nota de una mesa con `status = CLOSED` |
| `AlreadyRegisteredInExamBoardException` | 409 | ya existe una inscripción activa a esa mesa para esa cursada |
| `StudentNotRegularException` | 400 | el alumno no está `REGULAR` en la materia bajo esa carrera — no puede inscribirse a la mesa |
| `ExamBoardRegistrationWindowClosedException` | 400 | fuera de `registrationStart`/`registrationEnd` de la mesa |
| `NoEvaluationSchemeException` | 400 | se intenta cargar una nota en una comisión sin `EvaluationScheme` asignado |

Todas agregadas a `GlobalExceptionHandler`, agrupadas por status (mismo patrón que las tres specs anteriores).

### 6. Servicios propuestos

**`CurrentInstructorService`** (calco literal de `CurrentStudentService`):
```java
public Instructor resolveCurrentInstructor() {
    Long personId = Long.valueOf(SecurityContextHolder.getContext().getAuthentication().getName());
    return instructorRepository.findByPerson_Id(personId)
            .orElseThrow(() -> new InstructorNotFoundException(personId));
}
```

**`AttendanceService`**:
- `cargarAsistencia(Long sectionId, Long instructorId, CargarAsistenciaRequest)`: valida que `instructorId` (resuelto del JWT) integre `SubjectSectionInstructor`/`CourseSubjectSectionInstructor` de esa sección (`NotOwnSectionException` si no). Para cada `(enrollmentId, status)` del request: busca fila existente por `(enrollmentId, classDate)` — si existe, la actualiza (permite corregir); si no, crea una nueva. Todo en una transacción por comisión+fecha (todo o nada, mismo criterio que el alta de `Course`).
- `justificar(Long attendanceId, JustificarRequest)`: valida `status == ABSENT` (si no, `CannotJustifyException`), setea `status = JUSTIFIED`, `justificationReason`, `justificationAttachmentUrl`, `justifiedBy` (resuelto del JWT vía `PersonRepository`, mismo patrón que `PersonProfileService`), `justifiedAt = now()`.
- `listarPorComision(Long sectionId)`, `listarPorAlumno(Long enrollmentId)`.
- `calcularRiesgoDeLibre(Long enrollmentId)`: **de solo lectura, sin persistir nada** (decisión 5):
  ```
  función calcularRiesgoDeLibre(enrollment):
      section := enrollment.subjectSection (o courseSubjectSection)
      si section.maxAbsencePercentage == null:
          devolver { calculable: false }
      total := attendanceRepository.countByEnrollmentId(enrollment.id)  // excluye nada, cuenta todas las clases tomadas
      ausentes := countByEnrollmentIdAndStatus(enrollment.id, ABSENT)   // JUSTIFIED y LATE NO cuentan como ausente
      si total == 0:
          devolver { calculable: true, libre: false, porcentajeAusentismo: 0 }
      porcentaje := ausentes / total
      devolver { calculable: true, libre: porcentaje > section.maxAbsencePercentage, porcentajeAusentismo: porcentaje }
  ```

**`GradeItemService`**:
- `cargarNota(Long enrollmentId, CreateGradeItemRequest)`: valida que la comisión de esa `enrollment` tenga `EvaluationScheme` asignado (`NoEvaluationSchemeException` si no). Si `request.examBoardId()` viene informado, valida que la mesa exista y **no** esté `CLOSED` (`ExamBoardClosedException` si lo está), y que el `instructorId` (resuelto del JWT) integre el tribunal de esa mesa (`ExamBoardInstructorRepository.existsByExamBoardIdAndInstructorId`, si no `NotOwnSectionException`) — si no viene `examBoardId`, valida en cambio que el Docente sea de la comisión propia (mismo chequeo que `AttendanceService`). Crea/actualiza el `GradeItem`. Al final de la transacción, llama a `recalcularEstadoCursada(enrollment)` (ver algoritmo abajo).
- `listarPorComision(Long sectionId)`, `listarPorAlumno(Long enrollmentId)`.
- **Algoritmo central — `recalcularEstadoCursada(enrollment)`** (decisión 6, corre dentro de la misma transacción que el alta/edición del `GradeItem`, leyendo el estado más reciente vía la misma `EntityManager`/transacción — sin esto, una carga concurrente de otra nota podría no verse):
  ```
  función recalcularEstadoCursada(enrollment):
      si enrollment.status no está en {ENROLLED, IN_PROGRESS, REGULAR}:
          return  // ya es un estado terminal (APPROVED/FAILED/WITHDRAWN), no se toca más

      scheme := enrollment.subjectSection.evaluationScheme  // o courseSubjectSection.evaluationScheme
      si scheme == null:
          return  // sin esquema no hay cómo evaluar automáticamente

      items := gradeItemRepository.findByEnrollmentId(enrollment.id)
      parciales := items.filter(i -> i.type in {EXAM, TP})
      finalItem := items.filter(i -> i.type == FINAL).maxBy(i -> i.sequenceNumber)  // intento de final más reciente

      cantidadEsperada := scheme.examCountExpected + scheme.tpCountExpected
      todosLosParcialesCargados := parciales.size() >= cantidadEsperada

      si todosLosParcialesCargados y scheme.minRegularGrade != null:
          promedio := scheme.aggregationMethod.aplicar(parciales)  // SIMPLE_AVERAGE / WEIGHTED_AVERAGE / MAX_SCORE / LAST_ATTEMPT
          si promedio < scheme.minRegularGrade:
              enrollment.status = FAILED
              return
          si enrollment.status != REGULAR:
              enrollment.status = REGULAR

      si scheme.hasFinal y finalItem != null y scheme.minApprovalGrade != null:
          si finalItem.score >= scheme.minApprovalGrade:
              enrollment.status = APPROVED
              enrollment.finalScore = finalItem.score
              enrollment.finalGradeType = finalItem.type.name()
          si no:
              enrollment.status = FAILED
      si no scheme.hasFinal y todosLosParcialesCargados y scheme.minApprovalGrade != null:
          promedio := scheme.aggregationMethod.aplicar(parciales)
          si promedio >= scheme.minApprovalGrade:
              enrollment.status = APPROVED
              enrollment.finalScore = promedio
              enrollment.finalGradeType = "PROMOCION_DIRECTA"

      guardar(enrollment)  // el @Version existente de SubjectSectionEnrollment/CourseSubjectSectionEnrollment
                           // protege contra un update concurrente perdido sobre la MISMA fila
  ```
  Nota de diseño: `scheme.aggregationMethod.aplicar(...)` es la única pieza sin especificación exacta del doc funcional para las 4 estrategias (`SIMPLE_AVERAGE`/`WEIGHTED_AVERAGE`/`MAX_SCORE`/`LAST_ATTEMPT`) — se implementan con su significado literal (promedio simple, promedio ponderado por `GradeItem.weight`, máximo puntaje entre intentos, último intento cargado), sin ambigüedad real que justifique preguntar.

**`ExamBoardService`**:
- `crear(CreateExamBoardRequest)`: valida XOR `subjectId`/`courseSubjectId`, crea con `status = SCHEDULED`.
- `asignarTribunal(Long examBoardId, Long instructorId)`.
- `cerrarActa(Long examBoardId)`: valida `status == SCHEDULED` (si ya está `CLOSED`, no-op o 409 según se decida en review — se deja como validación simple, ídem patrón `desactivar`/`reactivar` de `ProgramSubjectService`), pasa a `CLOSED`.
- `listarAnotados(Long examBoardId)`.

**`ExamBoardRegistrationService`**:
- `inscribir(Long examBoardId, Long enrollmentId)`:
  1. Valida `ExamBoard.status == SCHEDULED` y ventana de inscripción (`registrationStart`/`registrationEnd`, mismo patrón que `validarVentanaDeInscripcion` de Inscripciones académicas).
  2. Valida que la `enrollment` esté `REGULAR` (`StudentNotRegularException` si no) — scope-por-carrera automático porque la validación es sobre la fila de `SubjectSectionEnrollment` puntual, no sobre el `Student` (decisión 8).
  3. Valida que la materia de la `enrollment` coincida con la materia de la mesa.
  4. Verifica no-duplicado (`findByProgramSubjectSectionEnrollmentId`/análogo, filtrando por `examBoardId` y status `REGISTERED`) — más el `try/saveAndFlush/catch DataIntegrityViolationException` como red de seguridad contra el unique index, mismo patrón que `ProgramSubjectService`.
- `darDeBaja(Long registrationId)`: valida `status == REGISTERED`, pasa a `WITHDRAWN`.

### 7. DTOs propuestos

```java
public record CargarAsistenciaRequest(@NotNull LocalDate classDate, @NotEmpty List<AttendanceEntry> entries) {}
public record AttendanceEntry(@NotNull Long enrollmentId, @NotNull AttendanceStatus status) {}
public record JustificarAsistenciaRequest(@NotBlank String reason, String attachmentUrl) {}
public record AttendanceResponse(Long id, Long enrollmentId, LocalDate classDate, String status,
        String justificationReason, LocalDateTime justifiedAt) {}

public record CreateGradeItemRequest(@NotNull GradeItemType type, Integer sequenceNumber, Double weight,
        @NotNull LocalDateTime date, @NotNull Double score, Double maxScore, String comments, Long examBoardId) {}
public record GradeItemResponse(Long id, Long enrollmentId, String type, Integer sequenceNumber,
        Double score, Double maxScore, LocalDateTime date, Long examBoardId) {}

public record CreateExamBoardRequest(Long subjectId, Long courseSubjectId, @NotNull Long termId,
        @NotNull LocalDateTime examDate, LocalDateTime registrationStart, LocalDateTime registrationEnd) {}
public record ExamBoardResponse(Long id, Long subjectId, Long courseSubjectId, Long termId,
        LocalDateTime examDate, String status, List<Long> tribunalInstructorIds) {}
public record ExamBoardRegistrationResponse(Long id, Long examBoardId, Long enrollmentId, String status) {}

public record AttendanceRiskResponse(boolean calculable, boolean libre, Double porcentajeAusentismo) {}
```

### 8. Endpoints y autorización

```
POST   /sections/{id}/attendance                    CargarAsistenciaRequest   -> 201  DOCENTE (propia comisión)
GET    /sections/{id}/attendance                                              -> 200  DOCENTE (propia) | PRECEPTOR|ADMINISTRATIVO|DIRECTOR
POST   /attendance/{id}/justify                      JustificarAsistenciaRequest -> 200  PRECEPTOR|ADMINISTRATIVO
GET    /section-enrollments/{id}/attendance                                   -> 200  PRECEPTOR|ADMINISTRATIVO|DIRECTOR
GET    /section-enrollments/{id}/attendance/risk                              -> 200  PRECEPTOR|ADMINISTRATIVO|DIRECTOR
GET    /me/section-enrollments/{id}/attendance                                -> 200  autoservicio alumno (RF-AL-07 extendido)

POST   /section-enrollments/{id}/grade-items         CreateGradeItemRequest   -> 201  DOCENTE (propia comisión o tribunal)
GET    /sections/{id}/grade-items                                             -> 200  DOCENTE (propia) | PRECEPTOR|ADMINISTRATIVO|DIRECTOR
GET    /section-enrollments/{id}/grade-items                                  -> 200  PRECEPTOR|ADMINISTRATIVO|DIRECTOR
GET    /me/section-enrollments/{id}/grade-items                               -> 200  autoservicio alumno (RF-AL-07)

POST   /exam-boards                                  CreateExamBoardRequest   -> 201  PRECEPTOR|ADMINISTRATIVO
POST   /exam-boards/{id}/tribunal                     Long instructorId       -> 204  PRECEPTOR|ADMINISTRATIVO
POST   /exam-boards/{id}/close                                                -> 204  PRECEPTOR|ADMINISTRATIVO
GET    /exam-boards/{id}/registrations                                        -> 200  PRECEPTOR|ADMINISTRATIVO|DIRECTOR|DOCENTE (si integra tribunal)

POST   /exam-boards/{id}/registrations   {enrollmentId}                       -> 201  PRECEPTOR|ADMINISTRATIVO
POST   /exam-board-registrations/{id}/withdraw                                -> 204  PRECEPTOR|ADMINISTRATIVO

-- Autoservicio del alumno (RF-AL-05/06), mismo criterio que /me/section-enrollments de Inscripciones --
POST   /me/exam-board-registrations       {examBoardId, enrollmentId}         -> 201  cualquier rol autenticado
POST   /me/exam-board-registrations/{id}/withdraw                             -> 204  ídem
GET    /me/exam-board-registrations                                           -> 200  ídem
```

Nota: los endpoints donde el Docente necesita validación de pertenencia (`/sections/{id}/attendance`, `/sections/{id}/grade-items`, carga de nota) no alcanza con `@PreAuthorize("hasRole('DOCENTE')")` — el service tiene que validar además `NotOwnSectionException` (decisión 11). Es la primera vez en el sistema que un controller no puede confiar únicamente en `@PreAuthorize` por rol.

## Preguntas abiertas (ver también spec funcional)

1. Umbral de nota mínima por defecto si `EvaluationScheme.minRegularGrade`/`minApprovalGrade` quedan `null` — hoy el algoritmo simplemente no recalcula nada (queda en `ENROLLED`/`IN_PROGRESS` indefinidamente). ¿Es aceptable o hace falta un piso institucional fijo?
2. `ExamBoard.cerrarActa` sobre una mesa ya `CLOSED` — ¿debería ser idempotente (204 sin cambios) o rechazar con 409? Se deja como decisión de implementación menor.
3. ¿El Docente necesita poder ver/editar asistencia y notas de un alumno inscripto en su comisión con `status = WAITLISTED`? Se asume que no (todavía no está cursando de verdad) — a confirmar si hace falta.

## Deuda técnica que esta spec NO resuelve

- Reintentos de examen final sin límite (mismo criterio que `attemptNumber` de Inscripciones académicas).
- Notificación al alumno cuando se carga una nota o se justifica una inasistencia — sin infraestructura de notificaciones todavía.
- El cálculo de "en riesgo" (`GET .../attendance/risk`) es de solo lectura bajo demanda — no hay un job/alerta proactiva cuando un alumno cruza el umbral.

## Verificación (cuando se implemente)

Cada caso de uso con un test de integración real contra Postgres vía Testcontainers, mismo patrón que las tres specs anteriores (`AbstractIntegrationTest`).

- Cargar asistencia dos veces para el mismo alumno+comisión+fecha → la segunda actualiza la fila existente, no crea una nueva (verificable contando filas, igual que el test de reactivación de Inscripciones académicas).
- Justificar una fila que no está `ABSENT` → 409.
- Docente que no integra la comisión intenta cargar asistencia/nota → 403 (`NotOwnSectionException`), aunque tenga el rol `DOCENTE`.
- Cargar notas hasta completar `examCountExpected + tpCountExpected` con promedio por debajo de `minRegularGrade` → `status = FAILED`, sin necesidad de acción manual.
- Cargar notas con promedio por encima de `minRegularGrade` → `status = REGULAR`.
- Cargar nota final por encima de `minApprovalGrade` → `status = APPROVED`, `finalScore` seteado — y el `elegibleParaCompletar` de `ProgramEnrollmentService.calcularProgreso` (ya existente, Inscripciones académicas) empieza a contar esa materia como aprobada sin tocar ese código.
- Inscribirse a una mesa de examen sin estar `REGULAR` → 400. Estando `REGULAR` en la carrera A pero no en la B (misma materia compartida) → 400 al intentar por la B (scope por carrera).
- Cargar la nota final desde un Docente que no integra el tribunal de esa mesa → 403.
- Cerrar el acta y luego intentar cargar/editar una nota de esa mesa → 409 (`ExamBoardClosedException`).
- Alumno con 0 clases tomadas → `calculable=true, libre=false` (no false positivo por división por cero). Alumno con `ausentes/total` por encima del `maxAbsencePercentage` de su comisión → `libre=true`, sin que exista ningún campo persistido que lo diga.
- Suite completa del backend en verde tras el cambio de schema de `EvaluationScheme` (confirmar que ningún test existente dependía de los 11 campos eliminados — el relevamiento ya confirmó que no, pero se re-verifica corriendo la suite).
