# Análisis - Flujos de punta a punta por rol (8-nov)

Análisis de solo lectura. Objetivo del dueño: que la app sea funcional, con flujos consistentes y sólidos. Punto de vista: recorrer, por rol, el camino completo pantalla → ruta → hook → endpoint → caso de uso, y marcar dónde el flujo se corta, miente o diverge.

## Resumen ejecutivo

- Hay **2 flujos bloqueantes** que dejan sin camino de salida a procesos centrales: (B1) las solicitudes de inscripción a carrera no tienen bandeja de staff, y (B2) el Director no tiene pantalla para aprobar o rechazar los ciclos que Preceptoría le envía, y la aprobación es lo que activa las comisiones. Ambos están confirmados contra el código de `origin/develop`.
- El B1 ya figura en `Deuda técnica y gaps de QA` como entrada #24 desde el 2-oct y sigue abierto en develop. El B2 no figura en ese documento.
- Los flujos de **certificados** (egreso con QR y constancia de regular verificable) tienen backend completo y página pública de verificación, pero ninguna pantalla de emisión: la página `/verificar/:code` no puede tener nada que verificar.
- Hay 9 hallazgos importantes (alumno de curso sin asistencia ni notas, rol múltiple sin selector, "Medios de pago" que no gobierna nada, campana de notificaciones que lleva a destinos de otro rol o no lleva a ningún lado, acciones de staff por matrícula sin UI, facturación OFF/MIRROR mal reflejada en el alumno, etc.) y 8 menores.
- Método: se extrajo `git archive origin/develop` a un directorio temporal (el checkout local está ~600 commits atrás), se inventariaron 474 endpoints de 123 controllers con su `@PreAuthorize`, se extrajeron las llamadas `apiFetch` del front y las tablas de rutas, y se cruzaron. Todo lo que no pude confirmar leyendo código está en la sección "Lo no verificado". No se ejecutó la app, ni Maven, ni se abrió el navegador.

## 1. Mapa de flujos por rol

Leyenda de estado: OK = recorrido completo verificado en código; CORTADO = falta un tramo; PARCIAL = existe pero con huecos.

### 1.1 Aspirante / Alumno

| Flujo | Pantalla (ruta) | Endpoint | Estado |
|---|---|---|---|
| Registro y verificación de email | `/registrarse`, `/verificar-email` (`identity/routes.jsx:14-17`) | `/auth/register`, `/verify-email` | OK |
| Catálogo y detalle | `/catalogo`, `/catalogo/carreras/:id`, `/catalogo/cursos/:id` (`enrollment/routes.jsx`, rutas shared) | `/programs`, `/courses` (+pricing, cohorts) | OK |
| Solicitud de alta a carrera (documentos) | `/catalogo/carreras/:id/inscribirme`, `/mis-solicitudes/:id` | `POST /me/program-enrollment-applications[/with-documents]` | OK hasta enviar |
| Aprobación de la solicitud | (ninguna) | `/program-enrollment-applications/{id}/approve` | **CORTADO, ver B1** |
| Pago de matrícula de ingreso | `/alumno/pagos/:invoiceId/seleccion\|transferencia\|online` | `/me/invoices/{id}/bank-transfer-receipts`, `mp-preference` | OK (condicionado al modo de facturación, ver I8) |
| Inscripción a curso | `/catalogo/cursos/:id/inscribirme` | `POST /me/course-enrollments` | OK |
| Cursada de curso (asistencia, notas) | `/alumno/mis-cursos` | `/me/course-section-enrollments/*` | **CORTADO, ver I2** |
| Inscripción a materias de la carrera | `/alumno/mis-carreras` → tab Materias → "Inscribirme a materias" | `POST /me/section-enrollments` | OK si hay comisiones ACTIVE (ver B2) |
| Baja de una materia | tab Materias → detalle de materia | `POST /me/section-enrollments/{id}/withdraw` | OK |
| Cambio de comisión | (ninguna) | `POST /me/section-enrollments/{id}/change-section` | Sin pantalla (I6) |
| Asistencia y justificación | tab Asistencia | `/me/section-enrollments/{id}/attendance`, `POST /me/attendance/{id}/justify` | OK |
| Notas | tab Notas | `/me/section-enrollments/{id}/grade-items` | OK |
| Mesas de examen (inscribirse y bajarse) | tab Mesas de examen | `/me/exam-boards`, `/me/exam-board-registrations` | OK |
| Solicitud de egreso | tab Egreso | `/me/program-enrollments/{id}/graduation-request` | OK hasta "aprobado"; no hay documento (I1) |
| Constancias (regular, materias aprobadas) | botones en Mis carreras | `/me/program-enrollments/{id}/certificates/*` | OK (pipeline autoservicio, distinto del verificable, I1) |
| Pagos, comprobantes, notas de crédito | `/alumno/pagos/**` | `/me/...invoices`, `/me/bank-transfer-receipts` | OK; reembolso del alumno sin pantalla (I9) |
| Novedades y campana | Inicio, campana del header | `/me/announcements`, `/me/notifications` | PARCIAL (I5) |
| Perfil, clave, sesiones, preferencias | `/perfil` (link del header, `TopHeader.jsx:28`) | `/me`, `/me/sessions`, `/me/notification-preferences` | OK |

### 1.2 Docente

| Flujo | Pantalla | Endpoint | Estado |
|---|---|---|---|
| Ver comisiones dictadas | `/docente/mis-comisiones` | `/me/teaching-sections` | OK |
| Proponer configuración de evaluación | detalle de comisión → tab Evaluación | `/me/section-evaluation-configs/**` | OK (la aprueba el Director) |
| Tomar asistencia, historial, reporte, export | `/docente/tomar-asistencia` y tab Alumnos | `/{program\|course}-sections/{id}/attendance/**`, roster | OK |
| Pedir cambio de asistencia | `/docente/tomar-asistencia?tab=pedidos` | `POST /attendance/{id}/change-requests` | OK |
| Cargar y publicar notas | tab Notas | `/{program\|course}-sections/{id}/grade-grid`, `grade-items/publish` | OK |
| Avisos a la comisión | tab Avisos, `/avisos/nuevo` | `/{type}-sections/{id}/announcements` | OK |
| Mesas de examen donde integra el tribunal | (ninguna) | `GET /exam-boards` permitido a DOCENTE (`ExamBoardController.java:58-66`) | Sin pantalla (I7) |

### 1.3 Preceptor

| Flujo | Pantalla | Endpoint | Estado |
|---|---|---|---|
| Padrón, legajo, alta por mostrador | `/preceptor/alumnos`, `alumnos/nuevo`, `alumnos/:id` | `/students`, `/prospects/**` | OK |
| Inscribir a un alumno | `alumnos/:id/inscribir` | `/students/{id}/program-enrollments`, `/course-enrollments` | OK |
| Revisar solicitudes de inscripción | (ninguna) | `GET /program-enrollment-applications` | **CORTADO, B1** |
| Oferta académica, ciclos y comisiones | `oferta-academica`, `nuevo-ciclo` | `/academic-offering-cycles/**` | OK hasta "Enviar a aprobación"; **CORTADO después, B2** |
| Editar una comisión ya aprobada | (ninguna) | `/subject-sections/{id}/modification-request` | Sin pantalla (B2) |
| Mesas de examen | `/preceptor/mesas-de-examen` | `/exam-boards/**` | OK |
| Justificaciones y cambios de asistencia | `solicitudes-de-asistencia` | `/attendance/justifications`, `/attendance/change-requests` | OK |
| Períodos | `periodos` | `/terms/**` | OK |

### 1.4 Administrativo

| Flujo | Pantalla | Endpoint | Estado |
|---|---|---|---|
| Padrón, alta e inscripción | igual que Preceptor | idem | OK |
| ABM de materias, carreras y cursos | `gestion-academica/**` | `/subjects`, `/programs`, `/courses` | OK (materias pasan por aprobación del Director) |
| Feriados | `feriados` | `/holidays` | OK |
| Cobros, comprobantes, notas de crédito, reembolsos | `facturacion`, `alumnos/:id/reembolsos/nuevo` | `/students/{id}/cash-payments`, `/bank-transfer-receipts` | OK |
| Emisión mensual, precios, descuentos, recordatorios | `emision-mensual`, `precios`, `descuentos` | `/monthly-invoice-runs`, `/prices`, `/discount-definitions` | OK |
| Egresos por verificar | `egresos-por-verificar` | `/graduation-requests/{id}/verify-debt` | OK |
| Constancias | menú "Constancias" sin ruta (`roleMenu.js:21,62`) | `/regular-certificates/**`, `/graduation-certificates` | **Sin pantalla (I1)** |
| Mesas, ciclos y comisiones | (ninguna) | permitidos por backend (`@PreAuthorize` PRECEPTOR o ADMINISTRATIVO) | Permiso sin pantalla (I7) |

### 1.5 Director

| Flujo | Pantalla | Endpoint | Estado |
|---|---|---|---|
| Bandeja de aprobaciones | `/director/aprobaciones` (4 bandejas: facturación, configuración de evaluación, egresos, excepciones; `DirectorAprobaciones.jsx`) | varios | OK para esas 4 |
| Aprobar materias | `gestion-academica` (`DirectorSubjectReview`) | `/subjects/{id}/approve\|reject` | OK |
| Aprobar ciclos de oferta y modificaciones de comisión | (ninguna) | `/academic-offering-cycles/{id}/approve\|reject`, `/subject-sections/{id}/modification-request/approve\|reject` | **CORTADO, B2** |
| Aprobar egresos | `aprobaciones/egresos` | `/graduation-requests/{id}/approve` | OK; sin emisión del certificado (I1) |
| Corregir notas, ver notas por comisión | `oferta-academica/.../notas` | `/grade-items/{id}/corrections` | OK |
| Facturación, precios, términos del pago anual, años lectivos | varias | varios | OK; mora, planes de pago y períodos sin pantalla (I9) |
| Ajustes del instituto | `ajustes-del-instituto` | `/institution/academic-settings` | OK; turnos (`/shift-ranges`) sin pantalla (menor) |

### 1.6 Platform admin

| Flujo | Pantalla | Endpoint | Estado |
|---|---|---|---|
| Alta del primer director | `/platform_admin/primer-director` | `/platform/provisioning/first-director` | OK |
| Encender o apagar módulos y modo de facturación | `/platform_admin/modulos` | `/platform/features/**` | OK |

## 2. Hallazgos priorizados

### Bloqueantes

**B1. Las solicitudes de inscripción a carrera quedan PENDING para siempre: no hay bandeja de staff**
- Escenario: una persona se registra, elige una carrera, sube DNI y analítico y envía. El estado queda `PENDING`. Ni Preceptoría ni Administración tienen dónde ver, aprobar o rechazar la solicitud. Sin aprobación no se emite la factura de matrícula de ingreso, no se otorga el rol ALUMNO y la persona nunca ve "Mis carreras". Además, el staff no recibe ninguna notificación de que llegó una solicitud: la lista de 58 tipos de `NotificationType` no incluye "solicitud recibida" (solo `PROGRAM_APPLICATION_APPROVED`, hacia el alumno).
- Evidencia: endpoints `ProgramEnrollmentApplicationController.java:121,128,136` (PRECEPTOR o ADMINISTRATIVO). `ApproveProgramEnrollmentApplicationService.java:43-51` exige `PENDING` y recién ahí emite la factura de admisión. En el front, los únicos usos de `program-enrollment-applications` son `/me/...` (`features/enrollment/hooks/useCatalogo.js:52,73,102`, `DetalleSolicitud.jsx:86`). `roleMenu.js` no tiene ítem de solicitudes de inscripción para ningún rol de staff.
- Matiz: el camino alternativo (inscribir en mostrador desde `alumnos/:id/inscribir`) existe, por eso el sistema "parece" funcionar con datos de demo. El autoservicio de la Épica 7 es lo que no cierra.
- Referencia previa: `Deuda técnica y gaps de QA` entrada #24 (2-oct), todavía vigente.

**B2. El Director no puede aprobar ni rechazar ciclos de oferta: las comisiones nunca se activan**
- Escenario: Preceptoría arma el ciclo 2027 con el asistente "Nuevo ciclo" y toca "Enviar a aprobación". El ciclo pasa a `PENDING_APPROVAL` ("En revisión" en `PreceptorDetalleCarrera.jsx:19`). El Director no tiene ninguna pantalla donde verlo ni decidir. Como las comisiones solo pasan a `ACTIVE` al aprobar el ciclo, los alumnos no encuentran comisiones para inscribirse (`/subjects/{id}/sections?status=ACTIVE`, `useStudentEnrollment.js:8-13`) y el staff tampoco las ve al inscribir (`useStaffEnrollment` filtra ciclos `APPROVED`). Si el Director rechaza (no puede), `RejectionReasonNotice` y "Corregir y reenviar" esperan un motivo que nadie puede cargar.
- Evidencia: `useCiclos.js:68` (`useSubmitCiclo`) y `PreceptorNuevoCiclo.jsx:585` son el único tramo front del flujo. No hay ningún llamador de `/academic-offering-cycles/{id}/approve|reject` ni de `/subject-sections/{id}/modification-request[/approve|/reject]` en el front. `ApproveCycleService.java:47-72` valida choques de aula y de instructor y recién después pone las comisiones en `ACTIVE`. No hay llamadores de `/program-sections/{id}/activate` ni `/course-sections/{id}/activate`. `DirectorAprobaciones.jsx` lista solo facturación, configuración de evaluación, egresos y excepciones.
- Sin camino de vuelta tampoco para el pedido de modificación de una comisión ya aprobada (Preceptoría no tiene botón, el Director no tiene bandeja). La entrada QA-001 de `Deuda técnica` (rechazo que deja horarios cambiados) refiere a ese endpoint, pero tampoco lo muestra como inaccesible.
- Nota: la ruta `oferta-academica/nuevo-ciclo` es solo `preceptor` (`academic-structure/routes.jsx:41`) aunque el backend también lo permite a ADMINISTRATIVO.

### Importantes

**I1. Certificados: emisión sin pantalla, verificación pública sin nada que verificar**
- Escenario A (egreso): el alumno pide el egreso, Administración verifica deuda, el Director aprueba y el alumno ve "Ya egresaste" (`GraduationTab.jsx:21`). Nadie puede emitir el certificado de egreso con QR: `POST /graduation-certificates` y `GET /graduation-certificates/{id}/pdf` (`GraduationCertificateController.java:36-43`) no tienen llamador en el front.
- Escenario B (constancia verificable): el menú de Administrativo y Director tiene "Constancias" (`roleMenu.js:21,62,86`) pero la ruta no existe, así que `hasRealScreen` la oculta (`menuAccess.js:19-21,29-31`) y por URL cae en el Placeholder "Próximamente". `RegularCertificateController` (eligibility, emitir, listar, PDF) y `RegularCertificateRequestController` quedan sin uso.
- Consecuencia: la página pública `/verificar/:code` (`graduation/routes.jsx:15`) existe, pero ningún flujo UI genera códigos. El alumno sí puede bajar una "constancia de alumno regular" por el pipeline de autoservicio (`MeCertificateController.java`, `CertificateActions.jsx`), que es otro generador distinto, sin la verificación de la Épica 23.

**I2. El alumno de un curso no puede ver su asistencia, sus notas ni el detalle del curso**
- Escenario: el docente toma asistencia y carga notas del curso (rutas `course-sections/...` sí tienen pantalla). El alumno entra a "Mis cursos" y ve tarjetas sin enlace ni detalle: nombre, estado y progreso.
- Evidencia: `AlumnoMisCursos.jsx` (`CourseCard` sin `onClick` ni `Link`). Endpoints sin llamador: `GET /me/course-section-enrollments`, `.../{id}`, `.../{id}/attendance`, `.../attendance/risk`, `.../{id}/grade-items` (`MeCourseSectionEnrollmentController.java:46-66`). Tampoco puede justificar faltas de curso.

**I3. Rol múltiple: el landing depende de `roles[0]` sobre un `Set`, y no hay selector de rol**
- Escenario: una persona con DOCENTE y ALUMNO (o PRECEPTOR y DOCENTE) entra y aterriza en la sección del primer rol de la lista. Las rutas compartidas (`/catalogo`, `/perfil`) usan el layout del primer rol. No hay forma de cambiar de rol desde la UI; solo tipeando la URL, porque `ProtectedRoute` acepta cualquier rol incluido.
- Evidencia: `Person.java:71` (`Set<Role> roles = new HashSet<>()`), `PersonResponse.java:37` (`.stream().map(Role::getName).toList()` sin orden), `AppRouter.jsx:18,42,122` y `Registrarse.jsx:39` usan `roles[0]`. No hay "switchRole" ni equivalente en el front (búsqueda sin resultados). `StudentOnboarding.java:120` otorga ALUMNO con `grantStudentRoleIfMissing` a cualquier `Person`.
- Ver "no verificado" sobre cuándo un staff real termina con dos roles.

**I4. "Medios de pago" (efectivo, transferencia, pasarela) no gobierna nada de lo que ve o hace el alumno**
- Escenario: el Director apaga "Transferencia bancaria" en `/director/medios-de-pago`. El alumno sigue viendo la transferencia en la selección de pago y puede subir el comprobante.
- Evidencia: el selector del alumno decide por `config.bankCbu|bankAlias` y `config.mpEnabled` de `/payment-config` (`AlumnoPagarSeleccion.jsx:61-62`). `GET /me/payment-methods` y el bloque `paymentMethods` de `/me/modules` no tienen consumidor en el front. En el backend, `PaymentMethodAvailability.isAvailable` solo lo lee `MyPaymentMethodsReader`; ni `MeInvoiceController` ni la carga de comprobantes consultan `PAYMENT_METHOD_*` (búsqueda en `backend/src/main` sin otros usos).

**I5. La campana de notificaciones: destinos de otro rol y 44 de 58 tipos sin destino**
- Escenario 1: `GRADUATION_REQUEST_PENDING_REVIEW` va al tópico `GRADUATION_SUPERVISION` (staff, `GraduationRequestPendingReviewNotification.java:19-21`), pero al hacer clic el front navega a `/alumno/mis-carreras` (`NotificationBell.jsx:68-71`): el staff cae en `/no-autorizado`.
- Escenario 2: el Director recibe `AUTHORIZATION_REQUESTED` y `SECTION_EVAL_CONFIG_PROPOSED` (tópico `DIRECTOR_APPROVALS`) y el clic no lleva a ningún lado; tampoco hay contadores de pendientes en el menú (`Sidebar.jsx` sin badges). El alumno recibe `PAYMENT_RECEIPT_APPROVED/REJECTED`, `EXAM_BOARD_*` y el clic no hace nada.
- Evidencia: `NotificationBell.jsx:51-83` solo maneja avisos, cambios de asistencia, notas, egreso, borradores de emisión y solicitud aprobada (14 tipos). `NotificationType.java` tiene 58.

**I6. El staff no puede dar de baja una matrícula, un curso ni una materia, ni cambiar de comisión**
- Escenario: un alumno pide a Preceptoría bajarse de una materia o pasar de comisión B a A. No existe acción: el legajo solo ofrece baja total del alumno (`useAccionesLegajo.js:8`, `LegajoAlumno.jsx:48,147`) y reseteo de clave.
- Evidencia: sin llamador `POST /program-enrollments/{id}/withdraw`, `/course-enrollments/{id}/withdraw`, `/section-enrollments/{id}/withdraw`, `/course-section-enrollments/{id}/withdraw`, `/section-enrollments/{id}/change-section`, ni el equivalente del alumno `/me/section-enrollments/{id}/change-section`.

**I7. Permisos de backend sin pantalla en los roles que corresponden**
- Docente: puede listar y ver mesas donde integra el tribunal (`ExamBoardController.java:58-72`, `listForTribunalMember`), pero no hay ruta ni hook docente (solo `PreceptorMesaExamen`).
- Administrativo: el backend le permite crear, cerrar y armar tribunal de mesas, ciclos, comisiones e instructores (`@PreAuthorize` "PRECEPTOR or ADMINISTRATIVO"), pero su menú no tiene "Oferta académica" ni "Mesas de examen" (`roleMenu.js:57-75`, `evaluation/routes.jsx:15` solo preceptor).
- No es un error de seguridad sino una decisión de producto no resuelta: confirmar si el reparto Preceptor/Administrativo es intencional.

**I8. El front del alumno ignora el modo de facturación (OFF/MIRROR)**
- Escenario con facturación OFF: `Estado de cuenta` en Inicio muestra "No tenés saldo pendiente" en verde. Es una afirmación falsa: `/me/enrollment-payment-status` está bajo `@RequiresModule(BILLING)` a nivel clase (`MeInvoiceController.java:35`) y responde 404 con el módulo apagado, por lo que `standing` queda `undefined` y el render cae en la rama de éxito (`AlumnoInicio.jsx:253-268`, `usePaymentStanding.js`).
- Escenario con MIRROR ("calcula sin cobrar", donde "los alumnos no ven precios", `featureCatalog.js:29`): `useMyModules.js:20` considera habilitada la facturación para todo modo distinto de OFF, así que el alumno ve "Pagos" y "Pagar matrícula", pero `mp-preference` y la carga de comprobante exigen `minMode = FULL` (`MeInvoiceController.java:69-80`) y devuelven 404. Solo `DraftInvoicesPage.jsx:66` consulta `billingMode`.
- Verificado leyendo código; no ejecuté los dos modos.

**I9. Endpoints de facturación sin pantalla (varios ya diferidos; falta decidir cuáles son MVP)**
- Sin llamador en el front: selección y opciones de plan de pago (`/{course-enrollments|program-enrollments}/{id}/payment-plan`, `/programs|courses/{id}/payment-plan-options`), configuración de mora (`/late-payment-settings`), períodos de facturación (`/billing-periods`), asignaciones de saldo a favor (`/students/{id}/current-account/allocations`), facturas ad hoc (`/…/invoices/ad-hoc`), paso al año siguiente (`/program-enrollments/{id}/advance-billing-year`), reembolsos pedidos por el alumno (`/me/refund-requests`), botón de acreditación `GET /payment-config/qr-image`.
- Ya registrados como diferidos en la memoria del proyecto: mora y reembolso real. El resto no estaba en el registro.

### Menores

- **M1. "Volver a Materias" lleva a Inicio.** `AlumnoMateriaDetalle.jsx:56` navega a `/alumno/mis-carreras/materias`, ruta que no existe (solo `mis-carreras/materias/:id`); el comodín `*` de `AppRouter.jsx` redirige a `/` y de ahí a `/alumno/inicio`. Debería ir a `/alumno/mis-carreras?tab=materias`.
- **M2. Tres vocabularios para el mismo estado de pago.** Inicio muestra "Atrasado" y colapsa SUSPENDED y WITHDRAWN_FOR_NONPAYMENT en "Atrasado" (`usePaymentStanding.js`, `AlumnoInicio.jsx:34`), Pagos muestra "Moroso/Suspendido/Dado de baja" (`AlumnoPagos.jsx:17-22`), Facturación staff muestra "En mora" (`AdministrativoFacturacion.jsx:66-71`).
- **M3. Placeholders visibles.** Inicio del alumno tiene un carrusel con contenido genérico y "De tu interés: Próximamente" (`AlumnoInicio.jsx`); `alumno/opciones` y `constancias` existen como ruta Placeholder por URL (`AppRouter.jsx:renderRoleRoutes`).
- **M4. Landing del staff sin tablero.** `inicio` redirige a la primera pantalla real del rol (Padrón de alumnos para Preceptor, Administrativo y Director; `AppRouter.jsx:24-27`, `index` route) y no hay contadores de pendientes: el Director debe ir a buscar sus aprobaciones.
- **M5. Detalle de comisión del docente dependiente de `?type=COURSE`.** Sin el parámetro un curso se interpreta como carrera y muestra "No encontramos esta comisión" (`DocenteComisionDetalle.jsx` líneas 23-27 y 56-72); un enlace o marcador sin el parámetro falla.
- **M6. Hooks de catálogo duplicados.** `hooks/useCatalogo.js` (124 líneas) y `features/enrollment/hooks/useCatalogo.js` (112) conviven; usan las mismas query keys en parte pero uno envía el alta en `POST /me/program-enrollment-applications` y el otro en `/with-documents`. El impacto real sobre la invalidación de caché no está verificado.
- **M7. Turnos no configurables.** `GET/PUT /shift-ranges` sin pantalla; los módulos horarios están en `classroomModules.js`.
- **M8. Constancias del alumno siempre visibles.** `CertificateActions.jsx` muestra los dos botones sin consultar elegibilidad; el rechazo (por deuda o sin cursada activa, `ProgramCertificateIssuer`) llega recién como toast tras el clic.

## 3. Backlog de paquetes de arreglo (cada uno ≤100k tokens)

Orden sugerido por impacto. Todos los que tocan pantallas nuevas pasan por `ux-advisor` y mockup (regla del proyecto: front primero).

| Paquete | Alcance | Hallazgos | Estimación |
|---|---|---|---|
| P1 | Bandeja de solicitudes de inscripción (Preceptor/Administrativo): lista, detalle con documentos, aprobar, rechazar con motivo, ruta y menú | B1 | 80k |
| P1b | Notificación al staff por solicitud nueva (tópico), enlace desde la campana, contador de pendientes | B1, I5 | 40k |
| P2 | Bandeja del Director para ciclos: lista, detalle con comisiones y choques, aprobar, rechazar con motivo; sumar la tarjeta a `DirectorAprobaciones` | B2 | 90k |
| P2b | Pedido de modificación de comisión (Preceptoría) y su aprobación (Director), con tabla Hoy/Nuevo/Diferencia | B2 | 70k |
| P3 | Pantalla "Constancias" (Administrativo/Director): elegibilidad, emitir constancia verificable, listar, PDF | I1 | 70k |
| P3b | Emisión del certificado de egreso desde el detalle del egreso aprobado, con descarga para el alumno | I1 | 60k |
| P4 | Detalle de curso del alumno: asistencia, notas, avisos, riesgo, usando `/me/course-section-enrollments/*` | I2 | 70k |
| P5 | Rol múltiple: orden determinista de roles en backend, selector de rol en el header, tests de landing | I3 | 40k |
| P6 | "Medios de pago": el front del alumno usa `/me/payment-methods`; el backend rechaza métodos apagados en comprobante y preferencia | I4 | 50k |
| P7 | Tabla única tipo-de-notificación → destino por rol, test dirigido por tabla que cubra los 58 tipos | I5 | 50k |
| P8 | Acciones por matrícula en el legajo (baja de matrícula, curso y materia; cambio de comisión) con confirmación | I6 | 80k |
| P9 | Modo de facturación en el front del alumno: respetar OFF y MIRROR en Inicio, Pagos y avisos; unificar vocabulario de estado de pago | I8, M2 | 40k |
| P10 | Mesas: vista del docente (tribunal, inscriptos) y decisión de ruta para Administrativo | I7 | 60k |
| P11 | Spike de decisión sobre el resto de facturación sin pantalla (planes de pago, mora, períodos, asignaciones, ad hoc, año siguiente): qué entra al MVP | I9 | 30k |
| P12 | Menores: M1, M3, M4 (contadores de pendientes), M5, M8 | M1-M5, M8 | 40k |

## 4. Lo no verificado

- No ejecuté la aplicación ni el backend; todo es lectura de código en `origin/develop`. Los comportamientos de I8 (respuestas 404 con módulos apagados) salen de leer `RequiresModuleInterceptor.java` y los controllers, no de probarlos.
- No sé si los datos de demo o el seed pre-aprueban solicitudes y ciclos. Es lo más probable si el equipo hoy no choca con B1 y B2 en sus demos; habría que mirar el seed (`LocalSeedRunner`, `DemoLearnerAccountsSeeder`).
- No tracé de punta a punta el alta por mostrador (`/prospects/*`, confirmar prospecto, enviar verificación) ni el flujo de lista de espera de cursos.
- No confirmé si el planificador de planes de pago (`payment-plan`) es obligatorio para emitir cuotas o si hay un plan por defecto; por eso I9 no lo califica como bloqueante.
- No verifiqué si el final de una mesa exige estar inscripto en `ExamBoardRegistration` (la grilla del docente usa `finalEnabled`, `GradeStudentSheet.jsx:18-23`, pero no revisé la regla del backend).
- Sin confirmar qué flujos de staff terminan realmente con dos roles (I3): `StudentOnboarding.java:120` otorga ALUMNO con `grantStudentRoleIfMissing`, pero no revisé quién lo invoca para una persona que ya es staff.
- No evalué `GET /me/course-enrollment-preview` (sin llamador): no sé si es un preview de admisión que debería usar el wizard.
- Fuera de alcance: offline/PWA, rendimiento, seguridad (ver las notas `Análisis - Seguridad de endpoints, roles y errores (8-nov)` y `Análisis - Performance, índices y requests por pantalla (8-nov)`).
- Mi cruce automático de endpoints contra llamadas del front es una heurística (rutas armadas con plantillas como `/${kind}-sections/...` pueden ocultar usos); los casos citados arriba los confirmé uno por uno con búsquedas dirigidas, pero la lista de I9 puede tener falsos positivos menores.

## 5. Relación con la deuda técnica ya registrada

- Siguen abiertos en develop: #24 (bandeja de solicitudes, B1).
- Resueltos o desactualizados respecto del registro: #23 (carga de notas del docente) ya tiene pantalla (`TeacherGradeGrid`, tab Notas); #35 lista como inexistentes notas de crédito y otras pantallas que hoy sí están. Conviene revisar #35 y marcar lo vigente.
- Nuevos respecto del registro: B2, I1 (parte de certificados), I2, I3, I4, I5, I6, I7, I8.
