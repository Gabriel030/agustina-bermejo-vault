# Dashboard de inicio por rol - Ángulo B (producto hacia backend)

Base: `origin/develop`. Auditoría de solo lectura (tope 45k tokens), verificación por lectura de código; no se ejecutó la UI.

## Hallazgo central
- Solo **alumno** tiene un Inicio real: `frontend/src/features/workspace/pages/AlumnoInicio.jsx` (identidad, estado de pago, matrícula pendiente, cursos activos/en espera, novedades; el banner es placeholder).
- **director, administrativo, preceptor, docente** caen en `<Placeholder titulo="inicio" />` (`frontend/src/routes/AppRouter.jsx:26`, páginas listadas en `frontend/src/routes/roleConfig.js`). Hoy no tienen dashboard de inicio.
- platform_admin redirige a `primer-director` (`features/platform/routes.jsx:8`).
- Referencia de mercado (Épica 25.D1): tablero de riesgo de deserción, agenda y recordatorios, asistencia por QR, calendario académico, mensajería, reportes para dirección.

## Soporte backend verificado (endpoints existentes)
| Necesidad | Endpoint | Estado |
|---|---|---|
| Aprobaciones del director | `GET /director-approval-requests` (+approve/reject), `GET /authorization-requests` | existe |
| Finanzas (morosidad, KPIs) | `GET /financial-dashboard`, `/financial-dashboard/debtors`, `/billing/metrics/{panel}` | existe |
| Contactos de mora | `GET /collection-reminders/contact-list` | existe |
| Solicitudes de cambio de asistencia | `GET /attendance/change-requests` | existe (sin conteo agregado) |
| Egreso | `GET /graduation-requests` | existe |
| Docente: comisiones | `GET /me/teaching-sections` | existe |
| Docente: asistencia/notas por comisión | roster, `class-sessions/{date}`, `grade-grid` | existe por comisión, sin vista "pendientes de hoy" |
| Alumno: asistencia, riesgo, notas | `/me/section-enrollments/{id}/attendance(/risk)`, `/grade-items` | existe |
| Alumno: mesas | `/me/exam-boards`, `/me/exam-board-registrations` | existe |
| Alumno: pagos | `/me/invoices`, payment standing | existe (ya usado) |
| Horarios | `SectionScheduleSlot`, `SectionScheduleFinder` (interno) | modelo existe; sin endpoint "agenda de hoy" verificado |
| Preceptor: ingresantes | `/prospects`, `/students/{id}/documents` | existe, sin conteo de pendientes |
| Riesgo de deserción / cohortes | solo asistencia por alumno | falta agregado (Épica 15) |

## Priorizado por rol
Leyenda: Backend = Listo / Parcial / Falta. Esfuerzo S/M/L.

### Director - "¿cómo está el instituto y qué necesita mi aprobación?"
| # | Mejora | Valor | Backend | Esf. |
|---|---|---|---|---|
| 1 | Bandeja "Requiere tu aprobación" con conteo y accesos (aprobaciones + autorizaciones + egresos) | Muy alto | Listo (3 listados; conviene un endpoint de conteos) | S |
| 2 | KPIs financieros resumidos (cobrado vs. meta, mora, deudores top) reutilizando `/financial-dashboard` | Alto | Listo | S |
| 3 | Salud académica: asistencia promedio, alumnos en riesgo, inscripciones abiertas/cupos | Alto | Parcial (riesgo por alumno; falta agregado por instituto) | M |
| 4 | Alertas de configuración y corridas de facturación (`billing-configuration-alerts`, `billing-run-alerts`) | Medio | Listo | S |
| 5 | Tendencia altas/bajas y deserción | Medio | Falta | L |

### Administrativo - "¿qué trámites tengo pendientes?"
| # | Mejora | Valor | Backend | Esf. |
|---|---|---|---|---|
| 1 | Cola de trámites: solicitudes de asistencia, constancias, ingresantes por confirmar, comprobantes de transferencia por validar | Muy alto | Parcial (listados por separado, sin conteos unificados) | M |
| 2 | Morosos del día / lista de contacto de cobranza | Alto | Listo | S |
| 3 | Estado de emisión mensual y corridas | Medio | Listo | S |
| 4 | Buscador global de alumno | Medio | Parcial | M |

### Preceptor - "¿qué comisiones/alumnos requieren atención hoy?"
| # | Mejora | Valor | Backend | Esf. |
|---|---|---|---|---|
| 1 | Comisiones de hoy con asistencia no tomada | Muy alto | Parcial (hay roster y class-sessions; falta "sesiones sin asistencia") | M |
| 2 | Alumnos en riesgo de libre por asistencia | Alto | Parcial (riesgo por alumno; falta listado por comisión) | M |
| 3 | Solicitudes de justificación / cambio de asistencia pendientes | Alto | Listo (`/attendance/change-requests`) | S |
| 4 | Mesas de examen próximas e inscriptos | Medio | Listo | S |
| 5 | Períodos y cierres próximos | Medio | Parcial | S |

### Docente - "¿mis clases de hoy, asistencia pendiente, notas por cargar?"
| # | Mejora | Valor | Backend | Esf. |
|---|---|---|---|---|
| 1 | Mis clases de hoy (horario, aula) con botón directo a tomar asistencia | Muy alto | Parcial (`/me/teaching-sections` + slots; falta agenda diaria con aula) | M |
| 2 | Asistencia pendiente de tomar (clases pasadas sin registro) | Alto | Falta (consulta nueva) | M |
| 3 | Notas por cargar / ítems de evaluación sin completar | Alto | Parcial (`grade-grid` por comisión; falta resumen) | M |
| 4 | Alumnos con asistencia en riesgo en mis comisiones | Medio | Parcial | M |
| 5 | Publicar aviso rápido a la comisión | Medio | Listo (`AnnouncementController`) | S |

### Alumno - "¿próximas clases, notas, inscripción abierta, pagos?"
Ya cubre pagos, cursos y novedades. Falta:
| # | Mejora | Valor | Backend | Esf. |
|---|---|---|---|---|
| 1 | Próximas clases / horario de hoy | Alto | Parcial (slots sin endpoint "me/agenda") | M |
| 2 | Alerta de asistencia en riesgo por materia | Alto | Listo (`/me/.../attendance/risk`) | S |
| 3 | Últimas notas publicadas | Alto | Listo (`/grade-items`; falta "recientes") | S |
| 4 | Mesas de examen abiertas para inscribirse | Medio | Listo | S |
| 5 | Próximo vencimiento de cuota con acceso a pagar | Alto | Listo (invoices) | S |

## Tres mejoras de mayor valor
1. Construir el Inicio del **Director** como bandeja de aprobaciones + KPIs financieros (backend listo, esfuerzo S).
2. Inicio del **Docente** y **Preceptor** con clases de hoy y asistencia pendiente (requiere endpoint de agenda diaria y sesiones sin asistencia, M).
3. Inicio del **Administrativo** como cola unificada de trámites con conteos (endpoint agregador de pendientes, M); el mismo agregador sirve al Director.

## Recomendación transversal
Un único endpoint `GET /me/home-summary` por rol (conteos y próximos eventos) evita N pedidos al abrir la app (coherente con 25.A rendimiento).
