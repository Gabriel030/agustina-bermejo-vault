---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: la que integre la Fase 1 de la Épica 1 (Login y autenticación)
---

# Spec — Director, aprobaciones

**Este documento es solo diseño.** Cablea [[Director · Aprobaciones]] contra el backend existente (Fase 4, `GraduationRequest`/`DirectorApprovalRequest`, ya mergeada). **Nota importante**: esta pantalla va a necesitar un tercer tipo de trámite (aprobación de ciclo académico) una vez que la Épica 4 (Oferta académica) esté implementada — se documenta acá el diseño actual de 2 tipos, y se deja anotado el punto de extensión.

## Contexto verificado

- `POST /graduation-requests/{id}/verify-debt` (`GraduationRequestController.java:26`) — verifica que el alumno no tenga deuda antes de poder aprobar el egreso.
- `POST /graduation-requests/{id}/approve` / `.../reject` (líneas 32/38).
- `GET /program-enrollments/{id}/graduation-requests` (línea 44) — historial de trámites de egreso de una matriculación.
- `POST /director-approval-requests` / `GET /director-approval-requests` / `.../{id}/approve` / `.../{id}/reject` (`DirectorApprovalRequestController.java`) — excepciones del Director (examen fuera de término, condonación de correlatividad, RF-DI-03). **Recordar**: Fase 4 del backend documentó explícitamente que aprobar una excepción NO destraba automáticamente la validación correspondiente — es deuda técnica conocida, no un bug de esta spec de frontend.

## Pantalla

### Director · Aprobaciones
Mockup: [[Director · Aprobaciones]].
- **Datos**: dos listados independientes — trámites de egreso pendientes (iterar `GraduationRequest` por matriculación, o verificar si existe un listado global de pendientes en vez de por-matriculación) y excepciones pendientes (`GET /director-approval-requests`, que si soporta filtro por estado, pedir solo `PENDING`).
- **Acciones**: aprobar/rechazar cada tipo de trámite, con el flujo específico de egreso incluyendo el paso de verificación de deuda (`verify-debt`) antes de poder aprobar.
- **Criterios de aceptación**: la bandeja distingue visualmente los dos tipos de trámite (egreso vs. excepción) sin mezclarlos en una sola lista genérica — son conceptos de negocio distintos con acciones distintas. Un trámite de egreso con deuda pendiente muestra esa alerta ANTES de que el Director intente aprobar, no como un error al hacer click en "Aprobar".
- **Nota de extensión para cuando la Épica 4 esté lista**: esta bandeja va a sumar un tercer tipo, "Ciclo académico pendiente de aprobación" (ver [[Spec - Backend, ciclo académico y aprobación]]) — al implementar esa fase, esta pantalla necesita una revisión para incorporarlo sin convertirse en una lista desordenada de 3 tipos distintos; no está en el alcance de esta spec resolverlo de antemano.

## Verificación (cuando se implemente)

- Aprobar un egreso con deuda pendiente sin haber corrido `verify-debt` → el frontend no debería permitir el intento (botón deshabilitado hasta verificar), documentar si el backend igual lo rechaza como segunda barrera.
- Rechazar una excepción → confirma que desaparece de la bandeja de pendientes y queda en el historial con su estado.
- Bandeja vacía (sin trámites pendientes de ningún tipo) → estado vacío explícito, no dos listas en blanco sin contexto.
