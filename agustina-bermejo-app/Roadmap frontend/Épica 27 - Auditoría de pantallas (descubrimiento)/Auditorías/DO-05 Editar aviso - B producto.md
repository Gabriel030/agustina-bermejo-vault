---
proyecto: agustina-bermejo-app
tipo: auditoría de pantalla (descubrimiento, solo lectura)
pantalla: DO-05 Editar aviso (`/docente/mis-comisiones/:sectionId/avisos/:avisoId/editar`)
angulo: B (usuario/producto hacia backend)
fecha: 2026-11-04
base: origin/develop
---

# DO-05 Editar aviso - B producto

Parte de [[Épica 27 - Auditoría de pantallas (descubrimiento)]]. Pantalla a la mitad de presupuesto (comparte componentes con DO-04 wizard). Insumo: 25.D de [[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]].

## 0. Cómo funciona hoy
- Ruta registrada en `frontend/src/features/announcements/routes.jsx:11`. Página: `pages/AvisoEditar.jsx`.
- No hay endpoint "obtener aviso por id": la página baja **toda la lista de avisos de la comisión** y busca el id en el cliente (`AvisoEditar.jsx:29-30`, `hooks/useAvisos.js:8-15`).
- Dos modos según estado: **programado** (se puede cambiar destinatarios, fecha, mensaje; `AvisoEditar.jsx:83-92`) y **enviado** (destinatarios congelados; solo mensaje, categoría, urgencia, caducidad; `:93-108`). Para enviados, guardar **vuelve a notificar a todos** (`:65`, `:145`; backend `UpdateAnnouncementService.java:93-102`).
- Cursos sueltos (`COURSE`) no eligen destinatarios (`:98-100`).

## 1. Qué necesita el docente en esta pantalla
"Corregí un error o cambié un dato (fecha de parcial, aula) en un aviso ya publicado, sin spamear a mis alumnos ni dejar a unos con la versión vieja; y si el aviso está programado, lo ajusto o lo adelanto." Referencias de mercado (Classroom, Moodle, Canvas): corregir sin renotificar, ver quién lo leyó, aviso de "editado" visible.

## 2. Ítems priorizados

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Elegir si el cambio **renotifica** o es una corrección silenciosa (hoy guardar un enviado siempre re-notifica a todos, incluso por una tilde) | Front: `AvisoEditar.jsx:64-65,145`; Back: `UpdateAnnouncementService.java:93-102` (publica `AnnouncementUpdatedEvent` siempre), `UpdateAnnouncementRequest.java:12-19` (sin campo) | Muy alto: evita ruido y pérdida de confianza en los avisos; el docente hoy evita corregir | **Falta**: campo `notify` (boolean, default true) en `UpdateAnnouncementRequest` y en `UpdateAnnouncementCommand`; saltear el `publishEvent` si es false | S front / S back | Cambio de contrato (openapi); el alumno igual verá `updatedAt` nuevo | Ninguna. Decisión de producto: default |
| 2 | Que "Ahora" funcione para un aviso programado (adelantar el envío): hoy el chip manda `scheduledFor: null` y el backend lo ignora, queda programado con la fecha vieja sin avisar | Front: `EnvioYCaducidad.jsx:68`, `formularioDeAviso.js:29`; Back: `UpdateAnnouncementService.java:78-80` (`ifPresent`: null no cambia) | Alto: es un defecto funcional visible (el botón promete algo que no hace) | **Falta**: acción "enviar ahora" (`POST /announcements/{id}/send-now`) que reutilice el dispatcher del job (`ScheduledAnnouncementDispatchJob`, `AnnouncementDispatcher`) | M | Congelado de destinatarios al enviar; evitar doble envío con el job | Ítem 7 (cancelar) comparte endpoint de transiciones |
| 3 | Aviso de "editado" visible para el alumno ("Editado el 3/11 14:05") y, opcional, resumen de qué cambió | Back: `MyAnnouncementResponse.java` ya trae `updatedAt`; entidad `Announcement.java:98-99` | Medio-alto: sin esto, el alumno no distingue aviso corregido de uno nuevo | Parcial: `updatedAt` existe; **falta** historial de versiones (tabla `announcement_revision`) si se quiere "qué cambió" | S (solo marca) / M (historial) | Datos: guardar texto previo, retención | Pantalla del alumno (fuera de DO-05) |
| 4 | Detalle de lectura: quién lo vio / quién no (y reenviar solo a los que no lo abrieron) | `AnnouncementRecipient.java:32-40` (solo `id, announcement, student`: **no hay estado de lectura**); `AnnouncementRecipientResponse` (studentId, file, fullName) | Alto: es la pregunta número uno del docente tras publicar | **Falta**: `read_at` en recipient, endpoint de marcado desde el alumno, columna en `/announcements/{id}/recipients`, y agregado "leídos/total" | M (back + front de ambas puntas) | Privacidad (mostrar lectura individual): definir con Gabriel; migración Flyway: mirar último número en develop y master | Pantalla alumno AL-* y campana |
| 5 | Evitar pisar cambios ajenos / de otra pestaña: aviso editado por dos pestañas, gana la última sin advertencia | `Announcement.java:48` (`@Column version` existe pero no sale en `AnnouncementResponse.java:12-27` ni se exige en el PUT); `AvisoEditar.jsx:38-40` (carga una sola vez) | Bajo-medio: un solo autor por aviso (solo el docente de la comisión), pero comisiones con varios docentes sí chocan | **Parcial**: la versión existe en entidad; falta exponerla y devolver 409 con mensaje claro | S | Mensaje de error genérico hoy (`:68`) | Ninguna |
| 6 | Pantalla robusta ante aviso inexistente o ajeno: hoy un id inválido queda en skeleton infinito (no hay estado "no encontrado") | `AvisoEditar.jsx:52-59` (`!aviso` renderiza Skeleton para siempre); `useAvisos` no distingue lista vacía de error | Medio: enlaces viejos o aviso eliminado en otra pestaña | Parcial: `GET /announcements/{id}` **Falta** (también evita bajar toda la lista, `AvisoEditar.jsx:29`); `AnnouncementNotFoundException` ya da 404 | S | Ninguno | Ítem de endpoint por id |
| 7 | Cancelar el envío programado sin borrar (o pausarlo) y eliminar el aviso desde esta misma pantalla | Eliminar existe en la lista (`hooks/useEliminarAviso.js`) pero no en `AvisoEditar.jsx:134-147`; `DELETE /announcements/{id}` `AnnouncementController.java:123-127` | Medio | Eliminar: **Listo**. Pausar/cancelar programado: **Falta** (estado `CANCELLED`/`PAUSED` en `AnnouncementStatus`) | S (eliminar) / M (estado) | Eliminar un enviado borra el aviso al alumno: confirmar con diálogo | Ítem 2 |
| 8 | Vista previa "así lo verá el alumno" (con urgencia y categoría) antes de guardar | `SeccionMensaje.jsx:17-95` / `TiraDeConsecuencias.jsx` (solo cuenta alcanzados) | Medio | No requiere backend | S | Ninguno | Reutilizar tarjeta del alumno |
| 9 | Adjuntar archivo o enlace (guía, PDF del parcial) y negrita/listas básicas en el cuerpo (hoy texto plano, 1000 caracteres) | `SeccionMensaje.jsx:75-82`; `Announcement.java:66-67` (`body` 1000) | Medio-alto, pero es producto nuevo, común con DO-04 | **Falta** (almacenamiento de archivos; ver 25.D, no existe módulo de archivos verificado) | L | Seguridad de archivos, tamaño, antivirus | Decisión de producto; auditar en DO-04 |
| 10 | Plantillas y "duplicar aviso" a otra comisión (mismo parcial en 3 comisiones) | No existe | Medio | **Falta** (crear a varias secciones: hoy `POST` es por sección, `AnnouncementController.java:63-75`) | M | Destinatarios distintos por comisión | DO-04 |

## 3. Modalidad de cursada y facturación
- **Modalidad (Épica 4)**: el aviso es por comisión, no cambia con la modalidad. En cursos sueltos se oculta la elección de destinatarios (`AvisoEditar.jsx:83`). Si se agrega cursada a distancia, un aviso de cambio de aula (categoría `SCHEDULING`) debería ofrecer enlace en vez de aula: no cubierto.
- **Facturación (pausada)**: no depende.

## 4. Decisiones para Gabriel
1. Default del ítem 1: ¿re-notificar o silencioso por defecto? (propuesta: casilla "Avisar a los alumnos del cambio", tildada solo si cambia título, urgencia o fecha).
2. Ítem 4: ¿el docente puede ver lectura individual por alumno o solo agregada?
3. Ítem 9: ¿entra adjuntos en el MVP?

## Top 3 por valor
1. Ítem 1: edición silenciosa vs. renotificar (S, backend casi listo).
2. Ítem 2: "Ahora" que no hace nada en un programado (defecto de contrato front/back).
3. Ítem 4: estado de lectura de destinatarios (falta backend).

## Huecos de backend
`notify` en el PUT; `GET /announcements/{id}`; acción enviar ahora / cancelar programado; `read_at` y su endpoint; versión en la respuesta (409); historial de revisiones; adjuntos.

## No verificado
No se corrió la app ni los tests; todo por lectura de `origin/develop`. No se leyó `contracts/openapi.json` (ángulo A). Se asumió que `useEliminarAviso` solo se usa en la lista (`TablaAvisos`/`FilaAviso`), sin abrir esos archivos.
