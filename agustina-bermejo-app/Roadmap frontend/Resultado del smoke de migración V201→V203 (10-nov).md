# Resultado del smoke de migración V201 → V203 (10-nov-2026)

Release 11 (PR #784 develop→master, sin mergear). Postgres 16.15 (`postgres:16-alpine`), Flyway 10.22 en docker, contenedor `smoke11-pg` puerto 55432 (ya eliminado). Migraciones extraídas con `git archive` de `origin/master` (V1..V201, 185 migraciones) y `origin/develop` (187: se suman V202 y V203; las 185 previas son idénticas byte a byte).

## Datos sintéticos sobre V201 (FK y NOT NULL respetados, sin `session_replication_role`)

| Tabla | Filas | Detalle |
|---|---|---|
| `academic_offering_cycle` | 2.000 | 400 por estado (DRAFT, PENDING_APPROVAL, APPROVED, REJECTED, CLOSED), `created_by` entre 2.000 personas, `created_at` distintos; respeta los índices únicos parciales por programa/término |
| `program_enrollment_application` | 5.000 | 1.250 por estado (PENDING, APPROVED, REJECTED, EXPIRED), 1.000 alumnos x 5 programas |
| soporte | | 2.001 direcciones, 1 institución, 2.000 personas, 1.000 alumnos, 40 términos, 50 programas, 1 plantilla y 1 cohorte |

`pg_dump -Fc` previo: 723 KB.

## Tiempos

| Paso | Tiempo |
|---|---|
| `migrate` de master sobre base vacía (185 migraciones) | 11,2 s |
| `migrate` develop sobre la base con datos (2 migraciones) | 0,154 s totales |
| V202 (3 columnas + relleno de 1.600 ciclos) | 147 ms |
| V203 (1 columna) | 7 ms |

## Verificaciones

| # | Verificación | Resultado |
|---|---|---|
| 1 | `flyway info` previo | V201 Success, V202 y V203 Pending |
| 2 | `flyway validate` tras migrar | OK, 187 migraciones, sin diferencias |
| 3 | Segundo `migrate` | "Schema is up to date. No migration necessary" |
| 4 | Conteos antes/después (referencia: dump restaurado en otra base) | 2.000 ciclos y 5.000 solicitudes en ambos |
| 5 | md5 del contenido de las columnas preexistentes (ciclos y solicitudes) | Idénticos antes/después |
| 6 | Relleno V202 | DRAFT: 400 filas con `submitted_by` y `submitted_at` NULL. APPROVED, PENDING_APPROVAL, REJECTED, CLOSED: 400 filas cada una, todas con `submitted_by = created_by` y `submitted_at = created_at` (1.600 de 1.600) |
| 7 | Columnas nuevas | `submitted_by` bigint nullable con FK a `person(id)`; `submitted_at` timestamp nullable; `decision_idempotency_key` varchar(100) nullable en ambas tablas; todas las claves en NULL tras migrar |
| 8 | Largo de la clave | 100 caracteres: update OK en ciclo y solicitud. 101: `value too long for type character varying(100)` en update de ambas y en insert de ciclo |
| 9 | Checksums previos | md5 de versión+descripción+checksum de las 185 filas previas idéntico antes/después; V200..V203 con `success = t` |
| 10 | Restauración del dump previo | OK sin errores; queda en V201 y sin las columnas nuevas |

## Observaciones

- V202 no sobrescribe `submitted_by/at` de ciclos ya decididos con datos de otra fuente: copia `created_by/created_at`, así que para ciclos viejos el "enviado por/en" es una aproximación (el momento real de envío no se guardaba).
- Las migraciones son `ALTER TABLE ADD COLUMN` sin default (rápidas en PG16) y un `update` de una tabla; con volumen productivo, el relleno toma bloqueo de fila sobre los ciclos no DRAFT.

## Qué NO se verificó

- Arranque del backend Spring contra la base migrada (Hibernate validate): implica Maven pesado en una máquina con swap alto.
- Datos reales de producción y volúmenes productivos (sintético: 2.000 y 5.000 filas).
- Concurrencia o locks bajo carga durante el `update` de V202.
- Rollback (no hay migraciones down; solo se probó restaurar el dump).
- `pre-migration-checks.sql` del release no se corrió.
- Migraciones V1..V201 sobre datos: se aplicaron sobre base vacía; solo V202..V203 corrieron sobre datos.
