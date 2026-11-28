---
proyecto: agustina-bermejo-app
tipo: spec
epica: E29
fecha: 2026-11-28
estado: propuesta para aprobación de Gabriel (solo lectura sobre el repo; nada ejecutado)
relacionado: "[[Épica 29 - Salida a producción y operación real]], [[Brecha y rebanadas (28-nov)]], [[Épica 17 - Observabilidad]]"
---

# Despliegue autohosteado en un servidor Linux propio (28-nov)

## 0. Decisión y alcance

Decisión de Gabriel (28-nov): la app corre en **un servidor Linux propio, todo autohosteado**, con **dominio gratis** por ahora. Las pruebas de despliegue se hacen en una **Mac personal** (no la del banco). **Sin servicios pagos ni registries externos.**

Esto reemplaza la pregunta 1 (hosting y dominio) y la pregunta 2 (registro de imágenes) de la nota «Brecha y rebanadas (28-nov)» de E29, y la pregunta 2 y 4 de la de E17. El código ya está más cerca de este modelo de lo que parecía: el `docker-compose.prod.yml` **ya hace `build:` desde el checkout**, el backup **ya cifra con `age`** y escribe a un `BACKUP_DIR` local, y GlitchTip y el perfil `monitoring` **ya son overlays autohosteados**. Lo que falta es acomodar la documentación, el deploy por tag, el rollback sin reconstruir, el DNS dinámico y la copia fuera del disco.

Convención: «no verificado» marca lo que sé de memoria sobre servicios externos y no pude contrastar contra su documentación (no se buscó en la web).

## 1. Arquitectura objetivo

```
Internet --80/443--> [router/CGNAT?] --> servidor Linux (Docker Compose)
                                           |
                    caddy (imagen frontend) --/api--> backend:8080 --> postgres:5432
                                           |
   red "internal" (sin salida): postgres, backend, backup, glitchtip(+pg), prometheus, grafana, uptime-kuma
   solo 127.0.0.1: GlitchTip :8001, Grafana, Uptime Kuma  (se entra por túnel SSH o por la VPN privada)
```

Sin cambios sobre lo que ya está en `docs/deploy/README.md`: un solo origen, Caddy es lo único expuesto, cabeceras en `frontend/Caddyfile`, rate limit en el backend. Lo nuevo es qué hay alrededor.

### 1.1 Servicios y memoria

Los límites de memoria de la primera tabla salen de los compose del repo; los de la segunda son **estimaciones mías, no medidas** (el propio `docs/deploy/glitchtip.md` marca los suyos como «NO MEDIDOS»).

| Servicio | Origen | Límite o estimado de RAM |
|---|---|---|
| postgres 16 | `docker-compose.prod.yml` | 1 GB (límite) |
| backend (Spring, `MaxRAMPercentage=75`) | ídem | 1 GB (límite) |
| caddy + estáticos | ídem | 256 MB (límite) |
| backup (cron, age, rclone) | `deploy/backup/` | ~50 MB (estimado) |
| GlitchTip + su Postgres 18 | `deploy/glitchtip/` | 768 MB + 512 MB (límites iniciales, no medidos) |
| Prometheus + Alertmanager + node-exporter + Grafana | `deploy/monitoring/` | 600 a 900 MB (estimado) |
| Uptime Kuma | nuevo | 150 a 300 MB (estimado, no verificado) |
| Sistema operativo y Docker | | ~500 MB |
| **Pico de build** (Maven + Vite en el servidor, ver §3) | | +1,5 a 2 GB transitorio (estimado) |

Suma de límites y estimados en régimen: alrededor de **5 a 5,5 GB**. Recomendación: **servidor de 8 GB de RAM** (o 4 GB si se prescinde de GlitchTip y del perfil `monitoring` y se deja solo Uptime Kuma, que alcanza para «está arriba o no»), con **2 a 4 GB de swap** para absorber el pico del build, y disco SSD de 120 GB como mínimo para imágenes, volúmenes y logs.

### 1.2 Backups (local cifrado y copia fuera del disco)

Ya existe: `pg_dump -Fc` y tar de `app_data` cada 4 horas, cifrados con `age` (clave pública en el servidor, privada en custodia de dos personas), retención diaria 7, semanal 4, trimestral sin vencimiento, prueba de restauración semanal y estado en `GET /backups/status` (`docs/deploy/backup-and-restore.md`).

Lo que cambia con el modelo autohosteado:

1. **Destino primario**: `BACKUP_DIR` apuntando a un **segundo disco físico** montado en el host (ya es lo que dice la política). Un segundo volumen en el mismo disco no cuenta.
2. **Copia fuera del disco, sin nube paga**: sincronizar los `.age` (más `.sha256` y `.meta`) a un **tercer destino**: un USB o disco externo que se conecta, se sincroniza y se guarda en otro lugar físico, o el disco de otra máquina de Gabriel por `rsync` sobre SSH. Como los archivos ya están cifrados con `age`, el USB puede perderse sin exponer datos de alumnos (mientras la clave privada siga fuera). Se reutiliza `rclone` (ya está en la imagen de backup) con backend `local` o `sftp`, en lugar del bucket S3.
3. Las variables `BACKUP_S3_*` quedan como opcionales sin uso. No se borran (YAGNI inverso: están probadas) pero la guía deja de mencionarlas como camino principal.
4. La regla 3-2-1 queda así: la base viva (1), el segundo disco (2) y el USB en otro lugar (3). Una vez por trimestre el simulacro restaura **desde el USB**, no desde el disco local.

### 1.3 GlitchTip y Uptime Kuma

- **GlitchTip** ya está: overlay con tag fijo (`glitchtip/glitchtip:7.0.0`), UI solo en `127.0.0.1:8001`, el backend lo alimenta por la red interna. Con servidor propio no hay terceros: los eventos depurados de errores (sin mensaje, usuario ni headers) no salen de la máquina, que es lo mejor posible respecto de la Ley 25.326. Los nombres de variables siguen **NO VERIFICADOS** contra la documentación oficial (ver `docs/deploy/glitchtip.md`): se confirman en la primera activación real.
- **Uptime Kuma** (nuevo, sustituye a healthchecks.io): monitores HTTP a `https://<dominio>/api/actuator/health` y a `/`, **vencimiento del certificado**, y monitores *push* para que el backup y los jobs avisen que viven (la URL de push de Kuma admite el mismo `curl` que hoy se usa con `BACKUP_HEARTBEAT_URL`; no verificado el formato exacto). Corre en la red `internal` más un `127.0.0.1:3001` para la UI.
- **Límite inevitable**: un monitor en la misma máquina no avisa si la máquina muere o si se corta la luz. Opciones sin pagar: (a) una **segunda instancia de Kuma en otro lugar** (la Mac personal, una Raspberry en la casa de Gabriel) que monitorea la URL pública del instituto y avisa por Telegram; (b) aceptar el límite y que el aviso sea el celular de Gabriel mirando que no lleguen los «todo bien» diarios. Recomiendo (a) cuando haya hardware disponible; mientras tanto, (b) documentado.
- El `uptime-check` casero y la variable `UPTIME_HEARTBEAT_URL` quedan reemplazados por Kuma. El perfil `monitoring` (Prometheus, Alertmanager, Grafana) **queda como opcional** porque es lo más pesado y sus alertas únicas (jobs batch, disco, pool de conexiones, backup) no las cubre Kuma.

### 1.4 Alertas

Canal único: **Telegram** (un bot, mensajes al celular). El código ya lo soporta (`ALERT_TELEGRAM_BOT_TOKEN` y `ALERT_TELEGRAM_CHAT_ID` en backup y `uptime-check`; Kuma lo trae nativo, no verificado). Es el **único servicio externo** del diseño, además de lo que la app ya usa (Brevo para el correo transaccional, Google para el login). Regla de la Ley 25.326: **los mensajes de alerta no llevan datos personales** (nada de nombres, mails ni documentos; solo el servicio, el tipo de falla y la hora).

Alternativa sin tercero: correo desde el propio servidor. No la recomiendo: un servidor casero con IP residencial tiene el puerto 25 saliente bloqueado por muchos proveedores y sus mensajes caen en spam, así que la alerta que importa no llegaría. Un `ntfy` autohosteado resuelve el aviso pero para recibir pushes instantáneos en iOS depende del servidor público de ntfy (no verificado). Ver pregunta 1.

## 2. Dominio gratis y certificado

### 2.1 Qué decide qué

Dos hechos del repo condicionan la elección:

- La imagen del front es `caddy:2-alpine`, **sin plugins de DNS**. El desafío **HTTP-01** de Let's Encrypt funciona con esa imagen tal cual, siempre que el puerto 80 (y el 443) llegue al servidor desde internet. El desafío **DNS-01** necesita un Caddy compilado con `xcaddy` y el plugin del proveedor, o sea un cambio de Dockerfile.
- La app manda correo por Brevo y hoy se pidió **SPF y DKIM propios** (pregunta 5 de E29) y un origen autorizado en **Google Cloud** para el login. Para el correo hay que poder **publicar registros TXT** (SPF, DKIM, DMARC) en el dominio; para Google, que acepte el dominio como origen de JavaScript.

### 2.2 Comparación (todo lo siguiente es **no verificado**)

| | DuckDNS | deSEC (`dedyn.io`) | FreeDNS (afraid.org) |
|---|---|---|---|
| Qué da | Subdominio `algo.duckdns.org` | Subdominio `algo.dedyn.io` con **zona completa** (A, AAAA, MX, TXT, CNAME, etc.) | Subdominio sobre dominios públicos de la comunidad (o delegación de tu propio dominio) |
| Actualizar IP dinámica | `curl` a su URL con token (cada 5 min por cron o contenedor `linuxserver/duckdns`) | `curl` con token a su endpoint de dyndns (cron o contenedor propio de 5 líneas) | URL de actualización con token (cron) |
| HTTP-01 con Caddy estándar | Sí, con 80/443 abiertos | Sí | Sí |
| DNS-01 | Plugin `caddy-dns/duckdns` | Plugin `caddy-dns/desec` | Sin plugin oficial conocido; se haría a mano |
| TXT para SPF y DKIM | Solo un TXT de uso restringido (pensado para ACME) | **Sí, registros libres** | Depende del dominio elegido |
| Límites de Let's Encrypt | Comparte dominio con miles de usuarios: riesgo de topar el límite por dominio registrado, salvo que el sufijo esté en la lista pública | Mismo riesgo (ídem) | Ídem; los dominios de la comunidad se han bloqueado en el pasado |
| Operador | Individual, sin SLA | ONG alemana, API REST documentada | Individual, sin SLA |
| Riesgo para Google Sign-In | A confirmar si Google acepta el origen | A confirmar | A confirmar |

Riesgos comunes: **Google puede rechazar como origen autorizado un dominio de sufijo público compartido**, y los **límites de emisión de Let's Encrypt** son por dominio registrado, no por subdominio. Ambos se verifican en 10 minutos, antes de decidir nada: crear el subdominio de prueba, cargarlo como origen de JavaScript en Google Cloud y pedir un certificado de staging de Let's Encrypt (`acme_ca` de staging en el Caddyfile).

### 2.3 Recomendación

**deSEC + HTTP-01 con Caddy estándar.** Es la única de las tres con zona completa, así que permite los TXT de SPF, DKIM y DMARC que pide Brevo y que son un requisito de la salida; HTTP-01 evita compilar Caddy; la actualización de IP es un `curl` con token. DuckDNS queda como plan B por simplicidad, con el costo de no poder publicar el correo bien firmado. Cuando haya presupuesto o el instituto tenga dominio propio, se cambia `SITE_ADDRESS` y el registro A; no hay nada atado al proveedor.

Si el servidor está detrás de un router común: **reenviar 80 y 443** al servidor (el 80 es necesario para HTTP-01 y para redirigir a HTTPS), **IP local fija** al servidor, y DNS dinámico mientras la IP pública cambie.

### 2.4 IP dinámica

Un contenedor chico `ddns` (imagen `alpine` + `curl`, un bucle o `crond`) que cada 5 minutos consulta la IP pública y, si cambió, llama al endpoint del proveedor. Vive en la red por defecto, sin puertos, con el token en `deploy/.env` (`DDNS_TOKEN`, secreto). Alternativa: cron del host. Prefiero el contenedor para que el despliegue sea `docker compose up -d` y nada más.

### 2.5 Caso CGNAT

Si el proveedor de internet pone al servidor detrás de **CGNAT** (la IP del router no es pública, o `curl ifconfig.me` no coincide con la IP WAN del router), **no hay puertos que abrir** y HTTP-01 no llega. Salidas:

- **Pedir IP pública** al proveedor (a veces gratis o con costo menor). Es lo mejor.
- **Tailscale Funnel** (no verificado): publica un servicio de la máquina en una URL `*.ts.net` por HTTPS sin abrir puertos. Sirve para salir del paso, pero el **tráfico pasa por la infraestructura de un tercero** (Tailscale), el dominio es de ellos (no se pueden hacer SPF/DKIM propios ni apuntar un dominio propio sin plan aparte), hay límites de puertos y ancho de banda (no verificado), y el servicio depende de que esa empresa lo mantenga gratis. Para una app con datos de menores es un trade-off que Gabriel tiene que aceptar de forma consciente (pregunta 3).
- **Túnel hacia un VPS barato** con IP pública: descartado por la regla de no pagar.
- Para **acceso administrativo** (no público) sí es razonable una VPN privada (Tailscale sin Funnel, o WireGuard propio), porque no expone nada.

## 3. Build en el servidor y rollback

Sin GHCR, sin registro. Ya funciona porque `docker-compose.prod.yml` define `build:` e `image: ...:${APP_VERSION:-local}`.

**Desplegar un tag**

```bash
git fetch --tags && git checkout v1.4.0
export APP_VERSION=v1.4.0
dc build            # construye backend y caddy con el tag como etiqueta de imagen
dc up -d --no-build # recrea solo lo que cambió
deploy/smoke.sh --require-migrations https://<dominio>
```

Separar `build` de `up` es el cambio de fondo: el build es lo caro (Maven y Vite) y compite por memoria con la app que está sirviendo; se lo puede hacer **antes** de la ventana, con `nice`/límite de CPU, y la ventana de corte queda en el `up -d` (segundos). El estado actual (`up -d --build`) hace las dos cosas juntas.

**Rollback a la imagen anterior sin reconstruir**

Las imágenes de versiones anteriores siguen en el host con su tag:

```bash
export APP_VERSION=v1.3.2
dc up -d --no-build
```

Esto vuelve **el código**, no la base: las migraciones Flyway son aditivas pero no se deshacen, así que con migraciones nuevas sigue valiendo lo que dice el runbook (restaurar la copia previa con `pre-release.sh`). Hace falta que el rollback no *reconstruya* (hoy lo hace, y reconstruir un commit viejo sin red o con dependencias que cambiaron es justo lo que no se quiere en una emergencia).

**Cuidados**

- Podar imágenes con criterio: conservar las **3 últimas versiones**, no `docker system prune -a`.
- Arquitectura: si la Mac personal es de Apple Silicon construye `arm64`, y el servidor probablemente es `amd64`. Por eso **las imágenes se construyen siempre en el servidor** (o con `--platform` explícito), nunca se copian de la Mac. En la Mac se prueba el flujo, no se produce el artefacto.
- Reproducibilidad: fijar por digest las imágenes base (`eclipse-temurin`, `node`, `caddy`, `postgres`) en un PR aparte; hoy usan tags móviles (`caddy:2-alpine`).
- Dependencias de build (Maven Central, npm): se descargan en cada build. Si el servidor queda sin internet en el momento del deploy, el build falla antes de tocar nada, que es el fallo seguro.

## 4. Seguridad del host y Ley 25.326

| Tema | Decisión |
|---|---|
| Firewall | Política por defecto «denegar entrada». Solo 80/tcp y 443/tcp (y 443/udp si se deja HTTP/3, que el compose ya publica). SSH solo desde la red local o la VPN privada. **Ojo**: Docker inserta sus propias reglas de iptables y **se salta `ufw`** para los puertos que publica. La garantía real es publicar **solo** 80/443 en el compose y atar el resto a `127.0.0.1` (GlitchTip ya lo hace; verificar Grafana y Kuma), y filtrar con reglas en la cadena `DOCKER-USER` o con `nftables` |
| SSH | Solo clave (`PasswordAuthentication no`, `PermitRootLogin no`), usuario sin privilegios con `sudo`, puerto por defecto (cambiarlo no suma), `fail2ban` o límite de intentos |
| Actualizaciones | `unattended-upgrades` (o equivalente) para parches de seguridad del sistema; imágenes de contenedores se actualizan por el deploy por tag, con tags fijos. Reinicio programado cuando hay kernel nuevo |
| Cifrado de disco | LUKS sobre el disco de datos y sobre el de backups. Compromiso: tras un corte de luz el servidor no arranca solo sin la passphrase; solución para un instituto chico: passphrase por SSH desde la red local, o aceptar el desbloqueo automático con TPM (no verificado en el hardware) y evaluar el riesgo de robo físico. Decisión de Gabriel (pregunta 5) |
| Secretos | `deploy/.env` con `chmod 600`, fuera de git; ya está así |
| Logs | Rotación del driver de Docker (17-C), para no llenar el disco |
| Hora | `chrony`/`systemd-timesyncd`: Flyway, JWT y los certificados dependen de la hora |
| Energía | UPS barato si es hardware casero: un corte a mitad de una escritura es el riesgo real de Postgres en una máquina casera |

**Ley 25.326 (protección de datos personales)**: con servidor propio, los datos de alumnos (incluye menores) y los backups viven **en un solo lugar físico bajo control de Gabriel o del instituto**, lo que simplifica la figura de la transferencia internacional (art. 12, no verificado). Quedan estos **tratamientos por terceros** que sí hay que declarar en la política de privacidad y revisar con el abogado (C4): Brevo (correo), Google (login), Telegram (alertas, sin datos personales) y, si se usa, Tailscale (tráfico en tránsito). Cosas a dejar escritas, **a validar con el abogado, no verificadas**: inscripción de la base ante la autoridad de aplicación (AAIP), medidas de seguridad documentadas (este mismo documento y `docs/security/`), plazo de conservación de backups (hoy: trimestrales sin vencimiento, que hay que justificar), derecho de supresión frente a backups cifrados (el procedimiento `docs/legal/derechos-de-las-personas.md` debe decir que el dato desaparece de los backups por rotación) y custodia física del USB con copias cifradas. El servidor y el USB no se prestan, no se reparan en un taller con el disco sin cifrar y no se tiran sin borrado seguro.

## 5. Diferencias contra lo que dicen hoy los documentos

**`docs/deploy/README.md`**
- Dice «un VPS de cualquier proveedor»: pasa a «servidor Linux propio» (puertos del router, DNS dinámico, CGNAT).
- «Un dominio con un registro A»: pasa a dominio gratis con actualización de IP y la verificación previa de §2.2.
- Última frase del Rollback: «Si se trabaja con un registro de imágenes…» se elimina; el rollback es `APP_VERSION=<anterior> dc up -d --no-build`.
- «Actualizar a una versión nueva» usa `up -d --build`: se separa en `build` y `up --no-build`.
- Copia de la base «guardarla fuera del servidor»: apunta al USB y al segundo disco (§1.2).
- Agrega la sección del host (§4).

**`docs/deploy/backup-and-restore.md`**: «Destino: segundo disco local» ya coincide. Falta la copia externa al USB, que hoy solo existe como S3 opcional (`BACKUP_S3_*`). El simulacro se hace desde el USB.

**`docs/deploy/monitoring.md`**: la recomendación «UptimeRobot, Better Stack» externos pasa a «Uptime Kuma propio, más una segunda instancia en otra red». Y `uptime-check`/`UPTIME_HEARTBEAT_URL` se jubilan.

**Nota E29, brecha y rebanadas**
- **A2** (proveedor y dominio) deja de ser «contratar» y pasa a ser hardware, red y dominio gratis (§6.2).
- **A4** (despliegue automatizado con registro y `deploy.yml` por SSH) **se reemplaza por 29-M** (script de deploy por tag en el servidor, sin GHCR ni runner remoto). Ya no hay job de GitHub que despliegue: el servidor es de Gabriel y no se expone SSH a internet para que GitHub entre. Se evita que el CI necesite secretos del servidor.
- **29-A** (la rebanada en la nota anterior): queda **cancelada** y sustituida por 29-M. En su lugar el CI sí puede seguir validando el compose (`deploy-checks`).
- **Pregunta 2** (registro): contestada, se construye en el servidor.
- **Pregunta 8** (GlitchTip, healthchecks.io, Telegram): healthchecks.io pasa a Uptime Kuma; GlitchTip en el mismo servidor y Telegram se mantienen.
- **B3** y **B5**: B3 ahora incluye Kuma; el RTO de B5 se mide restaurando desde el USB.
- **E29, §7 pregunta 1**: «un VPS de 4 GB» queda sin efecto; es un servidor de 8 GB propio (§1.1).

**Nota E17**
- **17-E** (Grafana Cloud): confirmada como descartada.
- **17-D parte 3** (activar GlitchTip): igual, pero en el servidor propio.
- **§5** «Monitor externo gratuito (healthchecks.io o UptimeRobot)» y `UPTIME_HEARTBEAT_URL`: pasa a Uptime Kuma (segunda instancia en otra red).
- **17-C** (logs) sube de importancia: con disco propio, rotar logs de Docker es obligatorio.
- 17-A y 17-B (alertas y dashboards de jobs y tráfico) no cambian; dependen de que se levante el perfil `monitoring`, ahora opcional por memoria.

## 6. Rebanadas propuestas

Tipo: A = sin pantalla, B = cambia una pantalla, C = pantalla nueva. Todas son tipo A (infraestructura y documentación). «Revisión Opus» = toca seguridad.

### 6.1 Para un agente

**29-J Documentación y compose de producción para el servidor propio.** Alcance: reescribir `docs/deploy/README.md` según §5; ajustar `docker-compose.prod.yml` (rotación de logs `json-file` con tope —de paso cierra 17-C—, publicar solo 80/443, `127.0.0.1` en los puertos de administración) y `deploy/.env.example` (variables nuevas: `DDNS_*`, `UPTIME_KUMA_*`). Sin cambios de contrato. Tipo A / M. **Depende de:** nada.
- Given el compose de producción, When se corre `docker compose config`, Then solo `caddy` publica puertos en `0.0.0.0` (80, 443, 443/udp) y todo servicio tiene tope de tamaño de log.
- Given `docs/deploy/README.md`, When se lee, Then no menciona registro de imágenes, VPS ni `up -d --build` como camino de actualización.
- Given `deploy-checks` en el CI, When corre, Then valida el compose combinado (producción + overlays) sin errores.

**29-K Contenedor de DNS dinámico.** Alcance: servicio `ddns` (overlay `deploy/ddns/docker-compose.ddns.yml`), con el proveedor por variable (`DDNS_PROVIDER=desec|duckdns`), `DDNS_DOMAIN`, `DDNS_TOKEN`; consulta la IP pública (con dos fuentes para no actualizar por una respuesta mala), actualiza solo si cambió, loguea sin imprimir el token, y avisa por Telegram si falla 3 veces. Tipo A / S. **Depende de:** elegir proveedor (pregunta 2). **Revisión Opus** (secreto en `.env`).
- Given una IP pública que no cambió, When corre el ciclo, Then no llama al proveedor.
- Given una IP nueva, When corre el ciclo, Then llama al proveedor una vez y registra la IP nueva sin el token.
- Given el proveedor caído, When falla tres veces seguidas, Then manda un aviso de alerta y sigue reintentando.
- Given una respuesta rara de la fuente de IP (vacía o no válida), When corre el ciclo, Then no actualiza el registro.

**29-L Backup: copia fuera del disco, rotación y cifrado verificado.** Alcance: `deploy/backup/scripts/offsite-sync.sh` que copia los `.age`, `.sha256` y `.meta` a `BACKUP_OFFSITE_DIR` (USB montado) o a un destino `sftp`/`rsync`, con rotación de la copia usando las mismas reglas de `select-expired.awk`, verificación de `sha256` en destino y registro del resultado en `status.json` (nuevo campo `offsite`). Se niega a copiar archivos sin cifrar (sin `.age`). Tipo A / M. **Depende de:** definir el destino físico (§6.2). **Revisión Opus.**
- Given un USB montado y backups `.age`, When corre `offsite-sync.sh`, Then los archivos y sus checksums quedan en destino y `status.json` registra la hora.
- Given un backup sin cifrar (sin `AGE_RECIPIENT`), When corre la sincronización, Then se niega, sale con error y avisa; no se copia nada legible.
- Given un USB no montado, When corre, Then falla con mensaje claro, sin escribir en el punto de montaje vacío (que quedaría en el disco local).
- Given backups vencidos por la política, When corre, Then la copia externa se rota igual que la local.
- Given la pantalla de estado, When la última copia externa tiene más de 8 días, Then muestra una advertencia.

**29-M Despliegue por tag en el servidor y rollback.** Alcance: `deploy/deploy.sh <tag>` (reemplaza a 29-A): verifica árbol limpio y tag existente, corre `pre-release.sh` si hay migraciones nuevas (compara `V###` entre el tag actual y el nuevo), `docker compose build`, `up -d --no-build`, `deploy/smoke.sh --require-migrations`, y si el smoke falla deja escrito el comando de rollback. `deploy/rollback.sh <tag>` hace `up -d --no-build` con la imagen anterior y avisa si el tag intermedio tiene migraciones. Poda a las 3 últimas imágenes. Tipo A / M. **Depende de:** 29-J. **Revisión Opus.**
- Given un tag con migraciones nuevas, When corre `deploy.sh`, Then toma el backup previo antes de reiniciar el backend y aborta si el backup falla.
- Given un smoke que falla, When termina el script, Then sale con código distinto de 0 y muestra el comando de rollback exacto.
- Given una imagen anterior presente, When se corre `rollback.sh`, Then no reconstruye nada (sin `build`) y levanta esa imagen en menos de un minuto.
- Given un árbol con cambios sin commitear, When se corre `deploy.sh`, Then se niega a desplegar.
- Given un rollback que cruza una migración, When se ejecuta, Then advierte que la base no se revierte y pide confirmación explícita.

**29-N Uptime Kuma y alertas por Telegram.** Alcance: overlay `deploy/uptime-kuma/` (tag de imagen fijo, volumen de datos, UI solo en `127.0.0.1`), runbook de alta de monitores (`/`, `/api/actuator/health`, vencimiento del certificado, push del backup y del `ScheduledJobStale`), reemplazo del `uptime-check` y de `UPTIME_HEARTBEAT_URL`, y regla de mensajes sin datos personales. Tipo A / S. **Depende de:** 29-J.
- Given Kuma levantado, When el backend deja de responder 90 segundos, Then llega un mensaje de Telegram con el servicio caído y sin datos personales.
- Given el certificado a menos de 14 días de vencer, When Kuma lo evalúa, Then avisa.
- Given un backup que no manda su señal en 5 horas, When vence el plazo, Then Kuma avisa.
- Given el compose con Kuma, When se hace `config`, Then la UI de Kuma no escucha en `0.0.0.0`.

**29-O Verificación del host (`deploy/host-check.sh`).** Alcance: script de solo lectura que comprueba lo de §4 desde el propio servidor: puertos que escuchan, `sshd -T` (clave sí, contraseña no, root no), `unattended-upgrades` activo, LUKS en los volúmenes de datos y backup, `chrony` sincronizado, UPS opcional, y que el contenedor no publica nada fuera de 80/443. Tipo A / S. **Depende de:** nada. **Revisión Opus.**
- Given un SSH con contraseña habilitada, When corre el script, Then marca falla y dice qué línea cambiar.
- Given un contenedor que publica `0.0.0.0:3000`, When corre, Then marca falla.
- Given un host que cumple todo, When corre, Then sale con 0 y escribe un resumen que se adjunta al dossier del release.

**29-P Smoke de despliegue en una Mac con Docker.** Alcance: guía y script `deploy/mac-smoke.sh` que, en la Mac personal, levanta el compose de producción sin dominio (`SITE_ADDRESS=:80`, `HTTP_PORT=8088`), el overlay de backup y GlitchTip, corre `smoke.sh`, hace un backup, lo restaura (`verify-restore.sh`) y apaga todo, en un proyecto compose aparte (`COMPOSE_PROJECT_NAME`) para no pisar nada. Documenta lo que **no** prueba: HTTPS real, DNS dinámico, puertos del router, arquitectura `amd64` del servidor, LUKS. Se apoya en `docs/deploy/local-con-dominio-y-seed.md`. Tipo A / M. **Depende de:** 29-J, 29-L.
- Given una Mac con Docker y sin dominio, When se corre el script, Then `smoke.sh` pasa y el resultado distingue lo verificado de lo `NO VERIFICADO`.
- Given un backup tomado en la prueba, When se restaura en una base nueva, Then los conteos de filas coinciden con los de `.meta`.
- Given el script terminado, When termina por error o por éxito, Then no quedan contenedores ni volúmenes del proyecto de prueba.
- Given que no corre en el servidor, When termina, Then no tocó ni leyó `deploy/.env` real de producción.

**29-Q Caddy con DNS-01 (condicional).** Solo si HTTP-01 no sirve (por ejemplo, si el puerto 80 no llega, o para un certificado comodín). Dockerfile del front con `xcaddy` y el plugin del proveedor, un stage más; **no hacerla** si la comprobación de §2.2 sale bien. Tipo A / M. **Revisión Opus** (cadena de suministro).

Orden sugerido: 29-J y 29-O primero (docs y host), 29-K y 29-L en paralelo (archivos distintos), 29-M tras 29-J, 29-N tras 29-J, 29-P al final, que es la que prueba el conjunto.

### 6.2 Lo que depende de Gabriel (fuera del código)

| Qué | Para qué |
|---|---|
| **Hardware** del servidor: 8 GB de RAM, SSD de 120 GB o más, un **segundo disco** para backups, y un **USB o disco externo** para la copia fuera del disco | Todo §1 |
| **Ubicación y energía**: UPS, y que el equipo no se apague por ahorro de energía | §4 |
| **Conectividad**: comprobar si hay **CGNAT** (comparar la IP WAN del router con la que ve `curl ifconfig.me`) y, si hay, pedirle IP pública al proveedor | §2.5 |
| **Router**: IP local fija para el servidor y **reenvío de los puertos 80 y 443** | HTTP-01 |
| **Elegir y crear** el subdominio y el token del DNS dinámico | 29-K |
| **Probar el origen** en Google Cloud con el subdominio gratis | §2.2 |
| **Bot de Telegram** (token y chat) y, si quiere, un segundo equipo (Mac, Raspberry) para la segunda instancia de Kuma | 29-N |
| **Custodia de la clave `age`** (ya definida: Gabriel y una segunda persona) y **dónde se guarda el USB** | 29-L, Ley 25.326 |
| **Abogado**: política de privacidad con terceros, base ante la AAIP, plazos de conservación de backups | C4 |

## 7. Preguntas para Gabriel

1. **¿Telegram es el único servicio externo aceptado para las alertas, o preferís todo propio (correo autohosteado, `ntfy` propio)?** Recomiendo **Telegram**: es gratis, llega al celular y el código ya lo soporta; el costo es depender de un tercero con mensajes que no llevan datos personales. El correo desde un servidor casero casi seguro cae en spam, y la alerta es justo lo que no puede perderse.
2. **¿Qué dominio gratis usamos?** Recomiendo **deSEC (`dedyn.io`) con HTTP-01**, porque permite los TXT de SPF y DKIM que necesita Brevo; DuckDNS como plan B. Antes de decidir, hacer la prueba de 10 minutos de §2.2 (origen en Google Cloud y certificado de staging).
3. **¿Tenés IP pública o hay CGNAT?** Recomiendo **averiguarlo antes de comprar nada** y, si hay CGNAT, **pedir IP pública al proveedor**. Tailscale Funnel solo como salida provisoria y aceptando que el tráfico del instituto pasa por un tercero y que el dominio no es tuyo.
4. **¿Qué hardware y cuánta RAM?** Recomiendo **8 GB** para correr todo (app, GlitchTip, monitoreo, Kuma) con holgura para el build; con 4 GB, sin GlitchTip ni el perfil `monitoring`.
5. **¿Cifrado de disco completo (LUKS) con passphrase al reiniciar, o desbloqueo automático?** Recomiendo **LUKS en el disco de datos y de backups, con passphrase ingresada por SSH desde la red local** tras un corte; cuesta una llamada de vez en cuando y protege ante un robo o una reparación.
6. **¿Dónde queda la copia fuera del disco?** Recomiendo un **disco externo cifrado con `age` (ya lo está) que rota entre dos lugares físicos** y un `rsync` por SSH a la Mac personal como segunda copia; sin nube paga.
7. **¿Segunda instancia de Uptime Kuma en otra red (Mac o Raspberry)?** Recomiendo **sí**, es lo único que avisa si cae la máquina entera; sin ella, aceptar el límite por escrito.
8. **¿Se mantiene GlitchTip y el perfil `monitoring` completo desde el día uno?** Recomiendo **GlitchTip sí, `monitoring` (Prometheus y Grafana) después**: Kuma cubre arriba/abajo, y las alertas únicas del perfil (jobs batch, disco, pool) se prenden cuando 17-A y 17-B estén listas y el servidor tenga margen.
9. **¿Cancelo 29-A (deploy por GitHub Actions con registro) y lo reemplazo por 29-M (script en el servidor)?** Recomiendo **sí**: no hay que dejar SSH abierto ni secretos del servidor en GitHub, y el rollback es local y rápido.
