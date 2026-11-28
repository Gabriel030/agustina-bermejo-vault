---
proyecto: tribu
tipo: plan de implementación
estado: diseño
rama base: develop
---

# Plan de implementación — Tribu MVP

Índice del proyecto: [[Indice]] · Arquitectura y patrones: [[Arquitectura - Monolito modular hexagonal]]

## Método

Cada fase de abajo es una **rebanada vertical**: termina en algo que un presentador o un participante puede usar de punta a punta, con backend, frontend y tiempo real. Cada documento de fase es **autocontenido**. Quien implementa una fase lee solo su documento, este plan y el de arquitectura; nunca la conversación de diseño. Las fases están ordenadas por dependencia real. **Las fases son la especificación; lo que se entrega son releases**: la sección [[#Releases, cimientos y carriles]] agrupa las fases en releases con criterio de salida, los cimientos C1–C18 que nacen antes que ellas y los carriles de operación y de cobro que corren al lado (detalle y razones en [[Plan maestro - Iteración 6]], delta sobre las iteraciones 5 y 4).

Antes de escribir código, cada fase pasa primero por un **mockup aprobado** (Artifact revisado por `ux-advisor`), siguiendo la regla de "front primero": la pantalla se itera antes y el backend se deriva de lo que la pantalla necesita.

## Fases

| # | Fase | Qué entrega | Depende de |
|---|---|---|---|
| 0 | Cimientos C1–C18 (ver [[#Releases, cimientos y carriles]]), con el [[Sistema de diseño y biblioteca de componentes]] como C4 | Monorepo y CI, contratos, i18n, puertos con suite de contrato, outbox y `DueWorkRunner`, `Clock`, entitlements, notificaciones, auditoría, CLI de operación, precios versionados y entornos. Del sistema de diseño: tokens (incluido motion medido sobre la referencia), catálogo de componentes en `packages/ui` con Storybook y lint que impide estilos o animaciones propios en las pantallas. Se arranca con el mockup de la Fase 1 y crece con cada fase | — |
| 1 | [[Spec - Sesión en vivo y unión por código]] | Monorepo, login del presentador, presentación mínima, iniciar una sesión con código de 8 dígitos y QR, unión anónima con nombre y avatar, contador en vivo. Puertos de tiempo real, cache, observabilidad y jobs (`JobScheduler`) con sus adapters propios y su suite de contrato. Módulo `notification` (núcleo y email), `outbox_event` y el `Mailer` | — |
| 2 | [[Spec - Editor y opción múltiple en vivo]] | Editor de tres zonas, slides de opción múltiple y de texto, reordenar, resultados en vivo con cuatro visualizaciones, ocultar respuestas, reglas de bloqueo cuando hay resultados | 1 |
| 3 | [[Spec - Modo presentación]] | El presentador marca el ritmo: navegación, atajos, cuenta regresiva, instrucciones de unión, pantalla en blanco, herramientas de sesión, reconexión del participante en la slide correcta | 2 |
| 4 | [[Spec - Quiz competitivo]] | Select Answer y Type Answer con las 7 fases, puntaje por tiempo o fijo, ranking automático, ganador | 3 |
| 5 | [[Spec - Nube de palabras y respuestas abiertas]] | Word Cloud con normalización y escala logarítmica animada; Open Ended con votos; puerto de moderación de contenido | 3 |
| 6 | [[Spec - Escalas, ranking y preguntas de la audiencia]] | Scales, Ranking y Q&A (votos, marcar respondida, moderación) | 3 |
| 7 | [[Spec - Resultados, historial y exportación]] | Historial de sesiones, resumen, resultados por pregunta y por participante, exportación a Excel y PDF. Puertos de archivos y de render; campana, push y preferencias de notificaciones | 2 (se completa con 4–6) |
| 8.1 | [[Spec - Grilla de planes, promociones y beneficios]] | Catálogo de features, planes como datos (al lanzar: Gratis y Completo), grilla por plan editable y versionada, promociones con fecha (plan, segmento, organización, código), beneficios y restricciones por organización, panel de administración y simulador | 7 |
| 8 | [[Spec - Planes, límites y cobro]] | Precios ARS/USD mensuales y anuales, checkout por licencias con descuento por volumen, suscripciones, paywalls, línea educativa con verificación, precios versionados con ajuste por IPC. Puertos de pagos, motor de cobro, comprobantes e índice | 8.1 |
| 8.2 | [[Spec - Consola de administración]] | Consola en `admin.tribu.app` con staff, roles y 2FA; planes como datos; grilla de tildes; gestión de suscripciones; métricas; auditoría | 8.1 (bloques a–c y f) y 8 (bloques d y e) |
| 9 | [[Spec - Colaboración y comentarios]] | Workspace, roles, invitación por link con token, ver/comentar/editar, comentarios por slide con menciones. Usa el `Mailer` y el módulo `notification` (Fases 1 y 7) | 2 (el rol "editar" se habilita con 8) |
| 10 | [[Spec - Biblioteca, plantillas, temas y onboarding]] | Home y marketing con SEO, mis presentaciones con carpetas, plantillas, temas, onboarding en tres pasos, 404 | 2 |
| 10.1 | [[Spec - Sitio de marketing]] | Mega-menú del sitio público, plantilla de página de función y páginas por solución, con SEO | 10 |
| 12 | [[Spec - Evaluaciones]] | Modo evaluación del quiz: en vivo y a ritmo propio con fecha límite, alumnos con cuenta, nota 1–10, revisión y publicación, reportes y exportación de notas (LTI queda para la fase siguiente) | 4, 7, 8.1, 9 |
| T | [[Spec - Multilenguaje (i18n)]] | Transversal desde la Fase 1: catálogos en `packages/i18n`, idioma y huso en el perfil (Automático por defecto), idioma del participante por presentación, SEO multilenguaje, CI de claves | — |
| T | [[Spec - Notificaciones]] | Transversal desde la Fase 1: catálogo cerrado de avisos, campana, email y push, preferencias, baja en un clic, avisos de cobro y de la consola | — |
| 11 | [[Spec - Integración con IA (MCP)]] | Servidor MCP propio (OAuth 2.1) para crear y leer presentaciones desde Claude o ChatGPT, con análisis de costo | 2, 7, 8.1 |

Las fases 5, 6 y 7 son independientes entre sí y pueden ir en paralelo una vez terminada la 3 (la 7, una vez terminada la 2). Lo mismo pasa con la 9 y la 10.

## Releases, cimientos y carriles

Resumen operativo del plan maestro **convergido en la iteración 6**: lo vigente es [[Plan maestro - Iteración 6]], que es un delta sobre [[Plan maestro - Iteración 5]] y esta sobre [[Plan maestro - Iteración 4]] (la 6 manda sobre la 5 y la 5 sobre la 4), más las decisiones P-94 a P-101 del [[Indice]]. Ante cualquier diferencia, manda el plan maestro. Las semanas tienen fecha absoluta con **S1 = lunes 4-ene-2027**; si S1 cambia, todo se corre igual, y las olas y la fecha límite de la preventa se recalculan con sus reglas (D73). El tamaño se mide en **puntos** (S = 1, M = 2, L = 4) y cada release tiene 5 semanas de trabajo como máximo más 1 de margen (≤ 100 puntos). El límite se controla dos veces: **al planificar**, con 1,3 puntos por criterio, y **al etiquetar** (P0.6), sumando criterios, cimientos y spikes del release; todo release tiene su **corte de respaldo escrito antes de empezar**. Cada release tiene una **salida técnica**, que destraba el siguiente, y una **salida de valor**, que se mide después y no frena el desarrollo.

### Cimientos (antes "Fase 0")

Cada cimiento entra con su **estructura completa** (modelo, tablas con su forma final, puertos con suite de contrato y al menos un uso real, o la interfaz apagada con su test si todavía no hay consumidor) y su **funcionalidad** se completa en el release que la usa.

| # | Cimiento | Estructura en | Funcionalidad completa en |
|---|---|---|---|
| C1 | Monorepo y CI: `dependency-cruiser` (con `billing → pricing → entitlements` y `notification` como único importador de `MAILER`), `traceability`, escaneo de dependencias y secretos, `TRIBU_API_SURFACE` | R0a | `apps/admin` y `api-admin` con la consola web |
| C2 | `contracts` + `ErrorCode` + `PlanCode` string (`requiredPlan` nullable; `seats` sin tope en el esquema y 422 `SEATS_ABOVE_SELF_SERVE_LIMIT` arriba de `MAX_SELF_SERVE_SEATS`, D61; `planCode` desconocido → 400 `VALIDATION_ERROR`, conocido y no comprable → 409 `PLAN_NOT_AVAILABLE`, D74) | R0a | R0b |
| C3 | i18n | R0a (I18N.A–B), R0b (I18N.C–D) | I18N.E en R1b, F en R2b, G en R4a, H–I en R4b |
| C4 | Sistema de diseño + WCAG 2.2 AA con axe | R0a | Crece con cada release |
| C5 | Puertos con suite de contrato | R0a (Fase 1, `Clock`, `JobScheduler`); R0b (`Mailer`, `MailDeliveryFeedback`, `OutboxDispatcher`, `StaffIdentityProvider`, `PriceIndexProvider`) | `BlobStorage` R1b; `WebPushSender` y `DocumentRenderer` R2b; `ContentModerator` P1; `PaymentGateway`, `BillingEngine` e `InvoiceIssuer` en K3–K4 solo con adapters ARS (Mercado Pago y transferencia; Mobbex post-MVP, P-100); Paddle y `wsfexv1` en R5b |
| C6 | Outbox, cola y `DueWorkRunner` | R0a (`DueWorkRunner`), R0b (outbox) | R2b, R3a, cobro |
| C7 | `Clock` en app, base y cola (sin `now()` en SQL de negocio; `OffsetClock` solo en staging) | R0a | Cada release con tiempo |
| C8 | Entitlements, módulo propio (planes como datos, seed `FREE` + `COMPLETE` con `checkoutMode = WAITLIST`; `organizationGrant` con `source` y `sourceRef`) | R0b | R3b (cuatro capas), R4b (prueba de 7 días), R5 (suscripciones) |
| C9 | Multi-tenant y workspace perezoso (P-67) | R0a | R3a (Admin), R6 |
| C10 | Notificaciones NOT.A y NOT.D | R0b | R2b (NOT.B, C, E), R3a, R4b, R4c (NOT.F) |
| C11 | `adminAuditLog` + historial de dominio | R0b | Consola web, R3a, R5 |
| C12 | Observabilidad y eventos de producto (catálogo cerrado) | R0a (técnica), R0b (eventos) | R1a (tablero de pilotos), R4b (embudo), R5 (conversión) |
| C13 | Operación por comandos y CLI auditada (P-68) | R0b | O3a, O3b, O4 |
| C14 | Seguridad base | R0a | Intrusión antes de R3a y de R5 |
| C15 | Datos personales (`PersonalDataContributor`) | R0b | R2b, R3a |
| C16 | Backups, migraciones expandir / contraer, entornos | R0a (versión de staging, dentro de los puntos de R0a), R0b | R1a (drenaje), R3a (demo comercial), R5 (conservación fiscal) |
| C17 | Precios versionados (módulo `pricing`), adelgazado | R0b (tablas, seed, `PriceIndexProvider`, IPC en `DRY_RUN`) | K2 (`price:publish`), K3 (máquina de estados completa y comandos), reglas en `ON` desde D-AC; ajuste por IPC solo `QUARTERLY` en el MVP (P-76, D75) |
| C18 | Entornos `local`, `staging`, `shadow`, `production` con adapters por `TRIBU_<PORT>_PROVIDER`, sin `if` por entorno; lo visible por entorno sale de `TRIBU_ENV_BANNER` y `TRIBU_SHADOW_TOOLS_ENABLED` (D76) | R0a (variante `staging`, dentro de los puntos de R0a), R0b | `shadow` en K6 (preparación S68–S69, ventana S70–S77) |

### Hitos

| Hito | Definición | Fecha prevista |
|---|---|---|
| Estimación de R0a | Gabriel + un agente estiman S/M/L los criterios de R0a con cimientos (C1, C16, C18) y spikes (S5, S8), y escriben el corte de respaldo (P-97) | 31-dic-2026 |
| Validación de R0a | La célula valida la estimación; si pasa de 100 puntos, aplica el corte de respaldo, que va a **R4a** (P-99). S1 no se mueve | 4 y 5-ene-2027 (S1) |
| Tanda de diseño de la preventa | Contador y abogado: C-01, C-12, C-13, C-15, C-16, C-20, A-02, A-03, A-18 | 5-abr-2027 (S14) |
| D-PV | Apertura de la preventa: primera `prepaidSale` con `quoteSentAt` cargado por `presale:mark-sent` | S24 · 14-jun-2027 |
| D-PI | Primer ingreso: primera `prepaidSale` en `PAID` | Entre S24 y S28 (14-jun a 18-jul-2027) |
| Cierre de la ola 1 | Último día para presupuestar (D73) | 31-oct-2027 (o D-PV + 139 días, con tope 30-nov-2027) |
| Etiquetado de P1 y P2 | Corte de ~5 puntos de cada uno (P-96), elegido con el ranking de P-101 | 19-nov-2027 |
| Ola 2 | Abre 7 días después de publicada la lista de R4a (nunca antes del 14-feb) y dura 46 días, nunca después de D-LA − 1 (D73) | 14-feb → 31-mar-2028 |
| F82.1 en staging | Base de la consola (acceso, 2FA, estructura de `apps/admin`); entrada de R4o | Fin de S59 · 20-feb-2028 |
| D-LA | Lanzamiento abierto: primer día de R4b (`launch:open`); corte de inscripción de pilotos | S68 · 17-abr-2028 |
| Ventana de la sombra | Muestra semanal + 30 días de invariantes | S70–S77 · 1-may → 25-jun-2028 (estirable a S78, 2-jul) |
| D-AC | **Inicio de R5**: `checkout:open-ars` pone la compra en ARS en `SELF_SERVE` y registra `checkoutOpenedAt` | S79 · 3-jul-2028 |
| D-PC | Primer cobro del motor a una organización `CUSTOMER` sobre una factura `ENGINE` (las `PREPAID_IMPORT` no cuentan) | S79 · 3-jul-2028 (o cuando ocurra) |
| D-PA | Primer peso acreditado de ese cobro | 21-jul-2028 |
| D-FB | Fin del beneficio de los pilotos = inicio de la cobertura prepaga de cada piloto con preventa (P-94): `max(checkoutOpenedAt + 30 días, founderNoticeSentAt + 60 días)`; solo se extiende | 2-ago-2028 (aviso fundador en S70, 1-may-2028) |
| Fecha límite de cobertura de pilotos | Por venta (`coverageStartDeadline`): desde ese día, si la cobertura no empezó, reembolso completo a pedido y aviso por email y en la app (P-94, P-98) | 2-oct-2028 para la ola 1, si S1 no se corre |

Con una segunda célula (variante, no elegida): D-LA = S64 (20-mar-2028), D-AC = S70 (1-may-2028), D-FB = 2-jun-2028.

### Releases

| Release | Nombre | Contenido | Criterios / puntos | Semanas | Fechas |
|---|---|---|---|---|---|
| R0a | Unión por código en staging | Fase 1 núcleo + cimientos de R0a (C1, C16 y C18 de staging) + spikes S5 y S8 | ~65 / ~85 + cimientos y spikes (estimación 31-dic-2026) | 5 + 1 | S1–S6 · 4-ene → 14-feb-2027 |
| R0b | Hito interno: primera cuenta real en producción | Resto de la Fase 1 + cimientos de R0b | ~64 / ~83 | 4 + 1 | S7–S11 · 15-feb → 21-mar-2027 |
| R1a | Primera clase interactiva | F2 y F3 núcleo + drenaje + pilotos | ~75 / ~98 | 5 + 1 | S12–S17 · 22-mar → 2-may-2027 |
| R1b | Clase con identidad propia | F2 y F3 resto + I18N.E (sin "Herramientas" de F3) | ~72 / ~94 | 5 + 1 | S18–S23 · 3-may → 13-jun-2027 |
| R2a | Quiz y resultados | F4 + resultados e historial de F7 (sin comparación) + grupo en Gratis. D-PV en S24 | ~72 / ~94 | 5 + 1 | S24–S29 · 14-jun → 25-jul-2027 |
| R2b | Exportar, avisos y mis datos | F7 resto + NOT.B, C, E + I18N.F + datos personales | ~76 / ~99 | 5 + 1 | S30–S35 · 26-jul → 5-sep-2027 |
| R3a | Primera evaluación a ritmo propio | F12 para rendir y publicar + Admin del workspace + ingreso por código | ~75 / ~98 | 5 + 1 | S36–S41 · 6-sep → 17-oct-2027 |
| R3b | Evaluaciones completas | F12 en vivo, seguimiento, XLSX, límites (F12.5, F12.8, F12.9) + resolver de cuatro capas | ~60 / ~78 | 4 + 1 (S47 de holgura, colchón de P1 y P2) | S42–S47 · 18-oct → 28-nov-2027 |
| P1 | Nube, abiertas y herramientas | Fase 5 + "Herramientas" de F3, menos el corte de P-96 | ~50 / ~60 después del corte | 3 + 1 | S48–S51 · 29-nov → 26-dic-2027 |
| — | Receso del equipo | — | — | 2 | S52–S53 · 27-dic-2027 → 9-ene-2028 |
| P2 | Escalas, ranking y Q&A | Fase 6, menos el corte de P-96 | ~50 / ~60 después del corte | 3 + 1 | S54–S57 · 10-ene → 6-feb-2028 |
| R4a | Biblioteca y plantillas | Fase 10 + I18N.G + demo comercial; lista de precios revisada el 7-feb-2028 (último ajuste manual antes de D-AC, D71); destino del corte de respaldo de R0a (P-99) | ~66 / ~86 | 5 + 1 | S58–S63 · 7-feb → 19-mar-2028 |
| R4o | Consola de operación completa | O3b: F82.2, F82.3, F82.5 y las pantallas de promociones de la Grilla, sobre F82.1. Entrada: R4a y F82.1 al 100 % en staging. Recibe de K5 solo lo que quede de O3a en el control de S63, hasta 20 puntos, en su semana de margen | ~45 / ~60 | 3 + 1 | S64–S67 · 20-mar → 16-abr-2028 |
| R4b | Lanzamiento abierto (D-LA) | Fase 10.1 + resto de 8.1 + prueba de 7 días (P-86) + lista de espera + precio con y sin impuestos + centro de ayuda + I18N.H–I. Entrada: R4o y O3a. Lista de precios congelada desde D-LA (D71); aviso fundador en S70 | ~70 / ~91 | 5 + 1 | S68–S73 · 17-abr → 28-may-2028 |
| R4c | Checkout en pesos | F8.1, F8.3 a F8.7 de cara al cliente + NOT.F, detrás de la lista de espera. Importación en lote de las ventas no piloto con `presale:import --pending` desde S74 (D79) | ~55 / ~72 | 4 + 1 | S74–S78 · 29-may → 2-jul-2028 |
| R5 | Cobro en pesos: apertura y operación | D-AC + O4 en producción; no construye. Salida técnica: 0 facturas del motor por períodos ya cubiertos por la preventa, 0 coberturas de preventa vencidas con el checkout cerrado y 0 suscripciones importadas en `PAST_DUE` antes de D-AC | — | — | Desde S79 · 3-jul-2028 |
| R5b | Cobro en dólares | Paddle, factura E, conciliación USD (carril) | ~20 / ~40 | Carril 7 + 1 | Carril S79–S86; apertura ≥ S87 · 28-ago-2028, si S4 confirma |
| R6 | Equipos y planes divididos | Fase 9 + planes divididos. Una preventa importada conserva su versión de grilla por GD-2 (`subscription.gridVersionId` = la de la venta) y recibe lo nuevo por GD-1 (D66) | ~70 / ~91 | 5 + 1 | S79–S84 · 3-jul → 13-ago-2028 |
| R7 | IA (MCP) | Fase 11 | ~28 / ~40 | 2 + 1 | S85–S87 · 14-ago → 3-sep-2028 |

**Corte de respaldo de R0a** (P-97, P-99). Si la estimación del 31-dic-2026 pasa de 100 puntos, el 5-ene-2027 se aplica en este orden hasta quedar en 100, y lo recortado va a **R4a** (unos 14 puntos libres), no a R0b; ninguna fecha se mueve:
1. I18N.B (segunda etapa de i18n de R0a); puede ir antes, a R1b o R2a, si su etiquetado le encuentra lugar.
2. La reconexión al matar la api, como criterio de salida.
3. El arnés de carga de 1.000 participantes (R0a mide 300).

**Camino crítico.** Hasta D-LA manda la célula: R4a → R4o → R4b, con O3a (K5) terminando en S67, sin holgura, protegida por el control de S63. Hasta D-AC: R4c (termina en S78). D-LA (17-abr-2028) y D-AC (3-jul-2028) no se mueven con P-96.

### Carriles

**Operación (consola).** O0: CLI auditada desde K1 (S7), que crece en cada bloque (incluidos los comandos `presale:*`, `pilot:*`, `shadow:*` y el job `presale:extend-pending-coverage`). **O3a**: consola web para el lanzamiento (staff con 2FA, clientes en lectura, beneficios, auditoría, precios, pilotos, lista de espera, tope fiscal y olas de la preventa, "días de cobertura regalados"), en K5 (S56–S67, ~65 puntos), con **F82.1 primero** (S56–S59); es criterio de entrada de R4b. **O3b**: planes, grilla, simulador, promociones, restricciones, métricas y "Regalar plan", en la célula, en **R4o** (S64–S67). O4: suscripciones y facturación, en staging en K4 y en producción antes de D-AC; MRR y métricas excluyen `PREPAID_IMPORT` (D69). Toda la consola web llega antes del lanzamiento abierto (P-68, P-93).

**Cobro** (una persona dedicada; capacidad planificada de 5,6 puntos por semana):

| Bloque | Semanas | Capacidad | Puntos | Qué entrega | Corte de respaldo |
|---|---|---|---|---|---|
| B0 | S-4 a S11 | — | — | Trámites (AF-00 el 18-dic-2026, AF-08a "Pagos automáticos" el 21-dic-2026, Paddle, ARCA de homologación) y spikes | — |
| K1 | S7–S11 | 28 | ~28 | CLI auditada (O0), tablas de precios, seed, IPC en `DRY_RUN` | El informe mensual del IPC pasa a K2 |
| K2 | S12–S19 | 44,8 | ~44 (reestimar el 12-feb-2027 contra ≤ 40,3) | Pilotos (`pilotOrganization`, cupones, `pilot:enroll`, `pilot:extend-benefit` con tope en la fecha límite, D77), `price:publish` y la rebanada de **preventa** desde S15: `prepaidSale`, olas (`presaleWave` con `coverageStartDeadline`, D73), tope fiscal con dato al día (D62, D78), `presale:quote`, `presale:mark-sent`, grant `PREPAID` de plan (D66) y página `/preventa` | `presale:report` por mes pasa a K3 |
| K3 | S20–S35 | 89,6 | ~90 (reestimar el 12-feb-2027 contra ≤ 80,6) | Resto de C17, modelo de cobro (suscripciones, facturas, licencias, prorrateo, avisos de cambio de precio, cupones), importación de la preventa (`presale:import --pending`, D79), aviso de precio al importar (D64), `presaleCoverageExtension` y el job `presale:extend-pending-coverage` con sus resguardos (D72), `presale:activate-coverage` y `subscription.gridVersionId` desde la venta (D66) | La vista de impacto de precios de F8.21 pasa a K4 (o a K6) |
| K4 | S36–S55 | 100,8 | ~100 | Motor ARS: `InHouseBillingEngine`, Mercado Pago, transferencia con retenciones, ARCA `wsfev1`, conciliación, O4 en staging; cifrado y seudonimización del export de la sombra con el spike S14 | Refuerzo con una persona de la célula |
| K5 | S56–S67 | 67,2 | ~65 | Consola web O3a, F82.1 primero; control en S63 | Lo que quede, a la célula en S67 (semana de margen de R4o); nunca después de D-LA |
| K6 | S68–S78 | 61,6 | ~40 + operación (a reestimar) | Preparación de la sombra en S68–S69 (`shadow:seed-subscriptions`, `shadow:record-sample`, credenciales por entorno, banda por configuración, D76), sombra S70–S77, cobros reales internos (altas el 10-abr-2028), `educationVerification` manual, `billing.prepaid_refund_available` (P-98), aviso fundador, O4 en producción, `checkout:open-ars` | — (la holgura es para operación) |
| B3 | D-AC (S79) | — | — | `checkout:open-ars`: fija D-FB y `coverageStartsAt` de los pilotos (P-94), el fin definitivo de los no piloto (D72) y `validUntil` de los códigos fundador (P-89); corre `presale:import --pending` | — |
| R5b | S79–S86 | — | ~40 | USD | — |

**Preventa** (P-83 a P-95). Dos olas (P-92, D73). Los pilotos pagan el 50 % del precio anual vigente y su año empieza en D-FB, nunca antes de D-AC; desde la fecha límite impresa en la factura, si no empezó, tienen reembolso completo a pedido y un aviso por email y en la app (P-94, P-98). Los no piloto pagan el precio anual menos 20 % el primer año (P-88), cubren desde el pago y, mientras el checkout no abra, ninguna cobertura termina: el job diario `presale:extend-pending-coverage` la extiende 30 días cuando llega a 7 días de su fin (D72). Gabriel opera la preventa con 12–15 horas por semana durante las olas (P-95).

**Recalibración del carril**: mediciones en S27, S42 y S48 contra 5,6 puntos por semana. Si al etiquetar (12-feb-2027) algún bloque queda por encima del 90 % de su capacidad, basta una medición por debajo de 5,0 (la de S27) para aplicar los cortes de respaldo y decidir el refuerzo de K4 antes de S36; si ninguno pasa del 90 %, hacen falta dos mediciones seguidas. Nunca se recortan la sombra, los cobros internos ni la importación de la preventa.

### Migraciones por release

Las tablas nacen con su forma final y sin `default now()`; toda migración sigue expandir / contraer. Las migraciones son las mismas en los cuatro entornos.

| Release | Tablas que nacen o cambian | Notas |
|---|---|---|
| R0a | Better Auth de la app; `presentation` (con `participantLocale`), `liveSession` (con `accountRequired`), `participant` (con `userId`), slides mínimas; `dueWork`; tablas de pg-boss | — |
| R0b | `outbox_event`; núcleo de `notification`, `notificationDelivery`, `emailSuppression`, `emailFeedbackEvent`; `feature`, `plan`, `planGridVersion`, `planGridCell`, `organizationGrant`; `price`, `priceVersion`, `priceVersionStatusChange`, `priceAdjustmentRule`, `priceIndexValue`, `priceAdjustmentEvaluation`; tablas de staff, `adminActionPreview`, `adminAuditLog` (con `surface`); `productEvent` | Seed: `FREE`, `COMPLETE` (`WAITLIST`), grilla `v1`, 8 precios con versión `INITIAL`, 4 reglas `QUARTERLY` en `DRY_RUN`. Nunca existen `planPrice`, `entitlementAudit` ni `account.platformRole` |
| R1a | Tablas núcleo de F2 y F3; `pilotOrganization` (con `enrolledAt`, `founderNoticeSentAt`, `benefitEndsAt`), `coupon`, `couponCode` | El tope y el corte de pilotos se validan en el comando |
| R1b | `asset` y resto de F2 y F3 | Grilla `v2` |
| K2 (despliega con R1b) | `organizationGrant += source, sourceRef, gridVersionId null` (`source` suma `PREPAID`); `sellerFiscalProfile += manualPointOfSale` (adelantada de K3); `prepaidSale` (con `coverageStartDeadline`, `coverageStartsAt null`, `discountId null`, `waveId`, `quoteSentAt`); `presaleWave` (con `coverageStartDeadline`); `presaleFiscalCap` (con historial); `fiscalTurnoverEntry` | El grant `PREPAID` usa `planCode` (columna existente); `gridVersionId` solo en grants `PREPAID`. Detalle en [[Plan maestro - Iteración 6]] |
| R2a | Quiz (F4) y resultados (F7) | — |
| R2b | `export`, bandeja y preferencias de notificaciones, `pushSubscription`, `notificationMute`, solicitudes de borrado de cuenta | — |
| K3 (despliega con R2a–R2b) | `subscription` (con `version`, `endedReason`, `migratedFromPlanCode`), `invoice` (con `origin` `ENGINE` \| `PREPAID_IMPORT`), `invoiceLine`, `creditNote`, `discount` (con `endedReason`), `priceChangeNotice`, `billingProfile`, `manualPayment`, `paymentAttempt`, `refund` y el resto del modelo de cobro; `organization += accountKind`; `presaleCoverageExtension` (venta, `targetKind` `GRANT`/`SUBSCRIPTION`, `targetId`, fin anterior, fin nuevo, motivo `CHECKOUT_PENDING`/`CHECKOUT_OPENED`, `createdAt` desde el `Clock`) | Vacías en producción hasta los cobros internos, salvo las importaciones de la preventa |
| R3a | Evaluaciones (F12) con historial de ajustes; rol Admin del workspace | Grilla que suma evaluaciones |
| R3b | `promotion`, `promotionGrant`, `promotionRedemption`, `usageCounter`; restricciones | — |
| K4 (despliega con R3b–P2) | `fiscalDocument`, `fiscalSequence`, `arcaAccessTicket`, `reconciliationRun`, `reconciliationDiscrepancy`, `educationVerification` | — |
| P1 / P2 | Tablas de las Fases 5 y 6 | Grilla que suma nube, Q&A y moderación |
| R4a | Biblioteca, carpetas, temas y plantillas | — |
| R4o | Ninguna: usa las tablas de 8.1 y 8.2 que ya existen | — |
| R4b | `planAccessLink`, `purchaseWaitlistEntry` (con país y moneda), registro de prueba usada por persona, contenido del sitio | Promoción "Prueba de Completo 7 días" como dato. En la variante con segunda célula, `purchaseWaitlistEntry` nace en R4c |
| K6 | `shadowSample` en la migración común | Vacía en producción; ningún entorno tiene tablas exclusivas (D76) |
| R5b | `paddlePayout` | — |
| R6 | Shares, invitaciones, comentarios y presencia (Fase 9) | — |

## Stack (decidido el 27-nov-2026)

TypeScript de punta a punta y autoalojado, sin depender de proveedores por ahora. El motivo: un solo lenguaje, **tipos compartidos entre front y back** (el contrato se define una sola vez y el compilador marca los dos lados), builds rápidos y SEO real con Next.js. Java queda descartado para este producto: tiene más ceremonia por feature y builds lentos, y no hay lógica de negocio pesada que lo justifique.

| Capa | Elección | Alternativa externa para escalar (ya prevista por puerto) |
|---|---|---|
| Web (marketing con SEO + app) | **Next.js (App Router)**, `output: 'standalone'`, Tailwind v4, shadcn/ui, Motion, d3-cloud, Recharts, TanStack Query, next-intl | Vercel (sin cambios de código) |
| API y tiempo real | **NestJS** (REST + gateway de **Socket.IO**) | Ably / Pusher (adapter `RealtimeGateway`) |
| Contratos | **zod** en `packages/contracts`, compartido | — |
| Base de datos | **Postgres** + **Drizzle** (SQL explícito, migraciones versionadas) | Neon / RDS (solo cambia la URL) |
| Cache, rate limit y presencia | **Redis** autoalojado (en desarrollo, el adapter en memoria) | Upstash / ElastiCache |
| Jobs y colas | **pg-boss** (cola sobre el mismo Postgres, sin infraestructura nueva) | BullMQ + Redis, SQS |
| Autenticación | **Better Auth** (email, Google, organizaciones); una segunda instancia para el staff de la consola, con `twoFactor` | Clerk / Auth0 (adapter `IdentityProvider`) |
| Archivos | Disco local o MinIO autoalojado (API S3) | S3 / R2 |
| Email y push | SMTP (Mailpit en desarrollo); **Resend** en producción al lanzar; plantillas con **React Email**; push con **`web-push`** (VAPID) en la API | SES / Postmark |
| Pagos | ARS: motor propio con **Mercado Pago** y transferencia, comprobantes de ARCA (Fase 8, P-56). USD: **Paddle** como vendedor legal, en R5b (P-30, reemplaza a Stripe) | Mobbex como segunda pasarela ARS (post-MVP, P-100) |
| Observabilidad | OpenTelemetry + logs JSON (pino) | Grafana Cloud / Sentry / Datadog |
| Tests | Vitest, Testcontainers, Playwright | — |
| Deploy | Docker Compose en un VPS (`web`, `admin`, `api`, `api-admin` con la misma imagen que `api` y `TRIBU_API_SURFACE=admin`, `postgres`, `redis`, `minio`); reverse proxy por host. Entornos `local`, `staging`, `shadow` y `production` (C18) | Kubernetes / PaaS |

### Estructura del monorepo (pnpm + Turborepo)

```
apps/
  web/                 Next.js: (marketing) SSR/SSG, (app) editor y presentación, (join) participante PWA
  admin/               Next.js: consola de administración en admin.tribu.app (Fase 8.2)
  api/                 NestJS: módulos de dominio + adapters (incluye src/modules/notification); corre como api o api-admin según TRIBU_API_SURFACE
packages/
  contracts/           zod: requests, responses, eventos en tiempo real, códigos de error
  ui/                  componentes compartidos + tokens del sistema de diseño Tribu
  realtime-client/     interfaz RealtimeClient + adapters del navegador (socket.io, ably…)
  i18n/                catálogos ICU por idioma (es-419 fuente, en, pt-BR), tipos de claves y helpers de formato
  config/              eslint, tsconfig y prettier compartidos
```

## Convenciones compartidas

Aplican a todas las fases y no se repiten en cada documento.

- **Código**: identificadores en inglés, **cero comentarios**. TypeScript `strict`, sin `any`. Todo lo que ve el usuario sale de los catálogos de `packages/i18n` (español latinoamericano neutro con tú como fuente, P-41), con next-intl en la web y `use-intl/core` en la API; el idioma lo resuelve el perfil en "Automático" o elegido (P-33). Ver [[Spec - Multilenguaje (i18n)]].
- **Arquitectura**: la definida en [[Arquitectura - Monolito modular hexagonal]]. Un módulo NestJS por bounded context, use cases como clases con un solo método público, dominio sin imports de framework y puertos para todo lo externo.
- **Validación**: todo input se valida con el esquema zod de `contracts` en el borde (pipe de NestJS y formularios del front). Las respuestas también salen tipadas por el contrato.
- **Dinero y porcentajes**: siempre con los VO `Money` (centavos `bigint` + moneda) y `Percentage`, nunca `number` suelto.
- **IDs**: UUID v7. Hay tres claves públicas por presentación: `presentationKey` (privada, 32 caracteres, en la URL del editor), `voteKey` (pública, 12 caracteres, en la URL del participante) y `joinCode` (8 dígitos, renovable y con vencimiento).
- **Autorización**: el presentador entra con la sesión de Better Auth (cookie HttpOnly). El participante es anónimo, con un **token de participante** firmado (JWT con alcance a una sola sesión) guardado en el navegador. Los guards de NestJS controlan el rol grueso, y `PresentationAccessPolicy` (en el dominio) decide el acceso fino.
- **El servidor es la fuente de verdad**: tiempos, puntajes, respuesta correcta y conteos los calcula el servidor con su propio reloj. El cliente nunca recibe la respuesta correcta antes del reveal.
- **Las escrituras van por REST y el tiempo real solo baja.** Ningún cliente publica directo en el canal.
- **Migraciones**: Drizzle Kit, versionadas en `apps/api/drizzle/`. Las specs citan **tablas y columnas**, no números de migración: las migraciones se generan en el orden de los releases (ver [[#Migraciones por release]]) y siguen **expandir / contraer**.
- **Tiempo**: todo instante sale del puerto `Clock`; sin `now()` en SQL de negocio; lo vencido lo decide el `DueWorkRunner` (ver [[Arquitectura - Monolito modular hexagonal#Reglas de tiempo]]).
- **Tests**: unitarios del dominio (sin framework), tests de contrato por puerto (ver arquitectura), integración con Testcontainers (Postgres y Redis) y un E2E con Playwright por fase (presentador y participante en dos contextos).
- **Observabilidad**: logs JSON con `requestId`, `sessionId` y `participantId`; trazas y métricas con OpenTelemetry (conexiones activas, eventos por segundo, latencia de publicación).

## Criterios de aceptación y tests (trazabilidad)

Cada fase tiene su lista exhaustiva de criterios con un ID estable (`F{fase}-{nn}`; `G-{nn}` en la grilla de planes), escrita como Dado / Cuando / Entonces, con su nivel de test y el nombre del test que lo prueba. Prefijos: `F{fase}-{nn}`, `F101-{nn}` (Fase 10.1), `F11-{nn}`, `F12-{nn}`, `F82-{nn}` (Fase 8.2, consola), `NOT-{nn}` (notificaciones), `I18N-{nn}` (multilenguaje), `G-{nn}` (grilla) y `DS-{nn}` (sistema de diseño). Las decisiones de la grilla se llaman `GD-1…GD-4` para no confundirlas con los criterios `G-nn`. **Los tests salen de los criterios, no al revés.**

| Fase | Criterios | IDs |
|---|---:|---|
| 1 · Sesión en vivo y unión por código | 124 | F1-01 a F1-124 |
| 2 · Editor y opción múltiple | 213 | F2-01 a F2-213 |
| 3 · Modo presentación | 118 | F3-01 a F3-118 |
| 4 · Quiz competitivo | 94 | F4-01 a F4-94 |
| 5 · Nube y respuestas abiertas | 81 | F5-01 a F5-81 |
| 6 · Escalas, ranking y Q&A | 97 | F6-01 a F6-97 |
| 7 · Resultados y exportación | 101 | F7-01 a F7-101 |
| 8.1 · Grilla de planes y promociones | 72 | G-01 a G-72 |
| 8 · Cobro | 237 | F8-01 a F8-237 |
| 8.2 · Consola de administración | 136 | F82-01 a F82-136 |
| 9 · Colaboración y comentarios | 121 | F9-01 a F9-121 |
| 10 · Biblioteca, plantillas, temas y onboarding | 144 | F10-01 a F10-144 |
| 10.1 · Sitio de marketing | 48 | F101-01 a F101-48 |
| 11 · Integración con IA (MCP) | 33 | F11-01 a F11-33 |
| 12 · Evaluaciones | 90 | F12-01 a F12-90 |
| Transversal · Multilenguaje (i18n) | 48 | I18N-01 a I18N-48 |
| Transversal · Notificaciones | 74 | NOT-01 a NOT-74 |
| Sistema de diseño y biblioteca de componentes | 120 | DS-01 a DS-120 |
| **Total** | **1.951** | |

Conteo del 27-nov-2026 (después de aplicar la iteración 6 del plan maestro) sobre las filas `| ID |` de cada spec; se recalcula cada vez que una spec suma criterios (la Fase 8 sigue creciendo).

**Niveles**:

| Sigla | Nivel | Herramienta |
|---|---|---|
| U | Unitario | Vitest, sin framework |
| C | Contrato de puerto | Suite reutilizable que corre contra cada adapter |
| I | Integración | NestJS + Testcontainers |
| E | E2E | Playwright, presentador y participante en contextos separados |
| NF | No funcional | Carga con k6 o un script con socket.io-client, Lighthouse CI, performance |

**Reglas de trazabilidad**:
- Todo test lleva en su título el o los IDs que cubre, por ejemplo `it('[F2-37] reemplaza el voto anterior', …)`.
- El script de CI `traceability` lee las specs exportadas a `docs/specs/` del repo (copia sincronizada del vault) y los títulos de los tests. **Falla** si un criterio de una fase marcada como "en implementación" no tiene ningún test, o si un test cita un ID que no existe.
- El reporte de cierre de cada fase (QA) lista cada ID con su resultado. Un criterio que no se automatiza se marca "manual" con su checklist.
- Un criterio nuevo que aparece al implementar se agrega a la spec con el próximo número libre; nunca se renumera.

## Registro central de `ErrorCode`

Fuente única: `packages/contracts/src/errors.ts` exporta `ErrorCode` (enum) y el mapa código → HTTP; los mensajes viven en los catálogos de i18n (`errors.{CODE}`). Toda respuesta de error tiene la forma `{ code, message, ...detalles }`. Un criterio que cita un código que no está acá hace fallar CI (DS-20).

| Código | HTTP | Mensaje (es-419) | Mensaje (en) | Detalle |
|---|---|---|---|---|
| `VALIDATION_ERROR` | 400 | Revisa los campos marcados | Check the highlighted fields | Cuerpo con `issues[].path` y `issues[].message` |
| `WEAK_PASSWORD` | 400 | La contraseña es muy débil | Password is too weak |  |
| `WRONG_CURRENT_PASSWORD` | 400 | La contraseña actual no es correcta | Current password is incorrect |  |
| `CHOICE_LIMIT` | 400 | Máximo 10 opciones | Up to 10 options |  |
| `INVALID_RESPONSE` | 400 | Esa respuesta no es válida | That answer is not valid |  |
| `INVALID_NICKNAME` | 400 | El nombre debe tener entre 1 y 30 caracteres | Name must be 1–30 characters |  |
| `UNAUTHENTICATED` | 401 | Inicia sesión para continuar | Sign in to continue |  |
| `INVALID_CREDENTIALS` | 401 | Email o contraseña incorrectos | Wrong email or password | Mismo cuerpo exista o no el email |
| `INVALID_PARTICIPANT_TOKEN` | 401 | Vuelve a entrar con el código | Join again with the code |  |
| `UPGRADE_REQUIRED` | 402 | Esta función está en un plan superior | This feature needs a higher plan | Siempre con `feature` y `requiredPlan` |
| `FORBIDDEN` | 403 | No tienes permiso para hacer esto | You don't have permission |  |
| `FEATURE_RESTRICTED` | 403 | Esta función está restringida para tu organización | This feature is restricted for your organization |  |
| `NOT_FOUND` | 404 | No encontramos lo que buscas | Not found | También para recursos ajenos (no revela existencia) |
| `JOIN_CODE_NOT_FOUND` | 404 | No encontramos esa presentación. Revisa el código | We couldn't find that presentation |  |
| `PROMO_CODE_INVALID` | 404 | Ese código no es válido | That code is not valid | Mismo cuerpo para inexistente, vencido o pausado |
| `INVITATION_INVALID` | 404 | Esta invitación no es válida | This invitation is not valid |  |
| `QUESTION_NOT_ACCEPTING` | 409 | Esta pregunta no está recibiendo respuestas | This question isn't accepting answers |  |
| `RESPONSE_LOCKED` | 409 | Ya respondiste | You already answered |  |
| `RESPONSE_LIMIT_REACHED` | 409 | Ya enviaste todas tus respuestas | You've sent all your answers |  |
| `RESPONDING_OFF` | 409 | El presentador pausó las respuestas | The presenter paused responses |  |
| `PARTICIPATION_DISABLED` | 409 | La participación está cerrada | Participation is closed |  |
| `VOTING_DISABLED` | 409 | La votación está desactivada | Voting is turned off |  |
| `CANNOT_VOTE_OWN` | 409 | No puedes votar tu propia pregunta | You can't vote for your own question |  |
| `QA_NOT_AVAILABLE` | 409 | Las preguntas no están disponibles ahora | Q&A isn't available right now |  |
| `QA_ALREADY_ANSWERED` | 409 | Esta pregunta ya fue respondida | This question was already answered |  |
| `INVALID_QA_TRANSITION` | 409 | Esa acción no corresponde a esta pregunta | That action isn't valid for this question |  |
| `INVALID_QUIZ_TRANSITION` | 409 | Esa acción no corresponde en este momento del quiz | That action isn't valid at this point of the quiz |  |
| `RESULTS_LOCK` | 409 | No se puede cambiar porque ya hay resultados | Can't change it because there are results | Con `change` |
| `SESSION_LIVE` | 409 | Termina la sesión primero | End the session first |  |
| `SLIDE_LIMIT` | 409 | Llegaste al máximo de 100 slides | You've reached 100 slides |  |
| `SLUG_TAKEN` | 409 | Ese link ya está en uso | That link is already taken |  |
| `EMAIL_TAKEN` | 409 | Ya hay una cuenta con ese email | An account with that email already exists |  |
| `FOLDER_CYCLE` | 409 | No puedes mover una carpeta dentro de sí misma | You can't move a folder into itself |  |
| `FOLDER_DEPTH` | 409 | Llegaste al máximo de niveles de carpetas | Maximum folder depth reached |  |
| `FOLDER_NOT_EMPTY` | 409 | Vacía la carpeta antes de borrarla | Empty the folder before deleting it |  |
| `INVITATION_ALREADY_ACCEPTED` | 409 | Esta invitación ya fue aceptada | This invitation was already accepted |  |
| `DRAFT_CHANGED` | 409 | El borrador cambió. Revisa las diferencias | The draft changed. Review the differences |  |
| `GRID_VERSION_IMMUTABLE` | 409 | Una versión publicada no se puede editar | A published version can't be edited |  |
| `ALREADY_REDEEMED` | 409 | Ya usaste este código | You already used this code |  |
| `CODE_EXHAUSTED` | 409 | Este código ya no tiene usos disponibles | This code has no uses left |  |
| `NO_SEATS_AVAILABLE` | 409 | No quedan licencias disponibles | No seats available |  |
| `REFUND_NOT_ALLOWED` | 409 | El reembolso no está disponible | Refund isn't available |  |
| `REFUND_WINDOW_CLOSED` | 409 | Pasó el plazo para pedir el reembolso | The refund window has closed |  |
| `INVALID_VERIFICATION_TRANSITION` | 409 | Esta verificación ya fue resuelta | This verification was already resolved |  |
| `SESSION_ENDED` | 410 | Esta presentación ya terminó | This presentation has ended |  |
| `JOIN_CODE_EXPIRED` | 410 | No encontramos esa presentación. Revisa el código | We couldn't find that presentation |  |
| `EXPORT_EXPIRED` | 410 | El link de descarga venció | The download link expired |  |
| `RESET_LINK_EXPIRED` | 410 | El link venció. Pide uno nuevo | The link expired. Request a new one |  |
| `FILE_TOO_LARGE` | 413 | El archivo supera el tamaño máximo | The file is too large |  |
| `UNSUPPORTED_FILE_TYPE` | 415 | Formato no soportado. Usa PNG, JPG, WebP o SVG | Unsupported format |  |
| `TOO_MANY_ATTEMPTS` | 429 | Espera un momento antes de volver a intentarlo | Wait a moment before trying again | Con `Retry-After` y `retryAfterSeconds` |
| `JOIN_CODE_EXHAUSTED` | 503 | No pudimos iniciar la sesión. Prueba de nuevo | Couldn't start the session. Try again |  |
| `PROMO_CODE_NOT_APPLICABLE` | 409 | Este código no aplica a esta compra | This code doesn't apply to this purchase | Con `reason`: `PLAN_NOT_ELIGIBLE`, `FIRST_PURCHASE_ONLY`, `MIN_AMOUNT`, `OTHER_ORGANIZATION` |
| `QUOTE_EXPIRED` | 409 | El total cambió. Revisa el nuevo monto antes de confirmar | The total changed. Review the new amount before confirming | Con la vista previa nueva (`quote`) |
| `CHECKOUT_IN_PROGRESS` | 409 | Ya hay un pago en curso. Espera unos segundos | A payment is already in progress. Wait a few seconds |  |
| `SEATS_IN_USE` | 409 | Primero libera las licencias asignadas | Unassign seats first | Con `assigned` y `requested` |
| `INVALID_INVOICE_TRANSITION` | 409 | Esa acción no corresponde al estado de la factura | That action isn't valid for this invoice's status | Con `status` y `action` |
| `CREDIT_NOTE_EXCEEDS_INVOICE` | 409 | El monto supera lo que queda por acreditar en la factura | The amount exceeds what's left to credit on this invoice | Con `remaining` (`MoneyDto`) |
| `DUPLICATE_PAYMENT_REFERENCE` | 409 | Ese pago ya está registrado | That payment is already recorded | Con `bankReference` |
| `FISCAL_PROFILE_RETROACTIVE` | 409 | La vigencia tiene que ser una fecha futura | The effective date must be in the future |  |
| `CHECKOUT_EXPIRED` | 410 | Este pago venció. Empieza la compra de nuevo | This checkout expired. Start again |  |
| `PAYMENT_PROVIDER_UNAVAILABLE` | 503 | No pudimos conectar con el medio de pago. Intenta de nuevo en unos minutos | We couldn't reach the payment provider. Try again in a few minutes | Con `Retry-After` |
| `ASSESSMENT_WITHOUT_QUIZ_QUESTIONS` | 409 | Agrega al menos una pregunta de quiz | Add at least one quiz question |  |
| `ASSESSMENT_QUESTION_WITHOUT_ANSWER` | 409 | Hay preguntas sin respuesta correcta | Some questions have no correct answer | Con `questionIds` |
| `ASSESSMENT_NOT_OPEN` | 409 | Esta evaluación todavía no abrió | This assessment isn't open yet | Con `opensAt` |
| `ASSESSMENT_NOT_CLOSED` | 409 | Podrás publicar las notas cuando cierre la evaluación | You can publish grades once the assessment closes |  |
| `INVALID_ASSESSMENT_TRANSITION` | 409 | Esa acción no corresponde al estado de la evaluación | That action isn't valid for this assessment's state |  |
| `ATTEMPT_TIME_EXPIRED` | 409 | Se terminó tu tiempo | Your time is up | Con `deadlineAt` |
| `ATTEMPT_ALREADY_SUBMITTED` | 409 | Ya entregaste esta evaluación | You already submitted this assessment | Al guardar una respuesta después de entregar; `submit` repetido responde 200 |
| `ASSESSMENT_RETENTION_ACTIVE` | 409 | Esta presentación tiene evaluaciones que se deben conservar | This presentation has assessments that must be kept | Con `retainUntil` |
| `ASSESSMENT_NOT_ENROLLED` | 403 | Tu cuenta no está en la lista de esta evaluación | Your account isn't on this assessment's list | Con `email` de la cuenta actual |
| `EMAIL_NOT_VERIFIED` | 403 | Verifica tu email para continuar | Verify your email to continue |  |
| `ASSESSMENT_CLOSED` | 410 | Esta evaluación ya cerró | This assessment is closed |  |
| `SEATS_ABOVE_SELF_SERVE_LIMIT` | 422 | Para más de {max} licencias, habla con ventas | For more than {max} seats, contact sales | Con `max`; D61 |
| `PILOT_ENROLLMENT_CLOSED` | 409 | La inscripción de pilotos está cerrada | Pilot enrollment is closed | Corte en D-LA o tope de 50 (D56); solo CLI |
| `PRESALE_LIMIT_REACHED` | 409 | No quedan lugares de preventa en esta ola | No presale spots left in this wave | Solo CLI |
| `PRESALE_QUOTE_EXPIRED` | 409 | El presupuesto venció | The quote has expired | Solo CLI |
| `PRESALE_PAYMENT_DUPLICATED` | 409 | Ese pago ya está registrado | That payment is already recorded | Solo CLI |
| `PRESALE_WRONG_POINT_OF_SALE` | 422 | Ese punto de venta no es el de la preventa | That isn't the presale point of sale | D53; solo CLI |
| `PRESALE_FISCAL_CAP_REACHED` | 409 | El presupuesto supera el tope fiscal de la preventa | The quote exceeds the presale fiscal cap | Con `available`; D62; solo CLI |
| `PRESALE_CLOSED` | 409 | La preventa está cerrada | The presale is closed | Con `nextWaveOpensAt` si existe; D65 |
| `PRESALE_FISCAL_DATA_STALE` | 409 | Falta cargar lo facturado del mes anterior | Last month's turnover hasn't been recorded | Con `lastEntryPeriod`; D78, PV-29; solo CLI |
| `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE` | 409 | Esa extensión pasa la fecha límite de la cobertura prepaga del piloto | That extension goes past the pilot's prepaid coverage deadline | Con `coverageStartDeadline`; D77, PV-16; solo CLI |
| `PRESALE_FULL_REFUND_NOT_AVAILABLE` | 409 | El reembolso completo no corresponde para esta venta | A full refund isn't available for this sale | Con `coverageStartDeadline` y `coverageStartsAt`; P-94; solo CLI. Fase 8, F8-190, F8-193 |
| `PRESALE_WAVE_ALREADY_OPEN` | 409 | Ya hay una ola de preventa abierta | A presale wave is already open | Con `waveId` y `closesAt`; D73; solo CLI. 8.2, F82-122 |
| `INVOICE_REQUIRES_MANUAL_CREDIT_NOTE` | 422 | Esta factura solo admite nota de crédito manual | This invoice only accepts a manual credit note | Facturas `PREPAID_IMPORT`; D67 |
| `QUIZ_NAME_REQUIRED` | 409 | Elige un nombre para jugar | Choose a name to play | Participante anónimo (P-102) en un quiz; Fase 4 |
| `RESULTS_PRIVATE` | 409 | Los resultados de esta slide son privados | This slide's results are private | Modo `PRIVATE` (P-110); Fase 2 |
| `NICKNAME_REQUIRED` | 400 | Escribe un nombre para entrar | Enter a name to join | "Pedir nombre" o `accountRequired` (R1.15); Fase 1 |
| `RATING_CLOSED` | 409 | Ya no se puede calificar esta sesión | This session can no longer be rated | P-128; Fases 3 y 7 |
| `SESSION_NOT_ENDED` | 409 | La sesión todavía está en curso | The session is still running | Calificar antes de terminar (P-128); Fase 3 |
| `RESULTS_NOT_PUBLIC` | 403 | El presentador no compartió estos resultados | The presenter didn't share these results | "Ver los resultados" con modo privado (P-110, P-128); Fase 7 |
| `INVITE_LINK_INVALID` | 410 | Este link de invitación ya no es válido | This invite link is no longer valid | Link de workspace vencido, regenerado o apagado (P-151); Fase 9 |
| `MCP_DAILY_LIMIT_REACHED` | 429 | Llegaste al límite diario de la integración con IA | You reached the daily AI integration limit | `ai.mcp.calls_per_day` (P-167); Fase 11 |
| `REAUTH_REQUIRED` | 403 | Vuelve a ingresar tu contraseña para continuar | Enter your password again to continue | Acciones sensibles de Mi cuenta (P-163); Fase 1 |
| `SOLE_WORKSPACE_ADMIN` | 409 | Eres el único Admin de un workspace: asigna otro Admin antes de continuar | You're the only admin of a workspace: assign another admin first | Eliminar cuenta (P-163); Fase 1 |
| `ACTIVE_SUBSCRIPTION` | 409 | Tienes una suscripción activa: cancélala antes de eliminar tu cuenta | You have an active subscription: cancel it before deleting your account | Eliminar cuenta (P-163); Fase 1 |
| `ADMIN_2FA_REQUIRED` | 401 | Configura y verifica tu código de autenticación para continuar | Set up and verify your authentication code to continue | Con `enrolled: boolean`. Consola (8.2), F82-04 |
| `INVALID_TOTP` | 401 | El código no es válido. Revisa tu app de autenticación | That code isn't valid. Check your authenticator app | Mismo cuerpo para TOTP y código de recuperación. 8.2, F82-05, F82-07; también Fase 10 (login de clientes con 2FA, P-171) |
| `TWO_FACTOR_REQUIRED` | 403 | Tu workspace exige verificación en dos pasos. Actívala para continuar. | Your workspace requires two-step verification. Turn it on to continue. | El front redirige a Mi cuenta > Seguridad. Fase 9 (P-171) |
| `ADMIN_TWO_FACTOR_REQUIRED` | 409 | Activa primero la verificación en dos pasos en tu cuenta. | Turn on two-step verification on your account first. | Admin que intenta exigirla sin tenerla. Fase 9 |
| `TWO_FACTOR_REQUIRED_BY_WORKSPACE` | 403 | Un workspace del que eres miembro exige la verificación en dos pasos | A workspace you belong to requires two-step verification | Al desactivarla. Fase 10 |
| `TWO_FACTOR_ALREADY_ENABLED` | 409 | La verificación en dos pasos ya está activada | Two-step verification is already on | Fase 10 |
| `TWO_FACTOR_NOT_ENABLED` | 409 | La verificación en dos pasos ya está desactivada | Two-step verification is already off | Fase 10 |
| `TWO_FACTOR_SETUP_EXPIRED` | 409 | El código QR venció. Empieza de nuevo | The QR code expired. Start again | Alta vence a los 10 min. Fase 10 |
| `TWO_FACTOR_CHALLENGE_EXPIRED` | 401 | Pasó demasiado tiempo. Ingresa de nuevo | Too much time passed. Sign in again | Desafío de 5 min. Fase 10 |
| `STOCK_PROVIDER_RATE_LIMITED` | 503 | El banco de imágenes no responde, prueba en unos minutos | The image library isn't responding, try again in a few minutes | Unsplash/GIPHY (P-173). Fase 2 |
| `ADMIN_STEP_UP_REQUIRED` | 401 | Confirma con tu código para hacer esto | Confirm with your code to do this | 8.2, F82-09 |
| `WEBHOOK_SIGNATURE_INVALID` | 401 | Firma inválida | Invalid signature | Solo para proveedores (webhooks de email; si la Fase 8 define uno para pagos, se unifica). Notificaciones, NOT-37 |
| `ADMIN_LIMIT_EXCEEDED` | 403 | Superas el máximo permitido para tu rol | This exceeds the limit for your role | Con `limit`. 8.2, F82-66 |
| `ADMIN_APPROVAL_REQUIRED` | 403 | Esta acción necesita a una persona con rol de dueño | This action requires an owner | Con `threshold` (`MoneyDto`). 8.2, F82-74 |
| `PRICE_SELF_APPROVAL` | 403 | Otra persona tiene que aprobar este cambio de precio | Someone else must approve this price change | Fase 8, F8-133; 8.2 |
| `PLAN_NOT_AVAILABLE` | 409 | Este plan no está disponible | This plan isn't available | Con `saleStatus` solo en la consola. Código conocido pero no comprable (`DRAFT`, `OFF_SALE` para una compra nueva, `RETIRED`, `WAITLIST`, moneda sin motor); un código desconocido es 400 `VALIDATION_ERROR` (D74). Fase 8, F8-139; 8.2, F82-17, F82-22, F82-24, F82-26, F82-65 |
| `PLAN_NOT_READY` | 409 | Al plan le falta información para venderse | This plan is missing information to go on sale | Con `missing[]`. 8.2, F82-20 |
| `PLAN_CODE_TAKEN` | 409 | Ya existe un plan con ese código | A plan with that code already exists | 8.2, F82-18 |
| `FREE_PLAN_LOCKED` | 409 | El plan Gratis no se puede apagar, ocultar, retirar ni duplicar | The Free plan can't be turned off, hidden, retired or duplicated | 8.2, F82-30 |
| `INVALID_PLAN_TRANSITION` | 409 | Esa acción no corresponde al estado del plan | That action isn't valid for this plan's status | Con `status` y `action`. 8.2, F82-36 |
| `SUCCESSOR_PRICE_MISSING` | 409 | Al plan de destino le faltan precios que usan las suscripciones actuales | The target plan is missing prices used by current subscriptions | Con `missing[]` (`LINE:CURRENCY:INTERVAL`). 8.2, F82-29 |
| `GRID_UPCOMING_FEATURE_IN_PLAN` | 409 | Hay funciones que todavía no existen en planes a la venta | Some upcoming features are in plans on sale | Con `cells[]` (`planCode`, `featureKey`, `line`). Grilla, G-54 (P-70) |
| `GRID_INCOMPLETE` | 409 | Hay celdas sin completar en la grilla | Some grid cells are empty | Con `cells[]` (`planCode`, `featureKey`, `line`). 8.2, F82-50 |
| `ADMIN_PREVIEW_STALE` | 409 | Otra persona cambió esto. Revisa la vista previa actualizada | Someone else changed this. Review the updated preview | Con `preview` (`AdminActionPreviewDto`). 8.2, F82-35, F82-60 |
| `ACTION_NOT_SUPPORTED_BY_ENGINE` | 409 | El medio de cobro de esta suscripción no permite esta acción | This subscription's billing provider doesn't support this action | Con `capability`. 8.2, F82-67, F82-75, F82-76 |
| `LAST_OWNER` | 409 | Tiene que quedar al menos una persona con rol de dueño | At least one owner must remain | 8.2, F82-11 |
| `INVALID_PRICE_VERSION_TRANSITION` | 409 | Esa acción no corresponde al estado de este precio | That action isn't valid for this price's status | Con `status` y `event`. Fase 8, F8-119 |
| `PRICE_PROPOSAL_ALREADY_OPEN` | 409 | Ya hay una propuesta pendiente para este precio | There's already a pending proposal for this price | Con `proposalId`. Fase 8, F8-120 |
| `PRICE_PROPOSAL_NOT_OPEN` | 409 | Esta propuesta ya no está pendiente | This proposal is no longer pending | Con `status`. Fase 8, F8-123 |
| `PRICE_RETROACTIVE` | 409 | La fecha de inicio tiene que ser hoy o una fecha futura | The start date must be today or later | Fase 8, F8-123 |
| `PRICE_VERSION_ALREADY_EFFECTIVE` | 409 | Este precio ya está vigente. Propón un cambio nuevo | This price is already in effect. Propose a new change | Fase 8, F8-122; 8.2 |
| `PRICE_IMMUTABLE` | 409 | Una versión de precio no se edita. Propón un cambio nuevo | A price version can't be edited. Propose a new change | Fase 8, F8-131; 8.2, F82-31 |
| `PRICE_ADJUSTMENT_NOT_SUPPORTED` | 409 | La regla de ajuste por índice solo aplica a precios en pesos | Index adjustment rules only apply to ARS prices | Con `currency`. Fase 8, F8-129; 8.2 |
| `PRICE_LIST_FROZEN` | 409 | La lista de precios está congelada hasta que abra la compra | The price list is frozen until checkout opens | Con `frozenSince`; D71. Fase 8, F8-201 |
| `PRICE_INDEX_VALUE_EXISTS` | 409 | Ya hay un valor cargado para ese período del índice | A value for that index period already exists | Con `indexCode` y `period`. 8.2, F82-98 |
| `NOTIFICATION_CATEGORY_MANDATORY` | 409 | Estos avisos son obligatorios y no se pueden apagar por email | These notices are required and can't be turned off by email | Con `category`. Notificaciones, NOT-12; Fase 8 |
| `ADMIN_PREVIEW_EXPIRED` | 410 | La vista previa venció. Revísala de nuevo | The preview expired. Review it again | 8.2, F82-59 |
| `UNSUBSCRIBE_LINK_INVALID` | 410 | Este link ya no es válido. Puedes gestionar tus avisos desde Mi cuenta | This link is no longer valid. You can manage your notifications in My account | Notificaciones, NOT-33 |

## Eventos de tiempo real (catálogo)

`LiveEvents` (canales `session.*`) y `EditorEvents` (canal `presentation.{id}.editor`) en `contracts` incluyen, además de los de cada fase: `participant.updated`, `reaction.sent`, `results.cleared`, `question.closed`, `question.reopened`, `quiz.phase`, `quiz.reveal`, `leaderboard`, `notification.created` y `notification.read` (canales `user.{userId}` y `admin.{adminId}`; el aviso de exportación lista es `notification.created` con `kind = results.export_ready`, que reemplaza a `export.ready`), `access.changed`, `comment.created`, `comment.resolved`, `comment.reopened`, `comment.updated`, `comment.deleted` y `theme.applied`.

## Modelo de datos (vista completa)

```mermaid
erDiagram
  ACCOUNT ||--o{ MEMBER : ""
  ORGANIZATION ||--o{ MEMBER : ""
  ORGANIZATION ||--o{ PRESENTATION : ""
  ORGANIZATION ||--o| SUBSCRIPTION : ""
  PRESENTATION ||--o{ SLIDE : ""
  PRESENTATION ||--o{ PRESENTATION_SHARE : ""
  PRESENTATION ||--o{ LIVE_SESSION : ""
  SLIDE ||--o| QUESTION : ""
  QUESTION ||--o{ CHOICE : ""
  SLIDE ||--o{ COMMENT : ""
  LIVE_SESSION ||--o{ PARTICIPANT : ""
  LIVE_SESSION ||--o{ RESPONSE : ""
  PARTICIPANT ||--o{ RESPONSE : ""
  QUESTION ||--o{ RESPONSE : ""
  LIVE_SESSION ||--o{ QA_QUESTION : ""
  RESPONSE ||--o| QUIZ_SCORE : ""
  OUTBOX_EVENT }o--|| ORGANIZATION : ""
```

`RESPONSE.value` es `jsonb` y tiene una forma distinta según el tipo de pregunta, validada por el esquema zod de ese tipo. `RESULT_AGGREGATE` guarda el agregado por pregunta y sesión, y se actualiza en la misma transacción que la respuesta. `ORGANIZATION` es el workspace: lo provee Better Auth y en la Fase 1 cada cuenta tiene uno personal.

## Ciclo de vida de una sesión

```mermaid
stateDiagram-v2
  [*] --> LOBBY: Start presentation
  LOBBY --> LIVE: primer avance / Start quiz
  LIVE --> LIVE: cambiar slide
  LIVE --> ENDED: End presentation
  LOBBY --> ENDED: Exit
  ENDED --> [*]
```

Por slide interactiva, `responseMode` pasa de `ACCEPTING` a `CLOSED`. Lo cierra el presentador, la cuenta regresiva o, en el quiz, el fin del tiempo. Las fases del quiz están en la Fase 4.

## Fuera del MVP

Guess the Number, 100 Points, 2×2 Grid, Pin on Image, Quick Form, Compare slides, Embed/Video/Image como tipos de slide (en el MVP la imagen va como "imagen de contenido" de cualquier slide), importar PPT/PDF, generación con IA, Present in Teams, control remoto desde el celular, chat en vivo, apariencia oscura del participante, SSO/SCIM, integración con LMS, modo encuesta asincrónica, segmentación de resultados edición colaborativa carácter por carácter (CRDT), login con Facebook, chat de soporte ("Ayuda" abre el centro de ayuda), Integraciones y Tutoriales en la home, precios por conferencia (salvo que se decida el pase por evento), varias respuestas desde un mismo dispositivo, quick layouts, agrupar respuestas con IA, el atajo D (tendencias) y las features de la grilla marcadas *futuro* (`workspace.groups`, `workspace.insights`, `security.audit_log`, `results.custom_retention`, `support.custom_onboarding`). El modelo no los bloquea: son nuevos `QuestionType` con su handler y su esquema zod.

## Preguntas abiertas

1. **Dominio y nombre definitivo** (Tribu es nombre de trabajo).

Las demás quedaron resueltas el 27-nov-2026 (decisiones P-8 a P-15 del [[Indice]]):
- Free con las últimas 3 sesiones;
- Stripe + Mercado Pago (después P-30: Paddle reemplaza a Stripe para USD);
- ARS/USD;
- facturación mensual y anual;
- validación de la línea educativa;
- retención de datos;
- montos de ejemplo hasta el lanzamiento.
