---
proyecto: agustina-bermejo-app
tipo: plan de proceso
estado: propuesto el 14-nov-2026; pendiente de aprobación de Gabriel
fecha: 2026-11-14
origen: pedido de Gabriel: skills que fijen lo que siempre hablamos, merge automático, presupuesto de tokens, reporte y tablero al cerrar cada PR, alertas de presupuesto y de CI lento, y visibilidad continua de cada agente
relacionado: "[[Indice]], [[Lecciones de agentes (errores recurrentes)]], [[Protocolo de agentes]]"
---

# Plan: skills, hooks y visibilidad de agentes

## 1. Cómo funciona hoy (verificado)

- Los agentes que lanzo son del tipo `epica18-implementer` (`~/.claude/agents/epica18-implementer.md`). Esa definición les dice cuidar tokens, leer el Protocolo de agentes y las Lecciones, y correr solo tests focalizados.
- **No les indico usar ningún skill.** Los skills que existen (`estado-epica18`, `spec-writing`, `design-patterns`, `vidrio-liquido-mockup`) los uso yo. Los agentes de especificaciones de hoy sí los usan, porque se lo pedí en el prompt.
- Todo lo que «fijamos» (reglas de código, ArchUnit con números de línea, migraciones, etiqueta de contrato, no correr la suite completa, etc.) viaja en **prompts largos que escribo cada vez**. Eso es frágil: cuando se me olvida una línea, el agente repite un error ya conocido (pasó con el nombre de migración repetido, con los mensajes de error del front y con los números de línea del registro de ArchUnit).
- **Visibilidad:** hoy solo me llega un aviso cuando el agente termina o se frena. Entre medio no veo nada. Eso es lo que hay que cambiar.

## 2. Skills a crear (lo fijo deja de depender de mi memoria)

| Skill | Qué fija | Quién lo usa |
|---|---|---|
| `agent-brief` | El «contrato» de todo agente de código: reglas de código (inglés, sin comentarios), ArchUnit con `allowStoreUpdate=false`, números de línea del registro, migraciones (mirar develop y master), solo tests focalizados, tope de tokens, formato de reporte | Los agentes de código, al arrancar |
| `pr-closeout` | Qué hacer al abrir y al mergear un PR: cuerpo del PR, etiquetas (`contract-break-approved` solo si el diff son enums o rupturas declaradas), reporte en una tabla, actualizar el tablero, avisar de migraciones y de la renumeración | Agentes y yo |
| `ci-triage` | Catálogo de fallas conocidas con su arreglo: seed que espera lista y recibe página, snapshot de rutas, mensajes de error nuevos del front, `.env.example`, `pre-migration-checks.sql`, excepciones sin constructor, líneas del registro de ArchUnit, mocks que se desvían del `openapi.json` | Agentes y yo |
| `token-budget` | Presupuestos por tipo de paquete, cuándo pedir cuota, cuándo cortar y commitear, y cómo medir | Agentes y yo |
| `merge-policy` | Cuándo se mergea sola (auto-merge) y cuándo espera revisión: facturación y plata siempre revisión; contrato roto solo con etiqueta; nada de `--force` | Yo |
| `release-cut` | Procedimiento del release: rama `release/N`, `merge -s ours`, smoke de migración en Docker, cuerpo del PR | Agente de release |
| `spec-writing` (ya existe) | Se mantiene; se agrega la carpeta «Specs de implementación» y el enlace al tablero | Agentes de spec |

**Verificación pendiente:** si la definición del agente permite precargar skills (campo en el encabezado) o si hay que pedirle por prompt «invocá el skill X». Lo pruebo con el primer skill antes de crear los demás.

## 3. Merge automático: política propuesta

| Tipo de PR | Qué pasa |
|---|---|
| Solo front, solo docs, CI, refactor sin cambio de contrato | **Auto-merge** (`gh pr merge --auto --squash`) apenas se abre; se mergea solo con `backend` y `frontend` en verde |
| Backend sin tocar facturación | Auto-merge, con la etiqueta de contrato puesta de antemano si el diff de `openapi.json` es solo enum nuevo |
| Facturación, plata, cuenta corriente o decisiones D-xxx | **Revisión mía obligatoria** (lo sigo haciendo como con #898), sin auto-merge |
| Ruptura real de contrato | Etiqueta `contract-break-approved` con una línea de justificación en el cuerpo; nunca automática |
| Releases a `master` | Siempre los mergeás vos |

Hoy el ruleset `develop-ci` ya exige `backend` y `frontend`; solo falta que el agente active el auto-merge al abrir y que `pr-closeout` lo documente.

## 4. Visibilidad: que nunca pasen más de 5 minutos sin saber qué hace un agente

La clave es **no depender de que el agente se acuerde de reportar**. Se hace con un hook de Claude Code que se dispara solo.

1. **Latido automático.** Hook `PostToolUse` (y `SubagentStop`): en cada herramienta que usa un agente se escribe una línea en `~/.claude/epica18/live/<agente>.json` con la hora, qué herramienta usó, el archivo o comando, y los tokens acumulados leídos del transcript. No requiere que el agente haga nada.
2. **Alertas.** Un script (`watch.py`) lee esos archivos y marca:
   - **Sin movimiento** más de 10 minutos (el agente colgado o esperando un Maven).
   - **Presupuesto**: más del 80 % del tope de tokens del paquete, y aviso al pasar el 100 %.
   - **Atasco repetido**: la misma herramienta fallando tres veces seguidas.
3. **CI lento.** Para cada PR abierto: tiempo de la corrida actual contra el promedio de las últimas 10 corridas. Si pasa 1,5×, o si lleva más de 8 minutos en cola de runners, se marca. Usa el monitor de PRs de la app y el aviso queda en el tablero; no se hace polling a mano.
4. **Salida visible.** El skill `estado-epica18` (ya existe) pasa a mostrar una tabla única: agente, paquete, última acción hace X minutos, tokens usados y del tope, PR y estado del CI. Se invoca con «estado» en cualquier momento. Además, cada 5 minutos mientras haya agentes corriendo, se escribe esa tabla en `Tablero de control.md` (sección «En vivo»).
5. **Aviso al cerrar un PR.** Hook sobre `gh pr merge` y `gh pr create`: dispara el reporte (qué entró, migraciones, PRs acumulados para el próximo release) y la actualización del tablero.

## 5. Tablero de control

Nota `Tablero de control.md` en Roadmap frontend, con:

| Sección | Contenido |
|---|---|
| **Épicas** | Una fila por épica: nombre enlazado, estado (⏳ cola, 🔄 en curso, ✅ cumplida, 📝 anotada, 🛑 bloqueada), **% de avance**, spec enlazada, últimos PRs, próximo paso, bloqueos |
| **Specs** | Estado de cada spec: borrador, revisada, aprobada, implementada; enlace |
| **En vivo** | Agentes corriendo (del punto 4) |
| **Release** | PRs mergeados desde el último release, migraciones acumuladas, cuántos faltan para la cadencia de 15 PRs |
| **Alertas** | Presupuestos, CI lento, atascos |
| **Log de merges** | Una línea por PR mergeado, con épica y fecha |

**Cómo se calcula el %:** paquetes hechos sobre paquetes totales de la épica, igual que `estado.py` hoy (no tokens ni horas). Cada épica tiene una lista de paquetes en su nota; el script cuenta los marcados. Para que funcione, cada PR lleva en el título la etiqueta de la épica, por ejemplo `(E29 D)`, que ya venimos usando. Los porcentajes sin verificar quedan marcados así.

**Hook al mergear:** `PostToolUse` sobre `gh pr merge` ejecuta `on-merge.py`, que:
1. lee el título y el cuerpo del PR y detecta la épica y el paquete;
2. agrega la línea al log de merges;
3. recalcula el % de esa épica;
4. si el PR cierra un paquete de una épica o toca una spec, devuelve al asistente un mensaje «actualizá el estado de esta épica y su spec» (la parte que requiere criterio la hago yo, no el script).

**Limitación honesta:** el tablero vive en Obsidian, en esta Mac. Un GitHub Action no puede escribirlo; por eso el disparador es un hook local. Si más adelante querés verlo desde el celular, se publica una copia como página (Artifact) cada vez que cambia.

## 6. Orden de implementación propuesto

| # | Paquete | Esfuerzo | Efecto |
|---|---|---|---|
| 1 | Latido automático + `watch.py` + salida de `estado-epica18` | M | Ves qué hace cada agente en cualquier momento |
| 2 | Tablero de control inicial (todas las épicas con su % real, specs enlazadas) | M | Una sola vista |
| 3 | Hook de merge que actualiza el tablero | S | El tablero se mantiene solo |
| 4 | Skills `agent-brief`, `pr-closeout`, `ci-triage`, `token-budget` | M | Dejo de repetir prompts y bajan los errores repetidos |
| 5 | `merge-policy` + auto-merge al abrir los PRs elegibles | S | Menos pasos manuales |
| 6 | `release-cut` | S | Releases más rápidos |

Los hooks modifican `~/.claude/settings.json` y los skills viven en `~/.claude/skills`: son configuración tuya, así que cada uno necesita tu aprobación antes de instalarlo.

## 7. Decisiones que necesito

1. ¿Aprobás el orden y que empiece por el latido y el tablero?
2. Política de merge automático: ¿está bien la tabla del punto 3?
3. Umbrales de alerta: 10 minutos sin movimiento, 80 % del tope de tokens, CI al 1,5× del promedio. ¿Los ajustamos?
4. ¿Querés una copia del tablero como página para ver desde el celular?
