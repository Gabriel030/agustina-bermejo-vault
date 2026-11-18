---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 21.4 — Revocación, reemisión, aviso al alumno y "Mis certificados"

Parte de [[Plan de implementación - Certificados de egreso]]. ~75k tokens. Decisión de Gabriel (29-oct): se aceptó el default de revocación (pregunta 1 del plan). La reemisión usa la plantilla **vigente** al reemitir; si falta el archivo, la regeneración usa la versión de plantilla guardada del certificado.

## 1. Depende de

[[Fase 21.1 - Dominio, PDF con QR y emisión individual]] y [[Fase 21.2 - Verificación pública]] (que ya muestra `REVOKED`). Completa lo que 21.2 dejó abierto: ahora existe la forma real de llegar a `REVOKED`.

**Valor:** el director revoca o reemite un certificado; la página pública lo refleja; el alumno recibe un aviso al emitirse y puede listar, descargar y compartir sus certificados.

## 2. Flujos (funcional)

- **Revocar**: `DIRECTOR` indica un motivo (obligatorio, hasta 500 caracteres). El certificado pasa a `REVOKED`; la página pública lo muestra revocado con la fecha, sin motivo.
- **Reemitir**: `DIRECTOR` indica motivo; en una sola operación se revoca el vigente y se crea uno nuevo con **código nuevo**, con snapshot recalculado desde los datos actuales (sirve para corregir un nombre mal cargado). El anterior apunta al nuevo con `replaced_by_id`. Si el vigente ya estaba revocado, reemitir solo crea el nuevo.
- **Aviso**: al emitir, el alumno recibe una notificación en la app: "Ya está disponible tu certificado de egreso: <título>".
- **Mis certificados**: el alumno lista los suyos (vigentes y revocados), descarga el PDF de los vigentes y obtiene el link de verificación.

Criterios de aceptación:

- Dado un certificado `VALID`, cuando `DIRECTOR` lo revoca con motivo, entonces pasa a `REVOKED` con `revokedAt`, `revokedBy` y motivo, y `GET /public/...` responde `REVOKED` sin el motivo.
- Dado un `REVOKED`, cuando se intenta revocar de nuevo o pasarlo a `VALID`, entonces 409.
- Dado un `VALID`, cuando se reemite, entonces el anterior queda `REVOKED` con `replacedById` = nuevo, el nuevo es `VALID` con código distinto y datos actuales, y ambos pasos ocurren en una sola transacción (si falla la generación, nada cambia).
- Dado un `ADMINISTRATIVO`, cuando intenta revocar o reemitir, entonces 403.
- Dado que se emite un certificado, entonces se crea una notificación `GRADUATION_CERTIFICATE_ISSUED` para el alumno **después del commit**, con `relatedEntityType = "GraduationCertificate"`; en un lote hay una por certificado emitido, ninguna por ítem fallido.
- Dado un alumno, cuando llama `GET /me/graduation-certificates`, entonces ve solo los suyos con estado; el PDF de uno ajeno responde 404 (ownership); el PDF de uno `REVOKED` responde 409 `GraduationCertificateRevokedException`.
- El alumno reemitido ve el nuevo vigente y el viejo como revocado.

## 3. Patrones de diseño usados

- **State** (liviano, dentro de la entidad): `GraduationCertificate.revoke(by, reason, at)` valida `VALID → REVOKED` y rechaza cualquier otra transición; `REVOKED` es terminal. Evita setters de estado sueltos.
- **Domain Event + Observer**: `GraduationCertificateIssuedEvent implements DomainNotificationEvent` (paquete `notification`, igual que `GraduationRequestApprovedEvent`) con listener que la publica después del commit; `graduation` no conoce el canal de entrega.
- **Use Case**: `RevokeGraduationCertificateUseCase`, `ReissueGraduationCertificateUseCase` (reutiliza el servicio de emisión de 21.1 en la misma transacción), `ListMyGraduationCertificatesUseCase`.
- **Ownership** como en `MeCertificateController.requireOwner`: un certificado ajeno responde 404 (no revela existencia).

## 4. Contrato

- `POST /graduation-certificates/{id}/revoke` body `{ reason }` → 200 `GraduationCertificateResponse`.
- `POST /graduation-certificates/{id}/reissue` body `{ reason }` → 201 con el certificado nuevo.
- `GET /me/graduation-certificates` → lista de `MyGraduationCertificateResponse(id, titleKind, titleName, graduationDate, issuedAt, status, verificationUrl)`.
- `GET /me/graduation-certificates/{id}/pdf` → PDF (solo `VALID`).
- Matriz: revocar y reemitir `DIRECTOR` `ALLOW`, resto `DENY`; rutas `/me/...` `ALUMNO` con ownership `graduation-certificate` (agregar la clave a `AuthorizationMatrixFixtures` y al set de ownership que use el test) y staff `DENY` salvo el criterio que se defina para ver como alumno (seguir el patrón de `/me/program-enrollments/{id}/certificates/*`, filas 189-190, donde DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR están `ALLOW` con ownership).
- `NotificationType.GRADUATION_CERTIFICATE_ISSUED` (nuevo valor; revisar si la columna es `varchar` o hay `CHECK`/enum en base y migrar si hace falta).

## 5. Servicios

```
revoke(id, reason): cert.revoke(director, reason, now); save
reissue(id, reason): old = find(id); if old.VALID old.revoke(...); new = issueService.issueFor(old.kind, old.enrollmentRef); old.replacedBy(new)
```

## 6. Repositorios / excepciones

`findByStudent` (join por inscripción de carrera o curso). `GraduationCertificateRevokedException`, `InvalidGraduationCertificateStateException`.

## 7. Migración

Solo si `notification.type` tiene restricción de valores. Si es necesario, una migración mínima; si no, ninguna.

## 8. Observabilidad

`INFO` `graduation_certificate_revoked id, by` y `graduation_certificate_reissued oldId, newId, by` (el motivo no se loguea: puede contener datos personales). Contador `certificate.revocations`.

## 9. Tests

Unitarios: `GraduationCertificateTest` (`revokedCertificateCannotBeRevokedAgain`, `revokedCertificateNeverBecomesValid`, `revokeRequiresReason`).
Integración: `RevokeGraduationCertificateIntegrationTest` (`publicPageShowsRevokedAfterRevocation`, `administrativeCannotRevoke`), `ReissueGraduationCertificateIntegrationTest` (`reissueCreatesNewCodeAndLinksOld`, `reissueIsAtomicWhenPdfGenerationFails`, `reissueUsesCurrentPersonData`, `oldCodeStaysRevoked`), `GraduationCertificateNotificationIntegrationTest` (`issuingNotifiesStudentAfterCommit`, `failedBatchItemDoesNotNotify`), `MyGraduationCertificatesIntegrationTest` (`listsOnlyOwnCertificates`, `foreignCertificatePdfReturnsNotFound`, `revokedPdfReturnsConflict`). Matriz.

## 10. Verificación

- [ ] Flujo completo a mano: emitir → ver aviso → revocar → página pública revocada → reemitir → código nuevo vigente.
- [ ] CI local completo.
- [x] DoR resuelto el 29-oct (preguntas 1 y 5: aceptado el default).
