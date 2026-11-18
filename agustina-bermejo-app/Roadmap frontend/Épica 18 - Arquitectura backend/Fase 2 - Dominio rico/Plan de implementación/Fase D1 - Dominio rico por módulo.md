---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase D1 — Dominio rico por módulo

Parte de [[Plan de implementación - Dominio rico]]. **Siete paquetes en paralelo**, uno
por módulo. Cada agente lee este documento y trabaja solo su sección.

## Depende de

- [[Fase D0 - Convenciones de dominio]] mergeada.
- **Queda sin resolver al terminar:** nada de esta fase. D2 quita la línea base.

## Archivos propios

El módulo propio y su archivo de línea base de la regla de D0.

## Qué resuelve (funcional)

En cada módulo, **ninguna transición de estado se puede hacer desde fuera de la entidad**,
y las reglas que hoy están repetidas o escondidas en services grandes pasan a un único
lugar con nombre. Para el usuario no cambia nada, salvo las correcciones marcadas.

Criterios de aceptación comunes:

- Dado el archivo de línea base del módulo, entonces queda vacío.
- Dada cada transición, entonces hay un test unitario de la entidad: desde cada estado
  válido pasa, desde uno inválido lanza la excepción de dominio.
- Dados los tests de caracterización y Karate, entonces pasan sin cambios.

## Patrón de diseño usado

El de [[Fase D0 - Convenciones de dominio]], reutilizado tal cual: entity con
invariantes, `Decision` y tabla de transiciones en el enum. Los paquetes que extraen
lógica a un objeto con nombre usan además **Domain Service** o **Strategy**; se indica en
su sección.

## D1.identity

- `setStatus` a mover (4): `PersonFactory:35`, `ReactivateStaffService:44`,
  `WithdrawStaffService:39`, `WithdrawStudentService:27`.
- Métodos: `Person.withdraw()`, `Person.reactivate()`, `Student.withdraw()`. La baja de un
  alumno es irreversible (`DELETED`) y la del personal es reversible (`INACTIVE`): que el
  enum lo exprese.

## D1.academicstructure

- `setStatus` a mover (22), todos con `StatusType` ACTIVE/INACTIVE:
  - `ActivateTermService:25`, `DeactivateTermService:25`, `CreateTermService:29`;
  - `ApproveCycleService:69-70`, `CreateCycleSectionService:68,84`;
  - `CourseSectionService:70,109,116`, `CourseSubjectService:40,78,85`;
  - `DeactivateClassroomService:21`;
  - `ProgramService:100,107`, `ProgramSubjectService:107,161,168`;
  - `SubjectSectionService:74,115,122`.
- Métodos `activate()`/`deactivate()` en `Term`, `SubjectSection`, `CourseSubjectSection`,
  `Program`, `ProgramSubject`, `CourseSubject` y `Classroom`, con la regla de qué no se
  puede desactivar (por ejemplo, una comisión con inscriptos activos, si hoy existe esa
  regla en el service).
- `SectionEvaluationConfig.isEditable()` **no** es de este módulo (es de evaluation).

## D1.enrollment

- `setStatus` a mover (20):
  - `CourseEnrollmentService:104,169,178,213,229,245,256`;
  - `CourseSectionEnrollmentService:39,51`;
  - `CourseWaitlistExpiration:28`;
  - `ProgramEnrollmentService:119,132`;
  - `RequestProgramEnrollmentApplicationService:72`;
  - `SubjectSectionEnrollmentService:109,118,145,180,189,198,236`.
- **Cupo:** `calculateStatusByCapacity` y `calculateStatusByCourseCapacity` deciden entre
  inscripto y lista de espera. Pasa a un método de la entidad que recibe la vacante
  disponible (`enrollOrWaitlist(boolean seatAvailable)`), más
  `EnrollmentStatus.occupiesSeat()` para la regla de cupo ocupado, que hoy tiene 6
  variantes.
- **`ProgramEnrollmentStatus.isActive()`** (ENROLLED o PAUSED): hoy la lista está copiada
  en 5 lugares.
- **`ProgramEnrollment.complete()`** con validación: solo desde una matrícula activa (P6b;
  completa lo que dejó B8).
- **`DirectorApprovalRequest`:** `approve`/`reject` en la entidad, y se elimina
  `DirectorApprovalRequestDecisionRecorder`, que acepta cualquier estado destino (B19).

## D1.attendance

- `setStatus` a mover (12):
  - `ApproveAttendanceChangeRequestService:50`, `RejectAttendanceChangeRequestService:39`,
    `RequestAttendanceChangeService:57`;
  - `ApproveAttendanceJustificationService:45`, `JustifyAttendanceService:45`,
    `RejectAttendanceJustificationService:30`, `SubmitAttendanceProofService:30`;
  - `CancelCourseSectionClassSessionService:45`,
    `CancelProgramSectionClassSessionService:45`;
  - `ClassSessionUpserter:48,63,72`.
- Métodos:
  - `Attendance`: `submitProof`, `justify`, `approveJustification` y
    `rejectJustification`, con su `Decision`;
  - `AttendanceChangeRequest`: `approve` y `reject`. Hoy el rechazo guarda `approvedBy`,
    y se corrige a `Decision`;
  - `ClassSession`: `markHeld`, `schedule` y `cancel`.
- `AttendanceStatus.countsAsAbsence()`: confirmar que existe desde 18.5. Justificada no
  cuenta.
- **P4b:** la lógica que quedó en el controller de trayectoria del alumno
  (`MeAcademicRecordController`: validación de dueño y de tipo de archivo, guardado del
  comprobante, motivo por defecto) pasa a un use case de attendance. El controller queda
  como composición pura.

## D1.evaluation

- `setStatus` a mover (11):
  - `ApproveSectionEvaluationConfigService:62`, `RejectSectionEvaluationConfigService:42`,
    `SectionEvaluationConfigDraftInitializer:23`;
  - `ExamBoardRegistrationService:111,119,171,179,196`;
  - `ExamBoardService:101`;
  - `GradeItemService:118,163`.
- Métodos:
  - `SectionEvaluationConfig`: `saveDraft`, `submit`, `approve`, `reject` e `isEditable()`
    (hoy "editable = borrador o rechazada" está en 3 lugares);
  - `ExamBoardRegistration`: `register` y `withdraw`;
  - `ExamBoard`: `schedule` y `close`.
- **F7 — `GradingPolicy`:** el cálculo de la condición del alumno (regular, aprobado,
  promocionado, libre) sale de `GradeItemService` a un domain service
  `GradingPolicy`, que recibe el `EvaluationScheme` y las notas (`Grade`) y devuelve el
  resultado. Es **Strategy** por modo de cierre: con final o sin final. Incluye la regla
  de intentos de final (un solo intento por defecto desde #134) y la del final libre, si
  ya existe.
- **F8:** las 9 fechas sueltas de `SectionEvaluationConfig` pasan a un Value Object
  (`EvaluationCalendar`), si 18.5 no lo hizo.

## D1.billing

- `setStatus` a mover (8): `InvoiceFactory:65,100,148,164,180`,
  `PaymentReceiptPersister:45`, `RegisterPaymentService:61,97`.
- **F2 — invariantes de `Invoice`:** las precondiciones de cobro que hoy están en
  `RegisterPaymentService` (no cancelada ni condonada, monto mayor a cero, sin sobrepago)
  pasan a `Invoice.registerPayment`; `applyAdjustment` rechaza facturas pagadas;
  `isOpen()` reemplaza la regla de "factura abierta" copiada en 3 lugares.
- `Payment`: `confirm()` y `reject()`.
- **F10 — `CollectionsPolicy.evaluate(...)`:** la decisión de qué estado de cuenta le
  corresponde a una inscripción (al día, en mora, suspendida, dada de baja), que hoy está
  en `EnrollmentBillingComplianceRowProcessor`, pasa a la política. El row processor solo
  aplica el resultado a través de la API de enrollment.
- **F17 — `Invoice.ownerStudent()`:** reemplaza la resolución del alumno dueño de la
  factura, copiada en 5 lugares.

## D1.graduation

- `setStatus` a mover (3): `RejectGraduationRequestService:42`,
  `RequestGraduationService:51`, `VerifyGraduationRequestDebtService:47`.
  `GraduationRequest` ya tiene métodos (QA ronda 3): completar los que faltan y que
  todos usen `Decision`.

## Migración

Por defecto ninguna. Si un paquete unifica columnas de decisión (por ejemplo,
`approved_by` → `decided_by`), lo hace con migración propia y número asignado al mergear.
No es obligatorio en esta fase.

## Tests

- Unitarios de cada entidad: transiciones válidas e inválidas.
- `GradingPolicy` (D1.evaluation) y `CollectionsPolicy.evaluate` (D1.billing) con tablas
  de casos que reproducen los resultados actuales.
- Caracterización y Karate, sin cambios.

## Verificación

- [ ] `verify` en verde con la línea base del módulo vacía.
- [ ] El PR lista cada transición movida y cualquier camino ilegal encontrado. Si hubo
      uno, adjunta el OK de Gabriel para corregirlo.
