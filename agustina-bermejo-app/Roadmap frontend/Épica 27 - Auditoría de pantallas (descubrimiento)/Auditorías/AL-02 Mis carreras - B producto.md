# AL-02 Mis carreras - Ángulo B (producto hacia backend)

Base: `origin/develop`. Auditoría de solo lectura por lectura de código; no se corrió la app ni los tests.

## Qué resuelve hoy la pantalla
`frontend/src/features/workspace/pages/AlumnoMisCarreras.jsx`: selector de carrera (`:30-33`, `:119-131`), 3 StatCards (materias aprobadas, créditos, barra de avance, `:136-156`), pastilla "Alumno regular" (`:105-109`) y 6 pestañas Materias / Notas / Mesas / Asistencia / Plan / Egreso (`:158-178`). El progreso viene de `GET /me/program-enrollments/{id}/progress` (`MeEnrollmentController.java:125`).

## Pregunta del alumno y qué falta
"¿Dónde estoy, qué me falta, qué hago esta semana y qué necesito para trámites?" La pantalla responde la primera; el resto está disperso o ausente.

## Ítems priorizados

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Descargar constancia de alumno regular y de materias aprobadas desde la pantalla (botón en el encabezado) | Backend `graduation/controller/MeCertificateController.java:32,38`; el front del alumno no lo llama (`git grep certificates` sin resultados fuera de staff) | Muy alto: trámite más pedido (beca, trabajo, transporte), hoy solo staff vía "Constancias" (placeholder) | Listo (PDF por `GET /me/program-enrollments/{id}/certificates/{regular,approved-subjects}`); falta confirmar reglas de deuda de Épica 23 y mensaje de rechazo | S | Control de deuda depende de facturación (pausada); manejar el error y no mostrar botón si no corresponde | Épica 23 fases 23.1-23.2 |
| 2 | Bloque "Qué me falta": obligatorias pendientes y grupos electivos (mínimo/cumplido) | Backend `enrollment/dto/ProgramProgressResponse.java:4-7` ya trae `obligatoriasPendientes`, `gruposElectivos`; el alumno solo usa `creditos*` y `esRegular` (`AlumnoMisCarreras.jsx:41-51`); lo muestran director/staff en `identity/.../AcademicoTab.jsx:209-213` | Alto: convierte un porcentaje en un plan accionable | Listo | S | Bajo; `obligatoriasPendientes` es `List<String>` sin ids, no enlaza a la materia | - |
| 3 | Promedio general y "me falta X para egresar" en las StatCards | `ProgramProgressResponse.java:7` (`promedioGeneral`, `elegibleParaCompletar`); front alumno no los usa | Alto: dato que los alumnos consultan siempre | Listo | S | Bajo | Ítem 2 |
| 4 | "Esta semana": próxima clase, próximo examen y alerta de riesgo de asistencia por carrera, en el encabezado | Backend: `MeExamBoardRegistrationController.java:48` (`/me/exam-boards`), `MeCourseSectionEnrollmentController` `/{id}/attendance/risk`; el riesgo solo se consume dentro de la pestaña (`attendance/hooks/useStudentAttendance.js:15`) | Alto: evita entrar pestaña por pestaña; el alumno entra desde el celular | Parcial: no hay endpoint de agenda/horario del alumno (los horarios derivados son Fase 4 de Modalidad, sin implementar); resumen de riesgo por carrera requiere agregar | M (con agregación backend, L) | Cálculo por carrera puede ser pesado (N+1) | Épica 4 Modalidad Fase 4; 25.D agenda y recordatorios |
| 5 | Indicador de modalidad (presencial/online/híbrida) y enlace de clase por materia | No existe en el front; modelo `Program.teachingMode` y franjas con `SlotDelivery` están en el plan de Modalidad Fase 1 (`Plan de implementación - Modalidad de cursada.md`) | Alto en cursadas online/híbridas: sin enlace ni aula el alumno no sabe dónde ir | Falta (la modalidad está en spec, pendiente de decisiones) | M | Depende de que Modalidad se implemente | Épica 4 Modalidad Fases 1 y 4 |
| 6 | Reemplazar "horas semanales" mock del Plan de estudio por dato real o quitarla | `workspace/components/TabPlanDeEstudio.jsx:32-35,163` (`horasSemanalesMock`) | Medio-alto: hoy muestra un número inventado como si fuera real (confianza) | Falta (`ProgramSubject` no tiene carga horaria, comentario en `:28-30`) | S (quitar) / M (campo + migración + ABM) | Datos falsos en pantalla de un alumno | Decisión de Gabriel: quitar o modelar |
| 7 | Simulador "si apruebo X, desbloqueo Y" y correlativas visibles en la pestaña Materias, con la causa de "Bloqueada" | Estado `bloqueada` en `workspace/components/TabPlanDeEstudio.jsx:19-26`; correlativas se piden por materia (`/program-subjects/{id}/prerequisites`) | Medio-alto: el alumno ve "Bloqueada" sin saber por qué | Parcial: endpoint por materia existe; falta endpoint agregado de desbloqueos | M | Cálculo en cliente puede divergir del backend | Ítem 2 |
| 8 | Historial académico / analítico descargable (todas las notas, mesas y condición) | No existe; solo constancias parciales (ítem 1) | Alto para egresados y trámites de equivalencia | Falta (no hay controller de analítico en `me/`) | L | Documento oficial: formato, firma, validación | Épica 21 certificados con QR |
| 9 | Aviso de pedido de egreso y estado del trámite visible fuera de la pestaña Egreso | `GraduationRequestAction` solo aparece con `tab === 'egreso'` (`AlumnoMisCarreras.jsx:118`); backend `MeGraduationRequestController` GET/POST | Medio | Listo | S | Bajo | - |
| 10 | Proyección de egreso ("a este ritmo egresás en ~X cuatrimestres") | No existe | Medio (motivacional, retención; 25.D tablero de deserción) | Falta (cálculo sobre plan + historial) | M | Estimación puede ser engañosa | Ítems 2, 3 |

## Modalidad de cursada
La pantalla hoy no cambia con la modalidad. Cuando Épica 4 Modalidad se implemente, esta pantalla debería mostrar modalidad por carrera/materia y el enlace de clase (ítem 5) y el horario (ítem 4). Depende de decisiones pendientes de Gabriel en esa nota.

## Facturación (pausada)
Solo condiciona el ítem 1 (control de deuda en la constancia, Épica 23). El resto no depende de facturación.

## Top 3 por valor
1. Descarga de constancia regular / materias aprobadas desde el alumno (ítem 1): backend listo, esfuerzo S.
2. Bloque "Qué me falta" con obligatorias pendientes y electivos, más promedio (ítems 2 y 3): backend listo, esfuerzo S.
3. Resumen "esta semana" con próxima clase, examen y riesgo de asistencia (ítem 4): parcial, requiere agenda del alumno.

## Huecos de backend
- Agenda / horario del alumno (depende de Modalidad Fase 4).
- Carga horaria por materia (`ProgramSubject`), por eso hoy hay un mock.
- Analítico / historial académico descargable.
- `obligatoriasPendientes` sin ids (no enlaza a la materia) y desbloqueos agregados.
- Resumen de riesgo de asistencia por carrera.

## Decisiones para Gabriel
- Horas semanales: ¿se modela la carga horaria real o se elimina la columna mock?
- Constancias del alumno: ¿autoservicio inmediato o con aprobación según deuda (Épica 23)?

## No verificado
No se corrió la app ni los tests; no se probó que los endpoints de certificados devuelvan error legible con deuda; no se verificó el contenido de `contracts/openapi.json`.
