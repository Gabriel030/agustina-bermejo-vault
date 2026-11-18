---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: spec escrita; decisiones 1 a 16 respondidas (30-oct); 21.7 carga horaria agregada; no implementada
---

# Plan de implementación — Certificados de egreso con QR y verificación pública

Índice maestro de [[Épica 21 - Certificados de egreso]]. Cada fase es autocontenida: quien implementa una fase lee **solo su documento** y las "Convenciones compartidas" de abajo. Código verificado contra el worktree `refactor/fase-v2-11a-2-nightly-steps` (28-oct-2026). **Actualización 29-oct-2026:** Gabriel aceptó todos los defaults de las preguntas 1 a 12 (ver `## Quién emite y regla de marca (respondida por Gabriel, 30-oct-2026)

**Pregunta (a) quién emite.** **Respuesta de Gabriel (30-oct-2026):** emite el **INSTITUTO**, con su propio diseño, su propio logo, su propio número de registro y su propia página de verificación y QR.

**Regla de la spec:** el sistema **no** usa el logo, la resolución ni la numeración de la Cámara Argentina. El certificado de ejemplo que mostró Gabriel fue emitido por la Cámara Argentina para la Formación Profesional y la Capacitación Laboral (con "Resolución IGJ N° 2517/17"); el sistema **no debe reproducir esa marca ni hacerse pasar por ella**: ni como fondo integrado, ni como sello por defecto, ni en textos de ejemplo, vista previa o datos de prueba. Todo lo institucional (logo, sellos, leyendas) lo carga el instituto en su plantilla; la plantilla integrada `BUILT_IN_V1` no lleva logo, sello ni resolución de terceros.

**Pregunta (b) carga horaria.** **Respuesta de Gabriel (30-oct-2026):** campo nuevo "carga horaria" (horas) en cada curso y en cada carrera, que sale solo en el certificado. Lo implementa [[Fase 21.7 - Carga horaria en cursos y carreras]].

## Referencia visual: certificado de ejemplo

Certificado de ejemplo que mostró Gabriel (A4 horizontal, fondo de página completa, impreso a color en hoja blanca). Es solo referencia de diseño; la marca de su emisor no se reproduce (ver la regla de arriba).

| # | Elemento del ejemplo | Campo en el sistema |
|---|---|---|
| 1 | Título "CERTIFICADO DE APROBACIÓN" | Texto fijo de la plantilla (título editable) |
| 2 | Texto de apertura | Cuerpo con marcadores de la plantilla |
| 3 | Nombre del alumno en mayúsculas, `APELLIDO, NOMBRE`, y DNI con puntos | `{{alumno}}` (mayúsculas, apellido primero) y `{{dni}}` (con puntos) |
| 4 | "ha aprobado la Capacitación en:" + nombre del curso | Texto fijo + `{{curso}}` (en carreras, `{{carrera}}`) |
| 5 | "Con una duración de N horas" | `{{cargaHoraria}}` (campo `durationHours`, fase 21.7) |
| 6 | "Dictada y Evaluada por el Centro Asociado:" + nombre del instituto | Texto fijo + `{{institucion}}` |
| 7 | "Se extiende el presente certificado a los D días del mes M del año A" | `{{fechaEmision}}` desglosada (día, mes en letras, año) |
| 8 | "REG. DE CERTIF. N°: NNNNNNN/AAAA" | `{{numeroRegistro}}` (pregunta 13; ejemplo real `0113496/2026`) |
| 9 | Bloque de QR con el rótulo "QR de validación de autenticidad" | QR vectorial de 21.1 + rótulo fijo; el código `{{codigo}}` debajo |
| 10 | Dos firmantes con línea, firma escaneada, nombre y cargo | Firmantes de la plantilla (pregunta 14) |
| 11 | Sello opcional (en el ejemplo, un sello ISO de la Cámara) | Imagen opcional del instituto en la plantilla; **no** el sello de la Cámara |
| 12 | Leyenda al pie "Certificado emitido en el marco de la educación no formal, según datos suministrados por el Centro Asociado" | Texto fijo editable; **a confirmar** si el instituto quiere una leyenda propia equivalente (pregunta 17) |
| 13 | Fondo de página completa en A4 horizontal | Fondo PDF vectorial de la plantilla (pregunta 15) |

## Preguntas para Gabriel`) y se agregó el sistema de plantillas (fases 21.5, 21.6, 21.F4, 21.F5); rutas relativas a `backend/src/main/java/com/red_escuela/backend/`. **Actualización 30-oct-2026:** Gabriel respondió las preguntas 13 a 16 y dos preguntas nuevas (quién emite, carga horaria); se agregó la fase 21.7 y la sección `## Referencia visual: certificado de ejemplo`.

## Tabla de fases (orden de dependencia)

| Fase | Contenido | ~tokens | Documento |
|---|---|---|---|
| 21.1 | Dominio del certificado, código, snapshot, PDF con QR (render de una definición de plantilla; en esta fase la integrada), almacén de archivos y emisión individual por staff | 100k | [[Fase 21.1 - Dominio, PDF con QR y emisión individual]] |
| 21.2 | Endpoint público de verificación, rate limit, anti-enumeración, matriz de autorización | 70k | [[Fase 21.2 - Verificación pública]] |
| 21.3 | Egresados elegibles (carreras y cursos), vista previa, emisión en lote, idempotencia | 80k | [[Fase 21.3 - Egresados elegibles, vista previa y lote]] |
| 21.4 | Revocación y reemisión, notificación al alumno, API "Mis certificados" | 75k | [[Fase 21.4 - Revocación, reemisión, aviso y Mis certificados]] |
| 21.5 | Plantillas: modelo versionado e inmutable, imágenes (fondo, logo, sellos, firmas) en almacenamiento, API de plantillas y resolución por tipo y override | 95k | [[Fase 21.5 - Plantillas, versionado e imágenes]] |
| 21.6 | Render con marcadores y ajuste de líneas, número de registro, vista previa en PNG/PDF y uso de la plantilla vigente en la emisión | 90k | [[Fase 21.6 - Render con marcadores y vista previa]] |
| 21.7 | Carga horaria (`durationHours`) en cursos y carreras: migración, entidades, DTOs, formularios de curso y carrera del front, y marcador `{{cargaHoraria}}` | 60k | [[Fase 21.7 - Carga horaria en cursos y carreras]] |
| 21.F1 | Front: página pública `/verificar/:code` | 60k | [[Fase 21.F1 - Front página pública de verificación]] |
| 21.F2 | Front: pantalla de staff "Certificados de egreso" | 90k | [[Fase 21.F2 - Front pantalla de staff]] |
| 21.F3 | Front: "Mis certificados" del alumno | 50k | [[Fase 21.F3 - Front Mis certificados]] |
| 21.F4 | Front: plantillas, lista por tipo y overrides, subida de fondo/logo/sellos/firmas, firmantes y formato | 85k | [[Fase 21.F4 - Front plantillas, imágenes y firmantes]] |
| 21.F5 | Front: editor del texto con marcadores, posicionamiento y vista previa en vivo | 85k | [[Fase 21.F5 - Front editor de texto y vista previa en vivo]] |

Dependencias: 21.7 → 21.1 (el snapshot lee `durationHours`) y 21.7 → 21.5/21.6 (el marcador `{{cargaHoraria}}`); 21.1 → 21.2 → 21.F1; 21.1 → 21.3 → 21.F2; 21.1 + 21.2 → 21.4 → 21.F3; 21.1 → 21.5 → 21.6 (21.3 y 21.4 usan la plantilla vigente a través del resolver de 21.1: funcionan con la integrada y pasan a la editable al mergear 21.5/21.6); 21.5 → 21.F4; 21.6 + 21.F4 → 21.F5. Los tamaños son ≤100k por paquete. **Tamaño total: ~940k tokens en 12 paquetes** (880k de antes más 60k de 21.7). 21.7 va primero en el orden de implementación. Todos los fronts esperan el mockup aprobado (lista abajo: M1 a M9) y el DoR de Gabriel; el backend de 21.1 y 21.2 puede empezar sin mockups.

## Contexto verificado (qué existe hoy)

- `graduation/service/CertificateService.java`: `issueRegularCertificate` y `issueApprovedSubjectsCertificate` generan el PDF **al vuelo** con PDFBox (`Standard14Fonts` Helvetica) y guardan solo un `CertificateIssuance` (tipo, inscripción, fecha, quién). No guardan el PDF ni tienen código. Exigen matrícula al día vía `EnrollmentFeeRequirementService` (alcance `CERTIFICATE`).
- `graduation/entity/CertificateType.java`: `REGULAR_STUDENT`, `APPROVED_SUBJECTS`. **No se reutiliza**: el certificado de egreso es otro agregado (ver 21.1).
- `graduation/controller/MeCertificateController.java`: `/me/program-enrollments/{id}/certificates/regular|approved-subjects`, solo para carreras.
- Egreso de **carrera**: `GraduationRequest` (estados hasta `ADMIN_VERIFIED` y `APPROVED`); `ApproveGraduationRequestService` verifica elegibilidad (`calculateProgress(...).elegibleParaCompletar()`) y deuda (`invoiceQueryService.hasDebt(studentId)`), llama `ProgramEnrollment.complete(...)` (estado `COMPLETED`, `completionDate`) y publica `GraduationRequestApprovedEvent` (en el paquete `notification`).
- Egreso de **curso**: **no existe trámite ni estado "completado"**. `CourseEnrollment` solo pasa a `WITHDRAWN` o `WAITLIST_EXPIRED` (`enrollment/entity/CourseEnrollment.java`, `CourseWaitlistExpiration.java:28`); ningún código lo marca `APPROVED`. Lo que existe: `CourseEnrollmentService.calculateProgress` (`enrollment/service/CourseEnrollmentService.java:277-292`: todos los módulos activos con una `CourseSubjectSectionEnrollment` `APPROVED`; **devuelve `true` también si el curso no tiene módulos activos**) y `EnrollmentLifecycleQuery.findCourseEnrollmentEndDate` (`enrollment/usecase/EnrollmentLifecycleQueryService.java:42-52`: la menor entre la fecha de cierre de la inscripción y el fin del término del curso).
- Rate limit: `identity/infrastructure/LoginRateLimiter.java` (Bucket4j `bucket4j-core 8.10.1` ya está en `pom.xml`, buckets por IP con `getRemoteAddr()` y desalojo por inactividad).
- Rutas públicas: `config/SecurityConfig.java:61-66` (`permitAll` por método y ruta).
- Archivos: `shared/storage/FileStorageService.java` (carpeta `app.uploads.directory`, rutas relativas, `readBytes`). No es un puerto.
- Dominio del instituto: `app.frontend.base-url` (`application.properties:90`).
- Matriz: `backend/src/test/resources/security/authorization-matrix.csv`, columnas `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,ownership,body`.
- `DeliveryCategory` (notificaciones por mail) solo tiene `COLLECTION_REMINDER`; no existe una categoría "académica" (ver preguntas).
- Último Flyway en `origin/develop`: V152; en `origin/master`: V110. Tomar el siguiente libre al abrir el PR.
- Módulos activables (Épica 19): no hay `@RequiresModule` en el código todavía.

## Decisiones técnicas del plan (confirmadas contra el código)

1. **No hay otra base ni otro servicio**: una tabla Postgres `graduation_certificate` en la base del instituto. Confirmada la propuesta de Gabriel.
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
2. **Código**: 16 caracteres aleatorios de `SecureRandom` en alfabeto Crockford base32 (sin `I L O U`), 80 bits, mostrado en grupos `XXXX-XXXX-XXXX-XXXX`; en la base se guarda sin guiones y en mayúsculas, con **índice único**. Con ≥12 caracteres no hay enumeración práctica; 16 deja margen y es legible al tipear.
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
3. **Snapshot JSONB** (nombre, tipo y número de documento, carrera/curso, nivel, fecha de egreso, firmante, institución, versión de plantilla), construido al emitir. Corrección a la propuesta: el snapshot **no alcanza** para la integridad si el PDF se regenera, porque PDFBox mete fecha de creación e ID aleatorio en el archivo y el hash cambiaría. Por eso:
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
4. **El PDF se guarda** en un puerto `CertificateFileStore` (adaptador sobre `FileStorageService`, carpeta `certificates/` del volumen). Motivo: un certificado emitido es un documento legal; si cambia la plantilla, el emitido no debe cambiar; el hash SHA-256 se calcula sobre los bytes guardados y se revalida al descargar. **Respaldo**: si falta el archivo, se regenera desde el snapshot con la versión de plantilla guardada (inmutable, ver `## Sistema de plantillas`), se loguea `WARN` y se actualiza el hash (el snapshot sigue siendo la fuente de verdad del contenido). Riesgo: el volumen tiene que estar en el backup de cada instituto (se anota en la Épica 19, tema backups).
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
   Default final de la spec con el sistema de plantillas: el firmante y el logo viven en la plantilla (dos firmantes con nombre, cargo y firma escaneada; logo como imagen posicionada) y los sube el director; ya no se agregan campos a `Institution`.
5. **Estado**: `VALID` / `REVOKED` (decisión de Gabriel del 29-oct, pregunta 1). Idempotencia con **índice único parcial** por inscripción donde `status = 'VALID'`.
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
6. **Dos orígenes de egreso** detrás de una misma interfaz (Strategy): carrera (`ProgramEnrollment` `COMPLETED`) y curso terminado. No se crea ningún estado nuevo en `CourseEnrollment`.
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
7. **Deuda**: un puerto `GraduationDebtCheck` en `graduation`, con el adaptador real sobre `InvoiceQueryService.hasDebt` y el adaptador "módulo apagado" (siempre sin deuda) según [[Épica 19 - Venta multi-instituto]] ("el egreso no verifica deuda"). Ubicación del puerto y del adaptador según `docs/context/modules.md` (leerlo al implementar). Coherente con D-038: una cuota impaga bloquea el egreso.
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
8. **Matrícula (D-013, D-015)**: el certificado de egreso **no** llama a `EnrollmentFeeRequirementService`: a los egresados no se les exige matrícula para un certificado.
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
9. **Dependencia nueva**: `com.google.zxing:core` (Apache-2.0, sin dependencias transitivas), versión fija con más de 2 semanas de antigüedad (3.5.3 o la última estable al implementar). Se dibuja el `BitMatrix` como rectángulos vectoriales directo en PDFBox, así que **no** hace falta `zxing:javase` ni `BufferedImage`. Pasa por la auditoría de [[Fase Q11 - Auditoría de dependencias]]: el PR que toca `backend/pom.xml` dispara el job `dependency-check` (falla con CVSS ≥ 7) y corre en local `./mvnw -P security org.owasp:dependency-check-maven:check` antes de abrir el PR; sin supresiones.
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
10. **Fuente tipográfica**: Helvetica estándar de PDFBox solo cubre WinAnsi y `showText` lanza `IllegalArgumentException` con caracteres fuera (nombres con caracteres no latinos). El certificado embebe una fuente OFL (Noto Sans) como recurso del backend, cargada con `PDType0Font.load`. No es una dependencia Maven. Con el sistema de plantillas, la fuente la elige la plantilla entre las embebidas (pregunta 15).

## Convenciones compartidas

- **Rama base** `origin/develop` recién fetcheado; rama propia por fase (`feat/certificados-egreso-21-N-<nombre>`), PR contra `develop` con `--base develop`; CI local completo antes del PR; el merge lo hace Gabriel.
- **Idioma**: identificadores y nombres de tests en inglés; textos al usuario en castellano; **cero comentarios y cero javadoc**.
- **Estructura**: package-by-feature + Use Case (`docs/context/backend.md`); paquete `graduation`, subpaquete `certificate` (`entity`, `repository`, `usecase`, `controller`, `dto`, `exception`, `pdf`, `port`). Puertos en `graduation.certificate.port`.
- **Autorización** (decisión 29-oct, pregunta 6): listar, vista previa y emitir: `ADMINISTRATIVO` y `DIRECTOR`; revocar y reemitir: `DIRECTOR`; alumno: solo los suyos (ownership `graduation-certificate`); verificación pública: anónimo; **plantillas** (crear, editar, subir imágenes y firmas, publicar, vista previa de borrador): solo `DIRECTOR`.
- **Errores**: 400/409 con `{ "code": "..." }` derivado del nombre de la excepción.
- **Fechas**: `Clock` inyectado, nunca `LocalDateTime.now()` directo. La fecha de egreso es `LocalDate`.
- **Matriz de autorización**: toda ruta nueva trae su fila en `authorization-matrix.csv` en el mismo PR.
- **Identidad visual**: Vidrio Líquido 2.0 en las pantallas; el PDF es un documento imprimible, con su propio diseño sobrio (ver "Diseño del PDF").

## Modelo (cross-fase)

```
graduation_certificate
  id, version
  code            varchar(16) UNIQUE NOT NULL
  kind            PROGRAM | COURSE
  program_enrollment_id  NULL  FK       -- exactamente una de las dos (CHECK)
  course_enrollment_id   NULL  FK
  status          VALID | REVOKED
  graduation_date date NOT NULL
  issued_at, issued_by_id
  snapshot        jsonb NOT NULL
  template_version int NOT NULL         -- 1 = integrada (21.1)
  template_version_id NULL FK certificate_template_version   -- 21.5; NULL = integrada
  registry_number varchar NULL          -- 21.6, formato NNNNNNN/AAAA, UNIQUE (kind, año, número)
  pdf_sha256      char(64) NOT NULL
  pdf_path        varchar NOT NULL
  revoked_at, revoked_by_id, revocation_reason (500)
  replaced_by_id  NULL FK self
UNIQUE INDEX (program_enrollment_id) WHERE status = 'VALID'
UNIQUE INDEX (course_enrollment_id)  WHERE status = 'VALID'
```

Ciclo de vida: `VALID --revoke--> REVOKED`; `reissue` = revocar el vigente y crear uno `VALID` nuevo con código nuevo (`replaced_by_id` apunta al nuevo). Un certificado `REVOKED` nunca vuelve a `VALID`.

## Sistema de plantillas (pedido de Gabriel, 28-oct; cross-fase)

Cada instituto tiene **plantillas de certificado** editables y versionadas. Detalle en [[Fase 21.5 - Plantillas, versionado e imágenes]] (modelo y API) y [[Fase 21.6 - Render con marcadores y vista previa]] (render).

**Composición de una plantilla (versión):** fondo (imagen o PDF de una página completa que sube el instituto: marco, membrete, marca de agua); logo y sellos como imágenes con posición y tamaño; cuerpo de texto con marcadores; dos firmantes (nombre, cargo y firma escaneada; pregunta 14); posición del QR y del código; formato (A4 vertical u horizontal).

**Marcadores:** `{{alumno}}` (formato `APELLIDO, NOMBRE`), `{{dni}}` (con puntos), `{{carrera}}` (solo plantillas de carrera), `{{curso}}` (solo de curso), `{{cargaHoraria}}` (horas de `durationHours`; si el curso o la carrera no tiene el dato, la emisión se rechaza o el marcador queda vacío según 21.7), `{{fechaEgreso}}`, `{{año}}`, `{{institucion}}`, `{{fechaEmision}}`, `{{codigo}}` y `{{numeroRegistro}}` (formato `NNNNNNN/AAAA`; pregunta 13). Los marcadores `{{libro}}` y `{{folio}}` se **eliminan**: el ejemplo no los lleva. Un marcador desconocido o mal usado se rechaza al guardar.

**Alcance:** una plantilla por tipo (carrera / curso) y override opcional por carrera o curso. Resolución: override del título si existe y está publicado; si no, la del tipo; si no, la integrada.

**Versionado e inmutabilidad:** un borrador se edita libremente; al **publicar** pasa a inmutable (cualquier cambio crea un borrador nuevo de la misma plantilla); solo las publicadas se usan para emitir, así que toda versión usada es inmutable. Una versión referenciada por un certificado nunca se borra (solo se archiva) y sus imágenes tampoco: son lo que permite regenerar el PDF idéntico.

**Render:** fondo + campos superpuestos con PDFBox (reutiliza `CertificateService`/PDFBox del paquete `graduation`), con un helper de ajuste de líneas. **No** HTML-a-PDF: no agrega navegador headless ni dependencias, el resultado es determinista, el QR sigue siendo vectorial y la posición de cada campo es explícita en milímetros. Recomendación hecha a Gabriel y no objetada. El fondo PDF se importa como formulario (`LayerUtility`), conservando su calidad vectorial.

**Snapshot:** el certificado guarda la referencia a la versión de plantilla usada (`template_version_id`, o `builtin:1`) y los valores ya resueltos de los marcadores; el texto con marcadores vive en la versión inmutable.

**Seguridad de imágenes:** las firmas escaneadas son sensibles. Se guardan en una carpeta privada (`certificate-assets/private/`), no tienen ningún endpoint de lectura ni URL pública, las sube solo el `DIRECTOR` y el único consumidor es el render que las estampa en el PDF. Los demás archivos (fondo, logo, sellos) tampoco se sirven por URL: el editor los ve a través de la vista previa renderizada. Se validan por contenido (no solo por `Content-Type`), con topes de tamaño, y se rechaza SVG.

**Fuera de alcance:** **firma digital con validez legal** (certificado digital, sello de tiempo, PAdES). Queda como paquete futuro, sin investigar ni estimar; la firma escaneada es solo una imagen.

## Proceso de emisión (cross-fase)

1. Un egreso queda **elegible**: carrera `COMPLETED` (el trámite ya verificó deuda y plan), o curso terminado (fin del término del curso alcanzado según `findCourseEnrollmentEndDate`, inscripción no `WITHDRAWN`/`WAITLISTED`/`WAITLIST_EXPIRED`, `calculateProgress` en `true` **y al menos un módulo activo**, sin deuda).
2. Staff abre "Certificados de egreso", filtra, ve la **vista previa** (PDF con marca de agua "VISTA PREVIA", sin código ni registro) y emite **uno** o **varios** (lote).
3. Emitir: valida elegibilidad e idempotencia, crea snapshot, genera código, genera PDF con QR, guarda archivo, calcula hash, persiste, y publica el evento que avisa al alumno.
4. Un egreso con certificado `VALID` no emite otro: responde `ALREADY_ISSUED` (en lote) o 409 (individual). Para cambiar datos: reemitir (revoca y crea).
5. El alumno recibe un aviso, entra a "Mis certificados", descarga el PDF o copia el link `https://<dominio>/verificar/<código>`.
6. Cualquiera con el link o el QR ve la página pública.

## Privacidad de la página pública

Muestra: estado (Vigente / Revocado), nombre completo, **DNI enmascarado** (solo los últimos 3 caracteres: `•• ••• 234`; vale igual para otros tipos de documento), título (nombre de la carrera o curso y tipo), fecha de egreso, fecha de emisión, nombre del instituto y, si está revocado, la fecha de revocación. **No** muestra: motivo de revocación, domicilio, mail, teléfono, notas, quién emitió, ni el DNI completo. Respuestas con `Cache-Control: no-store` y `X-Robots-Tag: noindex, nofollow`. El PDF sí lleva el DNI completo (es el documento del alumno).

## Diseño del PDF integrado (cross-fase)

Es la plantilla integrada `BUILT_IN_V1` (21.1), usada hasta que el director publique una propia y como base del ejemplo del editor. A4 apaisado, margen 20 mm, fuente embebida. De arriba a abajo: nombre del instituto (centrado); título "Certificado de egreso"; "Se certifica que"; **nombre completo** (grande); documento completo (tipo y número); texto "ha completado y aprobado la carrera <nombre> (<nivel>)" o "el curso <nombre>"; fecha de egreso; lugar y fecha de emisión; pie izquierdo: firmante (nombre y cargo desde `app.certificate.default-signer-*`); pie derecho: **QR vectorial de 30 mm** con debajo el código `XXXX-XXXX-XXXX-XXXX` y la leyenda "Verificá este certificado escaneando el QR o ingresando en <URL>". Sin logo ni firma escaneada en la integrada: eso lo aportan las plantillas editables. Vista previa: mismo diseño con marca de agua diagonal y QR de ejemplo apuntando a `/verificar/EJEMPLO`.

## Mockups necesarios (M1 a M9; se hacen después, con `vidrio-liquido-mockup` + `ux-advisor`; Artifact)

| # | Mockup | Estados a cubrir |
|---|---|---|
| M1 | Página pública de verificación | Vigente, Revocado, código inexistente (mensaje neutro), demasiados intentos, móvil (se abre desde el QR) y modo oscuro |
| M2 | Staff: "Certificados de egreso" (tabs Carreras / Cursos) | Lista con filtros, selección en lote, columna de estado (Pendiente / Emitido / Revocado / Con deuda), vacío, resultado del lote por ítem |
| M3 | Staff: vista previa y diálogo de emisión | Vista previa del PDF, confirmación, error de elegibilidad |
| M4 | Staff: diálogo de revocar / reemitir | Motivo obligatorio, advertencia de que el código anterior queda inválido |
| M5 | Alumno: "Mis certificados" | Tarjeta por certificado, descargar, copiar link, vacío, revocado |
| M6 | Diseño del PDF integrado | Hoja A4 horizontal con el QR, a partir de la [[#Referencia visual: certificado de ejemplo]] (para aprobar el layout antes de codificar; puede fusionarse con M9 si el certificado real del instituto ya define el diseño) |
| M7 | Aviso en la campana del alumno | Ítem de notificación "Ya está disponible tu certificado" |
| M8 | Director: "Plantillas de certificado" (lista y datos) | Una por tipo (carrera / curso) más overrides, estados Borrador / Publicada / Archivada, subida de fondo, logo, sellos y firmas (con estado de carga y error de formato), dos firmantes, formato A4 vertical/horizontal, vacío |
| M9 | Director: editor de texto y vista previa en vivo | Cuerpo con inserción de marcadores, posicionamiento de logo, sellos, firmas, QR y código sobre la hoja, vista previa con datos de ejemplo, error de marcador inválido y de desborde de texto, publicar con confirmación (queda inmutable) |

## Preguntas para Gabriel

**Estado (30-oct-2026): las preguntas 1 a 16 están RESPONDIDAS** (1 a 12 el 29-oct con los defaults; 13 a 16 el 30-oct). El texto original se conserva. La 11 no se discutió específicamente: default aceptado, a verificar al desplegar. **Quedan abiertas solo las preguntas 17 y 18**, al final de esta sección.
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
1. **Revocación** (no la definiste): ¿confirmás el default? Estado `REVOKED` visible en la página pública (con fecha, sin motivo); reemitir crea código nuevo y el viejo queda revocado para siempre; el alumno sigue viendo el revocado en "Mis certificados" sin poder descargarlo. Subpregunta: ¿el motivo de revocación debe ser público? Default: no.
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
2. **Deuda en cursos**: default = la misma regla de la carrera (`hasDebt(studentId)`: cualquier cuota impaga del alumno bloquea, D-038). Alternativa: bloquear solo por deuda de **esa** inscripción (requiere una consulta nueva en billing). ¿Cuál?
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
3. **Fecha de egreso de un curso**: no hay un campo; default = fin del término del curso (`findCourseEnrollmentEndDate`), y la de una carrera = `completionDate` del egreso. ¿Está bien?
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
4. **Firmante y logo**: el `Institution` no tiene firmante ni logo. Default: dos campos nuevos (`certificateSignerName`, `certificateSignerTitle`) que carga el director; sin imagen de firma ni logo en la v1. ¿Querés logo y/o firma escaneada (agrega subir imagen y almacenarla)?
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
   Default final de la spec con el sistema de plantillas: el firmante y el logo viven en la plantilla (1 a 3 firmantes con nombre, cargo y firma escaneada opcional; logo como imagen posicionada) y los sube el director; ya no se agregan campos a `Institution`.
5. **Aviso al alumno**: default = notificación en la app (campana) solamente. "Categoría académica" no existe todavía en `DeliveryCategory` (solo `COLLECTION_REMINDER`); ¿querés además un mail, creando la categoría `ACADEMIC` y su preferencia de opt-out?
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
6. **Quién emite y revoca**: default = emite `ADMINISTRATIVO` y `DIRECTOR`; revoca/reemite solo `DIRECTOR`; `PRECEPTOR` no. ¿OK?
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
7. **Curso sin trámite**: default = el certificado de un curso lo emite staff directamente (no hay solicitud ni aprobación del director, como en la carrera) y no cambia el estado de la inscripción. ¿Querés que el director apruebe también los cursos?
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
8. **Cursos sin módulos activos**: `calculateProgress` los da por terminados; el default los **excluye** de la lista de elegibles (un curso vacío no certifica nada). ¿Confirmás?
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
9. **Vigencia**: default = los certificados no vencen. ¿Sí?
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
10. **Constancias existentes** (regular, materias aprobadas): default = fuera de alcance, siguen igual (sin código ni QR). ¿Querés llevarlas al mismo mecanismo después?
   **Respuesta de Gabriel (29-oct-2026):** acepta el default
11. **IP del cliente**: `LoginRateLimiter` usa `getRemoteAddr()`; detrás de un proxy inverso todos los pedidos parecerían de la misma IP. Hay que decidir (con la Épica 19, Docker/proxy) si se activa `server.forward-headers-strategy` confiando en el proxy del instituto. Hasta entonces el límite por IP es poco confiable en producción.
   **Respuesta:** default aceptado, a verificar al desplegar (no fue discutida específicamente)
12. **Descarga masiva**: default = no hay ZIP de PDFs del lote (se descargan de a uno). ¿Lo necesitás para imprimir?
   **Respuesta de Gabriel (29-oct-2026):** acepta el default

### Preguntas nuevas (sistema de plantillas, 29-oct)

Solo lo que no se puede decidir sin el certificado real del instituto. Ayuda para todas: pasar un certificado real (foto o PDF) de una carrera y de un curso.

13. **Número de registro, libro y folio**: ¿el certificado real lleva alguno? Si sí, ¿el número es correlativo por año o global? Recomendación: correlativo **por año** (`0001/2026`), con contadores separados para carreras y cursos, asignado al emitir, sin reutilizar números de certificados revocados; en una reemisión se **conserva** el número del original. Libro y folio como texto fijo de la plantilla (`{{libro}}`, `{{folio}}`), no automáticos.
    - (a) Sin número de registro (la plantilla no usa `{{registro}}`).
    - (b) Correlativo por año, separado carrera/curso (recomendada).
    - (c) Correlativo global continuo (un solo contador, nunca reinicia).
    **Respuesta de Gabriel (30-oct-2026):** correlativo por año con el formato del ejemplo `NNNNNNN/AAAA` (7 dígitos, barra, año; ejemplo real `0113496/2026`), separado para carreras y cursos, asignado por el sistema al emitir: una secuencia por año y tipo, sin saltos ni duplicados, con índice único. Consecuencias: el modo `GLOBAL` y los marcadores `{{libro}}` y `{{folio}}` se eliminan; el marcador es `{{numeroRegistro}}`; un número de certificado revocado no se reasigna. Una reemisión recibe número nuevo (el índice único impide repetir el del original, que queda revocado con el suyo): derivado de la respuesta, a revisar si Gabriel prefiere otra cosa.
14. **Cantidad de firmantes**: el modelo soporta 1 a 3 por plantilla; falta saber cuántos lleva el certificado real para fijar el valor inicial al crear una plantilla y el mockup M8. Recomendación: 2.
    - (a) 1 firmante (director).
    - (b) 2 firmantes (director y secretaría o representante legal; recomendada).
    - (c) 3 firmantes.
    **Respuesta de Gabriel (30-oct-2026):** DOS firmantes con firma escaneada, nombre y cargo, cargados una vez por el director en la plantilla (la plantilla exige exactamente dos).
15. **Tipografía y formato del fondo**: ¿cómo es el fondo del certificado real? Recomendación: fondo como **PDF de una página** A4 (vectorial, nítido al imprimir) o PNG a 300 dpi; tipografía Noto Sans con Noto Serif disponible para títulos y cuerpo (ambas OFL, embebidas).
    - (a) Fondo PDF vectorial de una página y tipografías embebidas Noto Sans y Noto Serif (recomendada).
    - (b) Fondo PNG o JPEG a 300 dpi y solo Noto Sans.
    - (c) Fuente propia del instituto subida como TTF (requiere licencia que permita embeberla y un paquete de validación extra; no recomendada).
    **Respuesta (30-oct-2026):** no se preguntó; default aceptado, inferido del ejemplo: es un diseño de página completa A4 horizontal. Queda la opción (a): fondo PDF vectorial de una página con Noto Sans y Noto Serif embebidas.
16. **Papel preimpreso**: ¿el instituto imprime sobre hojas ya impresas con marco, membrete o sello? Recomendación: el PDF guardado y verificable es siempre la hoja completa; si usan papel preimpreso, un indicador `fieldsOnly` en la plantilla agrega un botón "Descargar para papel preimpreso" que renderiza solo los campos variables (sin fondo, logo ni sellos), con posiciones calibradas contra una hoja de prueba.
    - (a) No usan papel preimpreso: solo la hoja completa (recomendada si no lo piden).
    - (b) Sí: agregar el modo `fieldsOnly` y una hoja de calibración (suma ~15k a 21.6).
    - (c) Sí, pero se imprime siempre la hoja completa sobre papel liso.
    **Respuesta (30-oct-2026):** no se preguntó; default aceptado, inferido del ejemplo, que se imprime a color en hoja blanca. Opción (a)/(c): solo hoja completa; no se implementa `fieldsOnly` ni hoja de calibración.

### Preguntas abiertas (30-oct)

17. **Leyenda al pie**: el ejemplo lleva "Certificado emitido en el marco de la educación no formal, según datos suministrados por el Centro Asociado". ¿El instituto quiere una leyenda propia equivalente? Default: texto fijo editable de la plantilla, vacío hasta que el director lo cargue.
18. **Sello opcional**: ¿el instituto usa un sello propio en el certificado? Default: imagen opcional de la plantilla (posición y tamaño en mm), sin sello por defecto.

## Preguntas de DoR por fase

Las preguntas 1 a 16 están resueltas (13 a 16 el 30-oct), salvo la 11, a verificar al desplegar (21.2). Las preguntas 17 (leyenda) y 18 (sello) no bloquean ninguna fase: son texto fijo e imagen opcional de la plantilla, cargables después. Todas las fases pueden empezar; 21.7 va primero.
