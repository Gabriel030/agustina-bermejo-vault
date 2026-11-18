---
proyecto: agustina-bermejo-app
tipo: plan de implementación
épica: 14
estado: sin spec (a definir)
---

# Épica 14 — Equivalencias y reconocimiento de créditos

## Concepto

Permite que un alumno solicite el reconocimiento de materias cursadas en otra institución (o en otra carrera de la misma institución) como equivalentes a materias de su plan de estudios. El DIRECTOR o ADMINISTRATIVO revisa y aprueba o rechaza cada solicitud.

Presente en todos los SIS serios: SIU Guaraní, Banner, PeopleSoft, Workday. Estándar en el sistema universitario argentino.

## Depende de

- [[Épica 10 - Gestión académica]] completa (necesita el modelo de plan de estudios, materias y ProgramSubject).
- El alumno ya tiene un legajo y una carrera activa (Épicas 2, 8 y 9).

## Tabla de fases

| Fase | Contenido | Tipo |
|---|---|---|
| [[Fase 14.1 - Backend, modelo de equivalencias]] | Entidades: `EquivalenceRequest`, `EquivalenceRule`; workflow solicitud → revisión → aprobación/rechazo; endpoint de evaluación | Backend |
| [[Fase 14.2 - Frontend admin, gestión de equivalencias]] | Panel para DIRECTOR/ADMINISTRATIVO: listado de solicitudes pendientes, detalle, aprobación/rechazo, tabla de reglas preconfiguradas | Frontend |
| [[Fase 14.3 - Frontend alumno, solicitud de reconocimiento]] | Formulario del alumno: seleccionar materia interna, describir la materia externa, adjuntar programa y certificado; ver estado de sus solicitudes | Frontend |

## Conceptos clave del dominio

- **EquivalenceRule**: regla preconfigurada por la institución. "La materia X de la Universidad Y es equivalente a nuestra materia Z." Evita revisiones manuales repetidas para las mismas combinaciones.
- **EquivalenceRequest**: solicitud individual de un alumno para una materia específica. Puede o no tener una regla preexistente. Tiene estados: PENDING → APPROVED | REJECTED.
- **Equivalencia parcial**: una materia externa puede ser equivalente solo al N% de una interna (ej. aprueba la cursada pero no el final).
- **Equivalencia múltiple**: N materias externas = 1 interna, o 1 = N. Más adelante, si hay demanda.

## Lo que queda fuera de esta épica

- Equivalencias automáticas sin intervención humana (requerirían integración con sistemas externos de otras instituciones).
- Equivalencias al cambiar de carrera dentro de la misma institución — se implementarán como variante del mismo flujo, pero en una fase posterior.
- Reconocimiento de aprendizajes previos (RPL/PLA) — diferido a [[Épica 16 - Features avanzadas diferidas]].
