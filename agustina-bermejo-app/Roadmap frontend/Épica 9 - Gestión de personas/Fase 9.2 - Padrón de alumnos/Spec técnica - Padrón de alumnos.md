---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: lista para implementar
épica: "[[Épica 9 - Gestión de personas]]"
spec funcional: "[[Spec funcional - Padrón de alumnos]]"
---

# Spec técnica — Padrón de alumnos

## Contexto verificado

Confirmado leyendo el código real antes de diseñar:

| Artefacto | Archivo | Observación |
|---|---|---|
| `StudentController` | `identity/controller/StudentController.java` | `GET /students` acepta `?status=` y `?onboardingStatus=`; `GET /students/{id}` devuelve `StudentResponse` |
| `StudentResponse` | `identity/dto/StudentResponse.java` | Record con id, personId, nombre, apellido, dni, username, email, onboardingStatus, status — **sin** sex, nationality, phoneNumber, address |
| `Person` | `identity/entity/Person.java` | Tiene: name, lastname, sex (VARCHAR), email, dni, nationality, address (OneToOne→Address), phoneNumber — `phoneNumber` **ya existe**, no requiere migración |
| `Address` | `entity/Address.java` | street, number, floor, city, state, postalCode, country |
| `Student` | `identity/entity/Student.java` | Tiene: withdrawalReason, withdrawalDetail, onboardingStatus, programEnrollments, courseEnrollments |
| `StudentSpecifications` | `repository/StudentSpecifications.java` | Solo `withPersonStatus(StatusType)` y `withOnboardingStatus(StudentOnboardingStatus)` — **no existe** búsqueda por texto |
| `ListStudentsCommand` | `identity/usecase/student/ListStudentsCommand.java` | Solo recibe `StatusType` y `StudentOnboardingStatus` — sin campo `search` |
| `StudentDocument` | `entity/StudentDocument.java` | student (ManyToOne), type (DocumentType enum), filePath, uploadedAt |
| `DocumentType` | `entity/DocumentType.java` | `DNI_FRENTE`, `DNI_DORSO`, `ANALITICO_SECUNDARIO` |
| `GET /prospects/{id}/documents` | `controller/ProspectController.java` | Devuelve `List<StudentDocumentResponse>` (id, type, uploadedAt) — filtra por student.id |

## Decisiones tomadas

1. **Nueva DTO `StudentRecordResponse`**: La DTO `StudentResponse` es apropiada para el listado (mínima). Para el legajo se crea `StudentRecordResponse` que añade todos los campos de Person y la dirección. La razón es no inflar el listado con datos que solo se usan en el detalle, y seguir el patrón ya establecido en el proyecto de DTOs específicas por caso de uso.

2. **`withSearch(String q)` en `StudentSpecifications`**: La búsqueda por nombre/apellido/DNI no existe. Se agrega como Specification adicional que usa LIKE case-insensitive sobre `person.name`, `person.lastname` y `person.dni`. El valor es opcional — si `q` es null o vacío, el predicate no se aplica (retorna `cb.conjunction()`). Patrón Specification (DDD táctico) ya establecido en el proyecto.

3. **`ListStudentsCommand` recibe `search` opcional**: Se agrega el campo `String search` (nullable) al Command. El controlador lo toma del `?search=` query param. `ListStudentsService` lo pasa a la Specification si no es blank.

4. **Documentos del alumno vía `GET /students/{id}/documents`**: Actualmente los documentos están en `ProspectController` como `GET /prospects/{id}/documents`. Se agrega el mismo endpoint en `StudentController` para que el legajo los pueda pedir por student ID, evitando que el frontend acople al concepto "prospect" cuando ya está en el legajo del alumno confirmado. Internamente usa el mismo `StudentDocumentRepository`.

5. **Preview de archivo fuera de scope**: `StudentDocument.filePath` almacena la ruta pero no se expone en `StudentDocumentResponse`. En esta fase se muestra solo metadata. El preview requiere una decisión de storage (local/S3) que es de otra fase.

6. **Ordenamiento por defecto**: La query ordena por `person.lastname ASC, person.name ASC`. No se agrega ordenamiento configurable por el usuario en esta fase.

## Patrones de implementación

- **Specification (DDD táctico)**: `StudentSpecifications` ya usa este patrón. Se extiende con `withSearch()` — una Specification es un predicado booleano reusable que se compone con `and()`. La razón de usar este patrón aquí es que el filtrado multi-criterio opcional se vuelve intratables con `if` anidados, y el repositorio ya acepta `Specification<Student>` via `JpaSpecificationExecutor`.
- **Command object**: `ListStudentsCommand` encapsula todos los parámetros del caso de uso de listado. Se extiende con `search` en vez de agregar parámetros al método — mantiene la interfaz `ListStudentsUseCase` estable frente a cambios futuros.

## Diseño técnico

### Backend

#### 1. `ListStudentsCommand` — agregar campo `search`

```java
public record ListStudentsCommand(
    StatusType status,
    StudentOnboardingStatus onboardingStatus,
    String search
) {}
```

El controlador construye el comando con el `?search=` query param (nullable).

#### 2. `StudentSpecifications.withSearch(String q)` — nuevo método

```java
public static Specification<Student> withSearch(String q) {
    return (root, query, cb) -> {
        if (q == null || q.isBlank()) return cb.conjunction();
        var person = root.join("person", JoinType.INNER);
        var pattern = "%" + q.toLowerCase() + "%";
        return cb.or(
            cb.like(cb.lower(person.get("name")), pattern),
            cb.like(cb.lower(person.get("lastname")), pattern),
            cb.like(cb.lower(person.get("dni")), pattern)
        );
    };
}
```

#### 3. `ListStudentsService` — aplicar `withSearch` si viene el campo

```java
@Override
public List<Student> list(ListStudentsCommand command) {
    var spec = Specification.where(withOnboardingStatus(command.onboardingStatus()))
        .and(withPersonStatus(command.status()))
        .and(withSearch(command.search()));
    return studentRepository.findAll(spec, Sort.by("person.lastname", "person.name"));
}
```

#### 4. `StudentController.getStudents()` — aceptar `?search=`

```java
@GetMapping
public List<StudentResponse> getStudents(
    @RequestParam(required = false) StatusType status,
    @RequestParam(required = false) StudentOnboardingStatus onboardingStatus,
    @RequestParam(required = false) String search
) {
    var command = new ListStudentsCommand(status, onboardingStatus, search);
    return listStudentsUseCase.list(command).stream()
        .map(StudentResponse::from)
        .toList();
}
```

#### 5. `StudentRecordResponse` — nueva DTO para el legajo

```java
public record StudentRecordResponse(
    Long id,
    Long personId,
    String nombre,
    String apellido,
    String dni,
    String username,
    String email,
    String sexo,
    String nacionalidad,
    String telefono,
    StudentOnboardingStatus onboardingStatus,
    String status,
    AddressResponse domicilio,
    String motivoBaja,
    String detalleBaja
) {
    public static StudentRecordResponse from(Student student) {
        var p = student.getPerson();
        return new StudentRecordResponse(
            student.getId(), p.getId(),
            p.getName(), p.getLastname(), p.getDni(), p.getUsername(), p.getEmail(),
            p.getSex(), p.getNationality(), p.getPhoneNumber(),
            student.getOnboardingStatus(),
            p.getStatus() == null ? null : p.getStatus().name(),
            p.getAddress() == null ? null : AddressResponse.from(p.getAddress()),
            student.getWithdrawalReason() == null ? null : student.getWithdrawalReason().name(),
            student.getWithdrawalDetail()
        );
    }
}
```

#### 6. `AddressResponse` — nueva DTO (si no existe)

```java
public record AddressResponse(
    String calle,
    String numero,
    String piso,
    String ciudad,
    String provincia,
    String codigoPostal,
    String pais
) {
    public static AddressResponse from(Address a) {
        return new AddressResponse(
            a.getStreet(), a.getNumber(), a.getFloor(),
            a.getCity(), a.getState(), a.getPostalCode(), a.getCountry()
        );
    }
}
```

#### 7. `StudentController.getRecord()` — usar `StudentRecordResponse`

```java
@GetMapping("/{id}")
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public StudentRecordResponse getRecord(@PathVariable Long id) {
    return StudentRecordResponse.from(getStudentRecordUseCase.getRecord(id));
}
```

#### 8. `GET /students/{id}/documents` — nuevo endpoint en `StudentController`

Inyectar `StudentDocumentRepository` (o crear un nuevo `GetStudentDocumentsUseCase`) y agregar:

```java
@GetMapping("/{id}/documents")
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public List<StudentDocumentResponse> getDocuments(@PathVariable Long id) {
    if (!studentRepository.existsById(id)) throw new StudentNotFoundException(id);
    return studentDocumentRepository.findByStudentId(id).stream()
        .map(StudentDocumentResponse::from)
        .toList();
}
```

Nota: `StudentDocumentResponse` ya existe en `dto/StudentDocumentResponse.java`. Si no existe `findByStudentId` en `StudentDocumentRepository`, agregar la query method.

### Frontend

Estructura en `src/features/gestion-personas/`:

```
pages/
  PadronAlumnos.jsx       — listado con tabs + búsqueda
  LegajoAlumno.jsx        — legajo con tabs
  tabs/
    DatosPersonalesTab.jsx
    AcademicoTab.jsx       — placeholder
    EvaluacionTab.jsx      — placeholder
    FinancieroTab.jsx      — placeholder
hooks/
  useAlumnos.js           — TanStack Query: lista + filtros
  useLegajoAlumno.js      — TanStack Query: record + documentos
```

**Queries TanStack Query:**

```js
// useAlumnos.js
export const useAlumnos = ({ status, onboardingStatus, search }) =>
  useQuery({
    queryKey: ['alumnos', { status, onboardingStatus, search }],
    queryFn: () => api.get('/students', { params: { status, onboardingStatus, search } }),
    staleTime: 30_000,
  });

// useLegajoAlumno.js
export const useLegajoAlumno = (studentId) =>
  useQuery({
    queryKey: ['alumno', studentId],
    queryFn: () => api.get(`/students/${studentId}`),
  });

export const useDocumentosAlumno = (studentId) =>
  useQuery({
    queryKey: ['alumno-documentos', studentId],
    queryFn: () => api.get(`/students/${studentId}/documents`),
  });
```

**Debounce de búsqueda**: usar `useDebounce(searchTerm, 300)` antes de pasarlo al query key.

**Tabs del listado**: estado local en `PadronAlumnos.jsx` que mapea tab seleccionado → `{ status, onboardingStatus }` para el query.

**Roles y permisos**: el frontend obtiene el rol del contexto de autenticación. Si el rol es DIRECTOR, no renderiza ningún botón de acción en el legajo.

## Observabilidad

Sin logs adicionales específicos más allá del logging estándar de Spring Security y los errores del framework. Si un student no existe, `StudentNotFoundException` ya está implementada y genera un 404 con el body estándar de error.

## Tests

### Integración (backend)

1. `GET /students` — sin parámetros: devuelve alumnos con `onboardingStatus=CONFIRMADO`.
2. `GET /students?status=ACTIVE&onboardingStatus=CONFIRMADO` — devuelve solo activos confirmados.
3. `GET /students?onboardingStatus=PROSPECTO` — devuelve solo prospectos.
4. `GET /students?status=INACTIVE` — devuelve solo dados de baja.
5. `GET /students?search=garcia` — devuelve alumnos cuyo nombre, apellido o DNI contienen "garcia" (case-insensitive).
6. `GET /students?search=12345678` — devuelve alumno con ese DNI.
7. `GET /students?onboardingStatus=CONFIRMADO&search=perez` — combina filtros.
8. `GET /students/{id}` — devuelve `StudentRecordResponse` con domicilio y datos extendidos.
9. `GET /students/{id}` con id inexistente — 404.
10. `GET /students/{id}/documents` — devuelve lista de documentos del alumno.
11. `GET /students/{id}/documents` con alumno sin documentos — devuelve lista vacía.
12. `GET /students/{id}` como DIRECTOR — 200 (puede leer).
13. `GET /students/{id}` como ALUMNO — 403 (no tiene acceso).

### Frontend (smoke)

- `PadronAlumnos` renderiza con tab Activos por defecto y llama a la query correcta.
- Cambiar tab actualiza los parámetros del query.
- Escribir en el buscador (debounce) actualiza el `search` del query.
- `LegajoAlumno` renderiza el nombre del alumno y el tab de datos personales.
- Si `status=INACTIVE`, el legajo muestra el motivo de baja.

## Alcance explícito

**Incluido en esta fase:**
- Listado de alumnos con tabs Activos/Prospectos/Bajas
- Búsqueda por nombre o DNI
- Legajo: tab Datos personales (campos extendidos de Person + Address + datos de baja)
- Legajo: tab Documentos (metadata, sin preview de archivo)
- Legajo: tabs Académico/Evaluación/Financiero como placeholders visuales

**Excluido:**
- Baja de alumno y reset de contraseña (Fase 9.4)
- Paginación del listado
- Preview de archivos (decision de storage pendiente)
- Edición de datos del alumno desde el legajo

## Verificación

- [ ] `GET /students?search=<texto>` filtra correctamente por nombre, apellido y DNI (case-insensitive)
- [ ] `GET /students?search=<texto>&onboardingStatus=CONFIRMADO` combina ambos filtros
- [ ] `GET /students/{id}` devuelve `StudentRecordResponse` (comprobado con JSONPath: `$.sexo`, `$.domicilio.calle`)
- [ ] `GET /students/{id}` para un alumno dado de baja incluye `motivoBaja` y `detalleBaja`
- [ ] `GET /students/{id}/documents` devuelve la lista de documentos del alumno
- [ ] `GET /students/{id}/documents` para alumno sin documentos devuelve `[]`
- [ ] `GET /students/{id}` como DIRECTOR retorna 200
- [ ] `GET /students/{id}` como rol ALUMNO retorna 403
- [ ] Frontend: al escribir en el buscador, la query se dispara después de 300ms (no inmediatamente)
- [ ] Frontend: cambiar de tab Activos → Prospectos actualiza la lista sin recargar la página
- [ ] Frontend: en el legajo de un alumno con baja, se muestra el motivo de baja
- [ ] Frontend: el DIRECTOR no ve botones de acción en el legajo
