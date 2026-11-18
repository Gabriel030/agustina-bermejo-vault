---
proyecto: agustina-bermejo-app
tipo: fase de épica
estado: spec escrita, no implementada
---

# Fase 22.14 — Cierre: clases fuera de casos de uso, descongelar R10 y actualizar el ADR

**Depende de:** [[Fase 22.0 - Preparación: plantilla de compositor y soporte de pruebas de atomicidad]] (plantilla y soporte de pruebas de atomicidad). Orden por riesgo: no empezar un nivel sin haber cerrado el anterior en el mismo módulo. Compuerta de módulo: antes de lanzar, `gh pr list` y revisar que ningún PR abierto toque `<modulo>/usecase/**` o `<modulo>/service/**` de esta fase (los PRs de consumidores de academicstructure migran attendance, announcement, evaluation y enrollment).

**Tamaño estimado:** ≤40k tokens de trabajo real (un PR). **Casos de uso: 2. Líneas que baja R10: 2.**

**Nivel de riesgo:** cierre.

## Qué cambia (flujo funcional y criterios de aceptación)

`LocalSeedRunner` (config, solo perfil local) y `ProcessedEffectGuard.runEffectOnce` (shared.event) no son casos de uso pero están en el almacén. Se mueven a un especialista en un paquete `service` (el paquete ya permitido). Después: se borra el archivo del almacén R10 y la línea de `stored.rules`, se reemplaza `FreezingArchRule.freeze(...)` por la regla directa, se actualiza el ADR 0002 (D4: de "ratchet con deuda" a "regla en cero") y `backend.md`.

Criterios de aceptación (Dado/Cuando/Entonces):
- Dado el almacén de R10 antes de la fase, cuando la fase se mergea, entonces el almacén pierde exactamente las 2 líneas de esta fase y no gana ninguna.
- Dado un caso de uso de la fase que falla a mitad del flujo, cuando se ejecuta, entonces no queda ninguna escritura parcial (mismo comportamiento que antes).
- Dado el contrato HTTP, cuando se corren los tests de contrato, entonces no hay diferencias (la fase no cambia rutas ni respuestas).

## Patrón de diseño usado

Especialista (mismo patrón). Para `ProcessedEffectGuard`: la transacción envuelve "marcar efecto como procesado + ejecutar el efecto"; se conserva la idempotencia.

## Entidades / especialistas y contrato

Sin cambios de entidades, DTO ni endpoints. Se agregan solo especialistas en `service/` del mismo subdominio (nombres con acción + objeto, sin `process`/`apply` sueltos). Los especialistas son clases concretas, sin interfaz (ADR 0002 D1). El caso de uso conserva su interfaz `XxxUseCase` y su `XxxService`, sin `@Transactional`.

## Servicios de dominio

Sin cambios de lógica de negocio. Solo cambia dónde se abre la transacción.

## Repositorios / excepciones

Sin cambios. Las excepciones siguen lanzándose desde las mismas políticas.

## Migración

Ninguna (no hay cambios de base de datos).

## Tests

`ProcessedEffectGuard`: test existente de duplicados + test de que si el efecto falla no queda marcado como procesado. R10 sin `freeze` pasa; el test negativo con fixtures sigue.

Tests que dependen de la transacción del caso de uso: antes de cambiar, `git grep -l '@Transactional' backend/src/test` en los paquetes de la fase (hay 71 archivos de test con `@Transactional` en el repo): un test con `@Transactional` envuelve al caso de uso y esconde la falta de transacción; los tests de rollback de esta fase se escriben SIN `@Transactional` de test.

## Verificación

- [ ] Compilar y correr los tests del módulo tocado y `ArchitectureTest` (R10 pierde 2 líneas).
- [ ] CI local completa antes de abrir el PR (regla del repo).
- [ ] Test de rollback verde sin `@Transactional` de test.
- [ ] Ningún `@Transactional` queda en las clases de la lista.
- [ ] Una sola migración Flyway: no aplica.

## Casos de uso de la fase (2)

| Caso de uso | Subdominio | Tipo | Esc. directas | Colab. de escritura | readOnly | Señales |
|---|---|---|---|---|---|---|
| `LocalSeedRunner` | other | c | 1 | personFactory.createBasePerson | 0/1 | — |
| `ProcessedEffectGuard` | other | b | 0 | jdbcTemplate.update | 0/1 | — |

La clasificación es heurística (ver [[Inventario de casos de uso transaccionales]]): antes de implementar, el agente confirma cada caso leyendo el código y reclasifica si hace falta, anotando el cambio en el PR.
