---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase D2 — Cierre de dominio rico

Parte de [[Plan de implementación - Dominio rico]]. Un agente.

## Depende de

- Los 7 paquetes de [[Fase D1 - Dominio rico por módulo]] mergeados.
- **Queda sin resolver al terminar:** nada.

## Archivos propios

La regla de arquitectura de D0 y su línea base, `docs/context/backend.md` y
`docs/context/domain.md`.

## Qué resuelve (funcional)

Que una transición de estado no se pueda volver a escribir desde fuera de la entidad.

Criterios de aceptación:

- Dado un PR que agrega `setStatus` público a una entidad, entonces CI falla.
- Dado `docs/context/backend.md`, entonces la sección "Dominio y DDD" describe el patrón
  y remite a `domain.md`.

## Patrón de diseño usado

Fitness function: la regla de D0, ahora sin línea base.

## Cambios

1. Borrar la línea base y dejar la regla estricta.
2. Actualizar `backend.md` y `domain.md` con los ejemplos reales de cada módulo (un
   workflow de decisión, una clasificación en enum, un domain service).
3. Sacar del índice de deuda las propuestas G2, G13, F2, F7, F8, F10, F17, P4b y P6b.

## Migración

Ninguna.

## Tests

La regla en verde.

## Verificación

- [ ] CI en verde.
- [ ] Prueba a mano en una rama descartable: agregar `setStatus` a una entidad y ver
      fallar CI.
