---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en curso
---

# Épica 18 — Arquitectura backend

Hacer que el backend sea más fácil de leer, de extender y de escalar sin cambiar lo que
hace para el usuario. Surge de la revisión de arquitectura del 3 de octubre de 2026: cinco
agentes revisaron capa de aplicación, modelo de dominio, acoplamiento entre features,
persistencia y aspectos transversales, y los hallazgos se verificaron contra `develop`.

Informe completo, con evidencia `archivo:línea`, matriz de acoplamiento y la lista de lo
que **no** se recomienda hacer: [Revisión de arquitectura backend](https://claude.ai/artifact/FLDmMLNzkG5LVPPuMxqN4j).

Es transversal: no pertenece a ningún rol ni pantalla. Los errores concretos que encontró
la revisión (B1 a B21) **no** están en esta épica: se asignaron a los PRs de QA ronda 3 y a
`fix/backend-hardening` (ver [[Deuda técnica y gaps de QA]] y la sesión de Roadmap).

## Vigente ahora

- **Facturación:** [[Propuesta - Motor de facturación v2]] (diseño y fases V2-00…V2-17), [[Registro de decisiones de facturación]], [[Estrategia de pruebas - Motor de facturación v2]], [[Arquitectura y patrones - Motor de facturación v2]], [[Fase V2-00 - Registro de decisiones y validaciones de configuración]].
- **Facturación, fases nuevas (10-oct):** [[Fase V2-18 - Avisos de cobranza]] y [[Fase V2-19 - Tablero mensual de facturación]] (absorbe el dashboard de la Épica 8 F4).
- **Mockup de contracargo y revocación de pagos (V2-04c2):** [[Administrativo · Facturación — Contracargo y revocación de pagos]] (en revisión, 24-oct).
- **Operación:** [[Tablero de ejecución]] y [[Protocolo de agentes]].
- **Después:** Fase 3 (Modularización), Fase 2, Fase 4 y Fase 5, abajo.
- **Historia:** las fases 18.1 a 18.15, la auditoría de blindaje y la investigación de matrículas están archivadas en las subcarpetas `Archivo/` de la Fase 1.

## Decisiones de producto que condicionan la épica

Tomadas por Gabriel el 3 de octubre de 2026:

- La plata se maneja como `Money` con moneda explícita y obligatoria. No se asume que un
  monto es en pesos: el objeto lo dice.
- Los porcentajes viajan en la API de 0 a 100, en campos con sufijo `Percent`. El dominio
  guarda la fracción.
- Redondeo comercial (`HALF_UP`) a 2 decimales, por línea.
- Las notas son Value Object (`Grade`), siempre de 1 a 10 con hasta 2 decimales.
- La plata se muestra siempre con 2 decimales.
- La asistencia justificada no cuenta como inasistencia.
- Un docente solo ve las mesas de examen donde integra el tribunal.
- El egreso se bloquea con cualquier factura impaga, vencida o no.

## Fases de esta épica

| # | Fase | Qué agrega | Depende de |
|---|---|---|---|
| 1 | [[Plan de implementación - Base compartida]] | **Mergeado 18.1–18.12a, 18.13a; queda el Motor de facturación v2.** Value Objects compartidos (dinero, porcentaje, ajuste, nota, rango de fechas, email), jerarquía de excepciones, limpieza de paquetes raíz, logs, ShedLock, índices y reglas de ArchUnit | Fixes de QA ronda 3 mergeados |
| 2 | [[Plan de implementación - Dominio rico]] | Transiciones de estado dentro de las entidades con `Decision`, clasificaciones en los enums, `GradingPolicy`, invariantes de `Invoice`, `CollectionsPolicy.evaluate`. 7 agentes en paralelo, uno por módulo | Fase 3 |
| 3 | [[Plan de implementación - Modularización]] | Monolito modular completo con Spring Modulith: capas sin ciclos, API pública por módulo, eventos con registro (Outbox) para efectos externos, front reorganizado por módulo, `verify()` obligatorio. Organizado en olas paralelizables con agentes | Fase 1 (excepto que M0, M1, M2 y F0 pueden empezar con 18.2 y 18.3 mergeadas) |
| 4 | [[Plan de implementación - Programa y Curso]] | Strategy `OfferingKind` para los 14 pares de use cases gemelos (carrera y curso). Sin unificar tablas | Fases 2 y 3 |
| 5 | [[Plan de implementación - Calidad transversal]] | 10 paquetes independientes (pasarela de pago, N+1, paginación, preferencias de notificación, `Clock`, seguridad declarativa, métricas por use case, OSIV, máximo de inasistencias, escalado horizontal), cada uno con su condición de arranque | Variable: cada paquete dice cuándo se dispara |

## Fuera de esta épica, con lugar asignado

- **Errores B1 a B22:** PRs de QA ronda 3 y `fix/backend-hardening` (sesión de Roadmap).
- **Sentry y alertas:** [[Épica 17 - Observabilidad]], fases 3 y 6.
- **Venta, despliegue y multi-tenancy:** [[Épica 19 - Venta multi-instituto]].
- **Deuda de `@Transactional` en casos de uso (R10, D4 del ADR 0002):** [[Épica 22 - Transacciones en especialistas]].

## Orden de ejecución

```mermaid
flowchart LR
    QA["QA ronda 3 mergeada"] --> F1["Fase 1: base compartida"]
    F1 --> F3["Fase 3: modularización"]
    F3 --> F2["Fase 2: dominio rico"]
    F2 --> F4["Fase 4: Programa y Curso"]
    F5["Fase 5: paquetes independientes"] -. cada uno según su condición .-> F3
```

La numeración de las fases es histórica: el orden real lo da el diagrama. La Fase 3 va
antes que la 2 porque, con los módulos aislados, el dominio rico se paraleliza por módulo.

## Descartado a propósito

Ver la sección "Lo que no recomendamos" del informe: `UseCase<I,O>` con `execute()`
genérico, hexagonal completa, microservicios y micro-frontends (el monolito modular deja la
puerta abierta a extraer un módulo si algún día hace falta), State pattern con una clase
por estado, MapStruct, desactivar OSIV antes de resolver los N+1.

## Mockups
- [[Gestión · Emisión mensual]] — pantalla 11b-F1, operación de la corrida mensual (mockup en revisión)
