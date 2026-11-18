---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada (sin mockup)
---

# Fase 23.F2 — Front alumno

Convenciones: [[Plan de implementación - Certificado de alumno regular]]. **Sin mockup** (R5 y la variante de R8 pasan por `ux-advisor` antes de codificar).

## Depende de
23.4 y diseño aprobado.

## Flujos
R5 "Mis certificados" (sección de Mi carrera / Mis cursos): botón "Pedir certificado de alumno regular", estados (puede pedir, no regular con motivo claro, con pagos pendientes sin importes, pendiente de administración (pedido en cola), rechazado con motivo en lenguaje claro, vigente con descarga y copiar link, vencido en historial). R8: página pública con variantes "Alumno regular" y "Vencido" (extiende [[Fase 21.F1 - Front página pública de verificación]]).

## Patrón de diseño usado
Mismo Container/Presentational de F1; el estado se deduce del DTO (`status`, `expiresAt`, `pendingRequest`), no se recalcula en el front.

## Tests
Vitest por estado; E2E Playwright: alumno en `FULL` sin deuda pide y descarga. Cierre de cobertura 23.Q: Karate/Bruno de los endpoints `/me` y de `/verificar`.

## Verificación
Alumno demo en modo `FULL` y `OFF`; móvil; modo oscuro.
