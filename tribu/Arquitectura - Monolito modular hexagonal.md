---
proyecto: tribu
tipo: arquitectura
estado: decidido (27-nov-2026)
---

# Arquitectura — Monolito modular hexagonal

Plan: [[Plan de implementación - Tribu MVP]] · Índice: [[Indice]]

## El requisito que manda

> "Tiene que ser todo plug and play para poder cambiar algún servicio a algo externo para escalar si es necesario." (Gabriel, 27-nov)

Toda dependencia de infraestructura (tiempo real, cache, colas, email, archivos, pagos, identidad, moderación, observabilidad) se accede **solo a través de un puerto** definido por el dominio. Cambiar un servicio propio por uno externo significa escribir un adapter, pasar la suite de contrato de ese puerto y cambiar una variable de entorno. **No se tocan use cases, entidades, controllers ni pantallas.**

## Patrones elegidos y por qué

| Patrón | Dónde | Por qué |
|---|---|---|
| **Monolito modular** | Un deployable `api` con un módulo NestJS por bounded context (`identity`, `presentation`, `live`, `quiz`, `results`, `entitlements`, `pricing`, `billing`, `notification`, `backoffice`, `collaboration`, `library`) | Un solo proceso es más rápido de construir y operar que microservicios. Los límites entre módulos son explícitos y verificados en CI, así que extraer uno después (por ejemplo, el gateway de tiempo real) es mover código, no rediseñarlo |
| **Hexagonal (Ports & Adapters)** | Cada módulo: `domain` → `application` → `infrastructure` / `interface` | Es lo que hace posible el plug and play: el dominio declara la interfaz y la infraestructura la implementa |
| **Use case (Command)** | `application/`: una clase por operación, con un método `execute(command)` tipado por el esquema zod | Cada operación de negocio está en un solo lugar, es testeable sin HTTP y se reusa desde REST, jobs o tests |
| **Strategy** | `QuestionTypeHandler` por tipo de pregunta; adapter de cada puerto elegido por configuración | Sumar un tipo de pregunta o un proveedor no toca el código existente (abierto/cerrado) |
| **Abstract Factory por configuración** | Módulos dinámicos de NestJS (`XModule.forRoot()`), que eligen el adapter según `TRIBU_<PORT>_PROVIDER` | El cambio de proveedor es una variable de entorno, sin `if` dispersos en el código |
| **Domain events + dos caminos de entrega** | Bus de eventos en proceso. **Camino efímero**: publicación al tiempo real después del commit. **Camino durable**: Transactional Outbox → dispatcher en pg-boss | El tiempo real necesita latencia baja y tolera perder mensajes (se resincroniza con `seq` + snapshot). Emails, webhooks y facturación no pueden perderse: van por outbox, que garantiza entrega al menos una vez y reintentos |
| **Anti-Corruption Layer** | Dentro de cada adapter externo (Mercado Pago, Paddle, ARCA, INDEC, Resend, Ably…) | Los tipos del proveedor nunca llegan al dominio. El adapter traduce a nuestros VO y eventos |
| **Value Objects** | `JoinCode`, `VoteKey`, `Nickname`, `Money`, `Percentage`, `Score`, `ChoiceSet` | Las invariantes quedan en un solo lugar y son imposibles de saltear |
| **Specification / Policy** | `ResultsLockPolicy`, `PresentationAccessPolicy`, `EntitlementPolicy` | Las reglas que deciden "¿se puede?" quedan centralizadas y testeables, sin `if`s repetidos en cada endpoint |

## Hexagonal pragmática en TypeScript (decidido el 27-nov)

La regla de dependencias se aplica completa. La ceremonia, solo donde paga:

- **Hay puerto** para todo servicio que se pueda cambiar por uno externo: los del catálogo de abajo. Ahí está el plug and play.
- **No hay puerto para la base de datos.** Postgres no se cambia de motor; escalarlo es cambiar la URL. Los repositorios son clases concretas sobre Drizzle que usan los tipos inferidos del schema (`typeof presentation.$inferSelect`), **sin mappers** entre entidad de dominio, de ORM y DTO. Se testean contra Postgres real con Testcontainers.
- **El dominio puro existe donde hay lógica**: puntaje del quiz, escala y normalización de la nube, `ResultsLockPolicy`, `EntitlementPolicy`, VO como `JoinCode` y `Money`. El CRUD simple (renombrar, reordenar, duplicar) va de use case a repositorio, sin entidades artificiales.
- **Los puertos son `interface` de TypeScript + un token `Symbol` para la inyección.** Los fakes de test son objetos literales que cumplen la interfaz; no se usan librerías de mocks.
- **Señal de alarma**: si una feature necesita más de 6 archivos para un CRUD, sobra abstracción. Se revisa con este criterio en el code review.

## Paradigma: objetos donde aportan, funciones puras donde alcanzan (decidido el 27-nov)

| Usar **clases** | Usar **funciones puras** |
|---|---|
| Use cases (NestJS inyecta las dependencias por constructor) | Cálculos sin estado: `timeBasedScore`, `wordCloudFontSize`, `bordaScore`, normalización de términos |
| Entidades con invariantes y transiciones: `LiveSession`, `QuizRound`, `AudienceQuestion`, `Subscription` | Mapeos y validaciones que ya resuelve zod |
| Value Objects inmutables: constructor privado + `static create()` que valida (`JoinCode`, `Money`, `Score`) | Helpers compartidos entre front y back en `packages/contracts` |
| Strategy y State: `QuestionTypeHandler`, `ScoringStrategy`, `AnswerMatcher` y todos los adapters de puertos | Componentes de React (funcionales, con hooks) |

Qué se evita:
- herencia de más de un nivel (composición antes que herencia);
- entidades anémicas, con solo getters y setters, cuando hay reglas que proteger;
- clases que solo agrupan funciones estáticas;
- `this` en código del front.

## Estructura de un módulo

```
apps/api/src/modules/live/
  domain/          entidades, VO, eventos, puertos propios (interfaces). Sin imports de NestJS, Drizzle ni socket.io
  application/     use cases: StartLiveSession, JoinLiveSession, SubmitResponse…
  infrastructure/  repositorios Drizzle, adapters de puertos propios
  interface/       controllers HTTP y handlers de socket (solo traducen y delegan al use case)
  live.module.ts
apps/api/src/platform/          puertos transversales y sus adapters (realtime, cache, jobs, mailer, storage, payments…)
```

**Regla de dependencias**, verificada en CI con `dependency-cruiser`:
- `domain` no importa nada externo.
- `application` solo importa `domain` y los puertos de `platform`.
- `infrastructure` e `interface` importan hacia adentro, nunca al revés.
- Un módulo no importa el `domain` de otro módulo: se comunican por use cases públicos (`index.ts` del módulo) o por eventos.
- **Cobro, precios y entitlements**: `billing → pricing → entitlements`, nunca al revés. La preventa vive en `billing` y usa `pricing` como cualquier otro cobro. `entitlements` (catálogo de features, planes, grilla y beneficios) no sabe de precios ni de cobro; `pricing` (precios versionados, reglas de ajuste e índice) no sabe de suscripciones ni de facturas; `billing` usa a los dos.
- **Solo `notification` importa `MAILER` y `WEB_PUSH_SENDER`** (NOT-60). Cualquier otro módulo avisa a una persona escribiendo un evento en el outbox.
- **`backoffice`** (staff, roles, permisos, 2FA, comandos `preview` → `confirm` y `adminAuditLog`) solo llama a use cases públicos de los demás módulos; ningún módulo de producto importa `backoffice`.

### Módulos

| Módulo | Qué contiene | Nace en |
|---|---|---|
| `identity` | Cuentas, sesión de Better Auth, perfil, organizaciones (workspace perezoso, P-67) | Fase 1 |
| `presentation`, `live` | Presentaciones, slides, sesiones en vivo, participantes | Fases 1–3 |
| `quiz`, `results` | Quiz competitivo; resultados, historial y exportación | Fases 4 y 7 |
| `entitlements` | Catálogo de features, planes como datos, grilla versionada, beneficios y restricciones, `EntitlementPolicy` (separado de `billing`) | Fase 8.1 (estructura en R0b) |
| `pricing` | `Price` + `PriceVersion`, reglas de ajuste por índice, valores del IPC, `PriceIndexProvider` | Fase 8 (estructura en R0b) |
| `billing` | Suscripciones, facturas, `BillingEngine`, `PaymentGateway`, `InvoiceIssuer`, conciliación. También la **preventa** (`prepaidSale`, olas, tope fiscal, importación y extensión de coberturas), con su propia `PresaleQuoteCalculator`: un test la compara contra `InvoiceComposer` para el mismo plan, línea, licencias y descuento (PV-13). Y la **seudonimización del export de la sombra**, como función de dominio | Fase 8 (preventa desde K2) |
| `notification` | Catálogo de avisos, canales (campana, email, push), preferencias, outbox de notificaciones ([[Spec - Notificaciones]]) | Fase 1 (núcleo y email); Fase 7 (campana y push) |
| `backoffice` | Staff, roles y permisos, 2FA, comandos auditados de la CLI y de la consola ([[Spec - Consola de administración]]) | R0b (CLI); Fase 8.2 (consola web) |
| `collaboration`, `library` | Workspace, roles y comentarios; biblioteca, plantillas y temas | Fases 9 y 10 |

## Catálogo de puertos

| Puerto | Responsabilidad | Adapter por defecto (propio) | Adapters externos previstos | Introducido en |
|---|---|---|---|---|
| `RealtimeGateway` | Publicar un evento en un canal | `SocketIoRealtimeGateway` (+ `@socket.io/redis-adapter` con más de una instancia) | `AblyRealtimeGateway`, `PusherRealtimeGateway` | Fase 1 |
| `RealtimeTokenIssuer` | Emitir credenciales para suscribirse a canales concretos | `SocketIoTokenIssuer` (JWT propio) | Ably token request, Pusher auth | Fase 1 |
| `RealtimeClient` (front, en `packages/realtime-client`) | Conectar, suscribir y desconectar en el navegador | `SocketIoRealtimeClient` | `AblyRealtimeClient`, `PusherRealtimeClient` | Fase 1 |
| `KeyValueStore` | Cache, presencia y contadores efímeros con TTL | `RedisKeyValueStore` (en dev y tests: `InMemoryKeyValueStore`) | Upstash, ElastiCache | Fase 1 |
| `RateLimiter` | Limitar por participante, IP o cuenta | `KeyValueRateLimiter` (sobre `KeyValueStore`) | Cloudflare / API gateway | Fase 1 |
| `Clock` / `IdGenerator` | Hora del servidor y UUID v7 | `SystemClock`, `UuidV7Generator` | — (existen para tests deterministas) | Fase 1 |
| `Telemetry` | Logs, métricas y trazas | OpenTelemetry SDK → stdout / Prometheus | Grafana Cloud, Datadog, Sentry (vía OTLP) | Fase 1 |
| `IdentityProvider` | Autenticar al presentador y resolver la cuenta actual | `BetterAuthIdentityProvider` | Clerk, Auth0, Cognito | Fase 1 |
| `JobScheduler` | Encolar trabajos y programarlos (fin del tiempo del quiz, cierre por countdown); lo vencido de negocio lo decide el `DueWorkRunner` | `PgBossJobScheduler` | BullMQ, SQS + EventBridge | Fase 1 (R0; adelantado de la Fase 3 porque el outbox y los vencimientos lo necesitan) |
| `ContentModerator` | Filtrar malas palabras y texto ofensivo | `WordListModerator` (lista local es/en) | OpenAI Moderation, Perspective API | Fase 5 |
| `BlobStorage` | Guardar exportaciones, imágenes y logos | `LocalDiskBlobStorage` / `S3BlobStorage` apuntando a MinIO | S3, R2, GCS (mismo adapter S3 + otra URL) | Fase 7 |
| `DocumentRenderer` | Generar el PDF y el XLSX de resultados | `ExcelJsRenderer`, `PlaywrightPdfRenderer` | Servicio de render externo | Fase 7 |
| `PaymentGateway` | Checkout, suscripción, webhooks y reembolso | `MercadoPagoPaymentGateway`, `BankTransferGateway` (y `FakeApprovingPaymentGateway` solo en `local` y `shadow`) | `PaddlePaymentGateway` (R5b, USD), Mobbex (post-MVP, P-100: se reabre solo si Mercado Pago no aprueba "Pagos automáticos") | Fase 8 |
| `BillingEngine` | Cotizar, iniciar checkout, cambiar plan o licencias, renovar, cancelar y reembolsar | `InHouseBillingEngine` (ARS), `FakeBillingEngine` (tests) | `PaddleBillingEngine` (R5b, USD) | Fase 8 |
| `InvoiceIssuer` | Emitir el comprobante fiscal | `ArcaInvoiceIssuer` (WSAA + `wsfev1`), `FakeInvoiceIssuer` | `wsfexv1` para factura E (R5b) | Fase 8 |
| `PriceIndexProvider` | Traer los valores del IPC para los ajustes de precio | Adapter de INDEC (API de series de tiempo, *a verificar*), carga manual de respaldo, `FakePriceIndexProvider` | — | Fase 8 (estructura en R0b) |
| `Mailer` | Enviar emails transaccionales localizados (solo lo llama `notification`) | `SmtpMailer` (Mailpit en dev y CI), `InMemoryMailer` (tests), `OpsMailboxMailer` (entorno `shadow`: todo al buzón de operación) | **Resend (default de producción al lanzar)**, SES, Postmark | Fase 1 |
| `MailDeliveryFeedback` | Recibir rebotes, quejas y entregas del proveedor de email | `NoopMailDeliveryFeedback` (SMTP no tiene webhooks) | `ResendDeliveryFeedback`, `SesDeliveryFeedback` | Fase 1 |
| `OutboxDispatcher` | Entregar eventos durables a sus consumidores | `PgBossOutboxDispatcher` | Kafka / SNS cuando haya consumidores fuera del monolito | Fase 1 |
| `WebPushSender` | Enviar push del navegador (Web Push con VAPID) | `VapidWebPushSender`, `InMemoryWebPushSender` (tests) | Servicio de push administrado | Fase 7 |
| `StaffIdentityProvider` | Autenticar al staff de la consola con 2FA, separado de los clientes (CD-3) | `BetterAuthStaffIdentityProvider` (segunda instancia, plugin `twoFactor`), `FakeStaffIdentityProvider` | — | Fase 8.2 (estructura en R0b, para la CLI) |

## Reglas de tiempo

- **Todo instante sale del puerto `Clock`.** Un lint prohíbe `new Date()` y `Date.now()` fuera del adapter.
- **Sin `now()` en SQL de negocio.** Ninguna columna con `default now()`, ningún trigger ni consulta de negocio con `now()` o `CURRENT_DATE`: el instante entra como parámetro desde el `Clock`. Un lint sobre las migraciones y las consultas lo verifica.
- **Lo vencido lo decide el `DueWorkRunner`.** Los vencimientos de negocio (renovaciones, dunning, cierre de evaluaciones, fin de beneficios, resumen diario, retención) se registran en `dueWork` (`dueAt`, `kind`, `key`, `status`) y un tick le pregunta al `Clock` qué venció; el `startAfter` de pg-boss solo sirve para lo técnico (H-07). Así el arnés con `FakeClock` y el `OffsetClock` de staging prueban meses en segundos.

## Topología de despliegue y superficies de la API

- **Una imagen, dos superficies.** `apps/api` corre como `api` (`TRIBU_API_SURFACE=public`, host `tribu.app`) y como `api-admin` (`TRIBU_API_SURFACE=admin`, host `admin.tribu.app`). La pública **no registra** los controllers de `/api/admin/*` y la de admin no registra los de la app (CD-2): misma base, mismos módulos, un solo deploy.
- **Contenedores**: `web` (`apps/web`), `admin` (`apps/admin`), `api`, `api-admin`, `postgres`, `redis` y `minio`, con un reverse proxy que enruta por host.
- Un meta-test verifica que la superficie pública no expone ninguna ruta de `/api/admin/*`.

## Datos personales (`PersonalDataContributor`)

Registro de `PersonalDataContributor` (Strategy): cada módulo que guarda datos personales implementa `export(userId)` y `erase(userId)`, y el use case de exportación o borrado de cuenta recorre el registro. Un test de arquitectura falla si una tabla con columnas marcadas como personales no tiene contribuidor. La retención es un dato por organización (P-13, P-37); la supresión frente a la retención (por ejemplo, notas de evaluaciones o registros fiscales) la decide cada contribuidor.

## Entornos y adapters por variable de entorno (C18, D51; aplicado el 27-nov-2026)

Hay cuatro entornos y todos corren **la misma imagen**. Lo único que cambia es la configuración: cada puerto elige su adapter con `TRIBU_<PORT>_PROVIDER`, y **el código no tiene ningún `if` por entorno**. Un test de arquitectura falla si algún módulo lee el nombre del entorno.

| Entorno | Para qué | Base y cola | Adapters que cambian |
|---|---|---|---|
| `local` | Desarrollo | Postgres y Redis en Docker | `Mailer` → Mailpit; `PaymentGateway` → fake; `InvoiceIssuer` → fake; `Clock` → `OffsetClock` disponible |
| `staging` | Integración y demos (R0a vive acá) | Propias | Sandbox de las pasarelas; ARCA de homologación; `Clock` → `OffsetClock` con comando auditado |
| `shadow` | Facturación en sombra antes de abrir el cobro (preparación en K6, S68–S69; ventana S70–S77) | Propias (`tribu_shadow`) | `TRIBU_PAYMENT_GATEWAY_PROVIDER=fake-approving`, `TRIBU_INVOICE_ISSUER_PROVIDER=arca-homologacion`, `TRIBU_MAILER_PROVIDER=ops-mailbox`, `TRIBU_WEB_PUSH_SENDER_PROVIDER=disabled`; `TRIBU_SHADOW_TOOLS_ENABLED=true`; datos seudonimizados (D68) |
| `production` | Clientes reales | Propias | Los reales. Nunca guarda datos simulados (principio 13 del plan maestro) |

Reglas:
- Las migraciones son las mismas en los cuatro entornos; ningún entorno tiene tablas exclusivas en su esquema de dominio. `shadowSample` nace en la migración común y queda vacía en producción (D76).
- **Lo que se ve distinto por entorno sale de la configuración, no del nombre del entorno** (D76):
  - `TRIBU_ENV_BANNER` (texto y color) define la banda fija que muestran las dos consolas y el prompt de la CLI; vacía en producción, sin banda;
  - `TRIBU_SHADOW_TOOLS_ENABLED` habilita los comandos `shadow:*` (solo `true` en `shadow`).
  El test "ningún módulo lee el nombre del entorno" se mantiene.
- El staff tiene credenciales y 2FA propios de cada entorno.
- La información fluye en un solo sentido: `production` → `shadow` por un export firmado y cifrado. Nada de `shadow` o `staging` se lee desde `production`.
- **Seudonimización del export**: es una función de dominio del módulo `billing` (no un script de infraestructura), que reemplaza cada campo personal por un valor estable derivado con una clave propia de la sombra. Se construye en K4, junto con el cifrado y el spike S14. Su test recorre el esquema del export y falla si **algún campo personal sale sin seudonimizar** (usa las mismas marcas de columnas personales que `PersonalDataContributor`).
- Adapters que existen solo para estos entornos: `OpsMailboxMailer` (`Mailer`) y `FakeApprovingPaymentGateway` (`PaymentGateway`), cada uno con la misma suite de contrato que los reales.

## Cómo se elige un adapter (ejemplo con tiempo real)

```ts
export const REALTIME_GATEWAY = Symbol('RealtimeGateway')

export interface RealtimeGateway {
  publish(channel: RealtimeChannel, event: RealtimeEvent): Promise<void>
}

@Module({})
export class RealtimeModule {
  static forRoot(): DynamicModule {
    return {
      module: RealtimeModule,
      global: true,
      providers: [{
        provide: REALTIME_GATEWAY,
        inject: [ConfigService, ModuleRef],
        useFactory: (config: ConfigService, refs: ModuleRef) =>
          ({ socketio: () => refs.create(SocketIoRealtimeGateway),
             ably: () => refs.create(AblyRealtimeGateway),
             memory: () => new InMemoryRealtimeGateway() })[config.getOrThrow('TRIBU_REALTIME_PROVIDER')](),
      }],
      exports: [REALTIME_GATEWAY],
    }
  }
}
```

Los use cases reciben `@Inject(REALTIME_GATEWAY) gateway: RealtimeGateway`. En el front, `GET /api/realtime/connection` devuelve `{ provider, url, token, channels }` y `createRealtimeClient(provider)` elige el adapter del navegador. **Cambiar de proveedor se hace en los dos lados con la misma variable de entorno.**

## Tests de contrato (la garantía del plug and play)

Cada puerto tiene en `apps/api/test/contracts/` una suite reutilizable que cualquier adapter tiene que pasar:

```ts
export function realtimeGatewayContract(makeGateway: () => Promise<RealtimeGateway>, makeSubscriber: SubscriberFactory) {
  it('entrega un evento publicado a un suscriptor del canal', …)
  it('no entrega a un suscriptor de otro canal', …)
  it('respeta el orden por seq dentro de un canal', …)
  it('rechaza suscripciones a canales no incluidos en el token', …)
}
```

- En cada PR, CI corre la suite contra los adapters propios (Socket.IO con Redis en Testcontainers, y en memoria).
- Los adapters externos corren la misma suite en un job nocturno con credenciales de sandbox.
- **Un adapter nuevo no se mergea sin pasar su suite de contrato.**

## Dos caminos para los eventos

```mermaid
flowchart LR
  UC[Use case] -->|en la misma tx| DB[(Postgres)]
  UC -->|domain event| BUS[EventBus en proceso]
  BUS -->|AFTER COMMIT, efímero| RT[RealtimeGateway]
  UC -->|insert en la misma tx| OB[(outbox_event)]
  OB --> DISP[OutboxDispatcher<br/>pg-boss, reintentos]
  DISP --> NS[NotificationService]
  NS --> MAIL[Mailer]
  NS --> PUSH[WebPushSender]
  DISP --> PAY[PaymentGateway webhooks]
  DISP --> EXT[Consumidores futuros<br/>Kafka/SNS]
```

- **Efímero (tiempo real)**: si se pierde un mensaje, el cliente detecta el hueco de `seq` y pide el snapshot. No vale la pena pagar la latencia del outbox por cada voto.
- **Durable**: avisos a personas (todos pasan por `NotificationService`, que elige campana, email o push), alta de suscripción, generación de exportaciones. Se escribe en `outbox_event` en la misma transacción y un dispatcher lo entrega con reintentos e idempotencia (`eventId`).

## Camino de escala, paso por paso, sin reescribir

1. **Una instancia** (MVP): api + web + Postgres + Redis en un VPS.
2. **Varias instancias de api**: se activa `@socket.io/redis-adapter` (configuración), con sticky sessions en el balanceador.
3. **El tiempo real como servicio aparte**: el mismo código con otro entrypoint (`main.realtime.ts`) que solo levanta `RealtimeModule` y los handlers de socket. La api publica a través de Redis.
4. **Delegar el tiempo real**: `TRIBU_REALTIME_PROVIDER=ably`, sin el servicio de socket propio.
5. **Cada otro puerto se escala igual**: se cambia el adapter por el servicio administrado cuando la medición lo justifique (regla del proyecto: cache y servicios externos solo con medición).

## Checklist para agregar un adapter nuevo

- [ ] Implementa la interfaz del puerto sin agregarle métodos.
- [ ] Traduce los tipos del proveedor dentro del adapter (ACL); ninguno sale hacia el dominio.
- [ ] Pasa la suite de contrato del puerto.
- [ ] Se registra en el `forRoot()` del módulo con su clave de `TRIBU_<PORT>_PROVIDER`.
- [ ] Documenta sus variables de entorno en `.env.example`.
- [ ] Expone health check y métricas propias (latencia y errores del proveedor).
