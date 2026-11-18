---
proyecto: agustina-bermejo-app
tipo: spec técnica
épica: 10
fase: 10.7
estado: spec lista para implementar
---

# Fase 10.7 — Co-requisitos en el plan de estudios

## Depende de

[[Fase 10.3 - Frontend, gestión de carreras]] — necesita que el CRUD del plan de estudios y el `PanelCorrelativas` estén implementados. Ambos están mergeados (PR #96 y siguientes de Épica 10).

**Qué queda abierto al terminar esta fase:** la validación en inscripción (que si el alumno se inscribe a una materia con co-requisito también se inscriba a la co-requisito en el mismo período) queda fuera de alcance, igual que ocurre con los pre-requisitos en el estado actual. Se documenta como deuda técnica.

---

## Concepto

Un co-requisito es una materia que **debe cursarse en el mismo período** que otra. Ejemplo: "Laboratorio de Química" es co-requisito de "Química I" — no puede cursarse antes, debe ir simultáneamente.

Distinto de un pre-requisito (condición previa). Presente en Banner, PeopleSoft y Workday como un tipo de vínculo separado. La decisión de implementarlo como entidad nueva (Opción A del borrador) sobre agregar un tercer valor a `RequirementType` (Opción B) está tomada: mantener semánticas separadas es más claro y permite evolucionar independientemente.

---

## Flujos de usuario

### Flujo 1 — Agregar co-requisito (Administrativo/Director)

1. El admin abre el plan de estudios de una carrera y hace clic en "Correlativas" en una fila de materia.
2. El panel lateral (Sheet) muestra dos secciones: "Correlativas" y "Co-requisitos".
3. En la sección "Co-requisitos", el admin hace clic en "+ Agregar co-requisito".
4. Ingresa el ID de la materia del plan que debe cursarse simultáneamente.
5. El sistema guarda el vínculo. La lista se actualiza.

**Camino alternativo — vínculo duplicado:** el servidor responde 409; la UI muestra error inline.

**Nota sobre simetría:** el vínculo NO se crea automáticamente en el sentido inverso. Si el admin quiere que ambas materias se bloqueen mutuamente, agrega el vínculo desde las dos. Es la misma convención que aplica a las correlativas hoy.

### Flujo 2 — Eliminar co-requisito

1. El admin hace clic en el ícono de eliminar junto al co-requisito.
2. El vínculo se elimina. No afecta a alumnos ya inscriptos (es configuración del plan).

### Flujo 3 — Ver co-requisitos (lectura)

- Cualquier usuario autenticado puede consultar `GET /program-subjects/{id}/corequisites`.

---

## Criterios de aceptación

| # | Dado | Cuando | Entonces |
|---|---|---|---|
| 1 | Dos materias del mismo programa | `POST /program-subjects/{id}/corequisites` con `corequisiteProgramSubjectId` válido | 201 + `CorequisiteResponse` con id, código y nombre |
| 2 | El vínculo A→B ya existe | Se intenta crear el mismo vínculo A→B | 409 Conflict |
| 3 | Un co-requisito existe | `DELETE /program-subjects/corequisites/{id}` | 204, vínculo eliminado |
| 4 | Una materia con 2 co-requisitos | `GET /program-subjects/{id}/corequisites` | 200 + lista con 2 elementos |
| 5 | Panel de correlativas abierto | El usuario navega al plan de estudios de una carrera | Ve la sección "Co-requisitos" debajo de la sección "Correlativas" |
| 6 | `id == corequisiteProgramSubjectId` | `POST` | 400 Bad Request |
| 7 | Las materias pertenecen a programas distintos | `POST` | 400 Bad Request |

---

## Patrón de diseño

**Táctico DDD — Entity + Repository**, mismo patrón que `ProgramSubjectPrerequisite`:
- `ProgramSubjectCorequisite` es una entidad de vínculo con identidad propia (necesaria para poder eliminarse por id).
- El servicio valida las invariantes antes de persistir.
- No hay lógica de dominio compleja que justifique un patrón GoF adicional.

---

## Entidades / DTOs / endpoints

### Entidad — `ProgramSubjectCorequisite`

Paquete: `academicstructure/entity/`

```java
@Getter @Setter @Entity
@Table(
    name = "program_subject_corequisite",
    uniqueConstraints = {
        @UniqueConstraint(
            name = "uk_prog_coreq_subject_coreq",
            columnNames = {"program_subject_id", "corequisite_program_subject_id"}
        )
    }
)
@Check(constraints = "program_subject_id <> corequisite_program_subject_id")
public class ProgramSubjectCorequisite {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "program_subject_id", nullable = false)
    @OnDelete(action = OnDeleteAction.CASCADE)
    private ProgramSubject programSubject;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "corequisite_program_subject_id", nullable = false)
    @OnDelete(action = OnDeleteAction.CASCADE)
    private ProgramSubject corequisiteProgramSubject;
}
```

### DTOs

```java
// AddCorequisiteRequest.java
public record AddCorequisiteRequest(@NotNull Long corequisiteProgramSubjectId) {}

// CorequisiteResponse.java
public record CorequisiteResponse(
    Long id,
    Long corequisiteProgramSubjectId,
    String corequisiteSubjectCode,
    String corequisiteSubjectName
) {
    public static CorequisiteResponse from(ProgramSubjectCorequisite c) {
        return new CorequisiteResponse(
            c.getId(),
            c.getCorequisiteProgramSubject().getId(),
            c.getCorequisiteProgramSubject().getSubject().getCode(),
            c.getCorequisiteProgramSubject().getSubject().getName()
        );
    }
}
```

### Endpoints — se agregan a `ProgramSubjectController`

| Método | URL | Auth | Descripción |
|---|---|---|---|
| `POST` | `/program-subjects/{id}/corequisites` | `ADMINISTRATIVO` | Agrega co-requisito |
| `GET` | `/program-subjects/{id}/corequisites` | autenticado | Lista co-requisitos |
| `DELETE` | `/program-subjects/corequisites/{id}` | `ADMINISTRATIVO` | Elimina co-requisito |

---

## Servicio de dominio — `ProgramSubjectCorequisiteService`

No usa el patrón UseCase (mismo pattern que `ProgramSubjectService` — servicio con `@Service` que se inyecta en el controlador existente):

```java
// ProgramSubjectCorequisiteService.java — métodos nuevos en ProgramSubjectService o servicio propio

ProgramSubjectCorequisite addCorequisite(Long programSubjectId, AddCorequisiteRequest request) {
    // 1. Cargar ProgramSubject (programSubjectId) → 404 si no existe
    // 2. Cargar ProgramSubject (corequisiteProgramSubjectId) → 404 si no existe
    // 3. Validar que ambas pertenezcan al mismo programa → 400
    // 4. Validar que programSubjectId != corequisiteProgramSubjectId → 400
    // 5. Validar unicidad → 409
    // 6. new ProgramSubjectCorequisite, setear campos, save
}

List<ProgramSubjectCorequisite> listCorequisites(Long programSubjectId) {
    return corequisiteRepository.findByProgramSubjectId(programSubjectId);
}

void removeCorequisite(Long id) {
    // findById → 404 si no existe; delete
}
```

**Decisión de implementación:** los tres métodos se agregan al `ProgramSubjectService` existente (no se crea un servicio nuevo), igual que como está hoy `addPrerequisite`/`listPrerequisites`/`removePrerequisite`. Justificación: misma cohesión, misma autorización, mismo controller.

---

## Repositorio

Nuevo: `ProgramSubjectCorequisiteRepository`

```java
public interface ProgramSubjectCorequisiteRepository extends JpaRepository<ProgramSubjectCorequisite, Long> {
    List<ProgramSubjectCorequisite> findByProgramSubjectId(Long programSubjectId);
    boolean existsByProgramSubjectIdAndCorequisiteProgramSubjectId(
        Long programSubjectId, Long corequisiteProgramSubjectId);
}
```

---

## Migración — `V68__corequisites.sql`

Confirmar que V68 es el número libre antes de crear:

```bash
git fetch origin
git ls-tree --name-only origin/develop backend/src/main/resources/db/migration/ | sort -V | tail -5
git ls-tree --name-only origin/master  backend/src/main/resources/db/migration/ | sort -V | tail -5
```

```sql
CREATE TABLE program_subject_corequisite (
    id                             BIGSERIAL PRIMARY KEY,
    program_subject_id             BIGINT NOT NULL,
    corequisite_program_subject_id BIGINT NOT NULL,
    CONSTRAINT uk_prog_coreq_subject_coreq
        UNIQUE (program_subject_id, corequisite_program_subject_id),
    CONSTRAINT chk_no_self_coreq
        CHECK (program_subject_id <> corequisite_program_subject_id),
    CONSTRAINT fk_coreq_ps
        FOREIGN KEY (program_subject_id)
        REFERENCES program_subject(id) ON DELETE CASCADE,
    CONSTRAINT fk_coreq_coreq_ps
        FOREIGN KEY (corequisite_program_subject_id)
        REFERENCES program_subject(id) ON DELETE CASCADE
);
```

---

## Frontend — componentes a usar

**Componentes existentes reutilizados** (todos en `frontend/src/`):
- `Sheet, SheetContent, SheetHeader, SheetTitle` — `components/ui/sheet.jsx` (ya en `PanelCorrelativas`)
- `Button` — `components/ui/button.jsx`
- `Skeleton` — `components/Skeleton.jsx`
- `Trash2` — `lucide-react`

**Hooks nuevos** en `features/gestion-academica/hooks/usePrograms.js`:
```js
useCorequisites(programSubjectId)   // GET /program-subjects/{id}/corequisites
useAddCorequisite(programSubjectId)  // POST /program-subjects/{id}/corequisites
useRemoveCorequisite()               // DELETE /program-subjects/corequisites/{id}
```

**Cambio en `PanelCorrelativas.jsx`**: se agrega una segunda sección "Co-requisitos" debajo de la de correlativas, separada por un divider y un sub-encabezado. El formulario de co-requisito solo pide el ID de la materia del plan (sin condición ni nota mínima). Se agrega una línea explicativa: "El vínculo no es simétrico: si querés bloqueo mutuo, agregalo desde la otra materia también."

---

## Observabilidad

No agrega logs adicionales más allá de los de error estándar de Spring. Es CRUD de configuración del plan, no un flujo operativo de alto volumen.

---

## Tests

Nivel: **integración** (`@SpringBootTest` + Testcontainers), análogo a `ProgramSubjectServiceTest`.

| # | Nombre | Descripción |
|---|---|---|
| 1 | `addCorequisite_success` | Dos materias del mismo programa → 201 + `CorequisiteResponse` |
| 2 | `addCorequisite_duplicateLinkThrows409` | Mismo vínculo dos veces → 409 |
| 3 | `addCorequisite_selfLinkThrows400` | `id == corequisiteProgramSubjectId` → 400 |
| 4 | `addCorequisite_differentProgramThrows400` | Materias de programas distintos → 400 |
| 5 | `listCorequisites_returnsAll` | Materia con 2 vínculos → lista de 2 |
| 6 | `removeCorequisite_success` | DELETE por id → 204; lista queda vacía |
| 7 | `removeCorequisite_notFoundThrows404` | DELETE por id inexistente → 404 |

---

## Alcance explícito

**Entra:**
- Entidad `ProgramSubjectCorequisite` + migración `V68`.
- Endpoints CRUD en `ProgramSubjectController` (método POST, GET, DELETE).
- Métodos en `ProgramSubjectService` + `ProgramSubjectCorequisiteRepository`.
- Hooks `useCorequisites`, `useAddCorequisite`, `useRemoveCorequisite` en `usePrograms.js`.
- Sección "Co-requisitos" en `PanelCorrelativas.jsx`.

**Queda afuera:**
- Validación en el flujo de inscripción (deuda técnica, igual que pre-requisitos).
- Creación automática del vínculo simétrico.
- Listar los vínculos inversos ("qué materias me tienen como co-requisito").

---

## Verificación

```bash
cd backend && ./mvnw clean verify
cd frontend && npm run lint && npm run build && npm run test
```

Flujo manual:
1. Detalle de carrera → tab "Plan de estudios" → clic en "Correlativas" en cualquier fila.
2. El panel lateral muestra las secciones "Correlativas" y "Co-requisitos".
3. Agregar un co-requisito con el ID de otra materia del plan → aparece en la lista.
4. Intentar agregar el mismo co-requisito → error inline en la UI.
5. Eliminar el co-requisito → desaparece de la lista.
6. `GET /program-subjects/{id}/corequisites` → responde con la lista correcta.
