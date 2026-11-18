---
proyecto: agustina-bermejo-app
tipo: spec funcional + técnica (pantalla + endpoints faltantes)
estado: borrador para revisión de Gabriel (14-nov-2026); no codificar sin mockup aprobado
fecha: 2026-11-14
---

# Spec 3 — Certificado de egreso: emisión por personal y descarga del alumno

Parte de [[Specs de implementación (14-nov) - Resumen]].

## 1. Estado verificado (corrige el supuesto del inventario)
- Existen `POST /graduation-certificates` (emitir; `kind: PROGRAM|COURSE`, `enrollmentId`; 201 `GraduationCertificateResponse` con `code`, `verificationUrl`, `status`) y `GET /graduation-certificates/{id}/pdf` (PDF con QR). **Ambos son solo `ADMINISTRATIVO`/`DIRECTOR`** (`GraduationCertificateController.java`).
- La emisión es **manual**: nadie llama a `GraduationCertificateIssuer.issue` salvo ese controller (`git grep`); no se emite al aprobar el egreso. Falla si no es elegible (`GraduationCertificateNotEligibleException`) o ya existe uno `VALID` (`AlreadyIssued`).
- La verificación pública existe y tiene pantalla (`/public/certificates/{code}`, `VerifyCertificate.jsx`). Hay pantalla de constancias de **alumno regular** (`RegularCertificateCard`, `StaffRegularCertificates`) que sirve de modelo.
- **No hay ninguna pantalla del front** que llame a `/graduation-certificates` (ni staff ni alumno).
- **Hueco de contrato (el alumno no puede):** no existe `GET /me/graduation-certificates` ni descarga `/me/.../pdf`; tampoco un listado para el personal. `GraduationRequestResponse` y `OwnGraduationRequestResponse` no traen el id del certificado. Hace falta backend.

## 2. Rol y problema
Alumno egresado: necesita su certificado con QR para trámites. Personal (Administrativo/Director): necesita emitirlo y reimprimirlo. Hoy solo se puede por API.

## 3. Flujo
**Personal:** en el detalle de egreso aprobado (`AdministrativoEgresoDetalle`/`DirectorEgresoDetalle`) aparece la tarjeta "Certificado de egreso": si no existe, botón "Emitir certificado" (confirmación), luego código, estado, "Descargar PDF" y "Ver verificación pública".
**Alumno:** en la pestaña de egreso (`GraduationTab`) del alumno graduado, tarjeta "Mi certificado de egreso": código formateado con copiar (`CodeWithCopy`), fecha de egreso, estado (Vigente/Revocado), "Descargar PDF" y "Verificar" (abre la página pública). Si todavía no se emitió: "Tu certificado todavía no fue emitido. Secretaría lo emite luego de aprobar tu egreso."

## 4. Pantallas y componentes
Sin rutas nuevas. `GlassCard`, `StatusPill`, `Button` (gradient/outline con `loading`), `EmptyState`, `Skeleton`, `toast`. Reuso directo de `CodeWithCopy`, `certificateCode.js`, `saveBlob.js` y el patrón de `useRegularCertificate.js` (`apiFetchBlob`). Hooks nuevos en `features/graduation/certificates/hooks/` (`useMyGraduationCertificates`, `useIssueGraduationCertificate`, `useDownloadGraduationCertificatePdf`).

## 5. Endpoints
Existentes: los dos de arriba y `GET /public/certificates/{code}`. **A crear (backend S):** `GET /me/graduation-certificates` (lista del alumno logueado: `GraduationCertificateResponse[]`), `GET /me/graduation-certificates/{id}/pdf` (dueño) y, para el personal, `GET /program-enrollments/{id}/graduation-certificates` (o incluir `certificateId` en `GraduationRequestResponse`). No inventar rutas distintas sin acordar con backend.

## 6. Vacíos y errores
Sin certificado: estado vacío informativo (arriba). `GRADUATION_CERTIFICATE_NOT_ELIGIBLE`/`ALREADY_ISSUED`: verificar que existan en `domainErrorMessages.js` y traducir. Revocado: pill rojo y sin descarga (consultar qué hace el endpoint con `REVOKED`; no verificado). Descarga fallida: toast con reintento. Móvil: el PDF se guarda con `saveBlob` (probar en Capacitor).

## 7. Permisos
Emitir/descargar por staff: `ADMINISTRATIVO` y `DIRECTOR` (Preceptor no). Alumno: solo los propios (404 si ajeno). Verificación: pública, sin sesión.

## 8. Pruebas
- Dado egreso aprobado sin certificado, cuando el administrativo emite, entonces 201 y aparece código y descarga.
- Dado certificado ya emitido, entonces no se ofrece emitir (409 traducido si se fuerza).
- Dado alumno graduado con certificado, entonces ve la tarjeta y descarga un PDF (`application/pdf`).
- Dado alumno sin certificado, entonces ve el mensaje de espera.
- Dado alumno A pidiendo el PDF de B, entonces 404.
- Backend: tests de integración de los `/me` nuevos (dueño, ajeno, sin certificado).

## 9. Decisiones abiertas
1. **¿Emisión automática al aprobar el egreso?** Recomendación: no en esta tanda; mantener botón manual (la firma/fecha de acto suele ser administrativa) y revisar luego.
2. ¿El alumno puede ver certificados revocados? Recomendación: sí, con estado, sin descarga.
3. ¿Certificados de cursos (`kind: COURSE`) para el alumno de curso? Recomendación: mismo componente, misma ruta `/me`.

## 10. Esfuerzo y prioridad
**M** (front S-M + backend S). **Prioridad alta**: sin esto la verificación pública con QR no sirve (nadie tiene el papel), y es requisito para el primer egreso real. Depende de la decisión de emisión (1).

## 11. Paso previo
Mockup Artifact (tarjeta alumno + tarjeta staff) + `ux-advisor` + aprobación.
