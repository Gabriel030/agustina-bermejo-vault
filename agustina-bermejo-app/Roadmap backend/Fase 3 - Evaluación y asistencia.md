---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: diseñada
---

# Fase 3 — Evaluación y asistencia

Nota índice de la Fase 3 del [plan de fases de la spec funcional](https://docs.google.com/document/d/10PnhREbZvgq3ptXgaq5H1uyh6W19qp51v1Odrl8_hPY/edit?tab=t.0#heading=h.tx07vf15xg64) (sección 8): *"Servicio de carga de notas (GradeItem) respetando el EvaluationScheme de la comisión. Entidad y servicio de Attendance. Entidad y servicio de mesas de examen (ExamBoard/ExamSession). Reportes de rendimiento y asistencia por comisión. Pantallas de Docente y ampliación del panel de Preceptor."*

A diferencia de las tres specs de la Fase 2 (que combinaban diseño funcional y técnico en un solo documento), esta fase se documentó en **dos specs separadas** a pedido explícito: una funcional (casos de uso, reglas de negocio en lenguaje de producto, matriz de permisos) y una técnica (entidades, migraciones, algoritmos, endpoints) — pensadas para que un agente distinto pueda tomar la técnica y ejecutarla sin tener que releer la funcional entera.

## Specs de esta fase

1. 🔲 **[[Spec funcional - Evaluación y asistencia]]** — casos de uso (RF-DO-03 a 07, RF-AL-05 a 07, RF-PR-08 a 12), reglas de negocio, matriz de permisos, preguntas abiertas de producto. **Diseñada, todavía no revisada con el dueño.**
2. 🔲 **[[Spec técnica - Evaluación y asistencia]]** — entidades (`Attendance`, `ExamBoard`, `ExamBoardInstructor`, `ExamBoardRegistration`), resolución de la deuda técnica de `EvaluationScheme` (elimina 11 campos planos sin uso, agrega umbrales de nota), migración `V19`, algoritmo de recálculo automático de `status`/`finalScore` de la cursada, autorización de "comisión propia" del Docente (`CurrentInstructorService`, nuevo). **Diseñada, todavía no implementada.**

## Contexto verificado antes de diseñar

- `GradeItem` ya existe en el modelo completo (con `@Version` y CHECK de integridad) desde la Fase 1, pero sin ninguna capa de servicio — mismo punto de partida que tenían las entidades de Inscripciones académicas antes de esa spec.
- `EvaluationScheme` tiene una deuda técnica activa, ya señalada en la spec de Estructura académica: 11 campos `Double` sueltos sin uso en ningún service, que se solapan conceptualmente con lo que `GradeItem` debería cubrir de forma relacional. La spec técnica de esta fase la resuelve explícitamente.
- `SubjectSectionEnrollment.status` (`REGULAR`/`APPROVED`/`FAILED`) y `finalScore`/`finalGradeType` son campos fantasma hoy — ninguna lógica de negocio real los produce. Esta fase es la que los alimenta de verdad, cerrando la deuda técnica documentada explícitamente en la spec de Inscripciones académicas.
- Es la primera fase que necesita autorización a nivel de fila (no solo de rol): el Docente solo puede operar sobre sus propias comisiones, algo que hoy no existe ningún patrón para resolver — la spec técnica lo diseña calcando el patrón `CurrentStudentService` ya usado en Inscripciones académicas.

## Próximos pasos

- Revisar ambas specs con el dueño del producto — hay 3 preguntas abiertas de producto (umbrales de nota, tratamiento de `LATE`/`JUSTIFIED` en el cálculo de libre, tope de reintentos de final) que no se asumieron sin confirmar.
- Una vez aprobadas, ejecutar con el mismo flujo de las specs anteriores: plan de implementación → migraciones/entidades/repos/excepciones/servicios/DTOs/controllers → verificación con Testcontainers → PR contra `develop`.
