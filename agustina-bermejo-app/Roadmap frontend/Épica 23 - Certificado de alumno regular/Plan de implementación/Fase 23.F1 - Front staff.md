---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada (sin mockup)
---

# Fase 23.F1 — Front staff

Convenciones: [[Plan de implementación - Certificado de alumno regular]]. **Sin mockup**: antes de codificar hay que diseñar R1, R2, R3, R4, R6, R9 (y R7 con la Épica 21) con `vidrio-liquido-mockup` revisado por `ux-advisor`, y que Gabriel apruebe (regla de `CLAUDE.md`).

## Depende de
23.2, 23.3, 23.5 y diseño aprobado. Leer `docs/context/frontend.md` y `components.md`; antes de escribir, leer páginas similares (Facturación del administrativo, Aprobaciones del Director).

## Flujos
Reemplaza el placeholder `constancias` (`frontend/src/routes/roleConfig.js:22`, `AdministrativoLayout.jsx:14`): R1 emisión con veredicto y bloque "al día" que cambia según el modo (se lee del endpoint de elegibilidad, no se hardcodea); R2 registro con filtros Excel-like y TanStack v8; R3 pedido de excepción; R4 tarjeta en Aprobaciones del Director; R6 configuración; R9 bandeja de pedidos pendientes de staff (confirmar al día con evidencia, tramitar excepción o rechazar; con deuda vencida, solo excepción; D3). Enums traducidos al castellano. Poco texto, explicaciones en tooltip.

## Patrón de diseño usado
Componentes de presentación + hooks de datos (`useRegularityVerdict`, `useIssueRegularCertificate`), **Container/Presentational**; sin lógica de modo en el componente: el backend devuelve `standingMode` y el front solo renderiza.

## Componentes a usar
A completar contra `docs/context/components.md` al diseñar (tabla de datos, diálogo, formulario, badge de estado, tooltip); componente nuevo solo con justificación.

## Tests
Vitest con 2 workers: render por modo (tres), casilla obligatoria, bloqueo por deuda con botón de excepción, estados de la tabla. E2E selectivo (Playwright): flujo `OFF` completo y excepción.

## Verificación
Probar en el navegador con usuarios `.demo` de administrativo y director, light/dark, móvil.
