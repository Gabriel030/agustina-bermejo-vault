---
proyecto: agustina-bermejo-app
tipo: spec
epica: E19
fecha: 2026-11-28
estado: propuesta para aprobación de Gabriel; sin código
---

# Épica 19 — Brecha y rebanadas (28-nov)

Investigación de solo lectura sobre `origin/develop` (c4bf330eb). Fuentes: [[Épica 19 - Venta multi-instituto]], la spec de implementación `19 Multi-instituto y consola` (5-nov), [[Spec funcional - Proceso de corte de facturación]], [[Spec técnica - Proceso de corte de facturación]], [[Decisiones del apagado de billing (31-oct)]] y el código. La sub-épica E19-A (cohortes sin facturación, Issue #1606) está cerrada y no se reabre acá.

## 1. Estado real

El Tablero dice 7/11 (el catálogo del tablero cuenta 6 al baseline y 7 con la semilla). **Contra el código son 9 de 11 paquetes hechos**, porque E19-04, E19-05 y E19-06 ya están. Por peso (E19-10 pesa ~350k de ~900k) el avance real ronda el **65 %**. Propongo subir `done_at_seed` de E19 a 9 en `.github/epic-board.json` (no lo toco).

| Paquete | Qué pide | Estado | Evidencia |
|---|---|---|---|
| E19-01 | `GET /platform/features`, auditoría, 409 con quién y cuándo | HECHO | #567, #644 |
| E19-02 | Medios de pago por instituto | HECHO | #674 |
| E19-03 | Notificaciones de facturación por familia | HECHO | #687 |
| E19-04 | Catálogo público sin precios con billing apagado | HECHO | #1209 (`41a2282a4`) |
| E19-05 | Cohortes al lado académico | HECHO | #1606 S1 `ea3b00afa` (#1642), S2 #1660; el Issue #1606 se titula "E19-05 y E19-06" y está CLOSED |
| E19-06 | Enrollment funciona con billing OFF | HECHO | #1639, #1659, #1732 (S5, regla ArchUnit enrollment→billing). Queda un residuo: 15 archivos de `enrollment` todavía importan `billing` (`api/ProgramAdmissionInvoicePort`, listeners de pago de admisión, `ProgramEnrollmentService`, etc.); es la cola del puerto, no un bloqueo para vender |
| E19-07 | Front `useMyModules` y menús ocultos | HECHO | #590 |
| E19-08 | Consola "Plataforma · Módulos" y auditoría | HECHO | #629, #638 |
| E19-09 | Sección del director "Medios de pago y avisos" | HECHO | #690 |
| E19-10 | Corte de facturación | **FALTA** | sin `billing_cutover` ni `BillingCutover*` en el código. `BillingModeStateMachine`: `OFF→FULL` sigue en `Requirement.NONE`, o sea que hoy se puede encender facturación desde OFF sin fecha ni verificación (hallazgo ya anotado en la spec funcional) |
| E19-11 | Operación por instituto | **PARCIAL** | hay `backend/Dockerfile`, `frontend/Dockerfile`, `docker-compose.prod.yml`, `docker-compose.qa.yml`, Caddy y runbook `docs/deploy/README.md` (#873), backups con restore probado en `deploy/backup/`, GlitchTip y monitoreo en `deploy/`. Falta el reporte de versión (`/actuator/info` está expuesto en `application.properties:200` pero sin `build-info` ni git) y el script de provisión por instituto |
| Importación externa / espejo (19C-5) | — | BLOQUEADO (formato del proveedor sin definir) | decisión 3-nov: se retoma al reabrir facturación |

Nota: la Épica 6 figura ✅ y la spec de E19-11 decía "no existe ningún Dockerfile". Eso ya no es cierto: la discrepancia se resolvió con #873.

## 2. Decisiones ya tomadas que NO se vuelven a discutir

Del 3-nov: `OFF→FULL` también exige corte; fecha de corte día 1 de mes, no retroactiva, ejecución inmediata del cambio con fecha futura (máximo 2 meses); saldo de apertura 0; matrícula del ciclo en curso de alumnos migrados se da por cubierta (excepción a D-010/D-166); la deuda de un FULL anterior sigue exigible sin mora por el período apagado; `FULL→MIRROR` permitido como freno de emergencia con vista previa; volver a FULL exige corte nuevo; preflight bloquea lo crítico y advierte el resto; **el corte necesita segundo aprobador** (sin definir quién). Solo `PLATFORM_ADMIN` activa módulos (31-oct).

## 3. Rebanadas propuestas

Tamaños y criterio de revisión como en la nota de la E12. Todo E19-10 toca plata (revisión Opus de negocio). La migración usa el próximo número libre con `scripts/next-migration.sh` (develop llega a V512; el "V181" de la spec vieja ya no vale).

### E19-S1 — Modelo del corte y máquina de estados (A, M, migración, plata)

Tabla `billing_cutover` (según el esqueleto de la spec: fecha, versión base, motivo, idempotency key, fingerprint, preflight, advertencias reconocidas, ejecutor, aprobador, referencia a `feature_change_log`; check de día 1), `Requirement.CUTOVER` para `OFF→FULL` y `MIRROR→FULL` en `BillingModeStateMachine`, y los errores `CUTOVER_*` en el catálogo. Sin endpoint todavía.
- Dado modo OFF, cuando alguien hace `PUT /platform/features/BILLING` a FULL, entonces 409 `INVALID_BILLING_MODE_TRANSITION` (corte requerido).
- Dada una fecha de corte que no es día 1, cuando se intenta insertar, entonces la base la rechaza por el check.
- Dada la misma `Idempotency-Key` con otro fingerprint, entonces `IDEMPOTENCY_KEY_REUSED`.

### E19-S2 — Preflight de encendido (A, L, plata)

`GET /platform/features/BILLING/cutover/preflight?cutoverDate=`: checklist con BLOCKER y WARNING (`CUTOVER_DATE_VALID`, `NO_RUN_IN_PROGRESS`, `YEAR_TERMS_CONFIGURED`, `PRICES_CONFIGURED`, `PAYMENT_PLAN_AVAILABLE`, `LATE_PAYMENT_CONFIGURED`, `ISSUANCE_MODE_CONFIGURED`, `PAYMENT_METHOD_ENABLED`, `FISCAL_DATA_PRESENT` solo con `FISCAL_INVOICING`, `ENROLLMENTS_WITHOUT_PLAN`, `BILLING_NOTIFICATIONS_WILL_START`), simulación del primer mes con `MonthlyInvoiceSimulator` y token HMAC como el de apagar. Puertos en `shared` para no romper módulos.
- Dado un `YEAR_TERMS` faltante en una carrera con inscriptos, cuando se consulta, entonces `passed=false` con `YEAR_TERMS_CONFIGURED=FAIL`.
- Dado todo configurado, entonces `passed=true` y devuelve cantidad de facturas y monto total del primer mes.
- Dada una corrida en progreso, entonces `NO_RUN_IN_PROGRESS=FAIL` y bloquea.

### E19-S3 — Segundo aprobador (A, M, permisos, plata)

Flujo solicitar → aprobar del corte, siguiendo el patrón de `AuthorizationRequest` de billing. Solo el aprobador distinto del solicitante da el OK. Depende de la pregunta 1.
- Dado un corte solicitado por el administrador de plataforma, cuando él mismo intenta aprobar, entonces 403.
- Dada una solicitud aprobada por la persona definida, cuando se ejecuta, entonces queda `approved_by_id` en `billing_cutover`.
- Dada una solicitud sin aprobar, cuando se intenta ejecutar, entonces 409.

### E19-S4 — Ejecución del corte (A, L, plata)

`POST /platform/features/BILLING/cutover` con `Idempotency-Key` e `If-Match`: en una sola transacción revalida el preflight, guarda el corte, abre `EnrollmentPaymentStanding` `UP_TO_DATE` con motivo `CUTOVER` para las inscripciones activas con plan, cambia el modo a FULL y audita. Un `BillingActivationGuard` en planificadores impide emitir, recargar, avisar o suspender períodos anteriores a la fecha de corte; la excepción de matrícula previa para migrados.
- Dado un espejo de un mes con 20 altas, cuando se ejecuta el corte para el mes siguiente, entonces la primera corrida emite solo ese mes, no existe ninguna factura anterior y la noche del 15 no genera recargos.
- Dado un corte ejecutado, cuando se reintenta con la misma clave, entonces devuelve el mismo resultado sin duplicar; con otra clave, 409 `CUTOVER_ALREADY_EXECUTED`.
- Dados dos operadores a la vez, entonces uno gana y el otro recibe 409 `STALE_FEATURE_VERSION` con quién y cuándo.
- Dada una falla a mitad, entonces no queda nada escrito y el modo sigue igual.

### E19-S5 — Escenarios temporales y concurrencia del corte (A, M, plata)

Pruebas de integración con paso del tiempo (exigencia del motor, Fase 18.12): corte en mes 1, corrida mensual, recargo y suspensión desde la fecha de corte; corte con alumnos migrados de segundo año; `FULL→MIRROR→FULL` exige corte nuevo; invariantes del `BillingInvariantChecker`; doble clic concurrente.
- Dado un alumno migrado con la matrícula del ciclo en curso cubierta, cuando corre el motor tres meses, entonces cuotas y matrícula se facturan solo desde los ciclos siguientes y el invariante de cuenta corriente cuadra.
- Dado un corte seguido de freno de emergencia y vuelta, entonces la vuelta a FULL sin corte nuevo da 409 y con corte nuevo no reabre el período apagado.

### E19-S6 — Freno de emergencia y deuda de un FULL anterior (A, S, plata)

`FULL→MIRROR` con vista previa y motivo (ya existe la vista previa de apagado): agrega registro del momento y la regla de que la deuda abierta sigue exigible, sin mora por el período apagado, al volver.
- Dada deuda abierta antes del freno, cuando se vuelve a FULL con corte nuevo, entonces sigue exigible y el recargo cuenta desde la fecha del corte nuevo.
- Dado `FULL→MIRROR` sin motivo, entonces 400.

### E19-S7 — Asistente de corte en la consola (B, M)

Extiende "Plataforma · Módulos": al elegir FULL desde OFF o MIRROR se abre un asistente de tres pasos (verificación previa con enlaces a lo que falta, fecha y motivo, confirmación Hoy / Nuevo / Diferencia con la simulación y las advertencias a reconocer), y la solicitud de aprobación. Mockup sumado al existente, `ux-advisor`.
- Dado un BLOCKER en el preflight, entonces el paso uno impide avanzar y enlaza a la pantalla que lo arregla.
- Dadas advertencias, cuando no reconoce todas, entonces el botón de confirmar queda deshabilitado.
- Dado un 409 de versión, entonces muestra "<nombre> cambió Facturación el <fecha hora>. Recargá".

### E19-S8 — Informe de cohorte previo al corte (A, M)

Lo que Gabriel dejó diferido el 3-nov: antes de prender, saber cuántos alumnos están cursando por carrera, año y cuatrimestre, con su plan y su estado de pago declarado. Se suma al preflight como INFO. La importación asistida del estado de pago previo queda como paquete aparte (bloqueado por el formato del sistema anterior).
- Dada una carrera con 40 inscriptos activos y 5 sin plan, entonces el informe muestra 40 y avisa `ENROLLMENTS_WITHOUT_PLAN=5`.
- Dado un instituto sin inscripciones, entonces el informe sale vacío sin error.

### E19-S9 — Versión que corre cada instituto (A, S)

`build-info` del plugin de Maven (o `BUILD_VERSION` por variable) y `management.info` para que `GET /actuator/info` muestre versión y commit; acceso limitado a la red interna o a `PLATFORM_ADMIN` (ya hay `ActuatorSecurityConfig` con usuario de actuator). Habilita el rollout escalonado.
- Dado el backend levantado, cuando se consulta `/actuator/info` con las credenciales de actuator, entonces devuelve versión y commit.
- Dado un pedido anónimo, entonces 401.

### E19-S10 — Aprovisionar un instituto nuevo (A, M)

`deploy/provision-institute.sh` y un compose por instancia parametrizado por `.env` (slug, base propia, dominio, secretos): espera `GET /actuator/health`, crea el primer director por `POST /platform/provisioning/first-director` con `Idempotency-Key` fija por slug, y deja billing en OFF. Sobre lo existente en `docker-compose.prod.yml` y `docs/deploy/README.md`; el runbook se actualiza en el mismo PR.
- Dado un `.env` nuevo, cuando se corre el script dos veces, entonces la segunda es idempotente y no duplica al director.
- Dado un instituto recién provisionado, entonces `GET /me/modules` muestra billing apagado.
- Dado `/actuator/health` caído, entonces el script falla con mensaje claro y no crea nada.

**Total: 10 rebanadas, 1 con mockup (S7). Dependencias:** S1 → (S2 ∥ S3) → S4 → (S5 ∥ S6) → S7; S8 sobre S2; S9 y S10 independientes (se pueden hacer ya, no tocan plata). Si billing sigue fuera del MVP, solo S9 y S10 son para esta etapa.

## 4. Preguntas para Gabriel

1. **¿Quién es el segundo aprobador del corte?** Recomiendo el Director del instituto (flujo solicitar → aprobar; aprueba pero no activa nada, así no choca con "solo `PLATFORM_ADMIN` activa módulos"). El freno de emergencia `FULL→MIRROR` no lleva segundo aprobador, para poder frenar rápido.
2. **¿Cuándo se reabre el frente de facturación?** El corte está diferido desde el 3-nov ("lo prioritario es la gestión educativa"). Recomiendo hacer ahora solo S9 y S10 (operación por instituto) y dejar S1 a S8 hasta que haya un instituto con fecha de encendido.
3. **¿Dónde se hospeda cada instituto?** (Q-H). Recomiendo compose por instituto en un VPS propio, que es lo que ya cubre `docs/deploy/README.md`, con `/actuator/info` solo desde red interna.
4. **Configuración mínima obligatoria del preflight** (pregunta 7 del 3-nov, nunca respondida). Recomiendo la lista de la sección S2 tal cual: año lectivo, precios, plan de pago, mora, modo de emisión y medio de cobro; fiscal solo si el módulo fiscal está activo.
