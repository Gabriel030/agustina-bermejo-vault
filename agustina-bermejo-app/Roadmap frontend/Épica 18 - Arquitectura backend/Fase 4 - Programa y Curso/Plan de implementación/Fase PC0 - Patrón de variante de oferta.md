---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase PC0 — Patrón de variante de oferta

Parte de [[Plan de implementación - Programa y Curso]]. Un agente.

## Depende de

- Fases 2 y 3 completas.
- **Queda sin resolver al terminar:** 12 pares (los resuelve PC1).

## Archivos propios

`OfferingKind` (en la API de academicstructure), los dos pares de referencia y sus
controllers, y `docs/context/domain.md` (sección "Variantes de oferta").

## Qué resuelve (funcional)

Nada visible. Define cómo se escribe **una sola vez** una operación que existe para
carrera y para curso, y lo demuestra en dos pares.

Criterios de aceptación:

- Dadas las rutas actuales de riesgo de asistencia (carrera y curso) y de visibilidad en
  catálogo, entonces responden igual que antes.
- Dado el código, entonces existe un solo use case por operación, con un parámetro
  `OfferingKind`.

## Patrón de diseño usado

**Strategy** (GoF). Cada módulo define una interfaz de variante que encapsula lo que
cambia entre carrera y curso: qué repositorio, qué entidad y qué consulta. Hay una
implementación por tipo, y el use case recibe la variante que corresponde según
`OfferingKind`. Resuelve el problema puntual: la regla se escribe una vez y lo único
duplicado es el acceso a datos, que es lo que realmente difiere.

```java
public enum OfferingKind { PROGRAM, COURSE }

public interface SectionEnrollmentVariant {
    OfferingKind kind();
    Optional<SectionEnrollmentView> findSectionEnrollment(Long id);
    long countAttendances(Long sectionEnrollmentId);
    long countAttendancesWithStatus(Long sectionEnrollmentId, Collection<AttendanceStatus> statuses);
    Optional<Percentage> maxAbsenceRate(Long sectionEnrollmentId);
}

@UseCase
public class CalculateEnrollmentAttendanceRiskService implements CalculateEnrollmentAttendanceRiskUseCase {
    private final Map<OfferingKind, SectionEnrollmentVariant> variants;
    public AttendanceRisk calculate(OfferingKind kind, Long sectionEnrollmentId) { ... }
}
```

- Las implementaciones se registran como beans y se indexan por `kind()` en el
  constructor del use case.
- Los controllers mantienen las dos rutas y pasan el `OfferingKind` fijo.

## Migración

Ninguna.

## Tests

- Los tests de caracterización de riesgo de asistencia y de catálogo, sin cambios.
- Un test del use case unificado con las dos variantes.

## Verificación

- [ ] `verify` en verde.
- [ ] `domain.md` explica el patrón con este par como ejemplo, para que PC1 lo replique.
