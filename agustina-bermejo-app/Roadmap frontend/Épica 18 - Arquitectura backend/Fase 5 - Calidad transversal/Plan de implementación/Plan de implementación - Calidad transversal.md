---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: diseñado, no implementado
---

# Plan de implementación — Calidad transversal (Épica 18 Fase 5)

Índice maestro de [[Épica 18 - Arquitectura backend]] Fase 5. Reúne las propuestas del
[informe](https://claude.ai/artifact/FLDmMLNzkG5LVPPuMxqN4j) que no encajaban en las
fases 1 a 4, para que **ninguna quede sin lugar**:
- G10 (`Clock` y fixtures de test), G11 (seguridad declarativa y config validada) y G12
  (aspecto sobre `@UseCase`);
- F1 (puerto de pasarela de pago), F4 (roster sin N+1), F15 (preferencias de
  notificación) y F14/B12 (máximo de inasistencias configurable);
- la paginación de listados, desactivar OSIV y lo necesario para escalar a más de una
  instancia.

A diferencia de las otras fases, estos paquetes son **independientes entre sí**. Cada uno
se dispara cuando se cumple su condición de arranque, sin esperar a los demás.

## Paquetes de trabajo

Todos en [[Fase Q - Paquetes de calidad transversal]], una sección autocontenida por
paquete.

| Paquete | Qué | Toca | Se dispara cuando |
|---|---|---|---|
| Q1 | Puerto `PaymentGatewayClient` para Mercado Pago | billing | Después de la Fase 3, M5.billing. Antes, si se suma una segunda pasarela |
| Q2 | Consultas sin N+1: roster de asistencia, beneficios de promoción perdidos, y un test que cuente queries | attendance, billing | **Ya** (prioridad alta: es lo que más afecta la velocidad que percibe un instituto). Coordinar con la ola de la Fase 3 en curso, porque toca esos módulos |
| Q3 | Paginación de listados que crecen, con front | identity, attendance, graduation, evaluation, notification y front | Después de F1 de la Fase 3 (el front ya está por módulo) |
| Q4 | Respetar las preferencias de notificación | notification | Junto con la Épica 5 Fase 2 (WhatsApp), o antes si se agrega email de notificaciones |
| Q5 | `Clock` inyectado y fixtures de test compartidos | todos | Entre olas de la Fase 3 (toca todos los módulos), o después de la Fase 3, módulo por módulo |
| Q6 | Seguridad declarativa: meta-anotaciones de rol, bean `@sectionAccess` y `@ConfigurationProperties` validadas | todos los controllers y la config | Después de M4 de la Fase 3 (necesita `SectionQueries`) |
| Q7 | Observabilidad por use case: aspecto sobre `@UseCase` con métrica de duración y resultado | `shared` y config | **Ya**: es independiente y suma a la Épica 17 (dashboards). Clave para poder monitorear el producto vendido |
| Q8 | Desactivar OSIV (`spring.jpa.open-in-view=false`) | config y donde aparezcan `LazyInitializationException` | Después de Q2 y de la Fase 3 completa |
| Q9 | Asistencia mínima por carrera (70% por defecto), redondeo hacia arriba, sobre las clases dictadas hasta el momento, sin contar las canceladas (B12) | academicstructure, attendance, front | Después de 18.5. Regla completa decidida |
| Q10 | Escalado horizontal: almacenamiento de archivos compartido y rate limit distribuido | `shared/storage`, identity | Cuando se decida correr más de una instancia o multi-tenant ([[Épica 19 - Venta multi-instituto]]) |

## Convenciones

- Las de [[Plan de implementación - Modularización]]: un agente por paquete, propiedad de
  archivos, contrato HTTP congelado **salvo Q3 y Q9**, que lo cambian a propósito y
  adaptan el front en el mismo PR. Tests de caracterización intocables.
- Si un paquete se dispara mientras corre una ola de la Fase 3 que toca los mismos
  módulos, espera a que esa ola mergee.

## Pruebas de sistema (Q11 a Q15)

Agregado el 8 de octubre de 2026. Incorpora las herramientas que `docs/context/testing.md`
marca como "Propuesto": auditoría de dependencias, matriz de autorización rol × endpoint,
contrato OpenAPI front-back, E2E con Playwright y carga con k6. Por tamaño, tiene su
propio plan y un documento por paquete: [[Plan de implementación - Pruebas de sistema]].

| Paquete | Qué | Se dispara cuando |
|---|---|---|
| Q11 | [[Fase Q11 - Auditoría de dependencias]] | Ya (necesita `NVD_API_KEY`) |
| Q12 | [[Fase Q12 - Matriz de autorización rol × endpoint]] | Después de Q13a; **antes de Q6** |
| Q13 | [[Fase Q13 - Contrato OpenAPI front-back]] | Q13a ya (mejor antes de V2-02d2); Q13b después de Q13a |
| Q14 | [[Fase Q14 - E2E en navegador con Playwright]] | Q14a ya; Q14b con PR #180, V2-02d2 y V2-11b |
| Q15 | [[Fase Q15 - Pruebas de carga con k6]] | Q15a después de Q14a; Q15b con V2-11a y V2-11b |
