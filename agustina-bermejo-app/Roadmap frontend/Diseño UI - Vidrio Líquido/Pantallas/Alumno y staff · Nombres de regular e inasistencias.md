---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Nombres de «regular» y de inasistencias (E-11)
rol: Alumno, Docente, Administrativo
archivo original: Alumno y staff · Nombres de regular e inasistencias.html
artifact: https://claude.ai/artifact/CoNBjZAq6azLTSaTJjcgEc
diseño: Dirección B
estado: mockup aprobado
aprobado: 2026-11-13
---

# Alumno y staff · Nombres de «regular» y de inasistencias

Resuelve E-11 del [[Análisis - Consistencia de estados y reglas de negocio (8-nov)]]: decisión de Gabriel (12-nov) de nombrar distinto los cuatro significados de «regular» y de tener un único lector de asistencia. Aprobado por Gabriel el 13-nov; sus decisiones están en la sección «Decisiones de Gabriel (13-nov)». Código verificado contra `origin/develop` (13-nov); no se corrió nada.

## Vocabulario propuesto

Regla de pantalla: nunca «regular» solo (siempre «Cursada regular» o «Alumno regular») y nunca «Libre» solo (siempre «Libre por inasistencias»). «Final libre» queda reservado para el concepto futuro de rendir sin cursada.

| Significado | Hoy en el código | Nombre en el código | Texto en pantalla | Definición |
|---|---|---|---|---|
| Cursada regular | `EnrollmentStatus.REGULAR`, `CourseSubjectSectionEnrollment/SubjectSectionEnrollment.isRegular()` | valor guardado `REGULAR` sin cambios; `hasRegularCoursework()`; `CourseworkNotRegularException` | Cursada regular | Aprobó la cursada de la materia |
| Cursada activa | `ProgramProgressView.regular`, DTO `ProgramProgressResponse.esRegular` (`ProgramProgressReader.hasActiveEnrollment`: ENROLLED, IN_PROGRESS o REGULAR) | `hasActiveCoursework` | Con cursada activa / Sin cursada activa | Tiene al menos una materia cursándose |
| Alumno regular | `RegularityRule` (`ProgramRegularityRule`, `CourseRegularityRule`), `RegularityVerdict.regular`, `RegularityResponse.regular`, `RegularStandingGate` | `InstitutionalRegularityRule`, `institutionallyRegular` | Alumno regular / No regular | Carrera activa, cursada activa, asistencia al día y pagos al día |
| Habilitación para el final | `ExamBoardRegistrationManager` (REGULAR + no libre, líneas 95-100 y 158-163); la carga del FINAL solo pide REGULAR (`GradeItemRecorder.requireEligibleForFinalExam`) | `FinalExamEligibility` (un evaluador, un motivo por regla) | Botón «Inscribirme al final» activo, o «Libre por inasistencias» | Cursada regular y sin pasar el máximo de inasistencias |
| Inasistencia que cuenta | `AttendanceStatus.countsAsAbsence` (ABSENT + JUSTIFICATION_PENDING) | `countableAbsences` | Inasistencias | Decide el libre, el riesgo y la planilla |
| Inasistencia por justificar | segmento de avisos: solo ABSENT (`SectionAbsenceCountsReader`) | `pendingJustificationAbsences` (dato de detalle) | «(1 por justificar)» | Parte de las que cuentan |
| Porcentaje de inasistencia | `AttendanceExporter.formatPercent` (0 decimales) vs `Percentage.exceeds` | `absencePercent` y una sola función de formato | 26,3 % de 25 % | Inasistencias que cuentan ÷ clases dictadas |
| Libre por inasistencias | `AttendanceRiskView.libre`, roster `atRisk`, «En riesgo», «Superó el máximo» | `exceedsAbsenceLimit` | Libre por inasistencias | Superó el máximo de la comisión |

## Dónde aparece hoy cada significado

- Cursada regular. Back: `GradeItemRecorder` (:147, :327), `ClosureOutcomeApplier`, `RegularityPolicy`, `ClosureConditionPolicy`, `CourseworkOutcome`, `TeacherGradeGridBuilder:189`, `PrerequisiteRequirementPolicy`, `ExamBoardRegistrationSummaryBuilder`, `ExamBoardPriorCondition` (REGULAR/FREE: en realidad significa «cursada regular o con nota», y FREE choca con «final libre»). Front: `TabMesasDeExamen`, `TabNotas`, `TabMaterias`, `TabPlanDeEstudio`, `TabAsistencia` («Regular · falta final»), `gradeGrid.js`, `closureSheet.js` (PREREQUISITE_STATUS, REQUIREMENT_TYPE_LABEL), `TeacherGradeGrid.jsx:180`, `lib/notas.js`, `lib/notificaciones.js:60`, `PanelCorrelativas.jsx` («Regularizada»: es REGULAR o APPROVED, un quinto término a nombrar como «Cursada regular o aprobada»).
- Cursada activa. Back: `ProgramProgressReader.calculateProgress`, `ProgramEnrollmentService:194`. Front: `AlumnoMisCarreras.jsx:123` (hoy «Inscripción activa», ya corregido) y `AcademicoTab.jsx:190`, la ficha del alumno para staff, que sigue diciendo «Alumno regular / No regular» con este booleano (engañoso: dice «Alumno regular» aunque esté libre).
- Alumno regular. Back: paquete `graduation/certificate/regular`. El veredicto no incluye los pagos: los resuelve `RegularStandingGate` al emitir (facturación FULL verifica; sino confirmación manual con evidencia). Front: no hay pantalla de elegibilidad todavía (`GET /regular-certificates/eligibility` existe sin consumidor); `CertificateActions` baja el PDF por otro endpoint. `domainErrorMessages.js:237` `NOT_REGULAR`; los `RegularityReason` no tienen texto.
- Habilitación para el final. Errores `STUDENT_NOT_REGULAR` (:104), `STUDENT_FREE_BY_ABSENCES` (:252, y override local en `TabMesasDeExamen.jsx:34`), `FINAL_EXAM_REQUIRES_REGULAR_STUDENT` (:48), `NOT_REGULAR` en la grilla de mesa (`examBoardGrades.js`, `ExamBoardGradeCell.jsx`).
- Inasistencias. Palabras mezcladas en front: «Faltas» (`TabAlumnos`, `FaltasDeMateria`, `attendanceRisk.js`), «Inasistencias» (`DocenteTomarAsistencia`, `ParametrosDeSegmento`), «Ausencias» (`StaffSectionRoster`), «En riesgo» (que equivale a libre), «Superó el máximo».

## Pantallas (ver el Artifact)

Mis carreras, constancia, inscripción a mesa, planilla de cierre, lista del docente y staff, cada una con antes/después y lista de textos que cambian. Decisiones de diseño: una pill por fila; en Mis carreras la pill describe la carrera («Con/Sin cursada activa») y la condición «Alumno regular» aparece una sola vez, arriba, con su motivo; «puede rendir» es un botón activo o deshabilitado con el motivo a la vista, no una pill.

## Spec de implementación

### Contrato (OpenAPI)

Renombrar un campo público es incompatible. Estrategia en dos tiempos:
1. Aditivo: campos nuevos junto a los viejos, que quedan `@Deprecated` y documentados. Nuevos: `hasActiveCoursework` (junto a `esRegular` en `ProgramProgressResponse`), `institutionallyRegular` (junto a `regular` en `RegularityResponse`), `finalExamEligibility` con motivo (en la inscripción a materia que alimenta la pestaña de mesas) y `absenceStanding` (inasistencias que cuentan, permitidas, por justificar, porcentaje, `exceedsAbsenceLimit`) en el roster. El front lee el campo nuevo.
2. Retiro de los viejos en un PR aparte con `contract-break-approved` cuando Gabriel lo autorice.
No se renombra: valor `EnrollmentStatus.REGULAR` (columna con check de enum V209, usado en todo el front), códigos de error existentes (`STUDENT_NOT_REGULAR`, `STUDENT_FREE_BY_ABSENCES`, `NOT_REGULAR`), `ExamBoardPriorCondition` (se agrega el campo nuevo y se depreca). Se renombran solo internamente: `isRegular()`, `StudentNotRegularException` (conserva su código), `RegularityRule` y derivadas.

### Único lector de asistencia

Hoy `AttendanceRiskReader.evaluateRisk` ya centraliza la decisión de libre, pero los conteos se arman en cinco lugares: `SectionAbsenceCountsReader` (solo ABSENT, avisos), `SectionRosterBuilder`, `SectionFreeByAbsencesFinder`, `SectionPresencePercentFinder` (consultas `countsBy*Section` directas), `AttendanceExporter.formatPercent` (0 decimales), y el front recalcula (`attendanceRisk.js`, `ESTADOS_QUE_CUENTAN_COMO_AUSENCIA` en `DocenteTomarAsistencia.jsx:86`).
Propuesta: `AttendanceStandingReader` en `attendance/api` (absorbe `AttendanceRiskReader`), devuelve `AttendanceStanding(classesHeld, countableAbsences, pendingJustificationAbsences, absencePercent, maxAbsencePercent, exceedsAbsenceLimit, allowedAbsences, remainingAbsences)`, por inscripción y por comisión en lote. Consumidores que migran: `AttendanceStandingFinder`, `AttendanceRiskCalculator`, `SectionRosterBuilder`, `SectionFreeByAbsencesFinder`, `SectionPresencePercentFinder`, `SectionAbsenceCountsReader` (avisos), `AbsenceFreeStatusChecker`, `AcademicRecordAttendanceFinder`, `ProgramEnrollmentService`, `AttendanceExporter`. El formateo del porcentaje (1 decimal) vive en un solo lugar y el export usa el mismo valor que decide.

### Textos del front

Cambiar los textos de la columna «Pantalla» de la tabla en: `TabMesasDeExamen`, `TabNotas`, `TabMaterias`, `TabPlanDeEstudio`, `TabAsistencia`, `gradeGrid.js`, `closureSheet.js`, `TeacherGradeGrid.jsx`, `examBoardGrades.js`, `ExamBoardGradeCell.jsx`, `PanelCorrelativas.jsx`, `AcademicoTab.jsx`, `AlumnoMisCarreras.jsx`, `StaffSectionRoster.jsx`, `TabAlumnos.jsx`, `FaltasDeMateria.jsx`, `attendanceRisk.js`, `domainErrorMessages.js` (textos nuevos para cada `RegularityReason` y `NOT_REGULAR`). Agregar un test que falle ante «Regular» suelto o «Libre» suelto en etiquetas (lista de excepciones).

### Tests

- Back: caracterización del conteo con JUSTIFICATION_PENDING en libre, planilla, avisos y export (hoy divergen); ArchUnit que prohíbe `AttendanceStatus.absenceStatuses()` y las consultas de conteo fuera del lector; ArchUnit de nombres (`isRegular` ya no existe); test de que el porcentaje exportado nunca queda en o debajo del máximo si la decisión es libre; contrato OpenAPI con campos nuevos y viejos.
- Front: tests de etiquetas por pantalla, de que el front no recalcula permitidas (usa el campo del back), y de la fila bloqueada en mesa.

### Paquetes (≤100k tokens cada uno, por riesgo creciente)

| # | Paquete | Alcance | Riesgo |
|---|---|---|---|
| F1 | Textos del front | solo etiquetas y mensajes, sin campos nuevos | bajo |
| B1 | Renombres internos | `isRegular`, excepciones, `RegularityRule`; sin tocar contrato | bajo |
| B2 | `AttendanceStandingReader` | unificar conteos y formato, migrar consumidores, tests de caracterización | medio (cambia avisos y export) |
| B3 | Campos aditivos | los cuatro campos nuevos + deprecaciones + OpenAPI | medio (contrato) |
| F2 | Consumo de campos nuevos | Mis carreras, constancia con checklist, fila bloqueada en mesa, roster; `attendanceRisk.js` deja de recalcular | medio |
| B4 | `FinalExamEligibility` | un evaluador para inscripción y carga del FINAL (depende de decisión E-5) | alto |
| B5/F3 | Retiro de campos deprecados | `contract-break-approved` | alto, solo con autorización |

## Preguntas abiertas para Gabriel

1. Mis carreras: ¿qué muestra la pill? A) estado de la carrera («Con/Sin cursada activa») y «Alumno regular» una vez arriba (recomendado, evita mezclar persona y carrera); B) solo «Alumno regular» por carrera (la memoria del 4-nov), que con facturación apagada no puede verificar pagos.
2. Contrato: ¿campos aditivos y viejos deprecados (recomendado), o renombrar de una vez con `contract-break-approved`?
3. Avisos por inasistencias: ¿cuentan las que están por justificar? A) sí, mismo conteo que el libre (recomendado); B) no, solo las confirmadas.
4. Porcentaje: A) 1 decimal en pantalla y export, junto al máximo (recomendado); B) 0 decimales pero nunca por debajo del máximo si está libre.
5. Carga del FINAL: hoy solo exige cursada regular y la inscripción también exige no estar libre (E-5). A) igualar ambas con `FinalExamEligibility` (recomendado); B) dejar la carga más permisiva.
6. ¿El veredicto de «Alumno regular» incluye los pagos (verificado, o a confirmar con facturación apagada)? Recomiendo sí, con el estado «a confirmar» visible.
7. ¿Se retiran del todo «faltas» y «ausencias» en favor de «inasistencias»? Recomiendo sí.

## Componentes a usar

`PageContainer`, `GlassCard`, `StatusPill` (una por fila), `DataTable` (cards bajo 768 px), `StatCard`, `Button` (un solo `gradient` por vista), `Switch`/`Checkbox` solo en el mockup. Ningún componente nuevo; el checklist de la constancia es una lista de filas con ícono y texto sobre `GlassCard`.

## Revisión ux-advisor

Primera pasada, incorporado: tabs reducidas a «Nombres» y «Pantallas» con anclas; regla «nunca regular solo» (alternativa C); pill de Mis carreras describe la carrera y la condición institucional va una vez; «puede rendir» pasó a botón con motivo visible; pills con punto y texto; porcentaje con el máximo al lado. Descartado: renombrar la cursada a «aprobada» (A) porque rompe el habla del docente; queda abierto si en staff se confunden ambas.
Segunda pasada, incorporado: cifras coherentes (28,0 %, 26,3 %), mismo color para «No regular», pares «de N permitidas · %», interruptores de demo en el encabezado, aria-live solo en el resumen, checklist alineado con la definición, «Con cursada activa» en tono acento, «Queda 1 permitida». Cambiado respecto de lo sugerido: no se cambió el botón de tema salvo el rótulo inicial.

## Decisiones de Gabriel (13-nov)

- Mis carreras: la pill muestra el estado de la carrera (con o sin cursada activa) y «Alumno regular» aparece una sola vez, arriba, con su motivo.
- Contrato: campos nuevos aditivos junto a los viejos; los viejos quedan `@Deprecated`. Su retiro queda pendiente de autorización de Gabriel.
- Avisos: las inasistencias por justificar cuentan (mismo conteo que decide el libre).
- Porcentaje de inasistencia con 1 decimal.
- La carga del FINAL exige no estar libre, igual que la inscripción.
- El veredicto de «Alumno regular» incluye los pagos, con «a confirmar» mientras la facturación esté apagada.
- En pantalla se usa solo «inasistencias» (se retiran «faltas» y «ausencias»).
- El alumno ve su propia regularidad con un endpoint propio.

## Estado de implementación

- Renombres internos: #848.
- Textos del front: #849.
- Lector único de asistencia: #851.
- Campos aditivos: #853.
- Elegibilidad del FINAL: #856.
- Consumo en el front: #858.
- Regularidad del alumno: #862.
- Todo en release 17 (#864, mergeado el 13-nov).

## Código fuente

Ver `html/Alumno y staff · Nombres de regular e inasistencias.html` (mismo contenido que el Artifact).
