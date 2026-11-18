# Auditoría de tests frágiles (7-nov)

Auditoría estática, solo lectura, sobre `origin/develop` (fetch hecho). No se corrió Maven, Vitest ni npm. Todo lo marcado "verificado" sale de leer el código; lo marcado "no verificado" necesita una corrida.

Universo: 237 archivos de test en frontend, 1246 archivos `.java` en `backend/src/test`.

## Resumen

- **Backend está mejor de lo esperado.** 175 archivos de `main` inyectan `Clock`; solo ~10 usan `LocalDate.now()` pelado. Hay una regla ArchUnit (`TestSuiteRules.java:64`) que prohíbe `Thread.sleep` en tests, con 5 violaciones congeladas. Hay PIT/mutación sobre dominio y billing.
- **Frontend: riesgo temporal concentrado en pocos archivos.** Solo 4 archivos usan fake timers con fecha fija. Hay 15 usos de `new Date()`/`Date.now()` en tests, la mayoría relativos (seguros), más 3 time-bombs concretos con fechas absolutas.
- **Los ~557 avisos de MSW no son avisos.** `frontend/src/test/setup.js` usa `server.listen({ onUnhandledRequest: 'error' })`, así que cada uno es una request que falla con error de red y el test pasa solo porque el componente tolera el fallo. No pude agrupar por URL sin una corrida (ver sección 3 y el recolector propuesto).
- **CI no fija zona horaria** (no hay `TZ` ni `APP_TIMEZONE` en `.github`). Corre en UTC, y la app fuerza `America/Argentina/Buenos_Aires` como default de JVM (`ApplicationTimeZone.java`, `DEFAULT_ZONE_ID`) cuando arranca el contexto Spring.

## 1. Dependencia de fecha/hora real

### Frontend

| Prio | Archivo:línea | Causa (verificada) | Arreglo |
|---|---|---|---|
| Alta | `features/academic-structure/lib/terms.test.js:19-22,56-59` | Fechas absolutas 2027 (`startDate 2027-03-01`, `enrollmentStart 2027-02-01`). `validateTermForm` está probada con `{ editing: false }`; si la validación compara con hoy (no verificado, `terms.js` no tiene `new Date()` directo pero el form `PreceptorPeriodoForm.jsx` sí), se rompe tras 2027-02-01. Misma familia que el bug ya corregido en PreceptorPeriodos (#647). | `vi.setSystemTime` en un `beforeEach` o fechas calculadas relativas a hoy. |
| Alta | `features/billing/discounts/DiscountDefinitionFormPage.test.jsx:211-212,225-226` | Tipea `2026-12-01` / `2027-02-28` como ventana de inscripción. Si el form valida "desde >= hoy", falla desde 2026-12-02. No verificado que valide. | Fecha relativa a hoy o `setSystemTime`. |
| Media | `features/evaluation/pages/PreceptorMesaExamen.jsx:185-190` vs `PreceptorMesaExamen.test.jsx:33` | El componente compara `new Date()` con `examDate` y `registrationStart/End`. El factory base usa `examDate: '2026-09-02'` (ya pasada) y los tests de futura/pasada usan 2099/2020 (bien). Solo es frágil donde dependan del default. | Revisar qué tests usan el default; fijar con `setSystemTime`. |
| Media | `features/identity/pages/NuevoAlumno.test.jsx:61-66` | `isoYearsAgo` hace `setFullYear(año-N)`: el 29-feb produce 1-mar (bug latente en año bisiesto, 2028-02-29). Además usa hora local del runner (UTC en CI) vs el componente: puede diferir un día cerca de medianoche UTC. | `vi.setSystemTime(new Date(2026, 5, 15, 12))` fijo y calcular a partir de eso. |
| Media | `features/billing/components/AdmissionInvoicePendingCard.test.jsx:13` (corregido #641), `pages/AdministrativoFacturacion.test.jsx:28-36`, `features/platform/pages/ModulosPlataformaHistory.test.jsx:47-48` | Construyen fechas con `new Date()` en hora local y las comparan con lógica del componente; en CI (UTC) vs dev (UTC-3) el día calendario difiere entre 21:00 y 24:00 locales. `AdministrativoFacturacion` tiene 18 literales 2026 más. | Reloj fijo común: helper en `src/test` que haga `vi.useFakeTimers({ toFake: ['Date'] })` + `setSystemTime` a mediodía. |
| Media | `features/announcements/pages/DocenteComisionDetalle.test.jsx:14-15` | `Date.now() ± 365 días`: seguro salvo que el componente compare por día; bajo riesgo. | Opcional. |
| Baja | `features/workspace/pages/AlumnoInicio.test.jsx:18-20,91-92,118,133` | Offsets de horas relativos a `Date.now()` pasados por `tiempoRelativo` (lib/notificaciones.js:~). Entre el `Date.now()` del test y el del render pasan ms; falla solo en el borde de un bucket de tiempo relativo ("hace 1 h" vs "hace 59 min"). Probabilidad baja. | `useFakeTimers({ toFake:['Date'] })`. |
| Baja | `features/attendance/pages/DocenteTomarAsistencia.test.jsx:291` | `savedAt: Date.now() - 13h` contra TTL de borrador; seguro mientras el TTL sea < 13 h. | Ninguno. |
| Baja | `pages/AlumnoPagarTransferencia.test.jsx:49,185` | Cuotas `2026-11-10` PENDING; `AlumnoPagarTransferencia.jsx` no referencia `dueDate` salvo `null` (:110), así que probablemente no depende de hoy. No verificado a fondo. | Ninguno por ahora. |
| Info | `DocenteMisComisiones.test.jsx:22-23`, `lib/comisiones.test.js:19-20`, `lib/notificaciones.test.js:86-87`, `Login.test.jsx:43` | Ya usan fake timers con fecha fija y los restauran (`useRealTimers` presente en los 4). Es el patrón a copiar. | - |

### Backend

| Prio | Archivo:línea | Causa | Arreglo |
|---|---|---|---|
| Media | 520 usos de `LocalDate/Instant/LocalDateTime/YearMonth.now()` en `backend/src/test`; los pesados: `evaluation/service/GradeItemServiceTest` (38), `enrollment/service/SubjectSectionEnrollmentServiceTest` (19; p. ej. `:323-325` arma una cohorte con `LocalDate.now().minusDays(60)`), `academicstructure/controller/SubjectSectionControllerTest` (18), `SectionEvaluationConfigUseCaseTest` (17), `billing/service/InvoiceOverdueSweepServiceTest` (16; `:155-157` crea factura vencida hace 11 días y corre el barrido con `LocalDate.now()`) | Test y servicio calculan "hoy" por separado. Con 1246 archivos de test es una ventana de carrera de pocos ms alrededor de medianoche (zona Buenos Aires, porque `main` setea `TimeZone.setDefault`). No es una causa probable de intermitencia diaria en CI; es riesgo bajo-medio. En cambio, `YearMonth.now().minusMonths(i)` cerca de fin de mes puede cambiar de mes entre llamadas. | Priorizar los que cruzan límites de mes (`InvoiceOverdueSweepServiceTest:221`, `SubjectSectionEnrollmentServiceTest:404,427`) usando el `Clock` ya disponible (160 archivos de test ya usan `Clock.fixed`/`MutableClock`/`TestClock`). |
| Baja | `main`: ~10 archivos con `now()` pelado: `CourseSectionService:86`, `SubjectSectionService:87`, `CreateCycleSectionService:93,111`, `CreateAnnouncementService:48`, `UpdateAnnouncementService:45`, `ScheduledAnnouncementDispatchJob:53,103`, `JwtService:46`, `CourseResponse:50`, `TermResponse:20` | No son inyectables con `Clock`, por eso sus tests no pueden fijar la hora. | Migrar a `Clock` cuando se toque cada uno (cambio de código de producción, no solo de tests). |
| Info | `BridgePaymentNowCreditsAndAllocatesIT:119`, `ReminderTimelineIT:71`, `SubmitBankTransferReceiptOperationIT:82` | Cambian `TimeZone.setDefault` global con restauración en `finally`. Con `forkCount=2` y `reuseForks=true` (`pom.xml:31,306-307`) el estado es por JVM, pero dentro de cada fork los tests corren en serie, así que solo es riesgo si se activa paralelismo JUnit (no hay configuración de `junit.jupiter.execution.parallel` en `pom.xml`/`src/test/resources`). | Mantener. |

## 2. Esperas fijas y estado compartido

### Frontend

Verificado en `src/test/setup.js`: `asyncUtilTimeout: 10000`, `testTimeout: 20000`, `afterEach` hace `cleanup()`, `server.resetHandlers()`, `resetCircuits()`, `localStorage.clear()`. Es una base sólida: el estado compartido (MSW, localStorage) se limpia. `sessionStorage` no aparece en ningún test.

| Prio | Archivo:línea | Causa | Arreglo |
|---|---|---|---|
| Alta | `routes/AppRouter.test.jsx:191` | `await new Promise(r => setTimeout(r, 500))` y luego `expect(profileRequests).toBeLessThanOrEqual(2)`. Es una aserción de "no hay más requests", que por naturaleza necesita esperar; en CI cargada puede tanto pasar en falso como no esperar suficiente. | Esperar un evento observable (p. ej. `vi.waitFor` sobre el estado final) y contar requests después de `await` de la cola de MSW. |
| Alta | `pages/AlumnoPagarTransferencia.test.jsx:564,575` | Handler con delay de 400 ms y espera real de 100 ms para comprobar "no se envía dos veces" (`expect(calls).toBe(1)`). Solo detecta un doble submit si ocurre dentro de la ventana de 100 ms. | Deferred promise controlada por el test (resolver a mano) en vez de timers reales. |
| Alta | `pages/AdministrativoFacturacion.test.jsx:683,717,745` | Delays de 150/600/150 ms en handlers para simular red lenta; archivo de 46 KB, el más grande del frontend. | Deferred promises; considerar partir el archivo (ver sección 5). |
| Media | `features/billing/credit-notes/CreateCreditNotePage.test.jsx:432` (300 ms), `features/identity/pages/Login.test.jsx:135` (50 ms), `VerificacionEmail.test.jsx:29,62` (20/100 ms), `pages/AlumnoPagos.test.jsx:58` (50 ms), `api/client.test.js:19,116` (20/80 ms) | Delays dentro de handlers MSW para ordenar respuestas; los de 20-50 ms son los más propensos a invertirse en CI lenta. | Deferred promises. |
| Media | `features/attendance/pages/DocenteTomarAsistencia.test.jsx:265` | `findByText('✓ Asistencia guardada', {}, { timeout: 2000 }).catch(() => null)`: el `catch` traga el fallo, por lo que el mensaje podría no aparecer y el test seguir. Es un test que no verifica lo que dice. | Quitar el `.catch` o aserción explícita. |
| Media | `features/enrollment/components/InscripcionWizard.test.jsx:244,321,356,391,486,501`, `PreceptorPeriodos.test.jsx:302`, `NuevoAlumno.test.jsx` (4), `DiscountDefinitionDetailPage.test.jsx:56` | `timeout: 5000` explícito en `findBy*`: indica pasos lentos (wizard multi-paso). No es flaky por sí mismo (el default global ya es 10 s), pero señala los tests más lentos y por lo tanto los primeros en agotar tiempo bajo carga. | Medir duración por test con la corrida; recortar renderizado. |
| Info | `AuthContext.test.jsx`, `useNotifications.test.jsx` | Crean `QueryClient` sin `retry: false` (verificado con grep). Un error de red dispara reintentos de react-query y retrasa el fallo. | Agregar `retry: false`. |

### Backend

| Prio | Archivo:línea | Causa | Arreglo |
|---|---|---|---|
| Media | `CurrentAccountLockConcurrencyIT.java:116` (`sleep(500)`), `PriceChangeConcurrencyIT.java:157` (`sleep(50)`), `IdempotencyKeyHandlerIT.java:358` (`sleep(10)` dentro de `awaitUntilABackendWaitsForALock`), `ProcessedEffectGuardIntegrationTest.java:129-131` (`sleep(200)` para forzar solape) | Las 5 violaciones congeladas de la regla "no Thread.sleep" (`archunit-frozen/stored.rules`). El `sleep(500)` de CurrentAccount asume que la 2ª transacción ya espera el lock; mismo problema que `PaymentReceiptReviewConcurrencyIT:67-69` resolvió con Awaitility sobre `sessionsWaitingOnALock()`. | Reutilizar ese helper de `pg_locks` y borrar la entrada de la lista congelada. |
| Info | `config/TestDatabaseIsolation.java:97` (`sleep(10)` en bucle con deadline) | Sondeo acotado por `DRAIN_TIMEOUT`, aceptable. | - |

## 3. Avisos de MSW (~557)

**Qué se verificó**
- `setup.js` usa `onUnhandledRequest: 'error'`, no `'warn'`. Entonces cada request sin handler se imprime como error de MSW y el `fetch` rechaza con error de red.
- Los handlers por defecto cubren (`handlers.js`): auth (`login`, `refresh`, `logout`, `register`, `forgot/verify/reset`), `GET/PUT /me`, `/me/notifications`, `/me/modules`, `/institution/academic-settings`, `/institutions`, `/programs*`, `/courses*`, `/me/program-enrollments`, `/me/documents`, `/me/bank-transfer-receipts`, `/payment-config`, `/me/enrollment-payment-status`, y pocos más.
- Los componentes comunes de layout (`components/`) no hacen fetch; los fetch viven en `features/*/hooks`.

**Qué no se pudo hacer**
- Agrupar por URL real. Intenté un escaneo estático (endpoints alcanzables desde cada componente menos handlers del test) y es inservible: incluye toda la superficie de los módulos `api/*` importados (114 de ~237 tests aparecen con "huecos", con 22 endpoints de CRUD de programas que ningún componente llama). Descartado.

**Recolector exacto para el siguiente paso (cambio temporal, 5 min, sin commitear)**: en `setup.js` reemplazar `onUnhandledRequest: 'error'` por una función que anexe `METHOD URL` + `expect.getState().testPath` a un archivo y luego haga `print('error')`. Con eso se agrupa en un `sort | uniq -c` y se obtiene la tabla real por endpoint. Hipótesis (no verificada) de los grupos más probables, por lo que se carga al montar las pantallas protegidas y no tiene default: `/auth/google` y `/auth/google/register` (la hoja de `Registrarse`/`AuthContext` los referencia), `/billing/configuration-alerts`, `/me/section-enrollments`, `/me/teaching-sections`, `/me/program-enrollments/:id/progress`, `/me/program-enrollments/:id/enrollment-fee-status`, `/subjects/:id/sections`, `/director-approval-requests`.

**Propuesta de handlers por defecto** (a confirmar con el recolector): agregar a `handlers.js` respuestas "vacías felices" (`[]`) para los GET de colecciones que los layouts/tabs piden al montar, validadas por el contrato (`withContract`), y dejar sin default los POST/PUT/DELETE (deben fallar si no se declaran). Dejar `onUnhandledRequest: 'error'`, pero hacer que el reporte de la suite falle si hay más de N avisos (baseline en un JSON, igual que `contract-baseline.json`) para que no vuelva a crecer.

## 4. Backend: integración lenta

- 229 archivos con `@SpringBootTest`, 0 con `@WebMvcTest`: ningún controller se prueba con slice, todo carga contexto completo. Hay `@DirtiesContext` solo en fixtures de ArchUnit (no en tests reales), lo cual es bueno para el cacheo de contexto.
- No medí tiempos (no corrí Maven). `.github/test-shards/timings.txt` existe y contiene tiempos por clase: es el insumo correcto para decidir qué IT partir; no lo analicé en esta pasada.
- Candidatos a ordenar por tamaño (verificado por bytes): `AcademicStructureControllerTest` (58 KB), `StudentDiscountGrantingIT` (56 KB), `EnrollmentPaymentStandingIT` (52 KB), `GradeItemServiceTest` (48 KB), `LateFeeAccrualIT` (48 KB), `CashPaymentRegistrationIT` (47 KB).

## 5. Sabotaje/mutación y archivos grandes

- PIT está configurado (perfil `mutation` en `backend/pom.xml`, `pitest 1.20.4`) con `targetClasses` limitado a `shared.domain.*` y paquetes de dominio/política de `billing` (configuration, operation, authorization, invoice, account, note, statemachine). Hay workflows `mutation-full.yml` y `mutation-develop-cold.yml`. `docs/context/testing.md:89` ya documenta que ampliar paquetes exige ampliar el filtro en `detect-changes.sh`.
- Brechas: sin mutación en `enrollment`, `evaluation`, `academicstructure`, `attendance`, `identity` ni `announcement`. Los servicios de esos módulos son justo los que tienen más `LocalDate.now()` en tests, o sea más margen para aserciones débiles. No hay mutación ni sabotaje en frontend (sin Stryker).
- Frontend: el único archivo de test que supera 40 KB es `pages/AdministrativoFacturacion.test.jsx` (46.9 KB). `DetalleSolicitud.test.jsx` (32 literales de fecha 2026) y `DirectorRevisarConfiguracion.test.jsx` (21) concentran fechas fijas pero parecen datos de fixture pasados (no verificado que su lógica compare con hoy).

## Paquetes propuestos (cada uno ≤60k tokens, ordenados por impacto/esfuerzo)

| # | Paquete | Contenido | Recurso | Esfuerzo | Impacto |
|---|---|---|---|---|---|
| P1 | Recolector de MSW + handlers por defecto | Recolector temporal, tabla real por URL, agregar defaults `[]` a los GET que mueven más avisos, baseline de avisos | Vitest | Medio | Alto (quita ruido que esconde errores reales) |
| P2 | Reloj fijo común en frontend | Helper `useFixedClock` en `src/test`; aplicar a `terms.test.js`, `DiscountDefinitionFormPage`, `NuevoAlumno` (incluye bisiesto), `AdministrativoFacturacion`, `ModulosPlataformaHistory`, `AlumnoInicio`, `PreceptorMesaExamen` | Vitest | Bajo | Alto (time-bombs 2026-12/2027-02) |
| P3 | Reemplazar esperas reales por deferreds | `AppRouter:191`, `AlumnoPagarTransferencia:564,575`, `AdministrativoFacturacion:683,717,745`, `CreateCreditNotePage:432`, `Login:135`, `VerificacionEmail:29,62`, `AlumnoPagos:58`, `client.test:19,116`; quitar `.catch` de `DocenteTomarAsistencia:265`; `retry:false` en `AuthContext.test`/`useNotifications.test` | Vitest | Medio | Medio-Alto |
| P4 | Sleeps congelados de backend | Las 5 violaciones de `Thread.sleep` con el helper de `pg_locks`; vaciar `stored.rules` | Maven (solo `-Dtest=` de esas 4 clases) | Bajo | Medio |
| P5 | Fin de mes en tests de billing/inscripción | `InvoiceOverdueSweepServiceTest:221`, `SubjectSectionEnrollmentServiceTest:404,427` y los 5 de mayor conteo de `now()` pasados a `Clock` fijo | Maven (clases puntuales) | Medio | Bajo-Medio |
| P6 | Medición y mutación (análisis) | Analizar `.github/test-shards/timings.txt`, listar los IT más lentos, evaluar extender PIT a `enrollment`/`evaluation`; no es corrección de código | Ninguno (lectura) | Bajo | Orientativo |

## Qué no se verificó

- Duración y tasa de fallos reales (no hay corridas); ni `timings.txt` ni historial de CI.
- Si `validateTermForm`, el form de descuentos y `PreceptorPeriodoForm` comparan contra hoy (marcados como hipótesis en las filas).
- Agrupación real de los avisos de MSW.
- Cuántos de los 520 `now()` de backend caen realmente en una asserción sensible al día.
- Ningún archivo del repo fue modificado; el único archivo escrito es esta nota (y un scratch temporal fuera del repo).
