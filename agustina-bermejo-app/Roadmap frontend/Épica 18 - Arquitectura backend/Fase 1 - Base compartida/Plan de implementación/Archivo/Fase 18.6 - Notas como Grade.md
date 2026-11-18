---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.6 — Notas como Grade

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones
compartidas".

## Depende de

- [[Fase 18.1 - Value Objects compartidos]] (convenciones de VO, persistencia y JSON).
- **`fix/teaching-evaluation` y `fix/graduation-exceptions` (#126) mergeados**: tocan
  `GradeItemService` y el egreso, que se dispara al aprobar una materia.
- **El fix de B22 mergeado**: resuelto en `fix/teaching-evaluation` (QA ronda 3), con la
  migración V76.
- **Queda sin resolver al terminar:**
  - Cargar notas en materias de modo aprobado/desaprobado (`GradeMode.PASS_FAIL`). Hoy no
    está implementado en ningún lado: `gradeMode` solo se guarda en la materia
    (`SubjectService:34`) y nadie lo lee al cargar notas. Es una feature de producto, no un
    refactor: queda para una fase propia.
  - Promedios ponderados configurables. Ver "Pesos" abajo.
  - Mover el cálculo de la condición a un `GradingPolicy` (propuesta F7, Fase 2 de la
    épica).

## Decisiones (Gabriel, 3 de octubre de 2026)

- Las notas son **siempre de 1 a 10, con hasta 2 decimales**.
- Las notas son Value Object "para que no se confundan con otras cosas".

## Qué resuelve (funcional)

Hoy una nota es un `Double` sin rango en 11 lugares. `CreateGradeItemRequest` solo exige
`@NotNull` en `score`, así que una nota de 70 o de -3 se guarda.

| Dónde | Campo |
|---|---|
| `GradeItem` | `score`, `maxScore` |
| `EvaluationScheme` | `minRegularGrade`, `minApprovalGrade`, `promotionMinGrade` |
| `SubjectSectionEnrollment`, `CourseSubjectSectionEnrollment` | `finalScore` |
| `ProgramSubjectPrerequisite`, `CourseSubjectPrerequisite` | `minGrade` |
| `ProgramProgressResponse` | `promedioGeneral` |

Criterios de aceptación:

- **10 es el máximo absoluto.** Dada una nota de 10,01, 10,20 o 11, cuando un docente la
  carga, entonces responde 400 con `code` `INVALID_GRADE`. Lo mismo con 0,99 o menos.
- Dada una nota de 1, 7, 7,5, 7,25 o 10, cuando se carga, entonces se acepta.
- Dada una nota con más de 2 decimales (7,555), cuando se carga, entonces responde 400:
  una nota cargada no se redondea en silencio.
- Dado un promedio calculado, entonces se redondea `HALF_UP` a 2 decimales y nunca supera
  10, porque es un promedio de notas que no lo superan.
- Dado un esquema cuyo mínimo para aprobar es menor que el mínimo para quedar regular, o
  cuyo mínimo de promoción es menor que el de aprobación, cuando se crea, entonces responde
  400.
- Dado un promedio calculado (de parciales, o el promedio general de la carrera), entonces
  es un `Grade` redondeado a 2 decimales, no un `double` con 15 decimales.
- Dada una correlativa que exige nota mínima 6, cuando un alumno aprobó con 6,00, entonces
  cumple.
- Sobre los datos del seed `demo`, la condición de cada alumno (regular, aprobado,
  promocionado, libre) es la misma antes y después de la fase.

## Patrón de diseño usado

**Value Object** (de 18.1).

```java
public record Grade(BigDecimal value) implements Comparable<Grade> {
    private static final BigDecimal MIN = BigDecimal.ONE;
    private static final BigDecimal MAX = BigDecimal.TEN;
    private static final int SCALE = 2;
    public Grade {
        Objects.requireNonNull(value);
        if (value.stripTrailingZeros().scale() > SCALE) {
            throw new InvalidGradeException(value);
        }
        if (value.compareTo(MIN) < 0 || value.compareTo(MAX) > 0) {
            throw new InvalidGradeException(value);
        }
        value = value.setScale(SCALE);
    }
    public static Grade of(BigDecimal value) { return new Grade(value); }
    public static Grade averageOf(BigDecimal rawAverage) { return new Grade(rawAverage.setScale(SCALE, RoundingMode.HALF_UP)); }
    public boolean meets(Grade threshold) { return compareTo(threshold) >= 0; }
    public static Optional<Grade> average(Collection<Grade> grades) { ... }
}
```

Por qué un `record` simple y no un tipo sellado con variante aprobado/desaprobado: la
escala es fija y el modo aprobado/desaprobado no existe todavía en la carga de notas.
Cuando se implemente, `Grade` pasa a ser una variante de un tipo sellado
(`Assessment = Numeric(Grade) | PassFail(boolean)`) sin romper a quien hoy usa `Grade`.

## Cambios

- `GradeItem.score`, `EvaluationScheme.min*Grade`, `*SectionEnrollment.finalScore`,
  `*Prerequisite.minGrade` → `Grade` con un `AttributeConverter` a `numeric(4,2)`.
- **Se elimina `GradeItem.maxScore`.** Con la escala fija de 1 a 10 no tiene sentido:
  ninguna pantalla lo manda ni lo muestra, el cálculo de condición lo ignora, y el único
  que lo carga es el seed de demo, siempre con 10.
- `GradeItemService` promedia con `Grade.average`. El resultado se redondea a 2 decimales
  al materializarlo, igual que la plata.
- DTOs: la nota viaja como número (`7.5`), no como objeto: no tiene unidad ni escala
  variable que transmitir. `ProgramProgressResponse.promedioGeneral` no se renombra en esta
  fase.
- Validación cruzada de `EvaluationScheme`: `minRegularGrade <= minApprovalGrade <= promotionMinGrade`,
  dentro de la entidad (no en el DTO).

### Pesos (fuera de alcance, recomendación)

Hoy el sistema tiene dos campos de peso y ninguno se usa en la práctica:
- `EvaluationScheme.finalWeight` se guarda (`EvaluationSchemeService:61`) pero **ningún
  cálculo lo lee**.
- `GradeItem.weight` solo se usa con el método `WEIGHTED_AVERAGE`
  (`GradeItemService:317`), que ninguna pantalla permite elegir. Además vive en cada nota
  cargada, cuando la regla real ("el parcial vale 60%") es del esquema.

Recomendación: **no** modelarlos como Value Object en esta fase y no tocarlos. Cuando haga
falta un promedio ponderado, diseñarlo como feature de producto: el Director define en el
esquema cuánto vale cada tipo de instancia (por ejemplo parciales 60%, TPs 40%), como
`Percentage` que debe sumar 100. En ese momento se borran `finalWeight` y
`GradeItem.weight`.

## B22 — método de cálculo nulo

Encontrado al escribir esta fase, verificado leyendo el código de `develop`:
`DirectorEsquemasEvaluacion.jsx:55` crea todos los esquemas con `aggregationMethod: null`,
el backend lo guarda tal cual (`EvaluationSchemeService:62`) y
`GradeItemService.applyAggregation` devuelve **0** cuando el método es nulo. Con todos los
parciales cargados, el promedio da 0, queda por debajo del mínimo para regularizar y el
alumno queda **libre** (`calculateWithFinal`, `calculateWithoutFinal`).

**Resuelto en `fix/teaching-evaluation` (QA ronda 3):** `aggregationMethod` obligatorio
en el backend con `SIMPLE_AVERAGE` por defecto, completado en los esquemas existentes con
la migración V76, y el front manda el método explícito. Esta fase no lo toca; solo
verifica que siga cubierto.

## Migración

`V{N}__grade_scale.sql`:

```sql
alter table grade_item alter column score type numeric(4,2);
alter table grade_item add constraint ck_grade_item_score check (score between 1 and 10);
alter table grade_item drop column max_score;
```

Lo mismo (tipo y check) para `evaluation_scheme.min_regular_grade`,
`min_approval_grade` y `promotion_min_grade`, para `final_score` de las dos tablas de
inscripción a comisión y para `min_grade` de las dos tablas de correlativas. Verificar los
nombres reales de tabla en las migraciones. Antes de correrla, revisar que ninguna fila
tenga valores fuera de 1 a 10 (no hay producción, así que el riesgo son solo los datos
locales y del seed).

## Tests

- `GradeTest` (unitario): 1, 10 y 10,00 válidos; 0,99, 10,01, 10,20 y 11 inválidos;
  7,555 inválido como nota cargada; `averageOf(7,555)` → 7,56; `average` de una lista
  vacía es vacío; `meets`.
- Cargar nota fuera de rango → 400 `INVALID_GRADE`.
- Esquema con mínimos incoherentes → 400.
- Cálculo de condición: los casos existentes de `GradeItemService` siguen dando lo mismo.
- Correlativa con nota mínima exacta.
- Esquema sin método de cálculo explícito usa promedio simple (B22).

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde, incluido Karate de evaluación.
- [ ] `grep -rn "maxScore\|max_score" backend/src frontend/src` vacío.
- [ ] A mano con el seed `demo`: `alumno.demo` sigue con 9 aprobadas, 3 desaprobadas y 6
      en curso; `docente.demo` carga 7,5 y 10 (aceptadas) y 10,20 (rechazada).
