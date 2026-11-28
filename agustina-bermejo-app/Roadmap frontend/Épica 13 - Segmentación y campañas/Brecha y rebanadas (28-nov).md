---
proyecto: agustina-bermejo-app
tipo: spec
epica: E13
fecha: 2026-11-28
estado: propuesta para aprobación de Gabriel; sin código
---

# Épica 13 — Brecha y rebanadas (28-nov)

Investigación de solo lectura sobre `origin/develop` (c4bf330eb). Fuentes: [[Épica 13 - Segmentación y campañas]], [[Épica 12 - Campañas de cobranza]], [[Comunicación masiva - Plan de implementación]], y el código. **La infraestructura de campañas (entidad, bandeja, acciones, cierre, resultado) se construye una sola vez en la E12**; ver las rebanadas E12-S1 a S7 en la nota hermana. Esta épica agrega lo que la E12 no tiene: segmentos generales, responsable Preceptor, puntos de entrada nuevos y el puente con la herramienta de envío.

## 1. Estado real

Avance estimado: **~15 %**, y todo es de la herramienta de salida, no de la campaña. Sin entidad `Campaign` ni pantallas (`git grep -i campaign` = 0).

| Pieza que pide la spec | Estado | Evidencia |
|---|---|---|
| Fase 1: modal de creación desde el widget drill-down de Reportes | FALTA | no hay drill-down de personas en Reportes: `git grep -il drill` solo da gráficos del dashboard de facturación (`billing/dashboard/MetricPanel.jsx`) |
| Fase 1: campos nombre, responsable (Administrativo o Preceptor), objetivo/canal, notas, segmento congelado | FALTA | depende de E12-S1/S2 |
| Fase 1: listado de campañas activas e históricas para Administrativo y Director | FALTA | — |
| Fase 2: estado de contacto por alumno, acciones, filtros | FALTA | depende de E12-S3/S5 |
| Fase 3: dashboard del Director y CSV | FALTA | depende de E12-S6/S7 |
| Segmentos: carrera, materia, estado de inscripción, rol, deuda | HECHO en la herramienta de envío | `notification/broadcast/audience/domain/SegmentKey.java` (`PROGRAM`, `SUBJECT`, `ENROLLMENT_STATUS`, `OVERDUE_DEBT`, `STAFF_ROLE`) con estrategias y vista previa |
| Segmentos: abandonaron, por vencer, cursaron en el pasado, riesgo de asistencia, modalidad, período | FALTA como segmento (el riesgo de asistencia existe solo en la audiencia de Avisos: `announcement/.../AudienceService`) | — |
| Consentimiento y baja por canal | HECHO | `broadcast/entity/ContactConsent`, V250 |
| Correo masivo, plantillas, vista previa, congelado, registro de envíos | HECHO | PRs #946, #981, #994, #1030, #1036 y el runbook #1478 |
| WhatsApp por API | HECHO pero apagado por defecto | #998, #1002, `platform/api/WhatsAppApiAvailability` |
| WhatsApp manual por enlaces `wa.me` (Fase 4 de Comunicación masiva) | FALTA | `ChannelType.WHATSAPP_LINK` solo en enum, etiquetas y wizard; sin lista de contactos |
| `StudentSegment` reutilizable fuera de billing | PARCIAL | interfaz en `billing.api`; la nota de la épica pide revisar si sube a un módulo neutral |

El tablero dice "sin paquetes" para E13; con esta nota quedan 8.

## 2. Decisiones de diseño

- **Un segmento, dos contratos hoy.** `StudentSegment` (miembros = `studentId`, para campañas) y `SegmentStrategy` del masivo (miembros = `AudienceRecipient`, personas). Recomiendo no fusionarlos: la campaña congela alumnos; el masivo envía a personas (incluye staff). Se agrega un adaptador `SegmentStrategy → StudentSegment` para los segmentos académicos así se escribe cada criterio una vez.
- **Objetivo y canal separados.** La nota mezcla objetivos con canales ("Mensajes / WhatsApp", "Llamadas", "Gestión de mora"). Usamos el enum de objetivo de la E12 y el canal se registra por acción.
- **Preceptor como responsable.** Ya existe el alcance del preceptor por comisión y cohorte (PR #1654, E28-F). La campaña de un Preceptor muestra solo los alumnos de su alcance.
- **Consentimiento.** Una campaña con objetivo `MARKETING` excluye a quien no dio consentimiento promocional, con motivo visible (reusa `RecipientEligibilityEvaluator`).

## 3. Rebanadas propuestas

Tamaños y criterio de revisión como en la nota de la E12. Ninguna de esta épica toca plata (los segmentos con deuda reusan el de la E12).

### E13-S1 — `StudentSegment` a un módulo neutral (A, S, estructural)

Commit estructural (Tidy First): mover `StudentSegment`, `StudentSegmentMember` y `StudentSegmentParameter` de `billing.api` a una `api` neutral (`notification.campaign.api` si la E12 ya la creó) y dejar que `OverdueContactSegment` la implemente desde ahí. Sin cambio de comportamiento ni de contrato HTTP.
- Dado el código movido, cuando corre `ArchitectureTest` y `ModularityTest`, entonces sin violaciones nuevas.
- Dado "Para contactar" y el segmento `OVERDUE_DEBT` del masivo, cuando se piden miembros, entonces devuelven lo mismo que antes.

### E13-S2 — Segmentos académicos de campaña (A, M)

Implementaciones de `StudentSegment` para: carrera, modalidad, período, estado de inscripción, **abandonaron**, **por vencer** (validez de cursada o promoción pendiente próxima a vencer, E34-A) y **cursaron en el pasado**. Cada una con nombre, parámetros y consulta paginada, reusando las estrategias del masivo donde ya existen. Definiciones en la pregunta 3.
- Dado un alumno con la inscripción a la carrera dada de baja hace 6 meses y sin reinscripción, cuando se consulta "abandonaron" con ventana de 12 meses, entonces aparece; con una reinscripción activa, no.
- Dado el segmento por carrera, cuando se piden miembros paginados de 20, entonces el total y las páginas coinciden con la vista previa del masivo.
- Dado un segmento con parámetro inválido, entonces 400 con el parámetro nombrado.

### E13-S3 — Responsable Preceptor y alcance (A, M, permisos, revisión Opus)

Generaliza E12-S2: el responsable puede ser Administrativo o Preceptor; el Preceptor ve y trabaja solo los targets dentro de su alcance. Permisos y ownership en la matriz.
- Dada una campaña asignada a un Preceptor con 40 alumnos de los cuales 15 están fuera de su comisión, cuando abre la campaña, entonces ve 25.
- Dado un Preceptor no asignado, cuando pide la campaña por id, entonces 404.
- Dada una campaña con objetivo `MARKETING`, entonces los alumnos sin consentimiento aparecen excluidos con motivo y no se cuentan en el total a contactar.

### E13-S4 — Nueva campaña desde segmentos (C, M)

Pantalla "Campañas → Nueva": elegir segmento (catálogo con vista previa de cantidad), objetivo, responsable, plazo, notas; muestra los excluidos por consentimiento. Punto de entrada recomendado en la pregunta 1. Mockup nuevo, `ux-advisor`.
- Dado un segmento con 80 alumnos y 5 sin consentimiento, cuando el usuario confirma un objetivo `MARKETING`, entonces la campaña congela 75 y el resumen informa los 5 excluidos.
- Dado un Administrativo sin permiso de crear campañas, cuando abre la pantalla, entonces no está en el menú.
- Dada una vista previa que falla, entonces el botón de crear queda deshabilitado con el error.

### E13-S5 — Listado de todas las campañas del Director (B, S)

El Director ve campañas activas e históricas (de cobranza y generales) con estado, responsable, días abierta, % contactados y % resueltos; filtros por estado, objetivo y responsable. Extiende la pantalla de E12-S7.
- Dadas 3 campañas activas y 5 cerradas, cuando filtra por "cerradas", entonces ve 5.
- Dada una campaña de cobranza y una general, entonces ambas aparecen con su origen rotulado.

### E13-S6 — Lista de contactos de WhatsApp manual (C, M)

Es la Fase 4 de Comunicación masiva: para un envío o una campaña, lista con un enlace `wa.me/<número normalizado>?text=<mensaje renderizado>` por persona, estado `PENDIENTE | HECHO | OMITIDO | NÚMERO_INVÁLIDO`, enmascarado en logs. Gabriel dijo que el contacto suele ser por WhatsApp o llamada, así que esta rebanada es la que más valor da a la campaña. Mockup nuevo.
- Dado un destinatario con teléfono argentino válido, cuando se arma la lista, entonces el enlace usa el número internacional normalizado y el texto codificado.
- Dado un teléfono inválido, entonces la fila queda `NÚMERO_INVÁLIDO` y no genera enlace.
- Dado que el usuario marca "Hecho", entonces el estado persiste y el contador de la lista avanza.

### E13-S7 — Exportar resultado a CSV (A, S)

`GET /campaigns/{id}/results.csv` solo Director, con los datos del resultado de E12-S6 y sin datos sensibles de más (nombre, carrera, estado, última acción, resultado).
- Dada una campaña con 3 alumnos, cuando se exporta, entonces el CSV tiene 3 filas más la cabecera, separador y codificación correctos para Excel en castellano.
- Dado un rol distinto de Director, entonces 403.

### E13-S8 — Contactar desde la campaña (B, M)

Desde el detalle de una campaña, el responsable arma un envío por correo (herramienta de Comunicación masiva) o abre la lista de WhatsApp manual (S6) con los targets pendientes; cada envío o contacto registra la acción en el alumno. Cambia la pantalla de E12-S5.
- Dados 20 targets pendientes con consentimiento, cuando el responsable lanza un envío por correo, entonces se crea un envío con esos 20 y cada uno recibe una acción de canal `EMAIL`.
- Dado un target sin consentimiento, entonces no entra al envío y queda anotado el motivo.

**Total: 8 rebanadas, 4 con mockup (S4, S5, S6, S8). Dependencias:** E12-S1 y S2 antes de S3, S4 y S8; E12-S6 antes de S5 y S7; S1 → S2 → S4; S6 independiente (puede ir ya, sirve también al masivo).

## 4. Preguntas para Gabriel

1. **¿Desde dónde se genera una campaña general?** El Reportes de la Épica 9 no tiene el widget drill-down que pide la nota (solo gráficos de facturación). Recomiendo arrancar con la pantalla "Campañas → Nueva" y un botón "Guardar como campaña" en el paso de audiencia del asistente de comunicación masiva, y sumar el botón en Reportes cuando exista el drill-down.
2. **¿Un Preceptor ve solo su alcance?** Recomiendo sí (comisión y cohorte, igual que asistencia); las campañas más amplias las lleva un Administrativo.
3. **Definición de los tres segmentos nuevos.** Recomiendo: abandonaron = baja o inscripción cancelada en los últimos 12 meses sin reinscripción; por vencer = cursada con validez que vence en los próximos 60 días o promoción pendiente próxima a vencer; cursaron en el pasado = al menos una inscripción terminada y ninguna activa. Los umbrales configurables por instituto.
4. **Una campaña `MARKETING` ¿respeta el consentimiento promocional?** Recomiendo sí, sin excepción (excluidos con motivo visible).
5. **¿Hacemos primero WhatsApp manual (S6) antes que el resto de la E13?** Recomiendo sí: es el canal que Gabriel dijo que más se usa y no depende de ninguna otra rebanada.
