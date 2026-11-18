---
proyecto: agustina-bermejo-app
tipo: Plan (investigación de solo lectura, sin código)
fecha: 2026-11-06
base: origin/develop @ V182; PR #561 (certificados P2) trae V183; origin/master @ V110
relacionado: "[[Plan de release develop a master]]"
---

# Plan de ventana de migraciones (post-release)

Después del corte `release/*` develop→master se abre una **ventana de migraciones**: las migraciones que hoy esperan se mergean de a una, numeradas en orden, cada una con su smoke. Este plan junta todo lo bloqueado por migración, define el orden y qué se puede preparar en paralelo sin mergear.

Fuentes: Readiness 2, 3 y 4 de `Specs de implementación (5-nov)/02 Readiness (6-nov).md`, las specs 23-21, 28-A, 28-B, 28-C, 19, 24-A, 25-A, 25-B, y `docs/release/migration-smoke.md` (leído de `origin/develop`; no existe en la rama de trabajo actual). No se corrió Maven ni Flyway. Los números V184+ son **tentativos**: el real se asigna al mergear.

## 1. Inventario de paquetes bloqueados por migración

Estado verificado en `origin/develop`: V182 última; `notification_delivery.category` tiene `check in ('COLLECTION_REMINDER')` en línea (V113); `grade_item.score` es `float(53)` en V1 (la spec manda copiar el tipo real al implementar); `announcement_recipient` existe desde V67; `mp_webhook_received_event.x_request_id` es `not null` (V169).

### 1.1 Los pedidos explícitamente

| Paquete | Qué migra | Backfill / riesgo con datos existentes | Tabla caliente | Tamaño | Depende de |
|---|---|---|---|---|---|
| **Cert P2** (#561, `V183__graduation_certificate.sql`) | tabla nueva `graduation_certificate` (+ 3 índices, check de una sola inscripción) | Sin backfill. FKs a `student/person/program_enrollment/course_enrollment`. Riesgo nulo con datos | No | ~100k | 21.7 opcional |
| **Cert P3** (spec dice V181) | `regular_certificate_request`, `regular_student_certificate` (+ FK circular agregada con `alter`, índices parciales) | Sin backfill. Tablas nuevas | No | ~100k | P1 (mergeado), P2 |
| **Cert P4, P5** | sin migración | - | - | - | P4 tras P2; P5 tras P3+P4 |
| **Cert P6** | tabla de lote solo si el lote se persiste; si es síncrono ≤50 ítems, **sin migración** | Recomendado: sin tabla | No | ~70k | P2 |
| **Cert P7** | secuencia de número de registro (solo si Q6 se resuelve a favor del número); `21.6` además habla de `graduation_certificate.registry_number` y `certificate_registry_counter` | Sin backfill, pero numerar certificados ya emitidos es decisión abierta | No | ~80k | P2, P4 |
| **Cert P8a** | `certificate_template`, `certificate_template_version`, `certificate_image` | Sin backfill; hay que sembrar plantilla activa por defecto | No | ~100k (de 2x100k) | P2 |
| **Cert P9** | `certificate_exception_approval`, `certificate_exception_status_change`, `regular_certificate_settings` (fila única con defaults 30 y 7) | Insert de la fila de configuración. Sin riesgo | No | ~90k | P3 (y P5 para consumir) |
| **Cert 21.7** | `durationHours` en `program` y `course` (carga horaria) | Columna nullable, sin backfill; el certificado omite la hora si es null | `program/course`: baja | ~60k | independiente (conviene antes de P2/P8b) |
| **Personas 28-B P4a** (ST-4a) | `student`: 6 columnas (`guardian_full_name`, `guardian_relationship`, `guardian_phone`, `guardian_email`, `emergency_contact_name`, `emergency_contact_phone`) **+ 2 por decisión 3 de Readiness 4** (DNI del tutor, parentesco del contacto de emergencia). `person.birth_date` ya existe (V182) | Todas nullable, sin backfill: alumnos existentes quedan "sin dato". Postgres agrega columnas nullable sin reescribir la tabla. Riesgo: seeds y tests que confirman alumnos (birthDate pasa a `@NotNull` en el request) | `student`: media (solo metadata) | ~60k | ninguna real; ST-4b conviene antes (ver 4) |
| **Personas 28-B P4b** (ST-4b) | **sin migración** | - | - | ~60k | adelantarlo a P4a |
| **28-B P5** (FE alta) | sin migración | - | - | ~75k | P2, P3, P4a, P4b |
| **28-C P1** (modalidad, MD-01) | `program`/`course`: backfill `teaching_mode = 'IN_PERSON'` donde es null y `set not null`; `section_schedule_slot` y `section_modification_proposal_slot`: `delivery` (default `IN_PERSON`), `classroom_id` pasa a nullable, 2 checks cada una; `academic_offering_cycle.teaching_mode` con backfill desde carrera/curso + `set not null` + check | **Es la que reescribe datos**: `update` sobre carreras/cursos/ciclos y validación de checks sobre todas las franjas. Riesgo: un ciclo que no resuelva ni carrera ni curso rompe el `set not null`. Pre-check: `select count(*) from academic_offering_cycle where program_id is null and course_id is null`. Tablas chicas (cientos/miles de filas) | `section_schedule_slot`: media | ~80k | `refactor/cycle-identity-api` (ya en develop) |
| **28-C P4** (Q7 pedido de modificación de cursos) | `section_modification_proposal`: `subject_section_id` pasa a nullable + `course_section_id` FK | Relaja un `not null`, sin backfill. Debe seguir exigiendo "uno u otro" con un check nuevo | No | ~85k | 28-C P1, P2 |
| **28-C P8** (CFG grilla horaria) | tablas nuevas de turnos/grilla (spec dice V182) | Sin backfill; seed del turno actual | No | ~95k | ninguna (BE) |
| **28A-1** | `institution`: `justification_deadline_business_days int not null default 5` y `evaluation_config_due_days int not null default 15` + 2 checks | Tabla de **una sola fila** por despliegue; el default llena el valor. Riesgo nulo | No | S (~40k) | - |
| **28A-3** (MS-05 + revertir decisión; no lo nombraste, lo sumo) | `attendance_change_request.rejection_reason varchar(500)`; tabla `attendance_change_request_revert` | Sin backfill (los rechazos viejos quedan sin motivo). Verificar si `status` tiene check | `attendance_change_request`: baja | M (~55k) | - (toca `NotificationType`) |
| **28A-5** paquete 1 (diseño del 6-nov) | `section_grade_item_publication` + `grade_item_audit` (+ 2 índices) **con backfill** | `insert ... select distinct (sección, type, sequence)` sobre `grade_item` con `published_at = coalesce(min(date), now())` y `published_by_id` = docente titular o persona de sistema. Riesgo: `published_by_id` no resuelto (comisión sin titular) rompe el `not null`; tipo de `score` y `type` deben copiarse de la migración real; sin Maven no verifiqué el nombre de la persona de sistema. **Es la migración con más riesgo funcional**: si el backfill falla o deja ítems sin fila, el alumno deja de ver notas. Pre-check: contar filas distintas en `grade_item` antes y filas de publicación después, deben coincidir | `grade_item`: **sí, se lee completa** (no se altera) | ~90k | mockup v4 aprobado; ventana |
| **28A-5** paquete 2 / **28A-6b** | **sin migración** (reutilizan `grade_item_audit`, `kind` es varchar sin check: `CORRECTION`/`FINAL_REVERT`) | - | - | 70k / S | 28A-5 P1 antes de ambos; 28A-6a ya está (V181 del 5-nov) |
| **AV-8a** (28A-8) | `announcement_recipient.read_at timestamp(6)` + índice parcial `ix_announcement_recipient_unread ... where read_at is null` | Sin backfill: avisos viejos quedan "no leídos/sin registro" (la spec lo acepta). **Ojo**: al ser todas las filas existentes `read_at is null`, el índice parcial las indexa todas: construcción con bloqueo de escritura sobre una tabla que crece (destinatarios x avisos). Mitigable creándolo `concurrently` fuera de la transacción de Flyway o aceptando el bloqueo corto | `announcement_recipient`: **media/alta** | ~55k | - |
| **AV-10** (28A-10) | `notification_delivery`: **drop + add** del check `notification_delivery_category_check` (agrega `ANNOUNCEMENT`) y `institution.announcement_email_enabled boolean default false` | El add constraint valida toda la tabla (escaneo completo con lock). Nombre del constraint hay que confirmarlo en la base real (`\d notification_delivery`); si difiere, el `drop` falla. Riesgo bajo en datos, medio por nombre | `notification_delivery`: **media** | ~70k | **28A-1** (la columna vive en el mismo DTO de ajustes), 28A-8 no |
| **V-16** (28A-9) | **sin migración propia** (lee 28A-1) | - | - | S | 28A-1 |
| **AT-4a** (28A-4 BE) | sin migración propia | Decisión 2 de Readiness 4: puede salir antes con 5 días fijos; si se espera 28A-1, lee el ajuste | - | ~55k | 28A-1 (o decisión 2) |
| **SEC-2b** | `refresh_token.revoked_at` para ventana de gracia de 10 s | **Condicional**: la spec de SEC-2 decide *no* hacerla; solo se abre si QA muestra la carrera. Columna nullable, sin backfill (los revocados viejos quedan sin fecha → se tratan como "sin gracia") | `refresh_token`: media (crece con logins) | ~30k | SEC-2 |
| **SEC-3** | índice **único** sobre `mp_webhook_received_event(x_request_id)` (no parcial: la columna es `not null`, la spec dice `request_id ... where is not null`) | Puede **abortar** si ya hay `x_request_id` repetidos (MP reintenta con el mismo header). Necesita un paso previo que deduplique o un pre-check; la tabla es de auditoría, no se debería borrar: renombrar el duplicado o dejar el índice sobre `(x_request_id, mp_payment_id)` si hay choque | `mp_webhook_received_event`: baja | ~60k | - (billing OFF tras el release) |
| **E19-02** (medios de pago por instituto) | `institute_setting` + `institute_setting_change_log` + índice, **seed de 4 filas** (efectivo, transferencia, gateway, notificaciones) | El seed lee `payment_gateway_config.mp_enabled`; si la tabla viene vacía el `coalesce` ya cae a `false`. No borra `mp_enabled` | No | ~85k | - |
| **E19-09** (FE Director) | sin migración propia; depende de E19-02/E19-03 y de un mockup M3 | - | - | 60k | E19-02, E19-03, E19-07 |
| **PW-6** (push BE) | tabla `push_subscription` (FK a `person` con `on delete cascade`, único por `endpoint` varchar(700)) | Sin backfill. Ojo: un índice único sobre `varchar(700)` es válido en Postgres pero cerca del límite de btree; ok. Requiere claves VAPID en el entorno antes de deploy (no es de la migración) | No | ~90k | Q3, Q4 |
| **PW-7b** (push FE) | sin migración | - | - | 70k | PW-6, PW-4 |

### 1.2 Otros encontrados con grep (no estaban en el pedido)

| Paquete | Qué migra | Riesgo | Comentario |
|---|---|---|---|
| **28-B P8** (cierre de período/ciclo) | `term.closed_at/closed_by_person_id`; `academic_offering_cycle.closed_at/closed_by_person_id`; posible ampliación de check de `status` con `CLOSED` | Columnas nullable, sin backfill. Si el status del ciclo tiene check hay que ampliarlo (`grep` previo) | Depende de P6 de 28-B (sin migración). Bloquea FE 28-B P9 resto |
| **25-A P3** (índices de lectura) | `ix_invoice_overdue_due_date` parcial, `ix_program_enrollment_program`, `ix_subject_section_subject` | `create index` sin `concurrently` bloquea escrituras en `invoice` mientras se construye; `invoice` es la más grande. Con billing OFF el impacto operativo es bajo | Solo mejora de rendimiento; recomienda medición P0 antes |
| **25-A P5** (alta duplicada de inscripción a comisión) | `update` que pasa a `WITHDRAWN` las inscripciones activas duplicadas + índice único parcial `uk_subject_section_enrollment_active (student_id, subject_section_id)` | **Reescribe datos**: la spec asume "no hay datos productivos"; **post-release eso deja de ser verdad**. Correr antes la query de duplicados y revisarla con un humano: marcar `WITHDRAWN` a un alumno real cambia cupos y puede disparar promoción de lista de espera | `subject_section_enrollment`: **media**. Candidata a pre-check obligatorio |
| **E19-10 CUT-1** | tabla `billing_cutover` (check de día 1 del mes, FK a `feature_change_log`) | Tabla nueva. El riesgo está en el código del corte, no en el DDL | ~350k en total, bloqueado además por Q-A; va al final |
| **Épica 23.5 / 21.4 / 21.6** | ya contadas en P7/P8/P9 | - | - |

No necesitan migración (confirmado en las specs): E19-01 (ya mergeado parcial), E19-03/04/05/06/07/08, SEC-1/2/4/5/6/7, Épica 22, Épica 18 (P13 explícitamente "sin migración"), 24-B, 27-A/B, 26-A/B, AV-9, AT-2a/2b, AT-4b, ST-3, PW-4/5/7a/FONT.

## 2. Dependencias entre migraciones

```
Cert:    P2 (V183) -> P3 -> P9
                   -> P7 (registro, opcional)
                   -> P8a (plantillas)
         21.7 (horas) independiente, mejor antes de P8
Personas: ST-4b (sin mig.) -> ST-4a (mig.) -> ST-5a (FE)       28-B P8 -> 28-B P9 resto
Modalidad: 28-C P1 -> (P2, P3, P5 sin mig.) -> P4 (mig.)      28-C P1 = MD-01 -> 28A-11
Académico: 28A-1 -> AV-10, V-16 (28A-9), AT-4a (o decisión 2)
           28A-5 P1 -> 28A-5 P2 -> 28A-6b            (28A-6a ya mergeada)
Avisos:   AV-8a -> AV-8b, AV-8c (FE)
Push:     PW-6 -> PW-7b
Plataforma: E19-02 -> E19-03 -> E19-09        E19-01 -> E19-10 (CUT-1)
Seguridad: SEC-2 -> SEC-2b (condicional)       SEC-3 independiente
```

Conflictos de **contenido** (no de numeración) entre migraciones: AV-10 y 28A-1 tocan ambas `institution` (columnas distintas, ok) y comparten DTO de ajustes (`AcademicSettingsRequest/Response`): si 28A-1 va antes, AV-10 solo agrega un campo. 28-C P1 y 28-B P8 tocan `academic_offering_cycle`. `ST-4a` y 28-C P1 ambos tocan carreras/cursos solo de lejos (no chocan).

## 3. Orden recomendado y numeración tentativa

Criterio: (1) primero lo que desbloquea cadenas, (2) primero migraciones sin reescritura de datos, (3) las que tocan datos reales (28-C P1, 28A-5 P1, 25-A P5, SEC-3) cuando el flujo de smoke ya demostró que funciona, y siempre una por vez.

| Orden | V tentativa | Paquete | Por qué en este lugar | Riesgo |
|---|---|---|---|---|
| 0 | **V183** | Cert P2 (#561, ya numerada) | Ya tiene PR abierto; no renumerar. Es la que prueba el flujo | Nulo (tablas nuevas) |
| 1 | V184 | **AV-8a** (`read_at`) | Desbloquea AV-8b y AV-8c (FE de mockup aprobado). Una columna | Bajo; índice parcial sobre toda la tabla |
| 2 | V185 | **ST-4a** (tutor y emergencia) | Desbloquea ST-5a (alta con mockup aprobado) y 28-B P5. Columnas nullable | Bajo |
| 3 | V186 | **28A-1** (ajustes académicos) | Desbloquea AV-10, V-16, AT-4a. Una fila | Nulo |
| 4 | V187 | **PW-6** (push) | Desbloquea PW-7b. Tabla nueva. Antes cargar VAPID en el entorno | Nulo |
| 5 | V188 | **Cert P3** (constancia regular) | Cadena de certificados; tablas nuevas | Nulo |
| 6 | V189 | **AV-10** (email de avisos) | Ya con 28A-1; swap de check | Medio (nombre del constraint, escaneo) |
| 7 | V190 | **28A-5 P1** (publicación por ítem + backfill) | Alto valor para docentes pero con backfill: va con smoke con datos | **Alto** |
| 8 | V191 | **28-C P1** (modalidad) | Reescribe `program/course/ciclo`; destraba P2..P7 de 28-C y 28A-11 | **Medio-alto** |
| 9 | V192 | **28A-3** (rechazo + revertir) | Chica | Bajo |
| 10 | V193 | **Cert P9** (excepción + ajustes) | Tras P3 | Nulo |
| 11 | V194 | **E19-02** (medios de pago por instituto) | Alimenta E19-03/09 | Bajo |
| 12 | V195 | **SEC-3** (índice único webhook) | Hardening de MP; billing OFF, urgencia baja | Medio (duplicados) |
| 13 | V196 | **25-A P5** (alta duplicada) | Corrección de concurrencia con reescritura de datos. Pre-check obligatorio | **Medio-alto** |
| 14+ | V197.. | 28-B P8, 28-C P4, 28-C P8, 21.7, Cert P6/P7/P8a (si corresponden), 25-A P3, SEC-2b (solo si QA lo pide) | Valor menor o dependen de decisiones abiertas | Bajo-medio |
| fin | - | E19-10 CUT-1 | Depende de Q-A y de E19-01; el corte de facturación no se decide acá | tabla nueva |

Si Gabriel prefiere priorizar certificados antes que las cadenas de avisos/personas, 5 y 10 se adelantan sin conflicto; ninguna otra depende de ellas.

**Agrupación opcional (menos corridas de smoke):** AV-8a + ST-4a + 28A-1 son tres `alter table ... add column` triviales sobre tablas distintas y se podrían fusionar en un solo PR/una sola V si Gabriel prefiere menos turnos. Costo: pierden independencia de rollback (igual solo se restaura backup) y de revisión. No lo recomiendo para las que reescriben datos.

## 4. Cómo se numera y se mergea de a una

Reglas (de `docs/context/workflow.md`, `00 Índice` de specs, y el riesgo concreto de Flyway):

1. **Un solo turno de merge a la vez.** Hay un "puesto" de migración: solo el PR que ocupa el turno puede estar en estado "listo para mergear". Los demás quedan en draft con la rama preparada.
2. **Al tomar el turno** (no antes), sobre la rama del paquete:
   - `git fetch` y mirar `git ls-tree --name-only origin/develop backend/src/main/resources/db/migration/ | sort -V | tail -3` **y lo mismo con `origin/master`** (un hotfix a master puede haber tomado número; el workflow Backport lo trae a develop).
   - Mirar también los PRs abiertos con `gh pr list` por `V*.sql` en sus archivos.
   - Renombrar la migración al siguiente número libre (último + 1).
   - **Buscar el número viejo en los tests**: hay tests de migración con versión fija (`MigrationTestDatabase.migratedTo("179")` en `SectionShiftAndCodeMigrationTest`, y el que la spec 28-C pide, `TeachingModeMigrationTest` con `migratedTo("179")`). Deben apuntar a `número real - 1`. `grep -rn 'migratedTo(' backend/src/test` en cada turno.
3. **Rebase por merge de `origin/develop`** (regla del repo: sin reescribir historia compartida) y volver a regenerar los artefactos generados: `contracts/openapi.json`, `docs/api/error-catalog.md` (el `ErrorCatalogTest` lo exige).
4. **CI local completa** antes del PR (memoria: GitHub Actions no arranca jobs; se mergea con CI local). Más el **smoke de migración** (sección 5).
5. **Merge por Gabriel.** Recién entonces el siguiente paquete toma el turno y renumera.
6. **Por qué importa el orden estricto**: Flyway con `outOfOrder=false` (default) falla al arrancar una base que ya aplicó V190 si aparece una V188 sin aplicar. Después del release hay bases ya migradas (staging/prod), así que una migración mergeada "por debajo" de otra ya desplegada **rompe el arranque**. Mergear V190 antes que V189 solo es seguro si ninguna base la aplicó todavía; no contar con eso.
7. **Huecos**: Flyway no exige correlativas (ya hay huecos 119, 122, 124, 125, 128, 129, 147, 155, 175) pero sí crecientes al mergear. No dejar huecos a propósito.
8. Si la migración de un paquete resulta no necesaria (ej. Cert P6 sin tabla de lote), liberar su número: la numeración de la tabla de arriba es tentativa.

## 5. Smoke tras cada migración (`docs/release/migration-smoke.md`)

El documento actual cubre la cadena completa V110→V182 (escenarios vacío y con datos legacy). En la ventana hace falta la versión **incremental** de lo mismo, ya con la base en la versión previa:

1. Partir de una base en la versión anterior: copia del dump real de producción ya migrado, o `create database ... template` de una base migrada a V(N-1) (paso 2 del doc). Es más fiel con Flyway (opción A del doc, deja `flyway_schema_history` y valida checksums) que con `psql`.
2. Correr los diagnósticos de solo lectura de la migración nueva (patrón de `docs/release/pre-migration-checks.sql`): agregar al archivo la condición de cada migración que escribe o restringe datos. Específicas:
   - 28-C P1: ciclos sin carrera ni curso; franjas con aula nula.
   - 28A-5 P1: `select count(*) from (select distinct section, type, sequence from grade_item)` antes, igual cantidad de filas en `section_grade_item_publication` después; comisiones sin docente titular.
   - 25-A P5: la query de duplicados activos; revisión humana antes del `update`.
   - SEC-3: `select x_request_id, count(*) ... having count(*) > 1`.
   - AV-10: nombre real del constraint de `notification_delivery`.
3. Aplicar **solo el archivo nuevo** (`apply.sh "$MIG" N N`) y confirmar `OK N..N`; con Flyway, `flyway info` sin pendientes.
4. Arrancar el backend contra esa base (paso 6 del doc, `JWT_SECRET` ≥ 32 caracteres) y confirmar: arranca con `ddl-auto=validate` sin error de esquema (esto es lo que detecta columnas mal nombradas), y BILLING sigue como lo dejó el release (`BILLING|f|OFF|...` si se decidió OFF; el doc dice que el default lo fija `InitialBillingModeRunner` solo si nunca se tocó).
5. Conteos antes y después de las tablas tocadas; guardar la salida en el PR.
6. Correr los tests de migración del paquete (`./mvnw -q test -Dtest='*Migration*'`) y la suite de arquitectura.
7. Cada ~4 migraciones, repetir el recorrido completo **V110→última** desde el dump, para detectar interacciones entre migraciones nuevas (el doc de smoke debería actualizar su techo; hoy dice `111 182` fijo).
8. **Rollback**: no existe undo. Como en el release: backup antes de cada merge a la base real y restaurar. En local alcanza con descartar la base de smoke.

No verificado en este plan: ejecución real con Flyway sobre la secuencia nueva, tamaño real de las tablas de producción (no hay conteos en las notas), y si la base de producción de master tiene datos reales (la memoria de proyecto dice "todo es local/demo" al 9-oct; el release lo cambia).

## 6. Qué agentes pueden prepararse en paralelo

**Se puede preparar sin mergear**: la rama completa con código, tests y migración con un número **provisional** (el de su fila de la tabla 3), en draft y sin abrir el turno. Límites de máquina (memoria): máx. 2 Maven y 3 Vitest a la vez, así que se prepara de a dos backends, no los 14.

Pares sin choque de archivos (módulos distintos):

| Carril | Paquetes | Choques posibles |
|---|---|---|
| A (identity / enrollment) | ST-4b (sin migración, adelantarlo) -> ST-4a | `ProspectService`, `RequestRateLimitFilter`; matriz CSV |
| B (announcement / notification) | AV-8a -> AV-10 | `NotificationType`, `UserPreferenceEventResolver` (switch exhaustivo) con 28A-3 y 28A-5; hay que mergear de a uno |
| C (academic) | 28A-1 -> 28A-5 P1 -> 28A-5 P2 | `Institution.java`, matriz, openapi |
| D (graduation) | Cert P2 (#561) -> P3 -> P9 | `graduation/certificate/**`; matriz; solo se serializa por dependencia |
| E (platform / push) | PW-6, E19-02 | `SecurityConfig`/matriz; carriles distintos del resto |

Pares recomendados de a dos, para que el siguiente turno ya esté listo cuando termina el anterior:
- Mientras corre el smoke y el merge de V184 (AV-8a): preparar ST-4b/ST-4a y 28A-1.
- Cuando AV-8a mergea: pasar AV-10 y PW-6 a "preparar"; ST-4a a "turno".
- 28A-5 P1 y 28-C P1 se preparan **solas** (cada una con su smoke con datos), no en pares: son las dos con reescritura/backfill y conviene que el agente que las prepara las pruebe contra el dump.

**Riesgo de rebase** (lo que se rompe al mergear otra migración debajo):
1. **Renombre del archivo y de los tests con versión fija** (ver punto 2 de la sección 4). Un agente que olvide actualizar `migratedTo("N-1")` falla recién en CI local.
2. **`contracts/openapi.json`** y **`authorization-matrix.csv`**: cada paquete agrega líneas al final del CSV; dos paquetes seguidos chocan en las mismas líneas finales. Resolver siempre juntando ambos; el openapi se regenera.
3. **`docs/api/error-catalog.md`**: generado, nunca editar a mano: regenerar tras el rebase.
4. **`NotificationType` y `UserPreferenceEventResolver`**: AV-10, 28A-3, 28A-5 y otros agregan casos; si dos ramas los agregan sin haber mergeado, el segundo debe re-agregar sobre el merge. Esos switches son exhaustivos: un caso faltante rompe la compilación.
5. **Stores de ArchUnit** (`archunit-frozen`): solo se borran líneas; conflicto trivial.
6. **`Institution.java`, `AcademicSettingsRequest/Response`** entre 28A-1 y AV-10: AV-10 debe rebasar sobre 28A-1 antes de abrir su turno, no al revés.
7. **Seeds** (`LocalSeedRunner`, `DemoSeed`): ST-4a (birthDate obligatoria) y 28-C P1 (teachingMode obligatorio) rompen seeds y fixtures ajenos; avisar a los otros agentes para que no creen alumnos/carreras sin esos campos. Pedir `git merge origin/develop` frecuente.
8. **Datos de demo** (base 5433, rama `demo/seed-data`): migrar la demo en el mismo orden; la demo no se mergea.

Regla para todos los agentes: preparar con el número provisional, no pedir turno hasta que el anterior esté en `origin/develop`, y al tomar el turno hacer el paso 2 de la sección 4 completo.

## 7. Qué decidir antes de abrir la ventana

1. Orden de la tabla 3 (en particular si certificados va antes que avisos/personas).
2. Decisión 2 de Readiness 4 (AT-4a con 5 días fijos): evita bloquearlo por 28A-1.
3. Decisión 3 de Readiness 4 (sumar DNI del tutor y parentesco a la misma migración de ST-4a): si no se decide antes, quedaría una migración extra.
4. Si hay datos reales en producción después del release: 25-A P5 y SEC-3 pasan de "fixes" a "migraciones con revisión de datos".
5. Q6 de certificados (¿número de registro correlativo?): decide si existe V de P7.
6. Cuántas migraciones por semana se aceptan: cada turno lleva rebase + CI local + smoke + merge de Gabriel; 14 migraciones son al menos 14 turnos secuenciales.
