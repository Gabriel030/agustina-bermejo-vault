---
proyecto: agustina-bermejo-app
tipo: plan
estado: propuesto
fecha: 2026-10-30
fuente: origin/develop (lectura de código por imports y llamadas; NO se corrió ModularityTest)
---

# Ola 4 - enrollment.api (análisis y plan)

Patrón: ADR 0002. `enrollment` queda por debajo de attendance, evaluation, announcement, graduation y academicrecord, así que todo es "hacia abajo": especialistas concretos en `enrollment.api`. Billing está pausado: se diseña pero no se implementa.

## 0. Cifras medidas vs nominales

La línea base trae `COUNT enrollment N` (aristas de Modulith: una por método/constructor/campo que toca un tipo no expuesto), sin detalle. Medí por imports reales en origin/develop a nivel de clase y archivo.

| Consumidor | Nominal | Imports a tipos NO expuestos | Archivos | Comentario |
|---|---|---|---|---|
| evaluation | 67 | 13 | 4 | 10 repos/excepciones/servicio + 3 enums |
| graduation | 45 | 14 | 6 | ProgramEnrollmentService x6, repo x3, excepción x4, 1 enum |
| attendance | 42 | 13 | 6 | repos x8, excepción x3, 2 enums |
| announcement | 33 | 7 | 2 | repos x4 + 3 enums (EnrollmentStatus) |
| academicrecord | 5 | 2 | 1 | `SubjectSectionEnrollmentService.get` + excepción |
| billing (pausado) | 170 | 21 archivos con repo/servicio/excepción + 9 con enums | | |
| identity | 2 | 2 (entidades ProgramEnrollment/CourseEnrollment, ya `model`) | | ciclo identity<->enrollment, fuera de esta ola |

Total educativo: 49 imports en 17 archivos explican las 192 aristas nominales (cada import genera varias aristas: campo, constructor, cada método que lo usa, y los tipos de retorno). No pude confirmar entradas obsoletas ("stale") porque no corrí `ModularityTest` (carga de máquina 7.4 y límite de Maven); el primer paquete debe correrlo con `-Dmodulith.baseline.update=true` y reportar el delta real antes de migrar consumidores.

Hallazgo clave: las 4 entidades (`ProgramEnrollment`, `CourseEnrollment`, `SubjectSectionEnrollment`, `CourseSubjectSectionEnrollment`) y `FinalGradeType` ya son `model`. Lo que viola es: repositorios (14 imports), `SectionEnrollmentNotFoundException`/`ProgramEnrollmentNotFoundException`/`CannotWithdrawException` (11), servicios `ProgramEnrollmentService`/`SubjectSectionEnrollmentService` (9) y enums no expuestos `EnrollmentStatus`, `ProgramEnrollmentStatus`, `ExceptionType` (13). Además `enrollment.usecase` ya está como `@NamedInterface("api")` (enrollment/usecase/package-info.java): billing consume `OnlineOnlyEnrollmentLookup` y `EnrollmentLifecycleQuery`, lo cual contradice el ADR (casos de uso no se exponen).

## 1. Inventario por consumidor y tipo de uso

Rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

### evaluation (4 archivos)
- Repositorios: `GradeItemService.java:20-27` (findById x4, save x2), `ExamBoardRegistrationService.java:27-32` (findById x2), `DirectorApprovalRequestRepository.hasApproved` en `ExamBoardRegistrationService.java:87`.
- Excepciones: `SectionEnrollmentNotFoundException` en `GradeItemService.java:80,148`, `ExamBoardRegistrationService.java:85,152`; `CannotWithdrawException` en `ExamBoardRegistrationService.java:210`.
- Servicio: `SubjectSectionEnrollmentService.get` en `controller/MeExamBoardRegistrationController.java:73`.
- Enums: `EnrollmentStatus` (~25 usos de lógica en `GradeItemService.java:139-369`), `ExceptionType.LATE_EXAM` (`ExamBoardRegistrationService.java:88`).
- Escritura: `GradeItemService.java:130-138` y `:185-192` mutan status/finalScore/finalGradeType y hacen `save`.

### graduation (6 archivos)
- Servicio: `ProgramEnrollmentService`: `get` (`MeCertificateController.java:48`, `MeGraduationRequestController.java:37`), `calculateProgress(...).elegibleParaCompletar()` (`GraduationRequestAutoRequester.java:30`, `ApproveGraduationRequestService.java:58`, `RequestGraduationService.java:43`; devuelve el DTO `ProgramProgressResponse`), `hasActiveEnrollment`/`listApprovedSubjects` (`CertificateService.java:72,94`).
- Repositorio: `findById` (`CertificateService.java:165`, `RequestGraduationService.java:41`), `save` (`ApproveGraduationRequestService.java:68`).
- Excepción: `ProgramEnrollmentNotFoundException` x4 (`MeCertificateController.java:50`, `RequestGraduationService.java:42`).
- Enum: `ProgramEnrollmentStatus.ENROLLED` (`CertificateService.java:68`).

### attendance (6 archivos)
- Repos: `findById` en `AttendanceRiskCalculator.java:32,45`, `LoadProgramSectionAttendanceService.java:63`, `LoadCourseSectionAttendanceService.java:63`; `findBySubjectSectionIdAndStatusIn`/`findByCourseSubjectSectionIdAndStatusIn` en `AttendanceHistoryBuilder.java:58,80` y `SectionRosterBuilder.java:45,56`.
- Excepción: `SectionEnrollmentNotFoundException` x3 (mismas líneas de findById).
- Enum: `EnrollmentStatus.ENROLLED/IN_PROGRESS` (`AttendanceHistoryBuilder.java:30`, `SectionRosterBuilder.java:27`).

### announcement (2 archivos)
- Repos: `SectionMembership.java:46,52` y `audience/SectionSnapshotLoader.java:53,75` (misma consulta por sección + 5 estados).
- Enum: `EnrollmentStatus` x5 (`SectionMembership.java:19-23`).

### academicrecord (1 archivo)
- `controller/MeAcademicRecordController.java:100`: `subjectSectionEnrollmentService.get` + `SectionEnrollmentNotFoundException` (`:102`) para validar dueño.

### billing (solo diseño)
Repos: `programEnrollmentRepository` findById x10, findByStudentId x3, findAllById x2, save x2, findIdsByProgramIdAndStatusIn, findDistinctStudentIdsByStatusIn; `courseEnrollmentRepository` findById x6, findByStudentId x3, findAllById, findDistinctStudentIdsByStatusIn; `ProgramEnrollmentService.withdrawForNonpayment/hasOnlyFinalExamsLeft/calculateProgress`; `EnrollmentFeeExemptionRepository` x1; excepciones `ProgramEnrollmentNotFoundException` x8, `CourseEnrollmentNotFoundException` x7.

### Interfaces existentes en enrollment.api

| Interfaz | Implementa | Consumidores | Destino |
|---|---|---|---|
| BillingEnrollmentLookup | enrollment.service.RepositoryBillingEnrollmentLookup | 6 clases de billing | colapsar a clase concreta |
| EnrollmentNameLookup | RepositoryEnrollmentNameLookup | billing/discount/StudentDiscountLabelReader | colapsar |
| EnrollmentReminderTargetLookup | RepositoryEnrollmentReminderTargetLookup | billing/collections/CollectionReminderFactsLoader | colapsar |
| WithdrawalFactsLookup | RepositoryWithdrawalFactsLookup | billing/note/LeftOutInvoiceCancellationOnReceiptRejectionListener | colapsar |
| AdmissionApplicationExpiryPort | RepositoryAdmissionApplicationExpiryPort (enrollment) | billing/note (2 clases) | un solo implementador en enrollment y consumo desde billing: colapsar a concreta y quitar el sufijo Port (R7 exige que el implementador esté en otro módulo) |
| CourseEnrollmentApplicationCancellationPort | RepositoryCourseEnrollmentApplicationCancellationPort (enrollment) | billing/payment/RejectedCourseReceiptCancellation | ídem |
| EnrollmentWithdrawalBillingPort | billing.api.WithdrawalCorrectsLateFeesPort | enrollment (3 servicios) | puerto invertido legítimo: se queda como *Port |

Los colapsos son mecánicos pero tocan billing (pausado): hacerlos al reanudar billing, o en un PR puramente de renombre sin cambio de lógica.

## 2. Diseño de enrollment.api (especialistas concretos)

Todos `@Service` en `enrollment/api`, sin interfaz, métodos que solo mencionan `java.*`, records de la api y tipos `model` (R6). Las excepciones las lanza el especialista; el consumidor ya no las construye ni las importa.

1. `SectionEnrollmentFinder`
   - `SubjectSectionEnrollment findProgramEnrollment(Long id)` y `CourseSubjectSectionEnrollment findCourseEnrollment(Long id)`: lanzan `SectionEnrollmentNotFoundException` internamente.
   - `SubjectSectionEnrollment requireProgramEnrollmentOf(Long id, Long studentId)` / `requireCourseEnrollmentOf(...)`: reemplaza el patrón get + comparar student + lanzar (`MeAcademicRecordController.java:100-102`, `MeExamBoardRegistrationController.java:73`).
   - `List<SubjectSectionEnrollment> findActiveInProgramSection(Long sectionId)` (ENROLLED, IN_PROGRESS) y `findMembersOfProgramSection(Long sectionId)` (los 5 estados de `SectionMembership.ENROLLED_STATUSES`); ídem `...CourseSection`. El conjunto de estados pasa a vivir en enrollment.
   - Elimina: repos y excepción en attendance (11 imports) y announcement (4), evaluation (5), academicrecord (2).
2. `SectionEnrollmentOutcomeRecorder` (nombre de agente: registra el resultado académico)
   - `void recordProgramOutcome(Long enrollmentId, EnrollmentStatus status, BigDecimal finalScore, FinalGradeType type, boolean clearFinal)` y `recordCourseOutcome(...)`: encapsulan los `setStatus/setFinalScore/setFinalGradeType + save` de `GradeItemService.java:130-138,185-192`. Usa `Money`/`BigDecimal` según el tipo real de `finalScore` (confirmar al implementar).
3. `LateExamApprovalChecker`
   - `boolean hasApprovedLateExam(Long programEnrollmentId, Long subjectId)`: envuelve `DirectorApprovalRequestRepository.hasApproved(..., ExceptionType.LATE_EXAM)`; `ExceptionType` no sale de enrollment (evaluation `ExamBoardRegistrationService.java:87`).
4. `ProgramEnrollmentFinder`
   - `ProgramEnrollment find(Long id)` (lanza `ProgramEnrollmentNotFoundException`), `requireOwnedBy(Long id, Long studentId)`, `List<ProgramEnrollment> findByStudent(Long studentId)`, `List<ProgramEnrollment> findAllById(...)`. Cubre graduation (5 usos) y los 14 findById de billing.
5. `ProgramProgressReader`
   - `boolean isEligibleToComplete(Long programEnrollmentId)` (graduation x3), `boolean hasActiveEnrollment(Long)`, `List<ProgramSubjectView> listApprovedSubjects(Long)` (tipo ya de academicstructure.api), `boolean hasOnlyFinalExamsLeft(Long)` (billing). No se expone `ProgramProgressResponse` (es DTO interno; R6).
6. `ProgramEnrollmentGraduationRecorder` (ver pregunta 2): `void saveAfterGraduation(ProgramEnrollment)` o `markGraduated(Long id)`. Hoy `ApproveGraduationRequestService.java:68` guarda una entidad que `request.approve` mutó vía relación.
7. Solo billing (diseño, sin implementar): `CourseEnrollmentFinder` (find/findByStudent/findAllById, lanza `CourseEnrollmentNotFoundException`), `EnrolledStudentRoster` (`findStudentIdsWithProgramEnrollmentIn(statuses)`, `findProgramEnrollmentIdsOfProgram(programId, statuses)`), `EnrollmentFeeExemptionFinder`, `NonpaymentWithdrawal.withdrawForNonpayment(id)` (hoy `ProgramEnrollmentService`), más los 6 lookups colapsados. Al migrar billing también desaparece su dependencia de `enrollment.usecase`.

Enums: anotar solo `EnrollmentStatus` y `ProgramEnrollmentStatus` como `@NamedInterface("model")` (precedente: `FinalGradeType`, `entity/FinalGradeType.java`). Es lo que elimina las aristas por `getStatus()`/`setStatus()` que hoy tocan un tipo no expuesto desde entidades que sí lo son.

Qué NO se resuelve sin decisión o cambio de modelo:
- La lógica de transición de estado (`GradeItemService.java:259-369`, ~25 usos de `EnrollmentStatus`) es de evaluation y queda ahí; solo se mueve la persistencia. Moverla a enrollment sería otra ola.
- `GraduationRequest` tiene relación JPA a `ProgramEnrollment` (model): se mantiene; sale por `requireActive()` y `getStudent()` sobre la entidad.
- identity<->enrollment (identity importa `ProgramEnrollment`/`CourseEnrollment` por relación): ciclo estructural, necesita cambiar la relación por id.
- Los casos de uso de attendance y graduation (`LoadProgramSectionAttendanceService`, `RequestGraduationService`, `ApproveGraduationRequestService`) no pueden importar `model` ni la api de otro módulo: necesitan un especialista propio (`AttendanceEnrollmentAccess`, `GraduationEnrollmentAccess`) que envuelva a enrollment.api y devuelva ids/records propios. Esto suma ~1 clase por consumidor.

## 3. Plan de paquetes (≤60k tokens de trabajo cada uno)

| Paquete | Contenido | Ganancia (nominal) | Tokens | Depende de |
|---|---|---|---|---|
| E4-1 proveedor | corrida base de ModularityTest (medir stale), enums a `model`, especialistas 1-5 con tests, package-info | habilita el resto; ~0 por sí solo | ~45k | nada |
| E4-2 attendance + announcement | 8 archivos + 2 especialistas propios (`AttendanceEnrollmentAccess`, siguiendo el patrón de `AttendanceSectionAccess`) | -75 (42+33) | ~40k | E4-1 |
| E4-3 evaluation | `GradeItemService`, `ExamBoardRegistrationService`, `MeExamBoardRegistrationController` + especialistas 2 y 3 | -67 | ~45k | E4-1 |
| E4-4 graduation + academicrecord | 7 archivos + especialista 5/6 y `GraduationEnrollmentAccess` | -50 (45+5) | ~45k | E4-1 (+ decisión Q2) |
| E4-5 billing (PAUSADO) | colapsar 6 lookups, especialistas de billing, retirar `enrollment.usecase` de la api | -170 | ~80k, partir en 2 | billing reanudado |

Paralelismo: E4-2, E4-3 y E4-4 tocan carpetas distintas de consumidores (attendance/announcement, evaluation, graduation/academicrecord) y solo comparten lectura de enrollment.api: se pueden hacer EN PARALELO en worktrees separados una vez mergeado E4-1. Excepción: E4-3 y E4-2 no comparten archivos, pero `GradeItemService` (evaluation) llama a `AttendanceRiskCalculator` (attendance): no se tocan las mismas líneas. La línea base se regenera por PR (`modulith-baseline/<modulo>.txt`), cada uno edita su propio archivo, así que no hay conflicto de merge salvo `enrollment.txt`/`announcement.txt`, que se actualizan solo en E4-2.

## 4. Otros restos (no enrollment)

| Resto | Causa (medida) | Solución mínima | Ganancia |
|---|---|---|---|
| announcement -> evaluation (34) | `SectionSnapshotLoader` usa `GradeItem` x12, `EvaluationScheme` x12, `GradeItemRepository` x5, `GradeItemType` x5 | `evaluation.api.GradeItemSnapshotFinder` que devuelve records por sección (o, más barato, exponer `GradeItem`/`EvaluationScheme`/`GradeItemType` como `model`) | -34; además announcement -> attendance (7: `AttendanceRepository` x5, `AttendanceStatus` x2) con `attendance.api.AbsenceCountFinder`, -7 (~30k juntos) |
| academicrecord (40) | attendance 29 (4 casos de uso + `AttendanceResponse`, `Attendance`, `AttendanceNotFoundException`), evaluation 6 (`GradeItemService`, `GradeItemResponse`), enrollment 5. Es "módulo de composición" pero eso no exime del tipo no expuesto. | Hacer lo que el ADR pide: `MeAcademicRecordController` debe llamar solo a casos de uso propios de academicrecord; esos usan especialistas propios que llaman a `attendance.api`/`evaluation.api`/`enrollment.api`. Hay que crear especialistas de api en attendance (presentar/justificar ausencia, listar, riesgo) y en evaluation (notas por inscripción) | -40; ~50k, después de E4-4 y de crear esas apis |
| graduation (66 = billing 21 + enrollment 45) | enrollment: Ola 4; billing: `invoiceQueryService.hasDebt` y servicios de factura (`ApproveGraduationRequestService.java:62`) | enrollment en E4-4; billing se resuelve con la `api` de billing (V2-02), usando `OutstandingDebtPort`/`billing.api` | -45 ahora, -21 con billing |
| notification -> otros | solo identity: `PersonRepository` x12 (resuelve la Ola 3). Aparte, announcement -> notification (9) porque `AnnouncementPublishedEvent` implementa `DomainNotificationEvent`/`NotificationRecipient`/`PersonRecipient`, que viven en la raíz de `notification` (hacia arriba) | mover esos 3 tipos a `shared` (22 archivos de notification + 2 de announcement cambian imports) | -9, ~12k |
| evaluation -> attendance (14) y -> graduation (1) | `AttendanceRiskCalculator` x10 y `AttendanceRiskResponse` x4; `GradeItemService` llama a `GraduationRequestAutoRequester` (hacia arriba) | `attendance.api.AttendanceRiskReader`; para graduation, evento `SectionEnrollmentApprovedEvent` o `*Port` implementado por graduation | -15, ~25k |

## 5. Riesgos

- Transacciones: los finders devuelven entidades gestionadas y evaluation las muta; todo debe seguir en la misma transacción (R10: `@Transactional` va en el especialista, incluidos los de api). Los registradores (2, 6) necesitan `@Transactional` propio para no perder atomicidad con el `save`.
- Lazy loading: `announcement.SectionMembership` hace `e.getStudent()` sobre entidades devueltas; funciona hoy porque la sesión está abierta, no cambiar la propagación.
- Ciclos: ninguna dependencia nueva va hacia arriba; `enrollment -> attendance` (2) y `enrollment -> billing` (65) existentes no se tocan. Si E4-4 depende de billing para `hasDebt`, no mezclar.
- R2/R5: ningún especialista de api importa `usecase`; los casos de uso consumidores no importan nada de otro módulo, ni `model` (de ahí los especialistas propios).
- R6: ningún método público devuelve DTOs (`ProgramProgressResponse`) ni `SectionEnrollmentNotFoundException` en la firma.
- R7: al colapsar `AdmissionApplicationExpiryPort` y `CourseEnrollmentApplicationCancellationPort` se renombran sin `Port` (el implementador estaba en el mismo módulo).
- Baseline obsoleta: el delta real puede ser menor al nominal; medir primero (E4-1).
- Excepciones: el global handler mapea `SectionEnrollmentNotFoundException`; no mover la clase, solo lanzarla desde la api.

## 6. Preguntas para Gabriel

1. Enums: ¿expongo `EnrollmentStatus` y `ProgramEnrollmentStatus` como `model` (A), o creo un enum propio por consumidor / un record de estado en la api (B)? Recomiendo A (precedente `FinalGradeType`, cero migración).
2. Escritura desde otro módulo (`GradeItemService`, `ApproveGraduationRequestService`): ¿registradores de dominio en enrollment.api (A, `SectionEnrollmentOutcomeRecorder`, `markGraduated`), o se deja `save(entidad)` genérico en la api (B)? Recomiendo A.
3. `enrollment.usecase` está expuesto como `api` y lo usa billing: ¿lo retiro en esta ola (A) o lo dejo hasta reanudar billing (B)? Recomiendo B.
4. ¿Los restos (announcement->evaluation, notification events a shared, academicrecord) van como Ola 5 después de E4-2/3/4 (A) o intercalados en paralelo (B)? Recomiendo A, salvo mover los 3 tipos de notification a shared, que es independiente y barato.
