---
proyecto: agustina-bermejo-app
tipo: spec técnica
épica: 10
estado: borrador v2 (10-nov), NO aprobado
---

# Spec técnica — Carga de notas de mesa de examen

Funcional: [[Spec funcional - Carga de notas de mesa de examen]]. Identificadores en inglés, cero comentarios, tests en inglés, UI en castellano.

## 1. Contexto verificado (origin/develop 95d35e228 y PR #779 rama fix/evaluation-final-single-path-and-retake)
- `ExamBoardController`: `GET /exam-boards`, `GET /exam-boards/{id}`, `GET /exam-boards/{id}/registrations` permiten PRECEPTOR, ADMINISTRATIVO, DIRECTOR y DOCENTE (docente filtrado por `requireTribunalMember`); `POST .../close`, `.../tribunal` solo PRECEPTOR/ADMINISTRATIVO.
- `ExamBoardManager.close`: rechaza CANCELED, `ExamBoard.close(now)` lanza `ExamBoardNotYetTakenException` si `now < examDate`, luego `settleRegistrations` deja REGISTERED en GRADED (hay GradeItem FINAL con score en esa mesa) o ABSENT.
- `ExamBoardRegistrationSummaryResponse` hoy: id, studentName, dni, carrera, attemptNumber, status, finalScore. No expone enrollmentId ni tipo (programa/curso), ni umbral, ni condición.
- Única vía de carga: `POST /section-enrollments/{id}/grade-items` y `POST /course-section-enrollments/{id}/grade-items` (`GradeItemController`, solo DOCENTE, una nota por llamada) con `CreateGradeItemRequest(type, sequenceNumber, weight, date, score, comments, examBoardId, reason)`.
- #779 en `GradeItemRecorder`: `requireFinalFromExamBoard` (400 FINAL_GRADE_REQUIRES_EXAM_BOARD), `validateGradeSource` (mesa SCHEDULED o 409 EXAM_BOARD_CLOSED; tribunal o NotOwnSection), `requireBoardCoversEnrollment` (misma materia y inscripción no WITHDRAWN), `auditFinalRevert` + `FinalGradeRevertAuditor` (motivo 5-500 o InvalidGradeCorrectionReasonException, auditoría FINAL_REVERT, no registra si la nota no cambia), `requireEligibleForFinalExam` (regular).
- Aprobación: `EvaluationScheme.minApprovalGrade` (`calculateWithFinal`: `ultimoFinal.score.meets(minApprovalGrade)` => APPROVED/FINAL_EXAM). Escala `Grade` 1 a 10.
- Front: ruta `preceptor/mesas-de-examen` solamente (`features/evaluation/routes.jsx`); no hay ruta docente. Existentes reusables: `GradeGridTable`, `GradeEntryCell`, `GradeCorrectionSheet/Steps`, `ChangesTable`, `UnsavedChangesGuard`, `StatusPill`, diccionario `MENSAJES_ERROR_MESA`. La regla de lint `no-raw-elements` impide planillas nuevas con `<table>`.

## 2. Decisiones
- **Endpoint en lote por mesa** (en vez de N POST de grade-items): el POST por fila no es atómico, obliga al front a elegir endpoint programa/curso por fila, y N transacciones sobre inscripciones pueden entrelazar locks (lección D-457). El lote usa una sola transacción, ordena por enrollmentId antes de bloquear y delega cada ítem en `GradeItemRecorder` (cero lógica duplicada). Los POST existentes no cambian (aditivo).
- Guardado todo-o-nada, a diferencia de la grilla de cursada (por celda): un acta a medias es un problema de negocio; la UI lo dice ("No se guardó ninguna nota: razón").
- "Ausente" explícito y reversible mientras la mesa esté SCHEDULED (decidido 10-nov).
- Reuso de `GradeGridTable` (agregar modo mesa: celda de nota + toggle Ausente, columna Resultado con `StatusPill`, `readOnly` por rol; es una extensión del componente, hoy no tiene esas columnas) y de `GradeCorrectionSheet` parametrizada por mesa; no se escribe planilla nueva.

## 3. Contrato (aditivo)
1. `GET /exam-boards/{id}/registrations`: agrega por fila `enrollmentId`, `enrollmentKind` (PROGRAM|COURSE), `priorCondition` (REGULAR|FREE), `minApprovalGrade`, `gradeItemId`, `result` (PASSED|FAILED|ABSENT|null), `locked` y `lockedReason` (opcional).
2. `PUT /exam-boards/{id}/final-grades` (solo DOCENTE del tribunal). Body `{ items: [{ registrationId, score?, absent?, reason? }] }` (score xor absent; `reason` obligatorio si la fila ya tenía FINAL con otra nota o pasa de nota a ausente). Máximo 200 items. Transacción única; locks de inscripción ordenados por id ascendente (D-457). 200: filas actualizadas. Error: se identifica la fila que falló (`registrationId`) para marcarla en pantalla.
3. ABSENT persistido: ABSENT reversible a REGISTERED mientras la mesa esté SCHEDULED; `settleRegistrations` no toca ABSENT y deja ABSENT a los REGISTERED sin FINAL.
4. `GradeItemRecorder.validateGradeSource` agrega `now >= examDate` (409 `EXAM_BOARD_NOT_YET_TAKEN`). Aplica también a los POST de grade-items.
5. FINAL de mesa cerrada: sin corrección (409 `EXAM_BOARD_CLOSED`).
6. Front: sin ruta nueva; `PreceptorMesaExamen` agrega el bloque "Alumnos anotados" con modos por rol; la columna FINAL de `TeacherGradeGrid` pasa a solo lectura con enlace "Ver mesa". `useSaveFinalGrades(examBoardId)` invalida registrations.
Actualizar `contracts/openapi.json` y `docs/api/error-catalog.md`.

## 4. Matriz de permisos
| Acción | Docente tribunal | Docente ajeno | Preceptor | Administrativo | Director |
|---|---|---|---|---|---|
| Ver planilla | sí | no (403) | sí | sí | sí |
| Cargar / marcar ausente | sí | no | no | no | no |
| Corregir con motivo | sí (mesa abierta) | no | no | no | no |
| Dar de baja | no | no | sí | sí | no |
| Cerrar acta | no | no | sí | sí | no |

## 5. Errores y mensajes (castellano)
- FINAL_GRADE_REQUIRES_EXAM_BOARD: "La nota del final se carga solo desde la mesa de examen."
- EXAM_BOARD_CLOSED: "El acta ya está cerrada: las notas quedaron firmes. Si hay un error, hablá con Dirección."
- EXAM_BOARD_NOT_YET_TAKEN: "La carga se habilita después del examen, el {fecha}."
- INVALID_GRADE_CORRECTION_REASON: "El motivo debe tener entre 5 y 500 caracteres."
- STUDENT_NOT_REGULAR / FINAL_EXAM_REQUIRES_REGULAR_STUDENT: "El alumno ya no es regular: no puede rendir."
- NOT_OWN_SECTION / NotExamBoardTribunalMember: "Solo el tribunal de esta mesa puede cargar notas."
- Lote: "No se guardó ninguna nota: {razón}" más fila marcada y opción "Quitar a {alumno} y revisar el resto".

## 6. Tests
Backend: lote feliz (programa y curso mezclados); atomicidad; motivo faltante/4/501; nota a ausente exige motivo; mesa CLOSED y CANCELED; mesa futura 409; docente ajeno; rol preceptor 403 al PUT; inscripción WITHDRAWN; ausente reversible y no consume intento; cierre deja GRADED/ABSENT; orden de locks (IT de concurrencia con dos lotes cruzados); `result` por umbral; sequenceNumber del 2.º intento. Front (Vitest): validación 1 a 10 con coma; Enter y atajo A; exclusión nota/ausente; guard de cambios; corrección en 2 pasos; modos readOnly por rol; bloqueo por estado; error de lote marca la fila.

## 7. Paquetes (≤100k tokens; todos esperan el PR #779 mergeado)
1. **MX-BE-1** (backend): extender summary de registrations; `PUT final-grades` atómico con locks ordenados (D-457); ABSENT persistido y reversible; `EXAM_BOARD_NOT_YET_TAKEN`; regla de sequenceNumber/fecha según §8; tests; openapi y catálogo. Sin dependencias salvo #779.
2. **MX-FE-1** (front, depende de MX-BE-1 en contrato): extender `GradeGridTable` modo mesa; bloque "Alumnos anotados" en `PreceptorMesaExamen`; hooks y lib de parseo; barra de cambios, revisión con `ChangesTable`, guard de salida (subir `UnsavedChangesGuard` a `components/`); tests.
3. **MX-FE-2** (depende de MX-FE-1): corrección con `GradeCorrectionSheet` parametrizada (nota o Ausente + motivo), avisos de estado por rol, `ConfirmActionDialog` de cierre con lista de quienes quedan Ausente, solo lectura por rol, columna FINAL de `TeacherGradeGrid` solo lectura con "Ver mesa"; tests.
4. **MX-QA** (depende de los tres): smoke con usuarios demo y reporte endpoint por endpoint; capturas 390 y 1440 px.

## 8. Preguntas abiertas técnicas
- sequenceNumber del 2.º intento: `ultimoFinal` = mayor sequenceNumber y la clave de ítem es (inscripción, tipo, sequenceNumber), así que repetir el número pisa el intento anterior. Propuesta: máximo + 1 calculado en backend; corrección dentro de la mesa por `gradeItemId`.
- Fecha del GradeItem: no interviene en el cálculo de FINAL; propuesta fecha de la mesa.
- Acta descargable: backlog.

## 9. Revisión de ux-advisor sobre el mockup v2 (10-nov)
Aplicados en v2: reuso de componentes reales (mapa al final del mockup), corrección en hoja de 2 pasos con opción "Marcar Ausente" (antes una nota guardada no podía pasar a Ausente), Nota y Ausente en una sola celda (a 390 px se ve el par excluyente), una sola pill por fila, umbral visible, revisión del lote con Diferencia, error de lote que marca la fila y ofrece quitarla, botón con estado "Guardando…", foco atrapado en hojas y Esc que no descarta un motivo escrito, atajo "A" para Ausente, `aria-describedby` en errores, estado "Carga abierta", cierre que dice quiénes quedan Ausente, diálogo de salida.
Pendiente para la implementación (no cubierto por el mockup HTML): `Dialog`/`Sheet` de shadcn con trap nativo; `Tooltip` enfocable en lugar de `title` (candado y botones deshabilitados) o `aria-describedby` al aviso de estado; `ColumnFilter` del repo en lugar del filtro casero (aria-expanded, Esc, aria-sort); `Idempotency-Key` en el PUT; contadores que distingan guardado de borrador; cierre de acta en 2 pasos con `ChangesTable` y bloqueado si la grilla está cargando o en error; guard de navegación con `useBlocker` (sidebar y menú móvil, no solo el botón); motivo y deshacer en "Dar de baja"; unificar el modelo de guardado con la grilla de cursada (hoy por celda) o documentar por qué difiere; verificar contraste de `.grade:disabled`.
