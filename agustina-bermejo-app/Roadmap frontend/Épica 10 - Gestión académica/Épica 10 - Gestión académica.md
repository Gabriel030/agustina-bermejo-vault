---
proyecto: agustina-bermejo-app
tipo: plan de implementación
épica: 10
estado: en curso (88 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 10 — Gestión académica

## Método

Esta épica se documenta en **Camino B** (specs por fase). Cada fase es autocontenida — un agente que implementa la Fase 10.X solo necesita leer ese documento. Las convenciones compartidas y el diagrama de dominio viven en este plan maestro; cada fase los referencia.

## Tabla de fases

| Fase | Contenido | Tipo |
|---|---|---|
| [[Fase 10.1 - Backend, dominio y gaps]] | Campos nuevos: weeklyHours/Lab, gradeMode, modalidad, level, graduationProfile, admissionRequirements, ProgramSubjectCategory, visibleInCatalog | Backend |
| [[Fase 10.2 - Frontend, banco de materias]] | CRUD de Subject (materia global) | Frontend |
| [[Fase 10.3 - Frontend, gestión de carreras]] | CRUD de Program + plan de estudios completo (obligatorias, adicionales, optativas, correlativas) | Frontend |
| [[Fase 10.4 - Frontend, oferta académica]] | Toggle visibleInCatalog en carreras y cursos | Frontend |
| [[Fase 10.5 - Frontend, gestión de cursos]] | CRUD de Course + temario (análogo a carrera, sin cohortes) | Frontend |
| [[Fase 10.6 - Frontend, cohortes de ingreso]] | Alta y listado de ProgramCohort por carrera | Frontend |
| [[Fase 10.7 - Backend+Frontend, co-requisitos]] | Materias que deben cursarse simultáneamente; nueva relación en ProgramSubject | Backend + Frontend |
| [[Spec funcional - Cierre de comisión y condición de promoción]] / [[Spec técnica - Cierre de comisión y condición de promoción]] | Cierre de comisión: planilla del docente, aprobación del Director, acta numerada (propuesta, no aprobada; depende del PR #771) | Backend + Frontend |

**Orden de dependencia obligatorio:** 10.1 → [10.2, 10.3, 10.5] en paralelo → 10.4 → 10.6 (10.6 puede ir en paralelo con 10.4) → 10.7

---

## Convenciones compartidas

- **Roles**: DIRECTOR y ADMINISTRATIVO tienen acceso completo a todas las operaciones de esta épica.
- **Identificadores**: inglés (`subjectName`, `totalCreditsRequired`). Labels del usuario: castellano.
- **Sin comentarios ni Javadoc** en código nuevo.
- **Backend**: package-by-feature + UseCase (`XxxUseCase` interface + `@UseCase XxxService implements XxxUseCase`).
- **Frontend**: hooks por recurso en `features/gestion-academica/hooks/`, páginas en `features/gestion-academica/pages/`. Usar `Button variant="gradient"` para acciones primarias. Campos de solo lectura con `Input readOnly`.

---

## Diagrama de dominio

```
Subject (banco global)
  ├── id, name, code, description
  ├── weeklyHours, weeklyHoursLab (horas teóricas + prácticas/laboratorio)
  ├── gradeMode: NUMERIC | PASS_FAIL
  ├── maxFinalExamAttempts, status
  └── Se reutiliza en múltiples programas y cursos

Program (carrera)
  ├── id, name, totalYears, price, enrollmentFeeAmount, totalCreditsRequired, totalHoursRequired
  ├── modalidad: PRESENCIAL | VIRTUAL | HIBRIDO
  ├── level: GRADO | POSGRADO | EXTENSION | DIPLOMATURA
  ├── graduationProfile (texto: perfil del egresado)
  ├── admissionRequirements (texto: requisitos de ingreso)
  ├── status: ACTIVE | INACTIVE
  └── visibleInCatalog: boolean (oferta pública)

ProgramSubject (vínculo materia ↔ carrera)
  ├── programId, subjectId
  ├── category: MANDATORY | ADDITIONAL_MANDATORY | ELECTIVE
  ├── curricularYear (null si ADDITIONAL_MANDATORY o ELECTIVE)
  ├── curricularTerm: FIRST | SECOND | ANNUAL (null si ADDITIONAL_MANDATORY o ELECTIVE)
  ├── credits, sortOrder, status, subjectRecurrence
  └── electiveGroupId (obligatorio si ELECTIVE, null en los otros)

ProgramSubjectPrerequisite (correlativa)
  ├── programSubjectId → ProgramSubject (materia que tiene la correlativa)
  ├── prerequisiteProgramSubjectId → ProgramSubject (materia que se requiere)
  ├── requirementType: PASSED_COURSEWORK (para cursar) | APPROVED (para rendir final)
  └── minGrade, notes

ElectiveGroup (banco global de grupos optativos)
  └── id, name, description

ProgramElectiveGroup (vínculo grupo ↔ carrera)
  ├── programId, electiveGroupId
  ├── minRequired (cuántas hay que aprobar en esta carrera)
  └── maxAllowed

Course (curso)
  ├── Misma estructura que Program pero sin cohortes de facturación
  ├── modalidad: PRESENCIAL | VIRTUAL | HIBRIDO
  └── visibleInCatalog: boolean

CourseSubject (vínculo materia ↔ curso)
  └── Análogo a ProgramSubject (con category cuando se agregue)

ProgramCohort (cohorte de ingreso — entidad en billing/)
  ├── programId, intake: FIRST_SEMESTER | SECOND_SEMESTER | ANNUAL
  ├── admissionStart, admissionEnd (ventana de inscripción)
  ├── cursadaStart (inicio de cursada)
  └── templateId → ProgramYearBillingTemplate
```

---

## Decisiones clave registradas

1. **ProgramSubjectCategory**: la distinción entre MANDATORY / ADDITIONAL_MANDATORY / ELECTIVE se hace explícita con un enum en Fase 10.1. Los nulos en `curricularYear` y `electiveGroup` ya existentes se mantienen como invariantes complementarios (no se eliminan cheques por nulos).

2. **weeklyHours en Subject (global)**: las horas semanales son una propiedad de la materia, no del vínculo con la carrera. Si dos carreras tienen la misma materia, tienen las mismas horas semanales.

3. **visibleInCatalog en Program/Course**: separado de `status`. Una carrera puede estar ACTIVE (tiene alumnos cursando) y no estar visible en el catálogo (no acepta nuevos inscriptos). La visibilidad la gestionan DIRECTOR y ADMINISTRATIVO.

4. **minRequired y maxAllowed**: ya existen en `ProgramElectiveGroup`. Son **por carrera**, no globales — el mismo grupo optativo puede exigir 2 materias en una carrera y 3 en otra.

5. **RequirementType ya implementado**: `PASSED_COURSEWORK` = para cursar, `APPROVED` = para rendir examen final. No requiere cambio de backend.

6. **Versionado de plan de estudios**: fuera de alcance de Épica 10. Las modificaciones al plan aplican hacia adelante. Cambios retroactivos se gestionan manualmente. Ver [[Épica 16 - Features avanzadas diferidas]].

7. **Año lectivo automático desde template**: fuera de alcance de Épica 10 (es la extensión de Épica 4 / futura Épica 11).

8. **Co-requisitos** (materias que se cursan simultáneamente): fuera de alcance de las fases 10.1-10.6. Se implementan en [[Fase 10.7 - Backend+Frontend, co-requisitos]] una vez que el CRUD del plan de estudios esté estable.

9. **Enums nuevos en Fase 10.1**: `GradeMode` (NUMERIC/PASS_FAIL), `Modalidad` (PRESENCIAL/VIRTUAL/HIBRIDO), `ProgramLevel` (GRADO/POSGRADO/EXTENSION/DIPLOMATURA). Todos en el package `academicstructure/entity/`.
