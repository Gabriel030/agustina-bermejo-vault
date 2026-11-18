---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en cola con avance parcial (47 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 22 — Transacciones en especialistas (llevar R10 a cero)

Decisión de Gabriel del 30-oct-2026 (D4 del ADR 0002): `@Transactional` sale de los casos de uso y vive en el especialista. El PR #399 agrega la regla ArchUnit R10 con un almacén congelado de **146 líneas en 133 clases** (131 casos de uso transaccionales de 235, más `LocalSeedRunner` y `ProcessedEffectGuard`). Esta épica paga esa deuda sin perder atomicidad.

Spec: [[Plan de implementación - Transacciones en especialistas]] (fases 22.0 a 22.14). Medición: [[Inventario de casos de uso transaccionales]].

| Tipo | Clases | Estado de la cifra |
|---|---|---|
| (a) lectura | 47 | estimado (46 son readOnly, medido) |
| (b) una escritura | 30 | estimado |
| (c) varias escrituras atómicas | 32 | estimado |
| (e) eventos / lock / MANDATORY | 21 | medido |
| (f) reglas de rollback | 3 | medido |

Criterio de cierre: almacén de R10 en cero, regla descongelada, 0 pérdida de atomicidad.

Estado: ❌ spec escrita (30-oct-2026), sin implementar, a la espera de las 5 preguntas del plan.
