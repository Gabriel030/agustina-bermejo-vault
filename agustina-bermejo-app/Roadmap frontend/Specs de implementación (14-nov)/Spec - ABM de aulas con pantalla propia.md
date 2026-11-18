---
proyecto: agustina-bermejo-app
tipo: spec (funcional + técnica en una nota)
estado: borrador para revisión de Gabriel (14-nov-2026)
fecha: 2026-11-14
esfuerzo: S
prioridad: P2 (ganancia rápida)
---

# ABM de aulas con pantalla propia

Índice: [[Indice]]. Relacionada: [[Épica 4 - Oferta académica (aulas, horarios y ciclos)]].

## Paso previo obligatorio

`ux-advisor` + mockup aprobado por Gabriel (Artifact) antes de codificar. La pantalla es chica, pero la regla de "todo diseño pasa por ux-advisor" no tiene excepciones.

---

# Parte A — Funcional

## 1. Problema

Hay aulas en la base y un selector de aulas al armar la oferta, pero **no hay una pantalla para administrarlas**: el personal no puede ver la lista completa, renombrar un aula, corregir su capacidad ni reactivar una desactivada. Hoy solo se puede crear y desactivar por API. Si se equivoca el nombre o la capacidad, no hay forma de corregirlo desde la app.

## 2. Usuarios

Preceptor y Administrativo (crear, editar, desactivar, reactivar). Director: ver y, según la pregunta 1, también editar.

## 3. Flujo

1. Entra a "Aulas" (dentro de Oferta académica, o como entrada propia del menú).
2. Ve la lista con nombre, capacidad, estado y cuántas comisiones la usan en el período vigente; filtra por activas/inactivas y busca por nombre.
3. Crea un aula (nombre y capacidad).
4. Edita nombre o capacidad. Si baja la capacidad por debajo de la de una comisión que la usa, el sistema lo rechaza y lista las comisiones afectadas.
5. Desactiva un aula: si tiene comisiones activas o propuestas de modificación pendientes, se rechaza y se muestra cuáles (regla ya vigente).
6. Reactiva un aula inactiva.
7. Abre la ocupación semanal del aula (ya existe el componente) desde la fila.

## 4. Alcance mínimo vs completo

- **Mínimo:** lista, alta, edición de nombre y capacidad, desactivar, reactivar, enlace a ocupación.
- **Completo:** atributos del aula (sede, piso, equipamiento, accesibilidad), baja definitiva si no tiene historial, importación masiva de aulas, mapa de sedes.

## 5. Criterios de aceptación

- Dado un aula "Aula 3" con capacidad 30, cuando el Preceptor la renombra a "Aula 3A", entonces se guarda y las comisiones que la usan siguen asociadas.
- Dado un nombre ya usado por otra aula, entonces se rechaza con mensaje claro (el nombre es único).
- Dado un aula usada por una comisión de 28 plazas, cuando se baja la capacidad a 25, entonces se rechaza y se nombra la comisión.
- Dado un aula con comisiones activas, cuando se desactiva, entonces se rechaza y se listan (comportamiento actual, ahora visible en pantalla).
- Dada un aula inactiva, cuando se reactiva, entonces vuelve a aparecer en el selector de la oferta.
- Dado un rol sin permiso (Docente), entonces no ve la entrada de menú ni accede por URL.
- Todos los textos en castellano y la lista accesible por teclado.

## 6. Fuera de alcance

Reserva de aulas para eventos, aulas virtuales, inventario, sedes múltiples.

---

# Parte B — Técnica

## 7. Contexto verificado (`origin/develop` 536254ea0)

- **Controller:** `academicstructure/controller/ClassroomController.java` expone `POST /classrooms` (PRECEPTOR o ADMINISTRATIVO), `GET /classrooms` (cualquier autenticado), `POST /classrooms/{id}/deactivate` (PRECEPTOR o ADMINISTRATIVO), `GET /terms/{id}/classrooms/availability` y `GET /classrooms/{id}/occupancy` (PRECEPTOR, ADMINISTRATIVO, DIRECTOR). **No hay edición ni reactivación.**
- **Entidad:** `academicstructure/entity/Classroom.java`: `id`, `name` (único), `capacity`, `status` (`StatusType` ACTIVE por defecto) y `ensureCanHost(seats)` que lanza `SectionCapacityExceedsClassroomException`.
- **DTOs:** `ClassroomResponse(id, name, capacity, status)`, `CreateClassroomRequest(@NotBlank name, @NotNull @Min(1) capacity)`.
- **Casos de uso existentes** en `academicstructure/usecase/classroom/`: `CreateClassroom`, `ListClassrooms`, `DeactivateClassroom`, `GetClassroomAvailability`, `GetClassroomOccupancy`. La desactivación delega en `academicstructure/service/ClassroomDeactivator.deactivateClassroom`, que rechaza con `ClassroomInUseException` (lista de comisiones) si hay slots de comisiones activas o propuestas de modificación pendientes.
- **Tablas:** `classroom` (`V62`, `uk_classroom_name`), `section_schedule_slot.classroom_id` (FK, índice `(classroom_id, day_of_week)`) y `section_modification_proposal_slot.classroom_id` (`V167`).
- **Mesas de examen:** `ExamBoard.classroom` es **texto libre**, no clave a `classroom` (`ExamBoardResponse` devuelve `String classroom`). Renombrar un aula no se refleja en mesas ya creadas.
- **Frontend:** `features/academic-structure/hooks/useClassrooms.js` (`useClassrooms`, `useClassroomsAvailability`, `useClassroomOccupancy`), componentes `ClassroomModuleSelector.jsx`, `ClassroomAvailabilityPicker.jsx`, `ClassroomWeekOccupancy.jsx`. **No hay página de ABM ni mutaciones** (el hook solo lee). No hay entrada de menú de aulas en `roleMenu.js`.
- Arquitectura: todo vive en `academicstructure`; casos de uso nuevos van en `usecase/classroom/`, sin `@Transactional` propio (lo abre el especialista, regla R10) y con excepciones de dominio por caso.

## 8. Decisiones

| # | Decisión | Motivo |
|---|---|---|
| A1 | Agregar `PUT /classrooms/{id}` y `POST /classrooms/{id}/reactivate` en el mismo controller, con casos de uso nuevos `UpdateClassroomUseCase` y `ReactivateClassroomUseCase` | Simetría con lo existente, cero módulos nuevos |
| A2 | La regla "capacidad no menor a la de una comisión que la usa" vive en un especialista `ClassroomCapacityGuard`, reusando el criterio de `Classroom.ensureCanHost` | Una sola regla de capacidad |
| A3 | `GET /classrooms` no cambia de contrato; se agrega `GET /classrooms/summary` con el conteo de comisiones por aula en el período | No romper a los consumidores actuales (selector de oferta) |
| A4 | No se hace baja física: solo inactiva y reactiva | Hay historial de ocupación y claves foráneas |
| A5 | No se migra `ExamBoard.classroom` a clave en esta spec; queda como deuda declarada | Alcance: cambio de modelo con migración de datos; ver pregunta 3 |

**Patrón:** sin patrón nombrado: código directo de CRUD con casos de uso por operación, que es la convención del repo (`docs/context/backend.md`). La regla de capacidad se reutiliza como especialista compartido, no como jerarquía.

## 9. Modelo de datos y endpoints

Sin migración (nombre, capacidad y estado ya existen). Solo si se agrega el conteo por período: consulta sobre `section_schedule_slot` con índice ya existente por aula.

```
PUT  /classrooms/{id}            {name, capacity}   PRECEPTOR, ADMINISTRATIVO (y DIRECTOR según pregunta 1)
POST /classrooms/{id}/reactivate                     igual
GET  /classrooms/summary?termId=                     lista con usedBySections
```

Errores nuevos: `ClassroomNameAlreadyExistsException` (409), `ClassroomCapacityBelowSectionsException` (409, con lista), `ClassroomNotInactiveException` (409). Hoy el nombre duplicado en `POST /classrooms` lo resuelve la restricción única de la base; se verificará que devuelva 409 con mensaje legible y no un 500.

Frontend: página `features/academic-structure/pages/PreceptorAulas.jsx` (una sola para los tres roles), mutaciones en `useClassrooms.js`, diálogo de alta/edición. Componentes a usar (`docs/context/components.md`): tabla con filtros como el resto de listas, diálogo de formulario, `EmptyState`, `Skeleton`. A verificar contra `components.md` al armar el mockup; si falta alguno, se justifica como componente nuevo. Rutas y menú: sumar la entrada en `roleMenu.js` y el `moduleGating` no aplica (no es facturación).

## 10. Seguridad y privacidad

Sin datos personales. Autorización con `@PreAuthorize` como los endpoints vecinos. Auditoría de cambios de capacidad o nombre en `audit_log` es opcional (la tabla restringe acciones por CHECK; sumar acciones exige migración); recomendado no hacerlo en el mínimo.

## 11. Rendimiento

Lista de unas pocas decenas de aulas; sin paginación. Conteo por período con una consulta agregada sobre `section_schedule_slot` por aula (índice `(classroom_id, day_of_week)`). Presupuesto: menos de 100 ms.

## 12. Cómo se prueba

- Backend: `renameKeepsSectionsAssociated`, `duplicateNameRejectedWith409`, `capacityBelowSectionNeedRejectedListingSections`, `deactivateWithActiveSectionsRejected` (ya existe), `reactivateInactiveClassroom`, `reactivateActiveClassroomRejected`, `teacherCannotEditClassroom`, `inactiveClassroomNotOfferedInAvailability`.
- Front: alta, edición con error de capacidad, reactivar, filtro, estado vacío, permisos de menú.
- Contrato: actualizar OpenAPI y tests de contrato (endpoints nuevos son aditivos, no rompen).

## 13. Esfuerzo, prioridad y preguntas abiertas

**Esfuerzo: S** (2 casos de uso, 1 especialista, 1 pantalla). **Prioridad P2:** el informe de mercado no lo destaca, pero corrige una carencia operativa concreta (no se puede corregir un aula mal cargada), es barata y de bajo riesgo. Buena candidata para el hueco entre entregas grandes.

| Pregunta | Recomendación |
|---|---|
| ¿El Director puede crear y editar aulas? | Hoy solo Preceptor y Administrativo escriben; recomiendo mantenerlo y que el Director solo vea |
| ¿Menú propio o dentro de Oferta académica? | Pestaña dentro de Oferta académica para no engrosar el menú |
| ¿Se migra `ExamBoard.classroom` a clave? | No ahora; abrir tarea de deuda aparte (Deuda técnica y gaps de QA) |
| ¿Atributos extra (sede, equipamiento)? | No en el mínimo |
