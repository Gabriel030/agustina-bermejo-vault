---
proyecto: agustina-bermejo-app
tipo: análisis (solo lectura)
fecha: 2026-11-08
base: origin/develop 8f1136f08 (14:02 del 8-nov, migraciones hasta V199). La primera versión de esta nota usó un worktree desactualizado (V179); ver la sección 'Actualización' abajo
fuentes: "[[Medición base A0]], [[25-A Rendimiento y robustez]], ADR 0004 (Money/Percentage), migraciones Flyway, entidades JPA"
---

# Análisis: normalización de la base y vistas materializadas (8-nov)

## Actualización sobre origin/develop 8f1136f08 (V199)

La primera pasada se hizo sobre un worktree ~600 commits atrás (V179). Se rehízo contra `origin/develop` 8f1136f08 (extraído con `git archive` a un directorio temporal, 183 archivos de migración, V1 a V199, reaplicados en un `postgres:16-alpine` descartable; el contenedor y el directorio ya fueron eliminados). Esquema actual: **135 tablas** (+9), 0 vistas materializadas, 295 FK, 332 CHECK, 73 UNIQUE, 134 PK, 26 triggers (los mismos, todos de billing). `timestamp` sin zona: 142 columnas; `timestamptz`: 28 (la proporción empeora). Las secciones siguientes conservan el análisis original; esta tabla indica qué cambió.

| Hallazgo | Estado en develop (V199) | Evidencia |
|---|---|---|
| N1 índice parcial `OVERDUE` en `invoice` | **Sigue abierto**: `ix_invoice_payment_status_due_date` solo cubre PENDING y PAYMENT_UNDER_REVIEW | `pg_indexes` sobre el esquema V199 |
| N2 FK sin índice | **Sigue abierto** casi entero (`course_section.term_id`, `course.term_id`, `subject_section.subject_id`, `program_enrollment.program_id`, `invoice_line.price_version_id`, etc.). Ninguna migración V180 a V199 agrega índices de FK. Las FK a `person` sin índice pasaron de 62 a 75. **Se suman 4 nuevas sin índice** en tablas nuevas: `regular_certificate_request.certificate_id`, `.course_enrollment_id`, `.program_enrollment_id` y `regular_student_certificate.request_id` | Consulta a `pg_constraint`/`pg_index` |
| N3 enums sin CHECK | **Empeoró en cantidad, no mejoró**: 86 columnas (antes ~75). Las tablas nuevas no traen CHECK de sus estados: `student_status_change.change_type`, `grade_item_audit.kind/section_kind/grade_item_type`, `section_grade_item_publication.section_kind/grade_item_type`, `regular_certificate_request.kind/channel/outcome`, `regular_student_certificate.kind/status/issue_channel`. Las académicas viejas (`attendance.status`, `course.status`, etc.) siguen igual. `invoice_issuing_reason_check` sí se amplió (V199 agrega `ENROLLMENT_FEE_ADVANCE`) | Consulta a `pg_constraint` por columna; V199 |
| N4 doble fuente del precio | **Sigue**: `program.price`, `program.enrollment_fee_amount` y `course.price` existen; `ProgramService.java:66` llama `program.changeRecurringFee` y `CourseService.java:79` llama `adjustOfferingPrice`. **Novedad**: V199 agrega `price_version.applies_to_lective_year` (CHECK entre 2000 y 2200, único parcial `uk_price_version_lective_year` para SCHEDULED, y `uk_price_version_effective_date` ahora excluye las versiones por año). Es un avance hacia precio por ciclo lectivo, pero convive con las columnas viejas | `information_schema`; V199 |
| N5 FK ausentes | **Siguen**: `annual_upfront_request` no tiene FK a `payment`; `invoice_line.template_id` sigue sin FK | `pg_constraint` |
| N6 tabla sin PK | **Sigue**: `section_modification_proposal_slot` | `pg_class` |
| N7 `login_attempt` | **Sigue** write-only, sin índice más que la PK; ahora la escritura está en `LoginService.java:109` | `pg_indexes`; `git grep` en develop |
| N8 legado en `institution` | **Sigue** (`sms_*`, `facebook`, `tweeter`, `pref_*`). Se agregan columnas nuevas legítimas: `justification_deadline_business_days`, `evaluation_config_due_days`, `announcement_email_enabled` (V186/V187) y existe además la tabla nueva `institute_setting` (V193): hay dos lugares para configuración del instituto (ver N14) | `information_schema` |
| N9 `billing_period` | **Sigue** la tabla | `information_schema` |
| N10 `countOccupiedSeats` con `.size()` | **Sigue**: `SubjectSectionEnrollmentService.java:292-296` | `git grep` en develop |
| Retención | **Sigue** solo `IdempotencyRecordCleanupJob`; no apareció ningún otro job de retención. `event_publication` ganó columnas de Modulith 2 (`status`, `completion_attempts`, `last_resubmission_date`, V190) | `git grep`; V190 |
| `debtors` | **Cambió**: ahora `ListDebtorsService` delega en `DebtorListingReader` y existe `GET /financial-dashboard/debtors/page` (`FinancialDashboardController.java:45`). **No re-medí** si se eliminó el N+1; hay que repetir la medición de A0 | `git grep` |
| Dashboard | Se movió: `FinancialDashboardReader.java:45,54-55` (antes `GetFinancialDashboardService`); los agregados siguen en `InvoiceRepository.java:232,255,263`. Sin `@EnableCaching` ni `@Cacheable` en develop (solo existe `ReminderContentTermsCache`) | `git grep` |
| Refs de código | Siguen existiendo en develop: `AccountConsistencyCheck.java`, `CollectionsDailySnapshotStore.java`, `OverdueContactQuery.java`, `YearBillingTerms.java` (además apareció `planning/domain/LectiveYearBillingTerms.java`), `AttendanceRepository.java` (ahora `countsByProgramEnrollment` en :38 y `countsByCourseEnrollment` en :48). **Los números de línea de las secciones siguientes corresponden al worktree viejo y pueden haberse corrido unas líneas**; los archivos existen | `git ls-tree` |

### Hallazgos nuevos en las tablas de V180 a V199

| # | Hallazgo | Evidencia | Clasificación |
|---|---|---|---|
| D1 | **Tres tablas de certificados con la misma forma**: `certificate_issuance` (vieja), `graduation_certificate` (V183) y `regular_student_certificate` (V191). Comparten `program_enrollment_id`/`course_enrollment_id` (XOR de carrera o curso), `student_id`, `status`, `code` único, `issued_at`, `issued_by_id`, y un único parcial `... where status='VALID'` por inscripción. Falta confirmar si `certificate_issuance` sigue en uso o quedó superada | Columnas e índices en `pg_indexes` | Aceptable por ahora (los certificados tienen ciclos de vida distintos: egreso con `snapshot jsonb` y `pdf_sha256`, regularidad con `expires_at`); revisar si `certificate_issuance` es legado |
| D2 | `regular_certificate_request.reasons` es `jsonb` (motivos de rechazo) y `graduation_certificate.snapshot` es `jsonb` | Columnas | Intencional el snapshot (documento congelado); aceptable `reasons` |
| D3 | `grade_item_audit` y `section_grade_item_publication` usan `(section_kind, section_id)` como referencia polimórfica **sin FK** y sin CHECK sobre `section_kind` | Columnas; índice `ix_grade_item_audit_section` | Aceptable por polimórfica (programa vs curso), pero hace falta CHECK de `section_kind` y `grade_item_type` |
| D4 | `grade_item_audit` crece una fila por cambio de nota; sin retención y, al ser auditoría académica, no debería borrarse | V188, V196 | Sin acción; contarla entre las tablas append-only |
| D5 | `student_status_change` (V182) es una tabla de auditoría más, con `occurred_at` y `change_type` sin CHECK; suma al patrón heterogéneo de auditorías (N12) | Columnas | Aceptable |
| D6 | Datos del tutor y contacto de emergencia en `student` (columnas `guardian_*` y `emergency_contact_*`, V185) en lugar de tabla propia | `information_schema` | Aceptable (1 tutor por alumno); pasaría a "arreglar" si se necesitan varios contactos o si estos datos deben consultarse por separado |
| D7 | `institute_setting` (V193, `code` + `enabled`, con `institute_setting_change_log`) repite el diseño de `platform_feature` + `feature_change_log`; mientras tanto `institution` guarda otros flags en columnas (`announcement_email_enabled`) | Columnas | Aceptable; conviene decidir un único lugar para ajustes del instituto |
| D8 | `annual_upfront_terms_version` (V195): textos versionados de condiciones, con `published_by_person_id`; `annual_upfront_request` ya guarda `accepted_terms_text` y `accepted_terms_version` (copia congelada del texto aceptado) | V195; columnas de V153 | Intencional (prueba de lo aceptado) |
| D9 | `refresh_token` ganó rotación con ventana de gracia (`rotated_at`, `rotated_user_agent_hash`, `grace_used`, `parent_id`, V192): los tokens rotados quedan en la tabla y no hay job que los depure | V192 | Refuerza la prioridad de retención (DB-4) |
| D10 | `mp_webhook_received_event` ahora tiene único parcial por `x_request_id` (V189) | V189 | Mejora: idempotencia del webhook |
| D11 | `holiday` pasó a tener `name` y `type` además de `description` (V180): dos columnas de texto para lo mismo | `information_schema` | Aceptable; revisar si `description` quedó duplicada con `name` |

### Impacto en el backlog

- **Sin cambios**: DB-1 (índices; sumar las 4 FK nuevas de certificados de regularidad), DB-2, DB-3, DB-4 (ahora incluye depurar `refresh_token` rotados), DB-7, DB-8.
- **DB-3** debe incluir la re-medición de `/financial-dashboard/debtors` y de `/debtors/page`, porque cambió la implementación.
- **DB-5/DB-6** crecen: hay ~11 columnas nuevas sin CHECK en las tablas de V182 a V191; conviene agregarles el CHECK en el mismo paquete y exigirlo como regla para tablas nuevas (DB-11).
- **DB-9** debe partir de `price_version.applies_to_lective_year` (V199): la decisión sobre `program.price`/`course.price` ahora está ligada al precio por ciclo lectivo.
- **Nuevo DB-13** (~30k, baja): confirmar si `certificate_issuance` es legado frente a `graduation_certificate` y `regular_student_certificate`, y unificar la configuración del instituto (`institution` vs `institute_setting`).
- Lo concluido sobre vistas materializadas, particionado y archivado **no cambia**: el esquema nuevo suma tablas de documentos y auditoría de bajo volumen, y no hay ninguna vista materializada.

## 0 (primera pasada, sobre V179). Cómo se hizo y qué corregir del encargo

- No se tocó el repo. Para ver el esquema real (y no reconstruirlo a ojo desde 163 archivos) se levantó un `postgres:16-alpine` descartable en Docker, se aplicaron todas las migraciones en orden con `psql -1` (una transacción por archivo, como Flyway) y se consultó el catálogo (`pg_constraint`, `pg_index`, `information_schema`). El contenedor ya fue eliminado.
- **La última migración es V179, no V199.** Son 163 archivos con huecos de numeración (no existen V61, V71 a V74, V100, V108, V175, entre otros). Coincide con la spec 25-A ("Última migración en origin/develop: V179").
- Esquema resultante: **126 tablas**, 0 vistas, 0 vistas materializadas, 269 FK, 319 CHECK, 69 UNIQUE, 125 PK (una tabla sin PK), 26 triggers (todos de billing).
- Los números de rendimiento no son míos: salen de [[Medición base A0]] (seed de 650 alumnos, 6.500 facturas, 31.200 asistencias; máquina cargada, valores pesimistas). Donde estimo crecimiento lo digo como estimación.
- No se verificó: el cuerpo de cada trigger, ni datos reales de producción (no hay: "todo es local/demo"), ni el comportamiento de `REFRESH MATERIALIZED VIEW` en este esquema (no existe ninguna).

## 1. Esquema actual por módulo

Convenciones observadas: PK `id bigint generated by default as identity`; `version` para locking optimista en las entidades mutables; montos `numeric(12,2)` con una columna `<monto>_currency` al lado (VO `Money`, ADR 0004); estados como `varchar` (no enum nativo de Postgres).

| Módulo | Tablas (núcleo) | Relaciones y claves relevantes |
|---|---|---|
| Identidad | `person`, `address` (1:1), `role`, `person_role`, `student`, `instructor`, `institution`, `student_document`, `refresh_token`, `password_reset_token`, `email_verification_token`, `login_attempt`, `identity_contact_change_log` | `person` único por `email` (y `lower(email)`), `username`, `google_subject_id`, `(document_type, dni)`; `student.person_id` e `instructor.person_id` únicos (herencia por composición) |
| Estructura académica | `term`, `program`, `subject`, `program_subject` (+`_prerequisite`, `_corequisite`), `elective_group`, `program_elective_group`, `course`, `course_subject` (+`_prerequisite`), `classroom`, `shift_range`, `holiday`, `evaluation_scheme`, `academic_offering_cycle`, `section_code_counter` | Dos jerarquías paralelas: carrera (`program` > `program_subject` > `subject_section`) y curso (`course` > `course_subject` > `course_section`) |
| Comisiones | `subject_section` (+`_instructor`), `course_section` (+`_instructor`), `section_schedule_slot`, `section_evaluation_config`, `section_modification_proposal` (+`_slot`), `class_session` | Slots y sesiones apuntan a una u otra comisión con CHECK XOR |
| Inscripciones | `program_enrollment`, `course_enrollment`, `subject_section_enrollment`, `course_section_enrollment`, `program_enrollment_application`, `course_enrollment_application`, `director_approval_request`, `graduation_request`, `certificate_issuance`, `enrollment_fee_exemption`, `enrollment_payment_standing` (+`_status_change`), `post_withdrawal_summary` | Únicos `(student_id, program_section_id)` y `(student_id, course_section_id)`; `enrollment_payment_standing` apunta a programa o curso (XOR) |
| Evaluación y asistencia | `grade_item`, `exam_board` (+`_instructor`, `_registration`), `attendance`, `attendance_change_request`, `attendance_correction` | `attendance` único parcial por `(inscripción, class_date)` en cada jerarquía |
| Facturación (núcleo) | `student_current_account`, `current_account_entry` (libro mayor), `invoice`, `invoice_line`, `invoice_discount`, `invoice_status_change`, `credit_note` (+`_line`), `payment`, `payment_status_change`, `payment_allocation` (+`_source`), `payment_checkout_item`, `refund` (+`_status_change`), `chargeback`, `late_fee_charge` (+`_correction`), `bank_transfer_receipt`, `annual_upfront_request` | FK compuestas `(cuenta, moneda)` y `(factura, cuenta)` para que moneda y cuenta no puedan divergir; 26 triggers (append-only, inmutabilidad al emitir, consistencia de asignaciones) |
| Facturación (configuración) | `configuration_version` (+`_status_change`), `price`, `price_version` (+`_status_change`), `discount_definition` (+`_status_change`), `student_discount` (+`_status_change`), `payment_plan_option`, `payment_plan_selection`, `program_cohort`, `program_year_billing_template`, `authorization_request` (+`_status_change`, `_invoice`), `payment_gateway_config` (+`_change`), `billing_period`, `billing_configuration_alert` | Configuración versionada con vigencia y estados; `configuration_version` tiene un CHECK que ata `scope` con qué columnas de alcance deben ser null |
| Facturación (operación) | `nightly_billing_run`, `billing_run`, `billing_run_item`, `monthly_invoice_run` (+`_item`, `_item_attempt`, `_simulation_line`, `_simulation_alert`), `collection_reminder`, `collection_reminder_run`, `collections_daily_snapshot`, `idempotency_record`, `mp_webhook_received_event`, `processed_effect` | Ya existe una tabla de resumen nocturna: `collections_daily_snapshot` |
| Comunicación | `notification`, `notification_delivery`, `notification_preference`, `announcement`, `announcement_recipient` | `notification_delivery` es la cola de mails (único `(dedup_key, channel)`) |
| Plataforma/infra | `platform_feature`, `feature_change_log`, `platform_provisioning_log`, `batch_execution_log`, `shedlock`, `event_publication` (+`_attempt`, `_dead_letter`) | Outbox de Modulith con `completion-mode=delete` (`application.properties:180`) |

## 2. Normalización

Clasificación: **Arreglar** (deuda real con costo concreto), **Aceptable** (imperfecto pero sin costo hoy), **Intencional** (desnormalización deliberada, protegida por constraints).

### 2.1 Intencional (no tocar)

| Caso | Evidencia | Por qué está bien |
|---|---|---|
| Totales derivados en `invoice` (`lines_total`, `discounts_total`, `total`, `paid_amount`, `credited_amount`, `outstanding_amount`) | CHECK `ck_invoice_total_formula` (`total = lines_total - discounts_total`) y `ck_invoice_outstanding_formula` (`outstanding = total - paid - credited`), más CHECK de coherencia con `payment_status` | El dato derivado no puede divergir de sus componentes ni por un bug de la app |
| Una columna `*_currency` por cada monto | `ck_invoice_amount_currencies` fuerza que todas valgan lo mismo que `invoice.currency`; ADR 0004 | Ocupa más ancho de fila pero impide mezclar monedas |
| `student_current_account.balance_*`, `unallocated_credit_amount`, `last_entry_sequence` y `current_account_entry.running_balance_*` | `AccountConsistencyCheck.java:8-17` (`BALANCE_DIFFERS_FROM_ENTRIES`) recalcula el saldo desde las entradas en la corrida nocturna; `trg_current_account_entry_append_only` | Es un libro mayor con saldo corrido: lectura O(1), y una reconciliación nocturna detecta cualquier deriva |
| Datos congelados al emitir: `invoice.student_snapshot`, `credit_note.recipient_snapshot`, `credit_note.invoice_number`, `invoice_line.concept/period/list_amount`, `invoice_discount.calculation`, campos de `student_discount` copiados de `discount_definition` | `ck_invoice_issued_fields_present`, `trg_invoice_line_immutable_when_issued`, `trg_invoice_discount_immutable_when_issued` | Un documento fiscal no debe cambiar si cambia el alumno o el precio |
| `payment.refunded_amount`, `invoice_line.credited_amount` | CHECK no negativos (V88) | Acumulados protegidos por constraint |
| Tablas `*_status_change` (9) con triggers append-only | `trg_*_status_change_append_only` | Auditoría con FK real al agregado (mejor que una tabla genérica de auditoría) |
| `configuration_version.config_values jsonb` con `YearBillingTerms` (13 campos) | El record valida en su constructor (`YearBillingTerms.java:9-30`); el CHECK de `scope` ata alcance y columnas; SQL solo mira adentro en `LateFeeChargeRepository.java:28,31` (`gracePeriodDays`) | Configuración versionada y polimórfica por `scope`; hacer una tabla por tema multiplicaría tablas y flujos de aprobación. Costo conocido: cambios de forma requieren cirugía jsonb (V107, V111, V168) |
| `announcement_recipient` (audiencia materializada) y `collections_daily_snapshot` | V141; `CollectionsDailySnapshotStore.java:27-35` | Foto histórica que no se puede recalcular (la mora "a fin de mes" depende de la fecha) |
| `charge_key` + índice único parcial `uk_invoice_line_charge_key` | Índice único con `charge_key_released_at is null` | Idempotencia de cargos: evita facturar dos veces lo mismo |

### 2.2 Aceptable

| Caso | Evidencia | Nota |
|---|---|---|
| Dos jerarquías paralelas programa/curso con CHECK XOR | 9 tablas: `attendance`, `class_session`, `grade_item`, `exam_board`, `exam_board_registration`, `announcement`, `section_schedule_slot`, `payment_plan_option`/`payment_plan_selection`, `price`, `enrollment_payment_standing` (CHECKs `num_nonnulls(...)=1` o XOR) | La integridad está garantizada. Costo: consultas duplicadas (`AttendanceRepository.java:31-69` tiene un par por jerarquía) y `subject_section`/`course_section` con ~14 columnas en común. Unificar es un refactor grande sin bug que lo justifique |
| `timestamp without time zone` en 123 columnas vs `timestamptz` en 27 | Consulta a `information_schema.columns` | Mezcla incluso dentro de billing (`invoice` usa `timestamp`; `configuration_version` usa `timestamptz`). Hoy sin consecuencias: instituto único en Argentina, zona fija en `app.timezone`. Pasaría a "arreglar" si se vende a institutos de otra zona |
| `address` 1:1 con `person` | `person_address_id_key` único, `address_id` NOT NULL | Un join de más; sin costo real |
| Auditorías con formas distintas | `payment_gateway_config_change` guarda `*_before/*_after` por campo; `feature_change_log` guarda `before_json/after_json` en `text`; el resto usa `from_status/to_status` | Heterogéneas pero cada una cumple. Alinear nombres en código nuevo (ver 2.3, ítem naming) |
| `bank_transfer_receipt` (monto, fecha y nº de operación declarados) y `payment.method_details` (mismas claves) | `V130:35` crea `uk_payment_bank_transfer_duplicate` sobre `method_details ->> 'operationNumber'`, `'transferDate'` y `amount` | Lo declarado vs lo confirmado. La clave de deduplicación de negocio vive en jsonb: funciona, pero un typo en la clave del jsonb desactiva la protección sin error |
| `notification` (in-app) y `notification_delivery` (mail) | Tablas separadas, ambas con `related_entity_type/id` sin FK | Polimórfico por diseño; sin FK es inevitable |
| `monthly_invoice_run_item.invoice_ids` (array) | `information_schema` tipo ARRAY | Vínculo a facturas sin FK; aceptable porque es bitácora de la corrida |

### 2.3 Arreglar

| # | Hallazgo | Evidencia | Prioridad |
|---|---|---|---|
| N1 | **Falta índice parcial para `payment_status='OVERDUE'`**: las facturas vencidas, justo las que importan, hacen Seq Scan. `ix_invoice_payment_status_due_date` solo cubre `PENDING` y `PAYMENT_UNDER_REVIEW`. Lo usan `findStudentIdsByPaymentStatus` (`InvoiceRepository.java:209-212`), `sumOutstandingAmountByPaymentStatus` (`:231-234`) y `findByPaymentStatusWithLines` | Definición del índice en el esquema aplicado; A0 sección Índices; sigue abierto en 25-A sección 0 | Alta |
| N2 | **FK sin índice** (sin ningún índice que arranque por esa columna, excluyendo las 62 FK a `person` de auditoría). Relevantes por lectura: `course_section.term_id`, `course_section.course_subject_id`, `course_section.evaluation_scheme_id`, `course.term_id`, `course_subject.course_id`, `subject_section.subject_id`, `program_enrollment.program_id`, `program_enrollment.program_cohort_id`, `invoice_line.price_version_id`, `invoice_line.subject_id`, `certificate_issuance.program_enrollment_id`, `payment_plan_selection.program_enrollment_id/course_enrollment_id`, `attendance_change_request.attendance_id`, `grade_item.exam_board_id`, `exam_board_registration.*_section_enrollment_id`, `course_section_enrollment.course_enrollment_id`, `section_schedule_slot.*_section_id`, `student_document.student_id`, `student.institution_id`, `program_subject.subject_id`. V177 arregló solo `subject_section(term_id)` y `subject_section_enrollment(program_enrollment_id)`; **su gemelo `course_section(term_id)` quedó sin índice** | Consulta contra `pg_constraint`/`pg_index` sobre el esquema aplicado. La heurística exige que el índice empiece por la primera columna de la FK; las FK compuestas se evaluaron por su primera columna | Alta para lecturas; media para borrados |
| N3 | **Enums como texto sin CHECK**: ~75 columnas `varchar` con estados/tipos sin constraint (billing sí las tiene: `invoice_document_status_check`, etc.). Ejemplos: `attendance.status`, `course.status`, `course_section.status`, `subject_section.status`, `subject_section_enrollment.status`, `course_section_enrollment.status`, `program.status`, `program_subject.category`, `term.status`, `person.status`, `student.onboarding_status`, `grade_item.type`, `exam_board.status`, `announcement.status`, `notification.type`, `billing_run.step`, y todas las columnas `from_status/to_status/event` de las tablas `*_status_change` | Consulta a `pg_constraint` por columna; tablas `invoice`, `payment`, `student_discount`, `discount_definition` sí tienen | Media |
| N4 | **Doble fuente de verdad del precio**: `program.price` / `program.enrollment_fee_amount` y `course.price` (`numeric(38,2)`, tipo distinto al resto) conviven con `price`/`price_version`. `ProgramService.java:66-67` escribe ambos al cambiar la cuota; `ProgramController.java:88` devuelve `enrollmentFeeAsMoney()` dos veces | Código citado | Alta en riesgo, requiere decisión (toca plata) |
| N5 | **FK ausentes**: `annual_upfront_request.payment_id` (`V153:9`, sin `references`), `invoice_line.template_id` (V86 creó FK en `invoice.template_id`; la columna actual de `invoice_line` no tiene), `payment_allocation_source.payment_id` y `credit_note_id` (parcialmente cubiertas por la FK compuesta a `credit_entry_id`; no se verificó el cuerpo del trigger `trg_payment_allocation_source_consistent`) | Consulta de columnas `*_id bigint` sin FK. Las demás (`billing_run_item.subject_id`, `notification*.related_entity_id`, `collections_daily_snapshot.program_id/course_id`, `monthly_invoice_*.enrollment_id/offering_id`) son polimórficas o de bitácora: aceptables | Media |
| N6 | `section_modification_proposal_slot` es la única tabla sin PK | Consulta a `pg_constraint` | Baja |
| N7 | **`login_attempt` es write-only**: `LoginService.java:102` la escribe, `LoginAttemptRepository` no tiene ninguna consulta, la tabla no tiene más índice que la PK ni job de borrado | Búsqueda de usos; `pg_indexes` | Media (crece sin límite sin aportar nada) |
| N8 | **Columnas legado en `institution`**: `sms_password`, `sms_usuario`, `sms_url`, `facebook`, `tweeter`, `pref_asignar_curso`, `pref_calendario`, `pref_notas` (nombres en castellano; una contraseña en texto plano). Una búsqueda por getters no encontró lecturas en el código. Confirmar antes de borrar | Columnas en `information_schema`; búsqueda por `getSms*`/`getFacebook` sin resultados | Media (seguridad) |
| N9 | **`billing_period`** (start_day, end_day): hay CRUD (`BillingPeriodController`, `CreateBillingPeriodService`) pero no se encontró un consumidor de esa tabla en la lógica de emisión. Verificar si el motor v2 la usa antes de decidir | Búsqueda de usos | Baja |
| N10 | `countOccupiedSeats` carga todas las inscripciones y hace `.size()` en lugar de un `COUNT` | `SubjectSectionEnrollmentService.java:292-297` | Media (corre bajo el lock de inscripción) |
| N11 | `AdmissionEnrollmentStalledNotifier.java:26` consulta `event_publication.serialized_event::jsonb ->> 'invoiceId'`: acopla una consulta de negocio al payload serializado del outbox, sin índice | Código citado | Baja |
| N12 | **Naming inconsistente**: (a) actor: `created_by` / `decided_by` (`academic_offering_cycle`) vs `created_by_id` vs `registered_by_person_id`; (b) `_by_id` apunta a `instructor` en `attendance.recorded_by_id` y `class_session.created_by_id` pero a `person` en `announcement.created_by_id`; (c) timestamp de evento `changed_at` vs `occurred_at` vs `recorded_at`; (d) FK `subject_section_enrollment.program_section_id` apunta a la tabla renombrada `subject_section` (V20); (e) `exam_board.subject_id` vs `course_subject_id`; (f) valor `CONFIRMADO` en español (`StudentOnboardingStatus.java:8`) | Esquema y código citados | Baja: renombrar es caro; fijar convención para código nuevo |
| N13 | `course_enrollment_application.section_overrides` es `text` con JSON; `feature_change_log.before_json/after_json` también `text` | `information_schema` | Baja |

Nota sobre índices redundantes: una consulta de prefijo/duplicado exacto sobre `pg_index` no devolvió resultados. Es una heurística, no una auditoría de uso real (no hay `pg_stat_user_indexes` de producción).

## 3. Vistas materializadas y read models

### 3.1 Punto de partida: lo medido dice que el problema no son los agregados

Según [[Medición base A0]] (6.500 facturas):
- Los 4 agregados del dashboard cuestan 14,6 a 16,6 ms promedio cada uno (`pg_stat_statements`); `/financial-dashboard` tiene p95 27 ms secuencial y 635 ms con 20 hilos.
- "Ninguna consulta individual es lenta (todas por debajo de 100 ms): el problema es la cantidad de queries por request." El grueso era N+1 (ya resuelto en `/students`, `/staff`, `/me/section-enrollments`, `attendance-summary` por PERF-1); queda `/financial-dashboard/debtors` (2.607 queries, p50 3,2 s).
- La decisión vigente es "caché solo con medición" y el gate de 25-A es p95 > 300 ms, o > 20 queries, o `hikaricp.connections.pending` > 0 sostenido.
- Con crecimiento lineal, 10 veces el volumen llevaría esos agregados a unos 150 ms cada uno (extrapolación mía, no medición).

### 3.2 Inventario de consultas agregadas

| Consulta | Dónde | Costo conocido | Veredicto |
|---|---|---|---|
| Dashboard del Director: deuda vencida por moneda, proyectado y cobrado del mes, alumnos al día/en deuda | `GetFinancialDashboardService.java:44-60`, `InvoiceRepository.java:209-250` | 7 queries, p95 27 ms | Arreglar el índice OVERDUE (N1) y medir. Cachear solo si el gate lo dispara |
| Lista de deudores | `ListDebtorsService.java:39` | 2.607 queries, 3,2 s | Problema de N+1 y falta de paginación, no de agregación: resolver con SQL por lotes (25-A P1). No materializar |
| Tablero mensual de facturación (8 paneles): emitidas, mora cobrada, descuentos, puntualidad, vencidas detectadas, recibos, salud nocturna, cambios de estado | `billing/reporting/service/*MetricQuery.java` (`group by` mensual sobre `invoice`, `invoice_line`, `credit_note`, `payment_allocation`, `invoice_status_change`, `notification_delivery`) | **No medido** en A0 | Candidato a resumen mensual de meses cerrados (3.4), pero primero medir con volumen de años |
| Stock de mora por tramos | `CollectionsStockMetricQuery` lee `collections_daily_snapshot` | Ya es read model | Hecho. Es el patrón a imitar |
| Contactos con mora (lista para cobranza y recordatorios) | `OverdueContactQuery.java:22-36` (agrega facturas vencidas por alumno y moneda con `not exists` sobre recibos) | No medido | Se beneficia del índice OVERDUE. No materializar: decide a quién se le escribe, necesita el dato exacto de la fecha de corte |
| Conciliación nocturna de cuentas | `AccountConsistencyCheck.java` (subconsultas correlacionadas por cuenta sobre `current_account_entry`) | Corre de noche | Ya soporta acotar por cuentas (`@ACCOUNTS@`); si crece, hacerla incremental por cuentas tocadas. No es un read model |
| Estado de cuenta del alumno / facturas por inscripción | `billing-overview` p95 39 ms, 14 queries | Sano | El libro mayor con `running_balance` ya es el read model |
| Asistencia acumulada, reporte de ausencias, resumen de riesgo | `AttendanceRepository.java:31-100` (todas acotadas por sección o por lote de inscripciones, apoyadas en `uk_attendance_*`) | `absence-report` p95 22-64 ms; 31.200 filas | No materializar. Un contador denormalizado de asistencias afecta la regularidad del alumno, que a su vez dispara suspensión de facturación: riesgo sin beneficio medido |
| Ocupación por comisión | `SubjectSectionEnrollmentService.java:275,288,292` (cupo al inscribir) | Se consulta bajo lock | **No materializar nunca**: es el invariante de cupo (hay `SectionEnrollmentConcurrencyIT`). Solo cambiar a `COUNT` (N10). Para mostrar cupos en listados, `COUNT ... GROUP BY section` en vivo |
| Promedios y notas | `GradeItemService`, `EvaluationScheme` (se calcula en Java por inscripción) | `grade-grid` p95 77 ms | No es consulta agregada de BD; sin acción |
| Métricas de recordatorios | `CollectionReminderMetricQuery.java:60` (`group by` sobre `notification_delivery`) | No medido | Depende de la retención de esa tabla (sección 4) |

### 3.3 Opciones comparadas

| Opción | Costo de refresco | Frescura | Riesgo con la plata | Fricción con este repo |
|---|---|---|---|---|
| **Vista materializada de Postgres** (`REFRESH MATERIALIZED VIEW [CONCURRENTLY]`) | Recalcula toda la consulta en cada refresco, sin importar cuánto cambió; `CONCURRENTLY` exige índice único y duplica trabajo temporal | Tan fresca como el último refresco; entre refrescos puede mostrar montos viejos | Medio: si un monto se muestra desactualizado y alguien decide con él | Alta: toda migración que cambie el tipo o elimine una columna referenciada obliga a dropear y recrear la vista; billing migra seguido (V81, V88, V93, V96, V103 tocaron tipos y tablas). Hibernate `validate` no la ve, así que habría que probarla aparte |
| **Tabla de resumen mantenida por la corrida nocturna** (patrón `collections_daily_snapshot`: lock advisory, `delete` + `insert` en una transacción, `CollectionsDailySnapshotStore.java:27-35`) | Proporcional al trabajo del día; lo calcula una vez | Fresca "al cierre de ayer"; el dato de hoy se completa en vivo | Bajo si solo se resumen meses/días cerrados sobre datos append-only | Baja: ya hay paso en la corrida, store, idempotencia y alerta si no corre |
| **Resumen mantenido por eventos** (Modulith/outbox actualiza contadores al pagar o emitir) | Muy barato por evento | Casi inmediata | **Alto**: un evento perdido o duplicado deja un total mal sin que nada lo note, salvo una reconciliación. Hay `processed_effect` e idempotencia, pero sumaría otra superficie de bugs de plata | Media-alta |
| **Caché con TTL** (Caffeine) | Cero en BD | TTL de 30 a 60 s | Bajo si solo alimenta pantallas, con "calculado a las HH:MM" visible, y nunca decisiones (mora, suspensión, asignación de pagos) | Baja, pero hoy no hay `@EnableCaching`; la decisión del 28-oct pide medición antes |

### 3.4 Recomendación

1. **Hoy: no crear ninguna vista materializada.** Ni los datos (6.500 facturas) ni las mediciones lo justifican, y la fricción con las migraciones de billing es real.
2. **Primero lo barato**: índice OVERDUE (N1), eliminar el N+1 de `debtors` y paginarlo, `COUNT` de cupos (N10), medir de nuevo con `perf/seed.sql` ampliado.
3. **Si el gate de 25-A se dispara en el dashboard**: caché con TTL corto solo en `GET /financial-dashboard`, con la hora de cálculo en la respuesta. Nunca en `OverdueContactQuery`, nunca en consultas que decidan estados.
4. **Tablero mensual (8 paneles)**: tras medir con varios años de datos sintéticos, si supera el gate, crear una tabla `billing_monthly_summary` (mes, panel, moneda, programa, curso, valores) que la corrida nocturna completa **solo para meses cerrados**. Es seguro porque las fuentes son append-only (triggers `*_append_only`, `trg_invoice_line_immutable_when_issued`). Obligatorio: una verificación tipo `AccountConsistencyCheck` que recalcule los meses cerrados en vivo y alerte si difieren. El mes en curso se sigue calculando en vivo.
5. **Descartado**: actualizar totales por eventos y materializar cualquier cosa que alimente decisiones (cupos, regularidad, mora, asignación de pagos).
6. Regla para toda propuesta de esta sección: ningún monto que mueva dinero o cambie un estado de cuenta sale de un read model; solo se leen del libro mayor y de las facturas.

## 4. Crecimiento, retención, particionado y archivado

### 4.1 Qué crece y a qué ritmo (estimaciones con supuestos explícitos)

Supuesto: 650 alumnos (como el seed de A0), unas 12 facturas por alumno por año y una línea por factura (A0: 6.500 facturas con 6.500 líneas). Son estimaciones mías.

| Tabla | Tipo de dato | Crecimiento estimado | Retención actual |
|---|---|---|---|
| `invoice`, `invoice_line`, `invoice_discount` | Documento fiscal | ~8.000 por año | Ninguna: no debe borrarse |
| `current_account_entry`, `payment_allocation(_source)`, `payment`, `invoice_status_change`, otras `*_status_change` | Libro mayor y auditoría append-only | Del orden de 2 a 4 filas por factura por año | Ninguna: triggers append-only |
| `billing_run` | 8 pasos por noche (8 clases `*BillingRunStep` en `run/operation`) | ~2.900 por año | Ninguna |
| `billing_run_item` | Solo `SKIPPED` y `FAILED` (`BillingRunItemStatus.java`), único por `(run, tipo, sujeto)` | Un registro por sujeto retenido por noche (ej. 50 retenidos x 365 = ~18.000 por año) | Ninguna; `NightlyHealthMetricQuery.java:103-106` cuenta estos ítems en las métricas |
| `login_attempt` | Log de intentos | Uno por login | **Ninguna, sin índice, nadie la lee** (N7) |
| `notification`, `notification_delivery` | Notificaciones y cola de mails | Por evento y por recordatorio | **Ninguna** (la única limpieza de `notification` es de no leídas por entidad, `NotificationRepository.java:18`) |
| `collection_reminder` | Una fila por alumno por día con algo para enviar o suprimir | Hasta ~365 x alumnos en mora | Ninguna |
| `batch_execution_log`, `mp_webhook_received_event`, `refresh_token`, `password_reset_token`, `email_verification_token` | Operativas | Lineal con el uso | Ninguna |
| `idempotency_record` | Idempotencia | Acotada | **Sí**: `IdempotencyRecordCleanupJob.java:19-22` (diaria 03:30, con ShedLock) |
| `event_publication` | Outbox | Acotada | **Sí**: `completion-mode=delete` y dead letter propio |

Solo `idempotency_record` y el outbox tienen retención. Ninguna otra tabla de la lista tiene un job de borrado (búsqueda de `delete from`/`retention`/`purge` en `src/main`).

### 4.2 Particionado: no corresponde todavía

- Las tablas más grandes del libro mayor rondan decenas de miles de filas por año; a 10 años serían cientos de miles. Postgres las maneja con los índices actuales. El particionado solo se justifica a partir de decenas de millones de filas o cuando haga falta descartar particiones enteras por antigüedad.
- Costo oculto en este esquema: en una tabla particionada, toda PK y todo UNIQUE deben incluir la clave de partición. Eso rompe, por ejemplo, `uq_notification_delivery_dedup (dedup_key, channel)` y `uq_billing_run_item_subject`, que son las protecciones de idempotencia. Habría que cambiar su semántica.
- Las tablas del libro mayor y de documentos fiscales **no se particionan ni se archivan** con este volumen: tienen triggers de inmutabilidad, FK compuestas cruzadas y la conciliación nocturna las lee completas.

### 4.3 Propuestas

| Propuesta | Beneficio | Riesgo | Migración | Prioridad |
|---|---|---|---|---|
| **R1. Retención por borrado** con job nocturno con ShedLock (copiar `IdempotencyRecordCleanupJob`) para `login_attempt`, `notification` leídas, `notification_delivery` enviadas/terminales, `batch_execution_log`, `mp_webhook_received_event`, tokens vencidos. Plazos como propiedades `app.retention.*` | Acota tablas operativas sin tocar plata | Borrar algo que alguna métrica lee: `CollectionReminderMetricQuery` y `NightlyHealthMetricQuery` leen rangos de meses, así que el plazo debe ser mayor que la ventana del tablero (o resumir antes de borrar). Borrar en lotes con límite | Sin esquema; en `login_attempt` agregar índice `(attempted_at)` para el borrado | Media |
| **R2. Retención de `billing_run_item` y `billing_run`** a 24 o más meses, alineada con la ventana del tablero | Evita crecimiento por sujetos retenidos | Perder historia que explique una decisión de mora | Sin esquema | Baja |
| **R3. Particionado mensual** de `notification_delivery` / `login_attempt` | Descartar particiones baratas | Rompe los únicos de idempotencia (4.2); complejidad con Flyway | Recrear tabla y mover datos | **No hacer**; reconsiderar si una tabla pasa de ~5 millones de filas |
| **R4. Archivado de ciclos lectivos cerrados** de facturación a tablas frías | Aliviar tablas grandes | Alto: triggers, FK compuestas, conciliación y auditoría fiscal | Muy grande | **No hacer** en el horizonte visible |
| **R5. `collection_reminder`**: decidir si el detalle jsonb (`in_app_messages`, `email_messages`, `suppressed`) se conserva siempre o se purga tras N meses manteniendo `(student_id, business_date)` | Reduce el peso de jsonb | `OverdueContactQuery.java:62` lee estos arrays para saber el último recordatorio | Sin esquema | Baja |

## 5. Backlog priorizado (paquetes de hasta 100k tokens)

Reglas del repo aplicables: antes de crear una migración, mirar el último número en `origin/develop` y `origin/master` (la siguiente libre sería V180). Los índices en producción conviene crearlos con `CREATE INDEX CONCURRENTLY`, que no corre dentro de la transacción de Flyway (hace falta `executeInTransaction=false` en ese script); con estos volúmenes un índice normal es aceptable.

| Paquete | Contenido | Tamaño | Prioridad | Depende de |
|---|---|---|---|---|
| **DB-1 Índices** | V180: índice parcial `invoice(payment_status, due_date) where payment_status='OVERDUE'` (o ampliar el existente); índices de N2 en las FK de lectura (`course_section.term_id`, `course_section.course_subject_id`, `course.term_id`, `course_subject.course_id`, `subject_section.subject_id`, `program_enrollment.program_id`, `invoice_line.price_version_id`, `certificate_issuance.program_enrollment_id`, `payment_plan_selection.*`, `grade_item.exam_board_id`, `attendance_change_request.attendance_id`, `student_document.student_id`); `EXPLAIN` antes/después con `perf/seed.sql`; índice `(attempted_at)` en `login_attempt`. Las FK a `person` de auditoría quedan fuera | ~50k | **Alta** | Nada. Billing no migra tablas, solo índices |
| **DB-2 Consultas puntuales** | N10 (`COUNT` de cupos), `COUNT ... GROUP BY` de cupos para listados si hace falta, y revisar que `GetFinancialDashboardService` no cargue conjuntos de ids para contar (`findDistinctStudentIdsByStatusIn` y `findStudentIdsByPaymentStatus` devuelven listas completas solo para hacer `size()`). Test de cantidad de queries (patrón `EducationListQueryCountTest`) | ~40k | **Alta** | Nada |
| **DB-3 Medición del tablero mensual y del dashboard** | Ampliar `perf/seed.sql` a 5 años de facturación, medir los 8 paneles de `billing/reporting` con `pg_stat_statements` y `/financial-dashboard`; decidir con el gate de 25-A si hace falta caché o resumen mensual. Entregable: nota con números | ~50k | **Alta** (es el insumo de todo lo de la sección 3) | DB-1 |
| **DB-4 Retención operativa (R1)** | Jobs con ShedLock y propiedades `app.retention.*`; tests de borrado en lotes; ajustar métricas que leen rangos | ~70k | Media | DB-1 (índice de `login_attempt`) |
| **DB-5 CHECK de enums sin constraint (N3)**, parte A: académico | `ALTER TABLE ... ADD CONSTRAINT ... CHECK (...) NOT VALID` y luego `VALIDATE`; valores tomados de los enums Java; test de paridad enum Java vs CHECK para que un enum nuevo no rompa escrituras en producción | ~80k | Media | Nada |
| **DB-6 CHECK de enums (N3)**, parte B: identidad, notificaciones, columnas `from_status/to_status/event` de `*_status_change` | Igual que DB-5 | ~70k | Media | DB-5 (reusa el test de paridad) |
| **DB-7 Integridad referencial faltante (N5, N6)** | Verificar huérfanos con una consulta previa; FK en `annual_upfront_request.payment_id` e `invoice_line.template_id`; PK en `section_modification_proposal_slot`. **Toca billing**: requiere el protocolo de revisión de plata y respetar el registro de decisiones D-xxx | ~50k | Media | Revisión de plata |
| **DB-8 Limpieza de legado (N8, N9)** | Confirmar uso de las columnas de `institution` (sms, redes, `pref_*`) y de `billing_period`; borrar o cifrar `sms_password`. Un paquete de análisis y otro de ejecución | ~40k + 40k | Media (seguridad) | Decisión de Gabriel |
| **DB-9 Fuente única del precio (N4)** | Decidir si `program.price`, `program.enrollment_fee_amount` y `course.price` pasan a derivarse de `price_version`; migración y pruebas de que el precio facturado no cambia | ~100k, probablemente dos paquetes | Media-alta en riesgo, baja en urgencia | Decisión de Gabriel; billing |
| **DB-10 Resumen mensual de meses cerrados** (solo si DB-3 lo justifica) | Tabla `billing_monthly_summary`, paso en la corrida nocturna, verificación de recomputo que alerta ante diferencias, panel que lee de la tabla para meses cerrados | ~100k | Condicional | DB-3 |
| **DB-11 Convención de naming y tiempo** | ADR corto: columnas de actor, `occurred_at`, `timestamptz` para tablas nuevas, enums en inglés. Sin renombrar lo existente | ~25k | Baja | Nada |
| **DB-12 Retención de run items y de `collection_reminder` (R2, R5)** | Según decisión sobre ventanas de tablero | ~40k | Baja | DB-4, DB-3 |
| Particionado / archivado (R3, R4) | No se planifica | n/a | Descartado | Revisar si una tabla supera ~5 millones de filas |

## 6. Decisiones que necesito de Gabriel

1. ¿`program.price`, `program.enrollment_fee_amount` y `course.price` se eliminan a favor de `price_version`, o se declaran copias de lectura? (N4 / DB-9)
2. ¿Se pueden borrar las columnas de `institution` (sms, redes, `pref_*`) y `billing_period` si se confirma que nadie las usa? (N8, N9 / DB-8)
3. ¿Plazos de retención para `login_attempt`, `notification`, `notification_delivery` y tokens? Propuesta inicial: 12 meses para las tres primeras y borrado al vencer para los tokens. (DB-4)
4. ¿Se acepta que el tablero mensual, si hace falta, lea de una tabla de resumen para meses cerrados con verificación de recomputo? (DB-10)
5. Las migraciones de DB-5 y DB-6 agregan CHECK a tablas académicas: ¿se permite la etiqueta `contract-break-approved` si algún valor histórico no coincide con el enum, o se corrigen los datos antes?

## 7. Resumen

- El esquema de billing está sólidamente normalizado y su desnormalización es deliberada y protegida (fórmulas en CHECK, triggers append-only, conciliación nocturna). Lo flojo está en lo académico e identidad: ~75 columnas de estado sin CHECK, FK sin índice y legado sin uso.
- Hoy no hace falta ninguna vista materializada. Con las mediciones de A0 el costo está en el N+1 y en índices faltantes, no en los agregados. Lo primero es el índice `OVERDUE` y las FK sin índice (DB-1).
- Si más adelante el tablero mensual lo necesita, la opción segura es una tabla de resumen de meses cerrados mantenida por la corrida nocturna, con recomputo de verificación, no una vista materializada ni contadores por eventos.
- No corresponde particionar ni archivar billing. Sí falta retención en `login_attempt`, `notification*`, `batch_execution_log`, `mp_webhook_received_event` y tokens, que hoy crecen sin límite.
