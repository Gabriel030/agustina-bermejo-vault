---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: la que integre la Fase 1 de la Épica 1 (Login y autenticación)
---

# Spec — Docente, tomar asistencia

**Este documento es solo diseño.** Cablea [[Docente · Tomar asistencia]] contra el backend existente. Es la única pantalla del rol Docente mockeada hasta ahora — el resto de las responsabilidades de Docente descriptas en la conversación de diseño (cargar notas, setear fecha de parciales, definir notas de finales) **no tienen mockup todavía** y quedan fuera de esta spec; se documentan como pendiente de mockup, no como implementación implícita.

## Contexto verificado

- `POST /program-sections/{id}/attendance` y `POST /course-sections/{id}/attendance` (`AttendanceController.java:38,48`) — alta de asistencia en lote para una comisión, un día.
- `POST /attendance/{id}/justify` (línea 58) — justificar una asistencia puntual. Este es el endpoint que hoy es exclusivo de Preceptor/Docente según `RF-PR-08` (no de Alumno — ver nota en [[Alumno · Asistencia]] sobre por qué esa pantalla no tiene este botón).
- `GET /section-enrollments/{id}/attendance/risk` y `GET /course-section-enrollments/{id}/attendance/risk` (líneas 76/82) — endpoint de riesgo por inasistencias, ya existe, no está en el mockup actual pero puede sumarse como indicador visual sin trabajo de backend.

## Pantalla

### Docente · Tomar asistencia
Mockup: [[Docente · Tomar asistencia]].
- **Datos**: necesita el listado de alumnos de una comisión puntual, para un día puntual — verificar el endpoint exacto de "roster de una comisión" (`SubjectSectionEnrollmentService`/`CourseSubjectSectionEnrollmentService` deberían tener un `listarPorComision` o similar; si no existe un GET dedicado, se arma con lo que devuelva la comisión). **Punto a verificar contra código antes de implementar** — no está confirmado en esta spec.
- **Acción**: `POST /program-sections/{id}/attendance` (o `course-sections` según corresponda) con el estado (Presente/Tarde/Ausente/Justificada) por alumno, guardado en lote — un solo request con la lista completa, no N requests por alumno.
- **Criterios de aceptación**: el guardado en lote es atómico desde la perspectiva del usuario — si falla, ningún alumno queda marcado a medias (mostrar error y dejar la grilla editable tal como estaba, no un estado parcial confuso). El selector de comisión + fecha determina qué roster se carga; cambiar cualquiera de los dos recarga la grilla desde cero (sin mezclar datos de una comisión/fecha con otra).

## Explícitamente fuera de esta fase

- Cargar notas, setear fecha de parciales/finales, rúbricas — sin mockup todavía, requiere una ronda de diseño de UI antes de poder especificarse. Ver [[Spec - Docente, configuración de evaluación y mesas]] (Fase 5 de esta épica) — confirma que además del mockup, falta el gap de autorización de backend (`SubjectSectionController`/`ExamBoardController` no aceptan `DOCENTE`).
- Enviar recordatorios a alumnos — mencionado en la conversación de diseño como posible responsabilidad de Docente, sin mockup ni decisión de producto confirmada.

## Verificación (cuando se implemente)

- Tomar asistencia de una comisión con 0 alumnos matriculados → estado vacío explícito, no error.
- Guardar asistencia para el mismo día dos veces → confirmar con el backend si sobrescribe o rechaza (comportamiento no verificado en esta spec, chequear `AttendanceService` antes de asumir).
- Justificar una asistencia ya marcada Ausente → refleja el cambio de estado inmediatamente en la grilla.
