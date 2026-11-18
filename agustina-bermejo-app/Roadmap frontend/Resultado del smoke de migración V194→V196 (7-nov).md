# Resultado del smoke de migración V194 → V196 (release 6, 7-nov)

Entorno: Postgres 16.15 (Docker, puerto 5544), Flyway 10 (imagen oficial), backend del commit de corte `71e50876` (`origin/develop`, rama `release/2026-11-07d`) con `ddl-auto=validate`, sin perfil local, `JWT_SECRET` de 49 caracteres, puerto 8099. Máquina con carga alta (load average ~20) durante la corrida.

## Preparación
- Base construida con las migraciones de `origin/master` (V1..V194) con Flyway: 178 migraciones, 10,4 s. Las de develop son idénticas hasta V194; el diff solo trae V195 y V196.
- Datos sembrados antes de migrar (con `session_replication_role = replica`, sin armar las cadenas de claves foráneas): 3 `person`, 200 filas de `grade_item_audit` con `reason` de 255 caracteres (el máximo anterior) y 1 `annual_upfront_request` en `AWAITING_PAYMENT` con términos aceptados `v0`.
- Backup `pg_dump -Fc` en V194 antes de migrar (600 KB). Copia de la base con `template` (`smoke_a`).
- `flyway info` previo: solo V195 y V196 pendientes.

## Migraciones (Flyway, `execution_time`)
| Migración | Resultado | Tiempo |
|---|---|---|
| V195 `annual_upfront_terms_version` (tabla + versión 1 sembrada) | OK | 47 ms |
| V196 `grade_item_audit.reason` a varchar(500) | OK | 12 ms |

`flyway validate` posterior: 180 migraciones validadas (checksums OK), versión 196.

## Datos tras V196
- `annual_upfront_terms_version`: 1 fila, versión 1, `published_by_person_id` nulo, `published_at` cargado, texto provisorio del plan (sin devolución ni acreditación si se da de baja o egresa antes de diciembre).
- `grade_item_audit.reason`: longitud máxima 500; las 200 filas conservan el motivo de 255 caracteres.
- `annual_upfront_request` previa intacta.

## Arranque
- Arranca con `ddl-auto=validate`: 47,4 s de arranque de Spring, health UP, 0 líneas ERROR en el log.
- `InitialBillingModeRunner`: `billing_mode_provisioned mode=OFF`. `platform_feature` BILLING = `f|OFF|1` y una fila `SERVICE` en `feature_change_log`.
- `GET /annual-upfront-terms/current` sin token = 401 (la ruta existe y está protegida).
- Preflight CORS con `Access-Control-Request-Headers: if-match` sobre `/institute-settings` = 200 (#694).

## No verificado
- Endpoints autenticados de los términos y de la corrección de notas (la base del smoke no tiene usuarios con login).
- Migración con volumen real de datos y con un dump real de producción.
- Rollback de V183..V196.
- Proxy real: `FORWARD_HEADERS_STRATEGY` y `TRUSTED_PROXIES_REGEX`.
- El texto de la versión 1 de los términos es provisorio: lo redacta el usuario antes de abrir el pago anual.
