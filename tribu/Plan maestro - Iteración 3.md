---
proyecto: tribu
tipo: plan
estado: iteración 3 (27-nov-2026)
---

# Plan maestro — Iteración 3

Índice: [[Indice]] · Iteración anterior: [[Plan maestro - Iteración 2]] · Revisión crítica: [[Plan maestro - Revisión crítica iteración 1]] · Plan por fases: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Specs que manda: [[Spec - Planes, límites y cobro]], [[Spec - Consola de administración]], [[Spec - Notificaciones]]

Tercera vuelta del ciclo de P-64. Toma la iteración 2 y hace cuatro cosas: (1) incorpora las decisiones **P-72 a P-82** (precios versionados, ajuste trimestral por IPC, prueba de 7 días, lista de espera, Net-30 por beneficio, cobro solo en pesos primero, precio fundador y MCP al final); (2) aplica como decididas las seis preguntas que dejó abierta la iteración 2; (3) **parte los releases** que no entraban en 4 a 6 semanas de un equipo chico y les pone semanas relativas; y (4) junta en un solo checklist todo lo que queda para el contador y el abogado. Como las iteraciones anteriores, **no modifica ninguna spec ni decisión**: lo que este plan exige de las specs queda en [[#12. Cambios a specs que exige esta iteración]].

**Cómo leerlo.** Igual que la iteración 2: las *fases* son unidades de especificación; los *releases* son unidades de entrega que terminan en algo que una persona real usa, con criterio de salida medible; los **carriles** de operación (O0 a O4) y de cobro (B0 a B3) corren al lado y también entregan algo usable a Gabriel. Lo nuevo es que cada release tiene **tamaño** (criterios de aceptación aproximados) y **semanas relativas** (S1 = primera semana de R0a).

---

## 0. Qué cambió respecto de la iteración 2

### Decisiones nuevas incorporadas (P-72 a P-82)

| Decisión | Qué cambia en el plan | Dónde |
|---|---|---|
| **P-72** Precios versionados (`Price` + `PriceVersion` con máquina de estados, historial, impacto) | El cimiento de precios deja de ser `planPrice` dentro de entitlements: nace un **módulo `pricing`** propio con el modelo completo y la máquina de estados desde **R0b**, aunque no se cobre. El seed crea cada precio con su versión `INITIAL` | C17, R0b, D39, sección 7 |
| **P-73** El suscriptor paga el precio nuevo en su renovación ≥ 30 días después del aviso; el anual queda congelado | Se prueba en B1 con el arnés, en staging con el reloj adelantado y **en producción durante la sombra** (un aviso y una renovación reales en sombra antes del primer cobro) | B1, B2, sombra |
| **P-74 / P-76** ARS para todos con **ajuste trimestral por IPC**, aviso de 30 días con baja sin cargo, precio con y sin impuestos nacionales (Res. SIC 4/2025), USD real solo exterior, conversión BNA en el modelo pero apagada | Carga **mensual** del IPC desde R0b, con las reglas en modo de ensayo (`DRY_RUN`) hasta que haya precios reales; reglas trimestrales encendidas desde R4b; ensayo completo de un ajuste trimestral antes del primer cobro; precio con y sin impuestos en `/planes` desde R4b | C17, R0b, R4b, B2, sombra, D40, D41, D48 |
| **P-75** Aprobación configurable | `SINGLE_STEP` desde R0b (Gabriel solo); `MAKER_CHECKER` cuando haya una segunda persona con `prices.approve`. Las propuestas por IPC siempre las aprueba una persona | C17, O0, O3 |
| **P-77** Prueba de Completo de **7 días** por cuenta | R4b. Obliga a revisar los avisos de 7 y 1 día (pregunta 1) y a que la prueba sea **una por persona** aunque cree otro workspace (D46) | R4b, D46, pregunta 1 |
| **P-78** Net-30 por **beneficio de organización** | `billing.bank_transfer` queda en ningún plan; se otorga como beneficio con vigencia y solo lo puede dar Finanzas (D49) | R5, O4, sección 12 |
| **P-79** Lista de espera "Avisarme cuando pueda comprar" | `checkoutMode = WAITLIST` en el seed de Completo hasta R5; la lista guarda país y moneda, para avisar en R5 a los de Argentina y en R5b al resto (D45, D47) | R0b (seed), R4b, R5, R5b |
| **P-80** Primer cobro solo en pesos; USD en R5b | R5 = ARS; R5b condicionado al spike de Paddle (S4). Mientras tanto, un visitante del exterior ve USD con lista de espera (D45) | R5, R5b |
| **P-81** MCP al final | R7 después de R6, sin paralelo | R7 |
| **P-82** Precio fundador 50 % para pilotos mientras sigan suscriptos, cupón `FOREVER`, 60 días de aviso | **Registro de pilotos con su cupón fundador desde R1a**; aviso de 60 días antes de R5; el beneficio de piloto termina en `max(salida de R5, aviso + 60 días)` y solo se puede extender (D42, D43) | R1a, B1, aviso fundador, R5 |

### Las seis preguntas de la iteración 2, aplicadas como decididas

| Pregunta de la iteración 2 | Respuesta de Gabriel | Cómo queda aplicada |
|---|---|---|
| 1. Botón de Completo antes del cobro | Lista de espera (P-79) | `WAITLIST` en el seed (D34 decidida); clave `plan.purchase_available`; H-04 cerrado |
| 2. Días de prueba | **7 días** (P-77) | R4b; criterio de salida con vencimientos escalonados; ajuste de avisos (pregunta 1 nueva) |
| 3. Cómo se habilita Net-30 | Beneficio por organización (P-78) | D49; H-10 cerrado |
| 4. USD con Paddle | R5 solo pesos, USD en R5b (P-80) | R5 / R5b; compra por moneda (D45) |
| 5. Precio fundador | 50 % permanente mientras siga suscripto (P-82) | D42, D43, cupón `FOREVER` atado a la organización |
| 6. MCP | Al final (P-81) | R7 después de R6 |

### Cambios de estructura

1. **Releases partidos por tamaño** (sección 4): ninguno pasa de unos **80 criterios de producto** ni de **6 semanas**. Antes había releases de 150 a 180 criterios. Quedan R0a/R0b, R1a/R1b, R2a/R2b, R3a/R3b, la paleta como **P1** y **P2**, R4a/R4b, R5, R5b, R6 y R7. Cada mitad entrega algo usable por sí sola; la sección 4 explica qué gana cada corte.
2. **Calendario relativo**: con el supuesto de equipo de la sección 14, R5 (primer peso cobrado) cae en la **semana 61** y R7 en la **75**. Si hay una segunda célula para la paleta, todo lo que sigue a R3b se adelanta 9 semanas.
3. **La consola de precios (F82.7) pasa de O4 a O3**: desde R4b hay precios reales en `/planes` y ajustes por IPC que aprobar, aunque todavía no haya suscriptores.
4. **Facturación en sombra rediseñada**: dura **6 semanas** (no 30 días), factura con las versiones de precio reales, con el precio fundador del 50 % y con IPC, nunca notifica a los pilotos ni les da features (D44), e incluye un **ensayo completo de ajuste** con aviso y renovación.
5. **Hallazgos**: H-04 y H-10 se cierran; H-11, H-22 y H-23 siguen abiertos por dependencias externas, con fecha límite. La revisión propia de esta iteración agrega **16 hallazgos nuevos** (N-01 a N-16, sección 11), ya resueltos en el plan salvo dos que pasan a preguntas.
6. **Checklist único para contador y abogado** (sección 13), con fecha límite por ítem atada a un release.
7. Corrección de numeración: la iteración 2 proponía D-025 a D-027 para Net-30, precio fundador y lista de espera, pero la Fase 8 ya usó D-025 a D-033 para los precios versionados. Las nuevas pasan a **D-034 a D-038** (sección 12).

---

## 1. Principios de ordenamiento

Se mantienen los nueve de la iteración 2 (valor por release, rebanadas verticales con el front primero, cimientos con su forma final, riesgo primero, una sola fuente de tiempo, lo que se vende es dato, Gratis real con prueba por cuenta, el cliente es la organización, prioridad a Evaluaciones e instituciones terciarias y universitarias). Se agregan tres:

10. **Ningún release pasa de 4 a 6 semanas.** El tope práctico es ~80 criterios de producto por release para la célula principal (sección 14). Si un release lo supera, se parte por **valor visible** (qué puede hacer la persona al final de cada mitad), nunca por capa técnica. Los cimientos que no tienen pantalla van al carril, no al release.

11. **El precio es un dato versionado desde el primer día, y nadie paga un precio que no le avisaron.** El modelo `Price` + `PriceVersion` existe desde R0b aunque nadie compre: así `/planes`, la lista de espera, la propuesta a instituciones, la sombra y el primer cobro usan **el mismo** precio, con el mismo historial y la misma regla de aviso. Ningún cliente paga un monto nuevo sin un aviso registrado (`priceChangeNotice`) al menos 30 días antes; ningún piloto paga sin un aviso de 60 días.

12. **Lo que depende de un tercero no fija una fecha visible al cliente.** Generaliza lo aprendido en H-02: la fecha de fin del beneficio de los pilotos se calcula como `max(salida real de R5, aviso + 60 días)` y solo se extiende; la lista de espera avisa cuando el motor de esa moneda está habilitado, no en una fecha prometida.

---

## 2. Prerrequisitos de R0b en producción ("P0")

No son un release: son condiciones. R0a vive **solo en staging** (dominio provisional que nunca se imprime en un QR); R0b no sale a producción sin P0.1 a P0.3.

| # | Prerrequisito | Quién | Fecha límite | Salida |
|---|---|---|---|---|
| P0.1 | **Nombre, marca y dominio definitivos** (`<dominio>`, `admin.<dominio>`, `mail.<dominio>`), con búsqueda de marca previa (ítem A-16 del checklist) | Gabriel (+ abogado para la marca) | Antes de R0b (S6) | Dominio comprado, DNS definitivo, SPF/DKIM/DMARC |
| P0.2 | **Paquete legal mínimo** en `es-419` y `en`: términos (con la cláusula de ajuste de precios de P-76), privacidad, cookies, política de reembolso en borrador, uso aceptable | Gabriel + abogado | Antes de R0b (S6) | Páginas publicadas; R4b las traduce a `pt-BR` y las completa |
| P0.3 | **Inscripción de las bases de datos** (Ley 25.326, art. 21) | Gabriel + abogado | Antes de R0b (S6) | Constancia |
| P0.4 | **Consultas al contador** | Gabriel + contador | Escalonadas: ver sección 13 (la primera tanda antes de B2, S31) | Respuestas escritas en el vault; criterios nuevos en la Fase 8 antes de B2 |
| P0.5 | **Consultas al abogado** | Gabriel + abogado | Escalonadas: ver sección 13 (acuerdo de datos antes de R3a, S31; términos de precios antes del aviso fundador, S52) | Criterios nuevos y modelos de documentos |

Lo que cambió respecto de la iteración 2: P0.4 y P0.5 ya no son una lista suelta; cada pregunta está en el checklist con la decisión que cambia y el release que bloquea.

---

## 3. Cimientos

Mismo criterio que la iteración 2: cada cimiento entra con su **estructura completa** (modelo, tablas con forma final, puertos con suite de contrato y al menos un uso real o, si no hay consumidor, interfaz apagada con su test) y su **funcionalidad** se completa en el release que la necesita. Lo nuevo es en qué mitad de R0 entra cada uno y quién lo construye: la **célula principal** o el **carril** (una persona dedicada a operación y cobro).

| # | Cimiento | Estructura en | Quién | Funcionalidad completa en | Cambio respecto de la iteración 2 |
|---|---|---|---|---|---|
| C1 | Monorepo y CI (incluye `dependency-cruiser` con `billing → pricing → entitlements` y nunca al revés) | R0a | Principal | O1 (`apps/admin`, `api-admin`) | Suma la regla del módulo `pricing` (D39) |
| C2 | `contracts` + `ErrorCode` + `PlanCode` string y `requiredPlan` nullable | R0a | Principal | R0b | Suma los `ErrorCode` de precios (`PRICE_*`) en R0b |
| C3 | i18n | R0a (I18N.A–B), R0b (I18N.C–D) | Principal | I18N.E en R1b, F en R2b, G en R4a, H–I en R4b | Repartido entre R0a y R0b |
| C4 | Sistema de diseño + WCAG 2.2 AA con axe | R0a | Principal | Crece con cada release | — |
| C5 | Puertos con suite de contrato | R0a (los de la Fase 1, `Clock`, `JobScheduler`); R0b (`Mailer`, `MailDeliveryFeedback`, `OutboxDispatcher`, `StaffIdentityProvider`, **`PriceIndexProvider`**) | Principal / carril | `BlobStorage` R1b, `WebPushSender` y `DocumentRenderer` R2b, `ContentModerator` P1, `PaymentGateway`, `BillingEngine`, `InvoiceIssuer` en B1–B2 | Suma `PriceIndexProvider` (adapter INDEC, carga manual de respaldo, fake) |
| C6 | Outbox, cola y `DueWorkRunner` | R0a (`DueWorkRunner` del spike S8), R0b (outbox) | Principal | R2b, R3a, B1–R5 | — |
| C7 | `Clock` en app, base y cola | R0a | Principal | Cada release con tiempo | Los jobs de precios (activación 00:05, vencimiento de propuestas, ajuste por IPC) corren por `DueWorkRunner`. El trigger `PRICE_IMMUTABLE` nuevo de la Fase 8 ya no usa `now()`: el cambio que pedía la iteración 2 queda resuelto |
| C8 | Entitlements, módulo propio | R0b | Principal | R3b (cuatro capas), R4b (prueba), R5 (suscripciones) | **Ya no contiene precios**: `planPrice` desaparece (lo reemplaza C17). Seed `FREE` + `COMPLETE` con `checkoutMode = WAITLIST` |
| C9 | Multi-tenant y workspace perezoso | R0a | Principal | R3a (Admin), R6 | — |
| C10 | Notificaciones NOT.A y NOT.D | R0b | Principal | R2b (B, C, E), R3a, R4b, R5 | — |
| C11 | `adminAuditLog` + historial de dominio | R0b | Carril | O1, R3a, R5 | Cada transición de precio queda en `priceVersionStatusChange` **y** en `adminAuditLog` (R82.36) desde R0b |
| C12 | Observabilidad y eventos de producto | R0a (técnica), R0b (catálogo de eventos) | Principal | R1a (tablero de pilotos), R4b (embudo), R5 (conversión) | Suma eventos `trial_started`, `waitlist_joined`, `pilot_enrolled` |
| C13 | Operación por comandos y CLI auditada | R0b | Carril | O1–O4 | Suma los comandos de precios, de IPC y de pilotos (O0) |
| C14 | Seguridad base | R0a | Principal | Intrusión antes de R3a y de R5 | — |
| C15 | Datos personales (`PersonalDataContributor`) | R0b | Principal | R2b, R3a | — |
| C16 | Backups, migraciones expandir/contraer, entornos | R0b | Principal | R1a (drenaje), R3a (demo comercial), R5 (conservación fiscal) | — |
| **C17** | **Precios versionados (módulo `pricing`)** — nuevo | **R0b** | Carril | R4b (precios reales y reglas encendidas), B1 (avisos a suscripciones), sombra (ensayo), R5 | Nuevo, por P-72 a P-76 (detalle abajo) |

### C17 — Precios versionados, en detalle

**Por qué es un módulo propio (N-04).** `entitlements` no puede depender de `billing` (D27, H-18), pero desde R0b hacen falta precios: R82.14 exige precios para poner Completo `ON_SALE`, y `/planes` los muestra desde R4b. Si el modelo viviera en `billing`, la regla de la consola que pone un plan a la venta tendría que importar `billing` desde el principio; si viviera en `entitlements`, `entitlements` quedaría con montos, impuestos y aprobaciones que no le corresponden. La salida es un módulo `pricing` con la identidad del precio (plan × línea × moneda × período), sus versiones, la máquina de estados, el ajuste por índice y la vista de impacto. Dependencias: `pricing → entitlements` (lee `plan`), `billing → pricing` (resuelve la versión por fecha) y la consola usa los dos. `dependency-cruiser` lo verifica desde R0a.

**Qué entra en R0b (estructura y uso real sin suscripciones).**
- Tablas con su forma final de la Fase 8: `price`, `priceVersion` (con todos sus `check`, índices únicos parciales y el trigger `PRICE_IMMUTABLE`), `priceVersionStatusChange` (append-only), `priceAdjustmentRule` y `priceIndexValue`. `priceChangeNotice` **no** entra en R0b porque referencia a `subscription`: llega con B1 (N-06).
- `PriceVersionStateMachine` con su test exhaustivo de 88 combinaciones (F8-119), una sola propuesta abierta (F8-120), resolución por fecha independiente del job (F8-121, D-033), fechas y vencimiento de propuestas (F8-123), aprobación configurable (F8-133) y la parte de F8-135 que no depende de facturas.
- `priceAdjustmentRule.mode` con tres valores en lugar de `active` (D40, N-07): `OFF`, **`DRY_RUN`** (evalúa y registra qué propondría, sin crear versiones) y `ON`. `indexCode` admite `IPC_NATIONAL` y `USD_BNA_OFFICIAL` (con `capBasisPoints`, el tope por ajuste); la regla de conversión BNA queda **en el modelo y en `OFF`** (P-76).
- **Carga mensual del IPC** (D41): el job `price.index-adjust` corre a diario por el `DueWorkRunner`, el adapter de INDEC trae el valor nuevo cuando se publica y `RecordPriceIndexValue` permite cargarlo a mano por CLI si el adapter falla. Las alertas `billing.price_index.stale` y `blocked` van a la campana del staff desde O1 y, hasta entonces, al email de operación. Desde R0b hasta R4b las reglas están en `DRY_RUN`: cada mes queda registrado "con este IPC se propondría X", y se compara con un cálculo a mano en la revisión mensual. Así, cuando haya precios reales, el adapter, el redondeo y las alertas llevan meses funcionando con datos reales del INDEC.
- **Seed**: 8 `price` de Completo (Business y Educación × ARS y USD × mensual y anual) con montos de ejemplo (P-14), cada uno con su versión `EFFECTIVE` de origen `INITIAL` y su fila de historial `PUBLISH_FOR_TODAY` con actor proceso `Seed` y el instante que da el `Clock` (nunca `now()`); 4 reglas `QUARTERLY` sobre los precios ARS en `DRY_RUN`. Gratis no tiene precio (R82.13).
- Comandos de CLI (O0): `price:propose`, `price:approve`, `price:reject`, `price:withdraw`, `price:cancel-scheduled`, `price:history`, `price:impact`, `price-index:record`, `price-index:evaluate`, cada uno con vista previa, motivo, TOTP y auditoría. `TRIBU_PRICE_APPROVAL_MODE = SINGLE_STEP` al inicio (P-75).

**Qué se completa después.** B1: `priceChangeNotice`, avisos `billing.price_change_notice` y `cancelled`, resolución en renovación (D-027) con el arnés. O3: pantallas de precios (F82.7). R4b: montos reales y reglas trimestrales en `ON`. Sombra: ensayo completo en producción. R5: los avisos llegan a clientes reales.

**Valor visible en R0b.** Gabriel ve por CLI el historial de cada precio de Completo, publica un cambio de lista de ejemplo con su vista previa, y lee cada mes el informe del IPC en `DRY_RUN`.

---

## 4. Releases por valor

### Resumen de la secuencia

Tamaño = criterios de aceptación de producto aproximados (sin contar cimientos de carril ni spikes). Semanas relativas al inicio de R0a, con el equipo y la velocidad supuestos en la sección 14.

| Release | Nombre | Para quién | Contenido | Tamaño | Semanas | Carriles al lado |
|---|---|---|---|---|---|---|
| P0 | Prerrequisitos | — | Dominio y marca, legales mínimos, bases, primeras consultas | — | S-4 a S5 | B0 arranca |
| R0a | Unión por código en staging | Equipo y docentes de las entrevistas (demo) | F1 núcleo + I18N.A–B + DS de F1 + cimientos de la célula principal | ~65 | S1–S5 | B0 |
| R0b | Primera cuenta real en producción | Equipo y primeros docentes invitados | F1 resto + NOT.A + NOT.D + I18N.C–D + entitlements + C17 + backups | ~64 + carril ~18 | S6–S10 | O0, C17, B0 |
| R1a | Primera clase interactiva | 5–10 docentes piloto (terciario y universidad) | F2 y F3 núcleo + drenaje + **registro de pilotos con cupón fundador** | ~75 | S11–S15 | B1 (cupones, pilotos) |
| R1b | Clase con identidad propia | Los mismos pilotos | F2 y F3 resto + I18N.E | ~80 | S16–S20 | B1 |
| R2a | Quiz y resultados | 20–30 docentes + 1–2 capacitadores | F4 + resultados e historial de F7 | ~78 | S21–S25 | O1, B1 |
| R2b | Exportar, avisos y mis datos | Los mismos | F7 resto + NOT.B, C, E + I18N.F + datos personales | ~70 | S26–S30 | O1, B1 |
| R3a | Primera evaluación a ritmo propio | 1–2 instituciones terciarias o universitarias | F12 para rendir, publicar y retener + Admin del workspace + ingreso por código | ~81 | S31–S36 | B2 |
| R3b | Evaluaciones completas | Las mismas | F12 en vivo, seguimiento, exportación, límites + resolver de cuatro capas | ~60 | S37–S41 | O2, B2 |
| P1 | Nube y respuestas abiertas | Empresas y eventos piloto + docentes | Fase 5 | ~42 | S42–S45 | B2 |
| P2 | Escalas, ranking y Q&A | Los mismos | Fase 6 | ~50 | S46–S50 | B2 (ensayo IPC en staging) |
| R4a | Biblioteca y plantillas | Todos los pilotos | Fase 10 + I18N.G | ~62 | S51–S55 | O3, **aviso fundador (S52)**, sombra desde S55 |
| R4b | Lanzamiento abierto | Público general | 10.1 + 8.1 resto + **prueba de 7 días** + **lista de espera** + precio con y sin impuestos + centro de ayuda + I18N.H–I | ~70 | S56–S60 | Sombra (hasta S60), O4 en staging |
| R5 | Cobro en pesos | Argentina: docentes, empresas, instituciones con licencias y Net-30; pilotos con precio fundador | Fase 8 de cara al cliente + NOT.F + O4 | ~55 | S61–S65 | B3 |
| R5b | Cobro en dólares | Exterior | Paddle + factura E + conciliación USD | ~20 | S66–S69 (si S4 confirma) | — |
| R6 | Equipos y planes divididos | Equipos e instituciones | Fase 9 + 8.2 estructurales + roles de F12 | ~70 | S66–S71 | — |
| R7 | IA (MCP) | Usuarios de Claude y ChatGPT | Fase 11 | ~28 | S72–S75 | — |
| Post-MVP | LTI 1.3, secundaria, responsable inscripto, Mobbex | — | — | — | — | — |

**Variante con segunda célula.** Si hay una segunda célula de 2 personas desde S31, P1 y P2 corren en paralelo a R3a y R3b (como la iteración 2 planteaba con R3b) y R4a arranca en S42: el aviso fundador sale en S43, R4b termina en S51 y **R5 empieza en S52**. Sin segunda célula, la paleta va en serie y gana Evaluaciones (P-31).

### Por qué y cómo se partió cada release (punto 3 del pedido)

| Release de la iteración 2 | Tamaño | Corte | Qué gana cada mitad por sí sola |
|---|---|---|---|
| R0 | ~152 + 16 cimientos | **R0a** (staging) / **R0b** (producción) | R0a: la unión por código, el riesgo número uno, se mide y se muestra a docentes en un aula real a las 5 semanas, sin esperar dominio ni legales. R0b: la primera cuenta real con contraseña recuperable y Gabriel operando por CLI |
| R1 | ~157 | **R1a** (opción múltiple y presentar) / **R1b** (diseño, imágenes, cuenta regresiva, herramientas, idioma del participante) | R1a: un docente da una clase completa con preguntas en vivo. R1b: la clase con su logo, colores, imágenes y cuenta regresiva |
| R2 | ~148 + O1 | **R2a** (quiz y resultados) / **R2b** (exportaciones, avisos, mis datos) | R2a: quiz competitivo y resultados después de la clase. R2b: exportar a Excel o PDF, recibir el aviso por campana o push, descargar o borrar la cuenta |
| R3 | ~135 + O2 | **R3a** (rendir y publicar) / **R3b** (en vivo, seguimiento, XLSX, límites y promociones) | R3a: una evaluación real de punta a punta. R3b: la docente la sigue en vivo y exporta las notas; los límites del plan se resuelven con las cuatro capas |
| R3b (paleta) | ~90 | **P1** (Fase 5) / **P2** (Fase 6) | P1: nube de palabras y abiertas en vivo. P2: escalas, ranking y Q&A moderado |
| R4 | ~114 + O3 | **R4a** (biblioteca para pilotos) / **R4b** (apertura al público) | R4a: los pilotos ordenan su material en carpetas y usan plantillas. R4b: cualquiera se registra, prueba Completo 7 días y se anota en la lista |
| R5 | ~180 | Se queda en un release porque **B1 y B2 construyen 89 criterios** (F8.8 a F8.21) en el carril. R5 solo trae lo de cara al cliente (~55) | R5: la compra en pesos |

Los releases que quedan en el límite (R1b con ~80 y R3a con ~81) tienen un corte de respaldo: "Herramientas" de la Fase 3 pasa a R2a; F12.8 ya está fuera de R3a.

---

### Carril de operación (consola)

| Paso | Cuándo | Qué entrega a Gabriel | Criterios | Cambio |
|---|---|---|---|---|
| **O0 — CLI auditada** | R0b (S6–S10) | `bootstrap-owner`, beneficios, versión de grilla que solo suma, cola de muertos, `OffsetClock` de staging, auditoría, **comandos de precios y de IPC** (C17) y, desde R1a, **`pilot:enroll`** | F82.0 + parte de F8.21 | Suma precios, IPC y pilotos |
| **O1 — Consola web base** | R2a–R2b (S21–S30) | Login de staff con 2FA, clientes en lectura, beneficios, auditoría, cola de muertos, tablero de pilotos | F82.1, F82.6, lectura de F82.4 | — |
| **O2 — Promociones y restricciones** | R3b (S37–S41) | Promociones, restricciones, "Regalar plan por N días" | 8.1 promociones y beneficios | — |
| **O3 — Consola completa** | R4a (S51–S55), criterio de entrada de R4b | Planes, grilla, simulador, métricas de uso **y precios (F82.7)**: historial, propuestas pendientes, aprobar o rechazar, reglas de IPC con su modo, carga manual del IPC; **pantalla de pilotos** (organización, cupón, fecha de fin del beneficio, estado del aviso) | F82.2, F82.3, F82.5 (uso), **F82.7** | F82.7 adelantado desde O4 (N-14) |
| **O4 — Suscripciones y facturación** | Staging en B2; producción con R5 | Suscripciones, facturas, comprobantes, transferencias (con retenciones, D50), conciliación, MRR en ARS, **beneficio Net-30 solo con permiso de Finanzas** (D49), alerta del tope del monotributo, reporte de sombra | F82.4, F82.5 completas | Suma Net-30 por beneficio y reporte de sombra |

---

### R0a — Unión por código en staging (S1–S5, ~65 criterios)

**Qué puede hacer un usuario real.** En staging, un presentador se registra con email o Google, crea una presentación con una slide de texto (nace su workspace) y la presenta con código de 8 dígitos y QR. Decenas de personas entran desde el celular, eligen nombre y avatar, aparecen en el contador en vivo y, si recargan, siguen adentro.

**Incluye.** F1 núcleo (registro email y Google, presentación mínima, sesión, código y QR, unión anónima, lobby, recarga, reconexión con `seq` + snapshot); I18N.A–B; DS de la Fase 1; cimientos C1, C2, C4, C5 (puertos de F1, `Clock`, `JobScheduler`), C7 (regla de SQL y `DueWorkRunner`), C9, C12 técnica, C14. Spikes S1, S5, S8, S9.

**A quién se le muestra.** Equipo y docentes de las entrevistas (P-40), como demo en un aula real con mala conectividad.

**Criterio de salida.** 1.000 participantes simulados se unen en < 60 s con p95 < 1 s y 0 uniones perdidas; matar la api reconecta a todos con el contador correcto; S5 y S8 decididos con su informe (definen tablas de R0b); `dependency-cruiser` con la regla de `pricing` corriendo; velocidad medida (criterios en verde por semana) para recalibrar el calendario.

**Riesgo.** Que el tiempo real no alcance: si S1 falla, el paso 2 del camino de escala entra en R0b.

### R0b — Primera cuenta real en producción (S6–S10, ~64 criterios + ~18 del carril)

**Qué puede hacer un usuario real.** En el dominio definitivo, un presentador se registra también con Microsoft, recupera la contraseña por email (aunque el proveedor haya estado caído), cambia email o contraseña y recibe el aviso de seguridad; acepta las cookies con links a Términos y Privacidad. Todo en `es-419` o `en`.

Para Gabriel (O0 y C17): por CLI y con su TOTP da "Completo" a la organización de un docente, ve la auditoría, ve el historial de precios de Completo y lee el informe mensual del IPC en `DRY_RUN`.

**Incluye.** F1 resto (Microsoft, recuperación, cambio de email y contraseña, cookies F1-83, PWA con `scope: "/"`); NOT.A y NOT.D; I18N.C–D; C6 outbox; C8 con seed `FREE` + `COMPLETE` (`ON_SALE`, `WAITLIST`) y grilla `v1` con solo lo construido; C10, C11, C13, C15, C16 (backups WAL y primer simulacro); **C17 completo en estructura** (carril). Spike S11 (API de INDEC).

**Criterio de entrada.** P0.1, P0.2 y P0.3.

**Criterio de salida.** 100 % de F1, NOT.A, NOT.D, I18N.A–D, DS de F1, F82.0 y los criterios de F8.21 listados en C17 (F8-119, 120, 121, 123, 127 a 129 con el IPC en `DRY_RUN`, 133); email encolado con el proveedor caído se entrega una vez; restauración < 60 min con pérdida ≤ 15 min; un valor del IPC cargado por el adapter (o a mano si S11 falla) y su evaluación `DRY_RUN` registrada; el seed de precios con sus 8 versiones `INITIAL` y su historial.

### R1a — Primera clase interactiva (S11–S15, ~75 criterios)

**Qué puede hacer un usuario real.** Un docente arma una presentación con preguntas de opción múltiple y slides de texto, la presenta con el teclado y ve las barras crecer en vivo; quien llega tarde cae en la slide correcta; un despliegue en medio de la clase no se nota.

Para Gabriel: **inscribe a cada piloto** con `pilot:enroll`, que en un solo comando con vista previa: (1) registra la organización en `pilotOrganization` (programa `FOUNDER`, release de ingreso, quién lo invitó); (2) le da el beneficio "equivalente a Completo" **sin fecha de fin**; (3) crea su `couponCode` "Precio fundador −50 %" atado a esa organización (cupón `FOREVER`, un solo canje, planes elegibles Completo y sus sucesores). El piloto ve en "Configuración → Plan" el chip "Piloto fundador: Completo incluido".

**Incluye.** F2 núcleo (editor, opción múltiple, texto, resultados en vivo); F3 núcleo (presentar, navegación sincronizada, QR, reconexión); despliegue con drenaje (dos contenedores, ventana fuera del horario escolar); tablero de pilotos por CLI. Del carril B1: tablas `coupon` y `couponCode` adelantadas con su forma final, `pilotOrganization` y el comando `pilot:enroll`. Spikes S6 y S7 arrancan.

**Criterio de salida.** ≥ 10 clases reales de ≥ 5 docentes con ≥ 15 participantes; voto → barra p95 < 500 ms con 300 votando; despliegue durante una sesión de 300 sin votos perdidos; cada piloto inscripto tiene exactamente un beneficio sin fin, un cupón atado a su organización y su fila en la auditoría.

### R1b — Clase con identidad propia (S16–S20, ~80 criterios)

**Qué puede hacer un usuario real.** El docente sube imágenes y su logo, elige colores, usa la cuenta regresiva y las herramientas del presentador, y sus alumnos ven la presentación en el idioma que eligió.

**Incluye.** F2 resto (diseño, `BlobStorage`, color libre y logo con `useEntitlement`; la grilla publica `v2` que suma esas features); F3 resto (cuenta regresiva, herramientas, vista del participante); I18N.E.

**Criterio de salida.** ≥ 20 clases reales acumuladas; **≥ 80 % de los docentes que dieron al menos 2 clases** las volverían a usar; axe sin violaciones serias en editor y modo presentación; los pilotos recibieron solos las features de `v2` (beneficio equivalente a plan, D29). Fecha límite de S4 (Paddle).

### R2a — Quiz y resultados (S21–S25, ~78 criterios)

**Qué puede hacer un usuario real.** El docente juega un quiz en vivo con ranking y puntaje por velocidad; después entra a Resultados, ve el historial y compara sesiones.

**Incluye.** Fase 4 completa; Fase 7 en su parte de resultados, historial y comparación. O1 arranca en el carril.

**Criterio de salida.** Quiz con 500 participantes simulados: reveal y ranking p95 < 1 s, puntaje 100 % correcto; ≥ 50 quizzes reales; ≥ 30 % de las sesiones con alguien que entra a Resultados.

### R2b — Exportar, avisos y mis datos (S26–S30, ~70 criterios)

**Qué puede hacer un usuario real.** Exporta a Excel o PDF y recibe "tu archivo está listo" por campana, push o email según sus preferencias; maneja sus notificaciones en "Mi cuenta"; descarga sus datos o borra su cuenta.

**Incluye.** Fase 7 resto (exportaciones, retención y anonimización por organización); NOT.B, NOT.C, NOT.E; I18N.F; spec nueva de datos personales (borrado y exportación). O1 termina.

**Criterio de salida.** Arnés de 13 meses de anonimización; NOT.B, C y E al 100 %; entrega de email ≥ 98 %; borrado de cuenta deja 0 filas personales en tablas marcadas. **Corte de respaldo**: si R2b se atrasa, nada de lo de R3a se adelanta; el borrado y la exportación **no pueden** pasar de R2b porque en R3a hay alumnos con cuenta.

### R3a — Primera evaluación a ritmo propio (S31–S36, ~81 criterios, 6 semanas)

**Qué puede hacer un usuario real.** Una docente de un terciario o una universidad arma una evaluación desde su quiz, la programa con ventana y límite de tiempo y comparte el link. Los alumnos (mayores de edad) entran con su cuenta institucional o con email y código, rinden y entregan. La docente revisa las respuestas escritas, ajusta notas con motivo y publica; los alumnos reciben campana y push. El Admin del workspace de la institución gestiona las evaluaciones de sus docentes.

**Incluye.** F12.1 a F12.4, F12.6 y F12.7; Admin del workspace (F9.7) y `PresentationAccessPolicy` con roles; ingreso con email + código (plan B de S6); regla de supresión frente a retención; claves `assessments.*`; guía para el administrador de sistemas de la institución; entorno de demo comercial; prueba de intrusión.

**Criterio de entrada.** S6 resuelto con la institución (o plan B en verde); acuerdo de tratamiento de datos firmado (A-08 del checklist); P-40 terminado; intrusión sin hallazgos críticos.

**Criterio de salida.** ≥ 3 evaluaciones reales con ≥ 25 alumnos de punta a punta; 0 intentos perdidos; ≥ 95 % de alumnos ingresan al primer intento.

### R3b — Evaluaciones completas (S37–S41, ~60 criterios)

**Qué puede hacer un usuario real.** La docente toma la evaluación en vivo con cuenta obligatoria, sigue el avance (sin empezar, en curso, entregado), da tiempo extra y exporta el XLSX de notas. Una promoción puede dar alumnos ilimitados y el límite se fija al programar.

**Incluye.** F12.5, F12.8, F12.9 (con el límite fijado al programar, D35) y F12.10; **resolver de cuatro capas** de la 8.1 sin editor; O2 en el carril.

**Criterio de salida.** Arnés: 200 alumnos, ventana de 7 días, un beneficio que vence a mitad de la ventana no deja afuera a nadie; F12 con trazabilidad verde salvo los roles marcados para R6.

### P1 — Nube y respuestas abiertas (S42–S45, ~42 criterios) y P2 — Escalas, ranking y Q&A (S46–S50, ~50 criterios)

**Qué puede hacer un usuario real.** P1: nube de palabras animada y respuestas abiertas con votos, con filtro de lenguaje. P2: escalas, ranking y preguntas de la audiencia con votos y moderación.

**Incluye.** P1: Fase 5 con `ContentModerator` y listas por idioma. P2: Fase 6. Cada uno publica una versión de la grilla que solo suma.

**Criterio de salida.** P1: nube con 500 participantes × 3 palabras sin pérdidas; ≥ 5 sesiones reales. P2: Q&A con 200 preguntas y votos concurrentes sin duplicados; ≥ 5 sesiones reales.

**Por qué van acá.** El sitio de R4b vende `/funciones/nube-de-palabras` y Q&A: tienen que existir antes de abrir. Con segunda célula corren en paralelo a R3.

### R4a — Biblioteca y plantillas (S51–S55, ~62 criterios)

**Qué puede hacer un usuario real.** Los pilotos ordenan sus presentaciones en carpetas, usan temas y plantillas, y los nuevos invitados hacen el onboarding.

**Incluye.** Fase 10 completa (el paso "Elige un plan" sigue oculto); I18N.G. En el carril: **O3** completo (incluida F82.7), y **precios reales decididos y cargados** como versiones `MANUAL` (P-14) con la cláusula de Términos publicada. Hito del carril: **aviso fundador** (ver sección 5) en S52.

**Criterio de salida.** Fase 10 al 100 %; O3 al 100 % (criterio de entrada de R4b); precios reales `EFFECTIVE` en las 8 combinaciones.

### R4b — Lanzamiento abierto (S56–S60, ~70 criterios)

**Qué puede hacer un usuario real.** Cualquier persona llega por Google a `/funciones/nube-de-palabras`, se registra, crea su primera presentación y en ese momento empieza su **prueba de Completo de 7 días** (chip "Prueba de Completo: te quedan N días"). Al terminar pasa a Gratis: lo creado queda en solo lectura y ninguna sesión en vivo se corta. En `/planes` ve Gratis y Completo con el precio en pesos **con y sin impuestos nacionales**; como todavía no se puede comprar, el botón de Completo dice **"Avisarme cuando pueda comprar"**. Desde el exterior ve el precio en USD con el mismo botón. Tiene centro de ayuda y página de estado.

Para Gabriel (O3): extiende pruebas, ve la lista de espera por moneda, y desde ahora las reglas trimestrales de IPC están en `ON`: cada propuesta automática le llega a "Propuestas pendientes" y la aprueba.

**Incluye.**
- Fase 10.1 completa con `pt-BR` beta (sin campañas para Brasil hasta R5b); I18N.H–I; legales traducidos.
- 8.1 resto: panel del cliente, canje de códigos, avisos de fin (`plan.entitlement_expiring` y `ended`).
- **Prueba de 7 días** (P-77): promoción permanente con audiencia "organizaciones creadas hace menos de 7 días **cuyo dueño no tuvo prueba antes**" (D38, D46); extensible con "Regalar plan por N días". Los alumnos sin workspace y los pilotos no entran.
- **Lista de espera** (P-79): `purchaseWaitlistEntry` con organización, persona, país de facturación y moneda; la clave `plan.purchase_available` sale cuando se habilita el motor de esa moneda (D47).
- **Compra por moneda** (D45): `PlanPurchasability` responde `WAITLIST` para una moneda cuyo motor no está habilitado, aunque el plan sea `SELF_SERVE`.
- **Precio con y sin impuestos nacionales** (P-76, D48) en `/planes`, paywalls y propuesta comercial, con el cálculo que confirme el contador (C-08).
- Reglas trimestrales de IPC en `ON` sobre los precios ARS reales.
- Centro de ayuda mínimo, página de estado, canal de denuncia; embudo de producto.

**Criterio de entrada.** O3 terminado; precios reales cargados; C-08 (contador) y A-04 (abogado) respondidos, porque desde acá el precio es público.

**Criterio de salida.** Lighthouse ≥ 90 en home, `/funciones/*` y `/planes`; ≥ 500 workspaces en 4 semanas y ≥ 25 % con una sesión de ≥ 5 participantes; arnés: una cohorte de pruebas de 7 días vence día por día, **ningún día concentra más del 10 % de los vencimientos del mes**, nadie recibe una segunda prueba al crear otro workspace, ninguna sesión en vivo se corta; ≥ 5 % de los workspaces con la prueba vencida se anotan en la lista (umbral propuesto, mide intención de compra).

### R5 — Cobro en pesos (S61–S65, ~55 criterios)

**Qué puede hacer un usuario real.** En Argentina, un docente o una empresa compra Completo en pesos (mensual o anual, línea Educación o Empresas) con Mercado Pago, recibe factura y comprobante de ARCA, ve su facturación y desactiva la renovación con el botón de baja. Una institución compra 25 licencias, agrega 5 a mitad de período pagando el prorrateo y, si Finanzas le dio el beneficio Net-30, paga por transferencia a 30 días. Los pilotos compran con el precio fundador precargado ("Tu precio fundador ya está aplicado": −50 %). Quienes estaban en la lista con moneda ARS reciben "Ya puedes comprar Completo"; los de USD siguen en la lista hasta R5b.

**Incluye.** F8.1, F8.3, F8.4 (con selector de licencias y, si hay beneficio, transferencia), F8.5, F8.6 (con lo que diga el abogado), F8.7, motion; NOT.F; O4 en producción; `COMPLETE.checkoutMode` pasa de `WAITLIST` a `SELF_SERVE` con un comando auditado; las suscripciones de sombra se cierran (`endedReason = SHADOW_ENDED`). F8.8 a F8.21 ya están verdes desde B2.

**Criterio de entrada.** B2 terminado (F8.13 verde con reloj que gobierna base y cola); **sombra de 6 semanas** con 30 días seguidos de 0 diferencias y el ensayo de ajuste completo (sección 5); aviso fundador enviado hace ≥ 60 días; respuestas del contador y del abogado que bloquean R5 aplicadas; "Pagos automáticos" aprobado o `PREAPPROVAL` en verde; certificado de producción de ARCA; intrusión sin críticos.

**Criterio de salida.** Cobertura de decisiones de cobro (P-54) al 100 %; conciliación con 0 diferencias 30 días seguidos en producción; ≥ 20 suscripciones pagas en 30 días; ≥ 1 institución con ≥ 5 licencias por Net-30; ≥ 50 % de los pilotos activos se suscriben con el precio fundador (umbral propuesto); 0 comprobantes en `PENDING` > 6 h sin alerta.

**Riesgos.** ARCA y Mercado Pago (mitigados por B0 y la sombra); monotributo (C-01: si el tope se alcanza en el primer año, F8.18 se adelanta a R6).

### R5b — Cobro en dólares (S66–S69, ~20 criterios, condicionado a S4)

**Qué puede hacer un usuario real.** Alguien fuera de Argentina compra Completo en USD con Paddle como vendedor legal. Quienes estaban en la lista con moneda USD reciben "Ya puedes comprar Completo".

**Incluye.** `PaddleBillingEngine` (probado en B2), un *price* de Paddle por cada `priceVersion` en USD (S12), factura E por liquidación (C-02), conciliación de liquidaciones. USD se ajusta a mano (P-74): ninguna regla por índice.

**Criterio de entrada.** S4 confirmado por escrito; una semana de sombra con el sandbox de Paddle sin diferencias. Si S4 falla, la lista de USD sigue abierta y se evalúa otro vendedor legal; R6 no espera.

**Criterio de salida.** ≥ 5 suscripciones en USD en 30 días; primera liquidación conciliada; recién acá campañas para Brasil.

### R6 — Equipos y planes divididos (S66–S71, ~70 criterios)

Igual que la iteración 2: Fase 9 completa con los roles de F12 marcados, claves `collaboration.*` y `comments.*`, y en la consola dividir, fusionar y retirar planes (R82.17 a R82.19). Lo nuevo: al dividir Completo, el cupón fundador sigue a los pilotos porque `eligiblePlanCodes` incluye a los sucesores (F8-132), y los precios del plan nuevo nacen con sus propias reglas trimestrales. Criterio de salida: edición simultánea con 5 editores sin pérdidas; división de Completo en staging con 12 meses simulados, renovaciones que respetan GD-2, el aviso de 30 días y los cupones fundador; ≥ 3 organizaciones con ≥ 3 colaboradores.

### R7 — IA (MCP) (S72–S75, ~28 criterios)

Fase 11 completa y `/funciones/mcp`, al final por P-81. `ai.mcp.results` entra a la grilla en una versión que solo suma. Criterio de salida igual que la iteración 2.

### Post-MVP

Sin cambios: LTI 1.3 (Moodle), secundaria con acuerdo de datos y spec propia, responsable inscripto (F8.18, salvo que C-01 lo adelante), Mobbex, productos del relevamiento.

---

## 5. Carril paralelo de cobro

| Paso | Cuándo | Qué entrega | Pantalla o demo |
|---|---|---|---|
| **B0 — Trámites y spikes** | S-4 a S10 | "Pagos automáticos" (con P0.1 y P0.2), alta en Paddle y pregunta escrita (S4), certificado de homologación de ARCA y spike (S2), spike de Mercado Pago (S3), spike de INDEC (S11), primeras consultas al contador y al abogado | Comprobante C de homologación desde un script; informes en el vault |
| **C17 — Precios** | R0b (S6–S10) | Modelo `pricing`, máquina de estados, seed, carga mensual del IPC en `DRY_RUN` | Historial por CLI e informe mensual del IPC |
| **B1 — Modelo y registro** | R1a–R2b (S11–S30) | Primer corte en R1a: `coupon`, `couponCode`, `pilotOrganization`, `pilot:enroll`. Después: `subscription` (con `mode` `LIVE`/`SHADOW`, D44), `invoice` y sus líneas con `priceVersionId`, licencias y prorrateo, `priceChangeNotice` y la resolución de D-027, cupones con `discount`, registro de decisiones (D-001 a D-038) con su test | En staging: "suscripción de prueba con 10 licencias y precio fundador", adelantar el reloj y ver facturas, un aviso de cambio de precio y la renovación con la versión nueva |
| **B2 — Motores, adapters y conciliación** | R3a–P2 (S31–S50) | `InHouseBillingEngine`, `BankTransferGateway` (con retenciones del pagador, D50), Mercado Pago en sus dos modos, `PaddleBillingEngine`, `ArcaInvoiceIssuer`; suites contra sandbox y homologación; conciliación diaria contra sandbox; F8.13 verde; O4 en staging. **Ensayo trimestral en staging** (abajo) | Compra en sandbox de punta a punta; institución Net-30 con transferencia registrada; dos trimestres de IPC simulados |
| **Aviso fundador** | **S52** (≥ 60 días antes de S61) | `pilot:schedule-benefit-end` fija para todos los pilotos `fin del beneficio = max(fecha prevista de R5, aviso + 60 días)` y envía `plan.pilot_founder_offer` (clave nueva): "Tu acceso de piloto a Completo termina el {fecha}. Desde ese día tu precio fundador es {monto ARS} por licencia por mes (−50 %), mientras sigas suscripto". Recordatorios con los avisos de fin de beneficio de 7 y 1 día. Si R5 se atrasa, el comando **solo extiende** la fecha (nunca la acorta) y avisa de nuevo | Pantalla de pilotos en O3 con fecha y estado del aviso |
| **Sombra** | S55–S60 (6 semanas, en paralelo a R4a–R4b) | Facturación en sombra en producción a las organizaciones piloto (ver abajo) | Reporte diario de conciliación y de sombra en la consola (O4 en staging y su lectura en producción) |
| **B3 — Salida** | R5 (ARS), R5b (USD) | Checkout, credenciales de producción, `WAITLIST` → `SELF_SERVE`, cierre de las suscripciones de sombra | R5, R5b |

### Facturación en sombra (rediseñada, N-05)

**Qué es.** Durante 6 semanas, cada organización piloto tiene una suscripción con `mode = SHADOW` a Completo con su precio real: la versión vigente del `price` que corresponde a su línea, su cantidad de licencias y su **cupón fundador del 50 %**. El motor arma facturas, renovaciones y prorrateos exactamente como en R5, pero:
- **no cobra**: el paso de cobro no llama a ninguna pasarela y la factura queda `PAID` por un pago simulado registrado como tal (o `OPEN` → transferencia registrada a mano para la institución con Net-30);
- **no da features**: `EntitlementPolicy` ignora las suscripciones `SHADOW`, igual que las `INCOMPLETE`; el piloto sigue con su beneficio;
- **no notifica al cliente**: todas las claves `billing.*` de una suscripción `SHADOW` se redirigen al buzón de operación (staff), con el texto que habría recibido el cliente;
- **emite comprobantes en homologación** de ARCA (C-10 confirma que no hay obligación con ellos).

**Ensayo de un ajuste trimestral completo antes del primer cobro real** (P-76):
1. **En staging, durante B2** (S41–S50): con la serie real del IPC cargada mes a mes desde R0b, una regla `QUARTERLY` en `ON` sobre precios ARS con suscripciones `LIVE` de staging (mensuales y anuales, con y sin precio fundador). Se adelanta el `OffsetClock` **dos trimestres**: el job propone, una persona aprueba, salen los avisos, las mensuales renuevan con el precio nuevo recién en la primera renovación ≥ 30 días después del aviso, la anual no cambia hasta su aniversario, el precio fundador sube en la misma proporción y el MRR por moneda de la consola coincide con el impacto previsto.
2. **En producción, dentro de la sombra** (S55–S60): el primer día de la sombra se corre `price-index:evaluate --as-of <último período publicado>` sobre los precios ARS reales (cuya ancla es el IPC del momento en que se decidieron, en R4a). La propuesta pasa por aprobación real; los avisos salen (al buzón de operación, por ser `SHADOW`) y las suscripciones de sombra que renuevan **≥ 30 días después** del aviso (semanas 5 y 6 de la sombra) usan la versión nueva. Si con el IPC real el monto redondeado no cambia, se ejercita el mismo circuito con un ajuste de lista manual. Como no hay suscriptores reales, el precio aprobado es el que va a ver el público en `/planes`.

**Criterio de salida de la sombra (= criterio de entrada de R5).** 30 días seguidos con 0 diferencias en la conciliación; ≥ 1 renovación de sombra con la versión ajustada y 0 renovaciones con ella antes de los 30 días del aviso; 0 notificaciones `billing.*` entregadas a un piloto; 0 features otorgadas por una suscripción `SHADOW`; la factura de cada piloto muestra la línea `COUPON` "Precio fundador −50 %" y su `priceVersionId`.

---

## 6. Spikes tempranos

Igual que la iteración 2 (S1 a S10), con fechas en el calendario nuevo y dos spikes nuevos.

| # | Spike | Cuándo | Cambio |
|---|---|---|---|
| S1 | Tiempo real a escala | R0a (S2–S3); se repite en R1a, R2a, P1 | — |
| S2 | ARCA homologación | Trámite S-4; spike S2–S4 | — |
| S3 | Mercado Pago "Pagos automáticos" | Pedido apenas P0.1 y P0.2; spike S3 | — |
| S4 | Paddle con vendedor argentino | Alta S-4; **fecha límite: fin de R1b (S20)** | Fecha en el calendario nuevo |
| S5 | Better Auth doble instancia | S1 | — |
| S6 | Cuentas institucionales | R1a–R1b; resultado antes de R3a (S31) | — |
| S7 | Push en iOS | R1a–R1b, antes de NOT.E (R2b) | — |
| S8 | Reloj que gobierne Postgres y pg-boss | S1–S2 | Suma: jobs de precios (activación, vencimiento, IPC) por `DueWorkRunner` |
| S9 | Formatos de next-intl | S1 | — |
| S10 | Memoria del render de PDF | Inicio de R2b | — |
| **S11** | **API de series de tiempo del INDEC** (datos.gob.ar): identificador de la serie del IPC nacional nivel general, calendario de publicación, formato y disponibilidad | R0b (medio día) | Nuevo. Si falla: carga manual mensual por CLI con alerta `stale`; el puerto no cambia |
| **S12** | **Paddle: un *price* por `priceVersion`** y cambio de ítems sin prorrateo para el próximo período (lo que la Fase 8 marca "a verificar") | B2 (S35) | Nuevo. Si falla, D-014 registra la diferencia y R5b ajusta USD a mano por suscripción |

---

## 7. Migraciones por release

Toda migración sigue expandir / contraer. Las tablas nacen con su forma final.

| Release | Tablas que nacen | Notas |
|---|---|---|
| R0a | Better Auth de la app; `presentation` (con `participantLocale`), `liveSession` (con `accountRequired`), `participant` (con `userId`), slides mínimas; `dueWork`; tablas de pg-boss | Sin `default now()` |
| R0b | `outbox_event`; núcleo de `notification`, `notificationDelivery`, `emailSuppression`, `emailFeedbackEvent`; `feature`, `plan` (forma de `0008b`, con `checkoutMode` que admite `WAITLIST`), `planGridVersion`, `planGridCell`, `organizationGrant`; **`price`, `priceVersion`, `priceVersionStatusChange`, `priceAdjustmentRule` (con `mode` e `indexCode` extendido), `priceIndexValue`**; tablas de staff (según S5), `adminActionPreview`, `adminAuditLog` (con `surface`); `productEvent` | Seed: `FREE`, `COMPLETE` (`WAITLIST`), grilla `v1`, 8 precios con versión `INITIAL`, 4 reglas `QUARTERLY` en `DRY_RUN`. Sin `planPrice` ni `entitlementAudit` (nunca existen) |
| R1a | Tablas núcleo de F2 y F3; **`pilotOrganization`, `coupon`, `couponCode`** (adelantadas de B1) | Cupón fundador por piloto |
| R1b | `asset` y resto de F2 y F3 | Grilla `v2` |
| R2a | Quiz (F4) y resultados (F7) | — |
| R2b | `export`, bandeja y preferencias de notificaciones, `pushSubscription`, `notificationMute`, solicitudes de borrado de cuenta | — |
| R3a | Evaluaciones (F12) con historial de ajustes; rol Admin del workspace | Grilla que suma evaluaciones |
| R3b | `promotion`, `promotionGrant`, `promotionRedemption`, `usageCounter`; restricciones | — |
| P1 / P2 | Tablas de las Fases 5 y 6 | Grilla que suma nube, Q&A y moderación |
| R4a | Biblioteca, carpetas, temas y plantillas | — |
| R4b | `planAccessLink`, **`purchaseWaitlistEntry`** (con país y moneda), registro de prueba usada por persona (D46), contenido del sitio | Promoción "Prueba de Completo 7 días" como dato |
| B1 (despliega vacía con R1b–R2b) | `subscription` (con `mode`, `version`, `endedReason`, `migratedFromPlanCode`), `subscriptionItem`, `pendingChange`, `renewalNotice`, `seatAssignment`, `discount`, `invoice`, `invoiceLine` (con `priceVersionId`), `invoiceTax`, `creditNote`, `customerBalance`, `customerBalanceEntry`, `paymentAttempt`, `manualPayment` (con retenciones, D50), `refund`, `paymentEvent`, `sellerFiscalProfile`, `billingProfile`, **`priceChangeNotice`**, `invoiceNumberSequence` | Vacías en producción hasta la sombra |
| B2 (despliega con R3b–P2) | `fiscalDocument`, `fiscalSequence`, `arcaAccessTicket`, `paddlePayout`, `reconciliationRun`, `reconciliationDiscrepancy`, `educationDomain`, `educationVerification` | — |
| R6 | Shares, invitaciones, comentarios y presencia (Fase 9) | — |

---

## 8. Lo que faltaba en el plan, ubicado

Se mantiene la tabla de la iteración 2 (privacidad, menores, backups, despliegue, entornos, soporte, accesibilidad, capacidad, costos, métricas, seguridad), con estos cambios:

| Tema | Qué se suma | Dónde |
|---|---|---|
| **Precios y consumidor** | Cláusula de ajuste por IPC en Términos (P0.2); aviso de 30 días con baja sin cargo; botón de baja; precio con y sin impuestos nacionales (Res. SIC 4/2025) | P0.2, B1, R4b, R5 |
| **Costos** | El presupuesto de R5 suma la comisión real de Mercado Pago y las retenciones de IIBB (C-07) para fijar los precios reales en R4a con margen | R4a |
| **Métricas de producto** | Conversión de prueba de 7 días a lista de espera (R4b) y a pago (R5); pilotos convertidos con precio fundador; MRR en ARS con y sin cupón fundador | R4b, R5 |
| **Operación de precios** | Revisión mensual del informe del IPC (desde R0b en `DRY_RUN`); propuestas trimestrales aprobadas en la consola (desde R4b) | R0b, R4b |

---

## 9. Mapa de dependencias

```mermaid
flowchart TB
  P0[P0 dominio, legales, bases]
  R0a[R0a Unión por código en staging] --> R0b[R0b Primera cuenta real]
  P0 --> R0b
  R0b --> R1a[R1a Primera clase + pilotos] --> R1b[R1b Identidad propia]
  R1b --> R2a[R2a Quiz y resultados] --> R2b[R2b Exportar, avisos, mis datos]
  R2b --> R3a[R3a Primera evaluación] --> R3b[R3b Evaluaciones completas]
  R3b --> P1[P1 Nube y abiertas] --> P2[P2 Escalas, ranking, Q&A]
  P2 --> R4a[R4a Biblioteca y plantillas] --> R4b[R4b Lanzamiento abierto]
  R4b --> R5[R5 Cobro en pesos]
  R5 --> R5b[R5b Cobro en dólares]
  R5 --> R6[R6 Equipos y planes divididos] --> R7[R7 MCP]

  C17[C17 Precios versionados + IPC DRY_RUN] --> O0[O0 CLI]
  R0b --> C17
  O0 --> O1[O1 consola base] --> O2[O2 promociones] --> O3[O3 consola completa + precios]
  O3 --> R4b
  B0[B0 trámites] --> B1[B1 modelo, cupones, pilotos] --> B2[B2 motores, conciliación, ensayo IPC staging]
  B2 --> AV[Aviso fundador S52]
  B2 --> SH[Sombra 6 semanas + ensayo IPC real]
  AV --> R5
  SH --> R5
  O3 --> O4[O4 suscripciones] --> R5
  R1a -.->|pilot:enroll| B1

  S4{{S4 Paddle}} --> R5b
  S6{{S6 cuentas institucionales}} --> R3a
  S7{{S7 push iOS}} --> R2b
  S8{{S8 reloj}} --> R0a
  S11{{S11 INDEC}} --> C17
  S12{{S12 Paddle por versión}} --> R5b
  S1{{S1 tiempo real}} --> R0a
```

Lectura: flechas llenas = "no puede empezar (o salir) sin"; la punteada indica que el registro de pilotos nace en R1a usando tablas adelantadas de B1. Con segunda célula, P1 y P2 dejan de depender de R3b y cuelgan de R2b.

---

## 10. Construir pensando en lo que viene

D1 a D38 de la iteración 2 siguen vigentes con estas correcciones:
- **D19 reemplazada**: ya no hay `planPrice`; el precio es `price` + `priceVersion` en el módulo `pricing` (D39), desde R0b.
- **D34 decidida**: `checkoutMode = WAITLIST` (P-79).
- **D38 ampliada** por D46 (prueba una vez por persona).

Nuevas:

| # | Decisión temprana | Release | Lo necesita | Qué evita |
|---|---|---|---|---|
| D39 | Módulo **`pricing`** separado: `pricing → entitlements`, `billing → pricing` | R0a (regla), R0b (tablas) | R4b, B1, R5 | Que `entitlements` dependa de `billing` o cargue montos (N-04) |
| D40 | `priceAdjustmentRule.mode` (`OFF`, `DRY_RUN`, `ON`) e `indexCode` con `USD_BNA_OFFICIAL` + `capBasisPoints` en `OFF` | R0b | R4b, P-76 | Probar el IPC recién con clientes; agregar la conversión BNA con una migración |
| D41 | Carga mensual del IPC por `PriceIndexProvider` y `DueWorkRunner` desde R0b | R0b | R4b, sombra, R5 | Un adapter de INDEC estrenado con plata real |
| D42 | `pilotOrganization` + cupón fundador atado a la organización desde la inscripción | R1a | R5, R6 | Reconstruir a mano quién fue piloto y con qué condiciones |
| D43 | Fin del beneficio de piloto = `max(salida de R5, aviso + 60 días)`, solo extensible | Aviso fundador | R5 | Que los pilotos queden en solo lectura sin poder comprar (H-02 para pilotos, N-09) |
| D44 | `subscription.mode` (`LIVE`, `SHADOW`): `SHADOW` no cobra, no da features y no notifica al cliente | B1 | Sombra, R5 | Probar en producción a costa de molestar a los pilotos o regalar features dobles (N-05) |
| D45 | `PlanPurchasability` por moneda: si el motor de esa moneda no está habilitado, el botón es lista de espera | R4b | R5, R5b | Un checkout en USD que no existe (N-02) |
| D46 | Prueba una sola vez por persona dueña, medida desde su primer workspace | R4b | R4b–R5 | Pruebas encadenadas creando workspaces nuevos (N-03) |
| D47 | Lista de espera con país y moneda | R4b | R5, R5b | Avisar "ya puedes comprar" a quien todavía no puede |
| D48 | `PriceDisplayPolicy`: precio final y sin impuestos nacionales según `sellerFiscalProfile` | R4b | R5, paso a responsable inscripto | Rehacer `/planes` y checkout al cambiar la condición fiscal |
| D49 | Net-30 solo por beneficio `billing.bank_transfer`, que otorga Finanzas | O4 | R5 | Que Soporte otorgue crédito a 30 días (N-11) |
| D50 | `manualPayment` con retenciones del pagador (monto, tipo, certificado) | B1 | R5 (universidades públicas) | Conciliación que no cierra con instituciones agentes de retención (N-15, a confirmar C-12) |

---

## 11. Resolución de hallazgos

### Hallazgos de la revisión crítica (estado acumulado)

| H-xx | Sev. | Estado en la iteración 2 | Estado en la iteración 3 |
|---|---|---|---|
| H-01 | Bloqueante | Resuelto (schema `0008b` en R0) | Resuelto. Ahora el precio también nace con su forma final (`price` + `priceVersion`, C17) |
| H-02 | Bloqueante | Resuelto (prueba por cuenta) | Resuelto. Se aplicó el mismo criterio a los pilotos: su fin de beneficio no puede caer antes de R5 (D43) |
| H-03 | Bloqueante | Resuelto (P0) | Resuelto. P0 sale de R0a: R0a vive en staging; P0 condiciona R0b |
| **H-04** | Alta | **Abierto** (elegir modo de pre-cobro) | **Cerrado** por P-79: `WAITLIST` en el seed (D34). Su variante por moneda (USD sin motor en R5) se cierra con D45 |
| H-05 | Alta | Resuelto | Resuelto. F12.9 pasa a R3b junto con las cuatro capas, así F12-84 y el resolver salen juntos |
| H-06 | Alta | Resuelto (CLI y consola por pasos) | Resuelto. O0 corre en el carril; R0a no tiene nada de operación |
| H-07 | Alta | Resuelto | Resuelto. El trigger `PRICE_IMMUTABLE` de la Fase 8 ya no compara con `now()`; los jobs de precios van por `DueWorkRunner` |
| H-08 | Alta | Resuelto | Resuelto (NOT.B, C, E en R2b) |
| H-09 | Alta | Resuelto | Resuelto. La prueba de 7 días y la lista de espera excluyen cuentas sin workspace |
| **H-10** | Alta | **Abierto en su detalle** (cómo habilitar Net-30) | **Cerrado** por P-78: beneficio por organización, otorgado solo por Finanzas (D49) |
| **H-11** | Alta | **Abierto** (depende de cada institución) | **Abierto**. S6 en R1a–R1b con la institución; criterio de entrada de R3a (S31); plan B email + código en R3a. Se cierra solo con la institución piloto real |
| H-12 | Alta | Resuelto (sombra) | Resuelto y reforzado: sombra de 6 semanas con precios versionados, fundador e IPC (sección 5) |
| H-13 a H-21 | Media | Resueltos | Resueltos. H-14: `billing.bank_transfer` queda en ningún plan de forma permanente (P-78). H-16: la audiencia de la prueba suma "una vez por persona" (D46). H-17: con pruebas de 7 días es más probable una evaluación que cruce el vencimiento; D35 la cubre. H-19: tabla de migraciones actualizada |
| **H-22** | Media | **Abierto** (contador) | **Abierto**. Pasa al checklist (C-01 a C-13) con fechas: las que cambian reglas de la Fase 8, antes de B2 (S31); la de transparencia fiscal, antes de R4b |
| **H-23** | Media | **Abierto** (abogado) | **Abierto y ampliado**: además de arrepentimiento y baja, preaviso de aumentos por IPC, Res. SIC 4/2025 y condiciones del precio fundador (A-01 a A-17). Fecha: antes de B2 las que cambian la máquina de reembolso; antes del aviso fundador (S52) las de precios |
| H-24 a H-28 | Media / Baja | Resueltos | Resueltos. H-26: el total de trazabilidad de las specs hoy es **1.109** (1.083 + F8-119 a F8-135 + F82-91 a F82-99), más los criterios nuevos de las iteraciones 2 y 3 (estimado: 50 a 70) |

Quedan abiertos **H-11, H-22 y H-23**, los tres por dependencias externas, con fecha límite y release que bloquean. Ninguno bloquea empezar R0a.

### Hallazgos nuevos de esta iteración (revisión propia)

| # | Sev. | Hallazgo | Resolución |
|---|---|---|---|
| N-01 | Alta | Con una prueba de **7 días**, el aviso obligatorio "7 días antes" de G-36 sale el mismo día en que empieza la prueba, y son dos emails obligatorios en una semana | Pregunta 1 |
| N-02 | Alta | R82.14 exige precios en USD para poner Completo `ON_SALE`, pero en R5 no hay motor en USD (P-80): un visitante del exterior vería un checkout inexistente (H-04 reaparece por moneda) | D45: compra por moneda; la lista de espera guarda moneda (D47) |
| N-03 | Media | La prueba "por cuenta" medida desde el workspace (D38) permitiría una prueba nueva por cada workspace que cree la misma persona | D46: una vez por persona dueña |
| N-04 | Alta | El modelo de precios no cabe ni en `entitlements` (no puede tener montos ni depender de `billing`) ni en `billing` (haría que la consola de planes importe cobro desde R0) | Módulo `pricing` (C17, D39) |
| N-05 | Alta | Una sombra con el precio fundador real enviaría avisos de cobro a los pilotos y, si diera features, duplicaría su beneficio | `subscription.mode = SHADOW` (D44) |
| N-06 | Media | `priceChangeNotice` referencia a `subscription`, que no existe hasta B1 | Nace con B1; antes, un cambio de precio solo afecta a `/planes` y el impacto da 0 suscripciones |
| N-07 | Media | `priceAdjustmentRule.active` no permite probar el cálculo con datos reales sin generar propuestas sobre precios de ejemplo | `mode` con `DRY_RUN` (D40) |
| N-08 | Media | P-82 dice "si se dan de baja y vuelven, lo pierden", pero no dice qué pasa si la suscripción vence por pagos rechazados (baja involuntaria) | Pregunta 2 |
| N-09 | Media | Si el aviso fundador fija una fecha y R5 se atrasa, los pilotos quedarían en Gratis sin poder comprar (H-02 para pilotos) | D43 |
| N-10 | Media | Ninguna spec modela el precio con y sin impuestos nacionales (P-76, Res. SIC 4/2025), y con monotributo no está claro qué monto mostrar como "sin impuestos" | D48 + C-08 y A-04 |
| N-11 | Baja | `entitlements.grants` lo tiene Soporte (CD-17); Net-30 es crédito y debería ser de Finanzas | D49 |
| N-12 | Baja | El seed de `0008b` pone `billing.bank_transfer` ✓ en la columna de Completo, contra P-70 y P-78 | Sección 12 |
| N-13 | Media | Releases de 90 a 180 criterios, imposibles en 4–6 semanas | Releases partidos (sección 4) |
| N-14 | Baja | Las pantallas de precios (F82.7) quedaban implícitas en O4, pero desde R4b hay precios reales y propuestas de IPC que aprobar | F82.7 en O3 |
| N-15 | Media | Universidades públicas y otras instituciones suelen ser agentes de retención: una transferencia Net-30 llega neta de retenciones y la conciliación no cerraría | D50, a confirmar con C-12 |
| N-16 | Baja | La iteración 2 numeró D-025 a D-027 decisiones que la Fase 8 ya usó para precios | Renumeración a D-034 a D-038 (sección 12) |

---

## 12. Cambios a specs que exige esta iteración

**No se aplicaron.** Siguen pendientes todos los de la sección 12 de la iteración 2, **salvo** estos que quedan obsoletos: el trigger `PRICE_IMMUTABLE` con `now()` (la Fase 8 ya lo cambió), la "decisión CD nueva si Gabriel elige `WAITLIST`" (ya decidida: pasa a ser obligatoria), la pregunta 3 sobre Net-30 (decidida) y la numeración D-025 a D-027 (reemplazada abajo). Se suman:

### [[Spec - Planes, límites y cobro]] (Fase 8)
- **Módulo**: el modelo de precios vive en `pricing` (D39), no en `billing`; `billing` lo consume.
- **`priceAdjustmentRule`**: `active boolean` → `mode varchar(7)` (`OFF` | `DRY_RUN` | `ON`); `indexCode` admite `USD_BNA_OFFICIAL` con `capBasisPoints int null` (tope por ajuste), solo en `OFF` hasta nueva decisión (P-76). Criterio nuevo: en `DRY_RUN` el job registra la evaluación (período, valor, monto que propondría) sin crear versiones.
- **Seed**: reglas `QUARTERLY` (P-76) sobre los 4 precios ARS, en `DRY_RUN` hasta los precios reales.
- **Aviso de cambio de precio**: el texto de `billing.price_change_notice` suma "Puedes desactivar la renovación sin cargo antes del {fecha}" con link directo (P-76).
- **Precio con y sin impuestos nacionales** (D48): F8.1 y F8.4 muestran los dos montos; criterio nuevo con monotributo y con responsable inscripto, valores según C-08.
- **Compra por moneda** (D45): checkout en USD sin motor habilitado → lista de espera; criterio nuevo.
- **Sombra** (D44): `subscription += mode varchar(6)` (`LIVE` | `SHADOW`), `endedReason += SHADOW_ENDED`; reglas de no cobro, no features y redirección de notificaciones; criterios nuevos en F8.15.
- **Net-30** (P-78): F8-55 y "Transferencia bancaria Net-30" se habilitan solo por beneficio de organización `billing.bank_transfer` con vigencia; se quita "Pro y Empresas".
- **`manualPayment`** (D50, pendiente de C-12): `+ withholdingCents bigint`, `withholdingType varchar(20)`, `withholdingCertificateBlobKey null`; la factura queda `PAID` cuando pago neto + retenciones = total.
- **Precio fundador** (P-82): `couponCode.maxRedemptions = 1`, el `discount` termina con la suscripción; regla de baja involuntaria según la pregunta 2; F8-132 suma el caso "se da de baja y vuelve: 409 `PROMO_CODE_NOT_APPLICABLE`".
- **Registro de decisiones**: D-034 "Net-30 solo por beneficio de organización"; D-035 "Precio fundador: un canje, termina con la suscripción, fin del beneficio piloto = `max(R5, aviso + 60 días)`"; D-036 "Compra y lista de espera por moneda"; D-037 "Facturación en sombra: no cobra, no da features, no notifica al cliente"; D-038 "Precio con y sin impuestos nacionales" (pendiente de C-08). Más D-020 a D-024 de la consola, todavía sin pasar.
- **Verificación**: ensayo trimestral en staging con dos trimestres simulados (sección 5).

### [[Spec - Consola de administración]] (Fase 8.2)
- **CD nueva** `checkoutMode = WAITLIST` ("Avisarme cuando pueda comprar"); R82.15 y R82.20 lo contemplan; seed de `COMPLETE` con `WAITLIST`; comando `PLAN_SET_CHECKOUT_MODE` para pasar a `SELF_SERVE` en R5.
- **Seed**: columna de Completo sin `billing.bank_transfer` (N-12).
- **Permisos**: otorgar `billing.bank_transfer` exige `billing.fiscal` (Finanzas o dueño), no `entitlements.grants` (D49).
- **F82.0** (CLI) suma los comandos de precios, IPC (`price-index:record`, `price-index:evaluate`) y pilotos (`pilot:enroll`, `pilot:schedule-benefit-end`).
- **F82.7** se construye en O3; la sección de reglas muestra y cambia el `mode`.
- **Pantalla de pilotos** (nueva, O3): lista con organización, fecha de ingreso, cupón, fin del beneficio y estado del aviso; acción "Extender fin del beneficio" (nunca acortar).
- **Métricas**: lista de espera por moneda, conversión de prueba a lista y a pago, pilotos convertidos, MRR ARS con y sin cupón fundador; reporte diario de sombra.

### [[Spec - Grilla de planes, promociones y beneficios]] (Fase 8.1)
- G-23 y la prueba: ejemplo con 7 días (P-77), audiencia por antigüedad de la organización **y** "dueño sin prueba previa" (D46).
- Avisos de fin (G-36) para beneficios de ≤ 7 días, según la pregunta 1.
- Beneficio de piloto: "equivalente a plan" sin fecha de fin hasta el aviso fundador.

### [[Spec - Notificaciones]]
- Clave nueva `plan.pilot_founder_offer` (categoría `PLAN`, obligatoria, ✉️ 🔔), a los Admins de la organización piloto, con fecha de fin y precio fundador; se reenvía si la fecha se extiende.
- `plan.purchase_available` (de la iteración 2) se envía por moneda (D47).
- `billing.*` de suscripciones `SHADOW` se redirigen al buzón de operación (D44).
- `admin.billing_alert` incluye `billing.price_index.stale` y `blocked`.
- Destinatarios "Todos los `PLATFORM_ADMIN`" → staff con el permiso correspondiente (ya pedido en la iteración 2).

### [[Spec - Sitio de marketing]] (Fase 10.1) y [[Spec - Biblioteca, plantillas, temas y onboarding]] (Fase 10)
- `/planes` con precio ARS con y sin impuestos nacionales y botón de lista de espera por moneda; chip "Prueba de Completo: te quedan N días" sobre 7.
- Propuesta comercial para instituciones con **referencia en USD solo informativa** (tipo de cambio cargado a mano en la propuesta, no guardado como precio).

### [[Spec - Evaluaciones]] (Fase 12)
- F12.9 se construye en R3b (junto con el resolver de cuatro capas); F12.5 y F12.8 también en R3b.

### [[Arquitectura - Monolito modular hexagonal]]
- Módulo `pricing` y su regla de dependencias; puerto `PriceIndexProvider` (adapter INDEC, carga manual, fake) en el catálogo desde R0b.

### [[Plan de implementación - Tribu MVP]]
- Releases y semanas de esta iteración; total de trazabilidad 1.109 + criterios nuevos.

---

## 13. Checklist de decisiones pendientes para el contador y el abogado

Fusiona lo que dejaron abierto P-59, P-76, H-22, H-23, la Fase 8 (marcas *validar con el contador* y *validar con un abogado*), la consola, la investigación del motor de facturación y esta iteración. "Bloquea" es el último momento en que la respuesta sirve sin retrabajo.

### Contador

| # | Pregunta | Origen | Qué cambia según la respuesta | Bloquea | ☐ |
|---|---|---|---|---|---|
| C-01 | Categoría de monotributo, tope anual y cuándo conviene pasar a responsable inscripto | P-49, H-22 | Si el tope se alcanza en el primer año, F8.18 pasa a R6; umbral de la alerta de la consola | B2 (S31) | ☐ |
| C-02 | Factura E **a Paddle por cada liquidación** (no por venta al cliente final); moneda `DOL` y cotización (RG 5616) | P-59, Fase 8 | Disparador del comprobante en R5b | B2 (S31) | ☐ |
| C-03 | Siendo responsable inscripto: ¿factura A a un monotributista? | P-59, Fase 8 | `FiscalDocumentTypeResolver` | Antes de pasar a RI | ☐ |
| C-04 | Total cero (cupón 100 %, sombra, beneficio) **sin comprobante** | P-59, D-015 | D-015 y la sombra | B2 (S31) | ☐ |
| C-05 | Régimen de cobro de exportación de servicios en USD (liquidación de divisas) | H-22 | R5b y la conciliación de liquidaciones | R5b | ☐ |
| C-06 | Plazo de conservación de facturas y comprobantes | H-22, C16 | Retención de backups y borrado de cuenta | R5 | ☐ |
| C-07 | IIBB: inscripción, convenio multilateral, retenciones por SIRTAC/SIRCUPA en Mercado Pago, percepciones | Investigación | Margen real; precios de R4a | R4a (S51) | ☐ |
| C-08 | Res. SIC 4/2025 (transparencia fiscal): qué monto mostrar como "precio sin impuestos nacionales" **siendo monotributista**, y cómo con responsable inscripto | P-76 | `PriceDisplayPolicy` (D48) | R4b (S56) | ☐ |
| C-09 | Net-30: emitir el comprobante **al facturar** (antes de cobrar) y anularlo con nota de crédito si no pagan | P-52 | D-005 | B2 (S31) | ☐ |
| C-10 | Comprobantes de la sombra solo en homologación: confirmar que no hay obligación fiscal por facturas simuladas | Esta iteración | Diseño de la sombra | Sombra (S55) | ☐ |
| C-11 | Con responsable inscripto: ¿precios ARS "IVA incluido" para todos, o "más IVA" para empresas? | Investigación (Q-7) | `pricesIncludeTax`, D-016, D48 | Antes de pasar a RI | ☐ |
| C-12 | Instituciones públicas como **agentes de retención** (IVA, ganancias, IIBB) al pagar por transferencia | N-15 | D50 y `manualPayment` | B1 (antes de S30) | ☐ |
| C-13 | Línea Educación: ¿algún tratamiento fiscal distinto para instituciones educativas exentas (condición IVA del receptor)? | Fase 8 | Condición del receptor en el CAE | B2 (S31) | ☐ |

### Abogado

| # | Pregunta | Origen | Qué cambia según la respuesta | Bloquea | ☐ |
|---|---|---|---|---|---|
| A-01 | **Preaviso de aumentos**: ¿alcanzan 30 días con baja sin cargo? ¿La cláusula de ajuste trimestral por IPC en Términos puede considerarse abusiva (art. 37 Ley 24.240)? | P-73, P-76, Fase 8 | Plazo de D-027 y texto de Términos | Aviso fundador (S52) | ☐ |
| A-02 | Botón de arrepentimiento y revocación de 10 días frente al reembolso de F8.6 (mensual sin reembolso) | H-23 | Máquina de estados del reembolso | B2 (S31) | ☐ |
| A-03 | Botón de baja (Res. 316/2018, Disp. 357/2021): ubicación y alcance | H-23 | F8.5 y el aviso de cambio de precio | B2 (S31) | ☐ |
| A-04 | Res. SIC 4/2025: forma de exhibir el precio con y sin impuestos en web y propuestas | P-76 | `/planes`, checkout, propuestas | R4b (S56) | ☐ |
| A-05 | Términos, privacidad, cookies, uso aceptable y política de reembolso (paquete mínimo) | P0.2 | Páginas legales | R0b (S6) | ☐ |
| A-06 | Inscripción de bases de datos (art. 21 Ley 25.326) | P0.3 | — | R0b (S6) | ☐ |
| A-07 | **Edad mínima** para tener cuenta (presentadores y alumnos); declaración de mayoría de edad hasta tener acuerdo con secundarios; LGPD para menores de 12 si se abre Brasil | P-71 | Registro de alumno; post-MVP de secundaria | R3a (S31) | ☐ |
| A-08 | Modelo de **acuerdo de encargado del tratamiento** con instituciones | P-71, P0.5 | Criterio de entrada de R3a | R3a (S31) | ☐ |
| A-09 | Transferencia internacional de datos a proveedores (email, Paddle, hosting) | Iteración 2 | Política de privacidad y contratos | R0b (S6) | ☐ |
| A-10 | Procedimiento de notificación de incidentes | Iteración 2 | Plan de incidentes | R3a (S31) | ☐ |
| A-11 | Condiciones del **precio fundador** ("mientras sigan suscriptos"): cómo redactar la promesa, qué la termina (baja voluntaria, involuntaria, cambio de plan, división de Completo) | P-82 | Texto de `plan.pilot_founder_offer` y Términos | Aviso fundador (S52) | ☐ |
| A-12 | Prueba de 7 días sin tarjeta y paso automático a Gratis: ¿algún requisito de información previa? | P-77 | Textos de la prueba | R4b (S56) | ☐ |
| A-13 | Lista de espera: base legal del email "Ya puedes comprar" (respuesta a un pedido, no publicidad) | P-79 | Consentimiento en el formulario | R4b (S56) | ☐ |
| A-14 | Contrato o términos para instituciones con Net-30 (orden de compra, mora, suspensión) | P-69, P-78 | Ciclo `PAST_DUE` de Net-30 | R5 | ☐ |
| A-15 | Paddle como vendedor legal: qué tiene que decir Tribu en su sitio y en sus términos | P-30 | Textos de R5b | R5b | ☐ |
| A-16 | Búsqueda y registro de la marca "Tribu" (o el nombre definitivo) antes de comprar el dominio | P0.1 | Nombre y dominio | R0b (S6) | ☐ |
| A-17 | Contenido de los usuarios: canal de denuncia y responsabilidad sobre presentaciones y respuestas | Iteración 2 (uso aceptable) | Uso aceptable y moderación | R4b (S56) | ☐ |

---

## 14. Riesgos y supuestos

### Riesgos principales

| Riesgo | Impacto | Mitigación |
|---|---|---|
| Tiempo real no escala | Sin producto | S1 en R0a; carga creciente en R1a, R2a, P1 |
| P0 se demora | R0b no sale a producción | R0a no depende de P0; trámites desde S-4 |
| Velocidad real menor que la supuesta | Todo el calendario se corre | Se mide en R0a y se recalibra; los cortes de respaldo de R1b y R3a ya están definidos |
| Paddle no acepta vendedor argentino | Sin USD | R5 en ARS; lista de espera USD abierta; R6 no espera |
| ARCA o Mercado Pago demoran | R5 se corre | B0, sombra en homologación, `PREAPPROVAL`; el fin del beneficio piloto se extiende solo (D43) |
| El adapter de INDEC cambia o falla | Propuestas de IPC sin datos | Carga manual por CLI y consola, alerta `stale`, `DRY_RUN` desde R0b |
| Prueba de 7 días convierte poco | Gratis sin vuelta | Lista de espera, embudo medido en R4b, extensión de prueba desde la consola |
| El precio fundador al 50 % en instituciones con muchas licencias | Ingreso menor al previsto | Pregunta 3 |
| Cuentas institucionales bloqueadas | Alumnos sin entrar | S6 + plan B (H-11) |
| Monotributo supera el tope | Cambio fiscal en mal momento | C-01 antes de B2; alerta en O4 |

### Supuestos
- **Equipo**: una célula principal de 2 a 3 personas (con agentes) en los releases y 1 persona en los carriles de operación y cobro. Velocidad supuesta: **~15 criterios de producto por semana** en la célula principal y **~5 por semana** en el carril. Se recalibra al cierre de R0a con la velocidad medida; si la real es menor, se aplican los cortes de respaldo antes de mover fechas.
- Las semanas no cuentan vacaciones ni el receso de verano de enero (afecta pilotos de educación: R1a y R3a deberían caer en período de clases; si no, se corre el piloto, no el desarrollo).
- Las entrevistas de P-40 terminan antes de R3a.
- Umbrales numéricos son propuestas (1.000 uniones, 300 votantes, 500 en quiz, 500 workspaces, 20 suscripciones, 5 % de la prueba a lista de espera, 50 % de pilotos convertidos).
- Los pilotos son ≤ 40 organizaciones (lo que justifica una sola fecha de fin de beneficio para todos sin generar un pico de soporte).
- Precios reales decididos en R4a con el ancla del IPC de ese momento.

---

## 15. Preguntas para Gabriel

Solo las decisiones de producto que quedan después de P-72 a P-82.

1. **Avisos de fin de la prueba de 7 días** (N-01). El aviso obligatorio de 7 días saldría el mismo día en que empieza la prueba.
   - a) Un solo aviso obligatorio **1 día antes**, más el chip con la cuenta regresiva visible desde el primer día y un email de bienvenida que ya dice "tienes 7 días". **(Recomendado: un email obligatorio por semana de prueba es suficiente y el chip hace el resto.)**
   - b) Avisos a **3 días y 1 día** antes.
   - c) Mantener 7 y 1 días (el de 7 sale con la bienvenida).

2. **Precio fundador ante una baja involuntaria** (N-08). P-82 dice que quien se da de baja y vuelve lo pierde. Si la suscripción de un piloto vence porque fallaron todos los cobros (día 8 del dunning):
   - a) Tiene **30 días para volver a suscribirse conservando el precio fundador**; después lo pierde. Solo la baja voluntaria lo hace perder de inmediato. **(Recomendado: una tarjeta vencida no es una decisión del piloto y la regla es simple de explicar y de probar.)**
   - b) Lo pierde igual que con una baja voluntaria.

3. **¿El 50 % fundador alcanza a todas las licencias de una institución piloto?** Hoy el cupón se aplica sobre el subtotal, así que una institución piloto que compre 200 licencias tendría las 200 al 50 % para siempre.
   - a) Sí, a todas las licencias mientras siga suscripta, como funciona hoy el cupón. **(Recomendado: las instituciones piloto son 1 o 2, es lo que se les puede prometer sin letra chica y no requiere cambiar el modelo de cupones.)**
   - b) Solo hasta la cantidad de licencias de su primera compra; las que agregue después van a precio de lista (requiere un tope de licencias en el cupón y criterios nuevos en la Fase 8).
