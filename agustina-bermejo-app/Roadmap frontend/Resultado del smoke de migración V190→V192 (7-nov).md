# Resultado del smoke de migración V190 → V192 (release 4, 7-nov)

Entorno: Postgres 16.15 (Docker, puerto 5544), Flyway 10 (imagen oficial), backend de `origin/develop` (2daa98cf, #672) con Spring Boot 4.1.2, sin perfil local, `ddl-auto=validate`, `JWT_SECRET` de 44 caracteres.

## Preparación
- Base construida con las migraciones de `origin/master` (V1..V190) con Flyway: 174 migraciones, 5,3 s. Las migraciones V1..V190 de develop son idénticas a las de master (el diff de la carpeta solo trae V191 y V192).
- Datos sembrados antes de migrar (con `session_replication_role = replica`): institución, 4 personas con login (DIRECTOR, ALUMNO, DOCENTE, ALUMNO 2) con `person_role`, 2 alumnos, 1 carrera, 2 matrículas de carrera (una ACTIVE y una WITHDRAWN), 1 curso con 1 inscripción activa, 6 filas de `refresh_token` (3 activas, 1 revocada, 1 vencida, 1 vencida y revocada).
- Backup `pg_dump -Fc` en V190 tomado antes de migrar (583 KB).
- Validación previa con Flyway (develop sobre la base V190): solo reporta V191 y V192 como pendientes.

## Migraciones (Flyway, `execution_time` de `flyway_schema_history`)
| Migración | Resultado | Tiempo |
|---|---|---|
| V191 constancia de alumno regular (`regular_certificate_request`, `regular_student_certificate`, índices únicos parciales) | OK | 93 ms |
| V192 ventana de gracia del refresh token (`rotated_at`, `rotated_user_agent_hash`, `grace_used`, `parent_id`) | OK | 22 ms |

Total: 2 migraciones, 0,115 s. `flyway validate` posterior: 176 migraciones validadas (checksums OK), versión 192.

## Filas viejas de refresh_token tras V192
Las 6 filas sembradas quedan con `grace_used = false`, `rotated_at`, `rotated_user_agent_hash` y `parent_id` en null: para ellas la reutilización sigue siendo estricta (SEC-2). Las tablas de constancias quedan vacías (0 filas).

## Arranque y endpoints
- Arranca con `ddl-auto=validate` (31,4 s de arranque de Spring; health UP). `InitialBillingModeRunner`: `billing_mode_provisioned mode=OFF`. `platform_feature` BILLING = `f|OFF|1`.
- `POST /auth/login` = 200 (accessToken, refreshToken, expiresIn).
- `GET /me/modules` = 200 (`billing.mode = OFF`); `GET /me/schedule` = 200 (`items` vacío para el director); `GET /institution/academic-settings` = 200 (`announcementEmailEnabled = false` sobre una institución existente: el default de V187 queda verificado).
- `POST /auth/refresh`: rotación normal 200 (token distinto); reuso inmediato del token rotado con el mismo User-Agent = 200 (ventana de gracia); segundo reuso con el mismo User-Agent = 401 y revoca todas las sesiones de la persona (`reason=grace-already-used`); reuso con otro User-Agent = 401 y revoca todo (`reason=ua-mismatch`); el token hijo emitido antes queda revocado (401, `reason=not-rotated`). Las filas viejas sembradas de esas personas quedaron revocadas con `grace_used = true` (la revocación explícita invalida la gracia).
- Sin errores en el log; solo los WARN esperados de reuso y de `open-in-view`.

## No verificado
- Migración con volumen real de datos y con un dump real de producción.
- Rollback de V183..V192.
- Endpoints de constancias (P3b) con datos: solo se verificó el esquema (tablas vacías) y que el contexto arranca con `validate`; las matrículas sembradas no se usaron para emitir una constancia.
- Reuso de un token viejo de la base (hash real) con filas sembradas antes de migrar: los hashes sembrados son falsos, la estrictez de las filas viejas se verificó por el estado de las columnas, no por un reuso.
