---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop
---

# Spec — Dockerizar backend y frontend

**Solo diseño, todavía no implementado.** Escrito para que lo pueda tomar un
agente sin haber participado de la conversación donde se pidió ("qué tan
portable es esto", 2026-08-27).

## Contexto verificado antes de diseñar

- `docker-compose.yml` (raíz del repo) hoy **solo tiene Postgres** — el backend
  y el frontend corren directo en el host (`./mvnw spring-boot:run`, `npm run
  dev`). No hay ningún `Dockerfile` en el repo (verificado con `find`).
- El backend ya es 12-factor en su config: `DB_URL`/`DB_USERNAME`/`DB_PASSWORD`,
  `JWT_SECRET` (sin default a propósito), `CORS_ALLOWED_ORIGINS`,
  `UPLOADS_DIR` — todo por variable de entorno con defaults sanos para local
  (`backend/src/main/resources/application.properties`). Dockerizar no
  requiere tocar esta config, solo setear esas variables en el `Dockerfile`/
  `docker-compose.yml`.
- Java 21 + Maven wrapper (`./mvnw`), Spring Boot 3.5.7 (`pom.xml`). El jar se
  empaqueta con `spring-boot-maven-plugin` (repackage) — `./mvnw clean package`
  produce un jar ejecutable en `target/`.
- Frontend: Vite 7, `npm run build` produce `frontend/dist/` (estático, sin
  servidor propio — hoy se sirve con `vite preview` o cualquier servidor
  estático).
- `UPLOADS_DIR` apunta a filesystem local (`./data/uploads` por default) — un
  container es efímero por naturaleza, así que en Docker esto necesita un
  volumen montado si se quiere persistencia entre restarts del container.

## Decisiones tomadas

1. **Build multi-stage para el backend** (una imagen de build con Maven+JDK,
   una imagen final solo con JRE) — la imagen final no necesita Maven ni el
   código fuente, solo el jar. Reduce tamaño de imagen considerablemente.
2. **Build multi-stage para el frontend también**: una imagen de build con
   Node (`npm ci && npm run build`), imagen final con `nginx:alpine` sirviendo
   `dist/` como estático — no se sirve con Vite ni con Node en producción.
3. **`docker-compose.yml` se extiende** (no se reemplaza) con dos servicios
   nuevos, `backend` y `frontend`, que dependen de `postgres` vía
   `depends_on` + healthcheck (Postgres tarda unos segundos en aceptar
   conexiones — sin healthcheck el backend puede arrancar antes y fallar el
   primer intento de conexión).
4. **Variables sensibles (`JWT_SECRET` en particular) nunca hardcodeadas en el
   compose ni en el Dockerfile** — se leen de un `.env` local (gitignorado,
   con `.env.example` como plantilla) o se inyectan desde el ambiente de CI/
   despliegue.
5. **Este compose es para desarrollo/staging local, no es la spec de
   despliegue a producción real** — no incluye reverse proxy con TLS, no
   define réplicas, no define un orchestrator. Eso queda fuera de alcance
   hasta que haya un ambiente de producción real definido (dominio,
   proveedor de hosting).

## Alcance

- `backend/Dockerfile` (multi-stage: `maven:3.9-eclipse-temurin-21` para build,
  `eclipse-temurin:21-jre-alpine` para runtime).
- `frontend/Dockerfile` (multi-stage: `node:22-alpine` para build,
  `nginx:alpine` para runtime, con un `nginx.conf` mínimo que sirva SPA —
  fallback a `index.html` en rutas no encontradas, porque `AppRouter.jsx` usa
  client-side routing).
- `docker-compose.yml`: agrega `backend` (puerto 8080, `depends_on: postgres`
  con `condition: service_healthy`) y `frontend` (puerto configurable, ej.
  8081, para no chocar con `npm run dev` en 5173 durante desarrollo). Agrega
  healthcheck a `postgres` (`pg_isready`).
- `.env.example` en la raíz con las variables que el compose necesita
  (`JWT_SECRET`, y las de Postgres que ya están con default en
  `docker-compose.yml`).
- `.dockerignore` en `backend/` (excluye `target/`, igual que `.gitignore`) y
  en `frontend/` (excluye `node_modules/`, `dist/`).

**Explícitamente fuera de esta fase:**
- Despliegue real a un proveedor (Railway, Fly.io, un VPS, etc.) — esta fase
  deja todo listo para que ESO sea trivial, pero no lo ejecuta.
- TLS/dominio propio, reverse proxy (nginx/traefik) delante de ambos servicios.
- Persistencia de `UPLOADS_DIR` con un volumen — se documenta como pendiente
  si esta fase no llega a resolverlo, no se bloquea por eso.

## Verificación

- `docker compose up --build` levanta los 3 servicios desde cero; `curl
  localhost:8080/auth/login` (POST vacío) da 400 igual que corriendo en host.
- `curl localhost:8081` (o el puerto que se elija) sirve el `index.html` del
  frontend, y navegar a una ruta profunda tipo `/preceptor/inicio` recargando
  la página (F5) no da 404 de nginx — el fallback a `index.html` funciona.
- El backend se conecta a Postgres del propio compose sin setear `DB_URL` a
  mano (usa el nombre del servicio `postgres` como host, no `localhost`).
- Tamaño de la imagen final del backend razonable (JRE alpine, no la imagen de
  build con Maven completo) — chequear con `docker images`.
