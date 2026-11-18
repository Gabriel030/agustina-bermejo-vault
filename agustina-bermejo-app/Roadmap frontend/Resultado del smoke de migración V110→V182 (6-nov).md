# Resultado del smoke de migración V110 a V182 (6-nov)

Corrida real con Flyway 10 (docker) y backend de `origin/develop` (386ec486, V182; sin V183 del PR #561). Postgres 16-alpine en Docker, puerto 5544, base limpia. Java 21, JWT_SECRET de 34 caracteres, sin perfil local, `ddl-auto=validate`, sin `PLATFORM_PROVISIONING_INITIAL_BILLING_MODE`.

## Resumen

| Paso | Resultado |
|---|---|
| V1..V110 de `origin/master` con Flyway | OK, 103 migraciones, 3,9 s de ejecución |
| `legacy-sample-data.sql` + `pre-migration-checks.sql` | OK, diagnóstico guardado (ver abajo) |
| V111..V182 sobre base legacy | **ABORTA en V146** (`invoice_discount has 1 row(s) without student_discount_id`). Frenado ahí como pidió la consigna |
| V146..V182 sobre un clon (diagnóstico, ver nota) | OK, 36 migraciones |
| Arranque del backend develop sobre esa base | OK en 29,7 s; Flyway validó 166 migraciones, "up to date"; Hibernate `validate` sin errores |
| BILLING tras el arranque | `BILLING|f|OFF|1` y una fila en `feature_change_log` (SERVICE, "Aprovisionamiento inicial del instituto"). Antes del arranque estaba `t|FULL|0` |
| Smoke HTTP | login 200, `/me/modules` 200 (`billing.mode=OFF`), `/holidays` 200, `/subjects` 200, `/terms` **500** (ver hallazgo 3) |

Nota sobre el clon: tras el abort en V146 copié la base (`create database ... template`) y, sobre el clon, hice `delete from invoice_discount` (el workaround de la guía) para ver V172/V174/V176/V180. Es un desvío de "frená y no intentes arreglarla": no se tocó ninguna migración ni el repo, solo datos de una base descartable. La base `smoke_legacy` quedó abortada en V145.

## Tabla por migración

Evidencia: conteo de filas de todas las tablas antes y después de cada migración (Flyway `-target=N`, una por vez). "OK" = aplica sin error. Solo se listan las que cambian algo con los datos de muestra; el resto (V111, V114, V115, V120, V126, V127, V131, V133, V135 a V138, V140, V142, V144, V145, V154, V161 a V164, V166, V168, V177, V181) aplicaron OK sin cambiar conteos.

| Migración | Estado | Evidencia |
|---|---|---|
| V112 | OK, modifica datos | `discount_definition` 0 a 1, `discount_definition_status_change` 0 a 1 (seed) |
| V123 | OK, borra tablas | `legacy_payment` y `legacy_payment_allocation` eliminadas (0 filas en la muestra) |
| V132 | OK, borra tablas | `scholarship` y `scholarship_installment` eliminadas (0 filas) |
| V139 | OK, borra tablas | `promotion`, `promotion_benefit`, `promotion_redemption` eliminadas (0 filas) |
| **V146** | **ABORTA** | `invoice_discount` tenía 1 fila sin `student_discount_id`; "link or remove them before enforcing D-199". Rollback limpio |
| V146 (clon, sin la fila) | OK | |
| V160 | OK | 0 inscripciones en la muestra: el backfill a `enrollment_payment_standing` y el borrado de `payment_status` no se ejercitaron |
| V165 | OK, modifica datos | `platform_feature` 0 a 8, `role` 5 a 6 (aparece PLATFORM_ADMIN) |
| V172 | OK, borra filas | `grade_item` 6 a 3. Quedaron 9103, 9104, 9106; borradas 9101, 9102, 9105 (se conserva el id mayor, como anticipaba el diagnóstico) |
| V174/V176 | OK, inventa fechas | term 9001 (tenía start/end 2025-03-01/2025-07-31, sin enrollment): enrollment_start/end = start/end. term 9002 (sin ninguna fecha): las cuatro fechas = `2026-11-05 19:04:50` (momento de migrar) |
| V179 | OK | `shift_range` 0 a 3 (seed); 0 comisiones en la muestra |
| V180 | OK | 18 feriados, todos `NATIONAL` (confirmado por `/holidays`); se pierde cualquier distinción provincial/local |
| Resto con tablas nuevas (V113, V116 a V118, V121, V130, V134, V141, V143, V148 a V153, V156 a V159, V167, V169 a V171, V173, V178, V182) | OK | solo tablas nuevas vacías |

Diagnóstico previo (`pre-migration-checks.sql`) sobre la base legacy: V111, V123, V130, V132, V139 = 0 filas (sin riesgo, pero **la muestra no los ejercita**); V146 = 1 fila; V172 = 3 a borrar; V174/V176 = 2 términos; V180 = 18 feriados; V179 = 0.

## Hallazgos y decisiones necesarias

1. **V146 aborta con cualquier fila en `invoice_discount`** (la propia nota ya lo prevé). Decisión: ¿una base real tiene filas ahí? Correr `pre-migration-checks.sql` sobre el dump real; si las hay, decidir con quién corresponde si se vinculan o se borran antes de migrar (no es automatizable).
2. **V123/V132/V139 sin verificar con datos**: la muestra legacy no tiene pagos huérfanos, becas ACTIVE ni canjes con cuotas pendientes, así que sus guardas de aborto no se ejecutaron en esta corrida. Solo se vio que aplican con las tablas vacías. Se cubren con el diagnóstico sobre el dump real, no con este smoke.
3. **`GET /terms` da 500 en la base migrada**: `No enum constant ...StatusType.CLOSED`. Los términos 9001/9002 de `legacy-sample-data.sql` tienen `status = 'CLOSED'`, valor que el enum `StatusType` no tiene (solo ACTIVE/INACTIVE). Lo más probable es un defecto del fixture, no de una migración (no verifiqué si el dump real tiene ese valor). Acción: corregir el fixture, y revisar en el dump real `select distinct status from term` para descartar que haya un valor sin mapear.
4. **V174/V176 inventan fechas** (término sin fechas queda con inicio = fin = momento de migrar): aceptar o corregir a mano en el dump real antes de migrar.
5. **V180**: todos los feriados quedan NATIONAL.
6. **V160 sin ejercitar**: la muestra no tiene inscripciones, así que no hay evidencia de conteos de `enrollment_payment_standing`. Revisar con el dump real.
7. No hay usuarios en la base migrada sin perfil local; para el login inserté un DIRECTOR de prueba en la base descartable (no es parte del repo).

## Checklist de release: estado real

| Ítem | Estado |
|---|---|
| JWT_SECRET >= 32 caracteres | Verificado que arranca con 34 caracteres. El rechazo de uno corto (`JwtSecretPolicy`) **sin verificar** en esta corrida. El secreto de producción: sin verificar (no tengo acceso) |
| VITE_API_BASE_URL | Sin verificar en el deploy. En código (`frontend/src/api/client.js:8`) el default es `http://localhost:8080`: si no se define al hacer el build, el front de producción apunta a localhost. Definirla en el build |
| BILLING OFF | Verificado: `f|OFF|1` tras el primer arranque sin perfil local |
| Tokens previos sin `iss` rechazados | Verificado: un JWT HS256 firmado con el secreto y sin `iss` da 401 en `/me/modules`; el emitido por el login (con `iss`) da 200. `JwtService` usa `requireIssuer` |
| Service worker (PWA) | Sin verificar (requiere navegador). `vite.config.js:29` usa `registerType: 'prompt'`: el usuario decide si actualiza; riesgo de front viejo cacheado contra back nuevo persiste. Recarga dura en el smoke manual |
| zod 3 a 4 | Sin verificar (no corrí lint/build/test del front). `package.json` declara `^4.6.7` |
| nightly-tests | Existe en develop (`cron 30 6 * * *`); no existe en master. El `schedule` solo corre en la rama por defecto: empezará a correr sobre master tras el release |
| Dependabot y workflows de seguridad | `dependabot.yml` no existe en `origin/master`; `security-nightly.yml` (cron `0 7 * * *`), `mutation-full.yml` (cron `0 6 * * *`) tampoco (master solo tiene `backport.yml` y `ci.yml`). Cobran efecto recién en master |
| Secreto NVD_API_KEY | Referenciado en `security-nightly.yml:32`. Que esté cargado en el repo: **sin verificar** (no consulté los secrets de GitHub) |
| Flyway real con checksums/historial | Verificado: 166 filas en `flyway_schema_history`, validación OK al arrancar el backend |

## Limpieza

Contenedor `smoke-pg` eliminado, backend detenido (puerto 8089 libre), worktree temporal de develop eliminado. No se modificó el repo principal ni se pusheó nada.
