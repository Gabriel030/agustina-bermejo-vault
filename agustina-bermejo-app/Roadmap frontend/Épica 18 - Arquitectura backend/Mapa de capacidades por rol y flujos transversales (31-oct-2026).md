# Mapa de capacidades por rol y flujos transversales (31-oct)

Complementa [[Plan de documentación y manual de usuario (31-oct)]]. Análisis solo lectura sobre la rama `refactor/o5a-announcement-uses-evaluation-api` (31-oct-2026). Decisión de Gabriel: el manual espera al plan de cobertura de casos de uso; el mapeo empieza ya.

Convención: **[M]** = medido del código/archivo citado; **[I]** = inferido (a confirmar al escribir el manual).

## 0. Fuentes y hallazgos de base

| Fuente | Qué da | Marca |
|---|---|---|
| `backend/src/test/resources/security/authorization-matrix.csv` | **402 filas** `método,ruta,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,ownership`. Es la matriz que verifica `AuthorizationMatrixTest` (+ `…CompletenessTest`, `…OwnershipTest`). Es la fuente más confiable de "quién puede qué en el backend" | M |
| `@PreAuthorize` en controllers (`hasRole`/`hasAnyRole`) | Origen real de la matriz; la matriz es el contrato testeado | M |
| `frontend/src/routes/roleConfig.js` + snapshot `routes/__snapshots__/routeTable.test.jsx.snap` (79 rutas) | Pantallas por rol | M |
| `notification/NotificationTopic.java`, `NotificationType.java` (45 tipos), `*NotificationListener.java` (22 clases) | Notificaciones | M |
| `billing/authorization/domain/AuthorizationOperationCatalog.java` | 31 tipos de operación de facturación que pasan por solicitud de autorización, en 5 familias | M |

Hallazgos que condicionan el manual:

1. **Roles reales: ALUMNO, DOCENTE, PRECEPTOR, ADMINISTRATIVO, DIRECTOR.** `PLATFORM_ADMIN` **no existe** en el código (grep en `backend/src/main`: sin coincidencias de rol; la columna no está en la matriz). Tampoco existe flag de módulo billing: los únicos `@ConditionalOnProperty` son resubmission de eventos, springdoc y mail mock. Por eso la sección 7 clasifica por **dependencia funcional**, no por switch. [M]
2. La matriz cuenta rutas permitidas por rol: ALUMNO 101, DOCENTE 129, PRECEPTOR 181, ADMINISTRATIVO 328, DIRECTOR 271 (de 402; ninguna ruta anónima en la matriz, las públicas `/auth/*`, `verify-email` y `prospects` van aparte). Incluye `/auth` (9) y `/me` (67, mayormente comunes a todos). [M]
3. **Capacidades de backend sin pantalla en el frontend** (grep en `frontend/src` sin resultados): certificados (`/me/program-enrollments/{id}/certificates/*`), pago anual adelantado (`annual-upfront*`), cambio de comisión (`change-section`), inscripción a comisión (`course-section-enrollments`), lista de espera. El manual no debe documentarlas como pantallas; sí mencionarlas como "API disponible, sin UI" hasta que exista. [M]
4. Pantallas `Placeholder` hoy: alumno `mis-cursos`, `opciones`; docente `inicio`; preceptor `inicio`, `periodos`; administrativo `inicio`, `constancias`; director `inicio` (ya señalado en el plan; `ROLE_CONFIG` las lista y `AppRouter.jsx:26` las resuelve a `Placeholder`). [M]
5. `ROLE_CONFIG` de DOCENTE no lista `avisos` ni las rutas de comisión, pero `FEATURE_ROUTES` sí las define (`mis-comisiones/:sectionId/avisos/*`). El menú y las rutas reales son dos listas: documentar desde el snapshot, no desde `ROLE_CONFIG`. [M]

## 1. Matriz de capacidades por rol

Leyenda de columnas: A=Alumno, D=Docente, P=Preceptor, Ad=Administrativo, Di=Director. Cada fila = capacidad funcional, agrupada por endpoints de la matriz. "UI" indica si hay pantalla (snapshot).

### 1.1 Identidad y cuenta propia (todos los roles, alcance: lo propio) [M]
Login/refresh/logout, recuperar contraseña, verificar email, autoalta (`/auth/*`, `verify-email`); ver/editar mi perfil, cambiar contraseña, avatar, sesiones activas (cerrar una/todas) (`/me`, `/me/password`, `/me/avatar`, `/me/sessions`); notificaciones propias y marcarlas leídas, preferencias (`/me/notifications*`, `/me/notification-preferences`); documentos propios (`/me/documents`). UI: `/perfil`, campana de notificaciones en `TopHeader`. Las preferencias de notificación no tienen pantalla dedicada visible en el snapshot [I].

### 1.2 Estructura y oferta académica

| Capacidad | A | D | P | Ad | Di | UI | Marca |
|---|---|---|---|---|---|---|---|
| Consultar catálogo, carreras, cursos, materias, comisiones, aulas, períodos (GET) | si | si | si | si | si | `/catalogo`, oferta-académica | M |
| Alta/edición/activar/desactivar **carrera**, plan de materias, correlatividades, optativas, visibilidad en catálogo | - | - | - | si | - (solo lectura) | wizard `gestion-academica/carreras/*` (Ad) | M |
| Alta/edición/activar/desactivar **curso**, materias del curso, visibilidad | - | - | - | si | - | `gestion-academica/cursos/*` | M |
| **Materia** (alta, edición, enviar a aprobación) | - | - | - | si | - | `gestion-academica` | M |
| Aprobar/rechazar materia | - | - | - | - | si | `DirectorSubjectReview` | M |
| Activar/desactivar materia | - | - | - | si | si | - | M |
| Comisiones de carrera/curso/materia (crear, editar, activar/desactivar, asignar/quitar docentes) | - | - | si | si | - | `oferta-academica` (P) | M |
| Solicitar modificación de comisión de materia | - | - | si | si | - | - | M |
| Aprobar/rechazar modificación de comisión | - | - | - | - | si | `revisar-configuracion/:sectionId` | M |
| Ciclos de oferta (crear, comisiones, enviar) | - | - | si | si | - | `oferta-academica/nuevo-ciclo` (P) | M |
| Aprobar/rechazar ciclo de oferta | - | - | - | - | si | `aprobaciones` | M |
| Períodos lectivos (alta, edición, abrir/cerrar inscripción, anular override) | - | - | si | si | - | `periodos` es **Placeholder** (P) | M |
| Aulas (alta/baja) | - | - | si | si | - | - | M |
| Años lectivos y cohortes (financiero) | - | - | - | si (cohortes) | si | `financiero/anios-lectivos` (Di) | M/I |

### 1.3 Alumnos, legajos y personal

| Capacidad | A | D | P | Ad | Di | UI |
|---|---|---|---|---|---|---|
| Padrón y legajo de alumnos (consulta) | - | - | si | si | si | `alumnos`, `alumnos/:id` |
| Alta de alumno (prospecto: crear, editar, subir documentos, enviar verificación, confirmar) | autoalta (`POST /prospects` público a todos) | - | si | si | - | `alumnos/nuevo` (P, Ad); en Director ruta es `Navigate` |
| Baja de alumno (withdraw), reset de contraseña | - | - | reset si | baja y reset si | baja si | `LegajoAlumno` |
| Inscribir alumno a carrera/curso por secretaría (`/students/{}/program-enrollments`, `course-enrollments`) | - | - | si | si | - | I |
| Personal (alta, edición, baja, reactivar, reset de contraseña) | - | - | - | si | si | `personal` |
| Docentes: listado de instructores | - | - | si | si | si | - |
Marca: M (matriz) / UI M (snapshot).

### 1.4 Inscripciones y trayectoria

| Capacidad | A | D | P | Ad | Di |
|---|---|---|---|---|---|
| Postularse a carrera (`/me/program-enrollment-applications`) y subir documentos | si | - | - | - | - |
| Revisar/aprobar/rechazar postulaciones (`/program-enrollment-applications`) | - | - | si | si | - |
| Inscribirse a curso (`/me/course-enrollments`), a comisión de materia (`/me/section-enrollments`), cambiar de comisión, retirarse | si (retirarse y progreso con alcance propio; endpoints `/me/*` están abiertos a todos los roles pero solo operan sobre la persona logueada [I]) | - | - | - | - |
| Dar de baja inscripción (`/program-enrollments/{}/withdraw`, `/course-enrollments/{}/withdraw`, `section-enrollments/{}/withdraw`) | - | - | sección si | carrera/curso/sección si | carrera/curso si |
| Avanzar año de facturación (`advance-billing-year`) | - | - | si | si | - |
| Solicitudes de excepción ante dirección (`ExceptionType`: `LATE_EXAM`, `PREREQUISITE_WAIVER`) | - | - | si (crear) | si (crear) | decide |
| Ver mi progreso, comprobante regular/materias aprobadas | si (propio) | - | - | - | - (certificados: sin UI) |
UI: catálogo e inscripción (`/catalogo/*/inscribirme`), `mis-carreras`, `mis-solicitudes`. Sin UI: cambio de comisión, certificados.

### 1.5 Asistencia

| Capacidad | A | D | P | Ad | Di | UI |
|---|---|---|---|---|---|---|
| Tomar asistencia de una clase (comisión de curso/carrera propia) | - | si, solo comisiones propias (ownership `section-instructor`) | - | - | - | `tomar-asistencia` |
| Cancelar clase | - | si (propio) | - | - | - | - |
| Ver historial, ausentismo, roster, riesgo de asistencia | alumno: propia (`/me/section-enrollments/{}/attendance[/risk]`, ownership `section-enrollment`) | comisión propia | si | si | - | `AlumnoMateriaDetalle`, `DocenteComisionDetalle` |
| Justificar inasistencia | si (`/me/attendance/{}/justify`) | - | si | si | - | `SeccionAsistencia` |
| Aprobar/rechazar justificación | - | - | si | si | - | `solicitudes-de-asistencia` |
| Pedir corrección de asistencia ya cargada (change-request) | - | si | - | - | - | `DocenteTomarAsistencia` |
| Aprobar/rechazar corrección | - | - | si | si | - | `solicitudes-de-asistencia` |

### 1.6 Evaluación, notas y mesas

| Capacidad | A | D | P | Ad | Di | UI |
|---|---|---|---|---|---|---|
| Ver mis notas por inscripción | si (propia) | - | - | - | - | `TabNotas` [I contexto] |
| Cargar notas (grade-items) | - | si | - | - | - | I (el front tiene `TabNotas`) |
| Configuración de evaluación por comisión: editar borrador y enviar | - | si (`/me/section-evaluation-configs`) | - | - | - | `DocenteMisComisiones` |
| Ver / aprobar / rechazar configuración | - | - | - | ver | ver, aprobar, rechazar | `aprobaciones/configuracion-evaluacion`, `revisar-configuracion` |
| Esquemas de evaluación (crear/editar) | - | - | - | si | si | `esquemas-evaluacion` (Di) |
| Mesas de examen: ver | si (`/me/exam-boards`) | si | si | si | si | `mesas-de-examen` (P) |
| Crear mesa, tribunal, inscribir alumno, cerrar mesa, dar de baja inscripción | - | - | si | si | - | `PreceptorMesaExamen` |
| Inscribirme / darme de baja de una mesa | si (`/me/exam-board-registrations`) | - | - | - | - | **sin UI de alumno** [M: no hay pantalla de alumno que use `exam-board-registrations`] |
| Docente: ver mesas (solo sus mesas) | - | si (3 rutas) | - | - | - | - |

### 1.7 Egreso (graduación)

| Capacidad | A | D | P | Ad | Di | UI |
|---|---|---|---|---|---|---|
| Solicitar egreso (`POST /me/program-enrollments/{}/graduation-request`) | si | - | - | - | - | `useGraduation` |
| Listar / ver solicitudes de egreso | - | - | - | si | si | `aprobaciones/egresos` (Di) |
| Verificar deuda (`verify-debt`) | - | - | - | si | - | - |
| Aprobar | - | - | - | - | si | `DirectorEgresoDetalle` |
| Rechazar | - | - | - | si | si | idem |

### 1.8 Avisos
Docente crea/edita/elimina avisos de **su** comisión (`/course-sections/{}/announcements`, `/subject-sections/{}/announcements`, `/announcements/{}`; vista previa de audiencia y destinatarios): solo DOCENTE. Alumno ve sus avisos (`/me/announcements`). UI: `AvisoWizard`, `AvisoEditar` (docente), `AlumnoInicio` (alumno). [M]

### 1.9 Facturación y cobranzas (módulo opcional)

| Capacidad | A | D | P | Ad | Di | UI |
|---|---|---|---|---|---|---|
| Ver mis cuotas, detalle de precio, pagar online (MercadoPago), subir comprobante de transferencia, ver notas de crédito, saldo a favor, pagos, descuentos propios | si | - | - | - | - | `pagos/*` |
| Plan de pago (elegir) | si | - | - | si | - | - |
| Pago anual adelantado | si (propio) | - | - | si, si | si | sin UI |
| Reembolso: solicitar y ver | si (`/me/refund-requests`) | - | - | si (a nombre del alumno) | si | `alumnos/:id/reembolsos/nuevo` (Ad, Di) |
| Aprobar/rechazar comprobantes de transferencia | - | - | - | si | si | `facturacion` |
| Cargar comprobante / pago en efectivo en nombre del alumno | - | - | - | si | si | `cargar-comprobante` |
| Facturas ad hoc, nota de crédito, cancelación de factura | - | - | - | si (ad hoc solo Ad) | si | `nota-de-credito` |
| Contracargos y reversión | - | - | - | si | si | - |
| Revocar aprobación de pago | - | - | - | - | si | - |
| Reembolsos: completar/fallar | - | - | - | si | si | - |
| Descuentos: definiciones, descuentos a alumno, promociones, exención de matrícula | - | - | - | si | si (cerrar promoción y configurar plan de pago solo Di) | `descuentos/*` |
| Precios: versiones | - | - | - | si | si (cancelar versión solo Di) | - |
| Configuración de facturación (recargo por mora, recordatorios, plantillas anuales) | - | - | - | si | si (configurar plantilla y alta de mora más amplio en Di) | `recordatorios-de-pago` |
| Corridas nocturnas, emisión mensual (simulación, emisión manual, reintentos) | - | - | - | simula/consulta | ejecuta (`manual-issuances`, `billing-runs/executions` solo Di) | `corridas-de-facturacion`, `emision-mensual` |
| Tablero financiero y deudores | - | - | - | tablero | tablero + deudores | `financiero` |
| Configuración de pagos (medio, QR) | - | - | - | - | si | - |
| Solicitudes de autorización (bandeja) | ver/decidir las que le correspondan (ver §3) | - | - | si | si | `aprobaciones` (Ad), `aprobaciones/facturacion` (Di) |

> Nota: la matriz marca `authorization-requests` GET con ALUMNO/DOCENTE/PRECEPTOR en DENY para el listado y ALLOW=true para detalle/approve/reject/withdraw en las 5 columnas: el control real es por **ownership/rol requerido dentro del caso de uso** (la regla `requiredRole` de la solicitud), no por `@PreAuthorize` [I a confirmar leyendo el servicio].

## 2. Capacidades compartidas entre roles (mismo endpoint, distinto alcance) [M salvo indicado]

| Operación | Roles | Diferencia de alcance |
|---|---|---|
| Ver comisiones / mis comisiones | D (`/me/teaching-sections`), P, Ad, Di | Docente solo ve **las suyas** (ownership `section-instructor`); P/Ad ven todas |
| Asistencia de una comisión (historial, roster, ausentismo, sesión) | D, P, Ad | Docente exige ser instructor de esa comisión; P/Ad sin restricción |
| Mesas de examen (lectura) | A (`/me/exam-boards`), D, P, Ad, Di | Alumno: las propias; Docente: las suyas (3 de 7 rutas); P/Ad/Di: todas |
| Notas / progreso / asistencia / facturas del alumno | A (propio, ownership `program-enrollment` / `section-enrollment`), P/Ad/Di (cualquier alumno) | Mismo dato por rutas distintas (`/me/…` vs `/students/…`) |
| Justificar inasistencia | A (propia), P, Ad (en nombre del alumno) | A solo la suya |
| Retiro de inscripción a materia | A (propia), P, Ad | P y Ad pueden retirar a cualquier alumno |
| Inscripción a carrera | A (autoservicio por postulación), P/Ad (carga directa) | Autoservicio pasa por revisión; carga directa no |
| Baja de alumno | Ad, Di | P no puede |
| Reset de contraseña | Ad, Di (personal); P, Ad (alumnos) | - |
| Gestión de cuenta, notificaciones, sesiones | todos | siempre la propia |
| Solicitudes de autorización (decidir) | Ad, Di | Depende de `requiredRole` de la solicitud (ver §3.1) |
| Aprobar/rechazar rechazo de egreso | Ad, Di | Aprobar solo Di; verificar deuda solo Ad |
| Aprobaciones de facturación (comprobantes, notas, descuentos, precios) | Ad, Di | Di puede más (cancelar versión de precio, cerrar promoción, revocar pago, ejecutar corridas manuales) |
| Cargar aviso | solo D | - |

## 3. Flujos que requieren autorización/aprobación de otro rol

### 3.1 Autorizaciones de facturación (maker-checker) [M]
- Modelo: `AuthorizationRequest` (estados `PENDING, APPROVED, REJECTED, WITHDRAWN, EXPIRED`), abierta con `AuthorizationRequestOpener.openAuthorizationRequest(type, context, requiredRole, reason, expiresOn)`. `requiredRole`: `DIRECTOR` o el otro rol de facturación (`AuthorizationRole`).
- Quién inicia: ADMINISTRATIVO o DIRECTOR al ejecutar una operación del catálogo (`AuthorizationOperationCatalog`, 31 tipos, 5 familias: Reembolsos, Facturas y notas, Pagos y contracargos, Descuentos y precios, Configuración). Quién aprueba: el rol requerido; endpoints `approve`, `reject`, `withdraw` (retira el iniciador). Vence solo: `ExpireAuthorizationRequestsJob` (diario 00:15) -> `EXPIRED` + evento `AuthorizationRequestExpiredEvent`.
- Al aprobar: se ejecuta la operación diferida con el payload serializado. Al rechazar/retirar/vencer: no se ejecuta. Notificaciones: ver §4 (`AUTHORIZATION_REQUESTED`, `AUTHORIZATION_REQUEST_EXPIRED`, `*_APPROVED/REJECTED`, `CONFIGURATION_VERSION_CANCELLED`).
- UI: `AuthorizationInboxPage`/`AuthorizationRequestDetailPage` (`/administrativo/aprobaciones`, `/director/aprobaciones/facturacion`).

### 3.2 Solicitudes de excepción a Dirección (`DirectorApprovalRequest`) [M]
- Estados: `REQUESTED, APPROVED, REJECTED`. Tipos (`ExceptionType`): `LATE_EXAM` (examen fuera de término), `PREREQUISITE_WAIVER` (condonación de correlatividad).
- Inicia: PRECEPTOR o ADMINISTRATIVO (`POST /director-approval-requests`). Decide: DIRECTOR (`approve`/`reject`). Al aprobar/rechazar: evento -> notificación al **alumno y al solicitante** (`DirectorApprovalRequestRecipients`). UI Di: `aprobaciones/excepciones`.

### 3.3 Egreso [M]
`GraduationRequestStatus`: `REQUESTED -> ADMIN_VERIFIED -> APPROVED | REJECTED`. Inicia: ALUMNO (`POST /me/program-enrollments/{}/graduation-request`, requiere ser elegible) **o automáticamente** cuando una carga de nota deja al alumno elegible (`GraduationRequestAutoRequester.createIfEligible`, llamado desde `GradeItemService`). ADMINISTRATIVO verifica deuda (`verify-debt`; falla con `PendingDebtException` si hay deuda: depende de facturación). DIRECTOR aprueba (revalida requisitos y deuda; deja la inscripción completada) o rechaza (ADMINISTRATIVO o DIRECTOR, con motivo). Notifica al alumno (§4).

### 3.4 Configuración de evaluación por comisión [M]
`SectionEvaluationConfigStatus`: `DRAFT -> PENDING_APPROVAL -> APPROVED | REJECTED`. Inicia: DOCENTE (edita y `submit`). Decide: DIRECTOR. Notificaciones: propuesta -> tópico `DIRECTOR_APPROVALS`; aprobación/rechazo (con motivo) -> docente; recordatorio diario (`SectionEvaluationConfigReminderJob`, 08:00) según días al inicio de la inscripción. Supervisión: el ADMINISTRATIVO ve la lista.

### 3.5 Materias, ciclos de oferta, modificación de comisiones [M]
- Materia: `DRAFT -> PENDING_APPROVAL -> ACTIVE | REJECTED` (`INACTIVE`). Inicia ADMINISTRATIVO (`submit-for-approval`), decide DIRECTOR.
- Ciclo de oferta: `DRAFT -> PENDING_APPROVAL -> APPROVED | REJECTED | CLOSED`. Inicia PRECEPTOR/ADMINISTRATIVO (`submit`), decide DIRECTOR.
- Modificación de comisión de materia: solicita PRECEPTOR/ADMINISTRATIVO, decide DIRECTOR (`modification-request/approve|reject`).
- No hay listener de notificación para estos tres (ninguna clase en `notification/` los cubre): **no se notifica** al decisor ni al solicitante; el decisor lo ve en su pantalla. Gap [M].

### 3.6 Asistencia [M]
- Corrección de asistencia: DOCENTE crea change-request (`PENDING`) -> PRECEPTOR/ADMINISTRATIVO `approve`/`reject`. Al decidir se notifica al solicitante (docente) con estado previo y pedido. Al crear: sin notificación.
- Justificación: ALUMNO justifica (`/me/attendance/{}/justify`; el estado pasa a `JUSTIFICATION_PENDING`, que cuenta como ausencia) -> PRECEPTOR/ADMINISTRATIVO `approve-justification` (`JUSTIFIED`, cuenta como presencia) o `reject-justification`. Sin notificación al alumno ni a secretaría (no hay listener) [M].

### 3.7 Postulación a carrera (`ProgramEnrollmentApplication`) [M]
Estados `PENDING, APPROVED, REJECTED, EXPIRED`. Inicia ALUMNO. Decide PRECEPTOR/ADMINISTRATIVO. Al aprobar: evento `ProgramApplicationApprovedEvent` -> notificación al alumno; si hay matrícula de ingreso, la inscripción se completa al confirmarse el pago (`ProgramEnrollmentAdmissionPaymentListener`); si no se puede, `AdmissionEnrollmentStalledEvent` -> `PROGRAM_ENROLLMENT_STALLED` a secretaría (`ENROLLMENT_SECRETARIAT`). Vencimiento: `AdmissionApplicationExpiryJob` (00:20). Dependencia con billing en el cobro de ingreso [I].

### 3.8 Pagos por transferencia [M]
`BankTransferReceiptStatus`: `PENDING_REVIEW -> APPROVED | APPLIED_TO_DEBT | REJECTED`. Inicia ALUMNO (o ADMINISTRATIVO/DIRECTOR en su nombre). Decide ADMINISTRATIVO/DIRECTOR. Aprobado/rechazado -> notifica al pagador. Si el comprobante supera deuda: `PAYMENT_RECEIPT_APPLIED_TO_OLDER_DEBT`. Si pasa el plazo sin revisar: `OverdueReceiptReviewAlertJob` (09:00) -> `PAYMENT_RECEIPT_REVIEW_OVERDUE` a `DIRECTOR_APPROVALS`.

### 3.9 Otros con aprobación (facturación) [M]
Reembolso (solicitado por alumno o secretaría -> `ISSUE_REFUND` pasa por autorización; luego `completion`/`failure`), pago anual adelantado (`AWAITING_PAYMENT -> PAYMENT_UNDER_REVIEW -> CONFIRMED | DISCARDED`, sin UI), cambio de precio y de configuración (versiones con vigencia: `ActivateDuePriceVersionsJob`, `ActivateDueConfigurationVersionsJob`), descuentos/promociones.

## 4. Flujos que desencadenan notificaciones

**Mecanismo [M]**: un caso de uso publica un evento de módulo; un `@ApplicationModuleListener` (**asíncrono, post-commit, con registro de publicación persistente y reintento** cada 5 min por `EventPublicationResubmissionJob`) lo traduce en un `DomainNotificationEvent`; `NotificationDispatcher` (`@EventListener`, **sincrónico dentro del listener**) resuelve destinatarios (`PersonRecipient`, `RoleRecipient`, `NotificationTopic`) y llama a cada `NotificationChannel`. **Hoy el único canal de `NotificationChannel` es `InAppNotificationChannel`** (tabla `notification`; mensaje truncado a la longitud de columna). El email sale por **otro carril**: `notification/delivery` (`DeliveryChannel` IN_APP/EMAIL, categoría `COLLECTION_REMINDER`, despachado por `EmailDeliveryDispatchJob` L-V cada 10 min de 9 a 11, mail transaccional con provider `mock` por defecto) y `IdentityEmailDispatcher` (reset de contraseña y verificación de email, asíncrono vía `@ApplicationModuleListener`). Idempotencia con `ProcessedEffectGuard`.

**Tópicos (`NotificationTopic`)** [M]: `DIRECTOR_APPROVALS` -> rol DIRECTOR; `EVALUATION_CONFIG_SUPERVISION` -> DIRECTOR+ADMINISTRATIVO; `BILLING_CONFIGURATION_SUPERVISION` -> DIRECTOR+ADMINISTRATIVO; `DISCOUNT_SUPERVISION` -> DIRECTOR; `ENROLLMENT_SECRETARIAT` -> ADMINISTRATIVO+PRECEPTOR; `PAYMENT_REVERSAL_SUPERVISION` -> DIRECTOR+ADMINISTRATIVO; `BILLING_RUN_SUPERVISION` -> DIRECTOR+ADMINISTRATIVO. (7 tópicos).

45 `NotificationType`. Tabla evento -> destinatarios (canal in-app salvo marca "mail"; todas las filas: asíncronas vía listener + dispatcher sincrónico):

| Evento de negocio | Listener | Tipo(s) `NotificationType` | Destinatarios | Billing |
|---|---|---|---|---|
| Aviso publicado / modificado / eliminado | `AnnouncementEventsNotificationListener` | `ANNOUNCEMENT_PUBLISHED`, `ANNOUNCEMENT_UPDATED`; al eliminar borra no leídas | Alumnos de la comisión | no |
| Corrección de asistencia aprobada/rechazada | `AttendanceChangeRequestNotificationListener` | `ATTENDANCE_CHANGE_REQUEST_APPROVED/REJECTED` | Docente solicitante | no |
| Egreso aprobado/rechazado | `GraduationRequestNotificationListener` | `GRADUATION_REQUEST_APPROVED/REJECTED` | Alumno | rechazo/aprobación por deuda depende |
| Config. evaluación propuesta | `SectionEvaluationConfigNotificationListener` | `SECTION_EVAL_CONFIG_PROPOSED` | `DIRECTOR_APPROVALS` | no |
| Config. evaluación aprobada/rechazada/recordatorio | idem | `SECTION_EVAL_CONFIG_APPROVED/REJECTED/REMINDER` | Docente de la comisión | no |
| Excepción a Dirección aprobada/rechazada | `EnrollmentEventsNotificationListener` | `DIRECTOR_APPROVAL_REQUEST_APPROVED/REJECTED` | Alumno + solicitante | no |
| Lista de espera vencida | idem (job diario 08:00) | `COURSE_WAITLIST_EXPIRED` | Alumno | no |
| Exención de matrícula otorgada/revocada | idem | `ENROLLMENT_FEE_EXEMPTION_GRANTED/REVOKED` | Alumno | si |
| Postulación a carrera aprobada | `ProgramApplicationApprovedNotificationListener` | `PROGRAM_APPLICATION_APPROVED` | Alumno | no |
| Inscripción trabada tras pago de ingreso | idem | `PROGRAM_ENROLLMENT_STALLED` | `ENROLLMENT_SECRETARIAT` | si |
| Comprobante aprobado/rechazado | `BillingEventsNotificationListener` | `PAYMENT_RECEIPT_APPROVED/REJECTED` | Pagador | si |
| Suspensión levantada | idem | `SUSPENSION_LIFTED` | Alumno | si |
| Solicitud de autorización abierta | `BillingOperationNotificationListener` | `AUTHORIZATION_REQUESTED` | `DIRECTOR_APPROVALS` si requiere Director, si no `BILLING_CONFIGURATION_SUPERVISION` | si |
| Solicitud vencida | idem | `AUTHORIZATION_REQUEST_EXPIRED` | `BILLING_CONFIGURATION_SUPERVISION` | si |
| Alta de recargo por mora; cambio de config/precio decidido; versión cancelada | idem | `LATE_PAYMENT_SETTINGS_CREATED`, `CONFIGURATION_CHANGE_APPROVED/REJECTED`, `PRICE_CHANGE_APPROVED/REJECTED`, `CONFIGURATION_VERSION_CANCELLED` | `BILLING_CONFIGURATION_SUPERVISION` | si |
| Cupo de descuento agotado | idem | `DISCOUNT_QUOTA_EXHAUSTED` | `DISCOUNT_SUPERVISION` | si |
| Pago quedó como saldo a favor | `PaymentLeftAsAccountCreditNotificationListener` | `PAYMENT_LEFT_AS_ACCOUNT_CREDIT` | Alumno + `ENROLLMENT_SECRETARIAT` | si |
| Pago online con pasarela apagada | `GatewayPaymentArrivedWithGatewayDisabledNotificationListener` | `GATEWAY_PAYMENT_WITH_GATEWAY_OFF` | `ENROLLMENT_SECRETARIAT` | si |
| Comprobante aplicado a deuda anterior | `PaymentReceiptAppliedToOlderDebtNotificationListener` | `PAYMENT_RECEIPT_APPLIED_TO_OLDER_DEBT` | Alumno | si |
| Contracargo | `PaymentChargedBackNotificationListener` | `PAYMENT_CHARGED_BACK` | `PAYMENT_REVERSAL_SUPERVISION` | si |
| Nota de crédito emitida | `CreditNoteNotificationListener` | `CREDIT_NOTE_ISSUED` | Alumno + solicitante | si |
| Recargo por mora emitido / corrección | `LateFeeNotificationListener`, `LateFeeCorrectionNotificationListener` | `LATE_FEE_ISSUED`, `LATE_FEE_ISSUED_AFTER_FISCAL_WINDOW`, `LATE_FEE_CORRECTION_AFTER_FISCAL_WINDOW` | Alumno / secretaría | si |
| Recordatorio de cobranza planificado | `CollectionReminderNotificationListener` | `COLLECTION_REMINDER` | Alumno; **canal: in-app + mail (carril delivery, simulado por defecto)** | si |
| Resumen post-baja | `PostWithdrawalSummaryNotificationListener` | `COLLECTION_REMINDER` | Alumno (in-app + mail) | si |
| Lista de morosos actualizada | `OverdueContactListNotificationListener` | `OVERDUE_CONTACT_LIST_UPDATED` | `ENROLLMENT_SECRETARIAT` | si |
| Comprobante sin revisar vencido | `PaymentReceiptReviewOverdueNotificationListener` | `PAYMENT_RECEIPT_REVIEW_OVERDUE` | `DIRECTOR_APPROVALS` | si |
| Cuenta inconsistente | `InconsistentAccountNotificationListener` | `INCONSISTENT_ACCOUNT_DETECTED` | `BILLING_RUN_SUPERVISION` | si |
| Corrida nocturna falló / omitida / con errores | `NightlyBillingRunAlertNotificationListener` | `NIGHTLY_RUN_FAILED/MISSED/COMPLETED_WITH_ERRORS` | `BILLING_RUN_SUPERVISION` | si |
| Emisión mensual omitida / reintentos agotados | `MonthlyInvoiceRunAlertNotificationListener` | `MONTHLY_INVOICE_RUN_MISSED`, `MONTHLY_INVOICE_ITEM_RETRIES_EXHAUSTED` | `BILLING_RUN_SUPERVISION` | si |
| Reset de contraseña / verificación de email | `IdentityEmailDispatcher` | (mail, sin `NotificationType`) | Persona | no |

Hechos que **no notifican** (confirmado por ausencia de listener) [M]: alumno solicita egreso, alumno justifica inasistencia, docente pide corrección de asistencia, alta de postulación, inscripción a mesa, envío de materia/ciclo/modificación de comisión a Dirección, comprobante de transferencia cargado por el alumno (el revisor lo ve en la bandeja). Candidato para el plan de cobertura.

## 5. Journeys de ejemplo (punta a punta)

**J1. Postulación a una carrera con matrícula de ingreso** (Alumno, Preceptor/Administrativo, secretaría)
1. Alumno se registra (`/registrarse`, `POST /prospects`) y verifica email (`/verificar-email`; mail por `IdentityEmailDispatcher`).
2. Alumno navega `/catalogo/carreras/:id` -> `inscribirme` -> `POST /me/program-enrollment-applications` (+ documentos). Estado `PENDING`. Autorización: ninguna. Notificación: ninguna.
3. Preceptor/Administrativo revisa `GET /program-enrollment-applications` -> `approve` o `reject`. Pantalla: `AdministrativoSolicitudesAsistencia` no; la revisión no tiene pantalla identificada en el snapshot [I; verificar]. 
4. Aprobada: notificación in-app al alumno (`PROGRAM_APPLICATION_APPROVED`). Se genera cargo de ingreso (billing).
5. Alumno paga (online `pagos/:invoiceId/online` o transferencia). Al confirmarse el pago, `ProgramEnrollmentAdmissionPaymentListener` crea la inscripción. Si falla: `PROGRAM_ENROLLMENT_STALLED` a secretaría. Si vence: `AdmissionApplicationExpiryJob` -> `EXPIRED`.

**J2. Inscripción a un curso con lista de espera y pago** (Alumno; sistema; secretaría)
1. Alumno `/catalogo/cursos/:id/inscribirme` -> `POST /me/course-enrollments`. Estados `ENROLLED` / `WAITLISTED`.
2. Si hay lista de espera y se vence: `CourseEnrollmentWaitlistExpiryJob` (08:00) -> `WAITLIST_EXPIRED` -> `COURSE_WAITLIST_EXPIRED` al alumno.
3. Cobro: `pagos/curso/:enrollmentId` -> pagar online / transferencia. Transferencia: ver J7 pasos de revisión.
4. Excepciones: Administrativo puede cargar pago en efectivo (`/students/{}/cash-payments`).

**J3. Asistencia: carga, justificación y corrección** (Docente, Alumno, Preceptor/Administrativo)
1. Docente `tomar-asistencia` -> `POST /course-sections/{}/attendance` (o `/program-sections/{}/attendance`). Autorización: ser instructor de esa comisión. Estados `PRESENT/ABSENT/LATE`.
2. Alumno ve su asistencia y riesgo (`/me/section-enrollments/{}/attendance[/risk]`), justifica una ausencia `POST /me/attendance/{}/justify` -> `JUSTIFICATION_PENDING`. Sin notificación.
3. Preceptor/Administrativo en `solicitudes-de-asistencia`: `approve-justification` (-> `JUSTIFIED`) o `reject-justification`.
4. Si el docente se equivocó: `POST /attendance/{}/change-requests` (`PENDING`); Preceptor/Administrativo `approve`/`reject`; docente recibe `ATTENDANCE_CHANGE_REQUEST_APPROVED/REJECTED`.

**J4. Configuración de evaluación de una comisión** (Docente, Director, Administrativo)
1. Docente `mis-comisiones` -> edita borrador `PUT /me/section-evaluation-configs/{sectionId}` (`DRAFT`).
2. `POST .../submit` -> `PENDING_APPROVAL`; `SECTION_EVAL_CONFIG_PROPOSED` a Dirección.
3. Un día antes del inicio de inscripción (job 08:00) el docente recibe `SECTION_EVAL_CONFIG_REMINDER` si sigue sin enviar [I sobre condición exacta].
4. Director `aprobaciones/configuracion-evaluacion` / `revisar-configuracion/:sectionId` -> `approve` o `reject` (con motivo). Docente recibe `…_APPROVED/REJECTED`. Administrativo puede consultar (`GET /section-evaluation-configs`).

**J5. Mesa de examen** (Preceptor, Docente, Alumno, Director)
1. Preceptor/Administrativo crea la mesa (`POST /exam-boards`, `PreceptorMesaExamen`), asigna tribunal (`/tribunal`).
2. Alumno ve mesas (`/me/exam-boards`) y se inscribe (`POST /me/exam-board-registrations`): **sin pantalla de alumno hoy**; hoy lo hace Preceptor/Administrativo (`POST /exam-boards/{}/registrations`).
3. Si es examen fuera de término o falta correlativa: Preceptor/Administrativo crea una solicitud de excepción (`POST /director-approval-requests`, `LATE_EXAM`/`PREREQUISITE_WAIVER`) -> Director `aprobaciones/excepciones` -> aprueba/rechaza -> notificación al alumno y solicitante.
4. Docente (solo su mesa) ve inscriptos; la nota se carga al cerrar (`POST /exam-boards/{}/close`) [I]. Estados mesa `SCHEDULED -> CLOSED`; inscripción `REGISTERED/WITHDRAWN/GRADED`.

**J6. Solicitud de egreso** (Alumno, Administrativo, Director)
1. Alumno completa la última materia: al cargarse la nota final, `GraduationRequestAutoRequester` crea la solicitud si es elegible; o el alumno la pide (`POST /me/program-enrollments/{}/graduation-request`). Estado `REQUESTED`.
2. Administrativo (`aprobaciones/egresos` es de Director; la verificación de Ad no tiene pantalla identificada [I]) -> `verify-debt` -> `ADMIN_VERIFIED`. Con deuda: error `PendingDebtException`.
3. Director `aprobaciones/egresos/:id` -> `approve`: revalida requisitos y deuda; la inscripción se completa; notificación `GRADUATION_REQUEST_APPROVED` al alumno. O `reject` con motivo (`…_REJECTED`).
4. Alumno ve el estado en `mis-solicitudes`. Certificados: API lista, sin UI.

**J7. Pago por transferencia con comprobante** (Alumno, Administrativo/Director)
1. Alumno `pagos/:invoiceId/transferencia` -> `POST /me/invoices/{}/bank-transfer-receipts` (`PENDING_REVIEW`).
2. Administrativo/Director `facturacion` -> `GET /bank-transfer-receipts`, abre `…/file`, `approve` o `reject`. Las aprobaciones alcanzadas por política pasan por autorización (ver §3.1, `APPROVE_BANK_TRANSFER_RECEIPT_PAYMENT`).
3. Notificación al pagador (`PAYMENT_RECEIPT_APPROVED/REJECTED`); si excede deuda -> `PAYMENT_LEFT_AS_ACCOUNT_CREDIT` al alumno y secretaría; si pasa de plazo sin revisión: alerta a Dirección.
4. Aprobado: se aplica el pago, se emite factura/recibo; si estaba suspendido, `SUSPENSION_LIFTED`.

**J8. Cambio de precio con doble control** (Administrativo, Director)
1. Administrativo `POST /prices/{}/versions` (con `validation`/`impact` previos). Operación `CHANGE_PRICE` genera `AuthorizationRequest` (`PENDING`, rol requerido Director) y notifica `AUTHORIZATION_REQUESTED`.
2. Director bandeja `aprobaciones/facturacion` -> `approve`. Se crea la versión con vigencia futura (`ActivateDuePriceVersionsJob` la activa 00:05). `PRICE_CHANGE_APPROVED` a supervisión. Si se rechaza o vence (`EXPIRED`): no cambia nada.
3. Director puede cancelar una versión futura (`price-versions/{}/cancellation`, solo Di).

## 5b. Configuración y procesos de administración por rol

Fuente: matriz de autorización (**M**), snapshot de rutas (**M**), DTOs/enums leídos (**M**). Lo no verificado leyendo el servicio va como **[I]**. Roles que configuran: **DIRECTOR, ADMINISTRATIVO, PRECEPTOR**. **DOCENTE** solo configura la evaluación de sus comisiones y sus avisos. **ALUMNO** no configura nada. **PLATFORM_ADMIN no existe** (ni en código ni en pantallas): hoy no hay rol que active/apague módulos ni que cree la primera institución; ver "Brechas" al final.

### 5b.1 Estructura académica (alta y configuración)

| Ítem | Rol | Endpoint / pantalla | Prerrequisitos | Validaciones / estados | Qué desencadena |
|---|---|---|---|---|---|
| **Materia** | Ad crea/edita y envía; Di aprueba/rechaza; Ad/Di activan/desactivan | `POST/PUT /subjects`, `submit-for-approval`, `approve`, `reject`, `activate`, `deactivate`; Ad `gestion-academica` (`AdministrativoSubjectWizard`), Di `DirectorSubjectReview` | Ninguno (es la base del plan). Puede requerir esquema de evaluación [I] | `SubjectStatus`: `DRAFT -> PENDING_APPROVAL -> ACTIVE \| REJECTED`, `INACTIVE` | No hay notificación a Dirección ni al solicitante (§3.5). Una materia no activa no puede ir en un plan [I] |
| **Carrera (programa)** con plan de estudios | Ad (alta, edición, activar/desactivar, visibilidad en catálogo); Di solo lectura | `POST/PUT /programs`, `/programs/{}/subjects`, `activate`, `deactivate`, `catalog-visibility`; `gestion-academica/carreras/nueva` (`CarreraWizard`), `carreras/:id`, `carreras/:id/editar` | Materias existentes (activas) | Activar exige plan completo [I] | Al activarla se puede mostrar en el catálogo (`/catalogo`) y habilita comisiones e inscripción |
| **Materias del plan** (año/orden), **correlativas** (previas y correquisitos) | Ad | `/program-subjects/{}` (`PUT`, `activate`, `deactivate`), `.../prerequisites`, `.../corequisites` (+ `DELETE`) | Carrera y materias | Sin ciclos de correlatividad [I: no leído] | Condiciona inscripción a comisión de materia y avance (`calculateProgress`); excepción de Dirección `PREREQUISITE_WAIVER` (§3.2) |
| **Grupos de optativas** | Ad | `POST/PUT /elective-groups`, `/programs/{}/elective-groups` (+ `DELETE`) | Carrera | - | Afecta elegibilidad de egreso [I] |
| **Curso** | Ad (alta, edición, activar/desactivar, visibilidad); Di solo lectura | `POST/PUT /courses`, `/courses/{}/subjects`, `catalog-visibility`; `gestion-academica/cursos/nueva` (`CursoWizard`), `cursos/:id`, `cursos/:id/editar` | Materias de curso (`course-subjects`: `PUT/activate/deactivate`) | - | Aparece en catálogo; admite inscripción con cupo y lista de espera (`WAITLISTED`, `WAITLIST_EXPIRED`) |
| **Precio y plan de pago del curso/carrera** | Ad/Di (precios), solo Di (opciones de plan de pago, promociones) | `/prices`, `/prices/{}/versions`, `/courses/{}/payment-plan-options`, `/programs/{}/payment-plan-options`, `/programs/{}/year-billing-templates` | Carrera/curso creado. Billing | Versionado con vigencia futura; pasa por autorización | Ver §3.1, J8. Billing |
| **Esquema de evaluación** (plantilla) | Ad y Di | `GET/POST/PUT /evaluation-schemes`; Di `esquemas-evaluacion` (en Ad no hay pantalla propia identificada) | Ninguno; lo usan materias/comisiones (`evaluationSchemeId` en `UpdateSectionRequest`) | - | Define los ítems de nota de la comisión |
| **Períodos lectivos (terms)** | P y Ad | `POST/PUT /terms`, `activate`, `deactivate`; `GET /terms`; pantalla `periodos` es **Placeholder** (no hay UI) | Ninguno | Activo/inactivo | Una comisión pertenece a un term (`CreateSectionRequest.termId`) |
| **Ventana de inscripción** (abrir/cerrar, anular override) | P y Ad | `POST /terms/{}/enrollment/open`, `close`, `clear-override` | Term activo | El override fuerza abrir/cerrar sobre las fechas del term [I] | Habilita/bloquea `POST /me/section-enrollments`; el recordatorio de config de evaluación se calcula contra el inicio de inscripción (`SectionEvaluationConfigReminderJob`) |
| **Ciclo de oferta académica** | P y Ad crean, agregan comisiones y envían; Di aprueba/rechaza | `POST /academic-offering-cycles`, `/{}/sections`, `/{}/submit`, `approve`, `reject`; P `oferta-academica/nuevo-ciclo`; Di `aprobaciones` | Terms, comisiones | `DRAFT -> PENDING_APPROVAL -> APPROVED \| REJECTED \| CLOSED` | Sin notificación (§3.5) |
| **Comisiones / secciones** de curso, carrera y materia | P y Ad (crear, editar, activar/desactivar) | `POST /course-subjects/{}/sections`, `POST /subjects/{}/sections`, `PUT/activate/deactivate` en `/course-sections/{}` y `/program-sections/{}`; P `oferta-academica/*` | Materia del plan/curso activa, term, esquema de evaluación [I] | Cupo (`capacity`), conflicto de horario (`SectionScheduleConflictException`) | Habilita inscripción y asistencia |
| **Horarios de comisión** | P y Ad | `schedule` (texto) en alta/edición y slots (`ScheduleSlotRequest`) en `ModifySectionRequest`; la modificación de materia pasa por `subject-sections/{}/modification-request` (P/Ad) y `approve/reject` (Di) | Comisión y aula | Detecta solapamientos | La modificación aprobada aplica los slots [I] |
| **Aulas** | P y Ad | `POST /classrooms`, `/{}/deactivate`; lectura todos | Ninguno | - | Usadas en horarios |
| **Docentes asignados a comisión** | P y Ad | `POST /course-sections/{}/instructors`, `POST /program-sections/{}/instructors`, `DELETE .../instructors/{assignmentId}` | Personal con rol DOCENTE (`/staff`); comisión | - | Da al docente propiedad (`section-instructor`) para asistencia, notas, avisos y config. de evaluación |
| **Feriados** | Nadie (solo lectura `GET /holidays`, todos los roles) | Datos sembrados por migración (`V36__holiday_seed_2026.sql`); sin alta por API ni pantalla | - | Cargar asistencia en feriado: `ClassOnHolidayException` | Hay que cargar feriados por migración cada año: **proceso periódico sin dueño** (brecha) |
| **Mesas de examen** | P y Ad (crear, tribunal, inscribir, cerrar) | `POST /exam-boards`, `/{}/tribunal`, `/{}/registrations`, `/{}/close`; P `mesas-de-examen` | Materia, alumnos con inscripción regular [I] | `SCHEDULED -> CLOSED` | Al cerrar se registran notas [I]; excepciones por Dirección (J5) |
| **Configuración de evaluación de la comisión** | D propone, Di aprueba | `/me/section-evaluation-configs/*`, `/section-evaluation-configs/{}/approve\|reject` | Comisión asignada al docente; esquema | `DRAFT -> PENDING_APPROVAL -> APPROVED \| REJECTED` | Notificaciones (J4) |

### 5b.2 Personas, usuarios y roles

| Ítem | Rol | Endpoint / pantalla | Prerrequisitos | Validaciones / efectos |
|---|---|---|---|---|
| **Alta de personal** (docentes, preceptores, administrativos, directores) y asignación de rol | Ad y Di | `POST /staff`, `PUT /staff/{}`, `withdraw`, `reactivate`, `reset-password`; `personal`, `personal/:id` (`GestionPersonal`, `LegajoPersonal`) | Ninguno. **Quién crea al primer DIRECTOR no está resuelto en la API**; ver Brechas | El rol se define en el alta (`ROLE` de la persona) [I: no leí el DTO]; credenciales iniciales y reset por mail/dato entregado [I] |
| **Alta de alumno** (prospecto -> confirmación) | P y Ad | `POST /prospects`, `PUT /prospects/{}`, `documents`, `send-verification`, `confirm`; `alumnos/nuevo` | Ninguno | Verificación de email por mail (`IdentityEmailDispatcher`); también hay autoalta pública (`/registrarse`) |
| **Baja y reset de contraseña de alumno** | Ad/Di (baja), P/Ad (reset) | `POST /students/{}/withdraw`, `/reset-password` | - | La baja cierra inscripciones y desencadena cancelación de facturas / resumen post-baja (billing) |
| **Cohortes / años lectivos** | Ad/Di | `/year-billing-templates/{}/cohorts`, `financiero/anios-lectivos` | Carrera | Billing |

### 5b.3 Configuración de facturación (módulo opcional)
Director y Administrativo: precios y versiones, recargo por mora (`POST /late-payment-settings`; alta solo Di), recordatorios de cobranza (`/billing-configuration/collection-reminder-schedules/*`, `COLLECTION_REMINDERS`), plantillas anuales por carrera (`year-billing-templates`), descuentos y promociones, exenciones de matrícula, medio de pago y QR (`PUT /payment-config`, `POST /payment-config/qr`, solo Di), `billing-periods` (alta solo Di). Todo cambio de configuración y precio pasa por autorización (§3.1) y tiene versionado con vigencia (`ActivateDueConfigurationVersionsJob` 00:05, `ActivateDuePriceVersionsJob` 00:05). [M]

### 5b.4 Procesos periódicos (jobs `@Scheduled`, 19 en el código) [M]
| Proceso | Cuándo | Qué hace | Dueño operativo |
|---|---|---|---|
| `NightlyBillingJob`, `FailedInvoiceRetryJob`, `MissedBillingRunAlertJob` | cron propio | Corrida de facturación nocturna, reintentos, alerta si no corrió | Di/Ad (consola `corridas-de-facturacion`) |
| `MonthlyInvoiceSimulationJob`, `MonthlyInvoiceIssuanceJob`, `MissedMonthlyInvoiceRunAlertJob` | cron propio | Simulación y emisión mensual | Di/Ad (`emision-mensual`) |
| `ActivateDue*Versions`, `ExpireAuthorizationRequestsJob`, `OverdueReceiptReviewAlertJob`, `AdmissionApplicationExpiryJob`, `IdempotencyRecordCleanupJob` | diarios 00:05-09:00 | Vigencias, vencimiento de autorizaciones, alerta de comprobantes sin revisar, vencimiento de postulaciones | Sistema |
| `CourseEnrollmentWaitlistExpiryJob` | 08:00 | Vence lista de espera | Sistema |
| `SectionEvaluationConfigReminderJob` | 08:00 | Recordatorio al docente | Sistema |
| `ScheduledAnnouncementDispatchJob` | cada 5 min | Publica avisos programados | Sistema |
| `EmailDeliveryDispatchJob` | L-V cada 10 min, 9-11 | Envío de recordatorios por mail | Sistema |
| `AdmissionEnrollmentStalledJob`, `EventPublicationResubmissionJob`, `LoginRateLimiter` | 10 / 5 / 10 min | Reintentos y limpieza | Sistema |
No hay pantalla de configuración de estos jobs (horarios fijos en código); `SchedulerLockConfig` evita doble ejecución. [M/I]

### 5b.5 Orden recomendado de puesta en marcha de un instituto (derivado de dependencias) 
1. **Instancia, institución y primer DIRECTOR** [brecha: sin API ni rol de plataforma; hoy se hace por datos/migración/script **[I]**].
2. **Personal**: Director/Administrativo dan de alta preceptores, administrativos, docentes (`/staff`). Sin docentes no se pueden asignar comisiones.
3. **Aulas** (`/classrooms`) y **feriados del año** (migración; no hay API).
4. **Esquemas de evaluación** (`/evaluation-schemes`).
5. **Materias** (Ad crea y envía, Di aprueba) -> quedan `ACTIVE`.
6. **Carreras** con plan de estudios, correlativas y optativas; **cursos** con sus materias de curso.
7. **Billing (si está activo)**: precios y planes de pago, plantillas anuales y cohortes, recargo por mora, recordatorios, medios de pago y QR, descuentos/promociones. Cada cambio requiere aprobación (J8); calcular los tiempos de la doble aprobación antes de abrir la inscripción.
8. **Períodos lectivos (terms)** y **ciclo de oferta** (P/Ad lo arman, Di lo aprueba).
9. **Comisiones** con horarios y cupos; **asignar docentes**.
10. **Configuración de evaluación** de cada comisión (docente propone, Di aprueba) antes de la apertura de inscripción (hay recordatorio automático).
11. **Visibilidad en catálogo** y **abrir ventana de inscripción**.
12. **Alta/autoalta de alumnos**, postulaciones, inscripciones; cobranza.
13. Durante el período: asistencia, avisos, mesas de examen, egresos.
Marcado **M**: dependencias materia -> plan -> comisión -> term, docente -> asignación, ciclo -> aprobación Dirección, configuración de evaluación -> aprobación. Marcado **I**: orden entre aulas, esquemas y comisiones, y obligatoriedad de cada prerrequisito (no se leyeron las validaciones de cada servicio).

### 5b.6 Brechas de configuración detectadas [M salvo indicación]
1. Sin rol ni pantalla de plataforma (módulos, instituciones): Épica 19.
2. Feriados sin alta por API/UI (solo migración 2026 `V36`): el año siguiente requiere migración.
3. Períodos (`periodos`) sin UI (Placeholder).
4. El aviso de decisiones sobre materias, ciclos y modificaciones de comisión no tiene notificación.
5. Primer usuario DIRECTOR / bootstrap no documentado en el código revisado **[I]**.

## 6. Propuesta de estructura del manual

Recomendación: **combinar las tres** (la capacidad por rol sola no alcanza: de 24 capacidades relevantes, 14 involucran 2 o más roles y 8 disparan notificaciones).

| Parte | Contenido | Razón |
|---|---|---|
| (a) Capítulo por rol (Alumno, Docente, Preceptor, Administrativo, Director; stub "Operación de plataforma") | Menú del rol, cada pantalla y las tareas que se hacen ahí, con lo que el rol **no** puede hacer | Es lo que el usuario busca al abrir el manual: "¿qué hago yo?" |
| (b) Capítulo de **flujos transversales** (los 8 journeys de §5 más los que salgan del plan de casos de uso) | Pasos numerados, actores, estados, qué se notifica, qué espera cada rol | Una tarea de un rol desencadena trabajo de otro (ej. justificación -> secretaría); sin esto cada capítulo queda incompleto |
| (c) **Anexo A: Permisos por rol** y **Anexo B: Notificaciones** | Tablas generadas | Detalle exhaustivo, cambia seguido, nadie lo mantiene bien a mano |

**Qué se genera automáticamente** (mismo patrón render + comparar + `-D…update=true` que `PolicyCatalogTest`):
- Anexo A: desde `authorization-matrix.csv` (ya es la fuente verificada por `AuthorizationMatrixTest`); se agrupa por primer segmento de ruta y se etiqueta con el catálogo de nombres humanos (nuevo: archivo `capability-labels` clave = `método ruta` -> etiqueta en castellano). Pantallas por rol: desde el snapshot de rutas del frontend (`routeTable.test.jsx.snap`).
- Anexo B: por reflexión/Modulith: cada `@ApplicationModuleListener` en `notification/` + `NotificationType` + `NotificationTopic` + destinatarios. Necesita que cada `*Notification` exponga un metadato declarativo (hoy `recipients()` es código): conviene una tabla `NotificationType -> (tópico|rol|persona, plantilla)` auditable.
- Estados de los flujos (§3): desde los enums `*Status` (la tabla de transiciones queda en prosa).
- Catálogo de solicitudes de autorización: desde `AuthorizationOperationCatalog` (familias + etiquetas ya están en código).

**Detección de desactualización**: (1) test de verificación que falla si el Anexo generado difiere del código (igual que `PolicyCatalogTest`); (2) test de cobertura cruzada: cada endpoint del CSV tiene etiqueta humana y cada `NotificationType` tiene fila en el Anexo B (falla si se agrega uno sin documentar); (3) el snapshot de rutas ya falla si cambia una pantalla: agregar la comprobación de que cada ruta tiene un título de capítulo del manual; (4) cabecera `Verificado contra commit` en los capítulos a mano, con aviso a los 60 días; (5) capacidades "sin UI" (§0.3) en una lista que un test compara con el OpenAPI vs el front para no documentar lo que no existe.

**No generable** (escribir a mano y revisar en cada release): los journeys, la explicación de por qué se pide cada aprobación, capturas de pantalla.

## 7. Impacto de los módulos opcionales (facturación)

Hoy no hay switch (ver §0.1). La Épica 19 (consola de módulos por instituto, "modo espejo") sigue sin implementar. Este cuadro responde "qué desaparece si el módulo se apaga", como insumo para esa épica y para marcar el manual con la etiqueta **[requiere facturación]**.

| Área | Con billing apagado |
|---|---|
| Alumno: bloque **Pagos** completo (`pagos/*`), reembolsos, notas de crédito, saldo, descuentos, pago anual | Desaparece |
| Administrativo: `facturacion`, `descuentos`, `recordatorios-de-pago`, `corridas-de-facturacion`, `emision-mensual`, `financiero`, `aprobaciones` (bandeja de autorizaciones) | Desaparece |
| Director: `aprobaciones/facturacion`, `descuentos`, `recordatorios-de-pago`, `corridas`, `emision-mensual`, `financiero` (+ `anios-lectivos`) | Desaparece (el resto de `aprobaciones` queda: egresos, excepciones, configuración de evaluación) |
| Docente, Preceptor | Sin cambios (no usan billing). Preceptor pierde la parte de cobro de la inscripción administrativa |
| Notificaciones | Las 24 de facturación (columna "Billing = si" de §4) desaparecen; quedan: avisos, asistencia, egreso, evaluación, excepciones, lista de espera, postulación aprobada, mail de cuenta |
| Postulación a carrera (J1) | Se simplifica: la inscripción se completa al aprobar, sin esperar el pago de ingreso |
| Egreso (J6) | Se pierde la verificación de deuda (`verify-debt`/`hasDebt`) [I: el comportamiento exacto sin billing depende de cómo se diseñe el modo espejo] |
| Inscripción a curso (J2) | Se pierde el pago; queda inscripción y lista de espera |
| Autorizaciones (§3.1) | Sin billing no hay `AuthorizationRequest` (todas las operaciones del catálogo son de facturación); las aprobaciones de Dirección que quedan son las de §3.2 a §3.7 |

Cómo marcar en el manual: etiqueta por capítulo/sección + atributo en la fuente de los anexos (columna `Módulo`), para filtrar al generar el manual de un instituto sin facturación.

## Números clave

| | |
|---|---|
| Rutas en la matriz | 402 (A 101, D 129, P 181, Ad 328, Di 271) |
| Pantallas por rol (snapshot) | 79 rutas totales; 7 `Placeholder` hoy en `ROLE_CONFIG` |
| Flujos con aprobación | 9 (autorizaciones de facturación, excepciones, egreso, config. evaluación, materias/ciclos/modificaciones, asistencia, postulaciones, transferencias, reembolsos/pagos anuales) |
| Notificaciones | 45 `NotificationType`, 7 tópicos, 22 clases listener, 1 canal in-app, 2 carriles de mail |
| Journeys | 8 |
| Capacidades de backend sin UI | certificados, pago anual, cambio de comisión, inscripción a mesa del alumno, inscripción a comisión, lista de espera |
