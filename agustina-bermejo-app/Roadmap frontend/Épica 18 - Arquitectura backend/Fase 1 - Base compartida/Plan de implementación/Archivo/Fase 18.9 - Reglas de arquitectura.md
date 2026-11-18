---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.9 — Reglas de arquitectura

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones
compartidas".

## Depende de

- [[Fase 18.3 - Limpieza de paquetes raíz]], [[Fase 18.4 - Billing con Money]],
  [[Fase 18.5 - Precios, asistencia y períodos]] y [[Fase 18.7 - Email normalizado]]
  terminadas. [[Fase 18.6 - Notas como Grade]] también, salvo que siga bloqueada: en ese
  caso la regla de notas entra congelada.
- **Queda sin resolver al terminar:** las violaciones congeladas (imports de repositorios
  de otra feature, ciclos). Se descongelan en la Fase 3 de la épica, a medida que se cortan
  los ciclos por proceso.

## Qué resuelve (funcional)

Hoy no hay ningún test de arquitectura: no está ArchUnit ni Spring Modulith en el
`pom.xml`. Sin eso, todo lo que ordena esta épica se puede desordenar en el próximo PR sin
que nadie lo note. En particular, el pedido de Gabriel de que la plata y los porcentajes
sean siempre Value Objects "a lo largo de todo el repo" necesita una regla que falle el
build, no solo una convención escrita.

Criterios de aceptación:

- Dado un PR que agrega a una `entity` o a un `dto` un campo `BigDecimal`, `Double`,
  `double`, `Float` o `float` cuyo nombre sugiera plata, porcentaje o nota, cuando corre
  `verify`, entonces falla con un mensaje que dice qué Value Object usar.
- Dado un PR que hace que `shared` importe algo de una feature, entonces falla.
- Dado un PR que agrega un import nuevo de un `repository` de otra feature, entonces falla.
  Los 106 que existen hoy quedan congelados y no fallan.
- Dado un PR que agrega un ciclo nuevo entre features, entonces falla. Los existentes
  quedan congelados.
- Dado un `*Service` dentro de un paquete `usecase` sin `@UseCase`, entonces falla.

## Patrón de diseño usado

No es un patrón de diseño de código. Es **fitness functions** (pruebas automáticas de una
propiedad de la arquitectura) con ArchUnit. El modo **freeze** (`FreezingArchRule`) guarda
las violaciones actuales en un archivo y solo falla con violaciones nuevas, para poder
adoptar las reglas sin arreglar toda la deuda primero.

## Reglas

En `src/test/java/.../architecture/ArchitectureTest.java`:

| Regla | Congelada |
|---|---|
| Ningún campo de `..entity..` ni de `..dto..` es `BigDecimal`/`Double`/`double`/`Float`/`float` si su nombre matchea `(?i).*(amount|price|fee|debt|balance|total|monto|cuota|matricula|percent|percentage|rate|grade|score|nota|promedio).*` | No (salvo notas si 18.6 sigue bloqueada) |
| Un campo `Percentage` expuesto en un `dto` termina en `Percent` o `Rate` | No |
| `..shared..` no depende de ningún paquete de feature | No |
| Ninguna clase importa `..<otra feature>.repository..` | Sí |
| Sin ciclos entre los paquetes de feature (`slices().matching("..backend.(*)..")`) | Sí |
| Las clases `*Service` en `..usecase..` tienen `@UseCase`; las de `..service..` no | No |
| Los controllers solo dependen de `usecase`, `service` y `dto` de su feature, y de `shared` | Sí |

La lista de nombres de la primera regla hay que ajustarla al implementar: correrla,
mirar qué atrapa y, si atrapa un campo legítimo (un contador que se llama `total`, por
ejemplo), afinar el patrón en vez de congelarlo.

**Actualización:** con la decisión de modularizar completo ([[Plan de implementación - Modularización]]), las reglas de ciclos, de repositorios de otra feature y de controllers **no se implementan con ArchUnit**: las cubre Spring Modulith desde M0. Esta fase queda con la regla de primitivos de plata, porcentaje y nota, la de `Percent`/`Rate` en DTOs, la de `@UseCase` y la de `shared` sin dependencias a features.

## Dependencias Maven

`com.tngtech.archunit:archunit-junit5` (scope test). Versión: la última estable al
implementar.

## Migración

Ninguna.

## Tests

La fase es en sí misma tests. Agregar además un test que pruebe que la regla de
primitivos funciona: una clase de fixture en `src/test` con un `BigDecimal amount` en un
paquete `..dto..` de test, verificada con `ArchRule.check` esperando la violación.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde con las reglas activas.
- [ ] El archivo de violaciones congeladas está commiteado y su tamaño figura en el PR
      (cuántas por regla).
- [ ] Prueba a mano: agregar `BigDecimal price` a un DTO cualquiera y confirmar que
      `verify` falla con un mensaje claro. Revertir.
- [ ] `docs/context/backend.md`: sección nueva "Reglas de arquitectura" que lista las
      reglas y explica cómo descongelar una violación.
