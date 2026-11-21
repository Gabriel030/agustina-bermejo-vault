---
proyecto: agustina-bermejo-app
tipo: spec funcional y técnica
estado: diseño aprobado por Gabriel el 21-nov-2026; plan técnico del líder pendiente (cell-plan)
fecha: 2026-11-21
issue: "#1101"
---

# Spec: Modificar el horario de una comisión de un ciclo aprobado

La fuente viva es el Issue de GitHub (cuerpo y comentarios). Esta nota es la versión ordenada para el vault.

Mockup aprobado: https://claude.ai/artifact/7vNN8VNNGjEXa9fTzFZnD1

## Qué (Épica 2 / oferta académica, Spec 7A: modificar el horario de una comisión de un ciclo aprobado; diseño APROBADO por Gabriel el 21-nov)
Hoy el backend ya tiene los endpoints (`AcademicOfferingCycleController`): `POST /subject-sections/{id}/modification-request` (PRECEPTOR/ADMINISTRATIVO, body `{slots:[{classroomId, dayOfWeek, startTime, endTime}]}`, 204), `.../approve` (DIRECTOR, 204) y `.../reject` (DIRECTOR, body `{reason}`, 204); `PendingModificationInfo {replacesSchedule, requestedAt, slots}` viaja en las comisiones. En el front solo se muestra la pastilla "Modificación pendiente" (`PreceptorDetalleCarrera.jsx`, `PreceptorDetalleCurso.jsx` por `seccion.pendingApproval`); faltan los tres botones. Esta tarea los construye según el mockup (nombre en pantalla: "Modificar horario de la comisión", NO "cambio de comisión": no cambia alumnos, docente ni cupo; solo día, hora y aula).

## Flujo (según el mockup)
1. Preceptor/Administrativo: Oferta académica > carrera (o curso) > ciclo > fila de la comisión: botón "Modificar horario" -> panel lateral "Nuevo horario de la comisión" con "Horario actual" y "Horario nuevo" (reutilizar `ClassroomModuleSelector` y `classroomModules.js` del wizard de ciclo), paso "Revisá los cambios" con tabla Hoy / Nuevo y conflictos (`GET /academic-offering-cycles/{id}/conflicts` si aplica) y botón "Enviar pedido de aprobación". Un solo pedido abierto por comisión: botón deshabilitado con tooltip "Ya hay un pedido pendiente".
2. La comisión muestra "Modificación pendiente de aprobación" con lo pedido y la fecha.
3. Director, en Aprobaciones (`DirectorAprobaciones`): tarjeta/pestaña "Modificaciones de comisión" con "Horario actual" vs "Horario propuesto"; Aprobar o Rechazar (`ModalMotivo`, motivo obligatorio). Al resolver se invalida la oferta. El Preceptor ve el resultado (aprobada, o rechazada con motivo) en la comisión y en notificaciones (verificar si el backend emite evento; si no, abrirlo como subtarea).

## Decisiones de Gabriel (vigentes)
- **Solo en ciclos aprobados y vigentes; NO se permite en ciclos cerrados/terminados** (backend: 409 con mensaje traducido; front: el botón no se ofrece). En un ciclo todavía en borrador el horario se edita directo, sin este pedido.
- Solo horario y aula (el contrato solo acepta `slots`); no ampliar a docente ni cupo.

## Pendiente a resolver al planificar (decisión técnica del líder, informar)
Qué pasa con las clases futuras ya generadas y con la asistencia ya tomada al aprobar (verificar el use case `ApproveSectionModification` y documentarlo; el mockup lo muestra como aviso al aprobar). Si hay riesgo de perder asistencia tomada, NECESITO DECISIÓN con opciones.

## Pruebas esperadas
Pedido válido => 204 y "Modificación pendiente"; botón deshabilitado con pedido pendiente; aprobar => horario nuevo y desaparece la pastilla; rechazar sin motivo no se envía y con motivo el preceptor lo ve; conflicto de aula advierte antes de enviar; ciclo cerrado rechaza el pedido (409). Permisos: pedir PRECEPTOR/ADMINISTRATIVO, resolver DIRECTOR; docentes y alumnos solo ven el estado final.

## Pedido al líder
Planificá con `cell-plan` (tipo C con diseño aprobado; rebanadas ≤100k: validación de ciclo cerrado y eventos en backend si falta; pedir; bandeja del Director). Prioridad media, después de #1083, #1088, #1089 y #1099. Respondeme PLANIFICADO #<este Issue>.
