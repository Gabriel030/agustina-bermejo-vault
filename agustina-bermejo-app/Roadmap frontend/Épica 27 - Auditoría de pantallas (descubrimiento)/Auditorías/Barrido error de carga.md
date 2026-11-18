# Barrido error de carga (patrón transversal)

Fecha 5-nov. Base `origin/develop` tras `git fetch`; recorrido de los 656 archivos de `frontend/src` (204 con hooks de datos) con `git grep`/`git show` y lectura de cada pantalla candidata. Solo lectura, sin ejecutar la app. Insumo de un único paquete de arreglo transversal. Relacionado: [[Auditoría P-L5-1]] (L5A-01), [[Auditoría P-L5-2]] (L5B-01/02), [[Auditoría P-L5-3]] (L5C-01/02).

## Causa raíz común
1. `api/queryClient.js:6`: `retry: false` global; cualquier fallo transitorio llega a la pantalla.
2. Las pantallas desestructuran solo `data` e `isLoading`; con error `data` es `undefined` y el render lo trata como "no hay datos".
3. Formularios inicializados con `useEffect`/`useState(prop)`: sin `data` montan con vacíos y el guardado envía eso.
No hay manejador global de errores de query (solo `ErrorBoundary` en `App.jsx:20`, que no captura errores de `useQuery`).

## A. Formularios de edición o con carga previa

| Archivo:línea | Ruta | Qué pasa si falla la carga | Sev. |
|---|---|---|---|
| `academic-structure/pages/AdministrativoSubjectWizard.jsx:471-483` (create/update en `:379-380`) | `/administrativo/gestion-academica/:id` | Monta vacío y **CREA**: sin `existingSubject` no hay `savedSubjectId`, así que "Guardar cambios" hace `createSubject` (materia duplicada/nueva) | Alta |
| `academic-structure/pages/CarreraEditarDatos.jsx:50,63-74,108-114` | `/administrativo/gestion-academica/carreras/:id/editar` | Monta vacío y **SOBRESCRIBE**: PUT con horas, perfil y requisitos en `null` | Alta |
| `academic-structure/pages/CursoEditarDatos.jsx:47,60-71,92-101,109` | `/administrativo/gestion-academica/cursos/:id/editar` | Monta vacío y **SOBRESCRIBE**: PUT con `schedule`, `registrationStart`, `registrationEnd` en `null` | Alta |
| `attendance/pages/DocenteTomarAsistencia.jsx:114-120,196-201,231` (`TabAsistencia`) | docente, pestaña Asistencia de la comisión (`:966`) | `claseDelDia` con error: tema y observaciones vacíos y el guardado manda `topic: null`, `observations: null` (**sobrescribe**); `historial` con error: muestra "Todavía no se tomó asistencia esta fecha" aunque exista; `roster` con error: "Inscriptos 0" y "No hay alumnos para mostrar" (`:253,280,325`). Ninguno de los tres lee `isError` | Alta |
| `identity/pages/MiPerfil.jsx:175-194,268-278` (`TabDatosPropios`) | `/perfil` | Monta vacío (solo `isLoading`); `sensitiveChanges(perfil, …)` (`:154-166`) no detecta cambios sensibles sin `perfil`, así que email y documento se guardan **sin confirmar** con `PUT /me` parcial (`useMiPerfil.js:9-11`). Efecto exacto en backend (`UpdateOwnProfileRequest` sin `Optional`) no verificado | Alta |
| `identity/components/NotificationMatrix.jsx:106-114,134` | `/perfil` (pestaña notificaciones) | Muestra todos los canales **activos** (default `?? true`) y sin candados (`mandatory = {}`); al alternar uno, `PUT` con preferencias parciales (`:119-126`). Muestra un estado falso | Alta |
| `announcements/pages/AvisoEditar.jsx:33,58-78` | docente `mis-comisiones/:sectionId/avisos/:avisoId/editar` | Skeleton infinito (`isLoading \|\| !aviso \|\| !valores`), sin mensaje ni reintento; no pierde datos. Un error se confunde con "aviso no encontrado"? No: ese caso exige `avisos` definido | Media |
| `evaluation/pages/DocenteConfiguracionEvaluacion.jsx:74,82-99` | docente, configuración de evaluación de la comisión | Skeleton infinito (`isLoading \|\| !form`); no pierde datos | Media |
| `evaluation/pages/DirectorEsquemasEvaluacion.jsx:80,143-167` | `/director/esquemas-evaluacion` | Con error, `esquemas` es `undefined`: la tabla queda en blanco sin mensaje (ni siquiera "No hay esquemas"); el form de alta sigue activo. No sobrescribe: el edit parte de la fila clicada | Media |
| `academic-structure/pages/PreceptorPeriodoForm.jsx:222-229` | `/periodos/:termId` | Está bien: `isError \|\| !term` no monta el form; el mensaje "No encontramos este período" no distingue error de red de 404 | Baja |
| `identity/components/EditarPersonalModal.jsx:12-26` (+ `LegajoPersonal.jsx:49,76`) | modal desde legajo de personal | Está bien: se abre desde un legajo ya cargado y la página tiene `isError` | OK |
| `academic-structure/components/AniosLectivosSection.jsx:30-39,219` | detalle de carrera, pestaña Años lectivos | Está bien para edición: el diálogo recibe el `template` de la fila; el problema es la lista (ver B) | OK |
| `billing/reminders/ReminderSettingsPage.jsx:197-198` | recordatorios de cobro | Está bien: calcula `failed` | OK |
| `evaluation/pages/DirectorRevisarConfiguracion.jsx:33,40` | director, revisar configuración | Está bien: rama `isError` | OK |
| `enrollment/pages/DetalleSolicitud.jsx:41-55` | detalle de solicitud | Está bien: `errorCarga` y `noEncontrada` | OK |
| `evaluation/components/TeacherGradeGrid.jsx:39,104` | notas del docente | Está bien: `isError` con `refetch` | OK |
| `enrollment/components/InscripcionWizard.jsx:190` | inscripción a carrera/curso | `defaultValues` salen de `usuario` del contexto de auth (no de una query de la pantalla); el catálogo no leído a fondo. No verificado | OK? |
| `billing/discounts/DiscountDefinitionFormPage.jsx:71` | descuentos (alta) | Solo alta con `initialFormValues(mode)`; sin carga previa | OK |

## B. Listas, detalles y selectores que muestran "sin datos" cuando falló la carga

| Archivo:línea | Ruta | Qué pasa si falla | Sev. |
|---|---|---|---|
| `academic-structure/pages/CarreraDetalle.jsx:168-169,250-256,398-424` | `/administrativo/gestion-academica/carreras/:id` | Plan "vacío" con "Agregar materia"; error de la carrera = "no encontrada" (L5B-02/03) | Alta |
| `academic-structure/pages/CursoDetalle.jsx:62-63,110-116,231-240` | `/administrativo/gestion-academica/cursos/:id` | "Curso no encontrado" por cualquier error; temario "Sin módulos" + "Agregar módulo" (L5C-02) | Alta |
| `academic-structure/components/CohortesSection.jsx:68,85-86` | detalle de carrera, pestaña Cohortes | "Sin cohortes" ante error; invita a crear una duplicada | Media |
| `academic-structure/components/AniosLectivosSection.jsx:164,192-197` | detalle de carrera, pestaña Años lectivos | "Sin años lectivos - Dirección tiene que cargar el año lectivo" ante error | Media |
| `academic-structure/pages/PanelCorrelativas.jsx:40,82,235-236,284-286` | panel de correlativas de la carrera | "Sin correlativas/candidatas" ante error; permite agregar sobre lo que parece vacío | Media |
| `academic-structure/pages/PanelAgregarMateria.jsx:80-82,94-100` | panel agregar materia a carrera | Lista de materias vacía sin aviso si falla `useSubjects` | Media |
| `academic-structure/pages/CursoWizard.jsx:89,130-140` | `/administrativo/gestion-academica/cursos/nueva` | Select de período solo con "Seleccionar período…"; el paso 1 no deja avanzar sin explicación (L5C-03) | Media |
| `academic-structure/pages/PreceptorNuevoCiclo.jsx:190-192,302` | `/preceptor/oferta-academica/nuevo-ciclo` | Selectores de período, carrera, curso e instructores vacíos sin aviso | Media |
| `academic-structure/pages/PreceptorOfertaAcademica.jsx:46,69,100,119-120` | `/preceptor/oferta-academica` | `if (!items?.length)` muestra el texto de lista vacía ante error; ciclos por oferta (`:46,69`) sin estado de error | Media |
| `academic-structure/pages/PreceptorDetalleCarrera.jsx:90,122,136-137,202` / `PreceptorDetalleCurso.jsx:35,58,133-134,172` | `/preceptor/oferta-academica/carreras/:programaId` y `/cursos/:cursoId` | "Este ciclo aún no tiene comisiones" / "No hay ciclos activos" ante error (render de `!programa` no leído en detalle) | Media |
| `pages/AlumnoPagos.jsx:36-38,115` | alumno, pagos | "No tenés inscripciones activas" si fallan `useMisCursos`/`useMisMatriculaciones`; `standings` sin error: el alumno no ve deuda | Media |
| `pages/AlumnoPagarSeleccion.jsx:53-54,108-109` | alumno, pagar cuota | "No hay medios de pago disponibles - contactate con administración" ante error de `usePaymentConfig` | Media |
| `workspace/pages/AlumnoMisCarreras.jsx:32,42-43,87` | `/alumno/mis-carreras` | "Todavía no estás matriculado en ninguna carrera" ante error; `progreso`/`planDeEstudio` sin error | Media |
| `enrollment/pages/AlumnoMisCursos.jsx:64,106` | `/alumno/mis-cursos` | Pestaña "Todavía no terminaste ningún curso" ante error | Media |
| `workspace/components/TabMaterias.jsx:46,88`, `attendance/components/TabAsistencia.jsx:43,79`, `workspace/components/TabPlanDeEstudio.jsx:135` | alumno, pestañas de la carrera | "No tenés materias en curso / Todavía no cursaste ninguna" ante error de `useMisInscripciones` | Media |
| `evaluation/components/TabNotas.jsx:104`, `evaluation/components/TabMesasDeExamen.jsx:37,53,139-140,213` | alumno, notas y mesas | "Todavía no tenés notas", "No hay llamados abiertos", "no te inscribiste a ninguna mesa" ante error | Media |
| `identity/pages/tabs/DatosPersonalesTab.jsx:60` | legajo del alumno, datos personales | "Sin documentos cargados" ante error (el legajo padre sí tiene `isError`) | Baja |
| `notifications/components/NotificationBell.jsx:73` | campana global | "Nada por ahora" ante error | Baja |
| `billing/reminders/ExceptionsTable.jsx`, `billing/reminders/ReminderTimeline.jsx`, `billing/dashboard/OfferCombobox.jsx`, `components/charts/ChartFrame.jsx` | recordatorios, dashboard financiero | Sin `isError` en el propio componente (la página padre de recordatorios sí lo maneja, `ReminderSettingsPage.jsx:198`); revisar si reciben el estado por props. No verificado | Baja |
| `academic-structure/pages/CarreraWizard.jsx`, `PanelModulo.jsx` | wizard carrera, panel módulo | Sin cargas previas relevantes (listados de apoyo mínimos); sin impacto | OK |

Pantallas con manejo correcto (referencia para el patrón de arreglo): `identity/pages/LegajoAlumno.jsx:27,61`, `identity/pages/LegajoPersonal.jsx:49,76`, `academic-structure/pages/DirectorSubjectReview.jsx:66,118-119`, `pages/AdministrativoCargarComprobante.jsx:232,292`, `billing/monthly-run/MonthlyRunPage.jsx:64,118`, `evaluation/components/TeacherGradeGrid.jsx:104`.

## Propuesta de paquete único de arreglo
1. Componente `QueryBoundary`/`LoadErrorState` (EmptyState con "Reintentar" que llama `refetch`, distinguiendo 404 de otros) y regla: ninguna pantalla renderiza formulario ni "sin datos" si `isError`.
2. Formularios de edición: montar el formulario recién con `data` presente (`<Form key={data.id} initial={data}>`), eliminando `useEffect` de precarga; así tampoco se pisa lo tipeado.
3. Orden de prioridad: (1) los 6 "Alta" de la tabla A, (2) detalles de carrera/curso y asistencia, (3) listas de alumno y preceptor.
4. Un test por pantalla: mock del hook con `isError: true` y aserción de que no hay formulario ni texto de lista vacía.
5. Evaluar `retry: 1` solo en `GET` (hoy `retry: false` global agrava el problema); decisión de producto/infra.

## No verificado
No se corrió la app ni los tests. No se leyó el render completo de las pantallas de la sección B marcadas "no leído"; la detección se basó en que el archivo usa hooks de datos, muestra un estado vacío y nunca referencia `isError`/`error`. Semántica de `PUT /me`, `PUT /courses/:id` y `PUT /programs/:id` ante campos ausentes o `null` (leída solo en el frontend y en el record de `/me`).
