---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Consola de administración (Fase 8.2)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Grilla: [[Spec - Grilla de planes, promociones y beneficios]] · Cobro: [[Spec - Planes, límites y cobro]] · Índice: [[Indice]]

## Qué resuelve

Gabriel necesita **una pantalla de administración en una URL distinta** (`admin.tribu.app`, P-61) para operar el negocio sin tocar código ni la base:

- **Planes como datos** (P-62): crear planes, renombrarlos, ordenarlos, ponerles precio y **prenderlos o apagarlos para la venta** sin que quien ya los tiene los pierda. Lanzar con **Gratis + Completo** y, cuando haya datos del mercado, dividir Completo en Básico y Pro (o fusionar) sin romper a nadie.
- **Grilla de tildes**: decidir, tildando, qué funcionalidad tiene cada plan, incluida la opción "en ningún plan". Es la grilla versionada de la Fase 8.1, que esta fase **muda** a la consola y extiende con planes dinámicos.
- **Gestionar las suscripciones de los clientes**: buscar, ver todo (suscripción, facturas, pagos, funciones efectivas con su origen) y actuar (cambiar de plan, regalar días, aplicar beneficios, cancelar, reembolsar, reintentar cobros, registrar transferencias), siempre con confirmación en dos pasos, motivo y auditoría.
- **Métricas mínimas** (MRR por moneda, altas, bajas, PAST_DUE) y una **auditoría consultable** de todo lo que hace el equipo interno.
- **Operación por CLI auditada** desde los cimientos (P-68, F82.0), antes de que exista la consola web; la web completa llega antes del lanzamiento abierto (P-93).

Todo es **retrocompatible**: una suscripción nunca pierde lo contratado antes de renovar (GD-2) y lo que se agrega aplica al instante (GD-1).

## Depende de

- [[Spec - Grilla de planes, promociones y beneficios]] (Fase 8.1): catálogo de features, `planGridVersion` inmutable, borrador → diff → publicar con nota, `EntitlementResolver` con sus capas, promociones, beneficios y restricciones por organización, simulador. **Se reutiliza tal cual**; esta spec solo la mueve de `/admin/*` a la consola y le agrega planes dinámicos.
- [[Spec - Planes, límites y cobro]] (Fase 8): `subscription` y su máquina de estados, precios versionados (`price`, `priceVersion`, P-72 a P-75), `BillingEngine`/`PaymentGateway`, facturas, notas de crédito, reembolsos, cupones, transferencias Net-30, conciliación y comprobantes fiscales. La consola **consume sus use cases**; no reimplementa nada de cobro. Los cambios que necesita en esa fase están en [[#Cambios a otros documentos]].
- Fase 1: `Clock`, `RateLimiter`, `KeyValueStore`, `Telemetry`, `IdentityProvider` (como modelo para el nuevo `StaffIdentityProvider`). Fase 3: `JobScheduler`. Fase 7: `OutboxDispatcher`. Fase 9: `Mailer`. P-63: notificaciones en la app, por email y por push.

**Entrega por pasos** (carril de operación de [[Plan maestro - Iteración 4]], con los cambios de las iteraciones [[Plan maestro - Iteración 5|5]] y [[Plan maestro - Iteración 6|6]]; O1 y O2 ya no existen como pasos):
- **O0 — CLI auditada** (F82.0): desde los cimientos y crece con cada bloque (beneficios, auditoría, cola de muertos, IPC, pilotos, precios, preventa, tope fiscal, olas, sombra y apertura).
- **O3a — Consola web para el lanzamiento** (bloque K5, S56–S67, ~65 puntos; criterio de entrada del lanzamiento abierto): **primero F82.1** (acceso, 2FA y estructura de `apps/admin`, S56–S59, que es la entrada de R4o); después clientes en lectura, beneficios (incluida la extensión de pruebas), auditoría (F82.6), precios (F82.7), pilotos (con la columna de preventa), **preventa** (ventas en lectura; tope fiscal con carga, historial y disponible; olas con su fecha límite; días de cobertura regalados; sección (i)) y lista de espera por moneda.
- **O3b — Consola web completa**: planes (F82.2), grilla (F82.3), simulador, promociones y restricciones, métricas de uso y "Regalar plan por N días". La construye **la célula en R4o** (S64–S67), sobre F82.1 ya al 100 % en staging. O3a y O3b son las dos criterio de entrada del lanzamiento abierto: si alguna no llega, **D-LA se corre lo necesario** y ninguna pantalla pasa a después de D-LA (P-93).
- **O4 — Suscripciones y facturación** (F82.4 y F82.5 completas): en staging antes y en producción antes de D-AC; Net-30 solo con permiso de Finanzas (D49) y MRR sin cuentas internas (D52).

## Decisiones

| # | Decisión | Motivo |
|---|---|---|
| CD-1 | **`apps/admin` es una app Next.js aparte** dentro del monorepo, publicada en `admin.tribu.app`. Comparte `packages/ui`, `packages/contracts` y `packages/i18n`. No es un route group de `apps/web` | (1) El bundle público nunca incluye código ni rutas del back office (no se filtra la superficie de ataque por el JS servido). (2) Origen distinto: la cookie de sesión del cliente y la del staff no pueden cruzarse ni por error de configuración, y la CSP del admin puede ser más estricta (sin scripts de terceros, sin analytics). (3) Deploy y reinicio independientes: un problema en el admin no tira el sitio. Costo: una app más en Turborepo, que comparte todo lo demás; es bajo |
| CD-2 | **La API del admin corre como un proceso aparte (`api-admin`) con la misma imagen** de `apps/api` y `TRIBU_API_SURFACE=admin`. El proceso público (`TRIBU_API_SURFACE=public`) **no registra** los controllers de `/api/admin/*`; el del admin no registra los de la app. Misma base y mismos módulos de dominio | Defensa en profundidad: aunque el reverse proxy esté mal configurado, en el host público `/api/admin/*` no existe (404 natural, sin guard que pueda fallar). Sigue siendo un monolito: mismo código, misma base, un solo deploy |
| CD-3 | **Identidad del staff separada de la de los clientes**: tabla `staffUser` propia, segunda instancia de Better Auth con su propio prefijo de tablas y cookie, y puerto `StaffIdentityProvider`. Reemplaza `account.platformRole = PLATFORM_ADMIN` de la Fase 8 | Una cuenta de cliente comprometida nunca da acceso al back office. El staff puede tener cuenta de cliente con el mismo email sin mezclar permisos. *A verificar en un spike de medio día*: que Better Auth admita dos instancias con `modelName` distintos y el plugin `twoFactor` (TOTP + códigos de recuperación). Alternativa si no: `otplib` + `argon2` propios detrás del mismo puerto |
| CD-4 | **Roles internos fijos en código y permisos finos**: `PLATFORM_OWNER`, `PRODUCT`, `FINANCE`, `SUPPORT`. Un miembro del staff puede tener varios roles. El mapa rol → permisos vive en `packages/contracts` y cambia por PR | Son pocos roles y sensibles: que un cambio de permisos pase por revisión de código es más seguro que una tabla editable desde la misma consola. Los endpoints declaran el **permiso**, no el rol, para poder reacomodar roles sin tocar controllers |
| CD-5 | **2FA TOTP obligatorio**, sin excepción, desde el primer ingreso (coherente con P-171: la 2FA de los usuarios clientes es opcional y vive en la Fase 10, con exigencia por workspace en la Fase 9); **step-up** (reingresar el código) para acciones sensibles si pasaron más de 5 minutos desde la última verificación | P-61. El step-up protege contra una sesión olvidada abierta en otra pestaña |
| CD-6 | **Sesión corta**: 30 minutos de inactividad y 8 horas como máximo absoluto | Back office con acceso a datos fiscales y a mover plata |
| CD-7 | **Toda acción sobre un cliente o sobre el catálogo es un comando con vista previa**: `preview` (devuelve la tabla Hoy / Nuevo / Diferencia y un `previewToken`) → `confirm` (ejecuta exactamente lo previsto). Motivo obligatorio. Los endpoints mutantes de admin de la Fase 8 pasan a ser comandos y dejan de existir como rutas directas | Una sola forma de mutar: ninguna acción puede saltear la confirmación, el motivo o la auditoría. Además resuelve la concurrencia: el token congela la versión del objeto (CD-15) |
| CD-8 | **Planes como datos con `code` inmutable** (clave primaria, ya referenciada por la 8 y la 8.1) y nombre visible `LocalizedText` editable. Ningún código de la app compara contra `'FREE'`, `'BASIC'`, `'PRO'` o `'ENTERPRISE'`: el plan gratuito se identifica por `kind = 'FREE'` y el orden por `sortOrder` | P-62. Mantener `code` como PK evita migrar todas las FK de la 8 y la 8.1; renombrar es solo cambiar el nombre visible |
| CD-9 | **Cinco estados de venta**: `DRAFT` (recién creado, no se vende), `ON_SALE`, `HIDDEN` (solo por link de acceso o por código), `OFF_SALE` y `RETIRED`. `DRAFT` se agrega a los cuatro pedidos | Un plan nuevo necesita su columna publicada en la grilla y sus precios antes de venderse; sin `DRAFT`, crear un plan lo pondría a la venta incompleto |
| CD-10 | **Qué pasa con quien ya lo tiene** (propuesta a validar): `HIDDEN` y `OFF_SALE` → **lo conserva para siempre** y sigue renovando en ese plan, con el precio que le corresponde por D-027 de la Fase 8 (versión vigente con 30 días de aviso) y la grilla vigente al renovar (GD-2). `RETIRED` → **lo conserva hasta su primera renovación posterior a la fecha de retiro** y en esa renovación pasa al **plan sucesor** obligatorio. El retiro se programa con **al menos 30 días** de anticipación y se avisa por email y en la app al programarlo; el aviso de renovación de 7 días (D-013) ya muestra el plan y el monto nuevos | Es exactamente el pedido ("los que ya tienen se quedan, pero apagamos nuevas suscripciones") y es coherente con GD-2: lo contratado se respeta hasta renovar. `RETIRED` es la herramienta explícita para limpiar planes viejos con aviso previo, en vez de arrastrar planes "fantasma" para siempre |
| CD-11 | **El plan Gratis es único y obligatorio**: exactamente un plan con `kind = 'FREE'`, siempre `ON_SALE`, sin precios, no se puede apagar, ocultar ni retirar. Se puede renombrar y cambiar su columna en la grilla | Toda organización sin suscripción viva necesita un plan que resolver; P-4 |
| CD-12 | **El orden define qué es subir y qué es bajar** (P-23): un cambio a un plan con mayor `sortOrder` es subida (inmediata y prorrateada); a uno menor, bajada (al renovar). El paywall (`UPGRADE_REQUIRED.requiredPlan`) es el plan `ON_SALE` de menor orden que incluye la feature; si ninguno `ON_SALE` la incluye, `requiredPlan: null` y el modal ofrece "Hablar con ventas" | Con planes dinámicos no hay un orden implícito por código; el admin ya ordena las columnas, así que el mismo orden sirve para las dos cosas |
| CD-13 | **Estructurales en un solo borrador**: crear columnas, retirar con sucesor, dividir y fusionar se preparan en el **borrador de la grilla** (8.1) y se publican **juntos y atómicamente** con la versión. Prender, ocultar o apagar la venta es inmediato (no versiona la grilla) | Una versión publicada siempre es consistente (no hay plan a la venta sin columna). Apagar la venta tiene que ser rápido (por ejemplo, un precio mal cargado) |
| CD-14 | **Precio a medida = plan con `checkoutMode = CONTACT_SALES` + link de acceso + cupón**: no hay precios privados por organización | Cubre "Empresas" sin otro modelo de precios; los cupones `FOREVER` de la Fase 8 ya resuelven el descuento negociado |
| CD-15 | **Concurrencia optimista**: `plan.version`, `subscription.version` y `draftRevision` (8.1). El `previewToken` guarda la versión vista; si cambió al confirmar, 409 `ADMIN_PREVIEW_STALE` con la vista previa nueva | Dos admins sobre el mismo cliente o el mismo plan nunca pisan cambios en silencio |
| CD-16 | **Auditoría única, append-only y encadenada por hash** (`adminAuditLog`), que reemplaza a `entitlementAudit` de la 8.1. La base rechaza `UPDATE` y `DELETE` (trigger y permisos del rol de la app). Se audita también **ver** el detalle de un cliente | "Auditoría de toda acción". La cadena de hash hace detectable una manipulación directa en la base |
| CD-17 | **Límites por rol en acciones de plata y regalos**: `SUPPORT` regala hasta 30 días y beneficios de hasta 30 días; `FINANCE` hasta 90 días; reembolsos por encima de `TRIBU_ADMIN_REFUND_OWNER_THRESHOLD` (por moneda; ejemplo ARS 500.000,00 / USD 500,00) solo `PLATFORM_OWNER` | Que un error o una cuenta comprometida de soporte tenga un daño acotado |
| CD-18 | **MRR por moneda, nunca convertido**: precio recurrente neto de descuento por volumen y de cupones `REPEATING`/`FOREVER` vigentes, sin impuestos, anual ÷ 12, solo `ACTIVE`. `PAST_DUE` se muestra aparte como "MRR en riesgo" | Una definición explicable y que no mezcla monedas (P-10) |
| CD-20 | **`checkoutMode = WAITLIST`** ("Avisarme cuando pueda comprar", P-79): el plan se ve en `/planes` y en los paywalls, pero el botón anota a la organización en la lista de espera (con país y moneda, D47) en vez de abrir el checkout. `PlanPurchasability` también responde `WAITLIST` para una moneda cuyo motor no está habilitado, aunque el plan sea `SELF_SERVE` (D45). El seed deja `COMPLETE` en `WAITLIST`; en D-AC, `checkout:open-ars` (F82.0) lo pasa a `SELF_SERVE` con el comando `PLAN_SET_CHECKOUT_MODE` y habilita la compra en ARS; USD sigue en lista de espera hasta R5b | Juntar interesados antes del cobro sin mostrar un checkout que no existe (H-04, N-02) |
| CD-21 | **CLI auditada como primera superficie** (P-68): los comandos de operación existen antes que la consola web y pasan por el mismo `AdminCommandExecutor` (vista previa, motivo, TOTP, `Idempotency-Key`, auditoría). `adminAuditLog.surface` distingue `CLI`, `WEB` y `JOB` | Operar desde el primer día sin construir la web antes de tiempo, con el mismo control |
| CD-19 | **Textos de la consola solo en `es-419`** al lanzar (catálogo `admin.*` en `packages/i18n`); `en` opcional. Los nombres de planes y features que se editan siguen siendo `LocalizedText` con `es-419` y `en` obligatorios (P-48, I18N-41) | Es una herramienta interna; lo que ven los clientes sí se traduce |

Las decisiones CD-3, CD-9, CD-10, CD-12, CD-14, CD-17 y CD-18 son **propias de esta spec y quedan a validar por Gabriel**.

## Flujos

### (a) Acceso a `admin.tribu.app`

**Topología.**

```mermaid
flowchart LR
  U[Cliente] -->|tribu.app| P[Reverse proxy]
  S[Staff] -->|admin.tribu.app| P
  P -->|tribu.app/*| W[apps/web]
  P -->|tribu.app/api/*| A[api · surface=public]
  P -->|admin.tribu.app/*| AD[apps/admin]
  P -->|admin.tribu.app/api/admin/*| AA[api-admin · surface=admin]
  A --> DB[(Postgres)]
  AA --> DB
```

- `apps/admin` llama a la API por su mismo origen (`admin.tribu.app/api/admin/*`), sin CORS.
- Cookie de sesión `__Host-tribu_admin` (prefijo `__Host-`: `Secure`, `Path=/`, sin `Domain`), `HttpOnly`, `SameSite=Strict`. La cookie de la app (`tribu.app`) nunca llega al admin ni sirve allí.
- CSRF: además de `SameSite=Strict`, toda mutación exige `Origin` igual a `https://admin.tribu.app`.
- Allowlist de IP opcional con `TRIBU_ADMIN_IP_ALLOWLIST` (vacía = desactivada).
- `robots.txt` con `Disallow: /` y `X-Robots-Tag: noindex`.

**Alta del primer dueño.** `pnpm --filter api admin:bootstrap-owner --email …` crea el primer `PLATFORM_OWNER` en estado `INVITED` y muestra el link de invitación por consola. Solo funciona si no existe ningún `PLATFORM_OWNER` activo.

**Invitación.** Un `PLATFORM_OWNER` invita por email con uno o más roles. El link vale 48 h y un solo uso. Al aceptarlo, la persona define contraseña (mismas reglas que P-15) y **enrola el TOTP** (QR + código de verificación) antes de poder usar nada. Recibe 10 códigos de recuperación de un solo uso, que se muestran una sola vez.

**Ingreso.**
1. `/login`: email + contraseña.
2. `/login/2fa`: "Ingresa el código de 6 dígitos de tu app de autenticación" (o "Usar un código de recuperación").
3. Entra a `/` (métricas) o a la última pantalla visitada.

**Bloqueo**: 5 fallos (contraseña o TOTP) en 15 minutos por cuenta o por IP → 429 `TOO_MANY_ATTEMPTS` por 15 minutos, alerta y fila de auditoría.

**Step-up.** Las acciones marcadas como sensibles (tabla de permisos) piden de nuevo el código si la última verificación tiene más de 5 minutos: un diálogo "Confirma con tu código" y la acción sigue sola al validarlo.

**Perder el dispositivo.** Otro `PLATFORM_OWNER` usa "Restablecer 2FA" (sensible, con motivo): se revocan las sesiones y la persona vuelve a enrolar en su próximo ingreso. Si el único dueño pierde todo, se repite el bootstrap por consola del servidor con `--recover` (requiere acceso al servidor; queda auditado como `SYSTEM`).

**Roles y permisos.** S = sensible (pide step-up).

| Permiso | Qué permite | OWNER | PRODUCT | FINANCE | SUPPORT |
|---|---|:---:|:---:|:---:|:---:|
| `customers.read` | Buscar y ver clientes, suscripciones, facturas, pagos y funciones efectivas | ✓ | ✓ | ✓ | ✓ |
| `subscriptions.cancel` | Cancelar al fin del período y reactivar | ✓ | – | ✓ | ✓ |
| `subscriptions.extend` | Extender o regalar días (límite por rol, CD-17) | ✓ ∞ | – | ✓ 90 | ✓ 30 |
| `subscriptions.change_plan` | Cambiar de plan (con o sin prorrateo, o al renovar) | ✓ S | – | ✓ S | – |
| `subscriptions.terminate` | Cancelar de inmediato | ✓ S | – | ✓ S | – |
| `billing.refund` | Reembolsar (total o parcial; con excepción a la política) | ✓ S | – | ✓ S (hasta el umbral) | – |
| `billing.retry_charge` · `billing.register_payment` | Reintentar cobro · registrar transferencia | ✓ | – | ✓ | – |
| `billing.discounts` | Cupones y descuentos (Fase 8) | ✓ | – | ✓ | – |
| `billing.fiscal` | Comprobantes, conciliación, perfil fiscal, anular facturas, notas de crédito (Fase 8); tope fiscal de la preventa y facturación externa del CUIT | ✓ S | – | ✓ S | – |
| `entitlements.grants` | Beneficios a una organización (SUPPORT hasta 30 días). Otorgar `billing.bank_transfer` (Net-30) exige además `billing.fiscal` (D49) | ✓ | – | ✓ | ✓ |
| `entitlements.restrictions` | Restricciones a una organización | ✓ | – | ✓ | – |
| `plans.manage` | Crear plan, renombrar, ordenar, links de acceso | ✓ | ✓ | – | – |
| `prices.propose` | Proponer un cambio de precio (en `SINGLE_STEP` también lo publica, si tiene `prices.approve`), retirar la propia propuesta y cancelar una versión programada | ✓ S | – | ✓ S | – |
| `prices.approve` | Aprobar o rechazar propuestas de precio (en `MAKER_CHECKER`, nunca las propias) | ✓ S | – | ✓ S | – |
| `prices.adjustment_rules` | Crear, editar o pausar reglas de ajuste por índice y cargar valores del IPC a mano | ✓ S | – | ✓ S | – |
| `plans.sale_status` | Prender, ocultar o apagar la venta | ✓ S | ✓ S | – | – |
| `plans.restructure` | Retirar, dividir, fusionar | ✓ S | – | – | – |
| `grid.edit` | Editar el borrador de la grilla y el catálogo de features | ✓ | ✓ | – | – |
| `grid.publish` | Publicar una versión que solo agrega | ✓ S | ✓ S | – | – |
| `grid.publish_removals` | Publicar una versión que quita algo a un plan con suscripciones pagas | ✓ S | – | – | – |
| `promotions.manage` | Promociones (8.1) | ✓ | ✓ | – | – |
| `pilots.manage` | Inscribir pilotos, enviar el aviso fundador y extender el fin del beneficio de piloto | ✓ S | – | ✓ S | – |
| `presale.manage` | Preventa: presupuestar, marcar enviado, registrar pago, factura y reembolso, importar al motor, abrir y cerrar olas | ✓ S | – | ✓ S | – |
| `operations.manage` | Apertura (`launch:open`, `checkout:open-ars`), cuentas internas, cola de muertos, comandos `shadow:*` y `OffsetClock` de staging | ✓ S | – | – | – |
| `education.review` | Verificaciones educativas (Fase 8) | ✓ | – | – | ✓ |
| `metrics.read` | Panel de métricas | ✓ | ✓ | ✓ | – |
| `audit.read` | Consultar la auditoría completa (SUPPORT ve solo la actividad dentro de la ficha de un cliente) | ✓ | ✓ | ✓ | – |
| `audit.export` | Exportar la auditoría a CSV | ✓ S | – | – | – |
| `staff.manage` | Invitar, asignar roles, desactivar, restablecer 2FA | ✓ S | – | – | – |

### (b) Planes como datos

**Lista de planes** (`/plans`): una fila por plan con nombre, `code`, tipo, estado de venta (chip de color), modo de checkout, suscripciones vivas por moneda y MRR. Se reordena arrastrando (es el orden de `/planes`, de las columnas de la grilla y de subir/bajar, CD-12).

**Crear un plan.**
- Datos: `code` (mayúsculas, dígitos y `_`, 2–30, inmutable: `BASIC`, `PRO_2027`), nombre y descripción `LocalizedText`, líneas en las que se ofrece (Business, Educación o ambas), modo de checkout (`SELF_SERVE`, `CONTACT_SALES` o `WAITLIST`, CD-20), "Destacado" y "Copiar columna de" (otro plan o vacío).
- Queda en `DRAFT` y aparece como columna nueva **en el borrador** de la grilla, con los valores copiados.
- Para venderlo hacen falta: una versión publicada que incluya su columna, y precio para cada línea ofrecida en ARS y USD (al menos mensual). Si falta algo, "Prender la venta" da 409 `PLAN_NOT_READY` con la lista exacta de lo que falta.

**Renombrar y describir**: `LocalizedText` con `es-419` y `en` obligatorios (falta `pt-BR` → aviso, I18N-41). Aplica al instante en `/planes` (revalidación ≤ 60 s) y en la app. Las facturas ya emitidas no cambian: la descripción de cada línea es una copia congelada (Fase 8).

**Precios** (`/plans/:code/prices`): matriz línea × moneda × período (mensual, anual); cada celda es un `price` y muestra la versión vigente, la programada o propuesta (si hay, con chip de estado), el descuento por licencia extra y un ícono si tiene regla de ajuste. Un clic abre la pantalla del precio. Ninguna versión se edita (Fase 8, D-025): cambiar un precio es proponer una versión nueva. Para el anual, el formulario sugiere el monto con `annualDiscountPercent`, pero se guarda lo que se escribe (D-008).

**Pantalla de un precio** (`/prices/[priceId]`, modelo de la Fase 8 en [[Spec - Planes, límites y cobro#Precios versionados (P-72 a P-75)]]):
- **Encabezado**: plan, línea, moneda, período, versión vigente grande y, si hay, la próxima ("Programado: $ 12.000,00 desde el 1 abr 2027") o la propuesta pendiente.
- **Historial**: línea de tiempo de versiones, de la más nueva a la más vieja, con monto, descuento por licencia, fecha de inicio, origen ("Manual", "Ajuste por IPC", "Inicial"), chip de estado ("Propuesto", "Programado", "Vigente", "Reemplazado", "Rechazado", "Retirado", "Vencido", "Cancelado") y motivo. Al expandir una versión: la tabla de cambios de estado (fecha, de, a, quién o "Sistema", motivo) y, si es por IPC, los valores del índice usados.
- **Proponer cambio** (`prices.propose`): monto por licencia, descuento por licencia extra, fecha de inicio (hoy o futura) y motivo. Antes de confirmar, el `ChangeConfirmationDialog` muestra la tabla Hoy / Nuevo / Diferencia por licencia y el **impacto** (`GetPriceChangeImpact`): suscripciones alcanzadas, en riesgo (`PAST_DUE`), MRR actual → nuevo y diferencia en la moneda del precio, primera y última fecha en que aplica (con el aviso de 30 días) y cuántas cambian por mes. Con `TRIBU_PRICE_APPROVAL_MODE = SINGLE_STEP` y `prices.approve`, el botón dice "Publicar cambio" y queda programado o vigente; si no, "Enviar a aprobación".
- **Aprobar / Rechazar** (`prices.approve`): sobre la propuesta pendiente, con el mismo impacto recalculado al momento. Rechazar pide motivo. En `MAKER_CHECKER`, quien la propuso ve los botones deshabilitados con el tooltip "Otra persona tiene que aprobar este cambio".
- **Retirar propuesta** (quien la propuso) y **Cancelar programado** (`prices.propose`, solo si todavía no rige, con motivo): la vista previa dice cuántos clientes ya recibieron el aviso y van a recibir "Cancelamos el cambio de precio".
- **Regla de ajuste** (`prices.adjustment_rules`, solo ARS): índice (IPC nacional), periodicidad trimestral, fija y sin selector (evalúa en enero, abril, julio y octubre con el último IPC publicado; P-76, D75: solo `QUARTERLY` en el MVP), paso de redondeo ($ 100, $ 500, $ 1.000 o a medida), ancla (monto y período), última evaluación, última propuesta y próxima evaluación esperada, y su **modo** (`OFF`, `DRY_RUN` u `ON`), que se cambia con un comando. En `DRY_RUN` la sección lista las evaluaciones registradas (período, valor del índice y monto que propondría) sin crear versiones. En USD la sección no aparece y la API responde 409 `PRICE_ADJUSTMENT_NOT_SUPPORTED`.

**Propuestas pendientes** (`/prices/pending`): bandeja con todas las propuestas abiertas, badge con la cantidad en la barra lateral para quien tiene `prices.approve`, columnas plan, precio, hoy → propuesto, variación %, origen, quién propuso, fecha de inicio y "Vence en N días" (vence al llegar su fecha de inicio sin decisión).

**Valores del IPC** (`/prices/index-values`): tabla de períodos con valor, fecha de publicación y fuente (INDEC o manual); "Cargar valor" para cuando el adapter falla (`prices.adjustment_rules`).

**Estado de venta.**

```mermaid
stateDiagram-v2
  [*] --> DRAFT
  DRAFT --> ON_SALE: listo (columna publicada + precios)
  DRAFT --> HIDDEN: listo
  ON_SALE --> HIDDEN
  ON_SALE --> OFF_SALE
  HIDDEN --> ON_SALE
  HIDDEN --> OFF_SALE
  OFF_SALE --> ON_SALE
  OFF_SALE --> HIDDEN
  ON_SALE --> RETIRED: con sucesor y fecha ≥ hoy + 30 días
  HIDDEN --> RETIRED
  OFF_SALE --> RETIRED
  DRAFT --> [*]: borrar (sin suscripciones nunca)
```

| Estado | En `/planes` | Compra nueva | Quien ya lo tiene |
|---|---|---|---|
| `DRAFT` | No | No (409 `PLAN_NOT_AVAILABLE`) | Nadie puede tenerlo |
| `ON_SALE` | Sí (con `CONTACT_SALES`: tarjeta "Hablar con ventas", sin checkout directo) | Sí | Renueva normal |
| `HIDDEN` | No | Solo con **link de acceso** (`/planes/acceso/{token}`) o con un **cupón** cuyo `eligiblePlanCodes` lo incluya | Lo conserva para siempre (CD-10) |
| `OFF_SALE` | No | No | Lo conserva para siempre: renueva, compra licencias, pasa de mensual a anual si hay precio. Si su suscripción termina (EXPIRED, REFUNDED), no puede volver a comprarlo |
| `RETIRED` | No | No | Lo conserva hasta la primera renovación con inicio ≥ `retirementEffectiveAt`; ahí migra al sucesor |

- **Links de acceso** (para `HIDDEN` y `CONTACT_SALES`): etiqueta interna, línea, vencimiento y máximo de usos opcionales; se pueden revocar. El token se guarda hasheado.
- **Apagar o prender** es un comando con vista previa: "Hoy: A la venta · Nuevo: Fuera de venta · Diferencia: deja de aparecer en /planes; 134 suscripciones lo conservan". Invalida el cache de `/planes`.
- **Retirar** pide el sucesor (cualquier plan no `DRAFT` ni `RETIRED`, incluido Gratis: en ese caso las suscripciones **no renuevan** y vuelven a Gratis al fin del período, con el mismo aviso) y la fecha efectiva (≥ hoy + 30 días). La vista previa muestra, por moneda y período: suscripciones afectadas, primera y última fecha de migración, precio hoy → precio nuevo y funciones que se pierden o se ganan (diff de columnas). Falla con 409 `SUCCESSOR_PRICE_MISSING` si el sucesor no tiene precio para alguna combinación (línea, moneda, período) en uso.

**Dividir y fusionar** (`/plans/restructure`, asistente de 4 pasos sobre el borrador de la grilla):
1. **Tipo**: "Dividir un plan" o "Fusionar planes".
2. **Planes**: dividir crea los planes nuevos en `DRAFT` copiando la columna del original; fusionar elige el destino (existente o nuevo).
3. **Grilla y precios**: se ajustan las columnas en el borrador y se cargan los precios de los planes nuevos.
4. **Qué pasa con las suscripciones del plan de origen**: "Lo conservan para siempre" (el origen pasa a `OFF_SALE`) o "Pasan a {plan} al renovar desde {fecha}" (el origen pasa a `RETIRED` con sucesor). Vista previa de impacto y "Publicar".
- Al publicar, en **una sola transacción**: se publica la versión de la grilla, los planes nuevos quedan `ON_SALE` (o `HIDDEN`, según se eligió) y los de origen cambian de estado. Si algo falla, no cambia nada.
- **Ejemplo — de 2 a 3 planes.** Hoy: Gratis + Completo (v1). Se divide Completo en Básico y Pro: Básico copia la columna de Gratis y suma `results.export.xlsx`, `results.export.pdf`, `results.export.image` e historial ∞; Pro copia la de Completo. Opción elegida: "Pasan a Pro al renovar desde el 1-mar". Resultado al publicar la v2: `/planes` muestra Gratis, Básico y Pro; Completo pasa a `RETIRED` (sucesor Pro); una suscripción anual de Completo comprada el 10-ene sigue en Completo fijada a la v1 hasta el 10-ene del año siguiente, y ahí renueva como Pro, al precio de Pro y con la grilla vigente.
- **Variante sin migración**: si Completo pasa a `OFF_SALE`, sus suscriptores siguen en Completo indefinidamente y renuevan con la columna de Completo de la versión vigente.

### (c) Grilla de tildes

Es el `PlanGridEditor` de la 8.1 (G1, G2) movido a `/grid` en la consola, con estos cambios:

- **Columnas**: todos los planes que no están `RETIRED`, en orden, con el chip de estado de venta (`DRAFT`, `HIDDEN`, `OFF_SALE`). "Mostrar retirados" agrega los `RETIRED` que todavía tienen suscripciones (solo lectura salvo para `PLATFORM_OWNER`).
- **Celdas**: checkbox para `BOOLEAN`; número con botón "∞" para `LIMIT` y `QUOTA` (con período); selector para `TIER`. Mayús + clic en un checkbox **tilda ese plan y todos los de mayor orden** (o destilda ese y todos los de menor orden), que es el caso más común: "desde Pro hacia arriba".
- **Columna "Ningún plan"** (al final, fija): muestra ✓ si la feature no está en ningún plan (todas las celdas en el valor nulo del tipo: `false`, `0` o el tier más bajo). Tildarla pone en nulo todas las celdas de esa fila en el borrador (con confirmación "Quitar de todos los planes"). Una feature en ningún plan **solo la tiene quien la reciba por promoción o beneficio** (8.1); el paywall muestra `requiredPlan: null` ("Esta función no está incluida en ningún plan. Habla con nosotros").
- **Borrador → diff → publicar** igual que la 8.1 (G-14 a G-18), con dos agregados al diff: el **impacto por plan** (suscripciones pagas que conservan lo anterior hasta renovar, por moneda) y los **cambios de estructura** (planes nuevos, retiros y sus migraciones).
- **Permisos al publicar**: si el diff solo agrega (o solo toca planes sin suscripciones pagas), alcanza `grid.publish`; si **quita** algo a un plan con suscripciones pagas, hace falta `grid.publish_removals` (solo `PLATFORM_OWNER`).
- **Completitud**: no se publica si algún plan no `RETIRED` tiene celdas faltantes; el editor ofrece "Completar con el valor nulo".
- **Retrocompatibilidad** (GD-2, sin cambios): cada suscripción queda fijada a la versión con la que compró o renovó; lo que una versión nueva **agrega** a su plan aplica al instante (máximo entre la versión fijada y la vigente); lo que **quita** aplica al renovar. Un plan nuevo solo existe desde la versión que lo publica, así que nadie puede quedar fijado a una versión donde su plan no exista.
- **Concurrencia**: cada `PUT` del borrador manda `baseRevision`. Si otro admin cambió el borrador, 409 `DRAFT_CHANGED` con los cambios ajenos; el front re-aplica automáticamente los cambios locales que no tocan las mismas celdas y marca en rojo los que chocan para elegir.
- **Sitio público** (`/planes`, G9 de la 8.1): las columnas son **solo los planes `ON_SALE`**, en orden. Las filas son las features `publicVisible` con valor no nulo en al menos un plan `ON_SALE`, más las marcadas *futuro* ("Próximamente"). Los planes `HIDDEN` solo se ven en la página del link de acceso, que muestra la tarjeta de ese plan con su columna.

### (d) Gestión de suscripciones de clientes

**Buscar** (`/customers`): un solo campo que acepta email de un usuario, nombre de organización (parcial), id de organización, CUIT o documento del `billingProfile`, número de factura (`TRB-…`), referencia del proveedor (Mercado Pago, Mobbex, Paddle) o referencia bancaria. Resultados: organización, dueño, plan y estado, país, MRR.

**Ficha del cliente** (`/customers/:orgId`), con pestañas:
- **Resumen**: plan, estado, período, próxima renovación y monto avisado, licencias (asignadas / compradas), línea, país de facturación, motor y pasarela, `gridVersion` fijada, cambios programados, descuentos vigentes, saldo a favor.
- **Facturas**: comerciales con su comprobante fiscal y notas de crédito (Fase 8, F8.5).
- **Pagos**: intentos con estado, código de falla normalizado, comisión y neto; transferencias registradas; reembolsos.
- **Funciones**: grilla efectiva con el origen de cada celda y su vencimiento (simulador de la 8.1, G5), con selector de fecha.
- **Beneficios y restricciones** (8.1, G4).
- **Actividad**: auditoría filtrada por esa organización, más los eventos de la suscripción.

Ver la ficha queda auditado (`CUSTOMER_VIEWED`, como mucho una fila por persona, organización y hora).

**Acciones**, todas con el mismo patrón de dos pasos:
1. Se completa el formulario y el **motivo** (obligatorio, 10–500 caracteres).
2. "Revisar cambios" → diálogo con la tabla **Hoy / Nuevo / Diferencia**, avisos (por ejemplo "Se cobrará ARS 12.193,55 a la tarjeta terminada en 4242") y "Confirmar". Si la acción es sensible y hace falta, pide el código TOTP en el mismo diálogo.

| Acción | Opciones | Qué hace (use case de la Fase 8 que usa) | Hoy / Nuevo / Diferencia (filas) |
|---|---|---|---|
| **Cambiar de plan** | `IMMEDIATE_PRORATED` (subida o bajada inmediata con prorrateo: `PreviewPlanChange`/`ChangePlan`), `IMMEDIATE_NO_CHARGE` (cambia ya sin facturar; la próxima renovación cobra el plan nuevo), `AT_RENEWAL` (programa un `pendingChange`) | Destino: cualquier plan no `DRAFT` ni `RETIRED` (el admin puede pasar a un plan `OFF_SALE` u `HIDDEN`). Se fija la suscripción a la versión vigente de la grilla | Plan, precio por licencia, total del período, monto a cobrar hoy, próxima renovación y su monto, funciones que gana y pierde |
| **Extender o regalar días** | 1–N días (CD-17) | Corre `currentPeriodEnd` y el ancla; no factura; recalcula el aviso de renovación. Organización sin suscripción paga: **"Regalar plan por N días"** crea un beneficio **equivalente al plan** elegido (8.1, H-15; `source = MANUAL`) con fecha de fin, que se resuelve con la columna vigente de ese plan (al vencer aplica GD-3). Sirve también para **extender la prueba** de 7 días | Fin del período, próxima renovación, monto |
| **Aplicar beneficio** | Beneficio de features (8.1, G4) o cupón de precio (Fase 8, `ApplyDiscount`, por ejemplo retención 20 % por 3 períodos) | | Features o descuento, vigencia, monto de las próximas facturas |
| **Cancelar** | Al fin del período (`cancelAtPeriodEnd = true`, reversible con "Reactivar") o **inmediata** (→ `EXPIRED` ahora, `endedReason = ADMIN_TERMINATED`, factura `OPEN` → `VOID`) con reembolso prorrateado opcional | La sesión en vivo en curso nunca se corta | Estado, fin del acceso, reembolso |
| **Reembolsar** | Total o parcial de una factura pagada; "Excepción a la política" (fuera de los 14 días, mensual o ya usado) con motivo | Flujo de la Fase 8: nota de crédito comercial `REFUND` → `PaymentGateway.refund` → nota de crédito fiscal al confirmarse. Total del período en curso → suscripción `REFUNDED` (F8-33) | Monto pagado, ya acreditado, a reembolsar, restante; estado de la suscripción |
| **Reintentar cobro** | Factura `OPEN` de una suscripción `PAST_DUE` o `INCOMPLETE` con medio guardado | Un intento extra fuera del calendario (no lo corre); clave `{invoiceId}:manual:{n}` | Estado, monto, medio de pago |
| **Registrar transferencia** | Factura Net-30 | `RegisterBankTransferPayment` (F8-94) | Pendiente, pago, saldo a favor |

- Las acciones que dependen del motor consultan sus **capacidades** (por ejemplo, en Paddle el reintento lo maneja el proveedor). Si no la soporta: el botón aparece deshabilitado con tooltip y la API responde 409 `ACTION_NOT_SUPPORTED_BY_ENGINE`.
- **Avisos al cliente** (P-63): cambiar de plan, extender, cancelar, reembolsar y retirar un plan notifican por email y en la app con un texto sin datos internos ("Tu plan cambió a Pro"). El motivo interno no se muestra al cliente.

### (e) Métricas

`/` (inicio de la consola), con selector de rango (por defecto, mes en curso) y de línea:
- **MRR por moneda** (ARS y USD por separado, CD-18) con la variación contra el inicio del rango y el desglose por plan.
- **Altas** (suscripciones que pasaron a `ACTIVE` por primera vez), **bajas** (`EXPIRED` + `REFUNDED`, por motivo) y **netas**.
- **PAST_DUE**: cantidad y monto pendiente por moneda ("MRR en riesgo").
- **Lanzamiento** (P-79, P-65, P-84): lista de espera por moneda, conversión de prueba a lista de espera y a pago, pilotos convertidos, y MRR ARS con y sin el cupón fundador.
- **Cuentas internas** (`accountKind = INTERNAL`, D52): fuera de todas las métricas comerciales (MRR, altas, bajas y conversión).
- **Preventa** (D69): las suscripciones importadas (`PREPAID_IMPORT`) no cuentan en MRR, D-PC (primer cobro del motor), altas, conversión ni "suscripciones pagas"; aparecen aparte como "Preventa", con cantidad y monto anual.
- **Tope fiscal** (P-90, D62): consumido en los 12 meses móviles (preventa + motor + facturación externa del CUIT) contra `presaleFiscalCap`; con el 80 % aparece el chip "Tope fiscal al 80 %" acá y en `/presale`, y sale un email a operación. Después de D-AC, lo que factura el motor no tiene tope duro: queda solo esta alerta. Una alerta aparte recuerda revisar el tope con la periodicidad de actualización de categorías que responda el contador (C-01).
- **Alertas de preventa** (D72): "una cobertura llegó a su fin sin extensión previa" (resguardo del job de renovación o del resolver) y "días de cobertura regalados" con su valor proporcional.
- **Sombra** (D51, D68): el reporte de la sombra se ve en la consola del entorno `shadow` (semanas seguidas sin diferencias en la muestra manual, días seguidos de invariantes y suscripciones `PREPAID_IMPORT` en `PAST_DUE`, que tienen que ser 0); producción no tiene filas de sombra (`shadowSample` existe en el esquema común, vacía).
- Cada tarjeta: título corto, número grande y "Ver como tabla". Gráficos con Recharts.

Se calculan desde una foto diaria (`subscriptionDailySnapshot`, job a las 02:00 hora argentina) más el día en curso en vivo.

### (f) Auditoría consultable

`/audit`: tabla con fecha, persona, roles, acción, objetivo, organización, motivo y resultado; filtros por persona, acción, tipo de objetivo, organización y rango de fechas; detalle con el diff antes/después. Exportar a CSV (sensible, solo `PLATFORM_OWNER`, y la exportación misma queda auditada). Retención: 5 años. Filtro por superficie (`CLI`, `WEB`, `JOB`).

### (g) Operación por CLI (F82.0, paso O0)

La CLI (`pnpm --filter api admin <comando>`) es un cliente de `api-admin`: pide email, contraseña y código TOTP de una persona de staff (o reutiliza una sesión de CLI vigente, con las mismas reglas de vencimiento que la web, R82.4) y llama a los mismos `/api/admin/actions/preview` y `/confirm`. Cada comando muestra la vista previa (tabla Hoy / Nuevo / Diferencia), exige `--reason` (10 a 500 caracteres) y una confirmación explícita, manda `Idempotency-Key` (la guarda hasta recibir respuesta) y queda en `adminAuditLog` con `surface = CLI`. La única excepción es `admin:bootstrap-owner`, que corre en el servidor sin sesión y audita con actor `SYSTEM`.

| Comando | Qué hace | Permiso | Desde |
|---|---|---|---|
| `admin:bootstrap-owner` (`--recover`) | Primer dueño o recuperación (sección (a)) | acceso al servidor | O0 |
| `grants:add` · `grants:end` · `grants:gift-plan` | Beneficios y restricciones de una organización; "Regalar plan por N días". `grants:end` deja `endedReason = REVOKED` (8.1) y no acepta beneficios `PILOT` ni `PREPAID` | `entitlements.grants` / `entitlements.restrictions` | O0 |
| `grid:publish-additions` | Publica el borrador de la grilla **solo si agrega**; si quita algo, va por la web | `grid.publish` | O0 |
| `dead-letter:list` · `dead-letter:retry` | Cola de muertos del outbox | `operations.manage` | O0 |
| `clock:offset` | Corre el `OffsetClock` (solo en staging; en producción no existe) | `operations.manage` | O0 |
| `audit:query` | Consulta la auditoría con los filtros de `/audit` | `audit.read` | O0 |
| `price-index:record` · `price-index:evaluate` | Carga un valor del IPC; corre la evaluación de las reglas | `prices.adjustment_rules` | O0 |
| `price:publish` | Publica una versión de precio para hoy o con fecha futura, con vista previa del impacto | `prices.propose` + `prices.approve` | K2 |
| Comandos `PRICE_*` de F82.7 | Proponer, aprobar, rechazar, retirar y cancelar | los de F82.7 | B1 |
| `pilot:enroll` | Inscribe un piloto: registro de piloto, beneficio equivalente a Completo sin fin (`source = PILOT`) y cupón fundador de un canje. Corte en D-LA y tope 50; la vista previa muestra los lugares que quedan (D56) | `pilots.manage` | R1a |
| `pilot:send-founder-notice` | Envía `plan.pilot_founder_offer` y registra `founderNoticeSentAt` por piloto | `pilots.manage` | K6 |
| `pilot:extend-benefit` | Extiende `benefitEndsAt` de un piloto (nunca lo acorta) y reenvía la fecha. Con preventa, corre `coverageStartsAt` y reprograma `presale:activate-coverage`, y se niega con 409 `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE` si el nuevo D-FB pasa la fecha límite de la venta (D77). Sin compra, mueve `couponCode.validUntil` a nuevo D-FB + 30 días (P-89) | `pilots.manage` | K6 |
| `subscription:create-internal` | Crea la suscripción de una cuenta interna y devuelve el link de pago (D52) | `operations.manage` | K6 |
| `launch:open` | Registra D-LA (lanzamiento abierto); desde ahí `pilot:enroll` responde 409. Si hay una ola de preventa abierta con cierre posterior, la cierra en ese instante (D73, H6-13) | `operations.manage` | D-LA |
| `checkout:open-ars` | Apertura del cobro en ARS (D-AC, ver abajo) | `operations.manage` | D-AC |
| `shadow:sync` | Copia de un solo sentido hacia el entorno `shadow`, con el export cifrado y seudonimizado (D51, D68); no copia `staffUser` ni sus secretos | `operations.manage` | K6 |
| `shadow:seed-subscriptions` | Crea una suscripción a Completo por piloto, con su cupón fundador y una mezcla configurable de mensuales y anuales, y replica la preventa: pilotos con `coverageStartsAt` y el job de activación agendado, y ventas no piloto importadas con `presale:import --pending`, para que la extensión de D72 y la renovación de coberturas importadas corran en la sombra (H6-08). Idempotente | `operations.manage` | K6 |
| `shadow:record-sample` | Registra una factura de la muestra manual semanal (`--invoice --expected-total --notes`) en `shadowSample` | `operations.manage` | K6 |
| `presale:quote` | Crea una venta de preventa en `QUOTED` con la versión de precio del día y el cupón que corresponde (fundador o de preventa). La vista previa muestra si la organización es piloto, los lugares no piloto que quedan en la ola, la cobertura, el disponible del tope fiscal y la fecha de la última carga de facturación externa | `presale.manage` | K2 |
| `presale:mark-sent` | Registra `quoteSentAt`; el primero fija D-PV | `presale.manage` | K2 |
| `presale:record-payment` | Registra el pago (link de Mercado Pago o transferencia, referencia, monto y retenciones) y pasa la venta a `PAID` | `presale.manage` | K2 |
| `presale:record-invoice` | Registra la factura C manual (punto de venta de preventa, número, CAE y PDF), pasa la venta a `INVOICED` y, si no es piloto, crea el beneficio `PREPAID` con `gridVersionId` (8.1) | `presale.manage` | K2 |
| `presale:refund` (`--full`) | Registra la devolución y la nota de crédito C manual; pasa la venta a `REFUNDED` y cierra el beneficio (`endedReason = REVOKED`) o recorta la suscripción importada. `--full` solo con la condición de P-94 (Fase 8) | `presale.manage` | K2 |
| `presale:list` · `presale:report` | Ventas por estado; totales facturados por mes para el tope fiscal | `metrics.read` | K2 (`presale:report` por mes puede pasar a K3) |
| `presale:import` (`--sale` o `--pending`) | Importa ventas `INVOICED` al motor, una transacción por venta, idempotente; no pasa por `PlanPurchasability` (R82.42) | `presale.manage` | K3 |
| `presale:wave-open` · `presale:wave-close` | Abre una ola: la apertura es la ejecución del comando; recibe `--closes-at` y `--deadline` (fecha límite de cobertura de los pilotos, que se copia a cada venta y no cambia). Cierra una ola antes de tiempo; el cierre en `closesAt` es automático (actor `SYSTEM`) | `presale.manage` | K2 |
| `presale:set-fiscal-cap` | Carga un tope fiscal nuevo (monto en ARS y fecha desde la que vale); el anterior queda en el historial | `billing.fiscal` | K2 |
| `fiscal-turnover:record` | Carga lo facturado por el CUIT fuera de Tribu en un mes (`--month --amount --source`); una carga nueva del mismo mes reemplaza a la anterior en el cálculo | `billing.fiscal` | K2 |

**`checkout:open-ars`** (D55), idempotente: (1) verifica las condiciones de entrada (salida de la sombra y de los cobros internos registradas, respuestas del contador y del abogado marcadas, O4 en producción) y se niega listando lo que falta; (2) pasa la compra en ARS de `WAITLIST` a `SELF_SERVE` y registra `checkoutOpenedAt`; (3) fija para cada piloto `benefitEndsAt = max(checkoutOpenedAt + 30 días, founderNoticeSentAt + 60 días)` (D-FB) y le pone ese `endsAt` a su beneficio; para cada piloto con preventa, `coverageStartsAt = D-FB` y agenda `presale:activate-coverage` (P-94); para cada venta no piloto, fin de cobertura = `max(fin actual, D-AC + 30 días)` (D72); fija `couponCode.validUntil = D-FB + 30 días` en los códigos fundador no canjeados (P-89) y desactiva `presale:extend-pending-coverage`; además corre `presale:import --pending` y se niega solo si alguna importación falla, listando cuál y por qué (D79); (4) encola `plan.purchase_available` para la lista de espera en ARS y `plan.pilot_benefit_end_date` para los pilotos sin preventa; (5) pone las reglas trimestrales de IPC en `ON`; (6) deja anotado que el entorno `shadow` se apaga (paso manual aparte).

**Jobs de la preventa** (Fase 8), visibles en `/presale` con última corrida, próxima corrida y si están activos: `presale:activate-coverage` (en `coverageStartsAt` de cada piloto: importa la venta y cierra el beneficio de piloto) y `presale:extend-pending-coverage` (diario, 03:00 hora argentina, activo mientras `checkoutOpenedAt` es null: extiende 30 días las coberturas no piloto a 7 días de su fin; solo actúa sobre ventas `INVOICED` o `IMPORTED` cuyo beneficio no se cerró antes de tiempo, H6-04, y reconoce como cubierto un período de una factura `PREPAID_IMPORT` o de una extensión anterior, H6-05).

### (h) Pilotos (paso O3a)

`/pilots`: encabezado con el tope ("12/50") y, por piloto, organización, fecha de ingreso, cupón fundador (canjeado o no), `founderNoticeSentAt`, `benefitEndsAt` (vacío hasta D-AC), estado del aviso y **preventa** ("No", o "Sí" con el estado de la venta y la fecha de inicio de la cobertura, vacía hasta D-AC), con el filtro "Con preventa". Acción **"Extender fin del beneficio"** (comando `PILOT_EXTEND_BENEFIT`, nunca acorta; con preventa, nunca pasa la fecha límite), disponible cuando ya hay fecha.

### (i) Preventa (paso O3a)

`/presale` (lectura con `metrics.read`), con cuatro bloques:
- **Ventas**, por estado (`QUOTED`, `PAID`, `INVOICED`, `IMPORTED`, `REFUNDED`): organización, piloto sí/no, ola, licencias, total, cobertura (inicio, fin y, para pilotos, la fecha límite), factura (punto de venta, número y CAE) y, si está importada, el link a la suscripción. **Solo lectura**: las mutaciones siguen por CLI. Arriba, el total facturado del mes.
- **Tope fiscal**: tope vigente, consumido en los 12 meses móviles (preventa, motor y facturación externa por separado), presupuestos `QUOTED` vigentes, **disponible** y el chip del 80 %; fecha de la última `fiscalTurnoverEntry`; **historial** de cargas (monto, desde cuándo vale, motivo y persona). Acción **"Cargar tope"** (comando `PRESALE_SET_FISCAL_CAP`, `billing.fiscal`, con la tabla Hoy / Nuevo / Diferencia y el disponible resultante).
- **Olas**: número, apertura, cierre, **fecha límite de cobertura de pilotos**, ventas no piloto contra el tope de la ola ("18/20") y estado. Acciones **"Abrir ola"** y **"Cerrar ola"** (comandos `PRESALE_WAVE_OPEN` y `PRESALE_WAVE_CLOSE`); la vista previa de la apertura muestra el cierre que da la regla de D73 y la D-FB prevista de la que sale la fecha límite.
- **Días de cobertura regalados** (D72): suma de `presaleCoverageExtension`, en días y en valor proporcional (total de la venta × días regalados ÷ días de la cobertura original, HALF_UP a centavos), más los dos jobs de la preventa.

### (j) Entornos (D68, D76)

- **Banda de color fija** en las dos consolas y en el prompt de la CLI, leída de `TRIBU_ENV_BANNER` (texto y color): `SOMBRA` en violeta en `shadow`, `STAGING` en amarillo en staging y **sin banda** en producción (variable vacía). Ningún módulo lee el nombre del entorno.
- **Credenciales por entorno**: cada entorno tiene sus propios `staffUser`, contraseñas y TOTP; un usuario de producción no existe en `shadow` ni en staging. `shadow:sync` nunca copia tablas de staff.
- **Herramientas de sombra**: los comandos `shadow:seed-subscriptions` y `shadow:record-sample` se registran solo con `TRIBU_SHADOW_TOOLS_ENABLED=true` (solo en `shadow`); en los demás entornos la CLI responde "No disponible en este entorno".

## Reglas

- **R82.1** La consola solo existe en `admin.tribu.app`. En `tribu.app`, `/admin/*` y `/api/admin/*` responden 404 porque las rutas no están registradas (CD-2).
- **R82.2** Solo un `staffUser` `ACTIVE`, con 2FA enrolado y verificado en la sesión, puede llamar a `/api/admin/*` (salvo `auth/*`). Sin 2FA verificado: 401 `ADMIN_2FA_REQUIRED`.
- **R82.3** Un código TOTP vale en una ventana de ±1 paso de 30 s y **no se puede reusar** dentro de esa ventana. Los códigos de recuperación son de un solo uso y se guardan hasheados.
- **R82.4** Sesión: 30 min de inactividad, 8 h absolutas. Desactivar a una persona, cambiarle los roles o restablecer su 2FA revoca todas sus sesiones al instante.
- **R82.5** Acción sensible con la última verificación TOTP de hace más de 5 min: 401 `ADMIN_STEP_UP_REQUIRED`.
- **R82.6** Siempre queda al menos un `PLATFORM_OWNER` activo (409 `LAST_OWNER`).
- **R82.7** Cada endpoint de admin declara exactamente un permiso; un meta-test falla si alguno no lo declara. Sin el permiso: 403 `FORBIDDEN` (dentro de la consola sí se responde 403: quien llega ya es staff autenticado).
- **R82.8** Toda mutación pasa por `preview` → `confirm` con motivo de 10 a 500 caracteres y encabezado `Idempotency-Key`. El `previewToken` vale 10 minutos y un solo uso; confirmar dos veces con la misma clave devuelve el mismo resultado sin repetir efectos.
- **R82.9** Si la versión del objeto (plan, suscripción, borrador) cambió entre `preview` y `confirm`: 409 `ADMIN_PREVIEW_STALE` con la vista previa recalculada. Token vencido: 410 `ADMIN_PREVIEW_EXPIRED`.
- **R82.10** Toda acción (exitosa o rechazada por permisos, validación o conflicto), todo ingreso y todo fallo de ingreso escribe una fila en `adminAuditLog`. Los jobs escriben con actor `SYSTEM`.
- **R82.11** `adminAuditLog` es append-only (trigger que rechaza `UPDATE`/`DELETE` y sin esos permisos para el rol de la app) y cada fila guarda `hash = sha256(prevHash ‖ contenido canónico)`.
- **R82.12** `plan.code` es inmutable y único; el nombre visible es `LocalizedText` con `es-419` y `en` obligatorios.
- **R82.13** Hay exactamente un plan `kind = 'FREE'`; está siempre `ON_SALE`, no tiene precios y no puede cambiar de estado de venta ni retirarse.
- **R82.14** Un plan pasa de `DRAFT` a `ON_SALE` o `HIDDEN` solo si su columna está en la versión publicada de la grilla y tiene precio mensual en ARS y en USD para cada línea en la que se ofrece.
- **R82.15** Solo se compra un plan `ON_SALE` con `SELF_SERVE`, o un `HIDDEN`/`CONTACT_SALES` con link de acceso válido o cupón elegible. Cualquier otro caso: 409 `PLAN_NOT_AVAILABLE`. Un plan `ON_SALE` con `WAITLIST`, o una moneda cuyo motor no está habilitado, no se compra: `PlanPurchasability` responde `WAITLIST` y el botón anota en la lista de espera (CD-20, D45, D47). Excepción: las cuentas internas con el beneficio `billing.checkout_early_access` compran aunque el plan esté en `WAITLIST` (D52, Fase 8). Un `planCode` que **no existe** no llega a `PlanPurchasability`: responde 400 `VALIDATION_ERROR` con `issues[].path = planCode`; uno que existe pero no se puede comprar (`DRAFT`, `OFF_SALE` para una compra nueva, `RETIRED`, `WAITLIST` o moneda sin motor) responde 409 `PLAN_NOT_AVAILABLE` (D74, F8-139).
- **R82.16** `HIDDEN` y `OFF_SALE` no afectan a las suscripciones existentes: renuevan en el mismo plan con el precio vigente y la grilla vigente al renovar.
- **R82.17** `RETIRED` exige sucesor y `retirementEffectiveAt` ≥ ahora + 30 días. Toda renovación con inicio de período ≥ esa fecha migra al sucesor: `planCode`, `priceId` y `contractedPriceVersionId` (versión vigente) del `price` del sucesor para la misma línea, moneda y período, y `gridVersionId` vigente. Si el sucesor es el plan Gratis, la suscripción no renueva y pasa a `EXPIRED` al fin del período.
- **R82.18** No se puede retirar un plan si el sucesor no tiene precio para alguna combinación (línea, moneda, período) usada por sus suscripciones vivas (409 `SUCCESSOR_PRICE_MISSING`).
- **R82.19** Dividir, fusionar y retirar se publican junto con la versión de la grilla en una sola transacción.
- **R82.20** El orden (`sortOrder`) define subir y bajar (P-23) y el plan mínimo del paywall entre los `ON_SALE`. Si ningún plan `ON_SALE` incluye la feature, `requiredPlan: null`. Un plan `ON_SALE` con `WAITLIST` cuenta como plan mínimo: el paywall lo nombra y ofrece "Avisarme cuando pueda comprar".
- **R82.21** `/planes` muestra solo planes `ON_SALE` y filas con valor en alguno de ellos (o *futuro*). Se revalida en ≤ 60 s después de publicar o de cambiar un estado de venta.
- **R82.22** Una promoción (8.1) puede apuntar a planes `ON_SALE`, `HIDDEN`, `OFF_SALE` o `RETIRED` (estos dos con aviso "no se venden: solo alcanza a quienes ya los tienen"); a un plan `DRAFT`, 400. Su badge de marketing solo se muestra en columnas visibles de `/planes`.
- **R82.23** Un cupón de precio (Fase 8) puede listar planes `HIDDEN` en `eligiblePlanCodes` (eso los vuelve comprables con el código); aplicado por `FINANCE`, sirve también para suscripciones de planes `OFF_SALE`.
- **R82.24** Cambiar de plan desde la consola admite cualquier destino no `DRAFT` ni `RETIRED`; la suscripción queda fijada a la versión vigente.
- **R82.25** Extender días no genera factura, corre `currentPeriodEnd` y el ancla al nuevo día y recalcula el aviso de renovación. Límite por rol (CD-17): `SUPPORT` 30, `FINANCE` 90; por encima, 403 `ADMIN_LIMIT_EXCEEDED`.
- **R82.26** Cancelar de inmediato pasa la suscripción a `EXPIRED` con `endedReason = ADMIN_TERMINATED`, anula la factura `OPEN` sin pagos y nunca corta una sesión en vivo.
- **R82.27** Un reembolso nunca supera lo cobrado menos lo ya acreditado (409 `CREDIT_NOTE_EXCEEDS_INVOICE`); parcial solo si la pasarela declara `partialRefund`. La excepción a la política exige `override: true` y el permiso `billing.refund`; por encima del umbral por moneda, solo `PLATFORM_OWNER` (403 `ADMIN_APPROVAL_REQUIRED`).
- **R82.28** Las acciones que el motor no soporta responden 409 `ACTION_NOT_SUPPORTED_BY_ENGINE` y la UI las deshabilita con explicación.
- **R82.29** Las acciones que cambian lo que el cliente paga o tiene le llegan como notificación por email y en la app, sin el motivo interno.
- **R82.30** MRR: por moneda, sin convertir, solo `ACTIVE`, precio recurrente neto de volumen y de cupones `REPEATING`/`FOREVER` vigentes, sin impuestos, anual ÷ 12 con HALF_UP a centavos al final (CD-18). Sin suscripciones importadas de la preventa (R82.43).
- **R82.31** La búsqueda y la ficha de un cliente nunca muestran el número completo de una tarjeta (solo marca y últimos 4) ni tokens de pasarela.
- **R82.32** Los precios se cambian solo con los comandos `PRICE_*` sobre el modelo de la Fase 8 (D-025 a D-033): la consola no edita versiones, no tiene atajos para saltear la máquina de estados ni el aviso de 30 días.
- **R82.33** Con `TRIBU_PRICE_APPROVAL_MODE = MAKER_CHECKER`, `PRICE_APPROVE` y `PRICE_REJECT` sobre una propuesta propia dan 403 `PRICE_SELF_APPROVAL`; con `SINGLE_STEP`, `PRICE_PROPOSE` de alguien con `prices.approve` publica directo. Las propuestas del job de IPC siempre esperan una aprobación humana (D-030).
- **R82.34** Toda acción de precios usa `price.version` para la concurrencia optimista (CD-15): dos aprobaciones de la misma propuesta no pueden pasar las dos.
- **R82.35** La vista previa de `PRICE_PROPOSE` y `PRICE_APPROVE` siempre incluye el impacto (`PriceChangeImpactDto`) por moneda, sin convertir (CD-18); la de `PRICE_CANCEL_SCHEDULED`, la cantidad de avisos de cancelación que va a enviar.
- **R82.36** Cada transición de una versión queda dos veces: en `priceVersionStatusChange` (historial del precio, Fase 8) y en `adminAuditLog` (con el mismo `staffUserId`, o `SYSTEM` para los jobs de activación, vencimiento y ajuste).
- **R82.37** La CLI (F82.0) es otra superficie de los mismos comandos: misma autenticación de staff con TOTP, vista previa, motivo, `Idempotency-Key` y auditoría con `surface = CLI`. Solo `admin:bootstrap-owner` corre sin sesión, desde el servidor, con actor `SYSTEM`. `clock:offset` no existe en producción.
- **R82.38** Otorgar `billing.bank_transfer` exige `billing.fiscal` además de `entitlements.grants` (D49).
- **R82.39** Las métricas comerciales (MRR, altas, bajas y conversión) excluyen las organizaciones con `accountKind = INTERNAL` (D52).
- **R82.40** `pilot:enroll` solo inscribe antes de D-LA y con menos de 50 pilotos; si no, 409 `PILOT_ENROLLMENT_CLOSED` (D56). El `benefitEndsAt` de un piloto solo se extiende; si tiene preventa, nunca más allá de la fecha límite de su venta (409 `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE`, D77).
- **R82.41** La preventa se opera por CLI con `presale.manage` (salvo el tope fiscal y la facturación externa, con `billing.fiscal`). La pantalla `/presale` muestra las ventas en lectura; desde la web solo se cargan el tope fiscal y se abren o cierran olas, siempre como comandos con vista previa, motivo, TOTP y auditoría.
- **R82.42** La importación de la preventa (`presale:import`, `--pending` y el job `presale:activate-coverage`) cumple una venta ya pagada y **no pasa por `PlanPurchasability`**: crea la suscripción a Completo aunque esté `OFF_SALE`, `RETIRED` o en `WAITLIST`, con `gridVersionId` = la versión de la venta (8.1, D66). Si Completo está `RETIRED`, la suscripción migra al sucesor en su primera renovación por R82.17 (H6-06).
- **R82.43** MRR, D-PC, altas, conversión y "suscripciones pagas" excluyen las suscripciones cuyo período vigente está cubierto por una factura `PREPAID_IMPORT` (D69); se muestran aparte como "Preventa".
- **R82.44** Una sola ola abierta a la vez (409 `PRESALE_WAVE_ALREADY_OPEN`). La apertura es la ejecución de `presale:wave-open`; su cierre y su fecha límite se fijan al abrirla y la fecha límite no cambia nunca. `launch:open` cierra en ese instante una ola abierta cuyo cierre es posterior (D73, H6-13).
- **R82.45** Las reglas de ajuste por índice son solo trimestrales en el MVP (P-76, D75): `periodicity` admite únicamente `QUARTERLY` y la consola no ofrece otra opción.
- **R82.46** La banda de entorno sale de `TRIBU_ENV_BANNER` y los comandos `shadow:*` (salvo `shadow:sync`) se registran solo con `TRIBU_SHADOW_TOOLS_ENABLED=true`. Las credenciales de staff son propias de cada entorno (D68, D76).

## Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional.

### F82.0 — Operación por CLI (O0)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F82-100 | Una persona de staff con TOTP enrolado y sin sesión de CLI | Corre `admin grants:add` | La CLI pide email, contraseña y código; con un código inválido termina con 401 `INVALID_TOTP` y código de salida 1; con uno válido muestra la vista previa | I | `admin-cli.int › ingreso` |
| F82-101 | Un beneficio otorgado por la CLI, el mismo por la web y la activación de una promoción por job | Se consulta `/audit` | Tres filas con el mismo contenido de auditoría y `surface` = `CLI`, `WEB` y `JOB` respectivamente | I | `admin-cli.int › superficie` |
| F82-102 | Un comando sin `--reason`, con un motivo de 9 caracteres, o con la vista previa rechazada en la confirmación | Se ejecuta | No cambia nada; los dos primeros dan 400 `VALIDATION_ERROR` y el tercero "Cancelado", con código de salida distinto de 0 | I | `… › motivo y confirmación` |
| F82-103 | Un corte de red después de confirmar | Se reintenta el comando con la misma `Idempotency-Key` | Un solo efecto y la misma respuesta | I | `… › idempotencia` |
| F82-104 | Un borrador que quita `collab.edit` a Completo con suscripciones pagas | `PLATFORM_OWNER` corre `grid:publish-additions` | 409 con el diff: la CLI solo publica versiones que agregan; la publicación con quitas va por la web con `grid.publish_removals` | I | `… › grilla solo agrega` |
| F82-105 | `clock:offset --days 30` | Se ejecuta en staging y en producción | En staging corre el `OffsetClock` y lo vencido se procesa; en producción termina con "No disponible en este entorno" y sin efecto | I | `… › offset solo staging` |
| F82-106 | Un evento en la cola de muertos | Se corren `dead-letter:list` y `dead-letter:retry <id>` | La lista muestra tipo, error y reintentos; el reintento lo encola una sola vez y queda auditado | I | `… › cola de muertos` |
| F82-107 | 49 pilotos inscriptos y D-LA sin registrar | `pilot:enroll` de dos organizaciones; después `launch:open` y otra inscripción | La vista previa de la primera dice "Queda 1 lugar de 50" y la inscribe (registro de piloto, beneficio equivalente a Completo sin fin con `source = PILOT` y cupón fundador de un canje); la segunda da 409 `PILOT_ENROLLMENT_CLOSED`; después de `launch:open`, también 409 (D56) | I | `admin-cli.int › pilotos` |
| F82-108 | Pilotos con `founderNoticeSentAt` = 3-abr-2028 | `checkout:open-ars` el 5-jun-2028, primero con una condición de entrada sin registrar y después con todas | Sin la condición: se niega y lista lo que falta. Con todas: registra `checkoutOpenedAt`; Completo se compra en ARS y en USD sigue la lista de espera; cada piloto queda con `benefitEndsAt` = max(5-jul, 2-jun) = **5-jul-2028** y su beneficio con ese `endsAt`; se encolan `plan.purchase_available` (lista de espera ARS) y `plan.pilot_benefit_end_date`; las reglas de IPC pasan a `ON`. Correrlo otra vez no cambia nada | I (FakeClock) | `admin-cli.int › apertura ARS` |
| F82-109 | Un piloto con `benefitEndsAt` = 5-jul-2028 | `pilot:extend-benefit` al 31-jul y al 1-jul | 31-jul se aplica y reenvía `plan.pilot_benefit_end_date`; 1-jul da 400 `VALIDATION_ERROR` (solo extiende) | I | `… › extender piloto` |
| F82-110 | Una organización `CUSTOMER` y una `INTERNAL` | `subscription:create-internal` sobre cada una | La primera da 400 `VALIDATION_ERROR` en `organizationId` (solo cuentas internas, D52); la segunda crea la suscripción y devuelve el link de pago | I | `… › cuentas internas` |

### F82.1 — Acceso, 2FA y sesión

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F82-01 | El proceso público (`surface=public`) | Se pide `GET tribu.app/api/admin/plans` y `tribu.app/admin` | 404 `NOT_FOUND` en los dos; el bundle de `apps/web` no contiene ninguna ruta `/api/admin` (chequeo del build) | I, U (script) | `admin-surface.int › público sin admin` |
| F82-02 | Una cookie de sesión válida de un cliente de la app | Se envía a `admin.tribu.app/api/admin/customers` | 401 `UNAUTHENTICATED`; la sesión del cliente no se reconoce | I | `admin-auth.int › cookie de app` |
| F82-03 | Un ingreso correcto | Se mira la respuesta | La cookie es `__Host-tribu_admin`, `Secure`, `HttpOnly`, `SameSite=Strict`, sin `Domain` | I | `admin-auth.int › cookie` |
| F82-04 | Una persona invitada que definió contraseña pero no enroló el TOTP | Llama a cualquier endpoint que no sea `auth/*` | 401 `ADMIN_2FA_REQUIRED`; la UI la lleva a `/enroll-2fa` | I, E | `admin-auth.int › enrolamiento obligatorio` |
| F82-05 | Un TOTP enrolado | Ingresa el código del paso actual, del anterior, de hace dos pasos, y vuelve a usar el del paso actual | Pasan el actual y el anterior; el de hace dos pasos y el reusado dan 401 `INVALID_TOTP` | U, I | `totp.spec › ventana y reuso` |
| F82-06 | 5 fallos de contraseña o TOTP en 15 min | Intenta el 6.º | 429 `TOO_MANY_ATTEMPTS` con `Retry-After: 900`; fila de auditoría `SIGN_IN_LOCKED` y alerta | I | `admin-auth.int › bloqueo` |
| F82-07 | 10 códigos de recuperación | Se usa uno y después el mismo otra vez | El primero entra y lo marca usado (quedan 9); el segundo da 401 `INVALID_TOTP` | I | `admin-auth.int › recuperación` |
| F82-08 | Una sesión sin actividad por 30 min, y otra activa de 8 h | Hacen un pedido | 401 `UNAUTHENTICATED` en las dos (FakeClock) | I | `admin-session.int › vencimientos` |
| F82-09 | Una persona con última verificación TOTP hace 6 min | Confirma un reembolso | 401 `ADMIN_STEP_UP_REQUIRED`; tras `POST /api/admin/auth/step-up` con código válido, la misma confirmación pasa | I, E | `admin-auth.int › step-up` |
| F82-10 | Una persona con dos sesiones abiertas | Un `PLATFORM_OWNER` la desactiva | El siguiente pedido de cualquiera de sus sesiones da 401 | I | `staff.int › desactivar revoca` |
| F82-11 | Un único `PLATFORM_OWNER` activo | Se quita su rol o se lo desactiva (incluso a sí mismo) | 409 `LAST_OWNER` | I | `staff.int › último dueño` |
| F82-12 | Una base sin dueños | Se corre `admin:bootstrap-owner` dos veces | La primera crea un `INVITED` con link; la segunda falla con "Ya existe un dueño" y código de salida 1 | I | `bootstrap.int` |
| F82-13 | Una invitación | Se usa a las 49 h, o por segunda vez | 404 `INVITATION_INVALID` en los dos casos | I | `staff.int › invitación` |
| F82-14 | Un `POST` de mutación con `Origin: https://tribu.app` | Llega a `api-admin` | 403 `FORBIDDEN` (CSRF) y se audita | I | `admin-csrf.int` |
| F82-15 | Cada controller de `api-admin` | Corre el meta-test | Falla si un handler no tiene `@RequiresAdminPermission`; el reporte lista endpoint → permiso y coincide con la tabla de esta spec | U (script) | `ci › admin-permissions` |
| F82-16 | `TRIBU_ADMIN_IP_ALLOWLIST=10.0.0.0/8` | Se ingresa desde `203.0.113.5` | 404 sin revelar la consola; desde `10.1.2.3`, funciona | I | `admin-ip.int` |

### F82.2 — Planes como datos

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F82-17 | `PRODUCT` | Crea el plan `BASIC` copiando la columna de `FREE` | Queda `DRAFT`, aparece como columna en el borrador con los valores de Gratis, no aparece en `/planes` y un checkout de `BASIC` da 409 `PLAN_NOT_AVAILABLE` | I | `plans.int › crear` |
| F82-18 | Un plan `BASIC` existente | Se crea otro `BASIC`, o se intenta cambiar el `code` por `PATCH` | 409 `PLAN_CODE_TAKEN`; el `PATCH` con `code` da 400 (campo no admitido) | I | `plans.int › code inmutable` |
| F82-19 | Completo renombrado a `{ es-419: "Pro", en: "Pro" }` sin `pt-BR` | Se confirma | Se guarda con aviso "Falta la traducción al portugués"; `/planes` muestra "Pro" en ≤ 60 s; una factura emitida antes conserva "Completo" en sus líneas | I, E | `plans.int › renombrar` |
| F82-20 | `BASIC` en `DRAFT` sin columna publicada o sin precio USD mensual en Business | Se intenta pasar a `ON_SALE` | 409 `PLAN_NOT_READY` con `missing: ["GRID_COLUMN"]` o `missing: ["PRICE:BUSINESS:USD:MONTH"]` | I | `plans.int › no listo` |
| F82-21 | Planes en orden Gratis(0), Básico(1), Pro(2) | Se reordena a Gratis, Pro, Básico | Un cambio de Básico a Pro pasa a ser **bajada** (al renovar) y `/planes` muestra el orden nuevo | I | `plans.int › orden define subir y bajar` |
| F82-22 | Completo `ON_SALE` con una suscripción S1 mensual ARS que renueva el 1-mar | Se pasa a `OFF_SALE` el 10-feb y llega el 1-mar | Completo deja de verse en `/planes` (≤ 60 s) y su checkout da 409 `PLAN_NOT_AVAILABLE`; S1 renueva el 1-mar en Completo al precio que le corresponde por D-027 de la Fase 8, con la grilla vigente | I (FakeClock) | `plan-sale-status.int › apagado sigue renovando` |
| F82-23 | S1 en un plan `OFF_SALE` | Compra 2 licencias más y después pasa de mensual a anual | Las dos operaciones funcionan (prorrateo F8.10); si no existe precio anual para su línea y moneda, la segunda da 409 `PLAN_NOT_AVAILABLE` | I | `… › apagado admite licencias` |
| F82-24 | S1 en un plan `OFF_SALE` que termina en `EXPIRED` | La organización intenta comprarlo de nuevo | 409 `PLAN_NOT_AVAILABLE`; ve los planes `ON_SALE` | I | `… › apagado no se recompra` |
| F82-25 | Empresas en `HIDDEN` con un link de acceso de máximo 3 usos | Tres organizaciones compran por el link y una cuarta lo intenta; otra lo intenta tras revocarlo | Las tres compran; la cuarta y la del link revocado reciben 404 `NOT_FOUND` en `/planes/acceso/{token}` | I, E | `plan-access-link.int` |
| F82-26 | Un cupón `EMPRESAS10` con `eligiblePlanCodes=[ENTERPRISE]` (plan `HIDDEN`) | Se ingresa en un checkout de Empresas | La compra se habilita y aplica el descuento; sin el código, el checkout da 409 `PLAN_NOT_AVAILABLE` | I | `… › hidden por cupón` |
| F82-27 | Completo con suscripciones | `PLATFORM_OWNER` lo retira con fecha dentro de 20 días, o sin sucesor | 400 con el campo marcado (`retirementEffectiveAt` debe ser ≥ hoy + 30 días; `successorPlanCode` obligatorio) | U, I | `plan-retirement.int › validaciones` |
| F82-28 | Completo `RETIRED` con sucesor Pro desde el 1-mar; S2 anual comprada el 10-ene-2027 y S3 mensual que renueva el 15-feb y el 15-mar | Llegan esas fechas | S3 renueva el 15-feb en Completo y el 15-mar migra a Pro (precio de Pro, grilla vigente); S2 sigue en Completo fijada a su versión hasta el 10-ene-2028 y ahí migra. El aviso de 7 días de cada migración dice "Tu plan pasa a Pro el {fecha} por {monto}" | I (FakeClock) | `… › migración al renovar` |
| F82-29 | Completo con suscripciones USD anuales y un sucesor Pro sin precio USD anual | Se pide la vista previa del retiro | 409 `SUCCESSOR_PRICE_MISSING` con `missing: ["BUSINESS:USD:YEAR"]` | I | `… › precio faltante` |
| F82-30 | El plan Gratis | Se crea un segundo plan `kind=FREE`, o se intenta pasar Gratis a `OFF_SALE`, `HIDDEN` o `RETIRED`, o cargarle precio | 409 `FREE_PLAN_LOCKED` en todos los casos; un índice único parcial impide dos `FREE` también por SQL | U, I | `plans.int › gratis único` |
| F82-31 | El `price` Completo ARS mensual con versión `EFFECTIVE` de 10.000,00, modo `SINGLE_STEP` | El 10-mar `FINANCE` publica 12.000,00 desde el 1-abr con el comando `PRICE_PROPOSE`; S4 renueva el 15-mar y el 15-abr | La versión queda `SCHEDULED` y sale el aviso de cambio de precio el 10-mar. S4 paga 10.000,00 el 15-mar y 12.000,00 el 15-abr (10-mar + 30 días = 9-abr ≤ 15-abr, D-027); el aviso de renovación del 8-abr ya dice 12.000,00 (D-013) y la factura del 15-abr apunta al `priceVersionId` nuevo. Intentar editar el monto de cualquier versión da 409 `PRICE_IMMUTABLE` | I (FakeClock) | `prices.int › programar [D-027]` |
| F82-32 | Completo con 120 suscripciones vivas, 1 licencia cada una: 80 ARS mensual a 10.000,00, 25 ARS anual a 96.000,00 y 15 USD mensual a 12,00; Pro a 12.000,00, 115.200,00 y USD 14,00 | Se pide la vista previa de "Dividir Completo en Básico y Pro, pasan a Pro al renovar" | Muestra 120 suscripciones afectadas; ARS: +160.000,00 (mensual) y +40.000,00 (anual ÷ 12) = **+200.000,00 de MRR**; USD: **+30,00**; funciones perdidas: 0; primera y última fecha de migración | I | `plan-restructure.int › impacto división` |
| F82-33 | Básico y Pro con suscripciones | Se fusionan en Completo con migración al renovar | Básico y Pro quedan `RETIRED` con sucesor Completo; la vista previa lista, para Básico, las funciones que **gana** y el precio nuevo; al renovar, cada suscripción pasa a Completo | I (FakeClock) | `… › fusión` |
| F82-34 | Una reestructuración cuya publicación falla al aplicar el estado de un plan (error forzado) | Se publica | Rollback completo: no hay versión nueva, ningún plan cambia de estado y queda una fila de auditoría con `result: FAILED` | I | `… › atómica` |
| F82-35 | Dos admins con la vista previa de cambiar el estado de Completo (`plan.version` = 4) | Confirman uno después del otro | El primero aplica (versión 5); el segundo recibe 409 `ADMIN_PREVIEW_STALE` con la vista previa recalculada | I | `plans.int › concurrencia` |
| F82-36 | Un plan `DRAFT` que nunca tuvo suscripciones | Se borra; y un `OFF_SALE` que las tuvo | El `DRAFT` se borra junto con su columna del borrador; el otro da 409 `INVALID_PLAN_TRANSITION` | I | `plans.int › borrar` |

### F82.3 — Grilla de tildes y retrocompatibilidad

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F82-37 | Planes Gratis (`ON_SALE`), Básico (`DRAFT`), Completo (`OFF_SALE`) y Viejo (`RETIRED`) | Se abre `/grid` | Columnas Gratis, Básico, Completo y "Ningún plan", con chips `DRAFT` y `OFF_SALE`; Viejo solo con "Mostrar retirados" | E | `plan-grid-editor.e2e › columnas` |
| F82-38 | La fila `collab.edit` sin tildes y planes en orden Gratis, Básico, Pro | Mayús + clic en Básico | Quedan tildados Básico y Pro en el borrador; Mayús + clic de nuevo en Pro destilda Pro, Básico y Gratis | E | `… › propagar` |
| F82-39 | `results.export.xlsx` tildado en Básico y Pro | Se tilda "Ningún plan" y se confirma | Todas las celdas quedan en `false` en el borrador y "Ningún plan" se ve ✓; nada cambia en la grilla publicada hasta publicar | E | `… › ningún plan` |
| F82-40 | **2 → 3 planes.** v1: Gratis + Completo; S1 compró Completo anual el 10-ene fijada a la v1 con `collab.edit` ✓ | Se publica la v2 que crea Básico (copia de Gratis + exportación) y quita `collab.edit` a Completo | S1 sigue con `collab.edit` (origen PLAN v1) hasta su renovación; una compra nueva de Completo desde la v2 no lo tiene; Básico se compra fijado a la v2 | I | `grid-versioning.int › 2 a 3 planes` |
| F82-41 | S1 del caso anterior | Se publica la v3 que agrega `qa.moderation` a Completo | S1 la obtiene al instante (máximo entre v1 y v3) | I | `… › agregado al instante` |
| F82-42 | Un borrador que quita `collab.edit` a Completo con 40 suscripciones pagas | `PRODUCT` intenta publicar | 403 `FORBIDDEN` (hace falta `grid.publish_removals`); el diff indica "40 suscripciones pagas conservan lo anterior hasta renovar"; `PLATFORM_OWNER` sí publica | I | `grid-publish.int › quitas solo dueño` |
| F82-43 | Un borrador que solo agrega `results.export.image` a Básico | `PRODUCT` publica | Se publica con `grid.publish` | I | `… › agregados producto` |
| F82-44 | `ai.generations` en ningún plan | Una organización Pro llama a la función | 402 `UPGRADE_REQUIRED` con `requiredPlan: null`; el modal dice "Esta función no está incluida en ningún plan" con "Habla con nosotros"; la fila no aparece en `/planes` | I, E | `entitlements.int › ningún plan` |
| F82-45 | `ai.generations` en ningún plan y una promoción activa que la da a Gratis | Se resuelve para una organización Gratis | La tiene con origen PROMOTION y vencimiento; una organización Pro sin la promoción no | I | `… › ningún plan + promo` |
| F82-46 | `ai.generations` en ningún plan y un beneficio a la organización X | Se resuelve para X y para Y | Solo X, con origen GRANT | I | `… › ningún plan + beneficio` |
| F82-47 | `results.export.xlsx` solo en Empresas (`HIDDEN`) y en Completo (`OFF_SALE`) | Gratis intenta exportar | 402 con `requiredPlan: null` (ningún plan `ON_SALE` la incluye) | U | `required-plan.spec › solo ocultos` |
| F82-48 | Básico y Pro `ON_SALE` con la feature solo en Pro | Gratis intenta usarla | `requiredPlan: "PRO"` | U | `… › mínimo a la venta` |
| F82-49 | Gratis y Completo `ON_SALE`, Empresas `HIDDEN`, Viejo `OFF_SALE` | Se pide `GET /api/public/plans?line=BUSINESS` y `/planes` | Solo Gratis y Completo, en orden; ninguna fila sin valor en esos dos planes salvo las *futuro* | I, E | `public-grid.int › solo a la venta` |
| F82-50 | Un borrador con la columna de Básico incompleta (falta `support.level`) | Se publica | 409 `GRID_INCOMPLETE` con la lista de celdas; "Completar con el valor nulo" las llena y el siguiente publicar funciona | I, E | `grid-publish.int › completitud` |
| F82-51 | Dos admins editan el borrador con `draftRevision` = 7: A cambia (Pro, `qa.moderation`) y B cambia (Básico, `collab.edit`) | B guarda después de A | B recibe 409 `DRAFT_CHANGED`; el front re-aplica su cambio sobre la revisión 8 sin conflicto y guarda la 9. Si los dos tocaron la misma celda, B la ve marcada para elegir | I, E | `grid-draft.int › concurrencia` |
| F82-52 | Una promoción con audiencia `planCodes=[COMPLETE]` (plan `OFF_SALE`) | Se activa | Las organizaciones con Completo la reciben; el formulario mostró "Completo no se vende: solo alcanza a quienes ya lo tienen"; el badge no aparece en `/planes` | I | `promotions.int › plan apagado` |
| F82-53 | Una promoción con un plan `DRAFT` en la audiencia | Se guarda | 400 con `audience.planCodes` marcado | U | `contracts › PromotionAudience` |
| F82-54 | Una promoción con audiencia Completo (`RETIRED`, sucesor Pro) | S3 migra a Pro en su renovación | S3 deja de recibir la promoción desde ese momento; la vista previa de audiencia ya lo anticipaba con la fecha | I (FakeClock) | `… › plan retirado` |

### F82.4 — Gestión de suscripciones de clientes

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F82-55 | 100.000 organizaciones | Se busca por email exacto, nombre parcial, CUIT, número `TRB-2027-000123` y referencia de Mercado Pago | Cada búsqueda trae el cliente correcto primero, máximo 20 resultados, p95 < 300 ms | I, NF | `customer-search.int` |
| F82-56 | `SUPPORT` | Abre la ficha de una organización tres veces en la misma hora | Una sola fila `CUSTOMER_VIEWED`; la ficha muestra tarjeta solo como marca y últimos 4 | I | `customer-detail.int › auditoría de lectura` |
| F82-57 | Una organización Básico con una promoción y una restricción | Se abre la pestaña Funciones | Cada celda muestra valor, origen y vencimiento, igual que `SimulateEntitlements` (G-45) | I, E | `customer-detail.int › funciones` |
| F82-58 | Cualquier acción | Se pide la vista previa sin motivo o con 9 caracteres | 400 `VALIDATION_ERROR` en `reason` | U | `contracts › AdminActionPreview` |
| F82-59 | Una vista previa | Se confirma a los 11 minutos | 410 `ADMIN_PREVIEW_EXPIRED` | I (FakeClock) | `admin-actions.int › vencida` |
| F82-60 | Dos admins con vista previa sobre la misma suscripción (`version` = 12): A extiende 10 días, B cambia de plan | A confirma, después B | A aplica; B recibe 409 `ADMIN_PREVIEW_STALE` con su vista previa recalculada sobre el nuevo fin de período | I | `admin-actions.int › concurrencia` |
| F82-61 | Una confirmación de cambio de plan prorrateado | Se envía dos veces con la misma `Idempotency-Key` (doble clic) | Un solo cobro, una sola factura, la misma respuesta | I | `… › idempotencia` |
| F82-62 | Básico mensual ARS 6.000,00 × 3 licencias, período 1-dic → 1-ene; el 11-dic `FINANCE` cambia a Pro (12.000,00) con `IMMEDIATE_PRORATED` | Confirma | La tabla mostró Hoy ARS 18.000,00 / Nuevo ARS 36.000,00 / Diferencia hoy **ARS 12.193,55** (monotributo, ejemplo 2 de la Fase 8); se cobra eso al medio guardado | I (FakeClock) | `admin-change-plan.int › prorrateado` |
| F82-63 | La misma suscripción | `FINANCE` cambia a Pro con `IMMEDIATE_NO_CHARGE` | Pro al instante, sin factura; la renovación del 1-ene cobra 36.000,00; `SUPPORT` haciendo lo mismo recibe 403 `FORBIDDEN` | I | `… › sin cargo` |
| F82-64 | Pro anual | `FINANCE` programa Básico con `AT_RENEWAL` | Queda un `pendingChange` y aplica en `currentPeriodEnd` (F8-48) | I | `… › al renovar` |
| F82-65 | Destinos `OFF_SALE`, `HIDDEN`, `RETIRED` y `DRAFT` | Se cambia de plan desde la consola | Los dos primeros funcionan; los dos últimos dan 409 `PLAN_NOT_AVAILABLE` | I | `… › destinos` |
| F82-66 | Una suscripción con fin de período 1-mar | `SUPPORT` extiende 15 días; después intenta 31 | Fin 16-mar, ancla 16, sin factura y aviso de renovación recalculado; los 31 días dan 403 `ADMIN_LIMIT_EXCEEDED` con `limit: 30`; `FINANCE` puede 90 | I | `admin-extend.int` |
| F82-67 | Una suscripción USD (Paddle) | Se extiende 10 días | Si el adapter declara `periodExtension`, se aplica por Paddle y la proyección local refleja el nuevo `next_billed_at` por webhook; si no, 409 `ACTION_NOT_SUPPORTED_BY_ENGINE` y el botón está deshabilitado | C, I | `billing-engine.contract › extensión` |
| F82-68 | Una organización Gratis | `SUPPORT` le regala Pro por 14 días | Se crea un beneficio equivalente a Pro (`planCode = PRO`, `source = MANUAL`) con fin a 14 días, que sigue los cambios de la columna de Pro mientras dure; al vencer aplica GD-3 (G-37) | I (FakeClock) | `admin-gift-plan.int` |
| F82-69 | Una suscripción Pro mensual de ARS 12.000,00 | `FINANCE` aplica un cupón de retención 20 % `REPEATING 3` | Las 3 renovaciones siguientes facturan 9.600,00 y la cuarta 12.000,00 | I (FakeClock) | `admin-discount.int` |
| F82-70 | Una suscripción `ACTIVE` | `SUPPORT` cancela al fin del período y después reactiva | `cancelAtPeriodEnd` pasa a `true` y vuelve a `false`; el cliente recibe los dos avisos | I | `admin-cancel.int › fin de período` |
| F82-71 | Una suscripción `PAST_DUE` con factura `OPEN` sin pagos y una sesión en vivo en curso | `FINANCE` cancela de inmediato | `EXPIRED` con `endedReason = ADMIN_TERMINATED`, factura `VOID`, vuelta a Gratis; la sesión en vivo sigue sin cortes | I | `admin-cancel.int › inmediata` |
| F82-72 | El caso de F8-33 (anual de 10 días, sin uso) | `FINANCE` reembolsa desde la consola | Mismo resultado que F8-33: nota de crédito, reembolso por el adapter, `REFUNDED`, nota de crédito fiscal al confirmarse | I | `admin-refund.int › dentro de política` |
| F82-73 | Un mensual pagado hace 20 días (fuera de política) | `FINANCE` reembolsa 50 % con `override: true` | Nota de crédito `REFUND` parcial, reembolso parcial, la suscripción sigue `ACTIVE`; sin `override`, 409 `REFUND_NOT_ALLOWED` | I | `… › excepción` |
| F82-74 | Un reembolso de ARS 600.000,00 con umbral ARS 500.000,00 | `FINANCE` confirma; después `PLATFORM_OWNER` | 403 `ADMIN_APPROVAL_REQUIRED` para `FINANCE`; el dueño lo ejecuta | I | `… › umbral` |
| F82-75 | Una factura de 40.000,00 con 30.000,00 ya acreditados | Se reembolsan 15.000,00; y en una pasarela sin `partialRefund`, un parcial | 409 `CREDIT_NOTE_EXCEEDS_INVOICE` con `remaining: 10.000,00`; 409 `ACTION_NOT_SUPPORTED_BY_ENGINE` | I | `… › límites` |
| F82-76 | Una suscripción `PAST_DUE` ARS con medio guardado (modo `AUTOMATIC_PAYMENTS`) | `FINANCE` reintenta el cobro el día 2 | Nuevo `paymentAttempt` con clave `{invoiceId}:manual:1`; si se aprueba, `ACTIVE` (F8-47); el calendario de reintentos de los días 3, 5 y 7 no se corre si falla. En Paddle o `PREAPPROVAL`: 409 `ACTION_NOT_SUPPORTED_BY_ENGINE` | I | `admin-retry.int` |
| F82-77 | Una factura Net-30 de 40.000,00 | `FINANCE` registra 25.000,00 (`TRF-1`) por la consola | La vista previa mostró Pendiente 40.000,00 → 15.000,00; resultado idéntico a F8-94; repetir `TRF-1` da 409 `DUPLICATE_PAYMENT_REFERENCE` | I | `admin-bank-transfer.int` |
| F82-78 | Un cambio de plan, una extensión, una cancelación y un reembolso hechos desde la consola | Se completan | El Admin del workspace recibe por cada uno un email y una notificación en la app, sin el motivo interno | I | `admin-notifications.int` |
| F82-79 | `SUPPORT`, `PRODUCT` y `FINANCE` | Llaman a reembolso, cambio de plan, extender 20 días y registrar transferencia | El resultado coincide con la tabla de permisos (✓ → 200; – → 403 `FORBIDDEN`) para las 12 combinaciones | I | `admin-permissions.int › matriz clientes` |

### F82.5 — Métricas

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F82-80 | ARS: 10 suscripciones Básico mensual de 6.000,00 × 1 licencia y 1 Pro anual × 3 licencias (lista 115.200,00, descuento por volumen 9.600,00 por licencia extra, cupón `LANZAMIENTO15` `ONCE`); USD: 4 Completo mensual de 12,00 | Se abre el panel | MRR ARS = 60.000,00 + (345.600,00 − 19.200,00) / 12 = **87.200,00** (el cupón `ONCE` no cuenta); MRR USD = **48,00**; nunca se suman entre monedas | U, I | `metrics.spec › mrr` |
| F82-81 | En marzo: 7 altas, 2 `EXPIRED` por falta de pago, 1 `REFUNDED`, y 3 `PAST_DUE` por ARS 30.000,00 al cierre | Se elige marzo | Altas 7, bajas 3 (2 falta de pago, 1 reembolso), netas +4, PAST_DUE 3 y ARS 30.000,00 en riesgo; las `INCOMPLETE` y las de Gratis no cuentan | I | `metrics.int › altas y bajas` |
| F82-82 | El job de foto diaria | Corre dos veces el mismo día | Una sola fila por (día, moneda, plan, período); la segunda corrida la reemplaza con los mismos valores | I | `metrics-snapshot.int › idempotente` |
| F82-83 | `SUPPORT` | Abre `/` o llama a `/api/admin/metrics/summary` | 403 `FORBIDDEN`; la UI lo lleva a `/customers` | I, E | `metrics.int › permisos` |

### F82.6 — Auditoría

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F82-84 | Cualquier comando confirmado | Termina | Una fila con actor, roles, acción, objetivo, organización, motivo, `before`/`after`, `requestId`, IP y user agent | I | `admin-audit.int › contenido` |
| F82-85 | Un comando rechazado (403, 409 o 400) | Termina | También queda una fila con `result` = `DENIED`, `CONFLICT` o `INVALID` | I | `… › rechazados` |
| F82-86 | El rol de la base de la app | Ejecuta `UPDATE` o `DELETE` sobre `adminAuditLog` | La base lo rechaza (trigger y falta de permiso) | I | `… › append-only` |
| F82-87 | La cadena de hash | Se altera una fila con un rol de mantenimiento y corre el job diario de verificación | Detecta la primera fila rota, la reporta con su id y dispara la alerta `admin.audit.chain_broken` | I | `admin-audit-chain.int` |
| F82-88 | La migración de un plan retirado en una renovación | Ocurre | Fila con actor `SYSTEM`, acción `SUBSCRIPTION_PLAN_MIGRATED` y la referencia al retiro | I | `… › acciones del sistema` |
| F82-89 | 5.000 filas | Se filtra por persona, acción y rango y se pagina | Resultados correctos con paginación por cursor; p95 < 500 ms | I, NF | `admin-audit.int › consulta` |
| F82-90 | `PLATFORM_OWNER` con step-up | Exporta a CSV | Se descarga el CSV con los filtros aplicados y queda la fila `AUDIT_EXPORTED`; `FINANCE` recibe 403 `FORBIDDEN` | I, E | `… › exportar` |

### F82.7 — Precios versionados (P-72 a P-75)

Se construye en O3a.

Mismo escenario base que F8.21 de la Fase 8: `price` Completo Business ARS mensual con versión vigente de 10.000,00, fechas de 2027.

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F82-91 | Un precio con 4 versiones (inicial `SUPERSEDED`, 10.000,00 `EFFECTIVE`, 11.000,00 `CANCELLED`, 12.000,00 `PROPOSED` por IPC) | `FINANCE` abre `/prices/[priceId]` | Ve el encabezado "Vigente: $ 10.000,00" y "Propuesto: $ 12.000,00"; el historial en orden inverso con los chips "Propuesto", "Cancelado", "Vigente" y "Reemplazado", origen "Ajuste por IPC" en la última con los valores del índice, y al expandir cada una su tabla de cambios de estado con persona o "Sistema" | E | `prices.e2e › historial` |
| F82-92 | Modo `MAKER_CHECKER` y las 85 suscripciones de F8-130 | `FINANCE` propone 12.000,00 desde el 1-abr el 10-mar con motivo "Ajuste de lista de abril" | El paso 2 del diálogo muestra Hoy $ 10.000,00 / Nuevo $ 12.000,00 / Diferencia +$ 2.000,00 por licencia; 80 alcanzadas y 5 en riesgo; MRR $ 785.000,00 → $ 942.000,00 (+$ 157.000,00); aplica del 9 abr al 8 may. Al confirmar queda `PROPOSED` y aparece en `/prices/pending` con badge 1. Un motivo de 5 caracteres: 400 | I, E | `prices.int › proponer con impacto` |
| F82-93 | `PRODUCT` y `SUPPORT` | Llaman a los 7 comandos `PRICE_*` | 403 `FORBIDDEN` en las 14 combinaciones; `FINANCE` y `PLATFORM_OWNER` pasan la autorización (el resultado depende del estado); los comandos piden step-up si la última verificación tiene más de 5 minutos | I | `admin-permissions.int › matriz precios` |
| F82-94 | La propuesta de F82-92 | Ana (`FINANCE`, la que la propuso) intenta aprobarla; Beto (`FINANCE`) la rechaza sin motivo y después con motivo | Ana: botones deshabilitados con el tooltip "Otra persona tiene que aprobar este cambio" y, por API, 403 `PRICE_SELF_APPROVAL`. Beto sin motivo: 400; con motivo: `REJECTED`, sale de la bandeja y el historial muestra a Beto y su motivo | I, E | `prices.int › aprobar y rechazar` |
| F82-95 | Dos personas con la vista previa de aprobar la misma propuesta (`price.version` = 7) | Confirman una después de la otra | La primera la deja `SCHEDULED`; la segunda recibe 409 `ADMIN_PREVIEW_STALE` con la vista previa nueva (ya no hay propuesta pendiente) | I | `prices.int › concurrencia` |
| F82-96 | Una versión de 12.000,00 `SCHEDULED` para el 1-abr con 85 avisos enviados | `FINANCE` la cancela el 20-mar desde la pantalla | La vista previa dice "Se van a enviar 85 avisos de cancelación"; al confirmar: `CANCELLED`, 85 `billing.price_change_cancelled` y la celda de la matriz vuelve a mostrar solo la vigente. El 1-abr el botón "Cancelar" no aparece y por API da 409 `PRICE_VERSION_ALREADY_EFFECTIVE` | I, E | `prices.int › cancelar programado` |
| F82-97 | El `price` ARS sin regla y uno USD | `FINANCE` crea una regla trimestral con paso $ 500,00 en el ARS; abre el USD | ARS: la periodicidad se muestra fija como "Trimestral" (sin selector, R82.45); la sección muestra ancla $ 10.000,00 en el último período publicado del IPC, "Última evaluación: —" y la próxima evaluación esperada (el próximo enero, abril, julio u octubre, D59); pasarla a `OFF` hace que el job no la evalúe aunque llegue un IPC. USD: la sección no aparece y el comando da 409 `PRICE_ADJUSTMENT_NOT_SUPPORTED` | I, E | `prices.int › regla de ajuste` |
| F82-98 | El adapter de INDEC caído y una regla trimestral activa | `FINANCE` carga a mano el IPC de marzo (1.048,6) en `/prices/index-values` | Queda con fuente "Manual"; la evaluación trimestral de abril, que usa el IPC de marzo, crea la propuesta de F8-127 reescrito (10.500,00) y aparece en `/prices/pending` con origen "Ajuste por IPC"; cargar dos veces el mismo período: 409 `PRICE_INDEX_VALUE_EXISTS` | I | `prices.int › IPC manual` |
| F82-99 | Una propuesta aprobada en la consola y activada por el job | Se consulta `/audit` y el historial del precio | En `adminAuditLog`: `PRICE_PROPOSE` y `PRICE_APPROVE` con el `staffUserId` de cada persona y `PRICE_VERSION_ACTIVATED` con actor `SYSTEM`; en `priceVersionStatusChange` las mismas 3 transiciones con los mismos actores (R82.36) | I | `admin-audit.int › precios` |

### F82.8 — Lanzamiento: lista de espera, Net-30, pilotos, modo de las reglas y métricas

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F82-111 | Completo `ON_SALE` con `checkoutMode = WAITLIST` (seed) | Una organización Gratis mira `/planes`, choca con un paywall y llama a `POST /api/billing/checkout` | `/planes` y el paywall muestran Completo con "Avisarme cuando pueda comprar" (`requiredPlan: "COMPLETE"`); el botón la anota en la lista de espera con país y moneda; el checkout da 409 `PLAN_NOT_AVAILABLE` | I, E | `plan-purchasability.int › lista de espera` |
| F82-112 | Completo en `SELF_SERVE` con el motor ARS habilitado y el USD no | Una organización de Argentina y una de Chile van al checkout | La de Argentina compra en ARS; la de Chile recibe la lista de espera con moneda USD (D45, D47) | I | `… › por moneda` |
| F82-113 | Completo en `WAITLIST` con 15 organizaciones en la lista ARS | `PLATFORM_OWNER` confirma `PLAN_SET_CHECKOUT_MODE` a `SELF_SERVE` | La vista previa muestra Hoy `WAITLIST` / Nuevo `SELF_SERVE` y "15 organizaciones van a recibir *Ya puedes comprar Completo*"; queda auditado; `PRODUCT` puede, `SUPPORT` recibe 403 `FORBIDDEN` (`plans.sale_status`) | I | `plans.int › modo de checkout` |
| F82-114 | `SUPPORT` y `FINANCE`, los dos con `entitlements.grants` | Otorgan `billing.bank_transfer` a una organización | `SUPPORT`: 403 `FORBIDDEN` (hace falta `billing.fiscal`, D49); `FINANCE`: se otorga con vigencia y queda auditado | I | `admin-permissions.int › Net-30` |
| F82-115 | 12 pilotos, 3 con aviso fundador enviado, D-AC sin registrar | `FINANCE` abre `/pilots` | Ve "12/50" y, por piloto, organización, fecha de ingreso, cupón, `founderNoticeSentAt` y `benefitEndsAt` vacío; "Extender fin del beneficio" está deshabilitado hasta que haya fecha; `SUPPORT` recibe 403 | E, I | `pilots.e2e › lista` |
| F82-116 | Una regla ARS trimestral en `DRY_RUN` | Llega un IPC nuevo y corre el job; después `FINANCE` la pasa a `ON` | En `DRY_RUN` queda la evaluación registrada (período, valor y monto que propondría) en la sección de la regla, sin crear versiones; en `ON`, la siguiente evaluación crea la propuesta | I, E | `prices.int › modo de la regla` |
| F82-117 | En el rango: 2 cuentas internas y 5 clientes `ACTIVE` en Completo ARS; lista de espera con 15 ARS y 5 USD; 30 pruebas terminadas, 9 que se anotaron en la lista y 6 que pagaron; 10 pilotos, 4 suscriptos con cupón fundador | Se abre el panel | MRR ARS solo de los 5 clientes, con y sin el cupón fundador; lista de espera 15 ARS / 5 USD; conversión de prueba a lista 30 % y a pago 20 %; pilotos convertidos 4 de 10; las internas no aparecen en ninguna métrica | I | `metrics.int › lanzamiento` |

### F82.9 — Preventa, entornos y sombra (iteraciones 4 a 6 del plan maestro)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F82-118 | Ola 1 abierta con 18 de 20 ventas no piloto; tope fiscal con 5.400.000,00 disponibles; carga de facturación externa del mes anterior | `FINANCE` corre `presale:quote` para una institución no piloto con 25 licencias; después `PRODUCT` corre lo mismo | La vista previa muestra "No piloto", "Quedan 2 lugares de 20 en la ola 1", la cobertura, el total con el 20 % del primer año, "Disponible del tope fiscal: $ 5.400.000,00" y la fecha de la última carga; al confirmar queda `QUOTED` con la `priceVersionId` del día y una fila en `adminAuditLog` con `surface = CLI`. `PRODUCT`: 403 `FORBIDDEN` (`presale.manage`) | I | `admin-cli.int › presupuesto de preventa` |
| F82-119 | El presupuesto `QUOTED` de F82-118 | Se corren `presale:mark-sent`, `presale:record-payment` y `presale:record-invoice` | Cada comando pide vista previa, motivo y TOTP y queda auditado; `mark-sent` registra `quoteSentAt` (y D-PV si es el primero); la venta pasa a `PAID` y a `INVOICED`; la vista previa de `record-invoice` muestra "Plan efectivo: Gratis → Completo hasta {fin de la cobertura}" y crea el beneficio `PREPAID` de G-58 | I | `… › preventa de punta a punta` |
| F82-120 | Tope fiscal de 30.000.000,00; en los últimos 12 meses, 15.000.000,00 de preventa, 6.000.000,00 del motor y 3.000.000,00 de facturación externa | `FINANCE` abre `/presale`; después carga desde la pantalla un tope de 34.000.000,00 que vale desde hoy | Antes: consumido 24.000.000,00 (80 %), disponible 6.000.000,00, chip "Tope fiscal al 80 %" en `/presale` y en O4 y un solo email a operación. La vista previa de la carga muestra Hoy 30.000.000,00 / Nuevo 34.000.000,00 / Diferencia +4.000.000,00 y pide step-up; después, disponible 10.000.000,00, sin chip, y el historial lista las dos cargas con monto, desde cuándo vale, motivo y persona | I, E | `presale.e2e › tope fiscal` |
| F82-121 | Sin carga de junio-2027 | `fiscal-turnover:record --month 2027-06 --amount 1.200.000,00 --source "Honorarios"`; después el mismo mes con 1.350.000,00; después un mes futuro y un monto negativo | La primera crea la entrada; la segunda muestra Hoy 1.200.000,00 / Nuevo 1.350.000,00 y reemplaza a la anterior en el cálculo del tope (las dos quedan en el historial y en `adminAuditLog`); las dos últimas: 400 `VALIDATION_ERROR` | I | `admin-cli.int › facturación externa` |
| F82-122 | Ninguna ola abierta; D-FB prevista 2-ago-2028 | El 14-jun-2027, `presale:wave-open --closes-at 2027-10-31 --deadline 2028-10-02`; después otro `presale:wave-open`; termina el 31-oct; el 2-nov, `presale:quote` | La vista previa muestra "Apertura: ahora (14-jun-2027)", el cierre, "Fecha límite de cobertura: 2-oct-2028 (D-FB prevista 2-ago-2028 + 2 meses)" y el tope de 20 ventas no piloto. El segundo `wave-open`: 409 `PRESALE_WAVE_ALREADY_OPEN`. El cierre del 31-oct lo hace el job con actor `SYSTEM`. El 2-nov: 409 `PRESALE_CLOSED` | I (FakeClock) | `admin-cli.int › olas` |
| F82-123 | Ola 2 abierta el 14-feb-2028 con cierre 31-mar-2028, fijado al abrirla con la D-LA prevista (17-abr-2028); un presupuesto del 18-mar | `launch:open` el 20-mar-2028 (D-LA antes de lo previsto) | La vista previa de `launch:open` avisa "Cierra la ola 2 ahora (estaba abierta hasta el 31-mar)"; al confirmar, la ola queda cerrada en ese instante y `presale:quote` da 409 `PRESALE_CLOSED`; el presupuesto del 18-mar se puede pagar hasta el 25-mar (validez de 7 días) | I (FakeClock) | `… › ola 2 y lanzamiento` |
| F82-124 | Un piloto con preventa, fecha límite 2-oct-2028 y D-FB 2-ago-2028; otro piloto sin compra con `couponCode.validUntil` 1-sep-2028 | `pilot:extend-benefit` del primero al 15-oct y después al 20-sep; del segundo, al 20-sep | Primero, 15-oct: 409 `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE`, sin cambios. 20-sep: la vista previa dice "La cobertura paga empieza el 20-sep-2028"; `coverageStartsAt` = 20-sep y `presale:activate-coverage` reprogramado. Segundo: `validUntil` = 20-oct-2028 (P-89) | I | `… › extender piloto con preventa` |
| F82-125 | Venta no piloto `INVOICED` con su beneficio `PREPAID`; `checkoutOpenedAt` null | `presale:refund` con la nota de crédito C manual; al día siguiente corre `presale:extend-pending-coverage` | La venta pasa a `REFUNDED`; el beneficio queda con `endsAt` = ese instante y `endedReason = REVOKED`; la organización vuelve a Gratis (G-63); el job no la extiende ni encola `billing.prepaid_coverage_extended` (H6-04) | I | `… › reembolso revoca` |
| F82-126 | 3 ventas no piloto: 2 `INVOICED` y 1 `IMPORTED` | `presale:import --pending` dos veces | La vista previa de la primera corrida lista las 2 ventas por importar; al confirmar crea 2 suscripciones y 2 facturas `PREPAID_IMPORT`, una transacción por venta. La segunda corrida dice "No hay ventas para importar" y no cambia nada | I | `… › importación en lote` |
| F82-127 | Completo `RETIRED` con sucesor Pro y `retirementEffectiveAt` 1-ago-2028; un piloto con preventa y `coverageStartsAt` 2-ago-2028 | Corre `presale:activate-coverage` el 2-ago | Crea la suscripción a Completo sin pasar por `PlanPurchasability` (no hay 409 `PLAN_NOT_AVAILABLE`, R82.42), con `gridVersionId` = la versión de la venta, y cierra el beneficio de piloto con `endedReason = REPLACED`. En su primera renovación (2-ago-2029) migra a Pro (R82.17) | I (FakeClock) | `… › activación con plan retirado` |
| F82-128 | En `/presale`: una venta `QUOTED`, una `INVOICED` y una `IMPORTED` de 25 licencias por 2.400.000,00 con cobertura 1-jul-2027 → 1-jul-2028 (366 días) y dos extensiones de 30 días | `FINANCE` abre `/presale`; `SUPPORT` también | `FINANCE` ve las ventas por estado con organización, piloto sí/no, ola, licencias, total, cobertura y factura, sin botones de cambio; el total facturado del mes; las olas con su fecha límite y "18/20"; "Días de cobertura regalados: 60 · $ 393.442,62" (2.400.000,00 × 60 ÷ 366, HALF_UP); y los dos jobs de la preventa con última y próxima corrida. `SUPPORT` no ve la sección y la API da 403 `FORBIDDEN` | E, I | `presale.e2e › pantalla` |
| F82-129 | 12 pilotos, 3 con preventa (1 `PAID` y 2 `INVOICED`), D-AC sin registrar | `FINANCE` abre `/pilots` | La columna "Preventa" dice "Sí" con el estado de la venta y el inicio de la cobertura vacío en los 3, y "No" en los otros 9; el filtro "Con preventa" deja 3 filas | E | `pilots.e2e › preventa` |
| F82-130 | 3 suscripciones importadas `ACTIVE`, ninguna factura `ENGINE` y 2 cuentas internas | Se abre el panel de métricas | MRR ARS = 0,00; "Primer cobro del motor (D-PC): sin registrar"; las importadas aparecen aparte como "Preventa: 3" con su monto anual y no cuentan en altas, conversión ni "suscripciones pagas" (R82.43) | I | `metrics.int › preventa fuera del MRR` |
| F82-131 | Staging, `shadow` y producción con `TRIBU_ENV_BANNER` = "STAGING" amarillo, "SOMBRA" violeta y vacío | Se abre la consola y se corre la CLI en cada uno; una persona de staff de producción intenta entrar a la consola de `shadow` con su email, contraseña y TOTP | La banda fija muestra "STAGING" o "SOMBRA" con su color y no aparece en producción; el prompt de la CLI lleva el entorno; el ingreso en `shadow` falla igual que con una contraseña incorrecta, porque ese usuario no existe ahí, y `shadow:sync` no copió ninguna tabla de staff | I, E | `admin-env.int › banda y credenciales` |
| F82-132 | `TRIBU_SHADOW_TOOLS_ENABLED` en `false` (producción y staging) y en `true` (`shadow`) | Se corren `shadow:seed-subscriptions` y `shadow:record-sample` | Con `false`: "No disponible en este entorno", código de salida distinto de 0 y sin efecto (los comandos no están registrados: la vista previa responde 404 `NOT_FOUND`). Con `true` funcionan. El test de Arquitectura confirma que ningún módulo lee el nombre del entorno | I, U (script) | `admin-cli.int › herramientas de sombra` |
| F82-133 | En `shadow`: 10 pilotos (3 con preventa), 2 ventas no piloto `INVOICED` con fin dentro de 20 días y la mezcla configurada en 60 % mensual | `shadow:seed-subscriptions` dos veces | La primera crea 7 suscripciones a Completo con cupón fundador (4 mensuales y 3 anuales: 60 % de 7 = 4,2 → 4), deja a los 3 pilotos con preventa con `coverageStartsAt` y la activación agendada, e importa las 2 no piloto con `presale:import --pending`, de modo que el job de D72 y la renovación corren sobre ellas (H6-08). La segunda no crea nada | I | `shadow.int › seed` |
| F82-134 | Ventana de la sombra con 3 semanas seguidas sin diferencias en la muestra | `shadow:record-sample` de una factura de 10.500,00 con `--expected-total 10.500,00`, y de otra de 10.000,00 con `--expected-total 9.800,00` | La primera queda "Coincide"; la segunda registra la diferencia de 200,00 en `shadowSample` y el contador de semanas seguidas sin diferencias vuelve a 0. El reporte de la sombra muestra ese contador, los días seguidos de invariantes y "Suscripciones `PREPAID_IMPORT` en `PAST_DUE`: 0" | I | `shadow.int › muestra manual` |
| F82-135 | `PRICE_ADJUSTMENT_RULE_UPSERT` con `periodicity: 'MONTHLY'` | Se pide la vista previa por API | 400 `VALIDATION_ERROR` en `periodicity`; en la pantalla del precio la periodicidad es fija, "Trimestral", sin selector (R82.45) | C, E | `contracts › PriceAdjustmentRuleParams` |
| F82-136 | Un checkout con `planCode = "NO_EXISTE"` y otro con `BASIC` en `DRAFT` | `POST /api/billing/checkout` | El primero: 400 `VALIDATION_ERROR` con `issues[].path = planCode`; el segundo: 409 `PLAN_NOT_AVAILABLE` (R82.15, D74, F8-139) | I | `plan-purchasability.int › desconocido y no comprable` |

## Patrones de diseño

- **Command** (`AdminCommand<TParams, TPreview>`): cada acción (cambiar de plan, extender, reembolsar, cambiar el estado de venta, retirar, publicar la grilla…) es una clase con `permission`, `sensitive`, `preview(params)` y `execute(params, ctx)`. Un `AdminCommandRegistry` las indexa por `type`. Sumar una acción nueva es sumar un comando, sin tocar controllers.
- **Template Method** en `AdminCommandExecutor`: autorizar (permiso y límites) → validar con zod → `preview` → guardar `adminActionPreview` con la versión del objeto → (confirm) step-up si es sensible → revalidar versión → `execute` en transacción → auditar → publicar eventos → notificar. Ningún comando puede saltear un paso.
- **State**: `PlanSaleStatus` con transiciones explícitas (`putOnSale`, `hide`, `takeOffSale`, `retire(successor, effectiveAt)`) que validan invariantes (R82.13 a R82.18). `Subscription` (Fase 8) suma `extendPeriod`, `terminateNow` y `migrateToSuccessor`.
- **Specification**: `PlanPurchasability` (¿se puede comprar este plan con este contexto: estado, modo de checkout, link, cupón?) y `PlanReadiness` (¿está listo para vender?). Las usan el checkout de la Fase 8, `/planes` y la consola.
- **Policy**: `AdminPermissionPolicy` (rol → permisos, con límites por rol) y `RefundOverridePolicy` (umbral por moneda); puras, devuelven `Allowed | Denied(reason)`.
- **Strategy por capacidad del motor**: `BillingEngine.capabilities` (`periodExtension`, `manualRetry`, `partialRefund`, `immediateTermination`) decide si un comando está disponible; la UI lee las mismas capacidades.
- **Facade de lectura** (`CustomerOverviewQuery`): arma la ficha del cliente llamando a los use cases públicos de `billing`, `entitlements` e `identity`; `backoffice` nunca importa el dominio de otro módulo (regla de dependency-cruiser).
- **Composite** sobre la grilla para reestructuraciones: `PlanRestructuring` agrupa cambios de columnas, estados y migraciones y se publica como una unidad con la versión (Memento de la 8.1).
- **Observer por outbox**: `PlanSaleStatusChanged`, `PlanRetirementScheduled`, `SubscriptionChangedByAdmin` disparan la revalidación de `/planes`, la invalidación del cache de entitlements y los avisos al cliente.
- **Hash chain** (no es GoF): integridad verificable de la auditoría.

## Contratos (`packages/contracts/src/admin/*`)

```ts
export const AdminRole = z.enum(['PLATFORM_OWNER', 'PRODUCT', 'FINANCE', 'SUPPORT'])
export const AdminPermission = z.enum([
  'customers.read', 'subscriptions.cancel', 'subscriptions.extend', 'subscriptions.change_plan', 'subscriptions.terminate',
  'billing.refund', 'billing.retry_charge', 'billing.register_payment', 'billing.discounts', 'billing.fiscal',
  'entitlements.grants', 'entitlements.restrictions', 'pilots.manage', 'presale.manage', 'operations.manage', 'plans.manage', 'prices.propose', 'prices.approve', 'prices.adjustment_rules', 'plans.sale_status', 'plans.restructure',
  'grid.edit', 'grid.publish', 'grid.publish_removals', 'promotions.manage', 'education.review',
  'metrics.read', 'audit.read', 'audit.export', 'staff.manage',
])
export const ROLE_PERMISSIONS: Record<z.infer<typeof AdminRole>, readonly z.infer<typeof AdminPermission>[]> = { /* tabla de la sección (a) */ }
export const SENSITIVE_PERMISSIONS = ['subscriptions.change_plan', 'subscriptions.terminate', 'billing.refund', 'billing.fiscal', 'prices.propose', 'prices.approve', 'prices.adjustment_rules', 'plans.sale_status', 'plans.restructure', 'grid.publish', 'grid.publish_removals', 'pilots.manage', 'presale.manage', 'operations.manage', 'audit.export', 'staff.manage'] as const
export const ROLE_LIMITS = { extendDays: { PLATFORM_OWNER: null, FINANCE: 90, SUPPORT: 30 }, grantDays: { PLATFORM_OWNER: null, FINANCE: null, SUPPORT: 30 } } as const

export const PlanCode = z.string().regex(/^[A-Z][A-Z0-9_]{1,29}$/)
export const PlanKind = z.enum(['FREE', 'PAID'])
export const PlanSaleStatus = z.enum(['DRAFT', 'ON_SALE', 'HIDDEN', 'OFF_SALE', 'RETIRED'])
export const CheckoutMode = z.enum(['SELF_SERVE', 'CONTACT_SALES', 'WAITLIST'])
export const PlanLine = z.enum(['BUSINESS', 'EDUCATION'])

export const AdminPlanDto = z.object({
  code: PlanCode, kind: PlanKind, name: LocalizedTextSchema, description: LocalizedTextSchema.nullable(),
  sortOrder: z.number().int(), saleStatus: PlanSaleStatus, checkoutMode: CheckoutMode, offeredLines: z.array(PlanLine).min(1),
  highlighted: z.boolean(), successorPlanCode: PlanCode.nullable(), retirementEffectiveAt: z.string().datetime().nullable(),
  version: z.number().int(), liveSubscriptions: z.array(z.object({ currency: z.enum(['ARS', 'USD']), interval: z.enum(['MONTH', 'YEAR']), count: z.number().int() })),
})
export const CreatePlanRequest = z.object({ code: PlanCode, name: LocalizedTextSchema, description: LocalizedTextSchema.nullable(), offeredLines: z.array(PlanLine).min(1), checkoutMode: CheckoutMode, highlighted: z.boolean().default(false), copyColumnFrom: PlanCode.nullable() })
export const UpdatePlanRequest = z.object({ name: LocalizedTextSchema.optional(), description: LocalizedTextSchema.nullable().optional(), offeredLines: z.array(PlanLine).min(1).optional(), checkoutMode: CheckoutMode.optional(), highlighted: z.boolean().optional(), version: z.number().int() }).strict()
export const ReorderPlansRequest = z.object({ codes: z.array(PlanCode).min(1) })
export const ProposePriceParams = z.object({ priceId: z.string().uuid(), unitAmount: MoneyDto, perExtraSeatDiscount: MoneyDto, effectiveFrom: z.string().date(), expectedPriceRowVersion: z.number().int() })
export const PriceAdjustmentRuleParams = z.object({ priceId: z.string().uuid(), periodicity: z.literal('QUARTERLY'), roundingStep: MoneyDto, mode: z.enum(['OFF', 'DRY_RUN', 'ON']) })
export const PresaleWaveOpenParams = z.object({ closesAt: z.string().date(), coverageStartDeadline: z.string().date(), nonPilotSalesLimit: z.number().int().min(1).default(20) })
export const PresaleWaveCloseParams = z.object({ waveId: z.string().uuid() })
export const PresaleSetFiscalCapParams = z.object({ amount: MoneyDto, validFrom: z.string().date() })
export const FiscalTurnoverRecordParams = z.object({ month: z.string().regex(/^\d{4}-(0[1-9]|1[0-2])$/), amount: MoneyDto, source: z.string().trim().min(3).max(120) })
export const ShadowRecordSampleParams = z.object({ invoiceId: z.string().uuid(), expectedTotal: MoneyDto, notes: z.string().max(500).nullable() })
export const PresaleFiscalCapDto = z.object({ current: MoneyDto, consumed: z.object({ presale: MoneyDto, engine: MoneyDto, external: MoneyDto }), openQuotes: MoneyDto, available: MoneyDto, alertReached: z.boolean(), lastTurnoverMonth: z.string().nullable(), history: z.array(z.object({ amount: MoneyDto, validFrom: z.string().date(), reason: z.string(), createdBy: z.string().email() })) })
export const PresaleOverviewDto = z.object({ salesByStatus: z.array(z.object({ status: z.enum(['QUOTED', 'PAID', 'INVOICED', 'IMPORTED', 'REFUNDED']), count: z.number().int(), total: MoneyDto })), invoicedThisMonth: MoneyDto, fiscalCap: PresaleFiscalCapDto, waves: z.array(z.object({ id: z.string().uuid(), number: z.number().int(), opensAt: z.string().datetime(), closesAt: z.string().datetime(), coverageStartDeadline: z.string().date(), nonPilotSales: z.number().int(), nonPilotSalesLimit: z.number().int(), status: z.enum(['OPEN', 'CLOSED']) })), giftedCoverage: z.object({ days: z.number().int(), value: MoneyDto }) })
export const PriceVersionStatus = z.enum(['PROPOSED', 'SCHEDULED', 'EFFECTIVE', 'SUPERSEDED', 'REJECTED', 'WITHDRAWN', 'EXPIRED', 'CANCELLED'])
export const PriceChangeImpactDto = z.object({ currency: z.enum(['ARS', 'USD']), affectedActive: z.number().int(), affectedPastDue: z.number().int(), currentMrr: MoneyDto, proposedMrr: MoneyDto, mrrDifference: MoneyDto, currentMrrAtRisk: MoneyDto, proposedMrrAtRisk: MoneyDto, firstApplicationOn: z.string().date().nullable(), lastApplicationOn: z.string().date().nullable(), applicationsByMonth: z.array(z.object({ month: z.string(), subscriptions: z.number().int() })) })
export const PlanAccessLinkRequest = z.object({ planCode: PlanCode, label: z.string().min(1).max(80), line: PlanLine, expiresAt: z.string().datetime().nullable(), maxUses: z.number().int().min(1).nullable() })

const Reason = z.string().trim().min(10).max(500)
export const AdminActionParams = z.discriminatedUnion('type', [
  z.object({ type: z.literal('PLAN_SET_SALE_STATUS'), planCode: PlanCode, saleStatus: z.enum(['ON_SALE', 'HIDDEN', 'OFF_SALE']) }),
  z.object({ type: z.literal('PLAN_SET_CHECKOUT_MODE'), planCode: PlanCode, checkoutMode: CheckoutMode }),
  z.object({ type: z.literal('PILOT_ENROLL'), organizationId: z.string().uuid(), invitedBy: z.string().max(80) }),
  z.object({ type: z.literal('PILOT_SEND_FOUNDER_NOTICE'), organizationIds: z.array(z.string().uuid()).min(1) }),
  z.object({ type: z.literal('PILOT_EXTEND_BENEFIT'), organizationId: z.string().uuid(), benefitEndsAt: z.string().datetime() }),
  z.object({ type: z.literal('LAUNCH_OPEN') }),
  z.object({ type: z.literal('CHECKOUT_OPEN_ARS') }),
  z.object({ type: z.literal('SUBSCRIPTION_CREATE_INTERNAL'), organizationId: z.string().uuid(), planCode: PlanCode, interval: z.enum(['MONTH', 'YEAR']), seats: z.number().int().min(1) }),
  z.object({ type: z.literal('PLAN_RETIRE'), planCode: PlanCode, successorPlanCode: PlanCode, effectiveAt: z.string().datetime() }),
  z.object({ type: z.literal('PRICE_PROPOSE'), price: ProposePriceParams }),
  z.object({ type: z.literal('PRICE_APPROVE'), priceVersionId: z.string().uuid() }),
  z.object({ type: z.literal('PRICE_REJECT'), priceVersionId: z.string().uuid() }),
  z.object({ type: z.literal('PRICE_WITHDRAW'), priceVersionId: z.string().uuid() }),
  z.object({ type: z.literal('PRICE_CANCEL_SCHEDULED'), priceVersionId: z.string().uuid() }),
  z.object({ type: z.literal('PRICE_ADJUSTMENT_RULE_UPSERT'), rule: PriceAdjustmentRuleParams }),
  z.object({ type: z.literal('PRICE_INDEX_VALUE_RECORD'), indexCode: z.literal('IPC_NATIONAL'), period: z.string().regex(/^\d{4}-\d{2}$/), value: z.string().regex(/^\d+(\.\d{1,4})?$/), publishedOn: z.string().date() }),
  z.object({ type: z.literal('PLAN_RESTRUCTURE'), mode: z.enum(['SPLIT', 'MERGE']), sourcePlanCodes: z.array(PlanCode).min(1), targetPlanCodes: z.array(PlanCode).min(1), existingSubscriptions: z.discriminatedUnion('policy', [z.object({ policy: z.literal('KEEP_FOREVER') }), z.object({ policy: z.literal('MIGRATE_AT_RENEWAL'), successorPlanCode: PlanCode, effectiveAt: z.string().datetime() })]), draftRevision: z.number().int() }),
  z.object({ type: z.literal('GRID_PUBLISH'), note: z.string().min(1).max(500), draftRevision: z.number().int() }),
  z.object({ type: z.literal('SUBSCRIPTION_CHANGE_PLAN'), subscriptionId: z.string().uuid(), targetPlanCode: PlanCode, interval: z.enum(['MONTH', 'YEAR']).optional(), mode: z.enum(['IMMEDIATE_PRORATED', 'IMMEDIATE_NO_CHARGE', 'AT_RENEWAL']) }),
  z.object({ type: z.literal('SUBSCRIPTION_EXTEND'), subscriptionId: z.string().uuid(), days: z.number().int().min(1).max(365) }),
  z.object({ type: z.literal('ORGANIZATION_GIFT_PLAN'), organizationId: z.string().uuid(), planCode: PlanCode, days: z.number().int().min(1).max(365) }),
  z.object({ type: z.literal('SUBSCRIPTION_APPLY_DISCOUNT'), subscriptionId: z.string().uuid(), couponId: z.string().uuid() }),
  z.object({ type: z.literal('SUBSCRIPTION_CANCEL'), subscriptionId: z.string().uuid(), when: z.enum(['PERIOD_END', 'NOW']), proratedRefund: z.boolean().default(false) }),
  z.object({ type: z.literal('SUBSCRIPTION_REACTIVATE'), subscriptionId: z.string().uuid() }),
  z.object({ type: z.literal('INVOICE_REFUND'), invoiceId: z.string().uuid(), amount: MoneyDto, override: z.boolean().default(false) }),
  z.object({ type: z.literal('INVOICE_RETRY_CHARGE'), invoiceId: z.string().uuid() }),
  z.object({ type: z.literal('INVOICE_REGISTER_TRANSFER'), invoiceId: z.string().uuid(), bankReference: z.string().min(1).max(60), amount: MoneyDto, receivedOn: z.string().date() }),
])
export const AdminActionPreviewRequest = z.object({ params: AdminActionParams, reason: Reason })
export const ChangeRow = z.object({ label: z.string(), today: z.string().nullable(), next: z.string().nullable(), difference: z.string().nullable(), emphasis: z.enum(['NONE', 'MONEY', 'LOSS', 'GAIN']).default('NONE') })
export const AdminActionPreviewDto = z.object({
  previewToken: z.string(), expiresAt: z.string().datetime(), sensitive: z.boolean(), stepUpRequired: z.boolean(),
  rows: z.array(ChangeRow), warnings: z.array(z.string()),
  impact: z.object({ subscriptions: z.array(z.object({ currency: z.enum(['ARS', 'USD']), interval: z.enum(['MONTH', 'YEAR']), count: z.number().int(), mrrDelta: MoneyDto })), featuresLost: z.array(z.string()), featuresGained: z.array(z.string()), firstMigrationAt: z.string().datetime().nullable(), lastMigrationAt: z.string().datetime().nullable() }).nullable(),
})
export const AdminActionConfirmRequest = z.object({ previewToken: z.string() })
export const AdminActionResultDto = z.object({ auditEntryId: z.string().uuid(), result: z.record(z.unknown()) })

export const CustomerSearchQuery = z.object({ q: z.string().trim().min(2).max(120) })
export const CustomerSearchResultDto = z.object({ items: z.array(z.object({ organizationId: z.string().uuid(), name: z.string(), ownerEmail: z.string().email(), planCode: PlanCode, planName: z.string(), status: z.string(), country: z.string().length(2).nullable(), mrr: MoneyDto.nullable() })).max(20) })
export const EngineCapabilitiesDto = z.object({ periodExtension: z.boolean(), manualRetry: z.boolean(), partialRefund: z.boolean(), immediateTermination: z.boolean() })
export const CustomerOverviewDto = z.object({ organization: z.object({ id: z.string().uuid(), name: z.string(), createdAt: z.string().datetime(), line: PlanLine, billingCountry: z.string().length(2).nullable(), membersCount: z.number().int() }), subscription: z.object({ id: z.string().uuid(), planCode: PlanCode, status: z.string(), interval: z.enum(['MONTH', 'YEAR']), currency: z.enum(['ARS', 'USD']), seats: z.number().int(), assignedSeats: z.number().int(), currentPeriodStart: z.string().datetime(), currentPeriodEnd: z.string().datetime(), cancelAtPeriodEnd: z.boolean(), gridVersion: z.number().int(), engine: z.enum(['IN_HOUSE', 'PADDLE']), gatewayId: z.string(), paymentMethod: z.object({ brand: z.string(), last4: z.string().length(4) }).nullable(), renewalNotice: MoneyDto.nullable(), pendingChanges: z.array(z.object({ kind: z.string(), effectiveAt: z.string().datetime() })), capabilities: EngineCapabilitiesDto, version: z.number().int() }).nullable(), balance: z.array(MoneyDto) })

export const MetricsSummaryQuery = z.object({ from: z.string().date(), to: z.string().date(), line: PlanLine.optional() })
export const LaunchMetricsDto = z.object({ waitlist: z.array(z.object({ currency: z.enum(['ARS', 'USD']), count: z.number().int() })), endedTrials: z.number().int(), trialsToWaitlist: z.number().int(), trialsToPaid: z.number().int(), pilotsEnrolled: z.number().int(), pilotsConverted: z.number().int(), arsMrrWithoutFounderCoupon: MoneyDto })
export const MetricsSummaryDto = z.object({ launch: LaunchMetricsDto, byCurrency: z.array(z.object({ currency: z.enum(['ARS', 'USD']), mrr: MoneyDto, mrrAtFrom: MoneyDto, mrrAtRisk: MoneyDto, pastDueCount: z.number().int(), byPlan: z.array(z.object({ planCode: PlanCode, mrr: MoneyDto, active: z.number().int() })) })), newSubscriptions: z.number().int(), churned: z.object({ total: z.number().int(), paymentFailed: z.number().int(), refunded: z.number().int(), canceled: z.number().int(), adminTerminated: z.number().int() }) })

export const AdminSurface = z.enum(['CLI', 'WEB', 'JOB'])
export const AuditQuery = z.object({ actorId: z.string().uuid().optional(), surface: AdminSurface.optional(), action: z.string().optional(), targetType: z.string().optional(), organizationId: z.string().uuid().optional(), from: z.string().datetime().optional(), to: z.string().datetime().optional(), cursor: z.string().optional(), limit: z.number().int().min(1).max(200).default(50) })
export const AuditEntryDto = z.object({ id: z.string().uuid(), occurredAt: z.string().datetime(), actor: z.object({ kind: z.enum(['STAFF', 'SYSTEM']), id: z.string().uuid().nullable(), email: z.string().email().nullable(), roles: z.array(AdminRole) }), surface: AdminSurface, action: z.string(), targetType: z.string(), targetId: z.string(), organizationId: z.string().uuid().nullable(), reason: z.string().nullable(), result: z.enum(['OK', 'DENIED', 'CONFLICT', 'INVALID', 'FAILED']), before: z.unknown().nullable(), after: z.unknown().nullable() })

export const StaffDto = z.object({ id: z.string().uuid(), email: z.string().email(), name: z.string(), roles: z.array(AdminRole).min(1), status: z.enum(['INVITED', 'ACTIVE', 'DISABLED']), twoFactorEnabled: z.boolean(), lastSignInAt: z.string().datetime().nullable() })
export const InviteStaffRequest = z.object({ email: z.string().email(), name: z.string().min(1).max(80), roles: z.array(AdminRole).min(1) })
export const TotpCode = z.string().regex(/^\d{6}$/)
export const RecoveryCode = z.string().regex(/^[a-z0-9]{5}-[a-z0-9]{5}$/)
export const VerifySecondFactorRequest = z.union([z.object({ code: TotpCode }), z.object({ recoveryCode: RecoveryCode })])
```

Cambios a contratos de otras fases (detalle en [[#Cambios a otros documentos]]): `PlanCatalogDto.plans[].code`, `CheckoutRequest.planCode` y `UpgradeRequiredError.requiredPlan` pasan de `z.enum([...])` a `PlanCode` (este último `.nullable()`); `CheckoutRequest += accessToken: z.string().optional()`; `PromotionAudience.planCodes` valida contra planes no `DRAFT`.

Puerto nuevo (`backoffice/application/ports`):

```ts
export interface StaffIdentityProvider {
  signIn(email: string, password: string, ctx: RequestContext): Promise<StaffSignInResult>
  verifySecondFactor(sessionId: string, factor: { code: string } | { recoveryCode: string }): Promise<void>
  startTotpEnrollment(staffUserId: string): Promise<{ otpauthUri: string }>
  confirmTotpEnrollment(staffUserId: string, code: string): Promise<{ recoveryCodes: string[] }>
  stepUp(sessionId: string, code: string): Promise<void>
  resolveSession(cookie: string): Promise<StaffSession | null>
  revokeAllSessions(staffUserId: string): Promise<void>
}
```

Adapters: `BetterAuthStaffIdentityProvider` (segunda instancia, plugin `twoFactor`) y `FakeStaffIdentityProvider` para tests, con suite de contrato `staffIdentityProviderContract`.

Ampliación de `BillingEngine` (Fase 8):

```ts
readonly capabilities: { periodExtension: boolean; manualRetry: boolean; partialRefund: boolean; immediateTermination: boolean }
changePlan(request: PlanChangeRequest & { prorationDate: Instant; mode: 'IMMEDIATE_PRORATED' | 'IMMEDIATE_NO_CHARGE' | 'AT_RENEWAL' }): Promise<PlanChangeResult>
extendPeriod(subscriptionId: SubscriptionId, days: number): Promise<void>
terminateNow(subscriptionId: SubscriptionId, reason: EndedReason): Promise<void>
retryCharge(invoiceId: InvoiceId, attemptKey: string): Promise<{ attemptId: string }>
refund(request: { invoiceId: InvoiceId; amount: Money; override: boolean }): Promise<CreditNote>
schedulePlanMigration(subscriptionId: SubscriptionId, target: { planCode: PlanCode; priceId: string }, effectiveAt: Instant): Promise<void>
```

En `PaddleBillingEngine`, `extendPeriod` y `schedulePlanMigration` se apoyan en actualizar la suscripción de Paddle (`next_billed_at` y cambio de ítems sin prorrateo para el próximo período). **A verificar en el spike de Paddle**; si no se puede, la capacidad queda en `false` y la consola lo muestra deshabilitado (F82-67).

## Schema Drizzle (migración `0008b_admin_console`)

Tablas nuevas, en `apps/api/src/modules/backoffice/infrastructure/schema.ts`:

```ts
export const staffUser = pgTable('staff_user', {
  id: uuid('id').primaryKey(),
  email: citext('email').notNull().unique(),
  name: varchar('name', { length: 80 }).notNull(),
  status: varchar('status', { length: 8 }).notNull(),
  emailVerified: boolean('email_verified').notNull().default(false),
  createdAt: timestamp('created_at', { withTimezone: true }).notNull(),
  disabledAt: timestamp('disabled_at', { withTimezone: true }),
  lastSignInAt: timestamp('last_sign_in_at', { withTimezone: true }),
})

export const staffRoleAssignment = pgTable('staff_role_assignment', {
  staffUserId: uuid('staff_user_id').notNull().references(() => staffUser.id, { onDelete: 'cascade' }),
  role: varchar('role', { length: 16 }).notNull(),
  grantedBy: uuid('granted_by').references(() => staffUser.id),
  grantedAt: timestamp('granted_at', { withTimezone: true }).notNull(),
}, (t) => [primaryKey({ columns: [t.staffUserId, t.role] })])

export const staffAccount = pgTable('staff_account', {
  id: uuid('id').primaryKey(),
  staffUserId: uuid('staff_user_id').notNull().references(() => staffUser.id, { onDelete: 'cascade' }),
  providerId: varchar('provider_id', { length: 20 }).notNull(),
  passwordHash: text('password_hash'),
  createdAt: timestamp('created_at', { withTimezone: true }).notNull(),
})

export const staffSession = pgTable('staff_session', {
  id: uuid('id').primaryKey(),
  staffUserId: uuid('staff_user_id').notNull().references(() => staffUser.id, { onDelete: 'cascade' }),
  tokenHash: varchar('token_hash', { length: 64 }).notNull().unique(),
  createdAt: timestamp('created_at', { withTimezone: true }).notNull(),
  absoluteExpiresAt: timestamp('absolute_expires_at', { withTimezone: true }).notNull(),
  lastSeenAt: timestamp('last_seen_at', { withTimezone: true }).notNull(),
  secondFactorVerifiedAt: timestamp('second_factor_verified_at', { withTimezone: true }),
  revokedAt: timestamp('revoked_at', { withTimezone: true }),
  ip: inet('ip'),
  userAgent: varchar('user_agent', { length: 300 }),
})

export const staffTwoFactor = pgTable('staff_two_factor', {
  staffUserId: uuid('staff_user_id').primaryKey().references(() => staffUser.id, { onDelete: 'cascade' }),
  secretEncrypted: text('secret_encrypted').notNull(),
  enabledAt: timestamp('enabled_at', { withTimezone: true }),
  lastUsedStep: bigint('last_used_step', { mode: 'bigint' }),
})

export const staffRecoveryCode = pgTable('staff_recovery_code', {
  id: uuid('id').primaryKey(),
  staffUserId: uuid('staff_user_id').notNull().references(() => staffUser.id, { onDelete: 'cascade' }),
  codeHash: varchar('code_hash', { length: 100 }).notNull(),
  usedAt: timestamp('used_at', { withTimezone: true }),
})

export const staffInvitation = pgTable('staff_invitation', {
  id: uuid('id').primaryKey(),
  email: citext('email').notNull(),
  roles: text('roles').array().notNull(),
  tokenHash: varchar('token_hash', { length: 64 }).notNull().unique(),
  invitedBy: uuid('invited_by').references(() => staffUser.id),
  expiresAt: timestamp('expires_at', { withTimezone: true }).notNull(),
  acceptedAt: timestamp('accepted_at', { withTimezone: true }),
})

export const adminActionPreview = pgTable('admin_action_preview', {
  id: uuid('id').primaryKey(),
  staffUserId: uuid('staff_user_id').notNull().references(() => staffUser.id),
  type: varchar('type', { length: 40 }).notNull(),
  targetType: varchar('target_type', { length: 30 }).notNull(),
  targetId: varchar('target_id', { length: 60 }).notNull(),
  targetVersion: integer('target_version').notNull(),
  params: jsonb('params').notNull(),
  reason: text('reason').notNull(),
  rows: jsonb('rows').notNull(),
  idempotencyKey: varchar('idempotency_key', { length: 80 }),
  result: jsonb('result'),
  expiresAt: timestamp('expires_at', { withTimezone: true }).notNull(),
  consumedAt: timestamp('consumed_at', { withTimezone: true }),
}, (t) => [uniqueIndex('admin_action_preview_idem').on(t.staffUserId, t.idempotencyKey)])

export const adminAuditLog = pgTable('admin_audit_log', {
  id: uuid('id').primaryKey(),
  sequence: bigserial('sequence', { mode: 'bigint' }).notNull().unique(),
  occurredAt: timestamp('occurred_at', { withTimezone: true }).notNull(),
  actorKind: varchar('actor_kind', { length: 6 }).notNull(),
  actorStaffId: uuid('actor_staff_id').references(() => staffUser.id),
  actorRoles: text('actor_roles').array().notNull(),
  surface: varchar('surface', { length: 4 }).notNull(),
  action: varchar('action', { length: 60 }).notNull(),
  targetType: varchar('target_type', { length: 30 }).notNull(),
  targetId: varchar('target_id', { length: 60 }).notNull(),
  organizationId: uuid('organization_id'),
  reason: text('reason'),
  result: varchar('result', { length: 9 }).notNull(),
  before: jsonb('before'),
  after: jsonb('after'),
  requestId: varchar('request_id', { length: 40 }),
  ip: inet('ip'),
  userAgent: varchar('user_agent', { length: 300 }),
  prevHash: varchar('prev_hash', { length: 64 }),
  hash: varchar('hash', { length: 64 }).notNull(),
}, (t) => [index('admin_audit_org_time').on(t.organizationId, t.occurredAt), index('admin_audit_actor_time').on(t.actorStaffId, t.occurredAt), index('admin_audit_action_time').on(t.action, t.occurredAt)])

export const planAccessLink = pgTable('plan_access_link', {
  id: uuid('id').primaryKey(),
  planCode: varchar('plan_code', { length: 30 }).notNull().references(() => plan.code),
  line: varchar('line', { length: 10 }).notNull(),
  label: varchar('label', { length: 80 }).notNull(),
  tokenHash: varchar('token_hash', { length: 64 }).notNull().unique(),
  expiresAt: timestamp('expires_at', { withTimezone: true }),
  maxUses: integer('max_uses'),
  uses: integer('uses').notNull().default(0),
  createdBy: uuid('created_by').notNull().references(() => staffUser.id),
  createdAt: timestamp('created_at', { withTimezone: true }).notNull(),
  revokedAt: timestamp('revoked_at', { withTimezone: true }),
})

export const subscriptionPeriodAdjustment = pgTable('subscription_period_adjustment', {
  id: uuid('id').primaryKey(),
  subscriptionId: uuid('subscription_id').notNull().references(() => subscription.id),
  days: integer('days').notNull(),
  previousPeriodEnd: timestamp('previous_period_end', { withTimezone: true }).notNull(),
  newPeriodEnd: timestamp('new_period_end', { withTimezone: true }).notNull(),
  auditEntryId: uuid('audit_entry_id').notNull().references(() => adminAuditLog.id),
  createdAt: timestamp('created_at', { withTimezone: true }).notNull(),
})

export const subscriptionDailySnapshot = pgTable('subscription_daily_snapshot', {
  day: date('day').notNull(),
  currency: char('currency', { length: 3 }).notNull(),
  planCode: varchar('plan_code', { length: 30 }).notNull(),
  interval: varchar('interval', { length: 5 }).notNull(),
  activeCount: integer('active_count').notNull(),
  pastDueCount: integer('past_due_count').notNull(),
  mrrCents: bigint('mrr_cents', { mode: 'bigint' }).notNull(),
  mrrAtRiskCents: bigint('mrr_at_risk_cents', { mode: 'bigint' }).notNull(),
  newCount: integer('new_count').notNull(),
  churnedCount: integer('churned_count').notNull(),
}, (t) => [primaryKey({ columns: [t.day, t.currency, t.planCode, t.interval] })])
```

SQL extra de la migración:
- Trigger `admin_audit_log_append_only` (`BEFORE UPDATE OR DELETE … RAISE EXCEPTION`) y `REVOKE UPDATE, DELETE ON admin_audit_log FROM tribu_app`.
- La fila de auditoría y su `hash` se escriben dentro de la transacción del comando, tomando `prevHash` con `SELECT hash … ORDER BY sequence DESC LIMIT 1 FOR UPDATE` (serializa solo las escrituras de auditoría, que son pocas).

Cambios a tablas de la 8 y la 8.1 (fragmento de la misma migración):

```ts
plan:               code varchar(30) pk (era 12) · − line · − active
                    + kind varchar(4) not null (FREE | PAID)
                    + saleStatus varchar(8) not null default 'DRAFT' (DRAFT | ON_SALE | HIDDEN | OFF_SALE | RETIRED)
                    + checkoutMode varchar(13) not null default 'SELF_SERVE' (SELF_SERVE | CONTACT_SALES | WAITLIST)
                    + offeredLines text[] not null
                    + highlighted boolean not null default false
                    + successorPlanCode → plan null · + retirementEffectiveAt timestamptz null
                    + version int not null default 1 · + createdBy → staffUser null · + createdAt · + updatedAt
                    unique parcial (kind) where kind = 'FREE'
                    check (kind <> 'FREE' or saleStatus = 'ON_SALE')
                    check (saleStatus <> 'RETIRED' or (successorPlanCode is not null and retirementEffectiveAt is not null))
                    unique (sortOrder)
price, priceVersion, priceVersionStatusChange, priceAdjustmentRule, priceIndexValue (Fase 8): FK de createdBy / proposedBy / decidedBy / cancelledBy / actorStaffId / recordedBy → staffUser; el trigger de inmutabilidad (PRICE_IMMUTABLE) ya está en la Fase 8
                    check: no hay filas para el plan con kind = 'FREE' (por trigger)
subscription:       + version int not null default 1
                    + endedReason varchar(20) null (PERIOD_END | PAYMENT_FAILED | REFUNDED | ADMIN_TERMINATED | INCOMPLETE_EXPIRED | PLAN_RETIRED_TO_FREE)
                    + migratedFromPlanCode → plan null
couponCode, coupon, manualPayment, creditNote, sellerFiscalProfile, planGridVersion, promotion, organizationGrant:
                    createdBy / registeredBy → staffUser (antes → user)
organizationGrant:  + planCode → plan null (beneficio equivalente a plan, H-15) · + source · + sourceRef (D60); forma completa en la 8.1
entitlementAudit:   se elimina; los datos existentes se copian a adminAuditLog con actorKind 'STAFF' y result 'OK'
account:            − platformRole (lo reemplaza staffRoleAssignment)
```

**Seed** (`0008b_seed`): el catálogo de la 8.1 queda igual; los planes iniciales son **solo dos**:
- `FREE`, `kind=FREE`, "Gratis" / "Free", orden 0, columna = la de Free de la 8.1.
- `COMPLETE`, `kind=PAID`, "Completo" / "Complete", orden 1, `ON_SALE`, **`WAITLIST`** (CD-20; `checkout:open-ars` lo pasa a `SELF_SERVE` en ARS), líneas Business y Educación, destacado, columna = la de Pro de la 8.1 **solo con las features ya construidas** (P-70) y `support.level = online`. `billing.bank_transfer` queda en **ningún plan** (se otorga por beneficio de organización con `billing.fiscal`, P-78, D49, N-12), igual que las features *futuro* y las exclusivas de Empresas hasta que existan. Precios de ejemplo (P-14) mensuales y anuales en ARS y USD para las dos líneas.
- Versión publicada `v1` con la nota "Lanzamiento: Gratis + Completo".

Las columnas Free / Básico / Pro / Empresas de la tabla de la 8.1 pasan a ser **la grilla de referencia** para cuando se divida Completo, no el seed.

## Endpoints `/api/admin/*` (solo en `api-admin`)

| Método | Ruta | Permiso | Use case |
|---|---|---|---|
| POST | `/api/admin/auth/sign-in` · `/auth/second-factor` · `/auth/step-up` · `/auth/sign-out` | — | `StaffSignIn`, `VerifySecondFactor`, `StepUp`, `StaffSignOut` |
| POST | `/api/admin/auth/totp/enroll` · `/auth/totp/confirm` | — (sesión sin 2FA) | `StartTotpEnrollment`, `ConfirmTotpEnrollment` |
| GET · DELETE | `/api/admin/auth/sessions` · `/:id` | — (propias) | `ListOwnSessions`, `RevokeOwnSession` |
| GET | `/api/admin/me` | — | `GetCurrentStaff` (roles, permisos, límites) |
| GET · POST | `/api/admin/staff` · POST `/staff/invitations/:token/accept` | `staff.manage` / público con token | `ListStaff`, `InviteStaff`, `AcceptStaffInvitation` |
| PUT · POST | `/api/admin/staff/:id/roles` · `/:id/disable` · `/:id/enable` · `/:id/reset-two-factor` | `staff.manage` | `AssignStaffRoles`, `DisableStaff`, `EnableStaff`, `ResetStaffTwoFactor` (vía comando, sensible) |
| POST | `/api/admin/actions/preview` | el del comando | `PreviewAdminAction` |
| POST | `/api/admin/actions/confirm` | el del comando | `ConfirmAdminAction` (`Idempotency-Key` obligatorio) |
| GET · POST | `/api/admin/plans` | `customers.read` / `plans.manage` | `ListAdminPlans`, `CreatePlan` |
| PATCH · DELETE | `/api/admin/plans/:code` | `plans.manage` | `UpdatePlan`, `DeleteDraftPlan` |
| PUT | `/api/admin/plans/order` | `plans.manage` | `ReorderPlans` |
| GET | `/api/admin/plans/:code/prices` | `customers.read` | `ListPlanPrices` (matriz con vigente, próxima y pendiente) |
| GET | `/api/admin/prices/:priceId` · `/prices/pending` · `/prices/index-values` | `customers.read` | `ListPriceVersionHistory`, `ListOpenPriceProposals`, `ListPriceIndexValues` (Fase 8) |
| POST | `/api/admin/prices/:priceId/impact` | `customers.read` | `GetPriceChangeImpact` (Fase 8; también lo usa la vista previa de los comandos) |
| GET | `/api/admin/prices/:priceId/adjustment-rule` | `customers.read` | `GetPriceAdjustmentRule` (las altas y cambios son comandos) |
| GET · POST · DELETE | `/api/admin/plans/:code/access-links` · `/:id` | `plans.manage` | `ManagePlanAccessLinks` |
| GET · PUT | `/api/admin/grid/draft` | `grid.edit` | `GetGridDraft`, `UpdateGridDraftCells` (8.1, ruta renombrada) |
| GET | `/api/admin/grid/draft/diff` | `grid.edit` | `DiffGridDraft` (+ impacto y estructura) |
| GET · POST | `/api/admin/grid/versions` · `/:v/restore` | `grid.edit` | 8.1 (la publicación es el comando `GRID_PUBLISH`) |
| CRUD | `/api/admin/features` · `/api/admin/promotions` · `/api/admin/education/*` | `grid.edit` · `promotions.manage` · `education.review` | 8.1 y Fase 8, sin cambios de lógica |
| GET | `/api/admin/customers?q=` | `customers.read` | `SearchCustomers` |
| GET | `/api/admin/customers/:orgId` · `/invoices` · `/payments` · `/activity` | `customers.read` | `GetCustomerOverview`, `ListCustomerInvoices`, `ListCustomerPayments`, `ListCustomerActivity` |
| GET | `/api/admin/customers/:orgId/entitlements?at=` | `customers.read` | `SimulateEntitlements` (8.1) |
| CRUD | `/api/admin/customers/:orgId/grants` | `entitlements.grants` / `entitlements.restrictions` | `ManageOrganizationGrants` (8.1) |
| GET | `/api/admin/billing/fiscal-documents` · `/reconciliation` · `/seller-fiscal-profiles` · `/coupons` | `billing.fiscal` / `billing.discounts` | Fase 8, solo lectura; sus mutaciones pasan a comandos |
| GET | `/api/admin/metrics/summary` | `metrics.read` | `GetMetricsSummary` (con `launch`) |
| GET | `/api/admin/pilots` | `customers.read` | `ListPilotOrganizations` (tope, aviso, `benefitEndsAt`, preventa) |
| GET | `/api/admin/presale` · `/presale/sales` · `/presale/jobs` | `metrics.read` | `GetPresaleOverview` (tope fiscal, olas, días regalados), `ListPrepaidSales`, `ListPresaleJobs` (Fase 8) |
| GET | `/api/admin/shadow/report` (solo con `TRIBU_SHADOW_TOOLS_ENABLED`) | `metrics.read` | `GetShadowReport` (muestra, invariantes, `PAST_DUE` importadas) |
| GET | `/api/admin/audit` · `/audit/export` | `audit.read` · `audit.export` | `QueryAuditLog`, `ExportAuditLog` |

Comandos registrados (`type` → permiso): `PLAN_SET_SALE_STATUS` y `PLAN_SET_CHECKOUT_MODE` → `plans.sale_status`; `PILOT_ENROLL`, `PILOT_SEND_FOUNDER_NOTICE` y `PILOT_EXTEND_BENEFIT` → `pilots.manage`; `LAUNCH_OPEN`, `CHECKOUT_OPEN_ARS`, `SUBSCRIPTION_CREATE_INTERNAL`, `SHADOW_SYNC`, `SHADOW_SEED_SUBSCRIPTIONS` y `SHADOW_RECORD_SAMPLE` → `operations.manage` (los dos últimos solo con `TRIBU_SHADOW_TOOLS_ENABLED`); `PRESALE_QUOTE`, `PRESALE_MARK_SENT`, `PRESALE_RECORD_PAYMENT`, `PRESALE_RECORD_INVOICE`, `PRESALE_REFUND`, `PRESALE_IMPORT`, `PRESALE_WAVE_OPEN` y `PRESALE_WAVE_CLOSE` → `presale.manage`; `PRESALE_SET_FISCAL_CAP` y `FISCAL_TURNOVER_RECORD` → `billing.fiscal`; `PLAN_RETIRE` y `PLAN_RESTRUCTURE` → `plans.restructure`; `PRICE_PROPOSE`, `PRICE_WITHDRAW` y `PRICE_CANCEL_SCHEDULED` → `prices.propose`; `PRICE_APPROVE` y `PRICE_REJECT` → `prices.approve`; `PRICE_ADJUSTMENT_RULE_UPSERT` y `PRICE_INDEX_VALUE_RECORD` → `prices.adjustment_rules`; `GRID_PUBLISH` → `grid.publish` o `grid.publish_removals` según el diff; `SUBSCRIPTION_CHANGE_PLAN` → `subscriptions.change_plan`; `SUBSCRIPTION_EXTEND` → `subscriptions.extend`; `ORGANIZATION_GIFT_PLAN` → `entitlements.grants`; `SUBSCRIPTION_APPLY_DISCOUNT` → `billing.discounts`; `SUBSCRIPTION_CANCEL` → `subscriptions.cancel` (`PERIOD_END`) o `subscriptions.terminate` (`NOW`); `SUBSCRIPTION_REACTIVATE` → `subscriptions.cancel`; `INVOICE_REFUND` → `billing.refund`; `INVOICE_RETRY_CHARGE` → `billing.retry_charge`; `INVOICE_REGISTER_TRANSFER` → `billing.register_payment`; y los de la Fase 8 `INVOICE_VOID`, `CREDIT_NOTE_ISSUE`, `FISCAL_DOCUMENT_RETRY`, `DISCREPANCY_RESOLVE`, `SELLER_FISCAL_PROFILE_SCHEDULE`, `COUPON_UPSERT` → `billing.fiscal` / `billing.discounts`.

En la app pública cambian: `GET /api/public/plans` (solo `ON_SALE`), `GET /api/public/plans/access/:token` (nuevo: tarjeta y columna del plan del link; 404 si no es válido) y `POST /api/billing/checkout` (`planCode` libre + `accessToken` opcional, validado con `PlanPurchasability`).

## Frontend (`apps/admin`, Next.js App Router)

- **Rutas**: `/login`, `/login/2fa`, `/enroll-2fa`, `/` (métricas), `/customers`, `/customers/[orgId]` (pestañas Resumen, Facturas, Pagos, Funciones, Beneficios, Actividad), `/plans`, `/plans/[code]` (Datos, Precios, Venta, Links de acceso), `/prices/[priceId]`, `/prices/pending`, `/prices/index-values`, `/pilots`, `/presale`, `/plans/restructure`, `/grid`, `/grid/history`, `/features`, `/promotions`, `/billing/*` (comprobantes, conciliación, cupones, perfil fiscal; Fase 8), `/education`, `/audit`, `/staff`, `/account` (2FA, sesiones).
- **Shell**: barra lateral con las secciones que permite `GET /api/admin/me` (lo que no se puede usar no se muestra; el backend igual valida), banda de entorno fija leída de `TRIBU_ENV_BANNER` ("SOMBRA" en violeta, "STAGING" en amarillo, sin banda en producción; sección (j)) y cierre de sesión con aviso 2 minutos antes del vencimiento por inactividad.
- **Componentes propios** (en `apps/admin/src/components`, construidos solo con `packages/ui`; DS sin estilos propios, P-18):
  - `ChangeConfirmationDialog`: paso 1 (resumen + motivo) y paso 2 (tabla Hoy / Nuevo / Diferencia, avisos, código TOTP si hace falta). Lo usan **todas** las acciones.
  - `ReasonField`, `StepUpDialog`, `PermissionGate`, `SaleStatusChip`, `EngineCapabilityTooltip`.
  - `PlanList` (arrastrar para ordenar), `PlanPriceMatrix`, `PlanAccessLinks`, `RestructureWizard`, `ImpactTable`.
  - `PriceVersionTimeline` (historial con chips de estado y cambios de estado expandibles), `PriceProposalForm`, `PriceChangeImpactPanel` (dentro del paso 2 del `ChangeConfirmationDialog`), `PendingPriceProposalsTable` (TanStack Table v8), `PriceAdjustmentRuleCard` y `PriceIndexValuesTable`. Mockup como Artifact, revisado por `ux-advisor`, antes de implementar.
  - `PlanGridEditor` (8.1) con columna "Ningún plan", Mayús + clic y rebase automático ante `DRAFT_CHANGED`.
  - `CustomerSearch`, `CustomerOverview`, `EffectiveEntitlementsTable` (chips de origen).
  - `PresaleSalesTable` (TanStack Table v8, solo lectura), `FiscalCapCard` (disponible, chip del 80 % e historial), `PresaleWavesTable`, `GiftedCoverageCard` y `EnvironmentBanner`. Mockup como Artifact, revisado por `ux-advisor`, antes de implementar.
  - `MetricCard` (título corto, número grande, ícono; explicación en tooltip) y gráficos con Recharts animados con "Ver como tabla".
  - `AuditTable` (TanStack Table v8 con filtros) y `AuditDiffView`.
- **Seguridad del front**: CSP sin `unsafe-inline` para scripts y sin orígenes de terceros, `frame-ancestors 'none'`, sin analytics.
- **Textos** (es-419, con tú; catálogo `admin.*`): "Ingresa el código de 6 dígitos de tu app de autenticación", "Revisar cambios", "Confirma con tu código", "Este plan ya no se vende: quienes lo tienen lo conservan", "Escribe el motivo (lo verá solo el equipo)", "Otra persona cambió esto. Revisa la vista previa actualizada".
- **Mockup**: antes de implementar, mockup como Artifact de `/customers/[orgId]`, `/plans`, `/grid` y el `ChangeConfirmationDialog`, revisado por `ux-advisor`.

## Observabilidad

- **Logs INFO**: `admin.sign_in` (resultado, sin email en claro: hash), `admin.action.confirmed` (tipo, objetivo, duración), `plan.sale_status_changed`, `plan.retirement_scheduled`, `subscription.plan_migrated`, `admin.audit.exported`.
- **Logs WARN**: `admin.sign_in.locked`, `admin.step_up.failed`, `admin.preview.stale`, `admin.action.denied`, `admin.csrf.rejected`.
- **Métricas**:
  - `tribu.admin.actions` (counter por `type` y `result`) y `tribu.admin.action.latency`;
  - `tribu.admin.sign_in` (por resultado) y `tribu.admin.sessions.active` (gauge);
  - `tribu.plans.on_sale` (gauge) y `tribu.plans.migrations` (counter por origen y destino);
  - `tribu.admin.refunds.amount` (por moneda, diario).
- **Alertas**: bloqueo de ingreso; 3 o más step-up fallidos en 10 minutos; `admin.audit.chain_broken`; reembolsos del día por encima de 2× el umbral; cualquier acción de un `staffUser` `DISABLED` (no debería poder pasar); migraciones de planes retirados con error.
- **Trazas**: cada `confirm` es un span con el `type` del comando y los spans de los use cases de `billing` y `entitlements` que llama.

## Tests

- **Unitarios** (sin framework): `AdminPermissionPolicy` (matriz completa rol × permiso × límite), `PlanSaleStatus` (todas las transiciones válidas e inválidas), `PlanReadiness`, `PlanPurchasability`, cálculo de `requiredPlan`, `MrrCalculator` (con `Money` y HALF_UP), `ImpactCalculator` de reestructuraciones, verificación TOTP (ventana y reuso con `FakeClock`), canonicalización y hash de la auditoría.
- **Contrato**: `staffIdentityProviderContract` (Better Auth y Fake); `billingEngineContract` ampliado con `extendPeriod`, `terminateNow`, `retryCharge`, `refund` parcial y `schedulePlanMigration`, condicionados a las capacidades declaradas (un meta-test falla si un adapter declara una capacidad y saltea sus casos, igual que F8-112).
- **Integración** (NestJS + Testcontainers, `FakeClock`): todos los F82 marcados I; en particular la suite temporal de retiro y migración (F82-22, F82-28, F82-33, F82-54) corre también con `TZ=UTC`.
- **Arquitectura**: dependency-cruiser (`backoffice` no importa dominios ajenos; `apps/web` no importa nada de `apps/admin`); meta-test de permisos (F82-15); script que verifica que ningún archivo fuera de seeds y tests contenga los literales `'BASIC'`, `'PRO'` o `'ENTERPRISE'` como plan (CD-8).
- **E2E** (Playwright, `apps/admin` contra `api-admin`): ingreso con TOTP generado con el secreto de prueba del seed de QA; recorrido "de 2 a 3 planes" completo (crear Básico, editar grilla, precios, publicar, ver `/planes` en `apps/web`); acción con dos pasos y step-up; dos contextos de navegador para la concurrencia (F82-51, F82-60).
- **Seguridad**: la cookie de la app no entra al admin (F82-02); CSRF (F82-14); escaneo de headers (CSP, HSTS, `X-Robots-Tag`).
- **Trazabilidad**: cada test cita su `F82-nn` en el título; los de cobro citan también su `D-xxx`.

## Verificación

- [ ] Spike de Better Auth: dos instancias con `modelName` distintos y plugin `twoFactor` (TOTP + recuperación). Si no, implementar el adapter con `otplib` + `argon2`.
- [ ] Spike de Paddle: extender el período y programar un cambio de plan sin prorrateo para el próximo período.
- [ ] Bootstrap del primer dueño en un entorno limpio, invitación de un `SUPPORT` y verificación de que no ve métricas ni puede reembolsar.
- [ ] Desde el seed (Gratis + Completo): dividir Completo en Básico y Pro con migración al renovar; adelantar el reloj de QA y ver la migración de una suscripción mensual y el aviso de 7 días.
- [ ] Apagar la venta de un plan y confirmar que desaparece de `/planes` en menos de 60 s mientras una suscripción existente renueva.
- [ ] Dejar una feature en ningún plan y darla por promoción a Gratis; verificar el modal del paywall con "Habla con nosotros".
- [ ] Recorrer cada acción sobre una suscripción ARS y una USD de sandbox, con la tabla Hoy / Nuevo / Diferencia y la notificación al cliente.
- [ ] Alterar una fila de auditoría con un rol de mantenimiento en QA y ver la alerta del job de verificación.
- [ ] Mockups aprobados por `ux-advisor` antes de implementar.

## Cambios a otros documentos

**No se editaron**; quedan para aplicar, salvo la subsección de la 8.1, **aplicada el 27-nov** (con `bundleId` reemplazado por el beneficio equivalente a plan de H-15).

### [[Spec - Grilla de planes, promociones y beneficios]] (8.1)

- **Panel**: `/admin/*` (G1–G5) se muda a `apps/admin` (`admin.tribu.app`). `PLATFORM_ADMIN` se reemplaza por los permisos `grid.edit`, `grid.publish`, `grid.publish_removals`, `promotions.manage`, `entitlements.grants`, `entitlements.restrictions` y `customers.read`. G-41 pasa a: "en `tribu.app` → 404 (rutas no registradas); en `admin.tribu.app` sin sesión de staff → 401; sin permiso → 403".
- **Rutas** de la grilla: `/api/admin/plans/draft*` y `/api/admin/plans/versions*` pasan a `/api/admin/grid/draft*` y `/api/admin/grid/versions*` (libera `/api/admin/plans` para los planes). `POST …/publish` pasa a ser el comando `GRID_PUBLISH`.
- **Planes fijos → datos**: la tabla "Catálogo de features y grilla inicial" deja de ser el seed y pasa a ser la **grilla de referencia** para dividir planes. El seed es **Gratis + Completo** (ver la sección Schema Drizzle de esta spec). Donde dice Free, Básico, Pro y Empresas como planes concretos (G-13, G-21, G-03, G1 "de Free a Empresas"), aclarar que son ejemplos con códigos de datos; G-13 usa "el plan con `kind = FREE`".
- **Editor**: sumar la columna "Ningún plan", Mayús + clic, chips de estado de venta, "Mostrar retirados", completitud al publicar (F82-50) y rebase ante `DRAFT_CHANGED`.
- **Diff**: sumar impacto por moneda y cambios de estructura; publicar cambios que quitan exige `grid.publish_removals`.
- **G9 / `GetPublicPlanGrid`**: solo planes `ON_SALE` y filas con valor en alguno de ellos; nuevo `GET /api/public/plans/access/:token`.
- **Paywall**: `requiredPlan` = plan `ON_SALE` de menor orden con la feature, o `null` (R82.20).
- **Promociones**: `PromotionAudience.planCodes` no admite planes `DRAFT`; aviso para `OFF_SALE`/`RETIRED` (R82.22).
- **Schema**: `entitlementAudit` se elimina y lo reemplaza `adminAuditLog` (G-35 apunta a `admin-audit.int`); `createdBy` → `staffUser`; `organizationGrant += bundleId`.
- **Frontend**: los componentes de `/admin` pasan a `apps/admin`.

### [[Spec - Planes, límites y cobro]] (Fase 8)

- **Contratos**: `PlanCatalogDto.plans[].code`, `CheckoutRequest.planCode` → `PlanCode` (string); `CheckoutRequest += accessToken`; `UpgradeRequiredError.requiredPlan` → `PlanCode.nullable()`.
- **Schema**: `plan` según el fragmento de esta spec (sin `line` ni `active`; con `kind`, `saleStatus`, `checkoutMode`, `offeredLines`, `successorPlanCode`, `retirementEffectiveAt`, `version`); `subscription += version, endedReason, migratedFromPlanCode`; `createdBy`/`registeredBy` → `staffUser`; se quita `account.platformRole`.
- **F8.1 / F8.2**: "Cuatro tarjetas: Free, Básico, Pro y Empresas" y "Comprar Básico / Comprar Pro" pasan a generarse desde los planes `ON_SALE` (al lanzar: Gratis y Completo). F8-55 ("Pro o Empresas con `billing.bank_transfer`") ya depende de la feature, no del código del plan: aclararlo.
- **Subscription**: transiciones nuevas `extendPeriod(days)`, `terminateNow(reason)` (`ACTIVE | PAST_DUE → EXPIRED`) y `migrateToSuccessor` en la renovación. El job `subscription.renew` aplica R82.17 y el aviso de 7 días (D-013) usa el plan y el precio del sucesor.
- **Checkout**: valida con `PlanPurchasability` (R82.15) → 409 `PLAN_NOT_AVAILABLE`.
- **Precios versionados**: ya aplicados en la Fase 8 el 27-nov (P-72 a P-75: `price`, `priceVersion`, D-025 a D-033, F8-119 a F8-135); esta spec solo agrega la pantalla, los comandos `PRICE_*` y los permisos `prices.*`. Las decisiones D-020 a D-024 de arriba siguen pendientes de pasar al registro.
- **`BillingEngine`**: `capabilities` y los métodos nuevos de esta spec; `changePlan` con `mode`.
- **Reembolso**: la consola puede reembolsar fuera de `RefundEligibilityPolicy` con `override` y en forma parcial (R82.27); el flujo (nota de crédito → pasarela → nota fiscal) no cambia.
- **Endpoints de admin**: `/api/admin/billing/*` y `/api/admin/education/*` pasan a `api-admin`; sus mutaciones (`payments`, `void`, `credit-notes`, `retry`, `resolve`, cupones, descuentos, perfil fiscal) pasan a ser comandos de `/api/admin/actions/*`. Donde dice `PLATFORM_ADMIN` (F8-40, F8-41, F8-94, F8-100, F8-108, F8-110, sección Conciliación) va el permiso correspondiente.
- **Frontend**: `(admin)/billing` y `/admin/education` pasan a `apps/admin`.
- **Registro de decisiones de cobro** (P-54), nuevas: D-020 "Plan retirado: migra al sucesor en la primera renovación con inicio ≥ fecha efectiva, con ≥ 30 días de aviso"; D-021 "Cancelación inmediata por admin: `EXPIRED` + `ADMIN_TERMINATED`, factura sin pagos `VOID`"; D-022 "Extensión de días: sin factura, corre fin de período y ancla"; D-023 "Definición de MRR (CD-18)"; D-024 "Plan `OFF_SALE`/`HIDDEN`: renueva en el mismo plan al precio vigente".

### [[Plan de implementación - Tribu MVP]]

- Tabla de fases: fila **8.2 · [[Spec - Consola de administración]]** ("Consola en `admin.tribu.app` con staff, roles y 2FA; planes como datos; grilla de tildes; gestión de suscripciones; métricas; auditoría") que depende de 8.1 (bloques a–c y f) y de 8 (bloques d y e).
- Trazabilidad: prefijo `F82-nn`, 136 criterios (F82-01 a F82-136; F82-91 a F82-99 se sumaron el 27-nov por los precios versionados, F82-100 a F82-117 por las iteraciones 2 a 4 del plan maestro y F82-118 a F82-136 por la preventa, los entornos y la sombra de las iteraciones 4 a 6). El total del plan hay que recalcularlo: la Fase 8 también sumó F8-119 a F8-135.
- Estructura del monorepo: `apps/admin`. Deploy: contenedores `admin` y `api-admin` (misma imagen que `api` con `TRIBU_API_SURFACE=admin`); reverse proxy por host.
- Stack: Better Auth también para el staff (segunda instancia con `twoFactor`).
- Registro central de `ErrorCode`: los códigos de abajo.
- Tabla de pagos: dice "Stripe + Mercado Pago"; ya lo corrigió P-30 (Paddle), solo como recordatorio.

### Otros

- [[Arquitectura - Monolito modular hexagonal]]: módulo `backoffice` y puerto `StaffIdentityProvider` en el catálogo; variable `TRIBU_API_SURFACE`.
- [[Indice]]: link a esta spec en P-61 y P-62, fila 8.2 en "Estado por fase" y las decisiones CD a validar.
- [[Spec - Sitio de marketing]] y [[Spec - Biblioteca, plantillas, temas y onboarding]]: la tabla de planes y el paso "Elige un plan" del onboarding se generan con los planes `ON_SALE`.

## Códigos de error nuevos

Mensajes en español latinoamericano neutro con tú (P-41).

| Código | HTTP | Mensaje (es) | Mensaje (en) | Detalle | Criterios |
|---|---|---|---|---|---|
| `ADMIN_2FA_REQUIRED` | 401 | Configura y verifica tu código de autenticación para continuar | Set up and verify your authentication code to continue | Con `enrolled: boolean` | F82-04 |
| `INVALID_TOTP` | 401 | El código no es válido. Revisa tu app de autenticación | That code isn't valid. Check your authenticator app | Mismo cuerpo para TOTP y código de recuperación | F82-05, F82-07 |
| `ADMIN_STEP_UP_REQUIRED` | 401 | Confirma con tu código para hacer esto | Confirm with your code to do this |  | F82-09 |
| `ADMIN_LIMIT_EXCEEDED` | 403 | Superas el máximo permitido para tu rol | This exceeds the limit for your role | Con `limit` | F82-66 |
| `ADMIN_APPROVAL_REQUIRED` | 403 | Esta acción necesita a una persona con rol de dueño | This action requires an owner | Con `threshold` (`MoneyDto`) | F82-74 |
| `PLAN_NOT_AVAILABLE` | 409 | Este plan no está disponible | This plan isn't available | Con `saleStatus` solo en la consola. Solo para un plan que existe; uno inexistente es 400 `VALIDATION_ERROR` (D74) | F82-17, F82-22, F82-24, F82-26, F82-65, F82-136, F8-139 |
| `PLAN_NOT_READY` | 409 | Al plan le falta información para venderse | This plan is missing information to go on sale | Con `missing[]` | F82-20 |
| `PLAN_CODE_TAKEN` | 409 | Ya existe un plan con ese código | A plan with that code already exists |  | F82-18 |
| `FREE_PLAN_LOCKED` | 409 | El plan Gratis no se puede apagar, ocultar, retirar ni duplicar | The Free plan can't be turned off, hidden, retired or duplicated |  | F82-30 |
| `INVALID_PLAN_TRANSITION` | 409 | Esa acción no corresponde al estado del plan | That action isn't valid for this plan's status | Con `status` y `action` | F82-36 |
| `SUCCESSOR_PRICE_MISSING` | 409 | Al plan de destino le faltan precios que usan las suscripciones actuales | The target plan is missing prices used by current subscriptions | Con `missing[]` (`LINE:CURRENCY:INTERVAL`) | F82-29 |
| `PRICE_IMMUTABLE` | 409 | Una versión de precio no se edita. Propone un cambio nuevo | A price version can't be edited. Propose a new change | Definido en la Fase 8 (F8-131); acá cambia solo el mensaje | F82-31 |
| `GRID_INCOMPLETE` | 409 | Hay celdas sin completar en la grilla | Some grid cells are empty | Con `cells[]` (`planCode`, `featureKey`, `line`) | F82-50 |
| `ADMIN_PREVIEW_STALE` | 409 | Otra persona cambió esto. Revisa la vista previa actualizada | Someone else changed this. Review the updated preview | Con `preview` (`AdminActionPreviewDto`) | F82-35, F82-60 |
| `ACTION_NOT_SUPPORTED_BY_ENGINE` | 409 | El medio de cobro de esta suscripción no permite esta acción | This subscription's billing provider doesn't support this action | Con `capability` | F82-67, F82-75, F82-76 |
| `PRICE_INDEX_VALUE_EXISTS` | 409 | Ya hay un valor cargado para ese período del índice | A value for that index period already exists | Con `indexCode` y `period` | F82-98 |
| `PRESALE_WAVE_ALREADY_OPEN` | 409 | Ya hay una ola de preventa abierta | A presale wave is already open | Con `waveId` y `closesAt` | F82-122 |
| `PILOT_ENROLLMENT_CLOSED` | 409 | La inscripción de pilotos está cerrada | Pilot enrollment is closed | Con `reason` (`LAUNCHED` \| `LIMIT_REACHED`) | F82-107 |
| `GRID_UPCOMING_FEATURE_IN_PLAN` | 409 | Hay funciones que todavía no existen en planes a la venta | Some upcoming features are in plans on sale | Con `cells[]` (`planCode`, `featureKey`, `line`) | G-54 |
| `LAST_OWNER` | 409 | Tiene que quedar al menos una persona con rol de dueño | At least one owner must remain |  | F82-11 |
| `ADMIN_PREVIEW_EXPIRED` | 410 | La vista previa venció. Revísala de nuevo | The preview expired. Review it again |  | F82-59 |

Se reutilizan los de la Fase 8 para la preventa: `PRESALE_CLOSED`, `PRESALE_FISCAL_CAP_REACHED`, `PRESALE_FISCAL_DATA_STALE`, `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE`, `PRESALE_LIMIT_REACHED`, `PRESALE_QUOTE_EXPIRED`, `PRESALE_PAYMENT_DUPLICATED` y `PRESALE_WRONG_POINT_OF_SALE`. Se reutilizan sin cambios: `UNAUTHENTICATED`, `FORBIDDEN`, `NOT_FOUND`, `VALIDATION_ERROR`, `TOO_MANY_ATTEMPTS`, `INVITATION_INVALID`, `DRAFT_CHANGED`, `UPGRADE_REQUIRED` (con `requiredPlan` nullable), `REFUND_NOT_ALLOWED`, `CREDIT_NOTE_EXCEEDS_INVOICE` y `DUPLICATE_PAYMENT_REFERENCE`.
