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
- **Release 33:** sale de `c4bf330eb` (incluye la rebanada 3). Gabriel autorizó `contract-break-approved` para el release.
- **Regla 17 anulada (#1758):** los releases no esperan a que el anterior esté desplegado. Se van a acumular varios hasta el primer deploy, que es manual y de Gabriel.
- **E36:** las 5 decisiones están aprobadas: piso de 12 px, duraciones de 120/200/300 ms, sin hover con escala ni rebote, radios por tokens, GlassCard a Card.

### P1108, migración completa (28-nov, noche)

- **Alcance ampliado:** la épica termina con la grilla como única fuente. El orden es: bloqueantes (#1216, #1228, #1246, #1254), test de paridad de toda la matriz en lugar de observar en SHADOW (no hay tráfico real), #1217 y #1247, ENFORCE por defecto en todos los módulos y borrado de `legacyRoles` por módulo con revisión Opus. **Todo antes del primer despliegue.**
- **#1216, decidido:** el Director pasa por la grilla y se saca el bypass de `PermissionSnapshot`. La semilla replica lo que LEGACY le da hoy. Los permisos de administrar la grilla y los de plata quedan fijos (anti-lockout).

- **Spec de cierre de P1108** (`Roadmap backend/P1108 - Cierre: grilla como única fuente (28-nov).md`, 15 rebanadas, total 56), con todo aprobado:
  - El autoservicio del ALUMNO también pasa a la grilla.
  - Los modos desaparecen del todo en R14, con `contract-break-approved` autorizado.
  - La paridad (R1) arranca ya, con las diferencias declaradas.
  - Se borran los 15 `*PermissionComparisonIT`.
  - Regla congelada: ningún `ROLE_` fuera de seguridad.
  - **Autorización única para toda la secuencia: se puede tocar `archunit-frozen/`, solo para borrar.**
- **#1749, mockup APROBADO por Gabriel (28-nov):** https://claude.ai/artifact/U6WqSLSiZ9Lz7pbSsRFReE
  - Lo que se agrega sobre `/director/permisos`, que sigue llamándose «Roles y permisos»:
    - pestañas «Por rol» y «Por persona»;
    - «Cambiar rol» en 2 pasos, con motivo obligatorio y cierre de la sesión de la persona;
    - grilla filtrada con `?persona=<id>`, con su rol resaltado. Editar desde ahí cambia el permiso del ROL, con el aviso «afecta a N personas»;
    - «Ver permisos» en LegajoPersonal;
    - motivo obligatorio también en «Revisar cambios».
  - Hace falta backend: endpoint para cambiar el rol con motivo, auditoría e invalidación de sesión, y lista del staff con su rol.
  - Se implementa después de los bloqueantes de P1108 (tope de builds).
- **Permisos por persona:** no por ahora; mismo rol, mismos permisos. Si aparece el caso, roles personalizados.
- **#1749:** el rol se asigna en una pantalla propia del Director, «Roles», y la grilla pasa a llamarse «Permisos por rol». Cambiar el rol pide un motivo obligatorio y cierra la sesión de la persona. El mockup se está rehaciendo con los hallazgos de ux-advisor.
- **E2:** no se hace «Cursos para vos» y la épica queda completa (#1766).
- **E5 Brevo** (spec `WhatsApp por Brevo (28-nov).md`): una sola `BREVO_API_KEY` en el servidor, se borra el código de Meta, la baja es solo por enlace, se agrega el estado DELIVERED, sin webhook de rebotes por ahora, y B1 arranca verificando la API real.

### Decisiones del cuestionario de specs (28-nov, noche)

- **E2:** se hace «Cursos para vos» en el Inicio (rebanada B, con mockup). **E3:** se cierra con el renombre de pestañas de #1240.
- **Tablero:** se aplican todos los ajustes. E26 se cierra y lo visual pasa a E36. E25 queda en 19 y E27 en 7. De E16 salen versionado y egreso, se descartan micro-credenciales y CBE, y RPL pasa a E14.
- **E14:** se cierra como cumplida.
- **E36:** se aprueba la escala 12/13/14/16/20, con título 28 (24 en móvil) y 36 solo en el saludo. Grilla de notas a 12 px, 5 tonos para los estados, E36-0 primero y como máximo 3 PRs de front a la vez.
- **E15:** deserción es una baja con motivo ABANDONO, o 2 cuatrimestres sin inscripción. Primero va solo R1 (E15-0 a E15-2).
- **E5:** el proveedor de WhatsApp es **Brevo**. Hay que pasar la integración a Brevo; hoy habla con Meta Cloud API directo.
- **E12 y E13:** diferidas.
- **E19:** ahora solo S9 y S10 (reporte de versión y provisión por instituto). El corte y E20 esperan a que haya instituto y contador.
- **E17:** stack propio. GlitchTip en el servidor, alertas por Telegram, healthchecks.io y sin Grafana Cloud.
- **E30:** en paralelo con E36, y se activa al final. Si `sonner` no admite nonce, toast propio. La 30-E queda diferida.
- **E25-S4 y E32:** sí a los dos. El nightly solo informa las primeras 2 semanas y después falla con regresiones de 10x. 32-D y 32-J diferidas.
- **#1761:** `contract-break-approved` autorizado. Los totales del acta y de la notificación se separan: «Van a final» y «Promocionadas, falta correlativa».
- **Segmento ADMINISTRATIVO de difusión:** no incluye al SUBDIRECTOR; son segmentos separados.
- **Hosting (decidido):**
  - Producción en un **servidor Linux propio, todo autohosteado**, con un dominio gratis por ahora: DuckDNS o deSEC con Caddy y Let's Encrypt si el servidor tiene IP pública; Tailscale Funnel si está detrás de CGNAT.
  - Las pruebas se hacen en otra Mac, no en la del banco.
  - Sin GHCR ni VPS: las imágenes se construyen en el servidor.
  - En E17, Uptime Kuma autohosteado reemplaza a healthchecks.io.
  - Falta confirmar si el servidor tiene IP pública y si se aceptan las alertas por Telegram.

## En vuelo (28-nov, 18 h)

- #1755 (rebanada 3) mergeado como `c4bf330eb`. Hubo que corregir un test de S0 que esperaba REGULAR donde ahora corresponde APPROVAL_PENDING.
- **Release 33:** un agente corta `release/33-rc` en `c4bf330eb`, arma el dossier y el smoke de Flyway, abre el PR, pone la etiqueta y cierra y reabre. El merge y la verificación del backport los hace la sesión principal.
- **#1758:** regla 17 (solo docs), para mergear cuando el CI esté en verde.
- **E34-A rebanada 4, exposición:** un agente backend en la rama `feat/1638-approval-pending-exposure` hace el acta, la planilla, la notificación, `pendingRequirements` y `GradeGridCondition`. El front queda para después, con mockup si cambia una pantalla. Revisión Sonnet.
- **P1108, #1185 y #1187:** un agente backend en `fix/1185-subdirector-role-inheritance` (herencia del SUBDIRECTOR y AuditTrail). Revisión Opus.
- **Investigación y specs:** 5 agentes de solo lectura escriben `Brecha y rebanadas (28-nov).md` en la carpeta de cada épica: E2, E3, E5 / E12, E13, E19, E20 / E14, E15, E16 / E17, E29, E30, E32 / E25, E26, E27 (más las rebanadas de E36). Después: juntar las preguntas en un cuestionario para Gabriel, subir los totales a `epic-board.json` y publicar el vault.
- La skill local `agustina-orquestacion` ya está escrita (`~/.claude/skills/agustina-orquestacion/SKILL.md`).

## Pendiente, en orden

1. Mergear el release 33 y verificar el backport.
2. Revisar y mergear la rebanada 4 y P1108, cada uno con su revisión.
3. **E34-A rebanada 5**, vencimiento: configurable por instituto, 5 años por defecto; al vencer pasa a final. Lleva migración (configuración) y un job. Revisión Opus.
4. **E35 manual:** bloques H (alumnos, notas y asistencia) e I (mesas, egreso y constancias), después de la rebanada 4; D (test de cobertura del manual); K (capturas, después del re-styling).
5. **E36 re-styling:** las decisiones ya están aprobadas. Sigue con tokens, componentes base y pantallas, en el orden que proponga la nota de rebanadas (sale de la investigación de E25, E26 y E27).
6. **P1108 permisos:** quedan #1216, #1217, #1228, #1246, #1247, #1254, #1167 y #1169. #1185 y #1187 están en vuelo.
7. **Huecos de la app con Issue:** #1747 (Comunicaciones sin «Nuevo envío»), #1748 (versionado de planes sin pantalla), #1749 (nombre de «Roles y permisos»). Todos necesitan mockup.
8. **Deuda:** #1745, unificar los conjuntos de `EnrollmentStatus`.
9. **Specs de las épicas investigadas:** cuestionario a Gabriel con las preguntas de los agentes, totales a `epic-board.json` y primeras rebanadas tipo A a agentes.
10. **Nightly:** confirmar con la corrida de esta noche que #1695 (por #1701), #1706, #1753 y #1754 quedaron en verde.

## Para cerrar con la palabra de Gabriel

- #1650 (E34-C completa con #1750).
- #1721 y #1724 siguen abiertas: son épicas en curso.

## Preguntas abiertas a Gabriel

- Las que traigan los 5 agentes de investigación (se juntan en un solo cuestionario).
- Si la rebanada 4 rompe el contrato (enum de `GradeGridCondition`): `contract-break-approved`.
