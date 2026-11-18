---
proyecto: agustina-bermejo-app
tipo: auditoría de pantalla (descubrimiento, solo lectura)
pantalla: PR-01 Padrón de alumnos (`/{preceptor|administrativo|director}/alumnos`)
angulo: B (usuario/producto hacia backend)
fecha: 2026-11-04
base: origin/develop
---

# PR-01 Padrón de alumnos - B producto

Parte de [[Épica 27 - Auditoría de pantallas (descubrimiento)]]. Insumos: 25.D de [[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]] (no releída aquí) y [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]]. No se deduplicó contra la tabla de la Épica 28.

## 0. Hallazgos previos
- Ruta real: `frontend/src/features/identity/pages/PadronAlumnos.jsx` (el inventario decía `modules/identity/...`, que no existe; corregir la fila).
- La pantalla es una lista plana de alumnos con búsqueda y tres tabs: Activos, Prospectos, Bajas (`PadronAlumnos.jsx:13-17`). Cada fila muestra apellido y nombre, email, DNI y estado de onboarding (`:33-57`); clic lleva al legajo (`:84`). Botón "Nuevo alumno" solo para preceptor y administrativo (`:116-118`, el director no lo ve).
- Un solo hook: `useAlumnos.js:4-17` hace `GET /students?status&onboardingStatus&search`, sin paginación, orden ni más filtros.
- Backend: `StudentController.list` devuelve `List<StudentResponse>` completa, sin `Pageable` (`StudentController.java:44-52`), ordenada por apellido y nombre (`ListStudentsService.java:38`). La búsqueda usa `unaccent` + términos AND sobre nombre, apellido, DNI y legajo (`StudentSpecifications.java:48-67`). Sin filtro por carrera, comisión, estado académico, deuda ni riesgo.
- La fila en "Bajas" no muestra motivo ni fecha de baja aunque el legajo los tiene (`StudentRecordResponse.java:23-24`); `StudentResponse` no los trae (`StudentResponse.java:6-9`).
- `StudentResponse` ya trae `username`, `emailVerified`, `status` y `personId`, que la fila no muestra.
- Prospectos tiene además un endpoint propio `GET /prospects` (`useProspectos.js:4-8`) que esta pantalla no usa; el tab usa `/students?onboardingStatus=PROSPECTO`.
- El modelo `Student`/`Person` no tiene fecha de alta, fecha de nacimiento ni "último acceso" (`Student.java:19-52`, `Person.java:30-98`); esto limita varios ítems de abajo.

## 1. Qué necesita el rol
"Encuentro a un alumno en segundos, veo de un vistazo quién está bien y quién necesita que haga algo (documentación incompleta, prospecto sin confirmar, sin comisión, en riesgo, con deuda), y resuelvo la tarea de gestión sin abrir el legajo de cada uno." Preceptor: seguimiento y contacto. Administrativo: altas, documentación y cobranza. Director: panorama y bajas. Se usa en escritorio y, mucho, en celular durante la atención en ventanilla.

## 2. Ítems priorizados

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | **Paginación y orden en el servidor** (`page/size/sort`) con total de resultados y contador en cada tab | Front: `useAlumnos.js:13`, `PadronAlumnos.jsx:109` (sin paginar ni ordenar). Backend: `StudentController.java:46-52`, `ListStudentsService.java:38` (lista completa, `findAll` con `EntityGraph` en `StudentRepository.java:25-26`) | Muy alto: el padrón crece con la institución; hoy cada visita descarga y renderiza todos los alumnos y no hay noción de "cuántos son" | Parcial: `StudentSpecifications` ya sirve para `Page`; falta cambiar el contrato a página (cambio incompatible en OpenAPI, consumidores: este hook y posibles pantallas de selección) | M | Cambio de contrato; verificar quién más consume `GET /students` | Ninguna |
| 2 | **Filtros por carrera, curso y comisión** (y "sin inscripción activa") | Front: solo búsqueda libre (`PadronAlumnos.jsx:122-130`). Backend: sin parámetros; las inscripciones existen en `Student.courseEnrollments/programEnrollments` (`Student.java:29-33`) y se leen en `/students/{id}/program-enrollments` y `/course-enrollments` (openapi) | Muy alto: la pregunta diaria del preceptor es "¿quiénes cursan X?" y hoy solo se responde entrando a cada comisión o buscando por nombre | Falta: nuevos `Specification` por `programId`, `courseId`, `sectionId` y `hasActiveEnrollment` en `GET /students` (módulo identity necesita puerto hacia enrollment, ver `StudentEnrollmentActivityPort.java`) | M | Cruce de módulos (reglas Modulith); consultas con joins | Ítem 1 |
| 3 | **Indicadores en la fila: señales accionables** (sin legajo completo, email sin verificar, prospecto con documentación pendiente, en riesgo de inasistencia, con deuda) | Front: fila pobre (`PadronAlumnos.jsx:33-57`); `emailVerified` llega y no se muestra (`StudentResponse.java:9`). Riesgo de asistencia existe por alumno en `MeAcademicRecordController.java:50-53` (solo vista del propio alumno) | Muy alto: convierte el padrón de directorio en bandeja de trabajo | Parcial: email verificado listo; faltan agregados por alumno (`pendingDocuments`, `attendanceRisk`, `balanceStatus`) en la respuesta de lista; riesgo para staff no expuesto; deuda depende de facturación pausada | L | N+1 si se calcula por fila; deuda ligada a billing pausado; datos sensibles visibles a preceptor | Ítems 1 y 2; decisión de Gabriel sobre qué ve cada rol |
| 4 | **Filtros combinables con chips y guardado de vista** ("sin verificar", "sin comisión", por estado, por carrera) persistidos en URL | Front: solo `tab` en URL (`PadronAlumnos.jsx:97-106`), búsqueda no se refleja en URL (`:100`) | Alto: volver al legajo y regresar pierde la búsqueda; el patrón de filtros ya existe en otras listas | Parcial: `status`, `onboardingStatus`, `search` listos; el resto depende de ítem 2 | S (búsqueda en URL y chips con lo que existe) / M | Bajo | Ítem 2 para filtros nuevos |
| 5 | **Acciones rápidas desde la fila**: reenviar verificación de email, restablecer contraseña, contactar (llamar/escribir al email o teléfono), abrir legajo en pestaña correcta | Backend listo: `POST /students/{id}/reset-password` solo preceptor y administrativo (`StudentController.java:67-72`); teléfono en el legajo (`StudentRecordResponse.java:19`) pero no en `StudentResponse`; front lo hace dentro del legajo (`ResetPasswordModal.jsx`) | Alto: en ventanilla el pedido más común es "no puedo entrar"; hoy son 3 clics y navegación | Parcial: reset listo; reenvío de verificación de email para staff no verificado en este módulo; `phone` falta en la respuesta de lista | M | Reset desde lista: confirmación obligatoria y auditoría; no exponer teléfono a roles que no corresponda | Ítem 3 (para decidir cuándo mostrar la acción) |
| 6 | **Exportar el padrón filtrado** (CSV/Excel) para listas de curso, actas, AFIP/planes y estadística | No existe en front ni backend (búsqueda de `export/csv/xlsx` sobre alumno sin resultados) | Alto: es una necesidad estándar de secretaría; hoy se arma a mano | Falta: `GET /students/export` con los mismos filtros, mismo `@PreAuthorize` (`StudentController.java:45`) | M | Datos personales fuera del sistema: registrar la exportación (auditoría), limitar columnas por rol | Ítems 1, 2 |
| 7 | **Acciones masivas** (seleccionar varios: enviar aviso, inscribir a una comisión, exportar selección) | Sin selección múltiple en la fila (`PadronAlumnos.jsx:33-57`); backend sin endpoints masivos | Medio-alto: inscripciones en bloque y avisos por cohorte | Falta: operaciones bulk y modelo de audiencias (la comunicación masiva está en 25.D / Épica 13) | L | Operaciones masivas irreversibles; depende de Épica 13 | Ítems 1-3; Épica 13 |
| 8 | **Detección de duplicados** al buscar/crear (aviso "ya existe un alumno con ese DNI o nombre parecido", y unificación) | Alta rechaza DNI repetido (`StudentOnboarding.java:104-110`, `DniAlreadyExistsException`); no hay búsqueda por similitud ni merge. Pantalla de alta `NuevoAlumno.jsx` | Medio: evita legajos dobles por typos en nombre/DNI | Parcial: unicidad exacta lista; similitud (trigram) y unificar legajos Falta | M (aviso) / L (merge) | Merge de legajos toca notas, pagos e inscripciones: riesgo alto | Decisión de producto |
| 9 | **Bajas: motivo y fecha visibles en la lista**, filtro por motivo, y **reactivar alumno** | Front: la fila de Bajas es igual que las demás (`PadronAlumnos.jsx:46-52`). Backend: `withdrawalReason/Detail` guardados (`Student.java:46-51`) y devueltos solo en el legajo (`StudentRecordResponse.java:23-24`); no hay endpoint de reactivación de alumno (sí existe para personal) | Medio-alto (director): entender por qué se pierden alumnos es indicador clave de retención | Parcial: motivo en lista y filtro Falta de exponer; reactivación Falta (solo `withdraw`, `StudentController.java:60-65`); no hay fecha de baja en el modelo | M | Reactivar reabre estados de facturación y permisos; falta fecha de baja (migración) | Decisión de Gabriel (¿se permite reactivar? ¿quién?) |
| 10 | **Prospectos accionables**: antigüedad ("hace 12 días"), qué documentación falta, botón "Confirmar" directo y recordatorio automático | Front: el tab solo lista (`PadronAlumnos.jsx:15`); hay hooks de prospectos que la lista no usa (`useProspectos.js`); backend `confirmProspect` (`StudentOnboarding.java:44-69`) | Alto (administrativo): los prospectos son ventas de matrícula en juego; hoy no se ve cuáles se enfrían | Parcial: confirmación y documentos listos; falta fecha de creación del prospecto (`Student`/`Person` no la tienen) y recordatorios | M | Migración (fecha de alta); mensajes automáticos dependen de comunicación | Ítem 3 |
| 11 | **Vista de tarjeta/resumen en celular** con foto, DNI y acciones; foto o avatar en la fila para reconocer al alumno en ventanilla | `Person.avatarPath` existe (`Person.java:97-98`) y no se envía en `StudentResponse` ni se muestra | Medio: reconocimiento rápido | Parcial: campo existe; exponer URL del avatar en la lista (permiso por rol) | S | Privacidad de imágenes, caché | Ninguna |
| 12 | **Totales y resumen del padrón** (activos, prospectos, bajas, sin comisión) en cabecera, clicables como filtro | Sin conteos hoy; el director no tiene panorama aquí | Medio: dirección | Falta: `GET /students/summary` o `totalElements` por tab | S (cuando exista ítem 1) | Bajo | Ítem 1 |

## 3. Modalidad de cursada y facturación
- **Modalidad (Épica 4):** la lista base no cambia, pero los filtros del ítem 2 y los indicadores del ítem 3 deben contemplarla: en cursada a distancia/híbrida el "riesgo" ya no es solo inasistencia presencial, y puede haber alumnos sin comisión física. Conviene un filtro por modalidad cuando se agregue (no verificado el modelo exacto).
- **Facturación (pausada):** el indicador de deuda del ítem 3 y cualquier columna de mora dependen de la Épica de billing; hasta que se reactive, mostrar solo señales académicas y de legajo. Los endpoints `/students/{id}/billing-overview` y `/credit-balance` existen pero no deben usarse en la lista (costo N+1 y módulo pausado).

## 4. Top 3 por valor
1. Paginación + orden en servidor y contadores por tab (ítem 1): condición para que el resto sea usable.
2. Filtros por carrera/curso/comisión/sin inscripción (ítem 2): responde la pregunta más frecuente del rol.
3. Señales accionables en la fila (ítem 3), empezando por email sin verificar y documentación pendiente, que no dependen de facturación.

## 5. Huecos de backend (lo que no existe)
- Paginación en `GET /students` y total de resultados.
- Filtros por programa, curso, comisión, modalidad e inscripción activa.
- Agregados por alumno en lista: documentación pendiente, riesgo de asistencia visible a staff, estado de deuda.
- Exportación (CSV/Excel) con auditoría.
- Fecha de alta del alumno/prospecto y fecha de baja (no están en `Student`/`Person`).
- Reactivación de alumno dado de baja; unificación de duplicados; búsqueda por similitud.
- Operaciones masivas sobre alumnos.
- Teléfono y avatar en `StudentResponse`.

## 6. Decisiones para Gabriel
- ¿Qué señales ve cada rol en la fila (el preceptor, ¿ve deuda?; el director, ¿ve motivos de baja?).
- ¿Se permite reactivar bajas y quién?
- ¿Se agrega fecha de alta/baja al modelo (migración) para antigüedad de prospectos y reportes?
- ¿El director debe poder crear alumnos (hoy el botón no aparece)?

## 7. No verificado
No se corrió la app ni los tests; no se midió el rendimiento con un padrón grande; no se verificó si `GET /students` tiene otros consumidores en el front; no se deduplicó contra la tabla de la Épica 28 ni se leyó 25.D completa; no se confirmó si existe reenvío de verificación de email para staff.
