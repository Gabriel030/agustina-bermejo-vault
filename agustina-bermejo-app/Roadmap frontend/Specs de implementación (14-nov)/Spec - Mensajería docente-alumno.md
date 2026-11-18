---
proyecto: agustina-bermejo-app
tipo: spec (funcional + técnica en una nota)
estado: borrador para revisión de Gabriel (14-nov-2026); bloqueada por la decisión de producto de la sección 13
fecha: 2026-11-14
esfuerzo: L
prioridad: P3 (recomendado: diferir; entregar solo "consulta a la comisión" si se decide hacer algo)
---

# Mensajería docente-alumno (hilos por comisión)

Índice: [[Indice]]. Relacionadas, sin duplicarlas: los **avisos a comisiones** ya implementados (módulo `announcement`) y [[Épica 13 - Segmentación y campañas]] (comunicación masiva segmentada, cuya spec está en curso aparte). Esta nota no define envíos masivos ni segmentación: eso se resuelve allá.

> Nota de verificación: el pedido menciona "la spec de comunicación masiva ya en curso". En el vault encontré solo la Épica 13 (estado "a definir") y las notas de auditoría de pantallas; no encontré una spec con ese nombre. Referencio la Épica 13 y los avisos existentes; si la spec en curso vive en otro lugar, hay que enlazarla.

## Paso previo obligatorio

`ux-advisor` + mockup aprobado por Gabriel (Artifact) antes de codificar. Una pantalla de conversación tiene decisiones de usabilidad no triviales (estados no leído, adjuntos, moderación).

---

# Parte A — Funcional

## 1. Problema

El alumno no tiene canal para preguntarle algo al docente dentro del sistema: los avisos son de una sola vía (docente a comisión, con confirmación de lectura). Las consultas terminan en WhatsApp personales o en correo, fuera del control del instituto y sin rastro. El inventario del 14-nov lo marca ausente ("mensajería directa entre alumno y docente, foros o chat").

## 2. Usuarios

Alumno y Docente (participantes). Preceptor y Director (moderación y consulta). Administrativo no participa.

## 3. Flujo

1. El alumno entra a una comisión suya y toca "Consultar al docente".
2. Escribe asunto y mensaje (con adjunto opcional) y envía. Se crea un hilo entre ese alumno y los docentes de esa comisión.
3. El docente lo ve en su bandeja "Consultas" (con contador de no leídas) y responde. El alumno recibe una notificación en la campana (canal APP ya existente) y, si lo habilitó, un correo.
4. Cualquiera puede cerrar el hilo; el docente lo cierra al resolver. El alumno puede reabrirlo dentro de un plazo.
5. Moderación: el preceptor o el Director pueden ver un hilo denunciado, ocultar un mensaje y suspender la mensajería de un alumno a un docente, siempre con motivo auditado.
6. Retención: los hilos se archivan al cierre del período y se borran según la política de retención (ver sección 9).

## 4. Alcance mínimo vs completo

- **Mínimo ("consulta a la comisión"):** hilo alumno-docente por comisión, solo texto, sin adjuntos, sin chats entre alumnos, el docente responde y cierra, notificación en la campana, denuncia con moderación básica, retención fija.
- **Completo:** adjuntos (PDF/JPG con tope de tamaño), correo opcional por mensaje, plantillas de respuesta, preguntas frecuentes por comisión, mensajes del docente a un alumno puntual (hoy solo por avisos segmentados), foros por comisión, indicadores de tiempo de respuesta.
- **Explícitamente no recomendado:** chat en tiempo real (WebSocket), mensajes entre alumnos, mensajería con menores sin visibilidad del tutor.

## 5. Criterios de aceptación

- Dado un alumno inscripto a la comisión X, cuando envía una consulta, entonces el docente titular y los docentes asignados de X la ven y nadie más (ni docentes de otras comisiones ni otros alumnos).
- Dado un alumno no inscripto (o dado de baja) en X, entonces no puede abrir hilos nuevos en X.
- Dado un hilo cerrado, entonces el alumno puede reabrirlo solo dentro del plazo configurado.
- Dado un mensaje denunciado y ocultado por el preceptor, entonces deja de verse para los participantes y queda registrado quién y por qué.
- Dado un alumno suspendido para mensajería, entonces no puede enviar, y el motivo es visible para él.
- Dado un adjunto fuera de tipo o de tamaño permitido, entonces se rechaza con mensaje claro.
- Dada la fecha de retención cumplida, entonces los hilos se archivan y luego se eliminan por el job, dejando solo el registro de moderación.

## 6. Fuera de alcance

Comunicación masiva y segmentada (Épica 13 y avisos), WhatsApp y SMS, chat en vivo, videollamadas, bots.

---

# Parte B — Técnica

## 7. Contexto verificado (`origin/develop` 536254ea0)

- Módulo `announcement`: entidades `Announcement` (título, cuerpo de hasta 1000 caracteres, categoría, urgencia, `audienceSpec`, estado, programado, enviado), `AnnouncementRecipient`; job `ScheduledAnnouncementDispatchJob`; lectura del alumno `GET /me/announcements` y confirmación `POST /me/announcements/{id}/read` (`announcement/controller/MeAnnouncementController.java`). Es difusión de una vía.
- Notificaciones: módulo `notification` con unas 80 clases de evento, campana `GET /me/notifications`, canales `APP` y `EMAIL` (`identity/entity/NotificationChannel.java`), envío por Brevo SMTP (`application.properties`), preferencias por persona. Se reutiliza para avisar de mensajes nuevos.
- Adjuntos: el flujo de justificaciones guarda comprobantes PDF/JPG (`attendance/controller/AttendanceJustificationController.java:38` sirve el adjunto) y hay `CertificateFileStore` para archivos; hay precedente de almacenamiento de archivos, no se verificó el tope de tamaño vigente.
- Quién es docente de una comisión: `SubjectSectionInstructor`; los docentes consultan sus comisiones con `GET /me/teaching-sections` (`MeTeachingSectionController.java:24`).
- Auditoría: `audit_log` (V243, V246) con CHECK de acciones y entidades; ampliarlo requiere migración.
- Retención por job diario existe para identidad (inventario 2.1).
- Arquitectura: los módulos se ordenan en capas y `announcement` está por encima de `graduation` y por debajo de `notification`. Un módulo de mensajería nuevo debería vivir al lado de `announcement` (mismas dependencias), no dentro de él.

## 8. Decisiones

| # | Decisión | Motivo |
|---|---|---|
| M1 | Nuevo módulo `messaging`, hermano de `announcement`, dependiente de `academicstructure`, `enrollment` e `identity` por sus `api` | No mezclar comunicación bidireccional con difusión unidireccional |
| M2 | Un hilo pertenece a (comisión, alumno); los participantes docentes se derivan de la asignación vigente de la comisión, no se copian | Si cambia el docente, el hilo sigue visible para el nuevo |
| M3 | Notificar por el mecanismo existente de eventos de dominio (`DomainNotificationEvent`), con un evento nuevo `MessageReceivedNotification` | Reuso de campana, correo y preferencias |
| M4 | Sin tiempo real: lectura por consulta y refetch al foco | Evitar infraestructura (WebSocket, broker). Decisión vigente: no hay broker externo |
| M5 | Cada mensaje es inmutable; la moderación solo oculta (`hiddenAt`, `hiddenBy`, `hiddenReason`), nunca edita ni borra | Evidencia ante reclamos |
| M6 | Los adjuntos pasan por el mismo almacenamiento de archivos que las justificaciones, con tipos y tope fijos y verificación del contenido real | Un solo camino de subida a mantener y auditar |
| M7 | Tope de volumen: máximo 200 mensajes por hilo y 20 mensajes por hora por alumno | Evita abuso sin necesidad de moderación avanzada |

**Patrón:** *Aggregate Root* `MessageThread` (DDD táctico) con sus `Message` como entidades internas; las reglas (quién puede escribir, hilo cerrado, plazo de reapertura, tope) viven en el agregado. Se eligió porque las invariantes cruzan los mensajes (estado del hilo, límites). Adicionalmente *Policy* para "puede escribir" (`ThreadWritePolicy`), siguiendo el estilo de Policies ya usado en `billing`.

## 9. Modelo de datos y endpoints

Migración nueva (numerar tras V246, verificando `origin/develop` y `origin/master`):

```
message_thread(id, section_kind, subject_section_id, course_section_id,
               student_id, subject, status OPEN|CLOSED|ARCHIVED, created_at, closed_at, version)
message(id, thread_id, author_person_id, body varchar(2000), created_at,
        hidden_at, hidden_by_person_id, hidden_reason, attachment_ref)
message_thread_read(thread_id, person_id, last_read_message_id)
messaging_suspension(id, student_id, instructor_id null, reason, created_by, created_at, lifted_at)
```

Restricción `exactly one section` análoga a `chk_schedule_slot_exactly_one_section` (V62). Índices por `(student_id, status)` y por sección.

Endpoints (alumno resuelto del JWT, nunca de la URL):

```
POST /me/message-threads                       alumno crea (comisión, asunto, cuerpo)
GET  /me/message-threads                       alumno lista
POST /message-threads/{id}/messages            participante responde
GET  /message-threads/{id}                     participante o moderador
POST /message-threads/{id}/close | /reopen
GET  /me/teaching-message-threads              docente: bandeja
POST /messages/{id}/report                     denuncia
POST /messages/{id}/hide                       PRECEPTOR, DIRECTOR (con motivo)
POST /students/{id}/messaging-suspension       PRECEPTOR, DIRECTOR (con motivo)
```

Retención: job diario que archiva hilos cerrados luego de N días y borra los archivados luego de M meses (propuesta: archivar a los 60 días del cierre del período, borrar a los 12 meses; confirmar con el asesor legal del instituto). Los registros de moderación se conservan.

## 10. Seguridad y privacidad

- Acceso al hilo: el alumno dueño, los docentes de esa comisión y los moderadores. Pruebas de acceso cruzado obligatorias.
- Menores de edad: el sistema ya registra responsable y fecha de nacimiento. Recomendación: para menores, el tutor tiene visibilidad de lectura de los hilos o la mensajería directa queda deshabilitada hasta decidir (pregunta abierta).
- Adjuntos: lista blanca de tipos, escaneo del contenido real (no solo la extensión), nombre de archivo normalizado, descarga con `Content-Disposition` y sin ejecución; mismo criterio que los comprobantes de asistencia.
- Texto: escapar al renderizar (no HTML), sin enlaces autoabiertos; con CSP estricta (Épica 30) no hay `unsafe-inline` que ayude a un ataque.
- Limitación de tasa por usuario (patrón de `LoginRateLimiter`/`RequestRateLimitFilter`).
- Datos personales de la conversación: base legal y plazo de conservación a confirmar con el instituto (Ley 25.326 de protección de datos personales de Argentina; no verificado el criterio concreto de cada jurisdicción).
- Las notificaciones por correo no incluyen el cuerpo del mensaje, solo "tenés una consulta nueva".

## 11. Rendimiento

Bandeja del docente: consulta por sección con índice `(subject_section_id, status)` y contador de no leídas por `message_thread_read`; presupuesto p95 menor a 200 ms con 100 hilos abiertos por docente. Sin polling: refetch al foco y contador en el mismo endpoint de notificaciones (no abre otra petición). Volumen esperado bajo (cientos de mensajes por día en un instituto de 5.000 alumnos).

## 12. Cómo se prueba

- `studentOpensThreadOnlyInOwnActiveSection`, `onlySectionInstructorsAndModeratorsReadThread`, `instructorReplacementKeepsThreadVisibleToNewInstructor`, `withdrawnStudentCannotOpenThread`, `closedThreadReopensOnlyInsideWindow`, `hiddenMessageNotVisibleToParticipantsButAuditable`, `suspensionBlocksSending`, `rateLimitBlocksFloodingStudent`, `attachmentWithDisallowedTypeRejected`, `retentionJobArchivesThenDeletesKeepingModerationRecord`, `emailNotificationDoesNotLeakBody`.
- Front: bandeja, hilo, estados (vacío, error, cargando), reabrir.
- ArchUnit sin violaciones nuevas.

## 13. Esfuerzo, prioridad y preguntas abiertas

**Esfuerzo: L** (módulo nuevo, moderación, retención, adjuntos y dos pantallas). **Prioridad P3:** el informe de mercado no lo lista entre las funciones esperadas ni diferenciales de los proveedores argentinos (se resuelve con avisos y email), tiene el mayor costo operativo de moderación y riesgo con menores, y el docente ya puede avisar a la comisión. Recomendación: no hacerlo antes de salir a producción; si se pide, entregar solo el "mínimo".

| Pregunta | Recomendación |
|---|---|
| ¿Hacerlo o diferir? | Diferir; si un instituto lo exige, hacer el mínimo |
| ¿Menores? | Deshabilitar para menores hasta definir visibilidad del tutor |
| ¿Quién modera? | Preceptor y Director |
| ¿Adjuntos en el mínimo? | No |
| ¿Plazos de retención? | 12 meses; confirmar con el instituto |
| ¿Dónde está la spec de comunicación masiva en curso? | Enlazarla desde esta nota cuando se confirme su ubicación |
