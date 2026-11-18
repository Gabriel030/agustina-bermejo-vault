---
proyecto: agustina-bermejo-app
tipo: épica (descubrimiento, solo lectura)
estado: en cola con avance parcial (78 %, relevado el 14-nov-2026; ver Tablero de control)
fecha: 2026-11-04
---

# Épica 27 - Auditoría de pantallas (descubrimiento)

**Estado: borrador, sin aprobar.** Origen: el 4-nov se auditaron 5 pantallas con dos ángulos (10 notas) y salieron decenas de mejoras con backend ya listo que el front no usa. Gabriel decidió repetir el análisis en el resto de las pantallas y, después, implementar los hallazgos.

Épicas hermanas: [[Épica 26 - Revisión visual y sistema de diseño]] (sistema visual, dirección B elegida) · [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]] (consume los hallazgos de esta). Insumos: [[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]] (25.D, features para una academia) y [[Plan de implementación - Modalidad de cursada]] (Épica 4).

## 1. Objetivo
Producir, **sin tocar código**, una nota de hallazgos por pantalla (o grupo mínimo de pantallas) que responda dos preguntas: qué backend existe y la pantalla no aprovecha, y qué debería ofrecer la pantalla según el producto y qué le falta al backend. Cada hallazgo alimenta el backlog de la Épica 28; esta épica no implementa nada.

## 2. Plantilla de auditoría de una pantalla
Una nota por pantalla en `Épica 26 .../Auditoría de funcionalidades/` (carpeta ya existente, se mantiene para no mover las 10 notas) con el nombre `<Pantalla> - A backend.md` y `<Pantalla> - B producto.md`. Base siempre `origin/develop`; las rutas de código van relativas y con `archivo:línea`.

**Ángulo A - backend hacia la pantalla.** Se parte de los controllers/DTOs/`contracts/openapi.json` del módulo asociado y se lista lo que la pantalla no usa: endpoints, filtros, campos de respuesta, códigos de error, headers (`Retry-After`), reglas de negocio que el usuario no ve. Se ordena por valor.

**Ángulo B - producto hacia backend.** Se parte de la pregunta del rol ("¿qué necesito resolver en esta pantalla?"), se contrasta con 25.D y con referencias de mercado, y por cada mejora se verifica si el backend la soporta (Listo / Parcial / Falta).

**Formato de ítem** (tabla, un ítem por fila):

| Campo | Contenido |
|---|---|
| # | Correlativo dentro de la nota |
| Qué | Mejora en una frase, desde el punto de vista del usuario |
| Archivo:línea | Dónde vive hoy la pieza (front y backend), con línea |
| Valor | Muy alto / Alto / Medio / Bajo, con la razón en media línea |
| Backend | Listo / Falta (qué endpoint o campo) / Parcial |
| Esfuerzo | S (menos de medio paquete), M (un paquete de hasta 100k tokens), L (más de uno) |
| Riesgo | Seguridad, datos, regresión, módulo pausado |
| Dependencias | Otros ítems, épicas, decisiones de Gabriel |

Cada nota cierra con: Top 3 por valor, huecos de backend (lo que no existe), y "No verificado" (qué no se corrió: UI, tests).

**Criterios de cierre de una pantalla**
1. Existen las dos notas (A y B) con el formato anterior y cada ítem tiene archivo:línea verificado por lectura.
2. Los ítems fueron fusionados y deduplicados en la tabla de la [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]] (con ID nuevo o reutilizando uno existente).
3. La fila de la pantalla en el inventario pasó de "pendiente" a "hecha" con el enlace a las notas.
4. Se anotaron las decisiones de producto que necesitan a Gabriel.

**Cierre de la épica:** todas las filas del inventario en "hecha" o explícitamente descartadas por Gabriel.

## 3. Reglas de ejecución
- Solo lectura: no se edita código, no se abren PRs, no se corre la UI salvo que el ítem lo requiera y se aclare en "No verificado".
- Resúmenes de retorno del agente de máximo 6 líneas; el detalle va en la nota, no en el chat.
- Una nota por pantalla (no un informe de lote). Los lotes son solo una forma de repartir trabajo.
- Un agente por lote, tope duro 90k tokens por pantalla (≈ 45k por ángulo) y 8 pantallas por lote; no releer specs ya resumidas en esta épica.
- Al terminar una pantalla, actualizar la fila del inventario y deduplicar contra el backlog de la Épica 28.
- Se omite una pantalla si su comportamiento ya está cubierto por otra auditada (por ejemplo una pantalla de detalle que comparte hooks con su lista): se marca "cubierta por X".

## 4. Inventario de pantallas por rol
Fuente: `frontend/src/routes/roleConfig.js` (`ROLE_CONFIG`), `featureRoutes.js`, y los `routes.jsx` de cada feature, leídos en el worktree del 4-nov. "Placeholder" significa que la ruta está en `roleConfig.js` pero no tiene página registrada, y `renderRoleRoutes` (`frontend/src/routes/AppRouter.jsx:19-27`) la cubre con `Placeholder`. Estado: **hecha** (ya auditada con ambos ángulos), **pendiente**.

**Observación (corregida el 4-nov-2026 tras el lote L1):** Mis cursos NO es placeholder en develop (existe `AlumnoMisCursos.jsx`); Opciones (`/alumno/opciones`) SÍ sigue siendo Placeholder y el Índice la marcaba implementada por error (ya corregido). Quedan sin verificar contra develop las pantallas de plataforma, y y la nota "Dashboard - A" cita `features/platform/routes.jsx`, que no existe en este worktree. El worktree puede estar atrasado respecto de `origin/develop`; verificar contra `origin/develop` antes de auditar esas filas.

### 4.1 Públicas y compartidas (autenticadas, cualquier rol)
| ID | Pantalla | Ruta | Archivo | Módulo backend | Estado |
|---|---|---|---|---|---|
| P-01 | Login y accesos (Login, Registrarse, Olvidé mi contraseña, Verificación de email) | `/login`, `/registrarse`, `/olvide-mi-contrasena`, `/verificar-email` | `features/identity/pages/Login.jsx` (y 3 hermanas) | identity (`AuthController`, `VerifyEmailController`) | **hecha** |
| P-02 | No autorizado | `/no-autorizado` | `pages/NoAutorizado.jsx` | - | pendiente (L6) |
| P-03 | Mi perfil | `/perfil` | `features/identity/pages/MiPerfil.jsx` | identity (`PersonController`, sesiones) | **auditada (4-nov-2026)** · [[P-03 Mi perfil - A backend]] · [[P-03 Mi perfil - B producto]] |
| P-04 | Catálogo de carreras y cursos | `/catalogo` | `features/enrollment/pages/Catalogo.jsx` | enrollment, academic-structure | **auditada (4-nov-2026)** · [[P-04 Catálogo de carreras y cursos - A backend]] · [[P-04 Catálogo de carreras y cursos - B producto]] |
| P-05 | Detalle de carrera / curso (catálogo) | `/catalogo/carreras/:id`, `/catalogo/cursos/:id` | `DetalleCarrera.jsx`, `DetalleCurso.jsx` | enrollment | **auditada (5-nov-2026)** · [[Auditoría P-L6-6 Detalle de carrera y curso del catálogo]] (P-L6-6) |
| P-06 | Inscripción a carrera / curso | `/catalogo/.../inscribirme` | `InscripcionCarrera.jsx`, `InscripcionCurso.jsx` | enrollment | **auditada (4-nov-2026)** · [[P-06 Inscripción a carrera y curso - A backend]] · [[P-06 Inscripción a carrera y curso - B producto]] |
| P-07 | Detalle de solicitud | `/mis-solicitudes/:id` | `DetalleSolicitud.jsx` | enrollment | pendiente (L6) |

### 4.2 Inicio por rol
| ID | Pantalla | Ruta | Archivo | Módulo backend | Estado |
|---|---|---|---|---|---|
| I-A | Inicio alumno | `/alumno/inicio` | `features/workspace/pages/AlumnoInicio.jsx` | workspace, billing, enrollment, notifications | **hecha** (nota Dashboard A y B) |
| I-D | Inicio director | `/director/inicio` | Placeholder | enrollment, graduation, billing | **hecha** (Dashboard A y B) |
| I-AD | Inicio administrativo | `/administrativo/inicio` | Placeholder | attendance, billing, enrollment | **hecha** (Dashboard A y B) |
| I-PR | Inicio preceptor | `/preceptor/inicio` | Placeholder | attendance, evaluation, academic-structure | **hecha** (Dashboard A y B) |
| I-DO | Inicio docente | `/docente/inicio` | Placeholder | attendance, evaluation, workspace | **hecha** (Dashboard A y B) |

### 4.3 Alumno
| ID | Pantalla | Ruta | Archivo | Módulo backend | Estado |
|---|---|---|---|---|---|
| AL-01 | Mis cursos | `/alumno/mis-cursos` | `features/enrollment/pages/AlumnoMisCursos.jsx` (ruta en `features/enrollment/routes.jsx:28`; NO es placeholder en develop) | enrollment, attendance, evaluation | **auditada (4-nov-2026)** · [[AL-01 Mis cursos - A backend]] · [[AL-01 Mis cursos - B producto]] |
| AL-02 | Mis carreras | `/alumno/mis-carreras` | `features/workspace/pages/AlumnoMisCarreras.jsx` | enrollment (progreso curricular) | **auditada (4-nov-2026)** · [[AL-02 Mis carreras - A backend]] · [[AL-02 Mis carreras - B producto]] |
| AL-03 | Detalle de materia | `/alumno/mis-carreras/materias/:id` | `AlumnoMateriaDetalle.jsx` | attendance, evaluation, enrollment | **auditada (4-nov-2026)** · [[AL-03 Detalle de materia - A backend]] · [[AL-03 Detalle de materia - B producto]] |
| AL-04 | Opciones | `/alumno/opciones` | Placeholder también en develop (verificado: la ruta no tiene página registrada) | identity (preferencias, sesiones) | **auditada (4-nov-2026)** · [[AL-04 Opciones - A backend]] · [[AL-04 Opciones - B producto]] |
| AL-05 | Pagos (cuenta corriente) | `/alumno/pagos` | `pages/AlumnoPagos.jsx` | billing | **auditada (4-nov-2026)** · [[AL-05 Pagos (cuenta corriente) - A backend]] · [[AL-05 Pagos (cuenta corriente) - B producto]] |
| AL-06 | Estado de pago y notas de crédito | `/alumno/pagos/estado`, `/pagos/notas-de-credito` | `AlumnoPagoEstado.jsx`, `MyCreditNotesPage.jsx` | billing | pendiente (L9) |
| AL-07 | Detalle de pago de curso / carrera | `/alumno/pagos/curso/:id`, `/pagos/carrera/:id` | `AlumnoPagoDetalle.jsx` | billing | pendiente (L9) |
| AL-08 | Flujo de pago (selección, transferencia, online) | `/alumno/pagos/:invoiceId/{seleccion,transferencia,online}` | `AlumnoPagarSeleccion.jsx`, `AlumnoPagarTransferencia.jsx`, `AlumnoPagarOnline.jsx` | billing | pendiente (L9) |

### 4.4 Docente
| ID | Pantalla | Ruta | Archivo | Módulo backend | Estado |
|---|---|---|---|---|---|
| DO-01 | Mis comisiones | `/docente/mis-comisiones` | `workspace/pages/DocenteMisComisiones.jsx` | academic-structure (`/me/teaching-sections`) | **auditada (4-nov-2026)** · [[DO-01 Mis comisiones - A backend]] · [[DO-01 Mis comisiones - B producto]] |
| DO-02 | Detalle de comisión (avisos, alumnos) | `/docente/mis-comisiones/:sectionId` | `announcements/pages/DocenteComisionDetalle.jsx` | announcements, attendance | **auditada (4-nov-2026)** · [[DO-02 Detalle de comisión - A backend]] · [[DO-02 Detalle de comisión - B producto]] |
| DO-03 | Tomar asistencia | `/docente/tomar-asistencia` | `attendance/pages/DocenteTomarAsistencia.jsx` | attendance | **auditada (4-nov-2026)** · [[DO-03 Tomar asistencia - A backend]] · [[DO-03 Tomar asistencia - B producto]] |
| DO-04 | Nuevo aviso (wizard) | `.../avisos/nuevo` | `announcements/pages/AvisoWizard.jsx` | announcements | **auditada (4-nov-2026)** · [[DO-04 Nuevo aviso (wizard) - A backend]] · [[DO-04 Nuevo aviso (wizard) - B producto]] |
| DO-05 | Editar aviso | `.../avisos/:avisoId/editar` | `AvisoEditar.jsx` | announcements | **auditada (4-nov-2026)** · [[DO-05 Editar aviso - A backend]] · [[DO-05 Editar aviso - B producto]] |

### 4.5 Preceptor
| ID | Pantalla | Ruta | Archivo | Módulo backend | Estado |
|---|---|---|---|---|---|
| PR-01 | Padrón de alumnos (compartida con administrativo y director) | `/{rol}/alumnos` | `identity/pages/PadronAlumnos.jsx` | identity | auditada (L3, 4-nov-2026; ver Épica 28 §3.10) |
| PR-02 | Legajo del alumno (compartida) | `/{rol}/alumnos/:id` | `LegajoAlumno.jsx` | identity, enrollment, billing | auditada (L3, 4-nov-2026; ver Épica 28 §3.10) |
| PR-03 | Nuevo alumno (preceptor, administrativo) | `/{rol}/alumnos/nuevo` | `NuevoAlumno.jsx` | identity | auditada (L3, 4-nov-2026; ver Épica 28 §3.10) |
| PR-04 | Oferta académica (bandeja) | `/preceptor/oferta-academica` | `academic-structure/pages/PreceptorOfertaAcademica.jsx` | academic-structure | auditada (L3, 4-nov-2026; ver Épica 28 §3.10) |
| PR-05 | Detalle de carrera / curso (preceptor) | `.../carreras/:programaId`, `.../cursos/:cursoId` | `PreceptorDetalleCarrera.jsx`, `PreceptorDetalleCurso.jsx` | academic-structure | auditada (L3, 4-nov-2026; ver Épica 28 §3.10) |
| PR-06 | Calendario de oferta | `.../oferta-academica/calendario` | `PreceptorCalendario.jsx` | academic-structure (aulas, feriados) | auditada (L3, 4-nov-2026; ver Épica 28 §3.10) |
| PR-07 | **Nuevo ciclo (formulario por pasos)** | `.../oferta-academica/nuevo-ciclo` | `PreceptorNuevoCiclo.jsx` | academic-structure | **hecha** |
| PR-08 | Períodos | `/preceptor/periodos` | Placeholder | academic-structure (terms) | auditada (L3, 4-nov-2026; ver Épica 28 §3.10) |
| PR-09 | Mesas de examen | `/preceptor/mesas-de-examen` | `evaluation/pages/PreceptorMesaExamen.jsx` | evaluation | **auditada (4-nov-2026)** · [[PR-09 Mesas de examen - A backend]] · [[PR-09 Mesas de examen - B producto]] |
| PR-10 | Solicitudes de asistencia (preceptor, administrativo) | `/{rol}/solicitudes-de-asistencia` | `attendance/pages/SolicitudesAsistencia.jsx` (compartida por preceptor y administrativo; el archivo `AdministrativoSolicitudesAsistencia.jsx` del inventario original no existe, corregido 4-nov-2026) | attendance | **auditada (4-nov-2026)** · [[PR-10 Solicitudes de asistencia - A backend]] · [[PR-10 Solicitudes de asistencia - B producto]] |

### 4.6 Administrativo
| ID | Pantalla | Ruta | Archivo | Módulo backend | Estado |
|---|---|---|---|---|---|
| AD-01 | **Gestión de personal** (compartida con director) | `/{rol}/personal` | `identity/pages/GestionPersonal.jsx` | identity (`StaffController`) | **hecha** |
| AD-02 | **Legajo del personal** (compartida con director) | `/{rol}/personal/:id` | `identity/pages/LegajoPersonal.jsx` | identity | **hecha** |
| AD-03 | Constancias | `/administrativo/constancias` | Placeholder | identity/enrollment (Épicas 21 y 23) | **auditada (5-nov-2026)** · [[Auditoría P-L6-7 Constancias]] (P-L6-7) |
| AD-04 | Gestión académica: materias (lista) | `/administrativo/gestion-academica` | `academic-structure/pages/AdministrativoSubjects.jsx` | academic-structure | **auditada (5-nov-2026)** · [[Auditoría P-L5-1]] |
| AD-05 | Materia: wizard de alta/edición | `.../gestion-academica/nueva`, `/:id` | `AdministrativoSubjectWizard.jsx` | academic-structure | **auditada (5-nov-2026)** · [[Auditoría P-L5-1]] |
| AD-06 | Carrera: wizard de alta | `.../carreras/nueva` | `CarreraWizard.jsx` | academic-structure | **auditada (5-nov-2026)** · [[Auditoría P-L5-2]] |
| AD-07 | Carrera: detalle y edición de datos | `.../carreras/:id`, `/:id/editar` | `CarreraDetalle.jsx`, `CarreraEditarDatos.jsx` | academic-structure | **auditada (5-nov-2026)** · [[Auditoría P-L5-2]] |
| AD-08 | Curso: wizard de alta | `.../cursos/nueva` | `CursoWizard.jsx` | academic-structure | **auditada (5-nov-2026)** · [[Auditoría P-L5-3]] |
| AD-09 | Curso: detalle y edición de datos | `.../cursos/:id`, `/:id/editar` | `CursoDetalle.jsx`, `CursoEditarDatos.jsx` | academic-structure | **auditada (5-nov-2026)** · [[Auditoría P-L5-3]] |
| AD-10 | Facturación (listado y gestión de cuotas) | `/{rol}/facturacion` | `pages/AdministrativoFacturacion.jsx` | billing | **auditada (5-nov-2026, facturación pausada)** · [[Auditoría P4a L7]] |
| AD-11 | Cargar comprobante | `.../facturacion/alumnos/:studentId/cargar-comprobante` | `AdministrativoCargarComprobante.jsx` | billing | **auditada (5-nov-2026, facturación pausada)** · [[Auditoría P4a L7]] |
| AD-12 | Nota de crédito | `.../facturacion/cuotas/:invoiceId/nota-de-credito` | `credit-notes/CreateCreditNotePage.jsx` | billing | **auditada (5-nov-2026, facturación pausada)** · [[Auditoría P4b L7]] |
| AD-13 | Reembolso nuevo | `.../alumnos/:id/reembolsos/nuevo` | `refunds/RequestRefundPage.jsx` | billing | **auditada (5-nov-2026, facturación pausada)** · [[Auditoría P4b L7]] |
| AD-14 | Bandeja de autorizaciones (administrativo `/aprobaciones`, director `/aprobaciones/facturacion`) y detalle | `.../aprobaciones/...` | `authorization/AuthorizationInboxPage.jsx`, `AuthorizationRequestDetailPage.jsx` | billing/authorization | pendiente (L7) |
| AD-15 | Dashboard financiero | `/{rol}/financiero` | `billing/dashboard/FinancialDashboardPage.jsx` | billing | pendiente (L7) |
| AD-16 | Emisión mensual | `/{rol}/emision-mensual` | `billing/monthly-run/MonthlyRunPage.jsx` | billing | pendiente (L7) |
| AD-17 | Descuentos (lista) | `/{rol}/descuentos` | `billing/discounts/DiscountsPage.jsx` | billing | pendiente (L8) |
| AD-18 | Descuento / promoción: formulario | `.../descuentos/nuevo`, `/promociones/nueva` | `DiscountDefinitionFormPage.jsx` | billing | pendiente (L8) |
| AD-19 | Descuento: detalle | `.../descuentos/:id` | `DiscountDefinitionDetailPage.jsx` | billing | pendiente (L8) |
| AD-20 | Otorgar descuento a alumno | `.../alumnos/:id/descuentos/nuevo` | `GrantDiscountPage.jsx` | billing | pendiente (L8) |
| AD-21 | Corridas de facturación | `/{rol}/corridas-de-facturacion` | `billing/runs/BillingRunsPage.jsx` | billing | pendiente (L8) |
| AD-22 | Recordatorios de pago (configuración) | `/{rol}/recordatorios-de-pago` | `reminders/ReminderSettingsPage.jsx` | billing, notification | pendiente (L8) |
| AD-23 | Mails simulados | `.../recordatorios-de-pago/mails-simulados` | `reminders/SimulatedMailsPage.jsx` | notification | pendiente (L8) |

### 4.7 Director (además de las compartidas con administrativo: AD-01, AD-02, PR-01 a PR-03, AD-10 a AD-23)
| ID | Pantalla | Ruta | Archivo | Módulo backend | Estado |
|---|---|---|---|---|---|
| DI-01 | Aprobaciones (hub) | `/director/aprobaciones` | `workspace/pages/DirectorAprobaciones.jsx` | enrollment, graduation, billing | **auditada (5-nov-2026)** · [[Auditoría P-L4-1]] |
| DI-02 | Aprobaciones de excepciones (lista y detalle) | `.../aprobaciones/excepciones`, `/:id` | `enrollment/pages/DirectorAprobacionesExcepciones.jsx`, `DirectorExcepcionDetalle.jsx` | enrollment | **auditada (5-nov-2026)** · [[Auditoría P-L4-2]] |
| DI-03 | Aprobaciones de egresos (lista y detalle) | `.../aprobaciones/egresos`, `/:id` | `graduation/pages/DirectorAprobacionesEgresos.jsx`, `DirectorEgresoDetalle.jsx` | graduation | **auditada (5-nov-2026)** · [[Auditoría P-L4-3]] |
| DI-04 | Aprobaciones de configuración de evaluación | `.../aprobaciones/configuracion-evaluacion` | `evaluation/pages/DirectorAprobacionesConfigEvaluacion.jsx` | evaluation | **auditada (5-nov-2026)** · [[Auditoría P-L4-4]] |
| DI-05 | Revisar configuración de evaluación | `.../revisar-configuracion/:sectionId` | `DirectorRevisarConfiguracion.jsx` | evaluation | **auditada (5-nov-2026)** · [[Auditoría P-L4-4]] |
| DI-06 | Esquemas de evaluación | `.../esquemas-evaluacion` | `DirectorEsquemasEvaluacion.jsx` | evaluation | pendiente (L4) |
| DI-07 | Gestión académica (revisión de materias) | `/director/gestion-academica` | `academic-structure/pages/DirectorSubjectReview.jsx` | academic-structure | pendiente (L4) |
| DI-08 | Años lectivos | `/director/financiero/anios-lectivos` | `DirectorAniosLectivos.jsx` | academic-structure/billing | pendiente (L4) |

### 4.8 Plataforma (PLATFORM_ADMIN)
| ID | Pantalla | Ruta | Archivo | Módulo backend | Estado |
|---|---|---|---|---|---|
| PL-01 | Módulos por instituto | `/platform/...` | no está en este worktree (mockup: `Plataforma · Módulos`) | platform (`ModulesController`), Épica 19 | pendiente (L6) |
| PL-02 | Primer director | `/platform/primer-director` | no está en este worktree | identity (`FirstDirectorStatusFinder`) | pendiente (L6) |

### 4.9 Transversales (no son rutas pero condicionan todas)
| ID | Pieza | Archivo | Estado |
|---|---|---|---|
| T-01 | Shell, menú y navegación por rol | `layouts/*Layout.jsx`, `RoleShell.jsx`, `roleConfig.js` | **auditada (5-nov-2026)** · [[Auditoría P-L6-3 Menú por rol]] (P-L6-3) |
| T-02 | Campana de notificaciones | `features/notifications` (sin rutas propias) | pendiente (L6) |

## 5. Lotes de auditoría (≤8 pantallas, ≈90k tokens por pantalla con los dos ángulos)
El orden prioriza las pantallas más usadas y las que cada rol ve primero; facturación va al final porque el módulo está pausado (fuera del MVP). Estimación = pantallas × 90k. Una pantalla de detalle que comparte hooks con su lista cuenta media (≈45k).

| Orden | Lote | Pantallas | Cant. | Tokens est. | Por qué en este orden |
|---|---|---|---|---|---|
| 1 | **L1 - Alumno núcleo (HECHO 4-nov-2026, 16 notas)** | AL-01, AL-02, AL-03, AL-04, AL-05, P-03, P-04, P-06 | 8 | ≈ 720k | El alumno es el usuario más numeroso y entra desde el celular; incluye registro, catálogo e inscripción (puerta de ingreso). |
| 2 | **L2 - Docente y seguimiento diario (HECHO 4-nov-2026, 14 notas; DO-05 figuraba "cubierta por DO-04" y se auditó completa)** | DO-01, DO-02, DO-03, DO-04, DO-05, PR-09, PR-10 | 7 | ≈ 590k (DO-04/05 a la mitad) | Operación diaria de docentes y preceptores; el docente solo tiene 5 pantallas. |
| 3 | **L3 - Preceptor: alumnos y oferta** | PR-01, PR-02, PR-03, PR-04, PR-05, PR-06, PR-08 | 7 | ≈ 560k | Padrón y legajo de alumno se comparten con administrativo y director; calendario y períodos completan la oferta. |
| 4 | **L4 - Director: aprobaciones y evaluación** | DI-01 a DI-08 | 8 | ≈ 600k (detalles a la mitad) | Es lo primero que el director necesita resolver; el inicio ya está auditado. |
| 5 | **L5 - Administrativo: gestión académica** | AD-04, AD-05, AD-06, AD-07, AD-08, AD-09 | 6 | ≈ 480k | Alta de materias, carreras y cursos; depende de la spec de Modalidad (fuerte superposición). |
| 6 | **L6 - Plataforma y transversales** | PL-01, PL-02, P-02, P-05, P-07, AD-03, T-01, T-02 | 8 | ≈ 560k | Constancias depende de Épicas 21 y 23; plataforma tiene mockup aprobado; el menú condiciona todo lo demás. |
| 7 | **L7 - Facturación staff 1** | AD-10 a AD-16 | 7 | ≈ 600k | Facturación pausada; se audita igual para tener el backlog listo al reactivarla. |
| 8 | **L8 - Facturación staff 2** | AD-17 a AD-23 | 7 | ≈ 560k | Descuentos, corridas y recordatorios. |
| 9 | **L9 - Facturación del alumno** | AL-06, AL-07, AL-08 | 3 | ≈ 270k | Flujo de pago del alumno; AL-05 ya entró en L1. |

Total estimado: 61 pantallas pendientes, unos 4,9M tokens en 9 lotes (cada lote lo corre un agente a la vez; máximo 2 en paralelo por carga de máquina). Las 5 pantallas ya auditadas costaron ≈ 450k.

## 6. Relación con las otras épicas
- **26:** la auditoría no depende del sistema visual; los hallazgos sí se ejecutan después (ver Épica 28, sección de relación con la 26).
- **25.D:** el ángulo B usa 25.D1 como lista de features de academia; todo ítem nuevo se cruza con 25.D2 para no duplicar.
- **Modalidad de cursada (Épica 4):** los lotes L3 y L5 deben marcar qué pantallas cambian cuando entre `teachingMode`, para no auditar dos veces la misma pantalla.

## 7. Decisiones para Gabriel
1. Aprobar el orden de lotes (o reordenar), y si facturación se audita ahora o se difiere hasta reactivar el módulo.
2. Confirmar si las pantallas compartidas entre roles (padrón, legajo, personal, facturación) se auditan una sola vez (propuesta) o una por rol.
3. ~~Confirmar el estado real de develop para Mis cursos y Opciones~~ Resuelto el 4-nov: Mis cursos existe, Opciones es Placeholder. Pendiente solo para las pantallas de plataforma.
4. Hallazgos del lote L1 volcados en la Épica 28 (sección 3.8); decisiones nuevas en su sección 6.

## Hallazgos abiertos consolidados (6-nov)
Consolidación de L5 (P-L5-1/2/3), L6 (P-L6-1/2/4/5/6/7), L7 (P4a, P4b) y T02. Estado verificado el 6-nov contra `origin/develop` (`gh pr list --state merged`, `git log` y lectura de las pantallas). Los paquetes marcados (propuesto) los sugiere esta consolidación; el resto salen de las notas fuente. Los IDs L5A/L5B/L5C y FS-* se agrupan por rango cuando comparten estado y paquete. "Sin verificar" = no se leyó el código actual para confirmarlo. Los hallazgos de P-L6-3 (menú), L4 y otros lotes no se incluyen acá.

Conteos (147 hallazgos): resuelto 41 · abierto 62 · bloqueado por mockup 9 · billing pausado 32 · sin verificar 3 · bloqueado por migración 0.

| ID | Pantalla | Sev. | Paquete propuesto | Estado |
|---|---|---|---|---|
| L6A-01 | PL-01 Módulos por instituto (no existe) | Alta | E19-08 (pantalla Módulos) | bloqueado por mockup (v7 con pendientes: countdown de preview) |
| L6A-02 | PL-01 / menú: el front ignora `/me/modules` | Alta | E19-07 (gating) | abierto |
| L6A-03 | PL-01 endpoints de lectura | Alta | E19-01 | resuelto en #567 |
| L6A-04 | PL-01 `If-Match` opcional | Media | E19-08 (back chico) | sin verificar (no se releyó `PlatformFeatureController` tras #567) |
| L6A-05 a 10 | PL-01 409 sin autor, estados vacío/error, preview 15 min, a11y, filtros de auditoría, switches directos | Media | E19-08 | abierto (dependen de la pantalla) |
| L6A-11 a 14 | PL-01 textos de enums, "Completa" deshabilitada, tests, 404 por rol | Baja | E19-08 | abierto |
| L6B-01, 02, 03, 05, 06, 07, 09 | PL-02 Primer director | Alta/Media/Baja | P-L6-2 F1+F2 | resuelto en #559 |
| L6B-04 | PL-02 éxito promete envío de email (copy ya en #559) | Media | P-L6-2-B1 (reenvío de código) | abierto (decisión de Gabriel; copy resuelto en #559) |
| L6B-08 | PL-02 fin de camino sin siguiente paso | Baja | absorbido por E19-08 / T-01 | abierto |
| T02-01, 03, 05, 07, 09, 10 | T-02 Campana | Alta/Media/Baja | 24/T02 | resuelto en #556 |
| T02-02 | Campana: lista y polling sin tope | Alta | Campana P2 (paginación + contador, back) (propuesto) | abierto |
| T02-04 | Campana: casi ninguna notificación navega a su origen | Media | Campana P2 (propuesto) | abierto |
| T02-06 | Campana: sin "marcar todas" ni preferencias | Media | Campana P2 (con PS-10, V-07) | abierto |
| T02-08 | Campana: polling cada 15 s | Baja | Campana P2 (propuesto, con medición) | abierto |
| L6E-01 a 04 | P-02 No autorizado | Alta/Media/Baja | P-L6-5-F1 | abierto (`NoAutorizado.jsx` sin `h1` en develop; L6E-03 requiere decisión) |
| L6E-05, 07 a 12 | P-07 Detalle de solicitud | Alta/Media/Baja | P-L6-5-F2/F3 | resuelto en #560 |
| L6E-06 | P-07 documentos del alumno vs. solicitud | Media | P-L6-5-B1 | resuelto en #570 |
| L6F-01, 03, 04 | P-05 Detalle de catálogo (plan ACTIVE, CTA por rol, no disponibles) | Alta/Media | P-L6-6-F2 | resuelto en #579 (+ #584 y #585 para inactivos/ocultos) |
| L6F-02, 05, 07 a 11 | P-05 Detalle de catálogo (errores por bloque, a11y, layout, formatos, tests) | Alta/Media/Baja | P-L6-6-F1 | resuelto en #573 |
| L6F-06 | P-05 cohortes y créditos totales | Media | P-L6-6-D1 | bloqueado por mockup (más decisión de Gabriel) |
| L6G-02, 10 | AD-03 Placeholder "Próximamente" y tests | Media/Baja | P-L6-7-F1 | resuelto en #574 |
| L6G-03 | AD-03 quién accede | Alta | P-L6-7-D1 | abierto (#581 dio acceso al Director; falta decidir la matriz completa) |
| L6G-01, 04, 06, 07, 08, 09, 11 | AD-03 Constancias para staff (bandeja, punto de entrada, razones, confirmación manual, estados, a11y, vocabulario) | Alta/Media/Baja | P-L6-7-D1 e I1 (23.F1) | bloqueado por mockup (D1; I1 también depende de P2/P3 de Épicas 21/23; L6G-07 depende del modo de facturación OFF/MIRROR) |
| L6G-05 | Constancia del alumno no distingue estados | Media | 23.F2 | abierto |
| L5A-01, 12 | AD-05 Wizard de materia (error 404, labels) | Alta/Media | - | resuelto en #550 |
| L5A-02, 03 | AD-04 Baja/reactivar materia, vista del Director | Alta | P-L5-1 (propuesto) | abierto |
| L5A-04 a 11 | AD-04/05 estados, validación, búsqueda sin tildes, paginación, retorno con pestaña, retirar sin confirmar | Media | P-L5-1 (propuesto) | abierto |
| L5A-13 a 16 | AD-04/05 mobile, paso "Dictado", componente duplicado, etiquetas de modalidad | Baja | P-L5-1 (propuesto; L5A-16 con Modalidad) | abierto |
| L5B-01, 02, 03 | AD-06/07 Carrera: 404/error en edición y detalle | Alta/Media | barrido de error de carga | resuelto en #554 (detalle de 404 vs. red sin verificar) |
| L5B-04 | AD-07 Desactivar carrera sin confirmación | Media | P-L5-2 (propuesto) | sin verificar (el archivo usa hooks de baja; no se leyó si hay diálogo) |
| L5B-05 a 16 (salvo L5B-04) | AD-06/07 stepper, errores del back, validación por campo, créditos vacíos, URL de pestañas, a11y, mobile, constantes, salida protegida, rol Director | Media/Baja | P-L5-2 (propuesto) | abierto (L5B-16 y L5B-09 ligados a D-L3-14) |
| L5C-01, 02 | AD-08/09 Curso: 404/error | Alta | barrido de error de carga | resuelto en #554 |
| L5C-06 | AD-09 Desactivar y retirar sin confirmación | Media | P-L5-3 (propuesto) | sin verificar |
| L5C-03 a 05, 07 a 16 | AD-08/09 período, stepper, errores, precio/modalidad vacíos, temario sin reordenar, ventana de inscripción, validación, a11y, mobile, unificación | Media/Baja | P-L5-3 (propuesto) | abierto (L5C-16 ligado a D-L3-14) |
| FS-P4a-01 a 12 | AD-10/11 Facturación y comprobantes (error de carga sin LoadErrorState, aprobar con un clic, cola, a11y) | Alta/Media/Baja | paquete de facturación al reactivar el módulo (prioridad FS-P4a-01, 02, 03) | billing pausado |
| FS-P4b-01 a 10 | AD-12 Nota de crédito | Alta/Media/Baja | idem | billing pausado |
| FS-P4b-11 a 20 | AD-13 Reembolso nuevo (mueve plata sin confirmación) | Alta/Media/Baja | idem | billing pausado |

Nota de método: L5B-03/L5B-01/02 y L5C-01/02 se marcaron resueltos por #554 porque `CarreraEditarDatos`, `CarreraDetalle`, `CursoEditarDatos` y `CursoDetalle` ya importan `LoadErrorState` en `origin/develop`; no se corrió la UI.
