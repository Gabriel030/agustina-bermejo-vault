---
proyecto: agustina-bermejo-app
tipo: spec de ejecución (auditoría, solo lectura)
fecha: 2026-11-05
---

# 27-A Lotes L4-L6

## 0. Hallazgo previo: no hay nada que implementar todavía
- L4, L5 y L6 de la Épica 27 son lotes de AUDITORÍA y están todos en "pendiente" (Épica 27, inventario §4.6-4.9 y tabla de lotes §5). No existen notas `DI-xx`, `AD-04..09`, `PL-xx`, `P-02/05/07`, `AD-03`, `T-01/T-02` en `Épica 27.../Auditorías/` (solo hay AL, DO, P-03/04/06, PR-01..06, 08, 09, 10).
- La Épica 28 solo consolida L1 (§3.8), L2 (§3.9) y L3 (§3.10). No hay IDs de backlog para estas pantallas, así que no hay clases, migraciones, endpoints ni tests que especificar sin inventarlos. Escribirlos sería especulación.
- Lo que sí se puede entregar: paquetes de auditoría ejecutables, con inventario verificado contra `origin/develop` (4-nov, HEAD `7711e138`), más los ítems ya existentes en la Épica 28 que tocan estas pantallas, para deduplicar.
- Por eso las secciones "código esqueleto, SQL, CSV, error-catalog" del formato pedido NO aplican a estos paquetes (producen notas Markdown, no código). Se reemplazan por el esqueleto de la nota. Cuando cada lote cierre, se escribe la spec de implementación de sus ítems (spec 27-A bis).

## 1. Correcciones al inventario (verificado con `git ls-tree origin/develop`)
| Fila | Inventario dice | Realidad en develop |
|---|---|---|
| PL-01 | "no está en este worktree" | Backend: `backend/src/main/java/com/red_escuela/backend/platform/controller/ModulesController.java`. Front: no hay página de módulos en `frontend/src/features/platform/` (solo `PrimerDirector.jsx`, `routes.jsx`, hooks `useFirstDirectorStatus.js`, `useProvisionFirstDirector.js`). Auditar como "pantalla inexistente con mockup aprobado `Plataforma · Módulos`". |
| PL-02 | "no está en este worktree" | Existe: `frontend/src/features/platform/pages/PrimerDirector.jsx` (+ test), backend `platform/domain/FirstDirectorProvisioning*.java`, `platform/dto/FirstDirector*Response.java`, `identity/api/FirstDirectorStatusFinder.java`. |
| DI-04 | `DirectorAprobacionesConfigEvaluacion.jsx` | Existe; no tiene `.test.jsx` (hueco de tests). Tampoco tienen test: `DirectorAprobacionesEgresos.jsx`, `CursoDetalle.jsx`, `CursoEditarDatos.jsx`. |
| T-02 | `features/notifications` sin rutas | Hay `features/notifications/routes.jsx`, `components/NotificationBell.jsx`, `hooks/useNotifications.js`. Revisar qué expone `routes.jsx`. |
| T-01 | `layouts/*Layout.jsx` | Existen `AdministrativoLayout`, `AlumnoLayout`, `AutoservicioLayout`, `DirectorLayout` (+ tests de Administrativo y Director). Falta layout de Preceptor/Docente: verificar si usan otro. |
Todos los demás archivos del inventario L4 y L5 (DI-01..08, AD-04..09) y P-02/05/07 existen.

## 2. Ítems de la Épica 28 que ya tocan pantallas de L4-L6 (no re-auditar, referenciar)
- I-01 Inicio del Director (bandeja "Requiere tu aprobación" sobre los 3 listados de aprobaciones): cubre el hub DI-01 en parte (Épica 28 §3.2).
- OFB-05 Aviso al preceptor/Director al aprobar o enviar un ciclo (D-L3-11).
- B-02 `GET /public/modules` y B-03 `GET /me/modules` para el menú (Épica 28 §3.6, depende de T-01 y Épica 19): L6/T-01 y PL-01 deben partir de ahí.
- N-09 Esquema de evaluación al armar la comisión (tensión de modelo): L4/DI-06 y DI-05 deben partir de esa decisión, no reabrirla.
- MC-07 / LEG-09 / D-L1-08 (constancias): L6/AD-03 depende de Épicas 21 y 23.
- MS-08 contador de pendientes en el menú: T-01.
- Q-05 errores por código: aplicar como criterio transversal a todas las pantallas auditadas.
- V-07 preferencias de notificación: T-02 y Opciones.
- Modalidad (Épica 28 §3.7 MD-01/02, TM-xx): L5 completo (AD-05..09) debe marcar qué cambia con `teachingMode`, sin auditar dos veces.

## 3. Paquetes

Todos: solo lectura. No Maven, no tests, no UI salvo que se aclare. Base `origin/develop` (hacer `git fetch` y leer con `git show origin/develop:<ruta>`). Tope duro 90k tokens por pantalla (≈45k por ángulo). Resumen de retorno del agente: máx. 6 líneas. Modelo sugerido: Sonnet; Haiku no (hay que leer controllers y contrastar).

### Esquema común de cada paquete (se repite, no se re-explica)
**(1) Objetivo y terminado.** Producir `<ID> <Nombre> - A backend.md` y `- B producto.md` en `Roadmap frontend/Épica 27 - Auditoría de pantallas (descubrimiento)/Auditorías/`, con la tabla de ítems del §2 de la Épica 27 (columnas: #, Qué, Archivo:línea, Valor, Backend, Esfuerzo, Riesgo, Dependencias), cierre con Top 3, huecos de backend y "No verificado". Terminado = cada ítem con archivo:línea leído, ítems fusionados en la Épica 28 (sección nueva §3.11 L4, §3.12 L5, §3.13 L6, con IDs prefijados, p. ej. `APR-xx`, `CAT-xx`, `PLT-xx`), fila del inventario cambiada a "auditada" con enlaces, decisiones nuevas en §6 como `D-L4-xx`.
**(2) Prerrequisitos.** Ninguno de código. Sin migraciones (no se toca código). Último número de migración: no aplica.
**(3) Pasos.**
 1. `git fetch` y listar el archivo de la pantalla y sus hooks: `git ls-tree -r --name-only origin/develop frontend/src/features/<feature>`.
 2. Ángulo A: leer controllers/DTOs del módulo y `contracts/openapi.json`; listar endpoints, filtros, campos y códigos de error que el front no consume (grep del path del endpoint en `frontend/src`).
 3. Ángulo B: formular "qué necesita resolver el rol aquí", contrastar con 25.D (Épica 25) y marcar Listo/Parcial/Falta por mejora.
 4. Escribir las dos notas con el formato de ítem; cada ítem lleva fuente `[<ID>-A#]`/`[<ID>-B#]`.
 5. Deduplicar contra la tabla de la Épica 28 (reusar ID existente de §2 de este doc cuando aplique).
 6. Actualizar fila del inventario en la Épica 27 y la tabla de lotes.
**(4) Tests.** No hay tests. Verificación de la nota: re-abrir 3 citas archivo:línea al azar y confirmar que coinciden.
**(5) Comandos de verificación.** `git -C "/Users/gabriel/Documentos No SYNC/proyectos/agustina-bermejo-app" grep -n "<endpoint>" origin/develop -- frontend/src` (cero resultados = el front no lo usa); `ls` de la carpeta de Auditorías.
**(6) Archivos que toca.** Solo notas Obsidian: las dos de la pantalla + Épica 27 (inventario) + Épica 28 (backlog y decisiones). Conflicto entre paquetes: los dos últimos archivos son compartidos, por eso las actualizaciones de Épica 27/28 las hace el orquestador al recibir cada resumen (los agentes devuelven filas listas para pegar en vez de editar).
**(7) Trampas.** El inventario de la Épica 27 tuvo errores (ver §1); verificar existencia del archivo antes de citar. `AdministrativoSolicitudesAsistencia.jsx` ya se demostró inexistente. Ítems de facturación: marcar "módulo pausado". Identificadores en inglés al proponer nombres de endpoints nuevos. Dirección B (Épica 26) reemplaza Vidrio Líquido: no proponer cambios visuales aquí.

### Lote L4 (Director: aprobaciones y evaluación) ~600k
Paralelismo: P-L4-1..P-L4-4 son independientes entre sí; máx. 2 agentes simultáneos.
| Paquete | Pantallas | Archivos de código a leer (develop) | Módulos backend | Tokens | Depende de |
|---|---|---|---|---|---|
| P-L4-1 | DI-01 Hub de aprobaciones | `features/workspace/pages/DirectorAprobaciones.jsx` | enrollment, graduation, billing (3 listados con filtro `status`) | 90k | cruzar con I-01 |
| P-L4-2 | DI-02 Excepciones lista+detalle | `features/enrollment/pages/DirectorAprobacionesExcepciones.jsx`, `DirectorExcepcionDetalle.jsx` | enrollment | 90k (detalle a la mitad: 70k) | P-L4-1 |
| P-L4-3 | DI-03 Egresos lista+detalle | `features/graduation/pages/DirectorAprobacionesEgresos.jsx`, `DirectorEgresoDetalle.jsx` | graduation | 70k | - |
| P-L4-4 | DI-04 + DI-05 Config de evaluación (lista + revisión) | `features/evaluation/pages/DirectorAprobacionesConfigEvaluacion.jsx`, `DirectorRevisarConfiguracion.jsx` | evaluation | 120k: DIVIDIR: DI-04 (60k) y DI-05 (60k) | N-09 |
| P-L4-5 | DI-06 Esquemas de evaluación | `features/evaluation/pages/DirectorEsquemasEvaluacion.jsx` | evaluation | 90k | N-09 (tensión de modelo) |
| P-L4-6 | DI-07 Revisión de materias | `features/academic-structure/pages/DirectorSubjectReview.jsx` | academic-structure | 90k | P-L5-1 (comparten módulo) |
| P-L4-7 | DI-08 Años lectivos | `features/academic-structure/pages/DirectorAniosLectivos.jsx` | academic-structure/billing | 70k | PER (períodos y feriados, D-L3-15) |
Específico a verificar: qué pasa con estados vacíos y rechazo con motivo, qué filtros de `status` expone cada listado, qué notificación recibe el solicitante al aprobar o rechazar (cruce con OFB-05), y si el Director puede delegar o deshacer una aprobación.

### Lote L5 (Administrativo: gestión académica) ~480k
Fuerte solape con Modalidad (Plan de implementación - Modalidad de cursada). Auditar sobre develop y marcar `[MOD]` en los ítems que cambian con `teachingMode`.
| Paquete | Pantallas | Archivos de código | Tokens |
|---|---|---|---|
| P-L5-1 | AD-04 lista de materias + AD-05 wizard materia | `AdministrativoSubjects.jsx`, `AdministrativoSubjectWizard.jsx` | 120k: dividir en 60k + 60k |
| P-L5-2 | AD-06 wizard de carrera + AD-07 detalle/edición | `CarreraWizard.jsx`, `CarreraDetalle.jsx`, `CarreraEditarDatos.jsx` | 160k: dividir (wizard 80k, detalle+edición 80k) |
| P-L5-3 | AD-08 wizard de curso + AD-09 detalle/edición | `CursoWizard.jsx`, `CursoDetalle.jsx`, `CursoEditarDatos.jsx` | 140k: dividir; reusar hallazgos de P-L5-2 (detalle de carrera/curso se unifica, D-L3-14) |
Directorio de código: `frontend/src/features/academic-structure/pages/`. Específico: el flujo de aprobación del Director de una materia (DI-07) empieza en AD-05; el estado "pendiente de aprobación" debe leerse con ambos paquetes coordinados (P-L5-1 antes que P-L4-6). Gap de tests conocido: `CursoDetalle.jsx` y `CursoEditarDatos.jsx` sin test.

### Lote L6 (Plataforma y transversales) ~560k
| Paquete | Pantallas | Archivos | Tokens | Notas |
|---|---|---|---|---|
| P-L6-1 | PL-01 Módulos por instituto | `ModulesController.java`, `features/platform/routes.jsx`, mockup `Plataforma · Módulos` | 90k | Épica 19; decisión vigente: solo PLATFORM_ADMIN prende/apaga módulos |
| P-L6-2 | PL-02 Primer director | `features/platform/pages/PrimerDirector.jsx`, hooks, `FirstDirectorProvisioning*.java` | 70k | - |
| P-L6-3 | T-01 Shell/menú por rol | `layouts/*Layout.jsx`, `routes/roleConfig.js`, `routes/AppRouter.jsx:19-27` (Placeholder) | 100k | Es el que más condiciona: ejecutar antes que P-L6-6; cruza B-03, V-08, MS-08 |
| P-L6-4 | T-02 Campana | `features/notifications/components/NotificationBell.jsx`, `hooks/useNotifications.js`, `routes.jsx` | 70k | V-07, AV-07 |
| P-L6-5 | P-02 No autorizado + P-07 Detalle de solicitud | `pages/NoAutorizado.jsx`, `enrollment/pages/DetalleSolicitud.jsx` | 90k | ENR atómico mergeado (#523): leer el estado actual |
| P-L6-6 | P-05 Detalle de carrera/curso del catálogo | `enrollment/pages/DetalleCarrera.jsx`, `DetalleCurso.jsx` | 90k | cruzar con CT-xx y DCC-xx (unificado) |
| P-L6-7 | AD-03 Constancias | Placeholder en `roleConfig.js`; backend de certificados | 60k | Depende de Épicas 21 y 23; D-L1-08 ya decidida (regular = asistencia y pagos al día) |

## 4. Orden y paralelismo
- Ola 1 (máx. 2 en paralelo): P-L6-3 (T-01) y P-L4-1.
- Ola 2: P-L5-1 y P-L4-2; luego P-L5-2/3 y P-L4-3..7.
- Ola 3: resto de L6.
- Después de cada paquete el orquestador consolida en Épica 27/28 (no los agentes).
- Costo total: L4 ≈ 600k, L5 ≈ 480k, L6 ≈ 560k = ≈ 1,64M tokens, 22-24 paquetes.

## 5. Preguntas abiertas (con recomendación)
1. ¿Se difiere L6 PL-01/PL-02/T-01 hasta la Épica 19? Recomendación: no, T-01 condiciona todo.
2. ¿Auditar DI-07/DI-08 una sola vez junto con AD-04/05? Recomendación: sí, "cubierta por" para evitar duplicar.
3. ¿Quién actualiza Obsidian en paralelo? Recomendación: solo el orquestador (evita choques en Épica 27/28).
