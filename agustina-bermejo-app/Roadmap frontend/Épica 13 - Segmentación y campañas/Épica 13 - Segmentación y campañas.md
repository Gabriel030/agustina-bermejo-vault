---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: a definir
identificada: 2026-09-09
origen: sesión de mockups de Épica 9 (Gestión de personas — Reportes)
---

# Épica 13 - Segmentación y campañas

## Problema que resuelve

El módulo de Reportes (Épica 9) permite filtrar y visualizar subconjuntos de alumnos según dimensiones como carrera, modalidad de cursada, estado de inscripción o período temporal. Una vez que el admin tiene ese listado, no hay ningún mecanismo para operar sobre él: no puede asignárselo a un responsable, registrar qué canal se va a usar para contactarlos ni hacer seguimiento del resultado. El resultado es que los datos quedan en el dashboard sin convertirse en acción.

Esta épica cierra ese gap: un segmento de alumnos generado en Reportes se convierte en una **campaña de contacto**, se asigna a un responsable (Administrativo o Preceptor), se define el objetivo y el canal, y se puede hacer seguimiento del resultado acción por acción.

## Diferencia con la Épica 12 (Campañas de cobranza)

La Épica 12 es específica: origen fijo (`SavedReportView` de morosos), objetivo fijo (recupero de deuda), flujo fijo (Director revisa resultado agregado mensual). Está diseñada desde el módulo financiero.

Esta épica es el caso general: cualquier segmento de alumnos (por carrera, por modalidad, por período, por estado de inscripción) puede originar una campaña con cualquiera de los objetivos disponibles. El origen es el widget de Reportes de Gestión de personas, no el reporte de mora.

Ambas épicas son independientes. Se pueden implementar en paralelo.

## Punto de entrada en el producto

Pantalla de Reportes (Épica 9) → widget drill-down → segmento seleccionado → botón **"Generar campaña"** → modal de creación → campaña creada y asignada.

## Casos de uso identificados

| Caso | Segmento origen | Canal | Ejecuta |
|---|---|---|---|
| Retención de alumnos en riesgo de baja | Carrera + período con alta tasa de abandono | WhatsApp / Llamada | Preceptor |
| Oferta de nuevo curso a alumnos próximos a egresar | Carrera + cohorte avanzada | Email | Administrativo |
| Comunicación de cambio curricular | Carrera específica | Email / WhatsApp | Administrativo |
| Seguimiento de inscriptos sin pago inicial | Modalidad + estado de pago | Llamada | Administrativo |
| Promo de matrícula fuera de temporada | Carrera con menor demanda | Email marketing | Administrativo |

## Objetivos (canales) disponibles

- Mensajes / WhatsApp
- Llamadas telefónicas
- Email marketing
- Ofrecer otro curso / carrera
- Gestión de mora (solapamiento controlado con Épica 12 — mismo canal, diferente segmento)
- Promoción especial

## Fases tentativas (a definir en spec)

### Fase 1 — Creación y asignación de campaña
- Modal de creación desde widget drill-down de Reportes
- Campos: nombre, responsable (Administrativo / Preceptor del sistema), objetivo/canal, notas, segmento congelado (foto del listado en el momento de creación — los alumnos no cambian una vez iniciada la campaña)
- Listado de campañas activas e históricas visible para Administrativo y Director

### Fase 2 — Gestión de la campaña
- Vista de campaña: listado de alumnos con estado de contacto por fila (Pendiente / Contactado / Sin respuesta / Resuelto)
- El responsable registra cada acción: fecha, canal usado, resultado
- Filtros por estado de contacto dentro de la campaña

### Fase 3 — Dashboard de resultado
- Vista del Director: resumen de campañas activas con métricas (% contactados, % resueltos, días abierta)
- Exportar resultado como CSV

## Dependencias

- **Épica 9 - Gestión de personas** (específicamente el módulo de Reportes con widget drill-down): punto de entrada para crear una campaña.
- Ninguna dependencia de la Épica 12 — comparten objetivo de cobranza pero no flujo.

## Actualización 2026-10-10 — segmentos reutilizables

[[Fase V2-18 - Avisos de cobranza]] (V2-18f) crea la interfaz `StudentSegment` en `billing.api` con su primera implementación, "Para contactar" (D-339). Los segmentos de esta épica (por carrera, modalidad, período, estado de inscripción, abandono) deberían implementar la misma interfaz para que la infraestructura de campañas de la [[Épica 12 - Campañas de cobranza]] los congele igual. A revisar cuando se especifique esta épica: si la interfaz sube a un módulo neutral (no billing) porque los segmentos académicos no son de facturación.

## Estado

📋 **A definir** — sin spec funcional ni técnica todavía. Prioridad a determinar por el dueño del producto. No bloquea ninguna épica existente.

## Actualización 2026-11-14 — herramienta de envío

La spec de comunicación masiva segmentada y base para WhatsApp ([[Comunicación masiva - spec funcional]], [[Comunicación masiva - Plan de implementación]]) es la herramienta de **salida** (correo y WhatsApp manual) que esta épica y la Épica 12 van a usar para ejecutar el contacto. El seguimiento por persona y el objetivo de la campaña siguen siendo de esta épica.
