---
proyecto: agustina-bermejo-app
tipo: spec funcional y técnica
estado: diseño aprobado por Gabriel el 21-nov-2026; plan técnico del líder pendiente (cell-plan)
fecha: 2026-11-21
issue: "#1108"
---

# Spec: Roles y permisos: grilla de permisos configurable por el Director

La fuente viva es el Issue de GitHub (cuerpo y comentarios). Esta nota es la versión ordenada para el vault.

Mockup aprobado: (la pantalla de la grilla se diseña después de G2)

## Qué (Roles y permisos: grilla de permisos configurable por el Director)
## Decisiones de Gabriel (vigentes)
- **Las acciones de plata quedan fijas al Director**: no se pueden delegar desde la grilla.
- **Solo el Director edita la grilla.** Otros roles, solo lectura si corresponde.
- **Catálogo atómico agrupado en pantalla**: ~189 permisos relevados en una Fase 0 (catálogo, 21 discrepancias entre la intención y el código, y un plan de 40 a 44 rebanadas de unos 3 millones de tokens en total). Los permisos son atómicos (una acción concreta) y la pantalla los agrupa por módulo.
- **Un líder revisa las discrepancias** relevadas en la Fase 0 antes de migrar cada módulo.
- La migración arranca **después de A7 y B4**: ya están hechas (A7 #1033 y B4 #1032 cerradas el 20-nov).
- Pasarela de Mercado Pago apagada (D-226) y Brevo apagado: no tocar su comportamiento.

## Punto de partida técnico
- **Spike validado**: rama `spike/permission-gate` (SHA `eb8a14584bd4958d11bbd162e5661290db08054e`, sin PR; el ejemplo de `AuditLogController` del spike hay que revertirlo antes de cualquier PR real) probó la compuerta de permisos en Spring Security 7.1.2. Leé esa rama.
- La Fase 0 (catálogo y discrepancias) NO está en el repo: buscá sus documentos en esa rama o regeneralos desde el código (`@PreAuthorize`, la matriz de ownership de #1033/#1045/#1068, `PolicyCatalogTest`, `docs/api/`); si falta algo, NECESITO DECISIÓN.
- Los documentos nuevos del bloque de constancias (#1083, #1103, #1104, #1106, Firmantes) ya definen permisos propios por rol; el catálogo debe incluirlos desde el comienzo.

## Pedido al líder (planificación, sin lanzar workers)
Planificá con `cell-plan` solo las **primeras rebanadas** de la migración (3 a 5, ≤100k cada una): (1) contrato y modelo (tabla de permisos y de asignación rol-permiso, siembra por defecto equivalente a los permisos actuales, la compuerta basada en el spike); (2) el primer módulo piloto de bajo riesgo para migrar de punta a punta; (3) pantalla de la grilla (necesita mockup: te aviso cuando lo pida a diseño). Cada rebanada con sabotaje: cambiar un permiso en la grilla debe cambiar el acceso, y los permisos de plata fijos no deben ser editables. Migraciones: siguiente número libre sobre develop y master. Revisión de seguridad dos veces (plata/permisos). Incluí un plan de rollback y un modo de comparación (el sistema nuevo decide igual que el viejo antes de pasar a reemplazarlo). Respondeme PLANIFICADO #<este Issue> con el plan completo de la migración (orden de módulos, tamaño total y riesgos); no lances workers hasta mi OK. Si encontrás que el alcance real es mayor al estimado (3M tokens), NECESITO DECISIÓN.
