---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: la que integre la Fase 1 de esta épica (Aula y horario estructurado)
---

# Spec — Backend, ciclo académico y aprobación

**Este documento es solo diseño.** Segunda fase de la [[Épica 4 - Oferta académica (aulas, horarios y ciclos)]]. Modela el concepto de "ciclo" — el conjunto de comisiones que se dan de alta juntas para una carrera o curso en un período, con un estado de aprobación que el Director revisa antes de que las inscripciones puedan abrirse. Depende de que la [[Spec - Backend, aula y horario estructurado]] (Fase 1) ya esté implementada — una comisión de un ciclo necesita aula/horario estructurado para poder validar conflicto en el momento de aprobar.

## Contexto verificado antes de diseñar

- No existe hoy ningún concepto de "ciclo" ni de agrupación de comisiones por carrera+período con estado propio — verificado, no hay ninguna entidad ni tabla que se le parezca.
- `Term.enrollmentStart`/`enrollmentEnd` ya existen y ya se validan por fecha en `SubjectSectionEnrollmentService` (Fase de Inscripciones académicas) — **la activación automática de inscripciones en la fecha del período NO es trabajo nuevo de esta fase**, se resuelve solo con que las comisiones del ciclo tengan asignado el `Term` correcto y ese `Term` tenga su ventana de inscripción seteada. Esta fase no toca esa lógica.
- El patrón de solicitud/aprobación ya existe dos veces en el proyecto (`GraduationRequest` y `DirectorApprovalRequest`, Fase 4 del backend) — se reusa el mismo patrón general (entidad con estado + actor que decide + motivo de rechazo), no se reinventa desde cero.
- `SubjectSection.status`/`CourseSubjectSection.status` ya existen (`StatusType`, `ACTIVE`/`INACTIVE`) — se reusan para representar si una comisión del ciclo ya es visible/inscribible o todavía no.

## Decisiones tomadas

1. **Entidad nueva `AcademicOfferingCycle`, no una extensión de `Term`.** Un `Term` es el período (2do cuatrimestre 2026); un ciclo es "la oferta de UNA carrera (o curso) dentro de ese período". Varias carreras tienen, cada una, su propio ciclo dentro del mismo `Term` — hacen falta múltiples filas por `Term`, así que no puede ser un campo más de `Term`.
2. **Un ciclo pertenece a una `Program` O a un `Course`, nunca a ambas — constraint a nivel base, no solo a nivel de validación de servicio.** Refleja la distinción de dominio ya fijada en los mockups: [[Preceptor · Detalle de carrera (materias)]] muestra una carrera con N materias agrupadas, [[Preceptor · Detalle de curso]] muestra que un curso ES la unidad, sin materias adentro.
3. **Constraint: como mucho un ciclo en estado `DRAFT` o `PENDING_APPROVAL` por `(program, term)` (o `(course, term)`).** Esto es literalmente el requisito "no puedo repetir la carrera" — se implementa con un **índice único parcial** (mismo patrón ya usado en Fase 4 del backend para `graduation_request`, que excluye `REJECTED` de su unique index): acá se excluyen `APPROVED`/`REJECTED`/`CLOSED`, dejando único solo el par `(program_id, term_id)` mientras el estado esté en curso.
4. **Las comisiones (`SubjectSection`/`CourseSubjectSection`) creadas por un ciclo nacen con `status = INACTIVE`.** Pasan a `ACTIVE` recién cuando el ciclo se aprueba (`AcademicOfferingCycleService.aprobar`, que itera sus comisiones y las activa en una sola transacción). Antes de la aprobación, un alumno no puede verlas ni inscribirse — se apoya en el filtro de `status` que ya deberían tener los listados de comisiones disponibles (a confirmar contra `SubjectSectionEnrollmentService` que efectivamente filtre por `ACTIVE`, no asumido).
5. **La aprobación es un flujo propio (`AcademicOfferingCycleService.aprobar/rechazar`), no se fuerza dentro de `DirectorApprovalRequest`.** `DirectorApprovalRequest` modela *excepciones puntuales* (RF-DI-03: examen fuera de término, condonación de correlatividad) — semánticamente distinto de "aprobar la apertura de una oferta completa" (más cercano a RF-DI-02, que hoy no tiene ningún flujo implementado, ver nota en [[Spec - Estructura académica]] alcance). Forzar el ciclo dentro del modelo de excepciones lo distorsionaría; se modela como su propio flujo con sus propios endpoints, y el frontend de **[[Spec - Director, aprobaciones]]** necesita sumar esta tercera fuente de datos a su bandeja (ya anotado ahí como punto de extensión pendiente).
6. **Al aprobar, se corre `SectionConflictChecker` (Fase 1) sobre TODAS las comisiones del ciclo entre sí, no solo al cargarlas una por una.** Es una segunda pasada de seguridad: aunque cada comisión individual ya se validó contra el resto de la oferta al cargarse (Fase 1), aprobar dispara una revalidación completa del conjunto por si el estado de otras comisiones cambió entre la carga y la aprobación (ej. otro ciclo se aprobó en el medio y ahora sí hay conflicto). Si encuentra conflicto, el `approve()` se rechaza con el mismo detalle que en el alta, y el ciclo queda en `PENDING_APPROVAL` sin cambios.
7. **Modificar una comisión de un ciclo ya `APPROVED` la vuelve a poner `PENDING_APPROVAL` — pero solo a ELLA, no al ciclo completo.** Reflejando el mockup [[Preceptor · Detalle de carrera (materias)]] y su banner de advertencia: el resto de las comisiones del ciclo siguen `ACTIVE`, únicamente la comisión editada pasa a necesitar re-aprobación. Esto significa que el estado "Pendiente de aprobación" no es solo del `AcademicOfferingCycle` sino que también puede vivir a nivel de una `SubjectSection`/`CourseSubjectSection` individual dentro de un ciclo ya aprobado — se modela con un campo `pendingApproval: boolean` en la comisión (no un nuevo `StatusType`, para no romper el uso ya establecido de `ACTIVE`/`INACTIVE`), true mientras espera esa re-aprobación puntual.

## Alcance

- Entidad `AcademicOfferingCycle` con su máquina de estados (`DRAFT` → `PENDING_APPROVAL` → `APPROVED`/`REJECTED`; `APPROVED` → `CLOSED` al cerrar el período).
- Servicio de alta de ciclo en borrador, envío a aprobación, aprobación/rechazo del Director.
- Campo `pendingApproval` en `SubjectSection`/`CourseSubjectSection` + flujo de "modificar comisión de ciclo aprobado" (decisión 7).
- Vinculación de cada comisión a su `AcademicOfferingCycle` de origen (FK nullable — comisiones creadas fuera del flujo de ciclo, vía alta suelta como [[Preceptor · Nueva comisión (conflicto)]], no tienen ciclo).

**Explícitamente fuera de esta fase:**
- Cualquier pantalla de frontend — Fases 3 y 4 de esta épica.
- RF-DI-02 formal como aprobación de *apertura de carrera/curso en sí* (alta de `Program`/`Course` nuevos) — esta spec aprueba la *oferta* (comisiones) de una carrera/curso que YA existe, no la creación de la carrera/curso.

## Diseño técnico

### Entidad `AcademicOfferingCycle`

```java
@Getter
@Setter
@Entity
@Table(name = "academic_offering_cycle")
public class AcademicOfferingCycle {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "term_id", nullable = false)
    private Term term;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "program_id")
    private Program program; // nullable — exactamente uno de program/course, ver constraint

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "course_id")
    private Course course; // nullable

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false)
    private AcademicOfferingCycleStatus status = AcademicOfferingCycleStatus.DRAFT;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "created_by", nullable = false)
    private Person createdBy;

    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "decided_by")
    private Person decidedBy; // nullable hasta que el Director decide

    @Column(name = "decided_at")
    private LocalDateTime decidedAt;

    @Column(name = "rejection_reason")
    private String rejectionReason;
}

public enum AcademicOfferingCycleStatus {
    DRAFT, PENDING_APPROVAL, APPROVED, REJECTED, CLOSED
}
```

### Migración nueva

`db/migration/V23__academic_offering_cycle.sql` (número a confirmar contra la última versión real al momento de implementar):
```sql
create table academic_offering_cycle (
    id bigint generated by default as identity,
    term_id bigint not null references term (id),
    program_id bigint references program (id),
    course_id bigint references course (id),
    status varchar(20) not null default 'DRAFT',
    created_by bigint not null references person (id),
    created_at timestamp not null,
    decided_by bigint references person (id),
    decided_at timestamp,
    rejection_reason varchar(500),
    primary key (id),
    constraint chk_cycle_exactly_one_target
        check (
            (program_id is not null and course_id is null) or
            (program_id is null and course_id is not null)
        )
);

-- Decisión 3: como mucho un ciclo "en curso" (no decidido todavía) por carrera+período.
create unique index uk_cycle_program_term_active on academic_offering_cycle (program_id, term_id)
    where status in ('DRAFT', 'PENDING_APPROVAL') and program_id is not null;
create unique index uk_cycle_course_term_active on academic_offering_cycle (course_id, term_id)
    where status in ('DRAFT', 'PENDING_APPROVAL') and course_id is not null;

alter table program_section add column academic_offering_cycle_id bigint references academic_offering_cycle (id);
alter table program_section add column pending_approval boolean not null default false;
alter table course_section add column academic_offering_cycle_id bigint references academic_offering_cycle (id);
alter table course_section add column pending_approval boolean not null default false;
```

### Repositorio

- `AcademicOfferingCycleRepository` — `findByProgramIdOrderByCreatedAtDesc(Long programId)`, `findByCourseIdOrderByCreatedAtDesc(Long courseId)` (alimenta la bandeja con historial, incluyendo ciclos anteriores — [[Preceptor · Oferta académica (bandeja de ciclos)]]), `findByStatus(AcademicOfferingCycleStatus status)` (bandeja del Director).

### Servicio

```java
// service/AcademicOfferingCycleService.java

// iniciarCiclo(programId | courseId, termId): valida que no haya otro DRAFT/PENDING_APPROVAL
// para ese (target, term) — 409 CycleAlreadyInProgressException si lo hay. Crea en DRAFT.

// agregarComision(cicloId, ...): crea la SubjectSection/CourseSubjectSection asociada al
// ciclo, status=INACTIVE, corre SectionConflictChecker (Fase 1) contra TODA la oferta
// existente (no solo la del propio ciclo en construcción).

// enviarAAprobacion(cicloId): valida que el ciclo tenga al menos una comisión y que
// todas tengan docente titular asignado (mismo chequeo que el paso 2 del wizard,
// revalidado server-side — nunca confiar solo en la validación de frontend) — 400
// CycleIncompleteException si falta algo. Cambia status a PENDING_APPROVAL.

// aprobar(cicloId, directorId): revalida conflicto sobre el conjunto completo (decisión 6),
// activa todas sus comisiones (status=ACTIVE), marca el ciclo APPROVED, decidedBy/decidedAt.

// rechazar(cicloId, directorId, motivo): status=REJECTED, decidedBy/decidedAt/rejectionReason.
// Las comisiones quedan INACTIVE (no se borran — el Preceptor puede editarlas y volver a
// enviar a aprobación, iniciando el ciclo de nuevo o reabriendo este mismo, a definir en
// la implementación si se reabre el mismo registro o se crea uno nuevo).

// modificarComisionDeCicloAprobado(seccionId, cambios): aplica los cambios (aula/horario/
// docente), corre SectionConflictChecker si cambió aula/horario, marca esa comisión puntual
// pending_approval=true (decisión 7) — el resto del ciclo sigue ACTIVE sin tocarse.

// aprobarModificacionPuntual(seccionId, directorId) / rechazarModificacionPuntual(...):
// resuelve el pending_approval de UNA comisión, sin afectar el status del ciclo completo.
```

### Excepciones nuevas

| Excepción | HTTP | Cuándo |
|---|---|---|
| `CycleAlreadyInProgressException` | 409 | ya hay un ciclo `DRAFT`/`PENDING_APPROVAL` para esa carrera/curso+período |
| `CycleIncompleteException` | 400 | se intenta enviar a aprobación sin comisiones, o con alguna sin docente titular |
| `CycleNotFoundException` | 404 | id de ciclo inexistente |
| `CycleNotPendingApprovalException` | 409 | se intenta aprobar/rechazar un ciclo que no está en `PENDING_APPROVAL` |

### Endpoints y autorización

```
POST   /academic-offering-cycles                 (programId|courseId, termId)      -> 201  PRECEPTOR|ADMINISTRATIVO
GET    /academic-offering-cycles?program={id}                                       -> 200  cualquier rol autenticado
GET    /academic-offering-cycles?course={id}                                        -> 200  cualquier rol autenticado
GET    /academic-offering-cycles?status=PENDING_APPROVAL                            -> 200  DIRECTOR (bandeja de aprobaciones)
POST   /academic-offering-cycles/{id}/sections    (crea comisión dentro del ciclo)  -> 201  PRECEPTOR|ADMINISTRATIVO
POST   /academic-offering-cycles/{id}/submit                                        -> 200  PRECEPTOR|ADMINISTRATIVO
POST   /academic-offering-cycles/{id}/approve                                       -> 200  DIRECTOR
POST   /academic-offering-cycles/{id}/reject      (motivo)                          -> 200  DIRECTOR
POST   /program-sections/{id}/request-modification  (cambios de aula/horario/docente) -> 200  PRECEPTOR|ADMINISTRATIVO
POST   /program-sections/{id}/approve-modification                                  -> 200  DIRECTOR
POST   /program-sections/{id}/reject-modification (motivo)                          -> 200  DIRECTOR
```
(equivalentes para `course-sections` donde aplique).

## Preguntas abiertas

1. **Un ciclo de Curso, ¿agrupa varias comisiones o es 1:1 con el propio Curso?** Ver nota en el índice de la épica — el modelo de esta spec permite ambos (un ciclo de `course_id` puede tener N comisiones, igual que uno de `program_id`), pero el caso de uso real de un Curso puede ser siempre 1 comisión. No bloquea la implementación (el modelo no fuerza ninguna de las dos), sí conviene confirmarlo antes de terminar el wizard de la Fase 4.
2. **¿Se puede reabrir un ciclo `REJECTED` editándolo, o hay que iniciar uno nuevo?** El diseño de arriba asume "uno nuevo" (más simple, consistente con el índice único parcial que excluye `REJECTED`), pero no se confirmó explícitamente con producto.

## Verificación (cuando se implemente)

- Iniciar un ciclo para una carrera que ya tiene uno `PENDING_APPROVAL` → 409.
- Iniciar un ciclo para la misma carrera después de que el anterior fue `APPROVED` (no `PENDING_APPROVAL`/`DRAFT`) → permitido, no rompe el índice único parcial.
- Enviar a aprobación un ciclo sin comisiones → 400.
- Aprobar un ciclo → sus comisiones pasan a `ACTIVE`, visibles para inscripción (verificar contra el filtro real de `SubjectSectionEnrollmentService`).
- Modificar el aula de una comisión de un ciclo `APPROVED` → esa comisión puntual pasa a `pending_approval=true`, el resto del ciclo sigue `ACTIVE` sin cambios.
- Aprobar un ciclo cuyas comisiones ahora chocan con otra oferta aprobada mientras tanto → rechaza con el detalle del conflicto, el ciclo permanece `PENDING_APPROVAL`.
