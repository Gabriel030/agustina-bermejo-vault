---
proyecto: tribu
tipo: plan
estado: iteración 4 (27-nov-2026)
---

# Plan maestro — Iteración 4

Índice: [[Indice]] · Iteración anterior: [[Plan maestro - Iteración 3]] · Revisión que resuelve: [[Plan maestro - Revisión crítica iteración 3]] · Plan por fases: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Specs que manda: [[Spec - Planes, límites y cobro]], [[Spec - Grilla de planes, promociones y beneficios]], [[Spec - Consola de administración]], [[Spec - Notificaciones]]

Cuarta vuelta del ciclo de P-64. Parte de la iteración 3, resuelve los 21 hallazgos de su revisión crítica (H3-01 a H3-21) y aplica como ley las decisiones **P-83 a P-86**. Hace cinco cosas:

1. **Rompe el círculo de los pilotos** (H3-01): el fin del beneficio ya no depende de la *salida* de R5 sino de un evento registrado, la **apertura del checkout en pesos**, y la conversión de los pilotos se mide después y no traba nada. Cada hito tiene **una sola fecha con nombre**.
2. **Saca la facturación en sombra de producción** (H3-03): la sombra corre en un **entorno aparte** con sus adapters elegidos por variable de entorno, como manda P-7. La conciliación real la prueban **cobros reales internos** (H3-04). Paddle sale del camino crítico (H3-11).
3. **Diseña la preventa** (P-83, P-84) como una rebanada mínima: qué se construye, qué no, cómo se migra al motor sin cobrar dos veces y cómo se respeta el 50 % fundador y el IPC.
4. **Recalcula el calendario** con una unidad de medida explícita (puntos), margen por release, receso de fin de año y fechas absolutas, y pone **responsable, fecha límite y plan B** al contador, al abogado y al alta fiscal (H3-05 a H3-07, H3-12).
5. Lista los **cambios que esta iteración exige a las specs**, sin aplicarlos.

Como las anteriores, **no modifica ninguna spec ni decisión**.

**Cómo leerlo.** Igual que la iteración 3 (fases = especificación; releases = entrega usable con criterio de salida; carriles al lado). Tres cosas nuevas: (a) cada release tiene una **salida técnica**, que destraba el siguiente, y una **salida de valor**, que se mide en una ventana posterior y alimenta decisiones de producto pero no frena el desarrollo (H3-08); (b) el tamaño se mide en **puntos**, no en criterios sueltos (sección 14); (c) las semanas tienen **fecha absoluta** bajo el supuesto **S1 = lunes 4-ene-2027**: si S1 cambia, todo se corre igual.

---

## 0. Qué cambió respecto de la iteración 3

### Decisiones nuevas incorporadas (P-83 a P-86)

| Decisión | Qué cambia en el plan | Dónde |
|---|---|---|
| **P-83** Preventa anual prepaga desde R2a, a pilotos e instituciones, con descuento, factura manual en un punto de venta aparte y link de pago; el motor sigue su camino | Nace el bloque **K2 – Preventa** en el carril (S15–S19) y el hito **D-PV** (apertura de la preventa, S24 = 14-jun-2027). Tabla `prepaidSale`, seis comandos de CLI, página de preventa sin indexar, importación al motor en B1. Los precios anuales reales en ARS se deciden en **S20** (no en R4a) | Secciones 4, 5 (Preventa), 7, 10 |
| **P-84** Precio fundador: solo pilotos inscriptos **antes del lanzamiento abierto**, **tope 50**, promesa **"50 % del precio vigente"**, preventa **opcional**, se pierde **en el acto** si la suscripción vence por pagos rechazados, alcanza a **todas las licencias** | `pilot:enroll` hace cumplir el corte (D-LA) y el tope (409 `PILOT_ENROLLMENT_CLOSED`). El aviso fundador ya no promete un monto: H3-02 desaparece de raíz. El descuento termina con `EXPIRED` por dunning además de la baja voluntaria. Criterios con 25 y 200 licencias | D56, D57, sección 5, sección 12 |
| **P-85** Primer ajuste por IPC a una suscripción recién después de **3 meses pagos** | Regla nueva en la resolución de la renovación (D-027 extendida, D58). Se ensaya en staging con reloj adelantado y la sombra verifica el caso negativo | D58, sección 5 |
| **P-86** Prueba de 7 días: **un solo aviso un día antes** + contador en la app | R4b; G-36 se ajusta para beneficios de ≤ 7 días | R4b, sección 12 |

### Preguntas anteriores, aplicadas como decididas

| Pregunta | Respuesta (decisión) | Cómo queda aplicada |
|---|---|---|
| It. 3, P1 — avisos de la prueba de 7 días | P-86 | Un aviso obligatorio 1 día antes; el chip "te quedan N días" desde el primer día |
| It. 3, P2 — precio fundador ante baja involuntaria | P-84: lo pierde en el acto | D57: `discount.endedReason = SUBSCRIPTION_EXPIRED` termina el descuento; el código ya canjeado no se puede volver a usar |
| It. 3, P3 — ¿el 50 % alcanza a todas las licencias? | P-84: sí, incluidas las que sume | Sin cambio de modelo (el cupón va sobre el subtotal); criterios de 25 y 200 licencias (H3-09) |
| Revisión, P1 — cómo adelantar la señal de pago | P-83: preventa | Sección 5 (Preventa); además se aplican los recortes de B2 (H3-11) y los cobros reales internos (H3-04) que la revisión recomendaba junto con la preventa |
| Revisión, P2 — quién es piloto | P-84: antes de R4 (lanzamiento abierto), tope 50 | Corte = **D-LA** (primer día de R4b, que es el lanzamiento abierto desde que R4 se partió en la iteración 3) |
| Revisión, P3 — qué monto se promete | P-84: "50 % del precio vigente" | El aviso no lleva monto fijo; el ensayo de IPC ya no puede contradecir una promesa |
| Revisión, P4 — cuándo es el primer ajuste | P-85: después de 3 meses pagos | D58. El plan suma **trimestres calendario** (ene/abr/jul/oct) para las reglas de lista (D59), que no contradice ninguna decisión y hace la cláusula de Términos más simple de explicar (se le pregunta al abogado en A-01) |
| Revisión, P5 — ¿los pilotos pierden lo gratis si no prepagan? | P-84: no, la preventa es opcional | Quien no prepaga sigue con Completo gratis hasta D-FB |

### Cambios de estructura

1. **Hitos con nombre** (sección 4): D-PV, D-LA, D-AC, D-PC, D-PA y D-FB. **El inicio de R5 es D-AC**, la apertura del checkout ARS, que registra `checkoutOpenedAt`. R5 deja de ser un release de construcción: es apertura más operación.
2. **Nace R4c "Checkout en pesos"** (S70–S74): la célula construye lo de cara al cliente de la Fase 8 **antes** de abrir, para que el checkout abra el primer día de R5 (H3-06).
3. **Sombra en un entorno aparte** (D51, reemplaza a D44): producción nunca tiene filas, numeración ni comprobantes de sombra. **Cobros reales internos** en producción desde S65 (D52).
4. **B2 solo con el camino ARS** (H3-11): Paddle, S12, factura E y el segundo modo de Mercado Pago pasan a R5b, que corre en el carril después de D-AC. La verificación educativa automática pasa a post-MVP; la línea Educación arranca con aprobación manual (P-12 lo permite).
5. **C17 adelgazado** (H3-13): en R0b solo tablas, seed, adapter del IPC y registro `DRY_RUN`; la máquina de estados completa, la aprobación configurable y los comandos pasan a B1. La publicación directa de una versión llega antes, en K2, porque la preventa necesita precios reales en S20.
6. **Calendario recalculado** (sección 14): puntos S/M/L, 1 semana de margen por release (≈ 20 %), receso de fin de año explícito, carril con su propia capacidad. Resultado: **D-AC = S75 (5-jun-2028)**, no S61. A cambio, la preventa da el **primer ingreso en S24–S28 (14-jun a 18-jul-2027)**, un año antes.
7. **Consola web reordenada**: O1 y O2 desaparecen como pasos (la CLI alcanza hasta el lanzamiento, P-68); quedan **O3a** (lo que necesita el lanzamiento) antes de R4b, **O3b** (resto) y **O4**.
8. **R0b pasa a hito interno** (H3-14) y se suman métricas de valor a R2b, R3b y R4a, más un grupo de invitados en **Gratis** desde R2a para medir los límites que se van a vender.
9. **Prerrequisitos nuevos**: P0.6 (specs al día antes de construir, H3-10), P0.7 (alta fiscal), P0.8 (contador, abogado y persona del carril contratados, con plan B), P0.9 (precios anuales reales para la preventa).
10. **Checklist** de contador y abogado con fechas absolutas y uno nuevo de **alta fiscal** (sección 13). Varias preguntas se adelantan a **S20** porque la preventa es una oferta pública con precio y factura reales.

### Hitos y fechas clave (resumen)

| Hito | Qué es | Fecha prevista |
|---|---|---|
| **D-PV** | Apertura de la preventa: primer link de pago enviado | **S24 · lunes 14-jun-2027**; primer ingreso entre S24 y S28 (14-jun a 18-jul-2027) |
| **D-LA** | Lanzamiento abierto (primer día de R4b); corte de inscripción de pilotos | S64 · lunes 20-mar-2028 |
| **D-AC** | **Inicio de R5**: apertura del checkout ARS (`checkoutOpenedAt`) | **S75 · lunes 5-jun-2028** |
| **D-PC** | Primer cobro del motor a un cliente externo | **S75 · 5-jun-2028** (mismo día de D-AC; ver definición) |
| **D-PA** | Primer peso acreditado de un cobro del motor a un cliente externo | **S77 · viernes 23-jun-2028** (D-PC + 18 días de Mercado Pago, P-56) |
| **D-FB** | Fin del beneficio gratis de los pilotos | `max(D-AC + 30 días, aviso + 60 días)` = **5-jul-2028** |

Con segunda célula (que además se lleva la consola web del carril): **D-AC = S67 (10-abr-2028)** si el carril cumple B2 en S55 (sección 4).

---

## 1. Principios de ordenamiento

Se mantienen los doce de la iteración 3 con dos reescritos y dos nuevos.

10. **(Reescrito.) Ningún release pasa de 5 semanas de trabajo más 1 de margen.** El tamaño se mide en puntos (S = 1, M = 2, L = 4; sección 14) y la semana de margen es para errores, soporte a pilotos y guardias en clases en vivo: no se planifica trabajo nuevo en ella. Si un release pasa de 100 puntos, se parte o se le saca algo por **valor visible**, nunca por capa técnica.

12. **(Reescrito.) Lo que depende de un tercero se ancla a un evento registrado, no a una fecha prevista.** El fin del beneficio de los pilotos se calcula a partir de `checkoutOpenedAt` (un instante que el sistema guarda cuando ocurre), no de "la fecha prevista de R5". Ningún comando recibe una fecha estimada como dato. Si el evento se atrasa, la fecha se corre sola; ninguna fecha comunicada al cliente se acorta nunca.

13. **(Nuevo.) Producción solo tiene datos reales.** Nada simulado vive en la base de producción: ni facturas de sombra, ni comprobantes de homologación, ni pagos de mentira. Lo que se ensaya corre en otro entorno con el mismo código y otros adapters (P-7). Lo que se prueba en producción es real (cobros internos con tarjeta real y factura real) y se marca como interno para que no ensucie las métricas.

14. **(Nuevo.) La salida técnica destraba; la salida de valor informa.** Las métricas de uso real (clases, quizzes, evaluaciones, conversión) dependen del calendario académico y de terceros: se miden en una ventana posterior y cambian decisiones de producto y de precio, pero nunca frenan el release siguiente. Lo que destraba es la salida técnica (arneses, cobertura, rendimiento, seguridad).

---

## 2. Prerrequisitos ("P0")

R0a vive en staging y no espera a P0.1–P0.3; R0b sí. Lo nuevo de esta iteración: **cada prerrequisito tiene responsable, fecha límite absoluta y plan B** (H3-12).

| # | Prerrequisito | Responsable | Fecha límite | Plan B si no llega |
|---|---|---|---|---|
| P0.1 | Nombre, marca y dominio definitivos, con búsqueda de marca previa (A-16); SPF/DKIM/DMARC | Gabriel (+ abogado para la marca) | S6 · 14-feb-2027 | R0b sale con el nombre de trabajo en un dominio propio que no se imprime en QR; R1a no arranca sin dominio definitivo (los pilotos imprimen QR) |
| P0.2 | Paquete legal mínimo `es-419` y `en` (A-05) | Gabriel + abogado | S6 · 14-feb-2027 | **Plantillas estándar de SaaS + acuerdo de piloto firmado con cada invitado (A-19)**; revisión del abogado obligatoria antes de D-PV (S20) |
| P0.3 | Inscripción de bases de datos (A-06) | Gabriel + abogado | S6 · 14-feb-2027 | Se presenta el trámite con lo que haya; R0b sale con constancia de inicio |
| P0.4 | Consultas al contador (sección 13) | Gabriel + contador | Escalonadas: la tanda de la preventa al **17-may-2027 (S20)** | Ver P0.8 |
| P0.5 | Consultas al abogado (sección 13) | Gabriel + abogado | Escalonadas: la tanda de la preventa al **17-may-2027 (S20)** | Ver P0.8 |
| **P0.6** | **Specs al día antes de construir** (H3-10): se aplican los cambios de la sección 12 que tocan tablas de cada release antes de empezarlo; mini-spec de `pilotOrganization` y de la preventa (`prepaidSale`) con criterios | Gabriel (con agente de specs) | R0a: 1-ene-2027 · R0b: 12-feb-2027 · R1a y K2: 19-mar-2027 | Ninguno: un release no empieza con una tabla cuya forma final no está escrita. Si se atrasa, se corre el release, no la regla |
| **P0.7** | **Alta fiscal** (checklist AF, sección 13): monotributo con la actividad correcta, punto de venta "Factura en línea" (preventa), punto de venta de web services (motor), IIBB, cuenta bancaria y de Mercado Pago a nombre del vendedor | Gabriel + contador | Lo de la preventa: **S20 · 17-may-2027**; lo del motor (certificado de producción de ARCA): S56 · 24-ene-2028 | D-PV se corre hasta 4 semanas sin tocar nada más (K2 termina en S19 y R2a dura hasta S29) |
| **P0.8** | **Contratar contador, abogado y nombrar la persona del carril**, con horas por semana de Gabriel | Gabriel | **18-dic-2026 (S-3)** | Contador: se pide presupuesto a dos estudios en paralelo; si al 15-ene-2027 no hay contrato, consulta paga por pregunta. Abogado: el plan B de P0.2. Persona del carril: si no hay, el carril lo toma una segunda persona de la célula y el calendario se recalcula (sección 14) |
| **P0.9** | **Precios anuales reales en ARS** de Completo (Educación y Empresas) para la preventa, con el margen de C-07 | Gabriel (+ contador) | **S20 · 17-may-2027** | La preventa abre solo para pilotos (precio = 50 % de un precio que igual hay que fijar): no hay plan B real, es una decisión de Gabriel |

---

## 3. Cimientos

Mismo criterio de la iteración 3 (estructura completa al nacer, funcionalidad en el release que la usa). Solo cambian estas filas:

| # | Cimiento | Cambio respecto de la iteración 3 |
|---|---|---|
| C2 | `contracts` + `ErrorCode` + `PlanCode` | Suma lo de H3-09 en la spec antes de generarlos (P0.6): `planCode` string en `CheckoutRequest` y `PlanCatalogDto`, `requiredPlan` nullable, `seats` hasta un tope configurable (1.000 por defecto). Suma `PILOT_ENROLLMENT_CLOSED`, `PRESALE_*` y `SEATS_ABOVE_SELF_SERVE_LIMIT` |
| C5 | Puertos con suite de contrato | `PaymentGateway`, `BillingEngine`, `InvoiceIssuer` en B1–B2 **solo con los adapters ARS** (Mercado Pago en un modo, transferencia, ARCA `wsfev1`). `PaddleBillingEngine`, `PaddlePaymentGateway` y `wsfexv1` pasan a R5b; el puerto y su suite no cambian. Suma el adapter `OpsMailboxMailer` del puerto `Mailer` (redirige todo al buzón de operación) para el entorno de sombra |
| C8 | Entitlements | `organizationGrant` suma `source` (`MANUAL`, `PILOT`, `PREPAID`, `TRIAL`, `PROMOTION`) y `sourceRef` (D60): el beneficio de preventa es un grant `PREPAID` que apunta a su venta |
| C16 | Backups, migraciones, entornos | Suma el **entorno `shadow`** (C18) |
| C17 | Precios versionados | **Adelgazado** (H3-13). R0b: tablas con forma final, seed, `PriceIndexProvider` y registro de evaluaciones `DRY_RUN`. K2 (S12–S19): publicación directa de una versión con TOTP y auditoría (`price:publish`), que es lo único que necesita la preventa. B1: máquina de estados completa con su test de 88 combinaciones, propuestas, aprobación configurable, vencimientos, vista de impacto y el resto de los comandos |
| **C18** | **Entornos con adapters por variable de entorno** (nuevo) | `local`, `staging`, `shadow`, `production`. Cada uno elige sus adapters por variable de entorno (P-7). `shadow` = misma imagen y versión que producción, base y cola propias, `PAYMENT_GATEWAY=fake-approving`, `INVOICE_ISSUER=arca-homologacion`, `MAILER=ops-mailbox`, `WEB_PUSH=disabled`. **El código de producción no tiene ningún `if (shadow)`**: la diferencia está entera en la configuración (D51) |

### C17 adelgazado, en detalle

- **R0b (carril, K1)**: tablas `price`, `priceVersion` (con `check`, índices y trigger `PRICE_IMMUTABLE`), `priceVersionStatusChange`, `priceAdjustmentRule` con `mode` (`OFF` | `DRY_RUN` | `ON`) y `priceIndexValue`, más una tabla nueva `priceAdjustmentEvaluation` (período, valor del índice, monto que se propondría, regla, instante del `Clock`) donde queda cada corrida en `DRY_RUN`. Seed de 8 precios con versión `INITIAL`, 4 reglas `QUARTERLY` en `DRY_RUN`. Adapter del INDEC (S11) con carga manual de respaldo (`price-index:record`) y alertas `stale` y `blocked` al email de operación.
- **K2 (S12–S19)**: `price:publish` (publicación directa `PUBLISH_FOR_TODAY` o con fecha futura, con vista previa, motivo, TOTP y auditoría). Con él, en S20 se publican los **precios anuales ARS reales** como versión `MANUAL` (P0.9).
- **B1 (S20–S35)**: el resto de F8.21.
- **Reglas en `ON` desde D-AC** (no desde R4b): la primera propuesta automática que puede tocar a un suscriptor es la del trimestre de julio de 2028 (D59). Entre S20 y D-AC, la lista se ajusta **a mano**, una vez por trimestre como máximo, usando el informe `DRY_RUN` como referencia y con aprobación (P-74). Así el público no ve un cambio de precio en la semana del lanzamiento (H3-02) y el circuito igual se ejercita con datos reales.

---

## 4. Releases por valor

### Hitos con nombre

Cada hito tiene **una sola definición** y se registra cuando ocurre. Las fechas son las previstas con el calendario de la sección 14; lo que manda es el registro.

| Hito | Definición exacta | Cómo se registra | Fecha prevista | De qué depende |
|---|---|---|---|---|
| **D-PV** — apertura de la preventa | Primer link de pago (o datos de transferencia) enviado a un cliente de preventa | Primera `prepaidSale` en `QUOTED` en producción | S24 · 14-jun-2027 | K2, P0.7 (lo de la preventa), P0.9, C y A de S20 |
| **D-LA** — lanzamiento abierto | Primer día de R4b en producción: registro público y `/planes` | Comando `launch:open` (auditoría) | S64 · 20-mar-2028 | R4a, O3a |
| **D-AC** — **inicio de R5** | Ejecución del comando `checkout:open-ars`, que pone la compra en ARS en `SELF_SERVE` | `checkoutOpenedAt` (instante del `Clock`), en `adminAuditLog` y en el registro del comando | **S75 · 5-jun-2028** | R4c, salida de la sombra, cobros internos, respuestas de C y A de R4c |
| **D-PC** — primer cobro | Primer `paymentAttempt` `APPROVED` (o `manualPayment` registrado) de una organización con `accountKind = CUSTOMER` | La fila misma (consulta en O4) | S75 · 5-jun-2028: la lista de espera ARS recibe "Ya puedes comprar" en D-AC; si ese día no compra nadie, el hito se registra cuando ocurra | D-AC |
| **D-PA** — primer peso acreditado | Primer `settledAt` de un cobro del motor a un cliente externo | `paymentAttempt.settledAt` conciliado contra la liquidación | **S77 · 23-jun-2028** (D-PC + 18 días, P-56). Si el primer cobro es una transferencia, cae el mismo día | D-PC |
| **D-FB** — fin del beneficio piloto | `max(checkoutOpenedAt + 30 días, avisoFundadorEnviado + 60 días)`, calculado por `checkout:open-ars`; solo se puede extender | `pilotOrganization.benefitEndsAt` | 5-jul-2028 | D-AC, aviso fundador (S66) |

Fuera de la tabla, como referencia: el **primer cobro real del motor** es interno (cobros reales internos, S65 · 27-mar-2028) y el **primer ingreso de Tribu** es el de la preventa (S24–S28).

### Resumen de la secuencia

Tamaño en criterios de producto aproximados y en puntos estimados (sección 14). Semanas = trabajo + 1 de margen.

| Release | Nombre | Para quién | Contenido | Criterios / puntos | Semanas | Fechas | Carril al lado |
|---|---|---|---|---|---|---|---|
| P0 | Prerrequisitos | — | Sección 2 | — | S-4 a S6 | 7-dic-2026 → 14-feb-2027 | B0 |
| R0a | Unión por código en staging | Equipo y docentes de las entrevistas | Igual que la iteración 3 | ~65 / ~95 | 5 + 1 | S1–S6 · 4-ene → 14-feb-2027 | B0 |
| R0b | **Hito interno**: primera cuenta real en producción | Equipo e invitados | Igual que la iteración 3, sin la parte de C17 que pasa a B1 | ~64 / ~80 | 4 + 1 | S7–S11 · 15-feb → 21-mar-2027 | K1 (O0 + C17 mínimo) |
| R1a | Primera clase interactiva | 5–10 docentes piloto | F2 y F3 núcleo + drenaje + pilotos | ~75 / ~98 | 5 + 1 | S12–S17 · 22-mar → 2-may-2027 | K2 (pilotos, cupones) |
| R1b | Clase con identidad propia | Los mismos pilotos | F2 y F3 resto + I18N.E, **sin "Herramientas" de F3** (pasan a P1) | ~72 / ~94 | 5 + 1 | S18–S23 · 3-may → 13-jun-2027 | K2 (preventa) |
| R2a | Quiz y resultados | 20–30 docentes + capacitadores + **grupo en Gratis** | F4 + resultados e historial de F7, **sin comparación de sesiones** (pasa a R2b) | ~72 / ~94 | 5 + 1 | S24–S29 · 14-jun → 25-jul-2027 | **D-PV (S24)**, K3 |
| R2b | Exportar, avisos y mis datos | Los mismos | F7 resto (con comparación) + NOT.B, C, E + I18N.F + datos personales | ~76 / ~99 | 5 + 1 | S30–S35 · 26-jul → 5-sep-2027 | K3 |
| R3a | Primera evaluación a ritmo propio | 1–2 instituciones | F12 para rendir y publicar + Admin del workspace + ingreso por código, **sin demo comercial** (pasa a R4a) | ~75 / ~98 | 5 + 1 | S36–S41 · 6-sep → 17-oct-2027 | K4 (B2) |
| R3b | Evaluaciones completas | Las mismas | F12 en vivo, seguimiento, XLSX, límites + resolver de cuatro capas | ~60 / ~90 | 5 + 1 | S42–S47 · 18-oct → 28-nov-2027 | K4 |
| P1 | Nube, abiertas y herramientas | Empresas y eventos + docentes | Fase 5 + "Herramientas" de F3 | ~50 / ~60 | 3 + 1 | S48–S51 · 29-nov → 26-dic-2027 | K4 |
| — | **Receso del equipo** | — | — | — | 2 | S52–S53 · 27-dic-2027 → 9-ene-2028 | — |
| P2 | Escalas, ranking y Q&A | Los mismos | Fase 6 | ~50 / ~60 | 3 + 1 | S54–S57 · 10-ene → 6-feb-2028 | K4 (termina S55), K5 |
| R4a | Biblioteca y plantillas | Todos los pilotos | Fase 10 + I18N.G + demo comercial | ~66 / ~86 | 5 + 1 | S58–S63 · 7-feb → 19-mar-2028 | K5 (O3a) |
| R4b | Lanzamiento abierto (**D-LA**) | Público general | Igual que la iteración 3, con P-86 | ~70 / ~91 | 5 + 1 | S64–S69 · 20-mar → 30-abr-2028 | K6: sombra, cobros internos, aviso fundador |
| **R4c** | **Checkout en pesos** (nuevo) | Cuentas internas; después, todos | F8.1, F8.3, F8.4, F8.5, F8.6, F8.7 de cara al cliente + NOT.F, detrás de la lista de espera | ~55 / ~77 | 4 + 1 | S70–S74 · 1-may → 4-jun-2028 | K6 |
| **R5** | **Cobro en pesos: apertura y operación** | Argentina | **D-AC** + O4 en producción; no construye | — | — | Desde **S75 · 5-jun-2028** | K6 → B3 |
| R5b | Cobro en dólares | Exterior | Paddle, S12, factura E, conciliación USD (carril) | ~20 / ~40 | 7 + 1 | Carril S75–S82; apertura ≥ S83 · 31-jul-2028, si S4 confirma | — |
| R6 | Equipos y planes divididos | Equipos e instituciones | Igual que la iteración 3 | ~70 / ~95 | 5 + 1 | S75–S80 · 5-jun → 16-jul-2028 | — |
| R7 | IA (MCP) | Usuarios de Claude y ChatGPT | Fase 11 | ~28 / ~40 | 3 + 1 | S81–S84 · 17-jul → 13-ago-2028 | — |

**Camino crítico.** En la variante base, el camino hasta D-AC es la **célula** (R4c termina en S74); el carril llega con 2 semanas de holgura (la sombra termina en S72 y puede estirarse hasta S74 sin mover D-AC). La preventa no depende de ninguno de los dos: solo de K2 y de los trámites.

**Variante con segunda célula (H3-05).** La revisión mostró que una segunda célula que solo hace la paleta no adelanta ingresos, porque el carril es el que manda. Para que sí los adelante, la segunda célula (2 personas desde S36) toma la paleta **y la consola web O3a**:

| Célula B | Célula principal | Carril |
|---|---|---|
| P1 S36–S39, P2 S40–S43, O3a S44–S51 | R3a S36–S41, R3b S42–S47, R4a S48–S55 (con el receso adentro), R4b S56–S61 (D-LA 24-ene-2028), R4c S62–S66 | B2 S36–S55, sombra S56–S63, cobros internos desde S56 |

Resultado: **D-AC = S67 (10-abr-2028)**, 8 semanas antes. Condición: que la recalibración del carril en S27 confirme que B2 termina en S55; si no, D-AC queda atada al carril y la segunda célula solo adelanta producto. En esa variante el aviso fundador sale en S58 y D-FB = 10-may-2028.

### Cortes respecto de la iteración 3 (para que ningún release pase de 100 puntos)

| Qué se mueve | De | A | Por qué ahí |
|---|---|---|---|
| "Herramientas" del presentador (F3) | R1b | P1 | Era el corte de respaldo de la iteración 3; P1 tenía lugar |
| Comparación de sesiones (F7) | R2a | R2b | Va con el resto de F7 |
| Entorno de demo comercial | R3a | R4a | Se usa para vender después del lanzamiento |
| Guía para el administrador de sistemas de la institución | R3a | Gabriel (documento, no código) | No son criterios de producto |
| O1 y O2 (consola web base y promociones) | Carril S21–S41 | O3a/O3b | La CLI alcanza hasta el lanzamiento (P-68) |
| Lo de cara al cliente de la Fase 8 | R5 (S61–S65) | R4c | Para que el checkout abra el primer día de R5 (H3-06) |
| Paddle, S12, factura E, segundo modo de Mercado Pago | B2 | R5b | P-80, H3-11 |

---

### Carril de operación (consola)

| Paso | Cuándo | Qué entrega a Gabriel | Cambio |
|---|---|---|---|
| **O0 — CLI auditada** | K1 (S7–S11) y crece en K2–K6 | `bootstrap-owner`, beneficios, auditoría, cola de muertos, `OffsetClock` de staging, IPC; desde S12 `pilot:enroll`; desde S15 `presale:*` y `price:publish`; desde B1 los comandos de precios completos; en K6 `subscription:create-internal`, `checkout:open-ars` | Suma preventa, apertura y cuentas internas |
| **O3a — Consola web para el lanzamiento** | K5 (S56–S63), criterio de entrada de R4b | Login de staff con 2FA, clientes en lectura, beneficios (incluida la extensión de pruebas), auditoría, **precios (F82.7)**, **pilotos** (organización, cupón, `benefitEndsAt`, estado del aviso, tope 50), **preventa** en lectura (ventas, estado, cobertura, factura), lista de espera por moneda | Reúne lo de O1 y lo imprescindible de O3 |
| **O3b — Consola web completa** | K6 (S64–S74) | Planes, grilla, simulador, promociones y restricciones, métricas de uso, "Regalar plan por N días" | Lo que era O2 más el resto de O3 |
| **O4 — Suscripciones y facturación** | Staging en K4; producción en K6, antes de D-AC | Suscripciones, facturas, comprobantes, transferencias con retenciones (D50), conciliación, MRR ARS **sin cuentas internas** y con la preventa importada marcada, Net-30 solo por Finanzas (D49), alerta del tope del monotributo **que suma lo facturado en la preventa** | Suma exclusión de internas y preventa |

---

### R0a — Unión por código en staging (S1–S6 · 4-ene → 14-feb-2027)

Igual que la iteración 3. **Salida técnica**: 1.000 participantes simulados en < 60 s con p95 < 1 s y 0 uniones perdidas; reconexión al matar la api; S5 y S8 decididos; `dependency-cruiser` con la regla de `pricing`; **puntos por semana medidos** (sección 14). **Salida de valor**: demo con docentes de las entrevistas (en enero no hay aulas: la demo en aula real pasa a la primera semana de clases, dentro de R1a).

### R0b — Hito interno: primera cuenta real en producción (S7–S11 · 15-feb → 21-mar-2027)

Contenido igual que la iteración 3 salvo C17, que queda en su versión mínima. **No es un release para usuarios** (H3-14): nadie externo tiene motivo para volver con slides de texto. Es la condición técnica para que R1a corra en producción. **Salida técnica**: la de la iteración 3, con el IPC en `DRY_RUN` registrado en `priceAdjustmentEvaluation` (los nombres de criterios se escriben en la spec por P0.6). **Criterio de entrada**: P0.1–P0.3 y P0.6 de R0b.

### R1a — Primera clase interactiva (S12–S17 · 22-mar → 2-may-2027)

Igual que la iteración 3. Cambios en `pilot:enroll` (D56): verifica `now < D-LA` (mientras D-LA no esté registrado, siempre se cumple) y `pilotOrganizations < 50`; si no, 409 `PILOT_ENROLLMENT_CLOSED`. La vista previa del comando muestra cuántos lugares quedan. Cada piloto firma el **acuerdo de piloto** (A-19), que ya incluye las condiciones del precio fundador de P-84. **Salida técnica**: voto → barra p95 < 500 ms con 300 votando; despliegue en sesión de 300 sin votos perdidos; cada piloto con un beneficio sin fin, un cupón atado y su auditoría; el 51.º `pilot:enroll` en staging responde 409. **Salida de valor** (ventana S12–S23): ≥ 10 clases reales de ≥ 5 docentes con ≥ 15 participantes.

### R1b — Clase con identidad propia (S18–S23 · 3-may → 13-jun-2027)

Igual que la iteración 3 sin "Herramientas". **Salida técnica**: axe sin violaciones serias; los pilotos reciben solos la grilla `v2`. **Salida de valor**: ≥ 80 % de los docentes con ≥ 2 clases las volverían a usar. Fecha límite de S4 (Paddle): sigue en S23, pero ahora solo decide R5b.

### R2a — Quiz y resultados (S24–S29 · 14-jun → 25-jul-2027)

Igual que la iteración 3 sin la comparación de sesiones. Dos agregados:
- **D-PV**: el primer día de R2a se abre la preventa (sección 5). Editor, modo presentación y quiz ya sirven para mostrar qué se compra.
- **Grupo en Gratis** (H3-14): 10 a 20 docentes invitados **sin** beneficio de piloto, para medir desde ahora qué límites de Gratis empujan a comprar (P-4, P-8). No son pilotos ni tienen precio fundador.

**Salida técnica**: quiz con 500 simulados, reveal y ranking p95 < 1 s, puntaje 100 % correcto. **Salida de valor**: ≥ 50 quizzes reales; ≥ 30 % de sesiones con alguien que entra a Resultados; primeras ventas de preventa (sección 5). El receso invernal de julio cae adentro: las métricas de valor se miden hasta S35.

### R2b — Exportar, avisos y mis datos (S30–S35 · 26-jul → 5-sep-2027)

Igual que la iteración 3, más la comparación de sesiones. **Salida técnica**: arnés de 13 meses de anonimización; NOT.B, C, E al 100 %; entrega de email ≥ 98 %; borrado de cuenta con 0 filas personales. **Salida de valor** (nueva): ≥ 30 % de los docentes activos exportan algo; en el grupo Gratis, cuántos chocan con el límite de 3 sesiones.

### R3a — Primera evaluación a ritmo propio (S36–S41 · 6-sep → 17-oct-2027)

Igual que la iteración 3 sin demo comercial ni guía. **Criterio de entrada**: S6 resuelto o plan B; acuerdo de tratamiento de datos firmado (A-08) **o su plan B** (docentes a título individual sin padrón institucional, o convenio marco simple); intrusión sin críticos. **Salida técnica**: 0 intentos perdidos en el arnés; ≥ 95 % de ingresos al primer intento en el arnés de 200. **Salida de valor**: ≥ 3 evaluaciones reales con ≥ 25 alumnos (segundo cuatrimestre: el calendario académico ayuda).

### R3b — Evaluaciones completas (S42–S47 · 18-oct → 28-nov-2027)

Igual que la iteración 3. **Salida técnica**: arnés de 200 alumnos con ventana de 7 días y beneficio que vence en medio. **Salida de valor** (nueva): ≥ 2 docentes siguen una evaluación en vivo; ≥ 1 institución exporta notas en época de finales.

### P1 — Nube, abiertas y herramientas (S48–S51) y P2 — Escalas, ranking y Q&A (S54–S57)

Igual que la iteración 3; P1 suma "Herramientas" de F3. **Salida técnica**: nube con 500 × 3 palabras sin pérdidas; Q&A con 200 preguntas concurrentes sin duplicados. **Salida de valor**: ≥ 5 sesiones reales de cada una, medidas con empresas y eventos (diciembre y enero no hay clases).

### R4a — Biblioteca y plantillas (S58–S63 · 7-feb → 19-mar-2028)

Fase 10 + I18N.G + demo comercial. En el carril, O3a. Se publica la **lista vigente revisada** para el lanzamiento: la regla calcula en `DRY_RUN`, Gabriel publica una versión `MANUAL` con aprobación (ejercita el circuito de precios con datos reales sin suscriptores). **Salida técnica**: Fase 10 al 100 %; O3a al 100 % (criterio de entrada de R4b); precios `EFFECTIVE` en las 8 combinaciones. **Salida de valor** (nueva): ≥ 50 % de los pilotos activos usan carpetas o plantillas.

### R4b — Lanzamiento abierto (S64–S69 · 20-mar → 30-abr-2028; D-LA = 20-mar-2028)

Igual que la iteración 3 con estos cambios:
- **Prueba de 7 días con un solo aviso**, un día antes (P-86); el chip "Prueba de Completo: te quedan N días" desde el primer día y el email de bienvenida ya dice "tienes 7 días".
- **Reglas de IPC siguen en `DRY_RUN`** hasta D-AC (D59).
- **Corte de pilotos**: `launch:open` registra D-LA; desde ese instante `pilot:enroll` responde 409.
- **Criterio de entrada**: O3a; C-08 y A-04 (ya respondidos en S20 por la preventa); A-12, A-13 y A-17.
- **Salida técnica** (H3-19 reemplaza la métrica de distribución): en el arnés, cada prueba vence exactamente 7 días después de su alta, sin procesar en lotes y sin perder ninguna; nadie recibe una segunda prueba al crear otro workspace; ninguna sesión en vivo se corta; alerta a soporte cuando los vencimientos de un día superan un umbral configurable. Lighthouse ≥ 90.
- **Salida de valor** (ventana S64–S73, no traba R4c): ≥ 500 workspaces en 4 semanas, ≥ 25 % con una sesión de ≥ 5 participantes, ≥ 5 % de las pruebas vencidas se anotan en la lista.

### R4c — Checkout en pesos (S70–S74 · 1-may → 4-jun-2028) — nuevo

**Qué puede hacer un usuario real.** Solo las **cuentas internas** (D52), con el beneficio `billing.checkout_early_access`, compran Completo en pesos por la interfaz real: mensual o anual, Educación o Empresas, con licencias, con cupón, con transferencia si tienen Net-30, ven su facturación, piden reembolso y desactivan la renovación. Para todos los demás el botón sigue siendo "Avisarme cuando pueda comprar". Los clientes de preventa no piloto ya están importados (sección 5) y ven su suscripción anual en "Facturación".

**Incluye.** F8.1, F8.3, F8.4 (con selector de licencias hasta el tope configurable y transferencia por beneficio), F8.5, F8.6 (con lo que diga A-02), F8.7 con aprobación manual de la línea educativa; NOT.F; precio con y sin impuestos en el checkout (D48); los contratos corregidos de H3-09.

**Salida técnica**: F8.1 a F8.7 con trazabilidad verde; checkout con 25 y 200 licencias y precio fundador (50 % sobre todas); 1.001 licencias → "Hablar con ventas"; al menos 2 compras internas por la interfaz con cobro real y factura C real.

### R5 — Cobro en pesos: apertura y operación (desde S75 · D-AC = 5-jun-2028)

**Qué es.** R5 ya no construye: **abre**. El primer día se corre `checkout:open-ars` (sección 5) y desde ahí, en Argentina, cualquiera compra Completo en pesos; la lista de espera ARS recibe "Ya puedes comprar Completo"; los pilotos reciben la fecha exacta de fin de su beneficio; las ventas de preventa de pilotos se importan con su cobertura.

**Criterio de entrada de D-AC.** R4c con su salida técnica; salida de la sombra (sección 5); salida de los cobros reales internos; O4 en producción; respuestas de C y A marcadas "R4c"; intrusión sin críticos; aviso fundador enviado (S66).

**Salida técnica** (se mide a D-AC + 30 días = 5-jul-2028): conciliación con 0 diferencias 30 días seguidos con clientes reales; 0 comprobantes en `PENDING` > 6 h sin alerta; cobertura de decisiones de cobro al 100 % (P-54); 0 cobros duplicados a clientes importados de la preventa.

**Salida de valor** (no traba nada; H3-01, H3-18):
- A D-AC + 30 días: ≥ 20 suscripciones pagas de clientes externos.
- A D-FB + 30 días (4-ago-2028): ≥ 50 % de los pilotos activos suscriptos (o con preventa) al precio fundador. Es la medición que la iteración 3 metía en la salida de R5 y la volvía circular.
- Instituciones: ≥ 1 **orden de compra o factura emitida** con ≥ 5 licencias por Net-30 (no "pagada"; la venta institucional ya empezó en la preventa).

### R5b — Cobro en dólares (carril S75–S82; apertura ≥ S83 · 31-jul-2028)

Igual que la iteración 3, ahora con todo lo de Paddle que salió de B2: `PaddleBillingEngine` y su suite contra sandbox, S12, `wsfexv1` y factura E por liquidación (C-02), conciliación de liquidaciones, una semana de sombra con el sandbox de Paddle **en el entorno `shadow`**. Condicionado a S4. Si S4 falla, la lista USD sigue abierta y R6 no espera.

### R6 (S75–S80) y R7 (S81–S84)

Iguales que la iteración 3. R6 suma: al dividir Completo, el cupón fundador sigue a los pilotos (`eligiblePlanCodes` incluye sucesores) y la preventa importada renueva en el plan sucesor según D-020.

---

## 5. Carril paralelo de cobro

### Bloques del carril, con capacidad

Capacidad planificada del carril: **5,6 puntos por semana** (7 nominales menos 20 % de margen; sección 14).

| Bloque | Semanas | Fechas | Puntos | Qué entrega | Pantalla o demo |
|---|---|---|---|---|---|
| **B0 — Trámites y spikes** | S-4 a S11 | 7-dic-2026 → 21-mar-2027 | — (los hace Gabriel) | P0.7 arranca, pedido de "Pagos automáticos", alta en Paddle y pregunta escrita (S4), certificado de homologación de ARCA y spike S2, spike S3, spike S11 | Comprobante C de homologación desde un script |
| **K1 — O0 + C17 mínimo** | S7–S11 | 15-feb → 21-mar-2027 | ~28 | CLI auditada, tablas de precios, seed, IPC `DRY_RUN` | Historial de precios por CLI; informe mensual del IPC |
| **K2 — Pilotos y preventa** | S12–S19 | 22-mar → 16-may-2027 | ~38 | S12–S14: `pilotOrganization`, `coupon`, `couponCode`, `pilot:enroll`. S15–S19: `price:publish`, `prepaidSale`, comandos `presale:*`, grant `PREPAID`, página de preventa, botón de arrepentimiento y baja | Una venta de preventa de punta a punta en staging |
| **K3 — B1, modelo de cobro** | S20–S35 | 17-may → 5-sep-2027 | ~86 | Resto de C17; `subscription` (sin `mode`), `invoice` con `origin`, licencias, prorrateo, `priceChangeNotice` con D-027 + P-85, cupones con `discount` y `endedReason`, registro de decisiones con su test, **`presale:import`** probado en staging | Suscripción de prueba con 10 licencias y precio fundador; reloj adelantado; importación de 5 ventas de preventa sin cobro doble |
| **K4 — B2, solo ARS** | S36–S55 (incluye el receso) | 6-sep-2027 → 23-ene-2028 | ~100 | `InHouseBillingEngine`, Mercado Pago en **un** modo (`PREAPPROVAL` o "Pagos automáticos" si está aprobado), `BankTransferGateway` con retenciones (D50), `ArcaInvoiceIssuer` factura C por `wsfev1`, conciliación diaria contra sandbox, F8.13 verde, O4 en staging, **ensayo trimestral de IPC en staging**, `educationVerification` manual | Compra en sandbox de punta a punta; institución Net-30; dos trimestres simulados |
| **K5 — O3a** | S56–S63 | 24-ene → 19-mar-2028 | ~34 | Consola web para el lanzamiento | Pantallas de precios, pilotos y preventa |
| **K6 — Sombra, cobros internos y salida** | S64–S74 | 20-mar → 4-jun-2028 | ~50 + operación | Entorno `shadow` (S65–S72), cobros reales internos (desde S65), aviso fundador (S66), O3b, O4 en producción, importación de la preventa no piloto (S70), `checkout:open-ars` | Reporte diario de sombra; conciliación real de los cobros internos |
| **B3 — Salida** | D-AC | 5-jun-2028 | — | `checkout:open-ars` | R5 |
| **R5b** | S75–S82 | 5-jun → 30-jul-2028 | ~40 | USD | R5b |

**Recalibración del carril**: en **S27** (mitad de K3) se compara lo construido con lo planificado en puntos. Si la velocidad medida es menor al 85 % de la nominal, se decide entre (a) reforzar el carril con una persona de la célula durante K4, o (b) correr D-AC. Nunca se recortan la sombra ni los cobros internos.

---

### Preventa (P-83, P-84): la rebanada mínima

**Qué es.** Una venta de **un año de Completo pagado por adelantado**, en pesos, solo en Argentina, fuera del motor de cobro, con factura C emitida a mano en un **punto de venta exclusivo** y registrada en la CLI auditada. Valida que pagan con plata real casi un año antes de D-AC y da caja. El motor no se apura: cuando existe, absorbe estas ventas sin cobrarlas de nuevo.

**Para quién y a qué precio.**

| Cliente | Precio | Cobertura | Límite |
|---|---|---|---|
| **Organización piloto** (inscripta con `pilot:enroll` antes de D-LA; tope 50) | **50 % del precio anual vigente** de su línea, por licencia, sobre **todas** sus licencias (P-84). Es el cupón fundador; no se suma otro descuento (D-009) | Recomendado: **empieza en D-FB** y dura 12 meses (pregunta 1). Mientras tanto sigue con su beneficio gratis de piloto | Opcional: quien no prepaga conserva igual el precio fundador y lo gratis hasta D-FB (P-84) |
| **Institución no piloto** | Precio anual vigente menos el **descuento de preventa** (pregunta 2; recomendado 20 % solo el primer año) | Desde el pago, o desde una fecha acordada no más de 60 días después (por ejemplo, el inicio del cuatrimestre) | Tope operativo de 20 ventas no piloto (configurable) |

"Precio anual vigente" = la versión `EFFECTIVE` del `price` (`COMPLETE`, línea, `ARS`, `YEAR`) el día del presupuesto. El año queda **congelado** (P-73): no hay ajuste por IPC dentro de la cobertura.

**Flujo, paso a paso.**

1. **Página de preventa** `/preventa` (sin indexar, se comparte por link): qué incluye Completo **hoy** (la grilla vigente, P-70), precio anual por licencia **con y sin impuestos nacionales** (Res. SIC 4/2025, C-08 y A-04), condiciones (cobertura, precio fundador, qué pasa al renovar, ajuste por IPC en la renovación, arrepentimiento y reembolso), y un formulario "Quiero sumarme" (organización, CUIT o DNI, condición frente al IVA, línea, licencias, email). El formulario manda un email al buzón de operación; no crea tablas.
2. **Presupuesto**: `presale:quote --org --line --seats [--coverage-start]` crea una `prepaidSale` en `QUOTED` con la `priceVersionId` del día, el cupón aplicable (fundador o de preventa), las líneas y el total, calculados por `PresaleQuoteCalculator` con `Money`, HALF_UP por línea (P-53). Validez: 7 días. La vista previa muestra si la organización es piloto, cuántos lugares de preventa no piloto quedan y la cobertura.
3. **Cobro**: Gabriel genera a mano en Mercado Pago un **link de pago** de pago único por el monto exacto, con la referencia corta de la venta, o manda los datos de transferencia.
4. **Registro del pago**: `presale:record-payment --sale --method MP_LINK|BANK_TRANSFER --ref --amount --paid-on [--withholding-amount --withholding-type --certificate]` pasa la venta a `PAID`. Valida: referencia única, monto neto + retenciones = total del presupuesto, presupuesto vigente.
5. **Factura**: Gabriel emite la **factura C** en "Comprobantes en línea" de ARCA en el **punto de venta de preventa** y la registra con `presale:record-invoice --sale --pos --number --cae --cae-due --pdf`, que pasa la venta a `INVOICED` y guarda el PDF en `BlobStorage`. Valida que el punto de venta sea `sellerFiscalProfile.manualPointOfSale` (nunca el del motor) y que (punto de venta, tipo, número) no se repita.
6. **Acceso**: para una institución no piloto, el mismo comando crea el `organizationGrant` "equivalente a Completo" con `source = PREPAID`, `sourceRef = prepaidSaleId`, `startsAt` = inicio de cobertura, `endsAt` = fin. Para un piloto no cambia nada hasta D-AC: su beneficio sigue sin fin. En "Configuración → Plan" se ve "Completo pago hasta {fecha}" o, para un piloto, "Tu año pago empieza cuando termine tu acceso de piloto".
7. **Confirmación**: email desde operación con la factura (plantilla fija, no una clave de notificaciones nueva).
8. **Arrepentimiento, baja y reembolso**: en "Configuración → Plan" hay un botón "Arrepentimiento o baja" que crea una solicitud en el buzón de operación (alcance según A-03 y A-18). `presale:refund --sale --reason` registra la devolución hecha a mano (Mercado Pago o transferencia) y la **nota de crédito C** emitida a mano en el mismo punto de venta; pasa la venta a `REFUNDED` y cierra el grant.
9. **Control semanal**: `presale:report` lista ventas por estado y totales por mes (para el tope del monotributo, C-01 y C-15); Gabriel lo coteja con el reporte de Mercado Pago y el extracto bancario. Sin conciliación automática.
10. **Migración al motor** (detalle abajo).

**Qué se construye (K2, ~24 puntos de los 38).** Página `/preventa`; tabla `prepaidSale`; `PresaleQuoteCalculator`; comandos `presale:quote`, `presale:record-payment`, `presale:record-invoice`, `presale:refund`, `presale:list`, `presale:report`, todos con vista previa, motivo, TOTP y auditoría; `organizationGrant.source/sourceRef`; botón "Arrepentimiento o baja"; `sellerFiscalProfile.manualPointOfSale`; `price:publish`. En K3: `presale:import`.

**Qué NO se construye.** Checkout web; integración con la API o los webhooks de Mercado Pago (el link se crea a mano); emisión por web services (la factura se hace a mano en ARCA); planes mensuales; USD; renovación automática (la hace el motor después de importar); prorrateo automático (licencias extra: otra `prepaidSale` con la misma fecha de fin, monto por día con el VO `ProrationFraction`, presupuestado por CLI); dunning (es prepago); conciliación automática; notificaciones por la plataforma; pantalla web (hasta O3a, que solo la muestra en lectura); métricas en la consola (hasta O3a).

**Migración al motor sin cobrar dos veces (`presale:import`, D54).**
- **Cuándo**: se prueba en staging en K3 con copias de las ventas reales. En producción: las ventas **no piloto** se importan en **S70** (inicio de R4c, cuando el motor ya cobra de verdad a las cuentas internas); las de **pilotos**, dentro de `checkout:open-ars` en D-AC, porque recién ahí se conoce D-FB, que es el inicio de su cobertura.
- **Qué crea, en una transacción por venta**: una `subscription` `ACTIVE`, `interval = YEAR`, `engine = IN_HOUSE`, sin medio de pago guardado, `contractedPriceVersionId` = la versión del presupuesto, `currentPeriodStart/End` = cobertura; un `discount` (cupón fundador `FOREVER` o de preventa `ONCE`, este último ya consumido); una `invoice` `PAID` con `origin = PREPAID_IMPORT`, número propio `PRE-{pv}-{número}` (no consume `invoiceNumberSequence`), sus líneas con `priceVersionId` y **el `chargeKey` del período cubierto**; un `fiscalDocument` `AUTHORIZED` con el punto de venta, número y CAE de la factura manual (no consume `fiscalSequence`, que es del punto de venta del motor); y cierra el grant `PREPAID` en el mismo instante en que empieza a valer la suscripción. La venta pasa a `IMPORTED` con `importedSubscriptionId`.
- **Por qué no hay cobro doble**: (1) la venta importada no se vuelve a importar (estado `IMPORTED`, test de idempotencia); (2) el job de renovación del período cubierto choca con el índice único de `chargeKey` y no genera factura; (3) la primera factura del motor es la de **la renovación al fin de la cobertura**.
- **Renovación**: 30, 7 y 1 día antes del fin de la cobertura, aviso "Agrega un medio de pago para renovar" (o el beneficio Net-30 para instituciones, D49). El precio es el **vigente en ese momento** según D-027 (aviso ≥ 30 días antes; con 12 meses pagos, P-85 se cumple). El precio fundador sigue siendo el 50 % de ese precio vigente (P-84). Si llega el fin de la cobertura sin medio de pago, corre el ciclo normal de cobro fallido; si termina en `EXPIRED`, el piloto **pierde el precio fundador en el acto** (P-84; redacción a confirmar en A-11).
- **Cómo se respeta el IPC después de 3 meses**: dentro de la cobertura no hay ajuste (anual congelado). El primer precio nuevo llega en la renovación. Para cualquier suscripción del motor, mensual incluida, la resolución de la renovación exige además que el período empiece **≥ 3 meses después del inicio del primer período pago** (D58).

**Criterios de aceptación de la preventa** (van a la mini-spec de P0.6).

| # | Dado | Cuando | Entonces |
|---|---|---|---|
| PV-01 | Piloto con 30 licencias; anual Educación vigente 120.000,00 por licencia | `presale:quote` | `RECURRING` 3.600.000,00, `COUPON` "Precio fundador −50 %" −1.800.000,00, total **1.800.000,00**; cobertura "desde el fin de tu acceso de piloto" |
| PV-02 | Institución no piloto, 25 licencias, descuento de preventa 20 % | `presale:quote` | 3.000.000,00 − 600.000,00 = **2.400.000,00**; cobertura desde el pago |
| PV-03 | Ya hay 20 ventas no piloto pagadas | `presale:quote` de otra no piloto | 409 `PRESALE_LIMIT_REACHED` |
| PV-04 | Presupuesto de hace 8 días | `presale:record-payment` | 409 `PRESALE_QUOTE_EXPIRED` |
| PV-05 | Pago neto 2.352.000,00 + retención 48.000,00 sobre 2.400.000,00 | `presale:record-payment` | `PAID`; la retención queda con tipo y certificado |
| PV-06 | Referencia de pago ya usada | `presale:record-payment` | 409 `PRESALE_PAYMENT_DUPLICATED` |
| PV-07 | Factura con el punto de venta del motor | `presale:record-invoice` | 422 `PRESALE_WRONG_POINT_OF_SALE` |
| PV-08 | Venta `INVOICED` no piloto | — | Grant `PREPAID` con `sourceRef`; "Completo pago hasta {fecha}" en la app |
| PV-09 | Reembolso dentro de los 10 días | `presale:refund` | `REFUNDED`, grant cerrado, NC C registrada |
| PV-10 | Venta no piloto `INVOICED` | `presale:import` dos veces | Una sola suscripción, una sola factura `PREPAID_IMPORT`, un solo `fiscalDocument`; `invoiceNumberSequence` y `fiscalSequence` sin cambios |
| PV-11 | Venta importada, reloj al fin de la cobertura − 1 día | Corre el job de renovación | 0 facturas generadas para el período cubierto; aviso de medio de pago enviado a 30, 7 y 1 día |
| PV-12 | Piloto con venta pagada | `checkout:open-ars` | Cobertura = [D-FB, D-FB + 12 meses); el aviso "tu acceso termina" no se le envía |
| PV-13 | Cada venta importada en staging | `InvoiceComposer` en modo cálculo con los mismos datos | Mismo total que `PresaleQuoteCalculator` (prueba que los dos cálculos coinciden) |
| PV-14 | 3 ventas pagadas en julio | `presale:report --month 2027-07` | Total facturado del mes, para la alerta del monotributo |

**Riesgos y cómo se acotan.** Dos caminos de emisión (contra P-60): el manual vive en otro punto de venta, con tope de ventas, solo anual y con importación probada (D53, D54). Prepago de un año que empieza tarde para pilotos: A-18 lo revisa antes de abrir. Facturar un año entero de golpe acerca el tope del monotributo: C-01 y C-15 antes de S20, y `presale:report` alimenta la alerta.

---

### Entorno de sombra (H3-03, D51)

**Qué es.** Un despliegue `shadow` con la **misma imagen y versión** que producción, su propia base `tribu_shadow`, su propia cola y adapters elegidos por variable de entorno (C18): `PAYMENT_GATEWAY=fake-approving` (aprueba y simula una liquidación a 18 días con comisión y retención configurables, y puede rechazar a organizaciones marcadas para ensayar el dunning), `INVOICE_ISSUER=arca-homologacion`, `MAILER=ops-mailbox`, `WEB_PUSH=disabled`, `CLOCK=system`. Tiene su propia consola de staff detrás del mismo login con 2FA.

**Datos.** `shadow:sync` corre una vez por día **en un solo sentido**: un job de producción genera un export firmado (organizaciones piloto y de preventa, `billingProfile`, cantidad de licencias en uso, `price`, `priceVersion`, `priceAdjustmentRule`, códigos fundador, ventas de preventa) en `BlobStorage`; el entorno `shadow` lo lee y aplica las diferencias (alta de una organización, cambio de licencias, versión de precio nueva). **Producción nunca lee nada de `shadow`**. Spike S14.

**Qué ejercita (S65–S72, 27-mar → 21-may-2028).** Una suscripción por piloto a Completo con su precio y su cupón fundador; algunas mensuales y algunas anuales; altas y bajas de licencias con prorrateo según los cambios reales; las ventas de preventa importadas; avisos de cambio de precio si producción publica una versión; el caso negativo de P-85 (ninguna renovación con precio nuevo antes de 3 meses pagos); un dunning completo en una organización marcada, que termina el descuento fundador (P-84); comprobantes C en homologación.

**Por qué resuelve H3-03.** No hay `subscription.mode` ni filas de sombra en producción: la numeración de facturas, `fiscalSequence`, el MRR, la conciliación y las exportaciones de producción no se tocan. El índice único de suscripciones vivas no necesita distinguir modos (H3-15). Y P-7 se cumple tal cual: el adapter lo elige la variable de entorno.

**Salida de la sombra (= parte del criterio de entrada de D-AC).** Dentro de una ventana de 8 semanas, **30 días seguidos** sin diferencias entre: cada factura de sombra y sus invariantes (suma de líneas = total; `priceVersionId` presente; cupón fundador = 50 % del subtotal; un `chargeKey` por período; comprobante de homologación con el mismo total), más una muestra semanal de 10 facturas recalculadas a mano por Gabriel o el contador; 100 % de comprobantes de homologación autorizados; 0 alertas sin resolver; ≥ 1 renovación con precio nuevo **solo** si pasaron 30 días del aviso y 3 meses pagos (si no se dio el caso, queda probado en staging); en producción, `count(invoice)` y `count(fiscalDocument)` no cambian por la sombra. Si hay una diferencia, la ventana puede **estirarse hasta 2 semanas** (S73–S74) sin mover D-AC; más que eso, se corre D-AC. Al abrir el checkout, el entorno se apaga y su base se guarda 90 días.

### Cobros reales internos (H3-04, D52)

**Qué son.** Entre 3 y 5 organizaciones con `accountKind = INTERNAL` (la de Tribu y 2 a 4 amigas que aceptan por escrito) compran Completo **de verdad** en producción: tarjeta real, Mercado Pago de producción, **factura C real** por web services en el punto de venta del motor. Hasta que R4c tenga la interfaz, se crean con `subscription:create-internal`, que devuelve el link de Mercado Pago para registrar la tarjeta; desde R4c, por el checkout real. Tienen el beneficio `billing.checkout_early_access`, que les habilita la compra aunque Completo siga en `WAITLIST`.

**Qué prueban.** Lo que la sombra no puede: la liquidación real a 18 días, la comisión y las retenciones (SIRTAC, IIBB) que descuenta Mercado Pago, la numeración real de ARCA, un **reembolso con NC C real** y una **transferencia** registrada a mano con el beneficio Net-30.

**Criterio de entrada (S65)**, que antes era de R5: P0.7 completo, certificado de producción de ARCA y punto de venta de web services, credenciales de producción de Mercado Pago, "Pagos automáticos" aprobado o `PREAPPROVAL` en verde, C-14 respondida.

**Salida (parte del criterio de entrada de D-AC).** Cada organización con **2 ciclos** (alta y una renovación) y 0 diferencias en la conciliación diaria contra el reporte de liquidaciones de Mercado Pago y contra `FECompConsultar` de ARCA; un reembolso conciliado con su NC C; numeración fiscal sin huecos. Calendario: altas 27-mar-2028, renovaciones 27-abr, liquidación de la renovación ~15-may; una segunda renovación el 27-may queda como margen.

**Métricas.** Las cuentas internas no entran en MRR, conversión ni "suscripciones pagas" de la consola (D52); aparecen aparte como "internas". Después de D-AC se pueden cancelar o reembolsar.

### Ensayo de ajuste por IPC (rediseñado)

1. **Staging, en K4** (S46–S51): igual que la iteración 3 (dos trimestres simulados con `OffsetClock`, aviso, renovación ≥ 30 días, anual congelado, fundador proporcional, MRR = impacto previsto), **más P-85**: una mensual dada de alta un mes antes del ajuste no cambia de precio hasta su cuarta renovación.
2. **Producción, lista sin suscriptores, en R4a** (S58–S63): la regla calcula en `DRY_RUN` con el IPC real y Gabriel publica la versión `MANUAL` con aprobación. No hay suscriptores del motor; las ventas de preventa están congeladas.
3. **Sombra** (S65–S72): si producción publica una versión, los avisos y las renovaciones corren en `shadow` con datos reales; el caso negativo de P-85 se verifica siempre.

Ningún ensayo toca un precio que se haya prometido como monto: desde P-84 la promesa es "50 % del precio vigente".

### Aviso fundador y fin del beneficio (H3-01, H3-02, H3-20)

**Paso 1 — Condiciones desde el principio.** El acuerdo de piloto (A-19) y la página de preventa ya dicen: "Como piloto fundador, pagarás el **50 % del precio vigente** de Completo por todas tus licencias mientras sigas suscripto. Lo pierdes si das de baja la suscripción o si vence por pagos rechazados".

**Paso 2 — Aviso fundador** (`plan.pilot_founder_offer`), **S66 · 3-abr-2028** (2 semanas después de D-LA, 9 semanas antes de D-AC): "Tu acceso de piloto a Completo termina **30 días después de que abramos la compra en pesos**, y nunca antes del {aviso + 60 días}. Te avisamos la fecha exacta ese día. Desde entonces pagas el 50 % del precio vigente, hoy {monto de referencia} por licencia por mes, más los ajustes trimestrales por IPC previstos en los Términos". El monto es una **referencia**, no una promesa (P-84). Lo envía `pilot:send-founder-notice`, que registra `founderNoticeSentAt` por piloto. Con este aviso, P-82 ("60 días antes del primer cobro") se cumple con margen: el primer cobro posible a un piloto es D-FB = 5-jul-2028, 93 días después.

**Paso 3 — Fecha exacta en D-AC.** `checkout:open-ars` calcula para cada piloto `benefitEndsAt = max(checkoutOpenedAt + 30 días, founderNoticeSentAt + 60 días)`, le pone ese `endsAt` al beneficio y envía `plan.pilot_benefit_end_date` ("Tu acceso de piloto termina el {fecha}"), salvo a quien tiene preventa (PV-12). Recordatorios de 7 y 1 día con los avisos de fin de beneficio. `pilot:extend-benefit` solo extiende.

**Por qué ya no es circular.** D-AC depende de criterios técnicos (R4c, sombra, cobros internos, trámites); D-FB depende de D-AC; la conversión de pilotos se mide en D-FB + 30 días y no traba nada.

### Apertura del checkout (`checkout:open-ars`, D55)

Un solo comando con vista previa, motivo y TOTP, idempotente:
1. Verifica las condiciones de entrada (salida de sombra y de cobros internos registradas, respuestas marcadas, O4 en producción) y se niega si falta alguna.
2. `PlanPurchasability` para ARS pasa de `WAITLIST` a `SELF_SERVE`; registra `checkoutOpenedAt`.
3. Calcula y fija D-FB de cada piloto; importa las ventas de preventa de pilotos con cobertura desde D-FB.
4. Encola `plan.purchase_available` para la lista de espera con moneda ARS, y `plan.pilot_benefit_end_date` para los pilotos sin preventa.
5. Pone las reglas trimestrales de IPC en `ON` (D59).
6. Deja anotado que el entorno `shadow` se apaga (paso manual aparte).

---

## 6. Spikes tempranos

Iguales que la iteración 3, con estos cambios:

| # | Spike | Cuándo | Cambio |
|---|---|---|---|
| S4 | Paddle con vendedor argentino | Alta S-4; fecha límite S23 (13-jun-2027) | Ya no está en el camino crítico: solo decide R5b |
| S12 | Paddle: un *price* por `priceVersion` | **R5b** (S75) | Sale de B2 (H3-11) |
| **S13** | **Link de pago de Mercado Pago para la preventa**: comisión y plazo de acreditación por opción, comprobante del pago, reporte que sirva para el control semanal, límite de monto | S16 (medio día) | Nuevo |
| **S14** | **Export firmado de producción para `shadow:sync`**: tamaño, frecuencia, firma, qué tablas, cómo se aplican las diferencias sin escribir en producción | K4, S48 (1 día) | Nuevo |
| **S15** | **ARCA: punto de venta "Factura en línea" y punto de venta de web services en el mismo CUIT** monotributista; numeración independiente; consulta de comprobantes manuales por `FECompConsultar` para validar la importación | S14 (medio día) | Nuevo; se cruza con C-16 |

---

## 7. Migraciones por release

Cambios respecto de la iteración 3 (el resto sigue igual):

| Release | Tablas que nacen o cambian | Notas |
|---|---|---|
| R0b | `price`, `priceVersion`, `priceVersionStatusChange`, `priceAdjustmentRule` (con `mode`), `priceIndexValue`, **`priceAdjustmentEvaluation`** (nueva) | Seed igual. Las tablas nacen con su forma final aunque la máquina de estados llegue en B1 |
| R1a | `pilotOrganization` (con `enrolledAt`, `founderNoticeSentAt null`, `benefitEndsAt null`), `coupon`, `couponCode` | El tope y el corte se validan en el comando, no con un `check` (dependen de D-LA) |
| K2 (despliega con R1b) | **`prepaidSale`**; `organizationGrant += source, sourceRef`; `sellerFiscalProfile += manualPointOfSale` | `sellerFiscalProfile` se adelanta de B1 a K2 porque la preventa necesita la condición fiscal y el punto de venta manual |
| K3 (despliega con R2a–R2b) | `subscription` **sin `mode`**, con `endedReason` sin `SHADOW_ENDED`; `invoice += origin` (`ENGINE` \| `PREPAID_IMPORT`); `discount += endedReason`; `organization += accountKind` (`CUSTOMER` \| `INTERNAL`); el resto igual que B1 de la iteración 3 | Vacías en producción hasta S65 (cobros internos) |
| K4 (despliega con R3b–P2) | `fiscalDocument`, `fiscalSequence`, `arcaAccessTicket`, `reconciliationRun`, `reconciliationDiscrepancy`, `educationVerification` | `paddlePayout` pasa a R5b; `educationDomain` a post-MVP |
| Entorno `shadow` | Las mismas migraciones que producción, en su propia base | Ninguna tabla exclusiva |
| R4b | `purchaseWaitlistEntry`, registro de prueba usada por persona, `planAccessLink` | Igual |
| R5b | `paddlePayout` | — |

---

## 8. Lo que faltaba en el plan, ubicado

Se mantiene la tabla de las iteraciones 2 y 3, con estos agregados:

| Tema | Qué se suma | Dónde |
|---|---|---|
| **Caja antes del motor** | Preventa desde S24; control semanal manual; total facturado por mes para el tope del monotributo | Sección 5 |
| **Calendario académico** | S1 fijado en un supuesto con fecha y chequeado contra el año lectivo argentino (sección 14) | Sección 14 |
| **Receso** | 2 semanas de receso del equipo en S52–S53 | Sección 4 |
| **Responsables externos** | Contador, abogado, alta fiscal y persona del carril con fecha y plan B | P0.7, P0.8 |
| **Métricas limpias** | Cuentas internas y preventa separadas del MRR; nada simulado en producción | D51, D52 |
| **Validación del Gratis** | Grupo de invitados en Gratis desde R2a | R2a |

---

## 9. Mapa de dependencias

```mermaid
flowchart TB
  P0[P0 + P0.6 specs + P0.7 alta fiscal + P0.8 contrataciones]
  R0a[R0a Unión por código S1-S6] --> R0b[R0b hito interno S7-S11]
  P0 --> R0b
  R0b --> R1a[R1a Primera clase S12-S17] --> R1b[R1b Identidad S18-S23]
  R1b --> R2a[R2a Quiz y resultados S24-S29] --> R2b[R2b Exportar y datos S30-S35]
  R2b --> R3a[R3a Primera evaluación S36-S41] --> R3b[R3b Evaluaciones completas S42-S47]
  R3b --> P1[P1 S48-S51] --> P2[P2 S54-S57]
  P2 --> R4a[R4a Biblioteca S58-S63] --> R4b[R4b Lanzamiento D-LA S64]
  R4b --> R4c[R4c Checkout en pesos S70-S74]
  R4c --> AC((D-AC S75 inicio de R5))
  AC --> R6[R6 S75-S80] --> R7[R7 S81-S84]
  AC --> R5b[R5b USD carril]

  K1[K1 O0 + C17 mínimo] --> K2[K2 pilotos + preventa]
  R0b --> K1
  K2 --> PV((D-PV S24 preventa))
  P0 --> PV
  R1b --> PV
  K2 --> K3[K3 B1 modelo + import] --> K4[K4 B2 solo ARS] --> K5[K5 O3a]
  K5 --> R4b
  K4 --> SH[Sombra en entorno aparte S65-S72]
  K4 --> CI[Cobros reales internos desde S65]
  SH --> AC
  CI --> AC
  AV[Aviso fundador S66] --> FB((D-FB = max AC+30, aviso+60))
  AC --> FB
  AC --> PC((D-PC)) --> PA((D-PA S77))

  S4{{S4 Paddle}} --> R5b
  S6{{S6 cuentas institucionales}} --> R3a
  S11{{S11 INDEC}} --> K1
  S13{{S13 link de pago}} --> PV
  S14{{S14 export para sombra}} --> SH
  S15{{S15 dos puntos de venta}} --> PV
```

Lectura: flechas llenas = "no puede empezar (o salir) sin". Los círculos son hitos con nombre. Las salidas de valor no aparecen: por el principio 14 no traban ninguna flecha.

---

## 10. Construir pensando en lo que viene

D1 a D50 siguen vigentes con estas correcciones:
- **D43 reemplazada por D55** (fin del beneficio anclado a `checkoutOpenedAt`).
- **D44 reemplazada por D51** (sombra en entorno aparte; `subscription.mode` no existe).
- **D35 a D38**: sin cambios. **D46** convive con P-86 (un aviso).

Nuevas:

| # | Decisión temprana | Release | Lo necesita | Qué evita |
|---|---|---|---|---|
| D51 | Sombra = **entorno `shadow`** con adapters por variable de entorno y `shadow:sync` de un solo sentido | K4 (S14), K6 | D-AC | Filas, numeración y comprobantes simulados en producción (H3-03) |
| D52 | `organization.accountKind` (`CUSTOMER` \| `INTERNAL`) + beneficio `billing.checkout_early_access`; las internas no entran en métricas comerciales | K3 | Cobros internos, R4c, O4 | Que la prueba real ensucie MRR y conversión (H3-04) |
| D53 | `prepaidSale` + **punto de venta manual exclusivo** (`sellerFiscalProfile.manualPointOfSale`); el motor nunca emite ahí | K2 | Preventa, importación | Dos caminos de emisión que choquen en `fiscalSequence` |
| D54 | Importación idempotente: `invoice.origin = PREPAID_IMPORT`, número propio, `chargeKey` del período cubierto, `fiscalDocument` importado | K3 | S70, D-AC | Cobrar dos veces a quien prepagó |
| D55 | `checkoutOpenedAt` como evento; D-FB = `max(checkoutOpenedAt + 30 días, founderNoticeSentAt + 60 días)`, solo extensible | K6 | R5 | La circularidad de H3-01 |
| D56 | `pilot:enroll` con corte en D-LA y tope 50 (P-84); 409 `PILOT_ENROLLMENT_CLOSED` | R1a | R4b | Un 50 % de por vida sin control (H3-17) |
| D57 | `discount.endedReason` (`SUBSCRIPTION_CANCELLED` \| `SUBSCRIPTION_EXPIRED` \| …): el fundador termina en el acto con baja voluntaria o con `EXPIRED` | K3 | R5 | Reconstruir a mano por qué alguien perdió el precio |
| D58 | Primer cambio de precio de una suscripción solo en una renovación que empiece ≥ 3 meses después del inicio de su primer período pago, además de ≥ 30 días después del aviso (P-85) | K3 | R5 | Que el primer cobro y un aumento lleguen juntos (H3-16) |
| D59 | Reglas de IPC sobre **trimestres calendario** (ene/abr/jul/oct), en `DRY_RUN` hasta D-AC y en `ON` desde D-AC; ajustes de lista manuales antes | K1, D-AC | R5 | Que el público vea cambiar el precio en la semana del lanzamiento (H3-02, H3-16) |
| D60 | `organizationGrant.source` + `sourceRef` | K2 | Preventa, pilotos, pruebas | Grants sin trazabilidad de su origen |
| D61 | Contratos con `PlanCode` string, `requiredPlan` nullable y licencias hasta un tope configurable (1.000) | P0.6, R0a | R4c | Que la primera institución no pueda comprar 25 licencias (H3-09) |

---

## 11. Resolución de hallazgos

### Hallazgos de la revisión crítica de la iteración 3

| H3-xx | Severidad | Cómo se resolvió |
|---|---|---|
| H3-01 | Bloqueante | **Resuelto.** Apertura (D-AC, `checkoutOpenedAt`) separada de salida; D-FB = `max(D-AC + 30 días, aviso + 60 días)` (D55); la conversión de pilotos es salida **de valor** medida en D-FB + 30 días y no traba nada. Una sola fecha con nombre por hito (sección 4) |
| H3-02 | Bloqueante | **Resuelto.** P-84: se promete "50 % del precio vigente", nunca un monto. Las reglas quedan en `DRY_RUN` hasta D-AC y el ajuste de lista previo se hace en R4a, antes del aviso (S66). El ensayo de la sombra ocurre en otro entorno y no toca precios públicos (D59, sección 5) |
| H3-03 | Bloqueante | **Resuelto** con la variante "entorno aparte": sombra en `shadow` con base, cola y adapters propios elegidos por variable de entorno (P-7, C18, D51). Producción no tiene `mode` ni filas simuladas; numeración, comprobantes y MRR quedan limpios por construcción; criterio "en producción `count(invoice)` no cambia por la sombra" |
| H3-04 | Alta | **Resuelto.** Cobros reales internos desde S65 con tarjeta, Mercado Pago y ARCA de producción, reembolso con NC C real y transferencia (D52). Certificado y credenciales de producción pasan a ser criterio de entrada de esos cobros, no de R5. H-12 vuelve a quedar cerrado |
| H3-05 | Alta | **Resuelto.** Camino crítico recalculado por separado para célula y carril (sección 5). La variante con segunda célula adelanta D-AC 8 semanas **solo** porque además se lleva la consola web O3a; si el carril no llega, solo adelanta producto |
| H3-06 | Alta | **Resuelto.** Hitos con nombre (D-AC, D-PC, D-PA). Lo de cara al cliente se construye en **R4c**, antes de abrir; D-AC es el primer día de R5. D-PA = D-PC + 18 días |
| H3-07 | Alta | **Resuelto.** Unidad = puntos S/M/L; 1 semana de margen por release; receso explícito; capacidad del carril con 15 % para trámites y 20 % de margen; recalibración en R0a, R1a, R2a y en S27 para el carril; persona del carril y horas de Gabriel en P0.8 (sección 14) |
| H3-08 | Alta | **Resuelto.** Salida técnica (destraba) y salida de valor (informa) en cada release (principio 14). S1 fijado como supuesto (4-ene-2027) y chequeado contra el calendario académico (sección 14) |
| H3-09 | Alta | **Resuelto en el plan, pendiente en la spec**: D61 y sección 12 (`PlanCode` string, `requiredPlan` nullable, licencias hasta 1.000, criterios con 25, 200 y 1.001) |
| H3-10 | Alta | **Resuelto.** P0.6: los cambios de la sección 12 que tocan tablas de cada release se aplican antes de empezarlo, con fechas; mini-spec de `pilotOrganization` y de la preventa antes del 19-mar-2027 |
| H3-11 | Alta | **Resuelto.** B2 (K4) solo con el camino ARS; Paddle, S12, `wsfexv1`, factura E y el segundo modo de Mercado Pago a R5b; verificación educativa automática a post-MVP. Puerto, suite y columna `engine` sin cambios |
| H3-12 | Alta | **Resuelto.** P0.7 (alta fiscal) y P0.8 (contrataciones al 18-dic-2026) con plan B; checklist de alta fiscal; plan B de P0.2 (plantillas + acuerdo de piloto) y de A-08 (docentes a título individual o convenio marco) |
| H3-13 | Media | **Resuelto.** C17 adelgazado: en R0b solo tablas, seed, IPC y `DRY_RUN`; publicación directa en K2; máquina de estados y comandos en B1 |
| H3-14 | Media | **Resuelto.** R0b pasa a hito interno; métricas de valor en R2b, R3b y R4a; grupo en Gratis desde R2a |
| H3-15 | Media | **Resuelto.** Ventana de 8 semanas con 30 días seguidos adentro y hasta 2 semanas de extensión sin mover D-AC; el problema del índice único desaparece con el entorno aparte |
| H3-16 | Media | **Resuelto.** P-85 (3 meses pagos, D58) + trimestres calendario y reglas en `ON` recién en D-AC (D59) |
| H3-17 | Media | **Resuelto** por P-84: corte en D-LA y tope 50, aplicados por `pilot:enroll` (D56) |
| H3-18 | Media | **Resuelto.** La métrica institucional pasa a "orden de compra o factura emitida" y es de valor, no de salida; la venta institucional empieza en la preventa (S24) |
| H3-19 | Media | **Resuelto.** Reemplazado por "cada prueba vence exactamente a los 7 días de su alta, sin lotes ni pérdidas" + alerta de volumen a soporte |
| H3-20 | Baja | **Resuelto.** Aviso fundador en S66, 9 semanas antes de D-AC y 13 antes de D-FB; A-01 y A-11 se adelantan a S20 por la preventa |
| H3-21 | Baja | **Resuelto en el plan, pendiente en el Índice**: notas de supersesión listadas en la sección 12 (P-65 precisada por D46 y P-77; P-21, P-22 y P-38 se leen como "Completo"; Mobbex post-MVP; P-82 precisada por P-84; P-83 con la fecha recalculada) |

### Hallazgos anteriores que seguían abiertos

| # | Estado en la iteración 3 | Estado en la iteración 4 |
|---|---|---|
| H-11 (cuentas institucionales) | Abierto | **Abierto**, con plan B también para A-08. Se cierra con la institución real antes de S36 |
| H-12 (conciliación recién con clientes) | Reabierto por H3-04 | **Cerrado** por los cobros reales internos |
| H-22 (contador) | Abierto | **Abierto con responsable y fechas**: tanda de la preventa al 17-may-2027 |
| H-23 (abogado) | Abierto | **Abierto con responsable y fechas**: tanda de la preventa al 17-may-2027 |
| N-01 (avisos de la prueba) | Pregunta | **Cerrado** por P-86 |
| N-08 (baja involuntaria y fundador) | Pregunta | **Cerrado** por P-84 (D57) |
| N-05 (sombra que molesta a pilotos) | Resuelto con D44 | **Resuelto de otra forma**: D51 |

---

## 12. Cambios a specs que exige esta iteración

**No se aplicaron.** Siguen pendientes los de las secciones 12 de las iteraciones 2 y 3, **salvo** los que quedan obsoletos: `subscription.mode` y `endedReason = SHADOW_ENDED` (D44 reemplazada), el texto del aviso fundador con monto fijo, y la regla "fin del beneficio = `max(R5, aviso + 60 días)`". P0.6 fija **cuándo** se aplica cada bloque: lo que toca tablas de R0a, R0b, R1a y K2 antes del 19-mar-2027; el resto antes del bloque o release que lo usa.

### [[Spec - Planes, límites y cobro]] (Fase 8)

- **Contratos (H3-09, D61)**: `PlanCode = z.string().regex(/^[A-Z][A-Z0-9_]{1,29}$/)`; `CheckoutRequest.planCode: PlanCode` (validado contra el catálogo y `PlanPurchasability`); `CheckoutRequest.seats: min(1).max(MAX_SELF_SERVE_SEATS)` con el máximo por configuración (1.000) y 422 `SEATS_ABOVE_SELF_SERVE_LIMIT` arriba de eso; `PlanCatalogDto.plans[].code: PlanCode`; `UpgradeRequiredError.requiredPlan: PlanCode.nullable()` (null si la feature no está en ningún plan, P-62). Criterios nuevos: checkout con 25 licencias; con 200 licencias y precio fundador sobre todas (P-84); con 1.001 → 422.
- **Sombra (D51)**: se quita `subscription.mode` y `SHADOW_ENDED`. F8.15 suma: "la sombra corre en el entorno `shadow`; producción no tiene filas de sombra"; criterio de invariantes de la sombra y de la muestra manual semanal. La sección de adapters agrega `FakeApprovingPaymentGateway` con liquidación simulada y rechazos configurables.
- **Cuentas internas (D52)**: `organization.accountKind`; beneficio `billing.checkout_early_access`; criterios: una cuenta interna compra con `WAITLIST`; una externa no; MRR y conversión excluyen internas.
- **Numeración y comprobantes**: `sellerFiscalProfile += manualPointOfSale int`; regla "el motor nunca emite en el punto de venta manual" con su test; `invoice += origin varchar(14)` (`ENGINE` \| `PREPAID_IMPORT`); las facturas importadas llevan número `PRE-{pv}-{número}` y no consumen `invoiceNumberSequence`; `fiscalDocument` importado en `AUTHORIZED` sin consumir `fiscalSequence`.
- **Preventa (D53, D54)**: tabla `prepaidSale` (organización, piloto sí/no, línea, licencias, `priceVersionId`, `couponId`, líneas calculadas, total, método, referencia de pago única, retenciones, punto de venta, tipo, número, CAE, vencimiento del CAE, `blobKey`, `coverageStartsAt null`, `coverageMonths`, estado `QUOTED` \| `PAID` \| `INVOICED` \| `IMPORTED` \| `REFUNDED`, `quoteValidUntil`, `importedSubscriptionId null`); criterios PV-01 a PV-14 (sección 5); `ErrorCode` `PRESALE_LIMIT_REACHED`, `PRESALE_QUOTE_EXPIRED`, `PRESALE_PAYMENT_DUPLICATED`, `PRESALE_WRONG_POINT_OF_SALE`. Nueva sección "Preventa y migración al motor". Si Gabriel prefiere, va como mini-spec aparte (P0.6).
- **Suscripción importada sin medio de pago**: avisos de 30, 7 y 1 día; al fin de la cobertura sin medio, ciclo normal de cobro fallido; criterio.
- **Precio fundador (P-84, D56, D57)**: la promesa es "50 % del precio vigente"; `couponCode.maxRedemptions = 1`; `couponCode.validUntil` = D-FB + 30 días si no se canjeó (pregunta 3); `discount += endedReason`; el descuento termina con `CANCELLED` voluntario o con `EXPIRED` por dunning (y con el `EXPIRED` por mora de Net-30 que defina A-14); F8-132 suma: baja voluntaria y vuelta → 409 `PROMO_CODE_NOT_APPLICABLE`; vencimiento por dunning → misma respuesta; 200 licencias → 50 % sobre todas; licencias agregadas → 50 %.
- **Primer ajuste a los 3 meses (P-85, D58)**: D-027 suma la condición "y el período empieza ≥ 3 meses después del inicio del primer período pago"; criterios: mensual dada de alta 1 mes antes de una versión nueva no cambia hasta su cuarta renovación; anual no cambia dentro del año; `PriceChangeImpact` cuenta la fecha de aplicación con esta regla.
- **IPC (D59)**: `priceAdjustmentRule` con períodos trimestrales **calendario** (evalúa en ene, abr, jul y oct con el último IPC publicado); en `DRY_RUN` hasta D-AC; tabla nueva `priceAdjustmentEvaluation` para el registro de `DRY_RUN`. (Sigue pendiente el cambio `active` → `mode` de la iteración 3.)
- **Alcance de B2 (H3-11)**: F8-17, F8-115 en su parte de Paddle, la factura E y `paddlePayout` se marcan "R5b"; F8-116 (cambio de pasarela) se marca post-MVP con Mobbex; la línea educativa arranca con aprobación manual y `educationDomain` se marca post-MVP.
- **Registro de decisiones** (renumeración sobre lo propuesto en la iteración 3): D-034 Net-30 solo por beneficio; **D-035 reescrita** "Precio fundador = 50 % del precio vigente, un canje, termina con baja voluntaria o `EXPIRED`; corte en el lanzamiento abierto y tope 50; fin del beneficio = `max(apertura + 30 días, aviso + 60 días)`"; D-036 Compra y lista de espera por moneda; **D-037 reescrita** "Sombra en entorno aparte; producción sin datos simulados"; D-038 Precio con y sin impuestos (pendiente C-08); **D-039** "Preventa: emisión manual en punto de venta exclusivo e importación idempotente sin cobro doble"; **D-040** "Primer cambio de precio de una suscripción ≥ 3 meses pagos"; **D-041** "Reglas de IPC por trimestre calendario, en `ON` desde la apertura"; **D-042** "Cuentas internas fuera de las métricas". Más D-020 a D-024 de la consola, todavía sin pasar.

### [[Spec - Grilla de planes, promociones y beneficios]] (Fase 8.1)

- `organizationGrant += source varchar(9)` (`MANUAL` \| `PILOT` \| `PREPAID` \| `TRIAL` \| `PROMOTION`) y `sourceRef uuid null` (D60).
- G-36 y la prueba de 7 días: **un solo aviso obligatorio 1 día antes** (P-86) para beneficios de ≤ 7 días; el umbral de 7 días aplica solo a beneficios más largos. Criterio nuevo.
- G-23: ejemplo con 7 días y audiencia "dueño sin prueba previa" (D46; ya pedido en la iteración 3).
- Beneficio de piloto: sin fin hasta D-AC; desde ahí `endsAt = D-FB`; nunca se acorta.

### [[Spec - Consola de administración]] (Fase 8.2)

- **F82.0 (CLI)** suma: `price:publish`; `presale:quote`, `presale:record-payment`, `presale:record-invoice`, `presale:refund`, `presale:list`, `presale:report`, `presale:import`; `pilot:send-founder-notice`, `pilot:extend-benefit`; `subscription:create-internal`; `launch:open`; `checkout:open-ars`; `shadow:sync` (en el entorno `shadow`). Todos con vista previa, motivo, TOTP y auditoría.
- `pilot:enroll`: corte en D-LA y tope 50 (D56); la vista previa muestra los lugares que quedan.
- **Pasos de la consola web**: O1 y O2 dejan de existir como pasos; **O3a** (login de staff, clientes, beneficios, auditoría, precios, pilotos, preventa en lectura, lista de espera) y **O3b** (planes, grilla, simulador, promociones, restricciones, métricas).
- **Pantalla de pilotos**: suma tope (n/50), `founderNoticeSentAt`, `benefitEndsAt` (vacío hasta D-AC) y si tiene preventa.
- **Pantalla de preventa** (nueva, solo lectura en O3a): ventas por estado, cobertura, factura, total del mes.
- **Métricas**: MRR sin cuentas internas; preventa importada marcada; alerta del monotributo que suma lo facturado en la preventa; reporte de la sombra en la consola del entorno `shadow`.

### [[Spec - Notificaciones]]

- `plan.pilot_founder_offer`: texto con "50 % del precio vigente", monto de referencia y "30 días después de que abramos la compra, nunca antes del {fecha}"; ya no lleva fecha exacta.
- Clave nueva `plan.pilot_benefit_end_date` (categoría `PLAN`, obligatoria, email y campana) con la fecha exacta, enviada por `checkout:open-ars`; se reenvía si la fecha se extiende.
- Clave nueva `billing.payment_method_required` para suscripciones importadas sin medio de pago (30, 7 y 1 día).
- Se quita "las `billing.*` de suscripciones `SHADOW` van al buzón de operación": lo hace el adapter `OpsMailboxMailer` del entorno `shadow`.
- Prueba de 7 días: un solo aviso, 1 día antes (P-86).

### [[Spec - Sitio de marketing]] (Fase 10.1)

- La página `/preventa` (sin indexar) existe desde S24 fuera del sitio; en R4b se decide si se retira o se integra; a más tardar se retira en D-AC.
- `/planes`: precio con y sin impuestos; botón de lista de espera por moneda; chip de prueba sobre 7 días (ya pedidos).

### [[Arquitectura - Monolito modular hexagonal]]

- Entornos (`local`, `staging`, `shadow`, `production`) y regla "las diferencias entre entornos están solo en la configuración de adapters" (C18, D51).
- Adapters nuevos: `OpsMailboxMailer` (`Mailer`), `FakeApprovingPaymentGateway` (`PaymentGateway`).
- La preventa vive en el módulo `billing` (`billing → pricing`), con su calculadora separada que un test compara contra `InvoiceComposer` (PV-13).

### [[Plan de implementación - Tribu MVP]]

- Releases, bloques del carril, hitos con nombre y fechas de esta iteración; tamaños en puntos.

### [[Indice]] (notas de supersesión, H3-21)

- P-65 ("desde el registro"): precisada por P-77 y D46 (desde el primer workspace, una vez por persona).
- P-21, P-22, P-38 (Básico y Pro): se leen como "Completo" desde P-62; la Fase 8 (que ata el rol "editar" de la Fase 9 a Pro) se lee igual.
- P-56 (Mobbex como segunda pasarela): post-MVP.
- P-82 ("invitados en R1–R3"): precisada por P-84 (antes del lanzamiento abierto, tope 50).
- P-83 ("primer ingreso S22–S26"): con el calendario de esta iteración, **S24–S28 (14-jun a 18-jul-2027)**; se corrió 2 semanas por la semana de margen de R0a a R1b.

---

## 13. Checklists: contador, abogado y alta fiscal

"Bloquea" es el último momento en que la respuesta sirve sin retrabajo. Las fechas suponen S1 = 4-ene-2027.

### Responsables

| Frente | Responsable | Contratación | Primera reunión | Plan B |
|---|---|---|---|---|
| Contador | Gabriel | 18-dic-2026 | Antes del 15-ene-2027, con C-01, C-07, C-08, C-12, C-13, C-15, C-16, C-17 | Dos presupuestos en paralelo; si al 15-ene-2027 no hay contrato, consulta paga por pregunta con la tanda de la preventa primero |
| Abogado | Gabriel | 18-dic-2026 | Antes del 15-ene-2027, con A-05, A-06, A-09, A-16, A-19 | Plantillas estándar + acuerdo de piloto firmado (P0.2); la tanda de la preventa (A-01, A-02, A-03, A-04, A-11, A-18) no tiene plan B: si no llega al 17-may-2027, D-PV se corre (hasta 4 semanas sin otro impacto) |
| Alta fiscal | Gabriel + contador | — | Con la primera reunión del contador | Ver checklist AF; D-PV se corre hasta 4 semanas |
| Institución (A-08) | Gabriel + la institución | Antes de S30 (26-jul-2027) | — | Docentes a título individual sin padrón institucional, o convenio marco simple |

### Contador

| # | Pregunta | Qué cambia según la respuesta | Bloquea | ☐ |
|---|---|---|---|---|
| C-01 | Categoría de monotributo, tope anual y cuándo pasar a responsable inscripto, **sumando la preventa** (se factura el año entero al cobrar) | Tope de ventas de preventa; alerta de O4; si se alcanza el tope en el primer año, F8.18 pasa a R6 | **Preventa · 17-may-2027** | ☐ |
| C-02 | Factura E a Paddle por cada liquidación; moneda `DOL` y cotización | R5b | R5b · 5-jun-2028 | ☐ |
| C-03 | Siendo RI: ¿factura A a un monotributista? | `FiscalDocumentTypeResolver` | Antes de pasar a RI | ☐ |
| C-04 | Total cero sin comprobante | D-015 | K4 · 6-sep-2027 | ☐ |
| C-05 | Cobro de exportación de servicios en USD | R5b | R5b | ☐ |
| C-06 | Plazo de conservación de facturas y comprobantes, **incluidos los PDF manuales de la preventa** | Retención en `BlobStorage` y backups | Preventa · 17-may-2027 | ☐ |
| C-07 | IIBB: inscripción, convenio multilateral, retenciones en Mercado Pago (SIRTAC/SIRCUPA), percepciones | Margen real; **precios de la preventa (P0.9)** | **Preventa · 17-may-2027** | ☐ |
| C-08 | Res. SIC 4/2025: qué mostrar como "precio sin impuestos nacionales" siendo monotributista | `/preventa`, `/planes`, D48 | **Preventa · 17-may-2027** | ☐ |
| C-09 | Net-30: comprobante al facturar y NC si no pagan | D-005 | K4 · 6-sep-2027 | ☐ |
| C-10 | (Reemplazada) Comprobantes de homologación en el entorno `shadow`: confirmar que no generan ninguna obligación | Diseño de la sombra | Sombra · 27-mar-2028 | ☐ |
| C-11 | Con RI: ¿ARS "IVA incluido" para todos o "más IVA" para empresas? | `pricesIncludeTax`, D48 | Antes de pasar a RI | ☐ |
| C-12 | Instituciones como agentes de retención al pagar por transferencia | D50; `prepaidSale` con retenciones | **Preventa · 17-may-2027** | ☐ |
| C-13 | Línea Educación: tratamiento de instituciones exentas (condición IVA del receptor en la factura C) | Datos que pide el presupuesto de preventa | **Preventa · 17-may-2027** | ☐ |
| **C-14** | Cobros reales internos a cuentas propias y de conocidos, con factura real y reembolso posterior: ¿algún problema fiscal? | Diseño de los cobros internos | 24-ene-2028 (S56) | ☐ |
| **C-15** | Preventa anual prepaga siendo monotributista: ¿se factura el año entero al cobrar? ¿Cómo se trata una cobertura que **empieza meses después** del cobro (pilotos)? ¿Impacto en el tope? | Cobertura de pilotos (pregunta 1), `presale:report` | **Preventa · 17-may-2027** | ☐ |
| **C-16** | Dos puntos de venta en el mismo CUIT: "Factura en línea" (preventa y sus NC) y "web services" (motor). ¿Numeración independiente? ¿Hay que dar de baja el manual después de D-AC? | D53, S15 | **Preventa · 17-may-2027** | ☐ |
| **C-17** | Link de pago de Mercado Pago: comisión y plazo de acreditación conviene elegir, retenciones, cómo se registra | S13, flujo de la preventa | **Preventa · 17-may-2027** | ☐ |
| **C-18** | Importación al motor: confirmar que no corresponde emitir un comprobante nuevo por lo ya facturado a mano, y que la renovación del motor factura normalmente | D54 | K3 · 23-ago-2027 | ☐ |

### Abogado

| # | Pregunta | Qué cambia según la respuesta | Bloquea | ☐ |
|---|---|---|---|---|
| A-01 | Preaviso de aumentos (30 días con baja sin cargo); cláusula de ajuste trimestral **calendario** por IPC (D59); "primer ajuste después de 3 meses pagos" (P-85); art. 37 Ley 24.240 | Términos, condiciones de la preventa | **Preventa · 17-may-2027** | ☐ |
| A-02 | Arrepentimiento (10 días) frente al reembolso de F8.6 y **de la preventa** | Botón y `presale:refund`; F8.6 | **Preventa · 17-may-2027** | ☐ |
| A-03 | Botón de baja (Res. 316/2018, Disp. 357/2021) para una suscripción y para un **prepago anual** | Botón "Arrepentimiento o baja"; F8.5 | **Preventa · 17-may-2027** | ☐ |
| A-04 | Res. SIC 4/2025: cómo exhibir precio con y sin impuestos en `/preventa`, `/planes` y propuestas | Página de preventa | **Preventa · 17-may-2027** | ☐ |
| A-05 | Paquete legal mínimo | P0.2 | R0b · 15-feb-2027 | ☐ |
| A-06 | Inscripción de bases de datos | P0.3 | R0b · 15-feb-2027 | ☐ |
| A-07 | Edad mínima; declaración de mayoría de edad | Registro de alumno | R3a · 6-sep-2027 | ☐ |
| A-08 | Acuerdo de encargado del tratamiento con instituciones | Entrada de R3a (con plan B) | R3a · 6-sep-2027 | ☐ |
| A-09 | Transferencia internacional de datos | Privacidad | R0b · 15-feb-2027 | ☐ |
| A-10 | Notificación de incidentes | Plan de incidentes | R3a · 6-sep-2027 | ☐ |
| A-11 | Precio fundador según P-84: redacción de "50 % del precio vigente mientras sigas suscripto"; qué lo termina (baja voluntaria, **vencimiento por pagos rechazados en el acto**, falta de medio de pago al renovar una preventa, mora de Net-30, división de Completo); corte y tope | Acuerdo de piloto, `plan.pilot_founder_offer`, Términos | **Preventa · 17-may-2027** | ☐ |
| A-12 | Prueba de 7 días sin tarjeta, un solo aviso (P-86) | Textos de la prueba | R4b · 20-mar-2028 | ☐ |
| A-13 | Lista de espera: base legal del "Ya puedes comprar" | Formulario | R4b · 20-mar-2028 | ☐ |
| A-14 | Términos para instituciones con Net-30 (orden de compra, mora, suspensión, pérdida del fundador) | Ciclo `PAST_DUE` de Net-30 | R4c · 1-may-2028 | ☐ |
| A-15 | Paddle como vendedor legal | R5b | R5b | ☐ |
| A-16 | Búsqueda y registro de marca | P0.1 | Antes de comprar el dominio · 21-dic-2026 | ☐ |
| A-17 | Contenido de usuarios y canal de denuncia | Uso aceptable | R4b · 20-mar-2028 | ☐ |
| **A-18** | **Preventa**: condiciones de un prepago anual; cobertura que empieza al terminar el acceso de piloto (pregunta 1); qué pasa si Tribu discontinúa el servicio o cambia de nombre; información obligatoria de la oferta; página sin indexar compartida por link | Página y condiciones de la preventa | **Preventa · 17-may-2027** | ☐ |
| **A-19** | **Acuerdo de piloto** (plantilla firmada por cada piloto): uso, datos, sin SLA, condiciones del fundador de P-84; sirve además como plan B de P0.2 | `pilot:enroll` | R1a · 22-mar-2027 | ☐ |

### Alta fiscal (P0.7)

| # | Paso | Para qué | Fecha límite | ☐ |
|---|---|---|---|---|
| AF-01 | Clave fiscal nivel 3 y domicilio fiscal electrónico | Todo lo demás | 21-dic-2026 | ☐ |
| AF-02 | Monotributo con la actividad correcta (servicios de software o SaaS; código a confirmar con el contador) y categoría según C-01 | Facturar | 26-abr-2027 (S17) | ☐ |
| AF-03 | Punto de venta "Factura en línea" exclusivo para la preventa | D53 | 3-may-2027 (S18) | ☐ |
| AF-04 | Punto de venta de web services + certificado de homologación (spike S2) | B0 | 25-ene-2027 (S4) | ☐ |
| AF-05 | Certificado de **producción** de ARCA para el punto de venta de web services | Cobros internos | 24-ene-2028 (S56) | ☐ |
| AF-06 | IIBB (local o convenio multilateral según C-07) | Facturar | 17-may-2027 (S20) | ☐ |
| AF-07 | Cuenta bancaria a nombre del vendedor (CBU para transferencias) | Preventa y Net-30 | 17-may-2027 (S20) | ☐ |
| AF-08 | Cuenta de Mercado Pago a nombre del vendedor: link de pago (S13) y pedido de "Pagos automáticos" | Preventa y motor | Link: 17-may-2027 · Pedido: 7-dic-2026 (S-4) | ☐ |
| AF-09 | Datos para `sellerFiscalProfile` (CUIT, razón social, puntos de venta, condición) cargados por CLI | K2 | 17-may-2027 (S20) | ☐ |

---

## 14. Riesgos y supuestos

### Unidad de medida y velocidad (H3-07)

- **Unidad: punto.** Cada criterio de aceptación se etiqueta al aplicar P0.6: **S = 1** (una regla o pantalla chica, un caso), **M = 2** (un flujo con persistencia o integración interna, varios casos), **L = 4** (suite de contrato contra un proveedor externo, arnés temporal de meses, adapter externo, prueba de carga). Así F8-112 (suite de contrato de 5 adapters) pesa 4 y un caso chico de F1 pesa 1, y la velocidad de R0a sí predice B1 y B2. Hasta que estén etiquetados, cada release usa un factor estimado (1,2 a 1,5 puntos por criterio) que figura en la sección 4.
- **Célula principal**: 2 a 3 personas con agentes; **20 puntos por semana nominales** (equivale a los 15 criterios de la iteración 3 con 1,33 de promedio). Cada release = `ceil(puntos / 20)` semanas de trabajo + **1 de margen**.
- **Carril**: 1 persona; **7 puntos por semana de construcción** (el 85 % de su tiempo; el resto es operar la preventa, la sombra y el IPC) y **5,6 planificados** (20 % de margen). Gabriel pone **8 horas por semana** a trámites, contador, abogado, ventas de preventa y revisión mensual del IPC (P0.8 lo confirma).
- **Receso**: 2 semanas de fin de año (S52–S53) para todos. Las vacaciones individuales salen del margen.
- **Recalibración**: célula al cierre de R0a, R1a y R2a; carril en S27. Regla: si la velocidad medida es menor al 85 % de la nominal en dos mediciones seguidas, primero se aplican cortes de respaldo por valor visible; si no alcanza, se mueve D-AC (nunca se adelanta una fecha comunicada a un cliente, y D-FB se corre sola).

### Calendario contra el año lectivo argentino (H3-08)

Supuesto: **S1 = lunes 4-ene-2027**. Si cambia, se corre todo igual y hay que repetir este chequeo.

| Tramo | Fechas | Año lectivo | Lectura |
|---|---|---|---|
| R0a | 4-ene → 14-feb-2027 | Receso de verano | Demo con docentes de las entrevistas; el aula real, en la primera semana de R1a |
| R1a | 22-mar → 2-may-2027 | 1.er cuatrimestre | ✓ Clases reales con pilotos |
| D-PV | 14-jun-2027 | Mitad del 1.er cuatrimestre | ✓ Las instituciones planifican el 2.º cuatrimestre |
| R2a | 14-jun → 25-jul-2027 | Incluye receso invernal | La salida de valor se mide hasta S35 |
| R3a–R3b | 6-sep → 28-nov-2027 | 2.º cuatrimestre y finales | ✓ Evaluaciones reales |
| P1–P2 | 29-nov-2027 → 6-feb-2028 | Fin de clases y verano | Valor medido con empresas y eventos |
| D-LA | 20-mar-2028 | Inicio de clases | ✓ Buen momento para abrir |
| D-AC | 5-jun-2028 | Mitad del 1.er cuatrimestre | ✓ |
| D-FB | 5-jul-2028 | Justo antes del receso invernal | ⚠ Los pilotos de educación pueden decidir después del receso: por eso la conversión se mide a D-FB + 30 días (4-ago-2028) |

### Riesgos principales

| Riesgo | Impacto | Mitigación |
|---|---|---|
| Tiempo real no escala | Sin producto | S1 en R0a; carga creciente en R1a, R2a, P1 |
| P0 se demora (diciembre y enero son meses lentos) | R0b no sale | R0a no depende de P0; contrataciones al 18-dic-2026; planes B de P0.8 |
| Velocidad menor | Se corre D-AC | Margen por release, receso explícito, recalibraciones con regla escrita |
| Alta fiscal o tanda de la preventa no llegan al 17-may-2027 | Se corre D-PV | Hasta 4 semanas de holgura sin impacto en el resto |
| Pocos pilotos prepagan | Poca señal temprana | La preventa es opcional (P-84): se mide como dato, no traba nada; la venta a instituciones no piloto sigue |
| Dos caminos de emisión | Inconsistencias fiscales | Punto de venta exclusivo, tope de ventas, solo anual, importación idempotente probada (PV-10 a PV-13) |
| Facturar la preventa acerca el tope del monotributo | Cambio de categoría o de régimen antes de lo previsto | C-01 y C-15 antes de abrir; `presale:report` alimenta la alerta |
| ARCA o Mercado Pago demoran el certificado o las credenciales de producción | Se corren los cobros internos y D-AC | Pedido desde S-4; la sombra puede empezar igual; D-FB se corre sola |
| Paddle no acepta vendedor argentino | Sin USD | Fuera del camino crítico desde esta iteración |
| Carril sobrecargado (la persona del carril también opera) | Se corre D-AC | 15 % reservado a operación, 20 % de margen, recalibración en S27 con opción de refuerzo |
| Cuentas institucionales bloqueadas | Alumnos sin entrar | S6 + plan B (H-11) |

### Supuestos

- Equipo: célula de 2 a 3 personas con agentes; carril de 1 persona; Gabriel 8 h por semana en lo externo. Velocidades y tamaños de la subsección anterior.
- S1 = 4-ene-2027.
- Pilotos ≤ 50 organizaciones (P-84); ventas de preventa no piloto ≤ 20.
- Precios anuales reales decididos en S20 (P0.9); los mensuales y la lista para el lanzamiento se revisan en R4a.
- Umbrales numéricos son propuestas (1.000 uniones, 300 votantes, 500 en quiz, 500 workspaces, 20 suscripciones, 5 % de pruebas a lista, 50 % de pilotos convertidos, 30 % de docentes que exportan, 50 % de pilotos con carpetas).

---

## 15. Preguntas para Gabriel

Solo las decisiones de producto que P-83 a P-86 dejan abiertas.

1. **¿Cuándo empieza el año pago de un piloto que prepaga?** P-84 dice que la preventa es opcional para conservar el precio fundador, así que un piloto que prepaga no puede perder sus meses gratis.
   - a) El año pago **empieza el día que termina su acceso de piloto** (D-FB) y dura 12 meses. Paga hoy, al 50 % del precio de hoy, y ese monto queda congelado hasta que su año termina. **(Recomendado: es la única forma de que prepagar no le cueste nada al piloto; el incentivo es el precio congelado y la caja llega casi un año antes. El costo es que, con inflación, el descuento real es mayor que el 50 %, pero son como mucho 50 organizaciones.)**
   - b) El año pago **empieza al pagar**; el acceso gratis termina ese día y se le suman de regalo 2 meses al final. Validación de pago más honesta, pero pocos pilotos van a querer.

2. **¿Qué descuento de preventa tienen las instituciones que no son piloto?** P-83 dice "con descuento" sin fijar cuánto. El anual ya tiene ~20 % menos que doce mensuales (P-11).
   - a) **20 % solo el primer año** (cupón `ONCE`); renuevan al precio de lista con el aviso de 30 días. **(Recomendado: premia el pago adelantado sin crear una segunda tarifa permanente y deja claro el precio real desde el segundo año.)**
   - b) 30 % solo el primer año.
   - c) Sin descuento extra: solo el del anual.

3. **¿Hasta cuándo puede un piloto usar su código fundador si no compra al terminar su acceso?** P-84 dice cuándo lo pierde un suscriptor, pero no qué pasa con el piloto que nunca se suscribió.
   - a) **Hasta 30 días después del fin de su acceso** (D-FB + 30 días); después el código vence. **(Recomendado: una fecha simple, que cubre a quien decide después del receso invernal, y no deja abierto un 50 % de por vida para quien no compró.)**
   - b) Sin vencimiento: el piloto lo puede usar cuando quiera, una sola vez.
   - c) Vence el mismo día en que termina su acceso.
