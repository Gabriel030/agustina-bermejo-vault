---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: implementado
rama base: develop
---

# Spec — Stack local Prometheus y Grafana

**Implementado.** Reporte de cierre:
[[QA - Fase 4 - Stack local Prometheus y Grafana]].

Índice de la épica: [[Épica 17 - Observabilidad]].

**Corrección sobre el cálculo de disco**: esta spec proyectaba con ~2.500
series estimadas, pero la Fase 1 midió **~3.700**. Con el número real son
**~10,7 MB/día y ~3,9 GB/año**, y el tope de 10 GB recién se alcanzaría a los
~2,6 años. La conclusión no cambia: manda la retención de 365 días y el tope
queda como red de contención.

## Depende de

[[Spec - Instrumentación con Micrometer y Actuator]], que expone
`/actuator/prometheus` protegido con Basic. **No** depende de la Fase 2: este
stack scrapea el endpoint directamente, sin pasar por Grafana Cloud.

**Relación con la Fase 3, que conviene aclarar**: esta fase se puede hacer sin
[[Spec - Dashboards y alertas]] — queda un Grafana con el datasource
configurado y sin dashboards, y se exploran las métricas con Explore. Pero el
provisioning que se describe abajo monta el directorio de dashboards, así que
si la Fase 3 ya existe, sus JSON se cargan solos; si todavía no existe, el
directorio queda vacío y Grafana levanta igual. Diseñar el provisioning
tolerando el directorio vacío es parte del alcance.

Es la respuesta al límite de **14 días de retención** del free tier: la misma
instrumentación alimenta los dos destinos, Cloud para el día a día y esto para
el histórico largo.

## Contexto verificado antes de diseñar

- `docker-compose.yml` (raíz) **solo tiene el servicio `postgres`** con un
  volumen `postgres_data`. `docker-compose.qa.yml` tiene un `postgres-qa` en el
  puerto 5433, a propósito sin volumen persistente.
- **No existe ningún `Dockerfile` en el repo** — verificado con `find` sobre el
  working tree y con `git ls-tree` sobre `origin/develop` y `origin/master`. El
  backend corre directo en el host con `./mvnw spring-boot:run`, en el puerto
  8080.
- Esto contradice el `Indice.md` del roadmap, que marca **Épica 6 · Fase 1
  (Dockerizar) como ✅**. La propia `[[Spec - Dockerizar backend y frontend]]`
  dice "Solo diseño, todavía no implementado". Gana el código.
- Estimación de la Fase 1: **~2.500 series activas**.

## La consecuencia de que el backend no esté containerizado

Prometheus va a correr adentro de Docker y el backend afuera, en el host. Eso
significa que el target del scrape **no puede ser `backend:8080`** (no existe
ese servicio en la red de compose). Hay que apuntar a
`host.docker.internal:8080`, que en Docker Desktop (macOS/Windows) resuelve al
host, y en Linux requiere declararlo explícitamente:

```yaml
extra_hosts:
  - "host.docker.internal:host-gateway"
```

Se deja puesto en las dos plataformas: en macOS es redundante pero inofensivo,
y evita que el compose funcione en una máquina y no en otra.

**El día que se implemente Épica 6 Fase 1 de verdad**, el target pasa a ser
`backend:8080` y esta complicación desaparece. Dejarlo anotado como el primer
cambio a hacer cuando eso ocurra.

## Decisiones tomadas

1. **Archivo de compose separado: `docker-compose.observability.yml`.** No se
   mete en el `docker-compose.yml` principal. Motivo: el compose principal es
   lo que alguien levanta para trabajar en la app, y no tiene por qué arrastrar
   dos servicios más de monitoreo cada vez. Se levanta con
   `docker compose -f docker-compose.observability.yml up -d` cuando se lo
   necesita. Mismo criterio de separación que ya se usó con
   `docker-compose.qa.yml`.

2. **Retención de 365 días con tope de tamaño.** Las dos banderas juntas:
   `--storage.tsdb.retention.time=365d` y
   `--storage.tsdb.retention.size=10GB`. La primera es la política; la segunda
   es la red de contención por si algún día una etiqueta de alta cardinalidad
   se cuela y la proyección se va al demonio. Gana la que se cumpla primero.
   **No hace falta ningún cron ni script de limpieza**: Prometheus borra
   bloques viejos solo.

3. **Scrape cada 60 segundos**, igual que el step de la Fase 2. Acá no hay
   límite de cuota que lo obligue, pero mantener el mismo intervalo hace que
   las queries de los dashboards de la Fase 3 (con ventanas `[5m]`) den los
   mismos números contra los dos backends. Bajarlo a 15s acá y dejarlo en 60s
   en Cloud produciría gráficos distintos para el mismo dato, que es una fuente
   de confusión cara.

4. **Grafana con provisioning por archivos**, no configurado a mano. El
   datasource de Prometheus y los dashboards de la Fase 3 se montan como
   volúmenes desde `ops/grafana/`. Un Grafana que hay que configurar a mano
   después de cada `docker compose down -v` no se usa.

5. **Las credenciales del scrape van en el `prometheus.yml`**, que es un
   archivo del repo — así que **no puede llevar el password real**. Se usa la
   sustitución de variables de entorno que Prometheus soporta en el campo
   `password_file`, o directamente un archivo montado y gitignoreado. Decidir
   cuál al implementar; lo que no se negocia es que el password no se commitea.

## Diseño técnico

### Cuánto disco va a ocupar

La fórmula: **bytes/día ≈ series × (86.400 / scrape) × ~2 bytes por muestra**.

Con 2.500 series y scrape de 60s (1.440 scrapes/día):

| Horizonte | Muestras | Disco |
|---|---|---|
| Día | 3,6 M | **~7 MB** |
| Mes | 108 M | ~215 MB |
| Año | 1.314 M | **~2,6 GB** |

Un año entero de métricas en menos de 3 GB. El tope de 10GB de la decisión 2
deja margen de sobra y actúa solo si algo sale mal.

**Lo importante de entender**: esto **no depende del tráfico**. El TSDB escribe
una muestra por serie por scrape se haya movido el contador o no, así que unos
miles de alumnos que no entran todos los días ocupan lo mismo que uno solo. El
tráfico solo afecta el disco creando series nuevas (una vez, cuando aparece una
combinación `uri`/`status` inédita) y empeorando levemente la compresión de los
valores que cambian. Las tres variables que sí mueven la aguja son **cantidad
de series, frecuencia de scrape y retención**, y las tres las controla esta
spec.

RAM de Prometheus: ~200-400 MB de base más del orden de 10-25 KB por serie
activa en el head block. Con 2.500 series son ~50 MB extra — despreciable.

### `docker-compose.observability.yml`

Dos servicios:

- **`prometheus`** (`prom/prometheus`), puerto 9090, con el `prometheus.yml`
  montado, las dos banderas de retención, volumen nombrado para
  `/prometheus`, y el `extra_hosts` de arriba.
- **`grafana`** (`grafana/grafana-oss`), puerto 3000, con `ops/grafana/`
  montado para provisioning y volumen nombrado para `/var/lib/grafana`.
  `GF_SECURITY_ADMIN_PASSWORD` por variable de entorno, sin default débil
  commiteado.

Los dos volúmenes son **nombrados y persistentes** — al revés que
`docker-compose.qa.yml`, que a propósito no persiste. Acá el punto entero es
retener.

### `ops/prometheus/prometheus.yml`

```yaml
global:
  scrape_interval: 60s

scrape_configs:
  - job_name: 'agustina-bermejo-backend'
    metrics_path: '/actuator/prometheus'
    basic_auth:
      username: 'scraper'
      password_file: '/etc/prometheus/scrape_password'
    static_configs:
      - targets: ['host.docker.internal:8080']
```

### Grafana OSS vs. el free tier de Cloud

Vale dejarlo escrito porque es el motivo de que esta fase exista teniendo la
Fase 2: **Grafana OSS self-hosted no tiene límite de usuarios, ni de series, ni
de retención** — las tres restricciones del plan free (3 usuarios, 10.000
series, 14 días). Lo que sí tiene es el costo de mantenerlo: actualizaciones,
disco, backups, y que si la máquina se cae te quedás sin monitoreo justo cuando
lo necesitás. Por eso la recomendación es tener **los dos**, no elegir.

## Criterios de aceptación

- **Dado** el backend corriendo en el host, **cuando** levanto el compose de
  observabilidad, **entonces** en `localhost:9090/targets` el target
  `agustina-bermejo-backend` figura en estado `UP`.
- **Dado** Prometheus scrapeando, **cuando** abro `localhost:3000`,
  **entonces** el datasource ya está configurado y los dashboards de la Fase 3
  ya están cargados, sin haber tocado nada en la UI.
- **Dado** `docker compose -f docker-compose.observability.yml restart`,
  **cuando** vuelve a levantar, **entonces** los datos históricos siguen ahí
  (el volumen persistió).
- **Dado** el `prometheus.yml` del repo, **cuando** lo abro, **entonces** no
  contiene ningún password en texto plano.
- **Dado** el stack corriendo 24hs, **cuando** miro el tamaño del volumen,
  **entonces** está en el orden de los 7 MB, no de los 700 MB (si es lo
  segundo, hay una explosión de cardinalidad y hay que volver a la Fase 1).

## Patrón de diseño usado

Ninguno. Es composición de infraestructura con imágenes oficiales y archivos
de configuración — no hay código propio en esta fase, así que no hay decisión
de diseño OO que tomar. Forzar un patrón acá sería inventarlo.

La única decisión con forma de patrón es la **separación de archivos de
compose por propósito** (principal / QA / observabilidad), que es la misma
convención ya establecida en el repo con `docker-compose.qa.yml`, no algo nuevo.

## Alcance

- `docker-compose.observability.yml` — archivo nuevo en la raíz.
- `ops/prometheus/prometheus.yml` — archivo nuevo.
- `ops/grafana/provisioning/datasources/prometheus.yml` — archivo nuevo.
- `ops/grafana/provisioning/dashboards/` — el loader que apunta a los JSON de
  la Fase 3.
- `.gitignore` — entrada para el archivo de password del scrape.
- `README.md` — un párrafo de cómo levantarlo.

Fuera: exportar estos datos a Grafana Cloud (son destinos independientes),
alta disponibilidad, backups del volumen, Loki para logs, y containerizar el
backend (eso es Épica 6 Fase 1, que sigue pendiente).

## Tests

**Esta fase no agrega código Java, así que no agrega tests automatizados.**
Decirlo explícito es más honesto que inventar un test de humo que no prueba
nada real. La verificación es manual y está abajo.

Lo único que podría automatizarse a futuro es un smoke test en CI que levante
el compose y chequee que el target queda `UP`, pero eso requiere que el backend
esté containerizado (Épica 6 Fase 1) para correr dentro de GitHub Actions — hoy
no es posible.

### Cierre de fase

Del *Checklist de QA obligatorio* (`docs/context/testing.md`): **no aplican**
los ítems 1, 2 y 5 (Bruno y `./mvnw test`) — esta fase no toca código Java ni
endpoints, así que correr la suite no prueba nada de lo que agrega. **Sí
aplica** el reporte `QA - Fase 4 - Stack local Prometheus y Grafana.md` en esta
carpeta, que acá es más importante que en las otras fases justamente porque es
la única evidencia que va a quedar: tabla con el target en `UP`, los dashboards
cargados, la persistencia tras un `down`/`up`, y el tamaño real del volumen a
las 24hs contra los ~7 MB/día estimados.

## Verificación

```bash
docker compose -f docker-compose.observability.yml up -d
```

```bash
# El target tiene que figurar UP
curl -s http://localhost:9090/api/v1/targets | grep -o '"health":"[a-z]*"'
```

```bash
# Prometheus ya tiene datos de la app
curl -s 'http://localhost:9090/api/v1/query?query=up{job="agustina-bermejo-backend"}'
```

```bash
# Cuántas series está guardando de verdad
curl -s 'http://localhost:9090/api/v1/query?query=prometheus_tsdb_head_series'
```

```bash
# Tamaño real en disco después de un día
docker system df -v | grep prometheus
```

A mano:

1. `localhost:3000` → los dos dashboards de la Fase 3 ya cargados, con datos.
2. `docker compose -f docker-compose.observability.yml down` y `up -d` de
   nuevo → el histórico sigue.
3. Confirmar que `git status` no muestra el archivo de password.
