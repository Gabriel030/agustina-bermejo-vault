---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop (PR #4, #5, #7, #8 ya mergeados — Fases 2 y 3 completas)
---

# Spec — Procesos administrativos y financieros (Fase 4)

> **Reemplazada parcialmente.** Todo lo de `Invoice`/`Payment`/`PaymentStanding`
> (decisiones 1-4 y 17, RF-AL-09/RF-AL-10/RF-AD-08) fue eliminado del código y
> reemplazado por completo por [[Spec técnica - Facturación y cobranzas]] —
> confirmado con el dueño del producto que lo viejo no se usaba y no estaba
> bien diseñado. El resto de esta spec (constancias en PDF, egreso con
> aprobación del Director, excepciones del Director, override de `Term`) sigue
> vigente y sin cambios.

**Este documento es solo diseño — todavía no se implementó nada de lo que describe.** Está escrito para que lo pueda tomar y ejecutar un agente o desarrollador que **no participó de la conversación donde se decidió** — todas las decisiones de diseño están explicadas con su motivo, no solo enunciadas, y cada pieza técnica nombra el archivo/paquete exacto donde va. Mismo formato que `Spec - Inscripciones académicas.md`: funcional y técnico en un solo documento (no se separan en dos archivos).

## Estado de QA (backfill)

| Fecha | Karate | Bruno | Estado | PR |
|---|---|---|---|---|
| 2026-08-28 | ✅ completo | ✅ completo | ✅ Cubierto | [#18](https://github.com/Gabriel030/agustina-bermejo-app/pull/18), [#19](https://github.com/Gabriel030/agustina-bermejo-app/pull/19) |

**Deuda técnica relacionada** (ver [[Deuda técnica y gaps de QA]]): entrada 4
— aprobar una excepción del Director no destraba automáticamente la
validación correspondiente (deuda técnica ya conocida, referenciada
también desde [[Spec - Director, aprobaciones]]).

## Contexto

Cierra la Fase 4 del plan de fases (sección 8, recuperada del Google Doc de la spec funcional-roles-permisos-plan-fases): *"Apertura/cierre formal de ventanas de inscripción por Term. Entidad simplificada de pagos (Payment/Invoice) — reemplaza el flag suelto Student.defaulter. Emisión de constancias en PDF. Implementación completa del proceso de egreso (sección 6.a) con el paso de aprobación del Director. Pantallas de Administrativo (gestión de aranceles, conciliación de pagos) y del Director (dashboard de aprobaciones y reportes globales)."*

Las Fases 2 y 3 (Gestión de personas, Estructura académica, Inscripciones académicas, Evaluación y asistencia) ya están completas. Verificado contra el código real de `develop` (no asumido):

- **`Student.defaulter`** (`entity/Student.java:36-37`) es un `Boolean` suelto. Grep exhaustivo en `src/main/` y `src/test/` confirma **cero lecturas/escrituras en todo el proyecto** — código muerto desde que se creó la entidad, mismo patrón de deuda técnica que los 11 campos de `EvaluationScheme` que se resolvieron en la Fase 3. Esta spec lo elimina y lo reemplaza por un cálculo real de deuda.
- **`Payment`/`Invoice`** no existen en absoluto (ni entidad, ni migración, ni test) — terreno libre total.
- **`Term.enrollmentStart`/`enrollmentEnd`** (`entity/Term.java`) ya existen y ya se validan en `SubjectSectionEnrollmentService.validarVentanaDeInscripcion` (líneas 292-304, verificado leyendo el método completo): rechaza con `InvalidWindowConfigurationException` si las fechas están invertidas, y con `EnrollmentWindowClosedException` si `now()` cae fuera de rango. **El override manual de esta spec se agrega encima de esa validación existente — no se toca ni se duplica esa lógica.**
- **`Program.admissionStart`/`admissionEnd`** ya existen (usados por `ProgramEnrollmentService.matricular`) — esta spec no los toca; el pedido de "apertura/cierre formal de ventana" del plan de fases es específicamente sobre `Term` (inscripción a comisiones), no sobre `Program` (matriculación a carrera).
- **`ProgramEnrollmentStatus`** ya incluye `COMPLETED`, y `ProgramEnrollment.completionDate` ya existe como columna — no hace falta migración para el egreso en sí, solo el flujo que los llegue a setear (hoy nada lo hace).
- **`ProgramEnrollmentService.calcularProgreso`** (`service/ProgramEnrollmentService.java:125-155`) ya devuelve `ProgramProgressResponse.elegibleParaCompletar` (booleano: obligatorias pendientes vacías + créditos suficientes + grupos electivos cumplidos) — se reusa tal cual como precondición del trámite de egreso, sin tocar ese código ni duplicar su lógica.
- **RF-AD-03 (gestión de aranceles) ya está implementado.** `ProgramService.editar`/`CourseService.editar` (verificado leyendo `service/ProgramService.java:45-46` y `service/CourseService.java:58-59`) ya permiten actualizar `Program.price`/`Course.price` vía `UpdateProgramRequest`/`UpdateCourseRequest`. **Esta spec no agrega nada para RF-AD-03** — queda fuera de alcance porque no hay nada que hacer.
- **`StudentDocument`** (`entity/StudentDocument.java`) guarda `filePath` de archivos que **sube el Alumno** (DNI, analítico secundario, onboarding) — no se reusa para constancias: son conceptualmente distintas (acá el PDF lo **genera el sistema** a partir de datos que ya existen, no hay ningún archivo que subir ni un dueño humano del archivo).
- No hay ninguna librería de generación de PDF en `pom.xml` (`grep` sin resultados para `itext`/`pdfbox`/`openpdf`) — se agrega una dependencia nueva.
- Última migración: `V20__rename_subject_section_tables.sql`. Esta spec agrega `V21`.

## Decisiones tomadas

Resueltas con el dueño del producto, más varias decisiones de diseño de sentido común (documentadas igual, con su motivo, para que no queden implícitas) donde no había ambigüedad real que valiera la pena preguntar.

1. **El registro de pagos es interno (facturación manual), sin integración con ninguna pasarela de pago real.** Resuelto explícitamente con el dueño: "no lo tengo definido, podemos iterarlo más tarde" — se elige la opción de menor superficie: el Administrativo carga facturas y registra pagos a mano (transferencia, efectivo), sin cobro online ni webhooks. El modelo (`Invoice`/`Payment` separados, ver decisión 2) queda como base sobre la que se podría enchufar una pasarela después (agregando, por ejemplo, un campo `gatewayReference` a `Payment`) sin tener que rediseñar las tablas.
2. **`Invoice` y `Payment` son entidades separadas: la factura declara cuánto se debe, el pago declara cuánto efectivamente se saldó — nunca se mezclan en un solo campo.** Mismo criterio que ya se aplicó en Evaluación y asistencia (decisión 9 de esa spec: la nota final vive solo en `GradeItem`, nunca duplicada en `ExamBoardRegistration`). Si se necesitara guardar "cuánto se debe" y "cuánto se pagó" en el mismo lugar, cualquier corrección de un pago mal cargado requeriría tocar dos verdades a la vez.
3. **El estado de deuda de un alumno (RF-AL-09, RF-AD-08) es siempre calculado on-demand a partir de sus `Invoice`, nunca un campo persistido.** Reemplaza literalmente el rol que hoy cumple `Student.defaulter`. Mismo patrón que "libre por inasistencias" en Evaluación y asistencia: un valor derivado, no una verdad separada que se pueda desincronizar (una factura recién pagada tiene que reflejarse inmediatamente, sin job ni sincronización posterior).
4. **`Invoice.status` se recalcula automáticamente al registrar un pago, en la misma transacción — nunca lo decide el Administrativo a mano tocando el status.** Mismo criterio que `GradeItemService.recalcularEstadoCursada` de Evaluación y asistencia: `PENDING` → `PARTIALLY_PAID` (si el saldo después del pago es mayor a cero) → `PAID` (si el saldo llega a cero). Un pago que supera el saldo pendiente se rechaza (`PaymentExceedsInvoiceBalanceException`) en vez de aceptarlo y dejar un saldo negativo sin sentido.
5. **La ventana de inscripción de un `Term` sigue validándose por fecha exactamente como hoy, pero se agrega un override manual que tiene prioridad mientras esté activo.** Se modela con un campo nuevo `Term.enrollmentOverride` — enum nullable `TermEnrollmentOverride { OPEN, CLOSED }`. `null` (default, sin cambios de comportamiento) = se sigue validando por `enrollmentStart`/`enrollmentEnd` como hoy. `CLOSED` = se rechaza cualquier inscripción a una comisión de ese `Term` sin importar la fecha. `OPEN` = se permite la inscripción sin importar la fecha (incluso ya vencida). Se elige un enum de 2 valores + null en vez de un booleano porque un booleano no puede representar "sin override" de forma distinta a uno de los dos estados — hacen falta 3 estados reales.
6. **Las constancias (`REGULAR_STUDENT`, `APPROVED_SUBJECTS`, catálogo abierto a más tipos) NO se persisten como entidad.** Se generan 100% a partir de datos que ya existen (`ProgramEnrollment`, `SubjectSectionEnrollment.status`, `Person`) en el momento de la descarga — no hay ningún dato nuevo que declarar dueño, ni un archivo que guardar en disco: se devuelve el PDF directo en la respuesta HTTP (`byte[]`, `Content-Type: application/pdf`). Mismo espíritu que "libre por inasistencias" nunca persistido (Fase 3): si algo es 100% derivable de datos que ya existen, no se declara una entidad nueva solo para tener un historial que nadie pidió explícitamente (ver Preguntas abiertas 3 sobre esta decisión).
7. **Generación de PDF: se agrega la dependencia `org.apache.pdfbox:pdfbox`.** Apache License 2.0, sin restricciones de uso comercial ni versión "community" limitada — a diferencia de iText, que desde la v5 exige licencia comercial fuera de proyectos AGPL (y este proyecto no declara licencia AGPL). Es la opción de menor riesgo legal disponible.
8. **El egreso es un flujo con estados explícitos (`GraduationRequest`), no un cambio directo de `ProgramEnrollment.status`.** La sección 6.a del doc funcional define 3 pasos con actores distintos (Alumno solicita, Administrativo verifica deuda, Director aprueba) — un booleano o un cambio de estado directo no puede trackear en qué paso está el trámite ni quién decidió qué en cada uno.
9. **`GraduationRequest` referencia `ProgramEnrollment`, no `Student` directo.** Mismo criterio de scope-por-carrera que el resto del sistema desde Inscripciones académicas: un alumno con dos `ProgramEnrollment` (dos carreras) tramita el egreso de cada una por separado — terminar una carrera no implica nada sobre la otra.
10. **Si la verificación de deuda encuentra facturas pendientes, el trámite de egreso NO se rechaza (no pasa a `REJECTED`) — queda en `REQUESTED` hasta que se vuelva a intentar.** Una deuda es una condición transitoria (se puede saldar en minutos); forzar un rechazo formal solo para volver a solicitar el trámite desde cero sería fricción sin ningún beneficio de negocio. `REJECTED` se reserva para una decisión humana explícita (el Administrativo o el Director deciden activamente no continuar), no para una condición que se puede resolver sin intervención.
    - **Confirmado por el usuario (2026-10-03, QA ronda 3, B-p6-15):** bloquea **cualquier** factura impaga (`PENDING`, `PARTIALLY_PAID` u `OVERDUE`), aunque todavía no haya vencido. El alumno no puede terminar el trámite hasta saldarla.
    - **Regla complementaria (misma fecha):** cuando el alumno ya cumplió todo el plan (obligatorias aprobadas, créditos requeridos y grupos electivos cumplidos, el mismo cálculo de "elegible para completar" que usa el egreso), **el sistema deja de generar cuotas nuevas** para esa `ProgramEnrollment`, aunque el egreso todavía no esté aprobado. Las facturas ya emitidas e impagas se mantienen y siguen bloqueando el egreso. Implementado en `InvoiceGenerationService.generateNextInstallmentForProgram`. Los planes de pago anticipado no cambian: emiten todas las cuotas al inicio, con esa misma fecha de vencimiento.
11. **Solo puede existir un `GraduationRequest` no rechazado por `ProgramEnrollment` a la vez.** Evita que el Alumno dispare múltiples trámites en paralelo para la misma carrera generando confusión sobre cuál es "el" trámite vigente. Se modela con un índice único parcial (`WHERE status <> 'REJECTED'`) — mismo patrón de índice único parcial ya usado para los XOR de Evaluación y asistencia, acá aplicado a un estado en vez de a una columna nullable.
12. **RF-DI-03 (excepciones del Director) se modela con una entidad genérica `DirectorApprovalRequest` con un catálogo abierto de tipos (`ExceptionType`), pero esta spec SOLO implementa el flujo de solicitud/aprobación/rechazo — no implementa el efecto de "destrabar" la validación que hoy rechaza cada caso** (`ExamBoardRegistrationWindowClosedException` en `ExamBoardRegistrationService`, `PrerequisiteNotMetException` en `SubjectSectionEnrollmentService`). Cablear una excepción aprobada para que el service correspondiente la chequee antes de rechazar es un cambio invasivo sobre código de dos specs ya implementadas y con tests en verde — se decide no acoplar dos features grandes sin diseño propio para el acople, y se documenta explícitamente como deuda técnica (ver esa sección) en vez de improvisar el cableado acá.
13. **`DirectorApprovalRequest` referencia `ProgramEnrollment` (no `Student`) y opcionalmente `Subject`.** Mismo scope-por-carrera. `subject` es nullable porque, aunque los dos tipos actuales (`LATE_EXAM`, `PREREQUISITE_WAIVER`) son sobre una materia puntual, el catálogo de tipos es abierto (decisión 12) y un tipo futuro podría no referenciar ninguna materia.
14. **Solo el Administrativo/Director pueden operar sobre facturación, egreso y excepciones — el Alumno es siempre autoservicio de solo lectura o de alta de su propio trámite** (`/me/...`, mismo mecanismo que el resto del sistema: resolver `Student`/`Person` desde el `sub` del JWT, nunca desde un id de la URL). El Preceptor comparte con Administrativo la apertura/cierre de ventana de `Term` (operación puramente académica, no financiera) pero no tiene acceso a facturación ni egreso — coherente con la matriz de permisos ya establecida en las specs anteriores (Preceptor es gestión operativa académica, Administrativo es secretaría/gestión financiera).
15. **Una constancia solo se emite si el alumno cumple la condición del tipo pedido — nunca se genera un PDF que certifique algo falso.** `REGULAR_STUDENT` valida que la `ProgramEnrollment` esté `ENROLLED` (ver Preguntas abiertas 1 sobre el criterio exacto); `APPROVED_SUBJECTS` no tiene condición de bloqueo (un listado vacío es una respuesta válida: "el alumno no tiene materias aprobadas todavía" es información legítima, no un error).
16. **`amount` de `Invoice`/`Payment` usa `BigDecimal`, no `Double`.** Es dinero: `Double` acumula error de redondeo binario en operaciones repetidas (sumar pagos parciales, comparar saldo contra cero) que puede dejar una factura "casi pagada" en `PARTIALLY_PAID` para siempre por un resto de `0.00000000001`. Mismo tipo que ya usan `Program.price`/`Course.price` en el código existente — consistencia con el resto del sistema, no una decisión aislada.
17. **Se agrega `PaymentStanding` — un enum calculado (`AL_DIA`/`MOROSO`/`SIN_INFORMACION`) que resume la condición de pago de un alumno, expuesto como servicio de consulta — pero esta spec NO lo cablea como validación bloqueante en ningún flujo de inscripción.** El dueño del producto pidió explícitamente dejar el sistema "escalable" para poder, más adelante, condicionar la inscripción a materias según la condición de pago — sin implementar ese bloqueo todavía (decisión explícita: "solo el servicio de consulta, sin tocar `inscribir()`"). Se calcula on-demand a partir de `Invoice` (mismo criterio que `calcularDeuda`, decisión 3): `MOROSO` si el alumno tiene al menos una factura `OVERDUE`; `SIN_INFORMACION` si no tiene ninguna factura cargada (no se le puede exigir una condición sobre algo que nunca se le facturó); `AL_DIA` en cualquier otro caso (incluye tener facturas `PENDING`/`PARTIALLY_PAID` no vencidas todavía). El enum queda abierto a agregar más estados el día que se refine la regla de negocio. Ver "Deuda técnica" para el punto de extensión exacto donde se conectaría el bloqueo real en `SubjectSectionEnrollmentService`/`CourseSectionEnrollmentService` cuando se decida activarlo.

## Alcance

- **RF-AL-09/RF-AD-08** — Facturación (`Invoice`) y registro de pagos (`Payment`), con estado de deuda calculado on-demand.
- **Consulta de condición de pago (`PaymentStanding`)** — capacidad de saber si un alumno está al día, moroso, o sin información de facturación, pensada como punto de extensión para una futura validación de inscripción (decisión 17). Sin bloqueo real todavía.
- **RF-AL-10** — Registro de pago contra una factura (sin pasarela, decisión 1).
- **RF-AL-12** — Emisión de constancias en PDF: alumno regular y materias aprobadas (catálogo abierto a más tipos).
- **RF-AL-15, RF-DI-05** — Flujo completo de egreso (`GraduationRequest`): solicitud, verificación de deuda, aprobación del Director, actualización de `ProgramEnrollment.status`/`completionDate`.
- **Apertura/cierre manual de ventana de inscripción de un `Term`** (`TermEnrollmentOverride`), sobre la validación por fecha ya existente.
- **RF-DI-03** — Solicitud/aprobación/rechazo de excepciones del Director (`DirectorApprovalRequest`) — sin el efecto de desbloqueo automático (decisión 12).

**Explícitamente fuera de esta spec:**

- **RF-AD-03 (gestión de aranceles)** — ya implementado (`ProgramService.editar`/`CourseService.editar`), no hay nada que agregar.
- Integración real con una pasarela de pago (cobro online, webhooks de confirmación, conciliación automática) — decisión 1.
- Notificaciones (recordatorio de vencimiento de factura, aviso de decisión del Director, aviso de aprobación de egreso) — mismo criterio que las cuatro specs anteriores: no hay infraestructura de notificaciones en el sistema todavía.
- El efecto real de un `DirectorApprovalRequest` aprobado sobre las validaciones existentes de otras specs (decisión 12) — documentado como deuda técnica.
- **El bloqueo real de inscripción según `PaymentStanding`** (decisión 17) — se implementa `InvoiceService.calcularEstadoDePago` y su endpoint de consulta, pero **ningún service de inscripción lo llama todavía**. El punto de extensión exacto para cuando se decida activarlo: en `SubjectSectionEnrollmentService.inscribir` (y su equivalente en `CourseSectionEnrollmentService` si existe una validación análoga), después de resolver el `Student` y antes de crear la fila de inscripción, agregar un chequeo `if (invoiceService.calcularEstadoDePago(student.getId()) == MOROSO) throw new StudentInDebtException(...)` — a esa altura del método ya se resolvió el `Student`, mismo lugar donde hoy se valida `validarStudentHabilitado` (`Student.onboardingStatus`/`Person.status`). No se agrega esa excepción ni ese chequeo en esta fase: es la nota de "dónde enchufarlo" para cuando el sistema de pagos se itere y el negocio confirme que `MOROSO` debe bloquear la inscripción.
- Descuentos, becas, planes de pago en cuotas con interés, recargos por mora automáticos.
- Dashboard de reportes del Director como pantalla — esta spec expone los datos (endpoints de listado/consulta), no diseña un dashboard; es una decisión de frontend fuera del alcance backend de esta spec.

## Diseño técnico

### 1. Estado actual relevante (verificado leyendo el código, no asumido)

- `Student.defaulter` (`Boolean`, `entity/Student.java:36-37`) sin ninguna lectura/escritura en todo el proyecto — se elimina.
- `Term.enrollmentStart`/`enrollmentEnd` ya existen y ya se validan en `SubjectSectionEnrollmentService.validarVentanaDeInscripcion` (líneas 292-304): fechas invertidas → `InvalidWindowConfigurationException`; fuera de rango → `EnrollmentWindowClosedException`. El override de esta spec se agrega como un chequeo previo a esa lógica, sin tocarla.
- `ProgramEnrollmentStatus` ya incluye `COMPLETED`; `ProgramEnrollment.completionDate` ya existe como columna (`entity/ProgramEnrollment.java`).
- `ProgramEnrollmentService.calcularProgreso` (líneas 125-155) ya devuelve `ProgramProgressResponse.elegibleParaCompletar` — se reusa sin cambios.
- `ProgramService.editar`/`CourseService.editar` ya permiten actualizar `price` — RF-AD-03 fuera de alcance (ver arriba).
- `Person` (no `Student`) es quien registra pagos y decide aprobaciones (`registeredBy`, `decidedBy`, `verifiedBy`, `requestedBy` en las entidades de esta spec) — mismo criterio que `PersonProfileService.resolveAuthenticatedPerson` y `Attendance.recordedBy`/`justifiedBy` de Evaluación y asistencia: quien actúa es una `Person` con rol, no necesariamente un `Student`.
- No hay ningún unique constraint que impida dos `Invoice` iguales para el mismo alumno — no hace falta: dos facturas del mismo concepto y monto son un caso real (dos cuotas distintas del mismo valor).

### 2. Entidades nuevas

**`entity/InvoiceStatus.java`**:
```java
public enum InvoiceStatus { PENDING, PARTIALLY_PAID, PAID, OVERDUE, CANCELLED }
```

**`entity/Invoice.java`** (tabla nueva `invoice`):
```java
@Entity
@Table(name = "invoice")
public class Invoice {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Version private Long version;

    @ManyToOne(fetch = FetchType.LAZY, optional = false) @JoinColumn(name = "student_id", nullable = false)
    private Student student;

    @Column(name = "concept", nullable = false) private String concept;
    @Column(name = "amount", nullable = false) private BigDecimal amount;
    @Column(name = "due_date", nullable = false) private LocalDate dueDate;
    @Column(name = "issued_at", nullable = false) private LocalDateTime issuedAt;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private InvoiceStatus status;

    @OneToMany(mappedBy = "invoice", fetch = FetchType.LAZY, cascade = CascadeType.ALL, orphanRemoval = true)
    private List<Payment> payments;
}
```

**`entity/PaymentMethod.java`**:
```java
public enum PaymentMethod { CASH, TRANSFER, CARD, OTHER }
```

**`entity/Payment.java`** (tabla nueva `payment`):
```java
@Entity
@Table(name = "payment")
public class Payment {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Version private Long version;

    @ManyToOne(fetch = FetchType.LAZY, optional = false) @JoinColumn(name = "invoice_id", nullable = false)
    private Invoice invoice;

    @Column(name = "amount", nullable = false) private BigDecimal amount;
    @Column(name = "paid_at", nullable = false) private LocalDateTime paidAt;
    @Enumerated(EnumType.STRING) @Column(name = "method", nullable = false) private PaymentMethod method;
    @ManyToOne(fetch = FetchType.LAZY, optional = false) @JoinColumn(name = "registered_by_id", nullable = false)
    private Person registeredBy;
    @Column(name = "notes", length = 500) private String notes;
}
```

**`entity/PaymentStanding.java`** (no persistido — solo el resultado calculado de un método de servicio, decisión 17):
```java
public enum PaymentStanding { AL_DIA, MOROSO, SIN_INFORMACION }
```

**`entity/TermEnrollmentOverride.java`**:
```java
public enum TermEnrollmentOverride { OPEN, CLOSED }
```

**`entity/GraduationRequestStatus.java`**:
```java
public enum GraduationRequestStatus { REQUESTED, ADMIN_VERIFIED, APPROVED, REJECTED }
```

**`entity/GraduationRequest.java`** (tabla nueva `graduation_request`):
```java
@Entity
@Table(name = "graduation_request")
public class GraduationRequest {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Version private Long version;

    @ManyToOne(fetch = FetchType.LAZY, optional = false) @JoinColumn(name = "program_enrollment_id", nullable = false)
    private ProgramEnrollment programEnrollment;

    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private GraduationRequestStatus status;
    @Column(name = "requested_at", nullable = false) private LocalDateTime requestedAt;

    @ManyToOne(fetch = FetchType.LAZY) @JoinColumn(name = "verified_by_id") private Person verifiedBy;
    @Column(name = "verified_at") private LocalDateTime verifiedAt;

    @ManyToOne(fetch = FetchType.LAZY) @JoinColumn(name = "decided_by_id") private Person decidedBy;
    @Column(name = "decided_at") private LocalDateTime decidedAt;
    @Column(name = "rejection_reason", length = 500) private String rejectionReason;
}
```

**`entity/ExceptionType.java`**:
```java
public enum ExceptionType { LATE_EXAM, PREREQUISITE_WAIVER }
```

**`entity/DirectorApprovalRequestStatus.java`**:
```java
public enum DirectorApprovalRequestStatus { REQUESTED, APPROVED, REJECTED }
```

**`entity/DirectorApprovalRequest.java`** (tabla nueva `director_approval_request`):
```java
@Entity
@Table(name = "director_approval_request")
public class DirectorApprovalRequest {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Version private Long version;

    @Enumerated(EnumType.STRING) @Column(name = "type", nullable = false) private ExceptionType type;

    @ManyToOne(fetch = FetchType.LAZY, optional = false) @JoinColumn(name = "program_enrollment_id", nullable = false)
    private ProgramEnrollment programEnrollment;
    @ManyToOne(fetch = FetchType.LAZY) @JoinColumn(name = "subject_id") private Subject subject;

    @Column(name = "justification", length = 1000, nullable = false) private String justification;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private DirectorApprovalRequestStatus status;

    @ManyToOne(fetch = FetchType.LAZY, optional = false) @JoinColumn(name = "requested_by_id", nullable = false)
    private Person requestedBy;
    @Column(name = "requested_at", nullable = false) private LocalDateTime requestedAt;

    @ManyToOne(fetch = FetchType.LAZY) @JoinColumn(name = "decided_by_id") private Person decidedBy;
    @Column(name = "decided_at") private LocalDateTime decidedAt;
    @Column(name = "decision_notes", length = 500) private String decisionNotes;
}
```

### 3. Entidades modificadas

**`entity/Term.java`**: se agrega
```java
@Enumerated(EnumType.STRING)
@Column(name = "enrollment_override")
private TermEnrollmentOverride enrollmentOverride; // null = sin override, se valida por fecha (default)
```

**`entity/Student.java`**: se elimina el campo `defaulter` (decisión 3 — código muerto, reemplazado por el cálculo de deuda vía `Invoice`).

### 4. Migraciones (`V21__billing_certificates_graduation.sql`)

```sql
alter table student drop column defaulter;

alter table term add column enrollment_override varchar(20);

create table invoice (
    id bigint generated by default as identity, version bigint not null default 0,
    student_id bigint not null,
    concept varchar(255) not null, amount numeric(12,2) not null,
    due_date date not null, issued_at timestamp(6) not null,
    status varchar(20) not null,
    primary key (id),
    constraint fk_invoice_student foreign key (student_id) references student
);

create table payment (
    id bigint generated by default as identity, version bigint not null default 0,
    invoice_id bigint not null,
    amount numeric(12,2) not null, paid_at timestamp(6) not null,
    method varchar(20) not null, registered_by_id bigint not null,
    notes varchar(500),
    primary key (id),
    constraint fk_payment_invoice foreign key (invoice_id) references invoice,
    constraint fk_payment_registered_by foreign key (registered_by_id) references person
);

create table graduation_request (
    id bigint generated by default as identity, version bigint not null default 0,
    program_enrollment_id bigint not null,
    status varchar(20) not null, requested_at timestamp(6) not null,
    verified_by_id bigint, verified_at timestamp(6),
    decided_by_id bigint, decided_at timestamp(6), rejection_reason varchar(500),
    primary key (id),
    constraint fk_graduation_request_program_enr foreign key (program_enrollment_id) references program_enrollment,
    constraint fk_graduation_request_verified_by foreign key (verified_by_id) references person,
    constraint fk_graduation_request_decided_by foreign key (decided_by_id) references person
);

-- Decisión 11: un solo trámite activo (no rechazado) por ProgramEnrollment a la vez.
create unique index uk_graduation_request_active on graduation_request (program_enrollment_id)
    where status <> 'REJECTED';

create table director_approval_request (
    id bigint generated by default as identity, version bigint not null default 0,
    type varchar(30) not null,
    program_enrollment_id bigint not null, subject_id bigint,
    justification varchar(1000) not null, status varchar(20) not null,
    requested_by_id bigint not null, requested_at timestamp(6) not null,
    decided_by_id bigint, decided_at timestamp(6), decision_notes varchar(500),
    primary key (id),
    constraint fk_dar_program_enr foreign key (program_enrollment_id) references program_enrollment,
    constraint fk_dar_subject foreign key (subject_id) references subject,
    constraint fk_dar_requested_by foreign key (requested_by_id) references person,
    constraint fk_dar_decided_by foreign key (decided_by_id) references person
);
```

### 5. Dependencia nueva (`pom.xml`)

```xml
<dependency>
    <groupId>org.apache.pdfbox</groupId>
    <artifactId>pdfbox</artifactId>
    <version>3.0.3</version>
</dependency>
```

### 6. Repositorios nuevos (`repository/`)

- **`InvoiceRepository`**: `findByStudentId(Long)`, `findByStudentIdAndStatusIn(Long, List<InvoiceStatus>)` (facturas pendientes para el cálculo de deuda, decisión 3).
- **`PaymentRepository`**: `findByInvoiceId(Long)` (para sumar pagos ya registrados y calcular saldo, decisión 4).
- **`GraduationRequestRepository`**: `findByProgramEnrollmentId(Long)`, `findByProgramEnrollmentIdAndStatusNot(Long, GraduationRequestStatus)` (resolver si ya hay un trámite activo antes del alta — red de seguridad adicional al índice único parcial, mismo patrón `try/saveAndFlush/catch DataIntegrityViolationException` que `ProgramSubjectService`/`ExamBoardRegistrationService`).
- **`DirectorApprovalRequestRepository`**: `findByProgramEnrollmentId(Long)`, `findByStatus(DirectorApprovalRequestStatus)` (listado de pendientes del Director).

### 7. Excepciones de dominio nuevas (`exception/`)

| Excepción | HTTP | Cuándo |
|---|---|---|
| `InvoiceNotFoundException` | 404 | id de factura inexistente |
| `PaymentExceedsInvoiceBalanceException` | 400 | el pago registrado supera el saldo pendiente de la factura (decisión 4) |
| `InvoiceAlreadyCancelledException` | 409 | se intenta pagar o cancelar una factura ya `CANCELLED` |
| `GraduationRequestNotFoundException` | 404 | id de trámite de egreso inexistente |
| `NotEligibleForGraduationException` | 400 | `elegibleParaCompletar == false`, no puede solicitar el trámite |
| `PendingDebtException` | 409 | hay facturas `PENDING`/`OVERDUE` al intentar verificar/aprobar el egreso (decisión 10 — no rechaza el trámite, solo bloquea el paso) |
| `GraduationRequestAlreadyActiveException` | 409 | ya existe un trámite no rechazado para esa `ProgramEnrollment` (decisión 11) |
| `InvalidGraduationRequestStateException` | 409 | se intenta verificar/aprobar/rechazar un trámite que no está en el estado esperado |
| `DirectorApprovalRequestNotFoundException` | 404 | id de solicitud de excepción inexistente |
| `InvalidDirectorApprovalRequestStateException` | 409 | se intenta decidir una solicitud que ya fue decidida |
| `TermEnrollmentOverrideClosedException` | 409 | la ventana de inscripción del `Term` está cerrada por override manual (decisión 5) |
| `CertificateNotEligibleException` | 400 | el alumno no cumple la condición para el tipo de constancia pedido (decisión 15) |

Todas agregadas a `GlobalExceptionHandler`, agrupadas por status (mismo patrón que las cuatro specs anteriores).

### 8. Servicios propuestos (`service/`)

- **`InvoiceService`**:
  - `crear(Long studentId, CreateInvoiceRequest)`: alta con `status = PENDING`, `issuedAt = now()`.
  - `listarPorAlumno(Long studentId)`.
  - `calcularDeuda(Long studentId)` (de solo lectura, decisión 3):
    ```
    función calcularDeuda(studentId):
        pendientes := invoiceRepository.findByStudentIdAndStatusIn(studentId, [PENDING, PARTIALLY_PAID, OVERDUE])
        montoAdeudado := suma, para cada factura en pendientes, de (factura.amount - suma de sus payments.amount)
        devolver { tieneDeuda: montoAdeudado > 0, montoAdeudado, facturasPendientes: pendientes }
    ```
  - `cancelar(Long invoiceId)`: valida que no esté `PAID` ni ya `CANCELLED` (409 si lo está), pasa a `CANCELLED`.
  - `calcularEstadoDePago(Long studentId)` (de solo lectura, decisión 17 — punto de extensión para una futura validación de inscripción, sin ningún caller todavía):
    ```
    función calcularEstadoDePago(studentId):
        todasLasFacturas := invoiceRepository.findByStudentId(studentId)
        si todasLasFacturas está vacío:
            devolver SIN_INFORMACION
        hayVencidaImpaga := existe alguna factura con status == OVERDUE
        si hayVencidaImpaga:
            devolver MOROSO
        si no:
            devolver AL_DIA
    ```
    Nota: `OVERDUE` hoy es un valor de `InvoiceStatus` que nadie setea automáticamente (ver Deuda técnica, "`OVERDUE` no se calcula proactivamente") — hasta que ese detalle se resuelva, este método reclasifica on-demand dentro de la misma consulta: cualquier factura `PENDING`/`PARTIALLY_PAID` con `dueDate` anterior a `now()` cuenta como vencida a los efectos de `calcularEstadoDePago`, sin necesidad de que un job la haya pasado a `OVERDUE` en la base.
- **`PaymentService`**:
  - `registrarPago(Long invoiceId, RegistrarPagoRequest)`:
    1. Valida que la factura no esté `CANCELLED` (`InvoiceAlreadyCancelledException`).
    2. Calcula `saldoActual := invoice.amount - suma(payments existentes)`.
    3. Si `request.amount() > saldoActual`: `PaymentExceedsInvoiceBalanceException`.
    4. Crea el `Payment` (`registeredBy` resuelto del JWT, mismo mecanismo que `PersonProfileService.resolveAuthenticatedPerson`).
    5. Recalcula: `nuevoSaldo := saldoActual - request.amount()`; si `nuevoSaldo == 0` → `invoice.status = PAID`; si no → `invoice.status = PARTIALLY_PAID`. Todo en la misma transacción (mismo criterio que `GradeItemService.recalcularEstadoCursada`: el recálculo lee el estado más reciente dentro de la misma transacción que graba el nuevo pago, para no perder un pago concurrente).
- **`CertificateService`** (sin persistencia — decisión 6):
  - `emitirConstanciaRegular(Long programEnrollmentId)`: valida `ProgramEnrollment.status == ENROLLED` (`CertificateNotEligibleException` si no — ver Preguntas abiertas 1 sobre el criterio exacto). Arma el PDF con PDFBox: datos de `Person`/`Student`, `Program`, fecha de emisión, leyenda de regularidad.
  - `emitirConstanciaMateriasAprobadas(Long programEnrollmentId)`: arma el PDF listando las `ProgramSubject` en estado `APPROVED` de esa `ProgramEnrollment` — reusa la misma consulta que `ProgramEnrollmentService.calcularProgreso` ya hace para `aprobadas`, sin duplicar el criterio de "qué cuenta como aprobada".
  - Ambos devuelven `byte[]`; el controller responde con `Content-Type: application/pdf` y `Content-Disposition: attachment; filename=...`.
- **`GraduationRequestService`**:
  - `solicitar(Long programEnrollmentId)`:
    1. Valida `programEnrollmentService.calcularProgreso(id).elegibleParaCompletar()` (`NotEligibleForGraduationException` si `false` — reusa `ProgramEnrollmentService.calcularProgreso` tal cual, sin tocarlo).
    2. Valida que no haya un trámite activo (`findByProgramEnrollmentIdAndStatusNot(id, REJECTED)`, más `try/saveAndFlush/catch DataIntegrityViolationException` como red de seguridad contra el índice único parcial de la migración).
    3. Crea con `status = REQUESTED`, `requestedAt = now()`.
  - `verificarDeuda(Long graduationRequestId)`: valida `status == REQUESTED` (`InvalidGraduationRequestStateException` si no). Llama a `invoiceService.calcularDeuda(studentId)` — si `tieneDeuda`, lanza `PendingDebtException` **sin cambiar el status del trámite** (decisión 10: sigue en `REQUESTED`). Si no hay deuda, pasa a `ADMIN_VERIFIED`, `verifiedBy`/`verifiedAt` seteados.
  - `aprobar(Long graduationRequestId)`: valida `status == ADMIN_VERIFIED` (409 si no), pasa a `APPROVED`, `decidedBy`/`decidedAt` seteados, y en la MISMA transacción actualiza `programEnrollment.status = COMPLETED` y `completionDate = now()`.
  - `rechazar(Long graduationRequestId, String motivo)`: válido desde `REQUESTED` o `ADMIN_VERIFIED` (409 si ya es `APPROVED`/`REJECTED`), pasa a `REJECTED` con `rejectionReason` — libera el índice único parcial para un futuro reintento (decisión 11, índice excluye `status = REJECTED`).
- **Servicio de `Term` existente** (agregar los métodos donde ya viva la lógica de `Term`, o crear `TermService` si no existe uno dedicado — verificar antes de implementar):
  - `abrirInscripcion(Long termId)`: `enrollmentOverride = OPEN`.
  - `cerrarInscripcion(Long termId)`: `enrollmentOverride = CLOSED`.
  - `quitarOverride(Long termId)`: `enrollmentOverride = null` (vuelve a regirse solo por fecha).
  - **Cambio necesario en `SubjectSectionEnrollmentService.validarVentanaDeInscripcion`** (y su equivalente si `CourseSectionEnrollmentService` duplica una validación análoga sobre `Term` — verificar al implementar): al principio del método, si `term.getEnrollmentOverride() == CLOSED` → `TermEnrollmentOverrideClosedException` inmediatamente, sin evaluar fechas; si `== OPEN` → retornar sin validar fechas; si `null` → seguir con la lógica actual, sin cambios.
- **`DirectorApprovalRequestService`**:
  - `solicitar(CreateDirectorApprovalRequestRequest)`: crea con `status = REQUESTED`, `requestedBy` resuelto del JWT.
  - `aprobar(Long id, String notas)` / `rechazar(Long id, String notas)`: válido solo desde `REQUESTED` (`InvalidDirectorApprovalRequestStateException` si no). **No dispara ningún efecto sobre otros services** (decisión 12) — el `APPROVED` queda registrado como una decisión, pero no destraba automáticamente ninguna inscripción/registro de examen.
  - `listarPendientes()`, `listarPorProgramEnrollment(Long)`.

### 9. DTOs propuestos (`dto/`)

```java
public record CreateInvoiceRequest(@NotBlank String concept, @NotNull BigDecimal amount, @NotNull LocalDate dueDate) {}
public record InvoiceResponse(Long id, Long studentId, String concept, BigDecimal amount, LocalDate dueDate, String status, BigDecimal saldoPendiente) {}
public record RegistrarPagoRequest(@NotNull BigDecimal amount, @NotNull PaymentMethod method, String notes) {}
public record PaymentResponse(Long id, Long invoiceId, BigDecimal amount, LocalDateTime paidAt, String method) {}
public record DebtSummaryResponse(boolean tieneDeuda, BigDecimal montoAdeudado, List<InvoiceResponse> facturasPendientes) {}
public record PaymentStandingResponse(String standing) {} // "AL_DIA" | "MOROSO" | "SIN_INFORMACION"

public record GraduationRequestResponse(
        Long id, Long programEnrollmentId, String status,
        LocalDateTime requestedAt, LocalDateTime decidedAt, String rejectionReason) {}
public record RejectGraduationRequestRequest(@NotBlank String motivo) {}

public record CreateDirectorApprovalRequestRequest(
        @NotNull ExceptionType type, @NotNull Long programEnrollmentId, Long subjectId, @NotBlank String justification) {}
public record DirectorApprovalRequestResponse(
        Long id, String type, Long programEnrollmentId, Long subjectId, String justification,
        String status, LocalDateTime requestedAt, LocalDateTime decidedAt, String decisionNotes) {}
public record DecideDirectorApprovalRequestRequest(String notas) {}
```

### 10. Endpoints y autorización

Según decisión 14: facturación/egreso/excepciones son Administrativo/Director; el Alumno es autoservicio bajo `/me/...`; el Preceptor solo tiene acceso a la ventana de `Term` (decisión académica, no financiera).

```
POST   /students/{id}/invoices                  CreateInvoiceRequest    -> 201  ADMINISTRATIVO
GET    /students/{id}/invoices                                          -> 200  ADMINISTRATIVO|DIRECTOR
POST   /invoices/{id}/payments                   RegistrarPagoRequest   -> 201  ADMINISTRATIVO
POST   /invoices/{id}/cancel                                            -> 204  ADMINISTRATIVO
GET    /me/invoices                                                     -> 200  autoservicio alumno (RF-AL-09)
GET    /me/invoices/debt-summary                                        -> 200  autoservicio alumno
GET    /students/{id}/payment-standing                                  -> 200  ADMINISTRATIVO|DIRECTOR (decisión 17, consulta — coherente con decisión 14: el Preceptor no tiene acceso a facturación)
GET    /me/payment-standing                                             -> 200  autoservicio alumno (decisión 17, consulta)

GET    /me/program-enrollments/{id}/certificates/regular                -> 200 (application/pdf) autoservicio alumno
GET    /me/program-enrollments/{id}/certificates/approved-subjects      -> 200 (application/pdf) autoservicio alumno

POST   /me/program-enrollments/{id}/graduation-request                 -> 201  autoservicio alumno (RF-AL-15)
POST   /graduation-requests/{id}/verify-debt                           -> 200  ADMINISTRATIVO
POST   /graduation-requests/{id}/approve                               -> 200  DIRECTOR
POST   /graduation-requests/{id}/reject      RejectGraduationRequestRequest -> 200  ADMINISTRATIVO|DIRECTOR
GET    /program-enrollments/{id}/graduation-requests                   -> 200  ADMINISTRATIVO|DIRECTOR

POST   /terms/{id}/enrollment/open                                     -> 204  PRECEPTOR|ADMINISTRATIVO
POST   /terms/{id}/enrollment/close                                    -> 204  PRECEPTOR|ADMINISTRATIVO
POST   /terms/{id}/enrollment/clear-override                           -> 204  PRECEPTOR|ADMINISTRATIVO

POST   /director-approval-requests            CreateDirectorApprovalRequestRequest -> 201  PRECEPTOR|ADMINISTRATIVO
GET    /director-approval-requests?status=REQUESTED                    -> 200  DIRECTOR
POST   /director-approval-requests/{id}/approve  DecideDirectorApprovalRequestRequest -> 200  DIRECTOR
POST   /director-approval-requests/{id}/reject   DecideDirectorApprovalRequestRequest -> 200  DIRECTOR
```

Nota sobre `/me/program-enrollments/{id}/...`: si el `programEnrollmentId` de la URL no pertenece al alumno autenticado, se devuelve 404 (no 403) — mismo criterio de no confirmar por otra vía que el id existe, ya usado desde la spec de Gestión de personas para `PUT /me` y reaplicado en Inscripciones académicas/Evaluación y asistencia.

## Preguntas abiertas (menores, no bloquean el arranque)

1. **¿Qué exactamente "cuenta como regular" para la constancia `REGULAR_STUDENT`?** ¿Alcanza con que la `ProgramEnrollment` esté `ENROLLED` (la condición general de la matriculación a la carrera), o hace falta además que tenga al menos una `SubjectSectionEnrollment` en `ENROLLED`/`IN_PROGRESS`/`REGULAR` vigente (esté cursando algo puntual ahora mismo)? Se diseña con el primer criterio (más simple, y es lo que típicamente pide un trámite externo: "está matriculado y no dado de baja"), a confirmar con el dueño antes de implementar.
2. **¿Hay más tipos de constancia además de "regular" y "materias aprobadas"?** El dueño mencionó "entre otras constancias" sin especificar cuáles — se diseña `CertificateType` (nombre del enum interno del método, no persistido) abierto a agregar valores nuevos sin rediseño, pero solo se implementan los dos tipos confirmados en esta fase.
3. **¿Hace falta guardar un historial de qué constancia se emitió y cuándo** (para auditoría, o para que el Administrativo vea qué pidió cada alumno)? Se decidió que no (decisión 6) porque no se pidió explícitamente, pero es un cambio chico de agregar después (una entidad `CertificateIssuance` con `type`/`issuedAt`/`requestedBy`) si hace falta.
4. **`GraduationRequest` rechazado: ¿el Alumno puede volver a solicitar el trámite sin ninguna restricción**, o hay un enfriamiento/límite de reintentos? Se asume que puede volver a solicitar libremente (el índice único parcial lo permite, ya que excluye `REJECTED`) — a confirmar si el criterio de negocio coincide.
5. **Catálogo de `ExceptionType` (RF-DI-03)**: solo se especifican `LATE_EXAM`/`PREREQUISITE_WAIVER`, los dos mencionados explícitamente en el doc funcional — cualquier tipo adicional queda para cuando se pida explícitamente.

## Deuda técnica

- **El efecto real de un `DirectorApprovalRequest` aprobado** (que destrabe la validación correspondiente en `ExamBoardRegistrationService`/`SubjectSectionEnrollmentService`) — decisión 12, documentado explícitamente para que no se pierda de vista. Implica: en `ExamBoardRegistrationService.inscribir`, antes de lanzar `ExamBoardRegistrationWindowClosedException`, chequear si existe un `DirectorApprovalRequest` `APPROVED` de tipo `LATE_EXAM` para esa `ProgramEnrollment`/`Subject`; análogo en `SubjectSectionEnrollmentService` para `PrerequisiteNotMetException` con `PREREQUISITE_WAIVER`.
- Notificaciones (factura emitida, egreso aprobado/rechazado, excepción decidida) — sin infraestructura todavía, mismo criterio que las cuatro specs anteriores.
- Sin integración de pasarela de pago real (decisión 1).
- `OVERDUE` no se calcula proactivamente por un job — una factura vencida sigue en `PENDING`/`PARTIALLY_PAID` hasta que algo la reclasifique. Se puede resolver calculando `OVERDUE` on-demand (comparando `dueDate` contra `now()` al listar) en vez de necesitar un job — detalle de implementación menor, no bloquea el diseño.
- Historial de constancias emitidas (Preguntas abiertas 3).

## Verificación (cuando se implemente)

Cada caso de uso con un test de integración real contra Postgres vía Testcontainers, mismo patrón que las cuatro specs anteriores (`AbstractIntegrationTest`).

- Registrar un pago parcial dos veces hasta completar el monto → `Invoice.status` pasa de `PENDING` a `PARTIALLY_PAID` y luego a `PAID`, sin que nadie lo setee a mano.
- Registrar un pago que supera el saldo pendiente → 400 (`PaymentExceedsInvoiceBalanceException`), sin crear el `Payment`.
- Cancelar una factura ya `PAID` → 409. Cancelar una `PENDING` → 204, pasa a `CANCELLED`.
- `calcularDeuda` de un alumno sin facturas → `tieneDeuda = false`, `montoAdeudado = 0`. Con una factura `PENDING` de $1000 y un pago parcial de $400 → `tieneDeuda = true`, `montoAdeudado = 600`.
- `calcularEstadoDePago` de un alumno sin ninguna factura → `SIN_INFORMACION`. Con una factura `PENDING` no vencida (`dueDate` futura) → `AL_DIA`. Con una factura vencida sin pagar (`dueDate` pasada, sin pago que la cubra) → `MOROSO`. Pagando esa factura vencida → vuelve a `AL_DIA` inmediatamente (sin job ni delay). Inscribirse a una comisión con `PaymentStanding = MOROSO` → **sigue funcionando sin cambios** (verifica explícitamente que la decisión 17 no tiene ningún efecto cruzado no diseñado sobre `SubjectSectionEnrollmentService`, igual que el test análogo de `DirectorApprovalRequest`).
- Solicitar egreso sin `elegibleParaCompletar` → 400 (`NotEligibleForGraduationException`). Solicitar dos veces sin que la primera se haya rechazado → 409 (`GraduationRequestAlreadyActiveException`), verificable también a nivel de índice único (un segundo insert directo fallaría).
- Verificar deuda con facturas pendientes → 409 (`PendingDebtException`), pero el trámite **sigue en `REQUESTED`** (no pasa a `REJECTED`) — verificable recargando el `GraduationRequest` después del 409.
- Aprobar el egreso (`status == ADMIN_VERIFIED`) → `GraduationRequest.status = APPROVED` Y `ProgramEnrollment.status = COMPLETED` con `completionDate` seteado, ambos en la misma transacción.
- Rechazar un trámite `REQUESTED` → pasa a `REJECTED`; solicitar de nuevo la misma `ProgramEnrollment` después → 201, nuevo `GraduationRequest` (no choca con el índice único parcial, que excluye `REJECTED`).
- Cerrar manualmente la ventana de un `Term` con `enrollmentEnd` todavía vigente → inscribirse a una comisión de ese `Term` da 409 (`TermEnrollmentOverrideClosedException`), no éxito, aunque la fecha diga que debería poder. Abrir manualmente un `Term` con `enrollmentEnd` ya vencido → la inscripción igual funciona. Quitar el override → vuelve a regirse por fecha exactamente como antes de esta spec.
- Emitir constancia de materias aprobadas de un alumno con 0 materias aprobadas → PDF válido con listado vacío, sin excepción (mismo criterio que "alumno con 0 clases" de Evaluación y asistencia: no hay falsos negativos por colección vacía).
- Emitir constancia regular de una `ProgramEnrollment` que no está `ENROLLED` (ej. `WITHDRAWN`) → 400 (`CertificateNotEligibleException`).
- Solicitar una excepción del Director (`DirectorApprovalRequest`), aprobarla → queda `APPROVED`, pero **una inscripción a mesa de examen fuera de la ventana de esa misma materia sigue rechazando con 409** (verifica explícitamente que la decisión 12 se respeta: no hay efecto cruzado no diseñado).
- Decidir (aprobar o rechazar) una solicitud del Director que ya fue decidida → 409 (`InvalidDirectorApprovalRequestStateException`).
- Suite completa del backend en verde tras eliminar `Student.defaulter` (confirmar que ningún test dependía del campo — el relevamiento ya confirmó que no; se re-verifica corriendo la suite).
- Todos los endpoints de facturación/egreso/excepciones sin el rol correspondiente → 403. Los de `/me/...` con cualquier rol autenticado → 200/201, pero solo devuelven/afectan lo propio del alumno del token (mismo criterio 404-no-403 que el resto del sistema para ids que no son del alumno autenticado).

