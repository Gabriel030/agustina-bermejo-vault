---
proyecto: agustina-bermejo-app
tipo: spec funcional
fecha: 2026-11-03
estado: BORRADOR, esperando respuestas de Gabriel (sección 6); sin código
---

# Spec funcional — Proceso de corte de facturación (preflight + corte)

Épica: [[Épica 19 - Venta multi-instituto]]. Spec técnica: [[Spec técnica - Proceso de corte de facturación]]. Antecedentes: [[Decisiones del apagado de billing (31-oct)]], [[Auditoría del apagado de billing y plan de la consola (31-oct)]], [[Fase 19C-3 - Modo de facturación]], [[Fase 19C-5 - Espejo, importación y paso a completo]], [[Registro de decisiones de facturación]].

## 1. Problema (verificado en `origin/develop`)

- `BillingModeStateMachine` (`platform/domain/BillingModeStateMachine.java`) define: `OFF→MIRROR` y `OFF→FULL` sin requisito; `MIRROR→OFF` sin requisito; `MIRROR→FULL` exige `cutoverCompleted`; `FULL→MIRROR` y `FULL→OFF` exigen `preflightPassed`.
- `PlatformFeatureController.changeFeature` siempre manda `BillingModeChangeClearance.NONE`; `PlatformFeatureChanger.clearanceOf` solo puede subir `preflightPassed` con un token HMAC de la vista previa (PR #461). Nadie sube `cutoverCompleted`, así que `MIRROR→FULL` da siempre 409 (`InvalidBillingModeTransitionException.cutoverRequired`, código `INVALID_BILLING_MODE_TRANSITION`).
- Hallazgo: **`OFF→FULL` no pide nada**. Hoy se podría encender facturación desde OFF sin fecha ni verificación. Contradice D-479 ("volver a FULL exige corte") y la decisión del 31-oct ("se factura hacia adelante desde la fecha de activación").
- Hallazgo: el preflight de **apagar** (FULL→MIRROR/OFF) ya está resuelto por la vista previa + token (impacto de `BillingShutdownImpactCounter`). Lo que falta es el preflight de **encender** y el corte.
- Hallazgo: `platform_feature` tiene una fila por `code` (`PlatformFeature.@Id code`). Como hay infraestructura separada por instituto (memoria "Venta por instituto"), "el instituto" = el despliegue. No hay alcance por instituto dentro de la base.

## 2. Definiciones verificables

**Fecha de corte (`cutoverDate`)**: primer día del primer período mensual que el sistema puede facturar (siempre día 1 de un mes). Nada con período anterior se emite, recarga, avisa ni suspende. Por defecto, el mes siguiente a la ejecución.

**Preflight pasado**: una lista de chequeos objetivos, cada uno `OK`, `FAIL` o `WARN`, con severidad `BLOCKER` o `WARNING`. Está "pasado" cuando no hay ningún `BLOCKER` en `FAIL`. Las advertencias no bloquean pero se muestran y el operador las reconoce (checkbox) antes de confirmar. Se evalúa dos veces: al consultarlo (pantalla) y de nuevo, dentro de la transacción, al ejecutar el corte.

**Corte completado**: la transacción única que, en este orden, (1) revalida el preflight; (2) guarda la fecha de corte; (3) abre el estado de cobranza de las inscripciones activas con plan; (4) pasa el modo a `FULL`; (5) registra el cambio en la auditoría. Si falla cualquier paso no queda nada a medias. Mientras no se complete, el modo sigue en `MIRROR`/`OFF`.

### Checklist del preflight de encendido (a `FULL`)

| Código | Qué verifica | Severidad propuesta |
|---|---|---|
| `MODE_ALLOWS_CUTOVER` | modo actual `MIRROR` u `OFF` | BLOCKER |
| `CUTOVER_DATE_VALID` | día 1, no anterior al mes en curso, a lo sumo 2 meses adelante | BLOCKER |
| `NO_RUN_IN_PROGRESS` | `runsInProgress = 0` (mismo conteo de `BillingShutdownImpactCounter`) | BLOCKER |
| `YEAR_TERMS_CONFIGURED` | cada carrera con inscripciones activas tiene configuración `YEAR_TERMS` efectiva a la fecha de corte (sin `BillingConfigurationAlert` abierta) | BLOCKER |
| `PRICES_CONFIGURED` | precio vigente de cuota y de matrícula por carrera/curso con inscripciones activas | BLOCKER |
| `PAYMENT_PLAN_AVAILABLE` | al menos una opción de plan de pago activa | BLOCKER |
| `LATE_PAYMENT_CONFIGURED` | configuración de mora efectiva (D-288, D-061) | BLOCKER |
| `ISSUANCE_MODE_CONFIGURED` | modo de emisión explícito REVIEW/DIRECT (D-052) | BLOCKER |
| `PAYMENT_METHOD_ENABLED` | al menos un medio de cobro habilitado con sus datos (transferencia con datos bancarios; efectivo) | BLOCKER |
| `FISCAL_DATA_PRESENT` | solo si `FISCAL_INVOICING` está activo (D-104) | BLOCKER si aplica |
| `NO_ORPHAN_BILLING_DATA` | sin facturas abiertas, pagos sin conciliar ni reembolsos pendientes de un período previo no resuelto | según Q5 |
| `EXTERNAL_IMPORT_CLEAN` | solo si `EXTERNAL_BILLING` activo: sin alumnos sin vincular | BLOCKER |
| `FIRST_RUN_SIMULATION` | simulación del primer mes (dry-run de `MonthlyInvoiceSimulator`): cuántas facturas y qué monto total | INFO / WARN si 0 |
| `ENROLLMENTS_WITHOUT_PLAN` | inscripciones activas sin plan elegido (no se les facturará) | WARN |
| `STANDINGS_TO_OPEN` | cuántas inscripciones recibirán estado de cobranza inicial | INFO |
| `BILLING_NOTIFICATIONS_WILL_START` | recordatorio de que desde el corte salen avisos | WARN |

Los chequeos marcados "verificar" en la spec técnica (datos bancarios, datos fiscales, opciones de plan) dependen de entidades que no leí a fondo: ver §3 técnica.

## 3. Qué pasa con los datos ("solo hacia adelante")

| Dato | Efecto del corte |
|---|---|
| Inscripciones/bajas ocurridas en OFF/MIRROR | Se conservan tal cual. Quedan **sin deuda**: no se les genera factura de admisión, matrícula ni cuotas con período anterior al corte (Q2) |
| Alumnos con plan elegido y activos | Entran al primer mes facturable; su estado de cobranza se abre `UP_TO_DATE` con motivo `CUTOVER` |
| Facturas/pagos/NC existentes de un FULL anterior | No se tocan. Siguen como estaban congeladas (D-488). Ver Q5 |
| Recargos y suspensiones | Nada anterior al corte genera recargo ni suspensión (D-479, D-288) |
| Saldo de apertura | **Cero** salvo que exista importación externa (Q3: choque D-479 vs 31-oct) |
| Notificaciones de facturación | Empiezan a salir desde el corte, no antes |

Qué NO se toca: facturas existentes, pagos, notas de crédito/débito, cuentas corrientes existentes, versiones de configuración y precios, datos académicos. No existe condonación (D-165): por eso el corte nunca "perdona" nada; simplemente no emite lo anterior.

## 4. Flujo funcional (pantalla Plataforma · Módulos)

Mockup pendiente de aprobación: https://claude.ai/artifact/34pPYuHM8Ysg1iemq4rbiM (según regla, no se codifica sin aprobar; la parte de corte hay que sumarla al mockup y pasarla por `ux-advisor`).

1. La tarjeta Facturación muestra modo actual (segmentado OFF/MIRROR/FULL), versión, "último cambio: <quién>, <cuándo>, <motivo>".
2. Elegir `FULL` desde `MIRROR`/`OFF` abre un asistente de 3 pasos: (a) **Verificación previa**: checklist con estado y detalle; los BLOCKER impiden avanzar y enlazan a la pantalla que lo arregla; (b) **Fecha de corte y motivo**: selector de mes (por defecto el siguiente), motivo obligatorio; (c) **Confirmación** en cuadro Hoy / Nuevo / Diferencia (regla "pantallas de cambio") con la simulación del primer mes y las advertencias a reconocer.
3. Al confirmar: éxito con resumen (modo nuevo, fecha de corte, inscripciones abiertas) o error con el motivo exacto.
4. Si otro operador cambió el módulo mientras tanto: diálogo "<nombre> cambió Facturación el <fecha hora>. Recargá para ver el estado actual" (409 de versión con quién y cuándo).
5. Pantalla **Auditoría**: lista de cambios de módulos (fecha, módulo, de→a, actor, motivo, enlace al corte), filtros por módulo y fecha.
6. Apagar (FULL→MIRROR/OFF) sigue el flujo ya construido de vista previa con token (#461).

Solo `PLATFORM_ADMIN` ve y usa todo esto; el director no (decisión 31-oct, Q5).

## 5. Criterios de aceptación (Dado/Cuando/Entonces)

- Dado modo `MIRROR` y todo configurado, cuando se consulta el preflight para el 1 del mes siguiente, entonces `passed = true` y devuelve la simulación del primer mes.
- Dado un `YEAR_TERMS` faltante en una carrera con inscriptos, entonces `passed = false` con `YEAR_TERMS_CONFIGURED = FAIL` y el corte responde 409 `CUTOVER_PREFLIGHT_FAILED` sin cambiar nada.
- Dado un espejo de un mes con 20 altas, cuando se ejecuta el corte para el mes siguiente, entonces la primera corrida emite solo ese mes, ninguna factura anterior existe y la noche del 15 no genera recargos.
- Dado un corte ejecutado, cuando se reintenta con la misma `Idempotency-Key`, entonces devuelve el mismo resultado sin duplicar; con otra clave, 409 `CUTOVER_ALREADY_EXECUTED`.
- Dados dos operadores ejecutando a la vez, entonces uno gana y el otro recibe 409 `STALE_FEATURE_VERSION` con quién y cuándo.
- Dado `OFF` y se intenta `PUT mode=FULL` directo, entonces 409 `INVALID_BILLING_MODE_TRANSITION` (cutover requerido) si se aprueba Q1.

## 6. Preguntas abiertas para Gabriel (con recomendación)

1. **¿`OFF→FULL` también exige corte y preflight?** Hoy no exige nada. *Recomiendo sí*: es el caso más común de instituto nuevo; sin fecha de corte la regla "solo hacia adelante" no se puede verificar. Costo: un cambio de una línea en la máquina de estados y su test.
2. **¿Qué pasa con inscripciones y bajas ocurridas en espejo/OFF?** *Recomiendo*: las inscripciones activas con plan elegido pasan a facturarse desde la fecha de corte sin deuda previa; las bajas ocurridas antes del corte no generan nada (ni NC ni deuda); la matrícula del ciclo en curso se considera "cubierta por el corte" (no se exige ni se emite) para no bloquear inscripciones a materias. Riesgo: el requisito de matrícula (D-010/D-166) necesita una excepción explícita del ciclo en curso; sin ella se bloquea a todos.
3. **¿Hay saldo de apertura?** D-479 dice "solo con fecha de corte y saldo de apertura", la decisión del 31-oct dice "sin backfill, sin asistente 19C-5c". *Recomiendo*: saldo de apertura = 0 en esta entrega (corte simple) y que D-479 quede `parcial`; el saldo de apertura por alumno vuelve con la importación externa (19C-5c). Necesito que confirmes que esto reemplaza el texto de D-479.
4. **¿La fecha de corte puede ser retroactiva?** *Recomiendo no*: solo el mes en curso o futuro (hasta 2 meses). Retroactivo reabre recargos y suspensiones (D-165 impide corregirlos). Si es el mes en curso, ¿se emite la cuota del mes en curso en el momento (como D-049) o se espera al día 1 siguiente? *Recomiendo esperar al día 1 siguiente*, salvo pedido explícito.
5. **¿Deuda de un FULL anterior (FULL→OFF→FULL)?** Facturas abiertas congeladas (D-488): al volver, ¿siguen siendo deuda exigible? *Recomiendo* que sigan siendo deuda, que el preflight las muestre como WARN con totales, que la mora no corra por el período apagado (el corte reinicia el reloj de recargo desde la fecha de corte) y que se requiera un corte nuevo (D-479).
6. **¿El preflight bloquea o solo advierte?** *Recomiendo*: bloquea lo que haría emitir mal o cobrar mal (configuración, precios, medio de cobro, corrida en curso, datos fiscales si aplica); solo advierte lo informativo (inscripciones sin plan, simulación en cero, avisos que empiezan). Los WARN se reconocen en un checkbox y quedan en la auditoría.
7. **Configuración mínima obligatoria.** *Recomiendo la lista de §2* (año lectivo, precios, plan de pago, mora, modo de emisión, medio de cobro; fiscal solo con `FISCAL_INVOICING`). ¿Falta o sobra algo (por ejemplo recordatorios de cobranza)?
8. **¿Se puede volver de `FULL` a `MIRROR` después del corte, y con qué efecto?** Hoy la máquina lo permite con la vista previa. *Recomiendo permitirlo* (es el "freno de emergencia" y D-488 ya define el efecto: se congela estado de cobranza, no se emite ni recarga, lectura sí), registrando el momento; y que volver a `FULL` exija un corte nuevo con nueva fecha (D-479), sin retroactivo sobre el período en espejo.
9. **¿Corte programado a futuro o ejecución inmediata?** *Recomiendo ejecución inmediata del cambio de modo con fecha de corte futura* (el modo pasa a FULL ya, pero el motor no factura períodos anteriores a la fecha). Evita un job nuevo que prenda solo; alternativa más compleja: modo cambia solo al llegar la fecha.
10. **¿Quién aprueba?** Solo `PLATFORM_ADMIN` ejecuta. ¿Hace falta un segundo aprobador (cuatro ojos) para el corte, dado que mueve plata? *Recomiendo no* en esta etapa (hay motivo, auditoría y vista previa); revisar cuando haya más de un administrador de plataforma.

## Decisiones de Gabriel (3-nov-2026)
Respondidas en la sesión del 3-nov (respuestas reales):
- **Saldo de apertura / "sin backfill":** el proceso de facturación **empieza hacia adelante en el primer corte**: se prende, por ejemplo, en enero o en julio, y se empieza a contabilizar desde esa fecha. Probablemente se empiece con carreras que arrancan desde cero y sin historial, **pero el corte tiene que soportar arrancar con alumnos que ya están cursando (por ejemplo materias de segundo año), habiendo migrado previamente su información**. Es decir: no hay deuda histórica ni saldo de apertura con deudas pasadas (saldo 0), y D-479 queda parcial, pero el corte NO puede asumir un instituto vacío: debe aceptar inscripciones y datos académicos ya migrados y empezar a facturarlos desde la fecha del corte. Queda por definir con Gabriel (pregunta 2 de la spec) qué pasa con la matrícula del ciclo en curso de esos alumnos migrados (se da por cubierta o se factura desde el corte).
- **OFF → FULL:** también exige corte (sí).
- **Fecha de corte:** no retroactiva; inmediato con fecha futura (sí).
- **Verificación previa:** bloquea lo crítico (configuración, precios, medio de cobro, corrida en curso, fiscal obligatorio) y advierte el resto, con advertencias que hay que reconocer (sí).
- **Pendientes de respuesta:** preguntas 2 (matrícula del ciclo en curso de alumnos migrados), 5 (deuda de un FULL anterior al volver), 7 (configuración mínima exacta), 8 (FULL→MIRROR tras el corte: freno de emergencia, volver exige corte nuevo; recomendación: sí), 10 (segundo aprobador: recomendación no por ahora).

### Respuestas adicionales de Gabriel (3-nov-2026, segunda tanda)
- **Pregunta 2, matrícula del ciclo en curso de alumnos migrados:** SE DA POR CUBIERTA (no se factura). Requiere excepción explícita al requisito D-010/D-166 (matrícula pagada para inscribirse); desde el corte se facturan cuotas y matrícula de los ciclos siguientes.
- **Pregunta 5, volver a completo tras un espejo:** la deuda del completo anterior SIGUE EXIGIBLE, sin mora por el período apagado; volver a completo exige un corte nuevo.
- **Pregunta 8, completo → espejo después del corte:** SÍ, como freno de emergencia, con vista previa y motivo; volver exige corte nuevo.
- **Pregunta 10, segundo aprobador:** **SÍ, el corte necesita un segundo aprobador** (NO se tomó la recomendación de "no por ahora"). Falta definir con Gabriel: quién es el segundo aprobador (¿el Director del instituto? ¿otra cuenta de plataforma?), si aprueba antes de ejecutar el corte (flujo solicitar→aprobar) y si el segundo aprobador también debe aprobar el freno de emergencia (completo→espejo). Esto agrega un flujo de aprobación que hoy no existe: contempla la bandeja de autorizaciones existente de billing (AuthorizationRequest) como patrón.
- **Pendiente:** pregunta 7 (configuración mínima exacta obligatoria) y los puntos nuevos del segundo aprobador.

## Preguntas de Gabriel para más adelante (3-nov-2026) — DIFERIDAS
Gabriel pidió dejarlas anotadas: **no se sale con facturación por ahora; lo prioritario es la gestión educativa**. Se retoman cuando se reabra el frente de facturación.
1. Al prender el módulo de facturación, ¿cómo sé si **ya tenemos una cohorte armada**? (cuántos alumnos, en qué carrera/año/cuatrimestre, con qué plan de pago).
2. Al prender, hay que **reconocer si cada persona viene pagando o no** (estado de pago previo al corte): ¿cómo se carga y quién lo confirma?
3. Caso concreto: un alumno de **segundo año que arranca en el segundo cuatrimestre**: ¿en qué momento se le prende la facturación y **qué mira el sistema para decidir qué cuota crearle** (año/cuatrimestre del plan, plan de pago elegido, fecha de ingreso)?
4. Visto de otra forma: si hay que **migrar información del sistema anterior**, ¿en qué formato y por qué camino se trae (importación masiva de alumnos, inscripciones, pagos previos) y cómo se valida antes del corte?
Relación con las decisiones ya tomadas: saldo 0 sin deuda histórica; matrícula del ciclo en curso de alumnos migrados se da por cubierta; corte inmediato con fecha futura; segundo aprobador (a definir). Sugerencia de diseño para cuando se retome: el preflight del corte debería incluir un **informe de cohorte** (alumnos activos por carrera/año/cuatrimestre con su plan y su estado de pago declarado) y una **importación asistida** (plantilla CSV + validación + vista previa) como paquete propio.
