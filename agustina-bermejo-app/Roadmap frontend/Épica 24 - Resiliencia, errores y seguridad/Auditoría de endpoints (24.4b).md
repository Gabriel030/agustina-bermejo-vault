---
proyecto: agustina-bermejo-app
tipo: auditoría
estado: 24.4b hecha (análisis, sin cambios de código), 3-nov-2026
---

# Auditoría de endpoints (24.4b)

Continuación de [[Auditoría de endpoints (24.4a)]]: los 155 endpoints que 24.4a dejó como *no verificado*. Leído de `origin/develop`. Hallazgos en [[Hallazgos de seguridad nuevos (24.4b)]].

**Cobertura honesta:** 42 con ownership leído en código (`sí`); 102 de staff/director de billing verificados **solo por rol** (anotación `@PreAuthorize` en controller o use case leída; no se leyó la lógica interna de cada uno, y para staff el alcance es global por diseño); 6 **pendientes** (controller delega a un use case que no leí: notificaciones, anuncios, descuentos propios, comisiones del docente, solicitudes de cambio de asistencia del docente).

| Endpoint | Método | Roles | Ownership 24.4b | Riesgo | Hallazgo | Archivo:línea |
|---|---|---|---|---|---|---|
| `/me/course-section-enrollments` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | academicrecord/controller/MeCourseSectionEnrollmentController:46 |
| `/me/teaching-sections` | GET | DOCENTE | pendiente (controller delega a use case que no leí) | ? |  | academicstructure/controller/MeTeachingSectionController:24 |
| `/me/announcements` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | pendiente (controller delega a use case que no leí) | ? |  | announcement/controller/MeAnnouncementController:19 |
| `/me/attendance-change-requests` | GET | DOCENTE | pendiente (controller delega a use case que no leí) | ? |  | attendance/controller/AttendanceChangeRequestController:71 |
| `/students/{studentId}/current-account/allocations` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/account/controller/CurrentAccountAllocationController:21 |
| `/program-enrollments/{id}/annual-upfront/quote` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/annualupfront/controller/AnnualUpfrontQuoteController:24 |
| `/me/annual-upfront-requests` | GET | ALUMNO | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/annualupfront/controller/AnnualUpfrontRequestViewController:25 |
| `/annual-upfront-requests/{id}` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/annualupfront/controller/AnnualUpfrontRequestViewController:40 |
| `/program-enrollments/{id}/annual-upfront-requests` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/annualupfront/controller/AnnualUpfrontRequestViewController:45 |
| `/annual-upfront-requests` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/annualupfront/controller/AnnualUpfrontRequestViewController:50 |
| `/authorization-requests` | GET | ADMINISTRATIVO/DIRECTOR | sí: InboxScope (ADMIN solo lo propio, DIRECTOR todo) | bajo |  | billing/authorization/controller/AuthorizationRequestController:48 |
| `/authorization-requests/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: servicio filtra (requireMayRead / requireMayDecide / requireIsRequester) | bajo | B5 (sin @PreAuthorize en controller) | billing/authorization/controller/AuthorizationRequestController:59 |
| `/authorization-requests/{id}/approve` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: servicio filtra (requireMayRead / requireMayDecide / requireIsRequester) | bajo | B5 (sin @PreAuthorize en controller) | billing/authorization/controller/AuthorizationRequestController:65 |
| `/authorization-requests/{id}/reject` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: servicio filtra (requireMayRead / requireMayDecide / requireIsRequester) | bajo | B5 (sin @PreAuthorize en controller) | billing/authorization/controller/AuthorizationRequestController:71 |
| `/authorization-requests/{id}/withdraw` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: servicio filtra (requireMayRead / requireMayDecide / requireIsRequester) | bajo | B5 (sin @PreAuthorize en controller) | billing/authorization/controller/AuthorizationRequestController:77 |
| `/collection-reminders/impact` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/collections/controller/CollectionReminderImpactController:25 |
| `/program-enrollments/{id}/payment-standing` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/collections/controller/EnrollmentPaymentStandingController:26 |
| `/course-enrollments/{id}/payment-standing` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/collections/controller/EnrollmentPaymentStandingController:33 |
| `/program-enrollments/{id}/payment-standing/history` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/collections/controller/EnrollmentPaymentStandingController:40 |
| `/course-enrollments/{id}/payment-standing/history` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/collections/controller/EnrollmentPaymentStandingController:47 |
| `/collection-reminders/contact-list` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/collections/controller/OverdueContactListController:25 |
| `/billing-configuration/collection-reminder-schedules` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderScheduleController:55 |
| `/billing-configuration/collection-reminder-schedules/{group}/changes` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderScheduleController:61 |
| `/billing-configuration/collection-reminder-schedules/{group}/validation` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderScheduleController:67 |
| `/billing-configuration/collection-reminder-schedules/{group}/versions` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderScheduleController:73 |
| `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/changes` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderScheduleController:79 |
| `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/validation` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderScheduleController:86 |
| `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/versions` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderScheduleController:93 |
| `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/removal` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderScheduleController:99 |
| `/billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/changes` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderSettingsController:52 |
| `/billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/validation` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderSettingsController:66 |
| `/billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/versions` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/configuration/controller/CollectionReminderSettingsController:73 |
| `/bank-transfer-receipts` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/BankTransferReceiptController:55 |
| `/bank-transfer-receipts/{id}/file` | GET | ADMINISTRATIVO/DIRECTOR | rol staff; clave UUID | bajo | B6 | billing/controller/BankTransferReceiptController:61 |
| `/bank-transfer-receipts/{id}/approve` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/BankTransferReceiptController:72 |
| `/bank-transfer-receipts/{id}/reject` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/BankTransferReceiptController:80 |
| `/billing/configuration-alerts` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/BillingConfigurationAlertController:21 |
| `/billing-periods` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/BillingPeriodController:31 |
| `/billing-periods/current` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/BillingPeriodController:38 |
| `/financial-dashboard` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/FinancialDashboardController:30 |
| `/financial-dashboard/debtors` | GET | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/FinancialDashboardController:36 |
| `/course-enrollments/{id}/invoices` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/InvoiceController:28 |
| `/program-enrollments/{id}/invoices` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/InvoiceController:34 |
| `/invoices/{id}/price-breakdown` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/InvoiceController:40 |
| `/late-payment-settings` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/LatePaymentSettingsController:31 |
| `/late-payment-settings/current` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/LatePaymentSettingsController:38 |
| `/me/enrollment-payment-status` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/controller/MeInvoiceController:109 |
| `/me/bank-transfer-receipts` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/controller/MeInvoiceController:85 |
| `/courses/{id}/payment-plan-options` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/PaymentPlanOptionController:31 |
| `/programs/{id}/payment-plan-options` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/PaymentPlanOptionController:39 |
| `/year-billing-templates/{id}/configuration` | PATCH | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/ProgramYearBillingTemplateController:106 |
| `/cohorts/{id}/entry-fee-discount` | PATCH | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/ProgramYearBillingTemplateController:113 |
| `/programs/{id}/cohorts` | GET | autenticado | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/ProgramYearBillingTemplateController:119 |
| `/programs/{id}/year-billing-templates` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/ProgramYearBillingTemplateController:78 |
| `/year-billing-templates/{id}/cohorts` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/ProgramYearBillingTemplateController:86 |
| `/year-billing-templates/{id}/cohorts` | GET | ADMINISTRATIVO/ALUMNO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/ProgramYearBillingTemplateController:93 |
| `/programs/{id}/year-billing-templates` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/controller/ProgramYearBillingTemplateController:99 |
| `/discount-definitions` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/DiscountDefinitionController:57 |
| `/discount-definitions/{id}` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/DiscountDefinitionController:65 |
| `/discount-definitions` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/DiscountDefinitionController:75 |
| `/discount-definitions/validation` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/DiscountDefinitionController:84 |
| `/discount-definitions/{id}/closure` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/DiscountDefinitionController:95 |
| `/courses/{id}/promotions` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/PromotionController:55 |
| `/programs/{id}/promotions` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/PromotionController:64 |
| `/promotions/{id}/close` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/PromotionController:73 |
| `/promotions` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/PromotionController:81 |
| `/reports/billing/promotions/lost-benefits` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/PromotionController:87 |
| `/student-discounts` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/StudentDiscountController:104 |
| `/students/{studentId}/student-discounts` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/StudentDiscountController:115 |
| `/program-enrollments/{id}/student-discounts/preview` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/StudentDiscountController:121 |
| `/course-enrollments/{id}/student-discounts/preview` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/StudentDiscountController:127 |
| `/student-discounts/{id}/revocation` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/StudentDiscountController:134 |
| `/program-enrollments/{id}/student-discounts` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/StudentDiscountController:67 |
| `/course-enrollments/{id}/student-discounts` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/StudentDiscountController:77 |
| `/program-enrollments/{id}/student-discounts` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/StudentDiscountController:86 |
| `/course-enrollments/{id}/student-discounts` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/discount/controller/StudentDiscountController:92 |
| `/me/student-discounts` | GET | ALUMNO | pendiente (controller delega a use case que no leí) | ? |  | billing/discount/controller/StudentDiscountController:98 |
| `/invoices/{invoiceId}/credit-notes` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/note/controller/CreditNoteController:44 |
| `/students/{studentId}/credit-notes` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/note/controller/CreditNoteController:54 |
| `/me/credit-notes` | GET | ALUMNO | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/note/controller/CreditNoteController:60 |
| `/invoices/{invoiceId}/cancellations/preview` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/note/controller/InvoiceCancellationController:33 |
| `/invoices/{invoiceId}/cancellations` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/note/controller/InvoiceCancellationController:39 |
| `/me/bank-transfer-receipts` | POST | ALUMNO | sí: studentId de CurrentStudentService o requireOwner/404 | bajo | B6 | billing/payment/controller/BankTransferReceiptSubmissionController:44 |
| `/students/{studentId}/bank-transfer-receipts` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/BankTransferReceiptSubmissionController:68 |
| `/payments/{paymentId}/approval-revocation` | POST | DIRECTOR | n/a | bajo |  | billing/payment/controller/PaymentReversalController:37 |
| `/payments/{paymentId}/chargebacks` | POST | ADMINISTRATIVO/DIRECTOR | n/a | bajo |  | billing/payment/controller/PaymentReversalController:48 |
| `/chargebacks/{chargebackId}/reversal` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/PaymentReversalController:60 |
| `/payments/{paymentId}/chargebacks/preview` | POST | ADMINISTRATIVO/DIRECTOR | n/a | bajo |  | billing/payment/controller/PaymentReversalPreviewController:26 |
| `/chargebacks/{chargebackId}/reversal/preview` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/PaymentReversalPreviewController:35 |
| `/payments/{paymentId}/approval-revocation/preview` | POST | DIRECTOR | n/a | bajo |  | billing/payment/controller/PaymentReversalPreviewController:44 |
| `/me/refunds` | GET | ALUMNO | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/payment/controller/RefundController:102 |
| `/students/{studentId}/refund-requests` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/RefundController:108 |
| `/me/refund-requests` | GET | ALUMNO | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/payment/controller/RefundController:115 |
| `/me/refund-requests` | POST | ALUMNO | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/payment/controller/RefundController:50 |
| `/students/{studentId}/refund-requests` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/RefundController:62 |
| `/refunds/{refundId}/completion` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/RefundController:74 |
| `/refunds/{refundId}/failure` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/RefundController:85 |
| `/students/{studentId}/refunds` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/RefundController:95 |
| `/me/refund-requests/preview` | POST | ALUMNO | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/payment/controller/RefundPreviewController:34 |
| `/students/{studentId}/refund-requests/preview` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/RefundPreviewController:41 |
| `/me/refund-eligibility` | GET | ALUMNO | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/payment/controller/RefundPreviewController:50 |
| `/students/{studentId}/refund-eligibility` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/RefundPreviewController:56 |
| `/me/credit-balance` | GET | ALUMNO | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/payment/controller/StudentCreditBalanceController:29 |
| `/students/{studentId}/credit-balance` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/StudentCreditBalanceController:35 |
| `/students/{studentId}/cash-payments` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/StudentPaymentController:46 |
| `/students/{studentId}/cash-payments/preview` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/StudentPaymentController:58 |
| `/students/{studentId}/payments` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/payment/controller/StudentPaymentController:67 |
| `/me/payments` | GET | ALUMNO | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | billing/payment/controller/StudentPaymentController:73 |
| `/price-versions/{priceVersionId}/cancellation` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/pricing/controller/PriceController:101 |
| `/prices` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/pricing/controller/PriceController:59 |
| `/prices/{priceId}/versions` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/pricing/controller/PriceController:65 |
| `/prices/{priceId}/versions/impact` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/pricing/controller/PriceController:71 |
| `/prices/{priceId}/versions` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/pricing/controller/PriceController:78 |
| `/prices/{priceId}/versions/validation` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/pricing/controller/PriceController:93 |
| `/billing/metrics/first-month` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/reporting/controller/BillingMetricsController:41 |
| `/billing/metrics/{panel}` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/reporting/controller/BillingMetricsController:46 |
| `/students/{id}/billing-overview` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/reporting/controller/StudentBillingOverviewController:27 |
| `/billing-run-alerts` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/BillingRunAlertController:27 |
| `/billing-runs` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/BillingRunController:38 |
| `/billing-runs/executions` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/BillingRunController:45 |
| `/billing-runs/{nightlyRunId}` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/BillingRunController:52 |
| `/billing-runs/{nightlyRunId}/steps/{step}/items` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/BillingRunController:57 |
| `/monthly-invoice-runs/manual-issuances` | POST | DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/ManualMonthlyInvoiceIssuanceController:29 |
| `/monthly-invoice-runs` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/MonthlyInvoiceRunController:47 |
| `/monthly-invoice-runs/{monthlyRunId}` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/MonthlyInvoiceRunController:56 |
| `/monthly-invoice-runs/{monthlyRunId}/items` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/MonthlyInvoiceRunController:61 |
| `/monthly-invoice-runs/{monthlyRunId}/draft-invoices` | GET | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/MonthlyInvoiceRunController:70 |
| `/monthly-invoice-runs/{monthlyRunId}/items/{itemId}/retries` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/MonthlyInvoiceRunController:76 |
| `/monthly-invoice-runs/simulations` | POST | ADMINISTRATIVO/DIRECTOR | rol leído (staff, alcance global por diseño); sin IDOR por alumno | bajo |  | billing/run/controller/MonthlyInvoiceSimulationController:29 |
| `/me/course-enrollments` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | enrollment/controller/MeCourseEnrollmentController:24 |
| `/me/program-enrollments` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | enrollment/controller/MeEnrollmentController:118 |
| `/me/section-enrollments` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | enrollment/controller/MeEnrollmentController:133 |
| `/me/section-enrollments/{id}/change-section` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | enrollment/controller/MeEnrollmentController:153 |
| `/me/section-enrollments` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | enrollment/controller/MeEnrollmentController:160 |
| `/me/course-enrollments` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | enrollment/controller/MeEnrollmentController:73 |
| `/me/course-enrollment-applications` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | pendiente (controller delega a use case que no leí) | ? |  | enrollment/controller/MeEnrollmentController:99 |
| `/me/program-enrollment-applications/{id}/documents` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo | B6 | enrollment/controller/ProgramEnrollmentApplicationController:105 |
| `/me/documents` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | enrollment/controller/ProgramEnrollmentApplicationController:114 |
| `/me/program-enrollment-applications` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | enrollment/controller/ProgramEnrollmentApplicationController:85 |
| `/me/program-enrollment-applications` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | enrollment/controller/ProgramEnrollmentApplicationController:95 |
| `/me/exam-boards` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | evaluation/controller/MeExamBoardRegistrationController:48 |
| `/me/exam-board-registrations` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | evaluation/controller/MeExamBoardRegistrationController:55 |
| `/me/exam-board-registrations` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | evaluation/controller/MeExamBoardRegistrationController:64 |
| `/me/exam-board-registrations/{id}/withdraw` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | evaluation/controller/MeExamBoardRegistrationController:73 |
| `/me/sessions` | DELETE | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | identity/controller/PersonController:103 |
| `/me/sessions/{id}` | DELETE | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | identity/controller/PersonController:109 |
| `/me/notification-preferences` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | identity/controller/PersonController:115 |
| `/me/notification-preferences` | PUT | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | identity/controller/PersonController:120 |
| `/me/avatar` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | identity/controller/PersonController:127 |
| `/me/avatar` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | identity/controller/PersonController:133 |
| `/me` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (propio) | bajo |  | identity/controller/PersonController:79 |
| `/me` | PUT | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (propio) | medio | B1 | identity/controller/PersonController:84 |
| `/me/password` | PUT | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (propio; revoca sesiones) | bajo |  | identity/controller/PersonController:89 |
| `/me/sessions` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí: studentId de CurrentStudentService o requireOwner/404 | bajo |  | identity/controller/PersonController:95 |
| `/me/notifications` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | pendiente (controller delega a use case que no leí) | ? |  | notification/controller/MeNotificationController:24 |
