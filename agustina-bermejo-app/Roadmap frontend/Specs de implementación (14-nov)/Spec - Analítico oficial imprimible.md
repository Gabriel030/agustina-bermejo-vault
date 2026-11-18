---
proyecto: agustina-bermejo-app
tipo: spec (funcional + técnica en una nota)
estado: borrador para revisión de Gabriel (14-nov-2026); bloqueada por las preguntas legales de la sección 13
fecha: 2026-11-14
esfuerzo: M-L
prioridad: P1 (alta)
---

# Analítico oficial imprimible (historial académico completo con firma y QR)

Índice: [[Indice]]. Relacionadas: [[Épica 21 - Certificados de egreso]] (certificado de egreso con QR, motor de plantillas), [[Épica 23 - Certificado de alumno regular]] (constancias), [[Importación inicial de datos del instituto - técnica]] (notas históricas), [[Spec - Analítica académica y de deserción]] (no depende de esta).

## Paso previo obligatorio

El PDF es un diseño: `ux-advisor` revisa la maqueta del documento y de la pantalla de solicitud, y Gabriel aprueba un mockup (Artifact) del PDF y de las pantallas antes de codificar. El formato legal del analítico (encabezados, leyendas, firmantes) lo confirma el instituto.

---

# Parte A — Funcional

## 1. Problema

Hoy el alumno puede bajar solo una "constancia de materias aprobadas": un PDF de texto plano que lista nombres de materias, sin notas, sin fechas, sin acta, sin firma ni QR (`graduation/specialist/ProgramCertificateIssuer.java:58-76`, verificado). Un instituto espera poder entregar el **analítico**: el historial académico completo con nota, fecha y acta de cada materia aprobada, con firma y verificación pública. Es un trámite frecuente (equivalencias, empleo, ingreso a otra institución, legalización). El inventario del 14-nov lo lista como ausente ("boletín o libreta imprimible y analítico oficial completo").

## 2. Usuarios

- Alumno (o egresado): solicita y descarga su analítico.
- Administrativo: emite, revisa, anula; atiende pedidos presenciales.
- Director (o firmante designado): firma.
- Tercero (empleador, otra institución): verifica el documento escaneando el QR, sin cuenta.

## 3. Flujo

1. El alumno entra a su carrera y toca "Pedir analítico" (hoy tiene "Descargar constancia de materias aprobadas"). Elige tipo: **parcial** (alumno en curso) o **completo** (egresado).
2. El sistema valida requisitos (deuda según regla vigente de matrícula y facturación, estado del alumno) y crea la solicitud.
3. Si la política del instituto exige aprobación (recomendado para el analítico completo), pasa a Administrativo, que revisa y emite; si no, se emite al instante como la constancia de alumno regular.
4. Se genera el PDF con: datos del alumno, carrera, plan, lista de materias en orden del plan con nota, condición (aprobada, promoción, equivalencia), fecha, libro y folio del acta, promedio, observaciones y firmantes. Lleva número de registro, código y QR a la verificación pública.
5. El alumno descarga el PDF y puede volver a bajarlo mientras sea vigente.
6. Cualquier tercero abre la URL del QR y ve que el documento es auténtico, a nombre de quién, con la fecha de emisión y si sigue vigente.
7. Si una nota se corrige después de emitido (el Director puede corregir con auditoría), el documento emitido se marca "desactualizado" en la verificación y el alumno puede pedir uno nuevo. No se modifica el emitido.

## 4. Alcance mínimo vs completo

- **Mínimo:** analítico parcial y completo de **carreras**, PDF A4 con tabla de materias, QR y número de registro, verificación pública reutilizando la existente, emisión por Administrativo, descarga del alumno, anulación.
- **Completo:** cursos (no solo carreras), copias adicionales numeradas, firma digital con certificado, cargas de equivalencias con la institución de origen, versión en idioma extranjero (ver spec de i18n: no), sellado de tiempo, envío por correo a un tercero con enlace temporal, boletín por período (libreta).

## 5. Criterios de aceptación

- Dado un alumno con 12 materias aprobadas, cuando se emite el analítico, entonces el PDF lista las 12 con nota, fecha y libro/folio del acta, y el promedio coincide con el cálculo del sistema.
- Dado un analítico emitido, cuando alguien abre la URL del QR, entonces ve estado VIGENTE, nombre completo, documento enmascarado, carrera, fecha de emisión y número de registro; nunca ve notas.
- Dado que el Director corrige una nota publicada, entonces el analítico ya emitido pasa a "desactualizado" en la verificación y no se altera su contenido.
- Dado que el Administrativo anula un analítico con motivo, entonces la verificación muestra REVOCADO con la fecha.
- Dado un alumno con restricción por deuda, entonces el pedido se rechaza con el mismo mensaje y regla que las demás constancias.
- Dado un código inexistente, entonces la verificación responde "no encontrado" sin pistas y con límite de intentos (como la verificación actual).
- Dado un alumno con notas cargadas por la importación histórica, entonces esas materias aparecen con su nota, fecha y acta si el dato existe, o con la marca "sin dato de acta" si el histórico no lo trae.

## 6. Fuera de alcance

Legalización ante el ministerio de educación provincial, firma digital con certificado oficial (completo), analítico para cursos cortos (completo), traducciones.

---

# Parte B — Técnica

## 7. Contexto verificado (`origin/develop` 536254ea0)

- **Constancia actual de materias aprobadas:** `ProgramCertificateIssuer.issueApprovedSubjectsCertificate` (`:58`), arma un PDF de texto con PDFBox solo con nombres (`programProgressReader.listApprovedSubjects`), registra un `CertificateIssuance` (`CertificateType.APPROVED_SUBJECTS`) y exige la regla de matrícula (`EnrollmentFeeRequirementScope.CERTIFICATE`). Endpoint: `graduation/controller/MeCertificateController.java:32` `GET /me/program-enrollments/{id}/certificates/approved-subjects`. **No tiene QR, código, notas ni firma.**
- **Certificado de egreso con QR:** entidad `GraduationCertificate` (`code` de 26 caracteres, `kind` PROGRAM|COURSE, `status` VALID|REVOKED, `registryNumber`, `graduationDate`, `snapshot` jsonb inmutable, `pdfPath`), motor de PDF en `graduation/certificate/engine` (`CertificatePdfRenderer`, `QrMatrixFactory`, `CertificateTemplateResolver`, `CertificateSnapshot`, `SignatorySnapshot`, `CertificateFileStore`). Descarga staff `GET /graduation-certificates/{id}/pdf`. Pom: PDFBox y zxing presentes.
- **Verificación pública:** `GET /public/certificates/{code}` (`verification/controller/PublicCertificateController.java`), con `Cache-Control: no-store` y límite por IP. Devuelve `PublicCertificateView` con `documentKind` (hoy `GRADUATION` o `REGULAR`), estado, nombre, documento enmascarado (`DocumentMasker`), título, fechas, `registryNumber`, horas. Sin notas.
- **Constancia de alumno regular:** paquete `graduation/certificate/regular` (pedido, emisión, rechazo, revocación por Director, vigencia con expiración, PDF, verificación). Es el modelo más cercano de "solicitud + emisión + revocación + verificación".
- **Datos de notas:** `subject_section_enrollment.final_score`, `final_grade_type` (FINAL_EXAM|PROMOTION), `status` APPROVED; acta en `CommissionClosure` (`reportNumber`, `book`, `folio`, `closedAt`); mesas de examen con notas finales. Fechas de rendición: `ExamBoard.examDate`. Corrección de nota por Director con auditoría y notificación `GradeCorrectedNotification`.
- **Egreso:** `GraduationRequest`, `GraduationRequestOutdatedNotification` ya modela "trámite desactualizado" cuando cambia algo; es el precedente del estado desactualizado.
- **Importación histórica:** `dataimport` escribe `SECTION_ENROLLMENTS` y `GRADE_ITEMS` en las tablas de negocio; no se verificó que traiga libro y folio del acta (depende de si el histórico crea `CommissionClosure`).
- Arquitectura: `graduation` es capa alta (puede usar `api` de enrollment, evaluation, academicstructure); `academicrecord` es composición. Un especialista nuevo que lea el historial debe pedirlo a `evaluation`/`enrollment` por `api` (hoy lo hace `programProgressReader`).

## 8. Decisiones

| # | Decisión | Motivo |
|---|---|---|
| T1 | El analítico es un **tercer tipo de documento verificable** (`TRANSCRIPT`) en `graduation/certificate/transcript`, que reutiliza el motor de PDF, el código, el QR y la verificación pública | No duplicar un segundo sistema de verificación; la URL del QR ya existe |
| T2 | Se congela un **snapshot** (jsonb) con las filas del historial al emitir | Igual que el certificado de egreso: el documento no cambia aunque cambien los datos |
| T3 | La verificación pública **nunca muestra notas** | Privacidad: el QR lo ve cualquiera; las notas solo están en el PDF |
| T4 | El estado "desactualizado" se calcula comparando un hash del historial vigente con el hash del snapshot (campo `contentHash` en la emisión) | Detectar correcciones de nota sin recorrer eventos |
| T5 | Se agrega `TRANSCRIPT` a `PublicCertificateDocumentKind` y a los CHECK de tipo de documento | Un solo endpoint público |
| T6 | Reemplazar la constancia de materias aprobadas actual por el analítico parcial; mantener su URL como alias un tiempo | Evitar dos documentos parecidos con distinta calidad |
| T7 | Numeración propia con secuencia por instituto y año (`registryNumber`) | Registro auditable |

**Patrón:** *Template Method* sobre el motor existente (misma tubería: reunir datos, snapshot, render, guardar archivo, registrar) con un *Strategy* para la plantilla del cuerpo (`BuiltInCertificateTemplate` hoy; plantilla de tabla de materias nueva) y *Snapshot* (memento inmutable) para el contenido. Se elige porque el repo ya resolvió emisión, QR y plantillas; solo cambia el cuerpo y el origen de los datos.

## 9. Modelo de datos y endpoints

Reuso: `graduation_certificate` si se generaliza `kind` a `TRANSCRIPT` (requiere relajar `program_enrollment_id` para analíticos de carrera, que ya existe, y ajustar el CHECK de `kind`), o tabla nueva `transcript_certificate` con las mismas columnas más `transcript_type PARTIAL|FULL` y `content_hash`. Recomendación: tabla nueva `transcript_certificate`, para no tocar el contrato del egreso (`GraduationCertificateKind` PROGRAM|COURSE ya se usa en la verificación y en el front).

```
transcript_certificate(id, code varchar(26), program_enrollment_id, student_id,
  transcript_type, status VALID|REVOKED, registry_number, issued_at, issued_by_id,
  content_hash, snapshot jsonb, pdf_path, revoked_at, revoked_by_id, revoke_reason, version)
```

Endpoints (alumno resuelto del JWT):

```
POST /me/program-enrollments/{id}/transcripts            solicitar (PARTIAL|FULL)
GET  /me/transcripts                                     listar propios
GET  /me/transcripts/{id}/pdf                            descargar (propio)
GET  /transcript-requests?status=                        ADMINISTRATIVO (bandeja)
POST /transcript-requests/{id}/issue | /reject           ADMINISTRATIVO
POST /transcripts/{id}/revoke                            DIRECTOR (con motivo)
GET  /transcripts/{id}/pdf                               staff
GET  /public/certificates/{code}                         ya existe; suma documentKind TRANSCRIPT
```

Migración nueva tras el último Flyway de `origin/develop` y `origin/master` (hoy V246). Páginas: pantalla del alumno dentro de "Mis carreras" (reemplaza el botón de constancia), bandeja en Administrativo (reutilizando la tabla de Constancias).

Contenido del PDF: A4, encabezado del instituto, tabla `Materia | Año | Nota | Condición | Fecha | Acta (libro/folio)`, resumen (cantidad aprobadas, promedio, avance del plan), observaciones, firmantes (`SignatorySnapshot`), código, QR y leyenda "Documento verificable en <URL>". PDFBox con fuente embebida (la constancia actual usa fuentes estándar Helvetica; para acentos y la ñ conviene embeber una fuente; verificar en el primer paquete que `CertificatePdfRenderer` ya lo resuelve).

## 10. Seguridad y privacidad

- Descarga solo del dueño (propiedad verificada, como `VerifyProgramEnrollmentOwnerUseCase`) y del staff.
- QR: solo datos mínimos (sin notas, documento enmascarado). Límite de intentos por IP ya existente.
- Archivo en el almacén privado, no servido estáticamente; el PDF se entrega por endpoint autenticado.
- El código es no adivinable (26 caracteres) y se verifica el formato (`InvalidCertificateCodeException`).
- Auditoría: emisión y revocación en `audit_log` (la tabla restringe acciones por CHECK en `V243`/`V246`: requiere migración).
- Integridad: el hash del contenido detecta alteración del snapshot.

## 11. Rendimiento

Una emisión lee las inscripciones de una carrera (decenas de filas) y genera un PDF: presupuesto 1,5 s p95. El render se hace en la misma petición (como el egreso); si supera el presupuesto se pasa a asíncrono con notificación. La verificación pública es una lectura por `code` con índice único (verificar el existente en `graduation_certificate`).

## 12. Cómo se prueba

- `transcriptListsEveryApprovedSubjectWithGradeDateAndAct`, `averageMatchesProgressCalculation`, `publicVerificationNeverExposesGrades`, `correctedGradeMarksIssuedTranscriptOutdated`, `revokedTranscriptShowsRevoked`, `studentCannotDownloadOthersTranscript`, `debtRestrictionRejectsRequest`, `importedGradeWithoutActShowsNoActData`, `registryNumberIsSequentialPerYear`, `partialTranscriptForStudentInProgress`.
- Prueba de PDF: parsear el PDF generado y comprobar texto y QR decodificable (zxing).
- Front: solicitud, estados, descarga.
- Escenario de aceptación con datos importados y datos vivos mezclados.

## 13. Esfuerzo, prioridad y preguntas abiertas

**Esfuerzo: M-L.** Backend M (reusa motor, snapshot, verificación), plantilla del PDF M, front S-M. **Prioridad P1:** es una de las "esperadas" del informe de mercado (constancias y certificados en PDF; certificados y analíticos con QR verificable como diferencial, alineado a la verificación digital de títulos) y se apoya en el trabajo ya hecho del egreso, así que es de alto valor por costo.

| Pregunta | Recomendación |
|---|---|
| ¿Qué formato legal exige el instituto o la jurisdicción (leyendas, firmantes, folio)? | Pedirle un analítico modelo al instituto y calcarlo; no inventar el formato |
| ¿Quién firma? | Director y secretario/a; firmantes configurables como en el egreso |
| ¿Se emite sin aprobación? | El parcial automático; el completo con revisión del Administrativo |
| ¿Notas decimales, escala y "promoción"? | Mostrar como están en `final_score` y marcar condición |
| ¿Equivalencias? | Fuera del mínimo (Épica 14) |
| ¿Cobro por emisión? | Fuera de alcance (facturación apagada) |
| ¿Reemplazar la constancia de materias aprobadas? | Sí, con alias temporal |
