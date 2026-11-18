---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: completada (100 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 4 — Oferta académica (aulas, horarios y ciclos)

La feature nueva más grande de todo el roadmap, derivada de las 10 pantallas de Oferta académica del Preceptor en [[Diseño UI - Vidrio Líquido]]. A diferencia de las Épicas 2 y 3, esta **requiere backend nuevo de punta a punta** — verificado contra el código real: `SubjectSection.schedule`/`CourseSubjectSection.schedule` son hoy texto libre (`String`), no existe ningún concepto de Aula/sede, y no existe ningún estado de aprobación a nivel de "ciclo" (conjunto de comisiones de una carrera en un período).

## Fases de esta épica

1. 🔲 **[[Spec - Backend, aula y horario estructurado]]** — entidad `Classroom`, horario estructurado (día + hora inicio/fin) reemplazando el texto libre, y el algoritmo de detección de conflicto (misma aula, mismo día, horario solapado). **Diseñada, todavía no implementada. Primera fase de la épica — bloquea a las 2 y 4.**
2. 🔲 **[[Spec - Backend, ciclo académico y aprobación]]** — entidad `AcademicOfferingCycle` (agrupa comisiones de una carrera o curso en un período, con estado Borrador/Pendiente/Aprobado/Rechazado), y el flujo de aprobación del Director. **Diseñada, todavía no implementada. Depende de la Fase 1 (una comisión de un ciclo necesita aula/horario estructurado para poder validar conflicto al aprobar). Bloquea a la Fase 4.**
3. 🔲 **[[Spec - Frontend, bandeja y detalle de oferta]]** — la bandeja de ciclos, el detalle de carrera (lista de materias) y de curso, y el calendario como vista secundaria. **Diseñada, todavía no implementada. Depende de las Fases 1 y 2 (necesita datos reales de aula/horario/ciclo para mostrar).**
4. 🔲 **[[Spec - Frontend, wizard de alta y modificación de ciclo]]** — el flujo de 3 pasos (Materias → Profesores → Aula y horario) + Resumen, y el flujo de modificación de una comisión ya aprobada. **Diseñada, todavía no implementada. Depende de las 3 fases anteriores — es la última pieza de la épica.**

## Por qué esta fase no puede saltarse ni acortarse

El pedido original (mostrar la oferta académica del Preceptor) escaló durante el proceso de mockup a un modelo de dominio nuevo completo: aulas con capacidad, horarios estructurados con validación de solapamiento, y un flujo de aprobación de ciclo completo con activación automática de inscripciones por fecha (esto último SÍ ya existe — reusa `Term.enrollmentStart`, no es trabajo nuevo). Cada una de las 4 fases es un cambio de dominio real, no una pantalla más — de ahí que se banquen su propia numeración dentro de la épica en vez de compartir fase con otras pantallas.

## Decisión de diseño pendiente de confirmar con producto

**¿Un "ciclo" de Curso agrupa varias comisiones o es 1:1 con el propio Curso?** Para una Carrera, un ciclo agrupa N materias/comisiones (así se diseñó el wizard). Para un Curso, [[Preceptor · Detalle de curso]] muestra que "el curso ES la unidad, no contiene materias" — la lectura más consistente es que el ciclo de un Curso tiene una sola comisión (la del curso mismo), pero **esto no se confirmó explícitamente en la conversación de diseño** y queda como pregunta abierta en [[Spec - Backend, ciclo académico y aprobación]]. No bloquea el arranque de la Fase 1 ni 2 para Carreras, sí bloquea terminar el soporte de Cursos en la Fase 2.

## Próximos pasos

Orden estricto: Fase 1 → Fase 2 → (Fase 3 y Fase 4 pueden empezar su maquetación de componentes en paralelo una vez que la Fase 2 defina los DTOs de respuesta, pero necesitan datos reales del backend para terminar de integrarse).

## Gaps identificados (2026-08-29, sin fase asignada todavía)

Surgieron al discutir [[Spec - Docente, configuración de evaluación y mesas]] (Épica 3 Fase 5) — el usuario describió un flujo más amplio de gestión académica; se separó lo que ya cubre esta épica de lo que queda pendiente:

- **Alta de una carrera** (años, materias, currícula, créditos) — el backend ya existe (`ProgramController`/`ProgramSubjectController`, rol ADMINISTRATIVO, con prerrequisitos), pero no hay ninguna pantalla frontend. Confirmado con el usuario que es un flujo **separado** de la apertura de ciclo: se da de alta la carrera una sola vez (evento raro, currícula/créditos casi no cambian), y después año a año se abren ciclos sobre esa carrera ya existente — tal como ya asume el wizard de Fase 4 de esta épica. Falta asignarle una fase propia (probablemente Fase 0, antes de la Fase 1, ya que el wizard de ciclo actual asume carreras ya existentes).
- **Copiar la configuración del cuatrimestre anterior** al abrir un ciclo nuevo (traer profesor/aula/horario de la materia si ya se venía dictando, como propuesta editable en vez de partir de cero) — no está en las specs actuales de Fase 4 (wizard). A sumar como decisión de diseño al retomar esa fase.
- **Asignación del `EvaluationScheme`** (esquema de evaluación institucional, ver [[Spec - Docente, configuración de evaluación y mesas]]) al crear una materia dentro del wizard de ciclo — punto de enganche entre esta épica y la Épica 3 Fase 5, a incorporar cuando se retome la Fase 4 de esta épica.

## Extensión: Modalidad de cursada (4-nov-2026)

Modalidad presencial/online/híbrida y requisitos de aula, horarios y enlace por modalidad. Spec escrita, pendiente de decisiones de Gabriel: [[Plan de implementación - Modalidad de cursada]] (fases 1 a 4 en la carpeta `Modalidad de cursada/`).

## Extensión: Indicador de disponibilidad de aula (4-nov-2026)

Chequeo previo informativo de aula y horario al crear o editar comisiones. Mockup en revisión: [[Preceptor · Disponibilidad de aula y horario]].
