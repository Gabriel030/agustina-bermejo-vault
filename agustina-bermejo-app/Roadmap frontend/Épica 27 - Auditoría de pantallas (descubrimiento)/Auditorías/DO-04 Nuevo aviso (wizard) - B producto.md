# DO-04 Nuevo aviso (wizard) - B producto

Base: `origin/develop`. Rol: DOCENTE. Ruta `/docente/mis-comisiones/:sectionId/avisos/nuevo` (`?type=COURSE` para cursos). Ángulo B: qué necesita el docente y qué soporta el backend. Rutas relativas a `frontend/src/features/announcements/` (F) y `backend/src/main/java/com/red_escuela/backend/announcement/` (B).

## Pregunta del rol
"Tengo que avisarle a un grupo de mis alumnos algo concreto (recuperatorio, TP, material), con la certeza de que les llegó y, si es urgente, que lo vieron. Y no quiero repetir el trabajo cada cuatrimestre."

## Qué ya resuelve la pantalla (para no proponerlo de nuevo)
Segmentación por situación académica (14 claves, `B/entity/AudienceSegmentKey.java:3-18`), vista previa con roster y notas (`B/dto/AudiencePreviewResponse.java:5-10`), programación (`F/components/EnvioYCaducidad.jsx:68-89`), caducidad, urgente, categoría, contador 100/1000 (`F/components/SeccionMensaje.jsx:57,73`), salida con confirmación (`F/pages/AvisoWizard.jsx:211-226`).

## Modalidad y facturación
- Modalidad de cursada: el wizard cambia por tipo de comisión (programa vs curso), no por modalidad presencial/virtual. En CURSO se saltea el paso de destinatarios y el aviso va a todo el curso (`F/pages/AvisoWizard.jsx:33,138-142`; `F/lib/formularioDeAviso.js:30` envía `audience: null`). La nota de modalidad (Épica 4, fases 1 a 4) no menciona avisos. Si una comisión es virtual/híbrida, falta una plantilla "cambió el link/aula" (ver ítem 6).
- No depende de facturación: ningún campo ni regla de avisos toca el módulo de billing (pausado).

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Saber quién leyó el aviso y reenviar solo a quien no lo vio (acuse de lectura, sobre todo en urgentes) | Front: no existe. BE: `B/entity/AnnouncementRecipient.java:28-41` solo guarda `announcement`+`student`, sin `readAt`; `B/dto/MyAnnouncementResponse.java:9-18` no trae estado de lectura; `B/controller/MeAnnouncementController.java:19-22` es solo GET | Muy alto: hoy "publicar" no prueba que el alumno se enteró; es la queja típica de docentes | Falta: `read_at` en `announcement_recipient` (migración Flyway), `POST /me/announcements/{id}/read`, contadores en `AnnouncementResponse` y en `GET /announcements/{id}/recipients` (`B/controller/AnnouncementController.java:118-121`, hoy solo `studentId,file,name`) | L (BE+alumno+docente) | Datos nuevos de estudiantes (privacidad: el docente ve quién leyó); migración | Pantalla del alumno (AL, novedades); decisión de Gabriel sobre privacidad |
| 2 | Recibir el aviso por email/push además de la campana, obligatorio cuando es urgente | `B/service/AnnouncementDispatcher.java:75` publica el evento; `notification/AnnouncementEventsNotificationListener.java:36-38` lo convierte en notificación interna. El módulo de entrega por email existe (`notification/delivery/...`) pero no verifiqué que lo use para avisos | Muy alto: sin canal externo, un aviso de "mañana se suspende" no llega a quien no abre la app | Parcial: infraestructura de email hay; falta enlazar `AnnouncementPublishedNotification` y respetar `urgent` | M | Costos/entregabilidad; Épica 25.E (push); consentimiento | Decisión de Gabriel: ¿email gratis por instituto o add-on? |
| 3 | Guardar borrador y retomarlo (hoy salir pierde todo) | `F/pages/AvisoWizard.jsx:48-51,211-226` solo confirma el descarte; `B/entity/AnnouncementStatus.java:3-6` solo `SCHEDULED, SENT` | Alto: escribir un aviso largo y perderlo por un cierre de sesión es costoso | Falta: estado `DRAFT` (migración + no resolver destinatarios al guardar; `CreateAnnouncementService.java:67` fuerza `SENT`/`SCHEDULED`) | M | Bajo; el listado de la comisión y el feed del alumno deben excluir borradores | Ítem 8 (DO-02 lista) |
| 4 | Adjuntar archivo o link (consigna del TP, material) | `F/components/SeccionMensaje.jsx` solo título+texto plano; `B/dto/CreateAnnouncementRequest.java:13-19` sin adjuntos. La categoría `MATERIAL` existe (`B/entity/AnnouncementCategory.java:7`) pero no hay dónde poner el material | Alto: la categoría MATERIAL hoy no sirve sin adjunto; el docente lo pega como texto | Falta: modelo de adjunto + almacenamiento (hay precedente en justificaciones de asistencia: `justificationAttachmentUrl`, `academicrecord/dto/StudentAttendanceResponse.java:12`) | L | Seguridad (subida de archivos, antivirus, tamaño), almacenamiento por instituto | Decisión de almacenamiento |
| 5 | Poder corregir una audiencia equivocada tras enviar, o avisar "se corrigió" | `B/usecase/announcement/UpdateAnnouncementService.java:62-64` bloquea cambiar audiencia ya enviada (`CannotChangeAudienceOfSentAnnouncementException`); la edición solo re-notifica a los mismos destinatarios (`:93-102`) | Medio: error de segmento es raro pero costoso; hoy solo se puede borrar y recrear | Parcial: se puede "agregar destinatarios" nuevos; falta caso de uso | M | Medio: reabre la regla de destinatarios congelados | Ítem 1 |
| 6 | Plantillas y "duplicar aviso" (recuperatorio, cambio de aula/link, entrega de notas) con variables | `F/lib/formularioDeAviso.js:3-12` arranca siempre vacío; no existe plantilla ni copia | Alto: los avisos de un docente se repiten cada cuatrimestre | Falta para plantillas persistentes. "Duplicar" es solo front: precarga con `desdeAviso` (`F/lib/formularioDeAviso.js:34-45`) y el listado de la comisión | S (duplicar) / M (plantillas) | Bajo | DO-02 (botón en la lista) |
| 7 | Enviar el mismo aviso a varias comisiones a la vez (el docente con 3 comisiones de la misma materia) | Rutas por una sola comisión: `B/controller/AnnouncementController.java:63-75` | Alto: docentes con varias comisiones repiten el trabajo y pueden olvidar una | Falta: endpoint que reciba lista de comisiones (reusando el use case por comisión) | M | Medio: la audiencia (segmento por notas) se resuelve por comisión; ofrecer solo segmentos comunes | DO-01 (selección) |
| 8 | Ver el efecto antes de enviar de forma clara: "esto le llega a N alumnos; M quedan fuera por no corregir" y vista previa tal como la verá el alumno | `F/components/TiraDeConsecuencias.jsx` (ya muestra alcanzados/sinCorregir, `F/pages/AvisoWizard.jsx:172-177`); no hay vista previa del alumno | Medio | Listo (datos); la vista previa es solo front | S | Bajo | - |
| 9 | Formato mínimo en el texto (negrita, listas, enlaces clicables) y más de 1000 caracteres cuando hace falta | `B/dto/CreateAnnouncementRequest.java:14` `@Size(max = 1000)`; `V66__announcement.sql` `body varchar(1000)`; texto plano en el front | Medio: los links se pegan sin formato; 1000 alcanza para la mayoría | Parcial: markdown mínimo es solo render en front+alumno; ampliar tamaño requiere migración | S (links) / M (límite) | XSS si se renderiza HTML: usar markdown sanitizado | Pantalla del alumno |
| 10 | Si un docente es suplente/compartido, saber qué avisos previos mandó otro docente de la comisión | `B/dto/AnnouncementResponse.java:25` ya trae `createdBy`; no hay filtro por docente | Bajo | Listo | S | Bajo | DO-02 |
| 11 | Respuesta del alumno (pregunta/confirmación) o canal de dudas | No existe en BE ni front | Medio: es mensajería, no aviso; 25.D1 lista "mensajería" como línea aparte | Falta (módulo nuevo) | L | Moderación, abuso, carga docente | Decisión de producto (¿se quiere chat?) |

## Top 3 por valor
1. Acuse de lectura con reenvío a quien no leyó (ítem 1): convierte "publicar" en "comunicar".
2. Canal externo (email/push) para avisos, obligatorio en urgentes (ítem 2): la infraestructura de email existe.
3. Borrador + duplicar/plantillas (ítems 3 y 6): ahorra trabajo repetido; "duplicar" es de esfuerzo S y no necesita backend.

## Huecos de backend (no existe)
- `read_at` y endpoint de lectura del alumno (`announcement_recipient` sin columnas de estado).
- Estado `DRAFT` en `AnnouncementStatus`.
- Adjuntos / links estructurados en `CreateAnnouncementRequest`.
- Alta multi-comisión; plantillas persistentes.
- Canal email/push para avisos (por confirmar: ver No verificado).

## Decisiones para Gabriel
- Privacidad de la lectura: ¿el docente ve nombre de quien leyó o solo contadores?
- Email/push de avisos: ¿incluido o add-on por instituto (modelo de venta por instituto)?
- Adjuntos: ¿dónde se almacenan (infra separada por instituto)?

## No verificado
- No corrí la app ni los tests; todo por lectura de `origin/develop`.
- No verifiqué si `AnnouncementPublishedNotification` ya dispara email o push (solo leí el listener, `notification/AnnouncementEventsNotificationListener.java:35-38`); tampoco `contracts/openapi.json`.
- No leí la pantalla del alumno que consume `/me/announcements`, así que el ítem 1 asume que no guarda estado de lectura (el DTO `MyAnnouncementResponse` no lo trae).
- Duplicados contra la tabla de la Épica 28: solo encontré I-04 (inicio del docente, "aviso rápido"); no deduplicado, pendiente de fusionar.
