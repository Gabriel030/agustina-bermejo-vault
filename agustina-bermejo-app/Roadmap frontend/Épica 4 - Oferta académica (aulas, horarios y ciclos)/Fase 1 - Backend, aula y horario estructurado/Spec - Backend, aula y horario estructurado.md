---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop
---

# Spec — Backend, aula y horario estructurado

**Este documento es solo diseño.** Primera fase de la [[Épica 4 - Oferta académica (aulas, horarios y ciclos)]]. Reemplaza el horario de texto libre de las comisiones por un modelo estructurado que permite validar solapamiento de aula, y agrega el catálogo de aulas. Escrito para que lo tome un agente que no participó de la conversación de diseño — cada decisión trae su motivo.

## Contexto verificado antes de diseñar

- `SubjectSection.schedule` y `CourseSubjectSection.schedule` son hoy `@Column(name = "schedule") private String schedule` — texto completamente libre, sin ninguna estructura (`SubjectSection.java:50-51`, `CourseSubjectSection.java:44-45`).
- Grep exhaustivo (`grep -rli "aula\|classroom" backend/src/main/java/`) no encuentra **ningún** archivo relacionado con aulas/sede — no existe el concepto en el modelo hoy.
- Ya se decidió con el dueño del producto (ronda de preguntas durante el diseño de mockups): **catálogo fijo de aulas con capacidad** (no aulas ad-hoc por texto), **horario estructurado** (día(s) + hora inicio/fin, no texto libre) para poder validar solapamiento, y **una sola sede** (no hace falta modelar sede/campus todavía).
- `Term` ya existe con `startDate`/`endDate` — el horario estructurado de una comisión vive dentro de un `Term`, la validación de conflicto se acota a comisiones del mismo `Term`.

## Decisiones tomadas

1. **`Classroom` nueva, catálogo fijo administrado, no texto libre.** Entidad simple: nombre, capacidad, estado. Sin jerarquía de sede/edificio (una sola sede, decisión ya tomada).
2. **El horario de una comisión pasa a ser una lista de franjas (`SectionScheduleSlot`), no un solo día+hora.** Los mockups muestran comisiones que se dictan más de un día por semana (ej. "Lu/Mi 18–21", visto en `PreceptorOfertaAcademica.dc.html`) — un solo `dayOfWeek`+`startTime`+`endTime` por comisión no alcanza. Cada franja pertenece a una sola comisión y apunta a una sola `Classroom` (una comisión puede, en teoría, usar aulas distintas en días distintos — el modelo lo permite aunque los mockups siempre muestran la misma aula para toda la comisión; no se fuerza esa restricción porque no se pidió explícitamente).
3. **Se conserva el campo `schedule` de texto libre, no se borra.** Aunque pasa a ser redundante con las franjas estructuradas, borrarlo es una migración destructiva sin necesidad real — se lo deja como campo de notas libres opcional ("dictado quincenal", etc.) y se lo saca de la responsabilidad de representar el horario real. Se documenta en el javadoc de la entidad que el horario "oficial" es la lista de franjas, no este campo.
4. **La validación de conflicto es un servicio de dominio propio (`SectionConflictChecker`), no un método más de `SubjectSectionService`.** Se va a reusar tal cual desde el flujo de alta de comisión suelta (`SubjectSectionService.crearComision`), desde el paso 3 del wizard de alta de ciclo (Fase 4 de esta épica) y desde el flujo de modificación de una comisión aprobada — tres consumidores distintos justifican que sea un servicio de dominio independiente en vez de lógica enterrada dentro de un service ya existente.
5. **El algoritmo de conflicto compara por `(classroomId, dayOfWeek, term)` y solapamiento de rango horario**, no igualdad exacta de horario — dos franjas se pisan si `nuevaInicio < existenteFin && nuevaFin > existenteInicio` (solapamiento clásico de intervalos), no solo si son idénticas.

## Alcance

- Alta/edición/baja/listado de `Classroom` (catálogo administrado — Preceptor/Administrativo).
- Reemplazo del horario de `SubjectSection`/`CourseSubjectSection` por franjas estructuradas (`SectionScheduleSlot`), con aula por franja.
- Servicio `SectionConflictChecker` con el algoritmo de detección de solapamiento.
- Endpoint de "disponibilidad de aulas" — dado un `Term` + rango de día/hora, devolver qué aulas están libres, usado por el paso 3 del wizard (Fase 4 de esta épica) y por la vista de calendario (Fase 3).

**Explícitamente fuera de esta fase:**
- El concepto de "ciclo" y su aprobación — Fase 2 de esta épica.
- Cualquier pantalla de frontend — Fases 3 y 4.

## Diseño técnico

### Entidades nuevas

**`entity/Classroom.java`:**
```java
@Getter
@Setter
@Entity
@Table(name = "classroom")
public class Classroom {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "name", nullable = false, unique = true)
    private String name;

    @Column(name = "capacity", nullable = false)
    private Integer capacity;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false)
    private StatusType status = StatusType.ACTIVE;
}
```

**`entity/SectionScheduleSlot.java`** (una franja horaria de una comisión — reutilizable desde `SubjectSection` y `CourseSubjectSection` vía una FK nullable a cada una; alternativa evaluada: dos tablas separadas `subject_section_schedule_slot`/`course_section_schedule_slot` — **se elige la FK dual con constraint de "exactamente una de las dos"** para no duplicar el algoritmo de conflicto entre dos entidades gemelas):
```java
@Getter
@Setter
@Entity
@Table(name = "section_schedule_slot")
public class SectionScheduleSlot {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "subject_section_id")
    private SubjectSection subjectSection;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "course_section_id")
    private CourseSubjectSection courseSection;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "classroom_id", nullable = false)
    private Classroom classroom;

    @Enumerated(EnumType.STRING)
    @Column(name = "day_of_week", nullable = false)
    private DayOfWeek dayOfWeek; // java.time.DayOfWeek — MONDAY..FRIDAY en el alcance actual

    @Column(name = "start_time", nullable = false)
    private LocalTime startTime;

    @Column(name = "end_time", nullable = false)
    private LocalTime endTime;
}
```
Constraint a nivel base: exactamente una de `subject_section_id`/`course_section_id` no nula (`CHECK`, ver migración).

### Migración nueva

`db/migration/V22__classroom_and_structured_schedule.sql` (número de versión a confirmar contra la última real del proyecto — V21 fue Fase 4, verificar si hay una V posterior de hardening antes de asignar el número definitivo):
```sql
create table classroom (
    id bigint generated by default as identity,
    name varchar(255) not null,
    capacity integer not null,
    status varchar(20) not null default 'ACTIVE',
    primary key (id),
    constraint uk_classroom_name unique (name)
);

create table section_schedule_slot (
    id bigint generated by default as identity,
    subject_section_id bigint references program_section (id),
    course_section_id bigint references course_section (id),
    classroom_id bigint not null references classroom (id),
    day_of_week varchar(10) not null,
    start_time time not null,
    end_time time not null,
    primary key (id),
    constraint chk_schedule_slot_exactly_one_section
        check (
            (subject_section_id is not null and course_section_id is null) or
            (subject_section_id is null and course_section_id is not null)
        ),
    constraint chk_schedule_slot_valid_range check (end_time > start_time)
);

create index ix_schedule_slot_classroom_day on section_schedule_slot (classroom_id, day_of_week);
```
El índice sobre `(classroom_id, day_of_week)` es el que hace viable el algoritmo de conflicto sin escanear toda la tabla — la consulta de disponibilidad siempre filtra primero por esos dos campos.

### Repositorios nuevos

- `ClassroomRepository` — `findByName(String name)`.
- `SectionScheduleSlotRepository` — `findByClassroomIdAndDayOfWeek(Long classroomId, DayOfWeek day)` (la consulta base del chequeo de conflicto), `findBySubjectSectionId(Long id)`, `findByCourseSectionId(Long id)`.

### Servicio de conflicto

```java
// service/SectionConflictChecker.java
public class SectionConflictChecker {

    // Lanza SectionScheduleConflictException si alguna franja nueva se solapa
    // con una franja EXISTENTE de otra comisión en la misma aula y día.
    // "otra comisión" excluye explícitamente las franjas de la propia comisión
    // que se está editando (pasar su id para excluirlo en modo edición).
    public void verificarSinConflicto(List<NuevaFranja> franjasPropuestas, Long comisionAExcluirId) {
        for (NuevaFranja franja : franjasPropuestas) {
            List<SectionScheduleSlot> existentes = repo.findByClassroomIdAndDayOfWeek(
                    franja.classroomId(), franja.dayOfWeek());
            for (SectionScheduleSlot existente : existentes) {
                if (perteneceALaMismaComision(existente, comisionAExcluirId)) continue;
                if (seSolapan(franja, existente)) {
                    throw new SectionScheduleConflictException(existente);
                }
            }
        }
    }

    private boolean seSolapan(NuevaFranja nueva, SectionScheduleSlot existente) {
        return nueva.startTime().isBefore(existente.getEndTime())
                && nueva.endTime().isAfter(existente.getStartTime());
    }
}
```
`SectionScheduleConflictException` (409) lleva el detalle de qué comisión choca (materia + comisión + docente), para que el mensaje de error sea tan específico como el que muestra [[Preceptor · Nueva comisión (conflicto)]] — no un "hay un conflicto" genérico.

### Endpoint de disponibilidad

`GET /terms/{termId}/classrooms/availability?dayOfWeek=WEDNESDAY&startTime=19:00&endTime=22:00` → devuelve todas las `Classroom` activas con un flag `libre: boolean` para ese rango puntual — es la consulta que alimenta el panel derecho del paso 3 del wizard (Fase 4) y la lista buscable de [[Preceptor · Calendario (vista secundaria)]] (Fase 3).

### DTOs

```java
public record CreateClassroomRequest(@NotBlank String name, @NotNull @Positive Integer capacity) {}
public record ClassroomResponse(Long id, String name, Integer capacity, String status) {}

public record ScheduleSlotRequest(
        @NotNull Long classroomId, @NotNull DayOfWeek dayOfWeek,
        @NotNull LocalTime startTime, @NotNull LocalTime endTime) {}

public record ClassroomAvailabilityResponse(Long classroomId, String classroomName, Integer capacity, boolean libre) {}
```

### Endpoints y autorización

Mismo criterio de autorización que "Comisiones" en la matriz de permisos ya usada en [[Spec - Estructura académica]]: CRUD para Preceptor y Administrativo, lectura para cualquier rol autenticado.

```
POST   /classrooms                                CreateClassroomRequest   -> 201  PRECEPTOR|ADMINISTRATIVO
GET    /classrooms                                                         -> 200  cualquier rol autenticado
POST   /classrooms/{id}/deactivate                                         -> 204  PRECEPTOR|ADMINISTRATIVO
GET    /terms/{id}/classrooms/availability        (query params arriba)    -> 200  cualquier rol autenticado
```

Los endpoints existentes de alta/edición de comisión (`POST /subjects/{id}/sections`, `PUT /program-sections/{id}`, y sus equivalentes de `course-sections`) se extienden para aceptar `List<ScheduleSlotRequest>` en vez de (o adicional a) el `schedule` de texto libre, y disparan `SectionConflictChecker.verificarSinConflicto` antes de persistir.

## Preguntas abiertas

1. ¿Una comisión puede usar aulas distintas en días distintos, o siempre la misma aula para todas sus franjas? El modelo lo permite (decisión 2), pero el frontend del wizard (Fase 4) asume una sola aula por comisión en el mockup actual — si el negocio confirma que siempre es una sola aula, se puede simplificar el modelo a `classroom_id` en la comisión en vez de por franja. **No bloquea esta fase**, se puede migrar después sin romper nada si hace falta.

## Deuda técnica

- `schedule` (texto libre) queda en la entidad como campo de notas, ya no representa el horario real — documentar esto explícitamente en el javadoc para que nadie lo vuelva a leer como fuente de verdad.

## Verificación (cuando se implemente)

- Crear una comisión con una franja Miércoles 19–22 en Aula 3, y otra comisión con la misma franja exacta en la misma aula → 409 (`SectionScheduleConflictException`) con el detalle de la comisión que choca.
- La misma franja de horario en una aula DISTINTA → sin conflicto, se crea.
- Franjas que no se solapan en el mismo día/aula (ej. 08–10 y 10–12) → sin conflicto, aunque compartan aula y día (el límite exacto `10:00` no cuenta como solapamiento).
- Editar una comisión sin cambiar su propio horario → no debe detectar conflicto contra sí misma (verificar la exclusión por id).
- `GET /terms/{id}/classrooms/availability` con un rango sin ninguna comisión cargada todavía → todas las aulas activas devueltas con `libre: true`.
