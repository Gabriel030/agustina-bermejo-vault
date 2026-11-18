---
proyecto: agustina-bermejo-app
tipo: deuda técnica
estado: activo
---

# Deuda técnica y gaps de QA

Inconsistencias o limitaciones reales del backend encontradas durante el
backfill de cobertura de QA (Karate + Bruno, ver `qa/bruno/BACKFILL.md` en
el repo) — no son bugs bloqueantes que hayan impedido mergear el PR donde
se encontraron, pero son decisiones o comportamientos que conviene revisar
antes de construir una feature nueva que dependa de ellos, o resolver
explícitamente en una fase futura. Cada entrada nueva se agrega acá en el
momento en que se encuentra, no se acumula en memoria para "documentar
después".

## 1. DNI duplicado da 400, no 409

- **Encontrado en**: backfill de Gestión de personas, [Gabriel030/agustina-bermejo-app#17](https://github.com/Gabriel030/agustina-bermejo-app/pull/17).
- **Qué pasa**: al dar de alta un `Staff` o un `Prospect` con un DNI que ya
  existe, el backend responde `400` (`DniAlreadyExistsException`) — pero
  el resto de los casos de "ya existe" en el sistema (username/email
  duplicado en `/auth/register`, nombre de materia repetido, etc.)
  responden `409 Conflict`, que es semánticamente el status correcto para
  un conflicto de unicidad.
- **Impacto**: un cliente HTTP que trate `400` y `409` de forma distinta
  (ej. "400 = reintentar con datos corregidos" vs. "409 = ya existe,
  ofrecer buscar el registro existente") va a manejar mal este caso
  puntual sin saber que es una excepción a la convención general.
- **Acción sugerida**: unificar `DniAlreadyExistsException` al grupo de
  excepciones que mapean a 409 en `GlobalExceptionHandler.java`, salvo que
  haya una razón de negocio para mantenerlo en 400 que no quedó
  documentada en el código.

## 2. No hay endpoint que exponga el id de `Instructor`

- **Encontrado en**: backfill de Estructura académica y oferta,
  [Gabriel030/agustina-bermejo-app#20](https://github.com/Gabriel030/agustina-bermejo-app/pull/20).
- **Qué pasa**: `StaffResponse.id` (la respuesta de `POST/PUT /staff`) es
  el id de `Person`, no el de `Instructor` — documentado así a propósito
  en el código (`StaffResponse.java`, porque `PRECEPTOR` no tiene entidad
  propia y `DOCENTE` sí, vía `Instructor`). No existe ningún `GET` que
  liste instructores o resuelva `Instructor.id` a partir de `Person.id`.
- **Impacto**: cualquier pantalla que necesite "elegir un docente para
  asignarlo a una comisión" (`AssignInstructorRequest.instructorId`) no
  tiene forma de resolver ese id solo con lo que devuelve el alta de
  staff — necesitaría un endpoint nuevo. Confirmado en QA: el backfill de
  Karate tuvo que agregar un fixture Java (`KarateFixtures.crearInstructor()`)
  porque Bruno, que solo puede hablar HTTP, no puede armar este caso.
- **Acción sugerida**: agregar `GET /instructors` (o incluir
  `instructorId` en `StaffResponse` cuando `role == "DOCENTE"`) antes de
  construir cualquier pantalla de asignación de comisiones — es un
  bloqueante real de UI, no solo de testing.

## 3. No se puede destagear un `ProgramSubject` de un grupo electivo vía API

- **Encontrado en**: backfill de Estructura académica y oferta,
  [Gabriel030/agustina-bermejo-app#20](https://github.com/Gabriel030/agustina-bermejo-app/pull/20).
- **Qué pasa**: `PUT /program-subjects/{id}` con
  `UpdateProgramSubjectRequest.electiveGroupId` en `null` explícito se
  ignora — `ProgramSubjectService.editarMateria` solo pisa campos
  no-nulos (semántica de "PATCH parcial": un campo ausente/null significa
  "no tocar", nunca "borrar este campo").
- **Impacto**: si un Administrativo tagea una materia con el grupo
  electivo equivocado, no hay forma de corregirlo por API — solo se
  puede tagear con OTRO grupo válido (que sí sobreescribe), pero no
  "sacarle" el grupo por completo. Tampoco se puede quitar un grupo
  electivo de la carrera (`DELETE /programs/{id}/elective-groups/{id}`)
  mientras siga en uso, así que ambas limitaciones se combinan: un tag
  mal puesto con un grupo que ya no se necesita queda sin salida vía API.
- **Acción sugerida**: decidir una semántica explícita para "borrar este
  campo" en `UpdateProgramSubjectRequest` (ej. un DTO separado
  `PATCH .../elective-group` con `null` como valor válido de "quitar", en
  vez de reusar el mismo record que también sirve para "no tocar").

## 4. Aprobar una excepción del Director no destraba la validación correspondiente

Ya documentado — no se duplica acá, solo se referencia:
[[Spec - Director, aprobaciones]] (Épica 3, Fase 4), sección "Contexto
verificado": *"Fase 4 del backend documentó explícitamente que aprobar una
excepción NO destraba automáticamente la validación correspondiente — es
deuda técnica conocida"*.

## 5. No hay endpoint que exponga el id de `EvaluationScheme`

- **Encontrado en**: backfill de Inscripciones académicas,
  [Gabriel030/agustina-bermejo-app#21](https://github.com/Gabriel030/agustina-bermejo-app/pull/21).
- **Qué pasa**: `CreateSectionRequest.evaluationSchemeId` (para
  `CourseSectionController`/`SubjectSectionController`) es opcional, y sin
  un `EvaluationScheme` asignado a la comisión, `GradeItemService`
  rechaza cualquier carga de nota con `NoEvaluationSchemeException`. No
  existe ningún endpoint de alta/listado para `EvaluationScheme` — la
  única fila sembrada en el sistema hoy sale de la migración V19, que
  solo altera la tabla, no inserta datos.
- **Impacto**: mismo tipo de gap que el de `Instructor` (entrada 2) — sin
  un endpoint de alta, no hay forma de que un Administrativo o Director
  defina un esquema de evaluación nuevo (cantidad de parciales/TPs, si
  hay final, ponderación, umbrales de regularidad/aprobación) desde
  ninguna pantalla. Bloqueante real para cualquier feature de "definir el
  esquema de evaluación de una comisión" (Docente, cargar notas, ya
  cubierta en Épica 3 — pero asume que el esquema ya existe). El backfill
  de Karate lo resolvió con un fixture Java + un repository nuevo
  (`EvaluationSchemeTestRepository`, solo de test).
- **Acción sugerida**: agregar `EvaluationSchemeController` con alta/
  edición/listado, `@PreAuthorize` para `DIRECTOR` (coherente con que el
  Director es quien define reglas académicas institucionales, mismo
  criterio que precios/mora en la Épica 8).

### Feature pedida por el usuario (2026-08-28): esquema de evaluación configurable, por materia y por carrera

El usuario pidió explícitamente poder definir, por materia, un set de
reglas — cantidad de parciales para aprobar, nota mínima que obliga a
rendir final, materias con final obligatorio vs. promocionales
(`hasFinal=false`), cantidad de TPs — visible para Docente, Director y
Administrativo, y preguntó específicamente quién debería poder
modificar qué.

**Hallazgo de modelo, importante antes de implementar**: hoy
`EvaluationScheme` se asigna a nivel **comisión** (`SubjectSection.
evaluationSchemeId`), no a nivel materia ni carrera. Y ya está
documentado como decisión de diseño explícita (ver
[[Spec - Estructura académica]]) que **una comisión de materia no
referencia ningún `Program`** — la misma comisión puede ser compartida
por alumnos de carreras distintas (`SubjectSectionControllerTest`,
caso "compartido por dos carreras queda como una sola fila"). Esto
choca directo con el pedido de "esto debe poder modificarse por
carrera": si dos carreras comparten una comisión pero cada una quisiera
un esquema de evaluación distinto para su alumnado, el modelo actual no
tiene dónde colgar esa diferencia — **queda como pregunta abierta a
resolver antes de diseñar la entidad**, no algo que se pueda decidir
solo. Opciones a evaluar cuando se retome: (a) el esquema se define por
`ProgramSubject` (carrera + materia) en vez de por comisión, y la
comisión resuelve "cuál de los esquemas de las carreras que la
comparten aplica" con alguna regla explícita; o (b) se acepta que una
comisión compartida entre carreras con reglas de evaluación distintas
no es un caso soportado, y se fuerza a tener comisiones separadas en
ese caso.

**Recomendación de permisos** (a confirmar con el usuario, no decidido
todavía):
- **Director**: dueño de la definición — crea/edita el esquema a nivel
  carrera+materia (`ProgramSubject`, si se resuelve la pregunta de
  modelo de arriba a favor de la opción (a)), incluye cantidad de
  parciales/TPs esperados, si hay final obligatorio, notas de corte de
  regularidad/aprobación. Mismo criterio ya establecido en el proyecto
  para otras reglas académicas/institucionales transversales (precios,
  mora y becas en la Épica 8; reparto de alta de roles en RF-DI-04) —
  el Director es quien define política, no quien opera el día a día.
- **Administrativo**: solo lectura — coordina/reporta sobre el esquema
  ya definido, no lo modifica (mismo patrón que el resto del sistema:
  Administrativo ejecuta procesos, no fija reglas académicas).
- **Docente**: solo lectura sobre las reglas de aprobación en sí
  (cantidad de parciales/TPs, nota de corte, final obligatorio o no) —
  cambiarlas después de que la cursada arrancó rompería la consistencia
  de cómo se evaluó a alumnos que ya cursaron. Si en el futuro hace
  falta que el Docente tenga algún margen, sería sobre el contenido
  operativo de SU comisión (ej. fechas de cada parcial), no sobre las
  reglas de aprobación — pero eso no es parte de `EvaluationScheme` hoy
  y no está pedido explícitamente.

**Criterios de aceptación** (borrador, para cuando se retome como spec
formal vía la skill `spec-writing`):
- Dado que el Director define un esquema de evaluación para una
  materia dentro de una carrera (2 parciales, 1 TP, final obligatorio,
  nota mínima de regularidad 4, nota mínima de aprobación 6), cuando se
  crea una comisión de esa materia dentro de esa carrera, entonces la
  comisión toma ese esquema por defecto, sin que Administrativo o
  Preceptor tengan que tipearlo a mano.
- Dado que el Director marca una materia como promocional
  (`hasFinal=false`), cuando el promedio de los parciales de un alumno
  supera la nota de aprobación, entonces la cursada pasa a `APPROVED`
  directo, sin pasar por un final pendiente (ya es el comportamiento
  real de `GradeItemService.calcularResultado` hoy — falta la
  superficie de configuración, no la lógica).
- Dado que un Docente consulta el esquema de evaluación de su propia
  comisión, entonces lo ve completo de solo lectura (parciales/TPs
  esperados, final obligatorio o no, notas de corte), sin ningún
  control para editarlo.
- Dado que un Administrativo o un Docente intentan crear/editar un
  esquema de evaluación por API, entonces el sistema responde `403`
  (exclusivo del Director).
- Dado que la misma materia es compartida por dos carreras con
  esquemas de evaluación distintos, cuando se crea una comisión de esa
  materia, entonces [**pendiente de definir** — depende de cómo se
  resuelva la pregunta de modelo de arriba].

## 6. El rate limiter de `/auth/register` puede romper el gate de CI si la suite de Karate crece sin cuidado

- **Encontrado en**: backfill de Inscripciones académicas,
  [Gabriel030/agustina-bermejo-app#21](https://github.com/Gabriel030/agustina-bermejo-app/pull/21) — no es un gap de la
  API en sí, es una nota operativa sobre cómo escribir features de Karate
  a futuro.
- **Qué pasa**: `auth.rate-limit.register.capacity=20` (refill 20/min,
  `application.properties`) no tiene override en el perfil `test`. El CI
  corre `./mvnw clean verify`, una sola JVM para toda la suite — todos los
  `POST /auth/register` de todos los tests (Karate + JUnit) comparten el
  mismo bucket. Confirmado con un caso real: agregar 4 llamadas a
  `/auth/register` en un feature nuevo hizo fallar el `mvn test` completo
  con `429` (aislado, el feature pasaba 23/23 — el problema era el volumen
  acumulado de TODA la suite, no el feature en sí).
- **Impacto**: cada feature de Karate nuevo que registra alumnos por
  `/auth/register` acerca la suite completa al límite. Es cuestión de
  tiempo hasta que un backfill futuro (o varios acumulados) lo vuelvan a
  romper.
- **Acción sugerida, ya aplicada como mitigación puntual en este PR**:
  preferir `KarateFixtures.crearAlumnoConfirmado(...)` (Java directo, no
  pasa por el endpoint real) para cualquier escenario que solo necesite
  un alumno con token — reservar `/auth/register` real para los
  features que específicamente testean ESE endpoint (Auth, Autoservicio
  de alta). Si a pesar de eso la suite se vuelve a acercar al límite,
  la solución de fondo es un override de
  `auth.rate-limit.register.capacity` más alto en
  `application-test.properties` (cambio de config, no de contenido de
  test — requiere decisión explícita, no se hace de forma unilateral en
  un PR de backfill).

## 7. No hay forma de obtener credenciales de Docente funcionales solo por HTTP

- **Encontrado en**: backfill de Evaluación y asistencia,
  [Gabriel030/agustina-bermejo-app#22](https://github.com/Gabriel030/agustina-bermejo-app/pull/22).
- **Qué pasa**: `POST /staff` con `role: "DOCENTE"` sí crea el `Instructor`
  asociado, pero deja `Person.password` en `null` (mismo criterio que
  todo alta de staff — dispara `authService.requestPasswordReset(...)`).
  La única forma de que ese Docente pueda loguearse es completar el
  flujo real de `forgot-password`/`reset-password`, que exige leer el
  token de un email — no hay ningún endpoint de test/dev que lo exponga
  por HTTP.
- **Impacto**: combinado con la entrada 5 (`EvaluationScheme` sin
  endpoint), esto deja **completamente fuera del alcance de Bruno**
  cualquier flujo que dependa de un Docente autenticado —
  `AttendanceController` y `GradeItemController` enteros. Karate lo
  resuelve con un fixture Java (`KarateFixtures.crearDocenteConToken()`)
  que genera el JWT directo sin pasar por login; Bruno, que solo puede
  hablar HTTP, no tiene ningún camino equivalente. No es solo un
  problema de testing: cualquier flujo futuro de "un admin de QA/soporte
  necesita loguearse como tal usuario para reproducir un bug" tiene el
  mismo problema.
- **Acción sugerida**: si alguna vez se necesita este flujo fuera de
  tests (soporte, impersonación), evaluar un endpoint de "generar
  credenciales temporales" gateado por rol Administrativo/Director —
  no confundir con debilitar el flujo de alta real, que está bien como
  está por seguridad.

## 8. `maxFinalExamAttempts` (tope de reintentos a una mesa) no es configurable vía API

- **Encontrado en**: backfill de Evaluación y asistencia,
  [Gabriel030/agustina-bermejo-app#22](https://github.com/Gabriel030/agustina-bermejo-app/pull/22).
- **Qué pasa**: `ExamBoardRegistrationService` respeta
  `Subject.maxFinalExamAttempts`/`CourseSubject.maxFinalExamAttempts`
  (si no es `null`, bloquea con `MaxExamAttemptsExceededException` al
  superarlo) pero ni `CreateSubjectRequest` ni `UpdateSubjectRequest`
  (`SubjectController`) exponen ese campo — hoy es imposible setearlo
  por HTTP, así que en la práctica el tope nunca se activa en ningún
  ambiente que solo use la API.
- **Impacto**: menor que las demás entradas (la regla de negocio en sí
  ya está implementada y probada a nivel service, ver
  `ExamBoardRegistrationServiceTest`) pero es una feature de producto
  (RF asociado a límite de reintentos) que no se puede administrar
  desde ninguna pantalla hoy.
- **Acción sugerida**: agregar `maxFinalExamAttempts` a
  `CreateSubjectRequest`/`UpdateSubjectRequest` (y su equivalente de
  `CourseSubject`) cuando se retome la pantalla de gestión del plan de
  estudios.

## 9. No hay endpoint para listar los documentos ya subidos de una `ProgramEnrollmentApplication`

- **Encontrado en**: implementación de [[Detalle de solicitud]] (Épica 7
  Fase 2, frontend).
- **Qué pasa**: `ProgramEnrollmentApplicationController` solo tiene
  `POST /me/program-enrollment-applications/{id}/documents` (subir) — no
  existe ningún `GET` que liste los `StudentDocument` ya asociados a una
  solicitud. El backend sí persiste los archivos (`FileStorageService`,
  mismo patrón que Prospecto), pero no hay forma de leerlos de vuelta por
  HTTP.
- **Impacto**: la pantalla "Detalle de solicitud" solo puede mostrar el
  estado "subido"/"sin subir" de cada documento (DNI, Analítico de
  secundario, Foto) **durante la sesión del navegador en la que se
  subió** — al recargar la página, los 3 slots vuelven a "sin subir"
  aunque el archivo ya esté guardado. Un alumno que sube un documento, se
  va, y vuelve más tarde no tiene forma de saber (desde la UI) qué ya
  subió sin volver a intentarlo (el backend igual reemplaza el documento
  del mismo tipo si se resube, así que no rompe nada — solo es una mala
  señal visual).
- **Acción sugerida**: agregar `GET
  /me/program-enrollment-applications/{id}/documents` (lista de
  `StudentDocumentResponse`, mismo DTO que ya existe) a
  `ProgramEnrollmentApplicationController`, o exponer los documentos como
  parte de `ProgramEnrollmentApplicationResponse` directamente. Mismo
  criterio que `ProspectController` debería tener este mismo gap — no se
  auditó ese lado todavía.

## 10. [RESUELTO] El Sidebar no colapsaba en mobile — la convención responsive estaba escrita pero no implementada

- **Dónde se encontró**: verificando el Catálogo de Épica 7 Fase 3 en 495px
  de ancho (primera vez que se audita cualquier pantalla del proyecto en
  mobile real, no solo con clases responsive sin probar).
- **Qué pasaba**: `docs/context/frontend.md` documentaba la convención
  ("el sidebar fijo... es el layout `lg:`... en mobile/tablet colapsa a
  una bottom tab bar") pero `Sidebar.jsx`/`RoleShell.jsx` nunca
  implementaron ese colapso — el sidebar renderizaba su ancho fijo
  completo (`w-64`, 256px) en cualquier viewport. En una pantalla de
  495px eso dejaba apenas ~164px para el contenido principal.
- **Resolución**: implementado en la misma sesión de UX del wizard de
  inscripción — `RoleShell.jsx` pasa a `flex-col` por debajo de `lg:` y el
  Sidebar (`hidden lg:flex`) se reemplaza por `MobileMenu.jsx`, un menú
  hamburguesa (drawer lateral con radix-ui Dialog, mismos `items` que ya
  recibe cada `*Layout.jsx`). Nota: la convención original documentada acá
  pedía una **bottom tab bar**, no un hamburguesa — se implementó así una
  primera vez, pero el usuario pidió explícitamente el patrón hamburguesa
  en su lugar; `docs/context/frontend.md` y el Documento maestro ya quedaron
  actualizados con la decisión final, no hace falta volver a esta entrada.

## 11. `Promotion` (Fase 6.5): sin forma de revocar una redención, sin detectar beneficio perdido por baja de enrollment

- **Encontrado en**: auditoría cruzada de la implementación de Fase 6.5
  ([[Fase 6.5 - Promociones]], PR #42).
- **Qué pasa**: tres huecos de producto, ninguno bloqueante para el PR:
  (1) no existe ningún endpoint/método para revertir una
  `PromotionRedemption` ya otorgada a un alumno puntual — si el Director
  detecta que se otorgó por error o por fraude, hoy no hay forma de
  sacarle el beneficio sin tocar la base directamente; (2)
  `PromotionService.findLostBenefits()` solo detecta beneficio de
  promoción sin consumir cuando el alumno CAMBIA de plan de pago
  (`PaymentPlanSelection.effectiveTo != null`) — si en cambio se da de
  baja del enrollment completo (`darDeBaja`), la selección nunca se
  cierra, así que ese beneficio perdido no aparece en el reporte aunque
  tampoco se siga aplicando (no hay fuga de descuento, solo falta de
  visibilidad); (3) no hay forma de editar los `PromotionBenefit` de una
  `Promotion` ya creada — solo crear y cerrar. Este último parece
  deliberado (inmutable tras creación, mismo criterio que otras entidades
  de configuración del dominio de facturación) pero no está declarado
  explícitamente en ningún lado.
- **Impacto**: bajo — son casos de gestión manual poco frecuentes
  (revocar por fraude, dar de baja con promoción activa), no afectan el
  cálculo de facturación del camino normal.
- **Acción sugerida**: confirmar con el dueño del producto si (1) y (2)
  ameritan resolverse en una fase futura (candidato natural: junto con
  [[Fase 6.11 - Productos, cobro manual y observabilidad]], que ya toca
  el reporting de facturación), y si (3) es efectivamente la decisión de
  diseño esperada — de ser así, dejarlo escrito en la spec de la fase.

## 12. Los jobs `@Scheduled` son todos diarios — grano insuficiente para el envío programado

- **Encontrado en**: Fase 5.2 de avisos, [Gabriel030/agustina-bermejo-app#102](https://github.com/Gabriel030/agustina-bermejo-app/pull/102), al planificar la Fase 5.3.
- **Qué pasa**: los cuatro jobs programados del backend corren una vez por
  día: `CourseEnrollmentWaitlistExpiryJob` y
  `SectionEvaluationConfigReminderJob` a las 08:00, `InvoiceOverdueSweepService`
  a las 03:00 y `EnrollmentBillingComplianceSweepService` a las 03:01 (todos
  `cron = "0 0 H * * *"` con `zone = "${app.timezone}"` desde la Fase 5.0).
- **Impacto**: bloqueante para el **envío programado de avisos** (Fase 5.3).
  Un docente que programa un aviso para las 14:30 no puede esperar al
  barrido de la mañana siguiente: el aviso llegaría con hasta 24 h de
  retraso y ya sin sentido ("cambio de aula del jueves" avisado el viernes).
- **Acción sugerida**: la Fase 5.3 necesita su propio job con grano de
  minutos (`fixedDelay` o `cron` cada 1-5 min) tomando los avisos cuyo
  `scheduledFor` ya pasó y siguen sin enviar. No reusar la cadencia diaria.

## 13. `SectionEvaluationConfig` tiene columnas fijas pero `EvaluationScheme` es libre

- **Encontrado en**: Fase 5.2 de avisos, [Gabriel030/agustina-bermejo-app#102](https://github.com/Gabriel030/agustina-bermejo-app/pull/102).
- **Qué pasa**: `EvaluationScheme` define `examCountExpected` y
  `tpCountExpected` como enteros libres (una materia puede tener 2 parciales
  y 5 TPs), pero `SectionEvaluationConfig` tiene **columnas fijas** para 4
  parciales, 3 TPs y 2 llamados. Las dos fuentes pueden contradecirse.
- **Impacto**: la segmentación por instancias (Fase 5.2) lee el conteo de
  `EvaluationScheme`, así que ofrece exactamente las instancias declaradas
  — pero si una comisión declara 5 TPs, `SectionEvaluationConfig` no tiene
  dónde configurar el quinto. El desvío ya está en producción; la
  segmentación solo lo hizo visible.
- **Acción sugerida**: decidir cuál de las dos es la fuente de verdad antes
  de construir cualquier pantalla que configure instancias de evaluación.
  Lo natural es normalizar `SectionEvaluationConfig` a filas
  (una por instancia) en vez de columnas, pero es una migración con datos.

## 14. Una request sin sesión devuelve 403, no 401

- **Encontrado en**: Fase 5.1 de avisos, [Gabriel030/agustina-bermejo-app#99](https://github.com/Gabriel030/agustina-bermejo-app/pull/99).
- **Qué pasa**: pegarle a un endpoint protegido **sin** header
  `Authorization` responde `403 Forbidden`, no `401 Unauthorized`. Es el
  comportamiento por defecto de Spring Security cuando no hay
  `AuthenticationEntryPoint` configurado, y está así en toda la app.
- **Impacto**: (1) un cliente HTTP no puede distinguir "no estás logueado,
  mandá a login" de "estás logueado pero no te da el rol", que es
  justamente la decisión que toma un interceptor de frontend; (2) un token
  **expirado** también cae en este camino, así que un 403 puede significar
  "tu sesión venció" — nos costó una hora de diagnóstico en la Fase 5.2,
  donde una corrida de Karate quedó 83 min colgada (la máquina se
  suspendió), el JWT venció a mitad de un escenario y el fallo se leyó como
  un problema de permisos.
- **Acción sugerida**: configurar un `AuthenticationEntryPoint` que devuelva
  401 y dejar 403 solo para autorización insuficiente. Los tests de Karate
  que hoy fijan 403 para "sin sesión" tienen un comentario explicando que
  documentan el comportamiento real, no el deseado — hay que actualizarlos
  junto con el cambio.

## 15. `KarateSuiteTest` registra las carpetas de features a mano

- **Encontrado en**: Fase 5.1 de avisos, [Gabriel030/agustina-bermejo-app#99](https://github.com/Gabriel030/agustina-bermejo-app/pull/99).
- **Qué pasa**: `KarateSuiteTest` tiene un `@Test` por carpeta con un
  `Karate.run("classpath:karate/<carpeta>")` escrito a mano. Hoy están las
  9 carpetas de features registradas (la décima, `helpers`, no tiene
  features y queda afuera con razón), así que **no hay un gap abierto** —
  pero el diseño es un footgun.
- **Impacto**: un `.feature` en una carpeta nueva **no corre y nadie se
  entera**: el CI queda verde, el reporte no lo menciona y parece cobertura
  que en realidad no existe. Ya pasó en la Fase 5.1: `karate/avisos` se
  escribió completo y no se ejecutó hasta que se agregó `testAvisos()`.
- **Acción sugerida**: reemplazar los `@Test` manuales por un único
  `Karate.run().relativeTo()` o un `@Karate.Test` que descubra
  `classpath:karate` entero, excluyendo `helpers` por tag o por nombre.

## 16. Cuatro `NotificationType` no tienen etiqueta en el frontend

- **Encontrado en**: Fase 5.1 de avisos, [Gabriel030/agustina-bermejo-app#99](https://github.com/Gabriel030/agustina-bermejo-app/pull/99).
- **Qué pasa**: `NotificationType` tiene 14 valores; `frontend/src/lib/notificaciones.js`
  mapea 10. Sin etiqueta quedan `ATTENDANCE_CHANGE_REQUEST_APPROVED`,
  `ATTENDANCE_CHANGE_REQUEST_REJECTED`, `COURSE_WAITLIST_EXPIRED` y
  `SUSPENSION_LIFTED`.
- **Impacto**: si el backend emite una de esas cuatro, la campanita la
  muestra con el fallback en vez de un texto en castellano. Las cuatro son
  situaciones reales (aprobar/rechazar un pedido de cambio de asistencia,
  vencimiento de lista de espera, levantar una suspensión), no tipos
  muertos.
- **Acción sugerida**: completar las cuatro etiquetas y tonos en
  `lib/notificaciones.js`. Aparte, considerar un test que falle cuando el
  enum del backend crezca sin su etiqueta — es el único lugar donde el
  desfase no se nota hasta que un usuario ve el fallback.

## 17. El legajo se llama `legajo` en la API y `file` en la entidad

- **Encontrado en**: Fase 5.2 de avisos, [Gabriel030/agustina-bermejo-app#102](https://github.com/Gabriel030/agustina-bermejo-app/pull/102).
- **Qué pasa**: el dato sale de un solo lugar (`Person.file`, no hay dos
  fuentes), pero el contrato HTTP lo expone con **dos nombres distintos**:
  `PersonResponse.legajo` y `StudentRecordResponse.legajo` en castellano
  (DTOs previos al refactor de idioma), y `AudienceStudentResponse.file` en
  inglés (DTO nuevo, que sigue la convención vigente).
- **Impacto**: el frontend tiene que acordarse de cuál nombre usa cada
  endpoint para el mismo dato. Es exactamente la clase de desprolijidad que
  el refactor de idioma del backend dejó pendiente a propósito en los DTOs.
- **Acción sugerida**: cuando se toquen esos DTOs por otro motivo,
  unificar a `file`. No vale una migración de contrato solo por esto, pero
  **cualquier DTO nuevo debe usar `file`**, no `legajo`.

## 18. El `Dialog` es demasiado translúcido, sobre todo en modo oscuro

- **Encontrado en**: diseño del mockup de Avisos del docente (Épica 5).
- **Qué pasa**: `DialogContent` usa `bg-popover`, que resuelve a `--surface`:
  `oklch(96% 0.006 240 / 0.7)` en claro y `oklch(26% 0.02 260 / 0.55)` en
  oscuro. El overlay detrás es apenas `bg-black/10`. Con 55 % de opacidad y
  un velo del 10 %, el contenido de la página se ve **a través** del modal.
- **Impacto**: en modo oscuro el texto del modal compite con lo que hay
  detrás y cuesta leerlo. Afecta a **todos** los diálogos de la app, no a
  una pantalla: es un token del sistema de diseño, no un bug local.
- **Acción sugerida**: darle al `Dialog` una superficie propia más opaca
  (un `--surface-modal` con alpha ≥ 0.9) y subir el overlay a `bg-black/40`,
  en vez de parchear cada uso. Está anotado también en
  [[Componentes - Vidrio Líquido]].

## 19. `--warning` como color de texto no llega al contraste AA en modo claro

- **Encontrado en**: diseño del mockup de Avisos del docente (Épica 5).
- **Qué pasa**: `--warning` en claro es `oklch(66% 0.15 78)`; sobre
  `--surface` (`oklch(96% …)`) da **2,8:1**, por debajo del 4,5:1 que pide
  WCAG AA para texto normal (y del 3:1 para texto grande o un ícono). En
  oscuro el mismo par da 7,1:1, así que el problema es solo del tema claro.
  Aparte, el texto blanco sobre los botones `gradient` queda cerca de 2:1
  en la parte más clara del gradiente.
- **Impacto**: cualquier `StatusPill` o texto de advertencia en tono
  `warning` es difícil de leer en claro — el tono que justamente se usa
  para lo que hay que notar.
- **Acción sugerida**: bajar la `L` de `--warning` en el tema claro (a
  ~52-55 %) o reservarlo para fondos (`--warning-bg`) con el texto en
  `--ink`. Verificar con un medidor de contraste, no a ojo. Los botones
  `gradient` necesitan revisión aparte (sombra de texto o un gradiente que
  no aclare tanto).

## 20. Todo el backend usa `LocalDateTime` sin zona — mitigado, no resuelto

- **Encontrado en**: Fase 5.0 de avisos, [Gabriel030/agustina-bermejo-app#94](https://github.com/Gabriel030/agustina-bermejo-app/pull/94).
- **Qué pasa**: hay ~137 archivos con `LocalDateTime` y ninguno con
  `OffsetDateTime`/`ZonedDateTime`. La Fase 5.0 **mitigó** el problema
  fijando la zona de la aplicación (`ApplicationTimeZone`, `app.timezone`,
  `spring.jackson.time-zone`, `zone` en los cuatro cron), así que todo el
  sistema interpreta esas fechas en `America/Argentina/Buenos_Aires` sin
  importar el `TZ` del host. Pero el tipo sigue sin llevar la zona encima.
- **Impacto**: mientras haya una sola institución en un solo huso, no se
  nota. El día que haya instituciones en husos distintos, cada
  `LocalDateTime` guardado queda ambiguo retroactivamente y no hay forma de
  saber en qué zona se escribió.
- **Acción sugerida**: no migrar ahora (es transversal a todo el backend y
  sin multi-huso no paga). Sí dejarlo como **condición previa** de
  cualquier feature multi-institución con husos distintos, y usar
  `OffsetDateTime` en entidades nuevas donde el instante importe de verdad.
  Lección operativa ya escrita en `docs/context/testing.md`: el CI corre en
  UTC, así que todo lo que dependa de la zona se prueba con `TZ=UTC` en
  local antes del PR.

## 21. [RESUELTO] Tres endpoints que el frontend llama no existen en el backend (404)

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-02).
- **Resuelto en**: [PR #115](https://github.com/Gabriel030/agustina-bermejo-app/pull/115) (2026-10-03).
- **Qué pasaba**: el frontend llamaba tres rutas que el backend nunca expone:
  - `GET /me/payment-standing` — `frontend/src/hooks/useAlumno.js:8`
  - `GET /me/invoices/debt-summary` — `frontend/src/hooks/useAlumno.js:12`
  - `GET /students/{id}/payment-standing` — `frontend/src/hooks/useDirector.js:174`
- **Resolución**: `usePaymentStanding` adaptado a `GET /me/billing-standing` con un `select` que deriva `AL_DIA`/`MOROSO` del peor standing del array. `useDebtSummary` eliminado. `useEstadoDePago` adaptado a `GET /students/{id}/billing-overview` con el mismo `select`. Mocks de MSW actualizados en `AlumnoInicio.test.jsx`.

## 22. [RESUELTO] `VerificacionEmail.jsx` existe pero no tiene ruta registrada

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-02).
- **Resuelto en**: [PR #115](https://github.com/Gabriel030/agustina-bermejo-app/pull/115) (2026-10-03).
- **Qué pasaba**: `frontend/src/pages/VerificacionEmail.jsx` no aparecía en ningún `<Route>` de `AppRouter.jsx`. El link de verificación de email no tenía dónde caer.
- **Resolución**: agregada `<Route path="/verificar-email" element={<VerificacionEmail />} />` en el bloque público de `AppRouter.jsx`.

## 23. Carga de notas por docente: endpoints sin pantalla de frontend

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-02).
- **Qué pasa**: `POST /section-enrollments/{id}/grade-items` y `POST /course-section-enrollments/{id}/grade-items` existen en `evaluation/controller/GradeItemController` con `@PreAuthorize("hasRole('DOCENTE')")`, pero ningún componente del frontend los llama. El alumno puede ver sus notas (`TabNotas.jsx` consume el `GET` de `/me/...`), pero no hay forma de cargarlas desde ninguna pantalla.
- **Impacto**: el circuito de evaluación está incompleto — el backend tiene el endpoint y la lógica, pero el docente no tiene pantalla para usarlo. Combine con el gap #5 de este documento (`EvaluationScheme` sin endpoint de alta): incluso si hubiera pantalla, necesitaría un esquema de evaluación ya creado para funcionar.
- **Acción sugerida**: diseñar e implementar la pantalla de carga de notas del docente como una fase propia. Verificar que la comisión tenga un `EvaluationScheme` asignado antes de intentar cargar notas (o mostrar un estado de error accionable si no tiene).

## 24. Bandeja de solicitudes de inscripción: endpoints de staff sin pantalla

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-02).
- **Qué pasa**: `GET /program-enrollment-applications`, `POST /program-enrollment-applications/{id}/approve` y `.../reject` existen en `enrollment/controller/ProgramEnrollmentApplicationController` para `PRECEPTOR` y `ADMINISTRATIVO`, pero el frontend solo consume la variante `/me/program-enrollment-applications` (la vista del aspirante). No hay ninguna pantalla donde el staff pueda ver y gestionar las solicitudes entrantes.
- **Impacto**: el flujo de inscripción a una carrera queda cortado en la mitad — el alumno puede enviar la solicitud, pero ningún staff puede aprobarla o rechazarla desde la UI. El circuito solo puede completarse tocando la base directamente.
- **Acción sugerida**: diseñar e implementar la bandeja de solicitudes de inscripción para Preceptor y Administrativo. Es uno de los flujos referenciados desde el bloque "Pendientes" del tab Resumen de Gestión académica (mockup aprobado 2026-10-02).

## 25. El `Stepper` de `CursoWizard` nunca marca el paso activo

- **Encontrado en**: revisión de `ux-advisor` durante la Fase 5.5 de avisos,
  [Gabriel030/agustina-bermejo-app#110](https://github.com/Gabriel030/agustina-bermejo-app/pull/110).
- **Qué pasa**: `Stepper.jsx:13` resuelve el paso activo con
  `pasos.findIndex((p) => p.key === pasoActual)`, o sea espera **la key**. Pero
  `CursoWizard.jsx:265` calcula `PASOS.findIndex(...)` —un **índice numérico**—
  y se lo pasa como `pasoActual`. Comparar un número contra una key string
  nunca matchea: `findIndex` devuelve `-1` y **ningún paso queda marcado como
  activo** en esa pantalla. Verificado leyendo los dos archivos en
  `origin/develop`.
- **Impacto**: visual y de orientación — el usuario no ve en qué paso del
  wizard está. No rompe el flujo, por eso pasó desapercibido.
- **Acción sugerida**: pasar `state.paso` (la key) en vez del índice. Copiar la
  API como la usan `NuevoAlumno.jsx:167` e `InscripcionWizard.jsx:228`, que la
  usan bien. Revisar también `CarreraWizard` y `AdministrativoSubjectWizard`,
  que son hermanos y pueden tener el mismo error.

## 26. `sheet.jsx` importa `cn` de un paquete de npm que no es el nuestro

- **Encontrado en**: Fase 5.4 de avisos, al correr el CI local completo
  ([#106](https://github.com/Gabriel030/agustina-bermejo-app/pull/106)).
- **Qué pasa**: `components/ui/sheet.jsx:2` hace `import { cn } from "cn"`,
  mientras que **todos** los demás componentes de `ui/` usan
  `import { cn } from "@/lib/utils"`. El import roto se "resolvió" instalando
  un paquete de npm llamado `cn` —que es un CLI, trae `"bin": "bin/cn.mjs"`— y
  quedó declarado en `frontend/package.json`. Viene de la Fase 10.3
  ([#97](https://github.com/Gabriel030/agustina-bermejo-app/pull/97)).
- **Impacto**: una dependencia de más en el árbol y en el bundle por un typo, y
  un `cn` que no es el `clsx`+`tailwind-merge` del proyecto — o sea que las
  clases de Tailwind en `Sheet` no se mergean como en el resto de la app. Lo
  usan tres pantallas de gestión académica (`PanelCorrelativas`,
  `PanelAgregarMateria`, `PanelModulo`).
- **Nota**: `frontend.md` ya documenta esta trampa del CLI de shadcn
  ("dos veces generó imports rotos... un paquete `cn` falso en vez de
  `@/lib/utils`"), pero el caso concreto nunca se corrigió.
- **Acción sugerida**: cambiar el import a `@/lib/utils` y sacar `cn` de
  `package.json`. Es de dos líneas; lo que hay que verificar después es que
  `Sheet` siga viéndose igual en las tres pantallas.

## 27. Las fechas de `envio-programado.feature` son una bomba de tiempo

- **Encontrado en**: Fase 5.3 de avisos
  ([#103](https://github.com/Gabriel030/agustina-bermejo-app/pull/103)).
- **Qué pasa**: el feature de Karate usa `scheduledFor: '2026-12-01T08:00:00'`
  hardcodeado en 6 lugares, y `CreateAnnouncementRequest.scheduledFor` tiene
  `@Future`. El día que esa fecha quede en el pasado, esos escenarios empiezan
  a recibir 400 y **fallan solos**, sin que nadie haya tocado nada.
- **Impacto**: el CI se va a poner en rojo en diciembre de 2026 por un test que
  envejeció, no por un bug. Peor que la falla es el diagnóstico: parece una
  regresión del envío programado.
- **Acción sugerida**: calcular la fecha en el propio feature, por ejemplo
  `* def futuro = java.time.LocalDateTime.now().plusMonths(2).withNano(0).toString()`.
  Revisar de paso si hay otros features con fechas fijas futuras.

## 28. `LocalDateTime` en memoria contra Postgres: comparación frágil en tests

- **Encontrado en**: Fase 5.3 de avisos; el CI del runner falló con el mismo
  árbol que pasaba en verde en local
  ([#103](https://github.com/Gabriel030/agustina-bermejo-app/pull/103)).
- **Qué pasa**: `LocalDateTime.now()` devuelve **microsegundos en macOS y
  nanosegundos en el runner de Linux**, y Postgres guarda `timestamp` con
  precisión de microsegundos. Un test que compara un `LocalDateTime` en memoria
  contra el mismo valor leído de la base pasa en una máquina y falla en la
  otra.
- **Impacto**: es la tercera diferencia de entorno local/CI que muerde, después
  de la zona horaria (Épica 17 ya la cubre con `ApplicationTimeZone`) y del
  propio reloj. Corrido el CI local entero y en verde, **igual no se atrapa**.
- **Acción sugerida**: no es un bug del producto sino una regla de testing.
  Está escrita como tal: cuando un test persista un instante y lo compare,
  truncar a `ChronoUnit.MICROS` —la precisión que la base guarda de verdad— o
  comparar dos lecturas de la base entre sí. Conviene que `testing.md` lo
  levante junto a la lección de la zona horaria.

## 29. Trampa: Spring Boot apaga la exportación de métricas en los tests

- **Encontrado en**: Épica 17 Fase 1
  ([#113](https://github.com/Gabriel030/agustina-bermejo-app/pull/113)).
- **Qué pasa**: no es un bug, es comportamiento deliberado del framework y
  cuesta un rato descubrirlo. `spring-boot-test-autoconfigure` agrega un
  property source llamado `test` que pone
  `management.defaults.metrics.export.enabled=false`, para que una suite no
  empuje métricas a un backend real. Consecuencia: en un `@SpringBootTest` **no
  existe el registry ni el endpoint `/actuator/prometheus`**, así que
  `EndpointRequest.toAnyEndpoint()` no matchea esa ruta y la atiende la cadena
  de seguridad de negocio, devolviendo su 403 habitual — que parece un problema
  de permisos y no lo es.
- **Impacto**: cualquier test futuro que toque actuator se va a comer el mismo
  rato de diagnóstico.
- **Acción sugerida**: anotar el test con `@AutoConfigureObservability`. Ya está
  documentado en [[Spec - Instrumentación con Micrometer y Actuator]] y en
  [[QA - Fase 1 - Instrumentación con Micrometer y Actuator]]; esta entrada
  existe para que aparezca buscando en este documento, que es donde se busca.

## 30. El catálogo no muestra ningún precio: `GET /programs/{id}/pricing` y `/courses/{id}/pricing` no existen

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-03).
- **Qué pasa**: `InscripcionWizard.jsx` llama a `GET /programs/{id}/pricing` y `GET /courses/{id}/pricing` para mostrar matrícula y cuota al alumno antes de confirmar la inscripción. Esos endpoints no existen en el backend. Las 7 carreras y los 7 cursos tienen precio cargado en la base (`program.price`, `program.enrollment_fee_amount`, `course.price`) pero nunca llegan a la pantalla.
- **Impacto visible**: "Matrícula (1ª cohorte)", "Matrícula (2ª cohorte)" y "Cuota mensual" muestran **"A definir"** en el detalle de todas las carreras y cursos del catálogo. Es el bug con más impacto de producto de los encontrados: una app donde el alumno se inscribe y paga muestra precios en blanco.
- **Agravante**: `frontend/src/test/mocks/handlers.js` mockea ambas rutas, así que los tests pasan en verde mientras el endpoint real no existe.
- **Acción sugerida**: crear `GET /programs/{id}/pricing` y `GET /courses/{id}/pricing` en el backend (o exponer el precio como parte de `ProgramDetailResponse`/`CourseDetailResponse` existentes), y actualizar los mocks de MSW al mismo tiempo que el fix. Prioridad alta — afecta el catálogo completo.

## 31. MSW en tests puede tapar endpoints inexistentes sistemáticamente

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-03).
- **Qué pasa**: los tests de frontend usan MSW para mockear responses. Si un handler MSW existe para un endpoint que el backend **no expone**, el test pasa en verde mientras el circuito real está roto. Ejemplos confirmados: las rutas 404 de las entradas #21 y #30.
- **Impacto**: el patrón se puede repetir con cualquier endpoint nuevo. No hay ningún mecanismo que chequee que los paths mockeados en MSW correspondan a rutas que realmente expone el backend.
- **Acción sugerida**: evaluar una estrategia de contrato entre los paths que mockea el frontend (handlers MSW) y los que el backend expone (OpenAPI o lista hardcodeada). Opciones: (a) un test de contrato que compare los paths de `handlers.js` contra el spec del backend; (b) un script de CI que detecte divergencias. No es urgente, pero sin esto la clase de bug de las entradas #21 y #30 se va a repetir.

## 32. Porcentaje de asistencia muestra "-2400%": fórmula rota en el cálculo del porcentaje requerido

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-03).
- **Qué pasa**: en `/alumno/mis-carreras/materias/:id`, con 29 clases y 10 presentes, la pantalla muestra "Asistencia 34%" (correcto) y abajo **"Cumplís el -2400% de asistencia requerido por la materia"** (claramente roto). El porcentaje real está bien; el cálculo del porcentaje requerido o la comparación contra él produce un resultado absurdo.
- **Impacto**: visual y de confianza — el alumno ve un número imposible en una pantalla de control de cursada. No bloquea flujos, pero es un bug de presentación visible.
- **Acción sugerida**: buscar en `AlumnoMateriaDetalle.jsx` (o en el hook de asistencia) el cálculo que genera ese porcentaje y corregir la fórmula. Verificar el caso con datos reales.

## 33. Cuota pagada muestra $0 en la columna de importe

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-03).
- **Qué pasa**: en `/alumno/pagos/carrera/:id`, la columna IMPORTE muestra `$ 0` en todas las cuotas con estado pagado, y el monto real solo en las pendientes. Se está mostrando el **saldo restante** (que es 0 después de pagar) bajo una etiqueta que dice "importe".
- **Impacto**: el historial de pagos del alumno parece en blanco para todos los registros ya abonados.
- **Acción sugerida**: en `AlumnoPagoDetalle.jsx` (o donde se rendericen las filas de cuotas), usar el campo de monto original de la factura, no el saldo pendiente, para la columna de importe.

## 34. Estado de inscripción a curso muestra el enum crudo `IN_PROGRESS`

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-03).
- **Qué pasa**: en `/alumno/pagos`, la columna ESTADO DE INSCRIPCIÓN muestra **`IN_PROGRESS`** para cursos (la carrera sí muestra "En curso"). El enum del backend llega sin traducir al castellano.
- **Impacto**: viola la regla del proyecto de mostrar todos los enums traducidos en el frontend. Afecta solo la vista de pagos del alumno para inscripciones a cursos.
- **Acción sugerida**: en el componente que renderiza esa columna, agregar el enum `IN_PROGRESS` (y los demás valores de estado de inscripción a curso) al mapa de traducciones.

## 35. Funcionalidad backend sin ninguna pantalla de frontend (circuitos cortados)

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-03). Verificado con grep sobre `frontend/src` en develop — cero referencias a estos endpoints.
- **Qué pasa**: los siguientes módulos del backend existen y están listos, pero no tienen ninguna pantalla en el frontend:
  - **Becas** (`scholarships`): creación y gestión de becas.
  - **Promociones** (`promotions`): ya documentado en [[Fase 6.5 - Promociones]].
  - **Notas de crédito** (`credit-notes`): emisión y listado.
  - **Ajustes de factura** (`adjustments`): correcciones sobre facturas.
  - **Planes de pago** (`payment-plan`): selección de plan de cuotas.
  - **Períodos de facturación** (`billing-periods`): gestión de ciclos.
  - **Política de cobranza** (`collections-policy`): configuración de mora.
  - **Reinscripción** (`reenrollment`): flujo de renovación de matrícula.
  - **Constancias y certificados** (`certificates`): emisión de documentación.
- **Impacto**: la funcionalidad de dirección y administración financiera existe en el backend pero es inaccessible desde la UI. No bloquea el día a día operativo del circuito básico (inscripción → cuota → pago), pero deja toda la gestión avanzada de facturación sin superficie.
- **Acción sugerida**: priorizar según el roadmap. Los dos circuitos críticos que sí bloquean flujos del día a día son: (a) la bandeja de solicitudes de inscripción del staff (ver entrada #24) y (b) la carga de notas del docente (ver entrada #23). El resto puede esperar fases dedicadas de la Épica 8 (Facturación) o Épica 6 (Becas y promociones).

## 36. El campo de login promete "DNI o email" pero el backend solo acepta username

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-03).
- **Qué pasa**: el placeholder del campo de usuario en `Login.jsx` dice **"DNI o email"**, pero `LoginService.java:42` solo resuelve la persona con `personRepository.findByUsername(command.username())` — no hay búsqueda por email ni por DNI. Verificado con `POST /auth/login`: el username `tomas.aguirre` devuelve 200; el email `tomas.aguirre@isab.edu.ar` y el DNI `28013837` de la misma persona devuelven 401.
- **Impacto diferenciado por tipo de usuario**:
  - Alumnos registrados desde la pantalla pública: el username ES el email (la pantalla lo aclaras: "Este email va a ser tu usuario"), así que no se nota.
  - Personal y alumnos dados de alta por mostrador: el staff les asigna un username que no coincide con el email. Para ellos el campo promete dos formas de entrar que no funcionan.
  - DNI: no funciona para nadie.
- **Acción sugerida**: dos opciones a decidir con el usuario: (a) hacer que `LoginService` resuelva también por email y por DNI (más robusto, mejor UX para alta por mostrador); o (b) cambiar el placeholder de `Login.jsx` a "Usuario" y sacar la promesa de email/DNI. La opción (a) es la recomendada porque el DNI es el identificador más a mano para el alumno de un instituto.

## 37. `AdministrativoFacturacion.jsx` mapea claves de enum incorrectas para `billingStanding`

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-03).
- **Qué pasa**: `AdministrativoFacturacion.jsx:50-55` define `BILLING_STANDING_CONFIG` con las claves `CURRENT`, `OVERDUE`, `SUSPENDED` y `WITHDRAWN`, pero el enum del backend (`EnrollmentBillingStanding`) es `UP_TO_DATE`, `OVERDUE`, `SUSPENDED` y `WITHDRAWN_FOR_NONPAYMENT`. El fallback de la línea 233 muestra el texto literal del enum cuando la clave no matchea, así que un alumno al día aparece con la pastilla **UP_TO_DATE** y uno dado de baja por mora con **WITHDRAWN_FOR_NONPAYMENT**.
- **Referencia correcta**: `AlumnoPagos.jsx:13-16` ya usa las claves correctas — copiar ese mapa.
- **Impacto**: toda la pantalla de facturación del administrativo muestra estados de pago en inglés crudo para los dos casos más comunes (al día y dado de baja).
- **Acción sugerida**: corregir las claves `CURRENT` → `UP_TO_DATE` y `WITHDRAWN` → `WITHDRAWN_FOR_NONPAYMENT` en `BILLING_STANDING_CONFIG`.

## 38. El selector de comisión no distingue el ciclo lectivo en "Tomar asistencia" y "Mis comisiones"

- **Encontrado en**: sesión de documentación funcional con datos de demo (2026-10-03).
- **Qué pasa**: el desplegable de comisiones lista 22 entradas y dos de ciclos distintos aparecen con texto idéntico (ej. "Pedagogía · PEI Pedagogía — Comisión A" existe para 2024 y para 2026). Un docente que elige al azar puede caer en la comisión de 2024 y ver la planilla vacía sin entender por qué. La única pista en "Mis comisiones" es una fecha chica al costado.
- **Impacto**: el docente puede tomar asistencia en la comisión equivocada sin notarlo — error operativo real, no solo visual.
- **Acción sugerida**: incluir el año del ciclo lectivo en el texto del selector (ej. "Pedagogía · PEI Pedagogía — Comisión A (2026)"). Afecta `DocenteTomarAsistencia.jsx` y `DocenteMisComisiones.jsx`.

## 39. Hallazgos de billing de la Épica 18 (3 de octubre de 2026)

Encontrados al implementar 18.4 y 18.10. Todos son plata que hoy no se cobra o se cobra distinto de lo esperado.
- **`EXAM_RIGHT` no se emite en ningún lado.** No hay código en `main` que cree el cargo al inscribirse a un final; solo existe como cargo ad-hoc. Con 18.10, quien solo debe finales deja de pagar cuota (decisión de Gabriel), así que hoy tampoco paga el derecho de examen. Acción: emitirlo al inscribirse a una mesa de examen.
- **Pago anual (UPFRONT) sin matrícula de reinscripción.** `generateByFrequency` emite solo `RECURRING_FEE`; el primer año el alumno paga la matrícula de ingreso, pero los años siguientes nadie emite la de reinscripción (el job de 18.10 solo procesa pago mensual).
- **Monto de la matrícula.** Hoy es el precio vigente completo de `ENROLLMENT_FEE`, con 50% de descuento solo en la de ingreso del cohorte de agosto. El mercado cobra entre 1 y 1,5 cuotas (ver "Investigación - Matrículas y cuotas en institutos terciarios"). A definir con Gabriel junto con el prorrateo del ingresante de agosto y el descuento del pago anual.
- **Alta tardía.** El job de cuotas corre el día 1; si un alumno se inscribe después, ese mes no recibe cuota y no hay recupero.
- **Editar el mes de matrícula de un cohorte existente.** Existe `PATCH /cohorts/{id}/enrollment-fee-month` pero no hay pantalla que lo use.
- **`CourseResponse` sin `currency`.** Editar un curso en USD desde el front manda ARS y responde 400 (borde, no hay UI para crear cursos en USD).

## 40. Final libre: requisitos de cobro para rendir (Gabriel, 4 de octubre de 2026)

La inscripción a un final **libre** no existe todavía en el código (solo está la regla "final libre configurable por dirección", sin implementar). Cuando se implemente, tiene que exigir:
- **Matrícula al día** (la del ciclo vigente pagada o condonada).
- **Cuotas al día hasta el mes en curso** (sin cuotas vencidas impagas).
- **Arancel de examen libre** opcional y configurable por la institución: un cargo administrativo específico o el derecho de examen (`EXAM_RIGHT`) para mesas libres, con su monto. Va junto con la emisión de `EXAM_RIGHT` (§39), que hoy no se emite en ningún lado.

**Cupo de finales libres (Gabriel, 4 de octubre de 2026, versión final):**
- El cupo **no depende del tiempo** (ni cuatrimestre ni año lectivo): se define **por el plan de estudios de la carrera**.
- **Por año del plan:** cuántas materias de cada año del plan se pueden aprobar rindiendo libre. Ejemplo: como máximo 2 materias de 1.er año, 2 de 2.º año y 1 de 3.er año.
- **Total de la carrera:** un máximo para toda la carrera (en el ejemplo, 5), aunque el alumno tarde más años en recibirse.
- Ambos configurables por carrera (plan de estudios).
- Un libre **desaprobado consume** el cupo; un **ausente no** lo consume.
- Para usarlo: correlatividades de la materia, matrícula y cuotas al día, y el arancel de examen libre si la institución lo cobra.

Diferencia con el final regular: hoy la mesa regular solo exige la matrícula del ciclo en que el alumno cursó (18.11). El libre agrega las cuotas al día y el arancel. Cada requisito debe ser configurable por año lectivo de la carrera, con estos valores por defecto.

## 41. Reversión de pagos (Gabriel, 4 de octubre de 2026)

No existe flujo para revertir un pago (contracargo de Mercado Pago, comprobante aprobado por error). La máquina de estados de `Invoice` (Fase 18.13b) deja reservada la transición `PAID → PENDING/OVERDUE`, sin implementar. Revertir un pago **no** es una nota de crédito: la nota de crédito reduce la deuda (factura errónea o servicio no prestado); en un contracargo la deuda sigue existiendo y lo que se anula es el pago. Compensar con nota de crédito dejaría el servicio sin cobrar y, con AFIP, declararía menos ingresos.
Flujo esperado: `PaymentStatus.REVERSED` (con motivo, fecha y autor; nunca se borra) → se anula el recibo → la factura recalcula saldo y vuelve a `PENDING`/`OVERDUE` según su vencimiento original (la mora retoma) → si el pago se había aplicado a otras facturas o generó saldo a favor, se deshace. Falta definir quién la dispara (webhook de la pasarela, administrativo, director) y el tratamiento fiscal con factura electrónica (¿nota de débito o solo anulación de recibo? — consultar al contador, Épica 20). Decisión Q7 de la Fase 18.13.

## 42. Vulnerabilidades en dependencias (auditoría Q11, 2026-10-10)

Fuente: PR #195 (Q11), OWASP Dependency-Check 12.1.3 (sin clave NVD) y `npm audit`.

- **Backend:** 201 CVE en 192 dependencias; 16 artefactos con CVSS ≥ 7 (máx. 9.8). La mayoría viene de Spring Boot 3.5.7 (Tomcat 10.1.48, Spring 6.2.12, Spring Security 6.5.6, Jackson 2.19.2). **Acción sugerida:** subir el parent de Spring Boot al último 3.5.x y volver a correr la auditoría; revisar el scope de `spring-boot-devtools`.
- **Frontend:** 24 vulnerabilidades en producción (1 crítica: `proxy-addr` GHSA-jqcg-44mw-7w3h; 17 altas). Casi todas transitivas de `shadcn`, que está en `dependencies` aunque es un CLI. **Acción sugerida:** mover `shadcn` a `devDependencies`, `npm audit fix` (21 se arreglan sin cambio mayor) y después sumar `npm audit --omit=dev` al job de CI.
- **Bloqueo:** la `NVD_API_KEY` de Gabriel responde 404 (no activada); sin clave la descarga del NVD tarda mucho.
- **Prioridad:** alta (hay CVSS 9.8 en el servidor web), aunque hoy no hay producción.

## 43. Migrar montos y tablas al estándar nuevo (Gabriel, 10 de octubre de 2026)

Decidido: montos sin `font-mono` (tipografía del cuerpo + `tabular-nums`) y TanStack Table v8 como estándar de las tablas densas del backoffice (ver Documento maestro, "Estándares de datos y pantallas de cambio").
- **Montos:** `components/billing/InvoiceAmountCell.jsx:16`, `components/alumno/AmountBreakdown.jsx` y `pages/AdministrativoFacturacion.jsx` (líneas ~121 y ~225) usan `font-mono`. Acción: reemplazar por `tabular-nums` y agregar la regla a `docs/context/frontend.md`.
- **Tablas:** las tablas existentes (padrones, facturación, materias, notas) usan `ui/table` con orden/filtro propio. Acción: migrar a TanStack + `ColumnFilter` único cuando se toque cada pantalla (no en un big bang); `AnioColumnFilter`/`EstadoColumnFilter` quedan reemplazados por `ColumnFilter`.
- Prioridad: media; los fronts de billing v2 (V2-14/15/16) ya nacen con el estándar.

## 44. El CI no corría los tests de integración ni de propiedades (detectado 10 de octubre de 2026)

`./mvnw clean verify` (local y GitHub Actions) solo corre clases `*Test`/`*Tests`: surefire no incluye por defecto `*IT` ni `*Properties` y el `backend/pom.xml` no declara `<includes>` ni failsafe. En develop hay 27 clases `*IT` (concurrencia, imputación, emisión, idempotencia, migraciones) y 10 `*Properties` (jqwik) que nunca corrieron en CI: una corrida completa deja 248 reportes `*Test` y 0 `*IT`/`*Properties`. Los agentes las corrían con `-Dtest` en su área, pero nadie verificaba regresiones cruzadas. Detectado por la revisión independiente del PR #198. **Acción:** paquete CI-IT (incluir los sufijos + test guardián + corregir lo que falle). **Prioridad:** máxima; hasta que entre, los merges de plata se apoyan en las corridas locales de cada paquete.

## 45. Reglas ArchUnit de calidad: decisiones diferidas (Gabriel, 14 de octubre de 2026)

PR #219 (reglas de `@Transactional`, ciclos, clientes externos y casos de uso, todas con `FreezingArchRule`). Quedaron dos temas para analizar más adelante:

- **Regla 4 (casos de uso solo dependen de puertos, repositorios y policies) en las features legacy:** hay 1.934 líneas de dependencia congeladas (billing legacy 738, identity 251, attendance 200, enrollment 197, academicstructure 183, announcement 177, evaluation 95, graduation 93). La mayoría son dependencias de la propia `entity` y `exception` (patrón legacy "entity como dominio") y entre features. Decisión pendiente: ¿`entity` y `exception` cuentan como permitidos para las features legacy, o se mantienen como violación hasta que cada feature se modularice? Mientras tanto la regla solo frena dependencias nuevas fuera de ese patrón.
- **Ciclos entre los paquetes planos legacy de billing no están cubiertos:** la regla de ciclos se acotó a los subdominios V2 (account, authorization, collections, configuration, invoice, note, operation, payment) porque con todo billing el archivo congelado pesaba 2,2 MB. Se retoma cuando se modularice el remanente de billing.

Costo en el repo: los archivos congelados nuevos pesan unos 860K.

## 46. Contraste insuficiente de `--warning` y `--ink-faint` en modo claro (V2-19d2a, 15 de octubre de 2026)

Medido por el agente de 19d2a sobre el vidrio claro: `--warning` 2,63:1 y `--ink-faint` 4,03:1 (ambos fallan WCAG AA 4,5:1); en oscuro 7,66 y 4,26. En la página Financiero se resolvió con tokens nuevos (`--warning-ink`, `--ink-soft`), pero el resto de la app sigue usando los originales (StatusPill warning, label de StatCard, etc.). **Acción:** revisar los tokens de Vidrio Líquido 2.0 en claro y migrar los usos de texto a los tokens con contraste suficiente. **Prioridad:** media.

## 47. Envío de mails: franja fija y feriados 2027 sin cargar (V2-18c2, 15 de octubre de 2026)

PR #231 (job de envío y buzón simulado). Dos gaps que no bloquean el merge:
- **Franja de envío fija 09:00–11:00** (`EmailDispatchWindow.STANDARD`) aunque D-342 y D-351 la declaran configurable y `CollectionReminderSettings` ya la modela y valida desde 18b. Leerla desde `notification.delivery` obligaría a tocar `billing.api` y `NotificationDeliveryBoundaryTest.deliveryDoesNotReachBillingInternals` lo prohíbe; la forma limpia es un puerto (p. ej. `DispatchWindowQuery`). **Acción:** cerrarlo en 18e, antes de exponer la UI de Avisos. Mientras no haya pantalla publicada no choca con ninguna decisión.
- **Feriados 2027 sin cargar:** la tabla `holiday` solo tiene el seed 2026 (V36, hasta el 25-dic-2026) y no hay feriados nacionales precargados. El 24-mar-2027 el calendario diría "hábil" y saldrían mails en feriado nacional (D-321, D-342). Es la pregunta abierta Q18-1 de la spec. **Acción:** seed 2027 o aviso en Configuración cuando falten feriados del año. **Prioridad:** media (antes del 1-ene-2027).
- Menores anotados: `lockAtLeastFor` ausente en el job (los otros jobs de 5-10 min usan PT1M); `DeliveryEnvelope` (`dedupKey`, `kind`, `relatedEntityType`) no rechaza `\0`; el cron `9-11` genera hasta 6 `warn` repetidos entre 11:00 y 11:50; el buzón hace una consulta por fila (solo local/demo).


## 48. Modal de cobro en efectivo: dos detalles menores (V2-04a2a2, #234, 15 de octubre de 2026)

- Ningún test cubre la recarga del estado de cuenta con el modal ya abierto (si `totalDebt` se pasa sin la guarda `debtIsCurrent`, los 43 tests de `AdministrativoFacturacion.test.jsx` siguen verdes). Acción: test que recargue con el modal abierto y verifique que "Deuda" y "Usar total" se ocultan.
- Si falla la primera carga del overview se ven juntos el aviso "No pudimos actualizar la deuda…" y el EmptyState "Sin inscripciones" (`AdministrativoFacturacion.jsx:305` y `:337`). Acción: no mostrar el EmptyState cuando `overviewFailed`. Además, el ejemplo del mensaje AMBIGUOUS ("0,50") empieza con cero.


## 49. Barrido de correcciones de recargo: candidatos por días calendario (V2-03c1b2, #237, 15 de octubre de 2026)

- El SQL de candidatos del barrido nocturno (`LateFeeChargeRepository`) compara los días cobrados contra los días calendario hasta el fin de la inscripción (la forma de I-11e), no contra los días con cobro habilitado. Caso que se pierde: ND del 1 al 30/4 con cobro deshabilitado del 5 al 14 (20 días cobrados) y fin el 25/4; la calculadora corregiría 5 días pero no es candidata. Solo importa si el listener de la baja falló y una versión de mora cambió a mitad de mes. Nunca emite de más. Acción: candidatos por días habilitados.
- El checker I-11i ya no verifica "ND emitida antes de conocerse el fin" para egresos (aprobado/desaprobado) y lista de espera vencida, porque no tienen fecha de registro. I-11c, I-11e y el resto de I-11i siguen activos.
- `InvoicePaymentReviewReleasedEvent` no es `DomainEvent`, no figura en policy-catalog y hoy no tiene quién lo publique en producción (lo cablea V2-04); mientras tanto el barrido corrige esa ND la noche siguiente.


## 50. Backfill de fuentes (V117): atribución corrida si hay un pago revertido (V2-04a2b0, #236, 15 de octubre de 2026)

- En el backfill de V117 (`V117__billing_v2_payment_allocation_source.sql:166-185`), cuando una imputación pierde su pago original porque ese pago se revirtió, el segundo recorrido FIFO toma el crédito libre más antiguo, que es el pago que le correspondía a la imputación siguiente. En el escenario del revisor unas 30 imputaciones posteriores quedaron atribuidas al pago anterior, con un solo aviso. Impacto: si rebota ese pago, se revertiría la imputación equivocada y el detalle mostraría el pago equivocado. Hoy no afecta: la base demo no tiene pagos revertidos y no hay datos productivos. Acción: una pasada con `legacy_payment_allocation` para todas las imputaciones y recién después el FIFO para los restos.
- El aviso «it is traced to other credit» sale aunque después no se pueda trazar (confunde). Emitirlo después de conocer el resultado.
- `AbstractMonthlyMetricsIT.seedAllocation` no llama a `consumeUnallocatedCreditForAllocation`: la cuenta sembrada queda con crédito sin imputar inflado (U > T). Hoy ningún test de métricas imputa después.
- La propiedad jqwik de `availableFrom` no genera notas de crédito ni reversiones y `takenFromEntry ≤ room` es más débil que lo que le queda a cada asiento.


## 51. Recargo por mora: cobertura reducida de 9B2-44/46 y exceso dentro de la gracia (V2-09b2c, #238, 15 de octubre de 2026)

- 9B2-46 (aleatorios contra Postgres) quedó con 5 semillas y una cuota por escenario en vez de 30 semillas de 9B2-45: el límite de 90 s por clase y las ND que absorben pagos de otras cuotas por FIFO rompen el oráculo. No ejercita ventanas deshabilitadas, bajas, reversiones ni pagos con fecha anterior a la carga, ni C2. Acción: oráculo por cuota y 30 semillas con barrido y listeners, en un paquete aparte.
- 9B2-44 (año temporal) no tiene la cuota con reversión ni la con baja, llama a `reconcileLateFeesOfInvoice` en vez del barrido real con `MutableClock` y verifica invariantes solo al final.
- Exceso no medido (D-331): pago con fecha dentro de la gracia cargado después del cierre (gracia 10, vence 11/3, ND 12–31/3 de 20 días, efectivo del 20/3 cargado el 2/4): el exceso registrado da 11 días (21–31/3) pero lo cobrado de más son 20. Pasaba desde 09b2b. Arreglo sugerido en `LateFeeOverchargeRecorder`: si el pago cae dentro de la gracia, exceso = suma de los días cobrados de todos los períodos cubiertos. Entra en V2-09c.
- Riesgo para 09c: si la baja se registra después de marcarse el exceso (marca única por imputación), los días posteriores a la baja cuentan en el exceso y los acredita también la NC de D-375. 09c debe recalcular o descontar las correcciones previas.

## Cómo usar este documento

Cuando un backfill de QA (o cualquier otra sesión de testing/exploración)
encuentre una inconsistencia o limitación real del backend que no sea un
bug bloqueante para el PR en curso, se agrega acá una entrada nueva con:
dónde se encontró (link al PR), qué pasa exactamente, qué impacto tiene
(sobre todo si bloquea una feature de frontend futura), y una acción
sugerida. No se resuelve en la misma rama del backfill salvo que el
usuario lo pida explícitamente — este documento es el lugar donde esa
decisión queda pendiente y visible, no una lista para el fondo de un
PR description que nadie vuelve a mirar.

## 52. Test de congelamiento del exceso sin invariantes (V2-09b2c, #238, 15 de octubre de 2026)

- `LateFeeSettlementIT.excessOfAPaymentDatedBeforeAnIssuedCloseSkipsTheDaysFrozenByAWithdrawalRegisteredAfterTheClose` registra la baja con `withdrawCourseEnrollmentOn` (setStatus directo, sin evento), así que nunca se emite la NC de corrección y no puede afirmar los invariantes. Con la baja real (`MutableClock` + `courseEnrollmentService.withdraw(... EnrollmentWithdrawal.voluntaryRegisteredBy ...)` + `awaitEventsDrained()`, como `LateFeeCorrectionAfterWithdrawalIT:53-57`) se emite la NC y `assertScenarioInvariants` pasa; el sabotaje del congelamiento sigue fallando (5 vs 11). Acción: usar la baja real y agregar la aserción de invariantes.
- `findChargedDayPredicate` construye `originFactsOf(origin)` completo (requireNonNull de varios campos); el único llamador corre sobre facturas ya emitidas con imputación. Bajo riesgo.

## 53. Descuento individual (07b1, #239): cierres antes de 07b2 (15 de octubre de 2026)

1. **Contrato de `GrantStudentDiscountRequest`:** `toPeriod` está `@Nullable` (openapi) pero `StudentDiscountPeriodRangePolicy` lo rechaza si es null (400 `INVALID_SCHOLARSHIP_PERIOD`). Sacar el `@Nullable` y regenerar el contrato, o que el dominio tome `to = from` (la spec pide default «último mes del año lectivo»). Sin consumidores todavía.
2. **Revocación vencida (D-389), a cerrar ANTES de 07b2:** la aprobación de una revocación no mira el vencimiento: propuesta del 10/3 aprobada el 1/4 a las 00:05 deja la beca REVOKED desde 2027-04 cuando D-389 dice que caduca y la beca sigue vigente. Policy equivalente sobre `authorizationExpiresOn()` cuando no la pide el director (`RevokeStudentDiscountCommand.java:23`) + IT. 07b2 va a leer ese estado.
3. **Tests faltantes:** el filtro `chargeKeyReleasedAt is null` de `LiveMonthlyInstallmentPeriodRepository.java:25` (inscripciones a curso) sobrevive al sabotaje: caso de curso en `StudentDiscountGrantingIT`; el CHECK `ck_student_discount_installments_monthly` de V118 no tiene test y falta un CHECK `status <> 'EXHAUSTED' or installments_total is not null`.
4. **Rechazo por vencimiento al aprobar:** el pedido queda APPROVED con REJECTED_ON_RESUME en vez de EXPIRED (D-180 pide EXPIRED y aviso al administrativo); comportamiento genérico de `AuthorizationRequestDecider.java:48-56`, compartido con V2-06.
5. Consecuencia de D-238 literal: un administrativo ya no puede proponer un descuento individual de matrícula con inicio en el mes en curso (409); solo el director.
6. Decisiones de producto abiertas para 07b2: superposición de descuentos del mismo rango, período que representa la matrícula, `AnnualUpfrontCoverageReader` ignora `effectiveTo`.

## 54. Baja y cancelación de meses posteriores: lo que quedó fuera de 03c2a (#244, 16 de octubre de 2026)

1. **Baja por mora (NONPAYMENT):** el hook no hace nada porque `authorization_request.requested_by_id` es `not null` y el cierre por mora es un proceso sin persona. Se difiere a V2-09e (F6) con `requested_by_process` nullable (patrón `actor_person_id`/`actor_process`; toca entidad, DTO y UI de Aprobaciones). Test de caracterización `aNonpaymentWithdrawal…UntilThereIsARequesterForProcesses` (tag D-246).
2. **D-311:** listener que anula sola la factura cuando se rechaza el comprobante que quedó fuera de la baja (origen `REJECTED_RECEIPT_OF_INVOICE_LEFT_OUT_OF_WITHDRAWAL`, ya existe en el enum). Va en 03c2b.
3. **A5, factura mixta:** una factura con un renglón de matrícula posterior y renglones corrientes va al pedido del director en lugar de anularse sola (D-300/D-312). Hoy la matrícula es de un solo renglón, así que no ocurre.
4. **A6, facturas `AWAITING_PAYMENT`** (anual pedida y sin pagar): quedan fuera del plan y siguen pagables tras la baja; D-204/D-216/D-142 no dicen qué hacer. Recomendación: tratarlas como emitidas e impagas si ya tienen número y descartarlas como borrador si no. Decisión pendiente.
5. **A7, pregunta de producto para Gabriel:** con una baja retroactiva (D-249), una cuota posterior ya vencida con ND de mora queda cancelada pero su ND sigue como deuda. D-291 (cuota cancelada por error) dice que los recargos se cancelan también: ¿aplica a la baja?
6. **D-247 parcial:** `IssueCreditNoteCommand` no implementa `InvoiceTargetedRequest` y V121 solo rellena CANCEL_INVOICE: falta cerrar el pedido de nota de crédito (03c2b).
7. Faltan Karate C-32, C-30, C-15 y C-20 con aprobación del director, y el front de Aprobaciones para el lote; el egreso (GRADUATION) no cancela meses posteriores (ninguna decisión lo pide).

- **#55 (07b2a, 16-oct)** — Observaciones de la revisión Opus de #252 no corregidas: (1) con ciclos superpuestos, un `fromPeriod` de noviembre se resuelve al año de la plantilla preferida y D-402 puede chequearse contra el año equivocado; (2) en la propuesta con `toPeriod` nulo el director aprueba sin ver el fin resuelto (choca con la regla de pantallas de cambio en 2 pasos); (3) un borrador (DRAFT) con clave viva cuenta como «emitida» para D-402 (coherente con D-238, lectura conservadora; confirmar con Gabriel).
- **#56 (07b2b1, 16-oct)** — Observaciones de la revisión Opus de #254: (1) el comparador `DiscountCandidateRanking` da 0 para candidatos que difieren solo en `discountType`/nombre (el `offersMoreThan` viejo desempataba por tipo): hoy no se da porque `sourceId`+origen los distinguen; revisar al sumar fuentes en 07b2b2; (2) D-301 en su ejemplo literal (cuota + recursada en la misma factura) no se puede representar: la policy compara contra el tipo de la factura, no del renglón; al llegar facturas de varios renglones (V2-08) comparar «entre las que cubren su tipo»; (3) registro: D-303 dice «promoción de tipo beca» y D-384 da rango de cohorte al individual (marcar D-303 precisada por D-384); D-323 duplica D-385.
- **#57 (07b2b2, 18-oct)** — Observaciones de la revisión Opus de #255 no corregidas: (1) revocar un descuento individual sobre cargos sueltos no corta el mes en curso (`revokedFromPeriod` se calcula como la próxima cuota mensual; D-284 solo habla de becas): definir regla para cargos sueltos; (2) la re-selección con lock de la emisión depende de un callback (`attachDiscountReselection`) que deja `InvoiceDiscountEnrichmentHandler`: si algún día se emite sin ese handler no se toma el lock y no avisa (se hizo así para no tocar el almacén ArchUnit del ciclo account↔invoice; reevaluar al regenerar el almacén); (3) D-406 queda `parcial`: rango de períodos para cargos sueltos diferido (la policy exige desde==hasta); (4) máquina de desarrollo: durante la revisión de #255 había 3 postgres de contenedores de pruebas vivos desde hacía 18–27 h y carga >200: limpiar contenedores huérfanos.
- **#58 (18d1a, 21-oct)** — Observaciones de la revisión de #256 no corregidas: (1) un aviso previo corrido hacia atrás puede quedar antes de la fecha de emisión (aviso sáb 14/3 = emisión, vence dom 15/3, sale vie 13/3): proteger en el dominio o decidir en 18d1b; (2) D-342/K-6 dicen «regla única para todo aviso» pero el código limita el retroceso a avisos en o antes del vencimiento (un aviso posterior nunca retrocede): dejar escrito en D-342; (3) 18d1c/d: `billing/collections/reminder/*` choca con `billingClassesLiveInTheirSubdomainFolders` (D-173): resolver ubicación (recomendado: carpetas planas en collections); (4) código de veredicto `INVOICE_NOT_REMINDABLE` (la spec decía `NOT_REMINDABLE`) y momento `COLLECTION_REMINDER_ELIGIBILITY` (spec: `REMINDER_PLANNING`): actualizar la spec; (5) `ReminderMilestoneDates` con suspensión opcional: 4g abierta.
- **#59 (07b2b2, 21-oct)** — Pregunta de producto (D-405): matrícula 1 con descuento individual emitida, luego matrícula 2 del mismo año emitida, y recién después se anula la 1 por error de facturación: hoy la 2 queda a precio completo y la reemisión de la 1 también (el descuento se pierde ese año aunque siga ACTIVE; coherente con «matrícula previa viva», no definido en el registro). Opciones: (a) dejarlo así; (b) al anular la 1, si el descuento no se usó, la matrícula viva más antigua del año pasa a ser la «primera» (requiere recálculo de la 2 emitida, que es inmutable: descartado salvo NC+reemisión). Recomendación: (a) y avisar al director en la pantalla de anulación (V2-16).
- **#60 (04b1a, 21-oct)** — Requisitos para 04b1b que salen de la revisión de #259: (1) HUECO con el legado: el camino nuevo nunca consulta `bank_transfer_receipt`; si la factura PENDING ya tiene un comprobante LEGADO pendiente (que no la pone en revisión), la subida nueva la acepta y la pone en revisión: quedan dos comprobantes pendientes sobre la misma factura y la aprobación legada falla por `requirePayable`; cubrirlo mientras convivan las dos rutas (rechazar la subida nueva si hay legado pendiente, o desactivar la ruta legada en el mismo PR); (2) el controlador debe registrar `TransactionBoundFileCleanup` (archivo huérfano ante rollback); (3) la notificación al pagador sale de la cuenta del pago, no de `uploadedBy`; (4) `BankTransferReceiptRecord` y la entidad legada mapean la misma tabla: no cargar las dos sobre la misma fila en una transacción; (5) jqwik de la subida es un IT JUnit con semilla fija y nunca genera facturas OVERDUE ni de otra cuenta: ampliar; (6) la guarda de V130 contra una base demo real no se verificó (la demo ya aborta en V123: regenerar la base).
- **#61 (09c1a, 21-oct)** — Observaciones de la revisión de #258 no corregidas: (1) ventana fiscal para la causa por pago: se puede emitir una NC con fecha del hecho 2/4 el 25/4 sin ningún aviso a Secretaría (09c1b §3.8); (2) FK `fk_late_fee_charge_correction_settlement_allocation` simple (id) mientras las demás FKs de la tabla son compuestas con `student_current_account_id`: I-11j cubre que la imputación sea del origen, evaluar compuesta; (3) `LateFeeAccrualPeriod.chargedDaysAfter` y sus 2 tests quedaron sin uso en producción: limpieza aparte; (4) recuperación nocturna: un origen con días nunca cobrados (deshabilitados/congelados) sigue siendo candidato hasta 35 días (infla `settlementCandidates`).
- **#62 (07b2b3, 22-oct)** — De la revisión de #262, no corregido en el PR: (1) **DEADLOCK real preexistente emisión ↔ baja voluntaria**: la emisión toma cuenta corriente y luego inscripción (`InvoiceIssuingOperation:77-78` → `EnrollmentDiscountLock`), la baja toma fila de inscripción + advisory y luego las cuentas (`StudentDiscountEnrollmentEndService:39`, `LaterChargesCancellationOnWithdrawal:53`): reproducido de forma determinista (`deadlock detected`, pierde la baja; sin la llamada del PR también ocurre); ventana chica en carrera real; Postgres aborta una transacción y no se corrompe nada, pero hay que reintentar: unificar el orden global de locks cuenta → inscripción en las bajas (paquete propio, prioridad media); (2) los meses cancelados por la baja con CANCELLATION no liberan la clave (`CancelInvoiceCommand:47-48`) y siguen apareciendo como `appliedInstallments` de una beca ENDED (p. ej. baja retroactiva): decidir si se muestran o no; (3) ENDED es terminal y no hay reincorporación (`ReenrollmentController` vacío): al implementarla, definir si la beca vuelve; (4) beca + pago único de curso (D-408): confirmar con Gabriel que la combinación es la esperada hasta V2-08; (5) `effectiveTo` anterior a `effectiveFrom` no probado.
- **#63 (04b1b, 22-oct)** — Hallazgos del agente de 04b1b fuera de alcance: (1) sin rate limiting en la subida de comprobantes (solo existe `LoginRateLimiter`): una factura OVERDUE puede entrar en varios comprobantes pendientes (permitido por D-260) con distinto número de operación → spam de archivos de un alumno; (2) hueco inverso del legado: la subida VIEJA `POST /me/invoices/{id}/bank-transfer-receipts` sobre una factura que ya está en un comprobante NUEVO solo mira `invoice_id` del comprobante, no los ítems (muere en 04b1c); (3) consultar con moneda USD una factura ajena abre una cuenta USD vacía del alumno (`findOrOpenAndLock` antes de las policies; preexistente de 04b1a); (4) la imputación del puente de aprobación es «más vencida primero», no «admisión de carrera primero»: 04b1c/admisión debe revisarlo; (5) el aviso «tenías una deuda más antigua» puede ser engañoso con monto declarado menor al saldo (lo ve 04b2).
- **#64 (03c2b1, 22-oct)** — De la revisión de #249: la línea base de Modulith no se bajó (el PR baja violaciones billing↔enrollment 217→201 y 69→66 pero la cota queda); la guarda quedó como `InvoiceDebtEnrollmentGuard` (`billing/invoice/service`) en vez del `EnrollmentDebtGuardService` de la spec (`billing.account.service`): desvío no consultado; el front (`InscripcionWizard.jsx:91`) muestra un texto fijo y no lee `violations[].code` (diseño por ux-advisor); el aviso urgente al director de D-314 no se implementó.
- **#65 (09c1b, 22-oct)** — Observaciones de la revisión de #265 no corregidas: (1) C1-25 (seis cuotas, 12/3 al 10/5) verifica invariantes completos solo los días con actividad y de cierre; los demás días solo afirma que no cambia la cantidad de filas, lo que no detecta cambios de estado sin filas nuevas (p. ej. un OVERDUE): ampliar si aparece el caso; (2) la deuda #61 punto 4 sigue abierta (candidatos nocturnos inflados por días nunca cobrados hasta 35 días).
- **#66 (04b1b post-merge, 23-oct)** — Revisión Opus post-merge de #267: B1 (puente nuevo ignora D-329 admisión de carrera primero; en curso en 04b1b-fix), C1 (liberación con 0 días de gracia sin versión de mora vs barrido), C2 (moneda ARS por defecto), C3 (`PaymentReceiptFinder` ejecuta comandos y publica eventos para sacar 7 violaciones de QualityRulesTest: renombrar/partir a un `PaymentReceiptReviewCoordinator` cuando se pueda tocar el almacén), C4 (tags mal puestos), M3 (doble aprobación → 409 sin código), M4 (S07 sobrevive), M5 (test de servicio de `EnrollmentFeeRequirementService`). Riesgo residual de seguridad: polyglot PDF válido con contenido extra se sirve inline como application/pdf solo a ADMINISTRATIVO/DIRECTOR; cada request lee hasta 5 MB en memoria; falta rate limiting (#63(1)).
- **#67 (04b1b-fix, 22-oct)** — Pregunta de producto abierta (D-329/D-089): si el monto declarado es menor que la factura de admisión de carrera (p. ej. cuota vencida 50.000, admisión 80.000, declarado 50.000), `ProgramAdmissionInvoicePaidFirstAllocationStrategy` pone la admisión primero y `planFullInvoiceAllocationsInGivenOrder` se detiene en la primera factura que no alcanza (`OldestOverdueFirstAllocationStrategy.java:38-40`): la admisión queda PENDING, la cuota OVERDUE y los 50.000 como crédito sin imputar (antes de #270 pagaban la cuota). La estrategia viene de la pasarela; #270 la hace alcanzable por transferencia. Opciones: (a) dejarlo (D-329 literal, crédito a favor); (b) si no alcanza la admisión, caer al orden «más vencida primero». Recomendación: (b). Menores de la revisión: filtro de admisión duplicado en `BankTransferReceiptSelectionPlanner.selectableInOrder:23` y `ReceiptCoversOldestInvoicesFirstPolicy:26-27`; el test de COURSE_ADMISSION del PR usa AD_HOC_CHARGE (falta uno con COURSE_ADMISSION); la imputación usa todo el crédito sin imputar de la cuenta, no solo el monto declarado. **Resuelta el 23-oct (Gabriel eligió la opción b):** D-419, implementada en V2-04b2a-2 (#295).
- **#68 (23-oct, revisiones de 22-23 oct)** — `collection_reminder` guarda el JSON del plan acoplado al record `PlannedReminderMessage`: renombrar o cambiar campos del record rompe la lectura de filas existentes. Desacoplar con un DTO de persistencia versionado.
- **#69 (23-oct, revisiones de 22-23 oct)** — El ordinal de la `dedup_key` del mail es posicional (depende del orden de los ítems planificados); una clave por tipo de ítem sería más robusta ante cambios de orden.
- **#70 (23-oct, revisiones de 22-23 oct)** — `gateway.send` se invoca dentro de la transacción y sin clave de idempotencia ante el proveedor de mail: un reintento tras un fallo posterior al envío puede duplicar el mail.
- **#71 (23-oct, revisiones de 22-23 oct)** — Las entregas `QUEUED` que no salen por cierre de franja horaria no se retoman al día hábil siguiente.
- **#72 (23-oct, revisiones de 22-23 oct)** — El recargo diario y la suspensión se informan solo en el mail, no en la notificación in-app (D-423).
- **#73 (23-oct, revisiones de 22-23 oct)** — Comprobante legado y nuevo pendientes a la vez: la anulación de un curso deja el legado en `PENDING_REVIEW`; además el camino legado de curso sin `Payment` sigue vivo hasta V2-04b1c.
- **#74 (23-oct, revisiones de 22-23 oct)** — El CHECK de V138 quedó relajado (`rejection_code is null or status = 'REJECTED'`) porque los seeders de tests insertan filas que no cumplían el CHECK estricto; endurecerlo cuando se corrijan los seeders.
- **#75 (23-oct, revisiones de 22-23 oct)** — `DiscountType.PROMOTION` queda en el enum como valor muerto tras retirar el legado `Promotion` (V2-07c1b); sacarlo en un cambio de contrato autorizado.
- **#76 (23-oct, revisiones de 22-23 oct)** — El campo `promotionRedemptionId` del reporte `lost-benefits` ahora transporta el `studentDiscountId`; renombrarlo en un cambio de contrato autorizado.
- **#77 (23-oct, revisiones de 22-23 oct)** — Etiqueta y tono de `DISCOUNT_QUOTA_EXHAUSTED` en `frontend/src/lib/notificaciones.js` (2 líneas): revisar el texto mostrado al usuario.
- **#78 (23-oct, revisiones de 22-23 oct)** — Seeders SQL de tests dependen de los CHECK de las tablas (lección H): cada CHECK nuevo obliga a tocar seeders; centralizar la creación de datos de prueba.
- **#79 (23-oct, revisiones de 22-23 oct)** — `GET /programs` y `GET /courses` están abiertos a cualquier usuario autenticado (observación de exposición preexistente, severidad baja).
- **#80 (23-oct, revisiones de 22-23 oct)** — Cuotas mensuales y cuota anual mixta posteriores en revisión al darse la baja, sin pedido al director (D-311, D-204): falta implementar ese camino.
- **#81 (23-oct, revisiones de 22-23 oct)** — Test de pasarela con factura en revisión y la rama `approved` de `LateFeePaymentDateRecoveryIT` no ejercen la operación real (usan datos sembrados): cubrir con el flujo completo.
- **#82 (23-oct, revisiones de 22-23 oct)** — `ReminderTimelineIT` usa una versión de mora con vigencia 2038: no agregar tests con fechas entre 2038 y 2041.
- **#83 (23-oct, revisiones de 22-23 oct)** — V2-07c2 debe hacer el retorno formal del consumo de la promoción y crear el índice `uk_invoice_discount_consumption`. **Resuelta el 23-oct:** retorno del consumo e índice implementados en V2-07c2b (#307, V146); ver #86 y #87 por los residuos.
- **#84 (23-oct, ronda de 14 PRs de billing)** — Inversión de locks cuenta→inscripción en `LaterChargesCancellationOnWithdrawal` (:53), `CancelInvoicesAfterWithdrawalOperation` (:104) y `LeftOutInvoiceCancellationOnReceiptRejectionListener` (:62) (líneas según el reporte de revisión, sin verificar) cuando cancelan facturas con descuentos vivos, contra la emisión concurrente de la misma inscripción: la emisión (`InvoiceIssuingOperation:77-80`) bloquea los descuentos antes que la cuenta, y el orden global decidido es inscripción→cuenta→facturas→descuento. Postgres aborta una de las transacciones (500 + reintento), sin corrupción de datos. Arreglo: tomar `lockEnrollmentsOfDiscountsAppliedOn` antes de bloquear las cuentas.
- **#85 (23-oct, ronda de 14 PRs de billing)** — Riesgo a verificar: en la baja con matrícula futura con descuento de ingreso `EXHAUSTED`, la cancelación puede devolver el consumo y reactivar (`ACTIVE`) un descuento sobre una inscripción dada de baja (`StudentDiscountEnrollmentEndService` solo finaliza los `ACTIVE`). Sin verificar; falta un IT que lo cubra.
- **#86 (23-oct, V2-07c2b #307)** — La migración V146 aborta en bases con `invoice_discount.student_discount_id` nulo (V132/V139 lo dejan nulo a propósito en becas y promociones legacy). Verificar la base demo (puerto 5433, rama `demo/seed-data`) antes de migrarla: sin verificar.
- **#87 (23-oct, V2-07c2b #307)** — `discardDraftInvoice` libera la clave del cargo pero no el consumo del descuento (hoy no tiene camino productivo). El backfill de V146 solo cubre claves liberadas, no las cancelaciones `CANCELLATION` previas.
- **#88 (23-oct, V2-04c1b #306)** — Observaciones de la reposición de recargos al revertir un pago (D-414), sin corregir: (a) una reposición denegada por política o por contexto vacío no se reintenta (solo `warn`); una reversión futura la levantaría con la fecha de emisión desconectada del pago; (b) los invariantes I-11a (`BillingInvariantChecker`, ~:399) e I-11c se aflojaron: un solape entre reposiciones o fuera del rango corregido solo lo cubre el trigger de V145, e I-11c excluye todo el rango aunque la reposición cobre menos días; (c) el panel D-415 cuenta la reposición como emitida tardía (>15 días) y loguea `warn` de RG 4540: decidir si la ventana fiscal aplica a las reposiciones; (d) si la ND de reposición falla, se revierte todo el contracargo o la revocación; (e) diferidos al paquete 04c1c: jqwik c18, c20 (reintento de aviso con un listener que falla), concurrencia reversión vs barrido con hilos reales, y test de dos pagos parciales con revocación del primero (el agente borró una guarda `continue`; el filtro `OVERDUE` del contexto la vuelve innecesaria, pero queda sin test); (f) decisión de producto abierta: en un contracargo retroactivo el planificador cobra los días intermedios desde el último cubierto (documentado en un test).
- **#89 (23-oct, V2-07c2b #307)** — `DiscountEnrollmentIds` (dominio) importa `org.springframework.lang.Nullable`; `InvoiceDiscountDraft` no hace `requireNonNull(studentDiscountId)`; `markConsumptionReleased` no usa `clearAutomatically`; los tests d11 (jqwik) y d13 (PIT) quedaron diferidos; d07 afirma el snapshot de forma laxa (`contains("10")`); falta el test de cancelar con una promoción `EXHAUSTED` por la cuota de otro descuento. Además, D-426 (reemisión con la promoción vencida) queda pendiente en un paquete aparte.
- **#90 (23-oct, 18b2c)** — Posible bug: rechazar una autorización de configuración sin `decisionReason` devuelve 409 sin cuerpo (`DataIntegrityViolation` por el CHECK `ck_configuration_version_reject_reason`). Sin verificar; debería validarse antes y devolver un error con código.
- **#91 (23-oct, rastro)** — El índice de código (codebase-memory) cambió de nombre de proyecto a `Users-gabriel-Documentos-No-SYNC-proyectos-agustina-bermejo-app-backend` (ya actualizado en las instrucciones de agentes).
- **#92 (26-oct, V2-04c2b #311)** — `PENDING_STATUSES` (`REQUESTED`/`APPROVED`) está duplicado en `PaymentPendingRefunds` y `PendingRefundReservedAccountCredit`: unificar. `CollectionsDailySnapshotStep`, `ReminderFactsQuery` y `OverdueDebtFactsQuery` leen el crédito sin imputar total, sin restar lo reservado (informativo, no afecta plata). Las correcciones de #311 posteriores a la revisión se aplicaron sin re-revisión.
- **#93 (26-oct, V2-04c2a-1 #309)** — Sabotajes (mutaciones) NO verificados: el clasificador denegó correrlos. Lista de mutaciones a aplicar a mano y comando para verlas fallar: `backend/dev-test RefundStatusTransitionTest,NewestPaymentFirstRefundSplitterTest,PaymentRefundRegistrationTest,RefundPoliciesTest,RefundRequestIT,RefundCompletionIT`. Sin verificar. (La lista concreta de mutaciones quedó en el reporte del paquete, no en esta nota: sin verificar.)
- **#94 (26-oct, apoyo reembolsos #314)** — La vista previa de reembolso no corta por falta de destino (calcula igual, `allowed=false`), a diferencia del pedido real que responde 400 `REFUND_DESTINATION_REQUIRED` (D-430). Además, el pedido real ahora pasa por `RefundRequestRecorder.evaluatePlanFor`: refactor de código de plata sin revisión de agente.
- **#95 (26-oct, #313)** — Fix de audit: zod 3→4 (`audit:prod`). `InscripcionWizard` sin test propio; los formularios `NuevoAlumno` e `InscripcionWizard` sin verificación manual contra el backend. `MonthPicker.test` es intermitente.
- **#96 (26-oct, front reembolsos staff #312)** — Sin verificación contra backend real ni revisión de `ux-advisor`. Faltan la columna "Pedido por", las StatCards de saldo y los controles de orden/filtro en mobile. `preview_start` falla en worktrees porque `npm --prefix frontend run dev` no encuentra vite.
- **#97 (24-oct, V2-18f-b #308)** — El resumen post-baja ya recupera el mes en curso (V2-18f-c #320, 27-oct; D-429 actualizada); antes no tenía catch-up. Los overrides por política de `postWithdrawalSummaryMonths` no se resuelven. Usa la categoría de entrega `COLLECTION_REMINDER` y cuenta contra el cupo diario de 250 mails (D-343).
- **#98 (26-oct, seguridad, V2-14a)** — `AuthorizationRequestDecider` hoy no impide que se decida el propio pedido ni restringe a director (D-428). Corregido en V2-14a (#316, mergeado el 27-oct; D-428 implementada).
- **#99 (26-oct, rendimiento)** — Docker Desktop debe estar corriendo para los tests de integración: si no, fallan con 21 errores (no son fallas de código).
- **#100 (28-oct, V2-18f-b/c)** — Los recordatorios de cobranza de vencimiento (`planCollectionReminders`) no recuperan los días perdidos si el job no corre; solo el resumen post-baja tiene recuperación (#320). Decidir si se extiende.
- **#101 (28-oct, planificador de efectos #326)** — Varias correcciones del mismo origen: la operación real reintenta la reposición con el estado viejo del origen `detach` (rareza anotada, no tocada). La vista previa de recargos mide solo reposiciones, no la mora devengada después (DTO `lateFeeAccrualIncluded=false`). Escenarios de paridad diferidos: varios orígenes, corrección parcialmente corregida y frontera de gracia. `INVOICE_CANNOT_BE_REOPENED` defensivo, sin IT.
- **#102 (28-oct, apoyo cancelar/NC #322)** — `InvoiceDetailOverviewTest`: presupuesto de queries 12 a 13 (+1 constante por `pendingAuthorizations`). `pendingAuthorization` pasó a ser la lista `pendingAuthorizations`. Acoplamiento por strings de la query nativa de reemisión (#318) y el marcador usa la «última nota de crédito `BILLING_ERROR`».
- **#103 (28-oct, promociones/estado derivado #321)** — La ventana de inscripción puede quedar fuera de la vigencia (promoción inobtenible). El listado filtra por estado derivado después de estimar costos. Los pedidos pendientes previos sin ventana fallarán al aprobarse.
- **#104 (28-oct, descuentos listados/preview #324)** — Queries de períodos vivos por inscripción en el listado global (N+1 hasta 100). La paginación del reporte recalcula en memoria.
- **#105 (28-oct, fronts #319 y #323)** — Bandeja de autorizaciones y contracargo/reversión/revocación: sin verificar contra el backend real ni en modo oscuro ni móvil.
- **#106 (28-oct, entorno demo)** — Rama `demo/seed-data-v2` (nunca se mergea): el seed académico tarda 6 a 11 min y el de facturación 3 min; los cursos no se facturan en la demo.
- **#107 (28-oct, bandeja #316/#319)** — La tabla Hoy/Nuevo/Diferencia de configuraciones en la bandeja queda en el paquete 14a-2. La búsqueda por nombre de alumno en la bandeja requiere guardar `studentId` en el pedido (migración). (`AuthorizationRequestDecider` ya corregido en #316, ver #98.)
- **#108 (28-oct, front de descuentos #331)** — El desglose de cuota no trae el id del descuento aplicado, así que falta el enlace «¿Por qué este descuento?» en el front.
- **#109 (28-oct, front de descuentos #331)** — Otorgar un descuento no ofrece tope por factura en la vista previa ni en el formulario.
- **#110 (28-oct, front de descuentos #331)** — El reporte de beneficios perdidos no expone en la UI los filtros `cutOffFrom` y `cutOffTo`, aunque el backend los acepta.
- **#111 (28-oct, front de descuentos #331)** — Los estados de inscripción de curso que cuentan como activos están asumidos (sin confirmar con negocio).
- **#112 (28-oct, front de descuentos #331)** — Verificado solo con tests y API simulada (mock): sin backend real, sin modo oscuro real y sin diálogos probados en el navegador.
- **#113 (28-oct, front de cancelar cuota y notas de crédito #329)** — Puntos sin verificar contra el backend real (verificado con API mock en claro/oscuro, escritorio y móvil); MonthPicker, Dashboard y DetalleCarrera fallan por carga en la corrida completa.
- **#114 (28-oct, recuperación de avisos #330)** — Hueco de test de cupo diario: no hay test propio, se reutiliza el circuito existente (`EmailDispatchCapIT`) y solo se verifica prioridad y delivery encolada. `ReminderRecoveryTimelineIT` lleva `@SlowTest` (~95 s local).
- **#115 (28-oct, tabla Hoy/Nuevo/Diferencia #328)** — En la bandeja no se muestra el nombre del objetivo del cambio y las solicitudes ya decididas no muestran la tabla.
- **#116 (28-oct, V2-18g1-c #335)** — D-369: el umbral por política no se aplica en la lista Para contactar; usa los umbrales globales.
- **#117 (28-oct, V2-18g1-c #335)** — La lista Para contactar recalcula los contactos dos veces por request; costo a vigilar si crece.
- **#118 (28-oct, V2-18g1-c #335)** — Los filtros Excel de Para contactar actúan solo sobre la página cargada; faltan en la UI los filtros de servidor `minDaysOverdue`, `minOverdueInstallments` y `entryReason`.
- **#119 (28-oct, V2-18g1-c #335)** — El impacto de cambios de ventana, tope o umbrales globales devuelve 0 alumnos (coherente con D-350); la UI lo explica.
- **#120 (28-oct, V2-18g1-c #335)** — `INVOICE_GENERATED`/`APP` sigue pudiendo apagarse aunque D-340 dice que las notificaciones in-app no se apagan.
- **#121 (28-oct, V2-18g1-c #335)** — Cuatro filas «siempre activo» de la matriz de preferencias del alumno son estáticas porque el backend no las expone.
- **#122 (28-oct, V2-18g1-c #335)** — Front de recordatorios sin verificar: excepciones con carreras/cursos, impacto mayor a 0, publicación directa del director, historial con varias versiones, Gestión en modo claro y estados de error/carga.
- **#123 (28-oct, V2-18g1-c #335)** — Mockup no reproducido en el front de recordatorios: fecha de ejemplo en las fichas, Deshacer de 8 s al descartar y hora de cálculo del impacto.
- **#124 (28-oct, V2-18g1-c #335)** — El grupo «Facturación» del sidebar no se hizo.
- **#125 (28-oct, matriz de autorización #334/#336)** — Hallazgos de la matriz de autorización (Q12): `GET /me/program-enrollments/{id}/invoices` responde 403 al ajeno (el resto de `/me/**` da 404); en `/authorization-requests` (list/detail/approve/reject/withdraw) la autorización por dato se resuelve dentro del use case; en cancelaciones de factura, notas de crédito y allocations el rol se resuelve con `@PreAuthorize` en el servicio; lecturas abiertas a cualquier autenticado en `/programs`, `/courses`, `/terms`, `/subjects`, `/holidays`, `/elective-groups`, `/payment-config` y `/payment-config/qr-image`.
- **#126 (28-oct, matriz de autorización #334/#336)** — Tipos de recurso sin fixture de propiedad en la matriz (invoice, course-enrollment, program-enrollment-application, notifications, attendance justify, exam-board-registration, sessions, comisiones de cursos) y rutas change-section, attendance POST, section-evaluation-configs, grade-items y attendance/export sin demostrar propiedad: candidatas a un PR3 de Q12.
- **#127 (28-oct, matriz de autorización #334/#336)** — `AuthorizationMatrixTest` tarda ~130 s con `@SlowTest`; partirlo por módulo si la CI lo rechaza.
- **[RESUELTO] #128 (28-oct, 09d1 #347, BLOQUEANTE de 09d2)** — resuelto en #352 (28-oct). La baja legada registra `TERM_CLOSED_WHILE_SUSPENDED` con un evento `AFTER_COMMIT` que traga el error y no tiene reintento ni outbox: si falla, la inscripción queda dada de baja y el estado de cobranza SUSPENDED (se levantaría con `ACCOUNT_SETTLED` sobre una inscripción dada de baja, o quedaría suspendido para siempre). Resolver antes de que el estado nuevo sea fuente de verdad: `@ApplicationModuleListener` con `ProcessedEffectGuard` o que el paso nocturno cierre estados SUSPENDED de inscripciones inactivas.
- **[RESUELTO] #129 (28-oct, 09d1 #347, BLOQUEANTE de 09d2)** — resuelto en #352 (28-oct). Mes saltado: si la corrida del día 1 falla y se recupera más de un mes después, solo se evalúa el último mes cerrado (`closedMonth` sale de `businessDate`) y se saltan los intermedios. Iterar los meses pendientes con la política y las cuotas de cada corte.
- **#130 (28-oct, 09d1 #347, decisión de Gabriel antes de 09d2)** — Hechos al corte: (a) una factura `PAYMENT_UNDER_REVIEW` por comprobante subido después del corte sobre una cuota vencida al corte no se cuenta; (b) una factura cancelada después del corte no se cuenta (indulgente) mientras una emitida después con `due_date` anterior sí; (c) un contracargo entre el 31 y la corrida del día 1 deja la factura como impaga al corte y suspende a quien pagó a tiempo (D-473 no lo dice).  **[RESUELTO 29-oct: D-490, estado real al corte]**
- **#131 (28-oct, 09d1 #347)** — El listener de pago usa `REQUIRES_NEW` dentro de `afterCommit` (segunda conexión con la primera ocupada: confirmar el tamaño del pool o pasar a `@ApplicationModuleListener`); si falla, el levantamiento se retrasa hasta la noche. Divergencia legado vs nuevo visible en los 4 GET hasta 09d2 (anual vencida no suspende, 404 sin estado).
- **#132 (28-oct, 06c1 #346)** — Aprobar una propuesta de precio vieja cancela una versión que el director publicó después para la misma fecha (coherente con D-277, pero el director publicó más tarde); `publishDirectly` no avisa si hay propuesta abierta. Falta test de carrera aprobar vs vencer.
- **#133 (28-oct, #345)** — D-343 ("falta el tablero de diferidos") cumplido con el panel de avisos del Financiero; actualizar la nota en el registro de Obsidian y del repo.
- #134 · Verificar contra la app corriendo el wizard de inscripción tras el front 04b1c-2b (pendiente, 28-oct)
- **#135 (29-oct, #356 / 11a-2)** — El fallo total del estado de cobranza se sigue tragando con log y no aparece como ítem FAILED. Faltan tests de concurrencia b5/b9 (pago e imputación simultáneos). `closeFinishedCycles()` quedó sin llamadores.
- **#136 (29-oct, #365 / 11a-4)** — La retención por `PREVIOUS_STEP_FAILED` no cubre los pasos por inscripción (cumplimiento, baja al cierre). Una corrida colgada en RUNNING a las 06:00 solo loguea warn, sin alerta.
- **#137 (29-oct, #368 / 11a-5)** — El paso de avisos no retiene cuentas inconsistentes (falta decisión D-xxx si se quiere). `PLANNING_RUN_TIME` quedó en 05:00 y hay una brecha de un día para cuotas emitidas a las 04:00, que cierra 11b.
- **#138 (29-oct, #354 / 04b1c-2a)** — El monto declarado no se valida contra el precio del curso. Un reintento con la misma Idempotency-Key devuelve 409 en vez del 201 original. Falta test de archivo mayor a 5 MB. El endpoint viejo `POST /me/invoices/{id}/bank-transfer-receipts` sigue vivo (D-471 parcial).
- **#139 (29-oct, #374 / Q13a-fix)** — La nulabilidad del contrato quedó parcial: faltan campos calculados (`*ByName`, `courseName`, `blockedBy`, `telefono`, `CourseResponse`, `ProgramResponse`, `ChargebackSummaryResponse`); hace falta un segundo PR. `Money` conserva las propiedades fantasma `negative` y `zero` y no declara required amount/currency (follow-up).
- **#140 (29-oct, #372 / 11b-1)** — Faltan 11b-2 (reintentos, en curso) a 11b-6, g11 (10.000 inscripciones), purga de corridas a 13 meses, `SubjectLockSequence` y el orden de locks en `MonthlyInstallmentRowProcessor`. D-448 existe solo en Obsidian y falta copiarla al registro del repo cuando se implemente. La emisión para altas del día 2 al 5 es una pregunta de producto abierta (V2-12 Q12-4). Hasta que existan 11b-2 y 11b-6, una noche incompleta o una caída el día 1 deja el mes sin emitir y solo queda un `log.error` (bloqueante antes de producción).
- **#141 (29-oct, #360 / 11a-3)** — La gracia no se aplica en `OVERDUE_STATUS_BEFORE_THE_DUE_DATE`. I-08 e I-19 escanean todo el historial sin acotar. Eventos duplicados si la misma noche se re-ejecuta, y una notificación por cuenta sin tope.
- **#142 (29-oct, #367 / 11a-F)** — Los ítems de corridas no traen el nombre del alumno (se muestra 'Cuenta corriente #N'). 'Corridas' entra por un botón en el encabezado de Facturación porque el grupo del sidebar no existe.
- **#143 (29-oct, V2-14b)** — `/me/credit-balance` tiene default ARS (deuda ajena a esa spec).
- **#144 (29-oct, Q13b)** — La línea base de desvíos de mocks contra el contrato tiene 144 entradas (cortes 3 y 3b pendientes).

## 55. Emisión de recuperación y vigía del día 1 (revisión de V2-11b-6, #382, 30 de octubre de 2026)

1. **Simulación con la fecha de hoy (i).** `MonthlyInvoiceSimulationJob` usa la fecha en que corre y no el día 1 del período siguiente: su vista previa muestra el vencimiento desde hoy, no el que dará la emisión nocturna del día 1. **Decidido por D-511 (pendiente de implementar):** el job recibe una fecha de emisión explícita y muestra el vencimiento que dará la emisión del día 1 (día 1 + dueDays) (contexto: D-509, que fija el vencimiento desde la emisión real).
2. **Mensaje de RETRIES_EXHAUSTED y alertas mensuales (ii).** El mensaje muestra tipo, id de inscripción y causa, sin nombre del alumno ni enlace, porque el evento no los trae. Además, `GET /billing-run-alerts` no incluye las alertas mensuales del vigía: eso va a 11b-F1.
3. **Garantías de comprobantes en la base (iii).** Las garantías "el monto cubre el saldo" y "el ítem pertenece a la cuenta de la factura" viven solo en el alta (`BankTransferReceiptSelectionPlanner` y `SelectedInvoicesBelongToAccountPolicy`) y no tienen constraint en la base (V130). Un comprobante PENDING sin resolver protege la cuota indefinidamente en todos los cortes. **Decidido por D-510 (pendiente de implementar):** esa protección tiene tope de 10 días hábiles desde la carga; a los 10 días hábiles se avisa a ADMINISTRATIVO y desde el siguiente corte la cuota cuenta como vencida. Las garantías de base de datos siguen como deuda (contexto: D-490).
4. **Alerta "no corrió" con falso positivo posible (iv).** `MonthlyInvoiceRunMissedEvent` sale una sola vez por período. Puede ser falso positivo el día 1 a las 06:00 si la noche tardó más de 3 h, y no hay retiro posterior de la alerta.
5. **Simulación de hoy desactualizada (v).** "Simulación de hoy" no garantiza que refleje cambios de precio o descuento cargados después de simular.
6. **Factura cancelada después del corte (vi).** La query de deuda al corte exige `document_status='ISSUED'` sin mirar el estado al corte: una factura cancelada después del corte debería contar como estaba al corte (D-490 b). Pendiente de corrección.

## 56. Posibles bugs hallados por las olas de cobertura de casos de uso (31-oct-2026)

Hallazgos reportados por el agente de tests de la ola de cobertura de casos de uso. Se detectaron leyendo el código, **no verificados en ejecución**: confirmar con el test indicado antes de decidir.

1. **QA-001: una solicitud de modificación de comisión rechazada deja los horarios cambiados**
   - **Encontrado en**: ola de cobertura de casos de uso de academicstructure, [Gabriel030/agustina-bermejo-app#440](https://github.com/Gabriel030/agustina-bermejo-app/pull/440), 31-oct-2026.
   - **Qué pasa**: `RequestSectionModificationService` borra y recrea los horarios de la comisión al pedir la modificación, antes de que Dirección la apruebe. `RejectSectionModificationService` solo baja el flag de solicitud pendiente e ignora el motivo, así que el rechazo no revierte los horarios.
   - **Impacto**: una solicitud rechazada deja los horarios cambiados, y eso afecta el horario real de los alumnos.
   - **Riesgo**: ALTO.
   - **Test que lo demostraría**: comisión con horarios A, pedir una modificación a horarios B, rechazarla y verificar que los horarios siguen siendo A. Mientras el bug exista, el test debería fallar porque quedan B.
   - **Estado**: sin arreglar, a decidir.

2. **QA-002: request, approve y reject de modificación de comisión no validan el estado**
   - **Encontrado en**: ola de cobertura de casos de uso de academicstructure, [Gabriel030/agustina-bermejo-app#440](https://github.com/Gabriel030/agustina-bermejo-app/pull/440), 31-oct-2026.
   - **Qué pasa**: las operaciones de solicitud, aprobación y rechazo de modificación de comisión no validan que la comisión esté pendiente. Se puede aprobar o rechazar una comisión que no está pendiente sin que haya error.
   - **Impacto**: transiciones de estado inválidas se aceptan en silencio.
   - **Riesgo**: MEDIO.
   - **Test que lo demostraría**: intentar aprobar y rechazar una comisión sin solicitud pendiente y verificar que se devuelve un error de dominio. Según el hallazgo, hoy no se devuelve.
   - **Estado**: sin arreglar, a decidir.

3. **QA-003: `DeactivateClassroomService` no chequea comisiones activas que usan el aula**
   - **Encontrado en**: ola de cobertura de casos de uso de academicstructure, [Gabriel030/agustina-bermejo-app#440](https://github.com/Gabriel030/agustina-bermejo-app/pull/440), 31-oct-2026.
   - **Qué pasa**: al desactivar un aula no se verifica si hay comisiones activas que la usan.
   - **Impacto**: comisiones activas quedan asignadas a un aula desactivada.
   - **Riesgo**: MEDIO.
   - **Test que lo demostraría**: desactivar un aula asignada a una comisión activa y verificar que la operación se rechaza con error de dominio. Según el hallazgo, hoy no se rechaza.
   - **Estado**: sin arreglar, a decidir.


## 57. Gaps de QA de la tanda del 31-oct: pruebas visuales, fixtures y rebase (31-oct-2026)

Hallazgos de la tanda de merges del 31-oct (#444 a #454). Son deuda operativa, no bugs de producto.

1. **Pruebas visuales de H1, H2 y H5 front sin hacer contra backend real.** Las pantallas de egreso del alumno (#450), bandeja de justificaciones (#451) y Mis cursos (#455, en PR) no se verificaron en 390px ni en modo oscuro con el backend corriendo. Motivo: falta un seed con alumno elegible (para egreso y para cursos sueltos). Cierre: sumar esos alumnos al seed y recorrer las tres pantallas en navegador contra backend real.
   - **Estado**: sin arreglar, requiere seed.

2. **`term.type` sin NOT NULL por ~120 fixtures de tests.** Agregar la restricción NOT NULL rompe unos 120 fixtures que crean períodos lectivos sin tipo. Corrección: limpiar los fixtures (asignar tipo explícito) y recién después agregar la restricción.
   - **Estado**: sin arreglar.

3. **origin/develop quedó con tests sin compilar (~1 h).** El choque entre #445 (H2 backend) y #448 (H5 backend) dejó develop con tests que no compilan durante aproximadamente una hora, hasta el fix #453. Regla: antes de abrir un PR, rebasar la rama sobre origin/develop y compilar los tests, sobre todo si el PR toca módulos que otro PR recién mergeado también tocó.
   - **Estado**: regla de proceso pendiente de incorporar al workflow.

4. **Tres clases de tests de billing con tipo de período nulo.** Tres clases de tests de billing usan períodos con tipo nulo. No quedaron identificadas por nombre en esta nota; buscar por `term.type` nulo. Se corrigen junto con el punto 2.
   - **Estado**: sin arreglar.

## 58. Hallazgos y pendientes de la tanda del 1-nov-2026 (QA-004 y gaps de producto)

Hallazgos de los merges del 31-oct y 1-nov (#452 a #468) y del trabajo de QA posterior. Los que tienen PR indicado ya están corregidos en ese PR; el resto sigue abierto.

1. **QA-004: doble reserva de aula al aprobar modificaciones de comisión.**
   - **Qué pasa**: al aprobar modificaciones de comisión, el aula podía quedar reservada dos veces en el mismo horario.
   - **Corrección**: #462, con lock ordenado en `SectionModificationApprover`.
   - **Mismo problema en el alta por ciclo**: `CreateCycleSectionService` tenía la misma doble reserva. Corregido en #464.
   - **Estado parcial**: sigue sin existir constraint de exclusión en `section_schedule_slot`. Hoy la protección es solo de aplicación (lock).
   - **Pendiente**: evaluar una constraint de exclusión en base para `section_schedule_slot`.

2. **La UI de inscripción a materias no mostraba comisiones.** `useMateriasDelPlan.js` no enviaba `subjectId`, así que el alumno no veía comisiones abiertas al inscribirse.
   - **Corrección**: #466 (mergeado el 2-nov-2026).
   - **Pendiente**: el `test.fixme` de `enrollment.spec.js:14` se activa cuando se pruebe contra backend real.

3. **No existía API para fijar `maxAbsencePercent` de una comisión.** Solo lo cargaba el seed, así que el riesgo de asistencia no se podía calcular en producción.
   - **Corrección parcial**: PR #469 (abierto a la fecha de esta nota, CI verde) agrega la API en PUT y POST de comisión.
   - **Falta**: el alta por ciclo (`CreateCycleSectionService`) no recibe el campo. Según la nota de QA, no se agregó por `QualityRulesTest`. Hay que decidir si el alta por ciclo también lo acepta.

4. **Botón "Deshacer" del mockup de justificaciones sin endpoint.** El mockup de la bandeja de justificaciones (H2) muestra "Deshacer", pero no existe endpoint de reversión de una decisión de justificación.
   - **Estado**: sin arreglar. Decidir si la reversión entra en el MVP o se quita del mockup.

5. **`term.type` sin NOT NULL.** Ver también el punto 2 de la sección 57. Agregar la restricción rompe unos 120 fixtures que crean períodos sin tipo.
   - **Estado**: sin arreglar.

6. **Test flaky `TermTypeCatalogMigrationTest`.** Falla de forma intermitente con `tpl_v165 still has open connections`. La causa no está investigada.
   - **Estado**: sin arreglar. Revisar el cierre de conexiones del test o de la base de referencia antes de la siguiente ola de migraciones.

7. **Webhook de Mercado Pago: payload crudo sin retención.** Desde #468 el webhook guarda el evento crudo (payload completo) aun con billing apagado o en MIRROR. No hay política de retención ni limpieza de esa tabla.
   - **Idea pendiente**: guardar el evento crudo también en FULL, para tener trazabilidad completa de todos los modos.
   - **Estado**: sin arreglar. Definir retención (días, purga) antes de que el volumen crezca.

8. **Riesgo aceptado: eventos con billing apagado no se reprocesan al encender.** Si un evento llega con billing en OFF o MIRROR, no se vuelve a procesar al pasar a FULL. Los listeners de `@ApplicationModuleListener` quedan marcados como completados en el registro de publicaciones de Modulith aunque el método se haya saltado.
   - **Decisión**: Gabriel la tomó el 1-nov-2026. Es solo hacia adelante. Ver [[Decisiones del apagado de billing (31-oct)]], sección "Actualización 1-nov".

9. **OpenAPI declara `Percentage` como objeto, pero viaja como número.** El contrato no coincide con la respuesta real. El front está bien: consume el número.
   - **Estado**: sin arreglar en el contrato. Documentarlo como número.

10. **Pantallas faltantes del MVP.** No existe pantalla para:
    - Pestañas "Académico" y "Evaluación" del legajo.
    - Roster de preceptor y administrativo.
    - Carga de notas del docente.
    - **Estado**: requieren mockup con `ux-advisor` antes de codificar.

11. **`TermResponse` no expone `enrollmentOverride`.** El front no puede mostrar si la inscripción de un período está abierta de forma manual o según ventana.
    - **Pendiente**: exponer el campo y agregar la píldora "Abierta (manual)/Según ventana" en H3.

12. **Ventana de inscripción: obligatoria en el contrato, opcional en el mockup H3.** El contrato OpenAPI la exige; el mockup la muestra como opcional.
    - **Estado**: decisión de producto pendiente. Hasta definirla, el contrato manda.

## 59. Resiliencia, errores y seguridad: épica nueva (2-nov-2026)

Origen: una prueba contra backend real mostró al front en un bucle de 481 pedidos `GET /me` → 403 → refresh → `/me` (el `PLATFORM_ADMIN` no podía iniciar sesión; se permitió `GET /me`).

1. **Defecto concreto, sin arreglar:** `frontend/src/api/client.js:96-104` refresca y reintenta ante 401 **y 403**, sin tope, sin un solo refresh en vuelo y con rotación del refresh token en cada vuelta. Además un token vencido responde 403 (no 401) porque falta un `AuthenticationEntryPoint`.
2. El contrato de errores no dice si un error es reintentable (sin `retryable` ni `Retry-After`), y varios 4xx/5xx salen sin cuerpo.
3. Faltan: rate limit fuera de `/auth/*`, timeouts de pool/consultas/Mercado Pago y tope de reintentos (dead letter) de la cola de eventos.
4. Seguridad: la matriz cubre rol por endpoint, pero ownership solo en 19 filas; subidas validadas por `Content-Type` del cliente; JWT sin revalidar por 15 min.
5. Se pidió auditar los endpoints uno a uno, entender Spring Security y hacer pentest.
- **Estado**: plan, hallazgos con evidencia y 8 decisiones abiertas en [[Épica 24 - Resiliencia, errores y seguridad]]. La fase 24.0 (contención del bucle) es un paquete y no depende de nada.

## 60. Operaciones con riesgo de concurrencia e idempotencia (3-nov-2026)

Origen: dos dobles reservas de aula por concurrencia (`SectionModificationApprover`, `CreateCycleSectionService`) que ningún test detectaba; inventario 25.B1 de todas las escrituras.

1. **Refresh token sin lock ni versión** (`RefreshTokenService.java:26-37`): dos refrescos simultáneos con el mismo token ambos tienen éxito; el front de 24.2 debe serializarlo y el backend hacerlo atómico.
2. **Inscripción a comisión con chequeo antes del lock** (`SubjectSectionEnrollmentService.java:85-125`, lock en `:245`) y sin único (alumno, comisión); cambio de comisión y bajas con promoción tampoco bloquean primero.
3. **Notas duplicables**: `GradeItemService.java:77-103` hace upsert sin índice único `(inscripción, tipo, número)`; tampoco hay lock al recalcular la condición.
4. Sin test de dos hilos: asistencia, mesas de examen (tope de intentos), aprobación de ciclo, baja de aula, webhook de Mercado Pago, reset de clave. Billing sí tiene 14 ITs.
5. 12 sitios con `LocalDateTime.now()` sin `Clock` (ventanas de inscripción, anuncios programados, ciclos).
- **Estado**: tabla completa, riesgos y paquetes en [[Inventario de operaciones con riesgo de concurrencia e idempotencia (25.B1)]].


## 61. Auditoría de endpoints 24.4a: hallazgos de autorización y validación (3-nov-2026)

Origen: auditoría de 420 endpoints de `origin/develop` (78 con ownership verificado, 150 no verificados, sobre todo billing).

1. **Crítico A1**: `POST /attendance/{id}/justify` deja a cualquier DOCENTE justificar ausencias de comisiones ajenas (`AttendanceController.java:154-159`, `JustifyAttendanceService`).
2. 17 `@RequestBody` de escritura sin `@Valid` (incluye descuentos, config de pagos y adelantado anual) y solo 21 de ~115 DTOs con límites de tamaño o rango (A3, A5, A2).
3. Cambio de email de staff sin verificación + reset de clave al email nuevo permite tomar cuentas dentro del alcance del rol, sin auditoría (A4).
4. La matriz de autorización cubre ownership en 26 filas; faltan comisiones de curso, justificación, notas, anuncios, facturas, reembolsos y notificaciones (A7).
5. Enumeración 403/404 en notificaciones y baja de staff; detalle de solicitudes de autorización sin verificar el contenido (A6, A8).
- **Estado**: tabla y propuestas de test en [[Auditoría de endpoints (24.4a)]] y [[Hallazgos de seguridad nuevos (24.4a)]].


## 62. No se puede encender facturación: falta el proceso de corte y el preflight (3-nov-2026)

Origen: lectura de `platform` en `origin/develop` para la spec del corte.

1. `PlatformFeatureController` siempre manda `BillingModeChangeClearance.NONE`: `MIRROR→FULL` da siempre 409 (`INVALID_BILLING_MODE_TRANSITION`); nadie afirma `cutoverCompleted`.
2. `OFF→FULL` no exige corte ni preflight en `BillingModeStateMachine` (hueco frente a D-479 y a "solo hacia adelante").
3. El 409 `STALE_FEATURE_VERSION` no informa quién ni cuándo cambió; no hay endpoint de estado con versión ni de listado de `feature_change_log` para Auditoría.
4. Choque a resolver: D-479 (saldo de apertura, 19C-5c) vs decisión del 31-oct (sin backfill, sin asistente de corte).
- **Estado**: especificado, sin implementar; ver [[Spec funcional - Proceso de corte de facturación]] y [[Spec técnica - Proceso de corte de facturación]] (paquetes CUT-1 a CUT-5).


## 63. Auditoría de endpoints 24.4b: email/DNI, webhook de Mercado Pago y archivos (3-nov-2026)

Origen: lectura de los 150 endpoints que 24.4a dejó sin verificar.

1. `PUT /me` cambia email y DNI sin reautenticar y sin reiniciar `emailVerified` (B1).
2. Webhook MP: firma correcta pero sin frescura de `ts`, sin dedup en modo no FULL y `data.id` sin sanear en logs (B2, B3).
3. El pago MP se acredita por `external_reference` sin vínculo con una preferencia emitida; `parseLong` da 500 si no es numérico (B4).
4. `AuthorizationRequestController` sin `@PreAuthorize` (A8 resuelto, defensa solo en el servicio) y subidas validadas por `Content-Type` declarado en 4 flujos (B5, B6, B7).
- **Estado**: análisis hecho, sin correcciones; ver [[Hallazgos de seguridad nuevos (24.4b)]] y [[Auditoría de endpoints (24.4b)]].


## 64. Auditoría del cambio de rol y test directo de Pagos (14-nov-2026)

Origen: agentes `E29 G4` (auditoría de personal) y `E2 pagos-oculto`, verificados contra `origin/develop`.

1. El **cambio de rol del personal no existe como operación**: no hay endpoint ni caso de uso que quite o reemplace un rol (`UpdateStaffRequest` no tiene campo `role`; los `getRoles().add` son solo altas y seeders). Cuando se construya, auditarlo con `STAFF_ROLE_CHANGED` en el enum y en el CHECK de `audit_log`, y su spec define quién puede asignar qué rol, qué pasa con el perfil de instructor y con las sesiones activas.
2. Se audita solo el **alta de personal** desde `CreateStaffService`. No se auditan `FirstDirectorCreator`, `PlatformAdminProvisioner` ni los seeders; la alta masiva queda cubierta por `DATA_IMPORT_*`.
3. Hueco menor de tests: `ModuleGate.test.jsx` solo prueba el gate con el rol administrativo; la ruta directa `alumno/pagos` con facturación apagada no tiene test propio (el código es genérico por rol). Se cubre cuando otra pantalla del alumno toque `ModuleGate`; no justifica un PR solo de tests.
- **Estado**: anotado, sin corregir.

## 65. Nulabilidad mal declarada en `MyCourseSectionEnrollmentResponse` (14-nov-2026)

Origen: agente `E2 detalle-curso-front` al implementar el detalle de curso (#903); verificado contra `contracts/openapi.json` en `origin/develop`.

- El esquema marca como **obligatorios y no nulos** `finalScore`, `droppedAt`, `instructorTitular`, `instructorAdjunto` y `schedule`, pero en la práctica pueden venir vacíos (nota final antes de cerrar, baja inexistente, sin docente adjunto). El DTO Java tiene `Grade finalScore` sin anotación de nulabilidad.
- Efecto: los fixtures del front deben inventar `finalScore: 0` e `instructorAdjunto: ''` para pasar la validación contra el contrato; el front muestra la nota final solo con estado APPROVED/FAILED.
- Arreglo: declarar `nullable` (o `requiredMode`) en los campos opcionales del DTO y regenerar `contracts/openapi.json`; es un cambio de contrato que **relaja** campos (no rompe a quien los lee, pero sí a clientes generados con tipos estrictos): revisar con la etiqueta `contract-break-approved`. Revisar otros DTO con el mismo patrón.
- **Estado**: anotado, sin corregir.


## 66. Seed de rendimiento: hallazgo de la auditoría no reproducido (15-nov-2026)

Origen: agente `E29 F5`. La auditoría del 13-nov decía que `perf/seed.sql` ya no funcionaba con el esquema actual.

- **Reproducción:** Postgres 16 limpio + Flyway 10 con las 224 migraciones (hasta V247) y luego `perf/seed.sql` con `ON_ERROR_STOP`: terminó en COMMIT (650 alumnos, 6.500 facturas). El `INSERT` en `term` con `description` entra bien.
- **Matiz real:** el seed NO carga sobre un esquema vacío; depende de filas que crea el demo seeder Java (institución 1, programas 1 y 2, term 1, evaluation_scheme 1, person 1, instructor 1, price_version 1). Es lo que dice `perf/README.md` («con el backend ya arrancado»), no una deriva de columnas.
- **No verificado:** no se levantó el backend con perfil `local,demo`, así que no se probó el seed sobre los datos reales del demo seeder (si el fallo original venía de ahí, por ejemplo colisión de ids, no se vio) ni `measure.py` ni `load.py`. Pedir a quien hizo la auditoría el error exacto.
- **Test vigía:** posible pero duplicaría en un fixture lo que ya hace el demo seeder; no se hizo.
- **Estado**: cerrado sin cambios, con la salvedad anterior.
