# PR-02 Legajo del alumno (compartida) - B producto

Base `origin/develop`. Ruta `/{rol}/alumnos/:id`. Roles: preceptor, administrativo, director. Contraste: Épica 25.D1 (constancias, certificados, portal de familias, riesgo de deserción, importación masiva, comunicación).

Pantalla: `frontend/src/features/identity/pages/LegajoAlumno.jsx:23` con 4 pestañas (Datos personales, Académico, Evaluación, Financiero; `:77-91`). Datos de `GET /students/{id}` (`useLegajoAlumno.js:4-9`, `StudentController.java:54`, `StudentRecordResponse`: legajo, nombre, dni, documentType, username, email, sexo, nacionalidad, teléfono, onboardingStatus, status, domicilio, motivoBaja, detalleBaja).

## Pregunta del rol
"Tengo a este alumno delante (o al teléfono): ¿quién es, cómo le va, qué debe, cómo lo contacto y qué puedo hacer por él ahora?"

## Hallazgos de producto sobre lo que existe
- **Es una ficha de consulta casi sin edición.** No existe `PUT/PATCH /students/{id}` (solo `list`, `getRecord`, `withdraw`, `reset-password` en `StudentController.java:44-70`). Un error de DNI, email o domicilio no se corrige desde el legajo.
- **Documentos sin acción.** `DatosPersonalesTab.jsx:51-79` lista tipo y fecha, sin ver/descargar, sin estado (aprobado/faltante) ni carga. El backend expone solo `GET /students/{id}/documents` (`StudentDocumentController.java:29`); no encontré endpoint de descarga/visualización para staff en ese controller (no verifiqué otros).
- **`documentType` viaja pero la UI dice "DNI" fijo** (`LegajoAlumno.jsx:69`, `DatosPersonalesTab.jsx:93`).
- **Sin encabezado de situación**: la cabecera (`LegajoAlumno.jsx:64-74`) solo muestra nombre, DNI y estado; no hay resumen de riesgo (asistencia, mora, materias en riesgo) para decidir sin recorrer 4 pestañas.
- **Permisos de acción por rol** (`LegajoAlumno.jsx:49-51`): reset de contraseña para preceptor/administrativo, baja para administrativo/director. El director no puede resetear; coherente con `StudentController.java:69`.

## Mejoras priorizadas

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | **Tarjeta de situación en la cabecera**: promedio, % asistencia, materias en riesgo, estado de matrícula/cuotas, foto, acciones rápidas (llamar, mail, WhatsApp) | `LegajoAlumno.jsx:64-74`; datos hoy dispersos en `AcademicoTab.jsx:145-149,172-183`, `FinancieroTab.jsx:90-91`; riesgo: `AttendanceController.java:187,193` | Muy alto: responde la pregunta del rol sin abrir pestañas; base de deserción (25.D1) | Parcial: progreso/asistencia/riesgo existen por inscripción; no hay endpoint agregado por alumno (`GET /students/{id}/summary`); avatar solo "me" | M | Bajo; financiero depende de facturación pausada (ocultar si módulo apagado) | Decisión de qué es "riesgo" |
| 2 | **Corregir datos del alumno desde el legajo** (email, teléfono, domicilio, documento) con auditoría | `StudentController.java` (no hay PUT); contraste con `PUT /staff/{id}` | Muy alto: hoy el error de carga no tiene salida desde UI | Falta: `PUT /students/{id}` + caso de uso; `ContactChangeRecorder.java:25` ya registra cambios (nota Legajo del personal - A backend #3) | M | Medio: datos personales, cambio de email con confirmación, unicidad de DNI | Reglas de qué rol edita qué |
| 3 | **Documentación completa**: ver/descargar, estado (faltante/aprobado/observado), cargar por mostrador, checklist de requisitos por carrera | `DatosPersonalesTab.jsx:51-79`; `StudentDocumentController.java:29` | Alto: trámite diario de secretaría; hoy solo se enumera | Parcial: lista existe; falta descarga staff, carga por staff y estado de revisión | M | Medio (archivos sensibles, permisos) | Requisitos por carrera (¿modelados?) |
| 4 | **Constancias y certificados** (alumno regular, materias aprobadas, analítico parcial) con PDF y QR | Sin código; `blocksCertificates` solo como flag de facturación (`ProgramYearBillingTemplateResponse.java:9`) | Alto: pedido #1 en secretarías (25.D1); backlog "certificados" ya anotado | Falta: generación de documento y registro de emisión | L | Medio: validez legal, firma | Backlog certificados y consola (28-oct); regla de bloqueo por matrícula |
| 5 | **Historial de cambios y de bajas/reincorporaciones** (quién modificó qué, cuándo) y reactivación de alumno dado de baja | `DatosPersonalesTab.jsx:117-118` (solo motivo actual); `Student.java` (withdrawalReason/Detail únicos) | Alto: trazabilidad y reclamos; no hay "reactivar" | Falta: `ContactChangeLog` sin endpoint de lectura (`ContactChangeLogRepository.java`); no hay historial de baja ni endpoint de reactivación en `StudentController` | M-L | Medio: baja hoy se sobrescribe, no hay historial | Ítem 2 |
| 6 | **Notas internas / seguimiento** (llamadas, acuerdos, observaciones de preceptoría) con fecha y autor | Sin código | Alto en preceptoría: memoria institucional del alumno | Falta: entidad `StudentNote` + endpoints | M | Bajo-medio: visibilidad por rol | - |
| 7 | **Responsables / tutores y contacto de emergencia** (menores, portal de familias) | Sin código (no hay entidad guardian/tutor en `backend/.../`) | Medio-alto si hay menores; prerrequisito del portal de familias | Falta | L | Medio: datos de terceros | Decisión de producto: ¿institutos con menores? |
| 8 | **Inscribir/mover al alumno desde el legajo** (alta a carrera/curso, cambio de comisión, baja de una cursada) | Backend: `ProgramEnrollmentController.java:42,49`, `CourseEnrollmentController.java:40,47`, `CourseSectionEnrollmentController.java:23`; el legajo no tiene botón | Alto: evita ir a otra pantalla y recordar el alumno | Listo (alta/baja de inscripciones; `change-section` es solo "me": `MeEnrollmentController.java:153`) | M | Medio: reglas de cupo, correlativas, matrícula | Modalidad de cursada |
| 9 | **Linea de tiempo del alumno** (alta, inscripciones, bajas, cambios de comisión, pagos relevantes, notas) | Sin código | Medio-alto: contexto histórico | Parcial: eventos dispersos por módulo; sin vista unificada | L | Bajo | Ítems 5 y 6 |
| 10 | Navegación anterior/siguiente y retorno al padrón con filtros; acceso por `?view=` más allá de `financiero` (`LegajoAlumno.jsx:31`) | `LegajoAlumno.jsx:31`; `StudentController.java:44-52` (filtros status, onboarding, search) | Medio: flujo de trabajo en lote | Listo | S | Bajo | PR-01 padrón |
| 11 | Exportar/imprimir ficha (PDF) | Sin código | Medio | Falta (o impresión desde navegador, S) | S-M | Bajo | Ítem 4 |

## Modalidad de cursada y facturación
- La modalidad (presencial/virtual/híbrida, Épica 4) afecta la pestaña Académico: asistencia y horarios por modalidad (Fase 4). El legajo hoy no muestra la modalidad de cada cursada (no verificado en los DTOs de `AcademicoTab`).
- La pestaña Financiero y el ítem 1 (estado de cuotas) dependen de facturación, que está pausada; deben degradar con módulo apagado (Épica 19).

## Top 3 por valor
1. Tarjeta de situación del alumno en la cabecera (#1) con riesgo de asistencia/notas/mora.
2. Edición de datos del alumno con auditoría (#2) y su historial (#5).
3. Documentación operativa (#3) y constancias/certificados (#4).

## Huecos de backend
- `PUT /students/{id}`; endpoint de resumen/riesgo por alumno; descarga y carga de documentos por staff y estado de revisión; lectura de `ContactChangeLog`; historial/reactivación de bajas; notas internas; responsables/tutores; emisión de constancias; cambio de comisión por staff.

## Decisiones para Gabriel
- ¿Quién edita datos del alumno (preceptor, administrativo, ambos)? ¿Qué campos requieren confirmación (email, DNI)?
- ¿Se atienden menores de edad (tutores y portal de familias)?
- Definición de "alumno en riesgo" para la cabecera.

## No verificado
No corrí la app ni los endpoints; no ejecuté tests. No leí `contracts/openapi.json`. La ausencia de entidades de tutor/nota/constancia se basó en búsquedas de texto sobre `backend/src/main/java` en `origin/develop`; el endpoint de descarga de documentos de staff se infirió solo de `StudentDocumentController.java`.
