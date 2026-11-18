---
proyecto: agustina-bermejo-app
tipo: reporte de QA
fase: Épica 17 · Fase 4
estado: cerrado
---

# QA — Fase 4 · Stack local Prometheus y Grafana

Spec: [[Spec - Stack local Prometheus y Grafana]].

Esta fase **no agrega código Java ni endpoints**, así que no hay tests
automatizados ni corrida de Bruno: este reporte es la única evidencia que
queda. Todo lo de abajo se ejecutó contra el stack levantado de verdad.

## Criterios de aceptación

| Criterio | Cómo se probó | Resultado |
|---|---|---|
| El target figura `UP` | `GET /api/v1/targets` de Prometheus | `health=UP`, `url=http://host.docker.internal:8080/actuator/prometheus` ✅ |
| Prometheus tiene datos de la app | query `up{job="agustina-bermejo-backend"}` | `up = 1` ✅ |
| Llegan métricas reales | query `jvm_memory_used_bytes` | 6 series ✅ |
| El datasource se provisiona solo | `GET /api/datasources` de Grafana | `Prometheus`, `url=http://prometheus:9090`, `default=true` ✅ |
| Los dashboards cargan sin tocar la UI | provider de archivos apuntando a `/var/lib/grafana/dashboards` | Directorio vacío a propósito (la Fase 3 no existe todavía); Grafana levanta igual ✅ |
| El histórico sobrevive a `down`/`up` | `count_over_time(up[1h])` antes y después | 3 scrapes → `down` → `up` → **4 scrapes**: siguió acumulando, no arrancó de cero ✅ |
| El `prometheus.yml` no tiene passwords | lectura del archivo + `git check-ignore` | Usa `password_file`; el archivo real está ignorado ✅ |

Series guardadas en el TSDB con el backend en reposo: **149**
(`count({job="agustina-bermejo-backend"})`). Consistente con las 193 medidas en
la Fase 1 sin tráfico — las de `http_server_requests` no existen hasta que
alguien pega a un endpoint.

## Corrección sobre la spec: el cálculo de disco

La spec proyectaba el disco con **~2.500 series estimadas**. La Fase 1 **midió
~3.700**, así que la proyección se rehízo con el número real:

| | Spec (2.500 series) | Real (3.700 series) |
|---|---|---|
| Por día | ~7 MB | **~10,7 MB** |
| Por mes | ~215 MB | ~320 MB |
| Por año | ~2,6 GB | **~3,9 GB** |
| Tope de 10 GB | — | se alcanzaría a los **2,6 años** |

La conclusión de la spec se sostiene y hasta se refuerza: con retención de 365
días manda el tiempo, y el tope de tamaño queda sólo como red de contención
ante una explosión de cardinalidad, que es exactamente para lo que estaba
pensado.

## Hallazgo de implementación: bind mount de archivo e inodes

Al verificar, el container seguía leyendo el `prometheus.yml` **viejo** aunque
el archivo del host ya estaba editado. Causa: `sed -i.bak` **reemplaza el
archivo creando un inode nuevo**, y un bind mount de un *archivo* (no de un
directorio) sigue apuntando al inode original. Un `docker compose restart` no
alcanza — hay que recrear el container (`up -d --force-recreate`) o editar el
archivo en su lugar.

Vale anotarlo porque el mismo mecanismo va a morder a cualquiera que edite
`prometheus.yml` y no vea el cambio aplicado.

## Gaps — qué NO se probó

- **El tamaño del volumen a las 24hs.** La spec pedía contrastar los ~7 MB/día
  (ahora ~10,7) contra el tamaño real. El stack corrió minutos, no un día: el
  volumen quedó en **57,9 kB**, que no dice nada sobre la proyección. Queda
  como verificación pendiente para quien lo deje corriendo.
- **Los dashboards de la Fase 3 nunca se cargaron**, porque esa fase no existe.
  Lo que sí se verificó es que el provider tolera el directorio vacío y Grafana
  levanta igual, que era parte del alcance.
- **Solo se probó en macOS con Docker Desktop.** El `extra_hosts:
  host.docker.internal:host-gateway` está puesto para que funcione también en
  Linux, pero no se probó ahí.
- **No hay smoke test en CI.** Requeriría el backend containerizado (Épica 6
  Fase 1, pendiente) para correr dentro de GitHub Actions.
- **Las métricas se scrapearon contra una base prácticamente vacía.** Otra
  sesión ofreció un seeder de datos de demostración (7 carreras, 41 alumnos,
  669 facturas, ciclos con asistencia e historial); correr el stack contra eso
  daría un número de series mucho más representativo del uso real que las 149
  de este reporte.

## Nota de entorno

La verificación se demoró porque el puerto 8080 estaba ocupado por el backend
de **otra sesión de Claude** (worktree `priceless-nash-4d951c`). Se le pidió que
lo liberara en vez de matarle el proceso, y la pasada final se hizo con el
`prometheus.yml` **tal cual queda commiteado**, apuntando a
`host.docker.internal:8080`. Con varias sesiones en paralelo conviene fijar un
puerto propio antes de concluir cualquier cosa sobre "la app local".
