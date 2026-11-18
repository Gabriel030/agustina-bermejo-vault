---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase PC1 — Unificación por módulo

Parte de [[Plan de implementación - Programa y Curso]]. **Tres paquetes en paralelo**.

## Depende de

- [[Fase PC0 - Patrón de variante de oferta]] mergeada.
- **Queda sin resolver al terminar:** nada. Los services gemelos con lógica distinta
  quedan como están, por decisión escrita en el plan.

## Archivos propios

El módulo propio.

## Qué resuelve (funcional)

Nada visible. Cada operación de carrera y curso queda escrita una vez.

Criterios de aceptación:

- Dado cada par de la sección, entonces queda un solo use case con `OfferingKind`, y las
  dos rutas responden igual que antes.
- Dados los tests de caracterización y Karate, entonces pasan sin cambios.

## Patrón de diseño usado

**Strategy**, reutilizado tal cual de [[Fase PC0 - Patrón de variante de oferta]].

## PC1.attendance

Siete pares (PC0 hizo el de riesgo):
- `CancelXSectionClassSession`, `GetXSectionAbsenceReport`,
  `GetXSectionAttendanceHistory`, `GetXSectionClassSession`, `GetXSectionRoster`,
  `ListXEnrollmentAttendance` y `LoadXSectionAttendance`.
- También las ramas duplicadas de `SectionRosterBuilder`, `AttendanceRiskCalculator` y
  `AttendanceHistoryBuilder`.
- Después de unificar, separar `AttendanceController` (hoy recibe 21 dependencias) en
  carga, clases y reportes, conservando las rutas.

## PC1.billing

Cinco pares: `CreateAdHocInvoiceForXEnrollment`, `CreatePaymentPlanOptionForX`,
`CreatePromotionForX`, `GrantScholarshipForX` y `SelectPaymentPlanForX`. Este último es
el que más difiere (26 líneas en la revisión): unificar solo lo común y dejar en la
variante lo propio de cada tipo, sin forzarlo.

## PC1.evaluation

Las ramas de carrera y curso de `GradeItemService` y de `GradingPolicy` (si D1 ya la
extrajo): carga de nota, cálculo de condición y validación de pertenencia.

## Migración

Ninguna.

## Tests

- Los de caracterización y Karate, sin cambios.
- Por cada use case unificado, un test con las dos variantes.

## Verificación

- [ ] `verify` en verde.
- [ ] El PR lista los pares unificados y los que se dejaron sin unificar, con su motivo.
