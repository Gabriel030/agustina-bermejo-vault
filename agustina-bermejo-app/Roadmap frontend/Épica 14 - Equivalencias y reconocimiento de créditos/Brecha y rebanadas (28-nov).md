---
proyecto: agustina-bermejo-app
tipo: spec
epica: E14
fecha: 2026-11-28
---

# E14 — Brecha y rebanadas (28-nov)

Relacionadas: [[Épica 14 - Equivalencias y reconocimiento de créditos]], [[Tablero de control]].

## 1. Resumen

El tablero dice 0 % y "sin código", y eso es falso. La épica se resolvió por otra vía: la spec E2 2.4b (Issue #1336, aprobada con las 10 recomendaciones) implementó el **registro institucional directo** de equivalencias: el Administrativo o el Director carga la equivalencia con resolución y documento, sin solicitud previa del alumno. La nota de la épica (3 fases: solicitud → revisión → aprobación, reglas preconfiguradas, formulario del alumno) describe otro modelo, y ese modelo es lo que falta. **Avance real estimado: 55 %** (el núcleo que cambia el estado académico está hecho; falta el circuito de solicitud y las reglas).

## 2. Qué está hecho (evidencia)

| Paquete | Estado | Evidencia |
|---|---|---|
| Modelo `subject_equivalence` (ACTIVE/VOIDED, unique parcial, auditoría, 3 permisos) | HECHO | V460, V468; #1341 |
| Una sola fuente de "aprobada" (`SubjectApprovalLookup`) y equivalencia en los 5 consumidores | HECHO | #1362; E34-B P2 #1681 y #1693 |
| Endpoints: GET staff, GET `/me`, POST alta, POST void | HECHO | `SubjectEquivalenceController`, #1363 |
| Notificación al alumno (alta y anulación) | HECHO | #1453, #1461 |
| Front staff: sección Equivalencias y carga/anulación en la ficha, pestaña Plan de estudio | HECHO | #1456, #1457, #1468 |
| Efecto en correlativas, créditos, promedio, proyección, egreso | HECHO | #1362, #1681; `SubjectEquivalenceGraduationListener` |
| Cambio de plan de la matrícula (`POST .../plan-change`) | PARCIAL | backend sí (`ChangeProgramEnrollmentPlanTransaction`); no hay llamada desde el front |
| Fase 14.1 `EquivalenceRequest` (PENDING a APPROVED/REJECTED) | FALTA | no existe entidad ni endpoint |
| Fase 14.1 `EquivalenceRule` (reglas preconfiguradas institución/materia a materia) | FALTA | no existe |
| Fase 14.3 formulario del alumno y estado de sus solicitudes | FALTA | el alumno solo ve las suyas en lectura (`/me`) |
| Equivalencia parcial (aprueba cursada, no final) | FALTA | 2.4b la dejó fuera de alcance a propósito (pregunta 6) |
| Equivalencia múltiple (N a 1, 1 a N) | FALTA | la épica la marca "más adelante, si hay demanda" |
| Cambio de carrera con equivalencias internas | FALTA | épica: "fase posterior" |

## 3. Propuesta de rebanadas

Las que tocan estados académicos llevan **[Opus negocio]**.

### E14-1 — Solicitud de reconocimiento del alumno: backend
- **Alcance:** entidad `EquivalenceRequest` (PENDING, APPROVED, REJECTED, CANCELLED) por matrícula y materia; el alumno la crea con institución, materia de origen, nota y adjuntos (programa y certificado, reusando el legajo documental); el staff la resuelve. Al aprobar se crea la `SubjectEquivalence` por el mismo especialista de alta, así que correlativas, créditos y egreso no se tocan.
- **Tipo / tamaño:** A / M. **Depende de:** nada nuevo (reusa V460). **[Opus negocio]** (decide el alta de una aprobada).
- **Aceptación:**
  - Dado un alumno con matrícula activa y materia del plan sin aprobar, cuando crea una solicitud con documento, entonces queda PENDING y el staff recibe aviso.
  - Dada una solicitud PENDING, cuando el Administrativo la aprueba con resolución, entonces se crea una equivalencia ACTIVE y la materia pasa a Aprobada con marca Equivalencia.
  - Dada una solicitud PENDING, cuando se rechaza con motivo, entonces no hay equivalencia y el alumno ve el motivo.
  - Dada una materia ya aprobada o con solicitud abierta, cuando el alumno solicita, entonces 409 con código claro.

### E14-2 — Solicitud del alumno: pantalla
- **Alcance:** en Mis carreras, "Pedir reconocimiento" desde el detalle de la materia (precargada), formulario con adjuntos y lista "Mis solicitudes" con estado.
- **Tipo / tamaño:** C / M. **Depende de:** E14-1 (contrato). **Mockup: sí** (ux-advisor + Artifact dirección B).
- **Aceptación:**
  - Dado un alumno, cuando abre el detalle de una materia bloqueada o disponible, entonces ve "Pedir reconocimiento".
  - Dada una solicitud enviada, cuando vuelve a la lista, entonces ve estado y fecha, y puede cancelarla mientras esté PENDING.
  - Dada una rechazada, entonces ve el motivo sin datos internos de otros alumnos.

### E14-3 — Bandeja de solicitudes del staff
- **Alcance:** listado de pendientes con filtros, detalle con documentos y comparación contra el programa de la materia (reusa `EquivalenceComparisonTable`), aprobar y rechazar, entrada desde el Inicio del staff.
- **Tipo / tamaño:** C / M. **Depende de:** E14-1. **Mockup: sí.**
- **Aceptación:**
  - Dado un Administrativo con permiso, cuando abre una solicitud, entonces ve los documentos y puede aprobar o rechazar.
  - Dado un Preceptor, entonces solo lectura.
  - Dada una solicitud ya resuelta por otro staff, cuando se intenta resolver de nuevo, entonces mensaje de conflicto y recarga.

### E14-4 — Reglas preconfiguradas (`EquivalenceRule`)
- **Alcance:** tabla de reglas "institución/materia externa equivale a materia Z" con CRUD de staff; al crear una solicitud o una equivalencia, se sugiere la regla y precarga el formulario (la decisión sigue siendo humana).
- **Tipo / tamaño:** B / M. **Depende de:** E14-1. **Mockup: sí** (ABM más sugerencia en el diálogo existente). **[Opus negocio]** si la regla puede auto-aprobar.
- **Aceptación:**
  - Dada una regla activa, cuando el staff carga una equivalencia con ese origen, entonces el formulario sugiere la materia y la regla queda referenciada.
  - Dada una regla desactivada, entonces no se sugiere pero las equivalencias previas se conservan.
  - Dada una regla que apunta a una materia fuera del plan de la matrícula, entonces no se sugiere.

### E14-5 — Equivalencia parcial (solo cursada)
- **Alcance:** la equivalencia deja la materia en "Regular" (cursada aprobada, falta el final) en vez de Aprobada.
- **Tipo / tamaño:** B / M. **Depende de:** definición de negocio (pregunta 2). **[Opus negocio]** (nuevo camino a un estado académico).
- **Aceptación:**
  - Dada una equivalencia parcial, cuando se registra, entonces la materia queda REGULAR, cumple correlativas de regularizar y no de aprobar, y puede rendir el final.
  - Dado que rinde y aprueba el final, entonces pasa a Aprobada y la equivalencia queda consumida.
  - Dada la anulación, entonces vuelve al estado del historial.

### E14-6 — Cambio de carrera: reconocimiento interno
- **Alcance:** al matricular en otra carrera, proponer materias aprobadas de la carrera anterior como equivalencias (origen "interno"), con un paso de revisión del staff. Incluye exponer en el front el cambio de plan que hoy existe solo en backend, si se decide.
- **Tipo / tamaño:** B / L. **Depende de:** E14-1. **[Opus negocio].**
- **Aceptación:**
  - Dada una matrícula nueva y materias aprobadas con el mismo código en la anterior, cuando el staff abre "Reconocer de carrera anterior", entonces ve candidatas y confirma una por una.
  - Dada una materia ya reconocida, entonces no se ofrece de nuevo.
  - Dado un alumno sin matrícula anterior, entonces no aparece la acción.

## 4. Preguntas de negocio para Gabriel

1. ¿Queremos el circuito de solicitud del alumno, o alcanza con el registro institucional que ya funciona (el alumno entrega papeles en secretaría)? **Recomendación:** hacer E14-1 a E14-3 solo si el instituto recibe volumen de pedidos; si no, cerrar E14 como cumplida con el registro directo y pasar el resto a E16. En un instituto chico el papel en mano es el flujo real.
2. ¿Hay casos reales de "aprobó la cursada afuera pero debe el final" (E14-5)? **Recomendación:** no hacerla hasta que aparezca un caso; 2.4b ya decidió dejarla fuera.
3. ¿Las reglas preconfiguradas pueden auto-aprobar, o solo sugerir? **Recomendación:** solo sugerir; aprobar siempre lo decide una persona y deja resolución.
4. ¿Quién resuelve solicitudes: Administrativo (como el registro actual) o Director? **Recomendación:** Administrativo con permiso delegable, igual que hoy.
5. ¿Hay cambios de carrera dentro del instituto con frecuencia (E14-6)? **Recomendación:** diferir; el volumen no lo justifica todavía.
