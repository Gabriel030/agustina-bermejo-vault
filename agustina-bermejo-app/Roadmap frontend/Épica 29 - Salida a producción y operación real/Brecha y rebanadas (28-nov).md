---
proyecto: agustina-bermejo-app
tipo: spec
epica: E29
fecha: 2026-11-28
estado: propuesta para aprobación de Gabriel (solo lectura sobre develop c4bf330eb)
relacionado: "[[Épica 29 - Salida a producción y operación real]], [[Épica 17 - Observabilidad]], [[Épica 30 - CSP estricta de estilos]], [[Épica 6 - Infraestructura, Docker y CI]]"
---

# E29 Salida a producción y operación real: brecha y rebanadas (28-nov)

## 1. Resumen

El tablero cuenta 56/71 paquetes (78,9 %). Contra el código, ese número es creíble **para el código** y optimista para la **definición de «operativa»** de la nota: la app todavía no corre en ningún servidor real. De los 15 paquetes que faltan, **nueve dependen de una acción tuya fuera del repo** (A2, B3, B5, C4, D12, E10, H5, I1, J5: servidor, dominio, abogado, credenciales, datos del instituto, autorizaciones) y seis los puede hacer un agente (A4, D13, F6, G3, I2, I3), aunque casi todos necesitan el staging real para cerrarse.

Estimación contra los siete criterios de §1 de la nota:

| Criterio de «operativa» | Estado real |
|---|---|
| 1. Servidor con HTTPS, proxy, cabeceras y procedimiento escrito | Imágenes, compose de producción, Caddy, runbook y cabeceras listos (#873); **no hay servidor ni dominio**. |
| 2. Backups automáticos, restauración probada, caída avisa | Backups, prueba semanal de restauración (#1050), `uptime-check` y perfil `monitoring` listos (#872); falta probarlos en vivo y el simulacro cronometrado. |
| 3. Aceptación de términos y páginas legales revisadas | Registro de aceptación y pantallas hechos; **los textos del abogado no existen**. |
| 4. Histórico del primer instituto importado y revisado | Importador completo (D0 a D11) con volumen probado (#913); falta el conversor del origen y el ensayo general. |
| 5. Un día normal sin planillas paralelas | Bajas, cambio de comisión, selector de rol, avisos con destino: hechos; quedan decisiones de reglas (E10). |
| 6. Rendimiento a volumen real dentro del presupuesto | Línea base y presupuestos en `perf/budget.json` (#907 y siguientes); falta la medición con el volumen importado. |
| 7. Facturación apagada bien reflejada | Hecho (#911). |

**Avance real hacia «operativa»: alrededor del 60-65 %**, aunque el conteo de paquetes diga 79 %.

## 2. Paquetes por bloque

La tabla de §3 de la nota de la épica trae estados viejos (muestra «⏳» en cosas ya mergeadas). Esto es lo verificado contra develop; ver la advertencia de §3 sobre cómo se obtuvo la lista de los 15.

| Bloque | Hechos | Evidencia | Abiertos |
|---|---|---|---|
| A Despliegue (6) | A1, A3, A5, A6 | A1 #873; A3 `deploy/staging/docker-compose.staging.yml` y runbook (#909; el compose existe, **no hay un staging corriendo**); A5 `deploy/smoke.sh` (#906); A6 recarga ante versión nueva (#883 y #1243) | **A2** proveedor, dominio y HTTPS real; **A4** despliegue automatizado (el `ci.yml` solo hace `deploy-checks`, no hay job de deploy ni registro de imágenes) |
| B Datos y continuidad (5) | B1, B2 | #872, #1050, #1028; B4 a medias: logs JSON listos, falta la rotación de logs de Docker (ver 17-C) | **B3** monitoreo en vivo (necesita servidor); **B5** simulacro de restauración cronometrado (necesita staging) |
| C Legales (5) | C1, C2, C3, C5 | registro de aceptación, pantallas, `docs/legal/derechos-de-las-personas.md` (#910) | **C4** textos revisados por abogado (externo) |
| D Importación (14) | D0 a D11 | D6 con revisión de Dirección del egreso (#1359, #1568); D8 volumen y red de seguridad (#913); D11 invitaciones por oleadas (#1385) | **D12** conversor del origen (depende de saber el origen); **D13** ensayo general |
| E Huecos funcionales (11) | E1 a E4, E6, E11; E3 (#911) | ver §3 sobre E5, E7, E8, E9 | **E10** decisiones de reglas abiertas |
| F Rendimiento (7) | F1 a F5, F7 | F4 (#907); F5 `PerfSeedIT` arreglado (#1474, #1701); F7 precache selectivo (#883) | **F6** medición a volumen real |
| G Seguridad (8) | G1, G2, G4, G5, G6, G7, G8 | G5 `MappedEndpointCatalog` + matriz de autorización; G6 mitigado (#1146, con riesgos residuales aceptados); G7 pentest interno (#1356, #1360, #1366, #1420); G8 `docs/security/secrets-rotation.md` (#1152, **falta el ensayo en staging**) | **G3** CSP estricta = Épica 30 |
| H PWA (5) | H1 a H4 | `frontend/src/pwa/offlineMatrix.test.js`, job `pwa-offline-e2e` del nightly | **H5** dispositivos iOS y Android reales |
| I Cobros y correo (3) | — | webhook de MP acredita solo pagos con checkout emitido (#1061); bulkhead de MP, mail y WhatsApp (#1334) | **I1**, **I2**, **I3** |
| J Calidad (7) | J3 (#1212), J4 (#1567), J6, J7 (#1214) | | **J5** retiro de campos viejos de «regular» (autorización). J1 y J2: ver §3 |

## 3. Los 15 abiertos y advertencia de método

No pude abrir el `tablero.json` que genera el contador de GitHub, así que reconstruí los 15 cruzando la nota, los commits de `origin/develop` y los archivos del repo. Mi lista:

**A2, A4, B3, B5, C4, D12, D13, E10, F6, G3, H5, I1, I2, I3, J5.**

Sin evidencia clara por commit y a verificar con el contador antes de dar la lista por cerrada: **E5** (mis cursos del alumno), **E7** (colisiones de edición: hay `@Version` en asistencia, certificados y configuraciones, pero no vi un manejo de «alguien editó lo mismo» en la grilla de notas), **E8** (la ruta `/docente/mesas-de-examen` existe en el menú; no verifiqué que cubra al docente como tribunal), **E9** (hay `SectionModificationRequestsController` y notificaciones, pero no verifiqué el flujo del preceptor), **J1** y **J2** (claves foráneas de plata y precio fase 2: V222 hizo el backfill de precio único, no vi la migración que borra columnas). Si alguna está abierta, el total de abiertos sube y esta nota las suma como rebanadas chicas.

## 4. Lo que requiere acción de Gabriel (fuera del código)

| Qué | Paquete | Por qué lo necesita |
|---|---|---|
| Elegir **hosting** y contratar el servidor | A2, B3, B5, A4 | Sin servidor no hay HTTPS real, ni staging real, ni monitoreo en vivo. |
| Comprar y apuntar el **dominio** | A2, G3 (HSTS con preload), I1 | HTTPS automático de Caddy, Google Sign-In con URL real, webhook de Mercado Pago, SPF y DKIM. |
| **Abogado** y textos finales de términos y privacidad | C4 (y habilita 936) | Ley 25.326, datos del responsable, menores. |
| **Cuenta de correo del instituto** con dominio, cuenta de Brevo, claves | I1 | Verificación de dominio, `BREVO_SMTP_KEY`. |
| **Credenciales de Mercado Pago** (prueba y reales) | I2 | Las carga quien tiene la cuenta; el agente nunca las toca. |
| **Datos históricos**: de dónde vienen y una muestra anonimizada | D12, D13 | Sin el origen no se escribe el conversor; el ensayo necesita una copia real. |
| **Revisión del instituto** del ensayo | D13 | Las cifras importadas las valida quien las conoce. |
| **Dispositivos iOS y Android** y dos personas | H5 | Es verificación manual guiada. |
| **Autorizaciones**: retiro de campos viejos de «regular» (J5); reglas de E10 | J5, E10 | Ruptura de contrato y decisiones de producto. |
| **Ensayo de rotación de secretos** en staging | G8 | El procedimiento está escrito, falta correrlo. |
| **Monitor externo** y destino de alertas (Telegram o webhook) | B3 | Ver E17. |

## 5. Rebanadas propuestas para lo que puede hacer un agente

Tipo: A = sin pantalla, B = cambia una pantalla, C = pantalla nueva. Ninguna de las rebanadas de E29 que quedan es una pantalla nueva. «Revisión Opus» = toca seguridad o plata.

### 29-A Despliegue automatizado (A4)

- **Alcance:** workflow `deploy.yml` con `workflow_dispatch` y entorno con aprobación manual que construye las imágenes (backend y front), las publica en un registro y despliega por SSH o por `docker compose pull` en el servidor, corre `deploy/smoke.sh` (A5) y deja el rollback guiado a la imagen anterior (tag por SHA, no `latest`). Las claves del servidor van como secrets del entorno; nunca en el repo.
- **Tipo / tamaño:** A / L (dos PRs: publicar imágenes, y luego deploy y rollback). **Depende de:** pregunta 2 (registro) y, para probarlo de verdad, del servidor de staging.
- **Aceptación:**
  - Given un merge a `master`, When un humano aprueba el entorno, Then el workflow publica imágenes con tag por SHA y despliega recién entonces.
  - Given un despliegue cuyo smoke falla, When termina, Then el workflow queda en rojo y deja el comando de rollback a la imagen anterior en el resumen.
  - Given un PR de un fork o sin aprobación, When corre el CI, Then no tiene acceso a los secrets de despliegue.
  - Given el rollback, When se ejecuta, Then restaura la imagen anterior sin tocar la base (las migraciones Flyway son aditivas, según la regla del proyecto).
- **Seguridad: SÍ (revisión Opus):** secrets, acceso SSH, supply chain de las imágenes (digest fijado).

### 29-B Kit del ensayo general (D13)

- **Alcance:** todo lo que se puede preparar sin los datos reales: guion paso a paso del ensayo en staging (importar copia, revisar, medir, deshacer), script que arma el **reporte de revisión** para el instituto (conteos por entidad, filas rechazadas con motivo, alumnos sin mail que quedaron afuera, egresos sin número de registro) y un checklist de «sellar» el lote. Reutiliza el reporte final de D7/D8.
- **Tipo / tamaño:** A / M. **Depende de:** la plantilla del origen (D12) para correr con datos reales; el kit en sí no.
- **Aceptación:**
  - Given un lote de prueba de 10.000 personas, When se corre el guion en staging, Then el reporte lista conteos por entidad y cada rechazo con motivo y fila.
  - Given un lote deshecho antes de sellar, When se verifica, Then las tablas vuelven al conteo previo y no hay notificaciones, facturas ni movimientos (test de red de seguridad de #913).
  - Given alumnos sin mail único, When se importa, Then quedan afuera del lote y el reporte los lista (decisión del 13-nov).
  - Given el lote sellado, When se intenta deshacer, Then el sistema lo impide.
- **Seguridad:** no, pero datos académicos de menores: revisar que el reporte no salga por canales públicos.

### 29-C Medición a volumen real (F6)

- **Alcance:** con el volumen importado en staging (o `perf/seed-large.sql` si el ensayo se demora), volver a correr `perf/measure.py` y `perf/check_budget.py`, recalibrar `perf/budget.json` (los `p99` hoy son «provisorios, no medidos»), medir las pantallas de E31 y documentar el límite de pedidos por usuario (429) con el comando que lo prueba.
- **Tipo / tamaño:** A / S. **Depende de:** 29-B o del seed grande, y de que el nightly de rendimiento esté verde.
- **Aceptación:**
  - Given el volumen de staging, When corre `check_budget.py`, Then ningún endpoint supera su presupuesto o queda documentado por qué.
  - Given los `p99` provisorios, When se mide, Then se reemplazan por valores medidos con la fecha y el volumen.
  - Given un usuario que supera el límite de pedidos, When llega al 429, Then el front muestra el aviso y se documenta el umbral.
- **Seguridad:** no.

### 29-D Circuito de transferencia y efectivo punta a punta (I3)

- **Alcance:** test E2E (Playwright sobre el seed demo) y guía de verificación manual del circuito: el alumno sube comprobante, el staff confirma, se acredita la cuota; con billing en modo espejo. Cubre validación por contenido del archivo (#970, #1079) y el cruce con `PendingTransferApprovalOutcome`.
- **Tipo / tamaño:** A / M. **Depende de:** nada para el test; la pasada manual espera a staging.
- **Aceptación:**
  - Given un alumno con una cuota pendiente, When sube un comprobante PDF válido, Then queda «pendiente de confirmación» y no se acredita.
  - Given el staff que confirma, When aprueba, Then la cuota pasa a pagada y el alumno lo ve.
  - Given un archivo cuyo contenido no es imagen ni PDF, When se sube, Then se rechaza aunque diga `Content-Type: application/pdf`.
  - Given facturación apagada, When el alumno entra, Then no ve «Pagar» ni saldo falso (regla de E3).
- **Seguridad: SÍ (revisión Opus):** plata y archivos subidos.

### 29-E Mercado Pago de prueba a real (I2)

- **Alcance:** cerrar lo diferido de la auditoría (B4: el 500 por referencia no numérica está cerrado; el webhook ya acredita solo pagos con checkout emitido en #1061, verificar que cubre el punto «preferencia emitida»), el circuit breaker de `createPreference` y sacar la llamada HTTP de la transacción (S3-e) **antes de habilitar pagos**; luego la guía y el test de punta a punta con credenciales de prueba. La prueba con credenciales reales la hace Gabriel.
- **Tipo / tamaño:** A / L. **Depende de:** dominio con HTTPS (A2) y credenciales de prueba (Gabriel). Billing sale **apagado**, así que no bloquea el primer despliegue; es para cuando se habilite cobrar.
- **Aceptación:**
  - Given un pago aprobado cuyo `external_reference` no corresponde a una preferencia emitida, When llega el webhook, Then no se acredita y queda auditado.
  - Given el webhook repetido con el mismo `x-request-id`, When se reintenta, Then no se acredita dos veces.
  - Given Mercado Pago caído, When se intenta crear la preferencia, Then el circuit breaker responde un error controlado y el hilo no queda bloqueado dentro de la transacción.
  - Given credenciales de prueba, When se paga en el sandbox, Then la cuota se acredita y la conciliación coincide.
- **Seguridad: SÍ (revisión Opus):** plata, webhook firmado, secretos.

### 29-F Retiro de los campos viejos de «regular» (J5)

- **Alcance:** quitar los campos deprecados del contrato de «regular» y sus lecturas. **No arrancar sin tu autorización explícita.** Revisar primero el `contracts/openapi.json` y los consumidores del front.
- **Tipo / tamaño:** A (contrato) / M. **Depende de:** autorización y de que no haya clientes viejos en uso (la PWA cachea el JS).
- **Aceptación:**
  - Given el contrato nuevo, When corre la verificación de contrato, Then aparece solo el cambio autorizado y nada más.
  - Given una PWA con la versión anterior instalada, When consulta el endpoint, Then el front nuevo recarga por la versión (A6) y no se rompe.
  - Given los tests de certificados, When corren, Then pasan sin los campos viejos.
- **Seguridad:** no (marcada «C» de contrato en la célula: pasa por revisión de contrato).

### 29-G Dependencia de decisiones: E10 y G3

- **E10 (decisiones de reglas abiertas):** no es una rebanada, es una decisión tuya (pregunta 6). Cada decisión se convierte en una rebanada A/B chica al resolverla.
- **G3 (CSP estricta):** es la Épica 30 completa; ver su nota. No se abre otra rebanada acá.

### 29-H Operación en vivo: B3 y B5 (rebanadas de operación, no de código)

- **B3** (levantar el perfil `monitoring` y ajustar alertas con datos de verdad) y **B5** (restaurar un backup real en staging y cronometrar el RTO, con `deploy/backup/verify-restore.sh`) son operaciones sobre el servidor real. Un agente puede ejecutarlas guiado, con vos presente para las credenciales. Aceptación común: **Given** un backup real, **When** se restaura en staging, **Then** el RTO medido queda escrito en `docs/deploy/backup-and-restore.md` con fecha y volumen de datos.

### 29-I Sincronizar el vault con la realidad (tarea del coordinador)

- Actualizar los estados de las tablas de §3 de la nota de la épica (hoy marcan «⏳» lo que ya está mergeado) y regenerar la lista de los 15 con el contador. Tipo A / S. Sin código.

## 6. Orden sugerido

1. Primero lo que desbloquea todo y solo depende de Gabriel: **hosting y dominio (A2)**.
2. En paralelo, con el servidor todavía sin existir: 29-A (despliegue automatizado, la mitad que no necesita servidor), 29-B (kit del ensayo), 29-D (circuito de transferencia), 17-C (logs), y las rebanadas de E30 sin visibilidad (30-A, 30-B).
3. Con el servidor: staging real, B3 y B5, ensayo en staging de G8 (rotación de secretos), 29-C (medición), 30-D.
4. Con el origen de los datos: D12 y D13.
5. Antes de cobrar (no antes de salir): 29-E.

## 7. Preguntas para Gabriel

1. **Hosting y dominio (A2):** ¿qué proveedor y qué dominio? Recomiendo **un único servidor virtual (VPS) con Docker Compose**, de 4 GB y disco con snapshots, en una región cercana (Sudamérica si hay, si no Estados Unidos), y un dominio `.com.ar` o `.edu.ar` si el instituto lo tiene. La app ya es agnóstica y un despliegue por instituto con un solo código es lo que decidiste el 13-nov; un VPS evita la complejidad de Kubernetes sin costo operativo extra.
2. **Imágenes (A4):** ¿se construyen en el servidor o se publican en un registro? Recomiendo **publicarlas en GitHub Container Registry con tag por SHA** y que el servidor solo haga `pull`: el servidor no necesita herramientas de build, el rollback es volver al tag anterior y el CI ya corre en GitHub.
3. **Datos históricos (D12):** ¿de qué formato vienen (Excel, otro sistema, papel)? Recomiendo **pedir ya una muestra anonimizada de 50 filas por tipo** (alumnos, materias, cursadas, egresos) aunque el servidor todavía no exista: con eso se escribe el conversor y se corrige la plantilla antes del ensayo.
4. **Abogado (C4):** ¿cuándo lo contratás? Recomiendo **antes del ensayo general (D13)**, porque los textos definitivos cambian el registro de aceptación (versión) y los datos de menores; mientras tanto el sistema sale con los borradores y el aviso de actualización con plazo de 30 días que ya está decidido.
5. **Correo (I1):** ¿el instituto tiene dominio propio de correo? Recomiendo **sí o no sale el envío masivo**: sin SPF y DKIM propios los correos de activación caen en spam y las invitaciones por oleadas fallan.
6. **Reglas académicas (E10):** tres decisiones abiertas (recursar una regularizada, quién decide el cupo de cursos, excepciones del Director consumibles). Recomiendo **responderlas con el instituto antes del ensayo** y que por defecto se tome la opción conservadora: recursar una regularizada solo con autorización del Director, cupo de cursos fijado por el Director con la lista de espera ya construida, y excepciones de un solo uso con motivo y auditoría.
7. **Campos viejos de «regular» (J5):** ¿autorizás el retiro? Recomiendo **diferirlo 30 días después del primer despliegue estable**: es una ruptura de contrato que no aporta nada al usuario y que conviene hacer cuando ya no haya PWAs viejas instaladas.
8. **Monitoreo y errores:** ¿GlitchTip en el mismo servidor, monitor externo y destino de alertas? Recomiendo mismo servidor (con límite de memoria), `healthchecks.io` gratuito como monitor externo y Telegram como destino. Detalle en la nota de E17.
9. **Mercado Pago (I2):** ¿se cobra desde la app al salir o todo arranca por fuera? Recomiendo **seguir con la decisión vigente (todo por fuera, facturación apagada)** y hacer 29-E recién cuando el instituto pida cobrar online, porque es la rebanada más riesgosa y no bloquea la salida.
