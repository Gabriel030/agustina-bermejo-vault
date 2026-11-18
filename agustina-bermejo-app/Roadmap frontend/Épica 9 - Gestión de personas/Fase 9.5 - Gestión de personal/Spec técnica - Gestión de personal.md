---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: lista para implementar
épica: "[[Épica 9 - Gestión de personas]]"
spec funcional: "[[Spec funcional - Gestión de personal]]"
---

# Spec técnica — Gestión de personal

## Contexto verificado

| Artefacto | Archivo | Observación |
|---|---|---|
| `POST /staff` | `identity/controller/StaffController.java` | ADMINISTRATIVO o DIRECTOR. Body: `CreateStaffRequest` (nombre, apellido, email, dni, domicilio, role). `StaffRoleAssignmentPolicy` enforces which actor can create which role. Envía email de activación de contraseña al crear. |
| `PUT /staff/{id}` | `identity/controller/StaffController.java` | ADMINISTRATIVO o DIRECTOR. Body: `UpdateStaffRequest` (email, telefono, domicilio — todos opcionales). `{id}` es **person_id**, no Instructor.id |
| `StaffRoleAssignmentPolicy` | `identity/service/StaffRoleAssignmentPolicy.java` | ADMINISTRATIVO → crea DOCENTE/PRECEPTOR; DIRECTOR → crea ADMINISTRATIVO. `requireCanAssign()` lanza `RoleNotAssignableByActorException` → 403 |
| `StaffResponse` | `identity/dto/StaffResponse.java` | id (personId), nombre, apellido, dni, username, email, telefono, role — sin status, sin domicilio |
| `PersonRepository.findByRolesName(String)` | `identity/repository/PersonRepository.java` | Devuelve `List<Person>` filtradas por nombre de rol |
| `GET /staff` | — | **No existe** — endpoint nuevo |
| `GET /staff/{id}` | — | **No existe** — endpoint nuevo |
| `POST /staff/{id}/withdraw` | — | **No existe** — endpoint nuevo |
| `POST /staff/{id}/reactivate` | — | **No existe** — endpoint nuevo |
| `POST /staff/{id}/reset-password` | — | **No existe** — endpoint nuevo |
| Alta de Administrativo por Director | `StaffRoleAssignmentPolicy` | **YA existe** — el Épica 9 decía "backend pendiente" pero `StaffRoleAssignmentPolicy` ya mapea DIRECTOR → ADMINISTRATIVO. Solo requiere ajuste de frontend en el select de rol. |

## Decisiones tomadas

1. **Baja de personal = `INACTIVE`, no `DELETED`**: A diferencia de los alumnos (`WithdrawStudentService` usa `DELETED`), el personal se da de baja con `status=INACTIVE`. Esta distinción es intencional: el personal puede reactivarse, los alumnos dados de baja no tienen flujo de reactivación actualmente. El backend lo aplica explícitamente en `WithdrawStaffService`.

2. **`StaffRecordResponse` — nueva DTO para legajo**: `StaffResponse` no tiene status ni domicilio. Para `GET /staff/{id}` se crea una DTO más rica que incluye status, domicilio completo y sex/nationality si los tiene.

3. **`GET /staff` — filtrado por rol y status**: El query usa `PersonRepository.findByRolesName()` (ya existe). Para filtrar por múltiples roles (Docente + Preceptor cuando el actor es ADMINISTRATIVO) se compone la query con predicados. El actor ve solo los roles que puede gestionar — esto se aplica en el service, no solo en el frontend.

4. **`{id}` es person_id en todos los endpoints de staff**: Ya establecido por `StaffController.PUT /staff/{id}` y `StaffResponse`. Consistente para `GET /staff/{id}`, `POST /staff/{id}/withdraw`, `POST /staff/{id}/reactivate`, `POST /staff/{id}/reset-password`.

5. **Reactivar personal = nuevo endpoint `POST /staff/{id}/reactivate`**: Setea `person.status = ACTIVE`. No tiene body — es una acción sin parámetros adicionales.

6. **Filtro por rol en el listado**: La política "el Administrativo no ve otros Administrativos" se aplica en el backend. El service recibe el actor del `SecurityContext` y filtra los resultados en consecuencia. No es solo un filtro de UI.

## Patrones de implementación

- **Use Case pattern** (ya establecido en `identity/`): cada nueva operación tiene su interfaz `XxxStaffUseCase` + implementación `XxxStaffService` anotada `@UseCase`. Reutiliza el patrón ya presente en el package `identity/usecase/staff/`.
- **JPA Specification** (ya en `StudentSpecifications`): para el listado con múltiples filtros opcionales (role + status), usar `PersonSpecifications` con métodos `withRole(String)` y `withStatus(StatusType)`. Reutiliza el patrón del padrón de alumnos.

## Diseño técnico

### Backend — nuevos artefactos

#### 1. `PersonSpecifications` — nuevo (o extender si ya existe)

```java
public class PersonSpecifications {
    public static Specification<Person> withRoleIn(Set<String> roles) {
        return (root, query, cb) -> {
            if (roles == null || roles.isEmpty()) return cb.conjunction();
            var roleJoin = root.join("roles", JoinType.INNER);
            return roleJoin.get("name").in(roles);
        };
    }

    public static Specification<Person> withStatus(StatusType status) {
        return (root, query, cb) ->
            status == null ? cb.conjunction() : cb.equal(root.get("status"), status);
    }
}
```

#### 2. `ListStaffUseCase` + `ListStaffService`

```java
public interface ListStaffUseCase {
    List<Person> list(ListStaffCommand command);
}

public record ListStaffCommand(String roleFilter, StatusType status) {}
```

Service: determina el set de roles visibles para el actor (SecurityContext) y aplica `withRoleIn(visibleRoles)`. Si el actor es ADMINISTRATIVO, `visibleRoles = {DOCENTE, PRECEPTOR}`. Si es DIRECTOR, `visibleRoles = {DOCENTE, PRECEPTOR, ADMINISTRATIVO}`. Si `command.roleFilter` no es null, intersecta con el filtro pedido. Aplica también `withStatus(command.status())`.

#### 3. `GetStaffRecordUseCase` + `GetStaffRecordService`

Busca `Person` por id, verifica que tenga al menos un rol de `STAFF_ROLES`, lanza `PersonNotFoundException` si no existe.

#### 4. `WithdrawStaffUseCase` + `WithdrawStaffService`

```java
public interface WithdrawStaffUseCase {
    void withdraw(Long personId);
}
```

Service: carga `Person`, verifica que tiene rol de staff, aplica `staffRoleAssignmentPolicy.requireCanAssign(currentRole)`, setea `person.status = INACTIVE`.

#### 5. `ReactivateStaffUseCase` + `ReactivateStaffService`

Service: carga `Person`, verifica rol de staff, verifica que `status == INACTIVE`, aplica policy check, setea `person.status = ACTIVE`.

#### 6. `ResetStaffPasswordUseCase` + `ResetStaffPasswordService`

Service: carga `Person` por id, llama `requestPasswordResetUseCase.requestReset(email)`.

#### 7. `StaffRecordResponse` — nueva DTO para legajo

```java
public record StaffRecordResponse(
    Long id, String nombre, String apellido, String dni,
    String username, String email, String telefono,
    String role, String status,
    AddressResponse domicilio
) {
    public static StaffRecordResponse from(Person person, String role) {
        return new StaffRecordResponse(
            person.getId(), person.getName(), person.getLastname(),
            person.getDni(), person.getUsername(), person.getEmail(),
            person.getPhoneNumber(), role,
            person.getStatus() == null ? null : person.getStatus().name(),
            person.getAddress() == null ? null : AddressResponse.from(person.getAddress())
        );
    }
}
```

`AddressResponse` ya se define en Fase 9.2.

#### 8. `StaffController` — nuevos endpoints

```java
@GetMapping
@PreAuthorize("hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public List<StaffResponse> listStaff(
    @RequestParam(required = false) String role,
    @RequestParam(required = false) StatusType status
) {
    return listStaffUseCase.list(new ListStaffCommand(role, status))
        .stream()
        .map(p -> StaffResponse.from(p, staffRoleAssignmentPolicy.resolveStaffRole(p)))
        .toList();
}

@GetMapping("/{id}")
@PreAuthorize("hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public StaffRecordResponse getRecord(@PathVariable Long id) {
    Person person = getStaffRecordUseCase.getRecord(id);
    return StaffRecordResponse.from(person, staffRoleAssignmentPolicy.resolveStaffRole(person));
}

@PostMapping("/{id}/withdraw")
@ResponseStatus(HttpStatus.NO_CONTENT)
@PreAuthorize("hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public void withdraw(@PathVariable Long id) {
    withdrawStaffUseCase.withdraw(id);
}

@PostMapping("/{id}/reactivate")
@ResponseStatus(HttpStatus.NO_CONTENT)
@PreAuthorize("hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public void reactivate(@PathVariable Long id) {
    reactivateStaffUseCase.reactivate(id);
}

@PostMapping("/{id}/reset-password")
@ResponseStatus(HttpStatus.ACCEPTED)
@PreAuthorize("hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public void resetPassword(@PathVariable Long id) {
    resetStaffPasswordUseCase.resetPassword(id);
}
```

### Frontend

Estructura:

```
src/features/gestion-personas/
  pages/
    GestionPersonal.jsx         — listado con tabs + filtro de rol
    LegajoPersonal.jsx          — legajo con datos + placeholder comisiones
  components/
    AltaPersonalModal.jsx       — modal alta con select de rol según actor
    EditarPersonalModal.jsx     — modal edición (email, telefono, domicilio)
    DarDeBajaPersonalModal.jsx  — confirmación de baja
    ReactivarPersonalModal.jsx  — confirmación de reactivación
  hooks/
    usePersonal.js              — TanStack Query: lista + filtros
    useLegajoPersonal.js        — TanStack Query: record individual
    useAccionesPersonal.js      — mutations: alta, editar, baja, reactivar, reset
```

**Filtro de columna Rol**: filtro Excel-style sobre la columna "Rol" (patrón establecido en el proyecto — ver memoria `feedback_filtro_columna_excel`).

**Select de rol en el modal de alta**: determinado por el rol del actor autenticado. Leer el rol desde el contexto de autenticación (`useAuth()` o equivalente) y renderizar las opciones correspondientes.

**`invalidateQueries`** al completar cualquier mutación: `['personal']` (listado) y `['personal', id]` (legajo si corresponde).

## Observabilidad

Log `INFO` en: alta de personal (personId, role), baja (personId, role), reactivación (personId), reset de contraseña (personId).

## Tests

### Integración (backend)

1. `GET /staff` como ADMINISTRATIVO → devuelve solo DOCENTE y PRECEPTOR activos.
2. `GET /staff` como DIRECTOR → devuelve DOCENTE, PRECEPTOR y ADMINISTRATIVO activos.
3. `GET /staff?status=INACTIVE` → devuelve personal dado de baja.
4. `GET /staff?role=DOCENTE` → filtra por rol.
5. `GET /staff/{id}` → devuelve `StaffRecordResponse` con domicilio.
6. `GET /staff/{id}` con id de Person que no es staff → 404 (o 400).
7. `POST /staff/{id}/withdraw` → setea `status=INACTIVE`.
8. `POST /staff/{id}/withdraw` como ADMINISTRATIVO sobre otro Administrativo → 403.
9. `POST /staff/{id}/reactivate` → setea `status=ACTIVE` desde `INACTIVE`.
10. `POST /staff/{id}/reactivate` si ya está ACTIVE → error (400 o 409).
11. `POST /staff/{id}/reset-password` → envía email de reset.
12. Alta de Administrativo como ADMINISTRATIVO → 403.
13. Alta de Administrativo como DIRECTOR → 201.

### Frontend (smoke)

- `GestionPersonal` como ADMINISTRATIVO no muestra Administrativos en la lista.
- Modal de alta como ADMINISTRATIVO tiene solo opciones Docente y Preceptor.
- Modal de alta como DIRECTOR tiene también la opción Administrativo.
- Legajo en estado Baja muestra "Reactivar" en lugar de "Dar de baja".

## Migración

Sin migración nueva — `status=INACTIVE` ya existe en `StatusType` enum y en la columna `person.status`. No se agrega ningún campo nuevo.

## Alcance explícito

**Incluido:**
- `GET /staff` con filtro de rol y status (con política de visibilidad por actor)
- `GET /staff/{id}` — legajo con `StaffRecordResponse`
- `POST /staff/{id}/withdraw` — baja lógica (`INACTIVE`)
- `POST /staff/{id}/reactivate` — reactivación (`ACTIVE`)
- `POST /staff/{id}/reset-password`
- Frontend completo: listado, legajo, 4 modales (alta, edición, baja, reactivación)

**Excluido:**
- Invalidación de sesiones activas al dar de baja (deuda técnica)
- Tab Comisiones del legajo (placeholder — [[Épica 10 - Gestión académica]])
- Cambio de nombre/apellido/DNI/rol
- Alta de Director

## Verificación

- [ ] `GET /staff` como ADMINISTRATIVO no retorna Administrativos
- [ ] `GET /staff` como DIRECTOR retorna Administrativos
- [ ] `GET /staff/{id}` retorna `status` y `domicilio` (comprobado con JSONPath `$.status`, `$.domicilio.calle`)
- [ ] `POST /staff/{id}/withdraw` setea `person.status = INACTIVE` en BD
- [ ] `POST /staff/{id}/withdraw` como ADMINISTRATIVO sobre otro ADMINISTRATIVO → 403
- [ ] `POST /staff/{id}/reactivate` setea `person.status = ACTIVE` en BD
- [ ] Alta de Administrativo como DIRECTOR → 201 (ya funciona per código existente)
- [ ] Alta de Administrativo como ADMINISTRATIVO → 403
- [ ] Frontend: select de rol en modal de alta muestra solo opciones válidas para el actor
- [ ] Frontend: legajo de personal INACTIVE muestra botón "Reactivar" y no "Dar de baja"
- [ ] Frontend: filtro de columna "Rol" (Excel-style) funciona correctamente
