---
proyecto: agustina-bermejo-app
tipo: spec
epica: E16
fecha: 2026-11-28
---

# E16 — Brecha y rebanadas (28-nov)

Relacionadas: [[Épica 16 - Features avanzadas diferidas]], [[Épica 14 - Equivalencias y reconocimiento de créditos]], [[Tablero de control]].

## 1. Resumen

E16 es un backlog diferido, pero **dos de sus seis features ya se construyeron sin pasar por la épica**: el versionado del plan de estudios (E34-B) y el circuito de egreso (E34-A, E21). La nota de la épica está desactualizada: dice que ambas requieren un rediseño futuro y no es así. **Avance real: 2 de 6 features en backend; 0 % de las otras 4.** Esta nota las audita una por una con evidencia y opina si siguen teniendo sentido.

## 2. Estado y veredicto por feature

| # | Feature | Estado | Evidencia | Veredicto |
|---|---|---|---|---|
| 1 | Versionado del plan (Catalog Year) | HECHO en backend, PARCIAL en front | `CurriculumPlan` (DRAFT, ACTIVE, EXPIRED), `CurriculumPlanController` (crear, editar, activar, vencer, materias), `program_enrollment.plan_id` y cohorte con plan (V495, #1665), progreso por plan (#1681, #1693), `POST /program-enrollments/{id}/plan-change`. No hay pantalla que llame a `curriculum-plans` ni a `plan-change` | Sacarla de E16: está construida. Queda la pantalla de planes (ver 16-A) |
| 2 | Circuito de egreso y titulación | HECHO en lo central | `graduation`: solicitud de egreso (`GraduationRequest*`), `GraduationEligibilityChecker`, auto-solicitud, cierre de matrícula, aprobación automática tras término (#1755), certificado con QR y verificación pública (E21: #561, #682) | Sacarla de E16. Falta del lado de E21 lo que ya figura ahí (lote, revocación, Mis certificados) y la entrega de título oficial, que es trámite externo |
| 3 | Micro-credenciales y badges | FALTA | grep sin resultados en backend ni front | Descartar por ahora: sin demanda y requiere estándar externo; el certificado de curso con QR ya cubre el caso útil |
| 4 | Educación por competencias (CBE) | FALTA | sin rastro | Descartar: implica rediseñar evaluación completa; no aplica a un instituto con plan por materias |
| 5 | Workflow de cambios curriculares | PARCIAL | los planes tienen estados y se activan por `change_program_status`; no hay propuesta, revisión ni aprobación institucional. Existe `DirectorApprovalRequest` como patrón reusable | Mantener diferida, con un posible mínimo viable (16-C) |
| 6 | Reconocimiento de aprendizajes previos (RPL) | FALTA | depende de E14, cuyo núcleo ya existe | Mantener diferida; es una variante de E14-1 con otro origen |

## 3. Propuesta de rebanadas

Solo para lo que tiene sentido; lo descartado no genera rebanadas.

### E16-A — Pantalla de planes de estudio versionados
- **Alcance:** en el detalle de carrera, lista de planes con estado, crear borrador copiando el vigente, editar materias del borrador, activar y vencer con el diálogo de consecuencias (alumnos afectados); mostrar el plan de cada matrícula y exponer el cambio de plan de una matrícula con su advertencia.
- **Tipo / tamaño:** C / L. **Depende de:** nada (backend listo). **Mockup: sí.** **[Opus negocio]** (activar y vencer un plan cambia el estado académico de alumnos).
- **Aceptación:**
  - Dada una carrera con plan ACTIVE, cuando el Director crea un borrador y lo activa, entonces los alumnos previos siguen en su plan y los nuevos ingresan al activo.
  - Dado un plan con matrículas, cuando se intenta vencer, entonces el diálogo muestra cuántas matrículas lo usan y exige motivo.
  - Dado un cambio de plan de una matrícula, entonces el front muestra la advertencia `PLAN_CHANGED_AFTER_ENROLLMENT` y lo que cambia en el progreso.
  - Dado un Preceptor, entonces solo lectura.

### E16-B — Cierre documental del circuito de egreso
- **Alcance:** no es código: actualizar el tablero y la nota de la épica con la evidencia de arriba y cerrar lo que quede como deuda de E21.
- **Tipo / tamaño:** A / S. **Depende de:** nada.
- **Aceptación:**
  - Dado el tablero, cuando se revisa, entonces E16 lista 1 y 2 como cumplidas con su referencia y no como pendientes.

### E16-C — Propuesta y aprobación de cambios de plan (mínimo)
- **Alcance:** que activar un plan nuevo pase por un pedido a Dirección reusando `DirectorApprovalRequest` (tipo nuevo `PLAN_ACTIVATION`) con justificación, en vez de un workflow completo tipo Curriculog.
- **Tipo / tamaño:** B / M. **Depende de:** E16-A. **[Opus negocio].**
- **Aceptación:**
  - Dado un Administrativo, cuando pide activar un plan, entonces queda pendiente y no cambia nada hasta que el Director aprueba.
  - Dada la aprobación, entonces el plan queda ACTIVE y se audita actor y motivo.
  - Dado un rechazo, entonces el borrador sigue editable y la justificación del rechazo queda visible.

## 4. Preguntas de negocio para Gabriel

1. ¿Confirmás sacar versionado y egreso de E16 y marcarlos cumplidos? **Recomendación:** sí; evita que el tablero siga diciendo que son los cambios de modelo "más disruptivos" cuando ya están en develop.
2. ¿Hay hoy un cambio de plan previsto en el instituto (para priorizar E16-A)? **Recomendación:** si no hay uno a la vista, dejar E16-A en espera; si lo hay, es la primera, porque hoy los planes solo se manejan por API.
3. ¿Se descartan micro-credenciales y CBE? **Recomendación:** sí, borrarlas de la épica; si algún día hay demanda se reabren con spec nueva.
4. ¿Alcanza con que el Director apruebe la activación de un plan (E16-C) o querés un circuito formal con comité? **Recomendación:** el pedido al Director; el comité no tiene sentido en un instituto de este tamaño.
5. ¿RPL se fusiona con E14 como un tipo de origen de la solicitud? **Recomendación:** sí, cuando exista E14-1, agregando un valor de origen (laboral, no formal) con otro conjunto de adjuntos; sin épica aparte.
