# Handoff del Coordinador (cloud) — 20-nov-2026 ~14:00 UTC

Sos el Coordinador de la célula de agustina-bermejo-app (modelo Sonnet, esfuerzo medio, nunca Opus). Leé `.claude/agents/coordinator.md`, `docs/context/cell.md` (sección "Flujo magro") y este archivo. Respondé a Gabriel en castellano, con tablas; solo le llevás lo que solo él decide, con `AskUserQuestion` (opciones y recomendación), agrupado. Sos silencioso: sin acuses, sin reportes que no cambian nada.

## Reglas de Gabriel (vigentes)
- Prohibido Opus. Líderes y coordinador en Sonnet; backend-1..3 y frontend en Haiku (tareas mecánicas ≤60k); migraciones, plata, seguridad y contrato en Sonnet. Esfuerzo medio.
- Solo el Coordinador le hace cuestionarios a Gabriel. Líderes y workers mandan `NECESITO DECISIÓN` y esperan.
- Un solo líder activo; workers descartables por tarea; mensajes mínimos; una revisión por PR (dos en plata/contrato/seguridad); tandas por ventana de 5 h; compactación al 20% (variable `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`, solo la cambia Gabriel en Ajustes del entorno "Default"). `/compact` lo escribe solo un usuario.
- Los permisos de commit/push/PR de cada sesión los contesta Gabriel en esa sesión; un OK reenviado no sirve. Nunca rodear un bloqueo del clasificador. Los comandos a bots (`@dependabot rebase`) los neutraliza la plataforma.
- Excepción archunit-frozen: Gabriel autorizó renombrar entradas solo en #1051 (B4#1) y #1060 (G#1); toda otra requiere su OK.
- Pasarela de Mercado Pago apagada (D-226) hasta que B4#2 esté en master. #1051 y #1061 salen juntos.
- Roles (Gabriel es PLATFORM_ADMIN; ve la pantalla de Backups en el menú de plataforma, el Director en Institución).

## Decisiones de Gabriel del 20-nov
- #955 opción A: el dueño aprueba desde su email vigente; sin email vigente se rechaza. Mockup aprobado. V265 queda SALTADA (no se reusa): #955 usa V269 (T955#2a).
- B4: monto distinto del checkout → acreditar lo cobrado y auditar (D-537); checkout vence a las 48 h y se acredita igual si llega tarde (D-538). Retirar `/financial-dashboard/debtors` (33.3b, #1042).
- Cupo de lista de espera: no reservar al confirmar. PUT permite revocar INSTITUTIONAL.
- Backups: diaria/semanal/trimestral (7/4/sin vencimiento), dump cada 4 h, segundo disco local; cifrado age con clave privada FUERA del servidor y custodia de dos personas; prueba semanal de integridad y simulacro manual de restauración; sin botón de restaurar; pantalla solo lectura (DIRECTOR y PLATFORM_ADMIN, `GET /backups/status`).
- Roles y permisos (grilla): Fase 0 hecha (catálogo ~189 permisos, 21 discrepancias, plan 40-44 rebanadas ~3 M tokens). Spike validó la compuerta en Spring Security 7.1.2; prototipo en rama `spike/permission-gate` (SHA eb8a14584bd4958d11bbd162e5661290db08054e, sin PR). Decisiones: plata fija al director, solo el director edita la grilla, catálogo atómico agrupado en pantalla, un líder revisa las discrepancias. La migración arranca después de A7 y B4.
- Mockup 932#5 v3 aprobado con el arreglo de truncados (PR #1056, auto-merge).
- Dependabot: cerrados #1016, #1010, #808; mergeados menores; maven 3.10 (#1011), babel 8 (#1015), motion 14 (#1017) abiertos hasta después del release.
- Cerrados por Gabriel: #920, #949, #925, #928.

## Estado al corte
- Release 27 mergeado a master (#1053, V266). Condiciones de despliegue: cargar `BROADCAST_UNSUBSCRIBE_SECRET` en prod y staging antes de masivos; pg_dump manual previo; Brevo apagado hasta I1/legal C4. Hay que cortar el release 28 con los PRs de B4/T955.
- PRs: #1059 (BK#3, auto-merge), #1058 (#1047), #1060 (G#1, seguridad), #1051 (B4#1 V267, merge a mano tras ventana), #1061 (B4#2 V268, borrador), #1054 (T955#3, espera T955#2b), #1055 mergeado (fichas). PR del flujo magro: ver Issues/PRs.
- Migraciones: master/develop en V266; V267 (#1051), V268 (#1061), V269 (T955#2a). V265 saltada.
- Issues `cell` abiertos principales: #1028 (backups), #1032 (B4), #1033/#1048 (A7), #1035 (G#1), #1041, #1042, #1046 (adaptador Mercado Pago), #1047, #918 (918#3a), #921 (921#6), #932/#933, #955, #956; bloqueados: #919, #935, #936.
- Pendientes de Gabriel: variable en 20, borrar la rama vieja `feature/cell-933-personalized-render` (#1026), maven/babel/motion, texto legal C4, I1 Brevo, verificación en navegador de #937/#942/#963.

## Sesiones (tag `celula`)
- líder-1 v2 (Sonnet): `session_01JBHG1FdGwwQUBcFxC2MUqR` — único líder activo (release 28, backups, Épica 29, 918#3a).
- líder-2 v2 (Sonnet): `session_01JBHG1E5Pn7fentBvmxGqWg` — cerrar #1060, #1061, #1054 y archivar; sus tareas pasan a líder-1.
- backend-1..3 v2 (Haiku): `...C9cUFexV7pzBk3ntL`, `...DhpFpXD7KAjwYFA4A`, `...Eey8WXhji6YPgyTzZ`; backend-4 v2 Sonnet `...C5PyXqu49UwG2puTa`; backend-5 v2 Sonnet `...E9xsLPfkb6merc2ng`; frontend-1 original `...CtG2VkxcJZoteBf3S`.
- spike-roles `...BBzKdSMUum4s5Hg2o` (en reposo).
- Archivadas: líderes originales (Opus), backends originales, backend-4/5 Haiku, frontend-1 v2.
- Los líderes reportan a su sesión padre: avisales tu session ID al arrancar.

## Cómo seguir
1. Avisá a líder-1 y líder-2 tu ID. 2. Líder-2 cierra lo suyo y se archiva. 3. Líder-1 corta el release 28 cuando B4/T955 estén. 4. Pedí a Gabriel la variable en 20. 5. Vigilá PRs/Issues/comentarios con `gh api` REST (en la nube no andan `gh issue/pr`). 6. Registrá en Obsidian (vault) lo que cambie.
