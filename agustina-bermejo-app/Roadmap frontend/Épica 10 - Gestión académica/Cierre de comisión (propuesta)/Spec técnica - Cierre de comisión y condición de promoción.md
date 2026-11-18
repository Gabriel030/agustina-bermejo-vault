---
proyecto: agustina-bermejo-app
tipo: spec técnica
épica: 10
estado: borrador con decisiones de Gabriel del 10-nov incorporadas; no aprobado en su totalidad (ver preguntas abiertas en la spec funcional §11)
---

# Spec técnica — Cierre de comisión

Funcional: [[Spec funcional - Cierre de comisión y condición de promoción]]. Convenciones: identificadores en inglés, cero comentarios, tests en inglés, UI en castellano, Money/Percentage/Grade compartidos. Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` en `origin/develop` (722bdeed1).

## 0. Prerrequisito: PR #771
D-2 (condición de cursada solo con notas publicadas) y E-3 (recalcular al corregir una nota publicada) están implementadas en el **PR #771 (ES-A, estado OPEN al 10-nov, sin mergear)**. Esta feature depende de él: ningún paquete de implementación se lanza hasta que #771 esté en `develop`. Lo descrito en §1 como "D-2 no implementado" y "no recalcula (E-3)" corresponde a `develop` sin #771; re-verificar al implementar.

## 0.4 Cambios tras la revisión de v6 (10-nov)
**TP obligatorios para rendir un parcial.** Verificado en `origin/develop`: **no existe esa validación**. `GradeItemRecorder.loadProgramEnrollmentGrade` (y su par de cursos) valida peso entre 0 y 1, origen de la nota (docente o mesa), cobertura de la mesa, bloqueo por publicación y elegibilidad para el final (`requireEligibleForFinalExam`); no verifica TP aprobados al cargar un EXAM. Los TP son `GradeItem` con `type = TP`, `sequenceNumber` y `score`; la aprobación de TP usa `minRegularGrade` (`allApprovedIndividually`) y en `calculateResult` un TP desaprobado con todos los ítems cargados lleva a `FAILED`. **Regla nueva** (a incorporar en CC-BE-0 o en un paquete de evaluación aparte, CC-BE-0b): al cargar un `GradeItem` EXAM (parcial o recuperatorio) se exige que todos los TP esperados (`tpCountExpected`) estén cargados y aprobados (`score >= minRegularGrade`), si no, 409 `PendingCourseworkException`. Preguntas: ¿se puede **corregir** un parcial ya cargado cuando se corrige un TP a desaprobado? (rec.: no se borra, queda la alerta). En la planilla se muestra la columna "TP aprobados" y la alerta "Parcial sin TP aprobados" para datos previos a la regla (datos viejos o cargados por mesa).

**Correlativa incumplida como segunda barrera del cierre.** Regla de cálculo: si `corrOk` es falso, la condición final es `GOES_TO_FINAL` (la inscripción queda `REGULAR`, nunca `APPROVED`/`PROMOTION`) y se agrega la alerta `UNMET_PREREQUISITE` (visible para Administrativo, Director y Preceptor con el detalle; el docente recibe un aviso genérico sin detalle). Es una validación independiente de `evaluatePromotion`, que se extiende con el chequeo en el mismo componente compartido de correlativas (CC-BE-1).
- **Primera barrera: `SubjectSectionEnrollmentService.validatePrerequisites`.** Verificado: se invoca solo en `enroll` (línea 118), antes de crear o reactivar la inscripción. Caminos que pueden dejar a un alumno cursando sin cumplirlas: (1) `PREREQUISITE_WAIVER` (condonación aprobada por Dirección, `ExceptionType.PREREQUISITE_WAIVER`; es válido pero debe verse como "Exceptuada"); (2) `changeSection` crea o reactiva una inscripción en otra comisión de la misma materia (líneas ~204-230) sin revalidar; (3) la validación se hace una sola vez al inscribirse: si después una correlativa pasa a no aprobada (nota corregida o reapertura) o se agrega una correlativa al plan, nada lo recalcula; (4) promoción desde lista de espera (`SectionWaitlistPromoter`) no revalida (se validó al anotarse); (5) altas hechas por datos o migraciones (seed, SQL manual, `DataLoader`) no pasan por el servicio; (6) inscripciones a cursos (`CourseSubjectSectionEnrollment`) usan otro servicio y no revisé si valida correlativas. No verifiqué altas manuales desde un endpoint de staff distinto de `SubjectSectionEnrollmentController`.
- **Pregunta abierta**: un alumno regular que además debe una correlativa, ¿puede rendir el final? Rec.: no puede inscribirse a la mesa hasta aprobarla (se alinea con "segunda barrera"); implica que `FinalExamEligibilityEvaluator` consulte el mismo componente de correlativas.

**Planilla**: orden y filtros son del front (`DataTable` con `meta.sortable` y `ColumnFilter`); el endpoint de la planilla no pagina (una comisión), así que ordenar y filtrar son locales. Las tarjetas KPI se calculan sobre el total de la respuesta (no filtrado) y escriben el mismo estado que el filtro de Condición final.

## 0.3 Cambios tras la revisión de v5 (10-nov)
**Verificación amplia de recuperatorios en `origin/develop`** (búsqueda por recuper, recup, retake, makeup, resit, recovery, attempt, intento en `backend/src/main`, `frontend/src` y migraciones). Resultado: **no existe un recuperatorio de parcial vigente**. Hallazgos: (1) el esquema original `evaluation_scheme` (`V1__baseline.sql`) tenía columnas `first_exam_recovery`, `second_exam_recovery`, `third_exam_recovery` y `final_exam_recovery_*_attempt`; **`V19__evaluation_attendance_exam_boards.sql` las eliminó** por no tener lectura ni escritura en el código; (2) hoy solo hay intentos del **final**: `maxFinalExamAttempts` en `Subject` y `CourseSubject` (`Subject.java:46`, por defecto 1) y `MaxExamAttemptsExceededException`; (3) el front solo menciona "Recuperatorio" como texto de ejemplo en `SeccionMensaje.jsx:64` (anuncios), y `notas.test.js` tiene un caso de reintento de materia (no de parcial); (4) `GradeItem` (`type` EXAM/TP/FINAL, `sequenceNumber`, `score`, `weight`) no tiene concepto de intento. Por lo tanto hay que **diseñarlo (paquete CC-BE-0)**.

**Diseño de recuperatorios (CC-BE-0)**
- *Configuración*: `recovery_quota` (entero, por defecto 1) en `evaluation_scheme` (configuración de evaluación por comisión) y `max_recoveries` heredable de la materia como valor por defecto; las anuales con más parciales usan una cuota mayor. Cuota compartida entre los parciales de la comisión.
- *Modelo*: `grade_item_attempt(id, grade_item_id, attempt_number, score, kind ORIGINAL|RECOVERY, loaded_by, loaded_at, published_at)` o, equivalente, `GradeItem.recoveryScore` y `GradeItem.effectiveScore()`. Recomendación: tabla de intentos, porque conserva la nota original y permite auditar. `GradeItem.score` pasa a ser la **nota efectiva** (la del recuperatorio si existe) y el original queda en el intento `ORIGINAL`, nunca se borra.
- *Validación de cuota*: antes de cargar un recuperatorio, `recoveries usados de la inscripción < recovery_quota`; si no, 409 `RecoveryQuotaExceededException`. Solo para parciales EXAM publicados; no aplica a TP ni a FINAL.
- *Endpoint*: `POST /grade-items/{id}/recovery { score }` (docente de la comisión; el Director puede corregir con motivo, como `PublishedGradeCorrector`). `GET` de la grilla devuelve `score` efectiva, `originalScore`, `recoveryUsed` y `recoveryQuota`.
- *Efecto*: `GradeItemRecorder.calculateResult` y `evaluatePromotion` usan la nota efectiva; el recálculo (E-3, PR #771) se dispara al cargar y al corregir. La condición y la promoción siempre se calculan con la efectiva.
- *Auditoría*: `GradeItemAudit` registra original, recuperatorio, actor y fecha; la publicación del recuperatorio notifica al alumno como cualquier nota.
- *Migración*: `V2xx__grade_item_recovery.sql` (número = último de develop y master + 1; re-verificar al implementar).
- *Spec funcional breve propia*: recomendada antes de implementar (pregunta 20).

**Asistencia**: sin cambios de modelo. La condición "no promociona por asistencia" usa `maxAbsenceRate` (columna `max_absence_percentage`, `SectionFreeByAbsencesFinder`), el mismo de regularidad; el alumno bajo el umbral queda libre (`GradeGridCondition.FREE`). **Nota de promoción**: se guarda el promedio de 2 decimales tal como hoy (`Grade.average`, HALF_UP); el snapshot guarda ese valor, no un entero.

**Condición final**: el snapshot guarda `final_condition` (`PROMOTES, GOES_TO_FINAL, FREE, FAILED`) y `PROMOTION_CONDITIONAL` solo como estado provisorio hasta aprobar; al aprobar se convierte según las excepciones.

**Exportación**
- Endpoint: `GET /commission-closures/{id}/export?format=xlsx|pdf`. `xlsx` siempre; `pdf` devuelve 409 `ClosureNotClosedException` si no está cerrado. Respuesta con `Content-Disposition: attachment; filename="..."; filename*=UTF-8''...` (RFC 5987) y nombre en ASCII sin tildes (slug: `cierre-teorias-socioculturales-comision-a-2026-borrador.xlsx` o `...-acta-ACTA-2026-0042-v1.pdf`) para que el nombre no se rompa; el contenido sí conserva tildes y ñ.
- **xlsx**: Apache POI (`poi-ooxml` ya está en `pom.xml:182`). Las celdas de texto son strings Unicode (el formato xlsx es UTF-8 por definición, sin problema de codificación); hoja con leyenda "BORRADOR" si no está cerrado. Si algún día hubiera CSV: UTF-8 con BOM y separador `;` para Excel en español.
- **PDF**: PDFBox ya está (`pom.xml:172`). Hay dos soluciones en el repo: `CertificatePdfRenderer` **embebe una fuente TrueType** (`LiberationSans-Regular.ttf` con `PDType0Font.load`, `CertificatePdfRenderer.java:22,35`), que soporta tildes, ñ y el resto de Unicode latino; `AttendanceExporter` usa **Helvetica estándar** (`PDType1Font` `Standard14Fonts`, líneas 152-153), que es WinAnsi y cubre las vocales con tilde y la ñ pero falla con caracteres fuera de ese juego. **Decisión recomendada**: el acta usa la fuente embebida como el certificado, con negrita (`LiberationSans-Bold`) y no Helvetica.
- **Qué incluye cada export**: la **planilla xlsx** es de trabajo (siempre disponible, borrador hasta el cierre); el **PDF** es el acta formal inmutable (solo tras el cierre, guardado como snapshot con versión y hash). Roles: docente, Administrativo, Director y Preceptor pueden exportar el xlsx; el PDF lo descargan los mismos.
- **Test de acentos** (integración y unitario): alumnos "Muñoz Peña, Ana", "Núñez, Íñigo" y materia "Teorías Socioculturales"; leer el xlsx con POI y verificar que las celdas son idénticas; extraer el texto del PDF con PDFBox `PDFTextStripper` y verificar que contiene "Muñoz Peña" y "Teorías" sin signos de reemplazo; verificar que el nombre de archivo es ASCII y que `filename*` decodifica; test de que el PDF falla con 409 antes del cierre.
- **Quitar de la pantalla la vista previa del acta**: el front no renderiza el A4; solo el botón Exportar.

## 0.2 Cambios por la planilla en papel (10-nov)
- **Roles**: `approve`, `closeWithoutTeacherConfirmation` y la carga de libro y folio: `hasRole('ADMINISTRATIVO')`. `reopen` y `exception`: `hasRole('DIRECTOR')` (preguntas 24 y 25). Preceptor y todos los demás: solo GET. Docente: confirm y observaciones (sin cambios).
- **Acta**: `commission_closure` suma `book` y `folio` (obligatorios al cerrar), `delivered_at` (fecha de entrega del docente = `confirmed_at`), y el snapshot por alumno guarda `promotion_grade` (entero) y los 5 requisitos como booleanos nullable (`correlatives_ok`, `attendance_ok`, `grade_ok`, `documents_complete`, `payments_ok`; null = no verificado). El PDF imprime tilde/cruz, nota con letras, total de promociones con letras, bajas tachadas, encabezado con DIEGEP (dato de configuración del instituto, a confirmar si existe en `InstitutionSettings`) y sello y firma de Secretaría Académica.
- **Bajas**: inscripciones `WITHDRAWN` se listan tachadas, sin cómputo, y no cuentan en KPIs ni en el total.
- **Código de materia**: verificado en `origin/develop`: `Subject.code` existe (`academicstructure/entity/Subject.java:34`, `unique`, longitud 4). Se muestra junto al nombre.
- **Correlativas**: modeladas en `ProgramSubjectPrerequisite` (`programSubject`, `prerequisiteProgramSubject`, `requirementType` APPROVED o PASSED_COURSEWORK, `minGrade`). La regla vigente está en `SubjectSectionEnrollmentService.validatePrerequisites` (APPROVED exige `APPROVED`; si no, `REGULAR` o `APPROVED`; se omite si hay `PREREQUISITE_WAIVER` aprobado por Dirección, estado "Exceptuada" en el detalle). Hay que extraer esa regla a un componente reutilizable para que la planilla y la inscripción usen exactamente la misma.
- **Endpoint nuevo** `GET /commission-closures/{closureId}/students/{enrollmentId}/prerequisites` -> `[ { subjectCode, subjectName, requirementType, studentStatus: APPROVED|REGULAR|NOT_TAKEN|WAIVED, finalScore?, met, academicRecordLink } ]`. Permisos: docente de la comisión, Administrativo, Director y Preceptor. **No existe hoy un historial académico para staff**: `MeAcademicRecordController` es solo del propio alumno; el front tiene `/program-enrollments/{id}/progress` y `/section-enrollments` (`useStudentAcademicRecord.js`) y hay que verificar qué roles los pueden consultar. Si el docente no puede, el link a la ficha va solo para Administrativo, Director y Preceptor y el docente ve el detalle sin link.
- **Recuperatorios**: ver 0.3: decididos por Gabriel; no existen en el código y se diseñan en CC-BE-0 (prerrequisito de la promoción correcta).
- **Asistencia para promoción**: mismo umbral que regularidad (`maxAbsenceRate`), decidido (pregunta 21 cerrada). No hay campo nuevo.
- **Nota de promoción**: con decimales, como guarda hoy `evaluatePromotion` (pregunta 19 cerrada).

## 0.1 Decisiones de Gabriel (10-nov) con impacto técnico
- Estados del cierre: `DRAFT_AVAILABLE -> TEACHER_CONFIRMED -> CLOSED -> REOPENED -> CLOSED` (cada cierre incrementa `version`). Cierre sin confirmación: `closed_without_teacher_confirmation` (boolean) y constancia en la auditoría.
- Resultado nuevo `PROMOTION_CONDITIONAL` por pago pendiente o legajo incompleto; `payments` = `OK | NOT_OK | NOT_VERIFIED` (facturación apagada = `NOT_VERIFIED`, no bloquea). Excepción del Director: tabla `commission_closure_exception(closure_id, enrollment_id, reason, actor, at, revoked_at)`; al aprobar, `PROMOTION_CONDITIONAL` sin excepción se persiste como `GOES_TO_FINAL`.
- Privacidad: el DTO del docente trae `payments` y `documentsComplete` (boolean) sin `missingDocuments`; el DTO del Director agrega `missingDocuments`. Test de contrato que verifica la ausencia de importes y de `missingDocuments` en la respuesta del docente.
- Observación del docente por alumno (`teacher_observation`), visible para el Director.
- Recordatorios al docente a los 3 y 7 días del fin del término sin confirmar (job tipo `SectionEvaluationConfigReminderJob`).
- Reapertura: solo `hasRole('DIRECTOR')` (pregunta 25), motivo, auditoría, eventos a docente y alumnos, nueva versión del acta (`ACTA-AAAA-NNNN` conserva el número, cambia la versión).

## 1. Contexto verificado
- Estados de la inscripción: `ENROLLED, IN_PROGRESS, REGULAR, APPROVED, FAILED, WITHDRAWN, WAITLISTED, WAITLIST_EXPIRED` (`enrollment/entity/EnrollmentStatus.java`). `FinalGradeType`: `FINAL_EXAM`/`PROMOTION` (V28). No existe estado "PROMOTED": promocionado = `APPROVED` + `PROMOTION`.
- `EvaluationScheme`: `examCountExpected`, `tpCountExpected`, `hasFinal`, `aggregationMethod`, `minRegularGrade`, `minApprovalGrade`, `promotionMinGrade` (V29) (`evaluation/entity/EvaluationScheme.java:23-46`).
- Cálculo: `GradeItemRecorder.calculateResult` (`evaluation/specialist/GradeItemRecorder.java:~318`): TP desaprobado -> FAILED; `evaluatePromotion` (:347-357) -> APPROVED/PROMOTION con promedio de EXAM; `calculateWithFinal` (:360+) -> REGULAR/FAILED; `calculateWithoutFinal` (:~395) -> APPROVED/PROMOTION si el promedio llega a `minApprovalGrade`. `holdWhileFree` (:~205) retiene el resultado si el alumno es libre.
- **D-2 no implementado**: `calculateResult` usa todos los ítems cargados (publicados o no); la publicación solo bloquea la columna y notifica (`SectionGradeItemPublisher.publish`). `APPROVED` dispara `requestGraduationIfEligible` (GradeItemRecorder:148-150). Fuente: Análisis consistencia 8-nov, E-2/ES-5.
- Condición en grilla docente: `GradeGridCondition {IN_PROGRESS, REGULAR, FREE, APPROVED, FAILED}` (`evaluation/domain/GradeGridCondition.java`); `FREE` se deriva con `SectionFreeByAbsencesFinder` y `maxAbsenceRate`, no se persiste.
- Grilla docente existente: `GET /program-sections/{id}/grade-grid` y `/course-sections/{id}/grade-grid`, `@PreAuthorize("hasRole('DOCENTE')")` (`evaluation/controller/TeacherGradeGridController.java`); Director: `StaffGradeGridController` (`hasRole('DIRECTOR')`). DTO `TeacherGradeGridResponse` ya trae `columns` (con `published`, `publishedAt`), `students` (condition, finalScore, grades), `correctionDeadline`.
- Publicación: tabla `section_grade_item_publication`, publicar es por columna (type+sequence), sin despublicar; FINAL no se publica.
- Corrección: `PublishedGradeCorrector.correct` exige ítem publicado, motivo, auditoría `GradeItemAudit`, `requireWithinTerm` (hasta `SectionTermEndFinder.termEndDate`), solo `hasRole('DIRECTOR')` (`GradeCorrectionController:38,45`). **No recalcula FAILED ni APPROVED por promoción (E-3)**.
- Mesas: `ExamBoard` `SCHEDULED/CLOSED/CANCELED`; `ExamBoardManager.close` (:105-126) pone cada inscripción `REGISTERED` en `GRADED` si tiene nota FINAL, si no `ABSENT`; `ExamBoard.close` exige que ya pasó la fecha (`ExamBoardNotYetTakenException`). Patrón reutilizable para "cerrar = liquidar pendientes".
- Correlatividades: `SubjectSectionEnrollmentService:348-350` (`requirementType == APPROVED` solo `APPROVED`; si no, `REGULAR` o `APPROVED`); progreso de carrera `ProgramProgressReader:81,100`. Egreso: `GraduationRequestTriggerPort.requestGraduationIfEligible`.
- Pagos: `billing/collections/service/StudentOverdueDebtFinder.hasOverdueDebt(studentId, today)` es por alumno (N+1 si se llama por fila). `billingStanding` **no existe**. Módulo de facturación apagable (memoria: solo PLATFORM_ADMIN lo prende); no verifiqué en código cómo se consulta si está prendido.
- Legajo: `StudentDocument` (student, type, filePath, uploadedAt), `DocumentType {DNI_FRENTE, DNI_DORSO, ANALITICO_SECUNDARIO}`; "completo" hoy = `ProgramApplicationDocumentCompletenessGuard.requireAllRequiredDocuments` (los 3 tipos).
- PDF: ya se usa **Apache PDFBox** (`pom.xml:172`): `graduation/certificate/engine/CertificatePdfRenderer.java`, `attendance/specialist/AttendanceExporter.java`.
- Frontend: docente: `DocenteComisionDetalle.jsx` (`features/announcements/pages`) monta `TeacherGradeGrid` y `DocenteConfiguracionEvaluacion`; rutas `/docente/mis-comisiones/:sectionId` (`routes/__snapshots__/routeTable.test.jsx.snap:76-80`). Componentes: `DataTable` con filtro Excel (`components/table/`), `ColumnFilter`, `PageContainer`.
- Última migración Flyway en `origin/develop` y `origin/master`: V202 / V201 (a re-verificar al implementar).

## 2. Decisiones propuestas (a validar)
1. Nueva entidad `CommissionClosure` por comisión (program o course) con estados `DRAFT_AVAILABLE, TEACHER_CONFIRMED, CLOSED`; `ClosureStudentResult` snapshot por alumno al cerrar; `CommissionClosureAudit`.
2. El **resultado sugerido** se calcula on-read (no persistido) hasta el cierre; al cierre se persiste el snapshot y se aplica el resultado a la inscripción (`SectionEnrollmentOutcomeRecorder`).
3. Prerrequisito: **implementar D-2** (ES-5): recalcular solo con publicados, al publicar/corregir. Y E-3 (recalcular al corregir). Sin eso la pantalla mostraría un resultado distinto al de la inscripción.
4. Pagos/legajo llegan por **puertos de solo booleano/tipos faltantes** (nunca montos): `StudentAdministrativeStandingFinder` en `billing/api` y `StudentRequiredDocumentsFinder` en `enrollment/api`.

## 3. Patrones de implementación
- **Specification / Policy objects** para las reglas de resultado (`PromotionPolicy`, `RegularityPolicy`) extraídas de `GradeItemRecorder`: hoy la regla vive en un método privado de 100 líneas; la pantalla y el recalculador deben usar exactamente la misma regla (una sola fuente de verdad). Reutiliza `Grade.average` y `applyAggregation`.
- **State** (estado del cierre) con transiciones explícitas en la entidad (`confirmByTeacher`, `approve`, `reopen`), como `ExamBoard.close/cancel`.
- **Anti-corruption port** (puertos de `api`) para pagos y legajo: el módulo evaluation no importa tipos de billing; Spring Modulith (docs/context/modules.md).
- **Use Case por acción** (patrón del repo): `GetCommissionClosureSheetUseCase`, `ConfirmCommissionClosureUseCase`, `ApproveCommissionClosureUseCase`, `ReopenCommissionClosureUseCase`, `GenerateClosureReportUseCase`. Especialistas: `ClosureSheetBuilder`, `ClosureOutcomeApplier`, `ClosureReportRenderer`.
- Sin Outbox nuevo: los eventos reutilizan el mecanismo de notificaciones existente.

## 4. Diseño técnico

### 4.1 Contrato (aditivo)
```
GET  /program-sections/{id}/closure-sheet      DOCENTE (propia) | DIRECTOR | PRECEPTOR (lectura)
GET  /course-sections/{id}/closure-sheet
POST /{kind}-sections/{id}/closure/confirm     DOCENTE (propia)
POST /{kind}-sections/{id}/closure/approve     DIRECTOR
POST /{kind}-sections/{id}/closure/reopen      DIRECTOR   body { reason }
GET  /{kind}-sections/{id}/closure/report.pdf  DOCENTE (propia) | DIRECTOR | PRECEPTOR (solo CLOSED)
```
`CommissionClosureSheetResponse { sectionId, sectionName, subjectName, programName, termLabel, instructors[], status, availability{canConfirm, canApprove, blockedReason}, scheme{minRegularGrade, minApprovalGrade, promotionMinGrade, examCountExpected, tpCountExpected}, columns[{type, sequenceNumber, published}], students[], summary{promote, goToFinal, failed, free, pending, conditional}, reportNumber?, closedAt? }`.
`ClosureStudentRow { enrollmentId, lastname, name, dni, grades[{type, sequenceNumber, score?, published}], average?, attendancePercent, attendanceStatus, suggestedResult, administrative{ payments: OK|NOT_OK|NOT_VERIFIED, documents: COMPLETE|INCOMPLETE, missingDocuments[] }, teacherObservation? }`.
Enums nuevos: `ClosureResult {PROMOTES, PROMOTION_CONDITIONAL, GOES_TO_FINAL, FAILED, FREE, PENDING}`, `ClosureStatus`, `PaymentsStanding`, `DocumentsStanding`. Ningún campo de importe.

### 4.2 Datos
Migración `V2xx__commission_closure.sql` (número = último de develop y master + 1): `commission_closure(id, section_kind, section_id, status, confirmed_by, confirmed_at, closed_by, closed_at, report_number, version, UNIQUE(section_kind, section_id))`, `commission_closure_student(closure_id, enrollment_id, result, final_score, average, attendance_percent, payments_ok, documents_complete, observation)`, `commission_closure_audit(id, closure_id, action, actor_person_id, reason, at)`, secuencia `closure_report_number_seq`. Sin datos productivos (memoria), sin backfill.

### 4.3 Rendimiento
Una consulta agregada por comisión (carga de inscripciones + student + person, ítems con `IN (ids)`, publicaciones, asistencia agrupada por enrollment, documentos `findByStudentIdIn`). Pagos: nuevo método batch `findStudentIdsWithOverdueDebt(Collection<Long>, LocalDate)` que evita llamar `hasOverdueDebt` por alumno. Meta: constante de consultas respecto de N alumnos; test que lo verifica contando statements.

### 4.4 Impresión
Recomendación: **PDF en backend con PDFBox** (ya en el repo) para el acta formal, generado al cerrar y guardado como snapshot (número, versión, hash); reimprimir siempre da lo mismo aunque cambie el dato vivo. La planilla de trabajo del docente usa `@media print` sobre la misma pantalla (sin endpoint). Un `@media print` solo no sirve para el acta porque no es inmutable ni numerada, y depende del navegador.

### 4.5 Autorización
Docente: `SectionTeachingFinder.requireTeaches` (como `TeacherGradeGridBuilder:60`). Acciones del Director con `hasRole('DIRECTOR')`. Preceptor solo GET. El docente nunca recibe `payments` con detalle: el puerto devuelve solo enum.

### 4.6 Errores nuevos (409 salvo indicado)
`ClosureNotAvailableException` (no hay nada publicado), `PublishedGradesIncompleteException` (confirm con columnas sin publicar), `ClosureAlreadyConfirmedException`, `ClosureAlreadyClosedException`, `ClosureNotConfirmedException`, `ClosureBeforeTermEndException`, `InvalidClosureReopenReasonException` (400), `ClosureNotClosedException` (PDF antes del cierre).

### 4.7 Notificaciones
Eventos `ClosureConfirmedEvent` (-> Director), `ClosureApprovedEvent` (-> cada alumno con su resultado; a docente de resumen), `ClosureReopenedEvent` (-> docente y alumnos afectados), recordatorio del job tipo `SectionEvaluationConfigReminderJob` a docente si pasaron 3/7 días del fin sin confirmar. Texto al alumno sin datos administrativos de terceros.

### 4.8 Auditoría
Cada transición en `commission_closure_audit` (actor, motivo, fecha); reapertura exige motivo >= 10 caracteres; cambio de resultado al reabrir guarda anterior y nuevo.

## 5. Frontend
**Planilla móvil (v4).** Verificado en `origin/develop` (`frontend/src/components/table/DataTable.jsx`): **el modo planilla ya existe**. `mobileLayout="table"` (también `"scroll"`) evita las cards (usado en `AcademicoTab.jsx` y `EvaluacionTab.jsx`); `compact` más `meta: { stickyStart: true }` fija la primera columna con `--sh-sticky-left` (líneas 55-56, 105, 411); el contenedor tiene `overflow-auto` con alto máximo (encabezado fijo) e indicador de más contenido a la derecha (`overflow-indicator`, líneas 447-460). Uso previsto: `mobileLayout="table"`, `compact`, `stickyStart` en la columna Alumno, `minWidth` ~1080. A verificar al implementar, no agregar sin medir: el fijo solo se aplica con `compact`; el indicador solo cubre la derecha (el mockup sugiere también uno a la izquierda); el alto máximo debe ser `calc(100dvh - 180px)` con `overscroll-behavior-x: contain`; el nombre como `<th scope="row">`; objetivos táctiles de 44 px en filtros y botones de fila; popover de filtro `aria-haspopup="dialog"` con `aria-expanded`. Si algo de eso no se cumple en `DataTable`, es un ajuste del componente dentro de CC-FE-1.
Ruta `/docente/mis-comisiones/:sectionId/cierre` y entrada "Cierre" en `DocenteComisionDetalle`; Director: `/director/.../cierre`. Hook `useClosureSheet`. Componentes: `PageContainer`, `DataTable` (filtro Excel en Resultado, Pagos, Legajo; cards <768 px), `Badge`, `Button`, `AlertDialog` (confirmar/aprobar), `Dialog` (reabrir con motivo), `Tooltip` para explicaciones (UI con poco texto). Nuevo: `ClosureResultBadge`, `ClosureSummaryCards`, `ClosurePrintSheet` (vista impresión con clase `print:`). Todos los textos en castellano; enums traducidos.

## 6. Tests
Unit: `PromotionPolicy` (todos >= min promociona; uno por debajo va a final; TP desaprobado -> FAILED; libre -> FREE; columna sin publicar -> PENDING; nota de promoción nula; clase cancelada no cuenta para asistencia); `ClosureStatus` transitions; resultado condicionado por pago/legajo; pagos `NOT_VERIFIED` con motor apagado. Integración: docente ajeno 403; respuesta sin importes (assert sobre JSON); confirm con columna sin publicar 409; approve antes de fin del término 409; approve aplica APPROVED/PROMOTION y REGULAR y dispara egreso una vez; reopen exige motivo y audita; conteo de queries constante con 5 y 50 alumnos; PDF contiene número de acta y no contiene pagos. Front: Vitest de columnas/filtros, render responsive, a11y del dialog. Escenarios temporales: fin de término cruza fecha.

## 7. Alcance explícito
Entra: planilla, confirmación, aprobación, reapertura, acta PDF, notificaciones, auditoría, D-2 y E-3 como prerrequisito. No entra: mora, final libre, firma criptográfica, mesa de examen automática, catálogo de documentos por carrera.

## 7.1 Paquetes de implementación (cada uno <= 100k tokens)
Todos requieren el PR #771 mergeado. CC-BE-0 es prerrequisito de la promoción correcta; las ambigüedades de la pregunta 20 se resuelven antes de lanzarlo.
| Paquete | Alcance | Depende de |
|---|---|---|
| CC-BE-0 (prerrequisito) | Recuperatorios (cuota por defecto 1 por materia, nota original conservada, nota efectiva, validación de cuota, endpoint de carga, auditoría, migración) **más la regla nueva de TP aprobados antes de cargar un parcial o recuperatorio** (`PendingCourseworkException`); spec funcional breve propia | #771 |
| CC-BE-1b | Regla de cierre: correlativa incumplida va a Final con alerta `UNMET_PREREQUISITE`; revisión de los caminos de inscripción sin revalidación (changeSection, lista de espera); componente compartido de correlativas usado por `FinalExamEligibilityEvaluator` si se aprueba la pregunta (c) | CC-BE-1 |
| CC-BE-1 | Migración (cierre, snapshot con 5 requisitos y nota de promoción, libro y folio, auditoría, secuencia de acta), `PromotionPolicy`/`RegularityPolicy` extraídas de `GradeItemRecorder`, regla de correlativas extraída a un componente compartido | #771 |
| CC-BE-2 | Puertos de pagos y legajo en batch, estado `NOT_VERIFIED`, cálculo de correlativas en batch, test de cantidad de queries | CC-BE-1 |
| CC-BE-3 | GET de la planilla (DTO por rol: docente, Administrativo/Director, Preceptor), endpoint de correlativas por alumno, confirmar, observaciones | CC-BE-2 |
| CC-BE-4 | Aprobar y cerrar (Administrativo, libro y folio), cierre sin confirmación, excepciones y reapertura (Director), aplicar resultados y egreso al cierre | CC-BE-3 |
| CC-BE-5 | Exportación: xlsx (POI) y PDF del acta (PDFBox con fuente embebida), endpoint con nombre ASCII, tests de acentos, eventos, recordatorios 3 y 7 días | CC-BE-4 |
| CC-FE-1 | Ruta, `DataTable` modo planilla con columna fija, KPIs, requisitos con tilde/cruz, bajas, drawer de correlativas, vista del docente | CC-BE-3 (puede arrancar con datos simulados) |
| CC-FE-2 | Vistas del Administrativo (confirmación en dos pasos con libro y folio) y del Director (excepciones, reapertura), botón Exportar | CC-BE-5 y CC-FE-1 |
| CC-QA | Escenarios temporales, facturación apagada y prendida, permisos por rol, 390 px | todos |
CC-BE-5 y CC-FE-1 pueden ir en paralelo.

## 8. Verificación
`./mvnw verify` (CI local completo) + Vitest + ESLint + ArchUnit/Modulith (sin violaciones nuevas) ; probar con usuarios demo (test-users.md): docente, director; flujo completo con facturación apagada y prendida; mobile 390 px.
