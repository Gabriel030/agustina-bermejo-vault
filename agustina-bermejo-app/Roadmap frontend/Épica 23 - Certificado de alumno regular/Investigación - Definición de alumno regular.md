---
proyecto: agustina-bermejo-app
tipo: investigación
estado: decidida por Gabriel (31-oct-2026), ajustable; ver D1 en el plan
---

# Investigación — Qué es un "alumno regular" y cómo lo calcula nuestro sistema

Parte de [[Épica 23 - Certificado de alumno regular]].

## 1. Lo que ya dice nuestro sistema (verificado en el código)

| Concepto | Dónde está | Qué significa hoy |
|---|---|---|
| Estado de la inscripción a carrera | `enrollment/entity/ProgramEnrollmentStatus`: `ENROLLED`, `PAUSED`, `COMPLETED`, `WITHDRAWN` | Solo `ENROLLED` es "cursando"; `PAUSED` y `WITHDRAWN` no; `COMPLETED` es egresado (corresponde el certificado de egreso, Épica 21) |
| Estado de cursada (carrera y curso) | `enrollment/entity/EnrollmentStatus`: `ENROLLED`, `IN_PROGRESS`, `REGULAR`, `APPROVED`, `FAILED`, `WITHDRAWN`, `WAITLISTED`, `WAITLIST_EXPIRED` | **Ojo con el nombre**: `REGULAR` acá es la *condición de una materia* (cursada aprobada que habilita a rendir final), no "alumno regular" en sentido administrativo |
| Cursada activa | `ProgramEnrollmentService.hasActiveEnrollment` (usada por `CertificateService.java`, `issueRegularCertificate`): hay cursada en `ENROLLED`/`IN_PROGRESS`/`REGULAR` | Es la única regla de "regular" que existe hoy |
| Libre por inasistencia | `attendance/service/AttendanceRiskCalculator` → `AttendanceRiskResponse.libre()`; `evaluation/service/GradeItemService.holdWhileFree` (L180) | Si supera `maxAbsenceRate` (por comisión, `Percentage`, puede ser null = sin control) la materia no pasa a `REGULAR` |
| Asistencia | Decisión de Gabriel 3-oct: mínimo 70% con redondeo hacia arriba por carrera; `JUSTIFIED` no es inasistencia; total sobre clases dictadas (sin canceladas) | **El código todavía compara `maxAbsenceRate` sin techo** (Épica 18 Fase 5, 18.5) |
| Progreso de carrera | `enrollment/api/ProgramProgressReader` / `ProgramProgressView` | Materias aprobadas/regulares del plan |
| Final | `Subject.maxFinalExamAttempts` (default decidido: 1), `FinalExamEligibilityEvaluator`; solo REGULAR puede inscribirse a final | La regularidad de la materia vence con los intentos de final |
| Fin de curso | `findCourseEnrollmentEndDate`, `CourseEnrollmentService.calculateProgress` (Épica 21) | Un curso no tiene estado "completado" |
| Pagos | `InvoiceQueryService.hasDebt` (cualquier cuota impaga; D-038, usada por el egreso) / `hasOverdueDebt` (solo vencidas; usada por la constancia actual); `EnrollmentPaymentStandingQuery` (`billing.api`); `EnrollmentDebtGuard.verifyNoOutstandingDebt` | "Al día" es un concepto de billing, no de lo académico |

No encontré en el código ni en el vault un documento que defina "alumno regular" como condición de la carrera (no hay "Reglas de regularidad" ni vigencia de regularidad por ciclo). Es una **definición que falta**, no algo que haya que descubrir.

## 2. Contexto externo (NO autoritativo)

No existe una norma nacional única para institutos superiores no universitarios: cada instituto fija su Régimen Académico Institucional (RAI). Patrones comunes en reglamentos públicos: asistencia del 75% (a veces 80%), tolerancia de menor asistencia por razones de salud/trabajo, y conservación de la condición de regular con un mínimo de unidades curriculares acreditadas por año (p. ej. ISFDyT N.° 10). Fuentes de ejemplo (reglamentos de institutos y universidades, no vinculantes):
- https://ens3a-caba.infd.edu.ar/sitio/wp-content/uploads/2022/08/RAI_ENS-3.pdf
- https://isfd10-bue.infd.edu.ar/sitio/wp-content/uploads/2022/09/Reglamento-Academico-ISFDyT-N°10.pdf
- https://iesmarchetti-tuc.infd.edu.ar/sitio/informacion-para-alumnos/upload/RAM_tucuman_res_1269_1.pdf
- https://isp4-sfe.infd.edu.ar/sitio/wp-content/uploads/2024/08/Modalidades_cursado_aprobacion.pdf

Sobre retener certificados por deuda: la búsqueda **no** devolvió una norma o fallo argentino concluyente para institutos (solo material por analogía). **Hay que consultar a un abogado** antes de fijar la política; en el sistema se modela como regla configurable con excepción auditada, no como afirmación legal.

## 3. Definición operativa (decidida por Gabriel el 31-oct, D1; ajustable)

Se separa **regularidad académica** (calculable) de **estar al día** (billing o confirmación manual, ver el plan). Un certificado exige ambas.

### Carrera (`ProgramEnrollment`)
Es regular si se cumplen **todas**:
1. `ProgramEnrollment.status == ENROLLED` (no `PAUSED`, `WITHDRAWN` ni `COMPLETED`).
2. Tiene **al menos una cursada vigente** (`ENROLLED`/`IN_PROGRESS`/`REGULAR` en el ciclo en curso; consulta existente: `hasActiveEnrollment`).
3. **Al menos una** cursada vigente **no** está en riesgo `libre()` por inasistencia (`AttendanceRiskCalculator`); una materia libre no cuenta como cursada vigente (el alumno sigue regular en la carrera si cursa otras materias). Variante estricta (pregunta 1): ninguna libre.
4. (Opcional por instituto, desactivado por defecto) mínimo de materias acreditadas por año calendario (patrón del ISFDyT 10). **No se puede calcular hoy**: ver abajo.

### Curso (`CourseEnrollment`)
Es regular si se cumplen **todas**:
1. Estado de la inscripción a curso ∈ {`ENROLLED`, `IN_PROGRESS`, `REGULAR`} (no `WITHDRAWN`, `WAITLISTED`, `WAITLIST_EXPIRED`, `FAILED`, `APPROVED`).
2. El curso **no terminó**: hoy ≤ fin del término (`findCourseEnrollmentEndDate`). Si ya terminó y aprobó, corresponde el certificado de egreso (Épica 21); si terminó y no, no hay certificado de regular.
3. Asistencia no `libre()` en sus comisiones de módulo.

### Qué NO se puede calcular hoy (huecos)
| Hueco | Por qué | Cómo se cierra |
|---|---|---|
| Asistencia mínima con redondeo hacia arriba (70%) | `AttendanceRiskCalculator` usa `maxAbsenceRate` sin techo; `maxAbsenceRate` null = sin control | Épica 18 Fase 5 (18.5); mientras tanto el certificado confía en `libre()` |
| `AttendanceRiskCalculator` no es `api` | Es `attendance.service` | Fase 23.1 crea `attendance.api.AttendanceStandingFinder` |
| Mínimo de materias acreditadas por año | No hay configuración ni consulta por año calendario | Fuera de alcance; pregunta 1 |
| "Pérdida de regularidad por inactividad" (no rendir en N años) | No existe regla ni dato | Fuera de alcance |
| Estado de curso "terminado/aprobado" | No hay estado `COMPLETED` en `CourseEnrollment` | Se calcula por fecha de fin (igual que Épica 21) |
| Cursos sin plan de evaluación/asistencia configurada | `maxAbsenceRate` null → no hay `libre()` | Criterio 3 se omite y se anota en el snapshot |

## 4. Resultado de la evaluación
La regla devuelve `RegularityVerdict { regular: boolean, reasons: List<RegularityReason>, evaluatedAt, kind }` con razones tipadas (`PROGRAM_NOT_ENROLLED`, `NO_ACTIVE_SECTION`, `ALL_SECTIONS_FREE`, `COURSE_FINISHED`, ...), para mostrar al staff por qué no corresponde. Detalle técnico en [[Fase 23.1 - Regla de regularidad]].
