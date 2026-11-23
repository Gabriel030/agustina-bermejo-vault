---
proyecto: agustina-bermejo-app
tipo: handoff del coordinador
fecha: 2026-11-23 (08:50 hs Buenos Aires)
---

# Handoff del Coordinador (23-nov)

## Reglas permanentes de Gabriel
Solo Sonnet/Haiku (nunca Opus). Castellano, tablas, horario Buenos Aires (UTC-3). Solo le llevás lo que únicamente él decide, con AskUserQuestion (chips, opciones y recomendación), agrupado. Sesión silenciosa. Estado en GitHub (ESTADO VIVO de cada Issue). Nunca rodear una denegación del clasificador. Commit/push propio solo con su aprobación; el vault solo con «sí, pusheá el vault». `contract-break-approved` solo tras verificar el diff y avisarle.

## Ritmo (decisión 23-nov)
Gabriel lleva 2 % del límite semanal el lunes 23; la semana resetea el jueves a la mañana. Hay que consumir todo en 3 días: colas llenas, 8 workers por líder, 3 Maven simultáneos, workers <300k, líder pide relevo a 400k (no 600k) avisando «WORKERS ENTREGADOS». Los líderes responden «SIN COLA: <qué falta>» si no tienen spec lista: te toca planificar/reasignar.

## Sesiones vivas
| Líder | Sesión | Estado |
|---|---|---|
| líder-1b (certificados #1083, equivalencias, D6, E22 22.10) | session_01JBHG1F4bSQqtZ8Tdutg3E3 | 3 Maven (D6 PR-B, equiv PR2/PR3) + frontend 23.F1; plan de migraciones #1278→V442, #1344→V443/444, N1b #1333→V445, #1341→V446/447, D6 PR-B→V448 |
| líder-2 (vieja) | session_01JBHG1Ctg5QG2UDYW3bFtqR | Sin cola; entrega #1348, #1349 (E25 B2-S1), #1350 (constancias tanda B); avisa «WORKERS ENTREGADOS» y se archiva |
| líder-2b (permisos #1108, E18, E25, CI, G7) | session_01JBHG1FWh5Rc754SEeKtUjm | A5-S1, M4-S1, G7-a/b en curso; G7-c espera cupo Maven; E25 B2-S2..S5 al mergear #1349; #1340 y filtros por paths (autorizados por Gabriel en su sesión) |
| líder-3 (diseño/frontend) | session_01JBHG1DpScorFh3ouqdNdwG | 8 workers; 26-C ya mergeado; sigue 26-D T1/T2, barra pegajosa tanda 2, F-X/F-P, 2.4a lib; espera contrato T4 de líder-4 |
| líder-4 | session_01JBHG1Bpp8drGAH7A3rD85A | ~65 % contexto; entrega 4 workers, lanza solo contrato T4 #1196; al avisar «WORKERS ENTREGADOS» lanzar líder-4b con #1196 T2b-2/T4/T5, E22 22.11a, F6-csp/túnel, D6 PR-B (G7 pasó a líder-2b); archivar líder-4 |
| líder-5 (constancias #1103/#1211) | session_01JBHG1FbxpcNDgTgZNbLMif | Cadena R1/V1/X1b/M1/D1/N1b/T1a; merge de develop sin force push; V1 (backend-4, session_01JBHG1CycF8q3d75BZ5Mogz) exige OK de Gabriel en su sesión: si no acepta el mensaje, pedírselo |

## PR de docs
#1358 (rama docs/cell-rule-commit-push-merge-develop): regla 6 (commit/push, merge de develop sin force) + reglas 7–13 (300k, 8 workers/3 Maven, relevo líder 400k, SIN COLA, migraciones, permisos, coordinador) en cell.md y fichas. Mergear con auto-merge a verde.

## Pendientes de Gabriel / míos
Servidor y dominio (no definido), cuentas Brevo/Google/Mercado Pago, origen de datos, texto legal para abogado (lo investigo yo), pentest solo interno (G7), reseteo semanal gratis ya usado. Vault: nota de estado vieja; esta nota la reemplaza.
