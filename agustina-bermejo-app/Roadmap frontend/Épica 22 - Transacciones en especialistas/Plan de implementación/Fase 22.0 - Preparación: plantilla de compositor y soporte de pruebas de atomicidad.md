---
proyecto: agustina-bermejo-app
tipo: fase de épica
estado: spec escrita, no implementada
---

# Fase 22.0 — Preparación: plantilla de compositor y soporte de pruebas de atomicidad

**Depende de:** [[Plan de implementación - Transacciones en especialistas]] (convenciones) y la regla R10 de #399 mergeada

**Tamaño estimado:** ≤30k tokens de trabajo real (un PR). **Casos de uso: 0. Líneas que baja R10: 0.**

**Nivel de riesgo:** previa.

## Qué cambia (flujo funcional y criterios de aceptación)

Sin casos de uso. Deja listo lo que reutilizan las demás fases: (1) documento de la plantilla "caso de uso → compositor transaccional" en docs/context/backend.md; (2) soporte de prueba `AtomicityTestSupport` (ejecuta un caso de uso con un colaborador que falla en el N-ésimo paso y verifica con consultas que no quedó nada); (3) verificar `spring.jpa.open-in-view` (no figura en backend/src/main/resources: rige el valor por defecto de Spring Boot, que es true; confirmar con el arranque real); (4) script `scripts/r10-progress` que cuenta líneas del almacén R10 por módulo.

Criterios de aceptación (Dado/Cuando/Entonces):
- Dado el almacén de R10 antes de la fase, cuando la fase se mergea, entonces el almacén pierde exactamente las 0 líneas de esta fase y no gana ninguna.
- Dado un caso de uso de la fase que falla a mitad del flujo, cuando se ejecuta, entonces no queda ninguna escritura parcial (mismo comportamiento que antes).
- Dado el contrato HTTP, cuando se corren los tests de contrato, entonces no hay diferencias (la fase no cambia rutas ni respuestas).

## Patrón de diseño usado

No aplica patrón GoF: es infraestructura de prueba y documentación. La plantilla fija el patrón táctico "especialista compositor": un servicio de `service/` con `@Transactional` cuyo único trabajo es abrir la transacción y ejecutar, en orden, los pasos del flujo; el caso de uso queda como guion sin anotación.

## Entidades / especialistas y contrato

Sin cambios de entidades, DTO ni endpoints. Se agregan solo especialistas en `service/` del mismo subdominio (nombres con acción + objeto, sin `process`/`apply` sueltos). Los especialistas son clases concretas, sin interfaz (ADR 0002 D1). El caso de uso conserva su interfaz `XxxUseCase` y su `XxxService`, sin `@Transactional`.

## Servicios de dominio

Sin cambios de lógica de negocio. Solo cambia dónde se abre la transacción.

## Repositorios / excepciones

Sin cambios. Las excepciones siguen lanzándose desde las mismas políticas.

## Migración

Ninguna (no hay cambios de base de datos).

## Tests

Test del propio `AtomicityTestSupport` (falla en el paso 2 de 3 y verifica rollback) sobre un fixture mínimo; sin tocar producción.

Tests que dependen de la transacción del caso de uso: antes de cambiar, `git grep -l '@Transactional' backend/src/test` en los paquetes de la fase (hay 71 archivos de test con `@Transactional` en el repo): un test con `@Transactional` envuelve al caso de uso y esconde la falta de transacción; los tests de rollback de esta fase se escriben SIN `@Transactional` de test.

## Verificación

- [ ] Compilar y correr los tests del módulo tocado y `ArchitectureTest` (R10 pierde 0 líneas).
- [ ] CI local completa antes de abrir el PR (regla del repo).
- [ ] Test de rollback verde sin `@Transactional` de test.
- [ ] Ningún `@Transactional` queda en las clases de la lista.
- [ ] Una sola migración Flyway: no aplica.

## Casos de uso de la fase (0)

Ninguno.

La clasificación es heurística (ver [[Inventario de casos de uso transaccionales]]): antes de implementar, el agente confirma cada caso leyendo el código y reclasifica si hace falta, anotando el cambio en el PR.
