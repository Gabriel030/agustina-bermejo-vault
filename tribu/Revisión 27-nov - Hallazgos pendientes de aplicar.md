---
proyecto: tribu
tipo: revisión
estado: APLICADA (27-nov) — quedan solo los "Pedidos nuevos"
---

# Revisión del 27-nov — hallazgos pendientes de aplicar

Dos agentes revisores (Sonnet, solo lectura) revisaron las specs.
- **R1 Cobertura** cruzó el relevamiento (notas, spec viva, 99 capturas) contra las specs: 83 hallazgos y 13 contradicciones.
- **R2 Verificabilidad** revisó los 550 criterios: 91 hallazgos.

Helper para aplicarlos: `docs/research/mentimeter/specedit.py` (worktree mentimeter-quiz-app-281e5f) (clase `Doc`: `rep`, `row`, `add`, `sub`, `save`). Si el scratchpad se borró, se rehace: carga un archivo, reemplaza la fila de un ID y agrega tablas al final de "### Criterios de aceptación".

## Decisiones de Gabriel para aplicar (27-nov)

- **P-19** Vencimiento del código **configurable**: 1, 2 (por defecto), 7 o 30 días, más "Extender". El `voteKey` (QR o link) no vence y sigue uniendo aunque venza el código numérico.
- **P-20** Se permiten **presentaciones sin slides**: estado vacío "¿Qué querés crear?" + "Empezar de cero". Vista previa y Presentar quedan deshabilitados hasta tener 1 slide; la última slide se puede borrar. Cambia R2.2 a 0–100, F1-12 y F2-29.
- **P-21** Colaboradores en Free: **se mantiene el límite de 3** (Básico 10, Pro ∞). Cuentan ACTIVE + PENDING, sin el dueño.
- **P-22** La descarga PNG por pregunta es **paga desde Básico**: feature `results.export.image`.
- **P-23** Cambio de plan: **subir es inmediato y prorrateado; bajar aplica al renovar**.
- **P-24** El workspace es **privado por defecto**: un miembro sin share no ve las presentaciones de otros, salvo que el dueño elija "Compartir con el workspace" con un rol.
- **P-25** Nube de palabras: con el campo vacío, **Enviar está deshabilitado** (no hay modal). Hay que corregir el texto del flujo F5.2.
- **P-26** **Entran al MVP**:
  - login con **Microsoft**;
  - **link de participación personalizado** (`/v/{slug}`, único, 409 `SLUG_TAKEN`);
  - **slide "Instrucciones"**;
  - **pago por transferencia Net-30** (Pro y Empresas).
- **P-27** Valores por defecto de la referencia, adoptados sin preguntar:
  - nube "Ilimitadas";
  - abierta "Varias respuestas por persona" activado;
  - reacciones: solo 👍 activa;
  - Q&A "solo en slides de Q&A";
  - el filtro de lenguaje es **por presentación**, en Interactividad.
- **P-28** Motion medido, adoptado: `Button` press opacity **0,6**; `FadeInText` 450–600 ms.

## Correcciones técnicas sin decisión de producto (aplicar tal cual)

**R2 #1** — Fase 2:
- nuevo **F2-57**: "Presentar" en la F2 crea o retoma la sesión directo en `LIVE`, con `currentSlideId` = slide seleccionada y la pregunta en ACCEPTING;
- nuevo **F2-58**: una respuesta en LOBBY devuelve 409 `QUESTION_NOT_ACCEPTING`.

**R2 #2** — R2.1: la opción admite 0–60 caracteres en el editor (vacía = borrador). F2-14: devuelve 200 con `label=''`, y la vista muestra "Opción N".

**R2 #3** — `TypeAnswerConfig.acceptedAnswers` pasa a `.min(0)`. Nuevo **F4-49**: con 0 respuestas aceptadas, "Esta pregunta no tiene respuesta correcta", `correct=false` y 0 puntos.

**R2 #4** — La regla de Escribir respuesta pasa a **Damerau-Levenshtein restringida (OSA) ≤ 1** (una transposición cuenta 1), solo si la **aceptada normalizada** tiene ≥ 6 caracteres (#37). Con eso F4-29 queda bien.

**R2 #5** — **Matriz de acceso** en la F9:

| Rol | Acciones |
|---|---|
| OWNER | Todas |
| EDIT | VIEW, COMMENT, EDIT, PRESENT, SHARE |
| COMMENT | VIEW, COMMENT |
| VIEW | VIEW |

- DELETE solo OWNER.
- Sin `collab.edit`, EDIT se degrada a COMMENT.
- F9-23 cubre las 48 combinaciones.
- F3-05: sin share → 404; share sin PRESENT → 403 `FORBIDDEN`.
- F10-19: menú según la matriz.

**R2 #6** — Canales:
- F1-43: el participante recibe `session.{id}` y, desde la F4, `session.{id}.p.{participantId}`.
- F1-44: el host recibe `session.{id}`, `.host` y, desde la F7, `user.{userId}`.
- Nuevo **F9-51**: nadie sin share recibe `presentation.{id}.editor`.

**R2 #7** — Quitar de la F8 los endpoints duplicados `GET /api/public/plans` y `GET /api/entitlements` (quedan los de la F8.1). `PlanCatalogDto` queda solo con precios. Borrar las referencias a `plan_feature` y "CA8".

**R2 #8** — G-28 y F8-15: código inexistente, vencido o pausado → **404 `PROMO_CODE_INVALID`**, mismo cuerpo, "Ese código no es válido".

**R2 #9** — F7-21: `GET /api/exports/:id/download` vencido → **410 `EXPORT_EXPIRED`** y `status=EXPIRED`; antes de vencer, 302 a una URL firmada de 5 min. El contrato de BlobStorage: una URL vencida → 4xx.

**R2 #10** — F8-11, ejemplo: precio de 10,00 por licencia y por mes, descuento de 1,00 por mes por licencia extra. 3 licencias anuales: descuento por volumen = 2×1×12 = 24; total = 3×10×12 − 24 = **USD 336,00** (`Money`).

**R2 #11–#19** — Fase 1:
- "Esta presentación ya terminó" en F1-20 y F3-36.
- F1-18: 5 intentos y un WARN `join_code.exhausted`; nivel U+I; alinear Observabilidad.
- Nuevo **F1-68**: `voteKey` con el código vencido → 201.
- F1-38 publica `participant.updated`; nuevo **F1-69**: renombrar con un nombre inválido → 400.
- F1-05: 401 `INVALID_CREDENTIALS`; diferencia de medianas de latencia < 50 ms en 20 intentos.
- Rate limits: F1-11 con `Retry-After` + `retryAfterSeconds`; F1-28 incluye que un código válido desde la misma IP también da 429; F9-21: 6.º token → 429.
- Nuevos:
  - **F1-70**: end, renew, snapshot o connection sobre una sesión ajena → 404.
  - **F1-71**: anónimo o participante en un endpoint de presentador → 401 `UNAUTHENTICATED`.
  - **F1-72**: terminar una sesión ENDED → 200 idempotente.
  - **F1-73**: renovar en ENDED → 410.
  - **F1-74**: Salir o Esc no termina la sesión.

**R2 #20** — Mover `POST /api/assets` y `BlobStorage` a la F2. Imagen ≤ 5 MB; logo ≤ 2 MB; PNG, JPG, WebP, SVG. Errores: 413 `FILE_TOO_LARGE` y 415 `UNSUPPORTED_FILE_TYPE`, con textos.

**R2 #21–#23** — **Registro central de `ErrorCode`** en el Plan (código → HTTP → mensaje es/en):
- todos los códigos citados en los criterios (lista en R2 #21);
- códigos para los criterios que no tienen (R2 #22: `VALIDATION_ERROR` con `issues[].path`, `INVALID_PARTICIPANT_TOKEN`, `CHOICE_LIMIT`, `VOTING_DISABLED`, `QA_ALREADY_ANSWERED`, `INVITATION_INVALID`, `FORBIDDEN`, `TOO_MANY_ATTEMPTS`…);
- nuevo **DS-20**: CI falla si un criterio cita un código que no está en el registro;
- extender `LiveEvents` y `EditorEvents`: `participant.updated`, `reaction.sent`, `results.cleared`, eventos `quiz.*` y `leaderboard`, `export.ready`, `access.changed`, `comment.reopened/updated/deleted`, `theme.applied`.

**R2 #24** — Endpoints faltantes:
- `PUT …/join-instructions`;
- `POST …/slides/paste`;
- `DELETE …/questions/:qid/results`;
- `speakerNotes` en `PATCH /slides`;
- `PATCH/DELETE /api/comments/:id`;
- `GET /api/library/recents` y `/trash`;
- `POST /api/admin/promotions/:id/resume`.

**R2 #25** — F2-48: el Dado exige que no haya sesiones LOBBY ni LIVE. Nuevo **F2-59**: con una sesión activa → 409 `SESSION_LIVE`. F7-30 incluye LOBBY.

**R2 #26–#29** — Fase 2 y sistema de diseño:
- F2-17: reintentos a 1, 2 y 4 s.
- Tabla `isCompatibleChange`: MC ↔ Texto incompatible, MC ↔ Select Answer compatible. F2-47 → 409 `RESULTS_LOCK` con `change:'TYPE'`.
- Borrar del Frontend de la F2 "layout animation de 400 ms"; referenciar DS-07.
- DS: `layoutShift` = 250 ms; preset nuevo `listReorder` = 600 ms. Corregir F5-36, F6-34, F6-35 y F4-47.

**R2 #30–#34** — Fase 3:
- F3-30: C → `POST …/close` y `…/reopen`, eventos `question.closed` y `question.reopened`, texto en el celular.
- Nuevos F3-55 a F3-57 (cuenta regresiva sin pregunta, sobre una CLOSED, o reemplazando otra en curso).
- 402: siempre `UPGRADE_REQUIRED` + `feature` + `requiredPlan`.
- F3-44: con nombres ocultos, `nickname=null` también en ranking, Q&A y respuestas abiertas ("Jugador N", "Anónimo").
- "Desactivar respuestas" (Herramientas de sesión) se mantiene como toggle de sesión `respondingOpen` → 409 `RESPONDING_OFF`, distinto del cierre por pregunta.

**R2 #35–#38** — Fase 4:
- Nuevos:
  - **F4-50**: `go-to` durante READING o ANSWERING → ANSWERED, se cancelan los jobs.
  - **F4-51**: cada pregunta arranca en INTRO.
  - **F4-52**: `start` dos veces → 409.
  - **F4-53**: volver a una pregunta muestra REVEAL.
- "Siete estados" → "lobby + 6 fases".
- `fastest` = menor latencia entre los que acertaron.
- F4-03 y F4-04: `leaderboardForQuestionId` y `final=true` en la última.

**R2 #39–#43** — Fases 5 y 6:
- F5-28: ocultar un grupo por `groupingKey` (endpoint `…/groups/:key/hide`).
- Votos: dos POST → 200 y conteo 1; DELETE quita; nuevo **F6-38**: votar lo propio → 409 `CANNOT_VOTE_OWN`.
- `response.moderationPending`: el moderador tarda > 2 s o falla → cuenta en vivo, WARN y marca "Sin moderar".
- Escalas: mínimo 0–9, máximo 1–10, mínimo < máximo (`refine`).
- `QaSettings.profanityFilter` y `AudienceQuestionDto.autoFlagged`.

**R2 #44** — Nuevos F6-39 a F6-43 (transición de Q&A inválida → 409 `INVALID_QA_TRANSITION`; votar PENDING → 404; retirar la pregunta ajena → 404; preguntar en ENDED → 410; un participante en endpoints de host → 401).

**R2 #45–#46** — Fase 7:
- F7-10: con `requireNames=false` se muestra el nickname + "Sesión anónima"; "Participante N" solo después de anonimizar.
- Nuevos: **F7-38** (reintentar una FAILED), **F7-39** (exportación ajena → 404), **F7-40** (READY → EXPIRED a los 7 días y se borra el blob).

**R2 #47–#53** — Fases 8 y 8.1:
- Ciclo: `ACTIVE → REFUNDED`.
- Nuevos: **F8-47** (PAST_DUE → ACTIVE), **F8-48** (cambio de plan, P-23), **F8-49** (recompra después de EXPIRED), **F8-50** (reembolso en PAST_DUE → 409).
- F8-34: "sesión con `startedAt` > compra y ≥ 1 participante" + texto.
- Nuevo **F8-51**: un Miembro (no Admin) en endpoints de billing → 403.
- Un único espacio de códigos promocionales; nuevo **G-51**: 11.º canje fallido en 1 h → 429.
- G-30: endpoint resume, PAUSED vencida → ENDED.
- G-18: `draftRevision`.
- Nuevos F8-52 a F8-54 (estados de la verificación educativa).

**R2 #54–#62** — Fases 9 y 10:
- F9-05: conteo según P-21.
- F9-08: 4.º reenvío → 429.
- Nuevos:
  - **F9-52**: cambiar el rol de una invitación PENDING.
  - **F9-53**: reenviar una ACTIVE → 409.
  - **F9-54**: aceptar teniendo ya un share → queda el rol mayor.
  - **F9-55**: COMMENT, EDIT y OWNER resuelven comentarios; VIEW → 403.
  - **F9-56**: VIEW ve los comentarios.
  - **F9-57**: workspace según P-24.
- F10-24: el Dado pasa a "con una sesión LOBBY/LIVE, al moverla a la papelera → 409".
- F10-43: EDUCATION y STUDENT → línea EDUCATION; el resto → BUSINESS.
- Nuevos:
  - **F10-51**: no-dueño mueve a la papelera → 403.
  - **F10-52**: restaurar una purgada → 404.
  - **F10-53**: carpeta no vacía → 409 `FOLDER_NOT_EMPTY`.
  - **F10-54**: carpeta de otro workspace → 404.

**R2 #63–#91 (bajos)**:
- Textos y códigos en F1-14, F2-08/12 (nivel I), F2-35, F4-22, F10-18 (nivel U+I).
- Agregar "?" a los atajos.
- F3-40: el Dado lleva 20 participantes.
- F5-08: en empate gana la primera variante.
- F5-15 y DS-08: reducción de movimiento.
- F6-10: orden alfabético.
- F7-23: log `outbox.lag`.
- F7-31: N por `joinedAt`.
- G-14: el Dado usa el PUT.
- G-3: excepción por G-38.
- F8-27: los límites aplican desde `currentPeriodEnd`.
- F3-37: la migración deja `false` por defecto.
- Textos de advertencia de contraste y de tema.
- Reemplazar las referencias CA1…CA8 viejas en las secciones Tests/Verificación.
- Renombrar las decisiones G-1…G-4 a **GD-1…GD-4**.
- Renumerar el "F3.6" duplicado.
- Borrar la frase de la F3 sobre "la pasada pendiente".
- DS-04, DS-14, DS-17 y DS-18 con valores concretos.
- `ConnectionBanner` en el catálogo.
- Motion con tokens en F2-49, F2-56, F1-67, F3-51, F3-53, F4-42 (tokens `motion.scale.intro` 0,77 y `motion.distance.intro` 48 px), F5-32, F6-33, F6-35, F8-44, F8-46, F9-47, F9-48, F10-46, F10-47, F10-49 y F10-50 (preset `colorShift`).

## Hallazgos de cobertura (R1) a agregar como criterios nuevos

**Altos**:
- **Diálogo "Compartir con participantes"** en la F3:
  - link con Copiar;
  - descargar QR en PNG;
  - código con su vencimiento (P-19) y Extender;
  - toggle "Permitir participación" → 409 `PARTICIPATION_DISABLED` y "La participación está cerrada";
  - link personalizado (P-26);
  - código para embeber;
  - **nivel de acceso** del link de resultados, Público o Privado (Privado requiere `presentation.private`).
- **Recuperar contraseña** en la F1: link de un solo uso que vence en 1 h; mismo mensaje exista o no el email; cierra las demás sesiones; link vencido → 410.
- **Página de cuenta** en la F1 o F10: nombre, idioma, contraseña (pide la actual), email con verificación.
- **Ajustes del workspace** en la F9: General, Permisos y Seguridad; solo Admin.
- **Presentación privada**: ver el nivel de acceso del diálogo Compartir.
- **Transferencia bancaria Net-30** en la F8 (P-26): factura a 30 días; impaga → PAST_DUE.
- **Features de la grilla sin fase**, a marcar *futuro*: `workspace.groups`, `workspace.insights`, `security.audit_log`, `results.custom_retention`, `support.custom_onboarding`.

**Medios y bajos (R1 #9–#83)**:
- **F2**:
  - menú del chevron del nombre: Renombrar, Mover, Duplicar, Descargar PDF ★, Elegir slides ★, Eliminar;
  - Vista previa con el celular simulado;
  - header del editor y riel de paneles con tooltips;
  - tachado y "Más colores" ★ en el título;
  - color por opción ★;
  - **imagen por opción** (entra);
  - imagen de fondo ★ y ocultar logo ★;
  - "Volver a colores del tema";
  - etiqueta del encabezado e información para participantes;
  - cambio de tipo compatible que conserva el contenido;
  - Pegar deshabilitado con el portapapeles vacío y atajos;
  - "Mostrar resultados en vivo → aplicar a todas";
  - botón QR del lienzo;
  - link "Ver resultados" del banner;
  - tooltip de los grupos del catálogo;
  - estado vacío del editor (P-20).
- **F3**:
  - chevron de Presentar (Presentar + Vista del presentador);
  - idioma del participante por presentación;
  - menú del botón de cuenta regresiva;
  - atajo E (D queda fuera);
  - cerrar el panel QR con ×;
  - toggle de instrucciones apagado;
  - barra de progreso inferior;
  - "Historial" deshabilitado con 1 sola sesión;
  - "Abrir link de participación" real;
  - slide Instrucciones (P-26);
  - pie del participante "Compartir código" (QR) y "Creá tu propia presentación";
  - "Crear cuenta" en `/join`;
  - ojo de la contraseña en el login;
  - **aviso de cookies** con "Rechazar" igual de visible y links a términos.
- **F4**:
  - marcar varias correctas desde la barra;
  - "Pregunta 1 de N" en el celular;
  - "Terminar" → "¡Gracias por participar!";
  - editor de Escribir respuesta ("+ Agregar respuesta" y tacho);
  - con resultados, solo los tipos de quiz quedan habilitados.
- **F5**:
  - valores por defecto (P-27);
  - "Podés enviar varias respuestas";
  - placeholders de la abierta.
- **F6**:
  - estados vacíos de Q&A en la pantalla ("Todavía no hay preguntas") y en el celular ("¿Alguna pregunta? Sé el primero" + "Hacer una pregunta");
  - placeholder del ranking "Tocá o arrastrá opciones";
  - la escala arranca en el mínimo.
- **F7**:
  - descarga PNG por pregunta (P-22) y deep link;
  - totales de la tabla de participantes.
- **F8**:
  - link a términos en el checkout;
  - línea "Impuesto (X %)";
  - etiquetas del selector de licencias ("Precio completo", ahorro acumulado);
  - Facturación en Free;
  - formulario "Hablar con ventas" (lead);
  - Free "Tu plan";
  - tooltips "?";
  - tarjeta de upgrade en el menú del avatar.
- **F9**:
  - autocompletado de miembros (máximo 8, solo del propio workspace);
  - cambiar el rol de un invitado;
  - "Agregar comentario" desde la miniatura.
- **F10**:
  - búsqueda global de la home;
  - "Presentaciones del workspace";
  - "Con resultados" en la tarjeta;
  - selección múltiple en la lista (mover o eliminar en bloque);
  - "Comparar planes ↗" del onboarding;
  - "Más categorías" en las plantillas.

**A sumar a "Fuera del MVP"**:
- login con Facebook;
- chat de soporte (MentiBot): en su lugar, "Ayuda" abre el centro de ayuda;
- Integraciones y Tutoriales de la home;
- precios de conferencia (salvo que se decida el pase por evento);
- varias respuestas desde un dispositivo;
- quick layouts;
- agrupar respuestas con IA;
- atajo D (tendencias).

## Pedidos nuevos de Gabriel (27-nov), sin empezar

1. **Solución "Evaluaciones" con prioridad**: investigar a fondo la página de evaluaciones de la referencia (quiz con temporizador, puntaje, leaderboard, formativa; LMS con calificaciones), definir criterios de investigación y después la spec con sus criterios de aceptación. Después, el resto de las soluciones.
2. **Plataforma multilenguaje**:
   - patrón i18n para que todo el texto (UI, emails, errores, contenido de sistema) se traduzca según el idioma preferido;
   - el idioma se cambia en el perfil de la persona;
   - define spec y criterios.
   - Hoy hay next-intl es/en en las convenciones; falta el patrón completo: fuente de verdad de las claves, códigos de error → mensajes, idioma del participante por presentación, fallback, formatos de fecha y número, plurales, y tests de cobertura de claves.
3. **Roadmap de productos**: decidir con Gabriel si entran Form (mínimo, insertable en Live), Pulse, LMS por LTI, importar PDF/PPT, pase por evento de 30 días y páginas de confianza. Ver [[Relevamiento - Productos, soluciones e integraciones]].
4. Pendientes de antes:
   - agregar al Plan maestro y al Índice las specs nuevas: **Fase 10.1 Sitio de marketing** y **Fase 11 Integración con IA (MCP)**, con sus criterios F101-* y F11-*, y actualizar la matriz de trazabilidad;
   - publicar la spec viva (Artifact) actualizada;
   - mockup de la Fase 1.
