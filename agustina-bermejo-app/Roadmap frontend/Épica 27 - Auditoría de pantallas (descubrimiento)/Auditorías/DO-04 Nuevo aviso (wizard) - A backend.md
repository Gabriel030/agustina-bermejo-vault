# DO-04 Nuevo aviso (wizard) - A backend (backend hacia pantalla)

Base: `origin/develop`. Pantalla: `/docente/mis-comisiones/:sectionId/avisos/nuevo?type=PROGRAM|COURSE` -> `frontend/src/features/announcements/pages/AvisoWizard.jsx`. Módulo backend: `backend/src/main/java/com/red_escuela/backend/announcement/`. No dependiente de facturación. Modalidad de cursada: no verificada contra la nota de Épica 4; lo que sí cambia es el tipo de comisión (PROGRAM vs COURSE, ver ítem 1).

## Qué usa hoy la pantalla
- `GET /{subject|course}-sections/{id}/audience-segments` (solo PROGRAM): `hooks/useSegmentosDeAudiencia.js:11`.
- `POST .../audience-preview` con debounce 300 ms (solo PROGRAM): `hooks/usePreviewDeAudiencia.js:8-29`. Usa `count`, `totalInSection`, `label`, `hasUngradedInstances`, `students` (`AvisoWizard.jsx:46,173-176,204-207`).
- `POST .../announcements` con title, body, category, urgent, expiresAt, scheduledFor, audience (`lib/formularioDeAviso.js:22-32`, `hooks/useCrearAviso.js:9-10`).
- Longitudes 100/1000 alineadas con `CreateAnnouncementRequest.java:13-14` (`SeccionMensaje.jsx:57,73`).

## Hallazgo central
El backend ya segmenta también las comisiones de **curso**: `AnnouncementController.java:94-97,105-109` expone `/course-sections/{id}/audience-segments` y `audience-preview`, y `SectionSnapshotLoader.java:56-60` (`loadCourse`) carga notas por inscripción de curso. El wizard apaga todo eso para COURSE: no consulta segmentos ni preview (`useSegmentosDeAudiencia.js:11`, `usePreviewDeAudiencia.js:25`), salta el paso Destinatarios (`AvisoWizard.jsx:33,105-114`), fija "Todo el curso" (`:138-142`) y manda `audience: null` (`formularioDeAviso.js:30`). El docente de un curso no puede avisarle solo a quienes desaprobaron un TP ni ver cuántos alumnos alcanza.

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Segmentar avisos de cursos igual que los de carrera (por TP, parcial, final, asistencia) y mostrar el conteo de alcanzados | Back: `AnnouncementController.java:94-97,105-109`; `SectionSnapshotLoader.java:37,56-60`. Front: `useSegmentosDeAudiencia.js:11`, `usePreviewDeAudiencia.js:25`, `AvisoWizard.jsx:33,55,105-114,138-142,173`, `formularioDeAviso.js:30` | Alto: los cursos hoy solo permiten "a todos" y sin saber a cuántos llega | Listo (verificar con un caso real de curso que `availableFor` devuelva los segmentos esperados: p. ej. `ExamGradeResolver` exige `examCount() > 0`) | M (sacar las ramas `esCurso`, quitar `enabled: tipo !== 'COURSE'`, ajustar roster y textos "comisión") | Bajo-medio: cambia el flujo de cursos (hoy 1 paso); cubrir con test de curso | Ninguna |
| 2 | Mostrar errores del servidor por causa, no solo el mensaje genérico: audiencia vacía (`EmptyAudienceException`), fecha programada en el pasado (`ScheduledDateInThePastException`), segmento no disponible (`SegmentNotAvailableForSectionException`) | Back: `CreateAnnouncementService.java:52-54,81`; `AnnouncementDispatcher.java:41-46`. Front: `AvisoWizard.jsx:76-78` (solo `toast.error(error.message)`) | Medio: si el estado cambió entre la vista previa y el publicar, el docente ve un toast y no sabe qué corregir | Listo (excepciones existentes; falta confirmar cómo las serializa el handler y si `apiFetch` expone `code`) | S | Bajo | Patrón de códigos de error de Épica 24 |
| 3 | Impedir fechas inválidas antes de enviar: programación en el pasado y vencimiento anterior al envío | Back: `CreateAnnouncementRequest.java:17` (`@Future`), `CreateAnnouncementService.java:52-54`; `expiresAt` sin validación (`:62`, `CreateAnnouncementRequest.java:17`). Front: `EnvioYCaducidad.jsx:78-84,108-114` sin `min`; `AvisoWizard.jsx:52-56` solo exige que la fecha no esté vacía | Medio: hoy el error aparece recién al publicar; un `expiresAt` anterior a hoy crea un aviso ya vencido sin advertencia | Parcial: programación pasada validada, `expiresAt >= envío` no se valida en el backend | S front (atributo `min` y chequeo en `puedePublicar`) + S backend (validación) | Bajo | Ninguna |
| 4 | Avisar que el público de un aviso programado se recalcula al momento del envío y puede quedar en cero | Back: `AnnouncementDispatcher.java:49-56` (resuelve la audiencia en `dispatchScheduled`; con 0 destinatarios solo `log.warn`). Front: `lib/avisos.js:87` (`hintDePrivacidad` recibe `programado`; no leí el texto), `TiraDeConsecuencias` | Medio: el docente programa creyendo en el conteo de hoy | Parcial: el hecho existe; no hay aviso al docente si sale a cero | S (copy en tira de consecuencias) | Bajo | Gap de backend: notificar al autor cuando un programado sale a cero (ítem H1) |
| 5 | Reutilizar un aviso anterior como plantilla (título, cuerpo, categoría) | Back: `AnnouncementController.java:77-87` (lista con title/body/category) y `AnnouncementResponse.java:12-27`. Front: `hooks/useAvisos.js`, `lib/formularioDeAviso.js:34-45` (`desdeAviso` ya existe para editar) | Medio: avisos repetitivos (recordatorios de parcial) | Listo para mensaje; la audiencia no viaja (solo `audienceLabel`, sin `AudienceSpec`) | S-M (selector "Usar uno anterior" en paso Mensaje) | Bajo | Ninguna |
| 6 | Sugerir categoría según el segmento (parcial/TP -> Evaluación, inasistencias -> Recordatorio) | Front: `SeccionMensaje.jsx:25`, `formularioDeAviso.js:3-4` (`REMINDER` fijo). Back: `AudienceSegmentKey.java:3-18`, `AnnouncementCategory.java:3-9` | Bajo: ahorra un clic | Listo (regla pura de front) | S | Bajo | Ítem 1 si aplica a cursos |

## Lo que el backend tiene y es correcto que la pantalla no muestre
`AudienceStudentResponse` incluye `studentId`, `finalScores`, `absences` (`AudienceStudentResponse.java:7-14`); el roster usa las notas (`RosterSegmento.jsx:8`). No verifiqué si `absences` se muestra para `ABSENCES`; si no, es un S.

## Top 3 por valor
1. Segmentación y conteo para avisos de cursos (ítem 1).
2. Errores por causa en la publicación (ítem 2).
3. Validación de fechas en front y de `expiresAt` en backend (ítem 3).

## Huecos de backend (no existen)
- H1: sin aviso al autor cuando un aviso programado sale con cero destinatarios (`AnnouncementDispatcher.java:53-56`, solo log).
- H2: `expiresAt` sin validar contra la fecha de envío (`CreateAnnouncementRequest.java:17`).
- H3: sin adjuntos, sin borrador (los estados que usa el front son solo SCHEDULED y SENT, `lib/avisos.js:26-29`) y sin dato de lectura (`MyAnnouncementResponse` no trae leído; `AnnouncementRecipient` solo congela destinatarios).
- H4: la entrega es solo in-app (`InAppNotificationChannel`); no encontré canal de mail o push para avisos.

## No verificado
No corrí la app ni los tests. No leí `SeccionDestinatarios.jsx` ni `TiraDeConsecuencias.jsx` completos (uso de `count` por segmento y textos), ni el handler que serializa las excepciones, ni el comportamiento real de `loadCourse` con datos. No cruce con la nota de Épica 4 (modalidad); no revisé `contracts/openapi.json` más allá de confirmar las rutas (líneas 57622, 57867, 57994 y `/me/announcements` en 30550).
