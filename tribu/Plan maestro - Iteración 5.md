---
proyecto: tribu
tipo: plan
estado: iteración 5 (27-nov-2026)
---

# Plan maestro — Iteración 5

Índice: [[Indice]] · Iteración anterior: [[Plan maestro - Iteración 4]] · Revisión que resuelve: [[Plan maestro - Revisión crítica iteración 4]] · Plan por fases: [[Plan de implementación - Tribu MVP]] · Specs que manda: [[Spec - Planes, límites y cobro]], [[Spec - Grilla de planes, promociones y beneficios]], [[Spec - Consola de administración]], [[Spec - Notificaciones]]

Quinta vuelta del ciclo de P-64. Toma la iteración 4, resuelve los 24 hallazgos de su revisión crítica (H4-01 a H4-24) y aplica como ley las decisiones **P-87 a P-93**. Hace cinco cosas:

1. **Pone límites fiscales y de fecha a la preventa.**
   - Tope por monto, además del tope por cantidad (P-90).
   - Fecha límite cierta para la cobertura de los pilotos (P-91).
   - Extensión sin cargo si el cobro automático se atrasa.
   - Dos olas con fecha de cierre (P-92).
   - Aviso de precio al importar al motor.
2. **Cumple P-68 al pie de la letra** (P-93). La consola web completa llega antes del lanzamiento abierto: O3b pasa a la célula como release **R4o**, y D-LA se corre 4 semanas.
3. **Corrige la capacidad.** Hay que etiquetar en puntos los criterios del carril, O3a se recalcula, la recalibración se compara contra lo planificado, hay controles en medio de K4 y se miden las horas de Gabriel.
4. **Cierra lo que falta para empezar R0a** (sección 3): una sola fecha, una lista cerrada de cambios, la célula nombrada, staging y los spikes con un responsable.
5. **Lista los cambios a las specs** de esta iteración, que todavía no se aplicaron (salvo lo de R0a, ver sección 3).

**Cómo leerlo.** Esta iteración tiene la misma forma que la 4: cada release tiene una salida técnica y una salida de valor, el tamaño se mide en puntos y las fechas son absolutas, con **S1 = lunes 4-ene-2027**. Solo se reescriben las secciones que cambian; lo que dice "igual que la iteración 4" sigue vigente tal cual.

---

## 0. Qué cambió respecto de la iteración 4

### Decisiones nuevas incorporadas (P-87 a P-93)

| Decisión | Qué cambia en el plan | Dónde |
|---|---|---|
| **P-87** El año prepago de un piloto empieza cuando termina su acceso gratis | La cobertura del piloto arranca en D-FB. La suscripción importada se crea **ese día**, con un job, y no en D-AC (H4-06) | Sección 5, D63 |
| **P-88** Las instituciones no piloto tienen 20 % de descuento solo el primer año y no ocupan lugar del tope de 50 | Cupón de preventa `ONCE` al 20 %. El aviso de precio sale al importar (D64) para que la renovación no quede con el precio de 2027 | Sección 5 |
| **P-89** El código fundador de quien nunca compró vence 30 días después de su acceso gratis y libera su lugar | `checkout:open-ars` fija `couponCode.validUntil = D-FB + 30 días` en un paso explícito (H4-22). El lugar se libera cuando ese cupón vence | Sección 5 |
| **P-90** La preventa tiene un tope **por monto**, configurable desde la consola | `presale:quote` valida que lo facturado en 12 meses más el presupuesto no pase el tope fiscal. Si lo pasa, responde 409 `PRESALE_FISCAL_CAP_REACHED` (D62) | Sección 5 |
| **P-91** Si la apertura se atrasa, el año prepago no empieza hasta que abra. La factura lleva una **fecha límite cierta** y, pasada esa fecha, el cliente puede pedir el reembolso completo | Pilotos: `coverageStartDeadline` en la venta y en la factura. No pilotos: extensión sin cargo hasta D-AC + 30 días (D63) | Sección 5 |
| **P-92** La preventa va en **dos olas** con fecha de cierre | Tabla `presaleWave`. Ola 1: 14-jun → 31-oct-2027. Ola 2: 14-feb → 31-mar-2028, con la lista de R4a (D65) | Sección 5 |
| **P-93** Se mantiene P-68: toda la consola web antes del lanzamiento abierto | Nace **R4o** (O3b en la célula, S64–S67). Con eso, **D-LA = S68 (17-abr-2028)** y D-AC = S79 (3-jul-2028) | Sección 4 |

### Cambios de estructura

1. **R4o, "Consola de operación completa"**: la célula construye O3b en 3 + 1 semanas entre R4a y R4b. El carril se queda con O3a, que se recalcula a unos 55 puntos y ocupa S56–S65.
2. **Todo lo que viene después de R4a se corre 4 semanas**:
   - D-LA pasa de S64 a S68 y D-AC de S75 a S79.
   - D-FB queda en el 2-ago-2028, **después** del receso invernal. Antes caía justo antes, así que la advertencia de la iteración 4 desaparece.
3. **La preventa tiene seis piezas nuevas**:
   - el tope fiscal por monto (D62);
   - una cobertura con fecha límite o con extensión (D63);
   - el aviso de precio al importar (D64);
   - las olas (D65);
   - un grant con la versión de la grilla (D66);
   - las NC sobre facturas importadas solo a mano (D67).

   Hay criterios nuevos (PV-15 a PV-24) y algunos que se reescriben (PV-03, PV-11, PV-12).
4. **La importación de las ventas no piloto deja de ser una tanda.** `presale:import` corre por venta, es idempotente y puede correr desde R4c sin fecha de corte (H4-02).
5. **La sombra endurecida** (D68):
   - export cifrado;
   - datos personales seudonimizados;
   - credenciales de staff propias de cada entorno;
   - banda de color con el nombre del entorno;
   - el comando `shadow:seed-subscriptions`;
   - una muestra manual con formulario y registro como condición central (H4-12, H4-13).
6. **Las cuentas internas son solo de terceros** con un acuerdo escrito, y C-14 se adelanta a S20 (H4-15).
7. **El alta fiscal se reordena**: aparece AF-00 (la situación fiscal actual de Gabriel) y AF-04 se parte en dos (H4-16).
8. **La tanda de la preventa se parte en dos fechas** (H4-04). C-01, C-15, C-16, A-02, A-03 y A-18 se adelantan al **5-abr-2027 (S14)**. Lo de precios y textos queda en S20.
9. **La lista de precios se congela entre D-LA y D-AC.** El último ajuste manual se hace en R4a (H4-24, D71).
10. **Recalibraciones**: se comparan contra lo planificado. El carril se mide en S27, S42 y S48, y las horas de Gabriel se miden en R1a (H4-08, H4-09).

### Hitos y fechas clave (resumen)

| Hito | Qué es | Fecha prevista |
|---|---|---|
| **D-PV** | Apertura de la preventa: primer presupuesto enviado | **S24 · 14-jun-2027** |
| **D-PI** (nuevo nombre) | Primer ingreso de la preventa: primera venta `PAID` | Entre S24 y S28 (14-jun a 18-jul-2027) |
| Cierre ola 1 | Último día para presupuestar en la ola 1 | 31-oct-2027 |
| Ola 2 | Segunda ventana de preventa, con los precios de R4a | 14-feb → 31-mar-2028 |
| **D-LA** | Lanzamiento abierto (primer día de R4b); corte de inscripción de pilotos | **S68 · 17-abr-2028** |
| **D-AC** | Inicio de R5: apertura del checkout ARS (`checkoutOpenedAt`) | **S79 · 3-jul-2028** |
| **D-PC** | Primer cobro del motor a un cliente externo (excluye `PREPAID_IMPORT`) | S79 · 3-jul-2028 |
| **D-PA** | Primer peso acreditado de un cobro del motor | **21-jul-2028** (D-PC + 18 días) |
| **D-FB** | Fin del beneficio gratis de los pilotos | `max(D-AC + 30 días, aviso + 60 días)` = **2-ago-2028** |
| Fecha límite de cobertura de pilotos | Si D-FB la pasa, la cobertura empieza igual ese día, o el piloto puede pedir el reembolso completo | **2-oct-2028** (D-FB prevista + 2 meses) |

Con una segunda célula: **D-LA = S64 (20-mar-2028)**, **D-AC = S70 (1-may-2028)** y D-FB = 2-jun-2028 (sección 4).

---

## 1. Principios de ordenamiento

Se mantienen los catorce de la iteración 4, con un cambio:

10. **(Precisado.)** El límite de 100 puntos por release se controla en **dos momentos**:
    - **Al planificar**: con el factor estimado de **1,3 puntos por criterio** (antes era de 1,2 a 1,5). Con ese factor, ningún release pasa de 100 (sección 4).
    - **Al etiquetar**: cuando se aplica P0.6 al release, sus criterios se etiquetan S/M/L. Si la suma pasa de 100, el corte se decide **en ese momento**, por valor visible, y se anota en el Índice. No se empieza un release que pase de 100 puntos etiquetados.

    El margen ya no se describe como "para errores e imprevistos". Una parte es **operación fija**: soporte a pilotos, guardias y preventa. Por eso la velocidad que se mide ya la descuenta (sección 14).

---

## 2. Prerrequisitos ("P0")

Cambios respecto de la iteración 4. Las filas que no aparecen siguen igual.

| # | Prerrequisito | Responsable | Fecha límite | Plan B si no llega |
|---|---|---|---|---|
| P0.2 | Paquete legal mínimo `es-419` y `en` (A-05) | Gabriel + abogado | S6 · 14-feb-2027 | Plantillas estándar + acuerdo de piloto firmado (A-19). La revisión del abogado es obligatoria **antes de D-PV (S24)** (H4-23) |
| P0.4 | Consultas al contador | Gabriel + contador | **Tanda de diseño de la preventa: 5-abr-2027 (S14)** (C-01, C-15, C-16). Tanda de precios y textos: 17-may-2027 (S20) (C-06, C-07, C-08, C-12, C-13, C-17). C-14: 17-may-2027 | P0.8 |
| P0.5 | Consultas al abogado | Gabriel + abogado | **Tanda de diseño: 5-abr-2027 (S14)** (A-02, A-03, A-18). Tanda de textos: 17-may-2027 (S20) (A-01, A-04, A-11) | Si la tanda de diseño no llega el 5-abr, K2 construye la versión **más restrictiva** y la relaja después: reembolso completo a pedido mientras no empiece la cobertura, y baja con reembolso proporcional. Así no hay retrabajo que quite derechos al cliente |
| **P0.6** | Specs al día antes de construir | Gabriel (con agente de specs) | **R0a: 1-ene-2027**, con la lista cerrada de la sección 3 (H4-18). **Criterios del carril (F8.8–F8.21, F82) etiquetados en puntos: 12-feb-2027.** R0b: 12-feb-2027. R1a y K2 de pilotos: 19-mar-2027. **K2 de preventa: 9-abr-2027**, después de la tanda de diseño | Ninguno: se corre el release, no la regla |
| P0.7 | Alta fiscal (checklist AF) | Gabriel + contador | AF-00: 18-dic-2026. Lo de la preventa: 17-may-2027. Lo del motor: 24-ene-2028 | D-PV se corre hasta 4 semanas |
| **P0.8** | Contratar contador y abogado, **nombrar la célula** y la persona del carril, y fijar las horas de Gabriel | Gabriel | **18-dic-2026** | Contador y abogado: igual que la iteración 4. **Célula: si al 18-dic-2026 no está nombrada y disponible desde el 4-ene-2027, S1 se corre** y todo el calendario con ella (es el supuesto central) |

---

## 3. Definition of Ready de R0a (cierre)

R0a (unión por código en staging, S1–S6) empieza el **lunes 4-ene-2027** si el **1-ene-2027** se cumple todo esto:

| # | Condición | Responsable | Fecha | Estado al 27-nov-2026 |
|---|---|---|---|---|
| R0a-1 | **Contratos de la Fase 8 con D61.** Detalle abajo | Agente de specs | 1-ene-2027 | ✅ Aplicado el 27-nov-2026: contratos y reglas en "Contratos" de la Fase 8, más criterios F8-136 a F8-140 (sección F8.22) |
| R0a-2 | **Registro de `ErrorCode`** con los códigos nuevos de las iteraciones 4 y 5 (sección 12), porque C2 los genera en R0a | Agente de specs | 1-ene-2027 | ✅ Aplicado el 27-nov-2026 |
| R0a-3 | **C18 en Arquitectura**: entornos `local`, `staging`, `shadow` y `production`, con adapters elegidos por variable de entorno. R0a usa `local` y `staging` | Agente de specs | 1-ene-2027 | ✅ Aplicado el 27-nov-2026: sección "Entornos y adapters por variable de entorno"; de paso se corrigió el catálogo de puertos, que todavía nombraba a Stripe (P-30) |
| R0a-4 | **Criterios de R0a etiquetados S/M/L**, con su suma | Líder técnico de la célula + Gabriel | 1-ene-2027 | ☐ Requiere a la célula: es su primera tarea en el onboarding (S-2) |
| R0a-5 | **Célula nombrada** (2 o 3 personas) y disponible desde el 4-ene-2027 | Gabriel | 18-dic-2026 | ☐ |
| R0a-6 | **Repo y staging**. C1 (monorepo y CI), C16 en su versión de staging (backups, migraciones) y C18 en su variante `staging` **son parte de los puntos de R0a**, no un requisito previo. Lo único previo es una cuenta en el proveedor del VPS y un dominio provisional | Gabriel | 1-ene-2027 | ☐ |
| R0a-7 | **Spikes con responsable**. S5 (Better Auth doble instancia) se cierra el **8-ene-2027**. S8 (reloj que gobierne Postgres y pg-boss) se cierra el **15-ene-2027**. Los dos los hace el líder técnico de la célula | Líder técnico | 8 y 15-ene-2027 | ☐ (dentro de R0a) |

**Lista cerrada de cambios de spec que tocan R0a** (H4-18). No hay ninguno más. Si aparece otro, se trata como un cambio de alcance de R0a.

1. **[[Spec - Planes, límites y cobro]], contratos** (D61):
   - `PlanCode = z.string().regex(/^[A-Z][A-Z0-9_]{1,29}$/)`.
   - `CheckoutRequest.planCode: PlanCode`.
   - `CheckoutRequest.seats: min(1).max(MAX_SELF_SERVE_SEATS)`, con 1.000 por configuración.
   - `PlanCatalogDto.plans[].code: PlanCode`.
   - `UpgradeRequiredError.requiredPlan: PlanCode.nullable()`.
2. **[[Plan de implementación - Tribu MVP]], registro de `ErrorCode`**: los códigos de la sección 12.
3. **[[Arquitectura - Monolito modular hexagonal]]**: la sección de entornos (C18).

Ninguna tabla de R0a cambia en esta iteración. Las tablas que nacen en R0b, R1a y K2 tienen sus propias fechas en P0.6.

---

## 4. Releases por valor

### Hitos con nombre

Las definiciones son iguales a las de la iteración 4, con estos cambios:

| Hito | Cambio |
|---|---|
| **D-PV** | Se registra con la primera `prepaidSale` en `QUOTED` cuyo presupuesto se **envió** (`quoteSentAt`). Corrige H4-23: un presupuesto armado y no enviado no abre la preventa |
| **D-PI** (nuevo) | Primer ingreso de Tribu: primera `prepaidSale` en `PAID` |
| **D-PC** | Primer `paymentAttempt` `APPROVED`, o `manualPayment`, de una organización `CUSTOMER` **sobre una factura con `origin = ENGINE`**. Las facturas `PREPAID_IMPORT` no cuentan para D-PC, para el MRR ni para "suscripciones pagas" (H4-11, D69) |
| **D-LA** | S68 · 17-abr-2028. Depende de R4a, **R4o** y O3a |
| **D-AC** | S79 · 3-jul-2028 |
| **D-FB** | Igual definición. Con el aviso fundador en S70 (1-may-2028), da 2-ago-2028 |

### Resumen de la secuencia

Los tamaños usan el factor de 1,3 puntos por criterio hasta que se etiqueten (principio 10). Semanas = trabajo + 1 de margen.

| Release | Nombre | Criterios / puntos | Semanas | Fechas | Carril al lado |
|---|---|---|---|---|---|
| P0 | Prerrequisitos | — | S-4 a S6 | 7-dic-2026 → 14-feb-2027 | B0 |
| R0a | Unión por código en staging | ~65 / ~85 (+ repo y staging) | 5 + 1 | S1–S6 · 4-ene → 14-feb-2027 | B0 |
| R0b | Hito interno: primera cuenta real en producción | ~64 / ~83 | 4 + 1 | S7–S11 · 15-feb → 21-mar-2027 | K1 |
| R1a | Primera clase interactiva | ~75 / ~98 | 5 + 1 | S12–S17 · 22-mar → 2-may-2027 | K2 (pilotos) |
| R1b | Clase con identidad propia | ~72 / ~94 | 5 + 1 | S18–S23 · 3-may → 13-jun-2027 | K2 (preventa) |
| R2a | Quiz y resultados | ~72 / ~94 | 5 + 1 | S24–S29 · 14-jun → 25-jul-2027 | **D-PV (S24)**, K3 |
| R2b | Exportar, avisos y mis datos | ~76 / ~99 | 5 + 1 | S30–S35 · 26-jul → 5-sep-2027 | K3 |
| R3a | Primera evaluación a ritmo propio | ~75 / ~98 | 5 + 1 | S36–S41 · 6-sep → 17-oct-2027 | K4 |
| R3b | Evaluaciones completas | ~60 / ~78 | 4 + 1 | S42–S47 · 18-oct → 28-nov-2027 (1 semana de holgura) | K4 |
| P1 | Nube, abiertas y herramientas | ~50 / ~65 | 3 + 1 | S48–S51 · 29-nov → 26-dic-2027 | K4 |
| — | Receso del equipo | — | 2 | S52–S53 · 27-dic-2027 → 9-ene-2028 | — |
| P2 | Escalas, ranking y Q&A | ~50 / ~65 | 3 + 1 | S54–S57 · 10-ene → 6-feb-2028 | K4 (termina S55), K5 |
| R4a | Biblioteca y plantillas | ~66 / ~86 | 5 + 1 | S58–S63 · 7-feb → 19-mar-2028 | K5 (O3a) |
| **R4o** | **Consola de operación completa** (nuevo) | ~45 / ~60 | 3 + 1 | **S64–S67 · 20-mar → 16-abr-2028** | K5 termina en S65 |
| R4b | Lanzamiento abierto (**D-LA**) | ~70 / ~91 | 5 + 1 | **S68–S73 · 17-abr → 28-may-2028** | K6 |
| R4c | Checkout en pesos | ~55 / ~72 | 4 + 1 | **S74–S78 · 29-may → 2-jul-2028** | K6 |
| R5 | Cobro en pesos: apertura y operación | — | — | Desde **S79 · 3-jul-2028** | K6 → B3 |
| R5b | Cobro en dólares | ~20 / ~40 | Carril 7 + 1 | Carril S79–S86; apertura ≥ S87 · 28-ago-2028, si S4 confirma | — |
| R6 | Equipos y planes divididos | ~70 / ~91 | 5 + 1 | S79–S84 · 3-jul → 13-ago-2028 | — |
| R7 | IA (MCP) | ~28 / ~40 | **2 + 1** (H4-23) | S85–S87 · 14-ago → 3-sep-2028 | — |

**Camino crítico.** Hasta D-LA manda la célula: R4a, después R4o y después R4b. O3a (carril) termina en S65, con 2 semanas de holgura antes de D-LA. Hasta D-AC también manda la célula (R4c termina en S78). El carril tiene holgura: la sombra termina en S76 y puede estirarse hasta S78.

**Por qué R4o va en la célula y no en el carril.**
- Con 5,6 puntos por semana, O3b (unos 60 puntos) le llevaría al carril 11 semanas: S66–S76. Es decir, después de D-LA, y P-93 no lo permite.
- En la célula son 3 + 1 semanas.
- El costo es correr D-LA 4 semanas: del 20-mar al 17-abr-2028. Sigue cayendo en el primer mes del primer cuatrimestre, así que el chequeo de calendario se sigue cumpliendo (sección 14).

**Variante con segunda célula** (corrige H4-21). Se usa para **adelantar el cobro, no el lanzamiento**. D-LA queda en marzo, que es el buen momento según el chequeo de calendario, y la célula B es la dueña explícita de **toda la consola web** (O3a y O3b):

| Célula B (2 personas desde S36) | Célula principal | Carril |
|---|---|---|
| P1 S36–S39, P2 S40–S43, O3a + O3b S44–S57 | R3a S36–S41, R3b S42–S47, R4a S48–S55 (con el receso adentro), R4c S56–S60, adelanta R6 en S61–S63, R4b S64–S69 (**D-LA = 20-mar-2028**) | B2 S36–S55, sombra S56–S63, cobros internos desde S56 (AF-05 al 24-ene-2028) |

El resultado es **D-AC = S70 (1-may-2028)**, con el aviso fundador en S66 (3-abr) y D-FB el 2-jun-2028. La condición es que las recalibraciones del carril en S27, S42 y S48 confirmen que B2 termina en S55. Si no se confirma, la célula B solo adelanta producto, y D-LA sigue en marzo.

### Cortes respecto de la iteración 4

| Qué se mueve | De | A | Por qué |
|---|---|---|---|
| O3b (planes, grilla, simulador, promociones, restricciones, métricas, "Regalar plan") | Carril K6 (después de D-LA) | **Célula, R4o** (antes de D-LA) | P-93 |
| R3b | 5 + 1 semanas | 4 + 1 y 1 semana de holgura | Con el factor de 1,3 son unos 78 puntos. La semana que sobra amortigua R3a, que es el release con más incertidumbre (S6, A-08) |

### Carril de operación (consola)

| Paso | Cuándo | Qué entrega |
|---|---|---|
| O0 — CLI auditada | K1 y crece | Igual que la iteración 4, más los comandos nuevos: `presale:set-fiscal-cap`, `fiscal-turnover:record`, `presale:wave-open`, `presale:wave-close`, `presale:activate-coverage` (job), `shadow:seed-subscriptions` y `shadow:record-sample` (sección 12) |
| **O3a** — Consola web para el lanzamiento | **K5 (S56–S65)**, ~55 puntos; criterio de entrada de R4b | Igual que la iteración 4, más la **carga del tope fiscal** (P-90) y de las olas en pantalla |
| **O3b** — Consola web completa | **R4o (célula, S64–S67)**; criterio de entrada de R4b | Planes, grilla, simulador, promociones y restricciones, métricas de uso y "Regalar plan por N días" |
| O4 — Suscripciones y facturación | Staging en K4; producción en K6, antes de D-AC | Igual que la iteración 4. MRR y métricas **excluyen `PREPAID_IMPORT`** (D69) |

### Cambios a releases puntuales

- **R1a.** La recalibración del cierre de R1a mide **las horas de Gabriel** además de la velocidad (H4-09). Si pasan de 8 por semana, la preventa abre con un tope de presupuestos por semana (`presaleWeeklyQuoteCap`, apagado por defecto).
- **R2a.** D-PV se mantiene en S24. Es el **inicio de la ola 1**, que cierra el **31-oct-2027**. La venta no piloto apunta a **instituciones privadas y empresas** (H4-17). Para las públicas, la vía es una orden de compra con Net-30 desde D-AC.
- **R4a.** Se publica la **lista revisada** el lunes 7-feb-2028 (S58). Es el último ajuste manual antes de D-AC (D71) y el precio de la ola 2, que va del 14-feb al 31-mar-2028.
- **R4o (nuevo).** Lo que entrega a una persona real: Gabriel prende y apaga la venta de planes, edita la grilla con tildes y la ve en el simulador, crea promociones y regala planes **desde la web**, sin CLI.
  - **Salida técnica**: F82.2, F82.3 y F82.5 y lo de promociones al 100 %, con la vista previa Hoy/Nuevo/Diferencia en cada cambio; con eso P-93 se cumple.
  - **Salida de valor**: Gabriel opera un mes sin abrir la CLI para planes y promociones.
  - **Criterio de entrada**: R4a.
- **R4b.** El criterio de entrada suma **R4o**. La lista está congelada desde D-LA (D71). El aviso fundador sale en **S70 (1-may-2028)**.
- **R4c.** S74–S78. La importación de las ventas no piloto corre **por venta** desde S74, no en una tanda (D63).
- **R5.** El criterio de entrada no cambia. Salida técnica a D-AC + 30 días (2-ago-2028), igual que antes, más **0 facturas del motor por períodos ya cubiertos por la preventa**. Las salidas de valor se miden a D-AC + 30 días y a D-FB + 30 días (1-sep-2028).
- **R6.** Al dividir Completo, una preventa vigente **conserva las features de su `gridVersionId`** hasta el fin de su cobertura (D66). La renovación va al plan sucesor según D-020.

---

## 5. Carril paralelo de cobro

### Bloques del carril, con capacidad

Capacidad planificada: **5,6 puntos por semana**. Los tamaños de los bloques se recalculan cuando los criterios del carril se etiqueten (P0.6, 12-feb-2027). Si un bloque pasa de su capacidad, se aplica el corte de respaldo de la tabla.

| Bloque | Semanas | Fechas | Capacidad | Puntos | Qué cambia respecto de la iteración 4 | Corte de respaldo |
|---|---|---|---|---|---|---|
| B0 | S-4 a S11 | 7-dic-2026 → 21-mar-2027 | — | — | Suma AF-00 y parte AF-04 | — |
| K1 | S7–S11 | 15-feb → 21-mar-2027 | 28 | ~28 | Igual | El informe mensual del IPC pasa a K2 |
| K2 | S12–S19 | 22-mar → 16-may-2027 | 44,8 | **~44** | Suma el tope fiscal (D62), las olas (D65), `gridVersionId` en el grant (D66), `coverageStartDeadline` (D63) y `price:publish` con el método de dominio de transición (D70). Los comandos de preventa se construyen **desde S15**, con la mini-spec definitiva del 9-abr | `presale:report` por mes pasa a K3 (el control semanal usa `presale:list`) |
| K3 | S20–S35 | 17-may → 5-sep-2027 | 89,6 | **~90** | Suma el aviso de precio al importar (D64), la exclusión de `PREPAID_IMPORT` (D69), la regla de NC manual (D67) y el job `presale:activate-coverage` | La vista de impacto de precios de F8.21 pasa a K4 |
| K4 | S36–S55 (18 semanas de trabajo) | 6-sep-2027 → 23-ene-2028 | 100,8 | ~100 | Igual. Suma los controles intermedios de S42 y S48 | `educationVerification` manual pasa a K6 |
| **K5 — O3a** | **S56–S65** | 24-ene → 2-abr-2028 | 56 | **~55** (recalculado, H4-07) | O3a solo. O3b pasa a R4o | La pantalla de lista de espera pasa a R4o |
| **K6 — Sombra, cobros internos y salida** | **S66–S78** | 3-abr → 2-jul-2028 | 72,8 | ~40 + operación | Ya no tiene O3b. Suma la seudonimización, `shadow:seed-subscriptions` y la importación por venta | — (la holgura es para operación) |
| B3 | D-AC | 3-jul-2028 | — | — | `checkout:open-ars` | — |
| R5b | S79–S86 | 3-jul → 27-ago-2028 | — | ~40 | Igual | — |

**Recalibración del carril** (corrige H4-08):
- **Cuándo**: en S27, S42 y S48.
- **Contra qué**: lo **planificado**, 5,6 puntos por semana (antes se comparaba contra el 85 % de la nominal).
- **Regla**: si dos mediciones seguidas dan menos del 90 % de lo planificado (5,0 puntos por semana), primero se aplican los cortes de respaldo. Si no alcanza, se refuerza el carril con una persona de la célula durante K4, o se corre D-AC.
- **Lo que nunca se recorta**: la sombra, los cobros internos y la importación de la preventa.

---

### Preventa: cambios a la rebanada mínima

Todo lo de la iteración 4 sigue vigente, salvo lo que se reescribe acá.

#### Para quién, a qué precio y con qué cobertura

| Cliente | Precio | Cobertura | Límites |
|---|---|---|---|
| **Organización piloto** (inscripta antes de D-LA; tope 50) | 50 % del precio anual vigente de su línea, sobre todas sus licencias (P-84) | **Empieza en D-FB** (P-87) y dura 12 meses. La factura lleva la **fecha límite de inicio** (`coverageStartDeadline` = **2-oct-2028**). Si D-FB pasa esa fecha, la cobertura empieza igual en la fecha límite y el piloto puede pedir el **reembolso completo** mientras no haya empezado (P-91) | Opcional (P-84). Ocupa un lugar del tope de 50, que es de pilotos, no de ventas |
| **Institución privada o empresa no piloto** | Precio anual vigente menos **20 % solo el primer año** (cupón `ONCE`, P-88) | Desde el pago, o desde una fecha acordada que no pase de 60 días. **Si el fin cae antes de D-AC + 30 días, se extiende sin cargo hasta esa fecha** (D63, principio 12). Nunca se acorta | No ocupa lugar del tope de 50 (P-88). Tope operativo de 20 ventas por ola (configurable) |
| Todas | — | — | **Tope fiscal por monto** (P-90, D62) y **ventana de la ola** (P-92, D65) |

**Cómo se lee P-91 para los no piloto.** P-91 dice que "el año prepago no empieza hasta que abra el cobro". Para un no piloto, el servicio empieza al pagar: es lo que compró y lo usa desde ese día. El plan aplica el **efecto** de P-91, que nadie que pagó pierda días por un atraso de Tribu, extendiendo la cobertura sin cargo hasta D-AC + 30 días. La alternativa literal sería que la cobertura no corra hasta D-AC: es más cara para Tribu y más difícil de facturar (pregunta 1).

#### Tope fiscal por monto (P-90, D62)

- **`presaleFiscalCap`** es una configuración con historial:
  - monto en ARS;
  - fecha desde la que vale;
  - motivo;
  - quién la cargó.

  Se carga con `presale:set-fiscal-cap` (vista previa, motivo, TOTP) y, desde O3a, en la pantalla de preventa. Valor inicial: el **70 % del tope anual de la categoría** que defina el contador en C-01.
- **`fiscalTurnoverEntry`** registra lo facturado por el CUIT **fuera** de la preventa: otras actividades de Gabriel, según C-01. Lo carga `fiscal-turnover:record --month --amount --source`, una vez por mes. Lo facturado por la preventa y por el motor se suma solo, a partir de las facturas.
- **`presale:quote`** calcula lo facturado en los 12 meses móviles (por fecha de factura), suma los presupuestos `QUOTED` vigentes y el presupuesto nuevo, y compara contra `presaleFiscalCap`. Si se pasa, responde **409 `PRESALE_FISCAL_CAP_REACHED`**, con el monto disponible en el detalle. La vista previa siempre muestra el monto disponible.
- **Alerta**: con el 80 % del tope consumido, se manda un email a operación y aparece un chip en O3a y O4.

#### Olas (P-92, D65)

- **`presaleWave`** guarda:
  - el número;
  - `opensAt` y `closesAt`;
  - `priceRule`: siempre la versión `EFFECTIVE` del día del presupuesto;
  - el tope de ventas no piloto de la ola;
  - el estado.

  Se abre y se cierra con `presale:wave-open` y `presale:wave-close` (con vista previa, motivo y TOTP). El cierre es automático en `closesAt`.
- **Ola 1**: del 14-jun al 31-oct-2027. **Ola 2**: del 14-feb al 31-mar-2028, con la lista que se publica en R4a.
- `presale:quote` fuera de una ola abierta responde **409 `PRESALE_CLOSED`**. Una venta presupuestada dentro de la ola puede **pagarse** después del cierre, mientras el presupuesto esté vigente (7 días).
- La página `/preventa` muestra "Preventa cerrada; la próxima abre el {fecha}" fuera de las olas. El formulario "Quiero sumarme" sigue abierto como lista de interés.

#### Acceso durante la cobertura (H4-20, D66)

- El grant `PREPAID` guarda **`planCode = COMPLETE` y `gridVersionId`** del día de la venta.
- El resolver de entitlements le da a la organización la **unión** de dos conjuntos: las features de Completo en esa versión de la grilla y las de Completo en la versión vigente.
  - **Lo nuevo que se suma a Completo** durante la cobertura se incluye (P-70: lo nuevo se suma al salir).
  - **Lo que Completo pierde** en una división (R6) se conserva hasta el fin de la cobertura (P-16).

#### Cobertura de pilotos y fecha límite (P-87, P-91, D63)

1. `prepaidSale` suma `coverageStartDeadline` (fecha) y `coverageStartsAt null`. La factura manual lleva este texto: "Período de servicio: 12 meses desde el fin del acceso de piloto, a más tardar desde el {coverageStartDeadline}".
2. En D-AC, `checkout:open-ars` fija `coverageStartsAt = min(D-FB, coverageStartDeadline)` y agenda el job **`presale:activate-coverage`** para ese instante. **No importa todavía**.
3. El job corre en `coverageStartsAt` y hace dos cosas: ejecuta `presale:import` de esa venta, que crea la suscripción con `currentPeriodStart = coverageStartsAt`, y cierra el beneficio de piloto en el mismo instante. Así nunca existe una suscripción `ACTIVE` con el período en el futuro.
4. `pilot:extend-benefit` sobre un piloto con preventa corre también `coverageStartsAt` y reprograma el job, **sin pasar `coverageStartDeadline`**. Si la extensión la pasaría, el comando avisa en la vista previa: "la cobertura paga empieza el {deadline}; el beneficio gratis termina ese día".
5. **Reembolso completo a pedido** (P-91). `presale:refund --full` (sin proporcional) está permitido en dos casos, siempre que la cobertura no haya empezado:
   - llegó `coverageStartDeadline` y D-AC todavía no ocurrió;
   - D-AC ocurrió y el D-FB calculado queda después de `coverageStartDeadline`.

   El texto exacto de cuándo nace el derecho lo confirma A-18.

#### Importación por venta, aviso de precio y NC (H4-02, H4-03, H4-14)

- **`presale:import --sale`** corre por venta y es idempotente. Para los no piloto, Gabriel la corre desde **S74 (inicio de R4c)**, venta por venta, y también para las que se vendan después, en la ola 2. Para los pilotos la corre el job del punto anterior.
- **Aviso de precio al importar (D64).** En la misma transacción de la importación, si la versión `EFFECTIVE` es más nueva que la contratada, se crea el `priceChangeNotice` hacia esa suscripción y se encola `billing.price_change_notice`. La renovación usa la versión nueva **solo si** pasaron 30 días desde el aviso y 3 meses pagos (D-027, D58). Si el fin de la cobertura cae antes de importación + 30 días, D63 lo extiende sin cargo hasta importación + 30 días. **El cliente nunca paga un precio que no se le avisó, y Tribu nunca renueva con el precio de 2027 por olvido.**
- **NC sobre facturas importadas (D67).** El motor **se niega** a emitir una NC sobre una factura con `origin = PREPAID_IMPORT` y responde 422 `INVOICE_REQUIRES_MANUAL_CREDIT_NOTE`. Toda NC sobre esas facturas se emite **a mano en el punto de venta manual** y se registra con `presale:refund`, que funciona también después de importar: cierra o recorta la suscripción importada. El punto de venta manual **no se da de baja** mientras haya una cobertura de preventa viva (C-16).
- **Segunda venta de un piloto** (licencias extra, H4-22): referencia al `discount` fundador existente (`prepaidSale.discountId`) y **no vuelve a canjear el código**.
- **`checkout:open-ars`** suma un paso explícito: fija `couponCode.validUntil = D-FB + 30 días` en los códigos no canjeados (P-89). El job de vencimiento libera el lugar del tope cuando el código vence.

#### Criterios de aceptación de la preventa (cambios)

| # | Dado | Cuando | Entonces |
|---|---|---|---|
| PV-03 (reescrito) | Ya hay 20 ventas no piloto pagadas **en la ola abierta** | `presale:quote` de otra no piloto | 409 `PRESALE_LIMIT_REACHED` |
| PV-11 (reescrito) | Venta importada; reloj al fin de la cobertura − 1 día | Corre el job de renovación | 0 facturas generadas para el período cubierto; `billing.payment_method_required` enviado a 30, 7 y 1 día, **solo si el checkout ya está abierto** (antes de D-AC no se pide medio de pago: aplica la extensión de D63) |
| PV-12 (reescrito) | Piloto con venta pagada, D-FB = 2-ago-2028 y fecha límite 2-oct-2028 | `checkout:open-ars` | `coverageStartsAt` = 2-ago-2028; job agendado; **no existe suscripción** hasta esa fecha; el aviso "tu acceso termina" no se le envía |
| PV-15 | Venta no piloto con versión de S24; versión `EFFECTIVE` de R4a más nueva | `presale:import` | En la misma transacción, `priceChangeNotice` y `billing.price_change_notice` encolado; la renovación usa la versión de R4a solo si pasaron ≥ 30 días desde el aviso |
| PV-16 | Piloto con preventa; `pilot:extend-benefit` llevaría D-FB al 15-oct-2028, después de la fecha límite (2-oct) | El comando | La vista previa avisa; `coverageStartsAt` = 2-oct-2028; el beneficio termina ese día; antes del 2-oct, `presale:refund --full` está permitido |
| PV-17 | Factura `PREPAID_IMPORT` | El motor intenta emitir una NC | 422 `INVOICE_REQUIRES_MANUAL_CREDIT_NOTE`; `presale:refund` sobre la venta importada registra la NC manual y recorta la suscripción |
| PV-18 | Tope fiscal 30.000.000,00; facturado en 12 meses 27.000.000,00 (incluye 5.000.000,00 de `fiscalTurnoverEntry`) | `presale:quote` por 3.600.000,00 | 409 `PRESALE_FISCAL_CAP_REACHED`, disponible 3.000.000,00 |
| PV-19 | Venta no piloto pagada el 1-jul-2027 (fin de cobertura 1-jul-2028); D-AC = 3-jul-2028 | `checkout:open-ars` | Cobertura extendida sin cargo hasta 2-ago-2028; grant y suscripción importada con ese fin; aviso al cliente con la fecha nueva |
| PV-20 | Ola 1 cerrada el 31-oct-2027 | `presale:quote` el 2-nov-2027 | 409 `PRESALE_CLOSED`; un presupuesto del 29-oct se puede pagar hasta el 5-nov |
| PV-21 | 3 ventas importadas `PAID` y ninguna factura `ENGINE` | Consulta de D-PC y MRR en O4 | D-PC sin registrar; MRR = 0; las importadas aparecen como "preventa" |
| PV-22 | Preventa con grilla `v3`; R6 divide Completo y `v5` le quita una feature | Resolver de entitlements | La organización conserva la feature hasta el fin de su cobertura; una feature nueva agregada a Completo en `v4` también la tiene |
| PV-23 | Piloto con venta pagada y cupón canjeado | `presale:quote` de licencias extra | La venta nueva referencia el mismo `discount`; `couponCode.redemptions` no cambia |
| PV-24 | `price:publish` en K2 | Se publica una versión | La fila pasa por el método de dominio de transición `PROPOSED → EFFECTIVE`; el test de 88 combinaciones de B1 incluye ese camino y acepta las filas ya existentes |

---

### Entorno de sombra: endurecido (H4-12, H4-13, D68)

Todo lo de la iteración 4 sigue vigente, más:

- **Export cifrado.** `shadow:sync` cifra el export, además de firmarlo. La clave solo existe en el entorno `shadow`.
- **Seudonimización.** El export reemplaza el CUIT o DNI, la razón social y los emails por valores derivados, con un hash con sal propia del entorno y un formato válido. ARCA de homologación acepta CUIT de prueba. La conciliación de la sombra no necesita datos reales: compara montos, cantidades y fechas. La sombra se suma a A-06 como base aparte.
- **Credenciales por entorno.** El staff tiene un usuario y un 2FA **propios de cada entorno**. Las consolas y la CLI muestran una **banda de color fija** con el nombre del entorno (`SOMBRA` en violeta, `STAGING` en amarillo, sin banda en producción), y el prompt de la CLI lleva el entorno.
- **`shadow:seed-subscriptions`** (en el entorno `shadow`) crea una suscripción a Completo por piloto, con su cupón fundador y una mezcla configurable de mensuales y anuales. Es idempotente.
- **Muestra manual como condición central.** Cada semana, Gabriel o el contador recalculan 10 facturas y las registran con `shadow:record-sample --invoice --expected-total --notes`. La salida de la sombra exige 4 semanas seguidas sin diferencias en la muestra, **además** de los 30 días de invariantes.
- **Fechas.** La ventana va de S69 a S76 (24-abr → 18-jun-2028) y se puede estirar hasta S78 sin mover D-AC. La aparición del entorno se prepara en K6 desde S66.

### Cobros reales internos (H4-15)

- **Quiénes.** Entre 3 y 5 organizaciones **de terceros** (amigos o familiares) con un acuerdo escrito. **La organización de Tribu no se compra a sí misma.**
- **Cuándo responde el contador.** C-14 se responde al 17-may-2027 (S20), antes de que K3 construya `accountKind`.
- **Calendario.**
  - Altas: 10-abr-2028 (S67).
  - Renovaciones: 10-may-2028.
  - Liquidación de la renovación: alrededor del 28-may-2028.
  - Una segunda renovación el 10-jun-2028 queda como margen.

### Aviso fundador y fin del beneficio

Igual que la iteración 4, con las fechas nuevas:
- **Aviso fundador**: S70 · 1-may-2028, dos semanas después de D-LA.
- **D-FB** = `max(3-jul-2028 + 30 días, 1-may-2028 + 60 días)` = **2-ago-2028**.
- **P-82** (aviso 60 días antes del primer cobro) se cumple con margen: entre el aviso y D-FB hay 93 días.

### Apertura del checkout (`checkout:open-ars`)

Los pasos de la iteración 4 cambian así:
- **Paso 3**: fija D-FB, `coverageStartsAt` y el job de activación de cada piloto con preventa (D63). Aplica la extensión de D63 a las ventas no piloto que terminan antes de D-AC + 30 días. Fija `validUntil` de los códigos fundador no canjeados (P-89).
- **Paso nuevo**: verifica que no queden ventas no piloto `INVOICED` sin importar. Si quedan, las lista y se niega a abrir.

---

## 6. Spikes tempranos

Iguales que la iteración 4, con dos cambios:
- **S5** y **S8** tienen como responsable al líder técnico de la célula. Fechas: 8-ene-2027 y 15-ene-2027.
- **S15** (dos puntos de venta en el mismo CUIT) se adelanta a **S10 (8-mar-2027)**, para que la respuesta llegue antes de la mini-spec de K2 de preventa.

---

## 7. Migraciones por release

Cambios respecto de la iteración 4:

| Release | Tablas que nacen o cambian | Notas |
|---|---|---|
| K2 (despliega con R1b) | `prepaidSale` **+ `coverageStartDeadline`, `coverageStartsAt null`, `discountId null`, `waveId`, `quoteSentAt`**; **`presaleWave`**; **`presaleFiscalCap`** (con historial); **`fiscalTurnoverEntry`**; `organizationGrant += source, sourceRef, gridVersionId null` | `gridVersionId` solo se completa en grants `PREPAID` |
| K3 | Igual que la iteración 4 | La regla de NC manual vive en el dominio, no en una columna |
| R4o | Ninguna: usa las tablas de 8.1 y 8.2 que ya existen | — |
| `shadow` | Sin tablas exclusivas; `shadowSample` vive **solo** en la base del entorno `shadow` | Producción no la crea |

---

## 8. Lo que faltaba en el plan, ubicado

| Tema | Qué se suma | Dónde |
|---|---|---|
| **Límite fiscal** | Tope por monto aplicado por el sistema, con lo facturado fuera de Tribu | Sección 5 |
| **Atrasos de Tribu** | Ninguna cobertura paga se pierde: extensión (no pilotos) o fecha límite con reembolso (pilotos) | D63 |
| **Caja entre la preventa y el motor** | Ola 2 en feb–mar-2028 | D65 |
| **Público de la preventa** | Instituciones privadas y empresas; las públicas, por orden de compra desde D-AC | R2a |
| **Datos personales fuera de producción** | Sombra seudonimizada y cifrada | D68 |
| **Carga de Gabriel** | Horas medidas en R1a; tope semanal de presupuestos si hace falta | R1a, sección 14 |

---

## 9. Mapa de dependencias

```mermaid
flowchart TB
  P0[P0 + P0.6 specs + P0.7 alta fiscal + P0.8 célula y contrataciones]
  P0 --> R0a[R0a Unión por código S1-S6]
  R0a --> R0b[R0b hito interno S7-S11]
  P0 --> R0b
  R0b --> R1a[R1a Primera clase S12-S17] --> R1b[R1b Identidad S18-S23]
  R1b --> R2a[R2a Quiz y resultados S24-S29] --> R2b[R2b S30-S35]
  R2b --> R3a[R3a S36-S41] --> R3b[R3b S42-S47]
  R3b --> P1[P1 S48-S51] --> P2[P2 S54-S57]
  P2 --> R4a[R4a Biblioteca S58-S63] --> R4o[R4o Consola completa S64-S67]
  R4o --> R4b[R4b Lanzamiento D-LA S68]
  R4b --> R4c[R4c Checkout en pesos S74-S78]
  R4c --> AC((D-AC S79))
  AC --> R6[R6 S79-S84] --> R7[R7 S85-S87]
  AC --> R5b[R5b USD carril]

  R0b --> K1[K1 O0 + C17 mínimo] --> K2[K2 pilotos + preventa]
  TD[Tanda de diseño C y A al 5-abr-2027] --> K2
  K2 --> PV((D-PV S24 ola 1))
  P0 --> PV
  R1b --> PV
  K2 --> K3[K3 B1 + import] --> K4[K4 B2 solo ARS] --> K5[K5 O3a S56-S65]
  K5 --> R4b
  R4a --> OL2((Ola 2 feb-mar 2028))
  K4 --> SH[Sombra S69-S76]
  K4 --> CI[Cobros internos desde S67]
  SH --> AC
  CI --> AC
  AV[Aviso fundador S70] --> FB((D-FB 2-ago-2028))
  AC --> FB
  FB --> ACT[presale:activate-coverage]
  AC --> PC((D-PC)) --> PA((D-PA))

  S15{{S15 dos puntos de venta S10}} --> TD
  S13{{S13 link de pago}} --> PV
  S14{{S14 export para sombra}} --> SH
  S4{{S4 Paddle}} --> R5b
  S6{{S6 cuentas institucionales}} --> R3a
```

---

## 10. Construir pensando en lo que viene

D1 a D61 siguen vigentes. Nuevas:

| # | Decisión temprana | Release | Lo necesita | Qué evita |
|---|---|---|---|---|
| D62 | Tope fiscal por monto: `presaleFiscalCap` con historial y `fiscalTurnoverEntry`; lo valida `presale:quote` | K2 | Preventa, alerta del monotributo en O4 | Exclusión del monotributo de pleno derecho a mitad de la preventa (H4-01) |
| D63 | Cobertura de preventa con `coverageStartDeadline` (pilotos) y extensión sin cargo hasta D-AC + 30 días (no pilotos); suscripción de pilotos creada por el job `presale:activate-coverage` en `coverageStartsAt` | K2 (columnas), K3 (job) | D-AC, D-FB | Clientes que pagaron sin servicio, suscripciones con período futuro, facturas sin período cierto (H4-02, H4-06) |
| D64 | `priceChangeNotice` creado en la importación cuando la versión vigente es más nueva | K3 | Primera renovación de la preventa | Renovar al precio de 2027, o aumentar sin aviso (H4-03) |
| D65 | `presaleWave` con apertura y cierre; precio = versión `EFFECTIVE` del día | K2 | Ola 1 y ola 2 | Preventa sin cierre y hueco de caja (H4-02, H4-10) |
| D66 | Grant `PREPAID` con `gridVersionId`; el resolver usa la unión de esa versión y la vigente | K2 | R6 | Features ganadas o perdidas sin regla durante el año pagado (H4-20) |
| D67 | El motor nunca emite NC sobre `PREPAID_IMPORT`; `presale:refund` funciona después de importar; el punto de venta manual vive mientras haya coberturas | K3 | R5 | NC en el punto de venta equivocado (H4-14) |
| D68 | Sombra con export cifrado, datos seudonimizados, credenciales por entorno y banda de color | K4 (S14), K6 | D-AC | Base personal no declarada y operar el entorno equivocado (H4-12) |
| D69 | Hitos, MRR y "suscripciones pagas" excluyen `origin = PREPAID_IMPORT` | K3 | O4, R5 | Un hito que mide la importación y no un cobro (H4-11) |
| D70 | `price:publish` usa el método de dominio de transición desde K2 | K2 | B1 | Filas que la máquina de estados no acepta (H4-19) |
| D71 | Lista de precios congelada entre D-LA y D-AC; el último ajuste manual es el de R4a | R4a | R4b, ola 2 | Un aumento visible en el mes del lanzamiento (H4-24) |

---

## 11. Resolución de hallazgos

### Hallazgos de la revisión crítica de la iteración 4

| H4-xx | Severidad | Cómo se resolvió |
|---|---|---|
| H4-01 | Bloqueante | **Resuelto.** P-90 → D62: tope por monto aplicado por `presale:quote`, que incluye lo facturado fuera de Tribu (`fiscalTurnoverEntry`). C-01 se adelanta a S14 y dice qué actividades suman. PV-18 |
| H4-02 | Bloqueante | **Resuelto.** P-91 y P-92 → D63 y D65: extensión sin cargo de las coberturas no piloto que terminan antes de D-AC + 30 días; no se pide medio de pago antes de D-AC (PV-11); importación por venta desde S74; olas con cierre (PV-19, PV-20) |
| H4-03 | Alta | **Resuelto.** D64: aviso de precio en la misma transacción de la importación (PV-15) |
| H4-04 | Alta | **Resuelto.** La tanda de diseño (C-01, C-15, C-16, A-02, A-03, A-18) pasa al 5-abr-2027 (S14), con un plan B restrictivo; la mini-spec de K2 de preventa, al 9-abr-2027; S15 se adelanta a S10 |
| H4-05 | Alta | **Resuelto.** P-93: O3b pasa a la célula como R4o (S64–S67), antes de D-LA; D-LA se corre 4 semanas |
| H4-06 | Alta | **Resuelto.** P-87 y P-91 → D63: cobertura desde D-FB con fecha límite cierta (2-oct-2028), suscripción creada por el job en esa fecha, `pilot:extend-benefit` corre también la cobertura, reembolso completo a pedido (PV-12, PV-16) |
| H4-07 | Alta | **Resuelto.** Factor de 1,3 y control al etiquetar (principio 10); criterios del carril etiquetados al 12-feb-2027; O3a recalculado a ~55 puntos (K5 de 10 semanas); K2 y K3 recalculados al límite, con corte de respaldo cada uno |
| H4-08 | Media | **Resuelto.** Comparación contra lo planificado (5,6) con umbral del 90 %; controles en S27, S42 y S48 |
| H4-09 | Media | **Resuelto.** Célula nombrada en P0.8, con S1 atado a eso; horas de Gabriel medidas en R1a; tope semanal de presupuestos configurable; el margen se reconoce como operación fija (principio 10) |
| H4-10 | Media | **Resuelto.** P-92: ola 2 del 14-feb al 31-mar-2028. El hueco sin ingreso nuevo baja de ~49 a ~15 semanas (nov-2027 → feb-2028, que de todos modos es verano) |
| H4-11 | Media | **Resuelto.** D69 y PV-21 |
| H4-12 | Media | **Resuelto.** D68 |
| H4-13 | Media | **Resuelto.** `shadow:record-sample` con 4 semanas seguidas como condición; `shadow:seed-subscriptions` |
| H4-14 | Media | **Resuelto.** D67 y PV-17 |
| H4-15 | Media | **Resuelto.** Solo terceros con acuerdo escrito; C-14 al 17-may-2027 |
| H4-16 | Media | **Resuelto.** AF-00 al 18-dic-2026; AF-04 partido (sección 13) |
| H4-17 | Media | **Resuelto.** La preventa no piloto apunta a privadas y empresas; A-18 suma la pregunta; las públicas van por orden de compra desde D-AC |
| H4-18 | Media | **Resuelto.** Sección 3: una sola fecha y lista cerrada; los tres cambios de R0a ya aplicados |
| H4-19 | Media | **Resuelto.** D70 y PV-24 |
| H4-20 | Media | **Resuelto.** D66 y PV-22 |
| H4-21 | Media | **Resuelto.** En la variante, D-LA queda en marzo y la célula B es dueña de O3a y O3b |
| H4-22 | Baja | **Resuelto.** Segunda venta con `discountId`; paso `validUntil` en `checkout:open-ars` (PV-23) |
| H4-23 | Baja | **Resuelto.** P0.2 "antes de D-PV (S24)"; D-PV con `quoteSentAt` y D-PI aparte; R7 de 2 + 1; notas al Índice en la sección 12 |
| H4-24 | Baja | **Resuelto.** D71 |

### Hallazgos anteriores todavía abiertos

| # | Estado |
|---|---|
| H3-09 | **Cerrado** el 27-nov-2026: contratos aplicados en la Fase 8 (sección 3) |
| H3-21 | **Abierto**: las notas de supersesión del Índice siguen sin aplicarse (sección 12) |
| H-11 (cuentas institucionales) | Abierto, con plan B; se cierra con la institución real antes de S36 |
| H-22 y H-23 (contador y abogado) | Abiertos, con responsable y fechas partidas en dos tandas |

---

## 12. Cambios a specs que exige esta iteración

**Aplicados el 27-nov-2026** (los de R0a, sección 3): contratos de D61 en la Fase 8, registro de `ErrorCode` en el Plan de implementación, sección de entornos en Arquitectura.

**Pendientes**: los de las secciones 12 de las iteraciones 2, 3 y 4 (salvo los obsoletos que listó la 4) más estos. Se aplican en las fechas de P0.6.

### [[Spec - Planes, límites y cobro]] (Fase 8)

- **Preventa**:
  - `prepaidSale` suma `coverageStartDeadline`, `coverageStartsAt null`, `discountId null`, `waveId` y `quoteSentAt`.
  - Tablas nuevas `presaleWave`, `presaleFiscalCap` y `fiscalTurnoverEntry`.
  - Criterios PV-15 a PV-24; PV-03, PV-11 y PV-12 reescritos.
  - Job `presale:activate-coverage`.
  - Regla de extensión (D63).
  - Aviso al importar (D64).
- **NC sobre importadas** (D67): regla y criterio.
- **Métricas** (D69): D-PC, MRR y "suscripciones pagas" excluyen `PREPAID_IMPORT`.
- **Precios**:
  - `price:publish` con método de dominio (D70).
  - Congelamiento de la lista entre D-LA y D-AC (D71), como regla de `PricePublicationPolicy` con su criterio.
- **Registro de decisiones**:
  - D-043 "Tope fiscal de la preventa por monto".
  - D-044 "Cobertura de preventa: fecha límite de pilotos y extensión sin cargo".
  - D-045 "Aviso de precio al importar".
  - D-046 "NC sobre facturas importadas solo en el punto de venta manual".
  - D-047 "Hitos y métricas sin importadas".

### [[Spec - Grilla de planes, promociones y beneficios]] (Fase 8.1)

- `organizationGrant += gridVersionId uuid null`. El resolver toma la unión de las features de Completo en esa versión y en la vigente para grants `PREPAID` (D66). Criterio PV-22.

### [[Spec - Consola de administración]] (Fase 8.2)

- **F82.0 (CLI)** suma: `presale:set-fiscal-cap`, `fiscal-turnover:record`, `presale:wave-open`, `presale:wave-close`, `presale:refund --full`, `shadow:seed-subscriptions` y `shadow:record-sample`.
- **O3a**: pantalla de preventa con el tope fiscal (carga, historial y disponible) y las olas.
- **O3b pasa a R4o** (célula). Ningún cambio de contenido.
- **Entornos**: banda de color y credenciales por entorno (D68).

### [[Spec - Notificaciones]]

- `billing.payment_method_required`: no se envía antes de D-AC.
- Clave nueva `billing.prepaid_coverage_extended` (email): "Extendimos tu cobertura sin cargo hasta el {fecha}". Va a la organización no piloto cuando se aplica D63.
- `billing.price_change_notice`: también la dispara la importación (D64).

### [[Arquitectura - Monolito modular hexagonal]]

- Seudonimización del export de la sombra como función de dominio del módulo `billing`, con su test: "ningún campo personal sale sin seudonimizar".

### [[Plan de implementación - Tribu MVP]]

- Releases y fechas de esta iteración (R4o, D-LA S68, D-AC S79). Tamaños con factor 1,3.
- **`ErrorCode` nuevos** (ya aplicados al registro, sección 3):

  | Código | HTTP | Dónde nace |
  |---|---|---|
  | `SEATS_ABOVE_SELF_SERVE_LIMIT` | 422 | D61 |
  | `PILOT_ENROLLMENT_CLOSED` | 409 | D56 |
  | `PRESALE_LIMIT_REACHED` | 409 | Preventa |
  | `PRESALE_QUOTE_EXPIRED` | 409 | Preventa |
  | `PRESALE_PAYMENT_DUPLICATED` | 409 | Preventa |
  | `PRESALE_WRONG_POINT_OF_SALE` | 422 | D53 |
  | `PRESALE_FISCAL_CAP_REACHED` | 409 | D62 |
  | `PRESALE_CLOSED` | 409 | D65 |
  | `INVOICE_REQUIRES_MANUAL_CREDIT_NOTE` | 422 | D67 |

### [[Indice]] (notas de supersesión: H3-21 y H4-23)

- P-12 (verificación educativa automática): pasa a post-MVP; la línea Educación arranca con aprobación manual.
- P-21, P-22 y P-38 (Básico y Pro): se leen como "Completo" desde P-62.
- P-56 (Mobbex): post-MVP.
- P-60 (un solo camino de emisión): precisada por P-83. La preventa emite a mano en un punto de venta exclusivo hasta la importación (D53, D67).
- P-65 ("desde el registro"): precisada por P-77 y D46.
- P-82: precisada por P-84.
- P-83 (primer ingreso): S24–S28 (14-jun a 18-jul-2027).
- P-84 ("antes del lanzamiento abierto (R4)"): el corte es D-LA, el primer día de R4b (17-abr-2028).

---

## 13. Checklists: contador, abogado y alta fiscal

Cambios respecto de la iteración 4. Las filas que no aparecen siguen igual.

### Contador

| # | Cambio | Bloquea |
|---|---|---|
| C-01 | Suma: "¿qué otras actividades facturadas por el CUIT de Gabriel cuentan para el tope?" y "¿qué porcentaje de la categoría conviene usar como tope de la preventa?" | **Diseño de la preventa · 5-abr-2027** |
| C-14 | Ahora pregunta por cobros a **terceros** con acuerdo escrito (no a uno mismo) | **17-may-2027** (antes 24-ene-2028) |
| C-15 | Suma: "¿la factura puede decir 'período de servicio desde el fin del acceso de piloto, a más tardar desde el {fecha}'?" y "¿cómo se trata la extensión sin cargo (D63)?" | **Diseño de la preventa · 5-abr-2027** |
| C-16 | Suma: "el punto de venta manual se mantiene mientras haya coberturas vivas (D67)" | **Diseño de la preventa · 5-abr-2027** |
| C-19 (nueva) | Extensión sin cargo de una cobertura ya facturada: ¿requiere un comprobante? | K3 · 23-ago-2027 |

### Abogado

| # | Cambio | Bloquea |
|---|---|---|
| A-02, A-03 | Sin cambio de contenido | **Diseño de la preventa · 5-abr-2027** |
| A-18 | Suma: la fecha límite de inicio y el derecho al reembolso completo (P-91); la extensión sin cargo; la venta a instituciones públicas (anticipo, garantía, registro de proveedores) | **Diseño de la preventa · 5-abr-2027** |
| A-06 | Suma la base de la sombra (seudonimizada) | R0b · 15-feb-2027 |

### Alta fiscal

| # | Paso | Para qué | Fecha límite |
|---|---|---|---|
| **AF-00** (nuevo) | **Situación fiscal actual de Gabriel**: ¿ya está inscripto? ¿En qué régimen, con qué categoría y qué actividades? Define si AF-02 es un alta o una modificación, y qué entra en `fiscalTurnoverEntry` | Orden del checklist; tope fiscal | **18-dic-2026** |
| AF-04a | Certificado de **homologación** de ARCA (spike S2). No requiere estar inscripto | B0 | 25-ene-2027 (S4) |
| AF-04b | Punto de venta de **web services**, **después** de AF-02 | Motor | 24-ene-2028 (S56), junto con AF-05 |

---

## 14. Riesgos y supuestos

### Velocidad y carga

- **Factor de planificación**: 1,3 puntos por criterio hasta etiquetar.
- **Célula**: 20 puntos por semana nominales. La medición de R0a ya descuenta la operación (no hay pilotos todavía). La de R1a, no del todo: por eso se vuelve a medir en R1a y en R2a.
- **Carril**: 7 nominales y 5,6 planificados. Recalibraciones en S27, S42 y S48 contra 5,6, con umbral del 90 %.
- **Gabriel**: 8 horas por semana, medidas en R1a.
  - La ola 1 calcula unas 2 horas por venta (presupuesto, link, registro, factura y email).
  - Con 70 ventas posibles entre pilotos y no pilotos en 20 semanas, son unas 7 horas por semana solo en la preventa, en el peor caso. **Ese número no entra en 8 horas junto con lo demás.**
  - Por eso el tope semanal de presupuestos existe, y si la medición de R1a lo confirma, se prende antes de D-PV.

### Calendario contra el año lectivo argentino

| Tramo | Fechas | Lectura |
|---|---|---|
| D-PV, ola 1 | 14-jun → 31-oct-2027 | ✓ Las instituciones planifican el 2.º cuatrimestre y el año siguiente |
| Ola 2 | 14-feb → 31-mar-2028 | ✓ Inicio del ciclo lectivo |
| R4o | 20-mar → 16-abr-2028 | Primer mes de clases: los pilotos siguen con su acceso, y nada visible cambia para ellos |
| D-LA | **17-abr-2028** | ✓ Primer cuatrimestre en marcha. Es 4 semanas más tarde que marzo, pero todavía es buen momento |
| D-AC | 3-jul-2028 | Antes del receso invernal |
| D-FB | **2-ago-2028** | ✓ **Después** del receso: los pilotos deciden con las clases ya retomadas. La advertencia de la iteración 4 desaparece |

### Riesgos nuevos o que cambian

| Riesgo | Impacto | Mitigación |
|---|---|---|
| El tope fiscal frena la preventa antes de 20 ventas | Menos caja temprana | Es el comportamiento buscado (P-90). Si se alcanza, se decide con el contador entre recategorizar y pasar a RI (C-01) |
| D-AC se atrasa más de 2 meses | Extensiones sin cargo a varias ventas no piloto; pilotos que piden reembolso | D63 lo hace explícito y lo cuantifica en O4 ("días de cobertura regalados"); se ve en la consola antes de que pase |
| La tanda de diseño no llega al 5-abr-2027 | K2 construye la versión restrictiva | Plan B de P0.5 |
| La célula no está nombrada al 18-dic-2026 | S1 se corre | P0.8 lo deja como condición dura |
| R4o se atrasa | D-LA se corre | R4o tiene 1 semana de margen y depende solo de R4a; su alcance (O3b) se especificó en la Fase 8.2 con 99 criterios |

### Supuestos

- Los mismos de la iteración 4, con D-LA S68, D-AC S79 y D-FB 2-ago-2028.
- Tope fiscal = 70 % de la categoría, pendiente de C-01.
- Ventas no piloto: hasta 20 por ola.

---

## 15. Preguntas para Gabriel

Solo lo que P-87 a P-93 dejan abierto.

1. **Para un cliente no piloto, ¿cómo se aplica P-91 si el cobro automático se atrasa?**
   - a) **Su año empieza al pagar, como compró. Si termina antes de D-AC + 30 días, se le extiende sin cargo hasta esa fecha.** **(Recomendado: usa el producto desde el día uno, la factura tiene un período cierto y nadie pierde días por un atraso de Tribu.)**
   - b) Su año no corre hasta D-AC: usa el producto gratis hasta entonces. Es más caro para Tribu y obliga a una factura con período incierto.
2. **¿Qué fecha límite de inicio lleva la factura de un piloto que prepaga?**
   - a) **2-oct-2028, dos meses después de la D-FB prevista.** **(Recomendado: deja margen para un atraso razonable y es una fecha que se puede escribir hoy.)**
   - b) 1-sep-2028: más corta, así que es más probable que haya reembolsos.
   - c) 1-dic-2028: más margen, pero el contrato queda abierto más tiempo.
3. **¿Cuándo cierra la ola 1 de la preventa?**
   - a) **31-oct-2027.** **(Recomendado: cubre la planificación del 2.º cuatrimestre y del año siguiente, y deja noviembre a enero sin trabajo de preventa para Gabriel.)**
   - b) 30-sep-2027.
   - c) 30-nov-2027.
