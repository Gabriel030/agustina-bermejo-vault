---
proyecto: tribu
tipo: plan
estado: iteración 2 (27-nov-2026)
---

# Plan maestro — Iteración 2

Índice: [[Indice]] · Iteración anterior: [[Plan maestro - Iteración 1]] · Revisión que responde: [[Plan maestro - Revisión crítica iteración 1]] · Plan por fases: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Specs que manda: [[Spec - Consola de administración]], [[Spec - Notificaciones]]

Segunda vuelta del ciclo de P-64. Toma la iteración 1, resuelve los 28 hallazgos de la revisión crítica (tabla en [[#11. Resolución de hallazgos]]) y aplica las decisiones nuevas **P-65 a P-71**. Como la iteración 1, **no modifica ninguna spec ni decisión**: lo que este plan exige de las specs queda listado en [[#12. Cambios a specs que exige esta iteración]], para aplicarlo cuando Gabriel apruebe.

**Cómo leerlo.** Las *fases* (1 a 12, 8.1, 8.2, 10.1 y las transversales) siguen siendo las unidades de especificación. Los *releases* (R0 a R7) son las unidades de entrega: cada uno termina en algo que una persona real usa y tiene un criterio de salida medible. Además hay dos **carriles paralelos** que entregan pantallas o comandos a Gabriel (que también es un usuario real del producto): el **carril de operación** (O0 a O4, la consola) y el **carril de cobro** (B0 a B3). Una fase puede quedar repartida entre releases; en ese caso se citan los criterios (`F8.10`, `NOT.B`, etc.) que van en cada uno.

### Qué cambió respecto de la iteración 1, en una lista

1. **Hay un R0 de prerrequisitos** (dominio definitivo, paquete legal mínimo, inscripción de bases y consultas al contador y al abogado). Sin eso, R0 sale solo en staging (H-03).
2. **R0 es más chico**: los cimientos entran con la forma que ya fijaron las specs de Consola y Notificaciones (schema final de planes `0008b`, `adminAuditLog`, `staffUser`, outbox y `Mailer` de NOT.A y NOT.D), pero **sin pantallas de consola**: la operación interna es por **CLI auditada** (P-68, H-06).
3. **La consola web llega por carril propio** (O1 en R2, O2 en R3, O3 completa antes de R4), no como cimiento de R0 (P-68).
4. **No hay promoción global de lanzamiento**: el acceso a Completo antes del cobro es una **prueba por cuenta** que cuenta desde que se crea el workspace (P-65, H-02, H-16).
5. **El alumno no es cliente**: workspace perezoso, sin plan ni avisos de plan ni emails comerciales (P-67, H-09).
6. **Notificaciones siguen su spec**: preferencias, campana, push y baja de un clic en R2 con la Fase 7, no en R4 (H-08).
7. **R3 trae el resolver de cuatro capas** de la 8.1 (sin editor de grilla) y deja marcados para R6 los criterios de roles de colaborador (H-05).
8. **R5 vende a instituciones**: licencias, prorrateo al agregar licencias y Net-30 desde el primer cobro (P-69, H-10). USD con Paddle pasa a **R5b**, condicionado al spike (pregunta 4).
9. **Conciliación y comprobantes se prueban antes del primer peso**: un mes de **facturación en sombra** a los pilotos es criterio de entrada a R5 (H-12).
10. **Una sola fuente de tiempo de verdad**: ninguna regla de negocio en SQL usa `now()`, y el `OffsetClock` gobierna también lo que corre la cola (H-07).
11. **Completo v1 solo con lo construido** (P-70, H-14): ninguna versión de la grilla pone a la venta una feature que no existe.
12. **Educación arranca por terciario y universidad** (P-71): los pilotos de R3 son mayores de edad; secundaria recién con acuerdo de tratamiento de datos.
13. Se ubican en releases todos los faltantes de la revisión: privacidad, borrado y exportación, backups, despliegue sin corte, entornos, soporte, accesibilidad, capacidad, costos y métricas de producto (sección 8).

---

## 1. Principios de ordenamiento

1. **Cada release le da algo usable a una persona con nombre y apellido.** No hay releases de backend. Los carriles de operación y de cobro también entregan algo usable en cada paso (un comando con vista previa, una pantalla de staging), nunca solo modelo. Cada PR declara "después de este PR, X puede hacer Y" y cómo probarlo.

2. **Rebanadas verticales, con el front primero.** Cada rebanada arranca por el mockup aprobado (Artifact revisado por `ux-advisor`) y de la pantalla se deriva el backend. Antes de escribir código de un release se presenta el plan concreto y se espera el "dale" de Gabriel.

3. **Los cimientos no se rehacen, y su forma la dictan las specs, no el plan.** Lo que atraviesa varias fases (contratos, errores, i18n, outbox, `Clock`, entitlements, auditoría, multi-tenant, notificaciones, operación interna) entra con el **patrón completo y la forma final que ya fijó su spec**. Donde la spec de una fase vieja (8, 8.1) y una nueva (8.2, Notificaciones) difieren, gana la nueva y la vieja se corrige antes de construir. Lo que se recorta es la *funcionalidad*, nunca la *estructura*.

4. **Riesgo primero en lo crítico.**
   - **Tiempo real**: si los votos tardan o se pierden con 300 alumnos, no hay producto. Se mide con carga desde R0 y el umbral sube en cada release. Por eso R0 se achica: la medición del tiempo real no compite con pantallas de back office.
   - **Cobro**: carril paralelo desde el día uno con los trámites de tiempos externos (ARCA, Mercado Pago, Paddle), motor probado con reloj simulado a 24 meses, **conciliación y comprobantes probados en sandbox y en homologación**, y un mes de facturación en sombra antes del primer cobro real.

5. **Una sola fuente de tiempo.** Todo instante de negocio sale del puerto `Clock`, también el que usa la base y el que decide qué trabajo vencido se ejecuta. Si una demo o un test adelanta el reloj, **todo** el sistema ve la misma hora. Sin esto, los tests temporales de cobro son una red con agujeros.

6. **Lo que se vende es dato, y nunca se vende lo que no existe.** Planes, features, precios, beneficios, pruebas y textos localizados de la grilla viven en la base desde R0 (P-10, P-14, P-48, P-62). Una feature entra a un plan a la venta **solo cuando está construida** (P-70); cada release que suma una feature publica una versión de la grilla que solo agrega.

7. **Gratis real desde el lanzamiento y prueba por cuenta.** Desde R4 cada workspace nuevo tiene Completo por N días y después queda en Gratis con sus límites (P-4, P-8, P-65). Cada cuenta vence en su fecha: no hay día de corte masivo, no depende de cuándo salga el cobro y la conversión se reparte en el tiempo.

8. **El cliente es la organización, no la persona.** Plan, prueba, avisos de plan y métricas de clientes son de organizaciones (workspaces) con al menos una presentación. Un alumno que solo rinde tiene cuenta para identificarse y nada más (P-67).

9. **Prioridad de producto**: Evaluaciones (P-31) e instituciones de nivel terciario y universitario (P-71). Se adelanta todo lo que permiten sus dependencias reales (R3) y las instituciones pueden comprar en el primer release de cobro (P-69).

---

## 2. Prerrequisitos de R0 en producción ("P0")

No son un release: son condiciones. Mientras no estén, R0 corre **solo en staging** (con dominio provisional que nunca se imprime en un QR ni se muestra a un piloto).

| # | Prerrequisito | Por qué no puede esperar | Quién | Salida |
|---|---|---|---|---|
| P0.1 | **Nombre y dominio definitivos** (`<dominio>`, `admin.<dominio>`, `mail.<dominio>`) | El origen es la clave de las cookies, del token del participante en `localStorage`, del service worker y la PWA instalada, de las suscripciones push, de la reputación del email y de los QR impresos de los pilotos. Google y Microsoft piden dominio autorizado y URL de privacidad en la pantalla de consentimiento. Paddle y Mercado Pago revisan el sitio del vendedor | Gabriel | Dominio comprado, DNS en el proveedor definitivo, SPF/DKIM/DMARC cargados (NOT-39 corre desde R0) |
| P0.2 | **Paquete legal mínimo** en `es-419` y `en`: términos, privacidad (finalidad, plazos, encargados y transferencia internacional), cookies, política de reembolso en borrador y uso aceptable | F1-83 (aviso de cookies con links a Términos y Privacidad) es criterio de R0; B0 no arranca sin términos y política de reembolso publicados | Gabriel + abogado | Páginas estáticas publicadas en el dominio; R4 las traduce a `pt-BR` y las pule, no las crea |
| P0.3 | **Inscripción de las bases de datos** ante la autoridad de protección de datos (Ley 25.326, art. 21) | Hay datos personales de presentadores desde R0 y de alumnos desde R3 | Gabriel + abogado | Constancia de inscripción |
| P0.4 | **Preguntas al contador** (P-59 más H-22): factura E a Paddle por liquidación, total cero sin comprobante, **categoría de monotributo y tope anual**, régimen de cobro de exportación de servicios en USD, plazo de conservación de comprobantes | El tope del monotributo decide si F8.18 (cambio de condición fiscal) entra antes de R6 | Gabriel + contador | Respuestas escritas en el vault; si cambian una regla de la Fase 8, criterios nuevos **antes de B2** |
| P0.5 | **Consulta al abogado** (H-23 y faltantes): reembolso de F8.6 frente al derecho de revocación de 10 días y el botón de arrepentimiento; botón de baja; modelo de contrato de encargado del tratamiento para instituciones (P-71) | Si cambia F8.6, cambia la máquina de estados del reembolso y el registro de decisiones (P-54) | Gabriel + abogado | Criterios nuevos en la Fase 8 **antes de B2**; modelo de acuerdo de datos listo **antes de R3** |

---

## 3. Cimientos

Cada cimiento entra con su **estructura completa** en R0 (o en el release que se indica cuando no tiene consumidor antes); su **funcionalidad** se completa en el release que la necesita.

"Estructura lista" quiere decir: el modelo, las tablas con su forma final, los puertos y sus suites de contrato existen y tienen **al menos un uso real probado de punta a punta**. Si un cimiento no tiene consumidor real en R0 (por ejemplo `WebPushSender`), entra solo su interfaz, su lugar en el modelo y su test de contrato, apagado por configuración. "Funcionalidad completa" quiere decir que todos sus criterios de aceptación están verdes.

| # | Cimiento | Estructura lista en R0 | Funcionalidad completa en | Por qué desde el principio | Qué pasa si se posterga |
|---|---|---|---|---|---|
| C1 | **Monorepo y CI** (pnpm + Turborepo; `apps/web`, `apps/api`, `packages/*`; `apps/admin` en O1) | Workspaces, `config` compartido, CI con typecheck, lint, unit, integración con Testcontainers, `dependency-cruiser` (capas y módulos, incluido `billing` aislado de P-60 y `notification` como único importador de `MAILER`, NOT-60), script `traceability`, **escaneo de dependencias y de secretos**, build de imágenes y deploy a staging y producción. La API ya arranca con `TRIBU_API_SURFACE` (`public` / `admin`, CD-2) y un meta-test que verifica que la superficie pública no registra ningún controller de `/api/admin/*` | O1 (`apps/admin` y el contenedor `api-admin`) | Las reglas de dependencia y la trazabilidad solo sirven si existen antes del primer módulo | `dependency-cruiser` retroactivo destapa decenas de violaciones; la separación de superficies se "agrega después" y nunca se agrega |
| C2 | **`packages/contracts` + registro de `ErrorCode`** | Esquemas zod de requests, responses y eventos; `ErrorCode` con su mapa a HTTP; filtro de excepciones por `code`; DS-20. **`PlanCode` es un string** (no un enum) y `UpgradeRequiredError.requiredPlan` es `PlanCode.nullable()` desde el primer día (H-01, CD-8, CD-12) | R0 | Columna del tipo compartido (P-6). Si el contrato del paywall nace como enum, R1–R3 lo consumen y R4 lo rompe | Cambio de tipo en un contrato que ya usan todos los paywalls |
| C3 | **i18n** (`packages/i18n`) | Catálogos ICU `es-419` y `en`, carpeta `pt-BR` apagada, resolución de idioma (P-33), "Mi cuenta" con idioma y huso (P-47), formatos (P-57, con su spike de medio día), CI de claves, pseudo-idioma, lint de textos sueltos. I18N.A a I18N.D. Catálogo `admin.*` solo en `es-419` (CD-19) | I18N.E en R1, I18N.F en R2–R3, I18N.G–I en R4 | Ya decidido (nace en la Fase 1) | Extraer textos de cientos de componentes después |
| C4 | **Sistema de diseño** (`packages/ui`) | Tokens (motion medido, P-18 y P-28), Storybook, lint de estilos propios, componentes de base y de participante de la Fase 1. **Objetivo declarado WCAG 2.2 AA** con axe en los E2E desde la primera pantalla | Crece con cada release | P-18. El lint y el axe son baratos solo antes de la primera pantalla | Cada pantalla trae su CSS; accesibilidad retroactiva |
| C5 | **Puertos con suite de contrato** | Los de la Fase 1 (`RealtimeGateway`, `RealtimeTokenIssuer`, `RealtimeClient`, `KeyValueStore`, `RateLimiter`, `Clock`, `IdGenerator`, `Telemetry`, `IdentityProvider`) **más** `Mailer`, `MailDeliveryFeedback` y `OutboxDispatcher` (adelantados por la spec de Notificaciones), `StaffIdentityProvider` (CD-3) y `JobScheduler` (adelantado de la Fase 3 porque el outbox y los vencimientos lo necesitan), cada uno con adapter, fake en memoria y suite de contrato | `BlobStorage` en R1 (Fase 2), `WebPushSender` y `DocumentRenderer` en R2, `ContentModerator` en R3b, `PaymentGateway`, `BillingEngine` e `InvoiceIssuer` en el carril B | P-7: la suite de contrato es lo que garantiza el "plug and play" | El primer adapter se vuelve "el" proveedor |
| C6 | **Outbox, cola y trabajo vencido** | `outbox_event` en la misma transacción que el cambio; `PgBossOutboxDispatcher` con reintentos e idempotencia por `eventId`; cola de muertos consultable **por CLI**; `JobScheduler` con clave de idempotencia; **`DueWorkRunner`**: tabla de vencimientos (`dueAt`, `kind`, `key`, `status`) y un tick que pregunta al `Clock` qué venció, en lugar de confiar en el `startAfter` de pg-boss para la lógica de negocio (H-07) | R2 (exportaciones), R3 (cierre de evaluaciones, `GradesPublished`), R5 (renovaciones, dunning, comprobantes) | La Fase 1 ya manda emails (NOT.A, NOT.D). `GradesPublished` y todo el cobro dependen del camino durable | Emails "a mano" después del commit; reescritura de todos los envíos al llegar el cobro |
| C7 | **`Clock` y simulación del tiempo, en todo el sistema** | Puerto `Clock` en todo cálculo de tiempo (lint: prohibido `new Date()` fuera del adapter). **Regla de SQL** (lint sobre las migraciones y las consultas): ninguna columna con `default now()`, ningún trigger ni consulta de negocio con `now()` o `CURRENT_DATE`; el instante entra como parámetro. `FakeClock` para tests; **arnés de simulación temporal** (avanzar el reloj, correr el `DueWorkRunner`, verificar invariantes); `OffsetClock` **solo en staging**, adelantable por CLI y después desde la consola. La suite de contrato de `JobScheduler` incluye "con `OffsetClock` +30 días, lo vencido corre" | R1 (cuenta regresiva), R2 (quiz y anonimización), R3 (ventanas de evaluación), R4 (fin de prueba), B1–R5 (24 meses de cobro, F8.13) | Lección del otro proyecto: los errores de plata aparecen con el paso del tiempo. Un test de 24 meses verde con `FakeClock` mientras la base usa su propia hora esconde justo esos errores | Demos temporales que no funcionan; tests verdes que mienten |
| C8 | **Entitlements, módulo propio** (`entitlements`, separado de `billing`, H-18) | Catálogo `feature` con su seed (incluidas las *futuro* con `upcoming = true`); **`plan` con la forma final de `0008b`** (`code varchar(30)` PK, `kind`, `saleStatus` de 5 estados, `checkoutMode`, `offeredLines`, `sortOrder` único, `version`, `createdBy → staffUser`); `planPrice` con su forma final (`validFrom`, `createdBy → staffUser`, inmutabilidad sin `now()`); `planGridVersion` y `planGridCell`; `organizationGrant` con `bundleId` y **beneficio "equivalente a un plan"** (H-15); `EntitlementPolicy`, `@RequiresFeature`, `useEntitlement`, G-49. Resolver con **dos capas** activas: plan vigente de la organización (Gratis si no hay suscripción) y beneficios. Seed: `FREE` y `COMPLETE` (ver R0) | R3 (cuatro capas: promociones, restricciones y versión fijada), R4 (prueba por cuenta, grilla editable desde la consola), R5 (capa 1 con suscripciones reales) | Cada fase que suma algo pago ya llama a `@RequiresFeature`. La forma del plan es la que referencian todas las FK | Cambiar el tipo de la PK de `plan` en R4, migrar FK `createdBy`, recorrer módulos para meter paywalls |
| C9 | **Multi-tenant (organización = workspace)** | Toda raíz de agregado lleva `organizationId` y los repositorios filtran desde el contexto del request; **workspace perezoso** (P-67): la cuenta nace sin organización y el workspace personal se crea al hacer la primera presentación o al aceptar una invitación a un workspace; `PresentationAccessPolicy` con el enum de roles completo (`OWNER`, `EDIT`, `COMMENT`, `VIEW`; workspace `ADMIN`/`MEMBER`/`MEMBER_LITE`) aunque en R0 solo se use `OWNER` | R3 (Admin del workspace), R6 (colaboración completa) | Suscripción, entitlements, retención y evaluaciones son por organización. El workspace perezoso cambia F1-01 y F1-06: tiene que decidirse antes de la primera migración | Datos cruzados entre clientes; miles de workspaces vacíos de alumnos en las métricas y en los avisos de plan |
| C10 | **Notificaciones** (módulo `notification`, según su spec) | NOT.A y NOT.D completos: catálogo cerrado `NOTIFICATION_CATALOG`, `Notification` con `kind` + `params`, idempotencia `(dedupeKey, recipientKey)`, `Mailer` con React Email, supresión por rebote y queja, webhooks del proveedor, claves `security.*`. Canales como Strategy con `InAppChannel` y `PushChannel` presentes como interfaz y apagados. Audiencias `APP` y `ADMIN` separadas (R-NOT.20) | R2: NOT.B, NOT.C y NOT.E (preferencias, pausa, resumen, campana, push, baja en un clic). R3: claves `assessments.*`. R4: claves `PLAN` y campana de la consola. R5: `BILLING` y `admin.*` de cobro (NOT.F). R6: `collaboration.*` y `comments.*` | La spec lo pide así (H-08); un aviso no obligatorio a alumnos sin baja de un clic en R3 no es aceptable | Cinco formas distintas de avisar; R3 sin baja de un clic |
| C11 | **Auditoría y trazas de dominio** (H-13) | Dos mecanismos, no uno: **`adminAuditLog`** (CD-16: append-only, encadenada por hash, actores `STAFF` o `SYSTEM`, con la columna nueva `surface` = `CLI`, `WEB` o `JOB`), usada desde R0 por la CLI; e **historial de dominio dentro de cada agregado** cuando la acción la hace un cliente (por ejemplo el ajuste de nota de la Fase 12, con `adjustedBy → user` y motivo) | R0 (CLI), O1 (consulta web), R3 (historial de notas), R5 (cobro) | Las acciones de staff y las de clientes tienen actores, permisos y retenciones distintas; una sola tabla no puede tener FK a los dos | Tres mecanismos o una tabla sin FK posible |
| C12 | **Observabilidad y eventos de producto** | Logs JSON con `requestId`, `sessionId`, `participantId`, `organizationId` (sin emails en claro, R-NOT.21); OpenTelemetry; health checks por adapter. **Eventos de producto propios** con **catálogo cerrado** (`PRODUCT_EVENT_CATALOG`, como el de notificaciones), solo ids (nunca nickname, email ni texto libre), alimentados por outbox y con retención alineada a P-13 (H-25) | R1 (tablero de pilotos por CLI y en O1), R4 (embudo), R5 (conversión) | Los criterios de salida solo son medibles si las métricas existen antes del piloto | Se pasa de release por intuición; datos de alumnos sin regla de retención |
| C13 | **Operación interna por comandos** (P-68, CD-7) | Módulo `backoffice` con `staffUser`, roles y permisos (CD-4), 2FA TOTP (CD-5), `adminActionPreview` y **todo cambio de operación como comando `preview` → `confirm`** con motivo e `Idempotency-Key`. Primera interfaz: **CLI** (`pnpm --filter api admin:<comando>`) que corre en el servidor, pide email y código TOTP del staff, muestra la tabla Hoy / Nuevo / Diferencia y escribe en `adminAuditLog`. Comandos de R0: `bootstrap-owner`, dar o quitar beneficios a una organización, publicar una versión de la grilla que solo agrega, ver y reintentar la cola de muertos, adelantar el `OffsetClock` (solo staging) | O1 (web: login, clientes, beneficios, auditoría), O2 (promociones, restricciones, pruebas), O3 (planes, grilla, simulador, métricas: consola completa antes de R4), O4 (suscripciones y facturación) | La consola web es otra interfaz sobre **los mismos comandos**: no hay que reescribir nada cuando llega. Ninguna ruta de administración existe jamás en `apps/web` (P-61) | Un `/admin` provisorio en la app pública o scripts SQL a mano sin auditoría |
| C14 | **Seguridad base** | Rate limit en endpoints públicos, CSP, cookies HttpOnly, secretos fuera del repo con rotación documentada, escaneo de dependencias y secretos en CI, alertas fuera de horario a un destinatario definido | Prueba de intrusión antes de R3 (datos de alumnos) y antes de R5 (plata) | Los pilotos de R1 ya tienen datos de docentes | Un incidente en el piloto mata la relación con la institución |
| C15 | **Datos personales** (transversal nueva, ver sección 12) | Registro de `PersonalDataContributor` (Strategy): cada módulo que guarda datos personales implementa `export(userId)` y `erase(userId)`; un test de arquitectura falla si una tabla con columnas marcadas como personales no tiene contribuidor. Retención como **dato por organización** (P-13, P-37) | R2 (borrado y exportación de cuenta en "Mi cuenta"), R3 (regla de supresión frente a la retención de notas) | Agregar borrado a diez módulos después es buscar datos personales a mano | Pedidos de supresión que no se pueden cumplir; incumplimiento de la Ley 25.326 |
| C16 | **Operación de datos y despliegue** | Backups con **WAL continuo** (pérdida máxima ≤ 15 min), copia cifrada fuera del proveedor del VPS, **simulacro de restauración** con tiempo medido; migraciones **expandir / contraer** obligatorias (lint: una migración que borra o renombra columnas en uso falla); seeds por entorno (local, staging con datos demo, producción vacía); prohibido copiar producción a staging sin anonimizar | R1 (despliegue con drenaje), R3 (entorno de demo comercial), R5 (conservación fiscal) | Un despliegue que corta una evaluación en curso o un backup que nunca se restauró no se descubren hasta el peor día | Pérdida de datos o cortes en horario de clase |

---

## 4. Releases por valor

### Resumen de la secuencia

| Release | Nombre | Para quién | Contenido | Carriles en paralelo |
|---|---|---|---|---|
| P0 | Prerrequisitos | — | Dominio, legales mínimos, inscripción de bases, contador, abogado | B0 arranca acá |
| R0 | Esqueleto que camina | Equipo y docentes de las entrevistas (P-40), como demo | Fase 1 + cimientos C1–C16 (estructura) + DS inicial + I18N.A–D + NOT.A + NOT.D | O0 (CLI), B0 |
| R1 | Primera clase interactiva | 5–10 docentes piloto (terciario y universidad primero) | Fases 2 y 3 + I18N.E + despliegue con drenaje + spikes de cuentas institucionales y push en iOS | B1 |
| R2 | Quiz, resultados y avisos | 20–30 docentes piloto + 1–2 capacitadores de empresa | Fases 4 y 7 + Notificaciones NOT.B, NOT.C, NOT.E + borrado y exportación de cuenta | O1 (consola web base), B1 |
| R3 | Evaluaciones | 1–2 instituciones terciarias o universitarias | Fase 12 + Fase 9 mínima + resolver de cuatro capas de la 8.1 + claves `assessments.*` | O2, B2 |
| R3b | Paleta completa (en paralelo a R3) | Empresas y eventos piloto | Fases 5 y 6 | — |
| R4 | Lanzamiento abierto | Público general (es, en; pt-BR beta) | Fases 10 y 10.1 + 8.1 completa + prueba por cuenta + Gratis real + claves `PLAN` + centro de ayuda | O3 (consola completa antes de salir), B2 → facturación en sombra |
| R5 | Cobro en pesos | Docentes, empresas e **instituciones con licencias y Net-30** | Fase 8 núcleo en ARS + licencias + prorrateo + Net-30 + línea educativa + precio fundador | O4, B3 |
| R5b | Cobro en dólares | Clientes fuera de Argentina | Paddle (`PaddleBillingEngine`) | — |
| R6 | Equipos y planes divididos | Equipos e instituciones que colaboran | Fase 9 completa + dividir y fusionar planes + plantillas de equipo | — |
| R7 | IA (MCP) | Usuarios de Claude y ChatGPT | Fase 11 | — |
| Post-MVP | LTI 1.3, secundaria, responsable inscripto, Mobbex | — | P-36, P-71, F8.18, P-56 | — |

### Carril de operación (consola)

Cumple P-68: CLI auditada al principio, consola web completa antes del lanzamiento abierto. Todos los pasos usan los mismos comandos de C13.

| Paso | Cuándo | Qué entrega a Gabriel | Criterios |
|---|---|---|---|
| **O0 — CLI auditada** | R0 | Comandos con vista previa, motivo, TOTP y auditoría: `bootstrap-owner`, beneficios a una organización (incluido "equivalente a Completo"), publicar versión de la grilla que solo agrega, cola de muertos, `OffsetClock` de staging, consulta de la auditoría | Nueva sección F82.0 (ver sección 12) |
| **O1 — Consola web base** | Durante R2 | `apps/admin` en `admin.<dominio>` con `api-admin` por host (CD-1, CD-2), login de staff con 2FA, step-up y sesión corta (F82.1), búsqueda y ficha de cliente en lectura, beneficios, auditoría consultable (F82.6), cola de muertos, tablero de pilotos (eventos de producto) | F82.1, F82.6 y la parte de lectura de F82.4 |
| **O2 — Promociones y restricciones** | Durante R3 | Promociones, restricciones y "Regalar plan por N días" desde la web, con el resolver de cuatro capas de R3 | Criterios de la 8.1 sobre promociones y beneficios, con su pantalla en `apps/admin` |
| **O3 — Consola completa** | Antes de salir R4 (es criterio de entrada de R4) | Planes como datos (crear, renombrar, ordenar, estados de venta, links de acceso), grilla de tildes con borrador, diff y publicación (F82.2, F82.3), simulador (8.1 G5), campana de la consola (NOT.8), métricas de producto y de pruebas | F82.2, F82.3, F82.5 (las métricas que no dependen de cobro) |
| **O4 — Suscripciones y facturación** | En staging durante B2; en producción con R5 | Bloque (d) de la consola sobre los use cases de la Fase 8: ficha con suscripción, facturas, pagos, comprobantes, registrar transferencias, reintentar cobros, reembolsar con límites por rol (CD-17), conciliación, MRR por moneda (CD-18) | F82.4 y F82.5 completas |

"Completa antes del lanzamiento abierto" se lee así: en R4 están todos los bloques de la consola que tienen algo que operar (acceso, planes, grilla, beneficios, promociones, auditoría, métricas de uso). Los bloques de suscripciones y facturación no tienen qué mostrar hasta que exista la Fase 8; se construyen en O4 en staging y salen con R5.

---

### R0 — Esqueleto que camina

**Qué puede hacer un usuario real.** Un presentador se registra (email, Google o Microsoft), crea una presentación (en ese momento nace su workspace), agrega una slide de texto y la presenta: lobby con código de 8 dígitos y QR. Decenas de personas entran desde el celular con el código, eligen nombre y avatar y aparecen en el contador en vivo; si recargan, siguen adentro. Recupera la contraseña por email aunque el proveedor de email haya estado caído. Todo en `es-419` o `en`.

Para Gabriel: desde la CLI del servidor (con su código TOTP) le da "Completo" a la organización de un docente con motivo, y ve la auditoría de esa acción.

**Incluye.**
- Fase 1 completa (F1-01 a F1-84) con los ajustes de la sección 12: workspace perezoso, endpoint de Microsoft (H-28), `participant.userId` y `liveSession.accountRequired`, `presentation.participantLocale` desde la primera tabla.
- Fase 0: tokens, lint, Storybook, axe y los componentes de la Fase 1.
- I18N.A a I18N.D; NOT.A y NOT.D (notificaciones de seguridad por email, supresión, webhooks del proveedor, DNS de email verificado).
- Los dieciséis cimientos con su estructura (sección 3), en particular el schema final de planes y grilla (H-01) sin pantallas.
- **Seed de la grilla `v1`** con solo lo que existe (P-70): `FREE` (`kind=FREE`, `ON_SALE`) y `COMPLETE` (`kind=PAID`, `ON_SALE`, `checkoutMode` de pre-cobro según la pregunta 1, precios de ejemplo de P-14). Las features que todavía no existen quedan con valor en **ningún plan**; cada release posterior publica una versión que solo suma (por CLI hasta O3).
- O0 (CLI auditada).
- Deploy a staging y producción en el VPS (Docker Compose), con backups WAL y su primer simulacro de restauración.
- Spikes de R0 (sección 6): tiempo real a escala, reloj que gobierne Postgres y pg-boss, Better Auth con doble instancia, formatos de next-intl.

**Cimientos que usa.** Todos; es el release que los crea.

**A quién se le muestra.** Al equipo y, como demo, a los docentes de las entrevistas de P-40 (validar la unión por código y el QR en aulas con mala conectividad).

**Criterio de entrada a producción.** P0.1, P0.2 y P0.3 cumplidos.

**Criterio de salida.**
- 100 % de F1-01 a F1-84, NOT.A, NOT.D, I18N.A–D y los DS de la Fase 1 con test (trazabilidad verde, H-26), más los criterios de F82.0.
- Carga: **1.000 participantes simulados** se unen en menos de 60 s; el contador refleja cada unión con p95 < 1 s; 0 uniones perdidas.
- "Matar la api en medio de la sesión": todos reconectan solos y el contador vuelve al número correcto (resincronización por `seq` + snapshot).
- Un email de recuperación encolado con el proveedor caído se entrega cuando vuelve, una sola vez.
- Con el `OffsetClock` de staging adelantado 3 días, un trabajo programado vence y corre sin esperar la hora real (prueba del spike S8).
- Restauración del backup en un entorno limpio en menos de 60 min, con pérdida medida ≤ 15 min.
- `dependency-cruiser`, i18n CI, G-49, DS-20, NOT-01, lint de tiempo en SQL y escaneo de secretos corriendo en cada PR.

**Riesgos.**
- Sobreconstruir cimientos. Mitigación: sin pantallas de consola; cada cimiento tiene un consumidor real o entra apagado con su contrato.
- Better Auth no admite dos instancias con 2FA (CD-3). Plan B ya previsto por la spec: `otplib` + `argon2` detrás de `StaffIdentityProvider`. Se decide en la primera semana (S5) porque cambia tablas.

### R1 — Primera clase interactiva

**Qué puede hacer un usuario real.** Un docente arma una presentación con preguntas de opción múltiple y slides de texto, la presenta con el teclado, usa la cuenta regresiva, muestra el QR cuando hace falta y ve las barras crecer en vivo. Quien llega tarde o se reconecta cae en la slide correcta. Si el equipo despliega una versión nueva en medio de la clase, nadie lo nota.

**Incluye.**
- Fase 2 completa, con `BlobStorage` y `POST /api/assets`. El color libre y el logo ya llaman a `useEntitlement('design.custom_colors')` y `('design.logo')`; los pilotos los tienen por el beneficio "equivalente a Completo", que se actualiza solo cuando la versión `v2` de la grilla suma esas features (H-15).
- Fase 3 completa. "Pedir nombre a los participantes" llama a `live.participant_names_required`. Q&A deshabilitado hasta R3b.
- I18N.E (idioma del participante por presentación, P-43).
- **Despliegue con drenaje**: dos contenedores de api detrás del proxy, cambio sin corte, ventana fuera del horario escolar de AR, ES y BR (H-21).
- Tablero de métricas de piloto por CLI (eventos de producto, C12).
- Spikes de R1: cuentas institucionales de Google y Microsoft (S6), push en iOS (S7), red escolar real.

**Cimientos que usa.** C2, C3, C4, C5 (`BlobStorage`), C6, C7 (cuenta regresiva), C8, C12, C16.

**A quién se le muestra.** 5 a 10 docentes piloto, gratis y por invitación, priorizando terciario y universidad (P-71) y los de las entrevistas (P-40).

**Criterio de salida.**
- ≥ 20 clases reales de ≥ 5 docentes distintos, con ≥ 15 participantes cada una.
- Voto → barra p95 < 500 ms con 300 participantes votando a la vez; con dos instancias de api y el adapter de Redis, la suite de contrato de `RealtimeGateway` sigue verde.
- 0 votos perdidos en la carga.
- **Despliegue durante una sesión de 300 participantes sin votos perdidos ni reconexiones visibles** (H-21).
- Encuesta: **≥ 80 % de los docentes que dieron al menos 2 clases** dicen que lo volverían a usar la semana siguiente (H-27).
- axe sin violaciones serias ni críticas en editor y modo presentación (WCAG 2.2 AA).

**Riesgos.** El editor es la pantalla más compleja (mockup muy iterado). Redes con proxies que cortan WebSocket: se prueba en una red institucional real.

### R2 — Quiz, resultados y avisos

**Qué puede hacer un usuario real.** El docente juega un quiz en vivo con ranking y puntaje por velocidad. Después entra a Resultados, compara sesiones, exporta a Excel o PDF y recibe el aviso de "tu archivo está listo" en la campana, en el celular (push) o por email según sus preferencias, que maneja en "Mi cuenta → Notificaciones" (pausa, resumen diario, dispositivos). Desde "Mi cuenta" también puede **descargar sus datos** y **borrar su cuenta**.

Para Gabriel (O1): entra a `admin.<dominio>` con su 2FA, busca un docente, ve su organización y sus beneficios, le da uno con motivo y consulta la auditoría.

**Incluye.**
- Fase 4 completa, con `explanation`, `AnswerMatcher` y `multiCorrectScoring` (P-35).
- Fase 7 completa: exportaciones (`DocumentRenderer`), retención y anonimización (P-13) como política por organización.
- Notificaciones **NOT.B, NOT.C y NOT.E** como dice su spec (H-08): preferencias, pausa, resumen, límites, agrupación, campana con tiempo real, push con permiso en contexto, `InstallAppHint` en iOS, baja en un clic (R-NOT.12), retención de 90 días. Primera clave no obligatoria: `results.export_ready`.
- **Borrado y exportación de la cuenta** (C15): exportación en JSON + archivos por el pipeline de exportación; borrado con período de gracia y anonimización de lo que deba conservarse.
- I18N.F para exportaciones.
- O1 en paralelo.

**Cimientos que usa.** C5 (`WebPushSender`, `DocumentRenderer`), C6, C7 (fases del quiz, anonimización a 12 meses, resumen diario por huso), C8, C10, C13 (web), C15.

**A quién se le muestra.** 20–30 docentes piloto y 1–2 capacitadores de empresa.

**Criterio de salida.**
- Quiz con **500 participantes simulados**: reveal y ranking p95 < 1 s; puntaje del servidor 100 % igual al esperado.
- ≥ 50 quizzes reales; ≥ 30 % de las sesiones con alguien que entra a Resultados después.
- Arnés: 13 meses simulados; sesiones viejas anonimizadas, nuevas intactas, agregados iguales.
- NOT.B, NOT.C y NOT.E al 100 %; tasa de entrega de email ≥ 98 % con rebotes < 2 % y quejas < 0,1 % (NOT-59).
- Un pedido de borrado de cuenta de prueba deja 0 filas con datos personales de esa cuenta en las tablas marcadas (test de C15) y la exportación contiene todas las tablas con contribuidor.

**Riesgos.** Sincronización de las fases del quiz bajo latencia (carga + `JobScheduler` idempotente). Memoria de `PlaywrightPdfRenderer` en el VPS (medir; el puerto permite moverlo a un worker). R2 es ancho: si hay que cortar, el borrado y la exportación pueden pasar a R3, pero **nunca después de R3** (alumnos con cuenta).

### R3 — Evaluaciones

**Qué puede hacer un usuario real.** Una docente de un terciario o una universidad arma una evaluación desde su quiz, la programa con ventana y límite de tiempo y comparte el link. Los alumnos (mayores de edad) entran con su cuenta institucional de Google o Microsoft, o con email y código si su institución bloquea apps de terceros; rinden desde el celular o la compu y entregan. La docente sigue el avance, da tiempo extra, revisa las respuestas escritas, ajusta notas con motivo, publica (los alumnos reciben campana y push, y email si ella lo eligió) y exporta el XLSX. También puede tomarla en vivo con cuenta obligatoria. El Admin del workspace de la institución gestiona las evaluaciones de sus docentes.

**Incluye.**
- Fase 12 con su trazabilidad completa **salvo** los criterios de roles de colaborador `EDIT`, `COMMENT` y `VIEW` de R12.18, que quedan marcados explícitamente para R6 en la trazabilidad (H-05 b). En R3, R12.18 aplica a dueño y Admin del workspace.
- Fase 9 mínima: rol Admin del workspace (de F9.7) y `PresentationAccessPolicy` con roles.
- **Resolver de cuatro capas de la 8.1** (H-05 a): versión fijada, versión vigente solo si suma, promociones y beneficios, restricciones. Sin el editor de grilla (que llega con O3). Con esto F12-84 (promoción que da ∞ alumnos) queda verde.
- F12-83 corregido a `requiredPlan` = plan `ON_SALE` de menor orden con la feature (R82.20).
- **Límite de alumnos fijado al programar** (H-17): una evaluación `SCHEDULED` conserva el límite vigente al programarla aunque después venza un beneficio, una prueba o una promoción (criterio nuevo en F12.9).
- `assessments.custom_retention` (P-37) queda en **ningún plan** (P-70) y se habilita por beneficio a las instituciones piloto que lo necesiten.
- Claves `assessments.grades_published` y `assessments.closed`; `PushPermissionBanner` al entregar.
- Regla de **supresión frente a retención** (C15): un alumno que pide borrar su cuenta durante la retención de notas de su institución queda anonimizado ("Alumno N", sin email), con la nota conservada (P-58), y se le informa por qué.
- Ingreso alternativo **email + código de un solo uso** para alumnos (plan B del spike S6).
- **Entorno de demo comercial** con datos ficticios para mostrar a instituciones (C16).
- Guía para el administrador de sistemas de la institución (cómo habilitar Tribu en Google Workspace y Microsoft 365) y buzón de soporte con tiempo de respuesta medido.
- Prueba de intrusión previa (C14).
- O2 en paralelo.

**Cimientos que usa.** C6, C7 (ventanas, vencimientos y extensiones con el arnés; `OffsetClock` para demostrar una evaluación de una semana en una tarde), C8 (cuatro capas), C9 (Admin), C10, C11 (historial de ajustes dentro del agregado), C15.

**A quién se le muestra.** 1–2 instituciones **terciarias o universitarias** (P-71), con el beneficio "equivalente a Completo" cargado por la consola y el **acuerdo de tratamiento de datos** de P0.5 firmado.

**Criterio de entrada.** Spike S6 resuelto con la institución piloto (o el plan B en verde); acuerdo de datos firmado; prueba de intrusión sin hallazgos críticos abiertos.

**Criterio de salida.**
- ≥ 3 evaluaciones reales a ritmo propio con ≥ 25 alumnos cada una, de punta a punta.
- 0 intentos perdidos (auditoría cruzada con los logs).
- Arnés: 200 alumnos, ventana de 7 días, límites y extensiones; todos los intentos en el estado esperado sin intervención; un beneficio que vence a mitad de la ventana no deja afuera a nadie (H-17).
- ≥ 95 % de los alumnos ingresan al primer intento (medido con eventos de producto; mide el riesgo de S6).
- Las docentes validan las decisiones D12 sujetas a entrevistas (P-40, P-58).

**Riesgos.** Cuentas institucionales bloqueadas (S6, con plan B). Competencia con R3b por atención: si hay que elegir, gana R3.

### R3b — Paleta completa (en paralelo a R3)

**Qué puede hacer un usuario real.** Nube de palabras animada, respuestas abiertas con votos, escalas, ranking y preguntas de la audiencia con votos y moderación.

**Incluye.** Fases 5 y 6 completas, con `ContentModerator` y listas por idioma (I18N-35). `qa.moderation` y el filtro de lenguaje llaman a sus keys. La grilla publica una versión que suma esas features a Completo (y a Gratis lo que corresponda).

**Cimientos que usa.** C5 (`ContentModerator`), C8, C3.

**A quién se le muestra.** 2–3 empresas o eventos piloto, más los docentes de R1 y R2.

**Criterio de salida.** ≥ 10 sesiones reales con nube o Q&A; nube con 500 participantes enviando 3 palabras cada uno sin perder palabras; Q&A con 200 preguntas y votos concurrentes sin duplicados.

### R4 — Lanzamiento abierto

**Qué puede hacer un usuario real.** Cualquier persona llega por Google a `/funciones/nube-de-palabras`, se registra en un clic, hace el onboarding, elige una plantilla y da su primera clase o reunión. Su workspace tiene **Completo por N días** (chip "Prueba de Completo: te quedan 12 días"); al terminar recibe los avisos de 7 y 1 día y pasa a Gratis, donde lo creado queda en solo lectura (GD-3) y la sesión en vivo nunca se corta. En `/planes` ve Gratis y Completo con sus precios reales; como todavía no se puede comprar, el botón de Completo lo anota en la lista "Avisarme cuando se pueda comprar" (pregunta 1). Tiene biblioteca, carpetas, temas y plantillas; avisos por campana, email y push; sitio en `es-419`, `en` y `pt-BR` beta; y un centro de ayuda.

Para Gabriel (O3): consola completa para planes, grilla, beneficios, promociones, pruebas ("Extender prueba por N días"), simulador y métricas.

**Incluye.**
- Fase 10 completa. El paso "Elegí un plan" del onboarding sigue oculto hasta R5.
- Fase 10.1 completa con **pt-BR beta** (P-42, P-46), sin campañas para Brasil hasta que haya cobro en USD (R5b).
- Fase 8.1 completa: panel del cliente (G6), canje de códigos (G7), avisos de fin (G8) por `plan.entitlement_expiring` y `plan.entitlement_ended`.
- **Prueba por cuenta** (P-65): promoción permanente con audiencia "workspaces creados hace menos de N días" (G-23 con la edad medida desde la creación de la organización, no de la cuenta: sección 12), plan Completo; extensible desde la consola con "Regalar plan por N días" (paquete de beneficios "equivalente a Completo", CD-17). Los alumnos sin workspace no entran (P-67). Los pilotos siguen con su beneficio.
- Claves de `PLAN` y campana de la consola (NOT.F parcial).
- I18N.G, I18N.H, I18N.I. Legales traducidos a `pt-BR`.
- **Centro de ayuda mínimo** (H-24): artículos estáticos en el sitio en `es-419` y `en`, buscables, enlazados desde el menú "Ayuda" de la 10.1; **página de estado** del servicio; buzón de soporte con tiempo de respuesta publicado (lo que hoy define `support.level = help_center` y `online`).
- **Precios reales cargados** (P-14) en ARS y USD para las dos líneas, mensual y anual (R82.14 exige los dos para `ON_SALE`).
- Embudo de producto (C12): registro → primera presentación → primera sesión con ≥ 5 participantes → vio un paywall → se anotó en la lista.

**Cimientos que usa.** Todos; en particular C8 completo, C10 (`PLAN`), C13 (O3).

**A quién se le muestra o vende.** Público general, sin cobrar. A instituciones y empresas piloto se les manda propuesta comercial con los precios reales y la fecha estimada de R5.

**Criterio de entrada.** O3 terminado (P-68); precios reales cargados; Lighthouse y legales listos; presupuesto de infraestructura del primer año revisado (sección 8).

**Criterio de salida.**
- Lighthouse ≥ 90 en performance, accesibilidad y SEO en home, `/funciones/*` y `/planes`; sitemap y `hreflang` validados.
- ≥ 500 **workspaces** creados (no cuentas: los alumnos no cuentan) en las primeras 4 semanas y ≥ 25 % con al menos una sesión con ≥ 5 participantes.
- Arnés: una cohorte de pruebas escalonadas vence día por día; cada workspace recibe sus avisos de 7 y 1 día; al vencer queda en Gratis sin cortar ninguna sesión en vivo, y **ningún día concentra más del 10 % de los vencimientos del mes** (H-02).
- Tasa de entrega de email ≥ 98 % en el dominio definitivo.
- Centro de ayuda con ≥ 20 artículos y mediana de primera respuesta del buzón ≤ 1 día hábil.

**Riesgos.**
- R4 sigue siendo ancho. Corte natural: **R4a** (10 + 10.1 + centro de ayuda) y **R4b** (8.1 completa + prueba por cuenta + Gratis real), siempre con R4b antes de abrir el registro masivo.
- SEO tarda meses: por eso el sitio sale antes del cobro.

### R5 — Cobro en pesos

**Qué puede hacer un usuario real.** Un docente o una persona de empresa en Argentina ve `/planes` con Gratis y Completo, en ARS, mensual o anual, línea Educación o Empresas. Paga con Mercado Pago, recibe su factura comercial y su comprobante de ARCA, ve su facturación, desactiva la renovación o pide el reembolso según la política validada por el abogado. Un docente con email institucional ve los precios de Educación al instante; si no, sube una constancia que se revisa en la consola. **Una institución compra 25 licencias** con descuento por volumen, las asigna a sus docentes, agrega 5 más a mitad de período pagando el prorrateo y **paga por transferencia a 30 días** (P-69). Los pilotos reciben su **precio fundador** (P-66). Quienes estaban en la lista de espera reciben "Ya puedes comprar Completo".

Para Gabriel (O4): suscripciones, facturas, comprobantes (reintentar rechazados), registrar transferencias, conciliación diaria, MRR en ARS y alertas, incluida la de facturación anual acumulada contra el tope del monotributo.

**Incluye.** La Fase 8 con el modelo completo (construido en B1–B2) y esta funcionalidad:

| Va en R5 | Secciones de la Fase 8 |
|---|---|
| Página de planes, paywalls, checkout **con selector de licencias** | F8.1, F8.3, F8.4 |
| Ciclo, facturas, reembolso (con lo que diga P0.5), `INCOMPLETE`, dunning | F8.5, F8.6, F8.9, F8.11, F8.12 |
| **Prorrateo al agregar licencias** | F8.10 |
| **Net-30 con registro manual de transferencias** para instituciones | F8-55 y la parte de Net-30 de F8.12 y F8.16 (comprobante al facturar, P-52) |
| Línea educativa | F8.7 |
| Ciclo completo con reloj simulado | F8.13 |
| Webhooks, conciliación, comprobante C (monotributo), notas de crédito, adapters, registro de decisiones | F8.14, F8.15, F8.16, F8.17, F8.19, F8.20 |
| Correcciones de la revisión | F8.8 |
| Notificaciones de cobro y de la consola | NOT.F |
| Consola | O4 |

Queda fuera: USD con Paddle (R5b), factura E (sale con R5b), F8.18 (cambio de condición fiscal: post-MVP, salvo que P0.4 diga que el tope se alcanza antes).

**Precio fundador (P-66)**: cupón `FOREVER` sobre Completo para cada organización piloto; su beneficio de piloto recibe fecha de fin con aviso previo (detalle en la pregunta 5). Se carga con un comando de la consola, auditado.

**Cimientos que usa.** C6 (webhooks, comprobantes, dunning), C7 (todo el ciclo), C8 (capa 1 con suscripciones reales, GD-2), C10 (`BILLING`), C11, C13 (O4).

**A quién se le vende.** Docentes individuales (Educación), profesionales y equipos chicos (Empresas) e **instituciones** con licencias y Net-30, todos en Argentina.

**Criterio de entrada** (H-12).
- B2 terminado: F8.13 verde (24 meses simulados con el reloj gobernando base y cola), suites de contrato de Mercado Pago y ARCA contra sandbox y homologación en el job nocturno.
- **Un mes de facturación en sombra** a las organizaciones piloto: facturas comerciales con cupón 100 % (o a cero), comprobantes en homologación de ARCA, una institución piloto con Net-30 simulado y transferencias registradas por la consola, y **conciliación diaria con 0 diferencias durante 30 días seguidos**.
- Respuestas del contador (P0.4) y del abogado (P0.5) aplicadas a la spec y en verde.
- Mercado Pago "Pagos automáticos" aprobado, o el modo `PREAPPROVAL` en verde (P-56).
- Certificado de producción de ARCA y punto de venta habilitados.
- Prueba de intrusión sin hallazgos críticos.

**Criterio de salida.**
- Cobertura de decisiones de cobro (P-54) al 100 % en CI.
- Conciliación diaria con 0 diferencias durante 30 días seguidos **en producción**.
- ≥ 20 suscripciones pagas en los primeros 30 días y **≥ 1 institución con ≥ 5 licencias** pagando por Net-30 (umbrales propuestos).
- 0 comprobantes en `PENDING` más de 6 h sin alerta.

**Riesgos.** ARCA (tiempos externos; mitigado por B0 y la sombra). Mercado Pago (modo `PREAPPROVAL` previsto). Monotributo: si P0.4 indica que el tope se alcanza en el primer año, F8.18 se adelanta a R6.

### R5b — Cobro en dólares

**Qué puede hacer un usuario real.** Alguien fuera de Argentina compra Completo en USD con Paddle como vendedor legal (P-30) y recibe el recibo de Paddle (Tribu solo avisa por la campana, decisión 8 de Notificaciones). Tribu emite la factura E por cada liquidación de Paddle (si P0.4 lo confirma).

**Incluye.** `PaddleBillingEngine` con su proyección local (ya construido y probado contra sandbox en B2), `BillingEngineResolver` por país (D20), factura E, conciliación de liquidaciones en USD.

**Criterio de entrada.** Spike S4 confirmado (Paddle acepta y le paga a un vendedor con base en Argentina) y una semana de sombra con el sandbox de Paddle sin diferencias. Si S4 falla, ver pregunta 4.

**Criterio de salida.** ≥ 5 suscripciones en USD en los primeros 30 días; conciliación de la primera liquidación sin diferencias. Recién acá se habilitan campañas para Brasil (pt-BR).

### R6 — Equipos y planes divididos

**Qué puede hacer un usuario real.** Una docente invita a colegas a ver, comentar o editar su presentación; comentan por slide con menciones; editan a la vez viendo quién está en qué slide. Los colaboradores con rol "editar" gestionan evaluaciones. Plantillas del equipo.

Para Gabriel: divide Completo en Básico y Pro (o lo que digan los datos), fusiona, retira con sucesor (CD-10) y apaga planes para la venta, sin que nadie pierda lo contratado (GD-2).

**Incluye.**
- Fase 9 completa, incluidos los criterios de roles de la Fase 12 que quedaron marcados para R6, y las claves `collaboration.*` y `comments.*` con silencio por presentación.
- Fase 8.2: dividir, fusionar y retirar (F82.2 estructurales, R82.17 a R82.19).
- `workspace.team_templates` de la Fase 10 si no entró en R4.
- F8.18 si P0.4 lo adelantó.

**Criterio de salida.** Edición simultánea con 5 editores sin pérdida de cambios (F9.5); una división de Completo en staging con el arnés: 12 meses simulados, renovaciones que respetan GD-2 y la grilla vigente, 0 diferencias de facturación; ≥ 3 organizaciones con ≥ 3 colaboradores activos.

**Riesgos.** El cambio de grilla con suscripciones vivas es donde se rompe la confianza: va con su matriz completa de casos y el simulador de la 8.1 en el PR.

### R7 — IA (MCP)

**Qué puede hacer un usuario real.** Desde Claude o ChatGPT pide "armame un quiz de 8 preguntas con estas notas" y obtiene una presentación de Tribu lista; la edita conversando; en planes pagos le pregunta cómo le fue a la clase.

**Incluye.** Fase 11 completa (F11-01 a F11-25) y `/funciones/mcp`. Usa los `QuestionTypeHandler` y el resumen de resultados. `ai.mcp.results` entra en la grilla en una versión que solo suma, cuando está construido (P-70).

**Por qué al final, y por qué podría adelantarse.** Depende de casi todo y su valor comercial crece con un plan pago. Es barato (25 criterios): puede ir en paralelo a R5–R6 (pregunta 6).

**Criterio de salida.** Conector funcionando en Claude y ChatGPT con OAuth 2.1; ≥ 100 presentaciones creadas por MCP en el primer mes; costo por presentación dentro del análisis de la spec.

### Post-MVP (ya decidido que viene)

- **LTI 1.3** con Moodle primero (P-36), dentro de un plan institucional (que se crea como dato desde la consola, CD-14).
- **Secundaria** (P-71): cuando haya acuerdo de tratamiento de datos firmado con la institución, consentimiento definido para menores y, si incluye Brasil, la regla de la LGPD para menores de 12. Requiere spec propia antes de construir (edad, quién consiente, qué datos se piden).
- **Responsable inscripto** (P-49, F8.18), cuando el negocio o el tope lo exijan.
- **Mobbex** como segunda pasarela ARS (P-56).
- Productos del relevamiento (Form, Pulse, importar PDF/PPT, pase por evento): pendiente de la decisión de roadmap.

---

## 5. Carril paralelo de cobro

Cada paso entrega algo visible (un comprobante, una pantalla de staging), no solo modelo.

| Paso | Cuándo | Qué entrega | Pantalla o demo |
|---|---|---|---|
| **B0 — Trámites y spikes** | Desde P0 y durante R0 | Pedido de "Pagos automáticos" de Mercado Pago (P-56) apenas exista el sitio con términos (P0.1, P0.2); alta en Paddle y pregunta escrita sobre vendedor argentino (S4); certificado de homologación de ARCA y spike WSAA + `wsfev1` (S2); spike de 1–2 días de Mercado Pago en sandbox (S3, P-50); P0.4 y P0.5 | Un comprobante C de homologación emitido desde un script; informe de cada spike en el vault |
| **B1 — Modelo y registro** | Durante R1–R2 | Módulo `billing` aislado (P-60) que **depende de** `entitlements` y no al revés; `Money` y `Percentage`; máquinas de estado de `Subscription` (con `version`, `endedReason`, `migratedFromPlanCode` de `0008b`), `Invoice` y `CreditNote` exhaustivas; **licencias** (`quantity`) y prorrateo desde el primer modelo; registro de decisiones con su test de cobertura (P-54), incluidas D-020 a D-024 de la consola; el arnés de C7 aplicado a facturación | En staging, por CLI: "crear suscripción de prueba con 10 licencias" y ver la línea de tiempo de facturas al adelantar el `OffsetClock` (que ahora mueve también la base y la cola) |
| **B2 — Motores, adapters y conciliación** | Durante R3–R4 | `InHouseBillingEngine` (prorrateo de licencias incluido), `BankTransferGateway` (Net-30), `MercadoPagoPaymentGateway` en sus dos modos, `PaddleBillingEngine` con su proyección local, `ArcaInvoiceIssuer`; suites de contrato contra sandbox y homologación en el job nocturno; **F8.15 (conciliación) corriendo todos los días contra el sandbox**; F8.13 completo en verde; O4 en staging | Compra en sandbox de punta a punta y una institución Net-30 con la transferencia registrada en la consola de staging, con factura, comprobante de homologación y conciliación visibles |
| **Sombra** | Último mes de B2 (en paralelo al final de R4) | Facturación en sombra a pilotos en producción con cupón 100 % y comprobantes en homologación; conciliación diaria | Reporte diario de conciliación en la consola; es **criterio de entrada** de R5 |
| **B3 — Salida a producción** | R5 (ARS) y R5b (USD) | Checkout, paywalls y facturación del cliente; credenciales de producción; precio fundador cargado | R5, R5b |

---

## 6. Spikes tempranos

Las fechas son relativas al inicio de R0 ("S1" = semana 1). Cada spike termina en un informe en el vault con una decisión, no en código para producción.

| # | Riesgo | Spike | Cuándo | Salida esperada | Si falla |
|---|---|---|---|---|---|
| S1 | **Tiempo real a escala** | Carga con 1.000 uniones y 300 votantes simultáneos sobre Socket.IO en el VPS de producción, con y sin Redis adapter; latencia desde una red celular real | S2–S3 de R0 (y se repite como criterio de salida de R0, R1, R2 y R3b); red institucional real durante R1 | p95 dentro de los umbrales del criterio de salida; tamaño de VPS de la línea base | Paso 2 del camino de escala (varias instancias + Redis) antes de R1; si tampoco alcanza, evaluar el adapter de Ably detrás del mismo puerto (P-3) |
| S2 | **ARCA homologación** | Certificado de homologación, WSAA (ticket de acceso) y `wsfev1` emitiendo una factura C y una nota de crédito C desde un script | Trámite en S1; spike en S2–S4 de R0 | Comprobante C de homologación con CAE; tiempos reales del trámite de producción | Si el trámite de producción se demora, R5 se corre (no se cobra sin comprobante); la sombra puede igual correr en homologación |
| S3 | **Mercado Pago "Pagos automáticos"** | Pedido del acceso en S1 (requiere P0.1 y P0.2); spike de 1–2 días en sandbox con tarjeta guardada y cobro disparado por el motor, y con `PREAPPROVAL` de monto actualizable | Pedido S1; spike S3 de R0 | Decisión de modo (P-50) y diferencias de dunning registradas como decisión | `PREAPPROVAL` (ya previsto en P-56), con su diferencia registrada |
| S4 | **Paddle con vendedor argentino** | Alta de cuenta, pregunta escrita a Paddle sobre pagos a vendedores con base en Argentina y moneda de liquidación; sandbox con un checkout | Alta S1; **fecha límite de respuesta: fin de R1** | Confirmación escrita | USD queda fuera de R5 sin bloquearlo; R5b espera a la alternativa que se evalúe (pregunta 4) |
| S5 | **Better Auth doble instancia** | Dos instancias de Better Auth en el mismo proceso de API con `modelName` y cookies distintas, la del staff con `twoFactor` (TOTP + códigos de recuperación), contra `staffUser` | S1 de R0 (medio día; define tablas) | Las tablas `staff*` finales | `otplib` + `argon2` propios detrás de `StaffIdentityProvider` (CD-3) |
| S6 | **Cuentas institucionales de Google y Microsoft** | Con la institución piloto de R3: pantalla de consentimiento de Google verificada (dominio y privacidad de P0), verificación de editor en Microsoft (Entra), prueba con una cuenta real de alumno del tenant de la institución y de un tenant con consentimiento bloqueado | Durante R1; resultado **antes de empezar R3** | Guía para el administrador de la institución y lista de pasos que la institución tiene que hacer | Ingreso con email + código de un solo uso, probado en R3 |
| S7 | **Push en iOS** | PWA con `scope: "/"` instalada en iPhone (iOS 16.4+), suscripción, push con la app cerrada; medir qué porcentaje de los participantes del piloto usa iOS | Durante R1 (antes de construir NOT.E en R2) | Confirmación del flujo de NOT-42 y el porcentaje de alumnos sin push | Campana + email como canal principal en iOS sin instalar (ya lo prevé `InstallAppHint`) |
| S8 | **Reloj simulado que gobierne Postgres y pg-boss** | Prototipo del `DueWorkRunner`, el lint de `now()` en SQL y la suite de contrato de `JobScheduler` con `OffsetClock` +30 días; revisar el trigger `PRICE_IMMUTABLE` y los `default now()` de todas las specs | S1–S2 de R0, **antes de la primera tabla con columnas de tiempo** | Regla de C7 escrita y en CI; lista de cambios a specs confirmada | Si pg-boss no puede delegar el "cuándo", toda la lógica de vencimiento pasa al `DueWorkRunner` y pg-boss queda solo como cola de ejecución inmediata |
| S9 | Formatos de next-intl (P-57) | Medio día: región del navegador cuando el idioma coincide | S1 de R0 | Confirmación de P-57 | Formato por idioma, sin región |
| S10 | Memoria del render de PDF | `PlaywrightPdfRenderer` con 20 exportaciones concurrentes en el VPS | Inicio de R2 | Memoria medida y decisión de worker aparte | Render en un contenedor aparte (el puerto lo permite) |

---

## 7. Migraciones por release

Resuelve H-19. Las specs pasan a citar **tablas y columnas**, no números de migración. Las migraciones de Drizzle se generan en el orden en que se construyen los releases. Toda migración sigue **expandir / contraer** (C16): primero se agrega lo nuevo compatible con el código viejo, se despliega, se migra el dato y recién en un release posterior se borra lo viejo.

| Release | Tablas que nacen (con su forma final) | Notas |
|---|---|---|
| R0 | Tablas de Better Auth de la app y del staff (S5); `presentation` (con `participantLocale`), `liveSession` (con `accountRequired`), `participant` (con `userId`), slides mínimas; `outbox_event`, `dueWork`, tablas de pg-boss; núcleo de `notification`, `notificationDelivery`, `emailSuppression`, `emailFeedbackEvent`; `feature`, `plan` (forma de `0008b`), `planPrice`, `planGridVersion`, `planGridCell`, `organizationGrant` (con `bundleId` y beneficio por plan); `staffUser`, `staffRoleAssignment`, `staffAccount`, `staffSession`, `staffTwoFactor`, `staffRecoveryCode`, `staffInvitation`, `adminActionPreview`, `adminAuditLog` (con `surface`); `productEvent` | Seed: `FREE`, `COMPLETE` y grilla `v1` con solo lo construido. Sin `entitlementAudit` (nunca existe: H-01). Sin `account.platformRole` |
| R1 | Slides y preguntas de la Fase 2, `asset`, tablas de la Fase 3 | Versión de grilla que suma diseño y nombres obligatorios |
| R2 | Quiz (Fase 4), resultados y `export` (Fase 7), bandeja de notificaciones, preferencias, `pushSubscription`, `notificationMute`; solicitudes de borrado de cuenta | Versión de grilla que suma exportaciones e historial |
| R3 | Evaluaciones (Fase 12) con historial de ajustes; `promotion`, `promotionGrant`, `promotionRedemption`, `usageCounter`; restricciones (`organizationGrant.kind = RESTRICTION`) | Versión de grilla que suma evaluaciones |
| R3b | Tablas de las Fases 5 y 6 | Versión de grilla que suma nube, Q&A y moderación |
| R4 | Biblioteca, carpetas, temas y plantillas (Fase 10); contenido localizado del sitio; `planAccessLink`; lista de espera de compra | Promoción "Prueba de Completo" como dato |
| B1 (llega a producción con R2–R3, sin uso) | `subscription`, `invoice`, `invoiceLine`, `creditNote`, `coupon`, `couponCode`, `manualPayment`, `sellerFiscalProfile`, `fiscalDocument`, `billingProfile`, conciliación, `subscriptionPeriodAdjustment`, `subscriptionDailySnapshot`; licencias | Se despliegan antes de usarse para que R5 no traiga migraciones grandes; vacías en producción hasta la sombra |
| R6 | Shares, invitaciones, comentarios y presencia de edición (Fase 9) | — |

---

## 8. Lo que faltaba en el plan, ubicado

| Tema | Qué se hace | Dónde |
|---|---|---|
| **Privacidad (Ley 25.326)** | Textos y política (P0.2); inscripción de bases (P0.3); registro `PersonalDataContributor` (C15); borrado y exportación de cuenta en "Mi cuenta" (R2); supresión frente a retención de notas (R3); acuerdo de encargado del tratamiento con instituciones (P0.5, firmado antes de R3); transferencia internacional a proveedores (Resend, Paddle, eventualmente Ably) declarada en la política y con cláusulas contractuales; procedimiento de notificación de incidentes (R3) | P0, R0, R2, R3 |
| **Menores de edad** | P-71: cuentas de alumno solo para terciario y universidad hasta tener acuerdo con la institución; los participantes de sesiones en vivo siguen siendo anónimos sin cuenta, como hoy; secundaria y LGPD como post-MVP con spec propia | R3, post-MVP |
| **Backups y restauración** | WAL continuo (≤ 15 min de pérdida), copia cifrada fuera del proveedor, simulacro medido en R0 y **trimestral** después, con criterio (restauración < 60 min); conservación fiscal de comprobantes según P0.4 desde R5 | R0, R5 |
| **Migraciones sin corte y despliegues** | Expandir / contraer con lint (R0); drenaje con dos contenedores de api y ventana fuera del horario escolar (R1, criterio de salida medible) | R0, R1 |
| **Entornos y seeds** | Local, staging y producción con seeds propios; staging con datos demo y `OffsetClock`; sandbox de pasarelas y homologación de ARCA solo en staging (y en producción solo durante la sombra); prohibido copiar producción a staging sin anonimizar; entorno de demo comercial para instituciones (R3) | R0, R3 |
| **Soporte y centro de ayuda** | Buzón con tiempo de respuesta medido y guía para el administrador de la institución (R3); centro de ayuda mínimo, página de estado y tiempos publicados (R4); canal de denuncia de contenido (uso aceptable, R4) | R3, R4 |
| **Accesibilidad** | Objetivo WCAG 2.2 AA declarado para la app, axe en E2E desde R0, criterio en R1; Lighthouse accesibilidad ≥ 90 en el sitio (R4); revisión manual con lector de pantalla del flujo del alumno antes de R3 | R0–R4 |
| **Capacidad** | Tabla de capacidad con la línea base de S1: VPS, pool de conexiones a Postgres (votos, pg-boss y outbox en la misma base), memoria del render de PDF (S10), umbral para el paso 2 de escala (por ejemplo, CPU sostenida > 60 % o p95 por encima del criterio en la carga). Se revisa en cada criterio de carga | R0 y cada release |
| **Costos** | Presupuesto mensual por release: VPS, backups externos, email (Resend), almacenamiento, dominio, certificados, monitoreo, comisiones de pasarela (≈ 4,10 % de Mercado Pago, P-56; la de Paddle) y costo por sesión y por alumno; línea base en R0, revisión antes de R4 (abrir al público) y antes de R5 (márgenes por precio) | R0, R4, R5 |
| **Métricas de producto** | Catálogo cerrado de eventos sin datos personales (R0); activación de pilotos (R1); embudo registro → primera presentación → sesión con ≥ 5 → paywall → lista o compra, y retención por cohorte semanal (R4); conversión de prueba a pago y MRR (R5) | R0, R1, R4, R5 |
| **Seguridad operativa** | Escaneo de dependencias y secretos en CI (R0); prueba de intrusión antes de R3 y de R5; plan de incidentes con responsable de guardia (R3) | R0, R3, R5 |

---

## 9. Mapa de dependencias

```mermaid
flowchart TB
  P0[P0 Prerrequisitos<br/>dominio, legales, bases, contador, abogado]

  subgraph CIM[Cimientos - estructura en R0]
    C1[C1 Monorepo, CI, superficies]
    C2[C2 contracts + ErrorCode + PlanCode]
    C3[C3 i18n]
    C4[C4 Diseño + WCAG]
    C5[C5 Puertos + suites]
    C6[C6 Outbox + DueWorkRunner]
    C7[C7 Clock en app, base y cola]
    C8[C8 Entitlements propio, plan 0008b]
    C9[C9 Multi-tenant + workspace perezoso]
    C10[C10 Notificaciones NOT.A/D]
    C11[C11 adminAuditLog + historial de dominio]
    C12[C12 Observabilidad + eventos de producto]
    C13[C13 Comandos + CLI auditada]
    C14[C14 Seguridad]
    C15[C15 Datos personales]
    C16[C16 Backups, migraciones, entornos]
  end

  R0[R0 Esqueleto que camina<br/>Fase 1]
  R1[R1 Primera clase<br/>Fases 2 y 3]
  R2[R2 Quiz, resultados y avisos<br/>Fases 4 y 7 + NOT.B/C/E]
  R3[R3 Evaluaciones<br/>Fase 12 + 9 mínima + 8.1 cuatro capas]
  R3b[R3b Paleta completa<br/>Fases 5 y 6]
  R4[R4 Lanzamiento abierto<br/>10, 10.1, 8.1, prueba por cuenta]
  R5[R5 Cobro ARS<br/>licencias + Net-30]
  R5b[R5b Cobro USD<br/>Paddle]
  R6[R6 Equipos y planes divididos<br/>Fase 9 + 8.2 estructurales]
  R7[R7 IA MCP<br/>Fase 11]
  LTI[Post-MVP: LTI 1.3]
  SEC[Post-MVP: secundaria]

  O0[O0 CLI] --> O1[O1 consola base] --> O2[O2 promociones] --> O3[O3 consola completa] --> O4[O4 suscripciones]
  B0[B0 Trámites y spikes] --> B1[B1 Modelo y registro] --> B2[B2 Motores y conciliación] --> SH[Sombra 30 días]

  P0 --> R0
  P0 --> B0
  CIM --> R0
  R0 --> O0
  R0 --> R1 --> R2 --> R3
  R1 --> R3b
  R2 --> O1
  R3 --> O2
  R3 --> R4
  R3b --> R4
  O3 --> R4
  R4 --> R5
  SH --> R5
  O4 --> R5
  R5 --> R5b
  S4{{S4 Paddle}} --> R5b
  R5 --> R6
  R4 --> R7
  R5 -.->|ai.mcp.results pago| R7
  R3 --> LTI
  R6 --> LTI
  R3 --> SEC

  S6{{S6 cuentas institucionales}} --> R3
  S7{{S7 push iOS}} --> R2
  S5{{S5 Better Auth doble}} --> C13
  S8{{S8 reloj en base y cola}} --> C7
  S1{{S1 tiempo real}} --> R0
  S2{{S2 ARCA}} --> B2
  S3{{S3 MP Pagos automáticos}} --> B2

  C7 -.-> R3
  C7 -.-> B1
  C8 -.-> R3
  C8 -.-> R4
  C10 -.-> R2
  C15 -.-> R2
  C9 -.-> R3
  C11 -.-> R3
```

Lectura: flechas llenas = "no puede empezar (o salir) sin"; punteadas = "acá se completa la funcionalidad de ese cimiento"; hexágonos = spikes que condicionan. R3 y R3b son paralelos; los carriles O y B corren al lado de los releases y desembocan en R4 (O3) y R5 (O4, sombra).

---

## 10. Construir pensando en lo que viene

D1 a D25 de la iteración 1 se mantienen con las correcciones marcadas; D26 en adelante son nuevas.

| # | Decisión temprana | Release donde se toma | Lo necesita | Qué evita |
|---|---|---|---|---|
| D1 | `participant.userId` nullable y `liveSession.accountRequired` | R0 | R3 (F12-50) | Migrar participantes con datos |
| D2 | `presentation.participantLocale` en la tabla inicial | R0 | R1 (I18N.E) | Backfill inventado |
| D3 | `LocalizedText` en `contracts` y `jsonb` validado | R0 | R4 (grilla, plantillas, P-48) | Dos formas de guardar textos |
| D4 | **Corregida (H-01)**: planes como datos con la forma de `0008b` (`code varchar(30)`, `kind`, `saleStatus` de 5 estados, `checkoutMode`, `offeredLines`, `version`); **sin `saleEnabled`** | R0 | R4–R6 | Cambiar la PK y un booleano por una máquina de estados con FK vivas |
| D5 | Todo lo pago llama a `@RequiresFeature` / `useEntitlement` | Desde R1 | R5 | Recorrer el código para meter paywalls |
| D6 | Outbox con idempotencia por `eventId` | R0 | R2, R3, R5 | Reescribir envíos |
| D7 | `organizationId` en toda raíz y filtro en el repositorio | R0 | R3, R5, R6 | Fugas y backfills |
| D8 | Enum de roles completo en `PresentationAccessPolicy` | R0 | R3, R6 | Cambiar la firma en cada fase |
| D9 | `QuestionTypeHandler` (Strategy) | R1 | R2, R3b, R7 | Un `switch` por tipo en cada consumidor |
| D10 | Contenido de slide serializable e inmutable por versión | R1 | R3, R4, R7 | Snapshots ad hoc |
| D11 | Renderer de resultados por tipo y `RESULT_AGGREGATE` | R2 | R3, R7 | Recalcular en cada consumidor |
| D12 | `AnswerMatcher` separado de `ScoringStrategy`; `explanation` | R2 | R3 (P-34, P-39) | Desarmar el quiz |
| D13 | `ExportKind` extensible | R2 | R3 | Pipeline nuevo para notas |
| D14 | Retención como política por organización | R2 | R3, R6 | Reescribir la anonimización |
| D15 | **Ampliada (H-07)**: `Clock` como única fuente de tiempo **también para la base y la cola** + `OffsetClock` en staging | R0 | R1–R6 | Demos y tests temporales que mienten |
| D16 | Huso en el perfil y fechas en UTC | R0 | R3, R5 | Errores de un día |
| D17 | **Corregida**: identidad de staff separada (`staffUser`, `StaffIdentityProvider`, CD-3); sin `account.platformRole` | R0 | O1–O4 | Mezclar staff y clientes |
| D18 | **Corregida (H-08)**: catálogo de notificaciones y canales según su spec; NOT.A y NOT.D en R0 | R0 | R2–R6 | Un mecanismo de aviso por fase |
| D19 | `planPrice` por plan, línea, moneda y período (**adelantado a R0**, porque `ON_SALE` exige precios, R82.14); `sellerFiscalProfile` versionado en B1 | R0 / B1 | R4, R5, post-MVP | Migrar precios |
| D20 | `subscription.billingCountry` y `BillingEngineResolver` | B1 | R5, R5b | "Agregar USD" a un modelo en pesos |
| D21 | Namespace único para `voteKey` y `slug` | R0 | `/v/{slug}` | Colisiones |
| D22 | Better Auth capaz de actuar como servidor OAuth 2.1 | R0 (verificación) | R7 | Cambiar `IdentityProvider` |
| D23 | **Corregida (H-20)**: PWA con service worker de `scope: "/"` desde la Fase 1 | R0 | R2 (push), R3 (alumnos) | Migrar el registro y pedir reinstalar |
| D24 | `GradesPublished`, `Grade.scaleMax`, `AssessmentRoster` | R3 | LTI | Rehacer evaluaciones |
| D25 | **Ampliada (H-25)**: eventos de producto con catálogo cerrado y sin datos personales | R0 | Todos los criterios de salida | Decidir a ciegas; datos sin retención |
| D26 | **Workspace perezoso** (P-67) | R0 | R3, R4, métricas | Alumnos como clientes, workspaces vacíos |
| D27 | Módulo `entitlements` separado de `billing`; `billing` depende de `entitlements` y publica eventos de suscripción (H-18) | R0 | B1, P-60 | `billing` importado por todos los módulos |
| D28 | `DueWorkRunner` + regla de SQL sin `now()` | R0 | R1–R6 | Vencimientos que no ven el reloj simulado |
| D29 | Beneficio "equivalente al plan X" resuelto en el momento (H-15) | R0 | R1–R5 (pilotos), R4 (extender prueba) | Recargar beneficios feature por feature |
| D30 | `feature.upcoming` bloquea valor en planes a la venta (P-70) | R0 | R4–R7 | Vender lo que no existe |
| D31 | Comandos `preview` → `confirm` compartidos por CLI y consola web | R0 | O1–O4 | Reescribir la operación al llegar la web |
| D32 | `adminAuditLog.surface` (`CLI`, `WEB`, `JOB`) | R0 | O1 (consulta) | No saber desde dónde se hizo un cambio |
| D33 | Licencias (`quantity`) en `subscription` desde B1 | B1 | R5 (P-69) | Consolidar suscripciones individuales en una institucional |
| D34 | `checkoutMode` de pre-cobro (`WAITLIST` o `CONTACT_SALES`, pregunta 1) | R0 | R4, R5 | Paywall que dice "no está en ningún plan" (H-04) |
| D35 | Límite de alumnos fijado al programar la evaluación | R3 | R4 (fin de pruebas), R5 | Alumnos que quedan afuera a mitad de examen |
| D36 | `PersonalDataContributor` por módulo | R0 | R2, R3, cada fase nueva | Borrado manual y parcial |
| D37 | Migraciones expandir / contraer con lint | R0 | Todos | Cortes al desplegar |
| D38 | Audiencia de la prueba medida desde la creación de la organización | R4 | R4–R5 | Que un alumno que empieza a dar clases no tenga prueba |

---

## 11. Resolución de hallazgos

| H-xx | Severidad | Cómo se resolvió en la iteración 2 |
|---|---|---|
| H-01 | Bloqueante | R0 nace con la forma final de `0008b` para `plan`, `planPrice`, `planGridVersion`, `planGridCell`, `feature` y `organizationGrant`, con `createdBy → staffUser`, sin `entitlementAudit` (nunca existe) y con `requiredPlan: PlanCode.nullable()` en `contracts` (C2, C8, D4, sección 7). Se quita `saleEnabled`. La aplicación a las specs 8 y 8.1 de los "Cambios a otros documentos" de la 8.2 queda como prerrequisito de construir R0 (sección 12) |
| H-02 | Bloqueante | Resuelto por P-65: no hay promoción global ni fecha impresa. Prueba por cuenta de N días desde la creación del workspace, extensible desde la consola (R4). El arnés verifica que ningún día concentre más del 10 % de los vencimientos. Ya no depende de la fecha de R5 |
| H-03 | Bloqueante | P0: dominio definitivo, paquete legal mínimo e inscripción de bases son criterio de entrada de R0 en producción; hasta entonces R0 vive en staging. B0 arranca después de P0.1 y P0.2. R4 traduce, no crea |
| H-04 | Alta | Completo queda `ON_SALE` desde R0 con un `checkoutMode` de pre-cobro, así el paywall siempre tiene a dónde llevar y `/planes` muestra Completo con precio. Recomendación: modo nuevo `WAITLIST` ("Avisarme cuando se pueda comprar") con la clave de notificación `plan.purchase_available`. Falta la elección de Gabriel entre `WAITLIST` y `CONTACT_SALES` (pregunta 1); el plan funciona con cualquiera de las dos |
| H-05 | Alta | R3 trae el resolver de cuatro capas de la 8.1 (sin editor). R12.18 en R3 solo para dueño y Admin; los criterios de `EDIT`, `COMMENT` y `VIEW` se marcan para R6 en la trazabilidad. F12-83 se corrige a "plan `ON_SALE` de menor orden". `assessments.custom_retention` queda en ningún plan y se da por beneficio a los pilotos (P-70) |
| H-06 | Alta | Resuelto por P-68: R0 sin pantallas de consola; operación por CLI auditada sobre los mismos comandos `preview` → `confirm` (C13, O0). `apps/admin` + `api-admin` + 2FA llegan en O1 (durante R2) y la consola queda completa en O3, criterio de entrada de R4. Ninguna ruta de admin en `apps/web` |
| H-07 | Alta | C7 y D15: regla de SQL sin `now()` ni `default now()` con lint, `DueWorkRunner` que consulta al `Clock`, suite de contrato de `JobScheduler` con `OffsetClock` +30 días, spike S8 en la primera semana. Cambios a specs: trigger `PRICE_IMMUTABLE`, jobs de Notificaciones y todas las columnas con `default now()` (sección 12) |
| H-08 | Alta | Se sigue la spec de Notificaciones: NOT.A y NOT.D en R0, NOT.B, NOT.C y NOT.E en R2 con la Fase 7. R3 ya tiene preferencias, push en contexto y baja de un clic para alumnos. R4 solo suma `PLAN` |
| H-09 | Alta | Resuelto por P-67: workspace perezoso (D26), audiencias de prueba y avisos de plan solo para organizaciones, métricas de R4 en workspaces y no en cuentas. Cambian F1-01, F1-06 y la Fase 12 (sección 12) |
| H-10 | Alta | Resuelto por P-69: R5 incluye F8.4 con licencias, F8.10 (prorrateo) y Net-30 con registro manual de transferencias para instituciones; licencias en el modelo desde B1 (D33); criterio de salida con al menos una institución con ≥ 5 licencias. Cómo se habilita Net-30 solo para instituciones queda en la pregunta 3 |
| H-11 | Alta | Spike S6 durante R1 con la institución piloto, resultado antes de empezar R3 (criterio de entrada); plan B "email + código de un solo uso" en R3; guía para el administrador de la institución. P-71 baja el riesgo (alumnos mayores de edad, tenants universitarios), pero no lo elimina: la resolución final depende de cada institución |
| H-12 | Alta | B2 corre la conciliación (F8.15) todos los días contra el sandbox; un mes de facturación en sombra a pilotos con 0 diferencias es criterio de entrada de R5 (sección 5) |
| H-13 | Media | C11 se redefine: `adminAuditLog` para staff, CLI y jobs (CD-16, con la columna nueva `surface`) e historial de dominio dentro de cada agregado para acciones de clientes (ajuste de nota de la Fase 12). El ajuste de nota sale de la auditoría de staff |
| H-14 | Media | Resuelto por P-70: grilla `v1` solo con lo construido; `feature.upcoming` no puede tener valor en un plan a la venta (D30); cada release publica una versión que solo suma; `billing.bank_transfer` y `assessments.custom_retention` quedan en ningún plan hasta existir (y la forma de vender Net-30 sale de la pregunta 3) |
| H-15 | Media | Beneficio "equivalente al plan X" resuelto en el momento (D29): `organizationGrant` con `planCode` en vez de una copia de la columna; "Regalar plan por N días" usa ese mismo mecanismo. Los pilotos reciben solas las features nuevas de cada versión |
| H-16 | Media | Desaparece con P-65 (no hay promoción global). Lo que queda: la audiencia de la prueba se mide desde la creación de la organización (D38), cambio a G-23 |
| H-17 | Media | Límite de alumnos fijado al programar (`SCHEDULED`), criterio nuevo en F12.9 (D35) y probado en el criterio de salida de R3 |
| H-18 | Media | Módulo `entitlements` propio desde R0 con API pública; `billing` depende de él y le publica eventos de suscripción; `dependency-cruiser` lo verifica (D27) |
| H-19 | Media | Sección 7 "Migraciones por release"; las specs citan tablas y no números; expandir / contraer obligatorio (C16, D37) |
| H-20 | Media | Service worker con `scope: "/"` desde R0 (D23); spike S7 de push en iOS en R1, antes de NOT.E |
| H-21 | Media | Expandir / contraer con lint desde R0; drenaje con dos contenedores desde R1; criterio de salida de R1 "despliegue durante una sesión de 300 sin votos perdidos"; ventana fuera del horario escolar |
| H-22 | Media | P0.4 suma categoría y tope del monotributo, régimen de cobro de exportación y conservación de comprobantes; alerta de facturación acumulada contra el tope en la consola (O4); si el tope se alcanza en el primer año, F8.18 se adelanta a R6. Resolución final: depende del contador |
| H-23 | Media | P0.5 con salida concreta: criterios nuevos de la Fase 8 (botón de arrepentimiento, botón de baja, reembolso) **antes de B2**, como criterio de entrada de R5. Resolución final: depende del abogado |
| H-24 | Media | Centro de ayuda mínimo, página de estado y buzón con tiempos publicados en R4; buzón y guía para el administrador escolar en R3; spec corta en la 10.1 (sección 12) |
| H-25 | Media | C12 y D25: catálogo cerrado de eventos de producto, sin datos personales, retención alineada a P-13; spec corta nueva "Transversal - Eventos de producto" antes de R0 (sección 12) |
| H-26 | Baja | Criterio de salida de R0 = F1 + NOT.A + NOT.D + I18N.A–D + DS de la Fase 1 + F82.0. Total de trazabilidad: 933 + 90 (F82) + 60 (NOT) = 1.083, más los criterios nuevos de esta iteración (sección 12) |
| H-27 | Baja | Criterio de R1: "≥ 80 % de los docentes que dieron al menos 2 clases" |
| H-28 | Baja | Corrección de la fila de endpoints de la Fase 1 para incluir Microsoft (sección 12) |

Quedan abiertos solo por dependencias externas o por decisión de Gabriel: **H-04** (elegir el modo de pre-cobro, pregunta 1), **H-10** en su detalle (cómo se habilita Net-30, pregunta 3), **H-11** (depende de cada institución), **H-22** (contador) y **H-23** (abogado). Ninguno bloquea empezar R0.

---

## 12. Cambios a specs que exige esta iteración

**No se aplicaron.** Quedan para cuando Gabriel apruebe esta iteración. El primer bloque es prerrequisito para construir R0.

### Antes de R0 (bloquean la forma de los cimientos)

- **Aplicar los "Cambios a otros documentos" ya escritos** en [[Spec - Consola de administración]] y [[Spec - Notificaciones]] a las specs 1, 7, 8, 8.1, 9, 10, 12, i18n, [[Arquitectura - Monolito modular hexagonal]], [[Plan de implementación - Tribu MVP]] e [[Indice]]. Hoy dicen "No se editaron" (H-01).

### [[Spec - Sesión en vivo y unión por código]] (Fase 1)
- F1.1, F1-01 y F1-06: **la cuenta nace sin workspace**; el workspace personal se crea al hacer la primera presentación o al aceptar una invitación a un workspace (P-67). Criterio nuevo: una cuenta sin workspace que entra a `/app` ve "Mis evaluaciones" (si tiene intentos) y "Crear mi primera presentación".
- Endpoints: la fila "Handler de Better Auth" suma Microsoft (H-28).
- Schema: `presentation.participantLocale` en la tabla inicial (hoy en la migración de la Fase 3); ninguna columna con `default now()` (C7).
- PWA: manifest y service worker con `scope: "/"` (D23).
- F1-83: los links apuntan a las páginas legales de P0.2 en el dominio definitivo.
- *Depende de*: suma `staffUser` y la CLI de operación (O0) como parte de los cimientos, y el registro `PersonalDataContributor`.

### [[Spec - Modo presentación]] (Fase 3)
- `JobScheduler` se introduce en R0 (catálogo de puertos) y su suite de contrato suma "con `OffsetClock` +30 días, lo vencido corre" (H-07). Los cierres por tiempo se registran en `dueWork`.

### [[Spec - Resultados, historial y exportación]] (Fase 7)
- *Introduce*: borrado y exportación de cuenta usan el pipeline de exportación (`ExportKind = ACCOUNT_DATA`), o bien pasan a la spec transversal nueva de datos personales (ver abajo).
- Job `anonymize-participants`: corre por `DueWorkRunner` con el `Clock`.

### [[Spec - Grilla de planes, promociones y beneficios]] (Fase 8.1)
- Módulo **`entitlements`** propio, no submódulo de `billing` (H-18); `billing` depende de él.
- `organizationGrant`: nuevo tipo de beneficio **"equivalente al plan X"** (`planCode` no nulo y `featureKey` nulo, con un check de que haya exactamente uno de los dos), resuelto en el momento por el resolver (H-15).
- `PromotionAudience`: `accountMaxAgeDays` se mide desde la **creación de la organización** (o se agrega `organizationMaxAgeDays` y G-23 pasa a usarlo) (D38).
- Regla nueva: una versión de la grilla no puede publicarse si una feature con `upcoming = true` tiene valor distinto de "ninguno" en un plan `ON_SALE` o `HIDDEN` (P-70). Criterio nuevo en "Consistencia del código con el catálogo".
- La "Prueba de Completo por N días" como ejemplo explícito de G-23 y en Verificación.
- Schema: `createdAt`, `startsAt` y fechas sin `default now()`.

### [[Spec - Planes, límites y cobro]] (Fase 8)
- F8-55 y "Transferencia bancaria Net-30": se habilita por la feature `billing.bank_transfer` y según la respuesta a la pregunta 3 (beneficio por organización recomendado), no por el código del plan. Net-30 y licencias entran en R5 (P-69).
- F8.6 (reembolso): queda **pendiente de P0.5**; los criterios nuevos (botón de arrepentimiento, botón de baja) se agregan antes de B2.
- Cupón de **precio fundador** (P-66): ejemplo concreto en F8.9 con un cupón `FOREVER` aplicado a organizaciones piloto.
- Observabilidad y consola: alerta de facturación anual acumulada contra el tope del monotributo (H-22).
- F8.15: criterio nuevo de conciliación diaria contra sandbox y de facturación en sombra (H-12).
- Calendario y jobs (`subscription.renew`, dunning): por `DueWorkRunner` con el `Clock`.
- Registro de decisiones (P-54): D-025 "Net-30 solo con `billing.bank_transfer`", D-026 "Precio fundador", D-027 "Lista de espera: aviso al habilitar la compra".

### [[Spec - Consola de administración]] (Fase 8.2)
- Sección nueva **F82.0 — Operación por CLI**: comandos `bootstrap-owner`, beneficios, publicar versión que solo agrega, cola de muertos, `OffsetClock` (solo staging), consulta de auditoría; cada uno con autenticación de staff y TOTP, vista previa, motivo, `Idempotency-Key` y fila en `adminAuditLog` con `surface = CLI`. Criterios nuevos (estimado: 8 a 10).
- `adminAuditLog += surface varchar(4)` (`CLI`, `WEB`, `JOB`).
- Trigger `PRICE_IMMUTABLE`: no usa `now()`; la regla pasa al use case de precios con el `Clock` (o el trigger recibe la fecha por un parámetro de sesión que fija la app) (H-07).
- **Decisión CD nueva**: `checkoutMode` de pre-cobro `WAITLIST` ("Avisarme cuando se pueda comprar") si Gabriel lo elige (pregunta 1); R82.15 y R82.20 lo contemplan; seed de `COMPLETE` con ese modo hasta R5.
- Seed `0008b`: la columna de `COMPLETE` solo con features construidas (P-70); `billing.bank_transfer` y las de Empresas en ningún plan hasta existir.
- "Regalar plan por N días": crea un beneficio "equivalente al plan" (H-15), no una copia de la columna; sirve también para "Extender prueba".
- *Depende de* y "Puede empezar": entrega por pasos O0–O4 en lugar de "apenas está la 8.1".
- Métricas: suma conversión de prueba a pago y la lista de espera.

### [[Spec - Notificaciones]]
- Clave nueva † `plan.purchase_available` (lista de espera: "Ya puedes comprar Completo"), categoría `PLAN`, obligatoria por ser respuesta a un pedido explícito.
- Destinatarios "Todos los `PLATFORM_ADMIN`" pasan a "staff con el permiso X" (`education.review`, `billing.fiscal`, etc., CD-4), coherente con la consola.
- Jobs `notification.retention`, resumen diario y entregas agrupadas: por `DueWorkRunner` con el `Clock` (H-07).
- `plan.entitlement_expiring` aplica a la prueba por cuenta; destinatarios: Admins de la organización (los alumnos no tienen organización, P-67).

### [[Spec - Evaluaciones]] (Fase 12)
- *Depende de*: Fase 9 **mínima** (rol Admin del workspace y `PresentationAccessPolicy`) y el resolver de cuatro capas de la 8.1, no esas fases enteras.
- R12.18: los criterios de roles `EDIT`, `COMMENT` y `VIEW` se marcan para R6 en la trazabilidad.
- F12-83: `requiredPlan` = plan `ON_SALE` de menor orden que incluye la feature (R82.20).
- F12.9: criterio nuevo "el límite de alumnos se fija al pasar a `SCHEDULED`" (H-17).
- Alumno sin workspace (P-67): su "Mis evaluaciones" vive en la cuenta, no en una organización.
- P-71: la institución declara el nivel (terciario o universitario) y el registro de alumno pide declarar ser mayor de edad mientras no haya acuerdo para secundaria.
- Regla de supresión frente a retención: anonimizar alumno, conservar nota (P-58).
- Ingreso alternativo con email + código de un solo uso (plan B de S6).

### [[Spec - Biblioteca, plantillas, temas y onboarding]] (Fase 10)
- Chip de prueba ("Prueba de Completo: te quedan N días") en `AppShell`; el paso "Elegí un plan" usa los planes `ON_SALE` y el modo de pre-cobro.
- Menú "Ayuda" enlaza al centro de ayuda de R4.

### [[Spec - Sitio de marketing]] (Fase 10.1)
- Centro de ayuda mínimo (artículos estáticos, buscables, `es-419` y `en`), página de estado y canal de denuncia de contenido (H-24).
- `/planes` con el botón de lista de espera mientras no hay checkout.
- Páginas legales: existen desde R0; la 10.1 las traduce y las integra al sitio.

### [[Spec - Colaboración y comentarios]] (Fase 9)
- F9.7 (Admin del workspace) se construye en R3, separado del resto de la fase; aceptar una invitación a un workspace crea la membresía sin crear workspace personal (P-67).

### [[Spec - Multilenguaje (i18n)]]
- Páginas legales en `es-419` y `en` desde R0 (P0.2) y `pt-BR` en R4.

### [[Sistema de diseño y biblioteca de componentes]]
- Objetivo declarado WCAG 2.2 AA y axe en E2E desde la primera pantalla; criterio DS nuevo.

### [[Arquitectura - Monolito modular hexagonal]]
- Módulos: `entitlements` (separado de `billing`), `backoffice`, `notification`.
- Catálogo de puertos: `Mailer`, `MailDeliveryFeedback` y `OutboxDispatcher` en Fase 1; `JobScheduler` en Fase 1 (R0); `StaffIdentityProvider`; `WebPushSender` en Fase 7; `PaymentGateway` sin Stripe (P-30).
- Regla de tiempo: sin `now()` en SQL de negocio; `DueWorkRunner`.
- `TRIBU_API_SURFACE` y topología con `api-admin`.
- Registro `PersonalDataContributor`.

### [[Plan de implementación - Tribu MVP]]
- "Fase 0" pasa a ser los cimientos C1–C16; fases agrupadas en releases y carriles (este plan).
- Trazabilidad: filas F82 (90 + F82.0) y NOT (60); total desde 933 a 1.083 más los criterios nuevos de esta iteración (estimado: 25 a 35 entre F82.0, F12.9, 8.1, DS y datos personales).
- Tabla de migraciones por release (sección 7) en reemplazo de "cada fase trae su migración".
- Tabla de pagos: Paddle en lugar de Stripe.

### Specs nuevas a escribir (cortas)
- **Transversal - Datos personales**: borrado y exportación de cuenta, `PersonalDataContributor`, supresión frente a retención, plazos, transferencia internacional, incidentes. Antes de R2.
- **Transversal - Eventos de producto**: catálogo cerrado, esquema, retención, tablero de pilotos y embudo. Antes de R0 (H-25).
- **Transversal - Operación**: backups y restauración, despliegue con drenaje, entornos y seeds, capacidad y costos. Antes de R0.

---

## 13. Riesgos y supuestos

### Riesgos principales

| Riesgo | Impacto | Mitigación en este plan |
|---|---|---|
| Tiempo real no escala en aulas reales | Sin producto | S1 en R0; carga creciente como criterio en R0, R1, R2 y R3b; red institucional real en R1 |
| P0 se demora (dominio, legales) | R0 no sale a producción ni arranca B0 | R0 se construye igual en staging; los trámites con terceros son lo primero que se hace |
| Paddle no acepta vendedor argentino | Sin USD | R5 sale en ARS; R5b espera (pregunta 4) |
| ARCA y Mercado Pago demoran | R5 se corre | B0 desde P0; sombra en homologación; `PREAPPROVAL` |
| Cuentas institucionales bloqueadas | El alumno no entra al examen | S6 en R1 con criterio de entrada a R3; plan B email + código |
| Prueba por cuenta convierte poco antes de que haya checkout | Usuarios en Gratis que no vuelven | Lista de espera con aviso al habilitar la compra; Gratis real y útil (P-4) |
| Monotributo supera el tope | Cambio fiscal en el peor momento | P0.4 y alerta en la consola; F8.18 adelantable a R6 |
| R2 y R4 anchos | Releases tarde | Cortes previstos (borrado de cuenta puede ir a R3; R4a / R4b) |

### Supuestos
- Las entrevistas de P-40 terminan antes de empezar R3.
- Los umbrales numéricos son propuestas (1.000 uniones, 300 votantes, 500 en quiz, 500 workspaces, 20 suscripciones, 1 institución con ≥ 5 licencias).
- Un único VPS hasta que la medición diga lo contrario.
- "Consola web completa antes del lanzamiento" (P-68) se lee como "todos los bloques con algo que operar"; los de cobro salen con R5.
- Los participantes anónimos de sesiones en vivo pueden ser de cualquier edad (no tienen cuenta); P-71 restringe **cuentas** de alumno.
- Se adoptan las recomendaciones de la iteración 1 que no cambió ninguna decisión: R3 y R3b en paralelo con "gana R3"; métricas propias; Fase 9 mínima en R3; pt-BR beta en R4 sin campañas para Brasil hasta R5b. Si Gabriel no está de acuerdo con alguna, se revisa en la iteración 3.
- No se estiman duraciones en semanas salvo en los spikes; el tamaño relativo se ve en la cantidad de criterios por release.

---

## 14. Preguntas para Gabriel

Solo las que siguen abiertas después de P-65 a P-71.

1. **Antes del cobro, ¿qué ofrece el botón de Completo en `/planes` y en los paywalls?** (H-04)
   - a) "Avisarme cuando se pueda comprar" (modo nuevo `WAITLIST`), con precio visible y aviso automático al salir R5. **(Recomendado: el paywall siempre lleva a algo, mide intención de compra antes de R5 y el día del cobro hay una lista a quien avisar.)**
   - b) "Hablar con ventas" (`CONTACT_SALES`, ya existe en el modelo): sirve para instituciones, pero a un docente individual le agrega fricción.
   - c) Las dos: lista de espera para individuos y "Hablar con ventas" en la línea institucional.

2. **¿Cuántos días dura la prueba por cuenta de Completo?** (P-65)
   - a) 30 días desde que se crea el workspace. **(Recomendado: alcanza para 4 clases semanales y una evaluación, que es el ciclo natural de un docente.)**
   - b) 14 días (estándar SaaS, empuja antes la decisión).
   - c) Otra duración.

3. **¿Cómo se habilita la transferencia Net-30 solo para instituciones?** (P-69, P-70)
   - a) Beneficio permanente `billing.bank_transfer` por organización, que carga Finanzas en la consola al cerrar un contrato; la grilla pública no lo muestra en ningún plan. **(Recomendado: no se promete Net-30 a un docente individual, no hace falta un plan aparte y queda auditado.)**
   - b) Plan oculto "Completo institucional" (`HIDDEN`, `CONTACT_SALES`, con link de acceso) que incluye licencias y Net-30.
   - c) Net-30 incluido en Completo para cualquiera que lo pida.

4. **USD con Paddle: ¿R5 sale solo en pesos y USD en R5b?** (S4)
   - a) Sí: R5 en ARS (Mercado Pago + Net-30), R5b en USD cuando S4 confirme; si Paddle no confirma antes del fin de R1, se evalúa otro vendedor legal en paralelo. **(Recomendado: no atar el primer ingreso a un tercero; el mercado prioritario es Argentina.)**
   - b) Esperar a tener USD para salir con R5.

5. **Precio fundador de los pilotos: ¿qué descuento y por cuánto tiempo?** (P-66)
   - a) 50 % para siempre mientras la suscripción siga activa, con 60 días de aviso antes de que termine el beneficio gratuito de piloto. **(Recomendado: premia a quien validó el producto y es simple de explicar; un cupón `FOREVER` ya lo soporta.)**
   - b) 50 % durante 12 meses y después precio normal.
   - c) 30 % para siempre.

6. **MCP (R7): ¿al final o en paralelo a R5–R6?**
   - a) Al final, después de R6. **(Recomendado si el foco sigue siendo instituciones.)**
   - b) En paralelo a R5–R6, como gancho de marketing (25 criterios).
