---
proyecto: agustina-bermejo-app
tipo: handoff del coordinador
fecha: 2026-11-23 (14:15 hs Buenos Aires)
---

# Handoff del Coordinador (23-nov, 14 hs)

Reemplaza al handoff de mediodía (08:50). Relevo de coordinador-2 (session_01JBHG1CHUzTMEYtBXJ9x89f, ~250k de contexto).

## Reglas permanentes de Gabriel
Solo Sonnet/Haiku (nunca Opus). Castellano, tablas, horario Buenos Aires (UTC-3). Solo le llevás lo que únicamente él decide, agrupado (AskUserQuestion con opciones y recomendación; si el diálogo se le corta, texto con tabla y que conteste con la letra). Sesión silenciosa, sin acuses. Estado en GitHub (ESTADO VIVO de cada Issue). Nunca rodear una denegación del clasificador. Commit/push propio con su aprobación; el vault solo con «sí, pusheá el vault». `contract-break-approved` solo tras verificar el diff y avisarle. Regla 15 de cell.md (PR #1367): el handoff lleva la tabla de sesiones vivas y el relevo sigue con esas sesiones vía `get_session` por ID (no listar el historial; `list_sessions` con limit 20-25).

## Ritmo
Gabriel pidió BAJAR EL RITMO (nos pasamos). Vigente en los 5 líderes: máx. 4 workers a la vez, máx. 2 con Maven, sin tareas nuevas del fondo de cola, cerrar y mergear lo en vuelo. Líder-3 chocó con el límite de 5 h (429) con 10 workers; ya retoma con tope 4. Semana resetea el jueves a la mañana. Líderes piden relevo a 400k avisando «WORKERS ENTREGADOS». Tras reinicios de workers (~12:40 UTC) varias sesiones quedaron idle/FAILED ~4 h: verificá con get_session que sigan reanudadas.

## Sesiones vivas (IDs)
| Rol | Sesión | Estado |
|---|---|---|
| líder-1b (certificados #1083, equivalencias, D6, 22.10) | session_01JBHG1F4bSQqtZ8Tdutg3E3 | Equivalencias PR2 #1362 / PR3 #1363 (contrato lo escribe líder-3), 22.10 S1, frontend 23.F1. Migraciones provisorias a renumerar a >V445 al mergear: #1278, #1344, #1341, D6 PR-B #1359 |
| líder-2b (permisos #1108, E18, E25, CI, G7) | session_01JBHG1FWh5Rc754SEeKtUjm | Gate sin herencia (#1380) para delegación al Subdirector; #1360, #1364, #1365, #1366, #1374 en revisión; E25 B2-S2 (migración provisional) |
| líder-3 (diseño/frontend) | session_01JBHG1DpScorFh3ouqdNdwG | #1354 (lib 2.4a), #1362 contrato equivalencias, #1329, #1375 (26-D T1), #1324 F-X (cell:blocked), #1373 F-P, T2/T5, #1376 |
| líder-4b (#1196, 22.11a, F6, D6 PR-B) | session_01JBHG1EWk2QDH3G4Tac4Pqf | #1343, #1371 (auto-merge), #1361 mergeado; F6 #1382 falta doble revisión. Workers: backend-4 22.11a session_01JBHG1FYTybSENj2tGiuv24, backend-5 F6 session_01JBHG1EPibKexP1hAkZPcFB |
| líder-5 (constancias #1103/#1211) | session_01JBHG1FbxpcNDgTgZNbLMif | Mergeados: E1, C3, C2, H2, T1a, R1 (V444), N1a #1333 (V445). Siguen: N1b #1370, V1 #1369 (V446), D1a #1342 (espera gate #1380), X1 #1387, M1-a #1378, T1b #1353, C4 (bloqueado por push). Workers: V1 session_01JBHG1CycF8q3d75BZ5Mogz, M1-a session_01JBHG1F4y1CccuCLtkS8KeB, T1b/C4 session_01JBHG1DpTbuGdWjtGcr5cvJ, X1c session_01JBHG1Bf4kGWNmn2bmHQRqf, N1b session_01JBHG1CAdzMXtMgD6LxgwJy, D1 relevo session_01JBHG1BQbbKg2rHTuH1Fcqp |

Archivados hoy: líder-2, líder-4, backend-4 N1, backend-4 M1, backend-5 D1 viejo, T1b y X1b anteriores. Coordinador (v2) anterior (session_01JBHG1BXnCNvkvbk2568WTw) idle, sin archivar (archivarlo si Gabriel lo pide).

## Migraciones
Máximo de develop = V445 (V442 duplicada arreglada con #1379: R1 pasó a V444). Regla: máximo de develop/master + 1 revalidado en el mismo comando del merge, nunca al abrir el PR.

## Decisiones de Gabriel hoy
- Contrato de equivalencias lo escribe líder-3 (clasificador denegó `-Dopenapi.update=true`).
- Delegación al Subdirector entra ya en D1a (gate de líder-2b primero).
- PR de E18 M4-S1 como borrador (#1365). #1340 aprobado por él en sesión de líder-2b (mergeado).
- Regla 15 de relevo: PR #1367.
- 23-nov tarde, «Aprobado todo»: (1) contract-break-approved para el PR de C4 SOLO por los 10 errores response-property-max-length-increased (introText 160→240, 8 endpoints /certificate-templates); (2) constancia de inscripción a examen #1370: opción B (nueva emisión con destinatario nuevo reemplaza a la anterior y cuenta para el límite diario); (3) push de C4: Gabriel agrega la regla de permiso commit/push a feature/* y contract/* en la sesión de backend-5 T1b/C4.
- PENDIENTE DE GABRIEL: agregar esa regla de permiso en session_01JBHG1DpTbuGdWjtGcr5cvJ y avisarle al worker; la rama contract/cell-1103-c4-templates está sin commitear en /home/user/wt-c4 de esa sesión.

## Costos (consulta de Gabriel)
Sin confirmación oficial de que el cómputo de claude.ai/code esté incluido en Max. Verificado: no hay ANTHROPIC_API_KEY en el contenedor del coordinador; los registros muestran isUsingOverage false. Pendiente de Gabriel: confirmar en Settings > Usage que «Usage credits» esté apagado y revisar variables del entorno env_01PVuCTy1B5qXjDcduzuFTmF.

## Pendientes
- Atender «SIN COLA», «NECESITO WORKER» (create_session, Sonnet, brief autocontenido con `Nombre de la sesión:` en la primera línea) y «WORKERS ENTREGADOS».
- Verificar que líder-1b, líder-3 y líder-5 reanudaron tras el pedido de retomar.
- Pendientes de Gabriel: servidor y dominio, cuentas Brevo/Google/Mercado Pago, origen de datos, texto legal para abogado, pentest interno (G7).
