---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: completa
---

# Fase 2 — Núcleo académico y gestión de personas

Nota índice de la Fase 2 del [plan de fases de la spec funcional](https://docs.google.com/document/d/10PnhREbZvgq3ptXgaq5H1uyh6W19qp51v1Odrl8_hPY/edit?tab=t.0#heading=h.tx07vf15xg64) (sección 8): *"CRUD de Person/Student/Instructor [...] Servicios de Program/Course/ProgramSubject/CourseSubject [...] Servicio de inscripción a carrera/curso [...] Servicio de inscripción a comisión, validando correlatividades y cupo"*. Esa fase es demasiado grande para una sola spec, así que se partió en tres, en orden de dependencia — cada una asume que la anterior ya está implementada.

## Specs de esta fase

1. ✅ **[[Spec - Gestión de personas]]** — alta de alumno (prospecto → confirmación), baja de alumno, alta de personal (Docente/Preceptor), edición de datos propios, reset de password. **Implementada y mergeada**: [PR #4](https://github.com/Gabriel030/agustina-bermejo-app/pull/4).
2. ✅ **[[Spec - Estructura académica]]** — carreras, cursos, materias, correlatividades (con detección de ciclos), créditos, grupos electivos, períodos, comisiones, asignación de docentes. **Implementada y mergeada**: [PR #5](https://github.com/Gabriel030/agustina-bermejo-app/pull/5).
3. ✅ **[[Spec - Inscripciones académicas]]** — RF-PR-02 (matriculación a carrera/curso), inscripción a comisión con correlatividades/cupo/ventana/lista de espera, cambio de comisión, y cálculo de progreso/egreso (créditos acumulados, obligatorias pendientes). **Implementada y con PR abierto**: [PR #7](https://github.com/Gabriel030/agustina-bermejo-app/pull/7).

## Contexto compartido

Las tres specs reusan la infraestructura de auth ya cerrada en Fase 1 ([[Spec - JWT y login]]): JWT, roles reales (`Role`), `@PreAuthorize` por rol según la matriz de permisos de la spec funcional (sección 3), y el patrón general de servicios/DTOs/excepciones que arrancó ahí.

## Próximos pasos

- Fase 2 completa del plan de fases queda cerrada con las 3 specs implementadas (PR #4, #5 y #7). Falta el merge de PR #7 a `develop`.
- Sigue la Fase 3 (asistencia, carga de notas, mesas de examen) — depende de que Fase 2 esté mergeada, y de la deuda técnica documentada en la spec de Inscripciones académicas: los estados `EnrollmentStatus.APPROVED/REGULAR/FAILED` que Inscripciones ya *lee* para correlatividades y progreso todavía no tienen ningún mecanismo que los *produzca*.
