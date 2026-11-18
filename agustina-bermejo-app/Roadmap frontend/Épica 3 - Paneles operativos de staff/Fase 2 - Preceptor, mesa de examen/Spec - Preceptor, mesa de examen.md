---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: la que integre la Fase 1 de la Épica 1 (Login y autenticación)
---

# Spec — Preceptor, mesa de examen

**Este documento es solo diseño.** Cablea [[Preceptor · Mesa de examen]] contra el backend existente. Es independiente de las pantallas de Oferta académica del Preceptor (Épica 4) — no comparten datos ni flujo.

## Contexto verificado

- `POST /exam-boards` (`ExamBoardController.java:30`) — alta de mesa de examen.
- `POST /exam-boards/{id}/tribunal` (línea 37) — asignar tribunal (los docentes evaluadores) a una mesa.
- `POST /exam-boards/{id}/close` (línea 44) — cerrar el acta.
- `GET /exam-boards/{id}/registrations` (línea 51) — listado de inscriptos, con su estado (`REGISTERED`/`WITHDRAWN` — confirmar los valores exactos del enum contra `entity/` antes de mapear los badges).

## Pantalla

### Preceptor · Mesa de examen
Mockup: [[Preceptor · Mesa de examen]].
- **Datos**: `GET /exam-boards/{id}/registrations` para la tabla de inscriptos.
- **Acciones**: asignar tribunal (`POST /exam-boards/{id}/tribunal`), cerrar acta (`POST /exam-boards/{id}/close`).
- **Criterios de aceptación**: "Cerrar acta" pide confirmación (`Dialog` puntual, no pantalla de flujo — es una acción irreversible desde la perspectiva del usuario) y, una vez cerrada, la mesa pasa a solo lectura (no se puede volver a asignar tribunal ni modificar inscriptos). El badge `WITHDRAWN` usa el token `--neutral-bg`/`--neutral-ink` (mismo criterio ya aplicado en el mockup, consistente con el resto del sistema de diseño).

## Verificación (cuando se implemente)

- Cerrar una mesa sin tribunal asignado → verificar si el backend lo permite o lo rechaza (`ExamBoardService`, comportamiento no confirmado en esta spec) y reflejar ese comportamiento en el frontend, no asumir uno.
- Una mesa ya cerrada, reabierta accidentalmente por doble click en un botón que quedó habilitado → no debería ser posible (deshabilitar el botón apenas se dispara el request, no solo al recibir la respuesta).
