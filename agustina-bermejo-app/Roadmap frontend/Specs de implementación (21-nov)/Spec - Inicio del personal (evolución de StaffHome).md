---
proyecto: agustina-bermejo-app
tipo: spec funcional y técnica
estado: diseño aprobado por Gabriel el 21-nov-2026; plan técnico del líder pendiente (cell-plan)
fecha: 2026-11-21
issue: "#1088"
---

# Spec: Inicio del personal (evolución de la pantalla existente)

La fuente viva es el Issue de GitHub (cuerpo y comentarios). Esta nota es la versión ordenada para el vault.

Mockup aprobado: https://claude.ai/artifact/BqhSFQixNymmGVvM1zGxdv

## Qué (Épica 10, Fase 10.0 / Inicio del Director y del personal; tipo C, diseño APROBADO por Gabriel el 20-nov)
Pantalla de Inicio para los roles de personal (Director, Administrativo, Preceptor, Docente) con tarjetas de tareas pendientes por rol activo. Spec completa (vault de Gabriel, `Specs de implementación (14-nov)/Spec - Inicio del Director y del personal.md`); resumen técnico de la spec:
- `GET /me/home/tasks?role=DIRECTOR` devuelve `{generatedAt, cards:[{type,count,oldestAt,severity,target}], failedSources:[...]}`. El rol activo se valida contra los roles del JWT (ajeno => 403). Degradación parcial: si un contador falla se omite la tarjeta y se informa en `failedSources`.
- Módulo de composición `staffhome` que solo usa la `api` de los otros módulos (Modulith). Cada módulo expone un contador concreto en su `api` (`TaskCount(count, oldestAt)`); patrón `TaskCardProvider` por rol (agregar una tarjeta = agregar una clase). Sin tablas nuevas; índices parciales por estado pendiente si falta alguno (migración al siguiente número libre). Sin caché.
- `severity=WARNING` cuando `oldestAt` supera 5 días hábiles. Tarjetas de facturación solo con `BillingMode != OFF`. Un docente solo ve conteos de sus comisiones (persona del JWT, nunca un id de la URL). Solo conteos, sin datos personales.
- Presupuesto: p95 < 300 ms con 5.000 alumnos y 20 contadores.
- Front: `StaffInicio.jsx` (una página para todos los roles no alumno), hook `useHomeTasks`, tarjeta con `GlassCard`/`EmptyState`/`Skeleton`; refetch al volver el foco, sin polling. Reemplaza el redirect del placeholder de `inicio` para roles que ya no son alumno.

## Decisiones de Gabriel (vigentes)
- Un solo componente de Inicio con tarjetas por rol; WARNING a los 5 días hábiles; sin riesgo de asistencia en la primera entrega; docente solo en la versión completa (no en el mínimo).
- Decisiones del mockup: 8 tarjetas en el Director; los destinos llevan `?status=PENDING`; nunca "Todo al día" si una fuente falló; sin tarjeta de cierres para el Preceptor; cierres a aprobar para el Administrativo.

## Pedido al líder
Planificá con `cell-plan` (tipo C con diseño aprobado, contrato primero, rebanadas ≤100k: contadores por módulo, `staffhome`, front). Verificá contra `origin/develop` qué contadores ya existen y qué rutas de destino tiene cada tarjeta. Prioridad media: después de #1083.
