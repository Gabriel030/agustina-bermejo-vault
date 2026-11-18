---
proyecto: agustina-bermejo-app
tipo: análisis
estado: para decisión del dueño
fecha: 2026-11-08
alcance: máquinas de estado y reglas académicas/de gestión (sin motor de facturación)
---

# Análisis - Consistencia de estados y reglas de negocio (8-nov)

Solo lectura. Código leído desde `origin/develop` (extraído con `git archive` a un directorio temporal). No ejecuté la app, ni tests, ni Maven, ni Postgres. Toda afirmación lleva `archivo:línea` o nombre de método; lo que no pude comprobar está en la sección 6.

Rutas abreviadas: `ev/` = `backend/src/main/java/com/red_escuela/backend/evaluation`, `en/` = `.../enrollment`, `at/` = `.../attendance`, `as/` = `.../academicstructure`, `gr/` = `.../graduation`, `id/` = `.../identity`.

## 0. Resumen ejecutivo

1. **Solo billing y la entrega de notificaciones tienen máquinas de estado formales** (`shared/domain/statemachine/StateTransitionTable`, 17 usos, todos en `billing/` y `notification/delivery`). Todo el dominio académico (inscripciones, mesas, notas, asistencia, postulaciones, egreso) valida transiciones con `if (status != X)` dispersos. Resultado: hay estados que ningún código escribe (`GRADED`, `IN_PROGRESS`, `PAUSED`, `CLOSED` de ciclo, `REVOKED`, `REACTIVATED`) y transiciones que faltan.
2. **El hallazgo más grave del eje es el ciclo de vida del registro a mesa** (E-1): `ExamBoardRegistrationStatus.GRADED` nadie lo setea, y esa ausencia deja a un alumno sin poder volver a rendir, sin forma de registrar un "ausente", y con dos contadores de intentos que no coinciden. Los tests pasan porque setean `GRADED` a mano (`ExamBoardRegistrationManagerTest:251, 331, 349`).
3. **La condición de la cursada (REGULAR/FAILED/APPROVED) se recalcula al cargar la nota, antes de publicarla** (E-2), y **las correcciones del Director no la recalculan cuando el estado es FAILED o APPROVED por promoción** (E-3).
4. **La baja de una carrera no baja las cursadas de materia** (E-4), a diferencia de la baja de un curso, que sí cascada.
5. **"Regular" tiene cuatro significados distintos en el código** y "ausencia" tres formas de contarse (E-11).
6. Lo que ya está bien: la regla "JUSTIFIED no es inasistencia" se cumple en riesgo y planilla (partición PRESENT/LATE/JUSTIFIED vs ABSENT/JUSTIFICATION_PENDING, `AttendanceStatus.java`), "docente solo ve sus mesas" se cumple (`ExamBoardController:61-72, 91-95`), `Grade` y `Percentage` centralizan redondeo (HALF_UP, escala 2 / 6), el motor de tiempo usa un único `Clock` (zona fija Buenos Aires, `ApplicationTimeZone`), y la regla de asistencia mínima es equivalente a la de la memoria 2026-10-03 (ver 5.3).

Los hallazgos C-1, C-2, C-4 (concurrencia) y A1 (seguridad) de los análisis del 8-nov **no se repiten acá**; cuando tocan lo mismo los referencio.

## 1. Máquinas de estado reconstruidas

Convención: transición = `origen --disparador (quién)--> destino [efectos]`. "Orfano" = ningún código de `develop` lo escribe.

### 1.1 Inscripción a carrera (`ProgramEnrollment`) y postulación (`ProgramEnrollmentApplication`)

```mermaid
stateDiagram-v2
    [*] --> PENDING: alumno/staff solicita (ProgramApplicationRegistrar.register)
    PENDING --> APPROVED: Director/Admin aprueba (emite factura de ingreso)
    PENDING --> REJECTED: Director/Admin rechaza
    APPROVED --> EXPIRED: job al cerrar admision y factura impaga
    APPROVED --> APPROVED: pago de ingreso crea ProgramEnrollment (la solicitud NO cambia de estado)
```

```mermaid
stateDiagram-v2
    [*] --> ENROLLED: pago de matricula de ingreso (enrollAfterAdmissionPayment) o alta directa
    ENROLLED --> COMPLETED: ProgramEnrollment.complete (aprobacion de solicitud de egreso)
    ENROLLED --> WITHDRAWN: baja voluntaria (Admin/Director) o por mora
    PAUSED --> PAUSED: ORFANO (nadie lo escribe, todos lo leen como activo)
```

- `PAUSED` solo aparece en filtros (`ProgramEnrollment.isActive`, `EnrollmentActivityLookup:16`, ~15 sitios de billing). Pero `ProgramRegularityRule.evaluate` exige `== ENROLLED` (rechaza PAUSED) mientras el resto lo trata como activo.
- `WITHDRAWN` y `COMPLETED` son terminales. Reinscribirse crea otro `ProgramEnrollment` (`ProgramEnrollmentService.createEnrollment:133-146`) **sin heredar nada** (ver E-9).

### 1.2 Inscripción a materia (`SubjectSectionEnrollment`) y a módulo de curso (`CourseSubjectSectionEnrollment`)

```mermaid
stateDiagram-v2
    [*] --> ENROLLED: enroll con cupo
    [*] --> WAITLISTED: enroll sin cupo
    WAITLISTED --> ENROLLED: promocion automatica al liberarse un cupo (solo 1 por baja)
    ENROLLED --> WITHDRAWN: baja (preceptor/admin/alumno)
    ENROLLED --> WITHDRAWN: changeSection (origen)
    WITHDRAWN --> ENROLLED: reinscripcion misma comision (reusa fila, conserva enrolledAt)
    WITHDRAWN --> WAITLISTED: idem sin cupo
    ENROLLED --> REGULAR: parciales aprobados + (no libre por faltas) [GradeItemRecorder]
    ENROLLED --> FAILED: promedio < minimo regular, o TP desaprobado
    ENROLLED --> APPROVED: promocion
    REGULAR --> APPROVED: final aprobado
    REGULAR --> FAILED: final desaprobado sin intentos restantes
    REGULAR --> REGULAR: final desaprobado con intentos restantes
    IN_PROGRESS --> IN_PROGRESS: ORFANO
    WAITLISTED --> WAITLISTED: sin salida manual (E-6 de CC-3)
```

- `IN_PROGRESS` jamás se escribe (`setStatus(EnrollmentStatus` en 9 sitios: ninguno lo usa). Sigue presente en ~40 condiciones `IN (ENROLLED, IN_PROGRESS, ...)` de back y front.
- `FAILED`, `APPROVED` no tienen salida. `FAILED` no impide re-inscribirse en otra comisión (`calculateAttemptNumber` suma intento).
- Quién dispara REGULAR/FAILED/APPROVED: **solo** `GradeItemRecorder.applyProgramEnrollmentCondition` (`:134-152`) vía carga de nota (`:116`), corrección (`PublishedGradeCorrector.correct:90` → `recalculate*`) o cambio de asistencia (`CourseworkConditionRecalculator.onAttendanceStatusChanged`). Efecto lateral: si queda APPROVED, `graduationRequestTrigger.requestGraduationIfEligible` (`:148-150`) crea la solicitud de egreso.

### 1.3 Inscripción a curso (`CourseEnrollment`, padre) y sus módulos

```mermaid
stateDiagram-v2
    [*] --> ENROLLED: enroll con cupo de CURSO
    [*] --> WAITLISTED: enroll sin cupo de CURSO
    WAITLISTED --> ENROLLED: promocion por baja de otro inscripto
    WAITLISTED --> WAITLIST_EXPIRED: job diario 08:00 al pasar el plazo (cancela los modulos)
    ENROLLED --> WITHDRAWN: baja voluntaria o por mora (cascada a modulos)
    ENROLLED --> ENROLLED: APPROVED/FAILED/REGULAR del padre NUNCA se escriben
```

Cada módulo (hijo) tiene su propio estado por cupo **de comisión** (`CourseEnrollmentService.createOrReactivateSubEnrollment:168-209`), independiente del estado del padre (por cupo de **curso**, `:190-194`). Ver E-8.

### 1.4 Mesa de examen (`ExamBoard`) y registro (`ExamBoardRegistration`)

```mermaid
stateDiagram-v2
    [*] --> SCHEDULED: alta manual o por aprobacion de configuracion de evaluacion
    SCHEDULED --> SCHEDULED: reprogramar (sin notas cargadas)
    SCHEDULED --> CANCELED: cancelar (sin notas) [registros REGISTERED pasan a WITHDRAWN]
    SCHEDULED --> CLOSED: close (solo si ahora >= examDate)
    CANCELED --> CLOSED: close() NO verifica estado (E-12)
```

```mermaid
stateDiagram-v2
    [*] --> REGISTERED: alumno/staff se anota
    REGISTERED --> WITHDRAWN: baja (sin mirar mesa ni nota)
    REGISTERED --> WITHDRAWN: mesa cancelada
    WITHDRAWN --> REGISTERED: reinscripcion (reusa fila)
    REGISTERED --> GRADED: ORFANO, nadie lo escribe
```

- El registro **nunca sale de REGISTERED** tras rendir. El front lo sabe y lo esquiva: `TabMesasDeExamen.jsx:259-261` ("el status nunca pasa a GRADED en el backend, 'ya rindió' se deriva de si hay nota").
- Reglas de alta (programa): mesa SCHEDULED, ventana abierta salvo excepción `LATE_EXAM`, cursada REGULAR, no libre por faltas, misma materia, una sola mesa REGISTERED por materia, límite de intentos (`ExamBoardRegistrationManager:79-142`). Curso: sin cuota de matrícula ni excepción `LATE_EXAM` (`:145-200`), y el alumno de curso no puede anotarse solo (`MeExamBoardRegistrationController:64-73` exige `programSectionEnrollmentId`).

### 1.5 Notas

```mermaid
stateDiagram-v2
    [*] --> Borrador: docente carga (POST grade-items) [recalcula condicion YA]
    Borrador --> Borrador: docente edita (mientras la columna no se publique)
    Borrador --> Publicada: docente publica la columna (type+seq de la comision)  [bloquea la columna para todos]
    Publicada --> Corregida: Director corrige (motivo, hasta fin del termino, auditado)
    Corregida --> Corregida: nueva correccion
    note right of Publicada: FINAL no se publica ni se audita: se pisa en el lugar
```

No existe una máquina de estados explícita: "borrador/publicada/corregida" se **infiere** de (existencia de `GradeItem`) + (existencia de fila en `section_grade_item_publication` para `(sección, tipo, secuencia)`) + (filas en `grade_item_audit`). Publicar es por **columna**, no por alumno (`SectionGradeItemPublisher.publish`). No hay despublicar.

### 1.6 Asistencia y justificaciones

```mermaid
stateDiagram-v2
    [*] --> PRESENT: docente
    [*] --> ABSENT: docente
    [*] --> LATE: docente
    PRESENT --> ABSENT: correccion mismo dia, mismo docente (con registro AttendanceCorrection)
    ABSENT --> JUSTIFICATION_PENDING: alumno/docente sube comprobante dentro del plazo de dias habiles
    JUSTIFICATION_PENDING --> JUSTIFIED: Admin/Preceptor aprueba
    JUSTIFICATION_PENDING --> ABSENT: Admin/Preceptor rechaza (con motivo; puede reenviar hasta el plazo)
    ABSENT --> JUSTIFIED: staff justifica directo (fuera de plazo exige motivo de excepcion)
    PRESENT --> LATE: pedido de cambio aprobado por staff (AttendanceChangeRequest)
```

Cuenta como **ausencia**: `ABSENT`, `JUSTIFICATION_PENDING`. Cuenta como **presencia**: `PRESENT`, `LATE`, `JUSTIFIED` (`AttendanceStatus.java`). Libre = `ausencias/filas > máximo` con `Percentage` a 6 decimales (`AttendanceRiskReader.evaluateRisk`). `ClassSession` pasa SCHEDULED (transitorio) → HELD (al cargar) o CANCELED (docente).

### 1.7 Ciclos académicos, comisiones y configuración de evaluación

```mermaid
stateDiagram-v2
    [*] --> DRAFT
    DRAFT --> PENDING_APPROVAL: submit (todas las comisiones con titular)
    REJECTED --> PENDING_APPROVAL: re-submit
    PENDING_APPROVAL --> APPROVED: Director (activa comisiones INACTIVE -> ACTIVE)
    PENDING_APPROVAL --> REJECTED: Director
    APPROVED --> CLOSED: ORFANO
```

```mermaid
stateDiagram-v2
    [*] --> DRAFT: al crear la comision (programa)
    DRAFT --> PENDING_APPROVAL: docente titular, SOLO antes de startDate del termino
    REJECTED --> PENDING_APPROVAL: sin ventana
    PENDING_APPROVAL --> APPROVED: Director (crea hasta 2 mesas de final)
    PENDING_APPROVAL --> REJECTED: Director
```

`Subject` sí tiene una máquina propia dentro de la entidad (DRAFT → PENDING_APPROVAL → ACTIVE/REJECTED, ACTIVE ⇄ INACTIVE, `Subject.java:62-125`): es el mejor patrón del dominio.

### 1.8 Egreso y certificados

```mermaid
stateDiagram-v2
    [*] --> REQUESTED: auto al aprobarse una materia y ser elegible, o manual
    REQUESTED --> ADMIN_VERIFIED: administrativo (verifica deuda)
    REQUESTED --> REJECTED
    ADMIN_VERIFIED --> APPROVED: Director (revalida elegibilidad y deuda; ProgramEnrollment.complete)
    ADMIN_VERIFIED --> REJECTED
```

Certificado de egreso: `VALID` → (`REVOKED` orfano). Constancia de regular: `VALID` → `EXPIRED` (job) → (`REVOKED` orfano); `RegularRequestOutcome.PENDING_STAFF` y `RegularCertificateChannel.STUDENT_PORTAL` sin escritor (autoservicio de constancia no implementado).

### 1.9 Prospectos y alumnos

`StudentOnboardingStatus`: `PROSPECTO` → `CONFIRMADO` (`StudentOnboarding.confirmProspect`). Alta pública (`POST /prospects`) o por staff. Baja de alumno: `Person.status = DELETED` + `WITHDRAWN` en `StudentStatusChange` (`WithdrawStudentService`); `StudentStatusChangeType.REACTIVATED` es huérfano.

### 1.10 Lista de orfandades (estados definidos y nunca escritos)

| Enum.valor | Evidencia | Consecuencia |
|---|---|---|
| `ExamBoardRegistrationStatus.GRADED` | solo `ExamBoardRegistrationStatus.java:6` y tests | E-1 |
| `EnrollmentStatus.IN_PROGRESS` | ningún `setStatus` | ruido en ~40 condiciones; el front lo etiqueta ("Cursando") |
| `ProgramEnrollmentStatus.PAUSED` | solo lecturas | `ProgramRegularityRule` lo rechaza, el resto lo acepta |
| `AcademicOfferingCycleStatus.CLOSED` | solo `wasApproved()` | un ciclo nunca se cierra |
| `GradeItemAuditKind.FINAL_REVERT` | solo el enum | el final se pisa sin auditoría (E-5) |
| `StudentStatusChangeType.REACTIVATED` | solo el enum | baja de alumno irreversible (E-9) |
| `GraduationCertificateStatus.REVOKED`, `RegularCertificateStatus.REVOKED` | solo lecturas en verificación pública | no hay caso de uso de revocación |
| `RegularRequestOutcome.PENDING_STAFF`, `RegularCertificateChannel.STUDENT_PORTAL` | sin escritor | autoservicio de constancia no existe |
| `CourseEnrollment` padre: `REGULAR/APPROVED/FAILED` | `CourseEnrollment.java:64` es el único `setStatus` | el padre queda ENROLLED para siempre (E-8) |
| `ClassSessionStatus.SCHEDULED` | se crea y se pisa en la misma transacción | estado transitorio, no persistente en la práctica |

## 2. Hallazgos priorizados

Prioridad: ALTA = produce datos académicos incorrectos o callejón sin salida en un flujo normal; MEDIA = inconsistencia reproducible con camino de recuperación manual; BAJA = deuda/claridad.

### E-1 [ALTA] El registro a mesa nunca pasa a GRADED: reintento bloqueado, "ausente" irrepresentable, dos contadores de intentos

- **Evidencia:**
  - Nadie escribe `GRADED` (grep en `backend/src` y `frontend/src`; el front lo conoce en `PreceptorMesaExamen.jsx:27` y lo documenta como inexistente en `TabMesasDeExamen.jsx:259-261`). Los tests lo fijan a mano: `ExamBoardRegistrationManagerTest:251` (`reachingConfiguredAttemptLimitBlocksNewRegistration`), `:331` (`byDefaultTheRegularFinalHasASingleAttempt`), `:349` (`retakingTheSubjectGrantsANewRegularFinalAttempt`).
  - Unicidad de mesa activa por materia mira solo `REGISTERED`: `ExamBoardRegistrationManager:100-108` (programa) y `:161-166` (curso).
  - Intentos consumidos = registros no-WITHDRAWN: `:116-123, :174-181`. Intentos para pasar a FAILED = **cantidad de ítems FINAL cargados**: `GradeItemRecorder:334` (`finales.size()`) y `:373`.
  - Baja del registro sin mirar mesa ni nota: `ExamBoardRegistrationManager:203-212`; el front lo oculta con nota (`TabMesasDeExamen.jsx:264`), el back no.
  - `Grade` mínimo = 1 (`Grade.java`, `MIN = ONE`): no existe nota "ausente".
- **Escenarios:**
  1. Materia con `maxFinalExamAttempts = 3`. El alumno rinde en la mesa A y la desaprueba (el ítem FINAL queda, la cursada sigue REGULAR porque quedan intentos). Quiere anotarse en la mesa B: `AlreadyRegisteredInAnotherExamBoardException`, porque su registro en A sigue `REGISTERED`. La única salida es que el preceptor dé de baja el registro de A (`WITHDRAWN`), lo que además **libera un intento del contador** (el `WITHDRAWN` no cuenta) y deja un registro "de baja" que tiene nota. Intentos ilimitados por camino manual.
  2. Default (1 intento, regla "un solo final regular"): el alumno REGULAR se anota y **no se presenta**. No hay nota para cargar. Registro `REGISTERED` para siempre, intento consumido (contador de registros = 1), pero `finales.size() = 0` ⇒ nunca pasa a FAILED. Queda REGULAR sin poder anotarse (límite) ni fallar: callejón sin salida hasta que alguien le dé de baja el registro.
  3. Un alumno con nota cargada se da de baja del registro desde la API (el botón está oculto, el endpoint no valida): el registro queda `WITHDRAWN` con nota.
- **Falta (transiciones):** `REGISTERED → GRADED` al cargar el FINAL de esa mesa; `REGISTERED → ABSENT/NO_SHOW` al cerrar la mesa (hoy `ExamBoard.close` no toca registros); `withdraw` solo mientras mesa SCHEDULED y sin nota.
- **Arreglo:** (a) `GradeItemRecorder` marca el registro `GRADED` al guardar un FINAL con `examBoardId`; (b) cerrar mesa pasa los `REGISTERED` sin nota a un estado terminal nuevo (`ABSENT`) que **sí consume intento** pero no bloquea otras mesas; (c) unicidad de mesa activa y contador de intentos sobre la misma definición (registros terminales o activos); (d) `withdraw` exige mesa `SCHEDULED` y sin nota; (e) tests sin `setStatus(GRADED)` a mano. Requiere decisión del dueño (D-1).

### E-2 [ALTA] La condición de la cursada se recalcula con notas en borrador; el alumno ve REGULAR/FAILED/APPROVED antes de la publicación

- **Evidencia:** `loadProgramEnrollmentGrade` guarda el ítem y llama `applyProgramEnrollmentCondition` en la misma transacción (`GradeItemRecorder:115-116`; curso `:185-186`). `calculateResult` toma **todos** los ítems (`:137` `findByProgramSubjectSectionEnrollmentId`), publicados o no. La publicación (`SectionGradeItemPublisher.publish`) solo bloquea la columna y notifica; no participa del cálculo. El test `studentSeesAnItemOnlyAfterItIsPublished` (`GradeItemRecorderTest:377`) cubre el **ítem**, no el estado de la inscripción.
- **Escenario:** el docente carga el segundo parcial de Ana con 3; el promedio queda bajo el mínimo y la inscripción pasa a `FAILED` en el acto, antes de publicar. Si el docente carga todas las notas de promoción, `APPROVED` dispara `requestGraduationIfEligible` (`:148-150`) y puede crear una solicitud de egreso con una nota que el alumno todavía no ve ni puede discutir. La edición de borrador sí recalcula, pero el estado ya se difundió (`StudentCourseSectionEnrollmentResponse` devuelve `status`; **no verifiqué** si el front lo oculta).
- **Arreglo:** o bien (a) el recálculo solo usa ítems publicados y se dispara al publicar y al corregir, o bien (b) se acepta el cálculo en vivo pero se oculta el estado al alumno hasta que estén publicadas las columnas que lo determinan. Decisión D-2.

### E-3 [ALTA] Las correcciones del Director no corrigen la condición cuando está FAILED o APPROVED por promoción

- **Evidencia:** `PublishedGradeCorrector.correct:90` llama `recalculateProgramEnrollmentCondition` → `applyProgramEnrollmentCondition(enrollment, false)` (`GradeItemRecorder:120-125, 134`). `calculateResult` devuelve `null` si el estado actual no es `ENROLLED/IN_PROGRESS/REGULAR` (`:304-308`), y con `null` no se escribe nada (`:145`).
- **Escenarios:** (1) Parciales 3 y 4, mínimo regular 4 → `FAILED`. El Director corrige el 3 a 5 ("error de carga"): el promedio da 4,5 pero el estado sigue `FAILED`. (2) Promoción con parciales 8 y 8 → `APPROVED` (promedio 8 guardado en `finalScore`). Se corrige un 8 a 3: sigue `APPROVED` con `finalScore = 8,00` y `finalGradeType = PROMOTION`. Los tests de corrección (`GradeItemRecorderTest:992-1062`) verifican nota, auditoría y evento, **no** el estado de la inscripción.
- **Consecuencia:** el dato que alimenta egreso, promedio general y certificados queda desfasado de las notas. Es el caso más delicado porque la corrección existe justamente para reparar errores.
- **Arreglo:** el recálculo por corrección debe partir de "estado base derivado" (qué estado daría el esquema con los ítems actuales) y no de "estado actual"; limpiar `finalScore/finalGradeType` si el nuevo resultado no es APPROVED; si la inscripción ya generó una solicitud de egreso/ProgramEnrollment COMPLETED, bloquear o avisar. Test: corrección FAILED→REGULAR, APPROVED(promoción)→REGULAR/FAILED.

### E-4 [ALTA] Dar de baja la carrera no da de baja las cursadas de materia

- **Evidencia:** `ProgramEnrollmentService.withdraw:155-169` solo hace `markWithdrawn` + `registerWithdrawalForBilling`. Contraste: `CourseEnrollmentService.withdraw:231` llama `cancelModuleEnrollments` y promueve la lista de espera. Lo mismo para la baja por mora (`withdrawForNonpayment:150`, invocada por `billing/service/SuspendedEnrollmentClosureService`). Las planillas, el cupo y los anuncios se arman por **estado de la inscripción a materia** (`SectionEnrollmentFinder:105,109,113` con `MEMBER_STATUSES`; cupo `SubjectSectionEnrollmentService.countOccupiedSeats:292-297`), no por el estado de la carrera.
- **Escenario:** el alumno se da de baja de la carrera; sus 5 inscripciones a materias siguen `ENROLLED/REGULAR`, ocupan cupo (las personas en espera no suben), aparecen en la planilla de asistencia del docente (que le carga faltas) y reciben anuncios de comisión. Si la baja fue por mora, además un `REGULAR` conserva acceso a anotarse a mesa (la validación mira la cursada, no la carrera, `ExamBoardRegistrationManager:89-94`).
- **Arreglo:** al dar de baja la carrera, pasar a `WITHDRAWN` las cursadas `ENROLLED/WAITLISTED` y promover esperas; las `REGULAR/APPROVED/FAILED` quedan como historia. Decidir qué pasa con `REGULAR` pendiente de final (D-3). Test de integración baja de carrera con 3 cursadas y una lista de espera.

### E-5 [ALTA] El FINAL se pisa sin auditoría, sin bloqueo y por un segundo camino que evita las reglas de mesa

- **Evidencia:**
  - `GradeItemPublicationLockChecker.requireUnlocked` retorna sin chequear si `type == FINAL`; `SectionGradeItemPublisher.publish` rechaza FINAL; `PublishedGradeCorrector` exige "publicada". El FINAL queda fuera de todo control: `isFinalCorrection` (`GradeItemRecorder:275-277`) lo trata como corrección si el ítem existe y **no registra auditoría** (`GradeItemAuditKind.FINAL_REVERT` jamás se escribe).
  - Camino sin mesa: con `examBoardId == null` basta `teaches(section)` (`validateGradeSource:236-241`); la elegibilidad exige solo `enrollment.isRegular()` (`:279-283`, `RegularStudentForFinalExamPolicy`). No se mira registro a mesa, ventana, límite de intentos ni "libre por faltas", que sí exige `ExamBoardRegistrationManager:92-94`.
  - La unicidad del ítem es `(inscripción, tipo, secuencia)` (`findBy...AndTypeAndSequenceNumber`, `:107-110`): un segundo intento con la misma secuencia reemplaza al primero como "corrección".
- **Escenario:** un docente de la comisión carga el FINAL de un alumno `REGULAR` que superó el límite de faltas y que nunca se anotó en una mesa; la cursada pasa a `APPROVED`. Meses después, el mismo docente (o cualquiera del tribunal de una mesa abierta) vuelve a mandar el FINAL con otra nota: se pisa, se recalcula, y no queda rastro de quién ni cuándo, aunque la materia ya haya contado para el egreso.
- **Arreglo:** FINAL pasa por el mismo control de corrección que el resto: auditoría obligatoria (`FINAL_REVERT`/`CORRECTION`) con motivo, bloqueo tras cierre de mesa o fin del término, y una sola vía de carga (mesa) salvo decisión explícita. D-4: ¿existe el final fuera de mesa?

### E-6 [MEDIA-ALTA] Se puede cursar de nuevo una materia ya aprobada o regularizada

- **Evidencia:** `SubjectSectionEnrollmentService.enroll:106-112` rechaza solo si hay una inscripción `ENROLLED/IN_PROGRESS/WAITLISTED` en la misma materia. `APPROVED` y `REGULAR` no se miran; `calculateAttemptNumber:138-150` solo cuenta `FAILED/WITHDRAWN`. `validatePrerequisites` no consulta si la materia ya está aprobada.
- **Escenario:** un alumno con la materia `APPROVED` (o `REGULAR` esperando final) se inscribe a otra comisión: ocupa un cupo, genera cargos de la cursada, y `ProgramProgressReader.listApprovedSubjects` seguirá contándola una sola vez pero `hasActiveEnrollment` dirá "cursando". Una segunda aprobación duplica `finalScore` en el promedio (`ProgramProgressReader:60-68`, promedio de **todas** las inscripciones con `finalScore`).
- **Arreglo:** rechazar con 409 si existe `APPROVED` en la materia para esa inscripción a carrera, y decidir (D-5) si `REGULAR` vigente impide recursar.

### E-7 [MEDIA] La inscripción de programa no respeta ciclo sin aprobar, comisión INACTIVE ni término INACTIVE

- **Evidencia:** `enroll` solo valida ventana del término y pre-requisitos (`SubjectSectionEnrollmentService:93-103`); `SectionFinder.findProgramSection:46-51` no mira estado. Las comisiones de un ciclo nacen `INACTIVE` (`CreateCycleSectionService:90`) y se activan al aprobar (`ApproveCycleService`, `s.setStatus(ACTIVE)`). La vía de cursos sí filtra `ACTIVE` (`CourseCatalogFinder:63`). `isOfferingApproved()` solo se usa para listas de docentes (`TeachingSectionService:28,32`, `StaffAssignmentLister:57,62`). `Term.status` (ACTIVE/INACTIVE) no se consulta en inscripción, notas ni asistencia (`TermDeactivation.deactivate` solo cambia el estado); `deactivate()` de comisión tampoco cascada.
- **Escenario:** `POST /me/section-enrollments` con el `sectionId` de una comisión de un ciclo en borrador (los ids son secuenciales) inscribe al alumno antes de que el Director apruebe la oferta. **No verifiqué** si el catálogo del alumno filtra esas comisiones; el endpoint, por lectura, no lo exige.
- **Arreglo:** `enroll`/`changeSection` exigen `section.status == ACTIVE` y oferta aprobada; desactivar un término o comisión con inscripciones activas debe avisar/bloquear.

### E-8 [MEDIA] Cursos: dos estados de cupo independientes y un padre que no refleja el resultado

- **Evidencia:** el padre se calcula por cupo de curso (`CourseEnrollmentService.calculateStatusByCourseCapacity:190-194`, cuenta `ENROLLED/IN_PROGRESS` de todo el curso) y cada módulo por cupo de su comisión (`calculateStatusByCapacity:201-209`, cuenta además `REGULAR`). El padre jamás llega a REGULAR/APPROVED/FAILED (único `setStatus` en `CourseEnrollment.java:64`); el egreso del curso lo deriva de los módulos (`CourseGraduationSource.requireEligible`).
- **Escenarios:** (a) padre `WAITLISTED` pero módulos `ENROLLED`: el alumno en espera de curso ya aparece en planillas de módulo y se le puede cargar asistencia y notas. (b) padre `ENROLLED` con un módulo `WAITLISTED`. (c) los inscriptos aprobados siguen contando como `ENROLLED` en el cupo del curso (`countOccupiedSeats` no excluye cursos terminados; si el curso es por edición no impacta, **no verifiqué** que lo sea).
- **Arreglo:** decidir una sola autoridad de cupo (D-6): o el curso decide y los módulos heredan, o cada módulo decide y el padre se deriva.

### E-9 [MEDIA] Baja de alumno irreversible y reinscripción a carrera sin historia

- **Evidencia:** `WithdrawStudentService:21-27` pone `Person.status = DELETED`; no hay endpoint de reactivación (`StudentController` solo tiene `/withdraw`, `StudentStatusChangeType.REACTIVATED` sin uso; sí existe para personal: `ReactivateStaffService`). Unicidad `uk_person_document (document_type, dni)` (`V101`) y `uk_person_email_normalized` (`V79`) incluyen filas DELETED, así que ni siquiera se puede registrar de nuevo con los mismos datos.
- **Escenario:** el instituto da de baja por error a una alumna con la carrera `COMPLETED`/`WITHDRAWN`: no hay forma de reactivarla ni de crear otra cuenta con su DNI.
- **Reinscripción a carrera:** `createEnrollment` crea un `ProgramEnrollment` nuevo; correlatividades y avance se calculan por `programEnrollmentId` (`validatePrerequisites:343-347`, `ProgramProgressReader`). Un alumno que se reinscribe empieza de cero aunque tenga 20 materias aprobadas. No hay equivalencias (Épica 14 está en el índice, sin código que lo resuelva).
- **Arreglo:** caso de uso `reactivate student` (simétrico a `ReactivateStaff`), y decisión de producto sobre arrastre de historia (D-7).

### E-10 [MEDIA] Excepciones del Director: `LATE_EXAM` y `PREREQUISITE_WAIVER` son permanentes y no consumibles

- **Evidencia:** `DirectorApprovalRequestRepository.hasApproved` = existe una aprobada por `(carrera-inscripción, materia, tipo)` sin vencimiento ni uso único (`:24-27`); `LateExamApprovalChecker.hasApprovedLateExam` la usa para saltear la ventana (`ExamBoardRegistrationManager:85-88`). Solo aplica al camino de programa.
- **Escenario:** el Director aprueba "examen fuera de término" para una mesa de julio; en diciembre ese alumno puede anotarse a cualquier mesa de esa materia, fuera de ventana, sin nueva aprobación. Ya figura en "Deuda técnica" #4 que aprobar una excepción "no destraba" validaciones; acá el problema inverso: se destraba de más.
- **Arreglo:** vincular la excepción a una mesa (o a un término) y consumirla al usarla.

### E-11 [MEDIA] Reglas duplicadas con resultados distintos: "regular" (4 definiciones) y "ausencia" (3 conteos)

- **"Regular":**
  1. `EnrollmentStatus.REGULAR` (cursada aprobada, habilita final): `GradeItemRecorder`.
  2. `ProgramProgressView.regular` = "tiene alguna cursada ENROLLED/IN_PROGRESS/REGULAR" (`ProgramProgressReader:70-75`), usada por la etiqueta "Mis carreras". La memoria 4-nov ya lo marca (`project_definicion_alumno_regular`).
  3. `RegularityRule` de constancias: carrera `ENROLLED` (excluye PAUSED), con cursada activa, sin ser libre por faltas, y plata por `RegularStandingGate`. Si ninguna comisión tiene límite de faltas, el veredicto es "regular" con `controlled=false` (`AttendanceStandingSummary`).
  4. Inscripción a mesa: REGULAR + no libre por faltas (`ExamBoardRegistrationManager:89-94`), pero la **carga** del FINAL solo pide REGULAR (E-5).
  - Además, nada vence la regularidad: un `REGULAR` de 2026 se puede anotar a mesa indefinidamente (**requisito no documentado**; D-8).
- **"Ausencia":** (a) riesgo/libre y planilla: `ABSENT + JUSTIFICATION_PENDING` (`AttendanceStatus.countsAsAbsence`, `AttendanceRiskReader`, `countByProgram...`); (b) segmento de anuncios `ABSENCES`: solo `ABSENT` (`SectionAbsenceCountsReader:26,33` → `AttendanceRepository:30-49`) con umbral **absoluto** `>= 3` (`AttendanceResolver:11,20`); (c) planilla/export: porcentaje redondeado a 0 decimales HALF_UP (`AttendanceExporter:121`) mientras el libre decide con 6 decimales; y "ausencias restantes" usa `FLOOR` (`SectionRosterBuilder:89`).
- **Escenario:** una alumna con una falta con comprobante pendiente cuenta para "libre" pero no aparece en el segmento de anuncio "con faltas"; un docente ve "25 %" en el export de una alumna que el sistema ya considera libre con 25,4 % frente a un máximo de 25 %.
- **Arreglo:** un único lector de estado de asistencia (`AttendanceRiskReader`) para todos los consumidores; nombrar los cuatro "regular" distinto en código y UI (`CURSADA_REGULAR`, `ALUMNO_REGULAR_INSTITUCIONAL`, etc.).

### E-12 [MEDIA] Mesa de examen: cierre, fechas y alta de mesas por comisión

- **`close()` resucita mesas canceladas:** `ExamBoard.close:66-75` solo corta si ya está `CLOSED`; una mesa `CANCELED` con fecha pasada pasa a `CLOSED` y conserva `canceledAt/cancelReason`. El endpoint `POST /exam-boards/{id}/close` no valida más (`ExamBoardController:82-86`). Tampoco exige notas cargadas ni toca los registros (E-1).
- **Fechas sin validar:** `CreateExamBoardRequest` y `RescheduleExamBoardRequest` solo `@NotNull` en `examDate`; no hay `@Future`, ni `registrationStart < registrationEnd <= examDate`, ni examDate dentro del término (`ExamBoardManager.create:57-83`, `ExamBoardRescheduler:33-48`). Con `registrationEnd == null`, `requireOpenRegistrationWindow` deja anotarse **después** de la fecha del examen (`ExamBoardRegistrationManager:239-247`).
- **Notas antes de tiempo:** `validateGradeSource` exige solo `SCHEDULED` y tribunal (`GradeItemRecorder:243-251`): se puede cargar el FINAL antes de la fecha de la mesa.
- **Mesas duplicadas:** `SectionFinalCallCreator.createFinalCalls` crea hasta 2 mesas por comisión aprobada (`ApproveSectionEvaluationConfigService`); mesas son por materia, no por comisión, así que N comisiones de la misma materia y término generan 2N mesas casi iguales (**a confirmar con el dueño** si es intencional) y sin tribunal asignado.
- **Aprobación tardía:** si el Director aprueba la configuración cuando `finalCallNDate - 2 días` ya pasó, la mesa nace con ventana vencida (`registrationStart = reviewedAt`, `registrationEnd = examDay-2d 23:59`).
- **Reloj:** `ExamBoardCanceler:39` usa `ApplicationTime.now()` y `ExamBoardManager.close` usa el `Clock` inyectado; hoy comparten reloj (`ClockConfig:18`).
- **Arreglo:** guardas de dominio en `ExamBoard` (estados permitidos para `close`, invariantes de fechas), y decisión sobre el alta automática por comisión (D-9).

### E-13 [MEDIA] Configuración de evaluación de comisión: callejón y desacople

- **Evidencia:** `SectionEvaluationConfig.canBeSubmitted:70-73`: `DRAFT` solo se puede enviar mientras `now < term.startDate`; `REJECTED` siempre. `isEditable()` es true para DRAFT, así que pasado el inicio del término una config en borrador queda **editable pero no enviable**, y no hay camino de rescate (el Director solo aprueba/rechaza `PENDING_APPROVAL`, `ApproveSectionEvaluationConfigService:36-39`). El recordatorio se ancla en `enrollmentStart` a 10 y 5 días exactos (`SectionEvaluationConfigReminderJob:44-62`), mientras la ventana se ancla en `startDate`: si el job no corre esos dos días, no avisa.
- **Desacople:** la carga de notas depende de `section.evaluationScheme` (`GradeItemRecorder:90-93`), no de la configuración aprobada; las fechas de parciales/TP aprobadas no gobiernan nada (la fecha del ítem es libre, `CreateGradeItemRequest.date` `@NotNull` sin rango). Además `sequenceNumber` (hasta 1000) no se valida contra la cantidad esperada del esquema, y `todosLosParcialesCargados` cuenta ítems (`:320-321`): ítems extra o mal numerados hacen disparar el cálculo antes de tiempo.
- **Arreglo:** permitir al Director (o administrativo) enviar/forzar una config tardía, y validar `sequenceNumber ∈ [1, esperados]` en la carga.

### E-14 [MEDIA] Postulación: `APPROVED` ambiguo, aprobación fuera de ventana, job que reprocesa

- **Evidencia:** la solicitud queda `APPROVED` aun cuando ya generó el `ProgramEnrollment` (`ProgramEnrollmentAdmissionPaymentListener.enrollOnce:44-62` no la transiciona). La consulta del job de vencimiento selecciona todas las `APPROVED` con factura y `admissionEnd < hoy` (`ProgramEnrollmentApplicationRepository:33-38`), incluidas las pagadas; el cancelador las descarta (`NOT_CANCELLABLE`, `AdmissionApplicationExpiration:36-44`) pero la lista **crece sin tope** y se reprocesa a diario. `ApproveProgramEnrollmentApplicationService:39-57` no revalida la ventana de la cohorte.
- **Escenario:** el Director aprueba una postulación el día siguiente al cierre de admisión: se emite la factura, se notifica "aprobada" (`ProgramApplicationApprovedEvent`), y el siguiente ciclo del job la pasa a `EXPIRED` y cancela la factura sin pasar por el alumno.
- **Arreglo:** estado terminal explícito (`ENROLLED`/`CONVERTED`) al crearse la matrícula, validar ventana al aprobar (o extenderla explícitamente).

### E-15 [MEDIA-BAJA] Asistencia: pedidos de cambio y recuento

- Los pedidos de cambio no deduplican pendientes por asistencia ni validan que el estado actual coincida con `previousStatus` al aprobar: `AttendanceChangeRequestSubmitter.submit` no consulta pendientes y `ApproveAttendanceChangeRequestService.approve` aplica `requestedStatus` directamente (`Attendance.applyApprovedChange`). Dos pedidos pendientes distintos para el mismo registro se pisan en orden de aprobación; aprobar un cambio a `PRESENT` sobre un `JUSTIFIED` deja `justificationReason/justifiedBy` colgados (`Attendance.@PreUpdate` solo limpia el rechazo cuando `status != ABSENT`).
- El denominador del libre es `count(filas de asistencia del alumno)`, no "clases dictadas": un alumno sin fila ese día (el docente no lo incluyó) no suma al total; la memoria 2026-10-03 pide "clases dictadas hasta el momento, excluyendo canceladas". Lo de canceladas ya está en **C-2**.
- Con 1 sola clase dictada y 1 ausencia el alumno es libre (100 % > máximo): es coherente con la regla ("clases dictadas hasta el momento", `AttendanceRegimeField.jsx:37`) pero mostrar "libre" en la primera clase es ruidoso para el alumno y dispara `holdWhileFree` (no pasa a REGULAR) y bloquea la anotación a mesa mientras dure.

### E-16 [MEDIA-BAJA] Prospectos: edición sin guarda de estado y confirmación sin requisitos

- `StudentOnboarding.saveProspectDraft:60-85` y `ProspectService.addDocument` no verifican `onboardingStatus == PROSPECTO`: el endpoint `PUT /prospects/{id}` (cualquier PRECEPTOR/ADMIN/DIRECTOR) modifica DNI, domicilio y fecha de nacimiento de un alumno `CONFIRMADO` sin pasar por `ContactChangeRecorder` (`ContactChangeType.DOCUMENT_CHANGED` queda sin registrar).
- `confirmProspect` no exige correo verificado ni documentos subidos (el faltante de documentos se calcula en el listado, `ProspectService.listProspects`, y solo se exige al postular a carrera: `validateStudentCanEnrollInProgram`). La inscripción a un **curso** (`validateCanEnroll`) no verifica documentos.

### E-17 [BAJA] Certificados, ciclo y tiempo

- No existe revocación de certificados (`REVOKED` huérfano) ni autoservicio de constancia (`STUDENT_PORTAL`, `PENDING_STAFF` huérfanos). Si se corrige una nota después del egreso (E-3, E-5) el certificado queda vigente.
- `AcademicOfferingCycleStatus.CLOSED` huérfano: un ciclo aprobado nunca se cierra ni bloquea nuevas comisiones.
- Tiempo: 71 usos de `LocalDateTime.now(clock)` y 45 de `ApplicationTime`; quedan **10** `LocalDateTime.now()` sueltos fuera de billing (por ejemplo `TermResponse:20` calcula `enrollmentOpen` y `CourseResponse:50` `registrationOpen` con reloj real, mientras la validación usa el `Clock` inyectado). En producción coinciden (JVM en `America/Argentina/Buenos_Aires`, `ApplicationTimeZone.applyAsJvmDefault`); en demo/tests con reloj simulado la UI y el back discrepan. Las columnas son `timestamp` sin zona (79 migraciones con `timestamp`): válido con zona única fija, no portable.

## 3. Validaciones que viven en un solo lugar

| Regla | Dónde sí | Dónde falta |
|---|---|---|
| No darse de baja de una mesa con nota | front: `TabMesasDeExamen.jsx:264` | back: `ExamBoardRegistrationManager.withdraw:203-212` y ambos controllers |
| Baja de materia solo ENROLLED/IN_PROGRESS | front y back (coinciden: `AlumnoMateriaDetalle.jsx:15`; `SubjectSectionEnrollmentService:156`) | **la espera no tiene baja en ninguno de los dos** (ya en C-4) |
| Alumno de curso no puede anotarse solo a mesa | back: `MeExamBoardRegistrationController:64-73` | ausente en documentación; no hay pantalla |
| Final solo con regular | back, en `GradeItemRecorder` y en registro | el registro exige además "no libre por faltas"; la carga no (E-5) |
| Fechas de mesa coherentes | ninguna | front ni back (E-12) |
| `sequenceNumber` dentro de lo esperado | ninguna | E-13 |

## 4. Contraste con reglas documentadas

| Regla (fuente) | Estado en el código |
|---|---|
| JUSTIFIED no es inasistencia (memoria 3-oct) | **Cumple**: partición en `AttendanceStatus`. Dudoso solo el texto del front ("las justificadas no cuentan") frente a `JUSTIFICATION_PENDING` que sí cuenta. |
| Docente solo ve sus mesas (memoria 3-oct) | **Cumple** en listado, detalle e inscriptos (`ExamBoardController:61-72, 91-95`); carga de notas exige tribunal (`GradeItemRecorder:248`). Falla la ligadura mesa-materia-alumno (A1). |
| Un solo final regular (memoria 3-oct, V77) | **Cumple a medias**: `maxFinalExamAttempts = 1` por default (`Subject.java:25`), pero el contador de registros y el de ítems divergen (E-1) y el final sin mesa no consume nada (E-5). |
| Final libre | No implementado (conocido). |
| Asistencia mínima con techo, "clases dictadas, sin canceladas" (memoria 3-oct) | **Equivalente** el cálculo (ausencias ≤ ⌊máximo × total⌋ ⇔ presentes ≥ ⌈mínimo × total⌉; verificado por razonamiento con casos de 7, 10, 13, 15, 17, 20 y 21 clases). **No cumple**: el % es por comisión y opcional (`CreateSectionRequest`: `NOT_REQUIRED`; sin él, `evaluateRisk` devuelve `calculable=false` y el alumno jamás es libre) en vez de "por carrera", y las canceladas siguen contando (C-2). |
| Regular = al día con asistencia y pagos (memoria 4-nov) | Constancias lo implementan (`RegularStandingGate`); `progress.regular` y la etiqueta de "Mis carreras" siguen con el significado viejo (E-11). |
| Corrección de notas hasta fin del término, solo Director, auditada (memoria 7-nov) | **Cumple** para ítems EXAM/TP publicados (`PublishedGradeCorrector`); no cubre FINAL (E-5) ni recalcula estados terminales (E-3). |
| Aprobación de la configuración de evaluación solo por Director (memoria 7-oct) | **Cumple** (`SectionEvaluationConfigController:59-67`). |

## 5. Cálculos y redondeos

1. **Promedios:** una sola implementación, `Grade.average` (suma/n a 6 decimales HALF_UP y luego a 2 decimales HALF_UP), usada por promoción, régimen, promedio general; la ponderada replica el mismo esquema (`GradeItemRecorder:416-432`). `Grade` valida 1,00–10,00 con a lo sumo 2 decimales. No hay promedios sueltos en front (solo agregados de visualización: `StaffSectionRoster.jsx:135-136`, promedio de porcentajes de asistencia de la planilla, no usado para decisiones).
2. **Promedio general de la carrera** = promedio simple de `finalScore` de **todas** las inscripciones con nota (`ProgramProgressReader:60-68`): no ponderado por créditos y duplica materias recursadas (E-6).
3. **Asistencia:** ver E-11 y 4; el umbral usa `Percentage` (6 decimales) correctamente; el export redondea para mostrar.
4. **Dinero/porcentaje:** fuera de alcance salvo `weight` como `Double` en `CreateGradeItemRequest` (contradice la regla de VOs de la memoria 3-oct; la ponderación se pasa a `BigDecimal.valueOf(double)` en `GradeItemRecorder:421`).

## 6. No verificado (a propósito)

- No ejecuté nada. Todo es lectura estática de `origin/develop`. No corrí tests, ni la app, ni consultas a base.
- E-2: no comprobé si el front del alumno muestra el estado de la inscripción antes de publicar; el back lo devuelve.
- E-7: no revisé qué lista de comisiones consume el alumno para inscribirse (catálogo); solo que el endpoint no lo exige.
- E-8(c): no verifiqué si un `Course` es una edición única (si lo es, el cupo acumulado no impacta entre ediciones).
- E-12 (mesas duplicadas por comisión): puede ser intencional; no encontré spec que lo diga. No revisé si el front de mesas deduplica.
- Notificaciones: no revisé qué se notifica en cada transición (hay `COURSE_WAITLIST_EXPIRED` pero **ninguna** notificación de "te promovieron de la lista de espera"; búsqueda en `NotificationType`).
- Egreso: no revisé el flujo de re-solicitud tras un `REJECTED` (el auto-pedido solo se dispara al aprobarse una materia, `GradeItemRecorder:148-150`).
- Reglas de correlatividad con equivalencias (Épica 14) y planes de estudio con optativas: solo leí `ProgramProgressReader` y `validatePrerequisites`; `maxAllowed` de grupos electivos no interviene en `fulfilled` (`ProgramProgressReader:92-97`).
- Concurrencia: no repito C-3 a C-13; no verifiqué si E-1 admite carrera entre cierre de mesa y carga de nota.
- No revisé `Course`/`CourseSubject` salvo lo que toca inscripción, mesas y egreso; ni anuncios más allá del segmento de faltas.
- Los seeds `demo/*` no se consideraron.

## 7. Decisiones que necesito del dueño

| # | Pregunta | Afecta |
|---|---|---|
| D-1 | Alumno que no se presenta a la mesa: ¿consume el intento? Propuesta: sí (`ABSENT`), sin bloquear la próxima mesa de otro llamado. ¿Y se puede reinscribir si el intento no se consumió? | E-1 |
| D-2 | ¿El estado REGULAR/FAILED/APPROVED se calcula con lo cargado o solo con lo publicado? | E-2 |
| D-3 | Baja de carrera: ¿qué pasa con cursadas `REGULAR` pendientes de final y con `APPROVED`? ¿Se conservan como historia? | E-4, E-9 |
| D-4 | ¿Existe el FINAL cargado por el docente de la comisión sin mesa? Si sí, ¿con qué controles (ventana, intentos, faltas, auditoría)? | E-5 |
| D-5 | ¿Una materia `REGULAR` vigente puede recursarse? ¿Una `APPROVED` jamás? | E-6 |
| D-6 | Cursos: ¿quién manda en el cupo, el curso o cada módulo? | E-8 |
| D-7 | Reinscripción a la misma carrera: ¿se arrastran las materias aprobadas? ¿Reactivar alumno dado de baja? | E-9 |
| D-8 | ¿La regularidad vence (por turnos o años)? | E-11 |
| D-9 | Mesas de final por comisión vs por materia | E-12 |
| D-10 | La excepción `LATE_EXAM`: ¿por mesa, por término o permanente? | E-10 |

## 8. Backlog (paquetes ≤100k tokens, cada uno entrega algo observable)

Los paquetes CC-1, CC-2, CC-3 del análisis de concurrencia y P1 del de seguridad ya cubren C-1/C-2/C-4/A1; los siguientes no los incluyen. `[spec]` = necesita decisión previa (sección 7).

| Paquete | Alcance | Hallazgos | Resultado observable | Prioridad |
|---|---|---|---|---|
| ES-1 Ciclo de vida del registro a mesa `[spec D-1]` | `GRADED` al cargar FINAL, estado `ABSENT` al cerrar, unicidad e intentos sobre la misma definición, baja de registro solo con mesa SCHEDULED y sin nota, sacar el `setStatus(GRADED)` manual de los tests | E-1 | Se puede rendir el segundo llamado tras desaprobar; el "ausente" queda registrado | 1 |
| ES-2 Correcciones que recalculan de verdad | Estado derivado desde ítems actuales; limpiar `finalScore`; alerta si ya hay egreso; tests FAILED→REGULAR y promoción→FAILED | E-3 | Corregir una nota cambia la condición de la cursada | 1 |
| ES-3 Baja de carrera con cascada `[spec D-3]` | `ProgramEnrollmentService.withdraw` y baja por mora bajan cursadas `ENROLLED/WAITLISTED`, promueven esperas; test de integración | E-4 | Cupos y planillas se liberan al dar de baja | 1 |
| ES-4 Final auditado y única vía `[spec D-4]` | Auditoría y bloqueo del FINAL (`FINAL_REVERT`), validar mesa-alumno-materia (en conjunto con P1 de seguridad), exigir "no libre por faltas" en la carga | E-5 | Historial de cambios del final; no se pisa en silencio | 1 |
| ES-5 Estado de cursada sobre lo publicado `[spec D-2]` | Recalcular al publicar/corregir en vez de al cargar; o ocultar estado al alumno | E-2 | El alumno solo ve estados respaldados por notas publicadas | 2 |
| ES-6 Guardas de inscripción | Rechazar recursar `APPROVED` (y según D-5 `REGULAR`), exigir comisión `ACTIVE`+oferta aprobada, términos INACTIVE bloquean; salida de la espera ya en CC-3 | E-6, E-7 | 409 claro en los tres casos | 2 |
| ES-7 Mesa de examen consistente | Invariantes de fechas en `ExamBoard`, `close()` solo desde SCHEDULED, bloquear notas antes de la fecha, ventana por defecto cerrando al examen, validar mesa creada por aprobación tardía | E-12 | No se puede anotar/cargar fuera de tiempo; mesas canceladas no se cierran | 2 |
| ES-8 Estado único de asistencia | Un solo lector para riesgo/planilla/anuncios/export, umbral por `Percentage`, unificar `JUSTIFICATION_PENDING`; deduplicar pedidos de cambio y validar `previousStatus` | E-11 (asistencia), E-15 | Misma cifra en todas las pantallas | 2 |
| ES-9 Nombres y reglas de "regular" `[spec D-8]` | Renombrar cuatro conceptos, corregir `progress.regular`, vigencia opcional | E-11 | Etiquetas consistentes; constancias coherentes con la UI | 2 |
| ES-10 Reactivación y reinscripción `[spec D-7]` | Caso de uso `reactivate student`, historial en reinscripción | E-9 | Baja de alumno reversible | 3 |
| ES-11 Configuración de evaluación robusta | Rescate de DRAFT tardío, `sequenceNumber` válido, recordatorios por tramo en vez de días exactos | E-13 | La config no queda trabada | 3 |
| ES-12 Postulación con estado terminal | `CONVERTED/ENROLLED`, validar ventana al aprobar, acotar la consulta del job | E-14 | La lista del job no crece y no hay aprobaciones que mueren al día siguiente | 3 |
| ES-13 Cursos: autoridad de cupo `[spec D-6]` | Una única fuente de verdad; padre derivado; test de espera/curso | E-8 | Sin alumnos en espera de curso apareciendo en planillas | 3 |
| ES-14 Excepciones del Director acotadas `[spec D-10]` | `LATE_EXAM` por mesa y consumible | E-10 | Una excepción sirve una vez | 3 |
| ES-15 Máquinas de estado formales | Extender `StateTransitionTable` a inscripción de materia, registro de mesa, asistencia, postulación; borrar valores huérfanos o implementarlos | transversal | Tabla única de transiciones por agregado, tests que recorren todas | 3 |
| ES-16 Prospectos | Guarda `PROSPECTO` en draft/documentos, auditoría de cambio de DNI, requisitos de confirmación | E-16 | No se edita DNI/domicilio de un confirmado por la vía del prospecto | 3 |

Orden sugerido: ES-1, ES-2, ES-3 y ES-4 primero (datos académicos incorrectos), ES-5 cuando se resuelva D-2; ES-15 conviene hacerlo **después** de ES-1 a ES-4 para formalizar lo ya decidido, no antes.

## 9. Resumen corto

- Cuatro defectos de consistencia con impacto directo en datos académicos: registro a mesa sin cierre (E-1), recálculo de condición con borradores (E-2) y sin efecto en correcciones sobre estados terminales (E-3), y baja de carrera sin cascada a las cursadas (E-4); además el FINAL queda fuera de todo control (E-5).
- Sin máquinas de estado formales en lo académico: nueve valores de enum que nadie escribe (sección 1.10).
- Las reglas documentadas de asistencia, mesas del docente y un solo final están implementadas, con huecos en los bordes (no-show, final sin mesa).
- Diez decisiones del dueño (sección 7) destraban los paquetes ES-1 a ES-16.
