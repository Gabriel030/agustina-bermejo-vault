---
proyecto: agustina-bermejo-app
tipo: spec funcional + técnica (pantalla)
estado: borrador para revisión de Gabriel (14-nov-2026); no codificar sin mockup aprobado
fecha: 2026-11-14
---

# Spec 1 — Cargar recuperatorios (Docente)

Parte de [[Specs de implementación (14-nov) - Resumen]]. Contrato verificado en `origin/develop` (`contracts/openapi.json` + código).

## 1. Estado verificado
- Existe `POST /grade-items/{id}/recovery` (`ExamRecoveryController.java:30`), solo `DOCENTE`, body `RecordExamRecoveryRequest { score }`, responde 201 con `GradeItemAuditResponse` (`kind: RECOVERY`, `previousScore`, `newScore`).
- Ninguna pantalla lo llama (`git grep recovery` en `frontend/src` solo da mensajes de error en `domainErrorMessages.js:242-246` y el guion de la hoja de cierre).
- Ya se muestra el resultado: la hoja de cierre (`closureColumns.jsx:44`) pinta `retakeScore` y `retakesUsed`/`retakeQuota` salen de `ClosureSheet*Response`. Falta solo la acción de cargarlo.
- Reglas del backend (`ExamRecoveryRecorder.java`): solo ítems tipo `EXAM`; el parcial tiene que estar **publicado**; un parcial se recupera una sola vez; tope por esquema (`recoveryQuota`); los TP exigidos tienen que estar aprobados antes (`CourseworkApprovalChecker`); el docente debe dictar la comisión. El recuperatorio **reemplaza** la nota (la original queda en `originalScore` y en la auditoría), recalcula la condición del alumno y marca desactualizado el pedido de egreso.
- **Hueco de contrato:** `GradeGridCellResponse` (grilla del docente) tiene `gradeItemId`, `score`, `published`, `corrected`, pero **no** `recovered`. La grilla no puede saber qué parciales ya fueron recuperados ni cuántos recuperatorios usó el alumno; la hoja de cierre sí (`retakeScore`, `retakesUsed`, `retakeQuota`).

## 2. Rol y problema
Docente. Hoy, si un alumno rinde el recuperatorio, el docente no tiene cómo cargarlo: nota publicada = bloqueada ("pedíselo a Dirección", `TeacherGradeGrid.jsx`). Hay que poder cargar la segunda nota sin pasar por la corrección del Director (que exige motivo y es otro flujo).

## 3. Flujo
1. Docente abre Mis comisiones > comisión > Notas (`TeacherGradeGrid`).
2. En una celda de parcial **publicada** aparece la acción "Cargar recuperatorio" (menú de la celda; en móvil dentro de `GradeStudentSheet`).
3. Dialog: nota actual del parcial, campo de nota (escala 1-10 como el resto), contador "Recuperatorios usados: N de M", aviso "Reemplaza la nota del parcial; la anterior queda registrada".
4. Confirmar -> `POST /grade-items/{gradeItemId}/recovery`. Toast de éxito, se invalida `teacher-grade-grid` y la hoja de cierre; la celda muestra la nota nueva con marca "Recuperatorio" y la anterior en tooltip.
5. Errores (códigos ya traducidos): `GRADE_ITEM_ALREADY_RECOVERED`, `GRADE_ITEM_NOT_RECOVERABLE`, `RECOVERY_QUOTA_EXCEEDED`, `GRADE_ITEM_NOT_PUBLISHED`, y el de TP pendientes (`PendingCourseworkException`: verificar que tenga mensaje en `domainErrorMessages.js`; si no, agregarlo).

## 4. Pantallas y componentes (components.md)
Sin pantalla nueva: extensión de `TeacherGradeGrid`/`GradeGridTable`/`GradeStudentSheet` (features/evaluation). `ConfirmActionDialog` o `Dialog` + `Input` numérico (mismo input de nota de la grilla), `Button variant="gradient"` con `loading`, `StatusPill tone="accent"` para "Recuperatorio", `toast` de sonner. Hook nuevo `useRecordExamRecovery` en `features/evaluation/hooks/` (patrón de `useGradeCorrection.js`, `apiFetch` + `invalidateQueries`). Línea de historial reutiliza `GET /grade-items/{id}/audit` solo para Director (el docente no tiene acceso: no mostrar historial al docente).

## 5. Estados vacíos y errores
Parcial sin publicar: la acción no aparece (tooltip "Publicá el parcial primero"). Cupo agotado: acción deshabilitada con el motivo. Sin conexión / 5xx: toast de error, el dialog queda abierto para reintentar. Doble envío: botón `loading` deshabilitado (el backend ya devuelve 409 si se repite).

## 6. Permisos
Solo `DOCENTE` que dicta la comisión (403 `NOT_OWN_SECTION` si no). Director/Preceptor ven el resultado, no cargan.

## 7. Pruebas (Definition of Ready)
- Dado un parcial publicado sin recuperatorio y cupo disponible, cuando el docente carga 7, entonces 201, la celda muestra 7 con marca y se invalida la grilla.
- Dado un parcial ya recuperado, entonces la acción no está disponible; si se fuerza, el 409 se muestra traducido.
- Dado cupo agotado, entonces acción deshabilitada con motivo.
- Dado TP sin aprobar, entonces mensaje de TP pendientes.
- Dado nota fuera de 1-10, entonces validación local antes de enviar.
- Karate/Bruno ya cubren el endpoint; Vitest + MSW para dialog y grilla; sin E2E nuevo.

## 8. Decisiones abiertas
1. **¿Se agrega `recovered` (y `originalScore`) a `GradeGridCellResponse`?** Recomendación: sí, es un cambio aditivo no rompiente; sin él la grilla no puede deshabilitar la acción ni marcarla. Alternativa peor: leer la hoja de cierre solo para saberlo (2 requests por pantalla).
2. ¿El alumno ve que su nota es de recuperatorio? Recomendación: sí, en `TabNotas` una marca "Recuperatorio" (requiere exponer el dato en `/me/.../grade-items`; verificar el DTO antes).

## 9. Esfuerzo y prioridad
**M** (S del front + una línea de backend para el campo faltante). **Prioridad alta**: es una operación del día a día de cierre de cuatrimestre y hoy el docente queda bloqueado; es insumo del cierre de comisión ya mergeado.

## 10. Paso previo obligatorio
Mockup en Artifact (skill `vidrio-liquido-mockup`) pasado por `ux-advisor` y aprobado por Gabriel antes de codificar.
