---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: spec escrita (31-oct-2026); decisiones de Gabriel del 31-oct aplicadas (preguntas 1 a 4 resueltas, 10 pendientes); no implementada
---

# Plan de implementación — Certificado de alumno regular

Índice maestro de [[Épica 23 - Certificado de alumno regular]]. Cada fase es autocontenida: quien implementa una fase lee **solo su documento** y las "Convenciones compartidas" de abajo. Base: [[Investigación - Definición de alumno regular]]. Código verificado contra el worktree `refactor/o5a-announcement-uses-evaluation-api` y `origin/develop` (31-oct-2026).

## Qué resuelve y para quién

Un alumno (o su administrativo en su nombre) necesita un **PDF de alumno regular** de una carrera o de un curso, con código/QR verificable, vencimiento y registro de quién lo pidió. Lo emite staff o, cuando todo es verificable por el sistema, el propio alumno. Reemplaza la constancia al vuelo actual (sin vencimiento ni control).

## Reglas de negocio (de Gabriel, 31-oct) y cómo se cumplen

| # | Regla | Diseño |
|---|---|---|
| a | Billing prendido: validar que esté al día | Modo `FULL`: "al día" = **sin deuda vencida** (`hasOverdueDebt`, el criterio de mora existente; D4, no "sin ninguna deuda"). Hay deuda vencida → no se emite (`STUDENT_HAS_DEBT`), el pedido queda en la bandeja de staff con ese motivo y sale solo por excepción (c) (D3, D4) |
| b | Billing apagado: validación manual | Modo `OFF` (y `MIRROR` por defecto, pregunta 6): quien emite **tilda** "Confirmo que el alumno está al día (verificado fuera del sistema)"; se registra quién y cuándo (y evidencia opcional/obligatoria, pregunta 9). Sin la confirmación → `STANDING_NOT_CONFIRMED`. Si el pedido lo hizo el alumno, la confirmación la hace staff desde la bandeja de pedidos (D3, a confirmar) |
| c | Excepción por reclamo ante organismo | Pedido de excepción con motivo y datos del reclamo obligatorios; lo autoriza el **Director** (no quien lo pidió); queda auditado; autorización de un solo uso y con vencimiento |
| d | El alumno descarga | `GET /me/regular-certificates/{id}/pdf` (solo suyo, vigente) |
| e | Vencimiento | `expires_at = fecha de emisión + validityDays`; `validityDays` configurable por el Director, entre 1 y 180, default **30** (decidido por Gabriel 31-oct, D2) |
| f | Se registra que lo pidió | Tabla `regular_certificate_request`: toda solicitud (aprobada, rechazada por no regular, bloqueada por deuda, pendiente de staff) con quién, cuándo, canal y resultado |
| g | No hay otro hasta que venza | Índice único parcial por (tipo, inscripción) donde `status = 'VALID'` + vencimiento perezoso/job; pedir de nuevo con uno vigente devuelve el vigente (`ALREADY_ISSUED`, 409 con el id) |
| h | Roles | Emite `ADMINISTRATIVO` y `DIRECTOR`; autoriza excepciones `DIRECTOR`; configura `DIRECTOR`; el alumno siempre puede pedir y descargar lo suyo: se emite al instante si es `FULL` y sin deuda vencida, y si no queda como pedido pendiente de staff (D3, a confirmar); `PRECEPTOR` y `DOCENTE` no (pregunta 3) |
| i | Autenticidad | Se **reutiliza** el código Crockford 16, el QR vectorial y la página pública `/verificar/<código>` de la Épica 21 (fases 21.1, 21.2, 21.F1) |

## Ubicación y módulo (ADR 0002, `docs/context/modules.md`)

Capas: `shared < identity < academicstructure < enrollment < attendance < evaluation < billing < graduation < announcement < notification`. **Propuesta: dentro del módulo `graduation`, subpaquete `certificate.regular`**, junto al motor de la Épica 21 (`graduation.certificate`). Motivos: (1) `graduation` ya aloja las constancias y es el dueño del motor de PDF/QR/verificación que se reutiliza; (2) está por encima de `enrollment`, `attendance`, `evaluation` y `billing`, así que consulta sus `api` hacia abajo sin inversiones; (3) un módulo nuevo `certificate` necesitaría un lugar en la cadena de capas y depender de `graduation` (código, QR, plantillas) o duplicarlo; (4) `notification` queda arriba y recibe eventos. Alternativa descartada: módulo propio — recién conviene si se suman más tipos de certificados (analítico, materias aprobadas) y se extrae el motor; queda anotado como posible extracción, sin costo ahora porque el motor ya vive en subpaquete aparte. Es módulo **núcleo** (no add-on) y debe funcionar con billing apagado.

Dependencias hacia abajo que requieren una `api` nueva o promovida: `attendance.api.AttendanceStandingFinder` (envuelve `AttendanceRiskCalculator`, 23.1); `enrollment.api` (`ProgramEnrollmentFinder`, `SectionEnrollmentFinder` existen; se agrega lectura del estado de la inscripción a curso y su fin de término si falta, 23.1); deuda: puerto `graduation.api.GraduationDebtQuery` de Épica 19 (C3b1) con `BillingGraduationDebtAdapter` y `NoBillingGraduationDebtQuery`; se agrega un método `hasOverdueDebt(studentId)` (hoy el puerto cubre `hasDebt` del egreso).

## Reglas de deuda (diseño completo)

Entrada: `RegularCertificateStandingGate.resolve(studentId, IssueIntent)` (especialista de `graduation`; sin `@Transactional`). Inyecta `platform.api.BillingModeGate` y `GraduationDebtQuery`. **El modo siempre lo lee el servidor**, el cliente no lo envía.

| Modo (`BillingModeGate.currentMode()`) | Qué hace el gate | Resultado registrado (`standing_basis`) |
|---|---|---|
| `FULL` | Pregunta `GraduationDebtQuery.hasOverdueDebt(studentId)`. Sin deuda → pasa. Con deuda vencida → `STUDENT_HAS_DEBT` (sin confirmación manual posible; solo excepción) | `BILLING_VERIFIED` |
| `OFF` | El sistema no sabe de deuda. Exige `standingConfirmed = true` en el pedido de emisión (y evidencia si se decide, pregunta 9). `NoBillingGraduationDebtQuery` devuelve "sin deuda" pero **no alcanza**: el gate no se apoya en él para OFF | `MANUALLY_CONFIRMED` + `confirmed_by`, `confirmed_at` |
| `MIRROR` | Hay datos de cobranza importados de otro sistema (19C-5, formato aún sin definir): hasta que esa fase defina la fuente, se trata **como `OFF`** (confirmación manual). Cuando exista el estado espejo, pasa a verificarse como `FULL` (pregunta 6) | `MANUALLY_CONFIRMED` |
| Cualquiera + excepción aprobada | Ver [[Fase 23.3 - Excepción por reclamo ante organismo]]: el gate acepta una `CertificateExceptionApproval` vigente de ese alumno e inscripción; la consume | `EXCEPTION_APPROVED` + `exception_id` |

Notas: la matrícula (`EnrollmentFeeRequirementService`, alcance `CERTIFICATE`) que exige la constancia actual **se mantiene en `FULL`** como parte de "al día" (pregunta 4; D4: mantenida por defecto, a confirmar) y se omite en `OFF`/`MIRROR`. Con `OFF` no hay pantalla de deuda: ninguna llamada a billing. Test obligatorio (T4 de Épica 19): el certificado completo con `OFF`.

## Modelo (cross-fase)

```
regular_student_certificate
  id, version
  code varchar(16) UNIQUE NOT NULL            -- mismo generador que Épica 21
  kind PROGRAM | COURSE
  program_enrollment_id NULL FK / course_enrollment_id NULL FK   -- CHECK exactamente una
  student_id NOT NULL
  status VALID | EXPIRED | REVOKED
  issued_at timestamptz, expires_at timestamptz, validity_days int
  issued_by_id, issue_channel STAFF | STUDENT_PORTAL
  request_id FK regular_certificate_request
  billing_mode_at_issue OFF | MIRROR | FULL
  standing_basis BILLING_VERIFIED | MANUALLY_CONFIRMED | EXCEPTION_APPROVED
  standing_confirmed_by_id NULL, standing_confirmed_at NULL, standing_evidence varchar(500) NULL
  exception_id NULL FK certificate_exception_approval
  snapshot jsonb NOT NULL                     -- datos del alumno, carrera/curso, veredicto de regularidad, plantilla
  template_version_id NULL / template_version int
  registry_number varchar NULL                -- pregunta 12
  pdf_sha256 char(64), pdf_path varchar
  revoked_at, revoked_by_id, revocation_reason
UNIQUE INDEX (program_enrollment_id) WHERE status = 'VALID'
UNIQUE INDEX (course_enrollment_id)  WHERE status = 'VALID'

regular_certificate_request
  id, student_id, kind, program_enrollment_id|course_enrollment_id
  requested_by_id, requested_at, channel STAFF | STUDENT_PORTAL
  outcome PENDING_STAFF | ISSUED | NOT_REGULAR | ALREADY_ISSUED | REJECTED   -- PENDING_STAFF reemplaza a BLOCKED_DEBT (D3, a confirmar): con deuda queda con reasons STUDENT_HAS_DEBT hasta excepción o rechazo
  reasons jsonb, certificate_id NULL

certificate_exception_approval            -- 23.3
  id, student_id, enrollment (igual criterio), organism_kind, organism_reference
  reason varchar(1000) NOT NULL, requested_by_id, requested_at
  status PENDING | APPROVED | REJECTED | EXPIRED | CONSUMED | WITHDRAWN
  decided_by_id, decided_at, decision_reason, valid_until, consumed_by_certificate_id
  CHECK decided_by_id <> requested_by_id
```

Ciclo del certificado: `VALID --vence--> EXPIRED` (automático al pasar `expires_at`); `VALID --revoke--> REVOKED` (Director, motivo). Un `EXPIRED`/`REVOKED` no vuelve a `VALID`; se emite uno nuevo con código nuevo. La unicidad: un nuevo pedido primero **expira de forma perezosa** el vigente vencido (en la misma operación del compositor) y recién entonces inserta; el índice único cubre la carrera concurrente. Un job nocturno (`ExpireRegularCertificatesJob`, `Clock`) lo mantiene consistente para la verificación pública (que igual calcula "vencido" por `expires_at`, no por el flag).

## Patrón de aprobación existente (investigado)

`billing.authorization.*` ya implementa `AuthorizationRequest` (`PENDING/APPROVED/REJECTED/WITHDRAWN/EXPIRED`, motivo obligatorio, `requiredRole`, decisión con `decidedBy`, `OwnAuthorizationRequestDecisionException` — quien pidió no decide —, `AuthorizationRequestStatusChange` como historial, `ExpireAuthorizationRequestsJob`, bandeja del Director). **No se reutiliza el agregado**: está atado a `BillingOperationType` y vive en `billing`, que puede estar apagado (es add-on); el certificado es núcleo. Se **replica el patrón** (misma máquina de estados, mismo bloqueo de auto-aprobación, mismo historial y job de vencimiento) en una tabla propia `certificate_exception_approval`, y se muestra en la bandeja "Aprobaciones" del Director (Épica 3, Fase 4) como un tipo más del listado. Costo/beneficio y alternativa en pregunta 5.

## Convenciones compartidas

- Rama base `origin/develop` recién fetcheado; rama propia por fase (`feat/cert-regular-23-N-<nombre>`), PR contra `develop` con `--base develop`; CI local completo antes del PR; el merge lo hace Gabriel. Flyway: mirar el último número en `origin/develop` y `origin/master` antes de crear una (hoy V152 en develop según la Épica 21; verificar).
- Identificadores y tests en inglés; textos al usuario en castellano; **cero comentarios y cero javadoc**.
- Package-by-feature + Use Case (`docs/context/backend.md`): `graduation.certificate.regular.{entity,repository,usecase,controller,dto,exception,service}`. Coordinador → caso de uso → especialista → herramienta. **Los casos de uso nuevos no declaran `@Transactional`** (R10): lo declara el especialista compositor (`RegularCertificateIssuer`, `CertificateExceptionDecider`). Un caso de uso nunca llama a otro.
- VOs: `Percentage` para los umbrales de asistencia (ya lo usa `AttendanceRiskResponse`); VO nuevo `CertificateCode` (reutilizado de 21.1), `ValidityDays` (1..365). `Money` no aplica (el certificado no mueve plata).
- Tiempo: `Clock` inyectado, nunca `LocalDateTime.now()`.
- OpenAPI **aditivo**: solo rutas nuevas bajo `/regular-certificates` y `/me/regular-certificates`; el endpoint viejo `/me/program-enrollments/{id}/certificates/regular` se conserva y se marca `deprecated`, sin cambiar contrato (fase 23.4).
- Errores: 400/409 con `{ "code": "..." }`: `NOT_REGULAR`, `STUDENT_HAS_DEBT`, `STANDING_NOT_CONFIRMED`, `ALREADY_ISSUED`, `EXCEPTION_NOT_APPROVED`, `EXCEPTION_ALREADY_CONSUMED`, `OWN_EXCEPTION_DECISION`.
- Eventos con ids planos en `graduation.events` (`RegularCertificateIssuedEvent`, `CertificateExceptionRequestedEvent`, `CertificateExceptionDecidedEvent`); `notification` los escucha (hacia arriba nunca llamada directa).
- Observabilidad: log INFO por emisión (`certificateId`, `kind`, `standingBasis`, `billingMode`, canal, actor), WARN en excepciones aprobadas y en fallo de hash; métricas Micrometer `regular_certificate_issued_total{basis}`, `..._blocked_total{reason}`; auditoría de negocio en las tablas (no en logs).

## Matriz de autorización (una fila por endpoint; se agregan a `backend/src/test/resources/security/authorization-matrix.csv`)

| Método y ruta | anon | ALUMNO | DOCENTE | PRECEPTOR | ADMINISTRATIVO | DIRECTOR | ownership |
|---|---|---|---|---|---|---|---|
| `GET /regular-certificates/eligibility?kind=&enrollmentId=` | 401 | 403 | 403 | 403 | 200 | 200 | — |
| `POST /regular-certificates` (emitir) | 401 | 403 | 403 | 403 | 201 | 201 | — |
| `GET /regular-certificates` (registro, filtros) | 401 | 403 | 403 | 403 | 200 | 200 | — |
| `GET /regular-certificates/{id}` y `/{id}/pdf` | 401 | 403 | 403 | 403 | 200 | 200 | — |
| `POST /regular-certificates/{id}/revoke` | 401 | 403 | 403 | 403 | 403 | 200 | — |
| `GET /regular-certificate-requests` (registro de pedidos y bandeja R9) | 401 | 403 | 403 | 403 | 200 | 200 | — |
| `POST /regular-certificate-requests/{id}/confirm` (confirma al día y emite, o tramita con excepción) | 401 | 403 | 403 | 403 | 201 | 201 | — |
| `POST /regular-certificate-requests/{id}/reject` | 401 | 403 | 403 | 403 | 200 | 200 | — |
| `POST /certificate-exceptions` (pedir excepción) | 401 | 403 | 403 | 403 | 201 | 201 | — |
| `GET /certificate-exceptions` y `/{id}` | 401 | 403 | 403 | 403 | 200 | 200 | — |
| `POST /certificate-exceptions/{id}/approve` y `/reject` | 401 | 403 | 403 | 403 | 403 | 200 | el Director no decide la propia |
| `POST /certificate-exceptions/{id}/withdraw` | 401 | 403 | 403 | 403 | 200 (solo la propia) | 200 | autor |
| `GET /me/regular-certificates` | 401 | 200 | 403 | 403 | 403 | 403 | `regular-certificate` |
| `POST /me/regular-certificates` (pedir) | 401 | 201/202 | 403 | 403 | 403 | 403 | inscripción propia |
| `GET /me/regular-certificates/{id}/pdf` | 401 | 200 | 403 | 403 | 403 | 403 | `regular-certificate` |
| `GET/PUT /certificate-settings/regular` | 401 | 403 | 403 | 403 | 403 (GET 200) | 200 | — |
| `GET /verificar/{code}` (reutilizada de 21.2) | 200 | 200 | 200 | 200 | 200 | 200 | — |

(Los accesos "con 403" son filas de test negativo en `AuthorizationMatrixTest`.)

## Pantallas para el paso de diseño (SIN mockup todavía; según `CLAUDE.md` pasan por `ux-advisor` y salen como Artifact con `vidrio-liquido-mockup`)

| # | Pantalla | Rol | Estados a cubrir |
|---|---|---|---|
| R1 | Emisión de certificado de alumno regular (reemplaza el placeholder `constancias`): buscar alumno, elegir carrera/curso, ver veredicto de regularidad con razones, bloque "al día" según modo (FULL: resultado de billing; OFF/MIRROR: casilla de confirmación manual con evidencia), vista previa, emitir | Administrativo/Director | regular, no regular (razones), con deuda (bloqueado + botón "Pedir excepción"), ya emitido (muestra el vigente), modo OFF/MIRROR/FULL, pedido del alumno en cola (confirmar al día o rechazar; con deuda, solo excepción) |
| R2 | Registro de certificados emitidos y de pedidos (tabla con filtros por estado, vigencia, alumno, quién emitió/confirmó) | Administrativo/Director | vigente, por vencer, vencido, revocado, pedidos pendientes de staff, pedidos rechazados |
| R3 | Pedido de excepción (motivo, tipo de organismo, número de expediente, adjuntos opcionales) | Administrativo/Director | validación de motivo, envío |
| R4 | Aprobación de excepciones (tarjeta en la bandeja del Director, con detalle y decisión con motivo) | Director | pendiente, aprobada, rechazada, vencida |
| R5 | Mis certificados de alumno regular: pedir, estado del pedido, descargar PDF, copiar link de verificación | Alumno | puede pedir, no regular, con deuda (sin detalle contable; queda pendiente de administración), pendiente de administración (OFF/MIRROR), emitido/vigente, vencido, rechazado con motivo en lenguaje claro |
| R6 | Configuración: días de vigencia, evidencia obligatoria, texto de la constancia | Director | edición, vista previa |
| R7 | Plantilla del documento (si se usa el editor de la Épica 21: nuevo tipo `REGULAR_STUDENT`) | Director | idem M8/M9 de la Épica 21 |
| R8 | Página pública de verificación con variante "Alumno regular" y "Vencido" | Anónimo | extiende M1 de Épica 21 |
| R9 | Bandeja de pedidos pendientes de staff (pedidos del alumno en OFF/MIRROR o con deuda; por pedido: confirmar al día con evidencia, tramitar excepción o rechazar con motivo). Decisión D3 | Administrativo/Director | pendiente, con deuda (solo excepción), confirmado y emitido, rechazado, bandeja vacía |

## Tabla de fases (orden de dependencia) y estimación (paquetes ≤120k de plataforma; ±30%)

| Fase | Contenido | ~tokens | Depende de | Documento |
|---|---|---|---|---|
| 23.1 | Regla de regularidad (`RegularityEvaluator`), `attendance.api` y lectura de curso en `enrollment.api` | 70k | — (independiente; usa `AttendanceRiskCalculator`) | [[Fase 23.1 - Regla de regularidad]] |
| 23.2 | Dominio, migración, gate de deuda por modo, emisión, vigencia/unicidad, registro de pedidos, PDF, endpoints de staff | 110k | 23.1, **Épica 21 fases 21.1** (código, QR, almacén, PDF) y **Épica 19 C3b1** (`GraduationDebtQuery`; si no está, el gate usa `BillingModeGate` + `InvoiceQueryService` temporalmente y se anota deuda) | [[Fase 23.2 - Emisión, vigencia y control de deuda]] |
| 23.3 | Excepción por reclamo ante organismo (pedido, aprobación del Director, consumo único, auditoría, bandeja) | 80k | 23.2 | [[Fase 23.3 - Excepción por reclamo ante organismo]] |
| 23.4 | Autoservicio del alumno, descarga, aviso (campana), verificación pública (`CertificateVerificationSource`), deprecación del endpoint viejo | 70k | 23.2, **21.2** | [[Fase 23.4 - Autoservicio, descarga, aviso y verificación]] |
| 23.5 | Configuración (vigencia, evidencia) y plantilla: tipo `REGULAR_STUDENT` en el sistema de plantillas | 50k | 23.2; la plantilla editable requiere 21.5/21.6 (mientras tanto, integrada) | [[Fase 23.5 - Configuración y plantilla]] |
| 23.F1 | Front staff: R1, R2, R3, R4, R6, R9 | 100k | 23.2, 23.3, 23.5 + diseño aprobado | [[Fase 23.F1 - Front staff]] |
| 23.F2 | Front alumno: R5 y variantes de R8 | 50k | 23.4 + diseño aprobado | [[Fase 23.F2 - Front alumno]] |
| 23.Q | Cobertura y E2E: escenarios por modo OFF/MIRROR/FULL, excepción, vencimiento con `Clock`, Karate/Bruno de endpoints, Playwright selectivo | 40k | todas | dentro de cada fase (Tests) + cierre en 23.F2 |

**Total ≈ 570k de plataforma** (≈ 5 fases de back, 2 de front). Orden sugerido: 23.1 en paralelo con Épica 21.1; luego 23.2 → (23.3 ∥ 23.4 ∥ 23.5) → F1/F2. Bloqueos reales: motor de la Épica 21 (si Gabriel prioriza esta épica antes que la 21, 23.2 trae un PDF simple con código y QR y 21 lo migra; costo extra ≈ +30k, pregunta 14); módulo `platform` ya mergeado (`BillingModeGate`, `FeatureQuery`), sin bloqueo. **Parte de la Épica 19**: se agrega a su auditoría como consumidor del modo de billing (`CertificateService` ya figura en la tabla de `InvoiceQueryService`).

## Fuera de alcance (toda la épica)

Firma digital con validez legal; certificado analítico / materias aprobadas (siguen con la constancia actual); regularidad por mínimo de materias por año; pérdida de regularidad por inactividad; pago de un arancel por el certificado; envío por mail; asesoramiento legal.

## Decisiones de Gabriel (31-oct-2026)

Cierran las preguntas 1 a 4 de la lista de abajo. Las fases ya las aplican; donde hay una consecuencia que Gabriel no dijo explícitamente, se marca "a confirmar".

- **D1. Definición de regular (pregunta 1).** Se adopta la propuesta: carrera = inscripción `ENROLLED` + al menos una cursada vigente no libre por inasistencia (una materia libre no quita la regularidad si hay otra vigente no libre); curso = inscripción activa (`ENROLLED`/`IN_PROGRESS`/`REGULAR`), curso no terminado y asistencia no libre. Ajustable después. La regla vive en un solo especialista (`RegularityEvaluator`, [[Fase 23.1 - Regla de regularidad]]) para poder endurecerla sin tocar emisión ni pantallas. Mínimo de materias acreditadas por año: diferido.
- **D2. Vigencia (pregunta 2).** 30 días por defecto, configurable por el Director entre 1 y 180. El valor se fija al emitir: cambiar la configuración no altera los certificados ya emitidos.
- **D3. Emisión (pregunta 3). Gabriel eligió "siempre autoservicio".** *Interpretación a confirmar con Gabriel:*
  1. El alumno SIEMPRE puede pedir el certificado desde su panel y descargarlo cuando esté emitido.
  2. Si el sistema puede verificar solo (facturación `FULL` y sin deuda vencida), el certificado se emite al instante (`issue_channel = STUDENT_PORTAL`).
  3. Si NO puede (facturación `OFF` o `MIRROR`, o `FULL` con deuda vencida), el pedido queda registrado como `PENDING_STAFF` y entra en la bandeja de staff (R9). Staff puede: (a) confirmar "al día" con evidencia/texto, solo en `OFF`/`MIRROR` (con `FULL` y deuda no hay confirmación posible); (b) tramitar la excepción por organismo ([[Fase 23.3 - Excepción por reclamo ante organismo]]) con autorización del Director; o (c) rechazar con motivo. Recién al emitirse, el alumno lo descarga.
  4. Esto concilia "autoservicio" con la regla de que, con facturación apagada, quien emite tilda que el alumno está al día.
  5. Consecuencia a confirmar: `BLOCKED_DEBT` deja de ser un estado terminal del pedido; pasa a `PENDING_STAFF` con motivo `STUDENT_HAS_DEBT`.
- **D4. "Al día" con facturación prendida (pregunta 4).** = **sin deuda vencida** (`hasOverdueDebt`, el criterio de mora ya existente), no "sin ninguna deuda" (`hasDebt`). La exigencia de matrícula (`EnrollmentFeeRequirementService`) no se discutió explícitamente: se mantiene como en la recomendación original (a confirmar).

## Preguntas para Gabriel

Las 1 a 4 están resueltas por D1 a D4 (se conserva el texto original para el historial). Las 5 a 14 siguen abiertas.

### Resueltas (31-oct)

1. **[RESUELTA, D1] Definición de regular (carrera y curso).** *Qué es:* hoy el sistema solo sabe "tiene una cursada activa". Propongo: carrera = inscripción `ENROLLED` + al menos una cursada vigente no libre por inasistencia; curso = inscripción activa + curso no terminado + no libre. *Por qué importa:* es el texto que firma el instituto; un criterio flojo certifica como regular a alguien que perdió la cursada. *Qué cambia:* (a) mi propuesta (calculable ya); (b) variante estricta: ninguna materia libre; (c) sumar mínimo de materias acreditadas por año (patrón de algunos ISFD) → requiere desarrollo y datos nuevos que hoy no existen. *Recomendación:* (a), con (c) diferido. Responder también: ¿una materia libre en una carrera con otras materias vigentes deja al alumno regular?
2. **[RESUELTA, D2] Vigencia en días.** *Qué es:* cuánto vale el documento desde que se emite. *Importa:* es lo que impide emitir otro hasta que venza (regla g) y lo que un tercero ve al verificar. *Opciones:* 30 / 60 / 90 días, o hasta fin del cuatrimestre/ciclo. *Recomendación:* default 30, configurable por el Director entre 1 y 180 (fijado al emitir; cambiar la configuración no altera los emitidos). Mi 30 es una propuesta mía, no hay norma citada.
3. **[RESUELTA, D3; interpretación a confirmar] Quién emite y si el alumno se autoservicia.** *Qué es:* hoy el alumno se la baja solo. *Opciones:* (a) solo staff; (b) autoservicio en `FULL` si es regular y sin deuda (sale al instante), y pedido que completa staff en `OFF`/`MIRROR` (porque falta la confirmación manual); (c) autoservicio siempre con aprobación de staff. *Recomendación:* (b). `PRECEPTOR` no emite (solo `ADMINISTRATIVO` y `DIRECTOR`, igual que la Épica 21).
4. **[RESUELTA, D4] Criterio de "al día" con billing prendido.** *Qué es:* `hasOverdueDebt` (solo cuotas vencidas; lo que usa la constancia actual) vs `hasDebt` (cualquier cuota impaga, D-038, lo que usa el egreso), y si se mantiene la exigencia de matrícula (`EnrollmentFeeRequirementService`). *Importa:* con `hasDebt` una cuota que vence mañana bloquea el certificado. *Recomendación:* `hasOverdueDebt` + matrícula al día (conserva el comportamiento vigente).
### Pendientes

5. **[ABIERTA] Regla de excepción por organismo.** *Qué es:* si hay deuda pero el alumno reclamó ante defensa del consumidor, ministerio, etc., la institución igual entrega. *Opciones:* (a) pedido de excepción que **aprueba el Director** (no puede aprobar el propio), de un solo uso y con vencimiento de 7 días, con motivo, tipo de organismo y número de expediente obligatorios; (b) que el Director emita directamente con motivo (más rápido, menos control); (c) reutilizar `AuthorizationRequest` de billing (descartado: se apaga con billing). *Recomendación:* (a). *Aclaración:* no pude confirmar norma argentina concluyente sobre retener certificados por deuda en institutos (ver la investigación): conviene validarlo con un abogado antes de fijar la política y el texto del motivo.
6. **`MIRROR`.** *Qué es:* billing "espejo" (datos importados de otro sistema). Mientras no esté definida la importación (19C-5, bloqueada), ¿se trata como `OFF` (confirmación manual)? *Recomendación:* sí, y pasa a verificación automática cuando exista el estado espejo.
7. **Contenido del documento.** *Qué es:* texto, firma, sello y logo. *Propuesta:* "Se certifica que {alumno}, {tipo y nro de documento}, es alumno/a regular de {carrera|curso} de {institución} al {fecha de emisión}. Válido hasta {vencimiento}. Se extiende a pedido del interesado.", un firmante (opcional dos), logo, sello opcional, código y QR. *Importa:* es el documento que el alumno presenta afuera. *Pregunta:* ¿el texto que mostré, firmante(s) y leyenda al pie? *Recomendación:* reutilizar el editor de plantillas de la Épica 21 (tipo nuevo) y arrancar con una plantilla integrada.
8. **Numeración / registro.** *Opciones:* (a) solo el código de verificación; (b) número correlativo `NNNNNNN/AAAA` como el egreso (compartido o aparte). *Recomendación:* (b) con numeración propia de este tipo, para un registro ordenable por la administración.
9. **Evidencia del "al día" manual (billing apagado).** *Qué es:* un campo donde quien emite deja cómo lo verificó (p. ej. "recibo 1234 en el sistema contable"). *Importa:* es la única prueba si hay una disputa. *Opciones:* ninguna (solo casilla + usuario + fecha); texto opcional; texto obligatorio. *Recomendación:* texto **obligatorio** de 10 a 500 caracteres.
10. **Descarga de un certificado vencido.** *Opciones:* (a) el alumno lo ve en su historial pero no lo descarga; (b) puede descargarlo siempre (el PDF trae su fecha de vencimiento). *Recomendación:* (a), para no circular documentos vencidos.
11. **Revocar.** ¿El Director puede revocar un certificado vigente (p. ej. emitido por error o el alumno se dio de baja)? *Recomendación:* sí, con motivo; la verificación pública lo muestra como revocado.
12. **Vencimiento y nuevo pedido anticipado.** Hoy bloquea emitir otro hasta el vencimiento (regla g). ¿Y si cambió algo (nuevo error de datos)? *Recomendación:* corregir = revocar + emitir; no hay "emisión anticipada" por otra vía.
13. **Aviso al alumno.** Solo campana (como Épica 21) o también mail (requiere categoría `ACADEMIC` de notificación). *Recomendación:* solo campana. Además, aviso al Director cuando hay una excepción pendiente (campana).
14. **Orden respecto de la Épica 21.** Si esta épica sale antes que el motor de egreso, 23.2 incluye un PDF mínimo con código y QR y la 21 lo reutiliza o lo migra. *Recomendación:* implementar primero 21.1 y 21.2 (≈170k) o aceptar +30k de retrabajo.
