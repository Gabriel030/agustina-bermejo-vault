# Resultado del smoke de migración V192 → V194 (release 5, 7-nov)

Entorno: Postgres 16.15 (Docker, puerto 5544), Flyway 10 (imagen oficial), backend de `origin/develop` (rama `release/2026-11-07c`) con Spring Boot 4.1.2, sin perfil local, `ddl-auto=validate`, `JWT_SECRET` de 49 caracteres.

## Preparación
- Base construida con las migraciones de `origin/master` (V1..V192) con Flyway: 176 migraciones, 5,7 s. Las de develop hasta V192 son idénticas; el diff solo trae V193 y V194.
- Dos copias de la base (template): `smoke_a` con `mp_enabled = false` y `smoke_b` con `mp_enabled = true`.
- Datos sembrados antes de migrar: institución, 4 personas con login (DIRECTOR, ALUMNO, DOCENTE, ALUMNO 2), 2 alumnos, carrera con matrículas, 6 `refresh_token`, 3 `graduation_certificate` (2 VALID, 1 REVOKED), 2 `regular_student_certificate` (VALID y EXPIRED) con sus solicitudes, 1 cuenta corriente y 1 factura abierta (`AWAITING_PAYMENT`, pago anual). Códigos viejos de 16 caracteres.
- Backup `pg_dump -Fc` de `smoke_a` en V192 antes de migrar (600 KB).
- `flyway info` previo: solo V193 y V194 pendientes.

## Migraciones (Flyway, `execution_time`)
| Migración | Resultado | Tiempo |
|---|---|---|
| V193 `institute_setting` e `institute_setting_change_log` | OK | 46 ms |
| V194 códigos de verificación de 130 bits | OK | 28 ms |

`flyway validate` posterior: 178 migraciones validadas (checksums OK), versión 194. Mismo resultado en `smoke_b`.

## Datos tras V194 (smoke_a)
- Los 5 certificados quedaron con código nuevo de 26 caracteres, los 5 distintos, todos cumplen `^[0-9A-HJKMNP-TV-Z]{26}$` (el CHECK se agregó sin error).
- `status`, `registry_number`, `graduation_date`, `expires_at` y `student_id` intactos; el REVOKED sigue REVOKED, el EXPIRED sigue EXPIRED.
- `pdf_sha256` quedó en 64 ceros en los 5.
- La función temporal `certificate_code_migration_tmp` se eliminó.
- `institute_setting`: CASH = true, BANK_TRANSFER = true, BILLING_NOTIFICATIONS = true, GATEWAY = false con `mp_enabled = false` (smoke_a) y GATEWAY = true con `mp_enabled = true` (smoke_b): la herencia por coalesce es correcta.

## Arranque y endpoints (smoke_a)
- Arranca con `ddl-auto=validate` (45,6 s de arranque de Spring; health UP). `billing_mode_provisioned mode=OFF`. `platform_feature` BILLING = `f|OFF|1`.
- `POST /auth/login` = 200. `GET /me/modules` = 200 (billing OFF, medios de pago no disponibles). `GET /institute-settings` = 200 para DIRECTOR (GATEWAY `platformEnabled=false`) y 403 para ALUMNO. `GET /me/payment-methods` = 200.
- `GET /public/certificates/{código nuevo}`: 200 con estado VALID (egreso y regular), REVOKED (egreso) y EXPIRED (regular).
- Código viejo de 16 caracteres (VALID o REVOKED, egreso y regular) = 404 `CERTIFICATE_NOT_FOUND`, idéntico al de un código inexistente; número de registro `REG-0001` y `1` = 404.
- Descarga autenticada del PDF (egreso y regular, DIRECTOR) = 200: regenera el PDF, `pdf_sha256` pasa de ceros a un hash real y `pdf_path` pasa a `<código nuevo>.pdf`.
- Con muchos 404 seguidos el límite público responde 429 (costo 3 por fallo, capacidad 20): comportamiento esperado de P4.

## Incidencias de la corrida (de mi siembra, no del producto)
- Mi primer snapshot JSON de certificados no tenía el formato de `CertificateSnapshot` y `standing_basis = BILLING_OFF` no existe en el enum (`BILLING_VERIFIED`, `MANUALLY_CONFIRMED`, `EXCEPTION_APPROVED`): daban 500 al leer/descargar. Corregida la siembra, los 11 errores del log eran estos.
- Un snapshot de constancia regular con `graduationDate = null` rompe la generación del PDF (NPE en `RegularCertificateTemplate`/`format`); los snapshots reales lo traen cargado. No es parte del release, queda anotado por si algún flujo lo permite.

## No verificado
- El contenido del QR de los PDFs regenerados no se decodificó (no hay lector de QR en la Mac): solo se verificó que el PDF se regenera con el código nuevo (nombre de archivo y hash).
- Migración con volumen real de datos y con un dump real de producción.
- Rollback de V183..V194.
- Proxy real: `FORWARD_HEADERS_STRATEGY` y `TRUSTED_PROXIES_REGEX` (el límite público se probó con la IP de loopback).
