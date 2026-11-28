---
proyecto: agustina-bermejo-app
tipo: spec
epica: E12
fecha: 2026-11-28
estado: propuesta para aprobación de Gabriel; sin código
---

# Épica 12 — Brecha y rebanadas (28-nov)

Investigación de solo lectura sobre `origin/develop` (c4bf330eb). Fuentes: [[Épica 12 - Campañas de cobranza]], [[Épica 13 - Segmentación y campañas]], [[Fase V2-18 - Avisos de cobranza]], [[Comunicación masiva - spec funcional]] y el código. Esta nota define además la **infraestructura común de campañas** que reusa la [[Épica 13 - Segmentación y campañas]] (ver [[Brecha y rebanadas (28-nov)]] de esa carpeta).

## 1. Estado real

Avance estimado: **~10 %**. No existe ninguna clase ni pantalla de campañas (`git grep -i campaign` sobre `backend/src/main` y `frontend/src` da 0). Lo que sí existe son los dos ladrillos sobre los que se apoya la épica:

| Pieza que pide la spec | Estado | Evidencia |
|---|---|---|
| Punto de entrada: lista "Para contactar" (morosos) | HECHO | `billing/collections/controller/OverdueContactListController.java`, front `billing/reminders/ContactListTab.jsx` (V2-18f/18g2) |
| Segmento reutilizable congelable (`StudentSegment`) | HECHO | `billing/api/StudentSegment.java`, `StudentSegmentMember` (solo `studentId`), `billing/collections/service/OverdueContactSegment.java`; la regla ArchUnit de V2-18 f11 exige que ninguna clase de campañas exista aún |
| Herramienta de salida (correo, WhatsApp por API, consentimiento, plantillas, congelado de destinatarios) | PARCIAL | `notification/broadcast/*`: ciclo de vida, `freezer`, `contact_consent`, segmento `OVERDUE_DEBT` (`OverdueDebtSegmentStrategy`). Falta la Fase 4 de Comunicación masiva (lista de contactos `wa.me`): `ChannelType.WHATSAPP_LINK` existe en el enum y en el wizard, pero no hay ninguna lista de enlaces (`git grep wa.me` = 0) |
| Entidad `Campaign` (ID, nombre, objetivo enum, administrativos, plazo, notas, estado) | FALTA | — |
| Lista de alumnos target congelada | FALTA (el congelado de `broadcast_recipient` es de personas y de un envío, no de una campaña) | `notification/broadcast/freezer` |
| Bandeja del Administrativo + estado de contacto por alumno | FALTA | — |
| Registro de acciones (canal, fecha, resultado, flag) | FALTA | — |
| Cierre automático por plazo / manual | FALTA | — |
| Resultado agregado del Director (% contactados, % pago, % contrato adicional, por canal) | FALTA | — |

Dependencia dura hacia atrás: la épica solo tiene sentido con billing en `MIRROR` o `FULL`, porque "Para contactar" depende de facturas vencidas. Con billing `OFF` el botón "Crear campaña" no aparece (misma regla que `OverdueDebtAudience`).

## 2. Decisiones de diseño que fijo para no discutirlas en cada rebanada

- **Módulo.** Paquete nuevo `notification/campaign/` (dentro de `notification`, que ya puede depender de `billing.api`, `identity`, `academicstructure`, `enrollment`, `attendance`), sin línea base de violaciones nueva. Cadena de siempre: `CampaignController` → casos de uso → especialistas → repositorios.
- **Tidy First.** `StudentSegment` vive en `billing.api`. Se queda ahí para la E12 y la E13 decide si sube a un módulo neutral (E13-S1); la E12 no lo mueve.
- **Congelado propio.** `campaign_target` guarda `student_id`, `person_id`, `frozen_at`, estado de contacto y `frozen_reason` (parámetros del segmento serializados en la campaña). No se reutiliza `broadcast_recipient`: ese vive de un envío, y la campaña vive semanas.
- **Permisos.** Códigos `campaign.create` (Director), `campaign.work` (Administrativo asignado), `campaign.read_results` (Director), vía `@RequiresPermission` como `billing.read_overdue_contacts`. El Administrativo solo ve las campañas donde está asignado (ownership en la matriz de autorización).
- **Idempotencia y operador.** `Idempotency-Key` en crear y en registrar acción; el operador sale siempre del contexto autenticado, nunca del body.
- **Referencia legible** `CAM-2026-001`: secuencia por año, generada en el especialista, unique en base.
- **Nada de plata en escritura.** La campaña nunca emite, anula ni toca facturas. La única relación con plata es de lectura (¿la deuda del criterio se saldó?).

## 3. Rebanadas propuestas

Tamaños: S ~ 40-60k tokens, M ~ 60-90k, L ~ 90-100k. Tipo A sin pantalla, B cambia pantalla, C pantalla nueva. "Plata" = lectura o escritura sobre deuda: revisión Opus de negocio (regla 23); además llevan Opus las que tocan migración o permisos.

### E12-S1 — Núcleo de campaña y congelado (A, M, migración, revisión Opus)

Entidad `Campaign` (nombre, objetivo `CONTACTO | RETENCION | CROSSSELLING | MARKETING`, plazo, notas, estado `PENDIENTE | EN_EJECUCION | CERRADA`, referencia `CAM-AAAA-NNN`, parámetros del segmento) y `CampaignTarget`. Caso de uso `CreateCampaignUseCase` que recibe el nombre del segmento (`OverdueContactSegment`) y su `asOf`, congela todos los miembros y guarda la foto. Migración con la clave única de referencia. Sin asignación todavía (queda `PENDIENTE`, sin responsables).
- Dado billing en FULL y 12 alumnos en "Para contactar", cuando el Director crea la campaña, entonces quedan 12 `CampaignTarget` y la campaña en `PENDIENTE` con referencia `CAM-2026-001`.
- Dada una campaña creada, cuando uno de los alumnos paga y sale de "Para contactar", entonces sigue en la campaña (el congelado no cambia).
- Dado billing en OFF, cuando se intenta crear una campaña de cobranza, entonces 404 (módulo apagado) y no se escribe nada.
- Dada la misma `Idempotency-Key` repetida, entonces devuelve la misma campaña y no crea una segunda.

### E12-S2 — Asignación y bandeja (API) (A, M, permisos, revisión Opus)

Asignar uno o más Administrativos (`PUT /campaigns/{id}/assignees`), listado `GET /me/campaigns` (solo las propias) y `GET /campaigns/{id}/targets` con filtro por estado de contacto y paginación. Filas nuevas en `authorization-matrix.csv` con ownership.
- Dada una campaña asignada a la Administrativa A, cuando la Administrativa B pide el listado, entonces no la ve y pedirla por id devuelve 404.
- Dada una campaña `PENDIENTE`, cuando se asigna al primer Administrativo, entonces pasa a `EN_EJECUCION` solo con la primera acción (no al asignar; ver S3).
- Dado un usuario sin rol de staff, cuando consulta `/campaigns`, entonces 403 y la matriz de autorización lo refleja.

### E12-S3 — Registro de acciones, cierre y plazo (A, M)

`POST /campaigns/{id}/targets/{targetId}/actions` (canal `EMAIL | WHATSAPP | PUSH | LLAMADO`, fecha y hora, texto libre, flag `PAGO_REALIZADO | CONTRATO_ADICIONAL | SIN_RESULTADO | SEGUIMIENTO_PENDIENTE`). Muchas acciones por alumno. El estado de contacto del alumno se deriva: `PENDIENTE` → `CONTACTADO` / `SIN_RESPUESTA` según la última acción; `RESUELTO` lo marca el Administrativo o el sistema (S6). Cierre manual del Director y job (`CampaignDeadlineJob`, ShedLock) que cierra al pasar el plazo.
- Dado un alumno con una acción `SIN_RESULTADO` por llamado, cuando se registra una segunda acción con `PAGO_REALIZADO`, entonces el alumno queda `RESUELTO` y conserva las dos acciones.
- Dada la primera acción de la campaña, entonces la campaña pasa de `PENDIENTE` a `EN_EJECUCION`.
- Dado el plazo vencido, cuando corre el job, entonces la campaña pasa a `CERRADA` una sola vez aunque el job corra dos veces.
- Dada una campaña `CERRADA`, cuando se intenta registrar una acción, entonces 409.

### E12-S4 — "Crear campaña" desde Para contactar (B, M)

En `ContactListTab.jsx` el Director selecciona alumnos o toma toda la lista y abre el formulario de campaña (nombre, objetivo, administrativos, plazo, notas). Cambia una pantalla existente. Mockup por `ux-advisor` antes de codificar. Va sobre S1 y S2.
- Dado el Director en "Para contactar", cuando toca "Crear campaña", entonces el formulario muestra cuántos alumnos se congelan y exige objetivo y al menos un Administrativo.
- Dado un Administrativo (no Director), cuando abre "Para contactar", entonces no ve el botón.
- Dado un error del backend, cuando falla el alta, entonces se muestra el error y no queda una campaña a medias.

### E12-S5 — Bandeja del Administrativo (C, L)

Pantalla nueva "Mis campañas": lista de campañas asignadas con estado y plazo; detalle con los alumnos, filtro por estado de contacto, y el registro de una acción con sus campos. Mockup nuevo, `ux-advisor`, componentes del catálogo.
- Dada una campaña con 30 alumnos, cuando la Administrativa filtra "Sin respuesta", entonces ve solo esos y el contador coincide.
- Dado un registro de acción con canal y resultado, cuando guarda, entonces el alumno cambia de estado en la lista sin recargar.
- Dado un alumno resuelto por el sistema (S6), entonces la fila lo muestra como resuelto automático y lo distingue del marcado a mano.

### E12-S6 — Resultado agregado y "pago realizado" automático (A, M, plata, revisión Opus)

`GET /campaigns/{id}/results`: % contactados, % pago realizado, % contrato adicional, desglose por canal, lista individual con resultado final. Un especialista lee billing (por `billing.api`) y determina si la deuda que originó el target se saldó después del congelado, para marcar `RESUELTO` automático con origen `SYSTEM`. Solo lectura sobre plata.
- Dado un target cuya cuota vencida se pagó después de crear la campaña, cuando se calcula el resultado, entonces cuenta como pago realizado con origen sistema aunque no haya acción manual.
- Dada una campaña con 10 alumnos y 4 contactados por WhatsApp, entonces el desglose por canal suma 4 y el % contactados es 40.
- Dada una campaña sin acciones, entonces los porcentajes son 0 y no hay división por cero.

### E12-S7 — Vista de resultado del Director (C, M)

Pantalla del Director con el resultado de una campaña (tarjetas con los porcentajes, desglose por canal, tabla de casos). Va sobre S6.
- Dada una campaña cerrada, cuando el Director abre el resultado, entonces ve los cuatro porcentajes y el desglose por canal.
- Dada una campaña en ejecución, entonces el resultado se rotula "parcial" con la fecha de corte del cálculo.

**Total: 7 rebanadas, 3 con mockup (S4, S5, S7). Dependencias:** S1 → S2 → S3 → (S4 ∥ S5); S3 → S6 → S7. S1 sola ya es mergeable con billing OFF porque nadie la llama.

## 4. Preguntas para Gabriel

1. **¿"Pago realizado" lo marca el Administrativo a mano o lo detecta el sistema?** Recomiendo ambos: el flag manual queda como dato del contacto, y la métrica de recupero se calcula sola desde billing (S6), así el Director no depende de que se acuerden de marcarlo.
2. **Un alumno de la campaña que paga, ¿pasa solo a Resuelto?** Recomiendo sí, con origen "sistema" visible, para que el Administrativo deje de llamarlo.
3. **Plazo vencido: ¿se puede extender o reabrir?** Recomiendo poder extender el plazo mientras la campaña no esté cerrada y no reabrir una cerrada (se crea otra).
4. **La referencia `CAM-2026-001`, ¿reinicia cada año?** Recomiendo sí, secuencia por año.
5. **Canal Push**: existe la spec de push de la PWA pero no verifiqué que esté implementada. Recomiendo dejarlo en el enum y habilitarlo en la pantalla recién cuando exista el envío push real; en v1 todo canal solo se registra.
