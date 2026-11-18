---
proyecto: agustina-bermejo-app
tipo: spec funcional
épica: 10
estado: borrador v2 (10-nov), NO aprobado; decisiones de Gabriel cerradas; abiertas en §6; depende de PR #779 sin mergear
---

# Spec funcional — Carga de notas de la mesa de examen

Técnica: [[Spec técnica - Carga de notas de mesa de examen]]

## 1. Qué resuelve y para quién
El PR #779 hace que la nota FINAL solo se cargue desde una mesa (`examBoardId` obligatorio). Verificado en `origin/develop`: ninguna pantalla carga ni corrige la nota final desde una mesa (`PreceptorMesaExamen.jsx` lista anotados y cierra el acta; la columna FINAL de la grilla del docente es hoy el único lugar y #781 la deshabilita). Sin esta pantalla, mergear #779 deja a la institución sin forma de cargar finales.
Mockup v2: https://claude.ai/artifact/X65U9fvTB2pDaVxS3pRzfs (NO aprobado).

## 2. Decisiones de Gabriel (10-nov, definitivas)
1. Carga el **docente del tribunal**, dentro de la pantalla de mesas existente (`PreceptorMesaExamen`) como bloque "Alumnos anotados". Preceptor, administrativo y director: solo lectura. El cierre del acta sigue donde está (preceptor/administrativo). La columna FINAL de la grilla de la comisión queda solo lectura ("Se carga desde la mesa de examen").
2. No se carga antes de la fecha de la mesa: 409 `EXAM_BOARD_NOT_YET_TAKEN`, mensaje claro y controles deshabilitados con el motivo visible.
3. "Ausente" se persiste antes de cerrar y es reversible mientras la mesa esté abierta (SCHEDULED). Al cerrar, quien no tiene nota queda Ausente igualmente.
4. Nota con decimales y coma (7,5), escala 1 a 10. Aprueba con nota >= `EvaluationScheme.minApprovalGrade`; el umbral se muestra en pantalla.
5. Sin corrección del Director sobre un FINAL cerrado (bloqueado). La corrección con motivo (5 a 500 caracteres, auditoría FINAL_REVERT) la hace el docente mientras la mesa está abierta.

## 3. Flujos
1. Docente abre la mesa desde la lista (ya filtrada por tribunal). Ve encabezado con estado, umbral y la planilla "Alumnos anotados".
2. Mesa abierta y examen tomado: escribe notas (Enter baja a la fila, "A" marca Ausente) o marca Ausente. Barra "N cambios sin guardar" con "Revisar y guardar": hoja con Alumno / Hoy / Nuevo / Diferencia; el lote se guarda completo o no se guarda ninguno.
3. Si el guardado falla: mensaje "No se guardó ninguna nota: razón", se marca el alumno que falló, los cambios siguen en pantalla y se ofrece quitar esa fila y revisar el resto.
4. Nota ya guardada: ícono de lápiz abre hoja de 2 pasos (1. Datos: nueva nota o "Marcar Ausente" + motivo 5 a 500; 2. Confirmar: Hoy / Nuevo / Diferencia). Auditoría FINAL_REVERT.
5. Mesa abierta pero examen no tomado: planilla visible, controles deshabilitados, aviso "La carga se habilita después del examen, el {fecha}".
6. Preceptor/administrativo: misma planilla en solo lectura, "Dar de baja" por alumno y "Cerrar acta" (diálogo: "N sin nota quedan Ausente. No consume intento. No se puede deshacer"). Director: solo lectura.
7. Mesa cerrada o cancelada: sin edición, aviso con fecha y motivo.
8. Salir con cambios sin guardar: diálogo de confirmación.

## 4. Reglas de negocio
- Un solo final regular por materia; solo alumnos regulares rinden (`RegularStudentForFinalExamPolicy`). Alumno que perdió la regularidad: fila bloqueada, pill "No regular".
- Ausente no consume intento; solo cuentan intentos con nota. Al cerrar, cada REGISTERED pasa a GRADED o ABSENT.
- `ExamBoard.close` exige fecha ya pasada. FINAL bajo mesa cerrada: bloqueado.
- Motivo 5 a 500 solo al pisar un FINAL existente (incluye pasar de nota a Ausente); nota 1 a 10.
- Solo el tribunal carga (docente ajeno: 403).
- Nota y Ausente son excluyentes por fila; una fila con nota guardada se cambia solo por la corrección con motivo.

## 5. Criterios de aceptación
- Docente del tribunal, mesa abierta con examen tomado, guarda 12 notas: se guardan las 12 o ninguna, con razón y borradores intactos.
- Cambiar un FINAL guardado sin motivo o con 4 caracteres: no avanza; el contador dice "Mínimo 5 caracteres".
- Mesa futura: ningún input habilitado y se ve el motivo con fecha.
- Mesa CLOSED/CANCELED: ningún input habilitado y se ve el motivo.
- Alumno con nota y otro Ausente: al cerrar quedan GRADED y ABSENT; uno sin nada queda ABSENT.
- Aprobado/Desaprobado/Ausente/Pendiente/No regular se leen por texto, no solo por color; una sola pill por fila.
- 390 px: planilla con scroll horizontal y columna Alumno fija, sin cards; sin scroll horizontal de la página.

## 6. Fuera de alcance
Corrección del Director post cierre; final libre; acta PDF; notificaciones al alumno.

## 7. Preguntas abiertas
1. **`sequenceNumber` del FINAL del 2.º intento.** Evidencia (`GradeItemRecorder` en #779): el ítem se busca por (inscripción, tipo, sequenceNumber) y si existe se trata como corrección; `ultimoFinal` es el de mayor sequenceNumber y los intentos usados son `finales.size()`. Con el mismo número, el 2.º intento pisaría al 1.º y exigiría motivo. Propuesta: el backend calcula `sequenceNumber = máximo existente de FINAL en la inscripción + 1` (1 si no hay) y el cliente nunca lo envía; la corrección dentro de la misma mesa reutiliza el ítem enlazado a la inscripción de mesa (`gradeItemId`). Confirmar.
2. **Fecha del GradeItem.** `applyData` usa `request.date()`; para FINAL el cálculo usa sequenceNumber, no la fecha (la fecha solo ordena parciales en LAST_ATTEMPT). Propuesta: fecha de la mesa (`examDate`), asignada por el backend. Confirmar.
3. ¿Acta descargable al cerrar? Propuesta: backlog.
4. Alumno que perdió la regularidad con nota o Ausente ya persistidos: ¿se muestra la fila bloqueada sin tocar lo guardado? Propuesta: sí.
5. "Dar de baja" desde esta planilla: ¿pide motivo y permite deshacer? Hoy el mockup solo confirma.
6. Atajo "A" para Ausente y reglas de teclado: confirmar con el docente real.
