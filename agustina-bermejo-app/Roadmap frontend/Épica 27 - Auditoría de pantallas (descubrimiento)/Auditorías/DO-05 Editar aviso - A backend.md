# DO-05 Editar aviso - A backend (backend hacia la pantalla)

Base: `origin/develop`. Pantalla: `frontend/src/features/announcements/pages/AvisoEditar.jsx` (ruta `/docente/mis-comisiones/:sectionId/avisos/:avisoId/editar?type=COURSE|PROGRAM`). Módulo: `backend/.../announcement/`. Ángulo A, lectura de código y `contracts/openapi.json`; no se corrió la app.

## Qué usa hoy la pantalla
- `GET /{subject|course}-sections/{id}/announcements` (lista completa, se busca el aviso con `find`): `AvisoEditar.jsx:29-30`, `hooks/useAvisos.js:8-15`.
- `GET /announcements/{id}/recipients` solo si el aviso ya salió: `AvisoEditar.jsx:47`, `useAvisos.js:17-23`.
- `GET .../audience-segments` y `POST .../audience-preview` solo si está programado: `AvisoEditar.jsx:42-46`.
- `PUT /announcements/{id}`: `hooks/useEditarAviso.js:9-10`.
- No usa `DELETE /announcements/{id}` (`AnnouncementController.java:123-127`) desde esta pantalla (vive en la lista).

## Contexto de modalidad y facturación
- Cambia por tipo de sección: comisión de carrera (`PROGRAM`, con segmentos de audiencia) vs curso suelto (`COURSE`, siempre "todo el curso"): `AvisoEditar.jsx:26-27,83,94-106`. Solo las comisiones usan segmentos.
- Sin dependencia de facturación.

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Cambiar un aviso programado a "Ahora" no hace nada: la UI muestra "Se envía ahora" pero el backend ignora `scheduledFor=null` y el aviso sale a la fecha original. Hace falta enviar ahora de verdad (o mostrar que no se puede) | Front `EnvioYCaducidad.jsx:68` (chip Ahora pone `scheduledFor: null`), `formularioDeAviso.js:29`; Back `UpdateAnnouncementService.java:79` (`Optional.ofNullable(...).ifPresent`) y `AnnouncementDispatcher` | Muy alto: la pantalla promete algo distinto a lo que pasa | Falta: `POST /announcements/{id}/send-now` (o semántica explícita de `scheduledFor=null` en el PUT) | M | Notificación masiva a alumnos; hay que reutilizar el despacho existente sin duplicar envío | Decisión: endpoint nuevo vs. reinterpretar el PUT |
| 2 | Elegir si el cambio vuelve a notificar. Hoy todo guardado de un aviso enviado re-notifica a todos (un typo molesta a toda la comisión) | Front `AvisoEditar.jsx:65,145` (texto "volver a notificar" fijo); Back `UpdateAnnouncementService.java:93-102` (publica `AnnouncementUpdatedEvent` siempre), `UpdateAnnouncementRequest.java:12-19` | Muy alto: evita spam y fatiga de notificaciones | Falta: campo `notify` (boolean) en `UpdateAnnouncementRequest` y condicionar el evento | S/M | Regresión de tests de notificación (`AnnouncementEventsNotificationListener`) | Ninguna |
| 3 | Pedir un solo aviso por id en vez de bajar y filtrar toda la lista de la sección (hoy un aviso inexistente o ajeno deja un Skeleton eterno) | Front `AvisoEditar.jsx:29-30,52-59`; Back `AnnouncementController.java` (no existe `GET /announcements/{id}`) | Medio: deep-link, rendimiento y manejo de 404/403 | Falta: `GET /announcements/{id}` | S | Bajo | Ítem 7 |
| 4 | Mostrar errores específicos del backend (aviso ya enviado, fecha programada pasada, audiencia congelada, no sos docente de la sección) en el campo correspondiente en vez de un toast genérico | Front `AvisoEditar.jsx:67-69`; Back `AlreadySent`/`CannotChangeAudience` son `ConflictException` y `ScheduledDateInThePastException` es `BadRequestException` (`announcement/exception/*.java`), `NotSectionInstructorException` | Alto: hoy una colisión (aviso enviado entre medio) se ve como error opaco | Parcial: el `apiFetch` ya expone `code` (`api/client.js:46`), pero estas excepciones no tienen código propio verificable en el contrato | S | Bajo | Épica 22 (códigos de error) |
| 5 | Validar caducidad: no permitir `expiresAt` anterior a hoy o anterior al envío; el backend lo acepta cualquiera y el aviso desaparece al instante del feed | Front `EnvioYCaducidad.jsx:108-114` (input date sin `min`); Back `UpdateAnnouncementRequest.java:17` (sin `@FutureOrPresent`), `UpdateAnnouncementService.java:76` | Medio | Falta: validación `expiresAt >= hoy` | S | Bajo | Mismo cambio en Create |
| 6 | Mostrar auditoría del aviso: quién lo creó, cuándo se creó/editó y cuántas veces se editó (el backend ya devuelve `createdBy`, `createdAt`, `updatedAt` y la pantalla no los usa) | Back `AnnouncementResponse.java:25-27`; Front `AvisoEditar.jsx:74-81` solo usa `status`/`sentAt` | Medio: contexto para co-docentes y para saber si el aviso ya fue modificado | Listo (campos); contador de ediciones Falta | S | Bajo | Ninguna |
| 7 | Detectar edición concurrente de otro docente de la misma comisión (`updatedAt` como versión optimista) | Back `UpdateAnnouncementService.java:77` setea `updatedAt` sin comparar; `UpdateAnnouncementRequest.java` no recibe versión | Medio-bajo | Falta: `If-Match`/`updatedAt` esperado y 409 | M | Bajo | Ítem 3 |
| 8 | Destinatarios con más datos (legajo ya llega; falta estado de lectura / leído por cuántos) | Back `AnnouncementRecipientResponse.java:6` (solo `studentId, file, name`), `AnnouncementRecipient.java:13-26` sin campo de lectura | Alto para el docente, pero es de producto | Falta: modelo de "leído" | L | Datos: tabla nueva y endpoint de lectura en `/me/announcements` | Ver nota B |
| 9 | Eliminar el aviso desde la edición (hoy hay que volver a la lista) con aviso de que se retira del feed del alumno | Back `AnnouncementController.java:123-127`, `DeleteAnnouncementService.java:36-38` (borra y publica `AnnouncementDeletedEvent`); Front sin botón | Bajo-medio | Listo | S | Borrado físico de un aviso ya enviado, sin papelera | Decisión: confirmar y/o soft delete |
| 10 | Mostrar al docente el cálculo real del grupo frente al congelado: en avisos enviados el segmento se explica solo con `audienceLabel` | Front `AvisoEditar.jsx:94-106`; Back `AnnouncementResponse.java:21` (solo label) | Bajo | Parcial: el snapshot de `AudienceSpec` está en la entidad pero no en la respuesta | S/M | Bajo | Ninguna |

## Top 3 por valor
1. Ítem 1 (enviar ahora un programado): la UI hoy promete algo que el backend no hace.
2. Ítem 2 (`notify` opcional al editar un enviado).
3. Ítem 4 (errores específicos) y ítem 3 (GET por id) como base robusta para la pantalla.

## Huecos de backend (lo que no existe)
- `GET /announcements/{id}`.
- Enviar-ahora de un programado, o semántica explícita de `scheduledFor=null`.
- Parámetro `notify` en `PUT /announcements/{id}`.
- Validación de `expiresAt`, versión optimista, estado de lectura de destinatarios.

## No verificado
- No se corrió la app ni los tests: el ítem 1 sale de leer `UpdateAnnouncementService.java:79` y `EnvioYCaducidad.jsx:68`, hay que confirmarlo en ejecución.
- No se leyó `AnnouncementDispatcher` ni el listener de notificaciones en detalle, ni la mecánica exacta del manejo global de excepciones (códigos de error).
- No se revisó el comportamiento de la edición de cursos sueltos más allá de lo leído en `AvisoEditar.jsx`.
