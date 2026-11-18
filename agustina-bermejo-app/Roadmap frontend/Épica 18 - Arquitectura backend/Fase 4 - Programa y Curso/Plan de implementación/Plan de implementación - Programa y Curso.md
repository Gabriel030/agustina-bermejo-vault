---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: diseñado, no implementado
---

# Plan de implementación — Programa y Curso (Épica 18 Fase 4)

Índice maestro de [[Épica 18 - Arquitectura backend]] Fase 4 (propuesta G3 del
[informe](https://claude.ai/artifact/FLDmMLNzkG5LVPPuMxqN4j)).

El sistema tiene dos tipos de oferta, **carrera** (Program) y **curso** (Course). Muchas
operaciones son iguales para los dos y hoy están escritas dos veces, una por tipo. Cada
regla nueva hay que programarla dos veces, y las dos copias se desincronizan.

## Punto de partida (medido en `develop` `2983ad8`)

**14 pares de use cases gemelos:**

| Módulo | Pares |
|---|---|
| attendance (8) | `CalculateXEnrollmentAttendanceRisk`, `CancelXSectionClassSession`, `GetXSectionAbsenceReport`, `GetXSectionAttendanceHistory`, `GetXSectionClassSession`, `GetXSectionRoster`, `ListXEnrollmentAttendance`, `LoadXSectionAttendance` |
| billing (5) | `CreateAdHocInvoiceForXEnrollment`, `CreatePaymentPlanOptionForX`, `CreatePromotionForX`, `GrantScholarshipForX`, `SelectPaymentPlanForX` |
| academicstructure (1) | `SetXCatalogVisibility` |

Más lógica duplicada dentro de services: `GradeItemService` (ramas de carrera y de curso),
`AttendanceSectionAccess`, `SectionRosterBuilder` y `AttendanceRiskCalculator`. La
revisión comparó los pares con `diff`, normalizando los nombres: varios son idénticos línea
por línea y el más distinto (`SelectPaymentPlanFor*`) difiere en 26 líneas.

## Método

- **PC0:** define el patrón y lo aplica a **un** par como referencia. Un agente.
- **PC1.\<módulo\>:** aplica el patrón en un módulo. Tres agentes en paralelo
  (attendance, billing, evaluation). academicstructure (un solo par) lo hace PC0.

Cada agente lee [[Fase PC0 - Patrón de variante de oferta]] (mergeada), su sección de
[[Fase PC1 - Unificación por módulo]] y estas convenciones.

## Tabla de fases

| Fase | Qué | Agentes | Documento |
|---|---|---|---|
| PC0 | `OfferingKind` y la Strategy de variante; par de referencia `CalculateXEnrollmentAttendanceRisk` (idéntico en los dos) y `SetXCatalogVisibility` | 1 | [[Fase PC0 - Patrón de variante de oferta]] |
| PC1 | PC1.attendance, PC1.billing y PC1.evaluation | hasta 3 | [[Fase PC1 - Unificación por módulo]] |

## Convenciones

- Las de [[Plan de implementación - Modularización]]: contrato HTTP congelado (las dos
  rutas siguen existiendo; cada una llama al use case unificado con su `OfferingKind`),
  tests de caracterización intocables y propiedad de archivos por módulo.
- **No se unifican tablas ni entidades.** `ProgramEnrollment`/`CourseEnrollment` y
  `SubjectSection`/`CourseSubjectSection` siguen siendo distintas: unificarlas es un
  cambio de modelo con migración grande. Queda **descartado por ahora**, con este motivo
  escrito, y se reevalúa si aparece un tercer tipo de oferta.
- **No se fuerzan los services gemelos con lógica realmente distinta**
  (`ProgramEnrollmentService`/`CourseEnrollmentService`, `ProgramService`/`CourseService`):
  la carrera tiene años, plan, correlatividades y cohortes, y el curso no. Cada agente
  solo unifica lo que hoy es igual.

## Depende de

- [[Plan de implementación - Modularización]] completa.
- [[Plan de implementación - Dominio rico]] completa: las transiciones ya están en las
  entidades, así que la variante solo elige repositorio y entidad.
