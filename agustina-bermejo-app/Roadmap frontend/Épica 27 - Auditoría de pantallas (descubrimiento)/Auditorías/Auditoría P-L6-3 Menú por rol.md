# Auditoría P-L6-3 - Menú por rol (T-01)

Fecha 5-nov. Fuente: `origin/develop` (fetch hecho), solo lectura. Base: `frontend/src/routes/roleConfig.js`, `routes/AppRouter.jsx`, `routes/featureRoutes.jsx` + `features/*/routes.jsx`, `layouts/*Layout.jsx`, `components/Sidebar.jsx`, `backend/src/test/resources/security/authorization-matrix.csv` (AM).
Nota: la spec dice `RUTAS_POR_ROL`; hoy ese símbolo no existe (solo un comentario en `AlumnoLayout.jsx:13`). Lo reemplazan `ROLE_ROUTES`/`roleRoutesFor` (`featureRoutes.jsx:31-35`).

## 1. Cómo funciona hoy
- El menú es una lista hardcodeada por layout (`ITEMS`), el Sidebar y el MobileMenu la renderizan tal cual (`Sidebar.jsx:32-77`). No hay gating por módulo ni por permiso: `/me/modules` y `/public/modules` existen en AM pero el front no los consume (grep: solo "modules" de aulas).
- Las rutas salen de dos fuentes desacopladas: `ROLE_CONFIG.pages` (roleConfig.js) + `routes.jsx` por feature. Todo `page` sin ruta real cae en `Placeholder` (`AppRouter.jsx:19-27`, `Placeholder.jsx:14`: "Esta pantalla todavía no está implementada").
- Un solo rol efectivo: `usuario.roles[0]` (`AppRouter.jsx:14,78`).

## 2. Matriz de menú (ítems actuales)
| Rol | Ítems (layout) |
|---|---|
| Alumno | Inicio, Mis cursos, Mis carreras, Pagos, Catálogo, Opciones (`AlumnoLayout.jsx:9-20`) |
| Docente | Inicio, Mis comisiones, Tomar asistencia (`DocenteLayout.jsx:4-8`) |
| Preceptor | Inicio, Alumnos, Oferta académica, Mesas de examen, Solicitudes de asistencia, Períodos (`PreceptorLayout.jsx:4-11`) |
| Administrativo | 14 ítems: Inicio, Alumnos, Personal, Facturación, Descuentos, Recordatorios de pago, Emisión mensual, Aprobaciones, Financiero, Constancias, Solicitudes de asistencia, Banco de materias, Períodos, Feriados (`AdministrativoLayout.jsx:4-19`) |
| Director | 12 ítems: Inicio, Alumnos, Personal, Aprobaciones, Banco de materias, Esquemas de evaluación, Facturación, Descuentos, Recordatorios de pago, Emisión mensual, Financiero, Períodos (`DirectorLayout.jsx:4-17`) |
| Plataforma | Primer Director (`PlatformLayout.jsx:4`) |

## 3. Hallazgos
Severidad: A alta, M media, B baja.

| ID | Sev | Hallazgo y evidencia | Cambio propuesto | Mockup |
|---|---|---|---|---|
| T01-01 | A | "Inicio" es Placeholder para Docente, Preceptor, Administrativo y Director: `workspace/routes.jsx:11` solo define `inicio` de alumno; `roleConfig.js:15,19,23,27` lo listan y `AppRouter.jsx:65,78` redirigen ahí tras login y en `/`. Cuatro de cinco roles aterrizan en "Esta pantalla todavía no está implementada". | Dashboards de Inicio por rol (resumen/pendientes). Interino: redirigir `index` y `/` a la primera pantalla real de cada rol (Mis comisiones, Alumnos, Alumnos, Aprobaciones). | Sí (4 inicios) |
| T01-02 | A | Sin matriz módulo-menú: ítems de Facturación/Descuentos/Recordatorios/Emisión/Financiero (admin `AdministrativoLayout.jsx:8-13`, director `DirectorLayout.jsx:11-15`) se muestran siempre, aunque la facturación está fuera del MVP y el módulo se prende solo por PLATFORM_ADMIN (memoria Épica 19). `/me/modules` (AM) no se consume. | Agregar `module` a cada ítem y filtrar con `/me/modules` en un hook `useRoleNav(role)`; ítems de feriados, mesas, padrón, publicar notas y avisos también con su flag. | Sí (menú con módulos apagados) |
| T01-03 | M | Menú y rutas duplicados y sin fuente única: `ROLE_CONFIG.pages` vs `ITEMS` vs `routes.jsx`. Hay desfases: `periodos` está en pages solo de Preceptor (`roleConfig.js:19`) aunque Administrativo y Director lo tienen en layout y ruta (`academic-structure/routes.jsx:42-44`); `corridas-de-facturacion` está en pages de admin/director (`roleConfig.js:23,27`) sin ítem de menú (solo botón en `AdministrativoFacturacion.jsx:672`); `esquemas-evaluacion`, `feriados` solo en un rol. | Unificar en un único manifiesto por rol `{path,label,icon,module,roles}` del que se derivan Layout, `pages` y rutas; test que falle si una ruta de rol no tiene ítem o `Placeholder`. | No |
| T01-04 | M | Ítems sin pantalla (Placeholder): `Opciones` alumno (`roleConfig.js:11`, `AlumnoLayout.jsx:19`) y `Constancias` administrativo (`roleConfig.js:23`; es AD-03/P-L6-7). Se ven como funcionales. | Ocultar hasta que existan (flag) o marcar "Próximamente" con badge en el item, no entrar a una pantalla vacía. Decidir qué hace AL-04 Opciones. | Sí (estado "próximamente") |
| T01-05 | M | Estado vacío Placeholder muestra `titulo={page}` crudo, o sea el slug ("mis-comisiones", "solicitudes-de-asistencia") y texto técnico de roadmap al usuario final (`AppRouter.jsx:26`, `Placeholder.jsx:14`). | Mapear slug a label del menú y copy orientado a usuario ("Disponible próximamente"). | No |
| T01-06 | A | Brecha front vs AM, Administrativo y graduación: `POST /graduation-requests/{id}/verify-debt` solo ALLOW ADMINISTRATIVO y `GET /graduation-requests` ALLOW admin+director (AM), pero las rutas de egresos son solo director (`graduation/routes.jsx:9-10`) y no hay ítem/ruta para administrativo. El flujo de egreso queda sin su primer paso en la UI. | Ruta y ítem (o pestaña en Aprobaciones) para administrativo: verificar deuda. | Sí |
| T01-07 | M | Mesas de examen: AM da GET `/exam-boards` a DOCENTE, PRECEPTOR, ADMIN y DIRECTOR y write a PRECEPTOR+ADMIN, pero solo Preceptor tiene ítem (`PreceptorLayout.jsx:8`, `evaluation/routes.jsx:11`). Administrativo puede crear/cerrar/reprogramar mesas sin pantalla; Director y Docente (tribunal) no tienen lectura. | Ruta `mesas-de-examen` para administrativo (misma pantalla), lectura para director y docente (tribunal/inscriptos). Alumno ya las ve como pestaña en Mis carreras (comentario `AlumnoLayout.jsx:4-8`). | Sí (por rol) |
| T01-08 | M | Docente solo 3 ítems; Notas (`GET /course-sections/{id}/grade-grid`, `POST grade-items`, AM) y Avisos (`announcements/routes.jsx:10-12`) viven dentro de Mis comisiones, sin acceso directo; "Tomar asistencia" es un ítem de primer nivel pero Notas no. Publicar notas y avisos no son descubribles desde el menú. | Mantener anidado pero agregar acceso rápido en Inicio docente; evaluar renombrar "Tomar asistencia" a "Asistencia" (histórico + toma). | Sí |
| T01-09 | M | Padrón/alumnos: Director tiene "Alumnos" (`DirectorLayout.jsx:6`, `enrollment/routes.jsx:28`), pero `alumnos/nuevo` redirige a `/no-autorizado` (`identity/routes.jsx:28`, coherente con AM `POST /students` deny director) y la pantalla muestra el botón? No verificado en UI. Docente no tiene padrón (AM `/students` deny docente: coherente). | Verificar que "Nuevo alumno" no se muestre al director (control UI, no solo ruta). | No |
| T01-10 | M | Feriados: AM `GET /holidays` ALLOW para todos los roles autenticados; solo Administrativo tiene ítem y pantalla (`academic-structure/routes.jsx:34`, `AdministrativoLayout.jsx:18`). Preceptor/Director/Docente/Alumno no ven feriados aunque los afectan (calendario, asistencia). | Ubicar Feriados como pestaña de Períodos/Calendario (vista lectura para el resto) en vez de ítem suelto; lectura en calendario de Oferta académica. | Sí |
| T01-11 | B | Etiquetas confusas: "Banco de materias" apunta a `gestion-academica` (`AdministrativoLayout.jsx:16`, `DirectorLayout.jsx:9`), pero la ruta también abre carreras y cursos (`academic-structure/routes.jsx:28-33`); "Aprobaciones" agrupa tipos distintos (excepciones, config de evaluación, egresos, facturación: `director aprobaciones/*`) y en Admin significa solo facturación (`billing/routes.jsx:53`). "Períodos" vs "Financiero/años lectivos" vs "Oferta académica" para el mismo concepto de calendario. | Renombrar a "Oferta y catálogo" o "Gestión académica"; Aprobaciones con contador (badge) y mismo nombre con alcance distinto por rol aclarado en el título. | Sí (copy) |
| T01-12 | B | Orden/agrupación: 14 ítems planos en Administrativo (scroll en sidebar: `Sidebar.jsx:65`), sin secciones; Facturación-Descuentos-Recordatorios-Emisión-Financiero están dispersos (Administrativo los alterna con Aprobaciones/Constancias). Alumno: "Catálogo" (ruta compartida `/catalogo`, cambia de Layout según rol: `AppRouter.jsx:12-16`) entre Pagos y Opciones. | Agrupar por secciones colapsables: Personas, Académico, Facturación, Configuración; Facturación como un solo ítem con subnavegación (Descuentos, Recordatorios, Emisión, Corridas). | Sí |
| T01-13 | M | Multi-rol no soportado: Layout y redirect usan `roles[0]` (`AppRouter.jsx:14,78`); un docente que también es preceptor no accede a su otro menú. Sin selector de rol. | Decidir si se soporta; si sí, selector de rol en TopHeader. Abrir pregunta de producto. | Sí si se decide |
| T01-14 | B | Plataforma: un solo ítem "Primer Director" (`PlatformLayout.jsx:4`) y `inicio` es redirect (`platform/routes.jsx:9`). Falta "Módulos por instituto" (PL-01, `GET /platform/features/{code}/preview` en AM). Etiqueta "Primer Director" mal capitalizada vs el resto. | Agregar Módulos (PL-01) e Instituciones; "Primer director". | Sí (hay mockup aprobado de Módulos) |
| T01-15 | B | Sin test que ate menú y rutas: `routeTable.test.jsx` y snapshot solo cubren rutas; `AdministrativoLayout.test.jsx`/`DirectorLayout.test.jsx` cubren esos dos layouts. No hay test front vs AM. | Test de consistencia menú-rutas-roles y un script que cruce `roles` de `routes.jsx` con columnas de AM por path de API. | No |
| T01-16 | B | Rutas con permiso de AM más amplio que la UI de ruta: p.ej. `GET /terms` ALLOW todos los roles pero `periodos` solo preceptor/admin/director (`academic-structure/routes.jsx:42`), coherente porque es administración; sin hallazgo, queda como verificado. | - | No |

## 4. Vista previa del menú con módulos nuevos
Propuesta (derivable del manifiesto de T01-03/T01-02), entre paréntesis flag de módulo:
- Alumno: Inicio, Mis cursos, Mis carreras (incluye notas, asistencia y mesas), Pagos (billing), Catálogo, Opciones.
- Docente: Inicio, Mis comisiones (notas y avisos), Asistencia, Mesas (tribunal, lectura).
- Preceptor: Inicio, Alumnos (padrón), Oferta académica, Calendario (períodos + feriados), Mesas de examen, Solicitudes de asistencia.
- Administrativo: Inicio, Alumnos, Personal, Académico (Banco/Oferta, Calendario con Feriados, Mesas), Facturación (billing: Descuentos, Recordatorios, Emisión, Financiero), Aprobaciones (billing + verificación de egreso), Constancias (certificados).
- Director: Inicio, Alumnos, Personal, Aprobaciones (excepciones, evaluación, egresos, facturación), Académico (Banco, Esquemas, Períodos), Facturación/Financiero (billing).
- Plataforma: Módulos, Primer director.

## 5. Decisiones que necesito del usuario
1. Interino para T01-01: ¿redirigir a la primera pantalla real hasta tener los dashboards de Inicio?
2. ¿Ocultar o rotular "Próximamente" los ítems sin pantalla (Opciones, Constancias)?
3. ¿Se soporta multi-rol (T01-13)?
4. ¿Feriados como pestaña de Períodos (T01-10)?
5. ¿Administrativo accede a Mesas y a verificación de egreso (T01-06/07), alineando con AM?

## 6. Límites de esta auditoría
No se corrió la UI ni los tests (solo lectura de código). T01-09 queda sin verificar. No se leyeron los mockups de Plataforma; sí se leyó solo código en `origin/develop`.
