---
proyecto: agustina-bermejo-app
tipo: spec funcional + técnica (pantalla)
estado: borrador para revisión de Gabriel (14-nov-2026); no codificar sin mockup aprobado
fecha: 2026-11-14
---

# Spec 2 — Cambiar de comisión (Alumno)

Parte de [[Specs de implementación (14-nov) - Resumen]].

## 1. Estado verificado
- `POST /me/section-enrollments/{id}/change-section` existe (`MeEnrollmentController.java:153`), body `ChangeSectionRequest { newSectionId, reason? }`, responde 200 `SectionEnrollmentResponse`. Valida dueño, misma materia, mismo período, correlativas, ventana de inscripción, cupo, superposición horaria y que la materia no esté ya aprobada (`SubjectSectionEnrollmentService.java:206-260`). Si el destino está lleno devuelve error (`SectionFullException`), no entra en lista de espera.
- La baja propia sí tiene pantalla: `useDarmeDeBajaDeMateria` en `AlumnoMateriaDetalle.jsx:40`. El cambio no.
- **El personal sí tiene la UI**: `features/identity/components/ChangeSectionSheet.jsx` + `SectionTargetPicker` + `lib/enrollmentChanges.js` + hook `useChangeSectionCandidates`, que consume `GET /section-enrollments/{id}/change-section-candidates`.
- **Hueco de contrato:** ese endpoint de candidatas es solo `PRECEPTOR/ADMINISTRATIVO/DIRECTOR` (`StaffEnrollmentChangeController.java:32`). No existe `/me/.../change-section-candidates`. Sin él, el alumno tendría que adivinar `newSectionId`. Solo programa: no hay cambio propio para cursos (`/me` solo toca `SubjectSectionEnrollment`).

## 2. Rol y problema
Alumno de carrera. Quiere pasarse de comisión (turno, horario, cupo liberado) dentro del mismo cuatrimestre sin darse de baja y perder el lugar (la baja + reinscripción puede quedar sin cupo).

## 3. Flujo
1. Alumno entra al detalle de la materia (`AlumnoMateriaDetalle`) con inscripción `ENROLLED`/`IN_PROGRESS`.
2. Botón secundario "Cambiar de comisión" junto a "Darme de baja".
3. Sheet (bottom en móvil) paso 1: lista de comisiones candidatas con cupo ("quedan N lugares"), horarios; las no elegibles aparecen deshabilitadas con motivo traducido (`CURRENT_SECTION`, `SECTION_NOT_OPEN`, `OTHER_TERM`, `SECTION_FULL`, `SCHEDULE_OVERLAP` con la materia en conflicto).
4. Paso 2: confirmar con tabla Hoy / Nuevo (regla "pantallas de cambio en 2 pasos") y aviso: "Perdés tu lugar actual; si la nueva se llena no podemos reservártela" y "Asistencia y notas ya cargadas: confirmar con Dirección" (ver pregunta 2).
5. Confirmar -> POST. Toast, se invalida `['me','section-enrollments']`, vuelve al detalle con la comisión nueva.

## 4. Pantallas y componentes
Reutilizar tal cual los de staff: mover `ChangeSectionSheet`, `SectionTargetPicker` y `enrollmentChanges.js` a `components/`/`lib/` compartidos (regla: lo usan dos features -> sube) o exponerlos por `index.js` de identity. Agregar una prop para ocultar el campo "Motivo" (opcional para el alumno; obligatorio 10-500 solo para staff). `Stepper`, `Sheet`, `ChangesTable` (Hoy/Nuevo), `Skeleton`, `EmptyState`, `Button gradient` con `loading`. Hook nuevo `useChangeMySection` en `features/enrollment/hooks/useStudentEnrollment.js`; candidatas con hook nuevo apuntando al endpoint `/me` (ver decisión 1).

## 5. Vacíos y errores
Sin candidatas elegibles: `EmptyState` "No hay otra comisión disponible para esta materia". Ventana cerrada (`ENROLLMENT_WINDOW_CLOSED`): botón deshabilitado con tooltip. Cupo lleno por carrera de requests: toast con el error y refresco de la lista. Correlativas/baja del alumno: errores de dominio ya mapeados (`INVALID_SECTION_CHANGE`, `SECTION_SCHEDULE_OVERLAP`).

## 6. Permisos
`ALUMNO` dueño de la inscripción (404 si es ajena). Sin acceso desde otros roles por esta ruta.

## 7. Pruebas
- Dado alumno con inscripción activa y una candidata con cupo, cuando confirma, entonces 200 y el detalle muestra la comisión nueva.
- Dado candidata llena o superpuesta, entonces aparece deshabilitada con motivo y no se puede confirmar.
- Dado ventana cerrada, entonces no se ofrece la acción.
- Dado error 409 al confirmar, entonces toast traducido y lista refrescada.
- Vitest/MSW para sheet y hook; Karate ya cubre el endpoint (agregar el de candidatas `/me` si se crea).

## 8. Decisiones abiertas
1. **Candidatas para el alumno.** Recomendación: nuevo `GET /me/section-enrollments/{id}/change-section-candidates` que reutilice `ChangeSectionCandidatesFinder` con chequeo de dueño (backend S). Alternativa: armar la lista con las comisiones abiertas que ya usa `InscripcionMaterias`, pero se pierden `blockReason` y el cálculo de superposición.
2. ¿Qué pasa con asistencia ya tomada en la comisión origen? El backend marca la origen como WITHDRAWN y crea otra inscripción: **preguntar a Gabriel** si se acepta que arranque limpia (no se verificó el traspaso).
3. ¿Se limita a una vez por cuatrimestre? No hay tope en el servicio; recomendación: no agregar regla hasta que el instituto la pida.

## 9. Esfuerzo y prioridad
**M** (mover componentes + endpoint de candidatas). **Prioridad media**: autoservicio que descongestiona a Preceptoría, pero el personal ya puede hacerlo.

## 10. Paso previo
Mockup Artifact + `ux-advisor` + aprobación de Gabriel.
