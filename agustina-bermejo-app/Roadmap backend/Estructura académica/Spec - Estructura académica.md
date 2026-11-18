---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop (PR #4 de Gestión de personas ya mergeado)
---

# Spec — Estructura académica

**Este documento es solo diseño — todavía no se implementó nada de lo que describe.** Está escrito para que lo pueda tomar y ejecutar un agente o desarrollador que **no participó de la conversación donde se decidió** — todas las decisiones de diseño están explicadas con su motivo, no solo enunciadas, y cada pieza técnica nombra el archivo/paquete exacto donde va. Esta es la v2 del documento: la v1 no contemplaba que una materia pudiera compartirse entre carreras, y un repaso posterior encontró varios huecos de endpoints/excepciones/DTOs — ambos se corrigen acá, ver "Decisiones tomadas".

## Estado de QA (backfill)

| Fecha | Karate | Bruno | Estado | PR |
|---|---|---|---|---|
| 2026-08-28 | ✅ completo | 🟡 acotado a propósito | ✅ Cubierto | [#20](https://github.com/Gabriel030/agustina-bermejo-app/pull/20) |

Bruno cubre flujos principales y reglas de negocio clave, no cada caso
borde (dominio con 46 endpoints y dependencias combinatorias) — el
detalle exhaustivo vive en Karate.

**Deuda técnica relacionada** (ver [[Deuda técnica y gaps de QA]]):
- Entrada 2 — no hay endpoint que exponga el `id` de `Instructor`
  (bloqueante real para cualquier pantalla de asignación de comisiones).
- Entrada 3 — no se puede destagear un `ProgramSubject` de un grupo
  electivo ya asignado vía API.

## Contexto

Con la Fase 0 (infraestructura), Fase 1 (auth) y la primera mitad de Fase 2 (`Spec - Gestión de personas.md`, alta/baja de alumnos y personal — mergeado en `develop` vía [PR #4](https://github.com/Gabriel030/agustina-bermejo-app/pull/4)) cerradas, sigue el resto de la Fase 2 según el plan de fases de la spec funcional (sección 8): *"CRUD de Person/Student/Instructor con validaciones de negocio [...] Servicios de Program/Course/ProgramSubject/CourseSubject [...] Servicio de inscripción a carrera/curso [...] Servicio de inscripción a comisión, validando correlatividades y cupo"*.

Ese alcance es demasiado grande para una sola spec sin perder trazabilidad, así que se partió en dos:

1. **Esta spec — Estructura académica**: el modelo y las herramientas de gestión que un Administrativo/Preceptor usa para *armar* la oferta (carreras, cursos, materias, correlatividades, créditos, períodos, comisiones, docentes asignados). Nada de esto lo toca un Alumno para inscribirse.
2. **Spec futura — Inscripciones académicas**: RF-PR-02 (inscripción a carrera/curso), inscripción a comisión validando correlatividades/cupo/ventana, y el cálculo de progreso/egreso de un alumno (créditos acumulados). Depende 100% de que esta spec esté implementada primero.

### Por qué separar así y no de otra forma

Se evaluó hacer una spec única, pero el volumen (Program, Course, materias compartidas entre carreras, correlatividades, créditos, grupos electivos, períodos, comisiones, asignación de docentes, **más** toda la lógica de inscripción/validación) hace que una sola spec sea inmanejable para implementar de punta a punta. Separar por una frontera natural — "armar la oferta" vs. "que un alumno la use" — evita que la spec de inscripciones tenga que rediseñar entidades sobre la marcha.

## Decisiones tomadas

Estas decisiones surgieron de varias rondas de preguntas al dueño del producto, resolviendo ambigüedades reales encontradas al leer el código existente (no supuestos). Están en el orden en que conviene leerlas, no en el orden cronológico en que se preguntaron.

1. **Dos specs separadas** (ver "Contexto" arriba).
2. **Correlatividades: solo tipo AND.** El modelo ya existente (`ProgramSubjectPrerequisite`, `CourseSubjectPrerequisite`) solo soporta "todos los prerrequisitos de la lista son obligatorios" — no hay grupos alternativos tipo OR ("Materia A O Materia B"). Alcanza así para v1.
3. **Una materia (`Subject`) puede compartirse entre carreras, con una única comisión real.** Esta es la decisión que más cambió el diseño respecto de la v1 de este documento. El caso concreto: "Inglés I" lo cursan alumnos de la Tecnicatura A y de la Tecnicatura B **en la misma aula, con el mismo profesor, mezclados** — no son dos comisiones separadas que casualmente enseñan lo mismo. El modelo original (`ProgramSubject.program` como FK obligatoria a una sola carrera, y la comisión atada a esa `ProgramSubject`) no puede representar esto: cada carrera tendría su propia fila y su propia comisión, sin forma de que compartan alumnos. La solución: separar el **contenido** (`Subject`, nuevo, sin dueño de carrera) de **cómo cada carrera lo incluye en su plan** (`ProgramSubject`, que pasa a ser una tabla de asociación Program×Subject con los atributos que sí varían por carrera: año/cuatrimestre curricular, créditos, grupo electivo). La comisión (`SubjectSection`, antes `ProgramSubjectSection`) se crea sobre el `Subject` directamente, no sobre la entrada de plan de una carrera puntual — así una sola comisión admite alumnos de cualquier carrera que tenga ese `Subject` en su plan. Ver sección "Diseño técnico" para el detalle completo del cambio de entidades.
4. **Sistema de créditos, todo-en-créditos.** Cada entrada `ProgramSubject` (la inclusión de un `Subject` en el plan de una carrera puntual, obligatoria u optativa) tiene un valor de crédito propio de esa carrera (el mismo `Subject` podría valer créditos distintos en dos carreras distintas, si tienen exigencias distintas). `Program` define un total de créditos requeridos. Una carrera se considera completa cuando: **(a)** todas las entradas `ProgramSubject` de esa carrera que NO pertenecen a ningún grupo electivo están `APPROVED` — sin excepción, chequeo individual — **Y (b)** la suma de créditos de todo lo aprobado (obligatorias + electivas elegidas) alcanza el total requerido. Se decidió así explícitamente para cerrar una laguna: un criterio *solo* basado en sumar créditos permitiría en teoría egresar sin cursar una materia obligatoria puntual con tal de juntar créditos de otro lado.
5. **Grupos electivos con rango mín-máx, por cantidad de materias.** Un grupo (ej. "Idiomas": Inglés/Portugués/Chino) define cuántas entradas del grupo hay que aprobar como mínimo y máximo (ej. entre 1 y 2), contando **materias**, no créditos acumulados.
6. **Una entrada `ProgramSubject` pertenece a lo sumo a un grupo electivo.**
7. **Grupos electivos reusables entre carreras, con rango específico por carrera.** El mismo `ElectiveGroup` ("Idiomas") puede usarse desde varias `Program` distintas, pero cada carrera define su propio mínimo/máximo sobre ese grupo mediante una entidad de asociación (`ProgramElectiveGroup`) — la carrera A puede pedir 1-2 de Idiomas y la carrera B pedir 2-3 del mismo pool.
8. **Un `ElectiveGroup` tiene que tener rango asignado a una carrera ANTES de que esa carrera pueda etiquetar una materia con ese grupo.** Si `agregarMateria`/`editarMateria` recibe un `electiveGroupId` para el que no existe todavía un `ProgramElectiveGroup` con ese `(programId, electiveGroupId)`, se rechaza con 400 (`ElectiveGroupNotAssignedException`). Evita "electivas huérfanas" sin ningún mínimo/máximo definido para esa carrera puntual — el orden correcto es: primero `POST /programs/{id}/elective-groups` (define el rango), después recién se puede taguear una `ProgramSubject` con ese grupo.
9. **`Course` (curso corto) no tiene créditos ni electivas, ni comparte `CourseSubject` entre cursos.** A diferencia de `Program`/`Subject`, un `CourseSubject` (módulo) sigue perteneciendo a un único `Course` — no se pidió compartir módulos entre cursos cortos, y agregar esa complejidad sin un caso real de uso sería sobre-ingeniería. Se completa cuando se aprueban **todos** sus módulos, sin excepciones ni alternativas.
10. **`Course` se inscribe una sola vez, con todos sus módulos incluidos.** Reusa `Course.registrationStart`/`registrationEnd` (ya existen) — no hay inscripción independiente por módulo.
11. **Los módulos de un `Course` no tienen correlatividades entre sí.** Se dictan en el orden de `sortOrder` (ya existe), sin bloqueo formal. `CourseSubjectPrerequisite` (ya existe en el modelo) queda sin usar por esta spec — ver "Deuda técnica".
12. **Nuevo estado de inscripción: `EnrollmentStatus.REGULAR`.** Hoy `EnrollmentStatus` (`ENROLLED`, `IN_PROGRESS`, `APPROVED`, `FAILED`, `WITHDRAWN`) no tiene ningún valor que represente "cursó y aprobó la cursada, pero le falta rendir el final" — hace falta para poder chequear `RequirementType.PASSED_COURSEWORK`. Se agrega `REGULAR` con ese significado exacto; `APPROVED` sigue significando "aprobó con final rendido".
13. **Ventana de inscripción a comisión: vive en `Term`, solo por fechas.** RF-PR-06 ("Abrir y cerrar la ventana de inscripción de un período") se resuelve con `Term.enrollmentStart`/`enrollmentEnd` — la ventana está abierta si "ahora" cae en ese rango, sin estado manual adicional.
14. **`Program` también tiene ventana propia (`admissionStart`/`admissionEnd`).** El flujo de matriculación en sí (RF-PR-02) se implementa recién en la spec de Inscripciones, pero el campo se modela ahora porque es estructural de `Program`.
15. **Asignación de docentes: un único mecanismo, la lista con roles.** El modelo actual tiene *dos* formas de asignar un docente a una comisión al mismo tiempo (campo `instructor` singular + lista `instructors` con rol). Se usa **solo la lista** — permite más de un docente por comisión con roles distintos (ej. titular + ayudante). El campo singular se elimina.
16. **Correlatividades solo dentro de la misma carrera.** `ProgramSubjectPrerequisite.prerequisiteProgramSubject.program` tiene que ser el mismo `Program` que `ProgramSubjectPrerequisite.programSubject.program`. Importante: esto sigue siendo válido y necesario después de la decisión 3 — aunque el `Subject` subyacente se comparta entre carreras, cada carrera tiene su **propia** entrada `ProgramSubject` con sus **propias** correlatividades (la carrera A puede exigir "Matemática I aprobada" para cursar "Física I", y la carrera B puede no exigir nada — son entradas de plan distintas aunque el `Subject` "Física I" sea el mismo).
17. **Las comisiones (`SubjectSection`/`CourseSubjectSection`) tienen un campo `name` obligatorio.** El modelo no tenía forma de distinguir "Comisión A" de "Comisión B" de la misma materia en el mismo período salvo por el texto libre de horario. Se agrega `name` (ej. "Comisión A", "Turno Noche").
18. **Se agrega baja/desactivación (cambio de `status` a `INACTIVE`) para `Program`, `Course`, `Term`, `Subject` y las comisiones.** Ninguna de estas entidades tenía forma de sacarse de circulación una vez creada, pese a que todas ya tienen el campo `status` en el modelo.

## Alcance

- Alta/edición/baja/listado de **`Program`** (carrera): nombre, precio, duración en años, créditos totales requeridos, ventana de admisión.
- Alta/edición/baja/listado de **`Subject`** (materia, compartida entre carreras): nombre, descripción.
- Alta/edición/listado de **`ProgramSubject`** (entrada de un `Subject` en el plan de una `Program` puntual): año/cuatrimestre curricular, créditos, grupo electivo (opcional).
- **Correlatividades** de `ProgramSubject`: alta/baja/listado, con detección de ciclos (control robusto, ver sección de diseño).
- **Grupos electivos** (`ElectiveGroup`): alta/edición/listado, y asignación de rango mínimo/máximo por carrera (`ProgramElectiveGroup`).
- Alta/edición/baja/listado de **`Course`** (curso corto): nombre, período, precio, cupo, duración, ventana de inscripción.
- Alta/edición/listado de **`CourseSubject`** (módulo de un curso, exclusivo de ese curso): nombre, orden, carga horaria.
- Alta/edición/baja/listado de **`Term`** (período/cuatrimestre): fechas de cursada y ventana de inscripción.
- Alta/edición/baja/listado de **comisiones** (`SubjectSection`/`CourseSubjectSection`): materia/módulo + período + nombre + cupo + horario.
- **Asignación de docentes** a una comisión, con rol.

**Explícitamente fuera de esta spec** (quedan para "Inscripciones académicas"):

- RF-PR-02 — Inscripción de un alumno a una carrera o curso (`ProgramEnrollment`/`CourseEnrollment`).
- Inscripción de un alumno a una comisión (`ProgramSubjectSectionEnrollment`/`CourseSubjectSectionEnrollment`), incluida la validación de correlatividades, cupo y ventana al momento de inscribirse. **Nota para quien escriba esa spec**: `ProgramSubjectSectionEnrollment.programSubjectSection` cambia de tipo a `SubjectSection` en esta spec (ver "Entidades modificadas") — es un cambio mecánico de compilación, no funcional, pero el nombre de la clase `ProgramSubjectSectionEnrollment` quedó desalineado con el nuevo modelo (ya no hay un "ProgramSubjectSection") y probablemente convenga renombrarla a `SubjectSectionEnrollment` en esa spec.
- Cálculo de progreso/egreso de un alumno (créditos acumulados, materias pendientes, alumno regular).
- Todo lo de Fase 3 (asistencia, notas, mesas de examen) y Fase 4 (pagos).

## Diseño técnico

### 1. Estado actual relevante (verificado leyendo el código, no asumido)

- **No existe ninguna capa de repositorio, servicio ni controller para el núcleo académico.** Solo `InstructorRepository` existe. Todo lo demás está modelado únicamente como entidades JPA + esquema Flyway (`V1`-`V4`, `V6`).
- `Program` (`entity/Program.java`): `name`, `status`, `price`, `totalYears`, lista de `ProgramSubject`. No tiene créditos ni ventana de admisión.
- `ProgramSubject` (`entity/ProgramSubject.java`): hoy tiene `program` (FK not-null, cascada), **`name` propio** (esto se elimina, decisión 3), `curricularYear`, `curricularTerm`, `sortOrder`, `status`, `subjectRecurrence`, `prerequisites`/`requiredBy`.
- `ProgramSubjectPrerequisite`: ya soporta `programSubject`/`prerequisiteProgramSubject`/`requirementType`/`minGrade`/`notes`, con unique `(program_subject_id, prerequisite_program_subject_id, requirement_type)`. Sin validación de ciclos ni de "misma carrera".
- `Course`/`CourseSubject`/`CourseSubjectPrerequisite`: sin cambios respecto del relevamiento original — `Course.term` (FK not-null), `registrationStart`/`registrationEnd` ya existen; `CourseSubject` pertenece a un único `Course`, no se comparte (decisión 9).
- `Term`: `year`, `description`, `type` (string libre), `startDate`/`endDate`, `status`. Sin ventana de inscripción todavía.
- `ProgramSubjectSection`/`CourseSubjectSection`: comisión = materia + `term` + `capacity` + `schedule` + `evaluationScheme` (nullable) + `@Version`. Dos mecanismos de asignar docente (campo singular + lista) — se elimina el singular.
- `EnrollmentStatus`: `ENROLLED`, `IN_PROGRESS`, `APPROVED`, `FAILED`, `WITHDRAWN` — se agrega `REGULAR`.
- Nombres de tabla que no coinciden con el nombre de la entidad (deuda ya documentada en el propio código): `ProgramSubjectSection`→`program_section`, etc. — se mantiene ese criterio: los renombres de esta spec (`ProgramSubjectSection`→`SubjectSection`) **no** renombran la tabla física, para no sumar una migración de rename sin necesidad real.

### 2. Entidades nuevas / modificadas

**Nueva entidad `entity/Subject.java`** (el contenido de la materia, sin dueño de carrera):
```java
package com.red_escuela.backend.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
@Entity
@Table(name = "subject")
public class Subject {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "name", nullable = false, unique = true)
    private String name;

    @Column(name = "description")
    private String description;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false)
    private StatusType status = StatusType.ACTIVE;
}
```

**`ProgramSubject.java` — se elimina `name`, se agrega `subject`, créditos y grupo electivo:**
```java
// se elimina el campo `name` que tenía antes

@ManyToOne(fetch = FetchType.LAZY, optional = false)
@JoinColumn(name = "subject_id", nullable = false)
private Subject subject;

@Column(name = "credits", nullable = false)
private Integer credits = 0;

@ManyToOne(fetch = FetchType.LAZY)
@JoinColumn(name = "elective_group_id")
private ElectiveGroup electiveGroup;
```
`electiveGroup` es `null` para una entrada obligatoria — esa ausencia es la señal que usa el chequeo de egreso (decisión 4) para decidir "esta entrada tiene que estar `APPROVED` sí o sí". Javadoc de la clase se actualiza para reflejar que ahora es "la entrada de un Subject en el plan de una Program puntual", no la materia en sí.

**`Term.java` — agregar ventana de inscripción:**
```java
@Column(name = "enrollment_start")
private LocalDateTime enrollmentStart;

@Column(name = "enrollment_end")
private LocalDateTime enrollmentEnd;
```

**`Program.java` — agregar créditos y ventana de admisión:**
```java
@Column(name = "total_credits_required", nullable = false)
private Integer totalCreditsRequired = 0;

@Column(name = "admission_start")
private LocalDateTime admissionStart;

@Column(name = "admission_end")
private LocalDateTime admissionEnd;
```

**Nueva entidad `entity/ElectiveGroup.java`** (sin cambios respecto de la v1):
```java
package com.red_escuela.backend.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
@Entity
@Table(name = "elective_group")
public class ElectiveGroup {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "name", nullable = false, unique = true)
    private String name;

    @Column(name = "description")
    private String description;
}
```

**Nueva entidad `entity/ProgramElectiveGroup.java`** (sin cambios respecto de la v1):
```java
package com.red_escuela.backend.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import org.hibernate.annotations.OnDelete;
import org.hibernate.annotations.OnDeleteAction;

@Getter
@Setter
@Entity
@Table(name = "program_elective_group")
public class ProgramElectiveGroup {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "program_id", nullable = false)
    @OnDelete(action = OnDeleteAction.CASCADE)
    private Program program;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "elective_group_id", nullable = false)
    private ElectiveGroup electiveGroup;

    @Column(name = "min_required", nullable = false)
    private Integer minRequired;

    @Column(name = "max_allowed", nullable = false)
    private Integer maxAllowed;
}
```

**`ProgramSubjectSection.java` renombrada a `entity/SubjectSection.java`**, repuntada a `Subject` en vez de `ProgramSubject`, con `name` nuevo, sin el campo `instructor` singular:
```java
package com.red_escuela.backend.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Comisión de un Subject en un Term. A diferencia de CourseSubjectSection (módulo de
 * un Course, que no se comparte entre cursos), esta comisión no pertenece a una carrera
 * puntual: un Subject puede estar en el plan de varias Program distintas (ver
 * ProgramSubject) y una única SubjectSection admite alumnos de cualquiera de ellas.
 * Antes se llamaba ProgramSubjectSection y apuntaba a ProgramSubject — se renombró y
 * repuntó a Subject directamente al decidir que las materias se comparten entre
 * carreras (Spec Estructura académica, decisión 3). Se reutiliza la tabla física
 * "program_section" para no sumar una migración de rename sin necesidad real.
 */
@Getter
@Setter
@Entity
@Table(name = "program_section")
public class SubjectSection {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    private Long version;

    @Column(name = "name", nullable = false)
    private String name;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "subject_id", nullable = false)
    private Subject subject;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "term_id", nullable = false)
    private Term term;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "evaluation_scheme_id")
    private EvaluationScheme evaluationScheme;

    @Column(name = "schedule")
    private String schedule;

    @Column(name = "capacity")
    private Integer capacity;

    @Enumerated(EnumType.STRING)
    @Column(name = "status")
    private StatusType status;

    @Column(name = "created_at")
    private LocalDateTime createdAt;

    @OneToMany(mappedBy = "section", fetch = FetchType.LAZY, cascade = CascadeType.ALL, orphanRemoval = true)
    private List<SubjectSectionInstructor> instructors;
}
```

**`ProgramSubjectSectionInstructor.java` renombrada a `entity/SubjectSectionInstructor.java`**: mismos campos (`section` ahora tipado `SubjectSection`, `instructor`, `role`, `startAt`/`endAt`, `hoursPerWeek`, `notes`), sin más cambios.

**`CourseSubjectSection.java` — agregar `name`, eliminar el campo `instructor` singular** (decisiones 17 y 15). Sin más cambios — sigue apuntando a `CourseSubject`, no a un `Subject` compartido (decisión 9).

**`ProgramSubjectSectionEnrollment.java` — cambio mecánico de tipo, fuera del alcance funcional de esta spec:**
```java
// antes: private ProgramSubjectSection programSubjectSection;
private SubjectSection subjectSection;
```
Sin esto el proyecto no compila después de renombrar `ProgramSubjectSection`. No se toca ninguna otra cosa de esta entidad — pertenece funcionalmente a la spec de Inscripciones.

**`EnrollmentStatus.java` — agregar el valor nuevo:**
```java
public enum EnrollmentStatus {
    ENROLLED, IN_PROGRESS, REGULAR, APPROVED, FAILED, WITHDRAWN
}
```
Sin migración asociada: `@Enumerated(EnumType.STRING)` sin `CHECK` de valores permitidos en base.

### 3. Migraciones nuevas

`db/migration/V15__academic_credits_and_windows.sql`:
```sql
-- Spec Estructura académica. Créditos y ventanas de admisión/inscripción. Default 0
-- porque no existe servicio todavía que haya podido crear filas de program/program_subject.
alter table program add column total_credits_required integer not null default 0;
alter table program add column admission_start timestamp;
alter table program add column admission_end timestamp;

alter table program_subject add column credits integer not null default 0;

alter table term add column enrollment_start timestamp;
alter table term add column enrollment_end timestamp;
```

`db/migration/V16__subject_entity.sql` (decisión 3 — el cambio estructural más grande de esta spec):
```sql
-- Spec Estructura académica. Separa el contenido de una materia (Subject, sin dueño de
-- carrera) de cómo cada carrera la incluye en su plan (program_subject, que pasa a ser
-- Program×Subject). Tablas vacías hoy (no existe servicio que las haya poblado), por eso
-- se puede agregar subject_id NOT NULL directo sin backfill.
create table subject (
    id bigint generated by default as identity,
    name varchar(255) not null,
    description varchar(500),
    status varchar(20) not null default 'ACTIVE',
    primary key (id),
    constraint uk_subject_name unique (name)
);

alter table program_subject add column subject_id bigint not null;
alter table program_subject add constraint fk_program_subject_subject
    foreign key (subject_id) references subject;
alter table program_subject drop column name;
-- Una carrera no puede incluir el mismo Subject dos veces en su plan.
alter table program_subject add constraint uk_program_subject_program_subject
    unique (program_id, subject_id);

-- La comisión (antes atada a program_subject de UNA carrera) pasa a atarse al Subject
-- directamente, para que una sola comisión admita alumnos de cualquier carrera que
-- tenga ese Subject en su plan.
alter table program_section add column subject_id bigint not null;
alter table program_section add constraint fk_program_section_subject
    foreign key (subject_id) references subject;
alter table program_section drop column program_subject_id;
```

`db/migration/V17__elective_groups.sql` (decisiones 4-8, sin cambios respecto de la v1 de este documento):
```sql
create table elective_group (
    id bigint generated by default as identity,
    name varchar(255) not null,
    description varchar(500),
    primary key (id),
    constraint uk_elective_group_name unique (name)
);

alter table program_subject add column elective_group_id bigint
    references elective_group (id);

create table program_elective_group (
    id bigint generated by default as identity,
    program_id bigint not null,
    elective_group_id bigint not null,
    min_required integer not null,
    max_allowed integer not null,
    primary key (id),
    constraint uk_program_elective_group unique (program_id, elective_group_id),
    constraint fk_program_elective_group_program foreign key (program_id)
        references program on delete cascade,
    constraint fk_program_elective_group_group foreign key (elective_group_id)
        references elective_group,
    constraint chk_program_elective_group_range
        check (min_required >= 0 and max_allowed >= min_required)
);
```

`db/migration/V18__section_cleanup_and_naming.sql` (decisiones 15 y 17):
```sql
-- Nombre/label de comisión, para distinguir "Comisión A" de "Comisión B" de la misma
-- materia en el mismo período. Default temporal 'Comisión única' para no romper
-- ddl-auto=validate si hubiera filas (no debería haber ninguna todavía).
alter table program_section add column name varchar(255) not null default 'Comisión única';
alter table course_section add column name varchar(255) not null default 'Comisión única';
alter table program_section alter column name drop default;
alter table course_section alter column name drop default;

-- instructor_id queda redundante con program_section_instructor/course_section_instructor
-- (que sí soporta múltiples docentes con rol) — se elimina el mecanismo duplicado.
alter table program_section drop column instructor_id;
alter table course_section drop column instructor_id;

-- No permitir asignar al mismo docente con el mismo rol dos veces en la misma comisión.
alter table program_section_instructor
    add constraint uk_program_section_instructor unique (program_section_id, instructor_id, role);
alter table course_section_instructor
    add constraint uk_course_section_instructor unique (course_section_id, instructor_id, role);
```

### 4. Repositorios nuevos

- `SubjectRepository` — `findByName(String name)`
- `ProgramRepository`
- `ProgramSubjectRepository` — `findByProgramId(Long programId)`, `findByProgramIdAndSubjectId(Long programId, Long subjectId)` (chequeo de duplicado), `existsByProgramIdAndElectiveGroupIdIsNull(...)` no hace falta — el chequeo de "obligatorias" se hace en la spec de Inscripciones, acá no.
- `ProgramSubjectPrerequisiteRepository` — `findByProgramSubjectId(Long id)`, `findByPrerequisiteProgramSubjectId(Long id)` (usada por la detección de ciclos), `existsByProgramSubjectIdAndPrerequisiteProgramSubjectIdAndRequirementType(...)` (pre-check antes de la unique de base)
- `ElectiveGroupRepository` — `findByName(String name)`
- `ProgramElectiveGroupRepository` — `findByProgramId(Long programId)`, `findByProgramIdAndElectiveGroupId(Long programId, Long groupId)`
- `CourseRepository`
- `CourseSubjectRepository` — `findByCourseIdOrderBySortOrder(Long courseId)`
- `TermRepository`
- `SubjectSectionRepository` — `findBySubjectId(Long subjectId)`, `findByTermId(Long termId)`
- `CourseSubjectSectionRepository` — `findByCourseSubjectId(Long id)`, `findByTermId(Long termId)`
- `SubjectSectionInstructorRepository` — `findBySectionId(Long sectionId)`
- `CourseSubjectSectionInstructorRepository` — `findBySectionId(Long sectionId)`

### 5. Excepciones de dominio nuevas (`exception/`)

Mismo patrón que las specs anteriores (clase simple + `@ExceptionHandler`/`@ResponseStatus` en `GlobalExceptionHandler`):

| Excepción | HTTP | Cuándo |
|---|---|---|
| `SubjectNotFoundException` | 404 | `subjectId` no existe |
| `ProgramNotFoundException` | 404 | `programId` no existe |
| `CourseNotFoundException` | 404 | `courseId` no existe |
| `TermNotFoundException` | 404 | `termId` no existe |
| `ElectiveGroupNotFoundException` | 404 | `electiveGroupId` no existe |
| `ProgramSubjectNotFoundException` | 404 | entrada de plan no existe |
| `CourseSubjectNotFoundException` | 404 | módulo no existe |
| `SectionNotFoundException` | 404 | comisión no existe (program o course) |
| `InstructorNotFoundException` | 404 | `instructorId` no existe al asignar docente |
| `SubjectAlreadyExistsException` | 409 | nombre de `Subject` duplicado (unique `uk_subject_name`) |
| `ProgramSubjectAlreadyExistsException` | 409 | ese `Subject` ya está en el plan de esa `Program` (unique `uk_program_subject_program_subject`) |
| `ElectiveGroupAlreadyExistsException` | 409 | nombre de grupo duplicado |
| `PrerequisiteAlreadyExistsException` | 409 | correlatividad duplicada (unique `uk_prog_prereq_target_req`) |
| `InstructorAlreadyAssignedException` | 409 | mismo docente + mismo rol ya asignado a esa comisión |
| `InvalidPrerequisiteException` | 400 | correlatividad entre materias de carreras distintas (decisión 16) |
| `CircularPrerequisiteException` | 400 | agregar la correlatividad crearía un ciclo |
| `ElectiveGroupNotAssignedException` | 400 | se intenta taguear una materia con un grupo que no tiene rango asignado a esa carrera (decisión 8) |
| `InvalidElectiveRangeException` | 400 | `minRequired > maxAllowed` al asignar un grupo a una carrera |

Todas se agregan a `GlobalExceptionHandler` agrupadas por status, igual que se hizo en la spec de Gestión de personas (bloques `@ExceptionHandler({...})` por código HTTP).

### 6. Servicios propuestos (`service/`)

- **`SubjectService`**: `crearMateria(CreateSubjectRequest)` (409 si el nombre ya existe), `editarMateria(Long id, UpdateSubjectRequest)`, `listar()`, `verDetalle(Long id)`, `desactivar(Long id)` (decisión 18, `status = INACTIVE`).
- **`ProgramService`**: `crearCarrera(CreateProgramRequest)`, `editarCarrera(Long id, UpdateProgramRequest)`, `listar()`, `verDetalle(Long id)`, `desactivar(Long id)`.
- **`ProgramSubjectService`** (entradas de plan, Program×Subject):
  - `agregarMateria(Long programId, CreateProgramSubjectRequest)`: valida `Program` y `Subject` existentes (404), valida que no exista ya esa combinación `(programId, subjectId)` (409 `ProgramSubjectAlreadyExistsException`, pre-check antes de la unique de base), y si viene `electiveGroupId`, valida que exista un `ProgramElectiveGroup` para `(programId, electiveGroupId)` (400 `ElectiveGroupNotAssignedException` si no — decisión 8).
  - `editarMateria(Long id, UpdateProgramSubjectRequest)`: **no permite cambiar `programId` ni `subjectId`** — una entrada de plan es la combinación fija (carrera, materia) desde el alta; si hace falta que otra carrera también incluya el mismo `Subject`, se crea una entrada nueva con `agregarMateria`, no se reasigna la existente.
  - `listarPorCarrera(Long programId)`.
  - `agregarCorrelatividad(Long programSubjectId, AddPrerequisiteRequest)`: valida ambas entradas contra la misma `Program` (decisión 16, 400 `InvalidPrerequisiteException` si no), valida que no sea auto-referencia, pre-chequea duplicado (409 `PrerequisiteAlreadyExistsException`) y **detecta ciclos** — ver algoritmo abajo.
  - `listarCorrelatividades(Long programSubjectId)`.
  - `quitarCorrelatividad(Long prerequisiteId)`.

  **Algoritmo de detección de ciclos** (lo que hace "robusto" el control de correlatividades — sin esto, nada impide cargar una dependencia circular que deja a un alumno sin ninguna materia por la que empezar):
  ```
  función seCreariaUnCiclo(programSubjectObjetivo, prerequisitePropuesto):
      visitados := conjunto vacío
      pila := [prerequisitePropuesto]
      mientras pila no esté vacía:
          actual := pila.pop()
          si actual == programSubjectObjetivo:
              devolver true   // se volvió al punto de partida: hay ciclo
          si actual ya está en visitados:
              continuar
          visitados.agregar(actual)
          // avanza en la dirección "requires": qué materias requiere `actual`
          // (findByProgramSubjectId, no findByPrerequisiteProgramSubjectId — esa
          // sería la dirección inversa "quién requiere a actual" y no detectaría nada)
          para cada req en ProgramSubjectPrerequisiteRepository.findByProgramSubjectId(actual):
              pila.push(req.prerequisiteProgramSubject)
      devolver false
  ```
  Es un DFS/BFS estándar sobre el grafo dirigido "quién requiere a quién" (da igual pila o cola, el grafo de un instituto real es chico): arranca en el prerrequisito propuesto y sigue lo que ESE ya requiere transitivamente — si llega de vuelta al objetivo, agregar el arco cerraría un ciclo. Se corre ANTES de persistir la nueva correlatividad; si devuelve `true`, se rechaza con `CircularPrerequisiteException` sin tocar la base.

- **`ElectiveGroupService`**:
  - `crearGrupo(CreateElectiveGroupRequest)` (409 si el nombre ya existe), `editarGrupo(Long id, UpdateElectiveGroupRequest)`, `listar()`.
  - `asignarACarrera(Long programId, AssignElectiveGroupRequest)`: valida `minRequired <= maxAllowed` (400 `InvalidElectiveRangeException` si no, mensaje más claro que dejarlo reventar como `DataIntegrityViolationException`), crea o actualiza el `ProgramElectiveGroup` (upsert por `(programId, electiveGroupId)`).
  - `quitarDeCarrera(Long programId, Long electiveGroupId)`: borra el `ProgramElectiveGroup` — **solo si ninguna `ProgramSubject` de esa carrera sigue tageada con ese grupo** (si hay alguna, 409 — no tiene sentido quitar el rango mientras siga habiendo materias de esa carrera clasificadas ahí).
- **`CourseService`**: `crearCurso(CreateCourseRequest)` (valida `Term`), `editarCurso(Long id, UpdateCourseRequest)`, `listar()`, `verDetalle(Long id)`, `desactivar(Long id)`.
- **`CourseSubjectService`**: `agregarModulo(Long courseId, CreateCourseSubjectRequest)`, `editarModulo(Long id, UpdateCourseSubjectRequest)`, `listarPorCurso(Long courseId)` (ordenado por `sortOrder`).
- **`TermService`**: `crearPeriodo(CreateTermRequest)`, `editarPeriodo(Long id, UpdateTermRequest)`, `listar()`, `verDetalle(Long id)`, `desactivar(Long id)`.
- **`SubjectSectionService`**: `crearComision(Long subjectId, CreateSectionRequest)` (valida `Subject` y `Term`), `editarComision(Long id, UpdateSectionRequest)`, `listarPorMateria(Long subjectId)`, `verDetalle(Long id)`, `desactivar(Long id)`, `asignarDocente(Long sectionId, AssignInstructorRequest)` (valida `Instructor` existente vía `InstructorRepository` ya existente — 404 `InstructorNotFoundException`; unique `(section, instructor, role)` capturada como 409 `InstructorAlreadyAssignedException`), `listarDocentes(Long sectionId)`, `quitarDocente(Long sectionId, Long instructorAssignmentId)`.
- **`CourseSectionService`**: mismo patrón que `SubjectSectionService`, sobre `CourseSubjectSection`.

### 7. DTOs propuestos (`dto/`, records con `jakarta.validation`)

**Requests de alta:**
```java
public record CreateSubjectRequest(@NotBlank String name, String description) {}

public record CreateProgramRequest(
        @NotBlank String name, @NotNull @Positive Integer totalYears,
        BigDecimal price, @NotNull @Min(0) Integer totalCreditsRequired,
        LocalDateTime admissionStart, LocalDateTime admissionEnd) {}

public record CreateProgramSubjectRequest(
        @NotNull Long subjectId, @NotNull @Min(1) Integer curricularYear,
        @NotNull CurricularTerm curricularTerm, @NotNull @Min(0) Integer credits,
        SubjectRecurrence subjectRecurrence, Integer sortOrder, Long electiveGroupId) {}

public record AddPrerequisiteRequest(
        @NotNull Long prerequisiteProgramSubjectId, @NotNull RequirementType requirementType,
        Double minGrade, String notes) {}

public record CreateElectiveGroupRequest(@NotBlank String name, String description) {}

public record AssignElectiveGroupRequest(
        @NotNull Long electiveGroupId, @NotNull @Min(0) Integer minRequired,
        @NotNull @Min(1) Integer maxAllowed) {}

public record CreateCourseRequest(
        @NotBlank String name, @NotNull Long termId, String schedule,
        @NotNull @Positive Integer capacity, BigDecimal price, Integer durationMonths,
        LocalDateTime registrationStart, LocalDateTime registrationEnd) {}

public record CreateCourseSubjectRequest(
        @NotBlank String name, Integer sortOrder, Integer weeklyWorkload,
        SubjectRecurrence subjectRecurrence, String qualificationType) {}

public record CreateTermRequest(
        @NotNull Integer year, @NotBlank String description, @NotBlank String type,
        @NotNull LocalDateTime startDate, @NotNull LocalDateTime endDate,
        LocalDateTime enrollmentStart, LocalDateTime enrollmentEnd) {}

public record CreateSectionRequest(
        @NotBlank String name, @NotNull Long termId, String schedule,
        @NotNull @Positive Integer capacity, Long evaluationSchemeId) {}

public record AssignInstructorRequest(
        @NotNull Long instructorId, @NotNull InstructorRole role,
        LocalDateTime startAt, LocalDateTime endAt, Integer hoursPerWeek, String notes) {}
```

**Requests de edición** (todos los campos opcionales — solo se actualiza lo que viene no-`null`, mismo patrón que `UpdateStaffRequest`/`PersonProfileService` de la spec de Gestión de personas):
```java
public record UpdateSubjectRequest(String name, String description) {}

public record UpdateProgramRequest(
        String name, Integer totalYears, BigDecimal price,
        Integer totalCreditsRequired, LocalDateTime admissionStart, LocalDateTime admissionEnd) {}

public record UpdateProgramSubjectRequest(
        // sin programId ni subjectId — ver ProgramSubjectService.editarMateria
        Integer curricularYear, CurricularTerm curricularTerm, Integer credits,
        SubjectRecurrence subjectRecurrence, Integer sortOrder, Long electiveGroupId) {}

public record UpdateElectiveGroupRequest(String name, String description) {}

public record UpdateCourseRequest(
        String name, String schedule, Integer capacity, BigDecimal price,
        Integer durationMonths, LocalDateTime registrationStart, LocalDateTime registrationEnd) {}

public record UpdateCourseSubjectRequest(
        String name, Integer sortOrder, Integer weeklyWorkload,
        SubjectRecurrence subjectRecurrence, String qualificationType) {}

public record UpdateTermRequest(
        String description, LocalDateTime startDate, LocalDateTime endDate,
        LocalDateTime enrollmentStart, LocalDateTime enrollmentEnd) {}

public record UpdateSectionRequest(String name, String schedule, Integer capacity, Long evaluationSchemeId) {}
```

**Responses** (siguen el patrón `static from(entity)` ya usado en la spec de Gestión de personas):
```java
public record SubjectResponse(Long id, String name, String description, String status) {}

public record ProgramResponse(
        Long id, String name, Integer totalYears, BigDecimal price, String status,
        Integer totalCreditsRequired, LocalDateTime admissionStart, LocalDateTime admissionEnd) {}

public record ProgramSubjectResponse(
        Long id, Long programId, Long subjectId, String subjectName,
        Integer curricularYear, CurricularTerm curricularTerm, Integer credits,
        Long electiveGroupId, String status) {}

public record PrerequisiteResponse(
        Long id, Long prerequisiteProgramSubjectId, String prerequisiteSubjectName,
        RequirementType requirementType, Double minGrade, String notes) {}

public record ElectiveGroupResponse(Long id, String name, String description) {}

public record ProgramElectiveGroupResponse(Long programId, Long electiveGroupId, Integer minRequired, Integer maxAllowed) {}

public record CourseResponse(
        Long id, String name, Long termId, String schedule, Integer capacity,
        BigDecimal price, Integer durationMonths, String status,
        LocalDateTime registrationStart, LocalDateTime registrationEnd) {}

public record CourseSubjectResponse(
        Long id, Long courseId, String name, Integer sortOrder, Integer weeklyWorkload, String status) {}

public record TermResponse(
        Long id, Integer year, String description, String type, String status,
        LocalDateTime startDate, LocalDateTime endDate,
        LocalDateTime enrollmentStart, LocalDateTime enrollmentEnd) {}

public record SubjectSectionResponse(
        Long id, String name, Long subjectId, String subjectName, Long termId,
        String schedule, Integer capacity, String status) {}

public record CourseSubjectSectionResponse(
        Long id, String name, Long courseSubjectId, Long termId,
        String schedule, Integer capacity, String status) {}

public record SectionInstructorResponse(
        Long id, Long instructorId, String instructorNombre, InstructorRole role,
        LocalDateTime startAt, LocalDateTime endAt, Integer hoursPerWeek) {}
```

### 8. Endpoints y autorización

Autorización según la matriz de permisos de la spec funcional (sección 3): "Oferta académica" y "Plan de estudios/correlatividades" son `CRUD` solo para Administrativo (resto `R`); "Comisiones" son `CRUD` para Preceptor **y** Administrativo (resto `R`). Los `GET` no necesitan `@PreAuthorize` propio — alcanza con estar autenticado, porque todos los roles tienen al menos `R`. Las bajas (`.../deactivate`) siguen la misma autorización que el alta/edición de esa misma entidad.

```
POST   /subjects                                CreateSubjectRequest         -> 201  ADMINISTRATIVO
PUT    /subjects/{id}                           UpdateSubjectRequest         -> 200  ADMINISTRATIVO
POST   /subjects/{id}/deactivate                                             -> 204  ADMINISTRATIVO
GET    /subjects                                                             -> 200  cualquier rol autenticado
GET    /subjects/{id}                                                        -> 200  cualquier rol autenticado

POST   /programs                                CreateProgramRequest         -> 201  ADMINISTRATIVO
PUT    /programs/{id}                           UpdateProgramRequest         -> 200  ADMINISTRATIVO
POST   /programs/{id}/deactivate                                             -> 204  ADMINISTRATIVO
GET    /programs                                                             -> 200  cualquier rol autenticado
GET    /programs/{id}                                                        -> 200  cualquier rol autenticado

POST   /programs/{id}/subjects                  CreateProgramSubjectRequest  -> 201  ADMINISTRATIVO
PUT    /program-subjects/{id}                   UpdateProgramSubjectRequest  -> 200  ADMINISTRATIVO
GET    /programs/{id}/subjects                                               -> 200  cualquier rol autenticado

POST   /program-subjects/{id}/prerequisites     AddPrerequisiteRequest       -> 201  ADMINISTRATIVO
GET    /program-subjects/{id}/prerequisites                                  -> 200  cualquier rol autenticado
DELETE /program-subjects/prerequisites/{id}                                  -> 204  ADMINISTRATIVO

POST   /elective-groups                         CreateElectiveGroupRequest   -> 201  ADMINISTRATIVO
PUT    /elective-groups/{id}                    UpdateElectiveGroupRequest   -> 200  ADMINISTRATIVO
GET    /elective-groups                                                     -> 200  cualquier rol autenticado
POST   /programs/{id}/elective-groups           AssignElectiveGroupRequest   -> 200  ADMINISTRATIVO
DELETE /programs/{id}/elective-groups/{groupId}                             -> 204  ADMINISTRATIVO

POST   /courses                                 CreateCourseRequest          -> 201  ADMINISTRATIVO
PUT    /courses/{id}                            UpdateCourseRequest          -> 200  ADMINISTRATIVO
POST   /courses/{id}/deactivate                                             -> 204  ADMINISTRATIVO
GET    /courses                                                             -> 200  cualquier rol autenticado
GET    /courses/{id}                                                        -> 200  cualquier rol autenticado

POST   /courses/{id}/subjects                   CreateCourseSubjectRequest   -> 201  ADMINISTRATIVO
PUT    /course-subjects/{id}                    UpdateCourseSubjectRequest   -> 200  ADMINISTRATIVO
GET    /courses/{id}/subjects                                               -> 200  cualquier rol autenticado

POST   /terms                                   CreateTermRequest            -> 201  PRECEPTOR|ADMINISTRATIVO
PUT    /terms/{id}                              UpdateTermRequest            -> 200  PRECEPTOR|ADMINISTRATIVO
POST   /terms/{id}/deactivate                                               -> 204  PRECEPTOR|ADMINISTRATIVO
GET    /terms                                                               -> 200  cualquier rol autenticado
GET    /terms/{id}                                                          -> 200  cualquier rol autenticado

POST   /subjects/{id}/sections                  CreateSectionRequest         -> 201  PRECEPTOR|ADMINISTRATIVO
PUT    /program-sections/{id}                   UpdateSectionRequest         -> 200  PRECEPTOR|ADMINISTRATIVO
POST   /program-sections/{id}/deactivate                                    -> 204  PRECEPTOR|ADMINISTRATIVO
GET    /subjects/{id}/sections                                              -> 200  cualquier rol autenticado
GET    /program-sections/{id}                                               -> 200  cualquier rol autenticado
POST   /program-sections/{id}/instructors       AssignInstructorRequest      -> 201  PRECEPTOR|ADMINISTRATIVO
GET    /program-sections/{id}/instructors                                   -> 200  cualquier rol autenticado
DELETE /program-sections/{id}/instructors/{aid}                             -> 204  PRECEPTOR|ADMINISTRATIVO

POST   /course-subjects/{id}/sections           CreateSectionRequest         -> 201  PRECEPTOR|ADMINISTRATIVO
PUT    /course-sections/{id}                    UpdateSectionRequest         -> 200  PRECEPTOR|ADMINISTRATIVO
POST   /course-sections/{id}/deactivate                                     -> 204  PRECEPTOR|ADMINISTRATIVO
GET    /course-subjects/{id}/sections                                       -> 200  cualquier rol autenticado
GET    /course-sections/{id}                                                -> 200  cualquier rol autenticado
POST   /course-sections/{id}/instructors        AssignInstructorRequest      -> 201  PRECEPTOR|ADMINISTRATIVO
GET    /course-sections/{id}/instructors                                    -> 200  cualquier rol autenticado
DELETE /course-sections/{id}/instructors/{aid}                              -> 204  PRECEPTOR|ADMINISTRATIVO
```

## Preguntas abiertas (menores, no bloquean el arranque de la implementación)

1. **¿`ProgramSubject.curricularYear` debería validarse contra `Program.totalYears`?** (ej. no permitir año 5 en una carrera de 4 años). No se pidió explícitamente; queda sin esa validación por ahora — se puede agregar después sin romper nada si hace falta.
2. **¿Se necesita evitar que dos `Term` tengan fechas superpuestas?** Hoy no hay ninguna validación de solapamiento entre períodos. Se deja fuera por lo mismo que ya señalaba la v1: `Term.type` sigue siendo texto libre, y formalizar el solapamiento probablemente requiera formalizar `type` primero.
3. **¿`AssignInstructorRequest` debería impedir que el mismo docente quede asignado a dos comisiones con horarios que se pisan?** No se pidió y agregarlo requeriría comparar horarios en texto libre (`schedule` no es una estructura de horario, es un `String`) — quedaría para una spec futura que formalice horarios como datos estructurados.

## Deuda técnica

- **`CourseSubjectPrerequisite` queda sin ningún repositorio/servicio** (decisión 11). La entidad y la tabla siguen existiendo, sin borrarse.
- **`Term.type` sigue siendo texto libre**, no un enum.
- **Sin unique constraint en `Term` sobre `(year, type)`.**
- **`EvaluationScheme` sigue teniendo el diseño "plano" de notas por intento** conviviendo con `GradeItem` — pertenece a Fase 3, no se toca acá.
- **El cálculo real de "esta carrera está completa" (créditos + obligatorias) es solo una regla de negocio documentada acá (decisión 4), sin código que la ejecute todavía** — se implementa en la spec de Inscripciones.
- **`ProgramSubjectSectionEnrollment` queda con un nombre desalineado** tras el renombre de `ProgramSubjectSection`→`SubjectSection` (ver nota en "Alcance") — se resuelve, si hace falta, en la spec de Inscripciones.

## Verificación (cuando se implemente)

Cada caso de uso con un test de integración real, contra Postgres vía Testcontainers.

- Alta de `Subject` → 201. Nombre duplicado → 409.
- Alta de `Program` con créditos y ventana de admisión → 201.
- Agregar el mismo `Subject` a dos `Program` distintas, cada una con su propio `curricularYear`/`credits` → dos filas `ProgramSubject` independientes, ninguna pisa a la otra.
- Agregar el mismo `Subject` dos veces a la misma `Program` → 409 (`ProgramSubjectAlreadyExistsException`).
- Etiquetar una `ProgramSubject` con un `electiveGroupId` que no tiene rango asignado a esa carrera → 400 (`ElectiveGroupNotAssignedException`). Asignar el rango primero (`POST /programs/{id}/elective-groups`) y repetir → 201.
- Agregar correlatividad entre dos entradas de carreras distintas → 400 (`InvalidPrerequisiteException`).
- Agregar correlatividad que crea un ciclo de 2 pasos (A→B→A) y de 3 pasos (A→B→C→A) → 400 (`CircularPrerequisiteException`) en ambos casos.
- Crear una `SubjectSection` para un `Subject` que está en el plan de dos `Program` distintas → una sola comisión, visible desde `GET /subjects/{id}/sections`; **la spec de Inscripciones es la que verifica que alumnos de ambas carreras puedan inscribirse ahí**, acá solo se verifica que el modelo lo permita (no hay ninguna referencia a `Program` en `SubjectSection`).
- Asignar el mismo docente con el mismo rol dos veces a la misma comisión → 409.
- Desactivar un `Program`/`Course`/`Term`/`Subject`/comisión → `status = INACTIVE`, sigue existiendo (no hard delete), no aparece si el listado filtra por activos (a definir en el DTO de listado si hace falta ese filtro, no bloqueante).
- Todos los endpoints de escritura de "oferta académica"/correlatividades sin rol Administrativo → 403. Los de comisiones/términos sin rol Preceptor ni Administrativo → 403. Los `GET` con cualquier rol autenticado → 200.
