---
tipo: auditoría (solo lectura) — ángulo B producto → backend
base: origin/develop (4-nov-2026)
pantalla: frontend/src/features/academic-structure/pages/PreceptorNuevoCiclo.jsx
---

# Nuevo ciclo — qué debería ofrecer vs. qué hay

## Hoy (wizard)
3 pasos: Período (term + carrera/curso) → Comisiones (por materia: nombre/turno, cupo, docente titular, UN día + horario + aula) → Resumen/enviar. El ciclo nace en DRAFT y se puede reanudar (`?cicloId=`).

## Backend verificado (origin/develop)
- Endpoints de ciclo: crear, listar, get, `POST /{id}/sections`, `GET /{id}/sections`, submit, approve, reject (AcademicOfferingCycleController). No hay clonar, plantilla, ni borrar/editar comisión en el ciclo desde este controller.
- Estados: DRAFT, PENDING_APPROVAL, APPROVED, REJECTED, CLOSED (borrador ya existe).
- Choque de aula: `SectionConflictChecker.checkClassroomAvailability` solo se dispara AL AGREGAR cada comisión (CreateCycleSectionService:112) y falla con SectionScheduleConflictException. Capacidad vs aula: `classroom.ensureCanHost`. Existe `GET /terms/{id}/classrooms/availability`.
- Choque de DOCENTE: no hay ningún checker (SectionConflictChecker solo mira aulas). Un docente puede quedar en dos comisiones simultáneas.
- Validación previa a enviar (SubmitCycleForApprovalService:40-52): solo "ciclo sin comisiones" y "comisiones sin docente titular". Nada de franjas, cupos, cobertura de materias.
- Feriados: `GET /holidays` existe (HolidayController); no se cruza con el calendario del ciclo.
- Lista de espera: solo hay `waitlist` en billing/enrollment (EnrollmentStatus); no hay demanda esperada por comisión/período en academicstructure.
- Modalidad (Épica 4): spec escrita el 4-nov (Plan + 4 fases), pendiente de decisiones; NADA implementado: ni `teachingMode` en Program/Course, ni SlotDelivery, ni enlace de clase. El wizard asume presencial con aula siempre, y una sola franja por comisión.

## Lista priorizada

| # | Mejora | Valor | Backend | Esfuerzo | Dependencias |
|---|---|---|---|---|---|
| 1 | Clonar ciclo anterior (mismas materias, cupos, docentes, franjas) como borrador del nuevo período | Muy alto: hoy se carga todo a mano cada período | Falta: endpoint `POST /academic-offering-cycles/{id}/clone?termId=` que reutilice CreateCycleSectionService (revalida aulas/capacidad en el nuevo term) y reporte qué no se pudo copiar | M | Term destino; reglas de choque |
| 2 | Choque de docente + panel de conflictos antes de guardar/enviar (aula y docente, incluyendo los que ya existen en otros ciclos del mismo term) | Muy alto: hoy el error aparece recién al agregar y el docente no se valida | Falta checker de docente (nuevo en SectionConflictChecker + repos de instructor-sección); aula ya existe. Agregar `GET /{id}/validation` que devuelva lista de problemas | M | Ninguna; sirve también de pre-validación del submit |
| 3 | Pre-validación enriquecida al enviar a aprobación (materias sin comisión, cupo 0, sin franjas, franjas fuera del rango del term, solapes) con lista accionable en el Resumen | Alto | Parcial: submit solo valida 2 reglas; falta endpoint de preview que acumule todo en vez de fallar en la primera | S-M | Se apoya en #2 |
| 4 | Varias franjas por comisión (hoy el wizard permite una) | Alto: comisiones reales cursan 2-3 días | Parcial: modelo tiene SectionScheduleSlot (varios slots) y ScheduleSlotRequest es lista; falta solo UI | S | — |
| 5 | Modalidad presencial/online/híbrida en el paso 2 (aula solo en presenciales, enlace, cupo vs aula condicional) | Alto (ya decidido en Épica 4) | Falta todo (Fases 1-2 de la spec); el wizard debe esperar a 3b | L | Fases 1, 2a, 2b de Modalidad; mockups ux-advisor |
| 6 | Calendario semanal visual (grilla día x hora x aula/docente) con las franjas del ciclo y las ya ocupadas | Medio-alto | Listo en lo básico: availability por term + GET sections; falta endpoint de ocupación por docente | M | #2 para docente |
| 7 | Capacidad vs demanda esperada (inscriptos del período previo, lista de espera) al fijar el cupo | Medio-alto | Falta: no hay agregado de inscriptos por comisión del term anterior ni waitlist académica | L | Clonar (#1) como fuente natural |
| 8 | Carga horaria por docente (horas semanales en el ciclo) | Medio | Falta: derivable de slots; endpoint nuevo | S-M | #2 |
| 9 | Plantillas de comisiones (turno mañana/tarde, cupo estándar) | Medio | Falta; menor si ya existe clonar | M | #1 |
| 10 | Vista previa de impacto (alumnos/horarios afectados, feriados que caen en las franjas) | Bajo-medio | Falta; `/holidays` existe | M | #6 |
| 11 | Editar/eliminar comisión dentro del borrador | Medio (higiene) | Falta endpoint en cycle controller (hay modification-request solo post-aprobación) | S | — |

## Top 3
1. Clonar ciclo anterior (#1).
2. Detección de choques de aula y DOCENTE con panel de problemas antes de enviar (#2 + #3).
3. Varias franjas por comisión + calendario semanal (#4 + #6); modalidad (#5) queda bloqueada por la spec pendiente.
