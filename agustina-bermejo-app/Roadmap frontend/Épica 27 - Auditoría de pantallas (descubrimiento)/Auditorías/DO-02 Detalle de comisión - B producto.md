# DO-02 Detalle de comisión - B producto

Pantalla: `/docente/mis-comisiones/:sectionId`, `frontend/src/features/announcements/pages/DocenteComisionDetalle.jsx` (base `origin/develop`). Rol: DOCENTE. Ángulo B: qué necesita el docente y qué soporta el backend. No se corrió la app.

## Qué resuelve hoy
Cabecera con materia, comisión, estado de la config y chips de instructores (`:91-106`); tres pestañas segmentadas (`:115-121`): **Evaluación** (config de fechas y envío a aprobación, `DocenteConfiguracionEvaluacion`, solo programas), **Avisos** (tabla con alta/edición/baja y ver destinatarios, `TablaAvisos.jsx:31-140`) y **Notas** (grilla editable `TeacherGradeGrid.jsx:38`, ficha por alumno `GradeStudentSheet.jsx:81`). Comisión cerrada: avisos en solo lectura (`:70`, `:138-143`). Dos tipos: PROGRAM y COURSE (`:22`). **No hay lista de alumnos ni asistencia en esta pantalla** (el inventario dice "alumnos", pero el único listado es la grilla de notas); la asistencia vive en DO-03.

## Pregunta del docente
"¿Cómo está mi comisión hoy (quién viene mal, quién está en riesgo de libre, qué me falta cargar), puedo avisarles y cargar notas rápido?". Hoy responde "cargo notas y avisos" pero no "cómo está el grupo" ni "a quién tengo que prestarle atención".

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Resumen de la comisión arriba: alumnos inscriptos, en riesgo de libre, notas pendientes de cargar, próximo parcial | Front: `DocenteComisionDetalle.jsx:89-113` solo muestra nombre/estado. Back: roster con `atRisk` y `absenceCount` (`AttendanceController.java:199`, `RosterEntryResponse`), grilla con `condition` y columnas con fecha (`GradeGridColumnResponse`, `TeacherGradeGridResponse`) | Muy alto: es la pregunta central; hoy hay que abrir 3 lados | Listo (datos); sin endpoint único de resumen, 3 llamadas | M | Bajo | I-04 (Inicio docente) comparte datos |
| 2 | Pestaña "Alumnos / Asistencia" dentro de la comisión: riesgo de libre, % de asistencia, historial por clase | Front: ninguna; hooks existen en `attendance/hooks/useDocenteAsistencia.js:15,56,63` (roster, history, absence-report) pero se usan en DO-03. Back: `attendance/history` y `absence-report?minAbsences=` (`AttendanceController.java:243,257`) | Alto: el docente decide con asistencia y notas juntas | Listo | M (reusar componentes de DO-03) | Duplicar UI de DO-03; decidir si se fusionan | Coordinar con DO-03 |
| 3 | Alumno en riesgo visible en la grilla de notas (inasistencias, libre por faltas) y atajo "avisar a los de riesgo" | Grilla: `GradeGridTable.jsx:39-60` muestra `condition` (existe `GradeGridCondition.of(status, freeByAbsences)`), no `absenceCount`. Aviso con segmento `ABSENCES`/`TP_MISSING` existe (`AudienceSegmentKey.java`, `ParametrosDeSegmento.jsx:29`) | Alto: cierra el ciclo detectar-avisar sin 4 pantallas | Listo (segmentos); falta que el wizard reciba el segmento preseleccionado por URL (front) | S-M | Bajo | Ítem 1 |
| 4 | Avisar a un alumno o subgrupo desde la fila de la grilla ("Avisar a Pérez") | Front: no hay. Back: audiencia por segmentos y preview (`AnnouncementController.java:89-106`); no hay audiencia "alumno individual" en `AudienceSegmentKey` | Alto: caso diario (felicitar, reclamar TP) | Parcial: falta segmento/lista explícita de studentIds | M (BE+FE) | Spam si no hay límites; privacidad (aviso 1 a 1 queda en listado de la comisión) | Decisión sobre avisos individuales |
| 5 | Saber si los alumnos leyeron el aviso (leídos / total) | `TablaAvisos.jsx:18` columnas sin lectura; `AnnouncementRecipientResponse` solo studentId/file/name (`AnnouncementController.java:118`); `AnnouncementRecipient` sin `readAt` (entidad: solo announcement+student) | Alto: sin confirmación de lectura el docente reenvía por WhatsApp | Falta (campo `readAt` + endpoint/contadores; la bandeja del alumno es `MeAnnouncementController`) | M | Privacidad (mostrar quién leyó); migración | Épica 2 Novedades |
| 6 | Notificar al alumno cuando se carga o corrige una nota | Back: `NotificationType.java` no tiene tipo de nota cargada (solo avisos, asistencia, config); Front: `TeacherGradeGrid.jsx:79` solo toast al docente | Muy alto: el alumno hoy no se entera hasta entrar; patrón estándar de campus | Falta (evento `GradePublished` + tipo + preferencias de agrupado) | M | Spam al cargar 30 notas (agrupar por comisión/día); notas cargadas por error visibles | Outbox ya decidido; decisión: ¿publicar al guardar o con "Publicar notas"? |
| 7 | Estado "notas visibles al alumno / borrador" y corrección con motivo | `TeacherGradeGrid.jsx:67-86` guarda directo; `GradeItemController.java:31-45` crea sin estado de publicación | Medio-alto: evita corregir en vivo frente al alumno | Falta (estado publicado + auditoría de cambio de nota) | L | Datos académicos; reglas de acta | Ítem 6, decisión de Gabriel |
| 8 | Completitud de carga: "faltan N notas del Parcial 1" y vencimiento contra la fecha de la config | Columnas con `date` (`GradeGridColumnResponse`) y celdas vacías en la grilla; la pantalla no resume | Medio-alto: ayuda a no olvidar | Listo (calculable en front) | S | Bajo | Ítem 1 |
| 9 | Exportar grilla de notas y listado de la comisión (Excel/PDF) | Asistencia sí exporta (`AttendanceController.java:273` `attendance/export?format&scope`); en evaluation `git grep export` no devuelve nada | Medio-alto: el docente lleva su planilla y entrega actas | Parcial: asistencia lista; notas Falta (endpoint `grade-grid/export`) | M | Bajo (datos personales: solo comisión propia) | - |
| 10 | Avisos con adjuntos/enlaces (guía, TP) y plantillas ("recordatorio de parcial") | `CreateAnnouncementRequest` solo texto/categoría; categorías `MATERIAL`, `REMINDER` existen (`AnnouncementCategory.java`) sin adjunto | Medio-alto: `MATERIAL` sin archivo es contradictorio | Falta (adjuntos; almacenamiento) / plantillas front S | M-L | Seguridad de archivos, antivirus, tamaño | Épica de storage |
| 11 | Responder o recibir consultas de alumnos por comisión (mensajería/foro) | No hay mensajería (`git grep conversation` sin resultados) | Medio: expectativa de campus; hoy fuera del sistema | Falta (módulo nuevo) | L | Moderación, privacidad; candidato a add-on (25.D) | 25.D2 |
| 12 | Cabecera con horario, aula y modalidad de la comisión | `TeachingSectionResponse` solo id/tipo/nombres/término (sin aula ni horario); cabecera `:89-113` | Medio-alto: "dónde y cuándo" es lo primero | Falta/Parcial: depende de Épica 4 (horarios derivados MD-02) | M | Cambia con modalidad: virtual muestra enlace, no aula | MD-01, MD-02 |
| 13 | Tomar asistencia de hoy desde la comisión (botón directo a DO-03 con la comisión y fecha) | Front: ninguno; DO-03 tiene su propio selector | Medio: ahorra 3 clics diarios | Listo | S | Bajo | DO-03 |
| 14 | Móvil: grilla de notas con 6-9 columnas y tabla de avisos `min-w-[880px]` obligan a scroll horizontal | `TablaAvisos.jsx:86`; grilla ya tiene `GradeStudentSheet` móvil | Medio: el docente entra desde el celular a tomar lista y cargar notas | Listo | S-M (lista de tarjetas para avisos) | Bajo | - |
| 15 | Pestañas con contador/alerta (Avisos programados, Notas pendientes) y recordar la pestaña | `DocenteComisionDetalle.jsx:115-121` pestañas sin indicadores; la pestaña ya vive en `?tab=` | Bajo-medio | Listo | S | Bajo | Ítem 8 |
| 16 | Deshacer eliminación de aviso / estados de cola visibles ("se envía en 3 h, 12 destinatarios") | `TablaAvisos.jsx:118-136` borra sin deshacer; `scheduledFor` ya se muestra | Bajo-medio | Parcial (no hay papelera) | S-M | Borrado permanente | - |

## Modalidad de cursada y facturación
- Modalidad: la pantalla **debería cambiar** (ítem 12): virtual muestra enlace y asistencia por conexión; presencial muestra aula. Plan en `Épica 4 .../Modalidad de cursada/` (Fases 1-4); no verificado qué parte está en `origin/develop`.
- Facturación (pausada): no depende. Un alumno moroso sin acceso (si se reactiva) afectaría la lista de destinatarios, no la pantalla.

## Top 3 por valor
1. Ítem 1 + 3: resumen de la comisión y riesgo visible con atajo a avisar (todo con backend listo).
2. Ítem 6: notificar al alumno cuando se carga una nota (hoy no existe el evento).
3. Ítem 5: confirmación de lectura de avisos (leídos / total).

## Huecos de backend
- Evento/notificación de nota cargada y estado publicado/borrador con auditoría de cambios de nota.
- `readAt` por destinatario de aviso y contadores de lectura.
- Audiencia de aviso por alumno o lista explícita.
- Exportación de la grilla de notas.
- Adjuntos en avisos; mensajería por comisión.
- Horario/aula/modalidad en `TeachingSectionResponse`.

## Decisiones para Gabriel
- ¿Las notas se notifican al guardar o con un paso explícito "Publicar"? (ítems 6-7).
- ¿Se permiten avisos individuales y quién ve que existen? (ítem 4).
- ¿Se muestra quién leyó un aviso o solo el total? (ítem 5).
- ¿Asistencia dentro de la comisión o solo en DO-03? (ítem 2).

## No verificado
No se corrió la app ni los tests. No se leyeron `DocenteConfiguracionEvaluacion` completo ni `RosterSegmento`, ni la lógica de `GradeGridCondition`. La ausencia de `readAt`, de tipo de notificación de nota, de export de notas y de mensajería se verificó solo por `git grep`/lectura de entidades en `origin/develop` (puede existir bajo otros nombres). No se verificó qué de la Épica 4 está mergeado. No se deduplicó contra la tabla de la Épica 28 salvo cruce visual con I-04, I-07, I-08 y MD-02.
