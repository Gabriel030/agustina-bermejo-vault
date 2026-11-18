---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: lista para implementar
épica: "[[Épica 9 - Gestión de personas]]"
spec funcional: "[[Spec funcional - Alta de alumno]]"
---

# Spec técnica — Alta de alumno

## Contexto verificado

| Artefacto | Archivo | Observación |
|---|---|---|
| `POST /prospects` | `controller/ProspectController.java` | Endpoint público (sin @PreAuthorize). `CreateProspectRequest`: nombre, apellido, email, telefono, institutionId |
| `POST /prospects/{id}/documents` | `controller/ProspectController.java` | PRECEPTOR o ADMINISTRATIVO. `DocumentType`: DNI_FRENTE, DNI_DORSO, ANALITICO_SECUNDARIO. Límite 5 MB configurado en application.properties |
| `GET /prospects/{id}/documents` | `controller/ProspectController.java` | PRECEPTOR o ADMINISTRATIVO |
| `POST /prospects/{id}/confirm` | `controller/ProspectController.java` | PRECEPTOR o ADMINISTRATIVO. `ConfirmProspectRequest`: dni, street, number, floor, city, state, postalCode, country. Al confirmar: setea username=dni, agrega rol ALUMNO, cambia status a CONFIRMADO, llama `requestPasswordResetUseCase.requestReset(email)` |
| `ProspectService` | `service/ProspectService.java` | Patrón @Service directo (no usa @UseCase). Pendiente migración al patrón Use Case — deuda técnica, no bloquea 9.3 |
| `PersonFactory.createBasePerson()` | `identity/service/PersonFactory.java` | Crea Person con status=ACTIVE, sin username, sin password. El prospecto queda activo pero sin credenciales |
| `FileStorageService` | `service/FileStorageService.java` | Almacena archivos en filesystem local (`app.uploads.directory`). Acepta PDF/JPG/PNG |
| `PasswordResetToken` | `identity/entity/PasswordResetToken.java` | Patrón de token existente — referencia para `EmailVerificationToken` |
| `Person.emailVerified` | — | **No existe** — campo nuevo que hay que agregar |
| `PUT /prospects/{id}` | — | **No existe** — endpoint nuevo para guardar borrador |
| `POST /prospects/{id}/send-verification` | — | **No existe** — endpoint nuevo |
| `GET /verify-email?token=` | — | **No existe** — endpoint público nuevo |

## Decisiones tomadas

1. **`emailVerified` como campo booleano en Person**: Campo nullable (`Boolean`), null = nunca verificado, true = verificado. Se agrega a Person en lugar de una entidad separada porque es una propiedad del ciclo de vida de la persona, no una entidad de dominio independiente.

2. **`EmailVerificationToken` como entidad nueva**: Mismo patrón que `PasswordResetToken` — una fila por token activo, con `tokenHash` (no se guarda el token en claro), `expiresAt`, y FK a `person`. Al verificar: se marca `person.emailVerified = true` y se elimina el token.

3. **Distinción flujo landing vs. panel por SecurityContext**: `POST /prospects` es el mismo endpoint para ambas entradas. `ProspectService.crearProspecto()` consulta el `SecurityContextHolder` para determinar si el caller es anónimo (landing) o autenticado como PRECEPTOR/ADMINISTRATIVO (panel). Si es anónimo, envía el email de verificación. Si es autenticado como staff, no lo envía. No se agrega un flag al request para evitar que cualquiera en la landing pueda saltear la verificación.

4. **`PUT /prospects/{id}` guarda borrador parcial**: Solo actualiza los campos del Step 3 (dni, domicilio) en el Person asociado. No cambia `onboardingStatus`. Si el DNI ya existe, el service lanza `DniAlreadyExistsException` (ya existe) que el controller mapea a 409. El endpoint exige PRECEPTOR o ADMINISTRATIVO — el alumno no puede autogestionar estos datos.

5. **`ProspectService` permanece como @Service**: La migración al patrón @UseCase es deuda técnica documentada. Bloquearla para 9.3 agrega scope sin valor funcional. Se agrega nota de deuda técnica en el Épica 9 doc de Obsidian.

6. **Stepper como componente compartido**: Vive en `src/components/Stepper/` (no dentro de `features/`). Es un componente de presentación puro — no conoce el dominio de "alumno". Recibe `steps: Array<{label, isComplete, isActive}>` y emite eventos de navegación. La lógica de qué hace cada step vive en `features/gestion-personas/`.

## Patrones de implementación

- **Token pattern** (ya en uso para password reset): mismo esquema para email verification — genera token aleatorio seguro, guarda solo el hash, compara en verificación. Reutiliza la infraestructura de mail ya existente.
- **SecurityContext check en service**: Spring Security provee `SecurityContextHolder.getContext().getAuthentication()` — `instanceof AnonymousAuthenticationToken` distingue al alumno anónimo del staff autenticado. Patrón ya en uso en el proyecto (AuthService usa SecurityContext para obtener la persona actual).

## Diseño técnico

### Backend — nuevos artefactos

#### 1. Migración `V<next-after-9.1>__email_verification.sql`

```sql
ALTER TABLE person ADD COLUMN email_verified BOOLEAN;

CREATE TABLE email_verification_token (
    id         BIGSERIAL PRIMARY KEY,
    person_id  BIGINT NOT NULL REFERENCES person(id) ON DELETE CASCADE,
    token_hash VARCHAR(255) NOT NULL UNIQUE,
    expires_at TIMESTAMP NOT NULL
);
```

#### 2. `EmailVerificationToken` — entity

```java
@Entity
@Table(name = "email_verification_token")
public class EmailVerificationToken {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "person_id", nullable = false)
    private Person person;

    @Column(name = "token_hash", nullable = false, unique = true)
    private String tokenHash;

    @Column(name = "expires_at", nullable = false)
    private LocalDateTime expiresAt;
}
```

#### 3. `EmailVerificationTokenRepository`

```java
public interface EmailVerificationTokenRepository extends JpaRepository<EmailVerificationToken, Long> {
    Optional<EmailVerificationToken> findByTokenHash(String tokenHash);
    void deleteByPerson(Person person);
}
```

#### 4. `SendEmailVerificationUseCase` + `SendEmailVerificationService`

```java
public interface SendEmailVerificationUseCase {
    void sendVerification(Long studentId);
}
```

Service: genera token seguro (`SecureRandom`), hashea con SHA-256, guarda `EmailVerificationToken`, envía email con link `{frontend-base-url}/verify-email?token={token-claro}`. Si ya existe un token para la persona, lo elimina antes de crear el nuevo (reenvío).

#### 5. `VerifyEmailUseCase` + `VerifyEmailService`

```java
public interface VerifyEmailUseCase {
    void verify(String token);
}
```

Service: hashea el token recibido, busca en `EmailVerificationTokenRepository`, verifica `expiresAt`, setea `person.emailVerified = true`, elimina el token. Si el token no existe o expiró, lanza `InvalidVerificationTokenException` → 400.

#### 6. `SaveProspectDraftUseCase` + service

```java
public interface SaveProspectDraftUseCase {
    void saveDraft(Long studentId, SaveProspectDraftCommand command);
}

public record SaveProspectDraftCommand(
    String dni,
    String street,
    String number,
    String floor,
    String city,
    String state,
    String postalCode,
    String country
) {}
```

Service: carga el Student, valida que `onboardingStatus == PROSPECTO`, actualiza los campos de Person y Address, guarda. Si `dni` ya existe en otro Person, lanza `DniAlreadyExistsException` → 409.

#### 7. `ProspectController` — nuevos endpoints

```java
@PutMapping("/{id}")
@ResponseStatus(HttpStatus.NO_CONTENT)
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")
public void saveDraft(@PathVariable Long id, @Valid @RequestBody SaveProspectDraftRequest request) {
    saveProspectDraftUseCase.saveDraft(id, new SaveProspectDraftCommand(...));
}

@PostMapping("/{id}/send-verification")
@ResponseStatus(HttpStatus.NO_CONTENT)
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")
public void sendVerification(@PathVariable Long id) {
    sendEmailVerificationUseCase.sendVerification(id);
}
```

#### 8. `VerifyEmailController` — endpoint público

```java
@RestController
public class VerifyEmailController {
    @GetMapping("/verify-email")
    public void verifyEmail(@RequestParam String token) {
        verifyEmailUseCase.verify(token);
    }
}
```

No requiere autenticación — debe estar en la whitelist de Spring Security.

#### 9. `ProspectService.crearProspecto()` — lógica de verificación condicional

```java
public Student crearProspecto(CreateProspectRequest request) {
    // ... (código existente) ...
    Student student = studentRepository.save(student);

    boolean isAnonymous = SecurityContextHolder.getContext().getAuthentication()
        instanceof AnonymousAuthenticationToken;
    if (isAnonymous) {
        sendEmailVerificationUseCase.sendVerification(student.getId());
    }

    return student;
}
```

### Frontend

Estructura:

```
src/
  components/
    Stepper/
      Stepper.jsx          — barra de progreso con steps
      StepperStep.jsx      — paso individual (gris/azul/verde)
  features/
    gestion-personas/
      pages/
        NuevoAlumno.jsx    — wizard completo (Preceptor)
        Inscripcion.jsx    — landing pública (Step 1 solo)
      steps/
        DatosBasicosStep.jsx
        DocumentosStep.jsx
        DatosConfirmacionStep.jsx
        ResumenStep.jsx
      hooks/
        useNuevoAlumno.js  — TanStack Mutation + estado del wizard
```

**Estado del wizard** (`useNuevoAlumno.js`): mantiene `studentId` (null hasta que `POST /prospects` retorna), y el step actual. Los mutations son secuenciales: primero `POST /prospects` → guarda `studentId` → luego `POST /prospects/{id}/documents`, `PUT /prospects/{id}`, `POST /prospects/{id}/confirm`.

**`Stepper` component**: recibe `steps: [{label: string, complete: boolean}]` y `currentStep: number`. Puramente presentacional. Colores: gris (sin iniciar), azul (activo), verde (completo).

**Ruta pública `/inscripcion`**: sin `PrivateRoute` wrapper. Solo renderiza `DatosBasicosStep` con lógica simplificada (no muestra la barra de Stepper completa — solo el formulario con un mensaje de confirmación al enviar).

**Debounce de guardado en Step 3**: al cambiar cualquier campo del Step 3, esperar que el usuario deje de escribir (blur o botón Siguiente) antes de llamar `PUT /prospects/{id}`.

## Observabilidad

- Log `INFO` al crear prospecto: `studentId`, `email` (no el nombre completo — datos mínimos).
- Log `INFO` al enviar email de verificación: `studentId`, `email`.
- Log `WARN` si el token de verificación está expirado al intentar verificar.
- Log `INFO` al confirmar alta: `studentId`, `username` asignado.

## Tests

### Integración (backend)

1. `POST /prospects` anónimo → crea Student con `onboardingStatus=PROSPECTO`, devuelve 201, envía email de verificación (mock del mail sender).
2. `POST /prospects` como PRECEPTOR autenticado → crea Student, **no** envía email de verificación.
3. `POST /prospects` con email duplicado → 400 o 409.
4. `POST /prospects/{id}/documents` → guarda archivo, devuelve 201. Resubir el mismo tipo → reemplaza el anterior.
5. `PUT /prospects/{id}` → actualiza dni y domicilio, devuelve 204.
6. `PUT /prospects/{id}` con DNI duplicado → 409.
7. `POST /prospects/{id}/send-verification` → genera nuevo token, elimina el anterior si existía, envía email.
8. `GET /verify-email?token=<válido>` → setea `person.emailVerified = true`, elimina el token, devuelve 200.
9. `GET /verify-email?token=<expirado>` → 400.
10. `GET /verify-email?token=<inexistente>` → 400.
11. `POST /prospects/{id}/confirm` → setea `onboardingStatus=CONFIRMADO`, `username=dni`, agrega rol ALUMNO, envía email de activación de contraseña.
12. `POST /prospects/{id}/confirm` sobre un prospecto ya confirmado → 409.

### Frontend (smoke)

- `Inscripcion` renderiza solo el formulario de Step 1.
- Al enviar datos válidos, llama `POST /prospects` y muestra el mensaje de confirmación.
- `NuevoAlumno` renderiza el Stepper con 4 steps, el primero activo.
- Completar Step 1 habilita avanzar al Step 2.
- Al subir un documento en Step 2, el ícono cambia a verde.
- El botón "Confirmar alta" en Step 4 abre el modal de confirmación antes de ejecutar.

## Alcance explícito

**Incluido:**
- `PUT /prospects/{id}` — borrador del Step 3
- `POST /prospects/{id}/send-verification` + `GET /verify-email?token=` + `EmailVerificationToken` entity + migración
- `emailVerified` en Person + migración
- Lógica de verificación condicional según SecurityContext
- Landing pública `/inscripcion` (Step 1 + mensaje de confirmación)
- Wizard completo en el panel (4 steps, Preceptor/Administrativo)
- `Stepper` component compartido

**Excluido:**
- Migración de `ProspectService` al patrón @UseCase (deuda técnica documentada)
- Preview de documentos
- Selector de institución en la landing (depende de respuesta a la pregunta abierta)
- Alta de Administrativo (Fase 9.5)
- Limpieza de prospectos huérfanos (no hay proceso de expiración en esta fase)

## Verificación

- [ ] `POST /prospects` anónimo crea prospecto y envía email de verificación (log INFO visible)
- [ ] `POST /prospects` con PRECEPTOR autenticado NO envía email de verificación
- [ ] `GET /verify-email?token=<válido>` setea `person.email_verified = true` en BD
- [ ] `GET /verify-email?token=<expirado>` retorna 400
- [ ] `PUT /prospects/{id}` persiste los campos de dni y domicilio sin cambiar `onboardingStatus`
- [ ] `PUT /prospects/{id}` con DNI duplicado retorna 409
- [ ] `POST /prospects/{id}/confirm` sobre prospecto ya confirmado retorna 409
- [ ] `POST /prospects/{id}/confirm` dispara `requestPasswordResetUseCase` (el alumno recibe email)
- [ ] Ruta `/inscripcion` es accesible sin estar logueado
- [ ] El wizard Preceptor guarda el studentId entre steps y usa el mismo ID en todos los endpoints
- [ ] Al confirmar el alta, el front navega al legajo del alumno recién creado
- [ ] El `Stepper` component: step sin iniciar = gris, activo = azul, completo = verde
