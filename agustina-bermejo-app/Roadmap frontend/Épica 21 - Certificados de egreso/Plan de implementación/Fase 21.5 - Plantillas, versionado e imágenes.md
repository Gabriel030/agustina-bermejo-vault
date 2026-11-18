---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 21.5 — Plantillas: modelo versionado, imágenes y API

Parte de [[Plan de implementación - Certificados de egreso]] (leer "Convenciones compartidas", "Sistema de plantillas" y "Modelo"). ~95k tokens.

**Valor que entrega:** el director crea plantillas de certificado (por tipo y con override por carrera o curso), sube fondo, logo, sellos y firmas, define firmantes, formato y posiciones, guarda borradores y publica versiones inmutables; el resolver ya devuelve la plantilla publicada. El render con marcadores y la vista previa son de [[Fase 21.6 - Render con marcadores y vista previa]]; hasta que 21.6 se mergee, publicar es posible pero el render sigue usando la integrada.

## 1. Depende de

- [[Fase 21.1 - Dominio, PDF con QR y emisión individual]]: `CertificateTemplateDefinition`, `CertificateTemplateResolver` (hoy con un único adaptador, la integrada) y `CertificateFileStore`.
- Deja sin resolver: el texto con marcadores se **guarda** acá como texto sin validar; la validación de marcadores, el ajuste de líneas, el número de registro y la vista previa son de 21.6.

## 2. Flujos (funcional)

- **F1** El director crea la plantilla de "Carrera" (o "Curso"): queda un borrador vacío con formato A4 horizontal.
- **F2** Crea un override para una carrera o un curso concreto, partiendo de una copia de la plantilla del tipo.
- **F3** Sube fondo (PNG, JPEG o PDF de una página), logo, sellos y firmas; los coloca (posición y tamaño en milímetros); carga de dos firmantes (nombre, cargo, firma escaneada).
- **F4** Publica el borrador: pasa a inmutable. Para cambiar algo crea un borrador nuevo desde la última versión publicada.
- **F5** Archiva una versión: deja de usarse para emitir pero no se borra si hay certificados que la usan.

Criterios de aceptación:

- Dado un `DIRECTOR`, cuando crea la plantilla de tipo carrera por primera vez, entonces se crea con una versión borrador número 1; una segunda plantilla de tipo carrera sin override devuelve 409.
- Dado un borrador, cuando se edita cualquier campo, entonces se guarda; dada una versión publicada, cuando se intenta editar, entonces 409 `CertificateTemplateVersionPublishedException`.
- Dada una versión publicada, cuando se crea un borrador nuevo, entonces copia contenido, elementos y firmantes, reutiliza los mismos assets por referencia y suma 1 al número de versión.
- Dada una versión usada por al menos un certificado, cuando se intenta borrar, entonces 409; se puede archivar.
- Dado un archivo subido, cuando el contenido real no es PNG/JPEG (o PDF de una página para el fondo), o el PDF tiene más de una página, JavaScript o archivos adjuntos, o es SVG, o supera el tope (imágenes 5 MB, fondo 10 MB), entonces 400 con código `CertificateAssetInvalidException`.
- Dado un fondo cuya relación de aspecto difiere más de 1 % del formato elegido (A4), entonces 400 `CertificateBackgroundFormatMismatchException`.
- Dada una firma subida, cuando cualquier rol llama a cualquier endpoint, entonces no existe ruta que devuelva sus bytes; el archivo queda en `certificate-assets/private/`.
- Dado un `ADMINISTRATIVO`, `PRECEPTOR`, `DOCENTE`, `ALUMNO` o anónimo, cuando llama a cualquier endpoint de plantillas, entonces 403 o 401 según la matriz.
- Dadas un override publicado para una carrera y la plantilla del tipo publicada, cuando se resuelve para esa carrera, entonces gana el override; sin override, el tipo; sin ninguna, la integrada.
- Dadas dos subidas del mismo archivo, entonces se reutiliza el asset (mismo SHA-256), sin duplicar bytes.

## 3. Patrones de diseño usados

- **Aggregate con versiones inmutables**: `CertificateTemplate` (raíz: tipo, alcance, override) y `CertificateTemplateVersion` (estado `DRAFT`/`PUBLISHED`/`ARCHIVED`); `publish()` congela y las mutaciones sobre `PUBLISHED` lanzan excepción. Resuelve la regla "inmutable una vez usada" sin lógica dispersa en servicios.
- **Memento por copia** (`CertificateTemplateVersion.copyAsDraft()`): editar es crear un borrador nuevo desde la versión congelada.
- **Strategy en el resolver**: `CertificateTemplateResolver` gana el adaptador `PersistedCertificateTemplateResolver` (override, tipo, integrada como último recurso); reemplaza al de 21.1 sin tocar el emisor.
- **Ports & Adapters**: se reutiliza `CertificateFileStore` (21.1) con una segunda zona (`CertificateAssetStore`, mismo adaptador sobre `FileStorageService`) para assets; las firmas van a la carpeta privada.
- **Value Object** `Millimeters` (posición y tamaño no negativos) y `StoredAsset` (id, tipo, SHA-256, tamaño); igualdad por valor.
- **Use Case** por operación (`@UseCase`), como en el resto de `graduation.certificate`.

## 4. Entidades, DTOs y endpoints

Entidades (`graduation.certificate.template.*`):

```
certificate_template
  id, version
  kind            PROGRAM | COURSE
  scope           KIND_DEFAULT | OVERRIDE
  program_id NULL / course_id NULL   -- CHECK según scope
  created_at, created_by_id
  UNIQUE (kind) WHERE scope = 'KIND_DEFAULT'
  UNIQUE (program_id), UNIQUE (course_id)

certificate_template_version
  id, version, template_id FK, version_number int, UNIQUE (template_id, version_number)
  status          DRAFT | PUBLISHED | ARCHIVED
  page_format     A4_PORTRAIT | A4_LANDSCAPE
  background_asset_id NULL FK
  body_text       text NOT NULL DEFAULT ''
  body_box_x_mm, body_box_y_mm, body_box_width_mm, body_box_height_mm
  body_font       NOTO_SANS | NOTO_SERIF   -- pregunta 15 (default aceptado)
  body_font_size_pt, body_font_min_size_pt
  title_text      varchar(120)
  qr_x_mm, qr_y_mm, qr_size_mm
  code_x_mm, code_y_mm
  registry_mode   NONE | PER_YEAR     -- pregunta 13 (respondida); sin efecto hasta 21.6
  published_at NULL, published_by_id NULL

certificate_template_element        -- logo y sellos
  id, version_id FK, type LOGO | STAMP, asset_id FK, x_mm, y_mm, width_mm, height_mm, z_order

certificate_template_signatory      -- exactamente 2 por versión (pregunta 14)
  id, version_id FK, position 1..3 (UNIQUE con version_id), name varchar(120), title varchar(120),
  signature_asset_id NULL FK, x_mm, y_mm, width_mm, height_mm

certificate_asset
  id, kind BACKGROUND | LOGO | STAMP | SIGNATURE, content_type, size_bytes,
  sha256 char(64) UNIQUE, path varchar, uploaded_by_id, uploaded_at
```

`graduation_certificate` gana `template_version_id` (FK nullable; `NULL` = integrada).

Endpoints, todos `DIRECTOR` (filas de matriz, ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO `DENY`, anónimo `DENY`):

| Método y ruta | Efecto |
|---|---|
| `GET /certificate-templates` | Lista plantillas con versión publicada y borrador vigentes |
| `POST /certificate-templates` | Crea plantilla (`kind`, `scope`, `programId`/`courseId` si override) con borrador 1 |
| `GET /certificate-templates/{id}/versions/{versionId}` | Detalle completo de la versión |
| `PUT /certificate-templates/{id}/versions/{versionId}` | Actualiza un borrador (formato, texto, posiciones, firmantes, elementos) |
| `POST /certificate-templates/{id}/versions` | Crea borrador nuevo desde la última publicada |
| `POST /certificate-templates/{id}/versions/{versionId}/publish` | Publica (inmutable) |
| `POST /certificate-templates/{id}/versions/{versionId}/archive` | Archiva |
| `DELETE /certificate-templates/{id}/versions/{versionId}` | Solo borradores sin uso |
| `POST /certificate-assets` (multipart `kind`, `file`) | Sube y devuelve `{ assetId, kind, sha256 }`; la respuesta nunca incluye ruta ni URL de lectura |

DTO de versión: `CertificateTemplateVersionResponse(id, versionNumber, status, pageFormat, backgroundAssetId, bodyText, bodyBox, elements[], signatories[], qr, code, registryMode, ...)`; de las firmas solo `hasSignature` y `signatureAssetId`.

## 5. Servicios de dominio

```
publish(versionId):
  v = repo.get(versionId); v.requireDraft()
  v.requireSignatoriesBetween(1, 3); v.requireElementsInsidePage(); v.requireQrInsidePage()
  v.publish(now, actor)

copyAsDraft(templateId):
  last = repo.findLastPublished(templateId); requireNoOpenDraft(templateId)
  return repo.save(last.copyAsDraft())

uploadAsset(kind, bytes):
  validator.validate(kind, bytes)        // magic bytes, ImageIO, PDFBox (1 página, sin JS/adjuntos), tope, sin SVG
  sha = sha256(bytes); return assets.findBySha(sha) ?: store(kind, bytes)   // SIGNATURE -> private/
```

## 6. Repositorios / excepciones

`CertificateTemplateRepository`, `CertificateTemplateVersionRepository` (`findLastPublished`, `existsUsedByCertificate`), `CertificateAssetRepository` (`findBySha256`). Excepciones: `CertificateTemplateVersionPublishedException`, `CertificateTemplateInUseException`, `CertificateAssetInvalidException`, `CertificateBackgroundFormatMismatchException`, `CertificateTemplateAlreadyExistsException`, `CertificateTemplateNotFoundException`.

## 7. Migración

Siguiente V libre en `origin/develop` y `origin/master` al abrir el PR (las dos tablas de 21.1 y esta deben respetar el orden). DDL de las cinco tablas de arriba más `ALTER TABLE graduation_certificate ADD COLUMN template_version_id`. Propiedades `certificate.asset.max-image-bytes` (5 MB) y `certificate.asset.max-background-bytes` (10 MB).

## 8. Observabilidad

`INFO` `certificate_template_published templateId, versionId, by`; `INFO` `certificate_asset_uploaded kind, sha256, sizeBytes, by` (sin nombre de archivo del usuario); `WARN` `certificate_asset_rejected kind, reason`. Las firmas nunca se loguean con ruta ni contenido.

## 9. Tests

Unitarios: `CertificateTemplateVersionTest` (`publishedVersionRejectsEdits`, `copyAsDraftKeepsContentAndIncrementsNumber`, `publishRequiresAtLeastOneSignatory`, `publishRejectsMoreThanThreeSignatories`, `elementOutsidePageIsRejected`), `CertificateAssetValidatorTest` (`svgIsRejected`, `pdfWithTwoPagesIsRejectedAsBackground`, `pdfWithJavascriptIsRejected`, `declaredPngWithJpegBytesIsAcceptedByRealType`, `oversizedImageIsRejected`, `backgroundWithWrongAspectRatioIsRejected`), `PersistedCertificateTemplateResolverTest` (`overrideWinsOverKindDefault`, `kindDefaultWinsOverBuiltIn`, `builtInUsedWhenNothingPublished`, `draftIsNeverResolved`).
Integración (Testcontainers): `CertificateTemplateIntegrationTest` (`directorCreatesPublishesAndCopiesTemplate`, `secondKindDefaultTemplateFails`, `versionUsedByCertificateCannotBeDeleted`, `sameFileUploadedTwiceIsStoredOnce`, `signatureFileIsStoredInPrivateFolder`, `noEndpointReturnsSignatureBytes`), `AuthorizationMatrixTest` con las filas nuevas.

## 10. Verificación

- [ ] CI local completo; filas de matriz presentes para los 9 endpoints.
- [ ] Subir a mano un SVG, un PDF de dos páginas y un `.exe` renombrado a `.png`: los tres rechazados.
- [ ] Verificar en disco que la firma quedó en `certificate-assets/private/` y que ninguna ruta HTTP la sirve.
- [ ] Respaldo del volumen incluye `certificate-assets/` (anotar en la Épica 19, backups).
- [ ] Mockup M8 aprobado antes de F4 (no bloquea esta fase).
