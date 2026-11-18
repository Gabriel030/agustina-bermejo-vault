---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: diseñado, no implementado
---

# Plan de implementación — Pruebas de sistema (Épica 18 Fase 5, paquetes Q11 a Q15)

Parte de [[Plan de implementación - Calidad transversal]]. Incorpora las herramientas que
`docs/context/testing.md` (sección "Mapa de herramientas: qué pregunta responde cada una")
marca como **Propuesto** o **Propuesto (parcial)**: E2E en navegador, contrato front-back,
carga, y seguridad (dependencias vulnerables + matriz de autorización por rol).

Todo lo verificado acá se leyó en `origin/develop` `b5ee88e2` (8 de octubre de 2026).

## Método

Cada paquete de abajo es **autocontenido**: un agente `epica18-implementer` que
implementa uno lee **solo su documento** y este plan (para las convenciones
compartidas). Igual que el resto de la Fase 5, los paquetes se disparan por condición, no
en cadena; las dependencias que sí existen están en la tabla y en el "Depende de" de cada
documento.

La pregunta que guía cada paquete es la **pregunta de riesgo** de su fila en el mapa de
herramientas: cada documento empieza diciendo qué bug encuentra ese tipo de prueba que
las demás (JUnit, Testcontainers, Karate, Vitest + MSW) no ven.

## Paquetes, en orden de dependencia

| Paquete | Qué cubre | Depende de | Estimado (tokens) | Documento |
|---|---|---|---|---|
| Q11 | OWASP Dependency-Check (backend) + `npm audit` (front) en CI, con supresiones que vencen | nada | ~90k | [[Fase Q11 - Auditoría de dependencias]] |
| Q13a | Spec OpenAPI generado por springdoc, instantánea versionada en el repo y detección de cambios incompatibles en cada PR | nada | ~180k | [[Fase Q13 - Contrato OpenAPI front-back]] |
| Q12 | Matriz de autorización rol × endpoint completa (312 endpoints × anónimo + 5 roles) más propiedad del recurso (`/me`, comisión propia) | Q13a recomendado (cuerpos mínimos válidos); antes de Q6 | ~300k | [[Fase Q12 - Matriz de autorización rol × endpoint]] |
| Q13b | Validación de los mocks de MSW contra el spec: cada request y cada respuesta mockeada del front tiene que existir y cumplir el contrato | Q13a | ~220k | [[Fase Q13 - Contrato OpenAPI front-back]] |
| Q14a | Infraestructura Playwright: backend de sistema con Testcontainers en el classpath de test, seed E2E, login por rol, script local (sin workflow en Actions) | nada (Q13a ayuda, no bloquea) | ~280k | [[Fase Q14 - E2E en navegador con Playwright]] |
| Q14b | Flujos críticos: registro → solicitud de carrera → aprobación → matrícula pagada (D-227/D-228/D-229), transferencia con comprobante, emisión mensual, aprobaciones del director | Q14a; PR #180 + V2-02d2 (D-227/D-228); V2-11b para la emisión | ~380k | [[Fase Q14 - E2E en navegador con Playwright]] |
| Q15a | k6: seed volumétrico, escenarios HTTP (pico de inscripción, días 1-5 de pagos, pagos concurrentes sobre la misma cuenta corriente) con umbrales | Q14a (reutiliza el backend de sistema) | ~250k | [[Fase Q15 - Pruebas de carga con k6]] |
| Q15b | Corrida mensual con miles de alumnos y pipeline nocturno medidos contra umbrales (harness JUnit, no HTTP) | Q15a; V2-11a y V2-11b | ~250k | [[Fase Q15 - Pruebas de carga con k6]] |

Total estimado: **~1,95M tokens** en 8 PRs. Referencia del [[Tablero de ejecución]]: los
paquetes chicos de la Fase 5 salieron por debajo del estimado (Q2 115k/150k, Q7
109k/250k) y las fases del Motor v2 llegaron a 1,5–2,8× el estimado cuando el código
base se movía debajo. Q12 y Q14b son los de mayor riesgo de desvío (ver sus documentos).

```mermaid
flowchart LR
    Q11["Q11 Dependencias"]
    Q13a["Q13a OpenAPI backend"] --> Q13b["Q13b Validación MSW"]
    Q13a -. cuerpos mínimos .-> Q12["Q12 Matriz de autorización"]
    Q12 --> Q6["Q6 Seguridad declarativa (existente)"]
    Q14a["Q14a Playwright infra"] --> Q14b["Q14b Flujos críticos"]
    PR180["PR #180 + V2-02d2 (D-227/228)"] --> Q14b
    V211b["V2-11b Emisión día 1"] --> Q14b
    Q14a --> Q15a["Q15a k6 HTTP"]
    Q15a --> Q15b["Q15b Batch mensual y nocturno"]
    V211b --> Q15b
```

## Convenciones compartidas

- **Las de [[Plan de implementación - Calidad transversal]]** y del [[Protocolo de
  agentes]]: un agente por paquete en su propio worktree, rama
  `refactor/fase-q<NN>-<nombre>` desde `origin/develop`, PR con `--base develop`, merge
  solo del orquestador.
- **Contrato HTTP congelado.** Ningún paquete de este plan cambia el comportamiento de un
  endpoint. Si un paquete encuentra un endpoint mal protegido o un contrato roto, lo
  documenta como hallazgo (y en [[Deuda técnica y gaps de QA]]); el arreglo va en un PR
  aparte, salvo que el orquestador lo autorice en el mismo.
- **Código de prueba fuera del jar de producción.** Todo lo que exista solo para probar
  (controladores de control del reloj, disparo de jobs, captura de mails, seeds) vive en
  `backend/src/test/**` y se levanta con `spring-boot:test-run`. Nada de `@Profile("e2e")`
  en `src/main`.
- **Identificadores en inglés, cero comentarios** en código nuevo, incluidos los specs de
  Playwright y los scripts de k6 (reglas del `CLAUDE.md` del repo). Los nombres de
  `test(...)` de Playwright también en inglés.
- **Semáforo de CI local** ([[Protocolo de agentes]], sección "Semáforo de CI"): una
  corrida E2E o de carga local **ocupa un turno del semáforo igual que un `./mvnw clean
  verify`**, porque levanta Postgres en Testcontainers + backend + navegador o k6. Al
  terminar, `pgrep -f "spring-boot|playwright|k6"` vacío y `docker ps` sin contenedores
  huérfanos del paquete.
- **Testcontainers siempre**, nunca la base de desarrollo del usuario ni la de la rama
  demo (puerto 5433). La base de cada corrida es descartable.
- **Credenciales de prueba**: las de `docs/context/test-users.md` (`Test1234` en una base
  creada por seed). Nunca credenciales reales; el `NVD_API_KEY` de Q11 va como secret de
  GitHub, no en el repo.
- **Actualizar `docs/context/testing.md`**: cada paquete, al mergear, pasa su fila del
  mapa de herramientas de "Propuesto" a "En uso" y agrega la subsección de cómo se corre.
  Q14 además reemplaza el párrafo "E2E real contra navegador (Playwright): no está en el
  alcance de esta fase".

## Qué corre en GitHub y qué en local (decisión de Gabriel, 8-oct-2026)

El plan tiene ~1000 minutos de Actions por mes y el CI actual ya los superaba (~3000 min en 8 días, medido). Decisión: **las pruebas pesadas corren solo en local**, con el semáforo de CI, nunca en Actions; los tests **no se borran** después de encontrar bugs (sacarlos de GitHub ahorra lo mismo y conserva la regresión). En GitHub queda solo lo barato. Ver también la regla "un solo push por ronda" del [[Protocolo de agentes]] y el PR #183 (recorte del CI).

| Prueba | GitHub, en cada PR | Local (script `scripts/system-tests.sh`, con semáforo) | Cuándo es obligatoria en local |
|---|---|---|---|
| Matriz de autorización (Q12) | Sí, dentro de `verify` (+1 a 2 min al job `backend`) | — | — |
| Instantánea OpenAPI + `oasdiff breaking` (Q13a) | Sí (+~50 s) | — | — |
| Validación de MSW contra el spec (Q13b) | Sí, dentro de `npm run test` (+10 a 30 s) | — | — |
| `npm audit --omit=dev` (Q11) | Sí, en el job `frontend` (+10 s) | — | — |
| OWASP Dependency-Check (Q11) | **No** | Sí, con `NVD_API_KEY` en el entorno de Gabriel | PR que toca `pom.xml`; antes de cada release; una vez por semana |
| Playwright (Q14) | **No** | Sí | PR que toca un flujo crítico (registro, solicitud, aprobación, pago, emisión); antes de cada release |
| k6 + harness batch (Q15) | **No** | Sí | PR que toca emisión, pipeline nocturno o locks de cuenta corriente; antes de cada release |

El agente que implementa reporta en el PR la salida del script local (resumen y exit code) cuando el criterio de `docs/context/testing.md` lo exige; el orquestador no mergea sin ese reporte. Costo extra en Actions de esta fase: ~2 a 3 min por PR de backend, sin workflows nocturnos.

## Diagrama cross-paquete: qué capa atrapa qué

```mermaid
flowchart TB
    subgraph PR["Cada PR"]
      V["./mvnw clean verify<br/>JUnit · Testcontainers · Karate · ArchUnit · Modulith<br/>+ Q12 matriz + Q13a instantánea"]
      D["oasdiff breaking (Q13a)"]
      F["npm run test<br/>Vitest + RTL + MSW<br/>+ Q13b validación contra spec"]
      A["npm audit (Q11)"]
    end
    subgraph L["Local, con semáforo (nunca en Actions)"]
      E["Playwright (Q14)"]
      DC["Dependency-Check (Q11)"]
      K["k6 + harness batch (Q15)"]
    end
```

## Hallazgos de la verificación contra el código (afectan a varios paquetes)

1. **No hay pantalla para aprobar solicitudes de carrera.** `POST
   /program-enrollment-applications/{id}/approve` existe
   (`ProgramEnrollmentApplicationController.java:118`, roles PRECEPTOR o ADMINISTRATIVO,
   no DIRECTOR), pero ningún archivo de `frontend/src` fuera de los mocks lo llama. El
   flujo "solicitud → aprobación" no se puede recorrer entero en el navegador hoy (Q14b).
2. **D-227, D-228 y D-229 todavía no están implementadas** (registro: "no implementada
   (PR #180)"). El flujo de matrícula de ingreso del E2E depende de ese PR y del front de
   V2-02d2.
3. **La emisión mensual no tiene disparador HTTP**: solo
   `MonthlyInstallmentIssuanceJob.run()` con `@Scheduled(cron = "0 0 4 1-5 * *")` y
   `@SchedulerLock(lockAtMostFor = "PT30M")` (`MonthlyInstallmentIssuanceJob.java:72-73`).
   E2E y carga necesitan un disparador de prueba (fuera de `src/main`).
4. **El rate limit de login es por IP y en memoria** (`LoginRateLimiter.java:86`,
   capacidad 10/min, `application.properties:60-61`). Toda corrida de E2E o de carga
   desde una sola IP lo agota: hay que subir la capacidad en el perfil de prueba.
5. **springdoc no está en el `pom.xml`** (Spring Boot 3.5.7): Q13a lo agrega.
6. **El front es JavaScript, no TypeScript** (`frontend/package.json`, sin `typescript`),
   así que "tipos generados" no sirven como red de seguridad: la validación tiene que ser
   en tiempo de ejecución de los tests (Q13b).
7. **Las cuentas `.demo` del seed local no tienen datos académicos**
   (`docs/context/test-users.md`, sección 2). E2E y carga necesitan su propio seed.

## Preguntas abiertas (dependen de Gabriel)

Numeradas porque los documentos de cada paquete las citan por número.

1. **Minutos de GitHub Actions.** ¿Qué plan tiene el repo y cuántos minutos por mes se
   pueden dedicar a esto? Con la propuesta, ~700 min/mes extra. ¿El smoke de Playwright
   (~8 min) corre en **todo** PR, o solo de noche + etiqueta `e2e` + PRs `release/*`
   (propuesta por defecto)?
2. **`NVD_API_KEY`.** ¿Lo creás (gratis, en nvd.nist.gov) y lo cargás como secret del
   repo? Sin él, Q11 no puede mergear con tiempos razonables.
3. **Pasos del E2E sin pantalla.** Aprobar una solicitud de carrera, pedir una excepción
   al director y verificar la deuda de un egreso no tienen pantalla hoy. ¿Q14b los hace
   por API (`@api-step`, propuesta) o espera a que existan? ¿Están planificadas esas
   pantallas? Relacionado: la aprobación de solicitudes de carrera hoy es de
   **PRECEPTOR o ADMINISTRATIVO**, no del director; ¿es lo buscado?
4. **Celdas sospechosas de la matriz (Q12).** La matriz congela lo que el código hace hoy.
   ¿Quién revisa la lista de hallazgos y en qué PR se corrigen? En particular: las
   lecturas de catálogo (`GET /programs`, `/courses`, `/terms`, `/subjects`, …) quedan
   abiertas a **cualquier autenticado**, incluido un alumno sin rol todavía. ¿Es
   intencional?
5. **Cambios de contrato incompatibles.** ¿Se permite mergear un cambio incompatible con
   la etiqueta `contract-break-approved` (siempre con el front adaptado en el mismo PR), o
   se prohíbe y todo cambio tiene que ser compatible (agregar, deprecar, después borrar)?
6. **Alcance de seguridad.** ¿Entra OWASP ZAP (escaneo dinámico baseline contra la app
   levantada, nocturno) y/o Dependabot/Renovate en esta fase, o quedan fuera? La spec los
   deja fuera.
7. **(Resuelta 8-oct: no hay nocturno en Actions; todo lo pesado es local.)** ~~Nocturno en rojo.~~ ¿Cómo te enterás: mail de GitHub (por defecto), un issue
   automático por falla, o lo revisa el orquestador al arrancar cada sesión?
8. **Swagger UI.** ¿Se expone en el perfil `local` para explorar la API (además de
   Bruno), o solo el JSON del spec?
9. **Seed compartido.** ¿Q14a construye su seed de sistema y V2-13 (seed demo v2) lo
   reutiliza, o Q14a espera a V2-13? Hoy no hay ningún alumno con datos académicos y
   contraseña conocida (`test-users.md`, "Brecha conocida").
10. **Volumen real.** ¿Cuántos alumnos activos, inscripciones con plan mensual,
    comisiones y usuarios concurrentes en el pico tiene un instituto grande hoy y en el
    horizonte de venta ([[Épica 19 - Venta multi-instituto]])? Los 10.000 de Q15 son una
    propuesta.
11. **Entorno de carga.** ¿Los umbrales se validan en tu máquina como entorno de
    referencia (propuesta), en un runner dedicado, o en un entorno parecido a producción?
    ¿Dónde y con qué tamaño de Postgres va a correr producción?
12. **Umbrales como gate.** ¿Los umbrales de Q15 son bloqueantes para un release o
    informativos? ¿Hay un objetivo de negocio para la emisión (por ejemplo, "facturas
    visibles antes de las 8:00 del día 1")?
13. **Cuándo arrancar.** Q11 y Q13a no dependen de nada: ¿se encolan ya en el pool, en
    paralelo con el Motor v2, o esperan? Q13a conviene antes de V2-02d2.
