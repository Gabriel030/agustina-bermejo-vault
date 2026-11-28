---
proyecto: agustina-bermejo-app
tipo: spec
epica: E17
fecha: 2026-11-28
estado: propuesta para aprobación de Gabriel (solo lectura sobre develop c4bf330eb)
relacionado: "[[Épica 17 - Observabilidad]], [[Épica 29 - Salida a producción y operación real]]"
---

# E17 Observabilidad: brecha real y rebanadas (28-nov)

## 1. Resumen

El tablero dice 3/6 (50 %). Contra develop el avance real es mayor, alrededor del **70 %**, porque la Fase 6 (Sentry) está casi toda construida aunque la nota la marca «para implementar», y la Fase 3 (dashboards y alertas) tiene una versión parcial que nació dentro de E29 (#872). Lo que **no** existe es la Fase 2 (Grafana Cloud): no hay `micrometer-registry-otlp` en `backend/pom.xml`.

Lo único que de verdad bloquea la épica es el servidor: sin hosting definido no se puede activar GlitchTip ni probar el monitoreo en vivo. Desde el código quedan rebanadas chicas.

## 2. Paquetes por fase

| Fase | Estado | Evidencia o qué falta |
|---|---|---|
| 1 Micrometer y Actuator | HECHO | `micrometer-registry-prometheus` en `pom.xml`; `management.*` en `application.properties` (líneas 200-239); histograma apagado (`percentiles-histogram.all=false`) y SLO acotado; actuator con usuario y clave (`ACTUATOR_USER`/`ACTUATOR_PASSWORD`). Caddy bloquea `/api/actuator/*` salvo `health`. QA de fase en el vault. |
| 2 Grafana Cloud | FALTA | Sin dependencia OTLP, sin propiedades `GRAFANA_*`. Por la decisión de E29 B2 (Prometheus + Grafana propios en el perfil `monitoring`) la fase perdió urgencia. Ver pregunta 1. |
| 3 Dashboards y alertas | PARCIAL | Hay `deploy/monitoring/prometheus/alerts.yml` con 9 reglas (BackendDown, HighLatency, HighLatencyP95, High5xxRate, DbPoolExhausted, DiskAlmostFull, BackupMissing, BackupFailed, BackupMetricsAbsent) y un solo dashboard `overview.json` con 8 paneles (arriba, backup, disco, pool, pedidos por estado, latencia, conexiones, heap). Falta: el dashboard de **Tráfico** (RPS por endpoint, 4xx, endpoints lentos), el panel de GC/threads/errores logueados, y la **alerta de jobs batch**. La pieza de código ya existe: `shared/scheduling/ScheduledJobRunRecorder.java` publica un gauge de último éxito y un timer por job (42 clases con `@Scheduled`), pero ninguna regla ni panel lo consume. |
| 4 Stack local Prometheus + Grafana | HECHO | `deploy/monitoring/docker-compose.monitoring.yml`, perfil `monitoring`, retención `PROMETHEUS_RETENTION=30d`, `docs/deploy/monitoring.md`. Pendiente solo la prueba en vivo (E29 B3, depende del servidor). |
| 5 Logs JSON con MDC | HECHO | `logback-spring.xml` con appender JSON (ECS) fuera de desarrollo y `requestId`/`userId` en el MDC. Falta el destino y la retención (E29 B4): rotación del driver de logs de Docker en `docker-compose.prod.yml`, hoy sin `logging:`. |
| 6 Sentry/GlitchTip | CASI HECHO | Backend: `io.sentry:sentry` 8.63.0, inerte con `SENTRY_DSN` vacío, `SentryEventScrubber` por lista de permitidos (#1303); túnel `POST /public/monitoring/tunnel` con tope global (#1382, #1504); tope de eventos 5xx (#1506); front cableado (#1352, #1396) con scrub de mensajes de menores (#1499) y tope de eventos (#1496); overlay de GlitchTip 7.0.0 y runbook (`deploy/glitchtip/`, `docs/deploy/glitchtip.md`, #1495). Falta: el reporte `QA - Fase 6` en la carpeta de la fase, verificar los criterios de la spec contra el código, y **activar** (requiere servidor; ver §5). El propio runbook marca «NO VERIFICADO» los nombres de variables de GlitchTip (salieron del código fuente del tag, no de la doc oficial). |

## 3. Rebanadas propuestas

Convención de tipo: A = sin pantalla (backend, config, infra), B = cambia una pantalla, C = pantalla nueva. Ninguna rebanada de E17 toca pantallas.

### 17-A Alerta y panel de jobs batch (Fase 3, parte 1)

- **Alcance:** regla `ScheduledJobStale` en `alerts.yml` sobre el gauge de último éxito de `ScheduledJobRunRecorder` (umbral por job diario: 26 h, con `for: 1h`) y un panel «Antigüedad de cada job» en el dashboard. Verificar primero el nombre real de la métrica en el scrape (`LAST_SUCCESS_METER`) para no inventarla. Sin código Java si el nombre ya sirve.
- **Tipo / tamaño:** A / S. **Depende de:** nada.
- **Aceptación:**
  - Given el backend publicando el gauge de un job, When la regla se evalúa con `promtool test rules`, Then el job con más de 26 h sin éxito dispara la alerta y uno con 2 h no.
  - Given un job que nunca corrió desde el arranque, When se evalúa la regla, Then no dispara una falsa alarma en el primer arranque (decisión explícita en la regla: ausencia no es antigüedad).
  - Given `deploy-checks` en el CI, When corre, Then valida la sintaxis de `alerts.yml` (hoy el job solo hace shellcheck de scripts).
- **Seguridad:** no.

### 17-B Dashboard de Tráfico y completar el de Salud (Fase 3, parte 2)

- **Alcance:** segundo dashboard provisionado (`traffic.json`) con RPS total y por endpoint (top 10), tasa de 5xx, 4xx por endpoint, latencia promedio y endpoints más lentos; sumar a Salud GC, threads, errores logueados y jobs. Sin histograma (el promedio es lo único honesto sin buckets).
- **Tipo / tamaño:** A / M. **Depende de:** 17-A (comparten archivo de reglas, conviene secuenciar). Solo sirve el perfil `monitoring`.
- **Aceptación:**
  - Given el perfil `monitoring` levantado con tráfico de prueba, When se abre «Tráfico», Then cada panel devuelve datos con el scrape local.
  - Given un dashboard editado a mano en la consola de Grafana, When se reinicia Grafana, Then vuelve a la versión del repo (provisioning sin edición).
  - Given el cardinality guard, When se agrega el dashboard, Then ninguna query usa `uri` sin `topk` (para no pedir las ~2.500 series completas).
- **Seguridad:** no.

### 17-C Logs: destino y retención (E29 B4, Fase 5)

- **Alcance:** `logging: driver json-file` con `max-size`/`max-file` en los servicios de `docker-compose.prod.yml`, `docs/deploy/` con cómo leer el JSON (`docker compose logs backend | jq`) y por `requestId`, y un smoke que verifica que una línea de log del backend parsea como JSON. Sin Loki (fuera de alcance de la épica).
- **Tipo / tamaño:** A / S. **Depende de:** nada.
- **Aceptación:**
  - Given el compose de producción, When se hace `docker compose config`, Then todos los servicios tienen tope de tamaño de log.
  - Given una request con `X-Request-Id`, When se busca ese id en el log JSON, Then aparecen todas las líneas de esa request.
  - Given el perfil local, When se arranca el backend, Then la consola sigue legible (no JSON).
- **Seguridad:** no (pero revisar que el JSON no loguee claves; la sanitización ya existe en `LogSanitizer`).

### 17-D Cierre de Fase 6: QA y activación en staging (Sentry/GlitchTip)

- **Alcance:** (1) reporte `QA - Fase 6` contra los criterios de la spec; (2) un IT que fije «sin DSN no hay tráfico saliente» y «DSN inválido no impide arrancar»; (3) cuando exista el servidor, activación guiada en staging con un 5xx controlado y revisión del evento depurado. La parte 3 la ejecuta Gabriel con el agente (ver §5).
- **Tipo / tamaño:** A / S (partes 1 y 2) + operación.
- **Aceptación:**
  - Given `SENTRY_DSN` vacío, When arranca el backend, Then no abre ninguna conexión saliente y la app responde normal.
  - Given un DSN inválido, When arranca, Then el backend arranca igual y loguea el problema una vez.
  - Given un 5xx forzado en staging con DSN válido, When se abre el evento en GlitchTip, Then trae `requestId`, clase de la excepción y stack, y no trae mensaje, usuario, headers ni cuerpo.
  - Given un 404 o un 409 de negocio, When ocurre, Then no se reporta.
- **Seguridad: SÍ (revisión Opus).** Es el único flujo de la épica que saca datos del backend, y hay datos de menores.

### 17-E Grafana Cloud (Fase 2)

- **Alcance:** registry OTLP, variables por entorno con default vacío, scrape de 60 s (requisito duro por la cuota de 10.000 series).
- **Recomendación:** **no hacerla ahora** y marcarla como «descartada salvo que el hosting elegido no pueda correr Prometheus». Ver pregunta 1. Si se hace: A / M, depende de que exista hosting, con aceptación Given-When-Then de la propia spec (sin variables no habla con nadie; token inválido no impide arrancar).
- **Seguridad: SÍ** (token de Grafana, egreso de métricas).

## 4. Orden sugerido

17-A, 17-C y la parte 1 y 2 de 17-D pueden ir en paralelo (archivos distintos). 17-B después de 17-A. 17-E no entra. En total son cuatro rebanadas reales (A, B, C, D) más la decisión sobre la Fase 2.

## 5. Lo que requiere a Gabriel (fuera del código)

- **Elegir el hosting** (A2 de E29). Es el bloqueo de todo lo «en vivo»: levantar el perfil `monitoring` (B3), activar GlitchTip y cualquier monitor externo.
- **Servidor para GlitchTip**: misma máquina o aparte, más Postgres y Redis propios del overlay; hay que crear la organización, el proyecto Java y copiar el DSN interno a `deploy/.env`.
- **Monitor externo gratuito** (healthchecks.io o UptimeRobot) y el valor de `UPTIME_HEARTBEAT_URL`: es la única alerta que sigue viva si cae la máquina entera. Hoy `uptime-check` corre en el mismo host.
- **Destino de las alertas** de Alertmanager: webhook o bot de Telegram (token y chat id).
- Confirmar con el proveedor de GlitchTip (si fuera uno externo) región, retención y DPA, como pide `docs/deploy/sentry.md`. Con self-hosted esto no aplica.

## 6. Qué puede hacer un agente

17-A, 17-B, 17-C y las partes 1 y 2 de 17-D, todas sin tocar contratos ni migraciones. Convención de la épica: sin comentarios en código nuevo, nada de credenciales en el repo.

## 7. Preguntas para Gabriel

1. **¿Descartamos la Fase 2 (Grafana Cloud)?** Recomiendo que sí: el stack propio (Fase 4 + perfil `monitoring`) ya cubre dashboards y alertas sin cuenta externa, con retención de 30 días contra los 14 del free tier, y no hay que mantener un token más. Se retoma solo si el hosting elegido no tiene recursos para Prometheus.
2. **¿GlitchTip en el mismo servidor que la app?** Recomiendo que sí al principio, con límite de memoria en el overlay, porque un servidor aparte duplica costo y operación para un instituto; si la máquina queda justa, se apaga GlitchTip y no se activa el DSN (el SDK queda inerte).
3. **¿A dónde van las alertas?** Recomiendo Telegram (un bot, gratis, llega al celular) con el mismo canal para caída, backup y jobs.
4. **¿Pedimos un monitor externo desde el día uno?** Recomiendo que sí (healthchecks.io, plan gratuito): es lo único que avisa si se cae el servidor entero y cuesta cero.
