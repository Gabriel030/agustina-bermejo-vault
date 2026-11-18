---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: la que integre la Fase 3 de esta épica (Bandeja y detalle de oferta)
---

# Spec — Frontend, wizard de alta y modificación de ciclo

**Este documento es solo diseño.** Última fase de la [[Épica 4 - Oferta académica (aulas, horarios y ciclos)]]. Cablea las 4 pantallas del wizard de alta de ciclo, más el flujo de modificación de una comisión ya aprobada (que reusa los mismos pasos, precargados) y la pantalla de alta suelta de una comisión individual.

## Pantallas

### 1. Alta de ciclo · Paso 1 — Materias
Mockup: [[Alta de ciclo · Paso 1 — Materias]].
- **Flujo**: seleccionar UNA carrera (o curso) → `POST /academic-offering-cycles` (Fase 2) apenas se elige, creando el ciclo en `DRAFT` de inmediato (no se espera al final del wizard para crearlo — así el paso 2/3 ya tienen un `cycleId` real contra el cual guardar). Las carreras con un ciclo `DRAFT`/`PENDING_APPROVAL` existente se muestran bloqueadas con el motivo (`GET /academic-offering-cycles?program={id}` para chequear antes de listar como seleccionable).
- **Selección de materias**: checklist del plan de la carrera (`GET /programs/{id}/subjects`), con la opción de agregar más de una comisión por materia ("+ Agregar comisión" — cada click agrega una fila nueva vía `POST /academic-offering-cycles/{id}/sections` con la misma materia, distinta comisión).
- **Modalidad Presencial/Virtual**: solo relevante para Cursos (ver pregunta abierta de la Fase 2 de esta épica sobre si un curso agrupa una o varias comisiones) — si Virtual, se salta el Paso 3 completo y el flujo va directo de Paso 2 a Resumen.
- **Criterios de aceptación**: "Siguiente" queda deshabilitado hasta que haya al menos una comisión agregada. Cambiar de carrera después de haber agregado materias descarta el progreso del ciclo `DRAFT` actual (con confirmación) o lo deja huérfano — a decidir en la implementación, documentar el comportamiento elegido.

### 2. Alta de ciclo · Paso 2 — Profesores
Mockup: [[Alta de ciclo · Paso 2 — Profesores]].
- **Datos**: lista de `Instructor` disponibles (`GET /instructors` o el endpoint que exponga `StaffService`/`InstructorRepository` — confirmar el endpoint exacto antes de implementar) para los selectores de titular/adjunto.
- **Acción**: asignar instructor a cada comisión vía el endpoint de asignación de docentes ya existente (`POST /program-sections/{id}/instructors`, de [[Spec - Estructura académica]] — reutilizado tal cual, no hay endpoint nuevo).
- **Criterios de aceptación**: "Siguiente" queda deshabilitado mientras alguna comisión no tenga titular asignado (adjunto es opcional) — mismo chequeo que hace `enviarAAprobacion` server-side (Fase 2 de esta épica), pero validado en el frontend ANTES para no dejar que el usuario llegue al final del wizard y recién ahí se entere.

### 3. Alta de ciclo · Paso 3 — Aula y horario
Mockup: [[Alta de ciclo · Paso 3 — Aula y horario]].
- **Es el paso que se salta si la modalidad (Paso 1) es Virtual.**
- **Datos**: `GET /terms/{id}/classrooms/availability` (Fase 1 de esta épica) con el día/horario que se va fijando para la comisión seleccionada, refrescado en vivo cada vez que cambia día/horario en el panel izquierdo.
- **Acción**: al confirmar aula+día+horario para una comisión, se llama al endpoint de alta de franja horaria (`POST /academic-offering-cycles/{id}/sections/{sectionId}/schedule-slots` o el que la Fase 1/2 terminen exponiendo — confirmar contra la implementación real) que dispara `SectionConflictChecker` server-side. Si hay conflicto, el 409 con el detalle de la comisión que choca se muestra en el banner rojo del panel izquierdo (mismo patrón visual que [[Preceptor · Nueva comisión (conflicto)]]).
- **Criterios de aceptación**: no se puede avanzar a "Enviar a aprobación" mientras quede alguna comisión sin aula/horario válido (sin conflicto pendiente de resolver). El panel de aulas libres se recalcula solo para el rango de día/horario actualmente seleccionado, nunca muestra disponibilidad de un horario distinto al que se está cargando.

### 4. Alta de ciclo · Pendiente de aprobación (Resumen)
Mockup: [[Alta de ciclo · Pendiente de aprobación]].
- **Acción**: `POST /academic-offering-cycles/{id}/submit` (Fase 2) — cambia el ciclo a `PENDING_APPROVAL`.
- **Criterios de aceptación**: la tabla resumen muestra exactamente las comisiones cargadas en los pasos anteriores, sin datos inventados ni redondeados. El texto sobre apertura automática de inscripciones referencia la fecha real de `Term.enrollmentStart` del período elegido (no un texto genérico) — confirma que esa fecha ya está seteada en el `Term`; si no lo está, esta pantalla debería advertirlo en vez de prometer una apertura automática que no va a pasar.

## Flujo de modificación (reusa los mismos componentes de paso 2/3, precargados)

Se dispara desde el lápiz de una fila en [[Preceptor · Detalle de carrera (materias)]] o desde "Editar curso" en [[Preceptor · Detalle de curso]] (Fase 3 de esta épica). No es una pantalla nueva — es el mismo componente del Paso 2 y/o Paso 3, montado con los valores actuales de esa comisión precargados en los campos, y al guardar llama a `POST /program-sections/{id}/request-modification` (Fase 2) en vez de al endpoint de alta. Tras guardar, esa comisión puntual queda `pendingApproval=true` — mostrar un toast/confirmación clara de que quedó a la espera del Director, no un simple "guardado".

## Preceptor · Nueva comisión (conflicto) — alta suelta

Mockup: [[Preceptor · Nueva comisión (conflicto)]]. Es un atajo fuera del flujo de ciclo — crea UNA comisión suelta (sin `academicOfferingCycleId`, o asociada a un ciclo ya `APPROVED` como agregado posterior, a definir) usando el mismo `SectionConflictChecker`. Se implementa reusando el formulario de aula/horario del Paso 3, sin el resto del wizard alrededor.

## Verificación (cuando se implemente)

- Completar el wizard de punta a punta para una carrera con 3 materias, alguna con 2 comisiones → ciclo termina en `PENDING_APPROVAL` con todas las comisiones correctas.
- Elegir modalidad Virtual para un curso → el Paso 3 nunca se muestra, el flujo va de Paso 2 directo a Resumen.
- Provocar un conflicto de aula a propósito en el Paso 3 (dos comisiones del mismo ciclo, mismo día/horario, misma aula) → error claro, no permite avanzar hasta resolverlo.
- Modificar una comisión de un ciclo `APPROVED` → solo esa comisión queda pendiente, verificado también desde la bandeja (pantalla 1 de la Fase 3) que el resto del ciclo sigue "Aprobado · En curso".
- Cerrar el navegador a mitad del wizard y volver → el ciclo sigue en `DRAFT` con el progreso ya guardado (porque cada paso persiste contra el backend, no en estado local del navegador) — confirmar que retomar el wizard desde la bandeja lleva al paso correcto según lo ya cargado.
