# Análisis - Performance, índices y requests por pantalla (8-nov)

Alcance: solo lectura sobre `origin/develop` (commit `8f1136f0`), extraído con `git archive`. Rutas de backend relativas a `backend/src/main/java/com/red_escuela/backend/` (abreviado `B/`) y `backend/src/main/resources/`; rutas de front relativas a `frontend/src/` (abreviado `F/`). No se corrió Maven, ni la app, ni `EXPLAIN`: todo es lectura de código y migraciones. Los impactos son estimaciones por forma de la query y crecimiento esperado, no mediciones.

## Cómo se contaron los requests por pantalla (y su límite)

Se escribió un script que, por cada una de las 103 páginas (`pages/`, `features/*/pages`, `*Page.jsx`), sigue los imports hasta 2 niveles (resolviendo los barrels `index.js` solo por los nombres importados) y suma los `useQuery` de los hooks que encuentra. Es un conteo **estático y de techo**: cuenta queries condicionales (`enabled`), las de pestañas que no están abiertas y las que están dentro de componentes por fila. Sirve para ordenar pantallas por riesgo, no como número exacto de requests. Las pantallas marcadas con (v) las verifiqué leyendo el código.

Distribución de las 103 páginas por cantidad de queries (techo): 0 queries: 20, 1: 19, 2: 14, 3: 19, 4: 13, 5-7: 12, 9: 2, 11: 2, 12: 1, 16: 1.

## 1. Requests por pantalla

### 1.1 Pantallas con más requests al cargar

| Pantalla | Queries (techo) | Observaciones |
|---|---|---|
| `features/identity/pages/LegajoAlumno.jsx` | 16 | Cascada: `/students/{id}` primero y de ahí cuelgan `program-enrollments`, `course-enrollments`, `progress`, `section-enrollments`, `attendance-summary`, `enrollment-fee-status`, `enrollment-fee-exemptions`, `refunds`, `refund-eligibility`, `student-discounts`. Varias son por inscripción (N pedidos por N inscripciones del alumno). |
| `features/workspace/pages/AlumnoMisCarreras.jsx` (v) | 12 | Por materia expandida: `attendance` + `attendance/risk` dos veces (ver 1.2). Más `exam-boards?subjectId=` y `sections?status=ACTIVE` por materia. |
| `pages/AdministrativoFacturacion.jsx` | 11 | `/students` completo (alumnos) + overview, créditos, comprobantes, contact-list, settings de recordatorios; todo montado en una sola pantalla con paneles. |
| `features/academic-structure/pages/CarreraDetalle.jsx` | 11 | `/subjects` completo (catálogo global) + `/programs/{id}/subjects` + grupos electivos + templates + alertas + terms + cohortes, todo en paralelo. `usePrerequisites`/`useCorequisites` NO son N+1: viven en `PanelCorrelativas.jsx:237,244`, un panel de una sola materia. |
| `pages/AlumnoPagos.jsx` | 9 | `me/course-enrollments`, `me/program-enrollments`, `enrollment-payment-status`, `program-enrollment-applications`, `annual-upfront-terms/current`, quote y requests de pago anual por inscripción (cascada: requieren la inscripción), `credit-balance`, `student-discounts`. |
| `features/academic-structure/pages/PreceptorNuevoCiclo.jsx` | 9 | `terms`, `programs`, `courses`, `instructors` (lista completa), `classrooms`, plan de estudio, secciones del ciclo, ciclo. |
| `features/identity/pages/tabs/FinancieroTab.jsx`, `AcademicoTab.jsx`, `features/enrollment/pages/InscribirAlumno.jsx`, `features/announcements/pages/DocenteComisionDetalle.jsx` | 7 cada una | `InscribirAlumno` es una cascada de 3 niveles: programa -> cohortes -> `course-subjects/{id}/sections` -> `academic-offering-cycles`. |
| `features/billing/dashboard/FinancialDashboardPage.jsx`, `features/attendance/pages/DocenteTomarAsistencia.jsx`, `features/enrollment/pages/DetalleCarrera.jsx`, `pages/AlumnoPagarTransferencia.jsx` | 6 cada una | |

Waterfalls reales identificados (dependen de un dato de la respuesta anterior): `LegajoAlumno` (alumno -> inscripciones -> progress/attendance/fee-status), `InscribirAlumno`, `AlumnoPagos` (inscripción -> quote/requests de pago anual). Fix general: endpoints agregados por pantalla (BFF liviano) o `useQueries` con prefetch en la ruta anterior.

### 1.2 Duplicados (verificados)

- **Asistencia del alumno se pide dos veces por materia (v)**: `F/features/attendance/components/SeccionAsistencia.jsx:102-103` llama `useMyAttendanceSummary` (`queryKey ['me','attendance-summary',id]`, que internamente hace `GET /me/section-enrollments/{id}/attendance` y `.../attendance/risk` en `F/features/attendance/hooks/useStudentAttendance.js:25-39`) y además `useMiAsistencia` (`queryKey ['me','section-enrollments',id,'attendance']`, mismo endpoint, `useStudentAttendance.js:5-10`). Como las claves son distintas React Query no deduplica: 2 requests de `/attendance` (más 1 de `/risk`) por materia. Se renderiza una vez por inscripción en `TabAsistencia.jsx:112`. Impacto: medio. Fix: que `useMyAttendanceSummary` se derive de la misma `queryKey` base (`select`) o que `SeccionAsistencia` use una sola.
- Los hooks de billing (`useMyCreditBalance`, `useMyStudentDiscounts`, `useAnnualUpfrontRequests`) aparecen en varias pantallas pero con la misma `queryKey` dentro de cada pantalla (el script no encontró endpoints repetidos en `LegajoAlumno`, `AlumnoPagos`, etc.): no son duplicados dentro de una carga.

### 1.3 Polling y refetch

- **Notificaciones: polling cada 15 s, para todos los roles** (`F/features/notifications/hooks/useNotifications.js:11`, montado desde `NotificationBell.jsx:44`). Cada tick trae la lista completa (ver 2.2: `GET /me/notifications` sin límite). Con `refetchIntervalInBackground` en default (false) se frena en pestaña oculta, bien. Impacto: medio-alto a escala (cada usuario con la app abierta = 4 req/min y payload creciente). Fix: endpoint `/me/notifications/unread-count` + lista paginada al abrir la campana, y subir el intervalo a 60 s o pasar a SSE.
- Novedades del alumno: cada 60 s (`useNovedades.js:11`); horario: cada 5 min (`useMySchedule.js:25`). Aceptables.
- **React Query sin `staleTime` por defecto**: `F/api/queryClient.js:7` fija `retry:false`, `refetchOnWindowFocus:false`, `networkMode:'offlineFirst'`, `gcTime:24h`, pero no `staleTime` (queda en 0). Solo 11 hooks definen `staleTime` (grep). Efecto: cada montaje de una pantalla re-pide todo aunque el dato sea de hace 2 segundos (ir y volver entre pestañas/pantallas). Datos casi estáticos sin `staleTime`: `/programs`, `/courses`, `/subjects`, `/classrooms`, `/instructors`, `/terms`, `/elective-groups`. Impacto: medio. Fix: `staleTime` global de 30-60 s y 5-10 min para el catálogo académico (`useHolidays` ya usa 1 h en `useEvaluationConfig.js:109`, hay precedente).
- La persistencia offline solo guarda queries con `meta.offline` (`F/api/offlinePersistence.js:55-57`), correcto: no se vuelca todo el caché a IndexedDB.

### 1.4 Listados amplios, sin paginación ni límite (crecen con los años)

Back = el endpoint devuelve la lista completa; Front = se filtra o pagina en el cliente.

| Pantalla / endpoint | Evidencia | Crece con | Impacto |
|---|---|---|---|
| Padrón de alumnos `GET /students` | `B/identity/controller/StudentController.java:46-55` devuelve `List`; `ListStudentsService.java:38` `findAll(spec, Sort)` sin Pageable. Front: `F/features/identity/pages/PadronAlumnos.jsx` renderiza todo (sin virtualización, sin paginación); la búsqueda sí va al server con debounce 300 ms. Lo consumen también `AdministrativoFacturacion` e `InscribirAlumno`. | Alumnos históricos (nunca se borran, solo se inactivan) | Alto |
| Personal `GET /staff` | `ListStaffService.java:43` `findAllWithRoles(spec, Sort)` sin Pageable | Poco (decenas) | Bajo |
| Prospectos `GET /prospects` | `ProspectStaffController` `listProspects` devuelve `List`; el front filtra por texto en el cliente (`PadronAlumnos.jsx`, `ListaProspectos`) | Admisiones por año | Medio |
| Notificaciones `GET /me/notifications` | `MeNotificationController.java:24-28` + `NotificationRepository.java:18` sin límite; polling cada 15 s | Todas las notificaciones históricas del usuario (no hay purga, ver 2.6) | Alto |
| Deudores `GET /financial-dashboard/debtors/page` | `B/billing/controller/FinancialDashboardController.java:51` `PageResponse.of(listDebtors.list(sortBy), page, size)`: carga TODAS las facturas vencidas con líneas y views y recién pagina en memoria (`DebtorListingReader.java:37-38`) | Facturas vencidas | Alto |
| Contactos morosos `GET /collection-reminders/contact-list` | `OverdueContactSegment.java:64-69` arma toda la lista y hace `subList` | Morosos | Medio |
| Comprobantes pendientes `GET /bank-transfer-receipts` | `BankTransferReceiptController.java:57-58` `List` completa; ensamblado con N+1 (ver 2.1) | Pendientes de revisión (acotado por flujo) | Medio |
| Asistencia / roster / historial por comisión | `AttendanceController.java:200-231` listas completas; roster y `attendance/history` crecen con clases por año | Clases x alumnos | Medio |
| Notas por comisión, avisos por comisión, mesas, solicitudes de egreso, constancias | `GraduationRequestController.listByStatus`, `AnnouncementController.java:95-100` etc. devuelven `List` | Años | Bajo-medio |
| Catálogo de inscripción (`Catalogo.jsx`), `TabPlanDeEstudio`, `TabNotas` | Paginación **solo en el cliente** (`Paginador`) sobre listas completas traídas del server | Oferta académica | Bajo |

Con paginación real en servidor encontré (grep de `page`/`size` en hooks): inbox de autorizaciones, descuentos otorgados, beneficios perdidos, ítems de corrida mensual, mails simulados, historial de features y justificaciones de asistencia (lista no exhaustiva). En todo `controller/` solo 2 clases usan `Pageable` (`PlatformFeatureController`, `InstituteSettingsController`); el resto pagina con parámetros `page/size` propios.

Arreglo de fondo: paginación + búsqueda server-side en `/students`, `/me/notifications`, `/prospects`, `/bank-transfer-receipts`, deudores (query agregada por alumno con `group by` en vez de cargar facturas) y roster.

## 2. Backend

### 2.1 N+1 y consultas en loop

Positivo: no hay `FetchType.EAGER` en ningún lado (grep), `@OneToMany` y casi todos los `@ManyToOne` son LAZY, y hay 64 usos de `join fetch`/`@EntityGraph` en repositorios. Las corridas masivas de billing recorren por keyset de a páginas (`MonthlyInvoiceCandidateFinder.java:29-67`, `Invoice...findOverdueLateFeeOriginIdsNotCoveredUpToAfter` con `limit`), no cargan todo.

Riesgos reales:

1. **Defaults EAGER implícitos** (las anotaciones sin `fetch` son EAGER en JPA): `@ManyToOne(optional=false)` sin `fetch=LAZY` en las 5 `*StatusChange` (`billing/configuration/domain/ConfigurationVersionStatusChange.java:29`, `discount/domain/DiscountDefinitionStatusChange.java:29`, `StudentDiscountStatusChange.java:29`, `authorization/domain/AuthorizationRequestStatusChange.java:29`, `pricing/domain/PriceVersionStatusChange.java:29`), `invoice/domain/InvoiceDiscount.java:42` (`@OneToOne(optional=false)`) y la inversa `invoice/domain/InvoiceLine.java:126` (`@OneToOne(mappedBy=...)`, que Hibernate carga siempre eager en el lado inverso y dispara una query extra por cada línea). Impacto: medio (cada carga de una `Invoice` con N líneas puede disparar N queries de `invoice_discount`). Fix: `fetch=LAZY` en los `ManyToOne`, y para el `OneToOne` inverso reemplazar por consulta con `left join fetch l.discount` (ya existe en `InvoiceRepository.java:243`) o mapear unidireccional.
2. **Ciclos académicos**: `B/academicstructure/service/AcademicOfferingCycleReader.java:70-80` hace `slotRepository.findBySubjectSectionId(s.getId())` y `proposalRepository.findFirstBy...` por cada sección (2 queries por sección; con ~50-100 secciones por ciclo son 100-200 queries). Igual en `ApproveCycleService.java:52,61` (slots por sección + `conflictChecker` que consulta ocupación por slot). Impacto: medio. Fix: `findWithClassroomBySubjectSectionIdIn(ids)` (ya existe en `SectionScheduleSlotRepository.java:199`) agrupando por sección.
3. **Comprobantes de transferencia**: `B/billing/invoice/service/BankTransferReceiptResponseAssembler.java:122-126` ejecuta por cada comprobante `findCourseEnrollment`/`findProgramEnrollment` y `findOwnerStudentWithPersonByInvoiceId` (hasta 3 queries por fila) dentro del `stream().map(assemble)` de `assembleReviewerReceiptResponses` (`:69-77`). Sí hay lookups en lote para el resto (`findInvoiceIdsByPaymentId`, `findByIdIn`), solo estos quedaron por fila. Impacto: medio. Fix: precargar mapas por `invoiceId`.
4. **Feature flags de plataforma**: `B/platform/specialist/FeatureDetailReader.java:34-39` consulta el último `reason` del changelog una vez por feature. Cantidad fija y chica de features: impacto bajo.
5. **`InvoiceQueryService.hasDebt`** (`B/billing/service/InvoiceQueryService.java:150-170`) consulta facturas por inscripción en loop, por alumno. Impacto: bajo (pocas inscripciones por alumno), pero se llama desde listados: revisar quién lo invoca en lote antes de priorizar.

No hay `open-in-view` configurado (grep en `application*.properties` sin resultados), o sea queda el default de Spring Boot (`true`): una `LazyInitializationException` no aparece nunca y los N+1 por acceso lazy en controllers/DTOs pasan sin avisar. Tampoco hay `hibernate.default_batch_fetch_size` ni `jdbc.batch_size`/`order_inserts` (grep sin resultados): los lazy sueltos no se agrupan y los inserts masivos de billing van de a uno (además `GenerationType.IDENTITY` impide el batch de inserts en Hibernate). Impacto: medio, es 1 línea de config. Fix: `spring.jpa.open-in-view=false` (requiere correr la suite: puede haber DTOs que dependan de lazy fuera de la transacción) y `spring.jpa.properties.hibernate.default_batch_fetch_size=50`.

### 2.2 Listados sin Pageable y consultas que cargan todo

- `GET /students`, `/staff`, `/me/notifications`, `/prospects`, `/bank-transfer-receipts`, `/financial-dashboard/debtors(/page)` (tabla 1.4).
- `InvoiceRepository.findAllOpenIssuedWithLines` (`B/billing/invoice/repository/InvoiceRepository.java:85`): `select distinct ... join fetch i.lines` de TODAS las facturas abiertas, usado solo para **contar** en `B/billing/api/OpenOnlineInvoicesCounter.java:23`. Impacto: medio (solo en la pantalla de apagado de módulos, pero carga todo en memoria). Fix: `count` con subquery.
- `DebtorListingReader.listDebtors` (`B/billing/reporting/service/DebtorListingReader.java:37`) usa `findByPaymentStatusWithLines` (`InvoiceRepository.java:243`, join fetch de líneas y descuentos de todas las vencidas). Impacto alto a escala. Fix: query `group by student/currency` con `sum(outstanding)` y `min(due_date)` paginada en SQL.
- `findAll()` sobre tablas chicas (instituciones, holidays, terms, subjects, instructors, classrooms): `InstructorController.java:23`, `SubjectService.java:83`, `ListHolidaysService.java:20`, `AcademicOfferingCycleReader.java:61` (este último, `findAll()` de **todos** los ciclos con un mapeo a DTO: crece 2 por año por oferta; impacto bajo-medio).

### 2.3 Búsquedas con LIKE '%x%'

Solo hay dos Specifications con `like`: `B/identity/repository/StudentSpecifications.java:64-67` (`unaccent(lower(name))`, `unaccent(lower(lastname))`, `lower(dni)`, `lower(file)` con patrón `%term%`, un `AND` de `OR` por término) y `PersonSpecifications.java:35-37` (nombre, apellido, dni). Ningún índice puede servir `unaccent(lower(x)) LIKE '%t%'` (ni siquiera con `pg_trgm`, porque `unaccent` no es `IMMUTABLE`: hay `CREATE EXTENSION unaccent` en `V70__enable_unaccent.sql:1` pero no hay `pg_trgm` ni funciones/índices de expresión en ninguna migración). Resultado: seq scan de `person` + join `student` por cada tecla con debounce de 300 ms. Impacto hoy: bajo (miles de filas); medio-alto pasando ~50k personas. Fix: columna generada `search_text` (`lower(unaccent_immutable(name||' '||lastname||' '||dni||' '||file))`) con wrapper `IMMUTABLE` de unaccent y `CREATE INDEX ... USING gin (search_text gin_trgm_ops)`; o `ILIKE` de prefijo sobre columnas normalizadas si se acepta buscar solo por prefijo.

### 2.4 Ordenamientos sin índice

- `/students` y `/staff`: `ORDER BY person.lastname, person.name` (`ListStudentsService.java:38`, `ListStaffService.java:43`) sin índice en `person(lastname, name)` (no existe en ninguna migración). Con el filtro de rol/estado el planner igual necesita ordenar todo el resultado. Impacto bajo hoy; se resuelve parcialmente con el índice de la sección 3.
- `AuthorizationRequestSearcher` ordena por `requested_at` / `expires_on` (`B/billing/authorization/service/AuthorizationRequestSearcher.java:55-66`) y el índice existente es `(status, expires_on)` (`V92`). No hay índice por `requested_at`.
- `findByRecipientIdOrderByCreatedAtDesc` (notificaciones): índice `idx_notification_recipient (recipient_id)` (`V35__notification.sql:14`) no cubre el orden.

### 2.5 @Transactional amplios y operaciones largas

- 278 `@Transactional(readOnly=true)` y 98 de escritura sobre unas 376 anotaciones; los `*Finder`/`*Reader` de `api/` son readOnly a nivel de clase. Bien.
- No se encontró HTTP/mail dentro de transacciones: los únicos usos de `RestClient/JavaMailSender/HttpClient` (`shared/mail/*`) no llevan `@Transactional`. El despacho de mails (`AnnouncementEmailDispatchJob.java:41-65`, corre cada minuto) procesa por id con `MAX_DISPATCHES_PER_RUN` y una unidad por mail: correcto.
- Las `readOnly` de listados grandes (`DebtorListingReader`, `listCycleSections`) mantienen la sesión abierta durante todo el armado de DTOs; con `open-in-view=true` encima, la conexión del pool (20 máx., `application.properties:134`) puede quedar tomada hasta el fin de la respuesta. Impacto bajo-medio bajo carga.

### 2.6 Jobs nocturnos y crecimiento sin retención

- Jobs de billing: keyset + páginas, `ShedLock` (`V78`), correcto. Los pasos `AccountConsistencyScanner`, `CollectionsSnapshot`, `EnrollmentBillingCompliance` y `LateFeeAccrual` delegan en puertos que no revisé uno por uno; **no verifiqué** si algún escaneo carga todo en memoria. Quedó como pendiente de auditoría.
- Tablas que crecen sin purga (verificado por ausencia: `grep` de `delete`/`purge`/`cleanup` no encuentra jobs para ellas): `refresh_token` (el `RefreshTokenRepository` solo tiene `rotateIfActive` y `findByPerson`, y el access token vive 15 min, `application.properties:32`, de modo que, si el front renueva con rotación, una sesión activa genera decenas de filas por día; no verifiqué la frecuencia exacta de refresh), `login_attempt`, `notification` / `notification_delivery`, `mp_webhook_received_event` (solo tiene índice por `received_at`, `V169`), `batch_execution_log`. `idempotency_record` sí tiene job de limpieza (`IdempotencyRecordCleanupJob.java:18`) y `event_publication` usa `completion-mode=delete` (`application.properties:194`). Impacto: medio a mediano plazo (tablas de login/refresh con índices que se inflan). Fix: un `DataRetentionJob` con `delete ... where created_at < now() - interval` por lotes.

### 2.7 Queries nativas pesadas

- `InvoiceRepository.java:263` / `sumPaidByPeriod`: `join invoice_line l on ... and l.line_number = 1 where l.period = :period` sin índice en `invoice_line(period)` (sección 3). Se ejecuta en el dashboard financiero (`FinancialDashboardReader.java:54-55`).
- `existsOpenInvoiceOfWithdrawnEnrollment*` (`InvoiceRepository.java:189-215`): `exists` con `in (select pe.id from program_enrollment where status = 'WITHDRAWN')` anidado; con índice `invoice_line.program_enrollment_id` parcial funciona; costo bajo por alumno.
- `findOpenIssuedInvoicesByAccountOrderedForAllocation` (`:57-65`): `not exists` contra `authorization_request_invoice` (índice `authorization_request_invoice_invoice_idx`, `V121`): correcto.

## 3. Índices (migraciones Flyway vs queries)

Hay 183 migraciones y 203 `CREATE INDEX` parseados (más los `UNIQUE` en `CREATE TABLE`). Nota de método: las tablas de `V1__baseline.sql` salieron de DDL generado por Hibernate (FKs sin índice); el parseo automático de FKs sin índice tiene falsos positivos con las constraints en una línea, así que **cada candidato de abajo lo verifiqué contra el DDL y contra la query concreta**. No se cuentan FKs de auditoría (`actor_person_id`, `created_by_id`...) porque no se consultan por ahí.

### 3.1 Índices faltantes

| # | Índice propuesto | Query/endpoint que se beneficia | Evidencia | Impacto |
|---|---|---|---|---|
| I1 | `invoice (id) WHERE payment_status = 'OVERDUE'` (o ampliar el predicado de `ix_invoice_payment_status_due_date`, `V91:109-110`, que hoy solo cubre `PENDING` y `PAYMENT_UNDER_REVIEW`) | `findByPaymentStatusWithLines(OVERDUE)` (`InvoiceRepository.java:243`), `findStudentIdsByPaymentStatus` (`:232`), `sumOutstandingAmountByPaymentStatus` y el job nocturno `findOverdueLateFeeOriginIdsNotCoveredUpToAfter` (`:175`, `payment_status='OVERDUE' ... id > :lastId order by id`). El índice de cuenta `ix_invoice_account_open_by_due_date` (`V91:107`) sí incluye OVERDUE pero empieza por `student_current_account_id`, no sirve sin cuenta. El `ix_invoice_status_due_date` de `V78` quedó en la tabla `legacy_invoice` que `V96` dropeó. | Medio-alto (la tabla `invoice` es la que más crece) |
| I2 | `invoice_line (period) WHERE line_number = 1` (o `(invoice_id)` con `period` incluido) | `sumTotalByPeriod` y `sumPaidByPeriod` (`InvoiceRepository.java:263-276`), usadas en el dashboard (`FinancialDashboardReader.java:55`) | `invoice_line` solo tiene índices por `charge_key`, enrollments, `template_id` (`V91:181`, `V96`) y el unique `(invoice_id, line_number)` | Medio |
| I3 | `person (lastname, name)` y `person (lower(dni))` / ver 2.3 | `/students` y `/staff` ordenan por apellido y nombre; `StudentSpecifications.java:66` filtra `lower(dni)` | No encontré índices de `lastname`/`name` ni de `dni` en las migraciones (sí `uk_person_email_normalized`, `V79`; no verifiqué si dni/username tienen unique) | Bajo hoy, medio a escala |
| I4 | `exam_board_registration (program_section_enrollment_id)` y `(course_section_enrollment_id)` | `ExamBoardRegistrationRepository`: `findByProgramSubjectSectionEnrollmentId`, `findByCourseSubjectSectionEnrollmentId`, `countBy...StatusNot` (`/me/exam-board-registrations`, chequeos de inscripción a mesa) | Los únicos índices son `uk_ebr_board_program_enr (exam_board_id, program_section_enrollment_id)` y el de curso (`V19:95,97`): el `exam_board_id` va primero, no sirven para buscar por inscripción | Medio |
| I5 | `exam_board (subject_id, status)` y `(status, exam_date desc)` | `ExamBoardRepository.findBySubjectIdAndStatus`, `findByStatusOrderByExamDateDesc`, `findBySubjectIdAndTermId` (`/me/exam-boards?subjectId=`) | Sin índices en `V19` para `exam_board` | Bajo (tabla chica) |
| I6 | `attendance (id) WHERE status = 'JUSTIFICATION_PENDING'` y análogo para ausencias con motivo de rechazo | `AttendanceJustificationLister.java:32-34`: `findByStatus(JUSTIFICATION_PENDING)` y `findByStatusAndJustificationRejectionReasonIsNotNull(ABSENT)` paginados | Los índices de `attendance` son unique `(enrollment_id, class_date)` (`V19:49,51`); la tabla es la más grande por año y el filtro por `status` hace seq scan; el caso REJECTED filtra sobre `ABSENT`, el estado más frecuente | Medio-alto a escala |
| I7 | `authorization_request (requested_by_id, requested_at desc)` y `(requested_at desc, id desc)` | `AuthorizationRequestSearcher.java:39-41,55-62`: filtro por solicitante (alcance de no-directores) y orden por `requested_at` | `V92` solo crea `(status, expires_on)` | Bajo-medio |
| I8 | `section_schedule_slot (subject_section_id)` y `(course_section_id)` | `findBySubjectSectionId`, `findByCourseSectionId` (`SectionScheduleSlotRepository.java:190-192`), llamadas en loop por sección en `AcademicOfferingCycleReader.java:73,78` y `ApproveCycleService.java:52,61` | `V62:27` solo indexa `(classroom_id, day_of_week)` | Medio (se multiplica con el N+1 de 2.1) |
| I9 | `subject_section (academic_offering_cycle_id)` y `course_section (academic_offering_cycle_id)` | `findByAcademicOfferingCycleId` (`SubjectSectionRepository`, `SectionFinder.java:41`) | `V63` agrega la columna sin índice (solo los unique parciales de ciclo por estado DRAFT/PENDING) | Bajo-medio |
| I10 | `course_section_enrollment (course_enrollment_id)` | `GET /course-enrollments/{id}/section-enrollments` (`CourseSectionEnrollmentController.listByEnrollment`) y `ON DELETE CASCADE` desde `course_enrollment` (`V3`) | `V78:11` indexa solo `course_section_id`; `V177` agregó el análogo del lado programa (`subject_section_enrollment.program_enrollment_id`) pero no el de cursos | Medio |
| I11 | `refresh_token (person_id)` | `RefreshTokenRepository.findByPerson` (`:22`) y `...AndRevokedFalseAndExpiresAtAfter` (`:20`); además `ON DELETE CASCADE` desde `person` (`V8:12`) | `V8` solo tiene unique de `token_hash`; `V192` agrega `parent_id` | Medio (tabla de crecimiento rápido, ver 2.6) |
| I12 | `notification (recipient_id, created_at desc)` (reemplaza a `idx_notification_recipient`) | `findByRecipientIdOrderByCreatedAtDesc` (`NotificationRepository.java:18`), disparado cada 15 s por usuario | `V35:14` solo `(recipient_id)` | Medio |
| I13 | `graduation_request (status)`, `director_approval_request (status)` | `GraduationRequestRepository.findByStatus`, `DirectorApprovalRequestController.list(status)` | `V21` solo tiene `uk_graduation_request_active (program_enrollment_id) WHERE status <> 'REJECTED'` | Bajo |
| I14 | `course_subject (course_id)` | `CourseSubjectRepository.findByCourseIdOrderBySortOrder` (`CourseSubjectController.listByCourse`) | FK de `V1` sin índice; tabla chica | Bajo |
| I15 | `login_attempt (person_id)` | `ON DELETE CASCADE` desde `person` (`V11:12`); solo escritura en uso | Sin índice | Bajo |

### 3.2 Índices redundantes o discutibles

- `ix_invoice_account_document_status (student_current_account_id, document_status)` (`V91:112`) está en gran parte cubierto por `ix_invoice_account_open_by_due_date` y por el índice implícito de las FKs compuestas; revisar con `pg_stat_user_indexes` (`idx_scan = 0`) antes de dropear. No lo pude confirmar sin estadísticas de uso.
- `ix_student_discount_definition (discount_definition_id)` parcial (`V118:43`) y `ix_student_discount_definition_cohort_acquisition (discount_definition_id)` parcial por `origin` (`V137:16`) solapan en la columna; el segundo es un subconjunto del primero cuando el filtro tiene `origin = 'COHORT_ACQUISITION'` (el planner usa el primero y filtra). Candidato a consolidar.
- `ix_payment_allocation_invoice` (`V51`, tabla `payment_allocation`) y `ix_payment_allocation_by_invoice` (`V102`) apuntan a la misma columna en la tabla nueva (la V51 pertenecía a la tabla que `V102` renombró a `legacy_payment_allocation`); verificar que el de `V51` no haya sobrevivido en la tabla nueva.
- `ix_payment_status (status)` (`V104:64`) en `payment` es de baja selectividad (pocos estados); revisar uso.
- `idx_notification_recipient (recipient_id)` pasa a ser redundante si se aplica I12.
- `event_publication_serialized_event_hash_idx` es un índice `hash` sobre el JSON completo del evento (`V90:11`): es el default de Spring Modulith y la tabla se mantiene chica por `completion-mode=delete`; no tocar.
- Los índices `ix_course_enrollment_status` y `ix_program_enrollment_status` (`V78:13-14`) son de baja selectividad (pocos valores de estado); útiles solo si hay un estado raro (ej. `WITHDRAWN`). Revisar uso real.

## 4. Caché, ETag, compresión y bundle

### 4.1 HTTP: compresión, ETag, Cache-Control

- **Sin compresión**: ninguna propiedad `server.compression.*` en `application*.properties` (grep). Si delante no hay un proxy que comprima (en el repo no hay Dockerfile ni nginx/Caddy; no pude verificar el deploy real), cada JSON viaja sin gzip. Los listados de `/students`, `/me/notifications` o `/subjects` comprimen 5-10x. Impacto: alto en costo/beneficio, 2 líneas: `server.compression.enabled=true`, `server.compression.mime-types=application/json`, `server.compression.min-response-size=1024`. Verificar primero con el proxy/infra.
- **Sin ETag ni Cache-Control** en la API: solo `PublicCertificateController.java:26` usa `CacheControl.noStore()`; no hay `ShallowEtagHeaderFilter` ni `@EnableCaching`/`@Cacheable` (grep). Para catálogos casi estáticos (`/programs`, `/courses`, `/subjects`, `/terms`, `/classrooms`, `/holidays`, `/institution/settings`) un `ShallowEtagHeaderFilter` (devuelve 304 sin body) o `Cache-Control: private, max-age=60` ahorra transferencia, aunque no ahorra la query ni el serializado (el ETag shallow igual ejecuta el handler). Impacto: medio.
- Memoria: la decisión vigente es "caché solo si hay medición". Este análisis no midió; el perfil `application-perf.properties` ya habilita `hibernate.generate_statistics` y métricas de Prometheus con percentiles y histograma por endpoint (`management.metrics.distribution...http.server.requests`). Es el punto de partida para medir antes de cachear en servidor.
- Pool Hikari 20 conexiones, `socketTimeout` 300 s y `jakarta.persistence.query.timeout` 60 s (`application.properties:134-142`): una query lenta de dashboard puede mantener tomada una conexión hasta un minuto; no hay timeout por request. Impacto: bajo-medio.

### 4.2 React Query

Ver 1.3: `staleTime` default 0 (`F/api/queryClient.js:7`), solo 11 hooks con `staleTime`, solo 29 usos de `placeholderData`/`keepPreviousData` (los listados con búsqueda server-side como `useAlumnos` sí lo necesitan para no parpadear en cada tecla). No se usan `useInfiniteQuery` ni prefetch en hover. `useQuery(` aparece 197 veces.

### 4.3 Bundle y carga inicial

- Positivo: code splitting por ruta con `lazyPage` (`F/routes/lazyPage.jsx`, 87 llamadas en las `routes.jsx` de cada feature) y `LazyPage.preload`; `manualChunks` en `vite.config.js:41-66` separa `recharts`, `react-vendor`, `query`, `radix`, `icons`, `motion`, `forms`; `recharts` solo se importa desde `F/components/charts/CartesianChart.jsx`, usado por pantallas lazy de billing/aviso; presupuesto de tamaño en `scripts/check-bundle-size.mjs` (entry 450 KB, cualquier chunk 600 KB) vía `npm run build:check`. Fuentes `@fontsource-variable` self-hosted en woff2 (`theme/fonts.css`).
- **`motion` en el camino crítico**: `layouts/RoleShell.jsx:2` y `layouts/PublicLayout.jsx:2` importan `AnimatePresence, motion` de `motion/react` y están en el árbol de `AppRouter`, o sea el chunk `motion` se descarga en el arranque aun para pantallas sin animación significativa. Impacto: medio-bajo (el tamaño del chunk no se midió: no se corrió el build). Fix: `LazyMotion` + `m` con `domAnimation` y `features` async, o transiciones CSS.
- **Service worker precachea todo**: `vite.config.js:31-34` con `injectManifest` y `globPatterns: ['**/*.{js,css,html,svg,png,woff2}']` precachea en la primera instalación **todos** los chunks lazy (incluido `recharts`) y fuentes. Mejora el offline pero cuesta ancho de banda en el primer ingreso móvil. Impacto: medio en conexiones lentas. Fix: precachear solo el shell + las rutas N0/N1 del alumno y el resto con `StaleWhileRevalidate` en runtime.
- `react-compiler` activo (`vite.config.js:27-29`); sin virtualización de listas (no hay `react-window`/`@tanstack/react-virtual`): relevante para `PadronAlumnos`.
- No se midió el tamaño real de los chunks (no se corrió `vite build`); queda como medición pendiente.

## 5. Backlog priorizado (paquetes <= 100k tokens)

Criterio: primero lo barato con efecto transversal, después refactors de lectura acotada. Cada paquete es independiente y tiene su verificación (CI local + prueba puntual).

| Pkg | Contenido | Tamaño | Dependencias / riesgo |
|---|---|---|---|
| P1 | **Config rápida**: `server.compression.*` (verificar proxy), `staleTime` global y por catálogos, `spring.jpa.open-in-view=false` + `default_batch_fetch_size`, dedupe `SeccionAsistencia` (1.2). Correr suite completa. | ~40k | `open-in-view=false` puede romper DTOs con lazy fuera de tx: va en un PR aparte dentro del paquete. |
| P2 | **Migración de índices I1, I2, I4, I6, I8, I10, I11, I12** (una `V###__performance_indexes.sql` con `create index concurrently` si Flyway lo permite fuera de tx; si no, `if not exists`). Mirar último número en `origin/develop` y `origin/master`. | ~50k | Cambio de esquema: ventana de migraciones y cadencia de releases. Sin datos productivos al 9-oct (ver nota del proyecto), riesgo bajo. |
| P3 | **Notificaciones**: `GET /me/notifications/unread-count` + lista paginada (limit 20, `Pageable`), front con conteo cada 30-60 s y lista solo al abrir; índice I12; purga de `notification` vieja. | ~70k | Contrato de API (posible `contract-break`): endpoint nuevo, el viejo se mantiene con límite. |
| P4 | **Padrón de alumnos y personal paginados**: `Pageable` + `Page` en `/students` y `/prospects`, `useAlumnos` con `keepPreviousData`, paginador en `PadronAlumnos`, ajustar `AdministrativoFacturacion` e `InscribirAlumno` (hoy consumen la lista completa). I3 + búsqueda trigram (2.3) si entra en el presupuesto. | ~100k | Alto acople: 3 pantallas consumen el hook. Separar P4a (backend + padrón) y P4b (otras dos pantallas) si se pasa del tope. |
| P5 | **Deudores en SQL**: query agregada paginada para `/debtors/page` y retiro del `/debtors` deprecado; I1; `OpenOnlineInvoicesCounter` con `count`. | ~60k | Facturación: revisar contra el registro de decisiones D-xxx y sumar escenarios de test con dinero. Montos con `Money`/VOs. |
| P6 | **N+1 de ciclos y comprobantes**: `AcademicOfferingCycleReader`/`ApproveCycleService` con carga en lote de slots (I8, I9); `BankTransferReceiptResponseAssembler` con mapas por `invoiceId`; `fetch=LAZY` en las 5 `*StatusChange` y `InvoiceDiscount`. | ~70k | Cambiar `OneToOne` inverso puede requerir ajustar tests de dominio de `Invoice`. |
| P7 | **Retención de datos**: `DataRetentionJob` (refresh_token expirados/revocados, login_attempt, notification_delivery, mp_webhook_received_event, batch_execution_log) con borrado por lotes y `ShedLock`; I11, I15. | ~50k | Definir con el dueño los plazos de retención (auditoría vs. peso). |
| P8 | **Front: arranque y offline**: `LazyMotion`, precache selectivo del SW, medición real de chunks (`build:check` + reporte), `Paginador`/virtualización en `PadronAlumnos` si P4 no la cubre. | ~60k | Tocar el service worker exige probar el flujo offline N0-N2 existente. |
| P9 | **Endpoints agregados por pantalla** para `LegajoAlumno`, `AlumnoMisCarreras` y `AlumnoPagos` (waterfalls de 1.1) o `prefetch` en la ruta. | ~100k | Último: requiere backend + front por pantalla y definir el contrato; conviene hacerlo recién con métricas del perfil `perf` de qué cascadas pesan de verdad. |
| P10 | **Medición**: levantar el perfil `perf` (`application-perf.properties`) con datos demo grandes, `EXPLAIN (ANALYZE, BUFFERS)` de las queries de la sección 3 y `pg_stat_user_indexes` para confirmar o descartar los índices redundantes de 3.2. | ~40k | Es el paso que convierte las estimaciones de esta nota en números; podría ir antes de P2 para priorizar índices. |

Orden sugerido: P10 (corto) -> P1 -> P2 -> P3 -> P5 -> P6 -> P4 -> P7 -> P8 -> P9.

## 6. Lo que no se verificó

- No se midió nada: ni tamaños de chunks, ni planes de ejecución, ni tiempos. Los "impactos" son estimaciones por forma de query.
- El conteo de requests por pantalla es estático y de techo (ver encabezado).
- No se auditó cada paso de los jobs nocturnos de billing ni los `Reader` de `reporting/`; sí `MonthlyInvoiceCandidateFinder`, `InvoiceRepository` y los dashboards.
- No hay evidencia en el repo de cómo se despliega (proxy, compresión, HTTP/2, CDN): la sección 4.1 depende de eso.
- La frecuencia real de refresh de tokens y la rotación en cada refresh no se verificó de punta a punta (solo el repositorio y el TTL de 15 min).
- No revisé `docs/context/*` para ver si hay decisiones previas que contradigan alguna propuesta (por ejemplo sobre caché en servidor).

## 7. Ranking por impacto en la fluidez del front (agregado por pedido de Gabriel, 8-nov)

Foco: backend, endpoints, índices y costo por pantalla. La estrategia de caché local cifrada y de React Query la cubre el otro análisis (PWA/caché): acá solo se señala lo que se solapa. Orden por impacto percibido estimado (sin mediciones).

| # | Qué entorpece | Dónde / evidencia | Pantallas afectadas | Fix (paquete) |
|---|---|---|---|---|
| 1 | **Invalidaciones de prefijo que refetchean la pantalla entera** tras una mutación | `invalidateQueries({ queryKey: ['students'] })` en `useRefunds.js:40,49,58`, `CashPaymentDialog.jsx:134`, `useAuthorizationRequests.js:43`; `['alumnos']` en `useAccionesLegajo.js:14`, `useProspectos.js:69-70`; `['me']` en `useMiPerfil.js:12,77` y `useCatalogo.js:86`; `AuthContext.jsx:87` invalida TODO. Hay 182 `invalidateQueries` en total. Como `LegajoAlumno` y `FinancieroTab` tienen 10-16 queries bajo `['students', id, ...]`, un reembolso o pago recarga las 12-16 juntas (y el padrón completo bajo `['alumnos']`) cuando bastaba actualizar un componente. Con `['me']` pasa igual en las pantallas del alumno. | Legajo, Financiero, Padrón, todo el rol alumno | Invalidar claves exactas (`['students', id, 'refunds']`) o `setQueryData` con la respuesta de la mutación. Coordinar con el análisis de React Query (P1b, ~30k) |
| 2 | **Listas completas sin paginar renderizadas enteras** | `/students` (`StudentController.java:46`, `PadronAlumnos.jsx` sin virtualización), `/me/notifications` (sin límite, cada 15 s), `/prospects`, `/bank-transfer-receipts`, roster e historial de asistencia | Padrón, campana en todas las pantallas, Comprobantes, Tomar asistencia | P3, P4 |
| 3 | **Deudores: carga todas las facturas vencidas con líneas y pagina en memoria** | `DebtorListingReader.java:37`, `FinancialDashboardController.java:51`; sin índice para OVERDUE (I1) | Dashboard financiero | P5 |
| 4 | **Waterfalls y fan-out de requests al abrir** | `LegajoAlumno` (16), `AlumnoMisCarreras` (12, cascada por inscripción y por materia expandida), `AlumnoPagos` y `InscribirAlumno` (3 niveles) | Legajo, Mis carreras, Pagos, Inscribir alumno | P9; mientras tanto cargar por pestaña (solo montar la query de la pestaña activa) |
| 5 | **Requests duplicados** | `SeccionAsistencia.jsx:102-103`: `/attendance` x2 y `/risk` por materia | Mis carreras > Asistencia, Detalle de materia | P1 |
| 6 | **Queries lentas por falta de índice** | I1, I2 (dashboard), I6 (justificaciones), I4 (mesas del alumno), I8/I10 (ciclos, inscripciones a cursos) | Dashboard, Justificaciones, Mesas, Nuevo ciclo | P2 |
| 7 | **N+1 en endpoints de listado** | Ciclos (`AcademicOfferingCycleReader.java:70-80`: ~2 queries por sección), comprobantes (`BankTransferReceiptResponseAssembler.java:122-126`: hasta 3 por fila), `InvoiceLine` OneToOne inverso | Nuevo ciclo / Aprobar ciclo, Comprobantes | P6 |
| 8 | **Payload sin comprimir y sin 304** | Sin `server.compression` ni ETag (sección 4.1); lo más afectado son los JSON grandes de 2 y 3 | Todas, sobre todo móvil | P1 (verificar proxy) |
| 9 | **Polling de notificaciones cada 15 s con payload creciente** | `useNotifications.js:11` | Todas (campana global) | P3 |
| 10 | **Arranque: `motion` en el shell y precache total del SW** | `RoleShell.jsx:2`, `PublicLayout.jsx:2`; `vite.config.js:31-34` | Primer ingreso, móvil | P8 |
| 11 | **Búsqueda de alumnos por seq scan con `unaccent`** | `StudentSpecifications.java:64-67`, debounce 300 ms; hoy bajo, sube con el padrón | Padrón, Facturación, Inscribir alumno | P4 (trigram) |

Librerías pesadas por ruta: solo `recharts` es notoriamente pesada y está aislada en un chunk lazy usado por billing/avisos; `motion` es la única que cae en el camino crítico. No medí tamaños reales (falta `vite build`), así que el ranking de bundle es por estructura, no por KB.

Renders costosos: no se perfiló. Lo único detectable estáticamente es el padrón sin virtualización (punto 2) y `react-compiler` ya activo, que mitiga re-renders por props. Pendiente: un perfil con React Profiler sobre `PadronAlumnos` y `LegajoAlumno` con datos grandes.

Nota de alcance: los puntos 1 y 9 tocan comportamiento de React Query/polling; el análisis de PWA/caché debería decidir `staleTime` y persistencia, y este backlog (P1b, P3) solo cubre invalidación fina y el contrato de endpoints.
