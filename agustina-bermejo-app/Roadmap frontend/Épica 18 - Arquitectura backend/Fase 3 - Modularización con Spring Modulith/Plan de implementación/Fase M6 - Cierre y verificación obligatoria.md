---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase M6 — Cierre y verificación obligatoria

Parte de [[Plan de implementación - Modularización]] (ola 5, un solo agente).

## Depende de

- Todos los paquetes de [[Fase M5 - Corte de dependencias por módulo]] y de
  [[Fase F1 - Front por módulo]] mergeados.
- **Queda sin resolver al terminar:** nada de esta fase. Quedan habilitadas la Fase 2
  (dominio rico) y la Fase 4 (Programa/Curso) de la épica, paralelizables por módulo.

## Archivos propios

`backend/src/test/java/.../architecture/`, `backend/src/test/resources/modulith-baseline/`
(se borra), `docs/context/modules.md`, `docs/context/backend.md`,
`docs/context/frontend.md`, `docs/architecture/`, `CLAUDE.md` (tabla de índice), la
config de ESLint del front y el workflow de CI si hace falta.

## Qué resuelve (funcional)

Que los límites no se puedan volver a romper:
- el backend no compila en CI si un módulo usa el interior de otro o forma un ciclo;
- el front no pasa lint si una feature importa el interior de otra;
- la documentación describe el sistema como quedó, no como estaba.

Criterios de aceptación:

- Dado un PR con una violación de módulos, cuando corre CI, entonces falla con el mensaje
  de Spring Modulith.
- Dado un PR del front que importa `features/billing/components/X` desde
  `features/enrollment`, entonces falla lint.
- Dado `docs/architecture/`, entonces el diagrama generado no muestra ciclos y coincide
  con las capas del plan.
- Dado cada módulo, entonces tiene al menos un `@ApplicationModuleTest` que arranca solo
  ese módulo y sus dependencias.

## Patrón de diseño usado

Fitness functions obligatorias: `ApplicationModules.verify()` reemplaza al test de línea
base de M0.

## Cambios

1. Reemplazar `ModularityTest` (línea base) por `ApplicationModules.of(...).verify()`.
   Borrar `modulith-baseline/`.
2. Regenerar el `Documenter` y commitear los diagramas.
3. `docs/context/modules.md` final, con el texto que dejó M1 sobre eventos async, un
   ejemplo real de cada mecanismo de comunicación y cómo agregar un módulo nuevo.
4. `docs/context/backend.md`: la sección "Estructura" pasa a describir módulos, capas y
   APIs, y saca lo que quedó viejo.
5. Front: regla de límites de ESLint de `warn` a `error`. `docs/context/frontend.md` con
   la estructura por feature.
6. `CLAUDE.md`: agregar a "Qué leer según la tarea" la fila "Tocar más de un módulo →
   `docs/context/modules.md`".
7. Sacar de 18.9 las reglas de ArchUnit que Spring Modulith ya cubre, si quedaron.

## Migración

Ninguna.

## Tests

- `verify()` en verde.
- Un `@ApplicationModuleTest` mínimo por módulo que todavía no lo tenga.

## Verificación

- [ ] CI en verde con `verify()` obligatorio.
- [ ] Prueba a mano: en una rama descartable, agregar un import de un repositorio de
      billing en enrollment y confirmar que CI falla. Lo mismo en el front con un import
      cruzado.
- [ ] Gabriel recorre el diagrama de `docs/architecture/` y `modules.md` antes del merge.
