---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop
---

# Spec — Sentry para errores

**Solo diseño, todavía no implementado.** Índice de la épica:
[[Épica 17 - Observabilidad]].

## Depende de

Nada en sentido estricto. Se integra mucho mejor **después** de
[[Spec - Logs estructurados JSON con MDC]], porque Sentry puede adjuntar el
`requestId` del MDC a cada evento y así enlazar la excepción con los logs de
ese request, pero funciona igual sin eso.

## Por qué hace falta si ya hay métricas

Es la pregunta obvia y vale escribirla. El dashboard de la
[[Spec - Dashboards y alertas]] te dice **que** la tasa de 5xx subió al 8% en
`/enrollments`. No te dice cuál excepción, en qué línea, con qué parámetros, ni
si le pasa a un usuario o a todos. Para eso hay que ir a los logs y grepear,
que es exactamente lo que se quiere evitar. Sentry agrupa las excepciones por
firma, cuenta ocurrencias, guarda el stack trace y el contexto del request, y
manda un mail la primera vez que aparece una nueva.

Las métricas responden "¿está mal?". Sentry responde "¿qué está mal?".

## Contexto verificado del free tier (plan Developer)

Verificado el 2026-09-23:

| Recurso | Plan Developer (gratis) |
|---|---|
| Errores | **5.000/mes** |
| Usuarios | **1** |
| Retención | 30 días |
| Spans (tracing) | 5 M |
| Logs | 5 GB |
| Session replays | 50 |
| **Uptime monitors** | **1** |
| **Cron monitors** | **1** |

Fuentes: [Sentry free plan](https://sentrypricing.com/free-plan),
[pricing 2026](https://costbench.com/software/developer-tools/sentry/).

Dos observaciones que cambian el diseño:

1. **5.000 errores/mes es poco si hay un error ruidoso.** Un bug que se dispara
   en un endpoint que el frontend pollea puede consumir la cuota del mes en un
   día. Por eso la decisión 3 (filtrado) no es opcional.
2. **El plan incluye 1 uptime monitor y 1 cron monitor.** El monitoreo de
   uptime externo se declaró fuera de alcance de la épica por no querer dar de
   alta un servicio más — pero si Sentry entra igual, ese monitor **viene de
   regalo** y no cuesta una cuenta adicional. Ver "Oportunidad" abajo.

## Decisiones tomadas

1. **Apagado por defecto**, igual que el exporter de la Fase 2: el DSN sale de
   `${SENTRY_DSN:}` con default vacío. Sin DSN, el SDK no envía nada. Nadie
   quiere que un `./mvnw verify` o el CI mande eventos de test a la cuenta.

2. **`send-default-pii=false`, explícito.** Es el default del SDK, pero se deja
   escrito porque es **la** decisión importante de esta fase: activarlo manda
   IP, headers y cuerpo del request a un tercero. Esta app maneja datos de
   alumnos, potencialmente menores. Lo que se identifica es el `userId`
   numérico y nada más, con el mismo criterio de la Fase 5.

3. **Filtrado de ruido antes de enviar** (`BeforeSendCallback`): las
   excepciones de negocio esperadas no son errores de sistema. El repo tiene un
   paquete `exception/` con cosas como `RoleNotFoundException` o
   `RoleNotAssignableByActorException` — un 404 o un 403 legítimos no tienen
   por qué consumir la cuota de 5.000. Se envían las excepciones no
   controladas y los 5xx; se descartan las que el `@ControllerAdvice` ya mapea
   a 4xx. **Hay que revisar el `exception/` real al implementar** y armar la
   lista concreta, no adivinarla desde esta spec.

4. **Tracing apagado (`traces-sample-rate=0`) en el arranque.** El tracing de
   Sentry compite con lo que ya hacen las métricas de la Fase 1 y consume
   cuota de spans. Se puede activar con un sample rate bajo más adelante si se
   quiere ver el desglose de un endpoint lento, pero arrancar con todo
   encendido es la forma más rápida de quedarse sin cuota sin haber sacado
   valor.

5. **Un solo usuario** es una limitación real del plan, no un detalle: quien
   tenga la cuenta es el único que puede triagear. Si mañana hay dos personas
   dando soporte, esto se rompe y hay que evaluar el plan pago o mover el
   triage al canal de notificaciones.

## Diseño técnico

### Dependencia nueva (`backend/pom.xml`)

```xml
<dependency>
    <groupId>io.sentry</groupId>
    <artifactId>sentry-spring-boot-starter-jakarta</artifactId>
</dependency>
```

Jakarta, no la variante vieja: Spring Boot 3.5.7 usa `jakarta.*`, no
`javax.*`. La versión la maneja el BOM de Sentry, que hay que agregar, o se fija
explícita — verificar al implementar cuál conviene.

### Propiedades nuevas (`application.properties`)

```properties
sentry.dsn=${SENTRY_DSN:}
sentry.environment=${APP_ENV:local}
sentry.send-default-pii=false
sentry.traces-sample-rate=0
sentry.max-request-body-size=none
sentry.logging.minimum-event-level=error
```

`sentry.environment` reutiliza la misma variable `APP_ENV` que los tags de
métricas de la Fase 1, para que el ambiente se llame igual en los dos lados.

### `BeforeSendCallback` (clase nueva)

Un `@Bean` en `config/` que implementa `SentryOptions.BeforeSendCallback`:

- Descarta los eventos cuya excepción esté en la lista de excepciones de
  negocio ya mapeadas a 4xx.
- Enriquece el evento con el `requestId` del MDC (si la Fase 5 ya está), como
  tag, para poder saltar del error al log.
- **Nunca** agrega email, nombre ni documento al evento.

### Integración con el MDC de la Fase 5

El starter de Sentry copia el MDC al contexto del evento automáticamente. Con
`requestId` y `userId` ya en el MDC, el enlace error ↔ log sale sin código
extra. Si la Fase 5 todavía no está hecha, esta parte simplemente no aporta
nada y no rompe.

## Oportunidad: el uptime monitor y el cron monitor incluidos

Fuera del alcance decidido para esta fase, pero vale dejarlo anotado porque
cambia el cálculo de una decisión ya tomada:

- El **uptime monitor** incluido puede pingear `/actuator/health` (que la Fase
  1 deja público) desde afuera. Es la única capa que detecta que el proceso
  murió, y era el motivo por el que se iba a necesitar UptimeRobot o Better
  Stack. Con Sentry adentro, ya está pago.
- El **cron monitor** incluido puede vigilar uno de los 4 jobs `@Scheduled`.
  Es redundante con la alerta de `batch_job_last_success_age_seconds` de la
  Fase 3, así que probablemente no haga falta — pero sirve como respaldo
  independiente, porque no depende de que la app esté empujando métricas.

Los dos requieren que la app esté publicada en una URL accesible, que hoy no
lo está. **Retomar cuando haya despliegue**, y actualizar el índice de la
épica para sacar el uptime externo de "fuera de alcance".

## Criterios de aceptación

- **Dado** que no seteo `SENTRY_DSN`, **cuando** arranco el backend,
  **entonces** arranca normal y no hace ninguna conexión saliente a Sentry.
- **Dado** que corre `./mvnw clean verify` en CI, **cuando** termina,
  **entonces** no llegó ningún evento a Sentry.
- **Dado** el DSN configurado, **cuando** un endpoint lanza una excepción no
  controlada, **entonces** en Sentry aparece el evento con el stack trace, el
  nombre del endpoint y el `environment` correcto.
- **Dado** el DSN configurado, **cuando** un endpoint devuelve un 404 de
  negocio mapeado por el `@ControllerAdvice`, **entonces** **no** se crea
  ningún evento en Sentry.
- **Dado** cualquier evento en Sentry, **cuando** lo abro, **entonces** no
  contiene email, nombre, documento ni cuerpo del request.
- **Dado** que la Fase 5 está implementada, **cuando** miro un evento,
  **entonces** trae el tag `requestId` que permite encontrar los logs de ese
  request.
- **Dado** un DSN inválido, **cuando** arranco la app, **entonces** la app
  funciona normal (un fallo del SDK no puede tumbar la API).

## Patrón de diseño usado

**`BeforeSendCallback` — Chain of Responsibility / interceptor de salida.**

Sentry expone un hook que se ejecuta sobre cada evento antes de enviarlo, y que
puede devolver el evento modificado o `null` para descartarlo. Es el mismo
esquema de filtro-con-veto que el `MeterFilter` de la
[[Spec - Instrumentación con Micrometer y Actuator]]: un punto de extensión
donde el framework delega la decisión de "esto se registra o no" a código
nuestro, sin que quien produce el evento (cualquier `throw` de la app) tenga
que saber nada.

Se reutiliza acá por el mismo motivo que allá: la alternativa sería que cada
lugar que lanza una excepción decida si reportarla, lo que significa meter una
dependencia de monitoreo en el código de dominio. El callback concentra esa
política en un archivo.

Vale notar la simetría: en la Fase 1 el filtro protege una **cuota de
cardinalidad** (10.000 series); acá protege una **cuota de eventos** (5.000
errores/mes). Mismo patrón, mismo tipo de problema.

## Alcance

- `backend/pom.xml` — la dependencia (y el BOM de Sentry si hace falta).
- `application.properties` — el bloque `sentry.*`.
- `config/` — el `BeforeSendCallback`.
- `.env.example` — `SENTRY_DSN` vacío.
- Alta manual de la cuenta de Sentry y carga del DSN.
- Tests (abajo).

Fuera: Sentry en el **frontend** (es otra cuenta de cuota y otra spec, aunque
el mismo plan free la cubriría), tracing, session replay, y los monitores de
uptime/cron de la sección "Oportunidad".

## Tests

1. **`@SpringBootTest`** — sin DSN, el contexto levanta y el cliente de Sentry
   queda inhabilitado.
2. **Test del `BeforeSendCallback`** — unitario, sin red: un evento con una
   excepción de negocio de la lista devuelve `null`; uno con una excepción no
   controlada devuelve el evento.
3. **Test de scrubbing** — un evento construido con datos de usuario sale del
   callback sin email ni nombre.
4. **`@SpringBootTest` con DSN inválido** — la app levanta y sirve requests.

Lo que **no** se puede testear automáticamente es que el evento llegue y se vea
bien en la consola de Sentry; eso va al checklist manual.

### Cierre de fase

Del *Checklist de QA obligatorio* (`docs/context/testing.md`): **no aplican**
los ítems 1 y 2 (Bruno) — no hay endpoints nuevos. **Sí aplican** el reporte
`QA - Fase 6 - Sentry para errores.md` en esta carpeta y `./mvnw test`
completo.

El reporte de esta fase tiene una obligación extra: una sección explícita de
**qué campos se revisaron en un evento real buscando PII**, campo por campo. No
alcanza con "se verificó que no hay PII" — esta app maneja datos de alumnos
potencialmente menores y el evento se va a un tercero, así que la evidencia
tiene que ser específica sobre qué se miró.

## Verificación

```bash
./mvnw clean verify
```

```bash
# Sin DSN: arranca limpio, sin tráfico saliente
JWT_SECRET=dev-secret ./mvnw spring-boot:run
```

```bash
# Con DSN: forzar una excepción no controlada y ver que llega
SENTRY_DSN=... JWT_SECRET=dev-secret ./mvnw spring-boot:run
```

A mano, en la consola de Sentry:

1. Confirmar que el evento forzado aparece con stack trace y `environment`
   correcto.
2. Provocar un 404 de negocio y confirmar que **no** genera evento.
3. Abrir el evento y revisar campo por campo que no haya PII.
4. Si la Fase 5 está hecha: copiar el `requestId` del evento y confirmar que
   encuentra los logs de ese request.
5. Revisar el panel de cuota después de una semana y proyectar si 5.000/mes
   alcanza. Si no alcanza, el problema casi siempre es un error ruidoso que hay
   que arreglar o filtrar — no un plan insuficiente.
