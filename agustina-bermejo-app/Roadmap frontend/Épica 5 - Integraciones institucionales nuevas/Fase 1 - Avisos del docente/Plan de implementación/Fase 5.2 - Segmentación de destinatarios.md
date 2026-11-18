---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 5.2
estado: diseñado, no implementado
---

# Fase 5.2 — Segmentación de destinatarios

## Depende de

[[Fase 5.1 - Núcleo de avisos]] — la entidad `Announcement` y el evento puntero tienen que
existir. Esta fase reemplaza el `audienceLabel` fijo `"Toda la comisión"` por uno calculado.

**Queda sin resolver al terminar**: el segmento se resuelve **al publicar**, porque en esta
fase publicar y enviar siguen siendo el mismo instante. [[Fase 5.3 - Envío programado]]
separa los dos momentos y mueve la resolución al envío.

## Flujos de usuario (spec funcional)

### El Docente elige a quiénes les llega

1. Al abrir el formulario, **Destinatarios** ya está en «Toda la comisión» con su conteo.
2. Si quiere acotar, elige otro segmento del selector, agrupado por dimensión.
3. Si el segmento lo pide, elige las instancias (qué parciales, qué TPs, qué llamado) y si
   aplica a **alguno** o a **todos**.
4. Ve el conteo actualizarse en vivo, con los primeros tres destinatarios por nombre.
5. Si duda, toca «investigar quiénes son» y ve la lista completa **con los datos que los
   metieron en el segmento**.

### Por qué la lista de nombres no es opcional

El segmento corre sobre notas que el docente **puede no haber terminado de cargar**. Si le
faltan cuatro correcciones del segundo parcial, «desaprobaron el segundo parcial» los
excluye en silencio: el segmento está correcto y equivocado a la vez. Lo único que revela
eso es ver los datos, por eso la tabla de investigación muestra la nota de cada instancia
y marca las que faltan.

### Criterios de aceptación

- **Dado** un segmento sin instancias elegidas, **cuando** el docente mira el conteo,
  **entonces** dice que tiene que elegir al menos una y Publicar está deshabilitado.
- **Dado** un segmento que no alcanza a nadie, **cuando** el docente intenta publicar,
  **entonces** no puede, y el mensaje explica que ningún alumno cumple.
- **Dado** «desaprobaron **alguno** de: 1° y 2° parcial», **entonces** entra quien
  desaprobó cualquiera de los dos.
- **Dado** «desaprobaron **todos** de: 1° y 2° parcial», **entonces** entra solo quien
  desaprobó los dos.
- **Dado** un alumno **sin nota cargada** en el 2° parcial, **cuando** el segmento es
  «desaprobaron el 2° parcial», **entonces** **no** entra, y la tabla de investigación
  muestra su casillero vacío con la advertencia.
- **Dado** el segmento «tienen que rendir el final», **entonces** incluye exactamente a
  los `EnrollmentStatus.REGULAR` y **no** a los `APPROVED` con `FINAL_EXAM`, que ya
  aprobaron.
- **Dado** un curso suelto sin `EvaluationScheme`, **cuando** se piden los segmentos,
  **entonces** solo se ofrece «Toda la comisión» (y asistencia si hay registros).
- **Dado** un aviso publicado a un subconjunto, **cuando** se lo consulta un año después,
  **entonces** su etiqueta se sigue leyendo bien aunque el esquema haya cambiado.

## Patrón de diseño usado

**Specification** (Evans, DDD táctico) — cada segmento es un predicado sobre un alumno de
la comisión, y los predicados se componen con un cuantificador. Es literalmente el caso de
uso del patrón: encapsular una regla de negocio consultable, reutilizable y testeable sin
levantar un controller. La alternativa —un `if/else` gigante en un service— haría
imposible testear un segmento aislado.

**Strategy** para las dimensiones: `AudienceResolver` es la interfaz, y hay una
implementación por dimensión (estado de cursada, parciales, TPs, final, asistencia). El
use case elige la implementación por la `key` del segmento, sin conocer ninguna. Agregar
una dimensión nueva es agregar una clase, no tocar un `switch`.

**Value Object** para `AudienceSpec` — inmutable, sin identidad propia, embebido en el
aviso. Es la especificación *serializada* de lo que el docente eligió, y tiene que
sobrevivir tal cual para poder auditar después a quién se le mandó y por qué.

> **Nota deliberada**: el cuantificador `alguno`/`todos` **no** es un patrón Composite ni
> un árbol de expresiones. Se evaluó y se descartó: la v1 tiene **un solo predicado por
> aviso**, así que un Composite sería infraestructura para un caso que no existe. Si algún
> día hay que cruzar predicados («desaprobó un parcial **y** tiene 5 inasistencias»),
> *ahí* entra Composite, y este documento es el lugar donde consta que se pensó.

## Entidades y value objects

### `AudienceSpec` (embebido en `Announcement`)

```java
@Embeddable
public class AudienceSpec {
    @Enumerated(EnumType.STRING)
    @Column(name = "audience_key", nullable = false)
    private AudienceSegmentKey key;

    @Column(name = "audience_instances")
    private String instances;      // "1,2" — índices de parcial/TP/llamado

    @Enumerated(EnumType.STRING)
    @Column(name = "audience_quantifier")
    private AudienceQuantifier quantifier;   // ANY | ALL

    @Column(name = "audience_threshold")
    private Integer threshold;     // solo para inasistencias
}
```

`instances` se guarda como texto separado por comas y no como tabla hija a propósito: es
un dato de configuración inmutable de un aviso, nunca se consulta por él, y una tabla
hija agregaría un join a cada lectura del feed sin ganar nada.

```java
public enum AudienceSegmentKey {
    ALL,
    MUST_TAKE_FINAL, PROMOTED, PASSED, FAILED_COURSE,
    EXAM_FAILED, EXAM_PASSED, EXAM_MISSING,
    TP_FAILED, TP_MISSING, TP_PASSED,
    FINAL_PASSED, FINAL_FAILED,
    ABSENCES
}

public enum AudienceQuantifier { ANY, ALL }
```

### `AnnouncementRecipient` — la lista congelada

```java
@Entity
@Table(name = "announcement_recipient",
       uniqueConstraints = @UniqueConstraint(columnNames = {"announcement_id", "student_id"}))
public class AnnouncementRecipient {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "announcement_id", nullable = false)
    private Announcement announcement;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "student_id", nullable = false)
    private Student student;
}
```

Guarda el **`Student`**, no el legajo (decisión: el legajo es una convención
administrativa que puede cambiar y hoy tiene dos fuentes distintas en el código; el id
interno es inmutable).

El feed del alumno pasa a leerse por esta tabla, no por «los inscriptos a la comisión» —
esa es la diferencia funcional clave de esta fase.

## Servicios de dominio

```java
public interface AudienceResolver {
    boolean supports(AudienceSegmentKey key);
    List<Student> resolve(SectionRef section, AudienceSpec spec);
    String label(AudienceSpec spec, EvaluationScheme scheme);
}
```

Implementaciones, una por dimensión:

| Clase | Cubre | Se calcula con |
|---|---|---|
| `AllStudentsResolver` | `ALL` | inscripciones activas |
| `CourseworkStatusResolver` | `MUST_TAKE_FINAL`, `PROMOTED`, `PASSED`, `FAILED_COURSE` | `EnrollmentStatus` + `FinalGradeType` |
| `ExamGradeResolver` | `EXAM_*` | `GradeItem type=EXAM` + `sequenceNumber` vs `minApprovalGrade` |
| `TpGradeResolver` | `TP_*` | `GradeItem type=TP`; `score = null` es «no entregado» |
| `FinalGradeResolver` | `FINAL_*` | `GradeItem type=FINAL` + `sequenceNumber` (llamado) |
| `AttendanceResolver` | `ABSENCES` | `Attendance` con `status = ABSENT` |

`MUST_TAKE_FINAL` es **`status = REGULAR` y nada más**. Verificado:
`GradeItemService.java:263` devuelve `APPROVED + FINAL_EXAM` para quien ya rindió y
aprobó, y `ExamBoardRegistrationService.java:58` exige `REGULAR` para anotarse a una mesa.
Incluir a los `APPROVED/FINAL_EXAM` sería mandarle «acordate de rendir» a gente que ya
aprobó.

```java
@UseCase
class ListAudienceSegmentsService implements ListAudienceSegmentsUseCase {
    // devuelve las keys disponibles con su label y su conteo, en UN request
}

@UseCase
class PreviewAudienceService implements PreviewAudienceUseCase {
    // resuelve una spec concreta y devuelve conteo + alumnos con sus datos
}
```

### Cuántas instancias se ofrecen

La cantidad de parciales y TPs sale del **`EvaluationScheme` de esa comisión**
(`examCountExpected` / `tpCountExpected`, enteros libres), no de una constante. La de
llamados a final sale de `SectionEvaluationConfig`, que tiene columnas fijas para 2.

⚠️ Inconsistencia preexistente, no la introduce esta fase: `EvaluationScheme` permite N
parciales pero `SectionEvaluationConfig` solo guarda fecha para 4, 3 TPs y 2 llamados.
Para segmentar alcanza con la cantidad y las notas, así que **no bloquea**, pero está
registrada en [[Deuda técnica y gaps de QA]].

### Un curso suelto no tiene esquema

`CourseSubjectSection` puede no tener `EvaluationScheme`. En ese caso
`ListAudienceSegmentsService` devuelve solo `ALL` (más `ABSENCES` si hay asistencia
registrada), y el frontend renderiza Destinatarios como texto de solo lectura en vez de un
selector — no se muestra un control de una sola opción.

## Repositorios / excepciones

- `AnnouncementRecipientRepository` — `deleteByAnnouncementId`, `findByAnnouncementId`.
- Consultas nuevas en `GradeItemRepository` y `AttendanceRepository` por comisión, para no
  traer el padrón entero y filtrar en memoria.
- `UnknownAudienceSegmentException` → 400
- `EmptyAudienceException` → 422, cuando se intenta publicar a cero destinatarios.
- `SegmentNotAvailableForSectionException` → 400, cuando se pide un segmento por notas en
  una comisión sin esquema de evaluación.

## Endpoints

```
GET  /subject-sections/{id}/audience-segments   → [{ key, label, count }]
GET  /course-sections/{id}/audience-segments    → idem
POST /subject-sections/{id}/audience-preview    AudienceSpec → { count, students:[...] }
POST /course-sections/{id}/audience-preview     idem
```

El preview es `POST` y no `GET` porque la spec es un objeto compuesto; meterlo en query
params sería frágil y además dejaría datos de desempeño de alumnos en la URL, que es
justo lo que las reglas de privacidad del proyecto piden evitar.

Los conteos de todos los segmentos vienen en **un solo request**, no uno por segmento: el
formulario los muestra todos juntos en el selector.

## Migración

```sql
alter table announcement add column audience_key varchar(32) not null default 'ALL';
alter table announcement add column audience_instances varchar(64);
alter table announcement add column audience_quantifier varchar(8);
alter table announcement add column audience_threshold integer;
alter table announcement alter column audience_key drop default;

create table announcement_recipient (
    id              bigserial primary key,
    announcement_id bigint not null references announcement (id) on delete cascade,
    student_id      bigint not null references student (id),
    constraint uk_announcement_recipient unique (announcement_id, student_id)
);

create index ix_announcement_recipient_student on announcement_recipient (student_id);
```

El `default 'ALL'` se pone y se saca en la misma migración: existe solo para que las filas
que creó la Fase 5.1 queden coherentes, no como default permanente.

`on delete cascade` en `announcement_id` porque los destinatarios no tienen vida propia.
El índice por `student_id` es el que sostiene el feed del alumno.

## Observabilidad

- `INFO` al publicar con segmento: la key, las instancias, el cuantificador y el conteo
  resuelto. Es lo que permite reconstruir «¿por qué le llegó a esta persona?» sin
  recalcular nada.
- `WARN` cuando un segmento por notas se pide sobre una comisión con instancias sin
  corregir, con cuántas faltan. Es el caso que produce segmentos silenciosamente
  incompletos.

## Tests

Regla de capas en `docs/context/testing.md`. Sin tests de controller con MockMvc.

`*ServiceTest`, uno por resolver, con un padrón armado a mano:
- `MUST_TAKE_FINAL` incluye `REGULAR` y **excluye** `APPROVED + FINAL_EXAM`.
- `EXAM_FAILED` con `ANY` sobre {1,2} vs con `ALL` sobre {1,2} dan conjuntos distintos.
- Un alumno con la nota en `null` **no** entra en `EXAM_FAILED` ni en `EXAM_PASSED`.
- `TP_MISSING` distingue «no entregó» (`score = null`) de «entregó y desaprobó».
- `FINAL_PASSED` por llamado distingue el 1° del 2°.
- `ABSENCES` con umbral 5 no incluye al que tiene 4.
- Una comisión sin `EvaluationScheme` solo ofrece `ALL`.

Karate — contrato HTTP:
- El preview devuelve los mismos alumnos que después reciben el aviso.
- Publicar a un segmento vacío da 422.
- La etiqueta denormalizada no cambia si después se modifica el `EvaluationScheme`.

## Alcance explícito

**Entra**: los 14 segmentos, el cuantificador, la lista congelada, los conteos, el preview
con datos, la etiqueta denormalizada.

**No entra**: cruzar predicados distintos; segmentos guardados y reutilizables (con
presets no hacen falta: «los que deben final» ya es una opción con nombre); enviar a
alumnos de otra comisión.

## Verificación

- Suite unitaria de resolvers en verde, con el conteo real de tests.
- Probar a mano contra una comisión con notas parciales cargadas y confirmar que la tabla
  de investigación marca las que faltan.
- Confirmar que publicar dos veces el mismo segmento con notas cambiadas en el medio
  produce **dos listas de destinatarios distintas**, cada una congelada.
