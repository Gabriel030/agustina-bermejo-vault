---
proyecto: agustina-bermejo-app
tipo: decision
epica: E29
fecha: 2026-11-28
relacionado: "[[Despliegue autohosteado (28-nov)]], [[Brecha y rebanadas (28-nov)]], [[Épica 29 - Salida a producción y operación real]]"
---

# Opciones de infraestructura, de gratis a pago (28-nov)

Esta nota ordena, por decisión de infraestructura, las opciones que existen de la gratis a la paga, deja marcado qué ya decidió Gabriel y fija el **disparador** para subir de escalón. El detalle técnico (compose, backups, build en el servidor, hardening) no se repite: está en [[Despliegue autohosteado (28-nov)]]. Los números de dinero son **aproximados, no verificados** (no se buscó en la web; salen de memoria y pueden estar viejos o en otra moneda). Antes de contratar algo, confirmar precio y límites vigentes.

## Decisiones ya tomadas por Gabriel

| Decisión | Estado |
|---|---|
| Servidor Linux propio, todo autohosteado; pruebas en otra Mac, no en la del banco | DECIDIDO 28-nov |
| Dominio gratis por ahora: deSEC (dedyn.io) con Caddy y HTTP-01 | DECIDIDO 28-nov |
| Alertas: Telegram como único servicio externo; Uptime Kuma y GlitchTip autohosteados; sin Grafana Cloud | DECIDIDO 28-nov |
| Cifrado de disco LUKS con passphrase por SSH | DECIDIDO 28-nov |
| Copia del backup en un segundo disco interno | DECIDIDO 28-nov |
| Imágenes construidas en el servidor (sin GHCR) | DECIDIDO 28-nov |
| WhatsApp y correo por Brevo | DECIDIDO 28-nov |

## 1. Hosting

Qué decide: dónde vive físicamente el Docker Compose. **DECIDIDO (28-nov): servidor propio.**

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| PC o servidor propio en casa o en el instituto | USD 0 de alquiler; luz ~USD 5 a 10/mes; hardware usado ~USD 150 a 400 una vez | Datos en un solo lugar físico; control total; cero cuota | Un solo punto de falla; depende de luz e internet del lugar; mantenimiento propio | Es el caso actual: pocos usuarios y presupuesto cero |
| Oracle Cloud Always Free | USD 0 | Gratis de verdad si se consigue cupo; ARM con bastante RAM | Cupo difícil de obtener; cuentas reclamadas o suspendidas sin aviso; datos en el exterior | Backup frío o instancia de prueba, no producción única |
| VPS barato (Hetzner, DigitalOcean, Contabo, Vultr) | ~USD 6 a 20/mes por 4 a 8 GB | Red y energía de datacenter; IP fija; se crea en minutos | Datos en el exterior (Ley 25.326); cuota mensual en dólares | Cortes de luz frecuentes o el instituto no puede alojar el equipo |
| VPS u hosting en Argentina | ~USD 10 a 40/mes, muy variable | Datos dentro del país; soporte en castellano; factura local | Más caro por GB; calidad dispar | El abogado exige residencia de datos en el país |
| PaaS (Railway, Render, Fly) | ~USD 20 a 60/mes con Postgres administrado | Cero mantenimiento de host; deploy desde git | No encaja con el compose de varios servicios y el backup cifrado propio; costo escala rápido | Ahorrar tiempo de operación a cambio de rehacer el despliegue |

Recomendación: servidor propio (DECIDIDO). **Disparador para pasar a VPS:** más de 2 cortes de luz o de internet por mes que pasen de 1 hora, o más de ~800 alumnos activos con uso diario, o cualquier incidente de pérdida de datos. Si se sube, VPS de 8 GB (el compose no cambia).

## 2. Conectividad

Qué decide: cómo llega internet al servidor por 80 y 443. Ver §2.4 y §2.5 de la nota de despliegue.

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| IP pública fija | USD 0 si el proveedor la da; ~USD 5 a 15/mes si la cobra | Lo más simple; sin DDNS | No siempre se ofrece en hogares | El instituto tiene conexión corporativa |
| IP dinámica con DDNS | USD 0 | Funciona con el `curl` de deSEC o DuckDNS | Unos minutos de caída cuando cambia la IP; hay que abrir puertos en el router | Hogar o instituto con IP pública cambiante (caso más probable) |
| CGNAT con Tailscale Funnel o Cloudflare Tunnel | USD 0 el plan gratis (límites no verificados) | Funciona sin abrir puertos | Entra un tercero en el camino del tráfico; Caddy con HTTP-01 deja de servir tal cual | El proveedor no da IP pública y no la va a dar |
| Pedir IP fija o salir de CGNAT al proveedor | USD 0 a ~15/mes | Resuelve de raíz | Depende de la buena voluntad del proveedor | Primer paso antes de cualquier túnel |

Recomendación: primero **averiguar si hay IP pública** (comparar la IP del router con la que ve `curl ifconfig.me`); si hay, DDNS; si es CGNAT, pedir salida al proveedor y recién después túnel. **Disparador:** CGNAT sin salida, o más de 1 caída por mes atribuible a cambio de IP, pasa a IP fija paga o a VPS.

## 3. Dominio

Qué decide: el nombre público y si se pueden publicar TXT (SPF, DKIM, DMARC para Brevo). **DECIDIDO (28-nov): deSEC (dedyn.io).**

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| deSEC (dedyn.io) | USD 0 | Zona completa: permite TXT; API para la IP dinámica | Subdominio de `dedyn.io`, no se ve institucional; correo desde un dominio ajeno | Etapa de prueba y arranque |
| DuckDNS | USD 0 | Muy simple | Sin TXT propios, no sirve para SPF y DKIM | Plan B solo para acceder, sin correo |
| FreeDNS (afraid.org) | USD 0 | Zonas y subdominios compartidos | Dominios compartidos con mala reputación para correo | Pruebas, no producción |
| .com.ar en NIC.ar | ~USD 0 a 10/año (la tarifa cambió con los años; verificar) | Dominio argentino propio; zona delegable a deSEC | Trámite con CUIT/CUIL y clave fiscal | El instituto ya está en marcha y quiere nombre propio |
| .edu.ar | USD 0 a bajo; trámite del instituto | Credibilidad institucional máxima | Lo tramita el instituto; demora y requisitos propios | El instituto tiene reconocimiento educativo y quiere el dominio oficial |
| .com u otros | ~USD 10 a 20/año | Se compra en minutos | Pago anual en dólares | Se quiere un nombre de marca sin trámites |

Recomendación: deSEC ahora (DECIDIDO). **Disparador:** el día que los correos de Brevo caigan en spam por el dominio, o antes de enviar el primer correo masivo real, pasar a un dominio propio (.com.ar o .edu.ar) y delegar la zona a deSEC (el costo es casi cero y se hace sin tocar Caddy).

## 4. TLS

Qué decide: cómo se obtiene el certificado. Caddy lo gestiona solo.

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| Let's Encrypt HTTP-01 | USD 0 | Caddy estándar, sin plugins; DECIDIDO | Requiere puerto 80 público y IP alcanzable | Hay IP pública (caso actual) |
| Let's Encrypt DNS-01 | USD 0 | No necesita abrir puertos; permite comodín | Caddy con plugin del proveedor DNS (hay que compilarlo) | CGNAT con túnel, o se quiere certificado comodín |
| ZeroSSL | USD 0 el plan básico; pago por comodín o soporte | Alternativa si Let's Encrypt limita | Otro tercero | Let's Encrypt bloquea por límite de emisión |

Recomendación: **HTTP-01 con Caddy estándar** (DECIDIDO). **Disparador:** CGNAT sin salida, que obliga a DNS-01 o a un túnel.

## 5. Correo transaccional

Qué decide: quién entrega los mails (verificación, recuperación de clave, avisos). **DECIDIDO (28-nov): Brevo.**

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| Brevo plan gratis | USD 0; unos 300 mails/día, con marca de Brevo en el pie | Ya integrado en el código; una sola cuenta para correo y WhatsApp | El tope diario corta campañas grandes; reputación compartida | Menos de ~300 mails por día, arranque |
| Brevo plan pago de entrada | ~USD 9 a 25/mes | Sin tope diario chico, sin marca | Cuota mensual | Campañas masivas a todos los alumnos |
| Amazon SES | ~USD 0,10 cada 1.000 mails | Muy barato; buena entregabilidad | Alta con salida de sandbox; no está integrado | Volumen alto y se acepta tocar código |
| Postmark | ~USD 15/mes | Excelente entregabilidad transaccional | Más caro; no está integrado | Entregabilidad crítica |
| Mailgun | ~USD 15/mes (gratis limitado) | API conocida | Plan gratis con restricciones | Alternativa a Brevo |
| Servidor de correo propio | USD 0 de licencia, mucho tiempo | Control total | **No se recomienda** | Nunca para esta app |

Por qué no correo propio: la entregabilidad no depende del software sino de la **reputación de la IP y del dominio**. Una IP residencial o de un VPS barato suele estar en listas negras, el puerto 25 saliente lo bloquean muchos proveedores, y sin reverse DNS, SPF, DKIM y DMARC bien alineados Gmail y Outlook mandan todo a spam. Además, los mails de recuperación de clave que no llegan son soporte directo. Es la clase de problema que un tercero resuelve por centavos.

Recomendación: Brevo gratis (DECIDIDO). **Disparador:** más de 250 mails por día sostenidos, más de 2% de rebotes o de spam en una semana, o una campaña a todos los alumnos que no entra en el tope.

## 6. WhatsApp

Qué decide: cómo se envían avisos por WhatsApp. **DECIDIDO (28-nov): Brevo.** Hoy el envío está apagado por defecto con interruptor del Director (ver la nota de la épica).

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| Enlaces manuales wa.me | USD 0 | Sin proveedor ni plantillas aprobadas; el staff manda desde su celular | Manual, no escala ni queda auditado | Pocos avisos y arranque sin presupuesto |
| Brevo WhatsApp | Cargo por conversación según país (~USD 0,02 a 0,08, muy variable) | Ya decidido; misma cuenta que el correo | Plantillas aprobadas por Meta; costo por mensaje | Avisos automáticos de cuota o inscripción |
| Meta Cloud API directo | Mismo costo por conversación, sin intermediario | Sin margen del intermediario | Alta de cuenta Business, verificación y desarrollo propio | Volumen alto que justifique integrar |
| Twilio | Meta + recargo por mensaje (~USD 0,005) | Excelente documentación | Más caro; otra integración | Ya se usa Twilio para otra cosa |

Recomendación: Brevo (DECIDIDO), con wa.me como respaldo manual mientras no esté aprobada la plantilla. **Disparador:** más de ~500 conversaciones por mes, o necesidad de bot de respuesta, pasa a evaluar Meta Cloud API directo.

## 7. Backups

Qué decide: dónde viven las copias cifradas con `age`. **DECIDIDO (28-nov): segundo disco interno.** Ya existe el cifrado y la rotación; ver §1.2 de la nota de despliegue.

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| Segundo disco interno | ~USD 40 a 60 una vez | Automático, rápido; DECIDIDO | Mismo gabinete: fuego, robo o descarga eléctrica se llevan los dos | Protege contra falla de disco, no contra desastre |
| USB o disco externo rotativo | ~USD 30 a 60 una vez | Copia fuera del equipo; sin nube | Depende de que alguien lo conecte y lo guarde en otro lugar | Segundo nivel mínimo sin pagar |
| Otra PC por red (rsync) | USD 0 | Automático; otra ubicación si es otra casa | Requiere VPN o puerto abierto; otra máquina para mantener | Gabriel tiene un equipo propio siempre encendido |
| Objetos: Backblaze B2, Cloudflare R2, S3 | ~USD 0,5 a 2/mes por 100 GB (B2 y R2 baratos; S3 más) | Fuera del sitio; cifrado `age` evita exponer datos; rclone ya está en `deploy/backup/` | Datos en el exterior (cifrados); cuota mensual | Se quiere desastre-proof sin intervención humana |

Recomendación: segundo disco (DECIDIDO) más **USB rotativo** como primera copia fuera del equipo. **Disparador:** cualquier pérdida de equipo, o el primer ciclo de matrículas reales con datos que no se pueden recargar, pasa a objetos (B2 o R2): como los archivos ya salen cifrados, el riesgo legal es bajo y el costo es de centavos por mes.

## 8. Monitoreo y errores

Qué decide: cómo nos enteramos de que algo se cayó o rompió. **DECIDIDO (28-nov): Uptime Kuma y GlitchTip autohosteados; sin Grafana Cloud.**

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| Uptime Kuma autohosteado | USD 0; ~150 a 300 MB de RAM | Monitores HTTP, certificado y push del backup; avisa por Telegram | Si cae el servidor, cae el monitor | Arranque (DECIDIDO) |
| healthchecks.io | USD 0 el plan básico (límites no verificados) | Vigila desde afuera si un cron dejó de latir | Un tercero más | Un segundo par de ojos independiente del servidor |
| GlitchTip autohosteado | USD 0; ~1,3 GB de RAM entre app y base | Compatible con el SDK de Sentry; los datos quedan adentro; DECIDIDO | Consume RAM; hay que mantenerlo | Servidor de 8 GB (caso actual) |
| Sentry SaaS | Plan gratis limitado; pago desde ~USD 26/mes | Cero mantenimiento; mejor UI | Datos de errores en un tercero; costo | Servidor de 4 GB sin RAM para GlitchTip |
| Grafana Cloud | Plan gratis limitado; pago por uso | Métricas y paneles sin operar Prometheus | Descartado por Gabriel: datos y dependencia externa | No aplica por ahora |

Recomendación: lo decidido, más una **segunda instancia de Kuma fuera del servidor** (la Mac personal o una Raspberry) o un ping de healthchecks.io, porque un monitor en la misma máquina no avisa si se corta la luz. **Disparador:** primera caída que descubre un alumno antes que nosotros, o RAM del servidor justa: pasar a Sentry SaaS y liberar 1,3 GB.

## 9. Alertas

Qué decide: por dónde llega el aviso. **DECIDIDO (28-nov): Telegram.**

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| Telegram (bot) | USD 0 | Llega al celular al instante; el código ya lo soporta; Kuma lo trae nativo | Depende de un tercero; sin escalado ni guardias | Operación de una o dos personas (DECIDIDO) |
| Correo | USD 0 con Brevo | Queda registro | Lento; si cae el correo, no te enterás; mismo proveedor que la app | Respaldo del canal principal |
| ntfy autohosteado | USD 0; muy liviano | Sin terceros, notificaciones push | El servidor propio que se cae es el que avisa; app móvil a configurar | Se quiere cero terceros |
| PagerDuty u Opsgenie (pago) | ~USD 20/usuario/mes | Escalado y rotación de guardias | Sobredimensionado | Equipo de guardia formal |

Recomendación: Telegram (DECIDIDO), con correo como respaldo. **Disparador:** más de dos personas operando, o necesidad de guardias y escalado, pasa a una herramienta de on-call paga.

## 10. Registry de imágenes

Qué decide: de dónde sale la imagen que corre en el servidor. **DECIDIDO (28-nov): build en el servidor, sin GHCR.**

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| Build en el servidor | USD 0 | Sin terceros ni credenciales de registro; el compose ya hace `build:` | Pico de RAM de 1,5 a 2 GB y de CPU en cada deploy; sin artefacto inmutable | Un solo servidor (DECIDIDO) |
| Registry propio (`registry:2`) | USD 0; poca RAM | Artefacto inmutable; rollback sin reconstruir | Otro servicio para asegurar y respaldar | Se quiere construir en otra máquina y desplegar acá |
| GHCR | USD 0 en repos con uso razonable (límites no verificados) | Integrado con Actions; sin operar nada | Depende de GitHub; token en el servidor | Se pasa a CI que construye y publica |
| Docker Hub | USD 0 con límites de pulls; ~USD 11/mes por privados | Universal | Límites de pull; repos privados pagos | Poco recomendable aquí |

Recomendación: build en el servidor con tag por commit (DECIDIDO). **Disparador:** deploys que superan los 10 minutos, builds que tumban el servicio por falta de RAM, o más de un servidor: pasar a GHCR con CI que construye.

## 11. Pagos online (Mercado Pago)

Qué decide: cómo se cobra por internet. Solo si el instituto lo quiere (ver la rebanada 29-E de [[Brecha y rebanadas (28-nov)]]).

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| Transferencia y efectivo con comprobante | USD 0 | Sin comisión; circuito en la rebanada 29-D | Conciliación manual | Arranque |
| Mercado Pago | Comisión por cobro, ~3 a 6% según medio y plazo (no verificado) | Medios que usa todo el mundo; checkout hecho; el código tiene modo de prueba | Comisión; acreditación en plazos; alta de cuenta del instituto | El volumen justifica la comisión frente al trabajo manual |
| Otra pasarela (Ualá, Stripe, otras) | Comisión similar o mayor | Alternativas | Otra integración; Stripe con soporte limitado en Argentina | Mercado Pago no sirve para el caso |

Recomendación: **transferencia y efectivo primero**, Mercado Pago de prueba a real cuando el instituto abra su cuenta. **Disparador:** más del 30% de los pagos mensuales por conciliación manual o mora por falta de medio de pago online.

## 12. Energía y hardware

Qué decide: qué máquina hace falta y cómo no corromper Postgres con un corte.

| Opción | Costo aproximado, no verificado | Pros | Contras | Conviene si |
|---|---|---|---|---|
| UPS básico (600 a 1000 VA) | ~USD 50 a 120 una vez | Evita el corte en medio de una escritura; permite apagado ordenado | Batería a reemplazar cada 2 a 3 años | Siempre que el hardware sea casero |
| RAM de 8 GB | ~USD 20 a 40 de ampliación | Alcanza para app, GlitchTip, monitoreo y build con holgura (spec: 8 GB recomendado) | Con 4 GB hay que sacar GlitchTip y el perfil `monitoring` | Recomendado |
| RAM de 4 GB | USD 0 si ya se tiene | Alcanza para app y Kuma | Sin GlitchTip ni Prometheus; build al límite | Solo prueba |
| SSD de 120 GB o más (más el segundo disco para backups) | ~USD 25 a 60 | Postgres necesita I/O de SSD; el disco de backups es el DECIDIDO | Un HDD hace lento el build y las consultas | Recomendado |
| Hardware de datacenter o VPS | Ver §1 | Energía y red redundantes | Cuota mensual | Disparador de §1 |

Recomendación: **UPS más 8 GB de RAM y SSD**. **Disparador:** más de un corte de luz al mes que apague el equipo, o el primer fallo de disco, que adelanta el paso a VPS (§1).

## Tabla resumen

| Decisión | Opción actual | Alternativa paga | Costo estimado (aproximado, no verificado) |
|---|---|---|---|
| Hosting | Servidor propio (DECIDIDO) | VPS 8 GB | USD ~5 a 10/mes de luz vs ~USD 10 a 20/mes |
| Conectividad | IP dinámica con DDNS | IP fija del proveedor | USD 0 vs ~USD 5 a 15/mes |
| Dominio | deSEC dedyn.io (DECIDIDO) | .com.ar o .edu.ar | USD 0 vs ~USD 0 a 10/año |
| TLS | Let's Encrypt HTTP-01 (DECIDIDO) | Sin alternativa paga necesaria | USD 0 |
| Correo | Brevo gratis (DECIDIDO) | Brevo pago de entrada | USD 0 vs ~USD 9 a 25/mes |
| WhatsApp | Brevo, wa.me de respaldo | Brevo con volumen | USD 0 a variable por conversación |
| Backups | Segundo disco interno (DECIDIDO) más USB | Backblaze B2 o R2 | ~USD 40 a 60 una vez vs ~USD 1 a 2/mes |
| Monitoreo y errores | Kuma y GlitchTip propios (DECIDIDO) | Sentry SaaS | USD 0 vs ~USD 26/mes |
| Alertas | Telegram (DECIDIDO) | Herramienta de on-call | USD 0 vs ~USD 20/usuario/mes |
| Registry | Build en el servidor (DECIDIDO) | GHCR | USD 0 |
| Pagos | Transferencia y efectivo | Mercado Pago | USD 0 vs comisión por cobro |
| Energía y hardware | UPS más 8 GB y SSD | VPS | ~USD 100 a 200 una vez |

## Costo mensual total

**Escenario gratis** (servidor propio, deSEC, Brevo gratis, Telegram, Kuma y GlitchTip, segundo disco y USB): **~USD 5 a 10 por mes**, que es solo la electricidad, más una inversión única de ~USD 150 a 250 (UPS, disco, RAM si falta). Todo aproximado, no verificado.

**Escenario pago recomendado** (VPS de 8 GB ~USD 15, .com.ar ~USD 1 prorrateado, Brevo de entrada ~USD 9 a 25, B2 o R2 ~USD 1 a 2, Sentry opcional): **~USD 30 a 50 por mes**, más la comisión de Mercado Pago si se activa y el costo por conversación de WhatsApp. Aproximado, no verificado; con GlitchTip propio en el VPS se queda en el piso del rango.

## Riesgos del escenario gratis

1. **Disponibilidad.** Sin redundancia de luz ni de internet, cada corte es una caída. Un instituto con inscripciones o cobros en fechas fijas no tolera una caída justo ahí. Mitigación: UPS, segundo Kuma externo y calendario de picos que evite mantenimiento.
2. **Punto único de falla.** Un solo equipo con el app, la base y el monitor. Un disco que muere con el backup en el mismo gabinete pierde todo. Mitigación: segundo disco y copia fuera del sitio (USB rotativo), prueba de restauración semanal ya en el código.
3. **Ley 25.326 (protección de datos personales).** Hay datos de alumnos, algunos menores. Con servidor propio todo queda en un lugar bajo control del instituto, lo que simplifica la transferencia internacional, pero obliga a: base registrada ante la AAIP, política de privacidad, custodia de la clave `age` en dos personas y plazos de conservación de backups. Un equipo en una casa sin control de acceso físico es un riesgo de seguridad que la ley sí mide. Brevo y Telegram son terceros fuera del país: no deben recibir datos personales de alumnos más allá de lo imprescindible (las alertas van sin datos personales). Esto lo valida el abogado (bloque C de la épica).
4. **Dependencia de una persona.** Sin guardia ni segundo operador, el tiempo de recuperación depende de que Gabriel esté disponible.
5. **Reputación de correo.** El dominio gratuito de dedyn.io comparte reputación y puede degradar la entregabilidad.
