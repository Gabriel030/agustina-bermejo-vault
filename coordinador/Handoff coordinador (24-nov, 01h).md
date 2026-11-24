---
proyecto: agustina-bermejo-app
tipo: handoff del coordinador
fecha: 2026-11-24 (01:15 UTC, 22:15 hs del 23-nov en Buenos Aires)
---

# Handoff del Coordinador (23-nov noche)

Reemplaza al handoff de las 14 hs. Relevo de coordinador-3 (session_01JBHG1CHCt29H6BWD7bKwqw, ~290k de contexto). El nuevo coordinador es coordinador-4.

## Reglas permanentes de Gabriel
Solo Sonnet/Haiku (nunca Opus). Castellano, tablas, horario Buenos Aires (UTC-3). Solo le llevás lo que únicamente él decide, agrupado (AskUserQuestion con opciones y recomendación). Sesión silenciosa, sin acuses. Estado en GitHub (ESTADO VIVO de cada Issue). Nunca rodear una denegación del clasificador. Commit y push propio solo con su aprobación explícita (un hook de «commitear» no es aprobación); el vault solo con «sí, pusheá el vault». `contract-break-approved` solo tras verificar el diff con `scripts/contract-diff.sh` y con su autorización; la pone el coordinador. Archivar sesiones: instrucción directa de Gabriel (el clasificador lo bloquea sin ella). Regla 15 de `cell.md`: el relevo sigue con las sesiones del handoff vía `get_session` por ID.

## Cambios de proceso de hoy (ya en `develop`)
- PR #1395: reglas 7, 8, 9 y 16 a 19 de `cell.md`: 4 workers por líder y 2 con Maven, relevo a ~250k o 4 h, cola acotada, líderes por área (4), puerta de despliegue, mensajería por Issue, y regla 19: el worker revisa su propio diff y mergea su rama, los líderes no aprueban PRs.
- PR #1399: agente `ux-advisor`, skills `cell-relevo`, `cell-release`, `cell-contract-label`, scripts `contract-diff.sh`, `next-migration.sh` (con test) y `cell-window-report.sh`.
- Cola de migraciones: Issue #1393 (`MIGRACIÓN V<n> EN MERGE` / `MERGEADO V<n>`), sin rangos fijos por líder.
- Diagnóstico de consumo (a las 89 % de la ventana): contextos de 750k en líderes, retrabajo de migraciones, pushes bloqueados, 29 agentes de líder-3. Ver PR #1395.

## Sesiones vivas (IDs)
| Rol | Sesión | Estado |
|---|---|---|
| líder-egresos (releva a 1b y 5) | session_01JBHG1C6RydjjTPHeCcVT77 | Dos workers resolviendo conflictos de #1362 y #1363 con develop. Cola: #1075 nombres de excepciones, N1c, M1-a/M1-b #1378, T1c, equivalencias PR4, 22.10 S2..S5, pestaña D6 (backend + importador). |
| líder-seguridad (releva a 2b) | session_01JBHG1ETEvggENmSVY73NSd | #1389 (E25 B2-S2) mergeado. Orden de cola decidido por el coordinador: 24.7, B2-S3, A7. Cola: E18 M4-S2..S5, A5-S3..S8, G7-d. Decisión de Gabriel: L6 (refreshToken fuera del cuerpo del login) va como ticket aparte de contrato + front, ahora (opción b), coordinado con líder-frontend. |
| backend-5 24.7 | session_01JBHG1EpDVM13hn9eTGZ8BT | Worker lanzado a pedido de líder-seguridad: @Size en LoginRequest.username y mapeo de RuntimeException en GoogleIdTokenService. Reporta en #1108. |
| líder-invitaciones (releva a 4b) | session_01JBHG1EzzPnPGyFUx4RQ33r | PRs #1396 a #1398 esperando CI con auto-merge armado. Cola: retry-failed, T#2b-2, F6 túnel/CSP. |
| líder-frontend (releva a 3) | session_01JBHG1FTBEuJQBn1f7hpGt8 | #1373 mergeado. #1385 (T5-A) espera autorización ESCRITA de Gabriel en su sesión para lanzar el worker. D6 pestaña de revisión: mockup aprobado por Gabriel. |
| coordinador-3 | session_01JBHG1CHCt29H6BWD7bKwqw | Se releva. |

## Sesiones viejas sin archivar (archivar cuando el nuevo líder confirme que tomó su área; o ya, si Gabriel lo ordena)
| Sesión | ID | Nota |
|---|---|---|
| líder-1b | session_01JBHG1F4bSQqtZ8Tdutg3E3 | Handoff en #1083. |
| líder-2b | session_01JBHG1FWh5Rc754SEeKtUjm | Handoff en #1108. |
| líder-4b | session_01JBHG1EWk2QDH3G4Tac4Pqf | Handoff en #1147. |
| líder-5 | session_01JBHG1FbxpcNDgTgZNbLMif | Handoff en #1103. |
| backend-4 N1b | session_01JBHG1CAdzMXtMgD6LxgwJy | Rama de N1c con trabajo sin cerrar; decidir con líder-egresos. |
| backend-4 M1-a | session_01JBHG1F4y1CccuCLtkS8KeB | PR #1378 borrador sin compilar. |

Archivados hoy: líder-3, Coordinador (v2), backend-4 22.11a, backend-5 T1b/C4, backend-5 D1, backend-5 F6, backend-4 V1, backend-5 X1c, coordinador-2.

## PRs abiertos (a las 01:15 UTC)
#1394 verificación pública (borrador), #1385 invitaciones front (borrador, bloqueado por autorización), #1378 M1-a (borrador), #1363 y #1362 equivalencias (en conflicto, workers resolviendo), #117 Prometheus/Grafana (borrador viejo).

## Migraciones
Máximo de develop = V463 (próximo libre 464, vía `scripts/next-migration.sh`). Release 30 (#1392) en master (V445 como tope de esa corte): no despliega.

## Pendientes de Gabriel
- Autorizar por escrito, en la sesión de líder-frontend, el worker de #1385 y los de su cola dentro del ritmo reducido.
- Confirmar V431 (borra grants de dinero de roles no-Director) con el Director antes de desplegar el release 30.
- Definir la ventana de despliegue (app parada y backup previo a V285).
- Borrar la rama remota `release/30` (cortada por error desde la punta de develop).
- Decidir qué hacer con el mail compartido de alumno y tutor en las invitaciones.
- Settings > Usage: «Usage credits» apagado; revisar variables del entorno env_01PVuCTy1B5qXjDcduzuFTmF.
- Servidor y dominio, cuentas Brevo/Google/Mercado Pago, origen de datos, texto legal para abogado, pentest interno (G7).

## Pendientes del coordinador
- Esperar `TERMINÉ` o confirmaciones; atender «SIN COLA», «NECESITO WORKER» (create_session, Sonnet, brief autocontenido con `Nombre de la sesión:`) y «WORKERS ENTREGADOS».
- Ticket de L6 (contrato + front): cuando llegue el PR de contrato que saca `refreshToken` de `required` en `AuthResponse`, verificar el diff con `scripts/contract-diff.sh`, avisar a Gabriel y poner `contract-break-approved`.
- Release 31: cadencia (15 PRs, o al cierre de la jornada con al menos 5). Puerta de despliegue: no abrirlo sin decisión de Gabriel mientras el 30 no esté desplegado.
- PR aparte para `CLAUDE.md` y `docs/context/frontend.md`: siguen pidiendo la skill `vidrio-liquido-mockup`, que ya no existe (cell-design usa la dirección B).
- Tareas de backlog: reescribir `docs/release/pre-migration-checks.sql` (no cubre de V429 en adelante), runbook para PDFs viejos de certificados huérfanos (V194), parametrizar `docs/release/migration-smoke.md`.
- Líder-egresos: mockup de D6 aprobado con las 5 recomendaciones (individual sin confirmación, lote con confirmación, parcial lista fallas, quién revisó solo si el backend lo devuelve, Administrativo no ve la pestaña, motivo opcional mín. 10).

## Lecciones de clasificador (no rodear)
- Una autorización de Gabriel relayada por mensaje no alcanza al clasificador de la sesión receptora (push de #1389, worker de #1385): tiene que escribirla él directo en esa sesión.
- `archive_session` y `add_repo` necesitan instrucción o aprobación directa de Gabriel.
- La etiqueta `contract-break-approved` la pone el coordinador tras verificar el diff y con autorización de Gabriel.
