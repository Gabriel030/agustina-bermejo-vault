# Medición base A0 (Épica 25.A0)

Fecha: 2026-11-04. Solo medición; no se tocó código de producción. Scripts en la rama `perf/a0-baseline`, carpeta `perf/` (`seed.sql`, `measure.py`, `load.py`), sin commitear.

## Metodología
- Origen: `origin/develop` (bdc2e4fae), jar compilado con JDK 21 (ms-21.0.11), perfil `local,demo`, puerto 8461.
- Postgres 16 en contenedor propio (puerto 5461) con `pg_stat_statements` activo. Pool Hikari por defecto: máximo 20, mínimo 5.
- Seed de volumen por SQL (`perf/seed.sql`), sin tocar migraciones.
- Medición: script Python (urllib), 3 requests de calentamiento y 40 secuenciales por endpoint (p50/p95/p99), un request aislado con `pg_stat_statements_reset` para contar queries por request (N+1), y una prueba concurrente (`load.py`) con 20 hilos (4 en los endpoints pesados).
- Usuarios: director.demo, preceptor.demo, administrativo.demo (Test1234), y alumno perf1 / docente perf662 sembrados con el mismo hash.
- Advertencia de entorno: la Mac estaba con carga alta (load average entre 13 y 100, ver `uptime`) y corría todo en la misma máquina (cliente, backend, Postgres). Los valores absolutos son pesimistas; sirven para comparar endpoints entre sí, no como SLA.

## Volumen de datos
650 alumnos (con cuenta corriente), 50 docentes, 40 materias, 320 comisiones en 4 ciclos (2023 a 2026), 650 inscripciones a carrera, 5.200 inscripciones a comisión (8 por alumno), 31.200 asistencias, 26.000 notas, 6.500 facturas con 6.500 líneas, 15 aulas y 80 franjas horarias. Base de 55 MB. Límite: las comisiones tienen solo unos 16 alumnos (los 650 se reparten en 320 comisiones); las pantallas por comisión con 40 o más alumnos no quedaron estresadas. La base queda a una escala menor que la esperada en producción.

## Los endpoints de lectura medidos, de peor a mejor por p95 (secuencial)
| # | Rol | Endpoint | p50 ms | p95 ms | p99 ms | Tamaño | Queries |
|---|---|---|---|---|---|---|---|
| 1 | director | `/financial-dashboard/debtors` | 3211 | 4050 | 6204 | 128.0 KB | 2607 |
| 2 | director | `/students` | 649 | 1146 | 1471 | 136.8 KB | 658 |
| 3 | alumno | `/me/section-enrollments` | 99 | 190 | 318 | 3.4 KB | 63 |
| 4 | director | `/staff` | 96 | 180 | 297 | 8.3 KB | 58 |
| 5 | preceptor | `/program-enrollments/20001/section-enrollments` | 26 | 84 | 118 | 3.4 KB | 29 |
| 6 | docente | `/program-sections/14011/grade-grid` | 39 | 77 | 110 | 24.2 KB | 10 |
| 7 | docente | `/program-sections/14011/roster` | 24 | 70 | 105 | 4.8 KB | 8 |
| 8 | preceptor | `/program-enrollments/20001/attendance-summary` | 42 | 65 | 73 | 0.5 KB | 41 |
| 9 | docente | `/program-sections/14011/attendance/absence-report` | 19 | 64 | 97 | 4.8 KB | 8 |
| 10 | alumno | `/me/program-enrollments/20001/invoices` | 24 | 41 | 67 | 10.3 KB | 12 |
| 11 | director | `/students/20001/billing-overview` | 28 | 39 | 58 | 11.1 KB | 14 |
| 12 | administrativo | `/program-enrollments/20001/invoices` | 19 | 35 | 44 | 10.0 KB | 12 |
| 13 | preceptor | `/program-enrollments/20001/progress` | 26 | 34 | 39 | 0.2 KB | 10 |
| 14 | alumno | `/me/program-enrollments/20001/progress` | 20 | 30 | 35 | 0.2 KB | 12 |
| 15 | director | `/financial-dashboard` | 19 | 27 | 34 | 0.3 KB | 7 |
| 16 | alumno | `/me/program-enrollments` | 9 | 22 | 24 | 0.2 KB | 3 |
| 17 | preceptor | `/program-sections/14011/attendance/absence-report` | 17 | 22 | 29 | 4.8 KB | 5 |
| 18 | alumno | `/me/section-enrollments/100011/attendance` | 9 | 19 | 50 | 0.0 KB | 5 |
| 19 | alumno | `/me/section-enrollments/100011/grade-items` | 11 | 18 | 22 | 0.7 KB | 5 |
| 20 | director | `/terms` | 7 | 15 | 51 | 1.1 KB | 2 |
| 21 | preceptor | `/students/20001/program-enrollments` | 8 | 14 | 36 | 0.2 KB | 2 |
| 22 | preceptor | `/terms/1/classrooms/availability` | 11 | 14 | 16 | 0.9 KB | 4 |
| 23 | preceptor | `/academic-offering-cycles` | 8 | 14 | 29 | 0.0 KB | 2 |
| 24 | director | `/programs` | 6 | 8 | 17 | 0.6 KB | 2 |

Login (POST /auth/login, 5 muestras): p50 135 ms, p95 220 ms (BCrypt). Tiene rate limit de 10 por minuto por IP (Bucket4j), por lo que no se pudo medir en ráfaga.

Observaciones de acceso: `roster` y `grade-grid` dan 403 al preceptor (solo docente de la comisión), las facturas por inscripción dan 403 al preceptor (administrativo/director). No es un error; se midió con el rol correcto.

No se midieron: legajo completo del alumno (academicrecord de staff), lista de comisiones del docente, ofertas/ciclos con datos (la lista de ciclos de oferta estaba vacía) y dashboard de facturación más allá de `financial-dashboard` y `billing-overview`.

## Prueba concurrente (20 hilos; 4 en los pesados)
| Endpoint | req/s | p50 ms | p95 ms | p99 ms | errores |
|---|---|---|---|---|---|
| /financial-dashboard | 75 | 215 | 635 | 710 | 0 |
| /financial-dashboard/debtors (4 hilos) | 0,5 | 7.101 | 12.591 | 12.602 | 0 |
| /students (4 hilos) | 2,4 | 1.813 | 2.026 | 2.158 | 0 |
| /me/section-enrollments | 39 | 430 | 815 | 962 | 0 |
| grade-grid (docente) | 76 | 221 | 412 | 507 | 0 |
| absence-report (docente) | 181 | 85 | 164 | 342 | 0 |
| /me/program-enrollments/{id}/invoices | 103 | 175 | 302 | 403 | 0 |

Pool: con 20 hilos las conexiones abiertas a Postgres llegan a 20 (máximo del pool; el conteo incluye conexiones inactivas, no distingue activas). Con `debtors` y solo 4 hilos el p99 sube a 12,6 s: un request ocupa una conexión durante segundos y 2.600 queries. Sin errores ni timeouts del pool (connection-timeout 10 s) en esta escala, pero con más usuarios simultáneos en endpoints lentos el pool es el cuello.

## Arranque y memoria
- Arranque con Flyway sobre base vacía: 35 s. Reinicio con base ya migrada: 38,7 s (con la máquina en carga de hasta 100, por lo que es un techo, no un valor limpio).
- RSS del proceso: 507 MB después de la carga, 709 MB recién arrancado.

## Consultas más costosas (pg_stat_statements, tras la prueba concurrente)
| Calls | Total ms | Media ms | Consulta (resumida) | Origen probable |
|---|---|---|---|---|
| 200 | 3.329 | 16,6 | `select distinct student_id from invoice join student_current_account where payment_status=?` (130.000 filas devueltas) | financial-dashboard |
| 200 | 2.917 | 14,6 | `sum(outstanding_amount) from invoice where payment_status=? group by currency` | financial-dashboard |
| 400 | 2.196 | 5,5 | agregado de asistencia por inscripción (`count`, `sum(case...)`) por comisión | absence-report / roster |
| 20 | 1.646 | 82 | `select distinct` de facturas con joins (26.000 filas) | debtors |
| 26.720 | 1.616 | 0,06 | `person` por id, una por alumno | N+1 en debtors y students |
| 200 | 1.213 | 6,1 | notas con left join por comisión | grade-grid |
| 200 | 1.111 | 5,6 | suma de pagos por período con join a invoice_line | financial-dashboard |
| 200 | 946 | 4,7 | suma de totales por período con join a invoice_line | financial-dashboard |
| 26.000 | 763 | 0,03 | descuentos de factura por id | N+1 en debtors |
| 200 | 744 | 3,7 | `select distinct student_id from program_enrollment where status in (...)` (130.400 filas) | financial-dashboard |
| 13.000 | 666 | 0,05 | `student` por id | N+1 |

Ninguna consulta individual es lenta (todas por debajo de 100 ms): el problema es la cantidad de queries por request, no el costo de cada una.

## Hallazgos de N+1 (queries por request)
- `/financial-dashboard/debtors`: 2.607 queries para 650 alumnos (unas 4 por alumno: student, person, descuentos de factura, facturas). Es el peor endpoint por mucho (p50 3,2 s, 128 KB sin paginar).
- `/students` (listado completo): 658 queries (1 por alumno, la persona) y 137 KB sin paginar; p50 650 ms.
- `/me/section-enrollments`: 63 queries para 8 inscripciones (unas 8 por inscripción); se llama en cada ingreso del alumno.
- `/staff`: 58 queries para 50 docentes.
- `attendance-summary` (41 queries) y `program-enrollments/{id}/section-enrollments` (29 queries): crecen con la cantidad de inscripciones.
- `financial-dashboard`: 7 queries constantes, pero 4 de ellas son agregados completos sobre `invoice` en cada request (sin caché); con más facturas el costo crece linealmente.
- Sanos: terms, programs, availability de aulas, absence-report (5 a 8 queries), enrollment progress (10 a 12), billing-overview (14).

## Índices
- Las consultas calientes de Hibernate usan índices (`ix_invoice_payment_status_due_date`, `uk_attendance_program_date`, `ix_subject_section_enrollment_section`, `ix_grade_item_program_section_enrollment`). No apareció ningún scan secuencial problemático a esta escala.
- `invoice.payment_status='OVERDUE'` hace Seq Scan: el índice parcial `ix_invoice_payment_status_due_date` solo cubre PENDING y PAYMENT_UNDER_REVIEW. A 6.500 facturas cuesta 1,5 ms; es una bomba lenta si crece (facturas vencidas son justamente las que más importan).
- Claves foráneas sin índice inicial (relevantes por uso en lecturas o borrados): `subject_section(term_id)`, `subject_section(subject_id)`, `subject_section_enrollment(program_enrollment_id)`, `program_enrollment(program_id)`, `invoice_line(price_version_id)`, `attendance(recorded_by_id)`. El de `program_enrollment_id` en `subject_section_enrollment` respalda `/program-enrollments/{id}/section-enrollments` y las pantallas del legajo.

## Recomendaciones priorizadas (sin implementar)
1. **Eliminar el N+1 de `debtors`, `/students` y `/me/section-enrollments`** con una consulta con fetch join o por lotes (`@BatchSize` / `IN`). Es el mayor beneficio por esfuerzo: de 2.607 a unas 10 queries.
2. **Paginar `/students`, `/financial-dashboard/debtors` y `/staff`** (hoy devuelven todo el conjunto: 128 a 137 KB).
3. **Índices**: parcial para `payment_status='OVERDUE'` (o ampliar el existente), y los de FK listados arriba. Medir con `EXPLAIN` al crecer los datos antes de agregarlos todos.
4. **Caché del dashboard financiero**: sus 4 agregados sobre `invoice` se repiten idénticos en cada request. Aun así, por la decisión del 28-oct (caché solo con medición), esta nota es la medición previa; antes de cachear, volver a medir tras el punto 1 y con un volumen mayor, y validar la invalidación con los eventos de pago.
5. Subir el volumen de comisiones (40 o más alumnos) y repetir la medición en un entorno sin carga ajena para dar números absolutos.
6. Revisar el tamaño del pool (20) frente a endpoints de varios segundos; resolver primero el punto 1 antes de tocar el pool.

## Cómo reproducir
Contenedor Postgres con `shared_preload_libraries=pg_stat_statements`, backend con perfil `local,demo`, `psql -f perf/seed.sql` y `python3 perf/measure.py` / `perf/load.py` (variables `PERF_BASE`, `PERF_PG`, `PERF_RUNS`).

## Resultado PERF-1 (2026-11-04)
Rama `feat/perf-n-plus-one-education`. Mismo seed y mismo método (Postgres propio en 5471, perfil `local,demo`, 20 corridas secuenciales por endpoint, máquina con carga ajena). Antes: JAR de develop (bdc2e4fae); después: JAR de la rama. Tamaño de respuesta idéntico en los cuatro endpoints.

| Endpoint | Queries antes | Queries después | p50 antes | p50 después | p95 antes | p95 después |
|---|---|---|---|---|---|---|
| `/students` | 658 | 2 | 1.239 ms | 93 ms | 1.497 ms | 123 ms |
| `/staff` | 58 | 6 | 121 ms | 41 ms | 173 ms | 68 ms |
| `/me/section-enrollments` | 63 | 5 | 136 ms | 31 ms | 193 ms | 68 ms |
| `/program-enrollments/{id}/attendance-summary` | 41 | 4 | 106 ms | 30 ms | 137 ms | 36 ms |

- Técnica: `@EntityGraph` (students), carga de roles por lote `IN` (staff), fetch joins más posiciones curriculares por programa (me/section-enrollments), `GROUP BY` por lote en `AttendanceRiskReader` (attendance-summary).
- Índices (V177): `subject_section(term_id)` y `subject_section_enrollment(program_enrollment_id)`. El parcial de `payment_status='OVERDUE'` es de billing y no se tocó.
- Tests: `EducationListQueryCountTest` (12 elementos; falla si el conteo vuelve a crecer; sabotaje verificado: 13, 15, 49 y 87 queries contra topes de 1, 4, 3 y 4).
- Pendiente fuera de alcance: `/financial-dashboard/debtors` (2.607 queries, billing pausado). Paginación de `/students`, `/staff` y `debtors` sigue por decidir con Gabriel.
