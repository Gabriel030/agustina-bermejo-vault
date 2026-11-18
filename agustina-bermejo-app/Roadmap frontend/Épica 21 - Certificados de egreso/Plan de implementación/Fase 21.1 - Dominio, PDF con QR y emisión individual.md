---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 21.1 — Dominio, PDF con QR y emisión individual

Parte de [[Plan de implementación - Certificados de egreso]] (leer "Convenciones compartidas", "Modelo", "Diseño del PDF"). ~100k tokens (tope). Actualizada el 29-oct: el PDF ya no es un layout fijo sino el render de una `CertificateTemplateDefinition`; en esta fase la definición es la plantilla **integrada** (`BUILT_IN_V1`); las plantillas editables por el instituto llegan en [[Fase 21.5 - Plantillas, versionado e imágenes]] y [[Fase 21.6 - Render con marcadores y vista previa]].

**Valor que entrega:** staff emite el certificado de egreso de **una** inscripción (carrera egresada o curso terminado) vía API y descarga un PDF con QR y código, guardado y con hash.

## 1. Depende de

- [[Fase 21.7 - Carga horaria en cursos y carreras]]: el snapshot lee `durationHours` de la carrera o el curso. Usa `ProgramEnrollment` (`COMPLETED`), `CourseEnrollment`, `Person`, `Institution` existentes.
- Deja sin resolver: las plantillas editables (21.5, 21.6), la página pública (21.2), listado y lote (21.3), revocación y aviso (21.4). El endpoint de descarga staff de esta fase sirve para probar el PDF antes de 21.F2.

## 2. Flujos (funcional)

- **F1** Staff pide emitir el certificado de la carrera de un alumno egresado. El sistema valida, genera y devuelve los datos del certificado (id, código, estado, link público). El PDF se descarga aparte.
- **F2** Igual para un curso terminado.
- **F3** Si ya hay uno `VALID` para esa inscripción: error 409 `GraduationCertificateAlreadyIssuedException`.
- **F4** Si la inscripción no es elegible: 409 `GraduationCertificateNotEligibleException` (motivo en el mensaje: no egresó, curso sin terminar, sin módulos, con deuda).

Criterios de aceptación:

- Dado un `ProgramEnrollment` `COMPLETED` sin deuda, cuando `ADMINISTRATIVO` emite, entonces se crea un certificado `VALID` con código de 16 caracteres único, `graduationDate = completionDate`, snapshot con nombre, documento completo, carrera, nivel, firmantes y referencia de plantilla (`builtin:1`), y el PDF guardado cuyo SHA-256 coincide con `pdf_sha256`.
- Dado un `CourseEnrollment` con término finalizado, todos los módulos activos aprobados y sin deuda, cuando se emite, entonces se crea con `kind = COURSE` y `graduationDate` = fin del término.
- Dado un egreso que ya tiene certificado `VALID`, cuando se emite de nuevo, entonces 409 y no se crea fila.
- Dos emisiones concurrentes del mismo egreso: una gana, la otra recibe 409 (índice único parcial).
- Dado un alumno con deuda, cuando se emite un curso, entonces 409 de no elegible. Con el módulo de facturación apagado no hay deuda y se emite.
- Dado un `ALUMNO` o `DOCENTE`, cuando llama los endpoints de staff, entonces 403.
- Dado el certificado emitido, cuando se edita el nombre de la carrera o el nombre de la persona, entonces el PDF descargado y el snapshot no cambian.
- Dado que el archivo del PDF fue borrado del volumen, cuando se descarga, entonces se regenera desde el snapshot, se actualiza el hash y se loguea `WARN`.
- No se llama a `EnrollmentFeeRequirementService` (D-015).

## 3. Patrones de diseño usados

- **Strategy** (`GraduationSource`, implementaciones `ProgramGraduationSource` y `CourseGraduationSource`): cada origen sabe verificar elegibilidad y aportar los datos del snapshot; el servicio de emisión no tiene `if (kind)`. Resuelve que carrera y curso tienen reglas distintas sin duplicar la emisión.
- **Ports & Adapters**: `CertificateFileStore` (adaptador sobre `FileStorageService`), `GraduationDebtCheck` (adaptador sobre `InvoiceQueryService`; adaptador "módulo apagado" de la Épica 19 como **Null Object**: siempre sin deuda). Desacopla `graduation` de billing y del disco.
- **Value Object** `CertificateCode` (genera, normaliza y formatea; igualdad por valor) y `CertificateSnapshot` (record inmutable serializado a JSONB).
- **Builder/Factory** `GraduationCertificate.issue(...)`: la entidad se crea ya válida (estado `VALID`, snapshot, hash); sin setters públicos. Entidad con `@Builder` + `@NoArgsConstructor` + `@AllArgsConstructor` según convención.
- **Use Case**: `IssueGraduationCertificateUseCase` / `...Service` (`@UseCase`).

## 4. Entidades, DTOs y endpoints

- `GraduationCertificate` (tabla del plan), `GraduationCertificateKind`, `GraduationCertificateStatus`.
- `CertificateSnapshot(holderFullName, documentTypeLabel, documentNumber, titleKind, titleName, programLevel, graduationDate, issuedOn, institutionName, signatories[name,title], templateRef)`.
- `CertificateTemplateDefinition` (record inmutable: formato de página, fondo opcional, elementos de imagen, cuerpo con marcadores, firmantes, posición del QR y del código) y el puerto `CertificateTemplateResolver` (`resolve(kind, titleId)`); en esta fase su único adaptador devuelve `BuiltInCertificateTemplate` (el diseño del plan, A4 apaisado, con un firmante tomado de las propiedades `app.certificate.default-signer-name` y `app.certificate.default-signer-title`). **Ya no se agregan columnas a `institution`** (decisión 29-oct: firmante y logo viven en la plantilla).
- DTO `GraduationCertificateResponse(id, code, kind, status, holderFullName, titleName, graduationDate, issuedAt, verificationUrl)`.
- `POST /graduation-certificates` body `{ kind, enrollmentId }` → 201 `GraduationCertificateResponse`.
- `GET /graduation-certificates/{id}/pdf` → `application/pdf` (attachment `certificado-egreso-<código>.pdf`). Valida hash; regenera si falta.
- Autorización: `ADMINISTRATIVO` y `DIRECTOR`. Filas de la matriz para ambos endpoints (ALUMNO/DOCENTE/PRECEPTOR `DENY`, anónimo `DENY`).
- `verificationUrl = app.frontend.base-url + "/verificar/" + código`.

## 5. Servicios de dominio

```
issue(kind, enrollmentId):
  source = sources.get(kind)
  source.requireEligible(enrollmentId)            // carrera/curso, sin matrícula, deuda vía GraduationDebtCheck
  data = source.snapshotData(enrollmentId)
  code = CertificateCode.generate(random)         // reintenta si choca el índice único
  pdf = CertificatePdfRenderer.render(snapshot, code, verificationUrl)
  path = fileStore.save(code, pdf)
  cert = GraduationCertificate.issue(kind, enrollmentRef, code, snapshot, sha256(pdf), path, now, issuer)
  repository.save(cert)           // DataIntegrityViolation por índice parcial -> AlreadyIssued
```

`CertificatePdfRenderer.render(definition, snapshot, code, verificationUrl)` (PDFBox + ZXing core `QRCodeWriter` con nivel de corrección `M`, dibujado como rectángulos), `QrMatrixFactory`. `templateVersion = 1` para la integrada; el resolver y la definición son la costura que usan 21.5 y 21.6.

## 6. Repositorios / excepciones

`GraduationCertificateRepository` (`findByCode`, `existsByProgramEnrollmentIdAndStatus`, `existsByCourseEnrollmentIdAndStatus`). Excepciones: `GraduationCertificateAlreadyIssuedException`, `GraduationCertificateNotEligibleException`, `GraduationCertificateNotFoundException`.

## 7. Migración (siguiente V libre en `origin/develop`, hoy V152)

Tabla `graduation_certificate` con los índices del plan, `CHECK ((program_enrollment_id IS NULL) <> (course_enrollment_id IS NULL))`. Dependencia nueva en `pom.xml`: `com.google.zxing:core` (Q11). Recurso `fonts/NotoSans-Regular.ttf` y `NotoSans-Bold.ttf` (OFL).

## 8. Observabilidad

`INFO` al emitir: `graduation_certificate_issued id, kind, enrollmentId, issuedBy` (sin DNI ni nombre). `WARN` al regenerar un PDF faltante o ante hash distinto. `ERROR` si falla la escritura del archivo (la transacción se revierte y se borra el archivo huérfano, como `fileCleanup.deleteIfRolledBack` en billing).

## 9. Tests

Unitarios: `CertificateCodeTest` (`generatedCodeHasSixteenCrockfordCharacters`, `normalizationIgnoresHyphensAndCase`, `ambiguousCharactersAreNeverGenerated`), `CertificateSnapshotTest` (`snapshotKeepsValuesAfterSourceChanges`), `CertificatePdfRendererTest` (`pdfContainsHolderNameAndCode`, `qrEncodesVerificationUrl` decodificando la matriz con ZXing, `nonLatinNameDoesNotFail`), `GraduationCertificateTest` (`issuedCertificateIsValid`), `ProgramGraduationSourceTest` (`notCompletedEnrollmentIsNotEligible`, `completedEnrollmentWithDebtIsNotEligible`), `CourseGraduationSourceTest` (`courseWithoutActiveModulesIsNotEligible`, `courseBeforeTermEndIsNotEligible`, `withdrawnEnrollmentIsNotEligible`).
Integración (Testcontainers): `IssueGraduationCertificateIntegrationTest` (`issuesProgramCertificateAndStoresPdfWithMatchingHash`, `secondIssueForSameEnrollmentFails`, `concurrentIssuesCreateOnlyOneValidCertificate`, `issuesCourseCertificateWithBillingDisabled`, `downloadRegeneratesMissingFile`, `editingProgramNameDoesNotChangeIssuedCertificate`). `AuthorizationMatrixTest` con las filas nuevas.

## 10. Verificación

- [ ] `./mvnw -P security org.owasp:dependency-check-maven:check` sin hallazgos nuevos; PR que toca `pom.xml` con el job `dependency-check` en verde.
- [ ] Abrir el PDF generado a mano y escanear el QR con un celular: apunta a `<base-url>/verificar/<código>`.
- [ ] CI local completo; fila de matriz presente.
- [x] DoR resuelto el 29-oct (preguntas 4 y 6 del plan: aceptado el default).
