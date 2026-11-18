---
proyecto: agustina-bermejo-app
tipo: fase
estado: listo para implementar
---

# Fase V2-16b — Configuración versionada por tema: propuesta, validación, versiones, retiro y cancelación (backend)

Parte de [[Plan de implementación - Base compartida]] (leer sus "Convenciones compartidas"). Destraba la pestaña **Políticas** del front V2-16 ([[Gestión · Configuración y descuentos]], estado "aprobado, corregido 2026-10-09 (D-238), pendiente de revisión"). Complementa [[Fase V2-06 - Configuración versionada]] (modelo, ciclo de vida y circuito, ya en develop) y [[Fase V2-18 - Avisos de cobranza]] (primer controller por tema). **Lectura obligatoria antes de implementar:** [[Arquitectura y patrones - Motor de facturación v2]] y [[Estrategia de pruebas - Motor de facturación v2]].

Código verificado contra `origin/develop` `2cfae067` (29-oct-2026). Rutas relativas a `backend/src/main/java/com/red_escuela/backend/billing/configuration/` salvo que se indique otra cosa.

**Valor que entrega:** el administrativo propone un cambio de Mora, Emisión, Imputación o Pago anual viendo antes qué cambia (Hoy / Nuevo / Diferencia) y qué reglas rompe; el director lo aprueba o publica directo; cualquiera ve el historial de versiones; el administrativo retira lo suyo y el director cancela lo aprobado antes de que rija. Todo por un solo contrato HTTP, sin un controller por tema.

## Entregas

5 paquetes (≤100k cada uno, cada uno con algo observable). Los fronts van en V2-14/15/16 del Tablero (D-456), no acá.

| # | Paquete | Qué se ve al mergear | ~tokens |
|---|---|---|---|
| 1 | **16b-1** Contrato genérico + tema **Mora** (cambios, validación con Hoy/Nuevo/Diferencia, versiones, estado del tema) | `POST/GET /billing-configuration/LATE_PAYMENT/topics/LATE_PAYMENT/...`: proponer, validar en vivo, historial con diferencias | 95k |
| 2 | **16b-2** Retirar y cancelar antes de regir (cualquier tema expuesto) | `POST .../versions/{id}/withdrawal` y `.../cancellation`; `availableActions` en cada versión | 70k |
| 3 | **16b-3** Resumen de políticas (`overview`) y baja del alta legada de Mora | `GET /billing-configuration/overview`: una card por tema con vigente, próxima y propuesta; `POST /late-payment-settings` queda delegando | 60k |
| 4 | **16b-4** Temas **Emisión** e **Imputación** | Mismo contrato para `ISSUANCE` y `ALLOCATION` | 55k |
| 5 | **16b-5** Tema **Pago anual** (clave carrera + año) | Mismo contrato para `ANNUAL_UPFRONT` con `topicKey` compuesto | 65k |

Estimación ya multiplicada × 1,5 sobre el esqueleto. Tope duro de 150k por agente (memoria 28-oct).

## Depende de

| Paquete | Necesita | Estado |
|---|---|---|
| 16b-1 | V2-06 (`ConfigurationVersion`, `ChangeBillingConfigurationOperation`, `ProposeBillingConfigurationChangeUseCase`, `ValidateBillingConfigurationChangeUseCase`, `ListConfigurationVersionHistoryUseCase`, `ConfigurationScopeHandler`), V2-14a #328 (`BillingConfigurationChangeRowsAssembler`, `ConfigurationValuesChangeRows`, `AuthorizationRequestDescriber`), V2-09b2 (`LatePaymentTerms` con tasa diaria), V2-18b (patrón del controller de avisos) | **todo en develop** |
| 16b-2 | 16b-1; `CancelScheduledConfigurationVersionUseCase` (existe, sin controller: solo lo llama `VersionedConfigurationIntegrationTest`); `WithdrawAuthorizationRequestUseCase` (V2-00c2) | en develop |
| 16b-3 | 16b-1 | |
| 16b-4 | 16b-1, 16b-2 | |
| 16b-5 | 16b-1, 16b-2; `TemplateTermStartLookup` (`service/`), `AnnualUpfrontSettingsCoherencePolicy` | en develop |

**Lo que completa de fases anteriores:** V2-06 dejó "pantalla única de configuración, bandeja del director, historial con diferencias: V2-16" (aquí el backend de eso); D-115 (cancelar antes de regir) existe en dominio pero **ningún endpoint lo expone**; D-225 (retirar) existe como `POST /authorization-requests/{id}/withdraw` pero la card de tema necesita llegar a él desde la versión.

**Queda sin resolver:** **Precios** (agregado `Price`, V2-06b/c; su mockup está en revisión), `YEAR_TERMS`, `COHORT_ENTRY`, `COURSE_TERMS`, `IRREGULAR_TERMS` (otros mockups/fases), `BILLING_DASHBOARD_GOALS` (V2-19). Descuentos y Becas (V2-07). Que **Emisión, Imputación y Pago anual tengan un consumidor real en el motor** (ver "Contexto verificado" y Q16b-2).

## Contexto verificado (develop `2cfae067`)

- **Un solo controller por tema, hoy solo avisos.** `controller/CollectionReminderSettingsController.java:30-76` expone `POST /changes`, `POST /validation`, `GET /versions` bajo `/billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS`, con `ConfigurationTopic.ofGlobal(...)` fijo y DTOs propios (`CollectionReminderSettingsValues`, `...VersionResponse`). `controller/CollectionReminderScheduleController.java:33-95` hace lo mismo para los calendarios (con `{group}`). Ninguno expone retiro ni cancelación.
- **El núcleo ya es genérico por ámbito.** `usecase/ProposeBillingConfigurationChangeUseCase.proposeChange(topic, values, effectiveFrom, changeReason)` devuelve `BillingOperationOutcome` (`Processed` = director publicó, `AwaitingAuthorization` = administrativo propuso); `ValidateBillingConfigurationChangeUseCase.validateChange(...)` devuelve `List<PolicyViolation>` sin persistir (corre `ConfigurationChangeValidator.collectViolations`); `ListConfigurationVersionHistoryUseCase.listVersionHistory(topic)`; `CancelScheduledConfigurationVersionUseCase.cancelScheduledVersion(id, reason)` (solo `DIRECTOR`).
- **Handlers por ámbito ya existen** para los cuatro temas: `service/LatePaymentScopeHandler.java` (momento `LATE_PAYMENT_TERMS`), `IssuanceScopeHandler.java` (`ISSUANCE_SETTINGS`), `AnnualUpfrontScopeHandler.java`, y `PlainScopeHandler` para `ALLOCATION` (`PlainScopeHandlersConfiguration.java`, sin coherencia propia: es un booleano). Ningún controller los usa; solo el `ChangeBillingConfigurationOperation`.
- **Valores** (`domain/`): `LatePaymentTerms` (`gracePeriodDays`, `dailyLateFeeRate` `Percentage`, `suspensionAfterDays`, `suspensionAfterInvoiceCount`, `blockNewEnrollmentsWhenOverdue`, `lateFeeDebitNoteDueDays`, `freezeLateFeesOnWithdrawal`, `lateFeeChargingEnabled`; JSON estricto: rechaza campos desconocidos); `IssuanceSettings` (`issuanceMode`, `continueIssuingWhileOverdue`, `maxRetryAttempts`, `retryBackoffHours`); `AllocationSettings` (`autoApplyCreditBalance`); `AnnualUpfrontSettings` (`requestDeadline` `LocalDate`, `paymentDeadlineHours`).
- **Validación existente por tema** (`policy/`): `LateFeeSettingsCoherencePolicy` (gracia ≥ 0 y ≤ días para suspender; días para suspender ≥ 0; cuotas para suspender ≥ 1; días de la ND ≥ 0; tasa diaria con hasta 2 decimales de porcentaje, 0,01 % a 0,50 %, y con cobro activo ≥ 0,01 %; código `INVALID_LATE_PAYMENT_SETTINGS`; D-239 sin tope y D-330 tasa diaria); `IssuanceSettingsCoherencePolicy` (reintentos ≥ 0, un backoff por reintento, cada espera ≥ 1 h, esperas estrictamente crecientes; `INVALID_ISSUANCE_SETTINGS`); `AnnualUpfrontSettingsCoherencePolicy` (plazo ≥ 1 h; fecha límite no posterior al inicio del año lectivo ni de más de un año antes; `INVALID_ANNUAL_UPFRONT_SETTINGS`); comunes `EffectiveDateNotRetroactivePolicy` (`RETROACTIVE_EFFECTIVE_DATE`), `ConfigurationChangeReasonRequiredPolicy` (`CHANGE_REASON_REQUIRED`), `SingleOpenProposalPerTopicPolicy` (`PROPOSAL_ALREADY_OPEN`), `ProposalNotExpiredPolicy`, `ScheduledVersionCancellablePolicy` (`VERSION_ALREADY_EFFECTIVE`, `CANCELLATION_REASON_REQUIRED`).
- **Hoy / Nuevo / Diferencia ya existe para estos ámbitos:** `service/BillingConfigurationChangeRowsAssembler.java` arma `List<ChangeRow(label, today, proposed, difference)>` para los cuatro (`ConfigurationValuesChangeRows.buildLatePaymentRows/buildIssuanceRows/buildAllocationRows/buildAnnualUpfrontRows`), hoy solo para la bandeja del director (`BillingConfigurationChangeAuthorizationRequestDescriber`). El "Hoy" que usa es la versión vigente **a la fecha de hoy** (`reader.find...EffectiveOn(today)`), no a la fecha de inicio propuesta.
- **Concurrencia de propuestas:** índice único parcial `uk_configuration_version_open_topic (scope, topic_key) where status = 'PROPOSED'` (`V94__configuration_version.sql:35`); `ConfigurationProposalObserver.afterOpened` revisa `requireNoOpenProposal` y atrapa `DataIntegrityViolationException` → `ProposalAlreadyOpenException` (409). Existe el test `VersionedConfigurationIntegrationTest#twoThreadsProposingTheSameTopicLeaveExactlyOneOpenProposalAndNeverFail500`. `ConfigurationVersion` tiene `@Version`.
- **Nadie decide su propio pedido (D-428):** `AuthorizationRequestCallerAccess.requireMayDecide` exige `DIRECTOR` y que `requestedBy` no sea quien decide (`OwnAuthorizationRequestDecisionException`); `requireIsRequester` para retirar.
- **Hueco encontrado:** `requireNoOpenProposal` se invoca **solo** desde `ConfigurationProposalObserver.afterOpened` (camino del administrativo). Cuando el **director publica directo** (`ChangeBillingConfigurationOperation.publishDirectly`) no se mira si el tema tiene una propuesta abierta. Ver Q16b-1.
- **Mora hoy:** `billing/controller/LatePaymentSettingsController.java:27-38`: `POST /late-payment-settings` (solo `DIRECTOR`, camino legado `CreateLatePaymentSettingsOperation`) y `GET /late-payment-settings/current`. El mockup de Mora sigue con "recargo mensual" y "tope de 1 mes" (D-239 y D-330 los eliminaron): **el mockup debe corregirse en el front; el contrato sigue al código** (tasa diaria, sin tope).
- **Consumidores reales del motor** (`grep` de `find...EffectiveOn` fuera de `billing/configuration/`): **solo Mora** (`OverdueInvoiceTransitionService`, `CollectionReminderFactsLoader`, `EnrollmentBillingComplianceSweepService`, `PendingTransferReviewRelease`, `ReversedInvoiceGracePeriods`). **Emisión, Imputación y Pago anual no tienen consumidor**: proponer y aprobar versiones hoy no cambia ningún comportamiento (los consumen V2-11b-1, el paso nocturno de imputación y V2-08). Ver D-506 y Q16b-2.
- **Matriz de autorización:** `backend/src/test/resources/security/authorization-matrix.csv` (columnas `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,ownership,body`); las filas de avisos están en las líneas 38-47. **Contrato OpenAPI:** `contracts/openapi.json`, verificado por `OpenApiSnapshotTest` (`-Dopenapi.update=true` para regenerar).

## Decisiones que implementa y decisiones nuevas

Del registro (no se contradice ninguna): D-036 (lo emitido no cambia), D-052/D-053/D-160 (emisión), D-059 y D-111 (vigencia hoy o futura), D-095 y D-114 (administrativo propone, director aprueba), D-096 (`violations[]`), D-115 (cancelar antes de regir), D-116 (una propuesta abierta por tema), D-117 (avisos), D-155/D-156 (pago anual), D-176 (`AuthorizationRequest`), D-180 (vence sola), D-223 (director publica directo), D-224 (Emisión, Imputación y Pago anual reusan el detalle de Mora), D-225 (administrativo retira lo suyo), D-239 y D-330 (mora sin tope, tasa diaria), D-428 (solo el director decide; nadie decide el suyo), D-476 (no hay pantalla "Períodos"; se absorbe en Configuración), D-456 (fronts cuentan aparte).

**Decisiones nuevas propuestas** (a registrar en el registro cuando Gabriel las confirme; numeradas desde D-500 porque la spec de cuenta corriente usa D-491 a D-499):

| D | Decisión propuesta | Motivo |
|---|---|---|
| **D-500** | Un solo controller genérico `BillingConfigurationTopicController` bajo `/billing-configuration/{scope}/topics/{topicKey}` para los temas habilitados (`LATE_PAYMENT`, `ISSUANCE`, `ALLOCATION`, `ANNUAL_UPFRONT`). Un ámbito no habilitado responde 404 `SCOPE_NOT_EXPOSED`. Los controllers de avisos (literales) siguen igual. | Evita 4 controllers casi idénticos; agregar un tema = habilitarlo en `ExposedConfigurationScopes` + su DTO |
| **D-501** | `values` es una unión discriminada por `type` (el nombre del ámbito); si `type` no coincide con `{scope}` de la ruta → 400 `SCOPE_MISMATCH`. Las respuestas usan los mismos DTO. Los DTO son de la capa HTTP y no exponen `ConfigurationValues` ni el JSON interno. | OpenAPI genera `oneOf` + `discriminator`, tipado para el front; el dominio no se acopla al contrato |
| **D-502** | La validación en vivo devuelve `violations[]` **y** `changeRows[]` (Hoy / Nuevo / Diferencia). "Hoy" es la versión vigente **a la fecha de inicio propuesta** (incluye las programadas), no a la fecha de hoy. | Si ya hay un cambio programado antes de la fecha propuesta, comparar contra "hoy" muestra una diferencia que no va a existir |
| **D-503** | Retirar y cancelar cuelgan del tema: `POST .../versions/{versionId}/withdrawal` (administrativo, lo suyo; delega en el retiro de `AuthorizationRequest`) y `POST .../versions/{versionId}/cancellation` (director, con motivo). Una versión que no es del tema de la ruta → 404. | La card trabaja con versiones, no con ids de pedido; la bandeja sigue usando `/authorization-requests` |
| **D-504** | Cada versión devuelta trae `availableActions` calculado en el servidor para el usuario y la fecha actuales (`WITHDRAW`, `CANCEL`), y el estado del tema trae `canPropose` con `blockedReason`. El front no replica reglas. | El mockup deshabilita "Proponer cambio" con motivo y muestra "Retirar"/"Cancelar" según rol y estado: regla única en el servidor |
| **D-505** | Cada versión de historial trae `changeRows` contra su versión anterior (`previousVersionId`). | El historial del mockup muestra qué cambió en cada versión sin que el front compare JSON |
| **D-506** | El estado del tema trae `appliedByEngine` (booleano): `false` mientras ningún proceso lea ese ámbito. Se habilita por tema cuando mergea su consumidor. | Evita que el director apruebe algo creyendo que cambia el motor cuando no lo hace (ver Q16b-2) |
| **D-507** | Dos escrituras simultáneas sobre la misma versión (aprobar vs. cancelar, cancelar vs. activar el día de inicio) se resuelven con el `@Version` existente: la que pierde recibe 409 `CONCURRENT_CONFIGURATION_CHANGE` con el estado actual, nunca 500. | Hoy solo está testeado el choque de dos propuestas |
| **D-508** | `POST /late-payment-settings` queda como alias deprecado que delega en el mismo caso de uso del contrato nuevo; se elimina cuando el front de Políticas lo reemplace. `GET /late-payment-settings/current` no se toca. | Aditivo: no rompe al front actual |

## Flujos (spec funcional)

### F1. El administrativo propone un cambio de Mora (D-114, D-116, D-111)

- Dado un administrativo que carga recargo diario de 0,20 % (hoy 0,17 %) con inicio mañana y motivo, cuando propone, entonces **202** con `authorizationRequestId`, la versión queda `PROPOSED`, la vigente no cambia y el director recibe el aviso (D-117).
- Dado el mismo tema con una propuesta abierta, cuando el mismo u otro administrativo propone, entonces **409** `PROPOSAL_ALREADY_OPEN`; una propuesta de Mora y otra de Emisión conviven.
- Dado un inicio de ayer → **400** `RETROACTIVE_EFFECTIVE_DATE` con `violations[]`; hoy o mañana → aceptado.
- Dado un motivo vacío → **400** `CHANGE_REASON_REQUIRED`.
- Dado un alumno, docente o preceptor → **403**.

### F2. Validar en vivo y ver Hoy / Nuevo / Diferencia (D-096, D-502)

- Dado el formulario de Mora con gracia de 20 días y suspensión a los 15, cuando se valida, entonces **200** con `violations: [{code: INVALID_LATE_PAYMENT_SETTINGS, message: "Los días de gracia no pueden superar los días para suspender."}]` y `changeRows` con la fila "Días de gracia antes del recargo: 5 días → 20 días (+15 días)". La validación no persiste nada ni crea pedido.
- Dado un cambio válido, entonces `violations: []` y `changeRows` solo con las filas que cambian (las iguales se omiten, `difference` vacío no se devuelve).
- Dado un cambio programado para el 1/11 y una propuesta con inicio el 1/12, entonces "Hoy" de `changeRows` es el valor programado del 1/11 y la respuesta lo indica (`baselineEffectiveFrom`).
- Dado un `values` con un campo que no existe (por ejemplo el viejo `lateFeeCap`) → **400** (JSON estricto de `LatePaymentTerms`), no una violación silenciosa (D-239).

### F3. El director publica directo o aprueba (D-223, D-095, D-428)

- Dado el director, cuando carga el cambio, entonces **201** con la versión (`SCHEDULED` si el inicio es futuro, `EFFECTIVE` si es hoy), `directPublication: true`, sin `AuthorizationRequest`.
- Dado una propuesta del administrativo, cuando el director la aprueba desde `/authorization-requests/{id}/approve`, entonces la versión pasa a `SCHEDULED`/`EFFECTIVE`; la aprobación re-ejecuta la validación contra el estado de ese momento y, si falla, 409 con `violations[]` y la propuesta sigue `PROPOSED` (V2-06).
- Dado un pedido creado por el director, cuando ese mismo director intenta decidirlo → rechazado (D-428). (Un director no genera pedidos propios por este contrato: publica directo; la regla se verifica igual en el test de seguridad.)
- Dado un administrativo que intenta aprobar o rechazar → **403**.

### F4. Retirar y cancelar antes de regir (D-225, D-115)

- Dado una propuesta `PENDING` del administrativo A, cuando A llama `POST .../versions/{id}/withdrawal`, entonces la versión queda `WITHDRAWN`, el pedido `WITHDRAWN` y A puede proponer otra del tema. Si lo intenta el administrativo B → **403**; si ya fue aprobada → **409** `ILLEGAL_STATUS_TRANSITION`; sobre una publicación directa del director → **409** (no tiene pedido que retirar).
- Dado un cambio aprobado con inicio el 1/12, cuando el director lo cancela el 15/11 con motivo, entonces `CANCELLED`, sigue rigiendo la versión anterior y el historial muestra quién y por qué; sin motivo → **400** `CANCELLATION_REASON_REQUIRED`; el 1/12 o después → **409** `VERSION_ALREADY_EFFECTIVE`; un administrativo → **403**.
- La cancelación **no crea una versión contraria** (D-115).

### F5. Historial y estado del tema

- `GET .../versions` devuelve las versiones en orden descendente de inicio con estado (`PROPOSED`, `SCHEDULED`, `EFFECTIVE`, `SUPERSEDED`, `REJECTED`, `WITHDRAWN`, `EXPIRED`, `CANCELLED`), quién propuso, quién decidió (nombres), motivo, motivo de decisión o cancelación, `directPublication`, `changeRows` contra la anterior y `availableActions`.
- `GET .../topics/{topicKey}` devuelve el estado para la card: `effective`, `next` (la `SCHEDULED` de menor fecha), `openProposal` (con `authorizationRequestId`, `effectiveFrom`, `proposedBy`), `lastExpired` (si la última versión quedó `EXPIRED` y no hay otra posterior: para "Tu propuesta venció sin decisión"), `canPropose`, `blockedReason`, `appliedByEngine`.

### F6. Efecto sobre lo ya emitido (D-036)

- Dado una cuota de Mora ya vencida con recargo calculado con la versión A, cuando rige la versión B, entonces las notas de débito ya emitidas no cambian y lo nuevo usa B. La cuota que vence después de B usa B (consumo en V2-09b2, ya implementado; este paquete **no** toca el cálculo).
- Dado una versión aprobada o cancelada de Emisión, Imputación o Pago anual mientras `appliedByEngine = false` → se versiona y audita, pero no cambia ninguna corrida (D-506).

## Patrón de diseño usado

- **Strategy por ámbito (reutiliza tal cual V2-06):** `ConfigurationScopeHandler` ya aporta momentos de validación y coherencia por ámbito. Se **agrega** un segundo Strategy, `ConfigurationScopeContract<R extends BillingConfigurationValuesRequest, P extends BillingConfigurationValuesResponse>` (uno por tema): `scope()`, `parseTopicKey(String)`, `toValues(R)`, `toResponse(ConfigurationValues)`, `appliedByEngine()`. El controller no conoce ningún tema; resuelve el contrato por `{scope}`. Elegido sobre un `switch` por ámbito en el controller porque agregar un tema no debe tocar el flujo; descartado un controller por tema (repite el flujo cuatro veces, que es lo que V2-06 evitó en 18.14).
- **Registro de estrategias (`ConfigurationScopeContracts`)** análogo a `ConfigurationScopeHandlers` (V2-06): mapa por ámbito, falla en el arranque si falta o sobra un ámbito habilitado.
- **Fachada (`BillingConfigurationTopicQueryService`, capa de lectura):** compone estado del tema, historial con `changeRows` y `availableActions` sin que el controller toque repositorios. Los casos de escritura siguen siendo los `UseCase` existentes (no se duplica la operación).
- **Pipeline + Chain of Responsibility (V2-00c2, sin cambios):** proponer y publicar siguen por `BillingOperationPipeline` con `ChangeBillingConfigurationOperation`; cancelar por `CancelConfigurationVersionOperation`. La autorización es el `DirectorAuthorizationHandler` ya cableado. **Reutiliza tal cual.**
- **Specification / Policy (V2-00b/V2-06):** la validación por tema es la de las Policies ya existentes, evaluadas por `ConfigurationChangeValidator.collectViolations`. Nuevas: `PublicationBlockedByOpenProposalPolicy` (según Q16b-1) y `SupportedScopePolicy` (solo si Q16b-3 lo requiere). Sin cambios en las reglas por tema, salvo lo dicho en cada paquete.
- **Value Objects:** `Percentage` (tasa diaria), `LocalDate`; el DTO HTTP de la tasa viaja como fracción decimal o puntos según el contrato actual de `Percentage` en `CreateLatePaymentSettingsRequest` (se copia ese formato para no tener dos). Sin `BigDecimal` ni `Double` sueltos. No hay `Money` en estos temas.
- **Domain Events (V2-06, sin eventos nuevos):** `ConfigurationChangeDecidedEvent`, `ConfigurationVersionCancelledEvent` ya salen de las operaciones; el aviso de propuesta nueva (D-117) se verifica en 16b-1 (si no existe para estos ámbitos, el paquete lo agrega con listener idempotente).

## Diseño técnico

### Paquetes

Dentro de `billing.configuration`: `controller/BillingConfigurationTopicController`, `dto/` (requests y responses), `contract/` (`ConfigurationScopeContract` y uno por tema: `LatePaymentScopeContract`, `IssuanceScopeContract`, `AllocationScopeContract`, `AnnualUpfrontScopeContract`; `ConfigurationScopeContracts`; `ExposedConfigurationScopes`), `usecase/` (casos de uso nuevos de lectura y de retiro). Sin entidades nuevas ni migración de tablas (ver "Migración").

### Contrato HTTP

`{topicKey}` es el `ConfigurationTopic.key()` existente: para temas globales es el nombre del ámbito (`LATE_PAYMENT`); para Pago anual `ANNUAL_UPFRONT:P{programId}:T{termId}`. Un `topicKey` que no corresponde al `{scope}` → 400 `TOPIC_MISMATCH`.

| Método y ruta | Rol | Respuesta |
|---|---|---|
| `GET /billing-configuration/overview[?programId=&termId=]` | ADMINISTRATIVO, DIRECTOR | 200 lista de estados de tema (una por tema habilitado) — 16b-3 |
| `GET /billing-configuration/{scope}/topics/{topicKey}` | ADMINISTRATIVO, DIRECTOR | 200 `ConfigurationTopicStateResponse` |
| `POST /billing-configuration/{scope}/topics/{topicKey}/changes` `{ values, effectiveFrom, changeReason }` | ADMINISTRATIVO, DIRECTOR | ADMINISTRATIVO: **202** `{ authorizationRequestId }`; DIRECTOR: **201** `ConfigurationVersionResponse`; 400 `violations[]`; 409 `PROPOSAL_ALREADY_OPEN` |
| `POST /billing-configuration/{scope}/topics/{topicKey}/validation` (mismo body) | ADMINISTRATIVO, DIRECTOR | 200 `{ violations[], changeRows[], baselineEffectiveFrom }`; nunca persiste; los datos inválidos de forma (JSON/tipo) son 400 |
| `GET /billing-configuration/{scope}/topics/{topicKey}/versions` | ADMINISTRATIVO, DIRECTOR | 200 `List<ConfigurationVersionResponse>` |
| `POST /billing-configuration/{scope}/topics/{topicKey}/versions/{versionId}/withdrawal` | ADMINISTRATIVO (solo lo suyo), DIRECTOR no | 200 versión `WITHDRAWN` |
| `POST /billing-configuration/{scope}/topics/{topicKey}/versions/{versionId}/cancellation` `{ reason }` | DIRECTOR | 200 versión `CANCELLED`; 400 `CANCELLATION_REASON_REQUIRED`; 409 `VERSION_ALREADY_EFFECTIVE` |
| Aprobar / rechazar | `POST /authorization-requests/{id}/approve|reject` (V2-00c2, **sin cambios**) | DIRECTOR; nadie decide el suyo |

Orden de resolución de rutas: los controllers de avisos usan rutas literales (`/billing-configuration/COLLECTION_REMINDERS/...`, `/billing-configuration/collection-reminder-schedules/...`); Spring prefiere el patrón más específico, así que no hay ambigüedad. Un test lo fija (16b-1).

**Cuerpos (resumen).**

- `values` (D-501): `{ "type": "LATE_PAYMENT", gracePeriodDays, dailyLateFeeRate, suspensionAfterDays, suspensionAfterInvoiceCount, blockNewEnrollmentsWhenOverdue, lateFeeDebitNoteDueDays, freezeLateFeesOnWithdrawal, lateFeeChargingEnabled }`; `{ "type": "ISSUANCE", issuanceMode: REVIEW|DIRECT, continueIssuingWhileOverdue, maxRetryAttempts, retryBackoffHours[] }`; `{ "type": "ALLOCATION", autoApplyCreditBalance }`; `{ "type": "ANNUAL_UPFRONT", requestDeadline, paymentDeadlineHours }`.
- `ConfigurationVersionResponse`: `id, status, effectiveFrom, changeReason, directPublication, authorizationRequestId, proposedBy{id,name}, proposedAt, decidedBy{id,name}, decidedAt, decisionReason, cancelledBy, cancelledAt, cancellationReason, values, changeRows[], availableActions[]`.
- `changeRows[]` = `ChangeRow(label, today, proposed, difference)` de V2-14a, tal cual (mismos textos que ve el director en la bandeja: una sola fuente de etiquetas).
- Errores: el contrato `violations[{code, message}]` de D-096; los 409 de estado traen `currentStatus`.

### Reglas por tema (validación; sin reglas nuevas salvo donde se indica)

| Tema | Reglas (política existente) | Coherencia entre campos | Agregado por esta fase |
|---|---|---|---|
| **Mora** (`LATE_PAYMENT`) | `LateFeeSettingsCoherencePolicy`: gracia ≥ 0; suspensión ≥ 0 días y ≥ 1 cuota; ND ≥ 0 días; tasa diaria 0,01 %–0,50 % con hasta 2 decimales | gracia ≤ días para suspender; con `lateFeeChargingEnabled` la tasa ≥ 0,01 % | Ninguna regla nueva. Un campo desconocido es 400 (JSON estricto). Cambiar `lateFeeChargingEnabled` de sí a no genera además un renglón destacado en `changeRows` (texto fijo "El cobro de recargos se desactiva") |
| **Emisión** (`ISSUANCE`) | `IssuanceSettingsCoherencePolicy`: reintentos ≥ 0, una espera por reintento, cada espera ≥ 1 h, crecientes | `maxRetryAttempts == retryBackoffHours.size()` | Rango superior: reintentos ≤ 10 y espera ≤ 168 h (constantes de la política; sin ellos el formulario admite 10.000 reintentos). Q16b-4 |
| **Imputación** (`ALLOCATION`) | Booleano obligatorio | — | `PlainScopeHandler` no valida nada; no se agregan reglas (un booleano no tiene coherencia). |
| **Pago anual** (`ANNUAL_UPFRONT`, por carrera + año) | `AnnualUpfrontSettingsCoherencePolicy`: plazo ≥ 1 h; fecha límite ≤ inicio del año lectivo y no más de un año antes | fecha límite vs `TemplateTermStartLookup` del año | Plazo máximo 720 h (30 días) como constante; la carrera y el año deben existir y el año tener fechas (`TermHasDatesPolicy`) → 404/400 con código propio. Q16b-4 |

Reglas comunes a los cuatro: `effectiveFrom ≥ hoy` (D-111), motivo obligatorio (D-095), una propuesta abierta por tema (D-116). Los rangos nuevos (Emisión y Pago anual) son **propuestas**: se confirman en Q16b-4 antes de implementarlos.

### Hoy / Nuevo / Diferencia (D-502, D-505)

- `ConfigurationChangeRowsResolver` (nuevo, en `service/`): recibe `(topic, values, effectiveFrom)` y resuelve el "Hoy" con `reader.find...EffectiveOn(effectiveFrom)` incluyendo versiones `SCHEDULED`. Reutiliza `ConfigurationValuesChangeRows.build*Rows` sin cambios. `BillingConfigurationChangeRowsAssembler` (bandeja del director) mantiene su semántica actual (vigente hoy) salvo que Gabriel pida unificarla: no se toca en esta fase para no cambiar el texto del pedido ya creado (Q16b-5).
- En el historial, la fila de cada versión compara contra `previousVersionId`; la versión 1 compara contra "—".
- Orden de filas: el de `ConfigurationValuesChangeRows`; se omiten las iguales.

### Retiro y cancelación

- **Retirar:** `WithdrawConfigurationProposalUseCase.withdraw(versionId)` valida que la versión pertenece al tema, que está `PROPOSED` y tiene `authorizationRequestId`, y llama a `WithdrawAuthorizationRequestUseCase.withdraw(requestId)` (que verifica "es el solicitante" y mueve la versión vía `ConfigurationProposalObserver.afterWithdrawn`). No reimplementa el retiro.
- **Cancelar:** controller → `CancelScheduledConfigurationVersionUseCase` existente (solo `DIRECTOR`), previa verificación de que la versión es del tema.
- **`availableActions`:** `WITHDRAW` si `status == PROPOSED` ∧ el usuario es el solicitante ∧ hay pedido; `CANCEL` si `status == SCHEDULED` ∧ `effectiveFrom > hoy` ∧ el usuario es `DIRECTOR`. La decisión (aprobar/rechazar) **no** se ofrece acá: es de la bandeja (D-221); la card del director enlaza con `authorizationRequestId`.

### Concurrencia (D-507)

| Carrera | Resultado esperado | Mecanismo |
|---|---|---|
| Dos administrativos proponen el mismo tema | Exactamente una `PROPOSED`; la otra 409 `PROPOSAL_ALREADY_OPEN` | índice único parcial `uk_configuration_version_open_topic` + captura (existe) |
| Administrativo propone y director publica directo en el mismo tema | Según Q16b-1 | `PublicationBlockedByOpenProposalPolicy` + el índice como respaldo |
| Director aprueba mientras el administrativo retira | Una gana; la otra 409 con el estado final | `@Version` de `ConfigurationVersion` + estado del `AuthorizationRequest` |
| Director cancela el mismo día en que corre el job de activación | Cancelación antes de activar → `CANCELLED`; después → 409 `VERSION_ALREADY_EFFECTIVE` | `@Version`; la regla `effectiveFrom > hoy` decide |
| Dos cancelaciones simultáneas | Una `CANCELLED`, la otra 409 | `@Version` |

Las colisiones por `@Version` (`ObjectOptimisticLockingFailureException`) se traducen a 409 `CONCURRENT_CONFIGURATION_CHANGE` con `currentStatus`, en un `@ControllerAdvice` del paquete.

### Efecto sobre lo emitido (D-036) y consumidores

Esta fase **no cambia ningún consumidor**: lee y escribe versiones. Lo emitido no se toca porque la lectura del motor es siempre "vigente a la fecha" (V2-06) y las notas de débito ya emitidas son documentos inmutables. `appliedByEngine` (D-506) es una constante por contrato (`LATE_PAYMENT: true`; los demás `false` hasta que su consumidor mergee: se cambia en el paquete del consumidor, con un test que falla si el consumidor existe y la constante dice `false`: `ArchUnit` sobre usos de `find...EffectiveOn`).

### Seguridad y matriz de autorización

Filas nuevas en `authorization-matrix.csv` (una por ruta; ver también el test de matriz que falla si una ruta falta):

| Ruta | ADMINISTRATIVO | DIRECTOR | Otros |
|---|---|---|---|
| `GET /billing-configuration/overview` | ALLOW | ALLOW | DENY |
| `GET /billing-configuration/{scope}/topics/{topicKey}` | ALLOW | ALLOW | DENY |
| `POST /billing-configuration/{scope}/topics/{topicKey}/changes` | ALLOW | ALLOW | DENY |
| `POST .../validation` | ALLOW | ALLOW | DENY |
| `GET .../versions` | ALLOW | ALLOW | DENY |
| `POST .../versions/{versionId}/withdrawal` | ALLOW, ownership `OWN_REQUEST` | DENY | DENY |
| `POST .../versions/{versionId}/cancellation` | DENY | ALLOW | DENY |

(`ownership` usa la convención de la columna ya existente; el valor exacto lo fija el implementador copiando el de la fila del retiro de `AuthorizationRequest`. Si la matriz no tiene aún esa convención para retiro, se agrega con test.) `@PreAuthorize` en controller **y** en el `UseCase` (patrón existente). Los roles se verifican en el servidor; `availableActions` es solo informativo.

### Auditoría y observabilidad

- Auditoría: `configuration_version` + `configuration_version_status_change` ya guardan quién, cuándo, de qué estado a cuál, evento y motivo; `GET .../versions` es la auditoría consultable. No se agregan tablas.
- Logs `info` ya existen por transición (`ChangeBillingConfigurationOperation`, `CancelConfigurationVersionOperation`); se agrega uno `info` al retirar vía el contrato (`scope, topic, version, requestId, actor`) y uno `warn` por cada colisión de `@Version`. Métrica: contador `billing.configuration.contract.requests{scope,operation,outcome}`.
- Soporte puede diagnosticar "mi cambio no rige" mirando el estado del tema (`effective`, `next`, `openProposal`, `lastExpired`) y el historial sin leer código.

### Migración

Ninguna tabla ni columna nueva. Índices: los de V94 cubren todo (`uk_configuration_version_open_topic`, `ix_configuration_version_resolution`, `ix_configuration_version_authorization_request`). **Único agregado posible:** un índice `(scope, topic_key, effective_from desc)` sin filtro de estado para el historial, solo si el `EXPLAIN` de `listVersionHistory` en el IT con 1.000 versiones lo pide (no se agrega por las dudas; se mide en 16b-1). Si hiciera falta, migración numerada mirando `origin/develop` y `origin/master`.

### Contrato OpenAPI (aditivo)

- Todo es nuevo: rutas y esquemas. No se modifica ninguna respuesta existente. `contracts/openapi.json` se regenera en cada paquete (`-Dopenapi.update=true`) y el diff debe ser **solo adiciones** (test `OpenApiAdditiveChangeTest` que compara contra `origin/develop` y falla ante remociones o cambios de tipo; si ya existe una herramienta equivalente en `OpenApiSnapshotTest`, se reutiliza).
- `values` se documenta como `oneOf` con `discriminator.propertyName = type` y mapping por ámbito (D-501); los `enum` (`ConfigurationVersionStatus`, `IssuanceMode`, `availableActions`) quedan en el esquema.
- `POST /late-payment-settings` se marca `deprecated: true` en 16b-3 (cambio aditivo del documento).
- Los tipos del front se generan desde ese snapshot (el front de V2-16 usa MSW validado contra OpenAPI: PR #369).

## Partición en paquetes y orden

Orden: **16b-1 → 16b-2 → 16b-3 → 16b-4 y 16b-5** (4 y 5 en paralelo tras 16b-2; sin archivos en común salvo `ConfigurationScopeContracts` y la matriz: el segundo en mergear rebasa). Migraciones: ninguna prevista.

### 16b-1 Contrato genérico + Mora (95k)

Entrega: `GET .../topics/{topicKey}`, `POST .../changes`, `POST .../validation`, `GET .../versions` para `LATE_PAYMENT`.
Incluye: controller, `ConfigurationScopeContract` + `LatePaymentScopeContract`, `ConfigurationScopeContracts` (falla al arrancar), `ExposedConfigurationScopes`, DTO con unión discriminada, `ConfigurationChangeRowsResolver`, `BillingConfigurationTopicQueryService` (estado del tema e historial con `changeRows`), `ConfigurationVersionNotInTopic`, filas de matriz, OpenAPI, verificación del aviso D-117.
Criterios de aceptación: F1, F2, F3 (aprobación por la bandeja) y F5 para Mora; el `values` con campo desconocido da 400; `type` distinto del `{scope}` da 400 `SCOPE_MISMATCH`; `appliedByEngine: true`; rutas de avisos intactas (sus ITs existentes pasan sin cambios).

### 16b-2 Retirar y cancelar (70k)

Entrega: `.../withdrawal` y `.../cancellation` + `availableActions`.
Incluye: `WithdrawConfigurationProposalUseCase`, ruta de cancelación, `CONCURRENT_CONFIGURATION_CHANGE`, `PublicationBlockedByOpenProposalPolicy` (según Q16b-1), filas de matriz, OpenAPI.
Criterios: F4 completo; D-507 (carreras de la tabla); D-428 verificado en el test de seguridad.
**Dependencia:** si Q16b-1 se responde "permitir", el paquete se reduce ~10k.

### 16b-3 Resumen de políticas (60k)

Entrega: `GET /billing-configuration/overview` (estado de cada tema habilitado, con `programId`+`termId` opcionales para los temas por año) y `POST /late-payment-settings` deprecado y delegando (D-508).
Criterios: el resumen trae, por tema habilitado, `effective`, `next`, `openProposal`, `lastExpired`, `canPropose`, `appliedByEngine`; con un tema por año sin `programId`/`termId` devuelve `requiresTopicSelection: true`; el alta legada produce la misma versión que el contrato nuevo (`directPublication: true`, mismo historial).

### 16b-4 Emisión e Imputación (55k)

Entrega: el contrato de 16b-1/2 para `ISSUANCE` y `ALLOCATION`.
Incluye: dos `ScopeContract`, DTO, rangos de Emisión (según Q16b-4), `appliedByEngine = false` (Q16b-2), filas de `changeRows` ya existentes.
Criterios: coherencia de backoff (F2 con "esperas crecientes"), `maxRetryAttempts` vs largo de la lista, `ALLOCATION` sin violaciones posibles pero con `changeRows` ("Aplicar el saldo a favor automáticamente: sí → no").

### 16b-5 Pago anual (65k)

Entrega: el contrato para `ANNUAL_UPFRONT` con `topicKey` compuesto.
Incluye: `AnnualUpfrontScopeContract` con `parseTopicKey` (`ANNUAL_UPFRONT:P{id}:T{id}`), validación de existencia de carrera y año (`TemplateTermStartLookup`), rangos (Q16b-4), `overview` con selección de carrera y año.
Criterios: fecha límite posterior al inicio del año → 400 `INVALID_ANNUAL_UPFRONT_SETTINGS`; año inexistente → 404; dos propuestas de carreras distintas conviven; la misma carrera y año → 409.

## Tests (Definition of Ready: casos concretos por paquete)

Convenciones: nombres en inglés; `MutableClock` para toda vigencia (nunca `LocalDate.now()`); IT con `@SpringBootTest` y Postgres de Testcontainers como los de `VersionedConfigurationIntegrationTest`; cero comentarios. Los **C** son concurrentes reales (hilos con `CountDownLatch`).

### 16b-1

| Caso | Nivel |
|---|---|
| `administrativeProposalOfLatePaymentReturnsAcceptedAndLeavesTheEffectiveVersionUntouched` | IT |
| `directorPublicationOfLatePaymentReturnsCreatedWithDirectPublicationFlag` | IT |
| `secondOpenProposalOnTheSameTopicReturnsConflictAndDifferentScopesCoexist` | IT |
| `retroactiveStartDateReturnsViolationsAndTodayOrTomorrowAreAccepted` (reloj fijado) | IT |
| `validationNeverPersistsAndReturnsViolationsAndChangeRows` (cuenta filas de `configuration_version` y `authorization_request` antes y después) | IT |
| `validationBaselineIsTheVersionEffectiveOnTheProposedStartDate` (hay una `SCHEDULED` anterior) | IT |
| `unknownFieldInValuesReturnsBadRequest` (`lateFeeCap`) | IT |
| `valuesTypeDifferentFromPathScopeReturnsScopeMismatch` | IT |
| `topicKeyOfAnotherScopeReturnsTopicMismatch` | IT |
| `unexposedScopeReturnsNotFound` (`YEAR_TERMS`) | IT |
| `versionHistoryShowsChangeRowsAgainstThePreviousVersionAndAuthorNames` | IT |
| `topicStateShowsEffectiveNextOpenProposalAndLastExpired` (vence con `MutableClock` + job de expiración) | IT |
| `reminderControllersKeepTheirLiteralRoutes` | IT |
| `everyEnabledScopeHasExactlyOneContractOrStartupFails` | unit |
| `scopeContractRoundTripsEveryField` por tema (valores → DTO → valores) | unit |
| Propiedades jqwik `changeRowsAreEmptyIffValuesAreEqual` y `changeRowsDifferenceMatchesProposedMinusToday` (Mora) | property |
| Rutas en `authorization-matrix.csv` para cada rol | seguridad |
| `OpenApiSnapshotTest` regenerado, diff solo aditivo | contrato |
| C: `twoAdministrativesProposingTheSameTopicLeaveExactlyOneOpenProposal` (generalizar el existente a Mora vía HTTP) | C |

**Sabotajes esperados** (cada uno debe hacer fallar un test): quitar el `type` del discriminador; resolver el "Hoy" con `today` en vez de `effectiveFrom`; devolver 200 en vez de 202 al administrativo; hacer persistir a `validation`; permitir `lateFeeCap` ignorándolo; que `GET .../versions` omita las `EXPIRED`.

### 16b-2

| Caso | Nivel |
|---|---|
| `requesterWithdrawsOwnPendingProposalAndTheTopicAcceptsANewOne` | IT |
| `anotherAdministrativeCannotWithdrawAProposalThatIsNotTheirs` | IT |
| `withdrawalOfAnApprovedProposalReturnsConflict` | IT |
| `withdrawalOfADirectPublicationReturnsConflict` | IT |
| `directorCancelsAScheduledVersionWithReasonAndTheEffectiveVersionKeepsRuling` (reloj antes del inicio) | IT |
| `cancellationOnOrAfterTheStartDateReturnsVersionAlreadyEffective` (reloj = inicio) | IT |
| `cancellationWithoutReasonReturnsBadRequest` | IT |
| `administrativeCannotCancelAndDirectorCannotWithdraw` | IT/seguridad |
| `versionOfAnotherTopicReturnsNotFoundOnWithdrawalAndCancellation` | IT |
| `availableActionsAreCalculatedPerRoleStatusAndDate` (matriz rol × estado × fecha) | unit |
| `directorCannotDecideARequestHeCreated` (D-428, vía `/authorization-requests`) | IT |
| C: `approveAndWithdrawRacingLeaveOneWinnerAndTheOtherGetsConflict` | C |
| C: `cancelAndActivationJobOnTheStartDayNeverEndInAnInconsistentState` | C |
| C: `twoSimultaneousCancellationsOneSucceedsOneConflicts` | C |
| C (según Q16b-1): `directPublicationRacingAnAdministrativeProposalFollowsTheChosenRule` | C |

**Sabotajes esperados:** quitar el `@Version`; no verificar que la versión pertenece al tema; permitir retirar una versión ajena; permitir cancelar el día de inicio; dejar el pedido `PENDING` al retirar la versión.

### 16b-3

| Caso | Nivel |
|---|---|
| `overviewListsEveryEnabledTopicWithItsState` | IT |
| `overviewForYearScopedTopicsRequiresProgramAndTermSelection` | IT |
| `legacyLatePaymentCreationProducesTheSameVersionAsTheContract` | IT |
| `legacyEndpointIsMarkedDeprecatedInTheOpenApiSnapshot` | contrato |
| `overviewDoesNotLoadVersionsPerTopicInALoop` (cuenta de consultas ≤ N fijo con 4 temas y 200 versiones) | IT |

### 16b-4

| Caso | Nivel |
|---|---|
| `backoffMustHaveOneIncreasingWaitPerRetry` (parametrizado: largo distinto, no creciente, espera 0) | IT |
| `retryAttemptsAboveTheMaximumAreRejected` (si Q16b-4 lo confirma) | IT |
| `allocationChangeShowsTheFlagRowAndNeedsNoCoherenceRule` | IT |
| `issuanceAndAllocationReportNotAppliedByEngineUntilTheirConsumerExists` | IT |
| `engineConsumerGuardFailsWhenAConsumerAppearsWhileTheFlagSaysFalse` | arquitectura |

### 16b-5

| Caso | Nivel |
|---|---|
| `deadlineAfterTermStartReturnsInvalidAnnualUpfrontSettings` | IT |
| `unknownProgramOrTermReturnsNotFound` | IT |
| `compositeTopicKeyIsParsedAndMalformedKeysReturnTopicMismatch` | unit |
| `proposalsForDifferentProgramYearsCoexistAndTheSameOneConflicts` | IT |
| `overviewWithProgramAndTermShowsTheAnnualUpfrontState` | IT |
| C: `twoProposalsOnTheSameProgramYearLeaveOneOpen` | C |

### Pruebas transversales

`ArchUnit`: el controller genérico no importa repositorios ni entidades (solo `UseCase` y DTO); los DTO no importan `ConfigurationValues`. `Modulith`: sin violaciones nuevas (sin ampliar la línea base). Mutación (PIT) sobre `contract/` y `service/ConfigurationChangeRowsResolver`.

## Verificación

1. Local: `mvn verify` de billing (unitarios, IT, ArchUnit, Modulith), `OpenApiSnapshotTest`, test de matriz de autorización, PIT del paquete; CI local completa antes de abrir PR (GitHub Actions sin minutos: se mergea con CI local).
2. A mano, con `MutableClock` del perfil de pruebas: como administrativo proponer Mora → ver `202`; validar con errores → ver `violations[]` y `changeRows`; como director ver el pedido en `/authorization-requests`, aprobar → versión `SCHEDULED`; avanzar al día de inicio → `EFFECTIVE` y la anterior `SUPERSEDED`; cancelar otra programada antes de regir; retirar una propia.
3. Reporte de QA endpoint por endpoint (regla de fase) y gaps a "Deuda técnica y gaps de QA" en Obsidian.
4. Revisar que el front puede tipar `values` desde el snapshot (oneOf) sin `any`.

## Definición de hecho (además de §4 de la Estrategia de pruebas)

- Tabla de tests del paquete implementada, incluidos los C reales.
- Filas de matriz para cada ruta; OpenAPI aditivo regenerado.
- Sin comentarios ni javadoc; identificadores y tests en inglés; textos al usuario en castellano.
- `docs/context/backend.md`: sección corta de "Contrato genérico de configuración por tema" (cómo habilitar un tema nuevo).
- Decisiones D-500 a D-508 cargadas en el registro por quien lo mantiene, con el estado "implementada" al mergear su paquete.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| El director aprueba cambios de Emisión/Imputación/Pago anual que no cambian nada | D-506 `appliedByEngine` + Q16b-2 |
| El mockup de Mora está desactualizado (recargo mensual y tope) y el front lo implementa tal cual | Corregir el mockup antes del front (D-239, D-330); el contrato sigue el código; anotarlo en la bitácora del mockup |
| Director publica y deja huérfana una propuesta abierta | Q16b-1; mientras no se responda, el paquete 16b-2 no se lanza |
| Unión discriminada difícil de consumir en el front | `oneOf` + discriminator en OpenAPI, validado por MSW (PR #369); un test de snapshot lo fija |
| Que "Hoy" del `changeRows` de la bandeja y el del formulario difieran | Test que arma el mismo caso por ambos caminos y documenta la diferencia; Q16b-5 |
| El `overview` hace N+1 | Consulta única por tema con `ix_configuration_version_resolution`; test de cantidad de consultas |
| Rutas genéricas capturan las de avisos | Rutas literales ganan; test de no regresión |
| Nombres de campos del JSON de Mora cambian en V2-09 | Contrato igual a `LatePaymentTerms`; si cambia el record, cambia el DTO en el mismo PR y falla el round-trip |

## Preguntas para Gabriel

1. **Q16b-1 Director publica directo mientras el tema tiene una propuesta abierta.** Hoy no se revisa (`requireNoOpenProposal` solo corre en el camino del administrativo): la propuesta queda abierta y, al aprobarla, pisa lo que el director publicó. Opciones: **(a) bloquear la publicación con 409 `PROPOSAL_ALREADY_OPEN`** y obligar a resolver la propuesta primero (aprobarla, rechazarla o que el administrativo la retire); (b) permitir la publicación y revalidar la propuesta al aprobar (puede quedar incoherente); (c) permitir y rechazar automáticamente la propuesta con el motivo "Reemplazada por una publicación del director". **Recomiendo (a):** cumple D-116 al pie de la letra, no depende de reglas de cierre automático y el director puede rechazarla en un clic.

   **Respuesta de Gabriel (29-oct-2026):** opción (a): bloquear la publicación directa del director con 409 `PROPOSAL_ALREADY_OPEN` mientras el tema tenga una propuesta abierta; el director la resuelve primero (aprobarla, rechazarla o que el administrativo la retire).

   **Decidida el 30-oct-2026: se aplica la recomendación.**


2. **Q16b-2 Emisión, Imputación y Pago anual hoy no tienen consumidor en el motor.** Aprobar versiones no cambia nada hasta que mergeen V2-11b-1, el paso de imputación y V2-08. Opciones: **(a) exponer los temas ya, con `appliedByEngine: false` y que el front muestre "todavía no se aplica en el motor"**; (b) exponer cada tema recién cuando su consumidor mergee (la pestaña queda con solo Mora); (c) exponerlos sin aviso. **Recomiendo (a):** el mockup ya muestra los cinco temas, el director ve la verdad, y el aviso desaparece al cambiar una constante en el paquete del consumidor. Lo descarto (c) porque induce a error.

   **Respuesta de Gabriel (29-oct-2026):** opción (a): exponer los temas ya, con `appliedByEngine: false` y aviso en el front ("todavía no se aplica"); cada tema pasa a `true` al mergear su consumidor.

   **Decidida el 30-oct-2026: se aplica la recomendación.**


3. **Q16b-3 Cancelar antes de regir también para los avisos de cobranza.** `COLLECTION_REMINDERS` y los calendarios usan el mismo `ConfigurationVersion` pero sus controllers no exponen retiro ni cancelación. Opciones: **(a) habilitar `withdrawal` y `cancellation` solo bajo el contrato genérico de los 4 temas y abrir un paquete aparte para avisos**; (b) habilitar también `COLLECTION_REMINDERS` (settings) en este contrato; (c) no tocar avisos. **Recomiendo (a):** la pantalla de avisos tiene su propio mockup aprobado y su propia fase (V2-18); mezclarlas agranda el alcance.

   **Decidida el 30-oct-2026: se aplica la recomendación.**
4. **Q16b-4 Rangos nuevos de validación.** Hoy Emisión admite 10.000 reintentos o esperas de 5 años y Pago anual un plazo de 100.000 horas. Opciones: **(a) reintentos ≤ 10, espera ≤ 168 h (7 días), plazo de pago anual ≤ 720 h (30 días)**; (b) topes más holgados (reintentos ≤ 20, espera ≤ 720 h, plazo ≤ 2.160 h); (c) sin topes. **Recomiendo (a)** (los valores por defecto son 5 reintentos con espera hasta 24 h y 48 h de plazo). Son rangos de negocio, no los inventé: necesito tu confirmación; si preferís (c) se eliminan del paquete.

   **Decidida el 30-oct-2026: se aplica la recomendación.**
5. **Q16b-5 "Hoy" de la bandeja del director.** La bandeja (V2-14a) compara contra la versión vigente **hoy**; el formulario (D-502) compararía contra la vigente **a la fecha de inicio**. Opciones: **(a) dejar la bandeja como está y diferenciar solo el formulario** (el pedido ya creado muestra siempre lo mismo); (b) unificar y que la bandeja también use la fecha de inicio (cambia el texto de los pedidos nuevos, no de los ya creados); (c) mostrar ambos en la bandeja. **Recomiendo (b)** a mediano plazo por consistencia, pero **(a) en esta fase** para no tocar V2-14a: lo abro como mejora aparte si lo confirmás.

   **Decidida el 30-oct-2026: se aplica la recomendación para esta fase: (a)** la bandeja queda como está y solo el formulario compara contra la fecha de inicio. La unificación (b) queda como mejora aparte a abrir después.
6. **Q16b-6 Pago anual: ¿cuántas cards?** El mockup tiene una sola card "Pago anual", pero el tema es por carrera + año lectivo. Opciones: **(a) una card con selector de carrera y año (el `overview` pide `programId` y `termId`)**; (b) una card por carrera con el año corriente; (c) un valor global para todo el instituto (cambia el modelo de V2-06 y D-156 "por año lectivo"). **Recomiendo (a):** respeta el modelo y D-156 y el mockup solo suma un selector. Necesita que el mockup de Pago anual lo dibuje.

   **Decidida el 30-oct-2026: se aplica la recomendación.**
7. **Q16b-7 Alias legado de Mora (D-508).** ¿Se elimina `POST /late-payment-settings` cuando el front de Políticas lo reemplace (V2-16) o se mantiene hasta V2-17? Opciones: **(a) deprecado ahora y eliminado en el PR del front de Políticas**; (b) mantenido indefinidamente; (c) eliminado ya (rompe el front actual de Mora). **Recomiendo (a).**

   **Decidida el 30-oct-2026: se aplica la recomendación.**
