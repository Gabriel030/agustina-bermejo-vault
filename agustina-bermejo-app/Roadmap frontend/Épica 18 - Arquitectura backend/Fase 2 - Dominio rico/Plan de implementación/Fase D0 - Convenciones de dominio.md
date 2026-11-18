---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase D0 — Convenciones de dominio

Parte de [[Plan de implementación - Dominio rico]]. Un agente.

## Depende de

- Fase 3 completa.
- **Queda sin resolver al terminar:** las 80 llamadas a `setStatus`. Quedan congeladas
  en la línea base y las eliminan los paquetes de D1.

## Archivos propios

`shared/domain/Decision.java`, `backend/src/test/.../architecture/` (la regla nueva y su
línea base por módulo) y `docs/context/domain.md` (nuevo).

## Qué resuelve (funcional)

Hoy el mismo tipo de flujo (alguien solicita, otro aprueba o rechaza) está implementado
de tres formas distintas:
- con métodos en la entidad (`ProgramEnrollmentApplication`);
- con `setStatus` en el use case (`RejectSectionEvaluationConfigService:42`,
  `RejectAttendanceChangeRequestService:39`);
- con un colaborador compartido (`DirectorApprovalRequestDecisionRecorder`).

Además, "quién decidió y cuándo" se guarda con nombres distintos en cada entidad
(`approvedBy`, `decidedBy`, `reviewedBy`…). Esta fase define **una sola forma** y una
regla que la hace cumplir.

Criterios de aceptación:

- Dada una entidad con un campo de estado, entonces ese campo no tiene setter público. La
  regla de ArchUnit falla si aparece uno nuevo.
- Dado un workflow de decisión, entonces registra la decisión con `Decision` (quién,
  cuándo, motivo).
- Dado `docs/context/domain.md`, entonces explica el patrón con el ejemplo de
  `ProgramEnrollmentApplication` y un ejemplo de clasificación en enum.

## Patrón de diseño usado

- **Entity con invariantes** (DDD táctico): la entidad expone intenciones (`approve`,
  `reject`), no setters, y valida desde qué estado se puede pasar.
- **Value Object** (`Decision`).
- **Tabla de transiciones en el enum:** cada enum de estado declara a qué estados puede
  pasar. Se eligió en vez del State pattern de GoF (una clase por estado) porque los
  workflows son lineales, de 3 a 5 estados; una clase por estado suma ceremonia sin
  beneficio.

## Forma

```java
@Embeddable
public record Decision(Long decidedById, Instant decidedAt, String reason) {
    public Decision { ... }
}

public enum GraduationRequestStatus {
    REQUESTED, ADMIN_VERIFIED, APPROVED, REJECTED;

    public boolean canTransitionTo(GraduationRequestStatus next) {
        return switch (this) {
            case REQUESTED -> next == ADMIN_VERIFIED || next == REJECTED;
            case ADMIN_VERIFIED -> next == APPROVED || next == REJECTED;
            case APPROVED, REJECTED -> false;
        };
    }
}

public void approve(Long directorId, Instant now) {
    transitionTo(GraduationRequestStatus.APPROVED);
    decision = new Decision(directorId, now, null);
}
```

- La transición inválida lanza una excepción de dominio que extiende
  `ConflictException` (409), con nombre del caso, por ejemplo
  `InvalidGraduationRequestTransitionException`.
- `Decision` guarda el id de la persona. Si una entidad ya tiene una relación JPA
  `Person decidedBy` que se usa en consultas, se conserva y `Decision` se arma con ella:
  no se fuerza la migración de columnas existentes en esta fase.
- `@Setter(AccessLevel.NONE)` en el campo de estado. El resto de los setters de Lombok
  se quedan (no se hace limpieza masiva).

## Regla de arquitectura

Ninguna clase de `..entity..` tiene un método público `setStatus`. Línea base por módulo
con las 80 existentes, mismo mecanismo que M0.

## Migración

Ninguna.

## Tests

- `Decision` (unitario).
- La regla con un fixture de prueba.

## Verificación

- [ ] `verify` en verde.
- [ ] `docs/context/domain.md` revisado por Gabriel antes de lanzar D1.
