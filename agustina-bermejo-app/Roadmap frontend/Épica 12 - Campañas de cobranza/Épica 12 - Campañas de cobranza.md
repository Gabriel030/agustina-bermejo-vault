---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: a especificar — alcance definido (2026-09-10), sin spec funcional ni técnica todavía
identificada: 2026-09-03
origen: auditoría de facturación y decisión de negocio (dueño del producto, 2026-09-10)
---

# Épica 12 — Campañas de cobranza

## Problema que resuelve

El Director puede ver quién está en mora en el [[Spec funcional - Dashboard financiero del Director|Dashboard financiero]] y filtrar la lista, pero no tiene ningún mecanismo para actuar sobre ella de forma organizada: no puede asignarle esa lista a un Administrativo, definir el objetivo del contacto, ni hacer seguimiento de qué pasó con cada alumno (si pagó, si respondió, si compró algo adicional).

El resultado hoy es que la información de mora queda como dato estático — alguien la ve, llama por teléfono por su cuenta, y no queda registro de nada.

Esta épica cierra ese gap: desde el dashboard, el Director convierte una lista de morosos en una **Campaña de cobranza** con ID propio, objetivo definido y Administrativos asignados. La campaña aparece en la bandeja del Administrativo, quien registra sus acciones sobre cada alumno. Después de un plazo, el Director mide el resultado.

## Diferencia con la Épica 13 (Segmentación y campañas general)

La Épica 12 es específica: **origen fijo** (morosos del dashboard financiero), **objetivo financiero** (recupero de deuda, retención, crossselling de cuota). Está diseñada desde el módulo del Director financiero.

La [[Épica 13 - Segmentación y campañas]] es el caso general: cualquier segmento de alumnos (por carrera, modalidad, estado de inscripción) puede originar una campaña con cualquier objetivo. El origen es el módulo de Reportes.

La infraestructura de ejecución (entidad `Campaign`, bandeja del Administrativo, registro de acciones, analytics de resultado) es la **misma para ambas épicas** — se implementa una vez y la usan las dos. El orden natural es Épica 12 primero (contexto más concreto y acotado) para que Épica 13 reuse lo ya construido.

## Punto de entrada en el producto

[[Spec funcional - Dashboard financiero del Director]] (Épica 8 Fase 4) → lista de morosos filtrada → Director selecciona alumnos → botón **"Crear campaña"** → formulario de campaña → campaña creada y asignada a Administrativo(s).

## Alcance definido (2026-09-10)

### Entidad `Campaña`

- ID único (autoincremental, también visible como referencia legible: "CAM-2026-001").
- Nombre descriptivo.
- **Objetivo**: enum `CONTACTO | RETENCION | CROSSSELLING | MARKETING` — extensible, no texto libre (para que sea filtrable y analizable).
- **Administrativos asignados** (uno o más).
- Plazo de ejecución (fecha límite).
- Notas / instrucciones para los asignados (texto libre, opcional).
- **Lista de alumnos target** — congelada al momento de creación (foto del filtro activo; si un alumno paga después, sigue en la campaña como caso resuelto, no desaparece).
- Estado de campaña: `PENDIENTE | EN_EJECUCION | CERRADA`.

### Bandeja del Administrativo

- Lista de campañas asignadas con estado y plazo.
- Dentro de cada campaña: lista de alumnos target con estado de contacto individual:
  `PENDIENTE | CONTACTADO | SIN_RESPUESTA | RESUELTO`.
- Por cada alumno el Administrativo registra una **acción**:
  - Canal: `EMAIL | WHATSAPP | PUSH | LLAMADO`.
  - Fecha y hora.
  - Resultado: texto libre + flag de resultado (`PAGO_REALIZADO | CONTRATO_ADICIONAL | SIN_RESULTADO | SEGUIMIENTO_PENDIENTE`).
- Un alumno puede tener múltiples acciones registradas (el Administrativo lo llama dos veces, primero no atiende, la segunda sí).

### Análisis de resultados (vista del Director)

- Después del plazo, la campaña pasa a `CERRADA` automáticamente (o el Director la cierra manualmente).
- El Director ve el resultado agregado:
  - % de alumnos contactados.
  - % con pago realizado (cuota morosa saldada).
  - % con contrato adicional (nuevo curso/carrera firmado).
  - Desglose por canal (cuántos por email, WhatsApp, etc.).
  - Lista de casos individuales con su resultado final.

## Canales de contacto soportados

| Canal | Descripción |
|---|---|
| Email | El Administrativo redacta y envía desde su cliente de mail propio (sin integración en la v1 — solo se registra que se mandó) |
| WhatsApp | Ídem — registro de acción, sin automatización en v1 |
| Push notification | Notificación in-app al alumno (requiere que tenga la app instalada — ver [[Épica 5 - Integraciones institucionales nuevas]]) |
| Llamado | Registro de llamada realizada: resultado y notas |

> **Nota sobre automatización**: en la v1 ningún canal dispara el mensaje automáticamente — el Administrativo ejecuta el canal por su cuenta y registra la acción en el sistema. La automatización (enviar el email o WhatsApp desde el sistema, sin que el Administrativo lo haga a mano) es una iteración futura, independiente de este alcance.

## Fases tentativas (a detallar en spec funcional/técnica)

### Fase 1 — Creación y bandeja
- Formulario de creación de campaña (desde Dashboard Director).
- Entidad `Campaign` con sus relaciones.
- Bandeja del Administrativo: lista de campañas asignadas + lista de alumnos target.
- Registro de acciones por alumno.

### Fase 2 — Dashboard de resultado
- Vista de resultados por campaña para el Director.
- Métricas: % contactados, % resueltos, % pago realizado, % contrato adicional.
- Desglose por canal y por alumno.

## Dependencias

- **[[Spec funcional - Dashboard financiero del Director]]** (Épica 8 Fase 4) — punto de entrada para crear una campaña de cobranza.
- **Épica 13** no depende de Épica 12, pero reusará la misma infraestructura de Campaign una vez que exista.

## Actualización 2026-10-10 — "Para contactar" es el primer segmento

El punto de entrada cambia: el dashboard de la Épica 8 Fase 4 quedó absorbido por [[Fase V2-19 - Tablero mensual de facturación]], y la lista de morosos es ahora **"Para contactar"** (Cobranza), construida en [[Fase V2-18 - Avisos de cobranza]] (V2-18f/18g2, D-339): entra un alumno con una factura vencida hace 14 días o más sin pago ni comprobante en revisión, o con 2 o más cuotas vencidas (umbrales configurables). Se expone como `StudentSegment` (`billing.api`, `OverdueContactSegment`): criterio con nombre, parámetros y consulta paginada, pensado para que esta épica lo **congele** al crear una campaña.

Nota de Gabriel (cuestionario r3, n5): el director genera la campaña y la asigna a un administrativo; filtra alumnos (abandonaron, con deuda, por vencer, que cursaron en el pasado); la campaña tiene un objetivo y se mide al terminar; el contacto suele ser por WhatsApp o llamada. "Para contactar" es el primer filtro; los demás (abandonaron, por vencer, cursaron en el pasado) son nuevas implementaciones de `StudentSegment`. Nada de campañas se implementa en V2-18.

## Estado

📋 **A especificar** — alcance definido, sin spec funcional ni técnica todavía. La Épica 8 Fase 4 bloquea esta épica (hay que tener el dashboard antes de poder "Crear campaña" desde él). La spec detallada se escribe cuando se acerque el momento de implementar.
