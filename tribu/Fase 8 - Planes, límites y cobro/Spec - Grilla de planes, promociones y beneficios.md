---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Grilla de planes, promociones y beneficios (Fase 8.1)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Cobro: [[Spec - Planes, límites y cobro]] · Índice: [[Indice]]

## Qué resuelve

Gabriel tiene que poder definir **a qué accede cada plan** en una grilla clara y **editable sin tocar código**, y además dar más cosas por un tiempo para impulsar ventas:
- "todo Básico tiene Pro durante marzo";
- "las organizaciones nuevas tienen Completo 7 días" (la prueba, P-77);
- "este instituto tiene colaboración gratis hasta fin de año";
- "el código DOCENTES26 da exportación por 60 días".

Los planes son **datos** (P-62, [[Spec - Consola de administración|Fase 8.2]]): se lanza con **Gratis + Completo**. Donde esta spec dice Free, Básico, Pro o Empresas son ejemplos con códigos de plan cargados como datos, no planes fijos en el código.

## Depende de

- [[Spec - Resultados, historial y exportación]]: la primera función que se limita.
- El `KeyValueStore` (Fase 1) para el cache de permisos y el módulo `notification` ([[Spec - Notificaciones]]: `OutboxDispatcher` y `Mailer`, desde la Fase 1) para los avisos de fin de promoción y de beneficio.
- [[Spec - Consola de administración]] (Fase 8.2): el panel (G1–G5) vive en `apps/admin` (`admin.tribu.app`), con identidad de staff, permisos finos y comandos con vista previa. La tabla `plan` (planes como datos) y la auditoría (`adminAuditLog`) también se definen ahí.

**Reemplaza** la tabla `planFeature` y la matriz fija de la [[Spec - Planes, límites y cobro]]. La Fase 8 (cobro) la consume a través de `EntitlementPolicy` y no define features por su cuenta.

**Módulo propio `entitlements`** (H-18), no submódulo de `billing`: `billing` y `pricing` dependen de él, nunca al revés.

## Decisiones (27-nov-2026)

| # | Decisión |
|---|---|
| GD-1 | **Gana el más generoso** entre las capas activas. Única excepción: una **restricción** explícita a una organización (por abuso, fraude o pedido legal) gana siempre |
| GD-2 | **Los que ya pagaron conservan lo contratado hasta renovar.** Cada suscripción queda fijada a la versión de la grilla con la que compró. Al renovar pasa a la versión vigente. Lo que una versión nueva **agrega** se aplica a todos al instante (por GD-1). La preventa compra en la versión **del día de la venta**, aunque la suscripción se cree meses después (D66, ver "Preventa" abajo) |
| GD-3 | **Al terminar una promoción o beneficio, lo creado se conserva y se bloquea crear más.** Nada se borra ni se oculta: queda en solo lectura. Hay aviso 7 días y 1 día antes, con CTA de upgrade. Un beneficio de 7 días o menos (por ejemplo, la prueba) tiene **un solo aviso, 1 día antes** (P-86) |
| GD-4 | **Alcance de las promociones**: plan completo, segmento (línea, país, antigüedad de la organización, cuentas nuevas, dueño sin prueba previa), organización puntual y código promocional |

## Modelo: cuatro capas

```mermaid
flowchart TB
  A[1 · Plan de la versión fijada<br/>de la suscripción] --> R
  B[2 · Plan en la versión vigente<br/>solo si suma] --> R
  C[3 · Promociones activas<br/>plan · segmento · código] --> R
  D[4 · Beneficios de la organización<br/>con fecha de fin] --> R
  X[Restricciones de la organización] -->|siempre gana| R
  R{{EntitlementResolver<br/>merge por tipo: el más generoso}} --> E[Entitlement efectivo<br/>valor + origen + vence]
```

Cada feature resuelta trae **su valor, de qué capa salió y cuándo vence**. Así la UI puede decir "Incluido por la promoción *Pro en marzo* hasta el 31/03".

Un beneficio de organización puede ser de features sueltas o **equivalente a un plan** (`planCode` no nulo y `featureKey` nulo, H-15). El resolver lo expande en el momento con la columna de ese plan en la versión vigente, así que sigue los cambios de la grilla sin copiar celdas.

### Preventa (D66 reescrita, D72; iteraciones 5 y 6 del plan maestro)

La preventa anual (P-83) vende Completo **antes** de que exista la suscripción del motor. Su acceso pasa por dos tramos:

1. **Antes de importar** (solo no pilotos; un piloto sigue con su beneficio de piloto hasta D-FB): `presale:record-invoice` ([[Spec - Consola de administración|Fase 8.2]]) crea un **beneficio de plan** con `planCode = COMPLETE`, `featureKey` nulo, `kind = GRANT`, `source = PREPAID`, `sourceRef` = la venta (`prepaidSale`) y **`gridVersionId` = la versión vigente el día de la venta**. Para este beneficio, el resolver toma la **unión** de la columna de Completo en `gridVersionId` y en la versión vigente: lo que Completo pierde después (por ejemplo, al dividirlo en R6) se conserva hasta el fin de la cobertura (P-16), y lo que se le suma llega al instante (P-70). Para los límites numéricos, gana el más generoso (GD-1).
2. **Al importar** (`presale:import` o el job `presale:activate-coverage`, Fase 8): la suscripción nace con `subscription.gridVersionId` = **la versión de la venta**, no la vigente ese día. Es la única excepción a "la suscripción se fija a la versión vigente al crearse". Desde ahí GD-1 y GD-2 dan el resultado buscado sin una regla especial, y el beneficio `PREPAID` se cierra en el mismo instante con `endedReason = REPLACED`.

Una **extensión de cobertura sin cargo** (D72, job `presale:extend-pending-coverage`) **no es una renovación**: corre `endsAt` del beneficio o `currentPeriodEnd` de la suscripción, pero no mueve `gridVersionId`.

**Resguardo con el cobro cerrado** (D72, H6-04): mientras `checkoutOpenedAt` es null, un beneficio `PREPAID` que llegó a su `endsAt` **sin `endedReason`** (venció por fecha, no lo cerró nadie) se lee como vigente y levanta la alerta "una cobertura llegó a su fin sin extensión previa" en O4. Un beneficio cerrado antes de tiempo (`endedReason = REVOKED`, por ejemplo por `presale:refund` o `grants:end`) o reemplazado por la suscripción importada (`REPLACED`) **nunca** se lee como vigente. El resolver consulta `checkoutOpenedAt` a través del puerto `CheckoutOpeningQuery`, que declara `entitlements` e implementa `billing`, para no invertir la dependencia `billing → entitlements`.

### Tipos de valor y cómo se combinan

| Tipo | Ejemplo | Merge (el más generoso) |
|---|---|---|
| `BOOLEAN` | `results.export.xlsx` | OR |
| `LIMIT` (entero, `UNLIMITED` = ∞) | `results.history_sessions` = 3 | máximo |
| `QUOTA` (límite por período: mes o día) | `ai.generations` = 5 por mes | máximo del límite; el consumo se cuenta en `usageCounter` |
| `TIER` (enum ordenado) | `support.level`: help_center < online < priority | el de mayor orden |

## Catálogo de features y grilla inicial

Es la **grilla de referencia** para dividir planes, no el seed (P-62): el seed es **Gratis + Completo** y está en la sección Schema de [[Spec - Consola de administración]]. Free, Básico, Pro y Empresas son ejemplos de columnas para cuando se divida Completo. La línea Educación usa la misma grilla que Business salvo donde se indica; lo que cambia entre líneas es el precio, que vive en la Fase 8. ✓ = sí, – = no, ∞ = ilimitado. *(futuro)* = feature reservada para cuando exista la función; ya está en el catálogo para poder venderla.

| Grupo | Feature key | Tipo | Free | Básico | Pro | Empresas |
|---|---|---|---|---|---|---|
| **En vivo** | `live.participants_per_session` | LIMIT | ∞ | ∞ | ∞ | ∞ |
| | `live.reactions` | BOOLEAN | ✓ | ✓ | ✓ | ✓ |
| | `live.countdown` · `live.hide_responses` · `presenter.speaker_notes` | BOOLEAN | ✓ | ✓ | ✓ | ✓ |
| | `live.participant_names_required` | BOOLEAN | – | – | ✓ | ✓ |
| | `live.participant_verification_sso` *(futuro)* | BOOLEAN | – | – | – | ✓ |
| **Presentaciones** | `presentations.max` | LIMIT | ∞ | ∞ | ∞ | ∞ |
| | `presentation.private` | BOOLEAN | – | ✓ | ✓ | ✓ |
| | `slides.core_types` (opción múltiple, texto, nube, abierta, escalas, ranking, Q&A, quiz) | BOOLEAN | ✓ | ✓ | ✓ | ✓ |
| | `slides.advanced_types` *(futuro: adivinar número, 100 puntos, 2×2, pin)* | BOOLEAN | – | ✓ | ✓ | ✓ |
| | `quiz.music` | BOOLEAN | ✓ | ✓ | ✓ | ✓ |
| | `qa.moderation` | BOOLEAN | – | – | ✓ | ✓ |
| | `import.slides` *(futuro: PPT/PDF)* | BOOLEAN | – | ✓ | ✓ | ✓ |
| **IA por MCP** (P-167, Fase 11) | `ai.mcp` *(futuro)* | BOOLEAN | – | – | ✓ | ✓ |
| | `ai.mcp.results` *(futuro)* | BOOLEAN | – | – | ✓ | ✓ |
| | `ai.mcp.calls_per_day` *(futuro)* | QUOTA/día | 0 | 0 | 500 | a medida |
| | `ai.generations` *(futuro)* | QUOTA/mes | 5 | 50 | 200 | a medida |
| **Resultados** | `results.history_sessions` (detalle por presentación) | LIMIT | 3 | ∞ | ∞ | ∞ |
| | `results.share_link` | BOOLEAN | ✓ | ✓ | ✓ | ✓ |
| | `results.export.xlsx` · `results.export.pdf` | BOOLEAN | – | ✓ | ✓ | ✓ |
| | `results.segmentation` *(futuro)* | BOOLEAN | – | ✓ | ✓ | ✓ |
| | `results.custom_retention` *(futuro)* | BOOLEAN | – | – | – | ✓ |
| | `results.export.image` (PNG por pregunta, P-22) | BOOLEAN | – | ✓ | ✓ | ✓ |
| **Evaluaciones** | `assessments.students_per_assessment` | LIMIT | 30 | ∞ | ∞ | ∞ |
| | `assessments.export` (XLSX de notas, P-38) | BOOLEAN | – | ✓ | ✓ | ✓ |
| | `assessments.custom_retention` (retención por organización, P-37) | BOOLEAN | – | – | – | ✓ |
| **Diseño** | `design.builtin_themes` · `design.content_image` | BOOLEAN | ✓ | ✓ | ✓ | ✓ |
| | `design.custom_colors` · `design.background_image` | BOOLEAN | – | – | ✓ | ✓ |
| | `design.custom_themes` · `design.logo` · `design.hide_tribu_logo` | BOOLEAN | – | – | ✓ | ✓ |
| | `themes.share_workspace` (compartir un tema propio con el workspace, P-153) | BOOLEAN | – | – | ✓ | ✓ |
| **Colaboración** | `collab.view_comment` | BOOLEAN | ✓ | ✓ | ✓ | ✓ |
| | `collab.collaborators_per_presentation` | LIMIT | 3 | 10 | ∞ | ∞ |
| | `collab.edit` | BOOLEAN | – | – | ✓ | ✓ |
| | `workspace.roles` | BOOLEAN | – | ✓ | ✓ | ✓ |
| | `workspace.member_lite` | LIMIT | 0 | 5 | 20 | a medida |
| | `workspace.team_templates` | BOOLEAN | – | – | ✓ | ✓ |
| | `workspace.groups` · `workspace.insights` *(futuro)* | BOOLEAN | – | – | – | ✓ |
| **Seguridad** | `security.require_2fa` (el Admin exige verificación en dos pasos a los miembros, P-171) | BOOLEAN | – | – | – | ✓ |
| | `security.sso_scim` *(futuro)* · `security.audit_log` *(futuro)* | BOOLEAN | – | – | – | ✓ |
| **Pago y soporte** | `billing.bank_transfer` (solo por beneficio de organización, P-78) | BOOLEAN | – | – | – | – |
| | `billing.checkout_early_access` (comprar con el plan en `WAITLIST`; solo por beneficio a cuentas `INTERNAL`, P-168, D52) | BOOLEAN | – | – | – | – |
| | `support.level` | TIER | help_center | online | online | priority |
| | `support.custom_onboarding` *(futuro)* | BOOLEAN | – | – | – | ✓ |

**Features sumadas por las decisiones del relevamiento detallado (27-nov)**. En el seed de lanzamiento (Gratis + Completo) quedan así; Completo toma los valores de la columna Pro de arriba (P-62):

| Feature key | Tipo | Gratis | Completo | Decisión | Notas |
|---|---|---|---|---|---|
| `themes.share_workspace` | BOOLEAN | – | ✓ | P-153 | Lo usa el panel Temas (Fase 10). Al perderla, los temas ya compartidos siguen aplicados donde estaban y se pueden seguir usando en esas presentaciones, pero el resto del workspace no los ve para aplicarlos a otras (GD-3). El tema por defecto del workspace no entra todavía |
| `security.require_2fa` | BOOLEAN | – | ✓ | P-171 | Solo Completo (no está en la columna Pro de arriba: va con el plan de organización). La usa Seguridad del workspace (Fase 9). Al perderla, la exigencia se **suspende** sin borrarse y nadie queda bloqueado; al recuperarla se reanuda con un período de gracia nuevo (excepción a GD-3: no hay "contenido" que conservar en solo lectura) |
| `ai.mcp` | BOOLEAN | – | ✓ | P-167 | *futuro* hasta que salga la Fase 11; por P-70 se carga con valor en Completo recién en la versión de la grilla que acompaña ese lanzamiento |
| `ai.mcp.results` | BOOLEAN | – | ✓ | P-167 | Igual que `ai.mcp` |
| `ai.mcp.calls_per_day` | QUOTA/día | 0 | 500 (ejemplo, P-14) | P-167 | Límite diario de llamadas por organización, **editable desde la consola** sin tocar código; el consumo se cuenta en `usageCounter` con período de un día en la zona horaria de la organización. Al llegar al límite, el servidor MCP responde con el error de cuota de la Fase 11 |
| `billing.checkout_early_access` | BOOLEAN | – | – | P-168 | En **ningún plan**: solo se otorga como beneficio de organización (P-62), con motivo y fecha de fin, y deja trazabilidad. La consola solo permite otorgarla a organizaciones `INTERNAL`. `requiredPlan` es nulo, así que nunca aparece en `/planes` ni en el `UpgradeDialog` (`publicVisible = false`) |

**Link de invitación al workspace** (P-151): **no lleva feature key** y está en todos los planes. El link es solo otro canal para invitar; quien entra por él queda sujeto a los mismos límites que una invitación por email (licencias y `workspace.member_lite`), así que no hace falta otro corte por plan. Lo prende o apaga un Admin y está apagado por defecto (Fase 9).

**Features que no se muestran** (P-144): las *futuro* que solo tendría un plan que no está a la venta (`live.participant_verification_sso`, `workspace.groups`, `workspace.insights`, `security.sso_scim`, `security.audit_log`, `results.custom_retention`, `support.custom_onboarding`) se seedean con `publicVisible = false`: no aparecen en `/planes` ni como badge "Enterprise" en la app.

El grupo **Evaluaciones** lo usa la [[Spec - Evaluaciones|Fase 12]] y entra con su propia migración de seed. `assessments.custom_retention` deja a `results.custom_retention` *(futuro)* como la retención general de resultados; si Gabriel prefiere una sola feature, se unifican.

**Regla para quien implementa**: toda función nueva que se pueda limitar **se agrega primero al catálogo** (con sus valores por plan en una migración de seed) y recién después se usa con `@RequiresFeature('key')` o `useEntitlement('key')`. Un test de CI (G-49) falla si el código usa una key que no está en el catálogo.

**Regla de publicación** (P-70): una versión no se publica si una feature *futuro* (`upcoming = true`) tiene un valor distinto del nulo del tipo en un plan `ON_SALE` o `HIDDEN` (409 `GRID_UPCOMING_FEATURE_IN_PLAN`, G-54). Completo v1 incluye solo lo ya construido; lo nuevo se suma al salir.

## Flujos de usuario

### Staff de la consola (`admin.tribu.app`)

Estos flujos viven en `apps/admin` ([[Spec - Consola de administración]]). `PLATFORM_ADMIN` ya no existe: cada acción pide un permiso (`grid.edit`, `grid.publish`, `grid.publish_removals`, `promotions.manage`, `entitlements.grants`, `entitlements.restrictions`, `customers.read`) y toda mutación es un comando con vista previa, motivo y auditoría.

**G1 — Editar la grilla** (`/grid` en la consola).
- Matriz con features (filas, agrupadas como arriba) y planes (columnas), con un selector de línea (Business / Educación).
- Cada celda se edita según su tipo: toggle, número con "∞", o selector de nivel.
- Columnas: los planes no `RETIRED`, en orden, con chip de estado de venta (`DRAFT`, `HIDDEN`, `OFF_SALE`); "Mostrar retirados" suma los `RETIRED` que todavía tienen suscripciones. Columna fija "Ningún plan" y Mayús + clic para tildar un plan y todos los de mayor orden (detalle en la sección (c) de la Fase 8.2).
- Los cambios se acumulan en un **borrador**: las celdas cambiadas se resaltan y el contador dice "3 cambios sin publicar".
- "Ver diferencias": tabla Hoy / Nuevo / Diferencia por celda (estándar del proyecto para pantallas de cambio), más el impacto por plan y por moneda (suscripciones pagas que conservan lo anterior) y los cambios de estructura (planes nuevos, retiros y migraciones).
- "Publicar" exige que los nombres y descripciones de planes y features estén en `es-419` y en `en`; si solo falta `pt-BR`, publica y el panel avisa "Falta la traducción al portugués" (I18N-41).
- "Publicar" pide una nota obligatoria ("Sumamos exportación a Básico") y una confirmación. Si el borrador **quita** algo a un plan, la confirmación avisa: "N suscripciones pagas conservan lo anterior hasta renovar (GD-2)". Publicar es el comando `GRID_PUBLISH`: alcanza `grid.publish` si solo agrega; si quita algo a un plan con suscripciones pagas hace falta `grid.publish_removals`. No se publica con celdas faltantes (409 `GRID_INCOMPLETE`, F82-50) ni con una feature *futuro* en un plan a la venta (G-54).
- Si otra persona guardó el borrador antes (409 `DRAFT_CHANGED`), el editor re-aplica los cambios propios que no chocan y marca los que chocan para elegir (F82-51).
- "Historial": versiones publicadas con autor, fecha, nota y diferencias, y "Restaurar como borrador".

**G2 — Gestionar el catálogo**: alta de features nuevas con key, nombre visible es/en (pt opcional), descripción para el tooltip de `/planes`, grupo, tipo, orden, si es visible en la página pública y si está marcada como *futuro* (en ese caso, si además es visible, se muestra "Próximamente" en `/planes`; una *futuro* no visible no aparece en ningún lado, P-144).

**G3 — Crear una promoción** (`/promotions` en la consola).
- **Datos**: nombre interno, nombre visible es/en (pt opcional; "Pro gratis en marzo"), fechas de inicio y fin con zona horaria y la **grilla de lo que otorga** (una sub-grilla con solo las features que suben y sus valores).
- **Audiencia**, combinable:
  - planes (uno o varios; nunca `DRAFT`, y con el aviso "no se venden: solo alcanza a quienes ya los tienen" si son `OFF_SALE` o `RETIRED`, R82.22);
  - línea;
  - países;
  - antigüedad de la organización ("organizaciones creadas hace menos de N días", medida desde la creación de la organización, D38);
  - "dueño sin prueba previa": la persona dueña no tuvo antes una prueba en otro workspace (una prueba por persona, D46);
  - "solo cuentas creadas durante la promoción";
  - por código promocional, con máximo de canjes y duración del beneficio desde el canje (por ejemplo 60 días).
- **Ejemplo: la prueba de Completo** (P-65, P-77): promoción permanente "Prueba de Completo por 7 días" con audiencia "organizaciones creadas hace menos de 7 días" **y** "dueño sin prueba previa". Los alumnos sin workspace y los pilotos no entran. Se extiende desde la consola con "Regalar plan por N días" (un beneficio equivalente a Completo).
- **Vista previa**: "Alcanza hoy a 1.240 organizaciones", con algunos ejemplos.
- **Estados**: borrador → programada → activa → terminada, más "Pausar" y "Terminar ahora".
- El badge de marketing es opcional y se muestra en `/planes` y en la app ("Hasta el 31/03: Básico incluye exportación").
- Publicar la promoción exige el nombre visible y el badge (si lo tiene) en `es-419` y en `en`; si solo falta `pt-BR`, publica con aviso (I18N-41).

**G4 — Beneficio a una organización** (ficha del cliente en la consola, `/customers/:orgId`).
- "Agregar beneficio": features con valor **o equivalente a un plan** ("Completo hasta el 31/12", H-15), fecha de fin obligatoria (salvo el beneficio de piloto) y motivo ("Acuerdo comercial con Instituto X"). Cada beneficio guarda su origen (`source`: `MANUAL`, `PILOT`, `PREPAID`, `TRIAL` o `PROMOTION`) y la referencia al objeto que lo creó (`sourceRef`, D60). Desde la consola solo se crean `MANUAL`; los demás los crea el use case que corresponde.
- **Beneficio de preventa**: lo crea `presale:record-invoice` para una venta no piloto (sección "Preventa"), con `source = PREPAID`, `sourceRef` = la venta, `planCode = COMPLETE` y `gridVersionId`. "Terminar beneficio" sobre él no existe en la ficha: se cierra con `presale:refund` (que lo deja con `endedReason = REVOKED`) o con la importación (`REPLACED`).
- **Beneficio de piloto**: `pilot:enroll` (Fase 8.2) crea un beneficio equivalente a Completo con `source = PILOT` y **sin fecha de fin**. En D-AC, `checkout:open-ars` le fija `endsAt = D-FB`; desde ahí solo se extiende (`pilot:extend-benefit`), nunca se acorta.
- Otorgar `billing.bank_transfer` (Net-30) exige además el permiso `billing.fiscal` (D49).
- "Agregar restricción": features que se bloquean, con motivo. Sin fecha o con fecha.
- Todo queda auditado en `adminAuditLog`.

**G5 — Simular**: el admin elige una organización y una fecha (hoy o futura) y ve la **grilla efectiva** con el origen de cada celda (plan v12, promoción "Pro en marzo", beneficio, restricción) y su vencimiento. Sirve para soporte ("¿por qué este cliente no puede exportar?").

### Cliente

**G6 — Ver lo que tengo**: en Configuración → Plan está la grilla de mi organización. Cada fila con algo extra lleva un chip: "Incluido por la promoción *Pro en marzo* hasta el 31/03" o "Beneficio especial hasta el 31/12".

**G7 — Canjear un código**: se puede ingresar en Configuración → Plan o en el checkout. Si da features, aparecen al instante con su vencimiento; si da descuento, lo aplica la Fase 8.

**G8 — Fin de una promoción o beneficio**:
- 7 días antes y 1 día antes llega el aviso `plan.entitlement_expiring` ([[Spec - Notificaciones]]) por email y dentro de la app: "Tu acceso a *Exportar a Excel* termina el 31/03. Pásate a Básico para conservarlo". Si el beneficio dura 7 días o menos (la prueba), hay **un solo aviso, 1 día antes** (P-86), más el contador visible en la app.
- Al vencer, lo creado con esa función **se conserva en solo lectura** (GD-3): un tema propio se sigue viendo en las presentaciones que lo usan pero no se edita ni se aplica a otras; los resultados históricos extra se siguen viendo hasta el vencimiento y después vuelve a regir el límite del plan.
- La sesión en vivo en curso nunca se corta.

**G9 — `/planes` y paywalls**: la tabla comparativa pública **se genera desde la versión vigente** de la grilla con **solo los planes `ON_SALE`** y las filas `publicVisible` con valor en alguno de ellos (más las *futuro* visibles; nunca las no visibles, P-144), y muestra las promociones públicas activas. Un plan `HIDDEN` solo se ve en la página de su link de acceso (`GET /api/public/plans/access/:token`). El modal de upgrade indica `requiredPlan`: el plan `ON_SALE` de menor orden que incluye la feature, o `null` si ninguno la incluye ("Habla con nosotros", R82.20).

## Patrones de diseño usados

- **Specification**: `EntitlementPolicy.check(org, featureKey, ctx)` → `Allowed { value, source, expiresAt } | Denied { minimumPlan }`. Es la única puerta: la usan los guards (`@RequiresFeature`), los use cases (para límites numéricos) y el front (`useEntitlement`).
- **Chain of Responsibility + Composite**: `EntitlementResolver` recorre los `EntitlementLayerProvider` (`PinnedPlanLayer`, `CurrentPlanLayer`, `PromotionLayer`, `OrganizationGrantLayer`) y combina sus resultados. `OrganizationGrantLayer` expande los beneficios equivalentes a un plan con la columna vigente de ese plan; para un beneficio `PREPAID`, con la unión de esa columna y la de su `gridVersionId` (D66). Después aplica `RestrictionLayer`, que pisa todo. Sumar una capa nueva (por ejemplo "beneficios por referidos") es agregar un provider.
- **Strategy por tipo de valor**: `BooleanMerge`, `LimitMerge`, `QuotaMerge` y `TierMerge`, registradas por `FeatureValueType`.
- **Value Object**: `FeatureValue` (discriminated union tipada con zod), `FeatureKey` (validada contra el catálogo) y `DateWindow` (inicio/fin con zona).
- **Versionado inmutable (Memento)**: `PlanGridVersion` no se modifica una vez publicada. Publicar crea una versión nueva. La suscripción guarda `gridVersionId`. Restaurar crea un borrador nuevo a partir de una versión vieja.
- **State**: `Promotion` (`DRAFT → SCHEDULED → ACTIVE → ENDED`, más `PAUSED`), con transiciones automáticas por jobs (`JobScheduler`, Fase 3).
- **Cache con invalidación por evento**: el entitlement efectivo por organización se guarda en `KeyValueStore` (`ent:{orgId}`, TTL 5 minutos). Se invalida con `GridPublished`, `PromotionStateChanged`, `OrganizationGrantChanged` y `SubscriptionChanged`. Cuando el TTL más cercano de una capa vence antes, el cache usa ese TTL.

## Contratos

```ts
export const FeatureValueType = z.enum(['BOOLEAN', 'LIMIT', 'QUOTA', 'TIER'])
export const GrantSource = z.enum(['MANUAL', 'PILOT', 'PREPAID', 'TRIAL', 'PROMOTION'])
export const GrantEndedReason = z.enum(['REVOKED', 'REPLACED'])
export const FeatureValue = z.discriminatedUnion('type', [
  z.object({ type: z.literal('BOOLEAN'), enabled: z.boolean() }),
  z.object({ type: z.literal('LIMIT'), limit: z.union([z.number().int().min(0), z.literal('UNLIMITED')]) }),
  z.object({ type: z.literal('QUOTA'), limit: z.union([z.number().int().min(0), z.literal('UNLIMITED')]), period: z.enum(['DAY', 'MONTH']) }),
  z.object({ type: z.literal('TIER'), tier: z.string() }),
])
export const EntitlementSource = z.discriminatedUnion('kind', [
  z.object({ kind: z.literal('PLAN'), planCode: PlanCode, gridVersion: z.number().int() }),
  z.object({ kind: z.literal('PROMOTION'), promotionId: z.string().uuid(), displayName: z.string() }),
  z.object({ kind: z.literal('GRANT'), grantId: z.string().uuid(), grantSource: GrantSource, planCode: PlanCode.nullable(), gridVersion: z.number().int().nullable(), reason: z.string() }),
  z.object({ kind: z.literal('RESTRICTION'), reason: z.string() }),
])
export const EffectiveEntitlement = z.object({ key: z.string(), value: FeatureValue, source: EntitlementSource, expiresAt: z.string().datetime().nullable(), usage: z.number().int().optional() })
export const PromotionAudience = z.object({ planCodes: z.array(PlanCode).optional(), lines: z.array(z.enum(['BUSINESS', 'EDUCATION'])).optional(), countries: z.array(z.string().length(2)).optional(), organizationMaxAgeDays: z.number().int().optional(), ownerWithoutPriorTrial: z.boolean().default(false), onlyAccountsCreatedDuring: z.boolean().default(false), viaCode: z.object({ code: z.string(), maxRedemptions: z.number().int().nullable(), benefitDays: z.number().int() }).optional() })
export const OrganizationGrantRequest = z.object({ kind: z.enum(['GRANT', 'RESTRICTION']), featureKey: z.string().nullable(), value: FeatureValue.nullable(), planCode: PlanCode.nullable(), startsAt: z.string().datetime(), endsAt: z.string().datetime().nullable(), reason: z.string().trim().min(10).max(500) })
```

`PlanCode` es el de `packages/contracts/src/admin` (Fase 8.2). `OrganizationGrantRequest` exige exactamente uno de `featureKey` (con `value`) o `planCode` (beneficio equivalente a plan, solo con `kind = GRANT`), y `endsAt` en todo beneficio; el único sin fin es el de piloto, que crea `pilot:enroll` con `source = PILOT` (G-32, G-53, G-56). `PromotionAudience.planCodes` no admite planes `DRAFT` (R82.22). El `source` lo pone el use case que crea el beneficio, no el cliente de la API: `OrganizationGrantRequest` siempre crea `MANUAL`, y `PREPAID` solo lo crean los comandos de preventa. Un `planCode` inexistente responde 400 `VALIDATION_ERROR` (`issues[].path = planCode`); el beneficio no pasa por `PlanPurchasability`, así que un plan conocido en cualquier estado de venta salvo `DRAFT` se puede regalar. `EntitlementSource.gridVersion` solo viene con `grantSource = PREPAID` (la versión de la venta).

Los nombres y descripciones de planes y features, y el `displayName` y el `marketingBadge` de las promociones, usan `LocalizedTextSchema` (`packages/contracts/src/locale.ts`: claves `es-419` y `en` obligatorias, `pt-BR` opcional; R-I18N.18, P-48).

## Backend (módulo `entitlements`)

### Schema (migración `0008a_entitlements`)

```ts
feature:              key varchar(60) pk, groupKey varchar(30), type varchar(8), tierOrder jsonb null, name jsonb (LocalizedText), description jsonb (LocalizedText), publicVisible boolean, upcoming boolean, sortOrder int, createdAt
planGridVersion:      id serial pk, version int unique, status varchar(10) (DRAFT/PUBLISHED/ARCHIVED), note text, createdBy → staffUser, publishedAt null
planGridCell:         versionId → planGridVersion, line varchar(10), planCode → plan, featureKey → feature, value jsonb; pk (versionId, line, planCode, featureKey)
subscription +=       gridVersionId → planGridVersion
plan:                 la define la Fase 8.2 (code, kind, saleStatus, checkoutMode, sortOrder, name y description LocalizedText…)
promotion:            id uuid pk, internalName, displayName jsonb (LocalizedText), status varchar(10), startsAt, endsAt, timezone varchar(40), audience jsonb, marketingBadge jsonb null (LocalizedText), createdBy → staffUser, createdAt
promotionGrant:       promotionId → promotion (cascade), featureKey → feature, value jsonb; pk (promotionId, featureKey)
promotionRedemption:  promotionId → promotion, organizationId → organization, ownerUserId → user null, redeemedAt, expiresAt; pk (promotionId, organizationId)
organizationGrant:    id uuid pk, organizationId → organization, featureKey → feature null, value jsonb null, planCode → plan null, kind varchar(11) (GRANT/RESTRICTION),
                      source varchar(9) (MANUAL/PILOT/PREPAID/TRIAL/PROMOTION), sourceRef uuid null, gridVersionId → planGridVersion null,
                      reason text, startsAt, endsAt null, endedReason varchar(8) null (REVOKED/REPLACED), createdBy → staffUser null, createdAt
                      check: exactamente uno de featureKey o planCode; planCode solo con kind = GRANT; endsAt no nulo salvo RESTRICTION o source = PILOT;
                             gridVersionId no nulo si y solo si source = PREPAID (y entonces planCode no nulo); endedReason solo con endsAt no nulo
usageCounter:         organizationId, featureKey, periodStart; pk(...), used int
```

Ninguna columna de fecha (`createdAt`, `startsAt`, `redeemedAt`…) tiene `default now()`: las escribe la aplicación con el `Clock` (C7). `entitlementAudit` ya no existe: la auditoría es `adminAuditLog` de la Fase 8.2 (CD-16).

`organizationGrant.gridVersionId` apunta a `planGridVersion`, como `subscription.gridVersionId` (la iteración 5 del plan lo escribía `uuid`; se alinea con la clave `serial` de la tabla). `endedReason` lo escribe quien cierra un beneficio **antes** de su `endsAt` original: `REVOKED` (`grants:end`, `presale:refund`) o `REPLACED` (la importación de la preventa cierra el `PREPAID`; `presale:activate-coverage` cierra el `PILOT`). Un beneficio que vence por fecha queda con `endedReason` nulo.

Para las promociones con `ownerWithoutPriorTrial`, la primera vez que una organización entra en la audiencia se escribe su fila de `promotionRedemption` con `ownerUserId` y `expiresAt`. Esa fila hace cumplir "una prueba por persona" (D46) y fija el vencimiento por antigüedad (G-23).

Hay una sola versión `PUBLISHED` vigente (índice único parcial). Las versiones viejas quedan `ARCHIVED` pero siguen referenciadas por suscripciones fijadas.

### Endpoints

Las rutas `/api/admin/*` existen solo en el proceso `api-admin` (`admin.tribu.app`, CD-2 de la Fase 8.2), exigen sesión de staff con 2FA y declaran un permiso; sus mutaciones siguen el patrón de comandos con vista previa de esa spec.

| Método | Ruta | Actor | Use case |
|---|---|---|---|
| GET | `/api/entitlements` | org actual | `GetEffectiveEntitlements` (con origen y vencimiento) |
| POST | `/api/entitlements/redeem` | org actual | `RedeemPromotionCode` |
| GET | `/api/public/plans?line=` | público | `GetPublicPlanGrid` (versión vigente, solo planes `ON_SALE`, + promociones públicas activas) |
| GET | `/api/public/plans/access/:token` | público | `GetPlanAccessLink` (tarjeta y columna del plan del link; 404 si no es válido) |
| GET / PUT | `/api/admin/grid/draft` | `grid.edit` | `GetGridDraft`, `UpdateGridDraftCells` |
| GET | `/api/admin/grid/draft/diff` | `grid.edit` | `DiffGridDraft` (+ impacto por plan y moneda, y cambios de estructura) |
| POST | `/api/admin/actions/preview` · `/confirm` con `GRID_PUBLISH` | `grid.publish` o `grid.publish_removals` según el diff | `PublishGridVersion { note }` |
| GET / POST | `/api/admin/grid/versions` · `/:v/restore` | `grid.edit` | `ListGridVersions`, `RestoreGridVersionAsDraft` |
| CRUD | `/api/admin/features` | `grid.edit` | `ManageFeatureCatalog` |
| CRUD | `/api/admin/promotions` · POST `/:id/schedule` · `/pause` · `/resume` · `/end` · GET `/:id/audience-preview` | `promotions.manage` | `ManagePromotions` |
| CRUD | `/api/admin/customers/:orgId/grants` | `entitlements.grants` / `entitlements.restrictions` (más `billing.fiscal` para `billing.bank_transfer`) | `ManageOrganizationGrants` |
| GET | `/api/admin/customers/:orgId/entitlements?at=` | `customers.read` | `SimulateEntitlements` |

### Jobs

- `promotion.activate` y `promotion.end`, programados al pasar a `SCHEDULED`.
- `entitlement.expiry-notice`: diario. Busca vencimientos en 7 y 1 días (solo el de 1 día para beneficios de 7 días o menos, P-86) y escribe un `NotificationIntent` `plan.entitlement_expiring` en el outbox; el módulo `notification` lo entrega por email y en la app (NOT-54 detalla el envío agrupado).
- `subscription.renew`: al renovar, mueve `gridVersionId` a la versión vigente. Una extensión de cobertura de la preventa (D72) no es una renovación y no lo mueve.

## Frontend

- **Consola (`apps/admin`, [[Spec - Consola de administración|Fase 8.2]])**: los componentes que antes vivían en `/admin` de la app se mudan acá; `apps/web` no incluye ninguno.
  - `PlanGridEditor`: TanStack Table v8 con columnas fijas, celdas editables según el tipo, resaltado de cambios y barra "N cambios sin publicar · Ver diferencias · Publicar"; columna "Ningún plan", Mayús + clic, chips de estado de venta, "Mostrar retirados" y rebase ante `DRAFT_CHANGED`.
  - `GridDiffDialog`: tabla Hoy / Nuevo / Diferencia, más el aviso de impacto.
  - `GridHistory`.
  - `FeatureCatalogPage`.
  - `PromotionForm`: sub-grilla de lo que otorga, constructor de audiencia y vista previa con conteo.
  - `OrganizationEntitlementsPage`, con `SimulateEntitlements` y chips de origen. El beneficio de preventa muestra "Preventa · grilla v{n}" y su fin de cobertura; si está en resguardo (D72), el chip "Vencido, sigue vigente hasta abrir el cobro".
- **App**:
  - `PlanOverview` en Configuración → Plan: grilla efectiva con chips de origen y vencimiento.
  - `RedeemCodeField`.
  - `Banner` (preset `PlanBanner`): aviso 7 días antes (1 día antes en beneficios de 7 días o menos, junto al contador de la prueba).
  - `ReadOnlyBecauseExpired`: badge en el contenido creado con una feature vencida.
- **Marketing**: `ComparisonTable` lee `GetPublicPlanGrid`. Las features *futuro* visibles muestran "Próximamente" y las promociones públicas, su badge; las no visibles no llegan en la respuesta (P-144).

## Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional.

### Resolución (el corazón)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-01 | Free con `results.export.xlsx` = – y una promoción activa que lo da a Free | Se resuelve | `enabled: true`, origen PROMOTION y `expiresAt` = fin de la promoción | U | `entitlement-resolver.spec › promo suma` |
| G-02 | Básico con `collab.collaborators_per_presentation` = 10 y un beneficio de organización = 25 | Se resuelve | 25, origen GRANT | U | `… › grant mayor` |
| G-03 | Plan = ∞ y una promoción = 50 | Se resuelve | ∞, origen PLAN (la promoción no empeora). Excepción: al terminar la promoción rige G-38 (lo extra queda en solo lectura) | U | `… › promo no empeora` |
| G-04 | Cualquier combinación de capas que habilita `results.export.xlsx` y una RESTRICTION de la organización | Se resuelve | `enabled: false`, origen RESTRICTION | U | `… › restricción gana` |
| G-05 | `support.level`: plan = online y promoción = priority | Se resuelve | priority (TIER por orden) | U | `… › tier` |
| G-06 | Dos promociones activas con valores 20 y 30 | Se resuelve | 30, y el origen es la promoción que da 30 | U | `… › dos promos` |
| G-07 | Empate exacto de valor entre plan y promoción | Se resuelve | El origen reportado es el PLAN (es el que no vence) | U | `… › empate prefiere plan` |
| G-08 | Una feature sin celda para el plan en la versión | Se resuelve | Se toma como el valor "nulo" del tipo (false, 0 o el tier más bajo) y se loguea WARN | U | `… › celda faltante` |
| G-09 | 1.000 resoluciones seguidas para la misma organización | Se miden | p95 < 5 ms con cache caliente; un solo cálculo hasta que algo lo invalida | NF, I | `entitlement-cache.int` |

### Versionado y suscripciones (GD-2)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-10 | Una suscripción Básico fijada a la v3, con `results.export.xlsx` ✓, y la v4 que se lo quita a Básico | Se publica la v4 | Esa organización sigue con ✓ (origen PLAN v3) hasta renovar | I | `grid-versioning.int › quita no afecta vigentes` |
| G-11 | La misma suscripción | Renueva | Pasa a la v4 y pierde la exportación. El contenido exportado antes sigue descargable mientras el link no venza | I | `… › renovación migra versión` |
| G-12 | Una suscripción fijada a la v3 y una v4 que **agrega** `qa.moderation` a Básico | Se publica la v4 | La organización obtiene `qa.moderation` al instante (máximo entre v3 y v4) | I | `… › agregado aplica al instante` |
| G-13 | Una organización en el plan con `kind = FREE` (sin suscripción) | Se publica una versión nueva | Usa la versión nueva al instante | I | `… › free sigue vigente` |
| G-14 | Una versión publicada | Se llama `PUT /api/admin/grid/draft` con el `versionId` de esa versión publicada | 409 `GRID_VERSION_IMMUTABLE` | I | `… › inmutable` |
| G-15 | Un borrador con cambios | Se confirma `GRID_PUBLISH` sin nota | 400; la nota es obligatoria | I | `… › nota obligatoria` |
| G-16 | Un borrador que quita una feature a Básico | Se pide el diff | Incluye "N suscripciones pagas conservan lo anterior hasta renovar", con N exacto | I | `… › impacto en diff` |
| G-17 | La v2 archivada | Se la restaura | Se crea un borrador igual a la v2. La vigente no cambia hasta publicar | I | `… › restaurar` |
| G-18 | Dos admins publicando el mismo borrador con `draftRevision` = 7 | Compiten | Solo uno publica (la revisión pasa a 8); el otro recibe 409 `DRAFT_CHANGED` y tiene que revisar el diff | I | `… › concurrencia` |

### Promociones (GD-4)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-19 | Una promoción programada para el 01/03 00:00 (America/Argentina/Buenos_Aires) | Llega esa hora | Pasa a ACTIVE (job) y las organizaciones alcanzadas ven el beneficio en menos de 1 minuto (invalidación del cache) | I (FakeClock) | `promotions.int › activación programada` |
| G-20 | Una promoción activa | Llega `endsAt` | Pasa a ENDED, se invalida el cache y deja de aplicar | I | `… › fin programado` |
| G-21 | Audiencia `planCodes=[BASIC]` (códigos de ejemplo: los planes son datos) | Se resuelve para Free y para Básico | Solo Básico la recibe | U | `promotion-audience.spec › por plan` |
| G-22 | Audiencia `lines=[EDUCATION], countries=[AR]` | Se resuelve para una organización Business de AR y una Educación de AR | Solo la de Educación | U | `… › segmento` |
| G-23 | Promoción "Prueba de Completo por 7 días": audiencia `organizationMaxAgeDays=7` y `ownerWithoutPriorTrial=true` | Se resuelve para una organización de 3 días, una de 10 días y una de 2 días cuya dueña ya tuvo la prueba en otro workspace | Solo la de 3 días. Su beneficio vence cuando la organización cumple 7 días (no al fin de la promoción); la de 2 días no la recibe (D46) | U, I | `… › prueba por antigüedad y dueño` |
| G-24 | `onlyAccountsCreatedDuring=true` | Una cuenta creada antes del inicio | No la recibe | U | `… › solo cuentas nuevas` |
| G-25 | Una promoción por código con `benefitDays=60` y `maxRedemptions=100` | Una organización canjea | Recibe el beneficio desde el canje por 60 días (aunque la promoción termine antes, se respeta lo prometido) | I | `promo-code.int › canje` |
| G-26 | La misma organización | Canjea el mismo código dos veces | La segunda da 409 `ALREADY_REDEEMED`, sin extender el plazo | I | `… › doble canje` |
| G-27 | El canje número 101 | Se intenta | 409 `CODE_EXHAUSTED`. Con 100 canjes concurrentes no se pasa de 100 (bloqueo de fila) | I | `… › máximo concurrente` |
| G-28 | Un código inexistente, vencido o pausado | Se canjea | 404 `PROMO_CODE_INVALID`, mismo cuerpo en los tres casos y "Ese código no es válido" | I | `… › código inválido` |
| G-29 | Una promoción en DRAFT | Se previsualiza la audiencia | Devuelve el conteo exacto de organizaciones alcanzadas hoy y 5 ejemplos | I | `promotions.int › preview audiencia` |
| G-30 | Una promoción activa | Se pausa y después `POST /api/admin/promotions/:id/resume` | Deja de aplicar al instante; al reanudar vuelve a aplicar y las fechas no se corren. Si venció mientras estaba PAUSED, pasa a ENDED y `resume` da 409 | I | `… › pausa` |
| G-31 | Una promoción con `endsAt <= startsAt` o sin features | Se guarda | 400 con el campo marcado | U | `contracts › Promotion` |

### Beneficios y restricciones por organización

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-32 | Un beneficio sin fecha de fin | Se guarda | 400: el beneficio exige fecha de fin (las restricciones no, y el de piloto, `source = PILOT`, tampoco: G-56) | U | `contracts › OrganizationGrant` |
| G-33 | Un beneficio `collab.edit` hasta el 31/12 | Se resuelve el 30/12 y el 01/01 | ✓ con origen GRANT; después, el valor del plan | I (FakeClock) | `org-grants.int › vencimiento` |
| G-34 | Una restricción `results.export.xlsx` a una organización Pro | Intenta exportar | 403 `FEATURE_RESTRICTED` con el mensaje "Contacta a soporte" (no el paywall de upgrade) | I, E | `… › restricción` |
| G-35 | Cualquier alta, baja o cambio de grilla, promoción, beneficio o restricción | Se guarda | Queda una fila en `adminAuditLog` (Fase 8.2) con actor, acción, motivo y diff | I | `admin-audit.int` |

### Fin de beneficios y contenido (GD-3)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-36 | Un beneficio de 30 días que vence en 7 días y en 1 día | Corre el job diario | Se encola exactamente un `plan.entitlement_expiring` por umbral y por feature (idempotente), por email y en la app; NOT-54 detalla el envío agrupado | I | `expiry-notice.int` |
| G-37 | Un tema propio creado durante una promoción de `design.custom_themes` | Termina la promoción | Las presentaciones que lo usan lo siguen mostrando. Editarlo o aplicarlo a otra presentación da 402 con el paywall. No se borra nada | I, E | `post-promo.int › tema solo lectura` |
| G-38 | Resultados de 6 sesiones vistos con una promoción de `results.history_sessions = ∞` | Termina la promoción | Se ven las 3 más recientes; el resto vuelve al paywall de la Fase 8. Los datos siguen intactos | I | `… › historial vuelve al límite` |
| G-39 | Una sesión en vivo en curso cuando vence un beneficio que usa | Vence | La sesión sigue sin cortes; el límite aplica después (regla de la Fase 8) | I | `… › no corta en vivo` |
| G-40 | Contenido en solo lectura por un beneficio vencido | Se mira en la app | Lleva el badge "Disponible en Pro · Solo lectura" y un CTA de upgrade | E | `post-promo.e2e › badge` |

### Panel de administración y vistas del cliente

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-41 | Una persona que entra a la grilla, las promociones o los beneficios | Llama a `/admin/*` o `/api/admin/*` en `tribu.app`; a `admin.tribu.app` sin sesión de staff; y con sesión de staff sin el permiso | 404 en `tribu.app` (rutas no registradas); 401 sin sesión de staff; 403 sin el permiso | I, E | `admin-access.int` |
| G-42 | El editor de la grilla | Se cambia una celda | Se resalta, el contador sube y no hay cambios en la grilla pública hasta publicar | E | `plan-grid-editor.e2e › borrador` |
| G-43 | Una celda LIMIT | Se escribe "-5" o texto | Se marca como inválida y no entra al borrador. "∞" se elige con un botón | E | `… › validación` |
| G-44 | Una organización con un chip de promoción | Abre Configuración → Plan | Ve "Incluido por la promoción *X* hasta el dd/mm" en esa fila | E | `plan-overview.e2e` |
| G-45 | La simulación con una organización y una fecha futura | Se ejecuta | Muestra la grilla efectiva de esa fecha con el origen de cada celda, coherente con G-01 a G-08 | I | `simulate.int` |
| G-46 | Una feature marcada *futuro* y visible | Se mira `/planes` | Aparece con "Próximamente" y no se puede usar en la app aunque el plan la tenga | E, I | `public-grid.e2e › upcoming` |
| G-47 | Una versión recién publicada | Se recarga `/planes` (SSR con revalidación) | La tabla refleja la versión nueva en menos de 60 s | E | `public-grid.e2e › revalidación` |
| G-48 | Una promoción pública activa con badge | Se mira `/planes` | El badge aparece en la tarjeta y en la fila correspondiente | E | `public-grid.e2e › badge promo` |

### Consistencia del código con el catálogo

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-49 | Un `@RequiresFeature('x')` o `useEntitlement('x')` con una key que no está en el catálogo seedeado | Corre CI | Falla con la lista de keys desconocidas | U (script) | `ci › feature-keys` |
| G-50 | Una feature del catálogo que ningún código usa y no es *futuro* | Corre CI | WARN (no falla) en el reporte | U (script) | `ci › feature-keys-unused` |

### Revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-51 | Una cuenta con 10 canjes fallidos en la última hora | Intenta el 11.º | 429 `TOO_MANY_ATTEMPTS` con `Retry-After`; los códigos de promociones y de beneficios comparten un único espacio de nombres | I | `… › rate limit canje` |

### Plan maestro, iteraciones 2 a 4

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-52 | Un beneficio equivalente a Completo (`planCode = COMPLETE`, `featureKey` nulo) hasta el 31/12 en una organización Gratis | Se publica una versión que agrega `qa.moderation` a Completo | La organización la obtiene al instante con origen GRANT: el resolver expande el beneficio con la columna vigente de Completo, sin copiar celdas (H-15) | I | `org-grants.int › equivalente a plan` |
| G-53 | Un beneficio con `planCode` y `featureKey` a la vez, uno sin ninguno de los dos, y una restricción con `planCode` | Se guardan | 400 con el campo marcado; el `check` de la base también lo impide | U, I | `contracts › OrganizationGrant` |
| G-54 | Un borrador con `ai.generations` (`upcoming = true`) en 5 por mes en Completo (`ON_SALE`) | Se confirma `GRID_PUBLISH` | 409 `GRID_UPCOMING_FEATURE_IN_PLAN` con la celda; la misma feature con valor en un plan `DRAFT` u `OFF_SALE` no bloquea (P-70) | I | `grid-publish.int › futuro en plan a la venta` |
| G-55 | La prueba de 7 días de una organización creada el 01/03 a las 10:00, y un beneficio de 30 días | Corre el job diario hasta el fin de cada uno | La prueba recibe un solo `plan.entitlement_expiring`, el 07/03 (1 día antes), y ninguno a 7 días; el beneficio de 30 días recibe los dos (P-86) | I (FakeClock) | `expiry-notice.int › prueba un solo aviso` |
| G-56 | Una organización inscripta con `pilot:enroll` | Se consulta su beneficio y se resuelve | Beneficio equivalente a Completo con `source = PILOT`, `sourceRef` = su inscripción de piloto y `endsAt` nulo; rige sin vencer hasta que `checkout:open-ars` le fija `endsAt` = D-FB | I | `org-grants.int › piloto sin fin` |
| G-57 | El beneficio de piloto con `endsAt` = 05/07/2028 | Se intenta moverlo al 01/07 y después al 31/07 | El primero da 400 `VALIDATION_ERROR` en `endsAt` (nunca se acorta); el segundo se aplica y se reenvía `plan.pilot_benefit_end_date` con la fecha nueva | I | `org-grants.int › piloto solo se extiende` |

### Preventa: beneficio `PREPAID` (iteraciones 5 y 6 y revisión crítica 6)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-58 | Una venta no piloto registrada con `presale:record-invoice` el día en que rige la grilla `v3` | Se consulta el beneficio creado | `kind = GRANT`, `planCode = COMPLETE`, `featureKey` nulo, `source = PREPAID`, `sourceRef` = la venta, `gridVersionId` = `v3`, `startsAt` y `endsAt` = la cobertura | I | `org-grants.int › preventa` |
| G-59 | Ese beneficio con `gridVersionId = v3`; `v4` le suma `qa.moderation` a Completo y `v5` le quita `results.export.pdf` y baja `collab.collaborators_per_presentation` de ∞ a 10 | Se resuelve con `v5` vigente, antes de importar | Tiene `qa.moderation` (unión, de `v4` y `v5`), conserva `results.export.pdf` (de `v3`) y `collab.collaborators_per_presentation` = ∞ (GD-1); el origen es GRANT con `grantSource = PREPAID` y `gridVersion = 3` | U, I | `entitlement-resolver.spec › preventa unión de versiones` |
| G-60 | Un beneficio con `source = MANUAL` y `gridVersionId`, y uno `PREPAID` sin `gridVersionId` | Se guardan | 400 `VALIDATION_ERROR` y el `check` de la base también lo impide; un `OrganizationGrantRequest` con `source = PREPAID` en el cuerpo se ignora y crea `MANUAL` | U, I | `contracts › OrganizationGrant preventa` |
| G-61 | La venta de G-58 importada con `v5` vigente | `presale:import` | `subscription.gridVersionId = v3` (no `v5`); el beneficio `PREPAID` queda con `endsAt` = el instante de la importación y `endedReason = REPLACED`; el resultado del resolver es el mismo de G-59 sin el beneficio. Al renovar, la suscripción pasa a `v5` y pierde `results.export.pdf` | I | `grid-versioning.int › importada conserva versión de la venta` |
| G-62 | Una suscripción importada con `gridVersionId = v3` y `v5` vigente | El job `presale:extend-pending-coverage` le extiende el período 30 días | `currentPeriodEnd` + 30 días; `gridVersionId` sigue en `v3` (una extensión no es una renovación) | I | `… › extensión no mueve versión` |
| G-63 | `checkoutOpenedAt` null; un beneficio `PREPAID` con `endsAt` ayer y `endedReason` nulo, y otro cerrado por `presale:refund` (`endedReason = REVOKED`) | Se resuelve para cada organización | La primera conserva Completo (resguardo de D72) y se levanta una sola alerta en O4; la segunda vuelve a su plan, sin alerta. Con `checkoutOpenedAt` registrado, la primera también vuelve a su plan | I (FakeClock) | `org-grants.int › resguardo solo para vencidos` |

### Decisiones del relevamiento detallado (P-144, P-151, P-153, P-167, P-168)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-64 | Una feature *futuro* con `publicVisible = false` (`security.sso_scim`) y otra *futuro* visible | Se llama `GET /api/public/plans` y se abre `/planes` | La primera no viene en la respuesta ni aparece en la tabla; la segunda aparece con "Próximamente" (P-144) | I, E | `public-grid.e2e › futuro oculto` |
| G-65 | El seed de lanzamiento | Se resuelve `themes.share_workspace` para una organización Gratis y otra Completo | Gratis: falso; Completo: verdadero, origen PLAN (P-153) | I | `entitlement-resolver.int › compartir tema` |
| G-66 | Un tema compartido con el workspace por una organización con un beneficio de `themes.share_workspace` que vence | Pasa la fecha de fin | Las presentaciones que ya usan el tema lo conservan; el tema deja de aparecer para el resto del workspace al elegir tema, y "Compartir con el workspace" abre el `UpgradeDialog` (GD-3) | I, E | `org-grants.int › tema compartido vencido` |
| G-67 | Un borrador que pone `ai.mcp` = ✓ en Completo (`ON_SALE`) mientras sigue *futuro* | Se confirma `GRID_PUBLISH` | 409 `GRID_UPCOMING_FEATURE_IN_PLAN`; al quitarle *futuro* en la versión de lanzamiento de la Fase 11, se publica (P-70, P-167) | I | `grid-publish.int › mcp futuro` |
| G-68 | Completo con `ai.mcp.calls_per_day` = 500 y una organización con 500 llamadas hoy | Hace la llamada 501 y, después, el staff sube el valor a 800 y publica | La 501 se rechaza con el error de cuota; después de publicar, la siguiente llamada pasa sin reiniciar el contador; a las 00:00 de la zona horaria de la organización el consumo vuelve a 0 | I (FakeClock) | `usage-counter.int › mcp por día` |
| G-69 | `billing.checkout_early_access` en el catálogo | Se intenta darle valor en cualquier columna del editor y se otorga como beneficio a una organización `CUSTOMER` y a una `INTERNAL` | El editor no permite valor en ningún plan (como `billing.bank_transfer`); el beneficio a la `CUSTOMER` da 400 `VALIDATION_ERROR`; a la `INTERNAL` se guarda con motivo y fecha de fin y queda en el historial de beneficios (P-168) | I, E | `org-grants.int › acceso anticipado` |
| G-70 | Un workspace Gratis y uno Completo | Un Admin busca el link de invitación al workspace | Está en los dos, apagado por defecto; no hay feature key ni badge de plan; quien entra por el link cuenta para los mismos límites que una invitación por email (P-151) | E | `workspace-invite-link.e2e › todos los planes` |

### Decisiones 27-nov (P-171 a P-177)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| G-71 | El seed de lanzamiento (P-171) | Se resuelve `security.require_2fa` para una organización Gratis y otra Completo | Gratis: falso; Completo: verdadero, origen PLAN; aparece en `/planes` en el grupo Seguridad con ✓ solo en Completo | I, E | `entitlement-resolver.int › exigir 2fa` |
| G-72 | Un workspace Completo con la exigencia de 2FA vigente | Su organización pasa a Gratis (o vence un beneficio que le daba la feature) | La resolución da falso, la exigencia queda suspendida sin borrarse y ningún miembro recibe `TWO_FACTOR_REQUIRED` (F9-120 de la Fase 9) | I | `entitlement-resolver.int › exigir 2fa suspendida` |

- **Logs INFO**: `grid.published` (versión, autor y cantidad de celdas cambiadas), `promotion.transition`, `promotion.redeemed` y `org_grant.changed`.
- **Log WARN**: celda faltante (G-08) y feature desconocida en runtime.
- **Métricas**:
  - `tribu.entitlements.resolve.latency` y `tribu.entitlements.cache.hit_ratio`;
  - `tribu.entitlements.denied` (por feature y plan: dónde empuja el upgrade);
  - `tribu.promotions.active` (gauge);
  - `tribu.promotions.redemptions` (counter);
  - `tribu.promotions.conversion`: organizaciones que pagaron dentro de los 30 días posteriores al fin de una promoción que las alcanzó. Es la métrica para saber si la promoción vendió.


## Verificación

- [ ] Recorrer G1 a G5 en la consola con el seed inicial (Gratis + Completo): editar, ver el diff, publicar, ver el historial y restaurar.
- [ ] Crear la "Prueba de Completo por 7 días" (organizaciones nuevas cuyo dueño no tuvo prueba), registrar una cuenta, crear su primer workspace, adelantar el reloj de QA y ver el único aviso de 1 día antes y el fin; crear un segundo workspace con la misma persona y ver que no recibe otra prueba.
- [ ] Simular una organización con plan + promoción + beneficio + restricción y verificar el origen de cada celda.
- [ ] Confirmar que `/planes` y la app no se contradicen (los mismos valores salen de la misma fuente).
