---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop
---

# Spec — CI en GitHub Actions

**Solo diseño, todavía no implementado.** Escrito para que lo pueda tomar un
agente sin haber participado de la conversación donde se pidió ("¿el CI es
gratis? ¿se pueden correr los tests de integración en GitHub?", 2026-08-27).

## Contexto verificado antes de diseñar

- El repo (`Gabriel030/agustina-bermejo-app`) es **público** (verificado con
  `gh repo view --json isPrivate` → `false`) — GitHub Actions es **gratis sin
  límite de minutos** en repos públicos. Si en algún momento pasa a privado,
  la cuenta personal igual da 2000 minutos/mes gratis en runners Linux, muy
  por encima de lo que este proyecto necesita (177 tests backend + 11
  frontend, cada corrida ronda 1-2 minutos).
- Los runners `ubuntu-latest` de GitHub Actions **ya traen Docker
  preinstalado** — Testcontainers (que el backend usa para levantar Postgres
  real en cada test, ver `docs/context/testing.md`) funciona ahí sin
  configuración adicional, es el mismo mecanismo que corre local.
- **Corrección sobre esta misma spec** (2026-08-27): al escribirla se dijo "no
  hay ningún workflow de CI hoy" — **estaba mal**, un `find` corrido contra una
  rama vieja no lo vio. Ya existe `.github/workflows/ci.yml` en `master`/
  `develop` (commit `deaf92a`, "Agregar CI con GitHub Actions"): un solo job
  (`test`), dispara en cualquier `push`/`pull_request`, corre `./mvnw clean
  verify` en `backend/` con JDK 21 (`actions/setup-java@v4`). **Esta fase no
  parte de cero, extiende ese workflow** — no reemplazarlo, sumarle lo que
  falta:
  - Job de **frontend** (no existe).
  - **Cache** de dependencias (ni maven ni npm cache están configurados hoy).
  - El backend corre `clean verify` sin `JWT_SECRET` seteada explícitamente en
    el workflow — confirmar que no falla (puede que Testcontainers/el perfil
    de test no la necesiten, pero verificar antes de asumir que ya "andaba
    bien" solo porque el job existe).
- Comandos reales a correr (ya verificados en este proyecto, no inventados):
  `./mvnw test` (backend, necesita Docker — Testcontainers), `npm run lint &&
  npm run build && npm run test` (frontend, `frontend/`).

## Decisiones tomadas

1. **Dos jobs separados** (`backend` y `frontend`) en el mismo workflow,
   corriendo en paralelo — no hay dependencia entre ellos, y si el backend
   tarda más (Testcontainers descarga la imagen de Postgres la primera vez),
   no bloquea el feedback del frontend.
2. **Se dispara en push a cualquier rama con PR abierto contra `develop` o
   `master`, y en push directo a esas dos** — mismo criterio que ya usa el
   repo para su flujo de ramas (`docs/context/workflow.md`: todo sale de
   `develop`, PRs contra `develop`).
3. **Cache de dependencias**: `actions/setup-java` con `cache: maven` y
   `actions/setup-node` con `cache: npm` — evita re-descargar el `.m2` y
   `node_modules` en cada corrida, acelera el CI sin agregar infra propia.
4. **No se agrega un paso de deploy en esta fase** — CI (verificar que
   compila y los tests pasan) se separa de CD (desplegar). CD depende de que
   exista un ambiente de destino real (ver Fase 1 de esta épica, Docker) y de
   una decisión de a dónde se despliega — no se inventa un destino.
5. **El job de backend no depende de que exista el Dockerfile de la Fase 1**
   — corre `./mvnw test` directo (Testcontainers arma su propio Postgres
   descartable), no usa el `docker-compose.yml` del repo para esto. Las dos
   fases de esta épica son independientes entre sí, se pueden hacer en
   cualquier orden.

## Alcance

- Editar `.github/workflows/ci.yml` existente (no crear uno nuevo):
  - Renombrar el job `test` actual a `backend`, agregarle `cache: maven` a su
    `setup-java`.
  - Agregar job `frontend`: checkout → `setup-node` (versión LTS actual,
    cache npm, working-directory `frontend/`) → `npm ci` → `npm run lint` →
    `npm run build` → `npm run test`.
- Badge de estado del workflow en el README del repo (opcional pero barato,
  da visibilidad inmediata de si `develop` está roto) — revisar primero si el
  README ya tiene uno antes de asumir que no.

**Explícitamente fuera de esta fase:**
- Deploy/CD automático — ver decisión 4.
- Publicar reportes de cobertura a un servicio externo (Codecov y similares)
  — se evalúa si hace falta más adelante, no es parte de esta fase.
- Corridas programadas (cron) — el trigger es solo push/PR.

## Verificación

- Abrir un PR de prueba (o revisar uno ya abierto) y confirmar que ambos jobs
  corren y terminan en verde, con los mismos resultados que correr los
  comandos en local (177 tests backend, 11 frontend).
- Romper algo a propósito en una rama de prueba (ej. un test que falle) y
  confirmar que el job correspondiente falla y el PR lo marca en rojo — no
  alcanza con que "corra", tiene que bloquear de verdad.
- Confirmar tiempo total de la corrida (referencia para no sorprenderse
  después si empieza a crecer mucho con más tests).
