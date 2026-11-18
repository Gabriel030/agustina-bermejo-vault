# Plan de documentación y manual de usuario (31-oct)

Alcance: (a) resucitar la documentación, (b) Documento de Información Técnica (DIT), (c) Manual de Usuario por rol. Análisis solo lectura sobre la rama `refactor/o5a-announcement-uses-evaluation-api` (31-oct-2026). Todo lo marcado "verificado" salió del código/repo en esta fecha.

> **Decisión de Gabriel (31-oct-2026):** el manual de usuario espera a que termine el plan de cobertura de casos de uso; el mapeo de capacidades y flujos empieza ya; el manual se estructura por rol + flujos + anexo de notificaciones y permisos. Mapeo: [[Mapa de capacidades por rol y flujos transversales (31-oct-2026)]] (matriz de capacidades, flujos con aprobación, notificaciones, journeys, configuración inicial y propuesta de estructura).

## 1. Auditoría de lo existente

| Documento | Última modif. | Estado | Evidencia |
|---|---|---|---|
| `README.md` raíz | 2026-10-10 (contenido de antes) | **Desactualizado y con links rotos** | Dice "React 18" y "TypeScript"; el front usa React `^19.1.1` (`frontend/package.json`) y no hay `typescript`. Dice "MySQL/PostgreSQL" (el stack es Postgres + Flyway). Las imágenes `backend/src/main/java/com/red_escuela/backend/repository/der/DDL-v2.png` y `DER.png` no existen (el dir `repository/der` solo tiene `DDL-v2.png`; verificado con `ls`). Instrucciones de instalación con `mvn spring-boot:run` (el repo usa `./mvnw`), sin docker-compose, sin CI, sin links a `docs/`. "Novedades de esta versión" es un changelog viejo. Reescribir completo |
| `CLAUDE.md` | vigente | **Vigente** (índice) | Es índice para agentes, no documentación para humanos; no sirve como doc técnica |
| `docs/DDL-v2.png` | commit 2026-10-03 | **Desactualizado** | Desde esa fecha se agregaron 77 migraciones (`git log --since=2026-10-03 --diff-filter=A` sobre `db/migration`: desde V75 en adelante). Última migración real: **V161** (`V161__monthly_invoice_simulation_line_due_date.sql`, 146 archivos; el "V163" del encargo no existe todavía). Además `V160__drop_enrollment_payment_status` eliminó una columna que la imagen seguramente muestra. Es imagen binaria: no hay forma de detectar drift. Reemplazar por diagrama generado |
| `diagrama_entidades.puml` (raíz) | 2025-12-26 | **Desactualizado** | Anterior a todo el motor de facturación v2 (V75..V161). Borrar o regenerar |
| `docs/context/modules.md` | 2026-10-30 | **Parcialmente desactualizado** | Línea 100: "72 violaciones en `COUNT billing 72` de `modulith-baseline/enrollment.txt`"; el baseline real (`backend/src/test/resources/modulith-baseline/enrollment.txt`) dice `COUNT billing 65`. Hay además otros COUNT (academicstructure 2, attendance 2, identity 9). El texto "El puerto todavía no existe: se crea en V2-09" no se verificó, es candidato a revisar. Los números hardcodeados en prosa deberían sacarse y apuntar al archivo |
| `docs/context/frontend.md` | 2026-10-07 | **Desactualizado** | Línea 165: "`RUTAS_POR_ROL` en `AppRouter.jsx` mapea rol → `{Layout, paginas}`". Hoy es `ROLE_CONFIG` en `frontend/src/routes/roleConfig.js` + `FEATURE_ROUTES` por feature (`routes/featureRoutes.jsx`) y `AppRouter.jsx` solo las compone. Encabezado: "ejemplos ilustrativos... Épica 2 en adelante" (texto de la Fase 1) |
| `docs/context/backend.md` | 2026-10-30 | Vigente (reciente; 514 líneas, candidato a partir en dos) | No se auditó línea por línea |
| `docs/context/testing.md` | 2026-10-28 | Vigente con matices | Línea 62 dice "Playwright (propuesto)" y línea 30 "En uso (solo local)"; contradicción interna menor. `e2e/` existe con specs `smoke` y `flows` |
| `docs/context/workflow.md`, `debugging.md`, `components.md`, `test-users.md` | 22-30 oct | Vigentes (no auditados línea a línea) | `components.md` es un inventario manual: puede divergir de `frontend/src/components` |
| `docs/context/specs.md` | 2026-08-28 | **Posiblemente desactualizado** (el más viejo) | Apunta a la ubicación de specs en Obsidian; hay épicas 19-22 nuevas. Verificar |
| `docs/adr/` | 2026-10-30 | Vigente pero **incompleto** | Solo existe `0002-patron-de-modulos.md`. No hay 0001 (el README de adr lo numera a partir de 0002); decisiones importantes sin ADR: Outbox sin broker externo, VOs Money/Percentage, Recharts, venta por instituto, modo espejo de facturación |
| `docs/architecture/` (PlantUML + adoc, 12 módulos) | 2026-10-28 | **Vigente y generado** | Lo produce `ModuleDocumentationTest` (determinista, `-Dmodulith.docs.update=true`). Falta confirmar que un test falle si no está regenerado (hoy solo se escribe) |
| `docs/billing/policy-catalog.md` | 2026-10-30 | **Vigente y protegido** | Generado por `PolicyCatalogRenderer`, comparado por `PolicyCatalogTest` / `PolicyCatalogRendererTest`. Es el modelo a replicar |
| `docs/billing/decision-registry.md` | 2026-10-30 | Vigente | Copia del registro D-xxx de Obsidian; riesgo de doble fuente |
| `docs/billing/mutation-exclusions.md` | 2026-10-06 | A revisar | Anterior a varias olas de billing |
| `docs/testing/local-test-log.md` | 2026-10-15 | Bitácora (no es doc) | OK como registro |
| `contracts/openapi.json` | 2026-10-30 | **Vigente y protegido** | `OpenApiSnapshotTest` falla si el código cambia el spec sin regenerar + `oasdiff` en CI |
| Specs en Obsidian (Épicas 1-22) | variable | Vigentes como historial; **no son documentación**: describen intención y fases, no el sistema actual | Épicas 19 (consola de features) y 21 (certificados) siguen sin implementar (no hay pantalla de admin de plataforma en `frontend/src/routes`; verificado: ninguna ruta de plataforma en el snapshot) |
| Manual de usuario | - | **Faltante** | No existe nada |
| Doc técnica unificada (DIT) | - | **Faltante** | Información dispersa en `docs/context` (para agentes), ADR, architecture |
| Guía de despliegue / operación | - | **Faltante** | `docker-compose.yml`, `docker-compose.qa.yml`, Épica 6 y 17 tienen el material, no hay doc en repo |
| Modelo de datos legible | - | **Faltante** (la imagen está vieja) | |

Resumen: lo **generado y con test** (OpenAPI, architecture, policy-catalog) está sano; lo **escrito a mano con números o nombres** (README, frontend.md, modules.md, DDL) se pudrió. Patrón: toda cifra, ruta o lista que se pueda derivar del código tiene que generarse o validarse con un test.

## 2. Documento de Información Técnica (DIT)

Formato: markdown en `docs/technical/` (un archivo por capítulo + `index.md`), audiencia = desarrolladores nuevos y quien audite el sistema. Distinto de `docs/context/` (instrucciones para agentes, que quedan como están).

| Cap. | Contenido | Fuente | Automatizable |
|---|---|---|---|
| 1. Visión y alcance | Qué es, instituciones, roles, módulos opcionales | README nuevo, Épica 19, Documento maestro | No (manual, corto) |
| 2. Arquitectura de módulos y capas | 12 módulos, capas, dependencias permitidas | `docs/architecture/*`, `docs/context/modules.md`, ADR 0002 | **Sí**: `.puml`/`.adoc` ya generados; incluirlos por link/inline |
| 3. Patrón ADR 0002 | api/events/model, puertos, reglas congeladas (`archunit-frozen`) | `docs/adr/0002`, `backend.md`, memoria "patrón de módulos" | Parcial: tabla de violaciones congeladas desde `modulith-baseline/*.txt` |
| 4. Modelo de datos y migraciones | Tablas por módulo, tabla de migraciones, convenciones Flyway | `db/migration` (146 archivos) | **Sí**: DER generado (SchemaSpy o `tbls` contra Postgres Testcontainers tras migrar) + tabla `V#-nombre` generada del directorio |
| 5. Seguridad y autorización por rol | JWT, roles, matriz endpoint x rol | `backend/src/test/resources/security`, `@PreAuthorize`/config, `frontend/src/routes` | **Sí**: matriz desde OpenAPI + anotaciones; matriz front desde `routeTable` snapshot. Test: ambas matrices coinciden con el doc |
| 6. Eventos y procesos asíncronos | Eventos de módulos, Outbox, jobs programados | `events/` por módulo, `@Scheduled`, Épica 18, memoria infraestructura | **Sí**: listado de eventos/listeners y `@Scheduled` por reflexión o `ApplicationModules` |
| 7. Motor de facturación (alto nivel) | Cargos, cuotas, políticas, simulación, notas de crédito | `docs/billing/*`, `Resumen de facturación.md`, registro de decisiones | **Sí**: `policy-catalog.md` (ya); enlazar decision-registry en vez de copiarlo |
| 8. Observabilidad | Micrometer, Grafana, logs JSON, Sentry | Épica 17 (6 fases) | No; verificar propiedades reales |
| 9. CI y tests | Pirámide, herramientas, semáforo, PIT, gates | `docs/context/testing.md`, `workflow.md`, `.github/workflows/ci.yml` | Parcial: lista de jobs desde el YAML |
| 10. Despliegue por instituto | Infra separada por instituto, un código, módulos add-on | Épica 19, `docker-compose*.yml`, Épica 6 | Parcial; **depende de decisión de Gabriel** (hoy 19C sin implementar) |
| 11. Cómo agregar un módulo/feature | Receta paso a paso | `backend.md`, `frontend.md`, ADR 0002, skill spec-writing | No (manual, con checklist) |
| Anexos | API (OpenAPI renderizado con Redoc/Scalar), glosario de dominio, índice de ADR | `contracts/openapi.json` | **Sí** |

Cómo detectar desactualización (todo como test que falla en CI, siguiendo `PolicyCatalogTest`):
1. `ModuleDocumentationTest`: modo "verify" (comparar con lo versionado) además del modo update.
2. Test de `docs/technical/` generados: `MigrationTableDocTest` (tabla vs directorio), `EventCatalogDocTest`, `AuthorizationMatrixDocTest`. Mismo patrón render + comparar + `-D...update=true`.
3. DER: generar en CI y comparar hash del esquema (o publicar como artefacto, sin versionar el PNG).
4. Test de links: enlaces relativos y rutas `archivo:línea` de los docs apuntan a archivos existentes (script simple con `markdown-link-check` o JUnit propio).
5. Prohibir números a mano en prosa: regla de revisión + `grep` en CI para `COUNT \w+ \d+` en `docs/`.
6. Cada doc escrito a mano lleva cabecera `Verificado contra commit <sha> — <fecha>`; un job semanal avisa los de más de 60 días.

## 3. Manual de Usuario por rol

Estado: **diferido** hasta cerrar el plan de cobertura de casos de uso. Estructura decidida: capítulo por rol + capítulo de flujos transversales + anexo de notificaciones y permisos generado del código (ver [[Mapa de capacidades por rol y flujos transversales (31-oct-2026)]], sección 6).

Fuente de verdad de pantallas: snapshot `frontend/src/routes/__snapshots__/routeTable.test.jsx.snap` (ya fuerza que ruta/rol/página no cambien sin actualizar). Layouts y orden de menú: `frontend/src/routes/roleConfig.js`.

Advertencia verificada: en `ROLE_CONFIG` hay páginas sin implementar que hoy caen en `Placeholder`: alumno `mis-cursos` y `opciones`; docente `inicio`; preceptor `inicio` y `periodos`; administrativo `inicio` y `constancias`; director `inicio`. **No documentarlas** hasta que existan (o marcarlas "próximamente").

Rutas comunes (cualquier usuario autenticado): `/login`, `/olvide-mi-contrasena`, `/registrarse` (autoalta), `/verificar-email`, `/perfil`, `/catalogo` (+ detalle e inscripción a carrera/curso), `/mis-solicitudes` y detalle, `/no-autorizado`.

**Alumno** (`/alumno`): iniciar sesión / recuperar contraseña; registrarse y verificar email; ver catálogo e inscribirme a carrera o curso; Mis carreras y detalle de materia; Pagos (listado, detalle por carrera/curso, pagar online, pagar por transferencia, selección de cuotas, estado del pago, notas de crédito); mi perfil; mis solicitudes. Facturación: todo el bloque Pagos depende del módulo de facturación.

**Docente** (`/docente`): mis comisiones y detalle de comisión; tomar asistencia; avisos de comisión (crear y editar). Sin módulo opcional.

**Preceptor** (`/preceptor`): padrón y legajo de alumnos, alta de alumno; oferta académica (carreras, cursos, calendario, nuevo ciclo); mesas de examen; solicitudes de asistencia.

**Administrativo** (`/administrativo`): padrón y legajo, alta de alumno; personal y legajo; gestión académica (materias, carreras, cursos con wizard); solicitudes de asistencia; aprobaciones de facturación. Facturación (módulo opcional): facturación, cargar comprobante, notas de crédito, descuentos, reembolsos, corridas de facturación, emisión mensual, recordatorios de pago (+ mails simulados), financiero.

**Director** (`/director`): padrón y legajo; personal; aprobaciones (egresos, excepciones, configuración de evaluación, y de facturación); revisión de gestión académica y de configuración de comisión; esquemas de evaluación; años lectivos (financiero). Facturación (opcional): descuentos, corridas, emisión mensual, recordatorios, financiero, facturación.

**Administrador de plataforma**: hoy **no existe pantalla** (la consola de switches por instituto es la Épica 19C-4, sin implementar). Su capítulo del manual debe ser "Guía de operación" (cómo activar/apagar módulos) y se escribe cuando 19C esté; antes solo un stub.

Estructura del manual (`docs/manual/`): `00-introduccion` (qué es, roles, cómo ingresar), `01-glosario` (comisión, cursada, mesa, legajo, cuota, nota de crédito, etc., sacado del dominio), un archivo por rol con tareas "Cómo hago para...", `99-modulos-opcionales` (qué cambia si el instituto no contrata facturación). Cada tarea: objetivo, pasos numerados, captura, errores comunes. Los bloques de facturación llevan un aviso fijo "Requiere el módulo de Facturación".

Capturas: ya hay Playwright (`e2e/`, `playwright.config.js`, `scripts/system-tests.sh`, solo local con semáforo). Propuesta: `e2e/specs/manual/*.spec.js` que, por rol, inicia sesión con usuarios demo (`docs/context/test-users.md`, perfil `local,demo`) y guarda PNG en `docs/manual/img/<rol>/<tarea>.png`; así las capturas se regeneran con un comando cuando cambian las pantallas. Viewport fijo, tema claro, datos demo deterministas.

Formato: markdown en repo → HTML estático (mkdocs o mdBook) y PDF (pandoc o la impresión del HTML). Idioma castellano rioplatense, tuteo/voseo coherente con la UI, términos exactamente como se ven en pantalla (los enums ya están traducidos en el front).

Detección de drift: test que lee el snapshot de rutas y exige que cada ruta de rol esté cubierta por una sección del manual (o en lista de exclusiones explícita); capturas con fecha de generación.

## 4. Plan en olas (paquetes ≤120k plataforma ≈ 55k cuenta; Sonnet salvo indicado)

**Ola 0 (decisiones, sin agentes)**: ver sección 5. Bloquea todo menos A1 y A2.

**Ola 1 (paralelizable, 4 paquetes, ya se puede empezar)**
- A1 Higiene de README + docs/context: reescribir `README.md` (stack real, arranque con `./mvnw` + docker-compose, links a docs), corregir `frontend.md:165` y `modules.md:100`, retirar/regenerar `diagrama_entidades.puml`, arreglar links rotos. Escribe el agente; revisión rápida.
- A2 Generadores y gates del DIT (Java): `MigrationTableDocTest`, `ModuleDocumentationTest` en modo verify, DER generado (SchemaSpy/tbls), `EventCatalogDocTest`. Es el paquete más pesado: partir en A2a (migraciones+DER) y A2b (eventos+verify).
- A3 Matriz de autorización generada (back OpenAPI+seguridad, front snapshot) y test de coherencia.
- A4 ADRs faltantes: Outbox/sin broker, VOs Money/Percentage, venta por instituto, modo espejo (a partir de memorias y Épicas; las decisiones ya están tomadas).

**Ola 2 (redacción del DIT, 3 paquetes)**: D1 caps. 1-4, D2 caps. 5-7, D3 caps. 8-11 + anexos (OpenAPI renderizado). Dependen de Ola 1 solo para las partes generadas.

**Ola 3 (manual, depende de pantallas estables)**: M0 infraestructura (specs Playwright de capturas + glosario + esqueleto mkdocs + test de cobertura de rutas); M1 Alumno; M2 Docente + Preceptor; M3 Administrativo; M4 Director; M5 módulos opcionales + admin de plataforma (cuando exista 19C-4). Cada rol ≈ 1 paquete; M1-M4 en paralelo respetando el tope de 3 slots de Maven (el manual no usa Maven; sí Playwright/Docker, ojo carga de máquina).

**Ola 4**: revisión de coherencia (1 agente lector que siga el manual con la app demo), build HTML/PDF, publicación.

Total estimado: 4 olas con 5 + 3 + 6 + 1 = ~15 paquetes (~1.5M plataforma ≈ 700k de cuenta). Camino mínimo si hay que priorizar: A1 + A2a + D1-D3 (DIT mínimo viable en 2 olas).

Dependencias: DIT empieza ya (Ola 1). Manual M1-M4 espera a que las pantallas estén estables; riesgo concreto: Épica 3/8 de billing siguen cambiando y hay Placeholders; redactar roles sin billing primero y dejar billing para el final. Capturas requieren el entorno demo (rama `demo/seed-data`, Postgres 5433) funcionando.

## 5. Decisiones que necesito de Gabriel
1. Idioma del DIT: castellano completo (lo vigente en Obsidian) o inglés técnico para el DIT y castellano solo para el manual.
2. Audiencia del DIT: ¿devs del equipo, auditor externo del instituto/comprador, o ambos (afecta cuánto detalle de seguridad y despliegue)?
3. Dónde vive: manual y DIT en el repo (`docs/manual`, `docs/technical`, versionados y con tests) vs en el vault. Recomendación: repo (para que los tests detecten drift), y el vault solo guarda este plan y las specs.
4. Formato de salida: HTML estático (mkdocs/mdBook) + PDF; ¿también .docx para entregar a institutos?
5. Dónde se publica: GitHub Pages (el repo es público: ¿es aceptable publicar el DIT?), o entregable privado por instituto.
6. Manual: ¿una versión general con avisos de módulo opcional o una versión por instituto (con/sin facturación)?
7. ¿Se espera el manual del Administrador de plataforma ahora (requiere 19C-4 implementada) o se difiere?
8. ¿Se borran `diagrama_entidades.puml` y `docs/DDL-v2.png` (reemplazados por el DER generado)?
9. Presupuesto: ¿se permite esta ola junto a la Épica 18 o se pausa hasta cerrar la ronda actual (regla de ahorro de tokens)?
