# Resultado del smoke de migración V196 → V198 (release 7, 7-nov)

Entorno: Postgres 16.15 (Docker, puerto 5544), Flyway 10 (imagen oficial), backend del commit de corte `b7f28392` (`origin/develop`, merge del #714, rama `release/2026-11-07e`) con `ddl-auto=validate`, sin perfil local, `JWT_SECRET` de 49 caracteres, puertos 8097 y 8098. Máquina con carga alta (load average ~15) durante el arranque.

## Preparación
- Base construida con las migraciones de `origin/master` (V1..V196) con Flyway: 180 migraciones. Las de develop son idénticas hasta V196; el diff solo trae V197 y V198.
- Dos copias de esa base con `template`:
  - `smoke_a` (con personas): 3 `person` (ids 10 alumno, 11 docente, 12 DIRECTOR; el director NO es el id mínimo, para probar que se prefiere al director) y 1 `attendance_change_request` PENDING sin `rejection_reason`. Sembrado con `session_replication_role = replica`.
  - `smoke_b` (sin personas): vacía de datos.
- Backup `pg_dump -Fc` de `smoke_a` en V196 antes de migrar.

## Migraciones (Flyway, `execution_time`)
| Migración | smoke_a (con personas) | smoke_b (sin personas) |
|---|---|---|
| V197 `rejection_reason` en pedidos de cambio de asistencia | OK, 22 ms | OK, 16 ms |
| V198 siembra de la configuración ISSUANCE v1 = REVIEW | OK, 32 ms | OK, 20 ms |

`flyway validate` posterior: 182 migraciones validadas (checksums OK) en ambas.

## Datos tras V198
- `rejection_reason`: `varchar(500)`, nullable; el pedido previo conserva `NULL`.
- **Con personas:** 1 fila `configuration_version` ISSUANCE, `EFFECTIVE`, `issuanceMode = REVIEW`, `proposed_by_id = decided_by_id = 12` (el DIRECTOR, no el id mínimo), `direct_publication = true`; 1 fila en `configuration_version_status_change` (null → EFFECTIVE, `PUBLISH_FOR_TODAY`, actor `LegacyConfigurationMigration`).
- **Sin personas:** 0 filas ISSUANCE (no siembra, como se esperaba); el resolvedor queda en fail-closed a REVIEW (cubierto por los tests del PR #712; no ejercitado en este smoke porque requiere un usuario autenticado).

## Arranque (ambas bases)
- Arranca con `ddl-auto=validate`: 66 s (carga alta), health UP, 0 líneas ERROR en el log.
- `InitialBillingModeRunner`: `billing_mode_provisioned mode=OFF`; `platform_feature` BILLING = `f|OFF|1` en ambas.
- `GET /annual-upfront-terms/current` sin token = 401.
- Preflight CORS con `Access-Control-Request-Headers: if-match` sobre `/institute-settings` = 200.

## No verificado
- Endpoints autenticados (rechazo con motivo, corrida mensual en modo REVIEW, alerta de borradores): la base del smoke no tiene usuarios con login.
- Comportamiento del resolvedor fail-closed en runtime sobre la base sin personas.
- Migración con volumen real de datos y con un dump real de producción.
- Rollback de V183..V198.
- Proxy real: `FORWARD_HEADERS_STRATEGY` y `TRUSTED_PROXIES_REGEX`.
- El texto de la versión 1 de los términos del pago anual es provisorio: lo redacta el usuario antes de abrir el pago anual.
