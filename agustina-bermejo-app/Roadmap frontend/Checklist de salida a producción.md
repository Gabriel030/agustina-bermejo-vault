---
proyecto: agustina-bermejo-app
tipo: checklist de despliegue
creado: 2026-11-20
mantiene: Coordinador (único que escribe en el vault)
estado: vivo, se tilda a mano; actualizar tras cada release
---

# Checklist de salida a producción

Punto único para ver qué falta antes (y después) de abrir el primer servidor de producción. Complementa [[Épica 29 - Salida a producción y operación real]] y el runbook del repo (`docs/deploy/README.md`, `docs/deploy/backup-and-restore.md`). Si algo discrepa, gana el repo.

Última referencia: master en el Release 28 (#1069), migraciones hasta V269 (V265 saltada a propósito).

## 1. Decisiones y cosas de personas (no las hace ningún agente)

- [ ] A2: proveedor de hosting y dominio definidos.
- [ ] C4: abogado valida el texto legal de la casilla promocional y el documento `docs/legal/derechos-de-las-personas.md` (puntos marcados [ABOGADO]: responsable de la base, correo de contacto, qué datos se conservan al borrar). Sin esto no sale a prod con la casilla promocional (#936, #949).
- [ ] I1: correo real de envío verificado en Brevo. Brevo queda APAGADO hasta cumplir I1 y C4.
- [ ] J5 y D12: decisiones pendientes de Gabriel (ver Épica 29).
- [ ] Pentest externo antes de la primera venta (24.6).
- [ ] Verificación en navegador de #937 (consentimiento), #942 y #963 (listas de espera).

## 2. Servidor y DNS (una vez por instituto)

- [ ] Servidor con Docker y Docker Compose v2 (`docker --version`, `docker compose version`).
- [ ] Puertos 80 y 443 abiertos.
- [ ] DNS: registro A (y AAAA si hay IPv6) apuntando al servidor. Caddy no saca el certificado hasta que resuelva.
- [ ] Segundo disco local para los backups, distinto del disco de Postgres. Ruta: __________ (va en `BACKUP_DIR`).

## 3. Credenciales de servicios externos

- [ ] Brevo SMTP: usuario, clave y remitente verificado.
- [ ] Google Cloud: Client ID de OAuth con el dominio como origen de JavaScript autorizado.
- [ ] Mercado Pago: access token y secreto del webhook. Opcional y APAGADO (D-226) hasta cerrar #1046 y revisar la pasarela.

## 4. Variables de `deploy/.env` (copiar de `deploy/.env.example`, `chmod 600`)

| Variable | Qué poner | Hecho |
|---|---|---|
| `SITE_ADDRESS` | Dominio sin `https://` | [ ] |
| `CORS_ALLOWED_ORIGINS`, `FRONTEND_BASE_URL` | `https://<dominio>` | [ ] |
| `BACKEND_BASE_URL` | `https://<dominio>/api` | [ ] |
| `POSTGRES_PASSWORD` | `openssl rand -base64 32 \| tr -d '/+='` | [ ] |
| `JWT_SECRET` | `openssl rand -base64 48 \| tr -d '\n'` (mín. 32 caracteres) | [ ] |
| `BROADCAST_UNSUBSCRIBE_SECRET` | Distinta de `JWT_SECRET`; sin ella el backend NO arranca en prod ni en staging. Cargar antes de prender los masivos | [ ] |
| `BREVO_SMTP_USERNAME`, `BREVO_SMTP_KEY`, `MAIL_FROM_ADDRESS` | Los de Brevo | [ ] |
| `GOOGLE_OAUTH_CLIENT_ID` y `VITE_GOOGLE_CLIENT_ID` | El mismo Client ID en las dos | [ ] |
| `TRUSTED_PROXIES_REGEX` | Obligatoria (regex de IP de los proxies de confianza) | [ ] |
| `MP_ACCESS_TOKEN`, `MP_WEBHOOK_SECRET` | Solo cuando se prenda la pasarela | [ ] |
| `BACKUP_AGE_RECIPIENT` | Clave PÚBLICA `age1...` (ver sección 5). Sin ella los backups quedan sin cifrar | [ ] |
| `BACKUP_DIR` | Ruta absoluta del segundo disco | [ ] |
| `BACKUP_STATUS_DIR` | `$BACKUP_DIR/status` (la pantalla Backups lee ahí) | [ ] |
| `ALERT_WEBHOOK_URL` o `ALERT_TELEGRAM_BOT_TOKEN` + `ALERT_TELEGRAM_CHAT_ID` | Alertas de backup | [ ] |
| `BACKUP_HEARTBEAT_URL` (opcional) | Ping externo (healthchecks.io o similar) | [ ] |

## 5. Backups (código cerrado; falta lo operativo)

- [ ] Generar el par `age`: `age-keygen -o clave.txt` en una máquina de Gabriel, nunca en el servidor.
- [ ] Guardar la privada en gestor de contraseñas más copia en papel en otro lugar físico.
- [ ] Segundo custodio con su copia. Nombre: __________
- [ ] Pegar la clave pública en `BACKUP_AGE_RECIPIENT`.
- [ ] Levantar el servicio: `docker compose -f docker-compose.prod.yml -f deploy/backup/docker-compose.backup.yml --env-file deploy/.env up -d backup`.
- [ ] Primer backup manual (`... exec backup backup.sh`) y comprobar `GET /backups/status`: último backup de menos de 4 h y `consecutiveFailures` en 0.
- [ ] Primer simulacro de restauración en staging o servidor de prueba (`verify-restore.sh`, pasos de la sección "Simulacro trimestral" del runbook). Registrar fecha, backup usado, resultado y custodios.
- Política: dump cada 4 h; retención 7 diarios, 4 semanales y trimestrales sin vencimiento; prueba de integridad semanal automática (con cifrado solo verifica checksums).

## 6. Primer despliegue

- [ ] `git checkout master` (o la etiqueta del release).
- [ ] `docker compose --env-file deploy/.env -f docker-compose.prod.yml up -d --build` y `ps` con los tres servicios `healthy`. Flyway crea todo en la base vacía.
- [ ] `curl -fsS https://<dominio>/api/actuator/health` devuelve UP.
- [ ] Cabeceras: `curl -sI https://<dominio>/ | grep -i "content-security\|strict-transport"`.
- [ ] Entrar desde el navegador y probar login.
- [ ] Rol PLATFORM_ADMIN de Gabriel: ver la pantalla de Backups en el menú de plataforma.

## 7. En cada release posterior con migraciones

- [ ] `pg_dump` manual previo (o `deploy/backup/scripts/pre-release.sh <versión>`), guardado fuera del servidor.
- [ ] `BROADCAST_UNSUBSCRIBE_SECRET` definido y distinto de `JWT_SECRET`.
- [ ] `POSTGRES_PASSWORD`, `JWT_SECRET` y `BACKUP_S3_*` no cambiaron sin querer.
- [ ] El PR del release lista las migraciones y si alguna es destructiva.
- [ ] `GET /backups/status` con último backup de menos de 4 h.
- [ ] Último resultado de la prueba semanal en `PASSED`.
- Restricción de pares: los PRs acoplados salen juntos (hoy no hay ninguno pendiente).

## 8. Apagado a propósito hasta nuevo aviso

| Qué | Por qué | Se prende cuando |
|---|---|---|
| Pasarela de Mercado Pago | D-226; webhook solo acredita pagos con checkout emitido | Release con B4#2 en master (hecho en el 28), #1046 cerrado y variables de la pasarela revisadas |
| Brevo (mails masivos y WhatsApp, #995) | Falta I1 y aval legal C4 | I1 y C4 cumplidos |
| Consentimiento promocional (#936) | Espera validación legal C4 | C4 cumplido |
| Facturación electrónica AFIP (Épica 20) | Fuera del primer despliegue | Si se decide emitir facturas fiscales |

## 9. Pendientes técnicos conocidos antes de abrir

- [ ] Medición nocturna de `DataImportVolumeIT` (#1064): lote 1 en menos de 60 s y heap del lote 4 hasta +15 %. Si no llega, procesar las filas por tramos.
- [ ] Estabilizar `ProcessMpWebhookServiceTest.expiredCheckoutIsCreditedAndAuditedInTheDatabase` (inestable en la CI de push del release 28; billing).
- [ ] #1046 adaptador de la preferencia de Mercado Pago.
- [ ] #1042 (33.3b): retirar `/financial-dashboard/debtors`.
- [ ] #1047: oráculo residual en `GradeItemRecorder`.
- [ ] Sin backfill de tokens del personal previos a V269 (vencen a las 24 h); `approve` renueva `expiresAt` a +24 h.
- [ ] Dependabot: maven 3.10 (#1011), babel 8 (#1015), motion 14 (#1017).
- [ ] Rama vieja `feature/cell-933-personalized-render` (#1026) para borrar.

## 10. Después de abrir

- [ ] Épica 30 (CSP estricta de estilos): riesgo residual aceptado, se hace después del primer despliegue.
- [ ] Épicas 31, 32 y 33 (llamadas HTTP, Big O, base de datos): después del MVP.
- [ ] Revisión trimestral: simulacro de restauración y prueba de la custodia de la clave.
