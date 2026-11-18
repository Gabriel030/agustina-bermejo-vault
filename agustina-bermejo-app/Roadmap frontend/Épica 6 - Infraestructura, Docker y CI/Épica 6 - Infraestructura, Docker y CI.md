---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: completada (100 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 6 — Infraestructura, Docker y CI

Todo lo que hace que el proyecto sea fácil de correr en cualquier lado (no solo
en la máquina de desarrollo) y que cada cambio se verifique solo, sin depender
de que alguien corra los tests a mano antes de mergear. Es transversal — no
pertenece a ningún rol ni pantalla, y no bloquea ni depende de ninguna otra
épica de producto.

## Fases de esta épica

1. 🔲 **[[Spec - Dockerizar backend y frontend]]** — `Dockerfile` multi-stage
   para cada uno, extiende el `docker-compose.yml` existente (hoy solo tiene
   Postgres). Deja el proyecto listo para desplegarse en cualquier lado sin
   tocar código, ya que toda la config sensible (`JWT_SECRET`, DB, CORS) ya
   está externalizada por variable de entorno.
2. 🔲 **[[Spec - CI en GitHub Actions]]** — workflow con dos jobs en paralelo
   (backend/frontend) que corren la suite real de tests en cada PR/push. El
   repo es público, así que no hay límite de minutos gratis. No depende de la
   Fase 1 — Testcontainers arma su propio Postgres, no usa el compose del
   repo.

## Por qué son independientes entre sí

A diferencia de otras épicas de este roadmap, estas dos fases **no tienen
orden obligatorio** — se puede hacer CI sin Docker (Fase 2 sola) o Docker sin
CI (Fase 1 sola). Se agrupan en la misma épica porque las dos son
"infraestructura que no es una pantalla", no porque una dependa de la otra.

## Próximos pasos

Sin prioridad fija — se toma la que el usuario pida primero. Ninguna de las
dos bloquea el resto del roadmap de producto (Épicas 1 a 5).
