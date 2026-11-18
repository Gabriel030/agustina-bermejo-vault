---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en curso (71 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 23 — Certificado de alumno regular

Pedido de Gabriel (31-oct-2026): poder **proveer certificados de alumno regular** (de una carrera o de un curso) con control de deuda según el modo de facturación, excepción por reclamo ante un organismo, vigencia con vencimiento, registro de quién lo pidió/emitió, descarga en PDF por el alumno y verificación de autenticidad.

## Qué existe hoy (verificado en el código, 31-oct)

- Ya hay una **constancia de alumno regular** de carrera, al vuelo: `graduation/service/CertificateService.java` (`issueRegularCertificate`), expuesta como `GET /me/program-enrollments/{id}/certificates/regular` (`MeCertificateController`). Es autoservicio puro, sin código, sin vencimiento, sin verificación, sin unicidad, sin curso, y solo guarda un `CertificateIssuance` (tipo, inscripción, fecha, quién). Exige matrícula al día (`EnrollmentFeeRequirementService`, alcance `CERTIFICATE`), `ProgramEnrollment.ENROLLED`, alguna cursada activa y `InvoiceQueryService.hasOverdueDebt`. Esta épica la **reemplaza** (el endpoint viejo queda deprecado, ver 23.4).
- La pantalla administrativa "Constancias" es un placeholder: `frontend/src/routes/roleConfig.js:22` (`'constancias'`) y link en `frontend/src/layouts/AdministrativoLayout.jsx:14`.
- La [[Épica 21 - Certificados de egreso]] (no implementada) ya diseña código, QR, PDF, almacén, plantillas versionadas y página pública `/verificar/<código>`: esta épica **reutiliza ese motor**, no lo duplica.
- La [[Épica 19 - Venta multi-instituto]] define el apagado de billing (`OFF`/`MIRROR`/`FULL`) y los puertos `GraduationDebtQuery` / `NoBillingGraduationDebtQuery` (fase 19C-3, C3b1).

## Notas

- [[Investigación - Definición de alumno regular]] — qué es "regular", regla medible por tipo, qué no se puede calcular hoy.
- [[Plan de implementación - Certificado de alumno regular]] — reglas de negocio, modelo, reglas de deuda, módulo, matriz, pantallas, fases, **preguntas para Gabriel**.
- Fases: [[Fase 23.1 - Regla de regularidad]], [[Fase 23.2 - Emisión, vigencia y control de deuda]], [[Fase 23.3 - Excepción por reclamo ante organismo]], [[Fase 23.4 - Autoservicio, descarga, aviso y verificación]], [[Fase 23.5 - Configuración y plantilla]], [[Fase 23.F1 - Front staff]], [[Fase 23.F2 - Front alumno]].
