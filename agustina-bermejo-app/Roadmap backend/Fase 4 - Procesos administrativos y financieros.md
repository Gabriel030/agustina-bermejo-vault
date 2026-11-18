---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: diseñada
---

# Fase 4 — Procesos administrativos y financieros

Nota índice de la Fase 4 del [plan de fases de la spec funcional](https://docs.google.com/document/d/10PnhREbZvgq3ptXgaq5H1uyh6W19qp51v1Odrl8_hPY/edit?tab=t.0#heading=h.tx07vf15xg64) (sección 8): *"Apertura/cierre formal de ventanas de inscripción por Term. Entidad simplificada de pagos (Payment/Invoice) — reemplaza el flag suelto Student.defaulter. Emisión de constancias en PDF. Implementación completa del proceso de egreso (sección 6.a) con el paso de aprobación del Director. Pantallas de Administrativo (gestión de aranceles, conciliación de pagos) y del Director (dashboard de aprobaciones y reportes globales)."*

A diferencia de la Fase 3 (funcional/técnica separadas), esta fase vuelve al formato combinado de las specs de Fase 2 — un solo documento con casos de uso, decisiones y diseño técnico juntos.

## Spec de esta fase

1. 🔲 **[[Spec - Procesos administrativos y financieros]]** — facturación y pagos (`Invoice`/`Payment`, registro interno sin pasarela), constancias en PDF (`REGULAR_STUDENT`/`APPROVED_SUBJECTS`, sin persistencia), flujo de egreso con aprobación del Director (`GraduationRequest`), override manual de ventana de inscripción por `Term`, y excepciones del Director (`DirectorApprovalRequest`, RF-DI-03 — solo el flujo de solicitud/decisión, sin el efecto de desbloqueo automático). Migración `V21`. **Diseñada, todavía no implementada.**

## Contexto verificado antes de diseñar

- `Student.defaulter` es código muerto (grep exhaustivo: cero lecturas/escrituras) — mismo patrón de deuda técnica que los 11 campos de `EvaluationScheme` resueltos en Fase 3. Esta fase lo reemplaza por un cálculo real de deuda a partir de `Invoice`/`Payment`.
- `Term.enrollmentStart`/`enrollmentEnd` ya existen y ya se validan desde Inscripciones académicas — esta fase agrega un override manual encima, no reemplaza esa validación.
- `ProgramEnrollment.status` ya tiene `COMPLETED` y `completionDate` ya existe; `ProgramEnrollmentService.calcularProgreso` ya devuelve `elegibleParaCompletar` — el egreso reusa esto tal cual, sin tocar ese código.
- **RF-AD-03 (gestión de aranceles) ya está implementado** (`ProgramService.editar`/`CourseService.editar` ya actualizan `price`) — no hay nada que agregar para esa funcionalidad.
- No hay librería de PDF en el proyecto — se elige PDFBox (Apache License, sin restricciones de uso comercial).
- Las constancias se diseñan **sin entidad propia**: se generan on-demand a partir de datos que ya existen, mismo criterio que "libre por inasistencias" en Evaluación y asistencia (nunca persistir lo que es 100% derivable).

## Decisión de diseño no trivial

RF-DI-03 (excepciones del Director: examen fuera de término, condonación de correlatividad) se modela con el flujo de solicitud/aprobación (`DirectorApprovalRequest`), pero **esta fase NO implementa el efecto real de la aprobación** — que una excepción aprobada destrabe la validación correspondiente en `ExamBoardRegistrationService`/`SubjectSectionEnrollmentService` es un cambio invasivo sobre código de dos specs ya implementadas y probadas, y se documenta explícitamente como deuda técnica pendiente en vez de improvisarlo sin diseño propio.

## Próximos pasos

- Revisar la spec con el dueño del producto — 5 preguntas abiertas menores (criterio exacto de "regular" para la constancia, catálogo de tipos de constancia adicionales, si hace falta historial de constancias emitidas, reintentos de egreso rechazado, catálogo de `ExceptionType`).
- Una vez aprobada, ejecutar con el mismo flujo de las cuatro specs anteriores: plan de implementación → migración/entidades/repos/excepciones/servicios/DTOs/controllers → verificación con Testcontainers → rama nueva (`feature/procesos-administrativos-financieros`) → PR contra `develop`.
