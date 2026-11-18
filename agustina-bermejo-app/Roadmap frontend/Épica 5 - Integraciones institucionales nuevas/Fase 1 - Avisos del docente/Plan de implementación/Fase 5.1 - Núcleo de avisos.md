---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 5.1
estado: diseñado, no implementado
---

# Fase 5.1 — Núcleo de avisos

## Depende de

Nada del backend. Convenciones compartidas en
[[Plan de implementación - Avisos del docente]]. Diseño visual en [[Docente · Avisos]].

**Queda sin resolver al terminar**: todo aviso va a **toda la comisión** — la
segmentación llega en [[Fase 5.2 - Segmentación de destinatarios]]. Y todo aviso se envía
**al publicarse** — lo programado llega en [[Fase 5.3 - Envío programado]]. Esta fase deja
el campo `audienceLabel` con el valor fijo `"Toda la comisión"` para que la 5.2 solo tenga
que empezar a variarlo.

## Flujos de usuario (spec funcional)

### El Docente publica un aviso

1. Entra a una comisión que dicta y va a la pestaña Avisos.
2. Toca «Nuevo aviso», elige categoría, escribe título y mensaje, y opcionalmente fija
   hasta cuándo se muestra.
3. Publica. El aviso queda visible para los alumnos de esa comisión y cada uno recibe una
   notificación en la campanita.

### El Docente corrige un aviso

Edita título, mensaje, categoría, urgencia o caducidad. **Al guardar, los alumnos vuelven
a recibir la notificación** — decisión 6, tomada a sabiendas de que desalienta corregir
erratas. El formulario lo advierte antes de guardar.

### El Docente da de baja un aviso

Lo elimina. Deja de verse en Novedades **y** desaparece de las notificaciones de quienes
todavía no lo abrieron, para no dejar un puntero colgado.

### El Alumno ve sus novedades

Entra a Inicio y ve los avisos de todas las comisiones donde está inscripto, ordenados por
fecha descendente, sin los que ya caducaron.

### Criterios de aceptación

- **Dado** un Docente que NO es instructor de una comisión, **cuando** intenta crear un
  aviso ahí, **entonces** recibe `403`.
- **Dado** un Docente instructor de un **curso suelto**, **cuando** crea un aviso,
  **entonces** funciona igual que en una materia de carrera.
- **Dado** un aviso con `expiresAt` en el pasado, **cuando** el Alumno pide sus novedades,
  **entonces** ese aviso **no** aparece.
- **Dado** un aviso sin `expiresAt`, **cuando** pasa cualquier cantidad de tiempo,
  **entonces** sigue apareciendo.
- **Dado** un Alumno inscripto en 2 comisiones con avisos, **cuando** pide sus novedades,
  **entonces** ve los de ambas, ordenados por fecha descendente.
- **Dado** un Alumno sin inscripciones activas, **cuando** pide sus novedades,
  **entonces** recibe lista vacía, no un error.
- **Dado** un aviso publicado, **cuando** el autor lo edita, **entonces** los mismos
  alumnos reciben una notificación nueva y el aviso queda marcado como editado.
- **Dado** un aviso publicado, **cuando** el autor lo elimina, **entonces** las
  notificaciones asociadas no leídas también desaparecen.
- **Dado** un Docente que es instructor pero **no** el autor del aviso, **cuando** intenta
  editarlo, **entonces** puede — la comisión puede ser co-dictada y el aviso es de la
  comisión, no de la persona.

## Patrón de diseño usado

**Use Case (buckpal)** — el patrón del repo desde el refactor package-by-feature. Cada
operación es una interfaz `XxxUseCase` + un `XxxService` anotado `@UseCase`. Acá hay cinco
operaciones de dos actores distintos (Docente publica/edita/elimina/lista, Alumno lee su
feed), que es exactamente el caso donde un `Service` con muchos métodos se vuelve un cajón
de sastre.

**Domain Event / Observer**, reusando la infraestructura que ya existe en `notification/`:
`AnnouncementPublishedEvent implements DomainNotificationEvent`, publicado con
`ApplicationEventPublisher`, y el `NotificationDispatcher` existente lo reparte a los
`NotificationChannel`. **No se escribe contra `NotificationRepository` directo** — eso
rompería el punto del dispatcher y dejaría afuera al canal de WhatsApp de la Fase 5.2 de
la épica.

**Policy como colaborador de `service/`** — `SectionInstructorAccess`, mismo criterio que
`StaffRoleAssignmentPolicy` en `identity/`: la regla «¿este docente dicta esta comisión?»
depende de datos, así que no puede vivir en un `@PreAuthorize`, y la usan varios use cases.

**Invariante XOR en la entidad**, con el precedente exacto de `GradeItem`: un aviso
pertenece a una `SubjectSection` **o** a una `CourseSubjectSection`, nunca a las dos ni a
ninguna, validado con `@Check` en la tabla y `@PrePersist`/`@PreUpdate` en la clase.

## Entidades

```java
@Entity
@Table(name = "announcement")
@Check(constraints = "(subject_section_id IS NOT NULL AND course_section_id IS NULL) "
        + "OR (subject_section_id IS NULL AND course_section_id IS NOT NULL)")
public class Announcement {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    private Long version;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "subject_section_id")
    private SubjectSection subjectSection;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "course_section_id")
    private CourseSubjectSection courseSubjectSection;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "created_by_id", nullable = false)
    private Person createdBy;

    @Column(name = "title", nullable = false, length = 100)
    private String title;

    @Column(name = "body", nullable = false, length = 1000)
    private String body;

    @Enumerated(EnumType.STRING)
    @Column(name = "category", nullable = false)
    private AnnouncementCategory category;

    @Column(name = "urgent", nullable = false)
    private boolean urgent;

    @Column(name = "expires_at")
    private LocalDate expiresAt;

    @Column(name = "audience_label", nullable = false)
    private String audienceLabel;

    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt;
}
```

`expiresAt` es `LocalDate`, no `LocalDateTime`: el docente decide **hasta qué día** se
muestra, no hasta qué hora. Es el último día inclusive.

`urgent` es un campo aparte y **no** un valor de `AnnouncementCategory` — decisión 9:
categoría es tema, urgencia es prioridad, y un recordatorio puede ser urgente.

```java
public enum AnnouncementCategory {
    EVALUATION, REMINDER, MATERIAL, SCHEDULING, ADMIN
}
```

La traducción al castellano vive en el frontend, no en el enum — misma regla que el resto
de los enums del proyecto.

### Cambio en `NotificationType`

Se agregan dos valores a `notification/entity/NotificationType.java`:

```java
ANNOUNCEMENT_PUBLISHED,
ANNOUNCEMENT_UPDATED
```

⚠️ Al agregarlos hay que sumarlos **también** a `TIPO_NOTIFICACION_LABEL` y
`TONO_NOTIFICACION` en `frontend/src/lib/notificaciones.js`, o la campanita le muestra al
usuario el nombre crudo del enum. Ya hay 4 tipos con ese bug; no agregar dos más.

## Servicios de dominio

```java
@UseCase
class CreateAnnouncementService implements CreateAnnouncementUseCase {
    Announcement create(CreateAnnouncementCommand command) {
        // 1. resolver el docente autenticado con CurrentPersonService
        // 2. sectionInstructorAccess.requireInstructorOf(section, person)
        // 3. persistir con audienceLabel = "Toda la comisión"
        // 4. publicar AnnouncementPublishedEvent con los alumnos inscriptos
    }
}
```

Los otros cuatro: `UpdateAnnouncementService` (publica `AnnouncementUpdatedEvent`),
`DeleteAnnouncementService` (borra las notificaciones no leídas asociadas),
`ListSectionAnnouncementsService`, `ListMyAnnouncementsService`.

### Colaborador `SectionInstructorAccess`

```java
void requireInstructorOf(Long sectionId, SectionType type, Person person);
```

Consulta `SubjectSectionInstructorRepository` o `CourseSubjectSectionInstructorRepository`
según el tipo. Las dos tablas ya existen en `academicstructure/repository/`.

### Cómo se resuelven los destinatarios del evento

`NotificationRecipient.resolve(PersonRepository)` **solo recibe un `PersonRepository`**, así
que no puede resolver «los inscriptos a esta comisión» por sí mismo. Decisión: el use case
resuelve la lista de alumnos y arma `PersonRecipient` por cada uno, en vez de extender la
interfaz del dispatcher. Es menos elegante pero no toca infraestructura compartida que hoy
usan cinco features.

### El mensaje de la notificación es un puntero

Decisión 5: la campanita **no** recibe una copia del aviso.

```
message          = "Nuevo aviso en Análisis Matemático I"
relatedEntityType = "Announcement"
relatedEntityId   = <id del aviso>
```

El cuerpo del aviso **no** viaja en la notificación. Campanita = bandeja de eventos
personales; Novedades = tablón del grupo.

## Repositorios

```java
public interface AnnouncementRepository extends JpaRepository<Announcement, Long> {
    List<Announcement> findBySubjectSectionIdOrderByCreatedAtDesc(Long sectionId);
    List<Announcement> findByCourseSubjectSectionIdOrderByCreatedAtDesc(Long sectionId);
}
```

El feed del alumno necesita una `@Query` propia que una sus inscripciones activas de los
dos tipos y filtre `expiresAt IS NULL OR expiresAt >= CURRENT_DATE`.

## Excepciones

- `AnnouncementNotFoundException` → 404
- `NotSectionInstructorException` → 403
- `InvalidAnnouncementTargetException` → 400 (ni comisión de carrera ni curso, o las dos)

Todas registradas en `GlobalExceptionHandler`, agrupadas por status. **Sin body**, solo
status.

## Endpoints y autorización

```
POST   /subject-sections/{id}/announcements     DOCENTE, instructor de esa comisión
POST   /course-sections/{id}/announcements      DOCENTE, instructor de esa comisión
GET    /subject-sections/{id}/announcements     DOCENTE, instructor de esa comisión
GET    /course-sections/{id}/announcements      DOCENTE, instructor de esa comisión
PUT    /announcements/{id}                      DOCENTE, instructor de la comisión del aviso
DELETE /announcements/{id}                      DOCENTE, instructor de la comisión del aviso
GET    /me/announcements                        ALUMNO autenticado
```

Dos endpoints de alta y no uno con un discriminador en el body: el tipo de comisión define
qué tabla de instructores valida el permiso, y tenerlo en la URL lo hace explícito. Mismo
criterio que ya usa `useDocenteAsistencia.js` en el frontend con
`course-sections` / `program-sections`.

## Migración

`V{N}__announcement.sql` — mirar `origin/develop`, `origin/master` y PRs abiertos antes de
numerar. Hay otra sesión con una migración tomada.

```sql
create table announcement (
    id                 bigserial primary key,
    version            bigint,
    subject_section_id bigint references subject_section (id),
    course_section_id  bigint references course_subject_section (id),
    created_by_id      bigint not null references person (id),
    title              varchar(100) not null,
    body               varchar(1000) not null,
    category           varchar(32) not null,
    urgent             boolean not null default false,
    expires_at         date,
    audience_label     varchar(200) not null,
    created_at         timestamp not null,
    updated_at         timestamp,
    constraint ck_announcement_one_target check (
        (subject_section_id is not null and course_section_id is null)
     or (subject_section_id is null and course_section_id is not null)
    )
);

create index ix_announcement_subject_section on announcement (subject_section_id, created_at desc);
create index ix_announcement_course_section  on announcement (course_section_id, created_at desc);
```

Los índices llevan `created_at desc` porque **todas** las consultas ordenan por fecha
descendente; sin eso, cada feed ordena en memoria.

## Observabilidad

- `INFO` al publicar: id del aviso, id y tipo de comisión, cantidad de destinatarios.
  Es la línea que responde «¿se mandó y a cuántos?» sin entrar a la base.
- `WARN` cuando se elimina un aviso que ya tenía notificaciones leídas — no es un error,
  pero es el caso que después genera el reclamo «me llegó algo y ya no está».
- El resto usa el manejo de error estándar; no hace falta nada más.

## Tests

Según la regla «Qué capa cubre qué» de `docs/context/testing.md`: la regla de negocio
va en el `*ServiceTest`, el contrato HTTP va en Karate, y **no se escribe un test de
controller con MockMvc** para estos endpoints — nada de lo de acá necesita concurrencia,
reloj ni manipular el entorno desde Java.

`*ServiceTest` (integración con Postgres real):
- `CreateAnnouncementService` lanza `NotSectionInstructorException` si el docente no dicta.
- El evento publicado lleva un `PersonRecipient` por alumno inscripto, y ninguno de más.
- `DeleteAnnouncementService` borra las notificaciones no leídas asociadas.
- La entidad rechaza tener las dos comisiones o ninguna.

Karate (`karate/avisos/*.feature`) — contrato HTTP:
- Alta + lectura del feed del alumno, en los dos tipos de comisión.
- 403 del docente que no dicta.
- Un aviso vencido no aparece en `GET /me/announcements`.
- Un alumno sin inscripciones recibe `[]`.
- Editar re-notifica; eliminar limpia los punteros.

## Alcance explícito

**Entra**: entidad, categorías, urgencia, caducidad, CRUD, el evento puntero, el feed del
alumno, los dos tipos de comisión.

**No entra**: segmentación (5.2), envío programado (5.3), nada de frontend (5.4-5.6),
acuse de lectura, y adjuntos en el aviso.

## Verificación

- `./mvnw test` y la suite de Karate en verde, con el conteo real reportado.
- Crear un aviso en una materia de carrera y en un curso suelto, con un usuario `.demo`
  de cada rol (ver [[Usuarios de prueba]]).
- Verificar en la base que la notificación generada **no** contiene el cuerpo del aviso.
