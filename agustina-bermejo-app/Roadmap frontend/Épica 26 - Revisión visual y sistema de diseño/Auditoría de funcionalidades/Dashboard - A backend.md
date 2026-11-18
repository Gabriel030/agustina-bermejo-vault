# Dashboard - Ángulo A (backend hacia la pantalla)

Base: `origin/develop` (código y `contracts/openapi.json`). Auditoría de solo lectura.

## Hallazgo previo: solo el alumno tiene dashboard
- `frontend/src/features/workspace/routes.jsx:10` registra `inicio` solo para `alumno` (`AlumnoInicio`).
- Director, administrativo, preceptor y docente tienen `inicio` en `frontend/src/routes/roleConfig.js:15-27`, pero `renderRoleRoutes` (`frontend/src/routes/AppRouter.jsx:19-27`) lo cubre con `Placeholder`. Es la pantalla de aterrizaje de cuatro roles y está vacía.
- `AlumnoInicio` (`features/workspace/pages/AlumnoInicio.jsx:107-111`) usa solo: payment standing, mis cursos, matrículas de admisión pendientes y novedades. No usa StatCard ni gráficos.
- Único dashboard con métricas: `/financiero` (`features/billing/dashboard/FinancialDashboardPage.jsx`), de administrativo/director, no es el inicio.
- El backend no tiene endpoints agregados de conteo ("pendientes", "KPIs de inicio"). Todo se arma con GET de listas + filtro `status` (hay que contar en el cliente) o con endpoints por sección.

## Oportunidades (ordenadas por valor)

| # | Qué es (backend) | Rol | Front | Riesgo |
|---|---|---|---|---|
| 1 | **Bandeja de pendientes del director**: `GET /director-approval-requests?status=` (`enrollment/controller/DirectorApprovalRequestController.java:28`), `GET /graduation-requests?status=` (`graduation/controller/GraduationRequestController.java:75`), `GET /authorization-requests?status=` (`billing/authorization/controller/AuthorizationRequestController.java:50`, paginado, incluye `amount`, `expiresOn`, `requiredRole`). Hoy cada una vive en su pantalla (`DirectorAprobaciones`, graduation, `AuthorizationInboxPage`). | Director | M | Medio: son 3 llamadas; sin endpoint de conteo se trae la lista PENDING. Autorización es de facturación (pausada): ocultar si el módulo está apagado (`/me/modules`). |
| 2 | **Alumnos en riesgo de libre**: `GET /course-sections/{id}/attendance/absence-report?minAbsences=` y `/program-sections/{id}/...` (`attendance/controller/AttendanceController.java:257,265`) devuelve `absenceCount, atRisk, attendancePercent`; `/roster` (`:199,:206`) lo trae por alumno. Hoy solo lo ve el docente en tomar asistencia (`useDocenteAsistencia.js`). | Docente (sus comisiones vía `/me/teaching-sections`), Preceptor, Director | M | Medio: es por comisión (N llamadas por docente); para preceptor/director hay que iterar ciclos (`/academic-offering-cycles/{id}/sections`). Convendría un agregado backend. |
| 3 | **Solicitudes de asistencia y justificaciones pendientes**: `GET /attendance/change-requests?status=` (`attendance/controller/AttendanceChangeRequestController.java:64`) y `GET /attendance/justifications?status&page&size` (`AttendanceJustificationController.java:30`, trae `totalElements`, que sirve de contador sin traer todo). Hoy solo en `solicitudes-de-asistencia`. | Preceptor, Administrativo | S | Bajo |
| 4 | **Cuenta corriente / morosidad**: `GET /financial-dashboard` (`billing/controller/FinancialDashboardController.java:18`: `studentsInDebt`, `studentsUpToDate`, `monthlyCollected/Debt/Projected`) y `/financial-dashboard/debtors?sortBy=` (`:36`, `debtAgeDays`, `totalDebt`). Existe y se usa en `/financiero`, no en el inicio. | Administrativo, Director | S (reusar `KpiBlocks`) | Bajo técnico; facturación pausada, mostrar condicionado al módulo. |
| 5 | **Alertas operativas de facturación**: `GET /billing-run-alerts?from&to` (`billing/run/controller/BillingRunAlertController.java:18`, sin uso en front) y `GET /billing/configuration-alerts` (`billing/controller/BillingConfigurationAlertController.java:21`, usado solo en cohortes: `affectedEnrollments`, `reason`). | Administrativo, Director | S | Bajo; módulo pausado. |
| 6 | **Comprobantes de transferencia por revisar**: `GET /bank-transfer-receipts` (`billing/controller/BankTransferReceiptController.java:32`: `pendingBusinessDays`, `reviewAlertSent`, `declaredAmount`). Hoy solo en `AdministrativoFacturacion`. | Administrativo | S | Bajo; módulo pausado. |
| 7 | **Métricas de series temporales con meta**: `GET /billing/metrics/{panel}` (`billing/reporting/controller/BillingMetricsController.java:28`) y `/notification-metrics/collection-reminders` (`notification/reporting/controller/CollectionReminderMetricsController.java:15`): `months`, `series`, `goal.evaluation` ya listos para gráfico de tendencia (Recharts). | Director | M | Medio: `available/partial` hay que manejarlos (estado sin datos). |
| 8 | **Solicitudes de inscripción de carrera** a revisar: `GET /program-enrollment-applications` (con `admissionInvoice`, `status`); hoy solo del lado del alumno (`useCatalogo.js`). | Preceptor, Administrativo | S | Bajo |
| 9 | **Mesas de examen próximas**: `GET /exam-boards?status=` (`examDate`, `registrationStart/End`, `tribunal`, `classroom`); alumno: `GET /me/exam-boards` (usado solo en la pestaña de mesas). | Preceptor, Docente (si es tribunal), Alumno (próximas fechas) | S | Bajo |
| 10 | **Progreso académico del alumno**: `GET /me/program-enrollments/{id}/progress` (`creditosAcumulados/Requeridos`, `promedioGeneral`, `obligatoriasPendientes`, `gruposElectivos`) y `/me/section-enrollments/{id}/attendance/risk` (`absencePercent`, `maxAbsencePercent`, `libre`). Usado en Mis carreras/materias, no en el inicio. | Alumno | M | Bajo: gráfico de avance de créditos + semáforo de faltas por materia. |
| 11 | **Notificaciones no leídas**: `GET /me/notifications` (`read`, `type`, `relatedEntityType`); hoy campana, no en el inicio. | Todos | S | Bajo |
| 12 | **Estado de reintegros / saldo a favor**: `GET /me/credit-balance`, `/me/refund-requests` (`pendingAmount`, `completedAmount`). | Alumno | S | Bajo; facturación pausada. |
| 13 | **Aulas libres para asignar**: `GET /terms/{id}/classrooms/availability` (requiere día y horario: no sirve como métrica de ocupación global). | Preceptor | L | Alto: no hay endpoint de ocupación agregada. |
| 14 | **Grilla de notas por comisión**: `GET /course-sections/{id}/grade-grid` (`condition`, notas, `minApprovalGrade`) permite promedios y distribución por comisión (`useTeacherGradeGrid.js` solo la edita). | Docente | M | Medio: N llamadas, y calcular promedios en el cliente. |
| 15 | **Comisiones con propuestas pendientes**: `GET /academic-offering-cycles/{id}/sections` expone `pendingApproval`, `pendingModification`, `lastRejectionReason`, `capacity`. | Preceptor, Director | M | Medio: iterar ciclos. |

## Faltantes de backend (no existen hoy)
- Endpoint agregado de conteos pendientes por rol (hoy hay que traer listas y contar).
- Cupos casi llenos: `capacity` está en `GET /course-sections/{id}` y en `/academic-offering-cycles/{id}/sections`, y `/roster` da los inscriptos, pero no existe ocupación agregada ni lista de espera consultable (no hay endpoint de waitlist en el contrato).
- Alumnos en riesgo agregados por preceptor/director (hoy por comisión).
- Ocupación global de aulas.
- Promedios/aprobación por materia o carrera (solo grilla por comisión).
- Evaluación no tiene resumen por alumno fuera de `/me/.../grade-items`.

## Top 3 por valor
1. Inicio del director con pendientes (aprobaciones + egresos + autorizaciones) y KPIs de `/financial-dashboard` (S/M, endpoints ya existentes).
2. Inicio del docente/preceptor con alumnos en riesgo de libre (absence-report/roster) y solicitudes/justificaciones pendientes (`totalElements`).
3. Inicio del alumno: progreso de créditos y semáforo de faltas por materia, más próximas mesas de examen (endpoints ya disponibles, solo falta UI).
