---
proyecto: tribu
tipo: plan
estado: iteración 6 (27-nov-2026)
---

# Plan maestro — Iteración 6

Índice: [[Indice]] · Iteración anterior: [[Plan maestro - Iteración 5]] · Base de las secciones sin cambios: [[Plan maestro - Iteración 4]] · Revisión que resuelve: [[Plan maestro - Revisión crítica iteración 5]] · Plan por fases: [[Plan de implementación - Tribu MVP]] · Specs que manda: [[Spec - Planes, límites y cobro]], [[Spec - Grilla de planes, promociones y beneficios]], [[Spec - Consola de administración]], [[Spec - Notificaciones]], [[Arquitectura - Monolito modular hexagonal]]

Sexta vuelta del ciclo de P-64. Toma la iteración 5, resuelve los 21 hallazgos de su revisión crítica (H5-01 a H5-21) y aplica como ley las decisiones **P-94 a P-97**. Hace cinco cosas:

1. **Arregla la mecánica de la preventa**, que era lo que la revisión encontró roto:
   - la extensión sin cargo de los no piloto se aplica **antes** de que venza la cobertura, con un job diario, y no en D-AC (H5-01);
   - el año prepago de un piloto **nunca empieza antes de abrir el cobro**; la fecha límite de la factura deja de ser un inicio forzado y pasa a ser el momento desde el que nace el reembolso completo a pedido (P-94, H5-02);
   - la versión de la grilla que compró la preventa pasa a la **suscripción importada**, que es donde vive cuando llega R6 (H5-03);
   - las fechas de las olas y la fecha límite se **anclan a eventos** (H5-11).
2. **Ajusta la capacidad** con P-96 (P1 y P2 recortan al etiquetar), extiende K5 para que O3a entre con su factor real, pone la base de la consola (F82.1) como entrada de R4o y adelanta la preparación de la sombra (H5-04, H5-05, H5-16).
3. **Cierra el Definition of Ready de R0a** con P-97: Gabriel y un agente estiman antes del 1-ene-2027 y la célula valida el 4 y 5-ene-2027 (sección 3).
4. **Resuelve cuatro choques entre specs** que reportaron los agentes que aplicaron cambios: código de error de un `planCode` no comprable, la redacción de P-85, la periodicidad del IPC (P-76) y la nota de supersesión de P-56 (sección 12).
5. **Aplica las recomendaciones de la iteración 5** que Gabriel no decidió de otra forma: los no piloto cubren desde el pago, con extensión sin cargo, y la ola 1 cierra el 31-oct-2027.

**Cómo leerlo.** Esta iteración es un delta sobre la 5, que a su vez es un delta sobre la 4. Solo se reescriben las secciones que cambian; lo que dice "igual que la iteración 5" (o "igual que la iteración 4") sigue vigente tal cual. **S1 = lunes 4-ene-2027**, y la semana n empieza el lunes S1 + (n − 1) semanas. Todas las fechas se verificaron con un script.

---

## 0. Qué cambió respecto de la iteración 5

### Decisiones nuevas incorporadas (P-94 a P-97)

| Decisión | Qué cambia en el plan | Dónde |
|---|---|---|
| **P-94** El año prepago de un piloto **nunca empieza antes de abrir el cobro**. Desde la fecha límite de la factura, y mientras no empiece, reembolso completo a pedido | `coverageStartsAt = D-FB`, siempre (D-FB ya es ≥ D-AC + 30 días). La fecha límite (`coverageStartDeadline`) deja de ser un inicio y pasa a ser **el día en que nace el derecho al reembolso completo**. Texto de factura nuevo. Desaparece el caso de período retroactivo | Sección 5, D63 reescrita |
| **P-95** Gabriel absorbe la operación de la preventa subiendo a **12–15 h por semana durante las dos olas** | Supuesto de horas por tramo (sección 14). El tope semanal de presupuestos queda apagado y se prende solo si se pasan las 15 h dos semanas seguidas. La importación deja de ser una tarea manual que bloquea la apertura (D79) | Secciones 5 y 14 |
| **P-96** P1 y P2 recortan **~5 puntos cada uno al etiquetar**; lo menos usado pasa a después de D-AC; se usa la holgura de R3b; **D-LA se mantiene el 17-abr-2028** | P1 y P2 quedan en ~60 puntos (3 semanas de trabajo + 1 de margen). Etiquetado de P1 y P2: **19-nov-2027**. La semana de holgura de R3b (S47) es el colchón | Sección 4 |
| **P-97** Los criterios de R0a los **estiman Gabriel y un agente antes del 1-ene-2027**; la célula los valida el 4 y 5-ene; S1 no se mueve | R0a-4 reescrito: estimación al **31-dic-2026**, que incluye cimientos (C1, C16, C18) y spikes (S5, S8). Validación el 4 y 5-ene-2027, con el corte de respaldo de R0a ya escrito | Sección 3 |

### Recomendaciones de la iteración 5 que se aplican (Gabriel no decidió otra cosa)

| Pregunta de la iteración 5 | Se aplica | Con qué corrección de la revisión |
|---|---|---|
| 1. P-91 para los no piloto | Cobertura desde el pago, con extensión sin cargo | La extensión se aplica **antes** del vencimiento, con un job diario mientras `checkoutOpenedAt` sea null (H5-01, D72) |
| 2. Fecha límite del piloto | 2-oct-2028 = D-FB prevista + 2 meses | Su significado lo fija P-94. Se calcula **al abrir cada ola** y se guarda por venta (H5-11, D73) |
| 3. Cierre de la ola 1 | 31-oct-2027 | Si D-PV se corre, la ola mantiene su duración de 139 días, con tope el 30-nov-2027 (D73) |

### Choques entre specs resueltos (detalle en la sección 12)

| # | Choque | Regla que se fija |
|---|---|---|
| 1 | F8-139 responde 400 `VALIDATION_ERROR` a un `planCode` que existe pero no se puede comprar; la Fase 8.2 usa 409 `PLAN_NOT_AVAILABLE` | **Código desconocido → 400 `VALIDATION_ERROR`** (`issues[].path = planCode`). **Código conocido pero no comprable** (`DRAFT`, `OFF_SALE` para una compra nueva, `RETIRED`, `WAITLIST`, moneda sin motor) **→ 409 `PLAN_NOT_AVAILABLE`** (D74) |
| 2 | La iteración 4 decía que una mensual "no cambia hasta su cuarta renovación"; F8-150 la cambia en la tercera | La regla es la de D58: el precio nuevo aplica a un período que **empieza ≥ 3 meses después del inicio del primer período pago**. Para una mensual cuyo primer período pago empieza el 1-mar, eso es el período del **1-jun**: su **tercera renovación** (cuarto período pago). F8-150 está bien; se corrige el plan |
| 3 | P-76 dice ajuste **trimestral** por IPC; la consola (F82-97, F82-98) y F8-127 ofrecen reglas mensuales | Se sigue P-76: **solo `QUARTERLY` en el MVP** (D75). Se listan los cambios a F8, F8-127, F82 L155, F82-97 y F82-98 |
| 4 | P-56 pone a Mobbex como segunda pasarela; el plan y Arquitectura la tienen post-MVP | Nota de supersesión en el Índice (sección 12) |

### Cambios de estructura

1. **D63 reescrita** (cobertura de la preventa):
   - Pilotos: la cobertura empieza en D-FB, siempre después de D-AC. La fecha límite habilita el reembolso completo; ya no inicia nada.
   - No pilotos: el job diario **`presale:extend-pending-coverage`** extiende 30 días toda cobertura que llega a 7 días de su fin mientras el checkout no abrió. `checkout:open-ars` fija el fin definitivo en `max(fin actual, D-AC + 30 días)`.
   - Nueva tabla `presaleCoverageExtension` con cada extensión (D72).
2. **D66 reescrita**: la versión de la grilla de la preventa pasa a `subscription.gridVersionId` al importar. GD-1 y GD-2 de la grilla dan el resultado buscado sin una regla especial. La unión de versiones en el grant `PREPAID` queda solo para el tramo previo a la importación.
3. **Fechas ancladas a eventos** (D73):
   - ola 1: abre en D-PV y cierra el 31-oct-2027, o en D-PV + 139 días si D-PV se corre;
   - ola 2: abre 7 días después de publicada la lista de R4a (nunca antes del 14-feb-2028) y cierra 46 días después, nunca después del día anterior a D-LA;
   - la fecha límite se calcula al abrir cada ola y se guarda en cada venta.
4. **Capacidad**:
   - P1 y P2 en ~60 puntos (P-96);
   - **K5 pasa a S56–S67** (12 semanas, 67,2 de capacidad) para O3a recalculada en ~65 puntos, con F82.1 primero (S56–S59);
   - **R4o suma a su entrada "F82.1 al 100 % en staging"**;
   - el cifrado y la seudonimización del export de la sombra pasan a K4, y `educationVerification` manual pasa a K6;
   - la ventana de la sombra pasa a **S70–S77** (estirable hasta S78).
5. **Entorno visible por configuración, no por nombre** (D76): `TRIBU_ENV_BANNER` y `TRIBU_SHADOW_TOOLS_ENABLED`. `shadowSample` vive en el esquema común, vacía en producción.
6. **Comandos nuevos o que cambian**: `presale:mark-sent`, `presale:extend-pending-coverage` (job), `presale:import --pending` (lote), `pilot:extend-benefit` con tope en la fecha límite (D77), `presale:quote` con control de frescura del dato fiscal (D78).
7. **Tanda de diseño del 5-abr-2027** suma C-12, C-13 y la nueva C-20 (H5-13). AF-08 se parte en dos (H5-20).
8. **Variante con segunda célula corregida** (H5-10).

### Hitos y fechas clave (resumen)

Los hitos de producto **no se mueven**. Cambian K5, la sombra y la forma de calcular las olas y la fecha límite.

| Hito | Qué es | Fecha prevista |
|---|---|---|
| Estimación de R0a | Gabriel + agente, con cimientos y spikes (P-97) | **31-dic-2026** |
| Validación de R0a | La célula valida y, si pasa de 100 puntos, aplica el corte escrito | **4 y 5-ene-2027 (S1)** |
| Tanda de diseño de la preventa | C-01, C-12, C-13, C-15, C-16, C-20, A-02, A-03, A-18 | **5-abr-2027 (S14)** |
| **D-PV** | Primer presupuesto enviado (`quoteSentAt`, cargado por `presale:mark-sent`) | **S24 · 14-jun-2027** |
| D-PI | Primera venta `PAID` | Entre S24 y S28 (14-jun a 18-jul-2027) |
| Cierre ola 1 | Último día para presupuestar | **31-oct-2027** (o D-PV + 139 días, con tope 30-nov-2027) |
| Etiquetado de P1 y P2 | Corte de ~5 puntos cada uno (P-96) | **19-nov-2027** |
| Ola 2 | Con la lista de R4a | **14-feb → 31-mar-2028** (regla de D73) |
| F82.1 en staging | Base de la consola; entrada de R4o | **Fin de S59 · 20-feb-2028** |
| **D-LA** | Lanzamiento abierto | **S68 · 17-abr-2028** (sin cambio) |
| Ventana de la sombra | Muestra semanal + 30 días de invariantes | **S70–S77 · 1-may → 25-jun-2028**, estirable a S78 (2-jul) |
| **D-AC** | Apertura del checkout ARS | **S79 · 3-jul-2028** (sin cambio) |
| D-PC | Primer cobro del motor (sin `PREPAID_IMPORT`) | S79 · 3-jul-2028 |
| D-PA | Primer peso acreditado | 21-jul-2028 |
| **D-FB** | Fin del beneficio gratis de pilotos = inicio de la cobertura prepaga de pilotos | `max(D-AC + 30 días, aviso + 60 días)` = **2-ago-2028** |
| Fecha límite de cobertura de pilotos | Desde ese día, si la cobertura no empezó, reembolso completo a pedido (P-94) | **2-oct-2028** para las ventas de la ola 1, si S1 no se corre |

Con una segunda célula: D-LA = S64 (20-mar-2028), D-AC = S70 (1-may-2028), D-FB = 2-jun-2028 (sección 4, variante corregida).

---

## 1. Principios de ordenamiento

Se mantienen los de la iteración 5, con dos precisiones:

10. **(Precisado otra vez.)** El etiquetado de un release incluye **todo lo que se construye dentro de él**: criterios de producto, cimientos (C1, C16, C18 o los que toquen) y spikes. El límite de 100 puntos se aplica a esa suma. Todo release tiene su **corte de respaldo escrito antes de empezar**, no decidido el primer día.
12. **(Extendido.)** El anclaje a eventos se aplica también a las fechas que se imprimen en documentos del cliente o que abren ventanas comerciales: olas y fecha límite se calculan desde eventos registrados (D-PV, publicación de la lista de R4a, D-LA) o se fijan **al abrir la ola** con el pronóstico de ese día. Una fecha ya impresa en una factura **no cambia nunca**, ni para acortarla ni para alargarla, porque es el disparador de un derecho del cliente.

---

## 2. Prerrequisitos ("P0")

Cambios respecto de la iteración 5. Las filas que no aparecen siguen igual.

| # | Prerrequisito | Responsable | Fecha límite | Plan B si no llega |
|---|---|---|---|---|
| P0.4 | Consultas al contador | Gabriel + contador | **Tanda de diseño: 5-abr-2027 (S14)**: C-01, **C-12, C-13**, C-15, C-16, **C-20**. Tanda de precios y textos: 17-may-2027 (S20): C-06, C-07, C-08, C-17. C-14: 17-may-2027 | P0.8. Si C-12 o C-13 no llegan, `prepaidSale` se construye con las columnas de retención y de condición frente al IVA ya previstas (PV-05) y la validación se ajusta después, sin migración |
| P0.6 | Specs al día antes de construir | Gabriel (con agente de specs) | **R0a: estimación 31-dic-2026; correcciones de la lista cerrada (sección 3) aplicadas antes del 1-ene-2027; validación de la célula el 4 y 5-ene-2027.** Criterios del carril (F8.8–F8.21, F82) etiquetados: 12-feb-2027, **con K2, K3 y K5 reestimados contra el 90 % de su capacidad**. R0b: 12-feb-2027. R1a y K2 de pilotos: 19-mar-2027. K2 de preventa: 9-abr-2027. **P1 y P2: 19-nov-2027** (P-96) | Ninguno: se corre el release, no la regla |
| P0.7 | Alta fiscal (checklist AF) | Gabriel + contador | AF-00: 18-dic-2026. **AF-08a (pedido de "Pagos automáticos"): 21-dic-2026, después de AF-00.** Lo de la preventa: 17-may-2027. Lo del motor: 24-ene-2028 | D-PV se corre hasta 4 semanas |

---

## 3. Definition of Ready de R0a (cierre)

R0a (unión por código en staging, S1–S6 · 4-ene → 14-feb-2027) empieza el **lunes 4-ene-2027** si se cumple todo esto. Ninguno de los dos bloqueantes de la revisión 5 (H5-01, H5-02) frena R0a: son de la preventa y se resuelven en esta iteración, antes de la mini-spec de K2 (9-abr-2027).

| # | Condición | Responsable | Fecha | Estado al 27-nov-2026 |
|---|---|---|---|---|
| R0a-1 | Contratos de la Fase 8 con D61 | Agente de specs | 1-ene-2027 | ✅ Aplicado. **Corrección pendiente** (D74): F8-139 y la regla de contratos (F8 L749) pasan a la regla 400/409. La lista cerrada se corrige acá: `seats` va **sin tope en el esquema** (`z.number().int().min(1)`) y el backend responde 422 `SEATS_ABOVE_SELF_SERVE_LIMIT` arriba de `MAX_SELF_SERVE_SEATS`, que es lo que ya dice la spec (H5-08) |
| R0a-2 | Registro de `ErrorCode` completo | Agente de specs | 1-ene-2027 | ✅ Los 9 códigos de las iteraciones 4 y 5. **Pendiente** (H5-09): un script recorre todas las specs, lista cada código citado con su HTTP y pasa al registro los que falten (unos 30, según la revisión: F82, precios de F8 y Notificaciones), más los 2 de esta iteración. Si dos specs citan el mismo código con HTTP distinto, se resuelve en el mismo paso. DS-20 aplica a todas las fases, sin excepción |
| R0a-3 | Entornos (C18) en Arquitectura | Agente de specs | 1-ene-2027 | ✅ Aplicado. **Corrección pendiente** (D76): unificar los nombres de variables en `TRIBU_<PORT>_PROVIDER` (Arq L96 contra `PAYMENT_GATEWAY=…` en Arq L102), porque C18 en su variante `staging` se construye en R0a. Lo de `shadowSample` y la banda no toca R0a |
| R0a-4 | **Criterios de R0a estimados S/M/L, con cimientos y spikes** (P-97) | **Gabriel + agente de specs** | **31-dic-2026** | ☐ Se estiman los ~65 criterios de producto, C1 (monorepo y CI), C16 de staging, C18 de staging, S5 y S8. La suma y el corte de respaldo (abajo) quedan escritos en la spec antes del 1-ene |
| R0a-4b | **Validación de la célula** (P-97) | Líder técnico de la célula | **4 y 5-ene-2027** | ☐ La célula revisa la estimación. Si pasa de 100 puntos, aplica el corte de respaldo el 5-ene, en ese orden, hasta quedar en 100. S1 no se mueve |
| R0a-5 | Célula nombrada (2 o 3 personas) y disponible desde el 4-ene-2027 | Gabriel | **18-dic-2026** | ☐ **Es la condición dura.** Si no se cumple, S1 se corre y todo el calendario con ella; las olas y la fecha límite se recalculan solas (D73) |
| R0a-6 | Cuenta en el proveedor del VPS y dominio provisional | Gabriel | 1-ene-2027 | ☐ |
| R0a-7 | Spikes S5 (8-ene-2027) y S8 (15-ene-2027) | Líder técnico | 8 y 15-ene-2027 | ☐ Dentro de R0a; dependen de R0a-5 |

**Corte de respaldo de R0a** (H5-07), en este orden, cada paso pasa a R0b (que tiene ~83 puntos, así que absorbe hasta ~17):
1. I18N.B (la segunda etapa de i18n de R0a).
2. La reconexión al matar la api pasa de criterio de salida de R0a a criterio de salida de R0b.
3. El arnés de carga: R0a mide 300 participantes; los 1.000 pasan a la salida de R0b.

**Lista cerrada de cambios de spec que tocan R0a.** Son los tres de la iteración 5, con tres **correcciones** de esos mismos ítems. No hay ninguno nuevo; si aparece otro, se trata como un cambio de alcance de R0a.

1. [[Spec - Planes, límites y cobro]], contratos (D61). ✅ aplicado. Corrección: la regla 400/409 de D74 en F8-139 y F8 L749. El ítem `seats` de esta lista queda como está aplicado en la spec (sin tope en el esquema).
2. [[Plan de implementación - Tribu MVP]], registro de `ErrorCode`. ✅ los 9. Corrección: completar con todos los códigos que las specs citan, más `PRESALE_FISCAL_DATA_STALE` y `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE`.
3. [[Arquitectura - Monolito modular hexagonal]], sección de entornos (C18). ✅ aplicada. Corrección: nombres de variables unificados.

**Veredicto al 27-nov-2026: R0a todavía no está listo.** Falta nombrar la célula (R0a-5, 18-dic), estimar (R0a-4, 31-dic), aplicar las tres correcciones (1-ene) y el trámite del VPS y el dominio (1-ene). Ninguna de esas tareas depende de una decisión pendiente: todas tienen responsable y fecha. Si R0a-5 se cumple el 18-dic, el resto entra antes del 1-ene.

Para R0b, no para R0a: AF-00 (18-dic-2026), contador y abogado contratados (18-dic-2026) y el etiquetado del carril (12-feb-2027).

---

## 4. Releases por valor

### Hitos con nombre

Las definiciones son iguales a las de la iteración 5, con estos cambios:

| Hito | Cambio |
|---|---|
| **D-PV** | Se registra con la primera `prepaidSale` cuyo `quoteSentAt` cargó **`presale:mark-sent --sale --channel EMAIL`** (H5-21). `presale:quote` solo crea el presupuesto |
| **D-FB** | Igual definición. Además, es **el inicio de la cobertura prepaga de cada piloto con preventa**, sin excepción (P-94) |
| **Fecha límite de cobertura** | Deja de ser un hito de inicio. Es una fecha **por venta** (`coverageStartDeadline`) desde la que nace el reembolso completo a pedido si la cobertura no empezó |

### Resumen de la secuencia (solo las filas que cambian)

| Release | Nombre | Criterios / puntos | Semanas | Fechas | Carril al lado |
|---|---|---|---|---|---|
| R3b | Evaluaciones completas | ~60 / ~78 | 4 + 1 | S42–S47 · 18-oct → 28-nov-2027. **La semana de holgura (S47) es el colchón de P1 y P2** (P-96) | K4 |
| P1 | Nube, abiertas y herramientas | ~50 / **~60 después del corte** (P-96) | 3 + 1 | S48–S51 · 29-nov → 26-dic-2027 | K4 |
| P2 | Escalas, ranking y Q&A | ~50 / **~60 después del corte** (P-96) | 3 + 1 | S54–S57 · 10-ene → 6-feb-2028 | K4 (termina S55), K5 |
| R4a | Biblioteca y plantillas | ~66 / ~86 | 5 + 1 | S58–S63 · 7-feb → 19-mar-2028 | K5 (O3a; F82.1 primero) |
| **R4o** | Consola de operación completa | ~45 / ~60 | 3 + 1 | S64–S67 · 20-mar → 16-abr-2028. **Entrada: R4a y F82.1 al 100 % en staging** | K5 termina en **S67** |

El resto de la tabla es igual a la iteración 5. D-LA (S68 · 17-abr-2028) y D-AC (S79 · 3-jul-2028) no se mueven.

**P-96 aplicado (H5-04).** El 19-nov-2027 se etiquetan P1 y P2. Con el factor de 1,3 dan ~65 puntos cada uno; se recortan ~5 puntos de cada uno por valor visible, hasta quedar en ≤ 60 (3 semanas × 20). El criterio del corte: pasan a después de D-AC las funciones **menos usadas** por los pilotos según las métricas de uso de R1a a R3b (no se eligen hoy, porque ese dato todavía no existe). Lo recortado se anota en el Índice con su release de destino (R6 o posterior). Si R3b termina en S46, la semana S47 se usa para empezar P1; si no, es la holgura de R3b y P1 arranca en S48 igual.

**Camino crítico.** Igual que la iteración 5: R4a → R4o → R4b hasta D-LA; R4c hasta D-AC. Cambia la holgura del carril: **O3a termina en S67**, sin holgura antes de D-LA. La protege el control de S63 (abajo).

**Variante con segunda célula, corregida (H5-10).** Se usa para adelantar el cobro, no el lanzamiento. Gabriel no la eligió; queda escrita para que, si se elige, no tenga dependencias rotas.

| Célula B (2 personas desde S36) | Célula principal | Carril |
|---|---|---|
| P1 S36–S39, P2 S40–S43, O3a + O3b S44–S57 (F82.1 primero) | R3a S36–S41, R3b S42–S47, R4a S48–S55 (con el receso adentro), R4c S56–S60, adelanta R6 en S61–S63, R4b S64–S69 (**D-LA = 20-mar-2028**), **resto de R6 en S70–S72 (2 + 1)** | B2 S36–S55, **preparación de la sombra S56–S57**, sombra **S58–S65** (estirable a S69), cobros internos desde S58 (AF-05 al 24-ene-2028) |

Las cuatro correcciones:
1. **`purchaseWaitlistEntry` nace en R4c** en la variante, porque R4c va antes de R4b y su checkout funciona detrás de la lista de espera.
2. **La ola 2 cierra el día anterior a D-LA**: con la regla de D73, `min(14-feb + 46 días, D-LA − 1)` = **19-mar-2028**. Cumple P-92.
3. **R6 tiene fechas completas**: S61–S63 y S70–S72 (1-may → 21-may-2028).
4. **La sombra tiene 2 semanas de preparación** (S56–S57). El cifrado y la seudonimización ya vienen de K4, igual que en la variante base.

Resultado igual que antes: D-AC = S70 (1-may-2028), aviso fundador en S66 (3-abr), D-FB = 2-jun-2028. Si la variante se elige **antes de D-PV**, la fecha límite de la ola 1 se calcula con ese D-FB (2-ago-2028).

### Carril de operación (consola)

| Paso | Cuándo | Qué entrega |
|---|---|---|
| O0 — CLI auditada | K1 y crece | Igual que la iteración 5, más: `presale:mark-sent`, `presale:import --pending`, el job `presale:extend-pending-coverage` y la validación nueva de `pilot:extend-benefit` |
| **O3a** — Consola web para el lanzamiento | **K5 (S56–S67)**, ~65 puntos; criterio de entrada de R4b | Igual que la iteración 5. **Orden: F82.1 (acceso, 2FA y estructura de `apps/admin`) en S56–S59**, después el resto. Suma "días de cobertura regalados" (D72) en la pantalla de preventa |
| **O3b** — Consola web completa | R4o (célula, S64–S67); criterio de entrada de R4b | Igual que la iteración 5. Construye sobre F82.1 ya en staging |

### Cambios a releases puntuales

- **R4o.** Criterio de entrada: R4a **y F82.1 al 100 % en staging** (H5-05). Su alcance son los ~42 criterios de O3b más las pantallas de promociones de la Grilla (H5-21; no los 99 de toda la Fase 8.2). **No es el corte de respaldo de K5.** Lo único que puede recibir de K5 es lo que quede de O3a en el control de S63, hasta 20 puntos, dentro de su semana de margen (S67). Así ninguna pantalla pasa a después de D-LA (P-93). Para los pilotos, R4o no tiene salida visible y cae en el primer mes de clases: no les cambia nada (H5-21, texto corregido).
- **R4c.** La importación de las ventas no piloto corre **en lote** con `presale:import --pending` desde S74, idempotente, y se puede repetir las veces que haga falta (D79).
- **R5.** Salida técnica igual que la iteración 5, más: **0 coberturas de preventa vencidas con el checkout cerrado** (consulta sobre `presaleCoverageExtension` y grants o suscripciones de preventa) y **0 suscripciones importadas en `PAST_DUE` antes de D-AC**.
- **R6.** Al dividir Completo, una preventa importada conserva lo de su versión de grilla **por GD-2** (`subscription.gridVersionId` = la de la venta) hasta renovar, y recibe lo nuevo por GD-1 (D66 reescrita). PV-22 se prueba sobre una suscripción importada.

---

## 5. Carril paralelo de cobro

### Bloques del carril, con capacidad (solo las filas que cambian)

| Bloque | Semanas | Fechas | Capacidad | Puntos | Qué cambia respecto de la iteración 5 | Corte de respaldo |
|---|---|---|---|---|---|---|
| K2 | S12–S19 | 22-mar → 16-may-2027 | 44,8 | ~44 → **reestimar el 12-feb-2027** | Suma `presaleWave.coverageStartDeadline`, `presale:mark-sent` y el control de frescura fiscal (D78). Objetivo al reestimar: ≤ 40,3 (90 %) | `presale:report` por mes pasa a K3 |
| K3 | S20–S35 | 17-may → 5-sep-2027 | 89,6 | ~90 → **reestimar el 12-feb-2027** | Suma `presaleCoverageExtension` y el job `presale:extend-pending-coverage` (D72), el resguardo del job de renovación, `presale:import --pending` (D79) y `subscription.gridVersionId` desde la venta (D66). Objetivo: ≤ 80,6 (90 %) | La vista de impacto de precios de F8.21 pasa a K4; si K4 no tiene lugar, a K6 (se necesita recién para la evaluación trimestral de julio-2028) |
| K4 | S36–S55 | 6-sep-2027 → 23-ene-2028 | 100,8 | ~100 | **Suma el cifrado y la seudonimización del export de la sombra, con el spike S14** (H5-16). **`educationVerification` manual pasa a K6** a cambio (era su corte de respaldo; se aplica por adelantado). El intercambio se confirma con los tamaños del 12-feb-2027 | Refuerzo con una persona de la célula (regla de abajo) |
| **K5 — O3a** | **S56–S67** | 24-ene → 16-abr-2028 | **67,2** | **~65** (50 criterios × 1,3, H5-05) | F82.1 primero (S56–S59), entrada de R4o. **Control en S63**: si la proyección dice que O3a no termina en S67, la célula toma lo que falte (hasta 20 puntos) en la semana de margen de R4o | Lo que quede, a la célula en S67. Nunca después de D-LA |
| **K6 — Sombra, cobros internos y salida** | **S68–S78** | 17-abr → 2-jul-2028 | **61,6** | ~40 + operación | Ya no construye el cifrado ni la seudonimización (vienen de K4). Hace el despliegue del entorno, `shadow:seed-subscriptions`, `shadow:record-sample`, credenciales por entorno y la banda por configuración (D76) en **S68–S69**, más `educationVerification` manual | — (la holgura es para operación) |

**Recalibración del carril** (corrige H5-15):
- Las mediciones siguen en S27, S42 y S48, contra 5,6 puntos por semana.
- **Regla nueva**: si al etiquetar (12-feb-2027) algún bloque queda por encima del 90 % de su capacidad, **basta una medición** por debajo de 5,0 (la de S27) para aplicar los cortes de respaldo y decidir el refuerzo de K4 **antes de que empiece K4 (S36)**. Si ningún bloque pasa del 90 %, vale la regla de la iteración 5 (dos mediciones seguidas).
- Lo que nunca se recorta: la sombra, los cobros internos y la importación de la preventa.

---

### Preventa: cambios a la rebanada mínima

Todo lo de las iteraciones 4 y 5 sigue vigente, salvo lo que se reescribe acá.

#### Para quién, a qué precio y con qué cobertura (reescrito)

| Cliente | Precio | Cobertura | Límites |
|---|---|---|---|
| **Organización piloto** (inscripta antes de D-LA; tope 50) | 50 % del precio anual vigente de su línea, sobre todas sus licencias (P-84) | **Empieza en D-FB y dura 12 meses. Nunca empieza antes de D-AC** (P-87, P-94). Desde su `coverageStartDeadline`, y mientras la cobertura no haya empezado, puede pedir el **reembolso completo** | Opcional (P-84). Ocupa un lugar del tope de 50 |
| **Institución privada o empresa no piloto** | Precio anual vigente menos 20 % solo el primer año (cupón `ONCE`, P-88) | Desde el pago, o desde una fecha acordada que no pase de 60 días. **Mientras el checkout no abrió, ninguna cobertura termina**: el job de D72 la extiende antes de que venza. Al abrir, el fin queda en `max(fin actual, D-AC + 30 días)`. Nunca se acorta | No ocupa lugar del tope de 50. Tope operativo de 20 ventas por ola |
| Todas | — | — | Tope fiscal por monto (D62), con dato fiscal al día (D78), y ventana de la ola (D65, D73) |

#### Cobertura de pilotos: P-94 (reemplaza la sección de la iteración 5)

1. `prepaidSale.coverageStartDeadline` se copia de `presaleWave.coverageStartDeadline` al crear el presupuesto, y **no cambia nunca** (principio 12). `coverageStartsAt` queda null.
2. **Texto de la factura manual** (a confirmar con C-15 y A-18 el 5-abr-2027): "Período de servicio: 12 meses desde el fin de tu acceso de piloto. Si al {coverageStartDeadline} ese período no comenzó, puedes pedir el reembolso completo".
3. En D-AC, `checkout:open-ars` fija **`coverageStartsAt = D-FB`** y agenda `presale:activate-coverage` para ese instante. Como D-FB = `max(D-AC + 30 días, aviso + 60 días)`, la cobertura siempre empieza **después** de D-AC: no existen períodos retroactivos ni un inicio sin cobro abierto.
4. El job `presale:activate-coverage` hace lo mismo que en la iteración 5: importa la venta (suscripción con `currentPeriodStart = coverageStartsAt`) y cierra el beneficio de piloto en el mismo instante.
5. **Reembolso completo** (`presale:refund --full`): permitido si `now ≥ coverageStartDeadline` y (`coverageStartsAt` es null o `now < coverageStartsAt`). Cubre los dos casos que la revisión marcó:
   - D-AC todavía no ocurrió al llegar la fecha límite: el derecho existe desde la fecha límite hasta D-FB, sea cuando sea;
   - D-AC ocurrió pero D-FB cae después de la fecha límite: el derecho existe desde la fecha límite hasta D-FB.
   Antes de la fecha límite, aplican el arrepentimiento y la baja de la iteración 4 (A-02, A-03).
6. **Aviso del derecho** (pregunta 1 de la sección 15): según lo que decida Gabriel, el día de la fecha límite se manda un email y se muestra en "Configuración → Plan", o solo se muestra en la app.
7. **`pilot:extend-benefit` sobre un piloto con preventa** (D77, H5-17): corre `coverageStartsAt` y reprograma el job, **pero se niega** con 409 `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE` si el nuevo D-FB pasaría la fecha límite. Una cortesía de soporte nunca crea un derecho de reembolso. Sobre un piloto **sin** compra, la extensión mueve también `couponCode.validUntil` a nuevo D-FB + 30 días (P-89).

#### Extensión sin cargo de los no piloto (D72, reemplaza la mecánica de la iteración 5)

- **Job diario `presale:extend-pending-coverage`** (03:00 hora argentina, por `DueWorkRunner`), activo **mientras `checkoutOpenedAt` es null**:
  - busca coberturas de preventa no piloto, tanto grants `PREPAID` como suscripciones importadas cuyo período vigente está cubierto por una factura `PREPAID_IMPORT`, con fin ≤ hoy + 7 días;
  - extiende el fin 30 días: `organizationGrant.endsAt` o `subscription.currentPeriodEnd`;
  - escribe una fila en `presaleCoverageExtension` (venta, objeto extendido, fin anterior, fin nuevo, motivo `CHECKOUT_PENDING`, instante);
  - encola `billing.prepaid_coverage_extended` con la fecha nueva.
  Es idempotente: correrlo dos veces el mismo día no extiende dos veces.
- **`checkout:open-ars`**, paso 3: fija el fin definitivo de cada cobertura no piloto en `max(fin actual, D-AC + 30 días)`, con motivo `CHECKOUT_OPENED`, y avisa la fecha final. Desde ahí el job queda inactivo.
- **Resguardo en el job de renovación**: si llega al fin de un período cubierto por `PREPAID_IMPORT` con `checkoutOpenedAt` null, **no genera factura ni pasa a `PAST_DUE`**: aplica la extensión y levanta una alerta en O4 ("una cobertura llegó a su fin sin extensión previa"). Es defensa en profundidad; el job diario debería haberla extendido 7 días antes.
- **Resguardo en el resolver de entitlements**: un grant `PREPAID` vencido con `checkoutOpenedAt` null se lee como vigente y levanta la misma alerta.
- **Medio de pago**: `billing.payment_method_required` (30, 7 y 1 día antes del fin) solo se envía con el checkout abierto. Con el fin en D-AC + 30 días, el aviso de 30 días sale el mismo día de D-AC.
- **Costo visible**: O3a y O4 muestran "días de cobertura regalados" y su valor proporcional, sumando `presaleCoverageExtension`.

#### Olas y fecha límite ancladas a eventos (D73, H5-11)

| Fecha | Regla | Valor con S1 = 4-ene-2027 |
|---|---|---|
| Apertura de la ola 1 | D-PV | 14-jun-2027 |
| Cierre de la ola 1 | 31-oct-2027; si D-PV se corre, D-PV + 139 días; nunca después del 30-nov-2027 | 31-oct-2027 |
| Apertura de la ola 2 | Publicación de la lista de R4a + 7 días, nunca antes del 14-feb-2028 | 14-feb-2028 (lista el 7-feb) |
| Cierre de la ola 2 | Apertura + 46 días, nunca después de D-LA − 1 día | 31-mar-2028 |
| `coverageStartDeadline` de la ola | **Al ejecutar `presale:wave-open`**: D-FB prevista ese día + 2 meses. Se guarda en `presaleWave` y se copia a cada venta | Ola 1: **2-oct-2028** (D-FB prevista 2-ago-2028) |

- `presale:wave-open --deadline` recibe la fecha calculada y la vista previa muestra de qué D-FB prevista sale. Es el único comando que recibe una fecha prevista como dato (excepción explícita al principio 12, porque esta fecha **se imprime**). Queda auditado con motivo y TOTP.
- Si S1 se corre **antes de D-PV**, se recalculan las cinco fechas con la tabla. Si se corre **después**, las ventas ya hechas conservan su fecha límite y la ola 2 toma el pronóstico nuevo.
- Con S1 corrido 4 semanas, D-PV cae el 12-jul-2027, la ola 1 cierra el 28-nov-2027, la ola 2 abre recién cuando se publique la lista de R4a y la fecha límite de la ola 1 queda a 2 meses del D-FB de ese momento. Desaparece el caso de la revisión (margen de 33 días y ola 2 con precios viejos).

#### Tope fiscal: frescura del dato (D78, H5-18)

- `presale:quote` muestra la fecha de la última `fiscalTurnoverEntry` y **se niega** con 409 `PRESALE_FISCAL_DATA_STALE` si no hay entrada del mes calendario anterior. Si Gabriel no tiene otra actividad (lo dice AF-00), se carga una entrada en cero.
- Lo facturado fuera de Tribu en el mes en curso no se ve. Eso lo cubre el margen del tope: el 70 % de la categoría (C-01).
- **Recordatorio de actualización del tope**: O4 muestra una alerta cuando corresponde revisar `presaleFiscalCap`, con la periodicidad de actualización de las categorías que responda C-01 (pregunta sumada, 5-abr-2027).
- Después de D-AC, lo que factura el motor no tiene tope duro, solo la alerta del 80 % (igual que la iteración 5).

#### Importación en lote (D79, H5-14)

- `presale:import --pending` importa todas las ventas no piloto `INVOICED` sin importar, una transacción por venta, idempotente. Gabriel la corre una vez en S74 y cuando quiera después.
- `checkout:open-ars` corre `presale:import --pending` como un paso más, **en lugar de negarse** si quedan ventas sin importar. Se niega solo si alguna importación falla, y lista cuál y por qué.

#### Acceso durante la cobertura (D66 reescrita, H5-03)

- **Antes de importar** (no pilotos): el grant `PREPAID` es un **grant de plan**: `planCode = COMPLETE`, `featureKey` null, `kind = GRANT`, `source = PREPAID`, `gridVersionId` = la versión del día de la venta. La forma ya existe en `organizationGrant` (Grilla L221: "exactamente uno de `featureKey` o `planCode`"); solo se suman `source = PREPAID` y `gridVersionId`. El resolver toma la unión de Completo en esa versión y en la vigente; para los límites numéricos, GD-1 (gana el más generoso).
- **Al importar** (pilotos y no pilotos): `subscription.gridVersionId` = **la versión de la venta**, no la vigente el día de la importación. Con eso, GD-2 conserva lo que la venta compró hasta renovar y GD-1 suma lo nuevo al instante. No hace falta ninguna regla especial en el resolver.
- Una extensión de D72 **no es una renovación**: no mueve `gridVersionId`.

#### Criterios de aceptación de la preventa (cambios)

| # | Dado | Cuando | Entonces |
|---|---|---|---|
| PV-11 (reescrito) | Venta importada; `checkoutOpenedAt` null; reloj al fin del período − 1 día, sin que el job diario haya corrido (fallo simulado) | Corre el job de renovación | 0 facturas; la suscripción sigue `ACTIVE` con el fin extendido 30 días; fila en `presaleCoverageExtension`; alerta en O4; ningún `billing.payment_method_required` |
| PV-12 (reescrito) | Piloto con venta pagada; fecha límite 2-oct-2028; D-AC = 3-jul-2028 | `checkout:open-ars` | D-FB = 2-ago-2028; `coverageStartsAt` = 2-ago-2028; job agendado; no existe suscripción hasta esa fecha; `presale:refund --full` se niega antes y después (la cobertura empieza antes de la fecha límite) |
| PV-16 (reescrito) | Piloto con preventa; fecha límite 2-oct-2028; D-FB 2-ago-2028 | `pilot:extend-benefit` a 15-oct-2028; después, a 20-sep-2028 | El primero: 409 `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE`, sin cambios. El segundo: `coverageStartsAt` = 20-sep-2028 y el job reprogramado |
| PV-19 (reescrito) | Venta no piloto pagada el 1-jul-2027 (fin 1-jul-2028); D-AC se atrasa al 15-jul-2028 | Corre el job diario el 24-jun-2028; se consulta el acceso el 2-jul; corre `checkout:open-ars` el 15-jul | 24-jun: fin = 31-jul-2028 y `billing.prepaid_coverage_extended`. 2-jul: acceso a Completo vigente. 15-jul: fin = max(31-jul, 14-ago) = **14-ago-2028** y aviso con la fecha final |
| PV-22 (reescrito) | Venta no piloto con grilla `v3`, importada; R6 publica `v5`, que le quita a Completo una feature; `v4` le había sumado otra | Resolver de entitlements durante el período importado | Conserva la feature quitada (GD-2, `subscription.gridVersionId = v3`) y tiene la sumada (GD-1); al renovar pasa a `v5` |
| PV-25 | Piloto con venta pagada; fecha límite 2-oct-2028; D-AC = 16-oct-2028 (atraso) | El piloto pide el reembolso el 20-oct-2028 | D-FB = 15-nov-2028; `presale:refund --full` permitido (fecha límite cumplida, cobertura sin empezar); NC manual registrada; venta `REFUNDED`; el beneficio de piloto sigue hasta D-FB |
| PV-26 | Piloto con venta pagada; fecha límite 2-oct-2028; D-AC = 15-sep-2028 | El piloto pide el reembolso el 5-oct-2028 | D-FB = 15-oct-2028; `--full` permitido el 5-oct; el 16-oct (cobertura empezada) se niega y aplica la baja normal |
| PV-27 | Piloto **sin** compra; D-FB 2-ago-2028; `validUntil` 1-sep-2028 | `pilot:extend-benefit` a 20-sep-2028 | `couponCode.validUntil` = 20-oct-2028 |
| PV-28 | `checkoutOpenedAt` null; venta con fin dentro de 7 días | El job diario corre dos veces el mismo día | Una sola extensión, una sola fila, un solo aviso |
| PV-29 | Última `fiscalTurnoverEntry` de hace dos meses calendario | `presale:quote` | 409 `PRESALE_FISCAL_DATA_STALE` con la fecha de la última carga |
| PV-30 | 2 ventas no piloto `INVOICED` sin importar | `checkout:open-ars` | Las importa en el mismo paso (dos suscripciones, dos facturas `PREPAID_IMPORT`) y continúa; si una falla, se niega y la lista |
| PV-31 | Ola 2 con apertura 14-feb-2028 y D-LA registrado en 20-mar-2028 (variante) | Se calcula el cierre | 19-mar-2028 |
| PV-32 | Presupuesto creado y no enviado | Se consulta D-PV | D-PV sin registrar; después de `presale:mark-sent`, D-PV = ese instante |

---

### Entorno de sombra (cambios)

Todo lo de la iteración 5 sigue vigente, con estos cambios:
- **El cifrado y la seudonimización del export se construyen en K4**, junto con el spike S14 (H5-16). En S14 se confirma también que ARCA de homologación acepta CUIT de prueba con formato válido (la revisión no lo pudo verificar).
- **`shadowSample` vive en el esquema común** (D76, H5-12): la migración es la misma en los cuatro entornos y la tabla queda vacía en producción. Los comandos `shadow:*` se habilitan con **`TRIBU_SHADOW_TOOLS_ENABLED`** (solo `true` en `shadow`) y no leyendo el nombre del entorno.
- **La banda de color** se configura con **`TRIBU_ENV_BANNER`** (texto y color; vacía en producción), y la leen las dos consolas y el prompt de la CLI. Ningún módulo lee el nombre del entorno, y el test de Arquitectura se mantiene.
- **Fechas**: preparación en K6, S68–S69. Ventana **S70–S77 (1-may → 25-jun-2028)**, estirable a S78 (2-jul) sin mover D-AC. La condición de salida no cambia: 4 semanas seguidas sin diferencias en la muestra y 30 días de invariantes.

### Cobros reales internos

Igual que la iteración 5 (altas el 10-abr-2028, S67). Dependen de K4 (motor) y de AF-05 (24-ene-2028), no de K6.

### Apertura del checkout (`checkout:open-ars`)

Pasos que cambian respecto de la iteración 5:
- **Paso 3**: fija D-FB; para cada piloto con preventa, `coverageStartsAt = D-FB` y el job de activación (P-94); para cada no piloto, fin = `max(fin actual, D-AC + 30 días)` (D72); fija `validUntil` de los códigos fundador no canjeados (P-89); desactiva `presale:extend-pending-coverage`.
- **Paso de importación**: corre `presale:import --pending` (D79) en vez de negarse.

---

## 6. Spikes tempranos

Iguales que la iteración 5, con un cambio:
- **S14** (export para la sombra) pasa a **K4** (S36–S55), junto con el cifrado y la seudonimización, y suma la verificación de los CUIT de prueba en ARCA de homologación.

---

## 7. Migraciones por release

Cambios respecto de la iteración 5:

| Release | Tablas que nacen o cambian | Notas |
|---|---|---|
| K2 (despliega con R1b) | Igual que la iteración 5, más **`presaleWave.coverageStartDeadline`** y `organizationGrant.source += PREPAID`. El grant `PREPAID` usa `planCode` (columna existente) | `gridVersionId` solo en grants `PREPAID` |
| K3 | **`presaleCoverageExtension`** (id, prepaidSaleId, targetKind `GRANT`/`SUBSCRIPTION`, targetId, previousEndsAt, newEndsAt, reason `CHECKOUT_PENDING`/`CHECKOUT_OPENED`, createdAt escrito con el `Clock`) | Sin `default now()` (C7) |
| K6 | **`shadowSample` en la migración común** | Vacía en producción; la reemplaza la regla de la iteración 5 ("solo en la base de `shadow`") |
| Variante con segunda célula | `purchaseWaitlistEntry` nace en R4c | Solo si se elige la variante |

---

## 9. Mapa de dependencias

```mermaid
flowchart TB
  P0[P0 + P0.6 specs + P0.7 alta fiscal + P0.8 célula y contrataciones]
  EST[Estimación R0a 31-dic-2026] --> VAL[Validación célula 4-5 ene]
  P0 --> EST
  VAL --> R0a[R0a Unión por código S1-S6]
  R0a --> R0b[R0b hito interno S7-S11]
  P0 --> R0b
  R0b --> R1a[R1a Primera clase S12-S17] --> R1b[R1b Identidad S18-S23]
  R1b --> R2a[R2a Quiz y resultados S24-S29] --> R2b[R2b S30-S35]
  R2b --> R3a[R3a S36-S41] --> R3b[R3b S42-S47 con holgura S47]
  ETQ[Etiquetado P1 y P2 19-nov-2027] --> P1
  R3b --> P1[P1 ~60 S48-S51] --> P2[P2 ~60 S54-S57]
  P2 --> R4a[R4a Biblioteca S58-S63] --> R4o[R4o Consola completa S64-S67]
  F821[F82.1 en staging S59] --> R4o
  R4o --> R4b[R4b Lanzamiento D-LA S68]
  R4b --> R4c[R4c Checkout en pesos S74-S78]
  R4c --> AC((D-AC S79))
  AC --> R6[R6 S79-S84] --> R7[R7 S85-S87]
  AC --> R5b[R5b USD carril]

  R0b --> K1[K1 O0 + C17 mínimo] --> K2[K2 pilotos + preventa]
  TD[Tanda de diseño C y A 5-abr-2027 con C-12 C-13 C-20] --> K2
  K2 --> PV((D-PV S24 ola 1))
  P0 --> PV
  R1b --> PV
  K2 --> K3[K3 B1 + import + extensión D72] --> K4[K4 B2 + cifrado y seudonimización]
  K4 --> K5[K5 O3a S56-S67]
  K5 --> F821
  K5 --> R4b
  R4a --> OL2((Ola 2 lista R4a + 7 días))
  K4 --> K6[K6 S68-S78]
  K6 --> SH[Sombra S70-S77]
  K4 --> CI[Cobros internos desde S67]
  SH --> AC
  CI --> AC
  AV[Aviso fundador S70] --> FB((D-FB 2-ago-2028))
  AC --> FB
  FB --> ACT[presale:activate-coverage]
  EXT[presale:extend-pending-coverage mientras el checkout está cerrado] --> AC
  AC --> PC((D-PC)) --> PA((D-PA))

  S15{{S15 dos puntos de venta S10}} --> TD
  S13{{S13 link de pago}} --> PV
  S14{{S14 export para sombra en K4}} --> K4
  S4{{S4 Paddle}} --> R5b
  S6{{S6 cuentas institucionales}} --> R3a
```

---

## 10. Construir pensando en lo que viene

D1 a D71 siguen vigentes, salvo **D63 y D66, que se reescriben**. Nuevas: D72 a D79.

| # | Decisión temprana | Release | Lo necesita | Qué evita |
|---|---|---|---|---|
| **D63 (reescrita)** | Pilotos: cobertura desde D-FB, nunca antes de D-AC; `coverageStartDeadline` es el disparador del reembolso completo, no un inicio. No pilotos: ninguna cobertura termina mientras el checkout esté cerrado (D72) | K2 (columnas), K3 (jobs) | D-AC, D-FB | Inicio sin cobro abierto, períodos retroactivos, reembolso que se extingue cuando nace (H5-02) |
| **D66 (reescrita)** | Grant `PREPAID` como grant de plan con `gridVersionId` hasta importar; al importar, `subscription.gridVersionId` = la de la venta, y GD-1 + GD-2 hacen el resto | K2, K3 | R6 | Features perdidas o no recibidas por una preventa importada (H5-03) |
| D72 | Job diario `presale:extend-pending-coverage` + `presaleCoverageExtension` + resguardo en renovación y resolver mientras `checkoutOpenedAt` es null | K3 | D-AC | Días sin servicio para quien pagó; `PAST_DUE` antes de que exista el checkout (H5-01) |
| D73 | Olas y fecha límite ancladas a eventos; fecha límite fijada al abrir cada ola y copiada a cada venta, inmutable | K2 | Ola 1, ola 2, facturas | Ola 2 con precios viejos; fecha límite casi segura de alcanzarse si S1 se corre (H5-11) |
| D74 | `planCode` desconocido → 400 `VALIDATION_ERROR`; conocido y no comprable → 409 `PLAN_NOT_AVAILABLE` | R0a (registro), K3 (checkout) | R4c | Un código con dos HTTP según la spec (H5-08) |
| D75 | Ajuste por IPC solo `QUARTERLY` en el MVP (P-76) | K1 (seed), K4 | D-AC | Una regla mensual que contradice P-76 y A-01 |
| D76 | Entorno visible por configuración (`TRIBU_ENV_BANNER`, `TRIBU_SHADOW_TOOLS_ENABLED`); `shadowSample` en el esquema común; variables `TRIBU_<PORT>_PROVIDER` | R0a (nombres), K6 | Sombra | Un test de Arquitectura que bloquea D68 o migraciones por entorno (H5-12) |
| D77 | `pilot:extend-benefit` no pasa la fecha límite de un piloto con preventa y mueve `validUntil` de un piloto sin compra | K2 | D-FB | Reembolsos creados por una cortesía; códigos que vencen antes que el beneficio (H5-17) |
| D78 | `presale:quote` exige el dato fiscal del mes anterior; alerta de actualización del tope | K2 | Preventa | Presupuestos contra un tope o un facturado viejo (H5-18) |
| D79 | `presale:import --pending` en lote, idempotente; `checkout:open-ars` lo corre en vez de negarse | K3 | D-AC | Una tarea manual de Gabriel que bloquea la apertura (H5-14) |

---

## 11. Resolución de hallazgos

### Hallazgos de la revisión crítica de la iteración 5

| H5-xx | Severidad | Estado | Cómo |
|---|---|---|---|
| H5-01 | Bloqueante | **Resuelto** | D72: job diario que extiende 30 días toda cobertura no piloto a 7 días de su fin mientras `checkoutOpenedAt` es null, más resguardos en renovación y resolver; `checkout:open-ars` solo fija el fin definitivo. PV-11 y PV-19 reescritos (D-AC el 15-jul y acceso verificado el 2-jul), PV-28. Salida de R5: 0 coberturas vencidas con el checkout cerrado |
| H5-02 | Bloqueante | **Resuelto** | P-94 → D63 reescrita: `coverageStartsAt = D-FB`, siempre después de D-AC; la fecha límite habilita el reembolso completo mientras la cobertura no empezó. Texto de factura nuevo, a confirmar con C-15 y A-18 el 5-abr-2027. PV-12, PV-25 y PV-26 |
| H5-03 | Alta | **Resuelto** | D66 reescrita: `subscription.gridVersionId` = la de la venta al importar; GD-2 y GD-1 dan la unión. El grant `PREPAID` usa la columna `planCode`, que ya existe (la revisión decía que faltaba; Grilla L221 la tiene). PV-22 reescrito |
| H5-04 | Alta | **Resuelto** | P-96: corte de ~5 puntos por release al etiquetar (19-nov-2027), funciones menos usadas a después de D-AC, holgura de R3b como colchón. D-LA se mantiene |
| H5-05 | Alta | **Parcial** | K5 pasa a S56–S67 (67,2) para O3a recalculada en ~65; F82.1 primero y como entrada de R4o; R4o deja de ser corte de respaldo de K5 y solo absorbe hasta 20 puntos en S67. **Queda abierto el número real**: O3a usa el 97 % de su capacidad y sin holgura antes de D-LA. Se confirma al etiquetar F82 (12-feb-2027) y en el control de S63 |
| H5-06 | Alta (R0a) | **Resuelto** | P-97: estimación de Gabriel + agente al 31-dic-2026; validación de la célula el 4 y 5-ene-2027 (R0a-4 y R0a-4b) |
| H5-07 | Media | **Resuelto** | La estimación incluye C1, C16, C18, S5 y S8 (principio 10). Corte de respaldo de R0a escrito en la sección 3 |
| H5-08 | Media (R0a) | **Resuelto** | D74 (400 desconocido / 409 no comprable). El ítem `seats` de la lista cerrada se corrige a lo aplicado. Aplicación de F8-139 y F8 L749 antes del 1-ene-2027 |
| H5-09 | Media (R0a) | **Resuelto** | Script que lista todos los códigos citados por las specs y los pasa al registro antes del 1-ene-2027; DS-20 sin excepciones (R0a-2) |
| H5-10 | Media | **Resuelto** | Variante corregida: `purchaseWaitlistEntry` en R4c, ola 2 cierra el 19-mar-2028, resto de R6 en S70–S72, preparación de la sombra en S56–S57 |
| H5-11 | Media | **Resuelto** | D73: olas ancladas a D-PV, a la lista de R4a y a D-LA; fecha límite fijada al abrir cada ola y copiada a cada venta |
| H5-12 | Media | **Resuelto** | D76: `shadowSample` en el esquema común, `TRIBU_ENV_BANNER` y `TRIBU_SHADOW_TOOLS_ENABLED`, nombres de variables unificados |
| H5-13 | Media | **Resuelto** | C-12 y C-13 pasan a la tanda del 5-abr-2027, con plan B (columnas ya previstas) |
| H5-14 | Media | **Resuelto** | P-95: 12–15 h por semana durante las dos olas; tope semanal de presupuestos si se pasan las 15 h dos semanas seguidas; importación en lote (D79). Las tareas fijas de Gabriel quedan listadas en la sección 14 |
| H5-15 | Media | **Parcial** | Texto de la sección 14 corregido (R0a da el techo; se planifica con R1a); regla de una sola medición si algún bloque pasa del 90 % al etiquetar. **Queda abierta** la reestimación de K2 y K3 con sus tamaños reales (12-feb-2027) |
| H5-16 | Media | **Parcial** | Cifrado, seudonimización y S14 pasan a K4, a cambio de `educationVerification` manual, que va a K6; ventana de la sombra en S70–S77 con 2 semanas de preparación. **Queda abierto** que el intercambio sume lo mismo en puntos (12-feb-2027); si no, se aplica el refuerzo de K4 |
| H5-17 | Media | **Resuelto** | D77: la extensión no pasa la fecha límite (409 `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE`) y mueve `validUntil` de los pilotos sin compra. PV-16 y PV-27 |
| H5-18 | Baja | **Resuelto** | D78: 409 `PRESALE_FISCAL_DATA_STALE` sin el dato del mes anterior; alerta de actualización del tope con la periodicidad que responda C-01 (5-abr-2027). PV-29 |
| H5-19 | Baja | **Resuelto** | Nota de supersesión de P-89 listada en la sección 12 |
| H5-20 | Baja | **Resuelto** | AF-08 partido: AF-08a (pedido de "Pagos automáticos") al 21-dic-2026, después de AF-00 |
| H5-21 | Baja | **Resuelto** | `presale:mark-sent` carga `quoteSentAt` (PV-32); R4o descrito con ~42 criterios de O3b más promociones; `seats` corregido; texto de R4o para pilotos corregido |

**Conteo: 18 resueltos, 3 parciales (H5-05, H5-15, H5-16), 0 abiertos.** Los tres parciales dependen del mismo evento, el etiquetado del carril del 12-feb-2027, y tienen regla de decisión escrita.

### Verificación de lo que la revisión marcó como no resuelto de la iteración 4

| H4 | Estado en la revisión 5 | Estado ahora |
|---|---|---|
| H4-02 | Parcial | **Resuelto** con D72 (H5-01) |
| H4-04 | Parcial | **Resuelto** con C-12 y C-13 en la tanda de diseño (H5-13) |
| H4-06 | Parcial | **Resuelto** con P-94 y D77 (H5-02, H5-17) |
| H4-07 | Parcial | **Parcial**: P1 y P2 resueltos (P-96); O3a y K3 se confirman el 12-feb-2027 (H5-05, H5-15) |
| H4-09 | Parcial | **Resuelto** con P-95 y P-97 |
| H4-16 | Parcial | **Resuelto** con AF-08a (H5-20) |
| H4-20 | No | **Resuelto** con D66 reescrita (H5-03) |
| H4-21 | Parcial | **Resuelto** con la variante corregida (H5-10) |

### Hallazgos anteriores todavía abiertos

| # | Estado |
|---|---|
| H3-21 | **Abierto**: las notas de supersesión del Índice siguen sin aplicarse. Esta iteración suma P-56 (texto explícito), P-89 y P-91 (sección 12) |
| H-11 (cuentas institucionales) | Abierto, con plan B; se cierra con la institución real antes de S36 |
| H-22 y H-23 (contador y abogado) | Abiertos, con responsable y fecha (18-dic-2026) |

---

## 12. Cambios a specs que exige esta iteración

**No se aplicó ninguno.** Se aplican en las fechas de P0.6. Los marcados **[R0a]** van antes del 1-ene-2027. Siguen pendientes, además, los de las secciones 12 de las iteraciones 2 a 5, con la actualización de abajo para la preventa.

### [[Spec - Planes, límites y cobro]] (Fase 8)

- **[R0a] Regla de `planCode` (D74, choque 1)**:
  - F8 L749: "un código inexistente responde 400 `VALIDATION_ERROR` (`issues[].path = planCode`); un código que existe pero no se puede comprar (`DRAFT`, `RETIRED`, `OFF_SALE` para una compra nueva, `WAITLIST` o moneda sin motor habilitado) responde 409 `PLAN_NOT_AVAILABLE`, según `PlanPurchasability` (R82.15)".
  - F8-139: `TEAM_PLUS` en `DRAFT` → **409 `PLAN_NOT_AVAILABLE`**; código inexistente → **400 `VALIDATION_ERROR`**. El esquema de `contracts` sigue aceptando los dos (solo valida formato).
- **P-85 y D58 (choque 2)**: F8-150 y F8 L943 quedan como están, porque son correctos. El plan corrige su propia redacción: la de las iteraciones 4 (L402 y L600) se reemplaza por "una mensual cuyo primer período pago empieza el 1-mar cambia de precio recién en el período que empieza el 1-jun, su tercera renovación (cuarto período pago)".
- **IPC solo trimestral (D75, choque 3, P-76)**:
  - L235 y L801: `periodicity` admite solo `QUARTERLY` en el MVP (la columna se mantiene para no cambiar el esquema si después se suma otra).
  - L237: se quita "cada mes en `MONTHLY`".
  - **F8-127 se reescribe con una regla `QUARTERLY`**, conservando lo que prueba: (a) una evaluación cuyo redondeo da el monto vigente no crea propuesta; (b) la evaluación de abril, con el IPC de marzo (1.048,6), propone 10.500,00 con origen `INDEX_ADJUSTMENT` y su motivo; (c) correr el job dos veces el mismo día no crea otra; (d) una propuesta sin aprobar no impide la evaluación del trimestre siguiente. Las fechas y el ancla se recalculan en la spec con el calendario trimestral de D59.
  - Cualquier otro criterio con `MONTHLY` en una regla de ajuste pasa a `QUARTERLY`.
- **Preventa** (reemplaza la lista de la iteración 5):
  - `prepaidSale`: `coverageStartDeadline` (copiada de la ola, inmutable), `coverageStartsAt null`, `discountId null`, `waveId`, `quoteSentAt`.
  - `presaleWave`, con `coverageStartDeadline`; `presaleFiscalCap`; `fiscalTurnoverEntry`; **`presaleCoverageExtension`**.
  - Reglas: D63 y D66 reescritas, D72, D73, D77, D78, D79.
  - Jobs: `presale:activate-coverage` (con `coverageStartsAt = D-FB`), **`presale:extend-pending-coverage`**.
  - Comandos: `presale:mark-sent`, `presale:import --pending`, `presale:refund --full` con la condición de P-94, `pilot:extend-benefit` con D77.
  - `checkout:open-ars`: paso 3 y paso de importación de la sección 5.
  - Resguardo del job de renovación con `checkoutOpenedAt` null.
  - Criterios: PV-15 a PV-24 de la iteración 5 (salvo PV-16, PV-19 y PV-22, que se reescriben); PV-11, PV-12, PV-16, PV-19 y PV-22 reescritos; PV-25 a PV-32 nuevos.
  - Texto de la factura manual del piloto (sección 5), pendiente de C-15 y A-18.
- **NC sobre importadas** (D67), **métricas** (D69), **precios** (D70, D71): igual que la iteración 5.
- **Registro de decisiones**: D-043 a D-047 de la iteración 5, con D-044 reescrita como "Cobertura de preventa: pilotos desde D-FB con reembolso desde la fecha límite (P-94); no pilotos sin vencimiento con el checkout cerrado". Nuevas: D-048 "Olas y fecha límite ancladas a eventos", D-049 "Extensión de piloto acotada por la fecha límite", D-050 "Ajuste por IPC solo trimestral en el MVP".

### [[Spec - Grilla de planes, promociones y beneficios]] (Fase 8.1)

- `organizationGrant.source` suma `PREPAID`; suma `gridVersionId uuid null` (solo con `source = PREPAID`). El grant `PREPAID` es un grant de plan (`planCode = COMPLETE`, `featureKey` null), con la forma que ya admite el check de L221. Se quita la frase de L227 "`PREPAID` como `source` se suma con la preventa, cuando se decida".
- Resolver: unión de Completo en `gridVersionId` y en la vigente para grants `PREPAID`; límites por GD-1.
- `subscription.gridVersionId` de una suscripción importada = la de la venta (excepción explícita a "versión vigente al crear"). PV-22 reescrito.
- Una extensión de cobertura (D72) no es una renovación: no mueve `gridVersionId`.

### [[Spec - Consola de administración]] (Fase 8.2)

- **IPC trimestral (D75)**: L155 "periodicidad (mensual o trimestral)" → "periodicidad trimestral (P-76)". L549: `periodicity: z.literal('QUARTERLY')` (o el enum con un solo valor). **F82-97**: "crea una regla trimestral". **F82-98**: "una regla trimestral activa"; la propuesta que cita es la de F8-127 reescrito, en la evaluación de abril.
- **R82.15 y la tabla de errores**: sin cambios. Se agrega una referencia a F8-139 en la fila de `PLAN_NOT_AVAILABLE`.
- **F82.0 (CLI)** suma: `presale:mark-sent`, `presale:import --pending`, el job `presale:extend-pending-coverage` (visible en la lista de jobs) y la validación de `pilot:extend-benefit` (D77).
- **O3a**: pantalla de preventa con "días de cobertura regalados" y la fecha límite de cada ola. F82.1 se construye primero (S56–S59).
- **Entornos (D76)**: la banda sale de `TRIBU_ENV_BANNER`; los comandos `shadow:*` se habilitan con `TRIBU_SHADOW_TOOLS_ENABLED`.

### [[Spec - Notificaciones]]

- `billing.prepaid_coverage_extended`: se envía en **cada** extensión automática (D72) y en la definitiva de `checkout:open-ars`, con la fecha nueva.
- `billing.payment_method_required`: no se envía con `checkoutOpenedAt` null (igual que la iteración 5).
- Según la respuesta a la pregunta 1 de la sección 15: clave nueva `billing.prepaid_refund_available` (email), "Llegó la fecha límite de tu año prepago: si quieres, puedes pedir el reembolso completo".
- **[R0a]** Los códigos que cita (`NOTIFICATION_CATEGORY_MANDATORY`, `UNSUBSCRIBE_LINK_INVALID`, `WEBHOOK_SIGNATURE_INVALID`) pasan al registro central.

### [[Arquitectura - Monolito modular hexagonal]]

- **[R0a]** Variables unificadas en `TRIBU_<PORT>_PROVIDER` (L102 `PAYMENT_GATEWAY=…` → `TRIBU_PAYMENT_GATEWAY_PROVIDER=…`).
- `TRIBU_ENV_BANNER` y `TRIBU_SHADOW_TOOLS_ENABLED` como configuración; el test "ningún módulo lee el nombre del entorno" se mantiene.
- `shadowSample` en las migraciones comunes, vacía en producción (L106 se mantiene: "ningún entorno tiene tablas exclusivas").
- Seudonimización del export: igual que la iteración 5, construida en K4.

### [[Plan de implementación - Tribu MVP]]

- Releases y fechas de esta iteración: P1 y P2 en ~60 puntos; K5 S56–S67; R4o con entrada F82.1; sombra S70–S77.
- **[R0a] Registro de `ErrorCode`**: todos los códigos citados por las specs (script), más estos dos:

  | Código | HTTP | Dónde nace |
  |---|---|---|
  | `PRESALE_FISCAL_DATA_STALE` | 409 | D78 |
  | `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE` | 409 | D77 |

- `PLAN_NOT_AVAILABLE` (ya en el registro, L338): suma F8-139 a su lista de criterios.

### [[Indice]] (notas de supersesión: H3-21, H4-23 y H5-19)

Las de la iteración 5 siguen pendientes (P-12, P-21/P-22/P-38, P-60, P-65, P-82, P-83, P-84). Esta iteración precisa una y suma tres:
- **P-56 (choque 4)**: "Mercado Pago sigue siendo la pasarela ARS. **Mobbex como segunda pasarela pasa a post-MVP** (el primer cobro, R5, sale con una sola pasarela ARS; el puerto `PaymentGateway` ya la admite sin cambios). Ver Plan de implementación L162 y Arquitectura L107".
- **P-89**: "El código fundador vence y cierra el beneficio; el lugar liberado no se reasigna, porque la inscripción de pilotos cierra en D-LA (P-84)".
- **P-91**: "Precisada por P-94: la fecha límite habilita el reembolso; no fuerza el inicio de la cobertura".
- **P-92**: "La ola 2 cierra a más tardar el día anterior a D-LA (D73)".

---

## 13. Checklists: contador, abogado y alta fiscal

Cambios respecto de la iteración 5. Las filas que no aparecen siguen igual.

### Contador

| # | Cambio | Bloquea |
|---|---|---|
| C-01 | Suma: "¿cada cuánto se actualizan los topes de las categorías del monotributo y cuándo conviene revisar `presaleFiscalCap`?" (D78) | Diseño de la preventa · 5-abr-2027 |
| **C-12** | Sin cambio de contenido. **Se adelanta** (H5-13) | **Diseño de la preventa · 5-abr-2027** (antes 17-may) |
| **C-13** | Sin cambio de contenido. **Se adelanta** (H5-13) | **Diseño de la preventa · 5-abr-2027** (antes 17-may) |
| C-15 | Cambia el texto a validar: "12 meses desde el fin de tu acceso de piloto. Si al {fecha} ese período no comenzó, puedes pedir el reembolso completo" (P-94). Suma: una factura C emitida en 2027 por un servicio que puede empezar en la segunda mitad de 2028, ¿cómo se imputa al tope? | Diseño de la preventa · 5-abr-2027 |
| C-19 | Suma: extensiones **sucesivas** de 30 días (D72), no una sola | K3 · 23-ago-2027 |
| **C-20** (nueva) | Reembolso completo de una factura C de 2027 pedido en el segundo semestre de 2028 (P-94): NC C en el punto de venta manual, ¿plazo o límite para emitirla? ¿Efecto sobre el tope del año en que se emite? | **Diseño de la preventa · 5-abr-2027** |

### Abogado

| # | Cambio | Bloquea |
|---|---|---|
| A-18 | Suma: el texto de P-94 para la factura y las condiciones; si el derecho al reembolso desde la fecha límite **debe avisarse** activamente o alcanza con informarlo en la factura y en la app (pregunta 1); las extensiones sucesivas sin cargo de los no piloto | Diseño de la preventa · 5-abr-2027 |
| A-11 | Suma: `pilot:extend-benefit` no puede pasar la fecha límite (D77); cómo se redacta en el acuerdo de piloto | Preventa · 17-may-2027 |

### Alta fiscal

| # | Paso | Para qué | Fecha límite |
|---|---|---|---|
| **AF-08a** | Pedido de "Pagos automáticos" de Mercado Pago a nombre del vendedor, **con los datos que define AF-00** (H5-20) | Motor | **21-dic-2026** (antes 7-dic-2026) |
| AF-08b | Link de pago de Mercado Pago (S13) | Preventa | 17-may-2027 (sin cambio) |

---

## 14. Riesgos y supuestos

### Velocidad y carga

- **Célula**: 20 puntos por semana nominales. **Corrección (H5-15)**: R0a mide el **techo**, porque no hay pilotos ni preventa. La velocidad que se usa para planificar sale de **R1a** y se vuelve a medir en R2a, cuando ya hay soporte a pilotos y preventa.
- **Carril**: 5,6 planificados. Regla de una sola medición si algún bloque pasa del 90 % al etiquetar (sección 5).
- **Gabriel** (P-95):

  | Tramo | Horas por semana | Qué entra |
  |---|---|---|
  | Hasta D-PV (13-jun-2027) | 8 | Trámites, consultas, estimación de R0a, `fiscal-turnover:record` |
  | **Ola 1 (14-jun → 31-oct-2027)** | **12–15** | Preventa (unas 2 horas por venta), más lo anterior |
  | 1-nov-2027 → 13-feb-2028 | 8 | Cobros de pagos pendientes, `fiscal-turnover:record`, etiquetado de P1 y P2 |
  | **Ola 2 (14-feb → 31-mar-2028)** | **12–15** | Preventa, más el uso de la consola de R4a y R4o |
  | Desde 1-abr-2028 | 8 | D-LA, `presale:import --pending` (una corrida), muestra semanal de la sombra en S70–S77 (unas 2 horas, compartible con el contador) |

  Si las horas medidas pasan de 15 **dos semanas seguidas** durante una ola, se prende `presaleWeeklyQuoteCap` en 3 presupuestos por semana hasta que bajen.

### Calendario contra el año lectivo argentino

Igual que la iteración 5. Cambian dos filas:

| Tramo | Fechas | Lectura |
|---|---|---|
| Sombra | 1-may → 25-jun-2028 | Fuera de la vista de los clientes; se puede estirar al 2-jul sin mover D-AC |
| Fecha límite de pilotos | 2-oct-2028 | Con D-FB el 2-ago, nunca se alcanza si D-AC llega a tiempo. Solo se activa con un atraso de D-AC de unos 2 meses (D-AC > 2-sep-2028) |

### Riesgos nuevos o que cambian

| Riesgo | Impacto | Mitigación |
|---|---|---|
| O3a usa el 97 % de K5 y no tiene holgura antes de D-LA | D-LA se corre | Control en S63; la célula toma hasta 20 puntos en S67; F82.1 primero para no frenar R4o |
| D-AC se atrasa más de 2 meses (después del 2-sep-2028) | Pilotos que piden el reembolso completo desde el 2-oct; extensiones sucesivas a los no piloto | P-94 lo hace explícito; O3a y O4 muestran los días regalados y las ventas con derecho a reembolso; C-20 resuelve la NC antes de abrir la preventa |
| El job de extensión falla un día | Una cobertura vencida con el checkout cerrado | Corre 7 días antes del fin, es idempotente y tiene resguardo en la renovación y en el resolver, con alerta (PV-11) |
| El intercambio de K4 (sombra por `educationVerification`) no suma lo mismo | K4 pasa de su capacidad | Refuerzo de K4 con una persona de la célula, decidido antes de S36 con la regla de una medición |
| La célula no está nombrada al 18-dic-2026 | S1 se corre | P0.8 lo deja como condición dura; las olas y la fecha límite se recalculan solas (D73) |
| Cargar mal la fecha límite al abrir una ola | Una fecha impresa que no se puede corregir | `presale:wave-open` muestra de qué D-FB prevista sale, con motivo y TOTP; la revisa el contador en la primera factura (C-15) |

### Supuestos

- Los de la iteración 5, con K5 S56–S67 y sombra S70–S77.
- O3a ≈ 65 puntos hasta etiquetar; P1 y P2 ≈ 60 después del corte.
- Fecha límite de la ola 1 = D-FB prevista + 2 meses = 2-oct-2028, si S1 no se corre.

---

## 15. Preguntas para Gabriel

Solo lo que P-94 a P-97 y las recomendaciones aplicadas dejan abierto. Queda **una** decisión que es tuya; el resto de los puntos de la revisión son mecánica y se resolvieron arriba.

1. **Cuando llega la fecha límite de un piloto con preventa y su año todavía no empezó, ¿le avisamos que puede pedir el reembolso completo?** (P-94 dice "a pedido", pero no dice si se avisa. Solo pasa si D-AC se atrasa más de unos 2 meses.)
   - a) **Un email el día de la fecha límite (`billing.prepaid_refund_available`) y un aviso en "Configuración → Plan" mientras el derecho exista.** **(Recomendado: el derecho ya está impreso en la factura, así que avisarlo no crea una obligación nueva y evita un reclamo por falta de información. A-18 confirma si además es obligatorio. El costo de caja es el mismo que en (b) para quien recuerde la factura.)**
   - b) Solo el aviso en "Configuración → Plan", sin email. Menos reembolsos probables, pero el piloto que no entra a esa pantalla no se entera.
   - c) Ningún aviso: el piloto lo pide si lo recuerda por la factura. Es lo mínimo que exige P-94, con el mayor riesgo de reclamo.
