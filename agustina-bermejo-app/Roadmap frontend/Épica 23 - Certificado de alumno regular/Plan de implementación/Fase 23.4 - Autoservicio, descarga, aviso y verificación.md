---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 23.4 — Autoservicio, descarga, aviso y verificación

Convenciones: [[Plan de implementación - Certificado de alumno regular]].

## Depende de
[[Fase 23.2 - Emisión, vigencia y control de deuda]]; Épica 21 [[Fase 21.2 - Verificación pública]]. Deja sin resolver: vistas (F2).

## Flujos y criterios
- **Dado** `FULL`, alumno regular sin deuda, **cuando** el alumno pide desde su panel, **entonces** se emite al instante (`issue_channel = STUDENT_PORTAL`) y puede descargar.
- **Dado** `FULL` con deuda vencida, **entonces** el alumno ve "Tenés pagos pendientes; consultá en administración" **sin detalle contable**, y queda un pedido `PENDING_STAFF` con motivo `STUDENT_HAS_DEBT` (202; D3, a confirmar: `BLOCKED_DEBT` deja de ser terminal).
- **Dado** `OFF`/`MIRROR`, **cuando** el alumno pide, **entonces** queda un pedido `PENDING_STAFF` (202) que el administrativo ve en la bandeja R9, confirma el "al día" y emite; el alumno recibe el aviso.
- **Dado** que no es regular, **entonces** el alumno ve el motivo en lenguaje claro (sin datos internos).
- **Estados que ve el alumno** (R5, D3): emitido (con descarga), pendiente de administración (pedido en cola), rechazado (con motivo en lenguaje claro), vencido (historial, sin descarga; pregunta 10 abierta), no regular y con pagos pendientes (sin importes).
- **Dado** un certificado vigente, **cuando** el alumno descarga, **entonces** recibe el PDF (hash validado); **dado** vencido, **entonces** 409 `CERTIFICATE_EXPIRED` (pregunta 10).
- **Dado** otro alumno, **entonces** 404 (ownership).
- **Verificación pública:** `/verificar/<código>` muestra "Alumno regular de {carrera|curso}", fecha de emisión, **vigente hasta {fecha}** o **Vencido**, o **Revocado**; DNI enmascarado; sin motivos ni modo de billing ni base del "al día".
- Aviso en la campana: "Tu certificado de alumno regular ya está disponible".
- El endpoint viejo `GET /me/program-enrollments/{id}/certificates/regular` queda `deprecated` y devuelve el PDF del vigente (o emite aplicando las mismas reglas); no se elimina en esta épica.

## Patrón de diseño usado
**Strategy** (`CertificateVerificationSource`) para que la verificación de 21.2 resuelva un código contra tablas distintas (egreso, regular) sin conocer el tipo; **Adapter** del endpoint viejo sobre el nuevo caso de uso; **domain event** + listener en `notification` para el aviso.

## Diseño técnico
`POST /me/regular-certificates` (body: `kind`, `enrollmentId`; 201 emitido, 202 pendiente), `GET /me/regular-certificates`, `GET /me/regular-certificates/{id}/pdf`. Ownership `regular-certificate` por `CurrentStudentService`. Rate limit del pedido por alumno (Bucket4j, como `LoginRateLimiter`). Listener `RegularCertificateNotifier` en `notification`.

## Tests
Autoservicio por modo (tres), ownership, descarga vencida, verificación (vigente/vencido/revocado/inexistente con respuesta neutra), compat del endpoint viejo (mismo contrato). **Sabotaje:** quitar el filtro de ownership → falla; devolver el vigente de otro alumno → falla. Matriz: filas `/me/regular-certificates` y `GET /verificar`.

## Verificación
Probar con alumno demo en cada modo; OpenAPI aditivo (`openapi-diff`: solo adiciones y `deprecated`).
