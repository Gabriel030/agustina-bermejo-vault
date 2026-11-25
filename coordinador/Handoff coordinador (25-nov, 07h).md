---
proyecto: agustina-bermejo-app
tipo: handoff del coordinador
fecha: 2026-11-25 (10:20 UTC, 07:20 hs Buenos Aires)
---

# Handoff del Coordinador (25-nov, mañana)

Reemplaza al handoff del 24-nov 01h. Relevo de coordinador-4 (session_01JBHG1DVQ8x7xxNCVcaDH5i, ~710k de contexto, pasó el tope de 250k) por coordinador-5.

## Reglas permanentes de Gabriel
Solo Sonnet/Haiku (nunca Opus). Castellano, tablas, horario Buenos Aires (UTC-3). Solo se le lleva lo que únicamente él decide, agrupado (AskUserQuestion con opciones y recomendación; si la interfaz se corta, las preguntas van en texto con letras). Sesión silenciosa, sin acuses. Estado en GitHub. Nunca rodear una denegación del clasificador: la autorización de Gabriel tiene que escribirla él directo en la sesión que ejecuta la acción (una relayada por el coordinador no alcanza). Commit/push del vault autorizado por Gabriel el 24-nov. `contract-break-approved` solo tras verificar el diff con `scripts/contract-diff.sh` y con autorización o decisión previa de Gabriel; luego cerrar y reabrir el PR. Archivar sesiones: instrucción directa de Gabriel («archivá sesiones viejas»), solo las completadas y cuyo PR ya se mergeó; las relevadas solo tras `RELEVO RECIBIDO`.

## Decisiones de proceso de Gabriel (24 y 25-nov)
- Ritmo a pleno: 4 workers por líder y 2 Maven. **Prioridad: terminar features antes de abrir nuevas** (regla de WIP: no se lanza rebanada nueva si la feature tiene PRs abiertos sin mergear); tareas de fondo detrás.
- Backends: el worker revisa su propio diff (regla 19) y activa solo `gh pr merge N --squash --auto`. Migraciones a mano por la cola #1393. Plata/contrato/seguridad con dos revisiones y verificación del líder (excepción de Gabriel: 921#11 con UNA revisión).
- Tablero de épicas compartido: PR #1449 mergeado; falta correr una vez el workflow `epic-board` (Actions > Run workflow; el proxy lo deniega a las sesiones). Todo PR nuevo lleva etiqueta `epic:<id>`. Semilla y catálogo en `.github/epic-board.json`. Copia del cálculo 14-nov vs 24-nov: `agustina-bermejo-app/Roadmap frontend/Tablero de control (24-nov).md` y Artifact https://claude.ai/artifact/Dzu3wXpnAzzMjPgrasVGEu.
- Release 31 mergeado a master (#1437, V446 a V465). Despliegue: **lunes 15-dic 22:00 hs** (V431 confirmado con el Director), app parada y backup previo a V446; revisar `SENTRY_TUNNEL_MAX_BYTES` y `VITE_SENTRY_DSN` (no cargar DSN real). Recordatorio programado para el 14-dic 10:00 hs (trigger trig_01YTVH25qKNKwXhreFmD6S5M): frenar merges con migración desde las 20:00 del 15-dic, backup, runbook, `pre-migration-checks.sql` (seguimiento #1441).
- Proveedor de errores: **GlitchTip autoalojado** (spec en #1462). Correo: Brevo activo (límite diario real del plan: pendiente de Gabriel; el código asume 300/día con 100 reservados).
- Reglas de permiso en `.claude/settings.json`: PR #1465 con auto-merge (esperando CI). Riesgo: no confirmado que el clasificador de la nube respete los `allow`.

## Decisiones de producto tomadas
#1193 `minGrade` (6/6 recomendadas), #1233 (MEDIUM `closed>=2 || approved>=3`, NOT_PROJECTABLE con `PROJECTION_HORIZON_EXCEEDED`), #921 (6 recomendadas; D6: crear la factura de admisión al inscribir por personal, una sola revisión), #1335/#1336 (marca «Equivalencia», Subdirector sin acceso), #933 (D2 solo mail propio a menores, D3 inscripción vigente más reciente, D4 webhook después del primer envío real), E26-B P7 a P13 (17 botones crudos a Button, test visual nightly), E22 COMPLETA (opción A, ≈620k), #1131 exención permanente, #919 espera levantada, E31/E32/E33 (todas recomendadas), 921#7b (solo detalle, tooltip sin promesa de pago, chip rojo a 3 días), P13 (StatusPill B+C, CTA «Ver qué puedo cursar» e «Ir a Trámites»), GlitchTip D8 allowlist de mensajes y D9 acceso solo Gabriel + cuenta de operación.

## Sesiones vivas (IDs)
| Rol | Sesión | Estado |
|---|---|---|
| líder-egresos-2 | session_01JBHG1Cmt3dbfUi6LyudHa4 | #1458 (T1c) con menores en corrección; cola T1d, M1-b, D1c, 22.10 S2 a S5, #1202; handoff en #1083. ~196k |
| líder-invitaciones-2 | session_01JBHG1Bo5x44QfabGCqSD5U | #1442 (921#11, plata) y #1467 esperando CI; E22 completa, #933 R1/R2/R4/R5/R6, GlitchTip #1462; handoff en #1196. ~268k |
| líder-frontend-2 | session_01JBHG1BHXSeersxv3iiSNy1 | Workers 921#7b y P13b lanzados; #1472 (baselines) espera merge de Gabriel; handoff en #1124. ~302k |
| líder-seguridad-2 | session_01JBHG1FLBYyzTcrf7W5Lghb | #1406 (V470) mergeado; B2-S4 a backend-5; cola E32-A/B, E33, E31, E18; handoff en #1108. ~197k |
| backend-5 B2-S3 / B2-S4 | session_01JBHG1D8BgiXGHxEJStvBrB | B2-S4 en curso |
| backend-4 #1103 T1c | session_01JBHG1DdJPAQjUPzm7AdNYe | PR #1458 abierto, correcciones menores |
| backend-4 #1233 S1+S2 | session_01JBHG1BENSWvSu6i5n9tvy6 | Mergeado (#1451); archivable |
| backend-4 M4-S2 | session_01JBHG1D7PoBZNQr1yhQmgfw | #1439 mergeado; archivable |
| backend-4 fix nightly | session_01JBHG1EXpWMJfWijsvQ4wpc | #1474 mergeado; archivable |
| backend-4 #919 | session_01JBHG1EHRqPophJD28piEaf | #1446 mergeado; archivable |
| backend-3 #1131 | session_01JBHG1DT2kfRC8jfiAsuqTS | #1445 mergeado; archivable |
| mecánico permisos | session_01JBHG1BeHNYQe2vYDN2qQZL | PR #1465; archivable al mergear |
| spec GlitchTip | session_01JBHG1C2bJZkEEdNdTbbAgo | Issue #1462 entregado; archivable |
| líder-invitaciones (viejo) | session_01JBHG1EzzPnPGyFUx4RQ33r | Archivar tras `RELEVO RECIBIDO` en #1196 |
| líder-seguridad (viejo) | session_01JBHG1ETEvggENmSVY73NSd | Archivar tras `RELEVO RECIBIDO` en #1108 |

Archivados hoy: líder-egresos y líder-frontend viejos, workers de #1336/#1193/#1075/tablero/G7-d/k6/spec-writing, todas las sesiones de specs y diseño.

## PRs y estado a las 10:20 UTC
Abiertos relevantes: #1458 (T1c), #1442 (921#11, CI roja por la baseline de ArchUnit `archunit-frozen/6f93d0ad-…`), #1467, #1472 (baselines P13), #1465 (permisos, auto-merge), #1463/#1466 ya mergeados. Develop en V470.

## Pendientes de Gabriel (en este orden)
1. **#1442**: autorizar en la sesión del WORKER de #1442 (subagente de líder-invitaciones-2) la edición de `backend/src/test/resources/archunit-frozen/*` (borrar la línea 183 `CourseEnrollmentController.enroll calls CourseEnrollmentService.enroll` e insertar `com.red_escuela.backend.enrollment.usecase.courseenrollment.EnrollCourseByStaff` entre `CourseEnrollmentService` y `CurrentPersonService` en las líneas 20 y 21), o aplicarlo a mano y hacer push normal.
2. **#1472**: mergearlo desde GitHub (no toca backend).
3. **Disparar el nightly** de develop (Actions > nightly-tests > Run workflow) para confirmar el fix #1474, y correr el workflow `epic-board` una vez.
4. **Borrar ramas remotas** `release/30` y `tmp/e26b-p12-token-sabotage` (el proxy lo rechaza a las sesiones).
5. Límite diario real del plan de Brevo.
6. Servidor y dominio (A2) y resto del checklist de producción: cuentas Brevo/Google/Mercado Pago, origen de datos, texto legal para abogado (también #936), pentest externo.
7. Cierres a mano de Issues cuyo default branch es master: ya se cerraron #1335, #1336, #1121, #1407, #1193, #1105, #1074, #1101, #1202; revisar #1124, #1075 y los de E26.
8. Renombrar su skill local `vidrio-liquido-mockup` a `mockup-direccion-b`.

## Pendientes del coordinador
- Atender «SIN COLA», «NECESITO WORKER» (create_session, Sonnet, brief autocontenido con `Nombre de la sesión:`), «NECESITO DECISIÓN» y «WORKERS ENTREGADOS». Pedidos de `contract-break-approved`: verificar con contract-diff.sh antes (guía: `bash` del script; el script no marca valores de enum nuevos, solo la CI con oasdiff).
- Relevo de líderes a los 400k; mensajes mínimos; sin sondeos.
- Mantener el tablero de épicas: revisar que el Issue «Tablero de épicas» exista tras el `workflow_dispatch`; pasar la nota «Tablero de control (24-nov)» del vault a un número actualizado.
- Cadencia de releases: release 32 con 15 PRs mergeados desde el 31; el 31 todavía no está desplegado (puerta de despliegue: avisar a Gabriel antes).
- Spec de la fase 2.3 en Obsidian: corregir el ejemplo MEDIUM→HIGH (texto exacto en #1233 comentario S4).
- Backlog de docs: reescribir `docs/release/pre-migration-checks.sql` (no cubre de V429 en adelante) y runbook de PDFs huérfanos (V194).
- Pendientes del vault: `Tablero de control (24-nov).md` y `Decisiones de Gabriel (24-nov).md` ya subidos; subir las decisiones del 25-nov.

## Lecciones de clasificador (no rodear)
- Una autorización relayada no alcanza; tiene que estar en la sesión que ejecuta (incluye los subagentes: su sesión es la del líder padre).
- `archive_session`, `add_repo`, merge de docs, editar `archunit-frozen/*`, lanzar subagentes de ramas de feature, push de commits locales y `git push --delete` pueden ser denegados y requieren a Gabriel.
- El proxy de las sesiones deniega escritura a rutas de la API como DELETE de refs y `workflow_dispatch`.
