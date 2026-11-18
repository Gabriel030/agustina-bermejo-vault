# Plan de release develop → master

Fecha de análisis: 2026-11-05. Solo lectura sobre `origin/develop` @ `189d02a9` y `origin/master` @ `62299692`. No se corrió Maven ni Docker. Lo marcado **[NO VERIFICADO]** requiere acción de alguien más.

## 1. Estado del gap (números verificados)

| Dato | Valor |
|---|---|
| Commits en develop que master no tiene (`git rev-list origin/master..origin/develop`) | 1783 |
| Commits solo en master | 18 (todos de sincronización o historia vieja, ver 2) |
| Archivos distintos (`git diff --shortstat origin/master origin/develop`) | 4084 (+264.520 / -21.289 líneas) |
| Último commit de master | 12-oct-2026, "Sincronizar master con develop ... (#213)" |
| Merge-base | `3d783997` (3-sep-2026) |
| Migraciones Flyway | master: 103 archivos, hasta V110. develop: 166 archivos, hasta V182. Hay 63 archivos nuevos (hay huecos de numeración: 119, 122, 124, 125, 128, 129, 147, 155, 175; es válido, Flyway no exige correlativas) |
| Endpoints (contracts/openapi.json) | master 320 operaciones, develop 431: +116 agregadas, 5 removidas |
| Schemas OpenAPI | master 227, develop 382: +163, -8 |
| Workflows | 12 archivos de CI distintos (ci.yml reescrito, 3 workflows nuevos, scripts de shards) |

Los 4084 archivos incluyen 88 archivos que existen en master y no en develop. Son clases de billing legacy (Payment, Promotion, Scholarship, etc.) y otros refactors de paquetes, borrados a propósito en develop (migraciones V123, V132, V139 las acompañan).

## 2. Contenido exclusivo de master

**No hay.** El árbol de master (`7a0a8b7f...`) es idéntico al árbol de los commits `41b74a66` y `5a4ae305` de develop (12-oct). Es decir, master == develop de ese día, byte a byte. Los 18 commits solo-master son los squash "Sincronizar master con develop" (#67 a #213), merges de PRs viejos de sep-2026 y dos commits de dic-2025. Ningún hotfix real. Por lo tanto, `git diff origin/develop origin/master` es exactamente el inverso del avance de develop desde el 12-oct y no hay nada que portar a develop antes de cortar.

## 3. Riesgos

### 3.1 Cadena Flyway V111..V182

Prerrequisito de todo: la base de producción/staging tiene que estar exactamente en V110 con checksums iguales a master (no hay evidencia en el repo de que las migraciones ya aplicadas se hayan editado; **[NO VERIFICADO]** con `git diff origin/master origin/develop -- db/migration` filtrando modificadas: el diff muestra solo 63 archivos Agregados, 0 modificados, 0 borrados, o sea no se tocó ninguna migración ya aplicada).

Migraciones con riesgo de datos:

| Migración | Qué hace | Qué asume / riesgo | Sev. |
|---|---|---|---|
| V172 `grade_item_unique_slot` | `DELETE` de calificaciones duplicadas (conserva el id mayor) por inscripción+tipo+secuencia y crea índices únicos | **Borra datos** sin respaldo. Si hay duplicados reales, se pierden notas viejas. Hacer conteo previo de duplicados en el dump | Alta |
| V123 `drop_legacy_payment` | Drop de `legacy_payment` y `legacy_payment_allocation` | Tiene guarda: aborta si hay asientos de cuenta corriente o fuentes de imputación que apuntan a pagos solo-legacy. Si aborta, la base no migra ("regenerar la base") | Alta si hay datos reales |
| V132 `drop_legacy_scholarship` | Drop de becas legacy; desactiva un trigger de inmutabilidad y pone `student_discount_id = null` | Aborta si hay becas `ACTIVE` legacy. Tablas borradas sin backfill | Alta si hay datos reales |
| V139 `retire_legacy_promotion` | Reescribe `invoice_discount` (PROMOTION a COHORT_PROMOTION, desactivando trigger) y borra promociones legacy | Aborta si hay canjes con plan abierto y cuotas pendientes. Pierde datos de promociones legacy | Alta si hay datos reales |
| V146 `invoice_discount_consumption_integrity` | `student_discount_id SET NOT NULL` + FK + índice único parcial | Aborta si hay `invoice_discount` sin `student_discount_id` o colgantes. Depende de que V139 haya dejado `student_discount_id = null` para COHORT_PROMOTION: **[NO VERIFICADO]** que esa secuencia no choque en una base con descuentos legacy (V139 pone null y V146 exige no-null; hay que probarlo con un dump con descuentos) | Alta |
| V160 `drop_enrollment_payment_status` | Copia `payment_status` a `enrollment_payment_standing` (usa `current_date`) y borra 4 columnas de inscripciones | Irreversible tras el drop; `last_closed_month` se fija al mes anterior a la fecha de ejecución | Media |
| V174 / V176 `term` NOT NULL | Rellena fechas nulas con heurísticas (`now()`, `+1 year`) y pone NOT NULL + CHECK | Fechas inventadas para períodos con datos nulos. Si algún `term` queda con `enrollment_end < enrollment_start` lo corrige silenciosamente | Media |
| V180 `holiday_name_and_type` | `name = description`, `type = 'NATIONAL'` y SET NOT NULL | `description` era NOT NULL en V33, seguro. Todo feriado queda NACIONAL | Baja |
| V179 `section_shift_and_code` | Tablas nuevas, backfill de `shift` y `code` de secciones | Backfill sobre todas las secciones; el código generado depende de `term` (tipo y año) | Media |
| V111 | Aborta si hay versión de config de avisos de cobranza PROPOSED o SCHEDULED; elimina tabla temporal | Hay que resolver propuestas pendientes antes | Media |
| V165 | Crea `platform_feature` y rol `PLATFORM_ADMIN`; inserta BILLING = enabled/FULL | **Facturación queda ENCENDIDA (FULL) en bases migradas**, no apagada. Ver 3.4 | Alta (decisión de producto) |
| V182 `student_lifecycle` | Agrega columnas a `person` y `student`, tabla de cambios | Aditiva; `registered_at` queda nulo en alumnos existentes | Baja |
| V177 | Índices (`create index if not exists`) sobre `subject_section` y matrículas | Lock de escritura corto durante la creación (sin `concurrently`); irrelevante con tablas chicas | Baja |
| Resto (V112-V159, V161-V171, V173, V175/V178/V181) | CREATE TABLE/ALTER aditivos y reemplazo de constraints CHECK (drop + add) | Las constraints nuevas validan filas existentes: si hay valores fuera del conjunto, falla. No revisadas una por una | Baja-Media |

Lo que **no** se pudo verificar sin Docker: que la cadena completa V110 a V182 aplique sobre una base con datos reales (el CI solo prueba contra base vacía vía Testcontainers). Es el ítem crítico del checklist.

### 3.2 Contrato OpenAPI (`contracts/openapi.json`)

Comparación automática de ambos archivos (script ad hoc, solo lectura):

- **Removidos (breaking real):** `POST /payments`, `POST /program-enrollments/{id}/scholarships`, `POST /course-enrollments/{id}/scholarships`, `POST /students/{studentId}/reenrollment/course/{courseId}`, `POST /students/{studentId}/reenrollment/program/{programId}`. Schemas removidos: `CreateScholarshipRequest`, `PaymentAllocationRequest/Response`, `PaymentResponse`, `RegisterPaymentRequest`, `ScholarshipResponse`, `ReinstateEnrollmentRequest`, `Percentage`.
- **Breaking en respuestas:** `CollectionReminderSettingsValues` perdió 7 propiedades (daysAfterIssueReminder, etc.; reemplazadas por calendario por grupo, V111).
- **Request:** ningún `*Request` ganó propiedad requerida ni perdió propiedades. Único cambio de request: el body de `POST /attendance/{id}/reject-justification` ahora es requerido.
- **Aditivo:** 116 operaciones nuevas, 163 schemas nuevos, muchos campos nuevos en respuestas y varios cambios de `type: string` a `['string','null']` (cosmético para el cliente).
- El frontend vive en el mismo repo y se despliega junto, así que el breaking solo importa si hay clientes externos o front y back se despliegan desacoplados (el service worker de PWA, ver 3.5, puede servir un front viejo contra el back nuevo). **[NO VERIFICADO]** si hay clientes externos.

### 3.3 Variables de entorno y propiedades nuevas

Todas las nuevas en `application.properties` tienen default (`${VAR:default}`), salvo `jwt.secret=${JWT_SECRET}` que ya existía en master (3 ocurrencias en master). No hay variables nuevas obligatorias. Cambios de comportamiento por default:

| Propiedad | Default nuevo | Observación |
|---|---|---|
| `spring.servlet.multipart.max-request-size` | 10MB (antes 5MB) | además límites Tomcat (swallow 2MB, form 2MB), headers 16KB |
| `server.forward-headers-strategy` / `TRUSTED_PROXIES_REGEX` | `none`, proxies solo loopback | **Si producción está detrás de un proxy/balanceador, hay que setear `FORWARD_HEADERS_STRATEGY` y `TRUSTED_PROXIES_REGEX`**; si no, el rate limit por IP verá la IP del proxy |
| `app.rate-limit.*` | refresh 30/min, reset-password 10/min, prospects 10/min, lectura 600/min, escritura 120/min por usuario | Límites nuevos. Revisar que no muerdan a usuarios reales |
| `spring.data.web.pageable.max-page-size` | 200 | Pedidos con `size` mayor se recortan (puede romper listados que pedían todo) |
| Pool Hikari | max 20, timeouts de conexión/socket/query (60 s) | Revisar contra `max_connections` de Postgres |
| `app.mail.transactional.provider` | `mock` | **Sin setear `TRANSACTIONAL_MAIL_PROVIDER`, los mails transaccionales no salen.** [NO VERIFICADO] cuáles otros valores válidos existen |
| `platform.provisioning.initial-billing-mode` | `OFF` en application.properties, `FULL` en application-local | Aplica solo al aprovisionar instituto nuevo; no afecta bases migradas (ver 3.4) |
| `resilience.default.enabled` | `false` | circuit breaker apagado por defecto |
| `billing.receipt-review.alert-after-business-days` | 3 | alerta de comprobantes |
| `mercadopago.*-timeout-ms` | 3000/3000/10000 | |

docker-compose.yml, docker-compose.qa.yml y `frontend/.env.example` no cambian entre ramas. Secrets de CI: ni ci.yml ni los workflows nuevos usan `secrets.*` (grep sin resultados); usan solo `GITHUB_TOKEN`. El pipeline de despliegue real no está en el repo: **[NO VERIFICADO]** dónde/cómo se despliega producción (no hay Dockerfile de app en el repo).

### 3.4 Módulos apagados por defecto (facturación)

Dos mecanismos distintos que conviene no confundir:
1. `platform_feature` (V165): en una base **migrada**, el `INSERT` deja `BILLING = enabled, FULL`, `ANALYTICS`, `PAYMENT_METHOD_CASH/BANK_TRANSFER`, `BILLING_NOTIFICATIONS` encendidos, y `FISCAL_INVOICING`, `PAYMENT_METHOD_GATEWAY`, `EXTERNAL_BILLING` apagados. O sea, el release **enciende el motor v2 de facturación** en la base existente. Si se quiere salir con facturación fuera (decisión previa: "facturación fuera del MVP"), hay que apagarla con una operación de PLATFORM_ADMIN justo después de migrar (o editar la fila antes). **Decisión de producto pendiente.**
2. Rol `PLATFORM_ADMIN` se crea por migración, pero el usuario que lo use hay que provisionarlo aparte (`/platform/provisioning/...`); **[NO VERIFICADO]** el procedimiento operativo.

Los jobs programados (`MonthlyInstallmentIssuanceJob` y otros) corren si el módulo está activo. Con BILLING FULL y datos reales podrían emitir facturas en el primer ciclo nocturno.

### 3.5 Dependencias nuevas

- **pom.xml (+159 líneas):** sin dependencias de runtime nuevas; agrega `junit-platform-launcher` (test), `maven-dependency-plugin` y perfiles/plugin JaCoCo. Spring Boot no cambia (a confirmar con el diff completo del pom; solo vi artifactIds agregados).
- **package.json:** `@tanstack/react-table 8.21.3`, `recharts 3.8.0` (en runtime), **`zod` 3 a 4 (major)**, `vite-plugin-pwa ^1.3.0` y `workbox-*` (PWA con service worker: caché de assets, riesgo de front viejo cacheado en navegadores), `axe-core`, `vitest-axe`, `ajv`, `ajv-formats` (dev). Script `build:check` con verificación de tamaño de bundle. Hay íconos PWA nuevos.
- Verificado que ZXing no está todavía.

## 4. CI que exige master

- Master no tiene protección de rama clásica (la API devuelve 404 "Branch not protected"). Existe un ruleset activo "pull request approval" con `ref_name.include = []` (no pude confirmar si apunta a master o a nada) que pide 1 aprobación y bloquea borrado y force-push; **no exige status checks**. **[NO VERIFICADO]** qué ramas cubre realmente; si cubre master, el usuario no podrá mergear su propio PR sin bypass.
- `ci.yml` corre en `pull_request` y `push` a `develop` y `master`. El PR `release/*` ejecuta el ci.yml de develop (workflow del head). Jobs en develop: `changes`, `backend-contract`, `backend-tests` (shards), `coverage-report`, `backend-extra-tests`, `mutation`, `test-report`, `test-report-comment`, `backend` (agregador), `frontend-tests`, `frontend-checks`, `frontend` (agregador). Master hoy tiene el CI viejo (backend-changes/build/tests, frontend). Si algo (como en el memo de CI) exige nombres de checks por rama, no hay evidencia.
- Un release toca >4000 archivos: `detect-changes.sh` marcará backend y frontend, así que corre todo (incluye PIT `mutation` y shards); es el peor caso de tiempo. Cuidado con el tope de 20 jobs concurrentes.
- Workflows nuevos: `mutation-develop-cold.yml`, `mutation-full.yml`, `nightly-tests.yml` (cron 06:30 UTC). **Los `schedule` solo corren desde la rama por defecto, y la default es `master`**: después del release, el nightly empieza a correr sobre master (no corría antes). Anotar costo/ruido.
- `backport.yml` es idéntico en ambas ramas; un merge desde `release/*` no dispara backport.

## 5. Checklist de pre-release

| # | Paso | Requiere | Quién |
|---|---|---|---|
| 1 | Sacar dump de la base de producción/staging actual (esquema V110, con datos) y anonimizar si corresponde | acceso a la base | Gabriel |
| 2 | Smoke de migración: levantar Postgres en Docker (misma versión que prod), restaurar el dump V110, arrancar el backend de `release/*` con Flyway y verificar que llega a V182 sin error. Probar también la variante "base con datos legacy" (becas activas, promociones, pagos legacy, notas duplicadas) | Docker + Maven/Java 21 | agente con slot libre o Gabriel |
| 3 | Contar antes/después: filas de `grade_item` (V172), `invoice_discount`, `student_discount`, `term` con fechas nulas, `holiday`, inscripciones y `enrollment_payment_standing` (V160) | Docker | idem |
| 4 | Backend completo en local: `cd backend && ./mvnw clean verify` | Maven + Docker | agente con slot (la CI lo corre igual en GitHub, ver workflow.md sección 3) |
| 5 | Frontend: `npm ci && npm run lint && npm run build:check && npm run test` (Node 22) | Node | cualquiera |
| 6 | Regresión Karate / matriz de permisos si existen (ver `docs/context/testing.md`) | Docker + Maven | agente con slot **[NO VERIFICADO]** nombre exacto del comando |
| 7 | Verificar `contracts/openapi.json` regenerado (OpenApiSnapshotTest) sin diff | Maven | CI |
| 8 | Smoke manual del front tras el deploy (login, Inicio, un flujo por rol; PWA: recargar duro / limpiar service worker) | navegador | Gabriel |
| 9 | Definir variables de entorno de producción (proxy confiable, proveedor de mail, rate limits) y estado inicial de BILLING | decisión | Gabriel |
| 10 | Backup de la base inmediatamente antes de migrar | acceso | Gabriel |

## 6. Estrategia recomendada

**Un solo release grande, cortado desde un `develop` congelado, precedido por el smoke de migración sobre dump.** Criterios:

- No hay forma limpia de partir en olas: develop es una historia lineal de 1783 commits, las migraciones son una cadena (V146 depende de V139, V160 de V151, etc.), y el código de billing v2 cutover borra el legacy. Partirlo exigiría cortar sobre un commit intermedio de develop que nunca fue una unidad probada, o cherry-picks de cientos de commits. Cada ola intermedia necesitaría su propio smoke, duplicando el riesgo.
- Lo que sí se puede escalonar es la **activación**, no el código: salir con `BILLING` apagado (o en modo MIRROR) vía `platform_feature` y encenderlo en una segunda etapa. Eso reduce el riesgo del motor de facturación sin partir la rama.
- El valor del punto único es que el riesgo real está concentrado en un puñado de migraciones (V123, V132, V139, V146, V160, V172, V174/V176) que se prueban de una vez contra un dump.

Si el smoke de migración falla por datos legacy, la alternativa es una ola previa solo-datos (saneamiento manual de la base en V110: resolver becas activas, promociones abiertas, notas duplicadas) y recién ahí el release, no partir el código.

**Orden:**
1. Decidir qué PRs entran (ver 7), mergearlos, congelar develop.
2. `git checkout -b release/2026-11 origin/develop`, PR contra `master` (lo abre el usuario; merge squash como en los sync anteriores: el árbol resultante igualará a develop).
3. Smoke de migración y checklist 2 a 6 sobre la rama release.
4. Backup, merge, deploy, correr migraciones, apagar/ajustar BILLING según decisión, smoke manual.
5. Tras el merge: master == develop; `nightly-tests` empieza a correr; confirmar que no se creó un PR de backport (no debería, rama `release/*`).

**Rollback:** Flyway no tiene undo. V123/V132/V139/V160/V172 borran tablas, columnas o filas, así que el rollback real es **restaurar el backup de la base** de antes de migrar y volver a desplegar la imagen de master (62299692). No hay rollback parcial de esquema. Conservar el dump hasta validar. Para el front, revertir y tener en cuenta el service worker (los clientes pueden quedar con el bundle nuevo cacheado).

## 7. PRs abiertos y ramas en curso

| Item | Estado verificado | Recomendación |
|---|---|---|
| #557 "Hub de aprobaciones del Director..." | abierto, no draft, MERGEABLE, checks verdes (2 pendientes), sin migraciones | Mergear antes del corte (solo front) |
| #556 "Campana de notificaciones..." | abierto, no draft, mergeable UNKNOWN, checks en verde, sin migraciones | Mergear antes del corte (solo front) |
| #117 Prometheus/Grafana (Épica 17.4) | draft, CONFLICTING, sin migraciones | Dejar afuera; no bloquea |
| `feat/cert-p2-engine` | solo rama remota, sin PR abierto, trae **V183** | **Frenar**: no incluirlo en el release. Mergearlo después, sobre V182, sin renumerar |
| `feat/l3-p1-student-lifecycle` (V182) y `feat/section-shift-and-code` (V179) | su contenido ya está en develop (V179 y V182 están en develop) | Nada que hacer; son ramas ya integradas |
| Agentes en curso | **[NO VERIFICADO]** el listado actual; no hay otros PRs abiertos en `gh pr list` | Pedir que no abran migraciones nuevas ni toquen billing/Flyway desde el congelamiento hasta el merge del release |

Regla de congelamiento propuesta: desde que se corta `release/*`, los fixes del release entran a la rama release (y se mergean también a develop); lo nuevo sigue en develop con migraciones ≥ V183.

## Tabla corta de riesgos

| Riesgo | Sev. | Mitigación |
|---|---|---|
| Migraciones abortan o pierden datos sobre base real (V123, V132, V139, V146, V172) | Alta | Smoke con dump V110 + datos legacy; backup; conteos antes/después |
| V172 borra calificaciones duplicadas sin aviso | Alta | Contar duplicados antes; aprobar la pérdida |
| BILLING queda encendido (FULL) en bases migradas | Alta | Decidir estado y apagarlo/ponerlo en MIRROR justo tras migrar |
| Sin rollback de esquema | Alta | Backup + imagen de master para volver |
| Endpoints removidos (pagos, becas, reenrollment) y `CollectionReminderSettingsValues` | Media | Confirmar que no hay clientes externos; front y back juntos |
| Defaults nuevos: proxy/IP, rate limits, mail `mock`, paginado 200 | Media | Definir variables de producción antes del deploy |
| Fechas inventadas en `term` (V174/V176), `holiday` todo NACIONAL | Media | Revisar `term` con fechas nulas en el dump |
| PWA/service worker cachea front viejo; zod 3 a 4 | Media | Smoke manual con recarga dura |
| CI de un PR de 4084 archivos (todos los jobs, PIT) y ruleset sin confirmar | Media | Verificar ruleset de master; tiempo estimado alto |
| nightly empieza a correr en master | Baja | Esperado; avisar |
| Contenido exclusivo de master perdido | Ninguno | Verificado: árbol de master == develop@41b74a66 |

**Recomendación:** un solo release desde develop congelado (tras mergear #556 y #557, dejando afuera #117 y `feat/cert-p2-engine`/V183), condicionado a pasar el smoke de migración desde un dump V110 con datos legacy; escalonar solo la activación de facturación vía `platform_feature`; rollback por restauración de backup.


## Ver también

- [[Plan de ventana de migraciones (post-release)]]: orden, numeración (V184+), smoke y preparación en paralelo de las migraciones que esperan al corte (V183 = #561).
