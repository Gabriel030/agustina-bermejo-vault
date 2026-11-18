---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.10 — Emisión mensual de cuotas

Parte de [[Plan de implementación - Base compartida]]. Pedido de Gabriel del 3 de octubre de
2026, que llegó a través de la sesión Roadmap. No es un refactor: es un **bug de producción**.
Va en la Épica 18 porque toca billing y tiene que ir después de [[Fase 18.4 - Billing con Money]].

## Depende de

- [[Fase 18.4 - Billing con Money]] mergeada, porque esta fase escribe sobre el billing ya
  migrado a `Money`.
- [[Fase 18.8 - Operación de jobs, logs e índices]] (ya mergeada, #136): ShedLock y el
  patrón de logs de jobs.
- Las decisiones abiertas de abajo.

## Problema verificado (develop `e1587ec`)

| Método | Dónde | Llamadores en producción |
|---|---|---|
| `InvoiceGenerationService.generateNextInstallmentForProgram` | `InvoiceGenerationService.java:49` | **Ninguno.** Solo lo llaman los tests (`MultiYearProgramBillingTest`, `ProgramCohortBillingTest` y otros) |
| `InvoiceGenerationService.generateNextInstallmentForCourse` | `InvoiceGenerationService.java:39` | **Ninguno.** Solo lo llaman los tests (`PaymentPlanSelectionServiceTest`, `PromotionServiceTest` y otros) |

En producción, un alumno con pago mensual **nunca recibe cuotas**, ni de carrera ni de
curso. Las cuotas de la demo las carga el seed. El pago `UPFRONT` sí funciona, porque lo
emite todo junto `generateByFrequency` al inscribirse.

## Flujo funcional

- El día 1 de cada mes, de madrugada, el sistema emite la cuota del mes a cada matrícula
  activa con pago mensual.
- **Emisión mes a mes, nunca el año por adelantado.** Es una decisión de Gabriel, por este
  motivo: cualquier factura impaga, aunque no esté vencida, bloquea el egreso. Si se
  emitiera todo el año, quien termina en julio quedaría con agosto a diciembre pendientes.
- El cohorte define la cantidad de cuotas y su calendario (`ProgramYearBillingTemplate`).

Criterios de aceptación:
- Dado un alumno de carrera con pago mensual activo, cuando corre el job del mes, entonces
  recibe una cuota de ese mes.
- Dado un alumno con el plan cumplido, de baja o suspendido, cuando corre el job, entonces
  no recibe cuota.
- Dado que el job ya corrió este mes, cuando corre de nuevo, entonces no se duplica ninguna
  cuota.
- Dado un alumno que ya recibió la cantidad de cuotas de la plantilla, cuando corre el job,
  entonces no recibe una más.
- Dado que una matrícula falla, cuando corre el job, entonces las demás se procesan igual.
- Lo mismo vale para cursos con pago mensual (**a confirmar**, ver decisiones abiertas).

## Patrón de diseño usado

- **Template Method por fila**, reutilizado tal cual de `EnrollmentBillingComplianceRowProcessor`.
  Un procesador por fila con `REQUIRES_NEW`, para que una fila que falla no haga rollback
  de las demás.
- **Lógica existente, sin duplicar.** El job solo recorre las matrículas y delega:
  - `generateNextInstallmentForProgram` ya corta si la matrícula no está `ENROLLED` o
    `PAUSED`, si está `SUSPENDED` o `WITHDRAWN_FOR_NONPAYMENT`, y si el plan está cumplido
    (`calculateProgress().elegibleParaCompletar()`);
  - `RecurringFeeWindowService.canBeBilled` respeta la plantilla del cohorte y cuenta las
    cuotas ya emitidas, así que reintentar el job no duplica.

## Diseño técnico

- `MonthlyInstallmentIssuanceJob`, en `billing`:
  - `@Scheduled(cron = "0 0 4 1 * *", zone = "America/Argentina/Buenos_Aires")`, porque
    `TimeZoneContextTest` exige la zona horaria;
  - `@SchedulerLock(name = "MonthlyInstallmentIssuanceJob", lockAtMostFor = "PT30M")`.
- `MonthlyInstallmentRowProcessor` con `@Transactional(propagation = REQUIRES_NEW)`, que
  llama a `generateNextInstallmentForProgram` o `...ForCourse`.
- Consulta paginada de las matrículas candidatas, solo las de pago mensual en estado
  `ENROLLED` o `PAUSED`, para no recorrer toda la tabla.
- Logs como en 18.8: inicio; fin con candidatas, emitidas, omitidas, fallidas y duración;
  error con el id de cada fila que falla. Si Q7 ya está mergeada, el job también registra
  métrica.
- Las 2 matrículas anuales (media cuota cada una) las emite el mismo job en los meses que
  defina la plantilla. **Los meses están por decidir** (ver abajo).

## Migración

Dos columnas en `program_year_billing_template` para los meses de las matrículas, con
backfill a febrero y julio. El número se toma al abrir el PR.

## Tests

- Emite la cuota del mes a una matrícula de carrera activa.
- No emite con el plan cumplido, con baja (`WITHDRAWN_FOR_NONPAYMENT`) ni con suspensión.
- No supera la cantidad de cuotas de la plantilla.
- Correr el job dos veces en el mismo mes no duplica.
- Una matrícula que lanza una excepción no frena a las demás, y queda logueada con su id.
- Una matrícula `UPFRONT` no recibe nada.
- Cursos con pago mensual: emite una cuota por mes del curso y nunca una matrícula.
- Carrera: emite `ENROLLMENT_FEE` en los meses de la plantilla y `RECURRING_FEE` en el resto.
- No emite cuota a quien solo debe finales (decisión a).
- Egreso con pago anual antes de fin de año: genera nota de crédito por los meses no usados (decisión b).
- `SchedulerLockCoverageTest` (de 18.8) lo cubre solo, sin cambios.

## Decisiones de Gabriel (3 de octubre de 2026)

- **a) Quien solo debe finales deja de pagar cuota.** Cuando el alumno no tiene más
  materias para cursar (todas cursadas o regularizadas, solo le quedan finales), no se le
  emite más `RECURRING_FEE`. Lo que paga es el **derecho de examen** (`FeeType.EXAM_RIGHT`,
  ya existe) al rendir.
  - Hay que agregar este corte a `generateNextInstallmentForProgram`, además del de "plan
    cumplido".
  - Hay que verificar en el código si hoy se emite `EXAM_RIGHT` al inscribirse a un final.
    Si no se emite, reportarlo como hallazgo: no entra en esta fase.
- **b) Pago anual con egreso antes de fin de año: nota de crédito** por los meses no
  usados, con el mismo cálculo que la baja voluntaria (`EnrollmentWithdrawalCreditService`).
  Se dispara al egresar.
- **c) Los meses de las 2 matrículas se configuran por cohorte.** Se agregan dos columnas a
  `program_year_billing_template` (mes de la primera y de la segunda matrícula) y dos campos
  en la pantalla de configuración del cohorte. El job emite `ENROLLMENT_FEE` (media cuota)
  en esos meses y `RECURRING_FEE` en el resto. Para las plantillas existentes, el backfill
  pone **febrero y julio** (Gabriel: las inscripciones arrancan en marzo y agosto, o antes).
- **d) Los cursos van en el mismo job, con su propia regla.**
  - Un curso **no tiene matrículas**. La cantidad de cuotas mensuales coincide con los
    meses del curso (por ejemplo, 10 meses son 10 cuotas), y se emiten en los meses en que
    se dicta.
  - El pago **de una vez financiado con tarjeta** (por ejemplo, 6 o 12 cuotas de la
    tarjeta) es un pago `UPFRONT`: la institución cobra el total y la tarjeta financia al
    alumno. El sistema ya registra las cuotas de la tarjeta (`Payment.cardInstallments`,
    que llega desde el webhook de Mercado Pago). **Confirmado por Gabriel:** en cursos tienen que estar disponibles las dos opciones, mensual
    o un solo pago, y el job solo emite las mensuales.

Con estas decisiones, la fase pasa a tocar también el front (campos de la plantilla del
cohorte) y la nota de crédito al egresar.


## Cambio de decisión (Gabriel, 3 de octubre de 2026, noche)

Reemplaza la decisión **c**, después de la [[Investigación - Matrículas y cuotas en institutos terciarios]]:
- **Una matrícula anual** más cuotas mensuales, como el mercado. No hay segunda matrícula.
- El mes de la matrícula se configura **por cohorte** (`program_cohort`), no en la plantilla, porque la plantilla la comparten los cohortes de marzo y de agosto del mismo año.
- El mes del cohorte es el de la **reinscripción**; la matrícula de ingreso la sigue emitiendo `generateEnrollmentFee` al inscribirse. Backfill y default: **febrero** para los cohortes de marzo (FIRST) y de agosto (SECOND): el ingresante de agosto paga la matrícula al ingresar y en febrero se reinscribe con la del año siguiente, como todos.
- En el mes de la matrícula también se emite la cuota mensual si corresponde por la plantilla.
- **Job diario** (Gabriel, 3 de octubre de 2026): el job corre todos los días a las 4 y emite lo del mes en curso si falta. Resuelve el alta tardía, la caída del servidor el día 1 y la reactivación; es idempotente por período.
- La segunda matrícula **no** va en esta fase: la matrícula por cuatrimestre, atada a la inscripción a materias, es la [[Fase 18.11 - Matrícula como requisito de inscripción]].
- Con la reinscripción, una inscripción tiene más de una `ENROLLMENT_FEE`: `findByProgramEnrollmentIdAndFeeType` (que devolvía `Optional`) se reemplaza en esta fase.
- El pago anual por adelantado incluye **una** matrícula.
- **Queda para otra fase:** el monto de la matrícula (el mercado cobra entre 1 y 1,5 cuotas), si el ingresante de agosto paga la matrícula completa o prorrateada, y el descuento del pago anual.

## Verificación

- `./mvnw clean verify` en verde.
- En la base demo, borrar las cuotas de un mes, correr el job a mano y verificar que
  reaparecen sin duplicarse.
