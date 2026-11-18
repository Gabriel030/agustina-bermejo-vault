# Auditoría P-L5-1 - AD-04 Gestión académica (lista) + AD-05 Wizard de materia

Fecha 5-nov. Base: `origin/develop` tras `git fetch`. Solo lectura: no se corrió la app ni los tests. Paquete de [[27-A Lotes L4-L6]]. Prefijo propio: `L5A-xx` (no se usa `APR-xx`, que ya ocupan P-L4-1 y P-L4-2). Coordinar con [[Auditoría P-L4-2]] (rechazo con motivo) y [[Auditoría P-L6-3 Menú por rol]] (ítem "Banco de materias" del Director). P-L5-1 va antes que P-L4-6 (DI-07).

## Alcance leído
- `frontend/src/features/academic-structure/pages/AdministrativoSubjects.jsx` (480 líneas) y `AdministrativoSubjectWizard.jsx` (484), más sus tests (`AdministrativoSubjects.test.jsx`: 1 caso; `AdministrativoSubjectWizard.test.jsx`: 6 casos).
- `hooks/useSubjects.js`, `routes.jsx:25-27,35`, `docs/context/frontend.md` (Formularios, Tablas) y backend `SubjectController.java`, `CreateSubjectRequest.java`, `SubjectResponse.java`.
- No leídos: `Stepper.jsx` completo (solo `aria-current` y `disabled`, líneas 50-53), `RejectionReasonNotice.jsx`, `DirectorSubjectReview.jsx`. Hooks de carreras y cursos solo para ver nombres.

## Lo que está bien (verificado)
Textos de usuario en castellano; no hay edición inline; hay carga (`Skeleton`), error y vacío en cada lista (`AdministrativoSubjects.jsx:97-105`); sección y pestaña viven en la URL (`:399-400`); códigos de error del backend traducidos (`Wizard.jsx:29-37`) y probados; el código se bloquea al aprobar (`:147`, test `:121`); el motivo de rechazo se ve en la lista (`:76`) y en el wizard (`:150`).

## Hallazgos

| ID | Sev. | Evidencia | Hallazgo y cambio concreto | Mockup |
|---|---|---|---|---|
| L5A-01 | Alta | `Wizard.jsx:471-483`, `:342`, `:377-380` | Con `/gestion-academica/:id` inexistente (404) o con error de red, `useSubject` queda en error, no hay rama `isError` y se monta `WizardForm` con `existingSubject` indefinido: pantalla titulada "Editar materia" con campos vacíos y, al guardar, hace `POST /subjects` (crea una materia nueva). Agregar rama de error/no encontrada (`EmptyState` + volver al banco) antes de montar el form. Test faltante. | No |
| L5A-02 | Alta | `hooks/useSubjects.js:60-73` (hooks), `AdministrativoSubjects.jsx:16-22` (pestaña "Inactivas"); grep: ningún consumidor fuera del hook | `useDeactivateSubject` y `useActivateSubject` existen y el backend los habilita a ADMINISTRATIVO y DIRECTOR (`SubjectController.java:65-74`), pero ninguna pantalla los usa: la pestaña "Inactivas" no se puede llenar ni vaciar desde la UI. Agregar acción "Dar de baja" / "Reactivar" con diálogo de confirmación en el wizard (pasos aprobada/inactiva) y en la fila. Decisión: ¿qué pasa con las materias inactivas que ya están en planes y comisiones? (verificar backend). | Sí (chico) |
| L5A-03 | Alta | `routes.jsx:25-27` vs `:35` | El Director solo tiene `gestion-academica` apuntando a `DirectorSubjectReview` (pendientes); no ve el banco ni puede abrir una materia activa/inactiva, aunque el backend le permite activar/desactivar. Y el menú lo llama "Banco de materias" (ver P-L6-3, matriz del Director). Definir: ¿el Director tiene vista de banco de solo lectura con las mismas pestañas? Coordinar con P-L4-6. | Sí |
| L5A-04 | Media | `Wizard.jsx:288-300`, `:43-47` | `INACTIVE` se mapea a `approved` y el paso 4 muestra "Materia activa ... está activa en el banco" para una materia inactiva (dato falso). Mapear `INACTIVE` a un estado propio con texto "Materia inactiva" y el botón de reactivar (L5A-02). Test faltante. | No |
| L5A-05 | Media | `Wizard.jsx:443`, `:413-422`, `:198-211` | Con la materia en `PENDING_APPROVAL` los campos siguen editables pero "Guardar" queda deshabilitado sin explicación: se puede tipear y perder los cambios. Pasar los pasos a solo lectura (`disabled`) con aviso "Está en revisión de dirección" y, en el paso de aprobación, mostrar quién la envió y cuándo (el DTO no los trae: `SubjectResponse.java`, requiere backend). | No (aviso) |
| L5A-06 | Media | `Wizard.jsx:443`, `:103-111` | El botón "Guardar" se deshabilita por validez sin decir qué falta; el paso 1 no marca el campo inválido y el único feedback de error es un toast. Mostrar mensajes por campo y un resumen de lo faltante (el Stepper ya recibe `stepValidity`). Regla de `frontend.md:180-182`: wizards multi-paso con React Hook Form + Zod; este usa `useReducer` manual. Migrar a RHF+Zod con las reglas del DTO (`code` 1-4, `weeklyHours` >= 0, `maxFinalExamAttempts` > 0, `CreateSubjectRequest.java`). | No |
| L5A-07 | Media | `Wizard.jsx:369-373`, backend `UpdateSubjectRequest` | `description.trim() \|\| undefined` y campos numéricos vacíos como `undefined`: si el backend ignora los nulos en el PUT (patrón `Optional.ofNullable().ifPresent`), no se puede vaciar una descripción ni quitar el intento máximo. No verificado en backend; probar y, si es así, enviar `null` explícito o documentar. | No |
| L5A-08 | Media | `AdministrativoSubjects.jsx:91-95,308-311,343-346`, `:62-65` | Búsqueda con `toLowerCase()` sin normalizar tildes ("matematica" no encuentra "Matemática"); la bandeja del Director usa buscador normalizado (ver P-L4-2). Reutilizar la misma utilidad. El texto buscado no está en la URL. Test faltante. | No |
| L5A-09 | Media | `AdministrativoSubjects.jsx:107-113,331-337,366-372` | Sin paginación, orden ni filtros: se renderizan todas las filas de materias, carreras y cursos. Para el banco (crece con los años) hace falta tabla (`components/ui/table`, `frontend.md:288`) con columnas código, nombre, horas, calificación, estado, ordenable, con filtros estilo Excel por estado/calificación y paginación cliente como en la bandeja de excepciones. Cruza con Épica 28 V-12 (paginación visible). | Sí |
| L5A-10 | Media | `Wizard.jsx:407,457`, `AdministrativoSubjects.jsx:402-410` | "Volver al banco" y "Ver banco" navegan a `/gestion-academica` sin `?tab=`: al guardar un borrador se vuelve a "Activas" y no se ve lo recién creado. Navegar a `?section=materias&tab=<estado>`; además `setSearchParams({ section })` borra `tab` al cambiar de sección. Salir con cambios sin guardar no pide confirmación (Stepper y botón los descartan). | No |
| L5A-11 | Media | `AdministrativoSubjects.jsx:171-193,238-260` | "Retirar del catálogo" se ejecuta con un clic, sin confirmación, y el error se traga (`:204-206` con comentario "toast shown globally", no verificado). Retirar afecta a alumnos que están viendo la oferta. Diálogo de confirmación con nombre y consecuencias; `toast.error(describeError(err).message)` explícito (`frontend.md:196`). La pestaña solo permite retirar; no hay forma de publicar desde aquí (no está en el listado de acciones). | Sí (chico) |
| L5A-12 | Media | `Wizard.jsx:123`, `:157-163`, `:217-221`, `AdministrativoSubjects.jsx:445` | Accesibilidad: `<label>` sin `htmlFor` y `Input`/`Select` sin `id` (el test busca por placeholder, `Wizard.test.jsx`); el asterisco de obligatorio no tiene `aria-required`; el buscador solo tiene placeholder, sin `aria-label`; el aviso de rechazo no es `role="alert"`; hints en 11px (`:128`). Asociar label/control en `FieldGroup`. | No |
| L5A-13 | Baja | `Wizard.jsx:151,174` | `grid-cols-2` fijo: en mobile los campos quedan angostos. Usar `grid-cols-1 sm:grid-cols-2`. Hay un `<div />` vacío de relleno (`:165`). | No |
| L5A-14 | Baja | `Wizard.jsx:23,198-211,213-241` | El paso se llama "Dictado y evaluación" pero no tiene datos de dictado (solo calificación e intentos), y "Detalle programático" es un único campo `description`. Renombrar a "Evaluación" o decidir si faltan contenidos/bibliografía (pregunta de producto). | Sí si se agregan campos |
| L5A-15 | Baja | `Wizard.jsx:133-144` | `RejectionNotice` local duplica `components/RejectionReasonNotice.jsx` (existe en la misma feature, no se leyó). Reusar. | No |
| L5A-16 | Baja | `AdministrativoSubjects.jsx:49-53` | `TEACHING_MODE_LABELS` local ('Virtual' para `ONLINE`) en la lista de cursos. Al implementar MD-01 (Épica 28 §3.7) centralizar el mapa (lo usan alumno, preceptor y administrativo) para que no diverjan. Las materias no tienen modalidad (`SubjectResponse.java`): MD-01 no cambia este wizard. | No |

## Tests faltantes
- `AdministrativoSubjects.test.jsx` tiene un solo caso (pestaña de rechazadas). Faltan: búsqueda, error y vacío por lista, secciones carreras/cursos/oferta, "Retirar del catálogo" (éxito y error), navegación a detalle y botones "Nuevo".
- Wizard sin casos para: id inexistente (L5A-01), materia pendiente (L5A-05), inactiva (L5A-04), carga con Skeleton, `INCOMPLETE_SUBJECT` al enviar, reenvío de rechazada, intentos máximos inválidos.

## Modalidad y Épica 28
Modalidad (MD-01/02/03): sin impacto en materias; solo el mapa de etiquetas (L5A-16). Relación con existentes: L5A-09 con V-12 (paginación visible), L5A-05/10 con Q-08 (borradores y rechazos retomables, hoy para ciclos), L5A-02 y L5A-03 sin entrada previa. Sección propuesta para Épica 28 §3.12 (L5) con prefijo `L5A-`; no editada en este paquete.

## Top 3
1. L5A-01 (el 404 crea una materia nueva), 2. L5A-02 (baja y reactivación inexistentes en la UI), 3. L5A-03 (el Director no ve el banco).

## Preguntas para Gabriel
1. ¿El Director debe tener vista del banco completa (L5A-03)?
2. ¿Qué ocurre al dar de baja una materia que está en un plan o en comisiones vigentes (L5A-02)?
3. ¿Se agregan campos al detalle programático o se renombra el paso (L5A-14)?

## No verificado
Backend de `UpdateSubjectRequest` y de baja con dependencias; `Stepper.jsx` completo, `RejectionReasonNotice.jsx`, `DirectorSubjectReview.jsx`; el toast global de errores de mutación; que no exista otra pantalla que use `useActivateSubject` (grep en `frontend/src` sobre `origin/develop`, sin resultados fuera del hook); render real, contraste y foco.
