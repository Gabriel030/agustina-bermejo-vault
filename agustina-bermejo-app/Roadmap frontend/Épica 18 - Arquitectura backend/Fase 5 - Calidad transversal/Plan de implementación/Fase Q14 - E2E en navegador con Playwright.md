---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase Q14 — E2E en navegador con Playwright

Parte de [[Plan de implementación - Pruebas de sistema]]. Dos PRs, un agente por PR:
**Q14a** (infraestructura + smoke por rol) y **Q14b** (flujos críticos). Verificado en
`origin/develop` `b5ee88e2`.

## Depende de

- **Q14a:** nada. Si Q13a ya está mergeado, mejor (el spec ayuda a escribir los helpers
  de API), pero no bloquea.
- **Q14b:**
  - Q14a mergeado.
  - **PR #180 (V2-02d1) y V2-02d2** para el flujo de matrícula de ingreso: D-227 (factura
    recién al aprobar), D-228 (`DNI_REQUIRED`) y D-229 (pago tarde) figuran "no
    implementada" en el [[Registro de decisiones de facturación]]. Escribir el E2E contra
    el comportamiento viejo (cobro en el wizard) sería tirarlo a la semana.
  - **V2-11b** (emisión día 1 + reintentos) para el flujo de emisión mensual, por el mismo
    motivo: reemplaza a `MonthlyInstallmentIssuanceJob`.
  - El aviso de pasarela desactivada (D-226) depende del chip "Pasarela desactivada en
    pantalla" del tablero.
- **Queda sin resolver al terminar Q14b:** los pasos sin pantalla (aprobar una solicitud
  de carrera, pedir una excepción al director, verificar deuda de un egreso) se hacen por
  API dentro del test; cuando exista la pantalla, el paso se pasa a navegador (ver
  "Hallazgos").

## Pregunta de riesgo que responde

¿El usuario real puede completar el flujo crítico en el navegador? Vitest + MSW prueba
cada pantalla contra un backend imaginado; Karate prueba el backend sin navegador.
Ninguno ve: CORS (`SecurityConfig` solo permite `app.cors.allowed-origins`), el ruteo y
el gating por rol de `routes.jsx` contra los `@PreAuthorize` reales, el refresh de
sesión con `localStorage` (`client.js:69-70`), la subida real de un comprobante multipart,
ni que la pantalla A deje los datos como la pantalla B (de otro rol) los espera.

## Contexto verificado

- Rutas por rol (`frontend/src/features/*/routes.jsx`): alumno `inicio`, `mis-carreras`,
  `pagos`, `pagos/:invoiceId/seleccion`, `pagos/:invoiceId/transferencia`,
  `pagos/:invoiceId/online`, `pagos/carrera/:enrollmentId`; administrativo `facturacion`,
  `gestion-academica/**`, `personal`, `alumnos/nuevo`; director `aprobaciones`,
  `aprobaciones/excepciones/:id`, `aprobaciones/egresos/:id`,
  `aprobaciones/configuracion-evaluacion`, `revisar-configuracion/:sectionId`,
  `financiero`; preceptor `oferta-academica/**`, `mesas-de-examen`, `alumnos`;
  docente `tomar-asistencia`, `mis-comisiones/:sectionId`. Públicas: `/login`,
  `/registrarse`, `/olvide-mi-contrasena`, `/verificar-email`, `/no-autorizado`,
  `/catalogo/**`, `/mis-solicitudes/**`.
- Backend: solicitar carrera `POST /me/program-enrollment-applications` (multipart);
  aprobar `POST /program-enrollment-applications/{id}/approve` con **PRECEPTOR o
  ADMINISTRATIVO** (`ProgramEnrollmentApplicationController.java:118-119`); comprobante
  `POST /me/invoices/{id}/bank-transfer-receipts`; aprobar/rechazar comprobante
  `POST /bank-transfer-receipts/{id}/approve|reject` con ADMINISTRATIVO o DIRECTOR
  (`BankTransferReceiptController.java:63-70`), pantalla
  `pages/AdministrativoFacturacion.jsx`; excepciones `POST /director-approval-requests`
  (PRECEPTOR/ADMINISTRATIVO) y `…/{id}/approve|reject` (DIRECTOR).
- Tokens en `localStorage` (`client.js:70`): `storageState` de Playwright los captura.
- Rate limit de login por IP, 10/min (`LoginRateLimiter.java:86`).
- `LocalSeedRunner` (`@Profile("local")`) solo crea 5 `Person` + rol, sin datos académicos.
- `MutableClock` y `BillingInvariantChecker` existen en `backend/src/test/java/.../shared/time`
  y `.../billing/invariant`.

## Hallazgos que condicionan el alcance

1. **No hay pantalla de staff para aprobar solicitudes de carrera**: ningún archivo de
   `frontend/src` (fuera de mocks) llama a `/program-enrollment-applications` sin `/me`.
2. **No hay pantalla para crear un pedido de excepción al director**: el front solo lista y
   decide (`useExceptionApprovals.js`).
3. **No hay pantalla para `verify-debt` del egreso** (`graduation/hooks/useGraduation.js`
   solo lista y decide).
4. **La emisión mensual no tiene disparador**: solo el cron.

Los cuatro pasos se hacen por API en el test (helper `api.*`) y quedan marcados con la
etiqueta `@api-step` para encontrarlos cuando exista la pantalla. Si Gabriel prefiere
esperar a que existan las pantallas, Q14b se recorta (pregunta abierta 3).

## Flujos (spec funcional)

### Q14a — smoke

**S1. Login y ruteo por rol.** Para cada uno de los 5 roles: login por la pantalla
`/login`, aterriza en `/<rol>/inicio` (o la landing de `test-users.md`), el menú muestra
las entradas del rol, y navegar a una ruta de otro rol lleva a `/no-autorizado`.

**S2. Sesión que sobrevive al recargar y refresh.** Con el access token vencido (reloj del
backend adelantado), la siguiente navegación refresca la sesión sin volver al login.

Criterios:
- Dado `director.demo`, cuando entra a `/alumno/pagos`, entonces ve `/no-autorizado`.
- Dado un access token vencido y un refresh vigente, cuando navega, entonces no vuelve a `/login`.

### Q14b — flujos críticos

**F1. Ingreso a una carrera (D-227, D-228, D-229).**
1. Visitante en `/registrarse` crea su cuenta; lee el mail de verificación capturado y
   abre `/verificar-email?token=…`.
2. Entra a `/catalogo/carreras/:id/inscribirme`, el paso le pide DNI (D-228), lo carga,
   adjunta documentación y envía. Ve la solicitud en `/mis-solicitudes` **sin deuda**.
3. `@api-step` Un administrativo aprueba la solicitud.
4. El alumno ve la factura de matrícula de ingreso en `/alumno/pagos` con su vencimiento.
5. Paga por transferencia (F2) y, una vez aprobado el comprobante, ve la carrera en
   `/alumno/mis-carreras`.

Variantes: rechazo de la solicitud ⇒ el alumno no tiene factura ni deuda (D-227);
sin DNI ⇒ no puede enviar (D-228).

**F2. Pago por transferencia con comprobante.**
1. Alumno con factura emitida abre `/alumno/pagos/:invoiceId/seleccion`, elige
   transferencia y en `/alumno/pagos/:invoiceId/transferencia` sube un PDF de prueba.
2. `administrativo.demo` en `/administrativo/facturacion` ve el comprobante, lo abre
   (`GET /bank-transfer-receipts/{id}/file`) y lo aprueba.
3. El alumno ve la factura pagada; la cuenta corriente no tiene saldo pendiente por esa
   factura.

Variante: el administrativo rechaza con motivo ⇒ el alumno ve el rechazo y la factura
sigue pendiente.

**F3. Emisión mensual visible para los tres roles.**
1. `@api-step` Se fija el reloj del backend en el día 1 del mes y se dispara la emisión
   (disparador de prueba, ver diseño).
2. El alumno ve la cuota nueva en `/alumno/pagos`; el administrativo la ve en
   `/administrativo/facturacion`; el director ve el total en `/director/financiero`.
3. Disparar la emisión de nuevo no duplica la cuota (idempotencia observable desde la
   pantalla).

**F4. Aprobaciones del director.**
- Excepción: `@api-step` un preceptor pide una excepción; `director.demo` la ve en
  `/director/aprobaciones/excepciones`, abre el detalle y aprueba; el pedido sale de
  pendientes.
- Egreso: `@api-step` alumno pide egreso y administrativo verifica deuda; el director
  aprueba en `/director/aprobaciones/egresos/:id`.
- Configuración de evaluación: un docente envía la configuración desde
  `/docente/mis-comisiones/:sectionId`; el director la aprueba en
  `/director/revisar-configuracion/:sectionId`.

**F5. Pasarela desactivada (D-226).** El alumno abre `/alumno/pagos/:invoiceId/online`
y ve la opción deshabilitada con "todavía no disponible".

Criterios de aceptación de Q14b: cada paso de F1 a F5 con su aserción visible en
pantalla (texto, estado, ruta), más una verificación de estado por API al final de F1,
F2 y F3 (factura, cuenta corriente) para no depender solo del texto.

## Patrón de diseño usado

- **Page Object liviano** por pantalla tocada (`LoginPage`, `StudentPaymentsPage`,
  `AdministrativeBillingPage`, …): encapsula selectores por rol accesible
  (`getByRole`, `getByLabel`), no por clase CSS de Tailwind. Liviano: métodos de acción
  del usuario (`uploadReceipt(file)`), sin aserciones adentro.
- **Fixtures de Playwright** (`test.extend`) para inyectar `asRole('director')`, la API
  de soporte y el reloj: composición en vez de herencia de clases de test.
- **Test Data Builder** para los datos que cada test crea por API
  (`aStudent().withDni().enrolledIn(program)`), con sufijo único por test para poder
  correr en paralelo sin chocar.

## Diseño técnico

### Backend de sistema (Q14a) — fuera del jar de producción

- `backend/src/test/java/.../systemtest/SystemTestApplication.java`: `main` que arranca
  `BackendApplication` con `SpringApplication.from(BackendApplication::main).with(SystemTestConfiguration.class)`.
  Se corre con **`./mvnw spring-boot:test-run`** (Spring Boot ≥ 3.1), que usa el
  classpath de test: nada de esto llega al jar.
- `SystemTestConfiguration`:
  - Postgres de **Testcontainers** con `@ServiceConnection` (imagen `postgres:16-alpine`,
    la misma del compose): base nueva en cada arranque.
  - `MutableClock` como `@Primary Clock`.
  - Captura de mails: un bean que reemplaza al envío real y guarda los mensajes en memoria.
  - Propiedades de prueba: `auth.rate-limit.*.capacity` altas, `app.cors.allowed-origins`
    con el origen del front de prueba, `spring.profiles.active=system-test`.
- `SystemTestSupportController` (`/test-support/**`, solo en esta configuración):
  `POST /test-support/clock` (fijar/adelantar), `GET /test-support/mails?to=`,
  `POST /test-support/jobs/{name}` (dispara un job por nombre: la emisión mensual y los
  barridos nocturnos), `POST /test-support/seed/{scenario}`.
- **Seed E2E** (`SystemTestSeed`): institución, una carrera con cohorte, plan de cobro y
  configuración de facturación vigente, una comisión con docente, las 5 cuentas `.demo`
  con `Test1234` (mismas credenciales que `test-users.md`) y un alumno con datos
  académicos. Si V2-13 (seed demo v2) ya está mergeado, **reutiliza sus builders** en vez
  de duplicarlos (pregunta abierta 9).

### Front y Playwright

```
e2e/
  package.json            (@playwright/test fijado, solo chromium)
  playwright.config.js
  fixtures/               (asRole, api, clock, mails)
  pages/                  (page objects)
  builders/               (test data builders por API)
  specs/smoke/*.spec.js
  specs/flows/*.spec.js
```

- Carpeta `e2e/` en la raíz, con su propio `package.json`: no mezcla dependencias con el
  bundle del front.
- `playwright.config.js`: `webServer` con dos entradas: backend (`./mvnw -q
  spring-boot:test-run` en `backend/`, espera `/actuator/health`) y front (`npm run build
  && npm run preview` con `VITE_API_BASE_URL` del backend de sistema). Se prueba el
  **build de producción**, no el dev server.
- `globalSetup`: login por API de las 5 cuentas y `storageState` por rol; solo S1 hace
  login por la pantalla.
- `workers: 2` local y en CI; `retries: 0` local, `1` en CI; `trace: 'on-first-retry'`,
  `video: 'retain-on-failure'`, `screenshot: 'only-on-failure'`.
- Etiquetas: `@smoke` (Q14a), `@flow` (Q14b), `@api-step`, `@quarantine` (excluida del
  gate, ver riesgos).

### Cómo corre local

```bash
SLOT=$(<orquestación>/ci-slot.sh acquire q14)
cd e2e && npm ci && npx playwright install chromium
npx playwright test --grep @smoke
npx playwright test
<orquestación>/ci-slot.sh release q14
pgrep -f "spring-boot|playwright"
```

Ocupa un turno del semáforo (Postgres + backend + navegador). Con Docker Desktop arriba;
si no, ver `docs/context/debugging.md`.

### Cómo corre en CI

- Job `e2e` en `nightly.yml` (creado por Q11; si Q14a llega antes, lo crea él): JDK 21 +
  Node 22 con caché de Maven, npm y de los navegadores de Playwright
  (`~/.cache/ms-playwright`), `npx playwright test`. Artifact `playwright-report` y trazas
  (14 días). Estimado: 12 a 15 minutos.
- En PRs, **solo con la etiqueta `e2e`** (`pull_request: types: [labeled, synchronize]`
  con `if: contains(github.event.pull_request.labels.*.name, 'e2e')`), y siempre en los
  PRs `release/*` contra `master`. Pregunta abierta 1 sobre si el smoke debe correr en
  todo PR.

## Observabilidad

Reporte HTML de Playwright con traza (red, consola, DOM paso a paso) por cada fallo; logs
del backend de sistema volcados como artifact; el `correlationId` de los logs (Q7 y
V2-00c1) aparece en la traza de red, así un fallo del navegador se cruza con el log del
backend.

## Migración

No aplica (el seed usa repositorios y use cases, no SQL nuevo).

## Tests

Q14a: `loginLandsOnRoleHome` (× 5 roles), `foreignRoleRouteRedirectsToUnauthorized`
(× 5), `expiredAccessTokenRefreshesWithoutLogin`, `logoutClearsSession`.

Q14b: `studentApplicationIsInvoicedOnlyAfterApproval`,
`rejectedApplicationLeavesNoDebt`, `applicationWithoutDniIsBlocked`,
`latePaidEntryFeeStillEnrolls`, `bankTransferReceiptApprovedMarksInvoicePaid`,
`bankTransferReceiptRejectedKeepsInvoicePending`,
`monthlyIssuanceIsVisibleToStudentAdministrativeAndDirector`,
`monthlyIssuanceRunTwiceDoesNotDuplicate`, `directorApprovesException`,
`directorApprovesGraduation`, `directorApprovesEvaluationConfiguration`,
`onlinePaymentIsDisabledWhileGatewayIsOff`.

## Criterio: cuándo un PR tiene que agregar o tocar un E2E

- Cambia una pantalla o un endpoint que esté **en uno de los flujos F1 a F5** (lista
  cerrada; agregar un flujo nuevo a la lista es decisión de Gabriel).
- Cambia el gating por rol (`routes.jsx`, `roleConfig`), `SecurityConfig`, CORS o el
  manejo de sesión de `client.js`.
- Agrega la pantalla que reemplaza un `@api-step`.
- No se escribe un E2E por pantalla nueva: el resto queda en Vitest + MSW (validado
  contra el contrato por Q13b) y Karate. Regla de `testing.md`: casos de uso reales, no
  cobertura.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Flakiness por esperas | Solo aserciones web-first de Playwright (`toBeVisible`, `toHaveURL`), nunca `waitForTimeout`; regla de ESLint de Playwright `no-wait-for-timeout` |
| Datos compartidos entre tests en paralelo | Cada test crea sus datos con sufijo único por builder; las cuentas `.demo` solo se usan para leer o para acciones idempotentes |
| Procesos asíncronos (eventos con registro, V2-00c1) | Esperar por el estado observable con `expect.poll` sobre la API de soporte, nunca por tiempo fijo (misma regla que Awaitility: esperar por el propio id) |
| Rate limit de login | Capacidad alta en `SystemTestConfiguration` + `storageState` |
| Test inestable bloquea el nocturno | Etiqueta `@quarantine` con issue y fecha; un test en cuarentena más de 14 días se arregla o se borra |
| Tiempo de CI y minutos | Solo chromium; nocturno + etiqueta; caché de navegadores; `workers: 2` |
| Reloj del backend compartido entre tests en paralelo | Los specs que mueven el reloj (`S2`, `F3`) corren en un proyecto serial (`fullyParallel: false` para ese proyecto) |
| Choque con la Fase 3 (front reorganizado por módulo) | Los page objects usan roles accesibles y rutas, no imports de componentes; el front reorganizado no los rompe |
| Pantallas inexistentes | `@api-step` explícito y pregunta abierta 3 |

## Verificación

- [ ] Q14a: `npx playwright test --grep @smoke` en verde local con el semáforo; `pgrep` vacío y sin contenedores huérfanos al terminar.
- [ ] Q14a: `./mvnw clean verify` y CI del front en verde (el código de sistema vive en `src/test`).
- [ ] Q14a: `jar tf target/backend-*.jar | grep -i systemtest` vacío.
- [ ] Q14a: nocturno disparado con `workflow_dispatch` en verde; un PR con etiqueta `e2e` corre el job y uno sin etiqueta no.
- [ ] Q14b: suite completa en verde 3 corridas seguidas sin reintentos (prueba de estabilidad, resultado en el PR).
- [ ] `testing.md`: fila Playwright en "En uso", párrafo "E2E real contra navegador" reemplazado; `test-users.md` con el seed de sistema.

**Estimado:** Q14a ~280k, Q14b ~380k tokens (Q14b con riesgo de desvío alto: depende de
tres fases del Motor v2 que todavía se mueven).

> [!warning] Cambio 8-oct-2026 (Gabriel)
> Por el tope de ~1000 min/mes de GitHub Actions, esta prueba corre **solo en local** (`scripts/system-tests.sh`, con el semáforo), nunca en Actions: ni nocturno, ni por etiqueta, ni `workflow_dispatch`. Donde este documento diga "nocturno" o "workflow", leer "corrida local obligatoria según el criterio de `docs/context/testing.md` y antes de cada release". Ver [[Plan de implementación - Pruebas de sistema]].
