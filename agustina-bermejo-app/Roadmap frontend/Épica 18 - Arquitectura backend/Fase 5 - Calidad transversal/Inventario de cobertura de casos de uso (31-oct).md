# Inventario de cobertura de casos de uso (31-oct)

Estado: análisis de solo lectura sobre la rama `refactor/o5a-announcement-uses-evaluation-api` (incluye merge de develop del 31-oct). Script de medición: `/private/tmp/claude-501/scratch/an.py` (descartable; la metodología está abajo para reproducirlo).

## 1. Metodología y qué mide

**Universo**: 235 clases `*Service` bajo paquetes `..usecase..` en `backend/src/main` (el pedido hablaba de ~241; el grep por `usecase/*Service.java` da 235; las clases que no terminan en `Service` no se contaron). Módulo = primer paquete bajo `com.red_escuela.backend`.

Para cada caso de uso se buscó, en `backend/src/test` (java + `.feature` de Karate), tres tipos de evidencia:

| Nivel | Criterio (medido por script) | Qué significa |
|---|---|---|
| **Directo** | Un test (unit, IT, characterization o Karate-java) nombra la clase o su interfaz `*UseCase` como sujeto: archivo que empieza con el nombre, `new X(`, `@InjectMocks X`, o campo `X x;` sin `@Mock/@MockBean/@Spy`. Los tests de `security/` (matriz) y `architecture/` NO cuentan | El caso de uso se ejercita a propósito |
| **Indirecto** | No es directo, pero algún endpoint de un controller que lo invoca (o que invoca otro caso de uso que lo invoca, transitivo) tiene un test HTTP: ruta literal en tests java de tipo IT/characterization o `path '...'` de Karate (normalizado con `{}`) | Se ejecuta de paso en un flujo, pero ninguna aserción apunta a él |
| **Sin test** | Ninguno de los anteriores | Hueco |

Mapeo controller → caso de uso: por campos `private final X` del controller usados en el cuerpo del método de cada `@XMapping` (403 endpoints en 91 controllers). Un endpoint se considera cubierto si su plantilla de ruta aparece en Karate o en tests java HTTP (300 de 403 cubiertos; 103 sin test HTTP).

**Limitaciones (importantes, es lectura de texto, no ejecución)**:
- No distingue verbo HTTP (GET/POST sobre la misma ruta cuentan igual).
- "Directo" puede incluir un IT que solo usa el servicio como fixture/setup. Los 94 directos no garantizan aserciones sobre cada rama.
- "Indirecto" por dependencia transitiva puede sobreestimar (el caso de uso pudo no ejecutarse en ese escenario) y no sabe si el test mockea la capa (los tests de controller con `@MockBean` no ejercen el servicio).
- Los listeners/schedulers que invocan casos de uso sin controller no se tomaron como entrada de test.
- Bruno (`qa/bruno`, 333 `.bru`, solo local, no CI) se cruzó por URL: no suma ningún endpoint que Karate/java no cubra ya, así que no cambia los números.
- La matriz de autorización (`security/AuthorizationMatrixTest` + `authorization-matrix.csv`) pega a todos los endpoints con cuerpos mínimos pero solo verifica 401/403/ownership; se contó aparte, no como cobertura de caso de uso.

## 2. Resultados por módulo

Lo **MEDIDO por grep** (no hay JaCoCo, ver abajo). Directo se separa en test de integración/Karate/characterization (IT) y unitario del Service.

| Módulo | Casos de uso | Directo (IT) | Directo (unit del Service) | Indirecto (solo vía endpoint) | Sin test |
|---|---|---|---|---|---|
| academicstructure | 26 | 5 | 0 | 17 | 4 |
| announcement | 8 | 4 | 0 | 4 | 0 |
| attendance | 26 | 10 | 0 | 1 | 15 |
| enrollment | 18 | 5 | 1 | 9 | 3 |
| evaluation | 8 | 5 | 0 | 2 | 1 |
| graduation | 7 | 4 | 0 | 2 | 1 |
| identity | 32 | 11 | 5 | 9 | 7 |
| notification | 2 | 0 | 0 | 2 | 0 |
| **Subtotal sin billing** | **127** | **44** | **6** | **46** | **31** |
| billing (aparte) | 108 | 42 | 2 | 54 | 10 |
| **TOTAL** | **235** | **86** | **8** | **100** | **41** |

Lectura: 94 de 235 (40 %) tienen test directo; 100 (43 %) solo indirecto; 41 (17 %) ninguno. Sin billing: 50 directos (39 %), 46 indirectos (36 %), 31 sin test (24 %). Hallazgo estructural: **solo 8 casos de uso tienen test unitario del Service**; casi todo el directo es IT/Karate. Las reglas puras viven en Policies/VO con sus propios unit tests (no medidos acá).

Lo **ESTIMADO**: la calidad de la cobertura (cuántas ramas/errores asertados). Cobertura de línea/rama real: **no medida**.

### JaCoCo, PIT y datos de CI
- **JaCoCo: no existe** en el repo (ni en `backend/pom.xml` ni en `.github/`; grep sin resultados). No hay datos de cobertura de línea en ningún artifact.
- **PIT sí** (perfil `-P mutation`, `pom.xml:350-370`), pero `targetClasses` es solo dominio puro: `shared.domain.*`, políticas y dominio de billing. **Los `*Service` de usecase no están dentro de PIT.** Reportes: artifacts `pit-report-full` (workflow `mutation-full.yml`) y `pit-report-cold` (`mutation-develop-cold.yml`), de `backend/target/pit-reports`; más `nightly-reports-<shard>` en `nightly-tests.yml` (surefire XML). No hay artifact de cobertura de código, así que no corrí `gh run download`: no habría nada útil que bajar para este fin.
- Recomendación: agregar JaCoCo (agente en surefire, reporte solo para `..usecase..`) como paso de la Ola 0 para validar este inventario, sin umbral duro (consistente con el principio de testing.md: la cobertura numérica es termómetro, no objetivo).

## 3. Casos de uso sin ningún test, por módulo y riesgo

Riesgo: **alto** = mueve plata o estado de inscripción/seguridad de cuentas; **medio** = escribe datos; **bajo** = lectura.

**attendance (15)**
- Medio: `LoadCourseSectionAttendance`, `CancelCourseSectionClassSession`, `CancelProgramSectionClassSession`, `RejectAttendanceChangeRequest` (la asistencia alimenta riesgo de libre y habilitación a finales: borde alto si cancela clases ya con asistencia).
- Bajo: `GetCourseSectionRoster`, `GetCourseSectionAttendanceHistory`, `GetProgramSectionAttendanceHistory`, `GetProgramSectionClassSession`, `GetCourseSectionClassSession`, `GetProgramSectionAbsenceReport`, `GetCourseSectionAbsenceReport`, `CalculateCourseEnrollmentAttendanceRisk`, `GetAttendance`, `ListCourseEnrollmentAttendance`, `ListMyAttendanceChangeRequests`.

**identity (7)**
- Alto (credenciales/cuentas): `RegisterWithGoogle`, `ResetStaffPassword`, `WithdrawStaff`, `ReactivateStaff`.
- Medio: `RevokeSessionById`, `SendEmailVerification`.
- Bajo: `GetActiveSessions`.

**academicstructure (4)**
- Medio-alto (cambian comisión con inscriptos): `RequestSectionModification`, `ApproveSectionModification`, `RejectSectionModification`.
- Medio: `DeactivateClassroom`.

**enrollment (3)**
- Medio (alimentan decisiones de mora/facturación): `OnlineOnlyEnrollmentLookup`, `EnrollmentLifecycleQuery`.
- Bajo: `GetDirectorApprovalRequest`.

**graduation (1)**: bajo: `GetGraduationRequest`.
**evaluation (1)**: bajo: `GetSectionEvaluationConfigForStaff`.
**announcement / notification**: 0.

**billing, aparte (10, sin plan en este documento)**: `PreviewInvoiceCancellation`, `FindProgramBillingConfiguration`, `SubmitCourseAdmissionReceipt`, `QuoteAnnualUpfront`, `RequestAnnualUpfront`, `DiscardAnnualUpfrontRequest`, `GetEnrollmentPaymentStanding`, `CreateBillingPeriod`, `GetCurrentBillingPeriod`, `GetPaymentReceiptFile`.

Observación: algunos "indirectos" también son de riesgo alto (p. ej. `ApproveCycle`/`RejectCycle`, `Open/CloseTermEnrollment` en academicstructure, antes huecos en el primer barrido y hoy solo cubiertos por Karate de pasada) y entran en la Ola 2.

## 4. Qué tipo de test falta por grupo (según Mapa de herramientas de testing.md)

| Grupo | Falta |
|---|---|
| attendance (15 sin test, 103 endpoints sin HTTP en total repartidos) | IT de integración (Testcontainers) para Load/Cancel/Reject; unitario de reglas de justificación/riesgo (cálculo con bordes: umbral, 0 clases); escenario de seguridad por rol (docente solo ve sus comisiones: ya hay matriz, falta ownership real); lecturas: un IT por reporte con un caso feliz y uno vacío |
| identity (alto) | IT de flujo + seguridad: reset de contraseña/baja/reactivación de staff (autorización por rol, sesión revocada tras baja), registro Google con cuenta existente; idempotencia de verificación de email; concurrencia en alta duplicada por email (índice único) |
| academicstructure | IT con inscriptos existentes al aprobar/rechazar modificación (efecto sobre cupos y estado); unit de la máquina de estados de la solicitud (transiciones válidas/ inválidas) |
| enrollment | unit con bordes para `EnrollmentLifecycleQuery`; IT de lookup online-only |
| graduation/evaluation | un IT de lectura por caso de uso (bajo) |
| Indirectos (100) | Subir a directo solo los de riesgo alto/medio con test de caso de uso propio; el resto de lecturas se deja como indirecto |
| Transversal | concurrencia: solo donde dos operaciones simultáneas pueden duplicar (alta de staff por mismo mail, aprobación de solicitud dos veces); asíncrono: eventos de mail/notificación con Awaitility por eventId propio |

## 5. Plan en olas (paquetes ≤120k tokens de plataforma)

Reglas del repo que cada ola debe cumplir:
- Identificadores y **nombres de tests en inglés**, cero comentarios/javadoc en código nuevo (CLAUDE.md).
- Una clase de IT ≤25 s (el tope duro de CI es 30 s por clase, `test-budget.py --max-class 30`; en PR es advertencia); shard ≤300 s; **tope de 24 contextos de Spring** (reutilizar `@SharedMockBeans`/propiedades existentes; ver testing.md "Reglas para no pagar contextos"); sin `Thread.sleep` ni `@DirtiesContext`.
- **Sabotaje verificado**: cada test nuevo se ve fallar al menos una vez rompiendo el código a propósito y se reporta (testing.md:118).
- Cambios de ruta/permiso tocan `authorization-matrix.csv`. CI local completa antes del PR; PR a `develop`, rama propia, aprobación para commit/push.
- Plata/estado: `BillingInvariantChecker` solo para billing (fuera de alcance); acá, asserts de estado antes/después.

| Ola | Módulo | Casos de uso | Tipo de tests | Riesgo | Esfuerzo |
|---|---|---|---|---|---|
| 0 | Infra de medición | 235 | Agregar JaCoCo (solo reporte, filtrado a `..usecase..`) en CI nightly + validar este inventario con datos reales; helper de fixtures reutilizable por ola | n/a | 1 paquete |
| 1 | identity | 7 sin test + 9 indirectos de riesgo (sesiones, perfil) = ~12 | IT por caso de uso + escenario autorización/ownership; unit donde haya reglas (política de baja/reactivación); idempotencia verificación de mail | Alto | 1-2 paquetes |
| 2 | academicstructure | 4 sin test + ~8 indirectos de estado (cycle approve/reject, term open/close, override) = ~12 | IT con inscriptos existentes; unit de transiciones; Awaitility si emite eventos | Alto/medio | 1-2 paquetes |
| 3 | attendance | 15 sin test + 10 directos a revisar | IT de escritura (Load/Cancel/Reject) + unit del cálculo de riesgo + lecturas con un feliz/uno vacío (agrupando en una sola clase IT por controller para no pagar contextos) | Medio | 2 paquetes |
| 4 | enrollment + graduation + evaluation | 3 + 1 + 1 sin test + indirectos de estado (9+2+2) = ~18 | IT por caso de uso de escritura; unit de `EnrollmentLifecycleQuery` | Alto/medio | 1-2 paquetes |
| 5 | announcement + notification + resto indirecto de bajo riesgo | 6 indirectos | Un IT de lectura cada uno / agrupado por controller | Bajo | 1 paquete |
| 6 | Cierre: concurrencia y asíncrono transversal | ~6 puntuales | Hilos reales contra Postgres, Awaitility por eventId | Medio | 1 paquete |
| (7) | billing | 10 sin test + 54 indirectos | Fuera de este plan: después de cerrar la modularización y con el registro de decisiones D-xxx | Alto | aparte |

Orden recomendado: 0 → 1 (identity: seguridad de cuentas, hoy 7 huecos y 4 de alto riesgo) → 2 (academicstructure, afecta inscriptos) → 4 (enrollment, que alimenta billing) → 3 (attendance, el mayor volumen de huecos pero mayormente lecturas) → 5 → 6. Estimación: **8-10 paquetes de ≤120k** (7 olas sin billing, algunas de dos paquetes), unos 80-95 casos de uso cubiertos o promovidos a directo.

## 6. Riesgos

- **Tests lentos**: cada IT nuevo cuesta arranque de contexto y datos; agrupar casos de uso en clases por controller y reusar el Postgres de Testcontainers. Presupuestos medidos por `test-budget.py` (en PR solo advierten, en `develop` rompen).
- **Contextos de Spring (tope 24)**: ya hay 166 clases `@SpringBootTest`; cada combinación nueva de mocks/propiedades suma un contexto. Regla: extender `AbstractIntegrationTest` sin `@MockBean` propios; mocks vía `@SharedMockBeans`. Verificar con `target/spring-contexts/contexts.txt`.
- **Flakiness de eventos asíncronos**: identity (mail) y notification publican eventos/outbox; esperar solo por el propio eventId con Awaitility; en PRs el CI reintenta una vez y lista los flaky: estabilizarlos, no ignorarlos.
- **Falsos positivos de este inventario**: ver limitaciones de la sección 1; la Ola 0 (JaCoCo) los resuelve. Reclasificar tras cada ola con el mismo script.
- **Tests que solo suben el número**: el principio de testing.md es casos de uso reales con sus bordes; los de lectura baja no necesitan más que un IT feliz y uno vacío.
- **Coordinación con refactors en curso** (modularización, apis): cada ola debe correrse sobre `develop` estable para no pelear con movimientos de paquetes y la línea base de Modulith.
- **Matriz de autorización**: endpoints nuevos exigen tocar el CSV; los escenarios de ownership de las olas 1 y 3 deben alinearse con él.
