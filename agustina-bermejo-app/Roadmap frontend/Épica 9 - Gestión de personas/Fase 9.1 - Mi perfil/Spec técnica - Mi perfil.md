---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: lista para implementar
épica: "[[Épica 9 - Gestión de personas]]"
spec funcional: "[[Spec funcional - Mi perfil]]"
---

# Spec técnica — Mi perfil

## Contexto verificado

- `PersonController` (`identity/controller/PersonController.java:16`) ya expone `GET /me` y `PUT /me`. Los nuevos endpoints de esta fase se agregan en ese mismo controller — un solo `@RequestMapping("/me")`.
- `PersonResponse` (`identity/dto/PersonResponse.java:8`) expone: id, nombre, apellido, email, telefono, dni, campos de dirección y roles. **No expone `sex`** — se agrega en esta fase.
- `UpdateOwnProfileRequest` (`dto/UpdateOwnProfileRequest.java:6`) acepta: email, telefono, dni, y campos de dirección. **No acepta `sexo`** — se agrega en esta fase.
- `Person` (`identity/entity/Person.java:17`) ya tiene el campo `sex` (`VARCHAR`) — no requiere migración para exponerlo.
- `RefreshToken` (`identity/entity/RefreshToken.java:15`) tiene: id, person, tokenHash, expiresAt, revoked, createdAt. **Sin columna de device/userAgent** — la lista de sesiones solo muestra fechas en v1.
- `RefreshTokenRepository` solo tiene `findByTokenHash`. Se agregan métodos para listar/revocar por persona.
- `CurrentPersonService.resolveCurrentPerson()` resuelve la persona desde el JWT — se reutiliza en todos los use cases nuevos.
- `PasswordPolicyValidator` (`identity/service/PasswordPolicyValidator.java`) ya existe — se reutiliza en `ChangeOwnPasswordService`.
- No existe ninguna entidad `NotificationPreference` — se crea en esta fase.
- No existe endpoint `PUT /me/password`, `GET /me/sessions`, `DELETE /me/sessions`, ni `/me/notification-preferences` — todos son nuevos.
- Frontend: no hay ninguna página `MiPerfil`. La estructura de carpetas migró a `features/` desde la Épica 2 — la nueva página va en `src/features/gestion-personas/`.
- TanStack Query está configurado en `App.jsx` (`QueryClientProvider`). Se usa para `GET /me` y `GET /me/notification-preferences`.

## Decisiones tomadas

1. **`PUT /me/password` revoca TODAS las sesiones** (incluyendo la actual), lo que fuerza el re-login. Motivo: es el comportamiento estándar de seguridad — un cambio de contraseña invalida credenciales anteriores en todos los dispositivos. El frontend detecta el 204 y llama a `limpiarSesion()` del AuthContext.

2. **`DELETE /me/sessions` también revoca TODAS las sesiones incluyendo la actual.** Motivo: simplifica la implementación (no necesita identificar el token "actual" dentro del access token JWT) y es el comportamiento más seguro. La UX lo advierte explícitamente antes de confirmar.

3. **Preferencias de notificación: tabla sparse (solo filas para preferencias desactivadas).** Motivo: evita sembrar N×M filas por cada usuario al momento del alta. La lógica de "si no existe fila → está habilitada" es simple y testeable. La respuesta del `GET` siempre materializa los M eventos × N canales, completando con `enabled: true` los pares sin fila.

4. **`sexo` como `VARCHAR` libre en v1.** Motivo: la base de datos ya lo tiene así. Convertirlo a enum ahora requeriría una migración y una decisión de producto (qué opciones). Queda pendiente como pregunta abierta en la spec funcional.

5. **El tema visual (claro/oscuro) se persiste en `localStorage` sin backend.** Motivo: es una preferencia de visualización local, no un dato de negocio. El sistema de temas ya existe en `src/theme/`.

6. **`PersonController` absorbe todos los endpoints de `/me`** en lugar de crear controllers separados. Motivo: la convención del proyecto es un controller por recurso (`/me`), no uno por use case. Los use cases se inyectan como dependencias.

## Patrones de implementación

**Use Case** (patrón existente en `identity/`, ver `docs/context/backend.md`): cada operación nueva es una interfaz `XxxUseCase` + una clase `XxxService implements XxxUseCase` anotada `@UseCase`. Patrón elegido porque cada operación tiene responsabilidades distintas y el proyecto ya lo usa consistentemente.

**Repository** (Spring Data JPA, patrón existente): la nueva entidad `NotificationPreference` sigue el mismo patrón que `RefreshToken` — interfaz `XxxRepository extends JpaRepository`.

**Custom Hook** (frontend): `useMiPerfil.js` encapsula las llamadas TanStack Query (`useQuery` + `useMutation`) para que `MiPerfil.jsx` no tenga fetch directo. Patrón vigente desde la Épica 2 (ver `frontend.md`).

## Diseño técnico — backend

### Nuevos use cases

```
identity/usecase/person/
  ChangeOwnPasswordUseCase.java      PUT /me/password
  ChangeOwnPasswordService.java
  GetActiveSessionsUseCase.java      GET /me/sessions
  GetActiveSessionsService.java
  RevokeAllSessionsUseCase.java      DELETE /me/sessions  (y llamado desde ChangeOwnPassword)
  RevokeAllSessionsService.java
  GetNotificationPreferencesUseCase.java
  GetNotificationPreferencesService.java
  UpdateNotificationPreferencesUseCase.java
  UpdateNotificationPreferencesService.java
```

### DTOs nuevos / modificados

```java
// identity/dto/ChangePasswordRequest.java
public record ChangePasswordRequest(
    @NotBlank String currentPassword,
    @NotBlank @Size(min=8) String newPassword) {}

// identity/dto/SessionResponse.java
public record SessionResponse(Long id, LocalDateTime createdAt, LocalDateTime expiresAt) {
    public static SessionResponse from(RefreshToken t) {
        return new SessionResponse(t.getId(), t.getCreatedAt(), t.getExpiresAt());
    }
}

// identity/dto/NotificationPreferenceResponse.java
// Map<String evento, Map<String canal, Boolean enabled>>
// ej: {"GRADE_POSTED": {"APP": true, "EMAIL": false}, ...}
public record NotificationPreferencesResponse(Map<String, Map<String, Boolean>> preferences) {}

// identity/dto/UpdateNotificationPreferencesRequest.java
public record UpdateNotificationPreferencesRequest(
    Map<String, Map<String, Boolean>> preferences) {}
```

**PersonResponse** — agregar campo `sexo`:
```java
public record PersonResponse(
    Long id, String nombre, String apellido, String sexo,  // ← campo nuevo
    String email, String telefono, String dni,
    String street, String number, String floor,
    String city, String state, String postalCode, String country,
    List<String> roles) {

    public static PersonResponse from(Person person) {
        // ... mismo código, agregar person.getSex() en la posición de sexo
    }
}
```

**UpdateOwnProfileRequest** — agregar campo `sexo`:
```java
public record UpdateOwnProfileRequest(
    @Email String email, String telefono, String dni, String sexo,  // ← nuevo
    String street, String number, String floor,
    String city, String state, String postalCode, String country) {}
```

**UpdateOwnProfileService** — actualizar para setear `sex`:
```java
person.setSex(request.sexo());
```

### Nueva entidad

```java
// identity/entity/NotificationPreference.java
@Entity
@Table(name = "notification_preference",
    uniqueConstraints = @UniqueConstraint(columnNames = {"person_id", "channel", "event"}))
public class NotificationPreference {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "person_id", nullable = false)
    @OnDelete(action = OnDeleteAction.CASCADE)
    private Person person;

    @Column(name = "channel", nullable = false, length = 20)
    private String channel;   // "APP" | "EMAIL"

    @Column(name = "event", nullable = false, length = 50)
    private String event;     // ver enum NotificationEvent

    @Column(name = "enabled", nullable = false)
    private boolean enabled;
}
```

Enums (pueden ser simples clases Java con constantes, no @Entity):
```java
// identity/entity/NotificationEvent.java
public enum NotificationEvent {
    ACCOUNT_CREATED, SUBJECT_ENROLLMENT, GRADE_POSTED,
    INVOICE_GENERATED, PAYMENT_DUE, EXAM_BOARD, INSTITUTIONAL_NOTICE
}

// identity/entity/NotificationChannel.java
public enum NotificationChannel { APP, EMAIL }
```

### Nuevo repositorio

```java
// identity/repository/NotificationPreferenceRepository.java
public interface NotificationPreferenceRepository extends JpaRepository<NotificationPreference, Long> {
    List<NotificationPreference> findByPersonId(Long personId);
    void deleteByPersonId(Long personId);
}
```

**RefreshTokenRepository** — agregar:
```java
List<RefreshToken> findByPersonAndRevokedFalseAndExpiresAtAfter(Person person, LocalDateTime now);
void revokeAllByPersonId(Long personId);  // via @Modifying + @Query
```

O alternativamente, `GetActiveSessionsService` llama `findAll()` filtrando en memoria si el volumen es bajo (adecuado para tokens de una sola persona).

### Lógica de use cases clave

**ChangeOwnPasswordService:**
```
1. person = currentPersonService.resolveCurrentPerson()
2. Si !passwordEncoder.matches(cmd.currentPassword, person.getPassword()) → throw PasswordMismatchException (400)
3. passwordPolicyValidator.validate(cmd.newPassword)
4. person.setPassword(passwordEncoder.encode(cmd.newPassword))
5. personRepository.save(person)
6. revokeAllSessionsUseCase.revokeAll(person)   // invalida todos los tokens
```

**GetActiveSessionsService:**
```
1. person = currentPersonService.resolveCurrentPerson()
2. tokens = refreshTokenRepository.findByPersonAndRevokedFalseAndExpiresAtAfter(person, LocalDateTime.now())
3. return tokens.stream().map(SessionResponse::from).toList()
```

**RevokeAllSessionsService:**
```
1. person (parámetro — llamado desde ChangeOwnPassword y desde el controller directamente)
2. @Modifying: UPDATE refresh_token SET revoked = true WHERE person_id = :personId
```

**GetNotificationPreferencesService:**
```
1. person = currentPersonService.resolveCurrentPerson()
2. rows = notificationPreferenceRepo.findByPersonId(person.getId())
3. Materializar mapa completo: para cada (event × channel) par, buscar fila en rows;
   si existe → usar su `enabled`; si no existe → true (opt-out default)
4. return NotificationPreferencesResponse con el mapa completo
```

**UpdateNotificationPreferencesService:**
```
1. person = currentPersonService.resolveCurrentPerson()
2. notificationPreferenceRepo.deleteByPersonId(person.getId())   // limpiar anteriores
3. Para cada par (event, channel, enabled) en request donde enabled == false:
   persistir nueva fila NotificationPreference(person, channel, event, false)
   (solo se guardan las desactivadas — las activadas se asumen por defecto)
```

### Endpoints en PersonController

```java
@PutMapping("/password")
@ResponseStatus(HttpStatus.NO_CONTENT)
public void changePassword(@Valid @RequestBody ChangePasswordRequest req) {
    changeOwnPasswordUseCase.changePassword(new ChangePasswordCommand(req.currentPassword(), req.newPassword()));
}

@GetMapping("/sessions")
public List<SessionResponse> getActiveSessions() {
    return getActiveSessionsUseCase.getActiveSessions();
}

@DeleteMapping("/sessions")
@ResponseStatus(HttpStatus.NO_CONTENT)
public void revokeAllSessions() {
    revokeAllSessionsUseCase.revokeAll(currentPersonService.resolveCurrentPerson());
}

@GetMapping("/notification-preferences")
public NotificationPreferencesResponse getNotificationPreferences() {
    return getNotificationPreferencesUseCase.getPreferences();
}

@PutMapping("/notification-preferences")
public NotificationPreferencesResponse updateNotificationPreferences(
    @RequestBody UpdateNotificationPreferencesRequest req) {
    return updateNotificationPreferencesUseCase.update(req);
}
```

### Migración Flyway

```sql
-- V<siguiente>__add_notification_preference.sql
CREATE TABLE notification_preference (
    id          BIGSERIAL PRIMARY KEY,
    person_id   BIGINT       NOT NULL REFERENCES person(id) ON DELETE CASCADE,
    channel     VARCHAR(20)  NOT NULL,
    event       VARCHAR(50)  NOT NULL,
    enabled     BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT uq_notification_preference UNIQUE (person_id, channel, event)
);
```

`sex` ya existe en `person` — no requiere migración.

## Diseño técnico — frontend

### Estructura de carpetas

```
src/features/gestion-personas/
  pages/
    MiPerfil.jsx
  hooks/
    useMiPerfil.js
  components/
    SeccionPerfil.jsx        # card colapsable con edit mode
    TablaNotificaciones.jsx  # event × channel toggles
    ListaSesiones.jsx        # lista de sesiones + botón cerrar todas
    ModalConfirmarAccion.jsx # modal reutilizable para confirmaciones destructivas
```

### Ruta

En `AppRouter.jsx`, agregar `/perfil` como ruta dentro del `AnyAuthenticatedRoute` con el layout del rol actual, o bien agregarla en el `paginasReales` de cada rol sin incluirla en `paginas` (para que no aparezca en el sidebar). El botón de acceso va en el header de cada Layout (avatar del usuario → `/perfil`).

### useMiPerfil.js

```js
// useQuery para GET /me (datos del perfil)
const { data: perfil, isLoading } = useQuery({
  queryKey: ['perfil'],
  queryFn: () => apiFetch('/me'),
});

// useQuery para GET /me/notification-preferences
const { data: prefs } = useQuery({
  queryKey: ['notif-prefs'],
  queryFn: () => apiFetch('/me/notification-preferences'),
});

// useMutation para PUT /me
const actualizarPerfil = useMutation({
  mutationFn: (body) => apiFetch('/me', { method: 'PUT', body: JSON.stringify(body) }),
  onSuccess: () => queryClient.invalidateQueries({ queryKey: ['perfil'] }),
});

// useMutation para PUT /me/password
const cambiarPassword = useMutation({
  mutationFn: (body) => apiFetch('/me/password', { method: 'PUT', body: JSON.stringify(body) }),
  onSuccess: () => { limpiarSesion(); navigate('/login'); },
});

// useMutation para DELETE /me/sessions
const cerrarTodasLasSesiones = useMutation({
  mutationFn: () => apiFetch('/me/sessions', { method: 'DELETE' }),
  onSuccess: () => { limpiarSesion(); navigate('/login'); },
});

// useMutation para PUT /me/notification-preferences
const actualizarNotificaciones = useMutation({
  mutationFn: (body) => apiFetch('/me/notification-preferences', { method: 'PUT', body: JSON.stringify(body) }),
  onSuccess: () => queryClient.invalidateQueries({ queryKey: ['notif-prefs'] }),
});
```

### MiPerfil.jsx

Página compuesta de `SeccionPerfil` cards, una por sección. Cada `SeccionPerfil` tiene modo vista y modo edición — el usuario activa el modo edición por sección, no para toda la página de golpe. El estado de edición es `useState` local en `SeccionPerfil`.

Formularios: los campos de cada sección (3-7 campos max) se manejan con `useState` — no justifican React Hook Form todavía (sin validaciones complejas cruzadas). Si al implementar aparecen validaciones no triviales, se puede sumar RHF + Zod en ese momento.

Componentes shadcn a usar: `Input`, `Label`, `Button`, `Switch` (para los toggles de notificaciones), `Dialog` (para el modal de confirmación de cierre de sesiones y cambio de contraseña).

## Observabilidad

Todos los endpoints nuevos heredan el logging estándar de Spring (request/response). No se agrega logging adicional salvo excepciones — el backend ya loguea errores 4xx/5xx a través del `GlobalExceptionHandler`.

`ChangeOwnPasswordService` podría logear `INFO "Contraseña cambiada para personId={}"` (sin datos sensibles) para auditoría mínima — decisión a confirmar con el implementador.

## Tests

Todos los tests son de integración (`@SpringBootTest + @AutoConfigureMockMvc + @Transactional`), siguiendo el patrón de `AuthControllerTest` y `StudentControllerTest`.

**Casos a cubrir:**

| # | Escenario | Resultado esperado |
|---|---|---|
| 1 | `GET /me/sessions` autenticado con token válido | 200, lista con al menos 1 sesión |
| 2 | `DELETE /me/sessions` autenticado | 204; el mismo refreshToken queda inválido (refresh → 401) |
| 3 | `PUT /me/password` con currentPassword correcta y newPassword válida | 204; todos los tokens del usuario quedan inválidos |
| 4 | `PUT /me/password` con currentPassword incorrecta | 400 |
| 5 | `PUT /me/password` con newPassword < 8 caracteres | 400 |
| 6 | `GET /me/notification-preferences` usuario nuevo | 200, todas las preferencias `enabled: true` |
| 7 | `PUT /me/notification-preferences` desactivando EMAIL/GRADE_POSTED | 200; GET siguiente refleja el cambio |
| 8 | `PUT /me/notification-preferences` re-activando la misma preferencia | 200; GET siguiente vuelve a `enabled: true` |
| 9 | `PUT /me` con el campo `sexo` incluido | 200, `PersonResponse.sexo` actualizado |

Frontend: no hay tests de componente específicos para esta fase — la cobertura viene de los tests de integración del backend. Si en el futuro se agrega Vitest + Testing Library, `MiPerfil` es buen candidato.

## Alcance explícito

**Entra:**
- `GET /me/sessions`, `DELETE /me/sessions`, `PUT /me/password`
- `GET /me/notification-preferences`, `PUT /me/notification-preferences` con los 7 eventos × 2 canales (APP, EMAIL)
- Exponer `sexo` en `PersonResponse` y aceptarlo en `UpdateOwnProfileRequest`
- Página `MiPerfil.jsx` accesible desde todos los roles
- Tema claro/oscuro persistido en `localStorage`

**No entra:**
- Foto de perfil (sin decisión de storage)
- Métodos de login activos (requiere migrar `auth_provider` a tabla)
- Notificaciones WhatsApp
- Feed / bell de notificaciones in-app

## Verificación

- [ ] `GET /me` responde con el campo `sexo` incluido
- [ ] `PUT /me` con `sexo` lo persiste correctamente
- [ ] `GET /me/sessions` devuelve lista de sesiones no expiradas y no revocadas
- [ ] `DELETE /me/sessions` responde 204 y el refresh token queda inválido
- [ ] `PUT /me/password` con contraseña correcta devuelve 204 y todos los tokens quedan inválidos
- [ ] `PUT /me/password` con contraseña incorrecta devuelve 400
- [ ] `GET /me/notification-preferences` en usuario nuevo: todas `true`
- [ ] `PUT /me/notification-preferences` desactivando una: el GET siguiente lo refleja
- [ ] La página `/perfil` carga correctamente desde todos los roles (alumno, docente, preceptor, administrativo, director)
- [ ] El botón "Cambiar contraseña" redirige al login tras el 204
- [ ] El botón "Cerrar todas las sesiones" muestra el modal de confirmación antes de ejecutar
- [ ] El toggle de tema persiste en localStorage y sobrevive un F5
- [ ] Los tests de integración (casos 1-9 de la sección Tests) pasan
- [ ] Migración Flyway aplica sin errores sobre una BD limpia y sobre una con datos existentes
