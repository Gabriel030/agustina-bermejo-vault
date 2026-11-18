# Plan de verificación de punta a punta de la gestión educativa (31-oct)

Decisión de Gabriel (31-oct-2026): primero garantizar que TODO FUNCIONE (inscripción, información al alumno, seguimiento, asistencia, notas, exámenes y finales); después el manual. Complementa [[Inventario de cobertura de casos de uso (31-oct)]] y el [[Mapa de capacidades por rol y flujos transversales (31-oct-2026)]] (sus 8 journeys J1-J8). Análisis solo lectura, rama `refactor/o5a-announcement-uses-evaluation-api`. **[M]** = medido; **[I]** = inferido.

## 1. Inventario de la suite existente [M]

| Capa | Qué hay | Dónde corre |
|---|---|---|
| Playwright (`e2e/`) | **3 specs, 192 líneas, 15 ejecuciones** (el loop por rol multiplica): `smoke/role-access` (11: login aterriza en el home del rol x5, ruta ajena -> `/no-autorizado` x5, logout), `smoke/session` (2), `flows/bank-transfer-receipt` (2: alumno envía comprobante, administrativo aprueba/rechaza). 3 page objects (Login, StudentTransfer, AdministrativeBilling) | **Solo local** (`scripts/system-tests.sh`); `docs/context/testing.md` dice "nunca en Actions". `docs/testing/local-test-log.md` no tiene ninguna fila de Playwright (solo la nota de que se anotan ahí) |
| Karate (`backend/src/test/resources/karate/`) | **39 features, 245 escenarios, 10 carpetas**: procesos-administrativos 70 (9 feat.), estructura-academica 39, avisos 24, inscripciones-academicas 24, auth 22, evaluacion-y-asistencia 21, personas 17, catalogo 15, autoservicio 11, helpers 2. Corre vía `KarateSuiteTest` (Testcontainers propio) | **CI** en el job `backend` (se saltea solo si el diff es solo lógica de billing) y en el nightly (6 shards, `workflow_dispatch` hasta el release) |
| Vitest (frontend) | **127 archivos de test**. Páginas educativas con test: academic-structure 13, enrollment 6, identity 8+2, workspace 4, evaluation 3, announcements 3, graduation 1, attendance 1. `src/test/flows/` tiene solo 2 flujos de integración (login, registro) con API mockeada | **CI** (lint, build, Vitest cuando cambia el front) |
| Backend JUnit (por módulo, archivos `*Test`/`*IT`) | academicstructure 25/1, announcement 3/0, attendance 5/0, enrollment 28/8, evaluation 11/0, graduation 2/0, identity 24/0, academicrecord 0/0, billing 347/175 | CI (shards) |
| JaCoCo de casos de uso | 241 servicios, **0 sin ejecutar**, 90,9 % líneas / 73,5 % ramas; más flojos: attendance (83,1 / 54,2), academicstructure (78,4 / 41,4), identity (89,2) -> las tres olas en vuelo | local (`coverage-summary-2026-10-31.md`) |

Nada de Playwright pisa ninguna función educativa: los 15 casos son seguridad de rutas/sesión y un flujo de **dinero**.

## 2. Matriz función x capa

Leyenda: ● cubre bien · ◐ parcial · ○ nada · [Karate = escenarios medidos por grep de rutas, no por aserciones].

| Función | Backend (unit/IT/Karate) | Vitest (pantallas) | E2E Playwright | Hueco principal |
|---|---|---|---|---|
| Programas y planes (carrera, plan, correlatividades) | ◐ Karate `plan-de-estudios` + `catalogo/carreras`; academicstructure ramas 41 % (ola en vuelo) | ● Wizard, Detalle, Editar, Correlativas | ○ | E2E; ramas de academicstructure |
| Cursos, ofertas, ciclos, comisiones | ◐ Karate `ciclos`, `comisiones`, `cursos`; `CreateCycleSectionService` 63,9 %, `RequestSectionModification` 29,6 % | ◐ NuevoCiclo, DetalleCurso/Carrera, Calendario | ○ | modificación de comisión (sin cobertura de servicio ni E2E); aprobación del ciclo por Director |
| Inscripción a carrera (postulación, aprobación, pago de ingreso) J1 | ● Karate `autoservicio/*`, `inscripcion-a-materias`; enrollment 94,8 % | ◐ Catálogo, Detalle, DetalleSolicitud; **la revisión por secretaría no tiene pantalla** [Mapa §J1] | ○ | todo el recorrido; falta pantalla de revisión |
| Inscripción a curso / comisión / lista de espera J2 | ● Karate `inscribirse-a-un-curso`, `inscripcion-a-cursos` | ◐ InscripcionCurso sin test; **cambio de comisión, inscripción a comisión, lista de espera sin UI** | ○ | E2E; UI faltante |
| Información al alumno: horarios, notas, asistencia, estado | ◐ Karate `mi-cursada`, `mis-cursos`; `/me/...` | ◐ AlumnoInicio, AlumnoMisCarreras, AlumnoMateriaDetalle (sin test); `mis-cursos` y `opciones` son **Placeholder** | ○ | pantalla de notas/horarios del alumno incompleta; ningún E2E |
| Asistencia: carga | ◐ Karate 14 líneas; attendance 83 % líneas / 54 % ramas; `LoadCourseSectionAttendanceService` 25 % (ola en vuelo) | ● DocenteTomarAsistencia | ○ | E2E docente toma lista |
| Asistencia: justificación (alumno -> secretaría) J3 | ◐ Karate cubre solo `justify` (1); **aprobar/rechazar justificación: 0 escenarios** | ◐ `AdministrativoSolicitudesAsistencia` **sin test** | ○ | aprobar/rechazar; UI del alumno para justificar |
| Asistencia: corrección (change-request) | ○ Karate (0 menciones de `change-requests`) | ◐ solo desde DocenteTomarAsistencia | ○ | Karate + E2E |
| Notas y evaluaciones (grade-items, esquemas, config por comisión) J4 | ● Karate 21 esc.; evaluation 98,9 % | ◐ DirectorEsquemas/RevisarConfiguracion con test; `DocenteConfiguracionEvaluacion` y `DirectorAprobacionesConfigEvaluacion` sin test; **carga de notas del docente: sin pantalla identificada** [I] | ○ | pantalla de carga de notas; E2E |
| Mesas de examen y finales J5 | ● Karate `mesas-de-examen` (34 líneas); excepciones `director-approval-requests` | ◐ PreceptorMesaExamen, DirectorExcepcionDetalle; **alumno no se inscribe a mesa desde UI** | ○ | UI alumno; E2E mesa -> inscripción -> cierre |
| Egreso / graduación J6 | ◐ Karate `graduacion-y-excepciones` (42 líneas); graduation 95,7 % | ◐ solo DirectorEgresoDetalle; verificación de deuda del Administrativo **sin pantalla** [I]; certificados sin UI | ○ | E2E; pantalla Ad |
| Seguimiento / riesgo académico | ◐ riesgo de asistencia (1 escenario Karate); `CalculateCourseEnrollmentAttendanceRisk` 75 % | ○ no hay pantalla de seguimiento dedicada (solo datos en DocenteComisionDetalle y AlumnoMateriaDetalle) [I] | ○ | **función casi inexistente en UI**; decidir alcance (pregunta 3) |

**Funciones sin ninguna cobertura E2E: 12 de 12** (11 filas educativas más el seguimiento). El E2E existente cubre solo J7 (transferencia) y control de acceso.

## 3. Estado de la suite E2E

**Veredicto: no verificado en ejecución; sana por inspección estática, pero estructuralmente insuficiente.** No la corrí: requiere Docker + `mvnw spring-boot:test-run` (backend + Testcontainers) + `vite build` + Chromium, es decir, más de un comando barato.

- **Antigüedad** [M]: 2 commits, ambos 2026-10-28 (hace 3 días); el último cambió comprobantes de transferencia. Sin deriva visible.
- **Rutas y pantallas** [M]: los 5 homes (`/alumno/inicio`, `/docente/inicio`, `/preceptor/inicio`, `/administrativo/inicio`, `/director/inicio`) y las rutas ajenas (`/director/aprobaciones`, `/alumno/pagos`) existen en `ROLE_CONFIG` (`frontend/src/routes/roleConfig.js`). No hay specs apuntando a rutas borradas. Aviso: `inicio` de docente, preceptor, administrativo y director son **Placeholder** (el smoke solo verifica la URL y el botón "Cerrar sesión", así que sigue pasando aunque la pantalla esté vacía).
- **Selectores**: por rol/nombre accesible y textos literales ("Comprobante en revisión", "Sin comprobantes pendientes", "Corregir y reenviar"). Frágiles ante cambios de copy; no hay `data-testid`. Si cambiaron esos textos desde el 28-oct no lo pude comprobar sin correr [no verificado].
- **Datos** [M]: `SystemTestSeedConfiguration` siembra las 5 cuentas `.demo` (`Test1234`) vía `LocalSeedRunner` + un `Student` confirmado para `alumno.demo` con **2 cuotas** de 80.000 ARS e `Instituto E2E`. **No hay carreras, cursos, comisiones, períodos, inscripciones, asistencia ni notas.** Por eso hoy es imposible escribir un E2E educativo sin ampliar la semilla.
- **Qué hace falta correrla**: Docker Desktop arriba (está corriendo en esta máquina), `scripts/system-tests.sh` (toma el semáforo de CI, elige puertos libres, `npm ci` en front y e2e, `playwright install chromium`). `mvnw -o` exige dependencias en caché local. Puertos por defecto 8090/4173 (`E2E_BACKEND_PORT`/`E2E_FRONTEND_PORT`). Postgres lo da Testcontainers (no usa el 5433 de demo).
- **Riesgos**: `fullyParallel` con `workers: 2` sobre **un único backend y una única base**; los flujos que mutan el mismo alumno colisionarían. Con más specs hace falta aislamiento por datos (un alumno semilla por recorrido) o `workers: 1`.
- **Primer paso barato** (pedir autorización): `scripts/system-tests.sh --grep @smoke` en una sesión de 1 spec para confirmar que está verde antes de construir encima.

## 4. Plan en olas (≤120k plataforma c/u)

Principio: un spec por recorrido, datos semilla estables y propios por spec, y flujo bug -> issue -> corrección.

| Ola | Contenido | Tamaño | Notas |
|---|---|---|---|
| **E0** | Correr `@smoke` y `@flow` actuales; anotar fila en `local-test-log.md`; arreglar lo que falle | ≤40k | Define la línea base |
| **E1** | **Semilla educativa estable** del sistema de pruebas (`SystemTestSeedConfiguration`): 1 carrera con plan y 3 materias, 1 curso, 1 período con inscripción abierta, comisiones con docente, un alumno por recorrido (`alumno.e2e.N`), 1 mesa programada. IDs y nombres deterministas. Tests unitarios de la semilla | ≤120k | Sin esto no hay E2E educativo. Marca "no se mezcla con demo" |
| **E2** | Specs **alumno**: inscripción a curso (J2), postulación a carrera (J1 hasta aprobación), ver notas/asistencia/estado | ≤120k | Alumno + Preceptor. Detecta la UI faltante (revisión de postulaciones) |
| **E3** | Specs **docente + secretaría**: tomar asistencia -> alumno justifica -> preceptor aprueba (J3); corrección de asistencia; configuración de evaluación -> Director aprueba (J4) | ≤120k | Depende de las olas de tests en vuelo de attendance |
| **E4** | Specs **mesas y egreso**: crear mesa, inscribir, cerrar y cargar nota (J5); excepción a Dirección; egreso (J6) | ≤120k | Probable que revele pantallas faltantes (carga de notas, verificación de deuda) |
| **E5** | **CI**: job aparte `e2e` con `workflow_dispatch` + nightly (ver abajo), reportes HTML/trace como artifact, `retries: 1` | ≤60k | Requiere decisión (pregunta 1) |

**Orden recomendado**: E0 -> E1 -> E2 -> E3 -> E4 -> E5. E5 se puede adelantar después de E2 para no escribir specs que nadie corre.

**Tiempos esperados** [I, estimación]: arranque del stack 2-4 min (Maven + Testcontainers + `vite build`); cada spec de recorrido 20-60 s; suite completa del plan (~12-15 specs) 10-15 min con 2 workers. Encaja en un nightly, no en cada PR.

**CI**: job `e2e` separado en un workflow propio (`e2e.yml`), `schedule` nocturno + `workflow_dispatch`, runner `ubuntu-latest` (Docker incluido; el repo es público, sin costo de minutos), mismo skip que el nightly si `develop` no cambió. Hoy el CI no tiene minutos de Actions (memoria `project_ci_sin_minutos_actions`): **hasta que vuelvan, E2E queda local** con registro en `local-test-log.md`.

**Coordinación con las olas de casos de uso**:
1. Un test de ola/E2E detecta un comportamiento incorrecto -> el agente NO lo corrige en el PR de tests; lo reporta.
2. La nota va a `Deuda técnica y gaps de QA.md` con: ID `QA-xxx`, función, rol, pasos, esperado/obtenido, test que lo evidencia (`@Disabled("QA-xxx")` o `test.fixme`), severidad (bloquea recorrido / degrada).
3. El orquestador agrupa los `QA-xxx` en una **ola de correcciones** por módulo (≤120k), cuyo criterio de cierre es quitar el `@Disabled`/`fixme`.
4. Los gaps de UI (pantalla inexistente) no son bugs: van como gap de producto y como tarea de frontend con diseño previo (`ux-advisor`).

## 5. Preguntas para Gabriel

1. **¿Dónde corre Playwright: solo local, o también nightly en GitHub?** Qué es: hoy se corre a mano. Por qué importa: sin ejecución automática la suite se pudre (ya hay 3 días entre commits y ninguna corrida registrada). Opciones: (a) solo local con registro obligatorio, cero costo; (b) nightly + manual en Actions: detecta regresiones sin que lo pidas, pero hoy GitHub no arranca jobs por falta de minutos. **Recomiendo (a) ahora y (b) en cuanto vuelvan los minutos**, dejando el workflow escrito (E5).
2. **¿Ampliamos la semilla de pruebas del sistema o reutilizamos la de demo?** Qué es: los datos con que arranca el backend del E2E. Importa: la de demo cambia con cada rama de seed-data; la de E2E debe ser determinista. (a) semilla E2E propia y chica (recomendada); (b) reutilizar demo: menos código, pero cada cambio de demo rompe specs.
3. **Seguimiento/riesgo académico: ¿qué significa "funciona" hoy?** Qué es: hoy solo hay riesgo de asistencia por API, sin pantalla de seguimiento. Importa: si es requisito de la gestión educativa, es desarrollo de producto (no solo test). Opciones: (a) excluirlo del alcance de verificación y registrarlo como gap; (b) incluir una pantalla mínima antes. **Recomiendo (a)**, y decidirlo en el roadmap de producto.
4. **Pantallas faltantes que bloquean recorridos** (revisión de postulaciones, carga de notas del docente, inscripción del alumno a mesa, verificación de deuda para egreso, cambio de comisión, `mis-cursos`): ¿se construyen antes de los E2E o los E2E solo cubren lo que existe y el resto va a la cola? Cambia el alcance: construirlas son 1-2 olas de frontend por recorrido. **Recomiendo** E2E de lo existente primero y una cola priorizada por recorrido roto; los E2E "bloqueados" quedan como `test.fixme` visibles.
5. **¿Qué roles/recorridos son críticos para un instituto real el día 1?** Por qué: acota E2-E4 (12-15 specs es el máximo; puede bastar con 6: inscripción alumno, asistencia, justificación, notas, mesa, egreso). **Recomiendo** empezar por los 6 y ampliar si sobra presupuesto.
6. **Aislamiento: ¿`workers: 1` o un alumno semilla por spec?** Importa por velocidad vs. simplicidad. Recomiendo alumno por spec con 2 workers.
