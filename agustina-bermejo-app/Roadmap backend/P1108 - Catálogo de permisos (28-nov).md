---
proyecto: agustina-bermejo-app
tipo: spec
epica: P1108
fecha: 2026-11-28
relacionado: "[[P1108 - Cierre: grilla como única fuente (28-nov)]]"
---

# P1108 - Catálogo de permisos y relevamiento de endpoints

Relevamiento generado desde `origin/develop` (commit `9f063d9bb`) el 28-nov-2026. Solo lectura del repo; se regenera con los scripts de `_tools/permisos/` (ver al pie).

## Resumen

- **236 códigos** en 15 módulos; **109 sensibles** y **12 fijos al Director**.
- **702 endpoints** en 176 controllers; la matriz CSV tiene 701 filas.
- Protección declarada: 479 por permiso (`@RequiresPermission`, todavía con `legacyRoles` y modo LEGACY por defecto), **40 por rol (`@PreAuthorize`/SecurityConfig)**, 95 solo autenticado, 25 públicos, 7 `PLATFORM_ADMIN`, **56 sin protección explícita**.
- Chequeos por nombre de rol pendientes fuera de la infraestructura de permisos: **126** líneas (chequeo programático: 61, constante legacyRoles: 5, PreAuthorize por rol: 60).
- Códigos que ningún endpoint usa: 2 (más 5 usados solo de forma programática); códigos usados por endpoints y ausentes del catálogo: 0.
- El Director tiene todos los códigos implícitamente (`PermissionSnapshot.grants`); SUBDIRECTOR hereda ADMINISTRATIVO (`RoleInheritance`) salvo en `@RequiresPermissionWithoutInheritance`. ALUMNO no figura en la grilla.

### Códigos por módulo y categoría

| Módulo | Categoría | Códigos | Sensibles | Fijos |
|---|---|---|---|---|
| `announcement` | Avisos | 7 | 0 | 0 |
| `audit` | Auditoría e importación | 1 | 1 | 0 |
| `certificate` | Documentos y constancias | 25 | 10 | 0 |
| `dataimport` | Auditoría e importación | 8 | 3 | 0 |
| `attendance` | Asistencia | 13 | 4 | 0 |
| `platform` | Configuración institucional | 6 | 2 | 0 |
| `identity` | Personas y accesos | 13 | 8 | 0 |
| `notification` | Notificaciones | 16 | 8 | 0 |
| `graduation` | Egreso | 8 | 4 | 1 |
| `enrollment` | Inscripciones | 23 | 11 | 0 |
| `evaluation` | Evaluación | 22 | 12 | 0 |
| `academicstructure` | Estructura académica | 30 | 12 | 0 |
| `billing` | Facturación | 62 | 33 | 11 |
| `document` | Documentos y constancias | 1 | 1 | 0 |
| `informative_session` | Inscripciones | 1 | 0 | 0 |

## Decisiones sobre categorías

La pantalla de la grilla (`frontend/src/features/permissions/lib/permissionGrid.js`, `MODULE_LABELS`) ya agrupa por módulo con 13 etiquetas; el backend no tiene un campo categoría (la tabla `permission` solo tiene `module`). Las nueve categorías de Gabriel coinciden con esas etiquetas. Cambios respecto de la base (a aprobar):

- **Agregada «Documentos y constancias»** (módulos `certificate` y `document`, 26 códigos): es el segundo bloque más grande después de Facturación y no es Egreso (la grilla hoy lo llama «Certificados de egreso»).
- **«Egreso» queda solo con `graduation`** (solicitudes de egreso y su revisión).
- **Agregada «Configuración institucional»** (`platform`): ajustes del instituto, medios de pago habilitados y WhatsApp.
- **Agregada «Auditoría e importación»** (`audit` y `dataimport`): son transversales, de uso exclusivo de Director o Subdirector.
- **`informative_session` va a «Inscripciones»** (charlas para aspirantes); hoy la grilla la muestra con el nombre crudo del módulo.
- **Endpoints sin permiso heredan la categoría de su paquete**; `academicrecord` (horario, calendario y legajo del alumno) va a «Estructura académica» por no tener mejor lugar.

## Categorías

(Los endpoints sin código de permiso se ubican por paquete; los módulos de código por la tabla de mapeo del final.)

### Avisos
Avisos a comisiones, audiencias y confirmaciones de lectura.

- Códigos (7): `announcement.create`, `announcement.read`, `announcement.update`, `announcement.delete`, `announcement.preview_audience`, `announcement.view_read_receipts`, `announcement.view_recipients`
- Endpoints: 15

### Facturación
Cobros, comprobantes, precios, descuentos, planes de pago, corridas de facturación y medios de pago.

- Códigos (62): `billing.read_billing_metrics`, `billing.read_financial_dashboard`, `billing.read_debtors`, `billing.read_student_billing_overview`, `billing.read_payment_standing`, `billing.read_payment_standing_history`, `billing.read_overdue_contacts`, `billing.preview_reminder_impact`, `billing.read_reminder_config`, `billing.manage_reminder_config`, `billing.read_billing_runs`, `billing.simulate_monthly_run`, `billing.read_late_payment_settings`, `billing.read_student_billing`, `billing.read_bank_transfer_receipts`, `billing.read_prices`, `billing.preview_price_change`, `billing.read_discounts`, `billing.validate_discount_definition`, `billing.preview_student_discount`, `billing.preview_payment_reversal`, `billing.preview_approval_revocation`, `billing.preview_cash_payment`, `billing.preview_refund`, `billing.preview_invoice_cancellation`, `billing.read_authorization_requests`, `billing.read_annual_upfront`, `billing.read_annual_upfront_terms_versions`, `billing.read_year_billing_templates`, `billing.register_cash_payment`, `billing.register_annual_upfront_cash_payment`, `billing.submit_bank_transfer_receipt`, `billing.review_bank_transfer_receipt`, `billing.revoke_payment_approval`, `billing.register_chargeback`, `billing.reverse_chargeback`, `billing.request_refund`, `billing.complete_refund`, `billing.fail_refund`, `billing.issue_credit_note`, `billing.cancel_invoice`, `billing.allocate_account_credit`, `billing.run_billing`, `billing.issue_monthly_invoices_manually`, `billing.retry_draft_invoice_items`, `billing.approve_draft_invoices`, `billing.discard_draft_invoices`, `billing.manage_discount_definition`, `billing.grant_student_discount`, `billing.revoke_student_discount`, `billing.manage_promotion`, `billing.propose_price_change`, `billing.cancel_price_version`, `billing.manage_payment_plan_options`, `billing.manage_year_billing_template`, `billing.manage_year_billing_cohorts`, `billing.set_late_payment_settings`, `billing.manage_payment_gateway`, `billing.decide_authorization_request`, `billing.withdraw_authorization_request`, `billing.request_advance_enrollment_fee`, `billing.publish_annual_upfront_terms`
- Endpoints: 149

### Inscripciones
Postulaciones, inscripciones, cambios de comisión, listas de espera, equivalencias, aspirantes y charlas informativas.

- Códigos (24): `enrollment.read_program_enrollments`, `enrollment.read_course_enrollments`, `enrollment.create_program_enrollment`, `enrollment.create_course_enrollment`, `enrollment.enroll_in_subject_section`, `enrollment.change_subject_section`, `enrollment.withdraw_subject`, `enrollment.withdraw_enrollment`, `enrollment.advance_billing_year`, `enrollment.create_ad_hoc_invoice`, `enrollment.read_enrollment_fee`, `enrollment.grant_enrollment_fee_exemption`, `enrollment.revoke_enrollment_fee_exemption`, `enrollment.read_waitlists`, `enrollment.manage_waitlist`, `enrollment.read_prospects`, `enrollment.manage_prospects`, `enrollment.read_program_applications`, `enrollment.review_program_application`, `enrollment.request_director_approval`, `enrollment.read_subject_equivalences`, `enrollment.record_subject_equivalence`, `enrollment.void_subject_equivalence`, `informative_session.manage`
- Endpoints: 86

### Asistencia
Registro, justificación y corrección de asistencia.

- Códigos (13): `attendance.record`, `attendance.cancel_class_session`, `attendance.read_section`, `attendance.read_enrollment`, `attendance.export`, `attendance.justify`, `attendance.submit_justification_proof`, `attendance.read_justifications`, `attendance.review_justification`, `attendance.request_change`, `attendance.read_change_requests`, `attendance.review_change_request`, `attendance.read_all_change_requests`
- Endpoints: 31

### Evaluación
Notas, esquemas, mesas de examen, actas y cierres de comisión.

- Códigos (22): `evaluation.read_evaluation_settings`, `evaluation.manage_evaluation_schemes`, `evaluation.review_section_evaluation_config`, `evaluation.read_grade_items`, `evaluation.load_grade_item`, `evaluation.publish_grades`, `evaluation.record_exam_recovery`, `evaluation.correct_published_grade`, `evaluation.read_grade_oversight`, `evaluation.read_grade_grid`, `evaluation.read_exam_boards`, `evaluation.manage_exam_boards`, `evaluation.cancel_exam_board`, `evaluation.close_exam_board`, `evaluation.record_exam_board_final_grades`, `evaluation.read_closure_sheets`, `evaluation.read_commission_closures`, `evaluation.confirm_commission_closure`, `evaluation.approve_commission_closure`, `evaluation.reopen_commission_closure`, `evaluation.manage_closure_exceptions`, `evaluation.reopen_exam_board`
- Endpoints: 67

### Estructura académica
Carreras, planes, materias, cursos, comisiones, ciclos, períodos, aulas, feriados y asignación de personal.

- Códigos (30): `academicstructure.manage_offering_cycle`, `academicstructure.review_offering_cycle`, `academicstructure.read_offering_cycle_conflicts`, `academicstructure.request_section_modification`, `academicstructure.review_section_modification`, `academicstructure.read_pending_section_modifications`, `academicstructure.manage_classrooms`, `academicstructure.read_classroom_occupancy`, `academicstructure.manage_programs`, `academicstructure.manage_courses`, `academicstructure.change_program_status`, `academicstructure.change_course_status`, `academicstructure.change_catalog_visibility`, `academicstructure.manage_holidays`, `academicstructure.delete_holiday`, `academicstructure.read_instructors`, `academicstructure.read_staff_assignments`, `academicstructure.manage_shift_ranges`, `academicstructure.manage_subjects`, `academicstructure.review_subject`, `academicstructure.change_subject_status`, `academicstructure.manage_sections`, `academicstructure.change_section_status`, `academicstructure.assign_section_instructor`, `academicstructure.remove_section_instructor`, `academicstructure.manage_terms`, `academicstructure.change_term_status`, `academicstructure.manage_term_enrollment_window`, `academicstructure.manage_program_cohorts`, `academicstructure.manage_preceptor_assignments`
- Endpoints: 134

### Egreso
Solicitudes de egreso y su revisión.

- Códigos (8): `graduation.read_requests`, `graduation.read_debt_summary`, `graduation.verify_debt`, `graduation.approve_request`, `graduation.reject_request`, `graduation.read_certificates`, `graduation.reissue_certificate`, `graduation.review_imported_certificate`
- Endpoints: 16

### Documentos y constancias
Constancias y certificados: emisión, aprobación, plantillas, firmantes, excepciones y verificación. (Propuesta: no está en la base de nueve.)

- Códigos (26): `certificate.issue`, `certificate.approve`, `certificate.revoke`, `certificate.download`, `certificate.templates_view`, `certificate.templates_manage`, `certificate.signers_manage`, `certificate.audit_view`, `certificate.signers_view`, `certificate.document_settings_view`, `certificate.document_settings_manage`, `certificate.regular_settings_view`, `certificate.regular_settings_manage`, `certificate.exceptions_view`, `certificate.exceptions_request`, `certificate.exceptions_withdraw`, `certificate.exceptions_create_direct`, `certificate.exceptions_approve`, `certificate.exceptions_reject`, `certificate.regular_view`, `certificate.regular_requests_view`, `certificate.regular_requests_reject`, `certificate.exam_candidates_view`, `certificate.exam_download`, `certificate.exam_issue_batch`, `document.debt-exception.issue`
- Endpoints: 74

### Personas y accesos
Alumnos, personal, cuentas, autenticación, documentos legales, grilla de permisos y asignación de preceptores.

- Códigos (13): `identity.read_staff`, `identity.create_staff`, `identity.update_staff`, `identity.withdraw_staff`, `identity.reactivate_staff`, `identity.reset_staff_password`, `identity.read_students`, `identity.withdraw_student`, `identity.reactivate_student`, `identity.reset_student_password`, `identity.read_academic_settings`, `identity.update_academic_settings`, `identity.read_legal_acceptances`
- Endpoints: 60

### Notificaciones
Difusiones, plantillas, audiencias, entrega, reportes y oleadas de invitación.

- Códigos (16): `notification.read_collection_reminder_metrics`, `notification.read_simulated_deliveries`, `notification.compose_broadcast`, `notification.read_broadcasts`, `notification.confirm_broadcast`, `notification.cancel_broadcast`, `notification.read_message_templates`, `notification.create_message_template`, `notification.update_message_template`, `notification.deactivate_message_template`, `notification.read_whatsapp_templates`, `notification.create_whatsapp_template`, `notification.update_whatsapp_template`, `notification.read_invitation_waves`, `notification.manage_invitation_waves`, `notification.send_invitation_wave`
- Endpoints: 38

### Configuración institucional
Ajustes del instituto, medios de pago habilitados, WhatsApp, módulos y operación de la plataforma. (Propuesta.)

- Códigos (6): `platform.read_institute_settings`, `platform.change_payment_methods`, `platform.change_billing_notifications`, `platform.read_institute_settings_audit`, `platform.read_whatsapp_settings`, `platform.change_whatsapp_settings`
- Endpoints: 17

### Auditoría e importación
Registro de auditoría e importación masiva de datos. (Propuesta.)

- Códigos (9): `audit.read`, `dataimport.create`, `dataimport.read`, `dataimport.upload`, `dataimport.validate`, `dataimport.download`, `dataimport.commit`, `dataimport.seal`, `dataimport.rollback`
- Endpoints: 14

### Sin categoría clara
Lo que no entra con certeza en ninguna de las anteriores.

- Códigos (0): ninguno
- Endpoints: 1

### Sin categoría clara

- `POST /public/monitoring/tunnel?` (shared/errortracking/SentryTunnelController.java:32): propuesta, «Configuración institucional» (túnel público de monitoreo hacia Sentry).

## Catálogo de permisos por categoría

Semilla: ✓ = fila explícita en `role_permission` tras aplicar todas las migraciones; **D** = el Director siempre lo tiene (implícito); (h) = SUBDIRECTOR lo recibe por herencia de ADMINISTRATIVO. ALUMNO no se siembra. «Fijo» = solo Director, no delegable; «Sens.» = sensible (cambiarlo audita aparte).

### Avisos

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `announcement.create` | announcement | Publicar avisos en una comisión |  |  | D | · | · | · | ✓ | · | V285 |
| `announcement.read` | announcement | Ver los avisos de una comisión y sus segmentos de audiencia |  |  | D | · | · | · | ✓ | · | V285 |
| `announcement.update` | announcement | Editar un aviso publicado |  |  | D | · | · | · | ✓ | · | V285 |
| `announcement.delete` | announcement | Eliminar un aviso |  |  | D | · | · | · | ✓ | · | V285 |
| `announcement.preview_audience` | announcement | Previsualizar la audiencia de un aviso |  |  | D | · | · | · | ✓ | · | V285 |
| `announcement.view_read_receipts` | announcement | Ver las confirmaciones de lectura de los avisos |  |  | D | · | · | ✓ | · | · | V285 |
| `announcement.view_recipients` | announcement | Ver los destinatarios de un aviso |  |  | D | · | · | ✓ | ✓ | · | V285 |

### Facturación

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `billing.read_billing_metrics` | billing | Ver las métricas mensuales de facturación y su primer mes |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.read_financial_dashboard` | billing | Ver el tablero financiero |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.read_debtors` | billing | Ver el listado paginado de deudores del tablero financiero |  |  | D | · | · | · | · | · | V380 |
| `billing.read_student_billing_overview` | billing | Ver el estado de cobro de las inscripciones de un alumno |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.read_payment_standing` | billing | Ver la situación de pago de una inscripción a carrera o a curso |  |  | D | (h) | ✓ | ✓ | · | · | V380 |
| `billing.read_payment_standing_history` | billing | Ver el historial de la situación de pago de una inscripción |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.read_overdue_contacts` | billing | Ver la lista de contactos con cuotas vencidas |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.preview_reminder_impact` | billing | Simular el impacto de un cambio en los recordatorios de cobranza |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.read_reminder_config` | billing | Ver la configuración de recordatorios de cobranza, sus cronogramas y su historial de versiones |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.manage_reminder_config` | billing | Validar y proponer cambios en la configuración y los cronogramas de recordatorios de cobranza |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.read_billing_runs` | billing | Ver las corridas de facturación, sus alertas, los borradores mensuales y las alertas de configuración |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.simulate_monthly_run` | billing | Simular una corrida mensual de facturación sin emitir facturas |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.read_late_payment_settings` | billing | Ver la configuración vigente de recargos por mora |  |  | D | (h) | ✓ | · | · | · | V380 |
| `billing.read_student_billing` | billing | Ver la facturación de un alumno: facturas de una inscripción y su desglose de precio, pagos, saldo a favor, notas de crédito, reembolsos y pedidos de reembolso |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.read_bank_transfer_receipts` | billing | Ver los comprobantes de transferencia pendientes de revisión y descargar su archivo |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.read_prices` | billing | Ver los precios vigentes y el historial de versiones de cada precio |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.preview_price_change` | billing | Simular el impacto de un cambio de precio y validarlo sin guardarlo |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.read_discounts` | billing | Ver las definiciones de descuento, las promociones, los descuentos otorgados a alumnos y el informe de beneficios perdidos |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.validate_discount_definition` | billing | Validar el borrador de una definición de descuento sin guardarla |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.preview_student_discount` | billing | Simular el otorgamiento de un descuento a una inscripción sin guardarlo |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.preview_payment_reversal` | billing | Simular el registro o la reversión de un contracargo sin guardarlo |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.preview_approval_revocation` | billing | Simular la revocación de la aprobación de un pago por transferencia sin guardarla |  |  | D | · | · | · | · | · | V381 |
| `billing.preview_cash_payment` | billing | Simular un pago en efectivo de un alumno sin registrarlo |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.preview_refund` | billing | Simular un pedido de reembolso de un alumno y ver si es elegible, sin registrarlo |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.preview_invoice_cancellation` | billing | Simular la anulación de una factura sin ejecutarla |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.read_authorization_requests` | billing | Ver las solicitudes de autorización de operaciones de facturación y su detalle |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.read_annual_upfront` | billing | Ver la cotización del pago anual adelantado de una inscripción y las solicitudes de pago anual |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.read_annual_upfront_terms_versions` | billing | Ver el historial de versiones de los términos del pago anual adelantado |  |  | D | · | · | · | · | · | V381 |
| `billing.read_year_billing_templates` | billing | Ver las plantillas de cobro anual de una carrera |  |  | D | (h) | ✓ | · | · | · | V381 |
| `billing.register_cash_payment` | billing | Registrar un pago en efectivo de un alumno | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.register_annual_upfront_cash_payment` | billing | Registrar el pago en efectivo de un pedido de pago anual adelantado | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.submit_bank_transfer_receipt` | billing | Cargar un comprobante de transferencia en nombre de un alumno | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.review_bank_transfer_receipt` | billing | Aprobar o rechazar un comprobante de transferencia bancaria | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.revoke_payment_approval` | billing | Revocar la aprobación de un pago por transferencia | sí | sí | D | · | · | · | · | · | V382 |
| `billing.register_chargeback` | billing | Registrar un contracargo sobre un pago | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.reverse_chargeback` | billing | Revertir un contracargo registrado | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.request_refund` | billing | Pedir un reembolso en nombre de un alumno | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.complete_refund` | billing | Marcar un reembolso como completado | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.fail_refund` | billing | Marcar un reembolso como fallido | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.issue_credit_note` | billing | Emitir o pedir autorización de una nota de crédito sobre una factura | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.cancel_invoice` | billing | Anular una factura o pedir autorización para anularla | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.allocate_account_credit` | billing | Aplicar el saldo a favor de un alumno a sus cuotas pendientes | sí |  | D | (h) | ✓ | · | · | · | V382 |
| `billing.run_billing` | billing | Ejecutar a mano la corrida nocturna de facturación del día | sí | sí | D | · | · | · | · | · | V410 |
| `billing.issue_monthly_invoices_manually` | billing | Emitir a mano las facturas mensuales de un período a partir de una simulación | sí | sí | D | · | · | · | · | · | V410 |
| `billing.retry_draft_invoice_items` | billing | Reintentar un ítem fallido de una corrida mensual de facturación | sí |  | D | (h) | ✓ | · | · | · | V410 |
| `billing.approve_draft_invoices` | billing | Aprobar facturas borrador de una corrida mensual para que se emitan | sí |  | D | (h) | ✓ | · | · | · | V410 |
| `billing.discard_draft_invoices` | billing | Descartar facturas borrador de una corrida mensual | sí |  | D | (h) | ✓ | · | · | · | V410 |
| `billing.manage_discount_definition` | billing | Crear y cerrar definiciones de descuento | sí |  | D | (h) | ✓ | · | · | · | V410 |
| `billing.grant_student_discount` | billing | Otorgar un descuento a la inscripción de un alumno | sí |  | D | (h) | ✓ | · | · | · | V410 |
| `billing.revoke_student_discount` | billing | Revocar un descuento otorgado a un alumno | sí |  | D | (h) | ✓ | · | · | · | V410 |
| `billing.manage_promotion` | billing | Crear promociones de cursos y carreras y cerrarlas | sí | sí | D | · | · | · | · | · | V410 |
| `billing.propose_price_change` | billing | Proponer o publicar una nueva versión de precio | sí |  | D | (h) | ✓ | · | · | · | V410 |
| `billing.cancel_price_version` | billing | Cancelar una versión de precio programada | sí | sí | D | · | · | · | · | · | V410 |
| `billing.manage_payment_plan_options` | billing | Crear opciones de plan de pago de cursos y carreras | sí | sí | D | · | · | · | · | · | V410 |
| `billing.manage_year_billing_template` | billing | Crear y configurar plantillas de cobro anual de una carrera | sí | sí | D | · | · | · | · | · | V410 |
| `billing.manage_year_billing_cohorts` | billing | Crear cohortes de una plantilla de cobro anual y cambiar su descuento de matrícula | sí |  | D | (h) | ✓ | · | · | · | V410 |
| `billing.set_late_payment_settings` | billing | Definir la configuración de recargos por mora | sí | sí | D | · | · | · | · | · | V410 |
| `billing.manage_payment_gateway` | billing | Cambiar la configuración de la pasarela de pago y subir el QR de cobro | sí | sí | D | · | · | · | · | · | V410 |
| `billing.decide_authorization_request` | billing | Aprobar o rechazar solicitudes de autorización de operaciones de facturación | sí | sí | D | · | · | · | · | · | V410 |
| `billing.withdraw_authorization_request` | billing | Retirar una solicitud de autorización de operaciones de facturación | sí |  | D | (h) | ✓ | · | · | · | V410 |
| `billing.request_advance_enrollment_fee` | billing | Pedir en mostrador el adelanto de la matrícula de un alumno | sí |  | D | (h) | ✓ | · | · | · | V410 |
| `billing.publish_annual_upfront_terms` | billing | Publicar una nueva versión de los términos del pago anual adelantado | sí | sí | D | · | · | · | · | · | V410 |

### Inscripciones

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `enrollment.read_program_enrollments` | enrollment | Ver las inscripciones a carreras de un alumno: detalle, avance, asistencia, plan de estudio, proyección de egreso, cursadas por materia y comisiones candidatas para un cambio |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.read_course_enrollments` | enrollment | Ver las inscripciones a cursos de un alumno: detalle, avance y cursadas por módulo |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.create_program_enrollment` | enrollment | Inscribir a un alumno a una carrera |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.create_course_enrollment` | enrollment | Inscribir a un alumno a un curso |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.enroll_in_subject_section` | enrollment | Inscribir a un alumno a la comisión de una materia |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.change_subject_section` | enrollment | Cambiar a un alumno de comisión en una materia | sí |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.withdraw_subject` | enrollment | Dar de baja a un alumno de una materia o de un módulo de curso | sí |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.withdraw_enrollment` | enrollment | Dar de baja a un alumno de una carrera o de un curso completo | sí |  | D | (h) | ✓ | · | · | · | V335 |
| `enrollment.advance_billing_year` | enrollment | Pasar la inscripción de un alumno al año de cobro siguiente | sí |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.create_ad_hoc_invoice` | enrollment | Emitir una factura ad hoc sobre la inscripción de un alumno a una carrera o a un curso | sí |  | D | (h) | ✓ | · | · | · | V335 |
| `enrollment.read_enrollment_fee` | enrollment | Ver el estado de la matrícula de una inscripción y sus exenciones |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.grant_enrollment_fee_exemption` | enrollment | Otorgar una exención de matrícula a una inscripción | sí |  | D | (h) | ✓ | · | · | · | V335 |
| `enrollment.revoke_enrollment_fee_exemption` | enrollment | Revocar una exención de matrícula | sí |  | D | (h) | ✓ | · | · | · | V335 |
| `enrollment.read_waitlists` | enrollment | Ver las listas de espera, su historial y la ocupación de cupos de los ciclos |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.manage_waitlist` | enrollment | Promover, priorizar o quitar a un alumno de una lista de espera | sí |  | D | (h) | ✓ | · | · | · | V335 |
| `enrollment.read_prospects` | enrollment | Ver los interesados, sus documentos y los documentos de un alumno |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.manage_prospects` | enrollment | Cargar y confirmar interesados, subir sus documentos y enviar la verificación |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.read_program_applications` | enrollment | Ver las solicitudes de inscripción a carrera, su historial, su verificación y sus documentos |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.review_program_application` | enrollment | Aprobar o rechazar una solicitud de inscripción a carrera | sí |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.request_director_approval` | enrollment | Pedir al Director la aprobación de una excepción |  |  | D | (h) | ✓ | ✓ | · | · | V335 |
| `enrollment.read_subject_equivalences` | enrollment | Ver las equivalencias de materias reconocidas a un alumno en su inscripción a una carrera |  |  | D | (h) | ✓ | ✓ | · | · | V460 |
| `enrollment.record_subject_equivalence` | enrollment | Registrar la equivalencia de una materia de la carrera por estudios previos del alumno | sí |  | D | (h) | ✓ | · | · | · | V460 |
| `enrollment.void_subject_equivalence` | enrollment | Anular una equivalencia de materia registrada | sí |  | D | (h) | ✓ | · | · | · | V460 |
| `informative_session.manage` | informative_session | Crear, editar y cancelar charlas informativas |  |  | D | · | · | ✓ | · | · | V481 |

### Asistencia

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `attendance.record` | attendance | Tomar asistencia de una comisión y consultar su listado y su clase del día |  |  | D | · | · | · | ✓ | · | V330 |
| `attendance.cancel_class_session` | attendance | Cancelar una clase de una comisión | sí |  | D | · | · | · | ✓ | · | V330 |
| `attendance.read_section` | attendance | Ver el historial y el informe de ausencias de una comisión |  |  | D | (h) | ✓ | ✓ | ✓ | · | V330 |
| `attendance.read_enrollment` | attendance | Ver la asistencia y el riesgo de regularidad de una inscripción |  |  | D | (h) | ✓ | ✓ | · | · | V330 |
| `attendance.export` | attendance | Exportar la asistencia de una comisión |  |  | D | (h) | ✓ | ✓ | ✓ | · | V330 |
| `attendance.justify` | attendance | Justificar una inasistencia directamente | sí |  | D | (h) | ✓ | ✓ | · | · | V330 |
| `attendance.submit_justification_proof` | attendance | Adjuntar el comprobante de justificación de una inasistencia |  |  | D | · | · | · | ✓ | · | V330 |
| `attendance.read_justifications` | attendance | Ver las justificaciones pendientes y sus comprobantes |  |  | D | (h) | ✓ | ✓ | · | · | V330 |
| `attendance.review_justification` | attendance | Aprobar o rechazar una justificación de inasistencia | sí |  | D | (h) | ✓ | ✓ | · | · | V330 |
| `attendance.request_change` | attendance | Solicitar la corrección de una asistencia y ver las solicitudes propias |  |  | D | · | · | · | ✓ | · | V330 |
| `attendance.read_change_requests` | attendance | Ver las solicitudes de corrección de asistencia |  |  | D | (h) | ✓ | ✓ | · | · | V330 |
| `attendance.review_change_request` | attendance | Aprobar o rechazar una solicitud de corrección de asistencia | sí |  | D | (h) | ✓ | ✓ | · | · | V330 |
| `attendance.read_all_change_requests` | attendance | Ver la cola y el historial completos de solicitudes de corrección de asistencia, sin limitarse a las comisiones asignadas |  |  | D | (h) | ✓ | · | · | · | V486 |

### Evaluación

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `evaluation.read_evaluation_settings` | evaluation | Ver los esquemas de evaluación y las configuraciones de evaluación de las comisiones |  |  | D | (h) | ✓ | · | · | · | V336 |
| `evaluation.manage_evaluation_schemes` | evaluation | Crear y editar esquemas de evaluación |  |  | D | (h) | ✓ | · | · | · | V336 |
| `evaluation.review_section_evaluation_config` | evaluation | Aprobar o rechazar la configuración de evaluación de una comisión | sí |  | D | · | · | · | · | · | V336 |
| `evaluation.read_grade_items` | evaluation | Ver las notas cargadas de una inscripción |  |  | D | (h) | ✓ | ✓ | · | · | V336 |
| `evaluation.load_grade_item` | evaluation | Cargar notas de una inscripción como docente |  |  | D | · | · | · | ✓ | · | V336 |
| `evaluation.publish_grades` | evaluation | Publicar las notas de una evaluación de una comisión | sí |  | D | · | · | · | ✓ | · | V336 |
| `evaluation.record_exam_recovery` | evaluation | Registrar el recuperatorio de una nota | sí |  | D | · | · | · | ✓ | · | V336 |
| `evaluation.correct_published_grade` | evaluation | Corregir una nota ya publicada | sí |  | D | · | · | · | · | · | V336 |
| `evaluation.read_grade_oversight` | evaluation | Ver la auditoría de una nota y la grilla de notas de cualquier comisión |  |  | D | · | · | · | · | · | V336 |
| `evaluation.read_grade_grid` | evaluation | Ver la grilla de notas de una comisión como docente |  |  | D | · | · | · | ✓ | · | V336 |
| `evaluation.read_exam_boards` | evaluation | Ver las mesas de examen y sus inscriptos |  |  | D | (h) | ✓ | ✓ | ✓ | · | V336 |
| `evaluation.manage_exam_boards` | evaluation | Crear y reprogramar mesas de examen, asignar el tribunal y gestionar inscripciones a mesas |  |  | D | (h) | ✓ | ✓ | · | · | V336 |
| `evaluation.cancel_exam_board` | evaluation | Cancelar una mesa de examen | sí |  | D | (h) | ✓ | ✓ | · | · | V336 |
| `evaluation.close_exam_board` | evaluation | Cerrar una mesa de examen | sí |  | D | (h) | ✓ | ✓ | · | · | V336 |
| `evaluation.record_exam_board_final_grades` | evaluation | Cargar las notas finales de una mesa de examen | sí |  | D | · | · | · | ✓ | · | V336 |
| `evaluation.read_closure_sheets` | evaluation | Ver la planilla de cierre de una comisión, sus correlativas y exportarla |  |  | D | (h) | ✓ | ✓ | ✓ | · | V336 |
| `evaluation.read_commission_closures` | evaluation | Ver el listado de cierres de comisiones |  |  | D | (h) | ✓ | · | · | · | V336 |
| `evaluation.confirm_commission_closure` | evaluation | Confirmar el cierre de una comisión y cargar observaciones por alumno como docente | sí |  | D | · | · | · | ✓ | · | V336 |
| `evaluation.approve_commission_closure` | evaluation | Aprobar el cierre de una comisión | sí |  | D | (h) | ✓ | · | · | · | V336 |
| `evaluation.reopen_commission_closure` | evaluation | Reabrir el cierre de una comisión | sí |  | D | · | · | · | · | · | V336 |
| `evaluation.manage_closure_exceptions` | evaluation | Otorgar y revocar excepciones de cierre a un alumno | sí |  | D | · | · | · | · | · | V336 |
| `evaluation.reopen_exam_board` | evaluation | Reabrir el acta de una mesa de examen cerrada | sí |  | D | · | · | · | · | · | V492 |

### Estructura académica

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `academicstructure.manage_offering_cycle` | academicstructure | Crear un ciclo de oferta, agregarle comisiones y enviarlo a aprobación |  |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.review_offering_cycle` | academicstructure | Aprobar o rechazar un ciclo de oferta | sí |  | D | · | · | · | · | · | V338 |
| `academicstructure.read_offering_cycle_conflicts` | academicstructure | Ver los conflictos de horario y aula de un ciclo de oferta |  |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.request_section_modification` | academicstructure | Pedir un cambio de horario o aula de una comisión y ver su vista previa |  |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.review_section_modification` | academicstructure | Aprobar o rechazar el pedido de cambio de horario de una comisión | sí |  | D | · | · | · | · | · | V338 |
| `academicstructure.read_pending_section_modifications` | academicstructure | Ver los pedidos de cambio de horario de comisiones pendientes de decisión |  |  | D | · | · | · | · | · | V338 |
| `academicstructure.manage_classrooms` | academicstructure | Crear y dar de baja aulas |  |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.read_classroom_occupancy` | academicstructure | Ver la ocupación de un aula |  |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.manage_programs` | academicstructure | Crear y editar carreras, sus materias, correlatividades y grupos de electivas |  |  | D | (h) | ✓ | · | · | · | V338 |
| `academicstructure.manage_courses` | academicstructure | Crear y editar cursos y sus módulos |  |  | D | (h) | ✓ | · | · | · | V338 |
| `academicstructure.change_program_status` | academicstructure | Activar o desactivar una carrera o una materia de carrera | sí |  | D | (h) | ✓ | · | · | · | V338 |
| `academicstructure.change_course_status` | academicstructure | Activar o desactivar un curso o un módulo de curso | sí |  | D | (h) | ✓ | · | · | · | V338 |
| `academicstructure.change_catalog_visibility` | academicstructure | Publicar u ocultar una carrera o un curso en el catálogo público | sí |  | D | (h) | ✓ | · | · | · | V338 |
| `academicstructure.manage_holidays` | academicstructure | Crear y editar feriados |  |  | D | (h) | ✓ | · | · | · | V338 |
| `academicstructure.delete_holiday` | academicstructure | Eliminar un feriado | sí |  | D | (h) | ✓ | · | · | · | V338 |
| `academicstructure.read_instructors` | academicstructure | Ver el listado de docentes asignables a comisiones |  |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.read_staff_assignments` | academicstructure | Ver las asignaciones de comisiones de un miembro del personal |  |  | D | (h) | ✓ | · | ✓ | · | V338 |
| `academicstructure.manage_shift_ranges` | academicstructure | Definir los rangos horarios de los turnos |  |  | D | · | · | · | · | · | V338 |
| `academicstructure.manage_subjects` | academicstructure | Crear y editar materias y enviarlas a aprobación |  |  | D | (h) | ✓ | · | · | · | V338 |
| `academicstructure.review_subject` | academicstructure | Aprobar o rechazar una materia | sí |  | D | · | · | · | · | · | V338 |
| `academicstructure.change_subject_status` | academicstructure | Activar o desactivar una materia | sí |  | D | (h) | ✓ | · | · | · | V338 |
| `academicstructure.manage_sections` | academicstructure | Crear y editar comisiones de materias y de cursos |  |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.change_section_status` | academicstructure | Activar o dar de baja una comisión | sí |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.assign_section_instructor` | academicstructure | Asignar un docente a una comisión |  |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.remove_section_instructor` | academicstructure | Quitar la asignación de un docente a una comisión | sí |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.manage_terms` | academicstructure | Crear y editar períodos académicos |  |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.change_term_status` | academicstructure | Activar o desactivar un período académico | sí |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.manage_term_enrollment_window` | academicstructure | Abrir, cerrar o restablecer la ventana de inscripción de un período | sí |  | D | (h) | ✓ | ✓ | · | · | V338 |
| `academicstructure.manage_program_cohorts` | academicstructure | Crear cohortes de una carrera en un año lectivo sin plantilla de facturación |  |  | D | (h) | ✓ | · | · | · | V488 |
| `academicstructure.manage_preceptor_assignments` | academicstructure | Ver, asignar y quitar preceptores de una comisión de carrera o de curso |  |  | D | (h) | ✓ | · | · | · | V506 |

### Egreso

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `graduation.read_requests` | graduation | Ver las solicitudes de egreso de los alumnos |  |  | D | (h) | ✓ | · | · | · | V334 |
| `graduation.read_debt_summary` | graduation | Ver el resumen de deuda de una solicitud de egreso |  |  | D | (h) | ✓ | · | · | · | V334 |
| `graduation.verify_debt` | graduation | Verificar la deuda de una solicitud de egreso |  |  | D | (h) | ✓ | · | · | · | V334 |
| `graduation.approve_request` | graduation | Aprobar una solicitud de egreso | sí |  | D | · | · | · | · | · | V334 |
| `graduation.reject_request` | graduation | Rechazar una solicitud de egreso | sí |  | D | (h) | ✓ | · | · | · | V334 |
| `graduation.read_certificates` | graduation | Ver los certificados de egreso emitidos y su detalle |  |  | D | (h) | ✓ | · | · | · | V334 |
| `graduation.reissue_certificate` | graduation | Reemitir un certificado de egreso revocado | sí |  | D | · | · | · | · | · | V334 |
| `graduation.review_imported_certificate` | graduation | Habilitar o deshabilitar el certificado de egreso de un egreso importado. Solo el Director; no se puede delegar | sí | sí | D | · | · | · | · | · | V446 |

### Documentos y constancias

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `certificate.issue` | certificate | Emitir constancias | sí |  | D | (h) | ✓ | · | · | · | V285 |
| `certificate.approve` | certificate | Aprobar constancias |  |  | D | · | · | · | · | · | V285 |
| `certificate.revoke` | certificate | Revocar constancias emitidas | sí |  | D | · | · | · | · | · | V285 |
| `certificate.download` | certificate | Descargar constancias en PDF |  |  | D | (h) | ✓ | · | · | · | V285 |
| `certificate.templates_view` | certificate | Ver las plantillas de constancias y sus versiones |  |  | D | (h) | ✓ | · | · | · | V285 |
| `certificate.templates_manage` | certificate | Editar y publicar plantillas de constancias | sí |  | D | · | · | · | · | · | V285 |
| `certificate.signers_manage` | certificate | Administrar los firmantes de constancias | sí |  | D | · | · | · | · | · | V285 |
| `certificate.audit_view` | certificate | Consultar la auditoría de constancias |  |  | D | · | · | · | · | · | V285 |
| `certificate.signers_view` | certificate | Ver los firmantes de constancias y sus firmas |  |  | D | (h) | ✓ | · | · | · | V433 |
| `certificate.document_settings_view` | certificate | Ver la configuración de emisión de constancias de examen y de materias aprobadas |  |  | D | (h) | ✓ | · | · | · | V433 |
| `certificate.document_settings_manage` | certificate | Cambiar la configuración de emisión de constancias de examen y de materias aprobadas | sí |  | D | · | · | · | · | · | V433 |
| `certificate.regular_settings_view` | certificate | Ver la configuración de las constancias de alumno regular |  |  | D | (h) | ✓ | · | · | · | V433 |
| `certificate.regular_settings_manage` | certificate | Cambiar la configuración de las constancias de alumno regular | sí |  | D | · | · | · | · | · | V433 |
| `certificate.exceptions_view` | certificate | Ver las excepciones de constancias y su detalle |  |  | D | (h) | ✓ | · | · | · | V434 |
| `certificate.exceptions_request` | certificate | Pedir una excepción de constancia al Director |  |  | D | (h) | ✓ | · | · | · | V434 |
| `certificate.exceptions_withdraw` | certificate | Retirar un pedido de excepción de constancia |  |  | D | (h) | ✓ | · | · | · | V434 |
| `certificate.exceptions_create_direct` | certificate | Crear una excepción de constancia ya aprobada, sin pedido previo | sí |  | D | · | · | · | · | · | V434 |
| `certificate.exceptions_approve` | certificate | Aprobar una excepción de constancia | sí |  | D | · | · | · | · | · | V434 |
| `certificate.exceptions_reject` | certificate | Rechazar una excepción de constancia | sí |  | D | · | · | · | · | · | V434 |
| `certificate.regular_view` | certificate | Ver las constancias de alumno regular emitidas y la regularidad de un alumno |  |  | D | (h) | ✓ | · | · | · | V434 |
| `certificate.regular_requests_view` | certificate | Ver los pedidos de constancia de alumno regular |  |  | D | (h) | ✓ | · | · | · | V434 |
| `certificate.regular_requests_reject` | certificate | Rechazar un pedido de constancia de alumno regular |  |  | D | (h) | ✓ | · | · | · | V434 |
| `certificate.exam_candidates_view` | certificate | Ver los alumnos que pueden recibir constancia de examen en una mesa |  |  | D | (h) | ✓ | · | ✓ | · | V434 |
| `certificate.exam_download` | certificate | Descargar en PDF una constancia de examen |  |  | D | (h) | ✓ | · | ✓ | · | V434 |
| `certificate.exam_issue_batch` | certificate | Emitir en lote las constancias de examen de una mesa | sí |  | D | (h) | ✓ | · | ✓ | · | V434 |
| `document.debt-exception.issue` | document | Emitir por excepción una constancia o certificado a un alumno con deuda: motivo obligatorio, vigencia de 1 a 90 días y uso único | sí |  | D | (h) | ✓ | · | · | · | V455 |

### Personas y accesos

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `identity.read_staff` | identity | Ver el listado y el legajo del personal |  |  | D | (h) | ✓ | · | · | · | V332 |
| `identity.create_staff` | identity | Dar de alta a un integrante del personal | sí |  | D | (h) | ✓ | · | · | · | V332 |
| `identity.update_staff` | identity | Modificar los datos y el rol de un integrante del personal | sí |  | D | (h) | ✓ | · | · | · | V332 |
| `identity.withdraw_staff` | identity | Dar de baja a un integrante del personal | sí |  | D | (h) | ✓ | · | · | · | V332 |
| `identity.reactivate_staff` | identity | Reactivar a un integrante del personal dado de baja | sí |  | D | (h) | ✓ | · | · | · | V332 |
| `identity.reset_staff_password` | identity | Restablecer la contraseña de un integrante del personal | sí |  | D | (h) | ✓ | · | · | · | V332 |
| `identity.read_students` | identity | Ver el padrón y el legajo de los alumnos |  |  | D | (h) | ✓ | ✓ | · | · | V332 |
| `identity.withdraw_student` | identity | Dar de baja a un alumno | sí |  | D | (h) | ✓ | · | · | · | V332 |
| `identity.reactivate_student` | identity | Reactivar a un alumno dado de baja | sí |  | D | (h) | ✓ | · | · | · | V332 |
| `identity.reset_student_password` | identity | Restablecer la contraseña de un alumno | sí |  | D | (h) | ✓ | ✓ | · | · | V332 |
| `identity.read_academic_settings` | identity | Ver la configuración académica de la institución |  |  | D | (h) | ✓ | ✓ | ✓ | · | V332 |
| `identity.update_academic_settings` | identity | Modificar la configuración académica de la institución |  |  | D | · | · | · | · | · | V332 |
| `identity.read_legal_acceptances` | identity | Ver las aceptaciones de documentos legales |  |  | D | (h) | ✓ | · | · | · | V332 |

### Notificaciones

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `notification.read_collection_reminder_metrics` | notification | Ver las métricas de los recordatorios de cobranza |  |  | D | (h) | ✓ | · | · | · | V333 |
| `notification.read_simulated_deliveries` | notification | Ver los correos simulados enviados por el sistema |  |  | D | (h) | ✓ | · | · | · | V333 |
| `notification.compose_broadcast` | notification | Armar un envío masivo: segmentos, canales, destinatarios estimados y borrador |  |  | D | (h) | ✓ | · | · | · | V333 |
| `notification.read_broadcasts` | notification | Ver los envíos masivos, su detalle y sus destinatarios |  |  | D | (h) | ✓ | · | · | · | V333 |
| `notification.confirm_broadcast` | notification | Confirmar un envío masivo y disparar su envío a los destinatarios | sí |  | D | (h) | ✓ | · | · | · | V333 |
| `notification.cancel_broadcast` | notification | Cancelar un envío masivo confirmado | sí |  | D | (h) | ✓ | · | · | · | V333 |
| `notification.read_message_templates` | notification | Ver las plantillas de mensajes y su vista previa |  |  | D | (h) | ✓ | · | · | · | V333 |
| `notification.create_message_template` | notification | Crear una plantilla de mensajes | sí |  | D | (h) | ✓ | · | · | · | V333 |
| `notification.update_message_template` | notification | Modificar una plantilla de mensajes | sí |  | D | (h) | ✓ | · | · | · | V333 |
| `notification.deactivate_message_template` | notification | Dar de baja una plantilla de mensajes | sí |  | D | (h) | ✓ | · | · | · | V333 |
| `notification.read_whatsapp_templates` | notification | Ver las plantillas de WhatsApp vinculadas |  |  | D | · | · | · | · | · | V333 |
| `notification.create_whatsapp_template` | notification | Vincular una plantilla de WhatsApp aprobada por el proveedor | sí |  | D | · | · | · | · | · | V333 |
| `notification.update_whatsapp_template` | notification | Modificar el vínculo de una plantilla de WhatsApp | sí |  | D | · | · | · | · | · | V333 |
| `notification.read_invitation_waves` | notification | Ver las oleadas de invitación a alumnos importados, su avance y su reporte por persona |  |  | D | (h) | ✓ | · | · | · | V427 |
| `notification.manage_invitation_waves` | notification | Armar, pausar, reanudar, cancelar y reintentar las oleadas de invitación a alumnos importados |  |  | D | (h) | ✓ | · | · | · | V427 |
| `notification.send_invitation_wave` | notification | Iniciar una oleada de invitación y disparar los correos de activación a los alumnos importados | sí |  | D | (h) | ✓ | · | · | · | V427 |

### Configuración institucional

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `platform.read_institute_settings` | platform | Ver la configuración del instituto |  |  | D | (h) | ✓ | · | · | · | V331 |
| `platform.change_payment_methods` | platform | Habilitar o deshabilitar medios de pago del instituto | sí |  | D | · | · | · | · | · | V331 |
| `platform.change_billing_notifications` | platform | Activar o desactivar los avisos de facturación |  |  | D | · | · | · | · | · | V331 |
| `platform.read_institute_settings_audit` | platform | Ver el historial de cambios de la configuración del instituto |  |  | D | · | · | · | · | · | V331 |
| `platform.read_whatsapp_settings` | platform | Ver la configuración de la API de WhatsApp |  |  | D | · | · | · | · | · | V331 |
| `platform.change_whatsapp_settings` | platform | Activar o desactivar la API de WhatsApp | sí |  | D | · | · | · | · | · | V331 |

### Auditoría e importación

| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `audit.read` | audit | Consultar el registro de auditoría | sí |  | D | · | · | · | · | · | V285 |
| `dataimport.create` | dataimport | Crear lotes de importación de datos |  |  | D | · | · | · | · | · | V303 |
| `dataimport.read` | dataimport | Consultar lotes de importación, sus errores y la vista previa de reversión |  |  | D | · | · | · | · | · | V303 |
| `dataimport.upload` | dataimport | Subir archivos a un lote de importación |  |  | D | · | · | · | · | · | V303 |
| `dataimport.validate` | dataimport | Validar un lote de importación |  |  | D | · | · | · | · | · | V303 |
| `dataimport.download` | dataimport | Descargar plantillas e informes de importación |  |  | D | · | · | · | · | · | V303 |
| `dataimport.commit` | dataimport | Confirmar o reintentar la importación inicial de datos | sí |  | D | · | · | · | · | · | V303 |
| `dataimport.seal` | dataimport | Sellar un lote de importación de forma irreversible | sí |  | D | · | · | · | · | · | V303 |
| `dataimport.rollback` | dataimport | Revertir un lote de importación (bajas) | sí |  | D | · | · | · | · | · | V303 |

## Endpoints por categoría

Regla: permiso (`código`), rol (`@PreAuthorize` o SecurityConfig), autenticado o pública. Ownership sale de la columna `ownership` de la matriz CSV (vacío si el CSV no lo declara o la fila no existe). Todos los `@RequiresPermission` siguen con `legacyRoles`; el detalle por rol está en la matriz.

### Avisos (15)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| Announcement | POST | `/subject-sections/{sectionId}/announcements` | `announcement.create` | section-instructor |
| Announcement | POST | `/course-sections/{sectionId}/announcements` | `announcement.create` | course-section-instructor |
| Announcement | GET | `/subject-sections/{sectionId}/announcements` | `announcement.read` | section-instructor |
| Announcement | GET | `/course-sections/{sectionId}/announcements` | `announcement.read` | course-section-instructor |
| Announcement | GET | `/subject-sections/{sectionId}/announcements/read-receipts` | `announcement.view_read_receipts` |  |
| Announcement | GET | `/course-sections/{sectionId}/announcements/read-receipts` | `announcement.view_read_receipts` |  |
| Announcement | GET | `/subject-sections/{sectionId}/audience-segments` | `announcement.read` |  |
| Announcement | GET | `/course-sections/{sectionId}/audience-segments` | `announcement.read` |  |
| Announcement | POST | `/subject-sections/{sectionId}/audience-preview` | `announcement.preview_audience` |  |
| Announcement | POST | `/course-sections/{sectionId}/audience-preview` | `announcement.preview_audience` |  |
| Announcement | PUT | `/announcements/{id}` | `announcement.update` | announcement-instructor |
| Announcement | GET | `/announcements/{id}/recipients` | `announcement.view_recipients` | announcement-instructor |
| Announcement | DELETE | `/announcements/{id}` | `announcement.delete` | announcement-delete-instructor |
| MeAnnouncement | GET | `/me/announcements` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeAnnouncement | POST | `/me/announcements/{id}/read` | autenticado (autoservicio /me, SecurityConfig) | announcement-recipient |

### Facturación (149)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| CurrentAccountAllocation | POST | `/students/{studentId}/current-account/allocations` | `billing.allocate_account_credit` |  |
| AdvanceEnrollmentFee | POST | `/me/program-enrollments/{id}/advance-enrollment-fee` | rol: `hasRole('ALUMNO')` | program-enrollment |
| AdvanceEnrollmentFee | POST | `/program-enrollments/{id}/advance-enrollment-fee` | `billing.request_advance_enrollment_fee` |  |
| AnnualUpfrontQuote | GET | `/me/program-enrollments/{id}/annual-upfront/quote` | autenticado (autoservicio /me, SecurityConfig) | program-enrollment |
| AnnualUpfrontQuote | GET | `/program-enrollments/{id}/annual-upfront/quote` | `billing.read_annual_upfront` |  |
| AnnualUpfrontRequest | POST | `/me/annual-upfront-requests/{id}/discard` | rol: `hasRole('ALUMNO')` | annual-upfront-request |
| AnnualUpfrontRequest | POST | `/me/program-enrollments/{id}/annual-upfront-requests` | rol: `hasRole('ALUMNO')` | program-enrollment |
| AnnualUpfrontRequestView | GET | `/me/annual-upfront-requests` | autenticado (autoservicio /me, SecurityConfig) |  |
| AnnualUpfrontRequestView | GET | `/me/annual-upfront-requests/{id}` | autenticado (autoservicio /me, SecurityConfig) | annual-upfront-request |
| AnnualUpfrontRequestView | GET | `/me/program-enrollments/{id}/annual-upfront-requests` | autenticado (autoservicio /me, SecurityConfig) | program-enrollment |
| AnnualUpfrontRequestView | GET | `/annual-upfront-requests/{id}` | `billing.read_annual_upfront` |  |
| AnnualUpfrontRequestView | GET | `/program-enrollments/{id}/annual-upfront-requests` | `billing.read_annual_upfront` |  |
| AnnualUpfrontRequestView | GET | `/annual-upfront-requests` | `billing.read_annual_upfront` |  |
| AnnualUpfrontTerms | GET | `/annual-upfront-terms/current` | **sin protección explícita** (solo autenticado) |  |
| AnnualUpfrontTerms | GET | `/annual-upfront-terms/versions/{versionNumber}` | **sin protección explícita** (solo autenticado) |  |
| AnnualUpfrontTerms | GET | `/annual-upfront-terms/versions` | `billing.read_annual_upfront_terms_versions` |  |
| AnnualUpfrontTerms | POST | `/annual-upfront-terms/versions` | `billing.publish_annual_upfront_terms` |  |
| AuthorizationRequest | GET | `/authorization-requests` | `billing.read_authorization_requests` |  |
| AuthorizationRequest | GET | `/authorization-requests/{id}` | `billing.read_authorization_requests` | authorization-request |
| AuthorizationRequest | POST | `/authorization-requests/{id}/approve` | `billing.decide_authorization_request` |  |
| AuthorizationRequest | POST | `/authorization-requests/{id}/reject` | `billing.decide_authorization_request` |  |
| AuthorizationRequest | POST | `/authorization-requests/{id}/withdraw` | `billing.withdraw_authorization_request` | authorization-request |
| CollectionReminderImpact | POST | `/collection-reminders/impact` | `billing.preview_reminder_impact` |  |
| EnrollmentPaymentStanding | GET | `/program-enrollments/{id}/payment-standing` | `billing.read_payment_standing` |  |
| EnrollmentPaymentStanding | GET | `/course-enrollments/{id}/payment-standing` | `billing.read_payment_standing` |  |
| EnrollmentPaymentStanding | GET | `/program-enrollments/{id}/payment-standing/history` | `billing.read_payment_standing_history` |  |
| EnrollmentPaymentStanding | GET | `/course-enrollments/{id}/payment-standing/history` | `billing.read_payment_standing_history` |  |
| OverdueContactList | GET | `/collection-reminders/contact-list` | `billing.read_overdue_contacts` |  |
| CollectionReminderSchedule | GET | `/billing-configuration/collection-reminder-schedules` | `billing.read_reminder_config` |  |
| CollectionReminderSchedule | POST | `/billing-configuration/collection-reminder-schedules/{group}/changes` | `billing.manage_reminder_config` |  |
| CollectionReminderSchedule | POST | `/billing-configuration/collection-reminder-schedules/{group}/validation` | `billing.manage_reminder_config` |  |
| CollectionReminderSchedule | GET | `/billing-configuration/collection-reminder-schedules/{group}/versions` | `billing.read_reminder_config` |  |
| CollectionReminderSchedule | POST | `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/changes` | `billing.manage_reminder_config` |  |
| CollectionReminderSchedule | POST | `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/validation` | `billing.manage_reminder_config` |  |
| CollectionReminderSchedule | GET | `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/versions` | `billing.read_reminder_config` |  |
| CollectionReminderSchedule | POST | `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/removal` | `billing.manage_reminder_config` |  |
| CollectionReminderSettings | POST | `/billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/changes` | `billing.manage_reminder_config` |  |
| CollectionReminderSettings | POST | `/billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/validation` | `billing.manage_reminder_config` |  |
| CollectionReminderSettings | GET | `/billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/versions` | `billing.read_reminder_config` |  |
| BankTransferReceipt | GET | `/bank-transfer-receipts` | `billing.read_bank_transfer_receipts` |  |
| BankTransferReceipt | GET | `/bank-transfer-receipts/{id}/file` | `billing.read_bank_transfer_receipts` |  |
| BankTransferReceipt | POST | `/bank-transfer-receipts/{id}/approve` | `billing.review_bank_transfer_receipt` |  |
| BankTransferReceipt | POST | `/bank-transfer-receipts/{id}/reject` | `billing.review_bank_transfer_receipt` |  |
| BillingConfigurationAlert | GET | `/billing/configuration-alerts` | `billing.read_billing_runs` |  |
| FinancialDashboard | GET | `/financial-dashboard` | `billing.read_financial_dashboard` |  |
| FinancialDashboard | GET | `/financial-dashboard/debtors/page` | `billing.read_debtors` |  |
| Invoice | GET | `/course-enrollments/{id}/invoices` | `billing.read_student_billing` |  |
| Invoice | GET | `/program-enrollments/{id}/invoices` | `billing.read_student_billing` |  |
| Invoice | GET | `/invoices/{id}/price-breakdown` | `billing.read_student_billing` |  |
| LatePaymentSettings | POST | `/late-payment-settings` | `billing.set_late_payment_settings` |  |
| LatePaymentSettings | GET | `/late-payment-settings/current` | `billing.read_late_payment_settings` |  |
| MeInvoice | POST | `/me/invoices/{id}/mp-preference` | autenticado (autoservicio /me, SecurityConfig) | invoice |
| MeInvoice | POST | `/me/invoices/{id}/bank-transfer-receipts` | autenticado (autoservicio /me, SecurityConfig) | invoice |
| MeInvoice | GET | `/me/bank-transfer-receipts` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeInvoice | GET | `/me/invoices/{id}/price-breakdown` | autenticado (autoservicio /me, SecurityConfig) | invoice |
| MeInvoice | GET | `/me/course-enrollments/{id}/invoices` | autenticado (autoservicio /me, SecurityConfig) | course-enrollment |
| MeInvoice | GET | `/me/program-enrollments/{id}/invoices` | autenticado (autoservicio /me, SecurityConfig) | program-enrollment |
| MeInvoice | GET | `/me/enrollment-payment-status` | autenticado (autoservicio /me, SecurityConfig) |  |
| MpWebhook | POST | `/payments/mp-webhook` | pública |  |
| PaymentGatewayConfig | GET | `/payment-config` | **sin protección explícita** (solo autenticado) |  |
| PaymentGatewayConfig | PUT | `/payment-config` | `billing.manage_payment_gateway` |  |
| PaymentGatewayConfig | POST | `/payment-config/qr` | `billing.manage_payment_gateway` |  |
| PaymentGatewayConfig | GET | `/payment-config/qr-image` | **sin protección explícita** (solo autenticado) |  |
| PaymentPlanOption | POST | `/courses/{id}/payment-plan-options` | `billing.manage_payment_plan_options` |  |
| PaymentPlanOption | POST | `/programs/{id}/payment-plan-options` | `billing.manage_payment_plan_options` |  |
| PaymentPlanSelection | POST | `/course-enrollments/{id}/payment-plan` | rol: `hasRole('ADMINISTRATIVO') or hasRole('ALUMNO')` | course-enrollment |
| PaymentPlanSelection | POST | `/program-enrollments/{id}/payment-plan` | rol: `hasRole('ADMINISTRATIVO') or hasRole('ALUMNO')` | program-enrollment |
| ProgramYearBillingTemplate | POST | `/programs/{id}/year-billing-templates` | `billing.manage_year_billing_template` |  |
| ProgramYearBillingTemplate | POST | `/year-billing-templates/{id}/cohorts` | `billing.manage_year_billing_cohorts` |  |
| ProgramYearBillingTemplate | GET | `/year-billing-templates/{id}/cohorts` | rol: `hasAnyRole('ADMINISTRATIVO', 'DIRECTOR', 'ALUMNO')` |  |
| ProgramYearBillingTemplate | GET | `/programs/{id}/year-billing-templates` | `billing.read_year_billing_templates` |  |
| ProgramYearBillingTemplate | PATCH | `/year-billing-templates/{id}/configuration` | `billing.manage_year_billing_template` |  |
| ProgramYearBillingTemplate | PATCH | `/cohorts/{id}/entry-fee-discount` | `billing.manage_year_billing_cohorts` |  |
| ProgramYearBillingTemplate | GET | `/programs/{id}/cohorts` | autenticado |  |
| DiscountDefinition | GET | `/discount-definitions` | `billing.read_discounts` |  |
| DiscountDefinition | GET | `/discount-definitions/{id}` | `billing.read_discounts` |  |
| DiscountDefinition | POST | `/discount-definitions` | `billing.manage_discount_definition` |  |
| DiscountDefinition | POST | `/discount-definitions/validation` | `billing.validate_discount_definition` |  |
| DiscountDefinition | POST | `/discount-definitions/{id}/closure` | `billing.manage_discount_definition` |  |
| Promotion | POST | `/courses/{id}/promotions` | `billing.manage_promotion` |  |
| Promotion | POST | `/programs/{id}/promotions` | `billing.manage_promotion` |  |
| Promotion | POST | `/promotions/{id}/close` | `billing.manage_promotion` |  |
| Promotion | GET | `/promotions` | `billing.read_discounts` |  |
| Promotion | GET | `/reports/billing/promotions/lost-benefits` | `billing.read_discounts` |  |
| StudentDiscount | POST | `/program-enrollments/{id}/student-discounts` | `billing.grant_student_discount` |  |
| StudentDiscount | POST | `/course-enrollments/{id}/student-discounts` | `billing.grant_student_discount` |  |
| StudentDiscount | GET | `/program-enrollments/{id}/student-discounts` | `billing.read_discounts` |  |
| StudentDiscount | GET | `/course-enrollments/{id}/student-discounts` | `billing.read_discounts` |  |
| StudentDiscount | GET | `/me/student-discounts` | rol: `hasRole('ALUMNO')` |  |
| StudentDiscount | GET | `/student-discounts` | `billing.read_discounts` |  |
| StudentDiscount | GET | `/students/{studentId}/student-discounts` | `billing.read_discounts` |  |
| StudentDiscount | POST | `/program-enrollments/{id}/student-discounts/preview` | `billing.preview_student_discount` |  |
| StudentDiscount | POST | `/course-enrollments/{id}/student-discounts/preview` | `billing.preview_student_discount` |  |
| StudentDiscount | POST | `/student-discounts/{id}/revocation` | `billing.revoke_student_discount` |  |
| CreditNote | POST | `/invoices/{invoiceId}/credit-notes` | `billing.issue_credit_note` |  |
| CreditNote | GET | `/students/{studentId}/credit-notes` | `billing.read_student_billing` |  |
| CreditNote | GET | `/me/credit-notes` | rol: `hasRole('ALUMNO')` |  |
| InvoiceCancellation | POST | `/invoices/{invoiceId}/cancellations/preview` | `billing.preview_invoice_cancellation` |  |
| InvoiceCancellation | POST | `/invoices/{invoiceId}/cancellations` | `billing.cancel_invoice` |  |
| AnnualUpfrontCashPayment | POST | `/students/{studentId}/annual-upfront-requests/{requestId}/cash-payment` | `billing.register_annual_upfront_cash_payment` |  |
| BankTransferReceiptSubmission | POST | `/me/bank-transfer-receipts` | rol: `hasRole('ALUMNO')` |  |
| BankTransferReceiptSubmission | POST | `/students/{studentId}/bank-transfer-receipts` | `billing.submit_bank_transfer_receipt` |  |
| PaymentReversal | POST | `/payments/{paymentId}/approval-revocation` | `billing.revoke_payment_approval` |  |
| PaymentReversal | POST | `/payments/{paymentId}/chargebacks` | `billing.register_chargeback` |  |
| PaymentReversal | POST | `/chargebacks/{chargebackId}/reversal` | `billing.reverse_chargeback` |  |
| PaymentReversalPreview | POST | `/payments/{paymentId}/chargebacks/preview` | `billing.preview_payment_reversal` |  |
| PaymentReversalPreview | POST | `/chargebacks/{chargebackId}/reversal/preview` | `billing.preview_payment_reversal` |  |
| PaymentReversalPreview | POST | `/payments/{paymentId}/approval-revocation/preview` | `billing.preview_approval_revocation` |  |
| Refund | POST | `/me/refund-requests` | rol: `hasRole('ALUMNO')` |  |
| Refund | POST | `/students/{studentId}/refund-requests` | `billing.request_refund` |  |
| Refund | POST | `/refunds/{refundId}/completion` | `billing.complete_refund` |  |
| Refund | POST | `/refunds/{refundId}/failure` | `billing.fail_refund` |  |
| Refund | GET | `/students/{studentId}/refunds` | `billing.read_student_billing` |  |
| Refund | GET | `/me/refunds` | rol: `hasRole('ALUMNO')` |  |
| Refund | GET | `/students/{studentId}/refund-requests` | `billing.read_student_billing` |  |
| Refund | GET | `/me/refund-requests` | rol: `hasRole('ALUMNO')` |  |
| RefundPreview | POST | `/me/refund-requests/preview` | rol: `hasRole('ALUMNO')` |  |
| RefundPreview | POST | `/students/{studentId}/refund-requests/preview` | `billing.preview_refund` |  |
| RefundPreview | GET | `/me/refund-eligibility` | rol: `hasRole('ALUMNO')` |  |
| RefundPreview | GET | `/students/{studentId}/refund-eligibility` | `billing.preview_refund` |  |
| StudentCreditBalance | GET | `/me/credit-balance` | rol: `hasRole('ALUMNO')` |  |
| StudentCreditBalance | GET | `/students/{studentId}/credit-balance` | `billing.read_student_billing` |  |
| StudentPayment | POST | `/students/{studentId}/cash-payments` | `billing.register_cash_payment` |  |
| StudentPayment | POST | `/students/{studentId}/cash-payments/preview` | `billing.preview_cash_payment` |  |
| StudentPayment | GET | `/students/{studentId}/payments` | `billing.read_student_billing` |  |
| StudentPayment | GET | `/me/payments` | rol: `hasRole('ALUMNO')` |  |
| Price | GET | `/prices` | `billing.read_prices` |  |
| Price | GET | `/prices/{priceId}/versions` | `billing.read_prices` |  |
| Price | POST | `/prices/{priceId}/versions/impact` | `billing.preview_price_change` |  |
| Price | POST | `/prices/{priceId}/versions` | `billing.propose_price_change` |  |
| Price | POST | `/prices/{priceId}/versions/validation` | `billing.preview_price_change` |  |
| Price | POST | `/price-versions/{priceVersionId}/cancellation` | `billing.cancel_price_version` |  |
| BillingMetrics | GET | `/billing/metrics/first-month` | `billing.read_billing_metrics` |  |
| BillingMetrics | GET | `/billing/metrics/{panel}` | `billing.read_billing_metrics` |  |
| StudentBillingOverview | GET | `/students/{id}/billing-overview` | `billing.read_student_billing_overview` |  |
| BillingRunAlert | GET | `/billing-run-alerts` | `billing.read_billing_runs` |  |
| BillingRun | GET | `/billing-runs` | `billing.read_billing_runs` |  |
| BillingRun | POST | `/billing-runs/executions` | `billing.run_billing` |  |
| BillingRun | GET | `/billing-runs/{nightlyRunId}` | `billing.read_billing_runs` |  |
| BillingRun | GET | `/billing-runs/{nightlyRunId}/steps/{step}/items` | `billing.read_billing_runs` |  |
| ManualMonthlyInvoiceIssuance | POST | `/monthly-invoice-runs/manual-issuances` | `billing.issue_monthly_invoices_manually` |  |
| MonthlyInvoiceRun | GET | `/monthly-invoice-runs` | `billing.read_billing_runs` |  |
| MonthlyInvoiceRun | GET | `/monthly-invoice-runs/{monthlyRunId}` | `billing.read_billing_runs` |  |
| MonthlyInvoiceRun | GET | `/monthly-invoice-runs/{monthlyRunId}/items` | `billing.read_billing_runs` |  |
| MonthlyInvoiceRun | GET | `/monthly-invoice-runs/{monthlyRunId}/draft-invoices` | `billing.read_billing_runs` |  |
| MonthlyInvoiceRun | POST | `/monthly-invoice-runs/{monthlyRunId}/items/{itemId}/retries` | `billing.retry_draft_invoice_items` |  |
| MonthlyInvoiceRun | POST | `/monthly-invoice-runs/{monthlyRunId}/draft-invoices/approvals` | `billing.approve_draft_invoices` |  |
| MonthlyInvoiceRun | POST | `/monthly-invoice-runs/{monthlyRunId}/draft-invoices/discards` | `billing.discard_draft_invoices` |  |
| MonthlyInvoiceSimulation | POST | `/monthly-invoice-runs/simulations` | `billing.simulate_monthly_run` |  |

### Inscripciones (86)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| EnrollmentAdHocInvoice | POST | `/course-enrollments/{id}/invoices/ad-hoc` | `enrollment.create_ad_hoc_invoice` |  |
| EnrollmentAdHocInvoice | POST | `/program-enrollments/{id}/invoices/ad-hoc` | `enrollment.create_ad_hoc_invoice` |  |
| CourseEnrollment | POST | `/students/{id}/course-enrollments` | `enrollment.create_course_enrollment` |  |
| CourseEnrollment | GET | `/students/{id}/course-enrollments` | `enrollment.read_course_enrollments` |  |
| CourseEnrollment | GET | `/course-enrollments/{id}` | `enrollment.read_course_enrollments` |  |
| CourseEnrollment | GET | `/course-enrollments/{id}/progress` | `enrollment.read_course_enrollments` |  |
| CourseSectionEnrollment | GET | `/course-enrollments/{id}/section-enrollments` | `enrollment.read_course_enrollments` |  |
| CurriculumProgress | GET | `/me/program-enrollments/{id}/progress/subjects` | autenticado (autoservicio /me, SecurityConfig) | program-enrollment |
| CurriculumProgress | GET | `/program-enrollments/{id}/progress/subjects` | `enrollment.read_program_enrollments` |  |
| CurriculumProgress | GET | `/me/program-enrollments/{id}/progress/projection` | autenticado (autoservicio /me, SecurityConfig) | program-enrollment |
| CurriculumProgress | GET | `/program-enrollments/{id}/progress/projection` | `enrollment.read_program_enrollments` |  |
| CycleOccupancy | GET | `/academic-offering-cycles/{id}/occupancy` | `enrollment.read_waitlists` |  |
| DirectorApprovalRequest | POST | `/director-approval-requests` | `enrollment.request_director_approval` |  |
| DirectorApprovalRequest | GET | `/director-approval-requests` | rol: `hasRole('DIRECTOR')` |  |
| DirectorApprovalRequest | GET | `/director-approval-requests/{id}` | rol: `hasRole('DIRECTOR')` |  |
| DirectorApprovalRequest | POST | `/director-approval-requests/{id}/approve` | rol: `hasRole('DIRECTOR')` |  |
| DirectorApprovalRequest | POST | `/director-approval-requests/{id}/reject` | rol: `hasRole('DIRECTOR')` |  |
| EnrollmentFee | POST | `/program-enrollments/{id}/enrollment-fee-exemptions` | `enrollment.grant_enrollment_fee_exemption` |  |
| EnrollmentFee | POST | `/enrollment-fee-exemptions/{id}/revoke` | `enrollment.revoke_enrollment_fee_exemption` |  |
| EnrollmentFee | GET | `/program-enrollments/{id}/enrollment-fee-exemptions` | `enrollment.read_enrollment_fee` |  |
| EnrollmentFee | GET | `/program-enrollments/{id}/enrollment-fee-status` | `enrollment.read_enrollment_fee` |  |
| EnrollmentFee | GET | `/me/program-enrollments/{id}/enrollment-fee-status` | autenticado (autoservicio /me, SecurityConfig) | program-enrollment |
| InformativeSession | POST | `/informative-sessions` | **sin protección explícita** (solo autenticado) |  |
| InformativeSession | PUT | `/informative-sessions/{id}` | **sin protección explícita** (solo autenticado) |  |
| InformativeSession | POST | `/informative-sessions/{id}/cancel` | **sin protección explícita** (solo autenticado) |  |
| MeCourseAdmissionPreview | GET | `/me/course-enrollment-preview` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeCourseEnrollment | GET | `/me/course-enrollments` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeEnrollmentChange | GET | `/me/section-enrollments/{id}/change-section-candidates` | autenticado (autoservicio /me, SecurityConfig) | section-enrollment |
| MeEnrollment | POST | `/me/course-enrollments` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeEnrollment | GET | `/me/course-enrollment-applications` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeEnrollment | GET | `/me/program-enrollments` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeEnrollment | GET | `/me/program-enrollments/{id}/progress` | autenticado (autoservicio /me, SecurityConfig) | program-enrollment |
| MeEnrollment | POST | `/me/section-enrollments` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeEnrollment | POST | `/me/section-enrollments/{id}/withdraw` | autenticado (autoservicio /me, SecurityConfig) | section-enrollment |
| MeEnrollment | POST | `/me/section-enrollments/{id}/change-section` | autenticado (autoservicio /me, SecurityConfig) | section-enrollment |
| MeEnrollment | GET | `/me/section-enrollments` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeInformativeSession | GET | `/informative-sessions` | **sin protección explícita** (solo autenticado) |  |
| MeInformativeSession | POST | `/informative-sessions/{id}/register` | **sin protección explícita** (solo autenticado) |  |
| MeWaitlist | GET | `/me/waitlist-positions` | rol: `hasRole('ALUMNO')` |  |
| ProgramEnrollmentApplication | POST | `/me/program-enrollment-applications` | autenticado (autoservicio /me, SecurityConfig) |  |
| ProgramEnrollmentApplication | GET | `/me/program-enrollment-applications` | autenticado (autoservicio /me, SecurityConfig) |  |
| ProgramEnrollmentApplication | POST | `/me/program-enrollment-applications/{id}/documents` | autenticado (autoservicio /me, SecurityConfig) |  |
| ProgramEnrollmentApplication | GET | `/me/documents` | autenticado (autoservicio /me, SecurityConfig) |  |
| ProgramEnrollmentApplication | GET | `/program-enrollment-applications` | `enrollment.read_program_applications` |  |
| ProgramEnrollmentApplication | POST | `/program-enrollment-applications/{id}/approve` | `enrollment.review_program_application` |  |
| ProgramEnrollmentApplication | POST | `/program-enrollment-applications/{id}/reject` | `enrollment.review_program_application` |  |
| ProgramEnrollmentApplicationReview | GET | `/program-enrollment-applications/pending` | `enrollment.read_program_applications` |  |
| ProgramEnrollmentApplicationReview | GET | `/program-enrollment-applications/history` | `enrollment.read_program_applications` |  |
| ProgramEnrollmentApplicationReview | GET | `/program-enrollment-applications/{id}` | `enrollment.read_program_applications` |  |
| ProgramEnrollmentApplicationReview | GET | `/program-enrollment-applications/{id}/approval-check` | `enrollment.read_program_applications` |  |
| ProgramEnrollmentApplicationReview | GET | `/program-enrollment-applications/{id}/documents/{documentId}/file` | `enrollment.read_program_applications` |  |
| ProgramEnrollmentApplicationWithDocuments | POST | `/me/program-enrollment-applications/with-documents` | autenticado (autoservicio /me, SecurityConfig) |  |
| ProgramEnrollment | POST | `/students/{id}/program-enrollments` | `enrollment.create_program_enrollment` |  |
| ProgramEnrollment | GET | `/students/{id}/program-enrollments` | `enrollment.read_program_enrollments` |  |
| ProgramEnrollment | GET | `/program-enrollments/{id}` | `enrollment.read_program_enrollments` |  |
| ProgramEnrollment | GET | `/program-enrollments/{id}/progress` | `enrollment.read_program_enrollments` |  |
| ProgramEnrollment | GET | `/program-enrollments/{id}/attendance-summary` | `enrollment.read_program_enrollments` |  |
| ProgramEnrollment | POST | `/program-enrollments/{id}/advance-billing-year` | `enrollment.advance_billing_year` |  |
| Prospect | POST | `/prospects` | pública |  |
| Prospect | POST | `/prospects/{id}/documents` | `enrollment.manage_prospects` |  |
| Prospect | GET | `/prospects/{id}/documents` | `enrollment.read_prospects` |  |
| Prospect | PUT | `/prospects/{id}` | `enrollment.manage_prospects` |  |
| Prospect | POST | `/prospects/{id}/confirm` | `enrollment.manage_prospects` |  |
| Prospect | POST | `/prospects/{id}/send-verification` | `enrollment.manage_prospects` |  |
| ProspectStaff | POST | `/prospects/by-staff` | `enrollment.manage_prospects` |  |
| ProspectStaff | GET | `/prospects` | `enrollment.read_prospects` |  |
| StaffEnrollmentChange | GET | `/section-enrollments/{id}/change-section-candidates` | `enrollment.read_program_enrollments` |  |
| StaffEnrollmentChange | POST | `/section-enrollments/{id}/withdraw` | `enrollment.withdraw_subject` |  |
| StaffEnrollmentChange | POST | `/section-enrollments/{id}/change-section` | `enrollment.change_subject_section` |  |
| StaffEnrollmentChange | POST | `/course-section-enrollments/{id}/withdraw` | `enrollment.withdraw_subject` |  |
| StaffEnrollmentChange | POST | `/program-enrollments/{id}/withdraw` | `enrollment.withdraw_enrollment` |  |
| StaffEnrollmentChange | POST | `/course-enrollments/{id}/withdraw` | `enrollment.withdraw_enrollment` |  |
| StudentDocument | GET | `/students/{id}/documents` | `enrollment.read_prospects` |  |
| SubjectEquivalence | GET | `/program-enrollments/{id}/equivalences` | `enrollment.read_subject_equivalences` |  |
| SubjectEquivalence | GET | `/me/program-enrollments/{id}/equivalences` | autenticado (autoservicio /me, SecurityConfig) | program-enrollment |
| SubjectEquivalence | POST | `/program-enrollments/{id}/equivalences` | `enrollment.record_subject_equivalence` |  |
| SubjectEquivalence | POST | `/program-enrollments/{id}/plan-change` | `enrollment.record_subject_equivalence` |  |
| SubjectEquivalence | POST | `/program-enrollments/{id}/equivalences/{equivalenceId}/void` | `enrollment.void_subject_equivalence` |  |
| SubjectSectionEnrollment | POST | `/program-enrollments/{id}/section-enrollments` | `enrollment.enroll_in_subject_section` |  |
| SubjectSectionEnrollment | GET | `/program-enrollments/{id}/section-enrollments` | `enrollment.read_program_enrollments` |  |
| Waitlist | GET | `/waitlists` | `enrollment.read_waitlists` |  |
| Waitlist | GET | `/waitlists/{kind}/{id}` | `enrollment.read_waitlists` |  |
| Waitlist | GET | `/waitlists/{kind}/{id}/history` | `enrollment.read_waitlists` |  |
| Waitlist | POST | `/waitlists/{kind}/entries/{enrollmentId}/promote` | `enrollment.manage_waitlist` |  |
| Waitlist | POST | `/waitlists/{kind}/entries/{enrollmentId}/prioritize` | `enrollment.manage_waitlist` |  |
| Waitlist | POST | `/waitlists/{kind}/entries/{enrollmentId}/remove` | `enrollment.manage_waitlist` |  |

### Asistencia (31)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| AttendanceChangeRequest | POST | `/attendance/{id}/change-requests` | `attendance.request_change` | attendance-section-instructor |
| AttendanceChangeRequest | GET | `/attendance/change-requests` | `attendance.read_change_requests` |  |
| AttendanceChangeRequest | GET | `/attendance/change-requests/resolved` | `attendance.read_change_requests` |  |
| AttendanceChangeRequest | GET | `/me/attendance-change-requests` | `attendance.request_change` |  |
| AttendanceChangeRequest | POST | `/attendance/change-requests/{id}/approve` | `attendance.review_change_request` |  |
| AttendanceChangeRequest | POST | `/attendance/change-requests/{id}/reject` | `attendance.review_change_request` |  |
| AttendanceChangeRequest | POST | `/attendance/change-requests/{id}/revert` | `attendance.review_change_request` |  |
| Attendance | POST | `/program-sections/{id}/attendance` | `attendance.record` |  |
| Attendance | POST | `/course-sections/{id}/attendance` | `attendance.record` | course-section-instructor |
| Attendance | POST | `/attendance/{id}/justify` | `attendance.justify` |  |
| Attendance | POST | `/attendance/{id}/justification-proof` | `attendance.submit_justification_proof` | attendance-section-instructor |
| Attendance | POST | `/attendance/{id}/approve-justification` | `attendance.review_justification` |  |
| Attendance | POST | `/attendance/{id}/reject-justification` | `attendance.review_justification` |  |
| Attendance | GET | `/section-enrollments/{id}/attendance` | `attendance.read_enrollment` |  |
| Attendance | GET | `/course-section-enrollments/{id}/attendance` | `attendance.read_enrollment` |  |
| Attendance | GET | `/section-enrollments/{id}/attendance/risk` | `attendance.read_enrollment` |  |
| Attendance | GET | `/course-section-enrollments/{id}/attendance/risk` | `attendance.read_enrollment` |  |
| Attendance | GET | `/program-sections/{id}/roster` | `attendance.record` | section-instructor |
| Attendance | GET | `/course-sections/{id}/roster` | `attendance.record` | course-section-instructor |
| Attendance | GET | `/program-sections/{id}/class-sessions/{date}` | `attendance.record` | section-instructor |
| Attendance | GET | `/course-sections/{id}/class-sessions/{date}` | `attendance.record` | course-section-instructor |
| Attendance | POST | `/program-sections/{id}/class-sessions/{date}/cancel` | `attendance.cancel_class_session` | section-instructor |
| Attendance | POST | `/course-sections/{id}/class-sessions/{date}/cancel` | `attendance.cancel_class_session` | course-section-instructor |
| Attendance | GET | `/program-sections/{id}/attendance/history` | `attendance.read_section` | section-instructor |
| Attendance | GET | `/course-sections/{id}/attendance/history` | `attendance.read_section` | course-section-instructor |
| Attendance | GET | `/program-sections/{id}/attendance/absence-report` | `attendance.read_section` | section-instructor |
| Attendance | GET | `/course-sections/{id}/attendance/absence-report` | `attendance.read_section` | course-section-instructor |
| Attendance | GET | `/program-sections/{id}/attendance/export` | `attendance.export` | section-instructor |
| Attendance | GET | `/course-sections/{id}/attendance/export` | `attendance.export` | course-section-instructor |
| AttendanceJustification | GET | `/attendance/justifications` | `attendance.read_justifications` |  |
| AttendanceJustification | GET | `/attendance/{id}/justification-attachment` | `attendance.read_justifications` |  |

### Evaluación (67)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| CommissionClosure | GET | `/program-sections/{id}/closure-sheet` | `evaluation.read_closure_sheets` | section-instructor |
| CommissionClosure | GET | `/course-sections/{id}/closure-sheet` | `evaluation.read_closure_sheets` |  |
| CommissionClosure | POST | `/program-sections/{id}/closure/confirm` | `evaluation.confirm_commission_closure` | section-instructor |
| CommissionClosure | POST | `/course-sections/{id}/closure/confirm` | `evaluation.confirm_commission_closure` | course-section-instructor |
| CommissionClosure | PUT | `/program-sections/{id}/closure/students/{enrollmentId}/observation` | `evaluation.confirm_commission_closure` | section-instructor |
| CommissionClosure | PUT | `/course-sections/{id}/closure/students/{enrollmentId}/observation` | `evaluation.confirm_commission_closure` | course-section-instructor |
| CommissionClosure | POST | `/program-sections/{id}/closure/approve` | `evaluation.approve_commission_closure` |  |
| CommissionClosure | POST | `/program-sections/{id}/closure/reopen` | `evaluation.reopen_commission_closure` |  |
| CommissionClosure | PUT | `/program-sections/{id}/closure/students/{enrollmentId}/exception` | `evaluation.manage_closure_exceptions` |  |
| CommissionClosure | DELETE | `/program-sections/{id}/closure/students/{enrollmentId}/exception` | `evaluation.manage_closure_exceptions` |  |
| CommissionClosure | POST | `/course-sections/{id}/closure/approve` | `evaluation.approve_commission_closure` |  |
| CommissionClosure | POST | `/course-sections/{id}/closure/reopen` | `evaluation.reopen_commission_closure` |  |
| CommissionClosure | PUT | `/course-sections/{id}/closure/students/{enrollmentId}/exception` | `evaluation.manage_closure_exceptions` |  |
| CommissionClosure | DELETE | `/course-sections/{id}/closure/students/{enrollmentId}/exception` | `evaluation.manage_closure_exceptions` |  |
| CommissionClosure | GET | `/commission-closures/{closureId}/students/{enrollmentId}/prerequisites` | `evaluation.read_closure_sheets` |  |
| CommissionClosure | GET | `/commission-closures/{closureId}/export` | `evaluation.read_closure_sheets` |  |
| CommissionClosureList | GET | `/commission-closures` | `evaluation.read_commission_closures` |  |
| CourseSectionEvaluationConfig | GET | `/course-section-evaluation-configs` | `evaluation.read_evaluation_settings` |  |
| CourseSectionEvaluationConfig | GET | `/course-section-evaluation-configs/{courseSectionId}` | `evaluation.read_evaluation_settings` |  |
| CourseSectionEvaluationConfig | POST | `/course-section-evaluation-configs/{courseSectionId}/approve` | `evaluation.review_section_evaluation_config` |  |
| CourseSectionEvaluationConfig | POST | `/course-section-evaluation-configs/{courseSectionId}/reject` | `evaluation.review_section_evaluation_config` |  |
| EvaluationScheme | GET | `/evaluation-schemes` | `evaluation.read_evaluation_settings` |  |
| EvaluationScheme | POST | `/evaluation-schemes` | `evaluation.manage_evaluation_schemes` |  |
| EvaluationScheme | PUT | `/evaluation-schemes/{id}` | `evaluation.manage_evaluation_schemes` |  |
| ExamBoardActa | GET | `/exam-boards/{id}/acta` | `evaluation.read_exam_boards` | exam-board-tribunal |
| ExamBoardChange | POST | `/exam-boards/{id}/reschedule` | `evaluation.manage_exam_boards` |  |
| ExamBoardChange | POST | `/exam-boards/{id}/cancel` | `evaluation.cancel_exam_board` |  |
| ExamBoardChange | POST | `/exam-boards/{id}/reopen` | `evaluation.reopen_exam_board` |  |
| ExamBoard | POST | `/exam-boards` | `evaluation.manage_exam_boards` |  |
| ExamBoard | GET | `/exam-boards` | `evaluation.read_exam_boards` |  |
| ExamBoard | GET | `/exam-boards/{id}` | `evaluation.read_exam_boards` | exam-board-tribunal |
| ExamBoard | POST | `/exam-boards/{id}/tribunal` | `evaluation.manage_exam_boards` |  |
| ExamBoard | POST | `/exam-boards/{id}/close` | `evaluation.close_exam_board` |  |
| ExamBoard | GET | `/exam-boards/{id}/registrations` | `evaluation.read_exam_boards` | exam-board-tribunal |
| ExamBoardFinalGrades | PUT | `/exam-boards/{id}/final-grades` | `evaluation.record_exam_board_final_grades` | exam-board-tribunal |
| ExamBoardRegistration | POST | `/exam-boards/{id}/registrations` | `evaluation.manage_exam_boards` |  |
| ExamBoardRegistration | POST | `/exam-board-registrations/{id}/withdraw` | `evaluation.manage_exam_boards` |  |
| ExamRecovery | POST | `/grade-items/{id}/recovery` | `evaluation.record_exam_recovery` | grade-item-instructor |
| GradeCorrection | POST | `/grade-items/{id}/corrections` | `evaluation.correct_published_grade` |  |
| GradeCorrection | GET | `/grade-items/{id}/audit` | `evaluation.read_grade_oversight` |  |
| GradeItem | POST | `/section-enrollments/{id}/grade-items` | `evaluation.load_grade_item` | section-enrollment-instructor |
| GradeItem | POST | `/course-section-enrollments/{id}/grade-items` | `evaluation.load_grade_item` | course-section-enrollment-instructor |
| GradeItem | GET | `/section-enrollments/{id}/grade-items` | `evaluation.read_grade_items` |  |
| GradeItem | GET | `/course-section-enrollments/{id}/grade-items` | `evaluation.read_grade_items` |  |
| GradePublication | POST | `/program-sections/{id}/grade-items/publish` | `evaluation.publish_grades` | section-instructor |
| GradePublication | POST | `/course-sections/{id}/grade-items/publish` | `evaluation.publish_grades` | course-section-instructor |
| MeExamBoardRegistration | GET | `/me/exam-boards` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeExamBoardRegistration | GET | `/me/exam-board-registrations` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeExamBoardRegistration | POST | `/me/exam-board-registrations` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeExamBoardRegistration | POST | `/me/exam-board-registrations/{id}/withdraw` | autenticado (autoservicio /me, SecurityConfig) | exam-board-registration |
| MeSectionEvaluationConfig | GET | `/me/section-evaluation-configs` | rol: `hasRole('DOCENTE')` |  |
| MeSectionEvaluationConfig | GET | `/me/section-evaluation-configs/{sectionId}` | rol: `hasRole('DOCENTE')` | section-instructor |
| MeSectionEvaluationConfig | PUT | `/me/section-evaluation-configs/{sectionId}` | rol: `hasRole('DOCENTE')` | section-instructor |
| MeSectionEvaluationConfig | POST | `/me/section-evaluation-configs/{sectionId}/submit` | rol: `hasRole('DOCENTE')` | section-instructor |
| MeSectionEvaluationConfig | GET | `/me/course-section-evaluation-configs` | rol: `hasRole('DOCENTE')` |  |
| MeSectionEvaluationConfig | GET | `/me/course-section-evaluation-configs/{courseSectionId}` | rol: `hasRole('DOCENTE')` | course-section-instructor |
| MeSectionEvaluationConfig | PUT | `/me/course-section-evaluation-configs/{courseSectionId}` | rol: `hasRole('DOCENTE')` | course-section-instructor |
| MeSectionEvaluationConfig | POST | `/me/course-section-evaluation-configs/{courseSectionId}/submit` | rol: `hasRole('DOCENTE')` | course-section-instructor |
| PendingTermClosure | GET | `/commission-closures/pending-term-closures` | `evaluation.read_commission_closures` |  |
| SectionEvaluationConfig | GET | `/section-evaluation-configs` | `evaluation.read_evaluation_settings` |  |
| SectionEvaluationConfig | GET | `/section-evaluation-configs/{sectionId}` | `evaluation.read_evaluation_settings` |  |
| SectionEvaluationConfig | POST | `/section-evaluation-configs/{sectionId}/approve` | `evaluation.review_section_evaluation_config` |  |
| SectionEvaluationConfig | POST | `/section-evaluation-configs/{sectionId}/reject` | `evaluation.review_section_evaluation_config` |  |
| StaffGradeGrid | GET | `/staff/program-sections/{id}/grade-grid` | `evaluation.read_grade_oversight` |  |
| StaffGradeGrid | GET | `/staff/course-sections/{id}/grade-grid` | `evaluation.read_grade_oversight` |  |
| TeacherGradeGrid | GET | `/program-sections/{id}/grade-grid` | `evaluation.read_grade_grid` | section-instructor |
| TeacherGradeGrid | GET | `/course-sections/{id}/grade-grid` | `evaluation.read_grade_grid` | course-section-instructor |

### Estructura académica (134)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| MeAcademicRecord | GET | `/me/schedule` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeAcademicRecord | GET | `/me/section-enrollments/{id}/attendance` | autenticado (autoservicio /me, SecurityConfig) | section-enrollment |
| MeAcademicRecord | GET | `/me/section-enrollments/{id}/attendance/risk` | autenticado (autoservicio /me, SecurityConfig) | section-enrollment |
| MeAcademicRecord | GET | `/me/section-enrollments/{id}/grade-items` | autenticado (autoservicio /me, SecurityConfig) | section-enrollment |
| MeAcademicRecord | POST | `/me/attendance/{id}/justify` | autenticado (autoservicio /me, SecurityConfig) | attendance-student |
| MeCalendarFeed | GET | `/me/calendar` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeCalendarFeed | GET | `/me/calendar/feed` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeCalendarFeed | POST | `/me/calendar/feed/token` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeCalendarFeed | DELETE | `/me/calendar/feed/token` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeCalendarFeed | GET | `/me/calendar/export.ics` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeCourseEnrollmentDetail | GET | `/me/course-enrollments/{id}` | autenticado (autoservicio /me, SecurityConfig) | course-enrollment |
| MeCourseSectionEnrollment | GET | `/me/course-section-enrollments` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeCourseSectionEnrollment | GET | `/me/course-section-enrollments/{id}` | autenticado (autoservicio /me, SecurityConfig) | course-section-enrollment |
| MeCourseSectionEnrollment | GET | `/me/course-section-enrollments/{id}/attendance` | autenticado (autoservicio /me, SecurityConfig) | course-section-enrollment |
| MeCourseSectionEnrollment | GET | `/me/course-section-enrollments/{id}/attendance/risk` | autenticado (autoservicio /me, SecurityConfig) | course-section-enrollment |
| MeCourseSectionEnrollment | GET | `/me/course-section-enrollments/{id}/grade-items` | autenticado (autoservicio /me, SecurityConfig) | course-section-enrollment |
| PublicCalendarFeed | GET | `/public/calendar/{token}.ics` | pública |  |
| AcademicOfferingCycle | POST | `/academic-offering-cycles` | `academicstructure.manage_offering_cycle` |  |
| AcademicOfferingCycle | GET | `/academic-offering-cycles` | autenticado |  |
| AcademicOfferingCycle | GET | `/academic-offering-cycles/{id}` | autenticado |  |
| AcademicOfferingCycle | POST | `/academic-offering-cycles/{id}/sections` | `academicstructure.manage_offering_cycle` |  |
| AcademicOfferingCycle | POST | `/academic-offering-cycles/{id}/submit` | `academicstructure.manage_offering_cycle` |  |
| AcademicOfferingCycle | POST | `/academic-offering-cycles/{id}/approve` | `academicstructure.review_offering_cycle` |  |
| AcademicOfferingCycle | POST | `/academic-offering-cycles/{id}/reject` | `academicstructure.review_offering_cycle` |  |
| AcademicOfferingCycle | GET | `/academic-offering-cycles/{id}/sections` | autenticado |  |
| AcademicOfferingCycle | GET | `/academic-offering-cycles/{id}/conflicts` | `academicstructure.read_offering_cycle_conflicts` |  |
| AcademicOfferingCycle | POST | `/subject-sections/{id}/modification-request` | `academicstructure.request_section_modification` |  |
| AcademicOfferingCycle | POST | `/subject-sections/{id}/modification-request/approve` | `academicstructure.review_section_modification` |  |
| AcademicOfferingCycle | POST | `/subject-sections/{id}/modification-request/reject` | `academicstructure.review_section_modification` |  |
| AcademicReadiness | GET | `/academic-readiness/incomplete` | `academicstructure.manage_program_cohorts` |  |
| Classroom | POST | `/classrooms` | `academicstructure.manage_classrooms` |  |
| Classroom | GET | `/classrooms` | autenticado |  |
| Classroom | POST | `/classrooms/{id}/deactivate` | `academicstructure.manage_classrooms` |  |
| Classroom | GET | `/terms/{id}/classrooms/availability` | autenticado |  |
| Classroom | GET | `/classrooms/{id}/occupancy` | `academicstructure.read_classroom_occupancy` |  |
| Course | GET | `/courses/{id}/readiness` | `academicstructure.manage_courses` |  |
| Course | POST | `/courses` | `academicstructure.manage_courses` |  |
| Course | PUT | `/courses/{id}` | `academicstructure.manage_courses` |  |
| Course | POST | `/courses/{id}/deactivate` | `academicstructure.change_course_status` |  |
| Course | POST | `/courses/{id}/activate` | `academicstructure.change_course_status` |  |
| Course | GET | `/courses` | **sin protección explícita** (solo autenticado) |  |
| Course | PUT | `/courses/{id}/catalog-visibility` | `academicstructure.change_catalog_visibility` |  |
| Course | GET | `/courses/{id}` | **sin protección explícita** (solo autenticado) |  |
| Course | GET | `/courses/{id}/pricing` | **sin protección explícita** (solo autenticado) |  |
| CourseSection | PUT | `/course-sections/{id}` | `academicstructure.manage_sections` |  |
| CourseSection | POST | `/course-sections/{id}/deactivate` | `academicstructure.change_section_status` |  |
| CourseSection | POST | `/course-sections/{id}/activate` | `academicstructure.change_section_status` |  |
| CourseSection | GET | `/course-subjects/{id}/sections` | **sin protección explícita** (solo autenticado) |  |
| CourseSection | GET | `/course-sections/{id}` | **sin protección explícita** (solo autenticado) |  |
| CourseSection | POST | `/course-sections/{id}/instructors` | `academicstructure.assign_section_instructor` |  |
| CourseSection | GET | `/course-sections/{id}/instructors` | **sin protección explícita** (solo autenticado) |  |
| CourseSection | DELETE | `/course-sections/{id}/instructors/{assignmentId}` | `academicstructure.remove_section_instructor` |  |
| CourseSubject | POST | `/courses/{id}/subjects` | `academicstructure.manage_courses` |  |
| CourseSubject | PUT | `/course-subjects/{id}` | `academicstructure.manage_courses` |  |
| CourseSubject | GET | `/courses/{id}/subjects` | **sin protección explícita** (solo autenticado) |  |
| CourseSubject | GET | `/course-subjects/{id}` | **sin protección explícita** (solo autenticado) |  |
| CourseSubject | POST | `/course-subjects/{id}/deactivate` | `academicstructure.change_course_status` |  |
| CourseSubject | POST | `/course-subjects/{id}/activate` | `academicstructure.change_course_status` |  |
| CurriculumPlan | GET | `/programs/{id}/curriculum-plans` | **sin protección explícita** (solo autenticado) |  |
| CurriculumPlan | POST | `/programs/{id}/curriculum-plans` | `academicstructure.manage_programs` |  |
| CurriculumPlan | GET | `/curriculum-plans/{id}` | **sin protección explícita** (solo autenticado) |  |
| CurriculumPlan | PUT | `/curriculum-plans/{id}` | `academicstructure.manage_programs` |  |
| CurriculumPlan | POST | `/curriculum-plans/{id}/activate` | `academicstructure.change_program_status` |  |
| CurriculumPlan | POST | `/curriculum-plans/{id}/expire` | `academicstructure.change_program_status` |  |
| CurriculumPlan | GET | `/curriculum-plans/{id}/subjects` | **sin protección explícita** (solo autenticado) |  |
| CurriculumPlan | POST | `/curriculum-plans/{id}/subjects` | `academicstructure.manage_programs` |  |
| ElectiveGroup | POST | `/elective-groups` | `academicstructure.manage_programs` |  |
| ElectiveGroup | PUT | `/elective-groups/{id}` | `academicstructure.manage_programs` |  |
| ElectiveGroup | GET | `/elective-groups` | **sin protección explícita** (solo autenticado) |  |
| ElectiveGroup | GET | `/elective-groups/{id}` | **sin protección explícita** (solo autenticado) |  |
| ElectiveGroup | GET | `/programs/{id}/elective-groups` | **sin protección explícita** (solo autenticado) |  |
| ElectiveGroup | POST | `/programs/{id}/elective-groups` | `academicstructure.manage_programs` |  |
| ElectiveGroup | DELETE | `/programs/{id}/elective-groups/{groupId}` | `academicstructure.manage_programs` |  |
| Holiday | GET | `/holidays` | **sin protección explícita** (solo autenticado) |  |
| Holiday | POST | `/holidays` | `academicstructure.manage_holidays` |  |
| Holiday | PUT | `/holidays/{id}` | `academicstructure.manage_holidays` |  |
| Holiday | DELETE | `/holidays/{id}` | `academicstructure.delete_holiday` |  |
| Instructor | GET | `/instructors` | `academicstructure.read_instructors` |  |
| MeTeachingSection | GET | `/me/teaching-sections` | rol: `hasRole('DOCENTE')` |  |
| ProgramCohort | POST | `/programs/{programId}/terms/{termId}/cohorts` | `academicstructure.manage_program_cohorts` |  |
| ProgramCohort | GET | `/cohorts/{id}/readiness` | `academicstructure.manage_program_cohorts` |  |
| ProgramCohort | POST | `/cohorts/{id}/open` | `academicstructure.manage_program_cohorts` |  |
| ProgramCohort | PUT | `/cohorts/{id}/responsible-preceptors` | `academicstructure.manage_preceptor_assignments` |  |
| Program | POST | `/programs` | `academicstructure.manage_programs` |  |
| Program | PUT | `/programs/{id}` | `academicstructure.manage_programs` |  |
| Program | POST | `/programs/{id}/deactivate` | `academicstructure.change_program_status` |  |
| Program | POST | `/programs/{id}/activate` | `academicstructure.change_program_status` |  |
| Program | GET | `/programs` | **sin protección explícita** (solo autenticado) |  |
| Program | PUT | `/programs/{id}/catalog-visibility` | `academicstructure.change_catalog_visibility` |  |
| Program | GET | `/programs/{id}` | **sin protección explícita** (solo autenticado) |  |
| Program | GET | `/programs/{id}/pricing` | **sin protección explícita** (solo autenticado) |  |
| ProgramSubject | POST | `/programs/{id}/subjects` | `academicstructure.manage_programs` |  |
| ProgramSubject | PUT | `/program-subjects/{id}` | `academicstructure.manage_programs` |  |
| ProgramSubject | GET | `/programs/{id}/subjects` | **sin protección explícita** (solo autenticado) |  |
| ProgramSubject | GET | `/program-subjects/{id}` | **sin protección explícita** (solo autenticado) |  |
| ProgramSubject | POST | `/program-subjects/{id}/deactivate` | `academicstructure.change_program_status` |  |
| ProgramSubject | POST | `/program-subjects/{id}/activate` | `academicstructure.change_program_status` |  |
| ProgramSubject | POST | `/program-subjects/{id}/prerequisites` | `academicstructure.manage_programs` |  |
| ProgramSubject | GET | `/program-subjects/{id}/prerequisites` | **sin protección explícita** (solo autenticado) |  |
| ProgramSubject | DELETE | `/program-subjects/prerequisites/{id}` | `academicstructure.manage_programs` |  |
| ProgramSubject | POST | `/program-subjects/{id}/corequisites` | `academicstructure.manage_programs` |  |
| ProgramSubject | GET | `/program-subjects/{id}/corequisites` | **sin protección explícita** (solo autenticado) |  |
| ProgramSubject | DELETE | `/program-subjects/corequisites/{id}` | `academicstructure.manage_programs` |  |
| SectionModificationPreview | POST | `/subject-sections/{id}/modification-request/preview` | `academicstructure.request_section_modification` |  |
| SectionModificationRequests | GET | `/section-modification-requests/pending` | `academicstructure.read_pending_section_modifications` |  |
| ShiftRange | GET | `/shift-ranges` | autenticado |  |
| ShiftRange | PUT | `/shift-ranges` | `academicstructure.manage_shift_ranges` |  |
| StaffAssignment | GET | `/staff/{id}/assignments` | `academicstructure.read_staff_assignments` | staff-record |
| Subject | POST | `/subjects` | `academicstructure.manage_subjects` |  |
| Subject | PUT | `/subjects/{id}` | `academicstructure.manage_subjects` |  |
| Subject | POST | `/subjects/{id}/submit-for-approval` | `academicstructure.manage_subjects` |  |
| Subject | POST | `/subjects/{id}/approve` | `academicstructure.review_subject` |  |
| Subject | POST | `/subjects/{id}/reject` | `academicstructure.review_subject` |  |
| Subject | POST | `/subjects/{id}/deactivate` | `academicstructure.change_subject_status` |  |
| Subject | POST | `/subjects/{id}/activate` | `academicstructure.change_subject_status` |  |
| Subject | GET | `/subjects` | **sin protección explícita** (solo autenticado) |  |
| Subject | GET | `/subjects/{id}` | **sin protección explícita** (solo autenticado) |  |
| SubjectSection | PUT | `/program-sections/{id}` | `academicstructure.manage_sections` |  |
| SubjectSection | POST | `/program-sections/{id}/deactivate` | `academicstructure.change_section_status` |  |
| SubjectSection | POST | `/program-sections/{id}/activate` | `academicstructure.change_section_status` |  |
| SubjectSection | GET | `/subjects/{id}/sections` | **sin protección explícita** (solo autenticado) |  |
| SubjectSection | GET | `/program-sections/{id}` | **sin protección explícita** (solo autenticado) |  |
| SubjectSection | POST | `/program-sections/{id}/instructors` | `academicstructure.assign_section_instructor` |  |
| SubjectSection | GET | `/program-sections/{id}/instructors` | **sin protección explícita** (solo autenticado) |  |
| SubjectSection | DELETE | `/program-sections/{id}/instructors/{assignmentId}` | `academicstructure.remove_section_instructor` |  |
| Term | POST | `/terms` | `academicstructure.manage_terms` |  |
| Term | PUT | `/terms/{id}` | `academicstructure.manage_terms` |  |
| Term | POST | `/terms/{id}/deactivate` | `academicstructure.change_term_status` |  |
| Term | POST | `/terms/{id}/activate` | `academicstructure.change_term_status` |  |
| Term | GET | `/terms` | **sin protección explícita** (solo autenticado) |  |
| Term | GET | `/terms/{id}` | **sin protección explícita** (solo autenticado) |  |
| Term | POST | `/terms/{id}/enrollment/open` | `academicstructure.manage_term_enrollment_window` |  |
| Term | POST | `/terms/{id}/enrollment/close` | `academicstructure.manage_term_enrollment_window` |  |
| Term | POST | `/terms/{id}/enrollment/clear-override` | `academicstructure.manage_term_enrollment_window` |  |

### Egreso (16)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| GraduationCertificate | GET | `/graduation-certificates` | `graduation.read_certificates` |  |
| GraduationCertificate | GET | `/graduation-certificates/{id}` | `graduation.read_certificates` |  |
| GraduationCertificate | POST | `/graduation-certificates/{id}/reissue` | `graduation.reissue_certificate` |  |
| GraduationCertificateReview | GET | `/graduation-certificate-reviews` | `graduation.review_imported_certificate` |  |
| GraduationCertificateReview | POST | `/graduation-certificate-reviews/{graduationRequestId}/enable` | `graduation.review_imported_certificate` |  |
| GraduationCertificateReview | POST | `/graduation-certificate-reviews/{graduationRequestId}/disable` | `graduation.review_imported_certificate` |  |
| GraduationCertificateReview | POST | `/graduation-certificate-reviews/batch` | `graduation.review_imported_certificate` |  |
| GraduationRequest | POST | `/graduation-requests/{id}/verify-debt` | `graduation.verify_debt` |  |
| GraduationRequest | GET | `/graduation-requests/{id}/debt-summary` | `graduation.read_debt_summary` |  |
| GraduationRequest | POST | `/graduation-requests/{id}/approve` | `graduation.approve_request` |  |
| GraduationRequest | POST | `/graduation-requests/{id}/reject` | `graduation.reject_request` |  |
| GraduationRequest | GET | `/program-enrollments/{id}/graduation-requests` | `graduation.read_requests` |  |
| GraduationRequest | GET | `/graduation-requests` | `graduation.read_requests` |  |
| GraduationRequest | GET | `/graduation-requests/{id}` | `graduation.read_requests` |  |
| MeGraduationRequest | POST | `/me/program-enrollments/{id}/graduation-request` | autenticado (autoservicio /me, SecurityConfig) | program-enrollment |
| MeGraduationRequest | GET | `/me/program-enrollments/{id}/graduation-request` | autenticado (autoservicio /me, SecurityConfig) | program-enrollment |

### Documentos y constancias (74)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| ApprovedSubjectsCertificate | POST | `/approved-subjects-certificates/{id}/revoke` | `certificate.revoke` |  |
| MeApprovedSubjectsCertificate | POST | `/me/approved-subjects-certificates` | autenticado (autoservicio /me, SecurityConfig) |  |
| GraduationCertificate | GET | `/graduation-certificates/eligible` | `certificate.issue` |  |
| GraduationCertificate | POST | `/graduation-certificates/preview` | `certificate.issue` |  |
| GraduationCertificate | POST | `/graduation-certificates/batch` | `certificate.issue` |  |
| GraduationCertificate | POST | `/graduation-certificates/{id}/revoke` | `certificate.revoke` |  |
| GraduationCertificate | POST | `/graduation-certificates` | `certificate.issue` |  |
| GraduationCertificate | GET | `/graduation-certificates/{id}/pdf` | `certificate.download` |  |
| MeGraduationCertificate | GET | `/me/certificates` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeGraduationCertificate | GET | `/me/certificates/{id}/pdf` | autenticado (autoservicio /me, SecurityConfig) |  |
| ExamBoardCertificate | GET | `/exam-boards/{id}/exam-certificates/candidates` | `certificate.exam_candidates_view` | exam-board-tribunal |
| ExamBoardCertificate | POST | `/exam-boards/{id}/exam-certificates/batch` | `certificate.exam_issue_batch` | exam-board-tribunal |
| ExamCertificate | GET | `/exam-certificates/{id}/pdf` | `certificate.exam_download` | exam-certificate-tribunal |
| ExamCertificate | POST | `/exam-certificates/{id}/revoke` | `certificate.revoke` |  |
| CertificateException | POST | `/certificate-exceptions` | `certificate.exceptions_request` |  |
| CertificateException | POST | `/certificate-exceptions/direct` | `certificate.exceptions_create_direct` |  |
| CertificateException | GET | `/certificate-exceptions` | `certificate.exceptions_view` |  |
| CertificateException | GET | `/certificate-exceptions/summary` | `certificate.exceptions_view` |  |
| CertificateException | GET | `/certificate-exceptions/{id}` | `certificate.exceptions_view` | certificate-exception |
| CertificateException | POST | `/certificate-exceptions/{id}/approve` | `certificate.exceptions_approve` |  |
| CertificateException | POST | `/certificate-exceptions/{id}/reject` | `certificate.exceptions_reject` |  |
| CertificateException | POST | `/certificate-exceptions/{id}/withdraw` | `certificate.exceptions_withdraw` | certificate-exception |
| MeRegularCertificate | POST | `/me/regular-certificates` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeRegularCertificate | GET | `/me/regular-certificates` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeRegularCertificate | GET | `/me/regular-certificates/eligibility` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeRegularCertificate | GET | `/me/regular-certificates/{id}/pdf` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeRegularCertificate | DELETE | `/me/regular-certificate-requests/{id}` | autenticado (autoservicio /me, SecurityConfig) |  |
| RegularCertificate | GET | `/regular-certificates/eligibility` | `certificate.regular_view` |  |
| RegularCertificate | POST | `/regular-certificates` | `certificate.issue` |  |
| RegularCertificate | GET | `/regular-certificates` | `certificate.regular_view` |  |
| RegularCertificate | GET | `/regular-certificates/{id}` | `certificate.regular_view` |  |
| RegularCertificate | POST | `/regular-certificates/{id}/revoke` | `certificate.revoke` |  |
| RegularCertificate | GET | `/regular-certificates/{id}/pdf` | `certificate.download` |  |
| RegularCertificateRequest | POST | `/regular-certificate-requests/{id}/reject` | `certificate.regular_requests_reject` |  |
| RegularCertificateRequest | GET | `/regular-certificate-requests` | `certificate.regular_requests_view` |  |
| RegularCertificateSettings | GET | `/certificate-settings/regular` | `certificate.regular_settings_view` |  |
| RegularCertificateSettings | PUT | `/certificate-settings/regular` | `certificate.regular_settings_manage` |  |
| CertificateSignatory | GET | `/certificate-signatories` | `certificate.signers_view` |  |
| CertificateSignatory | GET | `/certificate-signatories/{id}` | `certificate.signers_view` |  |
| CertificateSignatory | POST | `/certificate-signatories` | `certificate.signers_manage` |  |
| CertificateSignatory | PUT | `/certificate-signatories/{id}` | `certificate.signers_manage` |  |
| CertificateSignatory | POST | `/certificate-signatories/{id}/deactivate` | `certificate.signers_manage` |  |
| CertificateSignatory | POST | `/certificate-signatories/{id}/activate` | `certificate.signers_manage` |  |
| CertificateSignatory | PUT | `/certificate-signatories/{id}/signature` | `certificate.signers_manage` |  |
| CertificateSignatory | DELETE | `/certificate-signatories/{id}/signature` | `certificate.signers_manage` |  |
| CertificateSignatory | GET | `/certificate-signatories/{id}/signature` | `certificate.signers_view` |  |
| CertificateTemplate | GET | `/certificate-templates/{kind}` | `certificate.templates_view` |  |
| CertificateTemplate | GET | `/certificate-templates/{kind}/versions` | `certificate.templates_view` |  |
| CertificateTemplate | GET | `/certificate-templates/{kind}/versions/{number}` | `certificate.templates_view` |  |
| CertificateTemplate | PUT | `/certificate-templates/{kind}/draft` | `certificate.templates_manage` |  |
| CertificateTemplate | DELETE | `/certificate-templates/{kind}/draft` | `certificate.templates_manage` |  |
| CertificateTemplate | POST | `/certificate-templates/{kind}/publish` | `certificate.templates_manage` |  |
| CertificateTemplate | POST | `/certificate-templates/{kind}/images` | `certificate.templates_manage` |  |
| CertificateTemplate | GET | `/certificate-templates/{kind}/images/{id}` | `certificate.templates_view` |  |
| CertificateTemplate | POST | `/certificate-templates/{kind}/preview` | rol: `hasRole('DIRECTOR') or (hasRole('ADMINISTRATIVO') and #request.source().name() == 'PUBLISHED')` |  |
| DocumentCertificateTemplate | GET | `/certificate-templates/documents/{documentType}` | `certificate.templates_view` |  |
| DocumentCertificateTemplate | GET | `/certificate-templates/documents/{documentType}/versions` | `certificate.templates_view` |  |
| DocumentCertificateTemplate | GET | `/certificate-templates/documents/{documentType}/versions/{number}` | `certificate.templates_view` |  |
| DocumentCertificateTemplate | PUT | `/certificate-templates/documents/{documentType}/draft` | `certificate.templates_manage` |  |
| DocumentCertificateTemplate | DELETE | `/certificate-templates/documents/{documentType}/draft` | `certificate.templates_manage` |  |
| DocumentCertificateTemplate | POST | `/certificate-templates/documents/{documentType}/publish` | `certificate.templates_manage` |  |
| DocumentCertificateTemplate | POST | `/certificate-templates/documents/{documentType}/images` | `certificate.templates_manage` |  |
| DocumentCertificateTemplate | GET | `/certificate-templates/documents/{documentType}/images/{id}` | `certificate.templates_view` |  |
| DocumentCertificateTemplate | POST | `/certificate-templates/documents/{documentType}/preview` | rol: `hasRole('DIRECTOR') or (hasRole('ADMINISTRATIVO') and #request.source().name() == 'PUBLISHED')` |  |
| PublicDocument | GET | `/public/documents/{code}` | pública |  |
| DocumentDebtException | POST | `/document-debt-exceptions` | `document.debt-exception.issue` (sin herencia) |  |
| DocumentDebtException | GET | `/document-debt-exceptions` | `document.debt-exception.issue` (sin herencia) |  |
| DocumentDebtException | GET | `/document-debt-exceptions/{id}/pdf` | `document.debt-exception.issue` (sin herencia) |  |
| DocumentIssuanceSettings | GET | `/certificate-settings/documents` | `certificate.document_settings_view` |  |
| DocumentIssuanceSettings | PUT | `/certificate-settings/documents` | `certificate.document_settings_manage` |  |
| MeOwnDocument | POST | `/me/documents/{type}` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeProcedure | GET | `/me/procedures/{type}/eligibility` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeProcedure | GET | `/me/procedures/approved` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeProcedure | GET | `/me/procedures/approved/{documentType}/{id}/pdf` | autenticado (autoservicio /me, SecurityConfig) |  |

### Personas y accesos (60)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| Auth | POST | `/auth/register` | pública |  |
| Auth | POST | `/auth/login` | pública |  |
| Auth | POST | `/auth/google` | pública |  |
| Auth | POST | `/auth/google/register` | pública |  |
| Auth | POST | `/auth/refresh` | pública |  |
| Auth | POST | `/auth/logout` | pública |  |
| Auth | POST | `/auth/forgot-password` | pública |  |
| Auth | POST | `/auth/verify-reset-code` | pública |  |
| Auth | POST | `/auth/reset-password` | pública |  |
| Auth | POST | `/auth/activate` | pública |  |
| Auth | POST | `/auth/activation-token/status` | pública |  |
| CancelEmailChange | POST | `/cancel-email-change` | pública |  |
| InstitutionAcademicSettings | GET | `/institution/academic-settings` | `identity.read_academic_settings` |  |
| InstitutionAcademicSettings | PUT | `/institution/academic-settings` | `identity.update_academic_settings` |  |
| Institution | GET | `/institutions` | pública |  |
| LegalDocument | GET | `/legal/documents/current` | pública |  |
| LegalDocument | GET | `/me/legal-acceptances/pending` | autenticado (autoservicio /me, SecurityConfig) |  |
| LegalDocument | POST | `/me/legal-acceptances` | autenticado (autoservicio /me, SecurityConfig) |  |
| LegalDocument | GET | `/legal-acceptances` | `identity.read_legal_acceptances` |  |
| LegalDocument | POST | `/auth/legal/guardian-confirmation` | pública |  |
| LegalDocument | POST | `/me/legal-acceptances/guardian-confirmation/resend` | autenticado (autoservicio /me, SecurityConfig) |  |
| LegalDocument | GET | `/me/newsletter-preference` | autenticado (autoservicio /me, SecurityConfig) |  |
| LegalDocument | PUT | `/me/newsletter-preference` | autenticado (autoservicio /me, SecurityConfig) |  |
| OwnerEmailChangeApproval | POST | `/email-change-preview` | pública |  |
| OwnerEmailChangeApproval | POST | `/approve-email-change` | pública |  |
| Permission | GET | `/permissions/catalog` | rol: `hasAnyRole('DIRECTOR', 'SUBDIRECTOR')` |  |
| Permission | GET | `/permissions/grid` | rol: `hasAnyRole('DIRECTOR', 'SUBDIRECTOR')` |  |
| Permission | PUT | `/permissions/grid` | rol: `hasRole('DIRECTOR')` |  |
| Permission | GET | `/permissions/discrepancies` | rol: `hasRole('DIRECTOR')` |  |
| Permission | GET | `/permissions/discrepancies/summary` | rol: `hasRole('DIRECTOR')` |  |
| Permission | PUT | `/permissions/modes` | rol: `hasRole('DIRECTOR')` |  |
| Person | GET | `/me` | autenticado |  |
| Person | PUT | `/me` | autenticado (autoservicio /me, SecurityConfig) |  |
| Person | PUT | `/me/password` | autenticado (autoservicio /me, SecurityConfig) |  |
| Person | GET | `/me/sessions` | autenticado (autoservicio /me, SecurityConfig) |  |
| Person | DELETE | `/me/sessions` | autenticado (autoservicio /me, SecurityConfig) |  |
| Person | DELETE | `/me/sessions/{id}` | autenticado (autoservicio /me, SecurityConfig) | session |
| Person | GET | `/me/notification-preferences` | autenticado (autoservicio /me, SecurityConfig) |  |
| Person | PUT | `/me/notification-preferences` | autenticado (autoservicio /me, SecurityConfig) |  |
| Person | POST | `/me/avatar` | autenticado (autoservicio /me, SecurityConfig) |  |
| Person | GET | `/me/avatar` | autenticado (autoservicio /me, SecurityConfig) |  |
| PreceptorAssignment | GET | `/preceptor-assignments` | **sin protección explícita** (solo autenticado) |  |
| PreceptorAssignment | POST | `/preceptor-assignments` | **sin protección explícita** (solo autenticado) |  |
| PreceptorAssignment | DELETE | `/preceptor-assignments/{id}` | **sin protección explícita** (solo autenticado) |  |
| PreceptorAssignment | PUT | `/preceptor-assignments/subject-sections/{subjectSectionId}` | **sin protección explícita** (solo autenticado) |  |
| PreceptorAssignment | PUT | `/preceptor-assignments/course-sections/{courseSectionId}` | **sin protección explícita** (solo autenticado) |  |
| Staff | POST | `/staff` | `identity.create_staff` |  |
| Staff | PUT | `/staff/{id}` | `identity.update_staff` |  |
| Staff | GET | `/staff` | `identity.read_staff` |  |
| Staff | GET | `/staff/{id}` | `identity.read_staff` |  |
| Staff | POST | `/staff/{id}/withdraw` | `identity.withdraw_staff` |  |
| Staff | POST | `/staff/{id}/reactivate` | `identity.reactivate_staff` |  |
| Staff | POST | `/staff/{id}/reset-password` | `identity.reset_staff_password` |  |
| Student | GET | `/students` | `identity.read_students` |  |
| Student | GET | `/students/{id}` | `identity.read_students` |  |
| Student | PUT | `/students/{id}` | `identity.withdraw_student` |  |
| Student | POST | `/students/{id}/withdraw` | `identity.withdraw_student` |  |
| Student | POST | `/students/{id}/reactivate` | `identity.reactivate_student` |  |
| Student | POST | `/students/{id}/reset-password` | `identity.reset_student_password` |  |
| VerifyEmail | GET | `/verify-email` | pública |  |

### Notificaciones (38)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| BroadcastAudience | GET | `/broadcasts/segment-catalog` | `notification.compose_broadcast` |  |
| BroadcastAudience | POST | `/broadcasts/audience-preview` | `notification.compose_broadcast` |  |
| BroadcastChannel | GET | `/broadcasts/channels` | `notification.compose_broadcast` |  |
| ContactConsent | GET | `/me/contact-consents` | autenticado (autoservicio /me, SecurityConfig) |  |
| ContactConsent | PUT | `/me/contact-consents` | autenticado (autoservicio /me, SecurityConfig) |  |
| PublicUnsubscribe | GET | `/public/unsubscribe/{token}` | pública |  |
| PublicUnsubscribe | POST | `/public/unsubscribe/{token}` | pública |  |
| BroadcastDraft | POST | `/broadcasts` | `notification.compose_broadcast` |  |
| BroadcastLifecycle | POST | `/broadcasts/{id}/confirm` | `notification.confirm_broadcast` |  |
| BroadcastLifecycle | POST | `/broadcasts/{id}/cancel` | `notification.cancel_broadcast` |  |
| BroadcastLifecycle | GET | `/broadcasts` | `notification.read_broadcasts` |  |
| BroadcastLifecycle | GET | `/broadcasts/{id}` | `notification.read_broadcasts` |  |
| BroadcastLifecycle | GET | `/broadcasts/{id}/recipients` | `notification.read_broadcasts` |  |
| MessageTemplate | GET | `/message-templates` | `notification.read_message_templates` |  |
| MessageTemplate | POST | `/message-templates` | `notification.create_message_template` |  |
| MessageTemplate | PUT | `/message-templates/{id}` | `notification.update_message_template` |  |
| MessageTemplate | DELETE | `/message-templates/{id}` | `notification.deactivate_message_template` |  |
| MessageTemplate | POST | `/message-templates/render-preview` | `notification.read_message_templates` |  |
| WhatsAppTemplateMapping | GET | `/institute-settings/notifications/whatsapp/templates` | `notification.read_whatsapp_templates` |  |
| WhatsAppTemplateMapping | POST | `/institute-settings/notifications/whatsapp/templates` | `notification.create_whatsapp_template` |  |
| WhatsAppTemplateMapping | PUT | `/institute-settings/notifications/whatsapp/templates/{id}` | `notification.update_whatsapp_template` |  |
| MeNotification | GET | `/me/notifications` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeNotification | GET | `/me/notifications/unread-count` | autenticado (autoservicio /me, SecurityConfig) |  |
| MeNotification | POST | `/me/notifications/{id}/read` | autenticado (autoservicio /me, SecurityConfig) | notification |
| SimulatedEmail | GET | `/notification-deliveries/simulated` | `notification.read_simulated_deliveries` | n/d |
| InvitationWave | POST | `/invitation-waves` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | GET | `/invitation-waves` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | GET | `/invitation-waves/settings` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | GET | `/invitation-waves/import-batches` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | GET | `/invitation-waves/{id}` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | GET | `/invitation-waves/{id}/recipients` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | GET | `/invitation-waves/{id}/report.csv` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | POST | `/invitation-waves/{id}/start` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | POST | `/invitation-waves/{id}/pause` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | POST | `/invitation-waves/{id}/resume` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | POST | `/invitation-waves/{id}/cancel` | **sin protección explícita** (solo autenticado) |  |
| InvitationWave | POST | `/invitation-waves/{id}/retry-failed` | **sin protección explícita** (solo autenticado) |  |
| CollectionReminderMetrics | GET | `/notification-metrics/collection-reminders` | `notification.read_collection_reminder_metrics` |  |

### Configuración institucional (17)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| BackupStatus | GET | `/backups/status` | rol: `hasAnyRole('DIRECTOR','PLATFORM_ADMIN')` |  |
| InstituteSettings | GET | `/institute-settings` | `platform.read_institute_settings` |  |
| InstituteSettings | PUT | `/institute-settings/payment-methods/{code}` | `platform.change_payment_methods` |  |
| InstituteSettings | PUT | `/institute-settings/billing-notifications` | `platform.change_billing_notifications` |  |
| InstituteSettings | GET | `/institute-settings/audit` | `platform.read_institute_settings_audit` |  |
| Modules | GET | `/me/modules` | autenticado |  |
| Modules | GET | `/public/modules` | pública |  |
| MyPaymentMethods | GET | `/me/payment-methods` | rol: `hasAnyRole('ALUMNO','DOCENTE','PRECEPTOR','ADMINISTRATIVO','DIRECTOR')` |  |
| PlatformAuditLog | GET | `/platform/audit-log` | rol: `PLATFORM_ADMIN` (SecurityConfig) |  |
| PlatformFeature | GET | `/platform/features` | rol: `PLATFORM_ADMIN` (SecurityConfig) |  |
| PlatformFeature | GET | `/platform/features/changes` | rol: `PLATFORM_ADMIN` (SecurityConfig) |  |
| PlatformFeature | GET | `/platform/features/{code}/preview` | rol: `PLATFORM_ADMIN` (SecurityConfig) |  |
| PlatformFeature | PUT | `/platform/features/{code}` | rol: `PLATFORM_ADMIN` (SecurityConfig) |  |
| PlatformProvisioning | GET | `/platform/provisioning/first-director/status` | rol: `PLATFORM_ADMIN` (SecurityConfig) |  |
| PlatformProvisioning | POST | `/platform/provisioning/first-director` | rol: `PLATFORM_ADMIN` (SecurityConfig) |  |
| WhatsAppApiSettings | GET | `/institute-settings/notifications/whatsapp` | `platform.read_whatsapp_settings` |  |
| WhatsAppApiSettings | PUT | `/institute-settings/notifications/whatsapp` | `platform.change_whatsapp_settings` |  |

### Auditoría e importación (14)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| DataImport | POST | `/data-imports` | `dataimport.create` |  |
| DataImport | GET | `/data-imports` | `dataimport.read` |  |
| DataImport | GET | `/data-imports/{id}` | `dataimport.read` |  |
| DataImport | POST | `/data-imports/{id}/files/{entityType}` | `dataimport.upload` |  |
| DataImport | POST | `/data-imports/{id}/validate` | `dataimport.validate` |  |
| DataImport | POST | `/data-imports/{id}/commit` | `dataimport.commit` |  |
| DataImport | GET | `/data-imports/{id}/errors` | `dataimport.read` |  |
| DataImport | POST | `/data-imports/{id}/retry` | `dataimport.commit` |  |
| DataImport | POST | `/data-imports/{id}/seal` | `dataimport.seal` |  |
| DataImport | POST | `/data-imports/{id}/rollback` | `dataimport.rollback` |  |
| DataImport | GET | `/data-imports/{id}/rollback-preview` | `dataimport.read` |  |
| DataImport | GET | `/data-imports/{id}/report.csv` | `dataimport.download` |  |
| DataImport | GET | `/data-imports/templates/{entityType}` | `dataimport.download` |  |
| AuditLog | GET | `/audit-log` | `audit.read` |  |

### Sin categoría clara (1)

| Controller | Método | Ruta | Permiso o regla | Ownership |
|---|---|---|---|---|
| SentryTunnel | POST | `/public/monitoring/tunnel?` | **sin protección explícita** (solo autenticado) | n/d |

## Mapeo categoría y módulo

| Categoría | Módulos de código | Paquetes de controllers sin código |
|---|---|---|
| Avisos | `announcement` | `announcement/controller` |
| Facturación | `billing` | `billing/advanceenrollmentfee`, `billing/annualupfront`, `billing/controller`, `billing/discount`, `billing/note`, `billing/payment` |
| Inscripciones | `enrollment`, `informative_session` | `enrollment/controller` |
| Asistencia | `attendance` |  |
| Evaluación | `evaluation` | `evaluation/controller` |
| Estructura académica | `academicstructure` | `academicrecord/controller`, `academicstructure/controller` |
| Egreso | `graduation` | `graduation/controller` |
| Documentos y constancias | `certificate`, `document` | `graduation/certificate`, `graduation/procedure` |
| Personas y accesos | `identity` | `identity/controller` |
| Notificaciones | `notification` | `notification/broadcast`, `notification/controller`, `notification/invitation` |
| Configuración institucional | `platform` | `platform/controller` |
| Auditoría e importación | `audit`, `dataimport` |  |
| Sin categoría clara |  | `shared/errortracking` |

## Chequeos por nombre de rol pendientes

Los que la migración tiene que eliminar o convertir a permiso. Incluyen además las **479 anotaciones `@RequiresPermission`** que todavía llevan `legacyRoles` (y se borran cuando el módulo pase a ENFORCE). Se excluyen `shared/permission` y, listados aparte, `config/` y `shared/audit` (infraestructura que lee roles sin decidir negocio).

### chequeo programático (61)

- `attendance/controller/AttendanceController.java:322` `boolean isTeacher = SecurityContextHolder.getContext().getAuthentication().getAuthorities().stream()`
- `attendance/controller/AttendanceController.java:323` `.anyMatch(authority -> authority.getAuthority().equals("ROLE_DOCENTE"));`
- `graduation/certificate/regular/controller/CertificateExceptionController.java:35` `private static final String DIRECTOR_AUTHORITY = "ROLE_DIRECTOR";`
- `graduation/certificate/regular/controller/CertificateExceptionController.java:115` `return authentication.getAuthorities().stream().anyMatch(authority -> DIRECTOR_AUTHORITY.equals(authority.getAuthority()));`
- `identity/controller/StaffController.java:101` `return SecurityContextHolder.getContext().getAuthentication().getAuthorities().stream()`
- `identity/controller/StaffController.java:102` `.anyMatch(authority -> "ROLE_DIRECTOR".equals(authority.getAuthority()));`
- `identity/controller/StudentController.java:101` `var authorities = SecurityContextHolder.getContext().getAuthentication().getAuthorities();`
- `identity/controller/StudentController.java:102` `boolean isDirector = authorities.stream().anyMatch(authority -> "ROLE_DIRECTOR".equals(authority.getAuthority()));`
- `identity/controller/StudentController.java:103` `boolean isAdministrative = authorities.stream().anyMatch(authority -> "ROLE_ADMINISTRATIVO".equals(authority.getAuthority()));`
- `identity/controller/StudentController.java:104` `boolean isDeputyDirector = authorities.stream().anyMatch(authority -> "ROLE_SUBDIRECTOR".equals(authority.getAuthority()));`
- `identity/api/StaffRecordAccessChecker.java:19` `private static final String ROLE_PREFIX = "ROLE_";`
- `identity/api/StaffRecordAccessChecker.java:33` `List<String> actorRoles = authentication.getAuthorities().stream()`
- `identity/api/StaffRecordAccessChecker.java:35` `.filter(authority -> authority.startsWith(ROLE_PREFIX))`
- `identity/api/StaffRecordAccessChecker.java:36` `.map(authority -> authority.substring(ROLE_PREFIX.length()))`
- `identity/api/PersonNameFinder.java:44` `.and(PersonSpecifications.withoutRoleNamed(PlatformAdminProvisioner.ROLE_NAME)), limit);`
- `identity/api/PersonNameFinder.java:50` `.and(PersonSpecifications.withRoleNamed(PlatformAdminProvisioner.ROLE_NAME)), limit);`
- `identity/api/StudentRoleGranter.java:11` `private static final String ROLE_ALUMNO = "ALUMNO";`
- `identity/api/StudentRoleGranter.java:20` `boolean alreadyGranted = person.getRoles().stream().anyMatch(r -> r.getName().equals(ROLE_ALUMNO));`
- `identity/api/StudentRoleGranter.java:24` `Role studentRole = roleRepository.findByName(ROLE_ALUMNO).orElseThrow(() -> new RoleNotFoundException(ROLE_ALUMNO));`
- `identity/specialist/PermissionGridRoles.java:27` `&& authentication.getAuthorities().stream().anyMatch(authority -> ("ROLE_" + DIRECTOR).equals(authority.getAuthority()));`
- `identity/specialist/PlatformAdminProvisioner.java:22` `public static final String ROLE_NAME = "PLATFORM_ADMIN";`
- `identity/specialist/PlatformAdminProvisioner.java:57` `if (personRepository.existsByRoles_Name(ROLE_NAME)) {`
- `identity/specialist/PlatformAdminProvisioner.java:65` `Role role = roleRepository.findByName(ROLE_NAME).orElseThrow(() -> new RoleNotFoundException(ROLE_NAME));`
- `platform/controller/BackupStatusController.java:24` `BackupStatusViewer viewer = BackupStatusViewer.fromAuthorities(authentication.getAuthorities().stream()`
- `platform/domain/BackupStatusViewer.java:8` `private static final String PLATFORM_ADMIN_AUTHORITY = "ROLE_PLATFORM_ADMIN";`
- `shared/module/CatalogPriceVisibilityPolicy.java:11` `private static final String STUDENT_AUTHORITY = "ROLE_ALUMNO";`
- `shared/module/CatalogPriceVisibilityPolicy.java:29` `return authentication.getAuthorities().stream()`
- `dataimport/importer/PersonImportDefinition.java:81` `errors.add(error("role", "ROLE_INVALID", "El rol debe ser STUDENT o INSTRUCTOR"));`
- `evaluation/controller/ExamBoardActaController.java:26` `private static final Set<String> STAFF_WITH_FULL_ACCESS = Set.of("ROLE_PRECEPTOR", "ROLE_ADMINISTRATIVO", "ROLE_DIRECTOR");`
- `evaluation/controller/ExamBoardActaController.java:40` `Long tribunalInstructorId = isTeacherOnly(authentication) ? currentInstructorService.resolveCurrentInstructor().getId() : null;`
- `evaluation/controller/ExamBoardActaController.java:48` `private boolean isTeacherOnly(Authentication authentication) {`
- `evaluation/controller/ExamBoardActaController.java:49` `return authentication.getAuthorities().stream()`
- `evaluation/controller/CommissionClosureController.java:56` `private static final Set<String> STAFF_AUTHORITIES = Set.of("ROLE_PRECEPTOR", "ROLE_ADMINISTRATIVO", "ROLE_DIRECTOR");`
- `evaluation/controller/CommissionClosureController.java:222` `boolean staff = authentication.getAuthorities().stream()`
- `evaluation/controller/ExamBoardController.java:30` `private static final Set<String> STAFF_WITH_FULL_ACCESS = Set.of("ROLE_PRECEPTOR", "ROLE_ADMINISTRATIVO", "ROLE_DIRECTOR");`
- `evaluation/controller/ExamBoardController.java:40` `private boolean isTeacherOnly(Authentication authentication) {`
- `evaluation/controller/ExamBoardController.java:41` `return authentication.getAuthorities().stream()`
- `evaluation/controller/ExamBoardController.java:47` `if (isTeacherOnly(authentication)) {`
- `evaluation/controller/ExamBoardController.java:62` `List<ExamBoard> examBoards = isTeacherOnly(authentication)`
- `evaluation/api/ExamBoardAttendanceReader.java:25` `private static final Set<String> STAFF_AUTHORITIES = Set.of("ROLE_DIRECTOR", "ROLE_ADMINISTRATIVO");`
- `evaluation/api/ExamBoardAttendanceReader.java:101` `return authentication != null && authentication.getAuthorities().stream()`
- `announcement/controller/AnnouncementController.java:179` `return SecurityContextHolder.getContext().getAuthentication().getAuthorities().stream()`
- `announcement/controller/AnnouncementController.java:180` `.anyMatch(authority -> authority.getAuthority().equals("ROLE_DIRECTOR") \|\| authority.getAuthority().equals("ROLE_PRECEPTOR"));`
- `announcement/controller/AnnouncementController.java:185` `"announcement.view_read_receipts", "ROLE_PRECEPTOR,ROLE_DIRECTOR");`
- `announcement/specialist/SectionMembershipChecker.java:20` `private static final String DIRECTOR_AUTHORITY = "ROLE_DIRECTOR";`
- `announcement/specialist/SectionMembershipChecker.java:47` `return authentication != null && authentication.getAuthorities().stream()`
- `billing/note/service/CreditNoteActorResolver.java:10` `private static final String DIRECTOR_AUTHORITY = "ROLE_DIRECTOR";`
- `billing/note/service/CreditNoteActorResolver.java:24` `return authentication != null && authentication.getAuthorities().stream().anyMatch(authority -> DIRECTOR_AUTHORITY.equals(authority.getAuthority()));`
- `billing/configuration/service/BillingActorResolver.java:10` `private static final String DIRECTOR_AUTHORITY = "ROLE_DIRECTOR";`
- `billing/configuration/service/BillingActorResolver.java:29` `return authentication != null && authentication.getAuthorities().stream().anyMatch(authority -> DIRECTOR_AUTHORITY.equals(authority.getAuthority()));`
- `billing/payment/service/PaymentActorResolver.java:11` `private static final String DIRECTOR_AUTHORITY = "ROLE_DIRECTOR";`
- `billing/payment/service/PaymentActorResolver.java:25` `return authentication != null && authentication.getAuthorities().stream().anyMatch(authority -> DIRECTOR_AUTHORITY.equals(authority.getAuthority()));`
- `billing/discount/service/DiscountActorResolver.java:10` `private static final String DIRECTOR_AUTHORITY = "ROLE_DIRECTOR";`
- `billing/discount/service/DiscountActorResolver.java:24` `return authentication != null && authentication.getAuthorities().stream().anyMatch(authority -> DIRECTOR_AUTHORITY.equals(authority.getAuthority()));`
- `billing/authorization/service/DirectorAuthorizationHandler.java:20` `return PreProcessingResult.requireAuthorization(AuthorizationRole.DIRECTOR, context.authorizationReason());`
- `billing/authorization/service/DirectorAuthorizationHandler.java:22` `return PreProcessingResult.requireAuthorizationUntil(AuthorizationRole.DIRECTOR, context.authorizationReason(), context.authorizationExpiresOn());`
- `billing/authorization/service/AuthorizationCallerAccess.java:24` `if (AuthorizationRole.DIRECTOR.isSatisfiedByAnyOf(roles)) {`
- `billing/authorization/service/AuthorizationCallerAccess.java:41` `if (!AuthorizationRole.DIRECTOR.isSatisfiedByAnyOf(currentRoleNames())) {`
- `billing/authorization/service/AuthorizationCallerAccess.java:57` `return authentication.getAuthorities().stream()`
- `billing/invoice/dto/ReceiptUploader.java:9` `private static final List<String> ROLE_PRIORITY = List.of("DIRECTOR", "SUBDIRECTOR", "ADMINISTRATIVO", "PRECEPTOR", "DOCENTE", "ALUMNO");`
- `billing/invoice/dto/ReceiptUploader.java:16` `String role = ROLE_PRIORITY.stream().filter(roleNames::contains).findFirst().orElse(null);`

### constante legacyRoles (5)

- `attendance/specialist/AttendanceChangeRequestScopeResolver.java:16` `private static final String FULL_QUEUE_LEGACY_ROLES = "ROLE_ADMINISTRATIVO,ROLE_SUBDIRECTOR,ROLE_DIRECTOR";`
- `identity/controller/PreceptorAssignmentController.java:36` `private static final String LEGACY_ROLES = "ROLE_ADMINISTRATIVO,ROLE_DIRECTOR";`
- `notification/invitation/controller/InvitationWaveController.java:53` `private static final String LEGACY_ROLES = "ROLE_ADMINISTRATIVO,ROLE_DIRECTOR";`
- `notification/invitation/controller/InvitationWaveController.java:55` `private static final String READ_STUDENTS_LEGACY_ROLES = "ROLE_PRECEPTOR,ROLE_ADMINISTRATIVO,ROLE_DIRECTOR";`
- `enrollment/controller/InformativeSessionController.java:24` `private static final String LEGACY_ROLES = "ROLE_PRECEPTOR,ROLE_DIRECTOR";`

### PreAuthorize por rol (60)

- `graduation/certificate/template/controller/DocumentCertificateTemplateController.java:148` `@PreAuthorize("hasRole('DIRECTOR') or (hasRole('ADMINISTRATIVO') and #request.source().name() == 'PUBLISHED')")`
- `graduation/certificate/template/controller/CertificateTemplateController.java:146` `@PreAuthorize("hasRole('DIRECTOR') or (hasRole('ADMINISTRATIVO') and #request.source().name() == 'PUBLISHED')")`
- `identity/controller/PermissionController.java:51` `@PreAuthorize("hasAnyRole('DIRECTOR', 'SUBDIRECTOR')")`
- `identity/controller/PermissionController.java:57` `@PreAuthorize("hasAnyRole('DIRECTOR', 'SUBDIRECTOR')")`
- `identity/controller/PermissionController.java:63` `@PreAuthorize("hasRole('DIRECTOR')")`
- `identity/controller/PermissionController.java:69` `@PreAuthorize("hasRole('DIRECTOR')")`
- `identity/controller/PermissionController.java:77` `@PreAuthorize("hasRole('DIRECTOR')")`
- `identity/controller/PermissionController.java:83` `@PreAuthorize("hasRole('DIRECTOR')")`
- `enrollment/controller/DirectorApprovalRequestController.java:58` `@PreAuthorize("hasRole('DIRECTOR')")`
- `enrollment/controller/DirectorApprovalRequestController.java:65` `@PreAuthorize("hasRole('DIRECTOR')")`
- `enrollment/controller/DirectorApprovalRequestController.java:71` `@PreAuthorize("hasRole('DIRECTOR')")`
- `enrollment/controller/DirectorApprovalRequestController.java:79` `@PreAuthorize("hasRole('DIRECTOR')")`
- `enrollment/controller/MeWaitlistController.java:25` `@PreAuthorize("hasRole('ALUMNO')")`
- `platform/controller/MyPaymentMethodsController.java:21` `@PreAuthorize("hasAnyRole('ALUMNO','DOCENTE','PRECEPTOR','ADMINISTRATIVO','DIRECTOR')")`
- `platform/controller/BackupStatusController.java:22` `@PreAuthorize("hasAnyRole('DIRECTOR','PLATFORM_ADMIN')")`
- `academicstructure/controller/MeTeachingSectionController.java:25` `@PreAuthorize("hasRole('DOCENTE')")`
- `evaluation/controller/MeSectionEvaluationConfigController.java:53` `@PreAuthorize("hasRole('DOCENTE')")`
- `evaluation/controller/MeSectionEvaluationConfigController.java:59` `@PreAuthorize("hasRole('DOCENTE')")`
- `evaluation/controller/MeSectionEvaluationConfigController.java:66` `@PreAuthorize("hasRole('DOCENTE')")`
- `evaluation/controller/MeSectionEvaluationConfigController.java:75` `@PreAuthorize("hasRole('DOCENTE')")`
- `evaluation/controller/MeSectionEvaluationConfigController.java:83` `@PreAuthorize("hasRole('DOCENTE')")`
- `evaluation/controller/MeSectionEvaluationConfigController.java:89` `@PreAuthorize("hasRole('DOCENTE')")`
- `evaluation/controller/MeSectionEvaluationConfigController.java:97` `@PreAuthorize("hasRole('DOCENTE')")`
- `evaluation/controller/MeSectionEvaluationConfigController.java:106` `@PreAuthorize("hasRole('DOCENTE')")`
- `billing/note/controller/CreditNoteController.java:71` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/configuration/usecase/CancelScheduledConfigurationVersionService.java:26` `@PreAuthorize("hasRole('DIRECTOR')")`
- `billing/payment/controller/StudentCreditBalanceController.java:31` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/controller/RefundPreviewController.java:36` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/controller/RefundPreviewController.java:52` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/controller/RefundController.java:53` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/controller/RefundController.java:108` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/controller/RefundController.java:121` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/controller/StudentPaymentController.java:75` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/controller/BankTransferReceiptSubmissionController.java:47` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/usecase/RequestRefundService.java:18` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/usecase/DescribeStudentCreditBalanceService.java:18` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/usecase/ListStudentPaymentsService.java:28` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/usecase/ListStudentRefundsService.java:25` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/usecase/ListStudentRefundsService.java:36` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/usecase/PreviewRefundService.java:21` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/usecase/PreviewRefundService.java:32` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/payment/usecase/SubmitBankTransferReceiptService.java:18` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/discount/controller/StudentDiscountController.java:100` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/discount/usecase/ListMyStudentDiscountsService.java:19` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/controller/PaymentPlanSelectionController.java:33` `@PreAuthorize("hasRole('ADMINISTRATIVO') or hasRole('ALUMNO')")`
- `billing/controller/PaymentPlanSelectionController.java:41` `@PreAuthorize("hasRole('ADMINISTRATIVO') or hasRole('ALUMNO')")`
- `billing/controller/ProgramYearBillingTemplateController.java:95` `@PreAuthorize("hasAnyRole('ADMINISTRATIVO', 'DIRECTOR', 'ALUMNO')")`
- `billing/annualupfront/controller/AnnualUpfrontRequestController.java:35` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/annualupfront/controller/AnnualUpfrontRequestController.java:43` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/annualupfront/usecase/ViewAnnualUpfrontTermsService.java:19` `@PreAuthorize("hasAnyRole('ALUMNO', 'ADMINISTRATIVO', 'DIRECTOR')")`
- `billing/annualupfront/usecase/ViewAnnualUpfrontTermsService.java:25` `@PreAuthorize("hasAnyRole('ALUMNO', 'ADMINISTRATIVO', 'DIRECTOR')")`
- `billing/annualupfront/usecase/QuoteAnnualUpfrontService.java:17` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/annualupfront/usecase/RequestAnnualUpfrontService.java:24` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/annualupfront/usecase/ViewAnnualUpfrontRequestService.java:21` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/annualupfront/usecase/ViewAnnualUpfrontRequestService.java:27` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/annualupfront/usecase/ViewAnnualUpfrontRequestService.java:33` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/annualupfront/usecase/DiscardAnnualUpfrontRequestService.java:24` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/advanceenrollmentfee/controller/AdvanceEnrollmentFeeController.java:24` `@PreAuthorize("hasRole('ALUMNO')")`
- `billing/advanceenrollmentfee/usecase/FindAdvanceEnrollmentFeeAlertsService.java:17` `@PreAuthorize("hasAnyRole('ADMINISTRATIVO', 'DIRECTOR')")`
- `billing/advanceenrollmentfee/usecase/RequestAdvanceEnrollmentFeeService.java:17` `@PreAuthorize("hasRole('ALUMNO')")`

### infra (no migra) (7)

- `config/SecurityConfig.java:61` `boolean platformAdmin = authenticated && current.getAuthorities().stream()`
- `config/SecurityConfig.java:118` `.requestMatchers("/platform/**").hasRole(PLATFORM_ADMIN_ROLE)`
- `config/ActuatorSecurityConfig.java:56` `.anyRequest().hasRole(ACTUATOR_ROLE))`
- `shared/audit/service/AuditTrail.java:25` `private static final String ROLE_PREFIX = "ROLE_";`
- `shared/audit/service/AuditTrail.java:67` `List<String> roles = authentication.getAuthorities().stream()`
- `shared/audit/service/AuditTrail.java:69` `.filter(authority -> authority.startsWith(ROLE_PREFIX))`
- `shared/audit/service/AuditTrail.java:70` `.map(authority -> authority.substring(ROLE_PREFIX.length()))`

## Huecos

### Endpoints sin protección explícita (56)

Caen en `anyRequest().access(authenticatedExceptPlatformAdmin)` de SecurityConfig: cualquier usuario autenticado salvo PLATFORM_ADMIN. No incluye `/me/**` (autoservicio por identidad) ni los públicos.

- `GET /courses` (`academicstructure/controller/CourseController.java:105`), ownership 
- `GET /courses/{id}` (`academicstructure/controller/CourseController.java:119`), ownership 
- `GET /courses/{id}/pricing` (`academicstructure/controller/CourseController.java:124`), ownership 
- `GET /course-subjects/{id}/sections` (`academicstructure/controller/CourseSectionController.java:54`), ownership 
- `GET /course-sections/{id}` (`academicstructure/controller/CourseSectionController.java:59`), ownership 
- `GET /course-sections/{id}/instructors` (`academicstructure/controller/CourseSectionController.java:72`), ownership 
- `GET /courses/{id}/subjects` (`academicstructure/controller/CourseSubjectController.java:44`), ownership 
- `GET /course-subjects/{id}` (`academicstructure/controller/CourseSubjectController.java:49`), ownership 
- `GET /programs/{id}/curriculum-plans` (`academicstructure/controller/CurriculumPlanController.java:60`), ownership 
- `GET /curriculum-plans/{id}` (`academicstructure/controller/CurriculumPlanController.java:72`), ownership 
- `GET /curriculum-plans/{id}/subjects` (`academicstructure/controller/CurriculumPlanController.java:95`), ownership 
- `GET /elective-groups` (`academicstructure/controller/ElectiveGroupController.java:45`), ownership 
- `GET /elective-groups/{id}` (`academicstructure/controller/ElectiveGroupController.java:50`), ownership 
- `GET /programs/{id}/elective-groups` (`academicstructure/controller/ElectiveGroupController.java:55`), ownership 
- `GET /holidays` (`academicstructure/controller/HolidayController.java:40`), ownership 
- `GET /programs` (`academicstructure/controller/ProgramController.java:72`), ownership 
- `GET /programs/{id}` (`academicstructure/controller/ProgramController.java:87`), ownership 
- `GET /programs/{id}/pricing` (`academicstructure/controller/ProgramController.java:92`), ownership 
- `GET /programs/{id}/subjects` (`academicstructure/controller/ProgramSubjectController.java:49`), ownership 
- `GET /program-subjects/{id}` (`academicstructure/controller/ProgramSubjectController.java:54`), ownership 
- `GET /program-subjects/{id}/prerequisites` (`academicstructure/controller/ProgramSubjectController.java:80`), ownership 
- `GET /program-subjects/{id}/corequisites` (`academicstructure/controller/ProgramSubjectController.java:99`), ownership 
- `GET /subjects` (`academicstructure/controller/SubjectController.java:79`), ownership 
- `GET /subjects/{id}` (`academicstructure/controller/SubjectController.java:84`), ownership 
- `GET /subjects/{id}/sections` (`academicstructure/controller/SubjectSectionController.java:54`), ownership 
- `GET /program-sections/{id}` (`academicstructure/controller/SubjectSectionController.java:59`), ownership 
- `GET /program-sections/{id}/instructors` (`academicstructure/controller/SubjectSectionController.java:72`), ownership 
- `GET /terms` (`academicstructure/controller/TermController.java:90`), ownership 
- `GET /terms/{id}` (`academicstructure/controller/TermController.java:95`), ownership 
- `GET /annual-upfront-terms/current` (`billing/annualupfront/controller/AnnualUpfrontTermsController.java:33`), ownership 
- `GET /annual-upfront-terms/versions/{versionNumber}` (`billing/annualupfront/controller/AnnualUpfrontTermsController.java:38`), ownership 
- `GET /payment-config` (`billing/controller/PaymentGatewayConfigController.java:54`), ownership 
- `GET /payment-config/qr-image` (`billing/controller/PaymentGatewayConfigController.java:73`), ownership 
- `POST /informative-sessions` (`enrollment/controller/InformativeSessionController.java:38`), ownership 
- `PUT /informative-sessions/{id}` (`enrollment/controller/InformativeSessionController.java:45`), ownership 
- `POST /informative-sessions/{id}/cancel` (`enrollment/controller/InformativeSessionController.java:51`), ownership 
- `GET /informative-sessions` (`enrollment/controller/MeInformativeSessionController.java:32`), ownership 
- `POST /informative-sessions/{id}/register` (`enrollment/controller/MeInformativeSessionController.java:39`), ownership 
- `GET /preceptor-assignments` (`identity/controller/PreceptorAssignmentController.java:56`), ownership 
- `POST /preceptor-assignments` (`identity/controller/PreceptorAssignmentController.java:64`), ownership 
- `DELETE /preceptor-assignments/{id}` (`identity/controller/PreceptorAssignmentController.java:72`), ownership 
- `PUT /preceptor-assignments/subject-sections/{subjectSectionId}` (`identity/controller/PreceptorAssignmentController.java:79`), ownership 
- `PUT /preceptor-assignments/course-sections/{courseSectionId}` (`identity/controller/PreceptorAssignmentController.java:88`), ownership 
- `POST /invitation-waves` (`notification/invitation/controller/InvitationWaveController.java:102`), ownership 
- `GET /invitation-waves` (`notification/invitation/controller/InvitationWaveController.java:109`), ownership 
- `GET /invitation-waves/settings` (`notification/invitation/controller/InvitationWaveController.java:116`), ownership 
- `GET /invitation-waves/import-batches` (`notification/invitation/controller/InvitationWaveController.java:122`), ownership 
- `GET /invitation-waves/{id}` (`notification/invitation/controller/InvitationWaveController.java:128`), ownership 
- `GET /invitation-waves/{id}/recipients` (`notification/invitation/controller/InvitationWaveController.java:134`), ownership 
- `GET /invitation-waves/{id}/report.csv` (`notification/invitation/controller/InvitationWaveController.java:147`), ownership 
- `POST /invitation-waves/{id}/start` (`notification/invitation/controller/InvitationWaveController.java:158`), ownership 
- `POST /invitation-waves/{id}/pause` (`notification/invitation/controller/InvitationWaveController.java:164`), ownership 
- `POST /invitation-waves/{id}/resume` (`notification/invitation/controller/InvitationWaveController.java:170`), ownership 
- `POST /invitation-waves/{id}/cancel` (`notification/invitation/controller/InvitationWaveController.java:176`), ownership 
- `POST /invitation-waves/{id}/retry-failed` (`notification/invitation/controller/InvitationWaveController.java:182`), ownership 
- `POST /public/monitoring/tunnel?` (`shared/errortracking/SentryTunnelController.java:32`)

### Protegidos por rol y no por permiso (40)

- `GET /backups/status` rol: `hasAnyRole('DIRECTOR','PLATFORM_ADMIN')` (`platform/controller/BackupStatusController.java:21`)
- `GET /me/payment-methods` rol: `hasAnyRole('ALUMNO','DOCENTE','PRECEPTOR','ADMINISTRATIVO','DIRECTOR')` (`platform/controller/MyPaymentMethodsController.java:20`)
- `POST /certificate-templates/{kind}/preview` rol: `hasRole('DIRECTOR') or (hasRole('ADMINISTRATIVO') and #request.source().name() == 'PUBLISHED')` (`graduation/certificate/template/controller/CertificateTemplateController.java:144`)
- `POST /certificate-templates/documents/{documentType}/preview` rol: `hasRole('DIRECTOR') or (hasRole('ADMINISTRATIVO') and #request.source().name() == 'PUBLISHED')` (`graduation/certificate/template/controller/DocumentCertificateTemplateController.java:146`)
- `GET /me/teaching-sections` rol: `hasRole('DOCENTE')` (`academicstructure/controller/MeTeachingSectionController.java:24`)
- `GET /me/section-evaluation-configs/{sectionId}` rol: `hasRole('DOCENTE')` (`evaluation/controller/MeSectionEvaluationConfigController.java:58`)
- `POST /me/course-section-evaluation-configs/{courseSectionId}/submit` rol: `hasRole('DOCENTE')` (`evaluation/controller/MeSectionEvaluationConfigController.java:105`)
- `PUT /me/course-section-evaluation-configs/{courseSectionId}` rol: `hasRole('DOCENTE')` (`evaluation/controller/MeSectionEvaluationConfigController.java:96`)
- `GET /me/course-section-evaluation-configs/{courseSectionId}` rol: `hasRole('DOCENTE')` (`evaluation/controller/MeSectionEvaluationConfigController.java:88`)
- `GET /me/course-section-evaluation-configs` rol: `hasRole('DOCENTE')` (`evaluation/controller/MeSectionEvaluationConfigController.java:82`)
- `POST /me/section-evaluation-configs/{sectionId}/submit` rol: `hasRole('DOCENTE')` (`evaluation/controller/MeSectionEvaluationConfigController.java:74`)
- `PUT /me/section-evaluation-configs/{sectionId}` rol: `hasRole('DOCENTE')` (`evaluation/controller/MeSectionEvaluationConfigController.java:65`)
- `GET /me/section-evaluation-configs` rol: `hasRole('DOCENTE')` (`evaluation/controller/MeSectionEvaluationConfigController.java:52`)
- `POST /me/program-enrollments/{id}/advance-enrollment-fee` rol: `hasRole('ALUMNO')` (`billing/advanceenrollmentfee/controller/AdvanceEnrollmentFeeController.java:23`)
- `POST /me/annual-upfront-requests/{id}/discard` rol: `hasRole('ALUMNO')` (`billing/annualupfront/controller/AnnualUpfrontRequestController.java:34`)
- `POST /me/program-enrollments/{id}/annual-upfront-requests` rol: `hasRole('ALUMNO')` (`billing/annualupfront/controller/AnnualUpfrontRequestController.java:41`)
- `POST /program-enrollments/{id}/payment-plan` rol: `hasRole('ADMINISTRATIVO') or hasRole('ALUMNO')` (`billing/controller/PaymentPlanSelectionController.java:39`)
- `POST /course-enrollments/{id}/payment-plan` rol: `hasRole('ADMINISTRATIVO') or hasRole('ALUMNO')` (`billing/controller/PaymentPlanSelectionController.java:31`)
- `GET /year-billing-templates/{id}/cohorts` rol: `hasAnyRole('ADMINISTRATIVO', 'DIRECTOR', 'ALUMNO')` (`billing/controller/ProgramYearBillingTemplateController.java:94`)
- `GET /me/student-discounts` rol: `hasRole('ALUMNO')` (`billing/discount/controller/StudentDiscountController.java:99`)
- `GET /me/credit-notes` rol: `hasRole('ALUMNO')` (`billing/note/controller/CreditNoteController.java:70`)
- `POST /me/bank-transfer-receipts` rol: `hasRole('ALUMNO')` (`billing/payment/controller/BankTransferReceiptSubmissionController.java:45`)
- `GET /me/refunds` rol: `hasRole('ALUMNO')` (`billing/payment/controller/RefundController.java:107`)
- `GET /me/refund-requests` rol: `hasRole('ALUMNO')` (`billing/payment/controller/RefundController.java:120`)
- `POST /me/refund-requests` rol: `hasRole('ALUMNO')` (`billing/payment/controller/RefundController.java:52`)
- `POST /me/refund-requests/preview` rol: `hasRole('ALUMNO')` (`billing/payment/controller/RefundPreviewController.java:35`)
- `GET /me/refund-eligibility` rol: `hasRole('ALUMNO')` (`billing/payment/controller/RefundPreviewController.java:51`)
- `GET /me/credit-balance` rol: `hasRole('ALUMNO')` (`billing/payment/controller/StudentCreditBalanceController.java:30`)
- `GET /me/payments` rol: `hasRole('ALUMNO')` (`billing/payment/controller/StudentPaymentController.java:74`)
- `GET /director-approval-requests/{id}` rol: `hasRole('DIRECTOR')` (`enrollment/controller/DirectorApprovalRequestController.java:64`)
- `POST /director-approval-requests/{id}/reject` rol: `hasRole('DIRECTOR')` (`enrollment/controller/DirectorApprovalRequestController.java:78`)
- `POST /director-approval-requests/{id}/approve` rol: `hasRole('DIRECTOR')` (`enrollment/controller/DirectorApprovalRequestController.java:70`)
- `GET /director-approval-requests` rol: `hasRole('DIRECTOR')` (`enrollment/controller/DirectorApprovalRequestController.java:57`)
- `GET /me/waitlist-positions` rol: `hasRole('ALUMNO')` (`enrollment/controller/MeWaitlistController.java:24`)
- `GET /permissions/grid` rol: `hasAnyRole('DIRECTOR', 'SUBDIRECTOR')` (`identity/controller/PermissionController.java:56`)
- `PUT /permissions/grid` rol: `hasRole('DIRECTOR')` (`identity/controller/PermissionController.java:62`)
- `GET /permissions/discrepancies` rol: `hasRole('DIRECTOR')` (`identity/controller/PermissionController.java:68`)
- `GET /permissions/discrepancies/summary` rol: `hasRole('DIRECTOR')` (`identity/controller/PermissionController.java:76`)
- `PUT /permissions/modes` rol: `hasRole('DIRECTOR')` (`identity/controller/PermissionController.java:82`)
- `GET /permissions/catalog` rol: `hasAnyRole('DIRECTOR', 'SUBDIRECTOR')` (`identity/controller/PermissionController.java:50`)

### Códigos del catálogo sin endpoint (2)

- `certificate.approve`: Aprobar constancias
- `certificate.audit_view`: Consultar la auditoría de constancias

### Códigos usados solo de forma programática (5)

- `notification.read_invitation_waves` en `notification/invitation/controller/InvitationWaveController.java`
- `notification.manage_invitation_waves` en `notification/invitation/controller/InvitationWaveController.java`
- `notification.send_invitation_wave` en `notification/invitation/controller/InvitationWaveController.java`
- `informative_session.manage` en `enrollment/controller/InformativeSessionController.java`
- `attendance.read_all_change_requests` en `attendance/specialist/AttendanceChangeRequestScopeResolver.java`

### Códigos usados por endpoints y ausentes del catálogo (0)

Ninguno.

### Semilla distinta de `legacyRoles` (0 códigos)

Al pasar a ENFORCE cambia quién entra. Se compara la unión de `legacyRoles` de todos los endpoints del código contra la semilla, sin contar al Director (siempre tiene todo) y con la herencia SUBDIRECTOR→ADMINISTRATIVO; se omiten los fijos al Director.

| Código | legacyRoles | Semilla |
|---|---|---|

### Matriz CSV contra el código

- Filas del CSV sin endpoint en el código: 1 → `POST /public/monitoring/tunnel`
- Endpoints del código sin fila en el CSV: 2 → `GET /notification-deliveries/simulated`, `POST /public/monitoring/tunnel?`
- Rutas duplicadas con la misma firma normalizada: 0
- Filas donde los roles ALLOW del CSV no coinciden con el `legacyRoles`/`hasRole` de la anotación (con herencia, y aceptando DIRECTOR extra): **60**
  - `GET /staff/{id}/assignments`: CSV ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación ADMINISTRATIVO,DIRECTOR,DOCENTE,SUBDIRECTOR (`academicstructure/controller/StaffAssignmentController.java:20`)
  - `POST /subject-sections/{sectionId}/announcements`: CSV DIRECTOR contra anotación DOCENTE,DIRECTOR (`announcement/controller/AnnouncementController.java:83`)
  - `POST /course-sections/{sectionId}/announcements`: CSV DIRECTOR contra anotación DOCENTE,DIRECTOR (`announcement/controller/AnnouncementController.java:91`)
  - `GET /subject-sections/{sectionId}/announcements`: CSV DIRECTOR contra anotación DOCENTE,DIRECTOR (`announcement/controller/AnnouncementController.java:99`)
  - `GET /course-sections/{sectionId}/announcements`: CSV DIRECTOR contra anotación DOCENTE,DIRECTOR (`announcement/controller/AnnouncementController.java:105`)
  - `PUT /announcements/{id}`: CSV DIRECTOR contra anotación DOCENTE,DIRECTOR (`announcement/controller/AnnouncementController.java:153`)
  - `GET /announcements/{id}/recipients`: CSV PRECEPTOR,DIRECTOR contra anotación DOCENTE,PRECEPTOR,DIRECTOR (`announcement/controller/AnnouncementController.java:162`)
  - `DELETE /announcements/{id}`: CSV DIRECTOR contra anotación DOCENTE,DIRECTOR (`announcement/controller/AnnouncementController.java:171`)
  - `POST /attendance/{id}/change-requests`: CSV  contra anotación DOCENTE (`attendance/controller/AttendanceChangeRequestController.java:69`)
  - `POST /course-sections/{id}/attendance`: CSV  contra anotación DOCENTE (`attendance/controller/AttendanceController.java:159`)
  - `POST /attendance/{id}/justification-proof`: CSV  contra anotación DOCENTE (`attendance/controller/AttendanceController.java:177`)
  - `GET /program-sections/{id}/roster`: CSV  contra anotación DOCENTE (`attendance/controller/AttendanceController.java:222`)
  - `GET /course-sections/{id}/roster`: CSV  contra anotación DOCENTE (`attendance/controller/AttendanceController.java:229`)
  - `GET /program-sections/{id}/class-sessions/{date}`: CSV  contra anotación DOCENTE (`attendance/controller/AttendanceController.java:236`)
  - `GET /course-sections/{id}/class-sessions/{date}`: CSV  contra anotación DOCENTE (`attendance/controller/AttendanceController.java:244`)
  - `POST /program-sections/{id}/class-sessions/{date}/cancel`: CSV  contra anotación DOCENTE (`attendance/controller/AttendanceController.java:252`)
  - `POST /course-sections/{id}/class-sessions/{date}/cancel`: CSV  contra anotación DOCENTE (`attendance/controller/AttendanceController.java:259`)
  - `GET /program-sections/{id}/attendance/history`: CSV PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`attendance/controller/AttendanceController.java:266`)
  - `GET /course-sections/{id}/attendance/history`: CSV PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`attendance/controller/AttendanceController.java:273`)
  - `GET /program-sections/{id}/attendance/absence-report`: CSV PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`attendance/controller/AttendanceController.java:280`)
  - `GET /course-sections/{id}/attendance/absence-report`: CSV PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`attendance/controller/AttendanceController.java:288`)
  - `GET /program-sections/{id}/attendance/export`: CSV PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`attendance/controller/AttendanceController.java:296`)
  - `GET /course-sections/{id}/attendance/export`: CSV PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`attendance/controller/AttendanceController.java:305`)
  - `POST /me/program-enrollments/{id}/advance-enrollment-fee`: CSV  contra anotación ALUMNO (`billing/advanceenrollmentfee/controller/AdvanceEnrollmentFeeController.java:23`)
  - `POST /me/annual-upfront-requests/{id}/discard`: CSV  contra anotación ALUMNO (`billing/annualupfront/controller/AnnualUpfrontRequestController.java:34`)
  - `POST /me/program-enrollments/{id}/annual-upfront-requests`: CSV  contra anotación ALUMNO (`billing/annualupfront/controller/AnnualUpfrontRequestController.java:41`)
  - `GET /authorization-requests/{id}`: CSV SUBDIRECTOR,DIRECTOR contra anotación ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`billing/authorization/controller/AuthorizationRequestController.java:62`)
  - `POST /authorization-requests/{id}/withdraw`: CSV SUBDIRECTOR,DIRECTOR contra anotación ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`billing/authorization/controller/AuthorizationRequestController.java:84`)
  - `POST /course-enrollments/{id}/payment-plan`: CSV ADMINISTRATIVO,SUBDIRECTOR contra anotación ADMINISTRATIVO,ALUMNO (`billing/controller/PaymentPlanSelectionController.java:31`)
  - `POST /program-enrollments/{id}/payment-plan`: CSV ADMINISTRATIVO,SUBDIRECTOR contra anotación ADMINISTRATIVO,ALUMNO (`billing/controller/PaymentPlanSelectionController.java:39`)
  - `GET /year-billing-templates/{id}/cohorts`: CSV ALUMNO,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación ADMINISTRATIVO,DIRECTOR,ALUMNO (`billing/controller/ProgramYearBillingTemplateController.java:94`)
  - `GET /program-sections/{id}/closure-sheet`: CSV PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`evaluation/controller/CommissionClosureController.java:88`)
  - `POST /program-sections/{id}/closure/confirm`: CSV  contra anotación DOCENTE (`evaluation/controller/CommissionClosureController.java:100`)
  - `POST /course-sections/{id}/closure/confirm`: CSV  contra anotación DOCENTE (`evaluation/controller/CommissionClosureController.java:107`)
  - `PUT /program-sections/{id}/closure/students/{enrollmentId}/observation`: CSV  contra anotación DOCENTE (`evaluation/controller/CommissionClosureController.java:114`)
  - `PUT /course-sections/{id}/closure/students/{enrollmentId}/observation`: CSV  contra anotación DOCENTE (`evaluation/controller/CommissionClosureController.java:123`)
  - `GET /exam-boards/{id}/acta`: CSV PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación PRECEPTOR,ADMINISTRATIVO,DIRECTOR,DOCENTE,SUBDIRECTOR (`evaluation/controller/ExamBoardActaController.java:36`)
  - `GET /exam-boards/{id}`: CSV PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación PRECEPTOR,ADMINISTRATIVO,DIRECTOR,DOCENTE,SUBDIRECTOR (`evaluation/controller/ExamBoardController.java:68`)
  - `GET /exam-boards/{id}/registrations`: CSV PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación PRECEPTOR,ADMINISTRATIVO,DIRECTOR,DOCENTE,SUBDIRECTOR (`evaluation/controller/ExamBoardController.java:89`)
  - `PUT /exam-boards/{id}/final-grades`: CSV  contra anotación DOCENTE (`evaluation/controller/ExamBoardFinalGradesController.java:27`)
  - `POST /grade-items/{id}/recovery`: CSV  contra anotación DOCENTE (`evaluation/controller/ExamRecoveryController.java:30`)
  - `POST /section-enrollments/{id}/grade-items`: CSV  contra anotación DOCENTE (`evaluation/controller/GradeItemController.java:31`)
  - `POST /course-section-enrollments/{id}/grade-items`: CSV  contra anotación DOCENTE (`evaluation/controller/GradeItemController.java:39`)
  - `POST /program-sections/{id}/grade-items/publish`: CSV  contra anotación DOCENTE (`evaluation/controller/GradePublicationController.java:34`)
  - `POST /course-sections/{id}/grade-items/publish`: CSV  contra anotación DOCENTE (`evaluation/controller/GradePublicationController.java:42`)
  - `GET /me/section-evaluation-configs/{sectionId}`: CSV  contra anotación DOCENTE (`evaluation/controller/MeSectionEvaluationConfigController.java:58`)
  - `PUT /me/section-evaluation-configs/{sectionId}`: CSV  contra anotación DOCENTE (`evaluation/controller/MeSectionEvaluationConfigController.java:65`)
  - `POST /me/section-evaluation-configs/{sectionId}/submit`: CSV  contra anotación DOCENTE (`evaluation/controller/MeSectionEvaluationConfigController.java:74`)
  - `GET /me/course-section-evaluation-configs/{courseSectionId}`: CSV  contra anotación DOCENTE (`evaluation/controller/MeSectionEvaluationConfigController.java:88`)
  - `PUT /me/course-section-evaluation-configs/{courseSectionId}`: CSV  contra anotación DOCENTE (`evaluation/controller/MeSectionEvaluationConfigController.java:96`)
  - `POST /me/course-section-evaluation-configs/{courseSectionId}/submit`: CSV  contra anotación DOCENTE (`evaluation/controller/MeSectionEvaluationConfigController.java:105`)
  - `GET /program-sections/{id}/grade-grid`: CSV  contra anotación DOCENTE (`evaluation/controller/TeacherGradeGridController.java:28`)
  - `GET /course-sections/{id}/grade-grid`: CSV  contra anotación DOCENTE (`evaluation/controller/TeacherGradeGridController.java:35`)
  - `GET /exam-boards/{id}/exam-certificates/candidates`: CSV ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación DOCENTE,ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`graduation/certificate/exam/controller/ExamBoardCertificateController.java:34`)
  - `POST /exam-boards/{id}/exam-certificates/batch`: CSV ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación DOCENTE,ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`graduation/certificate/exam/controller/ExamBoardCertificateController.java:41`)
  - `GET /exam-certificates/{id}/pdf`: CSV ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación DOCENTE,ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`graduation/certificate/exam/controller/ExamCertificateController.java:36`)
  - `GET /certificate-exceptions/{id}`: CSV SUBDIRECTOR,DIRECTOR contra anotación ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`graduation/certificate/regular/controller/CertificateExceptionController.java:90`)
  - `POST /certificate-exceptions/{id}/withdraw`: CSV SUBDIRECTOR,DIRECTOR contra anotación ADMINISTRATIVO,DIRECTOR,SUBDIRECTOR (`graduation/certificate/regular/controller/CertificateExceptionController.java:108`)
  - `GET /backups/status`: CSV DIRECTOR contra anotación DIRECTOR,PLATFORM_ADMIN (`platform/controller/BackupStatusController.java:21`)
  - `GET /me/payment-methods`: CSV ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,SUBDIRECTOR,DIRECTOR contra anotación ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR (`platform/controller/MyPaymentMethodsController.java:20`)

## Cómo regenerarlo

Scripts en Ruby (el de macOS, 2.6) en `agustina-bermejo-vault/agustina-bermejo-app/_tools/permisos/`:

- `catalog.rb <repo>`: aplica en orden las migraciones Flyway (`insert into permission`, `role_permission`, `update ... sensitive/fixed_to_director`, el `delete` de V431) y emite el catálogo en JSON.
- `endpoints.rb <repo>`: extrae de cada `*Controller.java` los `@Get/Post/Put/Patch/DeleteMapping`, el `@RequestMapping` de clase, `@RequiresPermission*` y `@PreAuthorize`, en JSON.
- `report.rb <repo> <salida.md>`: cruza todo con SecurityConfig y la matriz CSV y escribe esta nota. Las categorías están en las constantes `CATEGORIES`, `MODULE_CATEGORY` y `PREFIX_CATEGORY` al inicio.

```
cd agustina-bermejo-vault/agustina-bermejo-app/_tools/permisos
git -C <repo> fetch origin develop && git -C <repo> checkout --detach origin/develop
ruby report.rb <repo> "../../Roadmap backend/P1108 - Catálogo de permisos (28-nov).md"
```

Limitaciones: los paths con constantes se marcan con `?`; el análisis de herencia/semilla ignora `permission_module_mode` (solo V455 siembra un modo ENFORCE) y las migraciones que modifican descripciones; el ownership es el del CSV, no el del código.
