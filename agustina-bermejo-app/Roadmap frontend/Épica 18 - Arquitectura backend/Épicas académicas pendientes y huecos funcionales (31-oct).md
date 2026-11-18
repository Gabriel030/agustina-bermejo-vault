---
proyecto: agustina-bermejo-app
tipo: análisis (solo lectura)
fecha: 2026-10-31
---

# Épicas académicas pendientes y huecos funcionales (31-oct)

Contexto: decisión de Gabriel (31-oct): antes de documentar hay que probar todo y resolver si faltan épicas de la parte académica. Complementa [[Mapa de capacidades por rol y flujos transversales (31-oct-2026)]] y [[Plan de documentación y manual de usuario (31-oct)]].

Método: notas del vault (Indice, Tablero, notas de épica) contrastadas con `origin/develop` (grep de `frontend/src`, controllers del backend, `roleConfig.js`, `featureRoutes`). **[M]** = medido en código; **[I]** = inferido (a confirmar). Los tamaños son estimaciones en tokens de plataforma, **todos [I]**.

## 1. Estado real por épica académica

| Épica | Qué dice la nota | Qué muestra el código | Veredicto |
|---|---|---|---|
| 1 Login | Indice: 4 fases ✅ | Pantallas `Login`, `Registrarse`, `ForgotPassword`, `VerificacionEmail` en `features/identity/routes.jsx` [M] | Hecha. La nota de la épica dice "diseñada, no implementada" en otras (desactualizada) |
| 2 Autoservicio del alumno | F1 y F2 ✅; F3 (progreso, backend) y F4 (mapa curricular) 📋 "sin spec" | `GET /me/program-enrollments/{id}/progress` existe en `MeEnrollmentController.java:125` y hay hooks `useStudentEnrollment.js:44`, `useProgramProgress.js:7` [M]. No encontré pantalla de "mapa curricular" (grep sin archivos de página) [I] | **Indice desactualizado**: backend de progreso hecho; falta la vista de mapa (F4). Pantallas `mis-cursos` y `opciones` siguen `Placeholder` [M, `roleConfig.js:10` sin ruta en `workspace/routes.jsx`] |
| 3 Paneles de staff | F1-F5 ✅ | Docente (`tomar-asistencia`, `mis-comisiones`), Preceptor (`mesas-de-examen`, `solicitudes-de-asistencia`), Admin (facturación), Director (aprobaciones) en `features/*/routes.jsx` [M]. `inicio` de docente, preceptor, administrativo y director son `Placeholder`; preceptor `periodos` también | Hecha salvo `inicio` x4 y `periodos` |
| 4 Oferta académica | F1-F4 ✅ | `PreceptorOfertaAcademica`, `PreceptorNuevoCiclo`, `PreceptorCalendario`, `DirectorAprobaciones` [M]. `POST/PUT /terms` existe (`TermController.java:63,70`) pero el front solo hace `GET /terms?status=ACTIVE` (`useTerminos.js:7`) [M] | Hecha, **menos la alta/edición de períodos lectivos** |
| 7 Autoservicio de alta | F1-F3 ✅ | `Catalogo`, `DetalleCarrera/Curso`, `InscripcionCarrera/Curso`, `DetalleSolicitud` [M] | Hecha. Lista de espera de cursos (backend `CourseEnrollmentWaitlistExpiryJob`, `EnrollmentStatus`) sin ninguna referencia en `frontend/src` [M] |
| 9 Gestión de personas | F1-F5 ✅ | `PadronAlumnos`, `LegajoAlumno`, `NuevoAlumno`, `GestionPersonal`, `LegajoPersonal`, `MiPerfil` [M] | Hecha. Sin API/rol para crear institución ni primer Director (solo `LocalSeedRunner` local) [M] |
| 10 Gestión académica | F0 ❌ (dashboard), F1-F7 ✅ | `gestion-academica` (materias, carreras, cursos, cohortes) en `academic-structure/routes.jsx` [M]. No hay ruta de dashboard KPI | Hecha salvo F0 |
| 11 Ausentismo docente | Sin spec | No hay backend (no lo busqué a fondo) [I] | Pendiente, diferible |
| 14 Equivalencias | 📋 sin spec (3 fases nombradas) | grep "equivalen" en `backend/src/main`: solo coincidencias de billing, ninguna académica [M] | **No existe nada**, ni backend ni front |
| 15 Analytics académico | 📋 sin spec | Sin endpoints ni páginas (grep "analytics" en front: 0) [M] | **No existe nada** |
| 16 Features diferidas | Backlog sin fecha | No existe (versionado de plan, micro-credenciales, CBE, workflow curricular) [I] | Diferido de verdad |
| 21 Certificados de egreso | Spec escrita (12 fases), preguntas 17/18 abiertas | `MeCertificateController` solo emite constancias al vuelo (`/regular`, `/approved-subjects`); 0 referencias en el front [M]. No hay certificado con QR ni verificación pública | No implementada |
| 5 Integraciones (Fase 1.6 Novedades del alumno) | 5.0-5.5 hechas; falta 5.6 | Docente publica avisos (`announcements/`), no encontré pantalla de alumno que los lea [I] | Falta 5.6 |
| Egreso (módulo `graduation`, sin épica propia) | Mapa: solicitar egreso del alumno | Staff/Director tienen bandeja (`aprobaciones/egresos`), el alumno **no puede solicitar** (`POST /me/program-enrollments/{id}/graduation-request`, 0 refs en front) [M] | Circuito cortado |

## 2. Huecos funcionales (medidos y vigentes en `origin/develop`)

Del Mapa de capacidades, verificado:

| # | Hueco | Vigente | Evidencia |
|---|---|---|---|
| H1 | Solicitud de egreso del alumno sin pantalla | Sí | `MeGraduationRequestController.java:31`; front 0 refs **Estado 31-oct:** backend #443 y front #450 mergeados (sin prueba visual contra backend real, ver Deuda §57). |
| H2 | Aprobar/rechazar justificación de inasistencia sin pantalla de staff (la del alumno **sí** existe: `useStudentAttendance.js:27`) | Sí | `AttendanceController.java:160,166`; front 0 refs a `approve-justification`; sin notificación **Estado 31-oct:** backend #445 y front #451 mergeados; el aviso al alumno va en #445 (sin prueba visual, ver Deuda §57). |
| H3 | Períodos lectivos: alta, edición, activar, inscripción abrir/cerrar sin pantalla (`periodos` Placeholder) | Sí | `TermController.java:63-114`; `roleConfig.js:18` **Estado 31-oct:** backend en PR #449 (TermType con INTENSIVE, un período activo por año y tipo); front pendiente. |
| H4 | Feriados solo por migración (`V36` 2026; 2027 sin cargar, ver Deuda técnica §47) | Sí | `HolidayController.java:19` solo GET |
| H5 | Mis cursos del alumno = Placeholder (hay `GET /me/course-enrollments`) | Sí | `roleConfig.js:10`; hook `useStudentEnrollment.js:34` ya existe **Estado 31-oct:** backend #448 mergeado; progressPercent en PR #452; front en PR #455 (sin prueba visual, ver Deuda §57). |
| H6 | Inicio de docente, preceptor, administrativo y director = Placeholder | Sí | `AppRouter.jsx:26` |
| H7 | Opciones del alumno = Placeholder | Sí | `roleConfig.js:10` |
| H8 | Constancias del administrativo = Placeholder; constancias/certificados del alumno sin pantalla | Sí | `MeCertificateController.java:17` |
| H9 | Cambio de comisión sin pantalla | Sí | `MeEnrollmentController.java:153`, `SubjectSectionEnrollmentController.java:42`; front 0 refs |
| H10 | Inscripción a comisión de **curso** (`course-section-enrollments`) y lista de espera sin pantalla | Sí | grep en front: 0 |
| H11 | No hay API ni rol para crear la institución ni el primer Director | Sí | solo `LocalSeedRunner` (local) |
| H12 | Flujos sin notificación: egreso solicitado, justificación, corrección de asistencia al crearse, envío de materia/ciclo/modificación a Dirección | Sí (no re-medí cada listener salvo asistencia: solo existe `AttendanceChangeRequestNotificationListener`) | Mapa §4 |
| H13 | Pago anual adelantado sin pantalla | Sí, pero es **facturación** (V2-08) | `AnnualUpfront*Controller` |
| **No vigente** | Inscripción del alumno a mesa de examen sin pantalla | **No**: `TabMesasDeExamen.jsx` usa `useInscribirmeAMesa` y `useDarmeDeBajaDeMesa` (`useStudentExams.js:20-30`) | El Mapa quedó desactualizado en este punto |
| **No vigente** | "El docente solo ve sus mesas" | **Implementado**: `ExamBoardController.java:40-71` (`isTeacherOnly`, `requireTribunalMemberIfTeacher`) | Cumple la regla |

Hallados por mí (reglas de producto no implementadas o sin pantalla):

| # | Hueco | Evidencia |
|---|---|---|
| H14 | **Final libre** (otro tipo de final, configurable por Dirección, con cupo por plan y cobro) no existe | Memoria `project_reglas_negocio_asistencia_mesas`, Deuda técnica §40; grep "libre/FREE_FINAL" en backend: solo cálculo de riesgo |
| H15 | Mapa curricular del alumno (Épica 2 F4) sin pantalla; backend de progreso sí | ver tabla 1 |
| H16 | Aprobación de justificación: JUSTIFIED cuenta como presencia (`AttendanceStatus.java:24-26`) | Regla **cumplida**; no es hueco, se deja como verificación a probar |
| H17 | Dashboard de gestión académica (10.0) | Indice ❌ |
| H18 | Equivalencias (Épica 14) y Analytics (Épica 15): ni backend | tabla 1 |
| H19 | Novedades del alumno (avisos del docente no llegan a una pantalla del alumno) [I] | 5.6 pendiente |
| H20 | Certificado de egreso con QR (Épica 21) | tabla 1 |

Cumplido y verificado: máximo de intentos de final por defecto = 1 (`Subject.java:25`).

## 3. Clasificación

Criterio: **Bloquea** = sin esto el instituto no puede operar el ciclo académico; **Importante** = se opera con rodeo manual; **Diferible**.

| Clase | Huecos | Cant. | Tamaño estimado (plat.) |
|---|---|---|---|
| **Bloquea el MVP académico** | H1 solicitud de egreso (~120k), H2 aprobación de justificación + aviso (~150k), H3 períodos lectivos (~200k), H5 Mis cursos (~100k), H11 bootstrap de institución y primer Director (~120k, puede ser script/migración) | 5 | ~690k |
| **Importante** | H4 feriados (~150k; urgente por fecha: 2027), H6 inicios x4 (~400k), H8 constancias/certificados simples (~200k), H9 cambio de comisión (~150k), H10 inscripción a comisión de curso + lista de espera (~250k), H12 notificaciones (~250k), H19 novedades del alumno (~200k), H15 mapa curricular (~250k), H7 opciones (~100k) | 9 | ~1,95M |
| **Diferible** | H14 final libre (~700k, depende de billing), H17 dashboard 10.0 (~250k), H18 equivalencias (~900k) y analytics (~700k), H20 certificado QR (Épica 21, spec propia ~1M+), Épica 16, Épica 11, H13 (en V2-08) | 8 | >3,5M |

Total: 22 huecos listados (5 bloquean, 9 importantes, 8 diferibles). Tamaños [I] por analogía con paquetes ya hechos (pantalla simple ~100-150k, con backend ~200k+).

## 4. Propuesta de orden (ola por ola)

Regla del repo: mockup por `ux-advisor` + aprobación **antes** de codificar toda pantalla nueva. Eso sale primero en cada ola.

- **Ola A (cierra circuitos cortados, desbloquea pruebas de punta a punta):** mockups de H1, H2, H3, H5 en un solo lote; luego implementar en paralelo H1, H2, H5 (usan endpoints existentes) y H3. Paralelo: H11 como script/migración sin pantalla.
- **Ola B (operación diaria):** H4 feriados (CRUD de Dirección/Preceptor), H12 notificaciones de egreso y justificación, H10 y H9 (comisiones y espera), H6 `inicio` de los 4 roles.
- **Ola C (completitud del alumno):** H15 mapa curricular, H19 novedades, H7 opciones, H8 constancias.
- **Ola D (diferibles, según demanda):** H14, H17, H20 (Épica 21), H18.

### Decisiones de producto que necesito de Gabriel

1. **Justificación de inasistencia: ¿quién aprueba?** Hoy PRECEPTOR o ADMINISTRATIVO. Qué cambia: si es solo Preceptor, la bandeja es una sola; si también Administrativo, se reutiliza `solicitudes-de-asistencia`. Recomiendo **reutilizar esa bandeja** con un filtro por tipo (menor costo y una sola pantalla que aprender).
2. **Feriados: ¿quién los carga y con qué frecuencia?** Opciones: (a) Dirección carga cada año a mano, (b) importación desde una lista oficial (archivo), (c) seguir por migración. Importa porque sin feriados de 2027 la asistencia permite dictar clases un feriado. Recomiendo (a) con carga masiva por archivo opcional.
3. **Primer Director / alta de instituto:** ¿script de aprovisionamiento por instituto (Épica 19) o pantalla de plataforma? Recomiendo **script/comando de línea** (no hay rol de plataforma y el modelo es una instalación por instituto), pantalla diferida.
4. **Períodos lectivos:** ¿Preceptor y Administrativo los crean (como hoy permite la API) o solo Dirección? Cambia a quién se le da la pantalla `periodos`. Recomiendo mantener el permiso actual del backend.
5. **Final libre (H14):** ¿entra en el MVP o se opera sin él? Si no entra, hay que avisar al instituto que un alumno desaprobado solo puede recursar. Recomiendo **diferirlo** pero decidirlo explícito, porque toca también cobro (Deuda §40).
6. **Epica 14 y 15:** ¿las necesita el primer instituto? Recomiendo diferirlas (ni backend existe) y sacarlas del alcance de "probar todo".

## 5. Enlace con las pruebas

- Los huecos **sin pantalla** (H1, H2 lado staff, H3, H5, H9, H10, H15, H19) **no se pueden probar de punta a punta** hasta que exista la pantalla. Hoy solo se cubren con tests de API (matriz de autorización, ITs). Para el plan de pruebas por casos de uso, marcarlos como "bloqueado por pantalla".
- Los huecos de **notificación** (H12) se prueban solo a nivel de evento/listener hasta que haya aviso visible.
- Lo **ya implementado** (mesas del alumno, docente solo ve sus mesas, JUSTIFIED como presencia, intentos de final = 1) puede entrar ya al plan de pruebas.
- Sugerencia [I]: ejecutar la Ola A **antes** de cerrar el plan de cobertura de casos de uso, porque cada hueco bloqueante es un caso de uso que no se puede escribir como prueba de UI.
- Pendiente de verificar: Mapa curricular (¿existe alguna vista dentro de `AlumnoMateriaDetalle`/`AlumnoMisCarreras`?), existencia de listeners de notificación fuera de asistencia, y si hay una pantalla del alumno que lea los avisos del docente.
