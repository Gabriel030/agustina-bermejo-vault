---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: spec escrita, preguntas respondidas, en implementación (22.0 mergeada)
---

# Plan de implementación — Transacciones en especialistas

Índice maestro de [[Épica 22 - Transacciones en especialistas]]. Cada fase es autocontenida: quien implementa una fase lee **solo su documento** y las "Convenciones compartidas" de abajo. Inventario y método de medición: [[Inventario de casos de uso transaccionales]].

## Objetivo, no-objetivos y criterio de cierre

**Objetivo.** Cumplir la decisión D4 del ADR 0002 (30-oct-2026): `@Transactional` vive en el especialista (el compositor más externo) y no en el caso de uso. Se elimina la deuda congelada de la regla R10 `transactionsAreDeclaredOnlyInSpecialists` (PR #399): 146 líneas en 133 clases (131 casos de uso de los 235 del repo, más `LocalSeedRunner` y `ProcessedEffectGuard`).

**No-objetivos.** No cambia ninguna ruta ni contrato HTTP; no hay migraciones Flyway; no se cambia a Outbox la publicación de eventos; no se reescribe lógica de negocio ni de billing; no se tocan los `@Transactional` que ya están en `service`, `operation`, `repository` o `api`; no se refactorizan casos de uso no transaccionales.

**Criterio de cierre (medible).**
1. El almacén de R10 queda en cero: el archivo `archunit-frozen/<id de R10>` desaparece y su línea de `stored.rules` se borra.
2. La regla R10 corre sin `FreezingArchRule.freeze` (descongelada) y pasa sobre `MAIN_CLASSES`.
3. Pérdida de atomicidad: 0. Cada caso de uso de tipo (c), (d) y (e) tiene un test que falla a mitad y comprueba por consulta que no quedó nada a medias (sin `@Transactional` de test); cada caso con lock tiene su carrera concurrente.
4. Todas las líneas del almacén bajan por fase y ninguna fase agrega líneas a otro almacén.

## Método

Cada caso de uso se mueve así: (1) leer el caso de uso y sus colaboradores; (2) reclasificar contra la tabla del inventario; (3) crear el especialista o compositor; (4) quitar la anotación; (5) test de rollback sin transacción de test; (6) bajar el almacén (el test de ArchUnit re-escribe el archivo; solo pueden desaparecer líneas).

## Tabla de fases

| Fase | Contenido | Casos de uso | Líneas R10 que baja | Tamaño | Riesgo |
|---|---|---|---|---|---|
| [[Fase 22.0 - Preparación: plantilla de compositor y soporte de pruebas de atomicidad|22.0]] | Preparación: plantilla de compositor y soporte de pruebas de atomicidad | 0 | 0 | ≤30k | previa |
| [[Fase 22.1 - Lecturas de academicstructure, announcement y enrollment|22.1]] | Lecturas de academicstructure, announcement y enrollment | 15 | 17 | ≤45k | 1 · lecturas |
| [[Fase 22.2 - Lecturas de billing: descuentos, pago anual, cobranza y configuración|22.2]] | Lecturas de billing: descuentos, pago anual, cobranza y configuración | 13 | 15 | ≤50k | 1 · lecturas |
| [[Fase 22.3 - Lecturas de billing: notas, pagos, precios, corridas y notification|22.3]] | Lecturas de billing: notas, pagos, precios, corridas y notification | 19 | 25 | ≤50k | 1 · lecturas |
| [[Fase 22.4 - Una escritura en academicstructure|22.4]] | Una escritura en academicstructure | 10 | 10 | ≤50k | 2 · una escritura |
| [[Fase 22.5 - Una escritura en identity, enrollment, graduation y evaluation|22.5]] | Una escritura en identity, enrollment, graduation y evaluation | 11 | 11 | ≤50k | 2 · una escritura |
| [[Fase 22.6 - Una escritura en attendance y billing|22.6]] | Una escritura en attendance y billing | 8 | 9 | ≤50k | 2 · una escritura |
| [[Fase 22.7 - Varias escrituras atómicas en identity: autenticación y registro|22.7]] | Varias escrituras atómicas en identity: autenticación y registro | 6 | 6 | ≤60k | 3 · compositores |
| [[Fase 22.8 - Varias escrituras atómicas en identity: perfil y personal|22.8]] | Varias escrituras atómicas en identity: perfil y personal | 7 | 7 | ≤60k | 3 · compositores |
| [[Fase 22.9 - Varias escrituras atómicas en academicstructure, announcement, attendance, enrollment y graduation|22.9]] | Varias escrituras atómicas en academicstructure, announcement, attendance, enrollment y graduation | 12 | 12 | ≤60k | 3 · compositores |
| [[Fase 22.10 - Varias escrituras atómicas en billing|22.10]] | Varias escrituras atómicas en billing | 6 | 6 | ≤60k | 3 · compositores |
| [[Fase 22.11 - Eventos síncronos: attendance, announcement y evaluation|22.11]] | Eventos síncronos: attendance, announcement y evaluation | 10 | 10 | ≤60k | 4 · eventos y locks |
| [[Fase 22.12 - Eventos síncronos: enrollment, graduation e identity|22.12]] | Eventos síncronos: enrollment, graduation e identity | 7 | 7 | ≤60k | 4 · eventos y locks |
| [[Fase 22.13 - Locks, colaboradores MANDATORY y reglas de rollback (billing e identity)|22.13]] | Locks, colaboradores MANDATORY y reglas de rollback (billing e identity) | 7 | 9 | ≤60k | 4 · eventos y locks |
| [[Fase 22.14 - Cierre: clases fuera de casos de uso, descongelar R10 y actualizar el ADR|22.14]] | Cierre: clases fuera de casos de uso, descongelar R10 y actualizar el ADR | 2 | 2 | ≤40k | cierre |

Suma de líneas: 146. Las fases 22.1 a 22.3 son lecturas (nivel 1), 22.4 a 22.6 una escritura (nivel 2), 22.7 a 22.10 compositores atómicos (nivel 3) y 22.11 a 22.13 eventos, locks y reglas de rollback (nivel 4, las más riesgosas). Cada fase es un PR de ≤60k tokens de trabajo real.

## Convenciones compartidas

- Identificadores en inglés, cero comentarios, tests en inglés (reglas del repo). Nombres: especialista de lectura `<Objeto>Reader`; compositor `<Acción><Objeto>` en `service/` del mismo subdominio (por ejemplo `RegisterAccountTransaction`); prohibido `issue`/`apply`/`process` sueltos.
- Rama propia por fase, PR contra `origin/develop`, CI local completa antes del PR, aprobación explícita de commit y push.
- El caso de uso conserva la interfaz `XxxUseCase` y la clase `XxxService`; solo pierde `@Transactional`.
- Un compositor es un bean distinto del caso de uso (evita auto-invocación del proxy).
- Los tests de atomicidad usan `AtomicityTestSupport` (fase 22.0) y no usan `@Transactional` de test.

## Riesgos y mitigaciones

| Riesgo | Cómo se materializa | Mitigación |
|---|---|---|
| Pérdida de atomicidad por cadena de especialistas con transacciones separadas | El caso de uso llama a dos especialistas, cada uno `@Transactional`: dos commits | Todo caso (c) lleva un compositor único que contiene los pasos; test de rollback con falla en el segundo paso. Un caso que llama a dos especialistas escritores sin compositor es bug de la fase |
| Auto-invocación del proxy | Un método `@Transactional` del compositor llamado desde otro método de la misma clase no abre transacción | El compositor es un bean separado del caso de uso; el test de rollback lo detecta |
| Lazy loading fuera de transacción | El caso de uso mapea entidad a DTO tocando relaciones perezosas; sin transacción lanza `LazyInitializationException`, o se tapa por open-in-view | Los lectores devuelven records resueltos dentro de la transacción; 22.0 verifica open-in-view; test del lector invocado sin transacción |
| Colaborador `MANDATORY` | 21 especialistas exigen transacción abierta por quien los llama | El compositor la abre; test de que sin compositor falla con `IllegalTransactionStateException` |
| Cambio de propagación (`REQUIRES_NEW`) | Hoy un especialista abre una transacción independiente dentro de la del caso de uso; si el compositor cambia de nivel, el commit independiente deja de ser anidado | No se cambia ninguna propagación existente; se lista en la fase y se prueba el commit independiente (ej. `BillingRunRecorder`) |
| Eventos síncronos | Oyentes `@EventListener` corren en la transacción del publicador | La publicación se mueve dentro del compositor (fases 22.11 y 22.12) |
| Tests que dependen de la transacción del caso de uso | 71 archivos de test con `@Transactional` | Auditar antes de cada fase; los tests de rollback se escriben sin transacción de test |
| Solapamiento con otros agentes | Los PRs de consumidores de academicstructure (attendance, announcement, evaluation, enrollment) y el motor v2 de billing editan los mismos archivos | Compuerta por fase: `gh pr list` + revisar archivos tocados antes de lanzar; 22.1/22.4 a 22.6/22.9/22.11/22.12 esperan al PR de consumidor de su módulo; billing (22.2, 22.3, 22.6 parte, 22.10, 22.13) respeta los PRs abiertos del motor v2 |
| Heurística de clasificación equivocada | La separación a/b/c es estimada | Cada fase reclasifica leyendo el código; si cambia el tipo, se anota y se mueve de fase |

## Preguntas abiertas para Gabriel

1. **Forma del compositor.** (A) Un especialista compositor por caso de uso, con la anotación `@Transactional` y los pasos de escritura; el caso de uso queda como guion de validación. (B) Mover todo el cuerpo al especialista y dejar el caso de uso delegando en una línea. (C) `TransactionTemplate` en el caso de uso (evade R10 sin cumplir su intención). **Recomendación: A.**
2. **Orden contra los consumidores y el motor.** (A) Compuerta por módulo: una fase espera al PR de consumidor del módulo. (B) Orden estricto por riesgo sin mirar módulos. (C) Primero los módulos libres (identity, graduation). **Recomendación: A**, con el orden por riesgo dentro de lo disponible.
3. **Lecturas sin especialista.** (A) Si el caso de uso hace una consulta, sacar la anotación sin crear nada; con dos o más consultas o relaciones perezosas, crear un `Reader`. (B) Siempre un `Reader`. **Recomendación: A** (menos clases; B suma ~40 clases triviales).
4. **Billing durante el motor v2.** (A) Programar las fases de billing con compuerta por PR abierto. (B) Diferir todo billing hasta cerrar el motor. (C) Hacerlo ahora sin compuerta. **Recomendación: A.**
5. **`LocalSeedRunner` y `ProcessedEffectGuard`.** (A) Moverlos a un especialista en un paquete `service` (sin tocar la regla). (B) Agregar sus paquetes a `TRANSACTION_BOUNDARY_PACKAGES`. **Recomendación: A** (mantiene el criterio "cero" sin excepciones).

## Registro de decisiones de la épica

| # | Decisión | Fuente | Estado |
|---|---|---|---|
| E22-1 | `@Transactional` sale del caso de uso y vive en el especialista (compositor más externo) | ADR 0002 D4, Gabriel 30-oct-2026 | Aceptada |
| E22-2 | Se paga la deuda completa de R10 (146 líneas) en esta épica, en PRs de ≤60k tokens | Pedido del 30-oct | Aceptada |
| E22-3 | El almacén solo pierde líneas; ninguna fase agrega una | Convención de la casa para almacenes | Aceptada |
| E22-4 | No se cambia ninguna propagación existente (MANDATORY, REQUIRES_NEW, NOT_SUPPORTED) | Propuesta de este plan | Propuesta |
| E22-5 | Pregunta 1: forma A, un compositor por caso de uso | Gabriel, 31-oct-2026 | Decidido |
| E22-6 | Pregunta 2: compuerta por módulo, orden por riesgo dentro de lo disponible | Gabriel, 31-oct-2026 | Decidido |
| E22-7 | Pregunta 3: Reader solo si hace falta (una consulta: sacar la anotación; dos o más consultas o relaciones perezosas: Reader) | Gabriel, 31-oct-2026 | Decidido |
| E22-8 | Pregunta 4: billing con compuerta por PR abierto | Gabriel, 31-oct-2026 | Decidido |
| E22-9 | Pregunta 5: LocalSeedRunner y ProcessedEffectGuard a un especialista en service, sin tocar la regla | Gabriel, 31-oct-2026 | Decidido |

## Enlaces

[[Épica 18 - Arquitectura backend]] · [[ADR propuesto - Patrón de módulos (api, especialistas y reglas)]] · `docs/adr/0002-patron-de-modulos.md` del repo.
