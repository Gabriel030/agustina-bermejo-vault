# Resultado del smoke de migración V198 → V199 (release 8, 7-nov)

Entorno: Postgres 16.15 (Docker, contenedor propio `smoke8-pg`, puerto 5545), Flyway 10 (imagen oficial, red del contenedor de Postgres). Corte: `d90c47a3` (`origin/develop`, merge del #730). Todo apagado y borrado al terminar.

## Preparación
- Base construida con las migraciones de `origin/master` (V1..V198): 182 migraciones.
- Datos sembrados (con `session_replication_role = replica`, sin FKs): 2 `price`, 4 `price_version` (EFFECTIVE, SCHEDULED x2, SUPERSEDED, todas con `applies_to_lective_year` aún inexistente) y 8 `invoice` con razones MONTHLY_RUN x2, CATCH_UP, LATE_FEE, LEGACY, UPFRONT, ANNUAL_UPFRONT_PAYMENT y ENROLLMENT_FEE_ON_DEMAND.
- Backup `pg_dump -Fc` de la base en V198 antes de migrar. Copia con `template` (`smoke_b`) migrada también.

## Migración V199 `advance_enrollment_fee_price_year`
- OK en 37 ms (smoke_a) y 41 ms (smoke_b). `flyway validate`: 183 migraciones (checksums OK).
- `select distinct issuing_reason from invoice`: las 7 razones previas se conservan, sin filas rechazadas por la constraint nueva.
- `price_version.applies_to_lective_year`: integer nullable; las 4 versiones previas quedan en NULL.
- Constraint `ck_price_version_lective_year`: NULL o entre 2000 y 2200.
- `uk_price_version_lective_year`: único (price_id, applies_to_lective_year) donde año no nulo y status SCHEDULED.
- `uk_price_version_effective_date`: recreado, ahora (price_id, effective_from) donde status SCHEDULED/EFFECTIVE y año NULL.
- `invoice_issuing_reason_check`: recreada con 15 valores, suma `ENROLLMENT_FEE_ADVANCE`.

## Pruebas funcionales de las constraints (sobre la base migrada)
| Caso | Esperado | Resultado |
|---|---|---|
| Invoice con `ENROLLMENT_FEE_ADVANCE` | entra | OK |
| Invoice con razón `BOGUS` | falla | falla por `invoice_issuing_reason_check` |
| Dos SCHEDULED mismo `effective_from`, años 2027 y 2028 | entran | OK |
| Segunda SCHEDULED del mismo año 2027 | falla | falla por `uk_price_version_lective_year` |
| SCHEDULED sin año con `effective_from` ya usado por otra sin año | falla | falla por `uk_price_version_effective_date` |
| Año 1999 | falla | falla por `ck_price_version_lective_year` |

## No verificado
- Arranque del backend con `ddl-auto=validate` sobre la base migrada (no se levantó el jar: tope de 1 Maven y tokens).
- Endpoints autenticados, volumen real de datos, dump real de producción.
- Rollback de V199 (se tiene backup V198; no hay undo de Flyway).
- Proxy real (`FORWARD_HEADERS_STRATEGY`, `TRUSTED_PROXIES_REGEX`).
