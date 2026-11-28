---
proyecto: agustina-bermejo-app
tipo: traspaso
fecha: 2026-11-28
estado: vivo (se actualiza en cada punto de control)
---

# Traspaso de la sesión principal (28-nov, 17 h)

Nota para retomar el trabajo después de compactar o en una sesión nueva. Lo cronológico está en [[Bitácora/2026-11-28]], y el avance por épica en [[Tablero de control]] (sección automática).

## Cómo se trabaja

- **Dónde:** Mac del banco, en `~/Documents/personal/agustina-bermejo-app` (develop). El vault está en `~/Documents/personal/agustina-bermejo-vault`.
- **Identidad:** Gabriel030, aislada por carpeta (`includeIf` en `~/.gitconfig` hacia `~/.gitconfig-personal`) y con clave `~/.ssh/id_ed25519_gabriel030`. Hooks en `~/.config/git/personal-hooks/`: `commit-msg` borra las menciones a Claude y `pre-push` bloquea los commits con autor o trailers de Claude.
- **Skill `personal-github`** (`~/.claude/skills/personal-github/scripts/pgh.rb`):
  - `status`, `check` y `switch personal|banco`.
  - `gh <args>`: corre gh como Gabriel030 sin cambiar la cuenta global.
  - `merge <n> -R Gabriel030/agustina-bermejo-app --allow-failed autolabel,board`: squash limpio, toma solo la última corrida de cada check y verifica que el commit no mencione a Claude.
  - Los PRs se abren por REST (`pgh.rb gh api repos/.../pulls -f ...`), porque `gh pr create` da 403.
  - npm siempre con `--registry=https://registry.npmjs.org/`, porque `~/.npmrc` es del banco.
- **Skill `agustina-vault`** (`~/.claude/skills/agustina-vault/scripts/vault.rb`):
  - `log "texto"`: agrega una línea a la bitácora.
  - `board`: actualiza la sección automática del tablero (avance de #1730, actividad, cadencia de release, migraciones pendientes).
  - `publish "msg"`: commitea y pushea el vault.
- **Modelo de trabajo:**
  - Una sesión principal en Opus coordina; los agentes son Sonnet por defecto y Opus para diseño y revisión de negocio.
  - Cada agente que escribe código va en su propio worktree.
  - Como máximo 2 builds de Maven a la vez. Antes de lanzar más, mirar la carga (`uptime`) y la memoria.
  - Si el clasificador niega algo (por ejemplo un force-push o un loop de merge desatendido), no se rodea: se sube una rama nueva, o se mergea a mano uno por uno.
- **Autorizaciones de Gabriel:** pushear, abrir PRs y mergear directo con CI verde. Sigue vigente la regla de no pushear entre las 22 y las 06 sin confirmación. Los Issues se cierran solo con su palabra. `contract-break-approved` solo con su autorización expresa.
- **Revisión:** regla 23 de `docs/context/cell.md`, una sola revisión según el riesgo.
  - Opus de negocio: estados académicos, plata, migraciones, permisos o seguridad.
  - Sonnet técnica: funcionalidad común con diff mediano o grande.
  - Ninguna: docs, tests, refactors o PRs chicos.
- **Preguntas a Gabriel:** siempre como cuestionario interactivo (AskUserQuestion), con la opción recomendada primero.
- **Tablero:** `.github/epic-board.json` define el total y el próximo paso de cada épica; el autolabel `epic:*` cuenta los merges. Cuando aparece una rebanada nueva, se sube su total por PR.

## Decisiones de Gabriel (28-nov)

- **E34-A, requisitos de aprobación:**
  - Estado nuevo `APPROVAL_PENDING` («Promocionada, falta: X»). Una materia aprobada por final que pierde su correlativa pasa a ese estado y conserva la nota.
  - La promoción pendiente vence igual que la validez de la cursada, configurable por instituto: 5 años por defecto.
  - El acta imprime «Promocionada, falta: …».
  - `finalScoreDate` es la fecha en que se obtuvo la nota y se conserva (criterio del coordinador, informado a Gabriel).
- **Contrato:** `contract-break-approved` autorizado en #1743 (enum `enrollmentStatus` + `APPROVAL_PENDING`).
- **E28-F:** P28-24 ya estaba hecho y S7 se descartó.
- **E21 y E23:** Gabriel aprobó los PDF del certificado y de las constancias R1 y N1. El logo de la paloma azul es el logo por defecto y sigue editable (#1752).
- **Release 33:** se abre después de que entre la rebanada 3 (#1755).

## En vuelo

- **#1755, rebanada 3 de E34-A** (término, aprobación automática y egreso; base develop). El autor aplica las correcciones de la revisión:
  - MAYOR: la elegibilidad del egreso tiene que exigir el acta CLOSED de toda materia promocionada.
  - MAYOR: falta un IT para la reaprobación de una materia aprobada por final.
  - MENORES: la fecha de la nota, el invariante `GRADUATION_REQUEST_BEFORE_CLOSURE` comparando `created_at` contra `closed_at`, una aserción floja, los imports, el motivo de la excepción en la simulación.
  - Después trae develop con merge.
  - **Al terminar:** CI verde, merge y `vault.rb log`.

## Pendiente, en orden

1. Mergear #1755 y **abrir el release 33** con la skill `cell-release`. Lleva las migraciones V511 y V512 y un contrato rompedor (pedirle a Gabriel `contract-break-approved` para el release). Después, verificar el backport.
2. **E34-A rebanada 4**, exposición:
   - texto del acta PDF, de la notificación y de la planilla («Promocionada, falta: …»);
   - DTO con `pendingRequirements`;
   - `GradeGridCondition` hoy muestra REGULAR y hay que cambiarlo;
   - contrato y front, con mockup si cambia una pantalla.
   - Revisión Sonnet.
3. **E34-A rebanada 5**, vencimiento: configurable por instituto, 5 años por defecto; al vencer pasa a final. Lleva migración (configuración) y un job. Revisión Opus.
4. **E35 manual:** bloques H (alumnos, notas y asistencia) e I (mesas, egreso y constancias), después de la rebanada 4; D (test de cobertura del manual); K (capturas, después del re-styling).
5. **E36 re-styling:** faltan las 5 decisiones de Gabriel (piso tipográfico de 12 px, duraciones de 120/200/300 ms, sacar el hover con escala y el rebote, unificar radios, GlassCard a Card). Después: tokens, componentes base y pantallas.
6. **P1108 permisos:** unos 10 hallazgos abiertos (#1185, #1187, #1216, #1217, #1228, #1246, #1247, #1254, #1166 hecho, #1167, #1169).
7. **Huecos de la app con Issue:** #1747 (Comunicaciones sin «Nuevo envío»), #1748 (versionado de planes sin pantalla), #1749 (nombre de «Roles y permisos»). Todos necesitan mockup.
8. **Deuda:** #1745, unificar los conjuntos de `EnrollmentStatus`.
9. **Skill del procedimiento:** escribir en una skill local el modo de trabajo de esta sesión, como acordamos con Gabriel después de iterar: coordinador Opus, agentes con brief acotado y modelo explícito, worktrees, tope de builds, regla 23, merge limpio y registro en el vault.
10. **Nightly:** confirmar con la corrida de esta noche que #1695 (por #1701), #1706, #1753 y #1754 quedaron en verde.

## Para cerrar con la palabra de Gabriel

- #1650 (E34-C completa con #1750).
- #1721 y #1724 siguen abiertas: son épicas en curso.

## Preguntas abiertas a Gabriel

- E36: las 5 decisiones del re-styling.
- Release 33: `contract-break-approved` (V511/V512 y el enum nuevo).
