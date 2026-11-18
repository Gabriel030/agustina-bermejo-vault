# Resultado del smoke de migración V199 → V201 (8-nov-2026)

Release 9. Postgres 16.15 (`postgres:16-alpine`), Flyway 10 en docker (opción A de `docs/release/migration-smoke.md`), contenedor `smoke9-pg` puerto 5547. Migraciones extraídas con `git archive` de `origin/master` (183 archivos, V1..V199) y `origin/develop` (185: se agregan V200 y V201; el resto es idéntico, verificado con `diff` de listados).

## Escenarios

| # | Escenario | Resultado |
|---|---|---|
| 1 | `flyway migrate` de master sobre base vacía (V1..V199, 183 migraciones) | OK, 11,0 s de ejecución Flyway (26 s con arranque del contenedor Flyway) |
| 2 | Carga de datos de ejemplo sobre V199 (ver volúmenes abajo) y `pg_dump -Fc` | OK, dump de 2,7 MB |
| 3 | `flyway info` antes de migrar | V199 Success, V200 y V201 Pending |
| 4 | `flyway migrate` con las migraciones de develop | OK: aplicó 2 migraciones, 0,36 s totales. V200 = 41 ms, V201 = 320 ms (los 12 índices sobre 24k facturas, 80k asistencias, 60k notificaciones); V199 había tomado 44 ms |
| 5 | `flyway validate` tras migrar | OK, 185 migraciones validadas, sin errores de checksum |
| 6 | Conservación de filas | Conteos idénticos antes/después en las 9 tablas cargadas; distribución por `credit_note.reason`, `invoice.issuing_reason` (incl. ENROLLMENT_FEE_ADVANCE), `attendance.status` (incl. JUSTIFICATION_PENDING), suma de `invoice.total`, notificaciones no leídas y refresh tokens revocados: iguales (diff vacío) |
| 7 | `flyway_schema_history` | Las 183 filas previas con md5 idéntico (versión+descripción+checksum) antes/después; V200 y V201 con `success = t` |
| 8 | `ck_credit_note_reason` | Redefinido con 6 valores, incluye `ADVANCE_ENROLLMENT_FEE_EXPIRED` |
| 9 | Insert de nota de crédito con `ADVANCE_ENROLLMENT_FEE_EXPIRED` | Acepta |
| 10 | Insert con motivo previo (`BILLING_ERROR`) | Acepta |
| 11 | Insert con `BOGUS_REASON` y con `advance_enrollment_fee_expired` (minúsculas) | Rechazan con `violates check constraint "ck_credit_note_reason"` |
| 12 | Los 12 índices de V201 | Existen los 12 (`ix_invoice_overdue`, `ix_invoice_line_period`, `ix_attendance_justification_pending`, `ix_attendance_justification_rejected`, `ix_ebr_program_section_enrollment`, `ix_ebr_course_section_enrollment`, `ix_schedule_slot_subject_section`, `ix_schedule_slot_course_section`, `ix_course_section_term`, `ix_course_section_enrollment_course_enrollment`, `ix_refresh_token_person`, `ix_notification_recipient_created_at`); 0 índices inválidos; aparecen en el `\d` de invoice, notification, attendance, refresh_token y course_section |
| 13 | Uso de índices | `explain` muestra `Index Only Scan using ix_invoice_overdue` (con `enable_seqscan=off`) e `Index Scan using ix_notification_recipient_created_at` para `where recipient_id=5 order by created_at desc limit 20` |
| 14 | Tamaño de índices nuevos | attendance_justification_pending 312 kB, notification_recipient_created_at 1,9 MB, invoice_line_period 192 kB, invoice_overdue 128 kB |
| 15 | Re-ejecutar `flyway migrate` | "Schema is up to date. No migration necessary" |
| 16 | Restaurar el backup V199 en otra base | Datos y `flyway_schema_history` restaurados (V199, 24.000 facturas, constraint viejo de 5 motivos). `pg_restore` reportó 13 errores de FK, todos por huérfanos que creó mi carga de ejemplo (insertada con `session_replication_role = replica`), no por las migraciones |

Volúmenes cargados en V199: 2.000 personas y cuentas corrientes, 6 versiones de precio (SUPERSEDED, EFFECTIVE, SCHEDULED y PROPOSED; 3 precios), 24.000 facturas ISSUED con razones MONTHLY_RUN, CATCH_UP, ENROLLMENT_FEE_ADVANCE, ENROLLMENT_FEE_ON_DEMAND, PROGRAM_ADMISSION y LEGACY (estados OVERDUE, PAID y PENDING) con sus 24.000 líneas, 1.200 notas de crédito con los 5 motivos previos, 60.000 notificaciones, 80.000 asistencias (PRESENT, ABSENT, JUSTIFICATION_PENDING, JUSTIFIED, algunas ABSENT con rechazo de justificación), 8.000 refresh tokens, 400 course_section y 6.000 course_section_enrollment.

## Observaciones

- Las `CREATE INDEX` de V201 no usan `CONCURRENTLY`: toman bloqueo de escritura sobre cada tabla mientras se construyen. Acá tardaron 320 ms con 24k-80k filas; en producción con volúmenes mayores conviene migrar con la app apagada o en ventana (ya prevista por la cadencia de release).
- `credit_note` es append-only (trigger `forbid_append_only_row_change`): las 2 notas de prueba no se pudieron borrar, irrelevante porque la base se descarta.

## Qué NO se verificó

- Datos reales de producción ni volúmenes productivos; los datos son sintéticos y las FKs quedaron sin respetar (carga con `session_replication_role = replica`).
- Arranque del backend Spring contra la base migrada (Hibernate validate, BILLING apagado al arrancar).
- Bloqueos o latencia bajo carga concurrente durante `CREATE INDEX`.
- Plan de ejecución de las consultas reales de la app (solo un `explain` de muestra para dos índices; los otros 10 se comprobaron por existencia y validez, no por uso).
- Migraciones V1..V198 sobre datos: se aplicaron sobre base vacía, el único tramo aplicado sobre datos fue V200..V201.
- `pre-migration-checks.sql` del release no se corrió (no cambió el rango V200..V201).
- Rollback de V200/V201 (no hay migraciones down): solo se verificó que el dump V199 se restaura (ver 16).
