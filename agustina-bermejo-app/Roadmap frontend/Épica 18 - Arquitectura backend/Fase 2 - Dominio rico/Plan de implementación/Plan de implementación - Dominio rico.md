---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: diseñado, no implementado
---

# Plan de implementación — Dominio rico (Épica 18 Fase 2)

Índice maestro de [[Épica 18 - Arquitectura backend]] Fase 2. Hace que **cada entidad
controle sus propias reglas**:
- las transiciones de estado (`approve`, `reject`, `submit`, `withdraw`…) viven en la
  entidad y validan desde qué estado se puede pasar;
- las clasificaciones de estado ("¿esta inscripción está activa?", "¿esta asistencia
  cuenta como falta?") viven en el enum;
- las decisiones de negocio que hoy están en services grandes pasan a objetos de dominio
  con nombre.

Es la propuesta G2 del [informe](https://claude.ai/artifact/FLDmMLNzkG5LVPPuMxqN4j),
junto con G13, F2, F7, F8, F10, F17, P4b y P6b.

## Método

- **D0** fija las piezas compartidas y la regla automática. Un agente.
- **D1.\<módulo\>** aplica el patrón en un módulo. Siete agentes en paralelo, uno por
  módulo, porque después de la [[Plan de implementación - Modularización|Fase 3]] cada
  módulo está aislado.
- **D2** cierra. Un agente.

Cada agente lee solo [[Fase D0 - Convenciones de dominio]] (ya mergeada), su sección de
[[Fase D1 - Dominio rico por módulo]] y las convenciones de acá.

## Punto de partida (medido en `develop` `2983ad8`)

- **80 llamadas a `setStatus` fuera de las entidades:** academicstructure 22, enrollment
  20, attendance 12, evaluation 11, billing 8, identity 4, graduation 3. El detalle por
  archivo y línea está en la sección de cada módulo de D1.
- **8 entidades ya tienen métodos de transición:** `Subject`, `AcademicOfferingCycle`,
  `Attendance`, `PaymentReceipt`, `Invoice`, `ProgramEnrollmentApplication`,
  `ProgramEnrollment` y `GraduationRequest`. **`ProgramEnrollmentApplication` es la
  referencia** del patrón.
- **24 enums de estado.**

## Tabla de fases

| Fase | Qué | Agentes | Documento |
|---|---|---|---|
| D0 | `Decision` embebible en `shared`, convención de transiciones en enums y entidades, regla de ArchUnit que prohíbe `setStatus` público en entidades (con línea base por módulo) | 1 | [[Fase D0 - Convenciones de dominio]] |
| D1 | Siete paquetes: D1.identity, D1.academicstructure, D1.enrollment, D1.attendance, D1.evaluation, D1.billing y D1.graduation | hasta 7 | [[Fase D1 - Dominio rico por módulo]] |
| D2 | Regla sin línea base; `docs/context/backend.md` con la sección "Dominio" | 1 | [[Fase D2 - Cierre de dominio rico]] |

## Convenciones

- Las mismas de [[Plan de implementación - Modularización]] (propiedad de archivos,
  contrato HTTP congelado, tests de caracterización intocables, verificación por PR).
- Un agente de D1 solo toca su módulo. Si una transición se dispara desde otro módulo,
  ese otro módulo ya la llama a través de la API (Fase 3). Acá solo cambia la
  implementación interna.
- **Ningún cambio de reglas de negocio** salvo los marcados explícitamente como
  corrección. Los fixes de QA ronda 3 ya están mergeados. Si al encapsular una transición
  aparece un camino ilegal que hoy funciona, se escribe primero un test de
  caracterización con el comportamiento actual, se consulta a Gabriel y recién después se
  corrige.

## Depende de

- [[Plan de implementación - Modularización]] completa (M6 mergeada).
- Fase 1 completa.
