---
proyecto: agustina-bermejo-app
tipo: spec de implementación
epica: "[[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]]"
fecha: 2026-11-05
base: origin/develop 7711e138
fuentes: "[[Medición base A0]], [[Inventario de operaciones con riesgo de concurrencia e idempotencia (25.B1)]], ADR 0002"
estado: lista para implementar (paquetes P0, P3, P4, P5, P7); P1, P2 y P6 esperan decisión de Gabriel (ver Preguntas abiertas)
---

# 25-A Rendimiento y robustez — spec de implementación

## 0. Estado real del código (verificado el 5-nov en origin/develop 7711e138)

Lo que ya NO hay que hacer (el inventario 25.B1 y la nota A0 están desactualizados en estos puntos):

| Ítem | Estado | Evidencia |
|---|---|---|
| N+1 de `/students`, `/staff`, `/me/section-enrollments`, `attendance-summary` | Resuelto (PERF-1, PR #506) | `EducationListQueryCountTest.java:59-62` (topes 1, 4, 4, 3) |
| Doble refresh de token | Resuelto | `RefreshTokenService.java:33` (`revokeIfActive` atómico) + `RefreshTokenConcurrencyIT` |
| Nota duplicada (inventario fila 6) | Resuelto | `V172__grade_item_unique_slot.sql` (`uk_grade_item_program_slot`, `uk_grade_item_course_slot`) |
| Jobs sin ShedLock | Los 21 `@Scheduled` tienen `@SchedulerLock` salvo `LoginRateLimiter.java:69` y `RequestRateLimitFilter.java:89` (limpian memoria local; correcto) | grep `@Scheduled` vs `SchedulerLock` |
| Índices `subject_section(term_id)` y `subject_section_enrollment(program_enrollment_id)` | Hechos | `V177__index_section_term_and_enrollment_fk.sql` |
| Webhook MP duplicado | Hay almacén crudo de eventos | `MpWebhookRawEventStoreIT`; no se toca acá |

Lo que SIGUE abierto:

| Ítem | Dato | Evidencia |
|---|---|---|
| `GET /financial-dashboard/debtors` | 2.607 queries, p50 3,2 s, 128 KB, sin paginar; devuelve `List` | `FinancialDashboardController.java:41-45`, `ListDebtorsService.java:35-56`, `InvoiceViewLoader.java:39-44` (usa `findAllById`) |
| `GET /students` sin paginar (137 KB, 650 alumnos) | Ya con 2 queries pero crece con el padrón | `StudentController.java:44-52`, `ListStudentsService.java:31-45` |
| `invoice.payment_status='OVERDUE'` hace Seq Scan | `V91:109` indexa solo `(payment_status, due_date)` y el parcial no cubre OVERDUE (A0) | A0 sección Índices |
| FKs sin índice: `program_enrollment(program_id)`, `subject_section(subject_id)`, `invoice_line(price_version_id)`, `attendance(recorded_by_id)` | A0 | A0 sección Índices |
| Front: 1 solo chunk JS de 1,42 MB (dist del 3-oct) y 0 usos de `lazy`/`Suspense` | Todas las rutas se importan eager en `features/*/routes.jsx` | `frontend/dist/assets/index-DLUxvIht.js`, `grep lazy frontend/src` vacío |
| Alta de inscripción a comisión: sin único (alumno, sección) ni (inscripción de programa, materia) | El chequeo es en código tras `lockProgramEnrollment` (`SubjectSectionEnrollmentService.java:96-108`) | `SectionEnrollmentConcurrencyIT` existe pero solo cubre cupo |
| `POST /auth/reset-password`: dos usos simultáneos del mismo token | `findBy...` sin lock y anulación al final | `ResetPasswordService.java:36-52` |
| Medición no reproducible por el equipo | Scripts en `perf/` sin presupuesto ni CI | `perf/measure.py`, `perf/load.py`, `load/q15a.js` |

Última migración en `origin/develop`: **V179** (hay hueco en V175). La siguiente libre es **V180**; antes de crear cualquiera correr `git fetch && git ls-tree --name-only origin/develop backend/src/main/resources/db/migration/ | sed 's/.*V//;s/__.*//' | sort -n | tail -3` y lo mismo con `origin/master` (regla del `CLAUDE.md`). Master está en V110: es normal, no lo uses de referencia.

## 1. Cómo medir (gate de caché y de todo lo demás)

Regla: nada se cachea ni se optimiza sin una medición que dispare el umbral. Instrumentos, todos ya disponibles salvo los marcados NUEVO:

| Qué | Instrumento | Dónde |
|---|---|---|
| Queries por request | `QueryCountAssertions.assertAtMostQueries` | `backend/src/test/java/com/red_escuela/backend/shared/persistence/QueryCountAssertions.java:15` |
| Latencia p50/p95/p99 | NUEVO perfil `perf` con percentiles de `http.server.requests` | P0 |
| Pool Hikari | `hikaricp.connections.active/pending/timeout` (actuator ya expone `metrics` y `prometheus`, `application.properties:143`) | P0 |
| Consultas lentas | `pg_stat_statements` (contenedor de A0) | `perf/README` no existe: comandos en P0 |
| Carga | k6 `load/q15a.js` + NUEVO `load/read-hotspots.js` | P0 |
| Front | NUEVO `rollup-plugin-visualizer` + `scripts/check-bundle-size.mjs` | P4 |

**Umbral de caché (gate):** un endpoint solo entra a P6 si, tras aplicar P1/P3, en el seed ampliado (`perf/seed.sql`, subir comisiones a 40 alumnos) y con 20 hilos: p95 > 300 ms **o** > 20 queries **o** `hikaricp.connections.pending` > 0 sostenido. Candidato único hoy: `GET /financial-dashboard` (7 queries constantes, 4 agregados sobre `invoice`, p95 27 ms secuencial y 635 ms con 20 hilos). Todo lo demás de la lista de la épica (catálogos, `/me/modules`, ofertas) mide < 20 ms: **no se cachea**.

---

# P0 — Medición reproducible y presupuestos de rendimiento

**1. Objetivo y criterio de terminado**
- Cualquiera del equipo corre un script y obtiene la tabla p50/p95/p99, queries por request y pool, comparable con A0.
- Existe `perf/budget.json` y un chequeo que falla si un endpoint supera su presupuesto.
- Terminado = `python3 perf/check_budget.py` imprime OK contra un backend local con seed y el perfil `perf` expone los percentiles.

**2. Prerrequisitos**
- Ninguno. Sin migraciones. Rama `feat/perf-measurement-harness` desde `origin/develop`.
- Docker para Postgres con `pg_stat_statements`.

**3. Checklist**
1. [ ] Crear `backend/src/main/resources/application-perf.properties`:
```properties
spring.jpa.properties.hibernate.generate_statistics=true
management.endpoints.web.exposure.include=health,info,metrics,prometheus
management.metrics.distribution.percentiles.http.server.requests=0.5,0.95,0.99
management.metrics.distribution.percentiles-histogram.http.server.requests=true
logging.level.org.hibernate.stat=INFO
```
2. [ ] Modificar `perf/measure.py`: agregar lectura de `PERF_BUDGET` (ruta, default `perf/budget.json`) y emitir un JSON `perf/out/latest.json` con la forma `{"endpoint": {"role": "...", "p50": 0, "p95": 0, "p99": 0, "queries": 0, "bytes": 0}}`. (Conservar la salida de tabla actual.)
3. [ ] Crear `perf/budget.json` (valores = medición PERF-1 x 1,5 de holgura por máquina cargada):
```json
{
  "/students": {"p95": 200, "queries": 3},
  "/staff": {"p95": 120, "queries": 8},
  "/me/section-enrollments": {"p95": 120, "queries": 8},
  "/program-enrollments/{id}/attendance-summary": {"p95": 60, "queries": 6},
  "/financial-dashboard": {"p95": 60, "queries": 8},
  "/financial-dashboard/debtors": {"p95": 1500, "queries": 2607}
}
```
   (`debtors` queda con el valor actual; P1 lo baja a `{"p95": 300, "queries": 12}`.)
4. [ ] Crear `perf/check_budget.py`:
```python
import json, sys
latest = json.load(open("perf/out/latest.json"))
budget = json.load(open("perf/budget.json"))
failures = []
for endpoint, limits in budget.items():
    row = latest.get(endpoint)
    if row is None:
        failures.append(f"{endpoint}: no measured")
        continue
    for key, limit in limits.items():
        if row[key] > limit:
            failures.append(f"{endpoint}: {key}={row[key]} > {limit}")
print("\n".join(failures) if failures else "OK")
sys.exit(1 if failures else 0)
```
5. [ ] Crear `perf/docker-compose.perf.yml` con Postgres 16 y `command: ["postgres","-c","shared_preload_libraries=pg_stat_statements"]`, puerto 5461, y agregar a `perf/seed.sql` (al inicio) `create extension if not exists pg_stat_statements;`.
6. [ ] Crear `load/read-hotspots.js` (k6) copiando el esqueleto de `load/q15a.js` (`options.scenarios`, `SharedArray` de sesiones) con un escenario `director_reads` que haga `GET /financial-dashboard`, `/students?page=0&size=50`, `/financial-dashboard/debtors?page=0&size=25` y thresholds `http_req_duration{endpoint:debtors}: ['p(95)<300']`. Marcar cada request con `tags: { endpoint: '...' }`.
7. [ ] Documentar en el `Medición base A0.md` de Obsidian la sección "Cómo reproducir" actualizada con los 4 comandos de la sección 5.

**4. Tests**
- Sin tests Java. Verificación = ejecutar el flujo (sección 5). Sabotaje: bajar a mano un presupuesto de `perf/budget.json` por debajo de lo medido y ver que `check_budget.py` sale con código 1.

**5. Comandos**
```
docker compose -f perf/docker-compose.perf.yml up -d
psql -h localhost -p 5461 -U postgres -f perf/seed.sql
cd backend && SPRING_PROFILES_ACTIVE=local,demo,perf DB_URL=jdbc:postgresql://localhost:5461/agustina_bermejo ./mvnw -q spring-boot:run
python3 perf/measure.py && python3 perf/check_budget.py
curl -s localhost:8461/actuator/metrics/hikaricp.connections.pending
```

**6. Archivos que toca**
`backend/src/main/resources/application-perf.properties` (nuevo), `perf/measure.py`, `perf/budget.json` (nuevo), `perf/check_budget.py` (nuevo), `perf/docker-compose.perf.yml` (nuevo), `perf/seed.sql`, `load/read-hotspots.js` (nuevo).

**7. Trampas**
- El puerto lo fija el perfil `local`; en A0 se usó 8461 (`PERF_BASE`). No pisar el 5433 del entorno demo (`project_entorno_demo`).
- Con carga ajena en la Mac los absolutos son pesimistas: los presupuestos son relativos, no SLA. Correr `uptime` antes y anotar el load average en el resultado.
- `management.security.user` (`application.properties:169`) puede exigir credenciales en actuator: pasar `ACTUATOR_USER/ACTUATOR_PASSWORD` si están seteadas.
- No commitear `perf/out/`: agregar a `.gitignore`.

---

# P1 — `debtors`: eliminar N+1 y paginar (BILLING: requiere OK de Gabriel, billing está pausado)

**1. Objetivo y criterio de terminado**
- `GET /financial-dashboard/debtors` pasa de 2.607 a ≤ 12 queries con 650 alumnos y p95 ≤ 300 ms.
- Respuesta paginada `{items,page,size,totalElements}` con tamaño por defecto 25 (máx 100), mismo orden que hoy.
- Terminado = `DebtorsQueryCountTest` verde con sabotaje verificado, `FinancialDashboardPage` pagina, `perf/budget.json` actualizado.

**2. Prerrequisitos**
- P0 mergeado (para medir antes/después). Aprobación de Gabriel para tocar billing y para el cambio de contrato (pregunta 1).
- Sin migración (el índice va en P3).

**3. Checklist**
1. [ ] **Crear** `backend/src/main/java/com/red_escuela/backend/shared/pagination/PageResponse.java`:
```java
package com.red_escuela.backend.shared.pagination;

import java.util.List;

public record PageResponse<T>(List<T> items, int page, int size, long totalElements) {

    public PageResponse {
        items = List.copyOf(items);
    }

    public static <T> PageResponse<T> of(List<T> all, int page, int size) {
        int from = Math.min(page * size, all.size());
        int to = Math.min(from + size, all.size());
        return new PageResponse<>(all.subList(from, to), page, size, all.size());
    }
}
```
2. [ ] **Modificar** `backend/src/main/java/com/red_escuela/backend/billing/invoice/repository/InvoiceRepository.java:222-223`: agregar tras `findByPaymentStatusWithLines`:
```java
    @Query("select distinct i from Invoice i join fetch i.lines where i.paymentStatus = :status order by i.dueDate")
    List<Invoice> findByPaymentStatusWithLinesOrdered(@Param("status") InvoicePaymentStatus status);
```
   (solo si se necesita estabilidad de orden; si no, omitir este paso.)
3. [ ] **Modificar** `ProgramEnrollmentRepository` (`backend/src/main/java/com/red_escuela/backend/enrollment/repository/ProgramEnrollmentRepository.java`) agregando:
```java
    @EntityGraph(attributePaths = {"student", "student.person", "program"})
    @Query("select e from ProgramEnrollment e where e.id in :ids")
    List<ProgramEnrollment> findAllWithStudentAndProgramByIdIn(@Param("ids") Collection<Long> ids);
```
   y en `CourseEnrollmentRepository` (mismo paquete):
```java
    @EntityGraph(attributePaths = {"student", "student.person", "course"})
    @Query("select e from CourseEnrollment e where e.id in :ids")
    List<CourseEnrollment> findAllWithStudentAndCourseByIdIn(@Param("ids") Collection<Long> ids);
```
   Agregar los imports `EntityGraph`, `Collection`, `List`, `Query`, `Param` que falten.
4. [ ] **Modificar** `InvoiceViewLoader.java:40-45`: reemplazar `programEnrollmentRepository.findAllById(...)` por `findAllWithStudentAndProgramByIdIn(...)` y `courseEnrollmentRepository.findAllById(...)` por `findAllWithStudentAndCourseByIdIn(...)` (mismos argumentos). Esto elimina las 3 queries por alumno (student, person, program/course).
5. [ ] **Medir el resto**: correr `DebtorsQueryCountTest` (paso 8) con tope alto (3000), imprimir `statistics.getPrepareStatementCount()` y listar los statements con `logging.level.org.hibernate.SQL=DEBUG` en el test; las queries que queden por factura son el acceso lazy a descuentos/montos: abrir `backend/src/main/java/com/red_escuela/backend/billing/invoice/domain/Invoice.java`, buscar `@OneToMany`/`@ElementCollection` (`grep -n "OneToMany\|ElementCollection" ...Invoice.java`) y agregar `@org.hibernate.annotations.BatchSize(size = 100)` a cada colección que dispare queries por factura. Si el campo es una `@ManyToOne` lazy, agregar `@BatchSize` a la clase destino.
6. [ ] **Modificar** `ListDebtorsUseCase.java` y `ListDebtorsService.java`: cambiar la firma y paginar al final (la acumulación por alumno exige ver todas las vencidas, por eso la paginación es en memoria sobre el resultado ya agregado, no por SQL):
```java
public interface ListDebtorsUseCase {
    PageResponse<DebtorSummaryResponse> list(String sortBy, int page, int size);
}
```
   En el service: `list(String sortBy, int page, int size)` y el return final `PageResponse.of(sorted, page, size)` en lugar de `.collect(Collectors.toList())`. Separar el cuerpo actual en `private List<DebtorSummaryResponse> listAll(String sortBy)`.
7. [ ] **Modificar** `FinancialDashboardController.java:41-45`:
```java
    @GetMapping("/debtors")
    @PreAuthorize("hasRole('DIRECTOR')")
    public PageResponse<DebtorSummaryResponse> getDebtors(
            @RequestParam(defaultValue = "DEBT_AGE") String sortBy,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "25") @Min(1) @Max(100) int size) {
        return listDebtors.list(sortBy, page, size);
    }
```
   Si el controller no está anotado con `@Validated`, agregarlo (verificar cómo lo hacen `SimulatedEmailController`/`ListSimulatedEmailsService`, que acotan con `boundedPage/boundedSize`: si el patrón del repo es acotar a mano, seguir ese patrón en lugar de `@Min/@Max`).
8. [ ] **Test** (ver sección 4) en `backend/src/test/java/com/red_escuela/backend/billing/DebtorsQueryCountTest.java`.
9. [ ] **Contrato**: actualizar el esquema de `debtors` en `contracts/` (buscar con `grep -rn "debtors" contracts docs/api`) y regenerar lo que el CI valide (`ci/run-frontend-when-contract-changes`: el cambio de contrato dispara el front en CI).
10. [ ] **Front**: modificar `frontend/src/features/billing/hooks/useFinancialDashboard.js:11-16`:
```js
export function useDebtors({ sortBy = 'DEBT_AGE', page = 0, size = 25 } = {}) {
  return useQuery({
    queryKey: ['financial-dashboard', 'debtors', { sortBy, page, size }],
    queryFn: () => apiFetch(`/financial-dashboard/debtors?sortBy=${sortBy}&page=${page}&size=${size}`),
    placeholderData: (previous) => previous,
  });
}
```
    Modificar el consumidor (`grep -rn "useDebtors" frontend/src`; hoy lo usan `CollectionsStockPanel.jsx` y su test): agregar estado `page`, leer `data.items`/`data.totalElements`, y reutilizar el componente de paginación existente de `frontend/src/components/` (buscar con `ls frontend/src/components | grep -i pagin`; si no existe, `npx shadcn add pagination`, regla `feedback_usar_shadcn_cli`). Textos visibles en castellano ("Anterior", "Siguiente", "Mostrando X de Y").
11. [ ] Actualizar `perf/budget.json`: `"/financial-dashboard/debtors": {"p95": 300, "queries": 12}`.

**4. Tests**
- `DebtorsQueryCountTest` (`@SpringBootTest @ActiveProfiles("test") @Transactional`, extiende `AbstractIntegrationTest`, copiar el armado de `EducationListQueryCountTest`):
  - `listDebtorsExecutesConstantQueriesForManyStudents`: arrange 12 alumnos con inscripción de programa y 1 factura `OVERDUE` cada uno (usar fixtures de billing existentes: `grep -rn "OVERDUE" backend/src/test | head`); act `QueryCountAssertions.assertAtMostQueries(emf, 12, () -> listDebtors.list("DEBT_AGE", 0, 25))`; assert `items.size()==12` y tope. **Sabotaje**: revertir el paso 4 y comprobar que falla con > 36 queries; anotar los números en el PR.
  - `listDebtorsPagesInMemoryAfterAggregation`: arrange 30 deudores; act `list("DEBT_AMOUNT",1,25)`; assert `items.size()==5`, `totalElements==30`, orden descendente por monto dentro de la moneda.
  - `listDebtorsKeepsDebtAgeOrderingByDefault`: assert de orden `debtAgeDays` descendente.
- Front: `CollectionsStockPanel.test.jsx` (existente) actualizar el mock de MSW a `{items,page,size,totalElements}` y agregar `showsNextPageOfDebtors`: arrange 30 deudores en 2 páginas, act click "Siguiente", assert que se pide `page=1`.

**5. Comandos**
```
cd backend && ./mvnw -q -Dtest=DebtorsQueryCountTest test
cd backend && ./mvnw -q test -Dtest='EducationListQueryCountTest,Financial*'
cd frontend && npm run lint && npx vitest run src/features/billing/dashboard
python3 perf/measure.py && python3 perf/check_budget.py
```
Antes del PR: CI local completo (`./mvnw clean verify` y `npm ci && npm run lint && npm run build && npm run test`).

**6. Archivos que toca**
`shared/pagination/PageResponse.java` (nuevo), `InvoiceRepository` (opcional), `ProgramEnrollmentRepository`, `CourseEnrollmentRepository`, `InvoiceViewLoader`, `Invoice` (posible `@BatchSize`), `ListDebtorsUseCase`, `ListDebtorsService`, `FinancialDashboardController`, `contracts/*`, `useFinancialDashboard.js`, el panel consumidor, tests.

**7. Trampas**
- `InvoiceViewLoader` lo usan más lugares (`loadInvoiceView`, billing-overview, listados de facturas): el cambio de `findAllById` a la versión con `@EntityGraph` aplica a todos; correr toda la suite de `billing` y revisar `Hibernate statistics` de `billing-overview` (14 queries en A0) para no empeorarla.
- `@EntityGraph` + `in :ids` con una lista vacía: el loader ya retorna antes si `invoices.isEmpty()` (línea 36-38), pero las listas de ids por tipo pueden quedar vacías: `in ()` vacío en Postgres/Hibernate 6 funciona pero verificar con un test que tenga solo inscripciones de curso.
- Billing está pausado y hay D-xxx del registro de decisiones: antes de tocar, leer en Obsidian la tabla de decisiones de facturación y no alterar la semántica de `outstandingAmount` ni la separación por moneda (`accumulators` por `student/currency`).
- Una página paginada en memoria sigue cargando todas las vencidas; es aceptable hasta ~10.000 facturas vencidas (ver pregunta 2 para la alternativa SQL).
- ArchUnit congelado (`backend/src/test/resources/archunit-frozen/`): si `shared.pagination` o el cambio de dependencias produce una violación nueva, NO regenerar la línea base; mover la clase a otro paquete.
- Cero comentarios en el código nuevo.

---

# P2 — `/students`: paginación en servidor (decisión pendiente; `/staff` NO se pagina)

**1. Objetivo y criterio de terminado**
- `GET /students?page&size&search&status&onboardingStatus` devuelve `PageResponse<StudentResponse>` (default 50, máx 200) ordenado por apellido y nombre.
- La tabla de alumnos pagina en servidor con búsqueda con debounce.
- Terminado = `StudentListPaginationTest` + `EducationListQueryCountTest` ajustado (tope 2) verdes y todos los consumidores del front migrados.

**2. Prerrequisitos**
- Pregunta 3 respondida. P0 mergeado. Sin migración (índices en P3). `/staff` queda sin paginar: 50 docentes, 6 queries, p95 68 ms tras PERF-1 (dato A0).

**3. Checklist**
1. [ ] **Auditar consumidores**: `grep -rn "useAlumnos\|'/students\b" frontend/src | grep -v test` y listar cada uno en el PR (selectores/autocompletes vs tabla). Para selectores, usar `size=20&search=` con debounce en vez de cargar todo.
2. [ ] **Modificar** `ListStudentsUseCase` y `ListStudentsService.java:31-45`:
```java
public interface ListStudentsUseCase {
    Page<Student> list(ListStudentsCommand command, Pageable pageable);
}
```
   Cuerpo: igual construcción del `Specification`, última línea `return studentRepository.findAll(spec, pageable);`. Mantener el `@EntityGraph` de `findAll(spec, pageable)` en `StudentRepository` (ya existe un `@EntityGraph(attributePaths = "person")` en la línea 25: verificar que aplica a `findAll(Specification, Pageable)`; si no, declarar `@Override @EntityGraph(attributePaths = "person") Page<Student> findAll(Specification<Student> spec, Pageable pageable);`).
3. [ ] **Modificar** `StudentController.java:44-52`:
```java
    @GetMapping
    @PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
    public PageResponse<StudentResponse> list(
            @RequestParam(required = false) StatusType status,
            @RequestParam(required = false) StudentOnboardingStatus onboardingStatus,
            @RequestParam(required = false) String search,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        int boundedSize = Math.max(1, Math.min(size, 200));
        Page<Student> result = listStudentsUseCase.list(
                new ListStudentsCommand(status, onboardingStatus, search),
                PageRequest.of(Math.max(page, 0), boundedSize, Sort.by("person.lastname", "person.name")));
        return new PageResponse<>(result.getContent().stream().map(StudentResponse::from).toList(),
                result.getNumber(), result.getSize(), result.getTotalElements());
    }
```
4. [ ] **Modificar** `frontend/src/features/identity/hooks/useAlumnos.js`:
```js
export function useAlumnos({ status, onboardingStatus, search, page = 0, size = 50 } = {}) {
  return useQuery({
    queryKey: ['alumnos', { status, onboardingStatus, search, page, size }],
    queryFn: () => {
      const params = new URLSearchParams({ page: String(page), size: String(size) });
      if (status) params.set('status', status);
      if (onboardingStatus) params.set('onboardingStatus', onboardingStatus);
      if (search) params.set('search', search);
      return apiFetch(`/students?${params.toString()}`);
    },
    staleTime: 30_000,
    placeholderData: (previous) => previous,
  });
}
```
   Actualizar cada consumidor para leer `data.items`. Para la búsqueda usar `useDebouncedValue` (`frontend/src/hooks/useDebouncedValue.js`) y resetear `page` a 0 al cambiar filtros.
5. [ ] Actualizar `contracts/` del endpoint (mismo mecanismo que P1 paso 9).
6. [ ] Subir `STUDENT_LIST_QUERIES` a 2 en `EducationListQueryCountTest.java:59` (1 de datos + 1 de count) y ajustar el nombre del test si lo menciona.
7. [ ] Actualizar `perf/budget.json`: `"/students": {"p95": 150, "queries": 3}` y el escenario k6 ya usa `?page=0&size=50`.

**4. Tests**
- `StudentListPaginationTest` (`backend/src/test/java/com/red_escuela/backend/identity/StudentListPaginationTest.java`, IT con Testcontainers como `EducationListQueryCountTest`):
  - `listStudentsReturnsRequestedPageWithTotal`: arrange 30 alumnos confirmados; act `list(cmd, PageRequest.of(1,10,...))`; assert 10 items, total 30, orden por apellido.
  - `listStudentsCapsPageSizeAtTwoHundred`: act con size=1000 vía controller (MockMvc); assert `size==200` en el JSON.
  - `listStudentsSearchFiltersBeforePaging`: arrange 30 con 3 apellidos "Pérez"; act `search=Pérez`; assert total 3.
- Front: `AlumnosPage.test.jsx` (o el test de la pantalla existente): `requestsNextPageWhenPressingNext`, `resetsToFirstPageWhenSearching`.

**5. Comandos**
```
cd backend && ./mvnw -q -Dtest='StudentListPaginationTest,EducationListQueryCountTest' test
cd frontend && npm run lint && npx vitest run src/features/identity
python3 perf/measure.py && python3 perf/check_budget.py
```

**6. Archivos que toca**
`ListStudentsUseCase`, `ListStudentsService`, `StudentRepository` (posible), `StudentController`, `contracts/*`, `useAlumnos.js` + todos sus consumidores, `EducationListQueryCountTest.java`, tests nuevos.

**7. Trampas**
- Otros módulos pueden llamar `ListStudentsUseCase.list(command)` (la firma vieja devuelve `List`): `grep -rn "listStudentsUseCase\|ListStudentsUseCase" backend/src` y migrar todos; si alguno necesita todo el conjunto (exportaciones), agregar un método separado `listAll(command)` en vez de pasar `Pageable.unpaged()`.
- El filtro `withRole("ALUMNO")` (`ListStudentsService.java:41`) puede duplicar filas por join: confirmar con el test de total que `totalElements` no se infla (usar `distinct` en la spec si hace falta).
- Ordenar por `person.lastname` en un `Page` con join genera el count sobre la misma spec: verificar con `EXPLAIN` que no es un seq scan costoso a 650 alumnos (no lo es; revisar si crece).
- Los selectores que antes mostraban todos los alumnos pasan a "buscar para elegir": avisar a Gabriel en el PR (cambio de UX); el mockup lo valida `ux-advisor` si se rediseña algo (regla del `CLAUDE.md`).

---

# P3 — Índices (migración V180)

**1. Objetivo y criterio de terminado**
- `invoice` vencidas leen por índice y las FKs de lectura frecuente tienen índice.
- Terminado = `V180` aplicada en Testcontainers, `EXPLAIN` del query de `findByPaymentStatusWithLines` sin Seq Scan con el seed ampliado y suite de migraciones verde.

**2. Prerrequisitos**
- Ninguno. Usa **V180** (re-verificar contra `origin/develop` y `origin/master` antes de crear; V175 es un hueco histórico, no lo uses).

**3. Checklist**
1. [ ] **Verificar con datos** (no agregar a ciegas): levantar el entorno de P0, correr `perf/measure.py` y para cada índice candidato guardar `EXPLAIN (ANALYZE, BUFFERS)` antes/después en el PR:
```sql
explain (analyze, buffers) select i.* from invoice i join invoice_line l on l.invoice_id = i.id where i.payment_status = 'OVERDUE';
explain (analyze, buffers) select * from program_enrollment where program_id = 1;
```
2. [ ] **Crear** `backend/src/main/resources/db/migration/V180__index_overdue_invoices_and_read_fks.sql`:
```sql
create index if not exists ix_invoice_overdue_due_date
    on invoice (due_date)
    where payment_status = 'OVERDUE';

create index if not exists ix_program_enrollment_program
    on program_enrollment (program_id);

create index if not exists ix_subject_section_subject
    on subject_section (subject_id);
```
   No incluir `invoice_line(price_version_id)` ni `attendance(recorded_by_id)`: A0 no muestra lecturas que los usen; solo se justifican por borrados (decisión: omitir hasta que una medición lo pida). Dejar la justificación en el PR, no en el SQL (sin comentarios).
3. [ ] Si los tests de migración tienen una lista de índices esperados o un snapshot de esquema, actualizarla (`grep -rn "ix_subject_section_term" backend/src/test`).

**4. Tests**
- `OverdueInvoiceIndexMigrationIT` (`backend/src/test/java/com/red_escuela/backend/billing/OverdueInvoiceIndexMigrationIT.java`): `overdueInvoiceIndexExistsAndIsPartial`: act query a `pg_indexes where indexname='ix_invoice_overdue_due_date'`; assert 1 fila y `indexdef` contiene `WHERE`; `readForeignKeyIndexesExist`: assert los otros 2 nombres.

**5. Comandos**
```
git fetch && git ls-tree --name-only origin/develop backend/src/main/resources/db/migration/ | sed 's/.*V//;s/__.*//' | sort -n | tail -3
cd backend && ./mvnw -q -Dtest=OverdueInvoiceIndexMigrationIT test
cd backend && ./mvnw clean verify
```

**6. Archivos que toca**
`V180__index_overdue_invoices_and_read_fks.sql` (nuevo), `OverdueInvoiceIndexMigrationIT.java` (nuevo).

**7. Trampas**
- Flyway exige números crecientes al mergear aunque no haya datos productivos (`project_sin_datos_productivos`): si otro PR toma V180 primero, renumerar a V181 antes de mergear.
- `create index` sin `concurrently` bloquea escrituras; con las tablas actuales (miles de filas) es irrelevante, y `concurrently` no corre dentro de la transacción de Flyway.
- A 6.500 facturas el Seq Scan cuesta 1,5 ms (A0): el beneficio es preventivo; no anunciarlo como mejora de latencia.

---

# P4 — Front: carga diferida por ruta, chunks y presupuesto de bundle

Decidido (5-nov): P4 ya está mergeado (#545); no relanzar. P0 (harness de medición) sigue pendiente.

**1. Objetivo y criterio de terminado**
- El chunk de entrada baja de 1,42 MB a ≤ 450 KB (minificado, sin gzip) y las páginas se cargan por ruta; recharts queda en su propio chunk.
- `npm run build` falla si el chunk de entrada supera el presupuesto.
- Terminado = build con ≥ 10 chunks, tests de rutas verdes y presupuesto en `scripts/check-bundle-size.mjs`.

**2. Prerrequisitos**
- Ninguno de backend. Aviso: la Épica 26 (rediseño dirección B) y 27/28 tocan páginas: coordinar para no pisar `routes.jsx` (los cambios son solo imports). Hacer este PR rápido y chico por feature.
- Medir primero: `cd frontend && npm run build` y anotar el tamaño actual (el `dist/` del repo es del 3-oct y está desactualizado).

**3. Checklist**
1. [ ] **Crear** `frontend/src/routes/lazyPage.jsx`:
```jsx
import { Suspense, lazy } from 'react';
import { CargaInicial } from '@/pages/CargaInicial';

export function lazyPage(loader, exportName) {
  const Page = lazy(() => loader().then((module) => ({ default: module[exportName] })));
  return function LazyPage(props) {
    return (
      <Suspense fallback={<CargaInicial />}>
        <Page {...props} />
      </Suspense>
    );
  };
}
```
2. [ ] **Modificar cada** `frontend/src/features/*/routes.jsx` (identity 11 imports, academic-structure 17, enrollment 13, billing 22, evaluation 4, attendance 2, announcements 3, graduation 2, platform 2, workspace 4): reemplazar cada `import { X } from '@/path/X';` por
```jsx
const X = lazyPage(() => import('@/path/X'), 'X');
```
   y agregar `import { lazyPage } from '@/routes/lazyPage';`. Los `element: <X />` quedan igual. Empezar por **billing** (recharts + 22 páginas) y **academic-structure**; el resto después. No tocar las páginas de `public` (login/registro) si son parte del camino de entrada: dejarlas eager para evitar un flash en el primer render.
3. [ ] **Modificar** `frontend/vite.config.js`: agregar dentro de `defineConfig`:
```js
  build: {
    chunkSizeWarningLimit: 500,
    rollupOptions: {
      output: {
        manualChunks: {
          recharts: ['recharts'],
          'react-vendor': ['react', 'react-dom', 'react-router-dom'],
          query: ['@tanstack/react-query', '@tanstack/react-table'],
        },
      },
    },
  },
```
   (conservar el bloque `test` existente).
4. [ ] **Crear** `frontend/scripts/check-bundle-size.mjs`:
```js
import { readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';

const budgets = { entry: 450 * 1024, anyChunk: 600 * 1024 };
const dir = new URL('../dist/assets/', import.meta.url).pathname;
const files = readdirSync(dir).filter((name) => name.endsWith('.js'));
const sizes = files.map((name) => ({ name, size: statSync(join(dir, name)).size }));
const failures = sizes.filter((file) => file.size > budgets.anyChunk);
const entry = sizes.find((file) => file.name.startsWith('index-'));
if (entry && entry.size > budgets.entry) failures.push(entry);
failures.forEach((file) => console.error(`${file.name}: ${file.size} bytes over budget`));
process.exit(failures.length ? 1 : 0);
```
   Agregar a `frontend/package.json` scripts: `"build:check": "vite build && node scripts/check-bundle-size.mjs"`, `"build:analyze": "vite build --mode analyze"`. Sumar `rollup-plugin-visualizer` como devDependency (`npm i -D rollup-plugin-visualizer`) y en `vite.config.js` cargarlo solo si `mode === 'analyze'` (`defineConfig(({ mode }) => ...)`).
5. [ ] **Memoización/virtualización**: NO en este PR. Primero medir con React Profiler la grilla de notas (`grade-grid`, 24 KB) con 40 alumnos; solo si el commit supera 100 ms, abrir paquete aparte con `@tanstack/react-virtual`. (Gate de medición; el React Compiler ya está activo en `vite.config.js:10-14` y memoiza automáticamente.)
6. [ ] **Lighthouse (medición, no código)**: ejecutar `npx lighthouse http://localhost:4173 --preset=desktop --only-categories=performance --output=json` sobre `npm run preview` y también con `--form-factor=mobile`, guardar LCP/INP/CLS/TBT en la nota A0. Fuentes e imágenes: revisar `frontend/index.html` y `frontend/public` (hoy solo `vite.svg`), sin trabajo si no hay hallazgo.
7. [ ] Sumar `build:check` al CI local de front (script en `docs/context/workflow.md` tabla de comandos, fila Frontend: `npm run build:check`).

**4. Tests**
- `frontend/src/routes/lazyPage.test.jsx`: 
  - `rendersFallbackThenPage`: arrange `const Page = lazyPage(() => Promise.resolve({ Demo: () => <p>demo</p> }), 'Demo')`; act `render(<Page />)`; assert que aparece primero el spinner (rol/clase de `CargaInicial`) y luego `await screen.findByText('demo')`.
- `featureRoutes.test.jsx` y `AppRouter.test.jsx` (existentes): `isValidElement(route.element)` sigue verdadero (el elemento es `<LazyPage />`); donde un test navegue a una página, cambiar `getBy*` por `await findBy*`.
- `frontend/src/routes/__snapshots__/*`: regenerar solo si cambian por el nombre `LazyPage`; revisar el diff, no regenerar a ciegas.

**5. Comandos**
```
cd frontend && npm run lint && npm run build:check && npm run test
cd frontend && npm run build:analyze
cd frontend && npm run preview
```

**6. Archivos que toca**
`frontend/src/routes/lazyPage.jsx` (nuevo), 10 `frontend/src/features/*/routes.jsx`, `frontend/vite.config.js`, `frontend/package.json` y `package-lock.json`, `frontend/scripts/check-bundle-size.mjs` (nuevo), `frontend/src/routes/lazyPage.test.jsx` (nuevo), tests de rutas, `docs/context/workflow.md` (fila de comandos).

**7. Trampas**
- Las páginas se exportan con nombre (`export function AlumnoPagos`), no `default`: por eso `lazyPage(loader, exportName)`; un nombre mal escrito falla en runtime con `undefined`: el test `rendersFallbackThenPage` no lo detecta, agregar `featureRoutesResolveEveryLazyExport` que en `featureRoutes.test.jsx` importe dinámicamente cada loader (exponer los loaders en un array de pruebas) o confiar en `AppRouter.test.jsx` navegando a una ruta por feature.
- `featureRoutes.test.jsx` y `routeTable.test.jsx` comparan estructura de rutas: no cambiar `path`/`roles`.
- jsdom + `React.lazy`: los tests deben usar `await screen.findBy...`; si no, flaky.
- El React Compiler (`babel-plugin-react-compiler`) no interfiere con `lazy` declarado a nivel de módulo; no declarar `lazy` dentro de componentes (recrea el componente en cada render y rompe el estado).
- Identificadores en inglés (`lazyPage`), textos visibles en castellano. Cero comentarios.
- `dist/` no se versiona: no commitear el build.

---

# P5 — Robustez de escrituras: reset de contraseña atómico y único de inscripción a comisión

**1. Objetivo y criterio de terminado**
- Dos usos simultáneos del mismo token de reset: solo uno cambia la clave, el otro recibe el error de token inválido.
- La BD impide dos inscripciones activas del mismo alumno a la misma sección aunque el código falle.
- Terminado = dos ITs de dos hilos con sabotaje verificado y migración V181 aplicada.

**2. Prerrequisitos**
- P3 puede ir antes o después, pero **cada uno toma su número**: P3 = V180, P5 = V181 (renumerar según `origin/develop` al abrir el PR).
- Revisar `docs/context/testing.md`, sección de concurrencia, y copiar el estilo de `SectionEnrollmentConcurrencyIT` y `RefreshTokenConcurrencyIT`.

**3. Checklist**
1. [ ] **Modificar** `backend/src/main/java/com/red_escuela/backend/identity/repository/PasswordResetTokenRepository.java`: agregar:
```java
    @Modifying
    @Query("update PasswordResetToken t set t.exchangeTokenHash = null where t.exchangeTokenHash = :hash and t.exchangeExpiresAt > :now")
    int consumeExchangeToken(@Param("hash") String hash, @Param("now") LocalDateTime now);
```
   con imports `Modifying`, `Query`, `Param`.
2. [ ] **Modificar** `ResetPasswordService.java:36-52` (`reset`): después de calcular `hash`, buscar el token como hoy (para obtener `person`) y **antes** de cambiar la clave llamar `if (passwordResetTokenRepository.consumeExchangeToken(hash, ApplicationTime.now()) == 0) { throw new InvalidPasswordResetTokenException(); }`; eliminar las líneas finales `resetToken.setExchangeTokenHash(null); passwordResetTokenRepository.save(resetToken);` (ya lo hace el update). Resultado: el segundo hilo bloquea en el `UPDATE` hasta el commit del primero, ve `exchange_token_hash = null` y afecta 0 filas.
3. [ ] **Verificar duplicados existentes** antes de crear el índice único (no hay hoy un único; el chequeo está en `SubjectSectionEnrollmentService.java:96-108`):
```sql
select student_id, subject_section_id, count(*) from subject_section_enrollment
where status in ('ENROLLED','IN_PROGRESS','WAITLISTED') group by 1,2 having count(*) > 1;
```
   Si devuelve filas en demo/seed, el repo no tiene datos productivos (`project_sin_datos_productivos`): incluir en la migración el `update` que pasa a `WITHDRAWN` las más viejas (patrón de `V172`).
4. [ ] **Crear** `backend/src/main/resources/db/migration/V181__subject_section_enrollment_active_unique.sql`:
```sql
update subject_section_enrollment older
set status = 'WITHDRAWN'
from subject_section_enrollment newer
where older.id < newer.id
  and older.student_id = newer.student_id
  and older.subject_section_id = newer.subject_section_id
  and older.status in ('ENROLLED', 'IN_PROGRESS', 'WAITLISTED')
  and newer.status in ('ENROLLED', 'IN_PROGRESS', 'WAITLISTED');

create unique index uk_subject_section_enrollment_active
    on subject_section_enrollment (student_id, subject_section_id)
    where status in ('ENROLLED', 'IN_PROGRESS', 'WAITLISTED');
```
   Confirmar nombres de columna con `\d subject_section_enrollment` (el repo usa `findByStudentIdAndSubjectSectionId`, `SubjectSectionEnrollmentService.java:110`) y que el enum se persiste como string (`EnrollmentStatus`).
5. [ ] **Modificar** `SubjectSectionEnrollmentService.enroll` (`:85-125`): sin cambios de lógica; el `DataIntegrityViolationException` ya sale como 409 (`GlobalExceptionHandler.java:139-150`, dato del inventario). Agregar solo un `catch (DataIntegrityViolationException e) { throw new AlreadyEnrolledInSubjectException(programEnrollmentId, subjectId); }` alrededor del `save` de la rama "nueva" para devolver el error de dominio en castellano en vez del 409 genérico. Revisar el mismo patrón en `changeSection` (`:157-205`) y bloquear origen y destino en orden de id usando el patrón de `lockAllByIdOrdered` de `ClassroomRepository` (crear `SubjectSectionRepository.lockAllByIdOrdered(Collection<Long> ids)` con `@Lock(PESSIMISTIC_WRITE)` y `order by s.id`).
6. [ ] **Bucle de promoción de lista de espera**: en `promoteNextFromWaitlist` (`:234-242`) bloquear la sección **antes** de guardar la baja y promover mientras `cupoLibre > 0` y haya en espera; la validación de capacidad se rehace con el conteo bajo lock.

**4. Tests**
- `ResetPasswordConcurrencyIT` (`backend/src/test/java/com/red_escuela/backend/identity/usecase/auth/ResetPasswordConcurrencyIT.java`, modelo `RefreshTokenConcurrencyIT`): `concurrentResetWithSameTokenSucceedsOnce`: arrange persona + token de intercambio vigente; act dos hilos con `CountDownLatch` llaman `reset` con claves distintas; assert exactamente un éxito y una `InvalidPasswordResetTokenException`, y que la clave persistida corresponde a la del ganador. **Sabotaje**: reemplazar `consumeExchangeToken` por el código viejo y ver fallar.
- `SectionEnrollmentDuplicateConcurrencyIT` (en `backend/src/test/java/com/red_escuela/backend/enrollment/service/`): `sameStudentDoubleSubmitEnrollsOnce`: arrange alumno, sección con cupo 5; act dos hilos llaman `enroll` con el mismo `programEnrollmentId`+`sectionId`; assert 1 fila activa, el segundo hilo lanza `AlreadyEnrolledInSubjectException`. Sabotaje: borrar el único (migración de prueba) y el lock → falla con 2 filas.
- `SectionEnrollmentWaitlistConcurrencyIT`: `twoSimultaneousWithdrawalsPromoteTwoWaitlistedStudents`: arrange cupo 2 lleno + 2 en espera; act dos bajas simultáneas; assert 2 promovidos y ninguno duplicado.
- `SubjectSectionEnrollmentActiveUniqueMigrationIT`: `activeUniqueIndexAllowsReenrollmentAfterWithdrawal`: arrange inscripción `WITHDRAWN`; act insertar una nueva `ENROLLED` del mismo par; assert OK; luego una segunda `ENROLLED` → `DataIntegrityViolationException`.

**5. Comandos**
```
cd backend && ./mvnw -q verify -Dit.test='ResetPasswordConcurrencyIT,SectionEnrollment*IT,SubjectSectionEnrollmentActiveUniqueMigrationIT' -Dtest=NoMatch -Dsurefire.failIfNoSpecifiedTests=false
cd backend && ./mvnw clean verify
```
(Confirmar el filtro de ITs en `docs/context/testing.md`; contar `target/surefire-reports` y `failsafe-reports` con fecha de hoy, regla de `workflow.md`.)

**6. Archivos que toca**
`PasswordResetTokenRepository`, `ResetPasswordService`, `V181__subject_section_enrollment_active_unique.sql` (nuevo), `SubjectSectionEnrollmentService`, `SubjectSectionRepository`, 4 tests nuevos.

**7. Trampas**
- El `@Modifying` update no refresca el contexto de persistencia: en `reset`, leer el `resetToken` antes y no volver a usarlo después del update; si falla algún test que vuelve a leer, agregar `clearAutomatically = true` al `@Modifying`.
- `RefreshTokenConcurrencyIT` es el modelo de cómo arrancan los hilos en este repo (fuera de la transacción de test): los ITs de concurrencia NO pueden ser `@Transactional` a nivel de clase.
- Los "ERROR duplicate key" en logs de tests de constraints son esperados (`workflow.md`).
- El estado `WAITLISTED` en el índice único impide estar dos veces en lista de espera: es lo deseado; confirmar que `changeSection` desactiva el origen **antes** de insertar en el destino dentro de la misma transacción (los pares son distintos, no choca).
- Cero comentarios; nombres de tests en inglés.

---

# P6 — Caché del dashboard financiero (CONDICIONAL: no ejecutar sin cumplir el gate de la sección 1)

**1. Objetivo y criterio de terminado**
- Solo si el gate se dispara: `GET /financial-dashboard` sirve desde Caffeine con invalidación por evento de pago/factura y TTL de respaldo de 60 s.
- Terminado = test de invalidación verde, métrica `cache.gets` visible y p95 con 20 hilos < 100 ms.

**2. Prerrequisitos**
- P0 y P1 mergeados; nueva medición que supere el umbral (adjuntar tabla antes/después al PR). Pregunta 4 resuelta. Sin migración.

**3. Checklist**
1. [ ] Agregar dependencia `com.github.ben-manes.caffeine:caffeine` y `spring-boot-starter-cache` a `backend/pom.xml` (versión gestionada por Spring Boot; no fijar versión).
2. [ ] **Crear** `backend/src/main/java/com/red_escuela/backend/billing/usecase/dashboard/FinancialDashboardCacheConfig.java`:
```java
@Configuration
@EnableCaching
class FinancialDashboardCacheConfig {

    @Bean
    CacheManager financialDashboardCacheManager() {
        CaffeineCacheManager manager = new CaffeineCacheManager("financialDashboard");
        manager.setCaffeine(Caffeine.newBuilder().maximumSize(10).expireAfterWrite(Duration.ofSeconds(60)).recordStats());
        return manager;
    }
}
```
3. [ ] **Modificar** `GetFinancialDashboardService` con `@Cacheable(cacheNames = "financialDashboard", key = "'global'")` (un proceso por instituto, ADR 0005: la clave no necesita tenant).
4. [ ] **Crear** `FinancialDashboardCacheEvictor` con `@EventListener` sobre los eventos de dominio de pago/factura/nota de crédito (buscar con `grep -rn "record .*Event" backend/src/main/java/com/red_escuela/backend/billing | head -30`: usar `InvoiceIssued`, `PaymentConfirmed`, `PaymentReversed`, `CreditNoteIssued` o los equivalentes reales) que llame `cacheManager.getCache("financialDashboard").clear()`. Envolver con `ProcessedEffectGuard` solo si el listener es durable (aquí no: es memoria local, no se necesita).
5. [ ] Tabla de invalidación a pegar en el PR: caché `financialDashboard` -> clave `global` -> invalida: eventos de pago/factura/NC + TTL 60 s -> riesgo de dato viejo: hasta 60 s si se pierde un evento (aceptable: dashboard agregado, no estado de cuenta).

**4. Tests**
- `FinancialDashboardCacheTest`: `dashboardIsServedFromCacheOnSecondCall` (arrange: dos llamadas; assert: `statistics` = 1 miss, 1 hit y 7 queries solo en la primera) y `paymentConfirmedEventEvictsDashboardCache` (act: publicar evento; assert: tercera llamada vuelve a ejecutar queries).

**5. Comandos**
```
cd backend && ./mvnw -q -Dtest=FinancialDashboardCacheTest test
python3 perf/measure.py && k6 run load/read-hotspots.js
```

**6. Archivos que toca**
`backend/pom.xml`, `FinancialDashboardCacheConfig` (nuevo), `GetFinancialDashboardService`, `FinancialDashboardCacheEvictor` (nuevo), test nuevo.

**7. Trampas**
- Nunca cachear respuestas que dependan de usuario/rol, estados de cuenta ni notas (regla de la épica); el dashboard del Director/Administrativo es global del instituto.
- Si hay modo espejo de facturación (ADR 0006) o módulo apagado, el cache no debe devolver datos de un modo anterior: limpiar también ante cambio de modo.
- Con varias instancias por instituto la caché en memoria no se sincroniza; ADR 0005 dice un proceso por instituto, confirmar antes.

---

# P7 — Red de seguridad de jobs

**1. Objetivo y criterio de terminado**
- Un test de arquitectura falla si aparece un `@Scheduled` sin `@SchedulerLock` (salvo los dos de memoria local).
- Terminado = test verde y sabotaje verificado quitando un `@SchedulerLock`.

**2. Prerrequisitos**: ninguno. Sin migración.

**3. Checklist**
1. [ ] **Crear** `backend/src/test/java/com/red_escuela/backend/architecture/ScheduledJobsLockedTest.java` (ubicar junto a los ArchUnit existentes: `find backend/src/test -name "*Arch*"`):
```java
class ScheduledJobsLockedTest {

    private static final Set<String> LOCAL_ONLY = Set.of(
            "com.red_escuela.backend.identity.infrastructure.LoginRateLimiter",
            "com.red_escuela.backend.config.RequestRateLimitFilter");

    @Test
    void everyScheduledMethodHasSchedulerLockUnlessLocalOnly() {
        JavaClasses classes = new ClassFileImporter().importPackages("com.red_escuela.backend");
        methods().that().areAnnotatedWith(Scheduled.class)
                .and(new DescribedPredicate<JavaMethod>("not local only") {
                    @Override
                    public boolean test(JavaMethod method) {
                        return !LOCAL_ONLY.contains(method.getOwner().getName());
                    }
                })
                .should().beAnnotatedWith(SchedulerLock.class)
                .check(classes);
    }
}
```
2. [ ] Idempotencia de jobs: revisar los tres con efectos externos (`EmailDeliveryDispatchJob.java:50`, `ScheduledAnnouncementDispatchJob.java:50`, `EventPublicationResubmissionJob.java:42`) y confirmar que sus listeners usan `ProcessedEffectGuard` (`grep -rn ProcessedEffectGuard backend/src/main`). Resultado documentado en el PR; solo cambiar código si falta.
3. [ ] **Hora del anuncio programado**: `ScheduledAnnouncementDispatchJob.java:49,98` usa `LocalDateTime.now()` sin `Clock` (inventario 25.B1). Reemplazar por `LocalDateTime.now(clock)` inyectando `java.time.Clock` (bean de `ClockConfig.java:22`). Mismo cambio, mismo patrón, en `CreateAnnouncementService.java:50` y `UpdateAnnouncementService.java:60`. (Los demás usos de `LocalDateTime.now()` listados en el inventario se tratan en 25.B5, no acá.)

**4. Tests**
- `ScheduledJobsLockedTest.everyScheduledMethodHasSchedulerLockUnlessLocalOnly` (arriba).
- `ScheduledAnnouncementDispatchJobTest`: `dispatchesAnnouncementWhenClockPassesScheduledTime`: arrange `Clock.fixed` en 09:00 Buenos Aires y anuncio programado 08:59; act `job.dispatch()`; assert despachado; con reloj 08:58 no despacha. (Ajustar el nombre del método al real del job.)

**5. Comandos**
```
cd backend && ./mvnw -q -Dtest='ScheduledJobsLockedTest,ScheduledAnnouncementDispatchJobTest' test
```

**6. Archivos que toca**
`ScheduledJobsLockedTest.java` (nuevo), `ScheduledAnnouncementDispatchJob.java`, `CreateAnnouncementService.java`, `UpdateAnnouncementService.java`, test del job.

**7. Trampas**
- Hay `@RequiresModule` combinado con `@Scheduled` en jobs de billing (`IdempotencyRecordCleanupJob.java:16-18`): el predicado no debe exigir orden de anotaciones.
- Inyectar `Clock` en servicios con constructor largo: seguir el patrón de `SubjectSectionEnrollmentService.java` (campo `clock`). Actualizar los tests unitarios que instancian el servicio a mano.
- Congelamiento ArchUnit: no agregar este test al baseline `archunit-frozen`; debe pasar limpio.

---

## Grafo de dependencias y orden

```
P0 ──┬─> P1 (billing, espera OK) ──> P6 (condicional)
     ├─> P2 (espera decisión)
     └─> P3 (V180)
P4 independiente (front)       P5 independiente (V181)       P7 independiente
```
Orden recomendado y tamaño estimado (tokens de implementación, tope 100k cada uno): P0 40k · P3 25k · P7 35k · P4 80k · P5 90k · P2 70k · P1 85k · P6 40k. Máximo 2 paquetes con Maven en paralelo (memoria `feedback_concurrencia_maquina_29oct`); P4 es solo Node y corre en paralelo con cualquier otro.

Conflictos de archivos entre paquetes: P1 y P2 ambos crean/usan `PageResponse` (crearlo en el primero que se mergee, el segundo lo importa); P3 y P5 solo chocan en número de migración; P4 toca `routes.jsx` que también tocan Épicas 26-28.

## Preguntas abiertas (con recomendación)

1. **Billing está pausado**: ¿se destraba solo `debtors` (P1)? Recomendación: sí, es lectura pura, sin cambiar semántica de deuda; se revisa como PR de billing.
2. **Paginar `debtors` en memoria o por SQL**: la deuda por alumno agrupa por moneda sobre `outstandingAmount` (cálculo en dominio). Recomendación: en memoria hasta ~10.000 facturas vencidas; pasar a SQL con `group by` solo si la medición de P0 lo exige.
3. **`/students` paginado**: cambia el contrato y los selectores pasan a búsqueda. Recomendación: sí, tamaño 50, selectores por búsqueda (autocomplete). Alternativa: no paginar hasta pasar 2.000 alumnos (hoy 650 alumnos = 93 ms p50 tras PERF-1).
4. **Caché**: recomendación vigente, Caffeine en memoria y solo para `financial-dashboard`, si y solo si el gate de la sección 1 se dispara. Nada más se cachea.
5. **Idempotency-Key en más POST** (hoy 8; 25.B3 de la épica): no incluido acá porque comparte el contrato de errores con la Épica 24. Recomendación: spec aparte que extienda la clave a inscripción a comisión/curso, carga de nota y registro de asistencia, con el mismo `IdempotencyRecord`; no antes de P5.
6. **Vistas materializadas (25.A3)**: sin necesidad medida (ningún informe histórico supera 100 ms en A0). Recomendación: no hacer nada hasta volver a medir con 40+ alumnos por comisión y 3 años de datos.
7. **Virtualización de grillas**: recomendación: solo tras medir con React Profiler (P4 paso 5).
8. **Revisar el inventario 25.B1**: filas 1 y 6 están resueltas; actualizar la nota con estos hallazgos (no se hace en este paquete).

## No verificado

- No corrí Maven ni tests ni la app (consigna de solo lectura). Los nombres de columnas de `subject_section_enrollment` y el nombre exacto de las colecciones lazy de `Invoice` deben confirmarse en el paso indicado antes de escribir la migración o `@BatchSize`.
- No leí `GetFinancialDashboardService`, `Invoice.java` ni los eventos de dominio de billing para P6 (condicional).
- No verifiqué si existe un componente de paginación reutilizable en `frontend/src/components/` (P1 paso 10 indica cómo resolverlo).
- Tamaño real del bundle actual: el `dist/` es del 3-oct; hay que reconstruir para tener el número de partida.
