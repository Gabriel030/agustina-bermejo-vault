# Resultado del smoke de migración V186 → V190 (release 3, 7-nov)

Entorno: Postgres 16 (Docker, puerto 5544), Flyway 10 (imagen oficial), backend de `origin/develop` (6ed46e7e, #653) con Spring Boot 4.1.2, sin perfil local, `ddl-auto=validate`, `JWT_SECRET` de 44 caracteres.

## Preparación
- Base construida con las migraciones de `origin/master` (V1..V186) con Flyway: 170 migraciones, 7,5 s. Las migraciones V1..V186 de develop son idénticas a las de master (checksums validan: 174 migraciones validadas).
- Datos sembrados antes de migrar (con `session_replication_role = replica`): 2 personas con login (DIRECTOR y ALUMNO), 10 `grade_item` (8 no FINAL: EXAM y TP de programa y de curso, uno sin fecha, uno sin `sequence_number`), 5 `event_publication` (3 completadas, 2 pendientes), 8 `mp_webhook_received_event` (REQ-A x3, REQ-B x2, REQ-C x1, vacío x2), 2 `notification_delivery`.
- Backup `pg_dump -Fc` en V186 tomado antes de migrar (576 KB).

## Migraciones (Flyway, tiempo de ejecución por script)
| Migración | Resultado | Tiempo |
|---|---|---|
| V187 correo de avisos (check de categoría + `institution.announcement_email_enabled`) | OK | 41 ms |
| V188 publicar notas (tablas `section_grade_item_publication`, `grade_item_audit` + backfill) | OK | 68 ms |
| V189 índice único `x_request_id` en `mp_webhook_received_event` | OK | 27 ms |
| V190 columnas Modulith 2 en `event_publication` | OK | 23 ms |

Total: 4 migraciones aplicadas, 0,18 s en conjunto. La tabla es `mp_webhook_received_event` (no `mp_webhook_event`).

## Conteos antes / después
| Tabla | Antes | Después |
|---|---|---|
| grade_item | 10 | 10 |
| mp_webhook_received_event | 8 | 5 |
| event_publication | 5 | 5 |
| notification_delivery | 2 | 2 |
| section_grade_item_publication | no existe | 6 |
| grade_item_audit | no existe | 0 |

## Backfills
- V188: las 8 notas no FINAL quedaron cubiertas por 6 filas de publicación (una por sección/tipo/número): PROGRAM 100 EXAM 1, PROGRAM 100 EXAM 2, PROGRAM 100 TP (-1 = sin número), PROGRAM 101 EXAM 1 (sin fecha: usa now()), COURSE 200 EXAM 1, COURSE 200 TP 1. `published_at` es la fecha mínima de la nota. Las notas FINAL no se publican por esta tabla. Todas las notas existentes quedan visibles para el alumno.
- V189: duplicados colapsados al menor id: ids 1, 2, 6, 7, 8 quedan; se borraron 3, 4 y 5. Las filas con `x_request_id` vacío no se tocan (índice parcial `where x_request_id <> ''`).
- V190: `status` = COMPLETED para las 3 con `completion_date`, PUBLISHED para las 2 pendientes; `completion_attempts` = 0 en todas.
- V187: el check de categoría admite COLLECTION_REMINDER y ANNOUNCEMENT. No se pudo verificar el default de `announcement_email_enabled` en una fila existente: la base sembrada no tenía filas en `institution` (la tabla queda con 0 filas después del arranque).

## Arranque del backend
- Arranca en 50,8 s con `ddl-auto=validate` (esquema compatible con las entidades). Tomcat en 8089, `/actuator/health` UP.
- `InitialBillingModeRunner`: `billing_mode_provisioned mode=OFF`. `platform_feature` BILLING = `f|OFF|1`; `feature_change_log` tiene una fila SERVICE "Aprovisionamiento inicial del instituto".
- `POST /auth/login` = 200; `GET /me/modules` = 200 (`billing.mode = OFF`); `GET /institution/academic-settings` = 200.
- Modulith 2 leyó la tabla `event_publication` migrada: avisó (WARN) de los dos eventos pendientes sembrados con tipo desconocido (`com.x.EvC`, `com.x.EvD`) porque son datos falsos del smoke; no es un fallo.

## No verificado
- Migración con volumen real de datos y con un dump real de producción.
- Rollback de V183..V190.
- Endpoints nuevos de publicar notas y correo de avisos con datos (solo se verificó el esquema y el arranque).
- Métricas: 401 con `uri=UNKNOWN` tras el salto a Spring Boot 4 (visto en la revisión, no medido acá). Observación: `POST /api/auth/login` (ruta equivocada) devolvió 401 en lugar de 404; la ruta correcta es `/auth/login`.
